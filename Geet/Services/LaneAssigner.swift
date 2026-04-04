import Foundation

/// Service for assigning lanes to commits based on their branch structure
/// Uses a DAG-based algorithm that keeps commits on the same branch in the same lane
class LaneAssigner {

    /// Assign lanes to commits based on branch structure
    /// - Parameters:
    ///   - commits: Array of commits to assign lanes to (newest first)
    ///   - branches: Array of branches to use for lane assignment
    /// - Returns: Commits with lane and branch assignments
    func assignLanes(to commits: [Commit], branches: [Branch]) -> [Commit] {
        guard !commits.isEmpty else { return commits }

        var mutableCommits = commits

        // Build SHA -> index map for quick lookups
        var shaToIndex: [String: Int] = [:]
        for (i, commit) in mutableCommits.enumerated() {
            shaToIndex[commit.sha] = i
        }

        // Track lane assignments: SHA -> lane number
        var laneAssignments: [String: Int] = [:]

        // Track which SHA is at the bottom of each lane
        var laneBottom: [Int: String] = [:]

        // Initialize: put branch tips on lane 0
        for branch in branches {
            if let sha = branch.lastCommitSHA, shaToIndex[sha] != nil {
                laneAssignments[sha] = 0
                laneBottom[0] = sha
            }
        }

        // Process commits from newest to oldest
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

            // Determine lane for this commit
            let lane: Int
            if let assigned = laneAssignments[commit.sha] {
                // Already assigned (from a child commit or branch tip)
                lane = assigned
            } else {
                // Find first available lane
                lane = findAvailableLane(laneBottom: laneBottom)
                laneAssignments[commit.sha] = lane
            }

            // Update lane bottom
            laneBottom[lane] = commit.sha
            mutableCommits[i].lane = lane

            // Propagate lane to first parent (continue the line)
            if let firstParent = commit.parentSHAs.first, shaToIndex[firstParent] != nil {
                // Only assign if parent doesn't already have a lane
                if laneAssignments[firstParent] == nil {
                    laneAssignments[firstParent] = lane
                }
            }
        }

        return mutableCommits
    }

    /// Find first available lane
    private func findAvailableLane(laneBottom: [Int: String]) -> Int {
        var lane = 0
        while laneBottom[lane] != nil {
            lane += 1
        }
        return lane
    }
}
