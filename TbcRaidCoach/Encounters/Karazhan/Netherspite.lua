local ADDON_NAME, ns = ...
local Addon = TbcRaidCoach

Addon:RegisterEncounter({
    id = "netherspite",
    name = "Netherspite",
    raidId = "karazhan",
    raidName = "Karazhan",
    npcIds = { 15689 },
    icon = "Interface\\Icons\\Spell_Shadow_NetherCloak",
    summary = {
        "Beam rotation assignments are the fight.",
        "Move out of Void Zones immediately.",
        "Nether Breath and banish windows require stable positioning.",
    },
    phases = {
        { id = 1, name = "Portal", summary = "Assigned players soak beams and rotate cleanly." },
        { id = 2, name = "Banish", summary = "Recover positioning and prepare for the next beam phase." },
    },
    roles = {
        tank = {
            "Handle the red beam or tank assignment exactly as planned.",
        },
        healer = {
            "Track beam soakers and move out of Void Zone immediately.",
        },
        melee = {
            "Do not break beam rotation. Move from Void Zone quickly.",
        },
        ranged = {
            "Follow beam rotation and keep space for Void Zones.",
        },
        special = {
            "Assign red, green, and blue beam rotations before pull.",
        },
    },
    consumables = { "healthstone", "super_healing_potion", "major_shadow_protection_potion" },
    strategyProfiles = { "default", "conservative" },
    metadata = Addon:BuildMetadata("DBM-Raids-BC Karazhan/Netherspite.lua spell triggers", true),
    timeline = {
        { role = "special", seconds = 8, text = "Beam rotation starts" },
        { role = "all", seconds = 18, text = "Void Zone watch" },
    },
    abilities = {
        {
            id = "nether_breath",
            name = "Nether Breath",
            spellIds = { 38523 },
            priority = "role_warning",
            duration = 5,
            normalText = "Nether Breath - stabilize",
            expertText = "Breath",
            newPlayerText = "Nether Breath is casting. Keep assigned positioning and stabilize after damage.",
            roleText = {
                healer = "Breath damage incoming. Stabilize beam soakers.",
            },
            deathExplanation = "Nether Breath landed while beam or positioning assignments were unstable.",
            testAliases = { "breath" },
        },
        {
            id = "void_zone",
            name = "Void Zone",
            spellIds = { 37063, 30533 },
            priority = "personal_lethal",
            duration = 6,
            normalText = "Void Zone - move",
            expertText = "Void",
            newPlayerText = "You are in a Void Zone. Move out immediately before doing anything else.",
            roleText = {
                healer = "Move first. Heal once clear.",
                ranged = "Move out and keep beam path clean.",
            },
            deathExplanation = "Void Zone damage killed you or forced healers behind.",
            testAliases = { "void", "zone" },
        },
        {
            id = "portal_phase",
            name = "Portal Phase",
            spellIds = { 37014 },
            priority = "assigned_due",
            duration = 8,
            normalText = "Portal phase - beams",
            expertText = "Beams",
            newPlayerText = "Portal phase is active. Take your assigned beam or stay clear of assigned soakers.",
            roleText = {
                tank = "Execute your red beam/tank plan.",
                special = "Beam rotation assignment active now.",
            },
            deathExplanation = "Beam rotation failed or a beam was left unmanaged.",
            testAliases = { "beam", "portal" },
        },
    },
})
