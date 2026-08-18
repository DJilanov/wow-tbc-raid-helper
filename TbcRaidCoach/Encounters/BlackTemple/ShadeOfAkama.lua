local ADDON_NAME, ns = ...
local Addon = TbcRaidCoach

Addon:RegisterEncounter({
    id = "shade_of_akama",
    name = "Shade of Akama",
    raidId = "black_temple",
    raidName = "Black Temple",
    npcIds = { 22841, 23191 },
    icon = "Interface\\Icons\\Spell_Shadow_SoulLeech_3",
    summary = {
        "Kill channelers and sorcerers cleanly.",
        "Control defenders before they pressure healers.",
        "Phase 2 is a burn after Akama is released.",
    },
    phases = {
        { id = 1, name = "Channelers", portraitNpcId = 23191, summary = "Kill adds and free Akama." },
        { id = 2, name = "Shade", portraitNpcId = 22841, summary = "Burn the Shade while keeping adds controlled." },
    },
    roles = {
        tank = {
            "Pick up defenders quickly and keep them away from healers.",
        },
        healer = {
            "Watch add tanks and players who pull channeler threat.",
        },
        melee = {
            "Swap to assigned channelers and interrupt dangerous casts if assigned.",
        },
        ranged = {
            "Kill sorcerers and channelers on the assigned side.",
        },
        special = {
            "Add callers should keep the raid focused on the next high-priority add.",
        },
    },
    consumables = { "healthstone", "super_healing_potion" },
    strategyProfiles = { "default", "aggressive" },
    metadata = Addon:BuildMetadata("DBM-Raids-BC BlackTemple/ShadeOfAkama.lua add phase triggers", true),
    timeline = {
        { role = "tank", seconds = 12, text = "Defender pickup" },
        { role = "ranged", seconds = 15, text = "Swap to sorcerer/channeler" },
        { role = "melee", seconds = 20, text = "Interrupt assigned casts" },
    },
    abilities = {
        {
            id = "defender_spawn",
            name = "Ashtongue Defender",
            spellIds = { 41180 },
            priority = "assigned_due",
            duration = 6,
            normalText = "Defender - tank pickup",
            expertText = "Defender",
            newPlayerText = "A defender is active. Tanks pick it up; DPS stay on the assigned kill target.",
            roleText = {
                tank = "Pick up the defender now.",
                healer = "Watch the defender tank.",
            },
            deathExplanation = "A loose defender or add pressure overwhelmed the raid.",
            testAliases = { "defender", "add" },
        },
        {
            id = "sorcerer_spawn",
            name = "Ashtongue Sorcerer",
            spellIds = { 40520 },
            priority = "assigned_due",
            duration = 6,
            normalText = "Sorcerer - swap",
            expertText = "Sorc",
            newPlayerText = "A sorcerer is active. Swap to the assigned add and kill it quickly.",
            roleText = {
                ranged = "Swap to sorcerer now.",
                melee = "Swap only if your side is assigned.",
            },
            deathExplanation = "Adds lived too long and overwhelmed the raid.",
            testAliases = { "sorc", "sorcerer" },
        },
    },
})
