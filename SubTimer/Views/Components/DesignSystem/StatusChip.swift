//
//  StatusChip.swift
//  SubTimer
//
//  Athletic Utility (#99): a fully rounded status pill such as "Next out" or
//  "On field". It labels; it isn't a control.
//

import SwiftUI

struct StatusChip: View {
    enum Tone {
        /// Warning Orange: "Next out", Overtime.
        case warning
        /// Pitch Green: "On field", "Next up".
        case positive

        var background: Color {
            switch self {
            case .warning: AthleticColor.tertiaryContainer
            case .positive: AthleticColor.primaryContainer
            }
        }

        var foreground: Color {
            switch self {
            case .warning: AthleticColor.onTertiaryContainer
            case .positive: AthleticColor.onPrimaryContainer
            }
        }
    }

    let text: String
    var systemImage: String?
    let tone: Tone

    init(_ text: String, systemImage: String? = nil, tone: Tone) {
        self.text = text
        self.systemImage = systemImage
        self.tone = tone
    }

    var body: some View {
        HStack(spacing: 4) {
            if let systemImage {
                Image(systemName: systemImage)
                    .font(.labelCaps)
                    .accessibilityHidden(true)
            }
            Text(text)
                .labelCapsStyle()
                .lineLimit(1)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 4)
        .foregroundStyle(tone.foreground)
        .background(tone.background, in: Capsule())
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Preview

private struct StatusChipGallery: View {
    var body: some View {
        VStack(spacing: 12) {
            StatusChip("Next out", systemImage: "arrow.down.circle.fill", tone: .warning)
            StatusChip("Overtime", tone: .warning)
            StatusChip("On field", systemImage: "figure.run", tone: .positive)
            StatusChip("Next up", tone: .positive)
        }
        .padding()
        .background(AthleticColor.surface)
    }
}

#Preview("Light") {
    StatusChipGallery()
        .preferredColorScheme(.light)
}

#Preview("Dark") {
    StatusChipGallery()
        .preferredColorScheme(.dark)
}
