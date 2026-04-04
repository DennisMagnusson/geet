import Foundation
import SwiftUI
import Combine

/// View model for commit history management
@MainActor
class CommitViewModel: ObservableObject {
    /// All loaded commits
    @Published var commits: [Commit] = []

    /// Selected commit
    @Published var selectedCommit: Commit?

    /// Search filter
    @Published var searchText: String = ""

    /// Loading state
    @Published var isLoading: Bool = false

    /// Whether more commits can be loaded
    @Published var hasMoreCommits: Bool = true

    /// Commit limit per page
    private let pageSize: Int = 50

    /// Git service
    private let gitService: GitService

    /// Repository path
    private let repositoryPath: URL

    init(repositoryPath: URL, gitService: GitService = GitService()) {
        self.repositoryPath = repositoryPath
        self.gitService = gitService
    }

    // MARK: - Computed Properties

    /// Filtered commits based on search
    var filteredCommits: [Commit] {
        if searchText.isEmpty {
            return commits
        }
        return commits.filter { commit in
            commit.message.localizedCaseInsensitiveContains(searchText) ||
            commit.author.localizedCaseInsensitiveContains(searchText) ||
            commit.shortSHA.localizedCaseInsensitiveContains(searchText)
        }
    }

    // MARK: - Actions

    /// Load initial commits
    func loadCommits() async {
        isLoading = true
        defer { isLoading = false }

        do {
            commits = try await gitService.getCommits(in: repositoryPath, limit: pageSize)
            hasMoreCommits = commits.count >= pageSize
        } catch {
            print("Error loading commits: \(error)")
        }
    }

    /// Load more commits (pagination)
    func loadMoreCommits() async {
        guard !isLoading && hasMoreCommits else { return }

        isLoading = true
        defer { isLoading = false }

        do {
            let moreCommits = try await gitService.getCommits(
                in: repositoryPath,
                limit: pageSize,
                skip: commits.count
            )

            if moreCommits.isEmpty {
                hasMoreCommits = false
            } else {
                commits.append(contentsOf: moreCommits)
                hasMoreCommits = moreCommits.count >= pageSize
            }
        } catch {
            print("Error loading more commits: \(error)")
        }
    }

    /// Select a commit and load its details
    func selectCommit(_ commit: Commit) async {
        selectedCommit = commit

        // Load changed files if not already loaded
        if commit.changedFiles.isEmpty {
            do {
                let files = try await gitService.getChangedFiles(for: commit.sha, in: repositoryPath)
                if let index = commits.firstIndex(where: { $0.id == commit.id }) {
                    commits[index].changedFiles = files
                }
                selectedCommit = commits.first { $0.id == commit.id }
            } catch {
                print("Error loading commit files: \(error)")
            }
        }
    }

    /// Clear selection
    func clearSelection() {
        selectedCommit = nil
    }

    /// Refresh commits
    func refresh() async {
        commits = []
        hasMoreCommits = true
        await loadCommits()
    }
}
