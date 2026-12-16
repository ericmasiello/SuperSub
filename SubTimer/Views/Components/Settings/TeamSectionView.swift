//
//  TeamSectionView.swift
//  SubTimer
//
//  Created by SubTimer on 12/15/26.
//

import SwiftUI

/// Settings' top section: the Current Team's name and sport, plus the
/// "Manage Teams" entry point.
struct TeamSectionView<Destination: View>: View {
    // MARK: - Properties

    let teamName: String
    let sport: String
    @ViewBuilder let manageTeamsDestination: () -> Destination

    // MARK: - Body

    var body: some View {
        Section {
            VStack(alignment: .leading) {
                Text(teamName)
                    .font(.body)
                if !sport.isEmpty {
                    Text(sport)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("settings.currentTeam")

            NavigationLink {
                manageTeamsDestination()
            } label: {
                Label("Manage Teams", systemImage: "person.3")
            }
        } header: {
            Text("Team")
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
