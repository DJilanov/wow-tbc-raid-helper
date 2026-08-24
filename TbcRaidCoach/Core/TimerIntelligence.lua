local ADDON_NAME, ns = ...
local Addon = TbcRaidCoach
local Utils = Addon.Utils

local CUSTOM_TIMER_LIMIT = 80
local CUSTOM_TIMER_HISTORY_LIMIT = 220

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

local function normalize(value)
    if Utils and Utils.NormalizeKey then
        return Utils.NormalizeKey(value)
    end
    value = tostring(value or ""):lower()
    value = value:gsub("[^a-z0-9]+", "_")
    value = value:gsub("^_+", ""):gsub("_+$", "")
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

local function formatSignedSeconds(seconds)
    seconds = tonumber(seconds)
    if not seconds then
        return "?"
    end
    local sign = seconds > 0 and "+" or ""
    return sign .. formatSeconds(seconds)
end

local function formatNumber(value)
    value = tonumber(value) or 0
    if value >= 1000000 then
        return string.format("%.1fm", value / 1000000)
    elseif value >= 1000 then
        return string.format("%.1fk", value / 1000)
    end
    return tostring(math.floor(value + 0.5))
end

local function clamp(value, minimum, maximum)
    value = tonumber(value) or 0
    if Utils and Utils.Clamp then
        return Utils.Clamp(value, minimum, maximum)
    end
    if value < minimum then
        return minimum
    elseif value > maximum then
        return maximum
    end
    return value
end

local function copyTimer(timer)
    local row = {}
    for key, value in pairs(timer or {}) do
        row[key] = value
    end
    return row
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

local function removeListValue(list, value)
    for index = #(list or {}), 1, -1 do
        if list[index] == value then
            table.remove(list, index)
        end
    end
end

local function capOrderedMap(map, order, limit)
    while #(order or {}) > limit do
        local key = table.remove(order)
        if key and map then
            map[key] = nil
        end
    end
end

local function ensureMemory(addon)
    addon.profile = addon.profile or {}
    addon.profile.raidMemory = addon.profile.raidMemory or {}
    local memory = addon.profile.raidMemory
    memory.customEncounterTimers = memory.customEncounterTimers or { definitions = {}, order = {}, history = {}, historyOrder = {} }
    memory.customEncounterTimers.definitions = memory.customEncounterTimers.definitions or {}
    memory.customEncounterTimers.order = memory.customEncounterTimers.order or {}
    memory.customEncounterTimers.history = memory.customEncounterTimers.history or {}
    memory.customEncounterTimers.historyOrder = memory.customEncounterTimers.historyOrder or {}
    memory.encounterTimerEvidence = memory.encounterTimerEvidence or { rows = {}, order = {} }
    memory.encounterTimerEvidence.rows = memory.encounterTimerEvidence.rows or {}
    memory.encounterTimerEvidence.order = memory.encounterTimerEvidence.order or {}
    memory.encounterTimerDrift = memory.encounterTimerDrift or { rows = {}, order = {}, stats = {}, statOrder = {} }
    memory.encounterTimerDrift.rows = memory.encounterTimerDrift.rows or {}
    memory.encounterTimerDrift.order = memory.encounterTimerDrift.order or {}
    memory.encounterTimerDrift.stats = memory.encounterTimerDrift.stats or {}
    memory.encounterTimerDrift.statOrder = memory.encounterTimerDrift.statOrder or {}
    return memory
end

local function ensureTimerAbilityOptions(addon, encounterId)
    addon.charDB = addon.charDB or {}
    addon.charDB.timerAbilityOptions = addon.charDB.timerAbilityOptions or {}
    if encounterId then
        addon.charDB.timerAbilityOptions[encounterId] = addon.charDB.timerAbilityOptions[encounterId] or {}
        return addon.charDB.timerAbilityOptions[encounterId]
    end
    return addon.charDB.timerAbilityOptions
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

local function abilityById(encounter, abilityId)
    if not encounter or not abilityId then
        return nil
    end
    for _, ability in ipairs(encounter.abilities or {}) do
        if tostring(ability.id or "") == tostring(abilityId or "") then
            return ability
        end
    end
    return nil
end

function Addon:GetTimerAbilityOptions(encounterId, abilityId)
    if not encounterId or not abilityId then
        return {}
    end
    local byEncounter = ensureTimerAbilityOptions(self, encounterId)
    byEncounter[abilityId] = byEncounter[abilityId] or {}
    return byEncounter[abilityId]
end

function Addon:SetTimerAbilityOption(encounterId, abilityId, key, value)
    if not encounterId or not abilityId or not key then
        return false
    end
    local options = self:GetTimerAbilityOptions(encounterId, abilityId)
    options[key] = value
    if self.RefreshEncounterTimerBars then
        self:RefreshEncounterTimerBars(self.GetEncounter and self:GetEncounter(encounterId) or nil)
    end
    return true
end

function Addon:IsEncounterTimerEnabled(encounterId, abilityId)
    if not encounterId or not abilityId then
        return true
    end
    local options = self:GetTimerAbilityOptions(encounterId, abilityId)
    return options.enabled ~= false
end

function Addon:IsEncounterTimerCountdownEnabled(encounterId, abilityId)
    if self.GetSetting and self:GetSetting("timerCountdownAlerts") == false then
        return false
    end
    if not encounterId or not abilityId then
        return true
    end
    local options = self:GetTimerAbilityOptions(encounterId, abilityId)
    return options.countdown ~= false
end

local function cleanTimerLabel(timer)
    local label = tostring(timer and timer.label or "Boss timer")
    label = label:gsub("^Learned:%s*", "")
    return label
end

function Addon:ShowEncounterTimerCountdown(timer, remaining, reason)
    if not timer or timer.countdown == false or self:GetSetting("timerCountdownAlerts") == false then
        return false
    end
    if timer.encounterId and self.IsEncounterAllowedForLiveSurface and not self:IsEncounterAllowedForLiveSurface(timer.encounterId) then
        return false
    end
    if self.IsEncounterTimerCountdownEnabled and not self:IsEncounterTimerCountdownEnabled(timer.encounterId, timer.abilityId) then
        return false
    end
    remaining = tonumber(remaining) or 0
    if remaining <= 0 then
        return false
    end
    local label = cleanTimerLabel(timer)
    local isFinalCue = reason == "final"
    local text = isFinalCue and ("Now: " .. label) or ("Soon: " .. label)
    local detail = isFinalCue and "Act now. Keep the timer bar in view." or (formatSeconds(remaining) .. " remaining. Watch the timer bar.")
    local priority = isFinalCue and (timer.priority or "timer") or "timer"
    if self.SubmitAlert then
        return self:SubmitAlert({
            id = "timer_cue:" .. tostring(timer.id or timer.specId or label) .. ":" .. tostring(reason or "soon"),
            encounterId = timer.encounterId,
            abilityId = timer.abilityId,
            mainText = text,
            detailText = detail,
            priority = priority,
            reason = "timer_countdown",
            duration = isFinalCue and 1.6 or 2.2,
            minimal = true,
            hideCountdown = true,
            hideProgress = true,
            suppressAutoSay = true,
        })
    end
    if self.PlayCoachSound then
        self:PlayCoachSound(timer.priority or "timer")
    end
    return true
end

local function assignmentMatchesAbility(assignment, ability)
    if not assignment or not ability then
        return false
    end
    if assignment.abilityId and tostring(assignment.abilityId) == tostring(ability.id) then
        return true
    end
    if ability.assignmentType and assignment.assignmentType == ability.assignmentType then
        return true
    end
    local text = normalize(
        tostring(assignment.encounterRole or "") .. " " ..
        tostring(assignment.position or "") .. " " ..
        tostring(assignment.customText or "") .. " " ..
        tostring(assignment.note or "")
    )
    if text == "" then
        return false
    end
    if text:find(normalize(ability.id), 1, true) then
        return true
    end
    if ability.name and text:find(normalize(ability.name), 1, true) then
        return true
    end
    if ability.assignmentType and text:find(normalize(ability.assignmentType), 1, true) then
        return true
    end
    for _, alias in ipairs(ability.testAliases or {}) do
        if text:find(normalize(alias), 1, true) then
            return true
        end
    end
    return false
end

local function abilityRequiresOwner(ability)
    return ability and (ability.assignmentType ~= nil or ability.priority == "assigned_due")
end

local function addUniqueOwner(owners, seen, playerName, source)
    playerName = shortName(playerName)
    if playerName == "" or seen[playerName] then
        return
    end
    seen[playerName] = true
    table.insert(owners, {
        name = playerName,
        source = source,
    })
end

local function buildDeathMap(addon)
    local dead = {}
    local pull = addon.pull
    for _, death in ipairs(pull and pull.deaths or {}) do
        local name = shortName(death.name)
        if name ~= "" then
            dead[name] = death
        end
    end
    return dead
end

local function timerOwners(addon, encounter, ability)
    local owners, seen = {}, {}
    local memory = ensureMemory(addon)
    if encounter and ability then
        local slotId = normalize("ability_" .. tostring(ability.id or ability.name))
        local matrix = memory.mechanicOwnership and memory.mechanicOwnership.matrices and memory.mechanicOwnership.matrices[encounter.id]
        local matrixSlot = matrix and matrix.slots and matrix.slots[slotId] or nil
        if matrixSlot then
            addUniqueOwner(owners, seen, matrixSlot.playerName, "owner matrix")
            addUniqueOwner(owners, seen, matrixSlot.backupName, "backup")
        end

        local board = memory.assignmentWhiteboard and memory.assignmentWhiteboard.boards and memory.assignmentWhiteboard.boards[encounter.id]
        local boardSlot = board and board.slots and board.slots[slotId] or nil
        if boardSlot then
            addUniqueOwner(owners, seen, boardSlot.playerName, "whiteboard")
        end

        local roster = addon.charDB and addon.charDB.rosterAssignments and addon.charDB.rosterAssignments[encounter.id] or nil
        for playerName, assignment in pairs(roster or {}) do
            if assignmentMatchesAbility(assignment, ability) then
                addUniqueOwner(owners, seen, playerName, "roster")
            end
        end
    end

    local dead = buildDeathMap(addon)
    local aliveOwners, deadOwners = {}, {}
    for _, owner in ipairs(owners) do
        if dead[owner.name] then
            table.insert(deadOwners, owner.name)
        else
            table.insert(aliveOwners, owner.name)
        end
    end

    local required = abilityRequiresOwner(ability)
    local label
    local state = "expanded"
    if required and #owners == 0 then
        label = "unassigned"
        state = "danger"
    elseif #owners == 0 then
        label = ability and (ability.priority == "personal_lethal" or ability.priority == "personal_danger") and "everyone" or "raid lead"
    elseif #aliveOwners == 0 then
        label = "dead owner"
        state = "danger"
    else
        label = table.concat(aliveOwners, ", ")
        if #deadOwners > 0 then
            label = label .. " / dead: " .. table.concat(deadOwners, ", ")
            state = "selected"
        end
    end

    return {
        required = required == true,
        owners = owners,
        aliveOwners = aliveOwners,
        deadOwners = deadOwners,
        label = label,
        state = state,
    }
end

local function roleRelevance(addon, encounter, ability, timer, context)
    context = context or {}
    local role = context.mainRole or (addon.GetMainRole and addon:GetMainRole()) or "ranged"
    local assigned = addon.IsAssignedToAbility and addon:IsAssignedToAbility(context, ability) or false
    local targetName = shortName(timer and timer.targetName)
    local playerName = shortName(context.playerName)
    local isTargeted = targetName ~= "" and playerName ~= "" and targetName == playerName
    local personal = ability and (ability.priority == "personal_lethal" or ability.priority == "personal_danger") or false
    local roleText = ability and ability.roleText and ability.roleText[role] or nil

    if isTargeted then
        return true, "targeted", "You are the timer target."
    elseif assigned then
        return true, "assigned", "Matches your saved boss assignment."
    elseif roleText then
        return true, tostring(addon.GetRoleLabel and addon:GetRoleLabel(role) or role), tostring(roleText)
    elseif personal then
        return true, "personal", "Personal survival mechanic."
    elseif ability and ability.priority == "assigned_due" then
        return true, "assignment", "Raid assignment mechanic."
    end
    return false, tostring(addon.GetRoleLabel and addon:GetRoleLabel(role) or role), "Lower priority for your current role."
end

local function timerAccuracy(timer, drift)
    local source = tostring(timer and timer.source or "TRC")
    local detail = tostring(timer and timer.detail or "")
    local lower = (source .. " " .. detail):lower()
    local samples = tonumber(drift and drift.count) or 0
    local avgAbs = tonumber(drift and drift.avgAbsDrift)
    local last = tonumber(drift and drift.lastDrift)
    if samples >= 2 and avgAbs then
        local driftText = "Local drift avg " .. formatSeconds(avgAbs) .. " across " .. tostring(samples) .. " sample(s)"
        if last then
            driftText = driftText .. "; last " .. formatSignedSeconds(last)
        end
        if avgAbs <= 2.5 then
            return "Exact", "Exact", "expanded", driftText .. "."
        elseif avgAbs <= 6 then
            return "Approx", "Approx", "selected", driftText .. ". Watch the bar, but expect a small live swing."
        end
        return "Variable", "Var", "danger", driftText .. ". Treat this as a planning window, not an exact cast."
    end

    if lower:find("variable", 1, true)
        or lower:find("wide", 1, true)
        or lower:find("random", 1, true)
        or lower:find("scan", 1, true) then
        return "Variable", "Var", "selected", "Boss-mod/source data marks this as variable or scan-based."
    elseif lower:find("midpoint", 1, true)
        or lower:find("approx", 1, true)
        or lower:find("window", 1, true)
        or lower:find("scaffold", 1, true)
        or lower:find("guide", 1, true) then
        return "Approx", "Approx", "selected", "Guide or midpoint timer; local pull evidence will tighten it."
    elseif lower:find("learned", 1, true) or lower:find("observed", 1, true) then
        local learnedSamples = tonumber(lower:match("samples%s+(%d+)")) or 1
        if learnedSamples >= 3 then
            return "Exact", "Exact", "expanded", "Learned from repeated local cadence samples."
        end
        return "Approx", "Approx", "selected", "Low-sample learned cadence; keep validating it."
    elseif lower:find("combat log", 1, true) or lower:find("officer", 1, true) or lower:find("custom", 1, true) then
        return "Exact", "Exact", "expanded", "Direct live timer source."
    elseif lower:find("bigwigs", 1, true) or lower:find("dbm", 1, true) then
        return "Exact", "Exact", "expanded", "Seeded from boss-mod timing and not marked variable."
    end

    return "Approx", "Approx", "muted", "No local drift samples yet."
end

local function timerConfidence(timer, drift)
    local source = tostring(timer and timer.source or "TRC")
    local score, detail = 58, "Guide fallback; not enough local evidence yet."
    local lower = source:lower()
    if lower:find("combat log", 1, true) then
        score = 96
        detail = "Exact combat-log aura/cast duration."
    elseif lower:find("officer", 1, true) or lower:find("custom", 1, true) then
        score = 85
        detail = "Officer-created live raid timer."
    elseif lower:find("bigwigs", 1, true) or lower:find("dbm", 1, true) then
        score = 82
        detail = "Imported from the installed boss-mod live feed."
    elseif lower:find("static", 1, true) then
        score = 80
        detail = "Native TRC timer spec; needs local pull evidence to become high confidence."
    elseif lower:find("learned", 1, true) or lower:find("observed", 1, true) then
        local samples = tonumber(tostring(timer.detail or ""):match("samples%s+(%d+)")) or 1
        score = samples >= 5 and 88 or (samples >= 2 and 76 or 66)
        detail = "Learned from local combat-log cadence; samples " .. tostring(samples) .. "."
    end
    if timer and timer.externalSource then
        score = math.min(94, score + 6)
        detail = detail .. " Also matched " .. tostring(timer.externalSource) .. "."
    end
    if drift and tonumber(drift.count) and tonumber(drift.count) >= 2 then
        local avgAbs = tonumber(drift.avgAbsDrift) or 0
        if avgAbs <= 2.5 then
            score = math.min(96, score + 8)
        elseif avgAbs <= 6 then
            score = math.max(68, math.min(score, 84))
        else
            score = math.min(score, 62)
        end
        detail = detail .. " Local drift avg " .. formatSeconds(avgAbs) .. " across " .. tostring(drift.count) .. " sample(s)."
    end

    local label = "low"
    local state = "muted"
    if score >= 88 then
        label = "high"
        state = "expanded"
    elseif score >= 72 then
        label = "medium"
        state = "selected"
    end
    return score, label, state, detail
end

local function sourceRank(timer)
    local source = tostring(timer and timer.source or ""):lower()
    if source:find("combat log", 1, true) then
        return 4
    elseif source:find("bigwigs", 1, true) or source:find("dbm", 1, true) then
        return 3
    elseif source:find("static", 1, true) then
        return 2
    elseif source:find("learned", 1, true) or source:find("observed", 1, true) then
        return 1
    end
    return 0
end

local function overlapLabels(addon, timer, timers)
    local labels = {}
    local score = 0
    local remaining = tonumber(timer and timer.remaining) or 9999
    for _, other in ipairs(timers or {}) do
        if other.id ~= timer.id then
            local otherRemaining = tonumber(other.remaining) or 9999
            local delta = math.abs(otherRemaining - remaining)
            if delta <= 8 then
                table.insert(labels, tostring(other.label or "timer") .. " +" .. formatSeconds(delta))
                score = score + math.min(20, math.floor((addon.GetAlertPriority and addon:GetAlertPriority(other.priority) or 20) / 5))
            end
        end
    end
    return labels, math.min(score, 28)
end

local function timerRisk(addon, timer, timers, ability, owners, roleRelevant, context)
    local priority = addon.GetAlertPriority and addon:GetAlertPriority(timer.priority) or tonumber(timer.priority) or 20
    local remaining = tonumber(timer.remaining) or 9999
    local score = math.floor(priority / 2.25)
    local reasons = {}

    if remaining <= 3 then
        score = score + 30
        table.insert(reasons, "immediate")
    elseif remaining <= 8 then
        score = score + 23
        table.insert(reasons, "soon")
    elseif remaining <= 15 then
        score = score + 15
        table.insert(reasons, "near")
    elseif remaining <= 30 then
        score = score + 7
    end

    local overlaps, overlapScore = overlapLabels(addon, timer, timers)
    if overlapScore > 0 then
        score = score + overlapScore
        table.insert(reasons, "overlaps " .. table.concat(overlaps, ", "))
    end

    if owners and owners.required and #(owners.owners or {}) == 0 then
        score = score + 22
        table.insert(reasons, "missing owner")
    elseif owners and #(owners.deadOwners or {}) > 0 then
        score = score + 18
        table.insert(reasons, "dead owner " .. table.concat(owners.deadOwners, ", "))
    end

    if roleRelevant then
        score = score + 10
    end

    if context and tonumber(context.healthPercent) and context.healthPercent < 45 then
        score = score + 10
        table.insert(reasons, "low player health")
    end

    local pull = addon.pull or {}
    if ability and (ability.priority == "personal_lethal" or ability.priority == "assigned_due") and #(pull.deaths or {}) > 0 then
        score = score + 5
        table.insert(reasons, "pull already has deaths")
    end

    score = clamp(score, 0, 100)
    local state = score >= 75 and "danger" or (score >= 50 and "selected" or (score >= 25 and "expanded" or "muted"))
    local label = score >= 75 and "critical" or (score >= 50 and "high" or (score >= 25 and "watch" or "low"))
    if #reasons == 0 then
        table.insert(reasons, "normal timer pressure")
    end
    return score, label, state, table.concat(reasons, " / "), overlaps
end

local function noiseDecision(addon, timer, riskScore, roleRelevant, owners)
    if addon.GetSetting and addon:GetSetting("timerNoiseBudget") == false then
        return "show", "noise budget off"
    end
    local remaining = tonumber(timer and timer.remaining) or 999
    local priority = addon.GetAlertPriority and addon:GetAlertPriority(timer.priority) or 20
    local isLeader = Utils and Utils.IsLeaderOrAssistant and Utils.IsLeaderOrAssistant() or false
    if riskScore >= 65 or roleRelevant or remaining <= 12 or priority >= 90 then
        return "show", "shown"
    end
    if owners and owners.required and #(owners.owners or {}) == 0 then
        return "show", "owner missing"
    end
    if isLeader and riskScore >= 35 then
        return "lead", "lead-only"
    end
    if priority <= 40 and remaining > 45 then
        return "hidden", "quiet low-risk"
    end
    return "quiet", "muted"
end

local function timedAbilityCandidate(ability)
    if not ability then
        return false
    end
    if ability.timing or ability.cooldown or ability.frequency then
        return true
    end
    return ability.priority == "personal_lethal" or ability.priority == "personal_danger" or ability.priority == "assigned_due" or ability.priority == "role_warning"
end

local function staticCoverage(addon, encounter)
    local specs = addon.GetEncounterTimerSpecs and addon:GetEncounterTimerSpecs(encounter, { includeGenerated = false }) or {}
    local generated = addon.GetGeneratedEncounterTimerSpecs and addon:GetGeneratedEncounterTimerSpecs(encounter) or {}
    local byAbility, byGeneratedAbility, nativeCount, generatedCount, hiddenCount = {}, {}, 0, 0, 0
    for _, spec in ipairs(specs or {}) do
        if spec.hidden then
            hiddenCount = hiddenCount + 1
        else
            nativeCount = nativeCount + 1
            if spec.abilityId then
                byAbility[tostring(spec.abilityId)] = true
            end
        end
    end
    for _, spec in ipairs(generated or {}) do
        if not spec.hidden then
            generatedCount = generatedCount + 1
            if spec.abilityId then
                byGeneratedAbility[tostring(spec.abilityId)] = true
            end
        end
    end

    local expected, covered, generatedCovered, missing = 0, 0, 0, {}
    for _, ability in ipairs(encounter and encounter.abilities or {}) do
        if timedAbilityCandidate(ability) then
            expected = expected + 1
            if byAbility[tostring(ability.id)] then
                covered = covered + 1
            elseif byGeneratedAbility[tostring(ability.id)] then
                generatedCovered = generatedCovered + 1
            else
                table.insert(missing, ability)
            end
        end
    end
    return {
        specs = specs,
        nativeCount = nativeCount,
        generatedCount = generatedCount,
        hiddenCount = hiddenCount,
        expected = expected,
        covered = covered,
        generatedCovered = generatedCovered,
        missing = missing,
    }
end

local function enrichTimer(addon, encounter, timer, timers, context)
    local row = copyTimer(timer)
    local ability = abilityById(encounter, timer.abilityId)
    local owners = timerOwners(addon, encounter, ability)
    local roleRelevant, roleLabel, roleDetail = roleRelevance(addon, encounter, ability, timer, context)
    local drift = ability and addon.GetEncounterTimerDriftSummary and addon:GetEncounterTimerDriftSummary(encounter, ability.id) or nil
    local accuracyLabel, accuracyShort, accuracyState, accuracyDetail = timerAccuracy(timer, drift)
    local confidenceScore, confidenceLabel, confidenceState, confidenceDetail = timerConfidence(timer, drift)
    local riskScore, riskLabel, riskState, riskDetail, overlaps = timerRisk(addon, timer, timers, ability, owners, roleRelevant, context)
    local noiseAction, noiseLabel = noiseDecision(addon, timer, riskScore, roleRelevant, owners)

    row.ability = ability
    row.drift = drift
    row.accuracyLabel = accuracyLabel
    row.accuracyShort = accuracyShort
    row.accuracyState = accuracyState
    row.accuracyDetail = accuracyDetail
    row.ownerInfo = owners
    row.ownerLabel = owners.label
    row.ownerState = owners.state
    row.roleRelevant = roleRelevant
    row.roleLabel = roleLabel
    row.roleDetail = roleDetail
    row.confidenceScore = confidenceScore
    row.confidenceLabel = confidenceLabel
    row.confidenceState = confidenceState
    row.confidenceDetail = confidenceDetail
    row.riskScore = riskScore
    row.riskLabel = riskLabel
    row.riskState = riskState
    row.riskDetail = riskDetail
    row.overlapLabels = overlaps
    row.noiseAction = noiseAction
    row.noiseLabel = noiseLabel
    row.sourceRank = sourceRank(timer)
    return row
end

function Addon:GetEnrichedEncounterTimers(encounterOrId, limit, options)
    local encounter = resolveEncounter(self, encounterOrId)
    if not encounter or not self.GetActiveEncounterTimers then
        return {}
    end
    local baseLimit = math.max(limit or 20, 32)
    local timers = self:GetActiveEncounterTimers(encounter, baseLimit, options)
    local context = self.BuildPlayerContext and self:BuildPlayerContext(encounter) or {}
    local rows = {}
    for _, timer in ipairs(timers or {}) do
        local row = enrichTimer(self, encounter, timer, timers, context)
        if not options or options.includeHidden ~= false or row.noiseAction ~= "hidden" then
            table.insert(rows, row)
        end
    end
    table.sort(rows, function(left, right)
        if (left.remaining or 99999) == (right.remaining or 99999) then
            return (left.riskScore or 0) > (right.riskScore or 0)
        end
        return (left.remaining or 99999) < (right.remaining or 99999)
    end)
    limit = limit or 20
    while #rows > limit do
        table.remove(rows)
    end
    return rows
end

function Addon:GetTimerCoverageSummary(encounterOrId)
    local encounter = resolveEncounter(self, encounterOrId)
    if not encounter then
        return nil
    end
    local coverage = staticCoverage(self, encounter)
    local status = self.GetBossModIntegrationStatus and self:GetBossModIntegrationStatus() or { available = false, timerCount = 0 }
    local learned = self.GetActiveObservedAbilityTimers and #(self:GetActiveObservedAbilityTimers(encounter, 20) or {}) or 0
    local score = 20
    if coverage.expected > 0 then
        score = score + math.floor((coverage.covered / coverage.expected) * 45)
        score = score + math.floor((coverage.generatedCovered / coverage.expected) * 24)
    elseif coverage.nativeCount > 0 then
        score = score + 35
    elseif coverage.generatedCount > 0 then
        score = score + 20
    end
    if status.available then
        score = score + 12
    end
    if learned > 0 then
        score = score + math.min(15, learned * 3)
    end
    score = clamp(score, 0, 100)
    return {
        encounter = encounter,
        nativeCount = coverage.nativeCount,
        generatedCount = coverage.generatedCount,
        hiddenCount = coverage.hiddenCount,
        expected = coverage.expected,
        covered = coverage.covered,
        generatedCovered = coverage.generatedCovered,
        missing = coverage.missing,
        bossModAvailable = status.available,
        bossModTimers = status.timerCount or 0,
        learned = learned,
        score = score,
        state = score >= 80 and "expanded" or (score >= 55 and "selected" or "danger"),
    }
end

function Addon:GetTimerCoverageRows(encounterOrId, limit)
    local summary = self:GetTimerCoverageSummary(encounterOrId)
    if not summary then
        return { routeRow("No boss selected", "Open a boss to audit native timer coverage.", "raids.home", nil, "muted") }
    end
    local rows = {
        routeRow(
            "Native timer coverage",
            tostring(summary.nativeCount) .. " exact bars / " .. tostring(summary.generatedCount or 0) .. " scaffold bars / exact " .. tostring(summary.covered) .. " + scaffold " .. tostring(summary.generatedCovered or 0) .. " of " .. tostring(summary.expected) .. " timed mechanics / score " .. tostring(summary.score) .. ".",
            "tools.timeraudit",
            { encounterId = summary.encounter.id },
            summary.state
        ),
        routeRow(
            "Live timer sources",
            (summary.bossModAvailable and "DBM/BigWigs import available" or "No live boss-mod import detected") .. " / learned active timers " .. tostring(summary.learned) .. ".",
            "tools.timers",
            { encounterId = summary.encounter.id },
            summary.bossModAvailable and "expanded" or "selected"
        ),
    }
    for _, ability in ipairs(summary.missing or {}) do
        table.insert(rows, routeRow(
            "Missing native timer: " .. tostring(ability.name or ability.id),
            tostring(ability.timing or ability.cooldown or ability.frequency or ability.normalText or ability.impact or "Needs a seeded timing profile or observed cadence."),
            "tools.timeraudit",
            { encounterId = summary.encounter.id },
            "danger"
        ))
        if limit and #rows >= limit then
            return rows
        end
    end
    limit = limit or 40
    while #rows > limit do
        table.remove(rows)
    end
    return rows
end

function Addon:GetTimerOverlapRows(encounterOrId, limit)
    local encounter = resolveEncounter(self, encounterOrId)
    if not encounter then
        return {}
    end
    local rows = {}
    for _, timer in ipairs(self:GetEnrichedEncounterTimers(encounter, 20, { includeHidden = true }) or {}) do
        if timer.overlapLabels and #timer.overlapLabels > 0 then
            table.insert(rows, routeRow(
                "Overlap: " .. formatSeconds(timer.remaining) .. " - " .. tostring(timer.label or "Timer"),
                table.concat(timer.overlapLabels, ", ") .. " / risk " .. tostring(timer.riskScore or 0) .. " / owner " .. tostring(timer.ownerLabel or "raid lead"),
                "tools.timers",
                { encounterId = encounter.id },
                timer.riskState
            ))
        end
    end
    if #rows == 0 then
        table.insert(rows, routeRow("No timer overlaps", "No active high-risk timer stack detected right now.", "tools.timers", { encounterId = encounter.id }, "expanded"))
    end
    limit = limit or 12
    while #rows > limit do
        table.remove(rows)
    end
    return rows
end

function Addon:GetRoleTimerRows(encounterOrId, limit)
    local encounter = resolveEncounter(self, encounterOrId)
    if not encounter then
        return {}
    end
    local rows = {}
    for _, timer in ipairs(self:GetEnrichedEncounterTimers(encounter, 24, { includeHidden = false }) or {}) do
        if timer.roleRelevant or (timer.riskScore or 0) >= 50 then
            table.insert(rows, routeRow(
                formatSeconds(timer.remaining) .. " - " .. tostring(timer.label or "Timer"),
                tostring(timer.roleLabel or "role") .. " / " .. tostring(timer.roleDetail or "") .. " / confidence " .. tostring(timer.confidenceScore or 0) .. "% / owner " .. tostring(timer.ownerLabel or "raid lead"),
                "tools.timers",
                { encounterId = encounter.id },
                timer.riskState or timer.confidenceState
            ))
        end
    end
    if #rows == 0 then
        table.insert(rows, routeRow("No role-critical timer", "Only low-noise background timers are active for your current role.", "tools.timers", { encounterId = encounter.id }, "muted"))
    end
    limit = limit or 12
    while #rows > limit do
        table.remove(rows)
    end
    return rows
end

function Addon:GetTimerAbilityOptionRows(encounterOrId, limit)
    local encounter = resolveEncounter(self, encounterOrId)
    if not encounter then
        return {}
    end
    local rows = {
        routeRow(
            "Per-ability timer controls",
            "Use /coach timeroption " .. tostring(encounter.aliases and encounter.aliases[1] or encounter.id) .. " <ability> <on|off|countdownon|countdownoff> to tune noisy bars.",
            "tools.timers",
            { encounterId = encounter.id },
            "selected"
        ),
    }
    local specs = self.GetEncounterTimerSpecs and self:GetEncounterTimerSpecs(encounter) or {}
    local timed = {}
    for _, spec in ipairs(specs or {}) do
        if spec.abilityId then
            timed[tostring(spec.abilityId)] = spec
        end
    end
    for _, ability in ipairs(encounter.abilities or {}) do
        if timedAbilityCandidate(ability) then
            local options = self:GetTimerAbilityOptions(encounter.id, ability.id)
            local enabled = options.enabled ~= false
            local countdown = options.countdown ~= false
            local spec = timed[tostring(ability.id)]
            table.insert(rows, routeRow(
                tostring(ability.name or ability.id),
                (enabled and "bar on" or "bar off") .. " / " .. (countdown and "countdown on" or "countdown off") .. " / " .. tostring(spec and spec.source or "guide only"),
                "tools.timers",
                { encounterId = encounter.id },
                enabled and (countdown and "expanded" or "selected") or "muted"
            ))
            if limit and #rows >= limit then
                return rows
            end
        end
    end
    limit = limit or 30
    while #rows > limit do
        table.remove(rows)
    end
    return rows
end

function Addon:GetRaidLeadCommandTimerRows(encounterOrId, limit)
    local encounter = resolveEncounter(self, encounterOrId)
    if not encounter then
        return {}
    end
    local timers = self:GetEnrichedEncounterTimers(encounter, 30, { includeHidden = true }) or {}
    table.sort(timers, function(left, right)
        if (left.riskScore or 0) == (right.riskScore or 0) then
            return (left.remaining or 99999) < (right.remaining or 99999)
        end
        return (left.riskScore or 0) > (right.riskScore or 0)
    end)
    local rows = {}
    for _, timer in ipairs(timers) do
        if (timer.riskScore or 0) >= 35 or timer.ownerState == "danger" or timer.noiseAction == "lead" then
            table.insert(rows, routeRow(
                "Call: " .. tostring(timer.label or "Timer") .. " in " .. formatSeconds(timer.remaining),
                "risk " .. tostring(timer.riskScore or 0) .. " / " .. tostring(timer.riskDetail or "") .. " / owner " .. tostring(timer.ownerLabel or "raid lead") .. " / " .. tostring(timer.noiseLabel or "shown"),
                "tools.timers",
                { encounterId = encounter.id },
                timer.riskState
            ))
        end
    end
    if #rows == 0 then
        table.insert(rows, routeRow("No command timer", "No active timer requires a raid-lead call right now.", "tools.timers", { encounterId = encounter.id }, "expanded"))
    end
    limit = limit or 12
    while #rows > limit do
        table.remove(rows)
    end
    return rows
end

function Addon:GetTimerPushTimingAdviceRows(encounterOrId, limit)
    local encounter = resolveEncounter(self, encounterOrId)
    if not encounter then
        return {}
    end
    local pull = self.pull or {}
    local analytics = pull.analytics or {}
    local elapsed = self.GetFightElapsed and self:GetFightElapsed() or nil
    if not elapsed or elapsed <= 0 then
        elapsed = pull.startedAt and math.max(1, currentTime() - pull.startedAt) or 0
    end
    local dps = elapsed > 0 and ((analytics.raidDamageToBoss and tonumber(analytics.raidDamageToBoss.total) or 0) / elapsed) or 0
    local hps = elapsed > 0 and ((analytics.raidHealing and tonumber(analytics.raidHealing.total) or 0) / elapsed) or 0
    local rows = {
        routeRow(
            "Push timing",
            "Raid DPS " .. formatNumber(dps) .. "/s / HPS " .. formatNumber(hps) .. "/s / avoid pushing into a critical timer stack.",
            "tools.timers",
            { encounterId = encounter.id },
            dps > 0 and "selected" or "muted"
        ),
    }
    local added = 0
    for _, timer in ipairs(self:GetEnrichedEncounterTimers(encounter, 12, { includeHidden = true }) or {}) do
        if (timer.riskScore or 0) >= 60 and (tonumber(timer.remaining) or 999) <= 25 then
            table.insert(rows, routeRow(
                "Hold before " .. tostring(timer.label or "timer"),
                "Critical in " .. formatSeconds(timer.remaining) .. " / wait for call, cooldown, or movement reset before a phase push.",
                "tools.timers",
                { encounterId = encounter.id },
                "danger"
            ))
            added = added + 1
        end
    end
    if added == 0 then
        table.insert(rows, routeRow("No hold window", "No active critical timer stack suggests holding damage right now.", "tools.timers", { encounterId = encounter.id }, "expanded"))
    end
    limit = limit or 10
    while #rows > limit do
        table.remove(rows)
    end
    return rows
end

function Addon:GetTimerNoiseBudgetRows(encounterOrId, limit)
    local encounter = resolveEncounter(self, encounterOrId)
    if not encounter then
        return {}
    end
    local counts = { show = 0, lead = 0, quiet = 0, hidden = 0 }
    local rows = {
        routeRow(
            "Timer noise budget",
            (self:GetSetting("timerNoiseBudget") == false and "OFF" or "ON") .. " / low-risk background bars can be muted while critical and role timers stay visible.",
            "tools.settings",
            nil,
            self:GetSetting("timerNoiseBudget") == false and "muted" or "selected"
        ),
    }
    for _, timer in ipairs(self:GetEnrichedEncounterTimers(encounter, 32, { includeHidden = true }) or {}) do
        counts[timer.noiseAction or "show"] = (counts[timer.noiseAction or "show"] or 0) + 1
    end
    table.insert(rows, routeRow(
        "Noise split",
        "shown " .. tostring(counts.show or 0) .. " / lead " .. tostring(counts.lead or 0) .. " / quiet " .. tostring(counts.quiet or 0) .. " / hidden " .. tostring(counts.hidden or 0) .. ".",
        "tools.timers",
        { encounterId = encounter.id },
        (counts.hidden or 0) > 0 and "expanded" or "muted"
    ))
    limit = limit or 8
    while #rows > limit do
        table.remove(rows)
    end
    return rows
end

function Addon:GetTimerAccuracyDashboardRows(encounterOrId, limit)
    local encounter = resolveEncounter(self, encounterOrId)
    if not encounter then
        return {}
    end
    local memory = ensureMemory(self)
    local summary = self:GetTimerCoverageSummary(encounter)
    local evidence, bySource, byKind = 0, {}, {}
    local driftSamples, driftTotalAbs, worstDrift, worstLabel = 0, 0, 0, nil
    for _, key in ipairs(memory.encounterTimerEvidence.order or {}) do
        local row = memory.encounterTimerEvidence.rows and memory.encounterTimerEvidence.rows[key]
        if row and row.encounterId == encounter.id then
            evidence = evidence + 1
            bySource[row.source or "TRC"] = (bySource[row.source or "TRC"] or 0) + 1
            byKind[row.kind or "timer"] = (byKind[row.kind or "timer"] or 0) + 1
        end
    end
    for _, stat in pairs(memory.encounterTimerDrift.stats or {}) do
        if stat and stat.encounterId == encounter.id then
            local count = tonumber(stat.count) or 0
            local avgAbs = tonumber(stat.avgAbsDrift) or 0
            driftSamples = driftSamples + count
            driftTotalAbs = driftTotalAbs + (avgAbs * count)
            if avgAbs > worstDrift then
                worstDrift = avgAbs
                worstLabel = stat.abilityName or stat.lastLabel
            end
        end
    end
    local rows = {
        routeRow(
            "Timer accuracy dashboard",
            "coverage " .. tostring(summary and summary.score or 0) .. "% / local evidence rows " .. tostring(evidence) .. " / drift samples " .. tostring(driftSamples) .. " / native specs " .. tostring(summary and summary.nativeCount or 0) .. ".",
            "tools.timeraudit",
            { encounterId = encounter.id },
            summary and summary.state or "muted"
        ),
    }
    if driftSamples > 0 then
        local avgDrift = driftTotalAbs / math.max(1, driftSamples)
        table.insert(rows, routeRow(
            "Observed timer drift",
            "avg " .. formatSeconds(avgDrift) .. " / worst " .. tostring(worstLabel or "timer") .. " avg " .. formatSeconds(worstDrift) .. ".",
            "tools.timercalibration",
            { encounterId = encounter.id, raidId = encounter.raidId },
            avgDrift > 6 and "danger" or (avgDrift > 2.5 and "selected" or "expanded")
        ))
    end
    for source, count in pairs(bySource) do
        table.insert(rows, routeRow("Source: " .. tostring(source), tostring(count) .. " local timer evidence row(s).", "tools.timers", { encounterId = encounter.id }, source == "TRC static" and "selected" or "expanded"))
    end
    for kind, count in pairs(byKind) do
        table.insert(rows, routeRow("Timer events: " .. tostring(kind), tostring(count) .. " recorded event(s).", "tools.timelinebar", { encounterId = encounter.id }, "expanded"))
    end
    if #rows == 1 then
        table.insert(rows, routeRow("No local timer evidence", "Pull this boss with live recorder/timer bars enabled so TRC can calibrate confidence.", "tools.timers", { encounterId = encounter.id }, "danger"))
    end
    limit = limit or 18
    while #rows > limit do
        table.remove(rows)
    end
    return rows
end

function Addon:GetBossModReplacementRows(encounterOrId, limit)
    local encounter = resolveEncounter(self, encounterOrId)
    local summary = encounter and self:GetTimerCoverageSummary(encounter) or nil
    local rows = {
        routeRow(
            "Boss-mod replacement mode",
            "Timer bars " .. (self:GetSetting("showEncounterTimerBars") == false and "off" or "on") .. " / sync " .. (self:GetSetting("timerSync") == false and "off" or "on") .. " / countdowns " .. (self:GetSetting("timerCountdownAlerts") == false and "off" or "on") .. " / pull-break " .. (self:GetSetting("showPullBreakTimers") == false and "off" or "on") .. ".",
            "tools.timers",
            encounter and { encounterId = encounter.id } or nil,
            self:GetSetting("showEncounterTimerBars") == false and "danger" or "selected"
        ),
    }
    if encounter and summary then
        table.insert(rows, routeRow(
            "Coverage truth",
            tostring(summary.nativeCount or 0) .. " exact native bar(s), " .. tostring(summary.generatedCount or 0) .. " scaffold bar(s), " .. tostring(summary.learned or 0) .. " learned active timer(s), " .. (summary.bossModAvailable and "external feed available" or "no external feed") .. ".",
            "tools.timeraudit",
            { encounterId = encounter.id },
            summary.state
        ))
        table.insert(rows, routeRow(
            "Late reload recovery",
            "On login, zone change, and roster change TRC asks trusted raid lead/assistant users for active bars.",
            "tools.timers",
            { encounterId = encounter.id },
            self:GetSetting("timerSync") == false and "muted" or "expanded"
        ))
        table.insert(rows, routeRow(
            "Control surface",
            "/coach pulltimer 10, /coach break 5, /coach raidtimer 20 <label>, and /coach timeroption <ability> off are available for raid leads.",
            "tools.timers",
            { encounterId = encounter.id },
            "selected"
        ))
    else
        table.insert(rows, routeRow("No boss context", "Open or target a boss to score replacement coverage.", "raids.home", nil, "muted"))
    end
    limit = limit or 8
    while #rows > limit do
        table.remove(rows)
    end
    return rows
end

function Addon:GetTimerReplayRows(encounterOrId, limit)
    local encounter = resolveEncounter(self, encounterOrId)
    if not encounter then
        return {}
    end
    local pull = self.pull or {}
    local analytics = pull.analytics or {}
    local rows = {
        routeRow("Current pull replay", tostring(#(pull.deaths or {})) .. " death(s) / " .. tostring(analytics.bossCasts and analytics.bossCasts.total or 0) .. " boss cast(s) / replay uses your local combat-log evidence.", "tools.pullreplay", { encounterId = encounter.id }, #(pull.deaths or {}) > 0 and "danger" or "selected"),
    }
    for _, death in ipairs(pull.deaths or {}) do
        local at = pull.startedAt and ((tonumber(death.time) or currentTime()) - pull.startedAt) or nil
        local alert = death.lastAlert and death.lastAlert.text or "No active TRC alert captured"
        table.insert(rows, routeRow("Death: " .. tostring(shortName(death.name)), (at and ("+" .. formatSeconds(at) .. " / ") or "") .. tostring(alert), "tools.wipecauses", { encounterId = encounter.id }, "danger"))
    end
    local bossCasts = analytics.bossCasts and analytics.bossCasts.rows or {}
    for index = #bossCasts, 1, -1 do
        local cast = bossCasts[index]
        local at = pull.startedAt and ((tonumber(cast.at) or currentTime()) - pull.startedAt) or nil
        table.insert(rows, routeRow("Boss cast: " .. tostring(cast.spellName or cast.extraSpellName or "Unknown"), (at and ("+" .. formatSeconds(at) .. " / ") or "") .. tostring(cast.sourceName or encounter.name), "tools.pullreplay", { encounterId = encounter.id }, "expanded"))
        if limit and #rows >= limit then
            return rows
        end
    end
    limit = limit or 18
    while #rows > limit do
        table.remove(rows)
    end
    return rows
end

function Addon:CreateCustomEncounterTimer(encounterOrId, seconds, label, options)
    local encounter = resolveEncounter(self, encounterOrId)
    seconds = tonumber(seconds)
    label = Utils and Utils.Trim and Utils.Trim(label or "") or tostring(label or "")
    if not encounter or not seconds or seconds <= 0 then
        return nil, "Select an active boss and provide timer seconds."
    end
    if label == "" then
        label = "Officer timer"
    end
    local memory = ensureMemory(self)
    local key = tostring(encounter.id) .. ":" .. tostring(serverTime()) .. ":" .. tostring(math.floor(currentTime() * 1000))
    local record = {
        key = key,
        encounterId = encounter.id,
        encounterName = encounter.name,
        raidId = encounter.raidId,
        label = label,
        duration = seconds,
        createdAt = serverTime(),
        createdBy = UnitName and UnitName("player") or "Player",
        source = options and options.source or "Officer",
    }
    memory.customEncounterTimers.definitions[key] = record
    removeListValue(memory.customEncounterTimers.order, key)
    table.insert(memory.customEncounterTimers.order, 1, key)
    capOrderedMap(memory.customEncounterTimers.definitions, memory.customEncounterTimers.order, CUSTOM_TIMER_LIMIT)
    memory.customEncounterTimers.history[key] = record
    removeListValue(memory.customEncounterTimers.historyOrder, key)
    table.insert(memory.customEncounterTimers.historyOrder, 1, key)
    capOrderedMap(memory.customEncounterTimers.history, memory.customEncounterTimers.historyOrder, CUSTOM_TIMER_HISTORY_LIMIT)

    local timer = self.StartEncounterTimer and self:StartEncounterTimer(encounter, {
        id = "officer:" .. key,
        label = label,
        icon = options and options.icon or "Interface\\Icons\\INV_Misc_Note_01",
        duration = seconds,
        priority = options and options.priority or "assigned_due",
        emphasizeAt = math.min(12, math.max(5, seconds / 4)),
        soonAt = math.min(8, math.max(3, seconds / 5)),
        source = options and options.source or "Officer",
        kind = "custom",
    }, {
        kind = "external",
        reason = "officer custom timer",
    }, {
        duration = seconds,
        source = options and options.source or "Officer",
        label = label,
    }) or nil
    return timer, nil
end

function Addon:StartPullCountdown(seconds, encounterOrId)
    seconds = tonumber(seconds) or 10
    local encounter = resolveEncounter(self, encounterOrId) or (self.selectedEncounterId and self:GetEncounter(self.selectedEncounterId) or nil)
    if not encounter then
        return false, "Select or target a boss before starting a pull timer."
    end
    if self:GetSetting("showPullBreakTimers") == false then
        return false, "Pull/break timers are disabled in Settings."
    end
    local timer, errorMessage = self:CreateCustomEncounterTimer(encounter, seconds, "Pull", {
        source = "Pull",
        priority = "timer",
        icon = "Interface\\Icons\\Ability_Hunter_SniperShot",
    })
    if timer and self.RecordPullDisciplineEvent then
        self:RecordPullDisciplineEvent("pull_timer", encounter)
    end
    return timer ~= nil, errorMessage or ("Pull timer started for " .. tostring(encounter.name) .. " in " .. tostring(seconds) .. "s.")
end

function Addon:StartBreakCountdown(minutes, note, encounterOrId)
    minutes = tonumber(minutes) or 5
    local encounter = resolveEncounter(self, encounterOrId) or (self.selectedEncounterId and self:GetEncounter(self.selectedEncounterId) or nil)
    if not encounter then
        return false, "Select or target a boss before starting a visible break timer."
    end
    if self:GetSetting("showPullBreakTimers") == false then
        return false, "Pull/break timers are disabled in Settings."
    end
    local label = "Break"
    note = Utils and Utils.Trim and Utils.Trim(note or "") or tostring(note or "")
    if note ~= "" then
        label = "Break: " .. note
    end
    local timer, errorMessage = self:CreateCustomEncounterTimer(encounter, minutes * 60, label, {
        source = "Break",
        priority = "timer",
        icon = "Interface\\Icons\\INV_Misc_PocketWatch_01",
    })
    if timer and self.StartBreakTimer then
        self:StartBreakTimer(note)
    end
    return timer ~= nil, errorMessage or ("Break timer started for " .. tostring(minutes) .. "m.")
end

function Addon:GetCustomEncounterTimerRows(encounterOrId, limit)
    local encounter = resolveEncounter(self, encounterOrId)
    local memory = ensureMemory(self)
    local rows = {}
    for _, key in ipairs(memory.customEncounterTimers.order or {}) do
        local record = memory.customEncounterTimers.definitions[key]
        if record and (not encounter or record.encounterId == encounter.id) then
            table.insert(rows, routeRow(
                "Officer timer: " .. tostring(record.label),
                formatSeconds(record.duration) .. " / " .. tostring(record.encounterName or record.encounterId) .. " / created by " .. tostring(record.createdBy or "unknown"),
                "tools.timers",
                record.encounterId and { encounterId = record.encounterId } or nil,
                "selected"
            ))
            if limit and #rows >= limit then
                return rows
            end
        end
    end
    if #rows == 0 then
        table.insert(rows, routeRow("No officer timers", "Use /coach raidtimer <seconds> <label> during a boss to create one.", "tools.timers", encounter and { encounterId = encounter.id } or nil, "muted"))
    end
    limit = limit or 12
    while #rows > limit do
        table.remove(rows)
    end
    return rows
end
