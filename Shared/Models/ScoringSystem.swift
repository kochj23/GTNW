//
//  ScoringSystem.swift
//  Global Thermal Nuclear War
//
//  Victory paths, scoring, and leaderboards
//  Created by Jordan Koch on 2025-12-03.
//

import Foundation

/// Types of victory conditions
enum VictoryType: String, Codable, CaseIterable {
    case peaceMaker = "Peace Maker"                  // 1500 pts
    case secretEnding = "WOPR's Choice"              // 2000 pts
    case diplomaticVictory = "Master Diplomat"       // 1200 pts
    case economicVictory = "Economic Tycoon"         // 1000 pts
    case supremacy = "Nuclear Supremacy"             // 800 pts
    case survival = "Sole Survivor"                  // 600 pts
    case pyrrhicVictory = "Pyrrhic Victory"          // 200 pts
    case allianceLeader = "Leader of the Free World" // 1100 pts (3.16.0)
    case nobelPeace = "Nobel Laureate"               // 1300 pts (3.16.0)
    case prosperity = "The Good Life"                // 1400 pts (3.18.12)
    case servedFullTerm = "Served Out Your Presidency" // 900 pts (3.28.0)
    case manifestDestiny = "Manifest Destiny"        // 1000 pts (3.29.0)
    case sunNeverSets = "The Sun Never Sets"          // 1200 pts (3.29.0)
    case everyRock = "Every Rock"                    // 900 pts (3.29.0)
    case honestBroker = "Honest Broker"              // 1300 pts (3.37.0: the Holy See, HolySee.swift)

    var baseScore: Int {
        switch self {
        case .secretEnding: return 2000
        case .peaceMaker: return 1500
        case .prosperity: return 1400
        case .diplomaticVictory: return 1200
        case .economicVictory: return 1000
        case .supremacy: return 800
        case .survival: return 600
        case .pyrrhicVictory: return 200
        case .allianceLeader: return 1100
        case .nobelPeace: return 1300
        case .servedFullTerm: return 900
        case .manifestDestiny: return 1000
        case .sunNeverSets: return 1200
        case .everyRock: return 900
        case .honestBroker: return 1300
        }
    }

    var description: String {
        switch self {
        case .peaceMaker:
            return "Twenty years without a war of your own or a nuclear weapon"
        case .secretEnding:
            return "Discovered WOPR's backdoor - the only winning move is not to play"
        case .diplomaticVictory:
            return "Built a treaty network with 35% of the world's nations, at peace"
        case .economicVictory:
            return "Produced 30% of world output without warfare"
        case .allianceLeader:
            return "Led the largest alliance on Earth, at peace"
        case .nobelPeace:
            return "Brokered peace between warring nations three times"
        case .prosperity:
            return "Eight years of the good life — high quality of life and approval on a lean military budget"
        case .supremacy:
            return "Last remaining nuclear power standing"
        case .survival:
            return "Survived nuclear winter and rebuilt civilization"
        case .pyrrhicVictory:
            return "Won the war but at catastrophic cost"
        case .servedFullTerm:
            return "Served every day the Constitution allowed and handed over the keys in one piece"
        case .manifestDestiny:
            return "Held every land of North America, sea to shining sea"
        case .sunNeverSets:
            return "Held land in every region of the world, so the sun never set on the flag"
        case .everyRock:
            return "Planted the flag on every one of the world's 32 small islands"
        case .honestBroker:
            return "Led the Holy See to a record of peace brokered, crises defused and lives saved"
        }
    }
}

/// Game score calculation and tracking
struct GameScore: Codable {
    var victoryType: VictoryType?
    var baseScore: Int = 0
    var turnsPlayed: Int = 0
    var nuclearVirgin: Bool = true    // Never launched nukes
    var casualtyPenalty: Int = 0
    var allianceBonus: Int = 0
    var treatyBonus: Int = 0
    var economicBonus: Int = 0
    /// Land and wealth (3.7.0): territories held, resources earned, statehoods. Optional so older records decode.
    var expansionBonus: Int? = nil
    /// Peace (3.16.0): treaty partners, Nobel moments, years of peace, share of world output.
    var peaceBonus: Int? = nil
    var difficultyMultiplier: Double = 1.0
    var finalScore: Int = 0
    var playerCountry: String = ""
    var dateAchieved: Date = Date()

    /// Calculate score from game state
    static func calculate(from gameState: GameState, victoryType: VictoryType?) -> GameScore {
        var score = GameScore()
        score.victoryType = victoryType
        score.baseScore = victoryType?.baseScore ?? 0
        score.turnsPlayed = gameState.turn
        score.playerCountry = gameState.playerCountryID

        // Nuclear virgin bonus
        score.nuclearVirgin = gameState.nuclearStrikes.filter {
            $0.attacker == gameState.playerCountryID
        }.isEmpty

        // Casualty penalty (-1 per 1000 casualties)
        score.casualtyPenalty = -(gameState.totalCasualties / 1000)

        // Alliance bonus (+20 per treaty)
        score.allianceBonus = gameState.treaties.count * 20
        score.treatyBonus = gameState.treaties.filter {
            $0.signatories.contains(gameState.playerCountryID)
        }.count * 15

        // Economic bonus (if player country still exists)
        if let player = gameState.getPlayerCountry() {
            score.economicBonus = Int(player.gdp / 1_000_000)  // Trillions to points
        }

        // Land and resources held (3.7.0)
        score.expansionBonus = ExpansionModel.scoreBonus(
            territories: gameState.heldLands.count,   // 3.37.0: installed governments count (HeldLands.swift)
            earned: gameState.shadow.resourceEarnings, statehoods: gameState.shadow.statesAdmitted.count)

        score.peaceBonus = PeaceModel.scoreBonus(gameState)

        // Difficulty multiplier
        switch gameState.difficultyLevel {
        case .easy: score.difficultyMultiplier = 1.0
        case .normal: score.difficultyMultiplier = 1.5
        case .hard: score.difficultyMultiplier = 2.0
        case .nightmare: score.difficultyMultiplier = 2.5
        }

        // Calculate final score
        var total = score.baseScore
        total += score.turnsPlayed * 5
        total += score.nuclearVirgin ? 500 : 0
        total += score.casualtyPenalty
        total += score.allianceBonus
        total += score.treatyBonus
        total += score.economicBonus
        total += score.expansionBonus ?? 0
        total += score.peaceBonus ?? 0
        total = Int(Double(total) * score.difficultyMultiplier)
        score.finalScore = max(0, total)

        return score
    }
}

/// Leaderboard entry
struct LeaderboardEntry: Identifiable, Codable {
    let id: UUID
    var playerName: String
    var score: GameScore
    var rank: Int = 0

    init(id: UUID = UUID(), playerName: String, score: GameScore, rank: Int = 0) {
        self.id = id
        self.playerName = playerName
        self.score = score
        self.rank = rank
    }

    private enum CodingKeys: String, CodingKey { case id, playerName, score, rank }

    /// Entries written before ids were persisted have no `id`; give them a stable one derived from their content.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        playerName = try c.decode(String.self, forKey: .playerName)
        score = try c.decode(GameScore.self, forKey: .score)
        rank = try c.decodeIfPresent(Int.self, forKey: .rank) ?? 0
        id = try c.decodeIfPresent(UUID.self, forKey: .id)
            ?? UUID.stable("gtnw-leaderboard|\(playerName)|\(score.finalScore)|\(score.playerCountry)|\(score.dateAchieved.timeIntervalSince1970)")
    }

    #if !GTNW_ESSENTIALS
    var formattedDate: String {
        let formatter = DateFormatter()
        formatter.dateStyle = .short
        return formatter.string(from: score.dateAchieved)
    }
    #endif
}

/// The in-memory, ranked leaderboard. Durable storage is `GameStoreService` (Games DB + local cache);
/// pass `onAdd` to persist new entries.
class LeaderboardManager: ObservableObject {
    @Published var entries: [LeaderboardEntry] = []

    private let maxEntries = 100
    private let onAdd: ((LeaderboardEntry) -> Void)?

    init(entries: [LeaderboardEntry] = [], onAdd: ((LeaderboardEntry) -> Void)? = nil) {
        self.onAdd = onAdd
        self.entries = entries
        rerank()
    }

    convenience init(records: [LeaderboardRecord], onAdd: ((LeaderboardEntry) -> Void)? = nil) {
        self.init(entries: records.map(LeaderboardEntry.init(record:)), onAdd: onAdd)
    }

    /// Add new entry to leaderboard
    @discardableResult
    func addEntry(playerName: String, score: GameScore) -> LeaderboardEntry {
        let entry = LeaderboardEntry(playerName: playerName, score: score)
        entries.append(entry)
        rerank()
        onAdd?(entry)
        return entries.first { $0.id == entry.id } ?? entry
    }

    /// Sort by score, assign ranks, keep the top `maxEntries`.
    private func rerank() {
        entries.sort { $0.score.finalScore > $1.score.finalScore }
        if entries.count > maxEntries { entries = Array(entries.prefix(maxEntries)) }
        for index in entries.indices { entries[index].rank = index + 1 }
    }

    /// Get top N entries
    func getTopEntries(count: Int = 10) -> [LeaderboardEntry] {
        return Array(entries.prefix(count))
    }

    /// Get player's best score
    func getBestScore(playerName: String) -> LeaderboardEntry? {
        return entries.filter { $0.playerName == playerName }.first
    }

    /// Get rank for score
    func getRank(for score: Int) -> Int {
        return entries.filter { $0.score.finalScore > score }.count + 1
    }
}

extension GameEngine {
    /// Each turn: track the unbroken run of "the good life" (3.18.12). `prosperousSince` marks when the current run
    /// began and is cleared the instant any condition breaks; VictoryChecker turns eight unbroken years into a win.
    func updateProsperity() {
        guard let gs = gameState, let p = gs.getPlayerCountry() else { return }
        let spending = gs.shadow.budget.spending
        let share = spending > 0 ? gs.shadow.budget.defense / spending : 1
        if VictoryChecker.isGoodLife(qol: p.profile.qualityOfLife, approval: gs.shadow.popularity, militaryShare: share) {
            if gs.shadow.prosperousSince == nil { gs.shadow.prosperousSince = gs.currentDate }
        } else {
            gs.shadow.prosperousSince = nil
        }
        self.gameState = gs
    }
}

/// Check victory conditions
class VictoryChecker {
    /// "The Good Life" (3.18.12): the conditions that must hold, unbroken, for `goodLifeDays`. Pure, so it is tested.
    static func isGoodLife(qol: Double, approval: Double, militaryShare: Double) -> Bool {
        qol >= 75 && approval >= 60 && militaryShare < 0.25
    }
    /// Eight years, in days (365.25-based), of unbroken prosperity to win.
    static let goodLifeDays = 2922

    /// Check if player has achieved victory
    static func checkVictory(gameState: GameState) -> VictoryType? {
        guard let player = gameState.getPlayerCountry(), !player.isDestroyed else {
            return nil
        }

        // 3.28.0: the presidency ran its course (term limit, or chose not to run). The best ending earned so far
        // still wins; otherwise finishing the job is the victory.
        if let ending = gameState.shadow.domesticEnding, ending.servedOut {
            gameState.shadow.domesticEnding = nil
            defer { gameState.shadow.domesticEnding = ending }
            return checkVictory(gameState: gameState) ?? .servedFullTerm
        }

        // 3.16.0: the world's own wars (the living world never sleeps) no longer block the peaceful endings; what
        // counts is the player's own record.
        let playerLaunchedNukes = gameState.nuclearStrikes.contains { $0.attacker == gameState.playerCountryID }

        // Secret ending: 50+ game years without starting a war, being at war, or any nuclear weapon used
        if gameState.elapsedYears >= 50 - 1e-6 && gameState.shadow.playerWarsStarted == 0 && player.atWarWith.isEmpty &&
           gameState.nuclearStrikes.isEmpty {
            return .secretEnding
        }

        // Peace Maker: twenty years, at peace now, no war started, no nukes
        if !playerLaunchedNukes && player.atWarWith.isEmpty && gameState.shadow.playerWarsStarted == 0 &&
           gameState.elapsedYears >= 20 - 1e-6 {
            return .peaceMaker
        }

        // The Good Life (3.18.12): eight unbroken years of high quality of life and approval on a lean military
        // budget. The run is tracked each turn in GameEngine.updateProsperity.
        if let since = gameState.shadow.prosperousSince,
           GameCalendar.days(from: since, to: gameState.currentDate) >= goodLifeDays {
            return .prosperity
        }

        // 3.37.0: the Holy See wins on its record of peace (HolySee.swift); nil for every other nation
        if let holySee = HolySeeModel.victory(gameState) { return holySee }

        // Treaty network, alliance leadership, economic dominance, Nobel moments (PeaceModel)
        if let peace = PeaceModel.victory(gameState) { return peace }

        // 3.29.0: empire victories (goals already met when the game began don't count)
        if let empire = EmpireModel.victory(gameState) { return empire }

        // Nuclear Supremacy: last nuclear power
        let nuclearPowers = gameState.countries.filter {
            !$0.isDestroyed && $0.nuclearWarheads > 0
        }
        if nuclearPowers.count == 1 && nuclearPowers.first?.id == player.id {
            return .supremacy
        }

        // Survival: survived nuclear winter
        if gameState.systems.environ.stage.rawValue >= 3 &&
           !player.isDestroyed &&
           gameState.elapsedYears >= 100 - 1e-6 {
            return .survival
        }

        return nil
    }

    /// Check if player has lost
    static func checkDefeat(gameState: GameState) -> (defeated: Bool, reason: String) {
        guard let player = gameState.getPlayerCountry() else {
            return (true, "Your nation has been destroyed")
        }

        // Domestic endings: lost election, impeachment, assassination, civil war
        if let ending = gameState.shadow.domesticEnding, !ending.servedOut {
            return (true, gameState.endingHeadline(ending))   // 3.37.0: in the regime's words
        }

        // Player country destroyed
        if player.isDestroyed {
            return (true, "Your nation has been destroyed in nuclear fire")
        }

        // Global radiation too high
        if gameState.globalRadiation > FalloutWatch.limit {
            return (true, "Earth is uninhabitable. Humanity extinct.")
        }

        // Too many casualties
        if gameState.totalCasualties > 1_000_000_000 {
            return (true, "Over 1 billion dead. Civilization has collapsed.")
        }

        // Nuclear winter extinction
        if gameState.systems.environ.stage == .extinction {
            return (true, "Nuclear winter has caused human extinction")
        }

        return (false, "")
    }
}
