//
//  TimerPrototypeSwitcher.swift
//  SubTimer
//
//  PROTOTYPE - throwaway code, lives on the `prototype/stitch-redesign`
//  branch only. Do not merge to main.
//
//  Question: what should the Timer screen look like, given the Stitch
//  project "SubTimer: Pro Sports Rotation"
//  (https://stitch.withgoogle.com/projects/16477975308049186150)?
//
//  Plan: three variants of the Timer screen on the existing Timer tab,
//  switchable from a floating bar at the bottom of the screen:
//    A - Current: the shipping UI, untouched.
//    B - Athletic Utility: Stitch "Timer Dashboard" (pro theme).
//    C - Youth Sports: Stitch "Timer Dashboard (Youth Sports Theme)".
//  The selection persists in UserDefaults (`prototype.timerVariant`), so it
//  survives relaunches and can be forced from Xcode's scheme with the launch
//  argument `-prototype.timerVariant B`.
//
//  Reference screenshots/HTML exported from Stitch: docs/prototypes/stitch/
//

// Throwaway prototype code: lint rules are deliberately not enforced here.
// swiftlint:disable all

import SwiftData
import SwiftUI

enum TimerPrototypeVariant: String, CaseIterable, Identifiable {
    case current = "A"
    case athletic = "B"
    case youth = "C"

    var id: String { rawValue }

    var name: String {
        switch self {
        case .current: "Current"
        case .athletic: "Athletic Utility"
        case .youth: "Youth Sports"
        }
    }

    /// The variant to render. Release builds and UI-test launches always get
    /// the shipping UI, so a stray merge of this branch can't change either.
    static func resolved(from rawValue: String) -> TimerPrototypeVariant {
        #if DEBUG
        guard !CommandLine.arguments.contains("--uitesting") else { return .current }
        return TimerPrototypeVariant(rawValue: rawValue) ?? .current
        #else
        return .current
        #endif
    }

    static var isSwitcherEnabled: Bool {
        #if DEBUG
        !CommandLine.arguments.contains("--uitesting")
        #else
        false
        #endif
    }
}

/// Everything a prototype variant needs from `TimerView`: the resolved data
/// plus the real action handlers, so variants only differ in rendering.
struct TimerPrototypeContext {
    let activePlayers: [Player]
    let benchedPlayers: [Player]
    let temporarilyOutPlayers: [Player]
    let maxActiveCount: Int
    let preferredPlayTimeSeconds: Int
    let elapsedTime: TimeInterval
    let isRunning: Bool
    let canSubstitute: Bool
    let currentPlayDuration: (Player) -> TimeInterval
    let totalPlayTime: (Player) -> TimeInterval
    let onToggle: () -> Void
    let onReset: () -> Void
    let onSubstitute: () -> Void
    let onPlayerTap: (Player) -> Void
    let onSwapOut: (Player) -> Void
    let onActivate: (Player) -> Void
    let onReturnToBench: (Player) -> Void

    var canActivate: Bool { activePlayers.count < maxActiveCount }
    var preferred: TimeInterval { TimeInterval(preferredPlayTimeSeconds) }
    var isOvertime: Bool { preferredPlayTimeSeconds > 0 && elapsedTime > preferred }
}

/// Floating pill that cycles through the variants. Deliberately styled as a
/// dark debug control so it doesn't read as part of any design.
struct TimerPrototypeSwitcherBar: View {
    @Binding var variantRawValue: String

    private var current: TimerPrototypeVariant { TimerPrototypeVariant.resolved(from: variantRawValue) }

    var body: some View {
        HStack(spacing: 4) {
            arrow("chevron.left", offset: -1)
            Text("\(current.rawValue) (\(current.name))")
                .font(.caption.weight(.semibold).monospaced())
                .frame(minWidth: 150)
                .contentTransition(.numericText())
            arrow("chevron.right", offset: 1)
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 6)
        .padding(.vertical, 4)
        .background(Capsule().fill(Color.black.opacity(0.85)))
        .overlay(Capsule().strokeBorder(Color.yellow, lineWidth: 1.5))
        .shadow(color: .black.opacity(0.3), radius: 8, y: 4)
        .frame(maxWidth: .infinity)
        .padding(.vertical, 6)
        .gesture(
            DragGesture(minimumDistance: 30).onEnded { value in
                cycle(value.translation.width < 0 ? 1 : -1)
            }
        )
        .accessibilityIdentifier("prototype.switcher")
    }

    private func arrow(_ systemName: String, offset: Int) -> some View {
        Button {
            cycle(offset)
        } label: {
            Image(systemName: systemName)
                .font(.caption.bold())
                .frame(width: 32, height: 28)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func cycle(_ offset: Int) {
        let all = TimerPrototypeVariant.allCases
        let index = all.firstIndex(of: current) ?? 0
        let next = all[(index + offset + all.count) % all.count]
        withAnimation(.snappy) { variantRawValue = next.rawValue }
        UISelectionFeedbackGenerator().selectionChanged()
    }
}

// MARK: - Shared helpers

enum PrototypeFormat {
    /// "02:15" style - zero-padded minutes, as both Stitch designs show.
    static func clock(_ interval: TimeInterval) -> String {
        let total = Int(abs(interval))
        let hours = total / 3600
        let minutes = (total % 3600) / 60
        let seconds = total % 60
        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, seconds)
        }
        return String(format: "%02d:%02d", minutes, seconds)
    }

    static func initials(_ name: String) -> String {
        let parts = name.split(separator: " ")
        if parts.count >= 2, let first = parts.first?.first, let last = parts.last?.first {
            return "\(first)\(last)".uppercased()
        }
        return String(name.prefix(2)).uppercased()
    }
}

extension Color {
    init(prototypeHex hex: UInt32) {
        self.init(
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255
        )
    }
}

/// Seeds the `--prototype-demo` launch: 4 on the field (one about to hit the
/// 3:00 Preferred Play Time), 3 on the bench, 1 temporarily out.
func seedPrototypeDemo(in container: ModelContainer) {
    let context = ModelContext(container)
    let config = AppConfiguration()
    config.activePlayersCount = 4
    config.preferredPlayTimeSeconds = 180
    context.insert(config)

    let roster: [(String, PlayerStatus, TimeInterval, TimeInterval)] = [
        ("Alice Lee", .active, 165, 510),
        ("Bob Ortiz", .active, 135, 420),
        ("Charlie Hu", .active, 105, 300),
        ("Dana Kim", .active, 40, 610),
        ("Eve Park", .benched, 0, 730),
        ("Frank Diaz", .benched, 0, 345),
        ("Grace Wu", .benched, 0, 0),
        ("Hana Sato", .temporarilyOut, 0, 255)
    ]
    for (index, entry) in roster.enumerated() {
        let player = Player(name: entry.0, sortOrder: index)
        player.status = entry.1
        player.currentPlayDuration = entry.2
        player.totalPlayTime = entry.3
        player.activatedAtDate = Date().addingTimeInterval(-entry.2)
        context.insert(player)
    }
    try? context.save()
}

/// Seeds a realistic roster for the variant previews.
@MainActor
func makePrototypePreviewContainer() -> ModelContainer {
    let models: [any PersistentModel.Type] = [
        Player.self, AppConfiguration.self, Session.self, OrderManager.self,
        Team.self, RosterMembership.self, Game.self, Stint.self
    ]
    // swiftlint:disable:next force_try
    let container = try! ModelContainer(
        for: Schema(models),
        configurations: ModelConfiguration(isStoredInMemoryOnly: true)
    )
    let context = container.mainContext
    let config = AppConfiguration()
    config.activePlayersCount = 4
    config.preferredPlayTimeSeconds = 180
    context.insert(config)

    let names = ["Alice Lee", "Bob Ortiz", "Charlie Hu", "Dana Kim", "Eve Park", "Frank Diaz", "Grace Wu"]
    for (index, name) in names.enumerated() {
        let player = Player(name: name, sortOrder: index)
        player.status = index < 4 ? .active : (index == 6 ? .temporarilyOut : .benched)
        context.insert(player)
    }
    return container
}
