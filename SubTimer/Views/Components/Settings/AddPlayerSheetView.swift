//
//  AddPlayerSheetView.swift
//  SubTimer
//
//  Created by SubTimer on 2/13/26.
//

import SwiftUI

/// Component for the add player sheet: a new Player by name, or an existing
/// Player from another Team's Roster.
struct AddPlayerSheetView: View {
    // MARK: - Properties

    @Binding var playerName: String
    /// Players on another Team's Roster but not this one; the section is hidden
    /// when empty.
    var existingPlayers: [Player] = []
    var onAddExisting: (Player) -> Void = { _ in }
    let onCancel: () -> Void
    let onAdd: () -> Void

    // MARK: - Computed Properties

    private var isNameValid: Bool {
        !playerName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    // MARK: - Body

    var body: some View {
        NavigationStack {
            Form {
                TextField("Player Name", text: $playerName)
                    .textInputAutocapitalization(.words)

                if !existingPlayers.isEmpty {
                    existingPlayersSection
                }
            }
            .navigationTitle("Add Player")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        onCancel()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") {
                        onAdd()
                    }
                    .disabled(!isNameValid)
                }
            }
        }
    }
}

// MARK: - Subviews

extension AddPlayerSheetView {
    private var existingPlayersSection: some View {
        Section {
            ForEach(existingPlayers) { player in
                Button {
                    onAddExisting(player)
                } label: {
                    VStack(alignment: .leading) {
                        Text(player.name)
                            .font(.body)
                            .foregroundStyle(.primary)
                        Text(teamNames(of: player))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .accessibilityLabel(player.name)
                .accessibilityIdentifier("addPlayer.existing")
            }
        } header: {
            Text("From Other Teams")
        }
    }

    private func teamNames(of player: Player) -> String {
        (player.rosterMemberships ?? [])
            .compactMap { $0.team?.name }
            .sorted { $0.localizedStandardCompare($1) == .orderedAscending }
            .joined(separator: ", ")
    }
}

// MARK: - Preview

#Preview("Empty Name") {
    AddPlayerSheetView(
        playerName: .constant(""),
        onCancel: { print("Cancelled") },
        onAdd: { print("Add player") }
    )
}

#Preview("With Name") {
    AddPlayerSheetView(
        playerName: .constant("Alice"),
        onCancel: { print("Cancelled") },
        onAdd: { print("Add player") }
    )
}

#Preview("With Players From Other Teams") {
    AddPlayerSheetView(
        playerName: .constant(""),
        existingPlayers: [Player(name: "Alice"), Player(name: "Bob")],
        onAddExisting: { print("Add existing \($0.name)") },
        onCancel: { print("Cancelled") },
        onAdd: { print("Add player") }
    )
}

#Preview("With Whitespace Only") {
    AddPlayerSheetView(
        playerName: .constant("   "),
        onCancel: { print("Cancelled") },
        onAdd: { print("Add player") }
    )
}

#Preview("Long Name") {
    AddPlayerSheetView(
        playerName: .constant("Alexander Christopher Johnson"),
        onCancel: { print("Cancelled") },
        onAdd: { print("Add player") }
    )
}
