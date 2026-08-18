local ADDON_NAME, ns = ...
local Addon = TbcRaidCoach

Addon.AlertPriority = {
    personal_lethal = 100,
    personal_danger = 90,
    survival = 85,
    assigned_due = 75,
    role_warning = 60,
    timer = 40,
    info = 20,
}

function Addon:GetAlertPriority(priority)
    if type(priority) == "number" then
        return priority
    end
    return self.AlertPriority[priority or "info"] or self.AlertPriority.info
end

function Addon:CanReplaceCurrentAlert(alert)
    if not alert then
        return false
    end

    local current = self.currentAlert
    if not current then
        return true
    end

    local now = GetTime and GetTime() or 0
    if current.expiresAt and current.expiresAt <= now then
        return true
    end

    local newPriority = self:GetAlertPriority(alert.priority)
    local oldPriority = self:GetAlertPriority(current.priority)
    if newPriority > oldPriority then
        return true
    end

    if newPriority == oldPriority and alert.id ~= current.id then
        return (now - (current.startedAt or 0)) >= 1.5
    end

    return false
end

function Addon:IsAlertOnCooldown(alertId, cooldown)
    if not alertId then
        return false
    end

    local now = GetTime and GetTime() or 0
    local last = self.recentAlerts[alertId]
    return last ~= nil and (now - last) < (cooldown or 2)
end

function Addon:MarkAlertCooldown(alertId)
    if alertId then
        self.recentAlerts[alertId] = GetTime and GetTime() or 0
    end
end
