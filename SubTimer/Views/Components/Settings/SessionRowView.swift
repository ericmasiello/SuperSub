//
//  SessionRowView.swift
//  SubTimer
//
//  Created by SubTimer on 2/13/26.
//

import SwiftUI

/// Component for displaying a single session row in history
struct SessionRowView: View {
    // MARK: - Properties

    let startDate: Date
    let formattedDuration: String
    let substitutionCount: Int
    let playerNamesCount: Int

    // MARK: - Body

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(startDate, format: .dateTime.month().day().year().hour().minute())
                .font(.headline)

            HStack {
                Label("\(formattedDuration)", systemImage: "clock")
                Label("\(substitutionCount) subs", systemImage: "arrow.left.arrow.right")
                Label("\(playerNamesCount) players", systemImage: "person.2")
            }
            .font(.caption)
            .foregroundStyle(.secondary)
        }
        .padding(.vertical, 4)
    }
}
