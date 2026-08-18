local ADDON_NAME, ns = ...
local Addon = TbcRaidCoach

Addon:RegisterEncounter({
    id = "janalai",
    name = "Jan'alai",
    raidId = "zulaman",
    raidName = "Zul'Aman",
    npcIds = { 23578 },
    aliases = { "jan_alai", "dragonhawk_avatar", "dragonhawk" },
    icon = "Interface\\Icons\\Spell_Fire_Fire",
    summary = {
        "Fire Bombs require immediate movement to a safe gap.",
        "Flame Breath targets move away from the raid path.",
        "Hatcher and egg control must be deliberate so dragonhawks do not overwhelm the room.",
    },
    phases = {
        { id = 1, name = "Boss", summary = "Handle Flame Breath and hatcher control while preserving safe movement lanes." },
        { id = 2, name = "Bombs", summary = "Stop tunneling and move through safe bomb gaps until the room clears." },
    },
    roles = {
        tank = {
            "Keep Jan'alai stable and avoid dragging breath through the group.",
            "Be ready to pick up dragonhawks if hatches get messy.",
        },
        healer = {
            "Watch Flame Breath targets and bomb movement damage.",
            "Prepare for add damage when hatchers release dragonhawks.",
        },
        melee = {
            "Move instantly during Fire Bombs and help control dragonhawks if assigned.",
        },
        ranged = {
            "Swap to hatchers or dragonhawks on call and maintain bomb escape space.",
        },
        special = {
            "Assign left and right hatcher control plus a clear Fire Bomb movement call.",
        },
    },
    consumables = { "healthstone", "super_healing_potion", "major_fire_protection_potion" },
    strategyProfiles = { "default", "conservative" },
    metadata = Addon:BuildMetadata("DBM-Raids-BC ZulAmanLegacy/Janalai.lua spell triggers", true),
    timeline = {
        { role = "ranged", seconds = 25, text = "Watch hatcher call" },
        { role = "all", seconds = 45, text = "Fire Bomb movement soon" },
        { role = "healer", seconds = 47, text = "Bomb recovery healing" },
    },
    abilities = {
        {
            id = "flame_breath",
            name = "Flame Breath",
            spellIds = { 43140 },
            priority = "personal_danger",
            duration = 6,
            normalText = "Breath target - move clear",
            expertText = "Breath",
            newPlayerText = "Flame Breath targets you. Move so the breath does not cross other players.",
            roleText = {
                ranged = "Move out of the raid path before breath lands.",
                healer = "Move first, then heal the breath target.",
            },
            deathExplanation = "Flame Breath hit extra players or forced movement through unsafe space.",
            testAliases = { "breath", "flame" },
        },
        {
            id = "fire_bombs",
            name = "Fire Bombs",
            spellIds = { 42630 },
            priority = "personal_lethal",
            duration = 12,
            normalText = "Bombs - find safe gap",
            expertText = "Bombs",
            newPlayerText = "Fire Bombs are active. Stop casting, find a gap, and do not step through bombs.",
            roleText = {
                melee = "Leave the boss if the safe gap is not in melee.",
                ranged = "Move through a clear lane and keep space for others.",
                healer = "Move first; use instant heals while repositioning.",
            },
            deathExplanation = "Fire Bombs killed players who did not move to a safe gap.",
            testAliases = { "bomb", "bombs", "firebomb" },
        },
        {
            id = "hatchers",
            name = "Hatcher Adds",
            spellIds = { 43962 },
            priority = "assigned_due",
            duration = 10,
            normalText = "Hatchers - execute egg plan",
            expertText = "Eggs",
            newPlayerText = "Hatchers are active. Follow your side assignment and control released dragonhawks.",
            roleText = {
                ranged = "Swap to hatchers or dragonhawks if your side is assigned.",
                tank = "Pick up loose dragonhawks quickly.",
                special = "Control egg releases according to the planned left/right timing.",
            },
            deathExplanation = "Too many dragonhawks spawned or loose adds reached healers.",
            testAliases = { "hatcher", "eggs", "dragonhawks" },
        },
    },
})
