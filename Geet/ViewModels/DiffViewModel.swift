import Foundation
import SwiftUI
import Combine

/// View model for diff display
@MainActor
class DiffViewModel: ObservableObject {
    /// Current diff result
    @Published var diff: DiffResult?

    /// Selected file
    @Published var selectedFile: FileChange?

    /// View mode (side-by-side or inline)
    @Published var viewMode: DiffViewMode = .sideBySide

    /// Whether to show line numbers
    @Published var showLineNumbers: Bool = true

    /// Loading state
    @Published var isLoading: Bool = false

    /// Whether the full file content is shown (expanded from diff hunks)
    @Published var isFullFileExpanded: Bool = false

    /// Git service
    private let gitService: GitService

    /// Repository path
    private let repositoryPath: URL

    init(repositoryPath: URL, gitService: GitService = GitService()) {
        self.repositoryPath = repositoryPath
        self.gitService = gitService
    }

    // MARK: - Computed Properties

    /// Total lines in the diff
    var totalLines: Int {
        diff?.hunks.reduce(0) { $0 + $1.lines.count } ?? 0
    }

    /// Whether the diff is for a binary file
    var isBinary: Bool {
        diff?.isBinary ?? false
    }

    /// Whether this is a new file
    var isNewFile: Bool {
        diff?.isNewFile ?? false
    }

    /// Whether this is a deleted file
    var isDeletedFile: Bool {
        diff?.isDeletedFile ?? false
    }

    // MARK: - Actions

    /// Load diff for a file
    func loadDiff(for file: FileChange, staged: Bool = false) async {
        selectedFile = file
        isLoading = true
        defer { isLoading = false }

        do {
            if file.status == .untracked {
                diff = nil
            } else if staged {
                diff = try await gitService.getStagedDiff(for: file.path, in: repositoryPath)
            } else {
                diff = try await gitService.getDiff(for: file.path, in: repositoryPath)
            }
        } catch {
            print("Error loading diff: \(error)")
        }
    }

    /// Load diff for a commit
    func loadCommitDiff(for sha: String) async {
        isLoading = true
        defer { isLoading = false }

        do {
            let diffs = try await gitService.getCommitDiff(for: sha, in: repositoryPath)
            // For commit view, we might want to aggregate or show first diff
            diff = diffs.first
        } catch {
            print("Error loading commit diff: \(error)")
        }
    }

    /// Clear diff
    func clear() {
        diff = nil
        selectedFile = nil
    }

    /// Toggle view mode
    func toggleViewMode() {
        viewMode = viewMode == .sideBySide ? .inline : .sideBySide
    }

    /// Toggle line numbers
    func toggleLineNumbers() {
        showLineNumbers.toggle()
    }

    /// Expand to show the full file content (not just diff hunks)
    func expandToFullFile() async {
        guard let file = selectedFile else { return }
        isLoading = true
        defer { isLoading = false }

        do {
            // Get the new content (working tree version)
            if file.status != .untracked {
                let newURL = repositoryPath.appendingPathComponent(file.path)
                if let content = try? String(contentsOf: newURL, encoding: .utf8) {
                    selectedFile?.newContent = content
                }
            }

            // Get the old content (HEAD version)
            if file.status == .modified || file.status == .deleted {
                let oldContent = try await gitService.getFileContent(path: file.path, at: "HEAD", in: repositoryPath)
                selectedFile?.oldContent = oldContent
            } else if file.status == .added {
                // New file has no old content
                selectedFile?.oldContent = nil
            } else if file.status == .renamed {
                // For renamed files, try to get the old content from HEAD
                let oldContent = try await gitService.getFileContent(path: file.path, at: "HEAD", in: repositoryPath)
                selectedFile?.oldContent = oldContent
            }

            isFullFileExpanded = true
        } catch {
            print("Error loading full file content: \(error)")
        }
    }

    /// Collapse back to the diff hunks view
    func collapseToDiff() {
        isFullFileExpanded = false
        // Clear cached content to free memory
        selectedFile?.oldContent = nil
        selectedFile?.newContent = nil
    }
}

/// Diff view mode
enum DiffViewMode: String, CaseIterable {
    case sideBySide = "Side by Side"
    case inline = "Inline"

    var icon: String {
        switch self {
        case .sideBySide: return "rectangle.split.2x1"
        case .inline: return "list.bullet"
        }
    }
}
