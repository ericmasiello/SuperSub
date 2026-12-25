//
//  SessionHistoryView.swift
//  SubTimer
//
//  Created by SubTimer on 2/13/26.
//

import SwiftUI

/// Session History: the current Team's finished Games, one Athletic card
/// each, newest first. A card is a plain `List` row, so swipe to delete
/// keeps working.
struct SessionHistoryView: View {
    // MARK: - Properties

    let games: [GameHistorySummary]
    let onDelete: (IndexSet) -> Void

    // MARK: - Body

    var body: some View {
        List {
            if games.isEmpty {
                emptyState
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
            } else {
                ForEach(games) { game in
                    SessionRowView(game: game)
                        .athleticCardRow(.only)
                }
                .onDelete(perform: onDelete)
            }
        }
        .listStyle(.plain)
        .listRowSpacing(12)
        .contentMargins(.top, 8, for: .scrollContent)
        .scrollContentBackground(.hidden)
        .background(AthleticColor.surface)
        .navigationTitle("Session History")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(AthleticColor.surface, for: .navigationBar)
    }

    private var emptyState: some View {
        ContentUnavailableView {
            Label {
                Text("No Sessions")
                    .font(.headlineMedium)
                    .foregroundStyle(AthleticColor.onSurface)
            } icon: {
                Image(systemName: "clock.badge.questionmark")
                    .foregroundStyle(AthleticColor.primary)
            }
        } description: {
            Text("Start a session from the Timer tab to see history here.")
                .font(.bodySmall)
                .foregroundStyle(AthleticColor.onSurfaceVariant)
        }
    }
}

// MARK: - Preview

private enum SessionHistoryPreviewData {
    static func game(daysAgo: Int, minutes: Int, subs: Int, players: Int) -> GameHistorySummary {
        GameHistorySummary(
            id: UUID(),
            startDate: Date().addingTimeInterval(-Double(daysAgo) * 86_400),
            duration: TimeInterval(minutes * 60),
            substitutionCount: subs,
            playerCount: players
        )
    }

    static let one = [game(daysAgo: 0, minutes: 45, subs: 12, players: 8)]
    static let many = one + [
        game(daysAgo: 3, minutes: 90, subs: 24, players: 11),
        game(daysAgo: 7, minutes: 62, subs: 17, players: 9),
        game(daysAgo: 10, minutes: 30, subs: 1, players: 1)
    ]
}

#Preview("No sessions") {
    NavigationStack {
        SessionHistoryView(games: [], onDelete: { _ in })
    }
}

#Preview("One session") {
    NavigationStack {
        SessionHistoryView(games: SessionHistoryPreviewData.one, onDelete: { _ in })
    }
}

#Preview("Many sessions") {
    NavigationStack {
        SessionHistoryView(games: SessionHistoryPreviewData.many, onDelete: { _ in })
    }
}

#Preview("Many sessions, dark") {
    NavigationStack {
        SessionHistoryView(games: SessionHistoryPreviewData.many, onDelete: { _ in })
    }
    .preferredColorScheme(.dark)
}

#Preview("No sessions, dark") {
    NavigationStack {
        SessionHistoryView(games: [], onDelete: { _ in })
    }
    .preferredColorScheme(.dark)
}
