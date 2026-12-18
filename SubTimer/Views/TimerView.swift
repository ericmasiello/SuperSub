//
//  TimerView.swift
//  SubTimer
//
//  Created by SubTimer on 2/13/26.
//

// This screen coordinates 11 extracted subviews plus their SwiftData/Live
// Activity wiring, which pushes the file past SwiftLint's default 400-line
// ceiling; splitting it further is a candidate for a future pass, not this
// lint-baseline ticket.
// swiftlint:disable file_length

import ActivityKit
import SwiftData
import SwiftUI

private enum TimerSheet: Identifiable {
    case playerActions(Player)
    case manualSubstitution(playerToSubOut: Player)
    case gameSettings
    case addAdHocPlayer

    var id: String {
        switch self {
        case .gameSettings:
            "gameSettings"
        case .addAdHocPlayer:
            "addAdHocPlayer"
        case .playerActions(let player):
            "playerActions-\(player.id)"
        case .manualSubstitution(let player):
            "manualSubstitution-\(player.id)"
        }
    }
}

// This view's `body` and its state-management helpers exceed the default
// 250-line ceiling; extracting further is future work, not this ticket.
// swiftlint:disable:next type_body_length
struct TimerView: View {
    @Environment(\.modelContext) private var modelContext
    @CurrentTeam private var team: Team
    @Query private var games: [Game]
    @Query private var allPlayers: [Player]

    @State var timerViewModel: TimerViewModel?
    @State private var activeSheet: TimerSheet?
    @State private var currentGame: Game?
    @State private var showPinnedButton = false
    @State private var overtimeUpdateWork: DispatchWorkItem?
    @State private var showCompactTimer = false
    @State private var timerHeaderHeight: CGFloat = 0
    // PROTOTYPE: which reorder idea the Timer screen is showing.
    @AppStorage("prototype.reorderVariant") private var reorderVariant: ReorderVariant = .alwaysHandles
    @State private var isReordering = false
    @State private var prototypeScrolledDistance: CGFloat = 0
    @AppStorage("prototype.rowActionVariant") private var rowActionVariant: RowActionVariant = .moreButton

    /// PROTOTYPE: swipe actions only while the rows aren't in edit mode, where
    /// they can't fire (ADR-0016).
    private var usesSwipeActions: Bool {
        rowActionVariant == .swipe && listEditMode == .inactive
    }
    @AppStorage("prototype.timerBarVariant") private var timerBarVariant: TimerBarVariant = .safeAreaInset

    /// PROTOTYPE: edit mode per reorder variant. Edit mode is what shows the
    /// drag handles.
    private var listEditMode: EditMode {
        switch reorderVariant {
        case .alwaysHandles: .active
        case .longPress: .inactive
        case .reorderMode, .longPressAndMode: isReordering ? .active : .inactive
        }
    }

    /// PROTOTYPE: whether rows can be dragged at all. In Reorder mode (C) they
    /// can't until the coach taps Reorder, so a long press does nothing; D
    /// allows a long-press drag either way.
    private var canReorder: Bool {
        reorderVariant != .reorderMode || isReordering
    }

    var gameManager: GameManager { GameManager(context: modelContext) }
    var teamManager: TeamManager { TeamManager(context: modelContext) }

    var roster: [Player] {
        teamManager.rosterPlayers(for: team)
    }

    /// Players in the current Game's buckets who aren't on the Team's Roster.
    var adHocPlayers: [Player] {
        guard let game = currentGame else { return [] }
        let gamePlayerIds = Set(game.activeOrder + game.benchOrder).union(game.temporarilyOut)
        let rosterIds = Set(roster.map(\.id))
        return allPlayers.filter { gamePlayerIds.contains($0.id) && !rosterIds.contains($0.id) }
    }

    /// Everyone taking part in the current Game: the Roster plus its Ad-hoc Players.
    var participants: [Player] {
        roster + adHocPlayers
    }

    var activePlayers: [Player] {
        guard let game = currentGame else { return [] }
        let active = participants.filter { gameManager.status(playerId: $0.id, in: game) == .active }

        return active.sorted { player1, player2 in
            let pos1 = game.activeOrder.firstIndex(of: player1.id)
            let pos2 = game.activeOrder.firstIndex(of: player2.id)

            if let pos1, let pos2 {
                return pos1 < pos2
            } else if pos1 != nil {
                return true
            } else if pos2 != nil {
                return false
            } else {
                return gameManager.currentPlayDuration(playerId: player1.id, in: game)
                    > gameManager.currentPlayDuration(playerId: player2.id, in: game)
            }
        }
    }

    var benchedPlayers: [Player] {
        guard let game = currentGame else { return [] }
        let benched = participants.filter { gameManager.status(playerId: $0.id, in: game) == .benched }

        return benched.sorted { player1, player2 in
            let pos1 = game.benchOrder.firstIndex(of: player1.id)
            let pos2 = game.benchOrder.firstIndex(of: player2.id)

            if let pos1, let pos2 {
                return pos1 < pos2
            } else if pos1 != nil {
                return true
            } else if pos2 != nil {
                return false
            } else {
                return player1.name.localizedStandardCompare(player2.name) == .orderedAscending
            }
        }
    }

    var temporarilyOutPlayers: [Player] {
        guard let game = currentGame else { return [] }
        let outPlayers = participants.filter { gameManager.status(playerId: $0.id, in: game) == .temporarilyOut }
        return outPlayers.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                if roster.isEmpty {
                    emptyStateView
                } else {
                    mainTimerView
                }
            }
            .navigationTitle("Super Sub")
            .navigationBarTitleDisplayMode(timerBarVariant == .insetInlineTitle ? .inline : .automatic)
            .toolbar { toolbarContent }
            .onAppear {
                initializeViewModel(allPlayers: roster)
                syncGameToCurrentTeam()
            }
            .onChange(of: team.id) {
                syncGameToCurrentTeam()
            }
            .sheet(item: $activeSheet, content: sheetContent)
        }
    }

    @ViewBuilder
    private func sheetContent(_ sheet: TimerSheet) -> some View {
        switch sheet {
        case .playerActions(let player):
            playerActionsSheet(player: player)
        case .manualSubstitution(let playerToSubOut):
            manualSubstitutionSheet(playerToSubOut: playerToSubOut)
        case .gameSettings:
            gameSettingsSheet
        case .addAdHocPlayer:
            AdHocPlayerSheetView(
                onCancel: { activeSheet = nil },
                onAdd: { name in
                    addAdHocPlayer(named: name)
                    activeSheet = nil
                }
            )
        }
    }

    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        // Single-Team coaches see no switcher, so the screen stays as it
        // was before Teams could be created (#88, user story 3).
        if $team.allTeams.count > 1 {
            ToolbarItem(placement: .topBarLeading) {
                teamSwitcher
            }
        }
        if reorderVariant.hasReorderButton {
            ToolbarItem(placement: .topBarTrailing) {
                Button(isReordering ? "Done" : "Reorder") {
                    withAnimation { isReordering.toggle() }
                }
                .bold(isReordering)
            }
        }
        ToolbarItem(placement: .topBarTrailing) {
            Button {
                activeSheet = .gameSettings
            } label: {
                Label("This Game", systemImage: "slider.horizontal.3")
            }
            .accessibilityIdentifier("timer.gameSettings")
        }
    }

    private var teamSwitcher: some View {
        Menu {
            Picker("Team", selection: Binding(
                get: { team.id },
                set: { id in
                    if let selected = $team.allTeams.first(where: { $0.id == id }) {
                        $team.select(selected)
                    }
                }
            )) {
                ForEach($team.allTeams) { option in
                    Text(option.name).tag(option.id)
                }
            }
        } label: {
            HStack(spacing: 4) {
                Text(team.name)
                Image(systemName: "chevron.up.chevron.down")
                    .imageScale(.small)
                    .accessibilityHidden(true)
            }
        }
        .accessibilityLabel("Current Team")
        .accessibilityValue(team.name)
        .accessibilityIdentifier("timer.teamSwitcher")
    }

    private var emptyStateView: some View {
        ContentUnavailableView(
            "No Players",
            systemImage: "person.3.slash",
            description: Text("Add players in Settings to start tracking substitutions.")
        )
    }

    private var mainTimerView: some View {
        ScrollViewReader { scrollProxy in
            scrollableContent(scrollProxy: scrollProxy)
        }
    }

    /// One `List` holds the whole screen, so Active, Bench and Temporarily
    /// Out scroll together (#41). Edit mode is always on for the drag
    /// handles; only Active and Bench rows have them.
    private func scrollableContent(scrollProxy: ScrollViewProxy) -> some View {
        List {
            timerHeaderRow
            activePlayersSection
            benchSection
            if !temporarilyOutPlayers.isEmpty {
                temporarilyOutSection
            }
        }
        .timerListStyle(editMode: listEditMode)
        .onScrollGeometryChange(for: CGFloat.self, of: scrolledDistance) { _, distance in
            handleTimerVisibilityChange(scrolledDistance: distance)
            prototypeScrolledDistance = distance
        }
        .safeAreaInset(edge: .top) {
            if timerBarVariant == .safeAreaInset || timerBarVariant == .insetInlineTitle {
                compactTimerBar(scrollProxy: scrollProxy)
            }
        }
        .overlay(alignment: .top) {
            if timerBarVariant == .overlay {
                compactTimerBar(scrollProxy: scrollProxy)
            }
        }
        .toolbar {
            if timerBarVariant == .toolbar, showCompactTimer {
                ToolbarItem(placement: .principal) {
                    navBarTimer(scrollProxy: scrollProxy)
                }
            }
            if timerBarVariant == .titleCrossfade {
                // `.title` is the small title's own slot, leading-aligned, so
                // the time takes the title's place without moving.
                ToolbarItem(placement: .title) {
                    crossfadingTitle(scrollProxy: scrollProxy)
                }
            }
        }
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: 8) {
                #if DEBUG
                PrototypeSwitcher(variant: $rowActionVariant)
                PrototypeSwitcher(variant: $timerBarVariant)
                PrototypeSwitcher(variant: $reorderVariant)
                #endif
                pinnedSubstituteButton
                    .opacity(showPinnedButton ? 1 : 0)
                    .offset(y: showPinnedButton ? 0 : 40)
            }
        }
        .onChange(of: reorderVariant) { isReordering = false }
        .onAppear(perform: animatePinnedButtonIn)
    }

    /// The timer controls and the Preferred Play Time display, as the
    /// `List`'s first row. The compact timer bar shows once this row has
    /// scrolled out of view, and tapping that bar scrolls back to it.
    private var timerHeaderRow: some View {
        VStack(spacing: 24) {
            timerControlsSection
            preferredTimeDisplay
        }
        // Borderless, so Start and Reset each take their own taps instead
        // of the List row firing both.
        .buttonStyle(.borderless)
        .padding(.top, 16)
        .onGeometryChange(for: CGFloat.self, of: \.size.height) { timerHeaderHeight = $0 }
        .id("timerControls")
        .playerSectionRow()
        .moveDisabled(true)
    }

    /// How far the `List` has scrolled past its top, ignoring the safe-area
    /// insets (which change when the compact timer bar comes and goes).
    private func scrolledDistance(_ geometry: ScrollGeometry) -> CGFloat {
        geometry.contentOffset.y + geometry.contentInsets.top
    }

    private func handleTimerVisibilityChange(scrolledDistance: CGFloat) {
        let shouldShowCompact = timerHeaderHeight > 0 && scrolledDistance > timerHeaderHeight
        if showCompactTimer != shouldShowCompact {
            withAnimation(.easeInOut(duration: 0.25)) {
                showCompactTimer = shouldShowCompact
            }
        }
    }

    @ViewBuilder
    private func compactTimerBar(scrollProxy: ScrollViewProxy) -> some View {
        if showCompactTimer {
            let limit = currentGame?.preferredPlayTimeSeconds ?? team.preferredPlayTimeSeconds
            CompactTimerBarView(
                currentPlayDuration: timerViewModel?.elapsedTime ?? 0,
                preferredPlayTimeSeconds: limit,
                onTap: {
                    withAnimation {
                        scrollProxy.scrollTo("timerControls", anchor: .top)
                    }
                }
            )
            .transition(.move(edge: .top).combined(with: .opacity))
        }
    }

    /// PROTOTYPE: the compact time as the nav bar's title (variant 4).
    private func navBarTimer(
        scrollProxy: ScrollViewProxy, font: Font = .system(size: 20, weight: .bold, design: .rounded)
    ) -> some View {
        let limit = currentGame?.preferredPlayTimeSeconds ?? team.preferredPlayTimeSeconds
        let elapsed = timerViewModel?.elapsedTime ?? 0
        let isOvertime = PlayTimeStatus(elapsed: elapsed, preferredPlayTimeSeconds: limit).isOvertime
        return Button {
            withAnimation { scrollProxy.scrollTo("timerControls", anchor: .top) }
        } label: {
            Text(TimeFormatter.format(elapsed))
                .font(font)
                .monospacedDigit()
                .foregroundStyle(isOvertime ? .red : .primary)
        }
        .buttonStyle(.plain)
    }

    /// PROTOTYPE: "Super Sub" and the time in one spot, fading between them
    /// as the full timer scrolls out of view (variant 5).
    private func crossfadingTitle(scrollProxy: ScrollViewProxy) -> some View {
        ZStack(alignment: .leading) {
            // Fades in as the large title scrolls under the bar (about its
            // height), so the two titles never show together.
            Text("Super Sub")
                .opacity(showCompactTimer ? 0 : min(max((prototypeScrolledDistance - 30) / 20, 0), 1))
            navBarTimer(scrollProxy: scrollProxy, font: .headline)
                .opacity(showCompactTimer ? 1 : 0)
                .allowsHitTesting(showCompactTimer)
        }
        .font(.headline)
    }

    private func animatePinnedButtonIn() {
        guard !showPinnedButton else { return }
        withAnimation(.easeOut(duration: 0.45).delay(0.15)) {
            showPinnedButton = true
        }
    }

    private var pinnedSubstituteButton: some View {
        VStack(spacing: 0) {
            Divider()
            substituteButtonSection
                .padding(.horizontal)
                .padding(.vertical, 8)
        }
        .glassEffect(.regular.interactive(), in: .rect)
    }

    private var timerControlsSection: some View {
        TimerControlsView(
            isRunning: timerViewModel?.isRunning ?? false,
            onToggle: toggleTimer,
            onReset: resetTimer
        )
    }

    private var preferredTimeDisplay: some View {
        let currentDuration = timerViewModel?.elapsedTime ?? 0
        let limit = currentGame?.preferredPlayTimeSeconds ?? team.preferredPlayTimeSeconds

        return PreferredTimeDisplayView(
            currentPlayDuration: currentDuration,
            preferredPlayTimeSeconds: limit
        )
    }

    private var activePlayersSection: some View {
        let maxActive = currentGame?.activePlayersCount ?? team.activePlayersCount
        return ActivePlayersSectionView(
            players: activePlayers,
            maxActiveCount: maxActive,
            currentPlayDuration: { resolvedCurrentPlayDuration(for: $0) },
            onPlayerTap: { player in activeSheet = .playerActions(player) },
            onMove: canReorder
                ? { reorderPlayers(activePlayers, fromOffsets: $0, toOffset: $1, role: .active) } : nil,
            currentPosition: { resolvedCurrentPosition(for: $0) },
            isAdHoc: adHocPredicate(),
            onSubOut: usesSwipeActions ? { activeSheet = .manualSubstitution(playerToSubOut: $0) } : nil,
            onTemporarilyOut: usesSwipeActions ? { markPlayerTemporarilyOut($0) } : nil
        )
    }

    private func adHocPredicate() -> (Player) -> Bool {
        let adHocIds = Set(adHocPlayers.map(\.id))
        return { adHocIds.contains($0.id) }
    }

    private var benchSection: some View {
        let maxActive = currentGame?.activePlayersCount ?? team.activePlayersCount
        return BenchSectionView(
            players: benchedPlayers,
            activePlayersCount: activePlayers.count,
            maxActiveCount: maxActive,
            totalPlayTime: { resolvedTotalPlayTime(for: $0) },
            onPlayerTap: { player in activeSheet = .playerActions(player) },
            // Quick activate stays one tap: the Stint opens with no position.
            onActivatePlayer: { activatePlayer($0) },
            onMove: canReorder
                ? { reorderPlayers(benchedPlayers, fromOffsets: $0, toOffset: $1, role: .benched) } : nil,
            isAdHoc: adHocPredicate(),
            onAddAdHocPlayer: { activeSheet = .addAdHocPlayer },
            onTemporarilyOut: usesSwipeActions ? { markPlayerTemporarilyOut($0) } : nil
        )
    }

    private var temporarilyOutSection: some View {
        TemporarilyOutSectionView(
            players: temporarilyOutPlayers,
            totalPlayTime: { resolvedTotalPlayTime(for: $0) },
            onReturnToBench: returnPlayerToBench,
            isAdHoc: adHocPredicate()
        )
    }

    private func resolvedCurrentPlayDuration(for player: Player) -> TimeInterval {
        guard let game = currentGame else { return 0 }
        return gameManager.currentPlayDuration(playerId: player.id, in: game)
    }

    private func resolvedTotalPlayTime(for player: Player) -> TimeInterval {
        guard let game = currentGame else { return 0 }
        return gameManager.totalPlayTime(playerId: player.id, in: game)
    }

    private func resolvedCurrentPosition(for player: Player) -> String? {
        guard let game = currentGame else { return nil }
        return gameManager.currentPosition(playerId: player.id, in: game)
    }

    private var substituteButtonSection: some View {
        SubstitutionButtonView(
            canPerformSubstitution: canPerformSubstitution,
            onSubstitute: performAutomaticSubstitution
        )
    }

    private var canPerformSubstitution: Bool {
        !activePlayers.isEmpty && !benchedPlayers.isEmpty
    }

    private func manualSubstitutionSheet(playerToSubOut: Player) -> some View {
        ManualSubstitutionSheetView(
            playerToSubOut: playerToSubOut,
            benchPlayers: benchedPlayers,
            totalPlayTime: { resolvedTotalPlayTime(for: $0) },
            onSubstitute: { benchPlayer, position in
                performManualSubstitution(subOut: playerToSubOut, subIn: benchPlayer, incomingPosition: position)
            },
            onCancel: {
                activeSheet = nil
            },
            preferredPosition: { preferredPosition(for: $0) }
        )
    }

    @ViewBuilder
    private var gameSettingsSheet: some View {
        if let game = currentGame {
            GameSettingsSheetView(
                preferredTimeSeconds: game.preferredPlayTimeSeconds,
                activePlayersCount: game.activePlayersCount,
                participantCount: gameManager.participantCount(in: game),
                currentlyActiveCount: activePlayers.count,
                onPreferredTimeChange: { updateGameSettings(preferredPlayTimeSeconds: $0) },
                onActivePlayersChange: { updateGameSettings(activePlayersCount: $0) },
                onDone: { activeSheet = nil }
            )
        }
    }

    private func playerActionsSheet(player: Player) -> some View {
        let status = currentGame.map { gameManager.status(playerId: player.id, in: $0) } ?? .benched
        let maxActive = currentGame?.activePlayersCount ?? team.activePlayersCount
        return PlayerActionsSheetView(
            player: player,
            status: status,
            currentPlayDuration: resolvedCurrentPlayDuration(for: player),
            totalPlayTime: resolvedTotalPlayTime(for: player),
            canActivate: activePlayers.count < maxActive,
            onSubstituteOut: {
                activeSheet = .manualSubstitution(playerToSubOut: player)
            },
            onActivatePlayer: { position in
                activatePlayer(player, position: position)
                activeSheet = nil
            },
            onMarkTemporarilyOut: {
                markPlayerTemporarilyOut(player)
                activeSheet = nil
            },
            onReturnToBench: {
                returnPlayerToBench(player)
                activeSheet = nil
            },
            onClose: {
                activeSheet = nil
            },
            currentPosition: resolvedCurrentPosition(for: player),
            onSetPosition: { position in
                guard let game = currentGame else { return }
                // The field only shows for an Active player, who always has an
                // open Stint, so `noOpenStint` can't happen here.
                try? gameManager.setPosition(position, forOpenStintOf: player.id, in: game)
            },
            preferredPosition: preferredPosition(for: player)
        )
    }

    /// `player`'s Preferred Position on the Current Team, offered (never
    /// applied) as a suggestion when putting them in.
    private func preferredPosition(for player: Player) -> String? {
        team.rosterMemberships?.first { $0.player?.id == player.id }?.position
    }
}

extension TimerView {
    func initializeViewModel(allPlayers: [Player]) {
        if timerViewModel == nil {
            timerViewModel = TimerViewModel(players: allPlayers)
        }
        timerViewModel?.onTimerTick = { updatePlayerTimes() }
    }

    /// Points `currentGame` at the Current Team's open Game. When the coach has
    /// switched Teams, first resets the running clock and ends the Live Activity
    /// (as "Reset Timer" does); neither Team's Game is ended, so switching back
    /// resumes the original Team's open Game. Likewise once "Clear Current
    /// Session" has ended the Game, so the next Game starts from the Team's
    /// defaults rather than the ended Game's override, and is seeded from the
    /// Roster alone, leaving the ended Game's Ad-hoc Players behind.
    func syncGameToCurrentTeam() {
        guard let game = currentGame else {
            resolveOrCreateGame()
            return
        }
        guard game.team?.id != team.id || game.endDate != nil else { return }
        resetTimer()
        currentGame = nil
        resolveOrCreateGame()
    }

    func resolveOrCreateGame() {
        guard currentGame == nil else { return }
        let resolvedTeam = team

        if let openGame = games.first(where: { $0.team?.id == resolvedTeam.id && $0.endDate == nil }) {
            currentGame = openGame
            return
        }

        currentGame = gameManager.createGame(for: resolvedTeam, bench: roster)
    }

    /// Overrides the open Game's settings (never the Team's defaults). A new
    /// Preferred Play Time reaches the Timer display immediately through
    /// `currentGame`, and the Live Activity and its Overtime update here.
    func updateGameSettings(preferredPlayTimeSeconds: Int? = nil, activePlayersCount: Int? = nil) {
        guard let game = currentGame else { return }
        gameManager.updateSettings(
            game: game,
            preferredPlayTimeSeconds: preferredPlayTimeSeconds ?? game.preferredPlayTimeSeconds,
            activePlayersCount: activePlayersCount ?? game.activePlayersCount
        )
        updateLiveActivity()
        if timerViewModel?.isRunning == true {
            scheduleOvertimeUpdate()
        }
    }

    /// Drag-to-reorder within Active or Bench. The top rows are Next Out and
    /// Next Up, so the Live Activity's Swap Recommendation follows the drag.
    func reorderPlayers(
        _ displayedPlayers: [Player], fromOffsets source: IndexSet, toOffset destination: Int,
        role: RotationBucket
    ) {
        guard let game = currentGame else { return }
        gameManager.move(displayedPlayers.map(\.id), fromOffsets: source, toOffset: destination, for: role, in: game)
        updateLiveActivity()
    }

    func toggleTimer() {
        guard let viewModel = timerViewModel else { return }
        if viewModel.isRunning {
            viewModel.pauseTimer()
            cancelOvertimeUpdate()
            updateLiveActivity()
        } else {
            autoActivateInitialPlayersIfNeeded()
            viewModel.startTimer()
            startLiveActivity()
        }
    }

    // "Reset Timer" only resets the running clock, matching its original
    // (pre-#62) behavior - it never ended the old `Session`, and must not end
    // `currentGame` either, or the next `toggleTimer()` would have no game to
    // activate players into (`syncGameToCurrentTeam()` only re-resolves it on
    // appear or when the Current Team changes).
    // Ending a Game's occasion is "Clear Current Session" in SettingsView.
    func resetTimer() {
        guard let viewModel = timerViewModel else { return }
        viewModel.resetTimer()
        endLiveActivity()
    }

    private func autoActivateInitialPlayersIfNeeded() {
        guard let game = currentGame, activePlayers.isEmpty else { return }
        let allFilteredPlayers = activePlayers + benchedPlayers + temporarilyOutPlayers
        let maxActive = game.activePlayersCount
        let playersToActivate = min(maxActive, allFilteredPlayers.count)
        for index in 0..<playersToActivate where index < allFilteredPlayers.count {
            let player = allFilteredPlayers[index]
            do {
                try gameManager.transition(playerId: player.id, to: .active, in: game)
            } catch {
                assertionFailure(
                    "GameManager.transition failed: \(error)"
                )
            }
        }
    }

    private func updatePlayerTimes() {
        let now = Date()
        if let game = currentGame {
            game.duration = now.timeIntervalSince(game.startDate)
        }
        checkPreferredTimeAlert()
    }

    private func checkPreferredTimeAlert() {
        guard let timerElapsed = timerViewModel?.elapsedTime else { return }
        let limit = currentGame?.preferredPlayTimeSeconds ?? team.preferredPlayTimeSeconds
        let preferredTime = TimeInterval(limit)
        if preferredTime > 0, timerElapsed == preferredTime {
            triggerPreferredTimeAlert()
        }
    }

    func performAutomaticSubstitution() {
        guard
            let playerToSubOut = activePlayers.first,
            let playerToSubIn = benchedPlayers.first
        else { return }
        performSubstitution(subOut: playerToSubOut, subIn: playerToSubIn)
    }

    func performManualSubstitution(subOut: Player, subIn: Player, incomingPosition: String? = nil) {
        performSubstitution(subOut: subOut, subIn: subIn, incomingPosition: incomingPosition)
        activeSheet = nil
    }

    private func performSubstitution(subOut: Player, subIn: Player, incomingPosition: String? = nil) {
        let wasRunning = timerViewModel?.isRunning ?? false

        if wasRunning {
            timerViewModel?.pauseTimer()
        }

        if let game = currentGame {
            do {
                try gameManager.manualSubstitution(
                    outgoing: subOut.id, incoming: subIn.id, game: game, incomingPosition: incomingPosition
                )
            } catch {
                assertionFailure(
                    "GameManager.manualSubstitution failed: \(error)"
                )
            }
        }

        timerViewModel?.resetTimer()

        if wasRunning {
            timerViewModel?.startTimer()
        }

        provideHapticFeedback()
        updateLiveActivity()
        if wasRunning {
            scheduleOvertimeUpdate()
        }
    }

    func activatePlayer(_ player: Player, position: String? = nil) {
        guard let game = currentGame else { return }
        do {
            try gameManager.transition(playerId: player.id, to: .active, in: game, position: position)
        } catch {
            assertionFailure("GameManager.transition failed: \(error)")
        }
        updateLiveActivity()
    }

    func markPlayerTemporarilyOut(_ player: Player) {
        guard let game = currentGame else { return }
        try? gameManager.transition(playerId: player.id, to: .temporarilyOut, in: game)
        updateLiveActivity()
    }

    /// Creates a `Player` with no `RosterMembership` and puts them at the back
    /// of the current Game's Bench, as an Ad-hoc Player for this Game only.
    func addAdHocPlayer(named name: String) {
        guard let game = currentGame else { return }
        let player = Player(name: name)
        modelContext.insert(player)
        do {
            try gameManager.addAdHocPlayer(player, to: game)
        } catch {
            assertionFailure("GameManager.addAdHocPlayer failed: \(error)")
        }
        updateLiveActivity()
    }

    func returnPlayerToBench(_ player: Player) {
        guard let game = currentGame else { return }
        try? gameManager.transition(playerId: player.id, to: .benched, in: game)
        updateLiveActivity()
    }

    private func triggerPreferredTimeAlert() {
        UINotificationFeedbackGenerator().notificationOccurred(.warning)
    }

    private func provideHapticFeedback() {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
    }

    private func startLiveActivity() {
        guard let game = currentGame else { return }
        if #available(iOS 16.2, *) {
            let sessionName: String
            let formatter = DateFormatter()
            formatter.dateFormat = "MMM d, h:mm a"
            sessionName = formatter.string(from: game.startDate)

            LiveActivityManager.shared.startActivity(
                sessionName: sessionName,
                isRunning: timerViewModel?.isRunning ?? false,
                timerStartDate: timerViewModel?.timerStartDate ?? Date(),
                accumulatedTime: timerViewModel?.accumulatedTime ?? 0,
                preferredPlayTimeSeconds: game.preferredPlayTimeSeconds,
                activePlayersCount: activePlayers.count,
                benchedPlayersCount: benchedPlayers.count,
                subOutPlayerName: activePlayers.first?.name,
                subInPlayerName: benchedPlayers.first?.name
            )
            scheduleOvertimeUpdate()
        }
    }

    private func updateLiveActivity() {
        guard let game = currentGame else { return }
        if #available(iOS 16.2, *) {
            LiveActivityManager.shared.updateActivity(
                isRunning: timerViewModel?.isRunning ?? false,
                timerStartDate: timerViewModel?.timerStartDate ?? Date(),
                accumulatedTime: timerViewModel?.accumulatedTime ?? 0,
                preferredPlayTimeSeconds: game.preferredPlayTimeSeconds,
                activePlayersCount: activePlayers.count,
                benchedPlayersCount: benchedPlayers.count,
                subOutPlayerName: activePlayers.first?.name,
                subInPlayerName: benchedPlayers.first?.name
            )
        }
    }

    private func endLiveActivity() {
        if #available(iOS 16.2, *) {
            cancelOvertimeUpdate()
            LiveActivityManager.shared.endActivity()
        }
    }

    private func scheduleOvertimeUpdate() {
        cancelOvertimeUpdate()

        guard let game = currentGame else { return }
        let preferredSeconds = game.preferredPlayTimeSeconds
        guard preferredSeconds > 0 else { return }

        // Elapsed including the running segment, so a Preferred Play Time
        // changed mid-run (#94) still lands the update on the Overtime instant.
        let accumulated = timerViewModel?.accumulatedTime ?? 0
        let runningSegment = timerViewModel?.timerStartDate.map { Date().timeIntervalSince($0) } ?? 0
        let delay = TimeInterval(preferredSeconds) - accumulated - runningSegment
        guard delay > 0 else { return }

        let work = DispatchWorkItem { [self] in
            updateLiveActivity()
        }
        overtimeUpdateWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: work)
    }

    private func cancelOvertimeUpdate() {
        overtimeUpdateWork?.cancel()
        overtimeUpdateWork = nil
    }
}

private let previewSchemaModels: [any PersistentModel.Type] = [
    Player.self, Team.self, RosterMembership.self, Game.self, Stint.self
]

#Preview("Empty State") {
    TimerView()
        .modelContainer(for: previewSchemaModels, inMemory: true)
}

private func makeMainTimerPreviewContainer() -> ModelContainer {
    // swiftlint:disable:next force_try
    let container = try! ModelContainer(
        for: Schema(previewSchemaModels),
        configurations: ModelConfiguration(isStoredInMemoryOnly: true)
    )

    let context = container.mainContext

    let team = Team(name: "Dream Team", sport: "Soccer", preferredPlayTimeSeconds: 180, activePlayersCount: 3)
    context.insert(team)

    // Create sample players and memberships
    let names = ["Alice", "Bob", "Charlie", "Diana", "Eve", "Frank"]
    for name in names {
        let player = Player(name: name)
        context.insert(player)
        let membership = RosterMembership(player: player, team: team)
        context.insert(membership)
    }

    return container
}

#Preview("Main Timer View") {
    TimerView()
        .modelContainer(makeMainTimerPreviewContainer())
}
