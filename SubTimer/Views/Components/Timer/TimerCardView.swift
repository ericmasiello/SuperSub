//
//  TimerCardView.swift
//  SubTimer
//
//  The Timer screen's clock card (#100): a bar filling toward the Preferred
//  Play Time, the "Elapsed Time" (or "Overtime") caption, the clock, the
//  Preferred Play Time line, and the Reset and Start/Pause buttons.
//

import SwiftUI

struct TimerCardView: View {
    // MARK: - Properties

    let currentPlayDuration: TimeInterval
    let preferredPlayTimeSeconds: Int
    let isRunning: Bool
    let onToggle: () -> Void
    let onReset: () -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private var status: PlayTimeStatus {
        PlayTimeStatus(elapsed: currentPlayDuration, preferredPlayTimeSeconds: preferredPlayTimeSeconds)
    }

    // MARK: - Body

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 16)
        VStack(spacing: 0) {
            progressBar
            VStack(spacing: 8) {
                // Overtime changes the caption as well as the color (#100).
                Text(status.isOvertime ? "Overtime" : "Elapsed Time")
                    .labelCapsStyle()
                    .foregroundStyle(status.isOvertime ? AthleticColor.error : AthleticColor.onSurfaceVariant)
                Text(TimeFormatter.format(currentPlayDuration))
                    .font(.displayTimer)
                    .foregroundStyle(status.isOvertime ? AthleticColor.error : AthleticColor.onSurface)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                preferredTimeLine
                controls
                    .padding(.top, 12)
            }
            .padding(.horizontal, 16)
            .padding(.top, 24)
            .padding(.bottom, 16)
        }
        .frame(maxWidth: .infinity)
        .background(AthleticColor.surfaceContainer)
        .clipShape(shape)
        .overlay(shape.strokeBorder(AthleticColor.outlineVariant, lineWidth: 0.5))
    }

    // MARK: - Parts

    /// Fills toward the Preferred Play Time; `error` once in Overtime.
    private var progressBar: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Rectangle()
                    .fill(AthleticColor.surfaceContainerHigh)
                Rectangle()
                    .fill(status.isOvertime ? AthleticColor.error : AthleticColor.primary)
                    .frame(width: proxy.size.width * status.progress)
            }
        }
        .frame(height: 4)
        .animation(.linear(duration: 0.3), value: status.progress)
        .accessibilityHidden(true)
    }

    @ViewBuilder
    private var preferredTimeLine: some View {
        if let text = status.displayText {
            HStack(spacing: 6) {
                Image(systemName: status.isOvertime ? "exclamationmark.triangle.fill" : "flag")
                    .accessibilityHidden(true)
                Text(text)
            }
            .font(.bodySmall)
            .foregroundStyle(status.isOvertime ? AthleticColor.error : AthleticColor.onSurfaceVariant)
        }
    }

    /// Reset and Start/Pause side by side, stacked at accessibility text sizes.
    /// Each has its own button style, not the default, so in the Timer
    /// screen's `List` row each takes its own tap instead of the row firing
    /// both.
    private var controls: some View {
        let isStacked = dynamicTypeSize.isAccessibilitySize
        let layout = isStacked ? AnyLayout(VStackLayout(spacing: 12)) : AnyLayout(HStackLayout(spacing: 12))
        return layout {
            // Side by side, Reset keeps its natural width and Start/Pause
            // takes the rest.
            Button(action: onReset) {
                Text("Reset")
                    .padding(.horizontal, isStacked ? 0 : 16)
                    .frame(maxWidth: isStacked ? .infinity : nil)
            }
            .buttonStyle(.athleticGhost)
            .fixedSize(horizontal: !isStacked, vertical: false)
            .accessibilityIdentifier("timer.reset")

            Button(action: onToggle) {
                Label(isRunning ? "Pause" : "Start", systemImage: isRunning ? "pause.fill" : "play.fill")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.athleticPrimary)
            .accessibilityIdentifier("timer.play.pause")
        }
    }
}

// MARK: - Preview

private struct TimerCardGallery: View {
    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                TimerCardView(
                    currentPlayDuration: 135, preferredPlayTimeSeconds: 180, isRunning: true,
                    onToggle: {}, onReset: {})
                TimerCardView(
                    currentPlayDuration: 60, preferredPlayTimeSeconds: 180, isRunning: false,
                    onToggle: {}, onReset: {})
                TimerCardView(
                    currentPlayDuration: 215, preferredPlayTimeSeconds: 180, isRunning: true,
                    onToggle: {}, onReset: {})
            }
            .padding()
        }
        .background(AthleticColor.surface)
    }
}

#Preview("Running, Paused, Overtime") {
    TimerCardGallery()
        .preferredColorScheme(.light)
}

#Preview("Dark") {
    TimerCardGallery()
        .preferredColorScheme(.dark)
}

#Preview("Accessibility Large") {
    TimerCardGallery()
        .dynamicTypeSize(.accessibility3)
}
