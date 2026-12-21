//
//  ActiveClockStyle.swift
//  SubTimer
//
//  How an Active row's Stint clock reads on the Timer screen (#100): its
//  tone and the caption beneath it. Overtime changes the caption as well as
//  the color, so it isn't shown by color alone.
//

import Foundation

nonisolated struct ActiveClockStyle: Equatable {
    enum Tone: Equatable {
        /// Past the Preferred Play Time: drawn in `error`.
        case overtime
        /// The Next Out player's clock: drawn in `primary`.
        case nextOut
        /// Every other Active clock: drawn in `onSurface`.
        case standard
    }

    let tone: Tone

    /// Overtime wins over Next Out: the coach needs to see a late
    /// substitution first.
    init(stint: TimeInterval, preferredPlayTimeSeconds: Int, isNextOut: Bool) {
        if PlayTimeStatus(elapsed: stint, preferredPlayTimeSeconds: preferredPlayTimeSeconds).isOvertime {
            tone = .overtime
        } else if isNextOut {
            tone = .nextOut
        } else {
            tone = .standard
        }
    }

    /// The caption under the clock: "Overtime" once past the Preferred Play
    /// Time, otherwise "Stint".
    var caption: String {
        tone == .overtime ? "Overtime" : "Stint"
    }
}
