//
//  TimerReadout.swift
//  SubTimer
//
//  Athletic Utility (#99): a time value in JetBrains Mono with a small caps
//  caption beneath it ("STINT", "TOTAL", ...).
//

import SwiftUI

struct TimerReadout: View {
    /// The formatted time, e.g. from `TimeFormatter`.
    let value: String
    let caption: String
    /// `error` for an Overtime clock.
    var color: Color = AthleticColor.onSurface
    /// `.timerMedium` for a row, `.displayTimer` for the main clock.
    var font: Font = .timerMedium
    /// What VoiceOver says for `value`, e.g. "2 minutes 15 seconds" from
    /// `SpokenDuration`, read as "Stint: 2 minutes 15 seconds". Without it
    /// VoiceOver reads `value` as written.
    var spokenValue: String?

    var body: some View {
        VStack(spacing: 2) {
            Text(value)
                .font(font)
                .foregroundStyle(color)
                // Shrink rather than truncate at the largest Dynamic Type sizes.
                .lineLimit(1)
                .minimumScaleFactor(0.5)
            Text(caption)
                .labelCapsStyle()
                .foregroundStyle(AthleticColor.onSurfaceVariant)
                .lineLimit(1)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(spokenValue.map { "\(caption): \($0)" } ?? "\(value), \(caption)")
    }
}

// MARK: - Preview

private struct TimerReadoutGallery: View {
    var body: some View {
        VStack(spacing: 24) {
            TimerReadout(value: "12:48", caption: "Total", font: .displayTimer)
            HStack(spacing: 32) {
                TimerReadout(value: "2:05", caption: "Stint")
                TimerReadout(value: "3:42", caption: "Stint", color: AthleticColor.error)
                TimerReadout(value: "1:11:08", caption: "Total")
            }
        }
        .padding()
        .background(AthleticColor.surface)
    }
}

#Preview("Light") {
    TimerReadoutGallery()
        .preferredColorScheme(.light)
}

#Preview("Dark") {
    TimerReadoutGallery()
        .preferredColorScheme(.dark)
}

#Preview("Accessibility Large") {
    TimerReadoutGallery()
        .dynamicTypeSize(.accessibility3)
}
