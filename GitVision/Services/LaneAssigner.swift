import Foundation

/// Service for assigning lanes to commits based on their branch structure
/// Uses a simple algorithm for lane assignment
class LaneAssigner {

    /// Assign lanes to commits based on branch structure
    /// - Parameters:
    ///   - commits: Array of commits to assign lanes to (newest first)
    ///   - branches: Array of branches to use for lane assignment
    /// - Returns: Commits with lane and branch assignments
    func assignLanes(to commits: [Commit], branches: [Branch]) -> [Commit] {
        guard !commits.isEmpty else { return commits }

        var mutableCommits = commits

        // Simple lane assignment: index % 3
        for i in 0..<mutableCommits.count {
            let commit = mutableCommits[i]

            // Find branches that point to this commit
            var commitBranches: [String] = []
            for branch in branches {
                if branch.lastCommitSHA == commit.sha {
                    commitBranches.append(branch.name)
                }
            }
            mutableCommits[i].branches = commitBranches

            // Assign lane: index % 3 (keeps stashes far from commits by avoiding lane 4)
            mutableCommits[i].lane = i % 3
        }

        return mutableCommits
    }
}
