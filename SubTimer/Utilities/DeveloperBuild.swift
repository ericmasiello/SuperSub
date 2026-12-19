//
//  DeveloperBuild.swift
//  SubTimer
//
//  Created by SubTimer on 12/18/26.
//

import StoreKit
import SwiftUI

/// Decides whether this install shows the Developer section in Settings (#128).
///
/// Builds installed from Xcode (`.xcode`) and TestFlight (`.sandbox`) show it;
/// App Store builds (`.production`) don't. When `AppTransaction` can't be read
/// or fails verification, the tools stay hidden (fail closed). Not `#if DEBUG`:
/// TestFlight builds are Release and must have the tools too.
enum DeveloperBuild {
    /// Forces the tools on, so UI tests can reach them. An App Store user
    /// can't pass launch arguments.
    static let launchArgument = "--developer-tools"

    /// Whether a build installed into `environment` shows the developer tools.
    /// `nil` means `AppTransaction` couldn't be read or wasn't verified.
    static func showsTools(for environment: AppStore.Environment?) -> Bool {
        switch environment {
        case .some(.xcode), .some(.sandbox):
            true
        default:
            false
        }
    }

    /// Whether `launchArguments` force the tools on.
    static func isForcedOn(by launchArguments: [String]) -> Bool {
        launchArguments.contains(launchArgument)
    }

    /// Reads the verified `AppTransaction` and maps its environment, or
    /// returns `true` straight away when the launch argument forces it.
    static func resolve(launchArguments: [String] = CommandLine.arguments) async -> Bool {
        if isForcedOn(by: launchArguments) {
            return true
        }
        return showsTools(for: await verifiedEnvironment())
    }

    private static func verifiedEnvironment() async -> AppStore.Environment? {
        guard let result = try? await AppTransaction.shared,
              case let .verified(transaction) = result else {
            return nil
        }
        return transaction.environment
    }
}

extension EnvironmentValues {
    /// Whether this install shows the developer tools, read once at launch by
    /// `SubTimerApp` through `DeveloperBuild.resolve`.
    @Entry var showsDeveloperTools = false
}
