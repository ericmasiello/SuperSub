//
//  ActivePlayersSectionView.swift
//  SubTimer
//
//  Created by SubTimer on 2/13/26.
//

import SwiftUI

/// The Active section of the Timer screen's single `List`. Rows can be
/// dragged to reorder within the section (never into the Bench): the top row
/// is Next Out. Place it inside a `List` whose edit mode is `.active`, so the
/// drag handles show.
struct ActivePlayersSectionView: View {
    // MARK: - Properties

    let players: [Player]
    let maxActiveCount: Int
    let currentPlayDuration: (Player) -> TimeInterval
    let onPlayerTap: (Player) -> Void
    /// Called with the drag's source offsets and destination; `nil` turns
    /// reordering off.
    let onMove: ((IndexSet, Int) -> Void)?
    /// Each player's current-Stint position, shown on their row when set.
    var currentPosition: (Player) -> String? = { _ in nil }
    var isAdHoc: (Player) -> Bool = { _ in false }
    // PROTOTYPE: set for the swipe variant; replaces the "…" button.
    var onSubOut: ((Player) -> Void)?
    var onTemporarilyOut: ((Player) -> Void)?

    // MARK: - Body

    var body: some View {
        Section {
            if players.isEmpty {
                emptyStateView
                    .playerSectionRow()
            } else {
                ForEach(Array(players.enumerated()), id: \.element.id) { index, player in
                    playerRow(player: player, index: index)
                        .modifier(PrototypeRowSwipe(
                            onSubOut: onSubOut.map { action in { action(player) } },
                            onTemporarilyOut: onTemporarilyOut.map { action in { action(player) } },
                            onTap: { onPlayerTap(player) }
                        ))
                        .playerSectionRow(background: rowBackground(index: index))
                }
                .onMove(perform: onMove)
            }
        } header: {
            headerView
        }
    }

    // MARK: - Helper Views

    private var headerView: some View {
        HStack {
            Label("Active Players", systemImage: "figure.run")
                .font(.title3)
                .bold()
            Spacer()
            Text("\(players.count)/\(maxActiveCount)")
                .foregroundStyle(.secondary)
        }
        .playerSectionHeader()
    }

    private func playerRow(player: Player, index: Int) -> some View {
        ActivePlayerRowView(
            player: player,
            currentPlayDuration: currentPlayDuration(player),
            isNextToSubOut: isNextToSubOut(index),
            onTap: { onPlayerTap(player) },
            position: currentPosition(player),
            isAdHoc: isAdHoc(player),
            showsMoreButton: onTemporarilyOut == nil
        )
    }

    private func rowBackground(index: Int) -> some View {
        isNextToSubOut(index)
            ? RoundedRectangle(cornerRadius: 12).fill(Color.appOrange.opacity(0.1))
            : RoundedRectangle(cornerRadius: 12).fill(Color(uiColor: .secondarySystemBackground))
    }

    private var emptyStateView: some View {
        Text("No active players. Tap a player on the bench to activate.")
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding()
            .background(Color(uiColor: .tertiarySystemBackground))
            .cornerRadius(8)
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
        currentPlayDuration: { durations[$0.name] ?? 0 },
        onPlayerTap: { player in print("Tapped: \(player.name)") },
        onMove: { source, destination in print("Moved \(source) to \(destination)") }
    )
    .timerPreviewList()
}

#Preview("Empty State") {
    ActivePlayersSectionView(
        players: [],
        maxActiveCount: 4,
        currentPlayDuration: { _ in 0 },
        onPlayerTap: { _ in },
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
        currentPlayDuration: { _ in 200 },
        onPlayerTap: { _ in },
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
        currentPlayDuration: { durations[$0.name] ?? 0 },
        onPlayerTap: { _ in },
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
        currentPlayDuration: { durations[$0.name] ?? 0 },
        onPlayerTap: { _ in },
        onMove: nil
    )
    .timerPreviewList()
}
