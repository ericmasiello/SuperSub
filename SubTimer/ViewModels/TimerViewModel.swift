//
//  TimerViewModel.swift
//  SubTimer
//
//  Created by SubTimer on 2/13/26.
//

import Foundation

/// Ticks once a second while the current Game's timer runs, so the primary
/// timer redraws and `onTimerTick` fires. Holds no time of its own: the
/// primary timer and every Stint are read from the Game's Running Time
/// (`GameManager.primaryTimerReading`), which survives a relaunch (#137).
@Observable
class TimerViewModel {
    private(set) var isTicking = false
    /// The latest tick's time. A view that passes it to
    /// `GameManager.primaryTimerReading` redraws on every tick.
    private(set) var now = Date()
    var onTimerTick: (() -> Void)?

    private var displayTimer: Timer?

    func startTicking() {
        guard !isTicking else { return }

        isTicking = true
        now = Date()

        let timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            guard let self else { return }
            self.now = Date()
            self.onTimerTick?()
        }
        displayTimer = timer
        // ensures timer keeps counting even when scrolling
        RunLoop.current.add(timer, forMode: .common)
    }

    func stopTicking() {
        isTicking = false
        now = Date()
        displayTimer?.invalidate()
        displayTimer = nil
    }

    deinit {
        displayTimer?.invalidate()
    }
}
