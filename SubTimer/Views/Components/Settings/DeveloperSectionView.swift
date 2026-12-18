//
//  DeveloperSectionView.swift
//  SubTimer
//
//  Created by SubTimer on 12/18/26.
//

import SwiftUI

/// Settings' Developer section, shown only in Xcode and TestFlight builds
/// (`DeveloperBuild`). Remove All Players asks for confirmation first.
struct DeveloperSectionView: View {
    // MARK: - Properties

    let onAddSamplePlayers: () -> Void
    let onRemoveAllPlayers: () -> Void

    @State private var showingRemoveAllAlert = false

    // MARK: - Body

    var body: some View {
        Section {
            Button {
                onAddSamplePlayers()
            } label: {
                Label("Add Sample Players", systemImage: "person.3.fill")
            }

            Button(role: .destructive) {
                showingRemoveAllAlert = true
            } label: {
                Label("Remove All Players", systemImage: "person.crop.circle.badge.xmark")
            }
        } header: {
            Text("Developer")
        } footer: {
            Text("Only appears in developer builds (Xcode and TestFlight), never in the App Store build.")
        }
        .alert("Remove All Players", isPresented: $showingRemoveAllAlert) {
            Button("Cancel", role: .cancel) {}
            Button("Remove", role: .destructive) {
                onRemoveAllPlayers()
            }
        } message: {
            Text("This takes every player off the current team's roster. Players on other teams stay on theirs.")
        }
    }
}

// MARK: - Preview

#Preview {
    Form {
        DeveloperSectionView(onAddSamplePlayers: {}, onRemoveAllPlayers: {})
    }
}
