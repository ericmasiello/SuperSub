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
            // A List, not a stack: the menu Picker and Stepper keep their
            // labelled row look, which Settings shares (#101).
            List {
                Section {
                    ActivePlayersStepperView(
                        activePlayersCount: activePlayersCount,
                        maxPlayers: participantCount,
                        onChange: onActivePlayersChange
                    )
                    .athleticCardRow(.first)

                    PreferredTimePickerView(
                        preferredTimeSeconds: preferredTimeSeconds,
                        onChange: onPreferredTimeChange
                    )
                    .athleticCardRow(.last)
                } footer: {
                    AthleticInfoNote(text: footerText)
                        .padding(.top, 8)
                        .listRowInsets(EdgeInsets(top: 0, leading: 16, bottom: 0, trailing: 16))
                }
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .athleticSheetChrome(title: "This Game")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    // The changes already applied, so closing is "Done".
                    AthleticSheetCloseButton(label: "Done", action: onDone)
                }
                .sharedBackgroundVisibility(.hidden)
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

#Preview("This Game, dark") {
    GameSettingsSheetView(
        preferredTimeSeconds: 120,
        activePlayersCount: 4,
        participantCount: 8,
        currentlyActiveCount: 4,
        onPreferredTimeChange: { print("Preferred time: \($0)") },
        onActivePlayersChange: { print("Active players: \($0)") },
        onDone: {}
    )
    .preferredColorScheme(.dark)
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
