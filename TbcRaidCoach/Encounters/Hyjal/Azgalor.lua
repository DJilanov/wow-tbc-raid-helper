local ADDON_NAME, ns = ...
local Addon = TbcRaidCoach

Addon:RegisterEncounter({
    id = "azgalor",
    name = "Azgalor",
    raidId = "mount_hyjal",
    raidName = "Mount Hyjal",
    npcIds = { 17842 },
    icon = "Interface\\Icons\\Spell_Shadow_AuraOfDarkness",
    summary = {
        "Doom targets leave the raid and prepare to die safely.",
        "Rain of Fire must be left immediately.",
        "Silence can create tank danger; pre-position and plan healing.",
    },
    phases = {
        { id = 1, name = "Boss", summary = "Single phase with Doom and silence pressure." },
    },
    roles = {
        tank = {
            "Use defensives if healers are silenced or moving.",
        },
        healer = {
            "Pre-HoT or pre-shield before silence if your class can.",
            "Doom targets are not the healing priority if they are following the strategy.",
        },
        melee = {
            "Leave Rain of Fire instantly and do not follow Doom targets.",
        },
        ranged = {
            "If Doom targets you, move to the assigned death location immediately.",
        },
        special = {
            "Doom position and soulstone plan must be known before pull.",
        },
    },
    consumables = { "healthstone", "super_healing_potion", "major_fire_protection_potion" },
    strategyProfiles = { "default", "conservative" },
    metadata = Addon:BuildMetadata("DBM-Raids-BC Hyjal/Azgalor.lua spell triggers", true),
    timeline = {
        { role = "all", seconds = 8, text = "Watch Rain of Fire" },
        { role = "healer", seconds = 14, text = "Silence window soon" },
        { role = "ranged", seconds = 22, text = "Doom targets move out" },
    },
    abilities = {
        {
            id = "rain_of_fire",
            name = "Rain of Fire",
            spellIds = { 31340 },
            priority = "personal_lethal",
            duration = 5,
            normalText = "Move out of Rain of Fire",
            expertText = "Fire",
            newPlayerText = "You are standing in Rain of Fire. Move sideways out of it now.",
            roleText = {
                healer = "Move first. Resume healing after you are safe.",
                melee = "Run out of Rain of Fire now.",
            },
            deathExplanation = "You stayed in Rain of Fire too long.",
            testAliases = { "rain", "fire" },
        },
        {
            id = "doom",
            name = "Doom",
            spellIds = { 31347 },
            priority = "personal_lethal",
            duration = 20,
            normalText = "Doom on you - leave raid",
            expertText = "Doom",
            newPlayerText = "Doom is on you. Go to the assigned safe death spot now and do not run through the raid.",
            roleText = {
                healer = "Doom on you. Move out now; healing can wait.",
                ranged = "Doom on you. Move to the assigned edge.",
            },
            deathExplanation = "Doom killed you. The goal is to die away from the raid and avoid spawning danger inside the group.",
            testAliases = { "doom" },
        },
        {
            id = "howl_of_azgalor",
            name = "Howl of Azgalor",
            spellIds = { 31344 },
            priority = "role_warning",
            duration = 5,
            normalText = "Silence - tank danger",
            expertText = "Silence",
            newPlayerText = "The raid is silenced. Tanks may need defensives and healers need to recover fast.",
            roleText = {
                tank = "Silence active. Use a defensive if your health drops.",
                healer = "Silence active. Be ready to catch the tank when it ends.",
            },
            deathExplanation = "You died during the silence danger window.",
            testAliases = { "silence", "howl" },
        },
    },
})
