local ADDON_NAME, ns = ...
local Addon = TbcRaidCoach

Addon:RegisterEncounter({
    id = "nalorakk",
    name = "Nalorakk",
    raidId = "zulaman",
    raidName = "Zul'Aman",
    npcIds = { 23576 },
    aliases = { "bear_avatar", "bear" },
    icon = "Interface\\Icons\\Ability_Druid_Maul",
    summary = {
        "Two tanks swap cleanly between troll and bear pressure.",
        "Bear phase damage is the danger window; healers pre-position before the form change.",
        "Silence and charge pressure punish loose caster positioning.",
    },
    phases = {
        { id = 1, name = "Troll", summary = "Settle threat, keep caster spacing clean, and prepare the bear tank." },
        { id = 2, name = "Bear", summary = "Bear damage is heavier. Tanks and healers execute the swap without chasing." },
    },
    roles = {
        tank = {
            "Know which form you own and call the swap early.",
            "Use defensive cooldowns in bear windows if healer movement or silence overlaps.",
        },
        healer = {
            "Pre-position before bear phase so silence does not cut off tank healing.",
            "Keep HoTs or instant tools ready for the form swap.",
        },
        melee = {
            "Stay behind the boss and avoid chasing during tank repositioning.",
        },
        ranged = {
            "Keep enough spacing that charge or silence does not disrupt the whole caster group.",
        },
        special = {
            "Assign troll tank, bear tank, and a clear swap call before pull.",
        },
    },
    consumables = { "healthstone", "super_healing_potion" },
    strategyProfiles = { "default", "conservative" },
    metadata = Addon:BuildMetadata("DBM-Raids-BC ZulAmanLegacy/Nalorakk.lua spell triggers", true),
    timeline = {
        { role = "tank", seconds = 30, text = "Bear tank ready" },
        { role = "healer", seconds = 36, text = "Bear damage soon" },
        { role = "ranged", seconds = 18, text = "Stay spread for charge and silence" },
    },
    abilities = {
        {
            id = "bear_form",
            name = "Bear Form Swap",
            spellIds = {},
            priority = "assigned_due",
            duration = 8,
            normalText = "Tank swap for bear form",
            expertText = "Swap",
            newPlayerText = "Nalorakk changes forms. Tanks swap as assigned and healers prepare for heavier bear damage.",
            roleText = {
                tank = "Taunt or hand off exactly on the planned form swap.",
                healer = "Expect the bear tank to take the sharpest damage.",
                special = "Call the form swap before threat gets unstable.",
            },
            deathExplanation = "The form swap was late or the bear tank was not stabilized.",
            testAliases = { "bear", "swap", "form" },
        },
        {
            id = "silence",
            name = "Silence",
            spellIds = { 42398 },
            priority = "role_warning",
            duration = 4,
            normalText = "Silence - protect tank",
            expertText = "Silence",
            newPlayerText = "Silence is active. Healers should use instant tools before it lands and recover tank health quickly after.",
            roleText = {
                healer = "Use pre-healing and instant tools so tank health does not collapse during silence.",
                ranged = "Keep spacing so silence does not shut down every caster at once.",
            },
            deathExplanation = "Tank damage landed while healing was blocked by silence.",
            testAliases = { "silence", "roar" },
        },
    },
})
