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

/// Visual commit graph showing branches, commits, and stashes
struct GraphView: View {
    @ObservedObject var viewModel: RepositoryViewModel

    private let rowHeight: CGFloat = 60
    private let laneWidth: CGFloat = 20
    private let totalLanes: Int = 5
    static let stashLane: Int = 4
    static let stashNodeColor: Color = .orange

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 0) {
                // ── Working Tree "fake commit" at the top ──────────────────
                WorkingTreeRowView(
                    isSelected: viewModel.selectedCommit == nil && viewModel.selectedStashEntry == nil,
                    onSelect: { viewModel.clearSelection() }
                )
                .frame(height: rowHeight)

                // ── Stash section ────────────────────────────────────────
                if !viewModel.repository.stashes.isEmpty {
                    StashSectionHeaderView(
                        isOpen: $viewModel.stashesSectionOpen,
                        stashCount: viewModel.repository.stashes.count
                    )

                    if viewModel.stashesSectionOpen {
                        StashGraphSectionView(
                            entries: viewModel.stashGraphEntries,
                            selectedEntry: $viewModel.selectedStashEntry,
                            onSelect: { entry in
                                viewModel.selectedStashEntry = entry
                                viewModel.selectedStash = entry.stash
                                viewModel.selectedCommit = nil
                            },
                            onPop: { Task { await viewModel.popStash() } },
                            onApply: { entry in Task { await viewModel.applyStash(at: entry.stash.index) } },
                            onDrop: { entry in Task { await viewModel.dropStash(at: entry.stash.index) } }
                        )
                    }
                }

                // ── Commits section ───────────────────────────────────────
                CommitSectionHeader()

                ForEach(Array(viewModel.repository.commits.enumerated()), id: \.element.id) { index, commit in
                    CommitRowView(
                        commit: commit,
                        isSelected: viewModel.selectedCommit?.id == commit.id,
                        lane: calculateLane(for: commit, at: index),
                        totalLanes: totalLanes,
                        onSelect: { Task { await viewModel.selectCommit(commit) } },
                        onCheckout: { Task { await viewModel.checkoutCommit(commit.sha) } },
                        onEditMessage: { viewModel.editCommitMessage(for: commit) },
                        onCopySHA: {
                            #if os(macOS)
                            let pasteboard = NSPasteboard.general
                            pasteboard.clearContents()
                            pasteboard.setString(commit.sha, forType: .string)
                            #endif
                        }
                    )
                    .frame(height: rowHeight)
                }
            }
            .padding(.horizontal, 12)
        }
        .background(Color(nsColor: .textBackgroundColor))
    }

    private func calculateLane(for commit: Commit, at index: Int) -> Int {
        // Simplified lane calculation — keeps stashes far from commits by avoiding lane 4
        return index % 3
    }
}

// MARK: - Stash Graph Section

/// Container for the stash branch: rows + vertical chain line overlay
struct StashGraphSectionView: View {
    let entries: [StashGraphEntry]
    @Binding var selectedEntry: StashGraphEntry?
    let onSelect: (StashGraphEntry) -> Void
    let onPop: () -> Void
    let onApply: (StashGraphEntry) -> Void
    let onDrop: (StashGraphEntry) -> Void

    private let rowHeight: CGFloat = 60
    private let laneWidth: CGFloat = 20

    var body: some View {
        ZStack(alignment: .topLeading) {
            // Stash rows
            ForEach(entries) { entry in
                StashRowView(
                    entry: entry,
                    isSelected: selectedEntry?.id == entry.id,
                    onSelect: { onSelect(entry) },
                    onPop: onPop,
                    onApply: { onApply(entry) },
                    onDrop: { onDrop(entry) }
                )
            }

            // Overlay: dashed vertical line connecting all stash entries in lane 4
            if entries.count > 1 {
                let topY = rowHeight / 2
                let bottomY = CGFloat(entries.count - 1) * rowHeight + rowHeight / 2
                let xCenter = CGFloat(GraphView.stashLane) * laneWidth + laneWidth / 2

                // Dashed vertical line
                DashedLine(dashLength: 4, gapLength: 3, lineWidth: 2)
                    .stroke(GraphView.stashNodeColor.opacity(0.6), lineWidth: 2)
                    .frame(width: 2, height: bottomY - topY)
                    .offset(x: xCenter - 1, y: topY)

                // Divergence indicator: dashed arrow pointing left at bottom
                DivergenceArrowView(
                    lane: GraphView.stashLane,
                    laneWidth: laneWidth,
                    bottomRowIndex: entries.count - 1,
                    rowHeight: rowHeight
                )
            }
        }
    }
}

// MARK: - Divergence Arrow

/// A short dashed horizontal line with an arrow pointing left, indicating
/// where the stash branch diverges from the commit graph.
struct DivergenceArrowView: View {
    let lane: Int
    let laneWidth: CGFloat
    let bottomRowIndex: Int
    let rowHeight: CGFloat

    private var xCenter: CGFloat {
        CGFloat(lane) * laneWidth + laneWidth / 2
    }

    private var yOffset: CGFloat {
        CGFloat(bottomRowIndex) * rowHeight + rowHeight - 4
    }

    var body: some View {
        HStack(spacing: 0) {
            DashedLine(dashLength: 3, gapLength: 2, lineWidth: 1.5)
                .stroke(GraphView.stashNodeColor.opacity(0.5), lineWidth: 1.5)
                .frame(width: 28, height: 2)

            // Arrow head pointing left
            Path { path in
                path.move(to: CGPoint(x: 0, y: 0))
                path.addLine(to: CGPoint(x: 6, y: 4))
                path.addLine(to: CGPoint(x: 0, y: 8))
            }
            .fill(GraphView.stashNodeColor.opacity(0.5))
            .frame(width: 6, height: 8)
        }
        .offset(x: xCenter - 28, y: yOffset)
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

    private let nodeRadius: CGFloat = 6
    private let laneWidth: CGFloat = 20

    var body: some View {
        HStack(spacing: 0) {
            // Graph area
            ZStack {
                // Branch lines
                ForEach(0..<totalLanes, id: \.self) { laneIndex in
                    if laneIndex == lane {
                        Rectangle()
                            .fill(Color.accentColor.opacity(0.5))
                            .frame(width: 2)
                    }
                }

                // Commit node
                Circle()
                    .fill(isSelected ? Color.accentColor : Color.green)
                    .frame(width: nodeRadius * 2, height: nodeRadius * 2)
                    .overlay(
                        Circle()
                            .stroke(Color.white, lineWidth: 2)
                    )
            }
            .frame(width: CGFloat(totalLanes) * laneWidth)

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
