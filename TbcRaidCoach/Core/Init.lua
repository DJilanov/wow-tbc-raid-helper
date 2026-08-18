local ADDON_NAME, ns = ...

TbcRaidCoach = TbcRaidCoach or {}
local Addon = TbcRaidCoach

ns.Addon = Addon
Addon.name = ADDON_NAME
Addon.title = "DJ TBC Raid Assistant"
Addon.shortTitle = "Assistant"
Addon.logoTexture = "Interface\\AddOns\\TbcRaidCoach\\Assets\\Brand\\logo"
Addon.version = "1.49.9"
Addon.dataVersion = "2026-08-17.1"
Addon.commPrefix = "TRC"
Addon.loaded = false
Addon.debugMode = false

if GetAddOnMetadata then
    local ok, version = pcall(GetAddOnMetadata, ADDON_NAME, "Version")
    if ok and version and version ~= "" then
        Addon.version = version
    end
end

Addon.modules = Addon.modules or {}
Addon.encounters = Addon.encounters or {}
Addon.encounterOrder = Addon.encounterOrder or {}
Addon.encounterByNpcId = Addon.encounterByNpcId or {}
Addon.encounterByAbilityId = Addon.encounterByAbilityId or {}
Addon.raids = Addon.raids or {}
Addon.raidOrder = Addon.raidOrder or {}
Addon.state = Addon.state or {}
Addon.peerVersions = Addon.peerVersions or {}
Addon.recentAlerts = Addon.recentAlerts or {}
Addon.recentDamage = Addon.recentDamage or {}

function Addon:Print(message)
    print("|cff68ccff[TRC]|r " .. tostring(message))
end

function Addon:Debug(message)
    if self.debugMode then
        print("|cffffb347[TRC Debug]|r " .. tostring(message))
    end
end

function Addon:RegisterModule(name, module)
    if not name or not module then
        return
    end
    self.modules[name] = module
end

function Addon:GetModule(name)
    return self.modules and self.modules[name]
end
