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
    /// How far the large title scrolls before the small "Super Sub" starts
    /// to fade in, and the distance over which it fades. Roughly the large
    /// title's height, so the two titles never show together.
    static let titleFadeStart: Double = 30
    static let titleFadeLength: Double = 20

    /// How far the `List` has scrolled past its top.
    let scrolledDistance: Double
    /// The height of the `List`'s first row: the timer controls and the
    /// Preferred Play Time display. Zero until it has been measured.
    let timerHeight: Double

    /// Whether the full timer has scrolled out of view, so the title spot
    /// shows the play time instead of "Super Sub".
    var showsPlayTime: Bool {
        timerHeight > 0 && scrolledDistance > timerHeight
    }

    /// The small "Super Sub" title's opacity, from 0 to 1.
    var titleOpacity: Double {
        guard !showsPlayTime else { return 0 }
        let progress = (scrolledDistance - Self.titleFadeStart) / Self.titleFadeLength
        return min(max(progress, 0), 1)
    }
}
