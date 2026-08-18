# Live Validation Checklist

Run this in the WoW client after enabling `DJ TBC Raid Assistant`.

```text
/console scriptErrors 1
/reload
```

Core smoke tests:

```text
/coach health
/coach selftest
/coach audit
/coach review
/coach live
/coach memory
/coach raids
/coach intel
/coach council
/coach warnings
/coach wishlist
/coach profile Testplayer
/coach tag Testplayer toxic Test note
/coach tag Testplayer clear
/coach wish Testplayer 28830 DST soft reserve
/coach unwish Testplayer 28830
/coach raidexport
/coach raidexport csv
/coach raidexport attendance
/coach raidnote Validation note
/coach lootimport 12
/coach loot 28830
/coach plan kael
/coach transitions kael
/coach record status
/coach record open
/coach
/coach guide mother
/coach guide vashj
/coach guide kael
/coach coverage kael
/coach job illidan
/coach damage vashj
/coach replay mother fatal
/coach replay vashj charge
/coach replay kael pyro
/coach replaywipe mother
/coach keys
/coach prep
/coach minimal status
/coach quality
/coach compare ssc tk
/coach personalprep
/coach timeline kael
/coach assignboard
/coach strategy
/coach export bt
/coach settings
/coach validate
/coach report
/coach bossdatascore ssc
/coach bisintel Testplayer ssc
/coach lootcouncilv2 28830
/coach timelinev2
/coach riskradar
/coach phasechecklist kael
/coach rolesheetv2 kael healer
/coach repairinbox ssc
/coach cache
/coach cache sync
/coach syncv3 tk
/coach compactmode off
/coach demoharness smoke
/coach qadashboard run
/coach regression kael
/coach autofix refresh ssc
/coach whiteboard kael stage_1 Testplayer Validation slot
/coach raidnightmode on ssc
/coach raidnightmode off ssc
/coach syncdiff TRCOP3
/coach wishtemplate warrior_prot Testplayer ssc
/coach lootdrama2 28830
/coach profiler
/coach social Testplayer watch Validation evidence
```

Navigation checks:

1. Open `/coach` outside supported raids with no restored last page, or use the Today header button; confirm Today renders inside one main dialog as a dashboard with a hero, KPI cards, action tiles, Next Actions, Live Context, Loot Intelligence, Latest Raid, footer shortcuts, and Today, Raids, Guild, More, Back, and Search in the header.
2. Click Raids, open any raid, scroll down, open a boss row, then press Back; confirm the previous raid page restores its scroll position.
3. In a boss guide, click Overview, Mechanics, Role, Assignments, Loot, and Prep; confirm the left model stays fixed and only the right panel content changes.
4. Type `kael`, `vashj`, `28830`, `wishlist`, and a known player name into Search; press Enter and confirm each result opens in the same dialog.
5. Open Guild and switch Dashboard, Raids, Players, Loot, and Reports; confirm old Intel, Council, Warnings, Attendance, Wishlist, recorded raid detail, and player profile deep links still render inside the same dialog without spawning extra windows.
6. Open More, then Command Palette, Health, Personal Prep, Data Quality, Compare, Timeline, Pull Replay, Assignment Ideas, Timer Intelligence, Validation Mode, Backup, Sandbox, Settings, Diagnostics, Validation, History, Review, Assignments, Strategy, Pre-Pull, Recorder, Pull Plan, and Model Calibration from their commands or cards; confirm breadcrumbs route back through More.
7. Return Today after opening several pages; confirm the dashboard updates current raid, warnings, loot queue, latest history, and recommended action context instead of showing stale rows.
8. Open `/coach live`; confirm current raid/session, warnings, next bosses, and recent loot sections render without extra dialogs.
9. While already inside a supported raid instance, open Today; confirm the hero/KPIs are scoped to the detected raid, with a direct raid or boss guide action.
10. Run `/coach sandbox seed`, open Attendance, Players, Recorded Raids, and Loot, then run `/coach sandbox clear`; confirm fake rows disappear and real rows remain.
11. While inside a supported raid instance, open `/coach`; if context data is incomplete, confirm Today still renders with populated raid/ready-room actions instead of a blank screen.
12. Hover the `?` icon on Today boxes, More boxes, raid tiles, boss rows, and routed result rows; confirm the tooltip explains what the box is used for without opening another dialog.
13. Open Settings, toggle `Simple nav` off and back on; confirm Today/More can switch between the dashboard/default More hub and the legacy dense layouts.

1.38 Home Dashboard checks:

1. Open `/coach`, click Home, and confirm the hero, five KPI cards, four action tiles, Fix First, Live Raid, Loot Intelligence, Latest Raid, and footer shortcuts render without text overlap.
2. In a supported raid, confirm the hero uses current raid context and the primary button opens the current raid or active boss guide.
3. With pending epic loot, confirm Loot Intelligence shows hoverable item icons and links to the loot decision flow without auto-opening another dialog.
4. Click footer shortcuts for Raids, Players, Recorded, Loot, Tools, and Settings; confirm every route opens inside the same dialog and the header `X` still closes it.

1.39 Raid Atlas checks:

1. Open Raids and confirm the current-raid hero image, four KPI cards, phase filter buttons, and large raid tiles with raid images render without overlap.
2. Click All, Phase 1, Phase 2, Phase 3, Phase 4, and Phase 5; confirm the atlas filters in-place and every visible raid tile opens the raid detail page.
3. On a raid detail page, switch Bosses, Loot, Prep, Progress, and Notes; confirm each tab stays inside the same dialog and returns to the top.
4. On Bosses, confirm boss rows are whole-row clickable, show portrait, phase/setup/progress badges, and open the boss guide.
5. On Loot, hover item icons and confirm game item tooltips plus DJ TBC Raid Assistant loot intel appear; clicking an item opens the loot decision page.
6. On Progress and Notes, confirm rows route to recorded raid memory, farm status, weakness, strategy, officer pack, and completeness screens without opening duplicate dialogs.

1.40 Raid Lead Command Deck checks:

1. Open Raid Lead from the header and confirm it renders inside the main dialog as a full-width command deck with hero, KPIs, action tiles, and no extra popup.
2. Switch Command, Pull Prep, Live Pull, Assignments, Loot, and Review; confirm each tab stays inside the same dialog, preserves current raid/boss context, and starts at the top.
3. Hover `?` icons on the hero, KPI cards, action tiles, and panels; confirm each explains the surface.
4. Toggle gate surfaces off with `/coach gates off`, reopen Raid Lead, and confirm Pull Prep uses Readiness instead of Pull Gate cards/routes.
5. With pending epic loot, open the Loot section and confirm item rows show hoverable item icons/tooltips without auto-opening a loot decision dialog.
6. Seed or record enough queue/loot/review rows to exceed a panel, then confirm the panel keeps its fixed height and scrolls internally with the mouse wheel.

1.41 Tools Dashboard checks:

1. Open Tools from the header and confirm it renders as a toolbox dashboard with a context hero, Queue/Loot/Roster/Review/Data KPI cards, workflow action tiles, Recommended Now, Workflow Lanes, Loot Desk, Quality And Review, Pinned And Recent, and Last Recorded Raid panels.
2. Hover `?` icons on the Tools hero, KPI cards, workflow tiles, and Navigation Hub rows; confirm each explains the surface and no extra dialog opens.
3. Open Navigation Hub and switch Raid Night, Boss Prep, Loot, Roster, Review, Data, Setup, and All; confirm route counts update, the selected tab stays focused, and rows open inside the same dialog.
4. Open Command Queue, Raid Health, Boss Assignments V2, Loot Council V2, Raid Review Inbox, and Data Repair Inbox; confirm each starts with a visual hero plus related action tiles before the row list.
5. In Loot Council V2 and Raid Review Inbox, confirm item rows still show hoverable item icons/tooltips after the new headers.
6. Toggle Simple nav off in Settings and confirm the legacy dense Tools layout still renders for advanced users.

1.41.1 Epic Loot Tracking checks:

1. Loot or import a rare/common item; confirm it does not appear in Recorded Raids, player Loot Won, Loot Decision Queue, loot receipts, or no-loot calculations.
2. Loot or import an epic item through English loot chat or Gargul; confirm the winner appears in raid loot history, player profile loot, item winners, and post-raid review.
3. For the epic award, confirm the saved row includes item quality plus available `awardedBy`, `masterLooter`, `raidLeaderName`, and `lootMethod` context.
4. Run `/coach demoharness seed`; confirm sandbox loot examples are epic awards only.

1.41.2 Gargul Final Winner checks:

1. In master-loot mode, let the raid leader/master looter pick up an epic and confirm TRC initially records only a temporary loot-chat fallback if Gargul has not awarded it yet.
2. Award the same item through Gargul to another player; confirm the existing loot row, Loot Decision Queue row, loot receipt, player profile, item winner list, and recorded raid summary now show the Gargul `awardedTo` player instead of the raid leader.
3. Run `/coach gargulcorrelation import` after the award; confirm it does not create a duplicate row and the Gargul checksum/roll correlation stays attached to the final winner.
4. Edit the Gargul winner; confirm the same TRC loot row moves to the edited recipient and the old player loot count decreases.
5. Disable Gargul or miss the Gargul event; paste/observe the Gargul award chat (`[item] was awarded to Player for ... Congrats!`) and confirm it still records as `gargul_chat`.

1.41.3 Raid Lead Roster Flow checks:

1. Open Raid Lead and click the Roster KPI; confirm it opens a Raid Rosters list of recorded raids instead of the global Players index.
2. Click a recorded raid; confirm the page shows only that raid's saved roster, tagged players, and raid summary metrics.
3. Click Raid List and Raid Details from the roster page; confirm they return to the recorded-raid list and full recorded-raid detail page.
4. Click a player inside the selected raid roster; confirm it opens that player's profile, while random player search remains in the header Search box or Players page.

1.41.4 Raid Roster Section Tab checks:

1. Open Raid Lead, click Roster, then pick a recorded raid; confirm Players, Boss Kills, and Epic Loot cards behave like tabs.
2. Click Players; confirm the tagged-player and saved raid roster section renders below the cards.
3. Click Boss Kills; confirm boss attempt cards render below with kills, wipes, average pull, average kill, and guide click-through.
4. Click Epic Loot; confirm hoverable epic loot item cards, winners, players without epic loot, and RNG snapshot render below.

1.41.5 Reopen Restore checks:

1. Open any deep page, for example Raid Lead, a player profile, a boss guide tab, or a selected raid roster section.
2. Scroll the page, close the main dialog with `X` or the minimap toggle, then open it again with `/coach` or the minimap button.
3. Confirm it returns to the same page with the same route params and restored scroll position instead of going back to Home.

1.41.6 Live Raid Ready Room checks:

1. Outside any supported TBC raid, open `/coach`; confirm it opens Home unless restoring a deliberately closed page, and does not auto-open Live Raid or a recent post-raid page.
2. Open `/coach live` outside a supported raid; confirm the page says No Live Raid Detected and shows Ready Room, Latest Recorded Raid, Latest Epic Loot, and Next Setup panels without claiming the last raid is live.
3. After leaving a supported raid, open Live Raid; confirm the old current session is ended/archived and only appears under Latest Recorded Raid.
4. Inside a supported raid with a 10+ player raid group, open Live Raid; confirm live roster, live warnings, boss board, loot desk, and live session panels are scoped to the detected raid.

1.41.7 Workflow Hub checks:

1. Open Tools and confirm Queue/Loot/Roster/Review/Data KPI cards route to the new consolidated Pull Prep, Loot Desk, Roster Hub, Raid Review Hub, and Data QA Hub pages.
2. Open Navigation Hub, switch Loot, Roster, Review, Boss Prep, Data, and All; confirm the first row of each section shows hub action tiles before the detailed route list.
3. Run `/coach lootdesk`, `/coach rosterhub`, `/coach reviewhub`, `/coach pullprep kael`, and `/coach dataqa ssc`; confirm each opens inside the same main dialog with hero, metrics, tabs, and rows.
4. In Loot Desk, switch Overview, Council, Atlas, History, and Safety; confirm item rows remain hoverable and section tabs do not open duplicate dialogs.
5. In Roster Hub and Raid Review Hub, confirm raw raid-memory entries show readable player/session labels instead of generic row labels.
6. In Pull Prep and Data QA, confirm no boss selected falls back to useful raid-scoped rows instead of a blank page.

1.41.8 Memory UX checks:

1. Open Memory and confirm the top Memory tabs are Dashboard, Raids, Players, Loot, and Reports only.
2. Open `/coach intel`, `/coach council`, `/coach wishlist`, Attendance, and Warnings; confirm each old deep link renders as a modern hub/board page inside the same dialog.
3. In Dashboard, confirm hero, KPI cards, action tiles, Needs Attention, Latest Raid, Recorded Raids, RNG Snapshot, and manual tagging sections render without raw text-only pages.
4. In Recorded Raids, open a raid and switch Summary, Timeline, Bosses, Loot, Roster, and Notes; confirm each section keeps one dialog, returns to the top on tab switch, and item icons remain hoverable.
5. In Loot Memory, switch Overview, Council, Wishlist, RNG, and Item; confirm Council and Wishlist no longer open separate old pages and item rows show hoverable icons.
6. In Player Risk Board and Attendance, confirm rows route to player profiles or raid sessions and every card has a hoverable `?` info icon.

1.41.9 Roll and loot correctness checks:

1. Record/import a Gargul award with nearby `/roll` messages, then open the winner and loser player profiles; confirm Recent Rolls shows the rolled item, score, final winner, and Won/Lost state.
2. Award or import an enchanting material such as Void Crystal or Nexus Crystal; confirm it does not appear on the player's Loot tab, item winners, raid loot count, or no-loot analysis.
3. Let the raid leader/master looter loot an epic before Gargul finalizes it, then import the Gargul award; confirm the temporary leader pickup is hidden from player loot and the final recipient receives the item.

1.41.10 Player Dossier polish checks:

1. Open a current raid or party player's profile; confirm the left dossier avatar renders the live character model.
2. Open an offline/historical player's profile; confirm the class-initial fallback still appears and has a clear tooltip.
3. Open the player Gear tab on a captured item with both enchant and gems; confirm the badge reads `Ench+Gems` and fits inside the card.

1.41.11 Recorded wipe report checks:

1. Record a boss wipe, then open Memory -> Raids -> the recorded raid -> Bosses; confirm the boss row is red and says it opens the wipe report.
2. Click the red boss row; confirm Wipe Report opens with root cause, attempts/wipes/kills, first deaths, avoidable mechanics, top damage, and Fix Next Pull actions.
3. Open an older recorded raid that has wipe counts but no saved pull report; confirm it opens the same page with the aggregate-only fallback instead of a blank page.
4. From Raid Lead -> Roster -> selected raid -> Boss Kills, click a boss row with wipes; confirm it opens the same Wipe Report route.

1.41.12 Historical pull analytics checks:

1. Record a raid with at least one boss pull, then open Memory -> Raids -> the recorded raid -> Timeline; confirm it shows Entered instance, First mob kill, and chronological boss pull rows with start time, duration, Kill/Wipe, deaths, and report links.
2. Click a kill pull row; confirm Kill Report opens with boss max hit, inferred tank, average mitigation, crushing blows, raid DPS/HPS, top damage/healing, and boss loot.
3. Click a wipe pull row; confirm Wipe Report still opens with root cause, first deaths, avoidable mechanics, damage buckets, and Fix Next Pull.
4. Award an epic through Gargul with a disenchant/DE reason; confirm the boss report lists it as Disenchant and the player profile/no-loot counts do not treat it as won loot.

Combat-lockdown checks:

1. Open `/coach keys` out of combat and confirm the scrollable helper shows Survival, Encounter Items, Kael Weapons, and Teron Ghost sections.
2. Enter combat and run `/coach keys`; it should defer opening until combat ends.
3. Leave combat; the helper should open without script errors.
4. Confirm no new secure buttons are created during combat.
5. Trigger/practice Archimonde Air Burst, Vashj core, Naj'entus shield, Kael weapons, and Teron ghost warnings; if the helper was already open, the matching button should pulse.

Boss target checks:

1. Target or mouseover a supported Hyjal/BT boss.
2. Confirm the small `Guide` button appears near the target frame.
3. Click it and confirm the correct guide opens.

Raid testing:

1. Keep DBM or BigWigs enabled if normally used.
2. Run `/coach dbm coach` for Coach Only mode.
3. Record mechanics after real pulls:

```text
/coach verify mother fatal combat_log_tested Correct target alert and spread wording
/coach verify archimonde air combat_log_tested Tears alert fired on Air Burst
/coach verify vashj charge combat_log_tested Static Charge target alert and wording correct
/coach verify kael pyro combat_log_tested Shock Barrier and Pyroblast coaching correct
```

After each wipe:

```text
/coach wipe
/coach history
```

Recovery and support:

```text
/coach resetui
/coach report
```

Optional live data capture:

```text
/coach record on
Pull a boss
/coach record status
/coach record off
/coach review
```

Review-tool checks:

1. Open `/coach review`; confirm it stays inside the main encyclopedia dialog.
2. Open `/coach record open`; toggle recorder on/off and confirm the button state changes.
3. Open `/coach plan vashj`; use Back to return to the previous screen.
4. Open `/coach transitions illidan`; confirm the guide phase focus advances without script errors.
5. Open `/coach settings`; toggle `Minimal combat`, `Role-focused guide`, `Live recorder`, and `Interactive prep`.

1.27 officer checks:

1. Open `/coach bossdatascore ssc`; confirm raid-scoped rows show multiple SSC bosses and low scores route to QA/repair pages.
2. Open `/coach lootcouncilv2 28830`; confirm the item row uses a hoverable icon and links to Who Needs/Receipt context.
3. Save an assignment first, then run `/coach ack kael Testplayer accepted Validation`; confirm `/coach phasechecklist kael` shows acknowledgement rows.
4. Open `/coach syncv3 tk`; confirm the export renders, then only share it with trusted officers because it includes tags/notes/wishlists.
5. Run `/coach compactmode on` and `/coach compactmode off`; confirm the context dock, timeline bar, and risk overlay follow the mode.
6. Run `/coach demoharness seed`, `/coach demoharness smoke`, then `/coach demoharness clear`; confirm fake data is removable.

1.28 raid-operations checks:

1. Run `/coach homemode raidlead`, `/coach homemode lootmaster`, and `/coach homemode auto`; confirm `/coach` Recommended Now and `/coach homemode` change priority rows.
2. Open `/coach pullbroadcast print` and `/coach voicescript print`; confirm both print short, readable lines without opening extra dialogs.
3. Open `/coach reality kael`; confirm it shows guide timing/damage rows and observed pull evidence or conservative no-data rows.
4. Open `/coach syncprivacy public tk`, `/coach syncprivacy officer tk`, and `/coach syncprivacy private tk`; confirm export sizes/scopes differ on `/coach syncv3 tk`.
5. Run `/coach watchdog smoke`; confirm route smoke results and any route/model errors are visible on `/coach watchdog`.
6. Open `/coach fixfirst ssc`; confirm Smart TODO, watchdog, pull, loot, and data rows merge into one ranked list.
7. Open `/coach personalcoach Playername kael`; confirm repeated death/avoidable signals route to boss guide mechanics when pull history exists.
8. Open `/coach tradesafety 28830`; confirm the item row is hoverable and council/receipt/who-needs rows are included.
9. In a safe test trade window, open and close a player trade; confirm `/coach tradesafety` records partner and trade items.
10. Run `/coach demotour start`, `/coach demotour next`, and `/coach demotour complete`; confirm the current step and sandbox rows update.

1.29 QA/operations checks:

1. Run `/coach qadashboard run`; confirm it prints route smoke, regression, and auto-fix refresh results, then opens Full In-Game QA.
2. Open `/coach regression kael`; press Run Boss and confirm result rows route failures to Auto-Fix and passes to the boss guide.
3. Open `/coach autofix refresh ssc`; confirm suggestions route to Data Editor and Apply First prints a scoped result.
4. Open `/coach whiteboard kael`; save a slot, then confirm phase/actor/mechanic rows show the owner.
5. Toggle `/coach raidnightmode on ssc` and `/coach raidnightmode off ssc`; confirm compact mode/raid lock rows update.
6. Open `/coach syncdiff TRCOP3`; confirm checksum/invalid-pack warning rows render without importing anything.
7. Open `/coach wishtemplate warrior_prot Testplayer ssc`; confirm template item rows are hoverable loot cards.
8. Open `/coach lootdrama2 28830`; confirm council, social memory, receipt, and trade safety rows are combined.
9. Open `/coach profiler`, click several routes, then return and confirm route/event counters increment; Clear should reset them.
10. Run `/coach social Testplayer avoid Validation evidence`; confirm the player appears in Social Memory and player warnings/profile context.

1.30 raid-lead intelligence checks:

1. Run `/coach capturegoals refresh ssc`; confirm capture gaps render and route to Recorder, Auto-Fix, or Data Editor.
2. Run `/coach timercalibration refresh kael`; confirm observed/timing rows render even when no pull history exists.
3. Run `/coach wipecauses classify`; confirm recorded failed pulls classify by deaths, avoidable hits, assignments, or early wipe.
4. Toggle `/coach next30 on` and `/coach next30 off`; confirm the board shows live timers, dangerous mechanics, owners, and voice rows.
5. Run `/coach datadiff build tk`; confirm local boss data edits and open auto-fix suggestions render without being applied.
6. Run `/coach externalexport mrt kael` and `/coach externalexport weakaura kael`; confirm snippets are stored and visible as line rows.
7. Run `/coach inspectqueue refresh`; confirm missing/stale gear rows appear and current roster gear scans are queued when possible.
8. Run `/coach owner kael ability_pyroblast Player Backup Note`; confirm the ownership matrix shows owner/backup and Next 30 consumes it.
9. Run `/coach farmauto refresh ssc`; confirm boss farm/progression/unstable suggestions render and farm drift rows are included.
10. Run `/coach improvementpack build`; confirm the latest recorded raid gets per-player follow-up rows for loot, deaths, gear, and no-loot pressure.

1.31 live raid-lead UX checks:

1. Run `/coach assignconflicts run kael`; confirm missing owners, overloads, duplicate backups, and declined/pending acknowledgements route to ownership/ack pages.
2. Run `/coach pullreality build kael`; confirm guide timing/damage rows compare against latest pull evidence or show conservative no-data rows.
3. Run `/coach bestkill build kael`; confirm the cleanest recorded kill renders, or a no-kill placeholder appears without errors.
4. Run `/coach bufftruth scan kael`; confirm boss consumables and latest buff snapshot rows render in the main dialog.
5. Run `/coach failureowners refresh kael`; confirm avoidable hits/deaths map to owners when assignments exist, or show unassigned warnings.
6. Run `/coach pullgate evaluate kael`; confirm the verdict is `PULL READY`, `REVIEW BEFORE PULL`, or `HOLD PULL`.
7. Run `/coach leadtimeline on`; confirm the draggable overlay appears and follows boss context without spawning another dialog.
8. Run `/coach lootupgrade 28830 Playername`; confirm the item row is hoverable and player rows include wishlist/winner/latest gear context.
9. Run `/coach sourceaudit build ssc`; confirm source audit rows show spell ID, timing, damage, icon, observed-log, and edit coverage.
10. Run `/coach autopilotv2 start ssc`, `/coach autopilotv2 run ssc`, and `/coach autopilotv2 next ssc`; confirm the current step and rows update.

1.32 live UX checks:

1. Award or import an epic tracked item during combat; confirm no main dialog opens automatically and the item appears later in `/coach autoloot`.
2. Show a combat alert; confirm the top alert is compact, uses the smaller 1.32 footprint, and does not resize back to the old large panel.
3. Run `/coach lockouts ssc`; confirm local saved-instance rows, roster evidence, and the other-player lockout caveat render.
4. Run `/coach newraiders ssc`; confirm new or low-history players route to loot, role, and danger briefing pages.
5. Run `/coach perfectux kael`; confirm the hub links to lockouts, first-time raiders, pull gate, compact mode, confidence, and the existing officer tools.

1.33 loot queue checks:

1. Record or import an epic award, then open `/coach live`; confirm the Loot Queue line and card show the pending review count without opening a combat dialog.
2. Open `/coach smarttodo`, `/coach officerdashboard`, `/coach raidautopilot`, `/coach autopilotv2`, and `/coach commandqueue`; confirm pending queued loot appears as a selected action without opening a modal.
3. Open `/coach autoloot`, click `Reviewed`, or run `/coach autoloot reviewed`; confirm pending rows change to reviewed and the Live Raid pending count clears.

1.34 navigation UX checks:

1. Run `/coach gates off`; confirm Confidence Gate and Pull Gate cards/rows are hidden from rendered navigation surfaces while `/coach confidencegate kael` and `/coach pullgate evaluate kael` still open manually.
2. Run `/coach gates on`; confirm gate cards/rows render again.
3. Run `/coach pullgate evaluate kael`; confirm it opens Pull Readiness Auto-Gate, not the older Confidence Gate page.

1.35 current-instance opening checks:

1. While inside a supported raid instance, run `/coach`; confirm it opens that raid overview directly and the Back button returns to Home.
2. Leave supported raids and run `/coach`; confirm it opens Home instead of a blank or stale raid page.

1.36 Raid Memory session checks:

1. Join a five-player party outside a supported raid, open `/coach memory`, and click `Scan Now`; confirm no new Recorded Raids entry appears.
2. Join a supported raid with at least 10 players, open `/coach memory`, and click `Scan Now`; confirm the session appears with the registered raid name, not a continent name such as Eastern Kingdoms.
3. If old five-player or continent-labeled records exist in SavedVariables, open Recorded Raids, Attendance, player profiles, and raid filters; confirm those invalid sessions are not counted.

1.37 Player UX checks:

1. Open `/coach memory`, go to Players, and confirm the Raider Index renders visual player cards instead of a plain text list.
2. Use Search, Filters, and Sort; confirm each refresh preserves the selected query/filter/sort and does not open extra dialogs.
3. Click a player card; confirm the fixed left dossier stays visible while the right side scrolls and swaps between Overview, Gear, Loot, Attendance, Rolls, and Notes tabs.
4. Hover gear and loot item icons in the player profile; confirm native item tooltips appear and item cards can route to loot decision intel.
5. Add and clear a tag/note from the Notes tab; confirm the left dossier and Raider Index badges update after route refresh.

1.37.1 Header close checks:

1. Open `/coach`, click the header `X`, and confirm the main dialog closes.
2. Reopen from the minimap button, click the minimap button again, and confirm it closes through the same path.
3. Focus the header Search box, click `X`, reopen `/coach`, and confirm the Search box is not still focused.

1.41.13 saved-recorder confidence checks:

1. Run `node tools/analyze-saved-recorder.mjs` from the repo; confirm saved TbcRaidCoach files report actionable unknown spells/NPCs separately from ignored noise.
2. For the current local SavedVariables, confirm the audit reports `0 actionable` unknown spells and NPCs after filtering old player/totem/trash/helper rows.
3. Run `/coach sourceaudit build ssc` and `/coach capturegoals ssc`; confirm recorder unknown spell/NPC counts no longer include old totems, player casts, SSC trash, or open-world leftovers.
4. During a future raid, keep Live Recorder on and confirm new unknown spell rows have a real NPC source and do not merge player spells with boss/add spells sharing the same spell ID.
5. Open Hydross, Lurker, Leotheras, Karathress, Morogrim, Vashj, Maulgar, and Gruul guides; confirm the newly mapped adds/spells appear as boss-relevant actors/mechanics and model views still frame correctly.

1.41.17 boss DPS training checks:

1. Record a supported boss kill or wipe, open the pull report, and confirm Boss DPS Avg, Training Flags, Interrupts, and Dispels metric cards populate when combat-log evidence exists.
2. In the pull report, confirm Boss DPS Training Log shows per-player DPS, total damage, active time, top spell, target split, pet damage when attributed, and a coaching note.
3. Open the recorded raid Timeline and Bosses tabs; confirm boss rows show latest boss DPS, top boss-damage player, and training flag count.
4. Open a player dossier for a raider from that pull; confirm the Overview shows Boss DPS, Training, and Boss DPS Training History rows that click back to the exact pull report.
5. Run `/coach raidexport` or Post-Raid Report Export; confirm boss lines include compact boss-DPS and training-flag summaries.

1.42.1 learned timer and special early-warning checks:

1. On any mapped boss, let the same cast/start/create/aura mechanic happen at least twice; open `tools.timers` or `tools.timercalibration` and confirm TRC shows an observed interval and compact event evidence for that ability.
2. During the same pull, confirm Live Timeline, Next 30, and guide timing text can show `TRC next` timer rows when a learned next cast is active.
3. On Lady Vashj final phase, confirm Toxic Spore cast/create evidence produces a short early awareness warning that says to move/check ground, without claiming an exact pool landing location.
4. On Archimonde, confirm Air Burst on the player shows a launch warning followed by timed manual Tears reminders; verify it never auto-uses the item.
5. On representative bosses from different phases, confirm special early warnings fire from combat-log evidence: Shade Flame Wreath, Gruul Ground Slam/Shatter follow-up, Karathress Spitfire Totem, Kael advisor/weapon/Phoenix warnings, Illidan Shadow Demons/Eye Beam, and Kil'jaeden Fire Bloom/Armageddon.
6. Open `tools.timers` for the current boss and confirm the Special early warnings section lists configured rules plus recent fired warning logs.
7. Toggle `Early warnings` in Settings and confirm these rule-based warnings stop firing while normal boss ability coaching still works; toggle it back on afterward.
8. Toggle `Learned timers` in Settings and confirm learned timer rows stop showing while saved historical timer evidence remains available after re-enabling.

1.43.0 boss-mod timer primitive checks:

1. Run `/coach timerbars` twice and confirm the draggable TRC timer anchors hide/show without affecting the old live timeline strip.
2. Start Lady Vashj and confirm the phase-two yell starts Tainted Elemental, Strider, and Naga bars; entering final phase cancels add bars and starts Enrage.
3. Start Kael'thas and confirm advisor/weapon/advisor-return/Kael/Pyro/Gravity bars react to boss yells and Pyro/Phoenix combat events.
4. On Illidan, confirm Parasitic Shadowfiend, Shear, Dark Barrage, and Demon Form related aura/cast events create target or future bars.
5. On Kil'jaeden, confirm Fire Bloom and Shadow Spike aura bars appear from combat log, while Darkness and orb-related bars react to boss emotes/yells.
6. With BigWigs or DBM enabled, confirm external bars appear in the same TRC timer bar layer with their source label and do not duplicate a matching TRC static bar within a few seconds.
7. Open Saved Data Size and confirm Encounter timer evidence is listed and prunes with the safe timer section.

1.44.0 timer intelligence checks:

1. Open `/coach timers vashj` during or after selecting Lady Vashj and confirm live rows include source, confidence, risk, owner/noise, native coverage, role timer rows, accuracy dashboard rows, and replay evidence rows.
2. Open `/coach timers morogrim` or another boss without native specs and confirm the coverage rows explicitly show missing native timer mappings instead of implying full TRC-native BigWigs parity.
3. Toggle `Timer noise budget` in Settings and confirm timer bars refresh; low-risk long bars can be muted/hidden while urgent or role-relevant bars stay visible.
4. Run `/coach raidtimer 20 Stack reset` with an active or selected boss and confirm an Officer timer appears in TRC Timers, Timer Intelligence, and Saved Data Size under Officer custom timers.
5. As raid leader/assistant, confirm Raid Lead overlay rows show command calls, overlap risk, and push/hold advice ahead of generic timer rows.

1.45.0 boss-mod replacement checks:

1. Open `/coach timers morogrim`, `/coach timers attumen`, and another boss without exact hand-seeded timers; confirm Timer Intelligence shows exact native bars separately from generated scaffold bars.
2. Start `/coach pulltimer 10` with a selected boss and confirm a Pull bar appears, counts down, and syncs to another trusted TRC client if available.
3. Start `/coach break 5 Bio` with a selected boss and confirm a Break bar appears and the pull-discipline break timer is recorded.
4. Use `/coach timeroption kael pyro off`, open Kael timers, and confirm that timer is hidden; then use `/coach timeroption kael pyro on` to restore it.
5. Use `/coach timeroption kael pyro countdownoff` and confirm Soon/Now cue alerts stop for that ability while the bar can remain visible.
6. Reload during an active boss with another raid lead/assistant TRC user present; confirm TRC requests active timer recovery and synced bars rebuild with source `TRC sync`.

1.46.0 boss-mod replacement UX checks:

1. Run `/coach rolepack healer kael`; confirm your local role changes, the main dialog opens the role pager, and no officer assignment broadcast is required.
2. Run `/coach timersync` during an active boss with multiple TRC users; confirm helper clients queue/sent snapshots, raid leaders skip raid-sized requests, and untrusted snapshots need quorum before bars rebuild.
3. Open `/coach timerfactory kael`; confirm exact timer factory rows distinguish exact, scaffold, and missing timed mechanics.
4. Run `/coach bossmodscore kael`; confirm Timer Intelligence shows boss-module health for exact timers, phases, warnings, role text, evidence, replay, and proximity.
5. Run `/coach timerreplay kael`; confirm replay harness rows are saved and listed in Timer Intelligence and Saved Data Size.
6. Run `/coach radar vashj` and `/coach miniframes kael`; confirm proximity/radar and mechanic mini-frame rows render without opening a separate dialog.
7. Toggle `Noise autopilot`, `Proximity radar`, and `Self-role packs` in Settings; confirm disabled rows become muted and timer bars refresh where relevant.
8. Run `/coach noiseauto refresh kael` and `/coach migratebigwigs kael`; confirm noise recommendations and BigWigs migration readiness rows appear.

1.47.0 product perfection checks:

1. Run `/coach perfection kael`; confirm Perfect UX opens with a Product perfection score and component rows for timers, boss data, runtime, SavedVariables, loot, recorder, role/leader load, raid history, and API limits.
2. Open `/coach fixfirst kael`; confirm the weakest perfection rows are prefixed with `Perfect:` near the top of the ranked list.
3. Disable `Timer sync` or `Self-role packs` in Settings, reopen `/coach perfection`, and confirm Self-service role and leader load drops into review/blocker state.
4. Run route smoke or record a runtime watchdog issue, then reopen `/coach perfection`; confirm UI/runtime reliability reflects the issue.
5. Import or record Gargul epic awards, then reopen `/coach perfection`; confirm Epic loot trust improves when epic loot is Gargul-finalized and flags manual/unfinalized rows.

1.48.0 Archimonde Tears calibration checks:

1. Open `/coach timers archimonde`; confirm Adaptive Tears timing rows appear with the current learned delay, macro instruction, failure action, and share action.
2. During Archimonde Air Burst, use a macro with `/use Tears of the Goddess` then `/coach tears`; confirm TRC prints the learned delay and the next Air Burst warning schedule uses that delay.
3. If a fall/death happens after Air Burst, run `/coach tears failed`; confirm TRC applies the suggested safer delay and logs a calibration event.
4. In a group with another TRC client, run `/coach tears share` or capture a timing; confirm the peer receives `MECH_CAL` and its Timer Intelligence row updates after throttling/confidence checks.
5. Toggle `Adaptive mechanics` or `Share mechanics` off in Settings; confirm learned timing or comm sharing stops while the baseline manual warning remains available.

1.49.0 protected action helper checks:

1. Open `/coach keys` before combat and leave it open through a test pull; confirm buttons remain clickable.
2. Confirm Archimonde Tears uses item ID `24494` first and still accepts the legacy `32111` fallback if present.
3. On Vashj, target the next core runner and click Tainted Core; confirm TRC yells/whispers the handoff reminder after the secure item click.
4. Confirm irrelevant encounter-specific buttons are dimmed out of combat when another boss is selected, and relevant buttons are bright for Archimonde, Vashj, Naj'entus, Kael'thas, or Teron.

1.49.2 combat-context guard checks:

1. Turn the recorder on inside a heroic dungeon, fight trash with historical raid data present, and confirm no raid boss warning is shown.
2. After leaving a supported raid, `/reload` in a party/non-raid instance and confirm the previous active boss does not stamp new recorder rows.
3. In Serpentshrine Cavern, pull The Lurker Below and confirm Spout, Whirl, and Submerge still alert from supported raid context.
4. Inspect saved unknown NPC/spell rows after the dungeon test and confirm dungeon NPC IDs are not stored under `lurker_below`.

1.49.3 single-alert surface checks:

1. In a heroic dungeon with recorder on and old selected boss state present, confirm no raid-boss alert, TRC timer bar, live timeline bar, or raid-lead timeline overlay appears.
2. In a supported raid, confirm boss timer cues use the main alert overlay and replace only lower-priority alerts instead of opening a separate countdown surface.
3. Run `/coach test lurker submerge` outside a raid and confirm the explicit practice alert still appears.

1.49.4 same-raid spell guard checks:

1. In SSC trash, fight non-boss packs with recorder on and confirm boss-specific alerts do not start unless the source or target NPC is a mapped boss/add for that encounter.
2. Pull a supported boss and confirm mapped boss/add NPC events still start the correct boss alert and timer flow.
3. Leave combat after a wipe or trash pull and confirm the live active boss, timer bars, live timeline, and raid-lead overlay clear instead of carrying into the next pull.

1.49.5 simplified timer UX checks:

1. In a supported raid with active boss timers, confirm the timer display is one compact `Next Mechanics` stack with at most three rows, readable time labels such as `15s` or `1:05`, and short action hints instead of source/confidence/owner text.
2. Let a timer reach its `soonAt` threshold and confirm the main alert shows one simple `Soon:` cue without a visible alert-duration countdown.
3. Let the timer continue below five seconds and confirm it does not produce 5/4/3/2/1 replacement alerts; the timer bar should carry the countdown flow.
4. For a long-lead timer with `soonAt` above eight seconds, confirm at most one final `Now:` cue appears near five seconds.
5. Open `/coach timers <boss>` and confirm detailed source, confidence, owner, risk, and noise data remains available in Timer Intelligence.

1.49.6 Hydross phase guard checks:

1. Before pulling Hydross, fight or observe the nearby Pure/Tainted Spawn conveyor mobs and confirm no `Hydross phase swap`, `Phase changed`, Hydross timer, or Hydross minimal-status alert appears.
2. During a real Hydross pull, drag Hydross across the phase line and confirm the phase-change alert still appears when the combat-log source or target is Hydross.
3. Confirm Pure/Tainted Spawn add combat during the pull does not by itself create another phase-change alert unless Hydross actually changes form.

1.49.7 healer mana monitor checks:

1. Run `/coach healers on` in a raid or party and confirm the draggable Healer Mana panel can be shown, hidden, moved, and reopened from `/coach healers`.
2. With role-assigned healers, confirm each healer row shows class-colored name, mana percent, potion status, and last-cast icons with small seconds badges; if roles are not assigned, cast heals or run `/coach healers add Playername` and confirm rows appear.
3. During a pull, confirm healer mana updates from visible raid/party unit power and dead/offline/unknown healers do not corrupt the average.
4. Cast multiple heals and confirm the row keeps only the last 5 observed cast/heal icons with seconds badges and hover tooltips for spell names; periodic HoT ticks should not flood the list.
5. Use a mana potion on a monitored healer and confirm the potion field starts an inferred cooldown near `2:00`; for the local player, confirm the field reflects the exact item cooldown/count when known.
6. On a supported boss pull, lower average healer mana past 75%, 50%, and 25% and confirm each threshold produces at most one local alert per pull, resetting on the next pull.

7. Toggle `/coach healers alerts off` and confirm local threshold alerts stop; toggle `/coach healers raidwarn on` as leader/assistant and confirm threshold text can broadcast to raid warning.
8. Fight trash without an active supported boss and confirm the panel can update when shown, but average mana threshold alerts do not fire.

1.49.9 item cache resolver checks:

1. Open `/coach cache`; confirm the summary separates client tooltip pending, display missing, actionable, source rows, and capped unresolved ID detail rows.
2. With gear/gem-only tooltip misses, run raid-start auto-scan and confirm no broad "unresolved item/gem id(s)" warning fires.
3. Run `/coach cache sync` while grouped with another updated addon client; confirm the requester prints a request result and receives addon-local names/icons when peers have matching cache data.
4. Reopen `/coach cache`; confirm synced names reduce display-missing rows while native item links/tooltips still depend on the local Blizzard item cache.

Raid Memory checks:

1. Join a 10+ player supported raid and open `/coach memory`; confirm the roster appears in the main dialog.
2. Mark a test player with `/coach tag Playername toxic Test note`; confirm the player card and tagged-player section update.
3. If Gargul is enabled, award or import loot with `/coach lootimport 12`; confirm English/Gargul awards appear under Loot This Session.
4. Click a row under Recorded Raids; confirm the raid detail page shows clear timer, boss attempts, average pull/kill durations, loot winners, and players without loot.
5. After a boss kill, hover a sourced TBC raid item and confirm the tooltip shows expected drop rate and your recorded raids rate.
6. Run `/coach loot 28830`; confirm Dragonspine Trophy prints Gruul source data, expected drop rate, your recorded kills/drops when available, and tracked winners if your saved history has any.
7. Click a player row in `/coach memory`; confirm the profile shows attendance, missed raids, loot received, average rolls, and latest known gear if an inspect snapshot exists.
8. Run `/roll 100`; reopen that player profile and confirm the roll average/recent roll section updates.
9. Click `Inspect Gear` on a nearby raid member profile; confirm latest known gear populates with item links and enchant/gem IDs when inspect succeeds.
10. Open `/coach intel`; confirm roster compare, reliability watchlist, attendance calendar, boss farm progress, loot fairness, and soft reserves render in the main dialog.
11. Run `/coach wish Playername 28830 DST soft reserve`; confirm `/coach wishlist`, `/coach loot 28830`, and the Dragonspine Trophy tooltip show the wishlist/soft reserve owner.
12. Run `/coach unwish Playername 28830`; confirm the wishlist entry disappears.
13. Run `/coach raidnote Validation note`; open a recorded raid and confirm the officer note appears and can be edited from raid detail.
14. Run `/coach raidexport`; confirm the report shows summary, bosses, loot winners, players without loot, and RNG watch lines.
15. Clear the test tag with `/coach tag Playername clear`.
