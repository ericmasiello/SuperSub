//
//  ManualSubstitutionSheetView.swift
//  SubTimer
//
//  Created by SubTimer on 2/13/26.
//

import SwiftUI

/// The Manual Substitution sheet, where the coach picks the Bench player who
/// goes in for `playerToSubOut` (#101's Athletic Utility restyle). Tapping a
/// row subs that player in; a Preferred Position chip subs them in at that
/// position, also in one tap.
struct ManualSubstitutionSheetView: View {
    // MARK: - Properties

    let playerToSubOut: Player
    let benchPlayers: [Player]
    let totalPlayTime: (Player) -> TimeInterval
    /// Called with the chosen bench player and the optional position for their
    /// new Stint; blank means none.
    let onSubstitute: (_ player: Player, _ position: String?) -> Void
    let onCancel: () -> Void
    /// Each bench player's Preferred Position on the current Team, shown as
    /// the row's secondary text and offered as a chip. Tapping the chip subs
    /// them in at that position; tapping the row itself never applies it.
    var preferredPosition: (Player) -> String? = { _ in nil }
    /// Whether a bench player is an Ad-hoc Player, marked "Guest".
    var isAdHoc: (Player) -> Bool = { _ in false }

    @State private var incomingPosition = ""

    // MARK: - Body

    var body: some View {
        NavigationStack {
            ScrollView { content }
                .scrollDismissesKeyboard(.interactively)
            .safeAreaInset(edge: .bottom) {
                if !benchPlayers.isEmpty {
                    AthleticInfoNote(text: ManualSubstitutionCopy.footerNote(outgoing: playerToSubOut.name))
                        .padding(16)
                        .background(AthleticColor.surface)
                }
            }
            .athleticSheetChrome(title: "Select Player to Sub In")
            .toolbar {
                // Trailing, as the spec's reference shows: the headline holds
                // the leading edge.
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Cancel", action: onCancel)
                        .font(.bodyLargeEmphasized)
                        .foregroundStyle(AthleticColor.secondary)
                }
                .sharedBackgroundVisibility(.hidden)
            }
        }
    }

    // MARK: - Subviews

    private var content: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text(ManualSubstitutionCopy.subtitle(outgoing: playerToSubOut.name))
                .font(.bodySmall)
                .foregroundStyle(AthleticColor.onSurfaceVariant)
            if benchPlayers.isEmpty {
                emptyBench
            } else {
                IncomingPositionField(
                    text: $incomingPosition,
                    accessibilityIdentifier: "manualSubstitution.position"
                )
                benchList
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
    }

    private var benchList: some View {
        VStack(spacing: 0) {
            ForEach(Array(benchPlayers.enumerated()), id: \.element.id) { index, benchPlayer in
                benchPlayerRow(benchPlayer)
                if index < benchPlayers.count - 1 {
                    Rectangle()
                        .fill(AthleticColor.outlineVariant)
                        .frame(height: 0.5)
                        .padding(.leading, 60)
                }
            }
        }
    }

    private func benchPlayerRow(_ benchPlayer: Player) -> some View {
        let suggestion = preferredPosition(benchPlayer).flatMap { $0.isEmpty ? nil : $0 }
        let adHoc = isAdHoc(benchPlayer)
        let total = totalPlayTime(benchPlayer)
        return VStack(alignment: .leading, spacing: 0) {
            Button {
                onSubstitute(benchPlayer, incomingPosition)
            } label: {
                ManualSubstitutionRowLabel(
                    name: benchPlayer.name, preferredPosition: suggestion, isAdHoc: adHoc, totalPlayTime: total)
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(
                ManualSubstitutionCopy.rowAccessibilityLabel(
                    name: benchPlayer.name, preferredPosition: suggestion, isAdHoc: adHoc, totalPlayTime: total))
            .accessibilityAddTraits(.isButton)
            if let suggestion {
                // Its own button, beside the row's, so the default tap never
                // applies the Preferred Position.
                PreferredPositionChip(title: ManualSubstitutionCopy.suggestionTitle(position: suggestion)) {
                    onSubstitute(benchPlayer, suggestion)
                }
                .accessibilityLabel(
                    ManualSubstitutionCopy.suggestionAccessibilityLabel(name: benchPlayer.name, position: suggestion))
                .padding(.leading, 60)
                .padding(.top, -8)
            }
        }
    }

    private var emptyBench: some View {
        VStack(spacing: 12) {
            Image(systemName: "figure.seated.side")
                .font(.headlineLarge)
                .foregroundStyle(AthleticColor.onSurfaceVariant)
                .accessibilityHidden(true)
            Text(ManualSubstitutionCopy.emptyBenchTitle)
                .font(.headlineMedium)
                .foregroundStyle(AthleticColor.onSurface)
            Text(ManualSubstitutionCopy.emptyBenchHint)
                .font(.bodySmall)
                .foregroundStyle(AthleticColor.onSurfaceVariant)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 48)
        .accessibilityElement(children: .combine)
    }
}

/// A Bench row's look in the sheet: muted avatar, name, Preferred Position
/// and Guest marker, and total play time over a TOTAL PLAYED caption.
private struct ManualSubstitutionRowLabel: View {
    let name: String
    let preferredPosition: String?
    let isAdHoc: Bool
    let totalPlayTime: TimeInterval

    var body: some View {
        HStack(spacing: 12) {
            PlayerAvatar(name: name, isActive: false)
            VStack(alignment: .leading, spacing: 4) {
                Text(name)
                    .font(.bodyLarge)
                    .foregroundStyle(AthleticColor.onSurface)
                if preferredPosition != nil || isAdHoc {
                    HStack(spacing: 8) {
                        if let preferredPosition {
                            Text(preferredPosition)
                                .font(.bodySmall)
                                .foregroundStyle(AthleticColor.onSurfaceVariant)
                                .lineLimit(1)
                        }
                        if isAdHoc {
                            AdHocPlayerBadge()
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            TimerReadout(
                value: TimeFormatter.format(totalPlayTime), caption: ManualSubstitutionCopy.totalPlayedCaption)
                .fixedSize()
        }
        .padding(.vertical, 12)
        .frame(minHeight: 44)
        .contentShape(Rectangle())
    }
}

// MARK: - Preview

private let previewBench = [
    Player(name: "Thomas Andersson"),
    Player(name: "Lukas Lindberg"),
    Player(name: "Sam Hedges")
]
private let previewTotals: [String: TimeInterval] = ["Thomas Andersson": 0, "Lukas Lindberg": 495, "Sam Hedges": 944]
private let previewPositions = ["Thomas Andersson": "Defender", "Lukas Lindberg": "Midfielder"]

private func previewSheet(bench: [Player]) -> ManualSubstitutionSheetView {
    ManualSubstitutionSheetView(
        playerToSubOut: Player(name: "Alice Johnson"),
        benchPlayers: bench,
        totalPlayTime: { previewTotals[$0.name] ?? 0 },
        onSubstitute: { player, position in print("Substituting in: \(player.name) at \(position ?? "nil")") },
        onCancel: { print("Cancelled") },
        preferredPosition: { previewPositions[$0.name] },
        isAdHoc: { $0.name == "Sam Hedges" }
    )
}

#Preview("Bench, with and without Preferred Position") {
    previewSheet(bench: previewBench)
}

#Preview("Bench, dark") {
    previewSheet(bench: previewBench)
        .preferredColorScheme(.dark)
}

#Preview("No Preferred Positions") {
    ManualSubstitutionSheetView(
        playerToSubOut: Player(name: "Alice Johnson"),
        benchPlayers: [Player(name: "Bob"), Player(name: "Charlie")],
        totalPlayTime: { _ in 120 },
        onSubstitute: { player, _ in print("Substituting in: \(player.name)") },
        onCancel: { print("Cancelled") }
    )
}

#Preview("Empty Bench") {
    previewSheet(bench: [])
}

#Preview("Empty Bench, dark") {
    previewSheet(bench: [])
        .preferredColorScheme(.dark)
}
