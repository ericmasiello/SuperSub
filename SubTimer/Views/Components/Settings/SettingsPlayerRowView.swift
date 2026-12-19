//
//  SettingsPlayerRowView.swift
//  SubTimer
//
//  Created by SubTimer on 2/13/26.
//

import SwiftUI

/// Component for displaying a single player row in settings
struct SettingsPlayerRowView: View {
    // MARK: - Properties

    let playerName: String
    /// The player's Preferred Position on the current Team, shown next to
    /// the name when set.
    var preferredPosition: String?
    let statusText: String
    let onEdit: () -> Void

    // MARK: - Body

    var body: some View {
        HStack {
            VStack(alignment: .leading) {
                HStack(alignment: .firstTextBaseline) {
                    Text(playerName)
                        .font(.body)
                    if let preferredPosition {
                        Text(preferredPosition)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
                Text(statusText)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Button {
                onEdit()
            } label: {
                Image(systemName: "pencil")
                    .foregroundStyle(AthleticColor.primary)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Edit \(playerName)")
        }
        .accessibilityIdentifier("settings.player.row")
    }
}

// MARK: - Preview

#Preview("Active Player") {
    List {
        SettingsPlayerRowView(
            playerName: "Alice",
            statusText: "Currently Playing",
            onEdit: { print("Edit tapped") }
        )
    }
}

#Preview("With Preferred Position") {
    List {
        SettingsPlayerRowView(
            playerName: "Alice",
            preferredPosition: "Goalie",
            statusText: "On Bench",
            onEdit: { print("Edit tapped") }
        )
    }
}
