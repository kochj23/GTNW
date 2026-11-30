//
//  WOPRLinkTests.swift
//  GTNWTests
//
//  The WOPR link: results from the GTNW Chess arcade (play.wopr_link) parsed as untrusted input, counted only after
//  the campaign began, each once, at most two a turn, and applied to DEFCON, approval and the ticker.
//

import XCTest
@testable import GTNW

enum WOPR {
    /// The campaign's wall-clock start in these tests.
    static let start = WOPRLinkModel.parseDate("2026-11-30T12:00:00Z")!

    static func result(_ id: String, _ outcome: String, at time: String, title: String = "Checkers",
                       opponent: String = "AI Hard") -> [String: Any] {
        ["id": id, "game": "checkers", "title": title, "result": outcome, "opponent": opponent, "ended_at": time]
    }

    /// A link with these results (newest first, as Nova writes it).
    static func link(_ results: [[String: Any]]) -> Data {
        // swiftlint:disable:next force_try
        try! JSONSerialization.data(withJSONObject: ["generated": "2026-11-30T18:00:00Z", "player": "default",
                                                     "results": results, "ratings": ["checkers": 1123]])
    }

    @MainActor
    static func game() throws -> (GameEngine, GameState) {
        let (e, gs) = try R329.game(2025)
        gs.shadow.woprLink = WOPRLinkState()
        gs.shadow.woprLink.campaignStartedAt = start
        gs.shadow.popularity = 50
        return (e, gs)
    }
}

struct FixtureLink: WOPRLinkProvider {
    let data: Data
    func latestLink() async -> Data? { data }
}

final class WOPRLinkTests: XCTestCase {

    // MARK: Parsing

    /// Unit: types checked, unknown results and bad dates dropped, text sanitized and cut to 60, ids deduped.
    func testParsingAndSanitizing() throws {
        let long = String(repeating: "x", count: 500)
        let rows: [[String: Any]] = [
            WOPR.result("a", "win", at: "2026-11-30T17:40:12Z", title: "Chess\u{0007} \n\t Match", opponent: long),
            WOPR.result("a", "loss", at: "2026-11-30T17:00:00Z"),                // duplicate id
            WOPR.result("b", "forfeit", at: "2026-11-30T16:00:00Z"),             // unknown result
            WOPR.result("c", "draw", at: "yesterday"),                           // bad date
            ["id": 7, "result": "win", "ended_at": "2026-11-30T15:00:00Z"],      // id not a string
            ["id": "d", "result": "LOSS", "ended_at": "2026-11-30T14:00:00.250+01:00", "title": 3],
        ]
        let parsed = try XCTUnwrap(WOPRLinkModel.parse(WOPR.link(rows)))
        XCTAssertEqual(parsed.map(\.id), ["a", "d"])
        XCTAssertEqual(parsed[0].title, "Chess Match")
        XCTAssertEqual(parsed[0].opponent.count, WOPRLinkModel.maxText)
        XCTAssertEqual(parsed[0].outcome, .win)
        XCTAssertEqual(parsed[1].outcome, .loss)
        XCTAssertEqual(parsed[1].title, "a WOPR simulation", "a non-string title falls back")
        XCTAssertEqual(parsed[1].opponent, "the WOPR")
        XCTAssertEqual(parsed[1].endedAt.timeIntervalSince(WOPRLinkModel.parseDate("2026-11-30T13:00:00Z")!), 0.25, accuracy: 0.001)

        // Dates agree with Foundation's parser.
        let iso = ISO8601DateFormatter()
        for s in ["2026-11-30T17:40:12Z", "1999-12-31T23:59:59Z", "2024-02-29T00:00:00Z", "1970-01-01T00:00:00Z"] {
            XCTAssertEqual(WOPRLinkModel.parseDate(s), iso.date(from: s), s)
        }
        for bad in ["", "2026-13-01T00:00:00Z", "2026-11-30T17:40:12", "2026-11-30T17:40:12Zjunk", "2026-11-30"] {
            XCTAssertNil(WOPRLinkModel.parseDate(bad), bad)
        }

        // Caps and junk.
        let many = (0..<200).map { WOPR.result("r\($0)", "win", at: "2026-11-30T17:00:00Z") }
        XCTAssertEqual(WOPRLinkModel.parse(WOPR.link(many))?.count, WOPRLinkModel.maxResults)
        XCTAssertNil(WOPRLinkModel.parse(Data(count: WOPRLinkModel.maxBytes + 1)))
        XCTAssertNil(WOPRLinkModel.parse(Data("[1,2]".utf8)))
        XCTAssertNil(WOPRLinkModel.parse(Data("{\"results\":\"nope\"}".utf8)))
        XCTAssertNil(WOPRLinkModel.parse(WOPR.link([])))
        XCTAssertNil(GameEngine.woprLinkProvider, "no Games DB under tests")
    }

    /// Unit: the Situation Room line appears only once something counted.
    func testLine() {
        var s = WOPRLinkState()
        XCTAssertNil(WOPRLinkModel.line(s))
        s.wins = 3; s.losses = 1
        XCTAssertEqual(WOPRLinkModel.line(s), "WOPR LINK: 3 wins · 1 loss this campaign")
        s.wins = 1; s.losses = 0; s.draws = 2
        XCTAssertEqual(WOPRLinkModel.line(s), "WOPR LINK: 1 win · 0 losses · 2 draws this campaign")
    }

    // MARK: What counts

    /// Integration: games that ended before the campaign began don't count.
    @MainActor
    func testOnlyResultsAfterTheCampaignStartCount() throws {
        let (e, gs) = try WOPR.game()
        gs.defconLevel = .defcon3
        let data = WOPR.link([WOPR.result("old2", "win", at: "2026-11-30T11:59:59Z"),
                              WOPR.result("old1", "loss", at: "2026-11-29T09:00:00Z")])
        XCTAssertEqual(e.applyWOPRLink(data), 0)
        XCTAssertEqual(gs.defconLevel, .defcon3)
        XCTAssertEqual(gs.shadow.woprLink.total, 0)
        XCTAssertFalse(gs.shadow.ticker.contains { $0.text.hasPrefix("WOPR LINK") })
        // No start recorded (an older save before its first fetch): nothing counts.
        gs.shadow.woprLink.campaignStartedAt = nil
        XCTAssertEqual(e.applyWOPRLink(WOPR.link([WOPR.result("n", "win", at: "2026-11-30T17:00:00Z")])), 0)
    }

    /// Integration: each result id applies once per campaign, across turns and repeated fetches.
    @MainActor
    func testEachResultAppliesOnce() throws {
        let (e, gs) = try WOPR.game()
        let data = WOPR.link([WOPR.result("w1", "loss", at: "2026-11-30T17:00:00Z")])
        XCTAssertEqual(e.applyWOPRLink(data), 1)
        XCTAssertEqual(e.applyWOPRLink(data), 0)
        gs.turn += 1
        XCTAssertEqual(e.applyWOPRLink(data), 0)
        XCTAssertEqual(gs.shadow.woprLink.losses, 1)
        XCTAssertEqual(gs.shadow.woprLink.applied, ["w1"])
        XCTAssertEqual(gs.shadow.popularity, 49, accuracy: 0.001)
    }

    /// Integration: at most two new results a turn, oldest first; the rest land on later turns.
    @MainActor
    func testTwoPerTurnOldestFirst() throws {
        let (e, gs) = try WOPR.game()
        let data = WOPR.link((1...5).reversed().map { WOPR.result("g\($0)", "draw", at: "2026-11-30T1\($0 + 2):30:00Z", title: "Game \($0)") })
        XCTAssertEqual(e.applyWOPRLink(data), 2)
        XCTAssertEqual(gs.shadow.woprLink.applied, ["g1", "g2"])
        XCTAssertEqual(e.applyWOPRLink(data), 0, "the turn's allowance is spent")
        gs.turn += 1
        XCTAssertEqual(e.applyWOPRLink(data), 2)
        XCTAssertEqual(gs.shadow.woprLink.applied, ["g1", "g2", "g3", "g4"])
        gs.turn += 1
        XCTAssertEqual(e.applyWOPRLink(data), 1)
        XCTAssertEqual(gs.shadow.woprLink.draws, 5)
        let order = gs.shadow.ticker.filter { $0.text.hasPrefix("WOPR LINK") }.map(\.text)
        XCTAssertEqual(order.count, 5)
        XCTAssertTrue(order[0].contains("Game 1") && order[4].contains("Game 5"), "\(order)")
    }

    // MARK: Effects

    /// Integration: a win calms DEFCON one step; at DEFCON 5 it bumps approval instead.
    @MainActor
    func testWinCalmsDEFCONOrBumpsApproval() throws {
        let (e, gs) = try WOPR.game()
        gs.defconLevel = .defcon3
        XCTAssertEqual(e.applyWOPRLink(WOPR.link([WOPR.result("w1", "win", at: "2026-11-30T17:00:00Z")])), 1)
        XCTAssertEqual(gs.defconLevel, .defcon4)
        XCTAssertEqual(gs.shadow.popularity, 50, accuracy: 0.001)
        XCTAssertTrue(gs.shadow.ticker.contains { $0.text == "WOPR LINK: you beat AI Hard at Checkers. The Joint Chiefs exhale — DEFCON 4." },
                      "\(gs.shadow.ticker.suffix(3).map(\.text))")

        gs.defconLevel = .defcon5
        gs.turn += 1
        XCTAssertEqual(e.applyWOPRLink(WOPR.link([WOPR.result("w2", "win", at: "2026-11-30T17:10:00Z", title: "Go", opponent: "Joshua")])), 1)
        XCTAssertEqual(gs.defconLevel, .defcon5)
        XCTAssertEqual(gs.shadow.popularity, 52, accuracy: 0.001)
        XCTAssertTrue(gs.shadow.ticker.contains { $0.text.hasPrefix("WOPR LINK: you beat Joshua at Go.") && $0.text.hasSuffix("DEFCON 5.") })
        XCTAssertEqual(gs.shadow.woprLink.wins, 2)
        XCTAssertEqual(WOPRLinkModel.line(gs.shadow.woprLink), "WOPR LINK: 2 wins · 0 losses this campaign")
    }

    /// Integration: a loss costs a point of approval; a draw is ticker only.
    @MainActor
    func testLossAndDraw() throws {
        let (e, gs) = try WOPR.game()
        gs.defconLevel = .defcon3
        XCTAssertEqual(e.applyWOPRLink(WOPR.link([WOPR.result("l1", "loss", at: "2026-11-30T17:00:00Z", title: "Chess")])), 1)
        XCTAssertEqual(gs.shadow.popularity, 49, accuracy: 0.001)
        XCTAssertEqual(gs.defconLevel, .defcon3)
        XCTAssertTrue(gs.shadow.ticker.contains { $0.text == "WOPR LINK: lost Chess to AI Hard. The press corps has questions." })

        gs.turn += 1
        XCTAssertEqual(e.applyWOPRLink(WOPR.link([WOPR.result("d1", "draw", at: "2026-11-30T17:30:00Z")])), 1)
        XCTAssertEqual(gs.shadow.popularity, 49, accuracy: 0.001)
        XCTAssertEqual(gs.defconLevel, .defcon3)
        XCTAssertTrue(gs.shadow.ticker.contains { $0.text.hasPrefix("WOPR LINK: Checkers against AI Hard ends in a draw") })
        XCTAssertEqual(WOPRLinkModel.line(gs.shadow.woprLink), "WOPR LINK: 0 wins · 1 loss · 1 draw this campaign")
    }

    // MARK: Fetching and saves

    /// Integration: the injected provider is fetched in the background and applied when it lands; a game with no
    /// start date gets one (counting from now), so old results don't flood it.
    @MainActor
    func testProviderInjection() async throws {
        let (e, gs) = try WOPR.game()
        e.requestWOPRLink(provider: FixtureLink(data: WOPR.link([WOPR.result("w1", "win", at: "2026-11-30T17:00:00Z")])), timeout: 2)
        for _ in 0..<40 where gs.shadow.woprLink.total == 0 { try await Task.sleep(nanoseconds: 50_000_000) }
        XCTAssertEqual(gs.shadow.woprLink.wins, 1)

        let (e2, gs2) = try WOPR.game()
        gs2.shadow.woprLink.campaignStartedAt = nil
        let now = WOPRLinkModel.parseDate("2026-11-30T18:00:00Z")!
        e2.requestWOPRLink(provider: FixtureLink(data: WOPR.link([WOPR.result("w1", "win", at: "2026-11-30T17:00:00Z")])), timeout: 2, now: now)
        XCTAssertEqual(gs2.shadow.woprLink.campaignStartedAt, now)
        try await Task.sleep(nanoseconds: 300_000_000)
        XCTAssertEqual(gs2.shadow.woprLink.total, 0)
    }

    /// Unit: a new game records its start; under tests no provider runs.
    @MainActor
    func testNewGameRecordsItsStart() throws {
        let before = Date()
        let (_, gs) = try R329.game(2025)
        let start = try XCTUnwrap(gs.shadow.woprLink.campaignStartedAt)
        XCTAssertGreaterThanOrEqual(start.timeIntervalSince1970, before.timeIntervalSince1970 - 1)
        XCTAssertEqual(gs.shadow.woprLink.total, 0)
    }

    /// Retry: the applied ids and start date survive a save; a save from before the link decodes with an empty set.
    @MainActor
    func testSavesKeepTheLinkAndOldSavesLoad() throws {
        let (e, gs) = try WOPR.game()
        XCTAssertEqual(e.applyWOPRLink(WOPR.link([WOPR.result("w1", "win", at: "2026-11-30T17:00:00Z")])), 1)
        let round = try JSONDecoder().decode(ShadowState.self, from: JSONEncoder().encode(gs.shadow))
        XCTAssertEqual(round.woprLink, gs.shadow.woprLink)
        XCTAssertEqual(round.woprLink.applied, ["w1"])
        XCTAssertEqual(round.woprLink.campaignStartedAt, WOPR.start)

        var obj = try XCTUnwrap(JSONSerialization.jsonObject(with: JSONEncoder().encode(gs.shadow)) as? [String: Any])
        obj["woprLink"] = nil
        let old = try JSONDecoder().decode(ShadowState.self, from: JSONSerialization.data(withJSONObject: obj))
        XCTAssertTrue(old.woprLink.applied.isEmpty)
        XCTAssertNil(old.woprLink.campaignStartedAt)
        XCTAssertEqual(old.woprLink.total, 0)

        obj["woprLink"] = ["applied": ["x"], "wins": "lots"]   // partial / malformed: what decodes is kept
        let partial = try JSONDecoder().decode(ShadowState.self, from: JSONSerialization.data(withJSONObject: obj))
        XCTAssertEqual(partial.woprLink.applied, ["x"])
        XCTAssertEqual(partial.woprLink.wins, 0)
    }
}
