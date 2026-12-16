//
//  IncomingPositionField.swift
//  SubTimer
//
//  Created by SubTimer on 12/15/26.
//

import SwiftUI

/// Optional free-text position for a player about to go Active (#92). Leaving
/// it blank is the default and opens the Stint with no position, so it never
/// adds a step. A Preferred Position, when given, is only offered as a chip:
/// tapping it fills the field, nothing applies it automatically.
struct IncomingPositionField: View {
    @Binding var text: String
    /// The player's Preferred Position on the current Team, if any.
    var suggestion: String?
    var accessibilityIdentifier = "incomingPosition.field"

    var body: some View {
        HStack {
            TextField("Position", text: $text, prompt: Text("Optional, e.g. Goalie"))
                .textInputAutocapitalization(.words)
                .submitLabel(.done)
                .accessibilityIdentifier(accessibilityIdentifier)
            if !text.isEmpty {
                Button {
                    text = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.borderless)
                .accessibilityLabel("Clear Position")
            } else if let suggestion {
                PreferredPositionChip(position: suggestion) {
                    text = suggestion
                }
                .accessibilityLabel("Use Preferred Position \(suggestion)")
            }
        }
    }
}

/// Capsule button offering a Preferred Position as a one-tap suggestion.
struct PreferredPositionChip: View {
    let position: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Label(position, systemImage: "star")
                .font(.caption)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(.tint.opacity(0.15), in: Capsule())
        }
        .buttonStyle(.borderless)
        .accessibilityIdentifier("incomingPosition.suggestion")
    }
}

// MARK: - Preview

#Preview("Empty, with suggestion") {
    @Previewable @State var text = ""
    List {
        IncomingPositionField(text: $text, suggestion: "Defender")
    }
}

#Preview("Empty, no suggestion") {
    @Previewable @State var text = ""
    List {
        IncomingPositionField(text: $text)
    }
}
