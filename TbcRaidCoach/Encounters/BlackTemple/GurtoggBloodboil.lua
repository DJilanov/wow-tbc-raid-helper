local ADDON_NAME, ns = ...
local Addon = TbcRaidCoach

Addon:RegisterEncounter({
    id = "gurtogg_bloodboil",
    name = "Gurtogg Bloodboil",
    raidId = "black_temple",
    raidName = "Black Temple",
    npcIds = { 22948 },
    icon = "Interface\\Icons\\Ability_Creature_Cursed_02",
    summary = {
        "Bloodboil group soaking must be assigned before pull.",
        "Fel Rage target must survive while the raid supports them.",
        "Tanks manage Acidic Wound and burst windows.",
    },
    phases = {
        { id = 1, name = "Normal", summary = "Tank rotation and Bloodboil soaking." },
        { id = 2, name = "Fel Rage", summary = "Boss fixates a player; everyone keeps that player alive." },
    },
    roles = {
        tank = {
            "Manage Acidic Wound stacks and communicate taunt swaps.",
            "Do not lose the boss immediately after Fel Rage ends.",
        },
        healer = {
            "Pre-assign Fel Rage healing and Bloodboil group coverage.",
            "If Fel Rage targets you, survival comes first.",
        },
        melee = {
            "Stay assigned for soaking only if your group is called.",
            "Back away during bad cleave or Fel Rage pathing.",
        },
        ranged = {
            "Stand in the assigned Bloodboil group and do not drift.",
            "If Fel Rage targets you, stop DPS and survive.",
        },
        special = {
            "Bloodboil group caller must rotate groups consistently.",
        },
    },
    consumables = { "healthstone", "super_healing_potion" },
    strategyProfiles = { "default", "conservative" },
    metadata = Addon:BuildMetadata("DBM-Raids-BC BlackTemple/Bloodboil.lua spell triggers", true),
    timeline = {
        { role = "ranged", seconds = 8, text = "Check Bloodboil group position" },
        { role = "healer", seconds = 12, text = "Bloodboil group damage" },
        { role = "tank", seconds = 20, text = "Watch Acidic Wound stacks" },
        { role = "all", seconds = 50, text = "Fel Rage soon" },
    },
    abilities = {
        {
            id = "bloodboil",
            name = "Bloodboil",
            spellIds = { 42005 },
            priority = "assigned_due",
            duration = 24,
            normalText = "Bloodboil - soak group",
            expertText = "Bloodboil",
            newPlayerText = "Bloodboil is active. Stay with your assigned soak group and do not drift into another group.",
            roleText = {
                healer = "Heal the active Bloodboil soak group.",
                ranged = "Stay in your assigned soak group.",
            },
            deathExplanation = "Bloodboil damage overwhelmed the assigned group or players soaked incorrectly.",
            testAliases = { "bloodboil", "blood" },
        },
        {
            id = "acidic_wound",
            name = "Acidic Wound",
            spellIds = { 40481 },
            priority = "role_warning",
            duration = 10,
            normalText = "Tank stacks rising",
            expertText = "Stacks",
            newPlayerText = "Tank stacks are rising. Tanks should prepare a swap or defensive.",
            roleText = {
                tank = "Acidic Wound stacks. Prepare swap or defensive.",
                healer = "Tank stacks are high. Watch the active tank.",
            },
            deathExplanation = "Tank damage from Acidic Wound was not handled before the spike.",
            testAliases = { "acid", "wound" },
        },
        {
            id = "fel_rage",
            name = "Fel Rage",
            spellIds = { 40604, 40594 },
            priority = "personal_lethal",
            duration = 30,
            normalText = "Fel Rage on you - survive",
            expertText = "Fel Rage",
            newPlayerText = "Fel Rage is on you. Stop normal rotation, use survival tools, and let healers keep you alive.",
            roleText = {
                healer = "Fel Rage on you. Survive first; healing others can wait.",
                ranged = "Fel Rage on you. Keep moving only if needed and use Healthstone if low.",
                melee = "Fel Rage on you. Use defensives and stay in healer range.",
            },
            classText = {
                MAGE = "Ice Block only if your raid accepts immunity use here.",
                ROGUE = "Evasion or Cloak can buy time if damage spikes.",
                WARLOCK = "Use Healthstone early; do not wait until lethal health.",
            },
            deathExplanation = "You died during Fel Rage without enough survival or healer coverage.",
            testAliases = { "rage", "fel" },
        },
    },
})
