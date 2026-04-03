import SwiftUI

/// Collapsible section header for the stash branch in the graph.
struct StashSectionHeaderView: View {
    @Binding var isOpen: Bool
    let stashCount: Int

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: "archivebox")
                .foregroundColor(.orange)
                .font(.system(size: 13, weight: .semibold))

            Text("Stashes")
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(.primary)

            Text("(\(stashCount))")
                .font(.system(size: 12))
                .foregroundColor(.secondary)

            Spacer()

            Image(systemName: isOpen ? "chevron.down" : "chevron.right")
                .font(.system(size: 11))
                .foregroundColor(.secondary)
                .frame(width: 16, height: 16)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 5)
        .background(Color.orange.opacity(0.08))
        .contentShape(Rectangle())
        .onTapGesture { isOpen.toggle() }
    }
}
