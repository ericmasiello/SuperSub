//
//  ManualSubstitutionSheetView.swift
//  SubTimer
//
//  Created by SubTimer on 2/13/26.
//

import SwiftUI

/// Component for the manual substitution sheet where user selects which bench player to sub in
struct ManualSubstitutionSheetView: View {
    // MARK: - Properties

    let playerToSubOut: Player
    let benchPlayers: [Player]
    let totalPlayTime: (Player) -> TimeInterval
    let onSubstitute: (Player) -> Void
    let onCancel: () -> Void

    // MARK: - Body

    var body: some View {
        NavigationStack {
            List {
                ForEach(benchPlayers) { benchPlayer in
                    Button {
                        onSubstitute(benchPlayer)
                    } label: {
                        HStack {
                            Text(benchPlayer.name)
                            Spacer()
                            Text("Total: \(TimeFormatter.format(totalPlayTime(benchPlayer)))")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
            .navigationTitle("Select Player to Sub In")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        onCancel()
                    }
                }
            }
        }
    }
}

// MARK: - Preview

#Preview("With Multiple Players") {
    ManualSubstitutionSheetView(
        playerToSubOut: Player(name: "Alice"),
        benchPlayers: [
            Player(name: "Bob"),
            Player(name: "Charlie"),
            Player(name: "Diana")
        ],
        totalPlayTime: { _ in 0 },
        onSubstitute: { player in print("Substituting in: \(player.name)") },
        onCancel: { print("Cancelled") }
    )
}

#Preview("With Single Player") {
    ManualSubstitutionSheetView(
        playerToSubOut: Player(name: "Alice"),
        benchPlayers: [
            Player(name: "Bob")
        ],
        totalPlayTime: { _ in 0 },
        onSubstitute: { player in print("Substituting in: \(player.name)") },
        onCancel: { print("Cancelled") }
    )
}

#Preview("With Play Time Data") {
    let totals: [String: TimeInterval] = ["Bob": 300, "Charlie": 180, "Diana": 420]
    ManualSubstitutionSheetView(
        playerToSubOut: Player(name: "Alice"),
        benchPlayers: [
            Player(name: "Bob"),
            Player(name: "Charlie"),
            Player(name: "Diana")
        ],
        totalPlayTime: { totals[$0.name] ?? 0 },
        onSubstitute: { player in print("Substituting in: \(player.name)") },
        onCancel: { print("Cancelled") }
    )
}

#Preview("Empty Bench (Edge Case)") {
    ManualSubstitutionSheetView(
        playerToSubOut: Player(name: "Alice"),
        benchPlayers: [],
        totalPlayTime: { _ in 0 },
        onSubstitute: { player in print("Substituting in: \(player.name)") },
        onCancel: { print("Cancelled") }
    )
}
