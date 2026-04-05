# Geet

A lightweight Git GUI for macOS, built with SwiftUI. Inspired by GitKraken.

## Features

- **Multi-tab repository support** — Open multiple Git repositories in separate tabs
- **Three-panel layout**
  - **Left panel** — Local & remote branches, remotes list
  - **Middle panel** — Visual commit graph + file diff viewer
  - **Right panel** — Staged/unstaged files, commit composition
- **Full Git operations** — Stage, commit, stash, checkout, branch management, push, fetch, merge, rebase, cherry-pick, revert
- **No external dependencies** — Uses the `git` CLI via `Process` under the hood
- **macOS-native** — Built entirely with SwiftUI for a familiar, responsive experience

## Requirements

- **macOS 14.0+** (Sonoma or later)
- **Swift 5.9+** (included with Xcode)
- **git** CLI installed and in your `PATH`

### Optional

- **XcodeGen** — Only needed if you prefer building via an Xcode project instead of the command line

## Building

### Option 1: Command Line (No Xcode Required)

```bash
./build.sh
```

This compiles all Swift sources with `swiftc` and produces a binary at `build/Geet`.

### Option 2: Xcode

```bash
xcodegen generate  # Generate the Xcode project from project.yml
open Geet.xcodeproj
# Build and run from Xcode
```

### Option 3: Create a .app Bundle

```bash
./export.sh
```

This packages the binary into a proper macOS `.app` bundle at `build/Geet.app`. You can drag this to Applications or open it with `open build/Geet.app`.

## Running

```bash
./run.sh
```

This will build if needed and launch the app. You can also run the binary directly:

```bash
./build/Geet
```

Or open the app bundle:

```bash
open build/Geet.app
```

## Usage

1. **Open a repository** — Drag a folder onto the app window, or use **File → Open Repository**
2. **Browse branches** — Expand local and remote branches in the left panel
3. **View commit history** — Click any commit in the graph to see its diff
4. **Stage files** — Click files in the right panel to stage/unstage them for commit
5. **Commit** — Write a message and click **Commit** to create a new commit
6. **Push / Fetch** — Use the toolbar buttons or right-click context menus

### Keyboard & Mouse Tips

- Right-click branches, commits, and files for context menus with relevant actions
- Click the panel dividers to resize them
- Use the tab bar to switch between open repositories

## Project Structure

```
Geet/
├── App/               App entry point (main.swift, AppDelegate)
├── Models/            Data models (Repository, Branch, Commit, Stash, Remote, FileChange, DiffResult)
├── Services/          Business logic
│   ├── GitService         High-level git operations (async actor)
│   ├── GitCommandRunner   Wraps git CLI invocations
│   ├── DiffParser         Parses diff output into structured data
│   ├── LaneAssigner       Assigns graph lanes for commit visualization
│   └── RepositoryManager  Manages open repositories and tabs
├── ViewModels/        View state and logic (MVVM pattern)
│   ├── RepositoryViewModel
│   ├── BranchViewModel
│   ├── CommitViewModel
│   └── DiffViewModel
└── Views/             SwiftUI views
    ├── MainWindow/    MainWindowView, TabBarView, ToolbarView
    ├── LeftPanel/     BranchListView, RemoteListView, ResizableDivider
    ├── MiddlePanel/    GraphView, CommitNodeView, BranchLineView, DiffView
    ├── RightPanel/     StagedFilesView, UnstagedFilesView, CommitBoxView
    ├── Components/     Shared UI components (ErrorBannerView, etc.)
    └── Shared/         Cross-cutting views (CommitMetadataView, FileIcon, etc.)

Root level scripts:
  build.sh    Compiles with swiftc
  run.sh      Builds (if needed) and launches the app
  export.sh   Packages as a .app bundle
```

## Architecture

Geet follows the **MVVM** pattern with SwiftUI:

- **Models** — Plain Swift structs representing Git concepts (Commit, Branch, etc.)
- **Views** — SwiftUI views that observe ViewModels for state
- **ViewModels** — ObservableObjects that bridge Models and Views, handle user actions
- **Services** — Actor-based services (e.g. `GitService`) that run async git operations

Git operations are implemented by invoking the `git` CLI via `Process`. The `GitService` actor provides a clean, high-level API without depending on any external libraries.

## Contributing

This is a personal project. Issues and ideas are welcome, but PRs may not be accepted. Feel free to fork and adapt it for your own needs.
