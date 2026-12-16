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
    /// Called with the chosen bench player and the optional position for their
    /// new Stint; blank means none.
    let onSubstitute: (_ player: Player, _ position: String?) -> Void
    let onCancel: () -> Void
    /// Each bench player's Preferred Position on the current Team, offered as a
    /// chip on their row. Tapping the chip subs them in at that position;
    /// tapping the row itself never applies it.
    var preferredPosition: (Player) -> String? = { _ in nil }

    @State private var incomingPosition = ""

    // MARK: - Body

    var body: some View {
        NavigationStack {
            List {
                Section("Position") {
                    IncomingPositionField(
                        text: $incomingPosition,
                        accessibilityIdentifier: "manualSubstitution.position"
                    )
                }
                Section {
                    ForEach(benchPlayers) { benchPlayer in
                        benchPlayerRow(benchPlayer)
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

    private func benchPlayerRow(_ benchPlayer: Player) -> some View {
        HStack {
            Button {
                onSubstitute(benchPlayer, incomingPosition)
            } label: {
                HStack {
                    Text(benchPlayer.name)
                    Spacer()
                    Text("Total: \(TimeFormatter.format(totalPlayTime(benchPlayer)))")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.borderless)
            if let suggestion = preferredPosition(benchPlayer) {
                PreferredPositionChip(position: suggestion) {
                    onSubstitute(benchPlayer, suggestion)
                }
                .accessibilityLabel("Sub in \(benchPlayer.name) as \(suggestion)")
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
        onSubstitute: { player, position in print("Substituting in: \(player.name) at \(position ?? "nil")") },
        onCancel: { print("Cancelled") },
        preferredPosition: { $0.name == "Bob" ? "Defender" : nil }
    )
}

#Preview("With Single Player") {
    ManualSubstitutionSheetView(
        playerToSubOut: Player(name: "Alice"),
        benchPlayers: [
            Player(name: "Bob")
        ],
        totalPlayTime: { _ in 0 },
        onSubstitute: { player, position in print("Substituting in: \(player.name) at \(position ?? "nil")") },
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
        onSubstitute: { player, position in print("Substituting in: \(player.name) at \(position ?? "nil")") },
        onCancel: { print("Cancelled") }
    )
}

#Preview("Empty Bench (Edge Case)") {
    ManualSubstitutionSheetView(
        playerToSubOut: Player(name: "Alice"),
        benchPlayers: [],
        totalPlayTime: { _ in 0 },
        onSubstitute: { player, position in print("Substituting in: \(player.name) at \(position ?? "nil")") },
        onCancel: { print("Cancelled") }
    )
}
