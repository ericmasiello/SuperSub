//
//  PlayerInitials.swift
//  SubTimer
//
//  What `PlayerAvatar` shows for a Player's name (#99).
//

import Foundation

enum PlayerInitials {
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
