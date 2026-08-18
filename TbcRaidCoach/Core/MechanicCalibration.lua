local ADDON_NAME, ns = ...
local Addon = TbcRaidCoach

local ARCHIMONDE_TEARS_KEY = "archimonde:air_burst:tears"
local ARCHIMONDE_AIR_BURST_ID = 32014
local TEARS_OF_THE_GODDESS_ID = 24494
local DEFAULT_TEARS_DELAY = 3.8
local MIN_TEARS_DELAY = 2.2
local MAX_TEARS_DELAY = 5.8
local SHARE_THROTTLE = 18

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

local function playerName()
    return UnitName and shortName(UnitName("player")) or "Player"
end

local function clampDelay(delay)
    delay = tonumber(delay) or DEFAULT_TEARS_DELAY
    if delay < MIN_TEARS_DELAY then
        return MIN_TEARS_DELAY
    elseif delay > MAX_TEARS_DELAY then
        return MAX_TEARS_DELAY
    end
    return delay
end

local function formatDelay(delay)
    return string.format("%.1fs", clampDelay(delay))
end

local function ensureStore(addon)
    addon.profile = addon.profile or {}
    addon.profile.raidMemory = addon.profile.raidMemory or {}
    local memory = addon.profile.raidMemory
    memory.mechanicCalibration = memory.mechanicCalibration or {
        profiles = {},
        order = {},
        events = {},
        eventOrder = {},
        peers = {},
    }
    local store = memory.mechanicCalibration
    store.profiles = store.profiles or {}
    store.order = store.order or {}
    store.events = store.events or {}
    store.eventOrder = store.eventOrder or {}
    store.peers = store.peers or {}
    return store
end

local function confidenceFor(profile)
    local localSamples = tonumber(profile and profile.localSamples) or 0
    local peerSamples = tonumber(profile and profile.peerSamples) or 0
    local failures = tonumber(profile and profile.failureSamples) or 0
    local manual = tonumber(profile and profile.manualSamples) or 0
    local score = 35 + math.min(40, localSamples * 10) + math.min(18, peerSamples * 3) + math.min(12, manual * 6) - math.min(24, failures * 6)
    if (localSamples + peerSamples + manual) == 0 then
        score = 25
    end
    return math.max(10, math.min(95, math.floor(score + 0.5)))
end

local function profileState(profile)
    local confidence = tonumber(profile and profile.confidence) or confidenceFor(profile)
    if confidence >= 75 then
        return "expanded"
    elseif confidence >= 45 then
        return "selected"
    end
    return "danger"
end

local function recordEvent(addon, label, detail, state, values)
    local store = ensureStore(addon)
    local key = tostring(serverTime()) .. ":" .. tostring(math.floor(currentTime() * 1000)) .. ":" .. tostring(#(store.eventOrder or {}) + 1)
    values = values or {}
    values.key = key
    values.label = label
    values.detail = detail
    values.state = state or "expanded"
    values.at = serverTime()
    values.fightSecond = addon.GetFightElapsed and addon:GetFightElapsed() or nil
    store.events[key] = values
    table.insert(store.eventOrder, 1, key)
    while #store.eventOrder > 120 do
        local oldKey = table.remove(store.eventOrder)
        if oldKey then
            store.events[oldKey] = nil
        end
    end
    return values
end

local function ensureProfile(addon, key)
    local store = ensureStore(addon)
    key = key or ARCHIMONDE_TEARS_KEY
    local profile = store.profiles[key]
    if not profile then
        profile = {
            key = key,
            label = "Archimonde Tears timing",
            encounterId = "archimonde",
            abilityId = "air_burst",
            itemId = TEARS_OF_THE_GODDESS_ID,
            delay = DEFAULT_TEARS_DELAY,
            baselineDelay = DEFAULT_TEARS_DELAY,
            localSamples = 0,
            peerSamples = 0,
            manualSamples = 0,
            failureSamples = 0,
            confidence = 25,
            source = "baseline",
            updatedAt = serverTime(),
        }
        store.profiles[key] = profile
        table.insert(store.order, 1, key)
    end
    profile.delay = clampDelay(profile.delay or DEFAULT_TEARS_DELAY)
    profile.confidence = confidenceFor(profile)
    return profile
end

local function blendDelay(profile, delay, weight, previousSamples)
    local samples = math.min(8, math.max(0, tonumber(previousSamples) or 0))
    if samples <= 0 then
        profile.delay = delay
    else
        profile.delay = ((profile.delay or DEFAULT_TEARS_DELAY) * samples + delay * weight) / (samples + weight)
    end
    profile.delay = clampDelay(profile.delay)
end

function Addon:GetMechanicCalibrationStore()
    return ensureStore(self)
end

function Addon:GetMechanicCalibrationProfile(key)
    return ensureProfile(self, key or ARCHIMONDE_TEARS_KEY)
end

function Addon:GetArchimondeTearsDelay()
    if self.GetSetting and self:GetSetting("adaptiveMechanicCalibration") == false then
        return DEFAULT_TEARS_DELAY, 25, "baseline"
    end
    local profile = ensureProfile(self, ARCHIMONDE_TEARS_KEY)
    return clampDelay(profile.delay), profile.confidence or confidenceFor(profile), profile.source or "baseline"
end

function Addon:GetArchimondeTearsSchedule()
    local delay, confidence = self:GetArchimondeTearsDelay()
    local readyDelay = math.max(0.8, delay - 1.3)
    local lastDelay = math.min(MAX_TEARS_DELAY, delay + 1.1)
    return {
        { id = "ready", delay = readyDelay, duration = 1.2, mainText = "Tears soon", confidence = confidence },
        { id = "press", delay = delay, duration = 1.25, mainText = "Press Tears now", confidence = confidence },
        { id = "last", delay = lastDelay, duration = 1.35, mainText = "Last call - Tears now", confidence = confidence },
    }
end

function Addon:GetArchimondeTearsCalibrationSummary()
    local profile = ensureProfile(self, ARCHIMONDE_TEARS_KEY)
    return "learned click " .. formatDelay(profile.delay) .. " after Air Burst / confidence " .. tostring(profile.confidence or confidenceFor(profile)) .. "% / local " .. tostring(profile.localSamples or 0) .. " / peers " .. tostring(profile.peerSamples or 0)
end

function Addon:RecordMechanicCalibrationSample(key, delay, outcome, source, detail, sender)
    if self.GetSetting and self:GetSetting("adaptiveMechanicCalibration") == false then
        return nil, "Adaptive mechanic calibration is disabled."
    end
    local profile = ensureProfile(self, key or ARCHIMONDE_TEARS_KEY)
    delay = clampDelay(delay)
    outcome = tostring(outcome or "click")
    source = tostring(source or "local")

    local previousSamples = math.min(8, math.max(0, (tonumber(profile.localSamples) or 0) + (tonumber(profile.manualSamples) or 0) + (tonumber(profile.peerSamples) or 0) * 0.35))
    local weight = 1
    if source == "peer" then
        profile.peerSamples = (tonumber(profile.peerSamples) or 0) + 1
        weight = (tonumber(profile.localSamples) or 0) > 0 and 0.35 or 0.7
    elseif source == "manual" then
        profile.manualSamples = (tonumber(profile.manualSamples) or 0) + 1
        weight = 1.4
    elseif outcome == "failure_adjusted" or outcome == "fall_damage" or outcome == "death_adjusted" then
        profile.failureSamples = (tonumber(profile.failureSamples) or 0) + 1
        profile.localSamples = (tonumber(profile.localSamples) or 0) + 1
        weight = 0.9
    else
        profile.localSamples = (tonumber(profile.localSamples) or 0) + 1
    end

    blendDelay(profile, delay, weight, previousSamples)
    profile.samples = (tonumber(profile.localSamples) or 0) + (tonumber(profile.manualSamples) or 0) + (tonumber(profile.peerSamples) or 0)
    profile.confidence = confidenceFor(profile)
    profile.source = source
    profile.sourcePlayer = shortName(sender or playerName())
    profile.lastOutcome = outcome
    profile.lastDetail = detail
    profile.updatedAt = serverTime()

    recordEvent(self, "Calibration saved", tostring(detail or outcome) .. " -> " .. formatDelay(profile.delay) .. " / confidence " .. tostring(profile.confidence) .. "%.", profileState(profile), {
        calibrationKey = profile.key,
        encounterId = profile.encounterId,
        abilityId = profile.abilityId,
        delay = profile.delay,
        outcome = outcome,
        source = source,
        sender = sender,
    })
    return profile
end

function Addon:RecordArchimondeAirBurst(event)
    if self.GetSetting and self:GetSetting("adaptiveMechanicCalibration") == false then
        return false
    end
    if not event or tonumber(event.spellId) ~= ARCHIMONDE_AIR_BURST_ID or not event.affectsPlayer then
        return false
    end
    self.mechanicCalibrationRuntime = self.mechanicCalibrationRuntime or {}
    local now = currentTime()
    local active = self.mechanicCalibrationRuntime.archimondeTears
    if active and active.airBurstAt and now - active.airBurstAt < 1.0 then
        return false
    end
    self.mechanicCalibrationRuntime.archimondeTears = {
        airBurstAt = now,
        destName = shortName(event.destName or playerName()),
        spellId = ARCHIMONDE_AIR_BURST_ID,
        clickDelay = nil,
        fallDamageAt = nil,
        deathAt = nil,
    }
    recordEvent(self, "Air Burst captured", "Started Archimonde Tears timing window for " .. shortName(event.destName or playerName()) .. ".", "selected", {
        calibrationKey = ARCHIMONDE_TEARS_KEY,
        encounterId = "archimonde",
        abilityId = "air_burst",
        spellId = ARCHIMONDE_AIR_BURST_ID,
        subevent = event.subevent,
    })
    return true
end

local function activeArchimondeWindow(addon)
    local active = addon.mechanicCalibrationRuntime and addon.mechanicCalibrationRuntime.archimondeTears or nil
    if not active or not active.airBurstAt then
        return nil
    end
    if currentTime() - active.airBurstAt > 12 then
        return nil
    end
    return active
end

function Addon:RecordArchimondeTearsClick()
    local active = activeArchimondeWindow(self)
    if not active then
        return false, "No recent Archimonde Air Burst timing window. Use this right after /use Tears of the Goddess."
    end
    local delay = clampDelay(currentTime() - active.airBurstAt)
    active.clickDelay = delay
    active.clickAt = currentTime()
    local profile, errorMessage = self:RecordMechanicCalibrationSample(ARCHIMONDE_TEARS_KEY, delay, "click", "local", "Player clicked Tears macro at " .. formatDelay(delay) .. " after Air Burst.")
    if not profile then
        return false, errorMessage or "Adaptive mechanic calibration is disabled."
    end
    if profile and self.BroadcastMechanicCalibration then
        self:BroadcastMechanicCalibration(ARCHIMONDE_TEARS_KEY, profile)
    end
    return true, "Tears timing learned at " .. formatDelay(delay) .. ". Shared delay is now " .. formatDelay(profile and profile.delay or delay) .. "."
end

function Addon:RecordArchimondeTearsManualDelay(delay)
    delay = tonumber(delay)
    if not delay then
        return false, "Usage: /coach calibrate archimonde <seconds>"
    end
    local profile, errorMessage = self:RecordMechanicCalibrationSample(ARCHIMONDE_TEARS_KEY, delay, "manual", "manual", "Manual Archimonde Tears timing set by player.")
    if not profile then
        return false, errorMessage or "Adaptive mechanic calibration is disabled."
    end
    if profile and self.BroadcastMechanicCalibration then
        self:BroadcastMechanicCalibration(ARCHIMONDE_TEARS_KEY, profile)
    end
    return true, "Archimonde Tears timing set to " .. formatDelay(profile and profile.delay or delay) .. " and shared with the group if possible."
end

function Addon:RecordArchimondeTearsFailure(kind, elapsed, amount)
    local active = activeArchimondeWindow(self)
    elapsed = tonumber(elapsed) or (active and (currentTime() - active.airBurstAt)) or nil
    if not elapsed then
        return false
    end
    local clicked = active and tonumber(active.clickDelay) or nil
    local suggested = clicked and math.max(MIN_TEARS_DELAY, clicked - 0.4) or math.max(MIN_TEARS_DELAY, elapsed - 1.1)
    suggested = clampDelay(suggested)
    if active then
        active.lastFailure = {
            kind = kind,
            elapsed = elapsed,
            suggestedDelay = suggested,
            amount = amount,
            at = currentTime(),
        }
    end
    self.lastArchimondeTearsFailure = {
        kind = kind,
        elapsed = elapsed,
        suggestedDelay = suggested,
        amount = amount,
        at = currentTime(),
    }
    recordEvent(self, "Tears failure evidence", tostring(kind or "failure") .. " at " .. formatDelay(elapsed) .. " after Air Burst; suggested next click " .. formatDelay(suggested) .. ".", "danger", {
        calibrationKey = ARCHIMONDE_TEARS_KEY,
        encounterId = "archimonde",
        abilityId = "air_burst",
        delay = suggested,
        elapsed = elapsed,
        amount = amount,
        outcome = "failure",
    })
    return true
end

function Addon:ApplyLastArchimondeTearsFailureCalibration()
    local failure = self.lastArchimondeTearsFailure
    if not failure or not failure.suggestedDelay then
        return false, "No recent Air Burst fall/death evidence to apply."
    end
    if currentTime() - (failure.at or currentTime()) > 900 then
        return false, "The last Air Burst failure evidence is stale. Set it manually with /coach calibrate archimonde <seconds>."
    end
    local profile, errorMessage = self:RecordMechanicCalibrationSample(ARCHIMONDE_TEARS_KEY, failure.suggestedDelay, "failure_adjusted", "local", "Applied last fall/death evidence from " .. formatDelay(failure.elapsed) .. " after Air Burst.")
    if not profile then
        return false, errorMessage or "Adaptive mechanic calibration is disabled."
    end
    if profile and self.BroadcastMechanicCalibration then
        self:BroadcastMechanicCalibration(ARCHIMONDE_TEARS_KEY, profile)
    end
    return true, "Applied last failure: next Tears warning at " .. formatDelay(profile and profile.delay or failure.suggestedDelay) .. "."
end

function Addon:BroadcastMechanicCalibration(key, profile)
    if self.GetSetting and self:GetSetting("shareMechanicCalibration") == false then
        return false
    end
    if not self.SendComm or not profile then
        return false
    end
    self.mechanicCalibrationShareCooldowns = self.mechanicCalibrationShareCooldowns or {}
    local now = currentTime()
    key = key or profile.key or ARCHIMONDE_TEARS_KEY
    if now - (self.mechanicCalibrationShareCooldowns[key] or 0) < SHARE_THROTTLE then
        return false
    end
    local sent = self:SendComm("MECH_CAL;key=" .. tostring(key):gsub("([^A-Za-z0-9_%-%.:])", function(char)
        return string.format("%%%02X", string.byte(char))
    end) .. ";encounter=archimonde;ability=air_burst;item=" .. tostring(TEARS_OF_THE_GODDESS_ID) .. ";delay=" .. string.format("%.2f", clampDelay(profile.delay)) .. ";confidence=" .. tostring(profile.confidence or confidenceFor(profile)) .. ";samples=" .. tostring(profile.samples or 0) .. ";source=" .. tostring(playerName()))
    if sent then
        self.mechanicCalibrationShareCooldowns[key] = now
    end
    return sent
end

function Addon:ReceiveMechanicCalibration(values, sender)
    if self.GetSetting and (self:GetSetting("adaptiveMechanicCalibration") == false or self:GetSetting("shareMechanicCalibration") == false) then
        return false
    end
    if not values or values.key ~= ARCHIMONDE_TEARS_KEY then
        return false
    end
    local senderName = shortName(sender)
    if senderName == playerName() then
        return false
    end
    local incomingDelay = tonumber(values.delay)
    if not incomingDelay then
        return false
    end
    local incomingConfidence = tonumber(values.confidence) or 0
    if incomingConfidence < 35 then
        recordEvent(self, "Calibration ignored", "Low-confidence Archimonde Tears timing from " .. senderName .. " was ignored.", "muted", {
            calibrationKey = ARCHIMONDE_TEARS_KEY,
            source = "peer",
            sender = sender,
        })
        return false
    end
    local store = ensureStore(self)
    store.peers[ARCHIMONDE_TEARS_KEY] = store.peers[ARCHIMONDE_TEARS_KEY] or {}
    store.peers[ARCHIMONDE_TEARS_KEY][senderName] = {
        delay = clampDelay(incomingDelay),
        confidence = incomingConfidence,
        samples = tonumber(values.samples) or 0,
        seenAt = serverTime(),
    }
    local profile = self:RecordMechanicCalibrationSample(ARCHIMONDE_TEARS_KEY, incomingDelay, "peer_share", "peer", "Peer " .. senderName .. " shared " .. formatDelay(incomingDelay) .. " at " .. tostring(incomingConfidence) .. "% confidence.", sender)
    return profile ~= nil
end

function Addon:HandleMechanicCalibrationCombatLog(event)
    if not event then
        return false
    end
    if tonumber(event.spellId) == ARCHIMONDE_AIR_BURST_ID and event.affectsPlayer then
        return self:RecordArchimondeAirBurst(event)
    end
    if not event.affectsPlayer then
        return false
    end
    if event.subevent == "ENVIRONMENTAL_DAMAGE" and tostring(event.environmentalType or event.spellName or "") == "FALLING" then
        local active = activeArchimondeWindow(self)
        if active then
            return self:RecordArchimondeTearsFailure("fall damage", currentTime() - active.airBurstAt, event.amount)
        end
    elseif event.subevent == "UNIT_DIED" then
        local active = activeArchimondeWindow(self)
        if active then
            return self:RecordArchimondeTearsFailure("death", currentTime() - active.airBurstAt)
        end
    end
    return false
end

function Addon:GetMechanicCalibrationRows(encounterOrId, limit)
    local encounter = type(encounterOrId) == "table" and encounterOrId or (encounterOrId and self.GetEncounter and self:GetEncounter(encounterOrId) or nil)
    if encounter and encounter.id ~= "archimonde" then
        return {}
    end
    local profile = ensureProfile(self, ARCHIMONDE_TEARS_KEY)
    local rows = {
        {
            label = "Adaptive Tears timing",
            detail = self:GetArchimondeTearsCalibrationSummary() .. ". Macro: /use Tears of the Goddess then /coach tears.",
            state = profileState(profile),
            routeId = "tools.timers",
            params = { encounterId = "archimonde" },
        },
        {
            label = "Capture exact click",
            detail = "Use `/coach tears` immediately after the item line in your Tears macro. TRC saves the observed delay and shares it.",
            state = "selected",
            routeId = "boss.guide",
            params = { encounterId = "archimonde", section = "mechanics", abilityId = "air_burst" },
        },
        {
            label = "Apply last failed landing",
            detail = self.lastArchimondeTearsFailure and ("Last failure suggests " .. formatDelay(self.lastArchimondeTearsFailure.suggestedDelay) .. ". Click to save/share it, or run `/coach tears failed`.") or "After fall damage/death from Air Burst, run `/coach tears failed` to save/share the suggested safer delay.",
            state = self.lastArchimondeTearsFailure and "danger" or "muted",
            actionId = "calibrate_archimonde_failure",
            params = { encounterId = "archimonde" },
        },
        {
            label = "Share current calibration",
            detail = "Broadcast " .. formatDelay(profile.delay) .. " to nearby TRC clients without asking the raid leader to carry the load.",
            state = self:GetSetting("shareMechanicCalibration") == false and "muted" or "expanded",
            actionId = "share_archimonde_calibration",
            params = { encounterId = "archimonde" },
        },
    }

    local store = ensureStore(self)
    local added = 0
    for _, key in ipairs(store.eventOrder or {}) do
        local row = store.events and store.events[key] or nil
        if row and row.calibrationKey == ARCHIMONDE_TEARS_KEY then
            table.insert(rows, {
                label = "Log: " .. tostring(row.label or "Calibration"),
                detail = tostring(row.detail or ""),
                state = row.state or "expanded",
                routeId = "tools.timers",
                params = { encounterId = "archimonde" },
            })
            added = added + 1
            if added >= 6 then
                break
            end
        end
    end

    limit = limit or 40
    while #rows > limit do
        table.remove(rows)
    end
    return rows
end
