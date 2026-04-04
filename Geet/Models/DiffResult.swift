import Foundation

/// Represents a parsed diff result
struct DiffResult: Identifiable {
    let id: UUID
    let filePath: String
    let oldPath: String?
    let newPath: String?
    let hunks: [DiffHunk]
    let isBinary: Bool
    let isNewFile: Bool
    let isDeletedFile: Bool
    let isRenamedFile: Bool

    init(filePath: String, oldPath: String? = nil, newPath: String? = nil, hunks: [DiffHunk] = [], isBinary: Bool = false, isNewFile: Bool = false, isDeletedFile: Bool = false, isRenamedFile: Bool = false) {
        self.id = UUID()
        self.filePath = filePath
        self.oldPath = oldPath
        self.newPath = newPath
        self.hunks = hunks
        self.isBinary = isBinary
        self.isNewFile = isNewFile
        self.isDeletedFile = isDeletedFile
        self.isRenamedFile = isRenamedFile
    }
}

/// A hunk in a diff (a contiguous block of changes)
struct DiffHunk: Identifiable {
    let id: UUID
    let oldStart: Int
    let oldCount: Int
    let newStart: Int
    let newCount: Int
    let header: String
    let lines: [DiffLine]

    init(oldStart: Int, oldCount: Int, newStart: Int, newCount: Int, header: String, lines: [DiffLine]) {
        self.id = UUID()
        self.oldStart = oldStart
        self.oldCount = oldCount
        self.newStart = newStart
        self.newCount = newCount
        self.header = header
        self.lines = lines
    }

    /// Total lines in this hunk
    var lineCount: Int {
        lines.count
    }
}

/// A single line in a diff
struct DiffLine: Identifiable {
    let id: UUID
    let content: String
    let type: DiffLineType
    let oldLineNumber: Int?
    let newLineNumber: Int?

    init(content: String, type: DiffLineType, oldLineNumber: Int? = nil, newLineNumber: Int? = nil) {
        self.id = UUID()
        self.content = content
        self.type = type
        self.oldLineNumber = oldLineNumber
        self.newLineNumber = newLineNumber
    }
}

/// Type of diff line
enum DiffLineType {
    case context
    case addition
    case deletion
    case header

    var prefix: String {
        switch self {
        case .context: return " "
        case .addition: return "+"
        case .deletion: return "-"
        case .header: return ""
        }
    }

    var backgroundColor: String {
        switch self {
        case .context: return "clear"
        case .addition: return "green.opacity(0.2)"
        case .deletion: return "red.opacity(0.2)"
        case .header: return "gray.opacity(0.3)"
        }
    }
}
