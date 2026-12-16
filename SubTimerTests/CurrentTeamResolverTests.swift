//
//  CurrentTeamResolverTests.swift
//  SubTimerTests
//
//  Created by SubTimer on 12/15/26.
//

import Foundation
@testable import SubTimer
import Testing

struct CurrentTeamResolverTests {
    private let hoops = Team(name: "Hoops", sport: "Basketball")
    private let warriors = Team(name: "Warriors", sport: "Soccer")
    private let alphas = Team(name: "alphas", sport: "Hockey")

    @Test func resolvesStoredTeamId() {
        let team = CurrentTeamResolver.resolve(storedId: warriors.id.uuidString, in: [hoops, warriors])

        #expect(team?.id == warriors.id)
    }

    @Test func fallsBackToFirstTeamByNameWhenNothingIsStored() {
        let team = CurrentTeamResolver.resolve(storedId: "", in: [warriors, hoops, alphas])

        #expect(team?.id == alphas.id)
    }

    @Test func fallsBackToFirstTeamByNameWhenStoredTeamIsGone() {
        let team = CurrentTeamResolver.resolve(storedId: UUID().uuidString, in: [warriors, hoops])

        #expect(team?.id == hoops.id)
    }

    @Test func fallsBackToFirstTeamByNameWhenStoredIdIsMalformed() {
        let team = CurrentTeamResolver.resolve(storedId: "not-a-uuid", in: [warriors, hoops])

        #expect(team?.id == hoops.id)
    }

    @Test func resolvesNothingWhenThereAreNoTeams() {
        #expect(CurrentTeamResolver.resolve(storedId: warriors.id.uuidString, in: []) == nil)
    }

    /// The selection lives in `UserDefaults` under `storageKey` (what
    /// `@CurrentTeam`'s `@AppStorage` writes), so a fresh `UserDefaults` on the
    /// same suite - as after a relaunch - still resolves the same Team.
    @Test func storedSelectionSurvivesRelaunch() throws {
        let suiteName = "CurrentTeamResolverTests-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }
        defaults.set(warriors.id.uuidString, forKey: CurrentTeamResolver.storageKey)

        let relaunched = try #require(UserDefaults(suiteName: suiteName))
        let storedId = relaunched.string(forKey: CurrentTeamResolver.storageKey) ?? ""

        #expect(CurrentTeamResolver.resolve(storedId: storedId, in: [hoops, warriors])?.id == warriors.id)
    }
}
