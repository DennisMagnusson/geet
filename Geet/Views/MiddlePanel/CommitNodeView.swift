import SwiftUI

/// Individual commit node in the graph
struct CommitNodeView: View {
    let commit: Commit
    let isSelected: Bool
    let color: Color

    var body: some View {
        ZStack {
            // Outer ring
            Circle()
                .fill(color.opacity(0.3))
                .frame(width: 16, height: 16)

            // Inner circle
            Circle()
                .fill(isSelected ? color : Color.white)
                .frame(width: 10, height: 10)
                .overlay(
                    Circle()
                        .stroke(color, lineWidth: 2)
                )
        }
        .overlay(
            Circle()
                .fill(isSelected ? Color.accentColor : Color.clear)
                .frame(width: 18, height: 18)
        )
    }
}

/// Commit node with author avatar
struct CommitAvatarNodeView: View {
    let commit: Commit
    let isSelected: Bool
    let color: Color

    var body: some View {
        ZStack {
            // Avatar circle
            Circle()
                .fill(color.opacity(0.2))
                .frame(width: 28, height: 28)
                .overlay(
                    Text(initials)
                        .font(.system(size: 10, weight: .medium))
                        .foregroundColor(color)
                )

            // Selection ring
            if isSelected {
                Circle()
                    .stroke(Color.accentColor, lineWidth: 2)
                    .frame(width: 32, height: 32)
            }
        }
    }

    private var initials: String {
        let name = commit.author
        let parts = name.components(separatedBy: " ")
        if parts.count >= 2 {
            return String(parts[0].prefix(1) + parts[1].prefix(1)).uppercased()
        }
        return String(name.prefix(2)).uppercased()
    }
}
