//
//  SessionRowView.swift
//  SubTimer
//
//  Created by SubTimer on 2/13/26.
//

import SwiftUI

/// One finished Game's Session History card: its date, a title, and a 2×2
/// grid of start time, duration, Substitutions and players. VoiceOver reads
/// the card as one summary.
struct SessionRowView: View {
    // MARK: - Properties

    let game: GameHistorySummary

    private let columns = [
        GridItem(.flexible(), spacing: 16, alignment: .leading),
        GridItem(.flexible(), spacing: 16, alignment: .leading)
    ]

    // MARK: - Body

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(game.dateText)
                .labelCapsStyle()
                .foregroundStyle(AthleticColor.primary)
            Text(game.title)
                .font(.headlineMedium)
                .foregroundStyle(AthleticColor.onSurface)
            LazyVGrid(columns: columns, alignment: .leading, spacing: 16) {
                SessionStat(
                    label: "Start time", value: game.startTimeText,
                    systemImage: "clock", tint: AthleticColor.primary)
                SessionStat(
                    label: "Duration", value: game.durationText,
                    systemImage: "stopwatch", tint: AthleticColor.primary)
                SessionStat(
                    label: "Total subs", value: "\(game.substitutionCount)",
                    systemImage: "arrow.left.arrow.right", tint: AthleticColor.secondary)
                SessionStat(
                    label: "Players", value: "\(game.playerCount)",
                    systemImage: "person.3", tint: AthleticColor.secondary)
            }
            .padding(.top, 14)
        }
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(game.spokenSummary)
        .accessibilityIdentifier("session.card")
    }
}

/// One cell of a Session card's stat grid: a tinted circular icon, a caps
/// label and a mono value.
private struct SessionStat: View {
    let label: String
    let value: String
    let systemImage: String
    let tint: Color

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: systemImage)
                .font(.bodyLargeEmphasized)
                .foregroundStyle(tint)
                .frame(width: 40, height: 40)
                .background(tint.opacity(0.14), in: Circle())
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(label)
                    .labelCapsStyle()
                    .foregroundStyle(AthleticColor.onSurfaceVariant)
                    .lineLimit(1)
                Text(value)
                    .font(.timerMedium)
                    .foregroundStyle(AthleticColor.onSurface)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
            }
        }
    }
}

// MARK: - Preview

private struct SessionRowGallery: View {
    var body: some View {
        List {
            SessionRowView(game: GameHistorySummary(
                id: UUID(), startDate: Date(), duration: 2_700, substitutionCount: 12, playerCount: 8))
                .athleticCardRow(.only)
            SessionRowView(game: GameHistorySummary(
                id: UUID(), startDate: Date(), duration: 3_900, substitutionCount: 1, playerCount: 14))
                .athleticCardRow(.only)
        }
        .listStyle(.plain)
        .listRowSpacing(12)
        .scrollContentBackground(.hidden)
        .background(AthleticColor.surface)
    }
}

#Preview("Light") {
    SessionRowGallery()
        .preferredColorScheme(.light)
}

#Preview("Dark") {
    SessionRowGallery()
        .preferredColorScheme(.dark)
}
