//
//  PlayerSectionStyle.swift
//  SubTimer
//
//  Row and header styling shared by the Active, Bench and Temporarily Out
//  sections, which all sit in the Timer screen's one `List` (#41).
//

import SwiftUI

extension View {
    /// A player section row: content sized to itself, no separator, and a
    /// rounded `background` that also sits behind the drag handle.
    func playerSectionRow(background: some View = Color.clear) -> some View {
        listRowInsets(EdgeInsets())
            .listRowSeparator(.hidden)
            .listRowBackground(background)
    }

    /// A section header that reads like the old stacked headers rather than a
    /// grouped-list caption.
    func playerSectionHeader() -> some View {
        textCase(nil)
            .foregroundStyle(.primary)
            .padding(.top, 12)
            .padding(.bottom, 4)
            // `contentMargins` insets rows but not section headers, so the
            // header lines up with the rows through its own padding.
            .padding(.horizontal, 16)
            .listRowInsets(EdgeInsets())
    }

    /// The Timer screen's `List` setup, for previewing one section on its own.
    func timerPreviewList() -> some View {
        List { self }
            .timerListStyle()
    }

    /// The `List` style the Timer screen uses: plain, inset from the screen
    /// edges, 8pt between rows. `editMode` is `.active` only in Reorder mode,
    /// which shows the drag handles and turns swipe actions off (ADR-0017).
    func timerListStyle(editMode: EditMode = .inactive) -> some View {
        listStyle(.plain)
            .listRowSpacing(8)
            .contentMargins(.horizontal, 16, for: .scrollContent)
            .environment(\.editMode, .constant(editMode))
    }
}

/// A player row's rounded background: `highlight` tinted for the row that
/// stands out (Next Out, Next Up, Temporarily Out), otherwise the plain row
/// colour.
func playerRowBackground(highlight: Color? = nil) -> some View {
    RoundedRectangle(cornerRadius: 12)
        .fill(highlight?.opacity(0.1) ?? Color(uiColor: .secondarySystemBackground))
}

/// The "Out" swipe action on Active and Bench rows: marks the player
/// Temporarily Out. Listed first, so a full swipe fires it.
struct TemporarilyOutSwipeButton: View {
    // MARK: - Properties

    let action: () -> Void

    // MARK: - Body

    var body: some View {
        Button("Out", systemImage: "bandage", action: action)
            .tint(.gray)
    }
}

// MARK: - Preview

#Preview("Out Swipe Action") {
    Text("Swipe left")
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
            TemporarilyOutSwipeButton {}
        }
        .playerSectionRow(background: playerRowBackground())
        .timerPreviewList()
}
