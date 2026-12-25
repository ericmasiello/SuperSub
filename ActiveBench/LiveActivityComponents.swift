//
//  LiveActivityComponents.swift
//  ActiveBench
//
//  The Athletic Utility pieces the Live Activity and Dynamic Island are built
//  from (#104). The words come from `LiveActivityCopy`, the colors from
//  `AthleticColor` and the typefaces from `AthleticFont`, which this target
//  registers through its own Info.plist.
//

import SwiftUI
import WidgetKit

/// The typefaces at the sizes the Live Activity uses. The Live Activity sizes
/// its own text: the system caps its height, so it doesn't follow Dynamic
/// Type the way the app's tokens do.
enum LiveActivityFont {
    static let wordmark = Font.custom(AthleticFont.plusJakartaSansExtraBold, size: 15)
    static let caption = Font.custom(AthleticFont.interRegular, size: 13)
    static let label = Font.custom(AthleticFont.interSemiBold, size: 12)
    static let playerName = Font.custom(AthleticFont.interSemiBold, size: 15)
    static let initials = Font.custom(AthleticFont.interSemiBold, size: 14)
    static let lockScreenTimer = Font.custom(AthleticFont.jetBrainsMonoBold, size: 44).monospacedDigit()
    static let expandedTimer = Font.custom(AthleticFont.jetBrainsMonoBold, size: 40).monospacedDigit()
    static let compactTimer = Font.custom(AthleticFont.jetBrainsMonoMedium, size: 14).monospacedDigit()
}

extension ActiveBenchAttributes.ContentState {
    /// Evaluated at render time with the same rule `LiveActivityManager` uses
    /// to set the content's staleDate to the Overtime instant, so the clock
    /// turns red without an update from the app.
    var isOvertime: Bool {
        PlayTimeStatus(
            isRunning: isRunning,
            timerRefDate: timerRefDate,
            accumulatedTime: accumulatedTime,
            preferredPlayTimeSeconds: preferredPlayTimeSeconds
        ).isOvertime
    }

    /// The clock's color: `error` in Overtime, otherwise `primary`.
    var timerColor: Color {
        isOvertime ? AthleticColor.error : AthleticColor.primary
    }
}

/// The play time. While running, `Text(_:style: .timer)` counts on its own
/// from `timerRefDate`, so the Live Activity needs no updates to tick.
struct LiveActivityClock: View {
    let state: ActiveBenchAttributes.ContentState
    let font: Font

    var body: some View {
        Group {
            if state.isRunning {
                Text(state.timerRefDate, style: .timer)
            } else {
                Text(TimeFormatter.format(state.accumulatedTime))
            }
        }
        .font(font)
        .foregroundStyle(state.timerColor)
        .lineLimit(1)
        .minimumScaleFactor(0.6)
    }
}

/// The green stopwatch app mark.
struct LiveActivityAppMark: View {
    var diameter: CGFloat = 32

    var body: some View {
        Image(systemName: "stopwatch.fill")
            .font(.system(size: diameter * 0.5, weight: .bold))
            .foregroundStyle(AthleticColor.onPrimaryContainer)
            .frame(width: diameter, height: diameter)
            .background(AthleticColor.primaryContainer, in: Circle())
            .accessibilityHidden(true)
    }
}

/// "LIVE" while the timer runs, "PAUSED" while it doesn't.
struct LiveActivityStateBadge: View {
    let isRunning: Bool

    var body: some View {
        HStack(spacing: 4) {
            Circle()
                .frame(width: 6, height: 6)
                .accessibilityHidden(true)
            Text(isRunning ? LiveActivityCopy.runningBadge : LiveActivityCopy.pausedBadge)
                .font(LiveActivityFont.label)
                .tracking(AthleticFont.labelCapsTracking)
                .textCase(.uppercase)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 3)
        .foregroundStyle(isRunning ? AthleticColor.onPrimaryContainer : AthleticColor.onTertiaryContainer)
        .background(isRunning ? AthleticColor.primaryContainer : AthleticColor.tertiaryContainer, in: Capsule())
        .accessibilityElement(children: .combine)
    }
}

/// A player's initials in a circle tinted `error` (outgoing) or `primary`
/// (incoming). An empty Bench shows a dashed, untinted circle.
struct LiveActivityAvatar: View {
    enum Role {
        case outgoing
        case incoming

        var tint: Color {
            self == .outgoing ? AthleticColor.error : AthleticColor.primary
        }
    }

    let name: String?
    let role: Role
    var diameter: CGFloat = 36

    var body: some View {
        if let name {
            Text(LiveActivityCopy.initials(name))
                .font(LiveActivityFont.initials)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .padding(4)
                .foregroundStyle(role.tint)
                .frame(width: diameter, height: diameter)
                .background(role.tint.opacity(0.18), in: Circle())
                .overlay(Circle().strokeBorder(role.tint, lineWidth: 1.5))
                .accessibilityHidden(true)
        } else {
            Circle()
                .strokeBorder(AthleticColor.outlineVariant, style: StrokeStyle(lineWidth: 1.5, dash: [3]))
                .frame(width: diameter, height: diameter)
                .accessibilityHidden(true)
        }
    }
}

/// The Swap Recommendation as two named avatars and a swap symbol: outgoing
/// on the left, incoming on the right.
struct LiveActivitySwapPair: View {
    let subOut: String
    let subIn: String?
    var showsNames = true

    var body: some View {
        HStack(spacing: 8) {
            player(subOut, role: .outgoing)
            Image(systemName: "arrow.left.arrow.right")
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(AthleticColor.onSurfaceVariant)
                .accessibilityHidden(true)
            player(subIn, role: .incoming)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(LiveActivityCopy.swapAccessibilityLabel(subOut: subOut, subIn: subIn) ?? "")
    }

    private func player(_ name: String?, role: LiveActivityAvatar.Role) -> some View {
        HStack(spacing: 6) {
            LiveActivityAvatar(name: name, role: role, diameter: showsNames ? 28 : 36)
            if showsNames {
                Text(name ?? LiveActivityCopy.noIncomingPlayer)
                    .font(LiveActivityFont.playerName)
                    .foregroundStyle(name == nil ? AthleticColor.onSurfaceVariant : AthleticColor.onSurface)
                    .lineLimit(1)
                    .truncationMode(.tail)
            }
        }
        .frame(maxWidth: showsNames ? .infinity : nil, alignment: role == .outgoing ? .leading : .trailing)
    }
}
