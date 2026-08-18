local ADDON_NAME, ns = ...
local Addon = TbcRaidCoach

Addon:RegisterEncounter({
    id = "attumen",
    name = "Attumen the Huntsman",
    raidId = "karazhan",
    raidName = "Karazhan",
    npcIds = { 16151, 16152 },
    aliases = { "midnight", "attumen" },
    icon = "Interface\\Icons\\Ability_Mount_NightmareHorse",
    summary = {
        "Tanks split Midnight and Attumen until they merge.",
        "Curse removal and tank threat matter more than raw damage.",
        "Melee should respect cleave and knockdown windows.",
    },
    phases = {
        { id = 1, name = "Midnight", portraitNpcId = 16151, summary = "Open on Midnight and be ready for Attumen pickup." },
        { id = 2, name = "Mounted", portraitNpcId = 16152, summary = "After the merge, stabilize threat and keep curse removal moving." },
    },
    roles = {
        tank = {
            "Pick up Attumen quickly when he joins.",
            "Face the boss away from the raid after the mount phase starts.",
        },
        healer = {
            "Watch both tanks before the merge and remove Intangible Presence quickly.",
        },
        melee = {
            "Stay behind and step away if knockdown or cleave positioning gets unsafe.",
        },
        ranged = {
            "Keep range stable and help call curse removal if assigned.",
        },
        special = {
            "Assign a decurser before pull.",
        },
    },
    consumables = { "healthstone", "super_healing_potion" },
    strategyProfiles = { "default", "conservative" },
    metadata = Addon:BuildMetadata("DBM-Raids-BC Karazhan/Attumen.lua spell triggers", true),
    timeline = {
        { role = "tank", seconds = 8, text = "Prepare Attumen pickup" },
        { role = "healer", seconds = 20, text = "Curse dispel watch" },
    },
    abilities = {
        {
            id = "knockdown",
            name = "Knockdown",
            spellIds = { 29711 },
            priority = "role_warning",
            duration = 4,
            normalText = "Knockdown - threat check",
            expertText = "Knockdown",
            newPlayerText = "Knockdown can create threat and positioning problems. Tanks stabilize and melee stay behind.",
            roleText = {
                tank = "Knockdown happened. Rebuild threat and keep the boss facing away.",
                melee = "Stay behind and avoid cleave after knockdown.",
            },
            deathExplanation = "Threat or facing became unstable after knockdown.",
            testAliases = { "knockdown", "knock" },
        },
        {
            id = "intangible_presence",
            name = "Intangible Presence",
            spellIds = { 29833 },
            priority = "personal_danger",
            duration = 8,
            normalText = "Curse - decurse",
            expertText = "Curse",
            newPlayerText = "Intangible Presence is a dangerous curse. Decurse it quickly or call for removal.",
            roleText = {
                healer = "Remove Intangible Presence quickly.",
                special = "Decurse assignment active now.",
            },
            deathExplanation = "The curse stayed up and reduced the raid's ability to stabilize damage.",
            testAliases = { "curse", "presence" },
        },
        {
            id = "mounted_phase",
            name = "Mounted Phase",
            spellIds = { 29799 },
            priority = "assigned_due",
            duration = 6,
            normalText = "Mounted phase - stabilize",
            expertText = "Merge",
            newPlayerText = "Attumen mounted Midnight. Stop risky movement and let tanks stabilize the merged boss.",
            roleText = {
                tank = "Merged boss active. Establish threat and facing.",
                healer = "Merged phase started. Tank damage may spike.",
            },
            deathExplanation = "The merge created unstable threat or tank damage.",
            testAliases = { "merge", "mounted", "phase" },
        },
    },
})
