//
//  TimerScreenHeader.swift
//  SubTimer
//
//  The Timer screen's "Super Sub" header (#100): a soccer-ball mark and the
//  display name in `primary`, set in `headlineLarge`. It scrolls with the
//  screen's `List`, standing in for a navigation bar large title.
//

import SwiftUI

struct TimerScreenHeader: View {
    let title: LocalizedStringKey

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "soccerball")
                .font(.headlineMedium)
                .accessibilityHidden(true)
            Text(title)
                .font(.headlineLarge)
            Spacer(minLength: 0)
        }
        .foregroundStyle(AthleticColor.primary)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }
}

#Preview("Light") {
    TimerScreenHeader(title: "Super Sub")
        .padding()
        .background(AthleticColor.surface)
        .preferredColorScheme(.light)
}

#Preview("Dark") {
    TimerScreenHeader(title: "Super Sub")
        .padding()
        .background(AthleticColor.surface)
        .preferredColorScheme(.dark)
}
