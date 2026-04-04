import Foundation

/// Parses git diff output into structured DiffResult objects
struct DiffParser {
    /// Parse a unified diff output
    func parseDiff(_ output: String, filePath: String) -> DiffResult {
        let lines = output.components(separatedBy: .newlines)
        var hunks: [DiffHunk] = []
        var currentHunk: DiffHunkBuilder?
        var isNewFile = false
        var isDeletedFile = false

        // Check if this is a new or deleted file
        if output.contains("--- /dev/null") {
            isNewFile = true
        }
        if output.contains("+++ /dev/null") {
            isDeletedFile = true
        }

        for line in lines {
            if line.hasPrefix("@@") {
                // Save previous hunk if exists
                if let hunk = currentHunk?.build() {
                    hunks.append(hunk)
                }

                // Parse new hunk header: @@ -oldStart,oldCount +newStart,newCount @@
                currentHunk = parseHunkHeader(line)
            } else if currentHunk != nil {
                currentHunk?.addLine(line)
            }
        }

        // Save last hunk
        if let hunk = currentHunk?.build() {
            hunks.append(hunk)
        }

        return DiffResult(
            filePath: filePath,
            hunks: hunks,
            isNewFile: isNewFile,
            isDeletedFile: isDeletedFile
        )
    }

    /// Parse commit diff output (from git show)
    func parseCommitDiff(_ output: String) -> [DiffResult] {
        var results: [DiffResult] = []
        let lines = output.components(separatedBy: .newlines)

        var currentFile: String?
        var currentDiffLines: [String] = []

        for line in lines {
            // Check for end of diff section (blank line between diffs, or new commit)
            let isBlankLine = line.isEmpty
            let isNewCommit = line.hasPrefix("commit ")
            let isNewDiff = line.hasPrefix("diff --git")

            if (isBlankLine || isNewCommit) && currentFile != nil {
                // Only save if we have actual diff content (at least one @@ hunk marker)
                if !currentDiffLines.isEmpty && currentDiffLines.contains(where: { $0.hasPrefix("@@") }) {
                    let diffText = currentDiffLines.joined(separator: "\n")
                    results.append(parseDiff(diffText, filePath: currentFile!))
                }
                currentFile = nil
                currentDiffLines = []
            }

            if isNewDiff {
                // Extract file path from "diff --git a/path b/path"
                let parts = line.components(separatedBy: " ")
                if parts.count >= 4 {
                    currentFile = parts[3].replacingOccurrences(of: "b/", with: "")
                }
            } else if currentFile != nil {
                currentDiffLines.append(line)
            }
        }

        // Don't forget the last file
        if let file = currentFile, !currentDiffLines.isEmpty && currentDiffLines.contains(where: { $0.hasPrefix("@@") }) {
            let diffText = currentDiffLines.joined(separator: "\n")
            results.append(parseDiff(diffText, filePath: file))
        }

        return results
    }

    /// Parse hunk header and create a builder
    private func parseHunkHeader(_ line: String) -> DiffHunkBuilder? {
        // Format: @@ -oldStart[,oldCount] +newStart[,newCount] @@ [header]
        let pattern = #"@@ -(\d+)(?:,(\d+))? \+(\d+)(?:,(\d+))? @@"#
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let match = regex.firstMatch(in: line, range: NSRange(line.startIndex..., in: line)) else {
            return nil
        }

        let oldStart = Int(line[Range(match.range(at: 1), in: line)!]) ?? 1
        let oldCount = match.range(at: 2).location != NSNotFound ?
            Int(line[Range(match.range(at: 2), in: line)!]) ?? 1 : 1
        let newStart = Int(line[Range(match.range(at: 3), in: line)!]) ?? 1
        let newCount = match.range(at: 4).location != NSNotFound ?
            Int(line[Range(match.range(at: 4), in: line)!]) ?? 1 : 1

        // Find the second "@" (closing marker) and get text after it
        // Safe extraction of header text after "@@ ... @@"
        let headerEnd = line.lastIndex(of: "@") ?? line.endIndex
        let safeHeaderStart = line.index(headerEnd, offsetBy: 2, limitedBy: line.endIndex) ?? line.endIndex
        let header = String(line[safeHeaderStart...]).trimmingCharacters(in: .whitespaces)

        return DiffHunkBuilder(
            oldStart: oldStart,
            oldCount: oldCount,
            newStart: newStart,
            newCount: newCount,
            header: header
        )
    }
}

/// Helper class to build DiffHunk objects
private class DiffHunkBuilder {
    let oldStart: Int
    let oldCount: Int
    let newStart: Int
    let newCount: Int
    let header: String
    var lines: [DiffLine] = []

    private var currentOldLine: Int
    private var currentNewLine: Int

    init(oldStart: Int, oldCount: Int, newStart: Int, newCount: Int, header: String) {
        self.oldStart = oldStart
        self.oldCount = oldCount
        self.newStart = newStart
        self.newCount = newCount
        self.header = header
        self.currentOldLine = oldStart
        self.currentNewLine = newStart
    }

    func addLine(_ line: String) {
        let type: DiffLineType
        var content = line
        var oldNum: Int?
        var newNum: Int?

        if line.hasPrefix("+") {
            type = .addition
            content = String(line.dropFirst())
            newNum = currentNewLine
            currentNewLine += 1
        } else if line.hasPrefix("-") {
            type = .deletion
            content = String(line.dropFirst())
            oldNum = currentOldLine
            currentOldLine += 1
        } else if line.hasPrefix(" ") {
            type = .context
            content = String(line.dropFirst())
            oldNum = currentOldLine
            newNum = currentNewLine
            currentOldLine += 1
            currentNewLine += 1
        } else {
            type = .context
            oldNum = currentOldLine
            newNum = currentNewLine
            currentOldLine += 1
            currentNewLine += 1
        }

        lines.append(DiffLine(content: content, type: type, oldLineNumber: oldNum, newLineNumber: newNum))
    }

    func build() -> DiffHunk {
        return DiffHunk(
            oldStart: oldStart,
            oldCount: oldCount,
            newStart: newStart,
            newCount: newCount,
            header: header,
            lines: lines
        )
    }
}
