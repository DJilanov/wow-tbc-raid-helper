local ADDON_NAME, ns = ...
local Addon = TbcRaidCoach

Addon:RegisterEncounter({
    id = "supremus",
    name = "Supremus",
    raidId = "black_temple",
    raidName = "Black Temple",
    npcIds = { 22898 },
    icon = "Interface\\Icons\\Spell_Fire_FelFlameBolt",
    summary = {
        "During chase phase, the fixated player runs away.",
        "Move out of volcanic fire immediately.",
        "Do not stand between Supremus and the fixated target.",
    },
    phases = {
        { id = 1, name = "Tank Phase", summary = "Tank boss and avoid ground damage." },
        { id = 2, name = "Chase Phase", summary = "Fixated players kite while everyone avoids pathing and fire." },
    },
    roles = {
        tank = {
            "Tank only during tank phase; do not fight threat during chase phase.",
        },
        healer = {
            "Spread healing coverage so fixated players stay alive while moving.",
        },
        melee = {
            "Back out during chase phase and avoid getting clipped.",
        },
        ranged = {
            "If fixated, run away early and avoid dragging Supremus through the raid.",
        },
        special = {
            "Call chase phase and fixate path clearly.",
        },
    },
    consumables = { "healthstone", "super_healing_potion", "major_fire_protection_potion" },
    strategyProfiles = { "default", "conservative" },
    metadata = Addon:BuildMetadata("DBM-Raids-BC BlackTemple/Supremus.lua spell triggers", true),
    timeline = {
        { role = "all", seconds = 8, text = "Watch volcanic fire" },
        { role = "ranged", seconds = 18, text = "Be ready to kite fixate" },
        { role = "melee", seconds = 55, text = "Chase phase soon" },
    },
    abilities = {
        {
            id = "fixate",
            name = "Fixate",
            spellIds = { 41976 },
            priority = "personal_lethal",
            duration = 10,
            normalText = "Fixate on you - kite",
            expertText = "Fixate",
            newPlayerText = "Supremus is fixated on you. Run away from him and do not drag him through the raid.",
            roleText = {
                ranged = "Kite away early and keep open space ahead.",
                healer = "Kite first; heal only while safe.",
            },
            deathExplanation = "Supremus caught you during fixate or you ran through unsafe ground.",
            testAliases = { "fixate", "kite" },
        },
        {
            id = "volcanic_fire",
            name = "Volcanic Fire",
            spellIds = { 40265, 42052 },
            priority = "personal_lethal",
            duration = 5,
            normalText = "Move out of fire",
            expertText = "Fire",
            newPlayerText = "You are standing in fire. Move out immediately before casting or attacking.",
            roleText = {
                melee = "Leave fire now; uptime can wait.",
                healer = "Move first. Heal after you are safe.",
            },
            deathExplanation = "You stood in Supremus ground fire too long.",
            testAliases = { "fire", "volcano" },
        },
    },
})
