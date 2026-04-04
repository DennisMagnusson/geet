import SwiftUI
#if os(macOS)
import AppKit
#endif

/// A simple dashed vertical line shape, avoiding SwiftUI's StrokeStyle/ShapeStyle API quirks.
struct DashedLine: Shape {
    var dashLength: CGFloat = 4
    var gapLength: CGFloat = 3
    var lineWidth: CGFloat = 2

    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.midX, y: rect.minY))

        var y: CGFloat = rect.minY
        while y < rect.maxY {
            let segmentEnd = min(y + dashLength, rect.maxY)
            path.move(to: CGPoint(x: rect.midX, y: y))
            path.addLine(to: CGPoint(x: rect.midX, y: segmentEnd))
            y += dashLength + gapLength
        }
        return path
    }
}

/// Represents items in the commit graph
enum CommitItem: Identifiable {
    case commit(Commit)
    case workingTreeInline

    var id: UUID {
        switch self {
        case .commit(let commit):
            return commit.id
        case .workingTreeInline:
            // Fixed UUID for working tree (only one instance)
            return UUID(uuidString: "00000000-0000-0000-0000-000000000001")!
        }
    }
}

/// Visual commit graph showing branches, commits, and stashes
struct GraphView: View {
    @ObservedObject var viewModel: RepositoryViewModel

    private let rowHeight: CGFloat = 60
    private let laneWidth: CGFloat = 20
    private let totalLanes: Int = 5

    /// Build ordered list of graph items, with working tree at the top
    private var commitItems: [CommitItem] {
        var items: [CommitItem] = []

        // Insert Working Tree at the top (current uncommitted state)
        items.append(.workingTreeInline)

        // Then add all commits
        for commit in viewModel.repository.commits {
            items.append(.commit(commit))
        }
        return items
    }

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 0) {
                // ── Commits section ───────────────────────────────────────
                CommitSectionHeader()

                ForEach(commitItems, id: \.id) { item in
                    switch item {
                    case .commit(let commit):
                        CommitRowView(
                            commit: commit,
                            isSelected: viewModel.selectedCommit?.id == commit.id,
                            lane: commit.lane ?? 0,
                            totalLanes: max(3, calculateTotalLanes(for: viewModel.repository.commits)),
                            onSelect: { Task { await viewModel.selectCommit(commit) } },
                            onCheckout: { Task { await viewModel.checkoutCommit(commit.sha) } },
                            onEditMessage: { viewModel.editCommitMessage(for: commit) },
                            onCopySHA: {
                                #if os(macOS)
                                let pasteboard = NSPasteboard.general
                                pasteboard.clearContents()
                                pasteboard.setString(commit.sha, forType: .string)
                                #endif
                            },
                            onCherryPick: { Task { await viewModel.cherryPickCommit(commit.sha) } },
                            onRevert: { Task { await viewModel.revertCommit(commit.sha) } },
                            onMerge: { branch in Task { await viewModel.merge(branch: branch) } },
                            onRebase: { branch in Task { await viewModel.rebase(onto: branch) } }
                        )
                        .frame(height: rowHeight)
                    case .workingTreeInline:
                        WorkingTreeInlineView(
                            repository: viewModel.repository,
                            isSelected: viewModel.selectedCommit == nil && viewModel.selectedStashEntry == nil,
                            onSelect: { viewModel.clearSelection() }
                        )
                        .frame(height: 44)
                    }
                }
            }
            .padding(.horizontal, 12)
        }
        .background(Color(nsColor: .textBackgroundColor))
    }

    /// Calculate total number of lanes needed based on commit complexity
    private func calculateTotalLanes(for commits: [Commit]) -> Int {
        // Find the maximum lane used by any commit
        let maxLane = commits.reduce(0) { max($0, $1.lane ?? 0) }
        // Add 1 for the stash lane and some padding
        return max(3, maxLane + 2)
    }
}

// MARK: - Commit Section Header

/// Minimal section label for the commits portion of the graph.
struct CommitSectionHeader: View {
    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: "arrow.triangle.branch")
                .foregroundColor(.accentColor)
                .font(.system(size: 13, weight: .semibold))

            Text("Commits")
                .font(.system(size: 13, weight: .semibold))

            Spacer()
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 5)
        .background(Color.accentColor.opacity(0.08))
    }
}

// MARK: - Individual Commit Row

/// Individual commit row in the graph
struct CommitRowView: View {
    let commit: Commit
    let isSelected: Bool
    let lane: Int
    let totalLanes: Int
    let onSelect: () -> Void
    let onCheckout: () -> Void
    let onEditMessage: () -> Void
    let onCopySHA: () -> Void
    let onCherryPick: () -> Void
    let onRevert: () -> Void
    let onMerge: (String) -> Void
    let onRebase: (String) -> Void

    private let nodeRadius: CGFloat = 6
    private let laneWidth: CGFloat = 20

    var body: some View {
        HStack(spacing: 0) {
            // Graph area
            ZStack(alignment: .leading) {
                // Branch lines - colored vertical lines centered on lane
                ForEach(0..<totalLanes, id: \.self) { laneIndex in
                    if laneIndex == lane {
                        // Colored branch line centered on the lane
                        Rectangle()
                            .fill(commit.branchColor.opacity(0.7))
                            .frame(width: 2)
                            .offset(x: CGFloat(lane) * laneWidth + laneWidth / 2 - 1)
                    }
                }

                // Commit node centered on the lane
                CommitNodeCircle(
                    color: commit.branchColor,
                    isSelected: isSelected,
                    radius: nodeRadius
                )
                .offset(x: CGFloat(lane) * laneWidth + laneWidth / 2 - nodeRadius)

                // HEAD indicator - positioned at lane
                if commit.isHead {
                    HeadPointerView()
                        .offset(x: CGFloat(lane) * laneWidth + laneWidth / 2 - 10)
                }

            }
            .frame(width: CGFloat(totalLanes) * laneWidth + 40)

            // Commit info
            HStack(spacing: 8) {
                // Short SHA
                Text(commit.shortSHA)
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundColor(.accentColor)
                    .frame(width: 50, alignment: .leading)

                // Commit message
                VStack(alignment: .leading, spacing: 2) {
                    Text(commit.shortMessage)
                        .font(.system(size: 12))
                        .lineLimit(1)

                    HStack(spacing: 4) {
                        Text(commit.author)
                            .font(.system(size: 10))
                            .foregroundColor(.secondary)

                        Text("•")
                            .foregroundColor(.secondary)

                        Text(commit.formattedDate)
                            .font(.system(size: 10))
                            .foregroundColor(.secondary)
                    }
                }

                // Branch labels - to the right of the commit message
                if !commit.branches.isEmpty {
                    BranchLabelsView(
                        branches: commit.branches,
                        isCurrentBranch: commit.branches.contains { branch in
                            branch.contains("(current)") || commit.isHead
                        },
                        onMerge: onMerge,
                        onRebase: onRebase
                    )
                }

                Spacer()

                // Changed files count
                if !commit.changedFiles.isEmpty {
                    HStack(spacing: 4) {
                        Image(systemName: "doc")
                            .font(.system(size: 10))
                        Text("\(commit.changedFiles.count)")
                            .font(.system(size: 10))
                    }
                    .foregroundColor(.secondary)
                }
            }
            .padding(.leading, 8)
        }
        .background(isSelected ? Color.accentColor.opacity(0.1) : Color.clear)
        .contentShape(Rectangle())
        .onTapGesture { onSelect() }
        .contextMenu {
            Button("Checkout this commit") {
                onCheckout()
            }
            Divider()
            Button("Edit commit message") {
                onEditMessage()
            }
            Divider()
            Button("Copy SHA") {
                onCopySHA()
            }
            Divider()
            Button("Cherry-pick this commit") {
                onCherryPick()
            }
            Button("Revert this commit") {
                onRevert()
            }
            Divider()
            Button("Merge into current branch") {
                if let branch = commit.branches.first {
                    let name = branch.replacingOccurrences(of: " (current)", with: "")
                    onMerge(name)
                }
            }
            .disabled(commit.branches.isEmpty)
            Button("Rebase current onto this branch") {
                if let branch = commit.branches.first {
                    let name = branch.replacingOccurrences(of: " (current)", with: "")
                    onRebase(name)
                }
            }
            .disabled(commit.branches.isEmpty)
        }
    }
}

// MARK: - Commit Node Circle

/// Circular commit node with branch color
struct CommitNodeCircle: View {
    let color: Color
    let isSelected: Bool
    let radius: CGFloat

    var body: some View {
        ZStack {
            // Outer glow for selected
            if isSelected {
                Circle()
                    .fill(color.opacity(0.3))
                    .frame(width: radius * 3, height: radius * 3)
            }

            // Main node circle with branch color
            Circle()
                .fill(color)
                .frame(width: radius * 2, height: radius * 2)

            // White border
            Circle()
                .stroke(Color.white, lineWidth: 2)
                .frame(width: radius * 2, height: radius * 2)

            // Inner highlight
            Circle()
                .fill(
                    RadialGradient(
                        colors: [Color.white.opacity(0.4), Color.clear],
                        center: .topLeading,
                        startRadius: 0,
                        endRadius: radius
                    )
                )
                .frame(width: radius * 2, height: radius * 2)
        }
    }
}

// MARK: - HEAD Pointer

/// GitKraken-style HEAD pointer indicator
struct HeadPointerView: View {
    var body: some View {
        HStack(spacing: 1) {
            // Triangle pointer
            Image(systemName: "arrowtriangle.up.fill")
                .font(.system(size: 6))
                .foregroundColor(.accentColor)

            // HEAD text
            Text("HEAD")
                .font(.system(size: 6, weight: .bold))
                .foregroundColor(.accentColor)
        }
        .padding(.horizontal, 3)
        .padding(.vertical, 1)
        .background(Color.accentColor.opacity(0.15))
        .cornerRadius(2)
        .offset(y: -8) // Position above the commit node
    }
}

// MARK: - Branch Labels

/// GitKraken-style branch name labels
struct BranchLabelsView: View {
    let branches: [String]
    let isCurrentBranch: Bool
    let onMerge: (String) -> Void
    let onRebase: (String) -> Void

    var body: some View {
        HStack(spacing: 4) {
            ForEach(branches, id: \.self) { branch in
                BranchLabel(
                    name: cleanBranchName(branch),
                    color: BranchColors.color(for: branch),
                    isRemote: branch.contains("/"),
                    isCurrent: isCurrentBranch && branch == branches.first,
                    onMerge: { onMerge(cleanBranchName(branch)) },
                    onRebase: { onRebase(cleanBranchName(branch)) }
                )
            }
        }
    }

    private func cleanBranchName(_ branch: String) -> String {
        // Remove (current) suffix if present
        branch.replacingOccurrences(of: " (current)", with: "")
    }
}

/// Individual branch label pill
struct BranchLabel: View {
    let name: String
    let color: Color
    let isRemote: Bool
    let isCurrent: Bool
    let onMerge: () -> Void
    let onRebase: () -> Void

    var body: some View {
        HStack(spacing: 3) {
            // Remote icon for remote branches
            if isRemote {
                Image(systemName: "arrow.up.right.square")
                    .font(.system(size: 8))
            }

            Text(name)
                .font(.system(size: 9, weight: isCurrent ? .bold : .medium))
        }
        .foregroundColor(isCurrent ? .white : color)
        .padding(.horizontal, 6)
        .padding(.vertical, 2)
        .background(
            Capsule()
                .fill(isCurrent ? color : color.opacity(0.15))
                .overlay(
                    Capsule()
                        .stroke(color, lineWidth: 1)
                )
        )
        .contentShape(Capsule())
        .contextMenu {
            Button("Merge into current branch") { onMerge() }
            Button("Rebase current onto this branch") { onRebase() }
        }
    }
}

// MARK: - Working Tree Row

/// Working Tree "fake commit" row shown at the top of the graph
struct WorkingTreeRowView: View {
    let isSelected: Bool
    let onSelect: () -> Void

    private let nodeRadius: CGFloat = 6
    private let laneWidth: CGFloat = 20

    var body: some View {
        HStack(spacing: 0) {
            // Graph area
            ZStack {
                // Vertical line for the lane
                Rectangle()
                    .fill(Color.orange.opacity(0.5))
                    .frame(width: 2)

                // Working tree node (folder icon)
                Circle()
                    .fill(isSelected ? Color.orange : Color.orange.opacity(0.7))
                    .frame(width: nodeRadius * 2, height: nodeRadius * 2)
                    .overlay(
                        Circle()
                            .stroke(Color.white, lineWidth: 2)
                    )
                    .overlay(
                        Image(systemName: "folder.fill")
                            .font(.system(size: 8))
                            .foregroundColor(.white)
                    )
            }
            .frame(width: CGFloat(5) * laneWidth)

            // Working tree info
            HStack(spacing: 8) {
                Text("------")
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundColor(.secondary)
                    .frame(width: 50, alignment: .leading)

                VStack(alignment: .leading, spacing: 2) {
                    Text("Working Tree")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(.primary)

                    HStack(spacing: 4) {
                        Text("Current changes")
                            .font(.system(size: 10))
                            .foregroundColor(.secondary)

                        Text("•")
                            .foregroundColor(.secondary)

                        Text("Not committed")
                            .font(.system(size: 10))
                            .foregroundColor(.orange)
                    }
                }

                Spacer()

                HStack(spacing: 4) {
                    Image(systemName: "exclamationmark.circle.fill")
                        .font(.system(size: 10))
                        .foregroundColor(.orange)
                    Text("Uncommitted")
                        .font(.system(size: 10))
                        .foregroundColor(.orange)
                }
            }
            .padding(.leading, 8)
        }
        .background(isSelected ? Color.orange.opacity(0.1) : Color.clear)
        .contentShape(Rectangle())
        .onTapGesture { onSelect() }
    }
}

// MARK: - Working Tree Inline

/// Inline separator shown between HEAD commit and next commit, representing the working tree state
struct WorkingTreeInlineView: View {
    let repository: Repository
    let isSelected: Bool
    let onSelect: () -> Void

    private let laneWidth: CGFloat = 20

    private var changeCount: Int {
        let staged = repository.workingTreeStatus?.stagedFiles.count ?? 0
        let unstaged = repository.workingTreeStatus?.unstagedFiles.count ?? 0
        let untracked = repository.workingTreeStatus?.untrackedFiles.count ?? 0
        return staged + unstaged + untracked
    }

    var body: some View {
        HStack(spacing: 0) {
            // Graph area with dashed separator line
            ZStack {
                Rectangle()
                    .fill(Color.orange.opacity(0.3))
                    .frame(width: CGFloat(5) * laneWidth)

                DashedLine(dashLength: 4, gapLength: 3, lineWidth: 2)
                    .stroke(Color.orange.opacity(0.6), lineWidth: 2)
                    .frame(width: 2, height: .infinity)

                // Small dot at the center
                Circle()
                    .fill(Color.orange)
                    .frame(width: 8, height: 8)
            }
            .frame(width: CGFloat(5) * laneWidth)

            // Working tree info
            HStack(spacing: 6) {
                Image(systemName: "arrow.uturn.down.circle")
                    .font(.system(size: 12))
                    .foregroundColor(.orange)

                Text("Working Tree")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(.orange)

                if changeCount > 0 {
                    Text("(\(changeCount) changes)")
                        .font(.system(size: 10))
                        .foregroundColor(.secondary)
                }

                Spacer()

                if changeCount > 0 {
                    Image(systemName: "exclamationmark.circle.fill")
                        .font(.system(size: 10))
                        .foregroundColor(.orange)
                    Text("Uncommitted")
                        .font(.system(size: 10))
                        .foregroundColor(.orange)
                }
            }
            .padding(.leading, 8)
        }
        .frame(height: 44)
        .background(isSelected ? Color.orange.opacity(0.1) : Color.orange.opacity(0.05))
        .contentShape(Rectangle())
        .onTapGesture { onSelect() }
    }
}
