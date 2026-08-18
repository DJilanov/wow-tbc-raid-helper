local ADDON_NAME, ns = ...
local Addon = TbcRaidCoach

Addon:RegisterEncounter({
    id = "curator",
    name = "The Curator",
    raidId = "karazhan",
    raidName = "Karazhan",
    npcIds = { 15691 },
    aliases = { "the_curator" },
    icon = "Interface\\Icons\\Spell_Arcane_Arcane04",
    summary = {
        "Kill Astral Flares quickly to reduce raid damage.",
        "Evocation is the burn window.",
        "Arcane Infusion makes one player a strong damage window but not a reason to ignore adds.",
    },
    phases = {
        { id = 1, name = "Flares", summary = "Control Astral Flares until Evocation." },
        { id = 2, name = "Evocation", summary = "Burn boss hard during Evocation." },
    },
    roles = {
        tank = {
            "Keep Curator stable and let the raid manage flares.",
        },
        healer = {
            "Flares create repeated raid damage. Stabilize before Evocation greed.",
        },
        melee = {
            "Swap to flares quickly unless your raid assigns otherwise.",
        },
        ranged = {
            "Kill flares fast and prepare cooldowns for Evocation.",
        },
        special = {
            "Assign flare kill priority and Evocation cooldown plan.",
        },
    },
    consumables = { "healthstone", "super_healing_potion", "major_arcane_protection_potion" },
    strategyProfiles = { "default", "aggressive", "conservative" },
    metadata = Addon:BuildMetadata("DBM-Raids-BC Karazhan/Curator.lua spell triggers", true),
    timeline = {
        { role = "ranged", seconds = 10, text = "Flare kill priority" },
        { role = "healer", seconds = 14, text = "Raid damage from flares" },
        { role = "all", seconds = 110, text = "Evocation burn soon" },
    },
    abilities = {
        {
            id = "astral_flare",
            name = "Astral Flare",
            spellIds = { 30235 },
            priority = "assigned_due",
            duration = 6,
            normalText = "Kill Astral Flare",
            expertText = "Flare",
            newPlayerText = "Astral Flare spawned. Swap and kill it quickly unless your raid leader assigned you otherwise.",
            roleText = {
                ranged = "Swap to Astral Flare now.",
                melee = "Swap to flare if assigned.",
                healer = "Flare active. Expect raid damage.",
            },
            deathExplanation = "Astral Flares stayed alive too long and overwhelmed healing.",
            testAliases = { "flare", "add" },
        },
        {
            id = "evocation",
            name = "Evocation",
            spellIds = { 30254 },
            priority = "role_warning",
            duration = 20,
            normalText = "Evocation - burn boss",
            expertText = "Burn",
            newPlayerText = "Curator is Evocating. This is the damage window. Burn the boss after flares are under control.",
            roleText = {
                melee = "Burn Curator during Evocation.",
                ranged = "Use damage cooldowns during Evocation.",
                healer = "Damage is lower during Evocation; recover mana and stabilize.",
            },
            deathExplanation = "The raid missed too much boss damage during Evocation.",
            testAliases = { "evocation", "evo" },
        },
        {
            id = "arcane_infusion",
            name = "Arcane Infusion",
            spellIds = { 30403 },
            priority = "personal_danger",
            duration = 8,
            normalText = "Arcane Infusion - use window",
            expertText = "Infusion",
            newPlayerText = "Arcane Infusion is on you. Use the damage boost but do not ignore active adds or survival.",
            roleText = {
                ranged = "Use Arcane Infusion for burst while still respecting flares.",
                melee = "Use Arcane Infusion if safe.",
            },
            deathExplanation = "The damage window was wasted or caused add control to fall behind.",
            testAliases = { "infusion" },
        },
    },
})
