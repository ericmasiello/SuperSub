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
    /// Every token, named by its color set in the asset catalog. The
    /// properties below build their colors from these cases, so a new token
    /// joins the list the tests check.
    /// `primary` and `secondary` are stored as `brandPrimary` and
    /// `brandSecondary`: SwiftUI's own `Color.primary` and `.secondary` would
    /// clash with the asset symbols Xcode generates for those names.
    enum Token: String, CaseIterable {
        case primary = "brandPrimary"
        case onPrimary = "onPrimary"
        case primaryContainer = "primaryContainer"
        case onPrimaryContainer = "onPrimaryContainer"
        case secondary = "brandSecondary"
        case tertiaryContainer = "tertiaryContainer"
        case onTertiaryContainer = "onTertiaryContainer"
        case error = "error"
        case surface = "surface"
        case surfaceContainer = "surfaceContainer"
        case surfaceContainerHigh = "surfaceContainerHigh"
        case onSurface = "onSurface"
        case onSurfaceVariant = "onSurfaceVariant"
        case outlineVariant = "outlineVariant"
    }

    private static func named(_ token: Token) -> Color { Color(token.rawValue) }

    /// Brand green for filled actions and the app's tint.
    static let primary = named(.primary)
    static let onPrimary = named(.onPrimary)
    /// Pitch Green: Active players and "Next Up".
    static let primaryContainer = named(.primaryContainer)
    static let onPrimaryContainer = named(.onPrimaryContainer)
    /// Action Blue: secondary actions such as ghost buttons.
    static let secondary = named(.secondary)
    /// Warning Orange: "Next Out" and Overtime chips.
    static let tertiaryContainer = named(.tertiaryContainer)
    static let onTertiaryContainer = named(.onTertiaryContainer)
    /// Overtime red. Clears WCAG AA contrast on every surface in both modes.
    static let error = named(.error)
    static let surface = named(.surface)
    static let surfaceContainer = named(.surfaceContainer)
    static let surfaceContainerHigh = named(.surfaceContainerHigh)
    static let onSurface = named(.onSurface)
    static let onSurfaceVariant = named(.onSurfaceVariant)
    static let outlineVariant = named(.outlineVariant)
}
