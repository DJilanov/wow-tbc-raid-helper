local ADDON_NAME, ns = ...
local Addon = TbcRaidCoach
local Utils = Addon.Utils

local function now()
    return GetTime and GetTime() or 0
end

local function serverNow()
    if GetServerTime then
        return GetServerTime()
    end
    return math.floor(now())
end

local function shortName(name)
    name = tostring(name or "")
    return name:match("^([^-]+)") or name
end

local function normalize(value)
    if Utils and Utils.NormalizeKey then
        return Utils.NormalizeKey(value)
    end
    value = tostring(value or ""):lower()
    value = value:gsub("[^a-z0-9]+", "_")
    return value:gsub("^_+", ""):gsub("_+$", "")
end

local function routeRow(label, detail, routeId, params, state)
    return {
        label = label,
        detail = detail,
        routeId = routeId,
        params = params,
        state = state or "expanded",
    }
end

local function formatSeconds(seconds)
    seconds = tonumber(seconds)
    if not seconds then
        return "?"
    end
    if seconds >= 90 then
        return string.format("%.1fm", seconds / 60)
    elseif seconds >= 10 then
        return tostring(math.floor(seconds + 0.5)) .. "s"
    end
    return string.format("%.1fs", seconds)
end

local function formatSignedSeconds(seconds)
    seconds = tonumber(seconds)
    if not seconds then
        return "?"
    end
    local sign = seconds > 0 and "+" or ""
    return sign .. formatSeconds(math.abs(seconds))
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

local function ensureMemory(addon)
    addon.profile = addon.profile or {}
    addon.profile.raidMemory = addon.profile.raidMemory or {}
    local memory = addon.profile.raidMemory
    memory.timerReplayHarness = memory.timerReplayHarness or { reports = {}, order = {} }
    memory.timerReplayHarness.reports = memory.timerReplayHarness.reports or {}
    memory.timerReplayHarness.order = memory.timerReplayHarness.order or {}
    memory.timerNoiseAutopilot = memory.timerNoiseAutopilot or { recommendations = {}, order = {} }
    memory.timerNoiseAutopilot.recommendations = memory.timerNoiseAutopilot.recommendations or {}
    memory.timerNoiseAutopilot.order = memory.timerNoiseAutopilot.order or {}
    return memory
end

local function removeListValue(list, value)
    for index = #(list or {}), 1, -1 do
        if list[index] == value then
            table.remove(list, index)
        end
    end
end

local function capMap(map, order, limit)
    while #(order or {}) > limit do
        local key = table.remove(order)
        if key and map then
            map[key] = nil
        end
    end
end

local function timedAbility(ability)
    if not ability then
        return false
    end
    if ability.timing or ability.cooldown or ability.frequency or ability.castInterval or ability.timer then
        return true
    end
    return ability.priority == "personal_lethal" or ability.priority == "personal_danger" or ability.priority == "assigned_due" or ability.priority == "role_warning"
end

local function explicitAndGenerated(addon, encounter)
    local exact = addon.GetEncounterTimerSpecs and addon:GetEncounterTimerSpecs(encounter, { includeGenerated = false }) or {}
    local generated = addon.GetGeneratedEncounterTimerSpecs and addon:GetGeneratedEncounterTimerSpecs(encounter) or {}
    local exactByAbility, generatedByAbility = {}, {}
    local exactCount, generatedCount = 0, 0
    local phaseTriggers = 0
    for _, spec in ipairs(exact or {}) do
        if spec.phaseId then
            phaseTriggers = phaseTriggers + 1
        end
        if not spec.hidden then
            exactCount = exactCount + 1
            if spec.abilityId then
                exactByAbility[tostring(spec.abilityId)] = true
            end
        end
    end
    for _, spec in ipairs(generated or {}) do
        if not spec.hidden then
            generatedCount = generatedCount + 1
            if spec.abilityId then
                generatedByAbility[tostring(spec.abilityId)] = true
            end
        end
    end
    return exact, generated, exactByAbility, generatedByAbility, exactCount, generatedCount, phaseTriggers
end

function Addon:GetExactTimerFactoryRows(encounterOrId, limit)
    local rows = {}
    local encounters = {}
    local selected = resolveEncounter(self, encounterOrId)
    if selected then
        table.insert(encounters, selected)
    else
        for _, encounterId in ipairs(self.encounterOrder or {}) do
            local encounter = self.encounters and self.encounters[encounterId]
            if encounter then
                table.insert(encounters, encounter)
            end
        end
    end

    table.insert(rows, routeRow(
        "Exact Timer Factory",
        "Replace generated scaffold bars with hand-seeded exact timers, phase triggers, cancel rules, and replay tests.",
        "tools.timeraudit",
        selected and { encounterId = selected.id } or nil,
        "selected"
    ))

    for _, encounter in ipairs(encounters) do
        local _, _, exactByAbility, generatedByAbility, exactCount, generatedCount = explicitAndGenerated(self, encounter)
        local expected, exactCovered, scaffoldCovered, missing = 0, 0, 0, 0
        for _, ability in ipairs(encounter.abilities or {}) do
            if timedAbility(ability) then
                expected = expected + 1
                if exactByAbility[tostring(ability.id)] then
                    exactCovered = exactCovered + 1
                elseif generatedByAbility[tostring(ability.id)] then
                    scaffoldCovered = scaffoldCovered + 1
                else
                    missing = missing + 1
                end
            end
        end
        local state = missing > 0 and "danger" or (scaffoldCovered > 0 and "selected" or "expanded")
        table.insert(rows, routeRow(
            encounter.name,
            "exact " .. tostring(exactCovered) .. "/" .. tostring(expected) .. " mechanics, scaffold " .. tostring(scaffoldCovered) .. ", missing " .. tostring(missing) .. ", exact bars " .. tostring(exactCount) .. ", scaffold bars " .. tostring(generatedCount) .. ".",
            "tools.timeraudit",
            { encounterId = encounter.id },
            state
        ))
        if limit and #rows >= limit then
            return rows
        end
    end

    limit = limit or 80
    while #rows > limit do
        table.remove(rows)
    end
    return rows
end

local function roleTextCount(encounter)
    local count, total = 0, 0
    for _, ability in ipairs(encounter and encounter.abilities or {}) do
        if timedAbility(ability) then
            total = total + 1
            if ability.roleText then
                count = count + 1
            end
        end
    end
    return count, total
end

local function evidenceCount(addon, encounter)
    local memory = addon.profile and addon.profile.raidMemory
    local evidence = memory and memory.encounterTimerEvidence
    local count = 0
    for _, key in ipairs(evidence and evidence.order or {}) do
        local row = evidence.rows and evidence.rows[key]
        if row and encounter and row.encounterId == encounter.id then
            count = count + 1
        end
    end
    return count
end

function Addon:GetBossModuleHealthScore(encounterOrId)
    local encounter = resolveEncounter(self, encounterOrId)
    if not encounter then
        return nil
    end
    local summary = self.GetTimerCoverageSummary and self:GetTimerCoverageSummary(encounter) or {}
    local exactScore = 0
    if (summary.expected or 0) > 0 then
        exactScore = math.floor(((summary.covered or 0) / summary.expected) * 100)
    elseif (summary.nativeCount or 0) > 0 then
        exactScore = 100
    end

    local _, _, _, _, _, _, phaseTriggers = explicitAndGenerated(self, encounter)
    local stageCount = #(encounter.stages or {})
    local phaseScore = stageCount <= 1 and 100 or math.min(100, math.floor((phaseTriggers / math.max(1, stageCount - 1)) * 100))
    local specialRows = self.GetSpecialWarningRows and self:GetSpecialWarningRows(encounter, 20) or {}
    local warningScore = #specialRows > 1 and 85 or (#specialRows == 1 and 45 or 20)
    local roleCount, roleTotal = roleTextCount(encounter)
    local roleScore = roleTotal > 0 and math.floor((roleCount / roleTotal) * 100) or 80
    local evidence = evidenceCount(self, encounter)
    local evidenceScore = evidence >= 20 and 100 or math.min(100, evidence * 5)
    local replay = ensureMemory(self).timerReplayHarness.reports[encounter.id]
    local replayScore = replay and 100 or 30
    local proximityRows = self.GetProximityRadarRows and self:GetProximityRadarRows(encounter, 20) or {}
    local proximityScore = #proximityRows > 1 and 70 or 35

    local score = math.floor((exactScore * 0.28) + (phaseScore * 0.14) + (warningScore * 0.15) + (roleScore * 0.12) + (evidenceScore * 0.16) + (replayScore * 0.1) + (proximityScore * 0.05))
    return {
        encounter = encounter,
        score = score,
        state = score >= 85 and "expanded" or (score >= 65 and "selected" or "danger"),
        exactScore = exactScore,
        phaseScore = phaseScore,
        warningScore = warningScore,
        roleScore = roleScore,
        evidenceScore = evidenceScore,
        replayScore = replayScore,
        proximityScore = proximityScore,
        evidence = evidence,
    }
end

function Addon:GetBossModuleHealthRows(encounterOrId, limit)
    local encounter = resolveEncounter(self, encounterOrId)
    if not encounter then
        return { routeRow("Boss Module Health", "Open or target a boss to score replacement readiness.", "raids.home", nil, "muted") }
    end
    local score = self:GetBossModuleHealthScore(encounter)
    local rows = {
        routeRow(
            "Boss module health: " .. tostring(score.score) .. "%",
            "Exact timers " .. tostring(score.exactScore) .. "% / phases " .. tostring(score.phaseScore) .. "% / warnings " .. tostring(score.warningScore) .. "% / roles " .. tostring(score.roleScore) .. "% / evidence " .. tostring(score.evidenceScore) .. "% / replay " .. tostring(score.replayScore) .. "%.",
            "tools.timeraudit",
            { encounterId = encounter.id },
            score.state
        ),
    }
    table.insert(rows, routeRow("Evidence", tostring(score.evidence) .. " local timer evidence row(s); run this boss and replay harness to raise confidence.", "tools.timers", { encounterId = encounter.id }, score.evidenceScore >= 80 and "expanded" or "selected"))
    table.insert(rows, routeRow("Replacement decision", score.score >= 85 and "Likely safe for TRC-first testing." or "Keep BigWigs/DBM as backup until exact timers, replay, and evidence improve.", "tools.timers", { encounterId = encounter.id }, score.score >= 85 and "expanded" or "danger"))
    limit = limit or 12
    while #rows > limit do
        table.remove(rows)
    end
    return rows
end

function Addon:RunTimerReplayHarness(encounterOrId)
    local encounter = resolveEncounter(self, encounterOrId)
    if not encounter then
        return false, "Choose a boss before running timer replay."
    end
    local exact, generated = self:GetEncounterTimerSpecs(encounter, { includeGenerated = false }), self.GetGeneratedEncounterTimerSpecs and self:GetGeneratedEncounterTimerSpecs(encounter) or {}
    local rows = {}
    local exactBars, scaffoldBars, phaseTriggers = 0, 0, 0
    for _, spec in ipairs(exact or {}) do
        if spec.phaseId then
            phaseTriggers = phaseTriggers + 1
        elseif not spec.hidden then
            exactBars = exactBars + 1
            table.insert(rows, routeRow("Exact: " .. tostring(spec.label or spec.id), "starts " .. tostring(type(spec.startsOn) == "table" and spec.startsOn.type or spec.startsOn or "engage") .. " / delay " .. formatSeconds(spec.delay or spec.duration) .. tostring(spec.repeatEvery and (" / repeats " .. formatSeconds(spec.repeatEvery)) or ""), "tools.timers", { encounterId = encounter.id }, "expanded"))
        end
    end
    for _, spec in ipairs(generated or {}) do
        if not spec.hidden then
            scaffoldBars = scaffoldBars + 1
            table.insert(rows, routeRow("Scaffold: " .. tostring(spec.label or spec.id), "generated delay " .. formatSeconds(spec.delay or spec.duration) .. tostring(spec.repeatEvery and (" / repeats " .. formatSeconds(spec.repeatEvery)) or "") .. " / replace with exact BigWigs-grade timing.", "tools.timeraudit", { encounterId = encounter.id }, "selected"))
        end
    end
    local key = tostring(encounter.id)
    local memory = ensureMemory(self)
    memory.timerReplayHarness.reports[key] = {
        encounterId = encounter.id,
        encounterName = encounter.name,
        testedAt = serverNow(),
        exactBars = exactBars,
        scaffoldBars = scaffoldBars,
        phaseTriggers = phaseTriggers,
        rows = rows,
    }
    removeListValue(memory.timerReplayHarness.order, key)
    table.insert(memory.timerReplayHarness.order, 1, key)
    capMap(memory.timerReplayHarness.reports, memory.timerReplayHarness.order, 80)
    return true, "Timer replay simulated for " .. encounter.name .. ": " .. tostring(exactBars) .. " exact bar(s), " .. tostring(scaffoldBars) .. " scaffold bar(s), " .. tostring(phaseTriggers) .. " phase trigger(s)."
end

function Addon:GetTimerReplayHarnessRows(encounterOrId, limit)
    local encounter = resolveEncounter(self, encounterOrId)
    local memory = ensureMemory(self)
    local rows = {}
    if encounter and not memory.timerReplayHarness.reports[encounter.id] then
        self:RunTimerReplayHarness(encounter)
    end
    local report = encounter and memory.timerReplayHarness.reports[encounter.id] or nil
    if report then
        table.insert(rows, routeRow("Timer replay harness", tostring(report.exactBars or 0) .. " exact / " .. tostring(report.scaffoldBars or 0) .. " scaffold / " .. tostring(report.phaseTriggers or 0) .. " phase trigger(s).", "tools.timers", { encounterId = encounter.id }, (report.scaffoldBars or 0) > 0 and "selected" or "expanded"))
        for _, row in ipairs(report.rows or {}) do
            table.insert(rows, row)
            if limit and #rows >= limit then
                return rows
            end
        end
    else
        table.insert(rows, routeRow("Timer replay harness", "Open a boss to simulate timer starts and phase trigger coverage.", "raids.home", nil, "muted"))
    end
    limit = limit or 18
    while #rows > limit do
        table.remove(rows)
    end
    return rows
end

local PROXIMITY_KEYWORDS = {
    "static", "charge", "flame wreath", "fatal", "bloodboil", "fire bloom", "encapsulate", "air burst", "spore", "burn", "conflagration", "meteor", "shadow nova",
}

local function abilityNeedsProximity(ability)
    local text = normalize(tostring(ability and ability.id or "") .. " " .. tostring(ability and ability.name or "") .. " " .. tostring(ability and ability.normalText or "") .. " " .. tostring(ability and ability.newPlayerText or ""))
    for _, keyword in ipairs(PROXIMITY_KEYWORDS) do
        if text:find(normalize(keyword), 1, true) then
            return true
        end
    end
    return false
end

local function nearbyPlayers()
    local players = {}
    if not CheckInteractDistance or not GetNumGroupMembers then
        return players, "Range API unavailable"
    end
    local prefix = IsInRaid and IsInRaid() and "raid" or "party"
    local count = GetNumGroupMembers() or 0
    if prefix == "party" and count > 0 then
        count = count - 1
    end
    for index = 1, count do
        local unit = prefix .. tostring(index)
        if UnitExists and UnitExists(unit) and not (UnitIsDeadOrGhost and UnitIsDeadOrGhost(unit)) then
            local inRange = CheckInteractDistance(unit, 3) or CheckInteractDistance(unit, 2)
            if inRange then
                table.insert(players, shortName(UnitName and UnitName(unit) or unit))
            end
        end
    end
    return players, nil
end

function Addon:GetProximityRadarRows(encounterOrId, limit)
    local encounter = resolveEncounter(self, encounterOrId)
    if not encounter then
        return {}
    end
    if self:GetSetting("proximityRadar") == false then
        return {
            routeRow("Proximity radar", "Disabled in Settings. TRC will not run coarse nearby-player checks for spread mechanics.", "tools.settings", nil, "muted"),
        }
    end
    local mechanics = {}
    for _, ability in ipairs(encounter.abilities or {}) do
        if abilityNeedsProximity(ability) then
            table.insert(mechanics, ability)
        end
    end
    local players, errorText = nearbyPlayers()
    local rows = {
        routeRow(
            "Proximity radar",
            errorText or (tostring(#players) .. " nearby player(s) detected with coarse WoW range checks; this is advisory, not exact yards."),
            "tools.timers",
            { encounterId = encounter.id },
            #players >= 3 and "danger" or (#players > 0 and "selected" or "expanded")
        ),
    }
    if #players > 0 then
        table.insert(rows, routeRow("Nearby", table.concat(players, ", "), "tools.timers", { encounterId = encounter.id }, #players >= 3 and "danger" or "selected"))
    end
    for _, ability in ipairs(mechanics) do
        table.insert(rows, routeRow("Radar mechanic: " .. tostring(ability.name or ability.id), tostring(ability.normalText or ability.newPlayerText or "Spread/range awareness mechanic."), "boss.guide", { encounterId = encounter.id, section = "mechanics" }, "selected"))
        if limit and #rows >= limit then
            return rows
        end
    end
    if #mechanics == 0 then
        table.insert(rows, routeRow("No radar mechanic", "No proximity-sensitive mechanic is tagged for this boss yet.", "tools.timeraudit", { encounterId = encounter.id }, "muted"))
    end
    limit = limit or 12
    while #rows > limit do
        table.remove(rows)
    end
    return rows
end

local MINI_FRAME_RULES = {
    vashj = {
        { label = "Core pass tracker", detail = "Track Tainted Elemental timer, core owner, next generator, and dead runner backup.", ability = "tainted_elemental" },
        { label = "Strider/Naga split", detail = "Keep kiter, slows, naga tank pickup, and core side calls visible.", ability = "coilfang_strider" },
    },
    kaelthas = {
        { label = "Weapon tracker", detail = "Weapon phase should show kill order, looted weapons, MC breaker ownership, and advisor revive timer.", ability = "legendary_weapons" },
        { label = "Advisor tracker", detail = "Show active advisor, next revive, Phoenix, Shock Barrier/Pyro, and Gravity Lapse survival.", ability = "shock_barrier" },
    },
    illidan = {
        { label = "Demon target tracker", detail = "Show Demon Form, Shadow Demons target responsibilities, Barrage target, and final Frenzy.", ability = "shadow_demon" },
    },
    gurtogg_bloodboil = {
        { label = "Bloodboil rotation", detail = "Show group rotation, next Bloodboil stack group, Fel Rage target survival, and healer coverage.", ability = "bloodboil" },
    },
    muru = {
        { label = "Add wave tracker", detail = "Show humanoid/void sentinel wave, darkness/black hole danger, and Entropius transition.", ability = "void_sentinel" },
    },
}

function Addon:GetMechanicMiniFrameRows(encounterOrId, limit)
    local encounter = resolveEncounter(self, encounterOrId)
    if not encounter then
        return {}
    end
    local rules = MINI_FRAME_RULES[encounter.id] or {}
    local rows = {
        routeRow("Mechanic mini frames", #rules > 0 and "Boss-specific tracker concepts are available." or "No boss-specific mini tracker is defined yet.", "tools.timers", { encounterId = encounter.id }, #rules > 0 and "selected" or "muted"),
    }
    local activeTimers = self.GetEnrichedEncounterTimers and self:GetEnrichedEncounterTimers(encounter, 24, { includeHidden = true }) or {}
    for _, rule in ipairs(rules) do
        local active = nil
        for _, timer in ipairs(activeTimers) do
            if timer.abilityId == rule.ability then
                active = timer
                break
            end
        end
        table.insert(rows, routeRow(
            rule.label,
            rule.detail .. (active and (" / active timer " .. formatSeconds(active.remaining)) or " / no matching active timer"),
            "boss.guide",
            { encounterId = encounter.id, section = "mechanics" },
            active and "danger" or "expanded"
        ))
        if limit and #rows >= limit then
            return rows
        end
    end
    limit = limit or 10
    while #rows > limit do
        table.remove(rows)
    end
    return rows
end

function Addon:GetPostPullTimerAccuracyRows(encounterOrId, limit)
    local encounter = resolveEncounter(self, encounterOrId)
    if not encounter then
        return {}
    end
    local memory = self.profile and self.profile.raidMemory
    local evidence = memory and memory.encounterTimerEvidence
    local rows = {
        routeRow("Post-pull timer accuracy", "Compares exact/scaffold timer starts against local timer evidence and learned intervals.", "tools.timercalibration", { encounterId = encounter.id, raidId = encounter.raidId }, "selected"),
    }
    local byAbility = {}
    for _, key in ipairs(evidence and evidence.order or {}) do
        local row = evidence.rows and evidence.rows[key]
        if row and row.encounterId == encounter.id then
            local abilityKey = tostring(row.abilityId or row.specId or row.label or "unknown")
            byAbility[abilityKey] = byAbility[abilityKey] or { count = 0, last = row }
            byAbility[abilityKey].count = byAbility[abilityKey].count + 1
            byAbility[abilityKey].last = row
        end
    end
    for _, ability in ipairs(encounter.abilities or {}) do
        if timedAbility(ability) then
            local bucket = byAbility[tostring(ability.id)]
            local observed = self.GetObservedTimerForAbility and self:GetObservedTimerForAbility(encounter, ability) or nil
            local drift = self.GetEncounterTimerDriftSummary and self:GetEncounterTimerDriftSummary(encounter, ability.id) or nil
            local driftCount = tonumber(drift and drift.count) or 0
            local driftDetail = driftCount > 0 and (" / drift avg " .. formatSeconds(drift.avgAbsDrift) .. ", last " .. formatSignedSeconds(drift.lastDrift)) or ""
            table.insert(rows, routeRow(
                tostring(ability.name or ability.id),
                "evidence " .. tostring(bucket and bucket.count or 0) .. " / learned " .. tostring(observed and (observed.avgInterval and ("avg " .. formatSeconds(observed.avgInterval)) or observed.remaining and ("next " .. formatSeconds(observed.remaining))) or "none") .. driftDetail .. " / guide " .. tostring(ability.timing or ability.cooldown or ability.frequency or "scaffold"),
                "tools.timercalibration",
                { encounterId = encounter.id, raidId = encounter.raidId },
                driftCount > 0 and ((tonumber(drift.avgAbsDrift) or 0) > 6 and "danger" or "expanded") or (bucket and "expanded" or "selected")
            ))
            if limit and #rows >= limit then
                return rows
            end
        end
    end
    limit = limit or 20
    while #rows > limit do
        table.remove(rows)
    end
    return rows
end

function Addon:RefreshTimerNoiseAutopilot(encounterOrId)
    local encounter = resolveEncounter(self, encounterOrId)
    if not encounter then
        return false, "Choose a boss before refreshing noise autopilot."
    end
    local memory = ensureMemory(self)
    local key = tostring(encounter.id)
    local recommendations = {}
    local pull = self.pull or {}
    local deathAbility = {}
    for _, death in ipairs(pull.deaths or {}) do
        local abilityId = death.lastAlert and death.lastAlert.abilityId
        if abilityId then
            deathAbility[tostring(abilityId)] = true
        end
    end
    for _, ability in ipairs(encounter.abilities or {}) do
        if timedAbility(ability) then
            local state = "muted"
            local action = "Keep normal"
            if deathAbility[tostring(ability.id)] or ability.priority == "personal_lethal" or ability.priority == "personal_danger" then
                state = "danger"
                action = "Emphasize"
            elseif ability.priority == "info" or ability.priority == "timer" then
                state = "selected"
                action = "Quiet unless overlapping"
            end
            table.insert(recommendations, {
                abilityId = ability.id,
                abilityName = ability.name,
                action = action,
                state = state,
            })
        end
    end
    memory.timerNoiseAutopilot.recommendations[key] = {
        encounterId = encounter.id,
        encounterName = encounter.name,
        updatedAt = serverNow(),
        recommendations = recommendations,
    }
    removeListValue(memory.timerNoiseAutopilot.order, key)
    table.insert(memory.timerNoiseAutopilot.order, 1, key)
    capMap(memory.timerNoiseAutopilot.recommendations, memory.timerNoiseAutopilot.order, 80)
    return true, "Noise autopilot refreshed for " .. encounter.name .. "."
end

function Addon:GetTimerNoiseAutopilotRows(encounterOrId, limit)
    local encounter = resolveEncounter(self, encounterOrId)
    if not encounter then
        return {}
    end
    local memory = ensureMemory(self)
    if self:GetSetting("timerNoiseAutopilot") == false then
        return {
            routeRow("Noise autopilot", "Disabled in Settings. Existing manual timer options still apply.", "tools.settings", nil, "muted"),
        }
    end
    if not memory.timerNoiseAutopilot.recommendations[encounter.id] then
        self:RefreshTimerNoiseAutopilot(encounter)
    end
    local report = memory.timerNoiseAutopilot.recommendations[encounter.id]
    local rows = {
        routeRow("Noise autopilot", "Uses your raid's deaths and ability priorities to suggest emphasize/quiet behavior. It does not require raid-lead assignments.", "tools.timers", { encounterId = encounter.id }, self:GetSetting("timerNoiseAutopilot") == false and "muted" or "selected"),
    }
    for _, recommendation in ipairs(report and report.recommendations or {}) do
        table.insert(rows, routeRow(tostring(recommendation.abilityName or recommendation.abilityId), tostring(recommendation.action), "tools.timers", { encounterId = encounter.id }, recommendation.state))
        if limit and #rows >= limit then
            return rows
        end
    end
    limit = limit or 12
    while #rows > limit do
        table.remove(rows)
    end
    return rows
end

function Addon:GetBigWigsMigrationRows(encounterOrId, limit)
    local encounter = resolveEncounter(self, encounterOrId)
    if not encounter then
        return {}
    end
    local status = self.GetBossModIntegrationStatus and self:GetBossModIntegrationStatus() or {}
    local health = self:GetBossModuleHealthScore(encounter)
    local summary = self.GetTimerCoverageSummary and self:GetTimerCoverageSummary(encounter) or {}
    local rows = {
        routeRow(
            "BigWigs migration mode",
            (status.bigWigsLoaded and "BigWigs loaded" or "BigWigs not loaded") .. " / TRC module health " .. tostring(health and health.score or 0) .. "%.",
            "tools.timers",
            { encounterId = encounter.id },
            status.bigWigsLoaded and "selected" or "muted"
        ),
    }
    local safe = health and health.score >= 85 and (summary.generatedCovered or 0) == 0
    table.insert(rows, routeRow(
        safe and "TRC-first candidate" or "Keep boss-mod backup",
        safe and "Exact timers and local evidence are high enough for controlled TRC-first testing." or "Scaffold timers, low evidence, or missing replay coverage remain; keep BigWigs/DBM enabled as backup.",
        "tools.timeraudit",
        { encounterId = encounter.id },
        safe and "expanded" or "danger"
    ))
    limit = limit or 6
    while #rows > limit do
        table.remove(rows)
    end
    return rows
end

function Addon:GetTimerSyncHealthRows(limit)
    local state = self.timerSyncState or {}
    local rows = {
        routeRow(
            "Distributed timer sync",
            "Reload recovery uses helper clients, throttled whispers, leader deprioritization, and non-leader quorum.",
            "tools.timers",
            nil,
            self:GetSetting("timerSync") == false and "muted" or "selected"
        ),
    }
    for _, event in ipairs(state.events or {}) do
        table.insert(rows, routeRow(tostring(event.label), tostring(event.detail), "tools.timers", nil, event.state))
        if limit and #rows >= limit then
            return rows
        end
    end
    limit = limit or 10
    while #rows > limit do
        table.remove(rows)
    end
    return rows
end

function Addon:GetSelfServiceRolePackRows(encounterOrId, limit)
    local encounter = resolveEncounter(self, encounterOrId)
    local context = self.BuildPlayerContext and self:BuildPlayerContext(encounter) or {}
    local role = context.mainRole or (self.GetMainRole and self:GetMainRole()) or "ranged"
    if self:GetSetting("selfServiceRolePacks") == false then
        return {
            routeRow("Self-service role pack", "Disabled in Settings. /coach role still works locally when you need to change your own role.", "tools.settings", nil, "muted"),
        }
    end
    local rows = {
        routeRow(
            "Self-service role pack",
            "You choose your own TRC role locally with /coach role <role>; this does not require or burden the raid leader.",
            "tools.settings",
            nil,
            "selected"
        ),
        routeRow("Current role", tostring(self.GetRoleLabel and self:GetRoleLabel(role) or role) .. " / stored " .. tostring(context.storedMainRole or "auto") .. " / encounter role " .. tostring(context.encounterRole or "None"), "tools.rolepager", encounter and { encounterId = encounter.id, role = role } or { role = role }, "expanded"),
    }
    for _, roleId in ipairs({ "tank", "healer", "melee", "ranged" }) do
        local count = 0
        for _, ability in ipairs(encounter and encounter.abilities or {}) do
            if ability.roleText and ability.roleText[roleId] then
                count = count + 1
            end
        end
        table.insert(rows, routeRow(
            "Use " .. tostring(self.GetRoleLabel and self:GetRoleLabel(roleId) or roleId),
            "Command: /coach role " .. roleId .. (encounter and (" / " .. tostring(count) .. " boss-specific role note(s)") or ""),
            "tools.rolepager",
            encounter and { encounterId = encounter.id, role = roleId } or { role = roleId },
            role == roleId and "selected" or "expanded"
        ))
        if limit and #rows >= limit then
            return rows
        end
    end
    limit = limit or 8
    while #rows > limit do
        table.remove(rows)
    end
    return rows
end
