local ADDON_NAME, ns = ...
local Addon = TbcRaidCoach

Addon:RegisterEncounter({
    id = "morogrim_tidewalker",
    name = "Morogrim Tidewalker",
    raidId = "serpentshrine_cavern",
    raidName = "Serpentshrine Cavern",
    npcIds = { 21213, 21913, 21920 },
    aliases = { "morogrim", "tidewalker" },
    icon = "Interface\\Icons\\Spell_Frost_SummonWaterElemental",
    summary = {
        "Watery Grave targets must survive the burst and return cleanly.",
        "Murloc waves need assigned pickup and control.",
        "Earthquake and grave timings create dangerous healer pressure.",
    },
    phases = {
        { id = 1, name = "Boss", summary = "Single phase with graves, murloc waves, and heavy tank damage." },
    },
    actors = {
        { id = "morogrim", name = "Morogrim Tidewalker", shortName = "Morogrim", npcId = 21213, portraitNpcId = 21213, summary = "Main boss. Watery Grave, Earthquake, and Tidal Wave create the healing checks." },
        { id = "murloc_wave", name = "Tidewalker Lurker", shortName = "Murlocs", npcId = 21920, portraitNpcId = 21920, summary = "Murloc wave add. Pickup and slows decide whether Earthquake turns into a wipe." },
        { id = "water_globule", name = "Water Globule", shortName = "Globule", npcId = 21913, portraitNpcId = 21913, summary = "Late-fight water add. Movement and target calls prevent stray explosions from catching the raid." },
    },
    roles = {
        tank = {
            "Hold Morogrim steady and be ready for murloc pickup assignments.",
        },
        healer = {
            "Pre-heal Watery Grave targets and stabilize after Earthquake.",
        },
        melee = {
            "Do not chase murlocs unless assigned; keep boss positioning stable.",
        },
        ranged = {
            "Help control murlocs and return from Watery Grave without dragging danger.",
        },
        special = {
            "Assign murloc tanks, slows, and grave recovery positions before pull.",
        },
    },
    consumables = { "healthstone", "super_healing_potion", "major_frost_protection_potion" },
    strategyProfiles = { "default", "conservative" },
    metadata = Addon:BuildMetadata("DBM-Raids-BC Serpentshrine/Tidewalker.lua spell triggers", true),
    timeline = {
        { role = "healer", seconds = 20, text = "Watery Grave healing" },
        { role = "special", seconds = 41, text = "Murloc wave soon" },
        { role = "tank", seconds = 41, text = "Prepare murloc pickup" },
    },
    abilities = {
        {
            id = "watery_grave",
            name = "Watery Grave",
            actorId = "morogrim",
            spellIds = { 37850, 38023, 38024, 38025, 38028, 38049 },
            priority = "personal_danger",
            duration = 8,
            normalText = "Watery Grave - survive",
            expertText = "Grave",
            newPlayerText = "Watery Grave hit you. Use a survival item if low and return to your position safely after it ends.",
            roleText = {
                healer = "Watery Grave on you. Survive first, then recover the raid.",
            },
            deathExplanation = "Watery Grave burst or the return path killed you.",
            testAliases = { "grave", "watery" },
        },
        {
            id = "murlocs",
            name = "Murloc Wave",
            actorIds = { "murloc_wave", "water_globule" },
            spellIds = { 37764, 41932 },
            priority = "assigned_due",
            duration = 8,
            normalText = "Murlocs - execute pickup",
            expertText = "Murlocs",
            newPlayerText = "Murlocs are coming. Tanks and slows should follow the assigned pickup plan.",
            roleText = {
                tank = "Pick up your murloc wave now.",
                ranged = "Slow and control murlocs if assigned.",
            },
            deathExplanation = "Murlocs reached the raid without control.",
            testAliases = { "murloc", "murlocs", "adds" },
        },
        {
            id = "water_globules",
            name = "Water Globules",
            actorId = "water_globule",
            spellIds = { 37854, 37858, 37860, 37861 },
            priority = "personal_danger",
            duration = 6,
            normalText = "Globules - move cleanly",
            expertText = "Globules",
            newPlayerText = "Water Globules are spawning. Keep movement controlled and do not drag danger through the raid.",
            roleText = {
                ranged = "Swap or kite as assigned; keep globules away from healers.",
                healer = "Watch players moving from globules while Earthquake or Grave damage overlaps.",
                special = "Call globule movement and target priority if your raid uses it.",
            },
            impact = "Late-fight add pressure that punishes slow movement and unclear target calls.",
            deathExplanation = "Water Globules reached players or overlapped with other Morogrim damage.",
            testAliases = { "globule", "water", "adds" },
        },
        {
            id = "tidal_wave",
            name = "Tidal Wave",
            actorId = "morogrim",
            spellIds = { 37730 },
            priority = "role_warning",
            duration = 5,
            normalText = "Tidal Wave - tank damage",
            expertText = "Wave",
            newPlayerText = "Tidal Wave is casting. Tanks and healers should prepare for damage and debuffs.",
            roleText = {
                tank = "Tidal Wave. Prepare mitigation.",
                healer = "Tank damage incoming from Tidal Wave.",
            },
            deathExplanation = "Tank damage during Tidal Wave was not covered.",
            testAliases = { "wave", "tidal" },
        },
    },
})
