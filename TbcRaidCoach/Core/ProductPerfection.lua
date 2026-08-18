local ADDON_NAME, ns = ...
local Addon = TbcRaidCoach

local function now()
    if GetServerTime then
        return GetServerTime()
    end
    return math.floor(GetTime and GetTime() or 0)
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

local function shortName(name)
    name = tostring(name or "")
    return name:match("^([^-]+)") or name
end

local function resolveEncounter(addon, encounterOrId)
    if type(encounterOrId) == "table" then
        return encounterOrId
    end
    if encounterOrId and encounterOrId ~= "" then
        return addon.GetEncounter and addon:GetEncounter(encounterOrId) or nil
    end
    return addon.GetActiveEncounter and addon:GetActiveEncounter() or (addon.selectedEncounterId and addon.GetEncounter and addon:GetEncounter(addon.selectedEncounterId)) or nil
end

local function resolveRaidId(addon, raidQuery, encounter)
    if encounter and encounter.raidId then
        return encounter.raidId
    end
    if raidQuery and raidQuery ~= "" and addon.FindRaidByInstance then
        local raidId = addon:FindRaidByInstance(raidQuery)
        if raidId then
            return raidId
        end
    end
    if addon.GetCurrentRaidId then
        local raidId = addon:GetCurrentRaidId()
        if raidId then
            return raidId
        end
    end
    return addon.selectedRaidId
end

local function selectedBosses(addon, raidQuery, encounterOrId)
    local encounter = resolveEncounter(addon, encounterOrId)
    if encounter then
        return { encounter }, encounter.raidId
    end
    local raidId = resolveRaidId(addon, raidQuery, nil)
    local bosses = {}
    if raidId then
        for _, encounterId in ipairs(addon.encounterOrder or {}) do
            local boss = addon.encounters and addon.encounters[encounterId]
            if boss and boss.raidId == raidId then
                table.insert(bosses, boss)
            end
        end
    end
    if #bosses == 0 then
        for _, encounterId in ipairs(addon.encounterOrder or {}) do
            local boss = addon.encounters and addon.encounters[encounterId]
            if boss then
                table.insert(bosses, boss)
            end
        end
    end
    return bosses, raidId
end

local function ensureMemory(addon)
    addon.profile = addon.profile or {}
    addon.profile.raidMemory = addon.profile.raidMemory or {}
    return addon.profile.raidMemory
end

local function countRowsByState(rows)
    local danger, selected = 0, 0
    for _, row in ipairs(rows or {}) do
        if row.state == "danger" then
            danger = danger + 1
        elseif row.state == "selected" then
            selected = selected + 1
        end
    end
    return danger, selected
end

local function clampScore(value)
    return math.max(0, math.min(100, math.floor((tonumber(value) or 0) + 0.5)))
end

local function component(label, score, detail, routeId, params, hardBlocker)
    score = clampScore(score)
    local state = score >= 90 and "expanded" or (score >= 70 and "selected" or "danger")
    return {
        label = label,
        score = score,
        detail = detail,
        routeId = routeId,
        params = params,
        state = state,
        hardBlocker = hardBlocker == true or score < 70,
        review = score >= 70 and score < 90,
    }
end

local function latestSession(addon)
    local memory = ensureMemory(addon)
    local bestSession, bestTime = nil, 0
    for _, key in ipairs(memory.sessionOrder or {}) do
        local session = memory.sessions and memory.sessions[key]
        local timestamp = tonumber(session and (session.endedAt or session.lastSeenAt or session.startedAt)) or 0
        if session and timestamp >= bestTime then
            bestSession = session
            bestTime = timestamp
        end
    end
    return bestSession
end

local function isEpicLoot(entry)
    local quality = tonumber(entry and entry.quality)
    if quality then
        return quality >= 4
    end
    local text = tostring(entry and (entry.qualityName or entry.quality or ""))
    if text:lower() == "epic" or text:lower() == "legendary" then
        return true
    end
    local color = tostring(entry and (entry.itemLink or entry.link or "")):match("|c(%x%x%x%x%x%x%x%x)")
    return color == "ffa335ee" or color == "ffff8000"
end

local function isGargulLoot(entry)
    local source = tostring(entry and entry.source or "")
    return source:find("^gargul") ~= nil or entry.finalizedByGargul == true or entry.gargulChecksum ~= nil
end

local function countLootSignals(addon)
    local memory = ensureMemory(addon)
    local epic, gargul, manual, disenchant = 0, 0, 0, 0
    for _, key in ipairs(memory.lootOrder or {}) do
        local entry = memory.lootLog and memory.lootLog[key]
        if entry and isEpicLoot(entry) then
            epic = epic + 1
            if entry.disenchanted or entry.sentForDisenchant or entry.dissenchant or entry.disenchantReason then
                disenchant = disenchant + 1
            elseif isGargulLoot(entry) then
                gargul = gargul + 1
            else
                manual = manual + 1
            end
        end
    end
    return epic, gargul, manual, disenchant
end

local function bossTimerComponent(addon, bosses, raidId)
    local count, total, low, scaffold, missing = 0, 0, 0, 0, 0
    local scopeBoss = #(bosses or {}) == 1 and bosses[1] or nil
    for _, boss in ipairs(bosses or {}) do
        if addon.GetBossModuleHealthScore then
            local health = addon:GetBossModuleHealthScore(boss)
            if health and health.score then
                count = count + 1
                total = total + health.score
                if health.score < 85 then
                    low = low + 1
                end
            end
        end
        if addon.GetTimerCoverageSummary then
            local coverage = addon:GetTimerCoverageSummary(boss) or {}
            scaffold = scaffold + (tonumber(coverage.generatedCovered) or 0)
            missing = missing + (tonumber(coverage.missing) or 0)
        end
    end
    local score = count > 0 and (total / count) or 45
    if scaffold > 0 then
        score = score - math.min(18, scaffold)
    end
    if missing > 0 then
        score = score - math.min(25, missing * 3)
    end
    return component(
        "Boss-mod replacement readiness",
        score,
        tostring(count) .. " boss module(s), " .. tostring(low) .. " under 85%, scaffold mechanics " .. tostring(scaffold) .. ", missing timed mechanics " .. tostring(missing) .. ".",
        "tools.timers",
        scopeBoss and { encounterId = scopeBoss.id, raidId = scopeBoss.raidId } or (raidId and { raidId = raidId } or nil),
        low > 0 or missing > 0
    )
end

local function dataQualityComponent(addon, bosses, raidId)
    local scopeBoss = #(bosses or {}) == 1 and bosses[1] or nil
    local rows = addon.GetBossDataConfidenceScoreRows and addon:GetBossDataConfidenceScoreRows(raidId, scopeBoss, 80) or {}
    local danger, selected = countRowsByState(rows)
    local score = 100 - danger * 12 - selected * 4
    if #bosses == 0 then
        score = 60
    end
    return component("Boss data quality", score, tostring(danger) .. " blocker(s), " .. tostring(selected) .. " review row(s) across spell IDs, icons, damage, actors, loot, assignments, and validation.", "tools.bossdatascore", scopeBoss and { encounterId = scopeBoss.id, raidId = scopeBoss.raidId } or (raidId and { raidId = raidId } or nil), danger > 0)
end

local function runtimeComponent(addon)
    local smokeRows = addon.GetRouteSmokeRows and addon:GetRouteSmokeRows(24) or {}
    local watchdogRows = addon.GetRuntimeWatchdogRows and addon:GetRuntimeWatchdogRows(24) or {}
    local smokeDanger, smokeReview = countRowsByState(smokeRows)
    local watchdogDanger, watchdogReview = countRowsByState(watchdogRows)
    local score = 100 - (smokeDanger + watchdogDanger) * 18 - (smokeReview + watchdogReview) * 5
    return component("UI and runtime reliability", score, tostring(smokeDanger) .. " route blocker(s), " .. tostring(watchdogDanger) .. " runtime blocker(s), " .. tostring(smokeReview + watchdogReview) .. " review row(s).", "tools.qadashboard", nil, smokeDanger > 0 or watchdogDanger > 0)
end

local function savedDataComponent(addon)
    local rows = addon.GetSavedVariablesGuardRows and addon:GetSavedVariablesGuardRows(16) or {}
    local danger, selected = countRowsByState(rows)
    local score = 100 - danger * 16 - selected * 4
    return component("SavedVariables pressure", score, tostring(danger) .. " large section blocker(s), " .. tostring(selected) .. " review row(s).", "tools.svguard", nil, danger > 0)
end

local function lootComponent(addon)
    local epic, gargul, manual, disenchant = countLootSignals(addon)
    local hooked = addon.gargulLootHooked == true or (_G and _G.Gargul ~= nil)
    local score = 65
    if hooked then
        score = score + 15
    end
    if epic > 0 then
        score = score + math.min(20, math.floor((gargul / math.max(1, epic - disenchant)) * 20))
    end
    if manual > 0 then
        score = score - math.min(25, manual * 5)
    end
    return component("Epic loot trust", score, tostring(epic) .. " epic row(s), " .. tostring(gargul) .. " Gargul-finalized, " .. tostring(manual) .. " manual/unfinalized, " .. tostring(disenchant) .. " disenchant.", "tools.gargulcorrelation", nil, manual > 0)
end

local function recorderComponent(addon, raidId, bosses)
    local enabled = addon.IsLiveRecorderEnabled and addon:IsLiveRecorderEnabled()
    local scopeBoss = #(bosses or {}) == 1 and bosses[1] or nil
    local rows = addon.GetLiveRecorderCaptureGoalRows and addon:GetLiveRecorderCaptureGoalRows(raidId, scopeBoss, 40) or {}
    local danger, selected = countRowsByState(rows)
    local score = enabled and 92 or 72
    score = score - danger * 10 - selected * 3
    return component("Live evidence capture", score, (enabled and "Recorder on" or "Recorder off") .. " / " .. tostring(danger) .. " capture blocker(s), " .. tostring(selected) .. " review row(s).", "tools.capturegoals", scopeBoss and { encounterId = scopeBoss.id, raidId = scopeBoss.raidId } or (raidId and { raidId = raidId } or nil), danger > 0)
end

local function mechanicCalibrationComponent(addon, bosses, raidId)
    local scopeBoss = #(bosses or {}) == 1 and bosses[1] or nil
    local relevant = false
    for _, boss in ipairs(bosses or {}) do
        if boss.id == "archimonde" then
            relevant = true
            break
        end
    end
    if not relevant then
        return component("Adaptive mechanic calibration", 92, "No selected boss currently requires learned protected-item timing. Archimonde Tears calibration is available when scoped to Mount Hyjal or Archimonde.", "tools.timers", scopeBoss and { encounterId = scopeBoss.id, raidId = scopeBoss.raidId } or (raidId and { raidId = raidId } or nil), false)
    end
    local profile = addon.GetMechanicCalibrationProfile and addon:GetMechanicCalibrationProfile("archimonde:air_burst:tears") or nil
    local confidence = tonumber(profile and profile.confidence) or 25
    local enabled = addon.GetSetting and addon:GetSetting("adaptiveMechanicCalibration") ~= false
    local score = enabled and math.max(55, confidence) or 45
    local detail = profile and ("Archimonde Tears " .. string.format("%.1fs", tonumber(profile.delay) or 0) .. " / confidence " .. tostring(confidence) .. "% / local " .. tostring(profile.localSamples or 0) .. " / peers " .. tostring(profile.peerSamples or 0) .. ".") or "No Archimonde Tears calibration profile yet."
    return component("Adaptive mechanic calibration", score, detail, "tools.timers", { encounterId = "archimonde", raidId = "mount_hyjal" }, score < 70)
end

local function roleAndLeaderComponent(addon)
    local role = addon.GetMainRole and addon:GetMainRole() or addon.mainRole or "auto"
    local stored = addon.GetSetting and addon:GetSetting("mainRole") or "auto"
    local sync = addon.GetSetting and addon:GetSetting("timerSync") ~= false
    local rolePacks = addon.GetSetting and addon:GetSetting("selfServiceRolePacks") ~= false
    local score = 100
    if not rolePacks then
        score = score - 35
    end
    if not sync then
        score = score - 30
    end
    if stored == "auto" then
        score = score - 8
    end
    return component("Self-service role and leader load", score, "Role " .. tostring(addon.GetRoleLabel and addon:GetRoleLabel(role) or role) .. " / stored " .. tostring(stored) .. " / self-role packs " .. (rolePacks and "on" or "off") .. " / distributed timer sync " .. (sync and "on" or "off") .. ".", "tools.rolepager", { role = role }, not rolePacks or not sync)
end

local function raidMemoryComponent(addon, raidId)
    local session = latestSession(addon)
    local size = #(session and session.playerOrder or {})
    local validRaid = session and session.raidId and addon.raids and addon.raids[session.raidId]
    local score = 55
    if session and size >= 10 and validRaid then
        score = 95
    elseif session and size >= 10 then
        score = 75
    elseif session then
        score = 58
    end
    return component("Raid history trust", score, session and ("Latest " .. tostring(session.raidName or session.instanceName or session.raidId or "session") .. " / " .. tostring(size) .. " player(s) / " .. (validRaid and "registered raid" or "raid identity needs review")) or "No recorded raid session yet.", "memory.sessions", raidId and { raidId = raidId } or nil, session ~= nil and (size < 10 or not validRaid))
end

local function apiCaveatComponent(addon, bosses)
    local caveats = 0
    local scopeBoss = #(bosses or {}) == 1 and bosses[1] or nil
    for _, boss in ipairs(bosses or {}) do
        local id = tostring(boss.id or "")
        if id == "archimonde" or id == "vashj" or id == "illidan" or id == "muru" then
            caveats = caveats + 1
        end
    end
    return component("WoW API limits made explicit", caveats > 0 and 88 or 96, tostring(caveats) .. " selected boss(es) have mechanics where TRC can warn and guide, but cannot automate protected item use or see every visual ground event perfectly.", "tools.timers", scopeBoss and { encounterId = scopeBoss.id, raidId = scopeBoss.raidId } or nil, false)
end

function Addon:GetProductPerfectionScore(raidQuery, encounterOrId)
    local bosses, raidId = selectedBosses(self, raidQuery, encounterOrId)
    local components = {
        bossTimerComponent(self, bosses, raidId),
        dataQualityComponent(self, bosses, raidId),
        runtimeComponent(self),
        savedDataComponent(self),
        lootComponent(self),
        recorderComponent(self, raidId, bosses),
        mechanicCalibrationComponent(self, bosses, raidId),
        roleAndLeaderComponent(self),
        raidMemoryComponent(self, raidId),
        apiCaveatComponent(self, bosses),
    }
    local total, blockers, reviews = 0, 0, 0
    for _, item in ipairs(components) do
        total = total + item.score
        if item.hardBlocker then
            blockers = blockers + 1
        elseif item.review then
            reviews = reviews + 1
        end
    end
    return {
        score = clampScore(total / math.max(1, #components)),
        blockers = blockers,
        reviews = reviews,
        components = components,
        bossCount = #bosses,
        raidId = raidId,
        checkedAt = now(),
    }
end

function Addon:GetProductPerfectionRows(raidQuery, encounterOrId, limit)
    local audit = self:GetProductPerfectionScore(raidQuery, encounterOrId)
    local rows = {
        routeRow(
            "Product perfection score: " .. tostring(audit.score) .. "%",
            tostring(audit.bossCount or 0) .. " boss(es) checked / " .. tostring(audit.blockers or 0) .. " blocker(s) / " .. tostring(audit.reviews or 0) .. " review row(s). This is the replacement-quality checklist, not a vanity score.",
            "tools.perfectux",
            audit.raidId and { raidId = audit.raidId } or nil,
            audit.score >= 90 and "expanded" or (audit.score >= 75 and "selected" or "danger")
        ),
    }
    table.sort(audit.components, function(left, right)
        if left.score == right.score then
            return tostring(left.label) < tostring(right.label)
        end
        return left.score < right.score
    end)
    for _, item in ipairs(audit.components or {}) do
        table.insert(rows, routeRow(
            tostring(item.label) .. " - " .. tostring(item.score) .. "%",
            tostring(item.detail),
            item.routeId,
            item.params,
            item.state
        ))
        if limit and #rows >= limit then
            return rows
        end
    end
    table.insert(rows, routeRow("Best next action", audit.blockers > 0 and "Open Fix First and work the first danger row before adding more features." or "Run route smoke and validate one real raid night to raise evidence confidence.", "tools.fixfirst", audit.raidId and { raidId = audit.raidId } or nil, audit.blockers > 0 and "danger" or "selected"))
    limit = limit or 40
    while #rows > limit do
        table.remove(rows)
    end
    return rows
end
