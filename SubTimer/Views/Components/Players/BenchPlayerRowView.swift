//
//  BenchPlayerRowView.swift
//  SubTimer
//
//  Created by SubTimer on 2/13/26.
//

import SwiftUI

/// One Bench player's row, with the "+" Activate button when there's room.
/// Its other action comes from the section's swipe actions (ADR-0017).
struct BenchPlayerRowView: View {
    // MARK: - Properties

    let player: Player
    let totalPlayTime: TimeInterval
    let isNextUp: Bool
    let canActivate: Bool
    let onActivate: () -> Void
    var isAdHoc = false

    // MARK: - Body

    var body: some View {
        rowContent
            .accessibilityIdentifier("player.row.bench")
    }

    // MARK: - Row Content

    private var rowContent: some View {
        HStack {
            playerInfo
            Spacer()
            if canActivate {
                activateButton
            }
        }
        .padding()
        .cornerRadius(8)
    }

    private var playerInfo: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(player.name)
                    .font(.headline)
                if isAdHoc {
                    AdHocPlayerBadge()
                }
                if isNextUp && !canActivate {
                    Image(systemName: "arrow.up.circle.fill")
                        .foregroundStyle(.green)
                        .font(.caption)
                        .accessibilityLabel("Next Up")
                }
            }
            Text("Total: \(TimeFormatter.format(totalPlayTime))")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .monospacedDigit()
        }
    }

    private var activateButton: some View {
        Button(action: onActivate) {
            Image(systemName: "plus.circle.fill")
                .font(.title2)
                .foregroundStyle(.green)
        }
        // Borderless, so only the button (not the whole List row) takes the
        // tap: tapping the row itself does nothing (ADR-0017).
        .buttonStyle(.borderless)
        .accessibilityLabel("Activate")
    }
}

// MARK: - Preview

#Preview("Normal Bench Player") {
    BenchPlayerRowView(
        player: Player(name: "John Doe"),
        totalPlayTime: 180,
        isNextUp: false,
        canActivate: false,
        onActivate: { print("Activate tapped") }
    )
    .padding()
}

#Preview("Next Up Player") {
    BenchPlayerRowView(
        player: Player(name: "Jane Smith"),
        totalPlayTime: 240,
        isNextUp: true,
        canActivate: false,
        onActivate: { print("Activate tapped") }
    )
    .padding()
}

#Preview("Can Activate") {
    BenchPlayerRowView(
        player: Player(name: "Mike Johnson"),
        totalPlayTime: 120,
        isNextUp: false,
        canActivate: true,
        onActivate: { print("Activate tapped") }
    )
    .padding()
}

#Preview("Next Up & Can Activate") {
    BenchPlayerRowView(
        player: Player(name: "Sarah Williams"),
        totalPlayTime: 60,
        isNextUp: true,
        canActivate: true,
        onActivate: { print("Activate tapped") }
    )
    .padding()
}

#Preview("Zero Play Time") {
    BenchPlayerRowView(
        player: Player(name: "New Player"),
        totalPlayTime: 0,
        isNextUp: false,
        canActivate: true,
        onActivate: { print("Activate tapped") }
    )
    .padding()
}
