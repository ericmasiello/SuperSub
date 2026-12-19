//
//  CardRowPosition.swift
//  SubTimer
//
//  Where a row sits in an Athletic Utility grouped card (#99), which decides
//  which corners round and which edges the card's border draws.
//

import Foundation

enum CardRowPosition: Equatable {
    /// The card's only row: every corner rounds.
    case only
    case first
    case middle
    case last

    /// The position of the row at `index` in a card of `count` rows.
    init(index: Int, count: Int) {
        if count <= 1 {
            self = .only
        } else if index <= 0 {
            self = .first
        } else if index >= count - 1 {
            self = .last
        } else {
            self = .middle
        }
    }

    /// The row starts the card: its top corners round and the border closes it.
    var isTop: Bool { self == .only || self == .first }

    /// The row ends the card: its bottom corners round and the border closes it.
    var isBottom: Bool { self == .only || self == .last }

    /// A divider separates this row from the one below it.
    var showsDivider: Bool { !isBottom }
}
