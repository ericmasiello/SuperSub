//
//  ActivePlayersSectionView.swift
//  SubTimer
//
//  Created by SubTimer on 2/13/26.
//

import SwiftUI

/// The Active section of the Timer screen's single `List`. Rows can be
/// dragged to reorder within the section (never into the Bench): the top row
/// is Next Out. Outside edit mode a long press picks a row up; in edit mode
/// (Reorder mode) the drag handles show. A trailing swipe offers "Out" and
/// "Sub Out" (ADR-0017).
struct ActivePlayersSectionView: View {
    // MARK: - Properties

    let players: [Player]
    let maxActiveCount: Int
    /// A player's current Stint time as of the given moment.
    let currentPlayDuration: (Player, Date) -> TimeInterval
    /// Whether the Game's timer runs. While it does, each row's time updates
    /// every second on its own; while it's paused, the times stand still.
    var isRunning = false
    /// The Game's Preferred Play Time, which puts a Stint clock into Overtime.
    var preferredPlayTimeSeconds = 0
    /// Called with the drag's source offsets and destination; `nil` turns
    /// reordering off.
    let onMove: ((IndexSet, Int) -> Void)?
    /// Each player's current-Stint position, shown on their row when set.
    var currentPosition: (Player) -> String? = { _ in nil }
    var isAdHoc: (Player) -> Bool = { _ in false }
    /// The "Out" swipe action (and the full swipe): mark Temporarily Out.
    var onTemporarilyOut: (Player) -> Void = { _ in }
    /// The "Sub Out" swipe action: a Manual Substitution with this player going out.
    var onSubOut: (Player) -> Void = { _ in }

    // MARK: - Body

    var body: some View {
        Section {
            if players.isEmpty {
                emptyStateView
                    .athleticCardRow(.only)
            } else {
                ForEach(Array(players.enumerated()), id: \.element.id) { index, player in
                    playerRow(player: player, index: index)
                        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                            // The first button is the full swipe's action.
                            TemporarilyOutSwipeButton { onTemporarilyOut(player) }
                            Button("Sub Out", systemImage: "arrow.left.arrow.right") { onSubOut(player) }
                                .tint(AthleticColor.primary)
                        }
                        .athleticCardRow(CardRowPosition(index: index, count: players.count))
                }
                .onMove(perform: onMove)
            }
        } header: {
            headerView
        }
    }

    // MARK: - Helper Views

    private var headerView: some View {
        PlayerSectionHeader(
            title: "Active Players", count: "\(players.count)/\(maxActiveCount)"
        ) {
            PlayerSectionSymbol(systemImage: "figure.run", color: AthleticColor.primary)
        }
    }

    /// Each row redraws itself every second while the timer runs: nothing
    /// in the `ForEach`'s data changes on a tick, so without its own
    /// `TimelineView` a row would only update when something else redraws it.
    @ViewBuilder
    private func playerRow(player: Player, index: Int) -> some View {
        if isRunning {
            TimelineView(.periodic(from: .now, by: 1)) { context in
                playerRow(player: player, index: index, now: context.date)
            }
        } else {
            playerRow(player: player, index: index, now: Date())
        }
    }

    private func playerRow(player: Player, index: Int, now: Date) -> some View {
        ActivePlayerRowView(
            player: player,
            currentPlayDuration: currentPlayDuration(player, now),
            isNextToSubOut: isNextToSubOut(index),
            preferredPlayTimeSeconds: preferredPlayTimeSeconds,
            position: currentPosition(player),
            isAdHoc: isAdHoc(player)
        )
    }

    private var emptyStateView: some View {
        Text("No Active players. Tap + on a Bench player to activate.")
            .font(.bodySmall)
            .foregroundStyle(AthleticColor.onSurfaceVariant)
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: - Helper Methods

    private func isNextToSubOut(_ index: Int) -> Bool {
        guard players.count > 1 else { return false }
        return index == 0
    }
}

// MARK: - Preview

#Preview("With Active Players") {
    let durations: [String: TimeInterval] = [
        "John Doe": 120, "Jane Smith": 180, "Mike Johnson": 90, "Sarah Williams": 150
    ]
    ActivePlayersSectionView(
        players: [
            Player(name: "John Doe"),
            Player(name: "Jane Smith"),
            Player(name: "Mike Johnson"),
            Player(name: "Sarah Williams")
        ],
        maxActiveCount: 4,
        currentPlayDuration: { player, _ in durations[player.name] ?? 0 },
        preferredPlayTimeSeconds: 160,
        onMove: { source, destination in print("Moved \(source) to \(destination)") }
    )
    .timerPreviewList()
}

#Preview("Dark") {
    ActivePlayersSectionView(
        players: [Player(name: "John Doe"), Player(name: "Jane Smith")],
        maxActiveCount: 4,
        currentPlayDuration: { player, _ in player.name == "John Doe" ? 200 : 60 },
        preferredPlayTimeSeconds: 180,
        onMove: nil
    )
    .timerPreviewList()
    .preferredColorScheme(.dark)
}

#Preview("Reorder Mode") {
    List {
        ActivePlayersSectionView(
            players: [Player(name: "John Doe"), Player(name: "Jane Smith"), Player(name: "Mike Johnson")],
            maxActiveCount: 4,
            currentPlayDuration: { _, _ in 75 },
            onMove: { _, _ in }
        )
    }
    .timerListStyle(editMode: .active)
}

#Preview("Empty State") {
    ActivePlayersSectionView(
        players: [],
        maxActiveCount: 4,
        currentPlayDuration: { _, _ in 0 },
        onMove: nil
    )
    .timerPreviewList()
}

#Preview("Single Player") {
    ActivePlayersSectionView(
        players: [
            Player(name: "Solo Player")
        ],
        maxActiveCount: 4,
        currentPlayDuration: { _, _ in 200 },
        onMove: nil
    )
    .timerPreviewList()
}

#Preview("At Capacity") {
    let durations: [String: TimeInterval] = ["Player 1": 120, "Player 2": 180, "Player 3": 90]
    ActivePlayersSectionView(
        players: [
            Player(name: "Player 1"),
            Player(name: "Player 2"),
            Player(name: "Player 3")
        ],
        maxActiveCount: 3,
        currentPlayDuration: { player, _ in durations[player.name] ?? 0 },
        onMove: { source, destination in print("Moved \(source) to \(destination)") }
    )
    .timerPreviewList()
}

#Preview("Under Capacity") {
    let durations: [String: TimeInterval] = ["Player 1": 120, "Player 2": 180]
    ActivePlayersSectionView(
        players: [
            Player(name: "Player 1"),
            Player(name: "Player 2")
        ],
        maxActiveCount: 5,
        currentPlayDuration: { player, _ in durations[player.name] ?? 0 },
        onMove: nil
    )
    .timerPreviewList()
}
