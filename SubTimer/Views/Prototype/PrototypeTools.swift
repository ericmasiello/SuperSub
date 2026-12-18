//
//  PrototypeTools.swift
//  SubTimer
//
//  PROTOTYPE — throwaway. Lives on the `agent/issue-41-*` prototype branch
//  only, to try reorder ideas for the Timer screen before rewriting #41's
//  requirements. Never merge this to main.
//

import SwiftData
import SwiftUI

// The types compile in every build; only Debug builds show them (the call
// sites are behind `#if DEBUG`).

// MARK: - Sample Team

/// Debug-only Settings section: fill the Current Team's Roster in one tap.
struct PrototypeSettingsSection: View {
    @Environment(\.modelContext) private var modelContext
    let team: Team

    private static let samplePlayers: [(name: String, position: String?)] = [
        ("Avery Park", "Goalkeeper"), ("Blake Chen", "Defender"), ("Casey Ruiz", "Defender"),
        ("Devon Ali", "Defender"), ("Emerson Kim", "Midfielder"), ("Finley Ortiz", "Midfielder"),
        ("Gray Novak", "Midfielder"), ("Harper Diaz", "Forward"), ("Indy Rossi", "Forward"),
        ("Jordan Lee", nil), ("Kai Mensah", nil), ("Logan Patel", nil),
        ("Morgan Silva", nil), ("Nico Brandt", nil)
    ]

    private var teamManager: TeamManager { TeamManager(context: modelContext) }

    var body: some View {
        Section {
            Button("Add \(Self.samplePlayers.count) Sample Players", systemImage: "person.3.fill") {
                addSamplePlayers()
            }
            Button("Remove All Players", systemImage: "person.3.slash", role: .destructive) {
                removeAllPlayers()
            }
        } header: {
            Text("Prototype")
        } footer: {
            Text("Debug builds only. New Roster players join the open Game's Bench.")
        }
    }

    private func addSamplePlayers() {
        for sample in Self.samplePlayers {
            let player = Player(name: sample.name)
            modelContext.insert(player)
            if let membership = try? teamManager.addToRoster(player: player, team: team) {
                teamManager.updatePreferredPosition(membership, position: sample.position)
            }
        }
    }

    private func removeAllPlayers() {
        for player in teamManager.rosterPlayers(for: team) {
            try? teamManager.removeFromRoster(player: player, team: team)
        }
    }
}

// MARK: - Variants

/// One axis of the prototype, cycled by its own `PrototypeSwitcher`.
protocol PrototypeVariant: CaseIterable, Equatable where AllCases == [Self] {
    var key: String { get }
    var title: String { get }
}

enum ReorderVariant: String, PrototypeVariant {
    case alwaysHandles = "alwaysHandles"
    case longPress = "longPress"
    case reorderMode = "reorderMode"
    case longPressAndMode = "longPressAndMode"

    var key: String {
        switch self {
        case .alwaysHandles: "A"
        case .longPress: "B"
        case .reorderMode: "C"
        case .longPressAndMode: "D"
        }
    }

    /// Whether the toolbar shows the Reorder/Done button.
    var hasReorderButton: Bool {
        self == .reorderMode || self == .longPressAndMode
    }

    var title: String {
        switch self {
        case .alwaysHandles: "Handles always (current)"
        case .longPress: "Long-press to drag"
        case .reorderMode: "Reorder mode"
        case .longPressAndMode: "Long-press + Reorder mode"
        }
    }
}

/// Where the compact timer goes once the full timer scrolls away. The current
/// `safeAreaInset` changes the List's top inset when it comes and goes, which
/// is the suspect in the double bounce after a fast fling to the top.
enum TimerBarVariant: String, PrototypeVariant {
    case safeAreaInset = "safeAreaInset"
    case insetInlineTitle = "insetInlineTitle"
    case overlay = "overlay"
    case toolbar = "toolbar"
    case titleCrossfade = "titleCrossfade"

    var key: String {
        switch self {
        case .safeAreaInset: "1"
        case .insetInlineTitle: "2"
        case .overlay: "3"
        case .toolbar: "4"
        case .titleCrossfade: "5"
        }
    }

    var title: String {
        switch self {
        case .safeAreaInset: "Bar as inset (current)"
        case .insetInlineTitle: "Inset + small title"
        case .overlay: "Bar floats over list"
        case .toolbar: "Time in nav bar"
        case .titleCrossfade: "Time fades over title"
        }
    }
}

/// How a player row offers its actions. Swipe actions only fire outside edit
/// mode (ADR-0016), which reorder variant D now allows.
enum RowActionVariant: String, PrototypeVariant {
    case moreButton = "moreButton"
    case swipe = "swipe"

    var key: String {
        switch self {
        case .moreButton: "X"
        case .swipe: "Y"
        }
    }

    var title: String {
        switch self {
        case .moreButton: "\"…\" button (current)"
        case .swipe: "Swipe actions"
        }
    }
}

/// The swipe actions for one player row (variant Y). A short swipe reveals the
/// buttons; a full swipe fires the first one, Temporarily Out. With no
/// actions it leaves the row alone.
struct PrototypeRowSwipe: ViewModifier {
    var onSubOut: (() -> Void)?
    var onTemporarilyOut: (() -> Void)?
    /// Opens the player actions sheet, which the "…" button used to, for
    /// what the swipe doesn't cover (position, Return to Bench).
    var onTap: (() -> Void)?

    func body(content: Content) -> some View {
        if onTemporarilyOut == nil, onSubOut == nil {
            content
        } else {
            content
                .contentShape(Rectangle())
                .onTapGesture { onTap?() }
                .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                    if let onTemporarilyOut {
                        Button("Out", systemImage: "bandage", action: onTemporarilyOut)
                            .tint(.gray)
                    }
                    if let onSubOut {
                        Button("Sub Out", systemImage: "arrow.left.arrow.right", action: onSubOut)
                            .tint(.appOrange)
                    }
                }
        }
    }
}

/// Floating pill to flip between variants. Visually distinct on purpose: it is
/// not part of the design being judged.
struct PrototypeSwitcher<Variant: PrototypeVariant>: View {
    @Binding var variant: Variant

    var body: some View {
        HStack(spacing: 12) {
            Button("Previous variant", systemImage: "chevron.left") { step(-1) }
            Text("\(variant.key) · \(variant.title)")
                .font(.caption.monospaced().bold())
                .lineLimit(1)
            Button("Next variant", systemImage: "chevron.right") { step(1) }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .foregroundStyle(.white)
        .background(Capsule().fill(Color.black.opacity(0.85)))
        .overlay(Capsule().stroke(Color.yellow, lineWidth: 1.5))
        .buttonStyle(.plain)
        .labelStyle(.iconOnly)
    }

    private func step(_ delta: Int) {
        let all = Variant.allCases
        let index = all.firstIndex(of: variant) ?? 0
        withAnimation { variant = all[(index + delta + all.count) % all.count] }
    }
}
