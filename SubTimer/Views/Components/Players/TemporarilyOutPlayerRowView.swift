//
//  TemporarilyOutPlayerRowView.swift
//  SubTimer
//
//  Created by SubTimer on 2/13/26.
//

import SwiftUI

/// One Temporarily Out player's row: the Bench row's style with a "Return"
/// button that puts the player back on the Bench.
struct TemporarilyOutPlayerRowView: View {
    // MARK: - Properties

    let player: Player
    let totalPlayTime: TimeInterval
    let onReturnToBench: () -> Void
    var isAdHoc = false

    // MARK: - Body

    var body: some View {
        AthleticPlayerRow(
            name: player.name,
            isActive: false,
            isAdHoc: isAdHoc,
            readout: TimerReadout(
                value: TimeFormatter.format(totalPlayTime), caption: "Total",
                spokenValue: SpokenDuration.text(totalPlayTime))
        ) {
            Button("Return", systemImage: "arrow.uturn.left", action: onReturnToBench)
                .labelStyle(.titleOnly)
                .buttonStyle(.athleticGhost)
                // Every row's button would otherwise read the same, so with
                // 2+ players out VoiceOver (and anything driven by the
                // accessibility label) couldn't tell whose button it is.
                .accessibilityLabel("Return \(player.name) to Bench")
        }
        .accessibilityIdentifier("player.row.tempout")
    }
}

// MARK: - Preview

#Preview("Temporarily Out Player") {
    List {
        TemporarilyOutPlayerRowView(
            player: Player(name: "John Doe"), totalPlayTime: 300, onReturnToBench: {})
        .athleticCardRow(.first)
        TemporarilyOutPlayerRowView(
            player: Player(name: "Sam Guest"), totalPlayTime: 0, onReturnToBench: {}, isAdHoc: true)
        .athleticCardRow(.last)
    }
    .timerListStyle()
}
