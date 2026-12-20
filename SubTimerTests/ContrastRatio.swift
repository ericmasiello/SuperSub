//
//  ContrastRatio.swift
//  SubTimerTests
//
//  WCAG 2 contrast between two sRGB colors (#99): Overtime red has to reach
//  AA (4.5:1) on the surfaces it sits on, in light and dark mode. Only
//  DesignSystemTests uses it, so it lives in the test target.
//

import Foundation

enum ContrastRatio {
    /// An sRGB color, each component 0...1.
    struct RGB: Equatable {
        let red: Double
        let green: Double
        let blue: Double

        /// WCAG relative luminance: 0 for black, 1 for white.
        var luminance: Double {
            0.2126 * Self.linear(red) + 0.7152 * Self.linear(green) + 0.0722 * Self.linear(blue)
        }

        private static func linear(_ component: Double) -> Double {
            component <= 0.04045 ? component / 12.92 : pow((component + 0.055) / 1.055, 2.4)
        }
    }

    /// WCAG AA's minimum for normal-size text.
    static let aaNormalText = 4.5

    /// The contrast ratio of two colors, from 1 (identical) to 21 (black on
    /// white). The order doesn't matter.
    static func between(_ first: RGB, _ second: RGB) -> Double {
        let lighter = max(first.luminance, second.luminance)
        let darker = min(first.luminance, second.luminance)
        return (lighter + 0.05) / (darker + 0.05)
    }
}
