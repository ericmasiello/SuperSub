//
//  IncomingPositionField.swift
//  SubTimer
//
//  Created by SubTimer on 12/15/26.
//

import SwiftUI

/// Optional free-text position for a player about to go Active (#92). Leaving
/// it blank is the default and opens the Stint with no position, so it never
/// adds a step. Styled as an Athletic field (#101): `labelCaps` label,
/// filled, Action Blue when focused.
struct IncomingPositionField: View {
    @Binding var text: String
    var accessibilityIdentifier = "incomingPosition.field"

    var body: some View {
        AthleticTextField(
            label: "Position", text: $text, prompt: "Optional, e.g. Goalie",
            accessibilityIdentifier: accessibilityIdentifier
        ) {
            if !text.isEmpty {
                Button {
                    text = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(AthleticColor.onSurfaceVariant)
                        .frame(minWidth: 44, minHeight: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.borderless)
                .accessibilityLabel("Clear Position")
            }
        }
        .submitLabel(.done)
    }
}

/// A `StatusChip` reading "Sub in as <position>" that subs a Bench player in
/// at their Preferred Position in one tap. `StatusChip` only labels, so the
/// button around it is what takes the tap, with a 44pt touch target.
struct PreferredPositionChip: View {
    let position: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            StatusChip(
                ManualSubstitutionCopy.suggestionTitle(position: position), systemImage: "star.fill", tone: .positive)
                .frame(minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.borderless)
        .accessibilityIdentifier("incomingPosition.suggestion")
    }
}

// MARK: - Preview

#Preview("Empty") {
    @Previewable @State var text = ""
    IncomingPositionField(text: $text)
        .padding()
        .background(AthleticColor.surface)
}

#Preview("Filled, dark") {
    @Previewable @State var text = "Striker"
    IncomingPositionField(text: $text)
        .padding()
        .background(AthleticColor.surface)
        .preferredColorScheme(.dark)
}
