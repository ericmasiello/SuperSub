//
//  AthleticButtonStyles.swift
//  SubTimer
//
//  Athletic Utility (#99) button styles: 8pt corners and at least a 44pt
//  touch target. `.buttonStyle(.athleticPrimary)`, `.athleticGhost` or
//  `.athleticDestructive`.
//

import SwiftUI

private enum AthleticButtonMetrics {
    static let cornerRadius: CGFloat = 8
    static let minHeight: CGFloat = 44
}

/// The shared shape of every Athletic button; the styles differ in color.
private struct AthleticButtonLabel: View {
    let configuration: ButtonStyleConfiguration
    let fill: Color
    let foreground: Color
    var outline: Color?

    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: AthleticButtonMetrics.cornerRadius)
        configuration.label
            .font(.custom(AthleticFont.interSemiBold, size: 17, relativeTo: .body))
            .foregroundStyle(foreground)
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .frame(minHeight: AthleticButtonMetrics.minHeight)
            .background(fill, in: shape)
            .overlay {
                if let outline {
                    shape.strokeBorder(outline, lineWidth: 1.5)
                }
            }
            .contentShape(shape)
            .opacity(isEnabled ? (configuration.isPressed ? 0.75 : 1) : 0.4)
    }
}

/// Filled `primary`: the screen's main action.
struct AthleticPrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        AthleticButtonLabel(
            configuration: configuration, fill: AthleticColor.primary, foreground: AthleticColor.onPrimary)
    }
}

/// An Action Blue outline on a clear background: secondary actions.
struct AthleticGhostButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        AthleticButtonLabel(
            configuration: configuration, fill: .clear, foreground: AthleticColor.secondary,
            outline: AthleticColor.secondary)
    }
}

/// Filled `error`: actions that discard something.
struct AthleticDestructiveButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        AthleticButtonLabel(
            configuration: configuration, fill: AthleticColor.error, foreground: AthleticColor.surface)
    }
}

extension ButtonStyle where Self == AthleticPrimaryButtonStyle {
    static var athleticPrimary: AthleticPrimaryButtonStyle { AthleticPrimaryButtonStyle() }
}

extension ButtonStyle where Self == AthleticGhostButtonStyle {
    static var athleticGhost: AthleticGhostButtonStyle { AthleticGhostButtonStyle() }
}

extension ButtonStyle where Self == AthleticDestructiveButtonStyle {
    static var athleticDestructive: AthleticDestructiveButtonStyle { AthleticDestructiveButtonStyle() }
}

// MARK: - Preview

private struct AthleticButtonGallery: View {
    var body: some View {
        VStack(spacing: 12) {
            Button("Substitute", systemImage: "arrow.left.arrow.right") {}
                .buttonStyle(.athleticPrimary)
            Button("Reorder") {}
                .buttonStyle(.athleticGhost)
            Button("End Game") {}
                .buttonStyle(.athleticDestructive)
            Button("Disabled") {}
                .buttonStyle(.athleticPrimary)
                .disabled(true)
        }
        .padding()
        .background(AthleticColor.surface)
    }
}

#Preview("Light") {
    AthleticButtonGallery()
        .preferredColorScheme(.light)
}

#Preview("Dark") {
    AthleticButtonGallery()
        .preferredColorScheme(.dark)
}
