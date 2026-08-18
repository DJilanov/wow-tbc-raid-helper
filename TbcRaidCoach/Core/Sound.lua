local ADDON_NAME, ns = ...
local Addon = TbcRaidCoach

local soundStyles = {
    off = {},
    soft = {
        info = 567482,
        warning = 8959,
        lethal = 8959,
    },
    sharp = {
        info = 12867,
        warning = 8959,
        lethal = 8959,
    },
    voice = {
        info = 567482,
        warning = 8959,
        lethal = 8959,
    },
}

function Addon:GetSoundStyle()
    local style = self:GetSetting("soundStyle") or "soft"
    if not soundStyles[style] then
        return "soft"
    end
    return style
end

function Addon:SetSoundStyle(style)
    style = tostring(style or ""):lower()
    if soundStyles[style] then
        self:SetSetting("soundStyle", style)
        return true
    end
    return false
end

function Addon:PlayCoachSound(priority)
    if self:GetSetting("noFlash") then
        return
    end
    if not PlaySound then
        return
    end

    local style = soundStyles[self:GetSoundStyle()] or soundStyles.soft
    local priorityValue = self:GetAlertPriority(priority)
    local key = "info"
    if priorityValue >= 90 then
        key = "lethal"
    elseif priorityValue >= 60 then
        key = "warning"
    end

    local sound = style[key]
    if sound then
        pcall(PlaySound, sound, "Master")
    end
end
