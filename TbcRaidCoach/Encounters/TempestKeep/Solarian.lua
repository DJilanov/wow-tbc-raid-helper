local ADDON_NAME, ns = ...
local Addon = TbcRaidCoach

Addon:RegisterEncounter({
    id = "solarian",
    name = "High Astromancer Solarian",
    raidId = "tempest_keep",
    raidName = "Tempest Keep",
    npcIds = { 18805 },
    killNpcIds = { 18805 },
    aliases = { "solar", "solarian" },
    icon = "Interface\\Icons\\Spell_Arcane_StarFire",
    summary = {
        "Wrath targets must move away immediately.",
        "Priest adds need interrupts on Domination.",
        "Split phases require fast add control before the boss returns.",
    },
    phases = {
        { id = 1, name = "Solarian", summary = "Handle Wrath and prepare for split timing." },
        { id = 2, name = "Split", summary = "Kill agents and priests quickly; interrupt Domination." },
        { id = 3, name = "Voidwalker", summary = "Final burn after transformation." },
    },
    roles = {
        tank = {
            "Pick up adds during split and keep the final form stable.",
        },
        healer = {
            "Wrath targets move first. Recover the raid after they are clear.",
        },
        melee = {
            "Interrupt priest Domination if assigned.",
        },
        ranged = {
            "Move out with Wrath and swap quickly during split.",
        },
        special = {
            "Assign priest interrupts and add pickup before pull.",
        },
    },
    consumables = { "healthstone", "super_healing_potion", "major_arcane_protection_potion" },
    strategyProfiles = { "default", "conservative" },
    metadata = Addon:BuildMetadata("DBM-Raids-BC TheEye/Solarian.lua spell triggers", true),
    timeline = {
        { role = "ranged", seconds = 12, text = "Wrath spread check" },
        { role = "special", seconds = 50, text = "Split adds soon" },
        { role = "melee", seconds = 70, text = "Priest interrupt watch" },
    },
    abilities = {
        {
            id = "wrath",
            name = "Wrath of the Astromancer",
            spellIds = { 42783, 33045 },
            priority = "personal_lethal",
            duration = 8,
            timerLearning = false,
            normalText = "Wrath - move away",
            expertText = "Wrath",
            newPlayerText = "Wrath is on you. Move away from the raid immediately and stay out until it is safe.",
            roleText = {
                healer = "Wrath on you. Move first; healing can wait.",
                ranged = "Move out with Wrath and avoid clipping the stack.",
            },
            deathExplanation = "Wrath detonated too close to other players or you moved late.",
            testAliases = { "wrath", "bomb" },
        },
        {
            id = "domination",
            name = "Domination",
            spellIds = { 37135 },
            priority = "assigned_due",
            duration = 3,
            assignmentType = "interrupt",
            timerLearning = false,
            normalText = "Interrupt Domination",
            expertText = "Kick",
            newPlayerText = "A priest is casting Domination. If this is your interrupt assignment, stop it now.",
            roleText = {
                melee = "Interrupt Domination if this is your turn.",
                special = "Priest interrupt assignment may be due now.",
            },
            deathExplanation = "Domination was not interrupted and caused avoidable control problems.",
            testAliases = { "domination", "interrupt", "kick" },
        },
        {
            id = "split",
            name = "Split Phase",
            spellIds = {},
            priority = "assigned_due",
            duration = 8,
            timerLearning = false,
            normalText = "Split - kill adds",
            expertText = "Split",
            newPlayerText = "Solarian split. Kill agents and priests quickly, and interrupt priests when they appear.",
            roleText = {
                tank = "Pick up split adds.",
                ranged = "Swap to split adds immediately.",
            },
            deathExplanation = "Split adds lived too long or priest casts were not controlled.",
            testAliases = { "split", "adds" },
        },
    },
})
