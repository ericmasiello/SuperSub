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
    case manualSubstitution(playerToSubOut: Player)
    case gameSettings
    case addAdHocPlayer

    var id: String {
        switch self {
        case .gameSettings:
            "gameSettings"
        case .addAdHocPlayer:
            "addAdHocPlayer"
        case .manualSubstitution(let player):
            "manualSubstitution-\(player.id)"
        }
    }
}

// This view's `body` and its state-management helpers exceed the default
// 250-line ceiling; extracting further is future work, not this ticket.
// swiftlint:disable:next type_body_length
struct TimerView: View {
    /// The screen's title: the large title, the small one that replaces it
    /// in the bar, and the hidden copy measured to time that swap.
    private static let title: LocalizedStringKey = "Super Sub"

    @Environment(\.modelContext) private var modelContext
    @Environment(\.scenePhase) private var scenePhase
    @CurrentTeam private var team: Team
    @Query private var games: [Game]
    @Query private var allPlayers: [Player]

    @State var timerViewModel: TimerViewModel?
    @State private var activeSheet: TimerSheet?
    @State private var currentGame: Game?
    @State private var showPinnedButton = false
    @State private var overtimeUpdateWork: DispatchWorkItem?
    /// When the app was minimized with the timer running. Running Time pauses
    /// there, so a quit or a shutdown by iOS comes back paused; coming back
    /// to the foreground starts it again from this moment, counting the time
    /// away.
    @State private var minimizedWhileRunningAt: Date?
    /// Reorder mode: the `List` is in edit mode, showing drag handles, only
    /// while this is on. Outside it a long press drags a row (ADR-0017).
    @State private var isReordering = false
    /// How far the `List` has scrolled past its top, and the height of its
    /// timer row; together they decide the navigation bar's title spot.
    @State private var scrolledDistance: CGFloat = 0
    @State private var timerHeaderHeight: CGFloat = 0
    /// The "Super Sub" header's height, so the small title fades in only
    /// once the header is under the bar, at any text size.
    @State private var screenHeaderHeight: CGFloat = 0

    var gameManager: GameManager { GameManager(context: modelContext) }
    var teamManager: TeamManager { TeamManager(context: modelContext) }

    /// Whether the current Game's timer is running.
    private var isRunning: Bool {
        currentGame.map(gameManager.isRunning) ?? false
    }

    /// The primary timer's reading, redrawn on each of the ticker's ticks.
    private var primaryTimerReading: TimeInterval {
        guard let game = currentGame else { return 0 }
        return gameManager.primaryTimerReading(in: game, now: timerViewModel?.now ?? Date())
    }

    /// The Preferred Play Time in force: the current Game's, else the Team's.
    private var preferredPlayTimeSeconds: Int {
        currentGame?.preferredPlayTimeSeconds ?? team.preferredPlayTimeSeconds
    }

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
            .navigationTitle(Self.title)
            // The "Super Sub" header scrolls in the List instead of a large
            // title, so it can take the design system's mark and font (#100).
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { toolbarContent }
            .tint(AthleticColor.primary)
            .onAppear {
                initializeViewModel()
                syncGameToCurrentTeam()
            }
            .onChange(of: scenePhase) { _, phase in
                handleScenePhase(phase)
            }
            .onChange(of: team.id) {
                isReordering = false
                syncGameToCurrentTeam()
            }
            // The Reorder/Done button hides with an empty roster, so leave
            // Reorder mode rather than strand the List in edit mode.
            .onChange(of: roster.isEmpty) { _, isEmpty in
                if isEmpty { isReordering = false }
            }
            .sheet(item: $activeSheet, content: sheetContent)
        }
    }

    @ViewBuilder
    private func sheetContent(_ sheet: TimerSheet) -> some View {
        switch sheet {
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
        if !roster.isEmpty {
            ToolbarItem(placement: .topBarTrailing) {
                Button(isReordering ? "Done" : "Reorder") {
                    withAnimation { isReordering.toggle() }
                }
                .font(isReordering ? .bodyLargeEmphasized : .bodyLarge)
                .foregroundStyle(AthleticColor.primary)
                .accessibilityIdentifier("timer.reorder")
            }
        }
        ToolbarItem(placement: .topBarTrailing) {
            Button {
                activeSheet = .gameSettings
            } label: {
                Label("This Game", systemImage: "slider.horizontal.3")
                    .foregroundStyle(AthleticColor.primary)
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
                    .font(.bodyLargeEmphasized)
                    .lineLimit(1)
                Image(systemName: "chevron.up.chevron.down")
                    .imageScale(.small)
                    .accessibilityHidden(true)
            }
            .foregroundStyle(AthleticColor.primary)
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
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(AthleticColor.surface)
    }

    private var mainTimerView: some View {
        ScrollViewReader { scrollProxy in
            scrollableContent(scrollProxy: scrollProxy)
        }
    }

    /// One `List` holds the whole screen, so the timer, Active, Bench and
    /// Temporarily Out scroll together (#41). It is in edit mode only in
    /// Reorder mode. Nothing here changes the `List`'s insets while it
    /// scrolls: the compact play time lives in the navigation bar's title
    /// spot, so a fast fling back to the top settles in one motion.
    private func scrollableContent(scrollProxy: ScrollViewProxy) -> some View {
        List {
            timerHeaderRow
            activePlayersSection
            benchSection
            if !temporarilyOutPlayers.isEmpty {
                temporarilyOutSection
            }
        }
        .timerListStyle(editMode: isReordering ? .active : .inactive)
        .onScrollGeometryChange(
            for: CGFloat.self,
            of: { $0.contentOffset.y + $0.contentInsets.top },
            action: { _, distance in scrolledDistance = distance }
        )
        .toolbar {
            // `.title` is the small title's own spot, leading-aligned, so the
            // play time takes the title's place without moving sideways.
            ToolbarItem(placement: .title) {
                navigationTitleContent(scrollProxy: scrollProxy)
            }
        }
        .safeAreaInset(edge: .bottom) {
            pinnedSubstituteButton
                .opacity(showPinnedButton ? 1 : 0)
                .offset(y: showPinnedButton ? 0 : 40)
        }
        .onAppear(perform: animatePinnedButtonIn)
    }

    /// The "Super Sub" header and the timer card, as the `List`'s first
    /// row. Once it has scrolled out of view, the navigation bar shows the
    /// play time, and tapping that scrolls back here.
    private var timerHeaderRow: some View {
        VStack(alignment: .leading, spacing: 16) {
            TimerScreenHeader(title: Self.title)
                // The header stands in for the large title, so its height
                // times the small title's fade at any text size.
                .onGeometryChange(for: CGFloat.self, of: \.size.height) { screenHeaderHeight = $0 }
            timerCard
        }
        .padding(.top, 8)
        .padding(.bottom, 8)
        .onGeometryChange(for: CGFloat.self, of: \.size.height) { timerHeaderHeight = $0 }
        .id("timerControls")
        .plainTimerRow()
        .moveDisabled(true)
    }

    /// The navigation bar's title spot: nothing at the top, "Super Sub" once
    /// the large title scrolls under the bar, then the play time once the
    /// full timer scrolls away, cross-fading in the same place.
    private func navigationTitleContent(scrollProxy: ScrollViewProxy) -> some View {
        let title = TimerNavigationTitle(
            scrolledDistance: Double(scrolledDistance), timerHeight: Double(timerHeaderHeight),
            largeTitleTextHeight: Double(screenHeaderHeight)
        )
        let elapsed = primaryTimerReading
        let isOvertime = PlayTimeStatus(elapsed: elapsed, preferredPlayTimeSeconds: preferredPlayTimeSeconds).isOvertime
        // Each item leaves the view while it's invisible, so VoiceOver and
        // UI tests only find what's on screen.
        return ZStack(alignment: .leading) {
            if title.titleOpacity > 0 {
                Text(Self.title)
                    .font(.bodyLargeEmphasized)
                    .foregroundStyle(AthleticColor.primary)
                    .opacity(title.titleOpacity)
            }
            if title.showsPlayTime {
                Button {
                    withAnimation { scrollProxy.scrollTo("timerControls", anchor: .top) }
                } label: {
                    Text(TimeFormatter.format(elapsed))
                        .font(.timerMedium)
                        .foregroundStyle(isOvertime ? AthleticColor.error : AthleticColor.onSurface)
                }
                .buttonStyle(.plain)
                .transition(.opacity)
                .accessibilityLabel("Current play time: \(TimeFormatter.format(elapsed))")
                .accessibilityHint("Scrolls back to the full timer")
                .accessibilityIdentifier("timer.navigationPlayTime")
            }
        }
        .animation(.easeInOut(duration: 0.25), value: title.showsPlayTime)
    }

    private func animatePinnedButtonIn() {
        guard !showPinnedButton else { return }
        withAnimation(.easeOut(duration: 0.45).delay(0.15)) {
            showPinnedButton = true
        }
    }

    private var pinnedSubstituteButton: some View {
        substituteButtonSection
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity)
            .background(.ultraThinMaterial)
    }

    private var timerCard: some View {
        TimerCardView(
            currentPlayDuration: primaryTimerReading,
            preferredPlayTimeSeconds: preferredPlayTimeSeconds,
            isRunning: isRunning,
            onToggle: toggleTimer,
            onReset: resetTimer
        )
    }

    private var activePlayersSection: some View {
        let maxActive = currentGame?.activePlayersCount ?? team.activePlayersCount
        return ActivePlayersSectionView(
            players: activePlayers,
            maxActiveCount: maxActive,
            currentPlayDuration: { resolvedCurrentPlayDuration(for: $0, now: $1) },
            isRunning: isRunning,
            preferredPlayTimeSeconds: preferredPlayTimeSeconds,
            onMove: { reorderPlayers(activePlayers, fromOffsets: $0, toOffset: $1, role: .active) },
            currentPosition: { resolvedCurrentPosition(for: $0) },
            isAdHoc: adHocPredicate(),
            onTemporarilyOut: { markPlayerTemporarilyOut($0) },
            onSubOut: { activeSheet = .manualSubstitution(playerToSubOut: $0) }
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
            // Activate stays one tap: the Stint opens with no position.
            onActivatePlayer: { activatePlayer($0) },
            onMove: { reorderPlayers(benchedPlayers, fromOffsets: $0, toOffset: $1, role: .benched) },
            isAdHoc: adHocPredicate(),
            onAddAdHocPlayer: { activeSheet = .addAdHocPlayer },
            onTemporarilyOut: { markPlayerTemporarilyOut($0) }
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

    private func resolvedCurrentPlayDuration(for player: Player, now: Date) -> TimeInterval {
        guard let game = currentGame else { return 0 }
        return gameManager.currentPlayDuration(playerId: player.id, in: game, now: now)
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
            preferredPosition: { preferredPosition(for: $0) },
            isAdHoc: adHocPredicate()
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

    /// `player`'s Preferred Position on the Current Team, offered (never
    /// applied) as a suggestion when putting them in.
    private func preferredPosition(for player: Player) -> String? {
        team.rosterMemberships?.first { $0.player?.id == player.id }?.position
    }
}

extension TimerView {
    func initializeViewModel() {
        if timerViewModel == nil {
            timerViewModel = TimerViewModel()
        }
        timerViewModel?.onTimerTick = { checkPreferredTimeAlert() }
    }

    /// Minimizing pauses Running Time at that moment and coming back starts
    /// it again from there, so the timer keeps running while minimized or
    /// locked, but a quit (or a shutdown by iOS) comes back paused, frozen at
    /// the moment the app was minimized.
    func handleScenePhase(_ phase: ScenePhase) {
        guard let game = currentGame else { return }
        switch phase {
        case .background:
            guard gameManager.isRunning(game) else { return }
            let now = Date()
            gameManager.pauseRunningTime(in: game, at: now)
            minimizedWhileRunningAt = now
            try? modelContext.save()
        case .active:
            guard let minimizedAt = minimizedWhileRunningAt else { return }
            minimizedWhileRunningAt = nil
            gameManager.startRunningTime(in: game, at: minimizedAt)
            timerViewModel?.startTicking()
        default:
            break
        }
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
            resumeTimerState(of: openGame)
            return
        }

        currentGame = gameManager.createGame(for: resolvedTeam, bench: roster)
    }

    /// An open Game found still running when nothing here started it was
    /// left that way by a crash: it comes back paused, as after a quit. The
    /// Live Activity left behind is corrected to match.
    private func resumeTimerState(of game: Game) {
        if gameManager.isRunning(game), timerViewModel?.isTicking != true {
            gameManager.pauseRunningTime(in: game)
        }
        updateLiveActivity()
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
        if isRunning {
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
        guard let game = currentGame else { return }
        if gameManager.isRunning(game) {
            gameManager.pauseRunningTime(in: game)
            timerViewModel?.stopTicking()
            cancelOvertimeUpdate()
            updateLiveActivity()
        } else {
            autoActivateInitialPlayersIfNeeded()
            gameManager.startRunningTime(in: game)
            timerViewModel?.startTicking()
            startLiveActivity()
        }
    }

    // "Reset Timer" zeroes and stops the primary timer and pauses Running
    // Time; it never ends `currentGame`, so Active players' times freeze
    // rather than end. Ending a Game is "Clear Current Session" in SettingsView.
    func resetTimer() {
        if let game = currentGame {
            gameManager.resetPrimaryTimer(in: game)
        }
        timerViewModel?.stopTicking()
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

    private func checkPreferredTimeAlert() {
        let timerElapsed = primaryTimerReading
        let preferredTime = TimeInterval(preferredPlayTimeSeconds)
        if preferredTime > 0, timerElapsed == preferredTime {
            triggerPreferredTimeAlert()
        }
    }

    func performAutomaticSubstitution() {
        guard let game = currentGame, !game.activeOrder.isEmpty, !game.benchOrder.isEmpty else { return }
        performSubstitution {
            do {
                try gameManager.automaticSubstitution(game: game)
            } catch {
                assertionFailure("GameManager.automaticSubstitution failed: \(error)")
            }
        }
    }

    func performManualSubstitution(subOut: Player, subIn: Player, incomingPosition: String? = nil) {
        if let game = currentGame {
            performSubstitution {
                do {
                    try gameManager.manualSubstitution(
                        outgoing: subOut.id, incoming: subIn.id, game: game, incomingPosition: incomingPosition
                    )
                } catch {
                    assertionFailure("GameManager.manualSubstitution failed: \(error)")
                }
            }
        }
        activeSheet = nil
    }

    /// Runs `swap`, which zeroes the primary timer through `GameManager`,
    /// then refreshes the Live Activity.
    private func performSubstitution(_ swap: () -> Void) {
        swap()

        provideHapticFeedback()
        updateLiveActivity()
        if isRunning {
            scheduleOvertimeUpdate()
        }
    }

    func activatePlayer(_ player: Player) {
        guard let game = currentGame else { return }
        do {
            try gameManager.transition(playerId: player.id, to: .active, in: game)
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
            let now = Date()
            let sessionName: String
            let formatter = DateFormatter()
            formatter.dateFormat = "MMM d, h:mm a"
            sessionName = formatter.string(from: game.startDate)

            LiveActivityManager.shared.startActivity(
                sessionName: sessionName,
                isRunning: gameManager.isRunning(game),
                timerStartDate: now,
                accumulatedTime: gameManager.primaryTimerReading(in: game, now: now),
                preferredPlayTimeSeconds: game.preferredPlayTimeSeconds,
                activeCount: activePlayers.count,
                activePlayersCount: game.activePlayersCount,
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
            let now = Date()
            LiveActivityManager.shared.updateActivity(
                isRunning: gameManager.isRunning(game),
                timerStartDate: now,
                accumulatedTime: gameManager.primaryTimerReading(in: game, now: now),
                preferredPlayTimeSeconds: game.preferredPlayTimeSeconds,
                activeCount: activePlayers.count,
                activePlayersCount: game.activePlayersCount,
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

        // Measured in Running Time now, so a Preferred Play Time changed
        // mid-run (#94) still lands the update on the Overtime instant, and a
        // paused timer schedules nothing.
        guard gameManager.isRunning(game) else { return }
        let delay = TimeInterval(preferredSeconds) - gameManager.primaryTimerReading(in: game)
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

#Preview("Main Timer View, Dark") {
    TimerView()
        .modelContainer(makeMainTimerPreviewContainer())
        .preferredColorScheme(.dark)
}
