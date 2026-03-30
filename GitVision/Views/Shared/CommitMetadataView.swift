import SwiftUI

/// View for displaying commit metadata
struct CommitMetadataView: View {
    let commit: Commit

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // SHA
            HStack {
                Text("Commit")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(.secondary)

                Spacer()

                Button(action: { copyToClipboard(commit.sha) }) {
                    HStack(spacing: 4) {
                        Text(commit.sha)
                            .font(.system(size: 11, design: .monospaced))
                            .foregroundColor(.accentColor)

                        Image(systemName: "doc.on.doc")
                            .font(.system(size: 10))
                            .foregroundColor(.secondary)
                    }
                }
                .buttonStyle(.plain)
            }

            // Commit message
            VStack(alignment: .leading, spacing: 4) {
                Text("Message")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(.secondary)

                Text(commit.message)
                    .font(.system(size: 12))
                    .textSelection(.enabled)
            }

            Divider()

            // Author
            VStack(alignment: .leading, spacing: 4) {
                Text("Author")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(.secondary)

                HStack {
                    // Avatar
                    Circle()
                        .fill(Color.accentColor.opacity(0.2))
                        .frame(width: 24, height: 24)
                        .overlay(
                            Text(initials)
                                .font(.system(size: 10, weight: .medium))
                                .foregroundColor(.accentColor)
                        )

                    VStack(alignment: .leading, spacing: 2) {
                        Text(commit.author)
                            .font(.system(size: 12))
                            .lineLimit(1)

                        Text(commit.authorEmail)
                            .font(.system(size: 10))
                            .foregroundColor(.secondary)
                            .lineLimit(1)
                    }
                }
            }

            Divider()

            // Date
            VStack(alignment: .leading, spacing: 4) {
                Text("Date")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(.secondary)

                HStack {
                    Image(systemName: "calendar")
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)

                    Text(commit.formattedDate)
                        .font(.system(size: 12))
                }

                Text(relativeDate)
                    .font(.system(size: 11))
                    .foregroundColor(.secondary)
            }

            // Parents
            if !commit.parentSHAs.isEmpty {
                Divider()

                VStack(alignment: .leading, spacing: 4) {
                    Text("Parents")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(.secondary)

                    ForEach(commit.parentSHAs, id: \.self) { parent in
                        Button(action: { copyToClipboard(parent) }) {
                            Text(String(parent.prefix(7)))
                                .font(.system(size: 11, design: .monospaced))
                                .foregroundColor(.accentColor)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            // Changed files
            if !commit.changedFiles.isEmpty {
                Divider()

                VStack(alignment: .leading, spacing: 4) {
                    Text("Changed Files (\(commit.changedFiles.count))")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(.secondary)
                }
            }
        }
    }

    private var initials: String {
        let parts = commit.author.components(separatedBy: " ")
        if parts.count >= 2 {
            return String(parts[0].prefix(1) + parts[1].prefix(1)).uppercased()
        }
        return String(commit.author.prefix(2)).uppercased()
    }

    private var relativeDate: String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .full
        return formatter.localizedString(for: commit.date, relativeTo: Date())
    }

    private func copyToClipboard(_ text: String) {
        #if os(macOS)
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
        #endif
    }
}
