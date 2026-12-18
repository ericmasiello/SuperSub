//
//  BenchSectionView.swift
//  SubTimer
//
//  Created by SubTimer on 2/13/26.
//

import SwiftUI

/// The Bench section of the Timer screen's single `List`. Rows can be
/// dragged to reorder within the section (never into Active): the top row is
/// Next Up. Place it inside a `List` whose edit mode is `.active`, so the drag
/// handles show.
struct BenchSectionView: View {
    // MARK: - Properties

    let players: [Player]
    let activePlayersCount: Int
    let maxActiveCount: Int
    let totalPlayTime: (Player) -> TimeInterval
    let onPlayerTap: (Player) -> Void
    let onActivatePlayer: (Player) -> Void
    /// Called with the drag's source offsets and destination; `nil` turns
    /// reordering off.
    let onMove: ((IndexSet, Int) -> Void)?
    var isAdHoc: (Player) -> Bool = { _ in false }
    /// Shows the "Add player for this Game" button in the header when set.
    var onAddAdHocPlayer: (() -> Void)?
    // PROTOTYPE: set for the swipe variant; replaces the "…" button.
    var onTemporarilyOut: ((Player) -> Void)?

    // MARK: - Computed Properties

    private var canActivate: Bool {
        activePlayersCount < maxActiveCount
    }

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
            Label("Bench", systemImage: "person.2")
                .font(.title3)
                .bold()
            Spacer()
            Text("\(players.count)")
                .foregroundStyle(.secondary)
            if let onAddAdHocPlayer {
                Button(action: onAddAdHocPlayer) {
                    Image(systemName: "person.badge.plus")
                        .font(.title3)
                        .foregroundStyle(.appPurple)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Add player for this Game")
                .accessibilityIdentifier("timer.addAdHocPlayer")
            }
        }
        .playerSectionHeader()
    }

    private func playerRow(player: Player, index: Int) -> some View {
        BenchPlayerRowView(
            player: player,
            totalPlayTime: totalPlayTime(player),
            isNextUp: index == 0,
            canActivate: canActivate,
            onTap: { onPlayerTap(player) },
            onActivate: { onActivatePlayer(player) },
            isAdHoc: isAdHoc(player),
            showsMoreButton: onTemporarilyOut == nil
        )
    }

    private func rowBackground(index: Int) -> some View {
        index == 0
            ? RoundedRectangle(cornerRadius: 12).fill(Color.green.opacity(0.1))
            : RoundedRectangle(cornerRadius: 12).fill(Color(uiColor: .secondarySystemBackground))
    }

    private var emptyStateView: some View {
        Text("No players on bench")
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding()
            .background(Color(uiColor: .tertiarySystemBackground))
            .cornerRadius(8)
    }
}

// MARK: - Preview

#Preview("With Bench Players") {
    let totals: [String: TimeInterval] = ["John Doe": 180, "Jane Smith": 240, "Mike Johnson": 120]
    BenchSectionView(
        players: [
            Player(name: "John Doe"),
            Player(name: "Jane Smith"),
            Player(name: "Mike Johnson")
        ],
        activePlayersCount: 4,
        maxActiveCount: 4,
        totalPlayTime: { totals[$0.name] ?? 0 },
        onPlayerTap: { player in print("Tapped: \(player.name)") },
        onActivatePlayer: { player in print("Activate: \(player.name)") },
        onMove: { source, destination in print("Moved \(source) to \(destination)") }
    )
    .timerPreviewList()
}

#Preview("Empty Bench") {
    BenchSectionView(
        players: [],
        activePlayersCount: 4,
        maxActiveCount: 4,
        totalPlayTime: { _ in 0 },
        onPlayerTap: { _ in },
        onActivatePlayer: { _ in },
        onMove: nil
    )
    .timerPreviewList()
}

#Preview("Can Activate") {
    let totals: [String: TimeInterval] = ["John Doe": 180, "Jane Smith": 240]
    BenchSectionView(
        players: [
            Player(name: "John Doe"),
            Player(name: "Jane Smith")
        ],
        activePlayersCount: 2,
        maxActiveCount: 4,
        totalPlayTime: { totals[$0.name] ?? 0 },
        onPlayerTap: { _ in },
        onActivatePlayer: { _ in },
        onMove: { source, destination in print("Moved \(source) to \(destination)") }
    )
    .timerPreviewList()
}

#Preview("Cannot Activate") {
    let totals: [String: TimeInterval] = ["John Doe": 180, "Jane Smith": 240]
    BenchSectionView(
        players: [
            Player(name: "John Doe"),
            Player(name: "Jane Smith")
        ],
        activePlayersCount: 4,
        maxActiveCount: 4,
        totalPlayTime: { totals[$0.name] ?? 0 },
        onPlayerTap: { _ in },
        onActivatePlayer: { _ in },
        onMove: nil
    )
    .timerPreviewList()
}

#Preview("Single Bench Player") {
    BenchSectionView(
        players: [
            Player(name: "Solo Benched")
        ],
        activePlayersCount: 3,
        maxActiveCount: 4,
        totalPlayTime: { _ in 60 },
        onPlayerTap: { _ in },
        onActivatePlayer: { _ in },
        onMove: nil
    )
    .timerPreviewList()
}
