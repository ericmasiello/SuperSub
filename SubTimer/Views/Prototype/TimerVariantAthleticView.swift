//
//  TimerVariantAthleticView.swift
//  SubTimer
//
//  PROTOTYPE - variant B, "Athletic Utility". Mirrors the Stitch screen
//  "Timer Dashboard" (docs/prototypes/stitch/timer-dashboard.png): grouped
//  card lists, monospaced timers, status chips, sticky Substitute bar.
//  Fonts approximate the design system (Plus Jakarta Sans / Inter /
//  JetBrains Mono) with SF and SF Mono, since none are bundled.
//

// Throwaway prototype code: lint rules are deliberately not enforced here.
// swiftlint:disable all

import SwiftData
import SwiftUI

private enum Athletic {
    static let primary = Color(prototypeHex: 0x006E26)
    static let primaryContainer = Color(prototypeHex: 0x2ED158)
    static let onPrimaryContainer = Color(prototypeHex: 0x00541B)
    static let secondary = Color(prototypeHex: 0x0058BC)
    static let tertiaryContainer = Color(prototypeHex: 0xFFA13B)
    static let onTertiaryContainer = Color(prototypeHex: 0x6C3C00)
    static let error = Color(prototypeHex: 0xBA1A1A)
    static let surface = Color(prototypeHex: 0xFCF8FB)
    static let surfaceContainer = Color(prototypeHex: 0xF0EDEF)
    static let surfaceContainerHigh = Color(prototypeHex: 0xEAE7EA)
    static let onSurface = Color(prototypeHex: 0x1B1B1D)
    static let onSurfaceVariant = Color(prototypeHex: 0x3D4A3B)
    static let outlineVariant = Color(prototypeHex: 0xBBCBB7)

    static func timer(_ size: CGFloat, weight: Font.Weight = .bold) -> Font {
        .system(size: size, weight: weight, design: .monospaced)
    }

    static let labelCaps = Font.system(size: 12, weight: .semibold)
}

struct TimerVariantAthleticView: View {
    let context: TimerPrototypeContext

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                header
                timerCard
                onFieldSection
                benchSection
                if !context.temporarilyOutPlayers.isEmpty {
                    temporarilyOutSection
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 16)
        }
        .background(Athletic.surface)
        .foregroundStyle(Athletic.onSurface)
        .safeAreaInset(edge: .bottom) { stickySubstituteBar }
    }

    // MARK: - Header

    private var header: some View {
        HStack(spacing: 8) {
            Image(systemName: "soccerball")
                .font(.system(size: 24, weight: .semibold))
            Text("SubTimer")
                .font(.system(size: 28, weight: .heavy))
            Spacer()
        }
        .foregroundStyle(Athletic.primary)
        .padding(.top, 8)
    }

    // MARK: - Timer card

    private var progress: Double {
        guard context.preferredPlayTimeSeconds > 0 else { return 0 }
        return min(context.elapsedTime / context.preferred, 1)
    }

    private var timerCard: some View {
        VStack(spacing: 0) {
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Rectangle().fill(Athletic.surfaceContainerHigh)
                    Rectangle()
                        .fill(context.isOvertime ? Athletic.error : Athletic.primary)
                        .frame(width: geo.size.width * progress)
                        .animation(.linear(duration: 1), value: progress)
                }
            }
            .frame(height: 4)

            VStack(spacing: 6) {
                Text(context.isOvertime ? "OVERTIME" : "ELAPSED TIME")
                    .font(Athletic.labelCaps)
                    .tracking(1)
                    .foregroundStyle(context.isOvertime ? Athletic.error : Athletic.onSurfaceVariant)
                    .padding(.top, 28)

                Text(PrototypeFormat.clock(context.elapsedTime))
                    .font(Athletic.timer(56))
                    .monospacedDigit()
                    .foregroundStyle(context.isOvertime ? Athletic.error : Athletic.onSurface)
                    .contentTransition(.numericText())

                if context.preferredPlayTimeSeconds > 0 {
                    Label("Goal: \(PrototypeFormat.clock(context.preferred))", systemImage: "flag")
                        .font(.system(size: 15))
                        .foregroundStyle(Athletic.onSurfaceVariant)
                }

                HStack(spacing: 12) {
                    Button(action: context.onReset) {
                        Text("Reset")
                            .font(.system(size: 17, weight: .semibold))
                            .frame(maxWidth: .infinity, minHeight: 48)
                            .foregroundStyle(Athletic.secondary)
                            .overlay(
                                RoundedRectangle(cornerRadius: 8).strokeBorder(Athletic.secondary, lineWidth: 1)
                            )
                    }
                    .frame(maxWidth: 110)

                    Button(action: context.onToggle) {
                        Label(
                            context.isRunning ? "Pause" : "Start",
                            systemImage: context.isRunning ? "pause.fill" : "play.fill"
                        )
                        .font(.system(size: 17, weight: .semibold))
                        .frame(maxWidth: .infinity, minHeight: 48)
                        .foregroundStyle(Athletic.onPrimaryContainer)
                        .background(RoundedRectangle(cornerRadius: 8).fill(Athletic.primaryContainer))
                    }
                }
                .buttonStyle(.plain)
                .padding(.top, 20)
                .padding(.bottom, 20)
            }
            .padding(.horizontal, 12)
        }
        .background(Athletic.surfaceContainer)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(Athletic.outlineVariant.opacity(0.6), lineWidth: 0.5))
    }

    // MARK: - Sections

    private var onFieldSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionHeader(
                "On Field",
                count: "(\(context.activePlayers.count)/\(context.maxActiveCount))",
                icon: "person.3.fill",
                iconColor: Athletic.primary
            )
            listCard {
                if context.activePlayers.isEmpty {
                    emptyRow("Press Start to put the first \(context.maxActiveCount) players on the field.")
                }
                ForEach(Array(context.activePlayers.enumerated()), id: \.element.id) { index, player in
                    let stint = context.currentPlayDuration(player)
                    let overtime = context.preferredPlayTimeSeconds > 0 && stint > context.preferred
                    row(
                        player: player,
                        isActive: true,
                        chip: index == 0 ? chip("NEXT OUT", icon: "chevron.right.2", tone: .orange) : nil,
                        subtitle: overtime ? "Over goal" : "On field",
                        time: stint,
                        timeColor: overtime ? Athletic.error : (index == 0 ? Athletic.primary : Athletic.onSurface),
                        caption: "STINT",
                        showDivider: index < context.activePlayers.count - 1
                    )
                }
            }
        }
    }

    private var benchSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionHeader(
                "Bench",
                count: "(\(context.benchedPlayers.count))",
                icon: "sofa",
                iconColor: Athletic.onSurfaceVariant
            )
            listCard {
                if context.benchedPlayers.isEmpty {
                    emptyRow("No players on the bench.")
                }
                ForEach(Array(context.benchedPlayers.enumerated()), id: \.element.id) { index, player in
                    row(
                        player: player,
                        isActive: false,
                        chip: index == 0 ? chip("NEXT UP", icon: "arrow.right.to.line", tone: .green) : nil,
                        subtitle: "Bench",
                        time: context.totalPlayTime(player),
                        timeColor: Athletic.onSurface,
                        caption: "TOTAL",
                        showDivider: index < context.benchedPlayers.count - 1,
                        trailingAction: context.canActivate ? { context.onActivate(player) } : nil
                    )
                }
            }
        }
    }

    private var temporarilyOutSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionHeader(
                "Temporarily Out",
                count: "(\(context.temporarilyOutPlayers.count))",
                icon: "cross.case",
                iconColor: Athletic.onTertiaryContainer
            )
            listCard {
                ForEach(Array(context.temporarilyOutPlayers.enumerated()), id: \.element.id) { index, player in
                    HStack(spacing: 14) {
                        avatar(player, isActive: false)
                        Text(player.name).font(.system(size: 17, weight: .medium))
                        Spacer()
                        Button("Return") { context.onReturnToBench(player) }
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(Athletic.secondary)
                    }
                    .padding(14)
                    .overlay(alignment: .bottom) {
                        if index < context.temporarilyOutPlayers.count - 1 { divider }
                    }
                }
            }
        }
    }

    // MARK: - Sticky bar

    private var stickySubstituteBar: some View {
        Button(action: context.onSubstitute) {
            Label("Substitute", systemImage: "arrow.left.arrow.right.circle")
                .font(.system(size: 22, weight: .bold))
                .frame(maxWidth: .infinity, minHeight: 56)
                .foregroundStyle(.white)
                .background(
                    RoundedRectangle(cornerRadius: 12)
                        .fill(context.canSubstitute ? Athletic.primary : Color.gray.opacity(0.4))
                )
        }
        .buttonStyle(.plain)
        .disabled(!context.canSubstitute)
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(.ultraThinMaterial)
    }

    // MARK: - Building blocks

    private enum ChipTone { case orange, green }

    private func chip(_ text: String, icon: String, tone: ChipTone) -> some View {
        Label(text, systemImage: icon)
            .font(Athletic.labelCaps)
            .labelStyle(.titleAndIcon)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .foregroundStyle(tone == .orange ? Athletic.onTertiaryContainer : Athletic.primary)
            .background(
                Capsule().fill(
                    tone == .orange ? Athletic.tertiaryContainer : Athletic.primaryContainer.opacity(0.25)
                )
            )
    }

    private func sectionHeader(_ title: String, count: String, icon: String, iconColor: Color) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text(title).font(.system(size: 28, weight: .heavy))
            Text(count).font(.system(size: 15, weight: .semibold)).foregroundStyle(Athletic.onSurfaceVariant)
            Spacer()
            Image(systemName: icon).foregroundStyle(iconColor)
        }
    }

    private func listCard<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        VStack(spacing: 0, content: content)
            .background(Athletic.surfaceContainer)
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .overlay(
                RoundedRectangle(cornerRadius: 16).strokeBorder(Athletic.outlineVariant.opacity(0.6), lineWidth: 0.5)
            )
    }

    private var divider: some View {
        Rectangle().fill(Athletic.outlineVariant.opacity(0.5)).frame(height: 0.5)
    }

    private func emptyRow(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 15))
            .foregroundStyle(Athletic.onSurfaceVariant)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(16)
    }

    private func avatar(_ player: Player, isActive: Bool) -> some View {
        Text(PrototypeFormat.initials(player.name))
            .font(.system(size: 17, weight: .bold))
            .frame(width: 48, height: 48)
            .foregroundStyle(isActive ? .white : Athletic.onSurfaceVariant.opacity(0.6))
            .background(Circle().fill(isActive ? Athletic.primary : Athletic.surfaceContainerHigh))
    }

    // swiftlint:disable:next function_parameter_count
    private func row(
        player: Player,
        isActive: Bool,
        chip: (some View)?,
        subtitle: String,
        time: TimeInterval,
        timeColor: Color,
        caption: String,
        showDivider: Bool,
        trailingAction: (() -> Void)? = nil
    ) -> some View {
        HStack(spacing: 14) {
            avatar(player, isActive: isActive)
            VStack(alignment: .leading, spacing: 4) {
                Text(player.name)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(isActive ? Athletic.onSurface : Athletic.onSurface.opacity(0.75))
                if let chip {
                    chip
                } else {
                    Text(subtitle).font(.system(size: 15)).foregroundStyle(Athletic.onSurfaceVariant)
                }
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 2) {
                Text(PrototypeFormat.clock(time))
                    .font(Athletic.timer(20, weight: .medium))
                    .foregroundStyle(timeColor)
                Text(caption).font(.system(size: 11, weight: .medium)).foregroundStyle(Athletic.onSurfaceVariant)
            }
            if let trailingAction {
                Button(action: trailingAction) {
                    Image(systemName: "plus.circle.fill")
                        .font(.title2)
                        .foregroundStyle(Athletic.primary)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Put \(player.name) on the field")
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .contentShape(Rectangle())
        .onTapGesture { context.onPlayerTap(player) }
        .overlay(alignment: .bottom) {
            if showDivider { divider }
        }
    }
}

#Preview("B - Athletic Utility") {
    let _ = UserDefaults.standard.set("B", forKey: "prototype.timerVariant")
    TimerView()
        .modelContainer(makePrototypePreviewContainer())
}
