//
//  Game.swift
//  SubTimer
//
//  Created by SubTimer on 8/6/26.
//

import Foundation
import SwiftData

@Model
final class Game {
    static let defaultDuration: TimeInterval = 0
    static let defaultSubstitutionCount = 0
    static let defaultPreferredPlayTimeSeconds = 180
    static let defaultActivePlayersCount = 4
    static let defaultActiveOrder: [UUID] = []
    static let defaultBenchOrder: [UUID] = []
    static let defaultTemporarilyOut: Set<UUID> = []
    static let defaultRunningTimeAccumulated: TimeInterval = 0
    static let defaultPrimaryTimerStart: TimeInterval = 0

    var id = UUID()
    var startDate = Date()
    var endDate: Date?
    var duration = Game.defaultDuration
    var substitutionCount = Game.defaultSubstitutionCount
    var preferredPlayTimeSeconds = Game.defaultPreferredPlayTimeSeconds
    var activePlayersCount = Game.defaultActivePlayersCount
    var activeOrder = Game.defaultActiveOrder
    var benchOrder = Game.defaultBenchOrder
    var temporarilyOut = Game.defaultTemporarilyOut
    /// Running Time banked by earlier runs of the timer, up to its last pause.
    var runningTimeAccumulated = Game.defaultRunningTimeAccumulated
    /// When the timer last started, while it runs; `nil` while it's paused.
    var runningSince: Date?
    /// The Running Time reading the primary timer counts from: the reading at
    /// the last Substitution or Reset.
    var primaryTimerStart = Game.defaultPrimaryTimerStart

    @Relationship(deleteRule: .nullify)
    var team: Team?

    @Relationship(deleteRule: .nullify, inverse: \Stint.game)
    var stints: [Stint]?

    init(
        id: UUID = UUID(),
        startDate: Date = Date(),
        endDate: Date? = nil,
        duration: TimeInterval = Game.defaultDuration,
        substitutionCount: Int = Game.defaultSubstitutionCount,
        preferredPlayTimeSeconds: Int = Game.defaultPreferredPlayTimeSeconds,
        activePlayersCount: Int = Game.defaultActivePlayersCount,
        activeOrder: [UUID] = Game.defaultActiveOrder,
        benchOrder: [UUID] = Game.defaultBenchOrder,
        temporarilyOut: Set<UUID> = Game.defaultTemporarilyOut,
        runningTimeAccumulated: TimeInterval = Game.defaultRunningTimeAccumulated,
        runningSince: Date? = nil,
        primaryTimerStart: TimeInterval = Game.defaultPrimaryTimerStart,
        team: Team? = nil
    ) {
        self.id = id
        self.startDate = startDate
        self.endDate = endDate
        self.duration = duration
        self.substitutionCount = substitutionCount
        self.preferredPlayTimeSeconds = preferredPlayTimeSeconds
        self.activePlayersCount = activePlayersCount
        self.activeOrder = activeOrder
        self.benchOrder = benchOrder
        self.temporarilyOut = temporarilyOut
        self.runningTimeAccumulated = runningTimeAccumulated
        self.runningSince = runningSince
        self.primaryTimerStart = primaryTimerStart
        self.team = team
    }
}
