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
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    AthleticTextField(
                        label: "Player Name", text: $playerName, prompt: "e.g. Sam Ortiz",
                        accessibilityIdentifier: "adHocPlayer.name")
                        .submitLabel(.done)
                        .onSubmit(add)
                    Text("Plays in this Game only. They won't be added to the Roster.")
                        .font(.bodySmall)
                        .foregroundStyle(AthleticColor.onSurfaceVariant)
                }
                .padding(16)
            }
            .safeAreaInset(edge: .bottom) {
                Button(action: add) {
                    Label("Add", systemImage: "person.badge.plus")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.athleticPrimary)
                .disabled(trimmedName.isEmpty)
                .padding(16)
                .background(AthleticColor.surface)
            }
            .athleticSheetChrome(title: "Add Player for This Game")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    AthleticSheetCloseButton(label: "Cancel", action: onCancel)
                }
                .sharedBackgroundVisibility(.hidden)
            }
        }
    }

    private func add() {
        guard !trimmedName.isEmpty else { return }
        onAdd(trimmedName)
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

#Preview("Add Ad-hoc Player, dark") {
    AdHocPlayerSheetView(
        onCancel: { print("Cancelled") },
        onAdd: { print("Add \($0)") }
    )
    .preferredColorScheme(.dark)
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
