import SwiftUI

/// List of files changed in a commit
struct FileListView: View {
    let files: [FileChange]
    let onFileSelect: (FileChange) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Header
            HStack {
                Text("Changed Files (\(files.count))")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(.secondary)

                Spacer()
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)

            // Files list
            if files.isEmpty {
                Text("No files changed")
                    .font(.system(size: 12))
                    .foregroundColor(.secondary)
                    .padding(12)
            } else {
                ForEach(files) { file in
                    FileItemView(
                        file: file,
                        showCheckbox: false,
                        onToggle: {},
                        onFileSelect: { onFileSelect(file) }
                    )
                }
            }
        }
    }
}

/// Individual file item
struct FileItemView: View {
    let file: FileChange
    let showCheckbox: Bool
    let onToggle: () -> Void      // For staged/unstaged checkbox (may be no-op)
    let onFileSelect: () -> Void  // Row tap → show diff in middle panel

    var body: some View {
        HStack(spacing: 8) {
            // Checkbox (if showing)
            if showCheckbox {
                Toggle("", isOn: .constant(false))
                    .toggleStyle(.checkbox)
                    .labelsHidden()
                    .scaleEffect(0.8)
            }

            // File status icon
            FileIcon(status: file.status)

            // File path
            VStack(alignment: .leading, spacing: 2) {
                Text(file.fileName)
                    .font(.system(size: 12))
                    .lineLimit(1)

                if !file.directory.isEmpty && file.directory != "." {
                    Text(file.directory)
                        .font(.system(size: 10))
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                }
            }

            Spacer()

            // Status badge
            Text(file.status.displayName)
                .font(.system(size: 10))
                .foregroundColor(.white)
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(statusColor)
                .cornerRadius(4)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .contentShape(Rectangle())
        .onTapGesture {
            onFileSelect()
        }
    }

    private var statusColor: Color {
        switch file.status {
        case .added: return .green
        case .modified: return .orange
        case .deleted: return .red
        case .renamed: return .blue
        case .copied: return .purple
        case .untracked: return .gray
        case .unmerged: return .yellow
        }
    }
}
