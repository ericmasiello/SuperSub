//
//  SubstitutionButtonView.swift
//  SubTimer
//
//  Created by SubTimer on 2/13/26.
//

import SwiftUI

/// The Automatic Substitution button: full-width `primary`, dimmed when no
/// Substitution is possible. The Timer screen pins it above the tab bar.
struct SubstitutionButtonView: View {
    // MARK: - Properties

    let canPerformSubstitution: Bool
    let onSubstitute: () -> Void

    // MARK: - Body

    var body: some View {
        Button(action: onSubstitute) {
            Label("Substitute", systemImage: "arrow.left.arrow.right.circle")
                .font(.headlineMedium)
                .frame(maxWidth: .infinity, minHeight: 36)
        }
        .buttonStyle(.athleticPrimary)
        .disabled(!canPerformSubstitution)
    }
}

// MARK: - Preview

#Preview("Enabled") {
    SubstitutionButtonView(
        canPerformSubstitution: true,
        onSubstitute: { print("Substitute tapped") }
    )
    .padding()
}

#Preview("Disabled") {
    SubstitutionButtonView(
        canPerformSubstitution: false,
        onSubstitute: { print("Substitute tapped") }
    )
    .padding()
}

#Preview("In Context - Enabled") {
    VStack(spacing: 20) {
        Text("Active Players: 4")
        Text("Bench Players: 3")

        SubstitutionButtonView(
            canPerformSubstitution: true,
            onSubstitute: { print("Substitute tapped") }
        )
    }
    .padding()
}

#Preview("In Context - Disabled") {
    VStack(spacing: 20) {
        Text("Active Players: 4")
        Text("Bench Players: 0")

        SubstitutionButtonView(
            canPerformSubstitution: false,
            onSubstitute: { print("Substitute tapped") }
        )
    }
    .padding()
}
