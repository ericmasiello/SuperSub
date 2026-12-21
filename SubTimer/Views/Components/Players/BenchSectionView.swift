//
//  BenchSectionView.swift
//  SubTimer
//
//  Created by SubTimer on 2/13/26.
//

import SwiftUI

/// The Bench section of the Timer screen's single `List`. Rows can be
/// dragged to reorder within the section (never into Active): the top row is
/// Next Up. Outside edit mode a long press picks a row up; in edit mode
/// (Reorder mode) the drag handles show. A trailing swipe offers "Out"
/// (ADR-0017).
struct BenchSectionView: View {
    // MARK: - Properties

    let players: [Player]
    let activePlayersCount: Int
    let maxActiveCount: Int
    let totalPlayTime: (Player) -> TimeInterval
    let onActivatePlayer: (Player) -> Void
    /// Called with the drag's source offsets and destination; `nil` turns
    /// reordering off.
    let onMove: ((IndexSet, Int) -> Void)?
    var isAdHoc: (Player) -> Bool = { _ in false }
    /// Shows the "Add player for this Game" button in the header when set.
    var onAddAdHocPlayer: (() -> Void)?
    /// The "Out" swipe action (and the full swipe): mark Temporarily Out.
    var onTemporarilyOut: (Player) -> Void = { _ in }

    // MARK: - Computed Properties

    private var canActivate: Bool {
        activePlayersCount < maxActiveCount
    }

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
                            TemporarilyOutSwipeButton { onTemporarilyOut(player) }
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
        PlayerSectionHeader(title: "Bench", count: "\(players.count)") {
            if let onAddAdHocPlayer {
                Button(action: onAddAdHocPlayer) {
                    Image(systemName: "person.badge.plus")
                        .font(.bodyLargeEmphasized)
                        .foregroundStyle(AthleticColor.primary)
                        .frame(minWidth: 44, minHeight: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.borderless)
                .accessibilityLabel("Add player for this Game")
                .accessibilityIdentifier("timer.addAdHocPlayer")
            } else {
                PlayerSectionSymbol(systemImage: "sofa")
            }
        }
    }

    private func playerRow(player: Player, index: Int) -> some View {
        BenchPlayerRowView(
            player: player,
            totalPlayTime: totalPlayTime(player),
            isNextUp: index == 0,
            canActivate: canActivate,
            onActivate: { onActivatePlayer(player) },
            isAdHoc: isAdHoc(player)
        )
    }

    private var emptyStateView: some View {
        Text("No players on bench")
            .font(.bodySmall)
            .foregroundStyle(AthleticColor.onSurfaceVariant)
            .frame(maxWidth: .infinity, alignment: .leading)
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
        onActivatePlayer: { player in print("Activate: \(player.name)") },
        onMove: { source, destination in print("Moved \(source) to \(destination)") }
    )
    .timerPreviewList()
}

#Preview("Dark") {
    BenchSectionView(
        players: [Player(name: "John Doe"), Player(name: "Jane Smith")],
        activePlayersCount: 2,
        maxActiveCount: 4,
        totalPlayTime: { _ in 95 },
        onActivatePlayer: { _ in },
        onMove: nil,
        onAddAdHocPlayer: {}
    )
    .timerPreviewList()
    .preferredColorScheme(.dark)
}

#Preview("Empty Bench") {
    BenchSectionView(
        players: [],
        activePlayersCount: 4,
        maxActiveCount: 4,
        totalPlayTime: { _ in 0 },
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
        onActivatePlayer: { _ in },
        onMove: nil
    )
    .timerPreviewList()
}
