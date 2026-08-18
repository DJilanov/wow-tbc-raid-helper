local ADDON_NAME, ns = ...
local Addon = TbcRaidCoach

Addon:RegisterEncounter({
    id = "magtheridon",
    name = "Magtheridon",
    raidId = "magtheridons_lair",
    raidName = "Magtheridon's Lair",
    npcIds = { 17257 },
    aliases = { "mag", "magtheridon" },
    icon = "Interface\\Icons\\Spell_Shadow_DemonForm",
    summary = {
        "Channelers must be controlled and interrupted before Magtheridon releases.",
        "Blast Nova requires coordinated cube clicks.",
        "Phase three debris and movement punish late reactions.",
    },
    phases = {
        { id = 1, name = "Channelers", summary = "Kill and interrupt Hellfire Channelers before release." },
        { id = 2, name = "Magtheridon", summary = "Coordinate cube clicks to stop Blast Nova." },
        { id = 3, name = "Debris", summary = "Survive cave-in/debris while continuing cube assignments." },
    },
    roles = {
        tank = {
            "Pick up assigned channelers and stabilize Magtheridon after release.",
            "Use mitigation when cube timing or healer movement is unstable.",
        },
        healer = {
            "Cover split channeler tanks, then prepare for Blast Nova and debris movement.",
        },
        melee = {
            "Interrupt channeler heals and follow cube assignment if assigned.",
        },
        ranged = {
            "Kill channelers, handle infernals, and execute cube assignment if assigned.",
        },
        special = {
            "Assign five cube clickers plus backups, channeler interrupts, and infernal control.",
        },
    },
    consumables = { "healthstone", "super_healing_potion", "major_fire_protection_potion" },
    strategyProfiles = { "default", "conservative" },
    metadata = Addon:BuildMetadata("DBM-Raids-BC MagtheridonsLair/Magtheridon.lua spell triggers", true),
    timeline = {
        { role = "special", seconds = 1, text = "Channeler tank and interrupt assignments" },
        { role = "all", seconds = 120, text = "Magtheridon release" },
        { role = "special", seconds = 174, text = "Blast Nova cube rotation soon" },
    },
    abilities = {
        {
            id = "dark_mending",
            name = "Dark Mending",
            spellIds = { 30528 },
            priority = "assigned_due",
            duration = 4,
            normalText = "Interrupt channeler heal",
            expertText = "Kick heal",
            newPlayerText = "A Hellfire Channeler is casting Dark Mending. Interrupt immediately if assigned.",
            roleText = {
                melee = "Interrupt Dark Mending now.",
                ranged = "Interrupt or stop Dark Mending if assigned.",
                special = "Channeler interrupt assignment active.",
            },
            deathExplanation = "Channelers healed because interrupts were late.",
            testAliases = { "mending", "heal", "interrupt" },
        },
        {
            id = "summon_infernal",
            name = "Summon Infernal",
            spellIds = { 30511 },
            priority = "role_warning",
            duration = 8,
            normalText = "Infernal - control",
            expertText = "Infernal",
            newPlayerText = "A channeler summoned an infernal. Control or move away from it according to assignment.",
            roleText = {
                ranged = "Help control infernals if assigned.",
                healer = "Infernal pressure active. Watch loose damage.",
            },
            deathExplanation = "Infernal control failed and added avoidable damage.",
            testAliases = { "infernal", "add" },
        },
        {
            id = "blast_nova",
            name = "Blast Nova",
            spellIds = { 30616 },
            priority = "personal_lethal",
            duration = 8,
            normalText = "Blast Nova - click cubes",
            expertText = "Cubes",
            newPlayerText = "Blast Nova is casting. Assigned cube clickers must click now. Everyone else avoid interfering.",
            roleText = {
                special = "Cube assignment active now. Click your cube.",
                healer = "Blast Nova cast. Prepare for damage if cubes are late.",
            },
            deathExplanation = "Blast Nova was not interrupted by cube clicks.",
            testAliases = { "nova", "blast", "cube", "cubes" },
        },
        {
            id = "debris",
            name = "Debris",
            spellIds = { 36449 },
            priority = "personal_danger",
            duration = 8,
            normalText = "Debris - move",
            expertText = "Debris",
            newPlayerText = "Phase three debris is active. Move out of danger while keeping cube assignments ready.",
            roleText = {
                ranged = "Move from debris and keep cube path clear.",
                healer = "Move first; heal once safe.",
                tank = "Debris phase. Keep Magtheridon stable while raid moves.",
            },
            deathExplanation = "Debris damage stacked with Blast Nova or tank pressure.",
            testAliases = { "debris", "phase3" },
        },
    },
})
