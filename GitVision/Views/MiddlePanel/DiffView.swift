import SwiftUI

/// Side-by-side diff view for a file or stash
struct DiffView: View {
    let diff: DiffResult?
    let file: FileChange?
    let isLoading: Bool

    /// Optional stash entry to show a stash-level diff
    let stashEntry: StashGraphEntry?
    /// Raw diff text for the selected stash
    let stashDiff: String?
    /// Loading state for stash diff
    let isLoadingStashDiff: Bool

    @State private var viewMode: DiffViewMode = .inline

    init(
        diff: DiffResult?,
        file: FileChange?,
        isLoading: Bool,
        stashEntry: StashGraphEntry? = nil,
        stashDiff: String? = nil,
        isLoadingStashDiff: Bool = false
    ) {
        self.diff = diff
        self.file = file
        self.isLoading = isLoading
        self.stashEntry = stashEntry
        self.stashDiff = stashDiff
        self.isLoadingStashDiff = isLoadingStashDiff
    }

    var body: some View {
        VStack(spacing: 0) {
            // View mode toolbar
            if (diff != nil || stashEntry != nil) && !(isLoading || isLoadingStashDiff) {
                HStack {
                    Spacer()
                    Picker("View Mode", selection: $viewMode) {
                        ForEach(DiffViewMode.allCases, id: \.self) { mode in
                            Label(mode.rawValue, systemImage: mode.icon)
                                .tag(mode)
                        }
                    }
                    .pickerStyle(.segmented)
                    .frame(width: 200)
                    .padding(.trailing, 8)
                }
                .padding(.vertical, 4)
                .background(Color(nsColor: .textBackgroundColor))
            }

            // Diff content
            Group {
                if isLoading || isLoadingStashDiff {
                    ProgressView()
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if let entry = stashEntry {
                    // Stash diff view
                    StashDiffContentView(
                        entry: entry,
                        diffText: stashDiff,
                        viewMode: viewMode
                    )
                } else if let file = file {
                    if file.status == .untracked {
                        // Untracked file view
                        UntrackedFileView(file: file)
                    } else if let diff = diff {
                        if diff.isBinary {
                            // Binary file view
                            BinaryFileView(file: file)
                        } else {
                            // Diff content based on view mode
                            DiffContentView(diff: diff, viewMode: viewMode)
                        }
                    } else {
                        // No diff available
                        NoDiffView()
                    }
                } else {
                    NoDiffView()
                }
            }
        }
    }
}

// MARK: - Stash Diff Content

/// Content view for stash-level diff (shows raw unified diff text or inline parsed diff)
struct StashDiffContentView: View {
    let entry: StashGraphEntry
    let diffText: String?
    let viewMode: DiffViewMode

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                // Stash diff header
                StashDiffHeaderView(entry: entry)

                Divider()

                // Diff content
                if let text = diffText, !text.isEmpty {
                    switch viewMode {
                    case .inline:
                        UnifiedStashDiffView(text: text)
                    case .sideBySide:
                        UnifiedStashDiffView(text: text)
                    }
                } else {
                    NoDiffView()
                }
            }
        }
    }
}

/// Header for stash diff showing the stash identifier and file count
struct StashDiffHeaderView: View {
    let entry: StashGraphEntry

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "archivebox")
                .foregroundColor(.orange)
                .font(.system(size: 13, weight: .semibold))

            Text("stash@{\(entry.stash.index)}")
                .font(.system(size: 12, weight: .semibold, design: .monospaced))
                .foregroundColor(.orange)

            Text(entry.stash.displayMessage)
                .font(.system(size: 12))
                .foregroundColor(.primary)
                .lineLimit(1)

            Spacer()

            if !entry.stash.changedFiles.isEmpty {
                HStack(spacing: 4) {
                    Image(systemName: "doc")
                        .font(.system(size: 11))
                    Text("\(entry.stash.changedFiles.count) files")
                        .font(.system(size: 11))
                }
                .foregroundColor(.secondary)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(Color.orange.opacity(0.06))
    }
}

/// Displays the raw unified diff text from git stash show -p
struct UnifiedStashDiffView: View {
    let text: String

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(text.components(separatedBy: "\n"), id: \.self) { line in
                UnifiedDiffLineView(line: line)
            }
        }
        .padding(8)
    }
}

/// Single line in a unified stash diff view
struct UnifiedDiffLineView: View {
    let line: String

    private var lineColor: Color {
        if line.hasPrefix("+") && !line.hasPrefix("+++") {
            return .green
        } else if line.hasPrefix("-") && !line.hasPrefix("---") {
            return .red
        } else if line.hasPrefix("@@") {
            return .accentColor
        } else if line.hasPrefix("diff") || line.hasPrefix("index") || line.hasPrefix("---") || line.hasPrefix("+++") {
            return .secondary
        } else {
            return .primary
        }
    }

    private var lineBackground: Color {
        if line.hasPrefix("+") && !line.hasPrefix("+++") {
            return Color.green.opacity(0.1)
        } else if line.hasPrefix("-") && !line.hasPrefix("---") {
            return Color.red.opacity(0.1)
        } else if line.hasPrefix("@@") {
            return Color.accentColor.opacity(0.08)
        } else if line.hasPrefix("diff") || line.hasPrefix("index") || line.hasPrefix("---") || line.hasPrefix("+++") {
            return Color.gray.opacity(0.1)
        } else {
            return .clear
        }
    }

    var body: some View {
        HStack(spacing: 0) {
            Text(line)
                .font(.system(size: 11, design: .monospaced))
                .foregroundColor(lineColor)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, 4)
        .padding(.vertical, 1)
        .background(lineBackground)
        .frame(minHeight: 16)
    }
}

/// Content view for diff with lines
struct DiffContentView: View {
    let diff: DiffResult
    let viewMode: DiffViewMode

    var body: some View {
        ScrollView {
            switch viewMode {
            case .sideBySide:
                SideBySideDiffView(diff: diff)
            case .inline:
                InlineDiffView(diff: diff)
            }
        }
    }
}

/// Inline/unified diff view
struct InlineDiffView: View {
    let diff: DiffResult

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(diff.hunks) { hunk in
                DiffHunkView(hunk: hunk)
            }
        }
    }
}

/// Side-by-side diff view
struct SideBySideDiffView: View {
    let diff: DiffResult

    var body: some View {
        GeometryReader { geometry in
            let halfWidth = geometry.size.width / 2

            HStack(alignment: .top, spacing: 0) {
                // Left side (old content - deletions)
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(diff.hunks) { hunk in
                        SideBySideHunkView(hunk: hunk, side: .old)
                    }
                }
                .frame(minWidth: halfWidth, maxWidth: halfWidth)

                Divider()

                // Right side (new content - additions)
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(diff.hunks) { hunk in
                        SideBySideHunkView(hunk: hunk, side: .new)
                    }
                }
                .frame(minWidth: halfWidth, maxWidth: halfWidth)
            }
            .padding(.horizontal, 8)
        }
    }
}

/// Side for side-by-side view
enum DiffSide {
    case old
    case new
}

/// Single hunk in side-by-side view
struct SideBySideHunkView: View {
    let hunk: DiffHunk
    let side: DiffSide

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Hunk header - full width
            if side == .old {
                Text(hunk.header)
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundColor(.secondary)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.gray.opacity(0.2))
            } else {
                Text(hunk.header)
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundColor(.secondary)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.gray.opacity(0.2))
            }

            // Hunk lines split by side
            ForEach(hunk.lines) { line in
                SideBySideLineView(line: line, side: side)
            }
        }
    }
}

/// Single line in side-by-side view
struct SideBySideLineView: View {
    let line: DiffLine
    let side: DiffSide

    var body: some View {
        HStack(spacing: 0) {
            // Line number
            if side == .old {
                if let oldNum = line.oldLineNumber {
                    Text("\(oldNum)")
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundColor(.secondary)
                        .frame(width: 40, alignment: .trailing)
                } else {
                    Text("")
                        .frame(width: 40)
                }
            } else {
                if let newNum = line.newLineNumber {
                    Text("\(newNum)")
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundColor(.secondary)
                        .frame(width: 40, alignment: .trailing)
                } else {
                    Text("")
                        .frame(width: 40)
                }
            }

            // Line type indicator
            Text(line.type.prefix)
                .font(.system(size: 11, design: .monospaced))
                .foregroundColor(sideColor)
                .frame(width: 12)

            // Line content
            Text(line.content)
                .font(.system(size: 11, design: .monospaced))
                .foregroundColor(.primary)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, 4)
        .padding(.vertical, 1)
        .background(lineBackgroundColor)
        .frame(minHeight: 18)
    }

    private var sideColor: Color {
        switch line.type {
        case .addition: return .green
        case .deletion: return .red
        case .context: return .secondary
        case .header: return .blue
        }
    }

    private var lineBackgroundColor: Color {
        switch line.type {
        case .addition:
            return side == .new ? Color.green.opacity(0.15) : Color.clear
        case .deletion:
            return side == .old ? Color.red.opacity(0.15) : Color.clear
        case .context:
            return Color.clear
        case .header:
            return Color.gray.opacity(0.2)
        }
    }
}

/// Single hunk in a diff
struct DiffHunkView: View {
    let hunk: DiffHunk

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Hunk header
            Text(hunk.header)
                .font(.system(size: 11, design: .monospaced))
                .foregroundColor(.secondary)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.gray.opacity(0.2))

            // Hunk lines
            ForEach(hunk.lines) { line in
                DiffLineView(line: line)
            }
        }
    }
}

/// Single line in a diff
struct DiffLineView: View {
    let line: DiffLine

    var body: some View {
        HStack(spacing: 0) {
            // Old line number
            if let oldNum = line.oldLineNumber {
                Text("\(oldNum)")
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundColor(.secondary)
                    .frame(width: 40, alignment: .trailing)
            } else {
                Text("")
                    .frame(width: 40)
            }

            // New line number
            if let newNum = line.newLineNumber {
                Text("\(newNum)")
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundColor(.secondary)
                    .frame(width: 40, alignment: .trailing)
            } else {
                Text("")
                    .frame(width: 40)
            }

            // Line type indicator
            Text(line.type.prefix)
                .font(.system(size: 11, design: .monospaced))
                .foregroundColor(lineColor)
                .frame(width: 12)

            // Line content
            Text(line.content)
                .font(.system(size: 11, design: .monospaced))
                .foregroundColor(.primary)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, 4)
        .padding(.vertical, 1)
        .background(lineBackgroundColor)
    }

    private var lineColor: Color {
        switch line.type {
        case .addition: return .green
        case .deletion: return .red
        case .context: return .secondary
        case .header: return .blue
        }
    }

    private var lineBackgroundColor: Color {
        switch line.type {
        case .addition: return Color.green.opacity(0.15)
        case .deletion: return Color.red.opacity(0.15)
        case .context: return Color.clear
        case .header: return Color.gray.opacity(0.2)
        }
    }
}

/// View for untracked files
struct UntrackedFileView: View {
    let file: FileChange

    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "questionmark.circle")
                .font(.system(size: 48))
                .foregroundColor(.secondary)

            Text("Untracked File")
                .font(.headline)

            Text(file.path)
                .font(.system(size: 13, design: .monospaced))
                .foregroundColor(.secondary)

            Text("This file is not tracked by Git. Stage it to include it in the next commit.")
                .font(.system(size: 12))
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

/// View for binary files
struct BinaryFileView: View {
    let file: FileChange

    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "doc.fill")
                .font(.system(size: 48))
                .foregroundColor(.secondary)

            Text("Binary File")
                .font(.headline)

            Text(file.path)
                .font(.system(size: 13, design: .monospaced))
                .foregroundColor(.secondary)

            Text("This is a binary file and cannot be displayed.")
                .font(.system(size: 12))
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

/// View when no diff is available
struct NoDiffView: View {
    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "doc.text")
                .font(.system(size: 48))
                .foregroundColor(.secondary)

            Text("No Changes")
                .font(.headline)

            Text("Select a file to view its diff")
                .font(.system(size: 12))
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
