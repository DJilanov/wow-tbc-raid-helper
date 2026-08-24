local ADDON_NAME, ns = ...
local Addon = TbcRaidCoach

Addon:RegisterEncounter({
    id = "void_reaver",
    name = "Void Reaver",
    raidId = "tempest_keep",
    raidName = "Tempest Keep",
    npcIds = { 19516 },
    killNpcIds = { 19516 },
    aliases = { "vr", "voidreaver" },
    icon = "Interface\\Icons\\Spell_Arcane_Arcane04",
    summary = {
        "Arcane Orb targets and nearby players must move.",
        "Pounding creates predictable raid damage.",
        "Tanks need to handle knockbacks and threat stability.",
    },
    phases = {
        { id = 1, name = "Boss", summary = "Single phase with Arcane Orb movement and repeated raid damage." },
    },
    roles = {
        tank = {
            "Hold threat through knockbacks and keep the boss stable.",
        },
        healer = {
            "Prepare healing for Pounding and do not stand in Arcane Orb paths.",
        },
        melee = {
            "Stay aware of knockback and move if Orb threatens your area.",
        },
        ranged = {
            "Spread enough that Arcane Orb does not clip extra players.",
        },
        special = {
            "Set ranged spread rules before pull.",
        },
    },
    consumables = { "healthstone", "super_healing_potion", "major_arcane_protection_potion" },
    strategyProfiles = { "default", "conservative" },
    metadata = Addon:BuildMetadata("DBM-Raids-BC TheEye/VoidReaver.lua spell triggers", true),
    timeline = {
        { role = "ranged", seconds = 10, text = "Arcane Orb watch" },
        { role = "healer", seconds = 13, text = "Pounding raid damage" },
        { role = "tank", seconds = 20, text = "Knockback threat check" },
    },
    abilities = {
        {
            id = "arcane_orb",
            name = "Arcane Orb",
            spellIds = { 34172 },
            priority = "personal_lethal",
            duration = 6,
            timerLearning = false,
            normalText = "Arcane Orb - move",
            expertText = "Orb",
            newPlayerText = "Arcane Orb is coming toward you or your area. Move out immediately and do not drag it through players.",
            roleText = {
                ranged = "Move out of Arcane Orb and keep spread.",
                healer = "Move first. Healing can wait until you are safe.",
            },
            deathExplanation = "Arcane Orb hit you or nearby players because movement was late.",
            testAliases = { "orb", "arcane" },
        },
        {
            id = "pounding",
            name = "Pounding",
            spellIds = { 34162 },
            priority = "role_warning",
            duration = 6,
            timerLearning = false,
            normalText = "Pounding - raid damage",
            expertText = "Pound",
            newPlayerText = "Pounding is active. Use a survival item if low and keep healing assignments stable.",
            roleText = {
                healer = "Pounding raid damage now.",
            },
            deathExplanation = "Pounding damage landed while health was too low.",
            testAliases = { "pounding", "pound" },
        },
        {
            id = "knock_away",
            name = "Knock Away",
            spellIds = { 25778 },
            priority = "role_warning",
            duration = 4,
            timerLearning = false,
            normalText = "Knockback - watch threat",
            expertText = "Knock",
            newPlayerText = "Knock Away hit the tank. Tanks should stabilize threat and DPS should avoid pulling.",
            roleText = {
                tank = "Knockback happened. Rebuild threat immediately.",
            },
            deathExplanation = "Threat shifted after Knock Away and the boss hit the wrong target.",
            testAliases = { "knock", "threat" },
        },
    },
})
