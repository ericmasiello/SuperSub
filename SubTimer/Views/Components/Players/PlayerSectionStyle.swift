//
//  PlayerSectionStyle.swift
//  SubTimer
//
//  What the Active, Bench and Temporarily Out sections share in the Timer
//  screen's one `List` (#41): the list's style, the section headers and the
//  "Out" swipe action. Each section is one Athletic grouped card (#100),
//  painted row by row with `.athleticCardRow`.
//

import SwiftUI

/// A player section's header: the title in `headlineMedium`, a muted count
/// and a trailing symbol or control. Unlike `SectionHeader`, its parts stay
/// separate accessibility elements, so the title can be found on its own and
/// a trailing button stays a button.
struct PlayerSectionHeader<Trailing: View>: View {
    // MARK: - Properties

    let title: String
    /// The count, e.g. "2/5"; shown in parentheses, spoken without them.
    let count: String
    @ViewBuilder var trailing: () -> Trailing

    // MARK: - Body

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text(title)
                .font(.headlineMedium)
                .foregroundStyle(AthleticColor.onSurface)
                .accessibilityAddTraits(.isHeader)
            Text("(\(count))")
                .font(.bodySmall)
                .foregroundStyle(AthleticColor.onSurfaceVariant)
                .accessibilityLabel(count)
            Spacer(minLength: 0)
            trailing()
        }
        .textCase(nil)
        .padding(.top, 16)
        .padding(.bottom, 4)
        .padding(.horizontal, 16)
        .listRowInsets(EdgeInsets())
    }
}

/// A section header's trailing SF Symbol.
struct PlayerSectionSymbol: View {
    let systemImage: String
    var color: Color = AthleticColor.onSurfaceVariant

    var body: some View {
        Image(systemName: systemImage)
            .foregroundStyle(color)
            .accessibilityHidden(true)
    }
}

extension View {
    /// A full-width row with no card behind it, such as the timer card or
    /// the screen header.
    func plainTimerRow() -> some View {
        listRowInsets(EdgeInsets(top: 0, leading: 16, bottom: 0, trailing: 16))
            .listRowSeparator(.hidden)
            .listRowBackground(Color.clear)
    }

    /// The Timer screen's `List` setup, for previewing one section on its own.
    func timerPreviewList() -> some View {
        List { self }
            .timerListStyle()
    }

    /// The `List` style the Timer screen uses: plain, on `surface`, with each
    /// section drawn as a card. `editMode` is `.active` only in Reorder mode,
    /// which shows the drag handles and turns swipe actions off (ADR-0017).
    func timerListStyle(editMode: EditMode = .inactive) -> some View {
        listStyle(.plain)
            .scrollContentBackground(.hidden)
            .background(AthleticColor.surface)
            .environment(\.editMode, .constant(editMode))
    }
}

/// The "Out" swipe action on Active and Bench rows: marks the player
/// Temporarily Out. Listed first, so a full swipe fires it.
struct TemporarilyOutSwipeButton: View {
    // MARK: - Properties

    let action: () -> Void

    // MARK: - Body

    var body: some View {
        Button("Out", systemImage: "bandage", action: action)
            .tint(AthleticColor.tertiaryContainer)
    }
}

// MARK: - Preview

#Preview("Out Swipe Action") {
    Text("Swipe left")
        .font(.bodyLarge)
        .frame(maxWidth: .infinity, alignment: .leading)
        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
            TemporarilyOutSwipeButton {}
        }
        .athleticCardRow(.only)
        .timerPreviewList()
}
