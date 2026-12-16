//
//  GameSettingsSheetView.swift
//  SubTimer
//
//  Created by SubTimer on 12/15/26.
//

import SwiftUI

/// The "This Game" sheet: overrides Preferred Play Time and Active Players
/// Count for the open Game only. The Team's defaults for new Games stay in
/// Settings (#94).
struct GameSettingsSheetView: View {
    // MARK: - Properties

    let preferredTimeSeconds: Int
    let activePlayersCount: Int
    /// Players taking part in this Game (Roster plus Ad-hoc Players): the
    /// Active Players Count's upper bound.
    let participantCount: Int
    let currentlyActiveCount: Int
    let onPreferredTimeChange: (Int) -> Void
    let onActivePlayersChange: (Int) -> Void
    let onDone: () -> Void

    // MARK: - Body

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    ActivePlayersStepperView(
                        activePlayersCount: activePlayersCount,
                        maxPlayers: participantCount,
                        onChange: onActivePlayersChange
                    )

                    PreferredTimePickerView(
                        preferredTimeSeconds: preferredTimeSeconds,
                        onChange: onPreferredTimeChange
                    )
                } footer: {
                    Text(footerText)
                }
            }
            .navigationTitle("This Game")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done", action: onDone)
                }
            }
        }
        .presentationDetents([.medium])
    }

    private var footerText: String {
        let base = "Applies to the current Game only. Team defaults for new Games are in Settings."
        guard currentlyActiveCount > activePlayersCount else { return base }
        return base + " \(currentlyActiveCount) players are Active; nobody is benched automatically."
    }
}

// MARK: - Preview

#Preview("This Game") {
    GameSettingsSheetView(
        preferredTimeSeconds: 120,
        activePlayersCount: 4,
        participantCount: 8,
        currentlyActiveCount: 4,
        onPreferredTimeChange: { print("Preferred time: \($0)") },
        onActivePlayersChange: { print("Active players: \($0)") },
        onDone: {}
    )
}

#Preview("Lowered Below Active") {
    GameSettingsSheetView(
        preferredTimeSeconds: 60,
        activePlayersCount: 2,
        participantCount: 8,
        currentlyActiveCount: 4,
        onPreferredTimeChange: { print("Preferred time: \($0)") },
        onActivePlayersChange: { print("Active players: \($0)") },
        onDone: {}
    )
}
