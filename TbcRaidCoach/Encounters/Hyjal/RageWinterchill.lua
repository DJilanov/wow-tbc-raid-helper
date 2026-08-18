local ADDON_NAME, ns = ...
local Addon = TbcRaidCoach

Addon:RegisterEncounter({
    id = "rage_winterchill",
    name = "Rage Winterchill",
    raidId = "mount_hyjal",
    raidName = "Mount Hyjal",
    npcIds = { 17767 },
    icon = "Interface\\Icons\\Spell_Frost_FrostBolt02",
    modelTuning = { camDistanceScale = 2.2, portraitZoom = 0, rotation = 0.18 },
    summary = {
        "Move out of Death and Decay immediately.",
        "Icebolt targets need quick healing and awareness.",
        "Keep wave cleanup controlled before engaging the boss.",
    },
    phases = {
        { id = 1, name = "Boss", summary = "Single phase with avoidable ground damage and Icebolt spikes." },
    },
    roles = {
        tank = {
            "Keep the boss stable and away from loose wave mobs.",
            "Use defensive cooldowns if healers are moving from Death and Decay.",
        },
        healer = {
            "Heal Icebolt targets quickly.",
            "Move first if Death and Decay is under you; healing can resume after you are safe.",
        },
        melee = {
            "Leave Death and Decay instantly, then return after the ground is clear.",
        },
        ranged = {
            "Stay spread enough that ground movement does not stack the raid.",
            "Swap to survival if Icebolt or Death and Decay targets you.",
        },
        special = {
            "Clean up remaining wave mobs before they reach healers.",
        },
    },
    consumables = { "healthstone", "super_healing_potion" },
    strategyProfiles = { "default", "conservative" },
    metadata = Addon:BuildMetadata("DBM-Raids-BC Hyjal/RageWinterchill.lua spell triggers", true),
    timeline = {
        { role = "healer", seconds = 8, text = "Watch Icebolt target" },
        { role = "all", seconds = 18, text = "Be ready to move from Death and Decay" },
        { role = "tank", seconds = 28, text = "Defensive if healers are moving" },
    },
    abilities = {
        {
            id = "icebolt",
            name = "Icebolt",
            spellIds = { 31249 },
            priority = "personal_danger",
            duration = 4,
            normalText = "Icebolt on you",
            expertText = "Icebolt",
            newPlayerText = "You are frozen by Icebolt. Stay calm and use a survival item if low.",
            roleText = {
                healer = "Icebolt on you. Call if you need help and use a potion if low.",
            },
            deathExplanation = "You died during Icebolt before receiving enough healing or using a survival item.",
            testAliases = { "ice", "bolt" },
        },
        {
            id = "death_and_decay",
            name = "Death and Decay",
            spellIds = { 31258 },
            priority = "personal_lethal",
            duration = 5,
            normalText = "Move out of Death and Decay",
            expertText = "D&D",
            newPlayerText = "You are standing in Death and Decay. Move out now before healing or casting.",
            roleText = {
                healer = "Move out first. Resume healing after you are safe.",
                melee = "Run out of the ground effect now.",
                ranged = "Sidestep out and keep your spread.",
            },
            deathExplanation = "You stayed in Death and Decay too long.",
            testAliases = { "dnd", "death" },
        },
    },
})
