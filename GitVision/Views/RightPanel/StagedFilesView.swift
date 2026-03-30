import SwiftUI

/// List of staged files ready to commit
struct StagedFilesView: View {
    let files: [FileChange]
    let onUnstage: (FileChange) -> Void
    let onUnstageAll: () -> Void
    let onFileSelect: (FileChange) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Header
            HStack {
                HStack(spacing: 4) {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(.green)
                        .font(.system(size: 11))

                    Text("Staged Changes (\(files.count))")
                        .font(.system(size: 11, weight: .semibold))
                }

                Spacer()

                if !files.isEmpty {
                    Button("Unstage All") {
                        onUnstageAll()
                    }
                    .buttonStyle(.plain)
                    .font(.system(size: 10))
                    .foregroundColor(.accentColor)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)

            // Files list
            if files.isEmpty {
                HStack {
                    Spacer()
                    Text("No staged files")
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)
                    Spacer()
                }
                .padding(.vertical, 16)
            } else {
                ForEach(files) { file in
                    StagedFileItemView(file: file, onUnstage: {
                        onUnstage(file)
                    }, onFileSelect: {
                        onFileSelect(file)
                    })
                }
            }
        }
        .background(Color.green.opacity(0.05))
    }
}

/// Individual staged file item
struct StagedFileItemView: View {
    let file: FileChange
    let onUnstage: () -> Void
    let onFileSelect: () -> Void

    var body: some View {
        HStack(spacing: 8) {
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

            // Unstage button
            Button(action: onUnstage) {
                Image(systemName: "minus.circle")
                    .font(.system(size: 14))
                    .foregroundColor(.secondary)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .contentShape(Rectangle())
        .onTapGesture(count: 2) {
            onFileSelect()
        }
        .onTapGesture(count: 1) {
            onUnstage()
        }
    }
}
