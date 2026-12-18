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
        let start = TimerNavigationTitle.titleFadeStart
        let length = TimerNavigationTitle.titleFadeLength
        #expect(TimerNavigationTitle(scrolledDistance: start, timerHeight: 400).titleOpacity == 0)
        #expect(TimerNavigationTitle(scrolledDistance: start + length / 2, timerHeight: 400).titleOpacity == 0.5)
        #expect(TimerNavigationTitle(scrolledDistance: start + length, timerHeight: 400).titleOpacity == 1)
        #expect(TimerNavigationTitle(scrolledDistance: 300, timerHeight: 400).titleOpacity == 1)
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
