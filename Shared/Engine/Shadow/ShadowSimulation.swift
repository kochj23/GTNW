//
//  ShadowSimulation.swift
//  Global Thermal Nuclear War
//
//  Wires the Shadow systems into GameEngine: new-game setup, the per-turn world step (scripted events, anxieties,
//  personality-driven AI, War Room combat, budget and aid cycles, popularity, polls, elections, impeachment,
//  assassination, advisor fates) and the player-facing verbs (advised actions, aid, budget, troops, saves).
//  Every rate is expressed per game year and scaled to the turn length through `TurnScale`.
//  Repository: https://github.com/kochj23/GTNW
//

import Foundation

enum ShadowSettings {
    static let electionsKey = "GTNW.electionsEnabled"
    static func electionsEnabled(_ d: UserDefaults = .standard) -> Bool { d.object(forKey: electionsKey) as? Bool ?? true }
}

extension GameEngine {

    // MARK: - Setup

    /// Seed profiles, budget, aid pool and the opening snapshot for a fresh game.
    func setupShadowSystems(electionsEnabled: Bool = ShadowSettings.electionsEnabled()) {
        refreshRegime()   // 3.37.0
        guard let gs = gameState else { return }
        for i in gs.countries.indices where gs.countries[i].leaderProfile == nil {
            gs.countries[i].leaderProfile = CountryProfile.derived(from: gs.countries[i])
        }
        for i in gs.countries.indices {
            gs.countries[i].profile.anxieties = AnxietyModel.targets(for: gs.countries[i], in: gs)
        }
        gs.shadow.electionsEnabled = electionsEnabled
        // Every Situation Room post gets someone, even in eras whose cabinet data lacks it.
        for role in AdviceEngine.roleOrder where !gs.advisors.contains(where: { $0.roleKey == role }) {
            gs.advisors.append(AdviceEngine.staffer(for: role, year: gs.currentYear))
        }
        gs.shadow.budget = FederalBudget.forYear(gs.currentYear)
        gs.shadow.aidRemaining = gs.shadow.budget.aidPool(gdpTrillions: gs.getPlayerCountry()?.gdp ?? 1)
        gs.shadow.lastBudgetYear = gs.currentYear
        gs.shadow.popularity = Double(gs.getPlayerCountry()?.publicApproval ?? 50)
        gs.shadow.polls = [PollRecord(date: gs.currentDate, popularity: gs.shadow.popularity)]
        gs.shadow.startSnapshot = WorldEvaluation.evaluate(gs).snapshot(date: gs.currentDate, popularity: gs.shadow.popularity)
        gs.shadow.post("\(gs.currentDateLabel): You take the oath of office. The Situation Room is yours.", date: gs.currentDate, severity: 1)
        if let r = gs.shadow.regime {   // 3.37.0: the office you hold and how it can be lost
            gs.shadow.post("You lead \(r.countryName) as \(r.terms.title). How the office can end: \(r.removal.title), if approval collapses and outrage grows\(r.terms.hasElections ? " (or at the polls)" : ""). \(r.removal.ending.headline)", date: gs.currentDate, severity: 1)
        }
        if gs.shadow.electionsEnabled {
            let e = GameCalendar.nextElection(after: gs.currentDate)
            gs.shadow.post("Next presidential election: \(GameCalendar.format(e)).", date: gs.currentDate)
            gs.shadow.campaign = CampaignState()
            initializeCampaign(asOf: gs.currentDate)   // 3.21.0: party, terms served, term limits, the calendar ahead
        }
        for i in gs.advisors.indices { AdviceEngine.refreshRecommendation(advisorIndex: i, in: gs) }
        self.gameState = gs
        processCabinets()   // 3.12.2: historical leaders of the day from the start
        adoptOwnColonies()   // 3.28.2
        gameState?.shadow.empireAtStart = gameState.map(EmpireModel.baseline)   // 3.29.0: goals met at the start don't count
        requestWorldBrief()   // 3.29.0: modern games read the real world's week (background, never blocks)
        requestWOPRLink()     // the WOPR link: counts arcade results from now (background, never blocks)
        offerAntarcticName()   // 3.36.0: a name given Antarctica in an earlier game
    }

    /// Start a scenario from the scenario list.
    func startScenario(_ s: ScenarioDefinition, difficulty: DifficultyLevel = .normal, turnLength: TurnLength? = nil, player: String = "USA",
                       seed: UInt64? = nil) {
        spectating = false
        gameState = ScenarioLoader.makeGameState(s, difficulty: difficulty, turnLength: turnLength, player: player, seed: seed)
        logMessages = []
        showingGameOver = false
        crisisManager.activeCrisis = nil
        setupShadowSystems()
        resetWorldWatch()
        gameState?.shadow.post(s.summary, date: gameState?.currentDate ?? s.startDate, severity: 1)
        beginPlaySession()
        addLog("SCENARIO: \(s.title.uppercased())", type: .system)
        addLog(s.summary, type: .info)
    }

    // MARK: - Turn step

    /// Run one turn of the Shadow world. Called from `endTurn()` after the turn counter advances.
    func processShadowTurn() {
        guard let gs = gameState, !gs.gameOver else { return }
        let from = gs.previousTurnDate, to = gs.currentDate
        let scale = gs.scale

        refreshRegime()   // 3.37.0: the player's government, before anything this turn speaks in its words
        applyOverdueSettlements()
        processFleets()
        processWMDPrograms()
        processDirtyTactics()   // 3.17.0: secret programmes, stances and the bills that come due
        processScriptedEvents(from: from, to: to)
        updateAnxietiesAndSociety(scale: scale)
        syncFronts()
        processCombat(from: from, to: to)
        processWarPowers()
        updateProsperity()       // 3.18.12: track the run toward "the good life" victory
        processWorldPolitics()   // 3.14.0: the living world
        processCivilWarRecognition()   // 3.18.x: Britain/France weigh recognizing a side
        processOccupation()
        processSubdivisions()    // 3.36.0: states and provinces: unrest, secession, the provinces a won war holds
        processAntarctica()
        processAntarcticStoryline()   // 3.36.0: stations, the treaty, rivals, the ice, the penguins
        processHolySee()              // 3.37.0: envoys, teaching documents, reform (Vatican City only)
        processPreState()
        processLandMarket()      // 3.29.0: rival bids, auctions, powers selling land they want rid of
        processClaimCampaign()   // 3.29.0: one flag (or a few) a turn until the campaign is done
        processWorldBrief()      // 3.29.0: real-world cyber news in modern games
        requestWOPRLink()        // the WOPR link: arcade results, applied when the fetch lands
        processOutbreaks()       // 3.31.0: pandemics, real and engineered
        processChemicalThreats() // 3.31.0: chemical terror and state attacks on civilians
        checkWarDoneTests()      // 3.32.0: a war that has met (or failed) its own test goes to settlement
        collectIntelligence()    // 3.32.1: reports with an age, a source and a reach
        processDispatches()      // 3.32.1: orders sent before the telegraph, arriving at last
        processPeaceTerms()      // 3.32.2: reparations paid, caps enforced, treaties eroding and breaking
        processConsequenceTurn() // 3.36.0: alliance councils expel or reprimand
        processPowerPlays()      // 3.36.0: campaigns, emergency orders and the courts, raids, limited strikes
        checkOneSitting()        // 3.32.3: a one-sitting game's clock
        processEconomy(from: from, to: to, scale: scale)
        processHomeFront()      // 3.36.0: power plays at home (numbers, central bank, stakes, shield, power bids)
        driftCongress(scale: scale)
        processDomesticPolitics(from: from, to: to, scale: scale)
        processTerritoryEconomy()   // after the poll, so its impeachment warning always precedes the next one
        processCabinets()
        processEraTransitions()   // 3.15.0
        adoptOwnColonies()   // 3.28.2
        processAdvisorFates(scale: scale)
        processHallOfInfamy()
        processPresidencyRecord()   // 3.36.0: leaks and testimony from the overruled

        // Peace streak (years of peace = peaceTurns × turn length).
        if let p = gs.getPlayerCountry(), p.atWarWith.isEmpty { gs.peaceTurns += 1 } else { gs.peaceTurns = 0 }
        gs.actionsUsedThisTurn = 0
        self.gameState = gs
    }

    /// Each turn in the Civil War scenario: Britain and France weigh recognizing a side and, once swayed enough,
    /// throw their weight behind it with arms, credit, and morale. The President sways them with ordinary diplomacy
    /// (improve relations, aid) and by winning on the battlefield. (3.18.x)
    private func processCivilWarRecognition() {
        guard let gs = gameState, gs.shadow.scenarioID == "civilwar1861",
              let csa = gs.getCountry(id: "CSA"), let union = gs.getCountry(id: "USA") else { return }
        for power in ["GBR", "FRA"] {
            guard let p = gs.getCountry(id: power) else { continue }
            // Already recognized a side? (we set the power's relation to that side very high on recognition.)
            if max(p.diplomaticRelations["USA"] ?? 0, p.diplomaticRelations["CSA"] ?? 0) >= 80 { continue }
            let relU = gs.getCountry(id: "USA")?.diplomaticRelations[power] ?? 0
            let relC = gs.getCountry(id: "CSA")?.diplomaticRelations[power] ?? 0
            let lean = CivilWarRecognition.lean(relToUnion: relU, relToCSA: relC, monthsIn: gs.turn,
                                                unionStability: union.stability, csaStability: csa.stability)
            guard let side = CivilWarRecognition.recognizedSide(lean: lean) else { continue }
            let friend = side.rawValue, foe = side == .confederacy ? "USA" : "CSA"
            gs.setRelation(from: power, to: friend, value: 85)
            gs.setRelation(from: power, to: foe, value: -60)
            if let fi = gs.countries.firstIndex(where: { $0.id == friend }) {
                gs.countries[fi].warSupport = min(100, gs.countries[fi].warSupport + 15)
                gs.countries[fi].militaryStrength = min(100, gs.countries[fi].militaryStrength + 8)
            }
            gs.shadow.post("\(p.name) recognizes \(gs.getCountry(id: friend)?.name ?? friend): arms, credit, and ships follow.",
                           date: gs.currentDate, severity: 3)
            self.gameState = gs
        }
    }

    private func processScriptedEvents(from: Date, to: Date) {
        guard let gs = gameState else { return }
        for i in gs.shadow.eventQueue.indices where !gs.shadow.eventQueue[i].fired && gs.shadow.eventQueue[i].date <= to {
            gs.shadow.eventQueue[i].fired = true
            let e = gs.shadow.eventQueue[i]
            let actor = e.actor.flatMap { gs.getCountry(id: $0) }
            let target = e.target.flatMap { gs.getCountry(id: $0) }
            if (e.actor != nil && (actor == nil || actor!.isDestroyed)) || (e.target != nil && target == nil) { continue }
            gs.shadow.post(e.text, date: e.date, severity: e.kind == .invade || e.kind == .strike ? 3 : 1)
            addLog("📅 \(GameCalendar.format(e.date)): \(e.text)", type: e.kind == .news ? .info : .warning)
            guard let t = e.target else { continue }
            switch e.kind {
            case .news: break
            case .condemn:
                if let a = e.actor { modifyDiplomaticRelation(from: a, to: t, by: -10); bumpAnxiety(t, .political, 10) }
            case .massTroops:
                bumpAnxiety(t, .military, 25)
            case .invade:
                if let a = e.actor, !(actor?.atWarWith.contains(t) ?? true) { declareWar(aggressor: a, defender: t, scripted: true) }
            case .strike:
                if let a = e.actor {
                    if let ti = gs.countries.firstIndex(where: { $0.id == t }) {
                        gs.countries[ti].damageLevel = min(100, gs.countries[ti].damageLevel + 5)
                    }
                    bumpAnxiety(t, .military, 30)
                    modifyDiplomaticRelation(from: t, to: a, by: -30)
                }
            case .assassination:
                if let ti = gs.countries.firstIndex(where: { $0.id == t }) {
                    gs.countries[ti].profile.leadership = max(5, gs.countries[ti].profile.leadership - 20)
                    gs.countries[ti].stability = max(0, gs.countries[ti].stability - 15)
                }
            case .unrest:
                if let ti = gs.countries.firstIndex(where: { $0.id == t }) {
                    gs.countries[ti].profile.outcry = min(100, gs.countries[ti].profile.outcry + 20)
                    gs.countries[ti].stability = max(0, gs.countries[ti].stability - 10)
                }
            case .ceasefire:
                if let a = e.actor { _ = sueForPeace(from: a, to: t) }
            }
        }
    }

    func bumpAnxiety(_ id: String, _ kind: ThreatAnxieties.Kind, _ amount: Double) {
        guard let gs = gameState, let i = gs.countries.firstIndex(where: { $0.id == id }) else { return }
        gs.countries[i].profile.anxieties[kind] += amount
    }

    private func updateAnxietiesAndSociety(scale: TurnScale) {
        guard let gs = gameState else { return }
        var spikes: [(String, ThreatAnxieties.Kind)] = []
        let targets = gs.countries.map { $0.isDestroyed ? ThreatAnxieties() : AnxietyModel.targets(for: $0, in: gs) }
        for i in gs.countries.indices where !gs.countries[i].isDestroyed {
            var p = gs.countries[i].profile
            let old = p.anxieties
            p.anxieties = AnxietyModel.step(old, toward: targets[i], scale: scale)
            if let k = AnxietyModel.spike(from: old, to: p.anxieties) { spikes.append((gs.countries[i].id, k)) }

            // Social outcry drifts toward a level set by stability, quality of life and (for the U.S.) popularity.
            let c = gs.countries[i]
            var outcryTarget = Double(max(0, 50 - c.stability)) * 0.8 + (100 - p.qualityOfLife) * 0.2
            if c.isPlayerControlled { outcryTarget += max(0, 40 - gs.shadow.popularity) * 1.5 }
            let keep = GameMath.pow(0.5, scale.yearFraction / 0.5)
            p.outcry = min(100, max(0, p.outcry * keep + outcryTarget * (1 - keep)))
            // Leadership tracks stability.
            p.leadership = min(100, max(5, p.leadership * keep + (Double(c.stability) * 0.7 + 15) * (1 - keep)))
            gs.countries[i].profile = p

            // Unrest in a territory is an insurgency against its owner, not a change of government.
            if c.isTerritory {
                if p.outcry > 85 && Double.random(in: 0..<1, using: &gs.rng) < scale.probability(annual: 0.5) {
                    gs.countries[i].stability = max(0, c.stability - 5)
                    if c.territoryOf == gs.playerCountryID { gs.shadow.popularity = PopularityModel.clamp(gs.shadow.popularity - 1) }
                    gs.shadow.post("Insurgents strike occupation forces in \(c.name).", date: gs.currentDate, severity: 2)
                }
                continue
            }

            // Governments under enough pressure fall.
            if !c.isPlayerControlled && p.outcry > 85 && c.stability < 20
                && Double.random(in: 0..<1, using: &gs.rng) < scale.probability(annual: 0.5) {
                let new = LeaderIdeology.allCases.randomElement(using: &gs.rng) ?? .nationalism
                gs.countries[i].profile.ideology = new
                gs.countries[i].profile.outcry = 30
                gs.countries[i].stability = 45
                gs.countries[i].government = new.isDemocratic ? .republic : .military
                if new == .theocracy || new == .islamicRepublic {
                    // 3.29.0: clerics of any faith (or of the old gods) can take power, not only Islamic ones.
                    let faith = proclaimTheocracy(i)
                    gs.shadow.post("Government falls in \(c.name); \(faith.proclamation(of: gs.countries[i].name))", date: gs.currentDate, severity: 2)
                } else {
                    gs.shadow.post("Government falls in \(c.name); the new regime proclaims \(new.rawValue).", date: gs.currentDate, severity: 2)
                }
            }
        }
        for (id, kind) in spikes.prefix(4) {
            guard let c = gs.getCountry(id: id) else { continue }
            let text = "\(c.name) is alarmed: \(kind.label.lowercased()) anxiety is spiking (\(Int(c.profile.anxieties[kind])))."
            gs.shadow.post(text, date: gs.currentDate, severity: c.isPlayerControlled ? 2 : 1)
            // A spike at home, or in a major power, can become a crisis on the President's desk.
            let major = c.isPlayerControlled || c.profile.strategicValue > 70
            if major && crisisManager.activeCrisis == nil && Double.random(in: 0..<1, using: &gs.rng) < 0.5 {
                let type: CrisisEventType
                switch kind {
                case .nuclear: type = .falseAlarm
                case .military: type = .rogueCommander
                case .political: type = .militaryCoup
                case .economic: type = .economicCollapse
                case .social: type = .civilUnrest
                }
                guard let crisis = crisisManager.createCrisis(type: type, gameState: gs) else { continue }
                crisisManager.presentCrisis(crisis)
                addLog("🚨 ANXIETY SPIKE → CRISIS: \(crisis.title)", type: .critical)
                addLog("   \(Quotations.line(crisis.epigraph))", type: .info)
            }
        }
        // Natural disasters (3.18.14): an era-agnostic shock, independent of anxiety — a modest annual chance
        // scaled to the turn length, only when the President isn't already handling a crisis.
        if crisisManager.activeCrisis == nil, Double.random(in: 0..<1, using: &gs.rng) < gs.scale.probability(annual: 0.04),
           let disaster = crisisManager.createCrisis(type: .naturalDisaster, gameState: gs) {
            crisisManager.presentCrisis(disaster)
            gs.flash(disaster.affectedCountries, .disaster, disaster.title)
            addLog("🌀 DISASTER: \(disaster.title)", type: .critical)
        }
        // 3.20.0: emergencies abroad (3.21.1: about four a game year, one a turn at most), each a decision (send aid, evacuate, sanction…).
        let emergencies = min(WorldWatch.maxEmergenciesPerTurn, gs.scale.integer(annual: WorldWatch.emergenciesPerYear, using: &gs.rng))
        for _ in 0..<max(0, emergencies) {
            guard let e = crisisManager.createCrisis(type: .worldDisaster, gameState: gs) else { continue }
            gs.flash(e.affectedCountries, .disaster, e.title)
            gs.shadow.post(e.title, date: gs.currentDate, severity: 2)
            // 3.21.1: a busy desk gets the news, not another decision.
            let waiting = crisisManager.pendingCrises.count + (crisisManager.activeCrisis == nil ? 0 : 1)
            guard waiting < WorldWatch.busyDesk else {
                addLog("🌐 WORLD EMERGENCY (news only — your desk is full): \(e.title)", type: .warning)
                continue
            }
            crisisManager.presentCrisis(e)
            addLog("🌐 WORLD EMERGENCY: \(e.title)", type: .critical)
            addLog("   \(Quotations.line(e.epigraph))", type: .info)
        }
    }

    // MARK: World watch (3.20.0)

    /// Forget the old world: a new game, scenario or loaded save starts a fresh baseline and an empty queue.
    func resetWorldWatch() {
        crisisManager.pendingCrises = []
        crisisManager.worldBaseline = gameState.map(WorldWatch.snapshot)
        // 3.33.0: the chat gates live on a shared service; a new or loaded game starts them fresh, or the last game's
        // conversations would change this one's rolls (two games from one seed must play the same).
        diplomacyService.lastSpoke = [:]
    }

    /// Compare the world with the last watch: every new war and change of power is posted, and the most
    /// important become decisions on the President's desk. Runs once a turn after every nation has moved.
    func watchWorld() {
        guard let gs = gameState, !gs.gameOver else { return }
        guard let base = crisisManager.worldBaseline else { crisisManager.worldBaseline = WorldWatch.snapshot(gs); return }
        let found = WorldWatch.changes(from: base, to: gs)
        crisisManager.worldBaseline = WorldWatch.snapshot(gs)
        for h in found.headlines {
            gs.shadow.post(h, date: gs.currentDate, severity: 2)
            addLog("🌐 \(h)", type: .warning)
        }
        for c in found.decisions {
            crisisManager.presentCrisis(c)
            addLog("🚨 DECISION: \(c.title)", type: .critical)
            addLog("   \(Quotations.line(c.epigraph))", type: .info)
        }
    }

    // MARK: Personality-driven AI

    /// Chance a computer-run country acts this turn: about four moves a game year, at most one per turn.
    /// 3.14.0: scaled by difficulty (Nightmare ≈ ten moves a year).
    func aiActionProbability(_ gs: GameState) -> Double { min(1, 4 * gs.turnLength.yearFraction * WorldPolitics.activity(gs.difficultyLevel)) }

    func executeWorldMove(_ move: WorldMove, for country: Country) {
        guard let gs = gameState, let i = gs.countries.firstIndex(where: { $0.id == country.id }) else { return }
        // 3.29.0: no war on a nation it can't get at (no border, no coast and navy, no bombers or missiles in range).
        if case .attack(let t) = move, !Reach.canReach(country.id, t, in: gs) {
            return executeWorldMove(Reach.fallback(for: country, against: t), for: country)
        }
        let flag = country.flag, name = country.name
        func tname(_ id: String) -> String { gs.getCountry(id: id)?.name ?? id }
        func againstUS(_ id: String) -> Bool { id == gs.playerCountryID }
        switch move {   // 3.28.0: the map shows who did what to whom (wars flash in declareWar)
        case .improveRelations(let t): gs.flash([country.id, t], .friendly, "\(name) courts \(tname(t))")
        case .tradeTies(let t): gs.flash([country.id, t], .friendly, "\(name) signs a trade deal with \(tname(t))")
        case .seekAlliance(let t): gs.flash([country.id, t], .friendly, "\(name) seeks an alliance with \(tname(t))")
        case .condemn(let t): gs.flash([country.id, t], .hostile, "\(name) condemns \(tname(t))")
        case .covertAction(let t): gs.flash([country.id, t], .hostile, "\(name) runs a covert operation against \(tname(t))")
        case .supportRebels(let t): gs.flash([country.id, t], .hostile, "\(name) arms rebels in \(tname(t))")
        case .threaten(let t): gs.flash([country.id, t], .hostile, "\(name) threatens \(tname(t))")
        default: break
        }
        switch move {
        case .wait:
            break
        case .improveRelations(let t):
            modifyDiplomaticRelation(from: country.id, to: t, by: 8)
            modifyDiplomaticRelation(from: t, to: country.id, by: 5)
            gs.aiActionSummary.append("\(flag) \(name) 🤝 courts \(tname(t))")
            gs.shadow.worldStats["diplomacy", default: 0] += 1
        case .tradeTies(let t):
            modifyDiplomaticRelation(from: country.id, to: t, by: 5)
            gs.countries[i].economicStrength = min(100, gs.countries[i].economicStrength + 1)
            if let j = gs.countries.firstIndex(where: { $0.id == t }) { gs.countries[j].economicStrength = min(100, gs.countries[j].economicStrength + 1) }
            gs.aiActionSummary.append("\(flag) \(name) 💱 signs a trade deal with \(tname(t))")
            gs.shadow.worldStats["diplomacy", default: 0] += 1
        case .condemn(let t):
            modifyDiplomaticRelation(from: t, to: country.id, by: -8)
            bumpAnxiety(t, .political, 6)
            gs.aiActionSummary.append("\(flag) \(name) 📢 condemns \(tname(t))")
            if againstUS(t) { gs.shadow.post("\(name) publicly condemns the United States.", date: gs.currentDate, severity: 1) }
        case .armsBuildup:
            gs.countries[i].militaryStrength = min(100, gs.countries[i].militaryStrength + 2)
            gs.countries[i].gdp = max(0.001, gs.countries[i].gdp * 0.995)
            gs.aiActionSummary.append("\(flag) \(name) 🪖 expands its armed forces")
        case .nuclearBuildup:
            guard gs.currentYear >= 1945, !nuclearProgramDelayed(country.id) else { break }   // 3.36.0: a struck programme waits
            gs.countries[i].nuclearWarheads += max(1, gs.countries[i].nuclearWarheads / 50)
            if gs.countries[i].nuclearStatus == .none { gs.countries[i].nuclearStatus = .developing }
            gs.aiActionSummary.append("\(flag) \(name) ☢️ expands its nuclear program")
        case .seekAlliance(let t):
            if !country.alliances.contains(t) {
                formAlliance(country1: country.id, country2: t)
                gs.shadow.worldStats["diplomacy", default: 0] += 1
                gs.shadow.post("\(name) and \(tname(t)) sign an alliance.", date: gs.currentDate, severity: 1)
            }
        case .covertAction(let t):
            if let j = gs.countries.firstIndex(where: { $0.id == t }) {
                gs.countries[j].stability = max(0, gs.countries[j].stability - 3)
                gs.countries[i].spyNetworks[t] = min(100, (gs.countries[i].spyNetworks[t] ?? 0) + 10)
            }
            if Double.random(in: 0..<1, using: &gs.rng) < 0.35 {
                modifyDiplomaticRelation(from: t, to: country.id, by: -20)
                gs.aiActionSummary.append("\(flag) \(name) 🕵️ caught running agents in \(tname(t))")
                if againstUS(t) { gs.shadow.post("\(GameState.counterspies(gs.currentYear)) arrest agents working for \(name).", date: gs.currentDate, severity: 2) }
            }
        case .supportRebels(let t):
            if let j = gs.countries.firstIndex(where: { $0.id == t }) {
                gs.countries[j].profile.outcry = min(100, gs.countries[j].profile.outcry + 8)
                gs.countries[j].stability = max(0, gs.countries[j].stability - 4)
            }
            gs.aiActionSummary.append("\(flag) \(name) 🔫 arms rebels in \(tname(t))")
        case .threaten(let t):
            executeAIAction(.threatenNuclearStrike(target: t), for: country)
            if againstUS(t) { gs.shadow.post("\(name) threatens the United States with nuclear retaliation.", date: gs.currentDate, severity: 3) }
        case .attack(let t):
            executeAIAction(.declareWar(target: t), for: country)
            gs.shadow.worldStats["wars", default: 0] += 1
            gs.shadow.post("\(name) attacks \(tname(t)).", date: gs.currentDate, severity: 3)
        case .internalReform:
            gs.countries[i].profile.qualityOfLife = min(100, gs.countries[i].profile.qualityOfLife + 1)
            gs.countries[i].profile.outcry = max(0, gs.countries[i].profile.outcry - 3)
        }
        self.gameState = gs
    }

    // MARK: War Room

    /// Keep one front per active war.
    func syncFronts() {
        guard let gs = gameState else { return }
        for w in gs.activeWars where !gs.shadow.fronts.contains(where: { $0.status == .fighting && $0.attacker == w.aggressor && $0.defender == w.defender }) {
            guard let a = gs.getCountry(id: w.aggressor), let d = gs.getCountry(id: w.defender) else { continue }
            var f = CombatModel.makeFront(attacker: a, defender: d, date: gs.currentDate)
            if a.id == gs.playerCountryID {
                // 3.9.0: the President can only send the troops he has.
                f.attackerTroops = min(f.attackerTroops, max(1, AttackSizing.freeTroops(gs)))
            } else {
                // 3.9.0: computer-run countries size their own offensives (AttackSizing.aiPreset).
                f.attackerTroops = AttackSizing.aiTroops(attacker: a, defender: d)
            }
            f.attackerInitial = f.attackerTroops
            gs.shadow.fronts.append(f)
        }
        for i in gs.shadow.fronts.indices where gs.shadow.fronts[i].status == .fighting {
            let f = gs.shadow.fronts[i]
            let stillAtWar = gs.activeWars.contains { $0.aggressor == f.attacker && $0.defender == f.defender }
            if !stillAtWar { gs.shadow.fronts[i].status = .ceasefire }
        }
        // Keep the list readable.
        if gs.shadow.fronts.count > 60 {
            gs.shadow.fronts.removeAll { $0.status != .fighting && $0.lastBattle < gs.date(atTurn: max(0, gs.turn - gs.scale.turns(forYears: 2))) }
        }
    }

    func processCombat(from: Date, to: Date) {
        guard let gs = gameState else { return }
        let days = Double(max(1, GameCalendar.days(from: from, to: to)))
        var weeks = Int(days / 7)
        if Double.random(in: 0..<1, using: &gs.rng) < (days / 7 - Double(weeks)) { weeks += 1 }
        guard weeks > 0 else { return }
        for i in gs.shadow.fronts.indices where gs.shadow.fronts[i].status == .fighting {
            for _ in 0..<weeks {
                var f = gs.shadow.fronts[i]
                guard let a = gs.getCountry(id: f.attacker), let d = gs.getCountry(id: f.defender) else { break }
                // 3.29.0: two computer-run nations of comparable size fight a war of attrition (AttritionModel).
                if !f.involvesUS, f.attacker != gs.playerCountryID, f.defender != gs.playerCountryID,
                   !AttritionModel.isMismatch(attacker: a, defender: d) {
                    let o = AttritionModel.week(&f, attacker: a, defender: d, in: gs,
                                                rolls: (Double.random(in: 0..<1, using: &gs.rng), Double.random(in: 0..<1, using: &gs.rng)))
                    gs.totalCasualties += Int((o.attackerLosses + o.defenderLosses) * 300 + o.civilianLosses * 1000)
                    let share = AttritionModel.strongerShare(a, d)   // 3.30.0: the historical base rate for this ratio
                    let verdict = AttritionModel.verdict(&f, year: gs.currentYear, difficulty: gs.difficultyLevel, strongerShare: share)
                    gs.shadow.fronts[i] = f
                    if verdict != .fighting { resolveFront(index: i, verdict: verdict); break }
                    if Double.random(in: 0..<1, using: &gs.rng) < AttritionModel.ceasefireChance(f, year: gs.currentYear, strongerShare: share),
                       !WorldPolitics.rivalries.contains(where: { $0.war && Set([$0.a, $0.b]) == Set([f.attacker, f.defender]) && $0.from <= gs.currentYear && gs.currentYear <= $0.to }) {
                        makePeace(f.attacker, f.defender)
                        gs.shadow.fronts[i].status = .ceasefire
                        break
                    }
                    continue
                }
                let o = CombatModel.battle(f, attackerStrength: a.militaryStrength, defenderStrength: d.militaryStrength,
                                           rolls: (Double.random(in: 0..<1, using: &gs.rng), Double.random(in: 0..<1, using: &gs.rng)))
                let usLoss = CombatModel.apply(o, to: &f, date: to)
                gs.totalCasualties += Int((o.attackerLosses + o.defenderLosses) * 300 + o.civilianLosses * 1000)
                // War-weariness, scaled by the decade's appetite for foreign blood (3.18.9): Vietnam losses bite
                // far harder than 1898 or 1943 ones.
                if usLoss > 0.5 { gs.shadow.popularity = PopularityModel.clamp(gs.shadow.popularity - usLoss * 0.05 * EraMood.interventionMood(year: gs.currentYear)) }
                let verdict = CombatModel.verdict(f)
                gs.shadow.fronts[i] = f
                if verdict != .fighting {
                    resolveFront(index: i, verdict: verdict)
                    break
                }
            }
        }
    }

    /// End a front: surrender and a new government, or a withdrawal.
    func resolveFront(index i: Int, verdict: FrontStatus) {
        guard let gs = gameState, gs.shadow.fronts.indices.contains(i) else { return }
        var f = gs.shadow.fronts[i]
        f.status = verdict
        gs.shadow.fronts[i] = f
        noteFrontResolved(f, verdict: verdict)   // 3.36.0: who surrendered, and whether we lost
        guard let ai = gs.countries.firstIndex(where: { $0.id == f.attacker }),
              let di = gs.countries.firstIndex(where: { $0.id == f.defender }) else { return }
        let aName = gs.countries[ai].name, dName = gs.countries[di].name
        // End the war record without the peace-treaty relationship bonus.
        gs.countries[ai].atWarWith.remove(f.defender)
        gs.countries[di].atWarWith.remove(f.attacker)
        gs.activeWars.removeAll { $0.aggressor == f.attacker && $0.defender == f.defender }
        let player = gs.playerCountryID
        if verdict == .attackerWon {
            if gs.countries[di].isPlayerControlled {
                gs.shadow.moveApproval(-25, because: "defeat by \(aName)")
                gs.shadow.post("The United States accepts humiliating terms from \(aName).", date: gs.currentDate, severity: 3)
            } else if f.attacker == player || f.usSide == f.attacker {
                // A U.S. victory: the President decides the country's future (annex it, or choose its government).
                if !gs.shadow.pendingSettlements.contains(where: { $0.loser == f.defender }) {
                    gs.shadow.pendingSettlements.append(PostWarSettlement(loser: f.defender, victor: f.attacker, date: gs.currentDate))
                }
                gs.shadow.post("\(dName) surrenders to \(aName). Washington must decide its future.", date: gs.currentDate, severity: 3)
            } else {
                var loser = gs.countries[di]
                CombatModel.installGovernment(on: &loser, by: gs.countries[ai])
                gs.countries[di] = loser
                gs.shadow.post("\(dName) surrenders to \(aName). A new government is installed in \(gs.countries[di].capital).", date: gs.currentDate, severity: 3)
                self.gameState = gs
                writePeaceTerms(victor: f.attacker, loser: f.defender, negotiated: false)   // 3.32.2
            }
            if f.attacker == player || f.usSide == f.attacker { gs.warsWon += 1; gs.shadow.moveApproval(6, because: "victory over \(dName)") }
            // 3.32.3: a war won in a season teaches the room that wars are won in a season.
            self.gameState = gs
            recordDoctrine(.rapidWar, actor: f.attacker, won: true,
                           days: GameCalendar.days(from: f.startDate, to: gs.currentDate),
                           note: "the war on \(dName) was won")
        } else {
            gs.countries[ai].stability = max(0, gs.countries[ai].stability - 15)
            gs.countries[ai].profile.outcry = min(100, gs.countries[ai].profile.outcry + 15)
            gs.shadow.post("\(aName)'s offensive collapses; its forces withdraw from \(dName).", date: gs.currentDate, severity: 2)
            if f.defender == player || f.usSide == f.defender { gs.warsWon += 1; gs.shadow.moveApproval(4, because: "\(aName)'s offensive beaten back") }
            if f.attacker == player { gs.shadow.moveApproval(-15, because: "the failed offensive against \(dName)") }
            self.gameState = gs
            recordDoctrine(.rapidWar, actor: f.attacker, won: false, note: "the offensive against \(dName) failed")
        }
        gs.shadow.logWar("\(GameCalendar.format(gs.currentDate)): \(verdict == .attackerWon ? "\(dName) surrendered to \(aName)" : "\(aName) withdrew from \(dName)").")
        ShadowPack.shared.play(verdict == .attackerWon ? "sfx.war6" : "sfx.negotiation")
        self.gameState = gs
        recordPlayerWarEnd(attacker: f.attacker, defender: f.defender, usSide: f.usSide, attackerWon: verdict == .attackerWon)   // 3.36.0
    }

    /// Carry out the President's decision for a vanquished country. Unknown ids are ignored.
    @discardableResult
    func settle(_ settlementID: UUID, choice: SettlementChoice) -> Bool {
        guard let gs = gameState, let si = gs.shadow.pendingSettlements.firstIndex(where: { $0.id == settlementID }) else { return false }
        let s = gs.shadow.pendingSettlements.remove(at: si)
        guard let li = gs.countries.firstIndex(where: { $0.id == s.loser }),
              let vi = gs.countries.firstIndex(where: { $0.id == s.victor }) else { self.gameState = gs; return false }
        let name = gs.countries[li].name
        var loser = gs.countries[li]
        // 3.32.2: the terms the settlement leaves on paper — what was kept, paid and promised. Signed before the
        // settlement is announced, so the headline the President reads last is the settlement itself, and the
        // indemnity is figured on the country as it stood when it lost.
        switch choice {
        case .annex:
            writePeaceTerms(victor: s.victor, loser: s.loser, negotiated: false, territory: [s.loser])
        case .government(let g):
            writePeaceTerms(victor: s.victor, loser: s.loser, negotiated: false, alliance: g == .clientState)
        case .victorsModel:
            writePeaceTerms(victor: s.victor, loser: s.loser, negotiated: false)
        }
        switch choice {
        case .annex:
            let owner = gs.countries[gs.countries.firstIndex(where: { $0.id == gs.playerCountryID }) ?? vi]
            let seized = CombatModel.annex(&loser, to: owner)
            gs.countries[li] = loser
            if let oi = gs.countries.firstIndex(where: { $0.id == owner.id }) {
                gs.countries[oi].nuclearWarheads += seized
                gs.countries[oi].strategicNukes += seized
                gs.countries[oi].alliances.insert(loser.id)
                gs.countries[oi].diplomaticRelations[loser.id] = 100
            }
            // The world reacts: rivals furious, everyone else uneasy, allies quiet.
            for i in gs.countries.indices where !gs.countries[i].isDestroyed && !gs.countries[i].isTerritory
                && gs.countries[i].id != owner.id {
                let hit = gs.countries[i].alliances.contains(owner.id) ? -3 : (gs.countries[i].alignment == .eastern ? -20 : -10)
                modifyDiplomaticRelation(from: gs.countries[i].id, to: owner.id, by: hit)
            }
            gs.shadow.ruthlessness += 15
            gs.shadow.expansionLog.append(gs.currentDate)
            gs.shadow.claimDates[loser.id] = gs.currentDate
            // 3.28.0: its islands and other holdings come with it.
            for i in gs.countries.indices where gs.countries[i].territoryOf == loser.id { gs.countries[i].territoryOf = owner.id }
            for land in gs.colonyLandIDs.sorted() where gs.preState(land)?.era.owner == loser.id {
                annexLand(land, troops: 1, stability: 60, outcry: 5)
            }
            // 3.9.0: an occupation garrison, as much as is needed and free.
            gs.shadow.garrisons[loser.id] = max(1, min(OccupationModel.neededGarrison(loser), AttackSizing.freeTroops(gs)).rounded())
            let title = CombatModel.territoryTitle(ownerID: owner.id, ownerName: owner.name)
            let owned = owner.id == "USA" ? "U.S." : owner.name
            gs.shadow.post("\(name) is annexed as a \(owned) territory. \(seized > 0 ? "\(seized) warheads seized. " : "")Occupation begins.",
                           date: gs.currentDate, severity: 3)
            gs.shadow.logWar("\(GameCalendar.format(gs.currentDate)): \(name) annexed as \(title).")
        case .government(let g):
            CombatModel.installChosenGovernment(g, on: &loser, by: gs.countries[vi])
            gs.countries[li] = loser
            if g == .clientState { gs.countries[vi].alliances.insert(loser.id) }
            gs.countries[vi].diplomaticRelations[loser.id] = loser.diplomaticRelations[s.victor] ?? 0
            if g == .theocracy {   // 3.29.0: clerics of a faith drawn for the land
                let faith = proclaimTheocracy(li)
                gs.shadow.post("A new government is installed in \(loser.capital): \(faith.proclamation(of: name))", date: gs.currentDate, severity: 3)
            } else {
                gs.shadow.post("A new government is installed in \(loser.capital): \(name) becomes a \(g.title.lowercased()).", date: gs.currentDate, severity: 3)
            }
            gs.shadow.logWar("\(GameCalendar.format(gs.currentDate)): \(name) — \(g.title) installed.")
        case .victorsModel:
            CombatModel.installGovernment(on: &loser, by: gs.countries[vi])
            if loser.government == .theocracy { loser.faith = gs.countries[vi].stateFaith }   // 3.29.0: the victor's faith
            gs.countries[li] = loser
            gs.shadow.post("A new government is installed in \(loser.capital).", date: gs.currentDate, severity: 3)
        }
        self.gameState = gs
        if s.victor == gs.playerCountryID, choice != .annex { noteInstalledGovernment(s.loser) }   // 3.37.0: held land
        return true
    }

    /// Settlements the President didn't decide during the turn get the pre-3.2 default.
    func applyOverdueSettlements() {
        guard let gs = gameState else { return }
        for s in gs.shadow.pendingSettlements where s.date < gs.currentDate { settle(s.id, choice: .victorsModel) }
    }

    /// Send an expedition to an unclaimed land (3.3.0). There's no government or army to fight, so it is taken at
    /// once as a U.S. territory, at the cost of one action and a little goodwill abroad (rivals by 5, others by 2).
    /// The caller then asks the President to name it. False if the land isn't unclaimed or no action is left.
    /// `troops` (3.4.0, thousands, at least 1 and no more than are free) stays on as the garrison; the 5K standard
    /// is the pre-3.4 expedition, and the world's reaction scales with size × (0.75 + 0.25 m).
    @discardableResult
    /// `spendAction: false` when the landing is part of an order already paid for (a 3.5.0 amphibious fleet).
    func claimLand(_ id: String, troops: Double = AttackSizing.expeditionStandard, spendAction: Bool = true) -> Bool {
        // 3.32.1: before the telegraph an order to a distant shore can go out with no word coming back. It costs
        // no action (the 3.28.2 rule) and is carried out when the dispatch finally arrives.
        if spendAction, dispatchGoesDark(land: id, kind: "claim_land", troops: troops) { return true }
        guard let gs = gameState, !spendAction || gs.actionsRemaining > 0, gs.unclaimedLandIDs.contains(id),
              troops.isFinite, troops >= 1, troops <= max(AttackSizing.expeditionStandard, AttackSizing.freeTroops(gs)),
              let land = WorldCountriesDatabase.template(id: id), let owner = gs.getPlayerCountry(),
              let oi = gs.countries.firstIndex(where: { $0.id == owner.id }) else { return false }
        let claimed = CombatModel.claim(land, for: owner, troops: troops)
        gs.countries.append(claimed)
        gs.countries[oi].alliances.insert(id)
        gs.countries[oi].diplomaticRelations[id] = 100
        gs.shadow.garrisons[id] = troops
        // 3.7.0: the reaction depends on the era and on how many lands were taken this year (ExpansionModel.politics).
        let nth = ExpansionModel.takenLastYear(gs, before: gs.currentDate) + 1
        let politics = ExpansionModel.politics(year: gs.currentYear, nth: nth)
        gs.shadow.expansionLog.append(gs.currentDate)
        gs.shadow.claimDates[id] = gs.currentDate
        let f = AttackSizing.relationFactor(scale: troops / AttackSizing.expeditionStandard) * politics.worldFactor
        for i in gs.countries.indices where !gs.countries[i].isDestroyed && !gs.countries[i].isTerritory
            && gs.countries[i].id != owner.id && !gs.countries[i].alliances.contains(owner.id) {
            let base = gs.countries[i].alignment == .eastern ? -5.0 : -2.0
            modifyDiplomaticRelation(from: gs.countries[i].id, to: owner.id, by: Int((base * f).rounded()))
        }
        gs.shadow.ruthlessness += politics.ruthlessness
        gs.shadow.moveApproval(politics.popularity, because: "land claims")
        // 3.10.0: claiming Antarctica breaks the Antarctic Treaty from 23 Jun 1961 (restricted since signing in 1959).
        let antarcticStatus = id == Antarctica.id ? gs.antarcticClaimStatus : .legal   // 3.36.0: the President's treaty standing
        if antarcticStatus != .legal {
            applyTreatyCost(antarcticStatus, target: nil)
            gs.shadow.post(antarcticStatus == .treatyBanned ? "The claim on Antarctica violates the Antarctic Treaty. The signatories protest."
                           : "The claim on Antarctica defies the newly signed Antarctic Treaty.", date: gs.currentDate, severity: 3)
        }
        let owned = owner.id == "USA" ? "U.S." : owner.name
        gs.shadow.post("An expedition plants the flag in \(claimed.name). It is now a \(owned) territory.", date: gs.currentDate, severity: 2)
        gs.shadow.logWar("\(GameCalendar.format(gs.currentDate)): unclaimed \(claimed.name) claimed as \(CombatModel.territoryTitle(ownerID: owner.id, ownerName: owner.name)).")
        logPlayEvent("claimed_land", detail: ["land": id, "name": PlayHistory.text(claimed.name), "troops_k": Int(troops),
                                              "game_date": PlayHistory.day(gs.currentDate)])
        self.gameState = gs
        if id == Antarctica.id { antarcticaClaimed() }   // 3.36.0: counter-claims, a name carried over
        if spendAction { completePlayerAction() }
        return true
    }

    /// 3.4.0: what the size of an offensive adds on top of the pre-3.4 attack (see `AttackSizing` for the maths).
    /// At Standard (m = 1) it changes nothing in the world; it only records the order and any aircraft shot down.
    func applySizedFallout(_ action: PresidentialAction, target: String, size: AttackSize, scale m: Double,
                           kinds: [ForceKind], success: Bool) {
        guard let gs = gameState, let t = gs.getCountry(id: target) else { return }
        let player = gs.playerCountryID
        func front() -> Int? {
            syncFronts()
            return gs.shadow.fronts.firstIndex { $0.status == .fighting && $0.attacker == player && $0.defender == target }
        }
        // Ground troops: the new front opens with the force the President sent.
        if success, kinds.contains(.troops), m != 1, let i = front(), gs.shadow.fronts[i].battles == 0 {
            gs.shadow.fronts[i].attackerTroops = size.troops
            gs.shadow.fronts[i].attackerInitial = size.troops
        }
        // Air: the target's air defences down some aircraft; a bigger raid also thins the enemy's front line.
        var lost = 0
        if kinds.contains(.aircraft) {
            lost = AttackSizing.aircraftLost(sorties: size.aircraft, against: t)
            gs.shadow.aircraftLost += lost
            let blow = AttackSizing.airBlow(scale: m)
            if success, blow > 0, let i = front() {
                let killed = gs.shadow.fronts[i].defenderTroops * blow
                gs.shadow.fronts[i].defenderTroops -= killed
                gs.shadow.fronts[i].defenderDead += killed * 0.3
                gs.totalCasualties += Int(killed * 300)
            }
        }
        // The world reacts to the size of it, and a very large attack climbs the escalation ladder.
        // 3.12.0: a coalition shares the world's reaction.
        let hit = Int((Double(AttackSizing.worldHit(scale: m)) * opinionShare(against: target)).rounded())
        if hit > 0 {
            for c in gs.countries where c.id != player && c.id != target && !c.isDestroyed && !c.isTerritory {
                modifyDiplomaticRelation(from: c.id, to: player, by: -hit)
            }
        }
        gs.shadow.ruthlessness += Double(AttackSizing.ruthlessness(scale: m))
        if AttackSizing.escalates(scale: m) { raiseDEFCON() }
        let what = AttackSizing.describe(size, kinds: kinds)
        addLog("🎯 \(action.rawValue.uppercased()) on \(t.name): \(what)\(lost > 0 ? " — \(lost) aircraft lost" : "")", type: .warning)
        var detail: [String: Any] = ["action": action.rawValue, "target": target, "target_name": PlayHistory.text(t.name),
                                     "scale": PlayHistory.num(m, places: 100), "success": success, "summary": PlayHistory.text(what),
                                     "game_date": PlayHistory.day(gs.currentDate)]
        for k in kinds { detail[k.rawValue] = k == .troops ? Int(size.troops) : Int(size.amount(k)) }
        if kinds.contains(.aircraft) { detail["aircraft_lost"] = lost }
        logPlayEvent("attack_ordered", detail: detail)
        self.gameState = gs
    }

    /// Give one of the President's territories a new name (3.3.0). False for an invalid name (see
    /// `CombatModel.validTerritoryName`) or a country that isn't the player's territory. Renaming to the current
    /// name is accepted and changes nothing, so a resubmitted sheet is harmless. 3.36.0: through `rename` (Renaming.swift).
    @discardableResult
    func renameTerritory(_ id: String, to raw: String) -> Bool {
        guard let gs = gameState, gs.getCountry(id: id)?.territoryOf == gs.playerCountryID else { return false }
        return rename(.country(id), to: raw).succeeded
    }

    /// 3.28.0: the war card's "Declare war on X": war, troops on the move, a blockade, and a call to our allies.
    func executeWarPlan(against enemy: String) {
        guard let gs = gameState, let me = gs.getPlayerCountry(), let foe = gs.getCountry(id: enemy),
              !foe.isDestroyed, enemy != me.id else { return }
        declareWar(aggressor: me.id, defender: enemy)   // no-op if we're already at war
        syncFronts()
        // Troops: half of what's free goes to the victim's front; our own front against the enemy opened with the rest.
        let free = AttackSizing.freeTroops(gs)
        if free >= 2, let f = gs.shadow.fronts.first(where: { $0.status == .fighting && ($0.attacker == enemy || $0.defender == enemy)
                                                             && $0.attacker != me.id && $0.defender != me.id }) {
            let side = f.attacker == enemy ? f.defender : f.attacker
            if commitTroops(frontID: f.id, side: side, thousands: (free / 2).rounded(.down)) {
                addLog("🪖 \(Int((free / 2).rounded(.down)))K troops move to the front beside \(gs.getCountry(id: side)?.name ?? side).", type: .warning)
            }
        }
        // Blockade, if the enemy has a coast.
        if !NavalModel.isLandlocked(enemy) {
            executeShadowPresidentAction(.navalBlockade, from: me.id, to: enemy)
        } else {
            addLog("⚓ \(foe.name) is landlocked: no blockade.", type: .info)
        }
        // Allies: treaty partners are called first (free); then a coalition is asked for if an action is left.
        checkAndInvokeCollectiveDefense(aggressor: enemy, target: me.id)
        if gs.actionsRemaining > 0, let c = requestCoalition(against: enemy) {
            addLog("🤝 Coalition against \(foe.name): \(c.members.compactMap { gs.getCountry(id: $0)?.name }.joined(separator: ", ")).", type: .info)
        }
        logPlayEvent("war_plan", detail: ["enemy": enemy, "game_date": PlayHistory.day(gs.currentDate)])
    }

    /// Commit (or recall, with a negative amount) U.S. troops to a front, on one side.
    @discardableResult
    func commitTroops(frontID: UUID, side: String, thousands: Double) -> Bool {
        guard let gs = gameState, let i = gs.shadow.fronts.firstIndex(where: { $0.id == frontID }),
              gs.shadow.fronts[i].status == .fighting else { return false }
        var f = gs.shadow.fronts[i]
        if f.usSide != nil && f.usSide != side { return false }
        if thousands > 0 && thousands > AttackSizing.freeTroops(gs) { return false }   // 3.9.0: only troops the U.S. has
        f.usSide = side
        f.usTroops = max(0, f.usTroops + thousands)
        if f.usTroops == 0 { f.usSide = nil }
        gs.shadow.fronts[i] = f
        let other = side == f.attacker ? f.defender : f.attacker
        if thousands > 0 {
            modifyDiplomaticRelation(from: other, to: gs.playerCountryID, by: -15)
            modifyDiplomaticRelation(from: side, to: gs.playerCountryID, by: 10)
            gs.shadow.logWar("\(GameCalendar.format(gs.currentDate)): U.S. commits \(Int(thousands))K troops to support \(gs.getCountry(id: side)?.name ?? side).")
            ShadowPack.shared.play("sfx.warroom_enter")
        }
        self.gameState = gs
        return true
    }

    /// Demand the enemy's surrender on a front where the U.S. is fighting. Returns true when they give up.
    func demandSurrender(frontID: UUID) -> Bool {
        guard let gs = gameState, let i = gs.shadow.fronts.firstIndex(where: { $0.id == frontID }) else { return false }
        let f = gs.shadow.fronts[i]
        let usSide = f.usSide ?? (f.attacker == gs.playerCountryID ? f.attacker : (f.defender == gs.playerCountryID ? f.defender : nil))
        guard let side = usSide else { return false }
        let p = CombatModel.surrenderAcceptance(f, demandedBy: side)
        if Double.random(in: 0..<1, using: &gs.rng) < p {
            resolveFront(index: i, verdict: side == f.attacker ? .attackerWon : .defenderWon)
            return true
        }
        gs.shadow.logWar("\(GameCalendar.format(gs.currentDate)): Surrender demand rejected.")
        if side == f.attacker { gs.shadow.fronts[i].defenderWill = min(1, f.defenderWill + 0.05) }
        else { gs.shadow.fronts[i].attackerWill = min(1, f.attackerWill + 0.05) }
        self.gameState = gs
        return false
    }

    // MARK: Economy (budget, growth, aid cycle)

    private func processEconomy(from: Date, to: Date, scale: TurnScale) {
        guard let gs = gameState, let pi = gs.countries.firstIndex(where: { $0.id == gs.playerCountryID }) else { return }
        let atWar = !gs.countries[pi].atWarWith.isEmpty
        let proj = BudgetModel.project(gs.shadow.budget, atWar: atWar)
        gs.countries[pi].gdp *= scale.growthFactor(annual: proj.growth / 100)
        gs.countries[pi].profile.qualityOfLife = min(100, max(0, gs.countries[pi].profile.qualityOfLife + scale.amount(annual: proj.qualityOfLifeChange)))
        gs.countries[pi].militaryStrength = min(100, max(1, gs.countries[pi].militaryStrength + scale.integer(annual: proj.militaryChange, using: &gs.rng)))

        // Other economies grow a little every turn; war, unrest and radiation drag them down.
        for i in gs.countries.indices where i != pi && !gs.countries[i].isDestroyed {
            let c = gs.countries[i]
            var g = 0.025 + Double(c.profile.ethic - 3) * 0.003 - c.profile.outcry / 2000 - Double(c.radiationLevel) / 1000
            if !c.atWarWith.isEmpty { g -= 0.03 }
            gs.countries[i].gdp = max(0.0001, c.gdp * scale.growthFactor(annual: g))
        }

        // Fiscal year turnover on January 1.
        if GameCalendar.window(from: from, to: to, containsMonth: 1, day: 1) {
            gs.shadow.popularity = PopularityModel.clamp(gs.shadow.popularity + proj.popularityChange)
            gs.shadow.aidRemaining = gs.shadow.budget.aidPool(gdpTrillions: gs.countries[pi].gdp)
            gs.shadow.aidSent = [:]
            for i in gs.countries.indices where !gs.countries[i].isDestroyed {
                gs.countries[i].profile.aidNeed = CountryProfile.derived(from: gs.countries[i]).aidNeed
            }
            gs.shadow.lastBudgetYear = gs.currentYear
            gs.shadow.budgetReviewPending = true
            let summary = String(format: "New fiscal year: GDP growth %.1f%%, deficit %.1f%% of GDP. The budget for %d is ready for your review.",
                                 proj.growth + gs.officialGrowthBias, proj.deficit, gs.currentYear)
            gs.shadow.post(summary, date: to, severity: 1)
            addLog("💵 \(summary)", type: .info)
        }
    }

    /// Replace the budget (from the Budget view). Applies immediately; popularity reacts at year end.
    func applyBudget(_ b: FederalBudget) {
        guard let gs = gameState else { return }
        let oldPool = gs.shadow.budget.aidPool(gdpTrillions: gs.getPlayerCountry()?.gdp ?? 1)
        gs.shadow.budget = b
        let newPool = b.aidPool(gdpTrillions: gs.getPlayerCountry()?.gdp ?? 1)
        gs.shadow.aidRemaining = max(0, gs.shadow.aidRemaining + (newPool - oldPool))
        gs.shadow.budgetReviewPending = false
        self.gameState = gs
    }

    /// Send a five-category aid package. Unused money comes back to the pool.
    @discardableResult
    func sendAid(_ package: AidVector, to countryID: String) -> AidOutcome? {
        guard let gs = gameState, let ti = gs.countries.firstIndex(where: { $0.id == countryID }),
              let player = gs.getPlayerCountry() else { return nil }
        gs.flash([player.id, countryID], .friendly, "🎁 \(player.name) sends aid to \(gs.countries[ti].name)")
        guard package.total <= gs.shadow.aidRemaining + 0.0001 else {
            return AidOutcome(reaction: .reject, accepted: AidVector(), returned: package.total, relationChange: 0,
                              message: String(format: "Not enough aid money left this year ($%.1fB).", gs.shadow.aidRemaining))
        }
        let target = gs.countries[ti]
        let outcome = AidModel.evaluate(package: package, need: target.profile.aidNeed,
                                        relation: target.diplomaticRelations[player.id] ?? 0, recipient: target,
                                        donorName: player.name)
        gs.shadow.aidRemaining = max(0, gs.shadow.aidRemaining - outcome.accepted.total)
        var c = gs.countries[ti]
        AidModel.apply(outcome.accepted, to: &c)
        gs.countries[ti] = c
        var sent = gs.shadow.aidSent[countryID] ?? AidVector()
        for k in AidCategory.allCases { sent[k] += outcome.accepted[k] }
        gs.shadow.aidSent[countryID] = sent
        if outcome.relationChange != 0 {
            modifyDiplomaticRelation(from: countryID, to: player.id, by: outcome.relationChange)
            modifyDiplomaticRelation(from: player.id, to: countryID, by: max(0, outcome.relationChange / 2))
        }
        if outcome.accepted.humanitarian > 0 { gs.shadow.popularity = PopularityModel.clamp(gs.shadow.popularity + 0.3) }
        if outcome.accepted.nuclear > 0 { gs.shadow.ruthlessness += 3 }
        gs.shadow.post(outcome.message, date: gs.currentDate, severity: outcome.reaction == .publicRejection ? 2 : 0)
        addLog("💰 AID: \(outcome.message)", type: outcome.reaction == .publicRejection ? .warning : .info)
        ShadowPack.shared.play(outcome.reaction == .thanks || outcome.reaction == .partial ? "sfx.social_reform" : "sfx.condemnation")
        self.gameState = gs
        return outcome
    }

    // MARK: Domestic politics

    private func processDomesticPolitics(from: Date, to: Date, scale: TurnScale) {
        guard let gs = gameState, let pi = gs.countries.firstIndex(where: { $0.id == gs.playerCountryID }) else { return }
        let player = gs.countries[pi]
        let proj = BudgetModel.project(gs.shadow.budget, atWar: !player.atWarWith.isEmpty)
        gs.shadow.ruthlessness *= GameMath.pow(0.7, scale.yearFraction)
        let hits = gs.nuclearStrikes.filter { $0.target == player.id }.count
        let income = ExpansionModel.ledger(gs).reduce(0) { $0 + $1.income }   // 3.7.0: territory wealth is popular at home
        let target = PopularityModel.equilibrium(usQoL: player.profile.qualityOfLife, growth: proj.growth,
                                                 warsInvolvingPlayer: player.atWarWith.count,
                                                 ruthlessness: gs.shadow.ruthlessness, nuclearHitsOnPlayer: hits)
            + ExpansionModel.prosperityBonus(incomePerYear: income)
        let beforeDrift = gs.shadow.popularity
        gs.shadow.popularity = PopularityModel.drift(gs.shadow.popularity, toward: target, scale: scale)
        gs.shadow.noteApproval(gs.shadow.popularity - beforeDrift, because: PopularityModel.driftCause)   // 3.36.0

        // Polls on the first of each month.
        let cal = GameCalendar.calendar
        let newMonth = cal.component(.month, from: from) != cal.component(.month, from: to) || GameCalendar.year(of: from) != GameCalendar.year(of: to)
        if newMonth {
            let last = gs.shadow.polls.last?.popularity ?? gs.shadow.popularity
            // 3.36.0: a move over 10 points names its main cause, in the news and on the poll.
            let move = gs.shadow.popularity - last
            let cause = abs(move) > PopularityModel.explainedPollMove ? gs.shadow.pollCause(change: move) : nil
            gs.shadow.books.approvalCauses = [:]
            gs.shadow.polls.append(PollRecord(date: to, popularity: gs.shadow.popularity, cause: cause))
            if gs.shadow.polls.count > 240 { gs.shadow.polls.removeFirst() }
            let phrase = PopularityModel.pollPhrase(from: last, to: gs.shadow.popularity)
            gs.shadow.post("Press Secretary: \(phrase)\(cause.map { " Main cause: \($0)." } ?? "")", date: to, severity: cause == nil ? 0 : 2)
            if gs.shadow.popularity < last - 5 { ShadowPack.shared.play("sfx.popularity_hit") }

            // Congress watches the polls.
            let stage = PopularityModel.nextImpeachmentStage(current: gs.shadow.impeachmentStage, popularity: gs.shadow.popularity,
                                                             ruthlessness: gs.shadow.ruthlessness, congress: player.congressionalSupport)
            // 3.11.0: other nations' leaders fall their own way (no-confidence, coup, party congress…).
            // 3.37.0: the player's own government decides how (Regime.swift): the Holy See, a reigning monarch…
            let mechanism = gs.shadow.regime?.removal ?? NationModel.removal(player, on: to)
            if stage != gs.shadow.impeachmentStage {
                if stage > 0 && (stage < 4 || mechanism == .impeachment) { gs.shadow.post(mechanism.stageText(stage), date: to, severity: stage >= 3 ? 3 : 2) }
                else { gs.shadow.post(mechanism.dropText, date: to, severity: 1) }
                gs.shadow.impeachmentStage = stage
                if stage >= 4 && mechanism != .impeachment {
                    endPresidency(mechanism.ending)
                } else if stage >= 4 {
                    // 3.8.0: the Senate trial. Two-thirds must vote to convict.
                    let senate = CongressModel.senate(congress: gs.countries[pi].congressionalSupport, popularity: gs.shadow.popularity)
                    if CongressModel.convicts(senateSupport: senate) {
                        endPresidency(.impeached)
                    } else {
                        gs.shadow.impeachmentStage = 0
                        gs.shadow.popularity = PopularityModel.clamp(gs.shadow.popularity + 2)
                        gs.shadow.post("The Senate acquits the President: the votes to convict fall short of two-thirds.", date: to, severity: 3)
                    }
                }
            }
        }

        // State of the Union in early February.
        if GameCalendar.window(from: from, to: to, containsMonth: 2, day: 1) {
            let bump = player.profile.qualityOfLife > 55 ? 2.0 : 0.5
            gs.shadow.popularity = PopularityModel.clamp(gs.shadow.popularity + bump)
            gs.shadow.post("State of the Union: the President addresses a joint session of Congress.", date: to, severity: 1)
        }

        // 3.21.0: the election cycle — decision to run, primaries, conventions, debates, election night, midterms,
        // and the lame-duck end of a presidency on Inauguration Day.
        if gs.shadow.electionsEnabled && gs.shadow.domesticEnding == nil {
            processElectionCycle(from: from, to: to)
        }

        // Assassination.
        let pAssassin = scale.probability(annual: PopularityModel.assassinationAnnualProbability(popularity: gs.shadow.popularity, ruthlessness: gs.shadow.ruthlessness))
        // 3.37.0: the roll is always made (the same draws in every game); a pope's pontificate does not end this way here.
        if gs.shadow.domesticEnding == nil && Double.random(in: 0..<1, using: &gs.rng) < pAssassin && gs.shadow.regime?.kind != .papacy {
            endPresidency(.assassinated)
        }

        // Civil war.
        if gs.shadow.domesticEnding == nil && player.profile.outcry > 90 && player.stability < 15 { endPresidency(.civilWar) }

        // Mirror into the legacy approval numbers that other systems read.
        gs.countries[pi].publicApproval = Int(gs.shadow.popularity.rounded())
        let congressTarget = Int((gs.shadow.popularity * 0.7 + 15).rounded())
        gs.countries[pi].congressionalSupport += (congressTarget - gs.countries[pi].congressionalSupport) / 4
    }

    // holdElection(on:) moved to ElectionCycle.swift in 3.21.0 (Electoral College, lame ducks, contested counts).

    /// End the game for a domestic reason. The normal game-over flow (VictoryChecker.checkDefeat) picks this up.
    func endPresidency(_ ending: DomesticEnding) {
        guard let gs = gameState, gs.shadow.domesticEnding == nil else { return }
        gs.shadow.domesticEnding = ending
        gs.shadow.post(ending.headline, date: gs.currentDate, severity: 3)   // the ticker puts it in the regime's words
        addLog("🏛️ \(ending.headline)", type: .critical)
        switch ending {
        case .impeached, .noConfidence, .coup, .revolution, .partyCongress, .juntaDecision, .royalDismissal, .removedByCouncil, .abdicated:
            ShadowPack.shared.play("sfx.lockdown")
        case .assassinated: ShadowPack.shared.play("sfx.gunshot")
        default: break
        }
        self.gameState = gs
    }

    // MARK: Advisors

    private func processAdvisorFates(scale: TurnScale) {
        guard let gs = gameState else { return }
        let pScandal = scale.probability(annual: 0.03)
        for i in gs.advisors.indices where gs.advisors[i].isActive && !gs.advisors[i].title.contains("President") {
            if Double.random(in: 0..<1, using: &gs.rng) < pScandal {
                let what = AdviceEngine.scandals.randomElement(using: &gs.rng) ?? "was caught in an embarrassing scandal"
                departAdvisor(index: i, status: .scandal, reason: "\(gs.advisors[i].name) \(what) and has resigned.")
            }
        }
        // Keep each advisor's standing advice fresh (situation read + a concrete proposal).
        for i in gs.advisors.indices where gs.advisors[i].isActive {
            AdviceEngine.refreshRecommendation(advisorIndex: i, in: gs)
        }
        self.gameState = gs
    }

    /// Remove an advisor from duty with a fate, and appoint an acting replacement.
    func departAdvisor(index i: Int, status: AdvisorStatus, reason: String) {
        guard let gs = gameState, gs.advisors.indices.contains(i), gs.advisors[i].isActive else { return }
        gs.advisors[i].status = status
        gs.shadow.cabinetFollowsHistory = false   // 3.12.2: the player's own appointment ends history's script
        let acting = AdviceEngine.appointActing(replacing: gs.advisors[i], sequence: gs.advisors.count)
        gs.advisors.append(acting)
        gs.shadow.post(reason, date: gs.currentDate, severity: 2)
        addLog("👔 \(reason)", type: .warning)
        if status == .scandal { gs.shadow.popularity = PopularityModel.clamp(gs.shadow.popularity - 3) }
        self.gameState = gs
    }

    /// Advisors near the impact die when the homeland is struck.
    func homelandStruck() {
        guard let gs = gameState else { return }
        for i in gs.advisors.indices where gs.advisors[i].isActive && !gs.advisors[i].title.contains("President") {
            if Double.random(in: 0..<1, using: &gs.rng) < 0.3 {
                departAdvisor(index: i, status: .killed, reason: "\(gs.advisors[i].name), \(gs.advisors[i].title), was killed in the attack.")
            }
        }
    }

    // MARK: - Player verbs

    /// The advice the responsible cabinet post gives on an action.
    func advice(for action: PresidentialAction, targetID: String) -> ActionAdvice? {
        guard let gs = gameState, let player = gs.getPlayerCountry(), let target = gs.getCountry(id: targetID) else { return nil }
        return AdviceEngine.advise(action: action, player: player, target: target, gameState: gs)
    }

    /// Carry out an action the player confirmed, after hearing the advice. Handles popularity, ruthlessness,
    /// the advisor's reaction to being followed or overruled, and the per-turn action allowance.
    /// `size` (3.4.0) is the offensive's size from the sizing step; nil (or the Standard preset) is the pre-3.4 attack.
    func performAdvisedAction(_ action: PresidentialAction, targetID: String, advice: ActionAdvice?, size: AttackSize? = nil, warhead: WarheadType? = nil) {
        guard let gs = gameState else { return }
        // 3.6.0: nothing the era didn't have (no nukes before Trinity), and chemical / biological only when possible.
        guard action.isAvailable(on: gs.currentDate, in: gs) else {
            addLog("❌ \(action.rawValue) is not available in \(gs.currentYear).", type: .error); return
        }
        if action.wmd != nil, let problem = wmdProblem(action) { addLog("❌ \(action.rawValue): \(problem)", type: .error); return }
        // Snapshot the log so we can show the President exactly what his order produced (3.18.11).
        let logStart = logMessages.count
        // 3.22.0: what the room said before he gave the order, for the play log (the same warnings the sheet showed).
        let popularityBefore = gs.shadow.popularity
        let warnings = MajorAction.isMajor(action) && AdvisorWarnings.enabled()
            ? advisorWarnings(for: .attack(action, target: targetID, size: size)) : []
        let relationBefore = gs.getPlayerCountry()?.diplomaticRelations[targetID] ?? 0   // 3.36.0: the record
        let orderLabel = "\(action.rawValue) → \(gs.getCountry(id: targetID)?.name ?? targetID)"
        gs.flash([gs.playerCountryID, targetID], action.isHostile ? .hostile : .friendly,
                 "\(gs.getPlayerCountry()?.name ?? "You"): \(action.rawValue) → \(gs.getCountry(id: targetID)?.name ?? targetID)")
        executeShadowPresidentAction(action, from: gs.playerCountryID, to: targetID, size: size, warhead: warhead)
        if action == .imposeTariffs || action == .removeTariffs { noteTariffOrder(action, target: targetID) }   // 3.36.0: on the record, in court
        reportActionOutcome(action, targetID: targetID, from: logStart)
        // Nuclear launches record their own fallout in launchNuclearStrike.
        if action.rung != .nuclear { recordPlayerAction(rung: action.rung, hostile: action.isHostile, detected: false) }
        var resignation: String?
        if let a = advice, let id = a.advisorID, let i = gs.advisors.firstIndex(where: { $0.id == id }) {
            if a.stance == .oppose {
                if let msg = AdviceEngine.registerOverrule(advisorIndex: i, in: gs, warning: a.reason, order: orderLabel) {
                    resignation = msg
                    gs.advisors.append(AdviceEngine.appointActing(replacing: gs.advisors[i], sequence: gs.advisors.count))
                    gs.shadow.post(msg, date: gs.currentDate, severity: 2)
                    addLog("👔 \(msg)", type: .warning)
                }
            } else {
                AdviceEngine.registerFollowed(advisorIndex: i, in: gs)
            }
        }
        ToldYouSo.recordDangers(gs, warnings: warnings, order: orderLabel)   // 3.36.0: "I told you so"
        self.gameState = gs
        notePresidentialOrder(action, targetID: targetID, relationBefore: relationBefore)
        if let d = Doctrine.of(action) {   // 3.32.3: what worked becomes what the room recommends
            recordDoctrine(d, actor: gs.playerCountryID, won: actionResult?.success != false,
                           note: "\(action.rawValue.lowercased()) against \(gs.getCountry(id: targetID)?.name ?? targetID)")
        }
        logPresidentialOrder(action, targetID: targetID, advice: advice, warnings: warnings, size: size, warhead: warhead,
                             popularityBefore: popularityBefore, report: actionResult, resignation: resignation)
        // 3.28.2: an order that couldn't be carried out (an ❌ line: no warheads, a landlocked blockade…) costs no action.
        if actionResult?.success != false { completePlayerAction() }
    }

    /// Build the result pop-up from the log lines an action just wrote (3.18.11). The new lines ARE the outcome
    /// ("We welcome this meeting of leaders…", "☢️ … ordered", "❌ no warheads available"); an error line means it
    /// failed. If the order produced no visible line, say so rather than leave the box empty.
    func reportActionOutcome(_ action: PresidentialAction, targetID: String, from logStart: Int) {
        let start = min(logStart, logMessages.count)   // the log self-trims at 200; never read past the end
        let new = logMessages[start...]
        let lines = new.map(\.message).filter { !$0.isEmpty }
        let target = getCountry(targetID)?.name ?? targetID
        let success: Bool? = new.contains { $0.type == .error } ? false : (lines.isEmpty ? nil : true)
        actionResult = ActionReport(title: "\(action.title(in: gameState)) — \(target)",
                                    lines: lines.isEmpty ? ["The order was carried out. No immediate change was reported."] : lines,
                                    success: success)
    }

    /// ACCEPT on an advisor's standing recommendation: carry it out with that advisor's blessing.
    @discardableResult
    func acceptRecommendation(advisorID: String) -> Bool {
        guard let gs = gameState, let i = gs.advisors.firstIndex(where: { $0.id == advisorID }),
              let raw = gs.advisors[i].recommendedAction, let action = PresidentialAction(rawValue: raw),
              let target = gs.advisors[i].recommendedTarget, gs.actionsRemaining > 0 else { return false }
        let adv = gs.advisors[i]
        let advice = ActionAdvice(advisorID: adv.id, advisorName: adv.name, advisorTitle: adv.title, stance: .approve,
                                  reason: adv.currentAdvice ?? "", successEstimate: action.successChance)
        logRecommendation(adv, accepted: true)
        performAdvisedAction(action, targetID: target, advice: advice)
        AdviceEngine.refreshRecommendation(advisorIndex: i, in: gs)
        return true
    }

    /// REJECT: the advisor notes it; repeated rejections wear down loyalty (and can end in resignation).
    func rejectRecommendation(advisorID: String) {
        guard let gs = gameState, let i = gs.advisors.firstIndex(where: { $0.id == advisorID }) else { return }
        let adv = gs.advisors[i]
        let msg = AdviceEngine.registerOverrule(advisorIndex: i, in: gs, warning: adv.currentAdvice,
                                                order: "Rejected: \(adv.recommendedAction ?? "a recommendation")")
        if let msg {
            gs.advisors.append(AdviceEngine.appointActing(replacing: gs.advisors[i], sequence: gs.advisors.count))
            gs.shadow.post(msg, date: gs.currentDate, severity: 2)
            addLog("👔 \(msg)", type: .warning)
        }
        self.gameState = gs
        logRecommendation(adv, accepted: false, resignation: msg)
    }

    /// REQUEST ALTERNATIVE: the advisor proposes something different.
    func alternativeRecommendation(advisorID: String) {
        guard let gs = gameState, let i = gs.advisors.firstIndex(where: { $0.id == advisorID }) else { return }
        var skip: Set<String> = []
        if let a = gs.advisors[i].recommendedAction, let t = gs.advisors[i].recommendedTarget { skip.insert(a + t) }
        AdviceEngine.refreshRecommendation(advisorIndex: i, in: gs, excluding: skip)
        self.gameState = gs
    }

    /// The player listened and backed off.
    func declineAdvisedAction(advice: ActionAdvice?, action: PresidentialAction? = nil, targetID: String? = nil) {
        if let a = advice, a.stance == .oppose { logBackedDown(action, targetID: targetID, advice: a) }
        guard let gs = gameState, let a = advice, a.stance == .oppose, let id = a.advisorID,
              let i = gs.advisors.firstIndex(where: { $0.id == id }) else { return }
        AdviceEngine.registerFollowed(advisorIndex: i, in: gs)
        self.gameState = gs
    }

    /// Domestic fallout of an action.
    func recordPlayerAction(rung: EscalationRung, hostile: Bool, detected: Bool) {
        guard let gs = gameState else { return }
        gs.shadow.moveApproval(PopularityModel.actionEffect(rung: rung, hostile: hostile, detected: detected),
                               because: "your \(rung.title.lowercased()) orders")
        gs.shadow.ruthlessness += PopularityModel.ruthlessnessEffect(rung: rung, hostile: hostile)
        self.gameState = gs
    }

    /// Use up one of this turn's actions; when none are left the turn ends (after a short beat for the UI).
    func completePlayerAction(endTurnDelay: Double = 0.5) {
        guard let gs = gameState else { return }
        gs.actionsUsedThisTurn += 1
        self.gameState = gs
        if gs.actionsUsedThisTurn >= gs.actionsPerTurn {
            GameScheduler.after(endTurnDelay) { [weak self] in self?.endTurn() }
        } else {
            addLog("▶ \(gs.actionsRemaining) action(s) left this \(gs.turnLength.displayName.lowercased()).", type: .info)
        }
    }

    // MARK: - Saves

    func saveGame(slot: Int, manager: SaveManager = SaveManager()) throws {
        guard let gs = gameState else { return }
        try manager.save(gs, slot: slot)
        noteSlotSaved(slot, manager: manager)
        addLog("💾 Game saved to \(slot == 0 ? "autosave" : "slot \(slot)").", type: .info)
    }

    func loadGame(slot: Int, manager: SaveManager = SaveManager()) throws {
        let gs = try manager.load(slot: slot)
        spectating = false
        crisisManager.activeCrisis = nil
        showingGameOver = false
        gameState = gs
        refreshRegime()   // 3.37.0: older saves have none
        if gs.shadow.startSnapshot == nil { setupShadowSystems(electionsEnabled: gs.shadow.electionsEnabled) }
        resetWorldWatch()
        // Continuing a save is a new sitting: a new play session that notes where it picked up.
        beginPlaySession(resumedFromTurn: gs.turn)
        requestWOPRLink()   // the WOPR link: arcade results since the campaign began
        addLog("📂 Loaded \(slot == 0 ? "autosave" : "slot \(slot)") — \(gs.currentDateLabel).", type: .info)
    }
}
