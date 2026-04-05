import SwiftUI
import AppKit

/// Main window view containing tab bar and repository panels
struct MainWindowView: View {
    @EnvironmentObject var repositoryManager: RepositoryManager
    @State private var showingOpenPanel = false
    @State private var repositoryViewModels: [UUID: RepositoryViewModel] = [:]

    var body: some View {
        VStack(spacing: 0) {
            // Toolbar
            ToolbarView(
                onOpenRepository: { showingOpenPanel = true },
                onRefresh: { refreshActiveRepository() }
            )

            Divider()

            if repositoryManager.repositories.isEmpty {
                EmptyStateView(onOpenRepository: { showingOpenPanel = true })
            } else {
                // Tab bar
                TabBarView(showingOpenPanel: $showingOpenPanel)

                Divider()

                // Active repository content
                if let activeRepo = repositoryManager.activeRepository,
                   let viewModel = repositoryViewModels[activeRepo.id] {
                    RepositoryContentView(viewModel: viewModel)
                }
            }
        }
        .frame(minWidth: 900, minHeight: 600)
        .fileImporter(
            isPresented: $showingOpenPanel,
            allowedContentTypes: [.folder],
            allowsMultipleSelection: false
        ) { result in
            handleOpenRepository(result: result)
        }
        .onChange(of: repositoryManager.activeRepository) { _, newRepo in
            updateViewModels()
        }
        .onAppear {
            updateViewModels()
        }
    }

    private func refreshActiveRepository() {
        guard let repo = repositoryManager.activeRepository,
              let viewModel = repositoryViewModels[repo.id] else { return }
        Task {
            await viewModel.refresh()
        }
    }

    private func handleOpenRepository(result: Result<[URL], Error>) {
        switch result {
        case .success(let urls):
            if let url = urls.first {
                Task {
                    try? await repositoryManager.openRepository(at: url)
                    updateViewModels()
                }
            }
        case .failure(let error):
            print("Error opening repository: \(error)")
        }
    }

    private func updateViewModels() {
        // Remove view models for closed repositories
        let openIds = Set(repositoryManager.repositories.map { $0.id })
        repositoryViewModels = repositoryViewModels.filter { openIds.contains($0.key) }

        // Add view models for new repositories
        for repo in repositoryManager.repositories {
            if repositoryViewModels[repo.id] == nil {
                repositoryViewModels[repo.id] = RepositoryViewModel(repository: repo, repositoryManager: .shared)
            } else {
                // Update repository reference
                repositoryViewModels[repo.id]?.repository = repo
            }
        }
    }
}

/// Repository content with three panels
struct RepositoryContentView: View {
    @ObservedObject var viewModel: RepositoryViewModel
    @State private var leftPanelWidth: CGFloat = 220
    @State private var isLeftPanelCollapsed = false

    var body: some View {
        VStack(spacing: 0) {
            // Error banner
            if let errorMessage = viewModel.errorMessage {
                ErrorBannerView(message: errorMessage) {
                    viewModel.clearError()
                }
                Divider()
            }

            HStack(spacing: 0) {
                // Left Panel - Branches and Remotes
                if !isLeftPanelCollapsed {
                    LeftPanelView(
                        viewModel: viewModel,
                        width: $leftPanelWidth
                    )
                    .frame(width: leftPanelWidth)

                    ResizableDivider()
                        .frame(width: 4)
                }

                // Middle Panel - Graph or Diff
                MiddlePanelView(viewModel: viewModel)

                // Right Panel - Files and Commit
                RightPanelView(viewModel: viewModel)
                    .frame(width: 300)
            }
        }
    }
}

/// Empty state when no repositories are open
struct EmptyStateView: View {
    let onOpenRepository: () -> Void

    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "arrow.down.doc")
                .font(.system(size: 60))
                .foregroundColor(.secondary)

            Text("No Repository Open")
                .font(.title2)
                .fontWeight(.semibold)

            Text("Open a Git repository to get started")
                .foregroundColor(.secondary)

            Button(action: onOpenRepository) {
                Label("Open Repository", systemImage: "folder")
            }
            .buttonStyle(.borderedProminent)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
