//
//  DesignSystemTests.swift
//  SubTimerTests
//
//  The Athletic Utility tokens resolve, in both appearances, and the bundled
//  fonts register (#99). A font that fails to register falls back to SF
//  without any error, so this is the check that catches it.
//

@testable import SubTimer
import Testing
import UIKit

struct DesignSystemTests {
    private static let light = UITraitCollection(userInterfaceStyle: .light)
    private static let dark = UITraitCollection(userInterfaceStyle: .dark)

    private func rgb(_ name: String, _ traits: UITraitCollection) throws -> ContrastRatio.RGB {
        let color = try #require(UIColor(named: name, in: .main, compatibleWith: traits))
        var red: CGFloat = 0, green: CGFloat = 0, blue: CGFloat = 0, alpha: CGFloat = 0
        try #require(color.resolvedColor(with: traits).getRed(&red, green: &green, blue: &blue, alpha: &alpha))
        return ContrastRatio.RGB(red: Double(red), green: Double(green), blue: Double(blue))
    }

    // MARK: - Fonts

    @Test(arguments: AthleticFont.allPostScriptNames)
    func bundledFontRegisters(postScriptName: String) {
        #expect(UIFont(name: postScriptName, size: 17) != nil)
    }

    @Test func timerFontHasFixedWidthDigits() throws {
        let font = try #require(UIFont(name: AthleticFont.jetBrainsMonoBold, size: 48))
        let widths = (0...9).map { digit in
            ("\(digit)" as NSString).size(withAttributes: [.font: font]).width
        }
        #expect(Set(widths).count == 1)
    }

    // MARK: - Colors

    @Test(arguments: AthleticColor.Token.allCases)
    func tokenHasLightAndDarkAppearances(token: AthleticColor.Token) throws {
        _ = try rgb(token.rawValue, Self.light)
        _ = try rgb(token.rawValue, Self.dark)
    }

    @Test func surfacesAreDarkInDarkMode() throws {
        for name in ["surface", "surfaceContainer", "surfaceContainerHigh"] {
            #expect(try rgb(name, Self.light).luminance > 0.7)
            #expect(try rgb(name, Self.dark).luminance < 0.05)
        }
    }

    @Test(arguments: ["surface", "surfaceContainer", "surfaceContainerHigh"])
    func overtimeRedClearsAAOnSurface(surface: String) throws {
        for traits in [Self.light, Self.dark] {
            let ratio = ContrastRatio.between(try rgb("error", traits), try rgb(surface, traits))
            #expect(ratio >= ContrastRatio.aaNormalText, "error on \(surface): \(ratio)")
        }
    }

    @Test func accentColorIsPrimary() throws {
        for traits in [Self.light, Self.dark] {
            let accent = try rgb("AccentColor", traits)
            let primary = try rgb(AthleticColor.Token.primary.rawValue, traits)
            #expect(accent == primary)
        }
    }

    // MARK: - Contrast ratio

    private let black = ContrastRatio.RGB(red: 0, green: 0, blue: 0)
    private let white = ContrastRatio.RGB(red: 1, green: 1, blue: 1)

    @Test func blackOnWhiteIsTwentyOne() {
        let ratio = ContrastRatio.between(black, white)
        #expect(abs(ratio - 21) < 0.001)
    }

    @Test func identicalColorsAreOne() {
        let violet = ContrastRatio.RGB(red: 0.4, green: 0.2, blue: 0.9)
        #expect(ContrastRatio.between(violet, violet) == 1)
    }

    @Test func orderDoesNotMatter() {
        let red = ContrastRatio.RGB(red: 0.73, green: 0.1, blue: 0.1)
        let one = ContrastRatio.between(red, white)
        let other = ContrastRatio.between(white, red)
        #expect(one == other)
    }
}
