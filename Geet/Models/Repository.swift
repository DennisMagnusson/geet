import Foundation

/// Represents a Git repository
@Observable
class Repository: Identifiable, Equatable {
    let id: UUID
    let path: URL
    let name: String
    var remoteURL: URL?

    /// Current working branch
    var currentBranch: Branch?

    /// All local and remote branches
    var branches: [Branch] = []

    /// Recent commits
    var commits: [Commit] = []

    /// Current stashes
    var stashes: [Stash] = []

    /// Available remotes
    var remotes: [Remote] = []

    /// Working tree status
    var workingTreeStatus: WorkingTreeStatus?

    /// SHA of the current HEAD commit (updated even in detached HEAD state)
    var headSHA: String?

    init(path: URL) {
        self.id = UUID()
        self.path = path
        self.name = path.lastPathComponent
    }

    static func == (lhs: Repository, rhs: Repository) -> Bool {
        lhs.id == rhs.id
    }
}

/// Represents the current state of the working tree
struct WorkingTreeStatus {
    var stagedFiles: [FileChange] = []
    var unstagedFiles: [FileChange] = []
    var untrackedFiles: [FileChange] = []

    var hasChanges: Bool {
        !stagedFiles.isEmpty || !unstagedFiles.isEmpty || !untrackedFiles.isEmpty
    }
}
