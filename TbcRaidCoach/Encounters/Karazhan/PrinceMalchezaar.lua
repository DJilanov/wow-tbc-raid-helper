local ADDON_NAME, ns = ...
local Addon = TbcRaidCoach

Addon:RegisterEncounter({
    id = "prince_malchezaar",
    name = "Prince Malchezaar",
    raidId = "karazhan",
    raidName = "Karazhan",
    npcIds = { 15690 },
    aliases = { "prince", "malchezaar" },
    icon = "Interface\\Icons\\Spell_Shadow_ShadowBolt",
    summary = {
        "Infernal placement controls the room.",
        "Enfeeble targets must avoid Shadow Nova.",
        "Phase changes increase pressure and can punish loose positioning.",
    },
    phases = {
        { id = 1, name = "Opening", summary = "Manage infernals and Enfeeble safely." },
        { id = 2, name = "Axes", summary = "Tank pressure increases and axes join the fight." },
        { id = 3, name = "Burn", summary = "Room pressure and survival checks decide the kill." },
    },
    roles = {
        tank = {
            "Keep Prince positioned so the raid has safe infernal space.",
            "Use mitigation during phase two tank pressure.",
        },
        healer = {
            "Do not chase Enfeeble targets into Shadow Nova danger.",
            "Stabilize tank during phase two and phase three.",
        },
        melee = {
            "If Enfeebled, get out before Shadow Nova.",
            "Respect infernal Hellfire zones.",
        },
        ranged = {
            "Watch infernal landing and keep safe spread.",
            "If Enfeebled, move away from Shadow Nova range.",
        },
        special = {
            "Set tank positioning and infernal movement calls before pull.",
        },
    },
    consumables = { "healthstone", "super_healing_potion", "major_shadow_protection_potion" },
    strategyProfiles = { "default", "conservative" },
    metadata = Addon:BuildMetadata("DBM-Raids-BC Karazhan/PrinceMalchezaar.lua spell triggers", true),
    timeline = {
        { role = "all", seconds = 18, text = "Shadow Nova and Enfeeble watch" },
        { role = "ranged", seconds = 45, text = "Infernal landing watch" },
        { role = "tank", seconds = 60, text = "Phase pressure check" },
    },
    abilities = {
        {
            id = "enfeeble",
            name = "Enfeeble",
            spellIds = { 30843 },
            priority = "personal_lethal",
            duration = 9,
            normalText = "Enfeeble - avoid Nova",
            expertText = "Enfeeble",
            newPlayerText = "You are Enfeebled. Move away from Prince before Shadow Nova and avoid all damage.",
            roleText = {
                melee = "Enfeebled. Get out before Shadow Nova.",
                ranged = "Enfeebled. Stay away from boss and infernals.",
                healer = "If Enfeebled, move first. Healing can wait.",
            },
            deathExplanation = "Enfeeble made damage lethal, usually from Shadow Nova or infernal fire.",
            testAliases = { "enfeeble" },
        },
        {
            id = "shadow_nova",
            name = "Shadow Nova",
            spellIds = { 30852 },
            priority = "personal_lethal",
            duration = 5,
            normalText = "Shadow Nova - get out",
            expertText = "Nova",
            newPlayerText = "Shadow Nova is casting. Move out if you are in range, especially if Enfeebled.",
            roleText = {
                melee = "Run out for Shadow Nova.",
                healer = "Do not stand in Nova range while recovering Enfeeble targets.",
            },
            deathExplanation = "Shadow Nova hit players who were Enfeebled or too close.",
            testAliases = { "nova", "shadow" },
        },
        {
            id = "infernal",
            name = "Infernal",
            spellIds = { 37277, 30859 },
            priority = "personal_danger",
            duration = 12,
            normalText = "Infernal - move from fire",
            expertText = "Infernal",
            newPlayerText = "Infernal landed or Hellfire is active. Move to safe ground without crossing dangerous boss range.",
            roleText = {
                ranged = "Move from infernal Hellfire and preserve room space.",
                healer = "Move first, then stabilize players forced to reposition.",
                tank = "Adjust boss only if infernal placement makes the raid unsafe.",
            },
            deathExplanation = "Infernal Hellfire covered the raid's safe space or killed players who stayed too close.",
            testAliases = { "infernal", "hellfire" },
        },
        {
            id = "summon_axes",
            name = "Summon Axes",
            spellIds = { 30891 },
            priority = "role_warning",
            duration = 8,
            normalText = "Axes active",
            expertText = "Axes",
            newPlayerText = "Prince summoned axes. Healers prepare for extra damage and players avoid unsafe movement.",
            roleText = {
                healer = "Axes active. Expect extra raid damage.",
                tank = "Phase pressure rising. Use mitigation if needed.",
            },
            deathExplanation = "Phase pressure rose while the raid was already unstable.",
            testAliases = { "axes", "phase2" },
        },
    },
})
