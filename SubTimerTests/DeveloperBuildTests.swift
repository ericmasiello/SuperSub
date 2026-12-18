//
//  DeveloperBuildTests.swift
//  SubTimerTests
//
//  Created by SubTimer on 12/18/26.
//

import StoreKit
@testable import SubTimer
import Testing

struct DeveloperBuildTests {
    @Test func xcodeBuildShowsTools() {
        #expect(DeveloperBuild.showsTools(for: .xcode))
    }

    @Test func testFlightBuildShowsTools() {
        #expect(DeveloperBuild.showsTools(for: .sandbox))
    }

    @Test func appStoreBuildHidesTools() {
        #expect(!DeveloperBuild.showsTools(for: .production))
    }

    @Test func unreadableOrUnverifiedTransactionHidesTools() {
        #expect(!DeveloperBuild.showsTools(for: nil))
    }

    @Test func launchArgumentForcesToolsOn() async {
        #expect(DeveloperBuild.isForcedOn(by: ["SubTimer", "--uitesting", "--developer-tools"]))
        #expect(!DeveloperBuild.isForcedOn(by: ["SubTimer", "--uitesting"]))
        #expect(await DeveloperBuild.resolve(launchArguments: ["SubTimer", "--developer-tools"]))
    }
}
