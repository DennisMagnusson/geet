import Foundation

/// High-level Git operations service
actor GitService {
    private let commandRunner: GitCommandRunner
    private let diffParser: DiffParser

    init(commandRunner: GitCommandRunner = GitCommandRunner(), diffParser: DiffParser = DiffParser()) {
        self.commandRunner = commandRunner
        self.diffParser = diffParser
    }

    // MARK: - Repository Operations

    /// Check if a directory is a git repository
    func isRepository(at path: URL) async throws -> Bool {
        do {
            _ = try await commandRunner.run(arguments: ["rev-parse", "--is-inside-work-tree"], in: path)
            return true
        } catch {
            return false
        }
    }

    /// Get the remote URL for the repository
    func getRemoteURL(in repository: URL) async throws -> URL? {
        let output = try await commandRunner.run(arguments: ["remote", "get-url", "origin"], in: repository)
        if output.isEmpty { return nil }
        return URL(string: output)
    }

    // MARK: - Branch Operations

    /// Get all branches in the repository
    func getBranches(in repository: URL) async throws -> [Branch] {
        let output = try await commandRunner.run(arguments: [
            "branch", "-a", "--format=%(refname:short)|%(HEAD)|%(upstream:short)|%(objectname)"
        ], in: repository)

        return output.components(separatedBy: .newlines)
            .filter { !$0.isEmpty }
            .compactMap { line -> Branch? in
                let parts = line.components(separatedBy: "|")
                guard parts.count >= 4 else { return nil }

                let name = parts[0].trimmingCharacters(in: .whitespaces)
                let isCurrent = parts[1].trimmingCharacters(in: .whitespaces) == "*"
                let upstream = parts[2].isEmpty ? nil : parts[2].trimmingCharacters(in: .whitespaces)
                let sha = parts[3].trimmingCharacters(in: .whitespaces)

                // Determine if this is a remote branch
                let isRemote = name.hasPrefix("remotes/") || name.contains("/")

                return Branch(
                    name: name.replacingOccurrences(of: "remotes/", with: ""),
                    isRemote: isRemote,
                    isCurrent: isCurrent,
                    trackingBranch: upstream,
                    lastCommitSHA: sha
                )
            }
    }

    /// Get the current branch name
    func getCurrentBranch(in repository: URL) async throws -> String {
        return try await commandRunner.run(arguments: ["branch", "--show-current"], in: repository)
    }

    /// Get the current HEAD SHA
    func getHeadSHA(in repository: URL) async throws -> String {
        return try await commandRunner.run(arguments: ["rev-parse", "HEAD"], in: repository)
    }

    /// Create a new branch
    func createBranch(named name: String, in repository: URL) async throws {
        try await commandRunner.runNoOutput(arguments: ["checkout", "-b", name], in: repository)
    }

    /// Delete a branch
    func deleteBranch(named name: String, force: Bool = false, in repository: URL) async throws {
        let flag = force ? "-D" : "-d"
        try await commandRunner.runNoOutput(arguments: ["branch", flag, name], in: repository)
    }

    /// Checkout a branch
    func checkout(branch: String, in repository: URL) async throws {
        try await commandRunner.runNoOutput(arguments: ["checkout", branch], in: repository)
    }

    /// Checkout a specific commit (detached HEAD)
    func checkoutCommit(sha: String, in repository: URL) async throws {
        try await commandRunner.runNoOutput(arguments: ["checkout", sha], in: repository)
    }

    /// Amend the most recent commit with a new message
    func amendCommit(message: String, in repository: URL) async throws {
        try await commandRunner.runNoOutput(arguments: ["commit", "--amend", "-m", message], in: repository)
    }

    /// Cherry-pick one or more commits
    func cherryPick(commits: [String], in repository: URL) async throws {
        try await commandRunner.runNoOutput(arguments: ["cherry-pick"] + commits, in: repository)
    }

    /// Revert one or more commits (uses --no-edit to auto-generate commit message)
    func revert(commits: [String], in repository: URL) async throws {
        try await commandRunner.runNoOutput(arguments: ["revert", "--no-edit"] + commits, in: repository)
    }

    /// Merge a branch into the current branch
    func merge(branch: String, in repository: URL) async throws {
        do {
            _ = try await commandRunner.run(arguments: ["merge", branch], in: repository)
        } catch let error as GitCommandError {
            if case .exitCode(_, let stderr) = error,
               stderr.lowercased().contains("conflict") ||
               stderr.lowercased().contains("automatic merge failed") {
                throw GitCommandError.exitCode(1, "Merge conflict: \(stderr)")
            }
            throw error
        }
    }

    /// Rebase the current branch onto another branch
    func rebase(onto branch: String, in repository: URL) async throws {
        try await commandRunner.runNoOutput(arguments: ["rebase", branch], in: repository)
    }

    // MARK: - Commit Operations

    /// Get commit history across all branches
    func getCommits(in repository: URL, limit: Int = 100, skip: Int = 0) async throws -> [Commit] {
        let format = "%H|%s|%an|%ae|%aI|%P"
        let output = try await commandRunner.run(arguments: [
            "log", "--all", "--topo-order", "--format=\(format)", "-n", "\(limit)", "--skip", "\(skip)"
        ], in: repository)

        let dateFormatter = ISO8601DateFormatter()
        dateFormatter.formatOptions = [.withInternetDateTime]

        var commits = output.components(separatedBy: .newlines)
            .filter { !$0.isEmpty }
            .compactMap { line -> Commit? in
                let parts = line.components(separatedBy: "|")
                guard parts.count >= 6 else { return nil }

                let sha = parts[0]
                let message = parts[1]
                let author = parts[2]
                let email = parts[3]
                let dateString = parts[4]
                let parents = parts[5].split(separator: " ").map(String.init)

                guard let date = dateFormatter.date(from: dateString) else { return nil }

                return Commit(
                    sha: sha,
                    message: message,
                    author: author,
                    authorEmail: email,
                    date: date,
                    parentSHAs: parents
                )
            }

        // Mark the HEAD commit
        let headSHA = (try? await getHeadSHA(in: repository)) ?? ""
        for i in commits.indices {
            commits[i].isHead = (commits[i].sha == headSHA)
        }

        return commits
    }

    /// Get changed files for a specific commit
    func getChangedFiles(for commitSHA: String, in repository: URL) async throws -> [FileChange] {
        let output = try await commandRunner.run(arguments: [
            "diff-tree", "--no-commit-id", "--name-status", "-r", commitSHA
        ], in: repository)

        return output.components(separatedBy: .newlines)
            .filter { !$0.isEmpty }
            .compactMap { line -> FileChange? in
                let parts = line.components(separatedBy: "\t")
                guard parts.count >= 2 else { return nil }

                let statusChar = parts[0]
                let path = parts[1]

                guard let status = FileStatus(rawValue: statusChar) else { return nil }

                return FileChange(path: path, status: status)
            }
    }

    // MARK: - Stash Operations

    /// Get all stashes
    func getStashes(in repository: URL) async throws -> [Stash] {
        let format = "%H|%gd|%gs|%P"
        let output = try await commandRunner.run(arguments: [
            "stash", "list", "--format=\(format)"
        ], in: repository)

        return output.components(separatedBy: .newlines)
            .filter { !$0.isEmpty }
            .compactMap { line -> Stash? in
                let parts = line.components(separatedBy: "|")
                guard parts.count >= 4 else { return nil }

                let sha = parts[0]
                let indexPart = parts[1] // e.g., "stash@{0}"
                let message = parts[2]
                let parent = parts[3]

                // Extract index from "stash@{0}" format
                let indexString = indexPart.replacingOccurrences(of: "stash@{", with: "").replacingOccurrences(of: "}", with: "")
                guard let index = Int(indexString) else { return nil }

                return Stash(index: index, message: message, sha: sha, parentSHA: parent)
            }
    }

    /// Create a stash
    func stash(message: String? = nil, in repository: URL) async throws {
        var args = ["stash", "push"]
        if let msg = message {
            args.append(contentsOf: ["-m", msg])
        }
        try await commandRunner.runNoOutput(arguments: args, in: repository)
    }

    /// Pop the most recent stash
    func popStash(in repository: URL) async throws {
        try await commandRunner.runNoOutput(arguments: ["stash", "pop"], in: repository)
    }

    /// Apply a stash by index (keeps the stash in the list)
    func applyStash(index: Int, in repository: URL) async throws {
        try await commandRunner.runNoOutput(arguments: ["stash", "apply", "stash@{\(index)}"], in: repository)
    }

    /// Drop a stash by index
    func dropStash(index: Int, in repository: URL) async throws {
        try await commandRunner.runNoOutput(arguments: ["stash", "drop", "stash@{\(index)}"], in: repository)
    }

    /// Get the full diff text for a stash entry (git stash show -p)
    func getStashDiff(stashRef: String, in repository: URL) async throws -> String {
        try await commandRunner.run(arguments: ["stash", "show", "-p", stashRef], in: repository)
    }

    /// Get changed files for a stash entry (git stash show --name-status)
    func getStashChangedFiles(stashRef: String, in repository: URL) async throws -> [FileChange] {
        let output = try await commandRunner.run(arguments: ["stash", "show", "--name-status", stashRef], in: repository)

        return output.components(separatedBy: .newlines)
            .filter { !$0.isEmpty }
            .compactMap { line -> FileChange? in
                let parts = line.components(separatedBy: "\t")
                guard parts.count >= 2 else { return nil }

                let statusChar = parts[0]
                let path = parts[1]

                guard let status = FileStatus(rawValue: statusChar) else { return nil }
                return FileChange(path: path, status: status)
            }
    }

    // MARK: - Remote Operations

    /// Get all remotes
    func getRemotes(in repository: URL) async throws -> [Remote] {
        let output = try await commandRunner.run(arguments: ["remote", "-v"], in: repository)

        var remotes: [Remote] = []
        var seenNames: Set<String> = []

        for line in output.components(separatedBy: .newlines) {
            guard !line.isEmpty else { continue }

            let parts = line.components(separatedBy: .whitespaces).filter { !$0.isEmpty }
            guard parts.count >= 2 else { continue }

            let name = parts[0]
            let urlString = parts[1]

            // Skip duplicate entries (fetch/push for same remote)
            if seenNames.contains(name) { continue }
            seenNames.insert(name)

            guard let url = URL(string: urlString) else { continue }
            remotes.append(Remote(name: name, fetchURL: url))
        }

        return remotes
    }

    /// Fetch from all remotes
    func fetch(in repository: URL) async throws {
        try await commandRunner.runNoOutput(arguments: ["fetch", "--all"], in: repository)
    }

    /// Push to a remote
    func push(to remote: String, branch: String, force: Bool = false, in repository: URL) async throws {
        var args = ["push"]
        if force {
            args.append("--force")
        }
        args.append(contentsOf: [remote, branch])
        try await commandRunner.runNoOutput(arguments: args, in: repository)
    }

    /// Remove a remote
    func removeRemote(named name: String, in repository: URL) async throws {
        try await commandRunner.runNoOutput(arguments: ["remote", "remove", name], in: repository)
    }

    // MARK: - Working Tree Operations

    /// Get working tree status
    /// Uses --porcelain=v2 for reliable field-based parsing (not character-position parsing)
    func getStatus(in repository: URL) async throws -> WorkingTreeStatus {
        let output = try await commandRunner.run(arguments: ["status", "--porcelain=v2"], in: repository)

        var staged: [FileChange] = []
        var unstaged: [FileChange] = []
        var untrackedFiles: [FileChange] = []

        for line in output.components(separatedBy: .newlines) {
            guard !line.isEmpty else { continue }

            // v2 format is field-based, not character-position based:
            // Changed entry: "1 .M N... 100644 100644 100644 <sha> <sha> <path>"
            //   - Field 1: staged info (e.g., "1" = 1 hunk, ".M" = index unchanged, worktree modified)
            //   - Field 2: index status + worktree status (e.g., ".M", "M ", "??")
            //   - Last field: path (may contain spaces, separated by tab)
            // Untracked entry: "? <path>"
            // Untracked in v2 format: "? <path>" — path may contain spaces
            if line.hasPrefix("? ") {
                let path = String(line.dropFirst(2))
                untrackedFiles.append(FileChange(path: path, status: .untracked))
                continue
            }

            let parts = line.components(separatedBy: " ")

            guard parts.count >= 3 else { continue }

            let statusField = parts[1]

            // For tracked files, statusField has 2 chars: e.g., ".M", "M ", "1M"
            guard statusField.count >= 2 else { continue }

            let indexStatus = String(statusField[statusField.startIndex])
            let workTreeStatus = String(statusField[statusField.index(after: statusField.startIndex)])
            // Path starts after the 8th field (hunk count, status, N..., 3 modes, 2 SHAs)
            // Use parts array to skip metadata and rejoin to handle paths with spaces
            let path = parts.dropFirst(8).joined(separator: " ")

            // Staged: index status is not space and not "?"
            if indexStatus != " " && indexStatus != "?" {
                if let status = FileStatus(rawValue: indexStatus) {
                    staged.append(FileChange(path: path, status: status))
                }
            }

            // Unstaged: worktree status is not space and not "?"
            if workTreeStatus != " " && workTreeStatus != "?" {
                if let status = FileStatus(rawValue: workTreeStatus) {
                    unstaged.append(FileChange(path: path, status: status))
                }
            }
        }

        return WorkingTreeStatus(stagedFiles: staged, unstagedFiles: unstaged, untrackedFiles: untrackedFiles)
    }

    /// Stage files for commit
    func stage(files: [String], in repository: URL) async throws {
        var args = ["add"]
        args.append(contentsOf: files)
        try await commandRunner.runNoOutput(arguments: args, in: repository)
    }

    /// Unstage files
    func unstage(files: [String], in repository: URL) async throws {
        try await commandRunner.runNoOutput(arguments: ["reset", "HEAD", "--"] + files, in: repository)
    }

    /// Create a commit
    func commit(message: String, in repository: URL) async throws {
        try await commandRunner.runNoOutput(arguments: ["commit", "-m", message], in: repository)
    }

    // MARK: - Diff Operations

    /// Get diff for a specific file
    func getDiff(for file: String, in repository: URL) async throws -> DiffResult {
        let output = try await commandRunner.run(arguments: ["diff", "--", file], in: repository)
        return diffParser.parseDiff(output, filePath: file)
    }

    /// Get staged diff for a specific file
    func getStagedDiff(for file: String, in repository: URL) async throws -> DiffResult {
        let output = try await commandRunner.run(arguments: ["diff", "--cached", "--", file], in: repository)
        return diffParser.parseDiff(output, filePath: file)
    }

    /// Get diff for a commit (all files)
    func getCommitDiff(for sha: String, in repository: URL) async throws -> [DiffResult] {
        let output = try await commandRunner.run(arguments: ["show", "--format=", "-p", sha], in: repository)
        return diffParser.parseCommitDiff(output)
    }

    /// Get diff for a specific file in a commit
    func getDiffForCommitFile(file: String, commitSHA: String, in repository: URL) async throws -> DiffResult {
        let output = try await commandRunner.run(arguments: ["show", "--format=", "-p", commitSHA, "--", file], in: repository)
        return diffParser.parseDiff(output, filePath: file)
    }

    /// Get raw content of a file at a specific revision (e.g. "HEAD", "HEAD~1")
    func getFileContent(path: String, at revision: String, in repository: URL) async throws -> String {
        try await commandRunner.run(arguments: ["show", "\(revision):\(path)"], in: repository)
    }

    /// Get the staged (index) version of a file
    func getStagedFileContent(path: String, in repository: URL) async throws -> String {
        try await commandRunner.run(arguments: ["show", ":\(path)"], in: repository)
    }
}
