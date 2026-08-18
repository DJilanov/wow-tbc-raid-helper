local ADDON_NAME, ns = ...
local Addon = TbcRaidCoach

local function getHistoryTable()
    if not Addon.charDB then
        return nil
    end
    Addon.charDB.mechanicHistory = Addon.charDB.mechanicHistory or {}
    return Addon.charDB.mechanicHistory
end

local function historyKey(encounterId, abilityId)
    return tostring(encounterId or "unknown") .. ":" .. tostring(abilityId or "unknown")
end

function Addon:GetMechanicHistory(encounterId, abilityId)
    local history = getHistoryTable()
    if not history then
        return nil
    end

    local key = historyKey(encounterId, abilityId)
    history[key] = history[key] or {
        seen = 0,
        failed = 0,
        handled = 0,
        lastSeen = nil,
        lastFailure = nil,
    }
    return history[key]
end

function Addon:RecordMechanicSeen(encounterId, abilityId)
    local entry = self:GetMechanicHistory(encounterId, abilityId)
    if not entry then
        return
    end
    entry.seen = (entry.seen or 0) + 1
    entry.lastSeen = date and date("%Y-%m-%d %H:%M:%S") or tostring(GetTime and GetTime() or 0)
end

function Addon:RecordMechanicHandled(encounterId, abilityId)
    local entry = self:GetMechanicHistory(encounterId, abilityId)
    if not entry then
        return
    end
    entry.handled = (entry.handled or 0) + 1
end

function Addon:RecordMechanicFailure(encounterId, abilityId)
    local entry = self:GetMechanicHistory(encounterId, abilityId)
    if not entry then
        return
    end
    entry.failed = (entry.failed or 0) + 1
    entry.lastFailure = date and date("%Y-%m-%d %H:%M:%S") or tostring(GetTime and GetTime() or 0)
end

function Addon:GetMechanicConfidence(encounterId, abilityId)
    local entry = self:GetMechanicHistory(encounterId, abilityId)
    if not entry or (entry.seen or 0) < 3 then
        return "learning"
    end

    local failures = entry.failed or 0
    local handled = entry.handled or 0
    if failures == 0 and handled >= 3 then
        return "comfortable"
    end
    if failures >= 2 then
        return "needs_practice"
    end
    return "learning"
end

function Addon:GetLearningSummary(encounter)
    local lines = {}
    if not encounter then
        return lines
    end

    for _, ability in ipairs(encounter.abilities or {}) do
        local entry = self:GetMechanicHistory(encounter.id, ability.id)
        local confidence = self:GetMechanicConfidence(encounter.id, ability.id)
        table.insert(lines, ability.name .. ": " .. confidence .. " (seen " .. tostring(entry and entry.seen or 0) .. ", failed " .. tostring(entry and entry.failed or 0) .. ")")
    end
    return lines
end

function Addon:PrintLearningSummary(encounterId)
    local encounter = encounterId and self:GetEncounter(encounterId) or self:GetActiveEncounter()
    if not encounter then
        self:Print("Open a boss guide or target a supported boss first.")
        return
    end

    self:Print("=== Learning: " .. encounter.name .. " ===")
    for _, line in ipairs(self:GetLearningSummary(encounter)) do
        self:Print(line)
    end
end
