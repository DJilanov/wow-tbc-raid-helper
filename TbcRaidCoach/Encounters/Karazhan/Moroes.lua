local ADDON_NAME, ns = ...
local Addon = TbcRaidCoach

Addon:RegisterEncounter({
    id = "moroes",
    name = "Moroes",
    raidId = "karazhan",
    raidName = "Karazhan",
    npcIds = { 15687 },
    icon = "Interface\\Icons\\Ability_Rogue_SliceDice",
    summary = {
        "Crowd control and kill order on guests decide the pull.",
        "Garrote targets need healing attention for a long time.",
        "Interrupt guest heals and recover threat after Gouge or Vanish.",
    },
    phases = {
        { id = 1, name = "Guests", summary = "Control adds, kill assigned guests, and keep Moroes stable." },
        { id = 2, name = "Cleanup", summary = "After guests are handled, manage Garrote and tank control." },
    },
    roles = {
        tank = {
            "Keep Moroes and loose guests controlled through Gouge and Vanish.",
            "Call when Gouge or Blind creates a threat risk.",
        },
        healer = {
            "Track Garrote targets and tanks at the same time.",
            "Do not let guest casts finish if you are assigned to interrupt.",
        },
        melee = {
            "Swap to assigned guests and interrupt Holy Light or Greater Heal.",
        },
        ranged = {
            "Maintain crowd control and help burn the assigned kill target.",
        },
        special = {
            "Assign guest kill order, CC, and interrupt coverage before pull.",
        },
    },
    consumables = { "healthstone", "super_healing_potion" },
    strategyProfiles = { "default", "conservative" },
    metadata = Addon:BuildMetadata("DBM-Raids-BC Karazhan/Moroes.lua spell triggers", true),
    timeline = {
        { role = "special", seconds = 5, text = "CC and kill order check" },
        { role = "healer", seconds = 35, text = "Garrote healing watch" },
        { role = "tank", seconds = 45, text = "Vanish threat reset soon" },
    },
    abilities = {
        {
            id = "garrote",
            name = "Garrote",
            spellIds = { 37066 },
            priority = "personal_danger",
            duration = 12,
            normalText = "Garrote - survive",
            expertText = "Garrote",
            newPlayerText = "Garrote is on you. Use a survival item if low and let healers know if damage is not covered.",
            roleText = {
                healer = "Garrote target needs sustained healing.",
            },
            deathExplanation = "Garrote damage was not covered long enough.",
            testAliases = { "garrote" },
        },
        {
            id = "vanish",
            name = "Vanish",
            spellIds = { 29448 },
            priority = "role_warning",
            duration = 5,
            normalText = "Vanish - threat reset",
            expertText = "Vanish",
            newPlayerText = "Moroes vanished. Tanks prepare to pick him back up and DPS should avoid pulling.",
            roleText = {
                tank = "Moroes vanished. Be ready to regain control.",
            },
            deathExplanation = "Moroes returned on the wrong target after Vanish.",
            testAliases = { "vanish" },
        },
        {
            id = "gouge_blind",
            name = "Gouge or Blind",
            spellIds = { 29425, 34694 },
            priority = "role_warning",
            duration = 8,
            normalText = "Tank control - cover threat",
            expertText = "Control",
            newPlayerText = "Gouge or Blind can break tank control. Off-tank and healers should react immediately.",
            roleText = {
                tank = "Tank control effect active. Cover the boss or call for help.",
                healer = "Tank control effect active. Watch whoever takes hits.",
            },
            deathExplanation = "A control effect caused uncontrolled boss or add damage.",
            testAliases = { "gouge", "blind" },
        },
        {
            id = "guest_heals",
            name = "Guest Heals",
            spellIds = { 35096, 29562 },
            priority = "assigned_due",
            duration = 4,
            normalText = "Interrupt guest heal",
            expertText = "Kick heal",
            newPlayerText = "A guest is casting a heal. Interrupt immediately if assigned.",
            roleText = {
                melee = "Interrupt the guest heal now.",
                special = "Interrupt assignment active now.",
            },
            deathExplanation = "Guest heals extended the fight and collapsed control.",
            testAliases = { "heal", "interrupt", "kick" },
        },
        {
            id = "mana_burn",
            name = "Mana Burn",
            spellIds = { 29405 },
            priority = "role_warning",
            duration = 4,
            normalText = "Mana Burn casting",
            expertText = "Mana Burn",
            newPlayerText = "Mana Burn is being cast. Interrupt if assigned or avoid losing healer mana.",
            roleText = {
                healer = "Mana Burn can drain you. Avoid it if possible.",
                special = "Interrupt Mana Burn if assigned.",
            },
            deathExplanation = "Mana Burn reduced healer resources during guest control.",
            testAliases = { "mana", "burn" },
        },
    },
})
