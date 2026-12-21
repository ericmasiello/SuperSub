//
//  SpokenDuration.swift
//  SubTimer
//
//  A play time as VoiceOver should say it (#100): "2 minutes 15 seconds"
//  rather than "2:15", which reads as a time of day.
//

import Foundation

nonisolated enum SpokenDuration {
    /// `interval` in whole hours, minutes and seconds, leaving out zero
    /// parts: "1 hour 5 seconds", "2 minutes 15 seconds", "0 seconds".
    static func text(_ interval: TimeInterval) -> String {
        let total = max(Int(interval), 0)
        let parts = [(total / 3600, "hour"), ((total % 3600) / 60, "minute"), (total % 60, "second")]
            .filter { $0.0 > 0 }
            .map { count, unit in "\(count) \(unit)\(count == 1 ? "" : "s")" }
        return parts.isEmpty ? "0 seconds" : parts.joined(separator: " ")
    }
}
