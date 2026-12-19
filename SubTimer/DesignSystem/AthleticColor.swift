//
//  AthleticColor.swift
//  SubTimer
//
//  The Athletic Utility color tokens (#98, #99). Each one names a color set in
//  DesignSystem.xcassets with a light and a dark appearance. The catalog and
//  this file belong to both the SubTimer and ActiveBench targets.
//

import SwiftUI

/// Semantic colors from the Athletic Utility design system: a Material 3
/// "fidelity" scheme seeded from Pitch Green `#2ED158`.
enum AthleticColor {
    /// The asset catalog names of every token, for tests that resolve them.
    static let tokenNames = [
        "primary", "onPrimary", "primaryContainer", "onPrimaryContainer",
        "secondary",
        "tertiaryContainer", "onTertiaryContainer",
        "error",
        "surface", "surfaceContainer", "surfaceContainerHigh",
        "onSurface", "onSurfaceVariant", "outlineVariant"
    ]

    /// Brand green for filled actions and the app's tint.
    static let primary = Color("primary")
    static let onPrimary = Color("onPrimary")
    /// Pitch Green: Active players and "Next Up".
    static let primaryContainer = Color("primaryContainer")
    static let onPrimaryContainer = Color("onPrimaryContainer")
    /// Action Blue: secondary actions such as ghost buttons.
    static let secondary = Color("secondary")
    /// Warning Orange: "Next Out" and Overtime chips.
    static let tertiaryContainer = Color("tertiaryContainer")
    static let onTertiaryContainer = Color("onTertiaryContainer")
    /// Overtime red. Clears WCAG AA contrast on every surface in both modes.
    static let error = Color("error")
    static let surface = Color("surface")
    static let surfaceContainer = Color("surfaceContainer")
    static let surfaceContainerHigh = Color("surfaceContainerHigh")
    static let onSurface = Color("onSurface")
    static let onSurfaceVariant = Color("onSurfaceVariant")
    static let outlineVariant = Color("outlineVariant")
}
