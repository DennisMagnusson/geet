import Foundation

/// Represents a Git branch
struct Branch: Identifiable, Hashable {
    let id: UUID
    let name: String
    let isRemote: Bool
    let isCurrent: Bool
    var trackingBranch: String?
    var lastCommitSHA: String?

    /// The remote this branch belongs to (for remote branches)
    var remoteName: String?

    init(name: String, isRemote: Bool = false, isCurrent: Bool = false, trackingBranch: String? = nil, lastCommitSHA: String? = nil, remoteName: String? = nil) {
        self.id = UUID()
        self.name = name
        self.isRemote = isRemote
        self.isCurrent = isCurrent
        self.trackingBranch = trackingBranch
        self.lastCommitSHA = lastCommitSHA
        self.remoteName = remoteName
    }

    /// Display name (without remote prefix for remote branches)
    var displayName: String {
        if isRemote, let remote = remoteName {
            return name.replacingOccurrences(of: "\(remote)/", with: "")
        }
        return name
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }

    static func == (lhs: Branch, rhs: Branch) -> Bool {
        lhs.id == rhs.id
    }
}
