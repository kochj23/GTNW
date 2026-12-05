//
//  WorldWatchTests.swift
//  GTNWTests
//
//  3.20.0: epigraphs (Quotations), world emergencies (EmergencyCatalog), the world watch that turns new wars and
//  changes of power into decisions, and the crisis queue.
//  Created by Jordan Koch.
//

import XCTest
@testable import GTNW

final class QuotationTests: XCTestCase {
    func testEveryShelfIsStockedAndClean() {
        for kind in QuoteKind.allCases {
            XCTAssertGreaterThanOrEqual(Quotations.all.filter { $0.kind == kind }.count, 20, "\(kind) shelf too thin")
        }
        for q in Quotations.all {
            XCTAssertFalse(q.text.isEmpty); XCTAssertFalse(q.source.isEmpty); XCTAssertFalse(q.tags.isEmpty, q.text)
            XCTAssertFalse(q.text.hasPrefix("“"), "quote marks are added by the view: \(q.text)")
        }
        XCTAssertEqual(Set(Quotations.all.map(\.text)).count, Quotations.all.count, "duplicate quote")
    }

    func testPickIsStableAndMatchesTheSubject() {
        let a = Quotations.pick([.disaster, .mercy], seed: "seed-1")
        XCTAssertEqual(a, Quotations.pick([.disaster, .mercy], seed: "seed-1"))
        for kind in QuoteKind.allCases {
            XCTAssertFalse(Quotations.pick([.disaster, .mercy], seed: "x", kind: kind).tags.isDisjoint(with: [.disaster, .mercy]))
        }
        XCTAssertEqual(Set(Quotations.triad([.war], seed: "s").map(\.kind)), Set(QuoteKind.allCases))
        XCTAssertEqual(Quotations.stableHash("abc"), Quotations.stableHash("abc"))
    }

    func testEveryCrisisTypeGetsAnOnTopicQuoteFromEveryShelf() {
        for type in CrisisEventType.allCases {
            for kind in QuoteKind.allCases {
                let q = Quotations.pick(type.quoteTags, seed: type.rawValue, kind: kind)
                XCTAssertFalse(q.tags.isDisjoint(with: type.quoteTags), "\(type) / \(kind) got an off-topic line")
            }
        }
    }

    func testEveryScenarioHasAnEpigraph() {
        for s in ScenarioDefinition.all {
            XCTAssertNotNil(ScenarioDefinition.epigraphTags[s.id], "\(s.id) has no epigraph subject")
            XCTAssertFalse(s.epigraph.text.isEmpty)
        }
    }
}

final class EmergencyCatalogTests: XCTestCase {
    func testCatalogCoversTheWorldsEmergencies() {
        let all = EmergencyCatalog.all
        XCTAssertGreaterThanOrEqual(all.count, 45)
        XCTAssertEqual(Set(all.map(\.kind)).count, all.count, "duplicate emergency kind")
        for e in all {
            XCTAssertFalse(e.responses.isEmpty, e.kind)
            XCTAssertTrue(e.headline.contains("{C}"), e.kind)
            for h in e.hotspots { XCTAssertTrue(h.count == 3 && h == h.uppercased(), "\(e.kind): bad id \(h)") }
        }
        for kind in ["Hurricane", "Earthquake", "Tsunami", "Volcano", "Floods", "Wildfires", "Famine", "Cholera", "Coup", "Cyberattack"] {
            XCTAssertTrue(all.contains { $0.kind == kind }, "missing \(kind)")
        }
    }

    func testHurricanesCanHitCubaWithAnAidDecision() throws {
        let gs = GameState(playerCountryID: "USA")
        let cuba = try XCTUnwrap(gs.getCountry(id: "CUB"))
        let hurricane = try XCTUnwrap(EmergencyCatalog.all.first { $0.kind == "Hurricane" })
        let c = WorldWatch.emergencyCrisis(hurricane, in: cuba, gs: gs)
        XCTAssertEqual(c.type, .worldDisaster)
        XCTAssertTrue(c.title.contains("CUBA"))
        XCTAssertTrue(c.options.contains { $0.title.lowercased().contains("relief") })
        XCTAssertTrue(c.options.count >= 3)
        XCTAssertFalse(c.epigraph.tags.isDisjoint(with: [.disaster, .mercy, .fear]))
    }

    func testDisastersStrikeOtherNationsOfTheEra() {
        let gs = GameState(playerCountryID: "USA")
        for _ in 0..<200 {
            guard let c = WorldWatch.disasterCrisis(gameState: gs) else { return XCTFail("no emergency produced") }
            XCTAssertNotEqual(c.affectedCountries.first, gs.playerCountryID)
            XCTAssertNotNil(gs.liveCountries.first { $0.id == c.affectedCountries.first })
        }
    }

    func testModernEmergenciesWaitForTheirEra() throws {
        let e = GameEngine()
        e.startNewGame(turnLength: .month, year: 1861)
        let gs = try XCTUnwrap(e.gameState)
        for _ in 0..<300 {
            guard let c = WorldWatch.disasterCrisis(gameState: gs) else { continue }
            XCTAssertFalse(c.title.contains("CYBERATTACK") || c.title.contains("IT MELTDOWN") || c.title.contains("NUCLEAR PLANT"), c.title)
        }
    }

    func testAidCostsMoneyAndWinsFriends() throws {
        let gs = GameState(playerCountryID: "USA")
        gs.shadow.aidRemaining = 1_000
        let cuba = try XCTUnwrap(gs.getCountry(id: "CUB"))
        let before = gs.getCountry(id: "CUB")?.diplomaticRelations["USA"] ?? 0
        let hurricane = try XCTUnwrap(EmergencyCatalog.all.first { $0.kind == "Hurricane" })
        let m = CrisisManager()
        m.presentCrisis(WorldWatch.emergencyCrisis(hurricane, in: cuba, gs: gs))
        let relief = try XCTUnwrap(m.activeCrisis?.options.firstIndex { $0.title.lowercased().contains("relief") })
        var state = gs
        m.resolveCrisis(optionIndex: relief, gameState: &state)
        XCTAssertLessThan(gs.shadow.aidRemaining, 1_000)
        XCTAssertGreaterThan(gs.getCountry(id: "CUB")?.diplomaticRelations["USA"] ?? 0, before)
    }
}

final class WorldWatchTests: XCTestCase {
    private func goToWar(_ gs: GameState, _ a: String, _ b: String) {
        if let i = gs.countries.firstIndex(where: { $0.id == a }) { gs.countries[i].atWarWith.insert(b) }
        if let i = gs.countries.firstIndex(where: { $0.id == b }) { gs.countries[i].atWarWith.insert(a) }
        gs.activeWars.append(War(aggressor: a, defender: b, startTurn: gs.turn))
    }

    func testANewWarAbroadBecomesADecision() {
        let gs = GameState(playerCountryID: "USA")
        let base = WorldWatch.snapshot(gs)
        goToWar(gs, "RUS", "EST")
        let found = WorldWatch.changes(from: base, to: gs)
        let c = found.decisions.first { $0.type == .warOutbreak }
        XCTAssertNotNil(c)
        XCTAssertEqual(c?.affectedCountries, ["RUS", "EST"])
        XCTAssertTrue(c?.options.contains { $0.consequences.ceasefireBetween == ["RUS", "EST"] } ?? false)
        XCTAssertTrue(found.headlines.contains { $0.contains("at war") })
    }

    func testBeingAttackedIsADecisionButStartingAWarIsNot() {
        let gs = GameState(playerCountryID: "USA")
        var base = WorldWatch.snapshot(gs)
        goToWar(gs, "CUB", "USA")
        XCTAssertTrue(WorldWatch.changes(from: base, to: gs).decisions.first?.title.contains("ATTACKED US") ?? false)
        base = WorldWatch.snapshot(gs)
        goToWar(gs, "USA", "VEN")
        let found = WorldWatch.changes(from: base, to: gs)
        XCTAssertTrue(found.decisions.isEmpty)
        XCTAssertFalse(found.headlines.isEmpty)
    }

    func testChangesOfPowerBecomeDecisions() throws {
        let gs = GameState(playerCountryID: "USA")
        let base = WorldWatch.snapshot(gs)
        let ukr = try XCTUnwrap(gs.countries.firstIndex { $0.id == "UKR" })
        gs.countries[ukr].territoryOf = "RUS"
        let ven = try XCTUnwrap(gs.countries.firstIndex { $0.id == "VEN" })
        gs.countries[ven].government = gs.countries[ven].government == .military ? .democracy : .military
        let found = WorldWatch.changes(from: base, to: gs)
        XCTAssertTrue(found.decisions.contains { $0.type == .regimeChange && $0.title.contains("UKRAINE") })
        XCTAssertTrue(found.decisions.contains { $0.type == .regimeChange && $0.title.contains("VENEZUELA") })
    }

    func testAPlayerAnnexationIsNotADecision() throws {
        let gs = GameState(playerCountryID: "USA")
        let base = WorldWatch.snapshot(gs)
        let i = try XCTUnwrap(gs.countries.firstIndex { $0.id == "CUB" })
        gs.countries[i].territoryOf = "USA"
        XCTAssertTrue(WorldWatch.changes(from: base, to: gs).decisions.isEmpty)
    }

    func testDecisionsPerTurnAreCapped() {
        let gs = GameState(playerCountryID: "USA")
        let base = WorldWatch.snapshot(gs)
        for (a, b) in [("RUS", "EST"), ("CHN", "TWN"), ("IND", "PAK"), ("IRN", "ISR"), ("PRK", "KOR"), ("ARM", "AZE")] { goToWar(gs, a, b) }
        let found = WorldWatch.changes(from: base, to: gs)
        XCTAssertLessThanOrEqual(found.decisions.count, WorldWatch.maxDecisionsPerTurn)
        XCTAssertLessThanOrEqual(WorldWatch.maxDecisionsPerTurn, 2, "3.21.1: no more than two world-watch cards a turn")
        XCTAssertLessThanOrEqual(WorldWatch.emergenciesPerYear, 4, "3.21.1: a handful of emergencies a year, not several a month")
        XCTAssertEqual(WorldWatch.maxEmergenciesPerTurn, 1)
        XCTAssertGreaterThanOrEqual(found.headlines.count, 6)
    }

    func testQueueAndStaleDecisions() {
        let gs = GameState(playerCountryID: "USA")
        let m = CrisisManager()
        goToWar(gs, "RUS", "EST")
        let est = gs.getCountry(id: "EST")!, rus = gs.getCountry(id: "RUS")!
        let war1 = WorldWatch.warCrisis(aggressor: rus, defender: est, gs: gs)!
        goToWar(gs, "CHN", "TWN")
        let war2 = WorldWatch.warCrisis(aggressor: gs.getCountry(id: "CHN")!, defender: gs.getCountry(id: "TWN")!, gs: gs)!
        m.presentCrisis(war1); m.presentCrisis(war2)
        XCTAssertEqual(m.activeCrisis?.id, war1.id)
        XCTAssertEqual(m.pendingCrises.count, 1)
        // The second war ends before the President gets to it: it is dropped, not shown.
        if let i = gs.countries.firstIndex(where: { $0.id == "CHN" }) { gs.countries[i].atWarWith.remove("TWN") }
        var state = gs
        let stayOut = war1.options.count - 1
        m.resolveCrisis(optionIndex: stayOut, gameState: &state)
        XCTAssertNil(m.activeCrisis)
        XCTAssertTrue(m.pendingCrises.isEmpty)
    }

    func testCeasefireAndJoiningAWar() {
        let gs = GameState(playerCountryID: "USA")
        goToWar(gs, "RUS", "EST")
        let m = CrisisManager()
        let peace = CrisisEvent(type: .warOutbreak, severity: .serious, title: "t", description: "d", affectedCountries: ["RUS", "EST"], turn: 0,
                                options: [CrisisOption(title: "cf", description: "", consequences: CrisisConsequences(message: "m", ceasefireBetween: ["RUS", "EST"])),
                                          CrisisOption(title: "join", description: "", consequences: CrisisConsequences(message: "m", joinWarAgainst: "RUS"))])
        var state = gs
        m.presentCrisis(peace); m.resolveCrisis(optionIndex: 0, gameState: &state)
        XCTAssertFalse(gs.getCountry(id: "RUS")!.atWarWith.contains("EST"))
        m.presentCrisis(peace); m.resolveCrisis(optionIndex: 1, gameState: &state)
        XCTAssertTrue(gs.getCountry(id: "USA")!.atWarWith.contains("RUS"))
        XCTAssertTrue(gs.getCountry(id: "RUS")!.atWarWith.contains("USA"))
    }

    func testMutualRelationsMoveBothWays() {
        let gs = GameState(playerCountryID: "USA")
        let m = CrisisManager()
        let us0 = gs.getCountry(id: "USA")!.diplomaticRelations["MEX"] ?? 0
        let them0 = gs.getCountry(id: "MEX")!.diplomaticRelations["USA"] ?? 0
        let c = CrisisEvent(type: .worldDisaster, severity: .serious, title: "t", description: "d", affectedCountries: ["MEX"], turn: 0,
                            options: [CrisisOption(title: "aid", description: "", consequences: CrisisConsequences(message: "m", mutualRelations: ["MEX": 10]))])
        var state = gs
        m.presentCrisis(c); m.resolveCrisis(optionIndex: 0, gameState: &state)
        XCTAssertEqual(gs.getCountry(id: "USA")!.diplomaticRelations["MEX"], min(100, us0 + 10))
        XCTAssertEqual(gs.getCountry(id: "MEX")!.diplomaticRelations["USA"], min(100, them0 + 10))
    }

    func testTheEngineWatchesTheWorldEachTurn() throws {
        let e = GameEngine()
        e.startNewGame(turnLength: .month)
        let gs = try XCTUnwrap(e.gameState)
        XCTAssertNotNil(e.crisisManager.worldBaseline)
        goToWar(gs, "RUS", "EST")
        e.watchWorld()
        let desk = [e.crisisManager.activeCrisis].compactMap { $0 } + e.crisisManager.pendingCrises
        XCTAssertTrue(desk.contains { $0.type == .warOutbreak })
        XCTAssertTrue(gs.shadow.ticker.contains { $0.text.contains("at war") })
    }
}

// MARK: - 3.40.0: the fallout watch, the after-action report, mediation

@MainActor
final class FalloutWatchTests: XCTestCase {
    /// Put two computer-run nations at war, on good terms with the President.
    private func war(_ e: GameEngine, _ a: String, _ b: String, relations: Int = 100) throws -> GameState {
        let gs = try XCTUnwrap(e.gameState)
        for (x, y) in [(a, b), (b, a)] {
            let i = try XCTUnwrap(gs.countries.firstIndex { $0.id == x })
            gs.countries[i].atWarWith.insert(y)
            gs.countries[i].diplomaticRelations[gs.playerCountryID] = relations
        }
        gs.activeWars.append(War(aggressor: a, defender: b, startTurn: gs.turn))
        return gs
    }

    func testLevels() {
        XCTAssertEqual(FalloutWatch.level(0), .clear)
        XCTAssertEqual(FalloutWatch.level(FalloutWatch.limit / 2), .elevated)
        XCTAssertEqual(FalloutWatch.level(FalloutWatch.limit * 4 / 5), .critical)
        XCTAssertEqual(FalloutWatch.share(FalloutWatch.limit * 3), 1)
    }

    /// The end screen says whose strikes ended the world, and that none were the President's.
    func testAfterActionNamesWhoFired() throws {
        let gs = try XCTUnwrap(CmdFixtures.engine().gameState)
        XCTAssertNil(FalloutWatch.summary(gs), "no strikes, no report")
        gs.nuclearStrikes.append(NuclearStrike(attacker: "RUS", target: "CHN", warheadsUsed: 20, turn: 1, casualties: 1, radiationSpread: 200))
        gs.nuclearStrikes.append(NuclearStrike(attacker: "CHN", target: "RUS", warheadsUsed: 31, turn: 2, casualties: 1, radiationSpread: 310))
        gs.globalRadiation = 511
        let s = try XCTUnwrap(FalloutWatch.summary(gs))
        let rus = try XCTUnwrap(gs.getCountry(id: "RUS")?.name), chn = try XCTUnwrap(gs.getCountry(id: "CHN")?.name)
        XCTAssertTrue(s.contains("\(chn) 310 (1 strike), \(rus) 200 (1 strike)"), s)
        XCTAssertTrue(s.contains("None of them were yours"), s)
        XCTAssertTrue(s.contains("other 1 came from weapons tests"), s)
        XCTAssertEqual(FalloutWatch.timeline(gs).map(\.total), [200, 510])
        gs.nuclearStrikes.append(NuclearStrike(attacker: gs.playerCountryID, target: "CHN", warheadsUsed: 1, turn: 3, casualties: 1, radiationSpread: 10))
        XCTAssertFalse(try XCTUnwrap(FalloutWatch.summary(gs)).contains("None of them were yours"))
    }

    /// Regression: the debrief listed "Antarctica was taken" among the decisions of a President who never claimed it.
    func testDebriefListsOnlyThePresidentsClaims() throws {
        let gs = try XCTUnwrap(CmdFixtures.engine().gameState)
        let italy = try XCTUnwrap(gs.getCountry(id: "ITA"))
        gs.countries.append(CombatModel.claim(try XCTUnwrap(PreStateModel.template(Antarctica.id)), for: italy))
        gs.shadow.claimDates[Antarctica.id] = gs.currentDate
        XCTAssertFalse(Debrief.turningPoints(gs).contains { $0.text.contains("was taken") })
    }

    /// The chief of staff says it once, and again only when it has got worse.
    func testWarningIsSaidOnceUntilItGetsWorse() throws {
        let e = CmdFixtures.engine()
        var seen = FalloutWatch.Seen()
        XCTAssertNil(FalloutWatch.warning(try XCTUnwrap(e.gameState), seen: &seen), "a quiet world needs no warning")
        let gs = try war(e, "RUS", "CHN")
        let first = try XCTUnwrap(FalloutWatch.warning(gs, seen: &seen))
        XCTAssertTrue(first.contains("is at war with") && first.contains("mediate between"), first)
        XCTAssertNil(FalloutWatch.warning(gs, seen: &seen))
        gs.nuclearStrikes.append(NuclearStrike(attacker: "RUS", target: "CHN", warheadsUsed: 26, turn: 1, casualties: 1, radiationSpread: 260))
        gs.globalRadiation = 260
        let second = try XCTUnwrap(FalloutWatch.warning(gs, seen: &seen))
        XCTAssertTrue(second.contains(" struck ") && second.contains("260 of 500") && second.contains("halfway"), second)
        // The order the chief of staff suggests is one the command box takes.
        let hint = try XCTUnwrap(second.components(separatedBy: "\"").dropFirst().first)
        guard case .plan(let plan) = e.planCommand(try XCTUnwrap(CommandParser.parse(hint), hint), source: .chat) else { return XCTFail(hint) }
        XCTAssertEqual(Set([plan.orders.first?.target, plan.orders.first?.detail]), ["RUS", "CHN"])
        gs.globalRadiation = 260 + FalloutWatch.warnStep - 1
        XCTAssertNil(FalloutWatch.warning(gs, seen: &seen))
        gs.globalRadiation = 400
        XCTAssertTrue(try XCTUnwrap(FalloutWatch.warning(gs, seen: &seen)).contains("planet is lost"))
    }

    /// Mediation ends a war between two other nations when both accept, and costs the action either way.
    func testMediationEndsTheWarWhenBothAccept() throws {
        let e = CmdFixtures.engine()
        let gs = try war(e, "IND", "PAK")
        XCTAssertEqual(Mediation.odds(gs, "IND", "PAK"), 0.8 * 0.8, accuracy: 0.001)
        XCTAssertFalse(e.runMediation(Mediation.order("IND", "PAK"), roll: 0.99), "both refuse on a bad roll")
        XCTAssertTrue(gs.getCountry(id: "IND")?.atWarWith.contains("PAK") == true)
        XCTAssertEqual(gs.actionsUsedThisTurn, 1)
        XCTAssertTrue(e.runMediation(Mediation.order("IND", "PAK"), roll: 0))
        XCTAssertFalse(gs.getCountry(id: "IND")?.atWarWith.contains("PAK") == true)
        XCTAssertFalse(gs.getCountry(id: "PAK")?.atWarWith.contains("IND") == true)
        XCTAssertFalse(gs.activeWars.contains { $0.aggressor == "IND" && $0.defender == "PAK" })
        XCTAssertEqual(gs.conflictsMediated, 1)
        XCTAssertNotNil(e.mediationProblem(Mediation.order("IND", "PAK")), "no war left to mediate")
    }

    /// "mediate between India and Pakistan" and "mediate India" both put the order on a card; our own war does not.
    func testMediationFromTheCommandBox() throws {
        let e = CmdFixtures.engine()
        _ = try war(e, "IND", "PAK")
        for targets in [["India", "Pakistan"], ["India"]] {
            let out = ChatTools.run("propose_orders", arguments: ["steps": [["verb": "mediate", "targets": targets]]], engine: e, planID: 1)
            let step = try XCTUnwrap(out.plan?.steps.first, out.text)
            XCTAssertTrue(step.isReady, out.text)
            XCTAssertEqual(step.plan?.orders.first, Mediation.order("IND", "PAK"))
        }
        XCTAssertTrue(ChatTools.run("actions", arguments: ["category": "diplomatic"], engine: e).text.contains("mediate"))
        XCTAssertNotNil(e.mediationProblem(Mediation.order("USA", "PAK")))
        XCTAssertNotNil(e.mediationProblem(Mediation.order("FRA", "DEU")), "not at war")
        let typed = e.planCommand(try XCTUnwrap(CommandParser.parse("mediate between India and Pakistan")), source: .chat)
        guard case .plan = typed else { return XCTFail("\(typed)") }
    }
}
