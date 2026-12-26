//
//  PlayerInitials.swift
//  SubTimer
//
//  What `PlayerAvatar` and the Live Activity show for a Player's name
//  (#99, #104). Also compiled into the ActiveBench widget target, so it
//  depends only on Foundation and is `nonisolated`.
//

import Foundation

nonisolated enum PlayerInitials {
    /// The first character of the first and last words of `name`, uppercased:
    /// "Ava" is "A", "Mia Rose Lopez" is "ML". Characters are grapheme
    /// clusters, so an emoji (even a multi-scalar one) stays whole. A blank
    /// name has no initials.
    static func from(_ name: String) -> String {
        let words = name.split(whereSeparator: \.isWhitespace)
        guard let first = words.first?.first else { return "" }
        guard words.count > 1, let last = words.last?.first else {
            return first.uppercased()
        }
        return first.uppercased() + last.uppercased()
    }
}
