import SwiftUI

/// List of unstaged modified files
struct UnstagedFilesView: View {
    let files: [FileChange]
    let onStage: (FileChange) -> Void
    let onStageAll: () -> Void
    let onFileSelect: (FileChange) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Header
            HStack {
                HStack(spacing: 4) {
                    Image(systemName: "pencil.circle")
                        .foregroundColor(.orange)
                        .font(.system(size: 11))

                    Text("Changes (\(files.count))")
                        .font(.system(size: 11, weight: .semibold))
                }

                Spacer()

                if !files.isEmpty {
                    Button("Stage All") {
                        onStageAll()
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
                    Text("No changes")
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)
                    Spacer()
                }
                .padding(.vertical, 16)
            } else {
                ForEach(files) { file in
                    UnstagedFileItemView(file: file, onStage: {
                        onStage(file)
                    }, onFileSelect: {
                        onFileSelect(file)
                    })
                }
            }
        }
    }
}

/// Individual unstaged file item
struct UnstagedFileItemView: View {
    let file: FileChange
    let onStage: () -> Void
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

            // Stage button
            Button(action: onStage) {
                Image(systemName: "plus.circle")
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
            onStage()
        }
    }
}
