//
//  TimerNavigationTitle.swift
//  SubTimer
//
//  What the Timer screen's navigation bar title spot shows as the screen
//  scrolls (#41): nothing at the top, where the large "Super Sub" title is
//  on screen; "Super Sub" once the large title has scrolled under the bar;
//  the current play time once the full timer has scrolled out of view.
//

import Foundation

nonisolated struct TimerNavigationTitle: Equatable {
    /// The distance over which the small "Super Sub" fades in, ending once
    /// the large title has scrolled fully under the bar.
    static let titleFadeLength: Double = 20
    /// The space the navigation bar leaves around the large title's text,
    /// which SwiftUI doesn't expose, so it's estimated.
    static let largeTitleMargin: Double = 10
    /// The large title's text height before it has been measured: its
    /// height at the default text size.
    static let defaultLargeTitleTextHeight: Double = 40

    /// How far the `List` has scrolled past its top.
    let scrolledDistance: Double
    /// The height of the `List`'s first row: the timer controls and the
    /// Preferred Play Time display. Zero until it has been measured.
    let timerHeight: Double
    /// The height of "Super Sub" set in the large title's font, which grows
    /// with Dynamic Type. Zero until it has been measured.
    var largeTitleTextHeight: Double = 0

    /// How far the `List` scrolls before the large title is fully under the
    /// bar, so the two titles never show together.
    var titleFadeEnd: Double {
        let textHeight = largeTitleTextHeight > 0 ? largeTitleTextHeight : Self.defaultLargeTitleTextHeight
        return textHeight + Self.largeTitleMargin
    }

    /// Whether the full timer has scrolled out of view, so the title spot
    /// shows the play time instead of "Super Sub".
    var showsPlayTime: Bool {
        timerHeight > 0 && scrolledDistance > timerHeight
    }

    /// The small "Super Sub" title's opacity, from 0 to 1.
    var titleOpacity: Double {
        guard !showsPlayTime else { return 0 }
        let progress = (scrolledDistance - titleFadeEnd) / Self.titleFadeLength + 1
        return min(max(progress, 0), 1)
    }
}
