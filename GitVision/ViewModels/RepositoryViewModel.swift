import Foundation
import SwiftUI
import Combine

/// View model for a single repository tab
@MainActor
class RepositoryViewModel: ObservableObject {
    /// The repository this view model manages
    var repository: Repository

    /// Selected branch (if any)
    @Published var selectedBranch: Branch?

    /// Selected commit (if any)
    @Published var selectedCommit: Commit?

    /// Selected stash (if any)
    @Published var selectedStash: Stash?

    /// Selected file for diff view
    @Published var selectedFile: FileChange?

    /// Whether the middle panel is showing diff or graph
    @Published var showingDiff: Bool = false

    /// Current diff result
    @Published var currentDiff: DiffResult?

    /// Commit message input
    @Published var commitMessage: String = ""

    /// Loading state
    @Published var isLoading: Bool = false

    /// Error message
    @Published var errorMessage: String?

    /// Git service instance
    private let gitService: GitService

    /// Repository manager
    private let repositoryManager: RepositoryManager

    init(repository: Repository, gitService: GitService = GitService(), repositoryManager: RepositoryManager = .shared) {
        self.repository = repository
        self.gitService = gitService
        self.repositoryManager = repositoryManager
    }

    // MARK: - Actions

    /// Refresh repository data
    func refresh() async {
        isLoading = true
        defer { isLoading = false }

        await repositoryManager.refreshRepository(repository)
    }

    /// Select a branch
    func selectBranch(_ branch: Branch) async {
        selectedBranch = branch
    }

    /// Select a commit and load its details
    func selectCommit(_ commit: Commit) async {
        selectedCommit = commit
        selectedStash = nil
        showingDiff = false

        // Load changed files for the commit
        do {
            let files = try await gitService.getChangedFiles(for: commit.sha, in: repository.path)
            if let index = repository.commits.firstIndex(where: { $0.id == commit.id }) {
                repository.commits[index].changedFiles = files
            }
            selectedCommit = repository.commits.first { $0.id == commit.id }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// Select a stash
    func selectStash(_ stash: Stash) async {
        selectedStash = stash
        selectedCommit = nil
        showingDiff = false
    }

    /// Select a file to view diff
    func selectFile(_ file: FileChange, staged: Bool = false, commitSHA: String? = nil) async {
        selectedFile = file
        showingDiff = true

        do {
            if file.status == .untracked {
                currentDiff = nil
            } else if let sha = commitSHA {
                // Get diff for commit
                let diffs = try await gitService.getCommitDiff(for: sha, in: repository.path)
                currentDiff = diffs.first { $0.filePath == file.path || $0.oldPath == file.path || $0.newPath == file.path }
            } else if staged {
                currentDiff = try await gitService.getStagedDiff(for: file.path, in: repository.path)
            } else {
                currentDiff = try await gitService.getDiff(for: file.path, in: repository.path)
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// Stage a file
    func stageFile(_ file: FileChange) async {
        await repositoryManager.stage(files: [file.path])
        await refresh()
    }

    /// Stage multiple files
    func stageFiles(_ files: [FileChange]) async {
        await repositoryManager.stage(files: files.map { $0.path })
        await refresh()
    }

    /// Unstage a file
    func unstageFile(_ file: FileChange) async {
        await repositoryManager.unstage(files: [file.path])
        await refresh()
    }

    /// Unstage all files
    func unstageAllFiles() async {
        guard let status = repository.workingTreeStatus else { return }
        let files = status.stagedFiles.map { $0.path }
        if !files.isEmpty {
            await repositoryManager.unstage(files: files)
            await refresh()
        }
    }

    /// Commit staged changes
    func commit() async {
        guard !commitMessage.isEmpty else {
            errorMessage = "Please enter a commit message"
            return
        }

        await repositoryManager.commit(message: commitMessage)
        commitMessage = ""
        await refresh()
    }

    /// Checkout a branch
    func checkoutBranch(_ branch: Branch) async {
        await repositoryManager.checkout(branch: branch)
        await refresh()
    }

    /// Fetch from remotes
    func fetch() async {
        isLoading = true
        defer { isLoading = false }

        await repositoryManager.fetch()
    }

    /// Push to remote
    func push(force: Bool = false) async {
        isLoading = true
        defer { isLoading = false }

        await repositoryManager.push(force: force)
    }

    /// Create stash
    func stash(message: String? = nil) async {
        await repositoryManager.stash(message: message)
        await refresh()
    }

    /// Pop stash
    func popStash() async {
        await repositoryManager.popStash()
        await refresh()
    }

    /// Clear selection
    func clearSelection() {
        selectedCommit = nil
        selectedStash = nil
        selectedFile = nil
        showingDiff = false
        currentDiff = nil
    }

    /// Clear error
    func clearError() {
        errorMessage = nil
    }
}
