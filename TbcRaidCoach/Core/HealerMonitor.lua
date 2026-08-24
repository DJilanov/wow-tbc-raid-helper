local ADDON_NAME, ns = ...
local Addon = TbcRaidCoach
local Utils = Addon.Utils

local MANA_POWER_TYPE = 0
local POTION_COOLDOWN_SECONDS = 120
local ROSTER_SCAN_INTERVAL = 2.0
local MANA_SAMPLE_INTERVAL = 0.75
local MANA_TREND_WINDOW_SECONDS = 45
local MANA_TREND_MIN_SPAN_SECONDS = 10
local MANA_TREND_MIN_SAMPLES = 5
local MANA_TREND_MIN_BURN_PER_SECOND = 0.015
local MANA_TREND_SAMPLE_LIMIT = 80
local SPELL_MERGE_WINDOW = 1.25
local UNKNOWN_SPELL_ICON = "Interface\\Icons\\INV_Misc_QuestionMark"

local HEALER_CLASSES = {
    PRIEST = true,
    PALADIN = true,
    SHAMAN = true,
    DRUID = true,
}

local HEAL_EVENTS = {
    SPELL_HEAL = true,
    SPELL_PERIODIC_HEAL = true,
}

local DAMAGE_EVENTS = {
    SWING_DAMAGE = true,
    SPELL_DAMAGE = true,
    SPELL_PERIODIC_DAMAGE = true,
    RANGE_DAMAGE = true,
}

local CAST_EVENTS = {
    SPELL_CAST_START = true,
    SPELL_CAST_SUCCESS = true,
    SPELL_HEAL = true,
}

local MANA_POTION_SPELL_IDS = {
    [17531] = true, -- Major Mana Potion family.
    [28503] = true, -- Super Mana Potion.
    [38929] = true, -- Fel Mana Potion.
}

local THRESHOLDS = { 75, 50, 25 }

local function now()
    return GetTime and GetTime() or 0
end

local function shortName(name)
    local value = tostring(name or "")
    if value == "" then
        return ""
    end
    local short = value:match("^([^-]+)")
    return short or value
end

local function nameKey(name)
    return shortName(name):lower()
end

local function safeFloor(value)
    return math.floor((tonumber(value) or 0) + 0.5)
end

local function formatClock(seconds)
    seconds = math.max(0, safeFloor(seconds or 0))
    if seconds >= 60 then
        return string.format("%d:%02d", math.floor(seconds / 60), seconds % 60)
    end
    return tostring(seconds) .. "s"
end

local function formatManaLeft(seconds)
    seconds = tonumber(seconds)
    if not seconds then
        return "--"
    end
    seconds = math.max(0, safeFloor(seconds))
    if seconds >= 6000 then
        return "99m+"
    elseif seconds >= 600 then
        return tostring(math.floor(seconds / 60)) .. "m"
    end
    return formatClock(seconds)
end

local function formatIconSeconds(seconds)
    seconds = math.max(0, safeFloor(seconds or 0))
    if seconds > 99 then
        return "99+"
    end
    return tostring(seconds)
end

local function formatRate(value)
    value = safeFloor(value or 0)
    if value >= 1000000 then
        return string.format("%.1fm", value / 1000000)
    elseif value >= 10000 then
        return tostring(math.floor(value / 1000)) .. "k"
    elseif value >= 1000 then
        return string.format("%.1fk", value / 1000)
    end
    return tostring(value)
end

local function spellIconTexture(spellId, spellName)
    if spellId and GetSpellInfo then
        local ok, spellNameResult, spellRank, icon = pcall(GetSpellInfo, spellId)
        if ok and icon then
            return icon
        end
    end
    if spellId and GetSpellTexture then
        local ok, icon = pcall(GetSpellTexture, spellId)
        if ok and icon then
            return icon
        end
    end
    if spellId and C_Spell and C_Spell.GetSpellTexture then
        local ok, icon = pcall(C_Spell.GetSpellTexture, spellId)
        if ok and icon then
            return icon
        end
    end
    if spellName and GetSpellInfo then
        local ok, spellNameResult, spellRank, icon = pcall(GetSpellInfo, spellName)
        if ok and icon then
            return icon
        end
    end
    return UNKNOWN_SPELL_ICON
end

local function hasFlag(flags, flag)
    if not flags or not flag then
        return false
    end
    if bit and bit.band then
        return bit.band(flags, flag) ~= 0
    end
    if bit32 and bit32.band then
        return bit32.band(flags, flag) ~= 0
    end
    return false
end

local function isFriendlyPlayerEvent(event)
    if not event or not event.sourceName then
        return false
    end
    if UnitGUID and event.sourceGUID and event.sourceGUID == UnitGUID("player") then
        return true
    end
    local flags = event.sourceFlags
    if flags then
        local player = hasFlag(flags, COMBATLOG_OBJECT_TYPE_PLAYER)
        local friendly = hasFlag(flags, COMBATLOG_OBJECT_REACTION_FRIENDLY)
        local raid = hasFlag(flags, COMBATLOG_OBJECT_AFFILIATION_RAID) or hasFlag(flags, COMBATLOG_OBJECT_AFFILIATION_PARTY) or hasFlag(flags, COMBATLOG_OBJECT_AFFILIATION_MINE)
        return player and (friendly or raid)
    end
    return false
end

local function isFriendlyPlayerTarget(event)
    if not event or not event.destName then
        return false
    end
    if UnitGUID and event.destGUID and event.destGUID == UnitGUID("player") then
        return true
    end
    local flags = event.destFlags
    if flags then
        local player = hasFlag(flags, COMBATLOG_OBJECT_TYPE_PLAYER)
        local friendly = hasFlag(flags, COMBATLOG_OBJECT_REACTION_FRIENDLY)
        local raid = hasFlag(flags, COMBATLOG_OBJECT_AFFILIATION_RAID) or hasFlag(flags, COMBATLOG_OBJECT_AFFILIATION_PARTY) or hasFlag(flags, COMBATLOG_OBJECT_AFFILIATION_MINE)
        return player and (friendly or raid)
    end
    return false
end

local function isInGroupOrRaid()
    if IsInRaid and IsInRaid() then
        return true
    end
    return IsInGroup and IsInGroup() or false
end

local function appendGroupUnit(units, unit)
    if not unit or unit == "" then
        return
    end
    if UnitExists and not UnitExists(unit) then
        return
    end
    table.insert(units, unit)
end

local function currentGroupUnits()
    local units = {}
    if IsInRaid and IsInRaid() then
        local count = GetNumGroupMembers and GetNumGroupMembers() or 0
        for index = 1, count do
            appendGroupUnit(units, "raid" .. tostring(index))
        end
    elseif IsInGroup and IsInGroup() then
        appendGroupUnit(units, "player")
        local count = GetNumGroupMembers and GetNumGroupMembers() or 0
        for index = 1, math.max(0, count - 1) do
            appendGroupUnit(units, "party" .. tostring(index))
        end
    else
        appendGroupUnit(units, "player")
    end
    return units
end

local function getUnitName(unit)
    if not UnitName then
        return nil
    end
    local name, realm = UnitName(unit)
    if not name or name == "" then
        return nil
    end
    if realm and realm ~= "" then
        return name .. "-" .. realm
    end
    return name
end

local function mapPetOwner(owners, petUnit, ownerUnit)
    if not owners or not UnitGUID or not UnitExists or not UnitExists(petUnit) then
        return
    end
    local petGuid = UnitGUID(petUnit)
    local ownerName = getUnitName(ownerUnit)
    if petGuid and ownerName then
        owners[petGuid] = ownerName
    end
end

local function currentGroupPetOwners()
    local owners = {}
    if IsInRaid and IsInRaid() then
        local count = GetNumGroupMembers and GetNumGroupMembers() or 0
        for index = 1, count do
            mapPetOwner(owners, "raidpet" .. tostring(index), "raid" .. tostring(index))
        end
    elseif IsInGroup and IsInGroup() then
        mapPetOwner(owners, "pet", "player")
        local count = GetNumGroupMembers and GetNumGroupMembers() or 0
        for index = 1, math.max(0, count - 1) do
            mapPetOwner(owners, "partypet" .. tostring(index), "party" .. tostring(index))
        end
    else
        mapPetOwner(owners, "pet", "player")
    end
    return owners
end

local function getUnitClass(unit)
    if not UnitClass then
        return nil
    end
    local _, classFile = UnitClass(unit)
    return classFile
end

local function assignedGroupRole(unit)
    if not UnitGroupRolesAssigned then
        return "NONE"
    end
    local ok, role = pcall(UnitGroupRolesAssigned, unit)
    if ok and role and role ~= "" then
        return role
    end
    return "NONE"
end

local function hasExplicitNonHealerRole(groupRole)
    return groupRole == "TANK" or groupRole == "DAMAGER"
end

local function canInferHealerFromHealingEvidence(classFile, groupRole)
    return classFile and HEALER_CLASSES[classFile] and not hasExplicitNonHealerRole(groupRole)
end

local function manualTables(addon)
    addon.profile = addon.profile or {}
    addon.profile.healerMonitorManual = addon.profile.healerMonitorManual or {}
    addon.profile.healerMonitorManual.include = addon.profile.healerMonitorManual.include or {}
    addon.profile.healerMonitorManual.exclude = addon.profile.healerMonitorManual.exclude or {}
    return addon.profile.healerMonitorManual.include, addon.profile.healerMonitorManual.exclude
end

local function manualState(addon, playerName)
    local key = nameKey(playerName)
    if key == "" then
        return nil
    end
    local include, exclude = manualTables(addon)
    if exclude[key] then
        return "exclude"
    end
    if include[key] then
        return "include"
    end
    return nil
end

local function spellLooksLikeManaPotion(spellId, spellName)
    if spellId and MANA_POTION_SPELL_IDS[tonumber(spellId)] then
        return true
    end
    local text = tostring(spellName or ""):lower()
    if text == "" then
        return false
    end
    return text:find("mana potion", 1, true) ~= nil
        or text:find("fel mana potion", 1, true) ~= nil
        or text:find("rejuvenation potion", 1, true) ~= nil
end

local function roleSourcePriority(source)
    if source == "manual" then return 4 end
    if source == "role" then return 3 end
    if source == "healing" then return 2 end
    if source == "class" then return 1 end
    return 0
end

local function rowStateForMana(percent)
    if percent == nil then
        return "muted"
    elseif percent <= 25 then
        return "danger"
    elseif percent <= 50 then
        return "selected"
    elseif percent <= 75 then
        return "expanded"
    end
    return nil
end

local function manaText(record)
    if not record or not record.manaPercent then
        return "Mana ?"
    end
    if record.mana and record.manaMax and record.manaMax > 0 then
        return tostring(record.manaPercent) .. "% mana (" .. tostring(record.mana) .. "/" .. tostring(record.manaMax) .. ")"
    end
    return tostring(record.manaPercent) .. "% mana"
end

local function resetManaTrend(record)
    if not record then
        return
    end
    record.manaSamples = {}
    record.manaBurnPctPerSecond = nil
    record.manaBurnPctPerMinute = nil
    record.manaLeftSeconds = nil
    record.manaTo25Seconds = nil
    record.manaLeftText = "Learn"
    record.manaTrendStatus = "learning"
    record.manaTrendConfidence = 0
end

local function trimManaSamples(samples, currentTime)
    while #samples > 0 and ((currentTime - (samples[1].t or currentTime)) > MANA_TREND_WINDOW_SECONDS or #samples > MANA_TREND_SAMPLE_LIMIT) do
        table.remove(samples, 1)
    end
end

local function appendManaSample(record, currentTime)
    if not record or not record.manaPercent then
        return
    end
    record.manaSamples = record.manaSamples or {}
    local latest = record.manaSamples[#record.manaSamples]
    if latest and math.abs((latest.t or currentTime) - currentTime) < 0.35 then
        latest.percent = record.manaPercent
        latest.mana = record.mana
        latest.manaMax = record.manaMax
    else
        table.insert(record.manaSamples, {
            t = currentTime,
            percent = record.manaPercent,
            mana = record.mana,
            manaMax = record.manaMax,
        })
    end
    trimManaSamples(record.manaSamples, currentTime)
end

local function estimateManaTrend(samples, currentPercent)
    local count = #(samples or {})
    currentPercent = tonumber(currentPercent)
    if count < MANA_TREND_MIN_SAMPLES or not currentPercent then
        return {
            status = "learning",
            text = "Learn",
            confidence = 0,
        }
    end

    local first = samples[1]
    local last = samples[count]
    local span = (last and last.t or 0) - (first and first.t or 0)
    if span < MANA_TREND_MIN_SPAN_SECONDS then
        return {
            status = "learning",
            text = "Learn",
            confidence = 0,
        }
    end

    local base = first.t or 0
    local sumT, sumP = 0, 0
    for _, sample in ipairs(samples) do
        local t = (sample.t or base) - base
        local p = tonumber(sample.percent) or currentPercent
        sumT = sumT + t
        sumP = sumP + p
    end
    local meanT = sumT / count
    local meanP = sumP / count
    local covariance, varianceT, varianceP = 0, 0, 0
    for _, sample in ipairs(samples) do
        local dt = ((sample.t or base) - base) - meanT
        local dp = (tonumber(sample.percent) or currentPercent) - meanP
        covariance = covariance + (dt * dp)
        varianceT = varianceT + (dt * dt)
        varianceP = varianceP + (dp * dp)
    end
    if varianceT <= 0 then
        return {
            status = "learning",
            text = "Learn",
            confidence = 0,
        }
    end

    local slope = covariance / varianceT
    local burn = -slope
    local rSquared = 0
    if varianceP > 0 then
        local correlation = covariance / math.sqrt(varianceT * varianceP)
        rSquared = math.max(0, math.min(1, correlation * correlation))
    elseif math.abs(slope) <= MANA_TREND_MIN_BURN_PER_SECOND then
        rSquared = 1
    end

    if burn <= MANA_TREND_MIN_BURN_PER_SECOND then
        return {
            status = slope > MANA_TREND_MIN_BURN_PER_SECOND and "regen" or "stable",
            text = slope > MANA_TREND_MIN_BURN_PER_SECOND and "Regen" or "Stable",
            burnPctPerSecond = 0,
            burnPctPerMinute = 0,
            confidence = math.floor(rSquared * 100 + 0.5),
            sampleCount = count,
            sampleSpan = span,
            rSquared = rSquared,
        }
    end

    local secondsToOom = currentPercent / burn
    local secondsTo25 = currentPercent > 25 and ((currentPercent - 25) / burn) or 0
    return {
        status = "burning",
        text = formatManaLeft(secondsToOom),
        secondsToOom = secondsToOom,
        secondsTo25 = secondsTo25,
        burnPctPerSecond = burn,
        burnPctPerMinute = burn * 60,
        confidence = math.floor(math.min(100, math.max(0, rSquared * 100)) + 0.5),
        sampleCount = count,
        sampleSpan = span,
        rSquared = rSquared,
    }
end

local function applyManaTrend(record)
    if not record then
        return nil
    end
    local trend = estimateManaTrend(record.manaSamples or {}, record.manaPercent)
    record.manaBurnPctPerSecond = trend.burnPctPerSecond
    record.manaBurnPctPerMinute = trend.burnPctPerMinute
    record.manaLeftSeconds = trend.secondsToOom
    record.manaTo25Seconds = trend.secondsTo25
    record.manaLeftText = trend.text or "Learn"
    record.manaTrendStatus = trend.status or "learning"
    record.manaTrendConfidence = trend.confidence or 0
    record.manaTrendSampleCount = trend.sampleCount or 0
    record.manaTrendSampleSpan = trend.sampleSpan
    return trend
end

local function resetSummary()
    return {
        averagePercent = nil,
        knownMana = 0,
        activeHealers = 0,
        potionReady = 0,
        potionKnown = 0,
        lowestName = nil,
        lowestPercent = nil,
        manaLeftSeconds = nil,
        manaTo25Seconds = nil,
        manaLeftText = "Learn",
        manaBurnPctPerSecond = nil,
        manaBurnPctPerMinute = nil,
        manaTrendStatus = "learning",
        manaTrendConfidence = 0,
        soonestLeftName = nil,
        soonestLeftSeconds = nil,
        status = "No data",
        state = "muted",
    }
end

function Addon:GetHealerMonitorState()
    self.healerMonitor = self.healerMonitor or {
        healers = {},
        healerOrder = {},
        meters = {},
        meterOrder = {},
        petOwnerByGuid = {},
        unitByName = {},
        firedThresholds = {},
        inPull = false,
        pullId = nil,
        encounterId = nil,
        startedAt = nil,
        endedAt = nil,
        lastAveragePercent = 100,
        lastRosterScanAt = 0,
        lastManaSampleAt = 0,
        summaryManaSamples = {},
        summary = resetSummary(),
    }
    local state = self.healerMonitor
    state.healers = state.healers or {}
    state.healerOrder = state.healerOrder or {}
    state.meters = state.meters or {}
    state.meterOrder = state.meterOrder or {}
    state.petOwnerByGuid = state.petOwnerByGuid or {}
    state.unitByName = state.unitByName or {}
    state.firedThresholds = state.firedThresholds or {}
    state.summaryManaSamples = state.summaryManaSamples or {}
    state.summary = state.summary or resetSummary()
    return state
end

local function ensureOrder(state, key)
    for _, current in ipairs(state.healerOrder or {}) do
        if current == key then
            return
        end
    end
    table.insert(state.healerOrder, key)
end

local function ensureMeterOrder(state, key)
    for _, current in ipairs(state.meterOrder or {}) do
        if current == key then
            return
        end
    end
    table.insert(state.meterOrder, key)
end

local function getRecord(addon, playerName, guid)
    local key = nameKey(playerName)
    if key == "" then
        return nil
    end
    local state = addon:GetHealerMonitorState()
    local record = state.healers[key]
    if not record then
        record = {
            key = key,
            name = shortName(playerName),
            guid = guid,
            spells = {},
            active = false,
            roleSource = nil,
            healerEvidence = false,
        }
        state.healers[key] = record
        ensureOrder(state, key)
    end
    record.name = record.name ~= "" and record.name or shortName(playerName)
    record.guid = guid or record.guid
    return record
end

local function getMeterRecord(addon, playerName, guid)
    local key = nameKey(playerName)
    if key == "" then
        return nil
    end
    local state = addon:GetHealerMonitorState()
    local record = state.meters[key]
    if not record then
        record = {
            key = key,
            name = shortName(playerName),
            guid = guid,
            spells = {},
            active = false,
            damageDone = 0,
            healingDone = 0,
            overhealingDone = 0,
        }
        state.meters[key] = record
        ensureMeterOrder(state, key)
    end
    record.name = record.name ~= "" and record.name or shortName(playerName)
    record.guid = guid or record.guid
    return record
end

local function setRoleSource(record, source)
    if not record or not source then
        return
    end
    if roleSourcePriority(source) >= roleSourcePriority(record.roleSource) then
        record.roleSource = source
    end
end

function Addon:SetHealerMonitorManualHealer(playerName, mode)
    local key = nameKey(playerName)
    if key == "" then
        return false, "Usage: /coach healers add <player>, /coach healers remove <player>, or /coach healers clear <player>."
    end
    local display = shortName(playerName)
    local include, exclude = manualTables(self)
    mode = tostring(mode or ""):lower()
    include[key] = nil
    exclude[key] = nil
    if mode == "include" or mode == "add" then
        include[key] = display
    elseif mode == "exclude" or mode == "remove" or mode == "ignore" then
        exclude[key] = display
    elseif mode ~= "clear" and mode ~= "reset" and mode ~= "" then
        return false, "Unknown healer manual mode."
    end
    if self.ScanHealerMonitorRoster then
        self:ScanHealerMonitorRoster(true)
    end
    return true, "Healer monitor updated for " .. display .. "."
end

function Addon:ClearHealerMonitorManualHealers()
    local include, exclude = manualTables(self)
    for key in pairs(include) do include[key] = nil end
    for key in pairs(exclude) do exclude[key] = nil end
    if self.ScanHealerMonitorRoster then
        self:ScanHealerMonitorRoster(true)
    end
    return true, "Healer monitor manual include/exclude list cleared."
end

function Addon:FindHealerMonitorUnitByName(playerName)
    local key = nameKey(playerName)
    if key == "" then
        return nil
    end
    local state = self:GetHealerMonitorState()
    if state.unitByName and state.unitByName[key] then
        return state.unitByName[key]
    end
    for _, unit in ipairs(currentGroupUnits()) do
        local unitName = getUnitName(unit)
        if nameKey(unitName) == key then
            return unit
        end
    end
    return nil
end

function Addon:ScanHealerMonitorRoster(force)
    local state = self:GetHealerMonitorState()
    local currentTime = now()
    if not force and (currentTime - (state.lastRosterScanAt or 0)) < ROSTER_SCAN_INTERVAL then
        return state
    end
    state.lastRosterScanAt = currentTime
    state.unitByName = {}
    local groupUnits = currentGroupUnits()
    state.petOwnerByGuid = currentGroupPetOwners()

    for _, record in pairs(state.healers or {}) do
        record.unit = nil
        record.connected = false
        record.dead = nil
        record.mana = nil
        record.manaMax = nil
        record.manaPercent = nil
        record.active = false
        if manualState(self, record.name) == "exclude" then
            record.roleSource = "ignored"
        elseif record.healerEvidence then
            record.roleSource = "healing"
        else
            record.roleSource = nil
        end
    end

    for _, record in pairs(state.meters or {}) do
        record.unit = nil
        record.connected = false
        record.dead = nil
        record.active = false
    end

    for _, unit in ipairs(groupUnits) do
        local unitName = getUnitName(unit)
        if unitName then
            local key = nameKey(unitName)
            local classFile = getUnitClass(unit)
            local groupRole = assignedGroupRole(unit)
            local guid = UnitGUID and UnitGUID(unit) or nil
            state.unitByName[key] = unit

            local meter = getMeterRecord(self, unitName, guid)
            if meter then
                meter.unit = unit
                meter.guid = guid or meter.guid
                meter.classFile = classFile or meter.classFile
                meter.groupRole = groupRole
                meter.connected = UnitIsConnected and UnitIsConnected(unit) or true
                meter.dead = UnitIsDeadOrGhost and UnitIsDeadOrGhost(unit) or false
                meter.active = true
                meter.isPlayer = UnitIsUnit and UnitIsUnit(unit, "player") or (UnitGUID and guid and guid == UnitGUID("player")) or false
            end

            local manual = manualState(self, unitName)
            local existing = state.healers[key]
            local hasHealingEvidence = existing and existing.healerEvidence
            local canUseHealingEvidence = hasHealingEvidence and canInferHealerFromHealingEvidence(classFile, groupRole)
            local isHealer = manual == "include"
                or groupRole == "HEALER"
                or canUseHealingEvidence

            local record = existing
            if isHealer or hasHealingEvidence then
                record = getRecord(self, unitName, guid)
            end
            if record then
                record.unit = unit
                record.guid = guid or record.guid
                record.classFile = classFile or record.classFile
                record.groupRole = groupRole
                record.isPlayer = UnitIsUnit and UnitIsUnit(unit, "player") or (UnitGUID and guid and guid == UnitGUID("player")) or false
                if manual == "exclude" then
                    record.active = false
                    record.roleSource = "ignored"
                elseif isHealer then
                    record.active = true
                    if manual == "include" then
                        setRoleSource(record, "manual")
                    elseif groupRole == "HEALER" then
                        setRoleSource(record, "role")
                    elseif canUseHealingEvidence then
                        setRoleSource(record, "healing")
                    end
                else
                    record.active = false
                end
            end
        end
    end

    return state
end

function Addon:ObserveHealerMonitorEvidence(playerName, guid, source)
    local record = getRecord(self, playerName, guid)
    if not record then
        return nil
    end
    if manualState(self, playerName) == "exclude" then
        record.active = false
        record.roleSource = "ignored"
        return record
    end
    record.healerEvidence = true
    local unit = self:FindHealerMonitorUnitByName(playerName)
    local classFile
    local groupRole = record.groupRole or "NONE"
    if unit then
        record.unit = unit
        classFile = getUnitClass(unit)
        groupRole = assignedGroupRole(unit)
        record.classFile = classFile or record.classFile
        record.groupRole = groupRole
        record.isPlayer = UnitIsUnit and UnitIsUnit(unit, "player") or record.isPlayer
    else
        classFile = record.classFile
    end
    local manual = manualState(self, playerName)
    local canUseHealingEvidence = canInferHealerFromHealingEvidence(classFile, groupRole)

    if manual == "include" then
        record.active = true
        setRoleSource(record, "manual")
    elseif groupRole == "HEALER" then
        record.active = true
        setRoleSource(record, "role")
    elseif canUseHealingEvidence then
        record.active = true
        setRoleSource(record, source or "healing")
    else
        record.active = false
    end
    return record
end

function Addon:RecordHealerMonitorSpell(record, event)
    if not record or not event or not event.spellName then
        return
    end
    local currentTime = now()
    local spellId = tonumber(event.spellId)
    local latest = record.spells and record.spells[1] or nil
    if latest and latest.spellId == spellId and latest.spellName == event.spellName and (currentTime - (latest.at or 0)) <= SPELL_MERGE_WINDOW then
        latest.at = currentTime
        latest.eventType = event.subevent
        return
    end
    record.spells = record.spells or {}
    table.insert(record.spells, 1, {
        spellId = spellId,
        spellName = event.spellName,
        eventType = event.subevent,
        at = currentTime,
    })
    while #record.spells > 5 do
        table.remove(record.spells)
    end
    record.lastCastAt = currentTime
end

function Addon:RecordHealerMonitorMeterEvent(event)
    if not event or not event.sourceName then
        return nil
    end
    if HEAL_EVENTS[event.subevent] and not isFriendlyPlayerTarget(event) then
        return nil
    end

    local amount = tonumber(event.amount) or 0
    if amount <= 0 and not CAST_EVENTS[event.subevent] then
        return nil
    end

    local state = self:GetHealerMonitorState()
    local ownerName = event.sourceGUID and state.petOwnerByGuid and state.petOwnerByGuid[event.sourceGUID] or nil
    if not ownerName and not isFriendlyPlayerEvent(event) then
        return nil
    end

    local record = getMeterRecord(self, ownerName or event.sourceName, ownerName and nil or event.sourceGUID)
    if not record then
        return nil
    end

    local currentTime = now()
    record.active = true
    record.lastActivityAt = currentTime
    record.firstMetricAt = record.firstMetricAt or state.startedAt or currentTime

    local unit = self:FindHealerMonitorUnitByName(record.name)
    if unit then
        record.unit = unit
        record.classFile = getUnitClass(unit) or record.classFile
        record.groupRole = assignedGroupRole(unit)
        record.connected = UnitIsConnected and UnitIsConnected(unit) or true
        record.dead = UnitIsDeadOrGhost and UnitIsDeadOrGhost(unit) or false
        record.isPlayer = UnitIsUnit and UnitIsUnit(unit, "player") or record.isPlayer
    end

    if DAMAGE_EVENTS[event.subevent] then
        record.damageDone = (tonumber(record.damageDone) or 0) + amount
    elseif HEAL_EVENTS[event.subevent] then
        record.healingDone = (tonumber(record.healingDone) or 0) + amount
        record.overhealingDone = (tonumber(record.overhealingDone) or 0) + (tonumber(event.overhealing) or 0)
    end

    if CAST_EVENTS[event.subevent] or event.subevent == "SPELL_DAMAGE" or event.subevent == "RANGE_DAMAGE" or event.subevent == "SWING_DAMAGE" or event.subevent == "SPELL_HEAL" then
        self:RecordHealerMonitorSpell(record, event)
    end

    return record
end

function Addon:RecordHealerMonitorPotion(record, event)
    if not record or not event then
        return
    end
    local currentTime = now()
    record.lastPotionAt = currentTime
    record.potionSpellId = tonumber(event.spellId)
    record.potionSpellName = event.spellName
    record.potionExpiresAt = currentTime + POTION_COOLDOWN_SECONDS
    record.potionSource = "observed"
end

function Addon:IsHealerMonitorKnownHealer(playerName)
    local key = nameKey(playerName)
    if key == "" then
        return false
    end
    local state = self:GetHealerMonitorState()
    local record = state.healers and state.healers[key]
    return record and record.active == true
end

function Addon:HandleHealerMonitorCombatEvent(event)
    if not event or not event.sourceName then
        return
    end
    local state = self:GetHealerMonitorState()
    local sourceIsFriendlyPlayer = isFriendlyPlayerEvent(event)
    local sourcePetOwner = event.sourceGUID and state.petOwnerByGuid and state.petOwnerByGuid[event.sourceGUID] or nil
    if not sourceIsFriendlyPlayer and not sourcePetOwner then
        return
    end

    if self.RecordHealerMonitorMeterEvent and (DAMAGE_EVENTS[event.subevent] or HEAL_EVENTS[event.subevent] or CAST_EVENTS[event.subevent]) then
        self:RecordHealerMonitorMeterEvent(event)
    end
    if not sourceIsFriendlyPlayer then
        return
    end

    if HEAL_EVENTS[event.subevent] then
        local record = self:ObserveHealerMonitorEvidence(event.sourceName, event.sourceGUID, "healing")
        if record and record.active and event.subevent == "SPELL_HEAL" then
            self:RecordHealerMonitorSpell(record, event)
        end
        return
    end

    if spellLooksLikeManaPotion(event.spellId, event.spellName) then
        local record = self:IsHealerMonitorKnownHealer(event.sourceName) and getRecord(self, event.sourceName, event.sourceGUID) or nil
        if record then
            self:RecordHealerMonitorSpell(record, event)
            self:RecordHealerMonitorPotion(record, event)
        end
        return
    end

    if CAST_EVENTS[event.subevent] and self:IsHealerMonitorKnownHealer(event.sourceName) then
        local record = getRecord(self, event.sourceName, event.sourceGUID)
        self:RecordHealerMonitorSpell(record, event)
    end
end

function Addon:StartHealerMonitorPull(encounter)
    local state = self:GetHealerMonitorState()
    local encounterId = type(encounter) == "table" and encounter.id or encounter
    local currentTime = now()
    if state.inPull and (not encounterId or state.encounterId == encounterId) and (currentTime - (state.startedAt or 0)) < 8 then
        state.encounterId = encounterId or state.encounterId
        return
    end
    state.inPull = true
    state.pullId = tostring(encounterId or "combat") .. ":" .. string.format("%.1f", currentTime)
    state.encounterId = encounterId
    state.startedAt = currentTime
    state.endedAt = nil
    state.firedThresholds = {}
    state.lastAveragePercent = 100
    state.summaryManaSamples = {}
    state.summary = resetSummary()
    state.meters = {}
    state.meterOrder = {}
    for _, record in pairs(state.healers or {}) do
        record.spells = {}
        record.lastCastAt = nil
        resetManaTrend(record)
    end
    self:ScanHealerMonitorRoster(true)
end

function Addon:EndHealerMonitorPull()
    local state = self:GetHealerMonitorState()
    state.inPull = false
    state.endedAt = now()
    state.lastAveragePercent = nil
end

function Addon:GetHealerMonitorPotionStatus(record)
    local currentTime = now()
    if record and record.isPlayer and self.GetConsumableStatus then
        local status = self:GetConsumableStatus("mana_potion")
        if status and status.known then
            local remaining = tonumber(status.cooldownRemaining)
            if (status.count or 0) <= 0 then
                return {
                    text = "None",
                    known = true,
                    ready = false,
                    remaining = nil,
                    source = "self",
                }
            elseif status.ready then
                return {
                    text = "Ready",
                    known = true,
                    ready = true,
                    remaining = 0,
                    source = "self",
                }
            elseif remaining then
                return {
                    text = formatClock(remaining),
                    known = true,
                    ready = remaining <= 0,
                    remaining = remaining,
                    source = "self",
                }
            end
        end
    end

    if record and record.potionExpiresAt then
        local remaining = math.max(0, record.potionExpiresAt - currentTime)
        return {
            text = remaining <= 0 and "Ready" or formatClock(remaining),
            known = true,
            ready = remaining <= 0,
            remaining = remaining,
            source = "observed",
        }
    end

    return {
        text = "?",
        known = false,
        ready = nil,
        remaining = nil,
        source = "unknown",
    }
end

local function updateRecordMana(record)
    if not record or not record.unit then
        return
    end
    local currentTime = now()
    local unit = record.unit
    record.connected = UnitIsConnected and UnitIsConnected(unit) or true
    record.dead = UnitIsDeadOrGhost and UnitIsDeadOrGhost(unit) or false
    if not UnitPower or not UnitPowerMax then
        record.mana = nil
        record.manaMax = nil
        record.manaPercent = nil
        resetManaTrend(record)
        return
    end
    local maxPower = tonumber(UnitPowerMax(unit, MANA_POWER_TYPE)) or 0
    local power = tonumber(UnitPower(unit, MANA_POWER_TYPE)) or 0
    if maxPower <= 0 then
        record.mana = nil
        record.manaMax = nil
        record.manaPercent = nil
        resetManaTrend(record)
        return
    end
    record.mana = power
    record.manaMax = maxPower
    record.manaPercent = math.max(0, math.min(100, safeFloor((power / maxPower) * 100)))
    record.manaSeenAt = currentTime
    appendManaSample(record, currentTime)
    applyManaTrend(record)
end

function Addon:BuildHealerMonitorSummary()
    local state = self:GetHealerMonitorState()
    local summary = resetSummary()
    local total = 0
    local count = 0
    local activeCount = 0
    local ready = 0
    local potionKnown = 0
    local lowestName, lowestPercent
    local soonestLeftName, soonestLeftSeconds

    for _, key in ipairs(state.healerOrder or {}) do
        local record = state.healers[key]
        if record and record.active then
            activeCount = activeCount + 1
            local potion = self:GetHealerMonitorPotionStatus(record)
            if potion.known then
                potionKnown = potionKnown + 1
                if potion.ready then
                    ready = ready + 1
                end
            end
            if record.connected ~= false and not record.dead and record.manaPercent then
                total = total + record.manaPercent
                count = count + 1
                if not lowestPercent or record.manaPercent < lowestPercent then
                    lowestPercent = record.manaPercent
                    lowestName = record.name
                end
                if record.manaLeftSeconds and (not soonestLeftSeconds or record.manaLeftSeconds < soonestLeftSeconds) then
                    soonestLeftSeconds = record.manaLeftSeconds
                    soonestLeftName = record.name
                end
            end
        end
    end

    summary.activeHealers = activeCount
    summary.knownMana = count
    summary.potionReady = ready
    summary.potionKnown = potionKnown
    summary.lowestName = lowestName
    summary.lowestPercent = lowestPercent
    summary.soonestLeftName = soonestLeftName
    summary.soonestLeftSeconds = soonestLeftSeconds
    if count > 0 then
        summary.averagePercent = safeFloor(total / count)
        local currentTime = now()
        local summaryTrendRecord = {
            manaSamples = state.summaryManaSamples or {},
            manaPercent = summary.averagePercent,
        }
        appendManaSample(summaryTrendRecord, currentTime)
        state.summaryManaSamples = summaryTrendRecord.manaSamples
        local trend = estimateManaTrend(state.summaryManaSamples, summary.averagePercent)
        summary.manaLeftSeconds = trend.secondsToOom
        summary.manaTo25Seconds = trend.secondsTo25
        summary.manaLeftText = trend.text or "Learn"
        summary.manaBurnPctPerSecond = trend.burnPctPerSecond
        summary.manaBurnPctPerMinute = trend.burnPctPerMinute
        summary.manaTrendStatus = trend.status or "learning"
        summary.manaTrendConfidence = trend.confidence or 0
        if summary.averagePercent <= 25 then
            summary.status = "Critical"
            summary.state = "danger"
        elseif summary.averagePercent <= 50 then
            summary.status = "Low"
            summary.state = "selected"
        elseif summary.averagePercent <= 75 then
            summary.status = "Watch"
            summary.state = "expanded"
        else
            summary.status = "Stable"
            summary.state = nil
        end
    elseif activeCount > 0 then
        state.summaryManaSamples = {}
        summary.status = "Unknown"
        summary.state = "muted"
    else
        state.summaryManaSamples = {}
    end
    state.summary = summary
    return summary
end

function Addon:EvaluateHealerManaAlerts(summary)
    if not summary or not summary.averagePercent or summary.knownMana <= 0 then
        return
    end
    if self:GetSetting("healerManaAlerts") == false then
        return
    end
    local encounter = self.GetActiveEncounter and self:GetActiveEncounter() or nil
    if not encounter then
        return
    end
    local state = self:GetHealerMonitorState()
    if not state.inPull then
        return
    end

    local previous = tonumber(state.lastAveragePercent) or 100
    local current = tonumber(summary.averagePercent) or 100
    local crossed
    for _, threshold in ipairs(THRESHOLDS) do
        if previous > threshold and current <= threshold and not state.firedThresholds[threshold] then
            state.firedThresholds[threshold] = true
            crossed = threshold
        end
    end
    state.lastAveragePercent = current
    if not crossed then
        return
    end

    local mainText
    local priority
    if crossed <= 25 then
        mainText = "Healer mana 25% - finish now"
        priority = "survival"
    elseif crossed <= 50 then
        mainText = "Healer mana 50% - conserve or push"
        priority = "assigned_due"
    else
        mainText = "Healer mana 75% - watch burn pace"
        priority = "role_warning"
    end

    local detail = "Average " .. tostring(current) .. "%"
    if summary.manaLeftSeconds then
        detail = detail .. ", healing left " .. formatManaLeft(summary.manaLeftSeconds)
    elseif summary.manaLeftText and summary.manaLeftText ~= "Learn" then
        detail = detail .. ", trend " .. tostring(summary.manaLeftText)
    end
    if summary.lowestName and summary.lowestPercent then
        detail = detail .. ", lowest " .. tostring(summary.lowestName) .. " " .. tostring(summary.lowestPercent) .. "%"
    end
    if summary.soonestLeftName and summary.soonestLeftSeconds then
        detail = detail .. ", first OOM " .. tostring(summary.soonestLeftName) .. " " .. formatManaLeft(summary.soonestLeftSeconds)
    end
    if summary.potionKnown > 0 then
        detail = detail .. ", pots ready " .. tostring(summary.potionReady) .. "/" .. tostring(summary.potionKnown)
    end

    self:SubmitAlert({
        id = "healer_mana:" .. tostring(state.pullId or "pull") .. ":" .. tostring(crossed),
        encounterId = encounter.id,
        priority = priority,
        mainText = mainText,
        detailText = detail,
        duration = 4,
        sound = "RaidWarning",
        suppressAutoSay = true,
        reason = "average healer mana crossed " .. tostring(crossed) .. "%",
    })

    if self:GetSetting("healerManaRaidWarnings") and Utils and Utils.GetDefaultGroupChatChannel and SendChatMessage then
        local channel = Utils.GetDefaultGroupChatChannel(true)
        if channel == "RAID_WARNING" then
            SendChatMessage(mainText .. " (" .. detail .. ")", channel)
        end
    end
end

function Addon:UpdateHealerMonitorMana(force)
    local state = self:GetHealerMonitorState()
    local currentTime = now()
    if not force and (currentTime - (state.lastManaSampleAt or 0)) < MANA_SAMPLE_INTERVAL then
        return state.summary or resetSummary()
    end
    state.lastManaSampleAt = currentTime
    self:ScanHealerMonitorRoster(false)
    for _, key in ipairs(state.healerOrder or {}) do
        updateRecordMana(state.healers[key])
    end
    local summary = self:BuildHealerMonitorSummary()
    self:EvaluateHealerManaAlerts(summary)
    return summary
end

local function meterDuration(state, record)
    local currentTime = now()
    local startAt = tonumber(state and state.startedAt) or tonumber(record and record.firstMetricAt) or currentTime
    local endAt = state and state.inPull and currentTime or tonumber(state and state.endedAt) or currentTime
    return math.max(1, endAt - startAt)
end

local function meterRates(state, record)
    if not record then
        return 0, 0
    end
    local duration = meterDuration(state, record)
    local dps = (tonumber(record.damageDone) or 0) / duration
    local hps = (tonumber(record.healingDone) or 0) / duration
    return dps, hps
end

local function isActiveHealerMeter(addon, state, record)
    if not record then
        return false
    end
    local manual = manualState(addon, record.name)
    if manual == "include" then
        return true
    elseif manual == "exclude" then
        return false
    end
    if record.groupRole == "HEALER" then
        return true
    end
    local healerRecord = state and state.healers and state.healers[record.key] or nil
    return healerRecord and healerRecord.active == true
end

local function sortedHealerRecords(addon)
    addon:UpdateHealerMonitorMana(false)
    local state = addon:GetHealerMonitorState()
    local records = {}
    for _, key in ipairs(state.healerOrder or {}) do
        local record = state.healers[key]
        if record and record.active then
            table.insert(records, record)
        end
    end
    table.sort(records, function(left, right)
        local leftMana = left.manaPercent
        local rightMana = right.manaPercent
        if leftMana == nil and rightMana ~= nil then
            return false
        elseif leftMana ~= nil and rightMana == nil then
            return true
        elseif leftMana ~= nil and rightMana ~= nil and leftMana ~= rightMana then
            return leftMana < rightMana
        end
        return tostring(left.name or "") < tostring(right.name or "")
    end)
    return records
end

function Addon:FormatHealerMonitorRate(value)
    return formatRate(value)
end

local function sortedDpsMeterRecords(addon)
    addon:UpdateHealerMonitorMana(false)
    local state = addon:GetHealerMonitorState()
    local records = {}
    for _, key in ipairs(state.meterOrder or {}) do
        local record = state.meters[key]
        if record and record.active and not isActiveHealerMeter(addon, state, record) then
            local dps, hps = meterRates(state, record)
            record._displayDps = dps
            record._displayHps = hps
            table.insert(records, record)
        end
    end
    table.sort(records, function(left, right)
        local leftDps = tonumber(left._displayDps) or 0
        local rightDps = tonumber(right._displayDps) or 0
        if leftDps ~= rightDps then
            return leftDps > rightDps
        end
        local leftHps = tonumber(left._displayHps) or 0
        local rightHps = tonumber(right._displayHps) or 0
        if leftHps ~= rightHps then
            return leftHps > rightHps
        end
        return tostring(left.name or "") < tostring(right.name or "")
    end)
    return records
end

function Addon:GetHealerMonitorSpellText(record)
    if not record or not record.spells or #record.spells == 0 then
        return "No casts yet"
    end
    local currentTime = now()
    local parts = {}
    for _, spell in ipairs(record.spells) do
        local label = Utils and Utils.Truncate and Utils.Truncate(spell.spellName or "Spell", 14) or tostring(spell.spellName or "Spell")
        table.insert(parts, label .. " " .. formatClock(currentTime - (spell.at or currentTime)))
    end
    return table.concat(parts, ", ")
end

function Addon:GetHealerMonitorSpellDisplay(record)
    local spells = {}
    if not record or not record.spells then
        return spells
    end
    local currentTime = now()
    for _, spell in ipairs(record.spells) do
        local seconds = currentTime - (spell.at or currentTime)
        table.insert(spells, {
            spellId = spell.spellId,
            spellName = spell.spellName or "Spell",
            eventType = spell.eventType,
            icon = spellIconTexture(spell.spellId, spell.spellName),
            secondsAgo = safeFloor(seconds),
            badgeText = formatIconSeconds(seconds),
            timeText = formatClock(seconds),
        })
        if #spells >= 5 then
            break
        end
    end
    return spells
end

function Addon:GetHealerMonitorDisplayRows(limit, mode)
    local rows = {}
    limit = limit or 40
    mode = tostring(mode or "healers"):lower()
    if mode == "dps" then
        local state = self:GetHealerMonitorState()
        for _, record in ipairs(sortedDpsMeterRecords(self)) do
            local dps, hps = meterRates(state, record)
            table.insert(rows, {
                key = record.key,
                name = record.name,
                guid = record.guid,
                classFile = record.classFile,
                specId = record.specId or record.spec,
                specIcon = record.specIcon or record.specIconID,
                connected = record.connected,
                dead = record.dead,
                dps = dps,
                hps = hps,
                dpsText = formatRate(dps),
                hpsText = formatRate(hps),
                damageDone = record.damageDone,
                healingDone = record.healingDone,
                spells = self:GetHealerMonitorSpellDisplay(record),
                spellsText = self:GetHealerMonitorSpellText(record),
                roleSource = record.groupRole or "raid",
                state = dps > 0 and nil or "muted",
                mode = "dps",
            })
            if #rows >= limit then
                break
            end
        end
        return rows
    end

    local state = self:GetHealerMonitorState()
    for _, record in ipairs(sortedHealerRecords(self)) do
        local potion = self:GetHealerMonitorPotionStatus(record)
        local meter = state.meters and state.meters[record.key] or nil
        local dps, hps = meterRates(state, meter)
        table.insert(rows, {
            key = record.key,
            name = record.name,
            guid = record.guid,
            classFile = record.classFile,
            specId = record.specId or record.spec,
            specIcon = record.specIcon or record.specIconID,
            mana = record.mana,
            manaMax = record.manaMax,
            manaPercent = record.manaPercent,
            manaLeftSeconds = record.manaLeftSeconds,
            manaTo25Seconds = record.manaTo25Seconds,
            manaLeftText = record.manaLeftText,
            manaBurnPctPerSecond = record.manaBurnPctPerSecond,
            manaBurnPctPerMinute = record.manaBurnPctPerMinute,
            manaTrendStatus = record.manaTrendStatus,
            manaTrendConfidence = record.manaTrendConfidence,
            manaTrendSampleCount = record.manaTrendSampleCount,
            connected = record.connected,
            dead = record.dead,
            potionText = potion.text,
            potionKnown = potion.known,
            potionReady = potion.ready,
            potionRemaining = potion.remaining,
            potionSource = potion.source,
            dps = dps,
            hps = hps,
            dpsText = formatRate(dps),
            hpsText = formatRate(hps),
            spells = self:GetHealerMonitorSpellDisplay(record),
            spellsText = self:GetHealerMonitorSpellText(record),
            roleSource = record.roleSource,
            state = rowStateForMana(record.manaPercent),
            mode = "healers",
        })
        if #rows >= limit then
            break
        end
    end
    return rows
end

function Addon:GetHealerMonitorRows(limit)
    local summary = self:UpdateHealerMonitorMana(true)
    local rows = {}
    local summaryDetail
    if summary.averagePercent then
        summaryDetail = "Average " .. tostring(summary.averagePercent) .. "% across " .. tostring(summary.knownMana) .. "/" .. tostring(summary.activeHealers) .. " healer(s)"
        if summary.manaLeftSeconds then
            summaryDetail = summaryDetail .. ", healing left " .. formatManaLeft(summary.manaLeftSeconds)
        elseif summary.manaLeftText and summary.manaLeftText ~= "Learn" then
            summaryDetail = summaryDetail .. ", trend " .. tostring(summary.manaLeftText)
        end
    elseif summary.activeHealers > 0 then
        summaryDetail = tostring(summary.activeHealers) .. " healer(s), waiting for mana data."
    else
        summaryDetail = "No healer rows yet. Mark healer roles, wait for healer-class healing casts, or use /coach healers add <player>."
    end
    table.insert(rows, {
        label = "Healer Mana Monitor",
        detail = summaryDetail .. " / panel " .. (self:GetSetting("showHealerManaPanel") == false and "hidden" or "shown") .. " / alerts " .. (self:GetSetting("healerManaAlerts") == false and "off" or "on"),
        state = summary.state,
        routeId = "tools.healermana",
    })

    for _, row in ipairs(self:GetHealerMonitorDisplayRows((limit or 80) - 1)) do
        local leftText = row.manaLeftSeconds and formatManaLeft(row.manaLeftSeconds) or tostring(row.manaLeftText or "Learn")
        local burnText = row.manaBurnPctPerMinute and (string.format("%.1f", row.manaBurnPctPerMinute) .. "%/m") or tostring(row.manaTrendStatus or "learning")
        local detail = manaText(row) .. " / left " .. leftText .. " / burn " .. burnText .. " / dps " .. tostring(row.dpsText or "0") .. " / hps " .. tostring(row.hpsText or "0") .. " / pot " .. tostring(row.potionText or "?") .. " / last " .. tostring(row.spellsText or "No casts yet")
        table.insert(rows, {
            label = tostring(row.name or "Healer"),
            detail = detail,
            state = row.dead and "danger" or row.state,
            routeId = "tools.healermana",
            tooltip = "Source: " .. tostring(row.roleSource or "observed") .. ". Potion cooldown is exact only for you; other players are inferred from observed potion casts.",
        })
        if #rows >= (limit or 80) then
            break
        end
    end
    return rows
end

function Addon:ShouldTickHealerMonitor()
    if not isInGroupOrRaid() then
        return false
    end
    if self:GetSetting("showHealerManaPanel") == false and self:GetSetting("healerManaAlerts") == false then
        return false
    end
    if self:GetActiveEncounter() or (self.healerMonitor and self.healerMonitor.inPull) then
        return true
    end
    return UnitAffectingCombat and UnitAffectingCombat("player") or false
end

function Addon:CreateHealerMonitorTicker()
    if self.HealerMonitorTicker or not CreateFrame then
        return self.HealerMonitorTicker
    end
    local ticker = CreateFrame("Frame", "TbcRaidCoachHealerMonitorTicker")
    ticker.elapsed = 0
    ticker:SetScript("OnUpdate", function(frame, elapsed)
        frame.elapsed = (frame.elapsed or 0) + (elapsed or 0)
        if frame.elapsed < MANA_SAMPLE_INTERVAL then
            return
        end
        frame.elapsed = 0
        if not Addon.ShouldTickHealerMonitor or not Addon:ShouldTickHealerMonitor() then
            return
        end
        if Addon:GetSetting("showHealerManaPanel") ~= false and Addon.CreateHealerManaPanel then
            Addon:CreateHealerManaPanel()
            Addon:RefreshHealerManaPanel()
        else
            Addon:UpdateHealerMonitorMana()
        end
    end)
    self.HealerMonitorTicker = ticker
    return ticker
end
