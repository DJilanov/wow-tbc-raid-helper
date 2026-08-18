local ADDON_NAME, ns = ...
local Addon = TbcRaidCoach

Addon:RegisterEncounter({
    id = "akilzon",
    name = "Akil'zon",
    raidId = "zulaman",
    raidName = "Zul'Aman",
    npcIds = { 23574 },
    aliases = { "akil_zon", "eagle_avatar", "eagle" },
    icon = "Interface\\Icons\\Spell_Nature_ChainLightning",
    summary = {
        "Electrical Storm requires a fast collapse under the target.",
        "Spread before storm windows so chain damage stays controlled.",
        "Healers stabilize the raid immediately after each storm stack breaks.",
    },
    phases = {
        { id = 1, name = "Eagle", summary = "Single phase with repeated storm collapse, chain lightning spacing, and raid recovery." },
    },
    roles = {
        tank = {
            "Hold the boss steady so the raid has predictable space to collapse.",
        },
        healer = {
            "Pre-heal storm targets and prepare raid recovery after the stack disperses.",
        },
        melee = {
            "Collapse under Electrical Storm immediately, then spread back out.",
        },
        ranged = {
            "Keep normal spacing until storm is called, then collapse under the target.",
        },
        special = {
            "Assign one storm stack point and call collapse/disperse clearly.",
        },
    },
    consumables = { "healthstone", "super_healing_potion", "major_nature_protection_potion" },
    strategyProfiles = { "default", "conservative" },
    metadata = Addon:BuildMetadata("DBM-Raids-BC ZulAmanLegacy/Akilzon.lua spell triggers", true),
    timeline = {
        { role = "all", seconds = 30, text = "Storm stack soon" },
        { role = "healer", seconds = 34, text = "Storm healing window" },
        { role = "special", seconds = 34, text = "Call collapse target" },
    },
    abilities = {
        {
            id = "electrical_storm",
            name = "Electrical Storm",
            spellIds = { 43648 },
            priority = "personal_lethal",
            duration = 8,
            normalText = "Storm - stack under target",
            expertText = "Storm",
            newPlayerText = "Electrical Storm is active. Run under the storm target immediately, then spread again when it ends.",
            roleText = {
                healer = "Collapse under the target and prepare raid recovery after storm.",
                ranged = "Stop casting and get under the target now.",
                melee = "Move under the target even if it costs uptime.",
                special = "Call the storm target and reset spread after it ends.",
            },
            deathExplanation = "Electrical Storm killed players because the raid did not stack under the target in time.",
            testAliases = { "storm", "electrical", "akilzon" },
        },
    },
})
