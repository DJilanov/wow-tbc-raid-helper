local ADDON_NAME, ns = ...
local Addon = TbcRaidCoach

Addon:RegisterEncounter({
    id = "mother_shahraz",
    name = "Mother Shahraz",
    raidId = "black_temple",
    raidName = "Black Temple",
    npcIds = { 22947 },
    icon = "Interface\\Icons\\Spell_Shadow_Shadowfury",
    summary = {
        "Fatal Attraction teleports players together. Spread immediately.",
        "Shadow damage is dangerous. Bring resistance and shadow protection potions.",
        "Survive first. DPS and healing can wait during personal danger.",
    },
    phases = {
        { id = 1, name = "Boss", summary = "Single phase with repeated Fatal Attraction and shadow damage." },
    },
    roles = {
        tank = {
            "Keep Mother stable and avoid turning her into the raid.",
            "If Fatal Attraction hits you, move out and return only after danger ends.",
        },
        healer = {
            "Move first during Fatal Attraction. Healing can wait until you are safe.",
            "Top raid after Shriek and shadow aura ticks.",
        },
        melee = {
            "Run out immediately if teleported, then return after the debuff ends.",
            "Do not follow another Fatal Attraction target through the raid.",
        },
        ranged = {
            "Spread outward on Fatal Attraction and do not run through the raid stack.",
            "Use shadow protection tools if low.",
        },
        special = {
            "Set Fatal Attraction spread behavior and shadow resistance requirements before pull.",
        },
    },
    consumables = { "healthstone", "super_healing_potion", "major_shadow_protection_potion" },
    strategyProfiles = { "default", "left_right", "conservative" },
    metadata = Addon:BuildMetadata("DBM-Raids-BC BlackTemple/Shahraz.lua spell triggers", true),
    timeline = {
        { role = "all", seconds = 12, text = "Spread discipline check" },
        { role = "healer", seconds = 18, text = "Raid shadow damage" },
        { role = "ranged", seconds = 22, text = "Fatal Attraction soon" },
        { role = "melee", seconds = 22, text = "Fatal Attraction soon" },
    },
    abilities = {
        {
            id = "fatal_attraction",
            name = "Fatal Attraction",
            spellIds = { 41001, 40869 },
            priority = "personal_lethal",
            duration = 12,
            normalText = "Fatal Attraction - spread",
            expertText = "FA",
            newPlayerText = "You were teleported. Run away from the raid now. Do not return until the debuff ends. Use Healthstone if low.",
            roleText = {
                tank = "Fatal Attraction on you. Move out, survive, then return when safe.",
                healer = "Move first. Healing can wait until you are safe.",
                melee = "Sprint out immediately, then return only after the debuff ends.",
                ranged = "Stop casting and spread outward.",
            },
            classText = {
                WARLOCK = "Use Healthstone or Shadow Ward if low.",
                MAGE = "Blink away if safe; Ice Block only if you cannot escape.",
                ROGUE = "Sprint out; Cloak if damage will kill you.",
                DRUID = "Barkskin can help while spreading.",
            },
            deathExplanation = "You stayed too close to other players after Fatal Attraction or returned before the debuff ended.",
            testAliases = { "fatal", "fa", "attraction" },
        },
        {
            id = "sinful_beam",
            name = "Sinful Beam",
            spellIds = { 40823 },
            priority = "role_warning",
            duration = 4,
            normalText = "Shadow damage incoming",
            expertText = "Beam",
            newPlayerText = "Shadow damage is coming. Use a shadow protection potion or Healthstone if you are already low.",
            roleText = {
                healer = "Raid damage now. Stabilize after everyone is safely spread.",
            },
            deathExplanation = "Shadow damage landed while you were already low.",
            testAliases = { "beam", "shriek" },
        },
    },
})
