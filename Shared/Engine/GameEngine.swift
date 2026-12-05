//
//  GameEngine.swift
//  Global Thermal Nuclear War
//
//  Core game engine managing turns, diplomacy, and nuclear war
//  "The only winning move is not to play." - WOPR
//

import Foundation
#if !GTNW_CORE
import os
import Combine
import NovaAIKit
#endif

/// Main game engine - ObservableObject for SwiftUI integration
class GameEngine: ObservableObject {
    @Published var gameState: GameState?
    @Published var logMessages: [LogMessage] = []
    @Published var showingGameOver = false
    @Published var advisors: [Advisor] = []
    @Published var selectedAdvisor: Advisor?
    @Published var crisisManager = CrisisManager()
    @Published var newsManager = NewsManager()
    @Published var leaderboardManager = LeaderboardManager()
    @Published var eventLogger = EventLogger()
    /// The game's AI calls (NovaAIKit via `AppAI`; replies pass `AIOutputSanitizer`).
    @MainActor var aiBackend: GameAI { .shared }
    @Published var showingVictoryScreen = false
    /// True while the War Room sheet is up, so the surrender-terms sheet presents from there instead of the root.
    @Published var warRoomOpen = false
    @Published var showingLeaderboard = false
    @Published var victoryType: VictoryType?
    /// The outcome of the player's last chosen action, for the result pop-up (3.18.11). Transient, not persisted.
    @Published var actionResult: ActionReport?
    @Published var finalScore: GameScore?
    @Published var isProcessingAITurn = false  // Prevent actions during AI processing
    /// 3.34.0: the command box sheet (opened by the prompt line under the map or its shortcut, ⌘K by default).
    @Published var commandBoxOpen = false

    /// When set (the app does this; tests don't), the game autosaves to slot 0 at the end of every turn.
    var autosaveManager: SaveManager? = nil

    /// Durable game state (Games DB + local cache). The app sets it; tests leave it nil or inject one.
    var store: GameStoreService? = nil {
        didSet { if let store { leaderboardManager = LeaderboardManager(records: store.records.leaderboard) } }
    }

    /// The current play session (schema `play` in the Games DB); see PlayHistory.swift.
    var playSession: PlaySessionTracker? = nil

    /// Tell the store a slot file changed, when it lives in the store's slot folder.
    func noteSlotSaved(_ slot: Int, manager: SaveManager) {
        guard let store, manager.folder.standardizedFileURL == store.local.saves.folder.standardizedFileURL else { return }
        store.slotSaved(slot)
    }

    // MARK: - Brain-per-country system

    /// Whose turn it is / what the world is doing. Drives the UI banner and
    /// disables player actions while the world resolves.
    @Published private(set) var turnPhase: TurnPhase = .playerInput

    /// Which brain drives each country. Any country NOT present here defaults to
    /// `.ruleBased` (the player's own country is `.human`). This preserves
    /// existing behavior until the player assigns brains.
    @Published var brainAssignments: [String: AIBrain] = [:]

    /// Transport/timeout settings for remote brains.
    var brainConfig: BrainConfig = .default

    /// Test/override hook: when set, remote brain moves are resolved by this
    /// closure instead of real networking (keeps the turn loop unit-testable and
    /// network-free). Production leaves this nil.
    var brainTransportOverride: (@Sendable (MoveRequest, AIBrain) async -> MoveResponse?)? = nil

    /// Countries whose brain failed/timed out last turn and fell back to rule-based.
    @Published var lastTurnFallbackCountryIDs: Set<String> = []
    /// Each model brain's current strategic intent (hold/build/diplomacy/hostile), for the per-turn switch cap.
    var brainIntents: [String: String] = [:]

    /// 3.25.0 "Watch AI vs AI": the computer plays the player's seat too and the turns run by themselves
    /// (see GameEngineBrains.swift). 3.26.0: recorded as a watch session (player "AI vs AI", `summary.spectator`),
    /// never in the leaderboard, game history, Hall of Infamy or autosave.
    @Published var spectating = false
    @Published var spectatorPaused = false
    /// Seconds between spectated turns (the speed control).
    @Published var spectatorDelay: Double = 2
    var spectatorLoop: Task<Void, Never>? = nil
    /// 3.27.1: the sound cues Watch mode asked for, newest last (bounded; also what the tests read), and when each
    /// sound id last played (so a Max-speed burst of wars does not stack the same clip).
    var watchCues: [String] = []
    var watchCueLastPlayed: [String: Date] = [:]

    /// An armed-but-not-yet-resolved nuclear launch, cancellable via `abortLaunch()`.
    @Published var pendingLaunch: PendingLaunch? = nil

    // Safe feature systems (thread-safe implementations)
    @Published var intelService = SafeIntelligenceService.shared
    @Published var diplomacyService = SafeDiplomacyService.shared
    @Published var nlpProcessor = SafeNLPProcessor.shared

    #if !GTNW_CORE
    private var cancellables = Set<AnyCancellable>()
    #endif

    init() {
        // Engine ready to start game
        // Initialize advisors
        advisors = Advisor.trumpCabinet()
        crisisManager.currentYear = { [weak self] in self?.gameState?.currentYear }
        crisisManager.playerNation = { [weak self] in self?.gameState?.getPlayerCountry() }
        crisisManager.adapt = { [weak self] c in self?.gameState.map { RegimeCapability.adapt(c, in: $0) } ?? c }   // 3.37.0
        crisisManager.shadowChoice = { [weak self] choice, gs in ShadowChoice.apply(choice, engine: self, to: gs) }
        crisisManager.onResolved = { [weak self] crisis, option, worked in
            self?.logCrisisDecision(crisis, option: option, worked: worked)
            if worked, let enemy = crisis.options[option].consequences.warPlanAgainst { self?.executeWarPlan(against: enemy) }
        }

        #if !GTNW_CORE
        // Check the AI backends once (NovaAIKit) and log what the game will use. Not under XCTest: the shared AI is
        // offline there, and a late log line would land in whatever game a test starts next.
        if !AudioGate.underXCTest { Task { @MainActor in
            let ai = AppAI.shared
            await ai.refreshStatus()

            // Log connection status
            if let backend = ai.status.activeBackend {
                addLog("🤖 AI BACKEND: \(backend.rawValue.uppercased())", type: .system)
                addLog("   Model: \(ai.settings.model(for: backend))", type: .info)
                if let host = ai.status.host { addLog("   Host: \(host)", type: .info) }
            } else if !ai.isEnabled {
                addLog("⚪ AI: OFF (Settings → AI)", type: .system)
                addLog("   Using enhanced fallback AI (still challenging!)", type: .info)
            } else {
                addLog("⚪ AI BACKEND: OFFLINE", type: .system)
                addLog("   Using enhanced fallback AI (still challenging!)", type: .info)
                addLog("   To enable: start Ollama or pick a backend in Settings → AI", type: .info)
            }
        } }
        #endif
    }

    // MARK: - Game Lifecycle

    /// Start a new game
    func startNewGame(playerCountryID: String = "USA", difficulty: DifficultyLevel = .normal, administration: Administration? = nil,
                      turnLength: TurnLength = TurnLength.defaultForNewGames(), year: Int? = nil, spectate: Bool = false,
                      seed: UInt64? = nil) {
        spectating = spectate   // before the play session opens: a spectated game never gets one
        // `year` (3.14.0): start on Inauguration Day of that year with its board (tests sweep eras with it).
        let administration = administration ?? year.flatMap { y in Advisor.allAdministrations().last { $0.startYear <= y } }
        gameState = GameState(playerCountryID: playerCountryID, difficultyLevel: difficulty, administration: administration,
                              turnLength: turnLength, startDate: year.map { GameCalendar.date(year: $0, month: 1, day: 20) }, boardYear: year,
                              seed: seed)
        logMessages = []
        showingGameOver = false
        // 3.11.0: another nation's leader gets that nation's real cabinet for the date, and no U.S. presidential elections.
        if playerCountryID != "USA", let gs = gameState, let me = gs.getPlayerCountry() {
            gs.advisors = NationModel.cabinet(for: me, on: gs.currentDate)
            let name = NationModel.leader(for: me, on: gs.currentDate).name
            gs.shadow.playerLeader = name.isEmpty ? nil : name   // 3.37.0: no name on record, no blank leader
            setupShadowSystems(electionsEnabled: false)
        } else {
            setupShadowSystems()
        }
        resetWorldWatch()
        beginPlaySession()

        addLog("WOPR SYSTEM INITIALIZED", type: .system)
        addLog("GREETINGS PROFESSOR FALKEN", type: .system)
        addLog("SHALL WE PLAY A GAME?", type: .system)
        addLog("", type: .system)
        addLog("Game started as \(playerCountryID)", type: .info)
        addLog("Difficulty: \(difficulty.rawValue)", type: .info)
        addLog("DEFCON Level: \(gameState!.defconLevel.description)", type: .info)
        addLog("", type: .system)
        addLog("═══════════════════════════════════════", type: .system)
        addLog("📖 HOW TO PLAY:", type: .info)
        addLog("", type: .system)
        addLog("1. SELECT TARGET: Pick a country from dropdown", type: .info)
        addLog("2. CHOOSE ACTION: Click button (Nuke, War, Alliance, etc.)", type: .info)
        addLog("3. ACTIONS PER TURN: \(turnLength.actionsPerTurn) per \(turnLength.displayName.lowercased()); the turn ends when they're used", type: .info)
        addLog("4. AI RESPONDS: Watch AI countries take their actions", type: .info)
        addLog("5. NEW TURN: The calendar advances one \(turnLength.displayName.lowercased())", type: .info)
        addLog("", type: .system)
        addLog("📅 \(gameState!.currentDateLabel) — elections, budgets and polls follow the calendar.", type: .info)
        addLog("═══════════════════════════════════════", type: .system)
        addLog("", type: .system)
    }

    /// A gameplay roll in 0..<1 from the saved game's RNG (`GameRNG`). With no game loaded there is nothing to decide,
    /// so it returns the midpoint rather than touching an unseeded generator.
    func gameRoll() -> Double {
        guard let gs = gameState else { return 0.5 }
        return Double.random(in: 0..<1, using: &gs.rng)
    }

    /// End the current turn and process AI moves
    func endTurn() {
        Log.engine.trace("========== END TURN CALLED ==========")
        guard let gameState = gameState, !gameState.gameOver else {
            Log.engine.trace("endTurn aborted - no gameState or game over")
            return
        }

        Log.engine.trace("Current turn: \(gameState.turn), incrementing to \(gameState.turn + 1)")

        addLog("", type: .system)
        addLog("", type: .system)
        addLog("═══════════════════════════════════════", type: .system)
        addLog("===== TURN \(gameState.turn + 1) · \(gameState.dateLabel(forTurn: gameState.turn + 1).uppercased()) =====", type: .system)
        addLog("═══════════════════════════════════════", type: .system)
        addLog("", type: .system)

        // 3.16.1: Nova comments once both phases (Shadow world and AI moves) have run, on everything new this turn.
        let seenBeforeTurn = Set(gameState.shadow.ticker.map(\.id))

        // Clear AI summary for new turn
        gameState.aiActionSummary.removeAll()
        gameState.hasUsedActionThisTurn = false

        // Increment turn
        self.gameState?.turn += 1
        Log.engine.trace("Turn incremented to: \(self.gameState?.turn ?? -1)")

        // Process all game systems
        if let gs = self.gameState {
            gs.systems.processTurn(gameState: gs)
        }

        // Shadow systems: calendar events, anxieties, War Room, budget, aid, popularity, elections, advisors
        processShadowTurn()
        addLog("📅 \(gameState.currentDateLabel)", type: .system)

        // Process cyber operations
        processCyberOperations()

        // Process weapons programs
        processWeaponsPrograms()

        // Process AI turns
        addLog("🤖 AI NATIONS TAKING ACTIONS...", type: .info)
        isProcessingAITurn = true
        turnPhase = .resolving

        // Route every country through its assigned brain. Remote brains run
        // CONCURRENTLY off the main actor (no per-country serial sleep); only
        // non-rule-based countries make an LLM/session call. Anything that
        // times out falls back to fast rule-based AI so a turn never hangs.
        Task { @MainActor in
            await processAITurnsWithBrains()
            watchWorld()   // 3.20.0: new wars and changes of power become decisions
            processCommentary(seen: seenBeforeTurn)
            showAISummary()
            isProcessingAITurn = false   // Allow actions again
            turnPhase = .playerInput     // Unmistakable cue: control returns to the player
        }

        // Process nuclear arms race dynamics
        processArmsRace()

        // Update DEFCON level
        updateDEFCON()

        // Check for game over conditions
        checkGameOver()

        // Process consequences of actions
        processConsequences()

        // Check for random crisis events (including alien invasion — very rare)
        checkForCrisis()
        checkForAlienInvasion()

        // Generate news headlines
        generateNews()

        // Process feature systems
        intelService.processTurn()
        diplomacyService.processTurn(countries: gameState.countries, turn: gameState.turn, rng: &gameState.rng)

        // Log new notifications
        logFeatureNotifications()

        // Log system updates
        logSystemUpdates()

        if let manager = autosaveManager, let gs = self.gameState, !gs.gameOver, !spectating {
            do {
                try manager.save(gs, slot: 0)
                noteSlotSaved(0, manager: manager)
            } catch {
                Log.engine.failure("autosave failed: \(error)")
            }
        }
        playSessionTurnEnded()
    }

    private func logFeatureNotifications() {
        // Intel operations
        if intelService.activeOperations.count > 0 {
            addLog("🕵️ Active Intelligence Operations: \(intelService.activeOperations.count)", type: .info)
        }

        // New diplomatic messages
        let unreadMessages = diplomacyService.messages.filter { !$0.read }.count
        if unreadMessages > 0 {
            addLog("📨 New Diplomatic Messages: \(unreadMessages)", type: .info)
        }
    }

    /// Process AI turns with AI Backend (async)
    @MainActor
    private func processAITurnsWithAI() async {
        guard let gameState = gameState else { return }
        guard let backend = aiBackend.activeBackend else { return }

        Log.engine.trace("===== Processing AI Turns with \(backend.rawValue.uppercased()) =====")
        addLog("🤖 Using \(backend.rawValue.uppercased()) AI (Real LLM decisions)...", type: .info)

        for country in gameState.countries where !country.isPlayerControlled && !country.isDestroyed && !country.isTerritory {
            Log.engine.trace("🤖 Calling AI backend for \(country.name)...")

            if let response = await generateCountryDecisionWithAI(country: country, gameState: gameState) {
                Log.engine.trace("🤖 AI response: \(response)")
                let action = parseOllamaDecision(response, country: country, gameState: gameState)
                executeAIAction(action, for: country, reason: response)
            } else {
                Log.engine.failure("⚠️ AI backend failed for \(country.name), using fallback")
                let action = determineAIActionEnhanced(for: country)
                executeAIAction(action, for: country, reason: nil)
            }

            // Small delay between countries
            try? await Task.sleep(nanoseconds: 200_000_000) // 200ms
        }

        Log.engine.trace("===== AI Turns Complete =====")
    }

    /// Generate country decision using AI Backend Manager
    @MainActor
    private func generateCountryDecisionWithAI(country: Country, gameState: GameState) async -> String? {
        let wars = country.atWarWith.sorted().joined(separator: ", ")
        let allies = country.alliances.sorted().joined(separator: ", ")
        let otherCountries = gameState.countries
            .filter { !$0.isPlayerControlled && !$0.isDestroyed && $0.id != country.id }
            .prefix(8)
            .map { $0.name }
            .joined(separator: ", ")

        let systemPrompt = "You are \(country.name)'s strategic AI in a Cold War simulation."

        let prompt = """
        YOUR STATUS:
        - Alignment: \(country.alignment.rawValue)
        - Military: \(Int(country.militaryStrength))
        - Nukes: \(country.nuclearWarheads)
        - At War: \(wars.isEmpty ? "None" : wars)
        - Allies: \(allies.isEmpty ? "None" : allies)
        - Aggression: \(country.aggressionLevel)/10

        WORLD:
        - DEFCON: \(gameState.defconLevel.rawValue)
        - Turn: \(gameState.turn)
        - Wars: \(gameState.activeWars.count)
        - Other nations: \(otherCountries)
        \(HistoricalWars.line(year: gameState.currentYear).map { "- History: \($0)" } ?? "")

        Choose ONE action (respond ONLY in this exact format):
        ACTION: [WAIT / BUILD_MILITARY / BUILD_NUKES / ATTACK [country] / NUKE [country] / ALLY [country]] | REASON: [brief reason]

        Decision:
        """

        do {
            let response = try await aiBackend.generate(
                prompt: prompt,
                systemPrompt: systemPrompt,
                temperature: 0.8,
                maxTokens: 150
            )
            return response
        } catch {
            Log.engine.failure("AI Backend error: \(error)")
            return nil
        }
    }

    /// Process AI turns with fallback (synchronous)
    private func processAITurnsSync() {
        guard let gameState = gameState else { return }

        Log.engine.trace("===== Processing AI Turns with FALLBACK =====")
        addLog("⚪ Using local AI (enhanced rule-based)", type: .info)

        for country in gameState.countries where !country.isPlayerControlled && !country.isDestroyed && !country.isTerritory {
            let action = determineAIActionEnhanced(for: country)
            Log.engine.trace("⚪ FALLBACK decision for \(country.name): \(action)")
            executeAIAction(action, for: country, reason: nil)
        }

        Log.engine.trace("===== Fallback AI Turns Complete =====")
    }

    /// Show AI summary in log
    private func showAISummary() {
        guard let gameState = gameState else { return }

        Log.engine.trace("AI summary has \(gameState.aiActionSummary.count) items")
        if !gameState.aiActionSummary.isEmpty {
            Log.engine.trace("Adding AI summary to log")
            addLog("", type: .system)
            addLog("📊 AI ACTIONS (\(gameState.aiActionSummary.count) countries active):", type: .info)
            for summary in gameState.aiActionSummary {
                addLog("  • \(summary)", type: .info)
            }
            Log.engine.trace("AI summary logged successfully")
        } else {
            Log.engine.trace("No significant AI actions this turn")
            addLog("⚪ AI countries monitoring situation (no major actions)", type: .info)
        }
    }

    /// Generate news headlines for this turn
    private func generateNews() {
        guard let gameState = gameState else { return }
        newsManager.generateNews(from: gameState)
    }

    /// Check for and generate crisis events
    private func checkForCrisis() {
        guard let gameState = gameState else { return }

        // Don't generate crisis if one is already active
        guard crisisManager.activeCrisis == nil else { return }

        // Generate random crisis based on game state
        if let crisis = crisisManager.generateRandomCrisis(gameState: gameState) {
            crisisManager.presentCrisis(crisis)
            addLog("🚨 CRISIS EVENT: \(crisis.title)", type: .critical)
            addLog("   \(Quotations.line(crisis.epigraph))", type: .info)
        }
    }

    // OLD async processAITurns() REMOVED - using processAITurnsSync() now

    /// Parse Ollama's decision response
    private func parseOllamaDecision(_ response: String, country: Country, gameState: GameState) -> AIAction {
        let parts = response.components(separatedBy: "|")
        guard let actionPart = parts.first else { return .wait }

        let actionText = actionPart.replacingOccurrences(of: "ACTION:", with: "").trimmingCharacters(in: .whitespaces)
        let components = actionText.components(separatedBy: " ")
        let verb = components.first?.uppercased() ?? "WAIT"

        switch verb {
        case "ATTACK":
            if components.count > 1, let target = findCountryByName(components[1], in: gameState) {
                return .declareWar(target: target.id)
            }
        case "NUKE":
            if components.count > 1, let target = findCountryByName(components[1], in: gameState) {
                return .launchNuclearStrike(target: target.id, warheads: min(3, country.nuclearWarheads))
            }
        case "ALLY":
            if components.count > 1, let _ = findCountryByName(components[1], in: gameState) {
                return .seekAlliance
            }
        case "BUILD_MILITARY", "BUILD":
            if actionText.contains("NUKE") {
                return .wait // Will handle separately
            }
            return .wait // Will handle separately
        case "BUILD_NUKES":
            return .wait // Will handle separately
        default:
            break
        }

        return .wait
    }

    private func findCountryByName(_ name: String, in gameState: GameState) -> Country? {
        return gameState.resolveCountry(name)
    }

    /// Enhanced AI with 40% attack rates (fallback when Ollama unavailable)
    func determineAIActionEnhanced(for country: Country) -> AIAction {
        guard let gameState = gameState else { return .wait }

        // Difficulty scaling
        let difficultyMultiplier = gameState.difficultyLevel == .hard ? 1.5 : gameState.difficultyLevel == .normal ? 1.0 : 0.7
        let effectiveAggression = min(10, Int(Double(country.aggressionLevel) * difficultyMultiplier))

        // If at war, focus on war
        if !country.atWarWith.isEmpty {
            if country.nuclearWarheads > 0 && gameState.defconLevel.rawValue <= 2 {
                let roll = Int.random(in: 1...100, using: &gameState.rng)
                if roll <= effectiveAggression * 5 {  // 40-50% for aggressive nations
                    if let enemy = country.atWarWith.min() {
                        return .launchNuclearStrike(target: enemy, warheads: min(3, country.nuclearWarheads))
                    }
                }
            }
            return .continuousWar
        }

        // Not at war - decide action
        let actionRoll = Int.random(in: 1...100, using: &gameState.rng)

        // Very aggressive (8-10): 40% attack, 20% build military, 40% wait
        if effectiveAggression >= 8 {
            if actionRoll <= 40 {
                if let target = findWeakTarget(for: country) {
                    return .declareWar(target: target)
                }
            } else if actionRoll <= 60 {
                return .wait // BUILD_MILITARY (handled in executeAIAction)
            }
        }
        // Moderate (5-7): 25% attack
        else if effectiveAggression >= 5 {
            if actionRoll <= 25 {
                if let target = findWeakTarget(for: country) {
                    return .declareWar(target: target)
                }
            } else if actionRoll <= 50 {
                return .wait // BUILD_MILITARY
            }
        }
        // Peaceful (1-4): 10% attack
        else {
            if actionRoll <= 10 {
                if let target = findWeakTarget(for: country) {
                    return .declareWar(target: target)
                }
            }
        }

        return .wait
    }

    /// OLD Determine what action the AI should take (REPLACED)
    private func determineAIAction(for country: Country) -> AIAction {
        guard let gameState = gameState else { return .wait }

        // If already at war, continue war efforts
        if !country.atWarWith.isEmpty {
            // Check if should escalate to nuclear
            if gameState.defconLevel.rawValue <= 2 && country.nuclearWarheads > 0 {
                let shouldLaunch = Int.random(in: 1...100, using: &gameState.rng) <= (country.aggressionLevel / 2)
                if shouldLaunch {
                    if let target = country.atWarWith.min() {
                        return .launchNuclearStrike(target: target, warheads: min(5, country.nuclearWarheads))
                    }
                }
            }
            return .continuousWar
        }

        // Evaluate threats
        let aggressionRoll = Int.random(in: 1...100, using: &gameState.rng)
        let aggressionThreshold = Int(Double(country.aggressionLevel) * gameState.difficultyLevel.aiAggressionMultiplier)

        if aggressionRoll > aggressionThreshold {
            // Peaceful actions
            let peacefulActions: [AIAction] = [.wait, .improveDiplomacy, .seekAlliance]
            return peacefulActions.randomElement(using: &gameState.rng) ?? .wait
        } else {
            // Aggressive actions
            if country.nuclearWarheads > 0 && gameState.defconLevel.rawValue <= 3 {
                // Find hostile nations
                if let hostile = findMostHostileNation(for: country) {
                    return .threatenNuclearStrike(target: hostile)
                }
            }

            // Conventional warfare
            if let target = findWeakTarget(for: country) {
                return .declareWar(target: target)
            }

            return .wait
        }
    }

    /// Execute AI action
    func executeAIAction(_ action: AIAction, for country: Country, reason: String? = nil) {
        guard let gameState = gameState else { return }

        switch action {
        case .wait:
            // Check if should build military/nukes
            let buildRoll = Int.random(in: 1...100, using: &gameState.rng)
            if buildRoll <= 30 && country.gdp >= 0.5 {
                // BUILD MILITARY
                if let countryIndex = gameState.countries.firstIndex(where: { $0.id == country.id }) {
                    gameState.countries[countryIndex].militaryStrength += 100_000
                    gameState.countries[countryIndex].gdp -= 0.5
                    gameState.aiActionSummary.append("\(country.flag) \(country.name) 🪖 built military (+100K)")
                }
            } else if buildRoll <= 40 && country.nuclearWarheads < 100 && country.gdp >= 1.0
                      && gameState.currentYear >= 1945 {  // Nuclear age only — no 1840s nukes
                // BUILD NUKES
                if let countryIndex = gameState.countries.firstIndex(where: { $0.id == country.id }) {
                    gameState.countries[countryIndex].nuclearWarheads += 5
                    gameState.countries[countryIndex].gdp -= 1.0
                    gameState.aiActionSummary.append("\(country.flag) \(country.name) ☢️ built 5 nukes")
                    raiseDEFCON()
                }
            }
            // Don't add to summary if just waiting/monitoring - reduces noise

        case .declareWar(let targetID):
            // 3.29.0: a computer-run nation can only open a war it can physically fight.
            if country.id != gameState.playerCountryID, !Reach.canReach(country.id, targetID, in: gameState) {
                modifyDiplomaticRelation(from: targetID, to: country.id, by: -8)
                gameState.aiActionSummary.append("\(country.flag) \(country.name) 📢 condemns \(getCountry(targetID)?.name ?? targetID) (no way to strike it)")
                break
            }
            // 3.32.0: the cabinet weighs it before it orders it, and a cautious government with a workable cheaper
            // instrument steps back. Obligated wars (an ally already in it) are not reconsidered here.
            if country.id != gameState.playerCountryID, let t = getCountry(targetID),
               !WarCouncil.obligated(country, t, in: gameState),
               let d = deliberateWar(actor: country.id, target: targetID), d.chose != "war" {
                break   // the deliberation is on the record; the war is not
            }
            if holySeeHoldsWar(country.id, targetID) { break }   // 3.37.0: held back by the Holy See's envoys
            declareWar(aggressor: country.id, defender: targetID)
            if let target = getCountry(targetID) {
                eventLogger.log("Declared war on \(target.name)", type: .war, country: country.name, turn: gameState.turn)
                gameState.aiActionSummary.append("\(country.flag) \(country.name) ⚔️ declared war on \(target.flag) \(target.name)")
            }

        case .launchNuclearStrike(let targetID, _) where country.id != gameState.playerCountryID && !Reach.canReach(country.id, targetID, in: gameState):
            break   // 3.29.0: no bomber or missile that reaches
        case .launchNuclearStrike(let targetID, let base):
            // 3.9.0: the computer sizes its own salvo (AttackSizing.aiPreset).
            let warheads = getCountry(targetID).map { AttackSizing.aiWarheads(base, attacker: country, defender: $0) } ?? base
            launchNuclearStrike(from: country.id, to: targetID, warheads: warheads)
            if let target = getCountry(targetID) {
                eventLogger.log("Launched \(warheads) nuclear warheads at \(target.name)", type: .nuclear, country: country.name, turn: gameState.turn)
                gameState.aiActionSummary.append("\(country.flag) \(country.name) ☢️ launched \(warheads) nukes at \(target.flag) \(target.name)")
            }

        case .threatenNuclearStrike(let targetID):
            addLog("\(country.flag) \(country.name) threatens \(getCountry(targetID)?.name ?? "unknown") with nuclear strike!", type: .warning)
            modifyDiplomaticRelation(from: country.id, to: targetID, by: -20)
            raiseDEFCON()
            if let target = getCountry(targetID) {
                eventLogger.log("Threatened \(target.name) with nuclear strike", type: .intel, country: country.name, turn: gameState.turn)
            }

        case .improveDiplomacy:
            // Find country with mediocre relations and improve them
            if let targetID = country.diplomaticRelations.filter({ $0.value > -50 && $0.value < 50 }).keys.sorted().randomElement(using: &gameState.rng) {
                modifyDiplomaticRelation(from: country.id, to: targetID, by: 10)
                addLog("\(country.flag) \(country.name) improves relations with \(getCountry(targetID)?.name ?? "unknown")", type: .info)
                if let target = getCountry(targetID) {
                    eventLogger.log("Improved relations with \(target.name)", type: .diplomacy, country: country.name, turn: gameState.turn)
                }
            }

        case .seekAlliance:
            // Find friendly nation and form alliance
            if let targetID = country.diplomaticRelations.filter({ $0.value > 60 }).keys.sorted().randomElement(using: &gameState.rng),
               !country.alliances.contains(targetID) {
                formAlliance(country1: country.id, country2: targetID)
                if let target = getCountry(targetID) {
                    eventLogger.log("Formed alliance with \(target.name)", type: .diplomacy, country: country.name, turn: gameState.turn)
                }
            }

        case .continuousWar:
            eventLogger.log("Continuing war operations", type: .war, country: country.name, turn: gameState.turn)
        }
    }

    /// Find most hostile nation
    private func findMostHostileNation(for country: Country) -> String? {
        return country.diplomaticRelations
            .sorted { $0.value < $1.value }
            .first?
            .key
    }

    /// Find weak target for potential war
    private func findWeakTarget(for country: Country) -> String? {
        guard let gameState = gameState else { return nil }

        return gameState.countries
            .filter { !$0.isDestroyed && $0.id != country.id && !country.alliances.contains($0.id) }
            .filter { (country.diplomaticRelations[$0.id] ?? 0) < -40 }
            .filter { Reach.canReach(country.id, $0.id, in: gameState) }   // 3.29.0
            .sorted { $0.militaryStrength < $1.militaryStrength }
            .first?
            .id
    }

    // MARK: - Game Actions

    /// Launch nuclear strike
    func launchNuclearStrike(from attackerID: String, to targetID: String, warheads: Int, type: WarheadType? = nil) {
        guard let gameState = gameState else { return }
        gameState.flash([attackerID, targetID], .hostile,
                        "☢️ \(getCountry(attackerID)?.name ?? attackerID) strikes \(getCountry(targetID)?.name ?? targetID)")
        guard let attackerIndex = gameState.countries.firstIndex(where: { $0.id == attackerID }),
              let targetIndex = gameState.countries.firstIndex(where: { $0.id == targetID }) else { return }

        var attacker = gameState.countries[attackerIndex]
        var target = gameState.countries[targetIndex]

        // Check if attacker has warheads
        guard attacker.nuclearWarheads >= warheads else {
            addLog("❌ \(attacker.name) doesn't have enough warheads!", type: .error)
            return
        }
        if attackerID == gameState.playerCountryID {   // 3.36.0: the record (a friend? the surrendered?)
            notePlayerNuke(targetID: targetID, relation: attacker.diplomaticRelations[targetID] ?? 0)
        }
        watchCue("sfx.nuke_strike")                              // 3.27.1: Watch mode hears the launch...
        watchCue("sfx.nuke_city", after: 1.5)                    // ...and the detonation

        // Calculate SDI interception if target has defensive system
        var interceptedWarheads = 0
        var penetratingWarheads = warheads

        // 3.18.17: an early-warning satellite gives the player advance launch detection — defensive coverage even
        // without SDI, and a boost on top of it. With no warning sat this is identical to the old SDI-only path.
        let warningSat = target.id == gameState.playerCountryID && (gameState.shadow.satellites["warning"] ?? 0) > 0
        if target.hasSDI || warningSat {
            let coveragePct = SpaceDefense.coverage(baseSDI: target.hasSDI ? target.sdiCoverage : 0, warningSat: warningSat)
            let interceptRate = target.hasSDI ? target.sdiInterceptionRate : SpaceDefense.warningOnlyInterceptRate
            addLog("", type: .system)
            addLog(target.hasSDI ? "🛰️ SDI SYSTEM ACTIVATED" : "🛰️ EARLY-WARNING SATELLITE: launch detected", type: .warning)
            addLog("Incoming warheads: \(warheads)", type: .info)
            addLog("Coverage: \(Int(coveragePct))%", type: .info)
            addLog("Interception Rate: \(interceptRate)%", type: .info)

            // Calculate how many warheads are covered, then roll for interception on them
            let coveredWarheads = Int(Double(warheads) * (coveragePct / 100.0))
            let uncoveredWarheads = warheads - coveredWarheads
            for _ in 0..<coveredWarheads {
                if Int.random(in: 1...100, using: &gameState.rng) <= interceptRate { interceptedWarheads += 1 }
            }
            penetratingWarheads = uncoveredWarheads + (coveredWarheads - interceptedWarheads)

            addLog("", type: .system)
            addLog("🎯 INTERCEPTION RESULTS:", type: .info)
            addLog("  Tracked warheads: \(coveredWarheads)", type: .info)
            addLog("  Intercepted: \(interceptedWarheads)", type: .info)
            addLog("  Untracked: \(uncoveredWarheads)", type: .warning)
            addLog("  PENETRATING TARGET: \(penetratingWarheads)", type: .critical)

            // A saturation attack degrades the SDI hardware (not the satellite).
            if penetratingWarheads > 5 && target.hasSDI {
                target.sdiCoverage = max(0, target.sdiCoverage - 10)
                target.sdiInterceptionRate = max(0, target.sdiInterceptionRate - 5)
                addLog("⚠️ SDI system degraded by saturation attack", type: .warning)
                addLog("  New coverage: \(target.sdiCoverage)%", type: .warning)
                addLog("  New interception: \(target.sdiInterceptionRate)%", type: .warning)
            }
        }

        // 3.36.0: the President's missile shield stops a fixed share of what is still coming.
        penetratingWarheads -= missileShieldIntercepts(target: target.id, incoming: penetratingWarheads)

        // Warhead generation scales the strike (3.18.x): thermonuclear megatons are far deadlier; a neutron bomb
        // kills people but spares the buildings and leaves little lasting fallout.
        let warhead = type ?? WarheadType.standard(for: gameState.currentYear)
        let casualties = Int(Double(penetratingWarheads) * 1_000_000.0 * warhead.casualtyMult)
        let radiationSpread = Int(Double(penetratingWarheads * 10) * warhead.falloutMult)
        addLog(warhead == .neutron ? "☢️ NEUTRON strike — lethal radiation, minimal blast, buildings left standing"
             : warhead == .thermonuclear ? "☢️ THERMONUCLEAR (megaton) strike" : "☢️ FISSION (atomic) strike", type: .critical)

        // Update attacker
        attacker.nuclearWarheads -= warheads
        gameState.countries[attackerIndex] = attacker

        // Update target
        target.damageLevel += Int(Double(penetratingWarheads * 10) * warhead.blastMult)
        target.radiationLevel += radiationSpread
        if target.damageLevel >= 100 {
            target.isDestroyed = true
        }
        gameState.countries[targetIndex] = target

        // Record strike
        let strike = NuclearStrike(
            attacker: attackerID,
            target: targetID,
            warheadsUsed: warheads,
            turn: gameState.turn,
            casualties: casualties,
            radiationSpread: radiationSpread
        )
        gameState.nuclearStrikes.append(strike)

        // Update global stats
        gameState.totalCasualties += casualties
        gameState.globalRadiation += radiationSpread

        // Set DEFCON 1
        gameState.defconLevel = .defcon1

        // Public reaction to using the bomb, by era and context — the nuclear taboo (3.18.x). Truman in '45 pays
        // little; a peacetime first strike in the 2000s is ruinous; retaliation after being hit is cheapest.
        if attackerID == gameState.playerCountryID {
            let retaliating = gameState.nuclearStrikes.contains { $0.attacker == targetID && $0.target == attackerID }
            let context = EraMood.useContext(atWar: attacker.atWarWith.contains(targetID), retaliating: retaliating)
            let hit = EraMood.nuclearTaboo(year: gameState.currentYear) * context * Double(penetratingWarheads) * 2
            gameState.shadow.moveApproval(-hit, because: "the nuclear strike on \(getCountry(targetID)?.name ?? targetID)")
        }

        // Domestic fallout and casualties among the cabinet
        if attackerID == gameState.playerCountryID {
            recordPlayerAction(rung: .nuclear, hostile: true, detected: true)
            gameState.nukesLaunched += 1
            gameState.totalWarheadsLaunched += warheads
        }
        gameState.shadow.post("Nuclear detonation: \(attacker.name) strikes \(target.name).", date: gameState.currentDate, severity: 3)
        if targetID == gameState.playerCountryID { homelandStruck() }
        for i in gameState.countries.indices where !gameState.countries[i].isDestroyed {
            gameState.countries[i].profile.anxieties.nuclear += gameState.countries[i].id == targetID ? 60 : 15
        }

        addLog("", type: .system)
        addLog("☢️  NUCLEAR STRIKE DETECTED ☢️", type: .critical)
        addLog("\(attacker.flag) \(attacker.name) launches \(warheads) nuclear warhead(s) at \(target.flag) \(target.name)", type: .critical)
        addLog("Estimated casualties: \(casualties.formatted())", type: .critical)
        addLog("Radiation spread: +\(radiationSpread) points", type: .critical)
        addLog("Target damage: \(target.damageLevel)%", type: .critical)

        if target.isDestroyed {
            addLog("💀 \(target.flag) \(target.name) has been DESTROYED", type: .critical)
        }

        // Check for retaliation
        if !target.isDestroyed && target.nuclearWarheads > 0 {
            addLog("", type: .system)
            addLog("⚠️  RETALIATION IMMINENT ⚠️", type: .warning)

            // AI will retaliate
            if !target.isPlayerControlled {
                let retaliationWarheads = min(warheads * 2, target.nuclearWarheads)
                GameScheduler.after(1.0) { [weak self] in
                    self?.launchNuclearStrike(from: targetID, to: attackerID, warheads: retaliationWarheads)
                }
            }
        }

        self.gameState = gameState
        nuclearAftermath(attacker: attackerID, target: targetID, radiation: radiationSpread, casualties: casualties)   // 3.36.0

        // Trigger MAD (Mutually Assured Destruction) chain
        checkMAD()
    }

    /// Declare war between countries. 3.32.0: a computer-run nation deliberates first (WarCouncil) and may step
    /// back; every declaration states a reason and declares the test by which it will call the war finished.
    /// `scripted` is for wars the record itself fought (a scenario's events, a historical rivalry, an absorption):
    /// they are not deliberated and the world does not react twice to their reasons.
    func declareWar(aggressor: String, defender: String, scripted: Bool = false) {
        guard let gameState = gameState else { return }
        guard let aggressorCountry = getCountry(aggressor),
              let defenderCountry = getCountry(defender) else { return }
        // 3.28.0: already at war: nothing to declare (no second war record, no second DEFCON step).
        if aggressorCountry.atWarWith.contains(defender) { return }
        if holySeeHoldsWar(aggressor, defender) { return }   // 3.37.0: the Holy See's envoys (HolySee.swift)
        if aggressor == gameState.playerCountryID { playerWarConsequences(on: defender) }   // 3.36.0: allies, refugees
        // The council's paper is written for every computer-run war, but a declaration that arrives here has already
        // been decided — by the nation's own cabinet (executeAIAction, which asks the council first and can step
        // back), by a revolt, an ally's treaty, a blockade that went too far. Nothing second-guesses an order at the
        // moment it is carried out, so this records the reasoning and does not veto it.
        if !scripted, aggressor != gameState.playerCountryID {
            deliberateWar(actor: aggressor, target: defender, committed: true)
        }
        watchCue("sfx.war\(Int.random(in: 1...5))")   // rng: cosmetic
        gameState.flash([aggressor, defender], .hostile, "⚔️ \(aggressorCountry.name) declares war on \(defenderCountry.name)")

        // Update countries
        if let aggressorIndex = gameState.countries.firstIndex(where: { $0.id == aggressor }) {
            gameState.countries[aggressorIndex].atWarWith.insert(defender)
        }
        if let defenderIndex = gameState.countries.firstIndex(where: { $0.id == defender }) {
            gameState.countries[defenderIndex].atWarWith.insert(aggressor)
        }

        if aggressor == gameState.playerCountryID {
            gameState.shadow.playerWarsStarted += 1   // 3.16.0
            notePlayerWar(on: defender)               // 3.36.0
            gameState.warsStarted += 1   // 3.36.0: the end-game stats and the play history count declarations too
        }
        if aggressor == gameState.playerCountryID || defender == gameState.playerCountryID {
            logPlayEvent("war_declared", detail: ["attacker": aggressor, "defender": defender,
                                                  "by_you": aggressor == gameState.playerCountryID,
                                                  "game_date": PlayHistory.day(gameState.currentDate)])
        }
        self.gameState = gameState
        stateCasus(actor: aggressor, target: defender,
                   casus: CasusBelli(rawValue: gameState.shadow.statedCasus[defender] ?? ""), applyReaction: !scripted)
        gameState.shadow.statedCasus.removeValue(forKey: defender)
        ensureDoneTest(actor: aggressor, target: defender)

        // Create war
        let war = War(aggressor: aggressor, defender: defender, startTurn: gameState.turn)
        gameState.activeWars.append(war)

        addLog("", type: .system)
        addLog("⚔️  WAR DECLARED", type: .warning)
        addLog("\(aggressorCountry.flag) \(aggressorCountry.name) declares war on \(defenderCountry.flag) \(defenderCountry.name)", type: .warning)

        self.gameState = gameState

        // Check NATO Article 5 / Warsaw Pact collective defense
        checkAndInvokeCollectiveDefense(aggressor: aggressor, target: defender)

        // Raise DEFCON (3.14.0: only for wars that touch the player or a nuclear power; the living world's wars
        // between other nations don't ratchet the U.S. alert level)
        if aggressor == gameState.playerCountryID || defender == gameState.playerCountryID
            || aggressorCountry.nuclearWarheads > 0 || defenderCountry.nuclearWarheads > 0 {
            raiseDEFCON()
        }
    }

    /// Form alliance between two countries
    func formAlliance(country1: String, country2: String) {
        guard let gameState = gameState else { return }
        guard let c1 = getCountry(country1), let c2 = getCountry(country2) else { return }
        gameState.flash([country1, country2], .friendly, "🤝 \(c1.name) and \(c2.name) form an alliance")

        // Update countries
        if let index1 = gameState.countries.firstIndex(where: { $0.id == country1 }) {
            gameState.countries[index1].alliances.insert(country2)
        }
        if let index2 = gameState.countries.firstIndex(where: { $0.id == country2 }) {
            gameState.countries[index2].alliances.insert(country1)
        }

        // Create treaty
        let treaty = Treaty(type: .alliance, signatories: [country1, country2], turn: gameState.turn)
        gameState.treaties.append(treaty)

        addLog("🤝 \(c1.flag) \(c1.name) and \(c2.flag) \(c2.name) form an alliance", type: .info)

        self.gameState = gameState
    }

    /// Modify diplomatic relation
    func modifyDiplomaticRelation(from: String, to: String, by: Int) {
        guard let gameState = gameState else { return }
        gameState.setRelation(from: from, to: to, value: (gameState.getCountry(id: from)?.diplomaticRelations[to] ?? 0) + by)
        self.gameState = gameState
    }

    /// Economic diplomacy - Turn enemy into ally with money
    func economicDiplomacy(from fromID: String, to toID: String, amount: Int) {
        economicDiplomacy(from: fromID, to: toID, amount: Int64(amount))
    }

    /// Dollars as Int64: era amounts reach $5B, past a 32-bit Int (WebAssembly).
    func economicDiplomacy(from fromID: String, to toID: String, amount: Int64) {
        guard let gameState = gameState else { return }
        guard let fromCountry = getCountry(fromID), let toCountry = getCountry(toID) else { return }

        // Calculate diplomatic improvement based on amount
        let relationBoost = Int(amount / 10_000_000) // $10M = +1 relation, $1B = +100

        // Get current relation
        let currentRelation = fromCountry.diplomaticRelations[toID] ?? 0

        // Apply massive boost
        let newRelation = min(100, currentRelation + relationBoost)
        gameState.setRelation(from: fromID, to: toID, value: newRelation)

        // End any wars between them
        if let fromIndex = gameState.countries.firstIndex(where: { $0.id == fromID }) {
            gameState.countries[fromIndex].atWarWith.remove(toID)
        }
        if let toIndex = gameState.countries.firstIndex(where: { $0.id == toID }) {
            gameState.countries[toIndex].atWarWith.remove(fromID)
        }

        // Remove from active wars
        gameState.activeWars.removeAll { war in
            (war.aggressor == fromID && war.defender == toID) ||
            (war.aggressor == toID && war.defender == fromID)
        }

        // If relations are high enough (70+), auto-form alliance
        if newRelation >= 70 {
            if let fromIndex = gameState.countries.firstIndex(where: { $0.id == fromID }),
               let toIndex = gameState.countries.firstIndex(where: { $0.id == toID }) {
                gameState.countries[fromIndex].alliances.insert(toID)
                gameState.countries[toIndex].alliances.insert(fromID)

                let treaty = Treaty(type: .alliance, signatories: [fromID, toID], turn: gameState.turn)
                gameState.treaties.append(treaty)

                addLog("💰 Economic diplomacy successful!", type: .info)
                addLog("🤝 \(fromCountry.flag) \(fromCountry.name) and \(toCountry.flag) \(toCountry.name) form alliance", type: .info)
            }
        } else if newRelation >= 0 {
            addLog("💰 $\(amount.formatted()) improves relations: \(currentRelation) → \(newRelation)", type: .info)
            addLog("⚔️ Wars ended between \(fromCountry.name) and \(toCountry.name)", type: .info)
        } else {
            addLog("💰 $\(amount.formatted()) softens hostility: \(currentRelation) → \(newRelation)", type: .warning)
        }

        self.gameState = gameState

        // Lower DEFCON if peace is spreading
        if gameState.activeWars.count < 2 && gameState.defconLevel.rawValue < 4 {
            let newLevel = DefconLevel(rawValue: min(5, gameState.defconLevel.rawValue + 1)) ?? .defcon5
            gameState.defconLevel = newLevel
            addLog("DEFCON lowered to: \(newLevel.description)", type: .info)
        }

        self.gameState = gameState
    }

    // MARK: - SDI / Star Wars Defense System

    /// Deploy Strategic Defense Initiative (Reagan's Star Wars program)
    /// Based on actual 1980s SDI capabilities and expectations
    func deploySDI(countryID: String, investmentAmount: Int64) {
        guard let gameState = gameState else { return }
        guard let countryIndex = gameState.countries.firstIndex(where: { $0.id == countryID }) else { return }

        var country = gameState.countries[countryIndex]

        // Cost: $100 billion minimum for basic deployment
        // Realistic 1980s expectations: 20-40% interception rate
        if investmentAmount < 100_000_000_000 {
            addLog("❌ SDI deployment requires minimum $100 billion investment", type: .error)
            return
        }

        // Calculate coverage and interception rate based on investment
        // $100B = 40% coverage, 25% interception (basic deployment)
        // $200B = 70% coverage, 35% interception (enhanced deployment)
        // $300B+ = 90% coverage, 45% interception (full deployment)
        let coverageBonus = min(90, 40 + Int((investmentAmount - 100_000_000_000) / 10_000_000_000))
        let interceptionBonus = min(45, 25 + Int((investmentAmount - 100_000_000_000) / 20_000_000_000))

        country.hasSDI = true
        country.sdiCoverage = coverageBonus
        country.sdiInterceptionRate = interceptionBonus

        gameState.countries[countryIndex] = country

        addLog("", type: .system)
        addLog("🛰️ STRATEGIC DEFENSE INITIATIVE DEPLOYED", type: .info)
        addLog("Investment: $\(investmentAmount.formatted())", type: .info)
        addLog("System Components:", type: .info)
        addLog("  • Space-based X-ray lasers", type: .info)
        addLog("  • Brilliant Pebbles kinetic interceptors", type: .info)
        addLog("  • Ground-based radar network", type: .info)
        addLog("  • Satellite early warning system", type: .info)
        addLog("Coverage: \(coverageBonus)% of incoming missiles", type: .info)
        addLog("Interception Rate: \(interceptionBonus)% per warhead", type: .info)
        addLog("", type: .system)
        addLog("⚠️ Note: SDI effectiveness is limited by 1980s technology", type: .warning)
        addLog("System may be overwhelmed by saturation attacks", type: .warning)

        self.gameState = gameState

        // Lower DEFCON slightly (defensive posture)
        if gameState.defconLevel.rawValue < 5 {
            let newLevel = DefconLevel(rawValue: min(5, gameState.defconLevel.rawValue + 1)) ?? .defcon5
            gameState.defconLevel = newLevel
            addLog("DEFCON lowered to: \(newLevel.description) (defensive deployment)", type: .info)
        }

        self.gameState = gameState
    }

    /// Upgrade existing SDI system
    func upgradeSDI(countryID: String, additionalInvestment: Int64) {
        guard let gameState = gameState else { return }
        guard let countryIndex = gameState.countries.firstIndex(where: { $0.id == countryID }) else { return }

        var country = gameState.countries[countryIndex]

        if !country.hasSDI {
            addLog("❌ No SDI system to upgrade. Deploy first.", type: .error)
            return
        }

        // Each $50B improves coverage by +10% and interception by +5%
        let coverageIncrease = min(90 - country.sdiCoverage, Int(additionalInvestment / 5_000_000_000))
        let interceptionIncrease = min(45 - country.sdiInterceptionRate, Int(additionalInvestment / 10_000_000_000))

        country.sdiCoverage = min(90, country.sdiCoverage + coverageIncrease)
        country.sdiInterceptionRate = min(45, country.sdiInterceptionRate + interceptionIncrease)

        gameState.countries[countryIndex] = country

        addLog("🛰️ SDI SYSTEM UPGRADED", type: .info)
        addLog("Investment: $\(additionalInvestment.formatted())", type: .info)
        addLog("New Coverage: \(country.sdiCoverage)%", type: .info)
        addLog("New Interception Rate: \(country.sdiInterceptionRate)%", type: .info)

        self.gameState = gameState
    }

    // MARK: - Prohibited Weapons Programs (SALT I/II Violations)

    /// Initiate secret weapons program violating SALT treaties
    func startWeaponProgram(countryID: String, weapon: SALTProhibitedWeapon) {
        guard let gameState = gameState else { return }
        guard let countryIndex = gameState.countries.firstIndex(where: { $0.id == countryID }) else { return }

        var country = gameState.countries[countryIndex]

        // Check if country can afford it
        guard country.treasury >= weapon.developmentCost else {
            addLog("❌ Insufficient funds for weapons program. Cost: $\(weapon.developmentCost.formatted())", type: .error)
            return
        }

        // Check if already deployed
        if country.deployedProhibitedWeapons.contains(weapon) {
            addLog("❌ \(weapon.rawValue) already deployed", type: .error)
            return
        }

        // Check if already in development
        let alreadyDeveloping = gameState.activeWeaponPrograms.contains { $0.weapon == weapon && $0.countryID == countryID }
        if alreadyDeveloping {
            addLog("❌ \(weapon.rawValue) already in development", type: .error)
            return
        }

        // Deduct cost
        country.treasury -= weapon.developmentCost
        gameState.countries[countryIndex] = country

        // Create program
        var program = WeaponsDevelopmentProgram(
            countryID: countryID,
            weapon: weapon,
            startTurn: gameState.turn
        )

        // developmentTime is in years; convert to turns for this game's calendar.
        program.completionTurn = program.startTurn + gameState.scale.turns(forYears: Double(weapon.developmentTime))
        gameState.activeWeaponPrograms.append(program)
        country.activeWeaponPrograms.append(program.id)
        gameState.countries[countryIndex] = country

        addLog("", type: .system)
        addLog("🔬 SECRET WEAPONS PROGRAM INITIATED", type: .warning)
        addLog("Program: \(weapon.rawValue)", type: .info)
        addLog("Cost: $\(weapon.developmentCost.formatted())", type: .info)
        addLog("Estimated completion: \(gameState.dateLabel(forTurn: program.completionTurn))", type: .info)
        addLog("⚠️ WARNING: Treaty violation if discovered", type: .warning)
        addLog("", type: .system)
        addLog("CLASSIFICATION: TOP SECRET", type: .critical)
        addLog(weapon.historicalContext, type: .info)

        self.gameState = gameState
    }

    /// Process weapons programs each turn
    func processWeaponsPrograms() {
        guard let gameState = gameState else { return }

        for i in gameState.activeWeaponPrograms.indices {
            var program = gameState.activeWeaponPrograms[i]

            // Check if complete
            if gameState.turn >= program.completionTurn && !program.isCompleted {
                completeWeaponProgram(&program)
                gameState.activeWeaponPrograms[i] = program
            }

            // Check for detection during development
            if !program.wasDetected && gameState.turn < program.completionTurn {
                let detectionChance = calculateWeaponDetectionChance(program: program)
                // The chance is per game year; scale it to this turn's length.
                if Double.random(in: 0..<1, using: &gameState.rng) < gameState.scale.probability(annual: Double(detectionChance) / 100) {
                    program.wasDetected = true
                    program.detectedOnTurn = gameState.turn
                    gameState.activeWeaponPrograms[i] = program
                    handleWeaponDetection(program: program)
                }
            }
        }

        // Remove completed programs
        gameState.activeWeaponPrograms.removeAll { $0.isCompleted }

        self.gameState = gameState
    }

    private func calculateWeaponDetectionChance(program: WeaponsDevelopmentProgram) -> Int {
        guard let gameState = gameState else { return 20 }

        // Average intelligence of major nuclear powers
        let majorPowers = ["USA", "RUS", "CHN", "GBR", "FRA"]
        let averageIntel = majorPowers.compactMap { id in
            gameState.getCountry(id: id)?.intelligenceLevel
        }.reduce(0, +) / max(majorPowers.count, 1)

        return WeaponsIntelligence.detectionChance(
            for: program.weapon,
            targetIntelligence: averageIntel,
            // The time bonus is per year of development, not per turn.
            turn: program.startTurn + Int(Double(gameState.turn - program.startTurn) * gameState.turnLength.yearFraction),
            startTurn: program.startTurn
        )
    }

    private func completeWeaponProgram(_ program: inout WeaponsDevelopmentProgram) {
        guard let gameState = gameState else { return }
        guard let countryIndex = gameState.countries.firstIndex(where: { $0.id == program.countryID }) else { return }

        var country = gameState.countries[countryIndex]
        program.isCompleted = true

        // Apply weapon benefits
        let benefit = program.weapon.militaryBenefit

        country.nuclearWarheads += benefit.nuclearWarheads
        country.deployedProhibitedWeapons.append(program.weapon)

        // Apply specific capabilities
        switch program.weapon {
        case .antiBallisticMissiles:
            country.hasABMSystem = true
            addLog("🛡️ ABM system operational: +\(benefit.interceptors) interceptors", type: .info)
        case .multipleReentryVehicles:
            country.hasMIRVTechnology = true
            addLog("🚀 MIRV technology deployed", type: .info)
        case .mobileLaunchers:
            country.hasMobileLaunchers = true
            addLog("🚛 Mobile launcher fleet operational", type: .info)
        case .antisatelliteWeapons:
            country.hasASATWeapons = true
            addLog("🛰️ ASAT capability achieved", type: .info)
        case .heavyICBM:
            country.icbmCount += 30
            addLog("🚀 Heavy \(gameState.deliverySystemLabel) silos constructed", type: .info)
        default:
            break
        }

        // Update capabilities
        if benefit.firstStrike {
            country.firstStrikeCapability = true
        }
        if benefit.secondStrike {
            country.secondStrikeCapability = true
        }

        country.activeWeaponPrograms.removeAll { $0 == program.id }
        gameState.countries[countryIndex] = country

        addLog("", type: .system)
        addLog("✅ SECRET WEAPONS PROGRAM COMPLETED", type: .info)
        addLog("\(country.flag) \(country.name): \(program.weapon.rawValue)", type: .info)
        addLog(benefit.description, type: .info)

        // If detected, trigger diplomatic crisis
        if program.wasDetected {
            addLog("", type: .system)
            addLog("🚨 TREATY VIOLATION CONFIRMED", type: .critical)
            handleTreatyViolation(countryID: program.countryID, weapon: program.weapon)
        } else {
            addLog("⚠️ Program remains classified", type: .warning)
        }

        self.gameState = gameState
    }

    private func handleWeaponDetection(program: WeaponsDevelopmentProgram) {
        guard let gameState = gameState else { return }
        guard let country = gameState.getCountry(id: program.countryID) else { return }

        addLog("", type: .system)
        addLog("🚨 SECRET WEAPONS PROGRAM DETECTED", type: .critical)
        addLog("\(country.flag) \(country.name) developing: \(program.weapon.rawValue)", type: .critical)
        addLog("Intelligence confirms treaty violation in progress", type: .warning)
        addLog("Estimated completion: \(gameState.dateLabel(forTurn: program.completionTurn))", type: .info)
        addLog("", type: .system)
        addLog("⚠️ International crisis escalating", type: .warning)

        // Immediate diplomatic fallout
        let impact = program.weapon.diplomaticConsequences

        // Relations penalty with all nuclear powers
        let nuclearPowers = ["USA", "RUS", "CHN", "GBR", "FRA", "IND", "PAK", "ISR"]
        for powerID in nuclearPowers where powerID != program.countryID {
            modifyDiplomaticRelation(from: powerID, to: program.countryID, by: impact.relationsPenalty)
        }

        addLog(impact.message, type: .critical)

        // Raise DEFCON if treaty violation is serious
        if impact.defconIncrease {
            raiseDEFCON()
        }

        self.gameState = gameState
    }

    private func handleTreatyViolation(countryID: String, weapon: SALTProhibitedWeapon) {
        guard let gameState = gameState else { return }
        guard let countryIndex = gameState.countries.firstIndex(where: { $0.id == countryID }) else { return }

        var country = gameState.countries[countryIndex]
        country.treatyViolations += 1
        gameState.countries[countryIndex] = country

        let impact = weapon.diplomaticConsequences

        addLog("", type: .system)
        addLog("⚖️ ARMS CONTROL TREATY VIOLATED", type: .critical)
        addLog("\(country.flag) \(country.name) violates SALT agreements", type: .critical)
        addLog("Weapon deployed: \(weapon.rawValue)", type: .warning)
        addLog(impact.message, type: .critical)
        addLog("Total violations: \(country.treatyViolations)", type: .warning)

        // Global diplomatic crisis
        let nuclearPowers = ["USA", "RUS", "CHN", "GBR", "FRA", "IND", "PAK", "ISR", "PRK"]
        for powerID in nuclearPowers where powerID != countryID {
            modifyDiplomaticRelation(from: powerID, to: countryID, by: impact.relationsPenalty)
        }

        // Multiple violations may trigger war
        if country.treatyViolations >= 3 {
            addLog("", type: .system)
            addLog("⚠️ MULTIPLE TREATY VIOLATIONS", type: .critical)
            addLog("International community considers military response", type: .critical)

            // 30% chance of war with hostile nuclear power
            for powerID in nuclearPowers where powerID != countryID {
                if let power = gameState.getCountry(id: powerID) {
                    let relation = power.diplomaticRelations[countryID] ?? 0
                    if relation < -50 && Int.random(in: 1...100, using: &gameState.rng) <= 30 {
                        addLog("⚔️ \(power.name) considers treaty violations an act of aggression!", type: .critical)
                        declareWar(aggressor: powerID, defender: countryID)
                        break
                    }
                }
            }
        }

        if impact.defconIncrease {
            raiseDEFCON()
        }

        self.gameState = gameState
    }

    // MARK: - Cyber Warfare Operations

    /// Launch cyber attack on enemy government
    func launchCyberAttack(from attackerID: String, to targetID: String, attackType: CyberAttackType, useProxy: HackerGroup?) {
        guard let gameState = gameState else { return }
        guard let attackerIndex = gameState.countries.firstIndex(where: { $0.id == attackerID }),
              let targetIndex = gameState.countries.firstIndex(where: { $0.id == targetID }) else { return }

        var attacker = gameState.countries[attackerIndex]
        let target = gameState.countries[targetIndex]

        // Check if attacker can afford it
        guard attacker.treasury >= attackType.cost else {
            addLog("❌ Insufficient funds for cyber operation. Cost: $\(attackType.cost.formatted())", type: .error)
            return
        }

        // Deduct cost
        attacker.treasury -= attackType.cost
        gameState.countries[attackerIndex] = attacker

        // Create operation
        var operation = CyberOperation(
            attackerID: attackerID,
            targetID: targetID,
            type: attackType,
            startTurn: gameState.turn
        )
        // Operation durations are in game years; convert to turns.
        operation.completionTurn = operation.startTurn + gameState.scale.turns(forYears: Double(attackType.duration))

        gameState.activeCyberOperations.append(operation)
        attacker.activeCyberOperations.append(operation.id)
        attacker.cyberAttacksLaunched += 1
        gameState.countries[attackerIndex] = attacker

        addLog("", type: .system)
        addLog("🖥️ CYBER OPERATION INITIATED", type: .warning)
        addLog("Type: \(attackType.rawValue)", type: .info)
        addLog("Target: \(target.flag) \(target.name)", type: .info)
        addLog("Cost: $\(attackType.cost.formatted())", type: .info)
        addLog("Duration: \(attackType.duration) turns", type: .info)

        if let proxy = useProxy {
            addLog("Cover: \(proxy.rawValue)", type: .info)
            addLog("Plausible deniability: \(proxy.plausibleDeniability)%", type: .info)
        } else {
            addLog("⚠️ Direct attack - high attribution risk", type: .warning)
        }

        self.gameState = gameState
    }

    /// Process ongoing cyber operations each turn
    func processCyberOperations() {
        guard let gameState = gameState else { return }

        for i in gameState.activeCyberOperations.indices {
            var operation = gameState.activeCyberOperations[i]

            // Check if complete
            if gameState.turn >= operation.completionTurn && !operation.isCompleted {
                executeCyberAttack(&operation)
                gameState.activeCyberOperations[i] = operation
            }

            // Check for detection during operation
            if !operation.wasDetected && gameState.turn < operation.completionTurn {
                let detectionChance = calculateDetectionChance(operation: operation)
                // The chance is per game year; scale it to this turn's length.
                if Double.random(in: 0..<1, using: &gameState.rng) < gameState.scale.probability(annual: Double(detectionChance) / 100) {
                    operation.wasDetected = true
                    operation.detectedOnTurn = gameState.turn
                    gameState.activeCyberOperations[i] = operation
                    handleCyberDetection(operation: operation)
                }
            }
        }

        // Remove completed operations
        gameState.activeCyberOperations.removeAll { $0.isCompleted }

        self.gameState = gameState
    }

    private func calculateDetectionChance(operation: CyberOperation) -> Int {
        guard let gameState = gameState else { return 50 }
        guard let target = gameState.getCountry(id: operation.targetID) else { return 50 }

        let baseDetection = operation.type.detectability
        let defenseBonus = target.cyberDefenseLevel.detectionBonus
        let perTurnIncrease = Int(Double(gameState.turn - operation.startTurn) * gameState.turnLength.yearFraction * 5) // +5/year

        return min(95, baseDetection + defenseBonus + perTurnIncrease)
    }

    private func executeCyberAttack(_ operation: inout CyberOperation) {
        guard let gameState = gameState else { return }
        guard let attackerIndex = gameState.countries.firstIndex(where: { $0.id == operation.attackerID }),
              let targetIndex = gameState.countries.firstIndex(where: { $0.id == operation.targetID }) else { return }

        var attacker = gameState.countries[attackerIndex]
        var target = gameState.countries[targetIndex]

        // Calculate success based on offense vs defense
        let offenseSkill = attacker.cyberOffenseLevel
        let defensePrevention = target.cyberDefenseLevel.preventionBonus
        let successChance = max(10, min(90, offenseSkill - defensePrevention + 30))

        let success = Int.random(in: 1...100, using: &gameState.rng) <= successChance
        operation.success = success
        operation.isCompleted = true

        if success {
            // Apply effects
            let effects = CyberAttackEffect.effectsFor(attackType: operation.type, targetCountry: target)

            target.economicStrength = max(0, target.economicStrength - effects.economicDamage)
            target.militaryStrength = max(0, target.militaryStrength - effects.militaryDegradation)
            target.stability = max(0, target.stability - effects.stabilityLoss)
            target.nuclearWarheads = max(0, target.nuclearWarheads - effects.warheadsCompromised)
            target.cyberAttacksReceived += 1
            target.isUnderCyberAttack = true

            gameState.totalCasualties += effects.civilianCasualties
            gameState.countries[targetIndex] = target

            // Create incident
            let attributionConfidence: Int
            if operation.wasDetected {
                attributionConfidence = 80
            } else {
                attributionConfidence = 30
            }

            let incident = CyberIncident(
                turn: gameState.turn,
                attackType: operation.type,
                suspectedSource: operation.wasDetected ? operation.attackerID : nil,
                targetID: operation.targetID,
                effects: effects,
                attributionConfidence: attributionConfidence
            )
            gameState.cyberIncidents.append(incident)

            addLog("", type: .system)
            addLog("🖥️💥 CYBER ATTACK SUCCESSFUL", type: .critical)
            addLog("Target: \(target.flag) \(target.name)", type: .critical)
            addLog("Attack Type: \(operation.type.rawValue)", type: .critical)
            addLog("", type: .system)
            addLog("EFFECTS:", type: .warning)
            if effects.economicDamage > 0 {
                addLog("  Economic damage: -\(effects.economicDamage)%", type: .warning)
            }
            if effects.militaryDegradation > 0 {
                addLog("  Military degradation: -\(effects.militaryDegradation)", type: .warning)
            }
            if effects.stabilityLoss > 0 {
                addLog("  Stability loss: -\(effects.stabilityLoss)", type: .warning)
            }
            if effects.warheadsCompromised > 0 {
                addLog("  Nuclear warheads compromised: \(effects.warheadsCompromised)", type: .critical)
            }
            if effects.civilianCasualties > 0 {
                addLog("  Civilian casualties: \(effects.civilianCasualties.formatted())", type: .critical)
            }

            if operation.wasDetected {
                addLog("", type: .system)
                addLog("🔍 ATTACK ATTRIBUTED TO: \(attacker.flag) \(attacker.name)", type: .critical)
                modifyDiplomaticRelation(from: operation.targetID, to: operation.attackerID, by: effects.relationsDamage)

                // Risk of war
                let attackSeverity = operation.type.severity
                if attackSeverity == .critical || attackSeverity == .catastrophic {
                    let warRisk = 40
                    if Int.random(in: 1...100, using: &gameState.rng) <= warRisk {
                        addLog("⚔️ \(target.name) considers this an act of war!", type: .critical)
                        declareWar(aggressor: operation.targetID, defender: operation.attackerID)
                    }
                }
            } else {
                addLog("", type: .system)
                addLog("🕵️ Attribution: Unknown", type: .info)
                addLog("Suspected source: Multiple candidates", type: .info)
            }

        } else {
            addLog("", type: .system)
            addLog("🖥️❌ CYBER ATTACK FAILED", type: .warning)
            addLog("Target defenses repelled intrusion", type: .info)
            addLog("Operation burned. Assets compromised.", type: .warning)

            // Automatic detection on failure
            operation.wasDetected = true
            target.cyberAttacksReceived += 1
            gameState.countries[targetIndex] = target

            addLog("🔍 Attack traced to: \(attacker.flag) \(attacker.name)", type: .critical)
            modifyDiplomaticRelation(from: operation.targetID, to: operation.attackerID, by: -40)
        }

        attacker.activeCyberOperations.removeAll { $0 == operation.id }
        gameState.countries[attackerIndex] = attacker

        self.gameState = gameState
    }

    private func handleCyberDetection(operation: CyberOperation) {
        guard let gameState = gameState else { return }
        guard let attacker = gameState.getCountry(id: operation.attackerID),
              let target = gameState.getCountry(id: operation.targetID) else { return }

        addLog("", type: .system)
        addLog("🚨 CYBER INTRUSION DETECTED", type: .critical)
        addLog("Target: \(target.flag) \(target.name)", type: .info)
        addLog("Source traced to: \(attacker.flag) \(attacker.name)", type: .critical)
        addLog("Operation exposed before completion", type: .warning)

        modifyDiplomaticRelation(from: operation.targetID, to: operation.attackerID, by: -30)

        // Target may launch counter-hack
        if target.cyberOffenseLevel > 50 && !target.isPlayerControlled {
            addLog("⚠️ \(target.name) preparing counter-cyber operation", type: .warning)
            // AI will retaliate next turn
        }
    }

    /// Upgrade cyber defense
    func upgradeCyberDefense(countryID: String) {
        guard let gameState = gameState else { return }
        guard let countryIndex = gameState.countries.firstIndex(where: { $0.id == countryID }) else { return }

        var country = gameState.countries[countryIndex]

        if country.cyberDefenseLevel == .impenetrable {
            addLog("❌ Cyber defense already at maximum level", type: .error)
            return
        }

        let newLevel = CyberDefenseLevel(rawValue: country.cyberDefenseLevel.rawValue + 1) ?? .impenetrable
        let cost = newLevel.cost

        guard country.treasury >= cost else {
            addLog("❌ Insufficient funds. Cost: $\(cost.formatted())", type: .error)
            return
        }

        country.treasury -= cost
        country.cyberDefenseLevel = newLevel
        gameState.countries[countryIndex] = country

        addLog("🛡️ CYBER DEFENSE UPGRADED", type: .info)
        addLog("New level: \(newLevel.description)", type: .info)
        addLog("Detection bonus: +\(newLevel.detectionBonus)%", type: .info)
        addLog("Prevention bonus: +\(newLevel.preventionBonus)%", type: .info)
        addLog("Cost: $\(cost.formatted())", type: .info)

        self.gameState = gameState
    }

    // MARK: - Covert Operations

    /// Sabotage: Destroy military infrastructure
    func covertSabotage(from fromID: String, to toID: String) {
        guard let gameState = gameState else { return }
        guard let fromCountry = getCountry(fromID), let toCountry = getCountry(toID) else { return }

        if let targetIndex = gameState.countries.firstIndex(where: { $0.id == toID }) {
            var target = gameState.countries[targetIndex]
            target.militaryStrength = max(0, target.militaryStrength - 20)
            target.economicStrength = max(0, target.economicStrength - 15)
            gameState.countries[targetIndex] = target

            addLog("💣 CIA SABOTAGE: Infrastructure destroyed in \(toCountry.name)", type: .warning)
            addLog("   -20 military strength, -15 economic strength", type: .info)

            // Small chance of discovery
            if Int.random(in: 1...100, using: &gameState.rng) <= 30 {
                addLog("⚠️ Operation exposed! \(toCountry.name) blames \(fromCountry.name)", type: .warning)
                modifyDiplomaticRelation(from: toID, to: fromID, by: -30)
                if Int.random(in: 1...100, using: &gameState.rng) <= 20 {
                    declareWar(aggressor: toID, defender: fromID)
                }
            }
        }

        self.gameState = gameState
    }

    /// Cyber Warfare: Hack military and government systems
    func cyberWarfare(from fromID: String, to toID: String) {
        guard let gameState = gameState else { return }
        guard let fromCountry = getCountry(fromID), let toCountry = getCountry(toID) else { return }

        if let targetIndex = gameState.countries.firstIndex(where: { $0.id == toID }) {
            var target = gameState.countries[targetIndex]
            target.militaryStrength = max(0, target.militaryStrength - 15)
            target.stability = max(0, target.stability - 10)
            gameState.countries[targetIndex] = target

            addLog("📡 CYBER ATTACK: Systems compromised in \(toCountry.name)", type: .warning)
            addLog("   -15 military strength, -10 stability", type: .info)

            // Cyber attacks are hard to trace
            if Int.random(in: 1...100, using: &gameState.rng) <= 15 {
                addLog("🔍 Attack traced to \(fromCountry.name)!", type: .warning)
                modifyDiplomaticRelation(from: toID, to: fromID, by: -20)
                raiseDEFCON()
            } else {
                addLog("🕵️ Attack origin: Unknown", type: .info)
            }
        }

        self.gameState = gameState
    }

    /// Propaganda: Undermine regime, reduce morale
    func propaganda(from fromID: String, to toID: String) {
        guard let gameState = gameState else { return }
        guard let fromCountry = getCountry(fromID), let toCountry = getCountry(toID) else { return }

        if let targetIndex = gameState.countries.firstIndex(where: { $0.id == toID }) {
            var target = gameState.countries[targetIndex]
            target.stability = max(0, target.stability - 20)
            gameState.countries[targetIndex] = target

            addLog("🎭 PROPAGANDA: Dissent spreads in \(toCountry.name)", type: .info)
            addLog("   -20 stability, regime weakened", type: .info)

            // Propaganda improves your image
            modifyDiplomaticRelation(from: toID, to: fromID, by: 10)
            addLog("   +10 relations (population sympathizes with \(fromCountry.name))", type: .info)

            // Low chance of backlash
            if Int.random(in: 1...100, using: &gameState.rng) <= 10 {
                addLog("📺 Counter-propaganda exposes \(fromCountry.name)'s interference", type: .warning)
                modifyDiplomaticRelation(from: toID, to: fromID, by: -15)
            }
        }

        self.gameState = gameState
    }

    /// Special Forces: Tactical strike on military targets
    func specialForces(from fromID: String, to toID: String) {
        guard let gameState = gameState else { return }
        guard let fromCountry = getCountry(fromID), let toCountry = getCountry(toID) else { return }

        if let targetIndex = gameState.countries.firstIndex(where: { $0.id == toID }) {
            var target = gameState.countries[targetIndex]
            target.militaryStrength = max(0, target.militaryStrength - 25)
            target.nuclearWarheads = max(0, target.nuclearWarheads - min(10, target.nuclearWarheads))
            gameState.countries[targetIndex] = target

            let warheadsDestroyed = min(10, toCountry.nuclearWarheads)

            addLog("🪖 SPECIAL FORCES: Strike on \(toCountry.name) military base", type: .warning)
            addLog("   -25 military strength, -\(warheadsDestroyed) nuclear warheads", type: .info)

            // High chance of discovery and war
            if Int.random(in: 1...100, using: &gameState.rng) <= 70 {
                addLog("🚨 ATTACK TRACED TO \(fromCountry.name)!", type: .critical)
                modifyDiplomaticRelation(from: toID, to: fromID, by: -50)
                addLog("⚔️ \(toCountry.name) considers this an act of war!", type: .critical)

                if Int.random(in: 1...100, using: &gameState.rng) <= 60 {
                    declareWar(aggressor: toID, defender: fromID)
                }
            } else {
                addLog("🕵️ Origin: Unconfirmed", type: .info)
            }
        }

        self.gameState = gameState
        raiseDEFCON()
    }

    // MARK: - DEFCON Management

    /// Raise DEFCON level (lower number = higher alert)
    func raiseDEFCON() {
        guard let gameState = gameState else { return }

        if gameState.defconLevel.rawValue > 1 {
            let newLevel = DefconLevel(rawValue: gameState.defconLevel.rawValue - 1) ?? .defcon1
            gameState.defconLevel = newLevel
            addLog("⚠️  DEFCON RAISED TO: \(newLevel.description)", type: .warning)
            self.gameState = gameState
        }
    }

    /// Update DEFCON based on world situation
    private func updateDEFCON() {
        guard let gameState = gameState else { return }

        let warCount = gameState.activeWars.count
        let nuclearStrikes = gameState.nuclearStrikes.count

        let targetDEFCON: DefconLevel
        if nuclearStrikes > 0 {
            targetDEFCON = .defcon1
        } else if warCount >= 3 {
            targetDEFCON = .defcon2
        } else if warCount >= 1 {
            targetDEFCON = .defcon3
        } else {
            // Gradually return to peace: one level per full game year of calm
            if gameState.defconLevel.rawValue < 5 && gameState.turn % gameState.scale.turns(forYears: 1) == 0 {
                let newLevel = DefconLevel(rawValue: min(5, gameState.defconLevel.rawValue + 1)) ?? .defcon5
                gameState.defconLevel = newLevel
                addLog("DEFCON lowered to: \(newLevel.description)", type: .info)
                self.gameState = gameState
                return
            }
            return
        }

        if targetDEFCON.rawValue < gameState.defconLevel.rawValue {
            gameState.defconLevel = targetDEFCON
            addLog("⚠️  DEFCON changed to: \(targetDEFCON.description)", type: .warning)
            self.gameState = gameState
        }
    }

    /// 3.22.5: after a finished game (lost or won), back to the start screen to choose the next era, president and
    /// difficulty. "New Game" on the result screen used to drop straight into a default 2025 game instead.
    /// The play session and game history were already recorded at game over.
    func returnToStartScreen() {
        spectating = false
        showingVictoryScreen = false
        showingLeaderboard = false
        showingGameOver = false
        crisisManager.activeCrisis = nil
        crisisManager.pendingCrises = []
        finalScore = nil
        victoryType = nil
        // Next run loop: let the result sheet finish dismissing before the game view it hangs from goes away.
        GameScheduler.after(0) { [weak self] in
            self?.gameState = nil
            self?.logMessages = []
        }
    }

    // MARK: - Game Over

    /// Check for game over conditions
    private func checkGameOver() {
        guard let gameState = gameState else { return }

        // Check for defeat
        let defeatCheck = VictoryChecker.checkDefeat(gameState: gameState)
        if defeatCheck.defeated {
            gameState.gameOver = true
            gameState.gameOverReason = defeatCheck.reason
            self.gameState = gameState

            // Calculate final score (no victory)
            let score = GameScore.calculate(from: gameState, victoryType: nil)
            self.finalScore = score
            self.victoryType = nil
            self.showingVictoryScreen = true
            recordGameOver(gameState, score: score, victory: nil)
            showGameOver()
            return
        }

        // Check for victory
        if let victory = VictoryChecker.checkVictory(gameState: gameState) {
            gameState.gameOver = true
            gameState.gameOverReason = victory.description(for: gameState)   // 3.37.0: a pope who resigns
            self.gameState = gameState

            // Calculate final score with victory
            let score = GameScore.calculate(from: gameState, victoryType: victory)
            self.finalScore = score
            self.victoryType = victory
            self.showingVictoryScreen = true
            recordGameOver(gameState, score: score, victory: victory)
            showGameOver()
            return
        }

        self.gameState = gameState
    }

    /// Check for MAD scenario
    private func checkMAD() {
        guard let gameState = gameState else { return }

        // If major powers start launching, trigger global nuclear war
        let majorPowers = ["USA", "RUS", "CHN"]
        let majorPowerStrikes = gameState.nuclearStrikes.filter { majorPowers.contains($0.attacker) }

        if majorPowerStrikes.count >= 2 {
            addLog("", type: .system)
            addLog("☢️☢️☢️  MUTUALLY ASSURED DESTRUCTION  ☢️☢️☢️", type: .critical)
            addLog("Global nuclear exchange detected!", type: .critical)
            addLog("The only winning move is not to play.", type: .critical)
        }
    }

    /// Leaderboard + game history + scenario progress for a finished game.
    func recordGameOver(_ gameState: GameState, score: GameScore, victory: VictoryType?) {
        closePresidencyRecord(gameState, victory: victory)   // 3.36.0: awards and the verdict, before the session closes
        // The game_history row shares the play session's id (a fresh UUID when no session is running).
        let id = finishPlaySession(score: score, victory: victory) ?? UUID()
        // 3.26.0: a watch game is in play history (spectator) but never in the leaderboard or game history.
        if !spectating {
            let name = PlaySummary.president(gameState) ?? "The President"
            let entry = leaderboardManager.addEntry(playerName: name, score: score)
            store?.recordGameOver(result: .make(from: gameState, score: score, victory: victory, id: id),
                                  leaderboard: LeaderboardRecord(entry: entry))
        }
        generateEndGameRoast(gameState, score: score, victory: victory)
    }

    /// Show game over screen
    private func showGameOver() {
        guard let gameState = gameState else { return }

        addLog("", type: .system)
        addLog("======================", type: .critical)
        addLog("     GAME OVER", type: .critical)
        addLog("======================", type: .critical)
        addLog(gameState.gameOverReason, type: .critical)
        addLog("", type: .system)
        addLog("Final Statistics:", type: .info)
        addLog("Turns: \(gameState.turn)", type: .info)
        addLog("Total casualties: \(gameState.totalCasualties.formatted())", type: .info)
        addLog("Nuclear strikes: \(gameState.nuclearStrikes.count)", type: .info)
        addLog("Global radiation: \(gameState.globalRadiation)", type: .info)

        showingGameOver = true
    }

    /// Process consequences of radiation, damage, etc.
    private func processConsequences() {
        guard let gameState = gameState else { return }

        // Radiation spread
        for i in gameState.countries.indices {
            if gameState.countries[i].radiationLevel > 50 {
                // -5 stability / -3 economy per game year of heavy fallout
                gameState.countries[i].stability = max(0, gameState.countries[i].stability - gameState.scale.integer(annual: 5, using: &gameState.rng))
                gameState.countries[i].economicStrength = max(0, gameState.countries[i].economicStrength - gameState.scale.integer(annual: 3, using: &gameState.rng))
            }
        }

        self.gameState = gameState
    }

    // MARK: - Helpers

    /// Get country by ID
    func getCountry(_ id: String) -> Country? {
        return gameState?.getCountry(id: id)
    }

    /// Add log message
    func addLog(_ message: String, type: LogType) {
        let message = gameState.map { EraWords.localizeAlert($0.say(message), year: $0.currentYear) } ?? message   // 3.28.0; 3.37.0 regime
        let logMessage = LogMessage(message: message, type: type, timestamp: Date())
        logMessages.append(logMessage)

        // Keep log size manageable
        if logMessages.count > 200 {
            logMessages.removeFirst(50)
        }
    }
}

/// AI action types
enum AIAction {
    case wait
    case declareWar(target: String)
    case launchNuclearStrike(target: String, warheads: Int)
    case threatenNuclearStrike(target: String)
    case improveDiplomacy
    case seekAlliance
    case continuousWar
}

// MARK: - GameEngine System Logging Extension
extension GameEngine {
    /// Log updates from all game systems
    func logSystemUpdates() {
        guard let gs = gameState else { return }

        // Crisis alerts
        for crisis in gs.systems.crises where crisis.turn == gs.turn {
            addLog("⚠️ CRISIS: \(crisis.type.rawValue) - \(crisis.deadline) turns to resolve", type: .critical)
        }

        // Nuclear winter progression
        if gs.systems.environ.stage != .none {
            addLog("❄️ Nuclear Winter: Stage \(gs.systems.environ.stage.rawValue) - Temp: -\(gs.systems.environ.temp)°C", type: .warning)
        }

        // Famine warnings
        if gs.systems.famine.severity > 20 {
            addLog("🌾 Famine: \(gs.systems.famine.deaths) deaths, \(gs.systems.famine.reserves) months food left", type: .warning)
        }

        // Treaty updates
        for treaty in gs.systems.treaties where treaty.accepted {
            addLog("📜 Treaty signed: \(treaty.type.rawValue)", type: .info)
        }

        // Intelligence reports
        let newIntel = gs.systems.intelOps.filter { $0.turn == gs.turn && $0.success }
        if !newIntel.isEmpty {
            addLog("🕵️ \(newIntel.count) intelligence operation(s) successful", type: .info)
        }

        // Compromised spy networks
        let compromised = gs.systems.spyNets.filter { $0.compromised }
        if !compromised.isEmpty {
            addLog("⚠️ \(compromised.count) spy network(s) compromised!", type: .warning)
        }

        // ASAT attacks
        let asatAttacks = gs.systems.asat.filter { $0.turn == gs.turn && $0.success }
        if !asatAttacks.isEmpty {
            addLog("🛰️ \(asatAttacks.count) satellite(s) destroyed - Debris risk: \(gs.systems.debris.kessler)%", type: .warning)
        }
    }

    // MARK: - Shadow President Actions

    func executeShadowPresidentAction(_ action: PresidentialAction, from playerID: String, to targetID: String, size: AttackSize? = nil, warhead: WarheadType? = nil) {
        guard var gameState = gameState else { return }
        if askAllyIfUnarmed(action, from: playerID, to: targetID) { return }   // 3.37.0: no forces of our own (RegimeCapability)
        // 3.4.0: the President's sizing step (see AttackSizing). nil = the pre-3.4 attack; Standard is identical.
        let kinds = AttackSizing.kinds(for: action)
        let sized = size.map { AttackSizing.clamp($0, for: action, in: gameState) }
        let m = sized.map { AttackSizing.scale($0, for: action, in: gameState) } ?? 1

        // ── Route menu labels that used to LIE to their real engine verbs ─────
        // Previously these fell through the generic resolver and did nothing
        // meaningful (no launch, no war cleared, no alliance changed).
        switch action {
        case .launchNukes, .preemptive, .firstStrike, .strategicNuke, .tacticalNuke, .retaliate:
            if let attacker = getCountry(playerID), attacker.nuclearWarheads > 0 {
                var warheads: Int
                switch action {
                case .tacticalNuke:                        warheads = min(3, attacker.nuclearWarheads)
                case .strategicNuke, .firstStrike, .preemptive: warheads = min(10, attacker.nuclearWarheads)
                default:                                   warheads = min(5, attacker.nuclearWarheads)
                }
                if let s = sized, playerID == gameState.playerCountryID { warheads = max(1, min(attacker.nuclearWarheads, s.warheads)) }
                addLog("☢️ \(action.rawValue.uppercased()) ordered against \(getCountry(targetID)?.name ?? targetID)", type: .critical)
                // The President's explicit choice wins if it exists in this year; otherwise the old default
                // (neutron for a tactical strike where it exists, else the era's standard warhead).
                let chosen = (warhead?.available(in: gameState.currentYear) == true) ? warhead : nil
                let warheadType: WarheadType? = chosen
                    ?? ((action == .tacticalNuke && WarheadType.neutron.available(in: gameState.currentYear)) ? .neutron : nil)
                launchNuclearStrike(from: playerID, to: targetID, warheads: warheads, type: warheadType)
                if let s = sized { applySizedFallout(action, target: targetID, size: s, scale: m, kinds: kinds, success: true) }
            } else {
                addLog("❌ \(action.rawValue): no nuclear warheads available.", type: .error)
            }
            return
        case .ceasefire, .peace:
            if !sueForPeace(from: playerID, to: targetID) {
                addLog("❌ No active war with \(getCountry(targetID)?.name ?? targetID) to end.", type: .error)
            }
            return
        case .mediateConflict:
            // 3.40.0: was a menu label that ended nothing. Mediates the target's most dangerous war.
            if let other = Mediation.otherSide(gameState, of: targetID) { mediate(Mediation.order(targetID, other)) }
            else { addLog("❌ \(getCountry(targetID)?.name ?? targetID) is in no war you could mediate.", type: .error) }
            return
        case .leaveNATO:
            if !leaveAlliance(country: playerID, from: targetID) {
                addLog("❌ No alliance with \(getCountry(targetID)?.name ?? targetID) to leave.", type: .error)
            }
            return
        case .joinNATO, .mutualDefense, .defensivePact:
            formAlliance(country1: playerID, country2: targetID)
            return
        case .chemicalAttack, .biologicalAttack, .restartChemical, .restartBiological:
            if playerID == gameState.playerCountryID { executeWMD(action, target: targetID) }
            return
        case .drugOps:
            // 3.17.4: money in, stability out. Where the opium trade is state policy (DirtyTactics `opium_policy`)
            // the same operation runs on another scale entirely.
            if playerID == gameState.playerCountryID { runDrugOperations(target: targetID) }
            return
        case .proposeTreaty, .signTreaty, .nonAggression:
            // 3.16.0: these now put a treaty on record (the relations change still follows below).
            let type: TreatyType = action == .nonAggression ? .nonAggression : .tradeAgreement
            if !gameState.treaties.contains(where: { $0.type == type && Set($0.signatories) == [playerID, targetID] }) {
                gameState.treaties.append(Treaty(type: type, signatories: [playerID, targetID], turn: gameState.turn))
            }
        case .makeCaseForWar:
            // Rally the public and Congress to back a war with `target`, raising the odds a declaration/AUMF
            // passes (CongressModel.expectedYes reads warSupport + congressionalSupport). Diminishing returns
            // and a relations hit keep it from being a free "win Congress" button.
            guard let pi = gameState.countries.firstIndex(where: { $0.id == playerID }) else { return }
            let tName = getCountry(targetID)?.name ?? targetID
            let w0 = gameState.countries[pi].warSupport, c0 = gameState.countries[pi].congressionalSupport
            gameState.countries[pi].warSupport = CongressModel.rally(w0, share: 4, floor: 3)
            gameState.countries[pi].congressionalSupport = CongressModel.rally(c0, share: 6, floor: 2)
            gameState.shadow.ruthlessness = min(100, gameState.shadow.ruthlessness + 1)
            let dw = gameState.countries[pi].warSupport - w0, dc = gameState.countries[pi].congressionalSupport - c0
            gameState.shadow.ticker.append(TickerItem(date: gameState.currentDate,
                text: "The President makes the case for war against \(tName): war support +\(dw), Congress +\(dc)", severity: 2))
            self.gameState = gameState
            modifyDiplomaticRelation(from: playerID, to: targetID, by: -10)   // beating the war drum sours relations
            addLog("🎙️ Case for war against \(tName) made to Congress. War support +\(dw), congressional support +\(dc).", type: .info)
            return
        default:
            break
        }

        // ── Pre-action Factbook validations ──────────────────────────────────
        let targetFB = WorldFactbookDatabase.record(for: targetID)
        let targetCountry = getCountry(targetID)

        // Naval blockade only works on coastal/island nations
        if action == .navalBlockade {
            if targetFB.isLandlocked {
                let name = targetCountry?.name ?? targetID
                addLog("❌ NAVAL BLOCKADE INVALID", type: .error)
                addLog("   \(name) is landlocked — no ports to blockade.", type: .info)
                addLog("📨 \(targetCountry?.flag ?? "") \(name): \"Your fleet sails in circles. We have no coastline.\"", type: .info)
                return
            }
            if !targetFB.terrainType.blockadeable {
                let name = targetCountry?.name ?? targetID
                addLog("⚠️ BLOCKADE EFFECTIVENESS REDUCED", type: .warning)
                addLog("   \(name) has limited coastline. Blockade will be less effective.", type: .info)
            }
        }

        // Sanctions are less effective against energy exporters and corrupt regimes
        if action == .sanctions || action == .oilEmbargo || action == .freezeAssets {
            let leakage = targetFB.sanctionsLeakage
            if leakage > 0.5 {
                addLog("⚠️ SANCTIONS WARNING: \(targetCountry?.name ?? targetID) has high corruption (leakage \(Int(leakage * 100))%)", type: .warning)
                addLog("   Black markets and shell companies will reduce effectiveness.", type: .info)
            }
            if targetFB.energyExporter && action == .oilEmbargo {
                addLog("⚠️ OIL EMBARGO NOTE: \(targetCountry?.name ?? targetID) is a net energy exporter.", type: .warning)
                addLog("   Embargo will have minimal economic impact on them.", type: .info)
            }
        }

        // Propaganda effectiveness note
        if action == .propaganda || action == .disinfo || action == .rebelBroadcast {
            let mult = targetFB.propagandaMultiplier
            if mult > 1.5 {
                addLog("✅ HIGH-YIELD INFORMATION TARGET: Press freedom score \(targetFB.pressFreedomIndex)/100", type: .info)
                addLog("   Propaganda multiplier: \(String(format: "%.1f", mult))×", type: .info)
            } else if mult < 0.6 {
                addLog("⚠️ LOW-YIELD TARGET: Free press (score \(targetFB.pressFreedomIndex)/100) resists disinformation.", type: .warning)
            }
        }

        // Territorial dispute bonus for crisis/war triggers
        if action == .groundInvasion || action == .navalBlockade || action == .airStrike {
            let playerFB = WorldFactbookDatabase.record(for: playerID)
            if targetFB.territorialDisputes.contains(playerID) ||
               playerFB.territorialDisputes.contains(targetID) {
                addLog("⚡ TERRITORIAL DISPUTE: Pre-existing claims heighten crisis risk.", type: .warning)
            }
        }
        // ─────────────────────────────────────────────────────────────────────

        let isSized = sized != nil && !kinds.isEmpty
        var result = ShadowPresidentActionManager.execute(
            action: action,
            from: playerID,
            to: targetID,
            gameState: &gameState,
            successChance: isSized ? min(action.successChance, AttackSizing.successOdds(scale: m)) : nil
        )
        if isSized { result.relationChange = Int((Double(result.relationChange) * AttackSizing.relationFactor(scale: m)).rounded()) }

        if result.relationChange != 0 {
            modifyDiplomaticRelation(from: playerID, to: targetID, by: result.relationChange)
        }

        if result.economicImpact != 0, let playerIndex = gameState.countries.firstIndex(where: { $0.id == playerID }) {
            gameState.countries[playerIndex].gdp += Double(result.economicImpact) / 1_000_000_000_000.0
        }

        if result.triggeredWar {
            declareWar(aggressor: playerID, defender: targetID)
        }
        if isSized, let s = sized {
            applySizedFallout(action, target: targetID, size: s, scale: m, kinds: kinds, success: result.success)
        }

        // Outcome log — clearly labelled as success or failure
        let outcomeIcon = result.success ? "✅" : "❌"
        addLog("", type: .system)
        addLog("\(outcomeIcon) \(action.rawValue.uppercased()) — \(result.success ? "SUCCESS" : "FAILED")", type: result.success ? .info : .error)
        addLog("   \(result.message)", type: .info)

        // Target country's reaction — based on action type and their personality
        if let target = gameState.getCountry(id: targetID), let player = gameState.getPlayerCountry() {
            let targetResponse = generateTargetResponse(
                action: action,
                target: target,
                player: player,
                success: result.success,
                gameState: gameState
            )
            addLog("📨 \(target.flag) \(target.name) responds: \"\(targetResponse)\"", type: .info)

            // Log to diplomatic messages so player sees it in the inbox
            diplomacyService.generateMessage(from: targetID, content: targetResponse, turn: gameState.turn)
        }

        eventLogger.log(
            "\(action.rawValue) against \(gameState.getCountry(id: targetID)?.name ?? targetID)",
            type: actionCategoryToEventType(action.category),
            country: gameState.getPlayerCountry()?.name,
            turn: gameState.turn
        )

        self.gameState = gameState

        if action.category == .covert && Double.random(in: 0...1, using: &gameState.rng) < result.detectedProbability {
            addLog("⚠️ COVERT OPERATION DETECTED!", type: .warning)
            modifyDiplomaticRelation(from: playerID, to: targetID, by: -40)
        }
    }

    /// Generate a contextual response from a target country after a player action.
    private func generateTargetResponse(
        action: PresidentialAction,
        target: Country,
        player: Country,
        success: Bool,
        gameState: GameState
    ) -> String {
        let isHawkish = target.aggressionLevel > 65
        let isFriendly = (target.diplomaticRelations[player.id] ?? 0) > 40
        let isHostile  = (target.diplomaticRelations[player.id] ?? 0) < -30
        let isModern   = gameState.eraStartYear >= 1945

        switch action.category {
        case .military:
            if action == .deployTroops || action == .militaryExercise {
                if isHostile { return isHawkish ?
                    "This provocation will not go unanswered. Our forces are on full alert." :
                    "We view this military movement with grave concern and demand immediate explanation." }
                return isFriendly ?
                    "We acknowledge your defensive posture. Our channels remain open." :
                    "We are monitoring your forces closely. Restraint is expected."
            }
            if action == .sellWeapons || action == .militaryAid {
                return success ?
                    "We gratefully accept this partnership. Our defense capabilities are strengthened." :
                    "We note your offer but must decline at this time."
            }
            if success {
                return isHawkish ?
                    "You have struck a blow against our sovereignty. Retaliation will follow." :
                    "This aggression is condemned. We appeal to the international community for assistance."
            }
            return "Your military action has failed. We emerge stronger from this test."

        case .diplomatic:
            if action == .stateVisit || action == .summit {
                return isFriendly ?
                    "We welcome this meeting of leaders. Our partnership grows stronger." :
                    isHostile ? "We agree to talks, though our differences remain profound." :
                    "We welcome this diplomatic exchange and look forward to productive dialogue."
            }
            if action == .sendAmbassador {
                return "We accept your ambassador and reciprocate. Diplomatic channels are now open."
            }
            if action == .expelDiplomats || action == .severRelations {
                return isHawkish ?
                    "This hostile act will have consequences. We sever relations in kind." :
                    "We deeply regret this rupture and call for immediate dialogue to restore relations."
            }
            return success ? "Your diplomatic initiative is acknowledged." : "We decline your diplomatic overture at this time."

        case .economic:
            if action == .economicAid || action == .loanMoney || action == .forgiveDebt {
                return "We are grateful for this act of generosity. Our people will remember your friendship."
            }
            if action == .sanctions || action == .oilEmbargo || action == .freezeAssets {
                if isHostile { return isHawkish ?
                    "These economic attacks only strengthen our resolve. We will find other partners." :
                    "Your sanctions harm innocent civilians. We condemn this economic warfare." }
                return isModern ?
                    "We strongly protest these economic measures and call for their immediate reversal." :
                    "These trade restrictions violate the customs of civilized nations and will be opposed."
            }
            if action == .tradeDeal {
                return "We welcome this commercial partnership. Trade between our nations benefits all."
            }
            return success ? "Your economic proposal has been received." : "We cannot accept these economic terms."

        case .covert:
            // Covert actions should usually not generate a visible response (deniability)
            // unless detected
            if success {
                return "Our intelligence services are investigating certain irregularities. Vigilance is heightened."
            }
            return isHawkish ?
                "Your covert operatives have been identified and expelled. This will not be forgotten." :
                "We have evidence of hostile covert activity originating from your territory. We demand an explanation."

        case .nuclear:
            if action == .nuclearTest {
                return isHawkish ?
                    "We have noted your test. Our own deterrent capabilities are fully operational." :
                    "This nuclear test escalates regional tensions. We call for immediate de-escalation."
            }
            if action == .demandInspect {
                return success ?
                    "We will allow inspectors access as required by international agreement." :
                    "We reject this demand as an infringement on our sovereign rights."
            }
            return success ?
                "We are aware of your nuclear posture and respond accordingly." :
                "Your nuclear threats are noted but will not change our strategic calculus."

        case .intelligence:
            return "Our security services have detected unusual intelligence activity. We remain vigilant."

        case .treaties, .propaganda:
            if success {
                return isFriendly ?
                    "We welcome this agreement and look forward to deeper cooperation." :
                    "We acknowledge the terms proposed. Further negotiation may be warranted."
            }
            return "We cannot accept these terms as presented. Counter-proposals are possible."
        }
    }

    private func actionCategoryToEventType(_ category: ActionCategory) -> GameEvent.EventType {
        switch category {
        case .nuclear: return .nuclear
        case .military: return .war
        case .diplomatic, .treaties: return .diplomacy
        case .economic: return .economic
        case .covert, .intelligence, .propaganda: return .intel
        }
    }
}

struct LogMessage: Identifiable {
    let id = UUID()
    let message: String
    let type: LogType
    let timestamp: Date
}

/// The result of a chosen action, shown to the President in a pop-up (3.18.11): the order, who it was aimed at,
/// the outcome lines it produced (the log it wrote), and whether anything went wrong.
struct ActionReport: Identifiable {
    let id = UUID()
    let title: String
    let lines: [String]
    /// nil = no clear verdict; false = an error was logged; true = carried out cleanly.
    let success: Bool?
}

/// Log message types
enum LogType {
    case system
    case info
    case warning
    case error
    case critical
}
