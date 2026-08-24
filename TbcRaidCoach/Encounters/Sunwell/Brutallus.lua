local ADDON_NAME, ns = ...
local Addon = TbcRaidCoach

Addon:RegisterEncounter({
    id = "brutallus",
    name = "Brutallus",
    raidId = "sunwell_plateau",
    raidName = "Sunwell Plateau",
    npcIds = { 24882 },
    aliases = { "brut" },
    icon = "Interface\\Icons\\Spell_Fire_FelFire",
    summary = {
        "Burn targets move away without crossing Meteor Slash groups.",
        "Meteor Slash stacks require disciplined group positioning.",
        "Stomp and tank swaps create the highest tank death risk.",
    },
    phases = {
        { id = 1, name = "Burn", summary = "Single-phase execution check with Burn movement, Meteor Slash groups, and a hard enrage." },
    },
    roles = {
        tank = {
            "Coordinate taunts around Stomp and Meteor Slash stacks.",
            "Call defensive cooldowns before Stomp windows when healing is strained.",
        },
        healer = {
            "Track Burn target movement and tank Stomp damage at the same time.",
            "Do not chase Burn targets through the slash stack unless assigned.",
        },
        melee = {
            "Stay in your assigned slash group and never follow a Burn target through the raid.",
        },
        ranged = {
            "Move Burn out immediately and return only when the path is safe.",
            "Maintain your assigned slash side or ranged position.",
        },
        special = {
            "Assign slash groups, Burn lanes, taunt order, and tank cooldown coverage before pull.",
        },
    },
    consumables = { "healthstone", "super_healing_potion", "major_fire_protection_potion" },
    strategyProfiles = { "default", "conservative", "aggressive" },
    metadata = Addon:BuildMetadata("DBM-Raids-BC Sunwell/Brutallus.lua spell triggers", true),
    timeline = {
        { role = "all", seconds = 12, text = "Meteor Slash group check" },
        { role = "ranged", seconds = 20, text = "Burn movement watch" },
        { role = "tank", seconds = 31, text = "Stomp taunt and cooldown watch" },
        { role = "healer", seconds = 31, text = "Tank spike soon" },
    },
    abilities = {
        {
            id = "burn",
            name = "Burn",
            spellIds = { 46394, 45141 },
            priority = "personal_lethal",
            duration = 60,
            normalText = "Burn - move to lane",
            expertText = "Burn",
            newPlayerText = "Burn is on you. Move to the assigned lane immediately without crossing Meteor Slash groups.",
            roleText = {
                ranged = "Move Burn out through your assigned lane and stay healable.",
                healer = "Move first if Burn is on you; otherwise keep Burn targets alive.",
                melee = "If Burn targets you, leave melee through the safe side.",
            },
            deathExplanation = "Burn spread through the raid or the target moved out of healing range.",
            testAliases = { "burn" },
        },
        {
            id = "meteor_slash",
            name = "Meteor Slash",
            spellIds = { 45150 },
            priority = "assigned_due",
            duration = 6,
            normalText = "Meteor Slash - hold group",
            expertText = "Slash",
            newPlayerText = "Meteor Slash is active. Stay with your assigned soak group so the hit is shared correctly.",
            roleText = {
                tank = "Keep the slash group aligned and do not turn the boss through the raid.",
                melee = "Stay in your assigned group unless Burn forces you out.",
                special = "Check stack counts and call group stability.",
            },
            deathExplanation = "Meteor Slash was not shared correctly or stacks became unstable.",
            testAliases = { "slash", "meteor" },
        },
        {
            id = "stomp",
            name = "Stomp",
            spellIds = { 45185 },
            priority = "role_warning",
            duration = 6,
            normalText = "Stomp - tank danger",
            expertText = "Stomp",
            newPlayerText = "Stomp is on the tank. Taunt and defensive assignments must happen cleanly.",
            roleText = {
                tank = "Execute the planned taunt or defensive response.",
                healer = "Tank is vulnerable after Stomp. Prioritize tank healing.",
                special = "Call the taunt and cooldown assignment.",
            },
            deathExplanation = "Stomp left the tank vulnerable and the swap or healing response was late.",
            testAliases = { "stomp", "taunt" },
        },
    },
})
