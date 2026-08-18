local ADDON_NAME, ns = ...
local Addon = TbcRaidCoach

Addon:RegisterEncounter({
    id = "najentus",
    name = "High Warlord Naj'entus",
    raidId = "black_temple",
    raidName = "Black Temple",
    npcIds = { 22887 },
    icon = "Interface\\Icons\\INV_Spear_05",
    summary = {
        "Impaling Spine targets need the spine removed.",
        "Tidal Shield requires the raid to be healthy before breaking it.",
        "Tanks must react if the active tank is spined.",
    },
    phases = {
        { id = 1, name = "Boss", summary = "Single phase with spine removal and shield breaks." },
    },
    roles = {
        tank = {
            "Taunt if the active tank is hit by Impaling Spine.",
            "Use cooldowns if the shield break catches healers behind.",
        },
        healer = {
            "Top the raid before shield breaks.",
            "Keep spine targets alive until the spine is removed.",
        },
        melee = {
            "Help remove spines if assigned and do not break shield early.",
        },
        ranged = {
            "Call your spine and keep position stable for healers.",
        },
        special = {
            "Spine thrower must wait for the raid leader call before breaking shield.",
        },
    },
    consumables = { "healthstone", "super_healing_potion" },
    strategyProfiles = { "default", "conservative" },
    metadata = Addon:BuildMetadata("DBM-Raids-BC BlackTemple/Najentus.lua spell triggers", true),
    timeline = {
        { role = "healer", seconds = 10, text = "Top raid before shield" },
        { role = "tank", seconds = 12, text = "Taunt if tank is spined" },
        { role = "special", seconds = 50, text = "Prepare shield break call" },
    },
    abilities = {
        {
            id = "impaling_spine",
            name = "Impaling Spine",
            spellIds = { 39837 },
            priority = "personal_danger",
            duration = 8,
            normalText = "Spine on you - call it",
            expertText = "Spine",
            newPlayerText = "Impaling Spine is on you. Call it, stay still enough for help, and use Healthstone if low.",
            roleText = {
                tank = "Spine on tank. Other tank should taunt immediately.",
                healer = "Spine on you. Call it and use a survival item if low.",
            },
            classText = {
                WARRIOR = "If the other tank is spined, taunt now.",
            },
            deathExplanation = "You died while Impaling Spine was active or before it was removed.",
            testAliases = { "spine", "impale" },
        },
        {
            id = "tidal_shield",
            name = "Tidal Shield",
            spellIds = { 39872 },
            priority = "assigned_due",
            duration = 6,
            normalText = "Shield - break only on call",
            expertText = "Shield",
            newPlayerText = "Tidal Shield is active. Do not break it until the raid is healthy and the leader calls.",
            roleText = {
                healer = "Top the raid before shield break.",
                special = "Break shield only when called.",
            },
            deathExplanation = "The shield break happened when health was too low or healing was not ready.",
            testAliases = { "shield" },
        },
    },
})
