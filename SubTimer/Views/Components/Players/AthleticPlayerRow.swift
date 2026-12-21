//
//  AthleticPlayerRow.swift
//  SubTimer
//
//  The layout every Timer screen player row shares (#100): avatar, name, a
//  line of status chips and position, a `TimerReadout`, then an optional
//  row button. The parts stay separate accessibility elements, so VoiceOver
//  reads the name, then the chip, then the time, and UI tests still find the
//  row by its name.
//

import SwiftUI

struct AthleticPlayerRow<Trailing: View>: View {
    // MARK: - Properties

    let name: String
    /// Filled avatar and full-strength name when Active, muted otherwise.
    let isActive: Bool
    var chip: StatusChip?
    /// The current Stint's position, beside the chip when one shows.
    var position: String?
    var isAdHoc = false
    let readout: TimerReadout
    @ViewBuilder var trailing: () -> Trailing

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    // MARK: - Body

    var body: some View {
        HStack(spacing: 12) {
            // The name already says who it is; the row's identifier would
            // otherwise expose the initials as a separate element.
            PlayerAvatar(name: name, isActive: isActive)
                .accessibilityElement(children: .ignore)
                .accessibilityHidden(true)
            // At accessibility text sizes the time moves under the name
            // rather than squeezing it.
            if dynamicTypeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: 6) {
                    playerInfo
                    readout
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                playerInfo
                    .frame(maxWidth: .infinity, alignment: .leading)
                readout
                    .fixedSize()
            }
            trailing()
        }
    }

    private var playerInfo: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(name)
                .font(.bodyLargeEmphasized)
                .foregroundStyle(isActive ? AthleticColor.onSurface : AthleticColor.onSurfaceVariant)
            if chip != nil || position != nil || isAdHoc {
                details
            }
        }
    }

    /// The chip, position and Guest marker: in a line, wrapping into a
    /// column at accessibility text sizes.
    private var details: some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
            : AnyLayout(HStackLayout(spacing: 8))
        return layout {
            if let chip {
                chip
            }
            if let position {
                Text(position)
                    .font(.bodySmall)
                    .foregroundStyle(AthleticColor.onSurfaceVariant)
                    .lineLimit(1)
                    .accessibilityLabel("Position: \(position)")
            }
            if isAdHoc {
                AdHocPlayerBadge()
            }
        }
    }
}

extension AthleticPlayerRow where Trailing == EmptyView {
    init(
        name: String, isActive: Bool, chip: StatusChip? = nil, position: String? = nil, isAdHoc: Bool = false,
        readout: TimerReadout
    ) {
        self.init(
            name: name, isActive: isActive, chip: chip, position: position, isAdHoc: isAdHoc, readout: readout
        ) { EmptyView() }
    }
}

// MARK: - Preview

private struct AthleticPlayerRowGallery: View {
    var body: some View {
        List {
            AthleticPlayerRow(
                name: "Alice", isActive: true,
                chip: StatusChip("Next Out", systemImage: "chevron.right.2", tone: .warning), position: "Midfielder",
                readout: TimerReadout(value: "2:15", caption: "Stint", color: AthleticColor.primary)
            )
            .athleticCardRow(.first)
            AthleticPlayerRow(
                name: "Sam Ortiz", isActive: true, isAdHoc: true,
                readout: TimerReadout(value: "3:42", caption: "Overtime", color: AthleticColor.error)
            )
            .athleticCardRow(.last)
        }
        .timerListStyle()
    }
}

#Preview("Light") {
    AthleticPlayerRowGallery()
        .preferredColorScheme(.light)
}

#Preview("Dark") {
    AthleticPlayerRowGallery()
        .preferredColorScheme(.dark)
}

#Preview("Accessibility Large") {
    AthleticPlayerRowGallery()
        .dynamicTypeSize(.accessibility1)
}
