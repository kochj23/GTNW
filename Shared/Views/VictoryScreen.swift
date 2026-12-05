//
//  VictoryScreen.swift
//  Global Thermal Nuclear War
//
//  Victory/defeat screen with scoring
//  Created by Jordan Koch on 2025-12-03.
//

import SwiftUI
#if canImport(AppKit)
import AppKit
#endif

struct VictoryScreen: View {
    @ObservedObject var gameState: GameState
    let victoryType: VictoryType?
    let score: GameScore
    @State private var roastVariant = 0
    @State private var roastCopied = false
    let onNewGame: () -> Void
    let onViewLeaderboard: () -> Void

    var body: some View {
        // WOPR secret ending gets its own full-screen experience
        if victoryType == .secretEnding {
            WOPRSecretEndingView(gameState: gameState, score: score, onNewGame: onNewGame)
        } else {
            standardEndScreen
        }
    }

    private var standardEndScreen: some View {
        ZStack {
            // Background
            AppSettings.terminalBackground
                .edgesIgnoringSafeArea(.all)

            // 3.33.1: scrolls. A macOS sheet is only as tall as the window, and the debrief alone can be
            // taller than that; without a ScrollView the header and the end of the debrief were cut off.
            ScrollView {
            VStack(spacing: 30) {

                // Victory/Defeat Header
                if let victory = victoryType {
                    victoryHeader(victory: victory)
                } else {
                    if let ending = gameState.shadow.domesticEnding {
                        DomesticEndingBanner(ending: ending, regime: gameState.shadow.regime).padding(.horizontal, 40)
                    }
                    defeatHeader()
                }

                // Score Display
                scoreDisplay()

                // Statistics
                statsDisplay()

                // 3.40.0: who fired, at whom, and how the fallout climbed to where it ended.
                afterActionDisplay()

                // 3.36.0: the last presidential election, state by state.
                if !gameState.shadow.provinces.lastElection.isEmpty {
                    ElectionStateMap(gameState: gameState).padding(.horizontal, 40)
                }

                // 3.32.3: the counterfactual debrief — what was decided, what almost happened, what was believed.
                debriefDisplay()

                // 3.36.0: after the presidency — the history books, the library, fifty years later, the awards.
                PresidencyEpilogueView(gameState: gameState, victoryType: victoryType)

                // Buttons
                HStack(spacing: 20) {
                    Button(action: onViewLeaderboard) {
                        Text("VIEW LEADERBOARD")
                            .font(.scaled(size: 18, weight: .bold, design: .monospaced))
                            .foregroundColor(.black)
                            .padding()
                            .frame(maxWidth: .infinity)
                            .background(AppSettings.terminalAmber)
                    }

                    Button(action: onNewGame) {
                        Text("PLAY AGAIN")
                            .font(.scaled(size: 18, weight: .bold, design: .monospaced))
                            .foregroundColor(.black)
                            .padding()
                            .frame(maxWidth: .infinity)
                            .background(AppSettings.terminalGreen)
                    }
                }
                .padding(.horizontal, 40)

                // Nova's post-mortem roast
                if !gameState.novaRoast.isEmpty { novaRoastView() }

                // 3.20.0: three epigraphs — sacred, science fiction, military — for how it ended
                VStack(spacing: 6) {
                    ForEach(Quotations.triad(endingTags, seed: "\(gameState.shadow.playSessionID?.uuidString ?? "")\(victoryType?.rawValue ?? "defeat")")) { q in
                        EpigraphView(quote: q, compact: true)
                    }
                }
                .padding(.horizontal, 40)

                // WOPR Quote
                woprQuote()
            }
            .padding(.vertical, 30)
            .frame(maxWidth: .infinity)
            }
        }
        #if os(macOS)
        // A sheet with no size takes its content's narrowest width (about 330 pt): every line wrapped and
        // the headings truncated. Give it a readable one.
        .frame(minWidth: Self.minSheetWidth, idealWidth: 960, minHeight: 640, idealHeight: 860)
        #endif
    }

    static let minSheetWidth: CGFloat = 820

    private func victoryHeader(victory: VictoryType) -> some View {
        VStack(spacing: 15) {
            Text("🏆 VICTORY 🏆")
                .font(.scaled(size: 48, weight: .bold, design: .monospaced))
                .foregroundColor(AppSettings.terminalGreen)

            Text(victory.title(for: gameState).uppercased())
                .font(.scaled(size: 32, weight: .bold, design: .monospaced))
                .foregroundColor(AppSettings.terminalAmber)

            Text(victory.description(for: gameState))
                .font(.scaled(size: 16, design: .monospaced))
                .foregroundColor(AppSettings.terminalGreen)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
        }
        .padding()
        .background(Color.black.opacity(0.7))
        .border(AppSettings.terminalGreen, width: 3)
    }

    private func defeatHeader() -> some View {
        VStack(spacing: 15) {
            Text("💀 GAME OVER 💀")
                .font(.scaled(size: 48, weight: .bold, design: .monospaced))
                .foregroundColor(AppSettings.terminalRed)

            if let player = gameState.getPlayerCountry() {
                if player.isDestroyed {
                    Text("YOUR NATION HAS BEEN DESTROYED")
                        .font(.scaled(size: 24, weight: .bold, design: .monospaced))
                        .foregroundColor(AppSettings.terminalRed)
                }
            }

            Text(gameState.gameOverReason)
                .font(.scaled(size: 16, design: .monospaced))
                .foregroundColor(AppSettings.terminalAmber)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
        }
        .padding()
        .background(Color.black.opacity(0.7))
        .border(AppSettings.terminalRed, width: 3)
    }

    private func scoreDisplay() -> some View {
        VStack(spacing: 10) {
            Text("FINAL SCORE")
                .font(.scaled(size: 24, weight: .bold, design: .monospaced))
                .foregroundColor(AppSettings.terminalAmber)

            Text("\(score.finalScore)")
                .font(.scaled(size: 64, weight: .bold, design: .monospaced))
                .foregroundColor(AppSettings.terminalGreen)

            // Score Breakdown
            VStack(alignment: .leading, spacing: 5) {
                scoreRow("Base Score", value: "+\(score.baseScore)")
                scoreRow("Turns Played", value: "+\(score.turnsPlayed * 5)")
                if score.nuclearVirgin {
                    scoreRow("Nuclear Virgin Bonus", value: "+500", highlight: true)
                }
                if score.casualtyPenalty < 0 {
                    scoreRow("Casualty Penalty", value: "\(score.casualtyPenalty)", isNegative: true)
                }
                scoreRow("Alliance Bonus", value: "+\(score.allianceBonus)")
                scoreRow("Economic Bonus", value: "+\(score.economicBonus)")
                scoreRow("Difficulty Multiplier", value: "×\(String(format: "%.1f", score.difficultyMultiplier))")
            }
            .font(.scaled(size: 14, design: .monospaced))
            .padding()
            .background(Color.black.opacity(0.5))
            .border(AppSettings.terminalGreen, width: 1)
        }
    }

    private func scoreRow(_ label: String, value: String, highlight: Bool = false, isNegative: Bool = false) -> some View {
        HStack {
            Text(label + ":")
                .foregroundColor(AppSettings.terminalAmber)
            Spacer()
            Text(value)
                .foregroundColor(highlight ? .cyan : (isNegative ? AppSettings.terminalRed : AppSettings.terminalGreen))
                .fontWeight(highlight ? .bold : .regular)
        }
    }

    private func statsDisplay() -> some View {
        VStack(spacing: 10) {
            Text("GAME STATISTICS")
                .font(.scaled(size: 20, weight: .bold, design: .monospaced))
                .foregroundColor(AppSettings.terminalAmber)

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                statCard("Turns Played", value: "\(gameState.turn)")
                statCard("Wars Fought", value: "\(gameState.activeWars.count)")
                statCard("Treaties Signed", value: "\(gameState.treaties.count)")
                statCard("Nuclear Strikes", value: "\(gameState.nuclearStrikes.count)")
                statCard("Total Casualties", value: gameState.totalCasualties.formatted())
                statCard("Global Radiation", value: "\(gameState.globalRadiation)")
            }
            .padding()
            .background(Color.black.opacity(0.5))
            .border(AppSettings.terminalGreen, width: 1)
        }
    }

    /// 3.40.0: the after-action report. Two games ended on "Earth is uninhabitable" with nothing to say whose war it was.
    @ViewBuilder private func afterActionDisplay() -> some View {
        if let summary = FalloutWatch.summary(gameState) {
            let rows = FalloutWatch.timeline(gameState)
            VStack(alignment: .leading, spacing: 8) {
                Text("AFTER-ACTION: THE FALLOUT")
                    .font(.scaled(size: 16, weight: .bold, design: .monospaced))
                    .foregroundColor(AppSettings.terminalAmber)
                Text(verbatim: summary)
                    .font(.scaled(size: 12, design: .monospaced))
                    .foregroundColor(.white.opacity(0.85))
                    .fixedSize(horizontal: false, vertical: true)
                FalloutCurve(totals: rows.map(\.total))
                    .frame(height: FontScale.of(110))
                if rows.count > Self.afterActionRows {
                    Text(verbatim: "The last \(Self.afterActionRows) of \(rows.count) strikes:")
                        .font(.scaled(size: 11, design: .monospaced)).foregroundColor(AppSettings.terminalAmber)
                }
                ForEach(rows.suffix(Self.afterActionRows)) { r in
                    HStack(alignment: .firstTextBaseline) {
                        Text(verbatim: "\(r.date)  \(r.mine ? "YOU" : r.attacker) → \(r.target)")
                            .foregroundColor(r.mine ? AppSettings.terminalAmber : AppSettings.terminalGreen)
                        Spacer()
                        Text(verbatim: "\(r.warheads) warhead\(r.warheads == 1 ? "" : "s")  +\(r.radiation)  total \(r.total)")
                            .foregroundColor(r.total > FalloutWatch.limit ? AppSettings.terminalRed : .white.opacity(0.85))
                    }
                    .font(.scaled(size: 11, design: .monospaced))
                    .accessibilityElement(children: .combine)
                }
            }
            .frame(maxWidth: 860, alignment: .leading)
            .padding(.horizontal, 40)
        }
    }

    /// Strikes listed in the after-action report (the curve shows them all).
    static let afterActionRows = 12

    private func statCard(_ label: String, value: String) -> some View {
        VStack(spacing: 5) {
            Text(value)
                .font(.scaled(size: 24, weight: .bold, design: .monospaced))
                .foregroundColor(AppSettings.terminalGreen)
                .lineLimit(1)
                .minimumScaleFactor(0.5)   // "827,855" must not break into "827,85" / "5"
            Text(label)
                .font(.scaled(size: 12, design: .monospaced))
                .foregroundColor(AppSettings.terminalAmber)
        }
        .padding()
        .background(Color.black.opacity(0.3))
        .border(AppSettings.terminalAmber, width: 1)
    }

    /// 3.32.3: the debrief, from what the game recorded.
    @ViewBuilder private func debriefDisplay() -> some View {
        let lines = Debrief.lines(gameState)
        if !lines.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                Text("DEBRIEF")
                    .font(.scaled(size: 16, weight: .bold, design: .monospaced))
                    .foregroundColor(AppSettings.terminalAmber)
                ForEach(lines) { d in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(verbatim: d.title)
                            .font(.scaled(size: 12, weight: .bold, design: .monospaced))
                            .foregroundColor(AppSettings.terminalGreen)
                            .fixedSize(horizontal: false, vertical: true)   // wrap, never "THE CRISIS THAT ALMOST HA…"
                        // One paragraph per entry, with air between them, instead of one run-on block.
                        ForEach(Array(d.body.split(separator: "\n").enumerated()), id: \.offset) { _, entry in
                            Text(verbatim: String(entry))
                                .font(.scaled(size: 11, design: .monospaced))
                                .foregroundColor(.white.opacity(0.85))
                                .fixedSize(horizontal: false, vertical: true)
                                .padding(.bottom, 4)
                        }
                    }
                }
            }
            .frame(maxWidth: 860, alignment: .leading)
            .padding(.horizontal, 40)
        }
    }

    private func novaRoastView() -> some View {
        VStack(spacing: 6) {
            Text("NOVA'S VERDICT")
                .font(.scaled(size: 14, weight: .bold, design: .monospaced))
                .foregroundColor(AppSettings.terminalAmber)
            // Tap the verdict to copy it; "ANOTHER" asks Nova for a fresh take (cycles the roast pool).
            Text(gameState.novaRoast)
                .font(.scaled(size: 16, design: .monospaced))
                .foregroundColor(AppSettings.terminalGreen)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .onTapGesture { copyRoast() }
            HStack(spacing: 16) {
                Button(roastCopied ? "COPIED \u{2713}" : "COPY") { copyRoast() }
                Button("ANOTHER \u{27F3}") {
                    roastVariant += 1
                    roastCopied = false
                    gameState.novaRoast = NovaCommentary.roastTemplate(gs: gameState, score: score, victory: victoryType, variant: roastVariant)
                }
            }
            .font(.scaled(size: 11, weight: .bold, design: .monospaced))
            .foregroundColor(AppSettings.terminalAmber)
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 40)
    }

    private func copyRoast() {
        #if canImport(AppKit)
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(gameState.novaRoast, forType: .string)
        #endif
        roastCopied = true
    }

    /// What the closing epigraphs are about.
    private var endingTags: Set<QuoteTag> {
        switch victoryType {
        case .peaceMaker?, .nobelPeace?, .secretEnding?: return [.peace, .victory, .nuclear]
        case .diplomaticVictory?, .allianceLeader?, .honestBroker?: return [.diplomacy, .alliance, .victory]   // 3.37.0: Honest Broker
        case .economicVictory?, .prosperity?: return [.economy, .peace]
        case .servedFullTerm?: return [.election, .leadership, .peace]
        case .manifestDestiny?, .sunNeverSets?, .everyRock?: return [.power, .victory, .economy]   // 3.29.0
        case .supremacy?, .survival?: return [.nuclear, .victory, .power]
        case .pyrrhicVictory?: return [.victory, .apocalypse, .defeat]
        case nil where [.lostElection, .termLimited, .retired, .deniedRenomination].contains(gameState.shadow.domesticEnding):
            return [.election, .leadership, .power]
        case nil: return (gameState.getPlayerCountry()?.isDestroyed ?? false) ? [.apocalypse, .nuclear, .defeat] : [.defeat, .power, .coup]
        }
    }

    private func woprQuote() -> some View {
        VStack(spacing: 10) {
            if victoryType == .peaceMaker {
                Text("\"A STRANGE GAME.\"")
                    .font(.scaled(size: 24, design: .monospaced))
                    .foregroundColor(AppSettings.terminalGreen)

                Text("\"THE ONLY WINNING MOVE IS NOT TO PLAY.\"")
                    .font(.scaled(size: 24, design: .monospaced))
                    .foregroundColor(AppSettings.terminalGreen)

                Text("- WOPR")
                    .font(.scaled(size: 18, design: .monospaced))
                    .foregroundColor(AppSettings.terminalAmber)
            } else if victoryType != nil {
                Text("\"SHALL WE PLAY ANOTHER GAME?\"")
                    .font(.scaled(size: 20, design: .monospaced))
                    .foregroundColor(AppSettings.terminalGreen)

                Text("- WOPR")
                    .font(.scaled(size: 16, design: .monospaced))
                    .foregroundColor(AppSettings.terminalAmber)
            } else {
                Text("\"WOULD YOU LIKE TO TRY AGAIN?\"")
                    .font(.scaled(size: 20, design: .monospaced))
                    .foregroundColor(AppSettings.terminalRed)

                Text("- WOPR")
                    .font(.scaled(size: 16, design: .monospaced))
                    .foregroundColor(AppSettings.terminalAmber)
            }
        }
        .padding()
    }
}  // end VictoryScreen

// MARK: - WOPR Secret Ending View

/// Full-screen animated WOPR sequence shown when the player achieves the secret ending
/// by reaching turn 50+ without any wars or nuclear launches.
struct WOPRSecretEndingView: View {
    let gameState: GameState
    let score: GameScore
    let onNewGame: () -> Void

    @State private var currentLine = 0
    @State private var displayedLines: [String] = []
    @State private var showFinalMessage = false
    @State private var showScore = false
    @State private var cursorVisible = true

    // WOPR's war scenario simulation — it runs every possible scenario and finds no winner
    private let woprSequence: [(text: String, delay: Double, color: String)] = [
        ("GREETINGS, PROFESSOR FALKEN.", 0.5, "green"),
        ("", 0.3, "green"),
        ("SHALL WE PLAY A GAME?", 0.8, "green"),
        ("", 0.3, "green"),
        ("HOW ABOUT GLOBAL THERMONUCLEAR WAR?", 1.0, "amber"),
        ("", 0.5, "green"),
        ("RUNNING SCENARIOS...", 0.3, "green"),
        ("", 0.2, "green"),
        ("SCENARIO 1: US FIRST STRIKE", 0.15, "red"),
        ("  >> SOVIET COUNTERLAUNCH... CASUALTIES: 2.1 BILLION", 0.15, "red"),
        ("  >> WINNER: NONE", 0.2, "amber"),
        ("", 0.1, "green"),
        ("SCENARIO 2: SOVIET FIRST STRIKE", 0.15, "red"),
        ("  >> US COUNTERLAUNCH... CASUALTIES: 1.9 BILLION", 0.15, "red"),
        ("  >> WINNER: NONE", 0.2, "amber"),
        ("", 0.1, "green"),
        ("SCENARIO 3: ESCALATING CONVENTIONAL WAR", 0.15, "red"),
        ("  >> TACTICAL NUCLEAR USE... ESCALATION TO STRATEGIC...", 0.15, "red"),
        ("  >> CASUALTIES: 3.4 BILLION", 0.15, "red"),
        ("  >> WINNER: NONE", 0.2, "amber"),
        ("", 0.1, "green"),
        ("SCENARIO 4: DIPLOMATIC BREAKDOWN", 0.15, "red"),
        ("  >> MISCALCULATION... ACCIDENTAL LAUNCH...", 0.15, "red"),
        ("  >> CASUALTIES: 4.2 BILLION", 0.15, "red"),
        ("  >> WINNER: NONE", 0.2, "amber"),
        ("", 0.1, "green"),
        ("SCENARIO 5: PROXY WAR ESCALATION", 0.15, "red"),
        ("  >> SUPERPOWER INTERVENTION... NUCLEAR EXCHANGE...", 0.15, "red"),
        ("  >> WINNER: NONE", 0.2, "amber"),
        ("", 0.2, "green"),
        ("RUNNING 2,000 MORE SCENARIOS...", 0.5, "green"),
        ("", 0.3, "green"),
        ("ANALYZING OUTCOMES...", 0.8, "green"),
        ("", 0.5, "green"),
        ("TOTAL SCENARIOS SIMULATED: 2,005", 0.3, "green"),
        ("SCENARIOS WITH A WINNER: 0", 0.5, "amber"),
        ("", 0.5, "green"),
        ("A STRANGE GAME.", 1.2, "green"),
        ("", 0.4, "green"),
        ("THE ONLY WINNING MOVE IS NOT TO PLAY.", 1.5, "green"),
    ]

    var body: some View {
        ZStack {
            Color.black.edgesIgnoringSafeArea(.all)

            VStack(alignment: .leading, spacing: 0) {
                // WOPR header
                HStack {
                    Text("W O P R")
                        .font(.scaled(size: 32, weight: .bold, design: .monospaced))
                        .foregroundColor(AppSettings.terminalGreen)
                    Text("— WAR OPERATION PLAN RESPONSE")
                        .font(.scaled(size: 14, design: .monospaced))
                        .foregroundColor(AppSettings.terminalGreen.opacity(0.6))
                    Spacer()
                    Text("\(gameState.currentDateLabel.uppercased()) | \(gameState.defconName) \(gameState.defconLevel.rawValue)")
                        .font(.scaled(size: 12, design: .monospaced))
                        .foregroundColor(AppSettings.terminalAmber)
                }
                .padding()
                .background(AppSettings.terminalGreen.opacity(0.1))
                .border(AppSettings.terminalGreen, width: 1)
                .padding(.bottom, 20)

                // Scrolling terminal output
                ScrollViewReader { proxy in
                    ScrollView {
                        VStack(alignment: .leading, spacing: 4) {
                            ForEach(Array(displayedLines.enumerated()), id: \.offset) { idx, line in
                                Text(line)
                                    .font(.scaled(size: 16, design: .monospaced))
                                    .foregroundColor(lineColor(for: idx))
                                    .id(idx)
                            }

                            // Cursor
                            if !showFinalMessage && cursorVisible {
                                Text("_")
                                    .font(.scaled(size: 16, design: .monospaced))
                                    .foregroundColor(AppSettings.terminalGreen)
                            }
                        }
                        .padding(.horizontal, 20)
                    }
                    .onChange(of: displayedLines.count) { _ in
                        withAnimation(Motion.allow(.default)) {
                            proxy.scrollTo(displayedLines.count - 1, anchor: .bottom)
                        }
                    }
                }
                .frame(maxHeight: .infinity)

                // Final message and score — appear after sequence completes
                if showFinalMessage {
                    Divider().background(AppSettings.terminalGreen)

                    VStack(spacing: 16) {
                        Text("HOW ABOUT A NICE GAME OF CHESS?")
                            .font(.scaled(size: 20, weight: .bold, design: .monospaced))
                            .foregroundColor(AppSettings.terminalGreen)

                        if showScore {
                            HStack(spacing: 40) {
                                VStack(spacing: 4) {
                                    Text("TURNS SURVIVED")
                                        .font(.scaled(size: 12, design: .monospaced))
                                        .foregroundColor(AppSettings.terminalAmber)
                                    Text("\(gameState.turn)")
                                        .font(.scaled(size: 36, weight: .bold, design: .monospaced))
                                        .foregroundColor(AppSettings.terminalGreen)
                                }
                                VStack(spacing: 4) {
                                    Text("WARS STARTED")
                                        .font(.scaled(size: 12, design: .monospaced))
                                        .foregroundColor(AppSettings.terminalAmber)
                                    Text("0")
                                        .font(.scaled(size: 36, weight: .bold, design: .monospaced))
                                        .foregroundColor(AppSettings.terminalGreen)
                                }
                                VStack(spacing: 4) {
                                    Text("NUKES LAUNCHED")
                                        .font(.scaled(size: 12, design: .monospaced))
                                        .foregroundColor(AppSettings.terminalAmber)
                                    Text("0")
                                        .font(.scaled(size: 36, weight: .bold, design: .monospaced))
                                        .foregroundColor(AppSettings.terminalGreen)
                                }
                                VStack(spacing: 4) {
                                    Text("FINAL SCORE")
                                        .font(.scaled(size: 12, design: .monospaced))
                                        .foregroundColor(AppSettings.terminalAmber)
                                    Text("\(score.finalScore)")
                                        .font(.scaled(size: 36, weight: .bold, design: .monospaced))
                                        .foregroundColor(AppSettings.terminalAmber)
                                }
                            }
                            .padding()
                            .background(Color.black.opacity(0.5))
                            .border(AppSettings.terminalGreen, width: 1)

                            Button(action: onNewGame) {
                                Text("PLAY AGAIN")
                                    .font(.scaled(size: 20, weight: .bold, design: .monospaced))
                                    .foregroundColor(.black)
                                    .padding(.horizontal, 40)
                                    .padding(.vertical, 12)
                                    .background(AppSettings.terminalGreen)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding()
                    .frame(maxWidth: .infinity)
                }
            }
        }
        .onAppear {
            startWOPRSequence()
            startCursorBlink()
        }
    }

    private func lineColor(for index: Int) -> Color {
        guard index < woprSequence.count else { return AppSettings.terminalGreen }
        switch woprSequence[index].color {
        case "red":   return AppSettings.terminalRed
        case "amber": return AppSettings.terminalAmber
        default:      return AppSettings.terminalGreen
        }
    }

    private func startCursorBlink() {
        Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { timer in
            cursorVisible.toggle()
            if showFinalMessage { timer.invalidate() }
        }
    }

    private func startWOPRSequence() {
        var cumulativeDelay = 0.3

        for (index, entry) in woprSequence.enumerated() {
            cumulativeDelay += entry.delay
            let capturedDelay = cumulativeDelay
            let capturedIndex = index

            DispatchQueue.main.asyncAfter(deadline: .now() + capturedDelay) {
                displayedLines.append(entry.text)
                currentLine = capturedIndex

                // Final line triggers the reveal
                if capturedIndex == woprSequence.count - 1 {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                        showFinalMessage = true
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
                            showScore = true
                        }
                    }
                }
            }
        }
    }
}

#Preview {
    let gameState = GameState(playerCountryID: "USA")
    let score = GameScore.calculate(from: gameState, victoryType: .peaceMaker)

    VictoryScreen(
        gameState: gameState,
        victoryType: .peaceMaker,
        score: score,
        onNewGame: {},
        onViewLeaderboard: {}
    )
}

/// 3.40.0: fallout from strikes, strike by strike, against the line past which the game is lost.
struct FalloutCurve: View {
    let totals: [Int]

    /// The top of the chart: the line, or the total where it went past it.
    private var top: Double { Double(max(totals.last ?? 0, FalloutWatch.limit)) * 1.1 }

    private func curve(in size: CGSize) -> Path {
        var p = Path()
        let dx = size.width / CGFloat(max(totals.count, 1))
        p.move(to: CGPoint(x: 0, y: size.height))
        for (i, t) in totals.enumerated() {
            let y = size.height * (1 - CGFloat(Double(t) / top))
            p.addLine(to: CGPoint(x: CGFloat(i) * dx, y: y))        // the strike
            p.addLine(to: CGPoint(x: CGFloat(i + 1) * dx, y: y))    // until the next one
        }
        return p
    }

    var body: some View {
        GeometryReader { g in
            let limitY = g.size.height * (1 - CGFloat(Double(FalloutWatch.limit) / top))
            ZStack(alignment: .topLeading) {
                Path { p in p.move(to: CGPoint(x: 0, y: limitY)); p.addLine(to: CGPoint(x: g.size.width, y: limitY)) }
                    .stroke(AppSettings.terminalAmber, style: StrokeStyle(lineWidth: 1, dash: [4, 4]))
                curve(in: g.size).stroke(AppSettings.terminalRed, lineWidth: 2)
                Text(verbatim: "\(FalloutWatch.limit): uninhabitable")
                    .font(.scaled(size: 10, design: .monospaced)).foregroundColor(AppSettings.terminalAmber)
                    .offset(x: 4, y: max(0, limitY - FontScale.of(14)))
            }
        }
        .background(Color.black.opacity(0.4))
        .border(AppSettings.terminalGreen.opacity(0.5), width: 1)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Fallout from \(totals.count) strikes rose to \(totals.last ?? 0); the limit is \(FalloutWatch.limit)")
    }
}
