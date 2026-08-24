# DJ TBC Raid Assistant 1.50.0 Release Candidate

Upload artifact:

```text
dist/TbcRaidCoach-1.50.0.zip
```

SHA-256:

```text
65cf63617192ddcafe6399e1a1af92fabc8906f1297a714da6a46e42465727bb
```

Release metadata:

```text
Addon folder: TbcRaidCoach
Display title: DJ TBC Raid Assistant
Version: 1.50.0
TOC interface: 20506
Game flavor: WoW Classic / TBC Anniversary
Release type: Release
```

Changelog:

```text
DJ TBC Raid Assistant 1.50.0

- Reworked live boss timers into a compact timer-list panel with integrated warnings that temporarily replace timers and then return cleanly.
- Added draggable overlay buttons plus resize-friendly timer/meter windows that adapt visible columns as the width gets smaller.
- Upgraded the healer/DPS meter into a compact glass-style panel with healer/DPS mode toggle, spell-icon history, DPS/HPS, mana, potion cooldowns, and mana-runway estimates.
- Added average healer mana pressure alerts at 75%, 50%, and 25% so the raid gets a simple warning before healers are dry.
- Calibrated broader TBC boss timer data across SSC, Tempest Keep, phase 1, phase 3, phase 4, and phase 5 raids, including fight-end timer cleanup and Void Reaver Arcane Orb/Bomb detection.
- Added trash-farm tracking for soft reserves, item fairness, heart/mark handling, lockout rotation, and per-player farm eligibility.
- Improved startup and navigation performance with cached raid-memory indexes, deferred expensive dashboard work, route/provider timing diagnostics, and faster Today/Raids/More opening.
- Fixed boss-guide loot fallback paths so loot tables still render when the fast encounter lookup misses.
- Reduced noisy addon warnings, including group-channel fallback spam and actionable item-cache sync diagnostics.
```

CurseForge upload checklist:

```text
1. Upload dist/TbcRaidCoach-1.50.0.zip.
2. Set release type to Release.
3. Select WoW Classic / TBC Anniversary-compatible game version matching Interface 20506.
4. Paste the changelog above.
5. Confirm the ZIP opens with top-level folder TbcRaidCoach/.
```

Wago upload checklist:

```text
1. Upload dist/TbcRaidCoach-1.50.0.zip.
2. Use version 1.50.0 and release/stable visibility.
3. Select WoW Classic / TBC Anniversary-compatible game version matching Interface 20506.
4. Paste the changelog above.
5. Confirm the project title remains DJ TBC Raid Assistant and the internal folder remains TbcRaidCoach.
```

Validation already run:

```text
Parsed 132 TOC Lua files.
./build.sh confirmed the WoW AddOns folder is symlinked to this repo.
release.sh created dist/TbcRaidCoach-1.50.0.zip.
Archive inspection confirmed the top-level TbcRaidCoach/ folder and TOC version 1.50.0.
```

In-game validation still recommended before public release:

```text
/reload
/coach
/coach healers
/coach timers
/coach cache
/coach cache sync with another updated grouped client
Open Today, Raids, More, and a boss guide Loot tab
Verify live boss timers stop after a boss death in raid combat
```
