//
//  Player.swift
//  SubTimer
//
//  Created by SubTimer on 2/13/26.
//

import Foundation
import SwiftData

@Model
final class Player {
    var id = UUID()
    var name: String = ""
    var createdDate = Date()

    @Relationship(deleteRule: .nullify, inverse: \RosterMembership.player)
    var rosterMemberships: [RosterMembership]?

    @Relationship(deleteRule: .nullify, inverse: \Stint.player)
    var stints: [Stint]?

    init(id: UUID = UUID(), name: String, createdDate: Date = Date()) {
        self.id = id
        self.name = name
        self.createdDate = createdDate
    }
}
