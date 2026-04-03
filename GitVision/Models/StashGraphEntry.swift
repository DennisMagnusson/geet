import SwiftUI

/// Represents a stash entry with computed layout data for the graph.
/// Lives alongside commits in the graph but on a dedicated stash lane.
struct StashGraphEntry: Identifiable {
    let id: UUID
    let stash: Stash
    let lane: Int           // always 4 (rightmost lane)
    let isNewest: Bool      // true for stash@{0}
    let isOldest: Bool      // true for the last stash in the list

    /// Diamond-shaped node color for stash entries
    var nodeColor: Color { .orange }
}
