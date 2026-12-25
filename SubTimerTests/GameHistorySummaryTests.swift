//
//  GameHistorySummaryTests.swift
//  SubTimerTests
//
//  What a Session History card shows and VoiceOver reads (#103).
//

import Foundation
@testable import SubTimer
import Testing

struct GameHistorySummaryTests {
    private static let utc = TimeZone(identifier: "UTC") ?? .gmt
    private static let usEnglish = Locale(identifier: "en_US")

    /// Friday, October 24, 2025 at 6:30 PM UTC.
    private static let eveningStart = Date(timeIntervalSince1970: 1_761_330_600)

    private func summary(
        duration: TimeInterval = 2_700, substitutions: Int = 12, players: Int = 8
    ) -> GameHistorySummary {
        GameHistorySummary(
            id: UUID(),
            startDate: Self.eveningStart,
            duration: duration,
            substitutionCount: substitutions,
            playerCount: players,
            locale: Self.usEnglish,
            timeZone: Self.utc
        )
    }

    /// The formatter puts a narrow no-break space before "PM"; compare
    /// with plain spaces.
    private func plain(_ text: String) -> String {
        text.replacingOccurrences(of: "\u{202F}", with: " ")
    }

    @Test func showsTheDateTitleAndStartTime() {
        let game = summary()
        #expect(game.dateText == "Oct 24, 2025")
        #expect(plain(game.title) == "Friday, 6:30 PM")
        #expect(plain(game.startTimeText) == "6:30 PM")
    }

    @Test(arguments: [
        (2_700.0, "45:00"),
        (3_900.0, "1:05:00")
    ])
    func showsTheDurationAsAClock(duration: TimeInterval, expected: String) {
        #expect(summary(duration: duration).durationText == expected)
    }

    @Test func readsTheWholeCardAsOneSummary() {
        #expect(
            plain(summary().spokenSummary)
                == "October 24, started 6:30 PM, 45 minutes, 12 substitutions, 8 players"
        )
    }

    @Test func readsSingularCountsInTheSingular() {
        #expect(
            plain(summary(duration: 61, substitutions: 1, players: 1).spokenSummary)
                == "October 24, started 6:30 PM, 1 minute 1 second, 1 substitution, 1 player"
        )
    }
}
