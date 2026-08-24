# DJ TBC Raid Assistant Functionality Map

This file is a compact developer handoff for future context compaction. It summarizes what the addon currently does, where each feature lives, which saved data it owns, and the safest extension points.

Current addon version: `1.50.0`.

## Product Summary

DJ TBC Raid Assistant is a personal World of Warcraft Anniversary TBC raid helper covering all TBC phase raids from Karazhan through Sunwell Plateau. It combines a visual raid atlas, raid dashboards, boss guides, personal combat coaching, raid-lead tools, assignments, validation tools, raid memory, loot intelligence, player profiles, and a productivity layer for live raid operation.

The main user surface is one reusable in-game encyclopedia dialog. Header buttons and tools should route inside this single dialog instead of spawning duplicate dialogs. The default Home route is a raid-operations dashboard, the Raids route is a visual atlas plus tabbed raid detail dashboard, Memory is a five-goal guild memory workspace with Dashboard, Raids, Players, Loot, and Reports plus compatible old deep routes, Raid Lead is a command-deck dashboard for live raid operation, the default Tools route is a toolbox dashboard with current context, KPIs, direct workflow hubs, signal panels, pinned/recent routes, and a categorized Navigation Hub, and advanced pages remain available through Search, Navigation Hub, and the disabled `simpleNavigation` fallback. Use `Addon:NavigateToRoute(routeId, params, options)` for navigation and `Addon:BeginMainTab(tabId, title, contentHeight, options)` for new main-dialog pages.

## Load Order

The TOC loads in this order:

1. Core foundation: `Core\Init.lua`, `Utils`, `Settings`, `State`, phase/registry/compatibility helpers.
2. Core feature modules: learning, wipe coach, pre-pull, encounter insights, raid memory, loot intel, diagnostics, healer monitor.
3. Data files: metadata, locale, guide packs, classes, consumables, generated loot, raids, strategy profiles, assignments, model tuning.
4. Encounter files for all raids.
5. Dossiers and late core modules: player context, learned ability timers, generated native timer profiles, encounter scheduler, timer intelligence, special warning rules, boss-mod replacement UX, product perfection audit, smart coach, health check, assignment sync, strategy IO.
6. UI modules.
7. Tests/replay/audit helpers.
8. `Core\Events.lua` and `Core\SlashCommands.lua`.

Because `Events.lua` loads late, event handlers can call functions registered by earlier modules. New modules that provide event-called functions should be listed before `Core\Events.lua`. `Core\MechanicCalibration.lua` must stay before `Core\Events.lua` because SmartCoach combat-log processing calls it.

## Raid Coverage

Supported raids:

- Phase 1: Karazhan, Gruul's Lair, Magtheridon's Lair.
- Phase 2: Serpentshrine Cavern, Tempest Keep.
- Phase 3: Mount Hyjal, Black Temple.
- Phase 4: Zul'Aman.
- Phase 5: Sunwell Plateau.

Encounter files live under `TbcRaidCoach/Encounters/<Raid>/`. Each encounter registers data through `Addon:RegisterEncounter(encounter)`. Raid metadata lives in `Data\Raids.lua`.

## Main Commands

Primary aliases:

- `/coach`
- `/trc`

Important commands:

- `/coach guide <boss>` opens a boss guide.
- `/coach` restores the last page when available; otherwise it opens Today first. Inside supported raids, Today scopes itself to the current raid, boss, roster, loot queue, and alerts.
- `/coach role <auto|tank|healer|melee|ranged>` sets main role.
- `/coach rolepack <role> <boss>` sets/opens self-service role guidance without officer assignment broadcasts.
- `/coach erole <role text>` sets encounter-specific role.
- `/coach position <text>` stores fight position text.
- `/coach level <new|normal|expert>` changes alert detail level.
- `/coach dbm <coach|timers|full>` changes boss-mod compatibility.
- `/coach test <boss> <mechanic>` practices an alert.
- `/coach ghost` opens Teron ghost trainer.
- `/coach study <bt|hyjal|ssc|tk>` opens 10-minute study mode.
- `/coach setup` reopens first-run setup.
- `/coach panic` shows current best instruction.
- `/coach prep` opens pre-pull checklist.
- `/coach wipe` shows last wipe summary.
- `/coach progress` prints mechanic learning history.
- `/coach keys` opens the protected item/spell helper for encounter click mechanics.
- `/coach assignboard` opens visual assignment board.
- `/coach assign <player> <boss> <role> <position>` sends one assignment.
- `/coach strategy` opens strategy editor.
- `/coach settings` opens settings/accessibility.
- `/coach gates <on|off|status>` shows/hides gate cards in navigation surfaces.
- `/coach validate` opens validation panel.
- `/coach timersync` requests distributed timer recovery. Helper clients answer with throttled snapshots; raid leaders are deprioritized.
- `/coach timerfactory <boss>` opens exact timer replacement worklist rows.
- `/coach bossmodscore <boss>` opens TRC boss-module replacement health scoring.
- `/coach timerreplay <boss>` runs/opens the native timer replay harness.
- `/coach radar <boss>` opens proximity/radar timer rows for mechanics that can be approximated with WoW range APIs.
- `/coach miniframes <boss>` opens boss-specific mechanic mini-frame concepts.
- `/coach noiseauto <refresh|on|off> <boss>` controls timer noise autopilot recommendations.
- `/coach migratebigwigs <boss>` opens BigWigs migration readiness.
- `/coach perfection <boss|raid>` opens the product perfection audit inside Perfect UX.
- `/coach tears` captures the current Archimonde Air Burst -> Tears click timing. Put it after `/use Tears of the Goddess` in the player's macro.
- `/coach tears failed` applies and shares the last Air Burst fall/death timing suggestion saved from combat-log evidence.
- `/coach calibrate archimonde <seconds>` manually sets and shares the Archimonde Tears warning delay.
- `/coach audit` prints encounter data audit.
- `/coach review` opens raid-night review.
- `/coach live` opens the Live Raid dashboard.
- `/coach memory` opens Raid Memory.
- `/coach raids` opens recorded raid history.
- `/coach intel` opens the Raid Memory intelligence dashboard.
- `/coach council` opens the loot council board.
- `/coach warnings` opens current/latest raid player warnings.
- `/coach wishlist` opens loot wishlist/soft reserves.
- `/coach profile <player>` opens a Raid Memory player profile.
- `/coach tag <player> <toxic|avoid|good|reliable|note|clear> <note>` stores a private tag.
- `/coach toxic <player> <note>` shortcut for Toxic tag.
- `/coach wish <player> <item link or id> <note>` adds/updates a wishlist soft reserve.
- `/coach unwish <player> <item link or id>` removes a wishlist soft reserve.
- `/coach raidexport` opens the latest recorded raid export.
- `/coach raidexport <discord|csv|attendance|loot>` opens a specific report format.
- `/coach raidnote <note>` saves an officer note on the latest/current recorded raid.
- `/coach lootimport <hours>` imports recent Gargul awards.
- `/coach loot <item link or id>` prints loot source/rate/winner data.
- `/coach plan <boss>` opens one-page pull plan.
- `/coach transitions <boss>` replays registered boss phases.
- `/coach record <on|off|clear|status|open>` controls live recorder.
- `/coach coverage <boss>` prints assignment coverage.
- `/coach job <boss>` prints boss-specific job list.
- `/coach damage <boss>` prints damage/timing truth table.
- `/coach model <zoom|rotate|x|y|z|reset|open> <amount>` tunes boss model.
- `/coach quality` opens boss data quality dashboard.
- `/coach compare <raidA> <raidB>` opens guide comparison.
- `/coach personalprep` opens character readiness checks.
- `/coach readiness <boss>` opens raid readiness score.
- `/coach commandmode <boss>` opens raid command mode.
- `/coach commander <boss>` opens between-pull commander.
- `/coach announce <boss>` opens officer announcement generator.
- `/coach timeline <boss>` opens raid-lead boss timeline.
- `/coach pullreplay <boss>` opens recent pull replay.
- `/coach assignsuggest <boss>` opens assignment suggestions.
- `/coach assignmentdiff <boss>` compares assignments against template/coverage.
- `/coach comp <boss>` opens current roster/boss requirement analysis.
- `/coach autofill <boss>` drafts assignments from the current roster.
- `/coach raidplan <raid>` opens tonight's raid plan.
- `/coach heatmap` opens repeated mistake/death/damage signals.
- `/coach lootpriority <item link or id>` opens loot decision support.
- `/coach lootbrowser <raid>` opens the Atlas-style loot icon browser.
- `/coach lootdecision <item link or id>` opens the icon-first item decision card.
- `/coach loothistory <item link or id>` opens item winner/source timeline.
- `/coach gearaudit <player>` opens player gear audit score.
- `/coach upgrades <player>` opens player upgrade finder.
- `/coach coreraiders` opens core raider reliability ranking.
- `/coach bossprogress <raid>` opens boss progression memory.
- `/coach practice <boss>` opens mechanic drills.
- `/coach accountability` opens mechanic accountability.
- `/coach postraid` opens after-action review.
- `/coach postreport` opens Discord/chat-ready post-raid report.
- `/coach dataeditor <boss>` opens local boss-data correction notes.
- `/coach workbench` opens the data quality workbench.
- `/coach risk` opens current player risk rows.
- `/coach riskoverlay` toggles the player risk overlay.
- `/coach healers` opens the healer mana monitor.
- `/coach healers <on|off>` toggles the live healer mana panel.
- `/coach healers alerts <on|off>` toggles local average healer mana threshold alerts.
- `/coach healers raidwarn <on|off>` toggles raid-warning broadcast for healer mana thresholds when you are leader/assistant.
- `/coach healers <add|remove|clear> <player>` manages manual healer include/exclude rows for hybrid-role edge cases.
- `/coach mastery <boss>` opens personal boss mastery.
- `/coach timelinebar` toggles or opens the persistent live timeline bar.
- `/coach syncpack <raid>` opens officer sync export/import.
- `/coach cache` opens item/gear/gem cache resolver.
- `/coach cache sync` asks updated party/raid clients for addon-local names/icons for unresolved item/gem IDs.
- `/coach officernotes` opens private officer notes.
- `/coach checklist <boss>` opens automated raid-night checklist rows.
- `/coach whoneeds <item link or id>` ranks wishlist owners, winners, gear state, and reliability for a loot item.
- `/coach compareplayers <playerA> <playerB>` compares two player profiles.
- `/coach rosterdiff` compares current/latest roster against the previous recorded raid.
- `/coach confidence <boss|item|player> <value>` opens evidence/data-confidence rows.
- `/coach presets <all|plan|assignments|validation|notes>` opens setup preset import/export.
- `/coach opsboard <boss>` opens the live raid operations board.
- `/coach assignaccount <boss>` opens assignment accountability.
- `/coach lootsession <item link or id>` opens the current-drop loot council session view.
- `/coach standby <player> <note>` marks/opens standby fairness; `/coach standby clear <player>` clears it.
- `/coach weakness <raid>` opens progression weakness rows.
- `/coach rolepager <role> <boss>` opens a role-specific boss one-pager.
- `/coach autoscan run` forces the raid-start auto-scan and opens its screen.
- `/coach wishlistcoverage <raid>` opens wanted-drop coverage by raid/boss.
- `/coach notesurface` opens officer-note surfaces for current context.
- `/coach encounterqa <boss>` opens encounter QA mode.
- `/coach scorecard <sessionId>` opens the post-raid scorecard.
- `/coach notifications` opens live notification rule toggles.
- `/coach readymemory` opens failed/no-response ready-check history.
- `/coach buffhistory scan <boss>` records/opens visible buff compliance.
- `/coach deathchain <player>` opens death-chain analysis.
- `/coach cooldowns <boss>` opens cooldown ledger; `/coach cooldowns plan <boss> <cooldown> <note>` adds a plan row.
- `/coach trashroute <raid>` opens trash route notes.
- `/coach trashfarm <start|scan|run|end|sr|clearsr|award|mark|heart|export>` opens and manages the BT trash-farm tracker for SR lockouts, marks, Hearts, comp, and fair run spread.
- `/coach pulldiscipline break <note>` starts a break; `/coach pulldiscipline endbreak` ends it.
- `/coach strategyapproval approve <raid> <note>` approves current tactics and assignments.
- `/coach signupforecast <raid> <names/classes>` saves a compact signup forecast.
- `/coach improvement <player>` opens player trend timeline.
- `/coach farmstatus <boss> <progression|unstable|farm|skip>` sets boss farm state.
- `/coach looteconomy` opens attendance-adjusted loot economy.
- `/coach bossqachecklist <boss>` opens the strict boss data checklist.
- `/coach officerdashboard <boss>` opens the unified officer dashboard.
- `/coach smarttodo <boss>` opens prioritized raid-lead TODOs.
- `/coach raidcompleteness <raid>` opens per-raid data completeness scores.
- `/coach officerpackv2 <raid>` opens full officer-pack import/export.
- `/coach trustv2 <player>` opens explainable Trust Score v2.
- `/coach raidtimeline <sessionId>` opens the recorded raid-night timeline.
- `/coach rosterchurn <sessionId>` opens the roster churn detector.
- `/coach wishlistconflicts <raid>` opens contested wishlist loot.
- `/coach autorecap <sessionId>` opens the generated raid recap.
- `/coach confidencegate <boss>` opens the pull/hold encounter confidence gate.
- `/coach annotate <surface> <key> <note>` saves an officer annotation; `/coach annotations` opens the layer.
- `/coach navhub` opens the grouped navigation hub.
- `/coach routesmoke run` renders major routed pages and records any Lua errors.
- `/coach importpreview <TRCOP2...>` previews Officer Pack v2 changes before import.
- `/coach datasize <safe|ready|cooldowns|pulls|gargul|imports|queue>` inspects or prunes saved-data sections.
- `/coach raidlock <on|off|toggle>` toggles the focused live raid-night route set.
- `/coach gargulcorrelation import` imports recent Gargul awards and shows award/roll matches.
- `/coach bench <raid>` opens bench rotation candidates.
- `/coach strategyhistory <boss>` opens pull outcomes grouped by strategy snapshot.
- `/coach absences` opens player absence/attendance streaks.
- `/coach wishlistaging` opens stale wishlist entries; `/coach wishconfirm <player> <item>` refreshes one entry.
- `/coach evidencev2 <boss|raid>` opens strict encounter evidence scoring.
- `/coach changelog` opens the officer audit trail.
- `/coach cmdfav <slot> <routeId|clear>` sets/clears a favorite; `/coach cmdfav <slot>` opens it.
- `/coach commandqueue <raid>` opens the merged raid-night command queue.
- `/coach raidhealth <raid>` opens raid health score.
- `/coach enhancements <player>` opens enchant/gem ID resolver rows.
- `/coach resolvequeue <key> <resolved|ignored|followup|open>` marks generated queue rows.
- `/coach assignv2 <boss>` opens phase/actor assignment planning.
- `/coach atlasv2 <raid> <filter>` opens Loot Atlas V2.
- `/coach playerfilters <player> <raid> <days>` filters player profile signals by raid/date.
- `/coach reviewinbox <sessionId>` opens post-raid review inbox.
- `/coach decisions` opens officer decision history.
- `/coach progressionready <boss|raid>` opens progression readiness scoring.
- `/coach datafreshness` checks generated data freshness and data-fix pressure.
- `/coach rolesheet <boss> <role>` opens class/role cheat sheets.
- `/coach exportvariants <sessionId>` compares Discord/CSV/attendance/loot/officer exports.
- `/coach svguard <safe|ready|cooldowns|pulls|gargul|imports|queue|acks|packv3|watchdog|trades|regression|autofix|syncdiff|social|profiler|tour>` inspects/prunes SavedVariables.
- `/coach bossdatascore <boss|raid>` opens strict boss data confidence scoring.
- `/coach bisintel <player> <raid>` opens wishlist/BiS intelligence.
- `/coach lootcouncilv2 <item link or id>` opens the live epic loot council V2 page.
- `/coach timelinev2 <sessionId>` opens the merged recorded raid timeline.
- `/coach riskradar` opens the merged player risk radar.
- `/coach ack <boss> <player> <accepted|declined|pending|clear> <note>` tracks assignment acknowledgement state.
- `/coach phasechecklist <boss>` opens the phase pull checklist.
- `/coach rolesheetv2 <boss> <role>` opens combined class/role and one-pager jobs.
- `/coach repairinbox <raid>` opens the data repair inbox.
- `/coach syncv3 <raid|import|print>` opens or works Officer Sync v3.
- `/coach compactmode <on|off>` toggles compact live raid overlays.
- `/coach demoharness <seed|clear|smoke>` manages sandbox test data and route smoke testing.
- `/coach regression <boss|raid|run>` opens or runs encounter regression simulation.
- `/coach autofix <boss|raid|refresh|apply>` opens/refreshed/applies boss data auto-fix suggestions.
- `/coach whiteboard <boss> <slot> <player> <note>` opens or saves assignment whiteboard slots.
- `/coach raidnightmode <on|off|raid>` toggles the live raid-night operating mode.
- `/coach syncdiff <TRCOP...>` checksums and previews Officer Sync packs.
- `/coach wishtemplate <template> <player> <raid>` opens or applies class/spec wishlist templates.
- `/coach lootdrama2 <item link or id>` opens the combined loot drama V2 guard.
- `/coach profiler <clear|open>` opens or clears the performance profiler.
- `/coach social <player> <watch|avoid|block|good|clear> <evidence>` saves evidence-based social memory.
- `/coach qadashboard <raid|run>` opens or runs the full in-game QA dashboard.
- `/coach lockouts <raid>` opens the local-player saved instance and roster lockout evidence planner.
- `/coach newraiders <raid>` opens the first-time/low-history raider briefing assistant.
- `/coach perfectux <boss|raid>` opens the high-value raid UX hub.
- `/coach autoloot reviewed` marks pending queued loot decisions reviewed without opening combat popups.
- `/coach search <query>` focuses the global header search.
- `/coach dock` toggles the draggable context dock.
- `/coach minimal <on|off|status>` toggles compact combat prompts.
- `/coach selftest` runs diagnostics.
- `/coach replay <boss> <mechanic>` replays a combat-log-like event.
- `/coach replaywipe <boss>` replays wipe summary data.
- `/coach verify <boss> <mechanic> <status> <note>` saves validation note.
- `/coach export <raid>` exports a TRC2 strategy string.
- `/coach import <string>` imports a TRC2 strategy string.
- `/coach health` runs addon health check.
- `/coach report` prints support report.
- `/coach resetui` resets saved frame positions.

Command routing lives in `Core\SlashCommands.lua`.

## Core Architecture

### Initialization

- `Core\Init.lua`
  - Creates global `TbcRaidCoach`.
  - Sets `Addon.version`, `Addon.dataVersion`, title, logo, comm prefix.
  - Provides `Addon:Print`, `Addon:Debug`, module registry helpers.

- `Core\Settings.lua`
  - Defines defaults for account-wide profile data and per-character data.
  - Owns `TbcRaidCoachDB` and `TbcRaidCoachCharDB`.
  - Provides getters/setters for settings, roles, assignments, custom notes, custom strategies, roster assignments.

- `Core\Events.lua`
  - Registers WoW events after `ADDON_LOADED`.
  - Creates UI buttons on `PLAYER_LOGIN`.
  - Routes combat log, encounter start/end, chat loot, system rolls, Gargul, roster updates, inspect, and equipment changes.

### Encounter Registry

- `Core\EncounterRegistry.lua`
  - Registers raids and encounters.
  - Normalizes phases/stages/actors.
  - Maps NPC IDs and spell IDs to encounters/abilities.
  - Provides `GetEncounter`, `GetRaid`, `GetBossesForRaid`, `GetCurrentRaidId`, `FindEncounterByAlias`, `FindEncounterByUnit`, `FindEncounterByAbility`.

### State And Phase Engine

- `Core\State.lua`
  - Tracks active encounter, active phase, fight start time, recent loot encounter.

- `Core\PhaseEngine.lua`
  - Tracks stage/phase transitions from health, deaths, and combat-log rules.

### Player Context

- `Core\PlayerContext.lua`
  - Detects player role/context, consumable availability, class/spec hints.
  - Provides role labels and personalized job text.

### Smart Coach

- `Core\SmartCoach.lua`
  - Handles combat-log events.
  - Detects relevant ability events and player damage/death.
  - Builds and submits personal alerts.
  - Updates learning and phase state.
  - Records mob kills for Raid Memory clear timers.
  - Delegates special early-warning rules before falling back to normal ability coaching.
  - Provides best current instruction for panic mode.

### Learned Ability Timers

- `Core\AbilityTimers.lua`
  - Records compact combat-log timing evidence for every mapped boss ability.
  - Learns local cast intervals from cast/start/create/aura signals and deduplicates cast-start/cast-success pairs.
  - Provides active TRC next-cast estimates to `GetTimelineForPlayer`, Timer Intelligence, Timer Calibration, Next 30, raid-lead timeline, and guide timing text.
  - Stores compact logs under `profile.raidMemory.observedAbilityTimers`.

### Special Warning Rules

- `Core\SpecialWarnings.lua`
  - Defines combat-log rule coverage for targeted, sequence, add-control, interrupt/dispellable, and area-awareness mechanics across Phase 1-5 raids.
  - Handles conservative mechanics that normal ability text cannot express well, including Vashj Toxic Spore awareness from cast/create evidence and Archimonde Air Burst manual Tears timing.
  - Never claims exact ground coordinates when WoW does not expose them, and never tries to use protected items automatically in combat.
  - Stores compact fired-warning evidence under `profile.raidMemory.specialWarnings`.
  - Provides `GetSpecialWarningRows` for Timer Intelligence and saved-data review.

### Alert Priority

- `Core\AlertPriority.lua`
  - Converts priority labels into comparable numeric urgency.

### Learning And Wipe Coach

- `Core\Learning.lua`
  - Records mechanic seen/handled/failure counts.
  - Computes confidence and learning summaries.

- `Core\WipeCoach.lua`
  - Tracks pull damage, avoidable hits, deaths, survival misses.
  - Saves pull history on encounter end.
  - Feeds Raid Memory boss-attempt duration summaries.
  - Shows wipe coach frame and text summary.

### Encounter Insights

- `Core\EncounterInsights.lua`
  - Encounter confidence and audit scoring.
  - Phase timeline lines.
  - Assignment coverage.
  - Role-focused job summaries.
  - Damage truth table.
  - Live recorder for unknown spells/NPCs.
  - Raid-night review lines.
  - Pull plan lines.
  - Transition replay.
  - Model calibration and tuning override helpers.
  - Pre-pull checklist item state.
  - Minimal combat status prompts.

### Boss-Mod Integration

- `Core\BossModIntegration.lua`
  - Optional DBM/BigWigs callback registration.
  - Records external timers and exposes timer status.

### Compatibility

- `Core\Compatibility.lua`
  - Stores Boss Mod compatibility mode: Coach Only, Timers, or Full.

### Sound

- `Core\Sound.lua`
  - Stores sound style and plays alerts.

### Trust And Death Logs

- `Core\TrustLog.lua`
  - Stores recent trust, damage, and death events used by review tools.

### Productivity Layer

- `Core\Productivity.lua`
  - Stores route favorites and recent routes under `profile.productivity`.
  - Builds route labels/details for Today, global Search, pinned rows, and recent rows.
  - Derives Live Raid warning rows from Raid Memory tags.
  - Derives boss data quality rows from encounter audit, loot mapping, and local validation.
  - Derives loot council rows from generated loot data, Raid Memory winners, wishlist, and actual RNG.
  - Builds personal prep, raid readiness, command mode, commander, boss mastery, gear/loot intelligence, sync, raid comparison, and report export format lines.

- `Core\Operations.lua`
  - Command Palette rows/actions.
  - Raid readiness score rows across comp, assignments, consumables, warnings, timers, and guide confidence.
  - Raid command mode rows combining readiness, between-pull fixes, player risk, and timers.
  - Between-pull commander rows for next-pull fixes after wipes/kills.
  - Officer announcement generator rows and chat send helpers.
  - Pull replay rows from live/recent pull history.
  - Assignment suggestion rows from coverage and templates.
  - Smart assignment diff rows comparing templates/current coverage and autofill suggestions.
  - Boss-mod timer intelligence rows.
  - Raid comp analyzer and boss requirement coverage rows.
  - Assignment autofill draft/apply helpers.
  - Raid-night plan rows.
  - Mistake heatmap rows from pull history.
  - Loot priority decision rows.
  - Atlas-style filtered loot browser rows, loot history timeline rows, who-needs-this rows, player upgrade rows, gear audit rows, and item cache resolver rows.
  - Core-raider reliability ranking, boss progression memory, mechanic accountability, post-raid report lines, and officer note storage.
  - Context-aware home recommendations, player comparison, roster snapshot diff, boss/item/player data confidence, raid-night checklist automation, and setup preset import/export.
  - Mechanic practice trainer rows/actions.
  - Post-raid coach rows.
  - Local boss data edit/export helpers.
  - Context dock state.
  - Data quality workbench, player risk rows, boss mastery rows, loot decision rows, live timeline rows, and officer sync pack export/import.
  - Guide validation row helpers.
  - Attendance calendar/matrix helpers.
  - Wishlist/BiS preset save/apply/delete helpers.
  - Portable saved-data backup/import for tags, wishlist entries, and validation notes.
  - Enchant/gem display-name helpers for gear snapshots.
  - Seed/clear local sandbox Raid Memory data.
  - Route smoke test execution/results, Officer Pack v2 import preview diffing, saved-data size/prune rows, raid-night lock rows, Gargul award/roll correlation rows, bench rotation optimizer rows, strategy snapshot history rows, absence streak rows, wishlist aging/confirmation helpers, Evidence v2 rows, officer changelog rows, and command favorite slot helpers.

## UI Surfaces

### Shared Widgets

- `UI\Widgets.lua`
  - Theme colors and raid themes.
  - Glass panel/card/button styles.
  - Scroll styling, text helpers, progress bars, icon buttons, tooltip helper.
  - Native item visual helpers: quality color, item icon resolution, shared item tooltip binding, modified-click support, and hoverable loot icon buttons.
  - Use this module for new UI primitives instead of creating one-off styling.

### Main Encyclopedia

- `UI\Encyclopedia.lua`
  - Main frame creation.
  - Header route buttons for Today, Raids, Guild, and More.
  - Single-dialog route navigation, breadcrumbs, global Search, and scroll-restoring Back stack.
  - Today dashboard and raid tile home.
  - Live Raid dashboard.
  - Pinned and recent route rows.
  - Raid overview with clickable boss rows.
  - Tools hub and exact tool routes, including Command Palette, Raid Readiness, Between-Pull Commander, Officer Announce, Data Quality, Data Workbench, Player Risk, Boss Mastery, Compare, Personal Prep, Timeline, Live Timeline Bar, Pull Replay, Assignment Suggestions, Raid Comp, Assignment Autofill, Raid Night Plan, Mistake Heatmap, Loot Priority, Loot Browser, Loot Decision, Who Needs This, Player Comparison, Roster Snapshot Diff, Data Confidence, Import/Export Presets, Raid Night Checklist, Live Ops Board, Assignment Accountability, Loot Council Session, Standby Fairness, Progression Weakness, Role One-Pager, Raid Start Auto-Scan, Wishlist Coverage, Officer Notes Everywhere, Encounter QA Mode, Raid Recap Scorecard, Notification Rules, Ready Check Memory, Buff Compliance, Death Chain Analyzer, Cooldown Ledger, Trash Route Coach, Pull Discipline, Strategy Approval, Signup Forecast, Player Improvement, Boss Farm Status, Loot Economy, Boss QA Checklist, Mechanic Practice, Post-Raid Coach, Boss Data Editor, Officer Sync Pack, Route Smoke Test, Import Preview, Saved Data Size, Raid Night Lock, Gargul Correlation, Bench Rotation, Strategy History, Absence Streaks, Wishlist Aging, Evidence v2, Officer Changelog, Command Favorites, Boss Data Score, BiS Intelligence, Loot Council V2, Timeline V2, Player Risk Radar, Assignment Acknowledgements, Phase Pull Checklist, Role Cheat Sheet V2, Data Repair Inbox, Officer Sync v3, Compact Raid Mode, Demo Harness, Timer Intelligence, Validation Mode, Backup, and Sandbox.
  - First-run setup.
  - `NavigateToRoute`, `ShowRoute`, `MainRouteOptions`, and `BeginMainTab` for shared routed surfaces.

### Boss Guide

- `UI\BossGuide.lua`
  - Boss detail view.
  - Left fixed boss model.
  - Stage/phase/actor controls under model.
  - Right-side scrollable info.
  - Routed guide sections: Overview, Mechanics, Role, Assignments, Loot, Prep.
  - Officer Snapshot and one-screen summary at the top of Overview.
  - Mechanics, spell icons, role tabs, risk/role summaries, practice buttons.
  - Validation Mode shortcut from the guide header.
  - Model calibration access.

### Combat Overlay

- `UI\CombatOverlay.lua`
  - Primary in-combat personal alert display.
  - Countdown/progress styling.

### Buttons

- `UI\GuideButton.lua`
  - Small target/mouseover boss guide button.

- `UI\PanicButton.lua`
  - Draggable question-mark/panic button.
  - Size controlled from settings.

- `UI\DataBroker.lua`
  - Optional LibDataBroker launcher/minimap integration.

### Keybind Helper

- `UI\KeybindHelper.lua`
  - Secure action buttons/reminders for Healthstone, potion, Archimonde Tears, Vashj Tainted Core, Naj'entus Spine, Kael weapons, and Teron ghost controls.
  - Special warnings can pulse matching buttons through `Addon:PulseProtectedAction`.
  - Must respect combat lockdown. Do not create secure buttons in combat.

### Raid Leader Tools

- `UI\RaidLeaderConsole.lua`
  - Raid Lead command-deck dashboard inside the main encyclopedia route.
  - Current raid/boss hero, leader permission, recorder, health, roster, loot queue, and peer KPIs.
  - Section tabs: Command, Pull Prep, Live Pull, Assignments, Loot, and Review.
  - Clickable panels backed by row providers for command queue, Fix First, raid health, Smart TODO, pull readiness, broadcasts, raid comp, checklists, Next 30 Seconds, voice script, timeline, assignment conflicts, acknowledgements, loot queue, trade safety, wishlist conflicts, pull autopsy, wipe causes, review inbox, scorecard, weakness, and pace.
  - Peer version polling and legacy standalone console compatibility.

- `UI\AssignmentBoard.lua`
  - Visual assignment board.
  - Broadcasts/saves assignments and applies templates.

- `UI\StrategyEditor.lua`
  - Strategy profile selection and custom notes.
  - Strategy export/sync/import buttons.

### Review And Validation

- `UI\ReviewTools.lua`
  - Raid-night review screen.
  - Live recorder analysis.
  - Pull plan screen.
  - Command Palette, Pull Prep Hub, Loot Desk, Roster Hub, Raid Review Hub, Data QA Hub, Raid Readiness, Raid Command Mode, Between-Pull Commander, Officer Announce, Pull Replay, Assignment Suggestions, Smart Assignment Diff, Raid Comp Analyzer, Assignment Autofill, Raid Night Plan, Mistake Heatmap, Loot Priority Helper, Loot Browser, Loot Decision Card, Loot History Timeline, Who Needs This, Player Comparison, Roster Snapshot Diff, Data Confidence, Import/Export Presets, Raid Night Checklist, Live Ops Board, Assignment Accountability, Loot Council Session, Standby Fairness, Progression Weakness, Role One-Pager, Raid Start Auto-Scan, Wishlist Coverage, Officer Notes Everywhere, Encounter QA Mode, Raid Recap Scorecard, Notification Rules, Ready Check Memory, Buff Compliance, Death Chain Analyzer, Cooldown Ledger, Trash Route Coach, Pull Discipline, Strategy Approval, Signup Forecast, Player Improvement, Boss Farm Status, Loot Economy, Boss QA Checklist, Officer Dashboard, Smart TODO, Raid Completeness, Officer Pack v2, Trust Score v2, Raid Night Timeline, Roster Churn, Wishlist Conflicts, Auto Raid Recap, Confidence Gate, Officer Annotations, Navigation Hub, Route Smoke Test, Import Preview, Saved Data Size, Raid Night Lock, Gargul Correlation, Bench Rotation, Strategy History, Absence Streaks, Wishlist Aging, Evidence v2, Officer Changelog, Command Favorites, Boss Data Score, BiS Intelligence, Loot Council V2, Timeline V2, Player Risk Radar, Assignment Acknowledgements, Phase Pull Checklist, Role Cheat Sheet V2, Data Repair Inbox, Officer Sync v3, Compact Raid Mode, Demo Harness, Gear Audit Score, Upgrade Finder, Core Raider Score, Boss Progression Memory, Mechanic Practice, Mechanic Accountability, Post-Raid Coach, Post-Raid Report Export, Boss Data Editor, Data Quality Workbench, Player Risk, Boss Mastery, Live Timeline Bar, Officer Sync Pack, Inspect Cache Resolver, Officer Notes, Timer Intelligence, Guide Validation Mode, Backup, and Test Sandbox screens.
  - 1.29 screens in this module: Full In-Game QA, Encounter Regression, Boss Data Auto-Fix, Assignment Whiteboard, Raid Night Mode, Sync Pack Diff, Wishlist Templates, Loot Drama V2, Performance Profiler, and Social Memory.
  - 1.30 screens in this module: Live Recorder Capture Goals, Observed Timer Calibration, Wipe Root Causes, Next 30 Seconds, Boss Data Diff Review, External Export Helpers, Readiness Inspection Queue, Mechanic Ownership Matrix, Boss Farm Automation, and Post-Raid Improvement Pack.
  - 1.31 screens in this module: Assignment Conflict Detector, Ideal vs Real Pull, Best Kill Replay, Consumable Buff Truth, Mechanic Failure Ownership, Pull Readiness Auto-Gate, Raid Lead Timeline Overlay controls, Loot Upgrade Preview, Boss Data Source Audit, and Raid Night Autopilot v2.
  - Model calibration screen.

- `UI\ContextDock.lua`
  - Draggable compact dock shown on login when enabled.
- `UI\RaidLeadTimelineOverlay.lua`
  - Draggable compact raid-lead overlay for gate verdicts, next calls, owner rows, and voice script snippets.
  - Tracks current target/active boss or raid.
  - Buttons route into Guide, Pre-Pull, and Live Raid inside the main dialog.
  - `/coach dock` toggles it.

- `UI\HealerManaPanel.lua`
  - Optional draggable fight panel for healer average mana, per-healer mana, last 5 observed casts, and inferred mana-potion cooldowns.
  - Uses `Core\HealerMonitor.lua` runtime pull state and routes details to `tools.healermana`.
  - `/coach healers` opens controls; `/coach healers on/off` toggles it.

- `UI\PlayerRiskOverlay.lua`
  - Optional draggable live overlay for toxic/avoid/low-reliability/gearing risk rows in the current roster.
  - `/coach riskoverlay` toggles it.

- `UI\LiveTimelineBar.lua`
  - Optional draggable persistent timing strip fed by boss-mod timers and selected/active encounter data.
  - `/coach timelinebar` toggles it or opens the full route when passed a boss.

- `UI\ValidationPanel.lua`
  - Local live validation notes.

- `UI\HistoryDashboard.lua`
  - Learning/progress history UI.

- `UI\DeathReview.lua`
  - Death review frame.

- `UI\SettingsFrame.lua`
  - Settings/accessibility controls, including Simple nav and Gate cards visibility toggles.

- `UI\StudyMode.lua`
  - 10-minute study plan by raid.

### Raid Memory UI

- `UI\RaidMemory.lua`
  - Routed Raid Memory tabs: Dashboard, Raids, Players, Loot, Reports.
  - Compatibility deep links for Intel, Raid Rosters, Warnings, Attendance, Council, Wishlist, session detail, and player profile.
  - Guild Memory dashboard with hero, KPIs, action tiles, Needs Attention, Latest Raid, Recorded Raids, RNG Snapshot, and manual tagging.
  - Manual player tag controls.
  - Current/saved roster cards.
  - Clickable player rows.
  - Recorded raid browser with visual session cards.
  - Recorded raid detail scorecard with Summary, Timeline, Bosses, Loot, Roster, and Notes sections.
  - Loot Memory hub with Overview, Council, Wishlist, RNG, and Item sections plus hoverable item icons.
  - Player Risk Board, Attendance Board, Raider Directory, Player Dossier, and Export Studio.
  - Loot RNG snapshot.
  - Tagged player history.
  - Raid Intel page with roster compare, reliability watchlist, attendance calendar, boss farm progress, loot fairness, and soft reserve summary.
  - Loot Council page with expected drop rate, actual raid rate, wishlist owners, and tracked winners.
  - Player Warnings page for local toxic/avoid/good/reliable tags.
  - Attendance Calendar page with raid dates, warnings, no-loot rows, and player attendance matrix.
  - Wishlist page for all saved loot wishes/soft reserves and reusable wishlist/BiS presets.
  - Raid export page for Discord, CSV, attendance, and loot report formats.
  - Player profile page with attendance, missed raids, loot, wanted loot, rolls, gear checks, and latest known gear.
  - Latest known gear renders as a full slot grid with item icons, native item hover tooltips, quality colors, enchant/gem badges, empty slot cards, and click-through to the loot decision card.

## Navigation Routes

Implementation: `UI\Encyclopedia.lua`.

Primary routes:

- `home` - Today dashboard.
- `live.dashboard` - current raid, warnings, next bosses, and recent loot.
- `raids.home` - raid tile home.
- `raid.detail` with `{ raidId }` - raid overview.
- `boss.guide` with `{ encounterId, section }` - boss guide section.
- `raidLead` - raid leader console.
- `search.results` with `{ query }` - global Search results.

Raid Memory routes:

- `memory.home`
- `memory.sessions`
- `memory.session` with `{ sessionId, section }` where section is Summary, Timeline, Bosses, Loot, Roster, or Notes.
- `memory.players`
- `memory.player` with `{ playerName, section }`
- `memory.loot` with optional `{ section, raidId, itemId }` where section is Overview, Council, Wishlist, RNG, or Item.
- `memory.export` with optional `{ sessionId, format }`
- Compatibility deep links: `memory.intel`, `memory.council`, `memory.warnings`, `memory.attendance`, `memory.wishlist`, and `memory.raidrosters`.

Tools routes:

- `tools.home`
- `tools.palette` with optional `{ query }`
- `tools.health`
- `tools.settings`
- `tools.diagnostics`
- `tools.validation` with optional `{ encounterId }`
- `tools.history` with optional `{ encounterId }`
- `tools.quality`
- `tools.readiness` with optional `{ encounterId }`
- `tools.commandmode` with optional `{ encounterId }`
- `tools.commander` with optional `{ encounterId }`
- `tools.announcer` with optional `{ encounterId, kind }`
- `tools.workbench` with optional `{ encounterId }`
- `tools.risk`
- `tools.mastery` with optional `{ encounterId }`
- `tools.gearaudit` with optional `{ playerName }`
- `tools.upgrades` with optional `{ playerName }`
- `tools.lootbrowser` with optional `{ raidId, encounterId, query, mode }`
- `tools.lootatlasv2` with optional `{ raidId, encounterId, query, mode }`
- `tools.lootdecision` with optional `{ itemId }` or `{ itemValue }`
- `tools.loothistory` with optional `{ itemId }` or `{ itemValue }`
- `tools.whoneeds` with optional `{ itemId }` or `{ itemValue }`
- `tools.playercompare` with optional `{ leftPlayer, rightPlayer }`
- `tools.rosterdiff`
- `tools.confidence` with optional `{ kind, key, itemValue, playerName, encounterId }`
- `tools.presets` with optional `{ kind, raidId, encounterId }`
- `tools.checklist` with optional `{ encounterId }`
- `tools.opsboard` with optional `{ encounterId }`
- `tools.assignaccount` with optional `{ encounterId }`
- `tools.lootsession` with optional `{ itemId }` or `{ itemValue }`
- `tools.standby` with optional `{ playerName }`
- `tools.weakness` with optional `{ raidId }`
- `tools.rolepager` with optional `{ encounterId, role }`
- `tools.autoscan`
- `tools.wishlistcoverage` with optional `{ raidId }`
- `tools.notesurface`
- `tools.encounterqa` with optional `{ encounterId }`
- `tools.scorecard` with optional `{ sessionId }`
- `tools.notifications`
- `tools.readymemory`
- `tools.buffhistory` with optional `{ encounterId }`
- `tools.deathchain` with optional `{ playerName }`
- `tools.cooldowns` with optional `{ encounterId }`
- `tools.trashroute` with optional `{ raidId }`
- `tools.trashfarm`
- `tools.pulldiscipline`
- `tools.strategyapproval` with optional `{ raidId }`
- `tools.signupforecast` with optional `{ raidId }`
- `tools.improvement` with optional `{ playerName }`
- `tools.farmstatus` with optional `{ raidId, encounterId }`
- `tools.looteconomy`
- `tools.bossqachecklist` with optional `{ raidId, encounterId }`
- `tools.officerdashboard` with optional `{ raidId, encounterId }`
- `tools.smarttodo` with optional `{ raidId, encounterId }`
- `tools.raidcompleteness` with optional `{ raidId }`
- `tools.officerpackv2` with optional `{ raidId }`
- `tools.trustv2` with optional `{ playerName }`
- `tools.raidtimeline` with optional `{ sessionId }`
- `tools.rosterchurn` with optional `{ sessionId }`
- `tools.wishlistconflicts` with optional `{ raidId }`
- `tools.autorecap` with optional `{ sessionId }`
- `tools.confidencegate` with optional `{ encounterId }`
- `tools.annotations` with optional `{ surface, key }`
- `tools.navhub`
- `tools.routesmoke`
- `tools.importpreview` with optional `{ raidId }`
- `tools.datasize`
- `tools.raidlock`
- `tools.gargulcorrelation`
- `tools.benchoptimizer` with optional `{ raidId }`
- `tools.strategyhistory` with optional `{ encounterId }`
- `tools.absencestreaks`
- `tools.wishlistaging`
- `tools.evidencev2` with optional `{ raidId, encounterId }`
- `tools.changelog`
- `tools.commandfavorites` with optional `{ slot, routeId }`
- `tools.commandqueue` with optional `{ raidId, encounterId }`
- `tools.raidhealth` with optional `{ raidId }`
- `tools.enhancements` with optional `{ playerName }`
- `tools.resolvedqueue` with optional `{ raidId }`
- `tools.assignv2` with optional `{ encounterId }`
- `tools.playerfilters` with optional `{ playerName, raidId, days }`
- `tools.reviewinbox` with optional `{ sessionId }`
- `tools.decisionhistory`
- `tools.progressionready` with optional `{ raidId, encounterId }`
- `tools.datafreshness`
- `tools.rolecheatsheet` with optional `{ encounterId, classFile, role }`
- `tools.exportvariants` with optional `{ sessionId }`
- `tools.svguard`
- `tools.bossdatascore` with optional `{ raidId, encounterId }`
- `tools.bisintel` with optional `{ playerName, raidId }`
- `tools.lootcouncilv2` with optional `{ itemId }` or `{ itemValue }`
- `tools.timelinev2` with optional `{ sessionId }`
- `tools.riskradar`
- `tools.assignmentack` with optional `{ encounterId }`
- `tools.phasechecklist` with optional `{ encounterId }`
- `tools.rolecheatsheetv2` with optional `{ encounterId, classFile, role }`
- `tools.repairinbox` with optional `{ raidId }`
- `tools.syncv3` with optional `{ raidId }`
- `tools.compactmode`
- `tools.demoharness`
- `tools.rolemode` with optional `{ mode }`
- `tools.pullbroadcast` with optional `{ raidId, encounterId }`
- `tools.guidereality` with optional `{ encounterId }`
- `tools.syncprivacy` with optional `{ raidId, privacyLevel }`
- `tools.watchdog`
- `tools.fixfirst` with optional `{ raidId, encounterId }`
- `tools.personalcoach` with optional `{ playerName, encounterId }`
- `tools.tradesafety` with optional `{ itemId }` or `{ itemValue }`
- `tools.voicescript` with optional `{ encounterId }`
- `tools.demotour`
- `tools.regression` with optional `{ raidId, encounterId }`
- `tools.autofix` with optional `{ raidId, encounterId }`
- `tools.whiteboard` with optional `{ encounterId }`
- `tools.raidnightmode` with optional `{ raidId }`
- `tools.syncdiff`
- `tools.wishlisttemplates` with optional `{ templateId, playerName, raidId }`
- `tools.lootdrama2` with optional `{ itemId }` or `{ itemValue }`
- `tools.profiler`
- `tools.socialmemory` with optional `{ playerName }`
- `tools.qadashboard` with optional `{ raidId }`
- `tools.coreraiders`
- `tools.bossprogress` with optional `{ raidId }`
- `tools.assignmentdiff` with optional `{ encounterId }`
- `tools.accountability`
- `tools.postreport` with optional `{ sessionId }`
- `tools.timelinebar` with optional `{ encounterId }`
- `tools.syncpack` with optional `{ raidId }`
- `tools.cache`
- `tools.officernotes` with optional `{ kind, key, playerName, encounterId }`
- `tools.compare` with optional `{ leftRaidId, rightRaidId }`
- `tools.personalprep`
- `tools.timeline` with optional `{ encounterId }`
- `tools.pullreplay` with optional `{ encounterId }`
- `tools.assignsuggest` with optional `{ encounterId }`
- `tools.comp` with optional `{ encounterId }`
- `tools.autofill` with optional `{ encounterId }`
- `tools.raidplan` with optional `{ raidId }`
- `tools.heatmap`
- `tools.lootpriority` with optional `{ itemId }` or `{ itemValue }`
- `tools.practice` with optional `{ encounterId }`
- `tools.postraid` with optional `{ sessionId }`
- `tools.dataeditor` with optional `{ encounterId, abilityId, field }`
- `tools.timers` with optional `{ encounterId }`
- `tools.validationmode` with optional `{ encounterId }`
- `tools.backup`
- `tools.sandbox`
- `tools.review`
- `tools.recorder`
- `tools.assignments` with optional `{ encounterId }`
- `tools.strategy` with optional `{ encounterId }`
- `tools.prepull` with optional `{ encounterId }`
- `tools.pullplan` with optional `{ encounterId }`
- `tools.modelcal` with optional `{ encounterId }`

Navigation rules:

- Prefer `Addon:NavigateToRoute(routeId, params)` from buttons, slash commands, and search results.
- Use `{ replace = true }` for in-place refreshes after saving settings, toggles, notes, tags, or recorder state.
- Boss-guide section tabs use `boss.guide` with a different `section` parameter and should not create duplicate dialogs.
- `BeginMainTab` pages should pass `Addon:MainRouteOptions(defaultRouteId, options, params)` so breadcrumbs and header selection stay correct.

## Raid Memory

Implementation: `Core\RaidMemory.lua`.

Account-wide data lives under `TbcRaidCoachDB.profile.raidMemory`:

- `players`
  - Keyed by normalized `Player-Realm`.
  - Stores display name, class, first/last seen, joins, tags, notes, loot count, roll stats, recent rolls, latest gear snapshot, gear history.
  - Gear snapshot rendering uses `Core\Operations.lua` enhancement-name helpers and `Data\EnhancementNames.lua` for common TBC enchant IDs.

- `sessions`
  - Recorded raid sessions keyed by generated session ID.
  - Stores instance, raid ID, players, loot references, boss attempts, boss kills, rolls, first mob kill, last boss kill, clear timer inputs.

- `wishlistPresets` / `wishlistPresetOrder`
  - Reusable wishlist/BiS presets saved from one player's wishlist and applied to another player.

- `backups` / `backupOrder`
  - Short portable backup snapshots generated by `ExportRaidMemoryBackup()`.
  - These include local player tags, wishlist entries, and validation notes. Full raid history remains in SavedVariables.

- `enhancementNames`
  - User overrides for enchant/gem display names by `kind:id`.

- `officerNotes`
  - Private player and encounter notes under Raid Memory; not included in officer sync packs.

- `itemCacheResolver`
  - Last item/gem cache resolver counts, per-source pending details, display-missing counts, and timestamp.

- `itemCacheNames` and `itemCacheNameOrder`
  - Bounded addon-local item/gem display-name fallback cache populated from local logs, client cache, and peer sync.

- `sessionOrder`
  - Recency ordering for sessions.

- `lootLog` and `lootOrder`
  - Tracked loot awards from English loot chat, Gargul hooks, or Gargul import.
  - Entries are enriched with item ID, boss/source, drop rate, encounter ID, cost/trade metadata.

- `bossKills` and `bossKillOrder`
  - Aggregate kill counts by encounter ID for expected-vs-actual item RNG.

- `rollLog` and `rollOrder`
  - Parsed `/roll` system messages.

- `wishlist` and `wishlistOrder`
  - Account-wide wishlist/soft reserve entries keyed by normalized player plus item ID.
  - Entries store item ID/name/link, player, note, priority, added/updated timestamps.

Account-wide `profile.productivity` stores:

- `routeFavorites` and `routeFavoriteOrder`
  - Pinned pages shown on Today and More.

- `recentRoutes`
  - Recent route history shown on Today and More.

Per-character data includes `charDB.currentRaidMemorySessionId` and `charDB.lastEncounterId`.

Key Raid Memory flows:

- Roster capture:
  - `RecordRaidMemoryRoster(reason)` scans group/raid, creates session if needed, updates players, warns for toxic/avoid tags, queues gear snapshots.

- Loot capture:
  - `RecordLootFromChat(message)` parses English loot messages.
  - `RegisterGargulLootHooks()` listens to Gargul item-awarded/edit events.
  - `ImportRecentGargulAwards(hours)` imports Gargul history.
  - `ApplyLootIntelToEntry` enriches entries with generated loot source metadata.

- Boss attempts:
  - `FinishPullTracking(success)` calls `RecordRaidMemoryPull(pull)`.
  - Successful `ENCOUNTER_END` calls `RecordRaidMemoryBossKill(encounter)`.

- Clear timer:
  - `RecordRaidMemoryMobKill(destGUID, destName)` stores first hostile NPC death in the raid session.
  - Session detail computes clear time from first mob kill to last boss kill/session end.

- Rolls:
  - `CHAT_MSG_SYSTEM` routes to `RecordRaidMemoryRoll(message)`.
  - Standard 1-100 rolls are preferred for profile roll average; custom ranges remain in recent history.

- Gear snapshots:
  - `QueueRaidMemoryGearScan` schedules nearby inspectable raid members.
  - `INSPECT_READY` routes to `HandleRaidMemoryInspectReady`.
  - `CaptureRaidMemoryUnitGear` stores item links with enchant and gem IDs parsed from item strings.
  - Constraint: WoW only allows exact gear snapshots for inspectable nearby players; saved latest snapshot is used later when they are offline.

- Intelligence and reporting:
  - `GetRaidMemoryRosterCompare()` compares current/latest roster against the previous recorded session.
  - `GetRaidMemoryPlayerReliability()` scores local reliability from attendance, tags, loot sample, and gear snapshot availability.
  - `GetRaidMemoryBossFarmRows()` aggregates boss kills, wipes, durations, and common loot.
  - `GetRaidMemoryLootFairnessRows()` sorts players by loot-per-attended-raid.
  - `GetRaidMemoryPlayerGearChecks()` flags likely missing enchants, won-but-not-equipped items, and wishlist status.
  - `GetRaidMemorySessionExportLines()` builds a chat-friendly raid report.

## Loot Intelligence

Implementation:

- `Data\LootTables.lua`
- `Core\LootIntel.lua`
- `tools/generate-loot-tables.mjs`

Data sources:

- That's My BIS Burning Crusade loot CSV.
- Wowhead-derived TBC item cache/drop statistics through the generator.

Do not hand-edit `Data\LootTables.lua`. Regenerate it with:

```sh
node tools/generate-loot-tables.mjs
```

Current generated data shape:

- `Addon.lootByItemId[itemId]`
  - Item name, quality, URL.
  - `sources` with raid ID/name, source name/kind, encounter ID when boss mapped, drop rate/count/outOf when matched.

Features:

- Item tooltip hook for `GameTooltip`, `ItemRefTooltip`, and shopping tooltips.
- `/coach loot <item>` prints source, expected drop rate, actual raid drops/kills, wishlist/soft reserve owners, and tracked winners.
- Hoverable loot icons use `UI.CreateLootItemButton` and native `GameTooltip:SetHyperlink`; new loot UI should pass real `itemId`/`itemLink` instead of text-only item names.
- `tools.lootdecision` provides the icon-first item decision card with source, expected rate, actual raid rate, wishlist owners, and tracked winners.
- `tools.lootatlasv2` reuses the hoverable icon grid with token, recipe, weapon, armor, phase, wanted, dropped, unwon, and bad-RNG filters.
- `tools.lootcouncilv2` combines the latest epic drop or searched item with icon/tooltip rows, who-needs-this ranking, prior winners, decision context, and receipts.
- Raid Memory RNG snapshot compares sourced expected drop rate with actual recorded drops per tracked boss kill.

Known limitation:

- Actual drop-rate math is reliable only from the point boss kills are tracked by this addon version onward.
- Old Gargul loot can show winners but is not forced into ambiguous boss attribution.

## Officer UX Layer

Implementation:

- Most row providers live in `Core\Operations.lua`; learned timer rows live in `Core\AbilityTimers.lua`; special warning rows live in `Core\SpecialWarnings.lua`:
  - `GetUnifiedOfficerDashboardRows`
  - `GetSmartTodoRows`
  - `GetRaidCompletenessRows`
  - `ExportOfficerPackV2` / `ImportOfficerPackV2` / `GetOfficerPackV2Rows`
  - `GetPlayerTrustV2Rows`
  - `GetRaidNightTimelineRows`
  - `GetRosterChurnRows`
  - `GetLootWishlistConflictRows`
  - `GetAutoRaidRecapRows`
  - `GetEncounterConfidenceGateRows`
  - `SetOfficerAnnotation` / `GetOfficerAnnotationRows`
  - `GetNavigationHubRows`
  - `GetRaidFlowAutopilotRows`
  - `SetAutoOpenLootDecisionEnabled` / `MaybeAutoOpenLootDecision` / `GetAutoOpenLootDecisionRows`
  - `GetPendingLootDecisionSummary` / `GetPendingLootDecisionRows` / `MarkLootDecisionQueueReviewed`
  - `SaveStrategyVersion` / `GetStrategyVersionRows`
  - `GetRosterHealthRows`
  - `GetGearChangeHistoryRows`
  - `GetBossPullAutopsyRows`
  - `GetLootDramaPreventionRows`
  - `GetRaidSplitPlannerRows`
  - `GetOfficerRecapWriterRows`
  - `GetLiveBossCalloutRows`
  - `GetDataFixQueueRows`
  - `GetRaidTimelineReplayRows`
  - `GetRaidNightCommandQueueRows`
  - `GetWonItemAdoptionRows`
  - `GetBossTimerAccuracyRows`
  - `GetObservedAbilityTimerRows` (`Core\AbilityTimers.lua`)
  - `GetSpecialWarningRows` (`Core\SpecialWarnings.lua`)
  - `SavePullReadySnapshot` / `GetPullReadySnapshotRows`
  - `RecordLootDecisionReceipt` / `GetLootDecisionReceiptRows`
  - `GetPlayerReliabilityTrendRows`
  - `GetBossFarmDriftRows`
  - `GetRaidPaceCoachRows`
  - `GetOfficerNoteTemplateRows` / `ApplyOfficerNoteTemplate`
  - `GetRaidSessionComparisonRows`
  - `GetAssignmentMemoryQualityRows`
  - `GetRaidHealthScoreRows`
  - `ResolveOfficerQueueItem` / `GetResolvedOfficerQueueRows`
  - `GetEnhancementResolverRows`
  - `GetPlayerProfileFilterRows`
  - `GetRaidReviewInboxRows`
  - `GetOfficerDecisionHistoryRows`
  - `GetProgressionReadinessRows`
  - `GetDataFreshnessRows`
  - `GetClassRoleCheatSheetRows`
  - `GetReportExportVariantRows`
  - `GetSavedVariablesGuardRows`
  - `GetBossDataConfidenceScoreRows`
  - `GetBiSWishlistIntelligenceRows`
  - `GetLiveLootCouncilV2Rows`
  - `GetRaidNightTimelineV2Rows`
  - `GetPlayerRiskRadarRows`
  - `SetAssignmentAcknowledgement` / `GetAssignmentAcknowledgementRows`
  - `GetPhasePullChecklistRows`
  - `GetRoleCheatSheetV2Rows`
  - `GetDataRepairInboxRows`
  - `ExportOfficerSyncPackV3` / `ImportOfficerSyncPackV3` / `GetOfficerSyncV3Rows`
  - `SetCompactRaidModeEnabled` / `GetCompactRaidModeRows`
  - `GetDemoHarnessRows`
  - `SetRoleHomeMode` / `GetRoleHomeModeRows`
  - `BuildPullReadinessBroadcastLines` / `BroadcastPullReadinessSummary` / `GetPullReadinessBroadcastRows`
  - `GetObservedGuideRealityRows`
  - `SetOfficerSyncV3PrivacyLevel` / `GetOfficerSyncPrivacyRows`
  - `RecordRuntimeWatchdogEvent` / `GetRuntimeWatchdogRows`
  - `GetFixFirstRows`
  - `GetPersonalWeaknessCoachingRows`
  - `RecordLootTradeSafetyEvent` / `GetLootTradeSafetyRows`
  - `BuildRaidLeadVoiceScriptLines` / `SendRaidLeadVoiceScript` / `GetRaidLeadVoiceScriptRows`
  - `SetFirstRunDemoTourAction` / `GetFirstRunDemoTourRows`
  - `RunEncounterRegressionSimulator` / `GetEncounterRegressionRows`
  - `RefreshBossDataAutoFixSuggestions` / `ApplyBossDataAutoFixSuggestion` / `ApplyFirstBossDataAutoFixSuggestion` / `GetBossDataAutoFixRows`
  - `SetAssignmentWhiteboardSlot` / `GetAssignmentWhiteboardRows`
  - `SetRaidNightModeEnabled` / `GetRaidNightModeRows`
  - `PreviewOfficerSyncPackDiff` / `GetOfficerSyncPackDiffRows`
  - `BuildWishlistTemplateItems` / `ApplyWishlistTemplate` / `GetWishlistTemplateRows`
  - `GetLootDramaPreventionV2Rows`
  - `RecordProfilerEvent` / `RecordProfilerRouteOpen` / `ClearPerformanceProfiler` / `GetPerformanceProfilerRows`
  - `SetSocialMemoryEvidence` / `GetSocialMemoryRows`
  - `GetFullQADashboardRows`
  - `GetRaidLockoutPlannerRows`
  - `GetFirstTimeRaiderAssistantRows`
  - `GetPerfectUXSuiteRows`
- UI routes live in `UI\ReviewTools.lua` and are dispatched by `UI\Encyclopedia.lua`.
- Command palette rows live in `Core\Operations.lua`; productivity descriptors live in `Core\Productivity.lua`; slash commands live in `Core\SlashCommands.lua`.
- Saved data lives under `profile.raidMemory.officerAnnotations`, `profile.raidMemory.officerPackV2`, `profile.raidMemory.strategyVersions`, `profile.raidMemory.lootDecisionOpens`, `profile.raidMemory.pullReadySnapshots`, `profile.raidMemory.lootDecisionReceipts`, `profile.raidMemory.officerNoteTemplates`, `profile.raidMemory.resolvedOfficerQueue`, `profile.raidMemory.assignmentAcknowledgements`, `profile.raidMemory.officerPackV3`, `profile.raidMemory.runtimeWatchdog`, `profile.raidMemory.lootTradeSafety`, `profile.raidMemory.demoTour`, `profile.raidMemory.regressionSimulator`, `profile.raidMemory.dataAutoFixQueue`, `profile.raidMemory.assignmentWhiteboard`, `profile.raidMemory.syncPackDiffs`, `profile.raidMemory.socialMemory`, `profile.raidMemory.captureGoals`, `profile.raidMemory.timerCalibration`, `profile.raidMemory.observedAbilityTimers`, `profile.raidMemory.specialWarnings`, `profile.raidMemory.mechanicCalibration`, `profile.raidMemory.encounterTimerEvidence`, `profile.raidMemory.customEncounterTimers`, `profile.raidMemory.timerReplayHarness`, `profile.raidMemory.timerNoiseAutopilot`, `profile.raidMemory.wipeRootCauses`, `profile.raidMemory.bossDataDiffs`, `profile.raidMemory.exportSnippets`, `profile.raidMemory.inspectionQueue`, `profile.raidMemory.mechanicOwnership`, `profile.raidMemory.farmAutomation`, `profile.raidMemory.improvementPacks`, `profile.raidMemory.assignmentConflicts`, `profile.raidMemory.pullRealityComparisons`, `profile.raidMemory.bestKillReplays`, `profile.raidMemory.mechanicFailures`, `profile.raidMemory.pullAutoGate`, `profile.raidMemory.lootUpgradePreview`, `profile.raidMemory.bossDataSourceAudit`, `profile.raidMemory.autopilotV2`, `charDB.timerAbilityOptions`, `profile.productivity.autoOpenLootDecision`, `profile.productivity.roleHomeMode`, `profile.productivity.syncV3PrivacyLevel`, `profile.productivity.raidNightMode`, `profile.productivity.nextThirty`, and `profile.productivity.profiler`.

Design intent:

- These pages consolidate the growing toolset into one officer flow instead of adding more disconnected pages.
- New analytics should be exposed as clickable row providers first, then surfaced in Officer Dashboard, Smart TODO, Navigation Hub, command palette, and search.
- The 1.24.0 assistant group adds Raid Autopilot, Loot Decision Queue, Strategy Versions, Roster Health, Gear Changes, Pull Autopsy, Loot Drama Prevention, Raid Split Planner, Officer Recap Writer, Live Boss Callouts, Data Fix Queue, and Timeline Replay.
- The 1.25.0 assistant group adds Command Queue, Won Item Adoption, Timer Accuracy Audit, Pull-Ready Snapshot Export, Loot Decision Receipt, Reliability Trend, Boss Farm Drift, Raid Pace Coach, Officer Note Templates, Session Comparison, Assignment Memory Quality, and Raid Health Score.
- The 1.26.0 assistant group adds Enhancement Name Resolver, Resolved Officer Queue, Boss Assignments V2, Loot Atlas V2, Player Profile Filters, Raid Review Inbox, Officer Decision History, Progression Readiness, Data Freshness, Class Role Cheat Sheets, Export Variants, and SavedVariables Guard.
- The 1.27.0 assistant group adds Boss Data Score, BiS Intelligence, Loot Council V2, Timeline V2, Player Risk Radar, Assignment Acknowledgements, Phase Pull Checklist, Role Cheat Sheet V2, Data Repair Inbox, Officer Sync v3, Compact Raid Mode, and Demo Harness.
- The 1.28.0 assistant group adds Role Home Mode, Pull Readiness Broadcast, Observed Guide Reality, Sync v3 Privacy, Raid Error Watchdog, Fix First, Personal Weakness Coach, Loot Trade Safety, Raid Lead Voice Script, and First-Run Demo Tour.
- The 1.29.0 assistant group adds Full In-Game QA, Encounter Regression Simulator, Boss Data Auto-Fix, Assignment Whiteboard, Raid Night Mode, Sync Pack Diff, Wishlist Templates, Loot Drama V2, Performance Profiler, and Social Memory.
- The 1.30.0 assistant group adds Live Recorder Capture Goals, Observed Timer Calibration, Wipe Root-Cause Classifier, Next 30 Seconds, Boss Data Diff Review, External Export Helpers, Readiness Inspection Queue, Mechanic Ownership Matrix, Boss Farm Automation, and Post-Raid Improvement Pack.
- The 1.31.0 assistant group adds Assignment Conflict Detector, Ideal vs Real Pull, Best Kill Replay, Consumable Buff Truth, Mechanic Failure Ownership, Pull Readiness Auto-Gate, Raid Lead Timeline Overlay, Loot Upgrade Preview, Boss Data Source Audit, and Raid Night Autopilot v2.
- The 1.32.0 assistant group adds safe in-raid route fallback, queue-only loot decision capture, smaller top combat/timeline overlays, Raid Lockout Planner, First-Time Raider Assistant, and Perfect UX Suite.
- The 1.33.0 assistant group adds queue logging on by default, explicit pending/reviewed state for queued epic loot, Live Raid queue cards, Smart TODO/officer dashboard/autopilot/command queue surfacing, and `/coach autoloot reviewed`.
- The 1.34.0 assistant group adds simplified goal-based Home/Tools navigation, hoverable `?` info icons on route cards/rows/raid tiles/boss rows, Simple nav and Gate cards settings, `/coach gates on/off/status`, and corrected `/coach pullgate` routing to the auto-gate page.
- The 1.35.0 assistant group makes `/coach` an Atlas-style open command that routes directly to the detected raid overview inside supported instances, while the Home header still opens the Command Center.
- The 1.41.15 assistant group simplifies the visible product shell to Today/Raids/Guild/More, makes `/coach` default to Today when no last page is restored, treats Raid Lead as a Today live workflow, moves history/player/loot management under Guild, and narrows More to settings, maintenance, search, and advanced tools.
- The 1.41.16 assistant group keeps Good/Reliable player tags as positive profile/board context only. Current raid warning rows and live toxic-player notifications are reserved for Toxic/Avoid risk tags.
- The 1.41.17 assistant group adds boss DPS training logs to compact pull evidence. Future pull reports retain per-player boss/add damage, DPS, active time, top spell, target split, pet attribution, training flags, interrupts, dispels, crowd-control breaks, and boss cast evidence; raid timelines, boss rows, player dossiers, and export reports surface these signals for guild-member coaching.
- The 1.42.0 assistant group adds learned ability timers for all mapped boss abilities. `RecordObservedAbilityTimerEvent` stores compact cast/start/create/aura evidence, learns local cast intervals, and feeds TRC next-cast estimates into timeline/timer/Next 30/guide surfaces.
- The 1.42.1 assistant group adds `Core\SpecialWarnings.lua` with 196 mapped combat-log early-warning rules across all TBC phases, a separate `specialEarlyWarnings` setting, compact logs under `profile.raidMemory.specialWarnings`, Timer Intelligence rows, and explicit WoW API caveats for visual-only ground mechanics and protected item use.
- The 1.43.0 assistant group adds `Data\EncounterTimers.lua`, `Core\EncounterScheduler.lua`, and `UI\TimerBars.lua`: static first-pull schedules, combat-log duration target bars, DBM/BigWigs timer mirroring, draggable normal/urgent timer anchors, `/coach timerbars`, `showEncounterTimerBars`, and compact `profile.raidMemory.encounterTimerEvidence` rows for future timer accuracy analytics.
- The 1.44.0 assistant group adds `Core\TimerIntelligence.lua`: enriched active timers with confidence/risk/owner/role/noise metadata, native coverage gap rows, timer overlap and push/hold advice, pull replay timer evidence, custom officer timers via `/coach raidtimer <seconds> <label>`, `timerNoiseBudget`, and `profile.raidMemory.customEncounterTimers`.
- The 1.45.0 assistant group adds `Core\NativeTimerProfiles.lua` and replacement-grade primitives: generated scaffold bars for every encounter from guide data, exact-vs-scaffold coverage scoring, trusted timer sync/recovery through `TIMER_START`/`TIMER_REQ`, timer cue alerts, per-ability timer options in `charDB.timerAbilityOptions`, `/coach pulltimer`, `/coach break`, and replacement-readiness rows in Timer Intelligence.
- The 1.46.0 assistant group adds `Core\BossModReplacement.lua`: exact timer factory rows, boss-module health scoring, timer replay harness reports, proximity/radar rows, mechanic mini-frame rows, post-pull timer accuracy review, timer noise autopilot recommendations, BigWigs migration rows, self-service role-pack rows, and distributed timer sync health rows. Timer sync recovery now uses deterministic helper-client responses, non-leader quorum for untrusted snapshots, small-group fallback, and leader deprioritization.
- The 1.47.0 assistant group adds `Core\ProductPerfection.lua`: a replacement-quality audit that scores boss-mod readiness, boss data quality, UI/runtime reliability, SavedVariables pressure, epic loot trust, live evidence capture, self-service role/leader load, raid history trust, and explicit WoW API caveats. Perfect UX starts with this score and Fix First now pulls the weakest perfection rows into the top priority list.
- The 1.48.0 assistant group adds `Core\MechanicCalibration.lua`: Archimonde Air Burst/Tears timing is learned from `/coach tears`, failure evidence from fall damage/death can be applied with `/coach tears failed`, accepted profiles sync through `MECH_CAL`, Timer Intelligence shows calibration rows/actions, and Product Perfection scores the adaptive timing confidence.
- The 1.49.0 assistant group expands `UI\KeybindHelper.lua` into a scrollable protected action palette and wires `protectedActionKey(s)` from `Core\SpecialWarnings.lua` through `Core\SmartCoach.lua` so Archimonde, Vashj, Naj'entus, Kael, and Teron alerts can glow the relevant click helper without automating protected actions.
- The 1.49.1 assistant group renames the visible product to DJ TBC Raid Assistant. Internal globals, SavedVariables, folder paths, and `/coach` aliases intentionally remain `TbcRaidCoach`/`TRC` compatible.
- The 1.49.2 assistant group fixes false raid-boss alerts and recorder pollution outside supported raid instances. Combat-log spell matching, active-encounter reuse, external timer ingestion, boss-message timers, and encounter-start fallbacks now require current supported raid context or a matching boss/add NPC; Lurker Submerge mapping is narrowed to DBM's verified boss visual spell ID.
- The 1.49.3 assistant group prevents alert fan-out from stale boss context. `SubmitAlert`, timer cue alerts, encounter timer bars, live timeline bars, and raid-lead timeline overlays now reject raid-boss surfaces outside the matching supported raid; timer cues route through the single alert replacement/cooldown path instead of calling the overlay directly.
- The 1.49.4 assistant group hardens same-raid false positives. Spell-ID matching now requires boss/add NPC evidence unless the event belongs to the already-active encounter without contradictory NPC evidence, and leaving combat clears live active encounter state so boss timers/alerts cannot leak into following trash.
- The 1.49.5 assistant group simplifies live timer UX. Timer bars now render as one compact Next Mechanics stack with readable clock labels and action hints, while timer alert cues use simple Soon/Now text instead of second-by-second countdown replacement. Detailed source, confidence, owner, and risk data remains in Timer Intelligence.
- The 1.49.6 assistant group fixes Hydross pre-pull phase-swap false positives. Ability matching now supports optional required actor evidence, and Hydross phase-change alerts require Hydross actor evidence instead of accepting elemental spawn-in visuals from nearby Pure/Tainted Spawn conveyor mobs.
- The 1.49.7 assistant group adds the healer mana monitor. It tracks role-assigned or observed healers, last 5 observed casts, visible raid/party mana, inferred mana-potion cooldowns, and once-per-pull 75/50/25 average mana alerts, with optional raid-warning broadcast by leader/assistant.
- The 1.49.8 assistant group refines the healer mana panel's cast history to icon-first display: five spell icons with small seconds badges and hover tooltips for full spell names and exact timing.
- The 1.49.9 assistant group makes item-cache warnings actionable. The cache resolver now logs unresolved IDs by source, keeps gear/gem-only misses out of raid-start warnings, stores local/synced display-name fallbacks, and adds `/coach cache sync` plus a Sync Missing cache-page button.
- The 1.50.0 assistant group focuses the live raid surfaces for release: compact glass meter UI with adaptive columns and resize handles, healer/DPS views with throughput and mana runway, draggable overlay buttons, integrated boss-timer warnings, broader phase timer calibration across TBC raids, trash-farm fairness tracking, faster Today/Raids/More navigation, and robust boss-guide loot fallbacks.
- The 1.36.0 assistant group makes Raid Memory sessions raid-strict: sessions require a supported raid plus at least 10 recorded raid members, legacy party-sized or continent-labeled records are hidden from recorded raid history and attendance, and session names normalize to registered raid names.
- The 1.37.0 assistant group upgrades player UX: `/coach memory` player rows become a searchable/filterable/sortable visual raider index, and player profiles become fixed-left dossiers with tabbed right-side pages for overview, hoverable gear, loot, attendance, rolls, and notes.
- The 1.37.1 assistant group explicitly wires the main encyclopedia header close button through `Addon:CloseEncyclopedia()` so the `X`, minimap toggle-close, and tooltip/focus cleanup use the same close path.
- The 1.38.0 assistant group upgrades Home from a text/card hub into a raid-operations dashboard with a contextual hero, raid KPI cards, action tiles, Fix First, Live Raid, Loot Intelligence with hoverable item icons, Latest Raid, and footer shortcuts.
- The 1.39.0 assistant group upgrades the Raids route into a visual raid atlas with current-raid hero, phase filters, larger raid tiles, raid detail KPI/action dashboards, Bosses/Loot/Prep/Progress/Notes tabs, boss command cards, and hoverable loot strips.
- The 1.39.1 assistant group fixes raid atlas image visibility by rendering raid art on a visible artwork layer instead of behind the glass card backdrop.
- The 1.40.0 assistant group upgrades the Raid Lead tab into a full-width command deck with current raid/boss hero, KPIs, action tiles, Command/Pull Prep/Live Pull/Assignments/Loot/Review tabs, hoverable info icons, optional gate-aware readiness routing, and hoverable loot item rows where item data is available.
- The 1.40.1 assistant group makes Raid Lead command-deck panels internally scrollable when row lists exceed the visible space, and increases row fetch limits so loot, queue, assignment, and review panels can expose more entries without stretching the page.
- The 1.41.0 assistant group upgrades Tools into a toolbox dashboard with current raid/boss context, signal KPIs, workflow tiles, recommendation panels, loot/review/data/pinned sections, and a categorized Navigation Hub. High-use tool pages now share hero/action-strip UX for Command Queue, Raid Health, Boss Assignments V2, Loot Council V2, Raid Review Inbox, and Data Repair Inbox.
- The 1.41.1 assistant group changes raid-memory loot history to epic-awards-only. `RecordLootAward`, chat loot, Gargul award hooks/imports, loot decision queue rows, loot receipts, Gargul correlation, player loot counts, no-loot analysis, and sandbox loot reject non-epic items. Epic entries store `itemQuality`, `itemQualityRank`, `qualitySource`, `awardedBy`, `masterLooter`, `raidLeaderName`, and `lootMethod` when available.
- The 1.41.2 assistant group makes Gargul final awards authoritative. `RecordGargulLootAward` reads Gargul `AwardHistory`/`GL.ITEM_AWARDED` fields (`awardedTo`, `awardedBy`, `checksum`, `GDKPCost`, `BRCost`, `Rolls`) plus GDKP `Winner` fallback data, and `RecordLootAward` replaces recent temporary master-looter pickup rows with the final Gargul recipient instead of counting loot for the raid leader.
- The 1.41.3 assistant group adds `memory.raidrosters`, a raid-scoped roster browser. The Raid Lead Roster KPI now opens recorded raids first, then the selected raid's saved roster, while random player lookup remains available through the global header search and the Players page.
- The 1.41.4 assistant group turns the selected raid-roster summary cards into section tabs. `memory.raidrosters` preserves `sessionId` plus a `section` route param and swaps the content below between saved players, boss attempt cards, and hoverable epic loot winners.
- The 1.41.5 assistant group preserves the last active main dialog page across close/reopen. `CloseEncyclopedia` stores a captured main view, and `OpenEncyclopedia` restores that page, params, and scroll position before falling back to the default route on first open.
- The 1.41.6 assistant group fixes Live Raid stale context. `GetCurrentRaidMemorySession` now marks the saved session ended and clears the current pointer when the player is no longer in that supported raid, `GetContextHomeRoute` no longer auto-opens recent post-raid pages outside raid, and `ShowLiveRaidDashboardInFrame` renders a live dashboard inside supported raids or a Ready Room with latest-recorded panels outside raids.
- The 1.41.7 assistant group adds consolidated workflow hubs: `tools.pullprephub`, `tools.lootdesk`, `tools.rosterhub`, `tools.reviewhub`, and `tools.dataqahub`. Tools dashboard KPIs, Navigation Hub primary action strips, command palette/search rows, and slash shortcuts now route to these tabbed hubs first, while old detailed tool routes remain available for deep work.
- The 1.41.8 assistant group redesigns Raid Memory into a five-goal workspace: Dashboard, Raids, Players, Loot, and Reports. Old Intel/Council/Wishlist/Warnings/Attendance deep links remain routed but now render as modern hub or board pages. Recorded raid details are tabbed scorecards, Loot Memory merges council/wishlist/RNG/item ownership with hoverable icons, Warnings is a risk board, Attendance is a board/matrix, and Reports is an Export Studio.
- The 1.41.9 assistant group fixes roll and loot correctness for player memory. Gargul award correlation now annotates nearby system `/roll` rows with item, winner, and won/lost context; player profile Recent Rolls renders item-aware score cards. Raid Memory excludes enchanting materials such as Void Crystal/Nexus Crystal from tracked epic loot, and temporary master-looter/raid-leader pickup rows are kept only for Gargul reconciliation but hidden from player loot, item winners, no-loot, RNG, and boss-farm counts until Gargul finalizes the recipient.
- The 1.41.10 assistant group polishes the Player Dossier. Current raid/party players render a live `PlayerModel` avatar in the fixed left panel, historical/offline players keep the class-initial fallback, and the Gear tab's enchant+gem status badge is shortened to `Ench+Gems` so it fits inside the item card.
- The 1.41.11 assistant group adds recorded-raid wipe reports. Pull tracking now stores server timestamps and stable pull IDs, raid sessions keep capped compact `pullReports`, red boss rows with wipes route to `memory.wipereport`, and the report page explains root cause, first deaths, avoidable mechanics, top damage, and next-pull fixes with aggregate fallback for older raids.
- The 1.41.12 assistant group restructures historical raid analysis around individual pulls. Raid detail timelines show entered instance, first mob kill, and chronological boss pull rows; `memory.pullreport` opens kill or wipe analytics with boss max hit, average mitigation, crushing blows, raid DPS/HPS, top damage/healing buckets, boss loot, and Gargul disenchant flags that stay visible without counting as player loot.
- The 1.41.13 assistant group repairs saved-recorder confidence. `RecordLiveCombatEvent` stores combat-log flags, ignores player-owned casts/totems/pets/trash/helpers, keys future unknown spells by encounter/source/spell to avoid spell-ID collisions, and filters existing old noise from source audit, capture goals, and auto-fix. Saved SSC/Gruul evidence promoted real add NPCs and spell IDs for Hydross, Lurker, Leotheras, Karathress, Morogrim, Vashj, Maulgar, and Gruul. `tools/analyze-saved-recorder.mjs` audits current WoW SavedVariables and reports actionable unknowns separately from ignored legacy noise.
- Fresh recorded epic awards call `MaybeAutoOpenLootDecision`; it records a queue event and resolves item rarity from entry data/generated loot/item-link color/item cache, but it never navigates to `tools.lootdecision` automatically. Queue logging defaults on, can be disabled with `/coach autoloot off`, and epic awards remain visible in live/officer flows until marked reviewed.

## Player Profiles

Implementation:

- Data helpers in `Core\RaidMemory.lua`.
- UI in `UI\RaidMemory.lua`.

Access:

- Click a player row in `/coach memory`.
- Use `/coach profile <player>`.
- Use the Players page search, filters, and sort buttons to find current raiders, risk tags, no-loot players, low-attendance players, and stale gear snapshots.

Profile shows:

- Fixed left-side player dossier with class-colored avatar, tag, last seen, attendance, trust, loot, roll, and gear freshness cards.
- Right-side tab view for Overview, Gear, Loot, Attendance, Rolls, and Notes.
- Private tag/note.
- Last seen and last raid.
- Attendance count and percent.
- Missed recorded raids.
- Loot received.
- Wanted loot/wishlist entries and existing winners for those items.
- Roll average and recent rolls.
- Gear checks for likely missing enchants, won-but-not-equipped items, and wishlist completion.
- Latest known gear snapshot with a hoverable equipment grid, native item tooltips, quality-colored names, item icons, enchant/gem IDs, missing-enchant status, and click-through to `tools.lootdecision`.

Gear snapshot caveat:

- The addon can only capture gear for the player or nearby inspectable group/raid members.
- Gem names use `GetItemInfo` when cached; common TBC enchant IDs use `Data\EnhancementNames.lua`; unknown IDs fall back to readable ID labels and can be named with `/coach enhance`.

## Strategy And Assignments

Implementation:

- `Core\AssignmentSync.lua`
- `Core\StrategyIO.lua`
- `Data\StrategyProfiles.lua`
- `Data\AssignmentTemplates.lua`
- `UI\AssignmentBoard.lua`
- `UI\StrategyEditor.lua`
- `UI\RaidLeaderConsole.lua`

Features:

- Roster assignments saved per encounter/player.
- Assignment broadcast over addon comm prefix `TRC`.
- Strategy profile selection.
- Custom boss notes and custom strategy notes.
- TRC2 import/export for strategy state.
- Raid lead console shortcuts.

## Pre-Pull

Implementation:

- `Core\PrePull.lua`
- `Core\EncounterInsights.lua` pre-pull helpers.
- `UI\ReviewTools.lua` and boss guide entry points.

Features:

- Consumable/status checklist.
- Interactive manual check cards.
- Per-encounter pre-pull guidance.
- Integrated into main dialog flow.

## Live Recorder And Review

Implementation:

- `Core\EncounterInsights.lua`
- `UI\ReviewTools.lua`

Features:

- Optional live recorder for unknown spell IDs and NPC IDs.
- Recorder analysis screen.
- Raid-night review summary.
- Pull plan.
- Transition replay.
- Weakest encounter audit lines.

Use `/coach record on` during progression pulls when encounter data is incomplete.

## Model System

Implementation:

- `Data\ModelTuning.lua`
- `Core\EncounterInsights.lua`
- `UI\BossGuide.lua`
- `UI\ReviewTools.lua`

Features:

- Boss model shown on left side of guide.
- Stage/phase/actor buttons below model.
- Saved tuning overrides per boss/stage/focus.
- `/coach model <zoom|rotate|x|y|z|reset|open> <amount>` controls tuning.

## Validation And Tests

Implementation:

- `Core\Diagnostics.lua`
- `Core\HealthCheck.lua`
- `Core\ContentValidation.lua`
- `Tests\TestScenarios.lua`
- `Tests\Replay.lua`
- `Tests\DataAudit.lua`
- `TbcRaidCoach/VALIDATION.md`

Commands:

- `/coach health`
- `/coach selftest`
- `/coach audit`
- `/coach replay <boss> <mechanic>`
- `/coach replaywipe <boss>`
- `/coach verify <boss> <mechanic> <status> <note>`

Local verification from shell:

```sh
npx --yes luaparse <files>
node --check tools/generate-loot-tables.mjs
./build.sh
./release.sh
```

Full TOC parse helper:

```sh
node - <<'NODE'
const fs = require('fs');
const cp = require('child_process');
const files = fs.readFileSync('TbcRaidCoach/TbcRaidCoach.toc', 'utf8')
  .split(/\r?\n/)
  .map((line) => line.trim())
  .filter((line) => line && !line.startsWith('##') && !line.startsWith('#'))
  .map((line) => 'TbcRaidCoach/' + line.replace(/\\/g, '/'));
const missing = files.filter((file) => !fs.existsSync(file));
if (missing.length) {
  console.error('Missing TOC files:\n' + missing.join('\n'));
  process.exit(1);
}
cp.execFileSync('npx', ['--yes', 'luaparse', ...files], { stdio: 'inherit' });
console.log(`Parsed ${files.length} TOC Lua files.`);
NODE
```

## Build And Release

Scripts:

- `./build.sh`
  - Installs or links the addon into the WoW Anniversary AddOns folder.
  - Default path: `/Applications/World of Warcraft/_anniversary_/Interface/AddOns/TbcRaidCoach`.
  - Can use `WOW_ADDONS_DIR`.

- `./release.sh`
  - Creates zip in `dist/`.

Current build setup links the local addon folder into the WoW AddOns folder. After local edits, run `/reload` in-game.

## Saved Data Map

Account-wide profile fields include:

- `detailLevel`, `mainRole`, `encounterRole`, `position`.
- UI toggles and accessibility settings.
- `raidMemory`, including `officerAnnotations`, `officerPackV2`, `officerPackV3`, `assignmentAcknowledgements`, `routeSmoke`, `gargulCorrelation`, `officerChangelog`, `regressionSimulator`, `dataAutoFixQueue`, `assignmentWhiteboard`, `syncPackDiffs`, `socialMemory`, `assignmentConflicts`, `pullRealityComparisons`, `bestKillReplays`, `mechanicFailures`, `pullAutoGate`, `lootUpgradePreview`, `bossDataSourceAudit`, and `autopilotV2`.
- Frame positions and scale.
- Compatibility/sound/pre-pull/live-recorder settings.
- Overlay settings: `showPlayerRiskOverlay`, `showLiveTimelineBar`, `showRaidLeadTimelineOverlay`, `showHealerManaPanel`, `healerManaAlerts`, `healerManaRaidWarnings`, `playerRiskOverlayPosition`, `liveTimelineBarPosition`, `raidLeadTimelineOverlayPosition`, `healerManaPanelPosition`.
- Productivity route data: `productivity.raidNightLock`, `productivity.commandFavorites`, `productivity.autoOpenLootDecision`, `productivity.raidNightMode`, and `productivity.profiler`.

Per-character fields include:

- `assignments`.
- `customBossNotes`.
- `selectedStrategies`.
- `mechanicHistory`.
- `trustLog`, `deathLog`, `pullHistory`.
- `contentValidation`.
- `customStrategies`.
- `rosterAssignments`.
- `liveRecorder`.
- `prePullChecks`.
- `transitionReplayHistory`.
- `modelTuningOverrides`.
- `raidNightPlan`.
- `contextDockPosition`.
- `currentRaidMemorySessionId`.
- `lastEncounterId`.
- `setupComplete`.

Per-character additions:

- `bossDataEdits`.

When adding saved data:

1. Add defaults in `Core\Settings.lua`.
2. Prefer appending fields without migration churn.
3. Keep account-wide data in `profile` only when it should persist across characters.
4. Keep player-specific pull/assignment state in `char` when it is character-specific.

## Extension Guidelines

### Adding A New Encounter

1. Create `Encounters\<Raid>\<Boss>.lua`.
2. Register with `Addon:RegisterEncounter`.
3. Include `id`, `name`, `raidId`, aliases, NPC IDs, actors/stages/phases, abilities, role tips, damage/timing data.
4. Add the file to `TbcRaidCoach.toc` before `Data\EncounterDossiers.lua`.
5. Run `/coach audit` and full TOC parse.

### Expanding Existing Boss Data

1. Prefer editing the encounter file directly.
2. Add spell IDs in `abilities[].spellIds`.
3. Add stage/actor filters for councils and multi-phase fights.
4. Add role text, damage, timing, impact, during/trick guidance.
5. Use `/coach replay`, `/coach coverage`, `/coach damage`, and `/coach audit`.

### Adding A Main Dialog Tool

1. Add UI to an existing `UI\*.lua` module or a focused new module.
2. Use `Addon:BeginMainTab`.
3. Add command routing in `Core\SlashCommands.lua` if needed.
4. Add a header button only if it is high-use.
5. Avoid separate permanent dialogs unless WoW secure UI rules require it.

### Adding Raid Memory Fields

1. Extend `defaults.profile.raidMemory` in `Core\Settings.lua`.
2. Update `ensureMemory` and session initialization in `Core\RaidMemory.lua`.
3. Keep cap lists for unbounded logs.
4. Add UI in `UI\RaidMemory.lua`.
5. Update this file and `VALIDATION.md`.

### Adding Loot Data

1. Update `tools/generate-loot-tables.mjs`.
2. Regenerate `Data\LootTables.lua`.
3. Sanity-check item/source counts and boss mappings.
4. Do not hardcode large loot tables by hand.

### Adding Gear/Enchant Improvements

Current gear snapshot stores full item links plus enchant/gem IDs. Friendly names are shown when cached/generated/local names exist; unresolved IDs surface in `/coach enhancements`.

1. Add or generate more enchant/gem ID lookup data in `Data\EnhancementNames.lua`.
2. Resolve IDs in Raid Memory profile UI and `GetEnhancementResolverRows`.
3. Keep raw item links unchanged so older snapshots remain useful.

## Known Limitations

- WoW inspect data is available only for nearby inspectable players and can fail during combat/restricted moments.
- Loot RNG actual rates require boss kills tracked by the addon; older imported loot is conservative.
- Gargul integration is optional and depends on Gargul internals/events being available.
- Boss model rendering depends on WoW client model APIs and saved tuning.
- Live recorder only helps if enabled during real pulls.
- Observed Guide Reality and Personal Weakness Coach need local pull history; empty or old SavedVariables will show conservative placeholder rows.
- Loot Trade Safety records WoW trade-window events and latest tracked loot context; Gargul remains the award source of truth.
- Encounter Regression and Boss Data Auto-Fix are local QA helpers; they do not prove real boss tuning without live validation.
- Wishlist Templates are loot-name heuristic starter lists, not authoritative class-source BiS imports.
- Performance Profiler records route/event counters in SavedVariables; it is a lightweight in-game signal, not a frame-time profiler.
- Social Memory is private local evidence. It should be used as officer context, not as an automatically shared blacklist.
- Public drop-rate data is generated externally and may need refresh when sources change.
- Officer Sync v3 has Public, Officer, and Private scopes. Private exports include player tags, notes, wishlists, acknowledgements, and queue state; share Private only with trusted officers.

## Current High-Value Future Ideas

- Better Gargul roll/award correlation when Gargul exposes roll metadata.
- Boss-specific BiS recommendation packs from maintained class sources.
- Signed Officer Sync imports beyond the current local checksum/diff preview.
- Real frame-time sampling if WoW APIs or a safe local addon pattern can expose it without combat taint.
