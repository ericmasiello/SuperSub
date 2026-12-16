//
//  PlayerListSectionView.swift
//  SubTimer
//
//  Created by SubTimer on 2/13/26.
//

import SwiftUI

/// Component for the player management section in settings
struct PlayerListSectionView: View {
    // MARK: - Properties

    let players: [Player]
    let statusResolver: (Player) -> String
    /// The player's Preferred Position on the current Team, resolved by the
    /// screen so this component never reads `RosterMembership` itself.
    var preferredPositionResolver: (Player) -> String? = { _ in nil }
    let onEdit: (Player) -> Void
    let onDelete: (IndexSet) -> Void
    let onAdd: () -> Void

    // MARK: - Body

    var body: some View {
        Section {
            ForEach(players) { player in
                SettingsPlayerRowView(
                    playerName: player.name,
                    preferredPosition: preferredPositionResolver(player),
                    statusText: statusResolver(player),
                    onEdit: { onEdit(player) }
                )
            }
            .onDelete(perform: onDelete)

            Button {
                onAdd()
            } label: {
                Label("Add Player", systemImage: "plus.circle.fill")
            }
        } header: {
            Text("Players")
        } footer: {
            Text("\(players.count) player(s) in roster")
        }
    }
}
