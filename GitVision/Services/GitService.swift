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

    // MARK: - Commit Operations

    /// Get commit history
    func getCommits(in repository: URL, limit: Int = 100, skip: Int = 0) async throws -> [Commit] {
        let format = "%H|%s|%an|%ae|%aI|%P"
        let output = try await commandRunner.run(arguments: [
            "log", "--format=\(format)", "-n", "\(limit)", "--skip", "\(skip)"
        ], in: repository)

        let dateFormatter = ISO8601DateFormatter()
        dateFormatter.formatOptions = [.withInternetDateTime]

        return output.components(separatedBy: .newlines)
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

    /// Drop a stash by index
    func dropStash(index: Int, in repository: URL) async throws {
        try await commandRunner.runNoOutput(arguments: ["stash", "drop", "stash@{\(index)}"], in: repository)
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
    func getStatus(in repository: URL) async throws -> WorkingTreeStatus {
        let output = try await commandRunner.run(arguments: ["status", "--porcelain=v1"], in: repository)

        var staged: [FileChange] = []
        var unstaged: [FileChange] = []

        for line in output.components(separatedBy: .newlines) {
            guard line.count >= 3 else { continue }

            let indexStatus = String(line[line.startIndex])
            let workTreeStatus = String(line[line.index(after: line.startIndex)])
            let path = String(line.dropFirst(2)).trimmingCharacters(in: .whitespaces)

            // Staged changes (index status)
            if indexStatus != " " && indexStatus != "?" {
                if let status = FileStatus(rawValue: indexStatus) {
                    staged.append(FileChange(path: path, status: status))
                }
            }

            // Unstaged changes (work tree status) - but NOT for untracked files
            if workTreeStatus != " " && workTreeStatus != "?" {
                if let status = FileStatus(rawValue: workTreeStatus) {
                    unstaged.append(FileChange(path: path, status: status))
                }
            }

            // Untracked files
            if indexStatus == "?" && workTreeStatus == "?" {
                unstaged.append(FileChange(path: path, status: .untracked))
            }
        }

        return WorkingTreeStatus(stagedFiles: staged, unstagedFiles: unstaged, untrackedFiles: [])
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
        let output = try await commandRunner.run(arguments: ["diff", file], in: repository)
        return diffParser.parseDiff(output, filePath: file)
    }

    /// Get staged diff for a specific file
    func getStagedDiff(for file: String, in repository: URL) async throws -> DiffResult {
        let output = try await commandRunner.run(arguments: ["diff", "--cached", file], in: repository)
        return diffParser.parseDiff(output, filePath: file)
    }

    /// Get diff for a commit
    func getCommitDiff(for sha: String, in repository: URL) async throws -> [DiffResult] {
        let output = try await commandRunner.run(arguments: ["show", "--format=", "--name-status", sha], in: repository)
        return diffParser.parseCommitDiff(output)
    }
}
