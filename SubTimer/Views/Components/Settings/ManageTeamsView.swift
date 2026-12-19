//
//  ManageTeamsView.swift
//  SubTimer
//
//  Created by SubTimer on 12/15/26.
//

import SwiftUI

private enum TeamEditorSheet: Identifiable {
    case new
    case edit(Team)

    var id: String {
        switch self {
        case .new:
            "new"
        case .edit(let team):
            "edit-\(team.id)"
        }
    }
}

/// Lists every Team with a checkmark on the Current Team. Tapping a Team makes
/// it current; the toolbar creates a Team and each row's pencil edits one.
struct ManageTeamsView: View {
    // MARK: - Properties

    let teams: [Team]
    let currentTeamId: UUID
    let onSelect: (Team) -> Void
    let onCreate: (_ name: String, _ sport: String) -> Void
    let onUpdate: (_ team: Team, _ name: String, _ sport: String) -> Void

    @State private var activeSheet: TeamEditorSheet?

    // MARK: - Body

    var body: some View {
        List {
            ForEach(teams) { team in
                teamRow(team)
            }
        }
        .navigationTitle("Teams")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    activeSheet = .new
                } label: {
                    Label("New Team", systemImage: "plus")
                }
                .accessibilityIdentifier("manageTeams.newTeam")
            }
        }
        .sheet(item: $activeSheet) { sheet in
            editorSheet(sheet)
        }
    }

    private func teamRow(_ team: Team) -> some View {
        HStack {
            Button {
                onSelect(team)
            } label: {
                ManageTeamsRowLabel(team: team, isCurrent: team.id == currentTeamId)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(team.name)
            .accessibilityAddTraits(team.id == currentTeamId ? .isSelected : [])
            .accessibilityIdentifier("manageTeams.row")

            Button {
                activeSheet = .edit(team)
            } label: {
                Image(systemName: "pencil")
                    .foregroundStyle(AthleticColor.primary)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Edit \(team.name)")
        }
    }

    @ViewBuilder
    private func editorSheet(_ sheet: TeamEditorSheet) -> some View {
        switch sheet {
        case .new:
            TeamEditorSheetView(
                title: "New Team",
                onCancel: { activeSheet = nil },
                onSave: { name, sport in
                    onCreate(name, sport)
                    activeSheet = nil
                }
            )
        case .edit(let team):
            TeamEditorSheetView(
                title: "Edit Team",
                name: team.name,
                sport: team.sport,
                onCancel: { activeSheet = nil },
                onSave: { name, sport in
                    onUpdate(team, name, sport)
                    activeSheet = nil
                }
            )
        }
    }
}

/// A Team's name and sport, with a checkmark when it is the Current Team.
private struct ManageTeamsRowLabel: View {
    let team: Team
    let isCurrent: Bool

    var body: some View {
        HStack {
            VStack(alignment: .leading) {
                Text(team.name)
                    .font(.body)
                if !team.sport.isEmpty {
                    Text(team.sport)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer()
            if isCurrent {
                Image(systemName: "checkmark")
                    .foregroundStyle(AthleticColor.primary)
                    .accessibilityHidden(true)
            }
        }
        .contentShape(Rectangle())
    }
}

// MARK: - Preview

#Preview {
    let teams = [
        Team(name: "Dream Team", sport: "Soccer"),
        Team(name: "Hoops", sport: "Basketball")
    ]
    NavigationStack {
        ManageTeamsView(
            teams: teams,
            currentTeamId: teams[0].id,
            onSelect: { print("Select \($0.name)") },
            onCreate: { name, sport in print("Create \(name) / \(sport)") },
            onUpdate: { team, name, sport in print("Update \(team.name) -> \(name) / \(sport)") }
        )
    }
}
