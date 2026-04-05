import SwiftUI

/// Right panel showing files and commit area
struct RightPanelView: View {
    @ObservedObject var viewModel: RepositoryViewModel

    var body: some View {
        VStack(spacing: 0) {
            // Panel header
            HStack {
                Text(panelTitle)
                    .font(.system(size: 12, weight: .medium))
                Spacer()
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(Color(nsColor: .controlBackgroundColor))

            Divider()

            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    // Show commit/stash metadata when selected
                    if let commit = viewModel.selectedCommit {
                        CommitMetadataView(commit: commit)
                            .padding(12)

                        Divider()

                        FileListView(
                            files: commit.changedFiles,
                            onFileSelect: { file in
                                Task { await viewModel.selectFile(file, commitSHA: commit.sha) }
                            }
                        )
                    } else if let entry = viewModel.selectedStashEntry {
                        StashMetadataView(stash: entry.stash)
                            .padding(12)

                        Divider()

                        FileListView(
                            files: entry.stash.changedFiles,
                            onFileSelect: { file in
                                Task { await viewModel.selectFile(file, commitSHA: entry.stash.sha) }
                            }
                        )
                    } else {
                        // Working tree files
                        WorkingTreeSection(viewModel: viewModel)

                        Divider()

                        // Commit box
                        CommitBoxView(
                            commitMessage: $viewModel.commitMessage,
                            amendPreviousCommit: $viewModel.amendPreviousCommit,
                            onCommit: {
                                Task { await viewModel.commit() }
                            },
                            hasStagedFiles: !(viewModel.repository.workingTreeStatus?.stagedFiles.isEmpty ?? true)
                        )
                        .onChange(of: viewModel.amendPreviousCommit) { _, isAmending in
                            if isAmending && viewModel.commitMessage.isEmpty {
                                viewModel.commitMessage = viewModel.repository.commits.first?.shortMessage ?? ""
                            } else if !isAmending {
                                viewModel.commitMessage = ""
                            }
                        }
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(nsColor: .controlBackgroundColor))
    }

    private var panelTitle: String {
        if viewModel.selectedCommit != nil {
            return "Commit"
        } else if viewModel.selectedStashEntry != nil {
            return "Stash"
        } else {
            return "Changes"
        }
    }
}

/// Section for working tree (staged/unstaged files)
struct WorkingTreeSection: View {
    @ObservedObject var viewModel: RepositoryViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Unstaged files
            if let status = viewModel.repository.workingTreeStatus {
                UnstagedFilesView(
                    files: status.unstagedFiles + status.untrackedFiles,
                    onStage: { file in
                        Task { await viewModel.stageFile(file) }
                    },
                    onStageAll: {
                        Task { await viewModel.stageFiles(status.unstagedFiles + status.untrackedFiles) }
                    },
                    onFileSelect: { file in
                        Task { await viewModel.selectFile(file, staged: false) }
                    }
                )

                Divider()

                // Staged files
                StagedFilesView(
                    files: status.stagedFiles,
                    onUnstage: { file in
                        Task { await viewModel.unstageFile(file) }
                    },
                    onUnstageAll: {
                        Task { await viewModel.unstageAllFiles() }
                    },
                    onFileSelect: { file in
                        Task { await viewModel.selectFile(file, staged: true) }
                    }
                )
            }
        }
    }
}

/// Stash metadata view
struct StashMetadataView: View {
    let stash: Stash

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // Stash index
            HStack {
                Image(systemName: "archivebox")
                    .foregroundColor(.orange)
                    .font(.system(size: 12))

                Text("stash@{\(stash.index)}")
                    .font(.system(size: 12, weight: .medium, design: .monospaced))
                    .foregroundColor(.orange)

                Spacer()
            }

            // Stash message
            Text(stash.displayMessage)
                .font(.system(size: 13))
                .lineLimit(3)

            // SHA
            HStack {
                Text(stash.shortSHA)
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundColor(.secondary)

                Text("on \(stash.parentSHA.prefix(7))")
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundColor(.secondary)

                Spacer()
            }
        }
    }
}
