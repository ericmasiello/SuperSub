//
//  ActivePlayersStepperView.swift
//  SubTimer
//
//  Created by SubTimer on 2/13/26.
//

import SwiftUI

/// The Active Players Count stepper, shared by Settings and the Timer's
/// "This Game" sheet. Athletic Utility (#101): the count in Pitch Green,
/// fixed-width digits. It stays a real `Stepper`, in the system font, so
/// Settings' lazy Form keeps its row heights (see `PreferredTimePickerView`).
struct ActivePlayersStepperView: View {
    // MARK: - Properties

    let activePlayersCount: Int
    let maxPlayers: Int
    let onChange: (Int) -> Void

    // MARK: - Body

    var body: some View {
        Stepper(
            value: Binding(
                get: { activePlayersCount },
                set: { newValue in
                    let adjustedValue = min(newValue, maxPlayers > 0 ? maxPlayers : 1)
                    onChange(adjustedValue)
                }
            ),
            in: 1 ... max(1, maxPlayers)
        ) {
            HStack {
                Text("Active Players")
                    .foregroundStyle(AthleticColor.onSurface)
                Spacer()
                Text("\(activePlayersCount)")
                    .monospacedDigit()
                    .fontWeight(.semibold)
                    .foregroundStyle(AthleticColor.primary)
            }
        }
    }
}

// MARK: - Preview

#Preview("Normal Count") {
    Form {
        ActivePlayersStepperView(
            activePlayersCount: 4,
            maxPlayers: 8,
            onChange: { newValue in print("Changed to: \(newValue)") }
        )
    }
}

#Preview("Dark") {
    Form {
        ActivePlayersStepperView(
            activePlayersCount: 4,
            maxPlayers: 8,
            onChange: { newValue in print("Changed to: \(newValue)") }
        )
    }
    .preferredColorScheme(.dark)
}

#Preview("At Minimum (1)") {
    Form {
        ActivePlayersStepperView(
            activePlayersCount: 1,
            maxPlayers: 6,
            onChange: { newValue in print("Changed to: \(newValue)") }
        )
    }
}

#Preview("At Maximum") {
    Form {
        ActivePlayersStepperView(
            activePlayersCount: 5,
            maxPlayers: 5,
            onChange: { newValue in print("Changed to: \(newValue)") }
        )
    }
}

#Preview("With Many Players") {
    Form {
        ActivePlayersStepperView(
            activePlayersCount: 8,
            maxPlayers: 15,
            onChange: { newValue in print("Changed to: \(newValue)") }
        )
    }
}

#Preview("With Few Players") {
    Form {
        ActivePlayersStepperView(
            activePlayersCount: 2,
            maxPlayers: 3,
            onChange: { newValue in print("Changed to: \(newValue)") }
        )
    }
}
