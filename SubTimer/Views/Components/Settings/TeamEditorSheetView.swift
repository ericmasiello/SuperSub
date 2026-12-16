//
//  TeamEditorSheetView.swift
//  SubTimer
//
//  Created by SubTimer on 12/15/26.
//

import SwiftUI

/// Sheet for creating a Team or editing an existing Team's name and sport.
/// Both fields are free text; only the name is required.
struct TeamEditorSheetView: View {
    // MARK: - Properties

    let title: String
    let onCancel: () -> Void
    let onSave: (_ name: String, _ sport: String) -> Void

    @State private var name: String
    @State private var sport: String

    init(
        title: String,
        name: String = "",
        sport: String = "",
        onCancel: @escaping () -> Void,
        onSave: @escaping (_ name: String, _ sport: String) -> Void
    ) {
        self.title = title
        self.onCancel = onCancel
        self.onSave = onSave
        _name = State(initialValue: name)
        _sport = State(initialValue: sport)
    }

    // MARK: - Computed Properties

    private var trimmedName: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    // MARK: - Body

    var body: some View {
        NavigationStack {
            Form {
                TextField("Team Name", text: $name)
                    .textInputAutocapitalization(.words)
                    .accessibilityIdentifier("teamEditor.name")
                TextField("Sport", text: $sport)
                    .textInputAutocapitalization(.words)
                    .accessibilityIdentifier("teamEditor.sport")
            }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        onCancel()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        onSave(trimmedName, sport.trimmingCharacters(in: .whitespacesAndNewlines))
                    }
                    .disabled(trimmedName.isEmpty)
                }
            }
        }
    }
}

// MARK: - Preview

#Preview("New Team") {
    TeamEditorSheetView(
        title: "New Team",
        onCancel: { print("Cancelled") },
        onSave: { name, sport in print("Save \(name) / \(sport)") }
    )
}

#Preview("Edit Team") {
    TeamEditorSheetView(
        title: "Edit Team",
        name: "Dream Team",
        sport: "Soccer",
        onCancel: { print("Cancelled") },
        onSave: { name, sport in print("Save \(name) / \(sport)") }
    )
}
