//
//  GameHistorySummary.swift
//  SubTimer
//
//  What a Session History card shows and says for one finished Game (#103):
//  its date, start time, duration, Substitution count and player count.
//

import Foundation

nonisolated struct GameHistorySummary: Identifiable, Equatable {
    let id: UUID
    let startDate: Date
    let duration: TimeInterval
    let substitutionCount: Int
    let playerCount: Int
    /// Formats the dates. Tests pin it; the app uses the device's.
    var locale: Locale = .autoupdatingCurrent
    var timeZone: TimeZone = .autoupdatingCurrent

    /// The card's caps label: "Oct 24, 2025" (shown uppercased).
    var dateText: String {
        startDate.formatted(style.month(.abbreviated).day().year())
    }

    /// The card's title, in place of a Game name: "Friday, 6:30 PM".
    var title: String {
        "\(startDate.formatted(style.weekday(.wide))), \(startTimeText)"
    }

    /// The Start time stat: "6:30 PM".
    var startTimeText: String {
        startDate.formatted(style.hour().minute())
    }

    /// The Duration stat: "45:00", or "1:05:00" past an hour.
    var durationText: String {
        TimeFormatter.format(duration)
    }

    /// The whole card as VoiceOver reads it: "October 24, started 6:30 PM,
    /// 45 minutes, 12 substitutions, 8 players".
    var spokenSummary: String {
        [
            startDate.formatted(style.month(.wide).day()),
            "started \(startTimeText)",
            SpokenDuration.text(duration),
            Self.counted(substitutionCount, "substitution"),
            Self.counted(playerCount, "player")
        ].joined(separator: ", ")
    }

    private var style: Date.FormatStyle {
        Date.FormatStyle(locale: locale, timeZone: timeZone)
    }

    private static func counted(_ count: Int, _ noun: String) -> String {
        "\(count) \(noun)\(count == 1 ? "" : "s")"
    }
}
