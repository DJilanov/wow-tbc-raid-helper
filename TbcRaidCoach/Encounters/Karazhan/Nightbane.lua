local ADDON_NAME, ns = ...
local Addon = TbcRaidCoach

Addon:RegisterEncounter({
    id = "nightbane",
    name = "Nightbane",
    raidId = "karazhan",
    raidName = "Karazhan",
    npcIds = { 17225 },
    icon = "Interface\\Icons\\Ability_Mount_NetherdrakePurple",
    summary = {
        "Ground phase is about fear, Charred Earth, and tank control.",
        "Air phase adds and Smoking Blast targets need fast reaction.",
        "Avoid standing in fire during transitions.",
    },
    phases = {
        { id = 1, name = "Ground", summary = "Tank control, fear recovery, and Charred Earth movement." },
        { id = 2, name = "Air", summary = "Control skeletons and survive Smoking Blast." },
    },
    roles = {
        tank = {
            "Keep Nightbane facing safely and recover after fear.",
            "Prepare pickups after air phase lands.",
        },
        healer = {
            "Fear and Smoking Blast targets need fast recovery.",
            "Move from Charred Earth before healing.",
        },
        melee = {
            "Move out of Charred Earth immediately and recover after fear.",
        },
        ranged = {
            "Handle air phase skeletons and move from Charred Earth.",
        },
        special = {
            "Assign fear tools, skeleton control, and air phase positions.",
        },
    },
    consumables = { "healthstone", "super_healing_potion", "major_fire_protection_potion" },
    strategyProfiles = { "default", "conservative" },
    metadata = Addon:BuildMetadata("DBM-Raids-BC Karazhan/Nightbane.lua spell triggers", true),
    timeline = {
        { role = "tank", seconds = 30, text = "Fear recovery soon" },
        { role = "ranged", seconds = 45, text = "Air phase add watch" },
        { role = "healer", seconds = 60, text = "Smoking Blast target watch" },
    },
    abilities = {
        {
            id = "bellowing_roar",
            name = "Bellowing Roar",
            spellIds = { 36922 },
            priority = "role_warning",
            duration = 5,
            normalText = "Fear - recover",
            expertText = "Fear",
            newPlayerText = "Nightbane feared the raid. Recover position quickly and avoid standing in fire.",
            roleText = {
                tank = "Fear recovery. Reposition boss safely.",
                healer = "Fear recovery. Stabilize tank and fire damage.",
            },
            deathExplanation = "Fear caused players to stand in fire or lose tank control.",
            testAliases = { "fear", "roar" },
        },
        {
            id = "charred_earth",
            name = "Charred Earth",
            spellIds = { 30129 },
            priority = "personal_lethal",
            duration = 6,
            normalText = "Charred Earth - move",
            expertText = "Fire",
            newPlayerText = "You are standing in Charred Earth. Move out immediately.",
            roleText = {
                melee = "Move out of Charred Earth now.",
                ranged = "Move out and do not drag fire through the raid.",
                healer = "Move first; heal once safe.",
            },
            deathExplanation = "Charred Earth ticks killed you or forced too much healing.",
            testAliases = { "charred", "earth", "fire" },
        },
        {
            id = "smoking_blast",
            name = "Smoking Blast",
            spellIds = { 30128, 30130 },
            priority = "personal_danger",
            duration = 8,
            normalText = "Smoking Blast - survive",
            expertText = "Blast",
            newPlayerText = "Smoking Blast or Ash is on you. Use a survival item if low and let healers stabilize you.",
            roleText = {
                healer = "Smoking Blast target needs healing.",
                ranged = "If targeted, survive and keep air phase positioning.",
            },
            deathExplanation = "Smoking Blast or Ash damage was not stabilized during air phase.",
            testAliases = { "smoking", "blast", "ash" },
        },
        {
            id = "rain_of_bones",
            name = "Rain of Bones",
            spellIds = { 37098 },
            priority = "assigned_due",
            duration = 10,
            normalText = "Skeletons - control",
            expertText = "Bones",
            newPlayerText = "Skeletons are active. Follow your air phase add control assignment.",
            roleText = {
                ranged = "Control and kill skeletons now.",
                special = "Air phase add assignment active.",
            },
            deathExplanation = "Skeletons were not controlled during air phase.",
            testAliases = { "bones", "skeletons", "adds" },
        },
    },
})
