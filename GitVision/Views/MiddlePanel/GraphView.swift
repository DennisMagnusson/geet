import SwiftUI

/// Visual commit graph showing branches and commits
struct GraphView: View {
    @ObservedObject var viewModel: RepositoryViewModel
    @State private var scrollOffset: CGFloat = 0

    private let rowHeight: CGFloat = 60
    private let nodeRadius: CGFloat = 8
    private let laneWidth: CGFloat = 24

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 0) {
                // Working Tree "fake commit" at the top
                WorkingTreeRowView(
                    isSelected: viewModel.selectedCommit == nil && viewModel.selectedStash == nil,
                    onSelect: { viewModel.clearSelection() }
                )
                .frame(height: rowHeight)

                ForEach(Array(viewModel.repository.commits.enumerated()), id: \.element.id) { index, commit in
                    CommitRowView(
                        commit: commit,
                        isSelected: viewModel.selectedCommit?.id == commit.id,
                        lane: calculateLane(for: commit, at: index),
                        totalLanes: maxLanes,
                        onSelect: { Task { await viewModel.selectCommit(commit) } }
                    )
                    .frame(height: rowHeight)
                }
            }
            .padding(.horizontal, 12)
        }
        .background(Color(nsColor: .textBackgroundColor))
    }

    private var maxLanes: Int {
        // Simplified: use a fixed number of lanes for the graph
        // A full implementation would analyze branch structure
        return 5
    }

    private func calculateLane(for commit: Commit, at index: Int) -> Int {
        // Simplified lane calculation
        // In a real implementation, this would track branch lanes properly
        return index % 3
    }
}

/// Individual commit row in the graph
struct CommitRowView: View {
    let commit: Commit
    let isSelected: Bool
    let lane: Int
    let totalLanes: Int
    let onSelect: () -> Void

    private let nodeRadius: CGFloat = 6
    private let laneWidth: CGFloat = 20

    var body: some View {
        HStack(spacing: 0) {
            // Graph area
            ZStack {
                // Branch lines
                ForEach(0..<totalLanes, id: \.self) { laneIndex in
                    if laneIndex == lane {
                        // Main line for this lane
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
        .onTapGesture {
            onSelect()
        }
    }
}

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
                // Placeholder for SHA
                Text("------")
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundColor(.secondary)
                    .frame(width: 50, alignment: .leading)

                // Working tree message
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

                // Uncommitted changes indicator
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
        .onTapGesture {
            onSelect()
        }
    }
}
