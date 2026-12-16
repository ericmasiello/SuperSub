//
//  EditPlayerSheetView.swift
//  SubTimer
//
//  Created by SubTimer on 2/13/26.
//

import SwiftUI

/// Component for the edit player sheet
struct EditPlayerSheetView: View {
    // MARK: - Properties

    let playerName: String
    let preferredPosition: String?
    let currentPlayDuration: TimeInterval
    let totalPlayTime: TimeInterval
    let createdDate: Date
    /// Called with the trimmed name and the Preferred Position as typed;
    /// the caller decides how a blank position is stored.
    let onSave: (_ name: String, _ preferredPosition: String) -> Void
    let onCancel: () -> Void

    @State private var editedName: String
    @State private var editedPosition: String

    // MARK: - Initialization

    init(
        playerName: String,
        preferredPosition: String? = nil,
        currentPlayDuration: TimeInterval,
        totalPlayTime: TimeInterval,
        createdDate: Date,
        onSave: @escaping (_ name: String, _ preferredPosition: String) -> Void,
        onCancel: @escaping () -> Void
    ) {
        self.playerName = playerName
        self.preferredPosition = preferredPosition
        self.currentPlayDuration = currentPlayDuration
        self.totalPlayTime = totalPlayTime
        self.createdDate = createdDate
        self.onSave = onSave
        self.onCancel = onCancel
        _editedName = State(initialValue: playerName)
        _editedPosition = State(initialValue: preferredPosition ?? "")
    }

    // MARK: - Computed Properties

    private var isNameValid: Bool {
        !editedName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    // MARK: - Body

    var body: some View {
        NavigationStack {
            Form {
                nameSection
                statisticsSection
            }
            .navigationTitle("Edit Player")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        onCancel()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        saveChanges()
                    }
                    .disabled(!isNameValid)
                }
            }
        }
    }

    // MARK: - Form Sections

    private var nameSection: some View {
        Section("Player Information") {
            TextField("Name", text: $editedName)
                .textInputAutocapitalization(.words)
            TextField("Preferred Position", text: $editedPosition, prompt: Text("e.g. Goalie"))
                .textInputAutocapitalization(.words)
                .accessibilityIdentifier("editPlayer.preferredPosition")
        }
    }

    private var statisticsSection: some View {
        Section {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Current Play Duration:")
                    Spacer()
                    Text(TimeFormatter.format(currentPlayDuration))
                        .foregroundStyle(.secondary)
                }
                HStack {
                    Text("Total Play Time:")
                    Spacer()
                    Text(TimeFormatter.format(totalPlayTime))
                        .foregroundStyle(.secondary)
                }
                HStack {
                    Text("Created:")
                    Spacer()
                    Text(createdDate, format: .dateTime.month().day().year())
                        .foregroundStyle(.secondary)
                }
            }
        } header: {
            Text("Statistics")
        }
    }

    // MARK: - Actions

    private func saveChanges() {
        let trimmedName = editedName.trimmingCharacters(in: .whitespacesAndNewlines)
        onSave(trimmedName, editedPosition)
    }
}
