import SwiftUI

/// Per-stash row in the commit graph, showing a diamond node on the stash lane.
struct StashRowView: View {
    let entry: StashGraphEntry
    let isSelected: Bool
    let onSelect: () -> Void
    let onPop: () -> Void
    let onApply: (Int) -> Void
    let onDrop: (Int) -> Void

    private let nodeSize: CGFloat = 10
    private let laneWidth: CGFloat = 20
    private let totalLanes: Int = 5
    private let rowHeight: CGFloat = 60

    private var graphAreaWidth: CGFloat {
        CGFloat(totalLanes) * laneWidth
    }

    var body: some View {
        HStack(spacing: 0) {
            // ── Graph area ──────────────────────────────────────────────
            ZStack(alignment: .topLeading) {
                // Background tint
                Color.orange.opacity(0.03)
                    .frame(width: graphAreaWidth, height: rowHeight)

                // Ghost lane lines (empty lanes left of the stash lane)
                ForEach(0..<entry.lane, id: \.self) { _ in
                    Color.clear.frame(width: laneWidth)
                }

                // Commit-like ghost lines in lanes to the left of stash lane
                ForEach(0..<entry.lane, id: \.self) { laneIndex in
                    Rectangle()
                        .fill(Color.accentColor.opacity(0.2))
                        .frame(width: 2)
                        .offset(x: CGFloat(laneIndex) * laneWidth + laneWidth / 2 - 1, y: 0)
                }

                // Stash node: diamond (rotated square)
                Rectangle()
                    .fill(Color.orange)
                    .frame(width: nodeSize, height: nodeSize)
                    .rotationEffect(.degrees(45))
                    .shadow(color: Color.orange.opacity(0.4), radius: 2, x: 0, y: 0)
                    .overlay(
                        Rectangle()
                            .stroke(Color.white, lineWidth: 1.5)
                            .rotationEffect(.degrees(45))
                            .frame(width: nodeSize - 2, height: nodeSize - 2)
                    )
                    .offset(
                        x: CGFloat(entry.lane) * laneWidth + laneWidth / 2 - nodeSize / 2,
                        y: (rowHeight - nodeSize) / 2
                    )
            }
            .frame(width: graphAreaWidth, height: rowHeight)

            // ── Info area ────────────────────────────────────────────────
            HStack(spacing: 8) {
                // Stash identifier
                Text("stash@{\(entry.stash.index)}")
                    .font(.system(size: 11, weight: .semibold, design: .monospaced))
                    .foregroundColor(.orange)
                    .frame(width: 70, alignment: .leading)

                // Stash message
                VStack(alignment: .leading, spacing: 2) {
                    Text(entry.stash.displayMessage)
                        .font(.system(size: 12))
                        .lineLimit(1)

                    HStack(spacing: 4) {
                        Text("on \(entry.stash.parentSHA.prefix(7))")
                            .font(.system(size: 10, design: .monospaced))
                            .foregroundColor(.secondary)

                        if !entry.stash.changedFiles.isEmpty {
                            Text("•")
                                .foregroundColor(.secondary)

                            HStack(spacing: 3) {
                                Image(systemName: "doc")
                                    .font(.system(size: 10))
                                Text("\(entry.stash.changedFiles.count)")
                                    .font(.system(size: 10))
                            }
                            .foregroundColor(.secondary)
                        }
                    }
                }

                Spacer()
            }
            .padding(.leading, 8)
        }
        .frame(height: rowHeight)
        .background(isSelected ? Color.orange.opacity(0.15) : Color.clear)
        .contentShape(Rectangle())
        .onTapGesture { onSelect() }
        .contextMenu {
            Button("Pop Stash") {
                onPop()
            }
            Button("Apply Stash") {
                onApply(entry.stash.index)
            }
            Divider()
            Button("Delete Stash") {
                onDrop(entry.stash.index)
            }
        }
    }
}
