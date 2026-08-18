local ADDON_NAME, ns = ...
local Addon = TbcRaidCoach

Addon:RegisterEncounter({
    id = "archimonde",
    name = "Archimonde",
    raidId = "mount_hyjal",
    raidName = "Mount Hyjal",
    npcIds = { 17968 },
    icon = "Interface\\Icons\\Spell_Fire_SelfDestruct",
    summary = {
        "Avoid Doomfire immediately.",
        "Use Tears of the Goddess after Air Burst, before landing.",
        "Fear handling and spread discipline are critical.",
    },
    phases = {
        { id = 1, name = "Boss", summary = "Single phase where personal errors often cause deaths." },
    },
    roles = {
        tank = {
            "Keep Archimonde stable and do not drag him through Doomfire.",
            "Call fear handling before the pull.",
        },
        healer = {
            "Dispel Grip if assigned, but do not run through Doomfire to do it.",
            "Prioritize Air Burst and Doomfire survivors.",
        },
        melee = {
            "Move away from Doomfire and do not tunnel during fear timings.",
        },
        ranged = {
            "Stay spread and keep Tears ready for Air Burst.",
            "Move sideways out of Doomfire, not through the raid.",
        },
        special = {
            "Fear Ward, Tremor Totem, and decurse/dispel assignments must be clear.",
        },
    },
    consumables = { "healthstone", "super_healing_potion", "tears_of_the_goddess" },
    strategyProfiles = { "default", "conservative", "aggressive" },
    metadata = Addon:BuildMetadata("DBM-Raids-BC Hyjal/Archimonde.lua spell triggers", true),
    timeline = {
        { role = "all", seconds = 8, text = "Watch Doomfire path" },
        { role = "ranged", seconds = 16, text = "Keep Tears ready" },
        { role = "healer", seconds = 20, text = "Grip dispel if assigned" },
        { role = "special", seconds = 36, text = "Fear handling soon" },
    },
    abilities = {
        {
            id = "grip_of_the_legion",
            name = "Grip of the Legion",
            spellIds = { 31972 },
            priority = "personal_danger",
            duration = 5,
            assignmentType = "dispel",
            normalText = "Grip on you - need dispel",
            expertText = "Grip",
            newPlayerText = "Grip is on you. Stay safe and call for dispel if assigned players miss it.",
            roleText = {
                healer = "Grip target needs dispel if you are assigned and safe.",
            },
            deathExplanation = "Grip damage was not removed or healed quickly enough.",
            testAliases = { "grip", "curse" },
        },
        {
            id = "fear",
            name = "Fear",
            spellIds = { 31970 },
            priority = "role_warning",
            duration = 4,
            normalText = "Fear - use assigned counter",
            expertText = "Fear",
            newPlayerText = "Fear is coming. Use your assigned fear counter and avoid running into Doomfire.",
            roleText = {
                special = "Use your assigned Fear Ward or Tremor coverage.",
                healer = "Fear now. Recover the raid after it ends.",
            },
            deathExplanation = "Fear moved you into danger or broke raid positioning.",
            testAliases = { "fear" },
        },
        {
            id = "air_burst",
            name = "Air Burst",
            spellIds = { 32014 },
            priority = "personal_lethal",
            duration = 6,
            normalText = "Use Tears before landing",
            expertText = "Tears",
            newPlayerText = "You are falling. Use Tears of the Goddess before you hit the ground.",
            roleText = {
                healer = "Use Tears first. Healing can wait until you survive the fall.",
                ranged = "Use Tears before landing and keep away from others.",
            },
            classText = {
                MAGE = "Slow Fall can help, but do not delay Tears if the raid expects Tears.",
                PRIEST = "Levitate can help, but use Tears if required.",
            },
            deathExplanation = "You died to fall damage because Tears of the Goddess was late or missing.",
            testAliases = { "air", "burst", "tears" },
        },
        {
            id = "doomfire",
            name = "Doomfire",
            spellIds = { 31903 },
            priority = "personal_lethal",
            duration = 5,
            normalText = "Move out of Doomfire",
            expertText = "Doomfire",
            newPlayerText = "Doomfire is near you. Move sideways away from it and do not run through the raid.",
            roleText = {
                melee = "Leave Doomfire immediately; uptime can wait.",
                ranged = "Move sideways and keep your spread.",
                healer = "Move out first. Heal after you are clear.",
            },
            deathExplanation = "You stood in Doomfire too long or ran through unsafe space.",
            testAliases = { "doomfire", "fire" },
        },
    },
})
