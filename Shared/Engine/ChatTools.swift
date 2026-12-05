//
//  ChatTools.swift
//  Global Thermal Nuclear War
//
//  3.35.0: the chief of staff's tools. The conversation (Shared/AI/ChatAgent.swift) may only learn about the world and
//  put orders in front of the President through this file. Every tool but one is read-only and answers only what the
//  President could see on screen: the top bar, dossiers (foreign forces as the intelligence estimate, never the true
//  figure), relations, fronts, reach, the budget and the polls, the cabinet's advice, the news wire, the actions on
//  offer with their cost and the odds the Situation Room shows. No tool reads the RNG, a hidden roll or an outcome
//  before it happens, and none writes game state (ChatTests checks a save is byte-identical after every tool).
//
//  `propose_orders` plans orders with the command box's `CommandPlanner` (the same whitelist, warnings and sizing)
//  and returns the cards; nothing runs until the President presses EXECUTE (twice for a nuclear order). Standing
//  orders ("if France mobilizes, move the fleet") are not offered: they would fire without the President's EXECUTE.
//
//  Pure Foundation, so the web core (GTNWCore) compiles it too.
//  Repository: https://github.com/kochj23/GTNW
//

import Foundation

/// One tool the model may call: its name, what it is for, and its JSON-schema parameters.
struct ChatToolSpec: Equatable, Sendable {
    var name: String
    var description: String
    /// JSON Schema (object) as compact JSON text, so the spec stays `Sendable`.
    var parametersJSON: String

    var parameters: [String: Any] {
        (try? JSONSerialization.jsonObject(with: Data(parametersJSON.utf8))) as? [String: Any] ?? [:]
    }
}

/// One step of a proposed plan: what the model asked for and what the planner made of it.
struct ChatPlanStep: Equatable, Identifiable {
    var id: Int
    var intent: CommandIntent
    var outcome: CommandOutcome
    /// Set once the step has been carried out (or tried).
    var execution: GameEngine.CommandExecution?

    var plan: CommandPlan? { if case .plan(let p) = outcome { return p }; return nil }
    var isReady: Bool { plan != nil && execution == nil }
}

/// A numbered plan the President can execute all at once, step by step, or edit.
struct ChatPlan: Equatable, Identifiable {
    var id: Int
    var steps: [ChatPlanStep]
    var nuclear: Bool { steps.contains { $0.isReady && $0.plan?.nuclear == true } }
    var actionsNeeded: Int { steps.filter(\.isReady).compactMap(\.plan).reduce(0) { $0 + $1.actionsNeeded } }
}

/// What a tool call produced: the text the model reads, and a plan when `propose_orders` ran.
struct ChatToolOutput: Equatable {
    var text: String
    var plan: ChatPlan?
    var isError = false
}

enum ChatTools {
    static let maxSteps = 5
    static let maxOutput = 3_500
    static let maxArgString = 60

    // MARK: Specs

    static let specs: [ChatToolSpec] = [
        spec("game_status", "The President's top bar: nation, leader, date, actions left this turn, DEFCON or alert level, popularity, next election, free troops, wars and allies.", [:]),
        spec("country", "Dossier on one nation or land as the President sees it: government, leader, stability, approval, economy, military (foreign forces are intelligence estimates), warheads, relations with you, its wars and allies, and its states and provinces (holder, occupation, unrest). Also colonies, unclaimed land, and one state or province by name (its holder, people, unrest, electoral votes).",
             ["name": str("Nation, land, state or province name, an era name, an ISO code, or 'me'")], required: ["name"]),
        spec("forces", "Military by type. Your own forces exactly (troops free, aircraft, navy, warheads, missiles, bombers, fleets); another nation's only as the intelligence estimate.",
             ["name": str("Nation name; omit for your own forces")]),
        spec("reach", "Who can hit whom: with 'target', whether you can reach that nation and how; without it, which nations can reach you (weapon: any, missiles, bombers or nuclear).",
             ["target": str("Nation you want to reach"), "weapon": ["type": "string", "enum": ReachWeapon.allCases.map(\.rawValue)]]),
        spec("diplomacy", "Relations, alliances and treaties. Without 'name': your best and worst relations, allies, wars, treaties and treaty offers. With 'name': that nation's relation to you, its allies, wars and treaties with you.",
             ["name": str("Nation name (optional)")]),
        spec("wars", "Every front you fight or back, and the biggest other wars: who is advancing, troops in theater, will to fight, and the recent war log.", [:]),
        spec("economy", "Your economy and budget: output, economic strength, the budget projection (revenue, spending, deficit, growth), the foreign-aid pool.", [:]),
        spec("politics", "Your popularity and the recent polls, the next election, impeachment, unrest, and the recent notable news that moved opinion.", [:]),
        spec("advisors", "The cabinet: each post, who holds it and their current advice. With action and target: that adviser's stance, reason and the odds the Situation Room shows for it, plus the cabinet's warnings.",
             ["action": str("An order verb from the actions tool (optional)"), "target": str("Nation name (with action)")]),
        spec("news", "The news wire, the latest game log lines, and the orders you carried out recently.",
             ["count": ["type": "integer", "minimum": 1, "maximum": 20]]),
        spec("actions", "Orders available this year with their verb, cost and risk (and a description, by category); with a target, also the odds shown for each against it. 'at_home' lists the power plays at home (troops in your states, the statistics office, the central bank, equity stakes, term limits, the missile shield, nuclear tests).",
             ["target": str("Nation name (optional)"), "category": ["type": "string", "enum": ["military", "diplomatic", "economic", "covert", "treaty", "domestic", "all"]]]),
        spec("power_plays", "The President's power plays under way: the national emergency, emergency orders with their legal authority and court status, acquisition campaigns with leverage and resistance, limited strikes, capture raids and Congress's votes on them.", [:]),
        // 3.39.0
        spec("region", "Who is in a region or group this year, strongest first: each nation with its relations to you, ally or at war; for a region also its colonies by owner and the free land. Use it before an order aimed at a region. Names: a region (South America, Europe, …), Scandinavia, the Balkans, Latin America, my allies, my enemies, the nuclear powers, the great powers, the world.",
             ["name": str("Region or group name")], required: ["name"]),
        spec("rankings", "The nations in order, strongest first, with where you stand: by power (default), military, economy, warheads, stability, or relations with you.",
             ["by": ["type": "string", "enum": rankingFields], "count": ["type": "integer", "minimum": 3, "maximum": 20]]),
        spec("briefing", "The morning brief in one call: date, actions left, alert level, popularity, wars, allies, coldest and warmest relations, the next election, and the latest news.", [:]),
        spec("propose_orders", "Put orders in front of the President for confirmation. Nothing runs until the President presses EXECUTE. One step per order, in order, at most 5 steps. Use the verbs from the actions tool. Verb rename (no action spent) renames the President's own country, lands he holds, seas, straits, mountains or departments; several renames go in one step's renames list.",
             ["steps": ["type": "array", "maxItems": maxSteps, "items": [
                "type": "object",
                "properties": [
                    "verb": ["type": "string", "enum": CommandVerb.allCases.map(\.rawValue)],
                    "targets": ["type": "array", "items": ["type": "string", "maxLength": maxArgString], "maxItems": CommandParser.maxTargets,
                                "description": "Nation or land names, up to \(CommandParser.maxTargets). A region name (\(WorldRegion.allCases.map(\.rawValue).joined(separator: ", "))) means every independent nation in it, strongest first; with claim, buy, liberate or develop, every land in it that can take the order. A group name works the same way: my allies, my enemies, the nuclear powers, the great powers, the hostile powers, Latin America, the Americas, Scandinavia, the Balkans, the world. Pass the region or group name itself; never list its nations yourself."] as [String: Any],
                    "ground": ["type": "boolean"], "air": ["type": "boolean"], "naval": ["type": "boolean"],
                    "nuclear": ["type": "string", "enum": ["yes", "no", "unspecified"]],
                    "all": ["type": "boolean"], "light": ["type": "boolean"],
                    "troops": ["type": "number", "minimum": 0, "description": "in thousands: 50 means 50,000 troops"],
                    "aircraft": ["type": "integer", "minimum": 0], "warheads": ["type": "integer", "minimum": 0],
                    "fleet": ["type": "string", "maxLength": maxArgString],
                    "detail": ["type": "string", "maxLength": maxArgString,
                               "description": "power plays only: limitedStrike kind (precision, boats, facility, nuclearFacility); emergencyTariffs/reissue legal authority (e.g. nationalSecurity232, emergencyEconomic); emergency reason (trade, security, border, publicOrder, energy)"],
                    // 3.36.0: verb "rename": the President's country ("me") or lands he holds, each with its new name.
                    "name": ["type": "string", "maxLength": NameScreen.maxLength, "description": "verb rename: the new name. With several targets, or a target like 'all my states', 'all my territories' or 'all of Africa', the places are numbered: the name, then the name 2, 3…"],
                    "renames": ["type": "array", "maxItems": CommandParser.maxRenames,
                                "description": "verb rename, several at once: [{target, name}]; target 'me' is the President's own country; a target may also be 'all my states', 'all my territories', 'all of <region>' or 'A, B and C'. Only his country and lands he holds (game_status held_lands).",
                                "items": ["type": "object", "properties": ["target": str("Land or 'me'"), "name": ["type": "string", "maxLength": NameScreen.maxLength]],
                                          "required": ["target", "name"]] as [String: Any]] as [String: Any],
                ] as [String: Any],
                "required": ["verb", "targets"],
             ] as [String: Any]] as [String: Any]], required: ["steps"]),
    ]

    static let names: Set<String> = Set(specs.map(\.name))

    private static func str(_ d: String) -> [String: Any] { ["type": "string", "maxLength": maxArgString, "description": d] }

    private static func spec(_ name: String, _ description: String, _ props: [String: Any], required: [String] = []) -> ChatToolSpec {
        var schema: [String: Any] = ["type": "object", "properties": props]
        if !required.isEmpty { schema["required"] = required }
        let data = (try? JSONSerialization.data(withJSONObject: schema, options: [.sortedKeys])) ?? Data("{}".utf8)
        return ChatToolSpec(name: name, description: description, parametersJSON: String(decoding: data, as: UTF8.self))
    }

    // MARK: Dispatch

    /// Run one tool. Unknown tools and bad arguments come back as an error the model can read and correct.
    static func run(_ name: String, arguments: [String: Any], engine: GameEngine, planID: Int = 0) -> ChatToolOutput {
        guard names.contains(name) else { return error("No tool named \(String(name.prefix(40))). Use only the listed tools.") }
        guard let gs = engine.gameState, let me = gs.getPlayerCountry() else { return error("No game in progress.") }
        let args = Args(arguments)
        switch name {
        case "game_status": return ok(status(engine, gs, me))
        case "country":
            guard let n = args.string("name") else { return error("country needs a name.") }
            return country(n, engine, gs, me)
        case "forces": return forces(args.string("name"), gs, me)
        case "reach":
            // A model asking "who can reach us" often names us as the target: that is the other question.
            if let t = args.string("target"), !Self.isMe(t, gs, me) {
                return ok(["answer": engine.answer(CommandQuestion(topic: .canReach, country: t), in: gs)])
            }
            let w = args.string("weapon").flatMap(ReachWeapon.init(rawValue:)) ?? .any
            return ok(["answer": engine.answer(CommandQuestion(topic: .reachMe, weapon: w), in: gs)])
        case "diplomacy": return diplomacy(args.string("name"), gs, me)
        case "wars": return ok(wars(gs, me))
        case "economy": return ok(economy(gs, me))
        case "politics": return ok(politics(gs, me))
        case "advisors": return advisors(args.string("action"), args.string("target"), engine, gs, me)
        case "news": return ok(news(min(20, max(1, args.int("count") ?? 10)), engine, gs))
        case "actions": return actions(args.string("target"), args.string("category"), gs, me)
        case "power_plays": return ok(powerPlays(engine, gs))   // 3.36.0
        case "region":
            guard let n = args.string("name") else { return error("region needs a name, for example \"South America\" or \"my allies\".") }
            return regionReport(n, engine, gs, me)
        case "rankings": return rankings(args.string("by"), min(20, max(3, args.int("count") ?? 10)), gs, me)
        case "briefing": return ok(["briefing": briefing(engine, gs, me)])
        case "propose_orders": return propose(arguments, engine: engine, planID: planID)
        default: return error("No tool named \(name).")
        }
    }

    // MARK: 3.39.0: regions, rankings, the brief

    /// What the chief of staff is doing while a tool runs, for the panel.
    static func activity(_ tool: String) -> String {
        switch tool {
        case "game_status", "briefing": return "Reading the situation board…"
        case "country": return "Pulling the dossier…"
        case "forces": return "Counting the forces…"
        case "reach": return "Checking who can reach whom…"
        case "diplomacy": return "Checking relations and treaties…"
        case "wars": return "Reading the war reports…"
        case "economy": return "Going over the budget…"
        case "politics": return "Reading the polls…"
        case "advisors": return "Asking the cabinet…"
        case "news": return "Reading the wire…"
        case "actions": return "Checking what can be ordered…"
        case "power_plays": return "Checking the power plays under way…"
        case "region": return "Looking over the map…"
        case "rankings": return "Ranking the powers…"
        case "propose_orders": return "Drawing up the order…"
        default: return "Checking the reports…"
        }
    }

    static func relationLine(_ c: Country, _ me: Country, _ gs: GameState) -> String {
        let rel = me.diplomaticRelations[c.id] ?? 0
        var s = "\(c.name): relations \(rel) (\(A11y.relationWord(rel)))"
        if me.atWarWith.contains(c.id) { s += ", AT WAR with you" }
        else if me.alliances.contains(c.id) || MilitaryAllianceSystem.areAllied(country1: me.id, country2: c.id, year: gs.currentYear) { s += ", your ally" }
        if c.nuclearWarheads > 0 { s += ", nuclear power" }
        return s
    }

    static func regionReport(_ raw: String, _ e: GameEngine, _ gs: GameState, _ me: Country) -> ChatToolOutput {
        guard let g = CommandTargets.collectiveMembers(raw, in: gs) else {
            return error("\"\(String(raw.prefix(40)))\" is not a region or group. Regions: \(WorldRegion.allCases.map(\.rawValue).joined(separator: ", ")). "
                         + "Groups: my allies, my enemies, the nuclear powers, the great powers, Latin America, Scandinavia, the Balkans, the world.")
        }
        let nations = g.members.compactMap { gs.getCountry(id: $0.id) }
        var d: [String: Any] = ["name": g.label, "year": gs.currentYear, "independent_nations_count": nations.count,
                                "independent_nations_strongest_first": nations.prefix(30).map { relationLine($0, me, gs) }]
        if nations.count > 30 { d["and_more"] = nations.count - 30 }
        if let r = g.region {
            var byOwner: [String: [String]] = [:]
            for case .colony(let id) in CommandTargets.regionLands(r, verb: .liberate, in: gs, engine: e) {
                if let c = e.colonyTarget(id) { byOwner[c.owner.name, default: []].append(c.label) }
            }
            if !byOwner.isEmpty { d["colonies_by_owner"] = byOwner.mapValues { Array($0.prefix(8)) } }
            let free = CommandTargets.regionLands(r, verb: .claim, in: gs, engine: e).count
            if free > 0 { d["free_lands_to_claim"] = free }
            let mine = gs.countries.filter { $0.territoryOf == me.id && !$0.isDestroyed && $0.region == r }.map(\.name).sorted()
            if !mine.isEmpty { d["your_territories"] = Array(mine.prefix(12)) }
            if me.region == r { d["note"] = "This is your own region." }
            if nations.isEmpty { d["no_nations"] = CommandTargets.emptyRegionReason(r, in: gs, engine: e) }
        }
        d["how_to_order"] = "Pass \"\(g.label)\" as the target in propose_orders; each nation costs one action, strongest first."
        return ok(d)
    }

    static let rankingFields = ["power", "military", "economy", "warheads", "stability", "relations"]

    /// The order only (no foreign figures: those stay intelligence estimates in the dossiers), and the President's place.
    static func rankings(_ by: String?, _ count: Int, _ gs: GameState, _ me: Country) -> ChatToolOutput {
        let field = by.map { $0.lowercased() }.flatMap { rankingFields.contains($0) ? $0 : nil } ?? "power"
        let all = gs.countries.filter { !$0.isDestroyed && $0.territoryOf == nil }
        func key(_ c: Country) -> Double {
            switch field {
            case "military": return Double(c.militaryStrength)
            case "economy": return c.gdp
            case "warheads": return Double(c.nuclearWarheads)
            case "stability": return Double(c.stability)
            case "relations": return Double(me.diplomaticRelations[c.id] ?? 0)
            default: return Double(c.militaryStrength + c.economicStrength)
            }
        }
        let pool = field == "relations" ? all.filter { $0.id != me.id } : (field == "warheads" ? all.filter { $0.nuclearWarheads > 0 } : all)
        let ranked = pool.sorted { (key($0), $1.name) > (key($1), $0.name) }
        var d: [String: Any] = ["by": field, "year": gs.currentYear, "of": ranked.count,
                                "top": ranked.prefix(count).enumerated().map { i, c in
                                    "\(i + 1). \(c.id == me.id ? "\(c.name) (you)" : c.name)" + (field == "relations" ? " \(Int(key(c)))" : "")
                                }]
        if field == "relations" {
            d["bottom"] = ranked.suffix(min(count, 6)).reversed().map { "\($0.name) \(Int(key($0)))" }
        } else if let i = ranked.firstIndex(where: { $0.id == me.id }) {
            d["your_rank"] = i + 1
        } else if field == "warheads" {
            d["your_rank"] = "none: you hold no warheads"
        }
        return ok(d)
    }

    /// The morning brief: plain lines from the board, no model.
    static func briefing(_ e: GameEngine, _ gs: GameState, _ me: Country) -> [String] {
        var out = ["\(gs.currentDateLabel). \(gs.actionsRemaining) of \(gs.actionsPerTurn) actions left this \(gs.turnLength.displayName.lowercased()). "
                   + "\(gs.defconName): \(gs.defconLabel). Popularity \(Int(gs.shadow.popularity.rounded()))%."]
        let wars = names(me.atWarWith, gs)
        out.append(wars.isEmpty ? "You are at war with no one." : "At war with: \(wars.joined(separator: ", ")).")
        let allies = names(me.alliances, gs)
        out.append(allies.isEmpty ? "You have no allies." : "Allies (\(allies.count)): \(allies.prefix(12).joined(separator: ", "))\(allies.count > 12 ? " and \(allies.count - 12) more" : "").")
        let rels = gs.countries.filter { !$0.isDestroyed && $0.id != me.id && $0.territoryOf == nil }.map { ($0.name, me.diplomaticRelations[$0.id] ?? 0) }
        let cold = rels.sorted { ($0.1, $0.0) < ($1.1, $1.0) }.prefix(4).filter { $0.1 < 0 }.map { "\($0.0) \($0.1)" }
        let warm = rels.sorted { ($0.1, $1.0) > ($1.1, $0.0) }.prefix(4).filter { $0.1 > 0 }.map { "\($0.0) +\($0.1)" }
        if !cold.isEmpty { out.append("Coldest relations: \(cold.joined(separator: ", ")).") }
        if !warm.isEmpty { out.append("Warmest relations: \(warm.joined(separator: ", ")).") }
        out.append("Free troops: \(Int(AttackSizing.freeTroops(gs)))K." + (me.nuclearWarheads > 0 ? " Warheads: \(me.nuclearWarheads)." : ""))
        if gs.shadow.electionsEnabled, let next = ElectionCycle.next(after: gs.currentDate) {
            out.append("Next: \(next.stage.label(year: next.year)) in \(GameCalendar.days(from: gs.currentDate, to: next.date)) days.")
        }
        let offers = gs.shadow.treatyOffers.map { "\($0.type.rawValue) from \(gs.getCountry(id: $0.from)?.name ?? $0.from)" }
        if !offers.isEmpty { out.append("On your desk: \(offers.prefix(4).joined(separator: "; ")).") }
        let wire = gs.shadow.ticker.suffix(3).map(\.text)
        if !wire.isEmpty { out.append("Latest: " + wire.joined(separator: " · ")) }
        return out
    }

    // MARK: Tools

    private static func status(_ e: GameEngine, _ gs: GameState, _ me: Country) -> [String: Any] {
        var d: [String: Any] = [
            "nation": me.name, "leader": leaderName(gs, me), "date": gs.currentDateLabel, "year": gs.currentYear,
            "turn": "\(gs.turnLength.displayName) \(gs.turn + 1)",
            "actions_left": gs.actionsRemaining, "actions_per_turn": gs.actionsPerTurn,
            gs.defconName.lowercased(): gs.defconLabel, "popularity_percent": Int(gs.shadow.popularity.rounded()),
            "free_troops_thousands": Int(AttackSizing.freeTroops(gs)),
            "at_war_with": names(me.atWarWith, gs), "allies": names(me.alliances, gs),
        ]
        if gs.shadow.electionsEnabled, let next = ElectionCycle.next(after: gs.currentDate) {
            d["next_election_step"] = "\(next.stage.label(year: next.year)) in \(GameCalendar.days(from: gs.currentDate, to: next.date)) days"
        }
        if gs.gameOver { d["game_over"] = gs.gameOverReason }
        if e.isProcessingAITurn { d["note"] = "The world is moving; orders wait for your turn." }
        d["held_lands"] = gs.renamableTargets.dropFirst().prefix(40).compactMap { $0.currentName(in: gs) }   // 3.36.0: what he may rename
        return d
    }

    static func isMe(_ name: String, _ gs: GameState, _ me: Country?) -> Bool {
        if case .one(.nation(let id), _) = CommandTargets.resolve(name, in: gs) { return id == me?.id }
        return false
    }

    static func leaderName(_ gs: GameState, _ me: Country) -> String {
        let president = Advisor.allAdministrations().last { $0.startYear <= gs.currentYear }?.president
        return gs.shadow.playerLeader ?? (gs.playerCountryID == "USA" ? president.map { "President \($0)" } : nil) ?? "the head of government of \(me.name)"
    }

    private static func country(_ raw: String, _ e: GameEngine, _ gs: GameState, _ me: Country) -> ChatToolOutput {
        let key = CommandParser.normalize(raw)
        let target: ResolvedTarget
        if ["me", "us", "my country", "my nation", "our country", "myself", "you"].contains(key) {
            target = .nation(me.id)
        } else if let p = CommandTargets.state(raw, in: gs) {
            return ok(stateDossier(p, gs))   // 3.36.0
        } else if let part = CommandTargets.partOf(raw, in: gs), let owner = gs.getCountry(id: part.owner) {
            // 3.36.0: a land drawn as part of a nation ("Greenland" in 2025): say whose it is, in one plain line.
            let whose = owner.id == me.id ? "your own nation" : owner.name
            return ok(["name": part.name, "status": "\(part.name): part of \(whose) in \(gs.currentYear), not a separate land or territory in the game.",
                       "part_of": owner.name])
        } else {
            switch CommandTargets.resolve(raw, in: gs) {
            case .none: return error("No nation or land called \"\(String(raw.prefix(40)))\" in \(gs.currentYear).")
            case .many(let opts): return ok(["ambiguous": true, "candidates": opts.map { CommandTargets.label($0, in: gs) }])
            case .one(let t, let note):
                if let note { return withNote(antarctic(dossier(t, e, gs, me), t, e), note) }
                target = t
            }
        }
        return ok(antarctic(dossier(target, e, gs, me), target, e))
    }

    /// 3.36.0: Antarctica's dossier adds the programme: stations, treaty standing, the orders on offer.
    private static func antarctic(_ d: [String: Any], _ t: ResolvedTarget, _ e: GameEngine) -> [String: Any] {
        guard t.id == Antarctica.id else { return d }
        var d = d
        d["antarctica"] = e.antarcticReport()
        return d
    }

    private static func withNote(_ d: [String: Any], _ note: String) -> ChatToolOutput {
        var d = d
        d["note"] = note
        return ok(d)
    }

    private static func dossier(_ t: ResolvedTarget, _ e: GameEngine, _ gs: GameState, _ me: Country) -> [String: Any] {
        guard case .nation(let id) = t, let c = gs.getCountry(id: id) else {
            var d: [String: Any] = ["name": CommandTargets.label(t, in: gs)]
            switch t {
            case .colony(let land):
                d["kind"] = "colony"
                if let col = e.colonyTarget(land) { d["owner"] = col.owner.name }
            case .indigenous: d["kind"] = "land held by its own people, not a state in the game"
            case .unclaimed: d["kind"] = "unclaimed land"
            case .nation: break
            }
            d["status"] = CommandTargets.ownershipLine(t, in: gs, engine: e)   // 3.36.0: who holds it, plainly
            return d
        }
        let mine = c.id == me.id
        let leader = NationModel.leader(for: c, on: gs.currentDate)
        var d: [String: Any] = [
            "name": c.name, "capital": c.capital, "government": c.governmentLine,
            "stability": c.stability, "public_approval_percent": c.publicApproval,
            "economic_strength": c.economicStrength, "output_trillions": round2(c.gdp), "population_millions": c.population,
            "military_strength": estimate(c.militaryStrength, mine: mine, gs),
            "at_war_with": names(c.atWarWith, gs), "allies": names(c.alliances, gs),
            "landlocked": NavalModel.isLandlocked(c.id),
        ]
        if !leader.generic { d["leader"] = "\(leader.title) \(leader.name)" }
        if mine { d["is_you"] = true } else {
            let rel = me.diplomaticRelations[c.id] ?? 0
            d["relations_with_you"] = "\(rel) (\(A11y.relationWord(rel)))"
        }
        if gs.currentYear >= 1945, c.nuclearWarheads > 0 { d["nuclear_warheads"] = estimate(c.nuclearWarheads, mine: mine, gs) }
        if let bloc = MilitaryAllianceSystem.allianceName(year: gs.currentYear, forCountryID: c.id) { d["alliance_bloc"] = bloc }
        if let owner = c.territoryOf { d["territory_of"] = gs.getCountry(id: owner)?.name ?? owner }
        d["status"] = CommandTargets.ownershipLine(t, in: gs, engine: e)   // 3.36.0: who holds it, plainly
        if c.territoryOf == me.id, let note = LandDevelopment.note(c, in: gs) { d["development"] = note }
        if !mine, let line = e.intelLine(about: c.id) { d["intelligence"] = line }
        // 3.36.0: its states and provinces, most populous first (owner when not its own, occupation, unrest).
        let holders = gs.provinceHolders()
        let subs = Subdivisions.all.filter { holders.home[$0.id] == c.id || holders.owner[$0.id] == c.id }
        if !subs.isEmpty {
            let shares = Dictionary(uniqueKeysWithValues: subs.map { ($0.id, gs.populationShare($0.id)) })
            let sorted = subs.sorted { (shares[$0.id] ?? 0, $1.id) > (shares[$1.id] ?? 0, $0.id) }
            d["states_and_provinces"] = sorted.prefix(60).map { gs.provinceLine($0) }
            if subs.count > 60 { d["states_and_provinces_more"] = subs.count - 60 }
        }
        return d
    }

    /// 3.36.0: one state or province.
    static func stateDossier(_ p: Subdivision, _ gs: GameState) -> [String: Any] {
        let h = Subdivisions.historical(p, on: gs.currentDate)
        var d: [String: Any] = ["name": gs.provinceName(p.id), "kind": h.kind.lowercased(),
                                "population_share_percent": round1(gs.populationShare(p.id) * 100),
                                "unrest": Int((gs.shadow.provinces.unrest[p.id] ?? 0).rounded())]
        if gs.shadow.provinces.names[p.id] != nil { d["real_name"] = h.name }
        if let home = gs.provinceHomeNation(p.id) { d["nation"] = gs.getCountry(id: home)?.name ?? home }
        if let o = gs.provinceOwner(p.id) { d["held_by"] = gs.getCountry(id: o)?.name ?? o }
        if let o = gs.shadow.provinces.occupied[p.id] { d["occupied_by"] = gs.getCountry(id: o)?.name ?? o }
        if p.nation == "USA", Subdivisions.isUSState(p.id, on: gs.currentDate) || p.id == "US-DC",
           let e = USStatesHistory.electors(p.id, year: GameCalendar.year(of: GameCalendar.nextElection(after: gs.currentDate))), e > 0 {
            d["electoral_votes"] = e
        }
        if let v = gs.shadow.provinces.lastElection[p.id] { d["your_ticket_last_election_percent"] = round1(v) }
        return d
    }

    /// The player's own figures are exact; another nation's come as the President's intelligence estimate.
    private static func estimate(_ v: Int, mine: Bool, _ gs: GameState) -> String {
        if mine { return "\(v)" }
        let l = IntelligenceModel.label(trueValue: v, year: gs.currentYear, recon: (gs.shadow.satellites["recon"] ?? 0) > 0)
        return "\(l.text) (\(l.tag.lowercased()))"
    }

    private static func forces(_ name: String?, _ gs: GameState, _ me: Country) -> ChatToolOutput {
        var c = me
        if let name, !["me", "us", "my", "mine", "our", "my forces", "our forces"].contains(CommandParser.normalize(name)) {
            guard case .one(.nation(let id), _) = CommandTargets.resolve(name, in: gs), let other = gs.getCountry(id: id) else {
                return error("No nation called \"\(String(name.prefix(40)))\" in \(gs.currentYear).")
            }
            c = other
        }
        let mine = c.id == me.id
        let year = gs.currentYear
        var d: [String: Any] = [
            "nation": c.name,
            "military_strength": estimate(c.militaryStrength, mine: mine, gs),
            "army": estimate(min(100, c.groundForces), mine: mine, gs),
            "navy": estimate(min(100, c.navalForces), mine: mine, gs),
            "air_force": estimate(min(100, c.airForces), mine: mine, gs),
        ]
        if year >= 1945, c.nuclearWarheads > 0 || mine {
            d["nuclear_warheads"] = estimate(c.nuclearWarheads, mine: mine, gs)
            if mine {
                d["icbms"] = c.icbmCount; d["submarine_missiles"] = c.submarineLaunchedMissiles; d["bombers"] = c.bombers
            }
        }
        if mine {
            d["free_troops_thousands"] = Int(AttackSizing.freeTroops(gs))
            d["aircraft_available"] = Int(AttackSizing.available(.aircraft, in: gs))
            if c.id == "USA" {
                let deployed = Set(gs.shadow.fleetDeployments.map(\.fleetID))
                d["fleets_in_port"] = NavalModel.fleets(in: year).filter { !deployed.contains($0.id) }.map(\.name)
                d["fleets_at_sea"] = gs.shadow.fleetDeployments.map { f in
                    "\(NavalModel.fleet(id: f.fleetID)?.name ?? f.fleetID): \(f.mission.title.lowercased()), \(gs.getCountry(id: f.target)?.name ?? f.target)"
                }
            }
        } else {
            d["note"] = "Intelligence estimates, not confirmed figures."
        }
        return ok(d)
    }

    private static func diplomacy(_ name: String?, _ gs: GameState, _ me: Country) -> ChatToolOutput {
        if let name, !name.isEmpty {
            guard case .one(.nation(let id), _) = CommandTargets.resolve(name, in: gs), let c = gs.getCountry(id: id) else {
                return error("No nation called \"\(String(name.prefix(40)))\" in \(gs.currentYear).")
            }
            let rel = me.diplomaticRelations[c.id] ?? 0
            var d: [String: Any] = [
                "nation": c.name, "relations_with_you": "\(rel) (\(A11y.relationWord(rel)))",
                "its_allies": names(c.alliances, gs), "its_wars": names(c.atWarWith, gs),
                "treaties_with_you": gs.treaties.filter { Set($0.signatories).isSuperset(of: [me.id, c.id]) }.map(\.type.rawValue),
            ]
            if let bloc = MilitaryAllianceSystem.allianceName(year: gs.currentYear, forCountryID: c.id) { d["alliance_bloc"] = bloc }
            d["allied_with_you"] = me.alliances.contains(c.id) || MilitaryAllianceSystem.areAllied(country1: me.id, country2: c.id, year: gs.currentYear)
            return ok(d)
        }
        let rels = gs.countries.filter { !$0.isDestroyed && $0.id != me.id && $0.territoryOf == nil }
            .map { ($0.name, me.diplomaticRelations[$0.id] ?? 0) }
        let best = rels.sorted { ($0.1, $1.0) > ($1.1, $0.0) }.prefix(6).map { "\($0.0) \($0.1)" }
        let worst = rels.sorted { ($0.1, $0.0) < ($1.1, $1.0) }.prefix(6).map { "\($0.0) \($0.1)" }
        var d: [String: Any] = [
            "best_relations": Array(best), "worst_relations": Array(worst),
            "allies": names(me.alliances, gs), "at_war_with": names(me.atWarWith, gs),
            "treaties": gs.treaties.filter { $0.signatories.contains(me.id) }.suffix(12).map { t in
                "\(t.type.rawValue): " + t.signatories.filter { $0 != me.id }.map { gs.getCountry(id: $0)?.name ?? $0 }.joined(separator: ", ")
            },
            "treaty_offers": gs.shadow.treatyOffers.map { "\($0.type.rawValue) from \(gs.getCountry(id: $0.from)?.name ?? $0.from)" },
        ]
        if let bloc = MilitaryAllianceSystem.allianceName(year: gs.currentYear, forCountryID: me.id) { d["your_alliance_bloc"] = bloc }
        return ok(d)
    }

    private static func wars(_ gs: GameState, _ me: Country) -> [String: Any] {
        func n(_ id: String) -> String { gs.getCountry(id: id)?.name ?? id }
        let fighting = gs.shadow.fronts.filter { $0.status == .fighting }
        let ours = fighting.filter { $0.attacker == me.id || $0.defender == me.id || $0.usSide != nil }
        let others = fighting.filter { f in !ours.contains { $0.id == f.id } }
            .sorted { ($0.attackerTroops + $0.defenderTroops) > ($1.attackerTroops + $1.defenderTroops) }.prefix(5)
        func line(_ f: WarFront) -> String {
            let momentum = f.attackerMomentum > 0.05 ? "\(n(f.attacker)) advancing"
                : (f.attackerMomentum < -0.05 ? "\(n(f.defender)) pushing back" : "front static")
            return "\(n(f.attacker)) vs \(n(f.defender)) since \(GameCalendar.format(f.startDate)): \(momentum); troops \(Int(f.attackerTroops))K vs \(Int(f.defenderTroops))K; will to fight \(Int(f.attackerWill * 100))% vs \(Int(f.defenderWill * 100))%"
        }
        return [
            "your_wars": names(me.atWarWith, gs),
            "your_fronts": ours.map(line),
            "other_wars": others.map(line),
            "war_log": Array(gs.shadow.warLog.suffix(8)),
        ]
    }

    private static func economy(_ gs: GameState, _ me: Country) -> [String: Any] {
        let p = BudgetModel.project(gs.shadow.budget, atWar: !me.atWarWith.isEmpty)
        var d: [String: Any] = [
            "nation": me.name, "output_trillions": round2(me.gdp), "economic_strength": me.economicStrength,
            "budget_year": gs.currentYear,
            "revenue_percent_gdp": round1(p.revenue), "spending_percent_gdp": round1(p.spending),
            (p.deficit >= 0 ? "deficit_percent_gdp" : "surplus_percent_gdp"): round1(abs(p.deficit)),
            "growth_percent_per_year": round1(p.growth),
            "defense_percent_gdp": round1(gs.shadow.budget.defense),
            "foreign_aid_pool_billions": round1(gs.shadow.budget.aidPool(gdpTrillions: me.gdp)),
            "budget_review_pending": gs.shadow.budgetReviewPending,
        ]
        HomePlayCommands.annotate(&d, gs)   // 3.36.0: the figures as the government reports them
        return d
    }

    private static func politics(_ gs: GameState, _ me: Country) -> [String: Any] {
        let polls = gs.shadow.polls.suffix(6).map { "\(GameCalendar.format($0.date)): \(Int($0.popularity.rounded()))%" }
        var d: [String: Any] = [
            "popularity_percent": Int(gs.shadow.popularity.rounded()),
            "recent_polls": Array(polls),
            "public_approval_percent": me.publicApproval, "stability": me.stability,
            "impeachment": gs.say(["none", "Congress investigating", "articles of impeachment", "trial in the Senate"][max(0, min(3, gs.shadow.impeachmentStage))]),
            "public_outrage": gs.shadow.ruthlessness > 30 ? "high" : (gs.shadow.ruthlessness > 10 ? "rising" : "low"),
            "notable_news": gs.shadow.ticker.filter { $0.severity >= 1 }.suffix(8).map { "\(GameCalendar.format($0.date)): \($0.text)" },
        ]
        if !gs.shadow.electionsEnabled { d["elections"] = "off" }
        else if let next = ElectionCycle.next(after: gs.currentDate) {
            d["next_election_step"] = "\(next.stage.label(year: next.year)) in \(GameCalendar.days(from: gs.currentDate, to: next.date)) days"
        }
        return d
    }

    private static func advisors(_ action: String?, _ target: String?, _ e: GameEngine, _ gs: GameState, _ me: Country) -> ChatToolOutput {
        if let action {
            guard let a = actionFor(action), OrderWhitelist.allows(a) else {
                return error("\(String(action.prefix(40))) is not an order the chief of staff can put forward. Use a verb from the actions tool.")
            }
            guard let target, case .one(.nation(let id), _) = CommandTargets.resolve(target, in: gs), let t = gs.getCountry(id: id) else {
                return error("advisors needs a target nation with an action.")
            }
            let adv = AdviceEngine.advise(action: a, player: me, target: t, gameState: gs)
            let size = AttackSizing.kinds(for: a).isEmpty ? nil : AttackSizing.standard(a, in: gs)
            let warnings = MajorAction.isMajor(a) ? e.advisorWarnings(for: .attack(a, target: t.id, size: size)).filter { $0.level > 0 } : []
            return ok([
                "order": a.rawValue, "target": t.name,
                "adviser": "\(adv.advisorTitle) \(adv.advisorName)", "stance": adv.stance.rawValue, "reason": adv.reason,
                "odds_percent_shown": Int((adv.successEstimate * 100).rounded()),
                "cabinet_warnings": warnings.map { "\($0.who): \($0.text)" },
            ])
        }
        let posts = AdviceEngine.roleOrder.compactMap { role -> String? in
            guard let a = AdviceEngine.advisor(for: role, in: gs.advisors) else { return nil }
            var s = "\(AdviceEngine.roleTitle(role)): \(a.name)"
            if let adv = a.currentAdvice, !adv.isEmpty { s += " says: \(String(adv.prefix(220)))" }
            if let act = a.recommendedAction, let t = a.recommendedTarget { s += " (recommends \(act) on \(gs.getCountry(id: t)?.name ?? t))" }
            return s
        }
        return ok(["cabinet": posts])
    }

    private static func news(_ count: Int, _ e: GameEngine, _ gs: GameState) -> [String: Any] {
        [
            "news_wire": gs.shadow.ticker.suffix(count).map { "\(GameCalendar.format($0.date)): \($0.text)" },
            "game_log": e.logMessages.suffix(count).map(\.message).filter { !$0.isEmpty },
            "your_recent_orders": gs.shadow.commandLog.suffix(5).map { r in
                "\(GameCalendar.format(r.date)): " + r.orders.map { $0.summary(names: gs) }.joined(separator: "; ")
            },
        ]
    }

    private static func actions(_ target: String?, _ category: String?, _ gs: GameState, _ me: Country) -> ChatToolOutput {
        var t: Country?
        if let target, !target.isEmpty {
            guard case .one(.nation(let id), _) = CommandTargets.resolve(target, in: gs), let c = gs.getCountry(id: id) else {
                return error("No nation called \"\(String(target.prefix(40)))\" in \(gs.currentYear).")
            }
            t = c
        }
        // A model looks for "ceasefire" under military or diplomatic, not "treaty": the orders that end a war are listed
        // with the military ones, and every treaty with the diplomatic ones.
        let groups: [String: Set<PresidentialAction>] = [
            "military": OrderWhitelist.military.union(OrderWhitelist.nuclear).union([.ceasefire, .peace]),
            "diplomatic": OrderWhitelist.diplomatic.union(OrderWhitelist.treaties),
            "economic": OrderWhitelist.economic, "covert": OrderWhitelist.covert, "treaty": OrderWhitelist.treaties,
        ]
        let pool: Set<PresidentialAction> = category == "domestic" ? [] : category.flatMap { groups[$0] } ?? OrderWhitelist.actions
        var rows: [String] = []
        for (verb, a) in verbActions where pool.contains(a) && a.isAvailable(on: gs.currentDate, in: gs) {
            var row = "\(verb.rawValue): \(a.rawValue), $\(money(a.cost)), risk \(a.riskLevel.rawValue.lowercased())"
            if let t { row += ", odds shown \(Int((AdviceEngine.successEstimate(action: a, player: me, target: t) * 100).rounded()))%" }
            // The full list leaves descriptions to the categories, so every verb fits under `maxOutput`.
            rows.append(category == nil || category == "all" ? row : row + ". " + String(a.description.prefix(90)))
        }
        var d: [String: Any] = ["actions_left": gs.actionsRemaining, "orders": rows]
        if category == nil || category == "military" || category == "all" {
            d["also"] = ["attack (any mix of ground, air and naval; set all for everything)", "declareWar", "navalStrike", "showOfForce",
                         "claim (unclaimed land)", "buy (a colony)", "liberate (back a colony's independence)",
                         "limitedStrike", "captureLeader", "acquire", "pressure", "posture", "frameworkDeal", "escalateCampaign",
                         "emergency", "endEmergency", "emergencyTariffs", "reissue", "rename (your country, a land you hold, a sea, strait, mountain or department; no action)",
                         "renamePlace (the same as rename)",
                         "develop (invest in your territory)"] + AntarcticOrder.hints
        }
        // 3.36.0: the power plays at home, in full for "domestic", by name otherwise (the list stays under the cap).
        if category == "domestic" { d["at_home"] = HomePlayCommands.toolRows() }
        // 3.37.0: the Holy See's statecraft, only when the President leads Vatican City (HolySee.swift).
        if HolySeeModel.isOffered(gs), category != "domestic" { d["holy_see"] = HolySeeCommands.toolRows(gs, full: category == "diplomatic") }
        else if category == nil || category == "all" { d["also_at_home"] = HomePlay.allCases.map(\.rawValue) }
        // 3.40.0: any President may offer to mediate a war between two other nations.
        if !HolySeeModel.isOffered(gs), category != "domestic" { d["peace_brokering"] = ["mediate (targets: the two nations at war with each other)"] }
        d["not_available_here"] = "Chemical and biological weapons, assassination, terror support and drug operations stay on the escalation ladder."
        if let t { d["target"] = t.name }
        return ok(d)
    }

    /// The verbs `propose_orders` takes, each with the Situation Room action it runs (force verbs by their main arm).
    static let verbActions: [(CommandVerb, PresidentialAction)] = {
        var out: [(CommandVerb, PresidentialAction)] = [(.invade, .groundInvasion), (.airStrike, .airStrike), (.blockade, .navalBlockade),
                                                         (.landing, .amphAssault), (.nuke, .launchNukes)]
        for v in CommandVerb.allCases { if let a = v.simpleAction { out.append((v, a)) } }
        return out
    }()

    /// An action named by its verb ("sanction"), its Situation Room name ("Sanctions") or its raw value.
    static func actionFor(_ s: String) -> PresidentialAction? {
        let k = s.lowercased().replacingOccurrences(of: "_", with: "").replacingOccurrences(of: " ", with: "")
        if let v = CommandVerb.allCases.first(where: { $0.rawValue.lowercased() == k }), let a = verbActions.first(where: { $0.0 == v })?.1 { return a }
        return PresidentialAction.allCases.first { $0.rawValue.lowercased().replacingOccurrences(of: " ", with: "") == k }
    }

    // MARK: propose_orders

    static func propose(_ arguments: [String: Any], engine: GameEngine, planID: Int) -> ChatToolOutput {
        guard let raw = arguments["steps"] as? [Any], !raw.isEmpty else {
            return error("propose_orders needs steps: [{verb, targets, ...}].")
        }
        guard raw.count <= maxSteps else { return error("At most \(maxSteps) steps in one plan.") }
        var steps: [ChatPlanStep] = []
        var lines: [[String: Any]] = []
        for (i, item) in raw.enumerated() {
            guard let obj = item as? [String: Any] else { return error("Step \(i + 1) is not an object.") }
            let intent: CommandIntent
            do { intent = try stepIntent(obj) } catch let e as ChatToolError { return Self.error("Step \(i + 1): \(e.message)") } catch { return Self.error("Step \(i + 1) is malformed.") }
            let outcome = engine.planCommand(intent, source: .chat)
            steps.append(ChatPlanStep(id: i + 1, intent: intent, outcome: outcome))
            lines.append(describe(outcome, step: i + 1))
        }
        let plan = ChatPlan(id: planID, steps: steps)
        var d: [String: Any] = [
            "steps": lines, "actions_left": engine.gameState?.actionsRemaining ?? 0,
            "status": "Shown to the President as a card. NOTHING HAS BEEN EXECUTED. Only the President's EXECUTE carries it out.",
        ]
        if plan.nuclear { d["nuclear"] = "Nuclear release needs a second confirmation from the President." }
        return ChatToolOutput(text: encode(d), plan: plan)
    }

    struct ChatToolError: Error { let message: String }

    /// A step object → the command box's intent. Every field is checked against its closed list.
    static func stepIntent(_ o: [String: Any]) throws -> CommandIntent {
        // Models also write the order as "action", or by the Situation Room name the actions tool lists.
        guard let vs = (o["verb"] ?? o["action"]) as? String else { throw ChatToolError(message: "verb is missing (use the verb the actions tool lists, e.g. \"sanction\").") }
        let key = vs.lowercased().replacingOccurrences(of: "_", with: "").replacingOccurrences(of: " ", with: "")
        guard let verb = CommandVerb.allCases.first(where: { $0.rawValue.lowercased() == key })
                ?? actionFor(vs).flatMap({ a in verbActions.first(where: { $0.1 == a })?.0 }) else {
            throw ChatToolError(message: "\(String(vs.prefix(30))) is not an order on the list. Use a verb from the actions tool.")
        }
        if verb == .rename || verb == .renamePlace { return try renameIntent(o) }   // 3.36.0: one rename path
        if verb.isPowerPlay { return try powerPlayIntent(verb, o) }   // 3.36.0
        if let a = verb.holySeeAction { return try holySeeIntent(verb, a, o) }   // 3.37.0: HolySee.swift
        var targets: [String] = []
        if let t = o["targets"] as? [Any] { targets = t.compactMap { $0 as? String } }
        else if let t = o["targets"] as? String { targets = [t] }
        else if let t = o["target"] as? String { targets = [t] }
        targets = targets.prefix(CommandParser.maxTargets).map { String(CommandParser.sanitize($0).prefix(maxArgString)) }.filter { !$0.isEmpty }
        guard !targets.isEmpty || HomePlay(verb: verb) != nil else { throw ChatToolError(message: "name at least one target nation or land.") }
        var f = ForceRequest()
        func flag(_ k: String) -> Bool? { (o[k] as? Bool) ?? (o[k] as? String).map { $0.lowercased() == "true" } }
        func number(_ k: String) throws -> Double? {
            guard let v = (o[k] as? Double) ?? (o[k] as? Int).map(Double.init) ?? (o[k] as? String).flatMap(Double.init) else { return nil }
            guard v.isFinite, v >= 0, v <= 10_000_000 else { throw ChatToolError(message: "\(k) is out of range.") }
            return v > 0 ? v : nil
        }
        f.ground = flag("ground") == true ? true : nil
        f.air = flag("air") == true ? true : nil
        f.naval = flag("naval") == true ? true : nil
        f.all = flag("all") == true
        f.light = flag("light") == true
        switch (o["nuclear"] as? String)?.lowercased() {
        case "yes", "true": f.nuclear = true
        case "no", "false": f.nuclear = false
        default: if let b = o["nuclear"] as? Bool { f.nuclear = b }
        }
        if verb == .nuke, f.nuclear == nil { f.nuclear = true }
        // Models often send a head count ("50000") for a field in thousands; no army fields ten million troops.
        f.troops = try number("troops").map { $0 >= 10_000 ? $0 / 1000 : $0 }
        f.aircraft = try number("aircraft").map { Int($0) }
        f.warheads = try number("warheads").map { Int($0) }
        if let fl = o["fleet"] as? String { f.fleet = String(CommandParser.sanitize(fl).prefix(maxArgString)) }
        return CommandIntent(verb: verb, targets: targets, forces: f)
    }

    /// 3.36.0: a rename step: `renames: [{target, name}]`, or `targets: [X]` with `name`. Names are screened by the planner.
    static func renameIntent(_ o: [String: Any]) throws -> CommandIntent {
        func clean(_ v: Any?, _ cap: Int) -> String? {
            guard let s = v as? String else { return nil }
            let c = String(CommandParser.sanitize(s).prefix(cap))
            return c.isEmpty ? nil : c
        }
        var out: [RenameRequest] = []
        if let list = o["renames"] as? [Any] {
            guard list.count <= CommandParser.maxRenames else { throw ChatToolError(message: "at most \(CommandParser.maxRenames) renames on one card.") }
            for item in list {
                guard let d = item as? [String: Any], let t = clean(d["target"] ?? d["land"], maxArgString),
                      let n = clean(d["name"] ?? d["new_name"], NameScreen.maxLength + 20) else { throw ChatToolError(message: "each rename needs target and name.") }
                out.append(RenameRequest(target: t, name: n))
            }
        } else {
            // 3.37.0: several targets with one name are one bulk rename (the planner numbers them: X, X II, X III…).
            let one: [Any] = (o["targets"] ?? o["target"]).map { [$0] } ?? []
            let list = ((o["targets"] as? [Any]) ?? one).prefix(CommandParser.maxRegionTargets)
            let joined = list.compactMap { clean($0, maxArgString)?.replacingOccurrences(of: ",", with: " ") }.joined(separator: ", ")
            guard let target = joined.isEmpty ? nil : joined else {
                throw ChatToolError(message: "rename needs targets: [land or 'me'] and name, or renames: [{target, name}].")
            }
            // A missing name is planned anyway: the planner's refusal tells the model what is wrong.
            out.append(RenameRequest(target: target, name: clean(o["name"] ?? o["new_name"] ?? o["detail"], NameScreen.maxLength + 20) ?? ""))
        }
        guard !out.isEmpty else { throw ChatToolError(message: "name at least one land to rename.") }
        return CommandIntent(verb: .rename, targets: out.map(\.target), renames: out)
    }

    static func describe(_ outcome: CommandOutcome, step: Int) -> [String: Any] {
        switch outcome {
        case .plan(let p):
            return ["step": step, "status": "ready for the President", "order": p.title, "target": p.target,
                    "committed": p.committed, "held_back": p.heldBack, "warnings": p.warnings.map(\.text), "actions_needed": p.actionsNeeded]
        case .clarify(let c):
            return ["step": step, "status": "needs the President's choice", "question": c.question, "choices": c.options.map(\.label)]
        case .answer(let l):
            return ["step": step, "status": "answer", "lines": l]
        case .rejected(let why):
            return ["step": step, "status": "refused by the game", "reason": why]
        }
    }

    // MARK: Helpers

    struct Args {
        let raw: [String: Any]
        init(_ raw: [String: Any]) { self.raw = raw }
        func string(_ k: String) -> String? {
            guard let s = raw[k] as? String else { return nil }
            let c = String(CommandParser.sanitize(s).prefix(maxArgString))
            return c.isEmpty || c.lowercased() == "none" || c.lowercased() == "null" ? nil : c
        }
        func int(_ k: String) -> Int? {
            if let n = raw[k] as? Int { return max(-1_000_000, min(1_000_000, n)) }
            if let n = raw[k] as? Double, n.isFinite { return Int(max(-1_000_000, min(1_000_000, n))) }
            return (raw[k] as? String).flatMap { Int($0) }
        }
    }

    static func names<S: Sequence>(_ ids: S, _ gs: GameState) -> [String] where S.Element == String {
        ids.compactMap { gs.getCountry(id: $0) }.filter { !$0.isDestroyed }.map(\.name).sorted()
    }

    static func round2(_ v: Double) -> Double { (v * 100).rounded() / 100 }
    static func round1(_ v: Double) -> Double { (v * 10).rounded() / 10 }

    static func money(_ v: Int64) -> String {
        let d = Double(v)
        if d >= 1e12 { return String(format: "%.1fT", d / 1e12) }
        if d >= 1e9 { return String(format: "%.1fB", d / 1e9) }
        if d >= 1e6 { return String(format: "%.0fM", d / 1e6) }
        return "\(v)"
    }

    static func ok(_ d: [String: Any]) -> ChatToolOutput { ChatToolOutput(text: encode(d)) }
    static func error(_ s: String) -> ChatToolOutput { ChatToolOutput(text: encode(["error": s]), isError: true) }

    /// Compact JSON, keys sorted, capped.
    static func encode(_ d: [String: Any]) -> String {
        guard JSONSerialization.isValidJSONObject(d),
              let data = try? JSONSerialization.data(withJSONObject: d, options: [.sortedKeys]) else { return "{}" }
        let s = String(decoding: data, as: UTF8.self).replacingOccurrences(of: "\\/", with: "/")
        return s.count > maxOutput ? String(s.prefix(maxOutput)) + "…" : s
    }
}

extension GameOrder {
    /// The summary with nation names instead of ids.
    func summary(names gs: GameState) -> String {
        var s = summary
        if let c = gs.getCountry(id: target) { s = s.replacingOccurrences(of: "→ \(target)", with: "→ \(c.name)") }
        return s
    }
}
