# TBC Raid Coach - Product Plan

## Product Vision

Build a World of Warcraft TBC raid addon that acts like a personal raid coach for inexperienced players entering difficult content such as Mount Hyjal and Black Temple.

Deadly Boss Mods tells players that danger exists. This addon should tell each player what the danger means, what their job is, what they should do next, and why they failed if they die.

The core product promise:

> The addon knows who I am, what my raid job is, what is happening to me now, and gives me the clearest next action.

## Target Users

- New raiders with little or no experience in TBC raids.
- Returning players who remember some fights but not exact mechanics.
- Raid leaders trying to carry underprepared groups through Phase 3.
- Guilds that need consistent strategy, assignments, and wipe learning.
- Experienced players who still want lightweight timers and role reminders.

## Product Principles

1. **One clear instruction beats five warnings.**
   During combat, the addon should show the most important thing for the player right now.

2. **Coaching must be personal.**
   A tank, healer, melee DPS, ranged DPS, decurser, interrupter, and special assignment player need different instructions.

3. **Teach before combat, command during combat, explain after failure.**
   Long explanations belong in the guide and death review. Combat alerts should be short and decisive.

4. **Respect WoW addon restrictions.**
   The addon can warn, guide, highlight, play sounds, and show preconfigured secure buttons. It cannot automate gameplay or dynamically create/change secure combat buttons while in combat.

5. **Make failure useful.**
   Deaths and wipes should produce actionable explanations, not just logs.

6. **The addon should get quieter as players improve.**
   New Player Mode can be verbose. Experienced mode should be compact.

7. **Earn trust by being explainable.**
   Players should be able to understand why an alert appeared, what data caused it, and whether the addon was certain.

8. **Coexist with existing raid addons.**
   Many players will already use DBM or BigWigs. This addon should complement them instead of duplicating noise by default.

## Core Features

### 1. Boss Target Guide Button

When the player targets or mouseovers a known raid boss, show a small `Guide` button near the target frame.

Clicking the button opens the encounter guide for that boss.

The guide should show:

- Boss image or model.
- Boss name.
- Raid name.
- Short "3 things you must know" summary.
- Phase buttons.
- Role tabs: `Tank`, `Healer`, `Melee`, `Ranged`, `Special`.
- Class-specific notes.
- Strategy profile selector.
- `New Player Mode` toggle.
- `Test Alerts` button.
- `My Job This Fight` section.
- `Raid Leader Notes` section if the player is assistant/leader.

### 2. Raid Encyclopedia

Add a minimap or LibDataBroker button that opens the full raid encyclopedia.

Initial scope:

- Mount Hyjal
- Black Temple

Each raid page should include:

- Boss list.
- Trash guide.
- Consumable checklist.
- Resistance requirements.
- Raid leader cheat sheet.
- Common wipe causes.
- Strategy profiles.
- Assignment templates.

Initial boss list:

Mount Hyjal:

- Rage Winterchill
- Anetheron
- Kaz'rogal
- Azgalor
- Archimonde

Black Temple:

- High Warlord Naj'entus
- Supremus
- Shade of Akama
- Teron Gorefiend
- Gurtogg Bloodboil
- Reliquary of Souls
- Mother Shahraz
- Illidari Council
- Illidan Stormrage

### 3. Smart Coach

Smart Coach is the main intelligence layer.

It should combine:

- Player class.
- Detected or selected spec.
- Raid role.
- Encounter role.
- Raid assignment.
- Current target.
- Active debuffs.
- Health percentage.
- Power/resource state where useful.
- Cooldowns and item availability where API allows.
- Encounter phase.
- Boss timers.
- Combat log events.

The addon should answer four questions:

```text
Who am I?
What is my job on this boss?
What is happening to me right now?
What should I do next?
```

Example context:

```lua
PlayerContext = {
  class = "WARLOCK",
  spec = "Destruction",
  raidRole = "Ranged DPS",
  encounterRole = "Warlock Tank",
  assignments = {
    group = 4,
    position = "left",
    interruptOrder = nil,
    healerTarget = nil,
  },
  currentState = {
    healthPercent = 42,
    hasDebuff = "Fatal Attraction",
    potionReady = true,
    healthstoneReady = true,
    bossPhase = 2,
  }
}
```

### 4. Manual Role Override

Automatic detection is useful but not enough. TBC addon APIs and talent/spec detection may be imperfect depending on client version.

The player must be able to manually set:

- Main role: `Tank`, `Healer`, `Melee`, `Ranged`.
- Encounter role: `Main Tank`, `Off Tank`, `Tank Healer`, `Raid Healer`, `Decurser`, `Interrupt`, `Kiter`, `Soaker`, `Special Tank`, `Assigned Bait`, `None`.
- Position: `Left`, `Right`, `Center`, `Melee`, `Ranged Stack`, `Group 1-8`, custom text.
- Alert level: `New Player`, `Normal`, `Expert`.

The UI should suggest a role, but the user can lock it.

### 5. New Player Mode

New Player Mode should provide heavy guidance for inexperienced players.

It should add:

- More descriptive alerts.
- Stronger sounds.
- Larger center-screen prompts.
- More frequent reminders.
- "Why this matters" explanation outside combat.
- Class-specific survival prompts.
- Death explanations.
- Practice mode prompts.

Example normal alert:

```text
Fatal Attraction - spread
```

Example New Player Mode alert:

```text
You were teleported.
Run away from the raid now.
Do not return until the debuff ends.
Use Healthstone if low.
```

### 6. Attention Budget System

The addon should aggressively prevent alert spam.

Only one primary instruction should own the center of the screen at a time.

Priority order:

1. Personal danger.
2. Lethal low-health survival prompt.
3. Assigned job due now.
4. Role-specific warning.
5. General boss timer.
6. Informational reminder.

If the player is affected by a personal mechanic, lower-priority alerts should move to small timers or be suppressed.

Example:

If a healer has Fatal Attraction, they should see:

```text
Move now. Healing can wait.
```

They should not see a generic timer first.

### 7. My Next Job Timeline

Instead of showing every boss timer equally, show a filtered timeline of what matters to the player.

Examples:

Interrupt player:

```text
Next for me:
8s - Kick #2
24s - Spread
45s - Potion likely needed
```

Healer:

```text
Next for me:
6s - Raid damage
18s - Tank spike
31s - Dispel Group 3
```

Tank:

```text
Next for me:
5s - Defensive ready
12s - Taunt swap
22s - Move boss
```

This should become one of the main differentiators from DBM-style timer lists.

### 8. Assignment Sync

Raid leaders should be able to assign jobs and broadcast them through addon messages.

Supported assignments:

- Main tank.
- Off tank.
- Tank healer.
- Raid healer.
- Dispel group.
- Interrupt order.
- Kiter.
- Soaker.
- Special tank.
- Group position.
- Raid marker position.
- Resistance requirement.
- Class-specific responsibility.

Player view:

```text
Your job: Interrupt #2
Your marker: Moon
Your position: Left side
```

The addon should only show assignment alerts to players who need them.

### 9. Strategy Profiles

Different raids use different tactics. Boss guides should support multiple strategy profiles.

Examples:

Mother Shahraz:

- Standard spread.
- Left/right spread.
- Guild custom.

Archimonde:

- Conservative spread.
- Aggressive DPS.
- New player safe strategy.

Illidan:

- Standard fire elemental positioning.
- Custom tank markers.
- Warlock tank strategy.

The raid leader can select a strategy and sync it to the raid. Coaching then follows the selected strategy.

### 10. Pre-Pull Assistant

Before the pull, show only useful problems.

Player checklist:

```text
Role: Ranged DPS
Assignment: Left spread
Healthstone: Ready
Shadow Protection Potion: Missing
New Player Mode: On
```

Raid leader checklist:

```text
3 players missing Shadow Protection Potion
2 healers have no assignment
1 interrupter missing
5 players do not have the selected strategy synced
```

Fight-specific checks:

- Mother Shahraz: shadow resistance, shadow protection potion, healthstone.
- Archimonde: Tears of the Goddess reminder, fear handling, Doomfire spread.
- Illidan: fire resist tanks, warlock tank, phase assignments.
- Teron Gorefiend: ghost training/practice reminder.

### 11. In-Combat Coach Overlay

The combat overlay should have:

- Primary center instruction.
- Small personal timer.
- Optional mechanic icon.
- "Next for me" timeline.
- Optional item/cooldown reminders.
- Optional sound.
- Optional chat announce.

Primary instruction examples:

```text
RUN AWAY FROM RAID
```

```text
YOU ARE NEXT INTERRUPT
```

```text
DISPEL GROUP 3
```

```text
USE TEARS NOW
```

```text
MOVE OUT OF DOOMFIRE
```

Combat text should be short, role-specific, and imperative.

### 12. Secure Button and Keybind Helper

WoW combat lockdown means the addon must not rely on dynamic combat buttons.

Allowed product approach:

- Let users configure keybind reminders out of combat.
- Show fixed secure item buttons created out of combat if supported.
- Show large visual prompts for item usage.
- Track item cooldowns where API allows.
- Tell players what to press.

Do not design around dynamic "click this newly appeared button" behavior during combat.

Good:

```text
Healthstone ready - press your Healthstone keybind
```

Risky/bad:

```text
Addon creates a new Healthstone button when you get teleported
```

### 13. Chat Announcements

Allow optional auto-say or auto-raid-warning style messages for personal mechanics, respecting what the game permits.

Examples:

```text
/say Fatal Attraction on me - spreading
```

```text
/say Doomfire near me - moving
```

```text
/say I am next interrupt
```

Settings:

- Auto-say personal mechanics: on/off.
- Auto-say only in New Player Mode.
- Include direction text only if direction is reliable.
- Never claim exact direction if the addon cannot know it.

Important: Be careful with direction guidance. If exact positioning is not reliable from the API, use safe generic instructions.

Good:

```text
Run away from the raid.
```

Avoid unless reliable:

```text
Run north-east.
```

### 14. Product Trust, Compatibility, and Control

This addon should feel reliable, explainable, and compatible with the tools players already use.

#### DBM and BigWigs Compatibility

Many players will already run Deadly Boss Mods or BigWigs. The addon should offer a compatibility mode instead of forcing duplicate warnings.

Timer modes:

```text
[Coach Only] [Coach + Timers] [Full Alerts]
```

Recommended default:

```text
Coach Only
```

In `Coach Only`, this addon focuses on personal instructions, role-aware guidance, death feedback, and assignments while DBM/BigWigs can continue handling raw timers.

#### Why Am I Seeing This?

Every major alert should be explainable after combat.

Example:

```text
Alert shown: Use Healthstone
Reason: You had Fatal Attraction, were below 45% HP, and Healthstone appeared available.
```

This helps players trust the addon and helps developers debug bad coaching decisions.

#### Panic Button

Add a keybind or small always-available button:

```text
What do I do?
```

When pressed, it shows the current best instruction based on player context.

Examples:

```text
You are safe right now.
Next job: spread in 12s.
Stay at your ranged position.
```

```text
You are assigned Interrupt #2.
Prepare to kick in 5s.
```

This is especially valuable for overwhelmed new players.

#### Addon Health Check

Before raid, players and raid leaders should be able to verify addon readiness.

Player view:

```text
Addon version: OK
Encounter data: OK
DBM compatibility: Coach Only
Selected role: Ranged DPS
```

Raid leader view:

```text
21 players have current encounter data
4 players are outdated
3 players have no role selected
2 players have no strategy synced
```

#### Content Accuracy

Bad encounter data will destroy trust quickly. Boss data should prefer spell IDs and combat log triggers where possible.

Each encounter and major mechanic should track:

- Verified status.
- Source or validation method.
- Last updated date.
- Known API limitations.
- Whether direction/position guidance is reliable.

Example:

```lua
metadata = {
  verified = true,
  source = "combat_log_tested",
  lastUpdated = "2026-08-12",
  limitations = {
    exactDirection = false,
  },
}
```

#### Strategy Import and Export

Guilds should be able to share setup strings.

Commands:

```text
/coach export blacktemple
/coach import <string>
```

Exported data should include:

- Strategy profiles.
- Assignments.
- Custom boss notes.
- Marker positions.
- Selected alert defaults.
- Version and compatibility metadata.

#### Custom Raid Notes

Raid leaders and players should be able to add short custom notes to each boss.

Example:

```text
Mother Shahraz:
Our guild spreads left/right.
Do not run through melee.
Use shadow protection potion after the first teleport if low.
```

Notes should appear in the guide and optionally in pre-pull summaries.

#### Non-Shaming Feedback

Public raid output should describe patterns, not humiliate individuals.

Good public output:

```text
Repeated issue: several ranged players returned early after Fatal Attraction.
Suggested fix: call "wait for debuff end" before the next pull.
```

Private player feedback can be more specific:

```text
You returned too early after Fatal Attraction.
Next pull: wait until the debuff expires before moving back.
```

### 15. Death Coach

After the player dies, show a small death explanation panel.

Example:

```text
You died to: Fatal Attraction
Likely cause: You stayed near other players after teleport.
Next time: Run away immediately and wait for the debuff to end.
```

Another example:

```text
You died to: Doomfire
Problem: You stood in fire for 2.4 sec.
Next time: Move sideways immediately. Do not run through the raid.
```

Death Coach should include:

- Killing ability.
- Damage timeline.
- Avoidable damage summary.
- Missed survival prompts.
- Class-specific suggestion.
- "Practice this mechanic" button outside combat.

### 16. Wipe Coach

After a wipe, show a concise summary.

Example:

```text
Likely Wipe Causes:
5 players died to Doomfire
3 players failed Tears of the Goddess
2 players died without using Healthstone
1 tank died during unmitigated spike
```

Raid leader view should include:

- Top avoidable damage sources.
- First five deaths.
- Players hit by repeated avoidable mechanics.
- Assignment failures.
- Missing consumable usage where detectable.
- Suggested next pull adjustment.

Player view should be personal and non-shaming:

```text
Your main issue last pull:
You returned too early after Fatal Attraction.
Next pull: wait for the debuff to end before moving back.
```

### 17. Practice Mode

Add test and training commands.

Examples:

```text
/coach test mother fatal
/coach test archimonde airburst
/coach test teron ghost
/coach test illidan demonphase
```

Practice Mode should:

- Trigger the same alert UI used in combat.
- Play sound cues.
- Show the New Player Mode explanation.
- Show what the player should press.
- Explain the mechanic after the simulation.

This helps players learn before raid night.

#### Teron Gorefiend Ghost Trainer

Teron Gorefiend deserves a dedicated trainer because ghost handling can wipe the raid instantly.

Command:

```text
/coach ghost
```

The trainer should teach:

- What ghost buttons do.
- Which enemies to kill first.
- How to slow, shackle, or control constructs if available in the client.
- Where to stand.
- What failure looks like.
- How the real encounter differs from the simulation.

This feature can become one of the addon’s strongest selling points for Phase 3.

#### Before Tonight Study Mode

Add a compressed learning flow for players before raid.

Example:

```text
Tonight's raid: Black Temple
Role: Ranged DPS
Time available: 10 minutes
```

The addon should then show only the highest-value role-specific lessons:

- Bosses most likely to kill this player.
- Personal mechanics.
- Required consumables.
- Special class responsibilities.
- Two or three practice alerts.

### 18. Progressive Learning

The addon should adapt instruction detail based on user success.

First attempts:

```text
You were teleported.
Run away from the raid now.
Do not return until the debuff ends.
```

After several successful handles:

```text
Fatal Attraction - spread
```

Expert mode:

```text
FA
```

Track per-player mechanic confidence locally:

- Seen mechanic count.
- Failed mechanic count.
- Successful response count if detectable.
- User-selected detail level.

Never reduce instruction level too aggressively. Let the player pin New Player Mode.

### 19. Class-Specific Coaching

The addon should know major class tools and responsibilities.

Examples:

Mage:

- Use Slow Fall after Archimonde Air Burst.
- Ice Block can save lethal debuffs where applicable.
- Decurse reminders if assigned.

Warlock:

- Healthstone readiness.
- Shadow Ward reminders.
- Warlock tank guidance for Illidan.
- Soulstone assignment reminders.

Priest:

- Fear Ward assignments.
- Dispel priority.
- Prayer of Mending / shield pre-damage reminders where useful.

Shaman:

- Tremor Totem before fear.
- Bloodlust/Heroism timing if applicable to client/ruleset.
- Poison/disease cleansing where applicable.

Paladin:

- Cleanse priority.
- Blessing assignments.
- Divine Shield survival note where useful.
- Tank/healer assignment reminders.

Druid:

- Battle resurrection availability.
- Innervate assignment.
- Remove Curse/poison reminders.
- Bear/cat/resto-specific notes.

Rogue:

- Kick order.
- Cloak of Shadows survival note where available.
- Feint/evasion reminders where relevant.

Hunter:

- Misdirection assignment.
- Tranquilizing Shot reminders where relevant.
- Kiting instructions.

Warrior:

- Shield Wall/Last Stand reminders for tanks.
- Intercept/stance-specific movement notes where useful.
- Interrupt/taunt assignment.

The addon should prefer exact class instructions over generic ones.

Bad:

```text
Use defensive.
```

Good:

```text
Use Ice Block if you cannot escape.
```

### 20. Encounter Guide Content Model

Guides should be data-driven.

Each boss should define:

- Boss name.
- Raid.
- NPC IDs.
- Encounter phases.
- Abilities.
- Role instructions.
- Class-specific instructions.
- Assignment types.
- Alert triggers.
- Alert priority.
- New Player Mode text.
- Death explanations.
- Wipe analysis rules.
- Strategy profiles.
- Consumable checks.
- Test scenarios.
- Content accuracy metadata.
- API limitation notes.

Example structure:

```lua
Encounter = {
  id = "mother_shahraz",
  name = "Mother Shahraz",
  raid = "Black Temple",
  npcIds = { 22947 },
  metadata = {
    verified = true,
    source = "combat_log_tested",
    lastUpdated = "2026-08-12",
    limitations = {
      exactDirection = false,
    },
  },
  roles = {
    tank = {},
    healer = {},
    melee = {},
    ranged = {},
    special = {},
  },
  abilities = {
    {
      id = "fatal_attraction",
      name = "Fatal Attraction",
      priority = "personal_lethal",
      phases = { 1 },
      triggers = {},
      normalText = "Fatal Attraction - spread",
      newPlayerText = "You were teleported. Run away from the raid now. Do not return until the debuff ends.",
      roleText = {
        healer = "Move first. Healing can wait until you are safe.",
        ranged = "Stop casting and spread outward.",
        melee = "Run out immediately, then return after the debuff ends.",
        tank = "Move out if affected, then return after danger ends.",
      },
      classText = {
        WARLOCK = "Use Healthstone or Shadow Ward if low.",
        MAGE = "Ice Block only if you cannot safely escape.",
      },
      deathExplanation = "You stayed too close to other players after teleport.",
    },
  },
}
```

### 21. UI Screens

#### First Run Setup

Ask the player:

- Preferred detail level: `New Player`, `Normal`, `Expert`.
- Main role.
- Enable class tips.
- Enable auto-say personal mechanics.
- Enable death coach.
- Choose sound style.

Keep setup skippable and editable.

#### Boss Guide Screen

Sections:

- Header: boss image/model, name, raid.
- Summary: "3 things you must know".
- `My Job This Fight`.
- Phase buttons.
- Role tabs.
- Mechanic cards.
- Strategy profile.
- Consumables.
- Practice/test alert buttons.

Mechanic card format:

```text
Fatal Attraction
Danger: Teleports players together and deals heavy shadow damage near them.
Your job: Run away from the raid immediately.
If targeted: Spread, survive, return only after the debuff ends.
Common wipe: Players panic and run through the raid.
```

#### Combat Overlay

Sections:

- Primary alert.
- Personal countdown.
- Next job timeline.
- Optional item/cooldown prompt.
- Optional class hint.
- Panic button result when requested.

#### Raid Leader Console

Sections:

- Strategy profile.
- Assignment board.
- Pre-pull checks.
- Broadcast assignments.
- Wipe summary.
- Common failure pattern.
- Export/import guild strategy.
- Addon health check.
- Outdated player detection.
- Custom boss notes.

#### Death Review

Sections:

- What killed me.
- What I should do next time.
- Missed defensive/consumable if detectable.
- Practice button.
- Why the alert was shown.

### 22. Accessibility and UX Polish

Add:

- Colorblind-safe colors.
- Scalable fonts.
- No-flash mode.
- Custom sound packs.
- Optional voice-style alerts if feasible.
- Clear icons for danger types.
- Alert position customization.
- Opacity and scale settings.
- Minimal mode for experienced players.
- Keyboard-friendly settings.

Avoid:

- Long paragraphs during combat.
- Too many simultaneous center alerts.
- Overly bright permanent UI.
- Shame language in wipe summaries.
- Unreliable exact-direction instructions.

### 23. Content Quality Bar

Each boss guide should answer:

- What kills new players?
- What does each role do?
- What does each class need to remember?
- What should the player do if targeted?
- What assignments are common?
- What consumables matter?
- What is the common wipe cause?
- What should the player practice?
- What addon/API limitations affect this mechanic?
- Is this mechanic verified by spell ID or combat log behavior?

Combat alerts should be:

- Short.
- Personal.
- Action-oriented.
- Correct for the current role.
- Higher priority than generic timers when the player is in danger.

### 24. MVP Scope

MVP should focus on Phase 3 and prove the coaching concept.

Required:

- Addon shell.
- Settings storage.
- Minimap or LDB encyclopedia button.
- Boss target `Guide` button.
- Mount Hyjal and Black Temple guide pages.
- Role selector and manual override.
- New Player Mode.
- Smart Coach priority system.
- Basic encounter triggers for major mechanics.
- Personal alert overlay.
- Class-specific tips for key abilities.
- Pre-pull checklist.
- Practice/test alert commands.
- Coach-only compatibility mode for players using DBM/BigWigs.
- Panic button.
- Basic addon health check.
- Basic Teron Gorefiend ghost trainer.
- Content metadata for encounter accuracy.

MVP does not need:

- Perfect automatic role detection.
- Full wipe analytics for every mechanic.
- Guild cloud sync.
- Full historical logs.
- Perfect diagrams for every boss.
- Full strategy import/export.
- Advanced confidence automation.

### 25. Version Roadmap

#### Version 1 - Phase 3 Coach

- Hyjal and Black Temple encyclopedia.
- Boss guide button.
- Role-aware guide pages.
- New Player Mode.
- Personal alerts for major mechanics.
- Manual role and assignment selection.
- Practice commands.
- Basic pre-pull checklist.
- Coach-only DBM/BigWigs compatibility.
- Panic button.
- Basic addon health check.
- Basic Teron ghost trainer.

#### Version 2 - Raid Leader Tools

- Assignment sync.
- Strategy profile sync.
- Raid leader console.
- Better pre-pull validation.
- Wipe summary.
- Death coach improvements.
- Strategy import/export.
- Custom boss notes.
- Outdated addon/data detection.
- Better non-shaming wipe pattern summaries.

#### Version 3 - Adaptive Coaching

- Progressive learning.
- More class-specific intelligence.
- Personal performance history.
- Alert detail auto-tuning.
- Before Tonight Study Mode.
- Alert explainability history.
- More raid tiers.

#### Version 4 - Guild Strategy System

- Import/export guild strategies.
- Shared assignment templates.
- Multi-language guide packs.
- Optional community strategy packs.
- Community encounter data validation workflow.

### 26. Technical Architecture

Suggested structure:

```text
TbcRaidCoach/
  TbcRaidCoach.toc
  Core/
    Events.lua
    State.lua
    PlayerContext.lua
    SmartCoach.lua
    AlertPriority.lua
    Compatibility.lua
    TrustLog.lua
    HealthCheck.lua
    Settings.lua
    SavedVariables.lua
  UI/
    GuideButton.lua
    Encyclopedia.lua
    BossGuide.lua
    CombatOverlay.lua
    PanicButton.lua
    AssignmentPanel.lua
    DeathReview.lua
    RaidLeaderConsole.lua
    StudyMode.lua
  Data/
    Raids.lua
    Classes.lua
    Consumables.lua
    StrategyProfiles.lua
    ContentMetadata.lua
  Encounters/
    Hyjal/
      RageWinterchill.lua
      Anetheron.lua
      Kazrogal.lua
      Azgalor.lua
      Archimonde.lua
    BlackTemple/
      Najentus.lua
      Supremus.lua
      ShadeOfAkama.lua
      TeronGorefiend.lua
      GurtoggBloodboil.lua
      ReliquaryOfSouls.lua
      MotherShahraz.lua
      IllidariCouncil.lua
      Illidan.lua
  Tests/
    TestScenarios.lua
    TeronGhostTrainer.lua
```

Core systems:

- `PlayerContext`: determines class, role, assignment, health, debuffs, and relevant cooldown state.
- `SmartCoach`: chooses the best instruction for the current context.
- `AlertPriority`: prevents alert spam.
- `Compatibility`: controls DBM/BigWigs coexistence and timer verbosity.
- `TrustLog`: records why major alerts were shown.
- `HealthCheck`: validates addon version, encounter data, role state, and synced strategy.
- `EncounterData`: stores boss mechanics and guide content.
- `CombatOverlay`: displays the current instruction.
- `PanicButton`: provides the best current instruction on demand.
- `AssignmentSync`: sends raid leader assignments.
- `DeathCoach`: analyzes death and produces feedback.

### 27. Example Boss UX - Mother Shahraz

Guide summary:

```text
3 things you must know:
1. Fatal Attraction teleports players together. Spread immediately.
2. Shadow damage is dangerous. Bring shadow resistance and protection potions.
3. Survive first. DPS and healing can wait during personal danger.
```

New Player Mode personal alert:

```text
You were teleported.
Run away from the raid now.
Do not return until the debuff ends.
Use Healthstone if low.
```

Healer-specific alert:

```text
Move first. Heal after you are safe.
```

Warlock-specific hint:

```text
Shadow Ward or Healthstone if low.
```

Death coach:

```text
You died to: Fatal Attraction
Likely cause: You stayed close to other players after teleport.
Next time: Run away immediately and wait for the debuff to end.
```

### 28. Example Boss UX - Archimonde

Guide summary:

```text
3 things you must know:
1. Avoid Doomfire immediately.
2. Use Tears of the Goddess after Air Burst.
3. Fear handling and positioning are critical.
```

New Player Mode Air Burst alert:

```text
You are falling.
Use Tears of the Goddess before you hit the ground.
```

Mage-specific hint:

```text
Slow Fall can help, but do not delay Tears if required.
```

Death coach:

```text
You died to fall damage.
Likely cause: Tears of the Goddess was used too late or not used.
Next time: press it after the launch, before landing.
```

### 29. Success Criteria

The product is successful if:

- A new player can open a boss guide and understand their personal job in under 30 seconds.
- During combat, the player receives one clear main instruction instead of noisy generic warnings.
- Different roles receive different guidance for the same mechanic.
- Raid leaders can assign jobs and reduce repeated mistakes.
- Death review explains the cause and next action in plain language.
- New Player Mode makes fights feel learnable without requiring external videos.
- Players using DBM/BigWigs can run this addon without duplicate alert spam.
- Players can ask "what do I do?" and receive a useful context-aware answer.
- Raid leaders can identify outdated addon/data versions before pulling.
- Encounter guidance is marked with accuracy and limitation metadata.

### 30. Product Differentiator

The addon should not compete by being "DBM with more timers."

It should compete by being:

```text
DBM + personal coach + raid assignment assistant + death teacher.
```

The strongest feature is adaptive role-aware coaching:

```text
You are the target.
You are a healer.
Your job is group 3.
This mechanic is lethal.
Move now.
Use this survival tool if low.
Return after the timer.
```

That is the user experience to build around.
