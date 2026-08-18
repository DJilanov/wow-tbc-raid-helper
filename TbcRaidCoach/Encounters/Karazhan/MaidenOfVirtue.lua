local ADDON_NAME, ns = ...
local Addon = TbcRaidCoach

Addon:RegisterEncounter({
    id = "maiden_of_virtue",
    name = "Maiden of Virtue",
    raidId = "karazhan",
    raidName = "Karazhan",
    npcIds = { 16457 },
    aliases = { "maiden" },
    icon = "Interface\\Icons\\Spell_Holy_SealOfSacrifice",
    summary = {
        "Repentance creates dangerous healing gaps.",
        "Holy Fire targets need fast dispel and healing.",
        "Melee should respect Holy Ground around the boss.",
    },
    phases = {
        { id = 1, name = "Boss", summary = "Single phase with Repentance, Holy Fire, and proximity damage." },
    },
    roles = {
        tank = {
            "Keep Maiden stable and survive during Repentance windows.",
        },
        healer = {
            "Pre-plan Repentance breaks and dispel Holy Fire immediately.",
        },
        melee = {
            "Respect Holy Ground and avoid unnecessary damage.",
        },
        ranged = {
            "Spread cleanly and call Holy Fire if it lands on you.",
        },
        special = {
            "Assign dispel coverage and Repentance break plan before pull.",
        },
    },
    consumables = { "healthstone", "super_healing_potion" },
    strategyProfiles = { "default", "conservative" },
    metadata = Addon:BuildMetadata("DBM-Raids-BC Karazhan/MaidenOfVirtue.lua spell triggers", true),
    timeline = {
        { role = "healer", seconds = 28, text = "Repentance and dispel watch" },
        { role = "tank", seconds = 28, text = "Survive healer gap" },
    },
    abilities = {
        {
            id = "repentance",
            name = "Repentance",
            spellIds = { 29511 },
            priority = "role_warning",
            duration = 8,
            normalText = "Repentance - healer gap",
            expertText = "Repent",
            newPlayerText = "Repentance is coming. Tanks use mitigation and healers follow the break plan.",
            roleText = {
                tank = "Repentance window. Use mitigation if healer coverage drops.",
                healer = "Repentance. Execute your break or recovery plan.",
            },
            deathExplanation = "Repentance created a healing gap that was not covered.",
            testAliases = { "repentance", "repent" },
        },
        {
            id = "holy_fire",
            name = "Holy Fire",
            spellIds = { 29522 },
            priority = "personal_danger",
            duration = 8,
            normalText = "Holy Fire - dispel",
            expertText = "Dispel Fire",
            newPlayerText = "Holy Fire is dangerous. Call for dispel and use a survival item if low.",
            roleText = {
                healer = "Dispel Holy Fire immediately.",
                ranged = "Holy Fire on you. Stop greed and survive.",
            },
            deathExplanation = "Holy Fire stayed up too long or was not healed.",
            testAliases = { "holy", "fire", "dispel" },
        },
        {
            id = "holy_ground",
            name = "Holy Ground",
            spellIds = { 29512 },
            priority = "personal_danger",
            duration = 5,
            normalText = "Holy Ground - move",
            expertText = "Ground",
            newPlayerText = "You are taking Holy Ground damage. Move if your role can safely do so.",
            roleText = {
                melee = "Do not eat extra Holy Ground ticks for uptime.",
            },
            deathExplanation = "Extra Holy Ground damage stacked with other mechanics.",
            testAliases = { "ground" },
        },
    },
})
