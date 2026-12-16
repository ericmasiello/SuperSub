//
//  PlayerActionsSheetView.swift
//  SubTimer
//
//  Created by SubTimer on 2/13/26.
//

import SwiftUI

/// Component for the player actions sheet showing available actions based on player status
struct PlayerActionsSheetView: View {
    // MARK: - Properties

    let player: Player
    let status: RotationBucket
    let currentPlayDuration: TimeInterval
    let totalPlayTime: TimeInterval
    let canActivate: Bool
    let onSubstituteOut: () -> Void
    let onActivatePlayer: () -> Void
    let onMarkTemporarilyOut: () -> Void
    let onReturnToBench: () -> Void
    let onClose: () -> Void
    /// The position on an Active player's current Stint, prefilling the
    /// Position field. Ignored for other statuses.
    var currentPosition: String?
    /// Called with the field's raw text on every edit; the receiver
    /// normalizes it (blank clears the position).
    var onSetPosition: (String?) -> Void = { _ in }

    // MARK: - Body

    var body: some View {
        NavigationStack {
            List {
                // Actions section based on player status
                Section {
                    if status == .active {
                        activePlayerActions
                    } else if status == .benched {
                        benchedPlayerActions
                    } else if status == .temporarilyOut {
                        temporarilyOutPlayerActions
                    }
                }

                if status == .active {
                    Section("Position") {
                        PositionField(initialPosition: currentPosition, onChange: onSetPosition)
                    }
                }

                // Stats section (always shown)
                statsSection
            }
            .navigationTitle(player.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") {
                        onClose()
                    }
                }
            }
        }
    }

    // MARK: - Action Views

    @ViewBuilder
    private var activePlayerActions: some View {
        Button {
            onSubstituteOut()
        } label: {
            Label("Substitute Out", systemImage: "arrow.down.circle")
        }

        Button(role: .destructive) {
            onMarkTemporarilyOut()
        } label: {
            Label("Mark Temporarily Out", systemImage: "exclamationmark.triangle")
        }
    }

    @ViewBuilder
    private var benchedPlayerActions: some View {
        if canActivate {
            Button {
                onActivatePlayer()
            } label: {
                Label("Activate Player", systemImage: "arrow.up.circle")
            }
        }

        Button(role: .destructive) {
            onMarkTemporarilyOut()
        } label: {
            Label("Mark Temporarily Out", systemImage: "exclamationmark.triangle")
        }
    }

    private var temporarilyOutPlayerActions: some View {
        Button {
            onReturnToBench()
        } label: {
            Label("Return to Bench", systemImage: "arrow.counterclockwise")
        }
    }

    // MARK: - Stats Section

    private var statsSection: some View {
        Section {
            HStack {
                Text("Current Play Duration")
                Spacer()
                Text(TimeFormatter.format(currentPlayDuration))
                    .foregroundStyle(.secondary)
            }

            HStack {
                Text("Total Play Time")
                Spacer()
                Text(TimeFormatter.format(totalPlayTime))
                    .foregroundStyle(.secondary)
            }
        }
    }
}

// MARK: - Position Field

/// Free-text Position field, kept separate so its editing state can be
/// seeded from `initialPosition` once rather than reset on every re-render.
private struct PositionField: View {
    let onChange: (String?) -> Void
    @State private var text: String

    init(initialPosition: String?, onChange: @escaping (String?) -> Void) {
        self.onChange = onChange
        _text = State(initialValue: initialPosition ?? "")
    }

    var body: some View {
        HStack {
            TextField("Position", text: $text, prompt: Text("e.g. Goalie"))
                .textInputAutocapitalization(.words)
                .submitLabel(.done)
                .accessibilityIdentifier("player.actions.position")
            if !text.isEmpty {
                Button {
                    text = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.borderless)
                .accessibilityLabel("Clear Position")
            }
        }
        .onChange(of: text) { _, newValue in
            onChange(newValue)
        }
    }
}

// MARK: - Preview

#Preview("Active Player") {
    PlayerActionsSheetView(
        player: Player(name: "Alice"),
        status: .active,
        currentPlayDuration: 120, // 2 minutes
        totalPlayTime: 600, // 10 minutes
        canActivate: true,
        onSubstituteOut: { print("Substitute out") },
        onActivatePlayer: { print("Activate") },
        onMarkTemporarilyOut: { print("Mark temporarily out") },
        onReturnToBench: { print("Return to bench") },
        onClose: { print("Close") },
        currentPosition: "Goalie",
        onSetPosition: { print("Set position: \($0 ?? "nil")") }
    )
}

#Preview("Benched Player - Can Activate") {
    PlayerActionsSheetView(
        player: Player(name: "Bob"),
        status: .benched,
        currentPlayDuration: 0,
        totalPlayTime: 450, // 7.5 minutes
        canActivate: true,
        onSubstituteOut: { print("Substitute out") },
        onActivatePlayer: { print("Activate") },
        onMarkTemporarilyOut: { print("Mark temporarily out") },
        onReturnToBench: { print("Return to bench") },
        onClose: { print("Close") }
    )
}

#Preview("Benched Player - Cannot Activate") {
    PlayerActionsSheetView(
        player: Player(name: "Charlie"),
        status: .benched,
        currentPlayDuration: 0,
        totalPlayTime: 300, // 5 minutes
        canActivate: false,
        onSubstituteOut: { print("Substitute out") },
        onActivatePlayer: { print("Activate") },
        onMarkTemporarilyOut: { print("Mark temporarily out") },
        onReturnToBench: { print("Return to bench") },
        onClose: { print("Close") }
    )
}

#Preview("Temporarily Out Player") {
    PlayerActionsSheetView(
        player: Player(name: "Diana"),
        status: .temporarilyOut,
        currentPlayDuration: 0,
        totalPlayTime: 800, // 13.3 minutes
        canActivate: false,
        onSubstituteOut: { print("Substitute out") },
        onActivatePlayer: { print("Activate") },
        onMarkTemporarilyOut: { print("Mark temporarily out") },
        onReturnToBench: { print("Return to bench") },
        onClose: { print("Close") }
    )
}

#Preview("Player with No Play Time") {
    PlayerActionsSheetView(
        player: Player(name: "Eve"),
        status: .benched,
        currentPlayDuration: 0,
        totalPlayTime: 0,
        canActivate: true,
        onSubstituteOut: { print("Substitute out") },
        onActivatePlayer: { print("Activate") },
        onMarkTemporarilyOut: { print("Mark temporarily out") },
        onReturnToBench: { print("Return to bench") },
        onClose: { print("Close") }
    )
}
