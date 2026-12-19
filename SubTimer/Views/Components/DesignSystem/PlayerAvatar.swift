//
//  PlayerAvatar.swift
//  SubTimer
//
//  Athletic Utility (#99): a Player's initials in a 48pt circle.
//

import SwiftUI

struct PlayerAvatar: View {
    let name: String
    /// Filled `primary` when the player is Active, muted otherwise.
    let isOnField: Bool

    @ScaledMetric(relativeTo: .body) private var diameter: CGFloat = 48

    var body: some View {
        let initials = PlayerInitials.from(name)
        Circle()
            .fill(isOnField ? AthleticColor.primary : AthleticColor.surfaceContainerHigh)
            .frame(width: diameter, height: diameter)
            .overlay {
                if initials.isEmpty {
                    Image(systemName: "person.fill")
                } else {
                    Text(initials)
                        .font(.custom(AthleticFont.interSemiBold, size: 17, relativeTo: .body))
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)
                        .padding(4)
                }
            }
            .foregroundStyle(isOnField ? AthleticColor.onPrimary : AthleticColor.onSurfaceVariant)
            .accessibilityHidden(true)
    }
}

// MARK: - Preview

private struct PlayerAvatarGallery: View {
    var body: some View {
        HStack(spacing: 12) {
            PlayerAvatar(name: "Ava Chen", isOnField: true)
            PlayerAvatar(name: "Sam", isOnField: false)
            PlayerAvatar(name: "🦄 Lee", isOnField: true)
            PlayerAvatar(name: "", isOnField: false)
        }
        .padding()
        .background(AthleticColor.surface)
    }
}

#Preview("Light") {
    PlayerAvatarGallery()
        .preferredColorScheme(.light)
}

#Preview("Dark") {
    PlayerAvatarGallery()
        .preferredColorScheme(.dark)
}
