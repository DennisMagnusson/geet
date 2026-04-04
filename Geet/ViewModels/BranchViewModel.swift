import Foundation
import SwiftUI
import Combine

/// View model for branch management
@MainActor
class BranchViewModel: ObservableObject {
    /// All local branches
    @Published var localBranches: [Branch] = []

    /// All remote branches grouped by remote
    @Published var remoteBranchesByRemote: [String: [Branch]] = [:]

    /// Currently selected branch
    @Published var selectedBranch: Branch?

    /// Branch being edited (for rename)
    @Published var editingBranch: Branch?

    /// New branch name input
    @Published var newBranchName: String = ""

    /// Whether to show new branch dialog
    @Published var showingNewBranchDialog: Bool = false

    /// Search filter
    @Published var searchText: String = ""

    /// Git service
    private let gitService: GitService

    /// Repository path
    private let repositoryPath: URL

    init(repositoryPath: URL, gitService: GitService = GitService()) {
        self.repositoryPath = repositoryPath
        self.gitService = gitService
    }

    // MARK: - Computed Properties

    /// Filtered local branches based on search
    var filteredLocalBranches: [Branch] {
        if searchText.isEmpty {
            return localBranches
        }
        return localBranches.filter { $0.name.localizedCaseInsensitiveContains(searchText) }
    }

    /// Filtered remote branches based on search
    var filteredRemoteBranchesByRemote: [String: [Branch]] {
        if searchText.isEmpty {
            return remoteBranchesByRemote
        }

        var filtered: [String: [Branch]] = [:]
        for (remote, branches) in remoteBranchesByRemote {
            let matchingBranches = branches.filter { $0.name.localizedCaseInsensitiveContains(searchText) }
            if !matchingBranches.isEmpty {
                filtered[remote] = matchingBranches
            }
        }
        return filtered
    }

    /// Current branch (if any)
    var currentBranch: Branch? {
        localBranches.first { $0.isCurrent }
    }

    // MARK: - Actions

    /// Load branches from repository
    func loadBranches() async {
        do {
            let allBranches = try await gitService.getBranches(in: repositoryPath)

            localBranches = allBranches.filter { !$0.isRemote }
            remoteBranchesByRemote = Dictionary(grouping: allBranches.filter { $0.isRemote }) { $0.remoteName ?? "origin" }
        } catch {
            print("Error loading branches: \(error)")
        }
    }

    /// Create a new branch
    func createBranch() async {
        guard !newBranchName.isEmpty else { return }

        do {
            try await gitService.createBranch(named: newBranchName, in: repositoryPath)
            newBranchName = ""
            showingNewBranchDialog = false
            await loadBranches()
        } catch {
            print("Error creating branch: \(error)")
        }
    }

    /// Delete a branch
    func deleteBranch(_ branch: Branch) async {
        do {
            try await gitService.deleteBranch(named: branch.name, in: repositoryPath)
            await loadBranches()
        } catch {
            print("Error deleting branch: \(error)")
        }
    }

    /// Checkout a branch
    func checkoutBranch(_ branch: Branch) async {
        do {
            try await gitService.checkout(branch: branch.name, in: repositoryPath)
            await loadBranches()
        } catch {
            print("Error checking out branch: \(error)")
        }
    }
}
