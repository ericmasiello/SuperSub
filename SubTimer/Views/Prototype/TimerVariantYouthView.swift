//
//  TimerVariantYouthView.swift
//  SubTimer
//
//  PROTOTYPE - variant C, "Youth Sports". Mirrors the Stitch screen
//  "Timer Dashboard (Youth Sports Theme)"
//  (docs/prototypes/stitch/timer-dashboard-youth-sports-theme.png): a
//  countdown instead of a count-up, one floating card per on-field player
//  with a swap button, a horizontally scrolling bench, and a substitute FAB.
//  The design shows jersey numbers and positions; the model has neither,
//  so initials and status stand in for them.
//

// Throwaway prototype code: lint rules are deliberately not enforced here.
// swiftlint:disable all

import SwiftData
import SwiftUI

private enum Youth {
    static let primary = Color(prototypeHex: 0xA04100)
    static let primaryContainer = Color(prototypeHex: 0xFF6B00)
    static let primaryFixed = Color(prototypeHex: 0xFFDBCC)
    static let secondary = Color(prototypeHex: 0x006E1C)
    static let secondaryContainer = Color(prototypeHex: 0x91F78E)
    static let onSecondaryContainer = Color(prototypeHex: 0x00731E)
    static let tertiary = Color(prototypeHex: 0x00658D)
    static let error = Color(prototypeHex: 0xBA1A1A)
    static let background = Color(prototypeHex: 0xF8F9FA)
    static let surfaceHigh = Color(prototypeHex: 0xE7E8E9)
    static let onSurface = Color(prototypeHex: 0x191C1D)
    static let onSurfaceVariant = Color(prototypeHex: 0x5A4136)

    static func rounded(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .rounded)
    }
}

/// How close an on-field player is to the Preferred Play Time.
private enum StintState {
    case fresh, dueSoon, overtime

    init(stint: TimeInterval, preferred: TimeInterval) {
        guard preferred > 0 else { self = .fresh; return }
        if stint > preferred {
            self = .overtime
        } else if preferred - stint <= 30 {
            self = .dueSoon
        } else {
            self = .fresh
        }
    }
}

struct TimerVariantYouthView: View {
    let context: TimerPrototypeContext

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                header
                timerCard
                onFieldSection
                benchSection
                if !context.temporarilyOutPlayers.isEmpty {
                    temporarilyOutSection
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 96)
        }
        .background(Youth.background)
        .foregroundStyle(Youth.onSurface)
        .overlay(alignment: .bottomTrailing) { substituteFAB }
    }

    // MARK: - Header

    private var header: some View {
        HStack(spacing: 8) {
            Image(systemName: "soccerball")
            Text("SubTimer").fontWeight(.heavy)
            Spacer()
        }
        .font(Youth.rounded(26, .semibold))
        .foregroundStyle(Youth.primary)
        .padding(.top, 8)
    }

    // MARK: - Timer card

    private var remaining: TimeInterval { context.preferred - context.elapsedTime }

    private var timerCard: some View {
        VStack(spacing: 20) {
            Text(context.isOvertime ? "OVER TIME BY" : "TIME REMAINING")
                .font(Youth.rounded(14, .semibold))
                .tracking(1.5)
                .foregroundStyle(context.isOvertime ? Youth.error : Youth.onSurfaceVariant)

            Text(timerText)
                .font(Youth.rounded(72, .bold))
                .monospacedDigit()
                .foregroundStyle(context.isOvertime ? Youth.error : Youth.tertiary)
                .shadow(color: Youth.tertiary.opacity(0.15), radius: 8)
                .contentTransition(.numericText())

            HStack(spacing: 16) {
                Button(action: context.onToggle) {
                    Label(
                        context.isRunning ? "RUNNING" : "START",
                        systemImage: context.isRunning ? "pause.circle" : "play.circle"
                    )
                    .font(Youth.rounded(16, .bold))
                    .tracking(1.5)
                    .frame(width: 180, height: 60)
                    .foregroundStyle(Youth.onSecondaryContainer)
                    .background(Capsule().fill(Youth.secondaryContainer))
                    .shadow(color: Youth.secondary.opacity(0.25), radius: 10, y: 6)
                }
                Button(action: context.onReset) {
                    Image(systemName: "arrow.clockwise")
                        .font(.system(size: 22, weight: .semibold))
                        .frame(width: 60, height: 60)
                        .foregroundStyle(Youth.onSurface.opacity(0.7))
                        .background(Circle().fill(Youth.surfaceHigh))
                }
                .accessibilityLabel("Reset")
            }
            .buttonStyle(.plain)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 32)
        .background(RoundedRectangle(cornerRadius: 36).fill(.white))
        .shadow(color: .black.opacity(0.05), radius: 16, y: 6)
    }

    private var timerText: String {
        guard context.preferredPlayTimeSeconds > 0 else { return PrototypeFormat.clock(context.elapsedTime) }
        return (context.isOvertime ? "+" : "") + PrototypeFormat.clock(remaining)
    }

    // MARK: - On field

    private var onFieldSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("On Field").font(Youth.rounded(28, .semibold))
                Spacer()
                Text("\(context.activePlayers.count)/\(context.maxActiveCount) PLAYERS")
                    .font(Youth.rounded(13, .bold))
                    .tracking(1.2)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 6)
                    .background(Capsule().fill(Youth.secondaryContainer))
            }
            if context.activePlayers.isEmpty {
                Text("Tap Start to send out your first \(context.maxActiveCount) players.")
                    .font(Youth.rounded(16))
                    .foregroundStyle(Youth.onSurfaceVariant)
            }
            ForEach(context.activePlayers, id: \.id) { player in
                onFieldCard(player)
            }
        }
    }

    private func onFieldCard(_ player: Player) -> some View {
        let stint = context.currentPlayDuration(player)
        let state = StintState(stint: stint, preferred: context.preferred)
        let accent: Color = state == .fresh ? Youth.secondary : (state == .overtime ? Youth.error : Youth.primary)
        let status: String = switch state {
        case .fresh: "ON FIELD"
        case .dueSoon: "SUB DUE SOON"
        case .overtime: "SUB NOW"
        }

        return HStack(spacing: 16) {
            ZStack(alignment: .bottomTrailing) {
                Text(PrototypeFormat.initials(player.name))
                    .font(Youth.rounded(20, .bold))
                    .frame(width: 60, height: 60)
                    .background(Circle().fill(Youth.primaryFixed))
                Image(systemName: state == .fresh ? "bolt.fill" : "timer")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 20, height: 20)
                    .background(Circle().fill(state == .fresh ? Youth.secondary : Youth.primaryContainer))
                    .overlay(Circle().strokeBorder(.white, lineWidth: 2))
                    .offset(x: 2, y: 2)
            }
            VStack(alignment: .leading, spacing: 4) {
                Text(player.name).font(Youth.rounded(21, .medium)).lineLimit(1)
                Text("\(status) • \(PrototypeFormat.clock(stint)) ON")
                    .font(Youth.rounded(12, .semibold))
                    .tracking(1)
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .foregroundStyle(state == .fresh ? Youth.onSurfaceVariant : accent)
            }
            Spacer()
            Button {
                context.onSwapOut(player)
            } label: {
                Image(systemName: state == .fresh ? "arrow.left.arrow.right" : "exclamationmark.circle")
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundStyle(state == .fresh ? Youth.onSurfaceVariant : accent)
                    .frame(width: 44, height: 44)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Substitute \(player.name)")
        }
        .padding(.vertical, 16)
        .padding(.leading, 20)
        .padding(.trailing, 12)
        .background(.white)
        .overlay(alignment: .leading) {
            Rectangle().fill(accent).frame(width: 4)
        }
        .clipShape(RoundedRectangle(cornerRadius: 32))
        .shadow(color: .black.opacity(0.05), radius: 12, y: 4)
        .contentShape(Rectangle())
        .onTapGesture { context.onPlayerTap(player) }
    }

    // MARK: - Bench

    private var benchSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Label("Bench", systemImage: "chair")
                .font(Youth.rounded(24, .medium))
                .padding(.horizontal, 20)
            if context.benchedPlayers.isEmpty {
                Text("Everyone's playing!")
                    .font(Youth.rounded(16))
                    .foregroundStyle(Youth.onSurfaceVariant)
                    .padding(.horizontal, 20)
            }
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 16) {
                    ForEach(Array(context.benchedPlayers.enumerated()), id: \.element.id) { index, player in
                        benchCard(player, isNextUp: index == 0)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 8)
            }
        }
        .padding(.vertical, 20)
        .background(dottedField)
        .padding(.horizontal, -20)
    }

    private func benchCard(_ player: Player, isNextUp: Bool) -> some View {
        VStack(spacing: 10) {
            Text(PrototypeFormat.initials(player.name))
                .font(Youth.rounded(20, .bold))
                .frame(width: 52, height: 52)
                .background(Circle().fill(isNextUp ? Youth.secondaryContainer : Youth.surfaceHigh))
            Text(player.name)
                .font(Youth.rounded(18))
                .lineLimit(1)
            Text(isNextUp ? "NEXT UP" : PrototypeFormat.clock(context.totalPlayTime(player)))
                .font(Youth.rounded(13, .bold))
                .tracking(1.2)
                .monospacedDigit()
                .foregroundStyle(isNextUp ? Youth.secondary : Youth.onSurfaceVariant)
            if context.canActivate {
                Button("PUT IN") { context.onActivate(player) }
                    .font(Youth.rounded(12, .bold))
                    .foregroundStyle(Youth.primary)
            }
        }
        .frame(width: 130)
        .padding(.vertical, 18)
        .background(RoundedRectangle(cornerRadius: 28).fill(.white))
        .overlay(alignment: .top) {
            UnevenRoundedRectangle(topLeadingRadius: 28, topTrailingRadius: 28)
                .fill(isNextUp ? Youth.secondary.opacity(0.5) : Youth.primaryFixed)
                .frame(height: 4)
        }
        .shadow(color: .black.opacity(0.05), radius: 10, y: 4)
        .onTapGesture { context.onPlayerTap(player) }
    }

    private var dottedField: some View {
        Canvas { ctx, size in
            let spacing: CGFloat = 16
            for x in stride(from: spacing / 2, to: size.width, by: spacing) {
                for y in stride(from: spacing / 2, to: size.height, by: spacing) {
                    ctx.fill(Path(ellipseIn: CGRect(x: x, y: y, width: 2, height: 2)), with: .color(.black.opacity(0.08)))
                }
            }
        }
    }

    // MARK: - Temporarily out

    private var temporarilyOutSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Taking a Break", systemImage: "bandage")
                .font(Youth.rounded(20, .medium))
            ForEach(context.temporarilyOutPlayers, id: \.id) { player in
                HStack {
                    Text(player.name).font(Youth.rounded(17))
                    Spacer()
                    Button("BACK TO BENCH") { context.onReturnToBench(player) }
                        .font(Youth.rounded(12, .bold))
                        .foregroundStyle(Youth.primary)
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 14)
                .background(Capsule().fill(.white))
            }
        }
    }

    // MARK: - FAB

    private var substituteFAB: some View {
        Button(action: context.onSubstitute) {
            Image(systemName: "arrow.left.arrow.right.circle")
                .font(.system(size: 30, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 68, height: 68)
                .background(Circle().fill(context.canSubstitute ? Youth.primaryContainer : Color.gray.opacity(0.4)))
                .shadow(color: Youth.primaryContainer.opacity(0.4), radius: 12, y: 6)
        }
        .buttonStyle(.plain)
        .disabled(!context.canSubstitute)
        .accessibilityLabel("Substitute next player")
        .padding(20)
    }
}

#Preview("C - Youth Sports") {
    let _ = UserDefaults.standard.set("C", forKey: "prototype.timerVariant")
    TimerView()
        .modelContainer(makePrototypePreviewContainer())
}
