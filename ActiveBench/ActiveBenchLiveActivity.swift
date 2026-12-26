//
//  ActiveBenchLiveActivity.swift
//  ActiveBench
//
//  Created by Eric Masiello on 3/1/26.
//

import ActivityKit
import SwiftUI
import WidgetKit

// Note: ActiveBenchAttributes is defined in ActiveBenchAttributes.swift in this same directory.
// That file should be added to BOTH the main app and widget extension targets in Xcode.

struct ActiveBenchLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: ActiveBenchAttributes.self) { context in
            lockScreenView(context: context)
        } dynamicIsland: { context in
            dynamicIsland(context: context)
        }
    }

    // MARK: - Lock Screen / Banner

    private func lockScreenView(context: ActivityViewContext<ActiveBenchAttributes>) -> some View {
        let state = context.state
        return VStack(spacing: 8) {
            lockScreenHeader(state: state)

            // A `.timer` Text takes the full width, so centre its digits. LIVE
            // shares the clock's row: a row of its own would push the stack
            // past the lock screen's height cap and shrink the clock.
            LiveActivityClock(state: state, font: LiveActivityFont.lockScreenTimer)
                .multilineTextAlignment(.center)
                .overlay(alignment: .trailing) {
                    if state.isRunning {
                        LiveActivityLiveBadge()
                    }
                }

            if let subOut = state.subOutPlayerName {
                LiveActivitySwapPair(subOut: subOut, subIn: state.subInPlayerName)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(AthleticColor.surfaceContainer, in: RoundedRectangle(cornerRadius: 8))
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .strokeBorder(AthleticColor.outlineVariant, lineWidth: 0.5)
                    )
            }
        }
        .padding(16)
        .activityBackgroundTint(AthleticColor.surface)
        .activitySystemActionForegroundColor(AthleticColor.onSurface)
    }

    private func lockScreenHeader(state: ActiveBenchAttributes.ContentState) -> some View {
        HStack(spacing: 10) {
            LiveActivityAppMark()
            VStack(alignment: .leading, spacing: 0) {
                LiveActivityWordmark()
                    .textCase(.uppercase)
                Text(LiveActivityCopy.playTimeCaption)
                    .font(LiveActivityFont.caption)
                    .foregroundStyle(AthleticColor.onSurfaceVariant)
            }
            Spacer(minLength: 8)
            Text(LiveActivityCopy.countsPill(active: state.activeCount, bench: state.benchedPlayersCount))
                .font(LiveActivityFont.label)
                .lineLimit(1)
                .foregroundStyle(AthleticColor.onSurfaceVariant)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(AthleticColor.surfaceContainerHigh, in: Capsule())
        }
    }

    // MARK: - Dynamic Island

    private func dynamicIsland(context: ActivityViewContext<ActiveBenchAttributes>) -> DynamicIsland {
        let state = context.state
        return DynamicIsland {
            DynamicIslandExpandedRegion(.leading) {
                HStack(spacing: 6) {
                    LiveActivitySoccerMark()
                        .accessibilityHidden(true)
                    LiveActivityWordmark()
                }
                .padding(.leading, 4)
                .islandAppearance()
            }
            DynamicIslandExpandedRegion(.trailing) {
                if state.isRunning {
                    LiveActivityLiveBadge()
                        .padding(.trailing, 4)
                        .islandAppearance()
                }
            }
            DynamicIslandExpandedRegion(.bottom) {
                expandedBottom(state: state)
                    .islandAppearance()
            }
        } compactLeading: {
            LiveActivityClock(state: state, font: LiveActivityFont.compactTimer)
                .frame(maxWidth: 52)
                .islandAppearance()
        } compactTrailing: {
            if let subOut = state.subOutPlayerName {
                Text(LiveActivityCopy.compactSwap(subOut: subOut, subIn: state.subInPlayerName))
                    .font(LiveActivityFont.initials)
                    .foregroundStyle(AthleticColor.primary)
                    .lineLimit(1)
                    .accessibilityLabel(
                        LiveActivityCopy.swapAccessibilityLabel(subOut: subOut, subIn: state.subInPlayerName)
                    )
                    .islandAppearance()
            }
        } minimal: {
            LiveActivitySoccerMark(tint: state.isOvertime ? AthleticColor.error : AthleticColor.primaryContainer)
                .islandAppearance()
        }
        .keylineTint(AthleticColor.primaryContainer)
    }

    private func expandedBottom(state: ActiveBenchAttributes.ContentState) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .center, spacing: 12) {
                VStack(alignment: .leading, spacing: 0) {
                    LiveActivityClock(state: state, font: LiveActivityFont.expandedTimer)
                    Text(LiveActivityCopy.nextSubCaption)
                        .labelCapsStyle()
                        .foregroundStyle(AthleticColor.onSurfaceVariant)
                }
                Spacer(minLength: 8)
                if let subOut = state.subOutPlayerName {
                    LiveActivitySwapPair(subOut: subOut, subIn: state.subInPlayerName, layout: .namesBelow)
                }
            }
            Text(LiveActivityCopy.countsLine(
                active: state.activeCount, max: state.activePlayersCount, bench: state.benchedPlayersCount))
                .font(LiveActivityFont.caption)
                .foregroundStyle(AthleticColor.onSurfaceVariant)
        }
        .padding(.horizontal, 4)
    }
}

// MARK: - Previews
//
// The preview sample data below lives on `ActiveBenchLiveActivity` (rather
// than as extensions on `ActiveBenchAttributes`/`ContentState`, as a
// `fileprivate` member would suggest) so it can be `private` and still be
// reachable from the `#Preview` macros: those macros expand into
// declarations nested inside the `extension ActiveBenchLiveActivity` block
// below, which — being another extension of the *same* type in this file —
// has access to `private` members declared in the first one. A member
// `private` to `ActiveBenchAttributes` or `ContentState` would not be
// visible from that expansion, since it's a different type.

extension ActiveBenchLiveActivity {
    private static var previewAttributes: ActiveBenchAttributes {
        ActiveBenchAttributes(sessionName: "Practice Session")
    }

    private static var runningState: ActiveBenchAttributes.ContentState {
        ActiveBenchAttributes.ContentState(
            isRunning: true,
            timerStartDate: Date().addingTimeInterval(-120),
            accumulatedTime: 0,
            preferredPlayTimeSeconds: 180,
            activeCount: 5,
            activePlayersCount: 6,
            benchedPlayersCount: 3,
            subOutPlayerName: "Alice",
            subInPlayerName: "Bob"
        )
    }

    private static var pausedState: ActiveBenchAttributes.ContentState {
        ActiveBenchAttributes.ContentState(
            isRunning: false,
            timerStartDate: Date(),
            accumulatedTime: 90,
            preferredPlayTimeSeconds: 180,
            activeCount: 5,
            activePlayersCount: 6,
            benchedPlayersCount: 3,
            subOutPlayerName: "Alice",
            subInPlayerName: "Bob"
        )
    }

    private static var overtimeState: ActiveBenchAttributes.ContentState {
        ActiveBenchAttributes.ContentState(
            isRunning: true,
            timerStartDate: Date().addingTimeInterval(-240),
            accumulatedTime: 0,
            preferredPlayTimeSeconds: 180,
            activeCount: 4,
            activePlayersCount: 5,
            benchedPlayersCount: 4,
            subOutPlayerName: "Charlie",
            subInPlayerName: "Diana"
        )
    }

    /// The Bench is empty: a Swap Recommendation with no incoming player.
    private static var noIncomingState: ActiveBenchAttributes.ContentState {
        ActiveBenchAttributes.ContentState(
            isRunning: true,
            timerStartDate: Date().addingTimeInterval(-60),
            accumulatedTime: 0,
            preferredPlayTimeSeconds: 180,
            activeCount: 5,
            activePlayersCount: 5,
            benchedPlayersCount: 0,
            subOutPlayerName: "Alice",
            subInPlayerName: nil
        )
    }

    private static var longNamesState: ActiveBenchAttributes.ContentState {
        ActiveBenchAttributes.ContentState(
            isRunning: true,
            timerStartDate: Date().addingTimeInterval(-150),
            accumulatedTime: 0,
            preferredPlayTimeSeconds: 180,
            activeCount: 11,
            activePlayersCount: 11,
            benchedPlayersCount: 12,
            subOutPlayerName: "Maximiliana Alexandra Featherstonehaugh",
            subInPlayerName: "Bartholomew Christopher Montgomery-Wells"
        )
    }
}

extension ActiveBenchLiveActivity {
    #Preview("Notification", as: .content, using: previewAttributes) {
        ActiveBenchLiveActivity()
    } contentStates: {
        runningState
        pausedState
        overtimeState
        noIncomingState
        longNamesState
    }

    #Preview("Dynamic Island Expanded", as: .dynamicIsland(.expanded), using: previewAttributes) {
        ActiveBenchLiveActivity()
    } contentStates: {
        runningState
        pausedState
        overtimeState
        noIncomingState
        longNamesState
    }

    #Preview("Dynamic Island Compact", as: .dynamicIsland(.compact), using: previewAttributes) {
        ActiveBenchLiveActivity()
    } contentStates: {
        runningState
        pausedState
        overtimeState
        noIncomingState
        longNamesState
    }

    #Preview("Dynamic Island Minimal", as: .dynamicIsland(.minimal), using: previewAttributes) {
        ActiveBenchLiveActivity()
    } contentStates: {
        runningState
        pausedState
        overtimeState
        noIncomingState
        longNamesState
    }
}
