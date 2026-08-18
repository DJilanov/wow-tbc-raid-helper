local ADDON_NAME, ns = ...
local Addon = TbcRaidCoach

Addon:RegisterEncounter({
    id = "alar",
    name = "Al'ar",
    raidId = "tempest_keep",
    raidName = "Tempest Keep",
    npcIds = { 19514 },
    aliases = { "al_ar", "alar" },
    icon = "Interface\\Icons\\Spell_Fire_Burnout",
    summary = {
        "Flame Quills requires immediate shelter or distance.",
        "Flame Patch is personal ground danger; move first.",
        "Phase two adds Meteor and tank swap pressure.",
    },
    stages = {
        { id = "platforms", name = "Platform Phase", shortName = "Platforms", portraitNpcId = 19514, summary = "Platform tanks and add control handle movement while the raid avoids Flame Quills." },
        { id = "ground", name = "Ground Phase", shortName = "Ground", portraitNpcId = 19514, summary = "Meteor, Flame Patch, and Melt Armor make movement and tank swaps matter." },
    },
    roles = {
        tank = {
            "Keep platform pickups clean and taunt when Melt Armor is on the other tank.",
        },
        healer = {
            "Do not heal through Flame Quills or Flame Patch from a bad position.",
            "Watch tanks after Meteor and Melt Armor.",
        },
        melee = {
            "Move out of Flame Patch immediately and avoid greedy uptime during Quills.",
        },
        ranged = {
            "Keep space for Meteor and move early for Flame Patch.",
        },
        special = {
            "Assign platform tanks, add pickup, and phase two tank swap plan before pull.",
        },
    },
    consumables = { "healthstone", "super_healing_potion", "major_fire_protection_potion" },
    strategyProfiles = { "default", "conservative" },
    metadata = Addon:BuildMetadata("DBM-Raids-BC TheEye/Alar.lua spell triggers", true),
    timeline = {
        { role = "all", seconds = 35, text = "Platform movement watch" },
        { role = "all", seconds = 45, text = "Flame Quills danger" },
        { role = "tank", seconds = 60, text = "Melt Armor taunt check" },
    },
    abilities = {
        {
            id = "flame_quills",
            name = "Flame Quills",
            stageIds = { "platforms" },
            spellIds = { 34229 },
            priority = "personal_lethal",
            duration = 10,
            normalText = "Flame Quills - shelter",
            expertText = "Quills",
            newPlayerText = "Flame Quills is active. Get to safety immediately; do not stay exposed for casts or damage.",
            deathExplanation = "You stayed exposed during Flame Quills.",
            testAliases = { "quills", "quill" },
        },
        {
            id = "flame_patch",
            name = "Flame Patch",
            stageIds = { "ground" },
            spellIds = { 35383 },
            priority = "personal_lethal",
            duration = 5,
            normalText = "Move out of Flame Patch",
            expertText = "Patch",
            newPlayerText = "You are in Flame Patch. Move out now before doing anything else.",
            roleText = {
                melee = "Leave Flame Patch now. Uptime can wait.",
                healer = "Move first, then recover the raid.",
            },
            deathExplanation = "You stood in Flame Patch too long.",
            testAliases = { "patch", "fire" },
        },
        {
            id = "melt_armor",
            name = "Melt Armor",
            stageIds = { "ground" },
            spellIds = { 35410 },
            priority = "role_warning",
            duration = 8,
            normalText = "Melt Armor - tank swap",
            expertText = "Armor",
            newPlayerText = "Melt Armor is active. Tanks should follow the taunt plan and healers should cover the swap.",
            roleText = {
                tank = "Melt Armor on tank. Taunt if assigned.",
                healer = "Tank swap damage now.",
            },
            deathExplanation = "Melt Armor was not handled with a clean tank swap.",
            testAliases = { "armor", "melt" },
        },
        {
            id = "meteor",
            name = "Meteor",
            stageIds = { "ground" },
            spellIds = { 35181, 45680 },
            priority = "role_warning",
            duration = 6,
            normalText = "Meteor - spread and control adds",
            expertText = "Meteor",
            newPlayerText = "Meteor is happening. Keep spread and be ready to handle adds after impact.",
            roleText = {
                tank = "Prepare add pickup after Meteor.",
                ranged = "Keep spread for Meteor and swap to adds if assigned.",
            },
            deathExplanation = "Meteor impact or follow-up adds were not handled cleanly.",
            testAliases = { "meteor" },
        },
    },
})
