import SwiftUI

/// Left panel containing branches and remotes
struct LeftPanelView: View {
    @ObservedObject var viewModel: RepositoryViewModel
    @Binding var width: CGFloat
    @State private var isCollapsed = false
    @State private var selectedSection: LeftPanelSection = .branches

    var body: some View {
        VStack(spacing: 0) {
            // Section selector
            HStack(spacing: 0) {
                SectionButton(
                    title: "Branches",
                    icon: "arrow.triangle.branch",
                    isSelected: selectedSection == .branches
                ) {
                    selectedSection = .branches
                }

                SectionButton(
                    title: "Remotes",
                    icon: "server.rack",
                    isSelected: selectedSection == .remotes
                ) {
                    selectedSection = .remotes
                }

                Spacer()

                // Collapse button
                Button(action: { isCollapsed = true }) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 6)
            .background(Color(nsColor: .controlBackgroundColor))

            Divider()

            // Content
            ScrollView {
                switch selectedSection {
                case .branches:
                    BranchListView(viewModel: viewModel)
                case .remotes:
                    RemoteListView(viewModel: viewModel)
                }
            }
        }
        .background(Color(nsColor: .controlBackgroundColor))
    }
}

/// Section button in the left panel header
struct SectionButton: View {
    let title: String
    let icon: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 11))
                Text(title)
                    .font(.system(size: 11, weight: .medium))
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(isSelected ? Color.accentColor.opacity(0.2) : Color.clear)
            .foregroundColor(isSelected ? .accentColor : .secondary)
            .cornerRadius(4)
        }
        .buttonStyle(.plain)
    }
}

/// Left panel section enum
enum LeftPanelSection {
    case branches
    case remotes
}
