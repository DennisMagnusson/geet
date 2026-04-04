import SwiftUI

/// List of remotes in the repository
struct RemoteListView: View {
    @ObservedObject var viewModel: RepositoryViewModel
    @State private var showingAddRemote = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Add remote button
            HStack {
                Button(action: { showingAddRemote = true }) {
                    Label("Add Remote", systemImage: "plus")
                        .font(.system(size: 11))
                }
                .buttonStyle(.plain)
                .foregroundColor(.accentColor)

                Spacer()
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 8)

            if viewModel.repository.remotes.isEmpty {
                // Empty state
                VStack(spacing: 12) {
                    Image(systemName: "server.rack")
                        .font(.system(size: 32))
                        .foregroundColor(.secondary)

                    Text("No Remotes")
                        .font(.system(size: 13))
                        .foregroundColor(.secondary)

                    Text("Add a remote to push and fetch from")
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding(20)
                .frame(maxWidth: .infinity)
            } else {
                // Remotes list
                ForEach(viewModel.repository.remotes) { remote in
                    RemoteItemView(remote: remote)
                }
            }

            Spacer()
        }
        .sheet(isPresented: $showingAddRemote) {
            AddRemoteDialogView(onAdd: { showingAddRemote = false }, onCancel: { showingAddRemote = false })
        }
    }
}

/// Individual remote item
struct RemoteItemView: View {
    let remote: Remote
    @State private var isExpanded = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Remote header
            HStack(spacing: 8) {
                Image(systemName: "server.rack")
                    .font(.system(size: 12))
                    .foregroundColor(.blue)

                Text(remote.name)
                    .font(.system(size: 12, weight: .medium))

                Spacer()

                Button(action: { isExpanded.toggle() }) {
                    Image(systemName: isExpanded ? "chevron.down" : "chevron.right")
                        .font(.system(size: 10))
                        .foregroundColor(.secondary)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 6)
            .contentShape(Rectangle())
            .onTapGesture {
                isExpanded.toggle()
            }

            // Expanded details
            if isExpanded {
                VStack(alignment: .leading, spacing: 8) {
                    // Fetch URL
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Fetch URL")
                            .font(.system(size: 10))
                            .foregroundColor(.secondary)

                        Text(remote.fetchURL.absoluteString)
                            .font(.system(size: 11, design: .monospaced))
                            .foregroundColor(.primary)
                            .textSelection(.enabled)

                        Button(action: { copyToClipboard(remote.fetchURL.absoluteString) }) {
                            Label("Copy", systemImage: "doc.on.doc")
                                .font(.system(size: 10))
                        }
                        .buttonStyle(.plain)
                        .foregroundColor(.accentColor)
                    }
                    .padding(.leading, 24)

                    // Push URL (if different)
                    if let pushURL = remote.pushURL, pushURL != remote.fetchURL {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Push URL")
                                .font(.system(size: 10))
                                .foregroundColor(.secondary)

                            Text(pushURL.absoluteString)
                                .font(.system(size: 11, design: .monospaced))
                                .foregroundColor(.primary)
                                .textSelection(.enabled)

                            Button(action: { copyToClipboard(pushURL.absoluteString) }) {
                                Label("Copy", systemImage: "doc.on.doc")
                                    .font(.system(size: 10))
                            }
                            .buttonStyle(.plain)
                            .foregroundColor(.accentColor)
                        }
                        .padding(.leading, 24)
                    }
                }
                .padding(.bottom, 8)
            }
        }
        .background(Color.clear)
        .contextMenu {
            Button("Copy Fetch URL") {
                copyToClipboard(remote.fetchURL.absoluteString)
            }

            if let pushURL = remote.pushURL {
                Button("Copy Push URL") {
                    copyToClipboard(pushURL.absoluteString)
                }
            }

            Divider()

            Button("Remove Remote") {
                Task {
                    await RepositoryManager.shared.removeRemote(name: remote.name)
                }
            }
        }
    }

    private func copyToClipboard(_ text: String) {
        #if os(macOS)
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
        #endif
    }
}

/// Dialog for adding a new remote
struct AddRemoteDialogView: View {
    @State private var remoteName = ""
    @State private var remoteURL = ""
    let onAdd: () -> Void
    let onCancel: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Add Remote")
                .font(.headline)

            TextField("Remote name (e.g., origin)", text: $remoteName)
                .textFieldStyle(.roundedBorder)

            TextField("Remote URL", text: $remoteURL)
                .textFieldStyle(.roundedBorder)

            Text("Supports Git, SSH, and HTTPS URLs")
                .font(.system(size: 11))
                .foregroundColor(.secondary)

            HStack {
                Spacer()

                Button("Cancel", action: onCancel)
                    .keyboardShortcut(.cancelAction)

                Button("Add", action: onAdd)
                    .keyboardShortcut(.defaultAction)
                    .disabled(remoteName.isEmpty || remoteURL.isEmpty)
            }
        }
        .padding(20)
        .frame(width: 350)
    }
}
