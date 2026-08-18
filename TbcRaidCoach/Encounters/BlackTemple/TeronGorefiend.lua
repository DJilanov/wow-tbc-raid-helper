local ADDON_NAME, ns = ...
local Addon = TbcRaidCoach

Addon:RegisterEncounter({
    id = "teron_gorefiend",
    name = "Teron Gorefiend",
    raidId = "black_temple",
    raidName = "Black Temple",
    npcIds = { 22871 },
    icon = "Interface\\Icons\\Spell_Shadow_AnimateDead",
    summary = {
        "Shadow of Death players must execute ghost duty.",
        "Ghost constructs must be slowed, controlled, and killed away from the raid.",
        "Incinerate and Crushing Shadows create healer pressure.",
    },
    phases = {
        { id = 1, name = "Boss", summary = "Single phase with recurring Shadow of Death ghost checks." },
        { id = 2, name = "Ghost", summary = "Affected players control constructs after death." },
    },
    roles = {
        tank = {
            "Keep boss stable and call if healer pressure spikes.",
        },
        healer = {
            "Dispel or heal Incinerate and Crushing Shadows targets according to assignment.",
            "Do not overcommit to Shadow of Death targets who must prepare for ghost duty.",
        },
        melee = {
            "Keep attacking, but be ready to switch if constructs reach the raid.",
        },
        ranged = {
            "If Shadow of Death targets you, move to the ghost spot and prepare your ghost buttons.",
        },
        special = {
            "Ghost players must slow, shackle, and kill constructs before they reach the raid.",
        },
    },
    consumables = { "healthstone", "super_healing_potion" },
    strategyProfiles = { "default", "conservative" },
    metadata = Addon:BuildMetadata("DBM-Raids-BC BlackTemple/TeronGorefiend.lua spell triggers", true),
    timeline = {
        { role = "all", seconds = 20, text = "Shadow of Death soon" },
        { role = "healer", seconds = 24, text = "Crushing Shadows target" },
        { role = "special", seconds = 55, text = "Ghost constructs spawn" },
    },
    abilities = {
        {
            id = "shadow_of_death",
            name = "Shadow of Death",
            spellIds = { 40251 },
            priority = "personal_lethal",
            duration = 55,
            normalText = "Shadow of Death - prepare ghost",
            expertText = "Ghost",
            newPlayerText = "Shadow of Death is on you. Move to the ghost spot and prepare to control constructs after you die.",
            roleText = {
                healer = "Shadow of Death on you. Move out; your ghost duty matters more than healing now.",
                ranged = "Move to the ghost area and get ready for ghost buttons.",
                melee = "Move out early so constructs do not spawn in melee.",
            },
            deathExplanation = "Shadow of Death killed you as expected. The failure is only if constructs reached the raid afterward.",
            testAliases = { "shadow", "death", "ghost" },
        },
        {
            id = "crushing_shadows",
            name = "Crushing Shadows",
            spellIds = { 40243 },
            priority = "personal_danger",
            duration = 15,
            normalText = "Crushing Shadows on you",
            expertText = "Crush",
            newPlayerText = "Crushing Shadows makes you take more shadow damage. Use a survival item if low.",
            roleText = {
                healer = "Crushing Shadows target needs attention.",
            },
            deathExplanation = "You died while vulnerable from Crushing Shadows.",
            testAliases = { "crush", "shadows" },
        },
        {
            id = "incinerate",
            name = "Incinerate",
            spellIds = { 40239 },
            priority = "role_warning",
            duration = 4,
            normalText = "Incinerate - heal target",
            expertText = "Incinerate",
            newPlayerText = "Incinerate is heavy damage. Healers stabilize the target quickly.",
            roleText = {
                healer = "Incinerate damage now. Heal or cleanse if assigned.",
            },
            deathExplanation = "You died during Incinerate damage.",
            testAliases = { "incinerate", "fire" },
        },
    },
})
