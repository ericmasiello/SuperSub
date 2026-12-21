//
//  ActivePlayerRowView.swift
//  SubTimer
//
//  Created by SubTimer on 2/13/26.
//

import SwiftUI

/// One Active player's row: filled avatar, name, the "Next Out" chip on the
/// Next Out player, the current Stint's position, and the Stint clock. Its
/// actions come from the section's swipe actions (ADR-0017); tapping the
/// row does nothing.
struct ActivePlayerRowView: View {
    // MARK: - Properties

    let player: Player
    let currentPlayDuration: TimeInterval
    let isNextToSubOut: Bool
    /// The Game's Preferred Play Time, which puts the clock into Overtime.
    var preferredPlayTimeSeconds = 0
    /// The position this player is covering on their current Stint, if any.
    var position: String?
    var isAdHoc = false

    private var clockStyle: ActiveClockStyle {
        ActiveClockStyle(
            stint: currentPlayDuration, preferredPlayTimeSeconds: preferredPlayTimeSeconds,
            isNextOut: isNextToSubOut)
    }

    private var clockColor: Color {
        switch clockStyle.tone {
        case .overtime: AthleticColor.error
        case .nextOut: AthleticColor.primary
        case .standard: AthleticColor.onSurface
        }
    }

    // MARK: - Body

    var body: some View {
        AthleticPlayerRow(
            name: player.name,
            isActive: true,
            chip: isNextToSubOut ? StatusChip("Next Out", systemImage: "chevron.right.2", tone: .warning) : nil,
            position: position,
            isAdHoc: isAdHoc,
            readout: TimerReadout(
                value: TimeFormatter.format(currentPlayDuration), caption: clockStyle.caption, color: clockColor,
                spokenValue: SpokenDuration.text(currentPlayDuration))
        )
        .accessibilityIdentifier("player.row.active")
    }
}

// MARK: - Preview

private struct ActivePlayerRowGallery: View {
    var body: some View {
        List {
            ActivePlayerRowView(
                player: Player(name: "Alice Johnson"), currentPlayDuration: 135, isNextToSubOut: true,
                preferredPlayTimeSeconds: 180, position: "Midfielder")
            .athleticCardRow(.first)
            ActivePlayerRowView(
                player: Player(name: "Bob Smith"), currentPlayDuration: 90, isNextToSubOut: false,
                preferredPlayTimeSeconds: 180, position: "Defender")
            .athleticCardRow(.middle)
            ActivePlayerRowView(
                player: Player(name: "Sam Guest"), currentPlayDuration: 215, isNextToSubOut: false,
                preferredPlayTimeSeconds: 180, isAdHoc: true)
            .athleticCardRow(.last)
        }
        .timerListStyle()
    }
}

#Preview("Next Out, Position, Overtime") {
    ActivePlayerRowGallery()
}

#Preview("Dark") {
    ActivePlayerRowGallery()
        .preferredColorScheme(.dark)
}
