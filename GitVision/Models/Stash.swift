import Foundation

/// Represents a Git stash entry
struct Stash: Identifiable, Hashable {
    let id: UUID
    let index: Int
    let message: String
    let sha: String
    let parentSHA: String
    var changedFiles: [FileChange] = []

    init(index: Int, message: String, sha: String, parentSHA: String, changedFiles: [FileChange] = []) {
        self.id = UUID()
        self.index = index
        self.message = message
        self.sha = sha
        self.parentSHA = parentSHA
        self.changedFiles = changedFiles
    }

    /// Display message (stash description without "WIP on" prefix)
    var displayMessage: String {
        message
    }

    /// Short SHA for display
    var shortSHA: String {
        String(sha.prefix(7))
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }

    static func == (lhs: Stash, rhs: Stash) -> Bool {
        lhs.id == rhs.id
    }
}
