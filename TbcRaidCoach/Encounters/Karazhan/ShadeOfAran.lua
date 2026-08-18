local ADDON_NAME, ns = ...
local Addon = TbcRaidCoach

Addon:RegisterEncounter({
    id = "shade_of_aran",
    name = "Shade of Aran",
    raidId = "karazhan",
    raidName = "Karazhan",
    npcIds = { 16524 },
    aliases = { "aran", "shade" },
    icon = "Interface\\Icons\\Spell_Fire_Fire",
    summary = {
        "Flame Wreath means stop moving.",
        "Arcane Explosion means run to the wall.",
        "Blizzard and elementals require fast movement and target swaps.",
    },
    phases = {
        { id = 1, name = "Boss", summary = "Single phase with movement checks and elemental pressure." },
    },
    roles = {
        tank = {
            "There is no normal tanking pattern; help control elementals if assigned.",
        },
        healer = {
            "Move correctly first, then recover raid damage from Blizzard and elementals.",
        },
        melee = {
            "Do not move during Flame Wreath. Run out for Arcane Explosion.",
        },
        ranged = {
            "Do not move during Flame Wreath. Control elementals and avoid Blizzard.",
        },
        special = {
            "Assign interrupts and elemental control before pull.",
        },
    },
    consumables = { "healthstone", "super_healing_potion", "major_arcane_protection_potion", "major_fire_protection_potion" },
    strategyProfiles = { "default", "conservative" },
    metadata = Addon:BuildMetadata("DBM-Raids-BC Karazhan/ShadeOfAran.lua spell triggers", true),
    timeline = {
        { role = "all", seconds = 18, text = "Movement rule check" },
        { role = "ranged", seconds = 90, text = "Elemental control soon" },
    },
    abilities = {
        {
            id = "flame_wreath",
            name = "Flame Wreath",
            spellIds = { 29946 },
            priority = "personal_lethal",
            duration = 10,
            normalText = "Flame Wreath - do not move",
            expertText = "Stop",
            newPlayerText = "Flame Wreath is active. Do not move until it ends, even if you want to adjust position.",
            roleText = {
                melee = "Stop moving. Do not break Flame Wreath.",
                ranged = "Stop moving. Do not break Flame Wreath.",
                healer = "Stop moving first. Cast only if safe.",
            },
            deathExplanation = "Someone moved during Flame Wreath and triggered lethal damage.",
            testAliases = { "flame", "wreath", "stop" },
        },
        {
            id = "arcane_explosion",
            name = "Arcane Explosion",
            spellIds = { 29973 },
            priority = "personal_lethal",
            duration = 10,
            normalText = "Arcane Explosion - run out",
            expertText = "Run wall",
            newPlayerText = "Aran is casting Arcane Explosion. Run to the wall immediately.",
            roleText = {
                melee = "Run to the wall now.",
                ranged = "Run to the wall now.",
                healer = "Run first. Healing can wait until you are safe.",
            },
            deathExplanation = "Arcane Explosion killed players who did not run out.",
            testAliases = { "arcane", "explosion", "wall" },
        },
        {
            id = "blizzard",
            name = "Blizzard",
            spellIds = { 29969, 29951 },
            priority = "personal_danger",
            duration = 8,
            normalText = "Blizzard - move",
            expertText = "Blizzard",
            newPlayerText = "Blizzard is moving through the room. Move out and do not kite it through others.",
            roleText = {
                ranged = "Move out of Blizzard and keep casting only once safe.",
                healer = "Move first; stabilize after you are clear.",
            },
            deathExplanation = "Blizzard ticks stacked with other damage because movement was late.",
            testAliases = { "blizzard", "move" },
        },
        {
            id = "chains_of_ice",
            name = "Chains of Ice",
            spellIds = { 29991 },
            priority = "personal_danger",
            duration = 8,
            normalText = "Chains - dispel/move",
            expertText = "Chains",
            newPlayerText = "Chains of Ice can trap you during movement mechanics. Dispel it quickly or call for help.",
            roleText = {
                healer = "Dispel Chains of Ice quickly.",
            },
            deathExplanation = "Chains prevented movement during a lethal mechanic.",
            testAliases = { "chains", "ice" },
        },
        {
            id = "water_elementals",
            name = "Water Elementals",
            spellIds = { 29962, 37051, 37052, 37053 },
            priority = "assigned_due",
            duration = 12,
            normalText = "Elementals - control",
            expertText = "Elementals",
            newPlayerText = "Water Elementals spawned. Control and kill them according to assignment.",
            roleText = {
                ranged = "Control and kill Water Elementals.",
                special = "Execute elemental control assignments.",
            },
            deathExplanation = "Water Elementals were uncontrolled and overwhelmed healing.",
            testAliases = { "elementals", "adds" },
        },
    },
})
