local ADDON_NAME, ns = ...
local Addon = TbcRaidCoach

Addon:RegisterEncounter({
    id = "chess_event",
    name = "Chess Event",
    raidId = "karazhan",
    raidName = "Karazhan",
    npcIds = { 21684, 21752 },
    aliases = { "chess" },
    icon = "Interface\\Icons\\INV_Misc_Rune_07",
    summary = {
        "Control pieces quickly and keep the king safe.",
        "Do not stand in Medivh's cheat fire.",
        "Recently In Game prevents immediately re-entering a piece.",
    },
    phases = {
        { id = 1, name = "Alliance King", portraitNpcId = 21684, summary = "Control the board, protect the king, and respond to cheat fire." },
        { id = 2, name = "Horde King", portraitNpcId = 21752, summary = "Control the board, protect the king, and respond to cheat fire." },
    },
    roles = {
        tank = {
            "Control major pieces and protect the king if assigned.",
        },
        healer = {
            "Use healer pieces to keep important units alive.",
        },
        melee = {
            "Use damage pieces and move out of cheat fire.",
        },
        ranged = {
            "Control casters or ranged pieces and avoid cheat fire.",
        },
        special = {
            "Assign king controller and backup piece controllers.",
        },
    },
    consumables = { "healthstone", "super_healing_potion" },
    strategyProfiles = { "default", "conservative" },
    metadata = Addon:BuildMetadata("DBM-Raids-BC Karazhan/Chess.lua spell triggers", true),
    timeline = {
        { role = "special", seconds = 5, text = "Assign king and healer pieces" },
        { role = "all", seconds = 100, text = "Cheat fire watch" },
    },
    abilities = {
        {
            id = "recently_in_game",
            name = "Recently In Game",
            spellIds = { 30529 },
            priority = "role_warning",
            duration = 10,
            normalText = "Piece lockout - wait",
            expertText = "Lockout",
            newPlayerText = "You recently left a chess piece. Wait for the lockout before entering another piece.",
            deathExplanation = "Piece control was lost because players left pieces at the wrong time.",
            testAliases = { "piece", "lockout" },
        },
        {
            id = "heroism_bloodlust",
            name = "Piece Heroism/Bloodlust",
            spellIds = { 37471, 37472 },
            priority = "role_warning",
            duration = 10,
            normalText = "Piece buff active",
            expertText = "Buff",
            newPlayerText = "A chess piece buff is active. Use the damage window while keeping the king safe.",
            deathExplanation = "The board state was not used during a piece buff window.",
            testAliases = { "heroism", "bloodlust", "buff" },
        },
        {
            id = "medivh_cheat",
            name = "Medivh Cheat",
            spellIds = { 39342 },
            priority = "personal_danger",
            duration = 8,
            normalText = "Cheat fire - move piece",
            expertText = "Cheat",
            newPlayerText = "Medivh cheated. Move important pieces out of danger and keep the king safe.",
            roleText = {
                special = "Move king or assigned piece out of cheat fire.",
            },
            deathExplanation = "Important pieces stayed in cheat fire and died.",
            testAliases = { "cheat", "fire" },
        },
    },
})
