import SwiftUI

/// Commit message box and button
struct CommitBoxView: View {
    @Binding var commitMessage: String
    @Binding var amendPreviousCommit: Bool
    let onCommit: () -> Void
    let hasStagedFiles: Bool

    @FocusState private var isFocused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Commit message area
            VStack(alignment: .leading, spacing: 4) {
                Text("Commit Message")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(.secondary)

                Toggle("Amend previous commit", isOn: $amendPreviousCommit)
                    .font(.system(size: 11))
                    .toggleStyle(.checkbox)

                TextEditor(text: $commitMessage)
                    .font(.system(size: 12))
                    .frame(minHeight: 80)
                    .padding(8)
                    .background(Color(nsColor: .textBackgroundColor))
                    .cornerRadius(6)
                    .overlay(
                        RoundedRectangle(cornerRadius: 6)
                            .stroke(Color(nsColor: .separatorColor), lineWidth: 1)
                    )
                    .focused($isFocused)

                // Character count
                HStack {
                    if !commitMessage.isEmpty {
                        Text("\(commitMessage.count) characters")
                            .font(.system(size: 10))
                            .foregroundColor(.secondary)
                    }
                    Spacer()
                }
            }
            .padding(12)

            Divider()

            // Commit button
            HStack {
                Spacer()

                Button(action: onCommit) {
                    HStack(spacing: 6) {
                        Image(systemName: "checkmark.circle")
                        Text("Commit")
                    }
                    .font(.system(size: 13, weight: .medium))
                }
                .buttonStyle(.borderedProminent)
                .disabled(!canCommit)
                .keyboardShortcut(.return, modifiers: .command)
            }
            .padding(12)

            // Help text
            if !hasStagedFiles {
                Text("Stage files to enable commit")
                    .font(.system(size: 11))
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity)
                    .padding(.bottom, 8)
            }
        }
        .background(Color(nsColor: .controlBackgroundColor))
    }

    private var canCommit: Bool {
        hasStagedFiles && !commitMessage.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
}
