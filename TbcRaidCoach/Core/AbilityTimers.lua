local ADDON_NAME, ns = ...
local Addon = TbcRaidCoach

Addon.observedAbilityTimers = Addon.observedAbilityTimers or {}

local TIMER_TRIGGER_EVENTS = {
    SPELL_CAST_START = true,
    SPELL_CAST_SUCCESS = true,
    SPELL_AURA_APPLIED = true,
    SPELL_CREATE = true,
    SPELL_SUMMON = true,
}

local TIMER_LOG_EVENTS = {
    SPELL_CAST_START = true,
    SPELL_CAST_SUCCESS = true,
    SPELL_AURA_APPLIED = true,
    SPELL_AURA_REMOVED = true,
    SPELL_INTERRUPT = true,
    SPELL_DISPEL = true,
    SPELL_STOLEN = true,
    SPELL_CREATE = true,
    SPELL_SUMMON = true,
}

local DEDUPE_SECONDS = 3
local MIN_INTERVAL_SECONDS = 4
local MAX_INTERVAL_SECONDS = 360
local INTERVAL_HISTORY_LIMIT = 18
local ROW_EVENT_LIMIT = 16
local TIMER_ROW_LIMIT = 500
local GLOBAL_EVENT_LIMIT = 900

local function currentTime()
    return GetTime and GetTime() or 0
end

local function serverTime()
    if GetServerTime then
        return GetServerTime()
    end
    return math.floor(currentTime())
end

local function removeListValue(list, value)
    for index = #(list or {}), 1, -1 do
        if list[index] == value then
            table.remove(list, index)
        end
    end
end

local function capNewestOrder(map, order, limit)
    while #(order or {}) > limit do
        local key = table.remove(order)
        if key and map then
            map[key] = nil
        end
    end
end

local function capList(list, limit)
    while #(list or {}) > limit do
        table.remove(list)
    end
end

local function formatSeconds(seconds)
    seconds = tonumber(seconds)
    if not seconds then
        return "unknown"
    end
    if seconds >= 90 then
        return string.format("%.1fm", seconds / 60)
    end
    if seconds >= 10 then
        return tostring(math.floor(seconds + 0.5)) .. "s"
    end
    return string.format("%.1fs", seconds)
end

local function resolveEncounter(addon, encounter)
    if type(encounter) == "table" then
        return encounter
    end
    if encounter and addon.GetEncounter then
        return addon:GetEncounter(encounter) or (addon.FindEncounterByAlias and addon:FindEncounterByAlias(encounter)) or nil
    end
    return addon.GetActiveEncounter and addon:GetActiveEncounter() or nil
end

local function abilityKey(encounter, ability)
    if not encounter or not ability then
        return nil
    end
    return tostring(encounter.id) .. ":" .. tostring(ability.id or ability.name or "unknown")
end

local function normalizedPhase(addon)
    local phaseInfo = addon.GetEncounterPhaseInfo and addon:GetEncounterPhaseInfo() or nil
    return phaseInfo and phaseInfo.phase or nil
end

local function readNumber(value)
    if type(value) == "number" then
        return value
    end
    if type(value) ~= "string" then
        return nil
    end
    local first, second = value:match("(%d+%.?%d*)%s*[%-%/]%s*(%d+%.?%d*)")
    if first and second then
        return (tonumber(first) + tonumber(second)) / 2
    end
    local number = value:match("(%d+%.?%d*)")
    return number and tonumber(number) or nil
end

local function listHasValue(list, value)
    if type(list) ~= "table" then
        return false
    end
    if list[value] then
        return true
    end
    for _, item in pairs(list) do
        if item == value then
            return true
        end
    end
    return false
end

local function listHasNumber(list, value)
    if type(list) ~= "table" then
        return false
    end
    value = tonumber(value)
    if not value then
        return false
    end
    if list[value] then
        return true
    end
    for _, item in pairs(list) do
        if tonumber(item) == value then
            return true
        end
    end
    return false
end

local function occurrenceDedupeSeconds(ability)
    local seconds = tonumber(ability and ability.timerDedupeSeconds)
    if seconds and seconds > 0 then
        return seconds
    end
    return DEDUPE_SECONDS
end

local function eventCanStartTimerOccurrence(ability, event)
    if ability and ability.timerLearning == false then
        return false
    end
    if not event or not TIMER_TRIGGER_EVENTS[event.subevent] then
        return false
    end
    if ability and ability.timerSubevents and not listHasValue(ability.timerSubevents, event.subevent) then
        return false
    end
    if ability and ability.timerSpellIds and not listHasNumber(ability.timerSpellIds, event.spellId) then
        return false
    end
    return true
end

local function hasTimerLearningContract(ability)
    if not ability then
        return false
    end
    if ability.timerLearning == true then
        return true
    end
    return ability.timerSpellIds ~= nil
        or ability.timerSubevents ~= nil
        or ability.timerIntervalMin ~= nil
        or ability.timerIntervalMax ~= nil
        or ability.timerDedupeSeconds ~= nil
end

local function intervalBounds(ability, expectedSeconds)
    local minValue = tonumber(ability and ability.timerIntervalMin)
    local maxValue = tonumber(ability and ability.timerIntervalMax)
    expectedSeconds = tonumber(expectedSeconds)

    if expectedSeconds then
        minValue = minValue or math.max(MIN_INTERVAL_SECONDS, expectedSeconds * 0.55)
        maxValue = maxValue or math.min(MAX_INTERVAL_SECONDS, expectedSeconds * 1.55)
    end

    return minValue or MIN_INTERVAL_SECONDS, maxValue or MAX_INTERVAL_SECONDS
end

local function intervalLooksUsable(ability, interval, expectedSeconds)
    interval = tonumber(interval)
    if not interval then
        return false
    end
    local minValue, maxValue = intervalBounds(ability, expectedSeconds)
    return interval >= minValue and interval <= maxValue
end

local function getIntervalStats(row, ability, expectedSeconds)
    local total, minValue, maxValue, count = 0, nil, nil, 0
    for _, interval in ipairs(row and row.intervals or {}) do
        interval = tonumber(interval)
        if intervalLooksUsable(ability, interval, expectedSeconds) then
            total = total + interval
            count = count + 1
            minValue = minValue and math.min(minValue, interval) or interval
            maxValue = maxValue and math.max(maxValue, interval) or interval
        end
    end
    if count == 0 then
        return nil, nil, nil, 0
    end
    return total / count, minValue, maxValue, count
end

local function ensureObservedTimerStore(addon)
    addon.profile = addon.profile or {}
    addon.profile.raidMemory = addon.profile.raidMemory or {}
    local memory = addon.profile.raidMemory
    memory.observedAbilityTimers = memory.observedAbilityTimers or { timers = {}, order = {}, eventLog = {}, eventOrder = {} }
    local store = memory.observedAbilityTimers
    store.timers = store.timers or {}
    store.order = store.order or {}
    store.eventLog = store.eventLog or {}
    store.eventOrder = store.eventOrder or {}
    return store
end

local function getObservedTimerStore(addon)
    local store = addon.profile
        and addon.profile.raidMemory
        and addon.profile.raidMemory.observedAbilityTimers
        or nil
    if not store then
        return nil
    end
    store.timers = store.timers or {}
    store.order = store.order or {}
    store.eventLog = store.eventLog or {}
    store.eventOrder = store.eventOrder or {}
    return store
end

local recomputeIntervalStats

local function ensureTimerRow(store, key, encounter, ability)
    local row = store.timers[key]
    if not row then
        row = {
            key = key,
            encounterId = encounter.id,
            encounterName = encounter.name,
            raidId = encounter.raidId,
            abilityId = ability.id,
            abilityName = ability.name,
            spellIds = ability.spellIds,
            count = 0,
            intervals = {},
            events = {},
            phases = {},
            subevents = {},
        }
        store.timers[key] = row
        table.insert(store.order, 1, key)
    end

    row.encounterId = encounter.id
    row.encounterName = encounter.name
    row.raidId = encounter.raidId
    row.abilityId = ability.id
    row.abilityName = ability.name
    row.spellIds = ability.spellIds or row.spellIds
    row.count = tonumber(row.count) or 0
    row.totalEvents = tonumber(row.totalEvents) or 0
    row.intervals = row.intervals or {}
    row.events = row.events or {}
    row.phases = row.phases or {}
    row.subevents = row.subevents or {}
    recomputeIntervalStats(row)

    removeListValue(store.order, key)
    table.insert(store.order, 1, key)
    capNewestOrder(store.timers, store.order, TIMER_ROW_LIMIT)
    return row
end

recomputeIntervalStats = function(row)
    local total, minValue, maxValue = 0, nil, nil
    for _, interval in ipairs(row.intervals or {}) do
        interval = tonumber(interval)
        if interval then
            total = total + interval
            minValue = minValue and math.min(minValue, interval) or interval
            maxValue = maxValue and math.max(maxValue, interval) or interval
        end
    end

    local count = #(row.intervals or {})
    row.samples = count
    if count > 0 then
        row.avgInterval = total / count
        row.minInterval = minValue
        row.maxInterval = maxValue
    else
        row.avgInterval = nil
        row.minInterval = nil
        row.maxInterval = nil
    end
end

local function addInterval(row, interval, ability, expectedSeconds)
    interval = tonumber(interval)
    if not intervalLooksUsable(ability, interval, expectedSeconds) then
        return false
    end

    row.intervals = row.intervals or {}
    table.insert(row.intervals, interval)
    while #row.intervals > INTERVAL_HISTORY_LIMIT do
        table.remove(row.intervals, 1)
    end
    recomputeIntervalStats(row)
    return true
end

local function addEventEvidence(store, row, key, event, phase, fightSecond)
    local timestamp = serverTime()
    local eventRow = {
        t = timestamp,
        subevent = event.subevent,
        spellId = tonumber(event.spellId),
        spellName = event.spellName,
        sourceName = event.sourceName,
        destName = event.destName,
        phase = phase,
        fightSecond = fightSecond,
    }

    row.events = row.events or {}
    table.insert(row.events, 1, eventRow)
    capList(row.events, ROW_EVENT_LIMIT)

    local logKey = key .. ":" .. tostring(timestamp) .. ":" .. tostring(math.floor((currentTime() or 0) * 1000))
    store.eventLog[logKey] = eventRow
    table.insert(store.eventOrder, 1, logKey)
    capNewestOrder(store.eventLog, store.eventOrder, GLOBAL_EVENT_LIMIT)
end

function Addon:GetAbilityExpectedTimerSeconds(ability)
    if not ability then
        return nil, nil
    end

    local directFields = { "castInterval", "cooldown", "frequency", "interval", "timer", "timing" }
    for _, field in ipairs(directFields) do
        local seconds = readNumber(ability[field])
        if seconds and seconds >= MIN_INTERVAL_SECONDS then
            return seconds, field
        end
    end

    local timing = self.GetSpellTimingForAbility and self:GetSpellTimingForAbility(ability) or nil
    local seconds = timing and readNumber(timing.cooldown) or nil
    if seconds and seconds >= MIN_INTERVAL_SECONDS then
        return seconds, timing.source or "spell_details"
    end

    return nil, nil
end

function Addon:ResetObservedAbilityTimers(encounterId)
    self.observedAbilityTimers = self.observedAbilityTimers or {}
    if not encounterId then
        self.observedAbilityTimers = {}
        return
    end

    local prefix = tostring(encounterId) .. ":"
    for key in pairs(self.observedAbilityTimers) do
        if tostring(key):find(prefix, 1, true) == 1 then
            self.observedAbilityTimers[key] = nil
        end
    end
end

function Addon:RecordObservedAbilityTimerEvent(encounter, ability, event)
    if self.GetSetting and self:GetSetting("observedAbilityTimers") == false then
        return nil
    end
    if not encounter or not ability or not event or not event.spellId or not TIMER_LOG_EVENTS[event.subevent] then
        return nil
    end

    local key = abilityKey(encounter, ability)
    if not key then
        return nil
    end

    local store = ensureObservedTimerStore(self)
    local row = ensureTimerRow(store, key, encounter, ability)
    local now = currentTime()
    local phase = normalizedPhase(self)
    local fightSecond = self.GetFightElapsed and self:GetFightElapsed() or nil

    row.totalEvents = (tonumber(row.totalEvents) or 0) + 1
    row.lastSeenAt = serverTime()
    row.lastFightSecond = fightSecond
    row.lastSpellId = tonumber(event.spellId)
    row.lastSpellName = event.spellName or row.lastSpellName
    row.subevents[event.subevent] = (row.subevents[event.subevent] or 0) + 1
    if phase then
        row.phases[tostring(phase)] = (row.phases[tostring(phase)] or 0) + 1
        row.lastPhase = phase
    end
    addEventEvidence(store, row, key, event, phase, fightSecond)

    local expectedSeconds, expectedSource = self:GetAbilityExpectedTimerSeconds(ability)
    row.expectedInterval = expectedSeconds or row.expectedInterval
    row.expectedSource = expectedSource or row.expectedSource

    if not eventCanStartTimerOccurrence(ability, event) then
        return row
    end
    if not expectedSeconds and not hasTimerLearningContract(ability) then
        return row
    end

    local active = self.observedAbilityTimers[key] or {}
    self.observedAbilityTimers[key] = active
    active.encounterId = encounter.id
    active.abilityId = ability.id
    active.abilityName = ability.name
    active.lastEventAt = now
    active.lastSpellId = tonumber(event.spellId)

    if active.lastOccurrenceAt and (now - active.lastOccurrenceAt) < occurrenceDedupeSeconds(ability) then
        active.lastEventAt = now
        return row
    end

    row.count = (tonumber(row.count) or 0) + 1
    local previousOccurrenceAt = active.lastOccurrenceAt
    if previousOccurrenceAt then
        local interval = now - previousOccurrenceAt
        addInterval(row, interval, ability, expectedSeconds)
    else
        recomputeIntervalStats(row)
    end

    active.lastOccurrenceAt = now
    active.lastPhase = phase

    local learnedAverage, _, _, learnedSamples = getIntervalStats(row, ability, expectedSeconds)
    local learnedInterval = learnedAverage or expectedSeconds
    if learnedInterval and learnedInterval >= MIN_INTERVAL_SECONDS then
        active.interval = learnedInterval
        active.nextCastAt = now + learnedInterval
        active.source = learnedAverage and "TRC observed" or "Guide timing"
        active.confidence = learnedSamples >= 3 and "high" or (learnedSamples >= 1 and "learning" or "guide")
    end

    if self.RefreshLiveTimelineBar then
        self:RefreshLiveTimelineBar(encounter)
    end
    if self.RefreshRaidLeadTimelineOverlay then
        self:RefreshRaidLeadTimelineOverlay(encounter)
    end

    return row
end

function Addon:GetObservedTimerForAbility(encounter, ability)
    encounter = resolveEncounter(self, encounter)
    if not encounter or not ability then
        return nil
    end

    local key = abilityKey(encounter, ability)
    local store = getObservedTimerStore(self)
    local row = store and store.timers and store.timers[key] or nil
    local active = self.observedAbilityTimers and self.observedAbilityTimers[key] or nil
    local expectedSeconds, expectedSource = self:GetAbilityExpectedTimerSeconds(ability)
    local allowLearnedInterval = expectedSeconds or hasTimerLearningContract(ability)
    local avgInterval, minInterval, maxInterval, samples = nil, nil, nil, 0
    if allowLearnedInterval then
        avgInterval, minInterval, maxInterval, samples = getIntervalStats(row, ability, expectedSeconds)
    end
    local interval = active and active.interval or avgInterval or expectedSeconds
    local now = currentTime()
    local remaining = active and active.nextCastAt and ((active.nextCastAt or now) - now) or nil
    if remaining and remaining < -1.5 then
        remaining = nil
    end

    if not row and not active and not interval then
        return nil
    end

    return {
        key = key,
        encounterId = encounter.id,
        encounterName = encounter.name,
        raidId = encounter.raidId,
        abilityId = ability.id,
        abilityName = ability.name,
        spellIds = ability.spellIds,
        interval = interval,
        avgInterval = avgInterval,
        minInterval = minInterval,
        maxInterval = maxInterval,
        samples = samples or 0,
        count = row and row.count or 0,
        expectedInterval = expectedSeconds,
        expectedSource = expectedSource,
        remaining = remaining,
        nextCastAt = active and active.nextCastAt or nil,
        source = active and active.source or (avgInterval and "TRC observed" or (expectedSeconds and "Guide timing" or nil)),
        confidence = active and active.confidence or ((samples or 0) >= 3 and "high" or ((samples or 0) >= 1 and "learning" or (expectedSeconds and "guide" or "logged"))),
        lastSeenAt = row and row.lastSeenAt or nil,
        lastFightSecond = row and row.lastFightSecond or nil,
        lastPhase = row and row.lastPhase or nil,
        events = row and row.events or nil,
    }
end

function Addon:GetActiveObservedAbilityTimers(encounterOrId, limit)
    local encounter = resolveEncounter(self, encounterOrId)
    local timers = {}
    if not encounter then
        return timers
    end

    for _, ability in ipairs(encounter.abilities or {}) do
        local timer = self:GetObservedTimerForAbility(encounter, ability)
        if timer and timer.remaining and timer.remaining >= 0 and timer.remaining <= MAX_INTERVAL_SECONDS then
            timer.ability = ability
            table.insert(timers, timer)
        end
    end

    table.sort(timers, function(left, right)
        return (left.remaining or 9999) < (right.remaining or 9999)
    end)

    limit = limit or 8
    while #timers > limit do
        table.remove(timers)
    end
    return timers
end

function Addon:GetObservedAbilityTimerRows(encounterOrId, limit)
    local encounter = resolveEncounter(self, encounterOrId)
    local rows = {}
    if not encounter then
        return {
            {
                label = "TRC learned timers",
                detail = "Open or target a supported boss to see learned ability cadence.",
                state = "muted",
                routeId = "raids.home",
            },
        }
    end

    table.insert(rows, {
        label = "TRC learned timers",
        detail = "Combat-log cadence for mapped abilities. Accuracy improves with each local pull.",
        state = "selected",
        routeId = "tools.timercalibration",
        params = { encounterId = encounter.id, raidId = encounter.raidId },
    })

    for _, ability in ipairs(encounter.abilities or {}) do
        local timer = self:GetObservedTimerForAbility(encounter, ability)
        local detail
        local state = "muted"
        if timer and timer.remaining then
            detail = "Next in " .. formatSeconds(timer.remaining) .. " / " .. tostring(timer.source or "TRC") .. " / interval " .. formatSeconds(timer.interval) .. " / samples " .. tostring(timer.samples or 0)
            state = timer.remaining <= 10 and "danger" or "selected"
        elseif timer and timer.avgInterval then
            detail = "Observed every ~" .. formatSeconds(timer.avgInterval) .. " from " .. tostring(timer.samples or 0) .. " interval sample(s)."
            state = (timer.samples or 0) >= 3 and "expanded" or "selected"
        elseif timer and timer.expectedInterval then
            detail = "Guide timing every ~" .. formatSeconds(timer.expectedInterval) .. "; waiting for local pull evidence."
            state = "muted"
        else
            detail = "No timer evidence yet; next cast/start/aura log will start learning."
        end

        table.insert(rows, {
            seconds = timer and timer.remaining or nil,
            label = tostring(ability.name or ability.id),
            detail = detail,
            state = state,
            routeId = "boss.guide",
            params = { encounterId = encounter.id, section = "mechanics", abilityId = ability.id },
        })
    end

    table.sort(rows, function(left, right)
        if left.label == "TRC learned timers" then
            return true
        elseif right.label == "TRC learned timers" then
            return false
        end
        local leftSeconds = tonumber(left.seconds) or 99999
        local rightSeconds = tonumber(right.seconds) or 99999
        if leftSeconds == rightSeconds then
            return tostring(left.label) < tostring(right.label)
        end
        return leftSeconds < rightSeconds
    end)

    limit = limit or 80
    while #rows > limit do
        table.remove(rows)
    end
    return rows
end
