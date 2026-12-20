//
//  AthleticFont.swift
//  SubTimer
//
//  The Athletic Utility type scale (#98, #99). The fonts are bundled in
//  DesignSystem/Fonts/ and listed under UIAppFonts in both the SubTimer and
//  ActiveBench Info.plists; a widget extension registers its own fonts.
//

import SwiftUI

/// PostScript names of the bundled fonts: only the weights the type scale uses.
enum AthleticFont {
    static let plusJakartaSansExtraBold = "PlusJakartaSans-ExtraBold"
    static let plusJakartaSansBold = "PlusJakartaSans-Bold"
    static let interRegular = "Inter-Regular"
    static let interSemiBold = "Inter-SemiBold"
    static let jetBrainsMonoBold = "JetBrainsMono-Bold"
    static let jetBrainsMonoMedium = "JetBrainsMono-Medium"

    static let allPostScriptNames = [
        plusJakartaSansExtraBold, plusJakartaSansBold,
        interRegular, interSemiBold,
        jetBrainsMonoBold, jetBrainsMonoMedium
    ]

    /// `labelCaps` tracking: +0.05em at 12pt.
    static let labelCapsTracking: CGFloat = 0.6
}

/// The semantic type styles. Each is relative to a system text style, so it
/// scales with Dynamic Type.
extension Font {
    /// Plus Jakarta Sans 34/800: screen headlines.
    static let headlineLarge = Font.custom(AthleticFont.plusJakartaSansExtraBold, size: 34, relativeTo: .largeTitle)
    /// Plus Jakarta Sans 22/700: section and sheet headlines.
    static let headlineMedium = Font.custom(AthleticFont.plusJakartaSansBold, size: 22, relativeTo: .title2)
    /// Inter 17/400: body text and player names.
    static let bodyLarge = Font.custom(AthleticFont.interRegular, size: 17, relativeTo: .body)
    /// Inter 17/600: button labels and avatar initials.
    static let bodyLargeEmphasized = Font.custom(AthleticFont.interSemiBold, size: 17, relativeTo: .body)
    /// Inter 15/400: secondary body text.
    static let bodySmall = Font.custom(AthleticFont.interRegular, size: 15, relativeTo: .subheadline)
    /// Inter 12/600. Use `.labelCapsStyle()` for its uppercase and tracking.
    static let labelCaps = Font.custom(AthleticFont.interSemiBold, size: 12, relativeTo: .caption)
    /// JetBrains Mono 48/700: the main clock. Digits are fixed-width.
    static let displayTimer = Font.custom(AthleticFont.jetBrainsMonoBold, size: 48, relativeTo: .largeTitle)
        .monospacedDigit()
    /// JetBrains Mono 18/500: per-player times. Digits are fixed-width.
    static let timerMedium = Font.custom(AthleticFont.jetBrainsMonoMedium, size: 18, relativeTo: .body)
        .monospacedDigit()
}

extension View {
    /// `labelCaps` with its uppercase text and +0.05em tracking.
    func labelCapsStyle() -> some View {
        font(.labelCaps)
            .tracking(AthleticFont.labelCapsTracking)
            .textCase(.uppercase)
    }
}
