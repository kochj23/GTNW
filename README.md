# GTNW: Global Thermal Nuclear War

![Build](https://github.com/kochj23/GTNW/actions/workflows/build.yml/badge.svg)
![Tests](https://img.shields.io/badge/tests-1366-brightgreen)
![Version](https://img.shields.io/badge/version-3.40.0-blue)
![AI](https://img.shields.io/badge/AI-NovaAIKit%201.1-purple)
![Platform](https://img.shields.io/badge/platform-macOS%2013.0%2B%20%7C%20iOS%2015.0%2B-blue)
![Swift](https://img.shields.io/badge/Swift-5.9-orange)
![License](https://img.shields.io/badge/license-MIT-green)
![Presidents](https://img.shields.io/badge/presidents-47-red)
![Countries](https://img.shields.io/badge/countries-195-blue)

GTNW is a grand-strategy presidential simulator covering 236 years of history (1789 to 2025). You play one of 47
U.S. presidents, or the leader of any nation on the board in its year. You run the country from a Situation Room
built around a live world map, handle historical and generated crises, manage the budget, foreign aid and a nuclear
arsenal, and deal with a world that moves on its own: the era's wars break out on their dates, the powers race you
for land, and nations rise, rename and fall when they really did, while Nova, your advisor, comments on all of it.
AI is optional: any country can be played by a local or frontier model, a live Claude session or the built-in
rule-based AI, and with AI switched off the whole game runs offline on its own logic. Since 3.24 the AI layer is
[NovaAIKit](https://github.com/kochj23/NovaAIKit), the same AI feature set every one of Jordan's apps uses. You can win by conquest, by endurance, or by peace. The question is whether the only winning move really is not to
play.

The game is inspired by the WOPR computer in *WarGames* (1983), and the Situation Room by *Shadow President* (1993).

Written by Jordan Koch.

![GTNW](Screenshots/main-window.png)

---

<!-- watch-it-play:start -->
## Watch it play itself

AI versus AI, narrated by Nova (an AI voice). Two local models play each other; the narration is written from the game's own record of what happened.

| **Highlights:** [One AI fired 150 nukes. The other only threatened.](https://www.youtube.com/watch?v=x2kRzy0VTVo) | **Full game:** [Two AIs ran 14 turns. One ended the world.](https://www.youtube.com/watch?v=P97O7k9fjdE) |
|---|---|
| <a href="https://www.youtube.com/watch?v=x2kRzy0VTVo"><img src="https://img.youtube.com/vi/x2kRzy0VTVo/hqdefault.jpg" width="360" alt="One AI fired 150 nukes. The other only threatened."></a> | <a href="https://www.youtube.com/watch?v=P97O7k9fjdE"><img src="https://img.youtube.com/vi/P97O7k9fjdE/hqdefault.jpg" width="360" alt="Two AIs ran 14 turns. One ended the world."></a> |

<!-- watch-it-play:end -->

## Contents

- [The 3.x series at a glance](#the-3x-series-at-a-glance)
- [What's in the game](#whats-in-the-game)
- [Text size and skins](#text-size-and-skins)
- [Architecture](#architecture)
- [Turn and data flow](#turn-and-data-flow)
- [Durable game state: the Games DB](#durable-game-state-the-games-db)
- [Who plays each country: brains](#who-plays-each-country-brains)
- [AI options](#ai-options)
- [Local HTTP API and email multiplayer](#local-http-api-and-email-multiplayer)
- [Installation](#installation)
- [How to play](#how-to-play)
- [Source layout](#source-layout)
- [Testing](#testing)
- [Privacy and security](#privacy-and-security)
- [Version history](#version-history)
- [License and credits](#license-and-credits)

---

## The 3.x series at a glance

| Theme | What it adds | Versions |
|-------|--------------|----------|
| **Fighting a war** | Terms of surrender, sized offensives, fleets and amphibious landings, the era's real weapons, a finite army with drafts and militia calls, Congress and the War Powers Resolution, advisor warnings, allied coalitions | 3.2–3.12 |
| **Land and empire** | Unclaimed land, colonies and peoples' land on every continent, resources and income by era, occupation and statehood, Antarctica, group actions, territory money (extraction rates, levies) | 3.3–3.13 |
| **The world around you** | Play any nation with its real cabinet; cabinets and nations that follow history (renames, foundings, absorptions); a living world scaled by difficulty; era-true nations everywhere; Nova's live commentary; the Hall of Infamy; a world watch that turns every war, change of power and world emergency into a decision, with epigraphs from sacred texts, science fiction and military doctrine | 3.11–3.20 |
| **Scenarios** | Pearl Harbor, the Berlin Blockade, Korea 1950, 9/11 and the Gulf War, each with a history scorecard; six techno-thrillers scored on objectives | 3.12–3.19 |
| **Fighting dirty** | Dirty tactics with real era windows, a legal status that tightens with the treaties, an open-or-covert choice and a discovery chance that rises with the era, the scale and the crowd; chemical and biological, incendiaries, starvation and supply, civilians and land, deception, the sea; the other powers use them too | 3.17 |
| **Elections** | The whole American election cycle with the law of each year: the decision to run, the King Caucus or the primaries (Iowa, New Hampshire, Super Tuesday), challengers from your own party, running mates, conventions, the fall campaign, debates, October surprises, the Electoral College, House contingent elections, contested counts, midterms, lame ducks and the 22nd Amendment | 3.21 |
| **Peace** | Four peace victories (treaty network, alliance leadership, economic dominance, Nobel moments) and peace scoring | 3.16 |
| **AI options** | A global Use AI switch, the shared backend ids (Ollama, MLX, TinyLLM, TinyChat, OpenWebUI, Nova Gateway, OpenRouter, OpenAI) with Auto failover, editable URLs, Keychain-only keys over https, status and Test Connection, sanitised replies, and OpenRouter brains that actually send their key (3.23); all of it now from the shared NovaAIKit package, with the drop-in settings screen and status indicator (3.24) | 3.23–3.24 |
| **Watch AI vs AI** | A spectator mode: the computer plays your seat with the same per-country brains as everyone else and the turns run by themselves, with a speed control, pause, and taking the seat at any time; recorded as "AI vs AI" for Nova's journal, never on your leaderboard (3.26); model vs model, each nation on its own backend and model (3.27) | 3.25–3.27 |
| **Small islands** | Thirty-two islands as lands of their own (North Sentinel, Christmas and Cocos, Clipperton, Svalbard, Wake, the Spratlys…): claim the unheld ones, seize held ones from their owner, develop them; empty islands never revolt; islands change hands with their owner | 3.28 |
| **Empire** | Land that pays from its real resources, three empire victories (Manifest Destiny, The Sun Never Sets, Every Rock), claim campaigns, your names on the map, a land market with rival bidders and auctions | 3.29 |
| **Faith** | Theocracies of 57 faiths, each from its founding year: world religions, new religious movements, neopagan, African and diaspora, ancient and indigenous, East Asian | 3.29 |
| **Realistic war** | Attacks only where a nation can reach (borders, navies, the era's bombers and missiles), wars of attrition with outside aid, a daily real-world brief from Nova's feeds for modern games, base rates from 800 historical wars | 3.29–3.30 |
| **Covert programmes and plagues** | An MKUltra-style covert agent programme (hallucinogenic, stimulant or depressant agents by water, food or air), an engineered pandemic that spreads along real borders and trade and can come home, real pandemics on their dates from the cholera waves to COVID-19, chemical terrorism (Tokyo 1995) and state chemical attacks (Halabja 1988) as crises; all abstract, no substances or methods | 3.31 |
| **Names** | Rename your own country and any land you hold, any time and at no action cost, from its dossier, the command box ("rename my country to Freedonia") or the chief of staff (several on one card); a content check refuses slurs, hate and sexual terms and names that mock a faith, while crude jokes and gibberish pass; the people and the world react to the name; the Hall of Cartography keeps every name across games | 3.36 (unreleased) |
| **Chief of staff** | The command box becomes a conversation: talk it through, follow-ups and pronouns, advice grounded only in the game's tools, multi-step plans as numbered cards that run only on your EXECUTE, a grounding guard and DEFCON 1 content rules, any Settings → AI backend with native tool calls, and a model benchmark | 3.35 (unreleased) |
| **Command box** | Type orders in plain English ("attack Madagascar with all air, naval, and army forces that are non-nuclear"); a built-in parser first, the local Ollama model only as a translator into whitelisted orders; a confirmation card with era names, forces committed and held back, and warnings; questions answered from the game; saves and replays keep the orders, not the text | 3.34 (unreleased) |
| **Quality** | Text size, two skins, a silent test mode, a durable Games DB with play history, 1054 tests in seven categories, full determinism from a seed, golden fixtures for GTNW Lite | 3.1–3.33 |

The sections below are grouped by theme; each feature notes the version that introduced it.

## What's in the game

### The Situation Room (home screen)

Everything happens on one screen:

- **Top bar**: date, actions left this turn, popularity, days to the next election, DEFCON, world peace level, the
  Games DB status badge, and the Budget, Save/Load and End Turn buttons. When the text is too big for one row, the
  controls wrap onto a second row.
- **Bordered world map** built from Natural Earth outlines (public domain). Hover or click any country. Zoom to
  World, Region or Country, and pick one of 23 map filters: alliances, ideology, wealth, quality of life, ethic,
  ambition, the five worries, aid need, and more.
- **States and provinces (3.36.0)**: faint inner borders (the **States** toggle in the map controls), names when
  zoomed in, and hover or tap for a state's name, share of the people, holder and unrest. The U.S. goes state by
  state by real admission date (the 13 originals in 1789, Dakota Territory before 1889, 50 from 1959; the seceded
  states fly the Confederacy's colors while it stands); Canada, Mexico, Brazil, Russia, China, India, Australia,
  Germany, France, the UK's four nations, Japan and eight more have their modern provinces from about when they
  took shape (mostly after 1945), undivided before. Rename any you hold (POWER PLAYS → NAMES). Elections are counted state by state with
  real electors for each year, and close states decide close elections (the end screen shows the map). A province
  of a nation in collapse can secede and become a nation; a won war records the provinces the army holds, and the
  surrender sheet can annex just those. The chief of staff lists a nation's states, and orders accept state names.
- **Advisor rail**: seven cabinet posts with names, portraits and briefings.
- **Country dossier**: leadership, quality of life, influence and unrest, the leader's ambition and ethic, the five
  worries, and aid needed by category. City View is opened from here.
- **Escalation ladder** with five rungs: Social, Economic, Covert, Military, Nuclear. Each action carries advice
  and odds.
- **News ticker** and sheets for Budget, Foreign Aid, War Room, World Evaluation, City View, Save/Load and Election
  Night.

### Whose war (new in 3.40.0)

Past 500 global fallout the game is lost for everyone, whoever fired. From 3.40.0 you can see it coming and act:

- **The fallout gauge** sits under the tab bar on every screen: `☢ FALLOUT 380/500 · ELEVATED`.
- **Your chief of staff speaks first** when a war between other nations has the bomb in it, or the fallout climbs.
- **Mediate.** "mediate between India and Pakistan" (or Mediate Conflict on the menu) offers you as go-between in a
  war that is not yours. Both sides must accept; each one's odds come from its relations with you, so the alliances
  you built are what make it work.
- **The after-action report** on the end screen lists who fired at whom and draws the fallout against the line.

### Your chief of staff (new in 3.35.0; regions, groups and typed EXECUTE in 3.39.0)

Press **⌘K** (Orders → Chief of Staff…, or the `>` prompt under the world brief) and talk it through, the way you'd
talk to a person: "How do we stand with France?" "And their allies?" "Who can hit us, and with what?" "Why did my
approval drop?" "Venezuela is the problem. Strike their air bases, then blockade them, then offer a ceasefire." "Do
the same to Cuba." "How'd that go?"

- **A conversation, not a command line.** Replies come in the voice of a chief of staff of the game's year. The
  chief follows pronouns and follow-ups, asks when an order is ambiguous, gives advice with its reasons, and turns
  off-topic requests back to the business of state. Modern skin: a chat; Retro skin: a terminal transcript.
- **You never see it think (3.39.0).** While a reply is coming the panel says what the chief is doing ("Checking
  relations and treaties…", "Drawing up the order…"), not the model's unfinished words. The model's reasoning goes to
  its own channel and is never read; a reply that is the model thinking out loud is sent back once and never shown;
  and the chief may not say an order is "proposed" or "ready for your EXECUTE" unless a card is really on the table.
  When the game refuses an order, you get the game's own reason, word for word.
- **Regions and groups are targets (3.39.0).** "Ally with all of Europe", "become allies with all of the nations of
  South America", "sanction my enemies", "send aid to Latin America", "open trade with Scandinavia", "sanction Iran and
  Iraq", "nuke everyone": a continent, a named part of one (Scandinavia, the Balkans, Central America, the Caribbean,
  Southeast, East, South and Central Asia, North Africa, the Gulf states, Benelux, Iberia, the Baltics), or a group (my
  allies, my enemies, the nuclear powers, the great powers, the hostile or friendly powers, Latin America, the
  Americas, the world) becomes one card listing every nation in it, strongest first. Each nation costs an action;
  **what your actions don't reach carries over** and comes back on a card next turn (or say "continue"). A region
  with no nation that year says so and why: "South America has no independent nation in 1809. Its lands are colonies:
  Spain holds…; Portugal holds Brazil. Deal with Spain or Portugal instead, or say "liberate South America"…".
- **Say it your way (3.39.0).** "Start an alliance with…", "become allies with…", "declare war with…", "take over…",
  "conquer…", and an order in the middle of a sentence ("use everything we have and start a war with Venezuela") are
  read at once, with no model. **Type EXECUTE** ("do it", "yes", "go ahead", "make it so") to run the card on the
  table (a nuclear card arms on the first and launches on the second), **CANCEL** to drop it, **brief me** for the
  morning brief, **continue** for carried-over orders, **end turn** to end the turn. A row of chips above the input
  does the same in one press: BRIEF ME · THREATS · ALLIES · WARS · RANKINGS · ADVICE · END TURN.
- **Three more lookups (3.39.0).** `region` (who is in a region or group this year, with relations, allies and wars,
  the colonies there by owner, and the land that is free), `rankings` (the nations in order by power, military,
  economy, warheads, stability or relations with you, and where you stand) and `briefing`.
- **Grounded in the game.** The model looks things up only through the engine's tools: the top bar, a dossier on any
  nation or land (foreign forces as your intelligence estimate, never the true figure), forces by type, who can reach
  whom, relations, alliances and treaties, the fronts, the budget, the polls, the cabinet and its advice, the news
  wire and your recent orders, and the actions on offer with cost and the odds the Situation Room shows. It never sees
  the RNG or how an order will turn out. Every number and name in a reply must come from a tool result or the
  conversation; a reply that invents one is sent back once, then the invented sentences are dropped.
- **Orders are cards.** The chief proposes; you decide. Orders come back as a numbered plan — **EXECUTE ALL**, one
  step at a time, **REMOVE** a step, **EDIT** it in words, or **CANCEL** — planned by the same planner, whitelist and
  warnings as the command box below, and a nuclear step still needs a second press. What runs is recorded as orders,
  so saves and replays never need the conversation. Standing orders ("if France mobilizes…") are not offered: every
  order needs your EXECUTE at the time.
- **Ready when you are.** The chat model is loaded in the background as soon as a game is on the board; while it
  loads, the panel says "Chief of staff is getting to the office…" and a message waits for it. If the model can't
  load or a reply times out, the chief switches to your Settings → AI model and tries that message again.
- **Instant when it can be.** A plain one-liner the built-in parser reads ("sanction Iran", "who are my allies?") is
  planned or answered at once, with no model. With AI off or the backend down, the chief says so and those still work.
- **Any backend in Settings → AI.** Ollama with native tool calls and the model's thinking in its own channel
  (gpt-oss:120b when you haven't picked a model and the server has it, otherwise your Settings → AI model, qwen3:8b
  by default; a model with no thinking channel is asked without one; see
  [Documentation/CHAT-BENCHMARK.md](Documentation/CHAT-BENCHMARK.md)), OpenAI-compatible backends with their Keychain
  key, and the rest with the tools in the prompt. Nothing else is ever contacted.
- **Content rules at DEFCON 1.** No slurs, nothing sexual, no sweeping claims about a people or a faith, no mockery of
  religion: a reply that breaks them is replaced whole by a neutral line. Requests for chemical or biological weapons,
  assassination, terror or drug operations are declined without asking the model. Messages are capped at 600
  characters; no host name or address is ever shown.
- **The transcript** is kept per game beside your saves (it reopens with the game, up to the turn you loaded) and is
  never part of the save itself.

### The command box (new in 3.34.0, unreleased)

The 3.34 box is now the chief of staff's fast path and planner; everything below still holds for orders.

Press **⌘K** (Orders → Command Box…, or the `>` prompt under the world brief) and type what you want done:

- **Orders:** attack, declare war, invade, bomb, blockade, nuke, ally, sanction, lift sanctions, embargo, make peace,
  ceasefire, deploy *X* to *Y*, send an ambassador, claim, buy or liberate a colony, and the rest of the ladder's
  diplomatic, economic and covert actions. Force words narrow it: "non-nuclear", "naval only", "all air",
  "with 50k troops", "with 200 aircraft", "3 warheads", "the seventh fleet".
- **Questions:** "who can reach me with ICBMs?", "can I reach Brazil?", "what's France's stability?", "who am I at
  war with?", "who are my allies?", "how many actions are left?", "what's the DEFCON?", "help". Answers come straight
  from the game; asking changes nothing.
- **Nothing runs until you confirm.** A card shows the target by its name that year ("Merina Kingdom (Madagascar)"
  in 1850; a colony or unclaimed land is named as such), the exact forces committed by type, what is held back
  (nuclear warheads unless you asked for them), and warnings: out of reach, not enough actions or forces, an
  alliance or treaty broken, a target or its allies with nuclear weapons, DEFCON. **EXECUTE**, **EDIT** or
  **CANCEL**; a nuclear order needs a second, explicit **CONFIRM NUCLEAR RELEASE**. An ambiguous name ("united") or
  a land that is something else in that year asks which one first.
- **The parser comes first.** A built-in, offline parser handles the common phrasings and matches names from the
  game's own data (names, codes, era names, aliases, modern map names, capitals). Only when it cannot read a
  command is the local model asked to translate it: Ollama, the model chosen in Settings → AI (qwen3:8b by default),
  thinking off, JSON-schema output whose every field is a closed list. The model only translates; the engine and the
  seeded RNG decide every outcome. With AI off or Ollama down, the box says so and the built-in phrasings still work.
- **Safe by construction.** Text can only ever become orders from a whitelist of the engine's own player actions
  (no chemical or biological weapons, assassinations or the like); anything else is refused and never runs. Input
  is capped at 200 characters, the model's reply is validated and its words never shown, and the only network
  request is to the configured local Ollama URL.
- **Deterministic.** Saves, replays and the Games DB play history record the resolved orders, never the typed
  text: the same seed and the same orders give the same war.
- Up arrow recalls earlier commands; VoiceOver labels on every control; the retro skin's `C:\GTNW>` prompt blinks
  its cursor unless Reduce Motion is on; works at 2× text size and on iPad and iPhone.

### The calendar

- New games start on Inauguration Day of the era year. A scenario can pick a different date.
- A turn is a **Day, Week, Month (the default) or Year**, with 1, 1, 2 or 4 actions.
- All time-based rates scale with elapsed game time: era technology, arms races, crisis odds, program durations,
  cooldowns, DEFCON calm-down and victory thresholds.
- Budgets, the State of the Union and elections fall on their real dates.
- Saves from before 3.0 load as one-year-per-turn games.

### Advisors and advice

- On every action, the seven advisors recommend **APPROVE**, **CAUTION** or **OPPOSE**, and each gives a reason.
- Advisors keep standing proposals, which you can accept, reject, or answer by asking for an alternative.
- An advisor who is overruled too often resigns. Advisors can also be fired, die in attacks, or leave in a scandal.
- **Period portraits of every cabinet (new in 3.19.0)**: all 180 historical advisors, Washington's cabinet through the
  second Trump administration, have their own portrait from their years in office — 1950s Nixon as Eisenhower's
  vice president, 1976 Bush at the CIA, the 1898 Roosevelt at the Navy Department. Each is a public-domain
  photograph or painting, cropped to the face, its background blacked out and re-rendered in a 256-colour SVGA style
  in the game's red-and-yellow frame with a role tag. They replace the generic post portraits wherever advisors
  appear; invented advisors keep the Shadow Pack art or initials. Built by `tools/cabinet_portraits`; every source is
  credited in [Documentation/PORTRAIT_CREDITS.md](Documentation/PORTRAIT_CREDITS.md).

### World leaders and computer-run countries

- Every leader has ambition and ethic (each rated 1 to 6), an ideology and a leadership score.
- Leaders also carry **five worries**: nuclear, military, political, economic and social. These drive what
  computer-run countries do, and a sharp rise in a worry becomes a crisis.
- **Nations played by a model** (Nova, a local Ollama model or a frontier model) read a brief of their own state,
  friends, rivals, wars and memory, the player's record (wars started, nuclear use, friends attacked, approval), and
  their own fogged estimates of the nations that matter to them; their wars go before the same war council.

### Domestic politics

- Popularity and polls, plus presidential elections, which can be turned off (see **The election cycle** below).
- Impeachment escalates month by month when you are both unpopular and ruthless.
- Assassination risk rises with ruthlessness and very low approval. Extreme unrest at home can end in civil war.
- **Presidential powers**:
  - 10 kinds of executive order
  - 6 kinds of pardon
  - Presidential addresses with cooldowns
  - Cabinet firings, which have knock-on effects on loyalty and approval
- **The home front** (new in 3.36.0; the HOME FRONT button, the command box and the chief of staff): power plays any
  President in any era can try, each with the cabinet's honest read-out and a bill that comes due later.
  - *Troops in your own states* over a governor's objection: order restored in a state in turmoil, unrest in a quiet
    one; the state votes against you, the governor sues, and a state pushed past its breaking point may try to leave.
  - *Fixing the numbers*: fire the chief statistician and the official figures look better, with an error that grows
    each month. The true figures stay in the engine and leak sooner or later; markets and the polls react. The sheet
    marks every figure OFFICIAL or LEAKED.
  - *The central bank* (the Bank of the United States 1791–1811, the Second Bank 1816–36, the Federal Reserve from
    1914; none in between): pressure it or overrule it for growth and approval now, inflation and borrowing costs later.
  - *Equity stakes* in strategic industries of the era (railroads to semiconductors): dividends and leverage, and
    conflict-of-interest scandals.
  - *Staying in power*: defy the 22nd Amendment or postpone the election (Congress, the courts, the states and the
    military each get a say; success is its own ending, failure almost always removal), or seek the amendment's repeal
    lawfully. Before 1951 a third term is legal and only costs votes.
  - *A missile shield* (from 1957; it breaks the ABM Treaty 1972–2002): years and billions, then it stops a fixed share
    of the warheads aimed at you (10–30% by era, never most of them).
  - *Nuclear tests*: deterrence up, relations down; atmospheric tests violate the Limited Test Ban Treaty from 1963
    and leave fallout, underground ones break the 1992 moratorium.

### The election cycle (new in 3.21.0)

You always know you are in an election. The Situation Room's top bar counts down to the next step (IOWA CAUCUSES
IN 42 DAYS, LAME DUCK: 40 DAYS LEFT), every step is posted to the ticker, and the ones that matter are decision
cards. Election decisions jump the crisis queue and are never dropped; any still unanswered on election night are
decided by your campaign staff and reported.

Each cycle follows the law and party practice of its year (`ElectionHistory`, `ElectionRules`, `ElectionCycle`):

| Step | When | What happens |
|------|------|--------------|
| Decision to run | Spring of the year before (1972+), November before (1912–68), January (earlier) | Announce, announce early with a war chest, or retire. Term-limited Presidents are told, years ahead, and decide how hard to campaign for the nominee. |
| Challenge | December before (1912+), February (earlier) | History's challengers (TR 1912, Kefauver 1952, McCarthy 1968, Reagan 1976, Ted Kennedy 1980, Buchanan 1992, and the convention fights that denied Fillmore, Pierce, Andrew Johnson and Arthur) or one drawn by your unpopularity. |
| Nomination | King Caucus 1796–1824; legislatures 1828; conventions 1832+; primaries matter from 1912 and bind from 1972 | Iowa (1972+), New Hampshire (1920+), Super Tuesday (1988+), the final primaries; lose one and you can fight on, go negative, or withdraw like Truman and LBJ. Lose the delegates and the convention denies you the nomination. |
| Running mate | Before the convention (1804+, after the 12th Amendment) | Keep the VP, balance the ticket, or gamble on a rising star. |
| Conventions | The opposition first, then yours (its date moves with the era) | The opponent's bounce; your acceptance speech theme (a letter before 1932, television from 1952). |
| Fall campaign | Labor Day | Front porch, whistle-stop, radio, TV and digital ads, a swing-state ground game, the Rose Garden, or going negative, by era. |
| Debates | 1960, then 1976+ (VP debates 1976 and 1984+) | Prepare with mock debates, run on your record, or rehearse zingers. |
| October surprise | Late October | A leak, a deal abroad, bad numbers, opposition research, a hurricane at home. |
| Election night | Tuesday after the first Monday of November | Popular vote (from 1824) and the Electoral College, with that year's elector count and majority; third parties can carry states; the popular-vote winner can lose the College. |
| After | Electors meet, Congress counts (Feb → Jan 6 from 1937), Inauguration (Mar 4 → Jan 20 from 1937) | No majority: the House decides under the 12th Amendment. Narrow loss: concede, demand recounts, or go to court. A defeated, retired, term-limited or denied President serves as a lame duck until Inauguration Day, when the game ends. |
| Midterms | Every other November | Campaign for the party, stay above the fray, or nationalize it; the President's party usually loses House seats, which moves congressional support. |

Historical Presidents start with their real record: Reagan begun in 1985 has already been elected twice and cannot
run in 1988; Trump in 2025 is serving his second (non-consecutive) term; Truman was exempt from the 22nd Amendment;
Ford, who served more than two years of Nixon's term, could be elected only once. Opponents are history's nominees
(Carter in 1980 faces Reagan); after 2024 they are invented.

```mermaid
flowchart LR
  D[Decision to run] -->|run| N[Caucus / primaries / convention]
  D -->|retire or term-limited| L[Lame duck]
  N -->|denied| L
  N --> R[Running mate] --> C[Conventions] --> F[Fall campaign] --> DB[Debates] --> O[October surprise] --> E{Election night}
  E -->|majority| W[Four more years]
  E -->|lost| X{Close?}
  X -->|recount / courts| W
  X -->|concede| L
  E -->|no majority| H[House decides] --> W
  H --> L
  L --> I[Inauguration Day: game over]
```

### Budget and foreign aid

- **Federal budget**: four taxes and four spending lines on a year-end cycle. It feeds growth, quality of life,
  military strength and the foreign-aid pool.
- **Foreign aid** comes in five categories. Recipients may thank you, join in, or refuse the aid.

### Fighting a war

- **War Room**: fronts with weekly fighting, morale, and U.S. troop commitments. A country that surrenders to
  another computer-run country gets a government shaped like the victor's.
- **Military alliances** with era-accurate membership:
  - NATO's Article 5 brings in every member, with members from 1949 up to Sweden in 2024.
  - The Warsaw Pact exists from 1955 to 1991.
  - AUKUS, CSTO, SCO, the Arab League, ASEAN and the African Union give partial collective defense.
- **Nuclear arms race**: a power that falls 40% or more behind builds up at era-appropriate rates. SALT I, START I and
  New START caps bring arsenals down. All nine nuclear states use SIPRI/FAS warhead, ICBM, SLBM and bomber counts.
- **DEFCON** runs from 5 down to 1. Nuclear strikes play cinematic sequences.
- **Other theaters**: cyber warfare, economic warfare, and covert operations.
- **Terms of surrender (new in 3.2.0)**: when a country surrenders to the United States (or to a side the U.S.
  fought for), you decide its future on a WOPR-style *Terms of Surrender* screen, with a one-line take from the
  relevant advisor on every option:
  - **Annex it as a U.S. territory.** The map shows it in U.S. blue under white hatching with a dashed border and a
    `U.S. TERRITORY` tag, under every map filter; the legend has a *Territory* entry and the dossier a badge. Its
    nuclear arsenal is seized into the U.S. stockpile, it joins the U.S. alliance, and it stops acting on its own.
    Occupation has costs: unrest that turns into insurgent attacks (never a change of government), output cut by 30%
    while it is rebuilt, relations with rivals down 20 and with everyone else down 10 (allies 3), and more outrage
    at home.
  - **Let it form a new government of your choosing**: Democratic Republic, Constitutional Monarchy, Military Junta,
    Communist One-Party State, Theocracy, Provisional Government or Client State. Each sets the country's
    government, ideology, camp, stability and relations with Washington (see the table below).
    3.37: a government you install counts as land you hold (score, empire goals, renaming, the end screen) while it
    stands, stays at peace with you and keeps relations at 20 or more; it pays tribute, half the land's base output as
    a territory, instead of a territory's income.
  - The screen can't be dismissed. A choice still open when you end the turn falls back to the pre-3.2 settlement
    (a government shaped like the victor's). Saves keep territories and open choices; older saves load unchanged.

  | New government | Camp | Stability | Relations with U.S. | Notes |
  |---|---|---:|---:|---|
  | Democratic Republic | Western | 45 | +55 | Elections every 8 turns |
  | Constitutional Monarchy | Victor's | 55 | +45 | The steadiest choice |
  | Military Junta | Independent | 25 | +20 | Least stable, ambitious |
  | Communist One-Party State | Eastern | 50 | −20 | Turns toward Moscow |
  | Theocracy | Non-aligned | 40 | −10 | Restless |
  | Provisional Government | Non-aligned | 30 | +35 | Elections in 2 turns |
  | Client State | Victor's | 35 | +85 | Joins the U.S. alliance; resented at home |

  ```mermaid
  flowchart TD
      F[Front resolves: attacker won] --> Q{Did the U.S. attack,<br/>or fight on the winning side?}
      Q -- no --> V[Victor installs a government<br/>shaped like its own]
      Q -- yes --> P[ShadowState.pendingSettlements<br/>Terms of Surrender sheet]
      P --> A[Annex as U.S. territory]
      P --> G[Choose the new government<br/>7 types]
      P -. still open at next turn .-> V
      A --> M[Map: U.S. colour + hatching + U.S. TERRITORY tag<br/>arsenal seized, insurgency, world reaction]
      G --> N[Government, ideology, camp,<br/>stability and relations set]
  ```
- **Size your offensives (new in 3.4.0)**: before a ground invasion, air strike, bombardment or nuclear strike, the
  action sheet shows a **Force size** step: Probe / Standard / Overwhelming presets plus a slider per force the attack
  uses (ground troops in thousands, aircraft sorties, warheads), bounded by what the U.S. has free right now and by the
  era (no aircraft before 1914, no warheads before 1945). A read-out shows the honest consequences from the engine's own
  formulas. **Standard is exactly the pre-3.4 attack** (3 / 5 / 10 warheads by action, the War Room's opening force of
  35% of the force pool, a fifth of the air arm). Expeditions to unclaimed land are sized in troops alone (5K standard;
  1K is enough, and the force stays on as the garrison).

  | Effect | Rule (m = chosen ÷ standard) |
  |---|---|
  | Success odds | min(1, √m): only an undersized attack can fail |
  | Target's relations | the action's usual change × (0.75 + 0.25 m) |
  | Rest of the world | −round(4 × (m − 1)) relations, ruthlessness +round(5 × (m − 1)), for m > 1 |
  | Escalation | m ≥ 2 raises DEFCON one more step |
  | Ground troops | the new front opens with the chosen troops; the War Room then fights it (more troops: better odds, more casualties both ways); they are tied up until it ends |
  | Air | aircraft lost = sorties × 4% × enemy strength, out of the air arm for the rest of the game; a bigger raid kills 5% × (m − 1) of the enemy's front line |
  | Nuclear | the chosen warheads go to the existing strike: damage, radiation, casualties, and retaliation up to twice as many |

  ```mermaid
  flowchart LR
      A[Pick an offensive] --> K{AttackSizing.kinds}
      K -- none --> X[Unsized action<br/>as before]
      K -- troops / aircraft / warheads --> S[Force size step<br/>Probe · Standard · Overwhelming · sliders]
      S --> B[Bounded by free forces<br/>and the era]
      B --> E[executeShadowPresidentAction<br/>size → m]
      E --> O[Odds, relations, world reaction,<br/>DEFCON, fronts, losses]
      E --> P[play event attack_ordered<br/>e.g. 12 warheads]
  ```
  Computer-run countries still attack at their fixed sizes.
- **Naval operations (new in 3.5.0)**: "Send the Fifth Fleet to Japan!" **Fleet** on a country's dossier (and **Fleet
  orders** on unclaimed coastal land) opens the fleet-order sheet: pick a **named U.S. fleet of the era**, a mission and
  how much of the fleet to commit (Probe 25% / Standard 50% / Overwhelming 100%, the 3.4.0 sizing step).
  - **Fleets by era** (`NavalModel.fleets`, from `Documentation/arsenal`): no U.S. navy until 1797 and no named
    squadron before the Mediterranean Squadron (1801); the distant-station squadrons (Pacific, West India, Brazil, East
    India, Home, Africa), the Union blockading squadrons, the European, North Atlantic and Asiatic squadrons, the
    Flying Squadron (1898), the Great White Fleet (1907–09), the Atlantic and first Pacific Fleets, the U.S. Fleet of
    the treaty years, then the Pacific and Atlantic Fleets (1941–) and the numbered fleets with their real gaps and home
    ports (Fifth Fleet 1944–47 and from 1995 in Bahrain; Second Fleet 1950–2011 and from 2018; Seventh Fleet at
    Yokosuka). Ship counts are era-typical: sail and steam surface ships, submarines from 1900, carriers from 1922,
    amphibious ships from 1942. No carriers in 1850.
  - **Missions**: *show of force* (pressure and tension, not war), *blockade* (war; the target's output falls every
    turn on station), *naval strike* (war; damage and casualties with the era's weapon, e.g. Tomahawks only from
    1983), *amphibious invasion* (opens a front with the landing force, or takes unclaimed coastal land outright).
  - **Transit** takes great-circle distance ÷ era speed (sail 150, steam 350, modern 900 km a day) in game days; the
    fleet is drawn on the map with a dashed wake in both skins. On arrival the target's navy and air force engage it:
    up to a quarter of its ships lost, by the defender's share of combined strength. A fleet on station ties up its
    ships until recalled. **Landlocked targets can't be reached** and the sheet says why.

  ```mermaid
  flowchart LR
      O[Fleet orders: fleet of the era,<br/>mission, commitment] --> G{fleetOrderProblem}
      G -- landlocked / not in era / already out / no actions --> X[Refused with the reason]
      G -- ok --> U[Under way: days = km ÷ era speed<br/>map marker + wake]
      U -- arrives --> E[Engagement: ships lost<br/>by defender's share]
      E --> M{Mission}
      M --> S[Show of force: relations, anxiety]
      M --> B[Blockade: war, output falls each turn]
      M --> K[Strike: war, damage, casualties]
      M --> A[Amphibious: front opens,<br/>or unclaimed land claimed]
      S & B & K & A --> T[On station until recalled<br/>play events fleet_ordered / fleet_action]
  ```
- **Era weapons catalog (new in 3.6.0)**: every attack option the United States actually had, by year, from a
  bundled table of 47 options (`ArsenalCatalog`, generated from the research in `Documentation/arsenal/`). Under each
  action the sheet shows the era's arsenal (e.g. *ARSENAL 1918: Infantry · Field artillery · Horse cavalry · Armor*)
  and, for anything restricted or banned, its status and treaty. Nothing nuclear appears before Trinity (16 Jul 1945).
  - **Chemical and biological weapons** are new attack options on the Military rung. They're labelled, never hidden,
    and priced by legal status (design choices): a pre-treaty era such as 1917–18 costs little abroad; the restricted
    years (Geneva Protocol, signed 1925, ratified 1975) cost more; **treaty-banned** use (Chemical Weapons Convention
    1997, Biological Weapons Convention 1975) costs every relationship, allies doubly, brings sanctions on U.S. output
    and opens impeachment hearings.
  - **Destroyed stockpiles can't be used off the shelf**: chemical after 7 Jul 2023, biological after 1969 (the
    program ran 1943–1969). The President must first **restart the program** (Covert rung): 2 years for chemical,
    3 for biological, with a 35% a year chance of discovery before it is ready, which carries the same treaty-banned
    penalties. INF-range ground missiles (1988–2019) are labelled treaty-banned too.
  - Encyclopedia level only: names, dates, game effects and diplomatic consequences.

  ```mermaid
  flowchart TD
      D[Date] --> C{ArsenalCatalog}
      C -- before the option existed --> H[Hidden: e.g. no nukes before 16 Jul 1945,<br/>no chemical before 1917]
      C -- stockpile exists --> L{Legal status}
      C -- stockpile destroyed --> R[Restart the program<br/>2–3 years, 35%/yr discovery risk]
      R -- ready --> L
      R -- discovered --> P
      L -- legal, e.g. 1918 --> S[Small opinion cost]
      L -- restricted --> M[Moderate cost]
      L -- treaty-banned --> P[World and allies furious, sanctions,<br/>impeachment hearings open]
  ```
- **Congress and the war powers (new in 3.8.0)**: the top bar shows Congress's support **by chamber** (the House
  follows the public more, the Senate less) and any **War Powers clock**. **Congress** on a dossier asks for a
  *Declaration of War* or an *Authorization for Use of Military Force* (one action). Both chambers vote, with odds from
  their support, the public's war support and the casus belli (the target attacked us, struck us with nuclear weapons,
  is at war with an ally, or is plainly hostile); an authorization is easier than a declaration. A pass rallies the
  country; a rebuff costs approval and support. From the **War Powers Resolution (7 Nov 1973)**, hostilities the U.S.
  starts or joins without authorization start a 60-day clock, with warnings at 45 and 60 days, then 30 days to
  withdraw; defying it costs Congress's support and adds outrage. Congress's support drifts monthly with approval and
  outrage. **Impeachment** is a visible process (inquiry → articles → House vote → Senate trial) and ends in a
  **Senate trial that needs two-thirds to convict**; an acquittal ends it. Party control isn't modelled.
- **Advisor warnings (new in 3.8.0)**: before any major action (invasion, air strike, bombardment, blockade, nuclear
  strike, chemical or biological weapon, annexation, land claim, fleet order) the **Joint Chiefs**, the **Secretary of
  State** and the **Vice President** each give one line, from the same numbers the engine uses: odds and losses,
  the world's reaction and treaties, approval, the War Powers clock and impeachment pressure. Overrule (proceed) or
  cancel. *Settings → Advisor warnings* turns them off.

  ```mermaid
  flowchart TD
      A[Major action] --> W{Advisor warnings on?}
      W -- yes --> L[Joint Chiefs · Secretary of State · Vice President<br/>odds, losses, world, approval, Congress]
      L --> O{Overrule or cancel}
      W -- no --> X[Act]
      O -- overrule --> X
      X --> H{Hostilities after Nov 1973<br/>without authorization?}
      H -- yes --> C[War Powers clock: 60 days + 30 to withdraw<br/>warnings at 45 and 60]
      C -- defied --> P[Congress support −15, outrage +15]
      Q[Ask Congress: declaration / AUMF] --> V{House and Senate vote}
      V -- pass --> K[Authorized: clock cleared, rally]
      V -- fail --> F[Approval −3, support −5]
      P --> I[Impeachment: inquiry → articles → House vote → Senate trial, ⅔ to convict]
  ```
- **Draft and mobilization (new in 3.9.0)**: U.S. troops are finite and era-based: the standing army and Guard of
  the day (20K in 1850, 200K in 1913, about 1.1M today) plus draftees while a historical draft is in force (Civil War
  1863–65, 1917–18, 1940–47, 1948–73; trained over six months). After 1973 the force is all-volunteer; **Troops** in
  the top bar opens Manpower, where the President can **call a draft** (+500K or more over six months; approval −8,
  Congress −5, less in wartime) or **mobilize the reserves** (+30% in a month). Invasions, expeditions, garrisons and
  troops sent to the War Room all draw on this pool, so you can't send troops you don't have.
- **Also in 3.9.0**: computer-run countries size their own attacks with the 3.4.0 model (aggressive ones go in
  overwhelming, cautious ones probe, already-dominant ones hold back); the World Map card grid shows unclaimed land
  (claim and name it there too) and a Rename button on U.S. territory cards.

  ```mermaid
  flowchart TD
      M[Manpower: standing force of the era<br/>+ historical or called draft] --> F[Free troops]
      F --> S[Sizing, expeditions, War Room]
      F --> G[Garrisons]
      G --> O[Occupation each turn:<br/>insurgency and stability drift]
      V[Government: governor / elections / self-rule] --> O
      O -- boiling a year, too few troops --> L[Breaks away]
      O -- 5 years, stable, quiet, elected --> P[Petition Congress]
      P -- pass --> ST[Statehood: the Nth state, a new star, +1000 score]
  ```
- **Allied coalitions (new in 3.12.0)**: **Coalition** on a dossier asks the era's treaty allies (NATO from 1949, the
  Warsaw Pact…), alliances made in play and friendly nations (a coalition of the willing) to join an operation
  against that country, one action for all. Each decides by its relations with you, its ties to the target and the
  legitimacy of the action: a legislative authorization or a real casus belli helps, chemical or biological weapons
  drive allies away. Members send a tenth of their forces to the front and **share the world's reaction**; those who
  refuse cool a little. The sheet shows each nation's odds from the same formula.

### Power plays (unreleased)

Select a nation and press POWER PLAYS, or type the order:
- **Buy a land or a nation:** "offer to buy Greenland". The campaign then moves through tariffs on the objectors,
  posturing, and a framework deal or war.
- **Emergency powers:** "declare a national emergency over trade", then "emergency tariffs on Canada under section
  232". Each order lists its legal authority and the date of its court ruling. A struck-down order can be reissued
  under another authority.
- **Leader capture raid:** "capture the leader of X". The card shows the odds and the legal warnings.
- **Limited strikes:** "precision strike on X", "strike boats off X", or "strike X's nuclear facilities". These are
  not a declared war, but they start the War Powers clock.
- **Renaming:** "rename the Gulf of Mexico to …" or "rename the Department of Defense to …". Your map uses your names,
  and other nations decide whether to use them.

### Fighting dirty (new in 3.17)

Jordan's rule for this part of the game: **it's only illegal if you get caught.** The **TACTICS** panel lists what
the President could do that he is not supposed to, in the era he is actually in. Every tactic carries four things:

- **a real era window** — what existed when. A research programme can pull something earlier only where the era's
  technology plausibly allowed it, and the panel says in plain words why it cannot: a 1790s war-gas programme is
  refused because electrolytic chlorine plants date from the 1890s and the first gas attack from 1915.
- **a legal status by era** that tightens with the real treaties — the Paris Declaration 1856, the Lieber Code 1863,
  Hague 1899 and 1907, the Geneva Protocol 1925, the Geneva Conventions 1949, the BWC 1975, the CCW 1980, the CWC
  1997, Ottawa 1997 and the Rome Statute 2002 — reusing the weapons catalog's `LegalStatus` and its treaty costs.
  The panel shows the status and the treaty that set it.
- **an open or covert choice.** A covert use has a discovery chance per use that rises with the scale ordered
  (Probe / Standard / Overwhelming), with the era — a partisan press before 1850, a mass press to 1915, aerial
  reconnaissance and war correspondents to 1960, reconnaissance satellites to 1990, modern intelligence after — and
  with how many people are in on it. One quartermaster keeps a secret; a squadron does not.
- **a real benefit**, so the choice is tempting.

The bill lands mainly on discovery: relations with the target and with the world, allies, ruthlessness, approval,
sanctions and impeachment hearings, a quarter again on top for the cover-up, and from 1945 a chance of a war-crimes
tribunal (10% to 1993, 20% to 2002, 35% under the Rome Statute). A covert use always costs a fifth of its
ruthlessness anyway, because the men who carried it out know what they did. Everything is recorded in the Hall of
Infamy and Nova has something to say about all of it. **Stances** (3.17.2) are tactics that stay in force instead of
being ordered once: they do their work every turn, pay about a third of their price a year while they run, and lapse
by themselves when their conditions go.

The six groups below arrived one release at a time, 3.17.0 to 3.17.5; 3.17.6 gave the same catalog to the other
powers and added the record of the age.

**Early chemical and biological (3.17.0)**

| Tactic | Era | Legal status over time |
|--------|-----|------------------------|
| **Crude war-gas programme** — four years and $12B to put chlorine and phosgene in shells before the Army had them | 1880– | legal → Hague 1899 → Geneva Protocol 1928 → CWC 1997 |
| **Contaminated goods** — the Fort Pitt precedent of June 1763, by British officers; low, random effect and a real chance it comes back into your own camps | 1789– | legal → Lieber Code 1863 → Hague 1899 → Geneva 1949 |
| **Gas against a resisting people** — Spain in the Rif 1921–27, Italy in Ethiopia 1935–36; breaks resistance before you take the land | 1920– | Geneva Protocol (signed, unratified) → banned 1928 → CWC 1997 |
| **Human-subject biological programme** — Unit 731 at Pingfang, 1932–45; three years to an arsenal, ruinous if found | 1932– | Geneva Protocol → Geneva 1949 → BWC 1975 → Rome Statute 2002 |
| **Defoliants** — Operation Ranch Hand, Jan 1962 – Jan 1971, about 20 million gallons; the dioxin bill arrives twenty years later | 1961– | legal → EO 11850 (1975) → CWC 1997 |

**Incendiaries by era (3.17.1)**

| Tactic | Era | Legal status over time |
|--------|-----|------------------------|
| **Heated shot** — furnace-heated round shot into hulls and waterfronts; Gibraltar 1782 | 1789–1865 | legal throughout |
| **Congreve rockets** — in service from 1805; Boulogne 1806, Fort McHenry 1814, Veracruz 1847 | 1805–1870 | legal → Lieber Code 1863 |
| **Incendiary shells and arson** — "Greek fire" into Charleston 1863, the New York hotels 25 Nov 1864; the one fire a single agent can set quietly | 1861–1945 | legal → Lieber 1863 → Hague 1907 → Geneva 1949 |
| **Burn the towns** — Washington 1814, Atlanta and Columbia 1864–65, the Shenandoah 1864 | 1789– | legal → Lieber 1863 → Hague 1907 → Geneva 1949 → Rome Statute 2002 |
| **Flamethrowers** — Hooge 30 July 1915; the Pacific from 1943 | 1915– | legal → CCW Protocol III 1983 |
| **Napalm and white phosphorus** — Fieser at Harvard 1942–43, in combat 1944 | 1942– | legal → CCW Protocol III 1983 → Rome Statute 2002 |

Byzantine Greek fire — first used in the defence of Constantinople in 672 and credited to Kallinikos of Heliopolis —
is older than this game and its recipe was lost; the nineteenth-century shells only borrowed the name. The panel
says so.

**Starvation and supply (3.17.2)**

| Tactic | Era | Legal status over time |
|--------|-----|------------------------|
| **Scorched earth** — Russia ahead of Napoleon 1812, the Shenandoah 1864, Boer farms from 1900 | 1789– | legal → Lieber 1863 → Hague 1907 → Geneva 1949 → AP I Art. 54 1977 → Rome Statute 2002 |
| **Starvation blockade** *(stance)* — the Anaconda plan 1861, the British blockade of Germany 1914–19 | 1789– | Declaration of Paris 1856 → Geneva IV 1949 → AP I 1977 → Rome Statute 2002 |
| **Destroy the herds** — the hide hunt that took the southern bison herd 1872–74 and the northern by 1883 | 1868–1884 | legal; a Texas bill to stop it was vetoed in 1875 |
| **Requisition the harvest** — an occupied territory's grain, then the famine a year later | 1789– | legal → Lieber 1863 → Hague Art. 52 1907 → Geneva IV Art. 55 1949 → Rome Statute 2002 |
| **War-profiteering contracts** — the embalmed beef of 1898 and the Dodge Commission | 1861– | legal → Pure Food and Drug Act and Meat Inspection Act 1906 |

The 1906 food laws are the one per-tactic exposure modifier in the model: after them a ration scandal is two and a
half times likelier to come out.

**Civilians and land (3.17.3)**

| Tactic | Era | Legal status over time |
|--------|-----|------------------------|
| **Reconcentration camps** — Weyler's Cuba Feb 1896, Batangas from Dec 1901, the Boer War camps 1900–02 | 1896– | legal → Hague 1907 → Geneva IV Art. 49 1949 → Rome Statute 2002 |
| **Forced removal** — the Indian Removal Act 28 May 1830 and the Cherokee removal of 1838–39 | 1830– | lawful under the Act (and against *Worcester v. Georgia*) → Hague 1907 → Geneva 1949 → Rome Statute 2002 |
| **Internment** — Executive Order 9066, 19 Feb 1942; redress under the Civil Liberties Act of 1988 | 1942– | lawful (EO 9066, *Korematsu*) → Non-Detention Act 1971 → Rome Statute 2002 |
| **Maximum extraction** — the Congo Free State's rubber quota, 1885–1908 | 1789– | legal → Hague IV Art. 52 1907 → Geneva IV Art. 55 1949 → Rome Statute 2002 |
| **Coercive interrogation** — the water cure in the Philippines 1900–02, Algiers 1957, enhanced interrogation after 2001 | 1789– | legal → Lieber Code Art. 16 1863 → Geneva 1949 and the Convention against Torture → Rome Statute 2002 |

Maximum extraction is a fifth `ExtractionRate` (×4 income, +50 insurgency, −6 stability a month, −10 world relations
a year, the same revolt risk as Plunder). It is reached only from the TACTICS panel, never from the ordinary rate
buttons, because it is a tactic the game prices by era and not a setting.

**Deception (3.17.4)**

| Tactic | Era | Legal status over time |
|--------|-----|------------------------|
| **Manufactured pretext** — Mukden 1931, Gleiwitz 1939, Northwoods (proposed and refused) 1962, Tonkin 1964; a casus belli Congress accepts until it is exposed | 1789– | legal → UN Charter Art. 2(4) 1945 → Rome Statute 2002 |
| **Yellow journalism** — Hearst and Pulitzer from 1895, the de Lôme letter and the *Maine* | 1895– | legal throughout |
| **Enemy uniforms** — Operation Greif, December 1944 | 1789– | legal → Hague IV Art. 23(f) 1907 → perfidy under AP I 1977 → Rome Statute 2002 |
| **Counterfeit the enemy's currency** — the Continental dollar 1776–79, Operation Bernhard 1942–45 | 1789– | legal → the 1929 counterfeiting convention (in force 1931) |
| **The opium trade as state policy** — the wars of 1839–42 and 1856–60 | 1789– | legal → the Hague Opium Convention 1912 → the Single Convention 1961 |

A pretext is the one tactic that changes what Congress will vote for: it is added to the real casus belli in the
war-powers model, and when it is exposed Congress annuls the authorization it bought. The **Drug Operations** covert
action the game already had now pays into your funds and costs the target stability — and runs at three times the
scale wherever the opium trade is state policy.

**The sea, and what is left on the ground (3.17.5)**

| Tactic | Era | Legal status over time |
|--------|-----|------------------------|
| **Press gangs** — the *Chesapeake* affair 22 Jun 1807 and a cause of the war of 1812; men on top of the era's cap | 1789–1835 | legal by custom |
| **Unrestricted submarine warfare** *(stance)* — Germany 1915 and 1917, the American order of 7 Dec 1941; neutrals go down too | 1915– | legal → London Naval Treaty 1930 → the London Protocol 1936 → Rome Statute 2002 |
| **Hired foreign troops** — about 30,000 German auxiliaries hired by Britain from 1776; their sovereign can recall them | 1789– | legal → AP I Art. 47 1977 → UN Mercenary Convention 2001 (the U.S. is not a party) |
| **Mines and booby traps** — Rains's land torpedoes at Yorktown, May 1862; they go on killing for thirty years | 1862– | legal → CCW Protocol II 1983 → Ottawa 1999 (the U.S. never joined) |
| **Firebomb the cities** *(stance)* — Guernica 1937, the Blitz, Dresden, Tokyo 9–10 Mar 1945 | 1937– | legal (the 1923 Hague air rules were never adopted) → AP I 1977 (unratified by the U.S.) → Rome Statute 2002 |

Pressed crews and hired regiments are the only men in the game that sit **on top of** the era's manpower tables.
Hired regiments are also the only troops a foreign government can take back: fall below −20 with their sovereign, or
end up at war with him, and they go home.

**The other powers (3.17.6)**

The President is not the only one who fights dirty. A computer-run power at war may reach for the same catalog,
limited to what its era allows, at about a third of the effect of the President's own order — and the world's
opinion of it falls by the same treaty cost he would have paid.

Beside that runs **the record of the age**: twenty-seven dated entries for what other powers really did, fired on
their real dates when the power is on the board and still following history. The two Opium Wars; the Congo Free
State and Casement's report of 1904; the Boer War camps; the Herero and Nama, 1904–08; the Armenian deportations
from 24 April 1915; unrestricted submarine warfare in 1917; the Rif; Mukden 1931; the Holodomor; Unit 731; Ethiopia
1935–36; Guernica; Nanjing; Gleiwitz; the Blitz; the Holocaust; Operation Bernhard; Operation Greif; the Khmer
Rouge; Rwanda. And, as the context of the early eras and as the end of it: the slave economy of the cotton South
and the sugar islands, Britain's Slave Trade Act of 1807, the U.S. import ban of 1808, abolition across the British
Empire in 1833, the Emancipation Proclamation of 1 January 1863 and the Thirteenth Amendment of 6 December 1865.
An atrocity costs its actor the world's opinion; abolition blames nobody. The Records screen keeps the list under
**THE RECORD OF THE AGE**.

**Not in the game, deliberately.** There is no player action for chattel slavery or slave labour, and none for
genocide or ethnic cleansing — and there never will be. Both are in GTNW only as history and as what other powers
do: the slave economy as early-era context, abolition in 1865 as a real event, and the historical genocides as
entries in the record of the age. A test enforces it: no tactic is named for them, and none of the recorded
genocides has a matching tactic id.

### Land and empire

- **The empire release (3.29.0)**:
  - **Land that pays**: every territory yields from its CIA World Factbook natural resources (oil from 1900, uranium
    from 1945, lithium from 2000…), its farmland and its coastline, valued against the owner's economy and rising up
    to +50% over ten years held. The dossier shows each land's yield; RESOURCES shows the total.
    3.36: a new territory says "Develops in N months: $X a year at full output" until it does; **INVEST** (one action,
    era-priced) brings it six months closer. Science is prestige, not money: Antarctica pays nothing after the whaling
    era unless developed. "claim all of Africa", "buy all of Asia" and "develop all of Africa" take every land there
    that can take the order. 3.37: the Govern sheet lists every land still developing (income now and developed,
    months left, the cost) with an INVEST button that gives the command box's own order.
  - **Empire victories**: *Manifest Destiny* (every land of North America, 1000 pts), *The Sun Never Sets* (land in
    every region, 1200 pts), *Every Rock* (all 32 small islands, 900 pts). Goals already met when the game starts
    don't count. RECORDS → EMPIRE shows the progress.
  - **Claim campaigns**: UNCLAIMED → *CAMPAIGN: EMPTY ISLANDS*, a region, or the lands you tick. One action launches
    it; it then lands 1 a day/week, 2 a month or 6 a year under the ordinary claim rules until done, out of free
    troops, or out of money. CANCEL calls it off.
  - **Your names on the map**: renamed lands are labelled in bold on the map; RECORDS → NAMES lists original → your
    name, with dates. The news uses the current name. 3.36: your own country can be renamed too (RENAME on its
    dossier, "rename my country to …" in the command box, or ask the chief of staff); a mocking or unpronounceable
    name costs some stability (or approval at home) and most capitals refuse to use it, a dignified one is mostly
    recognized. Slurs, hate and sexual terms and names that mock a faith are refused with a one-line reason. RECORDS →
    NAMES also shows the Hall of Cartography: every name you have used, in every game.
  - **Land market**: a rival power may outbid you on a purchase or a historical acquisition (40% before 1919, 25%
    after): RAISE once or WALK AWAY. Powers auction or offer you colonies they want rid of (unstable, in revolt, or
    over 6,000 km from home), with a deadline. All under LAND MARKET in the top bar.
  - **Theocracies of any faith**: when clerics take power (a revolution, a government you install), the faith is
    drawn from 57 traditions: world religions, new religious movements (Latter-day Saints from 1830, Wicca and
    Scientology from 1954, Rastafari from 1930…), neopagan revivals, African and diaspora faiths, the gods of the
    ancient and indigenous worlds, and East Asian traditions. Any nation can draw any faith that exists by then, with
    a mild lean toward its own religion: "The Latter-day Saint Theocracy of Cuba", "The Vodou Republic of Haiti".
    History's own theocracies (Iran 1979) keep history's faith.
  - **Attacks only where physically possible**: computer-run nations attack only land neighbours (from the map
    outlines), coasts in range of their navy for the era, or anything in range of long-range bombers (from the 1940s)
    or missiles (from the 1960s). Otherwise they condemn, sanction or act covertly. Unreachable wars between two
    other powers are a headline, not a crisis card.
  - **Real-world intel**: in games starting in 2024 or later, the private edition reads the newest Nova world brief
    from the Games DB (`play.world_brief`) in the background. On turn 1 real wars and tensions sour relations, the AI
    leans toward those fights where it can reach, cyber incidents name the real actors, and a WORLD BRIEF line sits
    above the ticker. The brief is untrusted input: ids validated, numbers clamped, text cleaned and capped.
  - **Wars of attrition**: two computer-run nations of comparable size fight long wars: home-ground bonus (stability,
    terrain, size), aid from the defender's allies and the aggressor's enemies, attrition on both sides, and
    surrender only after sustained, decisive superiority (a year at least; easier on Easy, faster on Nightmare). A
    great power against a micro-state still ends quickly.

- **The historical record of war (3.30.0)**: `Documentation/wars/build.py` builds two bundled files. `base_rates.json`
  holds aggregate statistics only: median and quartile durations and outcome shares by war type × era × strength
  ratio, computed from the Correlates of War datasets (Inter-, Extra-, Intra- and Non-State War Data; National
  Material Capabilities v7), UCDP and a curated 1789–1815 list. `open_wars.json` holds per-war records only from UCDP
  (CC BY 4.0) and the curated list. The attrition model takes its surrender floor (the era's upper-quartile war length)
  and its ceasefire odds (the era's negotiated share, past its median length) from the base rates, as a target and
  not a script. AI brains see the era's base rate before they decide ("Interstate wars 1946–1991: median 4.7
  months…"). Open-record wars the rivalries table lacked (the Quasi-War, the Gunboat War…) now break out on their
  dates when both sides exist. COW data is never redistributed: the raw files and `wars.json` stay out of git and
  the app.

```mermaid
flowchart LR
    COW[Correlates of War<br/>local only] --> B[build.py]
    UCDP[UCDP CC BY 4.0] --> B
    CUR[Curated 1789-1815] --> B
    B --> R[base_rates.json<br/>aggregates only]
    B --> O[open_wars.json<br/>UCDP + curated records]
    R --> M[Attrition model: surrender floor, ceasefire odds]
    R --> P[AI brain prompt: one-line base rate]
    O --> W[Era rivalries: missing wars added]
```

- **Covert programmes, pandemics and chemical weapons (3.31.0)**: modelled as decisions and consequences only, with
  no substance, organism, method or quantity anywhere in the game.
  - *Covert behavioural-agents programme* (TACTICS → Chemical and biological, from 1953, United States only): a year
    and $2B to stand up at home, a running cost, and its own leak risk. Operations are ordered from a nation's
    dossier: an agent class (disorienting, stimulant or sedative) × a vector (water, food, or air from 1962), with
    temporary effects on stability, unrest, output and readiness, spillover to neighbours, and stimulant backfires.
    Discovery grows with the era and every repeat; exposure brings a Church Committee–style scandal, collapse abroad,
    a treaty breach after the BWC (1975) and CWC (1997), and the Hall of Infamy. Rival powers can run it against you.
  - *Engineered pathogen* (the next rung, needing a biological capability): released against a nation it spreads
    along borders, alliances and trade ties, to allies and home. A countermeasure programme limits the blowback; the
    laboratory can fail containment. Rivals can release one: an outbreak of suspected deliberate origin.
  - *Real pandemics on their dates*: the cholera pandemics (1829, 1846, 1863), 1918, 1957, 1968, 2009 H1N1 and
    COVID-19 (its origin presented as unresolved). Responses by era: quarantine or lockdown, travel bans, a vaccine
    programme (from 1945), aid abroad, or nothing. A game that starts mid-pandemic begins with it under way.
  - *Chemical weapons in other hands*: Halabja (1988) and the Tokyo subway attack (1995) in the record of the age;
    from the 1990s chemical terror attacks anywhere (odds at home fall with intelligence posture), and computer-run
    governments facing insurgencies attacking their own regions, with condemn / sanctions / aid / protection mission /
    tribunal / look-away choices. Neither is ever a player order.

```mermaid
flowchart LR
    P[Agents programme 1953+] --> O[Operation: class x vector]
    O --> E[Temporary effects, spillover]
    O --> D{Discovered?}
    D -->|yes| X[Scandal, treaty breach, Hall of Infamy]
    P --> G[Pathogen programme<br/>needs biological capability]
    G --> R[Release] --> S[Spread: borders, alliances, trade]
    G --> L[Containment failure at home]
    H[Real pandemics on their dates] --> S
    S --> W[Waves: deaths, output, stability, readiness]
    C[Countermeasures / responses] --> W
    T[Chemical terror 1990s+] --> K[Crisis card: answer only]
    A[State attacks on civilians] --> K
```

- **Why they went, and when they stop (3.32.0)**: no government goes to war without saying what it expects, why it
  is entitled to, and when it would call the war finished.
  - *Deliberation* (`WarCouncil.swift`): before a computer-run nation attacks it records three estimates — its share
    of the balance of force, the target's will to fight, and how good its own information is — a pre-mortem (what
    must be true, what would break it, what off-ramp survives the first bad turn), and the cheaper instruments
    priced in the same numbers (buying the land, buying a colony, backing an independence, a claim campaign,
    pressure short of war). Nations are often wrong, but wrong for reasons they wrote down: stale intelligence,
    mirror-imaging, domestic pressure, an ally's promise that was warmer in private. The President's own wars get
    the same paper, so the debrief can set what the cabinet believed against what was true. Kept verbatim and
    quotable (Records → WAR).
  - *Casus belli*: an era-appropriate stated reason, checked against the facts on the board (a dynastic claim is
    not heard after 1918; a humanitarian intervention is not a phrase before 1991). A thin or invented reason costs
    standing everywhere and feeds the Hall of Infamy's ruthlessness; a strong one warms the actor's allies.
  - *A done-test*: every war declares one before its first move — ground held, a treaty signed, or a cost ceiling —
    and it is checked every turn. Met or failed, the war goes to settlement instead of grinding on, which closes
    the hole 3.30's attrition model opened.
  - *Intelligence with an age and a reach* (`Intelligence.swift`): every figure is a report with an as-of turn, a
    source and that source's blind spot — a border informant counts regiments and has never seen the fleet. A war
    opened on a figure that is months old and wrong is visible in the record and counted. The FOG panel says the
    absence out loud ("no reports from the Pacific in 4 turns") instead of showing a calm, blank map, and before the
    telegraph an order to a distant shore can come back UNKNOWN — a third outcome beside success and failure, which
    costs the President no action and resolves when the dispatch arrives.
  - *Survivorship in the record* (`Documentation/wars/build.py`, `HistoricalWars.swift`): the base rates now carry
    who started each war and whether they won, each nation's own shelf where it has one, and the era's stakes
    (median battle deaths, how often the side that began such a war lost). Statistics only, as ever.
  - *The peace* (`Settlements.swift`): what was kept, what was paid, what was promised and how long the paper held —
    territory, an indemnity in instalments, a cap on the beaten army, an alliance term, a term of years. It erodes
    as the loser recovers and can be repudiated, at a price.
  - *One sitting* (`OneSitting.swift`): eight crises sized for an evening — six to ten turns at the crisis's own
    pace, then the scorecard against history and the debrief. You pick the crisis, not the century.
  - *Doctrines* (`Doctrines.swift`): what worked once is what the room recommends next, including when nothing that
    made it work still holds — and the recommendation says so ("it worked in 1912; that was 29 years ago").
  - *The debrief and the chronicle* (`Chronicle.swift`): the three decisions that bent the timeline, the crisis that
    almost happened (a government that weighed war on you and stepped back), belief against truth, and the whole
    presidency as an exportable Markdown chronicle that quotes the record and invents nothing.

```mermaid
flowchart TD
    I[Reports: as-of turn, source, blind spot] --> E[Three estimates:<br/>capability, resolve, confidence]
    E --> B[Biases named:<br/>stale intel, mirror-imaging,<br/>domestic pressure, soft ally]
    B --> D[Deliberation: pre-mortem +<br/>cheaper instruments priced]
    H[Base rates: who started it, who won,<br/>the century's stakes] --> D
    D -->|war| C[Casus belli checked<br/>against the facts]
    D -->|cheaper| X[Held off, on the record]
    C --> T[Done-test declared:<br/>ground / treaty / cost ceiling]
    T --> W[War] --> T
    T -->|met or failed| P[Settlement: territory, indemnity,<br/>cap, alliance, term of years]
    P --> Er[Erodes, or is torn up]
    W --> DO[Doctrine learnt: it worked<br/>-> the room recommends it again]
    D --> DB[Debrief: belief vs truth,<br/>the crisis that almost happened]
    P --> DB
    DB --> L[Legends: the chronicle, exportable]
```

```mermaid
flowchart TD
    W[War between two AI nations] --> R{Can the attacker reach?}
    R -->|no border, no navy in range,<br/>no bomber or missile| X[Condemn / covert action / sanctions]
    R -->|yes| M{Defender under 15%<br/>of the attacker's forces?}
    M -->|yes| Q[Quick war: classic combat]
    M -->|no| A[Attrition: home ground, outside aid,<br/>losses on both sides]
    A --> V{Collapse, or a year+ with<br/>half the weeks decisive?}
    V -->|no| A
    V -->|yes| S[Surrender]
    A -->|stalemate after 2 years| C[Ceasefire]
```

- **Other powers' colonies (3.28.2)**: a colony is open to the same three moves whether it is still a colony of the
  record or has become another power's territory; the record's colonies of your own nation are simply yours.

```mermaid
flowchart LR
    A[Click a land] --> B{Who holds it?}
    B -->|nobody| C[PLANT THE FLAG / TAKE BY FORCE]
    B -->|you| D[GOVERN · RENAME · DEVELOP]
    B -->|another power:<br/>colony or territory| E[SEIZE BY FORCE<br/>war with the owner]
    B -->|another power| F[OFFER TO BUY]
    B -->|another power| G[BACK INDEPENDENCE]
```

- **Unclaimed lands (new in 3.28.1)**: the **UNCLAIMED** button in the Situation Room lists every land no government
  holds in the current year, easiest first (uninhabited islands, open land like Antarctica, inhabited islands, peoples'
  lands); **SHOW** jumps the map to it. After 1932 no island is unclaimed: islands are taken from their owners.
- **Small islands (new in 3.28.0)**: thirty-two small islands are lands of their own instead of a corner of their
  owner's outline. Nine already had outlines (Christmas and Cocos, Heard and McDonald, Pitcairn, the Chagos with
  Diego Garcia, South Georgia, Kerguelen, Norfolk, the Falklands, St Helena); twenty-three are ringed dots (North
  Sentinel, Clipperton, Bouvet, Jan Mayen, Svalbard, Wake, Midway, Johnston, Navassa, Howland and Baker, Palmyra,
  Easter Island, the Galápagos, Peter I, Wrangel, the Spratlys, the Paracels, the Senkakus, Macquarie, the Aucklands,
  the Prince Edward Islands, Minami-Torishima, Sable). Each is unheld until the year a power really claimed it, then
  that power's (Svalbard is terra nullius until the 1925 treaty; Clipperton is Mexico's 1897–1931).
  - **Unheld and uninhabited**: the dossier says so (*UNINHABITED · UNCLAIMED*) and **Plant the flag** always works:
    nobody resists, and the island never revolts, because the only people on it are yours.
  - **Unheld but inhabited** (North Sentinel before 1858, Rapa Nui before 1888): taken by force against its people.
  - **Held by a power**: seized like a colony (war with the owner), bought, or left alone. The AI claims unheld
    islands near it and seizes islands of enemies it is at war with.
  - **Develop** any island you hold: airstrip (from 1920), naval station, military base (+2K garrison), farms and
    settlers, fishery and port, radar station (from 1940). Paid from discretionary funds, no action; farms, fisheries
    and the naval station add yearly income, bases add military strength.
  - **Islands follow their owner**: annex a country and its islands and territories come with it.
  - Tiny outlines and island dots answer a click within 10 points.

  ```mermaid
  flowchart LR
      U[Unheld island] -->|nobody lives there| F[Plant the flag: certain] --> T[Your territory]
      U -->|people live there| R[Take by force: they resist] --> T
      H[Held by a power] -->|seize: war with the owner| T
      H -->|buy| T
      O[Owner annexed] --> T
      T --> D[Develop: airstrip, naval station, base, farms, fishery, radar]
      T -->|uninhabited| N[Never revolts]
  ```

- **Unclaimed lands (new in 3.3.0)**: start in an era before a country existed (Africa before ~1960, Libya before
  1951, South Africa before 1910) and its land is on the map as **unclaimed**: parchment on the modern map, light gray
  on the EGA map, under every filter, with an `UNCLAIMED` tag and an *Unclaimed* legend swatch. Click it for a short
  dossier ("Unclaimed land — no government, no army") and a **Send expedition** button. With nobody to fight, the land
  is taken at once as a U.S. territory (drawn exactly like an annexed one) for one action and a small hit abroad
  (rivals −5, others −2, allies none; from 3.7.0 the outrage depends on era and pace, see below). A naming sheet then opens, prefilled with the land's modern name.
  - **Name or rename any U.S. territory**: the dossier of every U.S. territory, claimed or annexed, has **Rename**,
    and the annex option on the Terms of Surrender screen takes an optional new name. Names are trimmed, 1–40
    characters on one line (no control characters), and are always shown as plain text.
  - Only lands that **no era country covers** count: Soviet republics under the Russian Empire or USSR, the Yugoslav
    and Czechoslovak states, Germany, Korea and so on are never unclaimed. Computer-run countries never claim land,
    and unclaimed land never takes a turn. The rule is a small table, `WorldCountriesDatabase.unclaimedLands`.
  - Nothing new is saved: unclaimed land is derived from the start year minus what has been claimed, and a claimed
    land is an ordinary territory, so older saves load unchanged.

  ```mermaid
  flowchart TD
      Y[Game starts in year Y] --> U{Land in unclaimedLands<br/>for Y, not yet a country?}
      U -- no --> C[Ordinary country<br/>or era predecessor]
      U -- yes --> M[Map: parchment / light gray<br/>UNCLAIMED tag, selectable]
      M --> D[Dossier: no government, no army]
      D --> E[Send expedition<br/>1 action, small world-opinion hit]
      E --> T[New U.S. territory<br/>territoryOf = USA]
      S[Terms of Surrender: annex<br/>optional new name] --> T
      T --> N[Naming sheet: 1–40 chars, one line]
      T --> R[Dossier: Rename]
      R --> N
      N --> L[Map, dossier and ticker show the name<br/>play events claimed_land / renamed_territory]
  ```
- **Territory wealth and the politics of expansion (new in 3.7.0)**: taking land now pays, and is priced fairly.
  - **Resources**: every territory, claimed or annexed, yields era-accurate resources from roughly when they were first
    exploited (`ExpansionModel.deposits`): South African diamonds (1867) and gold (1886), Gold Coast gold and cocoa
    (1890s), Copperbelt copper (c.1928), Congo ivory and rubber (to c.1914–20), copper, diamonds, cobalt and uranium
    (1940s), Nigerian (1956) and Libyan (1959) oil, Niger uranium (1971), Egyptian and Sudanese cotton, Moroccan
    phosphates, and so on; lands without a table entry farm a little. Income starts six months after taking a land,
    reaches full output at two years, and scales with stability and garrison. It adds to U.S. output and approval
    (prosperity, up to +5) and is listed per territory in the **Resources** panel. "Gotit is now producing copper"
    goes on the ticker and into play history.
  - **Strategic resources**, in their eras: oil (from 1910) fuels a 15% larger air arm and 10% faster fleets, uranium
    (from 1942) adds about 20 warheads a year, and rubber keeps a 10% larger army moving in the world wars.
  - **Score**: +100 per territory held, +10 per $1B of resources earned (+1000 per statehood, for when that arrives).
  - **Politics by era** (`ExpansionModel.politics`): before 1919 a few claims a year are popular (+0.5 approval each
    up to six), then anti-imperialist backlash grows; the outrage per claim is 0.5 + 0.003 × (n − 4)², so a handful is
    cheap and dozens a year are dangerous. Interwar claims cost more; after 1945 every annexation costs approval and
    outrage, and the world reacts three times as hard. World-opinion hits grow with the spree too.
  - **No surprise impeachment**: the top bar shows **impeachment risk** (the pressure Congress acts on at each monthly
    poll) and the **approval floor** (38%); the Chief of Staff warns on the dossier before a claim that would tip it;
    the ticker warns the turn pressure crosses the line; and the "articles drafted" stage says the House votes at the
    next poll unless approval recovers.
  - Rebalance check: replaying the 3.3.0 session that ended in removal (1913, 27 claims of 5K troops over 8 weeks)
    now ends with approval in the low 40s and no impeachment stage at all; 47 claims in a week still brings hearings.

  ```mermaid
  flowchart TD
      C[Claim or annex a land] --> P[ExpansionModel.politics<br/>era × claims this year]
      P -- few, pre-1919 --> U[Approval +0.5, little outrage]
      P -- spree or post-1945 --> D[Outrage ∝ n², world reaction ×]
      C --> R[Resources by era<br/>ramp-up 6 months → 2 years]
      R --> I[Income × stability × garrison]
      I --> G[U.S. output, prosperity approval,<br/>score, Resources panel]
      I --> S[Strategic: oil, uranium, rubber]
      D --> K{Impeachment pressure > 12?}
      K -- yes --> W[Risk badge HIGH, Chief of Staff warns,<br/>ticker warns before the poll]
      W --> V[Monthly poll: Congress advances one stage]
  ```
- **Occupation and statehood (new in 3.9.0)**: **Govern** on a U.S. territory's dossier sets its **garrison**
  (drawn from the troop pool; it needs about 2K per √million people), its **government** (military governor, local
  elections or self-rule; self-rule calms it most but keeps 40% of the wealth at home) and shows its **insurgency**
  and stability, which drift each turn toward targets set by those choices. A territory left boiling over for a year
  with too few troops **breaks away**. One held five years, stable (60+), quiet (insurgency 30 or less) and with two
  years of elected government can **petition for statehood**; Congress votes, and it joins as the 49th, 50th or 51st
  state (counted from the real admissions of its era), keeping its player-given name and adding a star ("U.S. STATE
  ★51" on the map). Statehood scores +1000. Annexations now come with an occupation garrison.
- **Antarctica (new in 3.10.0)**: the continent is on both map styles (and the card grid) and can be claimed in any
  era. Before the Antarctic Treaty it is open land with seven overlapping national claims shown on its dossier
  (United Kingdom 1908, New Zealand 1923, France 1924, Australia 1933, Norway 1939, Chile 1940, Argentina 1943),
  none sovereign. Between signing (1 Dec 1959) and entry into force (23 Jun 1961) a claim is restricted; after that
  it **violates the treaty** and costs like any treaty-banned option (world and allies furious, sanctions,
  impeachment hearings). It needs only a 0.5K garrison, but the cold takes 5% of it a month and upkeep is heavy. It
  yields sealing (to 1900), whaling (to 1964), science prestige (from 1957), and minerals and oil only from 2048, when
  the Madrid Protocol's mining ban can be reviewed.
- **The Antarctic storyline (new in 3.36.0)**: build **research stations** (from 1904; money and upkeep, science
  prestige; on ice you hold each station counts as one INVEST of development); **leave** the Antarctic Treaty (effective
  two years after notice), **rejoin** it or **renegotiate** a larger role (the parties agree with two stations and
  goodwill). Outside the treaty, or after renegotiating, a claim is bad faith rather than a breach. The seven
  historical claims arrive as news, or as counter-claims if the flag is already up; rivals land parties every austral
  summer; ice shelves collapse on their real dates (and every seven years from 2030) and damage stations; a stranded
  field party asks the cabinet how to bring it home. The penguins were not consulted about the new name. A name
  given Antarctica in an earlier game is offered back at the start. All from the dossier, the command box ("build a
  research station in Antarctica", "withdraw from the Antarctic Treaty") or the chief of staff.
- **Group actions (new in 3.10.0)**: **Group** in the top bar acts on many nations at once: all U.S. territories,
  all allies (the era's treaty allies plus alliances made in play), all of a region, a hand-picked set, or a saved
  custom group. Give money or send aid (split evenly or by need), set garrisons, impose sanctions, send a diplomatic
  message or recall ambassadors. One confirmation shows the total and the per-nation breakdown. Each nation goes
  through the same single-nation code as before (identical effects and logging), the group costs one action
  (garrison changes are free), and play history gets one `group_action` event listing the members.

  ```mermaid
  flowchart LR
      S[Pick: territories · allies · region · hand-picked · saved] --> A[Action + amount + split]
      A --> P[Plan: per-nation breakdown and total]
      P --> C{Confirm}
      C --> E[Each member through the single-nation code<br/>sendAid · setGarrison · presidential action]
      E --> L[One action · one group_action event]
  ```
- **Takeable land on every continent (new in 3.13.0)**: before a modern country existed, its land is no longer
  blank. About a hundred dated records (`Documentation/territories/`, generator `build.py` →
  `TerritoryData.swift`) say who held it:
  - **Colonies** of an era power in the game (New Spain and the Captaincy General of Guatemala under Spain, British
    North America, Russian America, Portuguese Brazil, the viceroyalties of New Granada, Peru and the Río de la
    Plata, the Caribbean colonies, the Australian colonies, French Indochina, British Malaya, Chosen under Japan, the
    Ottoman provinces of the Middle East and the Balkans, Ireland, Congress Poland, the Grand Duchy of Finland and
    more) are drawn in the owner's colour under a hatch with a "New Spain (Spain)" label. **Seize** one by force
    (sized troops against the colonial garrison, or an amphibious fleet; it means war with the owner, and coalitions
    work against the owner), **buy** it (price from its value and relations; never in wartime), or **back its
    independence** (likelier near the real date): it becomes an allied state.
  - **Land held by peoples the game doesn't model as states** (Aotearoa before 1840, New Guinea, the Konbaung
    kingdom, the Malay and Gulf sheikhdoms, the Arabian emirates, the Polish–Lithuanian Commonwealth after 1789) is
    shown as such. Its people resist: taking it needs enough troops, leaves an unstable territory with an
    insurgency, and after 1945 draws condemnation.
  - **Historical U.S. purchases** appear as offers in their real windows: Louisiana (1803, $15 million), Florida
    (Adams–Onís, 1819), the Gadsden Purchase (1853), Alaska (1867, $7.2 million; Alaska is now its own outline) and
    the Danish West Indies (1917). Louisiana, Florida and Gadsden lie inside today's U.S. outline, so they add
    resources and score rather than a shape.
  - Anything taken is an ordinary territory: name it, govern it, earn from it, and petition for statehood. Africa
    keeps its 3.3.0 rules.

  ```mermaid
  flowchart TD
      L[Land whose country doesn't exist yet] --> K{Who holds it? TerritoryData}
      K -- era power --> C[Colony: owner's colour, hatched]
      K -- peoples not modelled as a state --> I[Indigenous land]
      C --> S[Seize: troops vs garrison · war with owner]
      C --> B[Buy: price from value and relations]
      C --> F[Back independence: allied state]
      O[Historical offers in their windows<br/>Louisiana 1803 · Florida 1819 · Gadsden 1853 · Alaska 1867 · Danish West Indies 1917] --> T
      I --> R[Take by force: resistance, unrest,<br/>condemnation after 1945]
      S --> T[U.S. territory: name, govern, statehood]
      B --> T
      R --> T
  ```
- **Territory money (new in 3.13.1)**: what your territories earn now lands in your **spendable funds** (the same
  pot as aid, group actions and colony purchases) every turn, with a "Territories paid $X B this month." ticker line;
  a quarter of it also shows in national output. From the **Resources** panel (or a **group action** on all
  territories):
  - **Extraction rate** per territory: Light (×0.6 income), Normal, Heavy (×1.5; insurgency +12, stability −1/month,
    world opinion −1/year) or Plunder (×2.5; insurgency +30, stability −3/month, world −4/year, and a 25%/year
    revolt once unrest passes 60).
  - **Collect**: a one-off levy of half a year's income (at least $0.2B) for −10 stability and +10 unrest, then six
    months' cooldown.
  - The panel shows this turn's cash and your funds, each land's $/yr or "producing in N months", and what limits it
    (low garrison or low stability) with the fix.
  - **First-year recovery (3.13.2)**: new land starts at 40–50 stability, short of the 60 full output needs. Held with
    an adequate garrison under Light or Normal extraction, it climbs to 60 by its first anniversary, and the panel
    says so: "Stability 45 → 60 in ~8 months at this garrison." Countdowns use calendar months.

  ```mermaid
  flowchart LR
      T[Territory] --> R{Extraction rate}
      R -- Light/Normal --> I[Income]
      R -- Heavy/Plunder --> I
      R -- Heavy/Plunder --> U[Insurgency up, stability down,<br/>world opinion down]
      U -- plunder, unrest > 60 --> X[Revolt: the land breaks away]
      T -- Collect --> L[Levy: ½ year's income now<br/>−10 stability, 6-month cooldown]
      T -- first year, garrison OK,<br/>Light/Normal --> Y[Stability climbs to 60<br/>by the anniversary]
      Y --> I
      I --> F[Spendable funds + ticker line]
      L --> F
      I --> O[¼ to national output]
      F --> S[Aid, group actions, purchases]
  ```

### The world around you

- **The world watch and world emergencies (new in 3.20.0)**: the world now reaches the President as decisions, not
  footnotes.
  - **Every new war** (`WorldWatch.changes`) becomes a card: sanction the aggressor, arm the defender, broker a
    ceasefire (it can actually end the war), go to war alongside an ally or partner, or stay out. If someone attacks
    *you*, the card is a war cabinet: rally allies, mobilize, seek a ceasefire.
  - **Every change of power**: an annexation (refuse recognition, sanction, arm the resistance, accept), a liberation
    (recognize and aid), or a new regime (recognize, aid, withhold recognition, back the opposition covertly).
  - **World emergencies** (`EmergencyCatalog`, 75 kinds researched from 2021–2026): hurricanes, typhoons and
    cyclones, earthquakes, tsunamis, eruptions, floods and flash floods, dam bursts, landslides, glacial floods,
    droughts, heat and cold waves, wildfires, locusts, dust storms; Ebola, Marburg, cholera, mpox, bird flu, measles,
    dengue, a "Disease X" and pandemics; famine, refugee exoduses, mass deportations, weaponised migration, migrant
    shipwrecks, fuel-blockade collapse, atrocities; nuclear plants in peril, port explosions, toxic spills, oil
    spills, mine, factory, rail, ferry and air disasters, airliner shoot-downs, crowd crushes; blackouts, bombed
    grids, ransomware on governments, hospitals and industry, global IT outages, cable and pipeline sabotage, state
    hackers in the phone networks, solar storms, anti-satellite debris; coups, assassinations, leaders seized,
    terror attacks, hostages, wrongful detentions, embassy evacuations, civil wars, uprisings, border clashes, drone
    incursions, shipping attacks and piracy; defaults, currency collapses, bank runs, oil and food shocks, export
    bans. Each strikes a plausible nation of the era (a hurricane hits Cuba or Haiti, not Switzerland; nothing
    modern happens in 1861) with the responses a head of state actually has: a relief package priced in the era's
    money, an airlift and hospital ship, medical teams, refugee resettlement, a technical team, evacuating
    Americans, security forces, an IMF loan, or condolences only. Aid to an adversary costs approval at home and
    wins more abroad; adversaries also offer "exploit the chaos". About four a game year, at most one a turn (3.21.1); when two or more decisions are already waiting, a new emergency is reported on the ticker instead of adding another card.
  - **A queue** (`CrisisManager.pendingCrises`) means a war, a coup and a hurricane in the same turn all reach the
    desk ("📥 2 MORE DECISIONS WAITING"); a decision the world has overtaken (the war already ended) is dropped.
    Random domestic crises are also far more frequent (60%/year at DEFCON 5, up from 5%).
  - **Epigraphs** (`Quotations`): every crisis, war, change of power, scenario and ending carries a line matched to
    its subject from three shelves: **sacred texts** (KJV, JPS, Rodwell's Qur'an, Legge's *Tao Te Ching*, Müller's
    *Dhammapada*), **science fiction** (*WarGames*, *Dr. Strangelove*, *Star Trek*, *Dune*, *Foundation*…) and
    **military doctrine** (verbatim sentences from public-domain USAF, USMC, US Army and USSF publications, plus
    Sun Tzu, Clausewitz, Moltke, Brodie, Eisenhower, Kennedy). Endings show one from each shelf. Sources:
    [Documentation/QUOTATION_SOURCES.md](Documentation/QUOTATION_SOURCES.md).

  ```mermaid
  flowchart TD
      T[End of turn: every nation has moved] --> W[World watch: compare with last turn]
      W -->|new war| WC[War card: sanction / arm / ceasefire / join / stay out]
      W -->|annexed, freed, new regime| RC[Change-of-power card]
      S[Shadow turn] -->|~10 a year| E[EmergencyCatalog: kind + era + plausible nation]
      E --> EC[Emergency card: relief / airlift / medical / refugees / evacuate / loan]
      WC --> Q[Crisis queue]
      RC --> Q
      EC --> Q
      Q --> D[President decides; next card comes up]
      D --> X[Relations both ways, stability, money, wars started or ended]
      Q -.-> L[Every card carries an epigraph]
  ```

- **Play as other nations (new in 3.11.0)**: **Nation** on the start screen picks any nation that exists in the
  start year (★ = real cabinet data). The cabinet is the nation's real officeholders on the start date, from bundled
  research covering 33 nations and about 13,000 officeholders (`Documentation/cabinets/`; `gen_compact.py` builds
  `Shared/Resources/nation_cabinets.json`), with each office's own title. Where the record has a gap the slot shows the
  generic title for that form of government and "(no record)": names are never invented. Uncertain records carry a
  "?", and dates after April 2026 keep the last earlier holder marked "(acting/unverified)". You play the prime minister
  in parliamentary systems, the party leader in communist states, otherwise the head of state. How you fall follows
  the government of the day: a **no-confidence vote**, a **coup**, a **revolution**, a **party congress**, a **junta
  decision** or **royal dismissal**, each with its own warnings; U.S. impeachment applies only to the U.S. The
  U.S.-only systems (Congress and the War Powers clock, U.S. elections, the draft, statehood, named U.S. fleets) are
  hidden or refused for other nations, and the computer runs the United States. Play history records the nation and
  its leader ("country_name", "leader").

  ```mermaid
  flowchart TD
      N[Start screen: nation + start year] --> C{Cabinet data for the nation?}
      C -- yes --> R[Real holders on the date<br/>? uncertain · acting/unverified after Apr 2026]
      C -- gap or none --> G[Generic titles for the government type<br/>no invented names]
      R & G --> P[Play: U.S.-only systems hidden; the AI runs the U.S.]
      P --> M{Pressure at the monthly poll}
      M -- U.S. --> I[Impeachment → Senate trial]
      M -- others --> X[No-confidence · coup · revolution ·<br/>party congress · junta · royal dismissal]
  ```
- **Evolving cabinets (new in 3.12.2)**: officeholders change on their real dates while the game still matches
  history (Bevin hands the Foreign Office to Morrison in March 1951). The player's own government follows history
  only until the player's choices diverge: making an appointment, winning an election, or history recording someone
  else in the player's office (the game keeps you in it). Computer-run nations show their historical leader of the day
  on the dossier until their own story diverges (a change of government, annexation or destruction).
- **A living world (new in 3.14.0)**: the other nations no longer sit still, in any era. Scaled by difficulty
  (Easy calm, Nightmare relentless: about ten moves a year per nation and wars at the slightest excuse):
  - **The era's wars break out** between the powers on their real dates (`WorldPolitics.rivalries`): the French
    Revolutionary and Napoleonic wars from 1792, the Russo-Turkish wars, the Crimean War, the wars of Italian and
    German unification, the Scramble-era colonial wars, both world wars, the Arab–Israeli and Indo-Pakistani wars,
    and so on, each ending in a peace when its era is over. Cold rivalries (Britain and Russia's Great Game, India
    and Pakistan) set the enmities without forcing war. Computer-run nations also start wars of their own.
  - **The race for land**: the colonial powers (Britain, France, Spain, Portugal and the Netherlands, then Germany,
    Italy and Belgium from the 1880s and Japan from 1895) claim unclaimed and peoples' land anywhere, others only near
    home, fastest in the Scramble for Africa (1880–1914). Powers at war seize each other's colonies. The land you
    wanted may be gone.
  - **Answers to U.S. expansion**: claim too much in a year and the powers protest, arm rebels in your
    territories, seize lightly garrisoned ones, and form a coalition against you (on Hard and Nightmare its leader
    declares war). The U.S. grabbing land also spurs their own claims.
  - **Alliances form and break** (allies who fall out part ways), and **nations offer you treaties** (trade,
    non-aggression, alliance) from a top-bar **Treaty** button; they lapse after three months.
  - **Era-true nations**: the 1789 board no longer includes states founded later (Czechoslovakia, Yugoslavia,
    Sri Lanka, the Pacific states and others; `WorldCountriesDatabase.founded`), the Qing are no longer renamed
    "Republic of China" before 1912, and every crisis, spy story, news item and AI pick draws only from nations on
    the board (`GameState.liveCountries`). U.S. marshals, not the FBI, catch spies before 1908.
  - **Every land selectable in every era**: dependencies and not-yet-independent lands map to their owner by year
    (`WorldMapData.dependencies`: Puerto Rico under Spain until 1898, Mongolia under the Qing, the Balkans under the
    Ottomans and Habsburgs…), anything else is unclaimed land, and the card grid gains colonies and peoples' land.
  - **Independent Africa and the Balkans (3.14.1)**: the Ethiopian Empire is a state throughout (Italian East Africa
    1936–41), Liberia from 1847, and Madagascar's Merina Kingdom until 1896; the Ashanti Empire (to 1901), the Hausa
    kingdoms and Sokoto Caliphate (to 1903) and the Sultanate of Zanzibar's coast (Omani until 1856, to 1885) are
    peoples' land, then the Gold Coast, Nigeria, German East Africa and Tanganyika. Serbia stands alone from 1817
    (Principality, Kingdom from 1882), Greece from 1829, Montenegro, Romania and Bulgaria from 1878, each with its
    era name, until Yugoslavia in 1918.
  - **AI territories have stakes (3.14.1)**: the land the powers take runs on the player's occupation and income
    model. Its income goes to the owner, colonial garrisons are thin, and a territory whose unrest passes 70 may rise
    and win independence (30% a year).
  - **The 1790s draft**: before 1861 "mobilization" is a militia call (13K, then 50K from 1812), and there is no
    federal draft before 1863.

  ```mermaid
  flowchart TD
      T[Each turn] --> R[Era rivalries<br/>enmities + wars on their dates]
      T --> E[Race for land<br/>colonial powers overseas, others nearby]
      T --> X{U.S. claims this year<br/>above the difficulty threshold?}
      X -- yes --> P[Protests, proxy revolts,<br/>seize weak garrisons, coalition]
      T --> A[Alliances break when allies fall out]
      T --> O[Treaty offers to the player]
      T --> AI[Each nation's own move<br/>× difficulty activity]
      R --> W[Fronts and battles]
      AI --> W
      E --> M[Map: their colour, no longer claimable]
      M --> I[Their territories pay the owner;<br/>unrest over 70 → revolt]
  ```
- **Nova's commentary, the Hall of Infamy and era transitions (new in 3.15.0)**:
  - **Nova comments** on the turn's biggest news (at most one line a turn, plus one per flash event, up to two, and
    one when you break a record). A deterministic line goes on the ticker at once; when the setting is on, AI is on
    and an AI backend answers (see [AI options](#ai-options)), her own line replaces it (two attempts, then the template
    stands). The prompt carries only the date, your country and the headline; replies are cut to one plain line, and
    anything with a link, an address or markup is dropped. Settings → "Nova's live commentary" turns it off.
  - **The Hall of Infamy** keeps your personal records across sittings on this Mac: most territories held, most
    territory cash, most nuclear strikes, most ruthless, most wars at once, longest in office, lowest approval
    survived. Beating a record from an earlier sitting is announced on the ticker (and Nova notices). The
    **RECORDS** button shows the hall and what Nova has said this game. Records also go to play history.
  - **Mid-game foundings (3.16.1)**: nations founded after your start year appear on their real dates (the Latin
    American republics from the 1810s–20s, Serbia 1817, Greece 1829, Belgium 1830, the post-WWI states, decolonisation
    in the 1950s–70s) when their land is still held by its historical owner, with their historical government.
    Successor states absorb constituent lands still on their historical path (Yugoslavia takes Serbia and Montenegro).
    If you or a rival power took the land, history has diverged: no state appears, but an independence movement
    presses (unrest +20, stability −10).
  - **Historical absorptions (3.16.2)**: a nation still following history is absorbed on the real date into the
    nation that took it, when that nation follows history too: Korea into Japan (1910), the Baltic states into the
    Soviet Union (1940), the Anschluss (1938), the partitions of Poland (1795, 1939) and Czechoslovakia (1939). They
    are restored on their historical dates (Austria, Poland and Czechoslovakia in 1945; Korea when the era brings it
    back). If the target is your ally or has a defence treaty with you, it becomes a crisis instead: the absorber
    moves by force and the target appeals to Washington. Hawaii and Texas aren't separate lands on the map, so they
    don't apply.
  - **Commentary on the whole turn (3.16.1)**: Nova now speaks after the AI phase as well, so nuclear strikes and wars
    declared by computer-run nations that turn are in scope, under the same limits.
  - **Era transitions**: once a game year, nations whose story still follows history take their era's name,
    government and flag on the real date (Serbia's Principality becomes a Kingdom in 1882, the Qing the Republic of
    China in 1912, the Russian Empire the Soviet Union). As with evolving cabinets, a nation stops following history
    once its story diverges: conquered, made a territory, or its government changed by anything but history.

  ```mermaid
  flowchart LR
      T[End of turn] --> P{New notable headlines?}
      P -- yes --> L[Template line now<br/>ticker + Records]
      L --> G{Live commentary on<br/>and a local AI answers?}
      G -- yes, clean --> R[Nova's own line replaces it]
      G -- no / failed / hostile --> K[Template stands]
      T --> H[Hall of Infamy: records beaten?]
      H -- earlier sitting's record --> A[Ticker + Nova remark]
      T --> E{New game year?}
      E -- yes --> N[Nations still following history<br/>take the era's name, government, flag]
      E -- yes --> F{New nation this year?}
      F -- land still historical --> FN[Founded, absorbs its parts]
      F -- land taken --> IM[Independence movement]
  ```

### The WOPR link (unreleased)

GTNW Chess, the companion app, has a "Board Games" arcade (chess, checkers, Go, Battleship, Global Conquest and
more) skinned as the WOPR. In the private edition, those results count in a campaign. A Nova job writes each player's
recent results to the Games DB (`play.wopr_link`, rewritten every 30 minutes). GTNW reads it in the background when a
campaign starts or loads and at every new turn. A turn never waits for it: the read times out after 4 seconds, and
any failure means nothing happens.
- **What counts:** only games that ended after the campaign began (its wall-clock start is kept with the save). Each
  game counts once per campaign, and at most two new results land per turn, oldest first.
- **A win** calms the generals: DEFCON moves one step toward 5 ("WOPR LINK: you beat AI Hard at Checkers. The Joint
  Chiefs exhale — DEFCON 4."). At DEFCON 5 it gives +2 approval instead.
- **A loss** embarrasses the president: −1 approval ("The press corps has questions.").
- **A draw** is news on the ticker and nothing else.
- The Situation Room shows a WOPR LINK line ("3 wins · 1 loss this campaign") once anything has counted, and each
  result is logged to the play history (`wopr_link` events) for Nova's game reviews.
- The link is untrusted input: types checked, at most 50 results, text stripped of control characters and cut to
  60 characters. Saves from before the link load with nothing applied and start counting from the moment they load.

### Scenarios

- **Historical scenarios (new in 3.12.0)**: Day of Infamy (7 Dec 1941), the Berlin Blockade (24 Jun 1948), Korea
  (25 Jun 1950) and September 11, 2001 join Thirteen Days (1962), Able Archer (1983), the World in 1990 and the World
  Today, each with a historically set board and dated events. Each has a **scorecard** (top-bar **Scorecard**) that
  compares your game with what actually happened (e.g. "The U.S. fights Germany: Yes, 11 Dec 1941 / this game: No"),
  encyclopedia-level facts only.

  ```mermaid
  flowchart LR
      T[Target] --> C["Coalition candidates:<br/>treaty allies · in-play allies · friends"]
      C --> O["Odds: relations, ties to the target,<br/>authorization, casus belli, banned weapons"]
      O -- join --> J["Troops to the front<br/>world reaction shared 1/(n+1)"]
      O -- refuse --> R[Relations −5]
      S[Historical scenario] --> B[Board + dated events] --> SC["Scorecard: history vs this game"]
  ```
- **Techno-thrillers (new in 3.19.0)**: six original what-if crises in the techno-thriller tradition, set on the
  real board of their year and marked TECHNO-THRILLER in the scenario list. Their scorecard compares your game with
  **objectives** rather than history.

  | Scenario | Start | The crisis | Objectives |
  |---|---|---|---|
  | Silent Running | 12 Nov 1984 | A Soviet missile submarine goes dark after a plot in the Northern Fleet | No war with the USSR, Norway kept out, no nuclear use |
  | Shadow War | 4 Sep 1989 | Cartel bombs in Bogotá and a covert war that could become a real one | No war with Colombia, its government survives, Venezuela kept out |
  | The Missing Warhead | 9 Mar 1992 | A warhead missing from a Kazakh base, tracked across the Caspian | No detonation, no war with Iran or Russia |
  | Narva Gambit | 16 Feb 2026 | Unmarked troops in north-east Estonia, then the real invasion | Estonia not overrun, Poland kept out, no nuclear use |
  | Dark Grid | 14 Dec 2026 | A winter blackout on the East Coast with planted evidence | Don't strike Iran or North Korea on false evidence, no nuclear use |
  | Strait of Fire | 1 Aug 2027 | A "customs quarantine" of Taiwan and ten weeks of fuel | Taiwan not conquered, Japan kept out, no nuclear use |

- **The Gulf War, 1990 (new in 3.12.2)**: a scenario starting on invasion day, 2 Aug 1990, scored against
  history: Congress's authorization (12 Jan 1991), the 35-nation coalition, Desert Storm, Kuwait liberated
  (28 Feb 1991), no nuclear use. Thirteen Days (1962) now also scores the naval quarantine (24 Oct 1962) and DEFCON 2.

### Peace

- **Peace victories (new in 3.16.0)**: four peaceful ways to win, each on the **PEACE** panel with a progress bar and
  what's missing. Every one needs you at peace, no nuclear weapon ever used, and five years in office:
  - **Treaty network → Master Diplomat**: treaties with 35% of the world's nations. Proposing or signing a treaty and
    non-aggression pacts now put treaties on record, and nations offer them too.
  - **Alliance leadership → Leader of the Free World**: the largest alliance on Earth, at least max(8, 20% of nations).
  - **Economic dominance → Economic Tycoon**: 30% of world output (or five points above your starting share, for the
    early republic) and the largest economy.
  - **Nobel moments → Nobel Laureate**: broker peace between warring nations three times (one action each; the odds
    rise the more both sides like you).
  - Peace Maker and WOPR's Choice now depend on your own record (no war you started), not on the whole world being at
    peace. Short of victory, peace still scores: treaty partners, Nobel moments, years at peace and output share.

  ```mermaid
  flowchart TD
      C{At peace, no nukes,<br/>5 years in office?} -- no --> S[Peace still scores]
      C -- yes --> T[Treaty partners ≥ 35%] --> V1[Master Diplomat]
      C -- yes --> A[Largest alliance ≥ max 8, 20%] --> V2[Leader of the Free World]
      C -- yes --> E[30% of output + largest economy] --> V3[Economic Tycoon]
      C -- yes --> N[3 peaces brokered] --> V4[Nobel Laureate]
  ```

### Consequences (new in 3.36.0)

- **Striking the wrong nation:** a nation that has surrendered to you, signed a peace with you, or is a friend
  (relations above +40). The command card says so before EXECUTE. Afterwards an international tribunal opens a case
  (from 1945), your allies distance themselves and approval falls.
- **Fallout drift:** a nuclear strike carries radiation, deaths and unrest to nearby nations by distance and the
  prevailing wind (east in the westerlies, west in the trade winds). They hold the striker responsible.
- **Refugees** flee a struck or invaded nation into its neighbors (unrest there) and toward your borders when you are
  close: take them in, aid the region, or close the border.
- **Attacking an ally** calls an emergency alliance council; keep attacking and the alliance expels you. The victim's
  territories turn away, and lands the map draws under it can govern themselves (invade Denmark and Greenland closes
  itself to you).
- **After office:** removed, beaten or served out, a record with such acts goes to court. The end screen quotes the
  charges as they were recorded and gives a verdict that follows from them.

### History and content

- **47 playable presidents**, Washington through 2025, with about 80 cabinet members, era starting scenarios and
  crisis timelines. All 32 pre-nuclear administrations are fully playable without nuclear weapons.
- **195 countries**: all UN members plus Taiwan, Kosovo and Hong Kong. Each has GDP, population, military and
  nuclear data, and ten categories of CIA World Factbook data that affect gameplay.
- **Era-accurate maps**:
  - The USSR appears only from 1922 to 1991.
  - Germany, Vietnam, Yugoslavia and Czechoslovakia split or merge in their correct years.
  - Colonial-era names are used where they applied, such as the Ottoman Empire, Persia and Siam.
- **Over 750 crises**: more than 290 written by hand (from the Whiskey Rebellion in 1794 to the Ukraine war in 2022),
  with the rest generated during play. A crisis generator adapts them to your actions.
- **Scenarios**: The World in 1990, Thirteen Days (1962), Able Archer (1983) and The World Today.
- **World Evaluation**: a six-band world peace level plus a Presidency Summary.
- **City View**: a city that grows with the economy and burns when it is hit by a nuclear strike.

### AI in the game

AI is optional and never required to play. With AI on and a backend reachable it drives Nova's live commentary and
end-game roast, the WOPR terminal's "what should I do" analysis, and any country you hand to a model brain.
Everything else is the game's own logic, and each of those features has a built-in answer when AI is off or down
(template lines, the terminal's situation read, rule-based moves). See [AI options](#ai-options).

(Older releases listed a Living Room with cloned leader voices, Predictive Intelligence, natural-language queries,
propaganda and a live news network. That code is still under `Shared/` but no screen opens it, so it is not part of
the game.)

### Endings

| Victory | Defeat |
|---------|--------|
| Diplomatic: lasting peace treaties | Nuclear war, whether you launch or are hit |
| Domination: sole superpower | DEFCON 1 with no resolution |
| Economic: win the economic war | Losing an election (when elections are on) |
| Peacemaker: 20 game years with no wars and no launches by you | Impeachment, or denied renomination (at the next Inauguration Day) |
| **Served out your presidency** (3.28.0): reaching the 22nd Amendment's limit, or choosing not to run again. A better victory earned by then still counts | |
| Survival: 100 game years through a nuclear winter | Assassination |
| **WOPR ending**: 50 game years with zero wars and zero launches | Civil war |
| | **No election** (3.36.0): you stayed in power past your term; the republic did not survive it |

In the WOPR ending, WOPR takes over and runs 2,005 war scenarios, all ending in "WINNER: NONE". It then gives its
verdict: *"A strange game. The only winning move is not to play."*

### The record of the presidency (new in 3.36.0)

- **Awards for how you actually play**, earned at game over and kept across games (Records → AWARDS, and the
  achievements list): Removed in Under Five Minutes (real time), Impeached on Easy, Fired by Afghanistan (a war lost
  to a much smaller power), Colonized the Alphabet (five lands renamed with one letter), Nuked a Friend, Nuked the
  Surrendered, Antarctica, Again (claimed in five games), Keyboard Smash Cartographer, Served the Full Term, Many Wars,
  Few Wins (your career line, e.g. "72 wars, 2 wins"), Gave Zero Orders and Still Got Removed, Ignored the Whole
  Cabinet, With Friends Like These, Overkill, Ran It Like a Museum and Cartographer General. Each one is logged to play
  history (`achievement_unlocked`) so Nova's journal can quote it.
- **"I told you so."** Every warning you overrule is kept word for word with its date. An adviser overruled twice
  leaks it to the press (approval −1.5); one who resigns quotes it in a one-line statement; when Congress moves to
  impeach, the overruled testify and the news quotes the warning and the day it was given. No dice: the record decides.
- **After the presidency** (end screen): the history books' one-paragraph verdict, built from the record (a local AI
  may polish it but must keep every name and number, or the template stands), the name of your presidential library,
  and *fifty years later*: your names survive on lands still held and stable; everywhere else the old name comes back.

### Also included

- **Leaderboard and achievements**, synced through the Games DB.
- **macOS desktop widget** in small, medium and large sizes. It shows DEFCON, war status, the president, the turn and
  a dashboard, shared through the App Group `group.com.jkoch.gtnw`.

---

## Text size and skins

### Text size (new in 3.1.1)

All text in GTNW is drawn through one scale factor, `FontScale.factor`:

| Platform | Default | Steps |
|----------|---------|-------|
| macOS | **2×** | 1×, 1.5×, 2×, 2.5× |
| iOS / iPadOS | 1× (native Dynamic Type is kept) | same |

- **Where to change it:** Settings › Game › Text size. The value is saved in `UserDefaults` (`GTNW.fontScale`)
  alongside the other preferences, and the change applies live because the window rebuilds.
- **How fonts are built:**
  - `Font.scaled(size:weight:design:)` multiplies a fixed size by the factor.
  - `Font.scaled(.caption, design:)` maps a text style to its macOS point size, then multiplies by the factor.
  - The Retro skin's Monaco face goes through `Font.scaledCustom`.
  - Weights and designs are kept in every case.
- **Native controls:** AppKit draws segmented pickers, pop-up menus, checkboxes and the `TabView` strip at a fixed
  size and ignores `.font`. GTNW replaces them with SwiftUI versions that use scaled fonts: `ScaledSegmentedPicker`,
  `ScaledMenuPicker`, `.scaledCheckbox`, and a themed game tab bar on macOS.
- **Layout:**
  - Fixed frames that hold text scale with `FontScale.w`, `FontScale.h` and `FontScale.of`, which are capped to the
    screen size.
  - The minimum window size scales the same way, so 2× content fits.
  - The Situation Room top bar wraps instead of overflowing.
- **Guard test:** a source-scanning test fails the build if any `.font(` call, or any `Font.system`, `Font.custom`,
  `NSFont` or `UIFont` construction, bypasses the scale.

### Skins

- **Modern**: the default look.
- **Retro (EGA)**: the 16-colour EGA palette, a monospaced bitmap-style font and beveled panels.

Switch skins from the Retro menu (⌘⇧R), from Settings › Game, or on the new-game screen. Both skins respect the text
size.

**Optional Shadow Pack.** If you own *Shadow President*, `tools/build_shadow_pack.py` builds a local pack of its art
and sounds. GTNW then uses that pack for portraits, animations, city tiles and sounds. Without it, GTNW falls back to
its own drawn art. The pack is never part of this repository.

---

## Architecture

```mermaid
flowchart TB
  subgraph APP["GlobalThermalNuclearWarApp (@main)"]
    ROOT["WindowGroup root<br/>.font(.scaled(.body)) · min window FontScale.w/h<br/>rebuilds on skin or text-size change"]
    SET["Settings scene<br/>Game · AI · Shadow Pack · Saves & DB"]
    HOOKS["LaunchHooks<br/>--start-scenario · --open-settings · --tab N<br/>--migrate-store · --launch-smoke"]
  end

  subgraph UI["SwiftUI views"]
    START["ContentView<br/>new game: difficulty · administration · turn length · elections · skin · scenarios<br/>WATCH AI VS AI"]
    TABS["MainTabView<br/>GameTabBar (macOS) / TabView (iOS)<br/>SpectatorBar while spectating"]
    SR["SituationRoomView<br/>top bar · advisor rail · VectorWorldMap · dossier · ladder · ticker · sheets"]
    OTHER["Command Center · World Map · Systems · Advisors · Intelligence"]
    TABS --> SR & OTHER
  end

  subgraph DESIGN["Design system (Shared/Design)"]
    FS["FontScale / FontScaleManager<br/>factor · Font.scaled · scaled controls"]
    TH["ThemeManager · Theme · EGA · ThemeFont"]
    TH --> FS
  end

  subgraph ENGINE["Engine"]
    GE["GameEngine (ObservableObject)<br/>actions · endTurn · victory · spectator loop"]
    SIM["ShadowSimulation<br/>calendar · events · anxieties · combat · budget/aid · polls · advice"]
    MGR["CrisisManager · NewsManager · LeaderboardManager · EventLogger"]
    BR["Brains (BrainClient): rule-based · live session · gateway · Ollama / OpenRouter models"]
    NC["NovaCommentary<br/>template line first, AI line if one answers"]
    GE --> SIM & MGR & BR & NC
  end

  subgraph STATE["GameState (Codable)"]
    GS["countries · wars · treaties · DEFCON · calendar · ShadowState"]
  end

  subgraph STORE["Storage"]
    SVC["GameStoreService<br/>local first · sync queue · retry"]
    LOC["LocalGameStore"]
    PG["PostgresGameStore"]
    SVC --> LOC & PG
  end

  subgraph AI["AI layer (Shared/AI)"]
    APPAI["AppAI.shared — NovaAI (NovaAIKit)<br/>Use AI switch · Auto failover · retries · timeouts<br/>status · settings (UserDefaults, no secrets)"]
    GAI["GameAI<br/>text / generate + AIOutputSanitizer validator"]
    TA["TerminalAdvisor<br/>WOPR terminal: rules + AI advice"]
    VIEWS["GTNWAISettingsView · AIStatusMenuItems · AIBackendToolbar<br/>(NovaAISettingsView · NovaAIStatusIndicator)"]
    KS["Keychain<br/>com.jkoch.gtnw.openrouter · .openai"]
    API["NovaAPIServer :37431 (loopback)"]
    GAI & TA --> APPAI
    VIEWS --> APPAI
    APPAI --> KS
  end

  ROOT --> START & TABS
  APP --> HOOKS
  UI --> GE
  GE --> GS
  GE --> SVC
  NC --> GAI
  BR -->|NovaAIEngine snapshot · pinned backend| APPAI
  API --> GE
  DESIGN -.-> UI
  WID["GTNW Widget (WidgetKit)"] -. App Group .- GE
  PACK["ShadowPack (optional, local)"] -.-> UI
```

---

## Turn and data flow

```mermaid
sequenceDiagram
  participant P as Player
  participant V as Situation Room
  participant A as AdviceEngine
  participant E as GameEngine
  participant B as Brains (per country)
  participant S as ShadowSimulation
  participant G as GameStoreService
  P->>V: select a country, pick a rung on the ladder
  V->>A: request advice
  A-->>V: APPROVE / CAUTION / OPPOSE, reasons, odds
  P->>E: DO IT (uses one of the turn's actions)
  E->>E: apply action: relations, popularity, ruthlessness, advisor reaction
  E->>B: last action used: endTurn() asks every non-rule-based brain concurrently
  Note over P,B: Watch AI vs AI - the spectator loop calls endTurn() and the seat is one more brain
  B-->>E: moves (on timeout, that country falls back to rule-based AI)
  E->>S: advance one Day / Week / Month / Year
  S->>S: scripted events, anxieties, AI moves, combat, budget and aid, polls, elections
  S-->>V: ticker headlines, crises, election night, endings
  E->>G: autosave, game result, achievements (written locally first)
  G-)G: background sync to Postgres, retried with backoff
```

```mermaid
flowchart LR
  PREF["Settings<br/>skin · text size · turn length · elections · AI backend"] -->|UserDefaults| APPSTATE["ThemeManager · FontScaleManager · AppStorage"]
  APPSTATE -->|live rebuild| VIEWS["All views"]
  KEY["Keychain<br/>API keys · DB passwords"] --> AIB["AI backends"] & PG["Postgres"]
  ENGINE["GameEngine"] -->|GameState JSON| SVC["GameStoreService"]
  SVC --> LOCAL["Application Support/GTNW<br/>Saves · records · pending queue"]
  SVC -->|TLS verify-full| PG
  ENGINE -->|SharedDataManager| WIDGET["Widget (App Group)"]
  ENGINE <-->|HTTP, loopback| NOVA["NovaAPIServer :37431<br/>nova_gtnw_host.py email games"]
  ENGINE <-->|HTTP| BRIDGE["Coordination bridge<br/>live Claude Code sessions"]
```

---

## Durable game state: the Games DB

Save slots and the autosave, the leaderboard, game history, scenario progress and achievements are stored in the
dedicated **Nova Games Postgres**: database `games`, schema `gtnw`. This is separate from Nova's own database.
Preferences (skin, text size, sound, window, AI backend) stay in `UserDefaults`.

```mermaid
flowchart LR
    Game["GameEngine / Situation Room<br/>save · autosave · game over · achievements"] --> Service["GameStoreService<br/>(local first, then queue)"]
    Service --> Local["LocalGameStore<br/>Application Support/GTNW<br/>Saves/*.json · records.json · pending.json"]
    Service -- "sync pass<br/>Retry.run + reconnect backoff" --> PG["PostgresGameStore<br/>PostgresNIO · TLS verify-full<br/>pinned games-pg CA · SCRAM"]
    PG --> DB[("games-pg<br/>schema gtnw<br/>save_slots · leaderboard · game_history<br/>scenario_progress · achievements<br/>schema_migrations")]
    Keychain["Data Protection keychain<br/>nova-games-pg / gtnw, gtnw_owner"] -. password .-> PG
    Service --> Badge["Top-bar badge<br/>DB ONLINE · SYNCING · OFFLINE · LOCAL"]
```

- **Local first.** Every write goes to the on-device cache and is queued in `pending.json`, so play never waits on
  the network. Each sync pass pushes the queue, then pulls anything newer, such as slots saved on another Mac.
- **Offline.** If the DB can't be reached, the game carries on, writes stay pending, and the service retries with
  backoff.
- **Status badge.** The top bar shows one of four states in both skins:
  - `DB ONLINE`
  - `SYNCING`
  - `OFFLINE · n`, where n is the number of pending writes
  - `LOCAL`, when no DB is configured
- **Concurrent syncs.** Overlapping sync requests share one pass. If a caller joins a pass that started before its
  request and that pass fails, the caller gets one fresh pass of its own rather than the old failure.
- **Schema.** Versioned migrations (`GameStoreMigrations`) run as `gtnw_owner` and are recorded in
  `gtnw.schema_migrations`. They add check constraints (slot range, payload size, score bounds) and indexes. At run
  time the app connects as `gtnw`, which only has DML rights.
- **Security.**
  - TLS is required, verified with `verify-full` against the bundled CA.
  - Every value is passed as a bound parameter.
  - Save payloads are versioned JSON, capped at 8 MiB and validated on load.
  - Passwords are kept only in the Keychain: GTNW's Data Protection keychain for team-signed builds, the login
    keychain (same service `nova-games-pg`) for ad hoc builds, which can't hold the keychain entitlement (3.22.1).
- **Configuration.** The default server is `192.168.1.5:5433` (TLS name `nova-core3`); you can change it under
  Settings › Saves & DB. That tab also handles one-time credential setup in either of two ways:
  - *Fetch from core3 (SSH)* runs `remote.sh getpw` with `BatchMode`.
  - Paste the output of `deploy/deploy.sh macpw gtnw | pbcopy`.
- **Migration.** On the first run with a DB, the legacy `UserDefaults` leaderboard and achievements and the save files
  are imported once.
  - Before the import, they are backed up to `/Volumes/Data/xcode/GTNW-backups/<timestamp>/`.
  - The import is idempotent and checked by comparing counts.
  - To run it headless: `GTNW.app/Contents/MacOS/GTNW --migrate-store [--setup-credentials]`.

---

## Who plays each country: brains

Each country can be driven by a different **brain**. You assign them in the **BRAINS** panel of the Command Center.

| Brain | What it is |
|-------|------------|
| **Human** | A person at the keyboard. No automated move is made for that country. |
| **Rule-based AI** | The fast built-in AI and the default for every computer-run country. It never uses the network. |
| **This Session (live PvP)** | A live Claude Code session answers that country's moves in real time. |
| **Gateway-Claude (always-on)** | An opponent served by the Nova Gateway (Settings → AI → Nova Gateway URL, default `http://127.0.0.1:18792`) that doesn't need a human session. |
| **Any backend + model (3.27.0)** | Any NovaAIKit backend and model, picked per country with the kit's model picker: Ollama, Anthropic, OpenAI, Gemini, xAI, Mistral, DeepSeek, Meta, OpenRouter, Nova and the rest. The request goes to exactly that backend and model (no failover). Cloud backends need their key in Settings → AI (Keychain); without it nothing is sent and the country plays rule-based. With **Allow Nova** off (Settings → AI) nothing goes to Nova. |
| **Local / frontier models** | Local Ollama models (listed from the Ollama URL in Settings → AI, default `http://localhost:11434`), frontier models (Claude, GPT, Gemini, Llama) through OpenRouter, or any OpenAI-compatible server. Each brain call goes through NovaAIKit pinned to that brain's backend, server and model (no failover to another provider), with the kit's retries, timeout and https-only key rule. OpenRouter brains are offered only once an OpenRouter key is saved in Settings → AI; the key goes in the `Authorization` header over https. Without a key nothing is sent and the country plays rule-based. |

With **Use AI** off (Settings → AI or the AI menu) every brain plays as rule-based AI and nothing is sent.
Only countries with a brain other than rule-based make remote calls, and those calls run concurrently in a
`TaskGroup`. Each call has a timeout: a brain that doesn't answer in time falls back to rule-based AI, so a turn never
blocks.

### Watch AI vs AI (new in 3.25.0)

**WATCH AI VS AI** on the new-game screen starts a game with the nation, difficulty, administration and turn length
you picked, but the computer plays your seat too and the world runs itself turn after turn. An amber **SPECTATING**
bar across the top of the game shows the turn, a speed control (Slow 5 s, Normal 2 s, Fast 0.5 s or Max between
turns), **PAUSE / RESUME** and **TAKE THE SEAT**.

- **Who plays the seat.** The same brain system as every other country: rule-based by default, or whatever you give
  it in the BRAINS panel (a local model, OpenRouter, Gateway-Claude, a live session). With Use AI off, or a brain that
  doesn't answer, it plays rule-based, so spectating works with no AI at all.
- **Sound (3.27.1).** A watch game plays the same Shadow President pack sounds as a game you play: the launch and
  detonation of every nuclear strike, war declarations, nuclear threats, the crisis alert when a crisis lands on the
  seat's desk, and the turn tick. In a normal game those come from your own clicks; in Watch mode the engine cues
  them. Needs the optional sound pack and **Sound** on; muted by `GTNW_MUTE=1`, `-GTNWMute YES` and under XCTest.
- **Decisions on the desk.** The seat takes each crisis or decision card's advised option (otherwise the likeliest to
  work) and settles surrender terms the way computer-run victors do. Election night and terms sheets don't pop up.
- **Taking the seat.** The turns stop, the watch session ends as `taken_over`, and the game is yours from that turn,
  recorded like a continued save under your own name.
- **The end.** A spectated game ends like any other: the result screen, then **NEW GAME** back to the start screen.
- **Recorded as AI vs AI (3.26.0).** A watch game is a play session like any other (events included), so Nova can
  write it up, but its `player` is `AI vs AI` and its summary carries `spectator: true`, the `matchup` (each side's
  brain with its NovaAIKit backend and model, or the rule-based engine) and `fallbacks` (how often the built-in AI
  stood in for a side). It never reaches the leaderboard, `game_history`, the Hall of Infamy or the autosave.

```mermaid
flowchart LR
  NEW["New game screen<br/>WATCH AI VS AI"] --> SPEC["startSpectatorGame<br/>watch session: player AI vs AI, spectator true"]
  SPEC --> LOOP{"Paused?"}
  LOOP -- no --> TURN["spectatorTurn<br/>answer the desk, then endTurn()"]
  TURN --> BRAINS["processAITurnsWithBrains<br/>every country, the seat included"]
  BRAINS --> OVER{"Game over?"}
  OVER -- no --> WAIT["wait the chosen delay"] --> LOOP
  LOOP -- yes --> WAIT
  OVER -- yes --> RESULT["Result screen, watch session closed<br/>no leaderboard, history or records"]
  SPEC -. take the seat .-> MINE["Watch session ends taken_over<br/>his own session from this turn"]
```

### Model vs model (new in 3.27.0)

Give nations different brains in the BRAINS panel (**Any Backend + Model…**), for example the United States on
Anthropic's Claude and Russia on xAI's Grok, then watch them play. Every brain, of any kind, answers with the same
`MoveResponse`, and every answer goes through one validator (`validateMove`). A refused answer (not a legal action,
no valid target, or a change of course over the turn's cap) is asked again with the reason, at most 2 times; after
that the built-in nation AI plays that nation's turn and `summary.fallbacks` counts it. A target is resolved by one
shared resolver (`GameState.resolveCountry`, 3.27.1): the exact id, the ISO code, the exact name, a known alias
(USSR, UK, PRC, ...), then a name word that starts with the token if only one country has it; never a substring
(before 3.27.1, `RUS` could hit "Cyp**rus**"). A brain that doesn't answer
in time falls back at once.

Ideas adopted from id Software's released source (ideas only, GTNW's own code and data):

- **The record is the source of truth** (Quake III journaling). Every model reply is a `brain_reply` event with the
  side, backend, model, attempt, `latency_ms`, a short excerpt and a hash of the reply, whether it was valid, and
  whether the built-in AI took over. Journals read the record; nothing calls a model again.
- **One move type, one validator, fallback swaps the source** (Quake III `BotInputToUserCommand`).
- **Gameplay RNG apart from cosmetic RNG** (Doom's `P_Random` / `M_Random`). Every gameplay roll (nation AI, world
  politics, crises, elections, combat, covert operations, the starting board) draws from a per-game SplitMix64
  generator saved with the game; its seed is `summary.rng_seed`. Since the unreleased 3.33 work the whole game is
  deterministic: two games from one seed with the same orders are the same game (`GameEngine.startNewGame(seed:)`,
  `startScenario(_:seed:)`). Only cosmetic randomness (sound variations, UI sparkle) stays on the system generator,
  each such line marked `// rng: cosmetic`, and a source-scan test fails on any new unmarked call.
- **Golden fixtures for GTNW Lite**, the browser port. A test-only exporter plays seeded games with scripted orders
  and writes each turn's orders and resulting state as JSON, so a TypeScript port can compare itself turn by turn:
  `TEST_RUNNER_GTNW_EXPORT_GOLDEN=<dir> xcodebuild test … -only-testing:GTNWTests/GoldenExportIntegrationTests`.
  Format and rules: [Documentation/GOLDEN.md](Documentation/GOLDEN.md).
- **Unified logging.** Diagnostics go through `os.Logger`, one category per area (`engine`, `ai`, `store`, `api`,
  `commands`, `diplomacy`, `intel`, `audio`, `widget`, `retry`) under the app's bundle id, e.g.
  `log stream --predicate 'subsystem == "com.wopr.gtnw.macos" AND category == "engine"' --level debug`. Failure text
  is logged private. Only the `--migrate-store` and `--launch-smoke` command-line modes print.
- **Remappable shortcuts (macOS).** Settings → Keys lists the gameplay shortcuts — New Game (⌘N), AI Backend
  Settings (⌥⌘A), Switch Skin (⇧⌘R), Command Box (⌘K, 3.34) — and lets you change each one, reset one, or reset all to these defaults. A
  shortcut needs ⌘ or ⌃ plus one letter or digit; system shortcuts and duplicates are refused. Stored in
  UserDefaults (`GTNW.keyBindings`).
- **VoiceOver and Reduce Motion.** The Situation Room map reads as "World map" with every nation as its own element
  (name, ally / at war with you, relations, military, stability, warheads, its wars) that selects the nation when
  activated; the map tab's country and land cards, the top status bar (one sentence), the escalation ladder, the
  cabinet, the action list and every −/+ stepper have labels and values. With Reduce Motion on, map flashes hold
  steady instead of blinking, the news ticker stands still, fires stop flickering, the background blobs stay put
  and the UI's transitions and pulses are dropped. Text size scaling is unchanged.
- **Personality as data** (Quake III bot characters). `Shared/Resources/nation_characters.json` holds a default
  block, overrides by ideology and by country, and per-difficulty blocks (aggression, nuclear risk, reaction, chat
  rate, chat cooldown, think interval, temperament). The built-in AI weighs its moves with it and a model brain gets
  it in its brief. Values are clamped and a broken file means the default.
- **A slow strategic layer** (Quake III bot think scheduling and node-switch cap). On day-length turns a model brain
  thinks once a game week, staggered by nation; at most 16 model brains think in one turn and the rest play the
  built-in AI that turn; at most 4 nations may change course (hold, build, diplomacy, hostile) in one turn, and each
  change is logged as `brain_intent_switch`.
- **Gated chatter** (Quake III `BotChat_*`). Diplomatic messages need the situation's chance times the nation's chat
  rate, respect a per-nation cooldown, and at most 3 arrive in a turn.

```mermaid
flowchart LR
  ASK["Ask each thinking brain<br/>concurrently"] --> V{"validateMove<br/>legal action, target, course cap"}
  V -- valid --> APPLY["applyMove<br/>brain_reply valid"]
  V -- "refused, attempts left" --> REASK["Ask again with the reason<br/>at most 2 times"]
  REASK --> V
  V -- "refused 3 times or no answer" --> FB["Built-in nation AI plays<br/>fallbacks plus one"]
  APPLY --> REC[("play.events<br/>brain_reply")]
  FB --> REC
```

To reach a live session, GTNW POSTs a `MoveRequest` to `tools/gtnw_coordination_bridge.py`. The bridge stores it in
`nova_ops.claude_coordination` (topic `gtnw-move`). The session writes a `MoveResponse` back, and GTNW polls for it.
The row schema is in `migrations/2026-08-18_gtnw_coordination_moves.sql`.

---

## AI options

AI is optional. With it off, or with nothing reachable, the game plays exactly as designed with its own rule-based
logic and stock lines; a failed AI call never costs a turn or blocks one. Since 3.24.0 every AI option comes from
[NovaAIKit](https://github.com/kochj23/NovaAIKit) 1.1 (`Shared/AI/AppAI.swift`); GTNW keeps its prompts, its
validators and its fallbacks. Settings → **AI** (⌥⌘A, or the **AI** menu) is the kit's settings screen.

| Option | What it does |
|--------|--------------|
| **Use AI** | The global switch (Settings, the **AI** menu and the Command Center's backend menu). Off: no AI request leaves the Mac, every brain plays rule-based, commentary uses its templates, the terminal gives its built-in read. |
| **Backend** | `Auto`, `Ollama`, `MLX` (macOS), `TinyChat`, `TinyLLM`, `OpenWebUI`, `Nova Gateway`, `OpenRouter`, `OpenAI` (ids `auto`, `ollama`, `mlx`, `tinychat`, `tinyllm`, `openwebui`, `novagateway`, `openrouter`, `openai`). |
| **Auto** | Tries the backends in a fixed order: Ollama, MLX, TinyChat, TinyLLM, OpenWebUI, Nova Gateway, then OpenRouter and OpenAI if a key is saved. A server that just failed is skipped for 60 s. An explicit choice never switches provider. |
| **Models and URLs** | A URL and a model per backend, every one editable; the model list comes from the server (Ollama `/api/tags`, OpenAI-style `/v1/models`). Defaults: Ollama `http://localhost:11434`, MLX `http://localhost:8081` (`mlx_lm.server`), TinyChat/TinyLLM `http://localhost:8000`, OpenWebUI `http://localhost:8080`, Nova Gateway `http://127.0.0.1:18792` (model `chat`). |
| **Timeout** | Per request, default 30 s (10 s to 5 min). Status probes use 3 s. |
| **Keys** | OpenRouter and OpenAI (and OpenWebUI's optional key) are typed into secure fields and stored only in the Keychain: `com.jkoch.gtnw.openrouter`, `com.jkoch.gtnw.openai`, account `apiKey` — the same items 3.23 wrote, so saved keys keep working. Never in `UserDefaults`, files or logs; a key is only sent over https (OpenWebUI may use plain http to this Mac only). |
| **Status** | `NovaAIStatusIndicator` in Settings, the Command Center toolbar, the AI-stats header and the WOPR terminal: green online (backend, host, latency), orange offline, grey off. Click to re-check. **Test connection** in Settings. |
| **Claude** | Choose Nova Gateway, or OpenRouter with an `anthropic/claude-*` model. There is no separate Anthropic backend. |

**Validation and fallback, per feature**

| Feature | AI does | Validator | Fallback |
|---------|---------|-----------|----------|
| Nova's commentary and end-game roast | One sardonic line per headline | `AIOutputSanitizer` (reasoning, control characters, length, junk) | The template line, posted at once |
| Country brains (model, Gateway-Claude) | One JSON move | `MoveResponse.decode`, then `applyMove` (legal action, real target, warheads clamped) | Rule-based move for that country |
| WOPR terminal advice | A short strategic read | `AIOutputSanitizer` | Built-in DEFCON / war / arsenal read |
| Side models (war room, narrative, news, intel, crises) | Generated text | `AIOutputSanitizer` | Each feature's own scripted text |

A rejected reply is asked for once more with the reason, then the fallback is used.

Retries and timeouts: three attempts per backend with 0.5 s then 1 s backoff, only for 408, 429, 5xx and a dropped
connection; a refused connection or timeout fails over at once; a missing key, a bad URL or another 4xx fails at once.
Brain moves are also capped by their own 25–30 s timeout so a turn never waits on a model.

```mermaid
flowchart LR
  F["Nova commentary · roast<br/>terminal advice · side features"] --> GAI["GameAI.text / generate"]
  B["Country brain<br/>(model / Gateway-Claude)"] --> BR["BrainClient<br/>AppAI.shared.engine pinned to the brain's server"]
  GAI --> M{"Use AI on?"}
  BR --> M
  M -- off --> R["Rule-based move · template line · built-in read"]
  M -- on --> SEL{"Backend"}
  SEL -- Auto --> CH["Ollama → MLX → TinyChat → TinyLLM<br/>→ OpenWebUI → Nova Gateway<br/>→ OpenRouter → OpenAI (keyed)"]
  SEL -- explicit --> ONE["That backend only"]
  CH & ONE --> RT["NovaAIKit engine<br/>3 tries · backoff · timeout · 60 s health skip"]
  RT -- fails --> NEXT["Auto: next backend"] --> RT
  RT -- answer --> V["Validate: sanitiser / MoveResponse + applyMove"]
  V -- rejected --> RE["Ask once more"] --> V2{"OK?"}
  V2 -- no --> R
  V -- usable --> G["Game state / ticker / terminal"]
  V2 -- yes --> G
  NEXT -- none left --> R
  K[("Keychain<br/>com.jkoch.gtnw.openrouter<br/>com.jkoch.gtnw.openai")] -. https only .-> RT
```

**Upgrading from 3.23 or earlier.** On first launch GTNW imports the old `AIBackendManager_*` settings once (backend,
on/off, Ollama URL and model, TinyLLM/TinyChat/OpenWebUI/Nova Gateway URLs, Nova Gateway/OpenRouter/OpenAI models)
into the kit's settings and deletes the old keys, moves any OpenAI key still in the old `com.jordankoch.GTNW` item
into `com.jkoch.gtnw.openai`, and deletes plaintext secrets of the removed backends from `UserDefaults`. The python
MLX path (`python3 -c mlx_lm…`) is gone: MLX is now `mlx_lm.server` over HTTP (`mlx_lm.server --port 8081`).

Google Cloud, Azure, AWS and IBM Watson were removed in 3.23.0 and are not in NovaAIKit. They never worked: Google's
URL contained a placeholder project id, AWS was a stub, and there was no way to enter their keys. OpenRouter covers
those models with one key.

---

## Local HTTP API and email multiplayer

`NovaAPIServer` listens on `127.0.0.1:37431` (loopback only).

```
GET    /api/status | /api/ping | /api/administrations | /api/game/sessions
POST   /api/game/new
GET    /api/game/:id/state | /api/game/:id/crisis
POST   /api/game/:id/crisis/resolve | /api/game/:id/turn | /api/game/:id/action
DELETE /api/game/:id

# Multiplayer (one shared session at a time)
GET  /api/game-state | /api/crises | /api/history
POST /api/start-session | /api/decision | /api/assign-countries
```

`nova_gtnw_host.py` hosts games by email:

1. It assigns countries to players.
2. It emails Markdown crisis briefings each turn.
3. Players reply with a single digit (0 to 3).
4. It posts the results to Slack.

There are two modes. *Live* mode drives the running app through the API. *Simulation* mode works without the app,
using Ollama.

```bash
nova_gtnw_host.py start --year 1962 --scenario "Cuban Missile Crisis"
nova_gtnw_host.py advance | check | status | reset
```

---

## Installation

### Public download (3.22.1)

The public edition is the whole game minus everything that belongs to the Nova home lab: the Games DB is off (and its
CA is not in the bundle), the core3 SSH credential hand-off is hidden, play history is never written and the "Nova
can't see this game" banner never shows. AI is the player's own (Ollama, MLX, or their API key), or none: computer-run
countries fall back to rule-based play and commentary to its stock lines.

```bash
tools/make_public_dmg.sh            # release: Developer ID signed, notarized, stapled DMG in /Volumes/Data/xcode/binaries
tools/make_public_dmg.sh --adhoc    # local test of the whole pipeline (the DMG is not for distribution)
```

The release build needs Xcode signed in to team QRRCB8HB3W (Settings › Accounts): Xcode creates the Developer ID
certificate and notarizes through that account. Set `NOTARY_PROFILE` to also notarize and staple the DMG itself.
The build compiles with `PUBLIC_EDITION` (see `Edition` in `Shared/Storage/GameStore.swift`).

### DMG (recommended)

1. Download `GTNW-v<version>-build<N>.dmg` from [GitHub Releases](https://github.com/kochj23/GTNW/releases).
2. Open it and drag **GTNW** onto the **Applications** shortcut.
3. (Optional) For AI features, install Ollama and a model: `brew install ollama && ollama pull qwen3:8b`, or add an
   OpenRouter key in Settings → AI. See [AI options](#ai-options).

GTNW isn't on the Mac App Store.

### Build from source

Requires Xcode 16 or later (Swift 6 toolchain for the NovaAIKit package). Xcode resolves NovaAIKit
(`https://github.com/kochj23/NovaAIKit`, 1.0.0 up to the next major) on first open; no credentials needed.

```bash
git clone git@github.com:kochj23/GTNW.git
cd GTNW
open GTNW.xcodeproj
```

| Target | Platform |
|--------|----------|
| `GTNW_macOS` | macOS 13 (Ventura) or later, universal. Runs without the app sandbox. |
| `GTNW_iOS` | iOS 15 or later, iPhone and iPad |
| `GTNW Widget` | WidgetKit extension |

| Requirement | Minimum | Recommended |
|-------------|---------|-------------|
| macOS | 13.0 | 14.0 or later |
| iOS | 15.0 | 17.0 or later |
| RAM | 8 GB | 16 GB |
| AI backend | None (rule-based fallback) | Ollama, MLX, Nova Gateway or OpenRouter |

### Launch options (QA and screenshots)

| Flag | Effect |
|------|--------|
| `--start-scenario` | Starts *The World in 1990* immediately |
| `--tab N` | Opens a game tab: 0 Situation Room, 5 Command, 1 Map, 2 Systems, 3 Advisors, 4 Intel |
| `--open-settings` | Opens Settings after launch |
| `--launch-smoke` | Starts hidden, checks that startup works, and exits 0 |
| `--migrate-store` | Runs the legacy-data import headless and prints a JSON report |
| `-GTNW.theme retro`, `-GTNW.fontScale 1.5` | Overrides a preference for this launch only |

---

## How to play

1. On the new-game screen, choose:
   - a difficulty and an administration (any of 47 presidents)
   - a turn length
   - whether elections are on
   - a skin

   Or pick one of the scenarios instead, or **WATCH AI VS AI** to let the computer play your seat while you watch
   (see [Watch AI vs AI](#watch-ai-vs-ai-new-in-3250)).
2. In the Situation Room, click a country, read its dossier and its leader's worries, and check what your advisors
   say.
3. Climb the escalation ladder only as far as you need to. Each action uses up one of the turn's actions.
4. Manage the budget and foreign aid, commit troops in the War Room, and save from the top bar.
5. Watch DEFCON. At DEFCON 1, nuclear war begins.

---

## Source layout

```
GTNW/
  GTNW.xcodeproj/          Xcode project (macOS, iOS, widget, tests)
  Shared/
    GlobalThermalNuclearWarApp.swift   App entry, Settings scene, LaunchHooks
    Design/                FontScale (text size + scaled controls), Theme (Modern / Retro EGA), ModernDesign
    Engine/                GameEngine, Retry, GameOrder / CommandParser / CommandPlanner (the command box), ChatTools / ChatGuard (the chief of staff's tools and guards); Shadow/ (calendar, profiles, anxieties, budget, aid,
                           popularity, elections, advice, combat, scenarios, world evaluation, simulation)
    Models/                GameState, Country, crises, advisors, alliances, world DB, factbook, event log
    Views/                 Start screen, MainTabView, Command Center, maps, crises, powers, leaderboard
      SituationRoom/       Home screen, VectorWorldMap, advice panel, sheets
    Storage/               GameStore protocol, Postgres / local / in-memory stores, service, migrations, UI
    ShadowPack/            Optional local Shadow President art and sound loader
    AI/                    AppAI (NovaAIKit instance, legacy migration, GameAI text calls), GTNWAIViews (settings,
                           AI menu, toolbar), TerminalAdvisor (WOPR terminal), CommandTranslator (command box → Ollama), ChatAgent / ChatTransport (the chief of staff's loop and backends), ChatBench (Debug: the model benchmark), AIOutputSanitizer, adaptive opponent
    Intelligence/ Diplomacy/ Warfare/ Economics/ Events/ Media/ Cinematics/ Audio/
    Achievements/ Visualization/ Resources/
    NovaAPIServer.swift    Loopback HTTP API
  GTNW Widget/             WidgetKit extension
  GTNWTests/               XCTest suite (all seven categories)
  tools/                   Map converter, Shadow Pack builder, coordination bridge, launch smoke
```

### Play history (schema `play`, new in 3.1.2)

If this Mac can't reach the Games DB (no password in the keychain, or the DB down for more than ten minutes), a banner under the Situation Room's top bar says Nova can't see the
game (3.22.0). Event details over the 4 KB cap are shortened, never dropped.

Every sitting is logged to the shared `play` schema in the same Games DB (`play.sessions` + `play.events`, see
NovaGames `deploy/db/play.sql`), so Nova's game reporter can write about what was played. Rows are `game='gtnw'`,
`client='mac'`, `player` = the store's player id, written as role `gtnw` (row-level security keeps it to its own rows).

| When | What is written |
|------|-----------------|
| New game or scenario | A new session id (kept on the game as `shadow.playSessionID` / `playSessionStartedAt`), the session row, event `game_start` |
| Loading a save to continue | A **new** session (started now) whose summary has `resumed_from_turn` |
| End of every turn | Events `ticker` (new ticker items with severity ≥ 2) and `nuclear_strike` (new strikes); upsert of `last_seen_at`, `actions` (turns this session) and a running summary |
| Every presidential order (3.22.0) | Event `president_order`: `action`, `target_name`, the responsible `advisor`, `advisor_stance`, `advisor_said`, `advisor_odds`, `overruled_advisor`, the `cabinet_warnings` shown and `danger_warnings_ignored`, `worked`, the `result` lines, `approval_before` / `approval_after`, any `resignation` |
| Advice taken or not (3.22.0) | Events `backed_down` (cancelled after an advisor opposed it), `recommendation` (a standing recommendation `accepted` or rejected) |
| Crisis and decision cards (3.22.0) | Event `crisis_decision`: `title`, `situation`, `chose`, `odds`, `worked`, `other_options`, `passed_over_advised` — from the Situation Room, the crisis sheet or the local API |
| Elections (3.22.0) | Events `election_result` (electoral and popular vote, opponent, outcome) and `midterms` (House seats) |
| Swings (3.22.0) | Events `approval_swing` (≥ 5 points in a turn), `defcon_change`, `impeachment_track`, `congress_swing` (≥ 8 points) |
| Session tallies (3.22.0) | Summary `session_stats`: orders given / failed, advisors overruled, danger warnings ignored, times backed down, recommendations taken / rejected, crises decided / failed, resignations, the biggest one-turn approval drop and the last eight orders; `game_over` carries the same post-mortem |
| States, provinces and new nations (3.36.0, 3.37.0) | Every new state or nation on the board is logged for the column: `nation_founded` (`country`, `name`; a land that breaks away from a victim of the President's attack adds `reason` `broke_away` and `from`), `province_seceded` (`province`, `name`, `from`), `provinces_annexed` (`loser`, `victor`, `provinces`, `share`), `statehood`. Names: `renamed_province` (`province`, `name`), and a bulk rename ("rename all my states to …") logs one `renamed_province` / `renamed_territory` per place. Alliances: `ally_council`, `ally_expelled` (`victim`, `alliance`) and, after an expulsion, `alliance_revenge` (`alliance`, `victim`, `declared` ids, `stood_aside` count) next to each member's `war_declared` |
| Dirty tactics (3.17.0) | Events `tactic_used` (`tactic`, `target`, `covert`, `scale`, `legal_status`), `tactic_exposed`, `tactic_tribunal`, `tactic_program_started` / `_ready` / `_discovered`, `tactic_aftermath`, `tactic_stance` (3.17.2), `drug_operations` (3.17.4), `hired_troops_recalled` (3.17.5), `world_atrocity` and `ai_tactic` (3.17.6) |
| Absorptions (3.16.2) | Events `nation_absorbed` (`land`, `by`), `annexation_crisis` (`land`, `by`) |
| Foundings (3.16.1) | Events `nation_founded` (`country`, `name`), `independence_movement` (`land`, `owner`) |
| Peace (3.16.0) | Event `peace_brokered` (`a`, `b`, `success`) |
| Nova and records (3.15.0) | Events `nova_commentary` (`text`, `source`: `nova` or `template`), `record_set` (`record`, `value`, `previous`), `era_transition` (`country`, `from`, `to`) |
| Living world (3.14.0) | Events `world_war`, `world_claim`, `territory_seized`, `treaty_answered` |
| Levies (3.13.1) | Event `territory_levy` (`land`, `name`, `amount_b`) |
| Land (3.13.0) | Events `colony_seized`, `land_purchased`, `independence_backed`, and `claimed_land` with `indigenous` |
| Coalitions (3.12.0) | Event `coalition_request` (`target`, `joined`, `refused`) |
| Any game (3.11.0) | `game_start` and the session summary add `country_name`; the summary adds `leader` for non-U.S. nations |
| Group actions (3.10.0) | Event `group_action` (`action`, `group`, `members`, `member_names`, `total`) |
| Manpower and territories (3.9.0) | Events `draft_called`, `mobilization_called`, `statehood` (`land`, `name`, `number`), `territory_lost` |
| Congress (3.8.0) | Events `congress_vote` (`target`, `kind`, `passed`, `house_yes`, `senate_yes`, `odds`) and `war_powers_violation` |
| Territory starts producing (3.7.0) | Event `territory_producing` (`land`, `name`, `resources`, `income_b`) |
| Chemical / biological (3.6.0) | Events `wmd_used` (`kind`, `target`, `legal_status`, `treaty`), `wmd_program_started`, `wmd_program_discovered` |
| Fleet orders (3.5.0) | Events `fleet_ordered` (`fleet`, `target`, `mission`, `preset`, `ships`, `transit_days`), `fleet_action` on arrival (`sentence` such as "Fifth Fleet blockaded Japan", `ships_lost`) and `fleet_recalled` |
| Ordering a sized offensive (3.4.0) | Event `attack_ordered` (`action`, `target`, `target_name`, `troops` / `aircraft` / `warheads`, `aircraft_lost`, `scale`, `success`, `summary` such as "12 warheads") |
| Claiming land / renaming a territory (3.3.0) | Event `claimed_land` (`land`, `name`, `game_date`) or `renamed_territory` (`land`, `old_name`, `name`, `game_date`) at once |
| Game over | Event `game_over`; final upsert with `ended_at`, `outcome` (`victory`/`defeat`), `score` and the full summary. The `gtnw.game_history` row uses the session id, so they join (`history_id`) |
| Model brains (3.27.0) | Event `brain_reply` per answer (`side`, `backend`, `model`, `attempt`, `latency_ms`, `valid`, `fallback`, `refused`, `action`, `target`, `excerpt` ≤ 160 characters, `reply_hash`) and `brain_intent_switch` (`side`, `from`, `to`); every summary adds `rng_seed` |
| Watching AI vs AI (3.26.0) | A normal session and events, but `player` = `AI vs AI` and summary keys `spectator` (true), `matchup` (`sides`: `side`, `kind` engine / model / npc, `backend`, `model`, `label`) and `fallbacks` (by country); no `game_history` or leaderboard row. Readers computing human stats exclude `summary->>'spectator' = 'true'`. Taking the seat closes it with outcome `taken_over` and starts a normal session from that turn |
| Starting another game mid-game / quitting the app | The open session is closed as `abandoned` / `quit` (best effort; otherwise the reader's 30-minute idle rule ends it) |

The summary uses the contract's GTNW keys (scenario, country, difficulty, turn length, dates, turns, won, victory type,
reason, scores, casualties, strikes, wars, covert ops, DEFCON, radiation, impeachment, terms, popularity start/peak/end,
congressional and war support, polls ≤ 60, strikes ≤ 60, fronts, aid, budget, ticker ≤ 60, war log ≤ 40) and is
kept under 64 KB. It all goes through the same offline-first queue: logging never blocks a turn, waits while the DB
is down, and a row the DB rejects (or a missing `play` grant) is dropped instead of holding up saves. Without a
Games DB (tests, `LOCAL`), nothing is queued.

---

## Testing

The suite has **1366 tests and 0 failures**, covering all seven required categories. No test touches the network, the
real `UserDefaults`, or real saves. Counts are by each test's main category; five tests from before 3.13 are not in
the tally.

| Category | Tests | What it covers |
|----------|------:|----------------|
| **Unit** | 302 | Countries, GameState, DEFCON, eras and calendars, scoring and victory, Codable, brains and move parsing, popularity, budget and aid, combat and sizing, the era weapons catalog, resources and income, extraction and levies, rivalry and claim rates by era, peace targets, commentary templates and cleaning, Hall of Infamy rules, dirty-tactic era windows, legal status by treaty, discovery and tribunal odds, the incendiary eras and what can be hidden, the starvation windows and the 1906 food laws, the civilian-tactic eras and the maximum extraction rate, the deception eras, the sea eras and the treaties the United States never joined, the record of the age; AI options (NovaAIKit): GTNW's configuration and Keychain names, legacy settings migration, brain routing to a pinned kit engine, the reply validator, the built-in terminal advice; Watch AI vs AI: the seat's brain in each mode, the watch matchup; model vs model: the one validator, the seeded gameplay RNG across save and load, the character table's layers and clamps, the chat gate, kit brains saved and named; 3.27.1: the target resolver (RUS is the Soviet Union, never Cyprus; no substring matches); 3.28.1: the unclaimed list's order and flash captions; 3.28.0: DEFCON named only from 1959, served-out endings, island eras and labels, leaked model reasoning rejected; 3.29.0: Factbook land points by era, faith founding years and names (Wicca never before 1954, Cuba can turn Latter-day Saint), reach rules (Afghanistan never reaches Paraguay; France and Germany share a border), brief parsing; 3.30.0: base rates load and fall back, the prompt line; 3.31.0: discovery by era and repeat, vector trade-offs, legal periods, the pandemic record and responses by era; 3.32.0: casus-belli eras and weights, the three estimates against the numbers they are made from, biases distorting in the directions they state, done-test kinds, intelligence sources and their blind spots, dispatch darkness before the telegraph, the record's initiator share, stakes and per-nation shelves, settlement arithmetic, doctrine memory and staleness, the one-sitting catalogue; 3.33 (unreleased): one seed, one starting board; the turn-scale rounding and `gameRoll` drawing from the game; the golden RNG vectors and the documented state keys; one log category per area; default shortcuts and what a binding carries; VoiceOver words for nations and relations, Reduce Motion dropping animations; the README test count matches the suite; 3.34 (unreleased): the command parser's phrasings, force words and questions, input caps, the model reply's validation and schema, the order whitelist, ⌘K, names by year (1850 Madagascar is the Merina Kingdom; the French Republic, the Brits, Paris); 3.35: the chief of staff's tool schemas, the grounding guard, transcript persistence; WOPR link (unreleased): link parsing and sanitizing, the Situation Room tally line, a new game recording its start |
| **Functional** | 238 | Game lifecycle, war and treaties, surrender terms, fleets, claims and colonies, occupation and statehood, territory money, the era's wars breaking out, the race for land, era names and foundings, absorptions and restorations, each peace victory, Nova's lines and the Records screen, an early war-gas programme and what it delivers, covert versus open, burning towns, the scale a President orders, flamethrowers on a front, a starvation stance that bites and lapses, the embalmed-beef bargain, camps ending an insurgency, removal, internment and its redress, a pretext Congress accepts until it is exposed, counterfeiting, enemy uniforms, press gangs and hired regiments on top of the cap, the submarine and firebombing stances, the record firing on its real dates, abolition on the record; AI options: the game fully playable with AI off, the switch persisting, Ollama and gateway URLs reaching every caller, a saved key making OpenRouter selectable, Test Connection, every AI feature working with AI off and with every backend down; Watch AI vs AI: turns run, pause, resume and take the seat with AI off, game over back to the start screen, the seat answering its desk; model vs model: at most 16 brains think a turn, at most 4 change course, staggered weekly thinking on day turns; 3.27.1: LAUNCH_NUKE on RUS in 1961 hits the Soviet Union, Watch mode cues the game audio and the crisis alert; 3.28.2: the record's own colonies are the player's territories; 3.28.1: the unclaimed list in 1800 and 2027; 3.28.0: a term-limited end is a victory (session 7a806b5e), an empty island planted, kept and developed, the war card's war on either side, crisis cards speak for the player's nation (no evacuating Americans as France); 3.29.0: a claim campaign planting flags, renames in the Names tab and the news, a theocracy of any faith, the empire victories; 3.30.0: attrition follows the era's base rates, open-record wars join the rivalries; 3.31.0: the agents ladder and fading effects, pandemics on their dates and mid-pandemic starts, responses trading deaths for output; 3.32.0: a deliberation recorded and legible, a cautious government stepping back, a stated reason costing or buying standing, the President stating his own reason, reports that go stale, an attack on stale intelligence counted, the fog panel saying the absence, an order that comes back unknown and arrives later, a habit tilting the cabinet in words, a sitting that ends on time; 3.33: different seeds play different games; the golden export writes a manifest and one file per game; a log note reaching the unified log under its subsystem and category; remapping persists across relaunch, reset and reset all; every nation on the map readable in 1789, 1962 and 2025, the player first; 3.34: the 1850 Madagascar command asks then plans, everything but the nukes committed, two confirmations for a nuclear order, edit, cancel and history, questions answered without changing the game, unclaimed land claimed, ambiguous names asked, spectators get answers only; 3.35: a chief-of-staff plan executes to the same game as the same orders replayed |
| **Security** | 142 | Input bounds, state integrity, hostile LLM output and replies, the loopback API, Games DB TLS and payload caps, the unscaled-font source guard, only-your-own-land rules, no anachronistic nation in any event generator, test hosts never writing real defaults or play rows, a dirty tactic aimed only where it can be, no anachronistic fire, no player action for slavery or genocide, computer-run powers kept to their era; AI options: OpenRouter brains send their Keychain key and nothing without one, no key over http, no key to local or gateway brains, Keychain items `com.jkoch.gtnw.*` (in-memory store under test), legacy key migration, no keys in defaults or the environment, AI off sends nothing, the shared AI hermetic under tests, no old AI client left in the sources; Watch AI vs AI: a watch game to game over is recorded only as player "AI vs AI" with the spectator flag and matchup, never in the leaderboard, history, a slot or the Hall of Infamy; the player field's bounds; model vs model: no key or Allow Nova off sends nothing, model replies in the record bounded and hashed; 3.27.1: no self, destroyed or junk targets, no engine sound outside Watch mode, silent under XCTest; 3.28.2: no colony deal with yourself, no expedition beyond the free troops; 3.28.0: no building on others' land, twice or on credit, no war plan against yourself; 3.29.0: a hostile world brief sanitized, attacks only where reachable (no landlocked blockade), campaign input checked; 3.30.0: only UCDP and curated records and aggregates ship, no COW file in the app; 3.31.0: no substance, organism or method in any new text, no player order for chemical attacks on civilians, bounded card choices; 3.32.0: the war record bounded and its inputs checked, every new string inside the content rules, no chronicle written from a test host, one-sitting and dispatch input checked, the intelligence record bounded over forty turns; 3.33: no unseeded randomness in the gameplay sources (source scan; cosmetic lines marked); the golden exporter refuses a relative path and lives only in the tests; no `print` outside command-line output, failures logged private; bad, reserved and duplicate shortcuts refused, test hosts never write real defaults; every −/+ button labelled, every endless animation behind Reduce Motion; only the standard docs and no patch scripts at the repository root; 3.34: the model cannot order anything off the list, off-list and malformed orders never run, input capped and AI off sends nothing, recorded orders carry no free text, every command-box string inside the content rules and naming no host; 3.35: prompt injection, off-whitelist and prohibited orders, the content filter failing closed, no host names shown, the 600-character cap |
| **Integration** | 110 | Engine to brain to HTTP to state; Games DB end to end with an in-memory remote; play history events; 200-turn simulations from 1789, 1850, 1913, 1950 and 2025 on every difficulty (Nightmare busiest); AI territories paying and revolting; crises when an ally is threatened; the live commentary backend; a defoliant bill twenty years on, a secret programme that leaks, a treaty-banned burning before a tribunal, mines that keep killing, computer-run powers using the era's tactics; AI options: engine to OpenRouter brain to state, keyless brains offline, sanitised manager output, an empty reply failing over, the Nova Gateway route, a refused server falling back without retries; Watch AI vs AI: the seat's move through the brain pipeline into state; taking the seat ends the watch session as taken_over and starts his; model vs model: the US on one backend and Russia on another, recorded with matchup, seed, fallbacks and every reply; 3.27.1: a 1961 watch game, the US model nukes RUS through the brain pipeline and it lands on the Soviet Union; 3.28.2: another power's territory seized, bought or freed; 3.28.0: islands change hands with an annexed owner, the AI claims an island, island projects survive a save; 3.29.0: Russia–Ukraine still fighting after 24 months in 16+ of 20 seeds, a great power beating a micro-state quickly, the brief applied and injected, price wars, auctions and lost offers, land paying into income; 3.30.0: the move request carries the base rate, Russia–Ukraine still lasts under the calibration; 3.31.0: a pathogen crossing borders and its exposure, containment failure, rivals acting against the player, Halabja, Tokyo and the chemical-threat cards; 3.32.0: a war abandoned at its declared ceiling instead of grinding on, a rival attacking with a record, scripted wars never deliberated away, reparations paid and caps enforced and a treaty torn up, a victory settlement writing terms, a debrief built from the record, a chronicle quoting it verbatim; 3.33: two games from one seed with the same scripted orders identical after every turn in 1789, 1913, 1962 and 2025; the GTNW Lite golden export (runs only when `GTNW_EXPORT_GOLDEN` is set); 3.34: typed orders through the engine recorded as orders not text, the model path to Ollama only (thinking off, schema output), same seed and same commands give the same war and replaying the recorded orders reproduces it in 1850 and 2025; 3.35: the chat loop with a scripted model (tools, plans, follow-ups, re-ask, clarify), no network; 3.35.0: a ceasefire in a war started this turn, and every command-box verb listed and proposable through the chat tools; WOPR link (unreleased): only results after the campaign start count, each once, two a turn oldest first, win/loss/draw effects (DEFCON already 5), the injected provider |
| **Performance** | 67 | Turn throughput, save/load, bounded logs and queues, unclaimed-land and peace-panel maths, the yearly era sync, and a full Nightmare end-turn in 2025 and in 1789 under one second with the whole 3.17 series in the loop (profiled at about 0.25 s and 0.02 s in Debug); AI options: an AI-off turn with thirty model brains makes no calls, bounded probe and request timeouts, a cheap sanitiser; Watch AI vs AI: ten spectated turns; model vs model: the validator and the gameplay RNG; 3.27.1: 20,000 target lookups, a bounded Max-speed cue burst; 3.28.0: island status lookups; 3.29.0: reach checks and the ledger with land yields; 3.30.0: base-rate lookups; 3.31.0: a world-wide pandemic turn; 3.32.0: deliberation, the done-test sweep, intelligence collection, chronicle generation; 3.34: 300 commands parsed and planned, 3,000 name lookups; 3.35: a chat turn's own overhead |
| **Retry** | 112 | `RetryPolicy` and `Retry.run`; model brains (through NovaAIKit: 408, 429 and 5xx retried, three tries) and Games DB sync retry; every new save field decodes from older saves; a failed commentary backend leaves the template line; AI options: Auto fails over after bounded retries, an explicit backend never switches, a missing key or 401 fails fast, a 429 is retried; Watch AI vs AI: a silent seat brain falls back and the game goes on; model vs model: an invalid move re-asked twice with the reason then the built-in AI, a corrected re-ask stands; 3.27.1: an unresolved target re-asked and the corrected RUS stands, a missing pack sound never stops the game; 3.28.2: a failed order costs no action; 3.28.0: declaring the same war twice makes one war; 3.29.0: pre-3.29 saves load, campaigns skip taken lands, unanswered bids close; 3.30.0: base-rate files with extra or null fields still decode; 3.31.0: pre-3.31 saves and cards load, repeated responses are harmless; 3.32.0: pre-3.32 saves load, one war one reason one test, one peace per war, terms and habits round-trip; 3.33: the RNG state survives a save and load; corrupt or conflicting saved shortcuts fall back to defaults; 3.34: a bad model reply re-asked once and the corrected one stands, Ollama down says so while the parser keeps working, pre-3.34 saves load, a stale plan re-checked at execute; 3.35: chat with the backend down, slow, garbled tool calls, a model without tools or missing; 3.35.0: the chat model warmed once in the background with a fallback, a timed-out reply retried once on the fallback, and a message sent while warming waits; WOPR link (unreleased): applied ids and start date survive a save; older saves load with none |
| **Frame** | 76 | The real app as test host, offscreen renders in both skins, launch smoke; at 2× nothing truncates; a click sweep over every map outline in 1789, 1850, 1913, 1950 and 2025 (and around the new nations' dates) on the map and card grid; snapshots for each release in `Screenshots/<version>/`; AI options: Settings → AI, the status line and AI menu, the brains panel with and without a key; Watch AI vs AI: the SPECTATING bar in both skins; the brains panel with a backend + model brain; 3.27.1: the 1961 watch bar in both skins; 3.28.0: map flashes and island dots in both skins; 3.28.1: the UNCLAIMED sheet; 3.29.0: the Records tabs, land market and campaign list, map names and the WORLD BRIEF line; 3.30.0: Records in a 1798 game; 3.31.0: the dossier with an outbreak and covert orders in both skins; 3.32.0: the WAR, FOG and LEGENDS panels, the one-sitting list and the end screen's debrief in both skins; Settings → Keys renders; the labelled map and ticker render with and without Reduce Motion; 3.33.1: the game-over sheet opens at least 820 pt wide; 3.34: the command box in every phase in both skins at 1× and 2× with and without Reduce Motion, the card and its buttons fitting at 2×, the prompt bar in the Situation Room; 3.35: the chief of staff in both skins at 2× |

Test runs are silent and stay off the desktop (3.12.1): the app mutes every audio path when `GTNW_MUTE=1`, when
launched with `-GTNWMute YES`, or whenever it is an XCTest host, and under XCTest it never activates or shows a
window. The scheme's test action sets `GTNW_MUTE=1`.

```bash
TEST_RUNNER_GTNW_MUTE=1 xcodebuild -project GTNW.xcodeproj -scheme GTNW_macOS -destination 'platform=macOS' test
tools/launch_smoke.sh /Applications/GTNW.app
```

---

## War data sources

The historical war base rates and open records (3.30.0) come from `Documentation/wars/` (details in
[SOURCES.md](Documentation/wars/SOURCES.md)):

- **Correlates of War** (COW): the source of the aggregate base rates in `base_rates.json`. COW's terms forbid
  redistributing its datasets, so no COW record is committed or bundled; only statistics computed from it.
- **UCDP** (Uppsala Conflict Data Program), licensed **CC BY 4.0**: the per-war records in `open_wars.json`, with
  attribution in the file.
- A hand-curated 1789–1815 list with references in each record.

- Sarkees, Meredith Reid and Frank Wayman (2010). *Resort to War: 1816–2007*. Washington DC: CQ Press. (COW inter-state, extra-state and non-state war data, v4.0.)
- Dixon, Jeffrey and Meredith Reid Sarkees (2016). *A Guide to Intra-state Wars: An Examination of Civil, Regional, and Intercommunal Wars, 1816–2014*. Thousand Oaks, CA: CQ Press. (COW intra-state war data, v5.1.)
- Correlates of War Project. 2025. "State System Membership, v2024." Online, https://correlatesofwar.org
- Singer, J. David, Stuart Bremer, and John Stuckey (1972). "Capability Distribution, Uncertainty, and Major Power War, 1820–1965." In Bruce Russett (ed.), *Peace, War, and Numbers*. Beverly Hills: Sage, 19–48. Singer, J. David (1988). "Reconstructing the Correlates of War Dataset on Material Capabilities of States, 1816–1985." *International Interactions* 14: 115–32. (NMC, version 7.0.)
- Gleditsch, Nils Petter, Peter Wallensteen, Mikael Eriksson, Margareta Sollenberg and Håvard Strand (2002). "Armed Conflict 1946–2001: A New Dataset." *Journal of Peace Research* 39(5). Davies, Shawn, Therése Pettersson and Magnus Öberg (2026). "Organized violence 1989–2025, and violent political protests." *Journal of Peace Research*. https://doi.org/10.1093/jopres/xjag046 (UCDP/PRIO ACD 26.1 and UCDP BRD 26.1.)
- Kreutz, Joakim (2010). "How and When Armed Conflicts End: Introducing the UCDP Conflict Termination Dataset." *Journal of Peace Research* 47(2). (UCDP CTD v4-2024.)
- 1789–1815: Clodfelter, Micheal (2017). *Warfare and Armed Conflicts: A Statistical Encyclopedia of Casualty and Other Figures, 1492–2015*, 4th ed. Jefferson, NC: McFarland; Wikipedia, "List of wars: 1700–1799" and "List of wars: 1800–1849" (https://en.wikipedia.org/wiki/List_of_wars:_1700%E2%80%931799, https://en.wikipedia.org/wiki/List_of_wars:_1800%E2%80%931849) as pointers, and the per-war Wikipedia articles named in each record's `ref`. See "Curated 1789–1815" below for how far these were checked.

---

## Privacy and security

- Core gameplay works with no internet connection. Saves sync to the Games DB on the LAN when it can be reached and
  stay local otherwise.
- There is no telemetry or tracking.
- API keys and DB passwords are stored only in the Keychain, never in `UserDefaults`, files or logs. AI keys are
  sent only over https, only to the backend they belong to; with no key nothing is sent to OpenRouter or OpenAI.
- With **Use AI** off no game data leaves the Mac for AI. Prompts carry game facts only, never anything about you.
- The HTTP API listens on loopback only.
- Postgres connections use TLS `verify-full` against a pinned CA.

---

## Version history

| Version | Date | Highlights |
|---------|------|------------|
| 3.40.0 | Dec 2026 | Whose war: the fallout gauge, an after-action report on the end screen, mediation between two other nations, a chief of staff who warns you unasked and no longer keeps you waiting for a loading model |
| 3.30.0 | Nov 2026 | The historical record of war: base rates calibrate war length and ceasefires, AI brains see the era's base rate, open-record wars join the era's rivalries |
| 3.31.0 | Nov 2026 | Covert programmes and plagues: the behavioural-agents programme, engineered pathogens, real pandemics on their dates, chemical terrorism and state chemical attacks on civilians |
| 3.32.0 | Nov 2026 | Why they went: visible, fallible pre-war reasoning with a casus belli and a stated done-test; intelligence with an age and a reach; the peace modelled as carefully as the campaign; one-sitting crises, doctrines that betray you, and a chronicle that writes itself |
| 3.29.0 | Nov 2026 | Land that pays; Manifest Destiny, The Sun Never Sets and Every Rock; claim campaigns; your names on the map; a land market; theocracies of any faith; attacks only where reachable; the real-world brief; wars of attrition |
| 3.28.2 | Nov 2026 | Other powers' territories can be seized, bought or freed; the player's own colonies are territories; smaller lands drawn and clicked on top; failed orders cost no action; SEIZE says why it's disabled |
| 3.28.1 | Nov 2026 | Flash captions say what each blinking country is doing; the UNCLAIMED list of every land no government holds this year; release binaries ad-hoc signed again |
| 3.28.0 | Nov 2026 | Small islands as lands of their own (claim, seize, develop; empty ones never revolt; they follow their owner); the map flashes both sides of every action between states (red hostile, green friendly) and the land a disaster hits (orange); the war card offers war on either side with a full plan (troops to the front, blockade, allies); no DEFCON before 1959 (the ALERT level); finishing your terms is a victory, not a defeat; Nova's leaked model reasoning kept off the ticker; crisis cards speak for whichever nation you play |
| 3.27.1 | Nov 2026 | Fixes: a model's nuke on `RUS` hit Cyprus in 1961 (substring match in the target resolver; one shared resolver by id, code, name, alias, then a unique word prefix); Watch AI vs AI now plays the game's sounds (launches, detonations, wars, threats, crisis alerts, the turn tick) |
| 3.27.0 | Nov 2026 | Model vs model: any NovaAIKit 1.1.0 backend + model per nation, one validator for every brain with up to 2 re-asks before the built-in AI plays; id Software ideas: model replies recorded as events, a seeded gameplay RNG (`rng_seed`), nation characters as data, staggered and capped model thinking, gated diplomatic chatter |
| 3.26.0 | Nov 2026 | Watch games are recorded (WATCH-CONTRACT v2): player `AI vs AI`, `summary.spectator`, `matchup` and `fallbacks`, so Nova can journal them; taking the seat ends the watch session as `taken_over`; still never in the leaderboard, game history, Hall of Infamy or autosave |
| 3.25.0 | Nov 2026 | Watch AI vs AI: a spectator mode on the new-game screen where the computer plays your seat with the per-country brains (rule-based with AI off) and the turns run themselves, with a SPECTATING bar, speed control, pause / resume and take-the-seat; spectated games never reach play history, results, records or autosave |
| 3.24.0 | Nov 2026 | AI on NovaAIKit 1.0: the kit's settings screen and status indicator, Auto failover with a 60 s health skip, re-ask on a rejected reply, MLX over `mlx_lm.server`; brains, commentary and the WOPR terminal keep their prompts, validators and fallbacks; old settings and keys migrate once; GTNW's own AI client, key store and the python MLX/Ollama clients removed |
| 3.23.0 | Nov 2026 | AI options: a global Use AI switch, the shared backend ids with Nova Gateway and OpenRouter, Auto failover, editable Ollama and gateway URLs, Keychain key fields (OpenRouter brains finally send their key, https only), status and Test Connection, sanitised replies; the never-working Google/Azure/AWS/IBM backends and dead AI code removed |
| 3.22.1 | Nov 2026 | The public edition: `tools/make_public_dmg.sh` builds a Developer ID–signed, notarized DMG of the full game with no Games DB, no core3 hand-off, no bundled Games DB CA and no Nova banner, for giving GTNW to anyone |
| 3.22.0 | Nov 2026 | The roast log: every presidential order is logged with what the cabinet said and whether you overruled them, plus every crisis call (and the options you passed over), election and midterm results, big approval / DEFCON / impeachment / Congress swings, session tallies and a game-over post-mortem, so Nova's column can tell the whole story. A Situation Room banner says when this Mac's games can't reach Nova |
| 3.21.1 | Nov 2026 | Calmer desk: world emergencies cut from about ten a year to about four (one a turn at most, news-only when two decisions are already waiting); at most two war/change-of-power cards a turn |
| 3.21.0 | Nov 2026 | The whole election cycle: decision to run, caucus/primaries/conventions by era, challengers, running mates, debates, October surprises, the Electoral College, House contingent elections, contested counts, midterms, lame ducks and the 22nd Amendment |
| 3.20.0 | Nov 2026 | World watch: every new war and change of power is a decision; 75 kinds of world emergency with real responses; a crisis queue; epigraphs from sacred texts, science fiction and military doctrine |
| 3.19.0 | Nov 2026 | Period portraits for all 180 historical cabinet members in an SVGA style; six techno-thriller scenarios scored on objectives |
| 3.17.6 | Oct 2026 | Dirty tactics, part seven: computer-run powers use the same catalog, and the record of the age — twenty-seven dated entries for what other powers did, and for abolition |
| 3.17.5 | Oct 2026 | Dirty tactics, part six: the sea and what is left on the ground — press gangs, unrestricted submarine warfare, hired foreign regiments whose sovereign can recall them, mines that keep killing, and a firebombing stance |
| 3.17.4 | Oct 2026 | Dirty tactics, part five: deception — a manufactured pretext Congress accepts, yellow journalism, enemy uniforms, counterfeiting, and the opium trade as state policy |
| 3.17.3 | Oct 2026 | Dirty tactics, part four: civilians and land — reconcentration camps, forced removal, internment with its 1988 redress, a maximum-extraction quota, and coercive interrogation |
| 3.17.2 | Oct 2026 | Dirty tactics, part three: hunger as a weapon — scorched earth, a starvation stance on a blockade, the buffalo slaughter, requisitioned harvests, and the embalmed-beef contracts |
| 3.17.1 | Oct 2026 | Dirty tactics, part two: fire by era — heated shot, Congreve rockets, incendiary shells and arson, burning towns, flamethrowers, napalm and white phosphorus |
| 3.17.0 | Oct 2026 | Dirty tactics, part one: the frame (era windows, legal status by treaty, open or covert, discovery, tribunals) and the early chemical and biological group |
| 3.16.2 | Oct 2026 | Historical absorptions (Korea 1910, the Baltics 1940, the Anschluss, the partitions of Poland) with restorations, or a crisis when the target is your ally; a README for the whole 3.x series |
| 3.16.1 | Oct 2026 | Nations founded mid-game on their real dates (or an independence movement where the land was taken); Nova comments on the AI phase too |
| 3.16.0 | Oct 2026 | Peace victories: treaty network, alliance leadership, economic dominance, Nobel moments, with a Paths to Peace panel and peace scoring |
| 3.15.0 | Oct 2026 | Nova's live commentary, the Hall of Infamy (Records screen), nations that rename and change government on their real dates |
| 3.14.1 | Oct 2026 | Independent Africa (Ethiopia, Liberia, Madagascar; Ashanti, Sokoto, Zanzibar), the Balkan states from their real dates, AI territories that pay and revolt |
| 3.14.0 | Oct 2026 | A living world in every era (scaled by difficulty), era-true nations in every event, every land selectable on the map and card grid, militia calls in the 1790s |
| 3.13.2 | Oct 2026 | Levy cooldown is exactly six months; well-run new territories recover to 60 stability in their first year |
| 3.13.1 | Oct 2026 | Territory money: cash into your funds every turn, extraction rates, levies, a Resources panel that says what's holding each land back |
| 3.13.0 | Oct 2026 | Takeable land on every continent: colonies to seize, buy or free, peoples' land to take at a cost, historical U.S. purchases |
| 3.12.2 | Oct 2026 | Evolving cabinets that follow history until you diverge; the Gulf War 1990 scenario; Cuba scorecard adds the quarantine and DEFCON 2 |
| 3.12.1 | Oct 2026 | Mute switch: silent, hidden test runs (GTNW_MUTE, -GTNWMute YES, XCTest host) |
| 3.12.0 | Oct 2026 | Allied coalitions that share the blame; Pearl Harbor, Berlin 1948, Korea 1950 and 9/11 scenarios with history scorecards |
| 3.11.0 | Oct 2026 | Play as any nation of the era with its real cabinet; leaders fall by no-confidence, coup, revolution or party congress; the AI runs the U.S. |
| 3.10.0 | Oct 2026 | Antarctica can be claimed (treaty rules by date, its own map shape); group actions on many nations at once |
| 3.9.0 | Oct 2026 | Govern territories (garrison, insurgency, elections) up to statehood; finite era manpower with drafts and mobilization; the AI sizes its attacks |
| 3.8.0 | Oct 2026 | Congress by chamber, war votes, the War Powers clock, a Senate trial for impeachment, and cabinet warnings before major actions |
| 3.7.0 | Oct 2026 | "No fair!" fixed: territories yield era-accurate resources and score, expansion politics by era and pace, visible impeachment risk with warnings |
| 3.6.0 | Oct 2026 | Era weapons catalog: every U.S. attack option by year, with legal status; chemical and biological weapons priced by treaty, restart-only once destroyed |
| 3.5.0 | Oct 2026 | Naval operations: order named fleets of the era (Fifth Fleet, Great White Fleet, Asiatic Squadron…) on shows of force, blockades, strikes and amphibious landings, with transit, engagements and map markers |
| 3.4.0 | Oct 2026 | Size your offensives: troops, aircraft and warheads with Probe / Standard / Overwhelming presets that change odds, losses, world reaction and escalation |
| 3.3.0 | Oct 2026 | Unclaimed lands: claim land no country held in your era (e.g. 1800s Africa) and name it; rename any U.S. territory |
| 3.2.0 | Oct 2026 | Terms of surrender: annex a vanquished country as a U.S. territory (shown on the map) or choose its new government |
| 3.1.3 | Oct 2026 | Fix: no more End Turn crash when a random crisis has no eligible country left late in a game |
| 3.1.2 | Oct 2026 | Play history: every sitting logged to the shared `play` schema for Nova's game reporter |
| 3.1.1 | Oct 2026 | Text size setting (2× default on macOS), every font scaled, crisp scaled controls, layout fixes, zero Release warnings |
| 3.1.0 | Oct 2026 | Games DB: saves, leaderboard, history, scenario progress and achievements in Postgres, offline-first |
| 3.0.0 | Oct 2026 | Situation Room, calendar turns, bordered map, advisors' advice, elections, budget, aid, War Room, scenarios, Retro EGA skin |
| 2.0.0 | May 2026 | Multiplayer API, Nova email game hosting |
| 1.9.0 | May 2026 | XCTest suite, warning fixes |
| 1.8.x | Mar 2026 | Nuclear arsenal accuracy, non-NATO alliances, CIA Factbook |
| 1.6.x | Mar 2026 | All 47 presidents, 195 countries, cabinets, NATO / Warsaw Pact |
| 1.5.1 | Feb 2026 | Desktop widget |
| 1.3.0 | Jan 2026 | Voice-acted leaders, propaganda, Living Room, predictive AI |
| 1.0.0 | 2025 | First release |

See [CHANGELOG.md](CHANGELOG.md) for details.

---

## Content advisory

GTNW simulates nuclear war, political violence, covert operations and historical atrocities, aiming for historical
accuracy. It shows consequences and does not glorify war. It is meant for ages 17 and up and works as a teaching tool
for U.S. history and political science.

---

## License and credits

MIT License, Copyright (c) 2025-2026 Jordan Koch. See [LICENSE](LICENSE).

- **Cabinet portraits:** public-domain and CC0 photographs and paintings from Wikimedia Commons (mostly official U.S.
  government portraits), re-rendered by `tools/cabinet_portraits`. Per-image credits:
  [Documentation/PORTRAIT_CREDITS.md](Documentation/PORTRAIT_CREDITS.md).
- **Epigraphs:** public-domain scripture translations (KJV, JPS 1917, Rodwell 1861, Legge 1891, Müller 1881),
  verbatim lines from public-domain U.S. military publications, and short quotations from works of science fiction
  and public figures, each attributed in place. List: [Documentation/QUOTATION_SOURCES.md](Documentation/QUOTATION_SOURCES.md).
- **Map outlines:** [Natural Earth](https://www.naturalearthdata.com) 1:50m Admin 0 (public domain), simplified by
  `tools/natural_earth_to_gtnw.py`.
- **States and provinces:** [Natural Earth](https://www.naturalearthdata.com) 1:10m Admin 1 States and Provinces and
  Populated Places (public domain), simplified by `tools/natural_earth_admin1_to_gtnw.py`. U.S. admission dates,
  territories and electors per election: the official electoral returns (National Archives).
- ***Shadow President*** (D.C. True, 1993) inspired the Situation Room's mechanics. None of its art, sound, text or
  data is in this repository.
- **Voice cloning:** F5-TTS. **Local AI:** Ollama and MLX.
- **Inspired by** *WarGames* (1983), *Civilization* and *DEFCON*.

Written by Jordan Koch ([kochj23](https://github.com/kochj23)).

| More apps | |
|-----|-----|
| [MLXCode](https://github.com/kochj23/MLXCode) | Local AI coding assistant for Apple Silicon |
| [NMAPScanner](https://github.com/kochj23/NMAPScanner) | Network security scanner with AI threat detection |
| [RsyncGUI](https://github.com/kochj23/RsyncGUI) | Rsync front end for macOS |
| [Blompie](https://github.com/kochj23/Blompie) | AI-powered text adventure engine |

*"The only winning move is not to play... but you are going to play anyway."* (WOPR, *WarGames*, 1983)

> Disclaimer: This is a personal project created on the author's own time. It is not affiliated with, endorsed by, or
> representative of any employer.
