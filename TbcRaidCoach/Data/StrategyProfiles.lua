local ADDON_NAME, ns = ...
local Addon = TbcRaidCoach

Addon.StrategyProfiles = {
    default = {
        id = "default",
        name = "Default",
        description = "General strategy suitable for most pickup raids.",
    },
    conservative = {
        id = "conservative",
        name = "Conservative",
        description = "More movement safety and slower DPS assumptions for new groups.",
    },
    aggressive = {
        id = "aggressive",
        name = "Aggressive",
        description = "Higher uptime strategy for raids that already handle mechanics cleanly.",
    },
    left_right = {
        id = "left_right",
        name = "Left/Right Spread",
        description = "Split assignments by side when exact direction is assigned by the raid leader.",
    },
    warlock_tank = {
        id = "warlock_tank",
        name = "Warlock Tank",
        description = "Uses a warlock special tank assignment for demon or shadow mechanics.",
    },
    guild_custom = {
        id = "guild_custom",
        name = "Guild Custom",
        description = "Local guild-specific notes, positions, and assignment assumptions.",
    },
}

function Addon:GetStrategyProfile(profileId)
    return self.StrategyProfiles and self.StrategyProfiles[profileId]
end
