//
//  LiveActivityManager.swift
//  SubTimer
//
//  Created by SubTimer on 3/1/26.
//

import ActivityKit
import Foundation

// MARK: - Activity Attributes

/// Manages the Live Activity for displaying timer state on lock screen and Dynamic Island
@available(iOS 16.2, *)
class LiveActivityManager {
    static let shared = LiveActivityManager()

    /// The Live Activity this process started, or one a previous launch
    /// left behind, so a relaunch can correct it rather than orphan it.
    private var currentActivity: Activity<ActiveBenchAttributes>? {
        get { trackedActivity ?? Activity<ActiveBenchAttributes>.activities.first }
        set { trackedActivity = newValue }
    }
    private var trackedActivity: Activity<ActiveBenchAttributes>?

    private init() {}

    /// Starts a Live Activity showing `contentState`, or updates the one
    /// already showing.
    func startActivity(sessionName: String, contentState: ActiveBenchAttributes.ContentState) {
        guard ActivityAuthorizationInfo().areActivitiesEnabled else {
            print("⚠️ Live Activities are not enabled")
            return
        }

        if currentActivity != nil {
            updateActivity(contentState)
            return
        }

        do {
            currentActivity = try Activity.request(
                attributes: ActiveBenchAttributes(sessionName: sessionName),
                content: Self.content(for: contentState)
            )
        } catch {
            print("❌ Error starting Live Activity: \(error.localizedDescription)")
        }
    }

    /// Updates the current Live Activity to `contentState`. `sessionName` is
    /// set once at start and immutable for the Live Activity's lifetime.
    func updateActivity(_ contentState: ActiveBenchAttributes.ContentState) {
        guard let activity = currentActivity else { return }

        Task {
            await activity.update(Self.content(for: contentState))
        }
    }

    /// `contentState`, going stale at its Overtime instant.
    private static func content(
        for contentState: ActiveBenchAttributes.ContentState
    ) -> ActivityContent<ActiveBenchAttributes.ContentState> {
        let staleDate = PlayTimeStatus.staleDate(
            isRunning: contentState.isRunning, timerRefDate: contentState.timerRefDate,
            preferredPlayTimeSeconds: contentState.preferredPlayTimeSeconds)
        return ActivityContent(state: contentState, staleDate: staleDate)
    }

    /// Ends the current Live Activity
    func endActivity() {
        guard let activity = currentActivity else {
            print("ℹ️ No Live Activity to end")
            return
        }

        print("🛑 Ending Live Activity")
        Task {
            let endState = activity.content.state
            let endContent = ActivityContent(state: endState, staleDate: nil)
            await activity.end(endContent, dismissalPolicy: .immediate)
            currentActivity = nil
            print("✅ Live Activity ended successfully")
        }
    }

    /// Check if there's an active Live Activity
    var hasActiveActivity: Bool {
        return currentActivity != nil
    }
}
