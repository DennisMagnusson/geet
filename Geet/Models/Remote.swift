import Foundation

/// Represents a Git remote
struct Remote: Identifiable, Hashable {
    let id: UUID
    let name: String
    let fetchURL: URL
    var pushURL: URL?

    init(name: String, fetchURL: URL, pushURL: URL? = nil) {
        self.id = UUID()
        self.name = name
        self.fetchURL = fetchURL
        self.pushURL = pushURL
    }

    /// Display URL (prefer push URL if available)
    var displayURL: URL {
        pushURL ?? fetchURL
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }

    static func == (lhs: Remote, rhs: Remote) -> Bool {
        lhs.id == rhs.id
    }
}
