import Foundation

/// Represents a changed file in the repository
struct FileChange: Identifiable, Hashable {
    let id: UUID
    let path: String
    let status: FileStatus
    var oldContent: String?
    var newContent: String?

    init(path: String, status: FileStatus, oldContent: String? = nil, newContent: String? = nil) {
        self.id = UUID()
        self.path = path
        self.status = status
        self.oldContent = oldContent
        self.newContent = newContent
    }

    /// File name without path
    var fileName: String {
        (path as NSString).lastPathComponent
    }

    /// Directory path
    var directory: String {
        (path as NSString).deletingLastPathComponent
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }

    static func == (lhs: FileChange, rhs: FileChange) -> Bool {
        lhs.id == rhs.id
    }
}

/// File change status
enum FileStatus: String, CaseIterable {
    case added = "A"
    case modified = "M"
    case deleted = "D"
    case renamed = "R"
    case copied = "C"
    case untracked = "?"
    case unmerged = "U"

    var displayName: String {
        switch self {
        case .added: return "Added"
        case .modified: return "Modified"
        case .deleted: return "Deleted"
        case .renamed: return "Renamed"
        case .copied: return "Copied"
        case .untracked: return "Untracked"
        case .unmerged: return "Unmerged"
        }
    }

    var icon: String {
        switch self {
        case .added: return "plus"
        case .modified: return "pencil"
        case .deleted: return "minus"
        case .renamed: return "arrow.right"
        case .copied: return "doc.on.doc"
        case .untracked: return "questionmark.circle"
        case .unmerged: return "exclamationmark.triangle"
        }
    }

    var color: String {
        switch self {
        case .added: return "green"
        case .modified: return "orange"
        case .deleted: return "red"
        case .renamed: return "blue"
        case .copied: return "purple"
        case .untracked: return "gray"
        case .unmerged: return "yellow"
        }
    }
}
