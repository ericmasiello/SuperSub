//
//  TimerNavigationTitleTests.swift
//  SubTimerTests
//
//  The Timer screen's navigation bar title spot (#41): nothing at the top,
//  then "Super Sub", then the play time once the full timer scrolls away.
//

@testable import SubTimer
import Testing

struct TimerNavigationTitleTests {
    @Test func atTheTopShowsNothing() {
        let title = TimerNavigationTitle(scrolledDistance: 0, timerHeight: 400)
        #expect(title.titleOpacity == 0)
        #expect(!title.showsPlayTime)
    }

    @Test func pullingDownPastTheTopShowsNothing() {
        let title = TimerNavigationTitle(scrolledDistance: -80, timerHeight: 400)
        #expect(title.titleOpacity == 0)
        #expect(!title.showsPlayTime)
    }

    @Test func titleFadesInAsTheLargeTitleScrollsUnderTheBar() {
        func opacity(at distance: Double) -> Double {
            TimerNavigationTitle(scrolledDistance: distance, timerHeight: 400, largeTitleTextHeight: 40).titleOpacity
        }
        // A 40pt title plus its 10pt margin is under the bar after 50pt.
        #expect(opacity(at: 30) == 0)
        #expect(opacity(at: 40) == 0.5)
        #expect(opacity(at: 50) == 1)
        #expect(opacity(at: 300) == 1)
    }

    @Test func aTallerLargeTitleDelaysTheFade() {
        // At a large Dynamic Type size the large title takes longer to scroll away.
        let title = TimerNavigationTitle(scrolledDistance: 50, timerHeight: 400, largeTitleTextHeight: 80)
        #expect(title.titleFadeEnd == 80 + TimerNavigationTitle.largeTitleMargin)
        #expect(title.titleOpacity == 0)
    }

    @Test func unmeasuredLargeTitleUsesTheDefaultTextSize() {
        let title = TimerNavigationTitle(scrolledDistance: 0, timerHeight: 400)
        #expect(
            title.titleFadeEnd
                == TimerNavigationTitle.defaultLargeTitleTextHeight + TimerNavigationTitle.largeTitleMargin
        )
    }

    @Test func playTimeReplacesTheTitleOnceTheTimerScrollsAway() {
        let title = TimerNavigationTitle(scrolledDistance: 401, timerHeight: 400)
        #expect(title.showsPlayTime)
        #expect(title.titleOpacity == 0)
    }

    @Test func timerStillPartlyVisibleKeepsTheTitle() {
        let title = TimerNavigationTitle(scrolledDistance: 400, timerHeight: 400)
        #expect(!title.showsPlayTime)
        #expect(title.titleOpacity == 1)
    }

    @Test func unmeasuredTimerNeverShowsPlayTime() {
        let title = TimerNavigationTitle(scrolledDistance: 1_000, timerHeight: 0)
        #expect(!title.showsPlayTime)
        #expect(title.titleOpacity == 1)
    }
}
