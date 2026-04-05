import Foundation
import Combine

/// Manages open repositories and coordinates between them
@MainActor
class RepositoryManager: ObservableObject {
    /// Singleton instance for app-wide access
    static let shared = RepositoryManager()

    /// All currently open repositories
    @Published private(set) var repositories: [Repository] = []

    /// Currently active repository
    @Published var activeRepository: Repository?

    /// Recently opened repositories
    @Published private(set) var recentRepositories: [URL] = []

    /// Git service for operations
    private let gitService: GitService

    /// Lane assigner for commit graph layout
    private let laneAssigner: LaneAssigner

    /// File manager for directory operations
    private let fileManager = FileManager.default

    /// User defaults key for recent repositories
    private let recentReposKey = "Geet.RecentRepositories"

    init(gitService: GitService = GitService(), laneAssigner: LaneAssigner = LaneAssigner()) {
        self.gitService = gitService
        self.laneAssigner = laneAssigner
        loadRecentRepositories()
    }

    // MARK: - Repository Management

    /// Open a repository at the given path
    func openRepository(at path: URL) async throws {
        // Check if already open
        if repositories.contains(where: { $0.path == path }) {
            activeRepository = repositories.first { $0.path == path }
            return
        }

        // Verify it's a git repository
        guard try await gitService.isRepository(at: path) else {
            throw RepositoryError.notAGitRepository
        }

        // Create repository model
        let repo = Repository(path: path)

        // Load initial data
        async let branches = gitService.getBranches(in: path)
        async let status = gitService.getStatus(in: path)
        async let commits = gitService.getCommits(in: path, limit: 50)
        async let remotes = gitService.getRemotes(in: path)
        async let stashes = gitService.getStashes(in: path)

        let (allBranches, workingTreeStatus, commitHistory, remoteList, stashList) = try await (branches, status, commits, remotes, stashes)

        repo.branches = allBranches
        // Assign lanes and branches to commits
        repo.commits = laneAssigner.assignLanes(to: commitHistory, branches: allBranches)
        // Populate branch names on tip commits
        assignBranchNames(to: &repo.commits, from: allBranches)
        print("[DEBUG] RepositoryManager.openRepository: assigned \(commitHistory.count) commits")
        repo.remotes = remoteList
        repo.stashes = stashList
        repo.workingTreeStatus = workingTreeStatus
        repo.currentBranch = allBranches.first { $0.isCurrent }
        repo.remoteURL = try? await gitService.getRemoteURL(in: path)
        repo.headSHA = try? await gitService.getHeadSHA(in: path)

        repositories.append(repo)
        activeRepository = repo

        // Add to recent
        addToRecent(path)
    }

    /// Close a repository
    func closeRepository(_ repository: Repository) {
        repositories.removeAll { $0.id == repository.id }

        if activeRepository?.id == repository.id {
            activeRepository = repositories.first
        }
    }

    /// Refresh the active repository data
    func refreshActiveRepository() async {
        guard let repo = activeRepository else { return }
        await refreshRepository(repo)
    }

    /// Refresh a specific repository
    func refreshRepository(_ repository: Repository) async {
        do {
            let branches = try await gitService.getBranches(in: repository.path)
            let status = try await gitService.getStatus(in: repository.path)
            let commits = try await gitService.getCommits(in: repository.path, limit: 50)
            let remotes = try await gitService.getRemotes(in: repository.path)
            let stashes = try await gitService.getStashes(in: repository.path)

            // Update repository properties directly
            // Since Repository is a class shared with view models, changes are automatically visible
            repository.branches = branches
            // Assign lanes and branches to commits
            var updatedCommits = laneAssigner.assignLanes(to: commits, branches: branches)
            // Populate branch names on tip commits
            assignBranchNames(to: &updatedCommits, from: branches)
            repository.commits = updatedCommits
            repository.remotes = remotes
            repository.stashes = stashes
            repository.workingTreeStatus = status
            repository.currentBranch = branches.first { $0.isCurrent }
            repository.headSHA = try? await gitService.getHeadSHA(in: repository.path)
        } catch {
            print("Error refreshing repository: \(error)")
        }
    }

    // MARK: - Helper Methods

    /// Populate commit.branches by matching branch tip SHAs to commits
    private func assignBranchNames(to commits: inout [Commit], from branches: [Branch]) {
        // Build a map of SHA -> branch names for tip commits
        var branchTips: [String: [String]] = [:]
        for branch in branches {
            if let sha = branch.lastCommitSHA {
                let name = branch.name + (branch.isCurrent ? " (current)" : "")
                branchTips[sha, default: []].append(name)
            }
        }

        // Assign branch names to matching commits
        for i in commits.indices {
            if let names = branchTips[commits[i].sha] {
                commits[i].branches = names
            }
        }
    }

    // MARK: - Git Operations

    /// Fetch from remotes
    func fetch() async {
        guard let repo = activeRepository else { return }
        do {
            try await gitService.fetch(in: repo.path)
            await refreshRepository(repo)
        } catch {
            print("Fetch error: \(error)")
        }
    }

    /// Push to remote
    func push(force: Bool = false) async {
        guard let repo = activeRepository,
              let branch = repo.currentBranch,
              let remote = repo.remotes.first else { return }

        do {
            try await gitService.push(to: remote.name, branch: branch.name, force: force, in: repo.path)
        } catch {
            print("Push error: \(error)")
        }
    }

    /// Create a stash
    func stash(message: String? = nil) async {
        guard let repo = activeRepository else { return }
        do {
            try await gitService.stash(message: message, in: repo.path)
            await refreshRepository(repo)
        } catch {
            print("Stash error: \(error)")
        }
    }

    /// Pop the most recent stash
    func popStash() async {
        guard let repo = activeRepository else { return }
        do {
            try await gitService.popStash(in: repo.path)
            await refreshRepository(repo)
        } catch {
            print("Pop stash error: \(error)")
        }
    }

    /// Apply a stash by index (keeps the stash in the list)
    func applyStash(at index: Int) async {
        guard let repo = activeRepository else { return }
        do {
            try await gitService.applyStash(index: index, in: repo.path)
            await refreshRepository(repo)
        } catch {
            print("Apply stash error: \(error)")
        }
    }

    /// Checkout a branch
    func checkout(branch: Branch) async {
        guard let repo = activeRepository else { return }
        do {
            try await gitService.checkout(branch: branch.name, in: repo.path)
            await refreshRepository(repo)
        } catch {
            print("Checkout error: \(error)")
        }
    }

    /// Checkout a specific commit (detached HEAD)
    func checkoutCommit(sha: String) async {
        guard let repo = activeRepository else { return }
        do {
            try await gitService.checkoutCommit(sha: sha, in: repo.path)
            await refreshRepository(repo)
        } catch {
            print("Checkout commit error: \(error)")
        }
    }

    /// Stage files
    func stage(files: [String]) async {
        guard let repo = activeRepository else { return }
        do {
            try await gitService.stage(files: files, in: repo.path)
            await refreshRepository(repo)
        } catch {
            print("Stage error: \(error)")
        }
    }

    /// Unstage files
    func unstage(files: [String]) async {
        guard let repo = activeRepository else { return }
        do {
            try await gitService.unstage(files: files, in: repo.path)
            await refreshRepository(repo)
        } catch {
            print("Unstage error: \(error)")
        }
    }

    /// Commit staged changes
    func commit(message: String) async {
        guard let repo = activeRepository else { return }
        do {
            try await gitService.commit(message: message, in: repo.path)
            await refreshRepository(repo)
        } catch {
            print("Commit error: \(error)")
        }
    }

    /// Amend the most recent commit with a new message (and any staged changes)
    func amendCommit(message: String) async {
        guard let repo = activeRepository else { return }
        do {
            try await gitService.amendCommit(message: message, in: repo.path)
            await refreshRepository(repo)
        } catch {
            print("Amend error: \(error)")
        }
    }

    /// Create a new branch and switch to it
    func createBranch(name: String) async {
        guard let repo = activeRepository else { return }
        do {
            try await gitService.createBranch(named: name, in: repo.path)
            await refreshRepository(repo)
        } catch {
            print("Create branch error: \(error)")
        }
    }

    /// Delete a branch
    func deleteBranch(name: String, force: Bool = false) async {
        guard let repo = activeRepository else { return }
        do {
            try await gitService.deleteBranch(named: name, force: force, in: repo.path)
            await refreshRepository(repo)
        } catch {
            print("Delete branch error: \(error)")
        }
    }

    /// Drop a stash by index
    func dropStash(at index: Int) async {
        guard let repo = activeRepository else { return }
        do {
            try await gitService.dropStash(index: index, in: repo.path)
            await refreshRepository(repo)
        } catch {
            print("Drop stash error: \(error)")
        }
    }

    /// Remove a remote
    func removeRemote(name: String) async {
        guard let repo = activeRepository else { return }
        do {
            try await gitService.removeRemote(named: name, in: repo.path)
            await refreshRepository(repo)
        } catch {
            print("Remove remote error: \(error)")
        }
    }

    /// Merge a branch into the current branch
    func merge(branch: String) async {
        guard let repo = activeRepository else { return }
        do {
            try await gitService.merge(branch: branch, in: repo.path)
            await refreshRepository(repo)
        } catch {
            print("Merge error: \(error)")
        }
    }

    /// Rebase the current branch onto another branch
    func rebase(onto branch: String) async {
        guard let repo = activeRepository else { return }
        do {
            try await gitService.rebase(onto: branch, in: repo.path)
            await refreshRepository(repo)
        } catch {
            print("Rebase error: \(error)")
        }
    }

    // MARK: - Recent Repositories

    /// Add a repository to recent list
    private func addToRecent(_ path: URL) {
        recentRepositories.removeAll { $0 == path }
        recentRepositories.insert(path, at: 0)

        // Keep only last 10
        if recentRepositories.count > 10 {
            recentRepositories = Array(recentRepositories.prefix(10))
        }

        saveRecentRepositories()
    }

    /// Load recent repositories from UserDefaults
    private func loadRecentRepositories() {
        if let urls = UserDefaults.standard.array(forKey: recentReposKey) as? [String] {
            recentRepositories = urls.compactMap { URL(fileURLWithPath: $0) }
        }
    }

    /// Save recent repositories to UserDefaults
    private func saveRecentRepositories() {
        let paths = recentRepositories.map { $0.path }
        UserDefaults.standard.set(paths, forKey: recentReposKey)
    }
}

/// Repository-related errors
enum RepositoryError: LocalizedError {
    case notAGitRepository
    case pathNotFound
    case permissionDenied

    var errorDescription: String? {
        switch self {
        case .notAGitRepository:
            return "The selected folder is not a Git repository."
        case .pathNotFound:
            return "The repository path could not be found."
        case .permissionDenied:
            return "Permission denied to access the repository."
        }
    }
}
