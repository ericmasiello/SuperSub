//
//  TeamSectionView.swift
//  SubTimer
//
//  Created by SubTimer on 12/15/26.
//

import SwiftUI

/// Settings' top section: the Current Team's name and sport, as the row that
/// opens Manage Teams.
struct TeamSectionView<Destination: View>: View {
    // MARK: - Properties

    let teamName: String
    let sport: String
    @ViewBuilder let manageTeamsDestination: () -> Destination

    // MARK: - Body

    var body: some View {
        Section {
            // A single line with no header: the Settings Form is lazy, and a
            // taller Team section pushes Session History out of the loaded rows
            // (existing SettingsViewUITests rely on it being there at launch).
            NavigationLink {
                manageTeamsDestination()
            } label: {
                LabeledContent {
                    Text("Manage Teams")
                } label: {
                    Text(sport.isEmpty ? teamName : "\(teamName) · \(sport)")
                        .lineLimit(1)
                }
            }
            .accessibilityLabel("Manage Teams")
            .accessibilityValue(sport.isEmpty ? teamName : "\(teamName), \(sport)")
            .accessibilityIdentifier("settings.currentTeam")
        }
    }
}

// MARK: - Preview

#Preview {
    NavigationStack {
        Form {
            TeamSectionView(teamName: "Dream Team", sport: "Soccer") {
                Text("Manage Teams")
            }
        }
    }
}
