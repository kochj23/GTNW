//
//  WOPRLink.swift
//  Global Thermal Nuclear War
//
//  The WOPR link. GTNW Chess's "Board Games" arcade (chess, checkers, Go, Battleship, Global Conquest and more) is
//  skinned as the WOPR; a Nova job writes the player's recent results there to the Games DB (`play.wopr_link`, one
//  row per player, rewritten every 30 minutes). A campaign reads it in the background when it starts or loads and at
//  every new turn (never blocking; a short timeout; no row, no table or the public edition simply means nothing
//  happens). Results that ended after the campaign began count, each once, at most two a turn, oldest first: a win
//  calms the generals (DEFCON one step toward 5, or a small approval bump at DEFCON 5), a loss costs a point of
//  approval, a draw is news. The link is untrusted input: types checked, counts capped, text stripped of control
//  characters and cut to 60 characters.
//  Repository: https://github.com/kochj23/GTNW
//

import Foundation

/// One finished game from the WOPR arcade.
struct WOPRLinkResult: Codable, Hashable {
    enum Outcome: String, Codable { case win, loss, draw }
    var id: String
    var game: String
    var title: String
    var outcome: Outcome
    var opponent: String
    var endedAt: Date
}

/// What the link has done in this campaign, kept with the game.
struct WOPRLinkState: Codable, Equatable {
    /// Wall-clock start of the campaign: only results that ended after it count (nil until the first fetch on a
    /// save from before the link, which then starts counting from that moment).
    var campaignStartedAt: Date?
    /// Result ids already applied in this campaign.
    var applied: Set<String> = []
    var wins = 0
    var losses = 0
    var draws = 0
    /// The turn the last results were applied on, and how many landed on it (at most `WOPRLinkModel.perTurn`).
    var lastTurn = -1
    var appliedOnLastTurn = 0

    var total: Int { wins + losses + draws }

    init() {}

    /// Tolerant decoding: an older save (or a missing field) starts empty.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        campaignStartedAt = try? c.decodeIfPresent(Date.self, forKey: .campaignStartedAt)
        applied = (try? c.decodeIfPresent(Set<String>.self, forKey: .applied)) ?? []
        wins = (try? c.decodeIfPresent(Int.self, forKey: .wins)) ?? 0
        losses = (try? c.decodeIfPresent(Int.self, forKey: .losses)) ?? 0
        draws = (try? c.decodeIfPresent(Int.self, forKey: .draws)) ?? 0
        lastTurn = (try? c.decodeIfPresent(Int.self, forKey: .lastTurn)) ?? -1
        appliedOnLastTurn = (try? c.decodeIfPresent(Int.self, forKey: .appliedOnLastTurn)) ?? 0
    }
}

/// Where the link comes from: the Games DB in the app, a fixture in tests.
protocol WOPRLinkProvider: Sendable {
    func latestLink() async -> Data?
}

#if !GTNW_CORE
/// The Games DB (private edition only, when configured).
struct GamesDBWOPRLinkProvider: WOPRLinkProvider {
    func latestLink() async -> Data? {
        guard !Edition.isPublic, let pg = GameStoreService.shared.remote as? PostgresGameStore else { return nil }
        return try? await pg.woprLink()
    }
}
#endif

enum WOPRLinkModel {
    static let maxBytes = 65_536
    static let maxResults = 50
    static let maxText = 60
    static let maxID = 80
    /// New results applied in one turn, at most.
    static let perTurn = 2
    /// Approval bump for a win when DEFCON is already 5, and the cost of a loss.
    static let calmBonus = 2.0
    static let lossCost = -1.0
    /// Seconds to wait for the Games DB before giving up (the game never waits).
    static let timeout: TimeInterval = 4

    /// "WOPR LINK: 3 wins · 1 loss this campaign" (nil before the first result).
    static func line(_ s: WOPRLinkState) -> String? {
        guard s.total > 0 else { return nil }
        func n(_ v: Int, _ one: String, _ many: String) -> String { "\(v) \(v == 1 ? one : many)" }
        var parts = [n(s.wins, "win", "wins"), n(s.losses, "loss", "losses")]
        if s.draws > 0 { parts.append(n(s.draws, "draw", "draws")) }
        return "WOPR LINK: " + parts.joined(separator: " · ") + " this campaign"
    }

    /// Parse and validate a link: newest-first results become a list of well-formed results (at most `maxResults`).
    /// Anything malformed is dropped; nil when nothing usable is left.
    static func parse(_ data: Data) -> [WOPRLinkResult]? {
        guard data.count <= maxBytes, let root = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any],
              let results = root["results"] as? [Any] else { return nil }
        var out: [WOPRLinkResult] = []
        var seen: Set<String> = []
        for case let r as [String: Any] in results.prefix(maxResults) {
            guard let rawID = r["id"] as? String, let raw = r["result"] as? String,
                  let outcome = WOPRLinkResult.Outcome(rawValue: raw.lowercased()),
                  let endedRaw = r["ended_at"] as? String, let ended = parseDate(endedRaw) else { continue }
            let id = WorldBriefModel.sanitize(rawID, max: maxID)
            guard !id.isEmpty, seen.insert(id).inserted else { continue }
            let game = WorldBriefModel.sanitize(r["game"] as? String ?? "", max: 40)
            var title = WorldBriefModel.sanitize(r["title"] as? String ?? "", max: maxText)
            if title.isEmpty { title = game.isEmpty ? "a WOPR simulation" : game }
            var opponent = WorldBriefModel.sanitize(r["opponent"] as? String ?? "", max: maxText)
            if opponent.isEmpty { opponent = "the WOPR" }
            out.append(WOPRLinkResult(id: id, game: game, title: title, outcome: outcome, opponent: opponent, endedAt: ended))
        }
        return out.isEmpty ? nil : out
    }

    /// The results to apply now: ended after the campaign began, not yet applied, oldest first, within this turn's
    /// remaining allowance.
    static func due(_ results: [WOPRLinkResult], state: WOPRLinkState, turn: Int) -> [WOPRLinkResult] {
        guard let start = state.campaignStartedAt else { return [] }
        let room = perTurn - (state.lastTurn == turn ? state.appliedOnLastTurn : 0)
        guard room > 0 else { return [] }
        let fresh = results.filter { $0.endedAt > start && !state.applied.contains($0.id) }
        return Array(fresh.sorted { ($0.endedAt, $0.id) < ($1.endedAt, $1.id) }.prefix(room))
    }

    /// ISO 8601 UTC timestamp ("2026-11-30T17:40:12Z", optional fraction, "Z" or ±hh:mm). Pure arithmetic, so it
    /// reads the same in every build.
    static func parseDate(_ s: String) -> Date? {
        let c = Array(s.utf8)
        guard c.count >= 20, c.count <= 40, c[4] == 45, c[7] == 45, c[10] == 84 || c[10] == 32 || c[10] == 116,
              c[13] == 58, c[16] == 58 else { return nil }
        func num(_ a: Int, _ b: Int) -> Int? {
            var v = 0
            for i in a..<b { guard c[i] >= 48, c[i] <= 57 else { return nil }; v = v * 10 + Int(c[i] - 48) }
            return v
        }
        guard let y = num(0, 4), let mo = num(5, 7), let d = num(8, 10), let h = num(11, 13), let mi = num(14, 16),
              let sec = num(17, 19), (1...12).contains(mo), (1...31).contains(d), h < 24, mi < 60, sec < 61 else { return nil }
        var i = 19
        var frac = 0.0
        if i < c.count, c[i] == 46 {
            i += 1
            var scale = 0.1
            while i < c.count, c[i] >= 48, c[i] <= 57 { frac += Double(c[i] - 48) * scale; scale /= 10; i += 1 }
        }
        guard i < c.count else { return nil }
        var offset = 0
        if c[i] == 90 || c[i] == 122 {
            guard i + 1 == c.count else { return nil }
        } else if c[i] == 43 || c[i] == 45 {
            let rest = c.count - i - 1
            guard rest == 5 || rest == 4, let oh = num(i + 1, i + 3) else { return nil }
            let mStart = rest == 5 ? i + 4 : i + 3
            guard rest == 4 || c[i + 3] == 58, let om = num(mStart, mStart + 2), oh < 24, om < 60 else { return nil }
            offset = (oh * 3600 + om * 60) * (c[i] == 43 ? 1 : -1)
        } else { return nil }
        // Days from 1970-01-01 (Howard Hinnant's days_from_civil).
        let yy = mo <= 2 ? y - 1 : y
        let era = (yy >= 0 ? yy : yy - 399) / 400
        let yoe = yy - era * 400
        let doy = (153 * (mo + (mo > 2 ? -3 : 9)) + 2) / 5 + d - 1
        let doe = yoe * 365 + yoe / 4 - yoe / 100 + doy
        let days = era * 146_097 + doe - 719_468
        let seconds = days * 86_400 + h * 3600 + mi * 60 + sec - offset
        return Date(timeIntervalSince1970: Double(seconds) + frac)
    }
}

extension GameEngine {
    /// The link source; nil under tests (they inject a fixture).
    #if GTNW_CORE
    nonisolated(unsafe) static var woprLinkProvider: WOPRLinkProvider? = nil   // a GTNWCore host may plug one in
    #else
    nonisolated(unsafe) static var woprLinkProvider: WOPRLinkProvider? = GameStoreService.isTestOrSmokeRun ? nil : GamesDBWOPRLinkProvider()
    #endif

    /// When a campaign starts or loads, and at each new turn: fetch the link in the background and apply what's due
    /// when it lands (same game only). Never blocks; gives up after `WOPRLinkModel.timeout` seconds. A save from
    /// before the link starts counting from now.
    func requestWOPRLink(provider: WOPRLinkProvider? = GameEngine.woprLinkProvider, timeout: TimeInterval = WOPRLinkModel.timeout,
                         now: Date = Date()) {
        guard let gs = gameState, !gs.gameOver, !spectating else { return }
        if gs.shadow.woprLink.campaignStartedAt == nil { gs.shadow.woprLink.campaignStartedAt = now }
        guard let provider else { return }
        Task { @MainActor [weak self] in
            let result = await withTaskGroup(of: Data?.self) { group -> Data? in
                group.addTask { await provider.latestLink() }
                group.addTask { try? await Task.sleep(nanoseconds: UInt64(timeout * 1_000_000_000)); return nil }
                let first = await group.next() ?? nil
                group.cancelAll()
                return first
            }
            guard let self, let data = result, let current = self.gameState, current === gs, !current.gameOver else { return }
            self.applyWOPRLink(data)
        }
    }

    /// Validate the link and apply the results due this turn. Returns how many were applied.
    @discardableResult
    func applyWOPRLink(_ data: Data) -> Int {
        guard let gs = gameState, let results = WOPRLinkModel.parse(data) else { return 0 }
        let due = WOPRLinkModel.due(results, state: gs.shadow.woprLink, turn: gs.turn)
        guard !due.isEmpty else { return 0 }
        if gs.shadow.woprLink.lastTurn != gs.turn {
            gs.shadow.woprLink.lastTurn = gs.turn
            gs.shadow.woprLink.appliedOnLastTurn = 0
        }
        for r in due { applyWOPRResult(r, in: gs) }
        self.gameState = gs
        return due.count
    }

    private func applyWOPRResult(_ r: WOPRLinkResult, in gs: GameState) {
        gs.shadow.woprLink.applied.insert(r.id)
        gs.shadow.woprLink.appliedOnLastTurn += 1
        let text: String
        switch r.outcome {
        case .win:
            gs.shadow.woprLink.wins += 1
            if gs.defconLevel.rawValue < 5 {
                gs.defconLevel = DefconLevel(rawValue: gs.defconLevel.rawValue + 1) ?? .defcon5
            } else {
                gs.shadow.moveApproval(WOPRLinkModel.calmBonus, because: "a WOPR simulation won")
            }
            text = "WOPR LINK: you beat \(r.opponent) at \(r.title). The Joint Chiefs exhale — DEFCON \(gs.defconLevel.rawValue)."
        case .loss:
            gs.shadow.woprLink.losses += 1
            gs.shadow.moveApproval(WOPRLinkModel.lossCost, because: "a WOPR simulation lost")
            text = "WOPR LINK: lost \(r.title) to \(r.opponent). The press corps has questions."
        case .draw:
            gs.shadow.woprLink.draws += 1
            text = "WOPR LINK: \(r.title) against \(r.opponent) ends in a draw. The only winning move?"
        }
        gs.shadow.post(text, date: gs.currentDate, severity: r.outcome == .loss ? 2 : 1)
        logPlayEvent("wopr_link", detail: [
            "result_id": PlayHistory.text(r.id), "game": PlayHistory.text(r.game), "title": PlayHistory.text(r.title),
            "result": r.outcome.rawValue, "opponent": PlayHistory.text(r.opponent), "turn": gs.turn,
            "game_date": PlayHistory.day(gs.currentDate), "defcon": gs.defconLevel.rawValue,
            "approval": PlayHistory.num(gs.shadow.popularity),
            "wins": gs.shadow.woprLink.wins, "losses": gs.shadow.woprLink.losses, "draws": gs.shadow.woprLink.draws,
        ])
    }
}
