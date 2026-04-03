import SwiftUI

/// Wrapper that adds graph layout data to a stash for rendering in the commit graph.
struct StashGraphEntry: Identifiable {
    let id: UUID
    let stash: Stash
    let lane: Int
    let isNewest: Bool
    let isOldest: Bool

    /// Diamond-shaped node color for stash entries
    var nodeColor: Color { .orange }
}
