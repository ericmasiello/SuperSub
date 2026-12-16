//
//  TemporarilyOutSectionView.swift
//  SubTimer
//
//  Created by SubTimer on 2/13/26.
//

import SwiftUI

/// Component for displaying the temporarily out players section
struct TemporarilyOutSectionView: View {
    // MARK: - Properties

    let players: [Player]
    let totalPlayTime: (Player) -> TimeInterval
    let onReturnToBench: (Player) -> Void
    var isAdHoc: (Player) -> Bool = { _ in false }

    // MARK: - Body

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Header
            Label("Temporarily Out", systemImage: "exclamationmark.triangle")
                .font(.title3)
                .bold()

            // Content

            // A plain (not Lazy) VStack: this section only ever holds a
            // handful of temporarily-out players at once, and a LazyVStack
            // here was observed to sometimes fail to materialize its single
            // row when scrolled to specific offsets within the outer
            // ScrollView - not worth the laziness for a list this short.
            VStack(spacing: 8) {
                ForEach(players) { player in
                    TemporarilyOutPlayerRowView(
                        player: player,
                        totalPlayTime: totalPlayTime(player),
                        onReturnToBench: { onReturnToBench(player) },
                        isAdHoc: isAdHoc(player)
                    )
                    .padding(.horizontal, 4)
                    .background(
                        RoundedRectangle(cornerRadius: 12).fill(Color.yellow.opacity(0.1))
                    )
                }
            }
        }
    }
}

// MARK: - Preview

#Preview("With Temporarily Out Players") {
    let totals: [String: TimeInterval] = ["John Doe": 300, "Jane Smith": 450, "Mike Johnson": 180]
    TemporarilyOutSectionView(
        players: [
            Player(name: "John Doe"),
            Player(name: "Jane Smith"),
            Player(name: "Mike Johnson")
        ],
        totalPlayTime: { totals[$0.name] ?? 0 },
        onReturnToBench: { player in print("Return: \(player.name)") }
    )
    .padding()
}

#Preview("Single Player") {
    TemporarilyOutSectionView(
        players: [
            Player(name: "Solo Out")
        ],
        totalPlayTime: { _ in 200 },
        onReturnToBench: { _ in }
    )
    .padding()
}

#Preview("Multiple Players") {
    let totals: [String: TimeInterval] = ["Player 1": 100, "Player 2": 500, "Player 3": 250, "Player 4": 75]
    TemporarilyOutSectionView(
        players: [
            Player(name: "Player 1"),
            Player(name: "Player 2"),
            Player(name: "Player 3"),
            Player(name: "Player 4")
        ],
        totalPlayTime: { totals[$0.name] ?? 0 },
        onReturnToBench: { _ in }
    )
    .padding()
}

#Preview("Zero Play Time") {
    TemporarilyOutSectionView(
        players: [
            Player(name: "New Player Out")
        ],
        totalPlayTime: { _ in 0 },
        onReturnToBench: { _ in }
    )
    .padding()
}
