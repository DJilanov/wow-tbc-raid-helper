local ADDON_NAME, ns = ...
local Addon = TbcRaidCoach

function Addon:DetectBossModCompatibility()
    local detected = {}
    if IsAddOnLoaded and IsAddOnLoaded("DBM-Core") then
        table.insert(detected, "DBM")
    end
    if IsAddOnLoaded and (IsAddOnLoaded("BigWigs") or IsAddOnLoaded("BigWigs_Core")) then
        table.insert(detected, "BigWigs")
    end
    return detected
end

function Addon:GetCompatibilityMode()
    return self:GetSetting("compatibilityMode") or "coach"
end

function Addon:SetCompatibilityMode(mode)
    mode = tostring(mode or ""):lower()
    if mode == "coach" or mode == "timers" or mode == "full" then
        self:SetSetting("compatibilityMode", mode)
        return true
    end
    return false
end

function Addon:ShouldShowGeneralTimers()
    local mode = self:GetCompatibilityMode()
    return mode == "timers" or mode == "full"
end

function Addon:ShouldShowGeneralAlerts()
    return self:GetCompatibilityMode() == "full"
end

function Addon:GetCompatibilitySummary()
    local detected = self:DetectBossModCompatibility()
    local mode = self:GetCompatibilityMode()
    local label = "Coach Only"
    if mode == "timers" then
        label = "Coach + Timers"
    elseif mode == "full" then
        label = "Full Alerts"
    end

    if #detected > 0 then
        return label .. " with " .. table.concat(detected, ", ")
    end
    return label
end
