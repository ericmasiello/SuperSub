//
//  SettingsView.swift
//  SubTimer
//
//  Created by SubTimer on 2/13/26.
//

import SwiftData
import SwiftUI

struct SettingsView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.showsDeveloperTools) private var showsDeveloperTools
    @CurrentTeam private var team: Team
    @Query private var games: [Game]

    @State private var showingAddPlayer = false
    @State private var newPlayerName = ""
    @State private var editingPlayer: Player?
    @State private var showingClearSessionAlert = false

    var currentGame: Game? {
        games.first(where: { $0.team?.id == team.id && $0.endDate == nil })
    }

    var teamManager: TeamManager {
        TeamManager(context: modelContext)
    }

    var gameManager: GameManager {
        GameManager(context: modelContext)
    }

    var roster: [Player] {
        teamManager.rosterPlayers(for: team)
    }

    var body: some View {
        NavigationStack {
            Form {
                teamSection
                playerManagementSection
                configurationSection
                sessionManagementSectionWithNav
                if showsDeveloperTools {
                    developerSection
                }
            }
            // Compact spacing absorbs the height the Team section added, so the
            // rest of the Form stays where it was before Teams (#88).
            .listSectionSpacing(.compact)
            .navigationTitle("Settings")
            .sheet(isPresented: $showingAddPlayer) {
                addPlayerSheet
            }
            .sheet(item: $editingPlayer) { player in
                editPlayerSheet(player: player)
            }
            .alert("Clear Current Session", isPresented: $showingClearSessionAlert) {
                Button("Cancel", role: .cancel) {}
                Button("Clear", role: .destructive) {
                    clearCurrentSession()
                }
            } message: {
                Text("This will reset all player times and end the current session. This cannot be undone.")
            }
        }
    }

    // MARK: - Team Section

    private var teamSection: some View {
        TeamSectionView(teamName: team.name, sport: team.sport) {
            ManageTeamsView(
                teams: $team.allTeams,
                currentTeamId: team.id,
                onSelect: { $team.select($0) },
                onCreate: { name, sport in
                    teamManager.createTeam(name: name, sport: sport)
                },
                onUpdate: { editedTeam, name, sport in
                    teamManager.updateTeam(editedTeam, name: name, sport: sport)
                }
            )
        }
    }

    // MARK: - Player Management Section

    private var playerManagementSection: some View {
        PlayerListSectionView(
            players: roster,
            statusResolver: { player in
                if let currentGame {
                    let bucket = gameManager.status(playerId: player.id, in: currentGame)
                    switch bucket {
                    case .active:
                        return "Currently Playing"
                    case .benched:
                        return "On Bench"
                    case .temporarilyOut:
                        return "Temporarily Out"
                    }
                } else {
                    return "On Bench"
                }
            },
            preferredPositionResolver: { player in
                teamManager.membership(player: player, team: team)?.position
            },
            onEdit: { player in editingPlayer = player },
            onDelete: deletePlayers,
            onAdd: { showingAddPlayer = true }
        )
    }

    // MARK: - Configuration Section

    private var configurationSection: some View {
        ConfigurationSectionView(
            activePlayersCount: team.activePlayersCount,
            maxPlayers: roster.count,
            preferredTimeSeconds: team.preferredPlayTimeSeconds,
            onActivePlayersChange: { newValue in
                teamManager.updateDefaults(
                    team: team,
                    preferredPlayTimeSeconds: team.preferredPlayTimeSeconds,
                    activePlayersCount: newValue
                )
            },
            onPreferredTimeChange: { newValue in
                teamManager.updateDefaults(
                    team: team,
                    preferredPlayTimeSeconds: newValue,
                    activePlayersCount: team.activePlayersCount
                )
            }
        )
    }

    // MARK: - Session Management Section

    private var sessionManagementSectionWithNav: some View {
        Section {
            NavigationLink {
                sessionHistoryView
            } label: {
                Label("Session History", systemImage: "clock.arrow.circlepath")
            }

            Button(role: .destructive) {
                showingClearSessionAlert = true
            } label: {
                Label("Clear Current Session", systemImage: "trash")
            }
        } header: {
            Text("Session Management")
        }
    }

    // MARK: - Developer Section

    private var developerSection: some View {
        DeveloperSectionView(
            onAddSamplePlayers: {
                do {
                    try teamManager.addSamplePlayers(to: team)
                } catch {
                    assertionFailure("Failed to add sample players: \(error)")
                }
            },
            onRemoveAllPlayers: {
                do {
                    try teamManager.removeAllPlayers(from: team)
                } catch {
                    assertionFailure("Failed to remove all players: \(error)")
                }
            }
        )
    }

    // MARK: - Session History View

    // Excludes the currently-open Game (no `endDate` yet): unlike the old
    // `Session`-backed history (which had no such filter and would have
    // listed an in-progress session too), a Game now has to exist just to
    // hold rotation state before any timer session starts, so without this
    // filter every fresh install would show a "completed" history entry that
    // was never actually a finished occasion.
    private var sessionHistoryView: some View {
        let historyData = games
            .filter { $0.team?.id == team.id && $0.endDate != nil }
            .sorted(by: { $0.startDate > $1.startDate })
            .map { game in
                let duration = game.duration
                let hours = Int(duration) / 3600
                let minutes = (Int(duration) % 3600) / 60
                let seconds = Int(duration) % 60
                let formattedDuration = hours > 0 ?
                    String(format: "%d:%02d:%02d", hours, minutes, seconds) :
                    String(format: "%d:%02d", minutes, seconds)

                let playerCount = game.activeOrder.count + game.benchOrder.count + game.temporarilyOut.count

                return SessionHistoryRowData(
                    id: game.id,
                    startDate: game.startDate,
                    formattedDuration: formattedDuration,
                    substitutionCount: game.substitutionCount,
                    playerNamesCount: playerCount
                )
            }

        return SessionHistoryView(
            sessions: historyData,
            onDelete: deleteGames
        )
    }

    // MARK: - Add Player Sheet

    private var addPlayerSheet: some View {
        AddPlayerSheetView(
            playerName: $newPlayerName,
            existingPlayers: (try? teamManager.playersOnOtherRosters(excluding: team)) ?? [],
            onAddExisting: addExistingPlayer,
            onCancel: {
                showingAddPlayer = false
                newPlayerName = ""
            },
            onAdd: addPlayer
        )
    }

    // MARK: - Edit Player Sheet

    private func editPlayerSheet(player: Player) -> some View {
        let currentDur = currentGame.map { gameManager.currentPlayDuration(playerId: player.id, in: $0) } ?? 0
        let totalDur = currentGame.map { gameManager.totalPlayTime(playerId: player.id, in: $0) } ?? 0
        let membership = teamManager.membership(player: player, team: team)

        return EditPlayerSheetView(
            playerName: player.name,
            preferredPosition: membership?.position,
            currentPlayDuration: currentDur,
            totalPlayTime: totalDur,
            createdDate: player.createdDate,
            onSave: { name, position in
                player.name = name
                if let membership {
                    teamManager.updatePreferredPosition(membership, position: position)
                }
                editingPlayer = nil
            },
            onCancel: {
                editingPlayer = nil
            }
        )
    }
}

extension SettingsView {
    func addPlayer() {
        let trimmedName = newPlayerName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else { return }

        let newPlayer = Player(name: trimmedName)
        modelContext.insert(newPlayer)

        do {
            try teamManager.addToRoster(player: newPlayer, team: team)
        } catch {
            assertionFailure("Failed to add player to roster: \(error)")
        }

        showingAddPlayer = false
        newPlayerName = ""
    }

    func addExistingPlayer(_ player: Player) {
        do {
            try teamManager.addToRoster(player: player, team: team)
        } catch {
            assertionFailure("Failed to add existing player to roster: \(error)")
        }

        showingAddPlayer = false
        newPlayerName = ""
    }

    func deletePlayers(at offsets: IndexSet) {
        let currentRoster = roster
        for index in offsets {
            let player = currentRoster[index]
            do {
                try teamManager.removeFromRoster(player: player, team: team)
            } catch {
                assertionFailure("Failed to remove player from roster: \(error)")
            }
        }
    }

    func clearCurrentSession() {
        if let currentGame {
            currentGame.endDate = Date()
        }
    }

    func deleteGames(at offsets: IndexSet) {
        let sortedGames = games
            .filter { $0.team?.id == team.id && $0.endDate != nil }
            .sorted(by: { $0.startDate > $1.startDate })

        for index in offsets {
            modelContext.delete(sortedGames[index])
        }
    }
}
