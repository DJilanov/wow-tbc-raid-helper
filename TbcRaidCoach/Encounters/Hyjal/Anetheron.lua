local ADDON_NAME, ns = ...
local Addon = TbcRaidCoach

Addon:RegisterEncounter({
    id = "anetheron",
    name = "Anetheron",
    raidId = "mount_hyjal",
    raidName = "Mount Hyjal",
    npcIds = { 17808 },
    icon = "Interface\\Icons\\Spell_Fire_Incinerate",
    summary = {
        "Inferno targets move away from the raid.",
        "Sleep targets need awareness and healer coverage.",
        "Carrion Swarm creates raid damage and healing pressure.",
    },
    phases = {
        { id = 1, name = "Boss", summary = "Single phase with infernal handling and raid damage." },
    },
    roles = {
        tank = {
            "Hold boss position and be ready for infernal chaos.",
            "Call if sleep or Carrion Swarm pressures healers.",
        },
        healer = {
            "Top Carrion Swarm damage, but move first if Inferno targets you.",
            "Assign a healer to the infernal tank if your raid uses one.",
        },
        melee = {
            "Do not chase infernals unless assigned.",
        },
        ranged = {
            "If Inferno targets you, run away from the raid and let the infernal tank pick it up.",
        },
        special = {
            "Infernal tank or kiter should be ready before every Inferno.",
        },
    },
    consumables = { "healthstone", "super_healing_potion", "major_fire_protection_potion" },
    strategyProfiles = { "default", "conservative" },
    metadata = Addon:BuildMetadata("DBM-Raids-BC Hyjal/Anetheron.lua spell triggers", true),
    timeline = {
        { role = "healer", seconds = 10, text = "Raid damage from Carrion Swarm" },
        { role = "special", seconds = 20, text = "Prepare infernal pickup" },
        { role = "ranged", seconds = 22, text = "Watch for Inferno target" },
    },
    abilities = {
        {
            id = "carrion_swarm",
            name = "Carrion Swarm",
            spellIds = { 31306 },
            priority = "role_warning",
            duration = 4,
            normalText = "Carrion Swarm damage",
            expertText = "Swarm",
            newPlayerText = "Carrion Swarm hit the raid. Stabilize health before the next mechanic.",
            roleText = {
                healer = "Raid damage now. Stabilize the group.",
            },
            deathExplanation = "You died during Carrion Swarm raid damage.",
            testAliases = { "swarm" },
        },
        {
            id = "sleep",
            name = "Sleep",
            spellIds = { 31298 },
            priority = "personal_danger",
            duration = 10,
            normalText = "Sleep on you",
            expertText = "Sleep",
            newPlayerText = "You are asleep and cannot act. Be ready to move when it ends.",
            deathExplanation = "You died while disabled by Sleep or before recovering afterward.",
            testAliases = { "sleep" },
        },
        {
            id = "inferno",
            name = "Inferno",
            spellIds = { 31299 },
            priority = "personal_lethal",
            duration = 6,
            normalText = "Inferno on you - move away",
            expertText = "Inferno",
            newPlayerText = "Inferno is on you. Run away from the raid and do not drag the infernal through players.",
            roleText = {
                ranged = "Move away and stop casting until the infernal is controlled.",
                healer = "Move away first. Healing can wait until the infernal lands safely.",
            },
            deathExplanation = "You were hit by Inferno or dragged the infernal through unsafe space.",
            testAliases = { "infernal", "inferno" },
        },
    },
})
