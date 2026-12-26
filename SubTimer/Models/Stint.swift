//
//  Stint.swift
//  SubTimer
//
//  Created by SubTimer on 8/6/26.
//

import Foundation
import SwiftData

@Model
final class Stint {
    var id = UUID()
    var startDate = Date()
    var endDate: Date?
    var position: String?
    /// The Game's Running Time when this Stint opened; `nil` on a Stint from
    /// before Running Time, which is measured by its dates instead.
    var startRunningTime: TimeInterval?
    /// The Game's Running Time when this Stint closed; `nil` while it's open.
    var endRunningTime: TimeInterval?

    @Relationship(deleteRule: .nullify)
    var player: Player?

    @Relationship(deleteRule: .nullify)
    var game: Game?

    init(
        id: UUID = UUID(),
        startDate: Date = Date(),
        endDate: Date? = nil,
        position: String? = nil,
        startRunningTime: TimeInterval? = nil,
        endRunningTime: TimeInterval? = nil,
        player: Player? = nil,
        game: Game? = nil
    ) {
        self.id = id
        self.startDate = startDate
        self.endDate = endDate
        self.position = position
        self.startRunningTime = startRunningTime
        self.endRunningTime = endRunningTime
        self.player = player
        self.game = game
    }
}
