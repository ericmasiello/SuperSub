//
//  PlayerTests.swift
//  SubTimerTests
//
//  Created by Eric Masiello on 2/13/26.
//

import Foundation
@testable import SubTimer
import SwiftData
import Testing

struct PlayerTests {
    @Test func playerInitialization() {
        let player = Player(name: "John Doe")

        #expect(player.name == "John Doe")
    }
}
