//
//  AdHocPlayerSheetView.swift
//  SubTimer
//
//  Created by SubTimer on 12/15/26.
//

import SwiftUI

/// Asks for the name of an Ad-hoc Player: someone who joins the current Game
/// without being on the Team's Roster (#93). Only a name is collected; the
/// caller creates the `Player` and adds them to the back of the Bench.
struct AdHocPlayerSheetView: View {
    // MARK: - Properties

    let onCancel: () -> Void
    let onAdd: (String) -> Void

    @State private var playerName = ""

    // MARK: - Computed Properties

    private var trimmedName: String {
        playerName.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    // MARK: - Body

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Player Name", text: $playerName)
                        .textInputAutocapitalization(.words)
                        .accessibilityIdentifier("adHocPlayer.name")
                } footer: {
                    Text("Plays in this Game only. They won't be added to the Roster.")
                }
            }
            .navigationTitle("Add Player for This Game")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        onCancel()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") {
                        onAdd(trimmedName)
                    }
                    .disabled(trimmedName.isEmpty)
                }
            }
        }
    }
}

/// The neutral chip marking an Ad-hoc Player's row on the Timer screen, so
/// the coach can tell them apart from Roster players. Styled like a
/// `.neutral` `StatusChip`, but a single `Text`, so VoiceOver and UI tests
/// see a static text reading "Guest for this Game".
struct AdHocPlayerBadge: View {
    var body: some View {
        // Uppercased by hand: `.textCase` would uppercase the spoken label too.
        Text("GUEST")
            .font(.labelCaps)
            .tracking(AthleticFont.labelCapsTracking)
            .lineLimit(1)
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .foregroundStyle(StatusChip.Tone.neutral.foreground)
            .background(StatusChip.Tone.neutral.background, in: Capsule())
            .accessibilityLabel("Guest for this Game")
    }
}

// MARK: - Preview

#Preview("Add Ad-hoc Player") {
    AdHocPlayerSheetView(
        onCancel: { print("Cancelled") },
        onAdd: { print("Add \($0)") }
    )
}

#Preview("Badge") {
    HStack {
        Text("Sam")
            .font(.bodyLargeEmphasized)
        AdHocPlayerBadge()
    }
    .padding()
    .background(AthleticColor.surface)
}
