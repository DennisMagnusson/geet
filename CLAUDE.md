# GitVision - CLAUDE.md

GitVision is a lightweight Git GUI tool for macOS built with SwiftUI, inspired by GitKraken.

## What it does

- **Multi-tab repository support** - Open multiple Git repositories in separate tabs
- **Three-panel layout**:
  - **Left panel** - Branches (local & remote) and remotes list
  - **Middle panel** - Visual commit graph + file diff viewer
  - **Right panel** - Staged/unstaged files, commit composition
- **Git operations** - Stage, commit, stash, checkout, push, fetch, branch management

## Tech Stack

- SwiftUI (macOS 14.0+)
- Swift 5.9
- No external dependencies - uses git CLI commands via `Process`

## Build

```bash
./build.sh
```

This compiles all 38 Swift files with `swiftc` into a binary at `build/GitVision`.

**Build output**: `build/GitVision`

## Run

```bash
./run.sh
```

Or run the binary directly: `./build/GitVision`

## Open in Xcode (optional)

```bash
xcodegen generate
open GitVision.xcodeproj
```

## Project Structure

```
GitVision/
├── App/           - App entry point, AppDelegate
├── Models/        - Repository, Branch, Commit, Stash, Remote, FileChange, DiffResult
├── Services/      - GitService (all git ops), GitCommandRunner, DiffParser, RepositoryManager
├── ViewModels/    - RepositoryViewModel, BranchViewModel, CommitViewModel, DiffViewModel
└── Views/
    ├── MainWindow/    - MainWindowView, TabBarView, ToolbarView
    ├── LeftPanel/     - BranchListView, RemoteListView, ResizableDivider
    ├── MiddlePanel/   - GraphView, CommitNodeView, BranchLineView, DiffView
    └── RightPanel/    - StagedFilesView, UnstagedFilesView, CommitBoxView, FileListView
```

## Known Build Warnings (non-blocking)

1. `RepositoryViewModel.swift:44` - Main actor isolation with `.shared` (Swift 6 error in future)
2. `GraphView.swift:34-35` - Unused mutable variables `laneAssignments` and `availableLanes`
