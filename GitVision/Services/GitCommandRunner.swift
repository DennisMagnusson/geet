import Foundation

/// Executes Git CLI commands and returns raw output
actor GitCommandRunner {
    private let queue = DispatchQueue(label: "com.gitvision.gitcommandrunner", qos: .userInitiated)

    /// Runs a git command in the specified directory
    /// - Parameters:
    ///   - arguments: Command arguments (e.g., ["status", "--short"])
    ///   - directory: The repository directory to run the command in
    /// - Returns: The trimmed stdout output
    func run(arguments: [String], in directory: URL) async throws -> String {
        return try await withCheckedThrowingContinuation { continuation in
            queue.async {
                let process = Process()
                let stdoutPipe = Pipe()
                let stderrPipe = Pipe()

                process.executableURL = URL(fileURLWithPath: "/usr/bin/git")
                process.arguments = arguments
                process.currentDirectoryURL = directory
                process.standardOutput = stdoutPipe
                process.standardError = stderrPipe

                do {
                    try process.run()
                    process.waitUntilExit()

                    let stdoutData = stdoutPipe.fileHandleForReading.readDataToEndOfFile()
                    let stdout = String(data: stdoutData, encoding: .utf8) ?? ""

                    if process.terminationStatus != 0 {
                        let stderrData = stderrPipe.fileHandleForReading.readDataToEndOfFile()
                        let stderr = String(data: stderrData, encoding: .utf8) ?? ""
                        throw GitCommandError.exitCode(process.terminationStatus, stderr)
                    }

                    continuation.resume(returning: stdout.trimmingCharacters(in: .whitespacesAndNewlines))
                } catch {
                    continuation.resume(throwing: error)
                }
            }
        }
    }

    /// Runs a git command that doesn't require output (for mutations)
    func runNoOutput(arguments: [String], in directory: URL) async throws {
        _ = try await run(arguments: arguments, in: directory)
    }
}

/// Errors that can occur when running git commands
enum GitCommandError: LocalizedError {
    case exitCode(Int32, String)
    case executionFailed(String)

    var errorDescription: String? {
        switch self {
        case .exitCode(let code, let message):
            return "Git command failed with exit code \(code): \(message)"
        case .executionFailed(let message):
            return "Failed to execute git command: \(message)"
        }
    }
}
