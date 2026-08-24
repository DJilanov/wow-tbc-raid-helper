local ADDON_NAME, ns = ...
local Addon = TbcRaidCoach

local MAX_ACTIVE_TIMERS = 80
local TIMER_EVIDENCE_LIMIT = 900
local TIMER_DRIFT_LIMIT = 600
local TIMER_DRIFT_STATS_LIMIT = 240
local EXPECTED_OCCURRENCE_LIMIT = 120
local TIMER_DRIFT_MATCH_WINDOW = 45
local EXTERNAL_SOURCES = {
    DBM = true,
    BigWigs = true,
}
local DRIFT_EVENT_TYPES = {
    SPELL_CAST_START = true,
    SPELL_CAST_SUCCESS = true,
    SPELL_AURA_APPLIED = true,
    SPELL_CREATE = true,
    SPELL_SUMMON = true,
    UNIT_SPELLCAST_SUCCEEDED = true,
}

Addon.encounterScheduler = Addon.encounterScheduler or {
    timers = {},
    order = {},
}

local function currentTime()
    return GetTime and GetTime() or 0
end

local function serverTime()
    if GetServerTime then
        return GetServerTime()
    end
    return math.floor(currentTime())
end

local function shortName(name)
    name = tostring(name or "")
    return name:match("^([^-]+)") or name
end

local function normalizeText(value)
    value = tostring(value or ""):lower()
    value = value:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
    value = value:gsub("%s+", " ")
    return value
end

local function formatSeconds(seconds)
    seconds = tonumber(seconds)
    if not seconds then
        return "?"
    end
    if seconds >= 90 then
        return string.format("%.1fm", seconds / 60)
    end
    if seconds >= 10 then
        return tostring(math.floor(seconds + 0.5)) .. "s"
    end
    return string.format("%.1fs", seconds)
end

local function removeOrderValue(order, value)
    for index = #(order or {}), 1, -1 do
        if order[index] == value then
            table.remove(order, index)
        end
    end
end

local function capOrderedMap(map, order, limit)
    while #(order or {}) > (limit or MAX_ACTIVE_TIMERS) do
        local key = table.remove(order)
        if key and map then
            map[key] = nil
        end
    end
end

local function tableHasValue(tableOrList, value)
    if not tableOrList or value == nil then
        return false
    end
    if tableOrList[value] then
        return true
    end
    for _, item in ipairs(tableOrList) do
        if item == value then
            return true
        end
    end
    return false
end

local function resolveEncounter(addon, encounterOrId)
    if type(encounterOrId) == "table" then
        return encounterOrId
    end
    if encounterOrId and addon.GetEncounter then
        return addon:GetEncounter(encounterOrId) or (addon.FindEncounterByAlias and addon:FindEncounterByAlias(encounterOrId)) or nil
    end
    return addon.GetActiveEncounter and addon:GetActiveEncounter() or nil
end

local function findAbility(encounter, abilityId)
    if not encounter or not abilityId then
        return nil
    end
    for _, ability in ipairs(encounter.abilities or {}) do
        if ability.id == abilityId then
            return ability
        end
    end
    return nil
end

local function spellTexture(spellId)
    spellId = tonumber(spellId)
    if not spellId then
        return nil
    end
    if GetSpellInfo then
        local ok, _, _, icon = pcall(GetSpellInfo, spellId)
        if ok and icon then
            return icon
        end
    end
    if GetSpellTexture then
        local ok, icon = pcall(GetSpellTexture, spellId)
        if ok and icon then
            return icon
        end
    end
    if C_Spell and C_Spell.GetSpellTexture then
        local ok, icon = pcall(C_Spell.GetSpellTexture, spellId)
        if ok and icon then
            return icon
        end
    end
    return nil
end

local function resolveIcon(addon, encounter, spec, ability)
    local icon = spec and spec.icon or nil
    if type(icon) == "number" then
        return spellTexture(icon) or "Interface\\Icons\\INV_Misc_QuestionMark"
    end
    if type(icon) == "string" and icon ~= "" then
        if icon:find("\\", 1, true) then
            return icon
        end
        return "Interface\\Icons\\" .. icon
    end
    if ability and addon.GetSpellIconForAbility then
        return addon:GetSpellIconForAbility(ability)
    end
    return (encounter and encounter.icon) or "Interface\\Icons\\INV_Misc_QuestionMark"
end

local function ensureEvidenceStore(addon)
    addon.profile = addon.profile or {}
    addon.profile.raidMemory = addon.profile.raidMemory or {}
    local memory = addon.profile.raidMemory
    memory.encounterTimerEvidence = memory.encounterTimerEvidence or { rows = {}, order = {} }
    memory.encounterTimerEvidence.rows = memory.encounterTimerEvidence.rows or {}
    memory.encounterTimerEvidence.order = memory.encounterTimerEvidence.order or {}
    return memory.encounterTimerEvidence
end

local function ensureTimerDriftStore(addon)
    addon.profile = addon.profile or {}
    addon.profile.raidMemory = addon.profile.raidMemory or {}
    local memory = addon.profile.raidMemory
    memory.encounterTimerDrift = memory.encounterTimerDrift or { rows = {}, order = {}, stats = {}, statOrder = {} }
    memory.encounterTimerDrift.rows = memory.encounterTimerDrift.rows or {}
    memory.encounterTimerDrift.order = memory.encounterTimerDrift.order or {}
    memory.encounterTimerDrift.stats = memory.encounterTimerDrift.stats or {}
    memory.encounterTimerDrift.statOrder = memory.encounterTimerDrift.statOrder or {}
    return memory.encounterTimerDrift
end

local function ensureExpectedOccurrences(scheduler)
    scheduler.expectedOccurrences = scheduler.expectedOccurrences or {}
    scheduler.expectedOrder = scheduler.expectedOrder or {}
    return scheduler.expectedOccurrences, scheduler.expectedOrder
end

local function shouldTrackTimerDriftEvent(event)
    return event and DRIFT_EVENT_TYPES[event.subevent] == true
end

local function expectedFightSecond(addon, expiresAt)
    local pull = addon.pull or {}
    if pull.startedAt and expiresAt then
        return math.max(0, expiresAt - pull.startedAt)
    end
    local elapsed = addon.GetFightElapsed and addon:GetFightElapsed() or nil
    if elapsed and expiresAt then
        return math.max(0, elapsed - (currentTime() - expiresAt))
    end
    return nil
end

local function trackExpectedTimerOccurrence(scheduler, timer, recordedAt)
    if not scheduler or not timer or not timer.abilityId or timer.kind == "target" or not timer.expiresAt then
        return
    end
    local occurrences, order = ensureExpectedOccurrences(scheduler)
    local key = tostring(timer.id or timer.specId or "timer") .. ":" .. tostring(math.floor((timer.expiresAt or 0) * 10))
    occurrences[key] = {
        key = key,
        timerId = timer.id,
        specId = timer.specId,
        encounterId = timer.encounterId,
        encounterName = timer.encounterName,
        raidId = timer.raidId,
        abilityId = timer.abilityId,
        label = timer.label,
        source = timer.source,
        duration = timer.duration,
        expiresAt = timer.expiresAt,
        recordedAt = recordedAt or currentTime(),
    }
    removeOrderValue(order, key)
    table.insert(order, 1, key)
    capOrderedMap(occurrences, order, EXPECTED_OCCURRENCE_LIMIT)
end

local function driftCandidateFromTimer(addon, timer, now, kind, key)
    if not timer or not timer.expiresAt then
        return nil
    end
    local drift = now - timer.expiresAt
    local absDrift = math.abs(drift)
    if absDrift > TIMER_DRIFT_MATCH_WINDOW then
        return nil
    end
    return {
        kind = kind,
        key = key,
        timerId = timer.id or timer.timerId,
        specId = timer.specId,
        label = timer.label,
        source = timer.source,
        duration = timer.duration,
        expiresAt = timer.expiresAt,
        expectedFightSecond = expectedFightSecond(addon, timer.expiresAt),
        drift = drift,
        absDrift = absDrift,
    }
end

local function findTimerDriftMatch(addon, encounter, ability, now)
    local scheduler = addon.encounterScheduler
    if not scheduler or not ability then
        return nil
    end
    local best
    local function consider(candidate)
        if candidate and (not best or (candidate.absDrift or 9999) < (best.absDrift or 9999)) then
            best = candidate
        end
    end
    for key, timer in pairs(scheduler.timers or {}) do
        if timer
            and timer.encounterId == encounter.id
            and tostring(timer.abilityId or "") == tostring(ability.id or "")
            and timer.kind ~= "target" then
            consider(driftCandidateFromTimer(addon, timer, now, "active", key))
        end
    end

    local occurrences, order = ensureExpectedOccurrences(scheduler)
    for index = #(order or {}), 1, -1 do
        local key = order[index]
        local occurrence = key and occurrences[key] or nil
        if not occurrence or not occurrence.expiresAt or occurrence.expiresAt < (now - (TIMER_DRIFT_MATCH_WINDOW * 2)) then
            if key then
                occurrences[key] = nil
            end
            table.remove(order, index)
        elseif occurrence.encounterId == encounter.id and tostring(occurrence.abilityId or "") == tostring(ability.id or "") then
            consider(driftCandidateFromTimer(addon, occurrence, now, "expected", key))
        end
    end
    return best
end

local function triggerMatches(startsOn, trigger)
    if not startsOn then
        startsOn = "engage"
    end
    if not trigger then
        return false
    end

    if type(startsOn) == "string" then
        if startsOn == trigger.kind then
            return true
        end
        if startsOn == "engage" then
            return trigger.kind == "engage"
        end
        local kind, value = startsOn:match("^(%w+):(.+)$")
        if kind == "phase" then
            return trigger.kind == "phase" and tostring(trigger.phase or "") == tostring(value or "")
        elseif kind == "message" then
            return trigger.kind == "message" and normalizeText(trigger.message):find(normalizeText(value), 1, true) ~= nil
        end
        return false
    end

    if type(startsOn) ~= "table" then
        return false
    end

    if startsOn.type == "message" then
        if trigger.kind ~= "message" then
            return false
        end
        if startsOn.event and startsOn.event ~= trigger.event then
            return false
        end
        local contains = startsOn.contains
        if contains and normalizeText(trigger.message):find(normalizeText(contains), 1, true) == nil then
            return false
        end
        return true
    elseif startsOn.type == "combat" then
        if trigger.kind ~= "combat" then
            return false
        end
        if startsOn.subevent and startsOn.subevent ~= trigger.subevent then
            return false
        end
        if startsOn.spellIds and not tableHasValue(startsOn.spellIds, tonumber(trigger.spellId)) then
            return false
        end
        if startsOn.spellId and tonumber(startsOn.spellId) ~= tonumber(trigger.spellId) then
            return false
        end
        if startsOn.npcIds and not tableHasValue(startsOn.npcIds, tonumber(trigger.npcId)) then
            return false
        end
        if startsOn.npcId and tonumber(startsOn.npcId) ~= tonumber(trigger.npcId) then
            return false
        end
        return true
    elseif startsOn.type == "phase" then
        return trigger.kind == "phase" and tostring(startsOn.phase or "") == tostring(trigger.phase or "")
    end

    return false
end

local function shouldCancelForPhase(timer, phase)
    return timer and tableHasValue(timer.cancelOnPhase, phase)
end

local function timerRemaining(timer, now)
    now = now or currentTime()
    return math.max(0, (timer.expiresAt or now) - now)
end

local function isExternalSource(source)
    return EXTERNAL_SOURCES[tostring(source or "")] == true
end

function Addon:RecordEncounterTimerEvidence(kind, timer, trigger)
    if not timer then
        return
    end
    local store = ensureEvidenceStore(self)
    local timestamp = serverTime()
    local key = tostring(kind or "timer") .. ":" .. tostring(timer.id or timer.specId or "unknown") .. ":" .. tostring(timestamp) .. ":" .. tostring(math.floor(currentTime() * 1000))
    local phaseInfo = self.GetEncounterPhaseInfo and self:GetEncounterPhaseInfo() or {}
    store.rows[key] = {
        key = key,
        kind = kind,
        firedAt = timestamp,
        fightSecond = self.GetFightElapsed and self:GetFightElapsed() or nil,
        encounterId = timer.encounterId,
        encounterName = timer.encounterName,
        raidId = timer.raidId,
        specId = timer.specId,
        abilityId = timer.abilityId,
        label = timer.label,
        source = timer.source,
        duration = timer.duration,
        expiresAt = timer.expiresAt,
        phase = phaseInfo.phase,
        triggerKind = trigger and trigger.kind or nil,
        triggerEvent = trigger and (trigger.event or trigger.subevent) or nil,
        triggerSpellId = trigger and trigger.spellId or nil,
    }
    table.insert(store.order, 1, key)
    capOrderedMap(store.rows, store.order, TIMER_EVIDENCE_LIMIT)
end

function Addon:RecordEncounterTimerDrift(encounterOrId, ability, event)
    local encounter = resolveEncounter(self, encounterOrId)
    if not encounter or not ability or not shouldTrackTimerDriftEvent(event) then
        return nil
    end
    local now = currentTime()
    local match = findTimerDriftMatch(self, encounter, ability, now)
    if not match then
        return nil
    end

    local store = ensureTimerDriftStore(self)
    local statKey = tostring(encounter.id) .. ":" .. tostring(ability.id or "unknown")
    local stat = store.stats[statKey]
    if stat and stat.lastClientAt and (now - stat.lastClientAt) < 2.5 then
        return nil
    end

    local timestamp = serverTime()
    local actualFightSecond = self.GetFightElapsed and self:GetFightElapsed() or nil
    local key = statKey .. ":" .. tostring(timestamp) .. ":" .. tostring(math.floor(now * 1000))
    local absDrift = math.abs(match.drift or 0)
    local row = {
        key = key,
        encounterId = encounter.id,
        encounterName = encounter.name,
        raidId = encounter.raidId,
        abilityId = ability.id,
        abilityName = ability.name,
        label = match.label or ability.name,
        source = match.source,
        duration = match.duration,
        drift = match.drift,
        absDrift = absDrift,
        expectedAt = match.expiresAt,
        actualAt = now,
        firedAt = timestamp,
        expectedFightSecond = match.expectedFightSecond,
        actualFightSecond = actualFightSecond,
        triggerEvent = event.subevent,
        triggerSpellId = event.spellId,
        triggerSpellName = event.spellName,
        matchKind = match.kind,
        matchKey = match.key,
    }
    store.rows[key] = row
    table.insert(store.order, 1, key)
    capOrderedMap(store.rows, store.order, TIMER_DRIFT_LIMIT)

    stat = stat or {
        key = statKey,
        encounterId = encounter.id,
        encounterName = encounter.name,
        raidId = encounter.raidId,
        abilityId = ability.id,
        abilityName = ability.name,
        count = 0,
        totalDrift = 0,
        totalAbsDrift = 0,
        maxAbsDrift = 0,
    }
    stat.count = (tonumber(stat.count) or 0) + 1
    stat.totalDrift = (tonumber(stat.totalDrift) or 0) + (match.drift or 0)
    stat.totalAbsDrift = (tonumber(stat.totalAbsDrift) or 0) + absDrift
    stat.avgDrift = stat.totalDrift / math.max(1, stat.count)
    stat.avgAbsDrift = stat.totalAbsDrift / math.max(1, stat.count)
    stat.maxAbsDrift = math.max(tonumber(stat.maxAbsDrift) or 0, absDrift)
    stat.lastDrift = match.drift
    stat.lastAbsDrift = absDrift
    stat.lastExpectedAt = match.expiresAt
    stat.lastActualAt = timestamp
    stat.lastClientAt = now
    stat.lastExpectedFightSecond = match.expectedFightSecond
    stat.lastActualFightSecond = actualFightSecond
    stat.lastSource = match.source
    stat.lastLabel = match.label or ability.name
    stat.lastTriggerEvent = event.subevent
    stat.lastTriggerSpellId = event.spellId
    stat.lastTriggerSpellName = event.spellName
    store.stats[statKey] = stat
    removeOrderValue(store.statOrder, statKey)
    table.insert(store.statOrder, 1, statKey)
    capOrderedMap(store.stats, store.statOrder, TIMER_DRIFT_STATS_LIMIT)

    if match.kind == "expected" and match.key then
        local scheduler = self.encounterScheduler
        if scheduler and scheduler.expectedOccurrences then
            scheduler.expectedOccurrences[match.key] = nil
            removeOrderValue(scheduler.expectedOrder, match.key)
        end
    end
    return row
end

function Addon:GetEncounterTimerDriftSummary(encounterOrId, abilityId)
    local encounter = resolveEncounter(self, encounterOrId)
    local store = ensureTimerDriftStore(self)
    if encounter and abilityId then
        return store.stats[tostring(encounter.id) .. ":" .. tostring(abilityId)]
    end
    if abilityId then
        for _, stat in pairs(store.stats or {}) do
            if tostring(stat.abilityId or "") == tostring(abilityId or "") then
                return stat
            end
        end
        return nil
    end
    return store
end

function Addon:GetEncounterTimerSpecs(encounterOrId, options)
    local encounter = resolveEncounter(self, encounterOrId)
    if not encounter then
        return {}
    end
    local explicit = (self.encounterTimerSpecs and self.encounterTimerSpecs[encounter.id]) or {}
    if options and options.includeGenerated == false then
        return explicit
    end
    local generated = self.GetGeneratedEncounterTimerSpecs and self:GetGeneratedEncounterTimerSpecs(encounter) or {}
    if #generated == 0 then
        return explicit
    end
    local specs = {}
    for _, spec in ipairs(explicit) do
        table.insert(specs, spec)
    end
    for _, spec in ipairs(generated) do
        table.insert(specs, spec)
    end
    return specs
end

function Addon:ClearEncounterTimers(encounterOrId)
    local encounter = resolveEncounter(self, encounterOrId)
    local scheduler = self.encounterScheduler or { timers = {}, order = {} }
    self.encounterScheduler = scheduler
    scheduler.timers = scheduler.timers or {}
    scheduler.order = scheduler.order or {}

    if not encounter then
        scheduler.timers = {}
        scheduler.order = {}
        scheduler.expectedOccurrences = {}
        scheduler.expectedOrder = {}
        if self.ResetObservedAbilityTimers then
            self:ResetObservedAbilityTimers()
        end
    else
        for key, timer in pairs(scheduler.timers) do
            if timer.encounterId == encounter.id then
                scheduler.timers[key] = nil
                removeOrderValue(scheduler.order, key)
            end
        end
        for key, occurrence in pairs(scheduler.expectedOccurrences or {}) do
            if occurrence and occurrence.encounterId == encounter.id then
                scheduler.expectedOccurrences[key] = nil
                removeOrderValue(scheduler.expectedOrder, key)
            end
        end
        if self.ResetObservedAbilityTimers then
            self:ResetObservedAbilityTimers(encounter.id)
        end
    end

    if self.RefreshEncounterTimerBars then
        self:RefreshEncounterTimerBars(encounter)
    end
end

function Addon:FindSimilarEncounterTimer(encounterId, abilityId, label, expiresAt, source)
    local scheduler = self.encounterScheduler
    if not scheduler or not scheduler.timers then
        return nil
    end
    local normalizedLabel = normalizeText(label)
    for key, timer in pairs(scheduler.timers) do
        if timer.encounterId == encounterId then
            local sameAbility = abilityId and timer.abilityId and tostring(timer.abilityId) == tostring(abilityId)
            local sameLabel = normalizedLabel ~= "" and normalizeText(timer.label) == normalizedLabel
            local closeTime = not expiresAt or not timer.expiresAt or math.abs((timer.expiresAt or 0) - expiresAt) <= 2.5
            if (sameAbility or sameLabel) and closeTime then
                if isExternalSource(source) and not isExternalSource(timer.source) then
                    timer.externalSource = source
                    return key, timer, true
                end
                return key, timer, false
            end
        end
    end
    return nil
end

function Addon:StartEncounterTimer(encounterOrId, spec, trigger, options)
    local encounter = resolveEncounter(self, encounterOrId)
    if not encounter or not spec or spec.hidden then
        return nil
    end
    local duration = tonumber((options and options.duration) or spec.delay or spec.duration)
    if not duration or duration <= 0 then
        return nil
    end

    local scheduler = self.encounterScheduler or { timers = {}, order = {} }
    self.encounterScheduler = scheduler
    scheduler.timers = scheduler.timers or {}
    scheduler.order = scheduler.order or {}

    local now = currentTime()
    local startedAt = (options and options.startedAt) or now
    local expiresAt = startedAt + duration
    local ability = findAbility(encounter, spec.abilityId)
    local label = (options and options.label) or spec.label or (ability and ability.name) or "Boss timer"
    local source = (options and options.source) or spec.source or "TRC"
    local id = tostring(encounter.id) .. ":" .. tostring(spec.id or spec.abilityId or normalizeText(label))

    local duplicateKey, duplicateTimer, keepDuplicate = self:FindSimilarEncounterTimer(encounter.id, spec.abilityId, label, expiresAt, source)
    if duplicateKey and duplicateKey ~= id then
        if keepDuplicate then
            return duplicateTimer
        end
        scheduler.timers[duplicateKey] = nil
        removeOrderValue(scheduler.order, duplicateKey)
    end

    local timer = scheduler.timers[id] or {}
    timer.id = id
    timer.specId = spec.id
    timer.encounterId = encounter.id
    timer.encounterName = encounter.name
    timer.raidId = encounter.raidId
    timer.abilityId = spec.abilityId
    timer.label = label
    timer.targetName = options and options.targetName or spec.targetName
    timer.icon = (options and options.icon) or resolveIcon(self, encounter, spec, ability)
    timer.priority = (options and options.priority) or spec.priority or (ability and ability.priority) or "info"
    timer.source = source
    timer.countdown = spec.countdown
    timer.startedAt = startedAt
    timer.duration = duration
    timer.expiresAt = expiresAt
    timer.repeatEvery = tonumber(spec.repeatEvery)
    timer.repeatSequence = spec.repeatSequence
    timer.repeatSequenceFallback = tonumber(spec.repeatSequenceFallback or spec.repeatEvery)
    timer.repeatCount = tonumber(options and options.repeatCount) or 1
    timer.maxRepeats = tonumber(spec.maxRepeats)
    timer.soonAt = tonumber(spec.soonAt)
    timer.emphasizeAt = tonumber(spec.emphasizeAt) or tonumber(spec.soonAt) or 10
    timer.cancelOnPhase = spec.cancelOnPhase
    timer.kind = spec.kind or (timer.targetName and "target" or "timer")
    timer.createdAt = timer.createdAt or now
    timer.updatedAt = now
    timer.detail = spec.detail
    timer.generated = spec.generated == true
    timer.soonFired = nil
    timer.finalCueFired = nil
    timer.countdownSecond = nil

    scheduler.timers[id] = timer
    removeOrderValue(scheduler.order, id)
    table.insert(scheduler.order, 1, id)
    capOrderedMap(scheduler.timers, scheduler.order, MAX_ACTIVE_TIMERS)

    self:RecordEncounterTimerEvidence("start", timer, trigger)
    if self.RefreshEncounterTimerBars then
        self:RefreshEncounterTimerBars(encounter)
    end
    if self.RefreshLiveTimelineBar then
        self:RefreshLiveTimelineBar(encounter)
    end
    if self.RefreshRaidLeadTimelineOverlay then
        self:RefreshRaidLeadTimelineOverlay(encounter)
    end
    if self.BroadcastEncounterTimer and not (options and options.noBroadcast) then
        self:BroadcastEncounterTimer("start", encounter, timer)
    end
    return timer
end

function Addon:ProcessEncounterTimerTrigger(encounterOrId, trigger)
    local encounter = resolveEncounter(self, encounterOrId)
    if not encounter or not trigger then
        return 0
    end

    local started = 0
    for _, spec in ipairs(self:GetEncounterTimerSpecs(encounter)) do
        if triggerMatches(spec.startsOn, trigger) then
            if spec.phaseId and self.ApplyEncounterPhase then
                self:ApplyEncounterPhase(encounter, spec.phaseId, spec.phaseReason or ("timer trigger: " .. tostring(spec.id)))
            end
            local options = spec.targetFromTrigger and trigger and trigger.targetName and { targetName = trigger.targetName } or nil
            if not spec.hidden and self:StartEncounterTimer(encounter, spec, trigger, options) then
                started = started + 1
            end
        end
    end
    return started
end

function Addon:StartEncounterTimerSchedule(encounterOrId, reason, force)
    local encounter = resolveEncounter(self, encounterOrId)
    if not encounter then
        return false
    end
    if not force and UnitAffectingCombat and not UnitAffectingCombat("player") then
        return false
    end

    self:ClearEncounterTimers(encounter)
    self:ProcessEncounterTimerTrigger(encounter, {
        kind = "engage",
        reason = reason or "engage",
    })
    return true
end

function Addon:StartEncounterPhaseTimers(encounterOrId, phaseId, reason)
    local encounter = resolveEncounter(self, encounterOrId)
    if not encounter or not phaseId then
        return false
    end
    self:RefreshEncounterScheduler(encounter)
    self:ProcessEncounterTimerTrigger(encounter, {
        kind = "phase",
        phase = phaseId,
        reason = reason,
    })
    return true
end

function Addon:StopEncounterTimerByAbility(encounterOrId, abilityId, targetName)
    local encounter = resolveEncounter(self, encounterOrId)
    if not encounter or not abilityId then
        return false
    end
    local scheduler = self.encounterScheduler
    if not scheduler or not scheduler.timers then
        return false
    end
    local changed = false
    local target = targetName and shortName(targetName) or nil
    for key, timer in pairs(scheduler.timers) do
        if timer.encounterId == encounter.id and timer.abilityId == abilityId then
            if not target or shortName(timer.targetName) == target then
                scheduler.timers[key] = nil
                removeOrderValue(scheduler.order, key)
                changed = true
            end
        end
    end
    if changed and self.RefreshEncounterTimerBars then
        self:RefreshEncounterTimerBars(encounter)
    end
    return changed
end

function Addon:RecordEncounterTimerCombatEvent(encounterOrId, ability, event)
    local encounter = resolveEncounter(self, encounterOrId)
    if not encounter or not event then
        return false
    end

    if ability and self.RecordEncounterTimerDrift then
        self:RecordEncounterTimerDrift(encounter, ability, event)
    end

    local targetName = event.destName
    if type(targetName) ~= "string" or targetName == "" then
        targetName = nil
    end

    self:ProcessEncounterTimerTrigger(encounter, {
        kind = "combat",
        subevent = event.subevent,
        spellId = event.spellId,
        spellName = event.spellName,
        sourceName = event.sourceName,
        destName = event.destName,
        targetName = targetName,
    })

    if not ability then
        return true
    end

    if event.subevent == "SPELL_AURA_REMOVED" then
        self:StopEncounterTimerByAbility(encounter, ability.id, event.destName)
        return true
    end

    if event.subevent ~= "SPELL_AURA_APPLIED" and event.subevent ~= "SPELL_AURA_APPLIED_DOSE" then
        return true
    end

    if ability.timerDuration == false then
        return true
    end

    local duration = tonumber(ability.timerDuration or ability.duration)
    if not duration or duration < 3 then
        return true
    end

    local target = event.destName and shortName(event.destName) or nil
    local label = tostring(ability.name or "Aura")
    if target and target ~= "" then
        label = label .. " - " .. target
    end

    self:StartEncounterTimer(encounter, {
        id = "duration:" .. tostring(ability.id) .. ":" .. tostring(target or "target"),
        abilityId = ability.id,
        label = label,
        icon = event.spellId,
        duration = duration,
        priority = ability.priority,
        emphasizeAt = math.min(10, duration),
        source = "Combat log",
        kind = "target",
    }, {
        kind = "combat",
        subevent = event.subevent,
        spellId = event.spellId,
    }, {
        duration = duration,
        targetName = target,
        priority = ability.priority,
        source = "Combat log",
    })
    return true
end

function Addon:RecordExternalEncounterTimer(source, encounterOrId, spellId, label, duration)
    if self:GetSetting("bossModTimers") == false then
        return nil
    end
    duration = tonumber(duration)
    if not duration or duration <= 0 then
        return nil
    end
    local encounter = resolveEncounter(self, encounterOrId)
    if not encounter and spellId and self.FindEncounterByAbility then
        encounter = self:FindEncounterByAbility(spellId)
    end
    if not encounter then
        encounter = self.GetActiveEncounter and self:GetActiveEncounter() or nil
    end
    if not encounter then
        return nil
    end
    if self.IsEncounterAllowedForCombatEvent and not self:IsEncounterAllowedForCombatEvent(encounter, nil) then
        return nil
    end

    local ability
    if spellId and self.FindEncounterByAbility then
        local foundEncounter, foundAbility = self:FindEncounterByAbility(spellId)
        if foundEncounter and foundEncounter.id == encounter.id then
            ability = foundAbility
        end
    end

    return self:StartEncounterTimer(encounter, {
        id = "external:" .. tostring(source or "BossMod") .. ":" .. tostring(spellId or normalizeText(label)),
        abilityId = ability and ability.id or nil,
        label = label or (ability and ability.name) or "Boss timer",
        icon = spellId,
        duration = duration,
        priority = ability and ability.priority or "info",
        emphasizeAt = math.min(12, math.max(5, duration / 4)),
        source = source or "BossMod",
    }, {
        kind = "external",
        spellId = spellId,
        source = source,
    }, {
        duration = duration,
        source = source or "BossMod",
    })
end

function Addon:HandleBossMessageTimerEvent(eventName, ...)
    local messageText, sender = ...
    local targetName = select(5, ...)
    if type(targetName) ~= "string" or targetName == "" then
        targetName = nil
    end
    if not messageText or messageText == "" then
        return false
    end

    local activeEncounter = self.GetActiveEncounter and self:GetActiveEncounter() or nil
    local encounter = activeEncounter
    local resolvedFromSender = false
    if not encounter and sender and self.FindEncounterByAlias then
        encounter = self:FindEncounterByAlias(sender)
        resolvedFromSender = encounter ~= nil
    end
    if not encounter and self.selectedEncounterId then
        encounter = self:GetEncounter(self.selectedEncounterId)
    end
    if not encounter then
        return false
    end
    if self.IsEncounterAllowedForCombatEvent and not self:IsEncounterAllowedForCombatEvent(encounter, nil) then
        return false
    end
    if not activeEncounter and resolvedFromSender and self.SetActiveEncounter then
        self:SetActiveEncounter(encounter.id)
    end

    local count = self:ProcessEncounterTimerTrigger(encounter, {
        kind = "message",
        event = eventName,
        message = messageText,
        sender = sender,
        targetName = targetName,
    })
    return count > 0
end

function Addon:RefreshEncounterScheduler(encounterOrId)
    local encounter = resolveEncounter(self, encounterOrId)
    local scheduler = self.encounterScheduler
    if not scheduler or not scheduler.timers then
        return
    end
    local now = currentTime()
    local phase = self.GetEncounterPhase and self:GetEncounterPhase() or nil
    local changed = false

    for key, timer in pairs(scheduler.timers) do
        if (not encounter or timer.encounterId == encounter.id) and shouldCancelForPhase(timer, phase) then
            scheduler.timers[key] = nil
            removeOrderValue(scheduler.order, key)
            changed = true
        elseif timer.expiresAt and timer.expiresAt <= now then
            trackExpectedTimerOccurrence(scheduler, timer, now)
            local sequenceDelay = timer.repeatSequence and timer.repeatSequence[timer.repeatCount or 1] or nil
            local repeatDelay = tonumber(sequenceDelay) or tonumber(timer.repeatEvery) or tonumber(timer.repeatSequenceFallback)
            if repeatDelay and repeatDelay > 0 and (not timer.maxRepeats or (timer.repeatCount or 1) < timer.maxRepeats) then
                local previousExpiresAt = timer.expiresAt
                timer.repeatCount = (timer.repeatCount or 1) + 1
                timer.startedAt = previousExpiresAt
                timer.duration = repeatDelay
                timer.expiresAt = previousExpiresAt + repeatDelay
                timer.soonFired = nil
                timer.finalCueFired = nil
                timer.updatedAt = now
                self:RecordEncounterTimerEvidence("repeat", timer, { kind = "repeat" })
                changed = true
            else
                scheduler.timers[key] = nil
                removeOrderValue(scheduler.order, key)
                self:RecordEncounterTimerEvidence("elapsed", timer, { kind = "elapsed" })
                changed = true
            end
        elseif timer.countdown ~= false and timer.soonAt and not timer.soonFired and timerRemaining(timer, now) <= timer.soonAt then
            timer.soonFired = true
            self:RecordEncounterTimerEvidence("soon", timer, { kind = "soon" })
            if self.ShowEncounterTimerCountdown then
                self:ShowEncounterTimerCountdown(timer, math.ceil(timerRemaining(timer, now)), "soon")
            end
        elseif timer.countdown ~= false and timer.expiresAt and self.ShowEncounterTimerCountdown and self.IsEncounterTimerCountdownEnabled and self:IsEncounterTimerCountdownEnabled(timer.encounterId, timer.abilityId) then
            local remaining = math.ceil(timerRemaining(timer, now))
            local soonAt = tonumber(timer.soonAt) or 0
            if remaining >= 1 and remaining <= 5 and not timer.finalCueFired and (soonAt == 0 or soonAt > 8) then
                timer.finalCueFired = true
                self:ShowEncounterTimerCountdown(timer, remaining, "final")
            end
        end
    end

    if changed and self.RefreshLiveTimelineBar then
        self:RefreshLiveTimelineBar(encounter)
    end
end

local function insertVirtualTimer(rows, timer, now)
    local remaining = timer.remaining or (timer.expiresAt and timer.expiresAt - now) or nil
    if not remaining or remaining < 0 then
        return
    end
    table.insert(rows, {
        id = timer.id or timer.key,
        virtual = timer.virtual == true,
        encounterId = timer.encounterId,
        encounterName = timer.encounterName,
        raidId = timer.raidId,
        abilityId = timer.abilityId,
        label = timer.label or timer.abilityName or "Boss timer",
        targetName = timer.targetName,
        icon = timer.icon,
        priority = timer.priority or "info",
        source = timer.source or "TRC",
        externalSource = timer.externalSource,
        startedAt = timer.startedAt,
        duration = timer.duration or timer.interval or remaining,
        expiresAt = timer.expiresAt or (now + remaining),
        remaining = remaining,
        emphasizeAt = timer.emphasizeAt or 10,
        kind = timer.kind or "timer",
        detail = timer.detail,
        generated = timer.generated == true,
    })
end

local function hasSimilarDisplayTimer(rows, abilityId, label, remaining)
    local normalized = normalizeText(label)
    for _, row in ipairs(rows or {}) do
        local sameAbility = abilityId and row.abilityId and tostring(row.abilityId) == tostring(abilityId)
        local sameLabel = normalized ~= "" and normalizeText(row.label) == normalized
        local closeTime = not remaining or not row.remaining or math.abs((row.remaining or 0) - remaining) <= 2.5
        if (sameAbility or sameLabel) and closeTime then
            return true
        end
    end
    return false
end

function Addon:GetActiveEncounterTimers(encounterOrId, limit, options)
    local encounter = resolveEncounter(self, encounterOrId)
    if not encounter then
        return {}
    end
    self:RefreshEncounterScheduler(encounter)

    local rows = {}
    local scheduler = self.encounterScheduler or {}
    local now = currentTime()
    for _, key in ipairs(scheduler.order or {}) do
        local timer = scheduler.timers and scheduler.timers[key]
        if timer and timer.encounterId == encounter.id and timer.expiresAt and timer.expiresAt > now then
            if not self.IsEncounterTimerEnabled or self:IsEncounterTimerEnabled(encounter.id, timer.abilityId) then
                timer.remaining = timerRemaining(timer, now)
                insertVirtualTimer(rows, timer, now)
            end
        end
    end

    if (not options or options.includeObserved ~= false) and self:GetSetting("observedAbilityTimers") ~= false and self.GetActiveObservedAbilityTimers then
        for _, timer in ipairs(self:GetActiveObservedAbilityTimers(encounter, 8) or {}) do
            local remaining = tonumber(timer.remaining)
            local enabled = not self.IsEncounterTimerEnabled or self:IsEncounterTimerEnabled(encounter.id, timer.abilityId)
            if enabled and remaining and remaining >= 0 and not hasSimilarDisplayTimer(rows, timer.abilityId, timer.abilityName, remaining) then
                insertVirtualTimer(rows, {
                    id = "observed:" .. tostring(timer.key or timer.abilityId),
                    virtual = true,
                    encounterId = encounter.id,
                    encounterName = encounter.name,
                    raidId = encounter.raidId,
                    abilityId = timer.abilityId,
                    abilityName = timer.abilityName,
                    label = "Learned: " .. tostring(timer.abilityName or "Boss ability"),
                    icon = timer.ability and self:GetSpellIconForAbility(timer.ability) or nil,
                    source = timer.source or "TRC learned",
                    duration = timer.interval or remaining,
                    expiresAt = now + remaining,
                    remaining = remaining,
                    priority = timer.ability and timer.ability.priority or "info",
                    emphasizeAt = 10,
                    detail = "Observed interval ~" .. formatSeconds(timer.interval) .. " / samples " .. tostring(timer.samples or 0),
                }, now)
            end
        end
    end

    table.sort(rows, function(left, right)
        return (left.remaining or 99999) < (right.remaining or 99999)
    end)
    limit = limit or 20
    while #rows > limit do
        table.remove(rows)
    end
    return rows
end

function Addon:GetEncounterTimerRows(encounterOrId, limit)
    local encounter = resolveEncounter(self, encounterOrId)
    if not encounter then
        return {}
    end
    local rows = {}
    local timers = self.GetEnrichedEncounterTimers and self:GetEnrichedEncounterTimers(encounter, limit or 12, { includeHidden = false }) or self:GetActiveEncounterTimers(encounter, limit or 12)
    for _, timer in ipairs(timers or {}) do
        local remaining = tonumber(timer.remaining) or 0
        local detail = tostring(timer.source or "TRC") .. (timer.targetName and (" / target " .. tostring(timer.targetName)) or "") .. (timer.detail and (" / " .. tostring(timer.detail)) or "")
        if timer.confidenceScore then
            detail = detail .. " / confidence " .. tostring(timer.confidenceScore) .. "%"
        end
        if timer.accuracyLabel then
            detail = detail .. " / accuracy " .. tostring(timer.accuracyLabel)
        end
        if timer.riskScore then
            detail = detail .. " / risk " .. tostring(timer.riskScore) .. " (" .. tostring(timer.riskLabel or "watch") .. ")"
        end
        if timer.ownerLabel then
            detail = detail .. " / owner " .. tostring(timer.ownerLabel)
        end
        table.insert(rows, {
            seconds = remaining,
            label = formatSeconds(remaining) .. " - " .. tostring(timer.label or "Boss timer"),
            detail = detail,
            state = timer.riskState or (remaining <= (timer.emphasizeAt or 10) and "danger" or (remaining <= 30 and "selected" or "expanded")),
            routeId = "tools.timelinebar",
            params = { encounterId = encounter.id },
        })
    end
    return rows
end
