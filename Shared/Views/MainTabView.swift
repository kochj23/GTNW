//
//  MainTabView.swift
//  Global Thermal Nuclear War
//
//  Modern tabbed interface inspired by NMAPScanner
//  Created by Jordan Koch on 2025-12-03.
//

import SwiftUI

struct MainTabView: View {
    @EnvironmentObject var gameEngine: GameEngine
    @State private var selectedTab = MainTabView.launchTab

    /// `--tab N` (QA / screenshots) opens a game tab directly: 0 Situation Room, 5 Command, 1 Map, 2 Systems, 3 Advisors, 4 Intel.
    static var launchTab: Int {
        let args = CommandLine.arguments
        return args.firstIndex(of: "--tab").flatMap { args.indices.contains($0 + 1) ? Int(args[$0 + 1]) : nil } ?? 0
    }
    @State private var electionShown: Date?
    /// 3.35.0: the conversation with the chief of staff (the 3.34 command box grown up); its transcript is kept per game.
    @StateObject private var chat = ChatSession()

    var body: some View {
        if gameEngine.gameState == nil {
            // Start screen
            ContentView()
                .environmentObject(gameEngine)
        } else {
            // Game tabs
            gameTabs
            // (The minimum window size is set once, at the app root, scaled with the text.)
            .overlay(
                // Crisis Event Overlay
                Group {
                    if let crisis = gameEngine.crisisManager.activeCrisis,
                       let gameState = gameEngine.gameState {
                        DetailedCrisisView(
                            crisis: crisis,
                            gameState: gameState,
                            onResolve: { optionIndex in
                                var mutableState = gameState
                                gameEngine.crisisManager.resolveCrisis(optionIndex: optionIndex, gameState: &mutableState)
                                gameEngine.gameState = mutableState
                            },
                            crisisManager: gameEngine.crisisManager
                        )
                        .transition(.opacity)
                    }
                }
            )
            .sheet(isPresented: $gameEngine.showingVictoryScreen) {
                if let gameState = gameEngine.gameState,
                   let score = gameEngine.finalScore {
                    VictoryScreen(
                        gameState: gameState,
                        victoryType: gameEngine.victoryType,
                        score: score,
                        onNewGame: {
                            gameEngine.returnToStartScreen()
                        },
                        onViewLeaderboard: {
                            gameEngine.showingVictoryScreen = false
                            gameEngine.showingLeaderboard = true
                        }
                    )
                    .interactiveDismissDisabled()  // Prevent accidental dismissal - must click button
                }
            }
            .sheet(isPresented: $gameEngine.showingLeaderboard, onDismiss: {
                // Leaderboard opened from a finished game's result screen: then on to the start screen.
                if gameEngine.gameState?.gameOver == true { gameEngine.returnToStartScreen() }
            }) {
                LeaderboardView()
                    .environmentObject(gameEngine)
            }
            .sheet(item: Binding(
                get: { gameEngine.warRoomOpen || gameEngine.spectating ? nil : gameEngine.gameState?.shadow.pendingSettlements.first },
                set: { _ in })) { s in
                if let gs = gameEngine.gameState { SettlementSheet(gameState: gs, settlement: s).environmentObject(gameEngine) }
            }
            .sheet(item: Binding(
                get: { gameEngine.spectating ? nil : gameEngine.gameState?.shadow.lastElection.flatMap { $0.date == electionShown ? nil : $0 } },
                set: { if $0 == nil { electionShown = gameEngine.gameState?.shadow.lastElection?.date } })) { result in
                ElectionNightView(result: result)
            }
            .task(id: gameEngine.gameState != nil) { if gameEngine.gameState != nil { chat.warmUp(); chat.watch(gameEngine) } }   // 3.35.0: load the chat model early
            // 3.40.0: when the turn moves on, the chief of staff says so if a war has the bomb in it or the fallout has climbed.
            .onChange(of: gameEngine.gameState?.turn) { _ in chat.watch(gameEngine) }
            .sheet(isPresented: $gameEngine.commandBoxOpen) {
                ChatView(session: chat).environmentObject(gameEngine)
            }
        }
    }

    /// The game tabs in display order: (tag, title, SF Symbol).
    static let tabs: [(tag: Int, title: String, icon: String)] = [
        (0, "Situation Room", "map.fill"), (5, "Command", "command.circle.fill"), (1, "World Map", "globe"),
        (2, "Systems", "cpu"), (3, "Advisors", "person.3.fill"), (4, "Intelligence", "eye.fill"),
    ]

    @ViewBuilder
    private func tabContent(_ tag: Int, _ gameState: GameState) -> some View {
        switch tag {
        // The Situation Room: map, advisors, dossier, escalation ladder, news (home screen)
        case 0: SituationRoomView(gameState: gameState).environmentObject(gameEngine)
        // Unified Command Center (Commands + Terminal + Event Log)
        case 5: UnifiedCommandCenter().environmentObject(gameEngine)
        case 1: SimpleModernWorldMap(gameState: gameState).environmentObject(gameEngine)
        case 2: SystemsView(gameEngine: gameEngine)
        case 3: AdvisorGridView(advisors: gameState.advisors).environmentObject(gameEngine)
        default: IntelligenceView().environmentObject(gameEngine)
        }
    }

    @ViewBuilder
    private var gameTabs: some View {
        if let gameState = gameEngine.gameState {
            #if os(macOS)
            // macOS draws TabView's strip natively at a fixed size; this bar uses the scaled fonts instead.
            VStack(spacing: 0) {
                if gameEngine.spectating { SpectatorBar() }
                GameTabBar(selection: $selectedTab)
                FalloutGauge(gameState: gameState, chat: chat)
                tabContent(selectedTab, gameState)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            #else
            TabView(selection: $selectedTab) {
                ForEach(Self.tabs, id: \.tag) { tab in
                    tabContent(tab.tag, gameState)
                        .tabItem { Label(tab.title, systemImage: tab.icon) }
                        .tag(tab.tag)
                }
            }
            .safeAreaInset(edge: .top) {
                VStack(spacing: 0) {
                    if gameEngine.spectating { SpectatorBar() }
                    FalloutGauge(gameState: gameState, chat: chat)
                }
            }
            #endif
        }
    }
}

/// 3.40.0: the fallout gauge, on every tab: how far the world is from the line past which the game is lost for everyone,
/// and the chief of staff's last unasked warning (click it to talk to him).
struct FalloutGauge: View {
    @ObservedObject var gameState: GameState
    @ObservedObject var chat: ChatSession
    @EnvironmentObject var gameEngine: GameEngine

    var body: some View {
        let r = gameState.globalRadiation, level = FalloutWatch.level(r)
        let color = level == .critical ? GTNWColors.terminalRed : level == .elevated ? GTNWColors.terminalAmber : GTNWColors.terminalGreen
        HStack(spacing: FontScale.of(8)) {
            Text(verbatim: "☢ FALLOUT \(r)/\(FalloutWatch.limit)" + (level == .critical ? " · CRITICAL" : level == .elevated ? " · ELEVATED" : ""))
                .font(ThemeFont.mono(11, .bold)).foregroundColor(color)
                .fixedSize()
            ProgressView(value: FalloutWatch.share(r)).tint(color).frame(width: FontScale.w(140))
                .accessibilityHidden(true)
            if let alert = chat.alert {
                Button { gameEngine.commandBoxOpen = true } label: {
                    Text(verbatim: "CHIEF OF STAFF: \(alert)").font(ThemeFont.mono(11)).foregroundColor(GTNWColors.neonCyan)
                        .lineLimit(1).truncationMode(.tail)
                }
                .buttonStyle(.plain)
                .help("Open the conversation with your chief of staff")
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 10).padding(.vertical, 3)
        .frame(maxWidth: .infinity)
        .background(Color.black.opacity(0.35))
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Global fallout \(r) of \(FalloutWatch.limit)")
    }
}

/// 3.25.0: shown while watching AI vs AI. Speed, pause / resume, and taking over the seat.
struct SpectatorBar: View {
    @EnvironmentObject var gameEngine: GameEngine

    var body: some View {
        HStack(spacing: FontScale.of(14)) {
            Text("👁 SPECTATING · AI VS AI")
                .font(.scaled(size: 14, weight: .bold, design: .monospaced))
                .foregroundColor(.black)
            Text(gameEngine.spectatorPaused ? "PAUSED" : "Turn \(gameEngine.gameState?.turn ?? 0) · AI vs AI")
                .font(.scaled(size: 12, design: .monospaced))
                .foregroundColor(.black.opacity(0.75))
            Spacer()
            ScaledSegmentedPicker(selection: $gameEngine.spectatorDelay,
                                  options: GameEngine.spectatorSpeeds.map { ($0.delay, $0.label) })
                .fixedSize()
            Button(gameEngine.spectatorPaused ? "▶ RESUME" : "⏸ PAUSE") { gameEngine.spectatorPaused.toggle() }
            Button("🎮 TAKE THE SEAT") { gameEngine.takeSeat() }
        }
        .font(.scaled(size: 12, design: .monospaced))
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(GTNWColors.terminalAmber)
    }
}

#if os(macOS)
/// The macOS game tab bar: one themed button per tab, text scaled with `FontScale`.
struct GameTabBar: View {
    @Binding var selection: Int

    var body: some View {
        HStack(spacing: 4) {
            ForEach(MainTabView.tabs, id: \.tag) { tab in
                let on = tab.tag == selection
                Button { selection = tab.tag } label: {
                    Label(tab.title, systemImage: tab.icon)
                        .font(ThemeFont.mono(11, on ? .bold : .regular))
                        .lineLimit(1)
                        .fixedSize()
                        .padding(.horizontal, 10).padding(.vertical, 4)
                        .foregroundColor(on ? (Theme.isRetro ? .black : .white) : (Theme.isRetro ? EGA.lightGray : .secondary))
                        .background(
                            RoundedRectangle(cornerRadius: Theme.isRetro ? 0 : 6)
                                .fill(on ? (Theme.isRetro ? EGA.lightGray : Color.accentColor.opacity(0.8)) : Color.clear)
                        )
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(on ? .isSelected : [])
            }
        }
        .padding(4)
        .frame(maxWidth: .infinity)
        .background(Theme.isRetro ? EGA.blue : Color.black.opacity(0.35))
    }
}
#endif

// MARK: - Intelligence View (New)

struct IntelligenceView: View {
    @EnvironmentObject var gameEngine: GameEngine

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                if let gameState = gameEngine.gameState {
                    // Header
                    Text("🔍 INTELLIGENCE BRIEFING")
                        .font(.scaled(size: 32, weight: .bold, design: .monospaced))
                        .foregroundColor(AppSettings.terminalGreen)
                        .padding()

                    // World Status
                    intelligenceCard(title: "GLOBAL STATUS") {
                        VStack(alignment: .leading, spacing: 10) {
                            statRow("Active Wars", value: "\(gameState.activeWars.count)")
                            statRow("Nuclear Powers", value: "\(gameState.countries.filter { $0.nuclearStatus != .none }.count)")
                            statRow("Total Warheads", value: "\(gameState.countries.reduce(0) { $0 + $1.nuclearWarheads })")
                            statRow("Global Radiation", value: "\(gameState.globalRadiation)")
                            statRow("Total Casualties", value: gameState.totalCasualties.formatted())
                            statRow("Treaties Active", value: "\(gameState.treaties.count)")
                        }
                    }

                    // Active Wars
                    if !gameState.activeWars.isEmpty {
                        intelligenceCard(title: "ACTIVE CONFLICTS") {
                            VStack(alignment: .leading, spacing: 10) {
                                ForEach(gameState.activeWars) { war in
                                    warRow(war: war, gameState: gameState)
                                }
                            }
                        }
                    }

                    // Nuclear Powers
                    intelligenceCard(title: "NUCLEAR CAPABILITIES") {
                        VStack(alignment: .leading, spacing: 10) {
                            ForEach(gameState.countries.filter { $0.nuclearWarheads > 0 }.sorted { $0.nuclearWarheads > $1.nuclearWarheads }) { country in
                                HStack {
                                    Text(country.flag)
                                        .font(.scaled(size: 24))
                                    Text(country.name)
                                        .font(.scaled(size: 14, weight: .semibold, design: .monospaced))
                                        .foregroundColor(AppSettings.terminalGreen)
                                    Spacer()
                                    Text("☢️ \(country.nuclearWarheads)")
                                        .font(.scaled(size: 14, design: .monospaced))
                                        .foregroundColor(AppSettings.terminalRed)
                                }
                                .padding(.vertical, 5)
                            }
                        }
                    }

                    // Diplomatic Relations
                    if let player = gameState.getPlayerCountry() {
                        intelligenceCard(title: "DIPLOMATIC RELATIONS") {
                            VStack(alignment: .leading, spacing: 10) {
                                ForEach(gameState.countries.filter { !$0.isPlayerControlled && !$0.isDestroyed }.sorted {
                                    (player.diplomaticRelations[$0.id] ?? 0) > (player.diplomaticRelations[$1.id] ?? 0)
                                }) { country in
                                    let relation = player.diplomaticRelations[country.id] ?? 0
                                    HStack {
                                        Text(country.flag)
                                            .font(.scaled(size: 20))
                                        Text(country.name)
                                            .font(.scaled(size: 12, weight: .semibold, design: .monospaced))
                                            .foregroundColor(AppSettings.terminalGreen)
                                        Spacer()
                                        Text(relationshipText(relation))
                                            .font(.scaled(size: 12, design: .monospaced))
                                            .foregroundColor(relationshipColor(relation))
                                        Text("\(relation > 0 ? "+" : "")\(relation)")
                                            .font(.scaled(size: 12, weight: .bold, design: .monospaced))
                                            .foregroundColor(relationshipColor(relation))
                                    }
                                    .padding(.vertical, 3)
                                }
                            }
                        }
                    }
                }
            }
            .padding()
        }
        .background(AppSettings.terminalBackground)
    }

    private func intelligenceCard<Content: View>(title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 15) {
            Text(title)
                .font(.scaled(size: 18, weight: .bold, design: .monospaced))
                .foregroundColor(AppSettings.terminalAmber)

            content()
        }
        .padding()
        .background(Color.black.opacity(0.5))
        .border(AppSettings.terminalGreen, width: 2)
        .padding(.horizontal)
    }

    private func statRow(_ label: String, value: String) -> some View {
        HStack {
            Text(label + ":")
                .font(.scaled(size: 14, design: .monospaced))
                .foregroundColor(AppSettings.terminalAmber)
            Spacer()
            Text(value)
                .font(.scaled(size: 14, weight: .bold, design: .monospaced))
                .foregroundColor(AppSettings.terminalGreen)
        }
    }

    private func warRow(war: War, gameState: GameState) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack {
                if let aggressor = gameState.getCountry(id: war.aggressor),
                   let defender = gameState.getCountry(id: war.defender) {
                    Text("\(aggressor.flag) \(aggressor.name)")
                        .font(.scaled(size: 14, design: .monospaced))
                        .foregroundColor(AppSettings.terminalRed)
                    Text("⚔️")
                    Text("\(defender.flag) \(defender.name)")
                        .font(.scaled(size: 14, design: .monospaced))
                        .foregroundColor(AppSettings.terminalRed)
                }
            }
            Text("Intensity: \(String(repeating: "▮", count: war.intensity)) (\(war.intensity)/10)")
                .font(.scaled(size: 12, design: .monospaced))
                .foregroundColor(AppSettings.terminalAmber)
            Text("Since \(gameState.dateLabel(forTurn: war.startTurn))")
                .font(.scaled(size: 10, design: .monospaced))
                .foregroundColor(AppSettings.terminalGreen)
        }
        .padding(.vertical, 5)
    }

    private func relationshipText(_ value: Int) -> String {
        switch value {
        case 75...: return "Allied"
        case 50..<75: return "Friendly"
        case 25..<50: return "Cooperative"
        case -25..<25: return "Neutral"
        case -50..<(-25): return "Tense"
        case -75..<(-50): return "Hostile"
        default: return "Enemies"
        }
    }

    private func relationshipColor(_ value: Int) -> Color {
        switch value {
        case 50...: return AppSettings.terminalGreen
        case 0..<50: return .cyan
        case -50..<0: return AppSettings.terminalAmber
        default: return AppSettings.terminalRed
        }
    }
}

#Preview {
    MainTabView()
        .environmentObject(GameEngine())
}
