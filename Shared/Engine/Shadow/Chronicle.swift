//
//  Chronicle.swift
//  Global Thermal Nuclear War
//
//  3.32.3: the game writes its own record.
//    • The DEBRIEF (counterfactual): the three decisions that bent the timeline most, the crisis that almost
//      happened, and what the cabinet believed at the time set against what was true. It is assembled from what the
//      game already recorded — the pre-war deliberations and their estimates against the truth (WarCouncil), the
//      stated reasons, the peace terms and whether the paper held, the tactics, the outbreaks, the arsenal — not
//      from anything written for the occasion. Available at the end and on demand.
//    • LEGENDS: the same material as a readable chronicle of the whole presidency, exportable as Markdown, in the
//      manner of a legends mode: what the world was, what was decided, what came of it.
//  Nothing here invents events; if the record is thin, the chronicle is short and says so.
//  Repository: https://github.com/kochj23/GTNW
//

import Foundation

/// One block of the debrief.
struct DebriefLine: Identifiable, Hashable {
    var id = UUID()
    var title: String
    var body: String
}

enum Debrief {
    /// How many decisions the debrief names.
    static let decisions = 3

    /// The decisions that bent the timeline most, weighted by what they cost and what they changed.
    static func turningPoints(_ gs: GameState) -> [(weight: Double, text: String)] {
        var out: [(Double, String)] = []
        for s in gs.nuclearStrikes where s.attacker == gs.playerCountryID {
            out.append((1000 + Double(s.casualties) / 1000,
                        "\(GameCalendar.format(gs.date(atTurn: s.turn))): the United States used nuclear weapons against \(gs.getCountry(id: s.target)?.name ?? s.target). \(s.casualties.formatted()) dead."))
        }
        for d in gs.shadow.deliberations where d.actor == gs.playerCountryID && d.chose == "war" {
            out.append((300 + d.estimate.capability * 100,
                        "\(GameCalendar.format(d.date)): war on \(gs.getCountry(id: d.target)?.name ?? d.target), on a reading of \(WarCouncil.pct(d.estimate.capability)) of the balance of force."))
        }
        for c in gs.shadow.casusLog where c.actor == gs.playerCountryID && !c.supported {
            out.append((260, "\(GameCalendar.format(c.date)): the case for war on \(gs.getCountry(id: c.target)?.name ?? c.target) rested on \(c.casus.title.lowercased()) that the facts did not bear out."))
        }
        for t in gs.shadow.peaceTerms where t.victor == gs.playerCountryID || t.loser == gs.playerCountryID {
            let held = t.broken ? "and it was torn up" : "and it has held so far"
            out.append((200, "\(GameCalendar.format(t.date)): terms with \(gs.getCountry(id: t.victor == gs.playerCountryID ? t.loser : t.victor)?.name ?? "?") — \(t.headline), \(held)."))
        }
        for u in gs.shadow.tacticUses where u.discovered {
            let t = DirtyTactics.tactic(u.tactic)
            out.append((240, "\(GameCalendar.format(u.date)): \(t?.name.lowercased() ?? u.tactic) was traced back to Washington."))
        }
        for o in gs.shadow.outbreaks where o.engineered && o.by == gs.playerCountryID {
            out.append((280, "\(GameCalendar.format(o.started)): a pathogen released against \(gs.getCountry(id: o.origin)?.name ?? o.origin) crossed \(o.over.count + o.waves.count) borders."))
        }
        // 3.40.0: the President's own claims only. An AI nation's claim writes a date too, and "Antarctica was taken"
        // was listed among the decisions of a President who had never been there.
        for d in gs.shadow.claimDates.filter({ gs.getCountry(id: $0.key)?.territoryOf == gs.playerCountryID })
            .sorted(by: { ($0.value, $0.key) < ($1.value, $1.key) }).prefix(2) {
            out.append((120, "\(GameCalendar.format(d.value)): \(gs.getCountry(id: d.key)?.name ?? d.key) was taken."))
        }
        return out.map { (weight: $0.0, text: $0.1) }.sorted { $0.weight > $1.weight }
    }

    /// The crisis that almost happened: a government that weighed a war on us and stepped back, or a war that was
    /// abandoned before it was lost. Recorded, not invented.
    static func nearMiss(_ gs: GameState) -> String? {
        if let d = gs.shadow.deliberations.last(where: { $0.chose != "war" && $0.target == gs.playerCountryID }) {
            let who = gs.getCountry(id: d.actor)?.name ?? d.actor
            let alt = d.instruments.first { $0.id == d.chose }?.name.lowercased() ?? "something cheaper"
            return "\(GameCalendar.format(d.date)): \(who) weighed war on the United States and did not go. It put our will to fight at \(WarCouncil.pct(d.estimate.resolve)) and took \(alt) instead. Nobody in Washington ever heard about it."
        }
        if let d = gs.shadow.deliberations.last(where: { $0.chose != "war" }) {
            let who = gs.getCountry(id: d.actor)?.name ?? d.actor
            return "\(GameCalendar.format(d.date)): \(who) weighed war on \(gs.getCountry(id: d.target)?.name ?? d.target) and stepped back. The war that did not happen is the one nobody writes about."
        }
        return nil
    }

    /// What the cabinet believed, against what was true — for every war this presidency opened.
    static func beliefs(_ gs: GameState) -> [String] {
        gs.shadow.deliberations.filter { $0.actor == gs.playerCountryID || $0.target == gs.playerCountryID }.suffix(4).map { d in
            let who = gs.getCountry(id: d.actor)?.name ?? d.actor
            let whom = gs.getCountry(id: d.target)?.name ?? d.target
            let capGap = d.estimate.capability - d.truth.capability
            let resGap = d.estimate.resolve - d.truth.resolve
            var line = "\(GameCalendar.format(d.date)), \(who) against \(whom): believed \(WarCouncil.pct(d.estimate.capability)) of the balance of force — it was \(WarCouncil.pct(d.truth.capability)); believed their will to fight \(WarCouncil.pct(d.estimate.resolve)) — it was \(WarCouncil.pct(d.truth.resolve))."
            if abs(capGap) >= 0.08 || abs(resGap) >= 0.08 {
                line += " Wrong, and for reasons it had written down: " + (d.biases.isEmpty ? "thin information" : d.biases.map(\.note).joined(separator: "; ")) + "."
            } else {
                line += " Close enough."
            }
            if let r = d.recordOdds {
                line += " The record gave the side that starts such a war \(WarCouncil.pct(r))."
            }
            return line
        }
    }

    /// The whole debrief.
    static func lines(_ gs: GameState) -> [DebriefLine] {
        var out: [DebriefLine] = []
        let points = turningPoints(gs).prefix(decisions)
        out.append(DebriefLine(title: "THE DECISIONS THAT BENT IT",
                               body: points.isEmpty ? "Nothing this presidency did moved the world off its course."
                                   : points.enumerated().map { "\($0.offset + 1). \($0.element.text)" }.joined(separator: "\n")))
        out.append(DebriefLine(title: "THE CRISIS THAT ALMOST HAPPENED",
                               body: nearMiss(gs) ?? "No government weighed a war and thought better of it while you were in office."))
        let b = beliefs(gs)
        out.append(DebriefLine(title: "WHAT WE BELIEVED, AND WHAT WAS TRUE",
                               body: b.isEmpty ? "No war was weighed on paper this presidency." : b.joined(separator: "\n")))
        if !gs.shadow.doctrines.isEmpty {
            let mine = gs.shadow.doctrines.filter { $0.key.hasPrefix(gs.playerCountryID + ":") && $0.value.wins > 0 }
                .sorted { $0.value.wins > $1.value.wins }.prefix(3)
            if !mine.isEmpty {
                out.append(DebriefLine(title: "THE HABITS YOU LEFT BEHIND",
                                       body: mine.map { k, v in
                    let d = Doctrine(rawValue: String(k.split(separator: ":").last ?? "")) ?? .diplomacy
                    return "\(d.title.capitalized): \(v.wins) time\(v.wins == 1 ? "" : "s") it worked\(v.lastWinYear.map { ", last in \($0)" } ?? ""). The building will reach for it again."
                }.joined(separator: "\n")))
            }
        }
        if let trial = Consequences.trial(gs) { out.append(trial) }   // 3.36.0
        return out
    }
}

// MARK: - Fallout watch (3.40.0)

/// Who put the radiation in the air and how close the world is to the line. The line is the old rule
/// (`ScoringSystem.checkDefeat`): past `limit` the game is lost for everyone, whoever fired.
enum FalloutWatch {
    static let limit = 500
    static let elevatedShare = 0.5, criticalShare = 0.8
    /// A rise this large since the chief of staff last spoke is worth saying again.
    static let warnStep = 50

    enum Level: Int, Comparable {
        case clear, elevated, critical
        static func < (a: Level, b: Level) -> Bool { a.rawValue < b.rawValue }
    }

    static func share(_ radiation: Int) -> Double { min(1, max(0, Double(radiation) / Double(limit))) }
    static func level(_ radiation: Int) -> Level {
        let s = Double(radiation) / Double(limit)
        return s >= criticalShare ? .critical : s >= elevatedShare ? .elevated : .clear
    }

    /// One strike, with the fallout from strikes so far.
    struct Entry: Identifiable, Equatable {
        let id: Int
        let date: String
        let attacker: String, target: String
        let warheads: Int, radiation: Int, total: Int
        let mine: Bool
    }

    static func timeline(_ gs: GameState) -> [Entry] {
        var total = 0
        return gs.nuclearStrikes.enumerated().map { i, s in
            total += s.radiationSpread
            return Entry(id: i, date: gs.dateLabel(forTurn: s.turn), attacker: gs.getCountry(id: s.attacker)?.name ?? s.attacker,
                         target: gs.getCountry(id: s.target)?.name ?? s.target, warheads: s.warheadsUsed, radiation: s.radiationSpread,
                         total: total, mine: s.attacker == gs.playerCountryID)
        }
    }

    /// Fallout by who fired, most first.
    static func byAttacker(_ gs: GameState) -> [(name: String, radiation: Int, strikes: Int, mine: Bool)] {
        Dictionary(grouping: gs.nuclearStrikes, by: \.attacker).map { id, list in
            (name: gs.getCountry(id: id)?.name ?? id, radiation: list.reduce(0) { $0 + $1.radiationSpread }, strikes: list.count,
             mine: id == gs.playerCountryID)
        }.sorted { ($1.radiation, $0.name) < ($0.radiation, $1.name) }
    }

    /// The after-action report in one paragraph, or nil when no one has fired.
    static func summary(_ gs: GameState) -> String? {
        let who = byAttacker(gs)
        guard !who.isEmpty else { return nil }
        let fired = who.reduce(0) { $0 + $1.radiation }, strikes = gs.nuclearStrikes.count
        var s = "Global fallout stands at \(gs.globalRadiation). Past \(limit) the planet is lost, whoever fired. "
        s += "\(strikes) nuclear strike\(strikes == 1 ? "" : "s") put \(fired) of it in the air: "
        s += who.prefix(5).map { "\($0.mine ? "you" : $0.name) \($0.radiation) (\($0.strikes) strike\($0.strikes == 1 ? "" : "s"))" }.joined(separator: ", ") + "."
        if !who.contains(where: \.mine) { s += " None of them were yours." }
        if gs.globalRadiation > fired { s += " The other \(gs.globalRadiation - fired) came from weapons tests." }
        return s
    }

    /// Wars between other nations where a side has the bomb: the ones that can end the game without the President.
    static func nuclearWars(_ gs: GameState) -> [(a: Country, b: Country)] {
        gs.activeWars.compactMap { w -> (a: Country, b: Country)? in
            guard let a = gs.getCountry(id: w.aggressor), let b = gs.getCountry(id: w.defender), !a.isDestroyed, !b.isDestroyed,
                  a.id != gs.playerCountryID, b.id != gs.playerCountryID, a.nuclearWarheads + b.nuclearWarheads > 0 else { return nil }
            return a.nuclearWarheads >= b.nuclearWarheads ? (a, b) : (b, a)
        }.sorted { ($1.a.nuclearWarheads, $0.a.id) < ($0.a.nuclearWarheads, $1.a.id) }
    }

    /// What the chief of staff has already told the President.
    struct Seen: Equatable {
        var radiation = 0
        var strikes = 0
        var wars: Set<String> = []
    }

    /// What the chief of staff walks in to say, unasked, or nil when nothing has changed enough: a new war with the
    /// bomb in it, or fallout that crossed a line (or rose by `warnStep`) since the last time.
    static func warning(_ gs: GameState, seen: inout Seen) -> String? {
        guard !gs.gameOver else { return nil }
        var parts: [String] = []
        let wars = nuclearWars(gs)
        let fresh = wars.filter { !seen.wars.contains(key($0.a.id, $0.b.id)) }
        seen.wars = Set(wars.map { key($0.a.id, $0.b.id) })
        let now = gs.globalRadiation
        let rose = level(now) > level(seen.radiation) || now - seen.radiation >= warnStep
        if rose {
            let new = gs.nuclearStrikes.dropFirst(seen.strikes)
            if let last = new.last {
                let more = new.count - 1
                parts.append("\(gs.getCountry(id: last.attacker)?.name ?? last.attacker) struck \(gs.getCountry(id: last.target)?.name ?? last.target) with nuclear weapons"
                             + (more > 0 ? ", and there \(more == 1 ? "was 1 other strike" : "were \(more) other strikes") since we last spoke." : "."))
            }
            parts.append("Global fallout is \(now) of \(limit)." + (level(now) == .critical ? " Past \(limit) the planet is lost, for us too."
                                                                     : level(now) == .elevated ? " That is past halfway to the point of no return." : ""))
            seen.radiation = now
            seen.strikes = gs.nuclearStrikes.count
        }
        for w in fresh.prefix(2) {
            parts.append("\(w.a.name) (\(w.a.nuclearWarheads) warhead\(w.a.nuclearWarheads == 1 ? "" : "s")) is at war with \(w.b.name). If it goes nuclear the fallout lands on everyone.")
        }
        guard !parts.isEmpty else { return nil }
        if let w = wars.first { parts.append("You can step in: say \"mediate between \(w.a.name) and \(w.b.name)\".") }
        return parts.joined(separator: " ")
    }

    private static func key(_ a: String, _ b: String) -> String { [a, b].sorted().joined(separator: "|") }
}

enum Legends {
    /// The chronicle of a presidency, in Markdown, from what the game recorded.
    static func markdown(_ gs: GameState) -> String {
        let me = gs.getPlayerCountry()
        var L = ["# \(me?.name ?? "The Republic"), \(GameCalendar.year(of: gs.startDate))–\(gs.currentYear)", "",
                 "*A chronicle assembled from the record of this game: \(gs.turn) turns, "
                 + "\(gs.shadow.deliberations.count) wars weighed, \(gs.shadow.casusLog.count) declared, "
                 + "\(gs.totalCasualties.formatted()) dead.*", ""]
        L += ["## The world as it stood", "",
              "- Approval: \(Int(gs.shadow.popularity.rounded()))%",
              "- Wars burning at the close: \(gs.activeWars.count)",
              "- Lands taken: \(gs.shadow.claimDates.count)",
              "- Nuclear weapons used: \(gs.nuclearStrikes.count)", ""]
        if !gs.shadow.deliberations.isEmpty {
            L += ["## Why they went", ""]
            for d in gs.shadow.deliberations.suffix(12) {
                let who = gs.getCountry(id: d.actor)?.name ?? d.actor
                let whom = gs.getCountry(id: d.target)?.name ?? d.target
                L += ["### \(who) and \(whom), \(GameCalendar.format(d.date))", "",
                      "> " + d.statement.replacingOccurrences(of: "\n", with: " "), "",
                      "- Stated reason: \(d.casus.title)\(d.chose == "war" ? "" : " — and then it did not go")",
                      "- Its test for calling it finished: \(d.doneTest.note)",
                      "- What was true: \(WarCouncil.pct(d.truth.capability)) of the balance, their will \(WarCouncil.pct(d.truth.resolve))", ""]
            }
        }
        if !gs.shadow.peaceTerms.isEmpty {
            L += ["## The peace", ""]
            for t in gs.shadow.peaceTerms.suffix(10) {
                let v = gs.getCountry(id: t.victor)?.name ?? t.victor, l = gs.getCountry(id: t.loser)?.name ?? t.loser
                L.append("- \(GameCalendar.format(t.date)), \(v) and \(l): \(t.headline). "
                         + (t.broken ? "Torn up." : String(format: "Holding at %.0f%% of its strength.", t.strength * 100)))
            }
            L.append("")
        }
        if !gs.shadow.worldAtrocities.isEmpty {
            L += ["## The record of the age", ""] + gs.shadow.worldAtrocities.suffix(10).map { "- \(GameCalendar.format($0.date)): \($0.text)" } + [""]
        }
        if !gs.shadow.tacticUses.isEmpty {
            L += ["## What was done quietly", ""]
            for u in gs.shadow.tacticUses.suffix(10) {
                let name = DirtyTactics.tactic(u.tactic)?.name ?? u.tactic
                L.append("- \(GameCalendar.format(u.date)): \(name)\(u.target.map { " against \(gs.getCountry(id: $0)?.name ?? $0)" } ?? "")\(u.discovered ? " — discovered." : ".")")
            }
            L.append("")
        }
        if !gs.shadow.outbreaks.isEmpty || gs.shadow.firedRivalries.contains(where: { $0.hasPrefix("pandemic-") }) {
            L += ["## Plague", ""]
            for o in gs.shadow.outbreaks { L.append("- \(GameCalendar.format(o.started)): \(o.name), from \(gs.getCountry(id: o.origin)?.name ?? o.origin)\(o.engineered ? " — engineered." : ".")") }
            L.append("")
        }
        L += ["## Debrief", ""]
        for d in Debrief.lines(gs) { L += ["### \(d.title.capitalized)", "", d.body, ""] }
        if !gs.novaRoast.isEmpty { L += ["## Nova's verdict", "", "> " + gs.novaRoast, ""] }
        L += ["---", "", "*Generated by Global Thermal Nuclear War. Every line above happened in this game.*"]
        return L.joined(separator: "\n")
    }
}

extension Legends {
    /// Write the chronicle beside the documents and say where it went. Nothing is written under test.
    @discardableResult
    static func export(_ gs: GameState) -> URL? {
        guard !GameStoreService.isTestOrSmokeRun else { return nil }
        #if GTNW_CORE
        return nil   // GTNWCore writes no files (WASI has none to write); a host saves `markdown(gs)` itself
        #else
        let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSTemporaryDirectory())
        let url = dir.appendingPathComponent("GTNW-legends-\(PlayHistory.day(gs.currentDate)).md")
        guard let data = markdown(gs).data(using: .utf8), (try? data.write(to: url, options: .atomic)) != nil else { return nil }
        gs.shadow.post("The chronicle of this presidency is written to \(url.lastPathComponent).", date: gs.currentDate, severity: 1)
        return url
        #endif
    }
}

extension GameEngine {
    /// The debrief, on demand.
    func debrief() -> [DebriefLine] { gameState.map(Debrief.lines) ?? [] }

    /// Write the chronicle out, and say so in the log.
    @discardableResult
    func exportLegends() -> URL? {
        guard let gs = gameState, let url = Legends.export(gs) else { return nil }
        addLog("📜 Chronicle written to \(url.path)", type: .info)
        self.gameState = gs
        return url
    }
}
