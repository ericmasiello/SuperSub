//
//  SectionHeader.swift
//  SubTimer
//
//  Athletic Utility (#99): a section's title, a muted count and a trailing
//  SF Symbol.
//

import SwiftUI

struct SectionHeader: View {
    let title: String
    var count: Int?
    var systemImage: String?

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text(title)
                .font(.headlineMedium)
                .foregroundStyle(AthleticColor.onSurface)
            if let count {
                Text("\(count)")
                    .font(.bodySmall)
                    .foregroundStyle(AthleticColor.onSurfaceVariant)
            }
            Spacer(minLength: 0)
            if let systemImage {
                Image(systemName: systemImage)
                    .foregroundStyle(AthleticColor.onSurfaceVariant)
                    .accessibilityHidden(true)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }
}

// MARK: - Preview

private struct SectionHeaderGallery: View {
    var body: some View {
        VStack(spacing: 16) {
            SectionHeader(title: "Active", count: 5, systemImage: "figure.run")
            SectionHeader(title: "Bench", count: 3, systemImage: "figure.seated.side")
            SectionHeader(title: "Temporarily Out")
        }
        .padding()
        .background(AthleticColor.surface)
    }
}

#Preview("Light") {
    SectionHeaderGallery()
        .preferredColorScheme(.light)
}

#Preview("Dark") {
    SectionHeaderGallery()
        .preferredColorScheme(.dark)
}
