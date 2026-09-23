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
    let statusText: String
    let onEdit: () -> Void

    // MARK: - Body

    var body: some View {
        HStack {
            VStack(alignment: .leading) {
                Text(playerName)
                    .font(.body)
                Text(statusText)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Button {
                onEdit()
            } label: {
                Image(systemName: "pencil")
                    .foregroundStyle(.appPurple)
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
