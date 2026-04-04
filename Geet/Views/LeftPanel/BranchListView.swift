import SwiftUI

/// List of branches in the repository
struct BranchListView: View {
    @ObservedObject var viewModel: RepositoryViewModel
    @State private var searchText = ""
    @State private var showingNewBranchDialog = false
    @State private var newBranchName = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Search field
            HStack {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 12))
                    .foregroundColor(.secondary)

                TextField("Search branches", text: $searchText)
                    .textFieldStyle(.plain)
                    .font(.system(size: 12))

                if !searchText.isEmpty {
                    Button(action: { searchText = "" }) {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 12))
                            .foregroundColor(.secondary)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(8)
            .background(Color(nsColor: .textBackgroundColor))
            .cornerRadius(6)
            .padding(.horizontal, 8)
            .padding(.top, 8)

            // Add branch button
            HStack {
                Button(action: { showingNewBranchDialog = true }) {
                    Label("New Branch", systemImage: "plus")
                        .font(.system(size: 11))
                }
                .buttonStyle(.plain)
                .foregroundColor(.accentColor)

                Spacer()
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 8)

            // Current branch header
            if let currentBranch = viewModel.repository.currentBranch {
                BranchSectionHeader(title: "Current Branch", icon: "checkmark.circle.fill")
                    .padding(.horizontal, 8)

                BranchItemView(
                    branch: currentBranch,
                    isSelected: viewModel.selectedBranch?.id == currentBranch.id,
                    onSelect: { Task { await viewModel.selectBranch(currentBranch) } },
                    onCheckout: { Task { await viewModel.checkoutBranch(currentBranch) } },
                    onMerge: {},
                    onRebase: {}
                )
                .padding(.leading, 8)

                Divider()
                    .padding(.vertical, 8)
            }

            // Local branches
            let localBranches = filteredBranches.filter { !$0.isRemote }
            if !localBranches.isEmpty {
                BranchSectionHeader(title: "Local Branches", icon: "arrow.triangle.branch")
                    .padding(.horizontal, 8)

                ForEach(localBranches) { branch in
                    BranchItemView(
                        branch: branch,
                        isSelected: viewModel.selectedBranch?.id == branch.id,
                        onSelect: { Task { await viewModel.selectBranch(branch) } },
                        onCheckout: { Task { await viewModel.checkoutBranch(branch) } },
                        onMerge: { Task { await viewModel.merge(branch: branch.name) } },
                        onRebase: { Task { await viewModel.rebase(onto: branch.name) } }
                    )
                    .padding(.leading, 8)
                }

                Divider()
                    .padding(.vertical, 8)
            }

            // Remote branches grouped by remote
            ForEach(Array(filteredRemoteBranches.keys.sorted()), id: \.self) { remoteName in
                if let branches = filteredRemoteBranches[remoteName], !branches.isEmpty {
                    BranchSectionHeader(title: remoteName, icon: "server.rack")
                        .padding(.horizontal, 8)

                    ForEach(branches) { branch in
                        BranchItemView(
                            branch: branch,
                            isSelected: viewModel.selectedBranch?.id == branch.id,
                            onSelect: { Task { await viewModel.selectBranch(branch) } },
                            onCheckout: { Task { await viewModel.checkoutBranch(branch) } },
                            onMerge: { Task { await viewModel.merge(branch: branch.name) } },
                            onRebase: { Task { await viewModel.rebase(onto: branch.name) } }
                        )
                        .padding(.leading, 16)
                    }
                }
            }

            Spacer()
        }
        .sheet(isPresented: $showingNewBranchDialog) {
            NewBranchDialogView(
                branchName: $newBranchName,
                onCreate: {
                    Task {
                        await RepositoryManager.shared.createBranch(name: newBranchName)
                        newBranchName = ""
                        showingNewBranchDialog = false
                    }
                },
                onCancel: {
                    newBranchName = ""
                    showingNewBranchDialog = false
                }
            )
        }
    }

    private var filteredBranches: [Branch] {
        if searchText.isEmpty {
            return viewModel.repository.branches
        }
        return viewModel.repository.branches.filter {
            $0.name.localizedCaseInsensitiveContains(searchText)
        }
    }

    private var filteredRemoteBranches: [String: [Branch]] {
        let remoteBranches = viewModel.repository.branches.filter { $0.isRemote }

        if searchText.isEmpty {
            return Dictionary(grouping: remoteBranches) { $0.remoteName ?? "origin" }
        }

        let filtered = remoteBranches.filter {
            $0.name.localizedCaseInsensitiveContains(searchText)
        }
        return Dictionary(grouping: filtered) { $0.remoteName ?? "origin" }
    }
}

/// Branch section header
struct BranchSectionHeader: View {
    let title: String
    let icon: String

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 11))
                .foregroundColor(.secondary)

            Text(title)
                .font(.system(size: 11, weight: .semibold))
                .foregroundColor(.secondary)

            Spacer()
        }
        .padding(.vertical, 4)
    }
}

/// Individual branch item
struct BranchItemView: View {
    let branch: Branch
    let isSelected: Bool
    let onSelect: () -> Void
    let onCheckout: () -> Void
    let onMerge: () -> Void
    let onRebase: () -> Void

    @State private var isHovering = false

    var body: some View {
        HStack(spacing: 8) {
            // Branch icon
            Image(systemName: branch.isRemote ? "arrow.down.circle" : "circle.fill")
                .font(.system(size: 8))
                .foregroundColor(branch.isRemote ? .blue : .green)

            // Branch name
            Text(branch.displayName)
                .font(.system(size: 12))
                .lineLimit(1)
                .foregroundColor(isSelected ? .primary : .secondary)

            Spacer()

            // Checkout button on hover
            if isHovering && !branch.isCurrent {
                Button(action: onCheckout) {
                    Image(systemName: "arrow.right.circle")
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
        .background(isSelected ? Color.accentColor.opacity(0.15) : Color.clear)
        .contentShape(Rectangle())
        .onHover { hovering in
            isHovering = hovering
        }
        .onTapGesture {
            onSelect()
        }
        .contextMenu {
            Button("Checkout") {
                onCheckout()
            }
            .disabled(branch.isCurrent)
            Divider()
            Button("Merge into current branch") {
                onMerge()
            }
            .disabled(branch.isCurrent)
            Button("Rebase current onto this branch") {
                onRebase()
            }
            .disabled(branch.isCurrent)
        }
    }
}

/// Dialog for creating a new branch
struct NewBranchDialogView: View {
    @Binding var branchName: String
    let onCreate: () -> Void
    let onCancel: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Create New Branch")
                .font(.headline)

            TextField("Branch name", text: $branchName)
                .textFieldStyle(.roundedBorder)

            HStack {
                Spacer()

                Button("Cancel", action: onCancel)
                    .keyboardShortcut(.cancelAction)

                Button("Create", action: onCreate)
                    .keyboardShortcut(.defaultAction)
                    .disabled(branchName.isEmpty)
            }
        }
        .padding(20)
        .frame(width: 300)
    }
}
