local ADDON_NAME, ns = ...
local Addon = TbcRaidCoach

Addon:RegisterEncounter({
    id = "terestian_illhoof",
    name = "Terestian Illhoof",
    raidId = "karazhan",
    raidName = "Karazhan",
    npcIds = { 15688 },
    aliases = { "illhoof", "terestian" },
    icon = "Interface\\Icons\\Spell_Shadow_DemonBreath",
    summary = {
        "Demon Chains/Sacrifice targets must be freed immediately.",
        "Kil'rek and imp control determine healer pressure.",
        "Use the weakened window for damage if your group is stable.",
    },
    phases = {
        { id = 1, name = "Boss", summary = "Single phase with sacrifice saves and add pressure." },
    },
    roles = {
        tank = {
            "Control Illhoof and Kil'rek without letting imps overwhelm healers.",
        },
        healer = {
            "Sacrifice targets need immediate attention and healing.",
        },
        melee = {
            "Swap to Demon Chains immediately.",
        },
        ranged = {
            "Swap to Demon Chains and help manage imps.",
        },
        special = {
            "Assign chain focus and imp control before pull.",
        },
    },
    consumables = { "healthstone", "super_healing_potion", "major_fire_protection_potion" },
    strategyProfiles = { "default", "conservative" },
    metadata = Addon:BuildMetadata("DBM-Raids-BC Karazhan/TerestianIllhoof.lua spell triggers", true),
    timeline = {
        { role = "all", seconds = 35, text = "Sacrifice chain watch" },
        { role = "ranged", seconds = 45, text = "Imp control check" },
    },
    abilities = {
        {
            id = "sacrifice",
            name = "Sacrifice",
            spellIds = { 30115 },
            priority = "personal_lethal",
            duration = 12,
            normalText = "Sacrifice - break chains",
            expertText = "Chains",
            newPlayerText = "Sacrifice is active. If it is you, call it. Everyone swaps to the chains immediately.",
            roleText = {
                melee = "Swap to Demon Chains now.",
                ranged = "Swap to Demon Chains now.",
                healer = "Sacrifice target needs emergency healing.",
            },
            deathExplanation = "Demon Chains were not killed quickly enough.",
            testAliases = { "sacrifice", "chains", "chain" },
        },
        {
            id = "weakened",
            name = "Weakened",
            spellIds = { 30065 },
            priority = "role_warning",
            duration = 12,
            normalText = "Weakened - damage window",
            expertText = "Weakened",
            newPlayerText = "Illhoof is weakened. Use the damage window if chains and imps are controlled.",
            roleText = {
                melee = "Damage window. Burn if the raid is stable.",
                ranged = "Damage window. Burn if chains are clear.",
            },
            deathExplanation = "The weakened damage window was missed or used while adds were uncontrolled.",
            testAliases = { "weakened", "burn" },
        },
        {
            id = "imp_spawn",
            name = "Imp Spawn",
            spellIds = { 30066 },
            priority = "assigned_due",
            duration = 8,
            normalText = "Imps spawning - control",
            expertText = "Imps",
            newPlayerText = "Imps are spawning. Follow your assigned AoE or control plan.",
            roleText = {
                ranged = "Control or AoE imps as assigned.",
                healer = "Imp pressure rising. Stabilize raid damage.",
            },
            deathExplanation = "Imps overwhelmed the raid while chain saves were late.",
            testAliases = { "imp", "imps" },
        },
    },
})
