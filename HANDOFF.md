# New Session Handoff

Use this as the first message in a fresh Codex session.

```text
Project path: /Users/dimitarjilanov/work/wow-tbc-raid-helper

Important: this project came from a very long chat, so old compacted session resumes may be stale. Treat the repo files as the source of truth. Inspect files directly before changing behavior.

Product:
- Visible addon name: DJ TBC Raid Assistant.
- Internal addon folder/global/SavedVariables remain TbcRaidCoach for compatibility.
- Current addon version in repo: 1.50.0.
- Target game folder: /Applications/World of Warcraft/_anniversary_/Interface/AddOns/TbcRaidCoach
- build.sh reports this folder is symlinked to the repo, so after edits run ./build.sh and then /reload in WoW.

Primary product goals:
- Simple raid-operating UX for TBC Anniversary.
- Main selling points: raid history and analytics, easier raider management for big guilds, visual encyclopedia for newer players, in-combat alerts/timers, loot intelligence, and raid-lead tools.
- Navigation should stay simple: one main encyclopedia dialog, not many spawned dialogs. Current main shell is Today, Raids, Guild, More.
- Prefer dashboard/tabbed UX over long text pages.

Must-read files before substantial work:
- TbcRaidCoach/FUNCTIONALITY_MAP.md
- TbcRaidCoach/README.md
- TbcRaidCoach/VALIDATION.md
- TbcRaidCoach/TbcRaidCoach.toc
- Relevant nearby Core/UI/Data/Encounter files for the requested feature.

Recent critical fixes:
- 1.49.2 fixed false Lurker/SSC alerts in Slave Pens and recorder pollution outside supported raid instances.
- 1.49.3 fixed alert fan-out: timer countdowns now route through SubmitAlert, and raid-boss timer/timeline surfaces hide outside the matching raid.
- 1.49.4 fixed same-raid false positives: spell-ID matching requires matching boss/add NPC evidence unless the event belongs to the already-active encounter without contradictory NPC evidence. Leaving combat clears live boss/timer/overlay state.
- 1.49.5 simplified live timer UX: one compact Next Mechanics timer stack, no second-by-second countdown alert spam, and timer cues use simple Soon/Now text while detailed confidence/source/owner data stays in Timer Intelligence.
- 1.49.6 fixed Hydross pre-pull phase-swap false positives from nearby Pure/Tainted Spawn conveyor mobs by making Hydross phase-change evidence require Hydross actor evidence and removing the elemental spawn-in visual spell from the phase-change alert.
- 1.49.7 added `/coach healers`, a live healer mana panel with last 5 observed casts, visible mana, inferred mana-potion cooldowns, manual healer include/exclude commands, and once-per-pull 75/50/25 average healer mana alerts.
- 1.49.8 refined the healer mana panel's last-cast column to icon-first spell history: five spell icons with small seconds badges and hover tooltips for full spell names/exact timing.
- 1.49.9 split item cache misses by source, suppresses gear/gem-only raid-start cache warnings, logs capped unresolved ID details, and adds peer name/icon sync via `/coach cache sync` plus the cache page Sync Missing button.
- 1.50.0 release polish added compact glass meter panels with healer/DPS modes, throughput and mana-runway columns, draggable overlay buttons, resize-friendly adaptive columns, integrated timer warnings, broader boss timer calibration, trash-farm fairness tracking, faster Today/Raids/More navigation, and boss-guide loot fallbacks.
- Old SavedVariables may still contain polluted recorder rows from before these fixes. Do not treat old rows as clean evidence without auditing timestamps/context.

Useful debug/audit commands:
- Lua parse: find TbcRaidCoach -name '*.lua' -print0 | xargs -0 npx --yes luaparse --quiet
- Build/install check: ./build.sh
- Saved recorder audit: TRC_RECORDER_LIMIT=20 node tools/analyze-saved-recorder.mjs
- Spell duplicate audit can be done by scanning encounter spellIds; latest known result was mapped=313 duplicateSpellIds=0.

Important implementation constraints:
- WoW addons cannot auto-use protected items/spells in combat. Use secure buttons opened before combat; never claim automatic Tears/Core/Spine use is possible.
- Visual-only ground mechanics often cannot provide exact coordinates from the WoW API. Be explicit when warnings are approximate.
- Header buttons/tools should navigate within the single encyclopedia dialog via Addon:NavigateToRoute(routeId, params, options).
- New main-dialog pages should use Addon:BeginMainTab(tabId, title, contentHeight, options).
- Use existing UI helpers in TbcRaidCoach/UI/Widgets.lua and existing route/dashboard patterns.
- Keep edits scoped. Do not rename internal globals, SavedVariables, slash aliases, or folder names unless explicitly requested.
- Do not revert user changes. Use apply_patch for manual edits.

Key modules:
- Core/EncounterRegistry.lua: raid/encounter registry, current raid detection, combat-context guards.
- Core/SmartCoach.lua: combat-log alert flow and SubmitAlert.
- Core/EncounterInsights.lua: live recorder, unknown NPC/spell capture, boss data confidence.
- Core/EncounterScheduler.lua, Core/TimerIntelligence.lua, Core/AbilityTimers.lua, Core/SpecialWarnings.lua: boss timers, learned timers, special warning rules.
- Core/RaidMemory.lua: raid sessions, player/loot/roll/gear memory.
- Core/Operations.lua: many dashboard/tool data row providers.
- UI/Encyclopedia.lua: main single-dialog routing shell.
- UI/BossGuide.lua: boss guide/detail UX.
- UI/RaidMemory.lua: guild memory/player dossier/raid history UX.
- UI/ReviewTools.lua: tools/workflow hub pages.
- Encounters/*: boss data definitions.
- Data/EncounterTimers.lua, Data/LootTables.lua, Data/SpellDetails.lua: generated/static data.

Verification expectation:
- Run the most relevant parser/build/check command after edits.
- Report exactly what was run and what was not run.
- If changing combat behavior, also state the intended in-game validation steps because local shell checks cannot simulate WoW combat.
```

Short paste version:

```text
Use /Users/dimitarjilanov/work/wow-tbc-raid-helper. Ignore stale compacted chat summaries; inspect repo files directly. Addon visible name is DJ TBC Raid Assistant, internal folder/global/SavedVariables stay TbcRaidCoach. Current version is 1.50.0. Read HANDOFF.md and TbcRaidCoach/FUNCTIONALITY_MAP.md first. After edits run Lua parse and ./build.sh. The WoW AddOns folder is symlinked to this repo, then I will /reload in game.
```
