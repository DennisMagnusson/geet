import SwiftUI

/// Middle panel that switches between commit graph and diff view
struct MiddlePanelView: View {
    @ObservedObject var viewModel: RepositoryViewModel

    var body: some View {
        VStack(spacing: 0) {
            // Panel header
            HStack {
                if viewModel.showingDiff {
                    // Diff header
                    if let file = viewModel.selectedFile {
                        Text(file.path)
                            .font(.system(size: 12, weight: .medium))
                            .lineLimit(1)

                        Spacer()

                        Button(action: { viewModel.showingDiff = false }) {
                            Image(systemName: "xmark")
                                .font(.system(size: 12))
                                .foregroundColor(.secondary)
                        }
                        .buttonStyle(.plain)
                    }
                } else if viewModel.selectedCommit != nil {
                    // Commit detail header
                    Text("Commit Details")
                        .font(.system(size: 12, weight: .medium))

                    Spacer()
                } else if viewModel.selectedStashEntry != nil {
                    // Stash detail header
                    Text("Stash Details")
                        .font(.system(size: 12, weight: .medium))

                    Spacer()
                } else {
                    // Graph header
                    Text("Commit History")
                        .font(.system(size: 12, weight: .medium))

                    Spacer()
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(Color(nsColor: .controlBackgroundColor))

            Divider()

            // Content
            if viewModel.showingDiff {
                DiffView(
                    diff: viewModel.currentDiff,
                    file: viewModel.selectedFile,
                    isLoading: viewModel.isLoading,
                    repositoryPath: viewModel.repository.path,
                    stashEntry: viewModel.selectedStashEntry,
                    stashDiff: viewModel.stashDiff,
                    isLoadingStashDiff: viewModel.isLoadingStashDiff
                )
            } else {
                GraphView(viewModel: viewModel)
            }
        }
        .sheet(isPresented: $viewModel.showingEditMessageAlert) {
            VStack(spacing: 16) {
                Text("Edit Commit Message")
                    .font(.headline)

                TextField("Commit message", text: $viewModel.newCommitMessage)
                    .textFieldStyle(.roundedBorder)

                HStack {
                    Spacer()
                    Button("Cancel") {
                        viewModel.showingEditMessageAlert = false
                    }
                    Button("Save") {
                        Task {
                            await viewModel.confirmEditMessage()
                        }
                    }
                    .buttonStyle(.borderedProminent)
                }
            }
            .padding(24)
            .frame(width: 420, height: 150)
        }
    }
}
