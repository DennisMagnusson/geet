import SwiftUI

/// Tab bar for switching between open repositories
struct TabBarView: View {
    @EnvironmentObject var repositoryManager: RepositoryManager
    @Binding var showingOpenPanel: Bool
    var viewModels: [RepositoryViewModel] = []

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 0) {
                ForEach(repositoryManager.repositories) { repo in
                    TabItemView(
                        repository: repo,
                        isActive: repositoryManager.activeRepository?.id == repo.id,
                        onSelect: { selectRepository(repo) },
                        onClose: { closeRepository(repo) }
                    )
                }

                // Add new tab button
                Button(action: { showingOpenPanel = true }) {
                    Image(systemName: "plus")
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)
                }
                .buttonStyle(.plain)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
            }
        }
        .background(Color(nsColor: .controlBackgroundColor))
        .frame(height: 36)
    }

    private func selectRepository(_ repository: Repository) {
        repositoryManager.activeRepository = repository
    }

    private func closeRepository(_ repository: Repository) {
        repositoryManager.closeRepository(repository)
    }
}

/// Individual tab item
struct TabItemView: View {
    let repository: Repository
    let isActive: Bool
    let onSelect: () -> Void
    let onClose: () -> Void

    @State private var isHovering = false

    var body: some View {
        HStack(spacing: 8) {
            // Repository icon
            Image(systemName: "folder.fill")
                .font(.system(size: 12))
                .foregroundColor(isActive ? .accentColor : .secondary)

            // Repository name
            Text(repository.name)
                .font(.system(size: 13))
                .lineLimit(1)

            // Close button
            if isHovering || isActive {
                Button(action: onClose) {
                    Image(systemName: "xmark")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundColor(.secondary)
                }
                .buttonStyle(.plain)
            } else {
                Color.clear
                    .frame(width: 12, height: 12)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(isActive ? Color(nsColor: .controlBackgroundColor) : Color.clear)
        .contentShape(Rectangle())
        .onHover { hovering in
            isHovering = hovering
        }
        .onTapGesture {
            onSelect()
        }
    }
}
