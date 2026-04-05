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

    /// Selected stash graph entry (if any) — drives stash graph row selection
    @Published var selectedStashEntry: StashGraphEntry?

    /// Raw diff text for the selected stash (git stash show -p)
    @Published var stashDiff: String?

    /// Loading state for stash diff
    @Published var isLoadingStashDiff: Bool = false

    /// For commit message editing
    @Published var showingEditMessageAlert: Bool = false
    @Published var newCommitMessage: String = ""
    var editingCommit: Commit?

    /// Maps repository stashes to graph entries with layout data (all use lane 4)
    var stashGraphEntries: [StashGraphEntry] {
        let stashes = repository.stashes
        return stashes.enumerated().map { index, stash in
            StashGraphEntry(
                id: stash.id,
                stash: stash,
                lane: 4,
                isNewest: index == 0,
                isOldest: index == stashes.count - 1
            )
        }
    }

    /// Selected file for diff view
    @Published var selectedFile: FileChange?

    /// Whether the middle panel is showing diff or graph
    @Published var showingDiff: Bool = false

    /// Current diff result
    @Published var currentDiff: DiffResult?

    /// Commit message input
    @Published var commitMessage: String = ""

    /// Amend the most recent commit instead of creating a new one
    @Published var amendPreviousCommit: Bool = false

    /// Loading state
    @Published var isLoading: Bool = false

    /// Error message
    @Published var errorMessage: String?

    /// Git service instance
    private let gitService: GitService

    /// Repository manager
    private let repositoryManager: RepositoryManager

    init(repository: Repository, gitService: GitService = GitService(), repositoryManager: RepositoryManager) {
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
        selectedStashEntry = nil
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
        selectedStashEntry = stashGraphEntries.first { $0.stash.id == stash.id }

        // Load changed files and diff for the stash
        isLoadingStashDiff = true
        stashDiff = nil
        do {
            let files = try await gitService.getStashChangedFiles(
                stashRef: "stash@{\(stash.index)}",
                in: repository.path
            )
            if repository.stashes.contains(where: { $0.id == stash.id }) {
                var updatedStash = stash
                updatedStash.changedFiles = files
                // Update the stash in repository.stashes if found
                if let idx = repository.stashes.firstIndex(where: { $0.id == stash.id }) {
                    repository.stashes[idx] = updatedStash
                }
                selectedStashEntry = stashGraphEntries.first { $0.stash.id == stash.id }
            }
            let diffText = try await gitService.getStashDiff(
                stashRef: "stash@{\(stash.index)}",
                in: repository.path
            )
            stashDiff = diffText
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoadingStashDiff = false
    }

    /// Select a file to view diff
    func selectFile(_ file: FileChange, staged: Bool = false, commitSHA: String? = nil) async {
        selectedFile = file
        showingDiff = true

        do {
            if file.status == .untracked {
                currentDiff = nil
            } else if let sha = commitSHA {
                // Get diff for this specific file directly (avoids order mismatch between git diff-tree and git show)
                currentDiff = try await gitService.getDiffForCommitFile(file: file.path, commitSHA: sha, in: repository.path)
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

        if amendPreviousCommit {
            await repositoryManager.amendCommit(message: commitMessage)
        } else {
            await repositoryManager.commit(message: commitMessage)
        }
        commitMessage = ""
        amendPreviousCommit = false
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
        isLoading = true
        defer { isLoading = false }

        do {
            try await gitService.popStash(in: repository.path)
            await refresh()
        } catch {
            errorMessage = "Stash pop failed: \(error.localizedDescription)"
        }
    }

    /// Apply a stash by index (keeps the stash)
    func applyStash(at index: Int) async {
        isLoading = true
        defer { isLoading = false }

        do {
            try await gitService.applyStash(index: index, in: repository.path)
            await refresh()
        } catch {
            errorMessage = "Stash apply failed: \(error.localizedDescription)"
        }
    }

    /// Drop a stash by index
    func dropStash(at index: Int) async {
        isLoading = true
        defer { isLoading = false }

        do {
            try await gitService.dropStash(index: index, in: repository.path)
            await refresh()
        } catch {
            errorMessage = "Stash drop failed: \(error.localizedDescription)"
        }
    }

    /// Checkout a specific commit (detached HEAD)
    func checkoutCommit(_ sha: String) async {
        await repositoryManager.checkoutCommit(sha: sha)
        await refresh()
    }

    /// Prepare to edit a commit message
    func editCommitMessage(for commit: Commit) {
        editingCommit = commit
        newCommitMessage = commit.shortMessage
        showingEditMessageAlert = true
    }

    /// Confirm and apply the commit message edit
    func confirmEditMessage() async {
        guard let commit = editingCommit else { return }
        // Only allow amending the most recent commit
        guard repository.commits.first?.id == commit.id else {
            errorMessage = "Can only amend the most recent commit."
            showingEditMessageAlert = false
            editingCommit = nil
            return
        }
        do {
            try await gitService.amendCommit(message: newCommitMessage, in: repository.path)
            await refresh()
        } catch {
            errorMessage = error.localizedDescription
        }
        showingEditMessageAlert = false
        editingCommit = nil
    }

    /// Cherry-pick a commit by SHA
    func cherryPickCommit(_ sha: String) async {
        do {
            try await gitService.cherryPick(commits: [sha], in: repository.path)
            await refresh()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// Revert a commit by SHA
    func revertCommit(_ sha: String) async {
        do {
            try await gitService.revert(commits: [sha], in: repository.path)
            await refresh()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// Merge a branch into the current branch
    func merge(branch: String) async {
        isLoading = true
        defer { isLoading = false }

        do {
            try await gitService.merge(branch: branch, in: repository.path)
            await refresh()
        } catch {
            errorMessage = "Merge failed: \(error.localizedDescription)"
        }
    }

    /// Rebase the current branch onto another branch
    func rebase(onto branch: String) async {
        isLoading = true
        defer { isLoading = false }

        do {
            try await gitService.rebase(onto: branch, in: repository.path)
            await refresh()
        } catch {
            errorMessage = "Rebase failed: \(error.localizedDescription)"
        }
    }

    /// Clear selection
    func clearSelection() {
        selectedCommit = nil
        selectedStash = nil
        selectedStashEntry = nil
        stashDiff = nil
        isLoadingStashDiff = false
        selectedFile = nil
        showingDiff = false
        currentDiff = nil
    }

    /// Clear error
    func clearError() {
        errorMessage = nil
    }
}
