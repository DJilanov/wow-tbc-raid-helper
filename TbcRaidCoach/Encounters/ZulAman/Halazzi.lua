local ADDON_NAME, ns = ...
local Addon = TbcRaidCoach

Addon:RegisterEncounter({
    id = "halazzi",
    name = "Halazzi",
    raidId = "zulaman",
    raidName = "Zul'Aman",
    npcIds = { 23577 },
    aliases = { "lynx_avatar", "lynx" },
    icon = "Interface\\Icons\\Ability_Hunter_Pet_Cat",
    summary = {
        "Flame Shock dispels and lightning totem swaps keep raid damage stable.",
        "Spirit split phases pressure both tank control and raid healing.",
        "Enrage or frenzy windows need assigned removal or cooldown planning.",
    },
    phases = {
        { id = 1, name = "Combined", summary = "Tank the boss cleanly and remove Flame Shock while watching enrage pressure." },
        { id = 2, name = "Spirit Split", summary = "Control the spirit, kill totems fast, and stabilize split damage." },
    },
    roles = {
        tank = {
            "Keep boss and spirit controlled during split transitions.",
            "Call if enrage removal is late and use a defensive cooldown.",
        },
        healer = {
            "Dispel Flame Shock quickly if assigned and prepare for split-phase raid damage.",
        },
        melee = {
            "Swap to lightning totem immediately and avoid staying on boss through raid danger.",
        },
        ranged = {
            "Kill totems fast and help stabilize spirit phase add damage.",
        },
        special = {
            "Assign Flame Shock dispel, totem swaps, and enrage removal before pull.",
        },
    },
    consumables = { "healthstone", "super_healing_potion", "major_fire_protection_potion", "major_nature_protection_potion" },
    strategyProfiles = { "default", "conservative" },
    metadata = Addon:BuildMetadata("DBM-Raids-BC ZulAmanLegacy/Halazzi.lua spell triggers", true),
    timeline = {
        { role = "healer", seconds = 12, text = "Flame Shock dispel watch" },
        { role = "ranged", seconds = 24, text = "Totem swap watch" },
        { role = "tank", seconds = 32, text = "Spirit split control soon" },
    },
    abilities = {
        {
            id = "flame_shock",
            name = "Flame Shock",
            spellIds = { 43303 },
            priority = "personal_danger",
            duration = 12,
            normalText = "Flame Shock - dispel",
            expertText = "Shock",
            newPlayerText = "Flame Shock is active. Dispel it quickly if assigned or use a survival item if it is on you.",
            roleText = {
                healer = "Dispel Flame Shock quickly if this is your assignment.",
                special = "Call dispel coverage if the target is not being cleared.",
            },
            deathExplanation = "Flame Shock ticked too long or overlapped with other raid damage.",
            testAliases = { "flame", "shock", "dispel" },
        },
        {
            id = "enrage",
            name = "Enrage and Frenzy",
            spellIds = { 43139, 43290 },
            priority = "role_warning",
            duration = 8,
            normalText = "Enrage - remove or cooldown",
            expertText = "Enrage",
            newPlayerText = "Halazzi enraged or frenzied. Assigned players remove it, and tanks prepare for heavier damage.",
            roleText = {
                tank = "Use a defensive if enrage removal is late.",
                special = "Remove Enrage or call that it is unavailable.",
                healer = "Expect tank spikes until enrage is handled.",
            },
            deathExplanation = "Tank damage spiked while enrage or frenzy was active.",
            testAliases = { "enrage", "frenzy" },
        },
        {
            id = "lightning_totem",
            name = "Lightning Totem",
            spellIds = { 43302 },
            priority = "assigned_due",
            duration = 6,
            normalText = "Totem - kill it",
            expertText = "Totem",
            newPlayerText = "A lightning totem spawned. Swap and kill it before raid damage ramps.",
            roleText = {
                melee = "Swap to the totem if it is in range.",
                ranged = "Kill the totem immediately.",
                special = "Call the totem location and force a swap.",
            },
            deathExplanation = "Lightning totem lived too long and added avoidable raid damage.",
            testAliases = { "totem", "lightning" },
        },
    },
})
