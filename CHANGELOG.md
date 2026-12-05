# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [3.40.0] - 2026-12-04 — Whose war

Found in play (USA, twice): the game ended on "Earth is uninhabitable" for a President who had only signed alliances.
Other nations' nuclear strikes had pushed global fallout past 500, and nothing on screen said so, before or after.

### Added
- **The fallout gauge.** Under the tab bar on every screen: global fallout against the 500 line, ELEVATED from half
  way and CRITICAL from four fifths. The rule itself is unchanged.
- **The after-action report.** The end screen says who fired at whom, when, and how the fallout climbed, with a
  curve against the line and whether any of the strikes were yours.
- **Mediation.** Any President can offer to mediate a war between two other nations: "mediate between India and
  Pakistan", "mediate India" (its most dangerous war), the chief of staff, or Mediate Conflict on the menu. Both
  sides must accept; each one's odds come from its relations with you. It costs an action either way.
- **The chief of staff speaks first.** When the turn moves on and a war between other nations has the bomb in it,
  or the fallout has crossed a line or climbed by 50, he says so once, with the order that would step in. The
  warning also shows beside the gauge until you open the conversation.

### Fixed
- **Mediate Conflict did nothing.** It was on the menu and ended no war.
- **"Getting to the office" for eight minutes.** A message sent while the model loads now waits 30 seconds, then
  says the model is still loading and that plain orders work without it.
- **The debrief credited other nations' land claims to the President.** "Antarctica was taken" appeared among the
  decisions of a President who never went (the third place the 3.39.1 bug lived).

## [3.39.2] - 2026-12-04 — Not in JSON

Found in play (USA, 1935): "Propose Peace Treaties with all countries in the Americas." came back as
`{"steps":[{"verb":"peace","targets":["the Americas"]}]}`, and so did "execute".

### Fixed
- **The chief of staff answered in JSON.** The model sometimes writes `propose_orders`' arguments as its reply
  instead of calling the tool. That reply is now run as the call it meant, so the order arrives on a card. A JSON
  object that is not an order is never shown; the model is asked again in plain words.

## [3.39.1] - 2026-12-04 — Whose flag

Found in play (USA, 2025–2028): Italy claimed Antarctica in June 2026 and the record of the presidency said
"It planted a flag on Antarctica." of a President who only signed alliances and trade deals.

### Fixed
- **Another nation's Antarctic claim was credited to the President.** The record (and the career's count of
  Antarctica games) asked whether anyone had claimed the continent. It now asks who holds it.

## [3.39.0] - 2026-12-03 — The chief of staff listens

Found in play (Japan, 1809): "Start an alliance with all of South America" came back as the model's own reasoning,
then as "Alliance with South America proposed. Ready for your EXECUTE." with no card, and typing EXECUTE did nothing.

### Fixed
- **The model's reasoning was shown as the reply.** Ollama was asked with `think: false`; a thinking model (qwen3)
  reasons anyway and wrote it into the answer, and the 900-token cap often ran out before it ever called
  `propose_orders`. The request now asks for thinking (the reasoning goes to its own channel, which is never read),
  the cap is 2,400, a model with no thinking channel is asked without one, inline think tags are stripped, and a reply
  that is still the model thinking out loud (or cut off mid-thought) is sent back once and never shown. The panel no
  longer streams the model's unfinished words: it shows what the chief is doing.
- **A card that wasn't there.** The chief may not report an order as proposed, ready or on a card unless
  `propose_orders` returned one. A reply that does is sent back once with the order still owed; if the model still
  has no card, the President is told so plainly. An order the game refuses comes back with the game's own reason.
- **South America in the 1800s.** A region with no independent nation that year used to return "No nation in South
  America can take that order", which the model then guessed about. It now says who holds the land and what works
  instead (deal with the owners, "liberate South America", "claim South America"), from the board, with no model.
- **Europe gave you Andorra and Austria.** A region's nations were alphabetical, so a turn's two actions went to the
  first two names. They are now strongest first.
- **Nations known by another name stopped a whole plan.** In a chat order, "Germany" in 1809 (the German
  Confederation) asked a question back for each such name; the name now goes on the card with a note.
- The Settings scene read the Keychain in a view initializer at launch, on the main thread before the first window.
  It is read when the Games DB tab appears. (Under an ad-hoc build this stopped the launch on a permission dialog.)
- Test-host detection at launch: XCTest's injection library clears its environment before the first scene is built,
  so launch code did not know it was under test.

### Added
- **Regions, parts of regions and groups as targets**, in the command box and the chief of staff: the seven regions
  in any phrasing ("all of the nations of South America", "every European country"), Scandinavia, the Balkans, the
  Baltics, Benelux, Iberia, the British Isles, Central America, the Caribbean, Southeast, East, South and Central
  Asia, North Africa, the Gulf states, Latin America, the Americas, the world ("everyone"), and my allies, my
  enemies, the nuclear powers, the great powers, the hostile powers, the friendly powers.
- **Lists of nations**: "sanction Iran and Iraq", "ally with France Spain and Italy" (up to 12 targets, was 4).
- **Carry-over**: orders a turn's actions did not reach come back on a card when the turn ends, or on "continue".
- **The go-ahead in words**: EXECUTE, "do it", "yes", "go ahead", "make it so" run the card on the table (a nuclear
  card arms first, launches on the second); CANCEL, "never mind" drop it; "yes" answers a one-choice question card.
- **More ways to say it**: "start an alliance with", "become allies with", "propose becoming an ally with", "declare
  war with", "take over", "conquer", "seize", "annex", and an order inside a sentence.
- **Three tools** for the model: `region`, `rankings`, `briefing`. "brief me" answers from the board with no model.
- **Chips** above the input: BRIEF ME, THREATS, ALLIES, WARS, RANKINGS, ADVICE, END TURN. "end turn" ends the turn.
- The chat benchmark gained the conversations above, and checks every turn for shown reasoning and phantom cards.

## [3.38.0] - 2026-11-30 — The WOPR link

### Added
- **The WOPR link.** Results from GTNW Chess's "Board Games" arcade (the WOPR) now count in a campaign (private
  edition). The game reads `play.wopr_link` from the Games DB in the background when a campaign starts or loads and at
  each new turn. It never blocks a turn, times out after 4 seconds, and treats any failure as nothing. Only games that
  ended after the campaign's wall-clock start count, each once (applied ids are kept with the save; older saves load
  with none), at most two a turn, oldest first. A win moves DEFCON one step toward 5 (+2 approval if already at 5); a
  loss costs 1 point of approval; a draw is a ticker item. Each result posts a WOPR LINK ticker line, the Situation
  Room shows the campaign's tally, and a `wopr_link` play event is logged for Nova's reviews. The link is validated
  and sanitized as untrusted input (types checked, at most 50 results, text cut to 60 characters).

## [3.37.0] - 2026-11-25 — Every head of state

### Added
- **The Holy See's statecraft.** Leading Vatican City now brings a HOLY SEE sheet (top bar, Vatican City only) with
  sixteen actions drawn from what the Holy See has actually done as a state in the last hundred years, each one action
  with odds from the nations' relations with the Holy See, a cooldown, a visible result and a one-sentence precedent:
  mediate a dispute (both sides must accept; a treaty signed at the Vatican keeps them from war for five years;
  Beagle Channel, 1978-84), host peace talks for a ceasefire (2025), a secret back channel with a prisoner release
  (US-Cuba, 2014), an appeal for peace at DEFCON 2 or 1 that eases it (Vatican Radio, 1962), envoys to both capitals
  that delay or avert a war (2003), a teaching document on nuclear disarmament, the environment, workers and the poor,
  or peace that shifts world opinion and nations' willingness for two years, ratifying an arms-control treaty (the
  NPT, CTBT, chemical weapons, mines, cluster munitions, the nuclear prohibition treaty, each from its year) and
  pressing others to join, tracing prisoners and the missing (1939-47), sheltering refugees on extraterritorial
  properties, prisoner exchanges and the return of children (Ukraine, 2022-), pastoral visits (civil society;
  peaceful pressure for reform under an authoritarian government; visiting both sides of a war argues for peace), an
  interfaith gathering for peace with a day of truce (Assisi, 1986; every faith takes part as an equal), a debt relief
  campaign (Jubilee 2000), diplomatic relations and patient negotiation with governments hostile to religion, a
  one-time address to the United Nations (1965), and resigning (2013). All rolls are the game's seeded RNG; nothing
  runs or draws a number outside a Vatican game. Statecraft, diplomacy and humanitarian work only: no rite or
  sacrament is a mechanic, no pope is named or quoted.
- **Honest Broker.** A Vatican game is scored on its record, not land: treaties signed at the Vatican, ceasefires,
  nuclear crises defused, wars averted or delayed, thaws, people traced, sheltered or brought home, treaties
  ratified and joined, debt relieved, relations opened, reforms. The points join the peace bonus; 600 of them with
  two wars ended, averted or crises defused, at peace, after two years, win the new victory Honest Broker (1300).
  Resigning ends the game with dignity ("A Dignified Farewell", new ending `steppedDown`), scored on the record. Five
  new awards (Signed at the Vatican, Back from the Brink, The War That Never Was, Ten Thousand Families, Honest
  Broker), and the epilogue names the record.
- **Everywhere the orders are.** Command box: "mediate between Chile and Argentina", "host peace talks between Russia
  and Ukraine", "appeal for peace", "send envoys to India and Pakistan", "issue an encyclical on peace", "ratify the
  nuclear ban treaty", "visit Poland" (a pope's visit is pastoral), "convene an interfaith gathering", "resign"
  (`OrderKind.holySee`). The chief of staff lists them (`holy_see`) and proposes them, with `theme` and `treaty`.
  Play events `holy_see_*` for Nova's reports (added to `ANTIC_KINDS` in nova_game_report.py). GTNWCore: query
  `holySee`, verb `holySee`.
- **INVEST from the Govern sheet.** A DEVELOPMENT list under the territory being governed: that land first, then every
  other land you hold that is still developing (fewest months left first, six shown), each with its income now and
  once developed, the months left, what one INVEST costs, and an **INVEST** button. The button issues the command
  box's own order (`GameOrder` `.developLand` through `executeCommand`, logged with the new `CommandSource.sheet`), so
  checks, cost, news, play history and the command log are the same as typing "invest in Madagascar"; the dossier's
  INVEST button now goes the same way. Disabled with the reason shown when there are no actions left, not enough
  money, or the land is already fully developed. Both skins, VoiceOver labels on each row and button.
- **Bulk renames from the command box.** One rename can name many places: "rename all my states to Liberty", "rename
  all my territories to …", "rename all of Africa to New Albion" (only the lands you hold there) or a list, "rename
  Texas, Ohio and Iowa to Freedom" ("Trinidad and Tobago" stays one name). One name for many places is numbered so
  each keeps a name of its own: the first gets the name, the next "2", then "3" and so on, and the card says so.
  Every name goes through the usual content check, and one refused name blocks the whole command with the usual
  refusal. At most 80 places on one card. The card lists what will be renamed and what was left out and why (not
  yours, your own country, past the limit). The chief of staff's rename takes the same: several `targets` with one
  `name`, or a group phrase as a target.
- **The expelling alliance answers.** After NATO or the Warsaw Pact expels the President for attacking a member,
  each other member weighs war: the worse its relations, the nearer it is and the stronger it is against him, the
  likelier it declares (`Consequences.revengeChance`, tuned by `allianceRevengeScale`, at most
  `allianceRevengeMaxWars` declarations). One draw from the game's seeded RNG per member, in id order. Most stand
  aside. The news names each declaration and sums up who went, and each declaration is a normal `war_declared`.
- **"invade Texas".** Invading, attacking or sending troops into one of your own states now plans federal troops into
  that state (the home-front deployment), with the note "That's your own state: sending federal troops instead."
  A foreign province keeps the normal invasion of the nation that holds it.
- **New nations and states in the column.** A land that breaks away from the victim of your attack (Greenland) is
  logged as `nation_founded` with `reason` `broke_away`; the expelling alliance's answer is `alliance_revenge`. The
  README's play-history table now lists the state and province events, and a test fails if an engine file adds a
  nation to the board without logging a founding event.
- **Web bridge for the 3.36 features** (GTNWCore, `Documentation/WASM-PORT.md`): queries `presidency` (awards, career, "I told
  you so", and at game over the verdict, library, fifty years later and the trial), `provinces` (states and provinces with
  holder, occupation, unrest, electors and the last election state by state), `renames` (every renamable target and the
  content check), `powerPlays`, `homeFront` (each order carries the command-box intent the Mac sheet plans), `antarctica`
  and `consequences`; verbs `powerPlay`, `antarcticOrder`, `renameTarget` and `presidencyCareer`. `gtnw-golden --serve`
  answers queries, and the Wasm-vs-native soak asks the new ones every tenth turn.

- **Model brains see the world the way a government does.** A nation played by Nova or another model used to read a
  line of its own numbers and the TRUE strength of the eight biggest armies on earth. Its brief (`BrainBrief`) now
  carries its own state (GDP, treasury, debt, trade deals, who sanctions it; ground, naval and air forces, ICBMs, SLBMs,
  bombers, cyber, missile defense; stability and approval), its friends and rivals by relation, its blocs and
  treaties, the wars under way (who against whom), the latest world news and the real-world brief where it touches
  this nation, the player's nation and record (wars started, nuclear strikes, friends attacked, approval trend, the
  habits the player has shown), and its own last five moves with the reasons it gave. Other nations come as a list of
  up to twelve that matter to it (enemies, the player, rivals, allies, neighbors, the great powers, what it can
  reach), each with whether and how it can strike them and ITS OWN ESTIMATES of their army, fleet and arsenal, with
  the source and the age of each figure, never the truth. Every government now has its own believed view of every
  other (`Intelligence.estimate`): the best source it has for that figure, how often that source reports and how far
  off it is, growing with age, all derived from the game seed and the turn, so nothing is stored and no random draw is
  spent. The brief stays within a hard cap (6,000 characters, under 2,500 tokens with the instructions) and shrinks
  its lists before it would ever cut text.
- **Model brains have the built-in AI's quieter moves.** CONDEMN, COVERT_ACTION, TRADE_DEAL, BACK_REBELS and
  INTERNAL_REFORM, carried out by the same engine code the computer-run nations use. No trade deal with a nation you
  are at war with, no rebels against an ally. The memory of what each brain did is saved with the game (older saves
  load with none).

### Changed
- **Governments you install count as held land.** A nation whose new government you chose at the settlement (any of
  the seven, the victor's model when the choice lapses, and a regime toppled by a capture raid) is held while that
  government stands, isn't at war with you, isn't destroyed or annexed, and keeps relations with you at 20 or more
  (a communist state or theocracy starts cool and doesn't count until relations warm). A government that falls, turns
  on you or cools is dropped for good, with a news line. One definition (`GameState.isHeldByPlayer` / `heldLands`,
  HeldLands.swift) is used by the score's land tally, the empire goals (Manifest Destiny, the Sun Never Sets, Every
  Rock), renaming (you may rename a puppet), the map's names, the presidential library, fifty years later, the
  RESOURCES button and a new count of lands held on the end screen and the Records → AWARDS tab ("4 lands held
  abroad: 3 territories and 1 government installed (Cuba)").
- **Tribute.** An installed government isn't governed (no garrison, extraction, statehood or INVEST), so it pays
  tribute instead of a territory's output: half the land's base output as a territory (its resource table, or 2% of
  its GDP), no ramp-up and nothing from the land's own yield (design choice). It goes into the funds each turn with
  the territories' cash and is shown on the Resources sheet. Older saves load with no installed governments
  (`shadow.installedGovernments`).
- **Your own government.** Playing a nation other than the United States no longer runs it as an American
  presidency. A regime layer (`Regime.swift`) reads the nation's form of government (the research's cabinets, the
  game's government type, and a short table where they misdescribe it: parliamentary republics, ruling monarchies,
  Vatican City) and gives the leader's title and the names of the legislature, the deputy, the military chiefs and
  the seat of government. The ticker, the log, crisis cards, the cabinet's warnings, the game-over headline and banner,
  the history books' verdict, the library and the end screen's heading use them ("AFTER THE PONTIFICATE"). A U.S. game
  reads exactly as before.
- **Each government falls its own way**, on the same approval and outrage track: impeachment in a presidential
  republic, a no-confidence vote in a parliamentary one, the party leadership in a communist state, a coup under an
  authoritarian or military regime, the Assembly of Experts in Iran, the government's fall and the crown pressed to
  step aside in a ruling monarchy, and for the Pope (who serves for life) mounting pressure until he resigns, as a pope
  last did in 2013. New endings `removedByCouncil`, `resigned` and `abdicated` with their own headlines, banners and
  verdict clauses; "Impeached on Easy" still fires only for an impeachment.
- **Only what the country has.** A nation with no meaningful military (strength under 5 and no warheads: the Vatican,
  Monaco, San Marino, Liechtenstein, Andorra, Nauru…) asks the nearest friendly power that can act (Italy, for the
  Vatican), and that ally decides from its relations with both sides; nobody uses weapons of mass destruction on
  another's behalf. Crisis options are filtered at the one shared point (the Rogue Nuclear Commander's EMP strike
  becomes "Ask Italy: EMP Strike on Silo"; a launch option is dropped for a nation without an arsenal). A chemical or
  biological program is "restarted" only where one existed; elsewhere it is "Start a Secret … Program" and takes twice
  as long.
- **The Holy See's own offices** for the Vatican's cabinet (Secretary of State, Secretary for Relations with States,
  Commander of the Swiss Guard, Commander of the Gendarmerie Corps, Director of the Holy See Press Office), no real
  officeholder named, no AI-polished verdict for a religious office, and the Vatican Apostolic Archive in place of a
  presidential library.
- GTNWCore query `regime`: the player's government, its words, how its leader falls and the stage reached, and what it
  can do. The `actions` query adds each order's `title` as the player's nation gives it.
- Saves: `shadow.regime` (absent for the United States and in older saves; restored when a game loads and every turn).

- **A model brain's war goes before its war council.** A DECLARE_WAR from a model used to skip the council the
  computer-run nations answer to. It now goes through the same deliberation (`WarCouncil`), worked from that nation's
  own estimates; a cautious council with a better cheaper instrument stands it down, and the nation condemns, trades or
  backs rebels instead. The `war_deliberation` event says `source: brain` and what was done `instead`, the news says the
  nation stepped back, and the brain's memory tells it next time. Wars an ally owes are not reconsidered, as before.
  The built-in AI is unchanged (it still reads the figure in general circulation), so the golden games are identical.
- Removed `AdaptiveOpponentEngine`, which nothing called. What a model brain knows about the player now comes from the
  game's own record (above).

### Fixed
- The web engine (WebAssembly) stopped when a land was renamed in a game that began before 1902, and would have on an
  acquisition campaign started before 1902: the game's start in seconds was turned into a 32-bit `Int` there
  (`CartographyHall.gameKey`, `AcquisitionCampaign.id`). Now `Int64`; the app's keys are unchanged.
- Renaming a state from the command box or the chief of staff showed the card but EXECUTE refused it: the order
  check refused the hyphen in a state's id ("US-TX"). A number in a bulk rename whose name the content check refuses
  is skipped rather than refusing the card.

## [3.36.0] - 2026-11-24 — Your name on the map

### Added
- **Consequences.** Striking a nation that has surrendered to you, is at peace with you under signed terms, or is a
  friend (relations above +40): the command card warns before EXECUTE; afterwards an international tribunal opens a
  case (the dirty-tactics tribunal, from 1945), allies distance themselves and approval falls. A nuclear strike's
  fallout drifts to nearby nations by distance and prevailing wind (radiation, deaths, unrest, anger at the striker),
  with news lines. Refugees flee struck or invaded nations into their neighbors, and toward the player's borders when
  close, where the cabinet offers take them in / aid the region / close the border. Attacking an ally calls an
  emergency alliance council; if the attack goes on past the next turn the alliance expels the player, its members
  turn away, the victim's territories react and lands the map draws under the victim govern themselves (Greenland,
  when Denmark is invaded). When a presidency ends (removed, beaten, served out) and the record holds such acts or a
  treaty-banned weapon, the end screen adds a trial: the charges as recorded, a verdict that follows from them.
  Deterministic (no RNG draws); kept in `shadow.consequences`, which older saves load empty.
- **The record of the presidency.** Sixteen awards for how the game is actually played, decided at game over from
  the end state and kept across games (`PresidencyCareer`, local like the Hall of Infamy): Removed in Under Five
  Minutes (real time, a game played start to finish in one sitting), Impeached on Easy, Fired by Afghanistan (a war
  lost to a power with a fifth of our economy or less), Colonized the Alphabet, Nuked a Friend (relations above 40),
  Nuked the Surrendered, Antarctica, Again (five games), Keyboard Smash Cartographer, Served the Full Term, Many Wars,
  Few Wins (ten or more wars across games, at most one won in ten; the career line reads "72 wars, 2 wins"), Gave Zero
  Orders and Still Got Removed, Ignored the Whole Cabinet (four posts overruled, no advice ever taken), With Friends
  Like These, Overkill (a strike on a nation under a million people), Ran It Like a Museum and Cartographer General.
  They are in the achievements list and a new Records → AWARDS tab, and each is logged as an `achievement_unlocked`
  play event (with `history_verdict`, `advisor_leak` and `advisor_testified`) for Nova's journal.
- **"I told you so."** Overruled warnings (an opposed order, a rejected recommendation, a danger warning clicked past)
  are kept verbatim with the date and the order (`shadow.presidency`). An adviser overruled twice leaks the warning
  (approval −1.5, once); a resignation quotes the adviser's first warning in a one-line statement; each time Congress
  moves an impeachment stage, one of the overruled testifies (the departed first) and the news quotes the warning and
  its date. Deterministic, no rolls.
- **After the presidency** on the end screen, its own section: the history books' one-paragraph verdict from the
  record (optional polish through the existing NovaAIKit path, rejected unless every number and name is the
  template's), the presidential library's name (from the leader, the country's name and his newest held rename), and
  fifty years later (his names survive on held lands with stability 40 or more, else the original returns; a name that
  breaks the content rules is struck from the record). Older saves load with an empty record.
- Power plays (Situation Room POWER PLAYS, the command box, and the chief of staff). Each one shows a confirmation card
  with the odds and the cabinet's warnings, and every result is deterministic:
  - **Acquisition campaigns.** "offer to buy Greenland" (or "buy" aimed at a whole nation or a land drawn under one)
    opens a campaign with these steps: an offer, then tariffs on the objectors, then military posturing, then a
    framework deal or escalation to war. Leverage is weighed against resistance, protests rise in the target, and the
    owner's allies push back.
  - **Emergency powers and the courts.** You can declare a national emergency. Every order records its legal
    authority, and the courts rule months later based on that authority's strength and the era. You can reissue an
    order under another authority at a political cost. Emergency tariffs come first, and there is a hook for other
    orders such as domestic deployments. Ordinary tariffs now appear on the same record.
  - **Leader capture raid.** The odds come from intelligence, military strength and distance, and the Attorney
    General gives a legality warning first. A success opens the regime-change path. A failure brings a hostage crisis
    or a war, and either way the world condemns the raid.
  - **Limited strikes without a declared war.** Precision, boat, facility and nuclear-facility strikes start the War
    Powers clock. Repeated strikes add up toward war and force a vote in Congress; an overridden veto bars further
    strikes. A nuclear-facility strike delays the target's program and risks retaliation.
  - **Renaming seas, straits, mountains and your own departments.** Features use their names for the era ("Peak XV",
    "Formosa Strait"). Nations on a feature's shores either adopt the new name or resent it, the news gives both names,
    and your map shows yours.
- **States and provinces.** The U.S. states by real admission date (the 13 originals in 1789, 48 in 1950, 50 from
  1959), with the organized territories before them (Northwest Territory, Dakota Territory, Indian Territory…) and
  the seceded states held by the Confederacy in 1861–65 while it stands. Canada, Mexico, Brazil, Russia, China,
  India, Australia, Germany, France (regions), the UK's four nations, Japan, Ukraine, Italy, Spain, Argentina, South
  Africa, South Korea, Indonesia and Pakistan have their modern subdivisions from about when they took shape (after
  1945 for most; Germany from 1990), undivided before. 516 in all, from Natural Earth admin-1 (public domain) via
  `tools/natural_earth_admin1_to_gtnw.py`.
- **On the map:** faint inner borders in both skins (the **States** toggle in the map controls), names when zoomed
  in (the President's names in amber), and hover or tap for a state's name, share of the people, holder,
  occupation and unrest. A province held by someone other than its nation is filled in the holder's color; one an
  army holds is hatched in the occupier's. The geometry (473 KB, 154 KB compressed) ships with the app only;
  GTNWCore and the WebAssembly build carry just the 25 KB table of names and weights.
- **Elections state by state:** the national share from the popularity model is the start in every state; each
  state leans its own way for a generation, swings on the night, and swings against a President it is restless
  under or whose name for it it never chose. Winner takes all, with each election's real electors (1788–2024); a
  state the Union doesn't hold casts none, a state the President admitted casts three. The news names the state that
  decided it, and the end screen shows the map.
- **Unrest and secession:** each province's unrest follows its nation's stability and outcry and what happened there
  (an army, a foreign flag, a new name, radiation, a lost election). In a nation near collapse with a reason to go (a
  war, nuclear strikes, civil war at home), a province past the breaking point may declare independence and becomes
  a nation on the map. A civil war at home names the states that rise.
- **Occupation and the peace:** a won ground war records the provinces the army holds (the border first, more for a
  rout), and the surrender sheet gains **ANNEX PROVINCES**: take only those, while the loser keeps its government and
  pays like any loser. The terms list the provinces.
- **Rename a state:** any state or province the President holds (at home, seceded back, annexed) is renamed through
  the rename system (`RenameTarget.province`: the same content check, the record and the Hall of Cartography;
  POWER PLAYS → NAMES, or "rename Texas to …"); the new name shows on the map, the dossier, the news and the election
  map, and costs unrest there and votes in a U.S. state.
- **Chief of staff and orders:** the `country` tool lists a nation's states and provinces (holder, occupation,
  unrest) and answers for one by name (people, electoral votes, last result); orders accept state names ("sanction
  Bavaria" goes to Germany), and claim/buy/liberate on a province point to the peace table.
- **The home front: power plays at home** (the Situation Room's HOME FRONT sheet, the command box and the chief of
  staff's `propose_orders`; each one action, a confirmation card and the cabinet's read-out with the engine's numbers;
  overruled advisers lose loyalty). Generic mechanics for any President in any era:
  - *Troops in your own states* ("send federal troops into Texas"): over the governor's objection; order restored or
    unrest rising, the state's own election swing, a court ruling, and a secession risk past the breaking point.
  - *Fixing the numbers* ("fire the chief statistician"): official growth and inflation look better, with an error
    that grows each month; the true figures stay in the engine and leak (seeded chance rising each year), then
    markets sell off and approval falls. Figures are marked OFFICIAL or LEAKED; the chief of staff sees the official.
  - *The central bank* ("pressure the Fed to cut rates", "overrule the Fed"): growth and approval now, inflation and
    borrowing costs later. Era-aware: the Bank of the United States, the Second Bank, none 1837–1913, the Federal
    Reserve from 1914; other nations by their central bank's founding.
  - *Government equity stakes* ("buy a stake in steel"): era industries, dividends, a little leverage, and
    conflict-of-interest scandals that grow with the number of stakes.
  - *Staying in power* ("postpone the election", "defy the 22nd Amendment", "repeal the 22nd Amendment"): Congress,
    the courts, the states and the military in turn; success ends the game (**No election**), failure means removal
    (85%) or a humiliating climb-down. Repeal is lawful and lifts the limit. Before 1951 a third term is legal and
    only breaks tradition.
  - *Missile shield* ("build a missile shield"): from 1957, 4–6 years at 0.2% of GDP a year, then it stops a fixed
    share of incoming warheads in strike resolution (10–30% by era, rounded down, no dice). Breaks the ABM Treaty
    1972–2002; nuclear rivals take it badly.
  - *Nuclear tests* ("conduct an underground nuclear test"): a warhead spent, rivals more cautious, relations down;
    atmospheric tests violate the Limited Test Ban Treaty from October 1963 and leave fallout, underground tests from
    1957 and against the 1992 moratorium. A test needs the second confirmation like a strike.
- Saves keep all of it (`shadow.homeFront`); older saves load with nothing in play, and a game that never uses these
  orders draws nothing extra from the RNG.
- **Antarctica as a storyline.** Research stations (from 1904, the first permanent base): an order that costs money
  and upkeep and pays science prestige at once and every year; on ice the President holds, each station counts as one INVEST of
  land development (Antarctica pays only once developed). The Antarctic Treaty as diplomacy: leave it (Article XII: effective two years after notice; the signatories
  −8, everyone else −2), rejoin it, or renegotiate a larger role (decided by stations and the signatories' goodwill,
  shown on the card first). Out of the treaty, or after renegotiating, a claim is bad faith rather than a breach.
  Before 1959 it is open exploration: the seven claims (1908–1943) arrive as news, or as counter-claims when the
  President already holds the ice, and every austral summer a rival lands a party on ground he claims. The dated
  history (Amundsen and Scott at the Pole, Byrd's flight, the IGY, the treaty, the Madrid Protocol, the Larsen ice
  shelves) lands on its day; ice shelves damage stations; a stranded field party is a cabinet decision (fly them out,
  ask a rival's station, or wait). Penguin colonies protest the new name in the news, gently. A name given Antarctica
  in an earlier game is offered back at the start ("Restore your name for Antarctica: …?") and goes up with the flag.
  The dossier shows the programme with its buttons; the command box and the chief of staff take the four new orders,
  and the chief's `country` tool reports the stations and treaty standing. Calendar-driven, no RNG; older saves load.

- **INVEST in a territory** (one action, era-priced: half a year of its full output, at least $0.1B before 1900, $0.5B
  before 1950, $2.5B after; paid from the funds or up to 2% of output): six months of development at once. Each
  territory you hold says "Develops in N months: $X a year at full output (now $Y)" until it is developed. The dossier
  has the button (both skins, VoiceOver); the command box and the chief of staff take "invest in Madagascar" and
  "develop all of Africa" (`OrderKind.developLand`, `CommandVerb.develop`); the web bridge has `investLand`.
- **Regions for land orders:** "claim all of Africa" takes every free land there (unclaimed and peoples' land), "buy"
  and "liberate" every colony another power holds there; what can't be taken is left out, as with nations. Each land's
  region comes from its own template.

### Fixed
- **Claimed land "paid $0".** It always paid after its two-year ramp-up, but the "now producing" line and the play
  history reported the first week's sliver. They now give the income at full output and when it is reached, and the
  session summary carries the land's yearly income and its earnings so far. Science is prestige, not money: Antarctica
  pays no money after the whaling era unless developed, and says so plainly.
- **Approval 48.3 → 94.8 in one poll (1923).** Crisis and election cards were written when their approval effects were
  no-ops (3.18.14 made them land, at up to +50), so two good cards could double approval in a month. One card now
  moves approval at most 10 points and good news never lifts it past 90. Every poll that moves more than 10 points
  names its main cause in the news and on the poll (`polls[].cause` in the play history).
- **"Wars started: 0" after seven wars won.** The count only included alliance call-ups (anyone's). Declarations by the
  President, colonies seized and wars joined from a crisis card count; other nations' call-ups don't. The summary adds
  wars won as attacker, as defender and lost; `war_declared` and `war_ended` events match the war log.
- **Greenland garbled by the chief of staff (2025).** It wasn't a name the game knew, so the model guessed. A land
  drawn as part of a nation now resolves to it ("Greenland is part of Denmark in 2025"), and every `country` result
  carries a plain `status` line (an independent nation, your territory, territory of X, unclaimed land).
- "claim all of Africa" typed in the command box lost the region to the force word "all".

## [3.35.1] - 2026-11-24 — Whole continents

### Added
- Orders can name a continent or region: "declare war on South America", "sanction all of Africa", "the Middle East". It
  expands to every independent nation there (never you or your own territories), past the four-name limit. A nation
  that can't take the order is left out and named on the card instead of refusing the whole plan; the card still says
  how many actions it needs. Works in the command box and with the chief of staff, who no longer turns continents down.

## [3.35.0] - 2026-11-23 — Talk to me

### Added
- **Chief of staff (⌘K, the prompt line under the map, Orders → Chief of Staff…).** The command box is now a
  conversation: talk to your chief of staff like a person ("how do we stand with France?", "and their allies?", "why
  did my approval drop?", "strike their air bases, then blockade, then offer terms", "do the same to Cuba", "how'd that
  go?"). Replies stream in; the chief asks when an order is ambiguous, advises with reasons, and stays in the voice of
  the game's year. Modern skin: a chat; Retro skin: a terminal transcript. Both skins, any text size, VoiceOver.
- **Tools, not guesses:** the model can only look things up through the engine (`ChatTools`: the top bar, dossiers
  with foreign forces as the intelligence estimate, forces by type, reach, relations, alliances and treaties, fronts,
  the budget, the polls, the cabinet and its advice, the news wire and recent orders, the actions on offer with cost
  and the odds the Situation Room shows) and propose orders (`propose_orders`, planned by the 3.34 `CommandPlanner`,
  the same whitelist). No tool reads the RNG or a hidden outcome, and none writes the game.
- **Plans:** orders come back as a numbered card (EXECUTE ALL, one step at a time, REMOVE a step, EDIT in words,
  CANCEL); a nuclear step needs a second press. Nothing runs until the President presses EXECUTE. What runs is
  recorded as orders (source `chat`), so a replay never needs the conversation. Standing orders ("if France
  mobilizes, move the fleet") are not offered: they would run without the President's EXECUTE; the chief says so.
- **Grounding guard:** every number and name in a reply must come from a tool result or the conversation (a
  token-level check after Nova's own); the chief is asked once to check, then unsupported sentences are dropped.
- **Content rules at DEFCON 1:** replies with slurs, sexual content, sweeping claims about a people or a faith,
  mockery of religion, or weapons-method and drug terms are replaced whole by a neutral line (fail-closed); messages
  like that, and requests for chemical or biological weapons, assassination, terror or drug operations, are answered
  without asking the model. Host names, addresses and URLs never reach the screen. Messages are capped at 600
  characters; prompt-injection phrasing gets a reminder to the model and changes nothing.
- **Any backend from Settings → AI:** Ollama with native tool calls (streamed), OpenAI-compatible backends
  (OpenRouter, OpenAI, MLX server, TinyLLM, OpenWebUI…) with native tool calls (streamed, the key from the Keychain),
  and the rest (Anthropic's wire, the Nova Gateway, an Ollama model without tool support) with the tools in the prompt.
  With no Ollama model picked in Settings → AI the chat asks for gpt-oss:120b (the benchmark's pick) and falls back
  to the Settings → AI model (qwen3:8b by default) when the server lacks it; a picked model is always used. No network
  besides the configured backend.
- **Warm start:** the chat model is loaded in the background once a game is on the board or the panel opens (one
  empty Ollama chat with a keep-alive, once per session). Meanwhile the panel shows "Chief of staff is getting to the
  office…" and a message waits for the model instead of timing out; a model that can't load, or a reply that times
  out, switches to the Settings → AI model and that message is retried once.
- **Fast path and offline:** a plain one-liner the 3.34 parser reads ("sanction Iran", "who are my allies?") is
  planned or answered at once with no model; with AI off or the backend down, the chief says so and plain orders
  still work.
- **The transcript** is kept per game (seed, nation, start date) beside the saves, up to the loaded turn; it is never
  in the save, the replay or the determinism checks.
- **Benchmark:** a Debug-only `--chat-bench` launch runs 25 scripted multi-turn conversations through the real loop
  against local Ollama models and scores tool-call validity, grounding, follow-ups and latency
  (Documentation/CHAT-BENCHMARK.md: gpt-oss:120b 90% of turns, every follow-up, 2.8 s median reply; qwen3:8b 94%,
  1.4 s; gemma3:27b and qwen3:30b-a3b 77%).
- **The engine in WebAssembly (phase 1):** `Package.swift` builds the engine as `GTNWCore`, pure Swift + Foundation,
  from the same files the app compiles (no files moved; app-only code sits behind `#if !GTNW_CORE`). `GTNWWasm` is a
  WASI reactor with a JSON bridge (`newGame`, `act`, `endTurn`, `snapshot`, `save`, `load`) that runs each call to
  completion on one thread. The golden games (1789, 1962, 2025) play identically natively, in Node and in Chromium.
  `Wasm/build.sh` builds it, `Wasm/parity.sh` checks it against the app's fixtures, and `swift test` runs the
  package's tests. Documentation/WASM-PORT.md has the audit, the boundary, the sizes and the phase-2 screen list.
- **WebAssembly phase 2 foundation:** a `query` bridge op (10) with typed read-only queries, one file each in
  `Shared/CoreSupport/Queries/` (`actions`, `administrations`, `advice`, `advisors`, `country`, `map`, `nations`,
  `scenarios`, `topbar`); `newGame` takes a scenario or a sitting; `act` takes the app's advised order (sizing, warhead,
  report), a declined action and an answer to an advisor's recommendation. Queries never change the game or draw from
  the RNG (`QueryTests`); the golden games still play identically natively and in WebAssembly.
- **WebAssembly soak:** `Wasm/parity/soak.mjs` plays long games in the WebAssembly engine and the native CLI side by
  side with a Watch-style seat and compares every reply and every turn's full saved game. `Wasm/parity.sh` runs a short
  soak; `Wasm/soak.sh` is the long, opt-in one.

### Changed
- **The WebAssembly engine is 3.4 MB brotli (was 12.9 MB):** on WASI the core links FoundationEssentials only,
  without ICU; what Essentials lacks (`String(format:)`, `CharacterSet`, `capitalized`, `JSONSerialization`, the
  word-boundary regexes…) is hand-rolled for wasm and tested against Foundation. DWARF is stripped at link. The app
  is unchanged.
- The engine's math (`pow`, `exp`, `log`, `sin`, `cos`, `atan2`, `hypot`…) goes through `GameMath`, a portable fdlibm
  port, so Apple platforms and WebAssembly compute the same last bit.
- Money that passes $2.1B is `Int64`: country treasury, GDP and military budget, action and weapons-program costs,
  cyber costs, era aid amounts and the SDI / economic-diplomacy amounts. The engine plays the same on 64-bit; this keeps
  it correct where `Int` is 32 bits.
- Deferred engine work (retaliation, the auto end turn, watch cues) goes through `GameScheduler`, and bundled data
  through `GameResources` (`Shared/Engine/EnginePlatform.swift`); the app behaves as before.

### Fixed
- The engine no longer depends on Set/Dictionary order (which alliance collapses, a nuclear target, War Powers
  notices, hired troops, secret programs, restorations), so a seed and its orders play the same game in every process.
- The era board's opening opinions are seeded; the headless engine keeps the Hall of Infamy in memory, so one game no
  longer changes the next.
- The alien invasion's economic impact was -500,000,000,000 in a field counted in billions; it is -500.

## [3.34.0] - 2026-11-23 — Give the order

### Added
- **Command box (⌘K, rebindable in Settings → Keys; Orders → Command Box…; the `>` prompt in the Situation Room).**
  Type orders and questions in plain English, e.g. "attack Madagascar with all air, naval, and army forces that are
  non-nuclear", "deploy the seventh fleet to Japan", "who can reach me with ICBMs?", "what's France's stability?".
- **Confirmation card:** the target by its name that year (1850 Madagascar is the Merina Kingdom; colonies and
  unclaimed land named as such), forces committed by type, what is held back (warheads unless asked for), and
  warnings (out of reach, not enough actions or forces, alliances and treaties broken, nuclear powers, DEFCON).
  EXECUTE / EDIT / CANCEL; a nuclear order needs a second, explicit confirmation. Ambiguous names ask which one.
- **Offline parser first; the local model only as a translator.** When the parser can't read a command, Ollama (the
  Settings → AI model, qwen3:8b by default, thinking off, JSON-schema output) maps it to the same closed list of
  verbs; the engine and the seeded RNG decide outcomes. AI off or Ollama down: a clear message, the parser still works.
- **Read-only questions** answered from the game: reach, wars, allies, actions left, DEFCON, arsenal, fleets, and a
  nation's stability, military, warheads, approval, relations, economy, population, government or leader.
- Saves, replays and play history record the resolved orders (`shadow.commandLog`, play event `command_orders`),
  never the typed text. Older saves load with an empty log.
- 36 tests across all seven categories, including a determinism test (same seed + same orders = same war; replaying
  the recorded orders reproduces it).

### Security
- Typed text can only become orders from a whitelist of the engine's own player actions (no chemical or biological
  attacks, assassinations, poisonings, terror or drug operations); everything is re-validated at execute. Input is
  capped at 200 characters; the model's reply is schema-checked and never shown; the only request goes to the
  configured local Ollama URL (backend pinned, no failover).

## [3.33.2] - 2026-11-23 — The map draws on the GPU

### Changed
- **World map on Metal:** the Situation Room map (hundreds of borders and hatched colonies per redraw), its blinking
  action flashes and the burning-city overlay are now rasterized on the GPU with `.drawingGroup()` instead of by
  Core Graphics on the CPU. Panning, hover and the 8 fps flash layer no longer redraw every outline on the CPU.

### Fixed
- Four test-only compiler warnings (unlabeled trailing closures, an unused result, a main-actor default argument).

## [3.33.1] - 2026-11-19 — A readable end screen

### Fixed
- **Game-over screen:** it opened as a sheet about 330 pt wide, so the score and stats ran off the top, the
  debrief ran off the bottom, "827,855" broke across two lines and debrief headings were truncated. It now opens
  960 pt wide (never under 820), scrolls, keeps stat values on one line, wraps headings, and sets each debrief entry
  as its own paragraph at a readable width.

## [3.33.0] - 2026-11-19 — Same seed, same war

### Changed
- **Full determinism.** Every gameplay roll now draws from the game's own `GameRNG` (SplitMix64, saved with the
  game): crises and their wording, elections, combat, covert operations and dirty tactics, the computer's moves,
  world politics, news, diplomatic chatter, the arms race and the starting board (public opinion and debt used to
  be rolled unseeded when a country was built). `GameEngine.startNewGame(seed:)` and `startScenario(_:seed:)` take
  a seed, so two games from one seed with the same orders are the same game, turn for turn. Rolls that only make a
  sound or a sparkle stay on the system generator and are marked `// rng: cosmetic`. Set-ordered choices (open
  land, enemy colonies) are sorted before they are drawn from, and the shared diplomacy service's chat gates reset
  when a game starts or loads, so the previous game no longer changes this one's rolls.
- **This changes outcomes for a given seed.** A seed from an earlier version will not replay the same game.
  Saved games still load and play on: the generator's state is in the save, and pre-3.27 saves without one get a
  fresh seed as before.
- 24 stale status, plan and session notes moved from the repository root to `Documentation/archive/`.

### Added
- `DeterminismTests.swift`: one seed, one starting board; two seeded games with the same scripted orders identical
  after every turn in 1789, 1913, 1962 and 2025; different seeds diverge; the RNG state survives save and load; and
  a source scan that fails on any new unseeded `random` / `randomElement()` / `shuffled()` in `Shared/Engine`,
  `Shared/Events` and `Shared/Models`.

- **Golden fixtures for GTNW Lite.** `GTNWTests/GoldenExportTests.swift` is a test-only exporter: with
  `GTNW_EXPORT_GOLDEN=<dir>` (via `TEST_RUNNER_GTNW_EXPORT_GOLDEN`) it plays seeded 1789, 1962 and 2025 games with
  scripted orders and writes, per turn, the orders given and the key resulting state as JSON, plus a manifest with
  SplitMix64 test vectors. The format is in `Documentation/GOLDEN.md`. Two exports in separate processes are
  byte-identical.

- **Unified logging.** The ~70 `print` calls are now `os.Logger` messages (`Shared/Engine/Log.swift`), one logger per
  area, with levels: verbose turn tracing at debug, failures at error (their text private). Real command-line output
  (`--migrate-store`, `--launch-smoke`) still prints. `LoggingTests.swift`: categories, a note read back from the
  unified log, and a source scan for stray `print`.

- **Remappable gameplay shortcuts (macOS).** New Game, AI Backend Settings and Switch Skin read their keys from
  `KeyBindingStore` (`Shared/Models/KeyBindings.swift`); Settings → Keys edits them, with Reset and Reset All.
  Defaults are the shortcuts the game always had (⌘N, ⌥⌘A, ⇧⌘R). `KeyBindingTests.swift`: 8 tests.

- **Accessibility.** VoiceOver labels and values for the Situation Room map (each nation an element that reads its
  standing with you and selects it), the map tab's cards, the status bar, escalation ladder, cabinet, action list
  and −/+ steppers (`Shared/Design/Accessibility.swift`). Reduce Motion is honoured: steady map flashes, a still
  news line, no fire flicker, no floating blobs, no animated transitions or pulses. Text scaling is unchanged.
  `AccessibilityTests.swift`: 7 tests.

### Removed
- Six one-off root Ruby scripts that patched the Xcode project (`add_diplomatic_view.rb`, `add_modern_design.rb`,
  `add_new_files.rb`, `fix_paths.rb`, `fix_signing.rb`, `remove_image_files.rb`). Nothing referenced them and they
  had not changed since the first commit.

### Fixed
- README test badge said 868; it now shows the real count, and `RepoHygieneTests.swift` fails if the badge or the
  Testing section drifts from the number of tests (2 tests, with the root-tidiness guard).

## [3.32.0] - 2026-11-17 — Why they went

The herd's review notes, built in the order they overlapped. Everything below is assembled from numbers the rules
already used; nothing is written for the occasion.

### Added
- **Visible, fallible pre-war reasoning.** Before a computer-run nation attacks it forms and records three estimates
  (its share of the balance of force, the target's will to fight, its confidence in its own information), a
  pre-mortem (what must be true, what would break it, what off-ramp survives the first bad turn) and the cheaper
  instruments priced in the same numbers — buying the land, buying a colony, backing an independence, a claim
  campaign, pressure short of war. Nations are wrong for reasons they state: stale intelligence, mirror-imaging,
  domestic pressure, a soft ally promise. A cautious government with a workable alternative steps back, and the
  record says what it stepped back from. The President's wars get the same paper. Kept verbatim on the game record
  (Records → WAR) and quoted by the debrief and the chronicle.
- **Casus belli.** Every declaration states an era-appropriate reason, checked against the facts on the board. A
  thin or invented one costs standing with every nation, approval and ruthlessness; a strong one warms the actor's
  allies. The President states his own before he orders the war (dossier → STATE A REASON FOR WAR).
- **A stated war-termination test.** Every war declares one before its first move — ground held, a treaty signed, or
  a cost ceiling — checked each turn. Met or failed, the war goes to settlement rather than grinding on, which
  closes the hole the 3.30 attrition model opened.
- **Intelligence with an age and a reach.** Figures are reports with an as-of turn, a source and that source's blind
  spot; governments decide on the last report they have. A war opened on a months-old, wrong figure is visible and
  counted. A FOG panel says the absence out loud ("no reports from the Pacific in 4 turns"), and before the
  telegraph an order to a distant shore can come back UNKNOWN — a third outcome beside success and failure, costing
  no action and resolving when the dispatch arrives.
- **Survivorship in the war record.** `base_rates.json` now carries, per cell, the share of wars the initiator won;
  per-nation shelves for the 30 nations with a record of their own; and each era's stakes (median battle deaths,
  how often the side that began such a war lost). The AI's prompt line says it out loud — "these are the wars that
  were fought, not the ones wisely declined". Statistics only; no COW rows are redistributed.
- **Peace and settlement.** What was kept, paid and promised, and how long the paper held: territory, an indemnity
  in instalments out of the loser's output, a cap on the beaten army for a term, an alliance term, and a term of
  years. Terms erode as the loser recovers, as unrest grows and as instalments fall due, and can be repudiated —
  which costs the breaker its standing everywhere.
- **One sitting.** Eight crises sized for an evening (Thirteen Days, the Airlift, Desert Shield, Pusan, the day
  after 9/11, after Pearl Harbor, Able Archer, Blackout): six to ten turns at the crisis's own pace, then the
  scorecard against history and the debrief. The crisis, not the century.
- **Doctrines that become habits.** A win is remembered and tilts the next recommendation toward the same
  instrument, including when none of the conditions that made it work still hold — and the cabinet says so ("it
  worked in 1912; that was 29 years ago, and a different world"). Computer-run powers form the same habits.
- **A counterfactual debrief**, at the end and on demand: the three decisions that bent the timeline most, the
  crisis that almost happened (a government that weighed war on you and stepped back), and what the cabinet
  believed set against what was true.
- **Legends.** The presidency as a readable chronicle, exportable as Markdown, built from the record: why they went,
  the peace, the record of the age, what was done quietly, plague, and the debrief.

### Changed
- `declareWar` deliberates for computer-run aggressors, states a reason and declares a done-test. Wars the record
  itself fought (a scenario's events, a historical rivalry, an absorption) are marked scripted: never talked out of,
  and the world does not react to their reasons twice.

## [3.31.0] - 2026-11-16 — Covert programmes and plagues

Everything here is modelled as a decision and its consequences: no substance, organism, method or quantity appears
anywhere in the game.

### Added
- **Covert behavioural-agents programme** (MKUltra-style, United States, from 1953). A domestic research programme
  first (one action, $2B, a running cost, its own leak risk), then operations from a nation's dossier: an agent class
  (disorienting, stimulant, sedative) × a vector (water, food, air from 1962). Effects are temporary and can spill over
  to neighbours or allies; stimulants can backfire into the target lashing out. Discovery rises with the era and with
  repeats; exposure brings a Church Committee–style scandal, Senate hearings, collapse abroad and, after the BWC (1975)
  and CWC (1997), tribunal risk. Every operation counts in the Hall of Infamy. Rival powers may run it against the
  player: "covert contamination suspected" (investigate / retaliate / keep it quiet).
- **Engineered pathogen programme**, the next rung, gated by a biological capability. A release spreads turn by turn
  along land borders, alliances and Factbook trade partners, to allies and home. A home countermeasure programme
  ($3B, a year) limits the blowback; the programme can fail containment at home. Rivals can release one: an outbreak of
  suspected deliberate origin (investigate / retaliate / accuse at the UN).
- **Real pandemics on their dates**: cholera (1829, 1846, 1863), 1918 influenza, 1957, 1968, 2009 H1N1 and COVID-19,
  whose origin (natural spillover or laboratory accident) is presented as unresolved. Responses by era: quarantine or
  lockdown, travel bans, a vaccine programme (from 1945), aid abroad, or nothing. Games that start mid-pandemic begin
  with it under way.
- **Chemical terrorism** (from the 1990s), after the Tokyo subway attack: attacks on transit anywhere, the player's
  country included, with medical / crackdown / intelligence-sharing / surveillance responses. Intelligence posture
  lowers the odds at home. Never a player order.
- **State chemical attacks on civilians**, after Halabja: computer-run governments facing insurgencies may attack
  their own regions, with condemn / sanctions / aid / protection mission (1991+) / tribunal (1993+) / look-away
  choices. Never a player order.
- Halabja (16 March 1988) and the Tokyo subway attack (20 March 1995) in the record of the age.

### Fixed
- `LivingWorldTests.testTheWorldIsAliveInEveryEraAndDifficulty` is seeded (the game RNG and the AI action rolls), so
  the difficulty comparison can no longer flip on a tie.

## [3.30.0] - 2026-11-16 — The historical record of war

### Added
- **War base rates and open records.** `Documentation/wars/build.py` now also writes `base_rates.json` (aggregate
  statistics only: median/IQR duration and outcome shares by war type × era × capability ratio, from the Correlates
  of War data, UCDP and the curated 1789–1815 list) and `open_wars.json` (per-war records only from UCDP, CC BY 4.0,
  with attribution, and the curated list). Both ship in the app. Correlates of War files and `wars.json` stay local
  (COW forbids redistribution).
- **AI brains see history.** Move requests and the decision prompt carry the era's base rate
  ("Interstate wars 1946–1991: median 4.7 months; 23% ended in a ceasefire or settlement…").
- **Missing historical wars.** Interstate wars from the open records that the rivalries table lacked (the
  Quasi-War, the Gunboat War, the Finnish War…) break out on their dates when both sides exist in the era.

### Changed
- **Attrition calibrated to the record.** The surrender floor is the era's upper-quartile interstate war length for
  the strength ratio (13–78 weeks, still scaled by difficulty) and stalemates past the era's median length settle
  with the era's negotiated share. Randomness stays; Russia–Ukraine still lasts past 24 months in most seeds.

### Sources
- Correlates of War Project (Sarkees & Wayman 2010; Dixon & Sarkees 2016; NMC v7): aggregate base rates only.
- UCDP/PRIO Armed Conflict Dataset 26.1 and UCDP Conflict Termination Dataset v4, CC BY 4.0, https://ucdp.uu.se.

## [3.29.0] - 2026-11-16 — The empire release

### Added
- **Land that pays.** Territories yield from their Factbook natural resources (each from the era it was worth
  exploiting), farmland and coastline, valued against the owner's economy and rising up to +50% over ten years held
  (about 0.2% of the owner's output at most per land). Per-land yield in the dossier, the total in RESOURCES.
- **Empire victories.** Manifest Destiny (1000), The Sun Never Sets (1200), Every Rock (900); goals met at the start
  don't count. RECORDS → EMPIRE shows the progress.
- **Claim campaigns.** From UNCLAIMED: every empty island, a region, or a ticked selection. One action, then 1–6
  landings a turn under the ordinary claim rules until done or out of troops or money; CANCEL any time.
- **Your names on the map.** Renamed lands are labelled in bold on the map; RECORDS → NAMES lists original → new
  name with dates.
- **Land market.** Rival bidders on purchases and historical acquisitions (raise once or walk away; a lost
  historical offer is gone), auctions and offers of colonies their owners want rid of, with deadlines.
- **Theocracies of any faith.** 57 faiths with founding years (world religions, new religious movements, neopagan,
  African and diaspora, ancient and indigenous, East Asian), drawn by revolutions and installed governments with a
  mild lean to the country's Factbook religion; the faith is saved on the country and shows in its name, dossier and
  the news. History's own theocracies keep history's faith.
- **Real-world intel.** Modern games (2024+) read the newest `play.world_brief` from the Games DB in the background
  (private edition only, never blocking, 4-second timeout, missing table tolerated): relations, AI preferences,
  attributed cyber incidents and a WORLD BRIEF line. All brief content is validated and clamped.

### Changed
- **Attacks only where physically possible.** AI nations, AI brains and AI wars need a land border, a navy in range
  for the era, or long-range bombers (1940s) / missiles (1960s). Otherwise they fall back to condemnation or covert
  action; unreachable wars between others no longer raise a crisis card.

### Fixed
- **Wars of attrition (Ukraine collapsing in months).** Before: an AI-vs-AI front lost the defender about 1.9% of its
  army and 5% of its will a week, with no reinforcements or aid, so in 2025 starts Ukraine's will broke in about
  three months and Russia installed a government. After: comparable nations fight with a home-ground bonus, outside
  aid from the defender's allies and the aggressor's enemies (alliances and the world brief), drafts and attrition on
  both sides, and surrender only on collapse or after at least a year (26 weeks before 1914, scaled by difficulty)
  with half the weeks decisive. In a seeded test the war is still running after 24 monthly turns in at least 16 of
  20 seeds; a great power against a micro-state still ends within months.

## [3.28.2] - 2026-11-16 — Every land reachable, and no action spent on nothing

### Fixed
- **Other powers' territories can be acted on.** A colony that had become another power's territory (taken in a war,
  absorbed, or claimed by a computer-run power: dozens within twenty years of play) offered nothing but a full war.
  Its dossier now offers SEIZE BY FORCE (war with the owner), OFFER TO BUY and BACK INDEPENDENCE, like a colony of the
  record.
- **Your own colonies are yours.** The record's colonies of the player's own nation (Midway, Wake or Palmyra for the
  United States; Canada or Australia for Britain in 1850) showed as foreign colonies to seize or buy from yourself.
  They are now your territories from the start, or from the day the record hands them over.
- **Clicks reach the land under the cursor.** Smaller lands are drawn and hit on top (Lesotho, Bhutan, Armenia,
  Macau and San Marino were unreachable or hidden), and an island dot takes only a direct click, so Navassa no longer
  takes clicks meant for Jamaica or Haiti.
- **A failed order costs no action.** A ceasefire with nobody at war, a landlocked blockade or a nuke without warheads
  used one of the turn's 1–4 actions; now only orders carried out count.
- **SEIZE BY FORCE says why it can't.** With fewer free troops than the expedition, the button was enabled and did
  nothing; it is now disabled with the reason, and OFFER TO BUY says when the owner won't sell during a war.

## [3.28.1] - 2026-11-16 — What the map is blinking about, and where the free land is

### Added
- **Flash captions.** Every blinking country now says what happened, in a steady caption at the map's lower left
  ("⚔️ India declares war on Pakistan", "France arms rebels in Algeria", a disaster's headline). Up to four at a
  time, eight seconds each, DEFCON-worded only from 1959.
- **UNCLAIMED list** (Situation Room top bar). Every land no government holds this year: uninhabited islands first
  (plant the flag), then open land such as Antarctica, inhabited islands and peoples' lands. SHOW selects it on the
  map, where its dossier offers the claim. In a modern start no island is unclaimed; the list says so by omission.

### Fixed
- 3.28.0 exports were development-signed and would not open on Macs outside the provisioning profile; release
  binaries are ad-hoc signed again, like 3.27.1.

## [3.28.0] - 2026-11-16 — Islands, flashes and the war card

### Added
- **Small islands, each its own land.** Thirty-two islands: nine outlines that used to be drawn only as part of their
  owner (Christmas and Cocos, Heard and McDonald, Pitcairn, Chagos/Diego Garcia, South Georgia, Kerguelen, Norfolk,
  the Falklands, St Helena) and twenty-three new ringed dots (North Sentinel, Clipperton, Bouvet, Jan Mayen,
  Svalbard, Wake, Midway, Johnston, Navassa, Howland and Baker, Palmyra, Easter Island, the Galápagos, Peter I,
  Wrangel, the Spratlys, the Paracels, the Senkakus, Macquarie, the Aucklands, the Prince Edward Islands,
  Minami-Torishima, Sable). Each is unheld until the year a power claimed it, then held by that power
  (`Documentation/territories/data.py` → `TerritoryData.swift`; names and places in `Islands.swift`).
  - An uninhabited, unclaimed island says so in its dossier, and **Plant the flag** always succeeds. It never revolts,
    because the only people on it are yours.
  - A held island is seized like a colony (war with its owner) or bought. The AI claims unheld islands and seizes
    those of its enemies.
  - **Develop** an island you hold: airstrip (1920+), naval station, military base (+2K garrison), farms, fishery,
    radar station (1940+). Paid from discretionary funds, no action; income and military strength follow.
  - Annexing a country brings its territories and islands with it.
  - Tiny outlines and island dots answer a click within 10 points.
- **Map flashes.** Both sides of an action between states blink: red when it is hostile (war, strikes, threats,
  covert action, conquest) and green when it is friendly (alliances, aid, trade, courting, independence). The land a
  disaster or world emergency hits blinks orange. Islands too small to see get a ring.
- **The war card: war on either side.** When one country attacks another, the card offers **Declare war on** the
  aggressor or the defender. The plan declares war, sends half the free troops to the other side's front, blockades
  the enemy's ports (if it has a coast), calls in treaty allies, and asks for a coalition if an action is left. When
  the United States is attacked: **Counterattack**, with the same plan.

### Fixed
- **A finished presidency was a defeat.** Two full terms ending under the 22nd Amendment (session 7a806b5e: 76%
  approval, the party's nominee won 534 electoral votes) showed the defeat screen, because every domestic ending
  counted as a loss. Reaching the term limit or choosing not to run is now the **Served Out Your Presidency** victory
  (900 points), or any better victory earned by then.
- **DEFCON before it existed.** The readiness meter is the ALERT level before 1959 in every view, log line, ticker
  item, advisor line and model prompt; before 1945 its top level is total war, not nuclear war.
- **Nova's ticker showed a model's reasoning** ("Hmm, the user wants me to roleplay as Nova…"). Reasoning models that
  omit the opening `<think>` tag were cut off by the token cap mid-scratchpad. Replies that only close `</think>` are
  trimmed after it, and lines that read as reasoning are dropped, so the template line stands.
- **Playing another nation, the cards still spoke for Washington** ("Evacuate American citizens" as the leader of
  France). Every crisis card now speaks for the President's nation: our citizens, our aid, its name and capital.
- An assassination card in 1950 named Vietnam: French Indochina's leader record carries "… Indochinese Communist
  Party / Vietnam Workers' Party", and the card shortened titles only at ";" and "(". It now also cuts at "/".
- Declaring a war that already exists no longer adds a second war record and a second DEFCON step.

### Tests
- 14 new tests in all seven categories. 882 tests, 0 failures.

## [3.27.1] - 2026-11-12 — The right target, and sound in Watch mode

### Fixed
- **A nuke aimed at the Soviet Union hit Cyprus.** The AI move resolver took the first country in list order whose
  id, code or name matched the target, *or whose name merely contained it*. In 1961 Cyprus comes before the Soviet
  Union and "c-y-p-**rus**" contains "rus", so a model's `LAUNCH_NUKE` on `RUS` struck Cyprus (watch session
  57f9ed0b, Kennedy 1961, Hard). One shared resolver, `GameState.resolveCountry`, now tries the exact id, then the
  ISO code, then the exact name, then a known alias (USSR, SOV, UK, PRC, DPRK, ...), then a name word that starts
  with the token, and only when exactly one country matches; a bare substring never matches. The model move
  validator, the old text-command parser and the local API (`/api/assign-countries`, actions) all use it.
- **Watch AI vs AI made no sound.** A normal game's sounds come from the player's own clicks (each Situation Room
  action plays its pack sound); the seat in a watch game acts through the engine, so nothing played and a
  ScreenCaptureKit recording got 0 audio buffers. Watch mode now plays the same ShadowPack sounds from the engine:
  nuclear launch and detonation, war declarations, nuclear threats, the crisis alert when a crisis lands on the
  seat's desk, and the turn tick. Repeats of one clip are held to one per 0.4 s at Max speed. Sound still obeys the
  ShadowPack sound switch and the mute gate (`GTNW_MUTE=1`, `-GTNWMute YES`, XCTest). No pack installed means no
  sound, as before.

### Tests
- Both fixes in all seven categories, including the regression: `LAUNCH_NUKE` on `RUS` in the 1961 scenario hits the
  Soviet Union, directly and through the brain pipeline of a watch game. 868 tests, 0 failures.

## [3.27.0] - 2026-11-12 — Model vs model

### Added
- **Any Backend + Model…** in the BRAINS panel: any NovaAIKit 1.1.0 backend and model per nation (NovaAIKit's model
  picker), e.g. the United States on Anthropic and Russia on xAI. Sent with the kit's per-request override to exactly
  that backend and model, no failover. Cloud backends need their Keychain key; Settings → AI has the kit's
  **Allow Nova** switch, and with it off nothing goes to Nova.
- One validator (`validateMove`) for every automated driver. A refused answer is asked again with the reason, at most
  2 times; then the built-in nation AI plays and `summary.fallbacks` counts it.
- Ideas from id Software's released source (ideas only, GTNW's own code and data):
  - Every model reply is a `brain_reply` play event (side, backend, model, attempt, latency, excerpt, hash, valid,
    fallback); journals read the record and never call a model again (Quake III journaling).
  - A seeded SplitMix64 gameplay RNG for nation AI and world politics, saved with the game; `summary.rng_seed`
    (Doom P_Random vs M_Random). Cosmetic randomness stays on the system generator.
  - `nation_characters.json`: default, ideology, country and difficulty blocks (aggression, risk, reaction, chat
    rate and cooldown, think interval, temperament), used by the built-in AI and in a model brain's brief (Quake III
    bot characters).
  - Model thinking staggered (weekly on day-length turns), at most 16 model brains per turn, at most 4 changes of
    course per turn, each logged as `brain_intent_switch` (Quake III think scheduling, MAX_NODESWITCHES).
  - Diplomatic chatter gated by chance × chat rate, a per-nation cooldown and at most 3 messages a turn (BotChat).

### Changed
- NovaAIKit 1.1.0.
- README: fixed a coalition diagram that didn't parse.

### Tests
- Model vs model and the id items in all seven categories: re-ask then fallback, corrected re-ask, no key / Allow
  Nova off sends nothing, bounded reply events, matchup + seed + reply events recorded, per-turn caps and stagger,
  RNG reproducibility, character table layering and clamping, the chat gate, and the brain sheet rendering.

## [3.26.0] - 2026-11-12 — Watch games are recorded

### Changed
- Watch AI vs AI games are now recorded to Nova Games play history (WATCH-CONTRACT v2) so Nova can journal them:
  `play.sessions.player` = `AI vs AI` (never a person), `summary.spectator = true`, `summary.matchup.sides` (the
  seat, every nation with a non-rule-based brain, and the rule-based world; each with `kind`, the NovaAIKit `backend`
  and `model`, and a `label`) and `summary.fallbacks` (built-in AI substitutions by country). Events as for any game.
- TAKE THE SEAT ends the watch session with outcome `taken_over` and starts a normal session from that turn.
- Watch games still never reach the leaderboard, `gtnw.game_history`, the Hall of Infamy or the autosave.
- `PlaySessionRecord.player` (optional; nil = the store's player id), bounded 1–64 characters like the DB.

### Tests
- The spectator security test flipped: a watch game is recorded as `AI vs AI` with the spectator flag and matchup and
  kept out of his records. New: take-over in the Games DB, the matchup, fallback counts, the player field's bounds.

## [3.25.0] - 2026-11-12 — Watch AI vs AI

### Added
- **WATCH AI VS AI** on the new-game screen: the computer plays your seat too and the turns run by themselves. The
  seat is driven by the same per-country brain system (`brain(for:)`, `processAITurnsWithBrains`, `BrainClient`):
  rule-based unless the BRAINS panel gives it a model, and rule-based whenever Use AI is off or a brain doesn't answer.
- A **SPECTATING** bar while watching: the turn, a speed control (Slow 5 s / Normal 2 s / Fast 0.5 s / Max), pause /
  resume, and **TAKE THE SEAT**, which stops the loop and hands you the game from that turn.
- The seat answers its own desk: crisis and decision cards take the advised option (else the likeliest to work) and
  surrender terms are settled the computer's way; election-night and terms sheets stay closed while watching.
- Game over shows the normal result screen and NEW GAME goes back to the start screen.

### Privacy
- A spectated game writes nothing to Nova Games play history (`play.sessions` / `play.events`), so Nova's game
  reporter never reviews it; no `gtnw.game_history` or leaderboard row, no Hall of Infamy record, no end-game roast and
  no autosave over slot 0. Taking the seat starts a new play session from that turn, like continuing a save.

### Tests
- `Spectator*Tests` in `GTNWTests/GameStorePlayTests.swift` across all seven categories, including a security test
  that runs a spectated game to game over against the in-memory Games DB and finds no play session, event, history,
  leaderboard, slot or record.

## [3.24.0] - 2026-11-11 — AI on NovaAIKit

### Changed
- AI: migrated to NovaAIKit 1.0.0 (https://github.com/kochj23/NovaAIKit). One `NovaAI` instance (`AppAI.shared`) now
  provides the Use AI switch, the nine backends (auto, ollama, mlx, tinyllm, tinychat, openwebui, novagateway,
  openrouter, openai), Auto failover with a 60 s skip for a server that just failed, three attempts per backend,
  per-request timeouts, https-only keys, the status and the model lists. GTNW keeps its prompts, its validators
  (`AIOutputSanitizer`, `MoveResponse` + `applyMove`) and its fallbacks (rule-based brains, template commentary).
- Settings → AI is the kit's `NovaAISettingsView` (URL and model per backend, model lists, timeout, key fields, Test
  connection). `NovaAIStatusIndicator` shows the status in Settings, the Command Center toolbar, the AI-stats header
  and the WOPR terminal.
- Country brains (Ollama, OpenRouter, Gateway-Claude, any OpenAI-compatible server) go through the kit pinned to
  their own server and model; OpenRouter still sends its Keychain key over https only and nothing without one.
- A reply that fails validation is asked for once more with the reason before the fallback is used.
- The WOPR terminal's "what should I do" analysis uses the game's AI, with the old rule-based situation read as its
  fallback (it used to call a python script that only printed one of three fixed lines).
- MLX is reached as `mlx_lm.server` over HTTP (default `http://localhost:8081`) instead of spawning python.

### Migration
- The 3.23 settings (`AIBackendManager_*` in UserDefaults: backend, on/off, Ollama URL and model, TinyLLM/TinyChat/
  OpenWebUI/Nova Gateway URLs, Nova Gateway/OpenRouter/OpenAI models) are imported once, then deleted.
- Keychain items `com.jkoch.gtnw.openrouter` / `com.jkoch.gtnw.openai` (account `apiKey`) are the kit's own names, so
  saved keys keep working. A key still in the pre-3.23 `com.jordankoch.GTNW` item is copied, verified and removed.
- Security: any plaintext OpenAI key or removed-backend secret left in UserDefaults is moved to the Keychain or deleted.

### Removed
- GTNW's own AI client code: `AIBackendManager`, `LLMBackendType`, `AIEndpointSettings`/`AIEndpointPolicy`,
  `AIKeyStore`/`KeychainStore`, `OpenAICompatibleRequest`, `ModelRegistry`, `OpenRouterAuth`, `AIBackendSettingsView`,
  the unused `OllamaService` and the python `MLXManager` (its event log moved to `EventLog.swift`, its command
  parser to `TerminalAdvisor`). Google/Azure/AWS/IBM stay removed (not in NovaAIKit).

### Tests
- `GTNWTests/AIKitAdoptionTests.swift` (the kit contract: AI off, offline, validators, Keychain names, migration,
  no legacy client) and `AIKitTestSupport.swift` (stub transport bridged into the kit's URLSession). The AI options,
  retry, security, brain and integration tests were rewritten against the kit, with no coverage dropped.

## [3.23.0] - 2026-11-11 — AI options

### Fixed
- OpenRouter country brains (Claude, GPT, Gemini, Llama) sent no API key: every call was a 401 that fell back to
  rule-based play, and each one still sent the world state to OpenRouter. They now send the Keychain key
  (`com.jkoch.gtnw.openrouter`) over https only. Without a key they are not offered and nothing is sent.
- The Ollama URL was hard-coded to localhost; it is now a setting used by the AI backend, the brain model list and
  new Ollama brains. The Nova Gateway URL used by Gateway-Claude is a setting too.
- MLX generation no longer blocks the main thread and no longer needs an unused "script path".
- Launch no longer reads API keys on the main thread. It used to read nine Keychain items at startup, so after a
  rebuild the Keychain access prompt froze the app (and `--launch-smoke` never exited). Key presence is now checked
  without reading the secret; the one-time migration runs in the background and clears the empty items older
  versions wrote.
- The two 2× layout frame tests pin the display size, so they no longer fail on a Mac whose screen is under about
  2,200 points wide.

### Added
- **Use AI** switch (Settings → AI and the AI menu). Off: nothing is sent, every brain plays rule-based, commentary
  uses its templates.
- Backends use the shared ids `auto`, `ollama`, `mlx`, `tinyllm`, `tinychat`, `openwebui`, `novagateway`,
  `openrouter`, `openai`; the old saved selection is migrated. New backends: Nova Gateway and OpenRouter.
- Auto mode fails over down a fixed order (Ollama, MLX, TinyChat, TinyLLM, OpenWebUI, Nova Gateway, OpenRouter,
  OpenAI) with bounded retries and per-request timeouts.
- Secure key fields for OpenRouter and OpenAI (Keychain only; the old OpenAI item moves once). Keys are refused
  over http.
- Status everywhere: "Active: … (reachable)", "No backend reachable" or "AI off", plus Test Connection.
- Every model reply is sanitised (reasoning blocks, control characters, length) before the game uses it.
- 42 AI-options tests across all seven categories (`GTNWTests/AIOptionsTests.swift`).

### Removed
- Google Cloud, Azure, AWS and IBM Watson backends. They never worked (Google's URL held a placeholder project id,
  AWS was a stub) and had no key fields. Use OpenRouter.
- Dead AI code that was in no macOS target or never called: `AIBackendManager+Enhanced` (did not compile),
  `+Generation`, `+EthicalGuardian`, `AIBackendStatusMenu`, `EthicalAIGuardian`, `AIProfiler`, `GTNW/AICapabilities/`
  (read an OpenAI key from the environment), the stale root AI status documents, and `Package.swift` (it swept in all
  of `Shared/`, lacked PostgresNIO and never built; the Xcode project is the build).
- README claims for the Living Room, Predictive Intelligence and the other "AI-driven extras": no screen opens them.

## [3.22.5] - 2026-11-10 — Back to the start

### Fixed
- After a game ends (lost or won), New Game returns to the start screen so you choose the next era, president and
  difficulty. It used to drop you straight into a default 2025 game. Closing the leaderboard opened from the result
  screen also lands on the start screen instead of the finished game.

## [3.22.4] - 2026-11-10 — Presidents add up

### Fixed
- The collection achievements (Founding Father, Cold Warrior, Modern President, Time Traveler) count every game
  you have played, not only the current one. Each president played is kept as a hidden `played.<administration>`
  row in the achievements table (local store and Games DB, no schema change). Time Traveler now means every
  administration in the game, not a hard-coded 47.

## [3.22.3] - 2026-11-10 — The game knows who you are

### Fixed
- The president you choose is recorded. Nothing ever filled `presidentsPlayed`, so the Washington, Jefferson,
  Lincoln and other president achievements could never unlock, the leaderboard said "The President", and the play
  log sent Nova an empty leader for U.S. games (a 2025 game as Donald Trump was written up without his name).
  The play log's `leader` now names the U.S. president too.
- Assassination cards use the first title and the bare name from the historical record ("Emperor of Austria", not
  "Emperor of Austria; King of Hungary"), so no card names a nation that does not exist yet.

## [3.22.2] - 2026-11-10 — Crises that belong to their year

### Fixed
- No more cyber attacks on nuclear command in 1814. Each crisis type has a first year (cyber 1990, satellites 1957,
  false alarms 1960, terrorism 1955, nuclear accidents and rogue commanders 1945); random rolls and direct creation
  both respect it.
- Every-era crises (espionage, assassination, unrest, economic collapse, diplomacy) use the year's agencies, titles,
  venues, methods and money: the Secret Service before the CIA, Secretary of War before Defense, the Concert of the
  Powers before the UN, the real head of state of the day as the target.
- Every crisis card is put into its year's words on the way to the desk (EraWords): a 1792 column had a CIA Director
  and DEFCON under Washington. Whole words only, modern years untouched.

## [3.21.1] - 2026-11-06 — A calmer desk

### Changed
- World emergencies: about four a game year (was ten), at most one a turn (was two). When two or more decisions are
  already waiting, a new emergency is posted to the ticker and log as news instead of becoming another card.
- World watch: at most two war / change-of-power decision cards a turn (was four); the rest are still posted as news.

## [3.21.0] - 2026-11-06 — The election cycle

### Added
- **The whole election, by the law of its year** (`ElectionHistory`, `ElectionRules`, `ElectionCycle`): the
  decision to run; the King Caucus (1796–1824), legislatures (1828), conventions (1832+), primaries (1912+, binding
  from 1972) with Iowa (1972+), New Hampshire (1920+) and Super Tuesday (1988+); history's intra-party challengers
  (or one drawn by your unpopularity); running mates (12th Amendment, 1804+); both conventions; the fall campaign
  by era; debates (1960, 1976+; VP 1976, 1984+); October surprises; election night with the popular vote (1824+)
  and the Electoral College (each year's elector count and majority, third parties, popular/electoral splits);
  electors meeting, the count in Congress, inauguration (March 4 → January 20 from 1937); House contingent
  elections; recounts and court fights; midterms every other November with House seat swings.
- **The 22nd Amendment and lame ducks**: historical Presidents start with their real record (Reagan in 1985 and
  Trump in 2025 are in their last term; Truman exempt; Ford limited to one election). A defeated, retiring,
  term-limited or denied President serves until Inauguration Day, then the game ends with its own ending.
- **Always on the calendar**: the top bar counts down to the next election step; every step is on the ticker;
  election decisions jump the crisis queue, are never dropped, and are decided by your staff (and reported) if
  still open on election night. History's nominees are your opponents.
- Election epigraphs (Deuteronomy 1:13, Ecclesiastes 3:1, Proverbs 29:2; Douglas Adams; AFDD 6-0; *I Am the Guard*).

### Changed
- Losing an election no longer ends the game on election night; it ends on Inauguration Day.
- The election-night sheet shows the Electoral College bar, the majority line, third parties and who decided it.

## [3.20.0] - 2026-11-06 — The world watch

### Added
- **World watch** (`WorldWatch`): each turn, after every nation has moved, the world is compared with the last turn.
  Every new war and every change of power (annexation, liberation, new regime) is posted to the ticker and the most
  important (up to four a turn) become decision cards: sanction, arm the defender, broker a ceasefire (ends the war),
  join an ally's war, back a partner, stay out; refuse recognition, sanction, arm the resistance, accept; recognize,
  aid, withhold, back the opposition. Being attacked yourself brings a war-cabinet card.
- **World emergencies** (`EmergencyCatalog`, 75 kinds from a 2021–2026 research sweep): natural hazards, epidemics,
  humanitarian, industrial, infrastructure and cyber, security and economic emergencies strike plausible nations of
  the era (hazard belts in ISO alpha-3; modern kinds wait for their era) about ten times a game year, with
  era-appropriate responses: relief priced in the era's money, airlift and hospital ship, medical teams, refugees,
  technical teams, evacuation, security forces, IMF loans, condolences, or — for adversaries — exploiting the chaos.
- **Crisis queue** (`CrisisManager.pendingCrises`): simultaneous decisions wait their turn instead of being dropped;
  overtaken ones (a war that already ended) are skipped. The crisis card shows how many more are waiting.
- **Epigraphs** (`Quotations`, `EpigraphView`): every crisis, war, change of power, scenario and ending carries a
  quote matched to its subject from the sacred texts, science fiction or military doctrine (verbatim, attributed;
  `Documentation/QUOTATION_SOURCES.md`). Endings show one from each shelf; the log prints each card's quote.
- `CrisisConsequences` gained effects on other nations: two-way relations, stability, military and economy changes,
  ceasefires and joining a war.

### Changed
- Random crises are far more frequent: 60–98% a year by DEFCON, up from 5–50%.

### Tests
- `QuotationTests`, `EmergencyCatalogTests`, `WorldWatchTests` (war and change-of-power detection, the player's own
  wars and annexations excluded, per-turn cap, queue and stale decisions, ceasefire and joining a war, two-way
  relations, aid spending, era gating, the engine's per-turn watch).

## [3.19.0] - 2026-11-05 — Cabinet portraits and techno-thrillers

### Added
- **Period portraits for every historical cabinet** (`CabinetPortraits`, `Shared/Assets.xcassets/Portraits`): 180
  advisors from Washington's cabinet to the second Trump administration, each from their own years in office (Nixon
  as VP is the 1953 Nixon; Bush at the CIA is 1976). Sources are public-domain/CC0 Commons images, face-cropped with
  Vision, background removed, and rendered in a 256-colour SVGA style (298×228) in the classic frame with a role tag.
  They take precedence over the generic Shadow Pack post portraits in the cabinet rail, briefings, advice panels
  and advisor cards; invented advisors fall back as before. Ids two administrations share (`vance`) resolve by
  name (`vance--jdvance`). Generator: `tools/cabinet_portraits` (also renders an EGA variant); credits in
  `Documentation/PORTRAIT_CREDITS.md`.
- **Six techno-thriller scenarios** (`ScenarioDefinition.thrillers`, `isFiction`): Silent Running (1984), Shadow War
  (1989), The Missing Warhead (1992), Narva Gambit (2026), Dark Grid (2026) and Strait of Fire (2027). Original
  plots on period-correct boards with scripted beats; the scorecard shows **objectives** ("YOU MET 2 OF 3
  OBJECTIVES") instead of history, and the scenario list tags them TECHNO-THRILLER.

### Tests
- `CabinetPortraitTests` (every historical advisor has a portrait; shared ids resolve to the right person;
  period-specific roles are distinct images; name-only lookup and fallback), thriller objective and schedule tests.

## [3.18.19] - 2026-10-23 — Air Force (strategic air campaign)

### Added
- **Strategic bombing with a target choice** (`AirForceModel`, `GameEngine.conductStrategicBombing`, AIR CAMPAIGN
  button on an enemy's dossier): once heavy bombers exist (1935), a nation you're at war with can be bombed with a
  chosen aim — **industry** (wrecks war production: GDP, military strength, few civilian dead) or **cities** (area
  bombing: shatters stability and will, mass casualties, heavy world-opinion + ruthlessness cost that rises after
  Additional Protocol I in 1977). Bombers are lost to enemy defences via the existing aircraft pool, and the raid
  saps will on any front. This is the first real air *capability* beyond the old troop-percentage debuff.

## [3.18.18] - 2026-10-23 — National Guard (domestic role)

### Added
- **The National Guard at home** (`GameEngine.callNationalGuard`, button on your own nation's dossier): the Guard
  can be called out on American soil — during a natural disaster it is **relief** (stability + approval rise), and
  otherwise it is **restoring order** (stability rises, unrest falls, but at a political cost). `GuardModel`
  prices that cost by era — routine in the 19th century, explosive in the civil-rights era (Kent State 1970), still
  heavy today — so putting troops in the streets is a real decision, not a free lever. (Previously the Guard existed
  only as an overseas manpower top-up.)

## [3.18.17] - 2026-10-23 — Space Force (phase 2: early warning)

### Added
- **Early-warning satellites** give the President advance launch detection: when your nation is the target of a
  nuclear strike, a warning bird adds missile-defense coverage (`SpaceDefense.coverage`) — even with no SDI, and on
  top of SDI when present — so more incoming warheads are tracked and intercepted. Launchable from the SPACE sheet.
  With no warning satellite the interception path is identical to the prior SDI-only behavior.

## [3.18.16] - 2026-10-23 — Space Force (phase 1: reconnaissance)

### Added
- **A working Space Force** reached from a new **SPACE** top-bar button (from 1957). The President can launch
  satellites (`GameEngine.launchSatellite`), and the constellation is **durable** — it lives in the Codable shadow
  state (`ShadowState.satellites`), unlike the legacy `GameSystems` space layer which was never persisted and never
  actually launched anything.
- **Reconnaissance satellites sharpen the National Intelligence Estimate**: a recon bird in orbit raises
  `IntelligenceModel.confidence` (+0.12, capped 0.95), so a foreign power's forces read as a tight/confirmed figure
  instead of a wide guess. Early-warning, GPS and comms ride on the same framework in later increments.

### Notes
- Audit finding behind this: the five services are modeled very unevenly — Navy and ground forces are deep, Air
  Force is a thin combat modifier, National Guard is overseas-manpower only, and space was inert scaffolding. This
  is the first durable, wired space capability; Air Force and Guard gaps remain on the roadmap.

## [3.18.15] - 2026-10-23 — First-run tutorial

### Added
- **A first-run tutorial** (`TutorialSheet`): a five-step walkthrough of the Situation Room — the map and dossiers,
  the National Intelligence Estimate, the escalation ladder and result box, the home-front top bar, and the ways to
  win (including "The Good Life"). Shown once on first run (`@AppStorage` "seen" flag, a per-device UI preference)
  and reopenable any time from a new **HELP** button in the top bar.

## [3.18.14] - 2026-10-23 — Natural disasters

### Added
- **Natural disasters** (`CrisisEventType.naturalDisaster`): hurricanes, earthquakes, pandemics, wildfires and
  floods now strike at home as crisis events, rolled each turn in the shadow loop (≈4%/yr, scaled to turn length).
  Each offers a choice — mobilize full federal relief (−$8B, +approval), a measured state-led response, or downplay
  it (−approval) — reusing the whole crisis UI and resolution path.

### Fixed
- **Crisis consequences now actually apply.** `CrisisConsequences.approvalChange`, `economicImpact` and
  `militaryImpact` were declared on every crisis option but silently ignored by `applyConsequences`, so a crisis's
  stated approval/economic cost never happened. They now land (approval → popularity, economicImpact → spendable
  funds, militaryImpact → military strength), which also makes the existing false-alarm/coup/etc. crises bite as
  their text always claimed.

## [3.18.13] - 2026-10-23 — Factbook

### Added
- **A FACTBOOK reference tab** (top bar → `FactbookSheet`) with three pages: **Nations** (every live country's flag,
  region, government and leader), **Warheads** (each `WarheadType`'s era window and tradeoff, live ones highlighted),
  and **Tactics** (the whole `DirtyTactics` catalog by group, each with its era window and current legal status).
  All of it is data the game already held; the factbook just surfaces it in one browsable place.

## [3.18.12] - 2026-10-23 — "The Good Life" victory (guns vs. butter)

### Added
- **A domestic victory path** (`VictoryType.prosperity`, 1400 pts): win by holding national quality of life ≥ 75
  **and** approval ≥ 60 **and** a military budget under 25% of federal spending, unbroken for eight years. The run
  is tracked each turn (`GameEngine.updateProsperity` → `ShadowState.prosperousSince`, cleared the instant any
  condition breaks) and `VictoryChecker.isGoodLife` is pure + tested. Military share reads the real
  `FederalBudget` (defense ÷ total spending), so slashing defense to fund social programs is a genuine strategy.

## [3.18.11] - 2026-10-23 — Action-result pop-up

### Added
- **See what your order did.** After the President chooses a course of action (state visit, sanctions, a strike —
  anything routed through `performAdvisedAction`), a result box (`ActionResultSheet`) shows the order, who it was
  aimed at, and the outcome lines it produced, with a ✓/✗/ℹ header for success, failure (an error was logged), or
  no visible change. The engine captures the new log the action wrote (`GameEngine.actionResult`,
  `reportActionOutcome`), so the box always reflects what actually happened.

## [3.18.10] - 2026-10-23 — National Intelligence Estimate

### Added
- **The enemy's forces as a range, not a number** (`IntelligenceModel`, shown in the `CountryDossier`): a new
  NATIONAL INTELLIGENCE ESTIMATE block reports a foreign power's military strength (and, from 1945, its warhead
  count) as an estimate band tagged LOW / MODERATE / CONFIRMED. Confidence rises with the era's collection —
  attachés and newspapers → aerial photography → the U-2 and reconnaissance satellites (1960) → modern
  multi-source intelligence — so a 1890 estimate is wide and a modern one is exact. The band is centred on the
  true value (the game states how sure you are rather than lying to you).

## [3.18.9] - 2026-10-23 — Era intervention mood (war-weariness by decade)

### Added
- **The decade's appetite for foreign war** (`EraMood.interventionMood(year:)`): a cost multiplier on
  war-weariness, below 1 in jingoist eras (the 1898–1918 imperial high tide, WWII unity) and above 1 when the
  public recoils (the isolationist 1930s, Vietnam ×2.2, the post-9/11 forever wars). Wired into the per-turn
  casualty approval drain in `ShadowSimulation`, so identical losses cost a Vietnam-era President far more
  approval than a 1943 one. Complements `ExpansionModel.politics` (territorial mood) and `EraMood.nuclearTaboo`.

## [3.18.8] - 2026-10-23 — Warhead-type picker

### Added
- **Choose your warhead** on a nuclear strike (`SituationRoomView` strike sheet): when more than one
  `WarheadType` exists in the current year, a WARHEAD picker appears beside the force-size step with a one-line
  tradeoff (`WarheadType.tradeoff`). The choice threads through `performAdvisedAction` →
  `executeShadowPresidentAction` → `launchNuclearStrike(type:)`. Defaults match the old behaviour (neutron for a
  tactical strike where it exists, else the era's standard warhead), so nothing changes unless you pick.

## [3.18.7] - 2026-10-23 — Dirty-arsenal expansion

### Added
- **Six new dirty tactics** in `DirtyTactics.swift`, each era-gated with real legal periods and in-game effects:
  **expanding (dum-dum) bullets** (1897; Hague Declaration III 1899), **cluster munitions** (1943; Convention on
  Cluster Munitions 2010), **depleted-uranium rounds** (1991), **blinding laser weapons** (1980; CCW Protocol IV
  1998), **CS riot gas as a weapon of war** (1959; CWC 1997), and **thermobaric / fuel-air bombs** (1969). They
  surface automatically through the existing dirty-tactics UI. Cluster and DU leave lingering aftermath (unexploded
  submunitions, contamination claims). Weapons already in the catalog (napalm, flamethrowers, landmines, scorched
  earth, defoliants, smallpox blankets) were **not** re-added.

## [3.18.6] - 2026-10-22 — Civil War: period WMD gate

### Added
- **Early WMD in the Civil War** (`ScenarioDefinition.allowsEarlyWMD`, honored in `PresidentialAction.isAvailable`):
  a scenario can lift the WMD era-gate, and the 1861 Civil War does — you can wage **chemical and biological
  warfare** in-period, anachronistically, as requested. Other scenarios are unaffected (the historical dates still
  apply). Civil War Increment C — completes the trilogy (split + scenario + side select → foreign recognition → WMD).
## [3.18.5] - 2026-10-22 — Civil War: foreign recognition

### Added
- **Pleading for foreign intervention** (`CivilWarRecognition`, `processCivilWarRecognition` each turn in the 1861
  scenario): Britain and France now weigh recognizing a side and, once swayed enough, back it with arms, credit and
  ships (relations swing + a war-support and military boost to the recognized side). A power leans toward whichever
  side has **courted it more** (so you sway it with ordinary diplomacy — improve relations, send aid), under
  **European cotton pressure that builds the longer the war drags** (the Confederacy's King Cotton gamble), tilted by
  **who is winning** (a faltering Union invites recognition). The decisive foreign help the President pleads for —
  Civil War Increment B.
## [3.18.4] - 2026-10-22 — Civil War mode (play either side)

### Added
- **American Civil War, 1861** (`confederacy()` template, 1861–1865 split in `countriesForYear`, the
  `civilWar1861` scenario, and a `player` side param on `ScenarioLoader.makeGameState` / `GameEngine.startScenario`):
  a new scenario starting at Fort Sumter (Apr 12, 1861) with the Union (USA) and the Confederacy (CSA) at war from
  turn one. The CSA secedes only for 1861–1865; the Union remains the continuing state (ahead on industry, the
  CSA on early morale). Pick your side at launch — **Play the Union (Lincoln)** or **Play the Confederacy (Davis)**
  — via a picker in the scenario list. Britain and France start leaning toward recognition (the King Cotton gamble),
  with First Bull Run and the Emancipation Proclamation as scripted beats. (Increment A; foreign-recognition
  diplomacy and the period WMD gate to follow.)
## [3.18.3] - 2026-10-22 — The nuclear taboo

### Added
- **Era public mood: the nuclear taboo** (`EraMood`, applied in `launchNuclearStrike`): using the bomb now costs
  the President approval scaled by *when* and *how*. The taboo rises across the decades — cheap in the 1945–49
  monopoly (×0.3), forming through Korea and the H-bomb (×1.0), near-unthinkable at the Cold War peak (×2.5),
  ruinous after (×4.0) — and the context matters: retaliation after being hit is cheapest (×0.3), a war you're
  already in is moderate (×0.7), an unprovoked peacetime first strike is dearest (×1.5, even in 1945). So Truman
  ending a war pays little, a MacArthur-style first use is costly, and a 2025 first strike ends a presidency.
  (Territorial-expansion opinion by era already lives in `ExpansionModel.politics`.)
## [3.18.2] - 2026-10-22 — Nuclear realism: fission, fusion, neutron

### Added
- **Warhead generation** (`WarheadType`, applied in `launchNuclearStrike`): a nuclear strike now scales by the
  warhead's physics, era-gated to history. **Fission** (atomic, kilotons) from 1945; **thermonuclear** (fusion /
  H-bomb, megatons) from 1952 — ~8× the casualties and far more blast and lasting fallout; **neutron** (enhanced
  radiation, 1981–1992) — kills people (1.8×), spares the buildings (0.15× blast), leaves little lasting
  fallout (0.3×). Strikes default to the era's standard warhead (so a 1945–51 exchange is a survivable kiloton
  affair and a post-1952 one goes apocalyptic), and a tactical nuke in the 1981–92 window is a neutron strike.
  The Nuclear Tomahawk (W80) and the neutron bomb already existed as developable programs in `ProhibitedWeapons`;
  this makes the warhead *type* actually change what a strike does.
## [3.18.1] - 2026-10-22 — Call for statehood

### Added
- **Call for Statehood** (`OccupationModel.usTerritories` / `availableTerritories`, `GameEngine.petitionDomesticStatehood`,
  `StatehoodSheet`, Situation Room → Statehood): as the U.S. President you can petition Congress to admit a real U.S.
  possession — **District of Columbia, Puerto Rico, Guam, U.S. Virgin Islands, American Samoa, Northern Mariana
  Islands** — as a state. Each becomes available from the year the U.S. actually held it (DC 1790; the islands
  1898–1986); Congress's odds use its support and the territory's base stability (DC and PR are the contentious
  ones); success adds a star to the flag via the existing `statesAdmitted` ledger. The domestic counterpart to the
  conquered-territory statehood vote.

### Fixed
- **Region map zoom** (`VectorWorldMap.regionRect`): switching the map to **Region** did nothing — the old code
  built a min/max longitude box from the region's countries, but regions crossing the ±180° antimeridian (North
  America's Aleutians, Asia's Russia, Oceania's Pacific islands) produced a ~300°-wide box that tripped the
  "width > 200 → show the whole world" guard, so Region view never zoomed. Now each of the 7 regions has a curated,
  antimeridian-safe framing box.

## [3.18.0] - 2026-10-22 — Nova's verdict, favored nations, and the case for war

### Added
- **Nova's end-game roast** (`NovaCommentary.roast*`, `GameEngine.generateEndGameRoast`, shown on `VictoryScreen`):
  when a game ends Nova delivers one sardonic, fact-specific post-mortem of how you lost or scraped a win — outcome,
  turns survived, strikes launched and casualties feed the line. A deterministic template shows at once; the local AI
  backend (Ollama/MLX) replaces it with its own when available. Ephemeral (`GameState.novaRoast`, never saved).
- **Give Most Favored Nation** (`PresidentialAction.mostFavoredNation`): a Treaties action targetable at any country
  that grants MFN trade status — +25 relations and a two-sided trade boost; a cooperative act.
- **Make Case for War** (`PresidentialAction.makeCaseForWar`, `CongressModel.rally`): a Military action that rallies
  public war support and congressional backing against a target, raising the odds a declaration or AUMF passes.
  Diminishing returns (each speech closes a fraction of the gap to 100) and a relations hit keep it honest.

## [3.17.6] - 2026-10-21 — Dirty tactics: the AI villains, and the record of the age

The last release of the 3.17 series. The President is not the only one who fights dirty, and the game keeps the
record.

### Added
- **The record of the age** (`WorldPolitics.atrocities`, `processWorldAtrocities`, run once a game year with the era
  sync): twenty-seven dated entries for what other powers did and what the age was built on, each firing on its real
  date when the power is on the board and still following history. The two Opium Wars, the Congo Free State and
  Casement's report of 1904, the Boer War camps, the Herero and Nama 1904–08, the Armenian deportations from
  24 April 1915, unrestricted submarine warfare in 1917, the Rif, Mukden 1931, the Holodomor, Unit 731, Ethiopia
  1935–36, Guernica, Nanjing, Gleiwitz, the Blitz, the Holocaust, Operation Bernhard, Operation Greif, the Khmer
  Rouge, and Rwanda — and, as context and as the end of it, the slave economy of the early eras, Britain's Slave
  Trade Act 1807, the U.S. import ban of 1808, abolition in the British Empire in 1833, the Emancipation
  Proclamation of 1 January 1863 and the Thirteenth Amendment of 6 December 1865. An atrocity costs its actor
  world opinion; abolition blames nobody. Play event `world_atrocity`; `worldStats` gains `atrocities`.
- **Computer-run powers fight dirty** (`processAITactics`, in `processWorldPolitics`): a power at war may reach for
  the same catalog the President uses, restricted to what its era allows and to tactics aimed at a nation. The rate
  scales with difficulty (`WorldPolitics.activity`); the effect is about a third of the President's own order; the
  world's opinion of the actor falls by the same treaty cost the President would pay. Play event `ai_tactic`;
  `worldStats` gains `aiTactics`.
- **THE RECORD OF THE AGE** on the Records screen, above Nova's lines.

### Changed
- **Profiling**: with the whole 3.17 series in the turn loop — the dirty-tactics pass, the stances, the aftermath
  queue, the hired contingents, the AI tactics and the yearly record — a full 2025 Nightmare end-turn measures
  0.20–0.46 s (the high one is the year's era sync) and a 1789 Nightmare end-turn 0.014–0.040 s in a Debug build on
  the Studio, inside the 1 s budget measured in 3.16.2 and no slower than it. A performance test holds the line
  from both ends with twenty queued aftermath costs.
- **README and CHANGELOG**: the 3.17 series is written up as one feature, grouped by theme, with every era window
  and treaty in one place.
- 11 tests across all seven categories (668 total, single muted run); snapshots in `Screenshots/3.17.6/`.

### Deliberately not in the game
- There is still no player action for chattel slavery or slave labour, and none for genocide or ethnic cleansing.
  Both are in GTNW only as history and as what other powers do, and a test enforces it: no tactic is named for
  them, and none of the recorded genocides has a matching tactic id.

## [3.17.5] - 2026-10-21 — Dirty tactics: the sea, and what is left on the ground

### Added
- **The sea and other group** (`DirtyTactics.sea`), the last of the six:
  - **Press gangs** (1789–1835, legal by custom): crews taken off merchant decks, 20K men per scale point on top of
    the era's manpower tables. The Royal Navy took four men off USS *Chesapeake* on 22 June 1807, and impressment
    was one of the causes the United States gave for the war of 1812. Somebody always claims the men were his.
  - **Unrestricted submarine warfare** (a stance, 1915–; legal → London Naval Treaty Part IV 1930 → the London
    Protocol 1936 → Rome 2002): Germany's war zone of 4 February 1915 and the resumption of 1 February 1917; the
    American order of 7 December 1941. It takes 14% of an island enemy's output a year — and a neutral merchantman
    goes down about every other year, which costs that neutral's goodwill.
  - **Hired foreign troops** (1789–, legal → AP I Art. 47 1977 → the UN Mercenary Convention 2001, which the United
    States is not a party to): Britain hired some 30,000 German auxiliaries from Hesse-Kassel, Brunswick and others
    from 1776 and paid their princes a subsidy. 30K men per scale point on top of your cap, for a fee — and **their
    sovereign has a say**: he will not lend to a nation he dislikes or is fighting, and `processHiredTroops`
    recalls the regiments when relations fall below −20 or he joins the other side.
  - **Mines and booby traps** (1862–, legal → CCW Protocol II 1983 → Ottawa 1999, which the United States never
    joined): Gabriel J. Rains's land torpedoes at Yorktown in May 1862. They hold a line cheaply and then kill
    farmers and children every year for thirty years (a lingering `TacticAftermath`).
  - **Firebomb the cities** (a stance, 1937–; legal, because the 1923 Hague Rules of Air Warfare were never adopted
    → AP I 1977, unratified by the United States → Rome 2002): Guernica on 26 April 1937, the Blitz from September
    1940, Dresden on 13–15 February 1945, and the Tokyo raid of 9–10 March 1945, sixteen square miles and about
    100,000 dead in a night.
- **`ShadowState.pressedTroops` and `hiredContingents`**: men outside the era's manpower tables, added to
  `AttackSizing.troopPool` so they really are on top of the cap.

### Changed
- 11 tests across all seven categories (657 total, single muted run); snapshots in `Screenshots/3.17.5/`.

## [3.17.4] - 2026-10-21 — Dirty tactics: deception

### Added
- **The deception group** (`DirtyTactics.deception`):
  - **Manufactured pretext** (1789–, legal → UN Charter Art. 2(4) 1945 → Rome Statute 2002): the Mukden incident of
    18 September 1931, the Gleiwitz raid of 31 August 1939, Operation Northwoods — proposed by the Joint Chiefs in
    March 1962 and refused — and the Gulf of Tonkin attack of 4 August 1964 that never happened, three days before
    the resolution. **It counts as a casus belli Congress accepts** (`pretextBonus`, added to
    `CongressModel.casusBelli` in `authorizationOdds`) until it is exposed; exposure annuls the authorization it
    bought, takes 20 congressional support and 30 war support, and brings articles of impeachment.
  - **Yellow journalism** (1895–, legal): Hearst's *Journal* and Pulitzer's *World* from 1895, the de Lôme letter
    and the *Maine* of 15 February 1898. War support and approval now; an exposé takes both back.
  - **Enemy uniforms** (1789–, legal → Hague IV Art. 23(f) 1907 → perfidy under AP I 1977 → Rome 2002): Operation
    Greif in the Ardennes, December 1944. Momentum on a front, and men shot when it comes out.
  - **Counterfeit the enemy's currency** (1789–, legal → the 1929 counterfeiting convention, in force 1931): the
    forged Continental dollars printed in New York in 1776–79 and Operation Bernhard's £132 million from
    Sachsenhausen, 1942–45. Cash for the President, output and stability out of the enemy.
  - **The opium trade as state policy** (1789–, legal → the Hague Opium Convention 1912 → the Single Convention
    1961): the two wars of 1839–42 and 1856–60, after which the Convention of Peking legalised the trade.
- **Drug operations are a real verb now** (`runDrugOperations`): the existing `drugOps` covert action pays into the
  President's funds and costs the target stability and goodwill — and while the opium trade is state policy against
  that country it runs at three times the scale. Play event `drug_operations`.
- **`applyExposureExtra`**: the particular ruin a particular lie brings, beyond the treaty price.

### Changed
- 10 tests across all seven categories (646 total, single muted run); snapshots in `Screenshots/3.17.4/`.

## [3.17.3] - 2026-10-21 — Dirty tactics: civilians and land

### Added
- **The civilians and land group** (`DirtyTactics.civilians`):
  - **Reconcentration camps** (1896–, legal → Hague 1907 → Geneva IV Art. 49 1949 → Rome 2002): Weyler's order in
    Cuba of February 1896, J. Franklin Bell in Batangas from December 1901, and the British camps of 1900–02 in
    which some 28,000 Boers and at least 14,000 Black Africans died. The insurgency in a territory collapses; the
    death rates are published two years later.
  - **Forced removal** (1830–, lawful under the Indian Removal Act of 28 May 1830 and against *Worcester v.
    Georgia* 1832 → Hague 1907 → Geneva IV Art. 49 1949 → Rome 2002): the Cherokee removal of 1838–39, about 16,000
    people moved and some 4,000 dead on the way. The land goes quiet because the people are no longer on it.
  - **Internment** (1942–, lawful under Executive Order 9066 and *Korematsu* 1944 → the Non-Detention Act 1971 →
    Rome 2002): war support and calm at home now; the Civil Liberties Act of 10 August 1988 — an apology and
    $20,000 a survivor, about $1.6B — forty-six years later.
  - **Maximum extraction** (1789–, legal → Hague IV Art. 52 1907 → Geneva IV Art. 55 1949 → Rome 2002): the Congo
    Free State's rubber quota under Leopold II, 1885–1908, and Roger Casement's report of 1904.
  - **Coercive interrogation** (1789–, legal → Lieber Code Art. 16 1863 → Geneva 1949 and the Convention against
    Torture → Rome 2002): the water cure in the Philippines in 1900–02 and Major Edwin Glenn's court-martial in
    1902, France in Algiers in 1957, enhanced interrogation after 2001 and the Senate's findings of December 2014.
    Half the time the prisoner's answer checks out; half the time it is worth nothing.
- **`ExtractionRate.maximum`**: a fifth rate, ×4 income, +50 insurgency, −6 stability a month, −10 world relations
  a year, and the same revolt risk as Plunder. It is reached only through the DIRTY TACTICS panel, so `setExtraction`
  refuses it and the ordinary rate buttons (`ExtractionRate.ordinary`) do not offer it.

### Changed
- A territory revolts under any rate with an insurgency shift of 30 or more, not only Plunder.
- 11 tests across all seven categories (636 total, single muted run); snapshots in `Screenshots/3.17.3/`.

### Deliberately not in the game
- Forced removal here is the historical removal policy and nothing more. There is still no player action for
  genocide or ethnic cleansing, and none for slavery or slave labour.

## [3.17.2] - 2026-10-21 — Dirty tactics: starvation and supply

### Added
- **Stances** (`setStance`, `processTacticStances`): a tactic that stays in force until it is lifted instead of
  being ordered once. It does its work every turn, pays 35% of its full price a year while it runs (a standing
  policy is nobody's secret), and lapses by itself when its conditions go.
- **The starvation and supply group** (`DirtyTactics.starvation`):
  - **Scorched earth** (1789–, legal → Lieber 1863 → Hague 1907 → Geneva 1949 → AP I Art. 54 1977 → Rome 2002):
    Russia ahead of Napoleon in 1812, Sheridan in the Shenandoah in 1864, British farm burning from 1900. Takes the
    enemy's supply, his output and his will.
  - **Starvation blockade** (a stance on a blockade you already have; legal under the Declaration of Paris 1856 →
    restricted Geneva IV 1949 → banned AP I 1977 → Rome 2002): stop food and fertiliser, not only war material. The
    Union's Anaconda plan from 1861; the British blockade of Germany from 1914 until the Versailles signature in
    June 1919, which the German Board of Public Health blamed for 763,000 deaths. It bites 10% of output a year and
    lapses the moment the blockade is lifted.
  - **Destroy the herds** (1868–1884, legal — a Texas bill to stop it was vetoed in 1875): the commercial hide hunt
    that took the southern herd in 1872–74 and the northern by 1883. Resistance on a people's land ends in hunger.
  - **Requisition the harvest** (1789–, legal → Lieber 1863 → Hague Art. 52 1907 → Geneva IV Art. 55 1949 → Rome
    2002): one and a half times a levy out of an occupied territory now, famine and the relief appeals a year later.
  - **War-profiteering contracts** (1861–, legal → Pure Food and Drug Act and Meat Inspection Act 1906): the Army's
    canned and chemically treated beef of 1898 that Nelson A. Miles called embalmed and the Dodge Commission sat on
    through the winter of 1898–99. Cash and kickbacks at once, your own men sick on the front, and a commission of
    inquiry eighteen months later that opens impeachment hearings.
- `exposureBonus`: federal food inspection after 30 June 1906 multiplies the chance a ration scandal comes out by
  2.5. The only per-tactic modifier in the model, and it is there because the law really changed.

### Changed
- The panel shows PUT IN FORCE / LIFT IT for a stance and IN FORCE while one runs; its pickers use a light label
  colour so the unselected options are legible on the dark panel in both skins.
- `profiteer_contracts` finds the front the United States is actually on, whether as attacker, defender or ally.
- 11 tests across all seven categories (625 total, single muted run); snapshots in `Screenshots/3.17.2/`.

## [3.17.1] - 2026-10-21 — Dirty tactics: incendiaries by era

### Added
- **The incendiary group** (`DirtyTactics.incendiary`), six ways to set fire to the enemy, each in its real window:
  - **Heated shot** (1789–1865, legal): round shot heated in a furnace, as at Gibraltar in 1782 and in coastal forts
    until iron hulls and explosive shell ended it. Costs the enemy's navy and his waterfront trade.
  - **Congreve rockets** (1805–1870, legal → Lieber Code 1863): in service from 1805 — Boulogne 1806, Copenhagen
    1807, Fort McHenry September 1814, a U.S. rocket battery at Veracruz 1847. They cannot be aimed, which is the
    point.
  - **Incendiary shells and arson** (1861–1945, legal → Lieber 1863 → Hague 1907 → Geneva IV Art. 53 1949): the
    "Greek fire" shells fired into Charleston from the Marsh Battery in August 1863, and the Confederate attempt on
    the New York hotels of 25 November 1864. The only incendiary one man can do quietly, so the only one with a
    covert option. The panel notes that **Byzantine Greek fire, first used in 672, predates the game and its recipe
    was lost**.
  - **Burn the towns** (1789–, legal → Lieber 1863 → Hague 1907 → Geneva 1949 → Rome Statute 2002): Washington on
    24 August 1814, Atlanta in November 1864, Columbia in February 1865, the Shenandoah through September and
    October 1864. The heaviest blow to an enemy's output, stability and will — and an army cannot do it quietly.
  - **Flamethrowers** (1915–, legal → CCW Protocol III 1983): Hooge, 30 July 1915; the M1A1 and M2 across the
    Pacific from 1943. They push the assault on whichever front the United States is fighting.
  - **Napalm and white phosphorus** (1942–, legal → CCW Protocol III 1983 → Rome Statute 2002): Fieser's work at
    Harvard in 1942–43, in combat from 1944.
- `burnTarget` and `frontBlow`: shared benefit helpers over the existing country and War Room front models.
- Nova has lines for fire.

### Changed
- The DIRTY TACTICS panel gains a group picker now there is more than one group, and opens on a chosen group.
- 11 tests across all seven categories (614 total, single muted run); snapshots in `Screenshots/3.17.1/`.

## [3.17.0] - 2026-10-21 — Dirty tactics: early chemical and biological

The first of seven releases that let the President fight dirty and let the game judge him for it — but only if he
is caught. Jordan's rule: **it's only illegal if you get caught.**

### Added
- **`DirtyTactics`** (`DirtyTactics.swift`), the frame every later group plugs into. Each tactic carries:
  - a **real era window** (`from` / `to`), with a research programme able to pull something earlier only where the
    era's technology plausibly allowed it;
  - a **legal status by era** (`LegalStatus`, reused from the 3.6.0 weapons catalog) that tightens with the real
    treaties, and the treaty line that did it;
  - an **open or covert** choice. `discoveryChance` = 6% × the era (`eraExposure`: a partisan press before 1850, a
    mass press to 1915, aerial reconnaissance and correspondents to 1960, satellites to 1990, modern intelligence
    after), × the crowd in on it (√ the hundreds involved), × the scale ordered (Probe / Standard / Overwhelming),
    capped at 90%;
  - the **consequences on discovery**: the 3.6.0 treaty cost (relations with the target and the world, allies,
    ruthlessness, approval, sanctions, impeachment hearings) plus a quarter again for the cover-up, and a
    **war-crimes tribunal** roll in the eras that have one (none before Nuremberg, 10% to 1993, 20% to 2002, 35%
    under the Rome Statute). A covert use always costs a fifth of its ruthlessness, because the men who did it know.
- **Five tactics** (`DirtyTactics.chemical`):
  - **Crude war-gas programme** (1880–, legal → Hague 1899 → Geneva Protocol 1928 → CWC 1997): four years and $12B
    of industrial chemistry to put chlorine and phosgene in shells before 1917. It delivers a real stockpile the
    weapons catalog then prices as usual. **A 1790s programme is refused with the reason** — electrolytic chlorine
    plants date from the 1890s, and no money moves that.
  - **Contaminated goods** (1789–, legal → Lieber Code 1863 → Hague 1899 → Geneva 1949): the Fort Pitt precedent of
    June 1763, correctly attributed to British officers. Low, random effectiveness, and a 35% chance the sickness
    crosses back into American camps and towns.
  - **Gas against a resisting people** (1920–; the Rif 1921–27, Ethiopia 1935–36): resistance collapses on a
    people's land, so it is cheaper to take afterwards (`shadow.resistanceBroken` feeds `claimIndigenousLand`).
  - **Human-subject biological programme** (1932–; Unit 731 at Pingfang, 1932–45): three years to a biological
    arsenal, 30 hundred people in on it, and no political survival if it comes out.
  - **Defoliants** (1961–; Operation Ranch Hand, Jan 1962 – Jan 1971, about 20 million gallons): the enemy loses his
    cover, his harvest and 4% of his output per scale point — and the dioxin bill arrives twenty years later
    (`TacticAftermath`).
- **Delayed costs** (`TacticAftermath`): a cost queued for a date years away, applied by `processDirtyTactics`, and
  able to repeat yearly until its window closes.
- **DIRTY TACTICS panel** (`DirtyTacticsSheet`, top-bar **TACTICS**): the era's tactics with legal status, the
  treaty behind each, the covert risk at the chosen scale, OPENLY / IN SECRET buttons — and the tactics the era
  cannot do yet, with the reason.
- **Hall of Infamy**: two records, *most dirty tactics ordered* and *most tactics exposed*.
- **Nova** has lines for an exposure and for the chemical trade.
- Play events `tactic_used`, `tactic_exposed`, `tactic_tribunal`, `tactic_program_started`, `tactic_program_ready`,
  `tactic_program_discovered`, `tactic_aftermath`.

### Changed
- `PresidentialAction.isAvailable(on:in:)` takes the game state, so a programme the President ran himself can put
  chemical or biological weapons on the board before history did. Without it only the historical dates count.
- 13 tests across all seven categories (603 total, single muted run); snapshots in `Screenshots/3.17.0/`.

### Deliberately not in the game
- No player action for chattel slavery or slave labour, and none for genocide or ethnic cleansing. Both stay as
  history and as things other powers do.

## [3.16.2] - 2026-10-20 — Historical absorptions; polish

### Added
- **Historical absorptions** (`processAbsorptions`, in the yearly era sync): a nation still following history is
  absorbed on the real date into the nation that took it, when that nation follows history too. Nations the era
  board drops (Korea 1910, the Baltic states 1940) go to the owner history gave their land; `WorldPolitics.absorptions`
  covers the rest (the third partition of Poland 1795, the Anschluss 1938, Czechoslovakia and Poland 1939). They are
  restored on their historical dates or when the era board brings them back (`shadow.historicalAbsorptions`). A target
  allied with the player or under a defence treaty becomes a crisis instead: the absorber declares war and the target
  appeals to Washington. Play events `nation_absorbed`, `annexation_crisis`. Hawaii and Texas aren't separate lands
  on the map, so they don't apply.

### Changed
- **Profiling**: a full 2025 Nightmare end-turn takes about 0.25 s (0.5 s at worst, on the year's era sync) and a
  1789 Nightmare end-turn about 0.02 s in a Debug build on the Studio, under the 1 s budget, so no optimisation was
  needed; a performance test now holds the line.
- **README**: an overview of the 3.x series, features grouped by theme (fighting a war, land and empire, the world
  around you, scenarios, peace) instead of one release-ordered list, a refreshed introduction and testing section.
- 8 tests across all seven categories (590 total, single muted run); snapshots in `Screenshots/3.16.2/`.

## [3.16.1] - 2026-10-20 — Mid-game foundings; commentary on the AI phase

### Added
- **Mid-game foundings** (`processFoundings`, in the yearly era sync): a nation new to this year's era board
  (`shadow.eraBoardIDs` remembers last year's) is founded with its historical government and relations when its land
  is still with its historical owner (colony, dependency or nobody). Successor states absorb constituent lands still
  on their historical path (`WorldMapData.historicalOwners`). Land taken by the player or a computer-run power gets an
  independence movement instead (unrest +20, stability −10). Play events `nation_founded`, `independence_movement`;
  `worldStats` gains `foundings` and `transitions`.

### Changed
- Nova's commentary runs after the AI phase (`endTurn`), on everything new that turn, so AI nuclear strikes and war
  declarations are included; the limits are unchanged (one line, or up to two flash events).
- 9 tests across all seven categories (582 total, single muted run); snapshots in `Screenshots/3.16.1/`.

## [3.16.0] - 2026-10-20 — Peace victories

### Added
- **`PeaceModel`** (`PeaceModel.swift`): four peace paths with progress (`progress`, `PeacePath`): treaty network
  (35% of nations) → Master Diplomat, alliance leadership (largest bloc, at least max(8, 20%)) → **Leader of the Free
  World** (new, 1100), economic dominance (30% of world output, era-relative from `shadow.startOutputShare`, and the
  largest economy) → Economic Tycoon, Nobel moments (three peaces brokered) → **Nobel Laureate** (new, 1300). All need
  the player at peace, no nuclear weapon used and five years in office.
- **Broker peace** (`brokerPeace`): one action, odds from both sides' relations with the player; success ends the war,
  counts a Nobel moment and adds approval. Play event `peace_brokered`.
- **PEACE** panel (`PeaceSheet`): progress bars, what's missing, and up to five wars elsewhere to broker.
- **Peace scoring** (`GameScore.peaceBonus`): treaty partners ×25, Nobel moments ×200, years at peace ×10, output
  share ×1000.

### Changed
- Proposing or signing a treaty and non-aggression pacts now record a treaty (once per pair and type).
- Peace Maker and WOPR's Choice depend on the player's own record (`shadow.playerWarsStarted`, at peace now) instead
  of every war on Earth having ended, which the living world made impossible.
- The old Master Diplomat (alliances with 80% of nations) and Economic Tycoon (GDP above all others combined) checks
  are replaced by the paths above.
- 9 tests across all seven categories (573 total, single muted run); snapshots in `Screenshots/3.16.0/`.

## [3.15.0] - 2026-10-20 — Nova's commentary, the Hall of Infamy, era transitions

### Added
- **Nova's live commentary** (`NovaCommentary.swift`): `processCommentary` after each Shadow turn picks the turn's
  biggest notable headline (or up to two flash events) and posts a deterministic template line to the ticker and
  `shadow.novaLines`; a live generator wired to `AIBackendManager` (two attempts via `Retry`) replaces it with
  Nova's own line when it answers cleanly. Prompts carry only the date, the player's country and the headline;
  `clean` keeps one plain line and drops links, addresses and markup. Setting: "Nova's live commentary"
  (`GTNW.novaCommentary`). Play event `nova_commentary` with the source.
- **The Hall of Infamy** (`HallOfInfamy`, `InfamyRecord`): seven personal records kept across sittings in local
  defaults (a throwaway suite under XCTest) and as `record_set` play events; beating an earlier sitting's record is
  announced. **RECORDS** button and `RecordsSheet`.
- **Era transitions** (`processEraTransitions`): once a game year, nations still following history take the era's
  name, government, flag and alignment (from `GameState.eraBoard(year:)`); a nation whose government something else
  changed, or that was conquered, stops following history (`shadow.eraDiverged`). Play event `era_transition`.
  `Country.flag` is now mutable.
- 15 tests across all seven categories (564 total, single muted run); snapshots in `Screenshots/3.15.0/`.

## [3.14.1] - 2026-10-20 — Independent Africa, the Balkan states, AI territories with stakes

### Fixed
- **Ethiopia was never unclaimed**: the Ethiopian Empire is on the board from 1789 (Italian East Africa 1936–41).
  Liberia is a state from 1847 and Madagascar's Merina Kingdom until the French conquest of 1896
  (`WorldCountriesDatabase.independentAfrica`). Morocco and Egypt were already era-correct.
- **West and East African states**: the Ashanti Empire (to 1901), the Hausa kingdoms and Sokoto Caliphate (to 1903)
  and the Sultanate of Zanzibar's coast (under Oman to 1856, to 1885) are peoples' land, followed by the Gold Coast,
  Nigeria Protectorate, German East Africa and Tanganyika as colonies. Land with a pre-state status is never also
  unclaimed.
- **The Balkans**: Serbia from 1817 (Principality; Kingdom 1882), Greece from 1829 (Kingdom), Montenegro and Romania
  from 1878 (Kingdom of Montenegro 1910, of Romania 1881), Bulgaria from 1878 (Principality; Kingdom 1908); Macedonia
  and Kosovo pass from the Ottomans to Serbia in 1913. The Serbo-Turkish, Serbo-Bulgarian and Balkan wars join the
  rivalries.
- Niue and the Cook Islands stay British until New Zealand is on the board.

### Added
- **AI territories with stakes** (`processAITerritories`): AI-held land uses the player's occupation model with thin
  colonial garrisons (60% of need), pays the owner the same `annualIncome`, and may revolt (unrest above 70, 30% a
  year). AI land ramps up from its claim date. `worldStats` gains `revolts` and `aiIncomeCents`.
- 9 tests across all seven categories, including a map sweep around the new dates (549 total, single muted run);
  snapshots in `Screenshots/3.14.1/`.
- Older tests that used Nigeria and Ghana as their stock unclaimed land now use Cameroon and Gabon (Nigeria and
  Ghana are Sokoto and Ashanti land in those years).

## [3.14.0] - 2026-10-20 — A living world

### Added
- **`WorldPolitics`** (`WorldPolitics.swift`), run each turn from `processShadowTurn`:
  - Era rivalries and wars (`rivalries`): relations of −60 or worse while a rivalry lasts; wars declared on their
    real dates between computer-run powers (never forcing the player), peace when the era ends.
  - The race for land (`aiTakeLand`): colonial powers claim unclaimed and peoples' land (rate by era, highest
    1880–1914), others only within 25° of home; powers at war seize enemy colonies.
  - Reactions to U.S. expansion over the difficulty's threshold: protests, proxy revolts, seizing weakly
    garrisoned territories, a coalition, and on Hard/Nightmare a declaration of war.
  - Alliances break when allies fall out; nations offer the player treaties (`TreatyOffer`, top-bar **Treaty**
    button, `TreatyOffersSheet`, `answerTreaty`).
  - `ShadowState.worldStats` counts AI wars, claims and diplomacy; play events `world_war`, `world_claim`,
    `territory_seized`, `treaty_answered`.
- `startNewGame(year:)` starts on Inauguration Day of any year with the administration then in office.

### Changed
- **AI activity scales with difficulty** (`WorldPolitics.activity`: 0.6 / 1 / 1.6 / 2.6): act rate, the wait weight,
  the hostility and strength gates for war, and a 0.4 floor on the war weight so monarchies fight too.
- AI wars between other nations no longer raise DEFCON unless a nuclear power is involved.
- Post-1945 special relations (U.S.–Russia, NATO, the EU and so on) apply only from their eras.

### Fixed
- **Passive AI**: starting relations bottomed out at exactly −40 while war needed less than −40, and pre-modern
  monarchies had a war weight of 0, so 1789 games were nearly still.
- **Anachronistic nations**: states founded later are off early boards (`WorldCountriesDatabase.founded`;
  Yugoslavia and Czechoslovakia from 1918); the Qing aren't renamed "Republic of China" before 1912 (nor Vietnam,
  Egypt, Sudan or Burma given later names early); crises, news, AI War Room, intel and advice pick only from
  `GameState.liveCountries`; the LLM crisis prompt lists the era's nations and drops any others; relations are never
  set toward nations off the board; U.S. marshals catch spies before 1908.
- **Map selection**: every outline resolves in every era (`WorldMapData.selection`, era `dependencies`, and any other
  land with a template counts as unclaimed); the card grid shows colonies and peoples' land; Mongolia is the Qing's
  until 1921. A sweep test clicks every outline in 1789, 1850, 1913, 1950 and 2025.
- **"Mobilizes the reserves: 0K"** in 1792: before 1861 it's a militia call (13K, 50K from 1812), there's no
  federal draft before 1863, and sizes round instead of truncating.
- The Resources panel shows "first income next month" instead of $0.00B/yr in a territory's first month.
- 14 tests across all seven categories, including 200-turn simulations from five eras on every difficulty
  (540 total, single muted run); snapshots in `Screenshots/3.14.0/`.

## [3.13.2] - 2026-10-20 — Territory money fixes

### Fixed
- The levy cooldown, "producing in N months" and recovery countdowns use calendar months: a levy is ready again
  after exactly six monthly turns (it sometimes took seven).
- The low-stability warning no longer shows on nearly every new territory. In its first year a territory with an
  adequate garrison under Light or Normal extraction recovers to 60 stability by its anniversary
  (`ExpansionModel.stabilityRecoveryMonths`, applied in `processOccupation`); the Resources panel shows
  "Stability 45 → 60 in ~N months at this garrison." The 60 threshold is unchanged.
- 8 tests across all seven categories (526 total, single muted run); snapshots in `Screenshots/3.13.2/`.

## [3.13.1] - 2026-10-20 — Territory money

### Added
- **Territory cash in your funds**: `processTerritoryEconomy` credits each turn's earnings to `shadow.aidRemaining`
  (spendable on aid, group actions and purchases), records `shadow.lastTurnCash`, and posts "Territories paid $X B
  this <turn>." A quarter also adds to GDP (it used to be all of it).
- **Extraction rates** (`ExtractionRate`, `GameEngine.setExtraction`): Light ×0.6, Normal, Heavy ×1.5, Plunder ×2.5
  income; heavier rates add insurgency (+12/+30), drain stability (1/3 a month) and cost world opinion (1/4 a year).
  Plunder with unrest above 60 risks a revolt (25% a year).
- **Levies** (`GameEngine.collectLevy`): half a year's income at once (min $0.2B), −10 stability, +10 unrest,
  six-month cooldown; play event `territory_levy`.
- **Resources panel**: this turn's cash and funds, per-territory rate buttons, COLLECT / cooldown, "producing in N
  months", and the limiting factor with a one-line fix (`ExpansionModel.limit`).
- **Group actions**: Extraction and Collect Levy for all territories (free, like garrisons).

### Changed
- Colony purchases and backing independence draw on funds first (`spendFunds`), then GDP.
- `annualIncome` includes the extraction rate and self-rule share; the Govern sheet no longer applies the share twice.
- 11 tests across all seven categories (518 total, single muted run); snapshots in `Screenshots/3.13.1/`.

## [3.13.0] - 2026-10-20 — Takeable land on every continent

### Added
- **Pre-state land data**: `Documentation/territories/data.py` (99 dated eras on every continent plus 5 historical
  acquisitions, sources listed) → `build.py` (validates, no overlapping eras) → `Shared/Engine/Shadow/TerritoryData.swift`.
- **`PreStateModel`** (`PreStateModel.swift`):
  - `GameState.preState` and `colonyLandIDs` / `indigenousLandIDs`. A colony whose owner isn't in the game counts as
    unheld.
  - Map: colonies in the owner's colour, hatched, with a "Name (Owner)" label; indigenous land in parchment with its
    peoples' name; the legend gains Colony.
  - `seizeColony`: sized troops against a colonial garrison (1.5% of the owner's force pool); war with the owner;
    amphibious fleets can land.
  - `purchaseColony`: price = ten years of value × relation factor; never at war.
  - `supportIndependence`: $2B; likelier within five years of the real date. Success creates an allied state.
  - `claimIndigenousLand`: resistance strength, a restless territory, and condemnation scaled by era.
  - Historical U.S. offers: `openAcquisitions` / `acceptAcquisition` / `AcquisitionSheet`, announced on the ticker
    as their windows open, plus a top-bar **Offer** button. Their value is added to territory income
    (`ShadowState.acquisitionIncome`).
- **Alaska** is split out of the U.S. outline (`USA_AK`), drawn as Russian America before 1867 and as U.S. land
  afterwards or once bought. The Virgin Islands get a template.
- Play history: `colony_seized`, `land_purchased`, `independence_backed`; indigenous claims are flagged on
  `claimed_land`.
- 13 tests across all seven categories (507 total, single muted run); snapshots in `Screenshots/3.13.0/`.

## [3.12.2] - 2026-10-20 — Evolving cabinets; the Gulf War scenario

### Added
- **Evolving cabinets** (`GameEngine.processCabinets`, each turn and at setup):
  - Non-U.S. players' cabinets follow the research dates (the outgoing minister is retired, the new one appointed,
    ticker line) while `ShadowState.cabinetFollowsHistory`.
  - That stops when the player appoints anyone (any departure), wins an election, or history puts someone else in
    the player's own office.
  - Computer-run nations with data show their historical leader on the dossier (`ShadowState.leaderNames`) until
    their government changes or they are annexed or destroyed (`divergedNations`).
- **"The Gulf War, 1990"** scenario (2 Aug 1990) with a five-line scorecard. Thirteen Days (1962) gains "Naval
  quarantine of Cuba" (24 Oct 1962) and "DEFCON 2 reached".
- 10 tests (494 total; the suite now runs once per release, muted); snapshots in `Screenshots/3.12.2/`.

## [3.12.1] - 2026-10-20 — Mute switch

### Fixed
- **Test runs no longer make noise or take over the desktop.** New `AudioGate` (`Shared/Engine/Shadow/AudioGate.swift`):
  - The app is muted when the environment has `GTNW_MUTE=1`, the launch arguments have `-GTNWMute YES`, or it runs
    as an XCTest host (`XCTestConfigurationFilePath`).
  - Every audio path checks the gate first: Shadow Pack sounds, cinematic audio, Living Room and world-leader voice
    playback, and speech synthesis. The synthesizer is now created on first use, so a muted run never creates an
    audio player, synthesizer or engine.
  - Under XCTest the app sets a prohibited activation policy at launch and keeps its windows ordered out.
  - The scheme's test action sets `GTNW_MUTE=1`.
- 3 tests (484 total): the host is muted, never active and has `GTNW_MUTE`; playback is suppressed; each switch is
  honoured.

## [3.12.0] - 2026-10-20 — Coalitions and historical scenarios

### Added
- **Coalitions** (`Shared/Engine/Shadow/Coalitions.swift`, `CoalitionSheet`, dossier **Coalition**):
  - Candidates are treaty, in-play and friendly nations, never the target's allies.
  - `CoalitionModel.joinOdds` uses relations, ties to the target, a legislative authorization, the casus belli and
    any chemical/biological use.
  - Members send 10% of their forces to the front and the world reaction is shared (1/(n+1), applied to sized
    attacks); refusers lose 5 relations. Coalitions persist in `ShadowState.coalitions`.
  - Play event `coalition_request`.
- **Scenarios**: Day of Infamy 1941, the Berlin Blockade 1948, Korea 1950 and September 11, 2001, with boards set by
  date. The new `ScenarioDefinition.boardYear` / `GameState(boardYear:)` builds countries for the scenario year
  rather than the administration's first year. Every scenario has a **scorecard** (`Scorecard`, `ScorecardSheet`,
  top-bar **Scorecard**) comparing yes/no milestones with dated history.
- 11 tests across all seven categories (481 total); snapshots in `Screenshots/3.12.0/`.

## [3.11.0] - 2026-10-20 — Play as other nations

### Added
- **Cabinet research in the repo**: `Documentation/cabinets/`. `data.py`, `build.py` and `nations/` regenerate
  `cabinets.json`, `generic_roles.json` and `cabinets.md` (33 nations, 12,967 officeholders, 905 uncertain records).
  `gen_compact.py` builds the bundled `Shared/Resources/nation_cabinets.json`.
- **`NationModel`** (`Shared/Engine/Shadow/NationModel.swift`):
  - Holders by date (Gregorian, including Russian imperial dates), with generic titles by government type for gaps
    and never an invented name. Uncertain holders are marked "?". After 30 Apr 2026 the last earlier holder is kept,
    marked "(acting/unverified)".
  - The player's office by government type: PM, party leader or head of state.
  - The cabinet maps onto the Situation Room posts via the new optional `Advisor.role`, and the rail shows national
    office titles.
  - `RemovalMechanism`: no-confidence, coup, revolution, party congress, junta decision or royal dismissal, each with
    staged warnings and a new `DomesticEnding` and banner. These replace impeachment and the Senate trial for
    non-U.S. players.
- **Start screen**: a Nation picker (`NationPickerSheet`) lists every nation in the start year with its leader on
  that date.
- Non-U.S. games:
  - No U.S. presidential elections; the U.S. is computer-run.
  - Congress, War Powers, the draft, statehood and named U.S. fleets are hidden or refused.
  - Removal risk is labelled by mechanism.
- Play history: `country_name` on `game_start` and in the summary, plus `leader`.
- 13 tests across all seven categories (470 total); snapshots in `Screenshots/3.11.0/`.

### Fixed
- The 3.8.0 Senate-trial test tolerates a random assassination after an acquittal.

## [3.10.0] - 2026-10-20 — Antarctica and group actions

### Added
- **Antarctica** (`Shared/Engine/Shadow/Antarctica.swift`):
  - Claimable in every era via `GameState.unclaimedLandIDs`. The Natural Earth outline is drawn now, and the world
    map runs to 74°S so the coast shows in both styles and the card grid.
  - Legal status: open before 1 Dec 1959, restricted until entry into force on 23 Jun 1961, then treaty-banned. The
    cost comes from `applyTreatyCost`, the 3.6.0 machinery now shared with chemical/biological weapons.
  - The dossier lists the seven national claims by year; the advisors warn.
  - Garrison need 0.5K, 5% monthly attrition and $0.4B a year upkeep per thousand men; no insurgency.
  - Resources: sealing, whaling, science prestige, and minerals and oil from 2048.
- **Group actions** (`Shared/Engine/Shadow/GroupActions.swift`, `GroupActionSheet`, top-bar **Group**):
  - Groups: territories, allies (era treaty bloc plus in-play alliances), a region, a hand-picked set, or saved
    groups (`ShadowState.savedGroups`).
  - Actions: money, aid (even or by need), garrisons, sanctions, diplomatic message, recall.
  - `planGroupAction` gives the per-nation breakdown and total for the confirmation. `executeGroupAction` runs the
    existing single-nation code for each member, costs one action, counts the domestic effect once, and logs one
    `group_action` play event with the members.
- 13 tests across all seven categories (457 total); snapshots in `Screenshots/3.10.0/`.

### Changed
- A modern game's unclaimed land is now just Antarctica (test updated).
- The 3.7.0 replay test ignores a random assassination, which could end it early about 2% of the time.

## [3.9.0] - 2026-10-20 — Occupation, statehood, draft and mobilization

### Added
- **`OccupationModel`** (`Shared/Engine/Shadow/OccupationModel.swift`):
  - Per-territory policy (`ShadowState.territoryPolicies`): military governor, local elections or self-rule.
  - Garrisons (`setGarrison`, from the free troop pool; needed ≈ 2K × √population). Insurgency and stability drift
    toward targets set by garrison and government.
  - Breakaway when a territory boils over for a year with under half its needed garrison.
  - Statehood (`petitionStatehood`): five years held, stability 60+, insurgency ≤ 30 and two years of elected
    government, then a congressional vote. The state is numbered from the real admissions of its era
    (`ShadowState.statesAdmitted`), keeps its name, is shown as "U.S. STATE ★N" (`GameState.territoryLabel`) and
    scores +1000.
  - Annexations get an occupation garrison. `GovernSheet` is opened from the territory dossier.
- **`ManpowerModel`** (`ManpowerModel.swift`):
  - The U.S. troop pool is the era's standing force plus historical drafts in force. Called drafts and reserve
    mobilizations (`callUp`, `standDown`) carry a political cost and a training ramp of six months or one month.
  - `AttackSizing.troopPool` / `freeTroops` use it for the U.S. Standard troops, new player fronts and War Room
    commitments are capped by what is free.
  - `ManpowerSheet` (top-bar **Troops**).
- **AI attack sizing**: `AttackSizing.aiPreset` (aggression and relative strength) sizes computer-run countries' new
  fronts and nuclear salvos with the 3.4.0 multipliers.
- **World Map card grid**: unclaimed-land cards with an expedition sheet (then naming), and Rename on U.S. territory
  detail sheets.
- Play history: `draft_called`, `mobilization_called`, `statehood`, `territory_lost`.
- 12 tests across all seven categories (444 total); snapshots in `Screenshots/3.9.0/`.

### Fixed
- Two 3.8.0 Congress tests depended on the random starting congressional and war support and could fail
  occasionally; they now fix those values.

## [3.8.0] - 2026-10-20 — Congress, the war powers, and advisor warnings

### Added
- **`CongressModel`** (`Shared/Engine/Shadow/CongressModel.swift`):
  - Support by chamber: House = ½ congressional support + ½ approval; Senate = 0.7 + 0.3.
  - `requestAuthorization` (one action) for a Declaration of War or an AUMF, voted by both chambers. Expected yes =
    0.5 support + 0.3 war support + 30 × casus belli (+8 for an AUMF) + 5; pass odds (yes − 42) ÷ 16 per chamber.
  - A pass gives war support +10 and approval +3 and clears the clock; a rebuff costs approval −3 and support −5.
  - War Powers Resolution from 7 Nov 1973 (`processWarPowers`): unauthorized hostilities the U.S. starts or joins
    start a 60-day clock, warned at 45 and 60 days, then 30 days to withdraw. Defiance costs Congress −15 and
    outrage +15.
  - Congress's support drifts monthly toward 30 + ½ approval − 0.2 outrage.
  - Impeachment stages are named (inquiry, articles, House vote, Senate trial). Removal now needs a Senate trial with
    two-thirds to convict (Senate support under 34); an acquittal resets it with a small rally.
- **`CongressSheet`** (dossier **Congress**): odds and expected votes by chamber, casus belli, past votes.
  **`CongressBadge`** in the top bar: Congress by chamber and the War Powers clock.
- **Advisor warnings** (`AdvisorWarnings.swift`, `CabinetWarningsView`): one line each from the Joint Chiefs, the
  Secretary of State and the Vice President before attacks, nukes, chemical/biological weapons, annexations, claims
  and fleet orders. Every figure comes from the engine's own functions (odds, losses, retaliation, world reaction,
  treaties, approval, the War Powers clock, impeachment pressure). DO IT becomes OVERRULE & PROCEED on a danger line.
  *Settings → Advisor warnings before major actions* (on by default).
- Play history: `congress_vote`, `war_powers_violation`.
- 12 tests across all seven categories (432 total); snapshots in `Screenshots/3.8.0/`.

## [3.7.0] - 2026-10-20 — Territory wealth, fair expansion, no surprise impeachment

Jordan's 3.3.0 session (1913 start, 27 claims in two months) ended in removal in Sep 1913 with a score of 1290: each
claim added a flat +5 ruthlessness, so 27 claims pushed Congress's pressure (ruthlessness × 0.4) to ~54 against a
threshold of 12 and impeachment advanced a stage at every monthly poll, while land brought no reward at all.

### Added
- **`ExpansionModel`** (`Shared/Engine/Shadow/ExpansionModel.swift`). Resource table: about 40 lands with approximate
  first-exploitation years, sourced in comments. Lands without an entry, or before their resources, farm a little.
  Income ramps up from 6 months to full at 2 years and scales with stability and garrison. Annexed countries without
  an entry pay 2% of GDP a year. Income adds to U.S. output and gives up to +5 approval from prosperity. Territories
  announce "X is now producing …" on the ticker and in play history (`territory_producing`).
- **Strategic resources** in their eras: oil (1910+) gives +15% aircraft and +10% fleet speed, uranium (1942+) about
  +20 warheads a year, and rubber (1914–18, 1939–45) +10% troops.
- **`ResourcesSheet`** (top bar **Resources**): income per territory and in total, earnings to date and active
  strategic effects.
- **Score**: `GameScore.expansionBonus`, +100 per territory, +10 per $1B earned and +1000 per statehood (hook for the
  coming statehood feature). Optional, so older score records decode.
- **Politics of expansion** (`ExpansionModel.politics`, design choices). Before 1919, +0.5 approval for each of the
  first six claims a year, then −0.03 × (n − 6); outrage 0.5 + 0.003 × (n − 4)². Interwar costs more. From 1945,
  −3 approval and outrage 8 + 0.02 n², with world reaction ×3. Replaces the flat +5; annexations count toward the pace.
- **No surprise impeachment**:
  - `ImpeachmentRiskBadge` in the top bar shows the risk (LOW / RISING / HIGH, the same pressure Congress uses) and
    the 38% approval floor.
  - The Chief of Staff warns on the dossier before a claim that would tip the pressure.
  - A ticker warning goes out the turn pressure crosses the threshold, after the poll so it precedes the next one.
  - The "articles drafted" stage now says the House votes at the next poll unless approval recovers.
- 12 tests across all seven categories (420 total). Included: a replay of Jordan's pattern, which now ends with
  approval in the low 40s and no impeachment stage; a 47-claim spree in one week, which still opens hearings after a
  warning; resource eras (Libyan oil only from 1959, Congo rubber to 1920); ramp-up, hold and politics curves; income,
  score and strategic oil; tribute and neglect; persistence and old saves; and the "Gotit is now producing copper"
  play event. Snapshots in `Screenshots/3.7.0/`.

## [3.6.0] - 2026-10-20 — Era weapons catalog

### Added
- **`ArsenalCatalog`** (`Shared/Engine/Shadow/ArsenalCatalog.swift`) with **`ArsenalData.swift`**, generated by
  `Documentation/arsenal/gen_swift.py` from `gtnw_us_arsenal_by_era.json`: 47 U.S. offensive options 1789–2030 with
  years, legal status by period (legal / restricted / treaty-banned / destroyed), notes and example systems. Options
  first available after April 2026 are flagged low-confidence and never gate an action alone.
- **`PresidentialAction.isAvailable(on:)`** drives the action sheets and the engine: era years as before, nothing
  nuclear before Trinity (16 Jul 1945), chemical from 1917, biological 1943–1969.
- **`ArsenalLine`** under each action: the era's arsenal for it, its legal status and treaty (INF 1988–2019, NPT, CWC,
  BWC…). Restricted and banned options are labelled, not hidden.
- **Chemical Attack / Biological Attack** (Military rung) and **Restart Chemical / Biological Program** (Covert rung).
  Costs by legal status (`ArsenalCatalog.cost`, design choices): legal (1917–18) target −40, world −5; restricted
  target −60, world −15 (allies −25 in all); treaty-banned target −90, world −40 (allies −70 in all), ruthlessness +60, popularity −20,
  sanctions −3% U.S. output, impeachment hearings opened. Effects are game stats only (casualties, stability, army,
  front line). Destroyed stockpiles (chemical from 7 Jul 2023, biological from 1970) need a restarted program first:
  2 / 3 years' lead time (design choices) with 35%/year discovery risk (`ShadowState.wmdPrograms`).
- Play history: `wmd_used`, `wmd_program_started`, `wmd_program_discovered`.
- 13 tests across all seven categories (408 total): chemical 1917 / 1975 / 1997 / 7 Jul 2023 boundaries, biological to
  1969 then restart-only, no nukes before Trinity, INF label, the 47-option table, costs by status, WWI vs post-CWC
  use, the restart flow, discovery odds, guards, save/load, play events, renders (`Screenshots/3.6.0/`).

### Fixed
- `AttackSizingTests.testBiggerInvasionOpensWithMoreTroopsAndFightsHarder` used a probe-sized invasion, which can fail
  by design (≈71%), so it was flaky; it now compares two sizes at or above Standard.

## [3.5.0] - 2026-10-20 — Naval operations

### Added
- **Named U.S. fleets by era** (`Shared/Engine/Shadow/NavalModel.swift`): 27 fleets and squadrons with dated home-port
  periods, taken from the arsenal research now kept in `Documentation/arsenal/` (`data.py` + `build.py` regenerate
  `gtnw_us_arsenal_by_era.json` / `.md`). No navy 1789–1797 and no named squadron before 1801; real gaps (Fifth Fleet
  1947–1995, Second Fleet 2011–2018, Fourth Fleet 1950–2008); uncertain dates rounded to the year. Era-typical
  composition (`FleetComposition`): carriers from 1922, submarines from 1900, amphibious ships from 1942.
- **Fleet orders** (`FleetOrderSheet`, from the dossier's **Fleet** button and unclaimed coastal land): show of force,
  blockade, naval strike (weapon by era; Tomahawk from 1983) and amphibious invasion (opens a front with the landing
  force, or claims unclaimed coastal land), committing 25 / 50 / 100% of the fleet (the 3.4.0 presets). One action.
- **The fleet as a force**: transit in game days = great-circle km ÷ era speed; `FleetDeployment` saved in
  `ShadowState.fleetDeployments` with its position derived from the dates and drawn on the map (marker + dashed wake,
  both skins); engagements on arrival and during blockades (`NavalModel.shipsLost`, by the defender's share of combined
  strength); a fleet with no ships left is gone; ships on station are tied up until **Recall**. Landlocked targets
  (Factbook flag plus the 44 landlocked states) are refused with the reason.
- Play history: `fleet_ordered`, `fleet_action` ("Fifth Fleet blockaded Japan") and `fleet_recalled`.
- 14 tests across all seven categories (395 total): the era table (no carriers in 1850) checked against the research
  file, transit maths, the landlocked guard, every mission, losses, double orders and recalls, save/load of fleet
  positions and old saves, play events, and retro/modern renders (`Screenshots/3.5.0/`).

### Fixed
- `PlayHistoryIntegrationTests` waited on nothing after `endTurn()`, so asynchronous AI moves could post news between
  its two syncs and fail it about one run in five; it now waits for the AI turn to finish.

## [3.4.0] - 2026-10-20 — Size your offensives

### Added
- **A sizing step before every offensive the President launches.** `AttackSizing` (CombatModel.swift) maps each attack
  to the forces it uses (`ForceKind`: ground invasion → troops; air strike, bombardment → aircraft; launch / tactical /
  strategic / preemptive / first-strike / retaliation nukes → warheads). `AttackSizingPanel` in the action sheet shows
  Probe / Standard / Overwhelming (`AttackPreset`, ×0.5 / ×1 / ×2.5) and a slider per force, bounded by what is free
  (`AttackSizing.available`: troops not on a front or garrisoning a territory; an era air arm, none before 1914, less
  aircraft lost; warheads in the stockpile, none before 1945), plus a read-out of odds, losses, world reaction and
  escalation from the engine's own functions.
- Size changes outcomes (all monotonic in m = chosen ÷ standard, documented on `AttackSizing`): success odds √m capped
  at 1; the target's relation change × (0.75 + 0.25 m); the rest of the world −4 (m − 1) and ruthlessness +5 (m − 1);
  DEFCON one step more at m ≥ 2; a new front opens with the troops sent; aircraft lost to air defences
  (`ShadowState.aircraftLost`) and a bigger raid thins the enemy line; the chosen warheads go to the existing strike.
- Expeditions to unclaimed land (3.3.0) take a troop count (1K is enough; 5K standard); the troops stay as the
  garrison (`ShadowState.garrisons`) and a larger garrison means a steadier territory.
- Play history: event `attack_ordered` with the sizes and a summary ("12 warheads"); `claimed_land` gains `troops_k`.
- 17 tests across all seven categories (381 total), including monotonicity, bounds and Standard = legacy; snapshots in
  `Screenshots/3.4.0/`.

### Unchanged
- **Standard reproduces the pre-3.4 attack exactly** (tested side by side for invasion, air strike and nukes), and
  callers that pass no size (the AI, Nova's API, the older command views) behave as before. Computer-run countries still
  attack at fixed sizes. Saves gain two optional fields; older saves load.

## [3.3.0] - 2026-10-20 — Unclaimed lands

### Added
- **Claim land no country holds in your era.** `WorldCountriesDatabase.unclaimedLands` lists the lands the era filter
  removes with no era entity standing in for them: the 45 post-colonial African states before 1960, Libya before 1951
  and South Africa before 1910. Removals a predecessor covers (Soviet republics → Russian Empire / USSR, Germany, the
  Yugoslav and Czechoslovak states, Korea, Ottoman / British-ruled lands…) never count. `GameState.unclaimedLandIDs`
  = that table for the start year minus lands already claimed, so it needs no new saved fields.
- Unclaimed land is drawn parchment (modern) / light gray (EGA) under every map filter, is selectable, gets an
  `UNCLAIMED` tag (selected or hovered at world zoom; every land wide enough when zoomed in), a hover line, an
  *Unclaimed* legend swatch and a dossier ("Unclaimed land — no government, no army") with **Send expedition**.
- `GameEngine.claimLand(_:)`: no army to fight, so the land becomes a U.S. territory at once (`CombatModel.claim`,
  reusing 3.2.0 annexation) for one action, ruthlessness +5, relations −5 rivals / −2 others / 0 allies, unrest capped
  at 20 and a small garrison. Computer-run countries never claim land; unclaimed land never takes a turn.
- **Naming territories.** `TerritoryNameSheet` opens after a claim (prefilled with the land's modern name) and from
  **Rename** on the dossier of any U.S. territory; the 3.2.0 annex option takes an optional new name (blank keeps the
  old one). `GameEngine.renameTerritory(_:to:)` and `CombatModel.validTerritoryName`: trimmed, 1–40 characters, no
  newlines or control characters; names are shown as plain text. Renaming to the same name is a no-op.
- Play history: events `claimed_land` and `renamed_territory` (with the names) via `GameEngine.logPlayEvent`.
- 19 tests across all seven categories (364 total); snapshots in `Screenshots/3.3.0/`.

### Unchanged
- Saves from 3.2.x and earlier load as before; an 1850 save from before 3.3.0 shows its African lands unclaimed.

## [3.2.0] - 2026-10-19 — Terms of surrender

### Added
- **Annex or choose the government after a U.S. victory.** When a country surrenders to the United States (or to a
  side the U.S. committed troops to), a *Terms of Surrender* sheet opens with one line from the relevant advisor on
  each option:
  - **Annex as a U.S. territory**: `Country.territoryOf`. The territory takes the owner's colour on the Alliances map
    and is hatched with a dashed border and a `U.S. TERRITORY` tag on every map filter; the legend gains *Territory*,
    the dossier and Map-tab cards a badge, and the hover line reads "U.S. TERRITORY — <name>". Its arsenal is seized
    into the U.S. stockpile, it joins the U.S. alliance and computer turns skip it. Occupation: unrest +40 (insurgent
    attacks instead of a change of government), stability −25, output −30%, relations with Eastern-bloc countries −20,
    others −10, U.S. allies −3, and ruthlessness +15.
  - **Choose the new government**: Democratic Republic, Constitutional Monarchy, Military Junta, Communist One-Party
    State, Theocracy, Provisional Government or Client State (`PostWarGovernment`), each setting government type,
    ideology, camp, stability, relations, ambition and ethic. A client state joins the victor's alliance.
- `ShadowState.pendingSettlements` holds open choices; an unanswered one falls back at the next turn to the previous
  behaviour (a government shaped like the victor's).
- 14 tests: routing for U.S., U.S.-backed and AI-vs-AI victories; annexation (arsenal, alliance, map label, world
  reaction); every government type; the client-state alliance; the next-turn default; unknown ids ignored; save/load
  round trip and pre-3.2 saves; territories never toppled by unrest; performance; and a snapshot render of the map and
  sheet in both skins (`Screenshots/3.2.0/`).

### Unchanged
- Surrenders between computer-run countries still install a government shaped like the victor's.
- Saves from 3.1.x load with no territories and nothing pending.

## [3.1.3] - 2026-10-18 — Crisis crash fix

### Fixed
- **Crash on End Turn late in a game.** Random crises picked a target country with `randomElement()!`; once no
  eligible country was left (e.g. no armed rivals after nuclear exchanges) the app trapped. All 15 crisis factories
  now return no crisis when nothing qualifies (`createCrisis` returns `CrisisEvent?`), including the Shadow
  simulation's anxiety-spike crises. Regression test: every crisis type in a disarmed and in an empty world.
- Async-unsafe `NSLock` use in a retry test helper (Swift 6 error) replaced with `withLock`.

## [3.1.2] - 2026-10-18 — Play history

### Added
- **Play-session logging** to the shared `play` schema of the Nova Games DB (`play.sessions`, `play.events`) for
  Nova's game reporter. `game='gtnw'`, `client='mac'`, player = the store's player id.
  - A new game or scenario starts a session; loading a save to continue starts a new one with `resumed_from_turn`.
  - The session id and wall-clock start are kept on the game (`ShadowState.playSessionID`, `playSessionStartedAt`;
    older saves load without them).
  - Each turn: `ticker` events for new items with severity ≥ 2, `nuclear_strike` events, and an upsert of
    `last_seen_at`, `actions` (turns this session) and a running summary. Also `game_start` and `game_over` events.
  - Game over: `ended_at`, `outcome` (`victory`/`defeat`), `score` and the full summary (the contract's GTNW keys,
    capped lists, under 64 KB). The `gtnw.game_history` row now uses the session id, so the two join.
  - Starting another game closes the open session as `abandoned`; quitting the app closes it as `quit`.
- New `PendingOp` cases `playSession` / `playEvent` on the existing offline-first queue: same retry and backoff; a
  newer upsert replaces the queued one in place (staying ahead of its events); play events are shed first when the
  queue is full; rows the DB rejects, or a missing `play` grant, are dropped and never block saves.
- 19 tests across all seven categories (327 in total).

## [3.1.1] - 2026-10-17 — Text size

### Added
- **Text size setting** (Settings › Game): 1×, 1.5×, 2×, 2.5×. The default is **2× on macOS** and 1× on iOS/iPadOS,
  where native Dynamic Type is kept. The choice is saved in UserDefaults (`GTNW.fontScale`) and applies live.
- One central factor, `FontScale.factor`. Every font goes through `Font.scaled(size:weight:design:)`,
  `Font.scaled(.style, design:)` (text styles mapped to their macOS point sizes), `Font.scaledCustom` (Retro Monaco),
  `ThemeFont` or `EGA.font`. That covers about 665 font calls across both skins, `Theme`, `ModernDesign` and
  `ModernDesignSystem`.
- Scaled SwiftUI controls replace native AppKit ones that ignore `.font`: `ScaledSegmentedPicker`, `ScaledMenuPicker`,
  `.scaledCheckbox`, and a themed **game tab bar** on macOS in place of the fixed-size `TabView` strip.
- Tests:
  - A source guard (Security) fails on any unscaled `.font(`, `Font.system`, `Font.custom`, `NSFont` or `UIFont`.
  - Unit and Functional tests check the factor maths and persistence, and that every font path doubles.
  - Frame tests check that the top bar, Situation Room, leaderboard, DB badge, Settings, scaled controls and tab bar
    fit at 2× in both skins.
  - 308 tests in total.

### Changed
- Layout at large text:
  - About 280 fixed frames (panels, sheets, leaderboard columns, map labels, the DB status badge) now scale with
    `FontScale.w`, `FontScale.h` and `FontScale.of`, capped to the screen.
  - The minimum window scales the same way.
  - The Situation Room top bar wraps onto two rows when it doesn't fit on one.
- `GameEngine.aiBackend` is now a main-actor computed property.
- `Codable` model ids are `var`, so they round-trip.

### Fixed
- Release builds now have zero compiler warnings on macOS and iOS (Swift 6 isolation, unused throwing tasks, Codable
  ids, result-builder availability).
- The iOS target builds again on iOS 15. `LabeledContent` and the macOS-only menu style are availability-gated.
- `GameStoreService.syncNow()` no longer returns a stale failure. Before, a caller could join a pass that had started
  while the DB was unreachable and get that pass's failure. Now the caller gets one fresh pass. This fixes a flaky
  performance test.

## [3.1.0] - 2026-10-17 — Games DB

### Added
- **Durable game state in the Nova Games Postgres** (database `games`, schema `gtnw`, not Nova's DB): save slots
  and autosave, leaderboard, game history, scenario progress and achievements. `GameStore` protocol with Postgres
  (PostgresNIO, TLS verify-full against the bundled games-pg CA, SCRAM), local cache and in-memory stores.
- Versioned schema migrations (run as `gtnw_owner`) with check constraints and indexes.
- **Local first, offline tolerant**: writes land on the device and queue, and a sync pass with retry and backoff
  pushes them. A top-bar badge (DB ONLINE / SYNCING / OFFLINE / LOCAL) appears in both skins.
- One-time, idempotent import of the legacy UserDefaults leaderboard and achievements and the save files, with a
  timestamped backup first and a count check (`--migrate-store`).
- Settings › Saves & DB: host and port override, plus one-time credential setup (SSH `getpw` or paste) into GTNW's
  Data Protection keychain.

### Changed
- Settings (skin, sound, window, AI backend) stay in UserDefaults. The leaderboard and achievements no longer do.

## [3.0.0] - 2026-10-17 — The Situation Room

### Added
- **Situation Room** home screen: map, seven advisors, country dossier, escalation ladder, news ticker, top bar with
  date / popularity / days to election / DEFCON / world peace.
- **Game calendar**: Day / Week / Month (default) / Year turns with 1 / 1 / 2 / 4 actions; all rates scale by game
  time; calendar-driven budget, State of the Union, polls and elections.
- **Bordered world map** (Natural Earth, public domain) with hover/click, three zoom levels and 23 filters.
- **Advice engine** (approve / caution / oppose) and standing advisor recommendations wired to ACCEPT / REJECT /
  REQUEST ALTERNATIVE; advisor resignations, firing, deaths and scandals.
- **Leader personality** (ambition, ethic, ideology, leadership) and **five threat anxieties** driving AI moves.
- **Popularity, elections, impeachment, assassination, civil war**; **federal budget**; **five-category foreign aid**.
- **War Room** combat model; **scenarios** (1990, 1962, 1983, 2025); **save slots** + autosave.
- **World Evaluation** + Presidency Summary; **City View**.
- **Retro EGA skin** alongside Modern.

### Changed
- Old saves load as one-year-per-turn games. Victory thresholds are in game years.
- Turn labels show calendar dates.

### Fixed
- The iOS target builds again (missing sources added, AppKit-only image code made cross-platform); CI builds it.
- `WarRoomView.swift` was not compiled by any target.

## [Unreleased]

## [3.36.0] - 2026-11-24 — Your name on the map

### Added
- **A brain per country (PvP + PvE)** — every country can be driven by a different brain:
  `Human`, `Rule-Based AI` (default), `This Session` (live Claude Code session — true PvP),
  `Gateway-Claude` (always-on), or any local/frontier OpenAI-compatible model.
  - `Engine/AIBrain.swift` — `AIBrain` abstraction, `BrainClient` transport, vendored
    `OpenAICompatibleRequest`, `ModelRegistry.parseOllamaTags`, `LiveSessionBus`, and a
    `withMoveTimeout` guard.
  - `Engine/AIMove.swift` — pure, network-free `MoveRequest`/`MoveResponse` contract with
    `GameEngine.buildMoveRequest(for:)`, `applyMove(_:for:)`, and `legalActions(for:)`.
  - `Engine/GameEngineBrains.swift` — brain assignment map (`[countryId: AIBrain]`, defaulting
    every non-player country to `.ruleBased`) and the concurrent turn loop.
  - `Views/BrainAssignmentView.swift` — "Who plays each country?" picker.
- **Live-session PvP bus** — GTNW parks a `MoveRequest` in `nova_ops.claude_coordination`
  (via `tools/gtnw_coordination_bridge.py`) for a live session to answer, then polls for the
  `MoveResponse`. Schema: `migrations/2026-08-18_gtnw_coordination_moves.sql`.
- **Action hub** (`Views/AdvancedActionsPanel.swift`) — folds every implemented verb that
  previously lived only in the orphaned `CommandView` (SDI, cyber ops, weapons programs,
  economic diplomacy, the covert quartet) into `UnifiedCommandCenter`, grouped by category
  with proactive `.disabled` + inline reason chips ("Select a target", "Need $100B", "Unlocks 1983").
- **Turn-phase banner** — `GameEngine.TurnPhase` drives a persistent banner
  (`▶ YOUR TURN` vs `⏳ WORLD RESOLVING…`) and disables action buttons while the world resolves.
- **Reversible / real agency verbs** — `abortLaunch()` / `scheduleLaunch()` / `resolvePendingLaunch()`
  (recall a launch before it fires), `sueForPeace(from:to:)` (actually clears `activeWars`),
  `leaveAlliance(country:from:)` (mutates alliances and bumps the previously-unused
  `alliancesBroken` stat). The lying `Preemptive`/`First Strike`/`Ceasefire`/`Leave Alliance`
  Shadow-President menu labels are now wired to these real engine verbs.

### Changed
- **AI turn loop is now concurrent + non-blocking** — replaced ~195 serial LLM calls (each
  with a 200 ms main-thread sleep) with a `TaskGroup` that only calls out for non-rule-based
  countries and never blocks the main actor. Remote brains that time out fall back to rule-based AI.

## [1.6.5] - 2026-03-05

### Fixed
- **AI nuclear buildup in pre-nuclear eras** — `executeAIAction` was building 5 nukes/turn for aggressive AI countries with no era check. Iran, Afghanistan, and others were building nukes in 1837. Fixed with `gameState.currentYear >= 1945` guard.
- **Germany wrong name for pre-1871 eras** — Germany only became unified in 1871. Now correctly shows: German Confederation (pre-1871), German Empire (1871-1918), Weimar Republic (1918-1933), Nazi Germany (1933-1945), West/East Germany split (1945-1990), unified Germany (1990+)
- **Vietnam split in wrong eras** — Vietnam was split into North/South Vietnam for ALL years before 1975. Now only split for 1954-1975 (the actual historical period). Before 1954: unified Vietnam; after 1975: reunified Vietnam.

### Added
- **Action feedback with target country response** — `executeShadowPresidentAction` now logs: (1) clear ✅/❌ success/failure outcome, (2) `result.message` description, (3) target country's in-character diplomatic response based on action type, their aggressionLevel, and current relations. Response also delivered to diplomatic inbox.
- **Expanded diplomatic message actions** — `MessageCard` now shows contextual action buttons beyond Accept/Decline:
  - Alliance proposals → "Propose Non-Aggression" alternative
  - Warnings/accusations → "Issue Apology" or "Stand Firm"
  - Trade messages → "Offer Trade Deal" directly
  - War threats → "Seek Mediation"
  - Demands/statements → "Counter-Propose"
  - Accept amount uses `gameState.eraDiplomacyAmountLabel` (era-scaled)
  - Decline and Counter-Propose both generate target country responses
- **Independence Day alien invasion scenario** — `AlienInvasionScenario.swift`: rare 0.1% per-turn random event (triggerable in any era). When triggered: all wars stop, all nations temporarily allied. Five decision options: global nuclear strike, computer virus upload, communication attempt, kamikaze H-bomb, underground evacuation. Each has distinct outcomes, approval impacts, and narrative consequence text. `checkForAlienInvasion()` called from `endTurn()`. Also available as `Scenario.alienInvasion` for the What If system.

*Released by Jordan Koch*

## [1.6.4] - 2026-03-05

### Fixed
- **Crash in era-based gameplay** — The nuclear status cleanup loop added in v1.6.3 was recreating `CountryTemplate` objects without preserving their `yearEnd` field. Historical nations (Soviet Union, West Germany, Yugoslavia, etc.) lost their expiry dates and could persist into wrong eras, corrupting game state during AI turn processing. Nuclear status cleanup moved to `GameState.adjustCountriesForEra()` where Country structs can be safely and directly mutated.

### Added
- **Era-appropriate action gating** — `PresidentialAction.eraAvailableYear` property added; `ShadowPresidentMenu` now filters out actions before they historically existed:
  - Air Patrol / Air Strike / Bombardment: 1914 (WWI)
  - Amphibious Assault / Special Forces: 1942 (WWII)
  - No-Fly Zone: 1991 (Gulf War)
  - All nuclear actions: 1945 (Manhattan Project)
  - Satellite Recon / IMINT: 1957 (Sputnik)
  - SIGINT / Code Breaking: 1940
  - Cyber Attack / Hack / Disrupt Comms: 1990
  - UN Condemnation: 1945; Arms Control Treaties: 1960
  - Asset Freezing: 1945; Oil Embargo: 1900; Olympic Boycott: 1896
- **Era-scaled economic amounts** — `GameState.eraDiplomacyAmount` and `eraDiplomacyAmountLabel` provide historically appropriate values ($50K in 1790s → $5B modern). Economic Diplomacy button label and action now use era-scaled amounts.
- **Context-aware diplomatic messages** — `SafeDiplomacyService.processTurn` now checks actual game state before generating messages:
  - Countries at war with player send war-appropriate messages
  - Hostile countries reference specific grievances (player's wars, sanctions)
  - Allied countries send supportive/cooperative messages
  - Neutral countries send formal diplomatic contact requests
  - All messages use period-appropriate language (pre-modern vs modern tone)
  - Random unprovoked "provocative actions" warnings no longer sent when player is peaceful

*Released by Jordan Koch*


## [1.6.3] - 2026-03-05

### Fixed
- **Soviet Union appearing in the mid-1800s** — Russia is now correctly labeled by era:
  - Pre-1917: **Russian Empire** (Tsarist autocracy, non-aligned, 0 nukes, era-scaled GDP/military)
  - 1917–1921: **Russia** (Revolutionary/Civil War period, unstable)
  - 1922–1991: **Soviet Union** (communist, eastern bloc, nuclear from 1949)
- **Soviet Union flag showing US flag** — `ussr()` had `flag:"🇺🇸"` by mistake; fixed to `🇷🇺`
- **South Korea and Saudi Arabia existing in the 1840s** — Countries now filtered out before their founding dates:
  Saudi Arabia (1932), South Korea (1945), North Korea (1948), Pakistan (1947), Jordan (1946), Singapore (1965), UAE/Qatar/Bahrain/Kuwait (1971), Timor-Leste (2002), Kosovo (2008)
- **African nations appearing before independence** — ~44 post-colonial African states removed from pre-1960 games
- **Anachronistic nuclear status** — Nuclear capability now cleared for all countries before their first confirmed test (Saudi Arabia `.suspected` removed pre-2000; Iran `.developing` removed pre-1985)
- **"$5B economic aid" request in the 1840s** — `SafeDiplomacyService` diplomatic messages are now era-appropriate: pre-modern presidents see period-correct diplomatic language ("We propose a formal treaty of friendship and commerce") instead of modern financial references
- **`primaryThreatLabel`** — Now shows historically accurate threat framing per era: "European Powers" (pre-1815), "Civil War" (1861-1865), "Rising Fascism" (1922-1939), "Axis Powers" (1939-1945), "Soviet Union" (1945-1991), etc.

*Released by Jordan Koch*

## [1.6.2] - 2026-03-05

### Fixed
- **Pre-nuclear era atomic bombs** — `adjustCountriesForEra` was using `year <= 1945` for the USA nuclear case, giving ALL presidents before 1945 nine atomic bombs. Van Buren (1837), Lincoln (1861), FDR (1933) etc. now correctly have 0 nuclear weapons. The condition is now `year == 1945` for the initial 9 bombs, with a new `year < 1945` branch giving era-scaled conventional military and historically appropriate GDP ($0.01T in 1789 → $1.5T in 1944).
- **All 195 countries defaulting to maximum aggression (crash cause)** — `CountryTemplate.toCountry()` was not passing `aggressionLevel` to `Country.init`, so every country got the default value of 50 (the maximum-aggressive tier). With 195 AI countries all at max aggression, ~78 tried to declare war simultaneously every turn, overwhelming state processing and causing `EXC_BREAKPOINT` crashes. Fixed by passing `aggressionLevel` from each template.
- **Island nations with population=0** — `Int(0.01)` truncates to 0 for nations with <1M people (Nauru, Vatican, Tuvalu, etc.), potentially causing divide-by-zero. Fixed with `max(1, Int(populationMillions))`.

*Released by Jordan Koch*

### Planned
- Supreme Court nominations mechanic
- Midterm elections / political calendar
- Economic recession/boom cycles
- Congressional approval gates for war declarations

## [1.6.0] - 2026-03-05

### Added — All 47 Presidents + Complete Historical Coverage
- **32 pre-nuclear administrations** (Washington 1789 → FDR 1945) wired in and fully playable
- **HistoricalCrises_PreNuclear.swift** + **HistoricalCrises.swift** added to build target
- **20 missing crisis functions** written for lesser-known 19th century presidents (Van Buren Panic of 1837, Harrison's 31-day presidency, Lincoln assassination choice, etc.)
- All 47 presidents sorted chronologically in the administration picker

### Added — All 195 UN Member States + Territories
- **WorldCountriesDatabase.swift** fully rewritten and wired into CountryFactory
- All 54 African nations (was ~19), all Pacific island states (Solomon Islands, Samoa, Tonga, etc.)
- All Caribbean island states, all Balkan nations, complete Middle East, Central Asian republics
- Key territories: Taiwan, Kosovo, Hong Kong
- Every country has accurate coordinates, capital, GDP, population, military stats

### Added — Era-Accurate Country Sets
- `countriesForYear(year)` returns historically correct countries: USSR pre-1991, East/West Germany pre-1990, North/South Vietnam pre-1975, Yugoslavia pre-1992, Czechoslovakia pre-1993
- Countries absent before independence (Israel pre-1948, Bangladesh pre-1971)

### Added — Complete Historical Cabinets (~80 members)
- Every administration Truman → Trump II: VP, SecState, SecDef, CIA Director, NSA, SecTreasury
- Era-specific roles: DNI (Bush Jr.+), DHS Secretary (Bush Jr.+), UN Ambassador (Reagan)
- All with bios, personality stats, loyalty/expertise/hawkishness, and era-appropriate quotes
- Notable additions: Alben Barkley, McGeorge Bundy, McGeorge Bundy, Zbigniew Brzezinski, Brent Scowcroft, Jeane Kirkpatrick, George Tenet, John Bolton, Gina Haspel, Avril Haines, and 70+ more

### Added — NATO / Warsaw Pact Collective Defense
- `MilitaryAllianceSystem.swift` with era-accurate membership (NATO 1949 → Sweden 2024, Warsaw Pact 1955–1991)
- Article 5 triggers automatically when any alliance member is attacked
- DEFCON raises when collective defense mobilizes
- Warsaw Pact equivalent mechanic

### Added — Nuclear Arms Race Dynamics
- `ArmsRaceEngine` runs every turn — if one power leads by 40%+, lagging side builds
- Era-accurate build rates: 20–80/turn (1950s) → 200–600/turn (1970s MIRV) → static post-Cold War
- SALT I, START I, New START treaty caps reduce US/Russia arsenals naturally

### Added — WOPR Secret Ending
- `WOPRSecretEndingView`: full animated terminal sequence (38 scripted lines + timing)
- WOPR simulates 2,005 war scenarios, all WINNER: NONE
- Typewriter animation, era-accurate terminal colors, score reveal

### Added — Presidential Powers
- **Executive Orders** (10 types): bypass Congress, instant unilateral action
- **Presidential Pardons** (6 types): from whistleblower pardons to diplomatic gestures
- **Presidential Address** (6 types): State of the Union, Oval Office, Warning to Adversary, etc. with cooldowns
- **Cabinet Firings**: dismiss any non-President advisor with cascading loyalty/approval effects

### Fixed — Historical Accuracy
- Crisis advisor names now use role titles (Secretary of State, CIA Director) that resolve to the actual person for the active era — no more Marco Rubio advising Truman
- Nuclear arsenals set to historically accurate values per era (0 nukes for USSR before 1949)
- `Country.name` changed `let` → `var` for era-based renaming (Soviet Union, East Germany, etc.)
- Era-aware delivery system labels: "Atom Bombs" (pre-1957), "Missiles" (1957–59), "ICBMs" (1960+)
- Polaris/Poseidon/SLBM label progression for submarine-launched missiles
- Era-appropriate news outlets (no CNN before 1980, no Fox before 1996, no RT before 2005)
- `eraDoctrine`, `primaryThreatLabel`, `intelMethodLabel` computed properties on GameState

### Fixed — Build Health
- Resolved 331 compile errors from incomplete data model refactor
- Added `GameStats` tracking (warsStarted, nukesLaunched, presidentsPlayed, etc.) to GameState
- Fixed duplicate type definitions: CrisisSeverity → DynamicSeverity, GameEvent → LiveNewsEvent, etc.
- Removed app-layer AI types (AnalysisUnified, VoiceUnified) from Shared compilation batch
- Moved SentimentResult/Sentiment to AppSettings.swift (Shared layer)

*Released by Jordan Koch*

## [1.3.3] - 2026-03-05

### Added
- **Complete historical cabinets for all 15 presidencies (Truman through Biden)** — ~80 new cabinet members added with full stats, accurate bios, era-appropriate quotes, and distinct personalities:

  | Administration | New Members Added |
  |---|---|
  | Truman | Alben Barkley (VP), Gen. Walter Bedell Smith (CIA), John Snyder (Treasury), Tom Clark (AG) |
  | Eisenhower | Richard Nixon (VP), Charles Wilson (SecDef), Robert Cutler (NSA), George Humphrey (Treasury) |
  | Kennedy | LBJ (VP), John McCone (CIA), McGeorge Bundy (NSA), Douglas Dillon (Treasury) |
  | Johnson | Hubert Humphrey (VP), Dean Rusk (SecState), Richard Helms (CIA), Walt Rostow (NSA), Henry Fowler (Treasury) |
  | Nixon | Spiro Agnew (VP), Melvin Laird (SecDef), Richard Helms (CIA), John Connally (Treasury) |
  | Ford | Nelson Rockefeller (VP), Donald Rumsfeld (SecDef), George H.W. Bush (CIA), Brent Scowcroft (NSA), William Simon (Treasury) |
  | Carter | Walter Mondale (VP), Harold Brown (SecDef), Stansfield Turner (CIA), Michael Blumenthal (Treasury) |
  | Reagan | George H.W. Bush (VP), Colin Powell (NSA), James Baker (Treasury), Jeane Kirkpatrick (UN) |
  | Bush Sr. | Dan Quayle (VP), William Webster (CIA), Brent Scowcroft (NSA), Nicholas Brady (Treasury) |
  | Clinton | Al Gore (VP), William Cohen (SecDef), George Tenet (CIA), Sandy Berger (NSA), Robert Rubin (Treasury) |
  | Bush Jr. | George Tenet (CIA), Tom Ridge (DHS), John Negroponte (DNI), Hank Paulson (Treasury) |
  | Obama | John Brennan (CIA), Tom Donilon (NSA), Timothy Geithner (Treasury), James Clapper (DNI) |
  | Trump First | Mike Pence (VP), John Bolton (NSA), Steven Mnuchin (Treasury), Gina Haspel (CIA) |
  | Biden | Kamala Harris (VP), William Burns (CIA), Janet Yellen (Treasury), Avril Haines (DNI) |

- Each advisor has unique: `hawkishness`, `interventionism`, `fiscalConservatism`, `expertise`, `loyalty`, `publicSupport`, era-accurate quote, and advice specialty areas

*Released by Jordan Koch*

## [1.3.2] - 2026-03-05

### Fixed
- **Historical anachronism: wrong advisors for era** — Crisis event options hardcoded Trump cabinet names (Marco Rubio, Pete Hegseth, Tulsi Gabbard, etc.) regardless of which administration was being played. All 59 advisor recommendation strings now use role titles (Secretary of State, Secretary of Defense, CIA Director, etc.) which resolve dynamically to the correct person for the active era. Playing as Truman shows Dean Acheson advising, not Marco Rubio.
- **Historical anachronism: wrong country data for era** — Selecting a historical administration (e.g. Truman 1945) now adjusts all country data to match that year's geopolitical reality:
  - Soviet nuclear arsenal set to 0 before 1949 (first test), then historically accurate counts through the Cold War
  - USSR named "Soviet Union" for 1945-1991 eras
  - UK, France, China, India, Pakistan, North Korea, Israel all get zero nukes until their actual first test date
  - US nuclear arsenal scaled to historical levels (9 in 1945 → ~1,169 by end of Truman in 1953)
  - In-game year (`currentYear`) now anchors to the era start year, not a hardcoded 1945
- **Country.name** changed from `let` to `var` to allow era-based renaming

*Released by Jordan Koch*

## [1.3.1] - 2026-03-05

### Fixed
- Resolved 331 compile errors caused by an incomplete data model refactor
- Fixed all `Country` property references: `relations` → `diplomaticRelations`, `isPlayer` → `isPlayerControlled`, `hasNuclearWeapons` → `nuclearWarheads > 0`; removed stale `personality` and `memory` references
- Fixed `GameState` missing stats properties: added `warsStarted`, `nukesLaunched`, `presidentsPlayed`, `crisisesCompleted`, `totalWarheadsLaunched`, `victoryType`, and 14 others needed by `AchievementEngine`
- Added `GameState` convenience computed properties: `gameEnded`, `turnNumber`, `recentEvents`, `currentYear`
- Resolved 5 duplicate type definitions causing ambiguous-type errors: `CrisisSeverity` → `DynamicSeverity`, `DynamicCrisis`, `GameEvent` → `LiveNewsEvent`, `NewsEvent` → `LiveNewsEvent`, `ActionCategory` → `AIActionCategory`
- Fixed Xcode compilation batch isolation: removed `ImageGenerationUnified`, `VoiceUnified`, `AnalysisUnified`, `SecurityUnified` dependencies from all `Shared/` files (these compile in a separate batch from app-level files)
- Moved `SentimentResult` and `Sentiment` types to `AppSettings.swift` (Shared layer) so they are available to both compilation batches
- Fixed `DefconLevel` enum vs `Int` comparison errors (added `.rawValue` where needed)
- Fixed `War` struct usage: `War.involves()` → inline expressions, `War.description` → inline string
- Fixed `CyberAttackType` case names and `CyberOperation` API mismatches
- Fixed `CrisisOption` initializer signature (`title:outcome:` → `title:description:consequences:`)
- Fixed type-checker timeout in `DynamicCrisisView` by extracting sub-views

### Security
- No security-sensitive changes in this release

*Released by Jordan Koch*

## [1.0.0] - 2025-01-01

### Added
- Initial release
- Core functionality
- macOS native interface
- MIT License

---

*For detailed release notes, see [GitHub Releases](https://github.com/kochj23/GTNW/releases).*

## [1.3.4] - 2026-03-05

### Fixed
- **Era-accurate delivery system labels** — "ICBMs" is now replaced with the historically correct term based on the active administration's era:
  - **1945–1956** (Truman, Eisenhower early): **"Atom Bombs"** — nuclear gravity bombs delivered by B-29/B-47, no ballistic missiles existed yet
  - **1957–1959** (Eisenhower late): **"Missiles"** — early Atlas/R-7 ballistic missiles just entering service
  - **1960+**: **"ICBMs"** — Minuteman and beyond, the familiar term
- **SLBM label also updated**: "Polaris Missiles" (1960–1971), "Poseidon Missiles" (1972–1989), "SLBMs" (modern)
- **All display locations updated**: country stat panel, world map info popup, text command interface, crisis event descriptions, weapons malfunction event, coup crisis, espionage crisis, GameEngine build log

*Released by Jordan Koch*

## [1.4.0] - 2026-03-05

### Added

**All 195 UN Member States + Key Territories**
Complete `WorldCountriesDatabase.swift` (was a stub, now fully integrated):
- **54 African nations** — all UN members including previously missing: Mozambique, Zambia, Malawi, Rwanda, Burundi, Somalia, Eritrea, Djibouti, CAR, Chad, Gabon, Congo, Equatorial Guinea, São Tomé, South Sudan, Guinea-Bissau, Sierra Leone, Liberia, Gambia, Cape Verde, Mauritania, Togo, Benin, Comoros, Seychelles, Lesotho, Eswatini, Botswana, Namibia, Mauritius
- **14 Pacific/Oceania nations** — Solomon Islands, Vanuatu, Samoa, Tonga, Kiribati, Micronesia, Marshall Islands, Palau, Nauru, Tuvalu
- **All Caribbean island states** — Trinidad & Tobago, Barbados, St. Lucia, St. Vincent, Grenada, Antigua, St. Kitts, Dominica, Bahamas, Belize
- **All Balkan states** — Serbia, Croatia, Bosnia, Slovenia, North Macedonia, Montenegro, Albania
- **Central Asian + Caucasus** — Kazakhstan, Uzbekistan, Turkmenistan, Kyrgyzstan, Tajikistan, Georgia, Armenia, Azerbaijan  
- **All Middle East states** — UAE, Iraq, Syria, Jordan, Lebanon, Yemen, Oman, Kuwait, Qatar, Bahrain, Palestine
- Complete Western/Eastern Europe, all South & Southeast Asian nations
- Key territories: Kosovo, Taiwan, Hong Kong

**Era-Accurate Historical Country Sets (`countriesForYear()`)**
- East/West Germany split (pre-1990)
- North/South Vietnam split (pre-1975)
- Yugoslavia unified (pre-1992)
- Czechoslovakia unified (pre-1993)
- USSR replaces Russia + all post-Soviet states (pre-1991)
- Israel not present before 1948
- Bangladesh not present before 1971

**Era-Gated Technology Flags on `GameState`**
Available to views and AI logic:
- `cyberWarfareAvailable` — true from 1990
- `satelliteSurveillanceAvailable` — true from 1957
- `sdiAvailable` — true from 1983
- `precisionMunitionsAvailable` — true from 1970
- `droneStrikesAvailable` — true from 2001
- `submarineLaunchAvailable` — true from 1960

**Era-Appropriate News Outlets**
`availableNewsOutlets` returns outlets that actually existed:
- 1945+: AP, Reuters
- 1927+: BBC; 1943+: TASS; 1950+: Voice of America
- 1980+: CNN; 1996+: FOX News, Al Jazeera; 2005+: RT

**Era Flavor Text**
- `eraDoctrine` — key foreign policy doctrine per administration (Containment, Massive Retaliation, Détente, etc.)
- `primaryThreatLabel` — Soviet Union / Terrorism / China+Russia
- `intelMethodLabel` — HUMINT → Satellite → SIGINT/Cyber

*Released by Jordan Koch*
