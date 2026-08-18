local ADDON_NAME, ns = ...
local Addon = TbcRaidCoach

Addon:RegisterEncounter({
    id = "kazrogal",
    name = "Kaz'rogal",
    raidId = "mount_hyjal",
    raidName = "Mount Hyjal",
    npcIds = { 17888 },
    icon = "Interface\\Icons\\Spell_Shadow_ManaBurn",
    summary = {
        "Mark drains mana and can kill players who run dry.",
        "Mana users must conserve and use potions intelligently.",
        "War Stomp can create tank and healer danger.",
    },
    phases = {
        { id = 1, name = "Boss", summary = "Single phase with increasing mana pressure." },
    },
    roles = {
        tank = {
            "Keep Shield Block or defensives ready around War Stomp and healer movement.",
        },
        healer = {
            "Conserve mana and rotate cooldowns as Mark pressure increases.",
            "Warn if you are close to empty before the next Mark.",
        },
        melee = {
            "Avoid unnecessary damage so healers can conserve mana.",
        },
        ranged = {
            "Use mana tools early enough that Mark does not empty you.",
        },
        special = {
            "Mana support assignments should be called before the first dangerous Mark.",
        },
    },
    consumables = { "healthstone", "super_healing_potion" },
    strategyProfiles = { "default", "conservative" },
    metadata = Addon:BuildMetadata("DBM-Raids-BC Hyjal/Kazrogal.lua spell triggers", true),
    timeline = {
        { role = "healer", seconds = 12, text = "Conserve mana for Mark" },
        { role = "ranged", seconds = 20, text = "Check mana before next Mark" },
        { role = "tank", seconds = 28, text = "Stomp damage window" },
    },
    abilities = {
        {
            id = "mark_of_kazrogal",
            name = "Mark of Kaz'rogal",
            spellIds = { 31447 },
            priority = "personal_danger",
            duration = 6,
            normalText = "Mark - manage mana",
            expertText = "Mark",
            newPlayerText = "Mark is draining mana. If you are low, use mana tools and stop wasteful casting.",
            roleText = {
                healer = "Mark active. Conserve mana and call if you are going empty.",
                ranged = "Mark active. Use mana tools before you hit zero.",
            },
            deathExplanation = "You died after Mark drained your mana and triggered dangerous damage.",
            testAliases = { "mark" },
        },
        {
            id = "war_stomp",
            name = "War Stomp",
            spellIds = { 31480 },
            priority = "role_warning",
            duration = 3,
            normalText = "War Stomp",
            expertText = "Stomp",
            newPlayerText = "War Stomp creates a short danger window. Tanks and healers should stabilize.",
            roleText = {
                tank = "War Stomp. Be ready for a spike.",
                healer = "War Stomp. Check the tank now.",
            },
            deathExplanation = "You died during the War Stomp damage window.",
            testAliases = { "stomp" },
        },
    },
})
