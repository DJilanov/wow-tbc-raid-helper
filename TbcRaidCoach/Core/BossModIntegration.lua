local ADDON_NAME, ns = ...
local Addon = TbcRaidCoach

Addon.externalTimers = Addon.externalTimers or {}
Addon.bossModCallbacksRegistered = false

local function capTimers(timers)
    local now = GetTime and GetTime() or 0
    local kept = {}
    for _, timer in ipairs(timers or {}) do
        if timer.expiresAt and timer.expiresAt > now then
            table.insert(kept, timer)
        end
    end
    table.sort(kept, function(left, right)
        return (left.expiresAt or 0) < (right.expiresAt or 0)
    end)
    while #kept > 12 do
        table.remove(kept)
    end
    return kept
end

local function maybeSpellId(value)
    if type(value) == "number" then
        return value
    end
    if type(value) == "string" then
        local id = value:match("(%d+)")
        return id and tonumber(id) or nil
    end
    return nil
end

function Addon:GetBossModIntegrationStatus()
    local status = {
        dbmLoaded = IsAddOnLoaded and IsAddOnLoaded("DBM-Core") or false,
        bigWigsLoaded = IsAddOnLoaded and (IsAddOnLoaded("BigWigs") or IsAddOnLoaded("BigWigs_Core")) or false,
        callbacksRegistered = self.bossModCallbacksRegistered == true,
        timerCount = #(self.externalTimers or {}),
    }
    status.available = status.dbmLoaded or status.bigWigsLoaded
    return status
end

function Addon:RecordExternalTimer(source, encounterId, spellId, label, duration)
    duration = tonumber(duration)
    if not duration or duration <= 0 then
        return
    end

    local encounter = encounterId and self:GetEncounter(encounterId) or nil
    if not encounter and spellId then
        encounter = self:FindEncounterByAbility(spellId)
    end
    if encounter and self.IsEncounterAllowedForCombatEvent and not self:IsEncounterAllowedForCombatEvent(encounter, nil) then
        encounter = nil
    end
    encounterId = encounter and encounter.id or encounterId

    local timer = {
        source = source or "BossMod",
        encounterId = encounterId,
        spellId = spellId,
        label = tostring(label or self.Utils.SafeGetSpellName(spellId) or "Boss timer"),
        duration = duration,
        startedAt = GetTime and GetTime() or 0,
    }
    timer.expiresAt = timer.startedAt + duration
    table.insert(self.externalTimers, timer)
    self.externalTimers = capTimers(self.externalTimers)
    if self.RecordExternalEncounterTimer then
        self:RecordExternalEncounterTimer(timer.source, encounter, spellId, timer.label, duration)
    end
    if self.RefreshLiveTimelineBar then
        self:RefreshLiveTimelineBar(encounter)
    end
end

function Addon:GetExternalTimersForEncounter(encounter)
    self.externalTimers = capTimers(self.externalTimers)
    local timers = {}
    local activeId = encounter and encounter.id or (self:GetActiveEncounter() and self:GetActiveEncounter().id)
    for _, timer in ipairs(self.externalTimers or {}) do
        if not timer.encounterId or not activeId or timer.encounterId == activeId then
            table.insert(timers, timer)
        end
    end
    table.sort(timers, function(left, right)
        return (left.expiresAt or 0) < (right.expiresAt or 0)
    end)
    return timers
end

function Addon:RegisterBossModCallbacks()
    if self.bossModCallbacksRegistered then
        return
    end

    local registered = false
    if DBM and DBM.RegisterCallback then
        local ok = pcall(function()
            DBM:RegisterCallback("DBM_TimerStart", function(_, id, text, duration)
                Addon:RecordExternalTimer("DBM", nil, maybeSpellId(id) or maybeSpellId(text), text, duration)
            end)
        end)
        registered = registered or ok
    end

    if BigWigsLoader and BigWigsLoader.RegisterMessage then
        local ok = pcall(function()
            BigWigsLoader.RegisterMessage(Addon, "BigWigs_StartBar", function(_, module, key, text, duration, icon)
                Addon:RecordExternalTimer("BigWigs", nil, maybeSpellId(key) or maybeSpellId(icon), text, duration)
            end)
        end)
        registered = registered or ok
    end

    self.bossModCallbacksRegistered = registered
end
