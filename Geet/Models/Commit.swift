import Foundation
import SwiftUI

/// Represents a Git commit
struct Commit: Identifiable, Hashable {
    let id: UUID
    let sha: String
    let shortSHA: String
    let message: String
    let author: String
    let authorEmail: String
    let date: Date
    let parentSHAs: [String]
    var changedFiles: [FileChange]

    /// Branch lane position for graph visualization
    var lane: Int?
    var column: Int?

    /// Whether this commit is the current HEAD
    var isHead: Bool = false

    /// Branch names that point to this commit (for graph display)
    var branches: [String] = []

    /// Color for this commit's branch line
    var branchColor: Color = .accentColor

    init(sha: String, message: String, author: String, authorEmail: String, date: Date, parentSHAs: [String] = [], changedFiles: [FileChange] = []) {
        self.id = UUID()
        self.sha = sha
        self.shortSHA = String(sha.prefix(7))
        self.message = message
        self.author = author
        self.authorEmail = authorEmail
        self.date = date
        self.parentSHAs = parentSHAs
        self.changedFiles = changedFiles
    }

    /// First line of commit message
    var shortMessage: String {
        message.components(separatedBy: .newlines).first ?? message
    }

    /// Full date formatted for display
    var formattedDate: String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }

    static func == (lhs: Commit, rhs: Commit) -> Bool {
        lhs.id == rhs.id
    }
}
