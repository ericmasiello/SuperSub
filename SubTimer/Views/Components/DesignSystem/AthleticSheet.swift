//
//  AthleticSheet.swift
//  SubTimer
//
//  Athletic Utility (#101): the parts every sheet shares. A headline title
//  at the leading edge of the bar, a circular close button, filled text
//  fields with a `labelCaps` label, and a full-width primary button pinned
//  to the bottom.
//
//  The sheet keeps its `.navigationTitle`, so the navigation bar is still
//  found by that title; `.athleticSheetChrome` hides the system's small
//  centered copy and shows the headline in its place.
//

import SwiftUI

extension View {
    /// Shows `title` as the sheet's headline at the leading edge of the bar,
    /// on a `surface` background, light or dark. `close`, when given, sits at
    /// the trailing edge.
    func athleticSheetChrome(title: String, close: AthleticSheetCloseButton? = nil) -> some View {
        navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar(removing: .title)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Text(title)
                        .font(.headlineMedium)
                        .foregroundStyle(AthleticColor.onSurface)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .fixedSize(horizontal: true, vertical: false)
                        .accessibilityAddTraits(.isHeader)
                }
                .sharedBackgroundVisibility(.hidden)
                if let close {
                    ToolbarItem(placement: .topBarTrailing) { close }
                        .sharedBackgroundVisibility(.hidden)
                }
            }
            .toolbarBackground(AthleticColor.surface, for: .navigationBar)
            .background(AthleticColor.surface)
            .presentationBackground(AthleticColor.surface)
    }
}

/// The circular close button at a sheet's trailing edge. `label` is what
/// VoiceOver and UI tests call it: "Cancel" when it discards, "Done" when
/// the sheet's changes already applied.
struct AthleticSheetCloseButton: View {
    let label: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: "xmark")
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(AthleticColor.onSurfaceVariant)
                .frame(width: 32, height: 32)
                .background(AthleticColor.surfaceContainerHigh, in: Circle())
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }
}

/// A text field in the design system: a `labelCaps` label over a filled
/// field with 8pt corners, outlined in Action Blue while it has focus.
struct AthleticTextField<Trailing: View>: View {
    let label: String
    @Binding var text: String
    var prompt: String?
    var accessibilityIdentifier: String?
    @ViewBuilder var trailing: () -> Trailing

    @FocusState private var isFocused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(label)
                .labelCapsStyle()
                .foregroundStyle(AthleticColor.onSurfaceVariant)
                .accessibilityHidden(true)
            HStack(spacing: 8) {
                TextField(label, text: $text, prompt: prompt.map { Text($0) })
                    .font(.bodyLarge)
                    .foregroundStyle(AthleticColor.onSurface)
                    .textInputAutocapitalization(.words)
                    .focused($isFocused)
                    .accessibilityIdentifier(accessibilityIdentifier ?? label)
                trailing()
            }
            .padding(.horizontal, 16)
            .frame(minHeight: 52)
            .background(AthleticColor.surfaceContainerHigh, in: RoundedRectangle(cornerRadius: 8))
            .overlay {
                RoundedRectangle(cornerRadius: 8)
                    .strokeBorder(isFocused ? AthleticColor.secondary : .clear, lineWidth: 1.5)
            }
            .contentShape(Rectangle())
            .onTapGesture { isFocused = true }
        }
    }
}

extension AthleticTextField where Trailing == EmptyView {
    init(label: String, text: Binding<String>, prompt: String? = nil, accessibilityIdentifier: String? = nil) {
        self.init(
            label: label, text: text, prompt: prompt, accessibilityIdentifier: accessibilityIdentifier
        ) { EmptyView() }
    }
}

/// A note at the foot of a sheet: an info symbol and muted text on a
/// `surfaceContainer` panel.
struct AthleticInfoNote: View {
    let text: String

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Image(systemName: "info.circle")
                .foregroundStyle(AthleticColor.onTertiaryContainer)
                .accessibilityHidden(true)
            Text(text)
                .font(.bodySmall)
                .foregroundStyle(AthleticColor.onSurfaceVariant)
                .frame(maxWidth: .infinity, alignment: .leading)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(16)
        .background(AthleticColor.surfaceContainer, in: RoundedRectangle(cornerRadius: 8))
        .overlay {
            RoundedRectangle(cornerRadius: 8)
                .strokeBorder(AthleticColor.outlineVariant, lineWidth: 0.5)
        }
    }
}

// MARK: - Preview

private struct AthleticSheetGallery: View {
    @State private var name = ""
    @State private var position = "Goalie"

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    AthleticTextField(label: "Player Name", text: $name, prompt: "e.g. Sam Ortiz")
                    AthleticTextField(label: "Position", text: $position)
                    AthleticInfoNote(text: "Tap a player to sub them in. Their new Stint starts at 0:00.")
                }
                .padding(16)
            }
            .safeAreaInset(edge: .bottom) {
                Button("Add") {}
                    .buttonStyle(.athleticPrimary)
                    .padding(16)
            }
            .athleticSheetChrome(title: "Sheet Title", close: AthleticSheetCloseButton(label: "Cancel") {})
        }
    }
}

#Preview("Light") {
    AthleticSheetGallery()
        .preferredColorScheme(.light)
}

#Preview("Dark") {
    AthleticSheetGallery()
        .preferredColorScheme(.dark)
}
