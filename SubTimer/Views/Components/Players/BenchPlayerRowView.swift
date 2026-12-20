//
//  BenchPlayerRowView.swift
//  SubTimer
//
//  Created by SubTimer on 2/13/26.
//

import SwiftUI

/// One Bench player's row: muted avatar, name, the "Next Up" chip on the
/// Next Up player, total play time, and the "+" Activate button when
/// there's room. Its other action comes from the section's swipe actions
/// (ADR-0017).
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
        AthleticPlayerRow(
            name: player.name,
            isActive: false,
            chip: isNextUp ? StatusChip("Next Up", systemImage: "arrow.right.to.line", tone: .positive) : nil,
            isAdHoc: isAdHoc,
            readout: TimerReadout(
                value: TimeFormatter.format(totalPlayTime), caption: "Total",
                spokenValue: SpokenDuration.text(totalPlayTime))
        ) {
            if canActivate {
                activateButton
            }
        }
        .accessibilityIdentifier("player.row.bench")
    }

    private var activateButton: some View {
        Button(action: onActivate) {
            Image(systemName: "plus.circle.fill")
                .font(.headlineMedium)
                .foregroundStyle(AthleticColor.primary)
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(Rectangle())
        }
        // Borderless, so only the button (not the whole List row) takes the
        // tap: tapping the row itself does nothing (ADR-0017).
        .buttonStyle(.borderless)
        .accessibilityLabel("Activate")
    }
}

// MARK: - Preview

private struct BenchPlayerRowGallery: View {
    var body: some View {
        List {
            BenchPlayerRowView(
                player: Player(name: "Charlie Brown"), totalPlayTime: 510, isNextUp: true, canActivate: false,
                onActivate: {})
            .athleticCardRow(.first)
            BenchPlayerRowView(
                player: Player(name: "Diana Prince"), totalPlayTime: 0, isNextUp: false, canActivate: true,
                onActivate: {}, isAdHoc: true)
            .athleticCardRow(.last)
        }
        .timerListStyle()
    }
}

#Preview("Next Up, Can Activate") {
    BenchPlayerRowGallery()
}

#Preview("Dark") {
    BenchPlayerRowGallery()
        .preferredColorScheme(.dark)
}
