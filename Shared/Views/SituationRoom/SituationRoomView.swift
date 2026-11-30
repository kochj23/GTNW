//
//  SituationRoomView.swift
//  Global Thermal Nuclear War
//
//  The home screen (see Documentation/UI_STRATEGY_2026-10.md): the map in the middle, the seven advisors on the left,
//  the selected country's dossier on the right, the escalation ladder and news ticker along the bottom, and a top bar
//  with the date, popularity / days to election, DEFCON and the world peace level. Works in both skins.
//  Repository: https://github.com/kochj23/GTNW
//

import SwiftUI

struct SituationRoomView: View {
    @EnvironmentObject var gameEngine: GameEngine
    @ObservedObject var gameState: GameState
    @ObservedObject private var themes = ThemeManager.shared

    @State private var selectedCountryID: String?
    @State private var zoom: MapZoom = .world
    @State private var filter: MapFilter = .alignment
    @AppStorage(SubdivisionMapSetting.key) private var showSubdivisions = true   // 3.36.0
    @State private var ladderRung: EscalationRung?
    @State private var briefingRole: String?
    @State private var sheet: SituationSheet?

    enum SituationSheet: String, Identifiable {
        case budget, aid, evaluation, city, warRoom, saves, nameClaim, rename, fleet, resources, congress, govern, manpower, group, coalition, scorecard, offers, treaties, records, peace, tactics, statehood, factbook, tutorial, space, airCampaign, unclaimed
        case powerPlays, homeFront   // 3.36.0
        case holySee   // 3.37.0: Vatican City only
        var id: String { rawValue }
    }

    private var selected: Country? { selectedCountryID.flatMap { gameState.getCountry(id: $0) } }
    /// The selected map outline when it is unclaimed land (3.3.0).
    private var selectedLand: String? { selectedCountryID.flatMap { gameState.unclaimedLandIDs.contains($0) || gameState.preState($0) != nil ? $0 : nil } }

    @State private var compactPanel = 0
    /// First-run tutorial (3.18.15): auto-shown once, reopenable from HELP. A per-device UI flag, not game state.
    @AppStorage("gtnw.tutorialSeen") private var tutorialSeen = false

    var body: some View {
        GeometryReader { geo in
            Group {
                if geo.size.width < FontScale.w(1000) { compactLayout } else { wideLayout }
            }
        }
        .padding(8)
        .background(Theme.isRetro ? EGA.darkGray : Color.clear)
        .background(GTNWColors.spaceBackground.ignoresSafeArea())
        .onAppear {
            if selectedCountryID == nil { selectedCountryID = gameState.playerCountryID }
            if !tutorialSeen { tutorialSeen = true; sheet = .tutorial }   // show once; HELP reopens it
        }
        .sheet(item: $ladderRung) { rung in
            if let target = selected, let player = gameState.getPlayerCountry() {
                ActionLadderSheet(rung: rung, player: player, target: target, gameState: gameState)
                    .environmentObject(gameEngine)
            }
        }
        .sheet(item: $sheet) { s in
            switch s {
            case .budget: BudgetView(gameState: gameState).environmentObject(gameEngine)
            case .aid: AidSheet(gameState: gameState, countryID: selectedCountryID ?? gameState.playerCountryID).environmentObject(gameEngine)
            case .evaluation: WorldEvaluationView(gameState: gameState)
            case .city: CityView(gameState: gameState, countryID: selectedCountryID ?? gameState.playerCountryID)
            case .warRoom: WarRoomView(gameState: gameState).environmentObject(gameEngine)
            case .saves: SaveLoadView().environmentObject(gameEngine)
            case .resources: ResourcesSheet(gameState: gameState)
            case .govern: GovernSheet(gameState: gameState, countryID: selectedCountryID ?? "").environmentObject(gameEngine)
            case .manpower: ManpowerSheet(gameState: gameState).environmentObject(gameEngine)
            case .group: GroupActionSheet(gameState: gameState).environmentObject(gameEngine)
            case .coalition: CoalitionSheet(gameState: gameState, targetID: selectedCountryID ?? "").environmentObject(gameEngine)
            case .scorecard: ScorecardSheet(gameState: gameState)
            case .offers: AcquisitionSheet(gameState: gameState).environmentObject(gameEngine)
            case .treaties: TreatyOffersSheet(gameState: gameState).environmentObject(gameEngine)
            case .records: RecordsSheet(gameState: gameState)
            case .peace: PeaceSheet(gameState: gameState).environmentObject(gameEngine)
            case .statehood: StatehoodSheet(gameState: gameState).environmentObject(gameEngine)
            case .factbook: FactbookSheet(gameState: gameState)
            case .unclaimed: UnclaimedLandsSheet(gameState: gameState, engine: gameEngine) { selectedCountryID = $0; zoom = .country }
            case .tutorial: TutorialSheet()
            case .space: SpaceSheet(gameState: gameState).environmentObject(gameEngine)
            case .airCampaign: AirCampaignSheet(gameState: gameState, targetID: selectedCountryID ?? "").environmentObject(gameEngine)
            case .homeFront: HomeFrontSheet(gameState: gameState).environmentObject(gameEngine)   // 3.36.0
            case .holySee: HolySeeSheet(gameState: gameState).environmentObject(gameEngine)   // 3.37.0
            case .tactics: DirtyTacticsSheet(gameState: gameState, targetID: selectedCountryID).environmentObject(gameEngine)
            case .congress: CongressSheet(gameState: gameState, targetID: selectedCountryID ?? "").environmentObject(gameEngine)
            case .powerPlays: PowerPlaysSheet(gameState: gameState, targetID: selectedCountryID ?? gameState.playerCountryID).environmentObject(gameEngine)
            case .fleet:
                FleetOrderSheet(gameState: gameState, targetID: selectedCountryID ?? "").environmentObject(gameEngine)
            case .nameClaim, .rename:
                TerritoryNameSheet(gameState: gameState, countryID: selectedCountryID ?? "", newlyClaimed: s == .nameClaim)
                    .environmentObject(gameEngine)
            }
        }
        .sheet(item: Binding(get: { briefingRole.map(BriefingRole.init) }, set: { briefingRole = $0?.id })) { role in
            AdvisorBriefingSheet(role: role.id, gameState: gameState, country: selected).environmentObject(gameEngine)
        }
        .sheet(item: $gameEngine.actionResult) { report in
            ActionResultSheet(report: report) { gameEngine.actionResult = nil }
        }
    }

    /// Phones and narrow windows: map on top, then a switchable dossier / advisor panel.
    private var compactLayout: some View {
        VStack(spacing: 6) {
            ScrollView(.horizontal, showsIndicators: false) { SituationTopBar(gameState: gameState, onSheet: { sheet = $0 }) }
            NovaSyncBanner()
            mapControls
            VectorWorldMap(gameState: gameState, selectedCountryID: $selectedCountryID, zoom: $zoom, filter: $filter)
                .frame(minHeight: FontScale.h(220))
            ScaledSegmentedPicker(selection: $compactPanel, options: [(0, "Dossier"), (1, "Advisors")])
            Group {
                if compactPanel == 0 {
                    CountryDossier(gameState: gameState, country: selected, onSheet: { sheet = $0 }, unclaimedID: selectedLand)
                } else {
                    AdvisorRail(gameState: gameState, selected: selected, briefingRole: $briefingRole)
                }
            }
            .frame(maxHeight: .infinity)
            ScrollView(.horizontal, showsIndicators: false) {
                ActionLadder(gameState: gameState, target: selected, onRung: { ladderRung = $0 }).frame(minWidth: FontScale.w(900))
            }
            worldBriefLine
            woprLinkLine
            CommandPromptBar()
            NewsTicker(items: gameState.shadow.ticker)
        }
    }

    private var wideLayout: some View {
        VStack(spacing: 6) {
            SituationTopBar(gameState: gameState, onSheet: { sheet = $0 })
            NovaSyncBanner()
            HStack(alignment: .top, spacing: 6) {
                AdvisorRail(gameState: gameState, selected: selected, briefingRole: $briefingRole)
                    .frame(width: FontScale.w(190))
                VStack(spacing: 4) {
                    mapControls
                    VectorWorldMap(gameState: gameState, selectedCountryID: $selectedCountryID, zoom: $zoom, filter: $filter)
                        .overlay(Rectangle().stroke(Theme.isRetro ? EGA.lightGray : Color.cyan.opacity(0.4), lineWidth: Theme.isRetro ? 3 : 1))
                    MapLegend(filter: filter, showUnclaimed: !gameState.unclaimedLandIDs.isEmpty).frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(6)
                .themedPanel(retroFill: EGA.lightGray)
                CountryDossier(gameState: gameState, country: selected, onSheet: { sheet = $0 }, unclaimedID: selectedLand)
                    .frame(width: FontScale.w(300))
            }
            ActionLadder(gameState: gameState, target: selected, onRung: { ladderRung = $0 })
            worldBriefLine
            woprLinkLine
            CommandPromptBar()
            NewsTicker(items: gameState.shadow.ticker)
        }
    }

    /// 3.29.0: the real world's week in a modern game (only when a brief was applied).
    @ViewBuilder private var worldBriefLine: some View {
        if let b = gameState.shadow.worldBrief {
            Text(verbatim: WorldBriefModel.line(b, in: gameState).uppercased())
                .font(ThemeFont.mono(9, .bold)).foregroundColor(GTNWColors.terminalAmber).lineLimit(1).truncationMode(.tail)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    /// The WOPR link: arcade results that counted in this campaign (only once there is one).
    @ViewBuilder private var woprLinkLine: some View {
        if let line = WOPRLinkModel.line(gameState.shadow.woprLink) {
            Text(verbatim: line.uppercased())
                .font(ThemeFont.mono(9, .bold)).foregroundColor(GTNWColors.terminalGreen).lineLimit(1).truncationMode(.tail)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var mapControls: some View {
        HStack(spacing: 8) {
            // Retro draws these on the light-gray EGA panel: dark text there.
            ScaledSegmentedPicker(selection: $zoom, options: MapZoom.allCases.map { ($0, $0.rawValue) },
                                  textColor: Theme.isRetro ? .black : .primary)
                .fixedSize()
            Text("Filter").font(ThemeFont.mono(12)).foregroundColor(Theme.isRetro ? .black : .primary)
            ScaledMenuPicker(selection: $filter, options: MapFilter.allCases.map { ($0, $0.rawValue) },
                             textColor: Theme.isRetro ? .black : .primary)
                .frame(width: FontScale.of(150))
            Toggle(isOn: $showSubdivisions) { Text("States").foregroundColor(Theme.isRetro ? .black : .primary) }   // 3.36.0
                .toggleStyle(.button)
                .accessibilityHint("Show state and province borders and names on the map")
            Spacer()
            Button { sheet = .warRoom } label: { Label("War Room", systemImage: "shield.lefthalf.filled") }
                .buttonStyle(ThemedButtonStyle(color: GTNWColors.terminalRed))
            Button { sheet = .evaluation } label: { Label("World", systemImage: "globe") }
            Button { sheet = .statehood } label: { Label("Statehood", systemImage: "flag.fill") }
                .buttonStyle(ThemedButtonStyle())
        }
        .font(ThemeFont.mono(11))
    }
}

private struct BriefingRole: Identifiable { let id: String }

// MARK: - Top bar

struct SituationTopBar: View {
    @EnvironmentObject var gameEngine: GameEngine
    @ObservedObject var gameState: GameState
    let onSheet: (SituationRoomView.SituationSheet) -> Void
    /// `.auto` in the app; layout tests measure each half on its own.
    enum Part { case auto, statsOnly, controlsOnly }
    var part: Part = .auto

    var body: some View {
        let eval = WorldEvaluation.evaluate(gameState)
        Group {
            if part == .statsOnly {
                HStack(spacing: 14) { stats(eval) }
            } else if part == .controlsOnly {
                HStack(spacing: 14) { controls }
            } else {
                autoBar(eval)
            }
        }
        .padding(.horizontal, 10).padding(.vertical, 6)
        .themedPanel()
    }

    /// At large text sizes the bar no longer fits one row: wrap the controls onto a second row instead of
    /// pushing the whole Situation Room wider than the window. (A plain function: ViewThatFits needs iOS 16.)
    private func autoBar(_ eval: WorldEvaluation) -> AnyView {
        if #available(macOS 13, iOS 16, *) {
            return AnyView(ViewThatFits(in: .horizontal) {
                HStack(spacing: 14) { stats(eval); Spacer(minLength: 14); controls }
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 14) { stats(eval); Spacer(minLength: 0) }
                    HStack(spacing: 14) { Spacer(minLength: 0); controls }
                }
            })
        }
        return AnyView(HStack(spacing: 14) { stats(eval); Spacer(minLength: 14); controls })
    }

    private func stats(_ eval: WorldEvaluation) -> some View {
        // 3.33.0: one VoiceOver element for the numbers, read as a sentence.
        HStack(spacing: 14) { statItems(eval) }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Status")
            .accessibilityValue(A11y.statusValue(gameState))
    }

    @ViewBuilder private func statItems(_ eval: WorldEvaluation) -> some View {
            VStack(alignment: .leading, spacing: 0) {
                Text(gameState.currentDateLabel.uppercased())
                    .font(ThemeFont.mono(18, .bold))
                    .foregroundColor(Theme.isRetro ? EGA.yellow : GTNWColors.neonCyan)
                Text("\(gameState.turnLength.displayName.uppercased()) \(gameState.turn + 1) · \(gameState.actionsRemaining)/\(gameState.actionsPerTurn) ACTIONS LEFT")
                    .font(ThemeFont.mono(10))
                    .foregroundColor(GTNWColors.terminalGreen)
            }
            divider
            VStack(alignment: .leading, spacing: 0) {
                Text(String(format: "POPULARITY %.0f%%", gameState.shadow.popularity))
                    .font(ThemeFont.mono(13, .bold))
                    .foregroundColor(gameState.shadow.popularity >= 45 ? GTNWColors.terminalGreen : (gameState.shadow.popularity >= 30 ? GTNWColors.terminalAmber : GTNWColors.terminalRed))
                Text(electionLine)
                    .font(ThemeFont.mono(10))
                    .foregroundColor(GTNWColors.neonCyan)
            }
            divider
            Text("\(gameState.defconName) \(gameState.defconLevel.rawValue)")
                .font(ThemeFont.mono(15, .bold))
                .foregroundColor(Theme.isRetro ? EGA.black : .black)
                .padding(.horizontal, 8).padding(.vertical, 3)
                .background(AppSettings.color(for: gameState.defconLevel))
            divider
            VStack(alignment: .leading, spacing: 0) {
                Text(eval.peaceLevel.label.uppercased())
                    .font(ThemeFont.mono(13, .bold))
                    .foregroundColor(MapFilter.rampColor(band: min(6, eval.peaceLevel.rawValue + 1)))
                Text("WORLD PEACE \(Int(eval.peaceIndex))").font(ThemeFont.mono(10)).foregroundColor(GTNWColors.neonCyan)
            }
            if gameState.shadow.impeachmentStage > 0 {
                Text("IMPEACHMENT \(gameState.shadow.impeachmentStage)/3").font(ThemeFont.mono(11, .bold))
                    .foregroundColor(GTNWColors.terminalRed)
            }
            ImpeachmentRiskBadge(gameState: gameState)
            if gameState.playerCountryID == "USA" {   // U.S.-only systems (3.11.0)
                divider
                CongressBadge(gameState: gameState)
            }
    }

    @ViewBuilder private var controls: some View {
            StoreStatusBadge().fixedSize()
            if gameState.shadow.budgetReviewPending {
                Button("BUDGET READY") { onSheet(.budget) }.buttonStyle(ThemedButtonStyle(color: GTNWColors.terminalAmber, prominent: true))
            } else {
                Button("BUDGET") { onSheet(.budget) }.buttonStyle(ThemedButtonStyle())
            }
            if !gameState.heldLands.isEmpty {
                Button("RESOURCES") { onSheet(.resources) }.buttonStyle(ThemedButtonStyle())
            }
            Button("TROOPS \(Int(AttackSizing.freeTroops(gameState)))K") { onSheet(.manpower) }.buttonStyle(ThemedButtonStyle())
            Button("GROUP") { onSheet(.group) }.buttonStyle(ThemedButtonStyle())
            if let offer = gameEngine.openAcquisitions().first {   // 3.13.0: a historical purchase in its window
                Button("OFFER: \(offer.name.uppercased())") { onSheet(.offers) }.buttonStyle(ThemedButtonStyle(color: GTNWColors.terminalGreen, prominent: true))
            } else if !gameState.shadow.landBids.isEmpty {   // 3.29.0: price wars, auctions, offers to sell
                Button("LAND MARKET (\(gameState.shadow.landBids.count))") { onSheet(.offers) }
                    .buttonStyle(ThemedButtonStyle(color: GTNWColors.terminalGreen, prominent: true))
            }
            if let t = gameState.shadow.treatyOffers.first {   // 3.14.0: a nation offers a treaty
                Button("TREATY: \((gameState.getCountry(id: t.from)?.name ?? t.from).uppercased())") { onSheet(.treaties) }
                    .buttonStyle(ThemedButtonStyle(color: GTNWColors.terminalGreen, prominent: true))
            }
            if gameState.shadow.scenarioID != nil {
                Button("SCORECARD") { onSheet(.scorecard) }.buttonStyle(ThemedButtonStyle(color: GTNWColors.terminalAmber))
            }
            Button("PEACE") { onSheet(.peace) }.buttonStyle(ThemedButtonStyle(color: GTNWColors.terminalGreen))   // 3.16.0
            if HolySeeModel.isOffered(gameState) {   // 3.37.0: the Holy See's statecraft (HolySee.swift)
                Button("HOLY SEE") { onSheet(.holySee) }.buttonStyle(ThemedButtonStyle(color: GTNWColors.terminalAmber, prominent: true))
                    .accessibilityLabel("Holy See: mediation, appeals, treaties and humanitarian work")
            }
            Button("TACTICS") { onSheet(.tactics) }.buttonStyle(ThemedButtonStyle(color: GTNWColors.neonPurple))   // 3.17.0: dirty tactics
            Button("HOME FRONT") { onSheet(.homeFront) }.buttonStyle(ThemedButtonStyle(color: GTNWColors.terminalAmber))   // 3.36.0: power plays at home
            Button("RECORDS") { onSheet(.records) }.buttonStyle(ThemedButtonStyle())   // 3.15.0: Hall of Infamy
            Button("UNCLAIMED") { onSheet(.unclaimed) }.buttonStyle(ThemedButtonStyle(color: VectorWorldMap.claimableColor))   // 3.28.1
            Button("FACTBOOK") { onSheet(.factbook) }.buttonStyle(ThemedButtonStyle(color: GTNWColors.neonCyan))   // 3.18.13: reference tab
            if gameState.currentYear >= GameEngine.spaceAgeYear {   // 3.18.16: Space Force (space age from 1957)
                Button("SPACE") { onSheet(.space) }.buttonStyle(ThemedButtonStyle(color: GTNWColors.neonPurple))
            }
            Button("HELP") { onSheet(.tutorial) }.buttonStyle(ThemedButtonStyle())   // 3.18.15: reopen the tutorial
            Button("SAVE / LOAD") { onSheet(.saves) }.buttonStyle(ThemedButtonStyle())
            Button(gameEngine.isProcessingAITurn ? "WORLD RESOLVING…" : "END \(gameState.turnLength.displayName.uppercased())") {
                gameEngine.endTurn()
            }
            .buttonStyle(ThemedButtonStyle(color: GTNWColors.terminalGreen, prominent: true))
            .disabled(gameEngine.isProcessingAITurn || gameState.gameOver)
            .accessibilityHint("Ends the \(gameState.turnLength.displayName.lowercased()); then the other nations move")
    }

    private var divider: some View {
        Rectangle().fill(Theme.isRetro ? EGA.lightGray : Color.cyan.opacity(0.3)).frame(width: 1, height: FontScale.h(30))
    }

    private var electionLine: String {
        guard gameState.shadow.electionsEnabled else { return "ELECTIONS OFF" }
        // 3.21.0: a lame duck counts down to the end; everyone else to the next step of the election calendar.
        if let leave = gameState.shadow.campaign.leaveOfficeOn {
            return "LAME DUCK: \(GameCalendar.days(from: gameState.currentDate, to: leave)) DAYS LEFT"
        }
        if let next = ElectionCycle.next(after: gameState.currentDate) {
            return "\(next.stage.label(year: next.year)) IN \(GameCalendar.days(from: gameState.currentDate, to: next.date)) DAYS"
        }
        let next = GameCalendar.nextElection(after: gameState.currentDate)
        return "\(GameCalendar.days(from: gameState.currentDate, to: next)) DAYS TO ELECTION"
    }
}

// MARK: - Advisor rail

struct AdvisorRail: View {
    @ObservedObject var gameState: GameState
    let selected: Country?
    @Binding var briefingRole: String?
    /// Offscreen snapshots can't render scroll views; they pass false.
    var scrolls = true

    var body: some View {
        Group {
            if scrolls { ScrollView { rail } } else { rail }
        }
        .themedPanel(retroFill: EGA.lightGray)
    }

    private var rail: some View {
            VStack(spacing: 5) {
                Text(Theme.isRetro ? "CABINET" : "ADVISORS")
                    .font(ThemeFont.mono(11, .bold))
                    .foregroundColor(GTNWColors.terminalAmber)
                ForEach(AdviceEngine.roleOrder, id: \.self) { role in
                    let adv = AdviceEngine.advisor(for: role, in: gameState.advisors)
                    let departed = gameState.advisors.last { $0.roleKey == role && !$0.isActive }
                    Button { briefingRole = role } label: {
                        HStack(spacing: 6) {
                            AdvisorPortrait(title: adv?.title ?? AdviceEngine.roleTitle(role), name: adv?.name ?? "Vacant",
                                            size: 38, status: adv == nil ? departed?.status : nil, advisorID: adv?.id)
                            VStack(alignment: .leading, spacing: 1) {
                                // 3.11.0: other nations' cabinets show their own offices.
                                Text((gameState.playerCountryID == "USA" ? AdviceEngine.roleTitle(role) : (adv?.title ?? AdviceEngine.roleTitle(role))).uppercased())
                                    .font(ThemeFont.mono(8, .bold))
                                    .foregroundColor(GTNWColors.neonCyan)
                                    .lineLimit(2)
                                Text(adv?.name ?? "VACANT")
                                    .font(ThemeFont.mono(9))
                                    .foregroundColor(adv == nil ? GTNWColors.terminalRed : (Theme.isRetro ? EGA.white : .white))
                                    .lineLimit(1)
                            }
                            Spacer(minLength: 0)
                        }
                        .padding(4)
                        .themedPanel(accent: GTNWColors.neonCyan, retroFill: EGA.blue)
                    }
                    .buttonStyle(.plain)
                    .help(AdviceEngine.briefing(role: role, country: selected, gameState: gameState))
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("\(AdviceEngine.roleTitle(role)), \(adv?.name ?? "vacant")")
                    .accessibilityHint("Opens the briefing")
                    .accessibilityAddTraits(.isButton)
                }
            }
            .padding(4)
    }
}

struct AdvisorBriefingSheet: View {
    @EnvironmentObject var gameEngine: GameEngine
    @Environment(\.dismiss) private var dismiss
    let role: String
    @ObservedObject var gameState: GameState
    let country: Country?

    var body: some View {
        let adv = AdviceEngine.advisor(for: role, in: gameState.advisors)
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 12) {
                AdvisorPortrait(title: adv?.title ?? AdviceEngine.roleTitle(role), name: adv?.name ?? "Vacant", size: 90, advisorID: adv?.id)
                VStack(alignment: .leading, spacing: 4) {
                    Text((gameState.playerCountryID == "USA" ? AdviceEngine.roleTitle(role) : (adv?.title ?? AdviceEngine.roleTitle(role))).uppercased())
                        .font(ThemeFont.mono(14, .bold)).foregroundColor(GTNWColors.terminalAmber)
                    Text(adv?.name ?? "This post is vacant").font(ThemeFont.mono(12)).foregroundColor(GTNWColors.neonCyan)
                    if let a = adv {
                        Text("Loyalty \(a.loyalty) · Expertise \(a.expertise) · Hawkishness \(a.hawkishness)")
                            .font(ThemeFont.mono(10)).foregroundColor(GTNWColors.terminalGreen)
                    }
                }
            }
            Text(AdviceEngine.briefing(role: role, country: country, gameState: gameState))
                .font(ThemeFont.mono(13))
                .foregroundColor(Theme.isRetro ? EGA.white : .white)
                .fixedSize(horizontal: false, vertical: true)
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .themedPanel()
            let departed = gameState.advisors.filter { $0.roleKey == role && !$0.isActive }
            if !departed.isEmpty {
                Text("FORMER: " + departed.map { "\($0.name) (\(($0.status ?? .active).label.lowercased()))" }.joined(separator: "; "))
                    .font(ThemeFont.mono(10)).foregroundColor(GTNWColors.terminalRed)
            }
            HStack {
                if let a = adv, !a.title.contains("President") {
                    Button("FIRE") {
                        if let i = gameState.advisors.firstIndex(where: { $0.id == a.id }) {
                            gameEngine.departAdvisor(index: i, status: .fired, reason: "\(a.name) has been dismissed as \(a.title).")
                        }
                        dismiss()
                    }
                    .buttonStyle(ThemedButtonStyle(color: GTNWColors.terminalRed))
                }
                Spacer()
                Button("CLOSE") { dismiss() }.buttonStyle(ThemedButtonStyle(prominent: true))
            }
        }
        .padding(16)
        .frame(width: FontScale.w(520))
        .background(Theme.isRetro ? EGA.blue : Color.black)
    }
}

// MARK: - Dossier

struct CountryDossier: View {
    @EnvironmentObject var gameEngine: GameEngine
    @ObservedObject var gameState: GameState
    let country: Country?
    let onSheet: (SituationRoomView.SituationSheet) -> Void
    /// Offscreen snapshots can't render scroll views; they pass false.
    var scrolls = true
    /// Set when the selection is unclaimed land rather than a country (3.3.0).
    var unclaimedID: String? = nil
    /// Expedition size, thousands (3.4.0): troops only; the 5K standard is plenty with no army to face.
    @State private var expedition = AttackSizing.expeditionStandard

    var body: some View {
        Group {
            if scrolls { ScrollView { dossier } } else { dossier }
        }
        .themedPanel(retroFill: EGA.blue)
    }

    /// Land before its modern country (3.13.0): a colony to seize, buy or free; or indigenous land to claim by force.
    private func preStateDossier(_ id: String, _ st: PreStateStatus) -> some View {
        let me = gameState.getPlayerCountry()
        let owner = gameState.getCountry(id: st.era.owner)
        let free = AttackSizing.freeTroops(gameState)
        let tpl = PreStateModel.template(id)
        return VStack(alignment: .leading, spacing: 7) {
            HStack {
                Text(st.era.kind == .colony ? (owner?.flag ?? "🏳") : "🏳").font(.scaled(size: 30))
                VStack(alignment: .leading, spacing: 0) {
                    Text(verbatim: st.label.uppercased()).font(ThemeFont.mono(13, .bold)).foregroundColor(GTNWColors.terminalAmber).lineLimit(2)
                    Text(verbatim: "Today: \(tpl?.name ?? id)").font(ThemeFont.mono(9)).foregroundColor(GTNWColors.neonCyan)
                }
            }
            let island = Islands.byID[id] != nil, empty = Islands.uninhabited(id)
            Text(st.era.kind == .colony ? (island ? "ISLAND" : "COLONY") : (island ? (empty ? "UNINHABITED · UNCLAIMED" : "UNCLAIMED ISLAND") : "PEOPLES NOT MODELLED AS A STATE"))
                .font(ThemeFont.mono(11, .bold)).foregroundColor(.black).padding(.horizontal, 6).padding(.vertical, 2)
                .background(st.era.kind == .colony ? Color(white: 0.85) : VectorWorldMap.claimableColor)
            if st.era.kind == .colony, let owner {
                Text(verbatim: "Held by \(owner.name) since \(st.era.from == 1789 ? "before 1789" : String(st.era.from))"
                     + (st.era.extra >= 9999 ? ". Seizing it means war with \(owner.name)." : "; historically independent or transferred \(st.era.extra)."))
                    .font(ThemeFont.mono(10)).foregroundColor(Theme.isRetro ? EGA.white : .white).fixedSize(horizontal: false, vertical: true)
            } else if empty {
                Text(verbatim: "Nobody lives here and no nation has claimed it. An expedition simply plants the flag: no resistance, and no uprising later, because the only people on it will be ours. Once it is yours, develop it: airstrip, naval station, military base, farms, fishery, radar.")
                    .font(ThemeFont.mono(10)).foregroundColor(Theme.isRetro ? EGA.white : .white).fixedSize(horizontal: false, vertical: true)
            } else {
                Text(verbatim: "Home to its own peoples and rulers, whom the game does not model as a state. They will resist (strength \(st.era.extra)); taking their land brings unrest and, after 1945, condemnation.")
                    .font(ThemeFont.mono(10)).foregroundColor(Theme.isRetro ? EGA.white : .white).fixedSize(horizontal: false, vertical: true)
            }
            HStack(spacing: 6) {
                Text("TROOPS").font(ThemeFont.mono(9)).foregroundColor(GTNWColors.neonCyan)
                Button("−") { expedition = max(1, expedition - 1) }.buttonStyle(ThemedButtonStyle())
                    .accessibilityLabel("Fewer troops").accessibilityValue("\(Int(expedition)) thousand")
                Text("\(Int(expedition))K").font(ThemeFont.mono(11, .bold)).foregroundColor(Theme.isRetro ? EGA.white : .white)
                Button("+") { expedition = min(max(1, free), expedition + 5) }.buttonStyle(ThemedButtonStyle())
                    .accessibilityLabel("More troops").accessibilityValue("\(Int(expedition)) thousand of \(Int(free)) thousand free")
                Text("\(Int(free))K FREE").font(ThemeFont.mono(9)).foregroundColor(GTNWColors.neonCyan)
            }
            if let me {
                let defenders = st.era.kind == .colony ? owner.map(PreStateModel.garrison) ?? 1 : PreStateModel.resistanceTroops(st.era.extra)
                let odds = PreStateModel.seizeOdds(troops: expedition, attackerStrength: me.militaryStrength, defenders: max(0.5, defenders),
                                                   defenderStrength: owner?.militaryStrength ?? 30)
                Button(st.era.kind == .colony ? "SEIZE BY FORCE (\(Int(odds * 100))%)" : empty ? "PLANT THE FLAG" : "TAKE BY FORCE (\(Int(odds * 100))%)") {
                    let ok = st.era.kind == .colony ? gameEngine.seizeColony(id, troops: expedition) : gameEngine.claimIndigenousLand(id, troops: expedition)
                    if ok == true { onSheet(.nameClaim) }
                }
                .buttonStyle(ThemedButtonStyle(color: GTNWColors.terminalRed, prominent: true))
                .disabled(gameState.actionsRemaining == 0 || gameEngine.isProcessingAITurn || gameState.gameOver || expedition > free)
                // 3.28.2: say why rather than a button that does nothing.
                if expedition > free {
                    Text(free < 1 ? "No free troops: every soldier is on a front or a garrison." : "Only \(Int(free))K free: lower the expedition.")
                        .font(ThemeFont.mono(9)).foregroundColor(GTNWColors.terminalAmber)
                }
                if st.era.kind == .colony { colonyDeals(id) }
            }
            if gameState.playerCountryID == "USA" && !NavalModel.isLandlocked(id) && !NavalModel.fleets(in: gameState.currentYear).isEmpty {
                Button("FLEET ORDERS") { onSheet(.fleet) }.buttonStyle(ThemedButtonStyle(color: GTNWColors.neonCyan))
            }
        }
        .padding(8)
    }

    /// 3.28.2: buy a colony or back its independence: a colony of the record or another power's territory.
    @ViewBuilder
    private func colonyDeals(_ id: String) -> some View {
        if let me = gameState.getPlayerCountry(), let col = gameEngine.colonyTarget(id) {
            let owner = col.owner
            let rel = owner.diplomaticRelations[me.id] ?? 0
            let price = PreStateModel.price(id, year: gameState.currentYear, relation: rel)
            let atWar = owner.atWarWith.contains(me.id)
            let sale = PreStateModel.saleOdds(relation: rel, atWar: atWar, historical: false)
            Button(String(format: "OFFER TO BUY: $%.1fB (%d%%)", price, Int(sale * 100))) { if gameEngine.purchaseColony(id) == true { onSheet(.nameClaim) } }
                .buttonStyle(ThemedButtonStyle(color: GTNWColors.terminalGreen))
                .disabled(gameState.actionsRemaining == 0 || sale == 0)
            if sale == 0 { Text("\(owner.name) won't sell while we are at war.").font(ThemeFont.mono(9)).foregroundColor(GTNWColors.terminalAmber) }
            let revolt = PreStateModel.revoltOdds(year: gameState.currentYear, independence: col.independence,
                                                  ownerAtWarWithPlayer: atWar, ownerStability: owner.stability)
            Button("BACK INDEPENDENCE ($2B, \(Int(revolt * 100))%)") { gameEngine.supportIndependence(id) }
                .buttonStyle(ThemedButtonStyle(color: GTNWColors.neonCyan))
                .disabled(gameState.actionsRemaining == 0)
        }
    }

    /// 3.28.2: another power's territory: seize it (war with the owner), buy it, or back its independence.
    @ViewBuilder
    private func foreignTerritoryActions(_ c: Country) -> some View {
        if let me = gameState.getPlayerCountry(), let col = gameEngine.colonyTarget(c.id) {
            let free = AttackSizing.freeTroops(gameState)
            let defenders = PreStateModel.garrison(owner: col.owner)
            let odds = PreStateModel.seizeOdds(troops: expedition, attackerStrength: me.militaryStrength, defenders: max(0.5, defenders),
                                               defenderStrength: col.owner.militaryStrength)
            Text(verbatim: "Held by \(col.owner.name). Seizing it means war with \(col.owner.name).")
                .font(ThemeFont.mono(10)).foregroundColor(Theme.isRetro ? EGA.white : .white).fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 6) {
                Text("TROOPS").font(ThemeFont.mono(9)).foregroundColor(GTNWColors.neonCyan)
                Button("−") { expedition = max(1, expedition - 1) }.buttonStyle(ThemedButtonStyle())
                    .accessibilityLabel("Fewer troops").accessibilityValue("\(Int(expedition)) thousand")
                Text("\(Int(expedition))K").font(ThemeFont.mono(11, .bold)).foregroundColor(Theme.isRetro ? EGA.white : .white)
                Button("+") { expedition = min(max(1, free), expedition + 5) }.buttonStyle(ThemedButtonStyle())
                    .accessibilityLabel("More troops").accessibilityValue("\(Int(expedition)) thousand of \(Int(free)) thousand free")
                Text("\(Int(free))K FREE").font(ThemeFont.mono(9)).foregroundColor(GTNWColors.neonCyan)
            }
            Button("SEIZE BY FORCE (\(Int(odds * 100))%)") { if gameEngine.seizeColony(c.id, troops: expedition) == true { onSheet(.nameClaim) } }
                .buttonStyle(ThemedButtonStyle(color: GTNWColors.terminalRed, prominent: true))
                .disabled(gameState.actionsRemaining == 0 || gameEngine.isProcessingAITurn || gameState.gameOver || expedition > free)
            if expedition > free {
                Text(free < 1 ? "No free troops: every soldier is on a front or a garrison." : "Only \(Int(free))K free: lower the expedition.")
                    .font(ThemeFont.mono(9)).foregroundColor(GTNWColors.terminalAmber)
            }
            colonyDeals(c.id)
        }
    }

    /// 3.28.0: what can be built on one of the President's islands (paid from discretionary funds, no action used).
    private func islandDevelopment(_ c: Country) -> some View {
        let built = gameState.shadow.islandProjects[c.id, default: []]
        return VStack(alignment: .leading, spacing: 4) {
            Text(Islands.uninhabited(c.id) ? "DEVELOP · only our people live here, so it will not revolt" : "DEVELOP")
                .font(ThemeFont.mono(10, .bold)).foregroundColor(GTNWColors.terminalAmber)
            ForEach(IslandProject.allCases) { p in
                if built.contains(p) {
                    Text("✓ \(p.title)").font(ThemeFont.mono(9)).foregroundColor(GTNWColors.terminalGreen)
                } else if gameState.currentYear >= p.from {
                    let problem = gameEngine.islandProjectProblem(p, on: c.id)
                    Button(String(format: "BUILD %@ ($%.1fB)", p.title.uppercased(), p.cost)) { gameEngine.developIsland(c.id, p) }
                        .buttonStyle(ThemedButtonStyle(color: GTNWColors.neonCyan))
                        .disabled(problem != nil)
                        .help(problem ?? p.blurb)
                }
            }
        }
    }

    /// 3.36.0: when the land develops and what it will pay, or plainly that it pays nothing; INVEST brings it closer.
    @ViewBuilder
    private func landDevelopment(_ c: Country) -> some View {
        if let note = LandDevelopment.note(c, in: gameState) {
            VStack(alignment: .leading, spacing: 4) {
                Text(verbatim: note).font(ThemeFont.mono(9)).foregroundColor(GTNWColors.terminalAmber)
                    .fixedSize(horizontal: false, vertical: true)
                if LandDevelopment.canDevelop(c.id, in: gameState) {
                    let cost = LandDevelopment.investCost(c, in: gameState)
                    let problem = LandDevelopment.problem(c.id, in: gameState)
                    Button(String(format: "INVEST ($%.2fB)", cost)) { gameEngine.investFromSheet(c.id) }   // 3.37.0: the command box's order
                        .buttonStyle(ThemedButtonStyle(color: GTNWColors.neonCyan))
                        .disabled(problem != nil)
                        .help(problem ?? "One action: six months of development at once.")
                        .accessibilityLabel(String(format: "Invest %.2f billion dollars in %@", cost, c.name))
                        .accessibilityHint(problem ?? "Uses one action. Brings full output six months closer.")
                }
            }
        }
    }

    /// Unclaimed land (3.3.0): nobody to talk to, nobody to fight. One action sends an expedition to take it.
    private func landDossier(_ id: String) -> some View {
        let land = WorldCountriesDatabase.template(id: id)
        let owner = gameState.getPlayerCountry()
        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("🏳").font(.scaled(size: 30))
                VStack(alignment: .leading, spacing: 0) {
                    Text(verbatim: (land?.name ?? id).uppercased()).font(ThemeFont.mono(13, .bold)).foregroundColor(GTNWColors.terminalAmber).lineLimit(2)
                    Text(verbatim: id == Antarctica.id ? "Antarctica" : (land?.region.rawValue ?? "")).font(ThemeFont.mono(9)).foregroundColor(GTNWColors.neonCyan)
                }
            }
            Text("UNCLAIMED")
                .font(ThemeFont.mono(11, .bold)).foregroundColor(.black)
                .padding(.horizontal, 6).padding(.vertical, 2)
                .background(VectorWorldMap.claimableColor)
            Text("Unclaimed land — no government, no army.")
                .font(ThemeFont.mono(11)).foregroundColor(Theme.isRetro ? EGA.white : .white)
                .fixedSize(horizontal: false, vertical: true)
            if id == Antarctica.id {
                let claims = Antarctica.claims(by: gameState.currentYear)
                Text(verbatim: claims.isEmpty ? "No nation has claimed it yet." : "Overlapping claims, none sovereign: " + claims.joined(separator: ", ") + ".")
                    .font(ThemeFont.mono(9)).foregroundColor(GTNWColors.neonCyan).fixedSize(horizontal: false, vertical: true)
                if let line = Antarctica.statusLine(gameState) {   // 3.36.0: the President's treaty standing
                    Text(verbatim: line)
                        .font(ThemeFont.mono(10, .bold)).foregroundColor(GTNWColors.terminalRed).fixedSize(horizontal: false, vertical: true)
                }
                AntarcticPanel(gameState: gameState)
            }
            Text("An expedition takes it at once as a \(owner.map { $0.id == "USA" ? "U.S." : $0.name } ?? "U.S.") territory. "
                 + "Costs one action and some goodwill abroad: rivals about 5, others about 2, more in a spree or after 1945.")
                .font(ThemeFont.mono(9)).foregroundColor(GTNWColors.neonCyan)
                .fixedSize(horizontal: false, vertical: true)
            let nth = ExpansionModel.takenLastYear(gameState, before: gameState.currentDate) + 1
            let politics = ExpansionModel.politics(year: gameState.currentYear, nth: nth)
            Text(String(format: "Claim #%d this year: approval %+.1f, outrage +%.1f. Yields: %@.", nth, politics.popularity, politics.ruthlessness,
                        ExpansionModel.deposits(for: id, year: gameState.currentYear).map(\.kind.title).joined(separator: ", ")))
                .font(ThemeFont.mono(9)).foregroundColor(GTNWColors.neonCyan).fixedSize(horizontal: false, vertical: true)
            if gameEngine.pressureAfterNextClaim() > ExpansionModel.impeachmentThreshold {
                Text("CHIEF OF STAFF: \u{201C}One more and Congress moves against you at the next poll. Let the country cool off.\u{201D}")
                    .font(ThemeFont.mono(10, .bold)).foregroundColor(GTNWColors.terminalRed).fixedSize(horizontal: false, vertical: true)
            }
            CabinetWarningsView(warnings: gameEngine.advisorWarnings(for: .claim(land: id, troops: expedition)))
            let free = AttackSizing.freeTroops(gameState)
            HStack(spacing: 6) {
                Text("TROOPS").font(ThemeFont.mono(9)).foregroundColor(GTNWColors.neonCyan)
                Button("−") { expedition = max(1, expedition - 1) }.buttonStyle(ThemedButtonStyle())
                    .accessibilityLabel("Fewer troops").accessibilityValue("\(Int(expedition)) thousand")
                Text("\(Int(expedition))K").font(ThemeFont.mono(11, .bold)).foregroundColor(Theme.isRetro ? EGA.white : .white)
                Button("+") { expedition = min(max(1, free), expedition + 1) }.buttonStyle(ThemedButtonStyle())
                    .accessibilityLabel("More troops").accessibilityValue("\(Int(expedition)) thousand of \(Int(free)) thousand free")
                Text("\(Int(free))K FREE").font(ThemeFont.mono(9)).foregroundColor(GTNWColors.neonCyan)
            }
            Button("SEND EXPEDITION") { if gameEngine.claimLand(id, troops: expedition) { onSheet(.nameClaim) } }
                .buttonStyle(ThemedButtonStyle(color: GTNWColors.terminalAmber, prominent: true))
                .disabled(gameState.actionsRemaining == 0 || gameEngine.isProcessingAITurn || gameState.gameOver)
                .accessibilityLabel("Send an expedition to claim \(land?.name ?? id)")
            if gameState.playerCountryID == "USA" && !NavalModel.isLandlocked(id) && !NavalModel.fleets(in: gameState.currentYear).isEmpty {
                Button("FLEET ORDERS") { onSheet(.fleet) }.buttonStyle(ThemedButtonStyle(color: GTNWColors.neonCyan))
            }
        }
        .padding(8)
    }

    /// 3.31.0: outbreaks in this country, and the covert programmes' orders (agents, pathogen, countermeasures).
    @ViewBuilder
    private func covertPrograms(_ c: Country) -> some View {
        ForEach(gameState.shadow.outbreaks.filter { $0.waves[c.id] != nil }) { o in
            Text(verbatim: "OUTBREAK: \(o.name.uppercased()) · WEEK \(Int(o.waves[c.id] ?? 0)) OF \(Int(o.waveWeeks))")
                .font(ThemeFont.mono(9, .bold)).foregroundColor(GTNWColors.terminalRed).fixedSize(horizontal: false, vertical: true)
        }
        if gameState.shadow.agentOps.contains(where: { $0.target == c.id }) {
            Text("UNEXPLAINED UNREST AND ILLNESS REPORTED").font(ThemeFont.mono(9, .bold)).foregroundColor(GTNWColors.terminalAmber)
        }
        if gameState.playerCountryID == "USA" {
            HStack(spacing: 6) {
                if !c.isPlayerControlled && gameState.shadow.agentProgramSince != nil {
                    Menu("COVERT AGENTS") {
                        ForEach(AgentClass.allCases) { a in
                            Section(a.title) {
                                ForEach(AgentVector.allCases) { v in
                                    Button(v.title) { gameEngine.runAgentOperation(target: c.id, agent: a, vector: v) }
                                        .disabled(gameEngine.agentProblem(target: c.id, agent: a, vector: v) != nil)
                                }
                            }
                        }
                    }
                    .fixedSize().help("A covert behavioural-agents operation against \(c.name). Effects fade; exposure does not.")
                }
                if !c.isPlayerControlled && gameState.shadow.pathogenReadySince != nil {
                    Button("RELEASE PATHOGEN") { gameEngine.releasePathogen(target: c.id) }
                        .buttonStyle(ThemedButtonStyle(color: GTNWColors.terminalRed))
                        .disabled(gameEngine.pathogenProblem(target: c.id) != nil)
                        .help("It will not stay in \(c.name).")
                }
                if c.isPlayerControlled && gameState.shadow.countermeasureReady == nil
                    && (gameState.shadow.pathogenReadySince != nil || gameState.shadow.tacticPrograms["engineered_pathogen"] != nil) {
                    Button("COUNTERMEASURES") { gameEngine.startCountermeasure() }
                        .buttonStyle(ThemedButtonStyle(color: GTNWColors.terminalGreen))
                        .disabled(gameState.actionsRemaining == 0)
                        .help("A home countermeasure and vaccine programme: $3B, a year")
                }
            }
        }
    }

    @ViewBuilder
    private var dossier: some View {
            if let c = country {
                let p = c.profile
                let player = gameState.getPlayerCountry()
                let rel = player?.diplomaticRelations[c.id] ?? 0
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text(c.flag).font(.scaled(size: 30))
                        VStack(alignment: .leading, spacing: 0) {
                            Text(c.name.uppercased()).font(ThemeFont.mono(13, .bold)).foregroundColor(GTNWColors.terminalAmber).lineLimit(2)
                            Text("\(c.region.rawValue) · \(p.ideology.rawValue)").font(ThemeFont.mono(9)).foregroundColor(GTNWColors.neonCyan)
                            Text(c.governmentLine.uppercased()).font(ThemeFont.mono(9)).foregroundColor(GTNWColors.neonCyan)
                            if let leader = gameState.shadow.leaderNames[c.id] {   // 3.12.2: the historical leader of the day
                                Text(verbatim: leader).font(ThemeFont.mono(9)).foregroundColor(Theme.isRetro ? EGA.white : .white).lineLimit(2)
                            }
                        }
                        if c.id == gameState.playerCountryID {   // 3.36.0: rename your own country
                            Spacer()
                            Button("RENAME") { onSheet(.rename) }.buttonStyle(ThemedButtonStyle())
                                .accessibilityLabel("Rename \(c.name)")
                        }
                    }
                    if let o = c.territoryOf {
                        HStack {
                            Text(gameState.territoryLabel(c))
                                .font(ThemeFont.mono(11, .bold)).foregroundColor(Theme.isRetro ? EGA.white : .white)
                                .padding(.horizontal, 6).padding(.vertical, 2)
                                .background(Theme.isRetro ? EGA.lightBlue : Color.blue.opacity(0.7))
                            Spacer()
                            if o == gameState.playerCountryID {
                                Button("GOVERN") { onSheet(.govern) }.buttonStyle(ThemedButtonStyle(color: GTNWColors.terminalAmber))
                                Button("RENAME") { onSheet(.rename) }.buttonStyle(ThemedButtonStyle())
                                    .accessibilityLabel("Rename \(c.name)")
                            }
                        }
                        // 3.29.0: what the land yields (Factbook resources, farmland, coast)
                        Text(String(format: "LAND $%.2fB/YR · %@", ExpansionModel.landYield(c, in: gameState),
                                    ExpansionModel.landResources(c.id, year: gameState.currentYear).map(\.rawValue).joined(separator: ", ").uppercased()))
                            .font(ThemeFont.mono(9)).foregroundColor(GTNWColors.terminalGreen).fixedSize(horizontal: false, vertical: true)
                        if o == gameState.playerCountryID { landDevelopment(c) }   // 3.36.0
                        if o == gameState.playerCountryID, Islands.byID[c.id] != nil { islandDevelopment(c) }
                        if o == gameState.playerCountryID, c.id == Antarctica.id { AntarcticPanel(gameState: gameState) }   // 3.36.0
                        if o != gameState.playerCountryID { foreignTerritoryActions(c) }   // 3.28.2
                    }
                    if !c.isPlayerControlled {
                        gauge("RELATIONS", Double(rel + 100) / 200, text: "\(rel)", good: true)
                    }
                    pips("AMBITION", p.ambition, p.ambitionName)
                    pips("ETHIC", p.ethic, p.ethicName)
                    gauge("LEADERSHIP", p.leadership / 100, text: "\(Int(p.leadership))", good: true)
                    gauge("QUALITY OF LIFE", p.qualityOfLife / 100, text: "\(Int(p.qualityOfLife))", good: true)
                    gauge("INFLUENCE", Double(c.powerScore) / 100, text: "\(c.powerScore)", good: true)
                    gauge("UNREST", p.outcry / 100, text: "\(Int(p.outcry))", good: false)
                    if !c.isPlayerControlled {
                        // National Intelligence Estimate (3.18.10): the enemy's forces as a range, not a number —
                        // the band narrows as the era's collection improves.
                        Text("NATIONAL INTELLIGENCE ESTIMATE").font(ThemeFont.mono(10, .bold)).foregroundColor(GTNWColors.terminalAmber).padding(.top, 4)
                        let recon = (gameState.shadow.satellites["recon"] ?? 0) > 0   // 3.18.16: orbital eyes sharpen the estimate
                        let mil = IntelligenceModel.label(trueValue: c.militaryStrength, year: gameState.currentYear, recon: recon)
                        estimateRow("MILITARY", mil.text, mil.tag)
                        if c.nuclearWarheads > 0 && gameState.currentYear >= 1945 {
                            let nuk = IntelligenceModel.label(trueValue: c.nuclearWarheads, year: gameState.currentYear, recon: recon)
                            estimateRow("WARHEADS", nuk.text, nuk.tag)
                        }
                    }
                    Text("WHAT WORRIES THEM").font(ThemeFont.mono(10, .bold)).foregroundColor(GTNWColors.terminalAmber).padding(.top, 4)
                    ForEach(ThreatAnxieties.Kind.allCases) { k in
                        gauge(k.label.uppercased(), p.anxieties[k] / 100, text: "\(Int(p.anxieties[k]))", good: false)
                    }
                    Text(String(format: "AID NEEDED  $%.1fB / yr", p.aidNeed.total)).font(ThemeFont.mono(10, .bold)).foregroundColor(GTNWColors.terminalAmber).padding(.top, 4)
                    ForEach(AidCategory.allCases) { cat in
                        HStack {
                            Text(cat.label).font(ThemeFont.mono(9)).foregroundColor(GTNWColors.neonCyan)
                            Spacer()
                            Text(String(format: "$%.1fB", p.aidNeed[cat])).font(ThemeFont.mono(9)).foregroundColor(GTNWColors.terminalGreen)
                        }
                    }
                    if !c.atWarWith.isEmpty {
                        Text("AT WAR WITH: " + c.atWarWith.compactMap { gameState.getCountry(id: $0)?.name }.sorted().joined(separator: ", "))
                            .font(ThemeFont.mono(9, .bold)).foregroundColor(GTNWColors.terminalRed)
                    }
                    HStack(spacing: 6) {
                        if !c.isPlayerControlled {
                            Button("SEND AID") { onSheet(.aid) }.buttonStyle(ThemedButtonStyle(color: GTNWColors.terminalGreen))
                        }
                        Button("CITY VIEW") { onSheet(.city) }.buttonStyle(ThemedButtonStyle())
                        Button("POWER PLAYS") { onSheet(.powerPlays) }.buttonStyle(ThemedButtonStyle(color: GTNWColors.terminalAmber))   // 3.36.0
                            .help(c.isPlayerControlled ? "National emergency and emergency orders" : "Buy it, strike it, raid it, tariff it")
                        if c.isPlayerControlled && gameState.playerCountryID == "USA" {   // 3.18.18: domestic National Guard
                            Button("NAT'L GUARD") { gameEngine.callNationalGuard() }
                                .buttonStyle(ThemedButtonStyle(color: GTNWColors.terminalAmber))
                                .disabled(gameState.actionsRemaining == 0 || gameState.gameOver)
                                .help("Call out the Guard: disaster relief, or restore order at home")
                        }
                        if !c.isPlayerControlled && c.territoryOf != gameState.playerCountryID {
                            Button("COALITION") { onSheet(.coalition) }.buttonStyle(ThemedButtonStyle(color: GTNWColors.neonCyan))
                                .help("Ask allies to join an operation against \(c.name)")
                        }
                        if !c.isPlayerControlled && c.atWarWith.contains(gameState.playerCountryID) && gameState.currentYear >= 1935 {
                            Button("AIR CAMPAIGN") { onSheet(.airCampaign) }.buttonStyle(ThemedButtonStyle(color: GTNWColors.terminalRed))
                                .help("Strategic bombing of \(c.name)'s industry or cities")   // 3.18.19
                        }
                        if !c.isPlayerControlled && c.territoryOf != gameState.playerCountryID && gameState.playerCountryID == "USA" {
                            Button("CONGRESS") { onSheet(.congress) }.buttonStyle(ThemedButtonStyle(color: GTNWColors.terminalAmber))
                                .help("Ask Congress for a declaration of war or an authorization to use force")
                            Button("FLEET") { onSheet(.fleet) }.buttonStyle(ThemedButtonStyle(color: GTNWColors.neonCyan))
                                .help(NavalModel.isLandlocked(c.id) ? "\(c.name) is landlocked" : "Fleet orders")
                        }
                    }
                    .padding(.top, 4)
                    if let line = gameEngine.intelLine(about: c.id) {   // 3.32.1: the age and reach of what we know
                        Text(verbatim: line).font(ThemeFont.mono(9)).foregroundColor(GTNWColors.neonCyan)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    covertPrograms(c)   // 3.31.0
                    if !c.isPlayerControlled && !c.isTerritory {   // 3.32.0: the reason the United States would give
                        let stated = gameState.shadow.statedCasus[c.id].flatMap(CasusBelli.init(rawValue:))
                        Menu(stated.map { "REASON: \($0.title.uppercased())" } ?? "STATE A REASON FOR WAR") {
                            ForEach(CasusBelli.allCases.filter { $0.available(year: gameState.currentYear) }) { cb in
                                Button(cb.title) { gameEngine.statePlayerCasus(target: c.id, casus: cb) }
                            }
                        }
                        .fixedSize()
                        .help("A reason the era recognises costs less abroad than one nobody believes.")
                    }
                }
                .padding(8)
            } else if let id = unclaimedID, let st = gameState.preState(id) {
                preStateDossier(id, st)
            } else if let id = unclaimedID {
                landDossier(id)
            } else {
                Text("Select a country on the map.").font(ThemeFont.mono(12)).foregroundColor(GTNWColors.neonCyan).padding()
            }
    }

    private func gauge(_ label: String, _ v: Double, text: String, good: Bool) -> some View {
        let clamped = max(0, min(1, v))
        let band = min(6, Int(clamped * 7))
        return VStack(alignment: .leading, spacing: 1) {
            HStack {
                Text(label).font(ThemeFont.mono(9)).foregroundColor(GTNWColors.neonCyan)
                Spacer()
                Text(text).font(ThemeFont.mono(9, .bold)).foregroundColor(Theme.isRetro ? EGA.white : .white)
            }
            GeometryReader { g in
                ZStack(alignment: .leading) {
                    Rectangle().fill(Theme.isRetro ? EGA.black : Color.white.opacity(0.08))
                    Rectangle().fill(MapFilter.rampColor(band: good ? 6 - band : band)).frame(width: g.size.width * clamped)
                }
            }
            .frame(height: FontScale.h(7))
        }
    }

    private func estimateRow(_ label: String, _ value: String, _ tag: String) -> some View {
        HStack {
            Text(label).font(ThemeFont.mono(9)).foregroundColor(GTNWColors.neonCyan)
            Spacer()
            Text(value).font(ThemeFont.mono(10, .bold)).foregroundColor(Theme.isRetro ? EGA.white : .white)
            Text(tag).font(ThemeFont.mono(8)).foregroundColor(tag == "CONFIRMED" ? GTNWColors.terminalGreen : GTNWColors.terminalAmber)
        }
    }

    private func pips(_ label: String, _ value: Int, _ name: String) -> some View {
        HStack(spacing: 3) {
            Text(label).font(ThemeFont.mono(9)).foregroundColor(GTNWColors.neonCyan).frame(width: FontScale.w(70), alignment: .leading)
            ForEach(1...6, id: \.self) { i in
                Rectangle().fill(i <= value ? GTNWColors.terminalAmber : (Theme.isRetro ? EGA.black : Color.white.opacity(0.1)))
                    .frame(width: FontScale.w(10), height: FontScale.h(8))
            }
            Text(name.uppercased()).font(ThemeFont.mono(9, .bold)).foregroundColor(Theme.isRetro ? EGA.white : .white)
        }
    }
}

// MARK: - Action ladder & ticker

struct ActionLadder: View {
    @EnvironmentObject var gameEngine: GameEngine
    @ObservedObject var gameState: GameState
    let target: Country?
    let onRung: (EscalationRung) -> Void

    var body: some View {
        HStack(spacing: 6) {
            Text(target.map { "TARGET: \($0.flag) \($0.name.uppercased())" } ?? "SELECT A TARGET")
                .font(ThemeFont.mono(11, .bold))
                .foregroundColor(GTNWColors.terminalAmber)
                .frame(width: FontScale.w(230), alignment: .leading)
                .lineLimit(1)
            ForEach(EscalationRung.allCases) { rung in
                Button { onRung(rung) } label: {
                    HStack(spacing: 6) {
                        Image(systemName: rung.icon)
                        Text(rung.title.uppercased())
                        if rung != .nuclear { Image(systemName: "chevron.right").font(.scaled(size: 9)) }
                    }
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(ThemedButtonStyle(color: color(rung), prominent: false))
                .accessibilityLabel(rung.title)
                .accessibilityHint(target.map { "Against \($0.name)" } ?? "Select a nation on the map first")
                .disabled(target == nil || target?.isPlayerControlled == true || gameState.actionsRemaining == 0
                          || gameEngine.isProcessingAITurn || gameState.gameOver)
            }
        }
        .padding(6)
        .themedPanel()
    }

    private func color(_ r: EscalationRung) -> Color {
        switch r {
        case .social: return GTNWColors.terminalGreen
        case .economic: return GTNWColors.neonCyan
        case .covert: return GTNWColors.neonPurple
        case .military: return GTNWColors.terminalAmber
        case .nuclear: return GTNWColors.terminalRed
        }
    }
}

struct NewsTicker: View {
    let items: [TickerItem]
    @State private var start = Date()
    @Environment(\.accessibilityReduceMotion) private var systemReduceMotion
    private var reduceMotion: Bool { systemReduceMotion || Motion.override == true }

    var body: some View {
        let recent = Array(items.suffix(8).reversed())
        let line = recent.map { "\(GameCalendar.format($0.date)): \($0.text)" }.joined(separator: "   ◆   ")
        Group {
        if reduceMotion {
            // Reduce Motion: the latest news, still, instead of a crawl.
            Text(recent.first.map { "\(GameCalendar.format($0.date)): \($0.text)" } ?? "NO NEWS")
                .font(ThemeFont.mono(12, .bold))
                .foregroundColor(recent.first.map { $0.severity >= 3 } == true ? GTNWColors.terminalRed : GTNWColors.terminalGreen)
                .lineLimit(1)
        } else {
        TimelineView(.animation(minimumInterval: 1.0 / 30)) { ctx in
            GeometryReader { g in
                let speed = 60.0
                let width = max(g.size.width, CGFloat(line.count) * 7.2 * FontScale.factor)
                let offset = CGFloat(ctx.date.timeIntervalSince(start) * speed).truncatingRemainder(dividingBy: width + g.size.width)
                Text(line.isEmpty ? "NO NEWS" : line)
                    .font(ThemeFont.mono(12, .bold))
                    .foregroundColor(recent.first.map { $0.severity >= 3 } == true ? GTNWColors.terminalRed : GTNWColors.terminalGreen)
                    .fixedSize()
                    .offset(x: g.size.width - offset)
            }
        }
        }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("News")
        .accessibilityValue(line.isEmpty ? "No news" : line)
        .frame(height: FontScale.h(22))
        .clipped()
        .padding(.horizontal, 6)
        .themedPanel(retroFill: EGA.black)
    }
}

// MARK: - Action sheet with advice

struct ActionLadderSheet: View {
    @EnvironmentObject var gameEngine: GameEngine
    @Environment(\.dismiss) private var dismiss
    let rung: EscalationRung
    let player: Country
    let target: Country
    @ObservedObject var gameState: GameState
    @State private var action: PresidentialAction?
    @State private var playingAnimation: String?
    /// The sizing step (3.4.0): set to Standard when an offensive is picked; nil for actions that aren't sized.
    @State private var size: AttackSize?
    /// The warhead for a nuclear strike (3.18.8): the era's default unless the President picks another; nil = not nuclear.
    @State private var warhead: WarheadType?

    private var actions: [PresidentialAction] {
        PresidentialAction.allCases.filter { $0.rung == rung && $0.isAvailable(on: gameState.currentDate, in: gameState) }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Image(systemName: rung.icon)
                Text("\(rung.title.uppercased()) ACTIONS — \(target.flag) \(target.name.uppercased())")
                Spacer()
                Text("\(gameState.actionsRemaining) left this \(gameState.turnLength.displayName.lowercased())")
                    .font(ThemeFont.mono(10))
            }
            .font(ThemeFont.mono(14, .bold))
            .foregroundColor(GTNWColors.terminalAmber)
            HStack(alignment: .top, spacing: 10) {
                ScrollView {
                    VStack(spacing: 4) {
                        ForEach(actions) { a in
                            Button {
                                action = a
                                size = AttackSizing.kinds(for: a).isEmpty ? nil : AttackSizing.standard(a, in: gameState)
                                let y = gameState.currentYear
                                warhead = AttackSizing.kinds(for: a).contains(.warheads)
                                    ? ((a == .tacticalNuke && WarheadType.neutron.available(in: y)) ? .neutron : WarheadType.standard(for: y))
                                    : nil
                            } label: {
                                HStack {
                                    Circle().fill(a.isHostile ? GTNWColors.terminalRed : GTNWColors.terminalGreen).frame(width: FontScale.w(7), height: FontScale.h(7))
                                    Text(a.title(in: gameState)).font(ThemeFont.mono(11, .bold))
                                    Spacer()
                                }
                                .padding(5)
                                .foregroundColor(action == a ? (Theme.isRetro ? EGA.black : .black) : (Theme.isRetro ? EGA.white : .white))
                                .background(action == a ? GTNWColors.terminalAmber : Color.clear)
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(a.title(in: gameState))
                            .accessibilityValue(a.isHostile ? "hostile" : "friendly")
                            .accessibilityAddTraits(action == a ? .isSelected : [])
                        }
                    }
                }
                .frame(width: FontScale.w(240))
                .themedPanel(retroFill: EGA.black)
                VStack(alignment: .leading, spacing: 10) {
                    if let a = action {
                        Text(a.title(in: gameState).uppercased()).font(ThemeFont.mono(13, .bold)).foregroundColor(GTNWColors.neonCyan)
                        Text(a.description(in: gameState)).font(ThemeFont.mono(11)).foregroundColor(GTNWColors.terminalGreen)
                        ArsenalLine(action: a, gameState: gameState, problem: gameEngine.wmdProblem(a))
                        if size != nil {
                            AttackSizingPanel(action: a, size: Binding(get: { size ?? AttackSize() }, set: { size = $0 }),
                                              gameState: gameState, target: target)
                        }
                        let warheadTypes = AttackSizing.kinds(for: a).contains(.warheads)
                            ? WarheadType.allCases.filter { $0.available(in: gameState.currentYear) } : []
                        if warheadTypes.count >= 2 {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("WARHEAD").font(ThemeFont.mono(11, .bold)).foregroundColor(GTNWColors.terminalAmber)
                                HStack(spacing: 6) {
                                    ForEach(warheadTypes) { w in
                                        Button(w.title.uppercased()) { warhead = w }
                                            .buttonStyle(ThemedButtonStyle(color: w == .neutron ? GTNWColors.neonCyan : GTNWColors.terminalRed,
                                                                           prominent: warhead == w))
                                    }
                                }
                                if let w = warhead {
                                    Text(w.tradeoff).font(ThemeFont.mono(9)).foregroundColor(GTNWColors.terminalGreen)
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                            }
                            .padding(8).themedPanel(retroFill: EGA.black)
                        }
                        let advice = AdviceEngine.advise(action: a, player: player, target: target, gameState: gameState)
                        AdvicePanel(advice: advice)
                        let warnings = MajorAction.isMajor(a) ? gameEngine.advisorWarnings(for: .attack(a, target: target.id, size: size)) : []
                        CabinetWarningsView(warnings: warnings)
                        HStack {
                            Button("CANCEL") {
                                gameEngine.declineAdvisedAction(advice: advice, action: a, targetID: target.id)
                                dismiss()
                            }
                            .buttonStyle(ThemedButtonStyle())
                            Spacer()
                            Button(CabinetWarningsView.proceedTitle(warnings, default: "DO IT")) { perform(a, advice: advice) }
                                .buttonStyle(ThemedButtonStyle(color: a.isHostile ? GTNWColors.terminalRed : GTNWColors.terminalGreen, prominent: true))
                                .disabled(gameState.actionsRemaining == 0 || gameEngine.wmdProblem(a) != nil
                                          || (!RegimeCapability.needsAlly(a, in: gameState)   // 3.37.0: an ally's forces
                                              && AttackSizing.kinds(for: a).contains { AttackSizing.available($0, in: gameState) <= 0 }))
                        }
                    } else {
                        Text("Choose an action. The responsible advisor will tell you what they think before you commit.")
                            .font(ThemeFont.mono(11)).foregroundColor(GTNWColors.neonCyan)
                    }
                    Spacer()
                }
                .frame(width: FontScale.w(430))
            }
        }
        .padding(14)
        .frame(width: FontScale.w(720), height: FontScale.h(size == nil ? 560 : 720))
        .background(Theme.isRetro ? EGA.blue : Color.black)
        .overlay {
            if let anim = playingAnimation {
                ZStack {
                    Color.black.opacity(0.9)
                    PackAnimationView(anim) { EmptyView() }.frame(maxWidth: FontScale.w(420), maxHeight: FontScale.h(420))
                }
                .onTapGesture { playingAnimation = nil; dismiss() }
            }
        }
    }

    private func perform(_ a: PresidentialAction, advice: ActionAdvice) {
        gameEngine.performAdvisedAction(a, targetID: target.id, advice: advice, size: size, warhead: warhead)
        let media = ShadowPack.media(forActionCase: String(describing: a))
        if let sound = media.sound { ShadowPack.shared.play(sound) }
        if let anim = media.animation, let clip = ShadowPack.shared.animation(anim) {
            playingAnimation = anim
            DispatchQueue.main.asyncAfter(deadline: .now() + min(clip.duration, 6)) {
                if playingAnimation == anim { playingAnimation = nil; dismiss() }
            }
        } else {
            dismiss()
        }
    }
}
