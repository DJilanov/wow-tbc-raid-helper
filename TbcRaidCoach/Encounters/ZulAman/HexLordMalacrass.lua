local ADDON_NAME, ns = ...
local Addon = TbcRaidCoach

Addon:RegisterEncounter({
    id = "hex_lord_malacrass",
    name = "Hex Lord Malacrass",
    raidId = "zulaman",
    raidName = "Zul'Aman",
    npcIds = { 24239 },
    aliases = { "malacrass", "hex_lord", "hexlord" },
    icon = "Interface\\Icons\\Spell_Shadow_SoulLeech_3",
    summary = {
        "Spirit Bolts are predictable raid damage windows.",
        "Copied class spells create interrupt, dispel, and movement jobs.",
        "Totems and healing spells must be handled immediately or the fight drags into lethal pressure.",
    },
    phases = {
        { id = 1, name = "Adds", summary = "Control or kill the pull adds according to the raid plan before focusing boss pressure." },
        { id = 2, name = "Siphon", summary = "React to copied class spells with interrupts, dispels, totem swaps, and ground movement." },
    },
    roles = {
        tank = {
            "Keep Malacrass stable while add control is cleaned up.",
            "Call when Spirit Bolts and copied damage overlap with tank pressure.",
        },
        healer = {
            "Prepare raid cooldowns or heavy throughput for Spirit Bolts.",
            "Dispel Lifebloom or copied debuffs if assigned.",
        },
        melee = {
            "Interrupt copied heals and leave Consecration immediately.",
            "Swap to totems when they spawn.",
        },
        ranged = {
            "Help interrupt or control copied spells and swap to totems immediately.",
        },
        special = {
            "Assign add control, copied heal interrupts, Lifebloom dispel, and totem swaps before pull.",
        },
    },
    consumables = { "healthstone", "super_healing_potion", "major_shadow_protection_potion" },
    strategyProfiles = { "default", "conservative" },
    metadata = Addon:BuildMetadata("DBM-Raids-BC ZulAmanLegacy/Malacrass.lua spell triggers", true),
    timeline = {
        { role = "healer", seconds = 38, text = "Spirit Bolts raid damage soon" },
        { role = "special", seconds = 18, text = "Copied heal kick watch" },
        { role = "ranged", seconds = 24, text = "Totem swap watch" },
    },
    abilities = {
        {
            id = "siphon_soul",
            name = "Siphon Soul",
            spellIds = { 43501 },
            priority = "role_warning",
            duration = 30,
            normalText = "Siphon Soul - copied kit",
            expertText = "Siphon",
            newPlayerText = "Malacrass copied a class kit. Watch for the copied mechanics your raid assigned you to stop.",
            roleText = {
                special = "Call the copied class package and assignments.",
                healer = "Expect copied damage or dispel requirements.",
            },
            deathExplanation = "Copied class mechanics were not identified or handled quickly.",
            testAliases = { "siphon", "copy" },
        },
        {
            id = "spirit_bolts",
            name = "Spirit Bolts",
            spellIds = { 43383 },
            priority = "personal_danger",
            duration = 10,
            normalText = "Spirit Bolts - survive",
            expertText = "Bolts",
            newPlayerText = "Spirit Bolts are coming. Use defensive tools, stop risky movement, and let healers stabilize the raid.",
            roleText = {
                healer = "Heavy raid healing window. Commit assigned cooldowns if needed.",
                ranged = "Avoid extra damage during bolts.",
            },
            deathExplanation = "Spirit Bolts killed players during unplanned extra damage.",
            testAliases = { "bolts", "spirit" },
        },
        {
            id = "copied_heals",
            name = "Copied Heals",
            spellIds = { 43548, 43451, 43431 },
            priority = "assigned_due",
            duration = 4,
            assignmentType = "interrupt",
            normalText = "Interrupt copied heal",
            expertText = "Kick",
            newPlayerText = "A copied healing spell is being cast. Interrupt it immediately if assigned.",
            roleText = {
                melee = "Kick the copied heal if this is your assignment.",
                ranged = "Use ranged interrupt or backup stop if assigned.",
                special = "Interrupt assignment is due now.",
            },
            deathExplanation = "A copied heal completed and extended the fight.",
            testAliases = { "heal", "kick", "interrupt" },
        },
        {
            id = "copied_magic",
            name = "Copied Magic Pressure",
            spellIds = { 43421, 43429, 43442, 43436 },
            priority = "assigned_due",
            duration = 8,
            normalText = "Handle copied spell",
            expertText = "Copy",
            newPlayerText = "A copied spell is active. Dispel Lifebloom, leave Consecration, avoid Whirlwind, or kill the totem based on the spell.",
            roleText = {
                healer = "Dispel Lifebloom or stabilize players moving from copied pressure.",
                melee = "Leave Consecration or Whirlwind immediately.",
                special = "Call the copied spell and force the assigned response.",
            },
            deathExplanation = "Copied magic or totems were not handled and added avoidable damage or healing.",
            testAliases = { "lifebloom", "consecration", "whirlwind", "totem" },
        },
    },
})
