# DJ TBC Raid Assistant 1.49.9 Release Candidate

Upload artifact:

```text
dist/TbcRaidCoach-1.49.9.zip
```

SHA-256:

```text
7f3f1ed3a2e66697ffa0035929e143c37afc0e9687ea53fbe8e44992ee876279
```

Release metadata:

```text
Addon folder: TbcRaidCoach
Display title: DJ TBC Raid Assistant
Version: 1.49.9
TOC interface: 20506
Game flavor: WoW Classic / TBC Anniversary
Release type: Release
```

Changelog:

```text
DJ TBC Raid Assistant 1.49.9

- Simplified live timer UX into one compact Next Mechanics stack with simple Soon/Now alerts instead of second-by-second alert spam.
- Fixed Hydross pre-pull phase-change false positives from nearby Pure/Tainted Spawn conveyor mobs.
- Added the live healer mana monitor with average healer mana, per-healer mana, inferred mana-potion cooldowns, and 75%/50%/25% threshold alerts.
- Refined healer last-cast history to icon-first spell icons with seconds badges and hover tooltips.
- Made item-cache warnings actionable: gear/gem-only cache misses no longer create raid-start warning spam, unresolved IDs are logged by source, and `/coach cache sync` can request addon-local names/icons from updated group members.
```

CurseForge upload checklist:

```text
1. Upload dist/TbcRaidCoach-1.49.9.zip.
2. Set release type to Release.
3. Select WoW Classic / TBC Anniversary-compatible game version matching Interface 20506.
4. Paste the changelog above.
5. Confirm the ZIP opens with top-level folder TbcRaidCoach/.
```

Wago upload checklist:

```text
1. Upload dist/TbcRaidCoach-1.49.9.zip.
2. Use version 1.49.9 and release/stable visibility.
3. Select WoW Classic / TBC Anniversary-compatible game version matching Interface 20506.
4. Paste the changelog above.
5. Confirm the project title remains DJ TBC Raid Assistant and the internal folder remains TbcRaidCoach.
```

Validation already run:

```text
Parsed 131 TOC Lua files.
./build.sh confirmed the WoW AddOns folder is symlinked to this repo.
release.sh created dist/TbcRaidCoach-1.49.9.zip.
Archive inspection confirmed the top-level TbcRaidCoach/ folder and TOC/README/Core Init entries.
```

In-game validation still recommended before public release:

```text
/reload
/coach cache
/coach cache sync with another updated grouped client
/coach healers on during a supported boss pull
Hydross pre-pull spawn combat should not trigger Hydross phase alerts
```
