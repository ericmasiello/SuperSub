//
//  ActivePlayerRowView.swift
//  SubTimer
//
//  Created by SubTimer on 2/13/26.
//

import SwiftUI

/// One Active player's row. Its actions come from the section's swipe
/// actions (ADR-0017); tapping the row does nothing.
struct ActivePlayerRowView: View {
    // MARK: - Properties

    let player: Player
    let currentPlayDuration: TimeInterval
    let isNextToSubOut: Bool
    /// The position this player is covering on their current Stint, if any.
    var position: String?
    var isAdHoc = false

    // MARK: - Body

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(player.name)
                        .font(.headline)
                    if isAdHoc {
                        AdHocPlayerBadge()
                    }
                    if isNextToSubOut {
                        Image(systemName: "arrow.down.circle.fill")
                            .foregroundStyle(AthleticColor.tertiaryContainer)
                            .font(.caption)
                            .accessibilityLabel("Next to Sub Out")
                    }
                    // Inline beside the name; the row sizes to its content (#41).
                    if let position {
                        positionLabel(position)
                    }
                }
                Text(TimeFormatter.format(currentPlayDuration))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }

            Spacer()
        }
        .padding()
        .accessibilityIdentifier("player.row.active")
    }

    private func positionLabel(_ position: String) -> some View {
        Text(position)
            .font(.caption)
            .foregroundStyle(.secondary)
            .lineLimit(1)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(Capsule().fill(Color(uiColor: .tertiarySystemFill)))
            .accessibilityLabel("Position: \(position)")
    }
}

// MARK: - Preview

#Preview("Normal Active Player") {
    ActivePlayerRowView(
        player: Player(name: "John Doe"),
        currentPlayDuration: 120,
        isNextToSubOut: false
    )
    .padding()
}

#Preview("With Position") {
    ActivePlayerRowView(
        player: Player(name: "John Doe"),
        currentPlayDuration: 120,
        isNextToSubOut: false,
        position: "Goalie"
    )
    .padding()
}

#Preview("Next to Sub Out") {
    ActivePlayerRowView(
        player: Player(name: "Jane Smith"),
        currentPlayDuration: 180,
        isNextToSubOut: true
    )
    .padding()
}

#Preview("Long Play Time") {
    ActivePlayerRowView(
        player: Player(name: "Mike Johnson"),
        currentPlayDuration: 450,
        isNextToSubOut: true
    )
    .padding()
}

#Preview("Zero Time") {
    ActivePlayerRowView(
        player: Player(name: "Sarah Williams"),
        currentPlayDuration: 0,
        isNextToSubOut: false
    )
    .padding()
}
