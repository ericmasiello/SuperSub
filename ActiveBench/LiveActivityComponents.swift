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
    private let diameter: CGFloat = 32

    var body: some View {
        Image(systemName: "stopwatch.fill")
            .font(.system(size: diameter * 0.5, weight: .bold))
            .foregroundStyle(AthleticColor.onPrimaryContainer)
            .frame(width: diameter, height: diameter)
            .background(AthleticColor.primaryContainer, in: Circle())
            .accessibilityHidden(true)
    }
}

/// The app's name in the Plus Jakarta Sans wordmark face.
struct LiveActivityWordmark: View {
    var body: some View {
        Text(LiveActivityCopy.appName)
            .font(LiveActivityFont.wordmark)
            .foregroundStyle(AthleticColor.onSurface)
    }
}

/// The soccer-ball mark the Dynamic Island shows. VoiceOver reads it as the
/// app's name; hide it where the wordmark sits beside it.
struct LiveActivitySoccerMark: View {
    var tint: Color = AthleticColor.primaryContainer

    var body: some View {
        Image(systemName: "soccerball")
            .font(.system(size: 18, weight: .semibold))
            .foregroundStyle(tint)
            .accessibilityLabel(LiveActivityCopy.appName)
    }
}

/// The "LIVE" chip. Callers show it only while the timer runs (#104).
struct LiveActivityLiveBadge: View {
    var body: some View {
        StatusChip(LiveActivityCopy.runningBadge, tone: .positive)
    }
}

extension View {
    /// The Dynamic Island is always black, so its content resolves the
    /// design system's dark appearance whatever the lock screen's is.
    func islandAppearance() -> some View {
        environment(\.colorScheme, .dark)
    }
}

/// A player's initials in a circle tinted `error` (outgoing) or `primary`
/// (incoming). An empty Bench shows a dashed, untinted circle.
///
/// Not `PlayerAvatar`: that one says Active vs not with a solid fill and
/// scales with Dynamic Type; this one says outgoing vs incoming with a tinted
/// outline at a fixed size the Live Activity's height budget allows.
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
    let diameter: CGFloat

    var body: some View {
        if let name {
            initialsOrSymbol(name)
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

    /// A blank name shows `person.fill`, as `PlayerAvatar` does in the app.
    @ViewBuilder
    private func initialsOrSymbol(_ name: String) -> some View {
        let initials = PlayerInitials.from(name)
        if initials.isEmpty {
            Image(systemName: "person.fill")
                .accessibilityHidden(true)
        } else {
            Text(initials)
        }
    }
}

/// The Swap Recommendation as two named avatars and a swap symbol: outgoing
/// on the left, incoming on the right.
struct LiveActivitySwapPair: View {
    enum Layout {
        /// Each name beside its avatar, filling the width: the lock screen.
        case namesBeside
        /// Each name under its avatar: the expanded Dynamic Island.
        case namesBelow
    }

    let subOut: String
    let subIn: String?
    var layout = Layout.namesBeside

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
        .accessibilityLabel(LiveActivityCopy.swapAccessibilityLabel(subOut: subOut, subIn: subIn))
    }

    @ViewBuilder
    private func player(_ name: String?, role: LiveActivityAvatar.Role) -> some View {
        switch layout {
        case .namesBeside:
            HStack(spacing: 6) {
                LiveActivityAvatar(name: name, role: role, diameter: 28)
                playerName(name, font: LiveActivityFont.playerName)
            }
            .frame(maxWidth: .infinity, alignment: role == .outgoing ? .leading : .trailing)
        case .namesBelow:
            VStack(spacing: 2) {
                LiveActivityAvatar(name: name, role: role, diameter: 32)
                playerName(name, font: LiveActivityFont.caption)
            }
            .frame(maxWidth: 64)
        }
    }

    private func playerName(_ name: String?, font: Font) -> some View {
        Text(name ?? LiveActivityCopy.noIncomingPlayer)
            .font(font)
            .foregroundStyle(name == nil ? AthleticColor.onSurfaceVariant : AthleticColor.onSurface)
            .lineLimit(1)
            .truncationMode(.tail)
    }
}
