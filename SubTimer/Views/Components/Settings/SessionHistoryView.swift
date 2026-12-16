//
//  SessionHistoryView.swift
//  SubTimer
//
//  Created by SubTimer on 2/13/26.
//

import SwiftUI

/// A clean history row data structure
struct SessionHistoryRowData: Identifiable {
    let id: UUID
    let startDate: Date
    let formattedDuration: String
    let substitutionCount: Int
    let playerNamesCount: Int
}

/// Component for the session history list view
struct SessionHistoryView: View {
    // MARK: - Properties

    let sessions: [SessionHistoryRowData]
    let onDelete: (IndexSet) -> Void

    // MARK: - Body

    var body: some View {
        List {
            if sessions.isEmpty {
                ContentUnavailableView(
                    "No Sessions",
                    systemImage: "clock.badge.questionmark",
                    description: Text("Start a session from the Timer tab to see history here.")
                )
            } else {
                ForEach(sessions) { session in
                    SessionRowView(
                        startDate: session.startDate,
                        formattedDuration: session.formattedDuration,
                        substitutionCount: session.substitutionCount,
                        playerNamesCount: session.playerNamesCount
                    )
                }
                .onDelete(perform: onDelete)
            }
        }
        .navigationTitle("Session History")
        .navigationBarTitleDisplayMode(.inline)
    }
}
