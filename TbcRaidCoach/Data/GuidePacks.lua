local ADDON_NAME, ns = ...
local Addon = TbcRaidCoach

Addon.GuidePacks = Addon.GuidePacks or {}

function Addon:RegisterGuidePack(pack)
    if type(pack) ~= "table" or not pack.id then
        return false
    end
    self.GuidePacks[pack.id] = pack
    return true
end

function Addon:GetGuidePack(id)
    return self.GuidePacks and self.GuidePacks[id]
end

Addon:RegisterGuidePack({
    id = "default_phase3",
    name = "Default Phase 3 Coach",
    locale = "enUS",
    raids = { "mount_hyjal", "black_temple" },
    dataVersion = Addon.dataVersion,
})
