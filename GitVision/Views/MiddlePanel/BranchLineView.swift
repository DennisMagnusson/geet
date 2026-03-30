import SwiftUI

/// Branch lines connecting commits in the graph
struct BranchLineView: View {
    let lane: Int
    let totalLanes: Int
    let lineType: BranchLineType
    let color: Color

    private let laneWidth: CGFloat = 20

    var body: some View {
        GeometryReader { geometry in
            Path { path in
                let xPosition = CGFloat(lane) * laneWidth + laneWidth / 2

                switch lineType {
                case .vertical:
                    // Simple vertical line
                    path.move(to: CGPoint(x: xPosition, y: 0))
                    path.addLine(to: CGPoint(x: xPosition, y: geometry.size.height))

                case .merge(from: let fromLane):
                    // Horizontal line from another lane
                    let fromX = CGFloat(fromLane) * laneWidth + laneWidth / 2

                    // Move to bottom of current lane
                    path.move(to: CGPoint(x: xPosition, y: geometry.size.height))

                    // Draw horizontal line to source lane
                    path.addLine(to: CGPoint(x: fromX, y: geometry.size.height))

                    // Draw vertical line up
                    path.addLine(to: CGPoint(x: fromX, y: 0))

                case .branch(to: let toLane):
                    // Horizontal line to another lane
                    let toX = CGFloat(toLane) * laneWidth + laneWidth / 2

                    // Move to top of current lane
                    path.move(to: CGPoint(x: xPosition, y: 0))

                    // Draw horizontal line to target lane
                    path.addLine(to: CGPoint(x: toX, y: 0))

                    // Draw vertical line down
                    path.addLine(to: CGPoint(x: toX, y: geometry.size.height))
                }
            }
            .stroke(color, lineWidth: 2)
        }
    }
}

/// Types of branch lines
enum BranchLineType {
    case vertical
    case merge(from: Int)
    case branch(to: Int)
}

/// Color generator for branches
struct BranchColors {
    static let colors: [Color] = [
        .blue,
        .green,
        .orange,
        .purple,
        .pink,
        .cyan,
        .indigo,
        .mint,
        .teal,
        .yellow
    ]

    static func color(for branchName: String) -> Color {
        let hash = abs(branchName.hashValue)
        return colors[hash % colors.count]
    }

    static func nextColor() -> Color {
        // In a real implementation, this would track used colors
        return colors.randomElement() ?? .blue
    }
}
