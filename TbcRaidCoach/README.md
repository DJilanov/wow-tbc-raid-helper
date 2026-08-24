# DJ TBC Raid Assistant

Personal raid-coaching addon for WoW Anniversary TBC, covering Phase 1 through Phase 5 raids from Karazhan through Sunwell Plateau.

## Load

This folder is a normal WoW addon folder. The development copy is intended to be linked or copied to:

```text
/Applications/World of Warcraft/_anniversary_/Interface/AddOns/TbcRaidCoach
```

Restart the game or run `/reload`, then enable `DJ TBC Raid Assistant` on the character selection addon screen.

For one-command local testing, run:

```sh
./build.sh
```

By default it installs to:

```text
/Applications/World of Warcraft/_anniversary_/Interface/AddOns/TbcRaidCoach
```

To use another WoW install, set `WOW_ADDONS_DIR`:

```sh
WOW_ADDONS_DIR="/path/to/Interface/AddOns" ./build.sh
```

To create a distributable zip:

```sh
./release.sh
```

## Commands

```text
/coach
/trc
```

Opening `/coach` restores the last page when one exists; otherwise it starts on the simplified Today surface. Inside a supported raid, Today is scoped to the current instance, boss, roster, loot queue, warnings, and live alerts; outside raids it shows planning, latest history, and search entry points without pretending the last raid is live. The header is now four product areas: Today, Raids, Guild, and More. Raids is the visual TBC atlas and boss encyclopedia. Guild is the raid-history and raider-management workspace with Dashboard, Raids, Players, Loot, and Reports; old Intel/Council/Wishlist/Warnings/Attendance routes still work as deep links. More holds settings, maintenance, diagnostics, imports, exports, pinned/recent routes, and advanced tools. Raid Lead remains a live command deck, but it is reached from Today or More instead of being a permanent top-level tab. Hover the `?` icons on boxes for usage context, and use Search for raid, boss, player, item, report, and deep-tool lookup.

Useful commands:

```text
/coach guide mother
/coach role ranged
/coach erole Decurser
/coach position Left spread
/coach level new
/coach dbm coach
/coach guide vashj
/coach guide kael
/coach test mother fatal
/coach test archimonde airburst
/coach test lurker spout
/coach test kael pyro
/coach ghost
/coach study ssc
/coach study tk
/coach study bt
/coach setup
/coach panic
/coach prep
/coach wipe
/coach progress
/coach keys
/coach assignboard
/coach strategy
/coach settings
/coach validate
/coach selftest
/coach audit
/coach review
/coach palette loot
/coach live
/coach memory
/coach raids
/coach attendance
/coach intel
/coach council
/coach warnings
/coach wishlist
/coach profile Playername
/coach tag Playername toxic Ninja looted DST
/coach toxic Playername Left after invite
/coach wish Playername 28830 Dragonspine Trophy soft reserve
/coach unwish Playername 28830
/coach preset save rogue_bis Playername
/coach preset apply rogue_bis Otherplayer
/coach enhance enchant 2673 Mongoose
/coach raidexport csv
/coach backup print
/coach backup import TRCB1...
/coach raidnote Clean night, improve Kael weapon pickup
/coach lootimport 12
/coach loot 28830
/coach plan kael
/coach transitions illidan
/coach record on
/coach autopilot ssc
/coach rosterhealth
/coach callouts kael
/coach healers
/coach healers add Playername
/coach healers alerts off
/coach cache
/coach cache sync
/coach pullautopsy vashj
/coach lootdrama 28830
/coach autoloot on
/coach autoloot reviewed
/coach gearchanges Playername
/coach strategyversions save tk
/coach raidplanner bt
/coach officerrecap
/coach datafixqueue ssc
/coach timelinereplay
/coach record open
/coach record status
/coach coverage kael
/coach job illidan
/coach damage vashj
/coach model zoom +
/coach model open
/coach quality
/coach compare ssc tk
/coach personalprep
/coach timeline kael
/coach pullreplay kael
/coach assignsuggest kael
/coach timers kael
/coach raidtimer 20 Stack reset
/coach pulltimer 10
/coach break 5 Bio
/coach timeroption kael pyro off
/coach rolepack healer kael
/coach timersync
/coach timerfactory kael
/coach bossmodscore kael
/coach timerreplay kael
/coach radar vashj
/coach miniframes kael
/coach noiseauto refresh kael
/coach migratebigwigs kael
/coach perfection kael
/coach tears
/coach tears failed
/coach tears status
/coach calibrate archimonde 3.8
/coach validationmode kael
/coach officerdashboard kael
/coach smarttodo kael
/coach raidcompleteness ssc
/coach officerpackv2 tk
/coach trustv2 Playername
/coach raidtimeline
/coach rosterchurn
/coach wishlistconflicts ssc
/coach autorecap
/coach confidencegate kael
/coach gates off
/coach annotate boss kael Need extra weapon pickup check
/coach navhub
/coach lootdesk ssc
/coach rosterhub Playername
/coach reviewhub
/coach pullprep kael
/coach dataqa ssc
/coach routesmoke run
/coach importpreview TRCOP2...
/coach datasize safe
/coach raidlock on
/coach gargulcorrelation import
/coach bench ssc
/coach strategyhistory kael
/coach absences
/coach wishlistaging
/coach wishconfirm Playername 28830
/coach evidencev2 kael
/coach changelog
/coach cmdfav 1 tools.officerdashboard
/coach cmdfav 1
/coach commandqueue ssc
/coach itemadoption Playername
/coach timeraudit kael
/coach pullready save kael Weapons assigned, ranged spread confirmed
/coach lootreceipt 28830 Awarded for top wishlist priority and attendance
/coach reliabilitytrend Playername
/coach farmdrift tk
/coach raidpace
/coach notetemplate player Playername late
/coach sessioncompare
/coach assignmentquality kael
/coach raidhealth ssc
/coach enhancements Playername
/coach resolvequeue <queue-key> resolved
/coach assignv2 kael
/coach atlasv2 ssc tokens
/coach playerfilters Playername ssc 60
/coach reviewinbox
/coach decisions
/coach progressionready kael
/coach datafreshness
/coach rolesheet kael healer
/coach exportvariants
/coach svguard safe
/coach bossdatascore ssc
/coach bisintel Playername ssc
/coach lootcouncilv2 28830
/coach timelinev2
/coach riskradar
/coach ack kael Playername accepted Weapons assigned
/coach phasechecklist kael
/coach rolesheetv2 kael healer
/coach repairinbox ssc
/coach syncv3 tk
/coach compactmode on
/coach demoharness smoke
/coach homemode raidlead
/coach pullbroadcast send
/coach reality kael
/coach syncprivacy officer tk
/coach watchdog smoke
/coach fixfirst ssc
/coach personalcoach Playername kael
/coach tradesafety 28830
/coach voicescript send
/coach demotour start
/coach qadashboard run
/coach regression kael
/coach autofix refresh ssc
/coach whiteboard kael stage_1 Playername Weapons pickup
/coach raidnightmode on ssc
/coach syncdiff TRCOP3...
/coach wishtemplate warrior_prot Playername ssc
/coach lootdrama2 28830
/coach profiler
/coach social Playername watch Repeated late invite response
/coach assignconflicts run kael
/coach pullreality build kael
/coach bestkill build kael
/coach bufftruth scan kael
/coach failureowners refresh kael
/coach pullgate evaluate kael
/coach leadtimeline on
/coach lootupgrade 28830 Playername
/coach sourceaudit build ssc
/coach autopilotv2 start ssc
/coach lockouts ssc
/coach newraiders ssc
/coach perfectux kael
/coach sandbox seed
/coach minimal status
/coach replay mother fatal
/coach replaywipe mother
/coach verify mother fatal combat_log_tested Tested tonight
/coach export ssc
/coach export tk
/coach export bt
/coach import TRC2...
/coach health
/coach report
/coach resetui
```

Raid leader assignment example:

```text
/coach assign Playername mother Special Left spread
/coach assign Playername reliquary of souls Main Tank Phase 1 boss
```

## Scope

Included MVP features:

- Phase 1-5 raid encyclopedia: Karazhan, Gruul, Magtheridon, Serpentshrine Cavern, Tempest Keep, Mount Hyjal, Black Temple, Zul'Aman, and Sunwell Plateau.
- Single-dialog route shell with Today/Raids/Guild/More navigation, visual Raid Atlas, raid detail dashboards, Raid Lead command deck as a live Today workflow, simplified More navigation for settings and advanced tools, hoverable info icons on route boxes, breadcrumbs, Back with scroll restoration, global Search, exact deep routes, pinned/favorite pages, recent pages, and tabbed Raid Memory/Boss Guide subpages.
- Boss target guide button.
- Role and encounter-role override.
- New Player, Normal, and Expert alert detail.
- Smart priority overlay with one main instruction at a time.
- Personal combat-log alerts for major mechanics.
- Live healer mana monitor with icon-first last observed casts, inferred mana-potion cooldowns, and 75/50/25 average mana alerts.
- Special early-warning engine for targeted, sequence, add-control, interrupt/dispellable, and area-awareness mechanics across all TBC raid phases, including conservative Vashj Toxic Spore awareness and Archimonde Air Burst manual Tears timing within WoW API limits.
- Class-specific hints for key mechanics.
- Pre-pull consumable checklist.
- Practice alerts and Teron ghost trainer.
- Panic button.
- Death review with recent personal damage timeline.
- Wipe summary from tracked deaths and avoidable damage.
- Mechanic learning history with conservative adaptive alert shortening.
- Protected action helper for Healthstone, potion, Archimonde Tears, Vashj Tainted Core, Naj'entus Spine, Kael weapons, and Teron ghost controls. TRC can warn and glow these buttons, but the player must click.
- Optional LibDataBroker launcher when LDB is available.
- Raid Lead command deck, visual assignment board, assignment templates, assignment sync, strategy editor/sync, and pre-pull peer checks.
- TRC2 strategy import/export with alert defaults, boss notes, custom strategy notes, and roster assignments.
- Spec/talent role suggestions when the client exposes talent APIs.
- Local encounter validation notes for live raid testing.
- Community guide-pack and localization registration hooks.
- Settings panel for sound, no-flash, high contrast, scale, learned timers, early warnings, and coaching toggles.
- In-game diagnostics and replay tools for addon validation without a live boss pull.
- Encounter data audit for missing spell IDs, stage tags, actor references, role text, and impact notes.
- Phase-aware encounter state for major multi-stage bosses, with model tuning for awkward boss portraits.
- Encounter confidence, phase timeline, role-focused jobs, assignment coverage, damage truth table, and saved model calibration in boss guides.
- Optional live recorder for unknown spell IDs, NPC IDs, phase signals, and post-raid data cleanup, with an in-dialog analysis screen.
- Raid-night review mode, one-page pull plans, transition replay, interactive pre-pull cards, boss quality badges, and compact combat status prompts.
- Live Raid dashboard, command palette, boss one-screen summary, raid-lead timeline, pull replay, assignment suggestions, boss-mod timer intelligence, guide validation mode, guide compare, data quality dashboard, saved-data backup, test-data sandbox, and personal prep checklist.
- Private Raid Memory for roster history, attendance calendar/matrix, recorded raid sessions, boss tries, fight durations, English/Gargul epic-award tracking, Raid Intel dashboards, loot council board, player profiles, attendance/missed-raid history, roll averages, latest inspected gear snapshots with enchant/gem names when available, gear checks, player reliability scoring, loot fairness, officer notes, player tags, local tagged-player warnings, Discord/CSV/attendance/loot/officer report export, wishlist/soft reserves, reusable wishlist/BiS presets, and item tooltip ownership/wishlist history.
- TBC raid loot metadata generated from public loot-table sources, including boss/source mapping, matched drop-rate statistics when available, and expected-vs-actual RNG comparisons from your recorded raids.
- Live raid operations layer with Ops Board, assignment accountability, loot council session mode, standby fairness, progression weakness dashboard, role one-pagers, raid-start auto-scan, wishlist coverage, encounter QA, scorecards, and configurable notifications.
- Raid intelligence layer for ready-check memory, buff compliance snapshots, death-chain analysis, cooldown ledger, trash routes, pull discipline, strategy approval, signup forecasts, player improvement timelines, farm status, loot economy, and strict boss QA checklists.
- Officer UX layer with a unified officer dashboard, smart prioritized TODOs, per-raid data completeness scoring, Officer Pack v2 import/export, explainable Trust Score v2, raid-night timeline, roster churn detector, wishlist conflict finder, generated raid recap, encounter confidence gate, officer annotation layer, and grouped Navigation Hub.
- Reliability and officer maintenance layer with route smoke testing, Officer Pack v2 import previews, saved-data size/pruning, raid-night lock mode, Gargul award/roll correlation, bench rotation, strategy pull history, absence streaks, wishlist aging, Evidence v2 scoring, officer changelog, and command favorites.
- 1.26 officer expansion with enhancement/gem ID resolver, resolved queue history, phase/actor assignment planner, Loot Atlas V2 filters, raid/date-scoped player profile filters, raid review inbox, officer decision history, progression readiness scoring, data freshness checks, class/role cheat sheets, export variant chooser, and SavedVariables guard.
- 1.27 officer expansion with strict boss data scoring, BiS/wishlist intelligence, Loot Council V2, Timeline V2, player risk radar, assignment acknowledgements, phase pull checklists, Role Sheet V2, data repair inbox, Officer Sync v3, compact raid mode, and demo harness.
- 1.28 raid-operations expansion with role-based home modes, pull readiness broadcasts, observed-vs-guide reality rows, Sync v3 privacy scopes, raid error watchdog, Fix First priority brain, personal weakness coaching, loot trade safety, raid lead voice scripts, and first-run demo tour.
- 1.29 QA/operations expansion with full in-game QA dashboard, encounter regression simulator, boss data auto-fix queue, assignment whiteboard, raid-night mode, sync-pack diff/checksum preview, class/spec wishlist templates, loot drama V2, performance profiler, and evidence-based social memory.
- 1.30 raid-lead intelligence expansion with live recorder capture goals, observed timer calibration, wipe root-cause classification, Next 30 Seconds call board, boss data diff review, MRT/WeakAura/export helpers, readiness inspection queue, mechanic ownership matrix, boss farm automation, and post-raid improvement packs.
- 1.31 live raid-lead UX expansion with assignment conflict detection, ideal-vs-real pull comparison, best-kill replay targets, consumable/buff truth, mechanic failure ownership, pull readiness auto-gate, draggable raid-lead timeline overlay, loot upgrade preview, boss data source audit, and Raid Night Autopilot v2.
- 1.32 live UX polish with safe in-raid route fallback, queue-only epic loot decisions that never auto-open during fights, smaller top combat/timeline overlays, raid lockout planning, first-time raider briefing, and a Perfect UX hub for the highest-value officer surfaces.
- 1.33 non-interrupting loot workflow with queue logging on by default, explicit pending/reviewed state, Live Raid loot queue card, Smart TODO/officer dashboard/autopilot/command queue surfacing, and `/coach autoloot reviewed` to clear reviewed awards after the pull.
- 1.34 navigation UX polish with simple default Command Center/Tools hubs, hoverable `?` info icons on route boxes and raid/boss cards, Simple nav and Gate cards settings, `/coach gates on/off/status`, and corrected `/coach pullgate` routing.
- 1.35 Atlas-style `/coach` opening: typing the command inside a supported raid opens that raid overview directly, while Home remains the simplified Command Center.
- 1.36 Raid Memory correctness: recorded raid sessions now require a recognized supported raid and at least 10 raid members, legacy party-sized sessions are hidden from history/attendance, and session labels normalize to the registered raid name instead of continent zones.
- 1.37 player UX upgrade: Raider Index now has search, filters, sort buttons, visual trust/attendance cards, and current-raid/risk/stale-gear badges; player profiles now use a fixed-left dossier with tabbed right-side pages and hoverable gear/loot item cards.
- 1.37.1 header close fix: the main dialog `X` now uses the same close path as the minimap toggle and clears search focus/tooltips before hiding.
- 1.38 Home dashboard upgrade: the default Command Center now opens as a raid-operations dashboard with a contextual hero, raid KPIs, action tiles, Fix First, Live Raid, Loot Intelligence, Latest Raid, and footer navigation.
- 1.39 Raid Atlas upgrade: the Raids tab now has a current-raid hero, phase filters, larger visual raid tiles, raid detail dashboard KPIs, action tiles, Bosses/Loot/Prep/Progress/Notes tabs, boss command cards, and hoverable loot icon strips.
- 1.39.1 raid image visibility fix: raid atlas tiles and raid hero banners render raid art above the card backdrop so the images remain visible in-game.
- 1.40 Raid Lead command deck: the Raid Lead tab now uses a full-width live command dashboard with hero context, KPIs, action tiles, Command/Pull Prep/Live Pull/Assignments/Loot/Review tabs, hoverable info icons, optional gate-aware readiness routing, and hoverable loot item rows.
- 1.40.1 Raid Lead panel scrolling: loot, queue, assignment, and review boxes keep fixed heights and scroll internally when they have more rows.
- 1.41 Tools UX upgrade: the Tools tab now opens as a toolbox dashboard with context hero, signal KPIs, workflow action tiles, recommendation panels, pinned/recent routes, and the Navigation Hub now has Raid Night/Boss Prep/Loot/Roster/Review/Data/Setup tabs. High-use tool pages also start with visual heroes and related action tiles.
- 1.41.1 epic award tracking: raid-memory loot history, player loot counts, no-loot analysis, loot decision queue, receipts, Gargul correlation, and sandbox loot now ignore non-epic items and preserve leader/master-looter context for epic awards.
- 1.41.2 Gargul final-winner tracking: Gargul `GL.ITEM_AWARDED`, edits, imports, and award chat now treat `awardedTo`/GDKP `Winner` as authoritative and replace temporary master-looter pickup rows with the final recipient.
- 1.41.3 raid-scoped roster flow: the Raid Lead Roster KPI opens a recorded-raid list first, then shows the selected raid's roster; random player lookup stays in the global header search and Players page.
- 1.41.4 raid roster metric tabs: selected raid rosters now use clickable Players, Boss Kills, and Epic Loot cards that swap the section below instead of dumping all raid data at once.
- 1.41.5 reopen restore: closing the main dialog now snapshots the active page, route params, and scroll position so the next open returns to the last page instead of resetting to Home.
- 1.41.6 Live Raid ready-room: stale saved sessions are ended when your current location no longer matches the recorded raid, `/coach` outside supported raids returns to Home by default, and the Live Raid page now has a proper live/ready-room dashboard instead of text-heavy stale last-raid output.
- 1.41.7 workflow hubs: Tools now routes high-use work into Pull Prep, Loot Desk, Roster, Raid Review, and Data QA hubs before exposing advanced deep tools.
- 1.41.8 Memory UX redesign: Raid Memory now has Dashboard, Raids, Players, Loot, and Reports tabs; old Intel/Council/Wishlist/Warnings/Attendance routes render as modern deep-link hubs, raid details are tabbed scorecards, Loot Memory merges council/wishlist/RNG/item ownership, Warnings is a risk board, Attendance is a board/matrix, and Reports is an Export Studio.
- 1.41.9 roll/loot correctness: player profile rolls now attach nearby Gargul award context so recent rolls show item, score, winner, and won/lost state; enchanting materials are excluded from tracked epic loot; temporary master-looter pickups are hidden from winner/player loot counts until Gargul finalizes the recipient.
- 1.41.10 player dossier polish: current raid/party players use a live `PlayerModel` avatar in the left dossier panel with a class-initial fallback for historical/offline players, and Gear tab enchant+gem badges are shortened to fit the item card.
- 1.41.11 recorded-raid wipe reports: boss rows with recorded wipes now open a Memory wipe report with root cause, first deaths, avoidable mechanics, top damage, and next-pull fixes; future pulls save compact per-session report evidence while older raids fall back to aggregate attempt data.
- 1.41.12 historical pull analytics: recorded raid timelines now show entered instance, first mob kill, and individual boss pulls with kill/wipe reports; saved pull analytics include boss max hits, crushes, mitigation, raid DPS/HPS, boss loot, and Gargul disenchant award flags.
- 1.41.13 saved-recorder confidence repair: live recorder unknowns now require real NPC-source combat log evidence, old player/totem/trash/helper rows are ignored by confidence and auto-fix, future unknown spells are keyed by encounter/source/spell to avoid collisions, and saved SSC/Gruul evidence promoted Hydross, Lurker, Leotheras, Karathress, Morogrim, Vashj, Maulgar, and Gruul add/spell mappings.
- 1.41.15 navigation simplification: `/coach` defaults to Today when no last page is restored, the header is reduced to Today/Raids/Guild/More, Raid Lead is treated as a live Today workflow, Guild owns history/player/loot management, and More now focuses on settings, maintenance, search, and advanced tools.
- 1.41.16 positive-tag warning cleanup: Good and Reliable player tags stay in player profiles and the Good/Reliable board lane, but no longer create current raid warning rows; only Toxic and Avoid tags warn.
- 1.41.17 boss DPS training logs: saved pull reports now retain per-player boss/add damage, DPS, active time, top spell, target split, pet attribution, training flags, interrupts, dispels, crowd-control breaks, and boss cast evidence; raid timelines, boss rows, player dossiers, and exports surface those signals for officer coaching.
- 1.42.0 learned ability timers: every mapped boss ability now logs compact cast/start/create/aura evidence, learns local cast intervals, and shows TRC next-cast estimates in timeline/timer/Next 30/guide surfaces.
- 1.42.1 special early warnings: a dedicated rules engine now covers targeted, add-control, sequence, interrupt/dispellable, and area-awareness mechanics across all TBC raid phases, stores compact warning logs, exposes them in Timer Intelligence, and keeps Vashj/Archimonde warnings honest about WoW API limits and manual item-use restrictions.
- 1.43.0 boss-mod timer primitives: TRC now has its own encounter scheduler, draggable normal/urgent timer bar anchors, compact timer evidence logs, static first-pull schedules for Vashj/Kael/Illidan/Kil'jaeden, combat-log duration target bars, and DBM/BigWigs timer mirroring through the same display pipe.
- 1.44.0 timer intelligence: active bars now show confidence, risk, owner, role relevance, noise-budget decisions, overlap warnings, push/hold advice, pull replay evidence, native timer coverage gaps, officer custom timers, and `/coach raidtimer <seconds> <label>` for live raid-lead calls.
- 1.45.0 boss-mod replacement pass: every boss can now get generated native scaffold bars from guide data, while exact hand-seeded timers remain separately scored; trusted timer sync, late reload recovery requests, timer cue alerts, per-ability timer options, synced pull timers, and visible break timers are wired into Timer Intelligence.
- 1.46.0 boss-mod replacement UX: Timer Intelligence now includes exact timer factory rows, module health scoring, replay harness output, proximity/radar rows, boss mini-frame concepts, post-pull accuracy review, noise autopilot, BigWigs migration readiness, self-service role packs, and distributed timer sync that avoids making the raid leader answer reload recovery alone.
- 1.47.0 product perfection audit: `/coach perfection` scores the addon across boss-mod replacement readiness, boss data quality, UI/runtime health, SavedVariables pressure, epic loot trust, live evidence capture, self-service role/leader load, raid history trust, and explicit WoW API caveats, then feeds the weakest rows into Perfect UX and Fix First.
- 1.48.0 Archimonde adaptive Tears calibration: TRC now learns the Air Burst -> Tears click delay from `/coach tears`, stores fall/death evidence for `/coach tears failed`, shares accepted timing with nearby TRC clients through addon comms, and uses the learned delay in Archimonde's in-combat warning schedule without automating protected item use.
- 1.49.0 protected action helper: `/coach keys` is now a scrollable secure action palette for encounter click mechanics, including Archimonde Tears, Vashj Tainted Core, Naj'entus Spine, Kael legendary weapons, and Teron ghost controls. Matching special warnings pulse the relevant helper button when it was opened before combat.
- 1.49.1 branding rename: the user-facing addon name is now DJ TBC Raid Assistant while internal SavedVariables, folder paths, and slash commands stay compatible.
- 1.49.2 combat-context guard: raid boss alerts and recorder encounter IDs now require a supported raid instance or matching boss/add NPC evidence, preventing stale Lurker/SSC alerts while recording dungeon combat.
- 1.49.3 single-alert guard: timer cue alerts now use the same alert replacement/cooldown path as mechanic alerts, and raid-boss timer/timeline surfaces are hidden outside their matching raid context.
- 1.49.4 same-raid spell guard: spell-ID matching now requires boss/add NPC evidence unless the event is already in the active encounter, and leaving combat clears live boss state to stop timer/alert leakage into later trash.
- 1.49.5 live timer UX cleanup: timer bars now render as one compact Next Mechanics stack with readable clock labels and action hints; timer cues are simple Soon/Now prompts instead of second-by-second alert replacement.
- 1.49.6 Hydross phase guard: Hydross phase-change alerts now require Hydross actor evidence and no longer treat elemental spawn-in visuals from nearby Pure/Tainted Spawn conveyor mobs as a boss phase swap.
- 1.49.7 healer mana monitor: `/coach healers` opens a live healer panel with average mana, icon-first last 5 observed casts, inferred mana-potion cooldowns, manual healer include/exclude commands, and once-per-pull 75/50/25 average mana alerts.
- 1.49.8 healer cast-history UX: the live healer panel now renders last casts as spell icons with seconds badges and hover tooltips instead of a text-heavy cast list.
- 1.49.9 item-cache UX: `/coach cache` now shows unresolved IDs by source, suppresses gear/gem-only raid-start warnings, and `/coach cache sync` asks updated group members for addon-local item/gem names/icons.
- 1.50.0 release polish: compact glass meter panels with healer/DPS modes, throughput and mana-runway columns, draggable overlay buttons, resize-friendly adaptive columns, integrated timer warnings, broader boss timer calibration, trash-farm fairness tracking, faster Today/Raids/More navigation, and boss-guide loot fallbacks.
- Health check and compatibility mode for DBM/BigWigs users.
- Support report, UI reset, direct install script, and release zip script for testing and packaging.

For a developer-facing feature/module handoff, see [FUNCTIONALITY_MAP.md](FUNCTIONALITY_MAP.md).
