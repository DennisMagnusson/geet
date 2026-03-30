import SwiftUI

/// Toolbar with action buttons
struct ToolbarView: View {
    @EnvironmentObject var repositoryManager: RepositoryManager
    @State private var showingPushOptions = false
    @State private var showingStashDialog = false
    @State private var stashMessage = ""

    let onOpenRepository: () -> Void
    let onRefresh: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            // Open repository button
            Button(action: onOpenRepository) {
                Label("Open", systemImage: "folder.badge.plus")
            }
            .buttonStyle(.borderless)

            Divider()
                .frame(height: 20)

            // Fetch button
            Button(action: { Task { await repositoryManager.fetch() } }) {
                Label("Fetch", systemImage: "arrow.down.circle")
            }
            .buttonStyle(.borderless)
            .disabled(repositoryManager.activeRepository == nil)

            // Push button with dropdown
            Menu {
                Button(action: { Task { await repositoryManager.push(force: false) } }) {
                    Label("Push", systemImage: "arrow.up.circle")
                }

                Button(action: { Task { await repositoryManager.push(force: true) } }) {
                    Label("Push (Force)", systemImage: "arrow.up.circle.fill")
                }
            } label: {
                Label("Push", systemImage: "arrow.up.circle")
            }
            .buttonStyle(.borderless)
            .disabled(repositoryManager.activeRepository == nil)

            // Stash button
            Button(action: { showingStashDialog = true }) {
                Label("Stash", systemImage: "tray.and.arrow.down")
            }
            .buttonStyle(.borderless)
            .disabled(repositoryManager.activeRepository == nil)

            // Pop Stash button
            Button(action: { Task { await repositoryManager.popStash() } }) {
                Label("Pop Stash", systemImage: "tray.and.arrow.up")
            }
            .buttonStyle(.borderless)
            .disabled(repositoryManager.activeRepository?.stashes.isEmpty ?? true)

            Divider()
                .frame(height: 20)

            // Refresh button
            Button(action: onRefresh) {
                Label("Refresh", systemImage: "arrow.clockwise")
            }
            .buttonStyle(.borderless)

            Spacer()

            // Repository name
            if let repo = repositoryManager.activeRepository {
                Text(repo.name)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(.secondary)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .frame(height: 40)
        .background(Color(nsColor: .windowBackgroundColor))
        .sheet(isPresented: $showingStashDialog) {
            StashDialogView(
                message: $stashMessage,
                onStash: {
                    Task {
                        await repositoryManager.stash(message: stashMessage.isEmpty ? nil : stashMessage)
                        stashMessage = ""
                        showingStashDialog = false
                    }
                },
                onCancel: { showingStashDialog = false }
            )
        }
    }
}

/// Dialog for creating a stash
struct StashDialogView: View {
    @Binding var message: String
    let onStash: () -> Void
    let onCancel: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Create Stash")
                .font(.headline)

            TextField("Stash message (optional)", text: $message)
                .textFieldStyle(.roundedBorder)

            HStack {
                Spacer()

                Button("Cancel", action: onCancel)
                    .keyboardShortcut(.cancelAction)

                Button("Stash", action: onStash)
                    .keyboardShortcut(.defaultAction)
            }
        }
        .padding(20)
        .frame(width: 300)
    }
}
