local ADDON_NAME, ns = ...
local Addon = TbcRaidCoach
local Utils = Addon.Utils

local function now()
    if GetServerTime then
        return GetServerTime()
    end
    return math.floor(GetTime and GetTime() or 0)
end

local function currentTime()
    return GetTime and GetTime() or now()
end

local function profilerNowMs()
    if debugprofilestop then
        return debugprofilestop()
    end
    return currentTime() * 1000
end

local function formatDate(timestamp)
    timestamp = tonumber(timestamp)
    if not timestamp then
        return "unknown"
    end
    if date then
        return date("%Y-%m-%d %H:%M", timestamp)
    end
    return tostring(timestamp)
end

local function formatDuration(seconds)
    seconds = tonumber(seconds)
    if not seconds then
        return "unknown"
    end
    seconds = math.max(0, math.floor(seconds + 0.5))
    local minutes = math.floor(seconds / 60)
    local secs = seconds % 60
    if minutes >= 60 then
        return tostring(math.floor(minutes / 60)) .. "h " .. tostring(minutes % 60) .. "m"
    elseif minutes > 0 then
        return tostring(minutes) .. "m " .. tostring(secs) .. "s"
    end
    return tostring(secs) .. "s"
end

local function formatSignedDuration(seconds)
    seconds = tonumber(seconds)
    if not seconds then
        return "unknown"
    end
    local sign = seconds > 0 and "+" or ""
    return sign .. formatDuration(math.abs(seconds))
end

local function formatPercent(value)
    value = tonumber(value)
    if not value then
        return "unknown"
    end
    return string.format("%.1f%%", value)
end

local function shortName(name)
    name = tostring(name or "")
    return name:match("^([^-]+)") or name
end

local function itemQualityRank(value)
    local numeric = tonumber(value)
    if numeric then
        return numeric
    end
    value = tostring(value or ""):lower()
    if value == "poor" then
        return 0
    elseif value == "common" then
        return 1
    elseif value == "uncommon" then
        return 2
    elseif value == "rare" then
        return 3
    elseif value == "epic" then
        return 4
    elseif value == "legendary" then
        return 5
    elseif value == "artifact" or value == "heirloom" then
        return 6
    end
    return nil
end

local function itemQualityRankFromLink(link)
    local color = tostring(link or ""):match("|c(%x%x%x%x%x%x%x%x)")
    color = color and color:lower()
    if color == "ff9d9d9d" then
        return 0, "poor"
    elseif color == "ffffffff" then
        return 1, "common"
    elseif color == "ff1eff00" then
        return 2, "uncommon"
    elseif color == "ff0070dd" then
        return 3, "rare"
    elseif color == "ffa335ee" then
        return 4, "epic"
    elseif color == "ffff8000" then
        return 5, "legendary"
    elseif color == "ffe6cc80" then
        return 6, "artifact"
    end
    return nil, nil
end

local function itemNameHasAny(name, words)
    name = tostring(name or ""):lower()
    for _, word in ipairs(words or {}) do
        if name:find(word, 1, true) then
            return true
        end
    end
    return false
end

local function currentRealm()
    if GetNormalizedRealmName then
        local realm = GetNormalizedRealmName()
        if realm and realm ~= "" then
            return realm
        end
    end
    local realm = GetRealmName and GetRealmName() or ""
    realm = tostring(realm or ""):gsub("%s+", "")
    return realm ~= "" and realm or "Sandbox"
end

local function normalizeSearch(value)
    return tostring(value or ""):lower():gsub("[^a-z0-9]+", " ")
end

local function matchesSearch(query, ...)
    query = normalizeSearch(query)
    if query == "" then
        return true
    end
    for index = 1, select("#", ...) do
        local value = normalizeSearch(select(index, ...))
        if value ~= "" and value:find(query, 1, true) then
            return true
        end
    end
    return false
end

local function ensureMemory(addon)
    addon.profile = addon.profile or {}
    addon.profile.raidMemory = addon.profile.raidMemory or {}
    local memory = addon.profile.raidMemory
    memory.players = memory.players or {}
    memory.sessions = memory.sessions or {}
    memory.sessionOrder = memory.sessionOrder or {}
    memory.lootLog = memory.lootLog or {}
    memory.lootOrder = memory.lootOrder or {}
    memory.wishlist = memory.wishlist or {}
    memory.wishlistOrder = memory.wishlistOrder or {}
    memory.wishlistPresets = memory.wishlistPresets or {}
    memory.wishlistPresetOrder = memory.wishlistPresetOrder or {}
    memory.backups = memory.backups or {}
    memory.backupOrder = memory.backupOrder or {}
    memory.enhancementNames = memory.enhancementNames or {}
    memory.itemCacheNames = memory.itemCacheNames or {}
    memory.itemCacheNameOrder = memory.itemCacheNameOrder or {}
    memory.itemCacheSync = memory.itemCacheSync or {}
    memory.standby = memory.standby or {}
    memory.standbyOrder = memory.standbyOrder or {}
    memory.autoScan = memory.autoScan or {}
    memory.readyChecks = memory.readyChecks or { checks = {}, order = {} }
    memory.readyChecks.checks = memory.readyChecks.checks or {}
    memory.readyChecks.order = memory.readyChecks.order or {}
    memory.buffSnapshots = memory.buffSnapshots or { snapshots = {}, order = {} }
    memory.buffSnapshots.snapshots = memory.buffSnapshots.snapshots or {}
    memory.buffSnapshots.order = memory.buffSnapshots.order or {}
    memory.pullDiscipline = memory.pullDiscipline or { events = {}, order = {} }
    memory.pullDiscipline.events = memory.pullDiscipline.events or {}
    memory.pullDiscipline.order = memory.pullDiscipline.order or {}
    memory.cooldownLedger = memory.cooldownLedger or { events = {}, order = {}, plans = {} }
    memory.cooldownLedger.events = memory.cooldownLedger.events or {}
    memory.cooldownLedger.order = memory.cooldownLedger.order or {}
    memory.cooldownLedger.plans = memory.cooldownLedger.plans or {}
    memory.strategyApprovals = memory.strategyApprovals or { approvals = {}, order = {} }
    memory.strategyApprovals.approvals = memory.strategyApprovals.approvals or {}
    memory.strategyApprovals.order = memory.strategyApprovals.order or {}
    memory.signupForecast = memory.signupForecast or { text = "", updatedAt = nil }
    memory.bossFarmStatus = memory.bossFarmStatus or {}
    memory.officerAnnotations = memory.officerAnnotations or { notes = {}, order = {} }
    memory.officerAnnotations.notes = memory.officerAnnotations.notes or {}
    memory.officerAnnotations.order = memory.officerAnnotations.order or {}
    memory.officerPackV2 = memory.officerPackV2 or { imports = {}, order = {} }
    memory.officerPackV2.imports = memory.officerPackV2.imports or {}
    memory.officerPackV2.order = memory.officerPackV2.order or {}
    memory.routeSmoke = memory.routeSmoke or { results = {}, order = {}, lastRunAt = nil }
    memory.routeSmoke.results = memory.routeSmoke.results or {}
    memory.routeSmoke.order = memory.routeSmoke.order or {}
    memory.gargulCorrelation = memory.gargulCorrelation or { rows = {}, order = {} }
    memory.gargulCorrelation.rows = memory.gargulCorrelation.rows or {}
    memory.gargulCorrelation.order = memory.gargulCorrelation.order or {}
    memory.officerChangelog = memory.officerChangelog or { entries = {}, order = {} }
    memory.officerChangelog.entries = memory.officerChangelog.entries or {}
    memory.officerChangelog.order = memory.officerChangelog.order or {}
    memory.strategyVersions = memory.strategyVersions or { versions = {}, order = {} }
    memory.strategyVersions.versions = memory.strategyVersions.versions or {}
    memory.strategyVersions.order = memory.strategyVersions.order or {}
    memory.lootDecisionOpens = memory.lootDecisionOpens or { rows = {}, order = {} }
    memory.lootDecisionOpens.rows = memory.lootDecisionOpens.rows or {}
    memory.lootDecisionOpens.order = memory.lootDecisionOpens.order or {}
    memory.pullReadySnapshots = memory.pullReadySnapshots or { snapshots = {}, order = {} }
    memory.pullReadySnapshots.snapshots = memory.pullReadySnapshots.snapshots or {}
    memory.pullReadySnapshots.order = memory.pullReadySnapshots.order or {}
    memory.lootDecisionReceipts = memory.lootDecisionReceipts or { receipts = {}, order = {} }
    memory.lootDecisionReceipts.receipts = memory.lootDecisionReceipts.receipts or {}
    memory.lootDecisionReceipts.order = memory.lootDecisionReceipts.order or {}
    memory.officerNoteTemplates = memory.officerNoteTemplates or { templates = {}, order = {} }
    memory.officerNoteTemplates.templates = memory.officerNoteTemplates.templates or {}
    memory.officerNoteTemplates.order = memory.officerNoteTemplates.order or {}
    memory.resolvedOfficerQueue = memory.resolvedOfficerQueue or { items = {}, order = {} }
    memory.resolvedOfficerQueue.items = memory.resolvedOfficerQueue.items or {}
    memory.resolvedOfficerQueue.order = memory.resolvedOfficerQueue.order or {}
    memory.assignmentAcknowledgements = memory.assignmentAcknowledgements or { acks = {}, order = {} }
    memory.assignmentAcknowledgements.acks = memory.assignmentAcknowledgements.acks or {}
    memory.assignmentAcknowledgements.order = memory.assignmentAcknowledgements.order or {}
    memory.officerPackV3 = memory.officerPackV3 or { imports = {}, order = {} }
    memory.officerPackV3.imports = memory.officerPackV3.imports or {}
    memory.officerPackV3.order = memory.officerPackV3.order or {}
    memory.runtimeWatchdog = memory.runtimeWatchdog or { events = {}, order = {} }
    memory.runtimeWatchdog.events = memory.runtimeWatchdog.events or {}
    memory.runtimeWatchdog.order = memory.runtimeWatchdog.order or {}
    memory.lootTradeSafety = memory.lootTradeSafety or { rows = {}, order = {} }
    memory.lootTradeSafety.rows = memory.lootTradeSafety.rows or {}
    memory.lootTradeSafety.order = memory.lootTradeSafety.order or {}
    memory.demoTour = memory.demoTour or { step = 1, completed = false, updatedAt = nil }
    memory.demoTour.step = tonumber(memory.demoTour.step) or 1
    memory.demoTour.completed = memory.demoTour.completed == true
    memory.regressionSimulator = memory.regressionSimulator or { results = {}, order = {}, lastRunAt = nil }
    memory.regressionSimulator.results = memory.regressionSimulator.results or {}
    memory.regressionSimulator.order = memory.regressionSimulator.order or {}
    memory.dataAutoFixQueue = memory.dataAutoFixQueue or { suggestions = {}, order = {} }
    memory.dataAutoFixQueue.suggestions = memory.dataAutoFixQueue.suggestions or {}
    memory.dataAutoFixQueue.order = memory.dataAutoFixQueue.order or {}
    memory.assignmentWhiteboard = memory.assignmentWhiteboard or { boards = {} }
    memory.assignmentWhiteboard.boards = memory.assignmentWhiteboard.boards or {}
    memory.syncPackDiffs = memory.syncPackDiffs or { previews = {}, order = {}, lastChecksum = nil }
    memory.syncPackDiffs.previews = memory.syncPackDiffs.previews or {}
    memory.syncPackDiffs.order = memory.syncPackDiffs.order or {}
    memory.socialMemory = memory.socialMemory or { entries = {}, order = {} }
    memory.socialMemory.entries = memory.socialMemory.entries or {}
    memory.socialMemory.order = memory.socialMemory.order or {}
    memory.captureGoals = memory.captureGoals or { snapshots = {}, order = {} }
    memory.captureGoals.snapshots = memory.captureGoals.snapshots or {}
    memory.captureGoals.order = memory.captureGoals.order or {}
    memory.timerCalibration = memory.timerCalibration or { summaries = {}, order = {} }
    memory.timerCalibration.summaries = memory.timerCalibration.summaries or {}
    memory.timerCalibration.order = memory.timerCalibration.order or {}
    memory.observedAbilityTimers = memory.observedAbilityTimers or { timers = {}, order = {}, eventLog = {}, eventOrder = {} }
    memory.observedAbilityTimers.timers = memory.observedAbilityTimers.timers or {}
    memory.observedAbilityTimers.order = memory.observedAbilityTimers.order or {}
    memory.observedAbilityTimers.eventLog = memory.observedAbilityTimers.eventLog or {}
    memory.observedAbilityTimers.eventOrder = memory.observedAbilityTimers.eventOrder or {}
    memory.specialWarnings = memory.specialWarnings or { rows = {}, order = {} }
    memory.specialWarnings.rows = memory.specialWarnings.rows or {}
    memory.specialWarnings.order = memory.specialWarnings.order or {}
    memory.mechanicCalibration = memory.mechanicCalibration or { profiles = {}, order = {}, events = {}, eventOrder = {}, peers = {} }
    memory.mechanicCalibration.profiles = memory.mechanicCalibration.profiles or {}
    memory.mechanicCalibration.order = memory.mechanicCalibration.order or {}
    memory.mechanicCalibration.events = memory.mechanicCalibration.events or {}
    memory.mechanicCalibration.eventOrder = memory.mechanicCalibration.eventOrder or {}
    memory.mechanicCalibration.peers = memory.mechanicCalibration.peers or {}
    memory.encounterTimerEvidence = memory.encounterTimerEvidence or { rows = {}, order = {} }
    memory.encounterTimerEvidence.rows = memory.encounterTimerEvidence.rows or {}
    memory.encounterTimerEvidence.order = memory.encounterTimerEvidence.order or {}
    memory.encounterTimerDrift = memory.encounterTimerDrift or { rows = {}, order = {}, stats = {}, statOrder = {} }
    memory.encounterTimerDrift.rows = memory.encounterTimerDrift.rows or {}
    memory.encounterTimerDrift.order = memory.encounterTimerDrift.order or {}
    memory.encounterTimerDrift.stats = memory.encounterTimerDrift.stats or {}
    memory.encounterTimerDrift.statOrder = memory.encounterTimerDrift.statOrder or {}
    memory.customEncounterTimers = memory.customEncounterTimers or { definitions = {}, order = {}, history = {}, historyOrder = {} }
    memory.customEncounterTimers.definitions = memory.customEncounterTimers.definitions or {}
    memory.customEncounterTimers.order = memory.customEncounterTimers.order or {}
    memory.customEncounterTimers.history = memory.customEncounterTimers.history or {}
    memory.customEncounterTimers.historyOrder = memory.customEncounterTimers.historyOrder or {}
    memory.timerReplayHarness = memory.timerReplayHarness or { reports = {}, order = {} }
    memory.timerReplayHarness.reports = memory.timerReplayHarness.reports or {}
    memory.timerReplayHarness.order = memory.timerReplayHarness.order or {}
    memory.timerNoiseAutopilot = memory.timerNoiseAutopilot or { recommendations = {}, order = {} }
    memory.timerNoiseAutopilot.recommendations = memory.timerNoiseAutopilot.recommendations or {}
    memory.timerNoiseAutopilot.order = memory.timerNoiseAutopilot.order or {}
    memory.wipeRootCauses = memory.wipeRootCauses or { pulls = {}, order = {} }
    memory.wipeRootCauses.pulls = memory.wipeRootCauses.pulls or {}
    memory.wipeRootCauses.order = memory.wipeRootCauses.order or {}
    memory.bossDataDiffs = memory.bossDataDiffs or { reviews = {}, order = {} }
    memory.bossDataDiffs.reviews = memory.bossDataDiffs.reviews or {}
    memory.bossDataDiffs.order = memory.bossDataDiffs.order or {}
    memory.exportSnippets = memory.exportSnippets or { snippets = {}, order = {} }
    memory.exportSnippets.snippets = memory.exportSnippets.snippets or {}
    memory.exportSnippets.order = memory.exportSnippets.order or {}
    memory.inspectionQueue = memory.inspectionQueue or { players = {}, order = {}, lastScanAt = nil }
    memory.inspectionQueue.players = memory.inspectionQueue.players or {}
    memory.inspectionQueue.order = memory.inspectionQueue.order or {}
    memory.mechanicOwnership = memory.mechanicOwnership or { matrices = {} }
    memory.mechanicOwnership.matrices = memory.mechanicOwnership.matrices or {}
    memory.farmAutomation = memory.farmAutomation or { suggestions = {}, order = {}, lastRunAt = nil }
    memory.farmAutomation.suggestions = memory.farmAutomation.suggestions or {}
    memory.farmAutomation.order = memory.farmAutomation.order or {}
    memory.improvementPacks = memory.improvementPacks or { packs = {}, order = {} }
    memory.improvementPacks.packs = memory.improvementPacks.packs or {}
    memory.improvementPacks.order = memory.improvementPacks.order or {}
    memory.assignmentConflicts = memory.assignmentConflicts or { results = {}, order = {}, lastRunAt = nil }
    memory.assignmentConflicts.results = memory.assignmentConflicts.results or {}
    memory.assignmentConflicts.order = memory.assignmentConflicts.order or {}
    memory.pullRealityComparisons = memory.pullRealityComparisons or { comparisons = {}, order = {} }
    memory.pullRealityComparisons.comparisons = memory.pullRealityComparisons.comparisons or {}
    memory.pullRealityComparisons.order = memory.pullRealityComparisons.order or {}
    memory.bestKillReplays = memory.bestKillReplays or { replays = {}, order = {} }
    memory.bestKillReplays.replays = memory.bestKillReplays.replays or {}
    memory.bestKillReplays.order = memory.bestKillReplays.order or {}
    memory.mechanicFailures = memory.mechanicFailures or { rows = {}, order = {} }
    memory.mechanicFailures.rows = memory.mechanicFailures.rows or {}
    memory.mechanicFailures.order = memory.mechanicFailures.order or {}
    memory.pullAutoGate = memory.pullAutoGate or { evaluations = {}, order = {}, lastVerdict = nil }
    memory.pullAutoGate.evaluations = memory.pullAutoGate.evaluations or {}
    memory.pullAutoGate.order = memory.pullAutoGate.order or {}
    memory.lootUpgradePreview = memory.lootUpgradePreview or { previews = {}, order = {} }
    memory.lootUpgradePreview.previews = memory.lootUpgradePreview.previews or {}
    memory.lootUpgradePreview.order = memory.lootUpgradePreview.order or {}
    memory.bossDataSourceAudit = memory.bossDataSourceAudit or { audits = {}, order = {} }
    memory.bossDataSourceAudit.audits = memory.bossDataSourceAudit.audits or {}
    memory.bossDataSourceAudit.order = memory.bossDataSourceAudit.order or {}
    memory.autopilotV2 = memory.autopilotV2 or { step = 1, updatedAt = nil, raidId = nil }
    memory.autopilotV2.step = tonumber(memory.autopilotV2.step) or 1
    return memory
end

local function isRecordedRaidSession(addon, session)
    if addon.IsRecordedRaidMemorySession then
        return addon:IsRecordedRaidMemorySession(session)
    end
    return session ~= nil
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
        if key then
            map[key] = nil
        end
    end
end

local function countMap(values)
    local count = 0
    for _ in pairs(values or {}) do
        count = count + 1
    end
    return count
end

local function encode(value)
    value = tostring(value or "")
    return value:gsub("([^A-Za-z0-9_%-%.])", function(char)
        return string.format("%%%02X", string.byte(char))
    end)
end

local function decode(value)
    value = tostring(value or "")
    return value:gsub("%%(%x%x)", function(hex)
        return string.char(tonumber(hex, 16))
    end)
end

local function encodeFieldList(fields)
    local encoded = {}
    for index, field in ipairs(fields or {}) do
        encoded[index] = encode(field)
    end
    return table.concat(encoded, ",")
end

local function decodeFieldList(value)
    local fields = {}
    value = tostring(value or "")
    local startIndex = 1
    while true do
        local commaIndex = value:find(",", startIndex, true)
        local field
        if commaIndex then
            field = value:sub(startIndex, commaIndex - 1)
            startIndex = commaIndex + 1
        else
            field = value:sub(startIndex)
        end
        table.insert(fields, decode(field))
        if not commaIndex then
            break
        end
    end
    return fields
end

local function itemIdFromValue(value)
    if type(value) == "number" then
        return value
    end
    value = tostring(value or "")
    local itemId = value:match("Hitem:(%d+):") or value:match("item=(%d+)") or value:match("^(%d+)$")
    return itemId and tonumber(itemId) or nil
end

local function resolveEncounter(addon, encounter)
    if type(encounter) == "table" then
        return encounter
    end
    if encounter then
        return addon:GetEncounter(encounter) or addon:FindEncounterByAlias(encounter)
    end
    if addon.selectedEncounterId then
        local selected = addon:GetEncounter(addon.selectedEncounterId)
        if selected then
            return selected
        end
    end
    return addon:GetActiveEncounter() or addon:FindEncounterByUnit("target")
end

local function routeRow(label, detail, routeId, params, state)
    return {
        label = label,
        detail = detail,
        routeId = routeId,
        params = params,
        state = state,
    }
end

local ACTION_ROW_DISMISS_LIMIT = 500
local ACTION_ROW_SNOOZE_SECONDS = 12 * 60 * 60
local ACTION_ROW_LIVE_SNOOZE_ROUTES = {
    ["tools.confidencegate"] = true,
    ["tools.pullgate"] = true,
    ["tools.readiness"] = true,
}

local function ensureActionRowDismissals(addon)
    addon.profile = addon.profile or {}
    addon.profile.actionRowDismissals = addon.profile.actionRowDismissals or { rows = {}, order = {}, lastAction = nil }
    local store = addon.profile.actionRowDismissals
    store.rows = store.rows or {}
    store.order = store.order or {}
    return store
end

local function actionRowRemoveListValue(list, value)
    for index = #(list or {}), 1, -1 do
        if list[index] == value then
            table.remove(list, index)
        end
    end
end

local function actionRowParamValue(value, depth)
    if type(value) ~= "table" then
        return tostring(value or "")
    end
    if (depth or 0) >= 2 then
        return "<table>"
    end
    local keys = {}
    for key in pairs(value) do
        table.insert(keys, { raw = key, label = tostring(key) })
    end
    table.sort(keys, function(left, right)
        return left.label < right.label
    end)
    local parts = {}
    for _, key in ipairs(keys) do
        table.insert(parts, key.label .. "=" .. actionRowParamValue(value[key.raw], (depth or 0) + 1))
    end
    return "{" .. table.concat(parts, "&") .. "}"
end

local function actionRowParamsFingerprint(params)
    if type(params) ~= "table" then
        return tostring(params or "")
    end
    return actionRowParamValue(params, 0)
end

local function actionRowChecksum(value)
    value = tostring(value or "")
    local hash = 5381
    for index = 1, value:len() do
        hash = ((hash * 33) + string.byte(value, index)) % 2147483647
    end
    return tostring(hash)
end

local function canonicalActionRowLabel(label)
    local text = tostring(label or ""):gsub("%s+", " ")
    text = text:match("^%s*(.-)%s*$") or text
    for _ = 1, 4 do
        local prefix, rest = text:match("^([A-Za-z0-9%s%-%?]+):%s+(.+)$")
        if prefix and rest and prefix:len() <= 24 then
            text = rest
        else
            break
        end
    end
    return text
end

local function actionRowSlug(label)
    local normalized = Utils.NormalizeKey and Utils.NormalizeKey(canonicalActionRowLabel(label)) or tostring(label or "row"):lower()
    if normalized == "" then
        normalized = "row"
    end
    return normalized:sub(1, 52)
end

local function actionRowEvidence(row)
    row = row or {}
    local params = actionRowParamsFingerprint(row.params)
    return actionRowChecksum(table.concat({
        canonicalActionRowLabel(row.label or row.title),
        tostring(row.detail or ""),
        tostring(row.tooltip or ""),
        tostring(row.routeId or ""),
        tostring(row.actionId or ""),
        tostring(row.state or ""),
        tostring(row.itemId or ""),
        tostring(row.itemName or ""),
        tostring(row.abilityId or ""),
        tostring(row.playerName or (row.params and row.params.playerName) or ""),
        params,
    }, "|"))
end

local function actionRowDefaultDismissMode(row)
    row = row or {}
    local routeId = tostring(row.routeId or "")
    local label = canonicalActionRowLabel(row.label or row.title):lower()
    if ACTION_ROW_LIVE_SNOOZE_ROUTES[routeId] or label:find("pull gate", 1, true) or label:find("auto%-gate") then
        return "snooze"
    end
    return "dismiss"
end

local function actionRowDismissVerb(row)
    if actionRowDefaultDismissMode(row) == "snooze" then
        return "Snooze"
    end
    return "Dismiss"
end

local function actionRowNoDismissLabel(label)
    label = canonicalActionRowLabel(label):lower()
    return label == ""
        or label == "what should i fix first?"
        or label == "raid night command queue"
        or label == "data fix queue"
        or label == "raid error watchdog"
        or label == "smart todo"
        or label:find("^no ") ~= nil
end

local function pruneActionRowDismissals(store)
    while #(store.order or {}) > ACTION_ROW_DISMISS_LIMIT do
        local key = table.remove(store.order)
        if key then
            store.rows[key] = nil
        end
    end
end

function Addon:GetActionRowDismissKey(row)
    if not row then
        return nil
    end
    if row.dismissKey and row.dismissKey ~= "" then
        return tostring(row.dismissKey)
    end
    local params = actionRowParamsFingerprint(row.params)
    local identity = table.concat({
        tostring(row.routeId or row.actionId or "row"),
        canonicalActionRowLabel(row.label or row.title),
        actionRowChecksum(tostring(row.detail or row.tooltip or "")),
        tostring(row.itemId or ""),
        tostring(row.abilityId or ""),
        tostring(row.playerName or (row.params and row.params.playerName) or ""),
        params,
    }, "|")
    return "action:" .. actionRowChecksum(identity) .. ":" .. actionRowSlug(row.label or row.title)
end

function Addon:IsActionRowDismissible(row)
    if not row or row.noDismiss or row.dismissible == false then
        return false
    end
    if actionRowNoDismissLabel(row.label or row.title) then
        return false
    end
    if row.state == "muted" and not row.actionRowHidden then
        return false
    end
    return row.routeId ~= nil or row.actionId ~= nil or row.itemId ~= nil
end

function Addon:IsActionRowDismissed(row)
    if not self:IsActionRowDismissible(row) then
        return false, nil
    end
    local key = self:GetActionRowDismissKey(row)
    if not key then
        return false, nil
    end
    local store = ensureActionRowDismissals(self)
    local record = store.rows[key]
    if not record then
        return false, nil
    end

    local current = now()
    if record.expiresAt and tonumber(record.expiresAt) and tonumber(record.expiresAt) <= current then
        store.rows[key] = nil
        actionRowRemoveListValue(store.order, key)
        return false, nil
    end

    local evidence = actionRowEvidence(row)
    if record.evidence and record.evidence ~= evidence then
        store.rows[key] = nil
        actionRowRemoveListValue(store.order, key)
        return false, nil
    end

    record.lastSeenAt = current
    return true, record
end

function Addon:DismissActionRow(row, mode)
    if not self:IsActionRowDismissible(row) then
        return false, "This row cannot be dismissed."
    end
    local key = self:GetActionRowDismissKey(row)
    if not key then
        return false, "This row has no stable dismiss key."
    end
    mode = tostring(mode or actionRowDefaultDismissMode(row))
    if mode ~= "dismiss" and mode ~= "snooze" then
        mode = actionRowDefaultDismissMode(row)
    end

    local store = ensureActionRowDismissals(self)
    local current = now()
    if not store.rows[key] then
        table.insert(store.order, 1, key)
    else
        actionRowRemoveListValue(store.order, key)
        table.insert(store.order, 1, key)
    end
    store.rows[key] = {
        key = key,
        mode = mode,
        label = canonicalActionRowLabel(row.label or row.title),
        detail = tostring(row.detail or ""),
        routeId = row.routeId,
        params = row.params and Utils.CopyTable(row.params) or nil,
        state = row.state,
        evidence = actionRowEvidence(row),
        dismissedAt = current,
        expiresAt = mode == "snooze" and (current + ACTION_ROW_SNOOZE_SECONDS) or nil,
        addonVersion = self.version,
    }
    store.lastAction = { kind = "dismiss", key = key, at = current }
    pruneActionRowDismissals(store)
    if self.RecordOfficerChangelog then
        self:RecordOfficerChangelog(mode == "snooze" and "Action row snoozed" or "Action row dismissed", tostring(row.label or row.title or key), row.routeId, row.params, mode == "snooze" and "selected" or "expanded")
    end
    return true, mode == "snooze" and "Row snoozed for this raid window." or "Row dismissed until it changes."
end

function Addon:RestoreActionRow(key)
    key = tostring(key or "")
    if key == "" then
        return false, "Choose a hidden row first."
    end
    local store = ensureActionRowDismissals(self)
    if not store.rows[key] then
        return false, "That row is not hidden."
    end
    store.rows[key] = nil
    actionRowRemoveListValue(store.order, key)
    store.lastAction = { kind = "restore", key = key, at = now() }
    return true, "Row restored."
end

function Addon:RestoreLastActionRow()
    local store = ensureActionRowDismissals(self)
    local last = store.lastAction
    if not last or last.kind ~= "dismiss" or not last.key then
        return false, "No recent dismissal to undo."
    end
    return self:RestoreActionRow(last.key)
end

function Addon:RestoreActionRows(rows)
    local restored = 0
    for _, row in ipairs(rows or {}) do
        local key = self:GetActionRowDismissKey(row)
        if key and self:RestoreActionRow(key) then
            restored = restored + 1
        end
    end
    return restored
end

function Addon:GetActionRowDismissVerb(row)
    return actionRowDismissVerb(row)
end

function Addon:FilterActionRows(rows, options)
    options = options or {}
    local visible = {}
    local hidden = 0
    for _, row in ipairs(rows or {}) do
        if self:IsActionRowDismissible(row) then
            row.dismissKey = self:GetActionRowDismissKey(row)
            row.dismissVerb = self:GetActionRowDismissVerb(row)
            local dismissed = self:IsActionRowDismissed(row)
            if dismissed then
                hidden = hidden + 1
                if options.showHidden then
                    row.actionRowHidden = true
                    table.insert(visible, row)
                end
            else
                row.actionRowHidden = nil
                table.insert(visible, row)
            end
        else
            row.actionRowHidden = nil
            table.insert(visible, row)
        end
    end
    return visible, hidden
end

function Addon:GetEnhancementDisplayName(kind, id)
    id = tonumber(id)
    if not id then
        return nil
    end
    local memory = ensureMemory(self)
    local custom = memory.enhancementNames[tostring(kind or "") .. ":" .. tostring(id)] or memory.enhancementNames[tostring(id)]
    if custom and custom ~= "" then
        return custom
    end

    if kind == "gem" and GetItemInfo then
        local itemName = GetItemInfo(id)
        if itemName then
            return itemName
        end
    end

    if kind == "gem" then
        local cached = self.GetItemCacheName and self:GetItemCacheName(id) or nil
        if cached and cached.name and cached.name ~= "" then
            return cached.name
        end
    end

    if kind == "enchant" and self.EnchantNames and self.EnchantNames[id] then
        return self.EnchantNames[id]
    end
    return (kind == "gem" and "Gem item " or "Enchant ID ") .. tostring(id)
end

local ITEM_CACHE_NAME_LIMIT = 900

function Addon:RememberItemCacheName(itemId, name, texture, source, sender)
    itemId = tonumber(itemId)
    name = Utils.Trim(name or "")
    if not itemId or name == "" then
        return nil
    end
    local memory = ensureMemory(self)
    local key = tostring(itemId)
    local existing = memory.itemCacheNames[key]
    local clientResolved = source == "client" or (existing and existing.clientResolved == true)
    if existing and existing.clientResolved and source ~= "client" then
        name = existing.name or name
        texture = existing.texture or texture
        source = existing.source or source
    end
    if not existing then
        table.insert(memory.itemCacheNameOrder, 1, key)
    else
        removeListValue(memory.itemCacheNameOrder, key)
        table.insert(memory.itemCacheNameOrder, 1, key)
    end
    memory.itemCacheNames[key] = {
        itemId = itemId,
        name = name,
        texture = texture and tostring(texture) or (existing and existing.texture) or nil,
        source = source or (existing and existing.source) or "local",
        sender = sender,
        updatedAt = now(),
        clientResolved = clientResolved,
    }
    capOrderedMap(memory.itemCacheNames, memory.itemCacheNameOrder, ITEM_CACHE_NAME_LIMIT)
    return memory.itemCacheNames[key]
end

function Addon:GetItemCacheName(itemId)
    itemId = tonumber(itemId)
    if not itemId then
        return nil
    end
    local memory = ensureMemory(self)
    return memory.itemCacheNames and memory.itemCacheNames[tostring(itemId)] or nil
end

function Addon:SetEnhancementDisplayName(kind, id, name)
    id = tonumber(id)
    if not id then
        return false, "Usage: /coach enhance <enchant|gem> <id> <name>"
    end
    local memory = ensureMemory(self)
    local key = tostring(kind or "enchant") .. ":" .. tostring(id)
    name = Utils.Trim(name or "")
    if name == "" then
        memory.enhancementNames[key] = nil
        return true, "Enhancement name cleared for " .. tostring(id) .. "."
    end
    memory.enhancementNames[key] = name
    return true, "Enhancement name saved for " .. tostring(id) .. "."
end

function Addon:FormatGearEnhancementText(item)
    local parts = {}
    if item and item.enchantId then
        table.insert(parts, "Enchant: " .. tostring(self:GetEnhancementDisplayName("enchant", item.enchantId)))
    end
    if item and item.gemIds and #item.gemIds > 0 then
        local gems = {}
        for _, gemId in ipairs(item.gemIds) do
            table.insert(gems, tostring(self:GetEnhancementDisplayName("gem", gemId)))
        end
        table.insert(parts, "Gems: " .. table.concat(gems, ", "))
    end
    return table.concat(parts, " / ")
end

function Addon:GetCommandPaletteRows(query, limit)
    local rows = {}
    local active = resolveEncounter(self)
    local currentRaidId = self.GetCurrentRaidId and self:GetCurrentRaidId() or nil
    local currentRaid = currentRaidId and self.raids and self.raids[currentRaidId] or nil
    local actions = {
        { "Scan Raid Roster", "Refresh Raid Memory, tags, and gear inspect queue.", nil, nil, "scan_roster", "expanded", "scan roster memory warnings current raid" },
        { "Import Gargul Loot", "Read recent Gargul awards and attach them to tracked sessions.", nil, nil, "import_gargul", "selected", "gargul loot import awards" },
        { "Toggle Recorder", "Start or stop unknown spell/NPC capture.", nil, nil, "toggle_recorder", "selected", "record recorder unknown spells combat log" },
        { "End Current Session", "Close the active Raid Memory session.", nil, nil, "end_session", "danger", "end close session raid memory" },
        { "Print Latest Export", "Print the latest raid report to chat.", nil, nil, "print_export", "expanded", "print export report discord latest" },
        { "Current Boss Guide", active and ("Open " .. active.name) or "Open raid list and choose a boss.", active and "boss.guide" or "raids.home", active and { encounterId = active.id, section = "overview" } or nil, nil, active and "selected" or "muted", "current boss guide target" },
        { "Current Raid Overview", currentRaid and currentRaid.name or "Open detected raid or raid list.", currentRaidId and "raid.detail" or "raids.home", currentRaidId and { raidId = currentRaidId } or nil, nil, currentRaid and "selected" or "expanded", "current raid overview instance" },
        { "Pull Prep Hub", "Assignments, readiness, gates, callouts, and replay in one raid-lead workflow.", "tools.pullprephub", active and { encounterId = active.id, raidId = active.raidId } or (currentRaidId and { raidId = currentRaidId } or nil), nil, active and "selected" or "expanded", "pull prep hub boss assignments readiness gate callout replay" },
        { "Loot Desk", "Queued epics, council, Atlas icons, Gargul, receipts, wishlist pressure, and RNG.", "tools.lootdesk", currentRaidId and { raidId = currentRaidId } or nil, nil, "selected", "loot desk hub council atlas icon gargul receipt wishlist rng" },
        { "Roster Hub", "Roster, attendance, player risk, toxic tags, latest gear, and reliability.", "tools.rosterhub", currentRaidId and { raidId = currentRaidId } or nil, nil, "selected", "roster hub player attendance toxic tags gear reliability" },
        { "Raid Review Hub", "Recorded raids, timelines, scorecards, loot winners, no-loot players, and exports.", "tools.reviewhub", nil, nil, "expanded", "review hub recorded raid timeline scorecard loot no loot export" },
        { "Data QA Hub", "Repair inbox, boss score, source audit, route smoke, watchdog, and storage.", "tools.dataqahub", currentRaidId and { raidId = currentRaidId } or nil, nil, "danger", "data qa hub repair boss score source audit smoke watchdog storage" },
        { "Attendance Calendar", "Raid dates, attendance matrix, absences, and no-loot rows.", "memory.attendance", nil, nil, "expanded", "attendance calendar absences raid dates" },
        { "Wishlist Presets", "Save or apply player wishlist/BiS presets.", "memory.wishlist", nil, nil, "selected", "bis wishlist preset soft reserve" },
        { "Saved Data Backup", "Export or import local tags, wishes, and validation notes.", "tools.backup", nil, nil, "selected", "backup import export saved variables data" },
        { "Pull Replay", "Review recent pull damage, deaths, and summaries.", "tools.pullreplay", active and { encounterId = active.id } or nil, nil, "danger", "pull replay deaths damage timeline wipe" },
        { "Assignment Suggestions", "Missing assignment coverage and template slots.", "tools.assignsuggest", active and { encounterId = active.id } or nil, nil, "expanded", "assignment suggestions template roster" },
        { "Smart Assignment Diff", "Compare current assignments against boss template and missing mechanic coverage.", "tools.assignmentdiff", active and { encounterId = active.id } or nil, nil, "danger", "assignment diff template current missing roles coverage" },
        { "Raid Readiness Score", "One score for comp, assignments, consumables, warnings, timers, and guide confidence.", "tools.readiness", active and { encounterId = active.id } or nil, nil, "selected", "raid readiness score ready check prep" },
        { "Raid Command Mode", "Officer screen for readiness, next pull, player risk, timers, and loot.", "tools.commandmode", active and { encounterId = active.id } or nil, nil, "selected", "raid command mode officer live current boss risk timers loot" },
        { "Between-Pull Commander", "After a wipe/kill, show what failed and what to fix next.", "tools.commander", active and { encounterId = active.id } or nil, nil, "danger", "between pull commander wipe kill next pull fix" },
        { "Officer Announce", "Generate raid chat scripts for pull plan, assignments, loot, and post-raid.", "tools.announcer", active and { encounterId = active.id } or nil, nil, "expanded", "officer announce raid warning script assignment pull plan loot" },
        { "Raid Comp Analyzer", "Current raid class utility and boss requirement coverage.", "tools.comp", active and { encounterId = active.id } or nil, nil, "selected", "raid comp analyzer roster class utility boss requirements" },
        { "Assignment Autofill", "Draft boss assignments from current roster and template needs.", "tools.autofill", active and { encounterId = active.id } or nil, nil, "expanded", "assignment autofill automatic roster template slots" },
        { "Raid Night Plan", currentRaid and ("Plan " .. currentRaid.name) or "Choose tonight's raid and boss order.", "tools.raidplan", currentRaidId and { raidId = currentRaidId } or nil, nil, "selected", "raid night plan boss order officer note" },
        { "Mistake Heatmap", "Repeated deaths and damage signals from pull history.", "tools.heatmap", nil, nil, "danger", "mistake heatmap death damage pull history coaching" },
        { "Loot Priority Helper", "Wishlist, owners, source rate, fairness, and RNG context for an item.", "tools.lootpriority", nil, nil, "selected", "loot priority helper wishlist owners fairness rng item" },
        { "Loot Browser", "Atlas-style raid and boss loot icon browser.", "tools.lootbrowser", currentRaidId and { raidId = currentRaidId } or nil, nil, "expanded", "loot browser atlas icons boss raid item grid" },
        { "Loot Decision Card", "Icon-first item decision with source, RNG, wants, and winners.", "tools.lootdecision", nil, nil, "selected", "loot decision icon atlas tooltip item card" },
        { "Loot History Timeline", "Item drop, winner, source, and RNG timeline.", "tools.loothistory", nil, nil, "expanded", "loot history timeline item winners drops dates" },
        { "Upgrade Finder", "Player wishlist and won-but-not-equipped upgrade targets.", "tools.upgrades", nil, nil, "selected", "upgrade finder player wishlist gear won not equipped" },
        { "Gear Audit Score", "Score latest known gear, enchants, gems, and pending upgrades.", "tools.gearaudit", nil, nil, "selected", "gear audit score enchant gem player latest known gear" },
        { "Core Raider Score", "Reliability ranking from attendance, tags, loot, and history.", "tools.coreraiders", nil, nil, "expanded", "core raider score reliability attendance loot consistency" },
        { "Boss Progression Memory", "Boss kills, wipes, tries, average duration, and best kills.", "tools.bossprogress", currentRaidId and { raidId = currentRaidId } or nil, nil, "selected", "boss progression memory kills wipes duration farm" },
        { "Mechanic Practice", "Boss-specific alert drills and phase walkthrough practice.", "tools.practice", active and { encounterId = active.id } or nil, nil, "expanded", "mechanic practice trainer drill boss alert phase" },
        { "Archimonde Tears Calibration", "Learn/share the Air Burst -> Tears click delay without automating protected item use.", "tools.timers", { encounterId = "archimonde" }, nil, "selected", "archimonde tears air burst calibration slow fall timing" },
        { "Apply Last Tears Failure", "Save and share the latest Air Burst fall/death timing suggestion.", nil, nil, "calibrate_archimonde_failure", "danger", "archimonde tears failed fall death calibrate" },
        { "Mechanic Accountability", "Repeat mechanic failure and death accountability rows.", "tools.accountability", nil, nil, "danger", "mechanic accountability repeat mistakes deaths players" },
        { "Post-Raid Coach", "After-action review from the latest recorded raid.", "tools.postraid", nil, nil, "selected", "post raid coach review no loot hardest boss heatmap" },
        { "Post-Raid Report Export", "Discord/chat-ready report from latest recorded raid.", "tools.postreport", nil, nil, "expanded", "post raid report export discord chat clear loot bosses" },
        { "Boss Data Editor", "Record local corrections for timing, damage, tactics, and model notes.", "tools.dataeditor", active and { encounterId = active.id } or nil, nil, "muted", "boss data editor local correction timing damage tactic model note" },
        { "Data Quality Workbench", "Rank boss guide, loot, template, validation, and edit gaps.", "tools.workbench", active and { encounterId = active.id } or nil, nil, "danger", "data quality workbench boss gaps templates validation loot icons" },
        { "Player Risk", "Current roster tags, reliability, and gear warning list.", "tools.risk", nil, nil, "danger", "player risk toxic avoid reliability gear overlay" },
        { "Boss Mastery", "Personal mechanic learning and practice priorities.", "tools.mastery", active and { encounterId = active.id } or nil, nil, "expanded", "boss mastery learning mistakes practice mechanic" },
        { "Live Timeline Bar", "Persistent boss-mod and guide timing strip.", "tools.timelinebar", active and { encounterId = active.id } or nil, nil, "selected", "live timeline bar dbm bigwigs guide timers" },
        { "Officer Sync Pack", "Export/import operations data without private player tags.", "tools.syncpack", currentRaidId and { raidId = currentRaidId } or nil, nil, "expanded", "officer sync pack export import assignments validation notes boss edits" },
        { "Inspect Cache Resolver", "Refresh item/gem names, icons, and tooltip cache state.", "tools.cache", nil, nil, "muted", "inspect cache resolver item gem tooltip icon gear" },
        { "Officer Notes", "Private player and boss notes for raid-leading decisions.", "tools.officernotes", active and { encounterId = active.id, kind = "encounter", key = active.id } or nil, nil, "expanded", "officer notes player boss private note" },
        { "Player Comparison", "Compare reliability, attendance, loot, tags, notes, and latest gear.", "tools.playercompare", nil, nil, "expanded", "player comparison compare players reliability attendance loot gear tags notes" },
        { "Roster Snapshot Diff", "Compare current/latest roster against the previous recorded raid.", "tools.rosterdiff", nil, nil, "selected", "roster snapshot diff compare current previous new missing tagged players" },
        { "Who Needs This?", "Rank item need with wishlist, winner history, equipped state, and reliability.", "tools.whoneeds", nil, nil, "expanded", "who needs this item loot wishlist winners equipped reliability" },
        { "Data Confidence", "Inspect evidence strength for bosses, loot items, and player profiles.", "tools.confidence", active and { kind = "boss", encounterId = active.id, key = active.id } or nil, nil, "selected", "data confidence evidence badge boss item player audit source cache" },
        { "Import/Export Presets", "Move plans, assignments, validation, and notes between setups.", "tools.presets", currentRaidId and { raidId = currentRaidId, kind = "all" } or nil, nil, "expanded", "preset import export plan assignments validation notes" },
        { "Raid Night Checklist", "Automated pre-pull officer checklist.", "tools.checklist", active and { encounterId = active.id } or nil, nil, "selected", "raid night checklist prepull automation readiness roster cache assignments confidence" },
        { "Live Ops Board", "Dense live raid board for context, warnings, assignments, loot, and next pull.", "tools.opsboard", active and { encounterId = active.id } or nil, nil, "selected", "live ops board current raid operation warning loot next pull officer" },
        { "Assignment Accountability", "Assignment results compared with pull, death, and mechanic signals.", "tools.assignaccount", active and { encounterId = active.id } or nil, nil, "danger", "assignment accountability assigned players avoidable deaths pull replay mechanic" },
        { "Loot Council Session", "Current-drop workflow with need, wishlist, fairness, owners, and history.", "tools.lootsession", nil, nil, "expanded", "loot council session current drop decision wishlist fairness winner history" },
        { "Standby Fairness", "Bench list, attendance context, loot context, and standby fairness notes.", "tools.standby", nil, nil, "expanded", "standby bench fairness available attendance loot no loot" },
        { "Progression Weakness", "Wipe, attempt, assignment, and guide-data weakness dashboard.", "tools.weakness", currentRaidId and { raidId = currentRaidId } or nil, nil, "danger", "progression weakness wipe boss attempts assignment data qa" },
        { "Role One-Pager", "Role-specific boss job sheet with critical mechanics and tactics.", "tools.rolepager", active and { encounterId = active.id } or nil, nil, "selected", "role one pager tank healer melee ranged special boss job" },
        { "Raid Start Auto-Scan", "Automatic raid-entry roster, warning, cache, assignment, and plan scan.", "tools.autoscan", nil, nil, "expanded", "raid start auto scan roster cache warning entering instance" },
        { "Wishlist Coverage", "Wanted drops by raid and boss with recent winner context.", "tools.wishlistcoverage", currentRaidId and { raidId = currentRaidId } or nil, nil, "selected", "wishlist coverage wanted drops bosses value loot" },
        { "Officer Notes Everywhere", "Current-context note surfacing for bosses, tagged players, and missing notes.", "tools.notesurface", nil, nil, "expanded", "officer notes everywhere current boss tagged players missing note" },
        { "Encounter QA Mode", "Encounter data completeness checks for phases, mechanics, loot, models, and validation.", "tools.encounterqa", active and { encounterId = active.id } or nil, nil, "danger", "encounter qa audit data phase loot validation model boss" },
        { "Raid Recap Scorecard", "Post-raid scorecard for clear time, boss attempts, loot, no-loot players, and warnings.", "tools.scorecard", nil, nil, "selected", "raid recap scorecard clear time attempts loot no loot warning" },
        { "Notification Rules", "Configure live raid notifications.", "tools.notifications", nil, nil, "muted", "notification rules toxic wished item assignment cache recorder plan" },
        { "Ready Check Memory", "Track failed ready checks, no-response players, and repeated AFK-at-pull patterns.", "tools.readymemory", nil, nil, "danger", "ready check memory afk no response not ready pull" },
        { "Buff Compliance", "Snapshot visible food, flask/elixir, scroll, and weapon-buff compliance.", "tools.buffhistory", active and { encounterId = active.id } or nil, nil, "selected", "buff compliance flask elixir food scroll weapon oil consumable history" },
        { "Death Chain Analyzer", "Explain deaths from recent damage, alert context, and pull aggregate.", "tools.deathchain", nil, nil, "danger", "death chain analyzer recent damage killed deaths avoidable last hits" },
        { "Cooldown Ledger", "Planned and detected raid cooldown usage by boss, player, target, and timing.", "tools.cooldowns", active and { encounterId = active.id } or nil, nil, "selected", "cooldown ledger bloodlust heroism shield wall innervate rebirth plan used" },
        { "Trash Route Coach", "Raid trash route notes, kill priorities, CC reminders, and wipe-point warnings.", "tools.trashroute", currentRaidId and { raidId = currentRaidId } or nil, nil, "expanded", "trash route coach pack cc kill priority patrol skips gauntlet" },
        { "Trash Farm Tracker", "BT trash farm SR lockouts, fair run spread, marks, Heart HR split, and ideal comp.", "tools.trashfarm", nil, nil, "selected", "trash farm black temple sr soft reserve lockout mark illidari heart darkness ashtongue ring" },
        { "Pull Discipline", "Break timer, pull gaps, time lost between bosses, and pacing history.", "tools.pulldiscipline", nil, nil, "selected", "pull discipline break timer between pull gap downtime pacing delay" },
        { "Strategy Approval", "Approve current tactics and detect drift after assignment or note changes.", "tools.strategyapproval", currentRaidId and { raidId = currentRaidId } or nil, nil, "expanded", "strategy approval officer approved version diff tactic assignment notes" },
        { "Signup Forecast", "Paste signup names/classes to forecast roles, tags, and raid coverage.", "tools.signupforecast", currentRaidId and { raidId = currentRaidId } or nil, nil, "selected", "signup forecast sign up roster import attendance predict class role coverage" },
        { "Player Improvement", "Player trend timeline for deaths, avoidable hits, attendance, loot, and rolls.", "tools.improvement", nil, nil, "expanded", "player improvement timeline deaths avoidable attendance loot trend progress" },
        { "Boss Farm Status", "Mark bosses as progression, unstable, farm, or skip and compare to pull history.", "tools.farmstatus", active and { encounterId = active.id } or (currentRaidId and { raidId = currentRaidId } or nil), nil, "selected", "boss farm status progression unstable farm skip clear" },
        { "Loot Economy", "Attendance-adjusted loot distribution, no-loot pressure, and over-reward signals.", "tools.looteconomy", nil, nil, "expanded", "loot economy fairness attendance reward no loot over rewarded distribution" },
        { "Boss QA Checklist", "Strict per-boss checklist for spells, role text, damage, phases, loot, and validation.", "tools.bossqachecklist", active and { encounterId = active.id } or (currentRaidId and { raidId = currentRaidId } or nil), nil, "danger", "boss qa checklist spell ids role text damage phases loot validation strict" },
        { "Officer Dashboard", "Unified officer summary with TODOs, warnings, readiness, data, loot, and pacing.", "tools.officerdashboard", active and { encounterId = active.id, raidId = active.raidId } or (currentRaidId and { raidId = currentRaidId } or nil), nil, "selected", "officer dashboard unified summary command center todo warning readiness loot pacing" },
        { "Smart TODO", "Prioritized officer actions from assignments, readiness, strategy drift, data, buffs, and loot.", "tools.smarttodo", active and { encounterId = active.id, raidId = active.raidId } or (currentRaidId and { raidId = currentRaidId } or nil), nil, "danger", "smart todo priority action officer assignments readiness strategy data buffs loot" },
        { "Raid Completeness", "Per-raid data completeness scores for boss QA, loot, validation, and strategy.", "tools.raidcompleteness", currentRaidId and { raidId = currentRaidId } or nil, nil, "expanded", "raid completeness score data coverage boss qa loot validation strategy" },
        { "Officer Pack v2", "Export/import full officer setup without local private player risk tags.", "tools.officerpackv2", currentRaidId and { raidId = currentRaidId } or nil, nil, "expanded", "officer pack v2 import export share cooldown annotations signup farm status" },
        { "Trust Score v2", "Explainable player trust from tags, attendance, ready checks, deaths, rolls, and gear evidence.", "tools.trustv2", nil, nil, "selected", "trust score v2 player reliability attendance tags ready deaths rolls gear" },
        { "Raid Night Timeline", "Recorded raid timeline with boss attempts, loot, pacing, and session markers.", "tools.raidtimeline", nil, nil, "expanded", "raid night timeline chronology clear bosses loot pacing events" },
        { "Roster Churn", "New, missing, and no-loot players compared to the previous recorded raid.", "tools.rosterchurn", nil, nil, "selected", "roster churn detector new missing no loot previous raid" },
        { "Wishlist Conflicts", "Contested wishlist items with previous winners and source rates.", "tools.wishlistconflicts", currentRaidId and { raidId = currentRaidId } or nil, nil, "danger", "wishlist conflict finder contested loot owners winners wanted item" },
        { "Auto Raid Recap", "Post-raid recap rows and next-week follow-up actions.", "tools.autorecap", nil, nil, "selected", "auto generated raid recap post report summary next week" },
        { "Encounter Confidence Gate", "Pull/hold gate for selected boss readiness, assignments, QA, and cooldowns.", "tools.confidencegate", active and { encounterId = active.id } or nil, nil, "danger", "encounter confidence gate pull hold review ready blocker" },
        { "Officer Annotations", "Context annotation layer for bosses, players, loot, raids, and decisions.", "tools.annotations", nil, nil, "expanded", "officer annotation layer notes boss player loot raid decision" },
        { "Navigation Hub", "Compact UX hub for the important flows after the toolset became large.", "tools.navhub", nil, nil, "selected", "navigation hub ux cleanup route grouped workflows" },
        { "Route Smoke Test", "Render major routed pages and catch Lua errors before raid.", "tools.routesmoke", nil, nil, "danger", "route smoke test selftest navigation render lua error" },
        { "Import Preview", "Diff Officer Pack v2 strings before applying a shared setup.", "tools.importpreview", currentRaidId and { raidId = currentRaidId } or nil, nil, "expanded", "import preview diff officer pack v2 changes" },
        { "Saved Data Size", "Inspect saved-variable pressure and prune safe noisy history.", "tools.datasize", nil, nil, "selected", "saved data size saved variables prune storage memory" },
        { "Raid Night Lock", "Focus navigation on live raid-night routes.", "tools.raidlock", nil, nil, "selected", "raid night lock focus live routes" },
        { "Gargul Correlation", "Attach Gargul awards to roll evidence and tracked loot rows.", "tools.gargulcorrelation", nil, nil, "expanded", "gargul correlation award roll loot import match" },
        { "Bench Rotation", "Fair sit candidates from attendance, loot, tags, and latest raid.", "tools.benchoptimizer", currentRaidId and { raidId = currentRaidId } or nil, nil, "expanded", "bench rotation optimizer standby sit fairness attendance loot" },
        { "Strategy History", "Compare pull outcomes by saved strategy snapshot.", "tools.strategyhistory", active and { encounterId = active.id } or nil, nil, "selected", "strategy history boss pull tactic snapshot kills wipes" },
        { "Absence Streaks", "Current missed/attended streaks across recorded raids.", "tools.absencestreaks", nil, nil, "danger", "absence streak missed raid attendance player roster" },
        { "Wishlist Aging", "Flag stale wanted items and reconfirm soft reserves.", "tools.wishlistaging", nil, nil, "selected", "wishlist aging stale confirm soft reserve old wish" },
        { "Evidence v2", "Rank bosses by validation, observed pull data, spell IDs, and loot.", "tools.evidencev2", active and { encounterId = active.id, raidId = active.raidId } or (currentRaidId and { raidId = currentRaidId } or nil), nil, "danger", "evidence v2 boss validation observed spell loot score" },
        { "Officer Changelog", "In-game audit trail for imports, pruning, annotations, and setup changes.", "tools.changelog", nil, nil, "expanded", "officer changelog audit imports pruning annotation changes" },
        { "Command Favorites", "Reusable route shortcut slots for common raid-night pages.", "tools.commandfavorites", nil, nil, "selected", "command favorites route shortcut slash slots" },
        { "Raid Flow Autopilot", "Step-by-step live raid flow from lock-in through recap.", "tools.raidautopilot", currentRaidId and { raidId = currentRaidId } or nil, nil, "selected", "raid flow autopilot live raid lead sequence lock roster pull loot recap" },
        { "Loot Decision Queue", "Capture fresh tracked loot awards without opening a dialog during the raid.", "tools.autolootdecision", nil, nil, "expanded", "loot decision queue gargul award current drop icon" },
        { "Strategy Versions", "Save and compare raid strategy snapshots against the current setup.", "tools.strategyversions", currentRaidId and { raidId = currentRaidId } or nil, nil, "expanded", "strategy versions snapshot save compare drift assignments notes" },
        { "Roster Health", "Warnings, absence streaks, bench pressure, and no-loot pressure.", "tools.rosterhealth", nil, nil, "danger", "roster health warnings absence bench no loot pressure toxic gear" },
        { "Gear Change History", "Hoverable latest-known gear changes from retained snapshots.", "tools.gearchanges", nil, nil, "expanded", "gear changes latest known gear history hover item snapshot enchant gem" },
        { "Boss Pull Autopsy", "Latest pull deaths, avoidable hits, strategy snapshot, and replay links.", "tools.pullautopsy", active and { encounterId = active.id } or nil, nil, "danger", "pull autopsy wipe death avoidable strategy replay boss" },
        { "Loot Drama Prevention", "Hoverable item decision context, prior winners, and who-needs-this signals.", "tools.lootdrama", nil, nil, "danger", "loot drama guard prevention item winner who needs wishlist council fairness" },
        { "Raid Split Planner", "Draft balanced raid splits from latest roster, loot, and tags.", "tools.raidplanner", currentRaidId and { raidId = currentRaidId } or nil, nil, "selected", "raid split planner groups roster balance loot tag class" },
        { "Officer Recap Writer", "Officer-facing recap writer with no-loot follow-up and export lines.", "tools.officerrecap", nil, nil, "selected", "officer recap writer discord report no loot follow up" },
        { "Live Boss Callouts", "Compact boss callout board backed by timers and guide mechanics.", "tools.calloutboard", active and { encounterId = active.id } or nil, nil, "selected", "live boss callout board timers mechanics guide ability raid warning" },
        { "Data Fix Queue", "One queue for route smoke, boss QA, evidence, completeness, and storage.", "tools.datafixqueue", currentRaidId and { raidId = currentRaidId } or nil, nil, "danger", "data fix queue route smoke boss qa evidence completeness storage" },
        { "Timeline Replay", "Replay a recorded raid from first mob kill through loot and boss events.", "tools.timelinereplay", nil, nil, "expanded", "timeline replay recorded raid first mob boss loot pacing" },
        { "Raid Night Command Queue", "Merged next-action feed from health, pull gate, loot, pace, data, and recap signals.", "tools.commandqueue", currentRaidId and { raidId = currentRaidId } or nil, nil, "danger", "command queue next action officer health pull gate loot pace data recap" },
        { "Won Item Adoption", "Track whether won items are equipped in latest known gear snapshots.", "tools.itemadoption", nil, nil, "selected", "item adoption won item equipped latest known gear pending upgrade" },
        { "Boss Timer Accuracy", "Audit boss-mod timer mappings against guide timings and spell coverage.", "tools.timeraudit", active and { encounterId = active.id } or nil, nil, "danger", "timer accuracy audit dbm bigwigs guide spell timing mapping" },
        { "Exact Timer Factory", "Worklist for replacing generated scaffold timers with exact native boss timers.", "tools.timeraudit", active and { encounterId = active.id } or nil, nil, "danger", "exact timer factory boss mod replacement scaffold native timers" },
        { "Timer Sync Health", "Distributed timer recovery status, quorum events, and leader-sparing sync behavior.", "tools.timers", active and { encounterId = active.id } or nil, nil, "selected", "timer sync health distributed quorum leader spare reload recovery" },
        { "Boss Module Health", "Replacement readiness score across exact timers, phases, warnings, roles, evidence, and replay.", "tools.timers", active and { encounterId = active.id } or nil, nil, "danger", "boss module health score replacement readiness bigwigs dbm" },
        { "Timer Replay Harness", "Simulate exact/scaffold timer coverage and phase trigger readiness.", "tools.timers", active and { encounterId = active.id } or nil, nil, "selected", "timer replay harness simulate native bars phase trigger" },
        { "Self-Service Role Pack", "Local role selection and boss job rows without raid-leader assignments.", "tools.rolepager", active and { encounterId = active.id, role = self:GetMainRole() } or { role = self:GetMainRole() }, nil, "selected", "self service role pack personal tank healer melee ranged" },
        { "BigWigs Migration Mode", "Decide whether a boss is ready for TRC-first testing or still needs a boss-mod backup.", "tools.timers", active and { encounterId = active.id } or nil, nil, "danger", "bigwigs migration mode replacement readiness backup boss mod" },
        { "Pull-Ready Snapshot", "Save pull-ready setup snapshots before important attempts.", "tools.pullready", active and { encounterId = active.id } or nil, nil, "selected", "pull ready snapshot export setup assignments strategy pre pull" },
        { "Loot Decision Receipt", "Record why a loot decision was made and keep an officer audit row.", "tools.lootreceipt", nil, nil, "expanded", "loot receipt decision reason winner item audit council" },
        { "Reliability Trend", "Player trend rows for attendance, loot, deaths, rolls, and tags.", "tools.reliabilitytrend", nil, nil, "selected", "reliability trend player attendance deaths rolls loot tags" },
        { "Boss Farm Drift", "Compare boss farm status against recent pull and wipe history.", "tools.farmdrift", currentRaidId and { raidId = currentRaidId } or nil, nil, "danger", "farm drift boss progression unstable farm wipe pull history" },
        { "Raid Pace Coach", "Clear-time pace coaching from first mob through bosses and loot.", "tools.raidpace", nil, nil, "selected", "raid pace coach clear time first mob boss duration pull gaps" },
        { "Officer Note Templates", "Reusable officer note templates for late, left, loot, mechanic, gear, and praise.", "tools.notetemplates", nil, nil, "expanded", "officer note templates late left loot mechanic excellent gear" },
        { "Session Comparison", "Compare two recorded raid sessions for time, loot, attempts, and roster churn.", "tools.sessioncompare", nil, nil, "expanded", "session compare recorded raids duration loot attempts roster clear" },
        { "Assignment Memory Quality", "Measure assignment memory coverage by boss and raid.", "tools.assignmentquality", active and { encounterId = active.id, raidId = active.raidId } or (currentRaidId and { raidId = currentRaidId } or nil), nil, "danger", "assignment quality memory coverage boss raid template assignments" },
        { "Raid Health Score", "Single officer score from roster, assignments, loot, data, pace, and readiness.", "tools.raidhealth", currentRaidId and { raidId = currentRaidId } or nil, nil, "selected", "raid health score operations roster assignment loot data pace readiness" },
        { "Enhancement Name Resolver", "Resolve enchant and gem IDs found in latest known gear snapshots.", "tools.enhancements", nil, nil, "selected", "enhancement names enchant gem resolver latest known gear id cache" },
        { "Resolved Officer Queue", "Mark generated officer queue items done, ignored, followed up, or reopened.", "tools.resolvedqueue", currentRaidId and { raidId = currentRaidId } or nil, nil, "expanded", "resolved queue officer done ignored followup command queue" },
        { "Boss Assignments V2", "Per-phase and per-actor assignment planning for complex fights.", "tools.assignv2", active and { encounterId = active.id } or nil, nil, "danger", "boss assignment v2 phase actor advisor weapon council assignment" },
        { "Loot Atlas V2", "Hoverable loot grid with phase, kind, recipe, token, wanted, and RNG filters.", "tools.lootatlasv2", currentRaidId and { raidId = currentRaidId } or nil, nil, "selected", "loot atlas v2 hover icon phase token recipe weapon armor wanted rng filter" },
        { "Player Profile Filters", "View player profile signals scoped to a raid tier or instance.", "tools.playerfilters", nil, nil, "expanded", "player profile filters raid tier date scope attendance loot deaths" },
        { "Raid Review Inbox", "Post-raid inbox for loot follow-ups, no-loot players, deaths, and adoption gaps.", "tools.reviewinbox", nil, nil, "danger", "raid review inbox post raid followup loot no loot death adoption" },
        { "Officer Decision History", "Timeline of officer changes, loot receipts, notes, and queue decisions.", "tools.decisionhistory", nil, nil, "expanded", "officer decision history timeline receipt annotation resolved queue changelog" },
        { "Progression Readiness", "Boss readiness score from gate, assignments, timers, QA, and pull evidence.", "tools.progressionready", active and { encounterId = active.id, raidId = active.raidId } or (currentRaidId and { raidId = currentRaidId } or nil), nil, "danger", "progression readiness boss score gate assignments timers qa pull evidence" },
        { "Data Freshness", "Check generated loot/date metadata and data-fix pressure.", "tools.datafreshness", nil, nil, "selected", "data freshness generated loot table source age data fix pressure" },
        { "Class Role Cheat Sheet", "Class and role cheat sheet for the selected boss.", "tools.rolecheatsheet", active and { encounterId = active.id, role = self.mainRole } or nil, nil, "selected", "role cheat sheet class tank healer melee ranged special boss job" },
        { "Export Variants", "Compare Discord, CSV, attendance, and loot export formats.", "tools.exportvariants", nil, nil, "expanded", "export variants discord csv attendance loot report" },
        { "SavedVariables Guard", "SavedVariables size guard with safe pruning controls.", "tools.svguard", nil, nil, "selected", "savedvariables guard saved data size prune storage memory" },
        { "Boss Data Score", "Score every boss for spell IDs, icons, damage text, actors, loot, assignments, validation, and models.", "tools.bossdatascore", active and { encounterId = active.id, raidId = active.raidId } or (currentRaidId and { raidId = currentRaidId } or nil), nil, "danger", "boss data score confidence completeness missing spell icon damage model loot assignment validation" },
        { "BiS Intelligence", "Wishlist intelligence that connects wanted items to upgrades, adoption, conflicts, and raid sources.", "tools.bisintel", currentRaidId and { raidId = currentRaidId } or nil, nil, "selected", "bis wishlist intelligence upgrade adoption conflict source raid" },
        { "Loot Council V2", "Live epic-loot council view with icon, need ranking, receipts, prior winners, and who-needs-this rows.", "tools.lootcouncilv2", nil, nil, "selected", "loot council v2 live epic item icon tooltip who needs receipt winners" },
        { "Timeline V2", "Recorded raid timeline that merges replay, pace, boss attempts, scorecard, and loot events.", "tools.timelinev2", nil, nil, "expanded", "timeline v2 raid replay pace attempts scorecard loot events" },
        { "Player Risk Radar", "Merged radar for toxic tags, absence streaks, roster risk, and loot economy pressure.", "tools.riskradar", nil, nil, "danger", "player risk radar toxic absence streak loot economy roster" },
        { "Assignment Acknowledgements", "Track which assigned players accepted, declined, or still need confirmation.", "tools.assignmentack", active and { encounterId = active.id } or nil, nil, "selected", "assignment acknowledgement ack accepted declined pending confirmation" },
        { "Phase Pull Checklist", "Per-phase checklist that highlights actors, global prep, and assignment acknowledgements.", "tools.phasechecklist", active and { encounterId = active.id } or nil, nil, "selected", "phase pull checklist actors assignments prepull ready" },
        { "Role Cheat Sheet V2", "Combined class/role and one-pager boss jobs with critical mechanics for the selected role.", "tools.rolecheatsheetv2", active and { encounterId = active.id, role = self.mainRole } or nil, nil, "selected", "role cheat sheet v2 class one pager boss jobs mechanics" },
        { "Data Repair Inbox", "One repair inbox for route smoke, boss data confidence, data freshness, and fix queue pressure.", "tools.repairinbox", currentRaidId and { raidId = currentRaidId } or nil, nil, "danger", "data repair inbox confidence freshness smoke fix queue" },
        { "Officer Sync v3", "Share Officer Pack v2 plus acknowledgements, resolved queue state, tags, notes, and wishlists.", "tools.syncv3", currentRaidId and { raidId = currentRaidId } or nil, nil, "expanded", "officer sync v3 import export ack queue tags notes wishlist" },
        { "Compact Raid Mode", "One switch for minimal prompts, context dock, live timeline bar, and risk overlay.", "tools.compactmode", nil, nil, "selected", "compact raid mode minimal context dock timeline risk overlay" },
        { "Demo Harness", "Seed, clear, and smoke-test removable sandbox raid data from one page.", "tools.demoharness", nil, nil, "muted", "demo harness sandbox seed clear smoke test data" },
        { "Role Home Mode", "Raid leader, loot master, class lead, and raider first-screen priority modes.", "tools.rolemode", nil, nil, "selected", "role home mode raid leader loot master class lead raider first screen" },
        { "Pull Readiness Broadcast", "One-button chat summary for blockers, acks, risk, data, and loot.", "tools.pullbroadcast", active and { encounterId = active.id, raidId = active.raidId } or nil, nil, "selected", "pull readiness broadcast chat assignments acknowledgements risk data loot" },
        { "Observed Guide Reality", "Compare guide timing and damage to observed combat-log pull data.", "tools.guidereality", active and { encounterId = active.id } or nil, nil, "danger", "observed guide reality combat log timing damage actual spell" },
        { "Sync v3 Privacy", "Public, Officer, and Private export scopes for safer sharing.", "tools.syncprivacy", currentRaidId and { raidId = currentRaidId } or nil, nil, "selected", "sync privacy public officer private export scope" },
        { "Raid Error Watchdog", "Lua errors, blocked actions, route failures, item cache, and model load issues.", "tools.watchdog", nil, nil, "danger", "watchdog lua error blocked action route smoke item cache model load" },
        { "Fix First", "Single ranked priority brain across setup, loot, players, data, and runtime.", "tools.fixfirst", active and { encounterId = active.id, raidId = active.raidId } or (currentRaidId and { raidId = currentRaidId } or nil), nil, "danger", "fix first priority brain todo runtime loot players data" },
        { "Personal Weakness Coach", "Put repeated personal deaths and avoidable mechanics first in the guide flow.", "tools.personalcoach", active and { encounterId = active.id } or nil, nil, "danger", "personal weakness coach repeated mechanic death avoidable player" },
        { "Loot Trade Safety", "Before/after Gargul trade context with item, recipient, winners, wants, and receipts.", "tools.tradesafety", nil, nil, "danger", "loot trade safety gargul recipient winners wishlist receipt" },
        { "Raid Lead Voice Script", "Short pre-pull voice lines per boss, phase, and critical mechanic.", "tools.voicescript", active and { encounterId = active.id } or nil, nil, "selected", "raid lead voice script pre pull callout phase mechanic" },
        { "First-Run Demo Tour", "Guided sandbox workflow tour for command center, loot, boss, fix-first, and sync.", "tools.demotour", nil, nil, "expanded", "first run demo tour sandbox walkthrough onboarding" },
        { "Full In-Game QA", "Run route smoke, regression, auto-fix, profiler, sync diff, and SavedVariables checks from one page.", "tools.qadashboard", currentRaidId and { raidId = currentRaidId } or nil, nil, "danger", "qa dashboard full in game release regression route smoke auto fix profiler" },
        { "Assignment Conflict Detector", "Find missing owners, overloaded players, duplicate backups, and declined acknowledgements.", "tools.assignmentconflicts", active and { encounterId = active.id, raidId = active.raidId } or (currentRaidId and { raidId = currentRaidId } or nil), nil, "danger", "assignment conflict detector owner overload duplicate backup declined ack" },
        { "Ideal vs Real Pull", "Compare guide timing and damage against the latest recorded pull.", "tools.pullreality", active and { encounterId = active.id } or nil, nil, "danger", "ideal real pull guide reality combat log timing damage" },
        { "Best Kill Replay", "Open the cleanest local kill replay for the selected boss.", "tools.bestkill", active and { encounterId = active.id } or nil, nil, "expanded", "best kill replay cleanest pull duration deaths avoidable" },
        { "Consumable Buff Truth", "Boss consumables and latest visible buff snapshot in one prep panel.", "tools.bufftruth", active and { encounterId = active.id } or nil, nil, "selected", "consumable buff truth flask food elixir scan prepull" },
        { "Mechanic Failure Ownership", "Map avoidable hits and deaths back to owners and backups.", "tools.failureowners", active and { encounterId = active.id } or nil, nil, "danger", "mechanic failure ownership avoidable death owner backup" },
        { "Pull Readiness Auto-Gate", "Merged pull, review, or hold verdict from live raid evidence.", "tools.pullgate", active and { encounterId = active.id, raidId = active.raidId } or (currentRaidId and { raidId = currentRaidId } or nil), nil, "danger", "pull readiness auto gate hold review ready blocker" },
        { "Raid Lead Timeline Overlay", "Draggable overlay for gate, next calls, owners, and voice snippets.", "tools.leadtimeline", active and { encounterId = active.id } or nil, nil, "selected", "raid lead timeline overlay draggable next call owner gate" },
        { "Healer Mana Monitor", "Draggable live healer panel with average mana alerts, last casts, and inferred potion cooldowns.", "tools.healermana", nil, nil, "selected", "healer mana monitor panel potion cooldown last spells average mana alert" },
        { "Loot Upgrade Preview", "Hoverable item preview against wishlist, winners, and latest gear.", "tools.lootupgradepreview", nil, nil, "selected", "loot upgrade preview item hover gear wishlist winner source" },
        { "Boss Data Source Audit", "Audit spell IDs, timing, damage, icons, observed logs, and local edits.", "tools.sourceaudit", active and { encounterId = active.id, raidId = active.raidId } or (currentRaidId and { raidId = currentRaidId } or nil), nil, "danger", "boss data source audit spell timing damage icon observed edit" },
        { "Raid Night Autopilot v2", "Live step flow from lock-in to pull gate, loot review, and post-raid pack.", "tools.autopilotv2", currentRaidId and { raidId = currentRaidId } or nil, nil, "selected", "raid night autopilot v2 live flow gate loot improvement" },
        { "Raid Lockout Planner", "Your saved instances plus local roster and attendance evidence for raid ID planning.", "tools.lockoutplanner", currentRaidId and { raidId = currentRaidId } or nil, nil, "selected", "raid lockout planner saved instance id attendance roster" },
        { "First-Time Raider Assistant", "New and low-history raiders with loot, role, and danger briefing links.", "tools.firsttimeraiders", currentRaidId and { raidId = currentRaidId } or nil, nil, "danger", "first time raider new player low history briefing loot role danger" },
        { "Perfect UX Suite", "One hub for the high-value raid operating-system surfaces.", "tools.perfectux", active and { encounterId = active.id, raidId = active.raidId } or (currentRaidId and { raidId = currentRaidId } or nil), nil, "selected", "perfect ux suite raid operating system lockout first time calibration report" },
        { "Product Perfection Audit", "Replacement-quality score across timers, data, runtime, loot, recorder, role self-service, and raid history.", "tools.perfectux", active and { encounterId = active.id, raidId = active.raidId } or (currentRaidId and { raidId = currentRaidId } or nil), nil, "danger", "product perfection audit perfect score replacement quality bossmod timer loot recorder role raid history leader load" },
        { "Encounter Regression", "Simulate boss data coverage for phases, actors, spells, loot, models, and route safety.", "tools.regression", active and { encounterId = active.id, raidId = active.raidId } or (currentRaidId and { raidId = currentRaidId } or nil), nil, "danger", "encounter regression simulator boss data spell index phase model route selftest" },
        { "Boss Data Auto-Fix", "Convert observed recorder and QA gaps into local boss data edit suggestions.", "tools.autofix", active and { encounterId = active.id, raidId = active.raidId } or (currentRaidId and { raidId = currentRaidId } or nil), nil, "selected", "boss data auto fix suggestion recorder unknown spell npc confidence edit" },
        { "Assignment Whiteboard", "Editable owner board for phases, actors, dangerous mechanics, and assignment acknowledgements.", "tools.whiteboard", active and { encounterId = active.id } or nil, nil, "expanded", "assignment whiteboard phase actor mechanic owner ack" },
        { "Raid Night Mode", "One switch for compact UI, raid lock, roster scan, gear snapshot, command queue, and QA guard.", "tools.raidnightmode", currentRaidId and { raidId = currentRaidId } or nil, nil, "selected", "raid night mode compact lock roster gear command queue qa" },
        { "Sync Pack Diff", "Checksum and preview incoming Officer Sync packs before applying them.", "tools.syncdiff", nil, nil, "expanded", "sync pack diff checksum preview import officer pack" },
        { "Wishlist Templates", "Class/spec starter wishlists built from local loot data.", "tools.wishlisttemplates", currentRaidId and { raidId = currentRaidId } or nil, nil, "expanded", "wishlist templates bis class spec starter loot" },
        { "Loot Drama V2", "Loot decision guard that merges council, social memory, receipts, and trade safety.", "tools.lootdrama2", nil, nil, "danger", "loot drama v2 council social memory receipt trade safety" },
        { "Performance Profiler", "Route-open, event, watchdog, and storage-pressure counters.", "tools.profiler", nil, nil, "selected", "performance profiler route event watchdog storage slow ui" },
        { "Social Memory", "Evidence-based player memory with severity, expiry, and private tags.", "tools.socialmemory", nil, nil, "danger", "social memory toxic avoid watch block evidence expiry player tag" },
        { "Live Recorder Capture Goals", "Missing evidence list for spell IDs, timing, damage, actors, phase rules, and recorder gaps.", "tools.capturegoals", active and { encounterId = active.id, raidId = active.raidId } or (currentRaidId and { raidId = currentRaidId } or nil), nil, "danger", "live recorder capture goals missing spell timing damage actor phase evidence" },
        { "Observed Timer Calibration", "Recorded pull evidence compared with guide timing and timer coverage.", "tools.timercalibration", active and { encounterId = active.id, raidId = active.raidId } or (currentRaidId and { raidId = currentRaidId } or nil), nil, "danger", "observed timer calibration guide reality combat log timing" },
        { "Wipe Root Causes", "Classify wipes from deaths, avoidable hits, assignment gaps, and early failures.", "tools.wipecauses", active and { encounterId = active.id, raidId = active.raidId } or (currentRaidId and { raidId = currentRaidId } or nil), nil, "danger", "wipe root cause classifier deaths avoidable assignment early wipe" },
        { "Next 30 Seconds", "Compact raid-lead call board for immediate timers, owners, and voice lines.", "tools.nextthirty", active and { encounterId = active.id } or nil, nil, "selected", "next 30 seconds live call board timer owner voice" },
        { "Boss Data Diff Review", "Review local boss edits and auto-fix suggestions before applying or sharing.", "tools.datadiffreview", active and { encounterId = active.id, raidId = active.raidId } or (currentRaidId and { raidId = currentRaidId } or nil), nil, "selected", "boss data diff review local edits auto fix suggestions" },
        { "External Export Helpers", "MRT notes, WeakAura source lists, assignment text, and raid-report snippets.", "tools.externalexports", active and { encounterId = active.id, raidId = active.raidId } or (currentRaidId and { raidId = currentRaidId } or nil), nil, "expanded", "external export mrt weakaura assignment raid report note" },
        { "Readiness Inspection Queue", "Queue missing or stale gear inspections from the current raid roster.", "tools.inspectqueue", currentRaidId and { raidId = currentRaidId } or nil, nil, "danger", "readiness inspection queue gear scan stale missing inspect" },
        { "Mechanic Ownership Matrix", "Owner and backup matrix for phases, actors, and dangerous mechanics.", "tools.ownershipmatrix", active and { encounterId = active.id } or nil, nil, "danger", "mechanic ownership matrix owner backup phase actor mechanic" },
        { "Boss Farm Automation", "Infer farm/progression/unstable status from local kill and wipe evidence.", "tools.farmautomation", currentRaidId and { raidId = currentRaidId } or nil, nil, "selected", "boss farm automation progression unstable kill wipe evidence" },
        { "Post-Raid Improvement Pack", "Per-player post-raid follow-ups from loot, deaths, attendance, gear, and adoption.", "tools.improvementpack", nil, nil, "danger", "post raid improvement pack player follow up loot deaths attendance gear" },
        { "Toggle Context Dock", "Show or hide the compact draggable raid context dock.", nil, nil, "toggle_dock", "expanded", "context dock mini dashboard draggable show hide" },
        { "Toggle Risk Overlay", "Show or hide player-risk notifications.", nil, nil, "toggle_risk_overlay", "danger", "risk overlay notification toxic avoid show hide" },
        { "Toggle Timeline Bar", "Show or hide the persistent live timeline bar.", nil, nil, "toggle_timeline_bar", "selected", "timeline bar live timers show hide" },
        { "Timer Intelligence", "DBM/BigWigs timer feed matched to guide mechanics.", "tools.timers", active and { encounterId = active.id } or nil, nil, "selected", "dbm bigwigs timer intelligence bars" },
        { "Validation Mode", "Mark boss mechanics validated or needing review.", "tools.validationmode", active and { encounterId = active.id } or nil, nil, "expanded", "validate guide validation boss mechanic" },
        { "Test Data Sandbox", "Seed or clear fake local raid-memory data for UI testing.", "tools.sandbox", nil, nil, "muted", "sandbox test data fake demo" },
    }

    for _, action in ipairs(actions) do
        if matchesSearch(query, action[1], action[2], action[7]) then
            table.insert(rows, {
                label = action[1],
                detail = action[2],
                routeId = action[3],
                params = action[4],
                actionId = action[5],
                state = action[6],
            })
        end
    end

    if query and query ~= "" and self.GetQuickJumpResults then
        for _, result in ipairs(self:GetQuickJumpResults(query, 12)) do
            table.insert(rows, {
                label = "Open: " .. tostring(result.label),
                detail = result.detail,
                routeId = result.routeId,
                params = result.params,
                state = result.state,
            })
        end
    end

    table.sort(rows, function(left, right)
        if (left.actionId and 0 or 1) == (right.actionId and 0 or 1) then
            return tostring(left.label) < tostring(right.label)
        end
        return left.actionId ~= nil
    end)
    limit = limit or 40
    while #rows > limit do
        table.remove(rows)
    end
    return rows
end

function Addon:RunCommandPaletteAction(actionId, params)
    if actionId == "scan_roster" then
        local roster = self.RecordRaidMemoryRoster and self:RecordRaidMemoryRoster("command palette") or {}
        return true, "Roster scanned: " .. tostring(#(roster or {})) .. " player(s).", "memory.home"
    elseif actionId == "import_gargul" then
        local message = "Gargul import is not loaded."
        if self.ImportRecentGargulAwards then
            local _
            _, message = self:ImportRecentGargulAwards(12)
        end
        return true, message, "memory.loot"
    elseif actionId == "toggle_recorder" then
        if not self.SetLiveRecorderEnabled then
            return false, "Live recorder is not loaded."
        end
        self:SetLiveRecorderEnabled(not self:IsLiveRecorderEnabled())
        return true, "Live recorder " .. (self:IsLiveRecorderEnabled() and "ON" or "OFF") .. ".", "tools.recorder"
    elseif actionId == "end_session" then
        local ended = self.EndRaidMemorySession and self:EndRaidMemorySession()
        return ended == true, ended and "Raid Memory session ended." or "No active Raid Memory session.", "memory.sessions"
    elseif actionId == "print_export" then
        for _, line in ipairs(self.GetRaidExportLines and self:GetRaidExportLines("discord") or { "Raid export is not loaded." }) do
            self:Print(line)
        end
        return true, "Latest raid export printed.", "memory.export"
    elseif actionId == "toggle_dock" then
        if self.ToggleContextDock then
            self:ToggleContextDock()
            return true, "Context dock toggled.", "tools.palette"
        end
        return false, "Context dock UI is not loaded."
    elseif actionId == "toggle_risk_overlay" then
        if self.TogglePlayerRiskOverlay then
            self:TogglePlayerRiskOverlay()
            return true, "Player risk overlay toggled.", "tools.risk"
        end
        return false, "Player risk overlay UI is not loaded."
    elseif actionId == "toggle_timeline_bar" then
        if self.ToggleLiveTimelineBar then
            self:ToggleLiveTimelineBar()
            return true, "Live timeline bar toggled.", "tools.timelinebar"
        end
        return false, "Live timeline bar UI is not loaded."
    elseif actionId == "calibrate_archimonde_failure" then
        if self.ApplyLastArchimondeTearsFailureCalibration then
            local ok, message = self:ApplyLastArchimondeTearsFailureCalibration()
            return ok, message, "tools.timers", { encounterId = "archimonde" }
        end
        return false, "Mechanic calibration is not loaded."
    elseif actionId == "share_archimonde_calibration" then
        if self.BroadcastMechanicCalibration and self.GetMechanicCalibrationProfile then
            local profile = self:GetMechanicCalibrationProfile("archimonde:air_burst:tears")
            local sent = self:BroadcastMechanicCalibration("archimonde:air_burst:tears", profile)
            return sent == true, sent and "Archimonde Tears calibration shared." or "Calibration was not shared: not grouped, disabled, or throttled.", "tools.timers", { encounterId = "archimonde" }
        end
        return false, "Mechanic calibration is not loaded."
    end
    return false, "Unknown command palette action."
end

function Addon:GetPullReplayRows(encounterOrId, limit)
    local encounter = resolveEncounter(self, encounterOrId)
    local rows = {}
    local history = self.charDB and self.charDB.pullHistory or {}
    local function includePull(pull)
        return pull and (not encounter or pull.encounterId == encounter.id)
    end

    local livePull = self.pull
    if includePull(livePull) and not livePull.endedAt then
        local liveEncounter = livePull.encounterId and self:GetEncounter(livePull.encounterId) or encounter
        table.insert(rows, {
            kind = "pull",
            state = "selected",
            title = "Live pull: " .. tostring(liveEncounter and liveEncounter.name or livePull.encounterId or "Unknown"),
            detail = "Started " .. formatDuration(currentTime() - (livePull.startedAt or currentTime())) .. " ago.",
        })
        for _, event in ipairs(self.recentDamage or {}) do
            local eventEncounter, ability
            if event.spellId then
                eventEncounter, ability = self:FindEncounterByAbility(event.spellId)
            end
            if eventEncounter and eventEncounter.id == livePull.encounterId then
                table.insert(rows, {
                    kind = "event",
                    state = ability and "danger" or "muted",
                    title = formatDuration((event.time or currentTime()) - (livePull.startedAt or event.time or currentTime())) .. " - " .. tostring(event.spellName or (ability and ability.name) or "Damage"),
                    detail = tostring(event.amount or 0) .. " damage from " .. tostring(event.sourceName or "unknown source"),
                })
            end
        end
    end

    for index = #history, 1, -1 do
        local pull = history[index]
        if includePull(pull) then
            local pullEncounter = pull.encounterId and self:GetEncounter(pull.encounterId) or encounter
            table.insert(rows, {
                kind = "pull",
                state = pull.success and "expanded" or "danger",
                title = tostring(pullEncounter and pullEncounter.name or pull.encounterId or "Unknown") .. " - " .. (pull.success and "kill" or "wipe"),
                detail = "Duration " .. formatDuration(pull.duration) .. " / deaths " .. tostring(#(pull.deaths or {})) .. " / avoidable groups " .. tostring(countMap(pull.avoidable)),
            })

            for deathIndex, death in ipairs(pull.deaths or {}) do
                table.insert(rows, {
                    kind = "death",
                    state = "danger",
                    title = formatDuration((death.time or pull.startedAt or 0) - (pull.startedAt or death.time or 0)) .. " - Death: " .. tostring(death.name or "Unknown"),
                    detail = death.lastAlert and tostring(death.lastAlert.text or death.lastAlert.reason or "After addon alert") or "No linked alert saved.",
                })
                if deathIndex >= 8 then
                    break
                end
            end

            local damage = {}
            for abilityId, data in pairs(pull.damageByAbility or {}) do
                table.insert(damage, {
                    abilityId = abilityId,
                    name = data.name,
                    amount = data.amount or 0,
                    count = data.count or 0,
                })
            end
            table.sort(damage, function(left, right)
                if left.amount == right.amount then
                    return left.count > right.count
                end
                return left.amount > right.amount
            end)
            for damageIndex, data in ipairs(damage) do
                table.insert(rows, {
                    kind = "summary",
                    state = damageIndex <= 2 and "selected" or "muted",
                    title = tostring(data.name or data.abilityId),
                    detail = tostring(data.amount or 0) .. " total damage over " .. tostring(data.count or 0) .. " hit(s). Older pull data stores this as an aggregate.",
                })
                if damageIndex >= 6 then
                    break
                end
            end
        end
        if limit and #rows >= limit then
            break
        end
    end

    if #rows == 0 then
        table.insert(rows, routeRow("No pull replay data", "Run with combat tracking enabled, then kill or wipe on a supported boss.", "tools.recorder", nil, "muted"))
    end
    return rows
end

local assignmentRoleHints = {
    interrupt = "Interrupt",
    dispel = "Decurser",
    purge = "Decurser",
    soak = "Soaker",
    tank = "Special Tank",
    kite = "Kiter",
    click = "Special",
    control = "Special",
    special = "Special",
}

local function assignmentRoleForAbility(addon, ability)
    local kind = ability and (ability.assignmentType or addon:InferAssignmentType(nil, ability.name, ability.normalText)) or "special"
    kind = Utils.NormalizeKey(kind or "special")
    return assignmentRoleHints[kind] or assignmentRoleHints[Utils.NormalizeKey(ability and ability.name or "")] or "Special"
end

function Addon:GetAssignmentSuggestionRows(encounterOrId, limit)
    local encounter = resolveEncounter(self, encounterOrId)
    local rows = {}
    if not encounter then
        return { routeRow("No boss selected", "Target or open a supported boss before generating suggestions.", "raids.home", nil, "muted") }
    end

    local coverage = self.GetAssignmentCoverage and self:GetAssignmentCoverage(encounter) or { lines = {}, total = 0, covered = 0, missing = 0 }
    table.sort(coverage.lines or {}, function(left, right)
        if (left.assigned or 0) == (right.assigned or 0) then
            return self:GetAlertPriority(left.ability and left.ability.priority) > self:GetAlertPriority(right.ability and right.ability.priority)
        end
        return (left.assigned or 0) < (right.assigned or 0)
    end)

    for _, entry in ipairs(coverage.lines or {}) do
        local ability = entry.ability
        local role = assignmentRoleForAbility(self, ability)
        table.insert(rows, {
            label = ((entry.assigned or 0) > 0 and "Covered: " or "Missing: ") .. tostring(ability and ability.name or entry.text),
            detail = tostring(role) .. " / " .. tostring(ability and (ability.normalText or ability.newPlayerText or ability.impact) or entry.text),
            routeId = "tools.assignments",
            params = { encounterId = encounter.id },
            state = (entry.assigned or 0) > 0 and "expanded" or "danger",
        })
    end

    local templates = self.GetAssignmentTemplates and self:GetAssignmentTemplates(encounter.id) or {}
    for _, template in ipairs(templates) do
        table.insert(rows, {
            label = "Template: " .. tostring(template.name or template.id),
            detail = tostring(#(template.slots or {})) .. " slot(s). Apply from the assignment board, then adjust names before broadcast.",
            routeId = "tools.assignments",
            params = { encounterId = encounter.id },
            state = "selected",
        })
    end

    if #rows == 0 then
        table.insert(rows, routeRow("No assignment gaps", "No assignment-gated mechanics are registered for this boss.", "boss.guide", { encounterId = encounter.id, section = "assignments" }, "expanded"))
    end
    limit = limit or 40
    while #rows > limit do
        table.remove(rows)
    end
    return rows
end

function Addon:GetBossModTimerIntelligenceRows(encounterOrId, limit)
    local encounter = resolveEncounter(self, encounterOrId)
    local rows = {}
    local status = self.GetBossModIntegrationStatus and self:GetBossModIntegrationStatus() or { available = false, timerCount = 0 }
    table.insert(rows, {
        label = "Boss-mod feed",
        detail = (status.available and "DBM/BigWigs detected" or "No supported boss mod detected") .. " / active timers " .. tostring(status.timerCount or 0),
        state = status.available and "expanded" or "muted",
    })

    if self.GetBossModReplacementRows then
        for _, replacementRow in ipairs(self:GetBossModReplacementRows(encounter, 4) or {}) do
            table.insert(rows, replacementRow)
            if limit and #rows >= limit then
                return rows
            end
        end
    end

    local replacementProviders = {
        { fn = "GetSelfServiceRolePackRows", count = 6 },
        { fn = "GetTimerSyncHealthRows", count = 5, global = true },
        { fn = "GetMechanicCalibrationRows", count = 8 },
        { fn = "GetExactTimerFactoryRows", count = 5 },
        { fn = "GetBossModuleHealthRows", count = 4 },
        { fn = "GetTimerReplayHarnessRows", count = 5 },
        { fn = "GetProximityRadarRows", count = 5 },
        { fn = "GetMechanicMiniFrameRows", count = 4 },
        { fn = "GetPostPullTimerAccuracyRows", count = 5 },
        { fn = "GetTimerNoiseAutopilotRows", count = 5 },
        { fn = "GetBigWigsMigrationRows", count = 3 },
    }
    for _, provider in ipairs(replacementProviders) do
        if self[provider.fn] then
            local providerRows = provider.global and self[provider.fn](self, provider.count) or self[provider.fn](self, encounter, provider.count)
            for _, providerRow in ipairs(providerRows or {}) do
                table.insert(rows, providerRow)
                if limit and #rows >= limit then
                    return rows
                end
            end
        end
    end

    if encounter and self.GetTimerCoverageRows then
        for _, coverageRow in ipairs(self:GetTimerCoverageRows(encounter, 5) or {}) do
            table.insert(rows, coverageRow)
            if limit and #rows >= limit then
                return rows
            end
        end
    end

    if encounter and self.GetEnrichedEncounterTimers then
        for _, timer in ipairs(self:GetEnrichedEncounterTimers(encounter, 8, { includeHidden = true }) or {}) do
            table.insert(rows, {
                label = "Live: " .. tostring(timer.label or "Boss timer"),
                detail = "in " .. formatDuration(timer.remaining) .. " / " .. tostring(timer.accuracyLabel or "Approx") .. " / " .. tostring(timer.source or "TRC") .. " / confidence " .. tostring(timer.confidenceScore or 0) .. "% / risk " .. tostring(timer.riskScore or 0) .. " / owner " .. tostring(timer.ownerLabel or "raid lead") .. " / " .. tostring(timer.noiseLabel or "shown"),
                state = timer.riskState or timer.confidenceState or "expanded",
                routeId = "tools.timelinebar",
                params = { encounterId = encounter.id },
            })
            if limit and #rows >= limit then
                return rows
            end
        end
    end

    if encounter and self.GetTimerNoiseBudgetRows then
        for _, noiseRow in ipairs(self:GetTimerNoiseBudgetRows(encounter, 2) or {}) do
            table.insert(rows, noiseRow)
            if limit and #rows >= limit then
                return rows
            end
        end
    end

    if encounter and self.GetTimerAbilityOptionRows then
        for _, optionRow in ipairs(self:GetTimerAbilityOptionRows(encounter, 5) or {}) do
            table.insert(rows, optionRow)
            if limit and #rows >= limit then
                return rows
            end
        end
    end

    if encounter and self.GetRoleTimerRows then
        for _, roleRow in ipairs(self:GetRoleTimerRows(encounter, 4) or {}) do
            roleRow.label = "Role: " .. tostring(roleRow.label)
            table.insert(rows, roleRow)
            if limit and #rows >= limit then
                return rows
            end
        end
    end

    if encounter and self.GetTimerAccuracyDashboardRows then
        for _, accuracyRow in ipairs(self:GetTimerAccuracyDashboardRows(encounter, 5) or {}) do
            table.insert(rows, accuracyRow)
            if limit and #rows >= limit then
                return rows
            end
        end
    end

    if encounter and self.GetTimerReplayRows then
        for _, replayRow in ipairs(self:GetTimerReplayRows(encounter, 4) or {}) do
            replayRow.label = "Replay: " .. tostring(replayRow.label)
            table.insert(rows, replayRow)
            if limit and #rows >= limit then
                return rows
            end
        end
    end

    if encounter and self.GetCustomEncounterTimerRows then
        for _, customRow in ipairs(self:GetCustomEncounterTimerRows(encounter, 3) or {}) do
            table.insert(rows, customRow)
            if limit and #rows >= limit then
                return rows
            end
        end
    end

    if encounter and self.GetObservedAbilityTimerRows then
        for _, observedRow in ipairs(self:GetObservedAbilityTimerRows(encounter, 12) or {}) do
            table.insert(rows, observedRow)
            if limit and #rows >= limit then
                return rows
            end
        end
    end

    if encounter and self.GetSpecialWarningRows then
        for _, specialRow in ipairs(self:GetSpecialWarningRows(encounter, 12) or {}) do
            table.insert(rows, specialRow)
            if limit and #rows >= limit then
                return rows
            end
        end
    end

    local timers = self.GetExternalTimersForEncounter and self:GetExternalTimersForEncounter(encounter) or {}
    for _, timer in ipairs(timers) do
        local ability
        if timer.spellId then
            local timerEncounter
            timerEncounter, ability = self:FindEncounterByAbility(timer.spellId)
            if not encounter then
                encounter = timerEncounter
            end
        end
        local remaining = math.max(0, (timer.expiresAt or currentTime()) - currentTime())
        local guide = ability and (ability.normalText or ability.newPlayerText or ability.impact) or "No mapped guide mechanic for this timer yet."
        table.insert(rows, {
            label = tostring(timer.label or (ability and ability.name) or "Boss timer"),
            detail = tostring(timer.source or "BossMod") .. " / next in " .. formatDuration(remaining) .. " / " .. tostring(guide),
            state = ability and "selected" or "muted",
        })
        if limit and #rows >= limit then
            return rows
        end
    end

    if #timers == 0 then
        if encounter then
            for _, ability in ipairs(encounter.abilities or {}) do
                if ability.timing or ability.cooldown or ability.frequency then
                    table.insert(rows, {
                        label = tostring(ability.name),
                        detail = tostring(self.FormatSpellTiming and self:FormatSpellTiming(encounter, ability) or ability.timing or ability.cooldown or ability.frequency),
                        state = "muted",
                    })
                    if limit and #rows >= limit then
                        break
                    end
                end
            end
        else
            table.insert(rows, routeRow("No boss selected", "Open a boss guide or target a supported boss to see static timer expectations.", "raids.home", nil, "muted"))
        end
    end
    return rows
end

function Addon:GetBossValidationRows(encounterOrId)
    local encounter = resolveEncounter(self, encounterOrId)
    local rows = {}
    if not encounter then
        return rows
    end
    table.insert(rows, {
        encounter = encounter,
        abilityId = "encounter",
        label = encounter.name,
        detail = "Overall boss guide validation.",
        validation = self.GetContentValidation and self:GetContentValidation(encounter.id, "encounter") or nil,
        state = "selected",
    })
    for _, ability in ipairs(encounter.abilities or {}) do
        local validation = self.GetContentValidation and self:GetContentValidation(encounter.id, ability.id) or nil
        table.insert(rows, {
            encounter = encounter,
            ability = ability,
            abilityId = ability.id,
            label = ability.name,
            detail = tostring(ability.normalText or ability.newPlayerText or ability.impact or "Mechanic validation."),
            validation = validation,
            state = validation and (validation.status == "combat_log_tested" and "expanded" or "selected") or "danger",
        })
    end
    return rows
end

function Addon:GetRaidAttendanceCalendarRows(limit)
    local sessions = self.GetRaidMemorySessions and self:GetRaidMemorySessions(limit or 24) or {}
    local rows = {}
    for _, session in ipairs(sessions) do
        local summary = self:GetRaidMemorySessionSummary(session)
        local noLoot = self.GetRaidMemorySessionNoLootPlayers and self:GetRaidMemorySessionNoLootPlayers(session, 8) or {}
        local tagged = {}
        for _, key in ipairs(session.playerOrder or {}) do
            local player = self.profile and self.profile.raidMemory and self.profile.raidMemory.players and self.profile.raidMemory.players[key]
            if player and player.tag then
                table.insert(tagged, player)
            end
        end
        table.insert(rows, {
            session = session,
            summary = summary,
            noLoot = noLoot,
            tagged = tagged,
            label = formatDate(summary.startedAt) .. " - " .. tostring(summary.instanceName or "Unknown raid"),
            detail = "players " .. tostring(summary.playerCount or 0) .. " / bosses " .. tostring(summary.bossKills or 0) .. " / tries " .. tostring(summary.attempts or 0) .. " / loot " .. tostring(summary.lootCount or 0),
            state = session.sandbox and "muted" or (summary.bossKills and summary.bossKills > 0 and "expanded" or "selected"),
        })
    end
    return rows
end

function Addon:GetRaidAttendanceMatrixRows(limitPlayers, limitSessions)
    local memory = ensureMemory(self)
    local sessions = self.GetRaidMemorySessions and self:GetRaidMemorySessions(limitSessions or 12) or {}
    local rows = {}
    for key, player in pairs(memory.players or {}) do
        local attended = 0
        local marks = {}
        for _, session in ipairs(sessions) do
            local present = session.players and session.players[key] ~= nil
            if present then
                attended = attended + 1
            end
            table.insert(marks, present and "Y" or ".")
        end
        if #sessions > 0 then
            table.insert(rows, {
                playerKey = key,
                playerName = player.name or key,
                displayName = player.displayName or shortName(key),
                classFile = player.classFile,
                attended = attended,
                total = #sessions,
                rate = attended / #sessions * 100,
                marks = table.concat(marks, " "),
                tag = player.tag,
            })
        end
    end
    table.sort(rows, function(left, right)
        if left.rate == right.rate then
            return tostring(left.displayName) < tostring(right.displayName)
        end
        return left.rate < right.rate
    end)
    limitPlayers = limitPlayers or 60
    while #rows > limitPlayers do
        table.remove(rows)
    end
    return rows
end

function Addon:SaveRaidMemoryWishlistPreset(name, playerName)
    name = Utils.Trim(name or "")
    if name == "" then
        return false, "Preset name is required."
    end
    playerName = Utils.Trim(playerName or "")
    if playerName == "" and UnitName then
        playerName = UnitName("player") or ""
    end
    if playerName == "" then
        return false, "Player name is required."
    end
    local wishes = self.GetRaidMemoryPlayerWishlist and self:GetRaidMemoryPlayerWishlist(playerName, 80) or {}
    if #wishes == 0 then
        return false, "No wishlist entries found for " .. tostring(playerName) .. "."
    end

    local memory = ensureMemory(self)
    local key = Utils.NormalizeKey(name)
    if not memory.wishlistPresets[key] then
        table.insert(memory.wishlistPresetOrder, 1, key)
    end
    local items = {}
    for _, wish in ipairs(wishes) do
        table.insert(items, {
            itemId = wish.itemId,
            itemName = wish.itemName,
            itemLink = wish.itemLink,
            note = wish.note,
            priority = wish.priority,
        })
    end
    memory.wishlistPresets[key] = {
        key = key,
        name = name,
        sourcePlayer = playerName,
        updatedAt = now(),
        items = items,
    }
    capOrderedMap(memory.wishlistPresets, memory.wishlistPresetOrder, 30)
    return true, "Wishlist preset saved: " .. name .. " (" .. tostring(#items) .. " item(s))."
end

function Addon:ApplyRaidMemoryWishlistPreset(name, playerName)
    local memory = ensureMemory(self)
    local key = Utils.NormalizeKey(name or "")
    local preset = memory.wishlistPresets[key]
    if not preset then
        return false, "Wishlist preset not found."
    end
    playerName = Utils.Trim(playerName or "")
    if playerName == "" and UnitName then
        playerName = UnitName("player") or ""
    end
    if playerName == "" then
        return false, "Target player is required."
    end
    local applied = 0
    for _, item in ipairs(preset.items or {}) do
        local value = item.itemLink or item.itemId
        if value then
            local ok = self:SetRaidMemoryWishlist(playerName, value, item.note, item.priority)
            if ok then
                applied = applied + 1
            end
        end
    end
    return applied > 0, "Applied " .. tostring(applied) .. " wishlist item(s) to " .. tostring(playerName) .. "."
end

function Addon:DeleteRaidMemoryWishlistPreset(name)
    local memory = ensureMemory(self)
    local key = Utils.NormalizeKey(name or "")
    local existed = memory.wishlistPresets[key] ~= nil
    memory.wishlistPresets[key] = nil
    removeListValue(memory.wishlistPresetOrder, key)
    return existed, existed and "Wishlist preset deleted." or "Wishlist preset not found."
end

function Addon:GetRaidMemoryWishlistPresetRows(limit)
    local memory = ensureMemory(self)
    local rows = {}
    for _, key in ipairs(memory.wishlistPresetOrder or {}) do
        local preset = memory.wishlistPresets[key]
        if preset then
            table.insert(rows, preset)
            if limit and #rows >= limit then
                break
            end
        end
    end
    return rows
end

function Addon:ExportRaidMemoryBackup()
    local memory = ensureMemory(self)
    local parts = {
        "TRCB1",
        "version=" .. encode(self.version or ""),
        "exportedAt=" .. encode(tostring(now())),
    }
    local tagIndex = 1
    for key, player in pairs(memory.players or {}) do
        if player.tag or (player.note and player.note ~= "") then
            table.insert(parts, "tag_" .. tostring(tagIndex) .. "=" .. encodeFieldList({
                player.name or key,
                player.tag or "note",
                player.note or "",
            }))
            tagIndex = tagIndex + 1
        end
    end
    for index, wishKey in ipairs(memory.wishlistOrder or {}) do
        local wish = memory.wishlist[wishKey]
        if wish then
            table.insert(parts, "wish_" .. tostring(index) .. "=" .. encodeFieldList({
                wish.playerName or wish.playerKey or "",
                wish.itemLink or tostring(wish.itemId or ""),
                wish.itemName or "",
                wish.note or "",
                wish.priority or "",
            }))
        end
    end
    local validationIndex = 1
    for key, validation in pairs((self.charDB and self.charDB.contentValidation) or {}) do
        local encounterId, abilityId = tostring(key):match("^(.-):(.*)$")
        if validation and encounterId and abilityId then
            table.insert(parts, "validation_" .. tostring(validationIndex) .. "=" .. encodeFieldList({
                encounterId,
                abilityId,
                validation.status or "",
                validation.note or "",
            }))
            validationIndex = validationIndex + 1
        end
    end
    return table.concat(parts, ";")
end

function Addon:ImportRaidMemoryBackup(importString)
    importString = Utils.Trim(importString or "")
    if importString:sub(1, 5) ~= "TRCB1" then
        return false, "Import failed: backup must start with TRCB1."
    end

    local imported = { tags = 0, wishes = 0, validations = 0 }
    for part in importString:gmatch("[^;]+") do
        local key, rawValue = part:match("^([^=]+)=(.*)$")
        if key and key:find("^tag_") then
            local fields = decodeFieldList(rawValue)
            if fields[1] and fields[1] ~= "" then
                local ok = self:SetRaidMemoryTag(fields[1], fields[2], fields[3])
                if ok then
                    imported.tags = imported.tags + 1
                end
            end
        elseif key and key:find("^wish_") then
            local fields = decodeFieldList(rawValue)
            if fields[1] and fields[1] ~= "" and fields[2] and fields[2] ~= "" then
                local ok = self:SetRaidMemoryWishlist(fields[1], fields[2], fields[4], fields[5])
                if ok then
                    imported.wishes = imported.wishes + 1
                end
            end
        elseif key and key:find("^validation_") then
            local fields = decodeFieldList(rawValue)
            if fields[1] and fields[1] ~= "" and self.SetContentValidation then
                self:SetContentValidation(fields[1], fields[2] ~= "" and fields[2] or "encounter", fields[3] ~= "" and fields[3] or "needs_review", fields[4])
                imported.validations = imported.validations + 1
            end
        end
    end
    return true, "Imported backup: tags " .. tostring(imported.tags) .. ", wishes " .. tostring(imported.wishes) .. ", validations " .. tostring(imported.validations) .. "."
end

function Addon:SaveRaidMemoryBackupSnapshot()
    local memory = ensureMemory(self)
    local timestamp = now()
    local key = "backup:" .. tostring(timestamp)
    local value = self:ExportRaidMemoryBackup()
    memory.backups[key] = {
        key = key,
        value = value,
        createdAt = timestamp,
        size = value:len(),
    }
    table.insert(memory.backupOrder, 1, key)
    capOrderedMap(memory.backups, memory.backupOrder, 8)
    return memory.backups[key]
end

function Addon:GetRaidMemoryBackupRows(limit)
    local memory = ensureMemory(self)
    local rows = {}
    for _, key in ipairs(memory.backupOrder or {}) do
        local backup = memory.backups[key]
        if backup then
            table.insert(rows, backup)
            if limit and #rows >= limit then
                break
            end
        end
    end
    return rows
end

function Addon:GetRaidMemoryBackupLines(limit)
    local value = self:ExportRaidMemoryBackup()
    local lines = {
        "Portable backup includes private player tags, wishlist entries, and validation notes.",
        "Full raid sessions and loot history stay in SavedVariables and should be backed up from the WTF folder if needed.",
        "Size: " .. tostring(value:len()) .. " characters.",
    }
    limit = tonumber(limit) or 360
    local index = 1
    while index <= value:len() do
        table.insert(lines, value:sub(index, index + limit - 1))
        index = index + limit
    end
    return lines
end

function Addon:SeedRaidMemorySandbox()
    local memory = ensureMemory(self)
    local timestamp = now()
    local realm = currentRealm()
    local sessionId = "sandbox:" .. tostring(timestamp)
    local raidId = "serpentshrine_cavern"
    local raid = self.raids and self.raids[raidId]
    local players = {
        { key = "TRCTank-" .. realm, displayName = "TRCTank", classFile = "WARRIOR", tag = "reliable" },
        { key = "TRCHeals-" .. realm, displayName = "TRCHeals", classFile = "PRIEST", tag = "good" },
        { key = "TRCMage-" .. realm, displayName = "TRCMage", classFile = "MAGE" },
        { key = "TRCRogue-" .. realm, displayName = "TRCRogue", classFile = "ROGUE", tag = "avoid", note = "Sandbox avoid example" },
        { key = "TRCLock-" .. realm, displayName = "TRCLock", classFile = "WARLOCK" },
        { key = "TRCHunter-" .. realm, displayName = "TRCHunter", classFile = "HUNTER" },
        { key = "TRCShaman-" .. realm, displayName = "TRCShaman", classFile = "SHAMAN" },
        { key = "TRCPaladin-" .. realm, displayName = "TRCPaladin", classFile = "PALADIN" },
        { key = "TRCDruid-" .. realm, displayName = "TRCDruid", classFile = "DRUID" },
        { key = "TRCPriest-" .. realm, displayName = "TRCPriest", classFile = "PRIEST" },
    }
    local session = {
        id = sessionId,
        sandbox = true,
        startedAt = timestamp - 7200,
        firstMobKillAt = timestamp - 7100,
        firstMobKillName = "Coilfang Defender",
        lastBossKillAt = timestamp - 1800,
        endedAt = timestamp - 1200,
        duration = 6000,
        instanceName = raid and raid.name or "Serpentshrine Cavern",
        raidId = raidId,
        players = {},
        playerOrder = {},
        loot = {},
        lootOrder = {},
        attempts = {},
        attemptOrder = {},
        kills = {},
        killOrder = {},
        rolls = {},
        rollOrder = {},
    }
    for _, playerData in ipairs(players) do
        memory.players[playerData.key] = memory.players[playerData.key] or {
            name = playerData.key,
            displayName = playerData.displayName,
            firstSeenAt = timestamp - 7200,
            joins = 0,
            lootCount = 0,
            sandbox = true,
        }
        local player = memory.players[playerData.key]
        player.displayName = playerData.displayName
        player.classFile = playerData.classFile
        player.lastSeenAt = timestamp - 1200
        player.lastRaid = session.instanceName
        player.lastSessionId = sessionId
        player.sandbox = true
        if playerData.tag then
            player.tag = playerData.tag
            player.note = playerData.note
        end
        session.players[playerData.key] = {
            name = playerData.key,
            displayName = playerData.displayName,
            classFile = playerData.classFile,
            joinedAt = timestamp - 7200,
        }
        table.insert(session.playerOrder, playerData.key)
    end

    local encounterIds = { "hydross", "lurker_below", "leotheras", "fathomlord_karathress", "morogrim_tidewalker", "vashj" }
    for index, encounterId in ipairs(encounterIds) do
        local encounter = self:GetEncounter(encounterId)
        if encounter then
            local attempts = index == #encounterIds and 3 or 1
            local kills = index == #encounterIds and 1 or 1
            local wipes = attempts - kills
            session.attempts[encounterId] = {
                encounterId = encounterId,
                encounterName = encounter.name,
                raidId = encounter.raidId,
                raidName = encounter.raidName,
                attempts = attempts,
                kills = kills,
                wipes = wipes,
                totalDuration = attempts * (260 + index * 18),
                killDuration = kills > 0 and (260 + index * 18) or 0,
                bestKillDuration = kills > 0 and (260 + index * 18) or nil,
                lastSuccess = kills > 0,
                lastAttemptAt = timestamp - (6000 - index * 700),
            }
            table.insert(session.attemptOrder, encounterId)
            session.kills[encounterId] = kills
            table.insert(session.killOrder, encounterId)
        end
    end

    local sampleLoot = {}
    for itemId, intel in pairs(self.lootByItemId or {}) do
        for _, source in ipairs(intel.sources or {}) do
            local tracked = not self.IsTrackedEpicLootAward or self:IsTrackedEpicLootAward({ itemId = itemId, itemQuality = intel.quality })
            if source.raidId == raidId and tracked then
                table.insert(sampleLoot, { itemId = itemId, intel = intel, source = source })
                break
            end
        end
        if #sampleLoot >= 4 then
            break
        end
    end
    for index, loot in ipairs(sampleLoot) do
        local player = players[((index - 1) % #players) + 1]
        local lootKey = "sandboxloot:" .. tostring(sessionId) .. ":" .. tostring(loot.itemId)
        local entry = {
            key = lootKey,
            sandbox = true,
            sessionId = sessionId,
            playerKey = player.key,
            playerName = player.key,
            itemId = loot.itemId,
            itemName = loot.intel.name,
            itemQuality = loot.intel.quality,
            itemQualityRank = 4,
            timestamp = timestamp - (5000 - index * 600),
            source = "sandbox",
            raidId = loot.source.raidId,
            raidName = loot.source.raidName,
            encounterId = loot.source.encounterId,
            bossName = loot.source.sourceName or loot.source.statisticBossName,
            dropRate = loot.source.dropRate,
            awardedBy = players[1].key,
            raidLeaderName = players[1].key,
            lootMethod = "master",
        }
        memory.lootLog[lootKey] = entry
        table.insert(memory.lootOrder, lootKey)
        session.loot[lootKey] = true
        table.insert(session.lootOrder, lootKey)
        local memoryPlayer = memory.players[player.key]
        if memoryPlayer then
            memoryPlayer.lootCount = (memoryPlayer.lootCount or 0) + 1
            memoryPlayer.lastLootAt = entry.timestamp
            memoryPlayer.lastLoot = entry.itemName
        end
    end

    if sampleLoot[1] then
        self:SetRaidMemoryWishlist(players[3].key, sampleLoot[1].itemId, "Sandbox BiS preset example")
        local wishKey = players[3].key .. ":" .. tostring(sampleLoot[1].itemId)
        if memory.wishlist[wishKey] then
            memory.wishlist[wishKey].sandbox = true
        end
    end

    memory.sessions[sessionId] = session
    table.insert(memory.sessionOrder, sessionId)
    return true, "Sandbox raid memory seeded."
end

function Addon:ClearRaidMemorySandbox()
    local memory = ensureMemory(self)
    local removed = { sessions = 0, players = 0, loot = 0, wishes = 0 }
    for key, session in pairs(memory.sessions or {}) do
        if session.sandbox then
            memory.sessions[key] = nil
            removeListValue(memory.sessionOrder, key)
            removed.sessions = removed.sessions + 1
        end
    end
    for key, entry in pairs(memory.lootLog or {}) do
        if entry.sandbox then
            memory.lootLog[key] = nil
            removeListValue(memory.lootOrder, key)
            removed.loot = removed.loot + 1
        end
    end
    for key, wish in pairs(memory.wishlist or {}) do
        if wish.sandbox then
            memory.wishlist[key] = nil
            removeListValue(memory.wishlistOrder, key)
            removed.wishes = removed.wishes + 1
        end
    end
    for key, player in pairs(memory.players or {}) do
        if player.sandbox then
            memory.players[key] = nil
            removed.players = removed.players + 1
        end
    end
    return true, "Sandbox cleared: sessions " .. tostring(removed.sessions) .. ", players " .. tostring(removed.players) .. ", loot " .. tostring(removed.loot) .. ", wishes " .. tostring(removed.wishes) .. "."
end

function Addon:GetRaidMemorySandboxLines()
    local memory = ensureMemory(self)
    local sessions, players, loot, wishes = 0, 0, 0, 0
    for _, session in pairs(memory.sessions or {}) do
        if session.sandbox then
            sessions = sessions + 1
        end
    end
    for _, player in pairs(memory.players or {}) do
        if player.sandbox then
            players = players + 1
        end
    end
    for _, entry in pairs(memory.lootLog or {}) do
        if entry.sandbox then
            loot = loot + 1
        end
    end
    for _, wish in pairs(memory.wishlist or {}) do
        if wish.sandbox then
            wishes = wishes + 1
        end
    end
    return {
        "Sandbox objects are marked and removable without touching real raid history.",
        "Sandbox sessions: " .. tostring(sessions),
        "Sandbox players: " .. tostring(players),
        "Sandbox loot: " .. tostring(loot),
        "Sandbox wishes: " .. tostring(wishes),
    }
end

local classUtilityRules = {
    { key = "bloodlust", label = "Bloodlust/Heroism", classes = { SHAMAN = true }, minimum = 1 },
    { key = "blessings", label = "Paladin blessings", classes = { PALADIN = true }, minimum = 1 },
    { key = "healthstones", label = "Healthstones/Soulstone", classes = { WARLOCK = true }, minimum = 1 },
    { key = "fortitude", label = "Fortitude/Spirit", classes = { PRIEST = true }, minimum = 1 },
    { key = "intellect", label = "Arcane Intellect", classes = { MAGE = true }, minimum = 1 },
    { key = "combatrez", label = "Combat resurrection", classes = { DRUID = true }, minimum = 1 },
    { key = "interrupts", label = "Interrupts", classes = { ROGUE = true, WARRIOR = true, SHAMAN = true, MAGE = true, WARLOCK = true }, minimum = 3 },
    { key = "dispels", label = "Dispels/cleanses", classes = { PRIEST = true, PALADIN = true, SHAMAN = true, DRUID = true }, minimum = 3 },
    { key = "misdirect", label = "Hunter pulls/Misdirection", classes = { HUNTER = true }, minimum = 1 },
}

local roleClassHints = {
    tank = { WARRIOR = true, PALADIN = true, DRUID = true },
    healer = { PRIEST = true, PALADIN = true, SHAMAN = true, DRUID = true },
    interrupt = { ROGUE = true, WARRIOR = true, SHAMAN = true, MAGE = true, WARLOCK = true },
    dispel = { PRIEST = true, PALADIN = true, SHAMAN = true, DRUID = true },
    kiter = { HUNTER = true, MAGE = true, WARLOCK = true, DRUID = true },
    soaker = { WARRIOR = true, PALADIN = true, DRUID = true, ROGUE = true },
}

local function currentRoster()
    local roster = {}
    if IsInRaid and IsInRaid() then
        local count = GetNumGroupMembers and GetNumGroupMembers() or 0
        for index = 1, count do
            local unit = "raid" .. tostring(index)
            local name = UnitName and UnitName(unit) or nil
            if name then
                local _, classFile = UnitClass(unit)
                local subgroup = GetRaidRosterInfo and select(3, GetRaidRosterInfo(index)) or nil
                table.insert(roster, {
                    name = name,
                    unit = unit,
                    classFile = classFile,
                    subgroup = subgroup,
                    groupRole = UnitGroupRolesAssigned and UnitGroupRolesAssigned(unit) or "NONE",
                })
            end
        end
    elseif IsInGroup and IsInGroup() then
        local playerName = UnitName and UnitName("player") or "Player"
        local playerClass
        if UnitClass then
            local _
            _, playerClass = UnitClass("player")
        end
        table.insert(roster, {
            name = playerName,
            unit = "player",
            classFile = playerClass,
            groupRole = UnitGroupRolesAssigned and UnitGroupRolesAssigned("player") or "NONE",
        })
        local count = GetNumSubgroupMembers and GetNumSubgroupMembers() or 0
        for index = 1, count do
            local unit = "party" .. tostring(index)
            local name = UnitName and UnitName(unit) or nil
            if name then
                local _, classFile = UnitClass(unit)
                table.insert(roster, {
                    name = name,
                    unit = unit,
                    classFile = classFile,
                    groupRole = UnitGroupRolesAssigned and UnitGroupRolesAssigned(unit) or "NONE",
                })
            end
        end
    else
        local playerName = UnitName and UnitName("player") or "Player"
        local classFile
        if UnitClass then
            local _
            _, classFile = UnitClass("player")
        end
        table.insert(roster, {
            name = playerName,
            unit = "player",
            classFile = classFile,
            groupRole = UnitGroupRolesAssigned and UnitGroupRolesAssigned("player") or "NONE",
        })
    end
    table.sort(roster, function(left, right)
        return tostring(left.name) < tostring(right.name)
    end)
    return roster
end

local function abilityNeeds(ability, text)
    text = Utils.NormalizeKey((text or "") .. " " .. tostring(ability and ability.name or "") .. " " .. tostring(ability and ability.normalText or "") .. " " .. tostring(ability and ability.newPlayerText or "") .. " " .. tostring(ability and ability.impact or ""))
    return text
end

local function addNeed(needs, key, amount)
    needs[key] = (needs[key] or 0) + (amount or 1)
end

local function encounterRequirementCounts(addon, encounter)
    local needs = {
        tanks = 2,
        healers = 4,
        interrupts = 0,
        dispels = 0,
        soakers = 0,
        kiters = 0,
        specials = 0,
    }
    if not encounter then
        return needs
    end
    if encounter.raidId == "karazhan" or encounter.raidId == "zulaman" then
        needs.tanks = 2
        needs.healers = 2
    elseif encounter.raidId == "gruuls_lair" or encounter.raidId == "magtheridons_lair" then
        needs.tanks = 3
        needs.healers = 5
    else
        needs.tanks = 3
        needs.healers = 6
    end

    for _, ability in ipairs(encounter.abilities or {}) do
        local text = abilityNeeds(ability, ability.assignmentType)
        if ability.assignmentType == "interrupt" or text:find("interrupt", 1, true) or text:find("kick", 1, true) then
            addNeed(needs, "interrupts")
        end
        if ability.assignmentType == "dispel" or text:find("dispel", 1, true) or text:find("cleanse", 1, true) or text:find("decurse", 1, true) or text:find("purge", 1, true) then
            addNeed(needs, "dispels")
        end
        if ability.assignmentType == "soak" or text:find("soak", 1, true) or text:find("beam", 1, true) or text:find("cube", 1, true) then
            addNeed(needs, "soakers")
        end
        if ability.assignmentType == "kite" or text:find("kite", 1, true) or text:find("kiter", 1, true) then
            addNeed(needs, "kiters")
        end
        if ability.priority == "assigned_due" then
            addNeed(needs, "specials")
        end
    end
    needs.interrupts = math.max(needs.interrupts, needs.specials >= 4 and 2 or needs.interrupts)
    needs.dispels = math.max(needs.dispels, needs.specials >= 4 and 2 or needs.dispels)
    return needs
end

local function rosterCan(player, roleKey)
    local classFile = player and player.classFile
    if roleKey == "tank" and player and player.groupRole == "TANK" then
        return true
    elseif roleKey == "healer" and player and player.groupRole == "HEALER" then
        return true
    end
    local classes = roleClassHints[roleKey]
    return classes and classFile and classes[classFile] == true
end

local function roleKeyForAssignment(role, assignmentType, position, customText)
    local key = Utils.NormalizeKey(tostring(role or "") .. " " .. tostring(assignmentType or "") .. " " .. tostring(position or "") .. " " .. tostring(customText or ""))
    if key:find("main_tank", 1, true) or key:find("off_tank", 1, true) or key:find("special_tank", 1, true) or key:find("tank", 1, true) then
        return "tank"
    elseif key:find("healer", 1, true) or key:find("healing", 1, true) then
        return "healer"
    elseif key:find("interrupt", 1, true) or key:find("kick", 1, true) then
        return "interrupt"
    elseif key:find("dispel", 1, true) or key:find("cleanse", 1, true) or key:find("decurse", 1, true) then
        return "dispel"
    elseif key:find("kite", 1, true) or key:find("kiter", 1, true) then
        return "kiter"
    elseif key:find("soak", 1, true) or key:find("beam", 1, true) or key:find("cube", 1, true) then
        return "soaker"
    end
    return "special"
end

local function pickRosterPlayer(roster, used, roleKey)
    for _, player in ipairs(roster or {}) do
        if not used[player.name] and rosterCan(player, roleKey) then
            used[player.name] = true
            return player
        end
    end
    for _, player in ipairs(roster or {}) do
        if not used[player.name] then
            used[player.name] = true
            return player
        end
    end
    return nil
end

function Addon:GetCurrentRosterSnapshot()
    local roster = currentRoster()
    local snapshot = {
        roster = roster,
        size = #roster,
        classes = {},
        roles = { TANK = 0, HEALER = 0, DAMAGER = 0, NONE = 0 },
        utilities = {},
    }
    for _, player in ipairs(roster) do
        local classFile = player.classFile or "UNKNOWN"
        snapshot.classes[classFile] = (snapshot.classes[classFile] or 0) + 1
        local role = player.groupRole or "NONE"
        snapshot.roles[role] = (snapshot.roles[role] or 0) + 1
    end
    for _, rule in ipairs(classUtilityRules) do
        local count = 0
        for classFile, classCount in pairs(snapshot.classes) do
            if rule.classes[classFile] then
                count = count + classCount
            end
        end
        snapshot.utilities[rule.key] = {
            label = rule.label,
            count = count,
            minimum = rule.minimum,
            ready = count >= rule.minimum,
        }
    end
    return snapshot
end

function Addon:GetRaidCompRows(encounterOrId)
    local encounter = resolveEncounter(self, encounterOrId)
    local snapshot = self:GetCurrentRosterSnapshot()
    local needs = encounterRequirementCounts(self, encounter)
    local rows = {
        {
            label = "Raid size",
            detail = tostring(snapshot.size) .. " player(s) / tanks " .. tostring(snapshot.roles.TANK or 0) .. " / healers " .. tostring(snapshot.roles.HEALER or 0),
            state = snapshot.size >= 10 and "expanded" or "selected",
        },
    }
    local classParts = {}
    for classFile, count in pairs(snapshot.classes) do
        table.insert(classParts, tostring(classFile) .. " x" .. tostring(count))
    end
    table.sort(classParts)
    table.insert(rows, {
        label = "Class spread",
        detail = #classParts > 0 and table.concat(classParts, ", ") or "No roster snapshot yet.",
        state = #classParts > 0 and "muted" or "danger",
    })
    for _, rule in ipairs(classUtilityRules) do
        local utility = snapshot.utilities[rule.key]
        table.insert(rows, {
            label = utility.label,
            detail = tostring(utility.count) .. "/" .. tostring(utility.minimum) .. " coverage",
            state = utility.ready and "expanded" or "danger",
        })
    end
    if encounter then
        table.insert(rows, {
            label = "Boss requirement fit: " .. encounter.name,
            detail = "Need approx tanks " .. tostring(needs.tanks) .. ", healers " .. tostring(needs.healers) .. ", interrupts " .. tostring(needs.interrupts) .. ", dispels " .. tostring(needs.dispels) .. ", soakers " .. tostring(needs.soakers) .. ", kiters " .. tostring(needs.kiters) .. ".",
            state = "selected",
        })
        for _, row in ipairs(self:GetBossRequirementRows(encounter)) do
            table.insert(rows, row)
        end
    end
    return rows
end

function Addon:GetBossRequirementRows(encounterOrId)
    local encounter = resolveEncounter(self, encounterOrId)
    local snapshot = self:GetCurrentRosterSnapshot()
    local needs = encounterRequirementCounts(self, encounter)
    local rows = {}
    local interruptCount = 0
    local dispelCount = 0
    local kiterCount = 0
    local soakerCount = 0
    for _, player in ipairs(snapshot.roster or {}) do
        if rosterCan(player, "interrupt") then
            interruptCount = interruptCount + 1
        end
        if rosterCan(player, "dispel") then
            dispelCount = dispelCount + 1
        end
        if rosterCan(player, "kiter") then
            kiterCount = kiterCount + 1
        end
        if rosterCan(player, "soaker") then
            soakerCount = soakerCount + 1
        end
    end
    local checks = {
        { "Tank coverage", snapshot.roles.TANK or 0, needs.tanks },
        { "Healer coverage", snapshot.roles.HEALER or 0, needs.healers },
        { "Interrupt coverage", interruptCount, needs.interrupts },
        { "Dispel coverage", dispelCount, needs.dispels },
        { "Soak coverage", soakerCount, needs.soakers },
        { "Kite coverage", kiterCount, needs.kiters },
    }
    for _, check in ipairs(checks) do
        local have = check[2]
        local need = check[3]
        table.insert(rows, {
            label = check[1],
            detail = tostring(have) .. "/" .. tostring(need) .. " estimated from current roster.",
            state = need == 0 and "muted" or (have >= need and "expanded" or "danger"),
        })
    end
    return rows
end

function Addon:GetAssignmentAutofillRows(encounterOrId)
    local encounter = resolveEncounter(self, encounterOrId)
    if not encounter then
        return {}
    end
    local roster = currentRoster()
    local used = {}
    local rows = {}
    local templates = self.GetAssignmentTemplates and self:GetAssignmentTemplates(encounter.id) or {}
    local template = templates[1]
    if template and template.slots then
        for _, slot in ipairs(template.slots) do
            local roleKey = roleKeyForAssignment(slot.encounterRole, slot.assignmentType, slot.position, slot.customText)
            local player = pickRosterPlayer(roster, used, roleKey)
            table.insert(rows, {
                playerName = player and player.name or "",
                classFile = player and player.classFile or nil,
                encounterRole = slot.encounterRole or "Special",
                assignmentType = slot.assignmentType or self:InferAssignmentType(slot.encounterRole, slot.position, slot.customText),
                position = slot.position or "",
                customText = slot.customText or "",
                reason = player and ("Matched " .. roleKey .. " candidate from current roster.") or "No available roster candidate.",
                state = player and "expanded" or "danger",
            })
        end
    else
        local coverage = self.GetAssignmentCoverage and self:GetAssignmentCoverage(encounter) or nil
        for _, row in ipairs((coverage and coverage.lines) or {}) do
            if (row.assigned or 0) == 0 then
                local ability = row.ability
                local roleKey = roleKeyForAssignment(nil, ability and ability.assignmentType, ability and ability.name, ability and ability.normalText)
                local player = pickRosterPlayer(roster, used, roleKey)
                table.insert(rows, {
                    playerName = player and player.name or "",
                    classFile = player and player.classFile or nil,
                    encounterRole = assignmentRoleForAbility(self, ability),
                    assignmentType = ability and ability.assignmentType or nil,
                    position = ability and ability.name or "Mechanic",
                    customText = ability and (ability.normalText or ability.newPlayerText or ability.impact or ability.name) or "Cover mechanic",
                    reason = player and ("Generated from missing " .. roleKey .. " mechanic.") or "No available roster candidate.",
                    state = player and "selected" or "danger",
                })
            end
        end
    end
    return rows
end

function Addon:ApplyAssignmentAutofill(encounterOrId)
    local encounter = resolveEncounter(self, encounterOrId)
    if not encounter then
        return false, "Select or target a supported boss first."
    end
    local rows = self:GetAssignmentAutofillRows(encounter)
    local applied = 0
    for _, row in ipairs(rows) do
        if row.playerName and row.playerName ~= "" then
            self:SetRosterAssignment(encounter.id, row.playerName, {
                encounterRole = row.encounterRole or "Special",
                position = row.position or "",
                assignmentType = row.assignmentType or self:InferAssignmentType(row.encounterRole, row.position, row.customText),
                customText = row.customText or "",
            })
            applied = applied + 1
        end
    end
    return applied > 0, "Autofilled " .. tostring(applied) .. " assignment(s) for " .. encounter.name .. "."
end

local function ensurePlan(addon)
    addon.profile = addon.profile or {}
    addon.profile.raidNightPlan = addon.profile.raidNightPlan or {}
    return addon.profile.raidNightPlan
end

function Addon:SetRaidNightPlan(raidId, note)
    raidId = raidId or (self.GetCurrentRaidId and self:GetCurrentRaidId() or nil)
    if not raidId or not (self.raids and self.raids[raidId]) then
        return false, "Choose a supported raid for the raid-night plan."
    end
    local plan = ensurePlan(self)
    plan.raidId = raidId
    if note ~= nil then
        plan.note = Utils.Trim(note or "")
    end
    plan.updatedAt = now()
    plan.encounterOrder = {}
    for _, encounter in ipairs(self:GetBossesForRaid(raidId)) do
        table.insert(plan.encounterOrder, encounter.id)
    end
    return true, "Raid-night plan set to " .. tostring(self.raids[raidId].name) .. "."
end

function Addon:ClearRaidNightPlan()
    self.profile = self.profile or {}
    self.profile.raidNightPlan = { raidId = "", note = "", updatedAt = now(), encounterOrder = {} }
    return true, "Raid-night plan cleared."
end

function Addon:GetRaidNightPlanRows()
    local plan = ensurePlan(self)
    local raid = plan.raidId and self.raids and self.raids[plan.raidId] or nil
    local rows = {}
    table.insert(rows, {
        label = raid and raid.name or "No raid selected",
        detail = plan.note and plan.note ~= "" and plan.note or "Choose tonight's target raid.",
        state = raid and "selected" or "danger",
    })
    if not raid then
        return rows
    end
    local session = self.GetLastRaidMemorySession and self:GetLastRaidMemorySession() or nil
    for index, encounterId in ipairs(plan.encounterOrder or {}) do
        local encounter = self:GetEncounter(encounterId)
        local attempt = session and session.attempts and session.attempts[encounterId] or nil
        local killed = session and session.kills and session.kills[encounterId]
        local detail = "Planned #" .. tostring(index)
        if attempt then
            detail = detail .. " / attempts " .. tostring(attempt.attempts or 0) .. " / wipes " .. tostring(attempt.wipes or 0)
        end
        if killed then
            detail = detail .. " / killed"
        end
        table.insert(rows, {
            label = encounter and encounter.name or encounterId,
            detail = detail,
            routeId = "boss.guide",
            params = encounter and { encounterId = encounter.id, section = "overview" } or nil,
            state = killed and "expanded" or (attempt and "selected" or "muted"),
        })
    end
    return rows
end

function Addon:GetMistakeHeatmapRows(limit)
    local buckets = {}
    local function bucket(playerName, mechanic, detail, weight)
        local key = tostring(playerName or "Unknown") .. ":" .. tostring(mechanic or "Unknown")
        local row = buckets[key] or {
            playerName = playerName or "Unknown",
            mechanic = mechanic or "Unknown",
            detail = detail or "",
            count = 0,
            weight = 0,
        }
        row.count = row.count + 1
        row.weight = row.weight + (weight or 1)
        if detail and detail ~= "" then
            row.detail = detail
        end
        buckets[key] = row
    end
    for _, pull in ipairs((self.charDB and self.charDB.pullHistory) or {}) do
        for _, death in ipairs(pull.deaths or {}) do
            local mechanic = death.lastAlert and (death.lastAlert.text or death.lastAlert.reason or death.lastAlert.abilityId) or "Death"
            bucket(death.name, mechanic, "Death during " .. tostring(pull.encounterId or "unknown pull"), 3)
        end
        for _, data in pairs(pull.damageByAbility or {}) do
            for playerName, count in pairs(data.players or {}) do
                for _ = 1, math.min(tonumber(count) or 0, 5) do
                    bucket(playerName, data.name, tostring(data.amount or 0) .. " total damage in saved pull history.", 1)
                end
            end
        end
    end
    local rows = {}
    for _, row in pairs(buckets) do
        row.label = tostring(shortName(row.playerName)) .. " - " .. tostring(row.mechanic)
        row.detail = tostring(row.count) .. " signal(s), weight " .. tostring(row.weight) .. ". " .. tostring(row.detail or "")
        row.state = row.weight >= 6 and "danger" or (row.weight >= 3 and "selected" or "muted")
        table.insert(rows, row)
    end
    table.sort(rows, function(left, right)
        if left.weight == right.weight then
            return tostring(left.label) < tostring(right.label)
        end
        return left.weight > right.weight
    end)
    limit = limit or 40
    while #rows > limit do
        table.remove(rows)
    end
    if #rows == 0 then
        table.insert(rows, routeRow("No mistake heatmap data", "Pull history will populate this after recorded damage/deaths.", "tools.pullreplay", nil, "muted"))
    end
    return rows
end

function Addon:GetLootPriorityRows(itemValue)
    local itemId = itemIdFromValue(itemValue)
    local rows = {}
    if not itemId then
        return { routeRow("No item selected", "Enter an item ID or item link to build a loot decision card.", "memory.loot", nil, "muted") }
    end
    local intel = self.lootByItemId and self.lootByItemId[itemId] or nil
    table.insert(rows, {
        label = intel and tostring(intel.name or itemId) or ("Item " .. tostring(itemId)),
        detail = intel and "Known TBC raid loot source." or "No generated source metadata for this item.",
        state = intel and "selected" or "muted",
    })
    for _, line in ipairs(self.GetLootIntelLines and self:GetLootIntelLines(itemId, 8) or {}) do
        table.insert(rows, { label = "Intel", detail = line, state = "muted" })
    end
    local wishes = self.GetRaidMemoryItemWishlist and self:GetRaidMemoryItemWishlist(itemId, 12) or {}
    for _, wish in ipairs(wishes) do
        local reliability = self.GetRaidMemoryPlayerReliability and self:GetRaidMemoryPlayerReliability(wish.playerName) or nil
        table.insert(rows, {
            label = "Wishlist: " .. tostring(shortName(wish.playerName)),
            detail = tostring(wish.note or "No note") .. (reliability and (" / reliability " .. tostring(reliability.label) .. " " .. tostring(reliability.score) .. "/100") or ""),
            routeId = "memory.player",
            params = { playerName = wish.playerName },
            state = "selected",
        })
    end
    local fairness = self.GetRaidMemoryLootFairnessRows and self:GetRaidMemoryLootFairnessRows(12) or {}
    for _, row in ipairs(fairness) do
        if row.lootCount == 0 or row.lootPerRaid <= 0.35 then
            table.insert(rows, {
                label = "Fairness candidate: " .. tostring(row.displayName or row.playerName),
                detail = tostring(row.lootCount or 0) .. " loot / " .. tostring(row.attended or 0) .. " raids / " .. string.format("%.1f", row.lootPerRaid or 0) .. " per raid.",
                routeId = "memory.player",
                params = { playerName = row.playerName },
                state = row.lootCount == 0 and "expanded" or "muted",
            })
        end
    end
    return rows
end

local namedTrainers = {
    vashj = {
        { id = "vashj_core", label = "Core Passing", detail = "Practice poison, core pickup, pass call, and shield timing.", ability = "tainted_core" },
    },
    archimonde = {
        { id = "archimonde_tears", label = "Tears Timing", detail = "Practice Air Burst survival and landing timing.", ability = "air_burst" },
    },
    kael_thas = {
        { id = "kael_weapons", label = "Weapon Phase Order", detail = "Practice weapon target priority and legendary pickups.", ability = "weapon_phase" },
        { id = "kael_advisors", label = "Advisor Return", detail = "Practice advisor responsibility reminders.", ability = "advisor_return" },
    },
    illidan = {
        { id = "illidan_flames", label = "Flame Tank Movement", detail = "Practice Flame positioning, Eye Beam lanes, and enrage calls.", ability = "flames_of_azzinoth" },
    },
    reliquary_of_souls = {
        { id = "reliquary_interrupts", label = "Interrupt Rotation", detail = "Practice Spirit Shock, Deaden, and Rune Shield calls.", ability = "spirit_shock" },
    },
}

function Addon:GetPracticeTrainerRows(encounterOrId)
    local encounter = resolveEncounter(self, encounterOrId)
    local rows = {}
    if encounter and namedTrainers[encounter.id] then
        for _, trainer in ipairs(namedTrainers[encounter.id]) do
            table.insert(rows, {
                trainerId = trainer.id,
                label = trainer.label,
                detail = trainer.detail,
                encounterId = encounter.id,
                abilityId = trainer.ability,
                state = "selected",
            })
        end
    end
    if encounter then
        local abilities = self.Utils.CopyTable(encounter.abilities or {})
        table.sort(abilities, function(left, right)
            return self:GetAlertPriority(left.priority) > self:GetAlertPriority(right.priority)
        end)
        for index, ability in ipairs(abilities) do
            if index > 10 then
                break
            end
            table.insert(rows, {
                trainerId = encounter.id .. ":" .. tostring(ability.id),
                label = ability.name,
                detail = tostring(ability.normalText or ability.newPlayerText or ability.impact or "Practice alert."),
                encounterId = encounter.id,
                abilityId = ability.id,
                state = self:GetAlertPriority(ability.priority) >= 85 and "danger" or "expanded",
            })
        end
    end
    if #rows == 0 then
        table.insert(rows, routeRow("No boss selected", "Open a boss or use /coach practice <boss>.", "raids.home", nil, "muted"))
    end
    return rows
end

function Addon:StartPracticeTrainer(trainerId, encounterOrId, abilityId)
    local encounter = resolveEncounter(self, encounterOrId)
    if not encounter then
        return false, "Select a supported boss first."
    end
    abilityId = abilityId or (trainerId and tostring(trainerId):match(":(.+)$"))
    local ability = abilityId and self:FindAbilityByAlias(encounter, abilityId) or nil
    if ability then
        self:TriggerAbility(encounter.id, ability.id)
        return true, "Practice started: " .. encounter.name .. " - " .. ability.name .. "."
    end
    self:ReplayEncounterTransitions(encounter)
    return true, "Practice started: " .. encounter.name .. " phase walkthrough."
end

function Addon:GetPostRaidCoachRows(sessionId)
    local session = sessionId and self.GetRaidMemorySession and self:GetRaidMemorySession(sessionId) or nil
    session = session or (self.GetLastRaidMemorySession and self:GetLastRaidMemorySession() or nil)
    if not session then
        return { routeRow("No recorded raid", "Record a raid or seed sandbox data first.", "memory.sessions", nil, "muted") }
    end
    local summary = self:GetRaidMemorySessionSummary(session)
    local rows = {
        {
            label = tostring(session.instanceName or "Recorded raid"),
            detail = "players " .. tostring(summary.playerCount or 0) .. " / bosses " .. tostring(summary.bossKills or 0) .. " / tries " .. tostring(summary.attempts or 0) .. " / loot " .. tostring(summary.lootCount or 0),
            state = "selected",
        },
    }
    local worst
    for _, bossRow in ipairs(self:GetRaidMemorySessionBossRows(session)) do
        if not worst or (bossRow.wipes or 0) > (worst.wipes or 0) then
            worst = bossRow
        end
    end
    if worst then
        local routeId = worst.encounterId and "boss.guide" or nil
        local routeParams = worst.encounterId and { encounterId = worst.encounterId, section = "overview" } or nil
        if worst.latestKillPullId then
            routeId = "memory.pullreport"
            routeParams = { sessionId = session.id, encounterId = worst.encounterId, pullId = worst.latestKillPullId }
        elseif worst.latestWipePullId then
            routeId = "memory.wipereport"
            routeParams = { sessionId = session.id, encounterId = worst.encounterId, pullId = worst.latestWipePullId }
        end
        table.insert(rows, {
            label = "Hardest boss: " .. tostring(worst.encounterName),
            detail = "attempts " .. tostring(worst.attempts or 0) .. " / wipes " .. tostring(worst.wipes or 0) .. " / best " .. formatDuration(worst.bestKillDuration),
            routeId = routeId,
            params = routeParams,
            state = (worst.wipes or 0) > 0 and "danger" or "expanded",
        })
    end
    for _, player in ipairs(self:GetRaidMemorySessionNoLootPlayers(session, 12)) do
        table.insert(rows, {
            label = "No loot: " .. tostring(player.displayName or player.name),
            detail = "Present in raid, no tracked item won.",
            routeId = "memory.player",
            params = { playerName = player.name },
            state = "muted",
        })
    end
    for _, row in ipairs(self:GetMistakeHeatmapRows(8)) do
        row.label = "Heatmap: " .. tostring(row.label)
        table.insert(rows, row)
    end
    return rows
end

local function ensureBossEdits(addon)
    addon.charDB = addon.charDB or {}
    addon.charDB.bossDataEdits = addon.charDB.bossDataEdits or {}
    return addon.charDB.bossDataEdits
end

function Addon:SetBossDataEdit(encounterId, abilityId, field, value)
    local encounter = resolveEncounter(self, encounterId)
    if not encounter then
        return false, "Choose a supported boss."
    end
    abilityId = Utils.Trim(abilityId or "encounter")
    if abilityId == "" then
        abilityId = "encounter"
    end
    field = Utils.NormalizeKey(field or "")
    if field == "" then
        return false, "Use a field like timing, damage, tactic, model, or note."
    end
    local edits = ensureBossEdits(self)
    edits[encounter.id] = edits[encounter.id] or {}
    edits[encounter.id][abilityId] = edits[encounter.id][abilityId] or {}
    edits[encounter.id][abilityId][field] = {
        value = Utils.Trim(value or ""),
        updatedAt = now(),
    }
    return true, "Data edit saved for " .. encounter.name .. " / " .. abilityId .. " / " .. field .. "."
end

function Addon:GetBossDataEditorRows(encounterOrId)
    local encounter = resolveEncounter(self, encounterOrId)
    local rows = {}
    if not encounter then
        return rows
    end
    local edits = ensureBossEdits(self)
    for abilityId, fields in pairs(edits[encounter.id] or {}) do
        for field, edit in pairs(fields or {}) do
            table.insert(rows, {
                label = tostring(abilityId) .. " / " .. tostring(field),
                detail = tostring(edit.value or "") .. " / " .. formatDate(edit.updatedAt),
                state = "selected",
            })
        end
    end
    table.sort(rows, function(left, right)
        return tostring(left.label) < tostring(right.label)
    end)
    return rows
end

function Addon:ExportBossDataEdits(encounterOrId)
    local encounter = resolveEncounter(self, encounterOrId)
    local edits = ensureBossEdits(self)
    local parts = { "TRCEDIT1", "version=" .. encode(self.version or "") }
    local function appendEncounter(encounterId, encounterEdits)
        for abilityId, fields in pairs(encounterEdits or {}) do
            for field, edit in pairs(fields or {}) do
                table.insert(parts, "edit=" .. encodeFieldList({
                    encounterId,
                    abilityId,
                    field,
                    edit.value or "",
                }))
            end
        end
    end
    if encounter then
        appendEncounter(encounter.id, edits[encounter.id])
    else
        for encounterId, encounterEdits in pairs(edits) do
            appendEncounter(encounterId, encounterEdits)
        end
    end
    return table.concat(parts, ";")
end

function Addon:GetContextDockState()
    local encounter = self.GetContextDockEncounter and self:GetContextDockEncounter() or resolveEncounter(self)
    local warnings = self.GetCurrentRaidWarningRows and self:GetCurrentRaidWarningRows(2) or {}
    if encounter then
        local coverage = self.GetAssignmentCoverage and self:GetAssignmentCoverage(encounter) or nil
        local missing = coverage and coverage.missing or 0
        local warningText = #warnings > 0 and (" / warning " .. tostring(warnings[1].displayName or warnings[1].playerName)) or ""
        return {
            title = encounter.name,
            detail = "Assignments missing " .. tostring(missing) .. warningText,
            state = missing > 0 and "selected" or "expanded",
        }
    end
    local raidId = self.GetCurrentRaidId and self:GetCurrentRaidId() or nil
    local raid = raidId and self.raids and self.raids[raidId] or nil
    if raid then
        return {
            title = raid.name,
            detail = #warnings > 0 and ("Warnings: " .. tostring(warnings[1].displayName or warnings[1].playerName)) or "Open Live for next boss and roster context.",
            state = #warnings > 0 and "danger" or "expanded",
        }
    end
    return {
        title = "DJ TBC Raid Assistant",
        detail = "No supported raid/boss detected.",
        state = "muted",
    }
end

local function stateForScore(score)
    score = tonumber(score) or 0
    if score >= 85 then
        return "expanded"
    elseif score >= 65 then
        return "selected"
    elseif score >= 40 then
        return "muted"
    end
    return "danger"
end

local function playerMatchesSelf(playerName)
    local current = UnitName and UnitName("player") or nil
    if not current then
        return false
    end
    return shortName(playerName):lower() == tostring(current):lower()
end

local function itemIconFor(itemId, itemLink)
    local texture
    if itemLink and GetItemInfo then
        local _
        _, _, _, _, _, _, _, _, _, texture = GetItemInfo(itemLink)
    end
    if not texture and itemId and GetItemIcon then
        texture = GetItemIcon(itemId)
    end
    return texture or "Interface\\Icons\\INV_Misc_QuestionMark"
end

local function lootSourceMatchesEncounter(source, encounter)
    if not source or not encounter or not source.encounterId then
        return false
    end
    local sourceId = tostring(source.encounterId)
    if sourceId == tostring(encounter.id) then
        return true
    end
    for _, alias in ipairs(encounter.aliases or {}) do
        if sourceId == tostring(alias) then
            return true
        end
    end
    return false
end

local function rebuildLootByEncounterId(addon)
    if not addon.lootByItemId then
        return nil
    end
    local byEncounter = {}
    for itemId, intel in pairs(addon.lootByItemId or {}) do
        for _, source in ipairs(intel.sources or {}) do
            if source.encounterId then
                local key = tostring(source.encounterId)
                byEncounter[key] = byEncounter[key] or {}
                table.insert(byEncounter[key], itemId)
            end
        end
    end
    addon.lootByEncounterId = byEncounter
    return byEncounter
end

local function encounterLootItemIds(addon, encounter)
    local byEncounter = addon.lootByEncounterId
    if not byEncounter or not byEncounter[encounter.id] then
        byEncounter = rebuildLootByEncounterId(addon)
    end
    if not byEncounter then
        return nil
    end

    local ids, seen = {}, {}
    local function addFromKey(key)
        for _, itemId in ipairs(byEncounter[tostring(key)] or {}) do
            if not seen[itemId] then
                seen[itemId] = true
                table.insert(ids, itemId)
            end
        end
    end
    addFromKey(encounter.id)
    for _, alias in ipairs(encounter.aliases or {}) do
        addFromKey(alias)
    end
    return ids
end

local function encounterRoute(encounter, section)
    return encounter and { encounterId = encounter.id, section = section or "overview" } or nil
end

local function selectedRaidId(addon, raidQuery)
    if raidQuery and raidQuery ~= "" then
        return addon.FindRaidByInstance and (addon:FindRaidByInstance(raidQuery) or raidQuery) or raidQuery
    end
    if addon.GetCurrentRaidId then
        local current = addon:GetCurrentRaidId()
        if current then
            return current
        end
    end
    if addon.selectedRaidId then
        return addon.selectedRaidId
    end
    local plan = addon.profile and addon.profile.raidNightPlan or nil
    if plan and plan.raidId and plan.raidId ~= "" then
        return plan.raidId
    end
    return addon.raidOrder and addon.raidOrder[1] or nil
end

function Addon:GetRaidReadinessRows(encounterOrId)
    local encounter = resolveEncounter(self, encounterOrId)
    local rows = {}
    local earned = 0
    local total = 100

    local function component(label, points, maxPoints, detail, state, routeId, params)
        earned = earned + (tonumber(points) or 0)
        table.insert(rows, {
            label = label,
            detail = tostring(points or 0) .. "/" .. tostring(maxPoints or 0) .. " - " .. tostring(detail or ""),
            state = state,
            routeId = routeId,
            params = params,
        })
    end

    if encounter then
        component("Boss selected", 10, 10, encounter.name, "expanded", "boss.guide", encounterRoute(encounter))
    else
        component("Boss selected", 0, 10, "Target or open a supported boss.", "danger", "raids.home")
    end

    local requirementRows = self.GetBossRequirementRows and self:GetBossRequirementRows(encounter) or {}
    local failedRequirements = 0
    for _, row in ipairs(requirementRows) do
        if row.state == "danger" then
            failedRequirements = failedRequirements + 1
        end
    end
    local compPoints = #requirementRows == 0 and 8 or math.max(0, 18 - failedRequirements * 4)
    component("Raid comp", compPoints, 18, failedRequirements == 0 and "Boss requirements look covered." or tostring(failedRequirements) .. " requirement gap(s).", failedRequirements == 0 and "expanded" or "danger", "tools.comp", encounter and { encounterId = encounter.id } or nil)

    local coverage = encounter and self.GetAssignmentCoverage and self:GetAssignmentCoverage(encounter) or nil
    local totalAssignments = coverage and tonumber(coverage.total) or 0
    local missingAssignments = coverage and tonumber(coverage.missing) or 0
    local assignmentPoints = totalAssignments > 0 and math.floor((totalAssignments - missingAssignments) / totalAssignments * 22 + 0.5) or 8
    component("Assignments", assignmentPoints, 22, totalAssignments > 0 and (tostring(totalAssignments - missingAssignments) .. "/" .. tostring(totalAssignments) .. " covered") or "No assignment-gated mechanics registered.", missingAssignments > 0 and "danger" or "expanded", "tools.autofill", encounter and { encounterId = encounter.id } or nil)

    local missingConsumables = 0
    local consumableCount = 0
    if encounter and self.GetEncounterConsumableStatuses then
        for _, status in ipairs(self:GetEncounterConsumableStatuses(encounter)) do
            consumableCount = consumableCount + 1
            if not status.manual and not status.ready and (not status.count or status.count <= 0) then
                missingConsumables = missingConsumables + 1
            end
        end
    end
    local consumablePoints = consumableCount == 0 and 8 or math.max(0, 12 - missingConsumables * 4)
    component("Consumables", consumablePoints, 12, consumableCount == 0 and "No boss-specific items registered." or (tostring(consumableCount - missingConsumables) .. "/" .. tostring(consumableCount) .. " ready"), missingConsumables > 0 and "danger" or "expanded", "tools.prepull", encounter and { encounterId = encounter.id } or nil)

    local warnings = self.GetCurrentRaidWarningRows and self:GetCurrentRaidWarningRows(6) or {}
    local warningPoints = math.max(0, 12 - #warnings * 4)
    component("Player risk", warningPoints, 12, #warnings == 0 and "No toxic/avoid tags in current/latest raid." or tostring(#warnings) .. " warning player(s).", #warnings > 0 and "danger" or "expanded", "tools.risk")

    local score = encounter and self.GetEncounterAuditScore and self:GetEncounterAuditScore(encounter) or nil
    local dataPoints = score and math.floor((score.value or 0) / 100 * 12 + 0.5) or 0
    component("Guide data", dataPoints, 12, score and ("Audit " .. tostring(score.value or 0) .. "/100: " .. table.concat(score.notes or {}, ", ")) or "No boss guide selected.", score and stateForScore(score.value) or "danger", "tools.workbench", encounter and { encounterId = encounter.id } or nil)

    local bossMod = self.GetBossModIntegrationStatus and self:GetBossModIntegrationStatus() or {}
    local timerPoints = bossMod.available and 7 or 3
    component("Timer feed", timerPoints, 7, bossMod.available and ("Boss mod available, cached timers " .. tostring(bossMod.timerCount or 0)) or "No DBM/BigWigs detected; using guide timing fallback.", bossMod.available and "expanded" or "muted", "tools.timelinebar", encounter and { encounterId = encounter.id } or nil)

    local recorderPoints = self.IsLiveRecorderEnabled and self:IsLiveRecorderEnabled() and 5 or 2
    component("Recorder", recorderPoints, 5, recorderPoints == 5 and "Live recorder is on." or "Recorder off; turn it on for progression data capture.", recorderPoints == 5 and "expanded" or "muted", "tools.recorder")

    table.insert(rows, 1, {
        label = "Raid readiness score",
        detail = tostring(math.min(total, earned)) .. "/" .. tostring(total) .. (encounter and (" for " .. encounter.name) or ""),
        score = math.min(total, earned),
        state = stateForScore(earned),
    })
    return rows
end

function Addon:GetBetweenPullCommanderRows(encounterOrId)
    local encounter = resolveEncounter(self, encounterOrId)
    local rows = {}
    local history = self.charDB and self.charDB.pullHistory or {}
    local lastPull = history[#history]
    if lastPull then
        local pullEncounter = lastPull.encounterId and self:GetEncounter(lastPull.encounterId) or encounter
        table.insert(rows, {
            label = (lastPull.success and "Last pull: kill" or "Last pull: wipe") .. " - " .. tostring(pullEncounter and pullEncounter.name or lastPull.encounterId or "Unknown"),
            detail = "Duration " .. formatDuration(lastPull.duration) .. " / deaths " .. tostring(#(lastPull.deaths or {})) .. " / avoidable groups " .. tostring(countMap(lastPull.avoidable)),
            state = lastPull.success and "expanded" or "danger",
            routeId = "tools.pullreplay",
            params = pullEncounter and { encounterId = pullEncounter.id } or nil,
        })
        for index, death in ipairs(lastPull.deaths or {}) do
            if index > 5 then
                break
            end
            table.insert(rows, {
                label = "Death: " .. tostring(death.name or "Unknown"),
                detail = death.lastAlert and tostring(death.lastAlert.text or death.lastAlert.reason or "After addon alert") or "No linked alert saved.",
                state = "danger",
                routeId = "memory.player",
                params = death.name and { playerName = death.name } or nil,
            })
        end
    else
        table.insert(rows, routeRow("No pull recorded yet", "After a wipe/kill this becomes the next-pull commander screen.", "tools.pullreplay", nil, "muted"))
    end

    for _, row in ipairs(self:GetRaidReadinessRows(encounter)) do
        if row.state == "danger" or row.state == "selected" then
            row.label = "Next fix: " .. tostring(row.label)
            table.insert(rows, row)
        end
        if #rows >= 12 then
            break
        end
    end
    if encounter then
        table.insert(rows, routeRow("Open pull script", "Ready-check text, phase order, assignments, and wipe risks.", "tools.pullplan", { encounterId = encounter.id }, "selected"))
        table.insert(rows, routeRow("Generate officer announce", "Post the short next-pull plan to raid chat.", "tools.announcer", { encounterId = encounter.id }, "expanded"))
    end
    return rows
end

function Addon:BuildOfficerAnnouncementLines(kind, encounterOrId)
    local encounter = resolveEncounter(self, encounterOrId)
    kind = tostring(kind or "ready"):lower()
    local lines = {}
    if kind == "postraid" then
        for _, row in ipairs(self:GetPostRaidCoachRows()) do
            table.insert(lines, tostring(row.label) .. " - " .. tostring(row.detail or ""))
            if #lines >= 4 then
                break
            end
        end
        return lines
    end
    if not encounter then
        return { "DJ TBC Raid Assistant: select a boss first." }
    end

    if kind == "assignments" then
        table.insert(lines, "Assignments for " .. encounter.name .. ":")
        local rows = self.GetAssignmentAutofillRows and self:GetAssignmentAutofillRows(encounter) or {}
        for index, row in ipairs(rows) do
            if index > 6 then
                table.insert(lines, "+" .. tostring(#rows - 6) .. " more assignment(s) in DJ TBC Raid Assistant.")
                break
            end
            table.insert(lines, tostring(row.playerName ~= "" and row.playerName or "OPEN") .. " -> " .. tostring(row.position or row.encounterRole or "Mechanic") .. ": " .. tostring(row.customText or ""))
        end
    elseif kind == "loot" then
        table.insert(lines, "Loot reminder for " .. encounter.name .. ": wishlist/council checks are in DJ TBC Raid Assistant.")
        local loot = self.GetEncounterLootRows and self:GetEncounterLootRows(encounter, 5) or {}
        for _, row in ipairs(loot) do
            table.insert(lines, tostring(row.itemName or row.itemId) .. " - expected " .. tostring(row.expectedRate or "unknown") .. ", wants " .. tostring(#(row.wishes or {})) .. ", won " .. tostring(#(row.winners or {})))
        end
    elseif kind == "next" then
        table.insert(lines, "Next pull focus for " .. encounter.name .. ":")
        for _, row in ipairs(self:GetBetweenPullCommanderRows(encounter)) do
            if row.state == "danger" or row.state == "selected" then
                table.insert(lines, tostring(row.label) .. " - " .. tostring(row.detail or ""))
            end
            if #lines >= 5 then
                break
            end
        end
    else
        table.insert(lines, "Ready check: " .. encounter.name)
        local readiness = self:GetRaidReadinessRows(encounter)
        table.insert(lines, "Readiness " .. tostring(readiness[1] and readiness[1].score or "?") .. "/100.")
        local coverage = self.GetAssignmentCoverage and self:GetAssignmentCoverage(encounter) or nil
        if coverage then
            table.insert(lines, "Assignments " .. tostring((coverage.total or 0) - (coverage.missing or 0)) .. "/" .. tostring(coverage.total or 0) .. " covered.")
        end
        local abilities = self.Utils.CopyTable(encounter.abilities or {})
        table.sort(abilities, function(left, right)
            return self:GetAlertPriority(left.priority) > self:GetAlertPriority(right.priority)
        end)
        for index = 1, math.min(3, #abilities) do
            table.insert(lines, "Watch: " .. tostring(abilities[index].name) .. " - " .. tostring(abilities[index].normalText or abilities[index].newPlayerText or abilities[index].impact or "react fast"))
        end
    end
    return lines
end

function Addon:GetOfficerAnnouncementRows(encounterOrId)
    local encounter = resolveEncounter(self, encounterOrId)
    local rows = {}
    for _, kind in ipairs({
        { "ready", "Ready Check Script", "Boss readiness, assignment coverage, and top mechanics.", "selected" },
        { "assignments", "Assignment Call", "Short assignment draft from smart templates/current roster.", "expanded" },
        { "loot", "Loot Reminder", "Council/wishlist reminder with likely boss loot context.", "muted" },
        { "next", "Next Pull Fix", "Between-pull commander summary for wipe recovery.", "danger" },
        { "postraid", "Post-Raid Summary", "After-action summary from latest recorded raid.", "expanded" },
    }) do
        local lines = self:BuildOfficerAnnouncementLines(kind[1], encounter)
        table.insert(rows, {
            kind = kind[1],
            label = kind[2],
            detail = table.concat(lines, " / "),
            lines = lines,
            state = kind[4],
        })
    end
    return rows
end

function Addon:SendOfficerAnnouncement(kind, encounterOrId)
    local lines = self:BuildOfficerAnnouncementLines(kind, encounterOrId)
    local channel = self.Utils and self.Utils.GetDefaultGroupChatChannel and self.Utils.GetDefaultGroupChatChannel(true) or nil
    if not channel or not SendChatMessage then
        for _, line in ipairs(lines) do
            self:Print(line)
        end
        return false, "No group chat available. Printed announcement locally."
    end
    for _, line in ipairs(lines) do
        SendChatMessage(line, channel)
    end
    return true, "Announcement sent to " .. channel .. "."
end

function Addon:GetDataQualityWorkbenchRows(limit)
    local rows = {}
    for _, encounterId in ipairs(self.encounterOrder or {}) do
        local encounter = self:GetEncounter(encounterId)
        if encounter then
            local score = self.GetEncounterAuditScore and self:GetEncounterAuditScore(encounter) or { value = 0, notes = { "Audit unavailable." } }
            local lootCount = 0
            if self.lootByItemId then
                for _, intel in pairs(self.lootByItemId) do
                    for _, source in ipairs(intel.sources or {}) do
                        if source.encounterId == encounter.id then
                            lootCount = lootCount + 1
                            break
                        end
                    end
                end
            end
            local templates = self.GetAssignmentTemplates and self:GetAssignmentTemplates(encounter.id) or {}
            local validation = self.GetContentValidation and self:GetContentValidation(encounter.id, "encounter") or nil
            local weight = (100 - (score.value or 0)) + (lootCount == 0 and 12 or 0) + (#templates == 0 and 10 or 0) + (not validation and 5 or 0)
            table.insert(rows, {
                encounter = encounter,
                weight = weight,
                label = encounter.name,
                detail = "Audit " .. tostring(score.value or 0) .. "/100 / loot " .. tostring(lootCount) .. " / templates " .. tostring(#templates) .. " / validation " .. tostring(validation and validation.status or "none") .. " / " .. table.concat(score.notes or {}, ", "),
                state = stateForScore(score.value),
                routeId = "tools.dataeditor",
                params = { encounterId = encounter.id },
            })
        end
    end
    table.sort(rows, function(left, right)
        if left.weight == right.weight then
            return tostring(left.label) < tostring(right.label)
        end
        return left.weight > right.weight
    end)
    limit = limit or 50
    while #rows > limit do
        table.remove(rows)
    end
    return rows
end

function Addon:GetPlayerRiskRows(limit)
    local rows = {}
    local roster = currentRoster()
    for _, rosterPlayer in ipairs(roster) do
        local memoryPlayer, key
        if self.GetRaidMemoryPlayer then
            memoryPlayer, key = self:GetRaidMemoryPlayer(rosterPlayer.name)
        end
        local issues = {}
        local state = "muted"
        if memoryPlayer and (memoryPlayer.tag == "toxic" or memoryPlayer.tag == "avoid") then
            table.insert(issues, tostring(memoryPlayer.tag) .. (memoryPlayer.note and memoryPlayer.note ~= "" and (": " .. memoryPlayer.note) or ""))
            state = memoryPlayer.tag == "toxic" and "danger" or "selected"
        elseif memoryPlayer and (memoryPlayer.tag == "good" or memoryPlayer.tag == "reliable") then
            table.insert(issues, tostring(memoryPlayer.tag))
            state = "expanded"
        end
        local reliability = self.GetRaidMemoryPlayerReliability and self:GetRaidMemoryPlayerReliability(key or rosterPlayer.name) or nil
        if reliability and (reliability.score or 100) < 55 then
            table.insert(issues, "low reliability " .. tostring(reliability.score) .. "/100")
            state = "danger"
        end
        local checks = self.GetRaidMemoryPlayerGearChecks and self:GetRaidMemoryPlayerGearChecks(key or rosterPlayer.name) or {}
        local gearIssues = #(checks.missingEnchantSlots or {}) + #(checks.wonNotEquipped or {}) + #(checks.wishlistNeeded or {})
        if gearIssues > 0 then
            table.insert(issues, tostring(gearIssues) .. " gear warning(s)")
            if state ~= "danger" then
                state = "selected"
            end
        end
        if not memoryPlayer then
            table.insert(issues, "new to Raid Memory")
        end
        if #issues > 0 then
            table.insert(rows, {
                playerName = key or rosterPlayer.name,
                displayName = shortName(rosterPlayer.name),
                label = shortName(rosterPlayer.name),
                detail = table.concat(issues, " / "),
                state = state,
                routeId = "memory.player",
                params = { playerName = key or rosterPlayer.name },
            })
        end
    end
    table.sort(rows, function(left, right)
        local order = { danger = 1, selected = 2, muted = 3, expanded = 4 }
        local leftOrder = order[left.state] or 5
        local rightOrder = order[right.state] or 5
        if leftOrder == rightOrder then
            return tostring(left.label) < tostring(right.label)
        end
        return leftOrder < rightOrder
    end)
    limit = limit or 40
    while #rows > limit do
        table.remove(rows)
    end
    if #rows == 0 then
        table.insert(rows, routeRow("No player risk found", "Current/latest roster has no toxic/avoid/gear/reliability warnings.", "memory.warnings", nil, "expanded"))
    end
    return rows
end

function Addon:GetBossMasteryRows(encounterOrId, limit)
    local encounter = resolveEncounter(self, encounterOrId)
    local rows = {}
    if not encounter then
        return { routeRow("No boss selected", "Open a boss guide or use /coach mastery <boss>.", "raids.home", nil, "muted") }
    end

    local abilityById = {}
    for _, ability in ipairs(encounter.abilities or {}) do
        abilityById[ability.id] = ability
    end
    for _, ability in ipairs(encounter.abilities or {}) do
        local history = self.GetMechanicHistory and self:GetMechanicHistory(encounter.id, ability.id) or nil
        local confidence = self.GetMechanicConfidence and self:GetMechanicConfidence(encounter.id, ability.id) or "learning"
        if history and ((history.seen or 0) > 0 or (history.failed or 0) > 0 or (history.handled or 0) > 0) then
            table.insert(rows, {
                label = ability.name,
                detail = tostring(confidence) .. " / seen " .. tostring(history.seen or 0) .. " / handled " .. tostring(history.handled or 0) .. " / failed " .. tostring(history.failed or 0),
                state = confidence == "needs_practice" and "danger" or (confidence == "comfortable" and "expanded" or "selected"),
                routeId = "tools.practice",
                params = { encounterId = encounter.id },
            })
        end
    end

    local buckets = {}
    for _, pull in ipairs((self.charDB and self.charDB.pullHistory) or {}) do
        if pull.encounterId == encounter.id then
            for _, death in ipairs(pull.deaths or {}) do
                if playerMatchesSelf(death.name) then
                    local abilityId = death.lastAlert and death.lastAlert.abilityId or "death"
                    buckets[abilityId] = (buckets[abilityId] or 0) + 3
                end
            end
            for abilityId, data in pairs(pull.avoidable or {}) do
                local playerHits = data.players and data.players[UnitName and UnitName("player") or ""] or nil
                if playerHits and playerHits > 0 then
                    buckets[abilityId] = (buckets[abilityId] or 0) + playerHits
                end
            end
        end
    end
    for abilityId, weight in pairs(buckets) do
        local ability = abilityById[abilityId]
        table.insert(rows, {
            label = "Pull history: " .. tostring(ability and ability.name or abilityId),
            detail = "Personal mistake weight " .. tostring(weight) .. ". Drill this before next pull.",
            state = weight >= 3 and "danger" or "selected",
            routeId = "tools.practice",
            params = { encounterId = encounter.id },
        })
    end

    if #rows == 0 then
        table.insert(rows, routeRow("No mastery data yet", "Learning rows appear after alerts, practice, or recorded pulls.", "tools.practice", { encounterId = encounter.id }, "muted"))
    end
    table.sort(rows, function(left, right)
        return tostring(left.state) < tostring(right.state)
    end)
    limit = limit or 40
    while #rows > limit do
        table.remove(rows)
    end
    return rows
end

function Addon:GetEncounterLootRows(encounterOrId, limit)
    local encounter = resolveEncounter(self, encounterOrId)
    local rows = {}
    if not encounter or not self.lootByItemId then
        return rows
    end

    local function addLootRow(itemId, intel, source)
        if not intel or not source then
            return
        end
        local stats = self.GetRaidMemoryLootRngStats and self:GetRaidMemoryLootRngStats(itemId, source) or nil
        local expected = source.dropRate and string.format("%.2f%%", tonumber(source.dropRate) or 0) or "unknown"
        local actual = stats and stats.actualRate and string.format("%.2f%%", stats.actualRate) or "no kills"
        local winners = self.GetRaidMemoryItemWinners and self:GetRaidMemoryItemWinners(itemId, 6) or {}
        local wishes = self.GetRaidMemoryItemWishlist and self:GetRaidMemoryItemWishlist(itemId, 6) or {}
        table.insert(rows, {
            itemId = itemId,
            itemName = intel.name,
            itemLink = intel.itemLink,
            quality = intel.quality,
            icon = itemIconFor(itemId, intel.itemLink),
            source = source,
            stats = stats,
            expectedRate = expected,
            actualRate = actual,
            winners = winners,
            wishes = wishes,
            label = intel.name or ("Item " .. tostring(itemId)),
            detail = tostring(source.sourceName or source.statisticBossName or encounter.name) .. " / expected " .. expected .. " / your raids " .. actual .. " / wants " .. tostring(#wishes) .. " / winners " .. tostring(#winners),
            state = #wishes > 0 and "selected" or (#winners > 0 and "expanded" or "muted"),
            routeId = "tools.lootdecision",
            params = { itemId = itemId },
        })
    end

    local itemIds = encounterLootItemIds(self, encounter)
    for _, itemId in ipairs(itemIds or {}) do
        local intel = self.lootByItemId[itemId] or self.lootByItemId[tonumber(itemId)]
        if intel then
            for _, source in ipairs(intel.sources or {}) do
                if lootSourceMatchesEncounter(source, encounter) then
                    addLootRow(itemId, intel, source)
                    break
                end
            end
        end
    end

    if #rows == 0 then
        local seen = {}
        for itemId, intel in pairs(self.lootByItemId) do
            if not seen[itemId] then
                for _, source in ipairs(intel.sources or {}) do
                    if lootSourceMatchesEncounter(source, encounter) then
                        addLootRow(itemId, intel, source)
                        seen[itemId] = true
                        break
                    end
                end
            end
        end
    end
    table.sort(rows, function(left, right)
        return tostring(left.itemName) < tostring(right.itemName)
    end)
    limit = limit or #rows
    while #rows > limit do
        table.remove(rows)
    end
    return rows
end

function Addon:GetLootDecisionRows(itemValue)
    local itemId = itemIdFromValue(itemValue)
    if not itemId then
        return { routeRow("No item selected", "Enter an item ID or click a loot icon.", "memory.council", nil, "muted") }
    end
    local intel = self.lootByItemId and self.lootByItemId[itemId] or nil
    local rows = {
        {
            itemId = itemId,
            itemName = intel and intel.name or ("Item " .. tostring(itemId)),
            itemLink = intel and intel.itemLink or nil,
            icon = itemIconFor(itemId, intel and intel.itemLink or nil),
            label = intel and tostring(intel.name or itemId) or ("Item " .. tostring(itemId)),
            detail = intel and "Hover the icon for the native item tooltip plus Raid Coach intelligence." or "No generated raid loot metadata for this item.",
            state = intel and "selected" or "muted",
        },
    }
    for _, source in ipairs(intel and intel.sources or {}) do
        local stats = self.GetRaidMemoryLootRngStats and self:GetRaidMemoryLootRngStats(itemId, source) or nil
        table.insert(rows, {
            label = tostring(source.raidName or "Raid") .. " - " .. tostring(source.sourceName or source.statisticBossName or "Unknown"),
            detail = "Expected " .. tostring(source.dropRate and string.format("%.2f%%", tonumber(source.dropRate) or 0) or "unknown") .. " / your raids " .. tostring(stats and stats.actualRate and string.format("%.2f%%", stats.actualRate) or "no kills") .. " / drops " .. tostring(stats and stats.dropCount or 0) .. "/" .. tostring(stats and stats.killCount or 0),
            state = stats and stats.delta and stats.delta < -0.01 and "danger" or "expanded",
            routeId = source.encounterId and "boss.guide" or nil,
            params = source.encounterId and { encounterId = source.encounterId, section = "loot" } or nil,
        })
    end
    local wishes = self.GetRaidMemoryItemWishlist and self:GetRaidMemoryItemWishlist(itemId, 12) or {}
    for _, wish in ipairs(wishes) do
        local reliability = self.GetRaidMemoryPlayerReliability and self:GetRaidMemoryPlayerReliability(wish.playerName) or nil
        table.insert(rows, {
            label = "Wants: " .. tostring(shortName(wish.playerName)),
            detail = tostring(wish.note or "No note") .. (reliability and (" / reliability " .. tostring(reliability.score) .. "/100") or ""),
            state = "selected",
            routeId = "memory.player",
            params = { playerName = wish.playerName },
        })
    end
    local winners = self.GetRaidMemoryItemWinners and self:GetRaidMemoryItemWinners(itemId, 12) or {}
    for _, winner in ipairs(winners) do
        table.insert(rows, {
            label = "Already won: " .. tostring(shortName(winner.playerName)),
            detail = formatDate(winner.timestamp) .. tostring(winner.bossName and (" / " .. winner.bossName) or ""),
            state = "expanded",
            routeId = "memory.player",
            params = { playerName = winner.playerName },
        })
    end
    if #wishes == 0 then
        table.insert(rows, routeRow("No wishlist owners", "Add soft reserves in Wishlist to make decisions faster.", "memory.wishlist", nil, "muted"))
    end
    return rows
end

function Addon:GetLiveTimelineRows(encounterOrId, limit)
    local encounter = resolveEncounter(self, encounterOrId)
    if not encounter then
        encounter = self.GetActiveEncounter and self:GetActiveEncounter() or nil
    end
    if not encounter then
        return { routeRow("No active boss", "Target a supported boss or wait for encounter start.", "raids.home", nil, "muted") }
    end
    local scheduledRows = self.GetEncounterTimerRows and self:GetEncounterTimerRows(encounter, limit or 6) or {}
    if #scheduledRows > 0 then
        return scheduledRows
    end
    local context = self.BuildPlayerContext and self:BuildPlayerContext(encounter) or {}
    local timeline = self.GetTimelineForPlayer and self:GetTimelineForPlayer(encounter, context) or {}
    local rows = {}
    for _, item in ipairs(timeline) do
        local seconds = tonumber(item.seconds) or 999
        local detail = "Guide timing fallback."
        if item.source == "TRC Observed" then
            detail = tostring(item.detail or "TRC learned timer from your local combat logs.")
        elseif (tostring(item.text or ""):find("DBM", 1, true) or tostring(item.text or ""):find("BigWigs", 1, true)) then
            detail = "Boss-mod live timer."
        end
        table.insert(rows, {
            seconds = seconds,
            label = tostring(seconds) .. "s - " .. tostring(item.text or "Mechanic"),
            detail = detail,
            state = seconds <= 10 and "danger" or (seconds <= 30 and "selected" or "expanded"),
            routeId = "tools.timers",
            params = { encounterId = encounter.id },
        })
    end
    if #rows == 0 then
        table.insert(rows, routeRow("No immediate timers", "Hold assignment and follow boss positioning.", "tools.timeline", { encounterId = encounter.id }, "muted"))
    end
    limit = limit or 6
    while #rows > limit do
        table.remove(rows)
    end
    return rows
end

function Addon:GetOfficerSyncPackRows(raidQuery)
    local raidId = selectedRaidId(self, raidQuery)
    local raid = raidId and self.raids and self.raids[raidId] or nil
    local value = self:ExportOfficerSyncPack(raidId)
    local rows = {
        {
            label = raid and raid.name or "No raid selected",
            detail = "Shareable operations pack: assignments, notes, validation, boss edits, and raid-night plan. Private player tags are excluded.",
            state = raid and "selected" or "danger",
        },
        {
            label = "Export size",
            detail = tostring(value and value:len() or 0) .. " characters.",
            state = value and "expanded" or "danger",
        },
    }
    if raid then
        local assignmentCount = 0
        for _, encounter in ipairs(self:GetBossesForRaid(raidId)) do
            for _ in pairs((self.charDB and self.charDB.rosterAssignments and self.charDB.rosterAssignments[encounter.id]) or {}) do
                assignmentCount = assignmentCount + 1
            end
        end
        table.insert(rows, {
            label = "Assignments included",
            detail = tostring(assignmentCount) .. " roster assignment(s).",
            state = assignmentCount > 0 and "expanded" or "muted",
        })
    end
    return rows
end

function Addon:GetPlayerGearAuditRows(playerName)
    local profile = self.GetRaidMemoryPlayerProfile and self:GetRaidMemoryPlayerProfile(playerName) or nil
    if not profile or profile.missing then
        return { routeRow("No player profile", "Open or scan Raid Memory for this player first.", "memory.players", nil, "muted") }
    end

    local displayName = profile.player and (profile.player.displayName or profile.player.name) or playerName
    local checks = self.GetRaidMemoryPlayerGearChecks and self:GetRaidMemoryPlayerGearChecks(playerName) or {}
    local gear = profile.latestGear
    local score = 100
    local rows = {}
    if not gear then
        score = 0
    else
        score = score - math.min(45, #(checks.missingEnchantSlots or {}) * 11)
        score = score - math.min(25, #(checks.wonNotEquipped or {}) * 7)
        score = score - math.min(20, #(checks.wishlistNeeded or {}) * 4)
        if (checks.gemmedItems or 0) > 0 then
            score = score + math.min(8, checks.gemmedItems)
        end
    end
    score = math.max(0, math.min(100, math.floor(score + 0.5)))
    table.insert(rows, {
        label = "Gear audit: " .. tostring(shortName(displayName)),
        detail = gear and ("Score " .. tostring(score) .. "/100 / captured " .. formatDate(gear.capturedAt) .. " / items " .. tostring(gear.itemCount or #(gear.items or {}))) or "No latest gear snapshot.",
        score = score,
        state = stateForScore(score),
        routeId = "memory.player",
        params = { playerName = playerName },
    })
    if not gear then
        table.insert(rows, routeRow("Inspect gear", "Capture the player while nearby/inspectable to unlock gear scoring.", "memory.player", { playerName = playerName }, "danger"))
        return rows
    end
    for _, item in ipairs(checks.missingEnchantSlots or {}) do
        table.insert(rows, {
            label = "Missing enchant: " .. tostring(item.slotName or item.slotId),
            detail = tostring(item.itemLink or item.itemName or item.itemId or "Unknown item"),
            itemId = item.itemId,
            itemLink = item.itemLink,
            itemName = item.itemName,
            state = "danger",
            routeId = item.itemId and "tools.lootdecision" or "memory.player",
            params = item.itemId and { itemId = item.itemId, itemValue = item.itemLink or item.itemId } or { playerName = playerName },
        })
    end
    for _, entry in ipairs(checks.wonNotEquipped or {}) do
        table.insert(rows, {
            label = "Won but not equipped",
            detail = tostring(entry.itemLink or entry.itemName or entry.itemId) .. tostring(entry.bossName and (" / " .. entry.bossName) or ""),
            itemId = entry.itemId,
            itemLink = entry.itemLink,
            itemName = entry.itemName,
            state = "selected",
            routeId = "tools.lootdecision",
            params = { itemId = entry.itemId, itemValue = entry.itemLink or entry.itemId },
        })
    end
    for _, wish in ipairs(checks.wishlistNeeded or {}) do
        table.insert(rows, {
            label = "Wishlist still needed",
            detail = tostring(wish.itemLink or wish.itemName or wish.itemId) .. tostring(wish.note and wish.note ~= "" and (" / " .. wish.note) or ""),
            itemId = wish.itemId,
            itemLink = wish.itemLink,
            itemName = wish.itemName,
            state = "muted",
            routeId = "tools.lootdecision",
            params = { itemId = wish.itemId, itemValue = wish.itemLink or wish.itemId },
        })
    end
    if #rows == 1 then
        table.insert(rows, routeRow("No major gear issues", "Tracked enchant slots, won loot, and wishlist checks look clean.", "memory.player", { playerName = playerName }, "expanded"))
    end
    return rows
end

function Addon:GetLootBrowserRows(raidQuery, encounterOrId, limit, filters)
    if type(limit) == "table" and filters == nil then
        filters = limit
        limit = nil
    end
    filters = filters or {}
    local query = filters.query or filters.search or ""
    local mode = tostring(filters.mode or "all"):lower()
    local raidId = selectedRaidId(self, raidQuery)
    local encounter = resolveEncounter(self, encounterOrId)
    local rows = {}
    if not self.lootByItemId then
        return rows
    end
    for itemId, intel in pairs(self.lootByItemId) do
        for _, source in ipairs(intel.sources or {}) do
            local sourceRaidId = source.raidId
            local sourceEncounterId = source.encounterId
            if (not raidId or sourceRaidId == raidId) and (not encounter or sourceEncounterId == encounter.id) then
                local stats = self.GetRaidMemoryLootRngStats and self:GetRaidMemoryLootRngStats(itemId, source) or nil
                local expected = source.dropRate and string.format("%.2f%%", tonumber(source.dropRate) or 0) or "unknown"
                local actual = stats and stats.actualRate and string.format("%.2f%%", stats.actualRate) or "no kills"
                local wishes = self.GetRaidMemoryItemWishlist and self:GetRaidMemoryItemWishlist(itemId, 5) or {}
                local winners = self.GetRaidMemoryItemWinners and self:GetRaidMemoryItemWinners(itemId, 5) or {}
                local include = matchesSearch(query, intel.name, itemId, source.raidName, source.sourceName, source.statisticBossName, intel.quality)
                if include and mode == "wanted" then
                    include = #wishes > 0
                elseif include and mode == "dropped" then
                    include = #winners > 0
                elseif include and mode == "badrng" then
                    include = stats and stats.delta and stats.delta < -0.01
                elseif include and mode == "unwon" then
                    include = #winners == 0
                elseif include and mode == "tokens" then
                    include = itemNameHasAny(intel.name, { "token", "vanquisher", "protector", "conqueror", "forgotten", "fallen" })
                elseif include and mode == "recipes" then
                    include = itemNameHasAny(intel.name, { "pattern:", "plans:", "formula:", "schematic:", "design:", "recipe:" }) or source.sourceKind == "recipe"
                elseif include and mode == "weapons" then
                    include = itemNameHasAny(intel.name, { "blade", "sword", "axe", "mace", "dagger", "staff", "bow", "crossbow", "gun", "wand", "fist", "spear", "polearm", "shield" })
                elseif include and mode == "armor" then
                    include = itemNameHasAny(intel.name, { "helm", "cowl", "hood", "shoulder", "pauldron", "chest", "robe", "vest", "glove", "gauntlet", "belt", "girdle", "leg", "greave", "boot", "sandal", "bracer", "wrist", "cloak", "ring", "band", "neck", "choker", "trinket" })
                elseif include and mode:match("^phase%d$") then
                    include = tonumber(source.phase) == tonumber(mode:match("phase(%d)"))
                end
                if include then
                    table.insert(rows, {
                        itemId = itemId,
                        itemName = intel.name,
                        itemLink = intel.itemLink,
                        quality = intel.quality,
                        icon = itemIconFor(itemId, intel.itemLink),
                        raidId = sourceRaidId,
                        encounterId = sourceEncounterId,
                        phase = source.phase,
                        label = intel.name or ("Item " .. tostring(itemId)),
                        detail = "Phase " .. tostring(source.phase or "?") .. " / " .. tostring(source.raidName or "Raid") .. " / " .. tostring(source.sourceName or source.statisticBossName or "Unknown source") .. " / expected " .. expected .. " / your raids " .. actual .. " / wants " .. tostring(#wishes) .. " / winners " .. tostring(#winners),
                        expectedRate = expected,
                        actualRate = actual,
                        state = #wishes > 0 and "selected" or (#winners > 0 and "expanded" or "muted"),
                        routeId = "tools.lootdecision",
                        params = { itemId = itemId },
                    })
                end
                break
            end
        end
    end
    table.sort(rows, function(left, right)
        if tostring(left.encounterId or "") == tostring(right.encounterId or "") then
            return tostring(left.itemName) < tostring(right.itemName)
        end
        return tostring(left.encounterId or "") < tostring(right.encounterId or "")
    end)
    limit = limit or #rows
    while #rows > limit do
        table.remove(rows)
    end
    return rows
end

function Addon:GetRaidCommandModeRows(encounterOrId)
    local encounter = resolveEncounter(self, encounterOrId)
    local rows = {}
    local currentRaidId = selectedRaidId(self)
    local raid = currentRaidId and self.raids and self.raids[currentRaidId] or nil
    table.insert(rows, routeRow("Current operation", encounter and encounter.name or (raid and raid.name or "No raid detected"), "tools.readiness", encounter and { encounterId = encounter.id } or nil, encounter and "selected" or "muted"))
    for _, row in ipairs(self:GetRaidReadinessRows(encounter)) do
        if row.score or row.state == "danger" or row.state == "selected" then
            row.label = "Readiness: " .. tostring(row.label)
            table.insert(rows, row)
        end
        if #rows >= 6 then
            break
        end
    end
    for _, row in ipairs(self:GetBetweenPullCommanderRows(encounter)) do
        row.label = "Commander: " .. tostring(row.label)
        table.insert(rows, row)
        if #rows >= 10 then
            break
        end
    end
    for _, row in ipairs(self:GetPlayerRiskRows(4)) do
        row.label = "Risk: " .. tostring(row.label)
        table.insert(rows, row)
    end
    for _, row in ipairs(self:GetLiveTimelineRows(encounter, 4)) do
        row.label = "Timer: " .. tostring(row.label)
        table.insert(rows, row)
    end
    return rows
end

function Addon:GetUpgradeFinderRows(playerName, limit)
    local profile = self.GetRaidMemoryPlayerProfile and self:GetRaidMemoryPlayerProfile(playerName) or nil
    if not profile or profile.missing then
        return { routeRow("No player profile", "Open or scan Raid Memory for this player first.", "memory.players", nil, "muted") }
    end
    local equipped = {}
    for _, item in ipairs((profile.latestGear and profile.latestGear.items) or {}) do
        if item.itemId then
            equipped[tonumber(item.itemId)] = true
        end
    end
    local rows = {}
    for _, wish in ipairs(self.GetRaidMemoryPlayerWishlist and self:GetRaidMemoryPlayerWishlist(playerName, 80) or {}) do
        local itemId = tonumber(wish.itemId)
        if itemId and not equipped[itemId] then
            local intel = self.lootByItemId and self.lootByItemId[itemId] or nil
            local source = intel and (intel.sources or {})[1] or nil
            local winners = self.GetRaidMemoryItemWinners and self:GetRaidMemoryItemWinners(itemId, 5) or {}
            local sourceText = source and (tostring(source.raidName or "Raid") .. " - " .. tostring(source.sourceName or source.statisticBossName or "source")) or "unknown source"
            table.insert(rows, {
                itemId = itemId,
                itemLink = wish.itemLink,
                itemName = wish.itemName or (intel and intel.name),
                quality = intel and intel.quality,
                icon = itemIconFor(itemId, wish.itemLink),
                label = tostring(wish.itemName or (intel and intel.name) or itemId),
                detail = "Wanted upgrade / " .. sourceText .. " / already won by " .. tostring(#winners),
                state = #winners > 0 and "selected" or "expanded",
                routeId = "tools.lootdecision",
                params = { itemId = itemId, itemValue = wish.itemLink or itemId },
            })
        end
    end
    for _, entry in ipairs((self.GetRaidMemoryPlayerGearChecks and self:GetRaidMemoryPlayerGearChecks(playerName) or {}).wonNotEquipped or {}) do
        table.insert(rows, {
            itemId = entry.itemId,
            itemLink = entry.itemLink,
            itemName = entry.itemName,
            label = "Won upgrade not equipped: " .. tostring(entry.itemName or entry.itemLink or entry.itemId),
            detail = tostring(entry.bossName or "Unknown source") .. " / " .. formatDate(entry.timestamp),
            state = "danger",
            routeId = "tools.lootdecision",
            params = { itemId = entry.itemId, itemValue = entry.itemLink or entry.itemId },
        })
    end
    table.sort(rows, function(left, right)
        return tostring(left.label) < tostring(right.label)
    end)
    limit = limit or 40
    while #rows > limit do
        table.remove(rows)
    end
    if #rows == 0 then
        table.insert(rows, routeRow("No obvious upgrade targets", "Wishlist and won-but-not-equipped checks do not show pending upgrades.", "memory.wishlist", nil, "expanded"))
    end
    return rows
end

function Addon:GetLootHistoryTimelineRows(itemValue, limit)
    local itemId = itemIdFromValue(itemValue)
    if not itemId then
        return { routeRow("No item selected", "Enter an item ID or click a loot icon.", "tools.lootbrowser", nil, "muted") }
    end
    local intel = self.lootByItemId and self.lootByItemId[itemId] or nil
    local rows = {}
    table.insert(rows, {
        itemId = itemId,
        itemName = intel and intel.name or ("Item " .. tostring(itemId)),
        itemLink = intel and intel.itemLink,
        quality = intel and intel.quality,
        label = intel and intel.name or ("Item " .. tostring(itemId)),
        detail = "Loot history timeline for item " .. tostring(itemId) .. ".",
        state = intel and "selected" or "muted",
        routeId = "tools.lootdecision",
        params = { itemId = itemId },
    })
    for _, source in ipairs(intel and intel.sources or {}) do
        local stats = self.GetRaidMemoryLootRngStats and self:GetRaidMemoryLootRngStats(itemId, source) or nil
        table.insert(rows, {
            label = "Source: " .. tostring(source.raidName or "Raid") .. " / " .. tostring(source.sourceName or source.statisticBossName or "Unknown"),
            detail = "Expected " .. tostring(source.dropRate and string.format("%.2f%%", tonumber(source.dropRate) or 0) or "unknown") .. " / tracked drops " .. tostring(stats and stats.dropCount or 0) .. "/" .. tostring(stats and stats.killCount or 0),
            state = "muted",
            routeId = source.encounterId and "boss.guide" or nil,
            params = source.encounterId and { encounterId = source.encounterId, section = "loot" } or nil,
        })
    end
    for _, winner in ipairs(self.GetRaidMemoryItemWinners and self:GetRaidMemoryItemWinners(itemId, limit or 40) or {}) do
        table.insert(rows, {
            label = formatDate(winner.timestamp) .. " - " .. tostring(shortName(winner.playerName)),
            detail = tostring(winner.bossName or winner.raidName or "Unknown source") .. tostring(winner.cost and (" / cost " .. tostring(winner.cost)) or ""),
            state = "expanded",
            routeId = "memory.player",
            params = { playerName = winner.playerName },
        })
    end
    return rows
end

function Addon:GetCoreRaiderRows(limit)
    local rows = {}
    for _, row in ipairs(self.GetRaidMemoryReliabilityRows and self:GetRaidMemoryReliabilityRows(200) or {}) do
        local reliability = row.reliability or {}
        table.insert(rows, {
            playerName = row.playerName,
            label = tostring(row.displayName or row.playerName),
            detail = tostring(reliability.label or "Unknown") .. " / " .. tostring(reliability.score or 0) .. "/100 / loot " .. tostring(row.lootCount or 0) .. " / " .. table.concat(reliability.reasons or {}, ", "),
            state = reliability.state,
            routeId = "memory.player",
            params = { playerName = row.playerName },
            score = reliability.score or 0,
        })
    end
    table.sort(rows, function(left, right)
        if left.score == right.score then
            return tostring(left.label) < tostring(right.label)
        end
        return left.score > right.score
    end)
    limit = limit or 50
    while #rows > limit do
        table.remove(rows)
    end
    if #rows == 0 then
        table.insert(rows, routeRow("No player history", "Record raids to build core-raider scores.", "memory.sessions", nil, "muted"))
    end
    return rows
end

function Addon:GetBossProgressionRows(raidQuery, limit)
    local raidId = selectedRaidId(self, raidQuery)
    local rows = {}
    for _, row in ipairs(self.GetRaidMemoryBossFarmRows and self:GetRaidMemoryBossFarmRows(200) or {}) do
        if not raidId or row.raidId == raidId then
            local avg = (row.kills or 0) > 0 and (row.killDuration or 0) / math.max(1, row.kills or 1) or nil
            table.insert(rows, {
                label = tostring(row.encounterName),
                detail = "kills " .. tostring(row.kills or 0) .. " / wipes " .. tostring(row.wipes or 0) .. " / attempts " .. tostring(row.attempts or 0) .. " / avg kill " .. formatDuration(avg) .. " / best " .. formatDuration(row.bestKillDuration),
                state = (row.kills or 0) == 0 and "danger" or ((row.wipes or 0) > 0 and "selected" or "expanded"),
                routeId = row.encounterId and "boss.guide" or nil,
                params = row.encounterId and { encounterId = row.encounterId, section = "overview" } or nil,
            })
        end
    end
    limit = limit or 50
    while #rows > limit do
        table.remove(rows)
    end
    if #rows == 0 then
        table.insert(rows, routeRow("No boss progression data", "Boss attempts populate after recorded encounters.", "memory.sessions", nil, "muted"))
    end
    return rows
end

function Addon:GetAssignmentDiffRows(encounterOrId)
    local encounter = resolveEncounter(self, encounterOrId)
    if not encounter then
        return { routeRow("No boss selected", "Open a boss or use /coach assignmentdiff <boss>.", "raids.home", nil, "muted") }
    end
    local rows = {}
    local coverage = self.GetAssignmentCoverage and self:GetAssignmentCoverage(encounter) or nil
    table.insert(rows, {
        label = encounter.name .. " assignment diff",
        detail = coverage and (tostring((coverage.total or 0) - (coverage.missing or 0)) .. "/" .. tostring(coverage.total or 0) .. " covered") or "Coverage unavailable.",
        state = coverage and (coverage.missing or 0) > 0 and "danger" or "expanded",
        routeId = "tools.assignments",
        params = { encounterId = encounter.id },
    })
    for _, line in ipairs((coverage and coverage.lines) or {}) do
        if (line.assigned or 0) < (line.required or 1) then
            table.insert(rows, {
                label = "Missing: " .. tostring(line.label or (line.ability and line.ability.name) or "Mechanic"),
                detail = tostring(line.assigned or 0) .. "/" .. tostring(line.required or 1) .. " assigned.",
                state = "danger",
                routeId = "tools.autofill",
                params = { encounterId = encounter.id },
            })
        end
    end
    for _, row in ipairs(self:GetAssignmentAutofillRows(encounter)) do
        table.insert(rows, {
            label = "Suggestion: " .. tostring(row.playerName ~= "" and shortName(row.playerName) or "OPEN") .. " -> " .. tostring(row.position or row.encounterRole or "Mechanic"),
            detail = tostring(row.customText or row.reason or ""),
            state = row.state,
            routeId = "tools.autofill",
            params = { encounterId = encounter.id },
        })
    end
    return rows
end

local ITEM_CACHE_PENDING_DETAIL_LIMIT = 120
local ITEM_CACHE_SYNC_REQUEST_LIMIT = 40

local itemCacheSourceLabels = {
    loot = "Loot log",
    wishlist = "Wishlist",
    gear_item = "Gear item",
    gem = "Gem",
    loot_table = "Loot table",
}

local itemCacheSourceWeights = {
    loot = 50,
    wishlist = 45,
    gear_item = 25,
    gem = 15,
    loot_table = 5,
}

local function itemCacheSourceLabel(source)
    return itemCacheSourceLabels[source] or tostring(source or "Item")
end

local function itemCacheLinkName(link)
    return tostring(link or ""):match("%[(.-)%]")
end

local function itemCacheContextText(context)
    context = context or {}
    local parts = {}
    if context.owner and context.owner ~= "" then
        table.insert(parts, shortName(context.owner))
    end
    if context.slotName and context.slotName ~= "" then
        table.insert(parts, context.slotName)
    end
    if context.itemName and context.itemName ~= "" then
        table.insert(parts, context.itemName)
    end
    if context.detail and context.detail ~= "" then
        table.insert(parts, context.detail)
    end
    if #parts == 0 then
        return "local data"
    end
    return table.concat(parts, " / ")
end

local function itemCacheFallback(addon, itemId, source, context)
    local cached = addon.GetItemCacheName and addon:GetItemCacheName(itemId) or nil
    if cached and cached.name and cached.name ~= "" then
        return cached.name, cached.texture, "saved"
    end
    local contextName = context and Utils.Trim(context.cacheName or itemCacheLinkName(context.itemLink) or "")
    if contextName and contextName ~= "" then
        return contextName, nil, source or "local"
    end
    local intel = addon.lootByItemId and addon.lootByItemId[tonumber(itemId)] or nil
    if intel and intel.name and intel.name ~= "" then
        return intel.name, nil, "loot_table"
    end
    return nil, nil, nil
end

local function itemCachePrimarySource(entry)
    if not entry then
        return "item"
    end
    local best, bestWeight = nil, -1
    for _, source in ipairs(entry.sourceOrder or {}) do
        local weight = itemCacheSourceWeights[source] or 0
        if weight > bestWeight then
            best, bestWeight = source, weight
        end
    end
    return best or "item"
end

local function itemCacheSourceSummary(entry)
    local labels = {}
    for _, source in ipairs(entry.sourceOrder or {}) do
        table.insert(labels, itemCacheSourceLabel(source))
    end
    if #labels == 0 then
        return "Item"
    end
    return table.concat(labels, ", ")
end

function Addon:ResolveItemCacheNow(limit)
    local memory = ensureMemory(self)
    local checked, resolved, pending = 0, 0, 0
    local seen = {}
    local function touch(itemId, source, context)
        itemId = tonumber(itemId)
        if not itemId then
            return
        end
        source = source or "item"
        local entry = seen[itemId]
        if not entry then
            entry = {
                itemId = itemId,
                sources = {},
                sourceOrder = {},
                contexts = {},
            }
            seen[itemId] = entry
            checked = checked + 1
            local name, link, _, _, _, _, _, _, _, texture
            if GetItemInfo then
                name, link, _, _, _, _, _, _, _, texture = GetItemInfo(itemId)
            end
            local linkName = itemCacheLinkName(link)
            if name or linkName then
                resolved = resolved + 1
                entry.clientResolved = true
                entry.name = name or linkName
                entry.link = link
                entry.texture = texture
                if entry.name then
                    self:RememberItemCacheName(itemId, entry.name, texture, "client")
                end
            else
                pending = pending + 1
                entry.clientResolved = false
                entry.texture = texture
            end
        end
        if not entry.sources[source] then
            entry.sources[source] = true
            table.insert(entry.sourceOrder, source)
        end
        if context and #entry.contexts < 3 then
            table.insert(entry.contexts, context)
        end
        if not entry.clientResolved then
            local fallbackName, fallbackTexture, fallbackSource = itemCacheFallback(self, itemId, source, context)
            if fallbackName and fallbackName ~= "" then
                entry.fallbackName = entry.fallbackName or fallbackName
                entry.fallbackTexture = entry.fallbackTexture or fallbackTexture
                entry.fallbackSource = entry.fallbackSource or fallbackSource
                if fallbackSource ~= "saved" and fallbackSource ~= "loot_table" then
                    self:RememberItemCacheName(itemId, fallbackName, fallbackTexture, fallbackSource or source)
                end
            end
        end
    end
    for _, lootKey in ipairs(memory.lootOrder or {}) do
        local entry = memory.lootLog[lootKey]
        touch(entry and entry.itemId, "loot", entry and {
            owner = entry.playerName or entry.winner,
            cacheName = entry.itemName or itemCacheLinkName(entry.itemLink),
            itemLink = entry.itemLink,
            itemName = entry.itemName or itemCacheLinkName(entry.itemLink),
            detail = entry.bossName or entry.source,
        } or nil)
    end
    for _, wishKey in ipairs(memory.wishlistOrder or {}) do
        local wish = memory.wishlist[wishKey]
        touch(wish and wish.itemId, "wishlist", wish and {
            owner = wish.playerName,
            cacheName = wish.itemName or itemCacheLinkName(wish.itemLink),
            itemLink = wish.itemLink,
            itemName = wish.itemName or itemCacheLinkName(wish.itemLink),
            detail = wish.note,
        } or nil)
    end
    for _, player in pairs(memory.players or {}) do
        for _, item in ipairs((player.latestGear and player.latestGear.items) or {}) do
            touch(item.itemId, "gear_item", {
                owner = player.name or player.displayName,
                cacheName = item.itemName or itemCacheLinkName(item.itemLink),
                itemLink = item.itemLink,
                itemName = item.itemName or itemCacheLinkName(item.itemLink),
                slotName = item.slotName,
            })
            for _, gemId in ipairs(item.gemIds or {}) do
                touch(gemId, "gem", {
                    owner = player.name or player.displayName,
                    itemName = item.itemName or itemCacheLinkName(item.itemLink),
                    slotName = item.slotName,
                })
            end
        end
    end
    if self.lootByItemId then
        for itemId, intel in pairs(self.lootByItemId) do
            local source = intel and intel.sources and intel.sources[1] or nil
            touch(itemId, "loot_table", {
                cacheName = intel and intel.name,
                itemName = intel and intel.name,
                detail = source and (tostring(source.raidName or source.raidId or "Raid") .. " " .. tostring(source.sourceName or source.sourceKind or "source")) or nil,
            })
            if limit and checked >= limit then
                break
            end
        end
    end
    local pendingIds = {}
    local checkedBySource, pendingTooltipBySource, pendingDisplayBySource = {}, {}, {}
    local fallbackResolved, displayPending, pendingActionable, pendingActionableTooltip = 0, 0, 0, 0
    for itemId, entry in pairs(seen) do
        for source in pairs(entry.sources or {}) do
            checkedBySource[source] = (checkedBySource[source] or 0) + 1
        end
        if not entry.clientResolved then
            local displayName = entry.fallbackName or entry.name
            local hasDisplay = displayName and displayName ~= ""
            if hasDisplay then
                fallbackResolved = fallbackResolved + 1
            else
                displayPending = displayPending + 1
            end
            local actionable = entry.sources.loot or entry.sources.wishlist
            if actionable then
                pendingActionableTooltip = pendingActionableTooltip + 1
                if not hasDisplay then
                    pendingActionable = pendingActionable + 1
                end
            end
            for source in pairs(entry.sources or {}) do
                pendingTooltipBySource[source] = (pendingTooltipBySource[source] or 0) + 1
                if not hasDisplay then
                    pendingDisplayBySource[source] = (pendingDisplayBySource[source] or 0) + 1
                end
            end
            local primarySource = itemCachePrimarySource(entry)
            table.insert(pendingIds, {
                itemId = itemId,
                source = primarySource,
                sourceLabel = itemCacheSourceLabel(primarySource),
                sourceSummary = itemCacheSourceSummary(entry),
                sourceWeight = itemCacheSourceWeights[primarySource] or 0,
                displayName = displayName,
                displayMissing = not hasDisplay,
                actionable = actionable == true,
                context = itemCacheContextText(entry.contexts and entry.contexts[1]),
                fallbackSource = entry.fallbackSource,
            })
        end
    end
    table.sort(pendingIds, function(left, right)
        if left.displayMissing ~= right.displayMissing then
            return left.displayMissing == true
        end
        if left.actionable ~= right.actionable then
            return left.actionable == true
        end
        if left.sourceWeight ~= right.sourceWeight then
            return (left.sourceWeight or 0) > (right.sourceWeight or 0)
        end
        return (left.itemId or 0) < (right.itemId or 0)
    end)
    while #pendingIds > ITEM_CACHE_PENDING_DETAIL_LIMIT do
        table.remove(pendingIds)
    end
    memory.itemCacheResolver = {
        checked = checked,
        resolved = resolved,
        pending = pending,
        displayResolved = checked - displayPending,
        displayPending = displayPending,
        fallbackResolved = fallbackResolved,
        pendingActionable = pendingActionable,
        pendingActionableTooltip = pendingActionableTooltip,
        checkedBySource = checkedBySource,
        pendingTooltipBySource = pendingTooltipBySource,
        pendingDisplayBySource = pendingDisplayBySource,
        pendingIds = pendingIds,
        syncedNames = #(memory.itemCacheNameOrder or {}),
        updatedAt = now(),
    }
    return memory.itemCacheResolver
end

function Addon:GetPendingItemCacheIds(limit, options)
    options = options or {}
    limit = tonumber(limit) or ITEM_CACHE_SYNC_REQUEST_LIMIT
    local memory = ensureMemory(self)
    local data = memory.itemCacheResolver
    if not data or data.pendingIds == nil or data.displayPending == nil then
        data = self:ResolveItemCacheNow(800)
    end
    local ids, seen = {}, {}
    local function add(row)
        local itemId = row and tonumber(row.itemId)
        if not itemId or seen[itemId] then
            return
        end
        if options.actionableOnly and not row.actionable then
            return
        end
        seen[itemId] = true
        table.insert(ids, itemId)
    end
    for _, row in ipairs(data.pendingIds or {}) do
        if row.displayMissing then
            add(row)
            if #ids >= limit then
                return ids
            end
        end
    end
    for _, row in ipairs(data.pendingIds or {}) do
        add(row)
        if #ids >= limit then
            return ids
        end
    end
    return ids
end

function Addon:GetItemCacheSyncEntries(ids, limit)
    limit = tonumber(limit) or 12
    local entries = {}
    for _, value in ipairs(ids or {}) do
        local itemId = tonumber(value)
        if itemId then
            local name, texture, source = nil, nil, "saved"
            if GetItemInfo then
                local itemName, link, _, _, _, _, _, _, _, itemTexture = GetItemInfo(itemId)
                name = itemName or itemCacheLinkName(link)
                texture = itemTexture
                if name and name ~= "" then
                    self:RememberItemCacheName(itemId, name, texture, "client")
                    source = "client"
                end
            end
            if not name or name == "" then
                local cached = self:GetItemCacheName(itemId)
                if cached then
                    name, texture, source = cached.name, cached.texture, cached.source or "saved"
                end
            end
            if (not name or name == "") and self.lootByItemId and self.lootByItemId[itemId] then
                name, source = self.lootByItemId[itemId].name, "loot_table"
            end
            if name and name ~= "" then
                table.insert(entries, {
                    itemId = itemId,
                    name = name,
                    texture = texture,
                    source = source,
                })
                if #entries >= limit then
                    break
                end
            end
        end
    end
    return entries
end

function Addon:ReceiveItemCacheSyncEntry(values, sender)
    local itemId = tonumber(values and values.id)
    local name = Utils.Trim(values and values.name or "")
    if not itemId or name == "" then
        return false
    end
    local texture = Utils.Trim(values.texture or "")
    if texture == "" then
        texture = nil
    end
    self:RememberItemCacheName(itemId, name, texture, "sync", sender and shortName(sender) or nil)
    local memory = ensureMemory(self)
    memory.itemCacheSync.lastReceivedAt = now()
    memory.itemCacheSync.lastReceivedFrom = sender and shortName(sender) or nil
    memory.itemCacheSync.received = (memory.itemCacheSync.received or 0) + 1
    if memory.itemCacheResolver then
        memory.itemCacheResolver.syncedNames = #(memory.itemCacheNameOrder or {})
        memory.itemCacheResolver.lastSyncReceivedAt = memory.itemCacheSync.lastReceivedAt
        memory.itemCacheResolver.pendingIds = nil
        memory.itemCacheResolver.displayPending = nil
    end
    return true
end

function Addon:NoteItemCacheSyncRequest(count)
    local memory = ensureMemory(self)
    memory.itemCacheSync.lastRequestedAt = now()
    memory.itemCacheSync.lastRequestedCount = tonumber(count) or 0
end

function Addon:NoteItemCacheSyncAnswer(target, count)
    local memory = ensureMemory(self)
    memory.itemCacheSync.lastAnsweredAt = now()
    memory.itemCacheSync.lastAnsweredTo = target and shortName(target) or nil
    memory.itemCacheSync.lastAnsweredCount = tonumber(count) or 0
end

function Addon:GetInspectCacheResolverRows()
    local memory = ensureMemory(self)
    local data = memory.itemCacheResolver
    if not data or data.pendingIds == nil or data.displayPending == nil then
        data = self:ResolveItemCacheNow(600)
    end
    local rows = {
        {
            label = "Item cache resolver",
            detail = "Checked " .. tostring(data.checked or 0) .. " id(s) / client tooltips pending " .. tostring(data.pending or 0) .. " / display missing " .. tostring(data.displayPending or 0) .. " / synced names " .. tostring(data.syncedNames or 0) .. " / " .. formatDate(data.updatedAt),
            state = (data.pendingActionable or 0) > 0 and "danger" or ((data.displayPending or 0) > 0 and "selected" or "expanded"),
        },
        {
            label = "Actionable cache misses",
            detail = tostring(data.pendingActionable or 0) .. " loot/wishlist id(s) still have no readable local or synced name; " .. tostring(data.pendingActionableTooltip or 0) .. " have client tooltips pending.",
            state = (data.pendingActionable or 0) > 0 and "danger" or "expanded",
        },
        {
            label = "Gear and gem noise",
            detail = "Gear/gem tooltip misses stay on this page and no longer create raid-start alerts unless a loot/wishlist row lacks a readable name.",
            state = ((data.pendingDisplayBySource and ((data.pendingDisplayBySource.gear_item or 0) + (data.pendingDisplayBySource.gem or 0))) or 0) > 0 and "selected" or "muted",
        },
        {
            label = "Peer name sync",
            detail = "Use Sync Missing to ask updated raid/party clients for addon-local names/icons. Native item links still depend on the Blizzard client cache.",
            state = "selected",
        },
        routeRow("Scan gear snapshots", "Queue nearby raid gear scans and refresh player equipment cache.", "memory.players", nil, "expanded"),
        routeRow("Open gear audit", "Audit latest known gear with hoverable items.", "tools.gearaudit", nil, "selected"),
    }
    local orderedSources = { "loot", "wishlist", "gear_item", "gem", "loot_table" }
    for _, source in ipairs(orderedSources) do
        local checkedCount = data.checkedBySource and data.checkedBySource[source] or 0
        local tooltipPending = data.pendingTooltipBySource and data.pendingTooltipBySource[source] or 0
        local displayMissing = data.pendingDisplayBySource and data.pendingDisplayBySource[source] or 0
        if checkedCount > 0 or tooltipPending > 0 or displayMissing > 0 then
            table.insert(rows, {
                label = itemCacheSourceLabel(source),
                detail = tostring(checkedCount) .. " checked / tooltip pending " .. tostring(tooltipPending) .. " / display missing " .. tostring(displayMissing) .. ".",
                state = displayMissing > 0 and ((source == "loot" or source == "wishlist") and "danger" or "selected") or "expanded",
            })
        end
    end
    for _, pendingRow in ipairs(data.pendingIds or {}) do
        local display = pendingRow.displayName and ("name fallback " .. tostring(pendingRow.displayName)) or "no local name yet"
        table.insert(rows, {
            label = tostring(pendingRow.sourceLabel or "Item") .. " " .. tostring(pendingRow.itemId),
            detail = display .. " / " .. tostring(pendingRow.sourceSummary or "") .. " / " .. tostring(pendingRow.context or ""),
            state = pendingRow.displayMissing and (pendingRow.actionable and "danger" or "selected") or "muted",
            routeId = pendingRow.source == "wishlist" and "memory.wishlist" or (pendingRow.source == "gear_item" or pendingRow.source == "gem") and "tools.enhancements" or "tools.cache",
            params = pendingRow.itemId and { itemId = pendingRow.itemId } or nil,
        })
    end
    return rows
end

local function ensureOfficerNotes(addon)
    local memory = ensureMemory(addon)
    memory.officerNotes = memory.officerNotes or { players = {}, encounters = {}, order = {} }
    memory.officerNotes.players = memory.officerNotes.players or {}
    memory.officerNotes.encounters = memory.officerNotes.encounters or {}
    memory.officerNotes.order = memory.officerNotes.order or {}
    return memory.officerNotes
end

function Addon:SetOfficerNote(kind, key, note)
    kind = tostring(kind or "player")
    key = Utils.Trim(key or "")
    note = Utils.Trim(note or "")
    if key == "" then
        return false, "Choose a player or boss for the officer note."
    end
    local notes = ensureOfficerNotes(self)
    local bucket = kind == "encounter" and notes.encounters or notes.players
    if note == "" then
        bucket[key] = nil
        return true, "Officer note cleared."
    end
    bucket[key] = { note = note, updatedAt = now() }
    table.insert(notes.order, 1, kind .. ":" .. key)
    while #notes.order > 80 do
        table.remove(notes.order)
    end
    return true, "Officer note saved."
end

function Addon:GetOfficerNote(kind, key)
    local notes = ensureOfficerNotes(self)
    local bucket = tostring(kind or "player") == "encounter" and notes.encounters or notes.players
    return key and bucket[key] or nil
end

function Addon:GetOfficerNoteRows(limit)
    local notes = ensureOfficerNotes(self)
    local rows = {}
    for key, entry in pairs(notes.players or {}) do
        table.insert(rows, {
            label = "Player: " .. tostring(shortName(key)),
            detail = tostring(entry.note or "") .. " / " .. formatDate(entry.updatedAt),
            state = "selected",
            routeId = "memory.player",
            params = { playerName = key },
            updatedAt = entry.updatedAt or 0,
        })
    end
    for encounterId, entry in pairs(notes.encounters or {}) do
        local encounter = self.GetEncounter and self:GetEncounter(encounterId) or nil
        table.insert(rows, {
            label = "Boss: " .. tostring(encounter and encounter.name or encounterId),
            detail = tostring(entry.note or "") .. " / " .. formatDate(entry.updatedAt),
            state = "expanded",
            routeId = encounter and "boss.guide" or nil,
            params = encounter and { encounterId = encounter.id, section = "overview" } or nil,
            updatedAt = entry.updatedAt or 0,
        })
    end
    table.sort(rows, function(left, right)
        return (left.updatedAt or 0) > (right.updatedAt or 0)
    end)
    limit = limit or 40
    while #rows > limit do
        table.remove(rows)
    end
    if #rows == 0 then
        table.insert(rows, routeRow("No officer notes", "Save player or boss notes to surface them in raid context.", "tools.officernotes", nil, "muted"))
    end
    return rows
end

function Addon:BuildPostRaidReportLines(sessionId)
    local session = sessionId and self.GetRaidMemorySession and self:GetRaidMemorySession(sessionId) or nil
    session = session or (self.GetLastRaidMemorySession and self:GetLastRaidMemorySession() or nil)
    if not session then
        return { "DJ TBC Raid Assistant: no recorded raid session." }
    end
    local summary = self:GetRaidMemorySessionSummary(session)
    local lines = {
        "DJ TBC Raid Assistant Post-Raid Report",
        tostring(session.instanceName or "Recorded raid") .. " / clear " .. formatDuration(summary.clearDuration) .. " / bosses " .. tostring(summary.bossKills or 0) .. " / tries " .. tostring(summary.attempts or 0) .. " / loot " .. tostring(summary.lootCount or 0),
    }
    for _, boss in ipairs(self:GetRaidMemorySessionBossRows(session)) do
        local line = tostring(boss.encounterName) .. ": kills " .. tostring(boss.kills or 0) .. ", wipes " .. tostring(boss.wipes or 0) .. ", best " .. formatDuration(boss.bestKillDuration)
        if boss.hasBossDpsReport then
            line = line
                .. ", boss DPS " .. tostring(math.floor((tonumber(boss.latestBossRaidDps) or 0) + 0.5))
                .. ", top " .. tostring(boss.latestBossTopPlayerName or "Unknown") .. " " .. tostring(math.floor((tonumber(boss.latestBossTopPlayerDps) or 0) + 0.5))
            if (boss.latestBossTrainingFlags or 0) > 0 then
                line = line .. ", training flags " .. tostring(boss.latestBossTrainingFlags)
            end
        end
        table.insert(lines, line)
        if #lines >= 8 then
            break
        end
    end
    local noLoot = self:GetRaidMemorySessionNoLootPlayers(session, 8)
    if #noLoot > 0 then
        local names = {}
        for _, player in ipairs(noLoot) do
            table.insert(names, tostring(player.displayName or shortName(player.name)))
        end
        table.insert(lines, "No loot: " .. table.concat(names, ", "))
    end
    return lines
end

function Addon:GetPostRaidReportRows(sessionId)
    local rows = {}
    for _, line in ipairs(self:BuildPostRaidReportLines(sessionId)) do
        table.insert(rows, { label = "Report", detail = line, state = "expanded" })
    end
    for _, row in ipairs(self:GetPostRaidCoachRows(sessionId)) do
        row.label = "Coach: " .. tostring(row.label)
        table.insert(rows, row)
    end
    return rows
end

function Addon:GetMechanicAccountabilityRows(limit)
    local rows = {}
    for _, row in ipairs(self:GetMistakeHeatmapRows(limit or 80)) do
        if row.routeId == "tools.pullreplay" and row.state == "muted" then
            table.insert(rows, row)
            break
        end
        table.insert(rows, {
            label = tostring(row.playerName and shortName(row.playerName) or "Unknown") .. " accountability",
            detail = tostring(row.mechanic or row.label) .. " / " .. tostring(row.detail or ""),
            state = row.state,
            routeId = row.playerName and "memory.player" or "tools.heatmap",
            params = row.playerName and { playerName = row.playerName } or nil,
            weight = row.weight or 0,
        })
    end
    if #rows == 0 then
        table.insert(rows, routeRow("No accountability signals", "Pull history will populate repeat mechanic failures.", "tools.pullreplay", nil, "muted"))
    end
    return rows
end

local function playerHasItem(profile, itemId)
    itemId = tonumber(itemId)
    if not profile or not profile.latestGear or not itemId then
        return false
    end
    for _, item in ipairs(profile.latestGear.items or {}) do
        if tonumber(item.itemId) == itemId then
            return true
        end
    end
    return false
end

local function playerGearSummary(profile)
    local gear = profile and profile.latestGear
    if not gear then
        return "No gear snapshot"
    end
    return tostring(gear.itemCount or #(gear.items or {})) .. " item(s), captured " .. formatDate(gear.capturedAt)
end

local function joinText(values, fallback)
    local lines = {}
    for _, value in ipairs(values or {}) do
        table.insert(lines, tostring(value))
    end
    if #lines == 0 then
        return fallback or ""
    end
    return table.concat(lines, ", ")
end

function Addon:GetContextHomeRoute()
    local encounter = self.GetActiveEncounter and self:GetActiveEncounter() or nil
    if not encounter and self.FindEncounterByUnit then
        encounter = self:FindEncounterByUnit("target")
    end
    if encounter then
        return "boss.guide", { encounterId = encounter.id, section = "overview" }
    end

    local raidId = self.GetCurrentRaidId and self:GetCurrentRaidId() or nil
    if raidId and self.raids and self.raids[raidId] then
        return "raid.detail", { raidId = raidId }
    end

    local currentSession = self.GetCurrentRaidMemorySession and self:GetCurrentRaidMemorySession() or nil
    if currentSession then
        return "live.dashboard", nil
    end

    return "home", nil
end

function Addon:GetContextAwareHomeRows(limit)
    local rows = {}
    local encounter = self.GetActiveEncounter and self:GetActiveEncounter() or nil
    if not encounter and self.FindEncounterByUnit then
        encounter = self:FindEncounterByUnit("target")
    end
    local raidId = self.GetCurrentRaidId and self:GetCurrentRaidId() or nil
    local raid = raidId and self.raids and self.raids[raidId] or nil
    if encounter then
        table.insert(rows, routeRow("Current boss guide", encounter.name .. " is the best current context.", "boss.guide", { encounterId = encounter.id, section = "overview" }, "selected"))
        table.insert(rows, routeRow("Raid night checklist", "Pre-pull checks, readiness, cache, warnings, assignments, and guide confidence.", "tools.checklist", { encounterId = encounter.id }, "expanded"))
        table.insert(rows, routeRow("Officer sidebar", "Open command mode for boss risk, timers, loot, and next actions.", "tools.commandmode", { encounterId = encounter.id }, "selected"))
    elseif raid then
        table.insert(rows, routeRow("Current raid", raid.name .. " overview from your current instance.", "raid.detail", { raidId = raidId }, "selected"))
        table.insert(rows, routeRow("Raid loot browser", "Filtered icon grid for this instance.", "tools.lootbrowser", { raidId = raidId }, "expanded"))
        table.insert(rows, routeRow("Roster snapshot diff", "Compare current/latest roster to the previous recorded raid.", "tools.rosterdiff", nil, "selected"))
    end
    addRowsWithPrefix(rows, self.GetRoleHomeModeRows and self:GetRoleHomeModeRows(8) or {}, "Mode: ", 3)

    local pendingLoot = self.GetPendingLootDecisionSummary and self:GetPendingLootDecisionSummary() or nil
    if pendingLoot and (pendingLoot.count or 0) > 0 then
        table.insert(rows, routeRow("Pending loot review", tostring(pendingLoot.count) .. " queued item(s) waiting; latest " .. tostring(pendingLoot.latestLabel or "loot award") .. ".", "tools.autolootdecision", nil, "selected"))
    end

    local warnings = self.GetCurrentRaidWarningRows and self:GetCurrentRaidWarningRows(3) or {}
    if #warnings > 0 then
        table.insert(rows, routeRow("Player warnings", tostring(#warnings) .. " tagged or risky player(s) in current/latest roster.", "tools.risk", nil, "danger"))
    end

    local lastSession = self.GetLastRaidMemorySession and self:GetLastRaidMemorySession() or nil
    if lastSession then
        table.insert(rows, routeRow("Latest recorded raid", tostring(lastSession.instanceName or "Recorded raid") .. " report and loot summary.", "memory.session", { sessionId = lastSession.id }, "expanded"))
    end

    if #rows == 0 then
        table.insert(rows, routeRow("Start with raid encyclopedia", "Choose a raid or type a boss, item, player, or tool in Search.", "raids.home", nil, "muted"))
    end
    limit = limit or 6
    while #rows > limit do
        table.remove(rows)
    end
    return rows
end

local function currentOrLastRaidSession(addon)
    local session = addon.GetCurrentRaidMemorySession and addon:GetCurrentRaidMemorySession() or nil
    if session then
        return session
    end
    return addon.GetLastRaidMemorySession and addon:GetLastRaidMemorySession() or nil
end

local function rosterSnapshotRows(addon)
    local snapshot = addon.GetCurrentRosterSnapshot and addon:GetCurrentRosterSnapshot() or nil
    if snapshot and snapshot.roster and #snapshot.roster > 0 then
        return snapshot.roster
    end
    local session = currentOrLastRaidSession(addon)
    local rows = {}
    if session then
        for _, key in ipairs(session.playerOrder or {}) do
            local player = session.players and session.players[key]
            if player then
                table.insert(rows, {
                    name = player.name or key,
                    displayName = player.displayName or shortName(key),
                    classFile = player.classFile,
                })
            end
        end
    end
    return rows
end

local function matchSessionRaid(addon, session, raidId)
    if not isRecordedRaidSession(addon, session) then
        return false
    end
    if raidId and session.raidId == raidId then
        return true
    end
    if not raidId then
        return true
    end
    local raid = addon.raids and addon.raids[raidId]
    if not raid then
        return false
    end
    local sessionKey = Utils.NormalizeKey(session.instanceName or session.raidId or "")
    return sessionKey == Utils.NormalizeKey(raid.name) or sessionKey == Utils.NormalizeKey(raid.shortName) or sessionKey == Utils.NormalizeKey(raid.id)
end

function Addon:GetRaidLockoutPlannerRows(raidQuery, limit)
    local raidId = selectedRaidId(self, raidQuery)
    local raid = self.raids and self.raids[raidId] or nil
    local memory = ensureMemory(self)
    local rows = {
        routeRow("Raid lockout planner", raid and ("Planning around " .. tostring(raid.name) .. ".") or "Choose a raid to inspect local lockout evidence.", "tools.lockoutplanner", raidId and { raidId = raidId } or nil, raid and "selected" or "muted"),
    }

    local foundSavedInstance = false
    if GetNumSavedInstances and GetSavedInstanceInfo then
        local okCount, count = pcall(GetNumSavedInstances)
        count = okCount and tonumber(count) or 0
        for index = 1, count do
            local ok, instanceName, lockoutId, resetSeconds, difficultyId, locked, extended, instanceId, isRaid, maxPlayers, difficultyName, numEncounters, encounterProgress = pcall(GetSavedInstanceInfo, index)
            if ok and instanceName and (isRaid == nil or isRaid) then
                local savedRaidId = self.FindRaidByInstance and self:FindRaidByInstance(instanceName, instanceId) or nil
                if not raidId or savedRaidId == raidId then
                    foundSavedInstance = true
                    local state = locked and "danger" or "expanded"
                    local progress = numEncounters and encounterProgress and (" / bosses " .. tostring(encounterProgress) .. "/" .. tostring(numEncounters)) or ""
                    table.insert(rows, {
                        label = tostring(instanceName) .. (locked and " saved" or " available"),
                        detail = "ID " .. tostring(lockoutId or "unknown") .. " / reset " .. formatDuration(resetSeconds) .. " / " .. tostring(difficultyName or difficultyId or maxPlayers or "raid") .. progress .. (extended and " / extended" or ""),
                        state = state,
                        routeId = savedRaidId and "raid.detail" or "tools.lockoutplanner",
                        params = savedRaidId and { raidId = savedRaidId } or nil,
                    })
                end
            end
        end
    end
    if not foundSavedInstance then
        table.insert(rows, routeRow("No local saved-instance match", raid and ("The WoW client did not report an active " .. tostring(raid.name) .. " lockout for you.") or "The WoW saved-instance API has no matching TBC raid rows.", "tools.lockoutplanner", raidId and { raidId = raidId } or nil, "expanded"))
    end

    local sessionCount, playerCount = 0, {}
    for _, sessionId in ipairs(memory.sessionOrder or {}) do
        local session = memory.sessions[sessionId]
        if matchSessionRaid(self, session, raidId) then
            sessionCount = sessionCount + 1
            for key in pairs(session.players or {}) do
                playerCount[key] = (playerCount[key] or 0) + 1
            end
        end
    end
    local uniquePlayers = 0
    for _ in pairs(playerCount) do
        uniquePlayers = uniquePlayers + 1
    end
    table.insert(rows, routeRow("Recorded lockout evidence", tostring(sessionCount) .. " recorded session(s), " .. tostring(uniquePlayers) .. " unique player(s) tied to this raid locally.", "memory.attendance", nil, sessionCount > 0 and "selected" or "muted"))

    local roster = rosterSnapshotRows(self)
    local playerRows = {}
    for _, player in ipairs(roster or {}) do
        local name = player.name or player.displayName
        local profile = self.GetRaidMemoryPlayerProfile and self:GetRaidMemoryPlayerProfile(name) or nil
        local attendedThisRaid = false
        if profile and not profile.missing then
            for _, summary in ipairs(profile.attendedSessions or {}) do
                if not raidId or summary.raidId == raidId or Utils.NormalizeKey(summary.instanceName or "") == Utils.NormalizeKey(raid and raid.name or raidId) then
                    attendedThisRaid = true
                    break
                end
            end
        end
        table.insert(playerRows, {
            label = tostring(shortName(name)) .. (attendedThisRaid and " has local raid evidence" or " no local raid evidence"),
            detail = profile and not profile.missing and (tostring(profile.attendedCount or 0) .. "/" .. tostring(profile.totalSessions or 0) .. " recorded raid(s); last gear " .. formatDate(profile.latestGear and profile.latestGear.capturedAt)) or "No local profile yet; ask for lockout confirmation if this raid is already in progress.",
            state = attendedThisRaid and "expanded" or "selected",
            routeId = "memory.player",
            params = { playerName = name },
        })
    end
    table.sort(playerRows, function(left, right)
        if left.state == right.state then
            return tostring(left.label) < tostring(right.label)
        end
        return left.state == "selected"
    end)
    addRowsWithPrefix(rows, playerRows, "Roster: ", 18)

    table.insert(rows, routeRow("Cannot inspect other players' lockouts automatically", "WoW exposes your saved instances, not every raider's raid IDs. This page combines local lockout, attendance, roster, and manual confirmation evidence.", "tools.lockoutplanner", raidId and { raidId = raidId } or nil, "muted"))
    limit = limit or 120
    while #rows > limit do table.remove(rows) end
    return rows
end

function Addon:GetFirstTimeRaiderAssistantRows(raidQuery, limit)
    local raidId = selectedRaidId(self, raidQuery)
    local raid = self.raids and self.raids[raidId] or nil
    local roster = rosterSnapshotRows(self)
    local rows = {
        routeRow("First-time raider assistant", raid and ("New and low-history players for " .. tostring(raid.name) .. ".") or "New and low-history players from the current or latest raid roster.", "tools.firsttimeraiders", raidId and { raidId = raidId } or nil, "selected"),
    }
    if #roster == 0 then
        table.insert(rows, routeRow("No roster snapshot", "Run `/coach scan` or open Raid Memory while grouped to capture current raiders.", "memory.players", nil, "muted"))
        return rows
    end

    local flagged = 0
    for _, rosterPlayer in ipairs(roster) do
        local name = rosterPlayer.name or rosterPlayer.displayName
        local profile = self.GetRaidMemoryPlayerProfile and self:GetRaidMemoryPlayerProfile(name) or nil
        local reliability = self.GetRaidMemoryPlayerReliability and self:GetRaidMemoryPlayerReliability(name) or nil
        local isNew = (not profile) or profile.missing or (tonumber(profile.attendedCount) or 0) == 0
        local lowHistory = profile and not profile.missing and (tonumber(profile.attendedCount) or 0) <= 2
        if isNew or lowHistory then
            flagged = flagged + 1
            local detail
            if isNew then
                detail = "No local raid attendance yet; explain loot rules, boss assignments, and voice expectations before first pull."
            else
                detail = tostring(profile.attendedCount or 0) .. "/" .. tostring(profile.totalSessions or 0) .. " recorded raid(s); reliability " .. tostring(reliability and reliability.label or "unknown") .. " " .. tostring(reliability and reliability.score or 0) .. "/100."
            end
            table.insert(rows, {
                label = tostring(shortName(name)) .. (isNew and " first local raid" or " low history"),
                detail = detail,
                state = isNew and "danger" or "selected",
                routeId = "memory.player",
                params = { playerName = name },
            })
        end
    end

    if flagged == 0 then
        table.insert(rows, routeRow("No first-time raider flags", "Every visible/latest roster member has local attendance history.", "memory.players", nil, "expanded"))
    end
    table.insert(rows, routeRow("Explain loot flow", "Gargul handles trades; TRC tracks awarded epic loot, receipts, prior winners, and who needs the item.", "tools.lootcouncilv2", nil, "selected"))
    table.insert(rows, routeRow("Explain role jobs", "Open the role one-pager or role cheat sheet for the next boss before pulling.", "tools.rolecheatsheetv2", nil, "expanded"))
    table.insert(rows, routeRow("Explain danger mechanics", "Use Next 30, phase checklist, and voice script for the shortest possible pull briefing.", "tools.nextthirty", nil, "selected"))
    limit = limit or 100
    while #rows > limit do table.remove(rows) end
    return rows
end

function Addon:GetPerfectUXSuiteRows(raidQuery, encounterOrId, limit)
    local encounter = resolveEncounter(self, encounterOrId)
    local raidId = (encounter and encounter.raidId) or selectedRaidId(self, raidQuery)
    local rows = {
        routeRow("Perfect UX suite", "The high-value raid operating-system surfaces in one place.", "tools.perfectux", raidId and { raidId = raidId } or nil, "selected"),
    }
    if self.GetProductPerfectionRows then
        for _, perfectionRow in ipairs(self:GetProductPerfectionRows(raidId, encounter, 12) or {}) do
            table.insert(rows, perfectionRow)
        end
    end
    table.insert(rows, routeRow("1. Encounter timeline calibration", "Guide timings vs your recorded pull evidence.", "tools.timercalibration", encounter and { encounterId = encounter.id, raidId = raidId } or raidId and { raidId = raidId } or nil, "danger"))
    table.insert(rows, routeRow("2. Player reliability score", "Explainable trust, attendance, ready checks, deaths, rolls, tags, and gear evidence.", "tools.trustv2", nil, "selected"))
    table.insert(rows, routeRow("3. Raid night report export", "Discord/chat-ready post-raid report from the latest session.", "tools.postreport", nil, "expanded"))
    table.insert(rows, routeRow("4. Loot fairness dashboard", "Attendance-adjusted loot pressure and no-loot players.", "tools.looteconomy", nil, "expanded"))
    table.insert(rows, routeRow("5. Role readiness checklist", "Boss-specific tank/healer/melee/ranged jobs.", "tools.rolecheatsheetv2", encounter and { encounterId = encounter.id, raidId = raidId } or nil, "selected"))
    table.insert(rows, routeRow("6. Personal player view", "Player profile with attendance, loot, rolls, tags, and latest known gear.", "memory.players", nil, "selected"))
    table.insert(rows, routeRow("7. Mechanic heatmap", "Repeated deaths and avoidable mechanic signals from pull history.", "tools.heatmap", nil, "danger"))
    table.insert(rows, routeRow("8. Roster coverage warnings", "Class utility, role coverage, boss requirements, and missing support.", "tools.comp", encounter and { encounterId = encounter.id, raidId = raidId } or nil, "danger"))
    table.insert(rows, routeRow("9. Progression coach mode", "Readiness, weaknesses, and next fixes for non-farm bosses.", "tools.progressionready", encounter and { encounterId = encounter.id, raidId = raidId } or raidId and { raidId = raidId } or nil, "danger"))
    table.insert(rows, routeRow("10. Addon health doctor", "Health check, watchdog, route smoke, profiler, and SavedVariables guard.", "tools.health", nil, "expanded"))
    table.insert(rows, routeRow("11. Raid lockout planner", "Your saved instances plus local roster/session lockout evidence.", "tools.lockoutplanner", raidId and { raidId = raidId } or nil, "selected"))
    table.insert(rows, routeRow("12. Assignment templates", "Boss assignment presets, autofill, acknowledgements, and whiteboard.", "tools.assignv2", encounter and { encounterId = encounter.id, raidId = raidId } or raidId and { raidId = raidId } or nil, "selected"))
    table.insert(rows, routeRow("13. Quick in-combat minimal mode", "Compact mode, tiny overlays, Next 30, live callouts, and pull gate.", "tools.compactmode", nil, "selected"))
    table.insert(rows, routeRow("14. Data confidence badges", "Boss, item, and player source confidence with repair queues.", "tools.confidence", encounter and { kind = "boss", encounterId = encounter.id, key = encounter.id } or nil, "danger"))
    table.insert(rows, routeRow("15. First-time raider assistant", "New/low-history raiders and the exact pre-pull explanations they need.", "tools.firsttimeraiders", raidId and { raidId = raidId } or nil, "selected"))
    limit = limit or 80
    while #rows > limit do table.remove(rows) end
    return rows
end

function Addon:GetPlayerComparisonRows(leftPlayer, rightPlayer)
    leftPlayer = Utils.Trim(leftPlayer or "")
    rightPlayer = Utils.Trim(rightPlayer or "")
    if leftPlayer == "" or rightPlayer == "" then
        return { routeRow("Choose two players", "Use current Raid Memory names, target a player, or type names manually.", "memory.players", nil, "muted") }
    end

    local leftProfile = self.GetRaidMemoryPlayerProfile and self:GetRaidMemoryPlayerProfile(leftPlayer) or nil
    local rightProfile = self.GetRaidMemoryPlayerProfile and self:GetRaidMemoryPlayerProfile(rightPlayer) or nil
    local leftReliability = self.GetRaidMemoryPlayerReliability and self:GetRaidMemoryPlayerReliability(leftPlayer) or { score = 0, label = "Unknown", state = "muted", reasons = {} }
    local rightReliability = self.GetRaidMemoryPlayerReliability and self:GetRaidMemoryPlayerReliability(rightPlayer) or { score = 0, label = "Unknown", state = "muted", reasons = {} }
    local leftName = leftProfile and leftProfile.player and (leftProfile.player.displayName or leftProfile.player.name) or leftPlayer
    local rightName = rightProfile and rightProfile.player and (rightProfile.player.displayName or rightProfile.player.name) or rightPlayer
    local leftLoot = leftProfile and leftProfile.player and tonumber(leftProfile.player.lootCount) or 0
    local rightLoot = rightProfile and rightProfile.player and tonumber(rightProfile.player.lootCount) or 0
    local leftTag = leftProfile and leftProfile.player and leftProfile.player.tag or nil
    local rightTag = rightProfile and rightProfile.player and rightProfile.player.tag or nil

    local rows = {
        {
            label = shortName(leftName) .. " vs " .. shortName(rightName),
            detail = "Reliability " .. tostring(leftReliability.score or 0) .. " vs " .. tostring(rightReliability.score or 0) .. " / loot " .. tostring(leftLoot or 0) .. " vs " .. tostring(rightLoot or 0),
            state = (leftTag == "toxic" or rightTag == "toxic" or leftTag == "avoid" or rightTag == "avoid") and "danger" or "selected",
        },
        {
            label = "Reliability",
            detail = shortName(leftName) .. ": " .. tostring(leftReliability.label or "Unknown") .. " (" .. tostring(leftReliability.score or 0) .. "/100) / " .. shortName(rightName) .. ": " .. tostring(rightReliability.label or "Unknown") .. " (" .. tostring(rightReliability.score or 0) .. "/100)",
            state = (leftReliability.score or 0) == (rightReliability.score or 0) and "muted" or ((leftReliability.score or 0) > (rightReliability.score or 0) and leftReliability.state or rightReliability.state),
        },
        {
            label = "Attendance",
            detail = shortName(leftName) .. ": " .. tostring(leftProfile and leftProfile.attendedCount or 0) .. "/" .. tostring(leftProfile and leftProfile.totalSessions or 0) .. " / " .. shortName(rightName) .. ": " .. tostring(rightProfile and rightProfile.attendedCount or 0) .. "/" .. tostring(rightProfile and rightProfile.totalSessions or 0),
            state = "expanded",
        },
        {
            label = "Latest known gear",
            detail = shortName(leftName) .. ": " .. playerGearSummary(leftProfile) .. " / " .. shortName(rightName) .. ": " .. playerGearSummary(rightProfile),
            state = (leftProfile and leftProfile.latestGear and rightProfile and rightProfile.latestGear) and "expanded" or "selected",
        },
        {
            label = "Private tags",
            detail = shortName(leftName) .. ": " .. tostring(leftTag or "none") .. " / " .. shortName(rightName) .. ": " .. tostring(rightTag or "none"),
            state = (leftTag == "toxic" or rightTag == "toxic" or leftTag == "avoid" or rightTag == "avoid") and "danger" or "muted",
            routeId = "tools.risk",
        },
    }

    local leftNote = self.GetOfficerNote and self:GetOfficerNote("player", leftPlayer) or nil
    local rightNote = self.GetOfficerNote and self:GetOfficerNote("player", rightPlayer) or nil
    if leftNote or rightNote then
        table.insert(rows, {
            label = "Officer notes",
            detail = shortName(leftName) .. ": " .. tostring(leftNote and leftNote.note or "none") .. " / " .. shortName(rightName) .. ": " .. tostring(rightNote and rightNote.note or "none"),
            state = "selected",
            routeId = "tools.officernotes",
        })
    end

    table.insert(rows, routeRow("Open " .. shortName(leftName), "Inspect player profile, loot, rolls, attendance, and gear.", "memory.player", { playerName = leftPlayer }, leftProfile and not leftProfile.missing and "expanded" or "muted"))
    table.insert(rows, routeRow("Open " .. shortName(rightName), "Inspect player profile, loot, rolls, attendance, and gear.", "memory.player", { playerName = rightPlayer }, rightProfile and not rightProfile.missing and "expanded" or "muted"))
    return rows
end

function Addon:GetRosterSnapshotDiffRows(limit)
    local compare = self.GetRaidMemoryRosterCompare and self:GetRaidMemoryRosterCompare() or nil
    if not compare then
        return { routeRow("No roster snapshot yet", "Record or scan a raid roster to compare current and previous raid groups.", "memory.home", nil, "muted") }
    end

    local current = compare.current
    local previous = compare.previous
    local rows = {
        {
            label = "Roster snapshot diff",
            detail = tostring(current and current.instanceName or "Current raid") .. " vs " .. tostring(previous and previous.instanceName or "no previous roster") .. " / new " .. tostring(#(compare.newPlayers or {})) .. " / missing " .. tostring(#(compare.missingPlayers or {})) .. " / returning " .. tostring(#(compare.returningPlayers or {})),
            state = previous and "selected" or "muted",
        },
    }

    for _, player in ipairs(compare.taggedPlayers or {}) do
        table.insert(rows, {
            label = "Tagged: " .. tostring(shortName(player.displayName or player.name)),
            detail = tostring(player.tag or "tag") .. tostring(player.note and player.note ~= "" and (" / " .. player.note) or ""),
            state = player.tag == "toxic" and "danger" or "selected",
            routeId = "memory.player",
            params = { playerName = player.name },
        })
    end
    for _, player in ipairs(compare.newPlayers or {}) do
        table.insert(rows, {
            label = "New: " .. tostring(shortName(player.displayName or player.name)),
            detail = "Not present in the previous recorded roster.",
            state = "selected",
            routeId = "memory.player",
            params = { playerName = player.name },
        })
    end
    for _, player in ipairs(compare.missingPlayers or {}) do
        table.insert(rows, {
            label = "Missing: " .. tostring(shortName(player.displayName or player.name)),
            detail = "Present last raid but absent from the current/latest roster.",
            state = "muted",
            routeId = "memory.player",
            params = { playerName = player.name },
        })
    end
    if #rows == 1 then
        table.insert(rows, routeRow("Roster is stable", "No new, missing, or tagged-player changes found against the previous snapshot.", "memory.intel", nil, "expanded"))
    end
    limit = limit or 80
    while #rows > limit do
        table.remove(rows)
    end
    return rows
end

function Addon:GetWhoNeedsThisRows(itemValue, limit)
    local itemId = itemIdFromValue(itemValue)
    if not itemId then
        return { routeRow("No item selected", "Paste an item link, type an item ID, or click a loot icon.", "tools.lootbrowser", nil, "muted") }
    end

    local intel = self.lootByItemId and self.lootByItemId[itemId] or nil
    local rows = {
        {
            itemId = itemId,
            itemName = intel and intel.name or ("Item " .. tostring(itemId)),
            itemLink = intel and intel.itemLink,
            quality = intel and intel.quality,
            icon = itemIconFor(itemId, intel and intel.itemLink or nil),
            label = intel and tostring(intel.name or itemId) or ("Item " .. tostring(itemId)),
            detail = "Who-needs-this view: wishlist owners, winners, equipped state, reliability, and officer notes.",
            state = intel and "selected" or "muted",
            routeId = "tools.lootdecision",
            params = { itemId = itemId },
        },
    }

    for _, source in ipairs(intel and intel.sources or {}) do
        local stats = self.GetRaidMemoryLootRngStats and self:GetRaidMemoryLootRngStats(itemId, source) or nil
        table.insert(rows, {
            label = "Source: " .. tostring(source.raidName or "Raid") .. " - " .. tostring(source.sourceName or source.statisticBossName or "Unknown"),
            detail = "Expected " .. tostring(source.dropRate and string.format("%.2f%%", tonumber(source.dropRate) or 0) or "unknown") .. " / your raids " .. tostring(stats and stats.actualRate and string.format("%.2f%%", stats.actualRate) or "no kills") .. " / drops " .. tostring(stats and stats.dropCount or 0) .. "/" .. tostring(stats and stats.killCount or 0),
            state = stats and stats.delta and stats.delta < -0.01 and "danger" or "expanded",
            routeId = source.encounterId and "boss.guide" or nil,
            params = source.encounterId and { encounterId = source.encounterId, section = "loot" } or nil,
        })
    end

    local winnersByPlayer = {}
    for _, winner in ipairs(self.GetRaidMemoryItemWinners and self:GetRaidMemoryItemWinners(itemId, 80) or {}) do
        winnersByPlayer[winner.playerKey or winner.playerName] = winner
    end

    local needs = {}
    for _, wish in ipairs(self.GetRaidMemoryItemWishlist and self:GetRaidMemoryItemWishlist(itemId, 80) or {}) do
        local profile = self.GetRaidMemoryPlayerProfile and self:GetRaidMemoryPlayerProfile(wish.playerName) or nil
        local reliability = self.GetRaidMemoryPlayerReliability and self:GetRaidMemoryPlayerReliability(wish.playerName) or { score = 0, label = "Unknown", state = "muted", reasons = {} }
        local equipped = playerHasItem(profile, itemId)
        local won = winnersByPlayer[wish.playerKey or wish.playerName]
        local note = self.GetOfficerNote and self:GetOfficerNote("player", wish.playerName) or nil
        local needScore = 40 + (tonumber(reliability.score) or 0) * 0.35
        if not won then
            needScore = needScore + 16
        end
        if not equipped then
            needScore = needScore + 16
        else
            needScore = needScore - 25
        end
        table.insert(needs, {
            itemId = itemId,
            itemName = wish.itemName or (intel and intel.name),
            itemLink = wish.itemLink or (intel and intel.itemLink),
            icon = itemIconFor(itemId, wish.itemLink or (intel and intel.itemLink)),
            label = tostring(shortName(wish.playerName)) .. " need score " .. tostring(math.floor(needScore + 0.5)),
            detail = tostring(wish.note and wish.note ~= "" and wish.note or "Wishlist") .. " / " .. tostring(reliability.label or "Unknown") .. " " .. tostring(reliability.score or 0) .. "/100 / " .. (won and "already won " or "not won ") .. "/ " .. (equipped and "equipped" or "not equipped") .. tostring(note and (" / officer: " .. note.note) or ""),
            state = equipped and "muted" or (won and "selected" or reliability.state or "expanded"),
            routeId = "memory.player",
            params = { playerName = wish.playerName },
            score = needScore,
        })
    end
    table.sort(needs, function(left, right)
        if left.score == right.score then
            return tostring(left.label) < tostring(right.label)
        end
        return left.score > right.score
    end)
    for _, row in ipairs(needs) do
        table.insert(rows, row)
    end

    local winners = self.GetRaidMemoryItemWinners and self:GetRaidMemoryItemWinners(itemId, 12) or {}
    for _, winner in ipairs(winners) do
        table.insert(rows, {
            label = "Winner history: " .. tostring(shortName(winner.playerName)),
            detail = formatDate(winner.timestamp) .. " / " .. tostring(winner.bossName or winner.raidName or "Unknown source") .. " / count " .. tostring(winner.count or 1),
            state = "expanded",
            routeId = "memory.player",
            params = { playerName = winner.playerName },
        })
    end
    if #needs == 0 then
        table.insert(rows, routeRow("No wishlist owners", "No tracked raider currently has this item on the wishlist. Check winners and item source before assigning loot.", "memory.wishlist", nil, "muted"))
    end
    limit = limit or 80
    while #rows > limit do
        table.remove(rows)
    end
    return rows
end

function Addon:GetDataConfidenceRows(kind, keyOrValue, limit)
    kind = tostring(kind or ""):lower()
    if kind == "" then
        if itemIdFromValue(keyOrValue) then
            kind = "item"
        elseif resolveEncounter(self, keyOrValue) then
            kind = "boss"
        else
            kind = "player"
        end
    end
    local rows = {}

    if kind == "boss" or kind == "encounter" then
        local encounter = resolveEncounter(self, keyOrValue)
        if not encounter then
            return { routeRow("No boss selected", "Open a boss guide, target a boss, or type a boss alias.", "raids.home", nil, "muted") }
        end
        local score = self.GetEncounterAuditScore and self:GetEncounterAuditScore(encounter) or { value = 0, notes = { "Audit unavailable." } }
        local confidence = self.GetEncounterConfidence and self:GetEncounterConfidence(encounter) or { label = "Unknown", detail = "" }
        local coverage = self.GetAssignmentCoverage and self:GetAssignmentCoverage(encounter) or nil
        local lootRows = self.GetEncounterLootRows and self:GetEncounterLootRows(encounter, 200) or {}
        local validation = self.GetContentValidation and self:GetContentValidation(encounter.id, "encounter") or nil
        local note = self.GetOfficerNote and self:GetOfficerNote("encounter", encounter.id) or nil
        table.insert(rows, { label = "Boss data confidence: " .. encounter.name, detail = "Audit " .. tostring(score.value or 0) .. "/100 / " .. joinText(score.notes, "No audit notes."), state = stateForScore(score.value), routeId = "tools.workbench", params = { encounterId = encounter.id } })
        table.insert(rows, { label = "Live signal", detail = tostring(confidence.label or "Unknown") .. " / " .. tostring(confidence.detail or ""), state = confidence.state or "muted", routeId = "boss.guide", params = { encounterId = encounter.id, section = "overview" } })
        table.insert(rows, { label = "Assignments", detail = coverage and (tostring(coverage.covered or 0) .. "/" .. tostring(coverage.total or 0) .. " covered") or "Coverage unavailable.", state = coverage and ((coverage.missing or 0) > 0 and "danger" or "expanded") or "muted", routeId = "tools.assignmentdiff", params = { encounterId = encounter.id } })
        table.insert(rows, { label = "Loot mapping", detail = tostring(#lootRows) .. " mapped item(s) for this boss.", state = #lootRows > 0 and "expanded" or "danger", routeId = "tools.lootbrowser", params = { raidId = encounter.raidId, encounterId = encounter.id } })
        table.insert(rows, { label = "Local validation", detail = validation and (tostring(validation.status or "unknown") .. tostring(validation.note and validation.note ~= "" and (" / " .. validation.note) or "")) or "No local raid validation saved.", state = validation and "selected" or "muted", routeId = "tools.validationmode", params = { encounterId = encounter.id } })
        table.insert(rows, { label = "Officer note", detail = note and tostring(note.note or "") or "No private boss note.", state = note and "selected" or "muted", routeId = "tools.officernotes", params = { kind = "encounter", key = encounter.id, encounterId = encounter.id } })
    elseif kind == "item" or kind == "loot" then
        local itemId = itemIdFromValue(keyOrValue)
        if not itemId then
            return { routeRow("No item selected", "Paste an item link or item ID to inspect item confidence.", "tools.lootbrowser", nil, "muted") }
        end
        local intel = self.lootByItemId and self.lootByItemId[itemId] or nil
        local winners = self.GetRaidMemoryItemWinners and self:GetRaidMemoryItemWinners(itemId, 80) or {}
        local wishes = self.GetRaidMemoryItemWishlist and self:GetRaidMemoryItemWishlist(itemId, 80) or {}
        table.insert(rows, { itemId = itemId, itemName = intel and intel.name, itemLink = intel and intel.itemLink, icon = itemIconFor(itemId, intel and intel.itemLink or nil), label = intel and tostring(intel.name or itemId) or ("Item " .. tostring(itemId)), detail = intel and ("Generated loot metadata with " .. tostring(#(intel.sources or {})) .. " source(s).") or "No generated loot metadata for this item.", state = intel and "selected" or "danger", routeId = "tools.lootdecision", params = { itemId = itemId } })
        for _, source in ipairs(intel and intel.sources or {}) do
            local stats = self.GetRaidMemoryLootRngStats and self:GetRaidMemoryLootRngStats(itemId, source) or nil
            table.insert(rows, { label = "Source confidence", detail = tostring(source.raidName or "Raid") .. " / " .. tostring(source.sourceName or source.statisticBossName or "Unknown") .. " / expected " .. tostring(source.dropRate and string.format("%.2f%%", tonumber(source.dropRate) or 0) or "unknown") .. " / actual " .. tostring(stats and stats.actualRate and string.format("%.2f%%", stats.actualRate) or "no kills"), state = stats and stats.killCount and stats.killCount > 0 and "expanded" or "muted", routeId = source.encounterId and "boss.guide" or nil, params = source.encounterId and { encounterId = source.encounterId, section = "loot" } or nil })
        end
        table.insert(rows, { label = "Raid evidence", detail = tostring(#winners) .. " unique winner(s) / " .. tostring(#wishes) .. " wishlist owner(s).", state = (#winners > 0 or #wishes > 0) and "expanded" or "muted", routeId = "tools.whoneeds", params = { itemId = itemId, itemValue = keyOrValue } })
    elseif kind == "player" then
        local playerName = Utils.Trim(keyOrValue or "")
        if playerName == "" then
            return { routeRow("No player selected", "Type a player name or target a raider first.", "memory.players", nil, "muted") }
        end
        local profile = self.GetRaidMemoryPlayerProfile and self:GetRaidMemoryPlayerProfile(playerName) or nil
        local reliability = self.GetRaidMemoryPlayerReliability and self:GetRaidMemoryPlayerReliability(playerName) or { score = 0, label = "Unknown", state = "muted", reasons = {} }
        local checks = self.GetRaidMemoryPlayerGearChecks and self:GetRaidMemoryPlayerGearChecks(playerName) or {}
        local note = self.GetOfficerNote and self:GetOfficerNote("player", playerName) or nil
        table.insert(rows, { label = "Player data confidence: " .. shortName(playerName), detail = profile and not profile.missing and "Raid Memory profile exists." or "No Raid Memory profile yet.", state = profile and not profile.missing and "expanded" or "danger", routeId = "memory.player", params = { playerName = playerName } })
        table.insert(rows, { label = "Reliability evidence", detail = tostring(reliability.label or "Unknown") .. " " .. tostring(reliability.score or 0) .. "/100 / " .. joinText(reliability.reasons, "No reasons."), state = reliability.state, routeId = "tools.coreraiders" })
        table.insert(rows, { label = "Gear evidence", detail = playerGearSummary(profile) .. " / missing enchants " .. tostring(#(checks.missingEnchantSlots or {})) .. " / won not equipped " .. tostring(#(checks.wonNotEquipped or {})), state = profile and profile.latestGear and "expanded" or "muted", routeId = "tools.gearaudit", params = { playerName = playerName } })
        table.insert(rows, { label = "Officer note", detail = note and tostring(note.note or "") or "No private player note.", state = note and "selected" or "muted", routeId = "tools.officernotes", params = { kind = "player", key = playerName, playerName = playerName } })
    else
        table.insert(rows, routeRow("Unknown confidence type", "Use boss, item, or player.", "tools.confidence", nil, "muted"))
    end

    limit = limit or 60
    while #rows > limit do
        table.remove(rows)
    end
    return rows
end

function Addon:GetRaidNightChecklistRows(encounterOrId)
    local encounter = resolveEncounter(self, encounterOrId)
    local rows = {}
    local raidId = encounter and encounter.raidId or selectedRaidId(self)
    local raid = raidId and self.raids and self.raids[raidId] or nil
    table.insert(rows, routeRow("Raid context", encounter and encounter.name or (raid and raid.name or "No supported raid detected"), encounter and "Boss-ready checklist is scoped to this encounter." or "Open a boss for assignment and mechanic-specific checks.", encounter and "boss.guide" or (raid and "raid.detail" or "raids.home"), encounter and { encounterId = encounter.id, section = "overview" } or (raid and { raidId = raidId } or nil), encounter and "selected" or "muted"))

    local readiness = self.GetRaidReadinessRows and self:GetRaidReadinessRows(encounter) or {}
    local readinessSummary = readiness[1]
    table.insert(rows, {
        label = "Readiness score",
        detail = readinessSummary and tostring(readinessSummary.detail or "") or "Readiness unavailable.",
        state = readinessSummary and readinessSummary.state or "muted",
        routeId = "tools.readiness",
        params = encounter and { encounterId = encounter.id } or nil,
    })

    local warnings = self.GetCurrentRaidWarningRows and self:GetCurrentRaidWarningRows(20) or {}
    table.insert(rows, routeRow("Player warnings", #warnings == 0 and "No toxic/avoid player warnings in current/latest roster." or tostring(#warnings) .. " warning player(s) need officer review.", "tools.risk", nil, #warnings > 0 and "danger" or "expanded"))

    local coverage = encounter and self.GetAssignmentCoverage and self:GetAssignmentCoverage(encounter) or nil
    table.insert(rows, routeRow("Assignments", coverage and (tostring(coverage.covered or 0) .. "/" .. tostring(coverage.total or 0) .. " assignment-gated mechanic(s) covered.") or "No encounter assignment coverage yet.", "tools.assignmentdiff", encounter and { encounterId = encounter.id } or nil, coverage and ((coverage.missing or 0) > 0 and "danger" or "expanded") or "muted"))

    local plan = self.profile and self.profile.raidNightPlan or nil
    table.insert(rows, routeRow("Raid plan", plan and plan.raidId and plan.raidId ~= "" and ("Plan set to " .. tostring((self.raids[plan.raidId] and self.raids[plan.raidId].name) or plan.raidId)) or "No raid-night plan selected.", "tools.raidplan", raidId and { raidId = raidId } or nil, plan and plan.raidId and plan.raidId ~= "" and "expanded" or "muted"))

    local cache = ensureMemory(self).itemCacheResolver
    if not cache or cache.displayPending == nil then
        cache = self.ResolveItemCacheNow and self:ResolveItemCacheNow(600) or nil
    end
    table.insert(rows, routeRow("Item tooltip cache", cache and ("Client tooltips pending " .. tostring(cache.pending or 0) .. " / display missing " .. tostring(cache.displayPending or 0) .. " / actionable " .. tostring(cache.pendingActionable or 0) .. ".") or "Cache resolver unavailable.", "tools.cache", nil, cache and ((cache.pendingActionable or 0) > 0 and "danger" or ((cache.displayPending or 0) > 0 and "selected" or "expanded")) or "muted"))

    local recorderOn = self.IsLiveRecorderEnabled and self:IsLiveRecorderEnabled()
    table.insert(rows, routeRow("Live recorder", recorderOn and "Recorder is on for progression data capture." or "Recorder is off; turn it on when progressing or validating data.", "tools.recorder", nil, recorderOn and "expanded" or "muted"))

    if encounter then
        local dataRows = self.GetDataConfidenceRows and self:GetDataConfidenceRows("boss", encounter.id, 1) or {}
        local dataRow = dataRows[1]
        table.insert(rows, {
            label = "Guide confidence",
            detail = dataRow and tostring(dataRow.detail or "") or "Guide confidence unavailable.",
            state = dataRow and dataRow.state or "muted",
            routeId = "tools.confidence",
            params = { kind = "boss", encounterId = encounter.id, key = encounter.id },
        })
    end

    table.insert(rows, routeRow("Pre-pull flow", "Open role, consumable, assignment, and guide checks before pulling.", "tools.prepull", encounter and { encounterId = encounter.id } or nil, "selected"))
    return rows
end

local function presetEncounterIds(addon, raidId, encounter)
    if encounter then
        return { encounter.id }
    end
    local ids = {}
    if raidId and addon.GetBossesForRaid then
        for _, boss in ipairs(addon:GetBossesForRaid(raidId)) do
            table.insert(ids, boss.id)
        end
    end
    return ids
end

function Addon:ExportPreset(kind, raidQuery, encounterOrId)
    kind = tostring(kind or "all"):lower()
    local raidId = selectedRaidId(self, raidQuery)
    local encounter = resolveEncounter(self, encounterOrId)
    local parts = {
        "TRCPRESET1",
        "kind=" .. encode(kind),
        "version=" .. encode(self.version or ""),
        "data=" .. encode(self.dataVersion or ""),
        "raid=" .. encode(raidId or ""),
        "encounter=" .. encode(encounter and encounter.id or ""),
        "exportedAt=" .. encode(tostring(now())),
    }
    local includeAll = kind == "all"

    if includeAll or kind == "plan" then
        local plan = self.profile and self.profile.raidNightPlan or {}
        table.insert(parts, "plan=" .. encodeFieldList({ plan.raidId or raidId or "", plan.note or "", table.concat(plan.encounterOrder or {}, "|") }))
    end

    if includeAll or kind == "assignments" or kind == "assignment" then
        local index = 1
        for _, encounterId in ipairs(presetEncounterIds(self, raidId, encounter)) do
            for playerName, assignment in pairs((self.charDB and self.charDB.rosterAssignments and self.charDB.rosterAssignments[encounterId]) or {}) do
                table.insert(parts, "assignment_" .. tostring(index) .. "=" .. encodeFieldList({
                    encounterId,
                    playerName,
                    assignment.encounterRole or "None",
                    assignment.position or "",
                    assignment.assignmentType or "",
                    assignment.customText or "",
                }))
                index = index + 1
            end
        end
    end

    if includeAll or kind == "validation" then
        local encounterFilter = {}
        for _, encounterId in ipairs(presetEncounterIds(self, raidId, encounter)) do
            encounterFilter[encounterId] = true
        end
        local validationIndex = 1
        for key, validation in pairs((self.charDB and self.charDB.contentValidation) or {}) do
            local encounterId, abilityId = tostring(key):match("^(.-):(.*)$")
            if encounterId and (not raidId or encounterFilter[encounterId] or (encounter and encounter.id == encounterId)) then
                table.insert(parts, "validation_" .. tostring(validationIndex) .. "=" .. encodeFieldList({
                    encounterId,
                    abilityId,
                    validation.status or "",
                    validation.note or "",
                }))
                validationIndex = validationIndex + 1
            end
        end
    end

    if includeAll or kind == "notes" then
        local noteIndex = 1
        for encounterId, note in pairs((self.charDB and self.charDB.customBossNotes) or {}) do
            if note and note ~= "" then
                table.insert(parts, "bossnote_" .. tostring(noteIndex) .. "=" .. encodeFieldList({ encounterId, note }))
                noteIndex = noteIndex + 1
            end
        end
        local notes = ensureOfficerNotes(self)
        for playerName, entry in pairs(notes.players or {}) do
            table.insert(parts, "officernote_" .. tostring(noteIndex) .. "=" .. encodeFieldList({ "player", playerName, entry.note or "" }))
            noteIndex = noteIndex + 1
        end
        for encounterId, entry in pairs(notes.encounters or {}) do
            table.insert(parts, "officernote_" .. tostring(noteIndex) .. "=" .. encodeFieldList({ "encounter", encounterId, entry.note or "" }))
            noteIndex = noteIndex + 1
        end
    end

    return table.concat(parts, ";")
end

function Addon:ImportPreset(importString)
    importString = Utils.Trim(importString or "")
    if importString:sub(1, 10) ~= "TRCPRESET1" then
        return false, "Import failed: preset must start with TRCPRESET1."
    end
    local imported = { plan = 0, assignments = 0, validation = 0, notes = 0 }
    for part in importString:gmatch("[^;]+") do
        local key, rawValue = part:match("^([^=]+)=(.*)$")
        if key == "plan" then
            local fields = decodeFieldList(rawValue)
            if fields[1] and fields[1] ~= "" then
                local ok = self:SetRaidNightPlan(fields[1], fields[2])
                if ok then
                    local plan = self.profile and self.profile.raidNightPlan or nil
                    if plan and fields[3] and fields[3] ~= "" then
                        plan.encounterOrder = {}
                        for encounterId in tostring(fields[3]):gmatch("[^|]+") do
                            table.insert(plan.encounterOrder, encounterId)
                        end
                    end
                    imported.plan = imported.plan + 1
                end
            end
        elseif key and key:find("^assignment_") then
            local fields = decodeFieldList(rawValue)
            if fields[1] and self.encounters[fields[1]] and fields[2] and fields[2] ~= "" then
                self:SetRosterAssignment(fields[1], fields[2], {
                    encounterRole = fields[3] ~= "" and fields[3] or "None",
                    position = fields[4] or "",
                    assignmentType = fields[5] ~= "" and fields[5] or nil,
                    customText = fields[6] or "",
                })
                imported.assignments = imported.assignments + 1
            end
        elseif key and key:find("^validation_") then
            local fields = decodeFieldList(rawValue)
            if fields[1] and self.encounters[fields[1]] and self.SetContentValidation then
                self:SetContentValidation(fields[1], fields[2] ~= "" and fields[2] or "encounter", fields[3] ~= "" and fields[3] or "needs_review", fields[4] or "")
                imported.validation = imported.validation + 1
            end
        elseif key and key:find("^bossnote_") then
            local fields = decodeFieldList(rawValue)
            if fields[1] and fields[1] ~= "" and fields[2] and fields[2] ~= "" then
                self:SetCustomBossNote(fields[1], fields[2])
                imported.notes = imported.notes + 1
            end
        elseif key and key:find("^officernote_") then
            local fields = decodeFieldList(rawValue)
            if fields[1] and fields[2] and fields[2] ~= "" then
                self:SetOfficerNote(fields[1], fields[2], fields[3] or "")
                imported.notes = imported.notes + 1
            end
        end
    end
    return true, "Imported preset: plan " .. tostring(imported.plan) .. ", assignments " .. tostring(imported.assignments) .. ", validation " .. tostring(imported.validation) .. ", notes " .. tostring(imported.notes) .. "."
end

function Addon:GetPresetExchangeRows(kind, raidQuery, encounterOrId)
    kind = tostring(kind or "all"):lower()
    local raidId = selectedRaidId(self, raidQuery)
    local encounter = resolveEncounter(self, encounterOrId)
    local export = self:ExportPreset(kind, raidId, encounter)
    local rows = {
        {
            label = "Preset: " .. kind,
            detail = "Portable import/export for plan, assignments, validation, and notes.",
            state = "selected",
        },
        {
            label = "Scope",
            detail = encounter and encounter.name or tostring((raidId and self.raids and self.raids[raidId] and self.raids[raidId].name) or "current addon data"),
            state = (raidId or encounter) and "expanded" or "muted",
        },
        {
            label = "Export size",
            detail = tostring(export and export:len() or 0) .. " characters.",
            state = export and export:len() > 20 and "expanded" or "muted",
        },
    }
    return rows
end

local function lastPullFor(addon, encounter)
    local history = addon.charDB and addon.charDB.pullHistory or {}
    for index = #history, 1, -1 do
        local pull = history[index]
        if pull and (not encounter or pull.encounterId == encounter.id) then
            return pull
        end
    end
    return nil
end

local function latestLootEntry(addon, itemValue)
    local itemId = itemIdFromValue(itemValue)
    local memory = ensureMemory(addon)
    for index = #(memory.lootOrder or {}), 1, -1 do
        local entry = memory.lootLog[memory.lootOrder[index]]
        if entry and (not itemId or tonumber(entry.itemId) == itemId) then
            return entry
        end
    end
    return nil
end

local function notificationRules(addon)
    addon.profile = addon.profile or {}
    addon.profile.notificationRules = addon.profile.notificationRules or {}
    local rules = addon.profile.notificationRules
    if rules.toxicPlayer == nil then rules.toxicPlayer = true end
    if rules.wishedItem == nil then rules.wishedItem = true end
    if rules.assignedMissing == nil then rules.assignedMissing = true end
    if rules.recorderOff == nil then rules.recorderOff = true end
    if rules.cachePending == nil then rules.cachePending = true end
    if rules.raidPlanMismatch == nil then rules.raidPlanMismatch = true end
    if rules.cooldownSeconds == nil then rules.cooldownSeconds = 90 end
    return rules
end

function Addon:NotifyRule(ruleId, message)
    local rules = notificationRules(self)
    if rules[ruleId] == false then
        return false
    end
    self.notificationLast = self.notificationLast or {}
    local current = currentTime()
    local cooldown = tonumber(rules.cooldownSeconds) or 90
    if self.notificationLast[ruleId] and current - self.notificationLast[ruleId] < cooldown then
        return false
    end
    self.notificationLast[ruleId] = current
    self:Print(message)
    return true
end

function Addon:SetNotificationRule(ruleId, enabled)
    local rules = notificationRules(self)
    if ruleId == "cooldownSeconds" then
        rules.cooldownSeconds = math.max(10, tonumber(enabled) or 90)
        return true, "Notification cooldown set to " .. tostring(rules.cooldownSeconds) .. " seconds."
    end
    if rules[ruleId] == nil then
        return false, "Unknown notification rule."
    end
    rules[ruleId] = enabled == true
    return true, tostring(ruleId) .. " notification " .. (rules[ruleId] and "enabled" or "disabled") .. "."
end

function Addon:GetNotificationRuleRows()
    local rules = notificationRules(self)
    return {
        { label = "Toxic or avoid player joined", detail = "Warn when current/latest roster contains locally tagged risk players.", ruleId = "toxicPlayer", state = rules.toxicPlayer and "danger" or "muted" },
        { label = "Wished item dropped", detail = "Warn when tracked loot has wishlist owners.", ruleId = "wishedItem", state = rules.wishedItem and "selected" or "muted" },
        { label = "Missing boss assignments", detail = "Warn when an active boss has uncovered assignment-gated mechanics.", ruleId = "assignedMissing", state = rules.assignedMissing and "danger" or "muted" },
        { label = "Recorder off", detail = "Warn during raid start when progression capture is off.", ruleId = "recorderOff", state = rules.recorderOff and "selected" or "muted" },
        { label = "Item cache pending", detail = "Warn only when loot/wishlist IDs still have no readable local or synced name.", ruleId = "cachePending", state = rules.cachePending and "selected" or "muted" },
        { label = "Raid plan mismatch", detail = "Warn when current instance differs from saved raid-night plan.", ruleId = "raidPlanMismatch", state = rules.raidPlanMismatch and "selected" or "muted" },
        { label = "Cooldown", detail = tostring(rules.cooldownSeconds or 90) .. " seconds between repeated notifications.", state = "expanded" },
    }
end

function Addon:EvaluateLootNotification(entry)
    if not entry or not entry.itemId then
        return false
    end
    local wishes = self.GetRaidMemoryItemWishlist and self:GetRaidMemoryItemWishlist(entry.itemId, 8) or {}
    if #wishes > 0 then
        local names = {}
        for _, wish in ipairs(wishes) do
            table.insert(names, shortName(wish.playerName))
        end
        return self:NotifyRule("wishedItem", "Wished item dropped: " .. tostring(entry.itemLink or entry.itemName or entry.itemId) .. " wanted by " .. table.concat(names, ", "))
    end
    return false
end

function Addon:EvaluateRaidNotifications(encounter)
    local warnings = self.GetCurrentRaidWarningRows and self:GetCurrentRaidWarningRows(4) or {}
    if #warnings > 0 then
        local names = {}
        for _, row in ipairs(warnings) do
            table.insert(names, tostring(shortName(row.displayName or row.playerName)) .. ":" .. tostring(row.tag or "tag"))
        end
        self:NotifyRule("toxicPlayer", "Raid warning players present: " .. table.concat(names, ", "))
    end
    if encounter and self.GetAssignmentCoverage then
        local coverage = self:GetAssignmentCoverage(encounter)
        if (coverage.missing or 0) > 0 then
            self:NotifyRule("assignedMissing", tostring(encounter.name) .. " has " .. tostring(coverage.missing) .. " missing assignment check(s).")
        end
    end
    local raidId = self.GetCurrentRaidId and self:GetCurrentRaidId() or nil
    local plan = self.profile and self.profile.raidNightPlan or nil
    if raidId and plan and plan.raidId and plan.raidId ~= "" and plan.raidId ~= raidId then
        self:NotifyRule("raidPlanMismatch", "Current raid differs from raid-night plan: current " .. tostring((self.raids[raidId] and self.raids[raidId].name) or raidId) .. ", plan " .. tostring((self.raids[plan.raidId] and self.raids[plan.raidId].name) or plan.raidId) .. ".")
    end
    if self.IsLiveRecorderEnabled and not self:IsLiveRecorderEnabled() then
        self:NotifyRule("recorderOff", "Live recorder is off. Turn it on for progression and validation capture.")
    end
    local cache = ensureMemory(self).itemCacheResolver
    if cache and (cache.pendingActionable or 0) > 0 then
        self:NotifyRule("cachePending", "Item cache has " .. tostring(cache.pendingActionable) .. " loot/wishlist id(s) without readable names. Open /coach cache or run /coach cache sync.")
    end
end

function Addon:RunRaidStartAutoScan(reason)
    if self:GetSetting("autoRaidStartScan") == false then
        return false, "Raid start auto-scan is disabled."
    end
    local raidId = self.GetCurrentRaidId and self:GetCurrentRaidId() or nil
    if not raidId or not (self.raids and self.raids[raidId]) then
        return false, "No supported raid detected for auto-scan."
    end
    local memory = ensureMemory(self)
    local stamp = now()
    if memory.autoScan.raidId == raidId and memory.autoScan.scannedAt and stamp - memory.autoScan.scannedAt < 60 then
        return false, "Raid start auto-scan was already run recently."
    end
    local roster = self.RecordRaidMemoryRoster and self:RecordRaidMemoryRoster("auto scan: " .. tostring(reason or "raid start")) or {}
    local cache = self.ResolveItemCacheNow and self:ResolveItemCacheNow(800) or nil
    memory.autoScan = {
        raidId = raidId,
        raidName = self.raids[raidId].name,
        scannedAt = stamp,
        playerCount = #(roster or {}),
        pendingCache = cache and cache.displayPending or nil,
        pendingTooltipCache = cache and cache.pending or nil,
        pendingActionableCache = cache and cache.pendingActionable or nil,
        reason = reason or "raid start",
    }
    self:EvaluateRaidNotifications(self.GetActiveEncounter and self:GetActiveEncounter() or nil)
    return true, "Auto-scanned " .. tostring(self.raids[raidId].name) .. ": " .. tostring(#(roster or {})) .. " player(s), display-missing cache " .. tostring(cache and cache.displayPending or 0) .. "."
end

function Addon:GetRaidStartAutoScanRows()
    local memory = ensureMemory(self)
    local scan = memory.autoScan or {}
    local raidId = self.GetCurrentRaidId and self:GetCurrentRaidId() or nil
    local raid = raidId and self.raids and self.raids[raidId] or nil
    return {
        routeRow("Auto-scan status", self:GetSetting("autoRaidStartScan") == false and "Disabled." or "Enabled when entering or changing into a supported raid instance.", "tools.autoscan", nil, self:GetSetting("autoRaidStartScan") == false and "muted" or "expanded"),
        routeRow("Current raid", raid and raid.name or "No supported raid detected.", raid and "raid.detail" or "raids.home", raid and { raidId = raidId } or nil, raid and "selected" or "muted"),
        routeRow("Last scan", scan.scannedAt and (tostring(scan.raidName or scan.raidId) .. " / " .. formatDate(scan.scannedAt) .. " / players " .. tostring(scan.playerCount or 0) .. " / display missing " .. tostring(scan.pendingCache or 0) .. " / actionable " .. tostring(scan.pendingActionableCache or 0)) or "No auto-scan recorded yet.", "tools.opsboard", raid and { raidId = raidId } or nil, scan.scannedAt and "expanded" or "muted"),
    }
end

function Addon:GetLiveOpsBoardRows(encounterOrId, raidQuery)
    local encounter = resolveEncounter(self, encounterOrId)
    local raidId = encounter and encounter.raidId or selectedRaidId(self, raidQuery)
    local raid = raidId and self.raids and self.raids[raidId] or nil
    local rows = {
        routeRow("Ops context", encounter and encounter.name or (raid and raid.name or "No active raid context"), encounter and "Boss-scoped board." or "Raid-scoped board.", encounter and "boss.guide" or (raid and "raid.detail" or "raids.home"), encounter and { encounterId = encounter.id, section = "overview" } or (raid and { raidId = raidId } or nil), encounter and "selected" or "expanded"),
    }
    for _, row in ipairs(self.GetRaidNightChecklistRows and self:GetRaidNightChecklistRows(encounter) or {}) do
        row.label = "Checklist: " .. tostring(row.label)
        table.insert(rows, row)
        if #rows >= 7 then
            break
        end
    end
    for _, row in ipairs(self.GetBetweenPullCommanderRows and self:GetBetweenPullCommanderRows(encounter) or {}) do
        if row.state == "danger" or row.state == "selected" then
            row.label = "Next pull: " .. tostring(row.label)
            table.insert(rows, row)
        end
        if #rows >= 10 then
            break
        end
    end
    for _, row in ipairs(self.GetCurrentRaidWarningRows and self:GetCurrentRaidWarningRows(4) or {}) do
        table.insert(rows, {
            label = "Roster warning: " .. tostring(shortName(row.displayName or row.playerName)),
            detail = tostring(row.tag or "tag") .. tostring(row.note and row.note ~= "" and (" / " .. row.note) or ""),
            state = row.state,
            routeId = "memory.player",
            params = { playerName = row.playerName },
        })
    end
    local latestLoot = latestLootEntry(self)
    if latestLoot then
        table.insert(rows, {
            itemId = latestLoot.itemId,
            itemLink = latestLoot.itemLink,
            itemName = latestLoot.itemName,
            label = "Latest loot: " .. tostring(latestLoot.itemName or latestLoot.itemLink or latestLoot.itemId),
            detail = tostring(latestLoot.playerName or "Unknown") .. " / " .. formatDate(latestLoot.timestamp),
            state = "expanded",
            routeId = "tools.lootsession",
            params = { itemId = latestLoot.itemId, itemValue = latestLoot.itemLink or latestLoot.itemId },
        })
    else
        table.insert(rows, routeRow("Latest loot", "No tracked loot in Raid Memory yet.", "memory.loot", nil, "muted"))
    end
    return rows
end

function Addon:GetAssignmentAccountabilityRows(encounterOrId, limit)
    local encounter = resolveEncounter(self, encounterOrId)
    if not encounter then
        return { routeRow("No boss selected", "Open a boss or target one to audit assignments against pull results.", "raids.home", nil, "muted") }
    end
    local rows = {}
    local assignments = self.charDB and self.charDB.rosterAssignments and self.charDB.rosterAssignments[encounter.id] or {}
    local pull = lastPullFor(self, encounter)
    table.insert(rows, {
        label = encounter.name .. " assignment accountability",
        detail = "Assignments " .. tostring(countMap(assignments)) .. " / last pull " .. tostring(pull and (pull.success and "kill" or "wipe") or "none"),
        state = pull and not pull.success and "danger" or "selected",
        routeId = "tools.assignments",
        params = { encounterId = encounter.id },
    })
    for playerName, assignment in pairs(assignments or {}) do
        local hits = 0
        local hitNames = {}
        for _, data in pairs((pull and pull.avoidable) or {}) do
            local count = data.players and (data.players[playerName] or data.players[shortName(playerName)]) or 0
            if count and count > 0 then
                hits = hits + count
                table.insert(hitNames, tostring(data.name) .. " x" .. tostring(count))
            end
        end
        local died = false
        for _, death in ipairs((pull and pull.deaths) or {}) do
            if shortName(death.name) == shortName(playerName) then
                died = true
                break
            end
        end
        table.insert(rows, {
            label = shortName(playerName) .. " -> " .. tostring(assignment.encounterRole or "Role"),
            detail = tostring(assignment.position or "No position") .. " / " .. tostring(assignment.customText or "No note") .. (hits > 0 and (" / hit by " .. table.concat(hitNames, ", ")) or " / no linked avoidable hits") .. (died and " / died" or ""),
            state = (hits > 0 or died) and "danger" or "expanded",
            routeId = "memory.player",
            params = { playerName = playerName },
        })
    end
    if countMap(assignments) == 0 then
        table.insert(rows, routeRow("No saved assignments", "Use Assignments or Autofill before relying on accountability.", "tools.autofill", { encounterId = encounter.id }, "muted"))
    end
    for abilityId, data in pairs((pull and pull.avoidable) or {}) do
        table.insert(rows, {
            label = "Unresolved pull signal: " .. tostring(data.name or abilityId),
            detail = tostring(data.count or 0) .. " avoidable hit(s). Assign or coach players if this repeats.",
            state = "danger",
            routeId = "tools.pullreplay",
            params = { encounterId = encounter.id },
        })
    end
    limit = limit or 80
    while #rows > limit do table.remove(rows) end
    return rows
end

function Addon:GetLootCouncilSessionRows(itemValue, limit)
    local entry = latestLootEntry(self, itemValue)
    local itemId = itemIdFromValue(itemValue) or (entry and entry.itemId)
    if not itemId then
        return { routeRow("No loot item selected", "Paste an item link/id or wait for the next tracked drop.", "memory.loot", nil, "muted") }
    end
    local intel = self.lootByItemId and self.lootByItemId[tonumber(itemId)] or nil
    local rows = {
        {
            itemId = itemId,
            itemName = intel and intel.name or (entry and entry.itemName),
            itemLink = (entry and entry.itemLink) or (intel and intel.itemLink),
            icon = itemIconFor(itemId, (entry and entry.itemLink) or (intel and intel.itemLink)),
            label = "Loot council: " .. tostring((entry and (entry.itemName or entry.itemLink)) or (intel and intel.name) or itemId),
            detail = entry and ("Dropped " .. formatDate(entry.timestamp) .. " / awarded to " .. tostring(entry.playerName or "unknown")) or "Manual item decision mode.",
            state = "selected",
            routeId = "tools.lootdecision",
            params = { itemId = itemId, itemValue = entry and entry.itemLink or itemId },
        },
    }
    for _, row in ipairs(self.GetWhoNeedsThisRows and self:GetWhoNeedsThisRows(itemId, 40) or {}) do
        if #rows >= (limit or 50) then break end
        table.insert(rows, row)
    end
    return rows
end

function Addon:SetStandbyPlayer(playerName, note)
    playerName = Utils.Trim(playerName or "")
    if playerName == "" then
        return false, "Choose a standby player."
    end
    local memory = ensureMemory(self)
    local key = shortName(playerName)
    memory.standby[key] = {
        playerName = playerName,
        note = Utils.Trim(note or ""),
        markedAt = now(),
    }
    removeListValue(memory.standbyOrder, key)
    table.insert(memory.standbyOrder, 1, key)
    capOrderedMap(memory.standby, memory.standbyOrder, 80)
    return true, shortName(playerName) .. " marked standby."
end

function Addon:ClearStandbyPlayer(playerName)
    local memory = ensureMemory(self)
    if not playerName or playerName == "" or playerName == "all" then
        memory.standby = {}
        memory.standbyOrder = {}
        return true, "Standby list cleared."
    end
    local key = shortName(playerName)
    memory.standby[key] = nil
    removeListValue(memory.standbyOrder, key)
    return true, shortName(playerName) .. " removed from standby."
end

function Addon:GetStandbyFairnessRows(limit)
    local memory = ensureMemory(self)
    local rows = {}
    for _, key in ipairs(memory.standbyOrder or {}) do
        local standby = memory.standby[key]
        if standby then
            local profile = self.GetRaidMemoryPlayerProfile and self:GetRaidMemoryPlayerProfile(standby.playerName) or nil
            local player = profile and profile.player or {}
            local reliability = self.GetRaidMemoryPlayerReliability and self:GetRaidMemoryPlayerReliability(standby.playerName) or { score = 0, label = "Unknown", state = "muted" }
            table.insert(rows, {
                label = shortName(standby.playerName) .. " standby",
                detail = tostring(standby.note ~= "" and standby.note or "No note") .. " / marked " .. formatDate(standby.markedAt) .. " / attended " .. tostring(profile and profile.attendedCount or 0) .. " / loot " .. tostring(player.lootCount or 0) .. " / reliability " .. tostring(reliability.score or 0),
                state = (player.lootCount or 0) == 0 and "selected" or reliability.state,
                routeId = "memory.player",
                params = { playerName = standby.playerName },
            })
        end
    end
    if #rows == 0 then
        table.insert(rows, routeRow("No standby players", "Mark benched but available players to keep fairness visible.", "tools.standby", nil, "muted"))
    end
    limit = limit or 80
    while #rows > limit do table.remove(rows) end
    return rows
end

function Addon:GetProgressionWeaknessRows(raidQuery, limit)
    local raidId = selectedRaidId(self, raidQuery)
    local rows = {}
    for _, row in ipairs(self.GetBossProgressionRows and self:GetBossProgressionRows(raidId, 80) or {}) do
        if row.state == "danger" or row.state == "selected" then
            row.label = "Boss weakness: " .. tostring(row.label)
            table.insert(rows, row)
        end
    end
    for _, row in ipairs(self.GetMechanicAccountabilityRows and self:GetMechanicAccountabilityRows(20) or {}) do
        if row.state == "danger" then
            row.label = "Mechanic weakness: " .. tostring(row.label)
            table.insert(rows, row)
        end
    end
    for _, encounter in ipairs(raidId and self:GetBossesForRaid(raidId) or {}) do
        local coverage = self.GetAssignmentCoverage and self:GetAssignmentCoverage(encounter) or nil
        if coverage and (coverage.missing or 0) > 0 then
            table.insert(rows, routeRow("Setup weakness: " .. encounter.name, tostring(coverage.missing) .. " missing assignment check(s).", "tools.assignmentdiff", { encounterId = encounter.id }, "danger"))
        end
    end
    for _, row in ipairs(self.GetDataQualityWorkbenchRows and self:GetDataQualityWorkbenchRows(40) or {}) do
        if row.state == "danger" then
            row.label = "Data weakness: " .. tostring(row.label)
            table.insert(rows, row)
        end
    end
    if #rows == 0 then
        table.insert(rows, routeRow("No progression weaknesses yet", "Pull history, assignments, and data QA are not showing major issues.", "tools.opsboard", nil, "expanded"))
    end
    limit = limit or 80
    while #rows > limit do table.remove(rows) end
    return rows
end

function Addon:GetRoleOnePagerRows(encounterOrId, role, limit)
    local encounter = resolveEncounter(self, encounterOrId)
    role = tostring(role or (self:GetSetting("mainRole") or "auto")):lower()
    if role == "auto" then
        local context = self.BuildPlayerContext and self:BuildPlayerContext(encounter) or {}
        role = context.mainRole or "ranged"
    end
    if not encounter then
        return { routeRow("No boss selected", "Open a boss or target one to build a role one-pager.", "raids.home", nil, "muted") }
    end
    local rows = {
        routeRow("Role one-pager: " .. encounter.name, "Role: " .. tostring(role), "boss.guide", { encounterId = encounter.id, section = "role" }, "selected"),
    }
    for _, line in ipairs((encounter.roleSummary and encounter.roleSummary[role]) or {}) do
        table.insert(rows, { label = "Role summary", detail = line, state = "expanded" })
    end
    for _, ability in ipairs(encounter.abilities or {}) do
        local text = ability.roleText and ability.roleText[role]
        if text then
            table.insert(rows, {
                label = ability.name,
                detail = tostring(text) .. " / timing " .. tostring(self.FormatSpellTiming and self:FormatSpellTiming(encounter, ability) or "unknown"),
                state = self:GetAlertPriority(ability.priority) >= 85 and "danger" or "selected",
                routeId = "boss.guide",
                params = { encounterId = encounter.id, section = "mechanics" },
            })
        end
    end
    for _, entry in ipairs(encounter.timeline or {}) do
        if not entry.role or entry.role == role then
            table.insert(rows, {
                label = "Timeline " .. tostring(entry.seconds or "?") .. "s",
                detail = tostring(entry.text or "Role timing"),
                state = "muted",
                routeId = "tools.timeline",
                params = { encounterId = encounter.id },
            })
        end
    end
    if #rows == 1 then
        table.insert(rows, routeRow("No role-specific text", "Use the normal boss guide and add boss data notes if this role needs more detail.", "tools.dataeditor", { encounterId = encounter.id }, "muted"))
    end
    limit = limit or 80
    while #rows > limit do table.remove(rows) end
    return rows
end

function Addon:GetWishlistCoverageRows(raidQuery, limit)
    local raidId = selectedRaidId(self, raidQuery)
    local rows = {}
    local bossDemand = {}
    for itemId, intel in pairs(self.lootByItemId or {}) do
        local wishes = self.GetRaidMemoryItemWishlist and self:GetRaidMemoryItemWishlist(itemId, 20) or {}
        if #wishes > 0 then
            for _, source in ipairs(intel.sources or {}) do
                if not raidId or source.raidId == raidId then
                    bossDemand[source.encounterId or source.sourceName or "unknown"] = (bossDemand[source.encounterId or source.sourceName or "unknown"] or 0) + #wishes
                    table.insert(rows, {
                        itemId = itemId,
                        itemName = intel.name,
                        itemLink = intel.itemLink,
                        icon = itemIconFor(itemId, intel.itemLink),
                        label = tostring(intel.name or itemId),
                        detail = tostring(source.raidName or "Raid") .. " / " .. tostring(source.sourceName or source.statisticBossName or "Unknown") .. " / wanted by " .. tostring(#wishes),
                        state = #wishes >= 3 and "danger" or "selected",
                        routeId = "tools.whoneeds",
                        params = { itemId = itemId },
                        wishCount = #wishes,
                    })
                    break
                end
            end
        end
    end
    table.sort(rows, function(left, right)
        if (left.wishCount or 0) == (right.wishCount or 0) then
            return tostring(left.label) < tostring(right.label)
        end
        return (left.wishCount or 0) > (right.wishCount or 0)
    end)
    if #rows == 0 then
        table.insert(rows, routeRow("No wishlist coverage", "Add wishlist entries to see which bosses are high-value for the group.", "memory.wishlist", nil, "muted"))
    end
    limit = limit or 100
    while #rows > limit do table.remove(rows) end
    return rows
end

function Addon:GetOfficerNoteSurfaceRows(limit)
    local rows = {}
    for _, row in ipairs(self.GetOfficerNoteRows and self:GetOfficerNoteRows(80) or {}) do
        table.insert(rows, row)
    end
    local encounter = resolveEncounter(self)
    if encounter and not (self.GetOfficerNote and self:GetOfficerNote("encounter", encounter.id)) then
        table.insert(rows, 1, routeRow("No note for current boss", encounter.name .. " has no private officer note yet.", "tools.officernotes", { kind = "encounter", key = encounter.id, encounterId = encounter.id }, "muted"))
    end
    local warnings = self.GetCurrentRaidWarningRows and self:GetCurrentRaidWarningRows(8) or {}
    for _, warning in ipairs(warnings) do
        local note = self.GetOfficerNote and self:GetOfficerNote("player", warning.playerName) or nil
        table.insert(rows, {
            label = "Tagged player note: " .. tostring(shortName(warning.displayName or warning.playerName)),
            detail = note and tostring(note.note or "") or "No officer note for this tagged player.",
            state = note and "selected" or "danger",
            routeId = "tools.officernotes",
            params = { kind = "player", key = warning.playerName, playerName = warning.playerName },
        })
    end
    limit = limit or 80
    while #rows > limit do table.remove(rows) end
    return rows
end

function Addon:GetEncounterQARows(raidQuery, encounterOrId, limit)
    local encounter = resolveEncounter(self, encounterOrId)
    local raidId = selectedRaidId(self, raidQuery)
    local rows = {}
    local function addEncounterQA(boss)
        local score = self.GetEncounterAuditScore and self:GetEncounterAuditScore(boss) or { value = 0, notes = { "No audit." } }
        local lootRows = self.GetEncounterLootRows and self:GetEncounterLootRows(boss, 80) or {}
        local stages = self.GetEncounterStages and self:GetEncounterStages(boss) or {}
        local rules = self.GetEncounterPhaseRules and self:GetEncounterPhaseRules(boss) or nil
        table.insert(rows, {
            label = boss.name .. " QA",
            detail = "Audit " .. tostring(score.value or 0) .. "/100 / loot " .. tostring(#lootRows) .. " / stages " .. tostring(#stages) .. (rules and " / phase rules yes" or " / phase rules no") .. " / " .. joinText(score.notes, ""),
            state = stateForScore(score.value),
            routeId = "boss.guide",
            params = { encounterId = boss.id, section = "overview" },
            score = score.value or 0,
        })
    end
    if encounter then
        addEncounterQA(encounter)
    else
        for _, boss in ipairs(raidId and self:GetBossesForRaid(raidId) or {}) do
            addEncounterQA(boss)
        end
    end
    table.sort(rows, function(left, right)
        if (left.score or 0) == (right.score or 0) then
            return tostring(left.label) < tostring(right.label)
        end
        return (left.score or 0) < (right.score or 0)
    end)
    if #rows == 0 then
        table.insert(rows, routeRow("No encounter QA scope", "Choose a raid or boss to inspect data quality.", "raids.home", nil, "muted"))
    end
    limit = limit or 100
    while #rows > limit do table.remove(rows) end
    return rows
end

function Addon:GetRaidRecapScorecardRows(sessionId, limit)
    local session = sessionId and self.GetRaidMemorySession and self:GetRaidMemorySession(sessionId) or nil
    session = session or (self.GetLastRaidMemorySession and self:GetLastRaidMemorySession() or nil)
    if not session then
        return { routeRow("No recorded raid", "Record a raid session to build a scorecard.", "memory.sessions", nil, "muted") }
    end
    local summary = self:GetRaidMemorySessionSummary(session)
    local rows = {
        {
            label = "Raid scorecard: " .. tostring(summary.instanceName or session.instanceName or "Recorded raid"),
            detail = "Clear " .. formatDuration(summary.clearDuration) .. " / bosses " .. tostring(summary.bossKills or 0) .. " / attempts " .. tostring(summary.attempts or 0) .. " / players " .. tostring(summary.playerCount or 0) .. " / loot " .. tostring(summary.lootCount or 0),
            state = "selected",
            routeId = "memory.session",
            params = { sessionId = session.id },
        },
    }
    for _, boss in ipairs(self:GetRaidMemorySessionBossRows(session)) do
        local hasWipes = (boss.wipes or 0) > 0
        local routeId = boss.encounterId and "boss.guide" or nil
        local routeParams = boss.encounterId and { encounterId = boss.encounterId, section = "overview" } or nil
        local routeText = ""
        if boss.latestKillPullId then
            routeId = "memory.pullreport"
            routeParams = { sessionId = session.id, encounterId = boss.encounterId, pullId = boss.latestKillPullId }
            routeText = " / click for kill report"
        elseif boss.latestWipePullId then
            routeId = "memory.wipereport"
            routeParams = { sessionId = session.id, encounterId = boss.encounterId, pullId = boss.latestWipePullId }
            routeText = " / click for wipe report"
        end
        table.insert(rows, {
            label = "Boss: " .. tostring(boss.encounterName),
            detail = "kills " .. tostring(boss.kills or 0) .. " / wipes " .. tostring(boss.wipes or 0) .. " / attempts " .. tostring(boss.attempts or 0) .. " / best " .. formatDuration(boss.bestKillDuration) .. routeText,
            state = hasWipes and "danger" or "expanded",
            routeId = routeId,
            params = routeParams,
        })
    end
    for _, player in ipairs(self:GetRaidMemorySessionNoLootPlayers(session, 12)) do
        table.insert(rows, {
            label = "No loot: " .. tostring(shortName(player.displayName or player.name)),
            detail = "Attended this raid without tracked loot.",
            state = "muted",
            routeId = "memory.player",
            params = { playerName = player.name },
        })
    end
    for _, loot in ipairs(self:GetRaidMemorySessionLootEntries(session, 12)) do
        table.insert(rows, {
            itemId = loot.itemId,
            itemLink = loot.itemLink,
            itemName = loot.itemName,
            label = "Loot: " .. tostring(loot.itemName or loot.itemLink or loot.itemId),
            detail = tostring(loot.playerName or "Unknown") .. " / " .. tostring(loot.bossName or loot.raidName or "Unknown source"),
            state = "expanded",
            routeId = "tools.lootdecision",
            params = { itemId = loot.itemId, itemValue = loot.itemLink or loot.itemId },
        })
    end
    limit = limit or 100
    while #rows > limit do table.remove(rows) end
    return rows
end

local raidCooldownsBySpellId = {
    [871] = { label = "Shield Wall", kind = "tank" },
    [12975] = { label = "Last Stand", kind = "tank" },
    [22812] = { label = "Barkskin", kind = "personal" },
    [10278] = { label = "Blessing of Protection", kind = "external" },
    [1044] = { label = "Blessing of Freedom", kind = "external" },
    [633] = { label = "Lay on Hands", kind = "external" },
    [29166] = { label = "Innervate", kind = "mana" },
    [20484] = { label = "Rebirth", kind = "battle res" },
    [20707] = { label = "Soulstone Resurrection", kind = "battle res" },
    [20748] = { label = "Rebirth", kind = "battle res" },
    [20752] = { label = "Rebirth", kind = "battle res" },
    [20755] = { label = "Rebirth", kind = "battle res" },
    [20756] = { label = "Rebirth", kind = "battle res" },
    [26994] = { label = "Rebirth", kind = "battle res" },
    [2825] = { label = "Bloodlust", kind = "raid dps" },
    [32182] = { label = "Heroism", kind = "raid dps" },
    [34477] = { label = "Misdirection", kind = "threat" },
    [16190] = { label = "Mana Tide Totem", kind = "mana" },
    [33206] = { label = "Pain Suppression", kind = "external" },
    [974] = { label = "Earth Shield", kind = "tank" },
    [10060] = { label = "Power Infusion", kind = "raid dps" },
    [31224] = { label = "Cloak of Shadows", kind = "personal" },
}

local raidCooldownNameHints = {
    ["bloodlust"] = { label = "Bloodlust", kind = "raid dps" },
    ["heroism"] = { label = "Heroism", kind = "raid dps" },
    ["shield wall"] = { label = "Shield Wall", kind = "tank" },
    ["last stand"] = { label = "Last Stand", kind = "tank" },
    ["innervate"] = { label = "Innervate", kind = "mana" },
    ["rebirth"] = { label = "Rebirth", kind = "battle res" },
    ["soulstone"] = { label = "Soulstone", kind = "battle res" },
    ["lay on hands"] = { label = "Lay on Hands", kind = "external" },
    ["blessing of protection"] = { label = "Blessing of Protection", kind = "external" },
    ["misdirection"] = { label = "Misdirection", kind = "threat" },
    ["mana tide"] = { label = "Mana Tide Totem", kind = "mana" },
    ["pain suppression"] = { label = "Pain Suppression", kind = "external" },
    ["power infusion"] = { label = "Power Infusion", kind = "raid dps" },
    ["cloak of shadows"] = { label = "Cloak of Shadows", kind = "personal" },
}

local buffChecks = {
    { key = "food", label = "Food", patterns = { "well fed", "food" } },
    { key = "flask", label = "Flask/Elixir", patterns = { "flask", "elixir" } },
    { key = "scroll", label = "Scroll", patterns = { "scroll" } },
    { key = "weapon", label = "Weapon imbue/oil", patterns = { "wizard oil", "mana oil", "sharpening", "weightstone", "windfury", "flametongue", "rockbiter", "frostbrand" } },
}

local trashGuideByRaid = {
    karazhan = {
        { label = "Stables and ballroom", detail = "Mark kill target, keep horses away from healers, and control loose servants before boss pulls." },
        { label = "Moroes guests", detail = "Assign shackles/traps before pull. Kill or control dangerous healers first." },
        { label = "Aran hallway", detail = "Interrupt casters, line-of-sight pulls when possible, and do not chain-pull into patrols." },
        { label = "Netherspite room", detail = "Clear patrols fully before portal positioning. Keep dragonkin faced away." },
    },
    gruuls_lair = {
        { label = "Maulgar packs", detail = "Pull back, sheep/fear/kite caster adds, and avoid charging too far into the room." },
        { label = "Gruul trash", detail = "Tank cleavers away from raid and keep ranged spread for knockback chains." },
    },
    magtheridons_lair = {
        { label = "Channeler room", detail = "Assign interrupts and banishes. Clear safely so cube teams are not interrupted by strays." },
    },
    serpentshrine_cavern = {
        { label = "Hydross bridge", detail = "Respect patrols, keep elementals controlled, and do not drag poison/frost packs across tanks." },
        { label = "Lurker platforms", detail = "Mark ranged adds, assign interrupts, and keep water movement clean between pulls." },
        { label = "Karathress hallway", detail = "Control priest/shaman casters first. Pull back to avoid extra murloc packs." },
        { label = "Vashj bridge", detail = "Clear striders/naga carefully and reset assignments before entering the platform." },
    },
    tempest_keep = {
        { label = "Al'ar room", detail = "Handle phoenix-style adds away from the raid and keep ranged from chaining extra packs." },
        { label = "Void Reaver wing", detail = "Interrupt/stop arcanists and pull sentries back from patrol paths." },
        { label = "Kael hallway", detail = "Sheep/banish dangerous casters, assign kill order, and reset before advisors." },
    },
    hyjal_summit = {
        { label = "Wave discipline", detail = "Call incoming wave number, kill casters first, and keep raid stacked only when safe." },
        { label = "Infernal waves", detail = "Assign pickup tanks and keep infernals away from healers and NPCs." },
        { label = "Abomination waves", detail = "Spread for disease/cleave and prioritize banshees or necromancers." },
    },
    black_temple = {
        { label = "Sewer and Naj'entus trash", detail = "Face cleaves away, interrupt healers, and avoid standing in poison/cloud effects." },
        { label = "Gorefiend hallway", detail = "Control constructs, keep ranged spread, and stop caster volleys quickly." },
        { label = "Mother shadow packs", detail = "Shadow resistance checks before pulls. Keep beams/cleaves away from stacked groups." },
        { label = "Council approach", detail = "Assign interrupts and purge/dispels before each pull. Do not overlap patrols." },
    },
    zulaman = {
        { label = "Timed chest route", detail = "Minimize loot/buff downtime, mount quickly, and call skips before the timer starts." },
        { label = "Eagle gauntlet", detail = "Keep moving, kill scouts, and do not leave healers behind." },
        { label = "Dragonhawk trash", detail = "Control flame casters and pull eggs/handlers only when tanks are ready." },
    },
    sunwell_plateau = {
        { label = "Kalecgos trash", detail = "Control casters, dispel aggressively, and keep patrols separated." },
        { label = "Brutallus corridor", detail = "Treat cleaves as boss-level damage. Pull back and stabilize between packs." },
        { label = "M'uru room", detail = "Assign interrupts, kill casters first, and keep void spawns away from the raid." },
    },
}

local function recordKey(prefix)
    return tostring(prefix or "row") .. ":" .. tostring(now()) .. ":" .. tostring(math.floor((GetTime and GetTime() or 0) * 1000))
end

local function classRole(classFile)
    if not classFile then
        return "unknown"
    end
    if classFile == "WARRIOR" then
        return "tank/melee"
    elseif classFile == "PALADIN" or classFile == "DRUID" then
        return "tank/healer"
    elseif classFile == "PRIEST" then
        return "healer/ranged"
    elseif classFile == "SHAMAN" then
        return "healer/support"
    elseif classFile == "ROGUE" then
        return "melee"
    end
    return "ranged"
end

local function tableCount(values)
    local count = 0
    for _ in pairs(values or {}) do
        count = count + 1
    end
    return count
end

local function latestRaidSession(addon)
    return addon.GetLastRaidMemorySession and addon:GetLastRaidMemorySession() or nil
end

local function scanUnitBuffNames(unit)
    local buffs = {}
    if not UnitBuff then
        return buffs, false
    end
    for index = 1, 40 do
        local ok, name = pcall(UnitBuff, unit, index)
        if not ok or not name then
            break
        end
        table.insert(buffs, tostring(name))
    end
    return buffs, true
end

local function hasBuffPattern(buffNames, patterns)
    for _, buffName in ipairs(buffNames or {}) do
        local normalized = tostring(buffName or ""):lower()
        for _, pattern in ipairs(patterns or {}) do
            if normalized:find(pattern, 1, true) then
                return true
            end
        end
    end
    return false
end

local function cooldownInfo(spellId, spellName)
    local byId = raidCooldownsBySpellId[tonumber(spellId or 0)]
    if byId then
        return byId
    end
    local normalized = tostring(spellName or ""):lower()
    for hint, info in pairs(raidCooldownNameHints) do
        if normalized:find(hint, 1, true) then
            return info
        end
    end
    return nil
end

local function pullEncounterName(addon, pull)
    local encounter = pull and pull.encounterId and addon.GetEncounter and addon:GetEncounter(pull.encounterId) or nil
    return encounter and encounter.name or tostring(pull and pull.encounterId or "Unknown")
end

local function bossProgressCounts(addon, encounter)
    local kills, wipes, attempts = 0, 0, 0
    for _, pull in ipairs((addon.charDB and addon.charDB.pullHistory) or {}) do
        if pull.encounterId == encounter.id then
            attempts = attempts + 1
            if pull.success then
                kills = kills + 1
            else
                wipes = wipes + 1
            end
        end
    end
    for _, session in ipairs(addon.GetRaidMemorySessions and addon:GetRaidMemorySessions(80) or {}) do
        local attempt = session.attempts and session.attempts[encounter.id]
        if attempt then
            attempts = math.max(attempts, attempts + (attempt.attempts or 0))
            wipes = math.max(wipes, wipes + (attempt.wipes or 0))
        end
        if session.kills and session.kills[encounter.id] then
            kills = math.max(kills, kills + (session.kills[encounter.id] or 0))
        end
    end
    return kills, wipes, attempts
end

local function buildStrategySignature(addon, raidId)
    local parts = {}
    local plan = addon.profile and addon.profile.raidNightPlan or nil
    table.insert(parts, "plan:" .. tostring(plan and plan.raidId or "") .. ":" .. tostring(plan and plan.note or ""))
    for _, encounter in ipairs(raidId and addon:GetBossesForRaid(raidId) or {}) do
        table.insert(parts, "boss:" .. encounter.id)
        table.insert(parts, "strategy:" .. tostring(addon.GetSelectedStrategy and addon:GetSelectedStrategy(encounter.id) or ""))
        table.insert(parts, "note:" .. tostring(addon.GetCustomBossNote and addon:GetCustomBossNote(encounter.id) or ""))
        table.insert(parts, "assignments:" .. tostring(tableCount(addon.charDB and addon.charDB.rosterAssignments and addon.charDB.rosterAssignments[encounter.id] or {})))
    end
    table.sort(parts)
    return table.concat(parts, "|")
end

local function parseSignupText(text)
    local rows = {}
    local classNames = { "warrior", "paladin", "hunter", "rogue", "priest", "shaman", "mage", "warlock", "druid" }
    text = tostring(text or "")
    text = text:gsub("[,;]", "\n")
    for line in text:gmatch("[^\n]+") do
        local trimmed = Utils.Trim(line)
        if trimmed ~= "" then
            local name = trimmed:match("^(%S+)") or trimmed
            local classFile
            local lower = trimmed:lower()
            for _, className in ipairs(classNames) do
                if lower:find(className, 1, true) then
                    classFile = className:upper()
                    break
                end
            end
            table.insert(rows, {
                name = name,
                displayName = shortName(name),
                classFile = classFile,
                raw = trimmed,
            })
        end
    end
    return rows
end

function Addon:StartReadyCheckMemory(initiator)
    local roster = currentRoster()
    local check = {
        key = recordKey("ready"),
        startedAt = now(),
        initiator = initiator,
        raidId = self.GetCurrentRaidId and self:GetCurrentRaidId() or nil,
        players = {},
        order = {},
    }
    for _, player in ipairs(roster) do
        local key = shortName(player.name)
        check.players[key] = {
            playerName = player.name,
            displayName = shortName(player.name),
            classFile = player.classFile,
            status = "pending",
        }
        table.insert(check.order, key)
    end
    self.currentReadyCheckMemory = check
    return check
end

function Addon:RecordReadyCheckConfirm(unit, isReady)
    local check = self.currentReadyCheckMemory or self:StartReadyCheckMemory()
    local playerName = unit and UnitName and UnitName(unit) or unit
    if not playerName or playerName == "" then
        playerName = tostring(unit or "Unknown")
    end
    local key = shortName(playerName)
    if not check.players[key] then
        check.players[key] = {
            playerName = playerName,
            displayName = shortName(playerName),
        }
        table.insert(check.order, key)
    end
    check.players[key].status = isReady and "ready" or "notReady"
    check.players[key].confirmedAt = now()
end

function Addon:FinishReadyCheckMemory()
    local check = self.currentReadyCheckMemory
    if not check then
        return false
    end
    check.finishedAt = now()
    check.ready = 0
    check.notReady = 0
    check.noResponse = 0
    for _, key in ipairs(check.order or {}) do
        local player = check.players[key]
        if player then
            if player.status == "ready" then
                check.ready = check.ready + 1
            elseif player.status == "notReady" then
                check.notReady = check.notReady + 1
            else
                player.status = "noResponse"
                check.noResponse = check.noResponse + 1
            end
        end
    end
    local memory = ensureMemory(self)
    memory.readyChecks.checks[check.key] = check
    table.insert(memory.readyChecks.order, 1, check.key)
    capOrderedMap(memory.readyChecks.checks, memory.readyChecks.order, 80)
    self.currentReadyCheckMemory = nil
    return true
end

function Addon:GetReadyCheckMemoryRows(limit)
    local memory = ensureMemory(self)
    local rows = {}
    local repeatIssues = {}
    for index, key in ipairs(memory.readyChecks.order or {}) do
        local check = memory.readyChecks.checks[key]
        if check then
            table.insert(rows, {
                label = "Ready check " .. formatDate(check.startedAt),
                detail = "Ready " .. tostring(check.ready or 0) .. " / not ready " .. tostring(check.notReady or 0) .. " / no response " .. tostring(check.noResponse or 0),
                state = ((check.notReady or 0) + (check.noResponse or 0)) > 0 and "danger" or "expanded",
            })
            for _, playerKey in ipairs(check.order or {}) do
                local player = check.players[playerKey]
                if player and player.status ~= "ready" then
                    local issue = repeatIssues[playerKey] or { playerName = player.playerName, count = 0, last = player.status }
                    issue.count = issue.count + 1
                    issue.last = player.status
                    repeatIssues[playerKey] = issue
                end
            end
            if index >= 8 then
                break
            end
        end
    end
    local issueRows = {}
    for _, issue in pairs(repeatIssues) do
        table.insert(issueRows, issue)
    end
    table.sort(issueRows, function(left, right)
        if left.count == right.count then
            return tostring(left.playerName) < tostring(right.playerName)
        end
        return left.count > right.count
    end)
    for _, issue in ipairs(issueRows) do
        table.insert(rows, 1, {
            label = "Ready issue: " .. shortName(issue.playerName),
            detail = tostring(issue.count) .. " recent failed/no-response ready check(s). Last: " .. tostring(issue.last),
            state = issue.count >= 2 and "danger" or "selected",
            routeId = "memory.player",
            params = { playerName = issue.playerName },
        })
    end
    if #rows == 0 then
        table.insert(rows, routeRow("No ready checks recorded", "Use normal WoW ready checks; the addon will remember failed/no-response players.", "tools.opsboard", nil, "muted"))
    end
    limit = limit or 80
    while #rows > limit do table.remove(rows) end
    return rows
end

function Addon:RecordBuffComplianceSnapshot(reason, encounterOrId)
    local encounter = resolveEncounter(self, encounterOrId)
    local roster = currentRoster()
    local snapshot = {
        key = recordKey("buffs"),
        reason = reason or "manual",
        timestamp = now(),
        encounterId = encounter and encounter.id or nil,
        raidId = encounter and encounter.raidId or (self.GetCurrentRaidId and self:GetCurrentRaidId() or nil),
        players = {},
        order = {},
        missing = 0,
        checked = 0,
        unknown = 0,
    }
    for _, player in ipairs(roster) do
        local buffNames, scanned = scanUnitBuffNames(player.unit)
        local missing = {}
        local present = {}
        for _, check in ipairs(buffChecks) do
            local has = scanned and hasBuffPattern(buffNames, check.patterns)
            present[check.key] = has == true
            if scanned and not has then
                table.insert(missing, check.label)
            end
        end
        snapshot.checked = snapshot.checked + 1
        if not scanned then
            snapshot.unknown = snapshot.unknown + 1
        elseif #missing > 0 then
            snapshot.missing = snapshot.missing + 1
        end
        local key = shortName(player.name)
        snapshot.players[key] = {
            playerName = player.name,
            displayName = shortName(player.name),
            classFile = player.classFile,
            missing = missing,
            present = present,
            scanned = scanned,
        }
        table.insert(snapshot.order, key)
    end
    local memory = ensureMemory(self)
    memory.buffSnapshots.snapshots[snapshot.key] = snapshot
    table.insert(memory.buffSnapshots.order, 1, snapshot.key)
    capOrderedMap(memory.buffSnapshots.snapshots, memory.buffSnapshots.order, 80)
    return true, "Buff snapshot saved: " .. tostring(snapshot.checked - snapshot.missing - snapshot.unknown) .. "/" .. tostring(snapshot.checked) .. " clean."
end

function Addon:GetBuffComplianceRows(limit)
    local memory = ensureMemory(self)
    local rows = {}
    local latestKey = memory.buffSnapshots.order and memory.buffSnapshots.order[1]
    local latest = latestKey and memory.buffSnapshots.snapshots[latestKey] or nil
    if latest then
        table.insert(rows, {
            label = "Latest buff snapshot",
            detail = formatDate(latest.timestamp) .. " / " .. tostring(latest.reason or "manual") .. " / missing " .. tostring(latest.missing or 0) .. " / unknown " .. tostring(latest.unknown or 0),
            state = (latest.missing or 0) > 0 and "danger" or ((latest.unknown or 0) > 0 and "selected" or "expanded"),
        })
        for _, key in ipairs(latest.order or {}) do
            local player = latest.players[key]
            if player then
                local missingText = player.scanned and (#(player.missing or {}) > 0 and table.concat(player.missing, ", ") or "All tracked buffs present") or "Buff scan unavailable for this unit."
                table.insert(rows, {
                    label = shortName(player.playerName),
                    detail = missingText,
                    state = not player.scanned and "muted" or (#(player.missing or {}) > 0 and "danger" or "expanded"),
                    routeId = "memory.player",
                    params = { playerName = player.playerName },
                })
            end
        end
    else
        table.insert(rows, routeRow("No buff snapshots", "Run Scan Now or pull a boss to record visible raid buff compliance.", "tools.buffhistory", nil, "muted"))
    end
    limit = limit or 80
    while #rows > limit do table.remove(rows) end
    return rows
end

function Addon:RecordRaidDamageWindowEvent(event)
    if not event or not event.destName then
        return
    end
    self.raidDamageWindow = self.raidDamageWindow or {}
    table.insert(self.raidDamageWindow, {
        time = currentTime(),
        timestamp = now(),
        sourceName = event.sourceName,
        destName = event.destName,
        spellId = event.spellId,
        spellName = event.spellName,
        amount = tonumber(event.amount) or 0,
        subevent = event.subevent,
    })
    while #self.raidDamageWindow > 120 do
        table.remove(self.raidDamageWindow, 1)
    end
end

function Addon:GetRecentDamageChainForPlayer(playerName, sinceTime, limit)
    local rows = {}
    local target = shortName(playerName)
    limit = limit or 8
    for index = #(self.raidDamageWindow or {}), 1, -1 do
        local event = self.raidDamageWindow[index]
        if event and shortName(event.destName) == target and (not sinceTime or (event.time or 0) >= sinceTime) then
            table.insert(rows, 1, event)
            if #rows >= limit then
                break
            end
        end
    end
    return rows
end

function Addon:GetDeathChainAnalyzerRows(playerName, limit)
    local rows = {}
    local target = playerName and playerName ~= "" and shortName(playerName) or nil
    for historyIndex = #((self.charDB and self.charDB.pullHistory) or {}), 1, -1 do
        local pull = self.charDB.pullHistory[historyIndex]
        for _, death in ipairs(pull.deaths or {}) do
            if not target or shortName(death.name) == target then
                table.insert(rows, {
                    label = "Death: " .. shortName(death.name),
                    detail = pullEncounterName(self, pull) .. " / " .. (pull.success and "kill" or "wipe") .. " / " .. formatDuration((death.time or pull.startedAt or 0) - (pull.startedAt or death.time or 0)) .. " into pull / " .. tostring(death.lastAlert and (death.lastAlert.text or death.lastAlert.reason) or "no linked alert"),
                    state = "danger",
                    routeId = "tools.pullreplay",
                    params = pull.encounterId and { encounterId = pull.encounterId } or nil,
                })
                for _, event in ipairs(death.damageWindow or {}) do
                    table.insert(rows, {
                        label = "  " .. tostring(event.spellName or event.spellId or "Damage"),
                        detail = tostring(event.amount or 0) .. " from " .. tostring(event.sourceName or "unknown") .. " before death.",
                        state = "selected",
                    })
                end
                if not death.damageWindow then
                    for _, data in pairs(pull.damageByAbility or {}) do
                        if data.players and data.players[death.name] then
                            table.insert(rows, {
                                label = "  Aggregate: " .. tostring(data.name or "Damage"),
                                detail = tostring(data.players[death.name] or 0) .. " hit(s), " .. tostring(data.amount or 0) .. " total in pull.",
                                state = "selected",
                            })
                        end
                    end
                end
            end
        end
        if limit and #rows >= limit then
            break
        end
    end
    if #rows == 0 then
        table.insert(rows, routeRow("No death chains", "Deaths from supported pulls will appear with the recent damage chain when combat log data is available.", "tools.pullreplay", nil, "muted"))
    end
    limit = limit or 80
    while #rows > limit do table.remove(rows) end
    return rows
end

function Addon:RecordCooldownUsage(timestamp, subevent, sourceName, destName, spellId, spellName)
    if subevent ~= "SPELL_CAST_SUCCESS" and subevent ~= "SPELL_RESURRECT" then
        return false
    end
    local info = cooldownInfo(spellId, spellName)
    if not info then
        return false
    end
    local encounter = self.GetActiveEncounter and self:GetActiveEncounter() or nil
    local memory = ensureMemory(self)
    local key = recordKey("cooldown")
    memory.cooldownLedger.events[key] = {
        key = key,
        timestamp = now(),
        combatTimestamp = timestamp,
        encounterId = encounter and encounter.id or nil,
        raidId = encounter and encounter.raidId or (self.GetCurrentRaidId and self:GetCurrentRaidId() or nil),
        sourceName = sourceName,
        targetName = destName,
        spellId = spellId,
        spellName = info.label or spellName,
        kind = info.kind,
    }
    table.insert(memory.cooldownLedger.order, 1, key)
    capOrderedMap(memory.cooldownLedger.events, memory.cooldownLedger.order, 250)
    return true
end

function Addon:SetCooldownPlan(encounterOrId, label, note)
    local encounter = resolveEncounter(self, encounterOrId)
    if not encounter then
        return false, "Choose a boss for the cooldown plan."
    end
    label = Utils.Trim(label or "")
    if label == "" then
        return false, "Enter a cooldown label."
    end
    local memory = ensureMemory(self)
    memory.cooldownLedger.plans[encounter.id] = memory.cooldownLedger.plans[encounter.id] or {}
    table.insert(memory.cooldownLedger.plans[encounter.id], 1, {
        label = label,
        note = Utils.Trim(note or ""),
        updatedAt = now(),
    })
    while #memory.cooldownLedger.plans[encounter.id] > 20 do
        table.remove(memory.cooldownLedger.plans[encounter.id])
    end
    return true, "Cooldown plan added for " .. encounter.name .. "."
end

function Addon:GetCooldownLedgerRows(encounterOrId, limit)
    local encounter = resolveEncounter(self, encounterOrId)
    local memory = ensureMemory(self)
    local rows = {}
    if encounter then
        for _, plan in ipairs(memory.cooldownLedger.plans[encounter.id] or {}) do
            table.insert(rows, {
                label = "Plan: " .. tostring(plan.label),
                detail = tostring(plan.note ~= "" and plan.note or "No note") .. " / updated " .. formatDate(plan.updatedAt),
                state = "selected",
            })
        end
    end
    for _, key in ipairs(memory.cooldownLedger.order or {}) do
        local event = memory.cooldownLedger.events[key]
        if event and (not encounter or event.encounterId == encounter.id) then
            table.insert(rows, {
                label = tostring(event.spellName or event.spellId),
                detail = tostring(shortName(event.sourceName)) .. (event.targetName and (" -> " .. shortName(event.targetName)) or "") .. " / " .. tostring(event.kind or "cooldown") .. " / " .. formatDate(event.timestamp),
                state = "expanded",
                routeId = event.sourceName and "memory.player" or nil,
                params = event.sourceName and { playerName = event.sourceName } or nil,
            })
        end
        if limit and #rows >= limit then
            break
        end
    end
    if #rows == 0 then
        table.insert(rows, routeRow("No cooldown ledger rows", "Planned and detected raid cooldowns will appear here after pulls.", "tools.cooldowns", encounter and { encounterId = encounter.id } or nil, "muted"))
    end
    limit = limit or 80
    while #rows > limit do table.remove(rows) end
    return rows
end

function Addon:GetTrashRouteRows(raidQuery, limit)
    local raidId = selectedRaidId(self, raidQuery)
    local rows = {}
    local raid = raidId and self.raids and self.raids[raidId] or nil
    table.insert(rows, routeRow("Trash route context", raid and raid.name or "Choose a supported raid.", raid and "Pack notes, route discipline, and wipe-point reminders." or "No raid selected.", raid and "raid.detail" or "raids.home", raid and { raidId = raidId } or nil, raid and "selected" or "muted"))
    for _, pack in ipairs((raidId and trashGuideByRaid[raidId]) or {}) do
        table.insert(rows, {
            label = pack.label,
            detail = pack.detail,
            state = "expanded",
        })
    end
    if #rows == 1 then
        table.insert(rows, routeRow("No custom trash notes", "Use boss notes and raid plans for this raid until a dedicated route is added.", "tools.raidplan", raidId and { raidId = raidId } or nil, "muted"))
    end
    limit = limit or 80
    while #rows > limit do table.remove(rows) end
    return rows
end

function Addon:RecordPullDisciplineEvent(kind, encounterOrId, success)
    local encounter = resolveEncounter(self, encounterOrId)
    local memory = ensureMemory(self)
    local latestKey = memory.pullDiscipline.order and memory.pullDiscipline.order[1]
    local latest = latestKey and memory.pullDiscipline.events[latestKey] or nil
    if kind == "pull_start" and latest and latest.kind == "pull_start" and latest.encounterId == (encounter and encounter.id or nil) and now() - (latest.timestamp or 0) <= 12 then
        return latest
    end
    local event = {
        key = recordKey("discipline"),
        kind = kind,
        timestamp = now(),
        encounterId = encounter and encounter.id or nil,
        encounterName = encounter and encounter.name or nil,
        raidId = encounter and encounter.raidId or (self.GetCurrentRaidId and self:GetCurrentRaidId() or nil),
        success = success == true,
    }
    if kind == "pull_start" and memory.pullDiscipline.lastPullEndedAt then
        event.gapSeconds = math.max(0, event.timestamp - memory.pullDiscipline.lastPullEndedAt)
    elseif kind == "pull_end" then
        memory.pullDiscipline.lastPullEndedAt = event.timestamp
    end
    memory.pullDiscipline.events[event.key] = event
    table.insert(memory.pullDiscipline.order, 1, event.key)
    capOrderedMap(memory.pullDiscipline.events, memory.pullDiscipline.order, 160)
    return event
end

function Addon:StartBreakTimer(note)
    local memory = ensureMemory(self)
    memory.pullDiscipline.activeBreak = {
        startedAt = now(),
        note = Utils.Trim(note or ""),
    }
    return true, "Break timer started."
end

function Addon:EndBreakTimer()
    local memory = ensureMemory(self)
    local active = memory.pullDiscipline.activeBreak
    if not active then
        return false, "No break timer is active."
    end
    local event = {
        key = recordKey("break"),
        kind = "break",
        timestamp = now(),
        startedAt = active.startedAt,
        duration = math.max(0, now() - (active.startedAt or now())),
        note = active.note,
        raidId = self.GetCurrentRaidId and self:GetCurrentRaidId() or nil,
    }
    memory.pullDiscipline.events[event.key] = event
    table.insert(memory.pullDiscipline.order, 1, event.key)
    memory.pullDiscipline.activeBreak = nil
    capOrderedMap(memory.pullDiscipline.events, memory.pullDiscipline.order, 160)
    return true, "Break ended after " .. formatDuration(event.duration) .. "."
end

function Addon:GetPullDisciplineRows(limit)
    local memory = ensureMemory(self)
    local rows = {}
    if memory.pullDiscipline.activeBreak then
        table.insert(rows, {
            label = "Break active",
            detail = formatDuration(now() - (memory.pullDiscipline.activeBreak.startedAt or now())) .. " elapsed / " .. tostring(memory.pullDiscipline.activeBreak.note or ""),
            state = "selected",
        })
    end
    local totalGap, gapCount = 0, 0
    for _, key in ipairs(memory.pullDiscipline.order or {}) do
        local event = memory.pullDiscipline.events[key]
        if event then
            if event.gapSeconds then
                totalGap = totalGap + event.gapSeconds
                gapCount = gapCount + 1
            end
            local label = event.kind == "pull_start" and "Pull started" or (event.kind == "pull_end" and "Pull ended" or "Break")
            local detail = formatDate(event.timestamp) .. " / " .. tostring(event.encounterName or event.raidId or "") .. (event.gapSeconds and (" / previous gap " .. formatDuration(event.gapSeconds)) or "") .. (event.duration and (" / duration " .. formatDuration(event.duration)) or "")
            table.insert(rows, {
                label = label,
                detail = detail,
                state = event.gapSeconds and event.gapSeconds > 180 and "danger" or "expanded",
                routeId = event.encounterId and "boss.guide" or nil,
                params = event.encounterId and { encounterId = event.encounterId, section = "overview" } or nil,
            })
        end
        if limit and #rows >= limit then
            break
        end
    end
    if gapCount > 0 then
        table.insert(rows, 1, {
            label = "Average pull gap",
            detail = formatDuration(totalGap / gapCount) .. " across " .. tostring(gapCount) .. " tracked between-pull gap(s).",
            state = (totalGap / gapCount) > 180 and "danger" or "selected",
        })
    end
    if #rows == 0 then
        table.insert(rows, routeRow("No pull discipline data", "Boss pull start/end and manual breaks will populate this screen.", "tools.opsboard", nil, "muted"))
    end
    limit = limit or 80
    while #rows > limit do table.remove(rows) end
    return rows
end

function Addon:ApproveStrategySnapshot(raidQuery, note)
    local raidId = selectedRaidId(self, raidQuery)
    if not raidId or not (self.raids and self.raids[raidId]) then
        return false, "Choose a raid before approving strategy."
    end
    local memory = ensureMemory(self)
    local key = recordKey("approval")
    local bossCount, assignmentCount = 0, 0
    for _, encounter in ipairs(self:GetBossesForRaid(raidId)) do
        bossCount = bossCount + 1
        assignmentCount = assignmentCount + tableCount(self.charDB and self.charDB.rosterAssignments and self.charDB.rosterAssignments[encounter.id] or {})
    end
    memory.strategyApprovals.approvals[key] = {
        key = key,
        raidId = raidId,
        raidName = self.raids[raidId].name,
        note = Utils.Trim(note or ""),
        approvedAt = now(),
        signature = buildStrategySignature(self, raidId),
        bossCount = bossCount,
        assignmentCount = assignmentCount,
    }
    table.insert(memory.strategyApprovals.order, 1, key)
    capOrderedMap(memory.strategyApprovals.approvals, memory.strategyApprovals.order, 40)
    return true, "Strategy approved for " .. self.raids[raidId].name .. "."
end

function Addon:GetStrategyApprovalRows(raidQuery, limit)
    local raidId = selectedRaidId(self, raidQuery)
    local memory = ensureMemory(self)
    local currentSignature = raidId and buildStrategySignature(self, raidId) or nil
    local rows = {}
    local latestForRaid
    for _, key in ipairs(memory.strategyApprovals.order or {}) do
        local approval = memory.strategyApprovals.approvals[key]
        if approval and (not raidId or approval.raidId == raidId) then
            latestForRaid = latestForRaid or approval
            table.insert(rows, {
                label = "Approved: " .. tostring(approval.raidName or approval.raidId),
                detail = formatDate(approval.approvedAt) .. " / bosses " .. tostring(approval.bossCount or 0) .. " / assignments " .. tostring(approval.assignmentCount or 0) .. " / " .. tostring(approval.note ~= "" and approval.note or "No note"),
                state = currentSignature and approval.signature == currentSignature and "expanded" or "selected",
            })
        end
    end
    if raidId then
        table.insert(rows, 1, {
            label = "Current strategy state",
            detail = latestForRaid and (latestForRaid.signature == currentSignature and "Approved/current." or "Changed since latest approval.") or "No approval snapshot for this raid.",
            state = latestForRaid and (latestForRaid.signature == currentSignature and "expanded" or "danger") or "muted",
        })
    end
    if #rows == 0 then
        table.insert(rows, routeRow("No strategy approvals", "Approve the current plan once assignments, boss notes, and route are final.", "tools.strategyapproval", raidId and { raidId = raidId } or nil, "muted"))
    end
    limit = limit or 60
    while #rows > limit do table.remove(rows) end
    return rows
end

function Addon:SaveSignupForecastText(text)
    local memory = ensureMemory(self)
    memory.signupForecast.text = tostring(text or "")
    memory.signupForecast.updatedAt = now()
    return true, "Signup forecast saved."
end

function Addon:GetSignupForecastRows(raidQuery, limit)
    local memory = ensureMemory(self)
    local raidId = selectedRaidId(self, raidQuery)
    local signups = parseSignupText(memory.signupForecast.text)
    if #signups == 0 then
        for _, player in ipairs(currentRoster()) do
            table.insert(signups, player)
        end
    end
    local rows = {}
    local classCounts, roleCounts = {}, {}
    for _, player in ipairs(signups) do
        local classFile = player.classFile or "UNKNOWN"
        classCounts[classFile] = (classCounts[classFile] or 0) + 1
        local role = classRole(classFile)
        roleCounts[role] = (roleCounts[role] or 0) + 1
    end
    local parts = {}
    for classFile, count in pairs(classCounts) do
        table.insert(parts, tostring(classFile) .. " x" .. tostring(count))
    end
    table.sort(parts)
    table.insert(rows, {
        label = "Signup forecast",
        detail = tostring(#signups) .. " player(s) / " .. (#parts > 0 and table.concat(parts, ", ") or "no class data") .. (memory.signupForecast.updatedAt and (" / updated " .. formatDate(memory.signupForecast.updatedAt)) or " / from current roster"),
        state = #signups >= 10 and "selected" or "danger",
    })
    local maxNeeds = { tanks = 0, healers = 0, interrupts = 0, dispels = 0 }
    for _, encounter in ipairs(raidId and self:GetBossesForRaid(raidId) or {}) do
        local needs = encounterRequirementCounts(self, encounter)
        maxNeeds.tanks = math.max(maxNeeds.tanks, needs.tanks or 0)
        maxNeeds.healers = math.max(maxNeeds.healers, needs.healers or 0)
        maxNeeds.interrupts = math.max(maxNeeds.interrupts, needs.interrupts or 0)
        maxNeeds.dispels = math.max(maxNeeds.dispels, needs.dispels or 0)
    end
    local tanks = (roleCounts["tank/melee"] or 0) + (roleCounts["tank/healer"] or 0)
    local healers = (roleCounts["healer/ranged"] or 0) + (roleCounts["healer/support"] or 0) + (roleCounts["tank/healer"] or 0)
    table.insert(rows, {
        label = "Role forecast",
        detail = "Potential tanks " .. tostring(tanks) .. "/" .. tostring(maxNeeds.tanks or 0) .. " / potential healers " .. tostring(healers) .. "/" .. tostring(maxNeeds.healers or 0),
        state = (tanks < (maxNeeds.tanks or 0) or healers < (maxNeeds.healers or 0)) and "danger" or "expanded",
    })
    for _, player in ipairs(signups) do
        local memoryPlayer = self.GetRaidMemoryPlayer and self:GetRaidMemoryPlayer(player.name) or nil
        table.insert(rows, {
            label = shortName(player.name),
            detail = tostring(player.classFile or "Unknown class") .. " / " .. classRole(player.classFile) .. (memoryPlayer and memoryPlayer.tag and (" / tag " .. memoryPlayer.tag) or ""),
            state = memoryPlayer and (memoryPlayer.tag == "toxic" or memoryPlayer.tag == "avoid") and "danger" or "muted",
            routeId = "memory.player",
            params = { playerName = player.name },
        })
    end
    limit = limit or 100
    while #rows > limit do table.remove(rows) end
    return rows
end

function Addon:GetPlayerImprovementTimelineRows(playerName, limit)
    playerName = Utils.Trim(playerName or "")
    if playerName == "" and UnitName then
        playerName = UnitName("player") or ""
    end
    local target = shortName(playerName)
    local rows = {}
    local profile = self.GetRaidMemoryPlayerProfile and self:GetRaidMemoryPlayerProfile(playerName) or nil
    if profile and profile.player then
        table.insert(rows, {
            label = shortName(profile.player.name or playerName) .. " profile trend",
            detail = "Attendance " .. tostring(profile.attendedCount or 0) .. " / loot " .. tostring(profile.player.lootCount or 0) .. " / rolls " .. tostring(profile.player.rollCount or 0),
            state = "selected",
            routeId = "memory.player",
            params = { playerName = playerName },
        })
    end
    local byBoss = {}
    for _, pull in ipairs((self.charDB and self.charDB.pullHistory) or {}) do
        local signal = byBoss[pull.encounterId or "unknown"] or { deaths = 0, avoidable = 0, pulls = 0, encounterId = pull.encounterId }
        signal.pulls = signal.pulls + 1
        for _, death in ipairs(pull.deaths or {}) do
            if shortName(death.name) == target then
                signal.deaths = signal.deaths + 1
            end
        end
        for _, data in pairs(pull.damageByAbility or {}) do
            for name, count in pairs(data.players or {}) do
                if shortName(name) == target then
                    signal.avoidable = signal.avoidable + (tonumber(count) or 0)
                end
            end
        end
        byBoss[pull.encounterId or "unknown"] = signal
    end
    for _, signal in pairs(byBoss) do
        local encounter = signal.encounterId and self:GetEncounter(signal.encounterId) or nil
        table.insert(rows, {
            label = tostring(encounter and encounter.name or signal.encounterId or "Unknown pull"),
            detail = tostring(signal.pulls) .. " pull(s) / deaths " .. tostring(signal.deaths) .. " / avoidable hits " .. tostring(signal.avoidable),
            state = signal.deaths > 1 and "danger" or (signal.avoidable > 0 and "selected" or "expanded"),
            routeId = signal.encounterId and "tools.pullreplay" or nil,
            params = signal.encounterId and { encounterId = signal.encounterId } or nil,
        })
    end
    if #rows == 0 then
        table.insert(rows, routeRow("No improvement timeline", "Recorded pulls and player profile data will populate this view.", "memory.players", nil, "muted"))
    end
    limit = limit or 80
    while #rows > limit do table.remove(rows) end
    return rows
end

function Addon:SetBossFarmStatus(encounterOrId, status, note)
    local encounter = resolveEncounter(self, encounterOrId)
    if not encounter then
        return false, "Choose a boss."
    end
    status = tostring(status or ""):lower()
    if status ~= "progression" and status ~= "unstable" and status ~= "farm" and status ~= "skip" and status ~= "clear" then
        return false, "Use progression, unstable, farm, skip, or clear."
    end
    local memory = ensureMemory(self)
    if status == "clear" then
        memory.bossFarmStatus[encounter.id] = nil
        return true, encounter.name .. " farm status cleared."
    end
    memory.bossFarmStatus[encounter.id] = {
        status = status,
        note = Utils.Trim(note or ""),
        updatedAt = now(),
    }
    return true, encounter.name .. " marked " .. status .. "."
end

function Addon:GetBossFarmStatusRows(raidQuery, limit)
    local raidId = selectedRaidId(self, raidQuery)
    local memory = ensureMemory(self)
    local rows = {}
    for _, encounter in ipairs(raidId and self:GetBossesForRaid(raidId) or {}) do
        local manual = memory.bossFarmStatus[encounter.id]
        local kills, wipes, attempts = bossProgressCounts(self, encounter)
        local inferred = kills >= 3 and wipes == 0 and "farm" or (kills > 0 and wipes > 0 and "unstable" or (wipes > 0 and "progression" or "unknown"))
        local status = manual and manual.status or inferred
        table.insert(rows, {
            label = encounter.name .. " - " .. status,
            detail = "Kills " .. tostring(kills) .. " / wipes " .. tostring(wipes) .. " / attempts " .. tostring(attempts) .. (manual and (" / note " .. tostring(manual.note or "")) or " / inferred"),
            state = status == "farm" and "expanded" or (status == "skip" and "muted" or (status == "unknown" and "muted" or "danger")),
            routeId = "boss.guide",
            params = { encounterId = encounter.id, section = "overview" },
        })
    end
    if #rows == 0 then
        table.insert(rows, routeRow("No raid selected", "Choose a raid to review boss farm status.", "raids.home", nil, "muted"))
    end
    limit = limit or 80
    while #rows > limit do table.remove(rows) end
    return rows
end

function Addon:GetLootEconomyRows(limit)
    local memory = ensureMemory(self)
    local rows = {}
    local totalLoot, playerCount = #(memory.lootOrder or {}), tableCount(memory.players)
    table.insert(rows, {
        label = "Loot economy",
        detail = tostring(totalLoot) .. " tracked item(s) across " .. tostring(playerCount) .. " player profile(s).",
        state = totalLoot > 0 and "selected" or "muted",
        routeId = "memory.council",
    })
    local playerRows = {}
    for key, player in pairs(memory.players or {}) do
        local profile = self.GetRaidMemoryPlayerProfile and self:GetRaidMemoryPlayerProfile(player.name or key) or nil
        local attendance = profile and profile.attendedCount or 0
        local lootCount = player.lootCount or 0
        local lootPerRaid = attendance > 0 and (lootCount / attendance) or lootCount
        table.insert(playerRows, {
            playerName = player.name or key,
            label = shortName(player.name or key),
            detail = "Attendance " .. tostring(attendance) .. " / loot " .. tostring(lootCount) .. " / loot per attended raid " .. string.format("%.2f", lootPerRaid),
            score = attendance - lootCount * 2,
            state = attendance >= 3 and lootCount == 0 and "danger" or (lootPerRaid > 1.5 and "selected" or "expanded"),
            routeId = "memory.player",
            params = { playerName = player.name or key },
        })
    end
    table.sort(playerRows, function(left, right)
        if left.score == right.score then
            return tostring(left.label) < tostring(right.label)
        end
        return left.score > right.score
    end)
    for _, row in ipairs(playerRows) do
        table.insert(rows, row)
        if limit and #rows >= limit then
            break
        end
    end
    limit = limit or 100
    while #rows > limit do table.remove(rows) end
    return rows
end

function Addon:GetBossQAChecklistRows(raidQuery, encounterOrId, limit)
    local encounter = resolveEncounter(self, encounterOrId)
    local raidId = selectedRaidId(self, raidQuery)
    local bosses = encounter and { encounter } or (raidId and self:GetBossesForRaid(raidId) or {})
    local rows = {}
    local function addCheck(label, ok, detail, boss)
        table.insert(rows, {
            label = boss.name .. ": " .. label,
            detail = detail,
            state = ok and "expanded" or "danger",
            routeId = ok and "boss.guide" or "tools.dataeditor",
            params = { encounterId = boss.id, section = "overview" },
        })
    end
    for _, boss in ipairs(bosses) do
        local abilities = boss.abilities or {}
        local missingSpellId, missingDamage, missingRoleText = 0, 0, 0
        for _, ability in ipairs(abilities) do
            if not ability.spellId and not ability.spellIds then
                missingSpellId = missingSpellId + 1
            end
            if not ability.damage and not ability.damageType and not ability.impact then
                missingDamage = missingDamage + 1
            end
            if not ability.roleText then
                missingRoleText = missingRoleText + 1
            end
        end
        local lootRows = self.GetEncounterLootRows and self:GetEncounterLootRows(boss, 80) or {}
        local stages = self.GetEncounterStages and self:GetEncounterStages(boss) or {}
        local validation = self.GetContentValidation and self:GetContentValidation(boss.id, "encounter") or nil
        addCheck("mechanics", #abilities > 0, tostring(#abilities) .. " ability row(s).", boss)
        addCheck("spell IDs", missingSpellId == 0, tostring(missingSpellId) .. " ability row(s) missing spell ID data.", boss)
        addCheck("role text", missingRoleText == 0, tostring(missingRoleText) .. " ability row(s) missing role-specific text.", boss)
        addCheck("damage/impact", missingDamage == 0, tostring(missingDamage) .. " ability row(s) missing damage or impact context.", boss)
        addCheck("phases", #stages > 0, tostring(#stages) .. " stage/phase row(s).", boss)
        addCheck("loot", #lootRows > 0, tostring(#lootRows) .. " mapped loot row(s).", boss)
        addCheck("validation", validation ~= nil, validation and ("Status " .. tostring(validation.status or "set")) or "No live validation note.", boss)
    end
    if #rows == 0 then
        table.insert(rows, routeRow("No QA scope", "Choose a raid or boss for the strict boss checklist.", "raids.home", nil, "muted"))
    end
    limit = limit or 140
    while #rows > limit do table.remove(rows) end
    return rows
end

local function addRowsWithPrefix(rows, sourceRows, prefix, maxRows)
    local added = 0
    for _, source in ipairs(sourceRows or {}) do
        table.insert(rows, {
            label = tostring(prefix or "") .. tostring(source.label or source.title or "Signal"),
            detail = source.detail,
            state = source.state,
            routeId = source.routeId,
            params = source.params,
            itemId = source.itemId,
            itemName = source.itemName,
            itemLink = source.itemLink,
            itemQuality = source.itemQuality,
        })
        added = added + 1
        if maxRows and added >= maxRows then
            break
        end
    end
end

local function rowTimestamp(row)
    return tonumber(row and (row.timestamp or row.startedAt or row.approvedAt or row.updatedAt or row.markedAt)) or 0
end

local function latestStoredSession(addon, sessionId)
    if sessionId and sessionId ~= "" and addon.GetRaidMemorySession then
        local session = addon:GetRaidMemorySession(sessionId)
        if session then
            return session
        end
    end
    return latestRaidSession(addon)
end

local function sessionPlayerMap(session)
    local values = {}
    for _, key in ipairs((session and session.playerOrder) or {}) do
        values[key] = true
    end
    return values
end

local function playerTrustScore(addon, playerName)
    local profile = addon.GetRaidMemoryPlayerProfile and addon:GetRaidMemoryPlayerProfile(playerName) or nil
    local player = profile and profile.player or nil
    local score = 70
    local reasons = {}
    if not player then
        return 35, { "no stored player profile" }, "muted", profile
    end
    if player.tag == "toxic" then
        score = score - 55
        table.insert(reasons, "toxic tag")
    elseif player.tag == "avoid" then
        score = score - 40
        table.insert(reasons, "avoid tag")
    elseif player.tag == "warn" then
        score = score - 20
        table.insert(reasons, "warning tag")
    elseif player.tag == "reliable" or player.tag == "good" then
        score = score + 15
        table.insert(reasons, tostring(player.tag) .. " tag")
    end
    if profile and profile.totalSessions and profile.totalSessions > 0 then
        if profile.attendanceRate and profile.attendanceRate < 50 then
            score = score - 18
            table.insert(reasons, "attendance below 50%")
        elseif profile.attendanceRate and profile.attendanceRate >= 85 then
            score = score + 10
            table.insert(reasons, "high attendance")
        end
        if profile.alwaysRaided then
            score = score + 5
            table.insert(reasons, "always raided with you")
        end
    end
    if player.roll100Average and player.roll100Average < 35 and (player.roll100Count or 0) >= 4 then
        score = score - 5
        table.insert(reasons, "low average loot roll")
    end

    local target = shortName(playerName)
    local readyIssues = 0
    local memory = ensureMemory(addon)
    for _, key in ipairs(memory.readyChecks.order or {}) do
        local check = memory.readyChecks.checks[key]
        local ready = check and check.players and check.players[target]
        if ready and ready.status ~= "ready" then
            readyIssues = readyIssues + 1
        end
        if readyIssues >= 3 then
            break
        end
    end
    if readyIssues > 0 then
        score = score - readyIssues * 6
        table.insert(reasons, tostring(readyIssues) .. " ready-check issue(s)")
    end

    local deaths, avoidable = 0, 0
    for _, pull in ipairs((addon.charDB and addon.charDB.pullHistory) or {}) do
        for _, death in ipairs(pull.deaths or {}) do
            if shortName(death.name) == target then
                deaths = deaths + 1
            end
        end
        for _, data in pairs(pull.damageByAbility or {}) do
            for name, count in pairs(data.players or {}) do
                if shortName(name) == target then
                    avoidable = avoidable + (tonumber(count) or 0)
                end
            end
        end
    end
    if deaths > 1 then
        score = score - math.min(18, deaths * 3)
        table.insert(reasons, tostring(deaths) .. " recorded death(s)")
    end
    if avoidable > 0 then
        score = score - math.min(18, avoidable * 2)
        table.insert(reasons, tostring(avoidable) .. " avoidable hit(s)")
    end
    score = math.max(0, math.min(100, math.floor(score + 0.5)))
    if #reasons == 0 then
        table.insert(reasons, "no negative signals")
    end
    local state = score < 45 and "danger" or (score < 70 and "selected" or "expanded")
    return score, reasons, state, profile
end

function Addon:GetUnifiedOfficerDashboardRows(raidQuery, encounterOrId, limit)
    local encounter = resolveEncounter(self, encounterOrId)
    local raidId = selectedRaidId(self, raidQuery)
    local raid = raidId and self.raids and self.raids[raidId] or nil
    local session = latestRaidSession(self)
    local rows = {
        {
            label = "Officer dashboard",
            detail = "Raid " .. tostring(raid and raid.name or "current") .. " / boss " .. tostring(encounter and encounter.name or "current") .. " / session " .. tostring(session and session.instanceName or "none"),
            state = (raid or encounter or session) and "selected" or "muted",
            routeId = "tools.navhub",
        },
    }
    addRowsWithPrefix(rows, self.GetSmartTodoRows and self:GetSmartTodoRows(raidId, encounter, 8) or {}, "TODO: ", 8)
    addRowsWithPrefix(rows, self.GetPendingLootDecisionRows and self:GetPendingLootDecisionRows(3) or {}, "Loot Queue: ", 3)
    addRowsWithPrefix(rows, self.GetCurrentRaidWarningRows and self:GetCurrentRaidWarningRows(5) or {}, "Warning: ", 5)
    addRowsWithPrefix(rows, self.GetRaidReadinessRows and self:GetRaidReadinessRows(encounter) or {}, "Readiness: ", 5)
    addRowsWithPrefix(rows, self.GetRaidCompletenessRows and self:GetRaidCompletenessRows(raidId, 5) or {}, "Data: ", 5)
    addRowsWithPrefix(rows, self.GetLootWishlistConflictRows and self:GetLootWishlistConflictRows(raidId, 5) or {}, "Loot: ", 5)
    addRowsWithPrefix(rows, self.GetPullDisciplineRows and self:GetPullDisciplineRows(4) or {}, "Pacing: ", 4)
    if #rows == 1 then
        table.insert(rows, routeRow("No officer signals yet", "Record raids, loot, ready checks, assignments, and boss pulls to populate this page.", "tools.navhub", nil, "muted"))
    end
    limit = limit or 80
    while #rows > limit do table.remove(rows) end
    return rows
end

function Addon:GetSmartTodoRows(raidQuery, encounterOrId, limit)
    local encounter = resolveEncounter(self, encounterOrId)
    local raidId = selectedRaidId(self, raidQuery)
    local rows = {}
    local function todo(label, detail, state, routeId, params, weight)
        table.insert(rows, {
            label = label,
            detail = detail,
            state = state,
            routeId = routeId,
            params = params,
            weight = weight or 0,
        })
    end
    if encounter then
        local coverage = self.GetAssignmentCoverage and self:GetAssignmentCoverage(encounter) or nil
        if coverage and (coverage.missing or 0) > 0 then
            todo("Fill " .. tostring(coverage.missing) .. " assignment gap(s)", encounter.name .. " has uncovered template mechanics.", "danger", "tools.assignmentdiff", { encounterId = encounter.id }, 95)
        end
        local readiness = self.GetRaidReadinessRows and self:GetRaidReadinessRows(encounter) or {}
        for _, row in ipairs(readiness) do
            if row.state == "danger" then
                todo(row.label, row.detail, "danger", row.routeId or "tools.readiness", row.params or { encounterId = encounter.id }, 90)
            end
        end
        local memory = ensureMemory(self)
        if #(memory.cooldownLedger.plans[encounter.id] or {}) == 0 then
            todo("Add cooldown plan", encounter.name .. " has no saved cooldown ledger plan.", "selected", "tools.cooldowns", { encounterId = encounter.id }, 76)
        end
        for _, qa in ipairs(self.GetBossQAChecklistRows and self:GetBossQAChecklistRows(raidId, encounter, 30) or {}) do
            if qa.state == "danger" then
                todo("Fix data: " .. tostring(qa.label), qa.detail, "danger", qa.routeId, qa.params, 74)
            end
        end
    else
        todo("Pick a boss context", "Open a boss or target a boss to get pull-specific TODOs.", "muted", "raids.home", nil, 30)
    end
    for _, row in ipairs(self.GetReadyCheckMemoryRows and self:GetReadyCheckMemoryRows(8) or {}) do
        if row.state == "danger" then
            todo(row.label, row.detail, "danger", row.routeId, row.params, 86)
        end
    end
    for _, row in ipairs(self.GetBuffComplianceRows and self:GetBuffComplianceRows(8) or {}) do
        if row.state == "danger" then
            todo(row.label, row.detail, "danger", row.routeId, row.params, 82)
        end
    end
    for _, row in ipairs(self.GetLootWishlistConflictRows and self:GetLootWishlistConflictRows(raidId, 8) or {}) do
        if row.state == "danger" then
            todo(row.label, row.detail, "danger", row.routeId, row.params, 70)
        end
    end
    local pendingLoot = self.GetPendingLootDecisionSummary and self:GetPendingLootDecisionSummary() or nil
    if pendingLoot and (pendingLoot.count or 0) > 0 then
        todo("Review queued loot", tostring(pendingLoot.count) .. " queued epic item(s), latest " .. tostring(pendingLoot.latestLabel or "loot award") .. ".", "selected", "tools.autolootdecision", nil, 78)
    end
    for _, row in ipairs(self.GetStrategyApprovalRows and self:GetStrategyApprovalRows(raidId, 3) or {}) do
        if row.state == "danger" then
            todo(row.label, row.detail, "danger", "tools.strategyapproval", raidId and { raidId = raidId } or nil, 88)
        end
    end
    if #rows == 0 then
        todo("No urgent TODOs", "No high-risk assignment, readiness, loot, pacing, or data signals are currently visible.", "expanded", "tools.officerdashboard", raidId and { raidId = raidId } or nil, 10)
    end
    table.sort(rows, function(left, right)
        if left.weight == right.weight then
            return tostring(left.label) < tostring(right.label)
        end
        return (left.weight or 0) > (right.weight or 0)
    end)
    limit = limit or 80
    while #rows > limit do table.remove(rows) end
    return rows
end

function Addon:GetRaidCompletenessRows(raidQuery, limit)
    local raidId = selectedRaidId(self, raidQuery)
    local rows = {}
    for _, raidKey in ipairs(raidId and { raidId } or (self.raidOrder or {})) do
        local raid = self.raids and self.raids[raidKey]
        local bosses = raidKey and self:GetBossesForRaid(raidKey) or {}
        local total, danger = 0, 0
        for _, boss in ipairs(bosses) do
            for _, check in ipairs(self.GetBossQAChecklistRows and self:GetBossQAChecklistRows(raidKey, boss, 20) or {}) do
                total = total + 1
                if check.state == "danger" then
                    danger = danger + 1
                end
            end
        end
        local approvalRows = self.GetStrategyApprovalRows and self:GetStrategyApprovalRows(raidKey, 1) or {}
        if #approvalRows > 0 then
            total = total + 1
            if approvalRows[1].state == "danger" or approvalRows[1].state == "muted" then
                danger = danger + 1
            end
        end
        local score = total > 0 and math.floor(((total - danger) / total) * 100 + 0.5) or 0
        table.insert(rows, {
            label = tostring(raid and raid.name or raidKey) .. " completeness " .. tostring(score) .. "/100",
            detail = tostring(#bosses) .. " boss(es) / " .. tostring(total - danger) .. "/" .. tostring(total) .. " checks passed / " .. tostring(danger) .. " action item(s).",
            state = score < 75 and "danger" or (score < 92 and "selected" or "expanded"),
            routeId = "tools.bossqachecklist",
            params = { raidId = raidKey },
            score = score,
        })
    end
    if #rows == 0 then
        table.insert(rows, routeRow("No raid completeness scope", "Choose a supported raid to score boss data, loot, strategy, and validation coverage.", "raids.home", nil, "muted"))
    end
    table.sort(rows, function(left, right)
        if left.score == right.score then
            return tostring(left.label) < tostring(right.label)
        end
        return (left.score or 0) < (right.score or 0)
    end)
    limit = limit or 80
    while #rows > limit do table.remove(rows) end
    return rows
end

function Addon:ExportOfficerPackV2(raidQuery)
    local raidId = selectedRaidId(self, raidQuery)
    if not raidId or not (self.raids and self.raids[raidId]) then
        return nil
    end
    local memory = ensureMemory(self)
    local parts = {
        "TRCOP2",
        "version=" .. encode(self.version or ""),
        "data=" .. encode(self.dataVersion or ""),
        "raid=" .. encode(raidId),
        "exportedAt=" .. encode(tostring(now())),
    }
    local v1 = self.ExportOfficerSyncPack and self:ExportOfficerSyncPack(raidId) or nil
    if v1 then
        table.insert(parts, "v1=" .. encode(v1))
    end
    local plan = self.profile and self.profile.raidNightPlan or nil
    if plan and plan.raidId == raidId then
        table.insert(parts, "plan=" .. encodeFieldList({ plan.raidId or "", plan.note or "" }))
    end
    if memory.signupForecast and memory.signupForecast.text and memory.signupForecast.text ~= "" then
        table.insert(parts, "signup=" .. encode(memory.signupForecast.text))
    end
    for encounterId, data in pairs(memory.bossFarmStatus or {}) do
        local encounter = self:GetEncounter(encounterId)
        if data and encounter and encounter.raidId == raidId then
            table.insert(parts, "farm_" .. tostring(encounterId) .. "=" .. encodeFieldList({ encounterId, data.status or "", data.note or "" }))
        end
    end
    for encounterId, plans in pairs((memory.cooldownLedger and memory.cooldownLedger.plans) or {}) do
        local encounter = self:GetEncounter(encounterId)
        if encounter and encounter.raidId == raidId then
            for index, planRow in ipairs(plans or {}) do
                table.insert(parts, "cooldown_" .. tostring(encounterId) .. "_" .. tostring(index) .. "=" .. encodeFieldList({ encounterId, planRow.label or "", planRow.note or "" }))
            end
        end
    end
    for _, key in ipairs((memory.strategyApprovals and memory.strategyApprovals.order) or {}) do
        local approval = memory.strategyApprovals.approvals[key]
        if approval and approval.raidId == raidId then
            table.insert(parts, "approval_" .. tostring(key) .. "=" .. encodeFieldList({
                approval.raidId or "",
                approval.raidName or "",
                approval.note or "",
                tostring(approval.approvedAt or ""),
                approval.signature or "",
                tostring(approval.bossCount or 0),
                tostring(approval.assignmentCount or 0),
            }))
        end
    end
    for _, key in ipairs((memory.officerAnnotations and memory.officerAnnotations.order) or {}) do
        local note = memory.officerAnnotations.notes[key]
        if note and note.note and note.note ~= "" then
            table.insert(parts, "annotation_" .. tostring(#parts) .. "=" .. encodeFieldList({ note.surface or "", note.key or "", note.note or "" }))
        end
    end
    return table.concat(parts, ";")
end

function Addon:ImportOfficerPackV2(importString)
    importString = Utils.Trim(importString or "")
    if importString:sub(1, 6) ~= "TRCOP2" then
        return false, "Import failed: officer pack v2 must start with TRCOP2."
    end
    local memory = ensureMemory(self)
    local imported = { v1 = 0, plan = 0, signup = 0, farm = 0, cooldown = 0, approval = 0, annotations = 0 }
    for part in importString:gmatch("[^;]+") do
        local key, rawValue = part:match("^([^=]+)=(.*)$")
        if key == "v1" and self.ImportOfficerSyncPack then
            local ok = self:ImportOfficerSyncPack(decode(rawValue))
            if ok then
                imported.v1 = imported.v1 + 1
            end
        elseif key == "plan" then
            local fields = decodeFieldList(rawValue)
            if fields[1] and fields[1] ~= "" then
                self:SetRaidNightPlan(fields[1], fields[2])
                imported.plan = imported.plan + 1
            end
        elseif key == "signup" and self.SaveSignupForecastText then
            self:SaveSignupForecastText(decode(rawValue))
            imported.signup = imported.signup + 1
        elseif key and key:find("^farm_") then
            local fields = decodeFieldList(rawValue)
            local encounter = fields[1] and self:GetEncounter(fields[1]) or nil
            if encounter and self.SetBossFarmStatus then
                self:SetBossFarmStatus(encounter, fields[2], fields[3])
                imported.farm = imported.farm + 1
            end
        elseif key and key:find("^cooldown_") then
            local fields = decodeFieldList(rawValue)
            local encounter = fields[1] and self:GetEncounter(fields[1]) or nil
            if encounter and fields[2] and fields[2] ~= "" and self.SetCooldownPlan then
                self:SetCooldownPlan(encounter, fields[2], fields[3])
                imported.cooldown = imported.cooldown + 1
            end
        elseif key and key:find("^approval_") then
            local fields = decodeFieldList(rawValue)
            if fields[1] and fields[1] ~= "" then
                local approvalKey = recordKey("approval_import")
                memory.strategyApprovals.approvals[approvalKey] = {
                    key = approvalKey,
                    raidId = fields[1],
                    raidName = fields[2],
                    note = fields[3],
                    approvedAt = tonumber(fields[4]) or now(),
                    signature = fields[5],
                    bossCount = tonumber(fields[6]) or 0,
                    assignmentCount = tonumber(fields[7]) or 0,
                }
                table.insert(memory.strategyApprovals.order, 1, approvalKey)
                imported.approval = imported.approval + 1
            end
        elseif key and key:find("^annotation_") then
            local fields = decodeFieldList(rawValue)
            if self.SetOfficerAnnotation and fields[1] and fields[2] then
                self:SetOfficerAnnotation(fields[1], fields[2], fields[3])
                imported.annotations = imported.annotations + 1
            end
        end
    end
    capOrderedMap(memory.strategyApprovals.approvals, memory.strategyApprovals.order, 40)
    local importKey = recordKey("packv2")
    memory.officerPackV2.imports[importKey] = {
        key = importKey,
        importedAt = now(),
        size = importString:len(),
        summary = imported,
    }
    table.insert(memory.officerPackV2.order, 1, importKey)
    capOrderedMap(memory.officerPackV2.imports, memory.officerPackV2.order, 20)
    local message = "Imported officer pack v2: v1 " .. tostring(imported.v1) .. ", plan " .. tostring(imported.plan) .. ", signup " .. tostring(imported.signup) .. ", farm " .. tostring(imported.farm) .. ", cooldowns " .. tostring(imported.cooldown) .. ", approvals " .. tostring(imported.approval) .. ", annotations " .. tostring(imported.annotations) .. "."
    if self.RecordOfficerChangelog then
        self:RecordOfficerChangelog("Officer Pack v2 import", message, "tools.officerpackv2", nil, "selected")
    end
    return true, message
end

function Addon:GetOfficerPackV2Rows(raidQuery)
    local raidId = selectedRaidId(self, raidQuery)
    local memory = ensureMemory(self)
    local export = self.ExportOfficerPackV2 and self:ExportOfficerPackV2(raidId) or nil
    local rows = {
        {
            label = "Officer Pack v2",
            detail = export and ("Export ready for " .. tostring((self.raids and self.raids[raidId] and self.raids[raidId].name) or raidId) .. " / " .. tostring(export:len()) .. " characters.") or "Choose a raid to export officer operations data.",
            state = export and "selected" or "muted",
        },
        {
            label = "Safe sharing scope",
            detail = "Includes raid plan, assignments, validation, boss edits, signup forecast, cooldown plans, farm status, approvals, and annotations. Private toxic tags stay local.",
            state = "expanded",
        },
    }
    for _, key in ipairs(memory.officerPackV2.order or {}) do
        local import = memory.officerPackV2.imports[key]
        if import then
            local summary = import.summary or {}
            table.insert(rows, {
                label = "Imported " .. formatDate(import.importedAt),
                detail = "Size " .. tostring(import.size or 0) .. " / v1 " .. tostring(summary.v1 or 0) .. " / cooldowns " .. tostring(summary.cooldown or 0) .. " / annotations " .. tostring(summary.annotations or 0),
                state = "expanded",
            })
        end
    end
    return rows
end

function Addon:GetPlayerTrustV2Rows(playerName, limit)
    playerName = Utils.Trim(playerName or "")
    if playerName == "" and UnitName then
        playerName = UnitName("player") or ""
    end
    local score, reasons, state, profile = playerTrustScore(self, playerName)
    local rows = {
        {
            label = shortName(playerName ~= "" and playerName or "Player") .. " trust " .. tostring(score) .. "/100",
            detail = table.concat(reasons or {}, ", "),
            state = state,
            routeId = playerName ~= "" and "memory.player" or nil,
            params = playerName ~= "" and { playerName = playerName } or nil,
        },
    }
    if profile and not profile.missing then
        table.insert(rows, {
            label = "Attendance",
            detail = tostring(profile.attendedCount or 0) .. "/" .. tostring(profile.totalSessions or 0) .. " raids / missed " .. tostring(profile.missedCount or 0) .. " / rate " .. formatPercent(profile.attendanceRate),
            state = (profile.attendanceRate or 0) >= 80 and "expanded" or "selected",
            routeId = "memory.attendance",
        })
        table.insert(rows, {
            label = "Loot and rolls",
            detail = tostring((profile.player and profile.player.lootCount) or 0) .. " loot / average roll " .. tostring((profile.player and profile.player.roll100Average and string.format("%.1f", profile.player.roll100Average)) or "unknown"),
            state = "selected",
            routeId = "tools.looteconomy",
        })
        table.insert(rows, {
            label = "Latest gear evidence",
            detail = profile.latestGear and ("Captured " .. formatDate(profile.latestGear.capturedAt) .. " / " .. tostring(#(profile.latestGear.items or {})) .. " item(s).") or "No latest known gear snapshot.",
            state = profile.latestGear and "expanded" or "muted",
            routeId = "tools.gearaudit",
            params = { playerName = playerName },
        })
    else
        table.insert(rows, routeRow("No player profile", "Scan or record a raid with this player before trust score v2 has evidence.", "memory.players", nil, "muted"))
    end
    limit = limit or 30
    while #rows > limit do table.remove(rows) end
    return rows
end

function Addon:GetRaidNightTimelineRows(sessionId, limit)
    local session = latestStoredSession(self, sessionId)
    local rows = {}
    local function add(label, detail, timestamp, state, routeId, params, item)
        local row = {
            label = label,
            detail = detail,
            timestamp = timestamp,
            state = state,
            routeId = routeId,
            params = params,
        }
        if item then
            row.itemId = item.itemId
            row.itemName = item.itemName
            row.itemLink = item.itemLink
            row.itemQuality = item.itemQuality
        end
        table.insert(rows, row)
    end
    if not session then
        add("No recorded raid", "Start or import a raid-memory session to build the raid-night timeline.", now(), "muted", "memory.sessions")
    else
        add("Entered instance", tostring(session.instanceName or "Recorded raid"), session.startedAt, "selected", "memory.session", { sessionId = session.id, section = "timeline" })
        if session.firstMobKillAt then
            add("First mob kill", tostring(session.firstMobKillName or "First tracked mob"), session.firstMobKillAt, "expanded", "memory.session", { sessionId = session.id, section = "timeline" })
        end
        local pullRows = self.GetRaidMemorySessionPullRows and self:GetRaidMemorySessionPullRows(session, 120) or {}
        if #pullRows > 0 then
            for _, pull in ipairs(pullRows) do
                local result = pull.success and "Kill" or "Wipe"
                add("Boss pull: " .. tostring(pull.encounterName or pull.encounterId), "Started " .. formatDate(pull.startedServerAt) .. " / duration " .. formatDuration(pull.duration) .. " / " .. result .. " / deaths " .. tostring(pull.deathCount or 0) .. " / click for report", pull.startedServerAt or pull.endedServerAt or session.startedAt, pull.success and "expanded" or "danger", "memory.pullreport", { sessionId = session.id, encounterId = pull.encounterId, pullId = pull.pullId })
            end
        else
            for _, boss in ipairs(self.GetRaidMemorySessionBossRows and self:GetRaidMemorySessionBossRows(session) or {}) do
                local hasWipes = (boss.wipes or 0) > 0
                local routeId = boss.encounterId and "boss.guide" or nil
                local routeParams = boss.encounterId and { encounterId = boss.encounterId } or nil
                local routeText = ""
                if boss.latestKillPullId then
                    routeId = "memory.pullreport"
                    routeParams = { sessionId = session.id, encounterId = boss.encounterId, pullId = boss.latestKillPullId }
                    routeText = " / click for kill report"
                elseif boss.latestWipePullId then
                    routeId = "memory.wipereport"
                    routeParams = { sessionId = session.id, encounterId = boss.encounterId, pullId = boss.latestWipePullId }
                    routeText = " / click for wipe report"
                end
                add("Boss: " .. tostring(boss.encounterName), "Kills " .. tostring(boss.kills or 0) .. " / wipes " .. tostring(boss.wipes or 0) .. " / attempts " .. tostring(boss.attempts or 0) .. " / avg " .. formatDuration((boss.attempts or 0) > 0 and ((boss.totalDuration or 0) / boss.attempts) or 0) .. routeText, boss.lastKilledAt or session.startedAt, hasWipes and "danger" or "expanded", routeId, routeParams)
            end
        end
        for _, loot in ipairs(self.GetRaidMemorySessionLootEntries and self:GetRaidMemorySessionLootEntries(session, 80) or {}) do
            add("Loot: " .. tostring(loot.itemName or loot.itemLink or loot.itemId), tostring(loot.playerName or "unknown") .. (loot.bossName and (" / " .. tostring(loot.bossName)) or ""), loot.timestamp, "selected", "tools.lootdecision", loot.itemId and { itemId = loot.itemId } or nil, {
                itemId = loot.itemId,
                itemName = loot.itemName,
                itemLink = loot.itemLink,
                itemQuality = loot.itemQuality,
            })
        end
        if session.endedAt then
            add("Raid ended", "Duration " .. formatDuration((session.endedAt or 0) - (session.startedAt or session.endedAt or 0)), session.endedAt, "expanded", "memory.session", { sessionId = session.id })
        end
    end
    local memory = ensureMemory(self)
    for _, key in ipairs(memory.pullDiscipline.order or {}) do
        local event = memory.pullDiscipline.events[key]
        if event and (not session or not session.raidId or not event.raidId or event.raidId == session.raidId) then
            add(event.kind == "break" and "Break" or "Pull discipline", tostring(event.encounterName or event.note or event.raidId or "") .. (event.gapSeconds and (" / gap " .. formatDuration(event.gapSeconds)) or ""), event.timestamp, event.gapSeconds and event.gapSeconds > 180 and "danger" or "expanded", "tools.pulldiscipline")
        end
    end
    table.sort(rows, function(left, right)
        return rowTimestamp(left) < rowTimestamp(right)
    end)
    limit = limit or 120
    while #rows > limit do table.remove(rows) end
    return rows
end

function Addon:GetRosterChurnRows(sessionId, limit)
    local latest = latestStoredSession(self, sessionId)
    local sessions = self.GetRaidMemorySessions and self:GetRaidMemorySessions(3) or {}
    local previous
    for _, session in ipairs(sessions) do
        if latest and session.id ~= latest.id then
            previous = session
            break
        end
    end
    local rows = {}
    if not latest then
        table.insert(rows, routeRow("No roster session", "Record a raid before roster churn can compare joins and misses.", "memory.sessions", nil, "muted"))
        return rows
    end
    local latestMap = sessionPlayerMap(latest)
    local previousMap = sessionPlayerMap(previous)
    local newCount, missingCount = 0, 0
    for key in pairs(latestMap) do
        if previous and not previousMap[key] then
            newCount = newCount + 1
        end
    end
    for key in pairs(previousMap) do
        if not latestMap[key] then
            missingCount = missingCount + 1
        end
    end
    table.insert(rows, {
        label = "Roster churn",
        detail = tostring(#(latest.playerOrder or {})) .. " latest player(s) / new " .. tostring(newCount) .. " / missing " .. tostring(missingCount) .. (previous and (" vs " .. tostring(previous.instanceName or "previous raid")) or " / no previous raid"),
        state = (newCount + missingCount) >= 5 and "danger" or "selected",
        routeId = "memory.session",
        params = { sessionId = latest.id },
    })
    local memory = ensureMemory(self)
    for key in pairs(latestMap) do
        if previous and not previousMap[key] then
            local player = memory.players[key] or (latest.players and latest.players[key])
            table.insert(rows, {
                label = "New: " .. shortName(player and (player.name or player.displayName) or key),
                detail = "Seen in latest raid but not in the previous recorded raid.",
                state = player and (player.tag == "toxic" or player.tag == "avoid") and "danger" or "expanded",
                routeId = "memory.player",
                params = { playerName = player and (player.name or key) or key },
            })
        end
    end
    for key in pairs(previousMap) do
        if not latestMap[key] then
            local player = memory.players[key] or (previous and previous.players and previous.players[key])
            table.insert(rows, {
                label = "Missing: " .. shortName(player and (player.name or player.displayName) or key),
                detail = "Was in previous recorded raid but not in latest raid.",
                state = "selected",
                routeId = "memory.player",
                params = { playerName = player and (player.name or key) or key },
            })
        end
    end
    for _, noLoot in ipairs(self.GetRaidMemorySessionNoLootPlayers and self:GetRaidMemorySessionNoLootPlayers(latest, 20) or {}) do
        table.insert(rows, {
            label = "No loot: " .. shortName(noLoot.displayName or noLoot.name),
            detail = "Player left latest recorded raid with no tracked item.",
            state = "muted",
            routeId = "memory.player",
            params = { playerName = noLoot.name },
        })
    end
    limit = limit or 80
    while #rows > limit do table.remove(rows) end
    return rows
end

function Addon:GetLootWishlistConflictRows(raidQuery, limit)
    local raidId = selectedRaidId(self, raidQuery)
    local memory = ensureMemory(self)
    local rows = {}
    for itemId, intel in pairs(self.lootByItemId or {}) do
        local inRaid = not raidId
        local bestSource
        for _, source in ipairs(intel.sources or {}) do
            if not raidId or source.raidId == raidId then
                inRaid = true
                bestSource = bestSource or source
            end
        end
        if inRaid then
            local wishes = self.GetRaidMemoryItemWishlist and self:GetRaidMemoryItemWishlist(itemId, 80) or {}
            local winners = {}
            for _, lootKey in ipairs(memory.lootOrder or {}) do
                local entry = memory.lootLog[lootKey]
                if entry and tonumber(entry.itemId) == tonumber(itemId) and entry.playerName then
                    winners[shortName(entry.playerName)] = true
                end
            end
            local winnerCount = tableCount(winners)
            if #wishes >= 2 or winnerCount > 0 then
                local wishNames = {}
                for index, wish in ipairs(wishes) do
                    if index <= 6 then
                        table.insert(wishNames, shortName(wish.playerName))
                    end
                end
                local detail = "Wanted by " .. tostring(#wishes) .. (#wishNames > 0 and (" (" .. table.concat(wishNames, ", ") .. ")") or "") .. " / previous winners " .. tostring(winnerCount)
                if bestSource and bestSource.dropRate then
                    detail = detail .. " / source " .. tostring(bestSource.sourceName or bestSource.statisticBossName or bestSource.encounterId) .. " " .. formatPercent(bestSource.dropRate)
                end
                table.insert(rows, {
                    label = tostring(intel.name or itemId),
                    detail = detail,
                    state = #wishes >= 4 and "danger" or (#wishes >= 2 and "selected" or "expanded"),
                    routeId = "tools.whoneeds",
                    params = { itemId = itemId },
                    itemId = itemId,
                    itemName = intel.name,
                    itemQuality = intel.quality,
                    weight = #wishes * 10 + winnerCount * 4,
                })
            end
        end
    end
    if #rows == 0 then
        table.insert(rows, routeRow("No wishlist conflicts", "Add wishlist entries or record raid loot to surface contested items.", "memory.wishlist", nil, "muted"))
    end
    table.sort(rows, function(left, right)
        if left.weight == right.weight then
            return tostring(left.label) < tostring(right.label)
        end
        return (left.weight or 0) > (right.weight or 0)
    end)
    limit = limit or 80
    while #rows > limit do table.remove(rows) end
    return rows
end

function Addon:GetAutoRaidRecapRows(sessionId, limit)
    local session = latestStoredSession(self, sessionId)
    local rows = {}
    if not session then
        table.insert(rows, routeRow("No raid recap", "Record a raid session before auto recap can summarize it.", "memory.sessions", nil, "muted"))
        return rows
    end
    addRowsWithPrefix(rows, self.GetRaidRecapScorecardRows and self:GetRaidRecapScorecardRows(session.id, 20) or {}, "", 20)
    addRowsWithPrefix(rows, self.GetPullDisciplineRows and self:GetPullDisciplineRows(5) or {}, "Pacing: ", 5)
    addRowsWithPrefix(rows, self.GetLootEconomyRows and self:GetLootEconomyRows(8) or {}, "Loot: ", 8)
    addRowsWithPrefix(rows, self.GetSmartTodoRows and self:GetSmartTodoRows(session.raidId, nil, 8) or {}, "Next week: ", 8)
    limit = limit or 80
    while #rows > limit do table.remove(rows) end
    return rows
end

function Addon:GetEncounterConfidenceGateRows(encounterOrId, limit)
    local encounter = resolveEncounter(self, encounterOrId)
    local rows = {}
    if not encounter then
        table.insert(rows, routeRow("No boss selected", "Select a boss to calculate the pull confidence gate.", "raids.home", nil, "muted"))
        return rows
    end
    local holds, reviews = 0, 0
    local checks = {}
    local function gate(label, ok, detail, routeId, params, reviewOnly)
        if ok then
            table.insert(checks, { label = label, detail = detail, state = "expanded", routeId = routeId, params = params })
        else
            if reviewOnly then
                reviews = reviews + 1
            else
                holds = holds + 1
            end
            table.insert(checks, { label = label, detail = detail, state = reviewOnly and "selected" or "danger", routeId = routeId, params = params })
        end
    end
    local coverage = self.GetAssignmentCoverage and self:GetAssignmentCoverage(encounter) or nil
    gate("Assignments", not coverage or (coverage.missing or 0) == 0, coverage and (tostring(coverage.covered or 0) .. " covered / " .. tostring(coverage.missing or 0) .. " missing.") or "No assignment template coverage needed.", "tools.assignmentdiff", { encounterId = encounter.id })
    local qaDanger = 0
    for _, row in ipairs(self.GetBossQAChecklistRows and self:GetBossQAChecklistRows(encounter.raidId, encounter, 40) or {}) do
        if row.state == "danger" then
            qaDanger = qaDanger + 1
        end
    end
    gate("Boss data", qaDanger == 0, tostring(qaDanger) .. " strict QA issue(s).", "tools.bossqachecklist", { encounterId = encounter.id, raidId = encounter.raidId }, true)
    local memory = ensureMemory(self)
    gate("Cooldown plan", #(memory.cooldownLedger.plans[encounter.id] or {}) > 0, tostring(#(memory.cooldownLedger.plans[encounter.id] or {})) .. " cooldown plan row(s).", "tools.cooldowns", { encounterId = encounter.id }, true)
    local readinessDanger = 0
    for _, row in ipairs(self.GetRaidReadinessRows and self:GetRaidReadinessRows(encounter) or {}) do
        if row.state == "danger" then
            readinessDanger = readinessDanger + 1
        end
    end
    gate("Readiness", readinessDanger == 0, tostring(readinessDanger) .. " readiness danger row(s).", "tools.readiness", { encounterId = encounter.id })
    local status = memory.bossFarmStatus[encounter.id]
    gate("Farm status", status ~= nil, status and ("Marked " .. tostring(status.status)) or "No manual farm/progression status.", "tools.farmstatus", { encounterId = encounter.id, raidId = encounter.raidId }, true)
    local label = holds > 0 and "HOLD PULL" or (reviews > 0 and "REVIEW BEFORE PULL" or "PULL READY")
    table.insert(rows, {
        label = label,
        detail = tostring(holds) .. " hold blocker(s) / " .. tostring(reviews) .. " review item(s) for " .. tostring(encounter.name) .. ".",
        state = holds > 0 and "danger" or (reviews > 0 and "selected" or "expanded"),
        routeId = "tools.officerdashboard",
        params = { encounterId = encounter.id, raidId = encounter.raidId },
    })
    for _, row in ipairs(checks) do
        table.insert(rows, row)
    end
    limit = limit or 40
    while #rows > limit do table.remove(rows) end
    return rows
end

function Addon:SetOfficerAnnotation(surface, key, note)
    surface = Utils.Trim(surface or "")
    key = Utils.Trim(key or "")
    note = Utils.Trim(note or "")
    if surface == "" or key == "" then
        return false, "Use a surface and key for the annotation."
    end
    local memory = ensureMemory(self)
    local annotationKey = surface .. ":" .. key
    removeListValue(memory.officerAnnotations.order, annotationKey)
    if note == "" then
        memory.officerAnnotations.notes[annotationKey] = nil
        if self.RecordOfficerChangelog then
            self:RecordOfficerChangelog("Annotation cleared", surface .. ":" .. key, "tools.annotations", { surface = surface, key = key }, "muted")
        end
        return true, "Officer annotation cleared."
    end
    memory.officerAnnotations.notes[annotationKey] = {
        surface = surface,
        key = key,
        note = note,
        updatedAt = now(),
    }
    table.insert(memory.officerAnnotations.order, 1, annotationKey)
    capOrderedMap(memory.officerAnnotations.notes, memory.officerAnnotations.order, 120)
    if self.RecordOfficerChangelog then
        self:RecordOfficerChangelog("Annotation saved", surface .. ":" .. key .. " / " .. tostring(note:sub(1, 80)), "tools.annotations", { surface = surface, key = key }, "expanded")
    end
    return true, "Officer annotation saved."
end

function Addon:GetOfficerAnnotation(surface, key)
    local memory = ensureMemory(self)
    local annotation = memory.officerAnnotations.notes[tostring(surface or "") .. ":" .. tostring(key or "")]
    return annotation and annotation.note or nil
end

function Addon:GetOfficerAnnotationRows(limit)
    local memory = ensureMemory(self)
    local rows = {}
    for _, key in ipairs(memory.officerAnnotations.order or {}) do
        local note = memory.officerAnnotations.notes[key]
        if note then
            local routeId, params
            if note.surface == "boss" or note.surface == "encounter" then
                routeId, params = "boss.guide", { encounterId = note.key, section = "overview" }
            elseif note.surface == "player" then
                routeId, params = "memory.player", { playerName = note.key }
            elseif note.surface == "loot" or note.surface == "item" then
                routeId, params = "tools.lootdecision", { itemId = tonumber(note.key) or note.key }
            end
            table.insert(rows, {
                label = tostring(note.surface) .. ": " .. tostring(note.key),
                detail = tostring(note.note) .. " / updated " .. formatDate(note.updatedAt),
                state = "expanded",
                routeId = routeId,
                params = params,
            })
        end
    end
    if #rows == 0 then
        table.insert(rows, routeRow("No officer annotations", "Add context notes for bosses, players, loot, raids, or decisions.", "tools.annotations", nil, "muted"))
    end
    limit = limit or 80
    while #rows > limit do table.remove(rows) end
    return rows
end

function Addon:GetNavigationHubRows(limit)
    local active = resolveEncounter(self)
    local raidId = selectedRaidId(self)
    local rows = {
        routeRow("Workflow - Pull Prep Hub", "Consolidated raid-lead flow for command queue, assignments, readiness, gates, callouts, and replay.", "tools.pullprephub", active and { encounterId = active.id, raidId = active.raidId } or (raidId and { raidId = raidId } or nil), "selected"),
        routeRow("Workflow - Loot Desk", "Consolidated loot flow for queued epics, council, Atlas icons, Gargul correlation, receipts, and RNG.", "tools.lootdesk", raidId and { raidId = raidId } or nil, "selected"),
        routeRow("Workflow - Roster Hub", "Consolidated roster flow for attendance, player risk, toxic tags, latest gear, and reliability.", "tools.rosterhub", raidId and { raidId = raidId } or nil, "selected"),
        routeRow("Workflow - Raid Review Hub", "Consolidated post-raid flow for recorded raids, timelines, scorecards, loot winners, no-loot players, and exports.", "tools.reviewhub", nil, "expanded"),
        routeRow("Workflow - Data QA Hub", "Consolidated data flow for repair inbox, boss score, source audit, route smoke, watchdog, and storage.", "tools.dataqahub", raidId and { raidId = raidId } or nil, "danger"),
        routeRow("Officer - Dashboard", "Unified officer summary with TODOs, warnings, readiness, data, loot, and pacing.", "tools.officerdashboard", active and { encounterId = active.id, raidId = active.raidId } or (raidId and { raidId = raidId } or nil), "selected"),
        routeRow("Officer - Smart TODO", "Prioritized next actions from assignments, readiness, strategy drift, data, buffs, and loot.", "tools.smarttodo", active and { encounterId = active.id, raidId = active.raidId } or (raidId and { raidId = raidId } or nil), "danger"),
        routeRow("Officer - Confidence Gate", "Pull/hold gate for the selected boss.", "tools.confidencegate", active and { encounterId = active.id } or nil, "selected"),
        routeRow("Raid - Completeness", "Per-raid data completeness score across boss QA, loot, validation, and strategy.", "tools.raidcompleteness", raidId and { raidId = raidId } or nil, "expanded"),
        routeRow("Raid - Timeline", "Recorded raid-night timeline with bosses, loot, pacing, and session markers.", "tools.raidtimeline", nil, "expanded"),
        routeRow("Raid - Auto Recap", "Post-raid recap rows and next-week follow-up list.", "tools.autorecap", nil, "selected"),
        routeRow("Roster - Churn", "New, missing, and no-loot players compared to previous recorded raid.", "tools.rosterchurn", nil, "selected"),
        routeRow("Player - Trust v2", "Explainable trust score using tags, attendance, ready checks, deaths, rolls, and gear evidence.", "tools.trustv2", nil, "expanded"),
        routeRow("Loot - Wishlist Conflicts", "Contested wishlist items, previous winners, source rate, and council context.", "tools.wishlistconflicts", raidId and { raidId = raidId } or nil, "danger"),
        routeRow("Share - Officer Pack v2", "Share full officer setup without local private toxic tags.", "tools.officerpackv2", raidId and { raidId = raidId } or nil, "expanded"),
        routeRow("Notes - Annotation Layer", "Add and review officer annotations for bosses, players, loot, and decisions.", "tools.annotations", nil, "expanded"),
        routeRow("UX - Navigation Cleanup", "Compact hub for the most important flows after the toolset became large.", "tools.navhub", nil, "muted"),
        routeRow("Reliability - Route Smoke Test", "Render major routed pages and catch Lua errors before raid starts.", "tools.routesmoke", nil, "danger"),
        routeRow("Share - Import Preview", "Preview Officer Pack v2 changes before applying a shared setup.", "tools.importpreview", raidId and { raidId = raidId } or nil, "expanded"),
        routeRow("Storage - Saved Data Size", "Inspect saved-variable pressure and prune safe noisy history.", "tools.datasize", nil, "selected"),
        routeRow("Live - Raid Night Lock", "Focus navigation on the live raid-night route set.", "tools.raidlock", nil, "selected"),
        routeRow("Loot - Gargul Correlation", "Attach Gargul awards to roll evidence and local loot rows.", "tools.gargulcorrelation", nil, "expanded"),
        routeRow("Roster - Bench Rotation", "Fair sit candidates from attendance, loot, tags, and latest raid.", "tools.benchoptimizer", raidId and { raidId = raidId } or nil, "expanded"),
        routeRow("Boss - Strategy History", "Compare pull outcomes by saved strategy snapshot.", "tools.strategyhistory", active and { encounterId = active.id } or nil, "selected"),
        routeRow("Roster - Absence Streaks", "Current missed/attended streaks across recorded raids.", "tools.absencestreaks", nil, "danger"),
        routeRow("Loot - Wishlist Aging", "Flag stale wanted items and reconfirm soft reserves.", "tools.wishlistaging", nil, "selected"),
        routeRow("Boss - Evidence v2", "Rank bosses by validation, observed pull data, spell IDs, and loot.", "tools.evidencev2", active and { encounterId = active.id, raidId = active.raidId } or (raidId and { raidId = raidId } or nil), "danger"),
        routeRow("Officer - Changelog", "In-game audit trail for imports, pruning, annotations, and setup changes.", "tools.changelog", nil, "expanded"),
        routeRow("UX - Command Favorites", "Reusable route shortcut slots for common raid-night pages.", "tools.commandfavorites", nil, "selected"),
        routeRow("UX - Perfect UX Suite", "One hub for the high-value raid operating-system surfaces.", "tools.perfectux", active and { encounterId = active.id, raidId = active.raidId } or (raidId and { raidId = raidId } or nil), "selected"),
        routeRow("UX - Product Perfection Audit", "Replacement-quality score across timers, data, runtime, loot, recorder, role self-service, and raid history.", "tools.perfectux", active and { encounterId = active.id, raidId = active.raidId } or (raidId and { raidId = raidId } or nil), "danger"),
        routeRow("Live - Raid Flow Autopilot", "Step-by-step raid-night flow from lock-in through recap.", "tools.raidautopilot", raidId and { raidId = raidId } or nil, "selected"),
        routeRow("Raid - Lockout Planner", "Your saved instances plus local roster and attendance evidence for raid ID planning.", "tools.lockoutplanner", raidId and { raidId = raidId } or nil, "selected"),
        routeRow("Roster - First-Time Raiders", "New and low-history raiders with loot, role, and danger briefing links.", "tools.firsttimeraiders", raidId and { raidId = raidId } or nil, "danger"),
        routeRow("Live - Boss Callouts", "Compact callout board backed by timers and guide mechanics.", "tools.calloutboard", active and { encounterId = active.id } or nil, "selected"),
        routeRow("Roster - Health Panel", "Warnings, absence streaks, bench pressure, and no-loot pressure.", "tools.rosterhealth", nil, "danger"),
        routeRow("Roster - Split Planner", "Draft balanced raid splits from latest roster, loot, and tags.", "tools.raidplanner", raidId and { raidId = raidId } or nil, "expanded"),
        routeRow("Player - Gear Changes", "Hoverable latest-known gear changes from retained snapshots.", "tools.gearchanges", nil, "expanded"),
        routeRow("Boss - Pull Autopsy", "Latest pull deaths, avoidable hits, strategy snapshot, and replay links.", "tools.pullautopsy", active and { encounterId = active.id } or nil, "danger"),
        routeRow("Strategy - Versions", "Save and compare raid strategy snapshots against current setup.", "tools.strategyversions", raidId and { raidId = raidId } or nil, "expanded"),
        routeRow("Loot - Drama Prevention", "Hoverable item decision context, prior winners, and who-needs-this signals.", "tools.lootdrama", nil, "danger"),
        routeRow("Loot - Decision Queue", "Capture fresh tracked loot awards without opening a dialog during the raid.", "tools.autolootdecision", nil, "selected"),
        routeRow("Officer - Recap Writer", "Officer-facing recap writer with no-loot follow-up and export lines.", "tools.officerrecap", nil, "selected"),
        routeRow("Data - Fix Queue", "One queue for route smoke, boss QA, evidence, completeness, and storage.", "tools.datafixqueue", raidId and { raidId = raidId } or nil, "danger"),
        routeRow("Raid - Timeline Replay", "Replay a recorded raid from first mob kill through loot and boss events.", "tools.timelinereplay", nil, "expanded"),
        routeRow("Officer - Command Queue", "Merged next-action feed from health, pull gate, loot, pace, data, and recap signals.", "tools.commandqueue", raidId and { raidId = raidId } or nil, "danger"),
        routeRow("Loot - Item Adoption", "Track whether won items are equipped in latest known gear snapshots.", "tools.itemadoption", nil, "selected"),
        routeRow("Boss - Timer Accuracy", "Audit boss-mod timer mappings against guide timings and spell coverage.", "tools.timeraudit", active and { encounterId = active.id } or nil, "danger"),
        routeRow("Boss - Exact Timer Factory", "Replace generated scaffold timers with exact native timer specs and phase triggers.", "tools.timeraudit", active and { encounterId = active.id } or nil, "danger"),
        routeRow("Boss - Timer Sync Health", "Distributed reload recovery with helper clients, quorum, and leader-sparing throttles.", "tools.timers", active and { encounterId = active.id } or nil, "selected"),
        routeRow("Boss - Module Health", "TRC replacement-readiness score for exact timers, phases, warnings, roles, evidence, and replay.", "tools.timers", active and { encounterId = active.id } or nil, "danger"),
        routeRow("Boss - Timer Replay Harness", "Simulate exact/scaffold bars and phase triggers before relying on TRC-first timers.", "tools.timers", active and { encounterId = active.id } or nil, "selected"),
        routeRow("Boss - Proximity Radar", "Coarse local range checks for spread/radar mechanics where the WoW API allows it.", "tools.timers", active and { encounterId = active.id } or nil, "selected"),
        routeRow("Boss - Mechanic Mini Frames", "Boss-specific tracker concepts for Vashj cores, Kael weapons/advisors, Illidan demons, and similar fights.", "tools.timers", active and { encounterId = active.id } or nil, "selected"),
        routeRow("Boss - BigWigs Migration", "Keep backup boss mods until TRC exact timers and evidence are strong enough.", "tools.timers", active and { encounterId = active.id } or nil, "danger"),
        routeRow("Role - Self-Service Pack", "Pick your own local role and open boss jobs without raid-leader setup.", "tools.rolepager", active and { encounterId = active.id, role = self:GetMainRole() } or { role = self:GetMainRole() }, "selected"),
        routeRow("Pull - Ready Snapshot", "Save pull-ready setup snapshots before important attempts.", "tools.pullready", active and { encounterId = active.id } or nil, "selected"),
        routeRow("Loot - Decision Receipt", "Record why a loot decision was made and keep an officer audit row.", "tools.lootreceipt", nil, "expanded"),
        routeRow("Player - Reliability Trend", "Player trend rows for attendance, loot, deaths, rolls, and tags.", "tools.reliabilitytrend", nil, "selected"),
        routeRow("Boss - Farm Drift", "Compare boss farm status against recent pull and wipe history.", "tools.farmdrift", raidId and { raidId = raidId } or nil, "danger"),
        routeRow("Raid - Pace Coach", "Clear-time pace coaching from first mob through bosses and loot.", "tools.raidpace", nil, "selected"),
        routeRow("Notes - Templates", "Reusable officer note templates for common situations.", "tools.notetemplates", nil, "expanded"),
        routeRow("Raid - Session Compare", "Compare two recorded raid sessions for time, loot, attempts, and roster churn.", "tools.sessioncompare", nil, "expanded"),
        routeRow("Assignments - Quality", "Measure assignment memory coverage by boss and raid.", "tools.assignmentquality", active and { encounterId = active.id, raidId = active.raidId } or (raidId and { raidId = raidId } or nil), "danger"),
        routeRow("Raid - Health Score", "Single officer score from roster, assignments, loot, data, pace, and readiness.", "tools.raidhealth", raidId and { raidId = raidId } or nil, "selected"),
        routeRow("Gear - Enhancement Names", "Resolve enchant and gem IDs found in latest known gear snapshots.", "tools.enhancements", nil, "selected"),
        routeRow("Officer - Resolved Queue", "Mark generated officer queue items done, ignored, followed up, or reopened.", "tools.resolvedqueue", raidId and { raidId = raidId } or nil, "expanded"),
        routeRow("Assignments - V2", "Per-phase and per-actor assignment planning for complex fights.", "tools.assignv2", active and { encounterId = active.id } or nil, "danger"),
        routeRow("Loot - Atlas V2", "Hoverable loot grid with phase, kind, recipe, token, wanted, and RNG filters.", "tools.lootatlasv2", raidId and { raidId = raidId } or nil, "selected"),
        routeRow("Player - Profile Filters", "View player profile signals scoped to a raid tier or instance.", "tools.playerfilters", nil, "expanded"),
        routeRow("Raid - Review Inbox", "Post-raid inbox for loot follow-ups, no-loot players, deaths, and adoption gaps.", "tools.reviewinbox", nil, "danger"),
        routeRow("Officer - Decision History", "Timeline of officer changes, loot receipts, notes, and queue decisions.", "tools.decisionhistory", nil, "expanded"),
        routeRow("Boss - Progression Readiness", "Boss readiness score from gate, assignments, timers, QA, and pull evidence.", "tools.progressionready", active and { encounterId = active.id, raidId = active.raidId } or (raidId and { raidId = raidId } or nil), "danger"),
        routeRow("Data - Freshness", "Check generated loot/date metadata and data-fix pressure.", "tools.datafreshness", nil, "selected"),
        routeRow("Role - Cheat Sheet", "Class and role cheat sheet for the selected boss.", "tools.rolecheatsheet", active and { encounterId = active.id, role = self.mainRole } or nil, "selected"),
        routeRow("Report - Export Variants", "Compare Discord, CSV, attendance, and loot export formats.", "tools.exportvariants", nil, "expanded"),
        routeRow("Storage - SavedVariables Guard", "SavedVariables size guard with safe pruning controls.", "tools.svguard", nil, "selected"),
        routeRow("Data - Boss Score", "Strict score for boss spell IDs, icons, damage, phases, actors, loot, assignments, validation, and models.", "tools.bossdatascore", active and { encounterId = active.id, raidId = active.raidId } or (raidId and { raidId = raidId } or nil), "danger"),
        routeRow("Loot - BiS Intelligence", "Wishlist intelligence connected to upgrades, adoption, conflicts, and raid sources.", "tools.bisintel", raidId and { raidId = raidId } or nil, "selected"),
        routeRow("Loot - Council V2", "Live epic item card with need ranking, prior winners, receipts, and hoverable rows.", "tools.lootcouncilv2", nil, "selected"),
        routeRow("Raid - Timeline V2", "Merged timeline replay, pace, scorecard, boss tries, and loot events.", "tools.timelinev2", nil, "expanded"),
        routeRow("Player - Risk Radar", "Merged player risk from tags, absences, roster warnings, and loot pressure.", "tools.riskradar", nil, "danger"),
        routeRow("Assignments - Acknowledgements", "Track accepted, declined, and pending assignment confirmations.", "tools.assignmentack", active and { encounterId = active.id } or nil, "selected"),
        routeRow("Pull - Phase Checklist", "Per-phase actor checklist plus global pre-pull and assignment acknowledgement rows.", "tools.phasechecklist", active and { encounterId = active.id } or nil, "selected"),
        routeRow("Role - Cheat Sheet V2", "Combined class/role and one-pager job sheet for the current boss.", "tools.rolecheatsheetv2", active and { encounterId = active.id, role = self.mainRole } or nil, "selected"),
        routeRow("Data - Repair Inbox", "One inbox for confidence gaps, data freshness, route smoke, and fix queue rows.", "tools.repairinbox", raidId and { raidId = raidId } or nil, "danger"),
        routeRow("Share - Officer Sync v3", "Share Officer Pack v2 plus acknowledgements, queue state, tags, notes, and wishlists.", "tools.syncv3", raidId and { raidId = raidId } or nil, "expanded"),
        routeRow("Live - Compact Raid Mode", "Toggle minimal prompts, context dock, live timeline bar, and risk overlay together.", "tools.compactmode", nil, "selected"),
        routeRow("Reliability - Demo Harness", "Seed, clear, and smoke-test removable sandbox data.", "tools.demoharness", nil, "muted"),
        routeRow("UX - Role Home Mode", "Raid leader, loot master, class lead, and raider first-screen priorities.", "tools.rolemode", nil, "selected"),
        routeRow("Pull - Readiness Broadcast", "One-button chat summary for blockers, acks, risks, data, and loot.", "tools.pullbroadcast", active and { encounterId = active.id, raidId = active.raidId } or raidId and { raidId = raidId } or nil, "selected"),
        routeRow("Boss - Guide Reality", "Guide timing and damage compared with observed combat-log pull evidence.", "tools.guidereality", active and { encounterId = active.id } or nil, "danger"),
        routeRow("Share - Sync Privacy", "Public, Officer, and Private scopes for Sync v3 export.", "tools.syncprivacy", raidId and { raidId = raidId } or nil, "selected"),
        routeRow("Reliability - Watchdog", "Lua errors, blocked actions, failed routes, item cache, and model-load issues.", "tools.watchdog", nil, "danger"),
        routeRow("Officer - Fix First", "Single ranked priority brain across setup, loot, players, data, and runtime.", "tools.fixfirst", active and { encounterId = active.id, raidId = active.raidId } or raidId and { raidId = raidId } or nil, "danger"),
        routeRow("Player - Personal Coach", "Repeated personal deaths and avoidable mechanics before the normal guide flow.", "tools.personalcoach", active and { encounterId = active.id } or nil, "danger"),
        routeRow("Loot - Trade Safety", "Before/after Gargul trade context with recipient, winners, wants, and receipts.", "tools.tradesafety", nil, "danger"),
        routeRow("Pull - Voice Script", "Short pre-pull voice lines per boss, phase, and critical mechanic.", "tools.voicescript", active and { encounterId = active.id } or nil, "selected"),
        routeRow("UX - Demo Tour", "Guided sandbox walkthrough for the major raid-night workflows.", "tools.demotour", nil, "expanded"),
        routeRow("QA - Full Dashboard", "Route smoke, regression, auto-fix, profiler, sync, and SavedVariables checks.", "tools.qadashboard", raidId and { raidId = raidId } or nil, "danger"),
        routeRow("Assignments - Conflict Detector", "Detect missing owners, overloaded players, duplicate backups, and declined acknowledgements.", "tools.assignmentconflicts", active and { encounterId = active.id, raidId = active.raidId } or raidId and { raidId = raidId } or nil, "danger"),
        routeRow("Pull - Ideal vs Real", "Compare guide timing/damage against the latest recorded pull and observed combat-log totals.", "tools.pullreality", active and { encounterId = active.id } or nil, "danger"),
        routeRow("Pull - Best Kill Replay", "Use the cleanest local kill as a practical replay target for the next pull.", "tools.bestkill", active and { encounterId = active.id } or nil, "expanded"),
        routeRow("Buffs - Truth Panel", "Boss consumables plus latest visible buff snapshot in one prep surface.", "tools.bufftruth", active and { encounterId = active.id } or nil, "selected"),
        routeRow("Mechanics - Failure Owners", "Map avoidable hits and deaths back to mechanic owners and backups.", "tools.failureowners", active and { encounterId = active.id } or nil, "danger"),
        routeRow("Pull - Auto Gate", "Merged pull, review, or hold verdict from assignments, buffs, inspect queue, and data sources.", "tools.pullgate", active and { encounterId = active.id, raidId = active.raidId } or raidId and { raidId = raidId } or nil, "danger"),
        routeRow("Live - Lead Timeline Overlay", "Draggable raid-lead overlay for pull gate, next calls, owner rows, and voice snippets.", "tools.leadtimeline", active and { encounterId = active.id } or nil, "selected"),
        routeRow("Loot - Upgrade Preview", "Hoverable item preview that compares wishlist, winners, latest gear, and source RNG.", "tools.lootupgradepreview", nil, "selected"),
        routeRow("Data - Source Audit", "Boss data source-of-truth check for spell IDs, timing, damage, icons, observed logs, and edits.", "tools.sourceaudit", active and { encounterId = active.id, raidId = active.raidId } or raidId and { raidId = raidId } or nil, "danger"),
        routeRow("Live - Autopilot v2", "Step-by-step live raid-night flow from lock-in to pull gate, loot review, and post-raid pack.", "tools.autopilotv2", raidId and { raidId = raidId } or nil, "selected"),
        routeRow("QA - Encounter Regression", "Simulate boss data coverage for phases, actors, spells, loot, models, and routes.", "tools.regression", active and { encounterId = active.id, raidId = active.raidId } or raidId and { raidId = raidId } or nil, "danger"),
        routeRow("QA - Boss Data Auto-Fix", "Convert observed recorder and confidence gaps into local data edit suggestions.", "tools.autofix", active and { encounterId = active.id, raidId = active.raidId } or raidId and { raidId = raidId } or nil, "selected"),
        routeRow("Assignments - Whiteboard", "Editable owner board for phases, actors, mechanics, and acknowledgements.", "tools.whiteboard", active and { encounterId = active.id } or nil, "expanded"),
        routeRow("Live - Raid Night Mode", "One switch for compact UI, raid lock, roster scan, command queue, and QA guard.", "tools.raidnightmode", raidId and { raidId = raidId } or nil, "selected"),
        routeRow("Share - Sync Diff", "Checksum and preview incoming Officer Sync packs before import.", "tools.syncdiff", nil, "expanded"),
        routeRow("Loot - Wishlist Templates", "Class/spec starter wishlists built from local loot data.", "tools.wishlisttemplates", raidId and { raidId = raidId } or nil, "expanded"),
        routeRow("Loot - Drama V2", "Council, social memory, receipt, and trade-safety guard.", "tools.lootdrama2", nil, "danger"),
        routeRow("Reliability - Profiler", "Route-open, event, watchdog, and storage-pressure counters.", "tools.profiler", nil, "selected"),
        routeRow("Player - Social Memory", "Evidence-based player memory with severity, expiry, and private tags.", "tools.socialmemory", nil, "danger"),
        routeRow("Recorder - Capture Goals", "Missing evidence list for spell IDs, timing, damage, actors, phase rules, and recorder gaps.", "tools.capturegoals", active and { encounterId = active.id, raidId = active.raidId } or raidId and { raidId = raidId } or nil, "danger"),
        routeRow("Timers - Calibration", "Recorded pull evidence compared with guide timing and timer coverage.", "tools.timercalibration", active and { encounterId = active.id, raidId = active.raidId } or raidId and { raidId = raidId } or nil, "danger"),
        routeRow("Wipes - Root Causes", "Classify wipes from deaths, avoidable hits, assignment gaps, and early failures.", "tools.wipecauses", active and { encounterId = active.id, raidId = active.raidId } or raidId and { raidId = raidId } or nil, "danger"),
        routeRow("Live - Next 30 Seconds", "Compact raid-lead call board for immediate timers, owners, and voice lines.", "tools.nextthirty", active and { encounterId = active.id } or nil, "selected"),
        routeRow("Data - Diff Review", "Review local boss edits and auto-fix suggestions before applying or sharing.", "tools.datadiffreview", active and { encounterId = active.id, raidId = active.raidId } or raidId and { raidId = raidId } or nil, "selected"),
        routeRow("Share - External Exports", "MRT notes, WeakAura source lists, assignment text, and raid-report snippets.", "tools.externalexports", active and { encounterId = active.id, raidId = active.raidId } or raidId and { raidId = raidId } or nil, "expanded"),
        routeRow("Roster - Inspection Queue", "Queue missing or stale gear inspections from the current raid roster.", "tools.inspectqueue", raidId and { raidId = raidId } or nil, "danger"),
        routeRow("Assignments - Ownership Matrix", "Owner and backup matrix for phases, actors, and dangerous mechanics.", "tools.ownershipmatrix", active and { encounterId = active.id } or nil, "danger"),
        routeRow("Boss - Farm Automation", "Infer farm/progression/unstable status from local kill and wipe evidence.", "tools.farmautomation", raidId and { raidId = raidId } or nil, "selected"),
        routeRow("Raid - Improvement Pack", "Per-player post-raid follow-ups from loot, deaths, attendance, gear, and adoption.", "tools.improvementpack", nil, "danger"),
    }
    addRowsWithPrefix(rows, self.GetRouteFavoriteRows and self:GetRouteFavoriteRows(5) or {}, "Pinned: ", 5)
    addRowsWithPrefix(rows, self.GetRecentRouteRows and self:GetRecentRouteRows(5) or {}, "Recent: ", 5)
    limit = limit or 80
    while #rows > limit do table.remove(rows) end
    return rows
end

local function copyRouteParams(params)
    local copy = {}
    for key, value in pairs(params or {}) do
        copy[key] = value
    end
    return copy
end

local function copyRouteRows(rows, limit, options)
    options = options or {}
    local copied = {}
    for _, row in ipairs(rows or {}) do
        if not options.skipHeader or tostring(row.label or row.title or "") ~= "What should I fix first?" then
            local clone = {}
            for key, value in pairs(row or {}) do
                clone[key] = key == "params" and copyRouteParams(value) or value
            end
            table.insert(copied, clone)
            if limit and #copied >= limit then
                break
            end
        end
    end
    return copied
end

local function productivityData(addon)
    addon.profile = addon.profile or {}
    addon.profile.productivity = addon.profile.productivity or {}
    local data = addon.profile.productivity
    data.raidNightLock = data.raidNightLock or { enabled = false, routes = {} }
    data.raidNightLock.routes = data.raidNightLock.routes or {}
    data.commandFavorites = data.commandFavorites or { slots = {} }
    data.commandFavorites.slots = data.commandFavorites.slots or {}
    data.autoOpenLootDecision = data.autoOpenLootDecision or { enabled = true, lastOpenedKey = nil, lastOpenedAt = nil, userConfigured = false }
    if data.autoOpenLootDecision.userConfigured == nil and data.autoOpenLootDecision.enabled == false and not data.autoOpenLootDecision.lastOpenedKey and not data.autoOpenLootDecision.lastOpenedAt then
        data.autoOpenLootDecision.enabled = true
        data.autoOpenLootDecision.userConfigured = false
    end
    data.nextThirty = data.nextThirty or { enabled = false, pinned = true }
    data.nextThirty.enabled = data.nextThirty.enabled == true
    data.nextThirty.pinned = data.nextThirty.pinned ~= false
    data.roleHomeMode = data.roleHomeMode or "auto"
    data.syncV3PrivacyLevel = data.syncV3PrivacyLevel or "private"
    data.raidNightMode = data.raidNightMode or { enabled = false, startedAt = nil, raidId = nil }
    data.raidNightMode.enabled = data.raidNightMode.enabled == true
    data.profiler = data.profiler or { enabled = true, routeStats = {}, events = {}, order = {} }
    data.profiler.routeStats = data.profiler.routeStats or {}
    data.profiler.events = data.profiler.events or {}
    data.profiler.order = data.profiler.order or {}
    data.profiler.providers = data.profiler.providers or {}
    data.profiler.providerOrder = data.profiler.providerOrder or {}
    if data.profiler.enabled == nil then
        data.profiler.enabled = true
    end
    return data
end

function Addon:RecordOfficerChangelog(action, detail, routeId, params, state)
    local memory = ensureMemory(self)
    local key = recordKey("change")
    memory.officerChangelog.entries[key] = {
        key = key,
        action = tostring(action or "Change"),
        detail = tostring(detail or ""),
        routeId = routeId,
        params = copyRouteParams(params),
        state = state or "expanded",
        timestamp = now(),
    }
    table.insert(memory.officerChangelog.order, 1, key)
    capOrderedMap(memory.officerChangelog.entries, memory.officerChangelog.order, 140)
    return key
end

function Addon:GetOfficerChangelogRows(limit)
    local memory = ensureMemory(self)
    local rows = {}
    for _, key in ipairs(memory.officerChangelog.order or {}) do
        local entry = memory.officerChangelog.entries[key]
        if entry then
            table.insert(rows, {
                label = tostring(entry.action),
                detail = formatDate(entry.timestamp) .. " / " .. tostring(entry.detail or ""),
                state = entry.state or "expanded",
                routeId = entry.routeId,
                params = entry.params,
            })
        end
    end
    if #rows == 0 then
        table.insert(rows, routeRow("No officer changes logged", "Imports, annotations, pruning, raid lock toggles, wishlist confirmations, and command favorite changes will appear here.", "tools.officerdashboard", nil, "muted"))
    end
    limit = limit or 100
    while #rows > limit do table.remove(rows) end
    return rows
end

local function routeSmokeTargets(addon)
    local active = resolveEncounter(addon)
    local raidId = selectedRaidId(addon)
    local session = latestRaidSession(addon)
    local playerName = UnitName and UnitName("player") or nil
    local itemId
    for id in pairs(addon.lootByItemId or {}) do
        itemId = id
        break
    end
    local encounterParams = active and { encounterId = active.id } or nil
    local raidParams = raidId and { raidId = raidId } or nil
    local sessionParams = session and { sessionId = session.id } or nil
    local playerParams = playerName and { playerName = playerName } or nil
    local itemParams = itemId and { itemId = itemId } or nil
    return {
        { "home" },
        { "live.dashboard" },
        { "raids.home" },
        { "raid.detail", raidParams },
        { "boss.guide", active and { encounterId = active.id, section = "overview" } or nil },
        { "memory.home" },
        { "memory.intel" },
        { "memory.sessions" },
        { "memory.players" },
        { "memory.loot" },
        { "memory.council", raidParams },
        { "memory.warnings" },
        { "memory.attendance" },
        { "memory.wishlist" },
        { "memory.export", sessionParams },
        { "memory.session", sessionParams },
        { "memory.player", playerParams },
        { "tools.home" },
        { "tools.palette" },
        { "tools.readiness", encounterParams },
        { "tools.commandmode", encounterParams },
        { "tools.commander", encounterParams },
        { "tools.lootbrowser", raidParams },
        { "tools.lootdecision", itemParams },
        { "tools.whoneeds", itemParams },
        { "tools.gearaudit", playerParams },
        { "tools.scorecard", sessionParams },
        { "tools.officerdashboard", active and { encounterId = active.id, raidId = active.raidId } or raidParams },
        { "tools.smarttodo", active and { encounterId = active.id, raidId = active.raidId } or raidParams },
        { "tools.raidcompleteness", raidParams },
        { "tools.officerpackv2", raidParams },
        { "tools.trustv2", playerParams },
        { "tools.raidtimeline", sessionParams },
        { "tools.rosterchurn", sessionParams },
        { "tools.wishlistconflicts", raidParams },
        { "tools.autorecap", sessionParams },
        { "tools.confidencegate", encounterParams },
        { "tools.annotations" },
        { "tools.navhub" },
        { "tools.routesmoke" },
        { "tools.importpreview", raidParams },
        { "tools.datasize" },
        { "tools.raidlock" },
        { "tools.gargulcorrelation" },
        { "tools.benchoptimizer", raidParams },
        { "tools.strategyhistory", encounterParams },
        { "tools.absencestreaks" },
        { "tools.wishlistaging" },
        { "tools.evidencev2", encounterParams },
        { "tools.changelog" },
        { "tools.commandfavorites" },
        { "tools.raidautopilot", raidParams },
        { "tools.autolootdecision" },
        { "tools.strategyversions", raidParams },
        { "tools.rosterhealth" },
        { "tools.gearchanges", playerParams },
        { "tools.pullautopsy", encounterParams },
        { "tools.lootdrama", itemParams },
        { "tools.raidplanner", raidParams },
        { "tools.officerrecap", sessionParams },
        { "tools.calloutboard", encounterParams },
        { "tools.datafixqueue", raidParams },
        { "tools.timelinereplay", sessionParams },
        { "tools.commandqueue", raidParams },
        { "tools.itemadoption", playerParams },
        { "tools.timers", encounterParams },
        { "tools.timeraudit", encounterParams },
        { "tools.pullready", encounterParams },
        { "tools.lootreceipt", itemParams },
        { "tools.reliabilitytrend", playerParams },
        { "tools.farmdrift", raidParams },
        { "tools.raidpace", sessionParams },
        { "tools.notetemplates" },
        { "tools.sessioncompare", sessionParams },
        { "tools.assignmentquality", encounterParams },
        { "tools.raidhealth", raidParams },
        { "tools.enhancements", playerParams },
        { "tools.resolvedqueue", raidParams },
        { "tools.assignv2", encounterParams },
        { "tools.lootatlasv2", raidParams },
        { "tools.playerfilters", playerParams },
        { "tools.reviewinbox", sessionParams },
        { "tools.decisionhistory" },
        { "tools.progressionready", encounterParams },
        { "tools.datafreshness" },
        { "tools.rolecheatsheet", encounterParams },
        { "tools.rolepager", encounterParams },
        { "tools.exportvariants", sessionParams },
        { "tools.svguard" },
        { "tools.bossdatascore", encounterParams or raidParams },
        { "tools.bisintel", playerParams or raidParams },
        { "tools.lootcouncilv2", itemParams },
        { "tools.timelinev2", sessionParams },
        { "tools.riskradar" },
        { "tools.assignmentack", encounterParams },
        { "tools.phasechecklist", encounterParams },
        { "tools.rolecheatsheetv2", encounterParams },
        { "tools.repairinbox", raidParams },
        { "tools.syncv3", raidParams },
        { "tools.compactmode" },
        { "tools.demoharness" },
        { "tools.rolemode" },
        { "tools.pullbroadcast", encounterParams or raidParams },
        { "tools.guidereality", encounterParams },
        { "tools.syncprivacy", raidParams },
        { "tools.watchdog" },
        { "tools.fixfirst", encounterParams or raidParams },
        { "tools.personalcoach", encounterParams or playerParams },
        { "tools.tradesafety", itemParams },
        { "tools.voicescript", encounterParams },
        { "tools.demotour" },
        { "tools.regression", encounterParams or raidParams },
        { "tools.autofix", encounterParams or raidParams },
        { "tools.whiteboard", encounterParams },
        { "tools.raidnightmode", raidParams },
        { "tools.syncdiff" },
        { "tools.wishlisttemplates", raidParams },
        { "tools.lootdrama2", itemParams },
        { "tools.profiler" },
        { "tools.socialmemory", playerParams },
        { "tools.capturegoals", encounterParams or raidParams },
        { "tools.timercalibration", encounterParams or raidParams },
        { "tools.wipecauses", encounterParams or raidParams },
        { "tools.nextthirty", encounterParams },
        { "tools.assignmentconflicts", encounterParams or raidParams },
        { "tools.pullreality", encounterParams },
        { "tools.bestkill", encounterParams },
        { "tools.bufftruth", encounterParams },
        { "tools.failureowners", encounterParams },
        { "tools.pullgate", encounterParams or raidParams },
        { "tools.leadtimeline", encounterParams },
        { "tools.lootupgradepreview", itemParams },
        { "tools.sourceaudit", encounterParams or raidParams },
        { "tools.autopilotv2", raidParams },
        { "tools.lockoutplanner", raidParams },
        { "tools.firsttimeraiders", raidParams },
        { "tools.perfectux", encounterParams or raidParams },
        { "tools.datadiffreview", encounterParams or raidParams },
        { "tools.externalexports", encounterParams or raidParams },
        { "tools.inspectqueue", raidParams },
        { "tools.ownershipmatrix", encounterParams },
        { "tools.farmautomation", raidParams },
        { "tools.improvementpack", sessionParams },
        { "tools.qadashboard", raidParams },
    }
end

function Addon:RunRouteSmokeTest()
    if InCombatLockdown and InCombatLockdown() then
        return false, "Route smoke test cannot run during combat lockdown."
    end
    if not self.ShowRoute then
        return false, "Route smoke test needs the main encyclopedia router loaded."
    end
    local memory = ensureMemory(self)
    memory.routeSmoke.results = {}
    memory.routeSmoke.order = {}
    memory.routeSmoke.lastRunAt = now()
    local previousRoute = self.currentMainRoute and {
        kind = self.currentMainRoute.kind,
        id = self.currentMainRoute.id,
        params = copyRouteParams(self.currentMainRoute.params),
    } or { kind = "route", id = "home" }
    local passed, failed, skipped = 0, 0, 0
    for _, target in ipairs(routeSmokeTargets(self)) do
        local routeId, params = target[1], target[2]
        local key = routeId .. ":" .. tostring(#memory.routeSmoke.order + 1)
        local descriptor, detail
        if self.GetRouteDescriptor then
            descriptor, detail = self:GetRouteDescriptor(routeId, params)
        else
            descriptor, detail = routeId, ""
        end
        if params == nil and (routeId == "raid.detail" or routeId == "boss.guide" or routeId == "memory.session" or routeId == "memory.player" or routeId == "tools.lootdecision" or routeId == "tools.whoneeds") then
            skipped = skipped + 1
            memory.routeSmoke.results[key] = {
                key = key,
                routeId = routeId,
                disabled = true,
                label = descriptor,
                detail = "Skipped: missing representative params.",
                state = "muted",
                timestamp = now(),
            }
        else
            local ok, err = pcall(function()
                self:ShowRoute({ kind = "route", id = routeId, params = params or {} }, { skipHistory = true, replace = true })
            end)
            if ok then
                passed = passed + 1
                memory.routeSmoke.results[key] = {
                    key = key,
                    routeId = routeId,
                    params = copyRouteParams(params),
                    label = descriptor,
                    detail = "Rendered without Lua error. " .. tostring(detail or ""),
                    state = "expanded",
                    timestamp = now(),
                }
            else
                failed = failed + 1
                memory.routeSmoke.results[key] = {
                    key = key,
                    routeId = routeId,
                    params = copyRouteParams(params),
                    label = descriptor,
                    detail = tostring(err),
                    state = "danger",
                    timestamp = now(),
                }
                if self.RecordRuntimeWatchdogEvent then
                    self:RecordRuntimeWatchdogEvent("ROUTE_FAILED", tostring(descriptor) .. ": " .. tostring(err))
                end
            end
        end
        table.insert(memory.routeSmoke.order, key)
    end
    if previousRoute and previousRoute.id then
        pcall(function()
            self:ShowRoute(previousRoute, { skipHistory = true, replace = true })
        end)
    end
    self:RecordOfficerChangelog("Route smoke test", "Passed " .. tostring(passed) .. " / failed " .. tostring(failed) .. " / skipped " .. tostring(skipped) .. ".", "tools.routesmoke", nil, failed > 0 and "danger" or "expanded")
    return failed == 0, "Route smoke test: passed " .. tostring(passed) .. ", failed " .. tostring(failed) .. ", skipped " .. tostring(skipped) .. "."
end

function Addon:GetRouteSmokeRows(limit)
    local memory = ensureMemory(self)
    local rows = {
        {
            label = "Route smoke test",
            detail = memory.routeSmoke.lastRunAt and ("Last run " .. formatDate(memory.routeSmoke.lastRunAt) .. " / " .. tostring(#(memory.routeSmoke.order or {})) .. " route(s).") or "Not run yet.",
            state = memory.routeSmoke.lastRunAt and "selected" or "muted",
        },
    }
    for _, key in ipairs(memory.routeSmoke.order or {}) do
        local result = memory.routeSmoke.results[key]
        if result then
            table.insert(rows, {
                label = tostring(result.label or result.routeId),
                detail = tostring(result.routeId) .. " / " .. tostring(result.detail or ""),
                state = result.state,
                routeId = not result.disabled and result.routeId or nil,
                params = result.params,
            })
        end
    end
    limit = limit or 120
    while #rows > limit do table.remove(rows) end
    return rows
end

function Addon:PreviewOfficerPackV2(importString)
    importString = Utils.Trim(importString or "")
    local rows = {}
    local memory = ensureMemory(self)
    if importString:sub(1, 6) ~= "TRCOP2" then
        rows[1] = { label = "Invalid import", detail = "Officer Pack v2 strings must start with TRCOP2.", state = "danger" }
    else
        local counts = { v1 = 0, plan = 0, signup = 0, farm = 0, cooldown = 0, approval = 0, annotations = 0 }
        local changes = 0
        for part in importString:gmatch("[^;]+") do
            local key, rawValue = part:match("^([^=]+)=(.*)$")
            if key == "v1" then
                counts.v1 = counts.v1 + 1
                changes = changes + 1
                table.insert(rows, { label = "Embedded v1 pack", detail = tostring(decode(rawValue):len()) .. " character(s) of plan, assignments, validation, notes, and boss edits.", state = "selected" })
            elseif key == "plan" then
                counts.plan = counts.plan + 1
                local fields = decodeFieldList(rawValue)
                local plan = self.profile and self.profile.raidNightPlan or {}
                local changed = fields[1] ~= plan.raidId or fields[2] ~= plan.note
                if changed then changes = changes + 1 end
                table.insert(rows, { label = "Raid plan", detail = tostring(plan.raidId or "none") .. " -> " .. tostring(fields[1] or "") .. " / note length " .. tostring((fields[2] or ""):len()), state = changed and "selected" or "expanded" })
            elseif key == "signup" then
                counts.signup = counts.signup + 1
                local incoming = decode(rawValue)
                local current = memory.signupForecast and memory.signupForecast.text or ""
                local changed = incoming ~= current
                if changed then changes = changes + 1 end
                table.insert(rows, { label = "Signup forecast", detail = tostring(current:len()) .. " -> " .. tostring(incoming:len()) .. " character(s).", state = changed and "selected" or "expanded" })
            elseif key and key:find("^farm_") then
                counts.farm = counts.farm + 1
                local fields = decodeFieldList(rawValue)
                local current = fields[1] and memory.bossFarmStatus[fields[1]] or nil
                local changed = not current or current.status ~= fields[2] or current.note ~= fields[3]
                if changed then changes = changes + 1 end
                table.insert(rows, { label = "Farm status: " .. tostring(fields[1]), detail = tostring(current and current.status or "none") .. " -> " .. tostring(fields[2] or ""), state = changed and "selected" or "expanded" })
            elseif key and key:find("^cooldown_") then
                counts.cooldown = counts.cooldown + 1
                local fields = decodeFieldList(rawValue)
                local existing = #(memory.cooldownLedger and memory.cooldownLedger.plans and memory.cooldownLedger.plans[fields[1]] or {})
                changes = changes + 1
                table.insert(rows, { label = "Cooldown plan: " .. tostring(fields[1]), detail = "Incoming " .. tostring(fields[2] or "") .. " / existing rows " .. tostring(existing) .. ".", state = "selected" })
            elseif key and key:find("^approval_") then
                counts.approval = counts.approval + 1
            elseif key and key:find("^annotation_") then
                counts.annotations = counts.annotations + 1
                local fields = decodeFieldList(rawValue)
                local existing = self.GetOfficerAnnotation and self:GetOfficerAnnotation(fields[1], fields[2]) or nil
                local changed = existing ~= fields[3]
                if changed then changes = changes + 1 end
                table.insert(rows, { label = "Annotation: " .. tostring(fields[1]) .. ":" .. tostring(fields[2]), detail = changed and "Will change note text." or "Same note text.", state = changed and "selected" or "expanded" })
            end
        end
        table.insert(rows, 1, {
            label = "Officer Pack v2 preview",
            detail = "Potential changes " .. tostring(changes) .. " / v1 " .. tostring(counts.v1) .. " / plan " .. tostring(counts.plan) .. " / signup " .. tostring(counts.signup) .. " / farm " .. tostring(counts.farm) .. " / cooldowns " .. tostring(counts.cooldown) .. " / approvals " .. tostring(counts.approval) .. " / annotations " .. tostring(counts.annotations) .. ".",
            state = changes > 0 and "selected" or "expanded",
        })
    end
    memory.officerPackV2.preview = {
        checkedAt = now(),
        size = importString:len(),
        rows = rows,
    }
    return rows, "Officer Pack v2 preview built with " .. tostring(#rows) .. " row(s)."
end

function Addon:GetOfficerPackV2PreviewRows(limit)
    local memory = ensureMemory(self)
    local preview = memory.officerPackV2.preview
    if not preview then
        return { routeRow("No import preview", "Paste an Officer Pack v2 string and click Preview before importing.", "tools.officerpackv2", nil, "muted") }
    end
    local rows = {
        {
            label = "Last preview",
            detail = formatDate(preview.checkedAt) .. " / " .. tostring(preview.size or 0) .. " character(s).",
            state = "selected",
        },
    }
    addRowsWithPrefix(rows, preview.rows or {}, "", limit and (limit - 1) or nil)
    limit = limit or 80
    while #rows > limit do table.remove(rows) end
    return rows
end

local function estimateValueSize(value, seen, depth)
    local valueType = type(value)
    if valueType == "string" then
        return #value
    elseif valueType == "number" or valueType == "boolean" then
        return #tostring(value)
    elseif valueType ~= "table" then
        return 0
    end
    if seen[value] or (depth or 0) > 8 then
        return 0
    end
    seen[value] = true
    local total = 2
    for key, child in pairs(value) do
        total = total + estimateValueSize(key, seen, (depth or 0) + 1) + estimateValueSize(child, seen, (depth or 0) + 1) + 4
    end
    return total
end

local function formatBytes(bytes)
    bytes = tonumber(bytes) or 0
    if bytes > 1024 * 1024 then
        return string.format("%.2f MB", bytes / 1024 / 1024)
    elseif bytes > 1024 then
        return string.format("%.1f KB", bytes / 1024)
    end
    return tostring(bytes) .. " B"
end

function Addon:GetSavedDataSizeRows(limit)
    limit = limit or 80
    local cached = self.savedDataSizeRowsCache
    if cached and currentTime() - (cached.builtAt or 0) < 30 then
        local copy = {}
        for index, row in ipairs(cached.rows or {}) do
            if index > limit then
                break
            end
            table.insert(copy, row)
        end
        return copy
    end

    local profilerStartedAt = profilerNowMs()
    local profile = self.profile or {}
    local memory = ensureMemory(self)
    local charDB = self.charDB or {}
    local sections = {
        { "Raid Memory total", memory, "tools.datasize", nil, "selected" },
        { "Players", memory.players, "memory.players", nil, "expanded" },
        { "Sessions", memory.sessions, "memory.sessions", nil, "expanded" },
        { "Loot log", memory.lootLog, "memory.loot", nil, "selected" },
        { "Wishlist", memory.wishlist, "memory.wishlist", nil, "selected" },
        { "Ready checks", memory.readyChecks, "tools.readymemory", nil, "danger" },
        { "Cooldown ledger", memory.cooldownLedger, "tools.cooldowns", nil, "selected" },
        { "Gargul correlations", memory.gargulCorrelation, "tools.gargulcorrelation", nil, "expanded" },
        { "Resolved officer queue", memory.resolvedOfficerQueue, "tools.resolvedqueue", nil, "expanded" },
        { "Assignment acknowledgements", memory.assignmentAcknowledgements, "tools.assignmentack", nil, "expanded" },
        { "Officer Pack v3 imports", memory.officerPackV3, "tools.syncv3", nil, "expanded" },
        { "Officer changelog", memory.officerChangelog, "tools.changelog", nil, "expanded" },
        { "Regression simulator", memory.regressionSimulator, "tools.regression", nil, "danger" },
        { "Boss auto-fix queue", memory.dataAutoFixQueue, "tools.autofix", nil, "selected" },
        { "Assignment whiteboards", memory.assignmentWhiteboard, "tools.whiteboard", nil, "expanded" },
        { "Sync diff previews", memory.syncPackDiffs, "tools.syncdiff", nil, "expanded" },
        { "Social memory", memory.socialMemory, "tools.socialmemory", nil, "danger" },
        { "Capture goals", memory.captureGoals, "tools.capturegoals", nil, "danger" },
        { "Timer calibration", memory.timerCalibration, "tools.timercalibration", nil, "danger" },
        { "Observed ability timers", memory.observedAbilityTimers, "tools.timers", nil, "selected" },
        { "Special warning logs", memory.specialWarnings, "tools.timers", nil, "selected" },
        { "Mechanic calibration", memory.mechanicCalibration, "tools.timers", nil, "selected" },
        { "Encounter timer evidence", memory.encounterTimerEvidence, "tools.timelinebar", nil, "selected" },
        { "Officer custom timers", memory.customEncounterTimers, "tools.timers", nil, "selected" },
        { "Timer replay harness", memory.timerReplayHarness, "tools.timers", nil, "selected" },
        { "Timer noise autopilot", memory.timerNoiseAutopilot, "tools.timers", nil, "selected" },
        { "Wipe root causes", memory.wipeRootCauses, "tools.wipecauses", nil, "danger" },
        { "Boss data diff reviews", memory.bossDataDiffs, "tools.datadiffreview", nil, "selected" },
        { "Export snippets", memory.exportSnippets, "tools.externalexports", nil, "expanded" },
        { "Inspection queue", memory.inspectionQueue, "tools.inspectqueue", nil, "selected" },
        { "Mechanic ownership", memory.mechanicOwnership, "tools.ownershipmatrix", nil, "danger" },
        { "Farm automation", memory.farmAutomation, "tools.farmautomation", nil, "selected" },
        { "Improvement packs", memory.improvementPacks, "tools.improvementpack", nil, "danger" },
        { "Assignment conflicts", memory.assignmentConflicts, "tools.assignmentconflicts", nil, "danger" },
        { "Pull reality comparisons", memory.pullRealityComparisons, "tools.pullreality", nil, "danger" },
        { "Best kill replays", memory.bestKillReplays, "tools.bestkill", nil, "expanded" },
        { "Mechanic failure owners", memory.mechanicFailures, "tools.failureowners", nil, "danger" },
        { "Pull auto-gate", memory.pullAutoGate, "tools.pullgate", nil, "selected" },
        { "Loot upgrade previews", memory.lootUpgradePreview, "tools.lootupgradepreview", nil, "selected" },
        { "Boss source audits", memory.bossDataSourceAudit, "tools.sourceaudit", nil, "danger" },
        { "Autopilot v2", memory.autopilotV2, "tools.autopilotv2", nil, "selected" },
        { "Productivity", profile.productivity, "tools.commandfavorites", nil, "expanded" },
        { "Performance profiler", profile.productivity and profile.productivity.profiler, "tools.profiler", nil, "selected" },
        { "Character pulls", charDB.pullHistory, "tools.pullreplay", nil, "danger" },
        { "Live recorder", charDB.liveRecorder, "tools.recorder", nil, "muted" },
    }
    local rows = {}
    for _, section in ipairs(sections) do
        local bytes = estimateValueSize(section[2], {}, 0)
        table.insert(rows, {
            label = section[1],
            detail = formatBytes(bytes),
            state = bytes > 180000 and "danger" or section[5],
            routeId = section[3],
            params = section[4],
            bytes = bytes,
        })
    end
    table.sort(rows, function(left, right)
        return (left.bytes or 0) > (right.bytes or 0)
    end)
    local cacheRows = {}
    for _, row in ipairs(rows) do
        table.insert(cacheRows, row)
    end
    self.savedDataSizeRowsCache = {
        builtAt = currentTime(),
        rows = cacheRows,
    }
    while #rows > limit do table.remove(rows) end
    self:RecordProfilerProviderTiming("GetSavedDataSizeRows", profilerNowMs() - profilerStartedAt, "rows " .. tostring(#rows))
    return rows
end

function Addon:PruneSavedData(section)
    section = tostring(section or "safe"):lower()
    local memory = ensureMemory(self)
    local pruned = 0
    local function trimMap(map, order, keep)
        while #(order or {}) > keep do
            local key = table.remove(order)
            if key and map and map[key] then
                map[key] = nil
                pruned = pruned + 1
            end
        end
    end
    local function trimOldestFirstMap(map, order, keep)
        while #(order or {}) > keep do
            local key = table.remove(order, 1)
            if key and map and map[key] then
                map[key] = nil
                pruned = pruned + 1
            end
        end
    end
    if section == "ready" or section == "safe" then
        trimMap(memory.readyChecks.checks, memory.readyChecks.order, 25)
    end
    if section == "cooldowns" or section == "safe" then
        trimMap(memory.cooldownLedger.events, memory.cooldownLedger.order, 90)
    end
    if section == "gargul" or section == "safe" then
        trimOldestFirstMap(memory.gargulCorrelation.rows, memory.gargulCorrelation.order, 60)
    end
    if section == "imports" or section == "safe" then
        trimMap(memory.officerPackV2.imports, memory.officerPackV2.order, 8)
    end
    if section == "queue" or section == "safe" then
        trimMap(memory.resolvedOfficerQueue.items, memory.resolvedOfficerQueue.order, 120)
    end
    if section == "acks" or section == "safe" then
        trimMap(memory.assignmentAcknowledgements.acks, memory.assignmentAcknowledgements.order, 240)
    end
    if section == "packv3" or section == "safe" then
        trimMap(memory.officerPackV3.imports, memory.officerPackV3.order, 12)
    end
    if section == "watchdog" or section == "safe" then
        trimMap(memory.runtimeWatchdog.events, memory.runtimeWatchdog.order, 60)
    end
    if section == "trades" or section == "safe" then
        trimMap(memory.lootTradeSafety.rows, memory.lootTradeSafety.order, 60)
    end
    if section == "regression" or section == "safe" then
        trimMap(memory.regressionSimulator.results, memory.regressionSimulator.order, 60)
    end
    if section == "autofix" or section == "safe" then
        trimMap(memory.dataAutoFixQueue.suggestions, memory.dataAutoFixQueue.order, 100)
    end
    if section == "syncdiff" or section == "safe" then
        trimMap(memory.syncPackDiffs.previews, memory.syncPackDiffs.order, 8)
    end
    if section == "social" or section == "safe" then
        trimMap(memory.socialMemory.entries, memory.socialMemory.order, 180)
    end
    if section == "capture" or section == "safe" then
        trimMap(memory.captureGoals.snapshots, memory.captureGoals.order, 80)
    end
    if section == "timercal" or section == "safe" then
        trimMap(memory.timerCalibration.summaries, memory.timerCalibration.order, 80)
    end
    if section == "timers" or section == "safe" then
        trimMap(memory.observedAbilityTimers.timers, memory.observedAbilityTimers.order, 300)
        trimMap(memory.observedAbilityTimers.eventLog, memory.observedAbilityTimers.eventOrder, 500)
        trimMap(memory.specialWarnings.rows, memory.specialWarnings.order, 400)
        trimMap(memory.mechanicCalibration.events, memory.mechanicCalibration.eventOrder, 100)
        trimMap(memory.encounterTimerEvidence.rows, memory.encounterTimerEvidence.order, 500)
        trimMap(memory.encounterTimerDrift.rows, memory.encounterTimerDrift.order, 400)
        trimMap(memory.encounterTimerDrift.stats, memory.encounterTimerDrift.statOrder, 160)
        trimMap(memory.customEncounterTimers.definitions, memory.customEncounterTimers.order, 60)
        trimMap(memory.customEncounterTimers.history, memory.customEncounterTimers.historyOrder, 160)
        trimMap(memory.timerReplayHarness.reports, memory.timerReplayHarness.order, 80)
        trimMap(memory.timerNoiseAutopilot.recommendations, memory.timerNoiseAutopilot.order, 80)
    end
    if section == "wipecauses" or section == "safe" then
        trimMap(memory.wipeRootCauses.pulls, memory.wipeRootCauses.order, 40)
    end
    if section == "datadiff" or section == "safe" then
        trimMap(memory.bossDataDiffs.reviews, memory.bossDataDiffs.order, 80)
    end
    if section == "exports" or section == "safe" then
        trimMap(memory.exportSnippets.snippets, memory.exportSnippets.order, 12)
    end
    if section == "farmauto" or section == "safe" then
        trimMap(memory.farmAutomation.suggestions, memory.farmAutomation.order, 80)
    end
    if section == "improvementpack" or section == "safe" then
        trimMap(memory.improvementPacks.packs, memory.improvementPacks.order, 8)
    end
    if section == "assignmentconflicts" or section == "safe" then
        trimMap(memory.assignmentConflicts.results, memory.assignmentConflicts.order, 80)
    end
    if section == "pullreality" or section == "safe" then
        trimMap(memory.pullRealityComparisons.comparisons, memory.pullRealityComparisons.order, 60)
    end
    if section == "bestkill" or section == "safe" then
        trimMap(memory.bestKillReplays.replays, memory.bestKillReplays.order, 60)
    end
    if section == "failureowners" or section == "safe" then
        trimMap(memory.mechanicFailures.rows, memory.mechanicFailures.order, 60)
    end
    if section == "pullgate" or section == "safe" then
        trimMap(memory.pullAutoGate.evaluations, memory.pullAutoGate.order, 60)
    end
    if section == "lootupgrade" or section == "safe" then
        trimMap(memory.lootUpgradePreview.previews, memory.lootUpgradePreview.order, 24)
    end
    if section == "sourceaudit" or section == "safe" then
        trimMap(memory.bossDataSourceAudit.audits, memory.bossDataSourceAudit.order, 80)
    end
    if section == "profiler" or section == "safe" then
        local data = productivityData(self)
        data.profiler.events = {}
        data.profiler.order = {}
        data.profiler.routeStats = {}
        pruned = pruned + 1
    end
    if section == "tour" then
        memory.demoTour = { step = 1, completed = false, updatedAt = now() }
        pruned = pruned + 1
    end
    if (section == "pulls" or section == "safe") and self.charDB and self.charDB.pullHistory then
        while #self.charDB.pullHistory > 25 do
            table.remove(self.charDB.pullHistory, 1)
            pruned = pruned + 1
        end
    end
    self.savedDataSizeRowsCache = nil
    self:RecordOfficerChangelog("Saved data prune", "Section " .. section .. " pruned " .. tostring(pruned) .. " row(s).", "tools.datasize", nil, pruned > 0 and "selected" or "muted")
    return true, "Pruned " .. tostring(pruned) .. " saved-data row(s)."
end

local function defaultRaidLockRoutes(addon)
    local active = resolveEncounter(addon)
    local raidId = selectedRaidId(addon)
    return {
        { label = "Dashboard", routeId = "tools.officerdashboard", params = active and { encounterId = active.id, raidId = active.raidId } or (raidId and { raidId = raidId } or nil), state = "selected" },
        { label = "TODO", routeId = "tools.smarttodo", params = active and { encounterId = active.id, raidId = active.raidId } or (raidId and { raidId = raidId } or nil), state = "danger" },
        { label = "Gate", routeId = "tools.confidencegate", params = active and { encounterId = active.id } or nil, state = "danger" },
        { label = "Next 30", routeId = "tools.nextthirty", params = active and { encounterId = active.id } or nil, state = "selected" },
        { label = "Owners", routeId = "tools.ownershipmatrix", params = active and { encounterId = active.id } or nil, state = "danger" },
        { label = "Inspect", routeId = "tools.inspectqueue", params = raidId and { raidId = raidId } or nil, state = "selected" },
        { label = "Loot Session", routeId = "tools.lootsession", state = "expanded" },
        { label = "Timeline", routeId = "tools.raidtimeline", state = "expanded" },
        { label = "Risk", routeId = "tools.risk", state = "danger" },
        { label = "Cooldowns", routeId = "tools.cooldowns", params = active and { encounterId = active.id } or nil, state = "selected" },
    }
end

function Addon:SetRaidNightLockEnabled(enabled)
    local data = productivityData(self)
    data.raidNightLock.enabled = enabled == true
    self:RecordOfficerChangelog("Raid night lock", data.raidNightLock.enabled and "Enabled focused live route set." or "Disabled focused live route set.", "tools.raidlock", nil, data.raidNightLock.enabled and "selected" or "muted")
    return true, "Raid night lock " .. (data.raidNightLock.enabled and "enabled." or "disabled.")
end

function Addon:GetRaidNightLockRows(limit)
    local data = productivityData(self)
    local rows = {
        {
            label = "Raid night lock",
            detail = data.raidNightLock.enabled and "Enabled: use this focused route set during raid." or "Disabled: normal navigation is active.",
            state = data.raidNightLock.enabled and "selected" or "muted",
        },
    }
    local routes = #data.raidNightLock.routes > 0 and data.raidNightLock.routes or defaultRaidLockRoutes(self)
    for _, route in ipairs(routes) do
        local label, detail
        if self.GetRouteDescriptor then
            label, detail = self:GetRouteDescriptor(route.routeId, route.params)
        else
            label, detail = route.label, ""
        end
        table.insert(rows, {
            label = route.label or label,
            detail = detail,
            state = route.state or "expanded",
            routeId = route.routeId,
            params = route.params,
        })
    end
    limit = limit or 40
    while #rows > limit do table.remove(rows) end
    return rows
end

function Addon:GetGargulCorrelationRows(limit)
    local memory = ensureMemory(self)
    local rows = {}
    for index = #(memory.gargulCorrelation.order or {}), 1, -1 do
        local corr = memory.gargulCorrelation.rows[memory.gargulCorrelation.order[index]]
        if corr then
            table.insert(rows, {
                label = tostring(corr.itemName or corr.itemLink or corr.itemId or "Gargul award"),
                detail = tostring(shortName(corr.playerName)) .. " / roll " .. tostring(corr.roll or "unknown") .. " / " .. tostring(corr.rollSource or corr.source or "gargul") .. (corr.rollDelta and (" / delta " .. tostring(corr.rollDelta) .. "s") or ""),
                state = corr.confidence == "strong" and "expanded" or (corr.confidence == "medium" and "selected" or "muted"),
                routeId = corr.itemId and "tools.lootdecision" or "memory.loot",
                params = corr.itemId and { itemId = corr.itemId } or nil,
                itemId = corr.itemId,
                itemName = corr.itemName,
                itemLink = corr.itemLink,
                itemQuality = corr.itemQuality,
            })
        end
    end
    if #rows == 0 then
        table.insert(rows, routeRow("No Gargul correlations", "Import Gargul awards or let Gargul award events fire; matching rolls will be attached when available.", "memory.loot", nil, "muted"))
    end
    limit = limit or 80
    while #rows > limit do table.remove(rows) end
    return rows
end

function Addon:GetBenchRotationRows(raidQuery, limit)
    local memory = ensureMemory(self)
    local session = latestRaidSession(self)
    local rows = {}
    local candidates = {}
    for key, player in pairs(memory.players or {}) do
        local profile = self.GetRaidMemoryPlayerProfile and self:GetRaidMemoryPlayerProfile(player.name or key) or nil
        if profile and not profile.missing then
            local attendance = profile.attendedCount or 0
            local lootCount = player.lootCount or 0
            local recent = session and session.players and session.players[key]
            local score = attendance * 8 + lootCount * 6 + (recent and 10 or 0)
            if player.tag == "toxic" or player.tag == "avoid" then
                score = score + 20
            elseif player.tag == "reliable" or player.tag == "good" then
                score = score - 10
            end
            table.insert(candidates, {
                player = player,
                profile = profile,
                score = score,
                recent = recent,
            })
        end
    end
    table.sort(candidates, function(left, right)
        if left.score == right.score then
            return tostring(left.player.name) < tostring(right.player.name)
        end
        return left.score > right.score
    end)
    table.insert(rows, {
        label = "Bench rotation optimizer",
        detail = "Higher rows are fairer sit candidates based on attendance, loot received, latest attendance, and local risk tags.",
        state = #candidates > 0 and "selected" or "muted",
    })
    for index, candidate in ipairs(candidates) do
        if index > (limit or 40) then
            break
        end
        local player, profile = candidate.player, candidate.profile
        table.insert(rows, {
            label = shortName(player.name) .. " - bench score " .. tostring(math.floor(candidate.score + 0.5)),
            detail = "Attendance " .. tostring(profile.attendedCount or 0) .. "/" .. tostring(profile.totalSessions or 0) .. " / loot " .. tostring(player.lootCount or 0) .. " / tag " .. tostring(player.tag or "none") .. (candidate.recent and " / in latest raid" or " / not latest"),
            state = (player.tag == "toxic" or player.tag == "avoid") and "danger" or ((player.lootCount or 0) > 0 and "selected" or "expanded"),
            routeId = "memory.player",
            params = { playerName = player.name },
        })
    end
    if #rows == 1 then
        table.insert(rows, routeRow("No bench data", "Record raids and loot before bench fairness can be scored.", "memory.players", nil, "muted"))
    end
    return rows
end

function Addon:GetEncounterStrategySnapshot(encounterOrId)
    local encounter = resolveEncounter(self, encounterOrId)
    if not encounter then
        return nil
    end
    local strategy = self.GetSelectedStrategy and self:GetSelectedStrategy(encounter.id) or ""
    local note = self.GetCustomBossNote and self:GetCustomBossNote(encounter.id) or ""
    local assignments = self.charDB and self.charDB.rosterAssignments and self.charDB.rosterAssignments[encounter.id] or {}
    local assignmentCount = countMap(assignments)
    local signature = tostring(strategy) .. "|" .. tostring(note) .. "|" .. tostring(assignmentCount)
    return {
        encounterId = encounter.id,
        strategy = strategy,
        noteLength = tostring(note or ""):len(),
        assignmentCount = assignmentCount,
        signature = signature,
        capturedAt = now(),
    }
end

function Addon:GetBossStrategyHistoryRows(encounterOrId, limit)
    local encounter = resolveEncounter(self, encounterOrId)
    local groups = {}
    for _, pull in ipairs((self.charDB and self.charDB.pullHistory) or {}) do
        if not encounter or pull.encounterId == encounter.id then
            local snap = pull.strategySnapshot or {}
            local key = snap.signature or "unknown"
            local group = groups[key] or {
                signature = key,
                strategy = snap.strategy or "unknown",
                assignmentCount = snap.assignmentCount or 0,
                pulls = 0,
                kills = 0,
                wipes = 0,
                duration = 0,
                encounterId = pull.encounterId,
            }
            group.pulls = group.pulls + 1
            group.duration = group.duration + (tonumber(pull.duration) or 0)
            if pull.success then group.kills = group.kills + 1 else group.wipes = group.wipes + 1 end
            groups[key] = group
        end
    end
    local rows = {}
    for _, group in pairs(groups) do
        table.insert(rows, {
            label = tostring(group.strategy ~= "" and group.strategy or "Default strategy"),
            detail = "Pulls " .. tostring(group.pulls) .. " / kills " .. tostring(group.kills) .. " / wipes " .. tostring(group.wipes) .. " / assignments " .. tostring(group.assignmentCount) .. " / avg " .. formatDuration(group.pulls > 0 and group.duration / group.pulls or 0),
            state = group.wipes > group.kills and "danger" or (group.kills > 0 and "expanded" or "selected"),
            routeId = group.encounterId and "tools.pullreplay" or nil,
            params = group.encounterId and { encounterId = group.encounterId } or nil,
        })
    end
    table.sort(rows, function(left, right)
        return tostring(left.label) < tostring(right.label)
    end)
    if #rows == 0 then
        table.insert(rows, routeRow("No strategy pull history", "Future pulls will store selected strategy, boss note length, and assignment count at pull end.", "tools.pullreplay", encounter and { encounterId = encounter.id } or nil, "muted"))
    end
    limit = limit or 80
    while #rows > limit do table.remove(rows) end
    return rows
end

function Addon:GetPlayerAbsenceStreakRows(limit)
    local memory = ensureMemory(self)
    local rows = {}
    for key, player in pairs(memory.players or {}) do
        local attended, missed, currentKind, currentStreak = 0, 0, nil, 0
        for index = #(memory.sessionOrder or {}), 1, -1 do
            local session = memory.sessions[memory.sessionOrder[index]]
            if isRecordedRaidSession(self, session) then
                local wasIn = session.players and session.players[key]
                if wasIn then attended = attended + 1 else missed = missed + 1 end
                local kind = wasIn and "attended" or "missed"
                if not currentKind then
                    currentKind = kind
                    currentStreak = 1
                elseif currentKind == kind then
                    currentStreak = currentStreak + 1
                end
            end
        end
        if attended + missed > 0 then
            table.insert(rows, {
                label = shortName(player.name) .. " - " .. tostring(currentKind or "none") .. " streak " .. tostring(currentStreak),
                detail = "Attended " .. tostring(attended) .. " / missed " .. tostring(missed) .. " / tag " .. tostring(player.tag or "none") .. ".",
                state = currentKind == "missed" and currentStreak >= 2 and "danger" or (currentKind == "attended" and currentStreak >= 3 and "expanded" or "selected"),
                routeId = "memory.player",
                params = { playerName = player.name },
                streak = currentStreak,
            })
        end
    end
    table.sort(rows, function(left, right)
        if left.state == right.state then
            return (left.streak or 0) > (right.streak or 0)
        end
        return tostring(left.state) < tostring(right.state)
    end)
    if #rows == 0 then
        table.insert(rows, routeRow("No absence streaks", "Record at least one raid session before attendance streaks can be calculated.", "memory.sessions", nil, "muted"))
    end
    limit = limit or 100
    while #rows > limit do table.remove(rows) end
    return rows
end

function Addon:ConfirmWishlistEntry(playerName, itemValue)
    local itemId = itemIdFromValue(itemValue)
    local key
    if self.GetRaidMemoryPlayer then
        _, key = self:GetRaidMemoryPlayer(playerName)
    end
    if not itemId or not key then
        return false, "Usage: /coach wishconfirm <player> <item link or id>"
    end
    local memory = ensureMemory(self)
    local wishKey = key .. ":" .. tostring(itemId)
    local entry = memory.wishlist[wishKey]
    if not entry then
        return false, "Wishlist entry not found."
    end
    entry.confirmedAt = now()
    entry.updatedAt = now()
    self:RecordOfficerChangelog("Wishlist confirmed", shortName(playerName) .. " reconfirmed " .. tostring(entry.itemName or itemId) .. ".", "tools.wishlistaging", nil, "expanded")
    return true, "Wishlist entry confirmed for " .. shortName(playerName) .. "."
end

function Addon:GetWishlistAgingRows(limit)
    local memory = ensureMemory(self)
    local rows = {}
    for _, key in ipairs(memory.wishlistOrder or {}) do
        local wish = memory.wishlist[key]
        if wish then
            local last = wish.confirmedAt or wish.updatedAt or wish.addedAt
            local ageDays = last and math.floor((now() - last) / 86400) or 999
            table.insert(rows, {
                label = shortName(wish.playerName) .. " - " .. tostring(wish.itemName or wish.itemId),
                detail = "Age " .. tostring(ageDays) .. " day(s) / priority " .. tostring(wish.priority or "Want") .. " / note " .. tostring(wish.note or ""),
                state = ageDays >= 45 and "danger" or (ageDays >= 21 and "selected" or "expanded"),
                routeId = "tools.whoneeds",
                params = { itemId = wish.itemId },
                itemId = wish.itemId,
                itemName = wish.itemName,
                itemLink = wish.itemLink,
                ageDays = ageDays,
            })
        end
    end
    table.sort(rows, function(left, right)
        return (left.ageDays or 0) > (right.ageDays or 0)
    end)
    if #rows == 0 then
        table.insert(rows, routeRow("No wishlist aging data", "Add wishlist entries before aging can flag stale soft reserves.", "memory.wishlist", nil, "muted"))
    end
    limit = limit or 100
    while #rows > limit do table.remove(rows) end
    return rows
end

function Addon:GetEncounterEvidenceV2Rows(raidQuery, encounterOrId, limit)
    local encounter = resolveEncounter(self, encounterOrId)
    local raidId = selectedRaidId(self, raidQuery)
    local bosses = encounter and { encounter } or (raidId and self:GetBossesForRaid(raidId) or {})
    local rows = {}
    for _, boss in ipairs(bosses) do
        local validations, observed, missingSpell, abilities = 0, 0, 0, #(boss.abilities or {})
        for _, ability in ipairs(boss.abilities or {}) do
            local validation = self.GetContentValidation and self:GetContentValidation(boss.id, ability.id or ability.name) or nil
            if validation then validations = validations + 1 end
            if not ability.spellId and not ability.spellIds then missingSpell = missingSpell + 1 end
            for _, pull in ipairs((self.charDB and self.charDB.pullHistory) or {}) do
                if pull.encounterId == boss.id and pull.damageByAbility and pull.damageByAbility[ability.id] then
                    observed = observed + 1
                    break
                end
            end
        end
        local lootRows = self.GetEncounterLootRows and self:GetEncounterLootRows(boss, 80) or {}
        local score = 30
        score = score + math.min(25, validations * 5)
        score = score + math.min(20, observed * 4)
        score = score + (missingSpell == 0 and 15 or 0)
        score = score + (#lootRows > 0 and 10 or 0)
        score = math.min(100, score)
        table.insert(rows, {
            label = boss.name .. " evidence " .. tostring(score) .. "/100",
            detail = "Abilities " .. tostring(abilities) .. " / validated " .. tostring(validations) .. " / observed " .. tostring(observed) .. " / missing spell IDs " .. tostring(missingSpell) .. " / loot " .. tostring(#lootRows) .. ".",
            state = score < 60 and "danger" or (score < 85 and "selected" or "expanded"),
            routeId = "tools.evidencev2",
            params = { encounterId = boss.id, raidId = boss.raidId },
            score = score,
        })
    end
    if #rows == 0 then
        table.insert(rows, routeRow("No evidence scope", "Choose a raid or boss to inspect encounter evidence badges.", "raids.home", nil, "muted"))
    end
    table.sort(rows, function(left, right)
        return (left.score or 0) < (right.score or 0)
    end)
    limit = limit or 100
    while #rows > limit do table.remove(rows) end
    return rows
end

function Addon:SetCommandFavoriteSlot(slot, routeId, params)
    slot = tonumber(slot)
    if not slot or slot < 1 or slot > 8 then
        return false, "Use a command favorite slot from 1 to 8."
    end
    if not routeId or routeId == "" then
        return false, "Provide a route id."
    end
    local data = productivityData(self)
    local label, detail
    if self.GetRouteDescriptor then
        label, detail = self:GetRouteDescriptor(routeId, params)
    else
        label, detail = routeId, ""
    end
    data.commandFavorites.slots[tostring(slot)] = {
        slot = slot,
        routeId = routeId,
        params = copyRouteParams(params),
        label = label,
        detail = detail,
        updatedAt = now(),
    }
    self:RecordOfficerChangelog("Command favorite", "Slot " .. tostring(slot) .. " set to " .. tostring(label) .. ".", "tools.commandfavorites", nil, "expanded")
    return true, "Command favorite slot " .. tostring(slot) .. " set to " .. tostring(label) .. "."
end

function Addon:ClearCommandFavoriteSlot(slot)
    slot = tonumber(slot)
    if not slot or slot < 1 or slot > 8 then
        return false, "Use a command favorite slot from 1 to 8."
    end
    local data = productivityData(self)
    data.commandFavorites.slots[tostring(slot)] = nil
    self:RecordOfficerChangelog("Command favorite cleared", "Slot " .. tostring(slot) .. " cleared.", "tools.commandfavorites", nil, "muted")
    return true, "Command favorite slot " .. tostring(slot) .. " cleared."
end

function Addon:OpenCommandFavoriteSlot(slot)
    slot = tonumber(slot)
    if not slot or slot < 1 or slot > 8 then
        return false, "Use a command favorite slot from 1 to 8."
    end
    local data = productivityData(self)
    local fav = data.commandFavorites.slots[tostring(slot)]
    if not fav or not fav.routeId then
        return false, "Command favorite slot " .. tostring(slot) .. " is empty."
    end
    if self.NavigateToRoute then
        self:NavigateToRoute(fav.routeId, fav.params)
    end
    return true, "Opened command favorite slot " .. tostring(slot) .. "."
end

function Addon:GetCommandFavoriteRows(limit)
    local data = productivityData(self)
    local rows = {}
    for slot = 1, 8 do
        local fav = data.commandFavorites.slots[tostring(slot)]
        if fav then
            table.insert(rows, {
                label = tostring(slot) .. ". " .. tostring(fav.label or fav.routeId),
                detail = tostring(fav.detail or "") .. " / updated " .. formatDate(fav.updatedAt),
                state = "selected",
                routeId = fav.routeId,
                params = fav.params,
            })
        else
            table.insert(rows, {
                label = tostring(slot) .. ". Empty",
                detail = "Use recent or pinned routes to fill this command favorite slot.",
                state = "muted",
                routeId = "tools.commandfavorites",
            })
        end
    end
    addRowsWithPrefix(rows, self.GetRouteFavoriteRows and self:GetRouteFavoriteRows(8) or {}, "Pinned candidate: ", 8)
    addRowsWithPrefix(rows, self.GetRecentRouteRows and self:GetRecentRouteRows(8) or {}, "Recent candidate: ", 8)
    limit = limit or 40
    while #rows > limit do table.remove(rows) end
    return rows
end

function Addon:SetAutoOpenLootDecisionEnabled(enabled)
    local data = productivityData(self)
    data.autoOpenLootDecision.enabled = enabled == true
    data.autoOpenLootDecision.userConfigured = true
    self:RecordOfficerChangelog("Loot decision queue", data.autoOpenLootDecision.enabled and "Enabled loot-decision queue logging for tracked awards." or "Disabled loot-decision queue logging.", "tools.autolootdecision", nil, data.autoOpenLootDecision.enabled and "selected" or "muted")
    return true, data.autoOpenLootDecision.enabled and "Loot decision awards will be queued, not auto-opened." or "Loot decision queue disabled."
end

function Addon:MaybeAutoOpenLootDecision(entry)
    if type(entry) ~= "table" or not entry.itemId then
        return false, "No tracked item."
    end
    local data = productivityData(self)
    local memory = ensureMemory(self)
    local key = tostring(entry.key or (tostring(entry.itemId) .. ":" .. tostring(entry.timestamp or now())))
    local intel = self.lootByItemId and self.lootByItemId[tonumber(entry.itemId)] or nil
    local qualityRank = itemQualityRank(entry.itemQuality or entry.quality)
    local qualityLabel = entry.itemQuality or entry.quality
    if not qualityRank and intel then
        qualityRank = itemQualityRank(intel.quality)
        qualityLabel = intel.quality
    end
    if not qualityRank then
        local linkRank, linkQuality = itemQualityRankFromLink(entry.itemLink)
        qualityRank = linkRank
        qualityLabel = linkQuality or qualityLabel
    end
    if not qualityRank and GetItemInfo then
        local ok, _, _, itemQuality = pcall(GetItemInfo, entry.itemLink or entry.itemId)
        if ok then
            qualityRank = itemQualityRank(itemQuality)
            qualityLabel = itemQuality or qualityLabel
        end
    end
    if not qualityRank or qualityRank < 4 then
        return false, "Loot decision ignored for non-epic item."
    end
    local rowKey = recordKey("lootopen")
    memory.lootDecisionOpens.rows[rowKey] = {
        key = rowKey,
        lootKey = entry.key,
        itemId = entry.itemId,
        itemName = entry.itemName,
        itemLink = entry.itemLink,
        itemQuality = qualityLabel or entry.itemQuality,
        playerName = entry.playerName,
        timestamp = now(),
        autoOpened = false,
        queuedOnly = false,
    }
    table.insert(memory.lootDecisionOpens.order, 1, rowKey)
    capOrderedMap(memory.lootDecisionOpens.rows, memory.lootDecisionOpens.order, 80)

    if data.autoOpenLootDecision.enabled == false then
        memory.lootDecisionOpens.rows[rowKey].queueDisabled = true
        return false, "Loot decision queue is disabled."
    end
    if data.autoOpenLootDecision.lastOpenedKey == key and data.autoOpenLootDecision.lastOpenedAt and now() - data.autoOpenLootDecision.lastOpenedAt < 20 then
        memory.lootDecisionOpens.rows[rowKey].duplicateQueue = true
        return false, "Loot decision already queued recently."
    end
    data.autoOpenLootDecision.lastOpenedKey = key
    data.autoOpenLootDecision.lastOpenedAt = now()
    memory.lootDecisionOpens.rows[rowKey].queuedOnly = true
    memory.lootDecisionOpens.rows[rowKey].queuedAt = now()
    return true, "Queued loot decision for " .. tostring(entry.itemName or entry.itemId) .. "."
end

local function pendingLootDecisionRows(addon, limit)
    local memory = ensureMemory(addon)
    local rows = {}
    for _, key in ipairs(memory.lootDecisionOpens.order or {}) do
        local entry = memory.lootDecisionOpens.rows[key]
        if entry and entry.queuedOnly and not entry.reviewedAt and not entry.blockedByQuality and not entry.queueDisabled and not entry.duplicateQueue then
            table.insert(rows, {
                label = tostring(entry.itemName or entry.itemLink or entry.itemId or "Queued loot"),
                detail = "Winner " .. tostring(shortName(entry.playerName)) .. " / queued " .. formatDate(entry.queuedAt or entry.timestamp) .. " / review after the pull.",
                state = "selected",
                routeId = "tools.lootdecision",
                params = { itemId = entry.itemId, itemValue = entry.itemLink or entry.itemId },
                itemId = entry.itemId,
                itemName = entry.itemName,
                itemLink = entry.itemLink,
                itemQuality = entry.itemQuality,
                timestamp = entry.queuedAt or entry.timestamp,
                queueKey = key,
            })
        end
        if limit and #rows >= limit then
            break
        end
    end
    return rows
end

function Addon:GetPendingLootDecisionSummary()
    local rows = pendingLootDecisionRows(self)
    local latest = rows[1]
    return {
        count = #rows,
        latestLabel = latest and latest.label or nil,
        latestItemId = latest and latest.itemId or nil,
        latestItemLink = latest and latest.itemLink or nil,
        latestWinner = latest and latest.detail or nil,
    }
end

function Addon:GetPendingLootDecisionRows(limit)
    local rows = pendingLootDecisionRows(self, limit)
    if #rows == 0 then
        return {}
    end
    local summary = self:GetPendingLootDecisionSummary()
    table.insert(rows, 1, routeRow("Review queued loot", tostring(summary.count or #rows) .. " pending epic award(s). Click through after the pull; no combat dialog is opened automatically.", "tools.autolootdecision", nil, "selected"))
    while limit and #rows > limit do
        table.remove(rows)
    end
    return rows
end

function Addon:MarkLootDecisionQueueReviewed()
    local memory = ensureMemory(self)
    local reviewedAt = now()
    local count = 0
    for _, entry in pairs(memory.lootDecisionOpens.rows or {}) do
        if entry and entry.queuedOnly and not entry.reviewedAt and not entry.blockedByQuality and not entry.queueDisabled and not entry.duplicateQueue then
            entry.reviewedAt = reviewedAt
            count = count + 1
        end
    end
    self:RecordOfficerChangelog("Loot queue reviewed", tostring(count) .. " queued loot decision(s) marked reviewed.", "tools.autolootdecision", nil, count > 0 and "expanded" or "muted")
    return true, tostring(count) .. " queued loot decision(s) marked reviewed."
end

function Addon:GetAutoOpenLootDecisionRows(limit)
    local data = productivityData(self)
    local memory = ensureMemory(self)
    local pending = self:GetPendingLootDecisionSummary()
    local rows = {
        {
            label = "Loot decision queue",
            detail = (data.autoOpenLootDecision.enabled ~= false and "Queue only: fresh tracked awards are captured here, but the main dialog never opens automatically." or "Disabled: awards are still recorded in raid memory, and no page is opened.") .. " Pending review: " .. tostring(pending.count or 0) .. ".",
            state = (pending.count or 0) > 0 and "selected" or (data.autoOpenLootDecision.enabled ~= false and "expanded" or "muted"),
        },
    }
    for _, key in ipairs(memory.lootDecisionOpens.order or {}) do
        local entry = memory.lootDecisionOpens.rows[key]
        if entry then
            local status = "logged only"
            local state = "selected"
            if entry.reviewedAt then
                status = "reviewed " .. formatDate(entry.reviewedAt)
                state = "expanded"
            elseif entry.autoOpened then
                status = "opened"
                state = "expanded"
            elseif entry.queuedOnly then
                status = "queued"
                state = "selected"
            elseif entry.queueDisabled then
                status = "logged; queue disabled"
                state = "muted"
            elseif entry.duplicateQueue then
                status = "duplicate suppressed"
                state = "muted"
            elseif entry.blockedByCombat then
                status = "blocked by combat"
                state = "danger"
            elseif entry.blockedByQuality then
                status = "non-epic/uncached quality"
                state = "muted"
            end
            table.insert(rows, {
                label = tostring(entry.itemName or entry.itemLink or entry.itemId or "Loot award"),
                detail = formatDate(entry.timestamp) .. " / winner " .. tostring(shortName(entry.playerName)) .. " / " .. status,
                state = state,
                routeId = "tools.lootdecision",
                params = { itemId = entry.itemId, itemValue = entry.itemLink or entry.itemId },
                itemId = entry.itemId,
                itemName = entry.itemName,
                itemLink = entry.itemLink,
                itemQuality = entry.itemQuality,
            })
        end
    end
    if #rows == 1 then
        table.insert(rows, routeRow("No queued loot decisions yet", "Record a Gargul or loot-chat award and it will appear here without opening the main dialog.", "tools.gargulcorrelation", nil, "muted"))
    end
    limit = limit or 80
    while #rows > limit do table.remove(rows) end
    return rows
end

function Addon:GetRaidFlowAutopilotRows(raidQuery, encounterOrId, limit)
    local encounter = resolveEncounter(self, encounterOrId)
    local raidId = (encounter and encounter.raidId) or selectedRaidId(self, raidQuery)
    local raid = self.raids and self.raids[raidId]
    local session = latestRaidSession(self)
    local rows = {
        routeRow("Raid flow autopilot", raid and ("Current flow target: " .. tostring(raid.name)) or "Choose or enter a supported raid to build the flow.", "tools.raidautopilot", raidId and { raidId = raidId } or nil, raidId and "selected" or "muted"),
        routeRow("1. Lock live navigation", "Open the focused raid-night route set before the first pull.", "tools.raidlock", nil, "selected"),
        routeRow("2. Scan roster health", "Refresh roster, tags, bench pressure, absences, gear warnings, and no-loot pressure.", "tools.rosterhealth", nil, "danger"),
        routeRow("3. Plan the next boss", encounter and ("Prepare " .. tostring(encounter.name)) or "Open confidence gate for current or selected boss.", "tools.confidencegate", encounter and { encounterId = encounter.id } or nil, encounter and "danger" or "muted"),
        routeRow("4. Show live callouts", "Use the compact boss callout board for current phase/ability reminders.", "tools.calloutboard", encounter and { encounterId = encounter.id } or nil, encounter and "selected" or "muted"),
        routeRow("5. Resolve current loot", "Open current-drop workflow and queued loot decisions.", "tools.autolootdecision", nil, "expanded"),
        routeRow("6. Review after each pull", "Use pull autopsy, timeline replay, and smart TODO to pick the next action.", "tools.pullautopsy", encounter and { encounterId = encounter.id } or nil, "danger"),
        routeRow("7. Close with recap", "Generate officer recap and list no-loot players before raid ends.", "tools.officerrecap", session and { sessionId = session.id } or nil, "selected"),
    }
    addRowsWithPrefix(rows, self.GetPendingLootDecisionRows and self:GetPendingLootDecisionRows(4) or {}, "Loot Queue: ", 4)
    addRowsWithPrefix(rows, self.GetSmartTodoRows and self:GetSmartTodoRows(raidId, encounter, 6) or {}, "TODO: ", 6)
    addRowsWithPrefix(rows, self.GetProgressionWeaknessRows and self:GetProgressionWeaknessRows(raidId, 5) or {}, "Weakness: ", 5)
    limit = limit or 80
    while #rows > limit do table.remove(rows) end
    return rows
end

function Addon:SaveStrategyVersion(raidQuery, note)
    local raidId = selectedRaidId(self, raidQuery)
    local raid = self.raids and self.raids[raidId]
    if not raid then
        return false, "Choose a raid before saving a strategy version."
    end
    local memory = ensureMemory(self)
    local key = recordKey("strategy")
    local bossCount, assignmentCount, noteCount = 0, 0, 0
    for _, encounter in ipairs(self:GetBossesForRaid(raidId) or {}) do
        bossCount = bossCount + 1
        assignmentCount = assignmentCount + tableCount(self.charDB and self.charDB.rosterAssignments and self.charDB.rosterAssignments[encounter.id] or {})
        local bossNote = self.GetCustomBossNote and self:GetCustomBossNote(encounter.id) or ""
        if bossNote and bossNote ~= "" then
            noteCount = noteCount + 1
        end
    end
    memory.strategyVersions.versions[key] = {
        key = key,
        raidId = raidId,
        raidName = raid.name,
        signature = buildStrategySignature(self, raidId),
        bossCount = bossCount,
        assignmentCount = assignmentCount,
        noteCount = noteCount,
        note = tostring(note or ""),
        savedAt = now(),
    }
    table.insert(memory.strategyVersions.order, 1, key)
    capOrderedMap(memory.strategyVersions.versions, memory.strategyVersions.order, 80)
    self:RecordOfficerChangelog("Strategy version saved", tostring(raid.name) .. " / assignments " .. tostring(assignmentCount) .. ".", "tools.strategyversions", { raidId = raidId }, "expanded")
    return true, "Saved strategy version for " .. tostring(raid.name) .. "."
end

function Addon:GetStrategyVersionRows(raidQuery, limit)
    local raidId = selectedRaidId(self, raidQuery)
    local memory = ensureMemory(self)
    local currentSignature = raidId and buildStrategySignature(self, raidId) or nil
    local rows = {}
    for _, key in ipairs(memory.strategyVersions.order or {}) do
        local version = memory.strategyVersions.versions[key]
        if version and (not raidId or version.raidId == raidId) then
            local current = currentSignature and version.signature == currentSignature
            table.insert(rows, {
                label = tostring(version.raidName or version.raidId) .. " - " .. formatDate(version.savedAt),
                detail = "Bosses " .. tostring(version.bossCount or 0) .. " / assignments " .. tostring(version.assignmentCount or 0) .. " / notes " .. tostring(version.noteCount or 0) .. (version.note ~= "" and (" / " .. version.note) or "") .. (current and " / matches current" or " / drifted"),
                state = current and "expanded" or "selected",
                routeId = "tools.strategyapproval",
                params = { raidId = version.raidId },
            })
        end
    end
    if #rows == 0 then
        table.insert(rows, routeRow("No saved strategy versions", "Save a version after assignments and boss notes are ready; future pulls can be compared against it.", "tools.strategyversions", raidId and { raidId = raidId } or nil, "muted"))
    end
    limit = limit or 80
    while #rows > limit do table.remove(rows) end
    return rows
end

function Addon:GetRosterHealthRows(limit)
    local rows = {}
    addRowsWithPrefix(rows, self.GetCurrentRaidWarningRows and self:GetCurrentRaidWarningRows(12) or {}, "Warning: ", 12)
    addRowsWithPrefix(rows, self.GetPlayerAbsenceStreakRows and self:GetPlayerAbsenceStreakRows(12) or {}, "Attendance: ", 12)
    addRowsWithPrefix(rows, self.GetBenchRotationRows and self:GetBenchRotationRows(nil, 12) or {}, "Bench: ", 12)
    local session = latestRaidSession(self)
    for _, player in ipairs(self.GetRaidMemorySessionNoLootPlayers and self:GetRaidMemorySessionNoLootPlayers(session, 12) or {}) do
        table.insert(rows, {
            label = "No loot pressure: " .. shortName(player.displayName or player.name),
            detail = "Latest recorded raid has no tracked item for this player.",
            state = "selected",
            routeId = "memory.player",
            params = { playerName = player.name },
        })
    end
    if #rows == 0 then
        table.insert(rows, routeRow("No roster health data", "Record a raid roster or import recent Gargul loot to populate roster health.", "memory.home", nil, "muted"))
    end
    limit = limit or 120
    while #rows > limit do table.remove(rows) end
    return rows
end

function Addon:GetGearChangeHistoryRows(playerName, limit)
    local memory = ensureMemory(self)
    local rows = {}
    if not playerName or tostring(playerName) == "" then
        for _, player in pairs(memory.players or {}) do
            if player.gearHistory and #player.gearHistory > 0 then
                table.insert(rows, {
                    label = shortName(player.name or player.displayName),
                    detail = tostring(#player.gearHistory) .. " saved gear snapshot(s); latest " .. formatDate(player.lastGearCapturedAt),
                    state = #player.gearHistory >= 2 and "selected" or "expanded",
                    routeId = "tools.gearchanges",
                    params = { playerName = player.name or player.displayName },
                })
            end
        end
        table.sort(rows, function(left, right)
            return tostring(left.label) < tostring(right.label)
        end)
        if #rows == 0 then
            table.insert(rows, routeRow("No gear history", "Inspect or record raid members to capture hoverable latest gear snapshots.", "tools.gearaudit", nil, "muted"))
        end
        return rows
    end

    local profile = self.GetRaidMemoryPlayerProfile and self:GetRaidMemoryPlayerProfile(playerName) or nil
    local player = profile and profile.player
    if not player then
        return { routeRow("Player not found", "Open a player profile or record the raid roster first.", "memory.players", nil, "muted") }
    end
    local history = player.gearHistory or {}
    table.insert(rows, {
        label = shortName(player.name or playerName) .. " gear history",
        detail = tostring(#history) .. " retained snapshot(s); latest " .. formatDate(player.lastGearCapturedAt),
        state = #history >= 2 and "selected" or "muted",
        routeId = "memory.player",
        params = { playerName = player.name or playerName },
    })
    if #history < 2 then
        table.insert(rows, routeRow("No previous snapshot", "Capture this player again on another raid to compare changed slots.", "tools.gearaudit", { playerName = player.name or playerName }, "muted"))
        return rows
    end

    local latest, previous = history[1], history[2]
    local previousBySlot = {}
    for _, item in ipairs(previous.items or {}) do
        previousBySlot[item.slotId or item.slotName] = item
    end
    for _, item in ipairs(latest.items or {}) do
        local slotKey = item.slotId or item.slotName
        local old = previousBySlot[slotKey]
        if not old or tonumber(old.itemId) ~= tonumber(item.itemId) or tostring(old.enchantId or "") ~= tostring(item.enchantId or "") or table.concat(old.gemIds or {}, ":") ~= table.concat(item.gemIds or {}, ":") then
            table.insert(rows, {
                label = tostring(item.slotName or "Slot") .. ": " .. tostring(item.itemName or item.itemLink or item.itemId),
                detail = "Previous " .. tostring(old and (old.itemName or old.itemLink or old.itemId) or "empty") .. " / captured " .. formatDate(latest.capturedAt),
                state = old and "selected" or "expanded",
                routeId = "memory.player",
                params = { playerName = player.name or playerName },
                itemId = item.itemId,
                itemName = item.itemName,
                itemLink = item.itemLink,
            })
        end
    end
    if #rows == 1 then
        table.insert(rows, routeRow("No slot changes", "Latest two gear snapshots match by item, enchant, and gems.", "memory.player", { playerName = player.name or playerName }, "expanded"))
    end
    limit = limit or 80
    while #rows > limit do table.remove(rows) end
    return rows
end

function Addon:GetBossPullAutopsyRows(encounterOrId, limit)
    local encounter = resolveEncounter(self, encounterOrId)
    local rows = {}
    local history = self.charDB and self.charDB.pullHistory or {}
    local pull
    for index = #history, 1, -1 do
        local candidate = history[index]
        if candidate and (not encounter or candidate.encounterId == encounter.id) then
            pull = candidate
            break
        end
    end
    if not pull then
        return { routeRow("No pull autopsy yet", "Record a pull or wipe to build deaths, damage, strategy, and timeline evidence.", "tools.pullreplay", encounter and { encounterId = encounter.id } or nil, "muted") }
    end
    local pullEncounter = pull.encounterId and self:GetEncounter(pull.encounterId) or encounter
    table.insert(rows, {
        label = tostring(pullEncounter and pullEncounter.name or pull.encounterId or "Pull") .. " - " .. (pull.success and "kill" or "wipe"),
        detail = "Duration " .. formatDuration(pull.duration) .. " / deaths " .. tostring(#(pull.deaths or {})) .. " / avoidable groups " .. tostring(tableCount(pull.avoidable or {})),
        state = pull.success and "expanded" or "danger",
        routeId = "tools.pullreplay",
        params = pull.encounterId and { encounterId = pull.encounterId } or nil,
    })
    local snapshot = pull.strategySnapshot
    if snapshot then
        table.insert(rows, {
            label = "Strategy snapshot",
            detail = "Strategy " .. tostring(snapshot.strategy ~= "" and snapshot.strategy or "default") .. " / assignments " .. tostring(snapshot.assignmentCount or 0) .. " / boss note length " .. tostring(snapshot.noteLength or 0),
            state = "selected",
            routeId = "tools.strategyhistory",
            params = pull.encounterId and { encounterId = pull.encounterId } or nil,
        })
    end
    for _, death in ipairs(pull.deaths or {}) do
        table.insert(rows, {
            label = "Death: " .. shortName(death.name or death.destName or "unknown"),
            detail = tostring(death.spellName or death.sourceName or "unknown cause") .. " at " .. formatDuration((death.time or pull.endedAt or 0) - (pull.startedAt or death.time or 0)),
            state = "danger",
            routeId = death.name and "memory.player" or nil,
            params = death.name and { playerName = death.name } or nil,
        })
    end
    for abilityId, count in pairs(pull.avoidable or {}) do
        table.insert(rows, {
            label = "Avoidable: " .. tostring(abilityId),
            detail = tostring(count) .. " repeated avoidable hit(s).",
            state = "danger",
            routeId = "tools.deathchain",
        })
    end
    addRowsWithPrefix(rows, self.GetBossStrategyHistoryRows and self:GetBossStrategyHistoryRows(pullEncounter, 5) or {}, "History: ", 5)
    limit = limit or 100
    while #rows > limit do table.remove(rows) end
    return rows
end

function Addon:GetLootDramaPreventionRows(itemValue, limit)
    local itemId = itemIdFromValue(itemValue)
    if not itemId then
        local memory = ensureMemory(self)
        for index = #(memory.lootOrder or {}), 1, -1 do
            local entry = memory.lootLog[memory.lootOrder[index]]
            if entry and entry.itemId then
                itemId = entry.itemId
                break
            end
        end
    end
    if not itemId then
        return { routeRow("No item selected", "Click a loot icon or import Gargul awards to run loot drama prevention.", "tools.lootbrowser", nil, "muted") }
    end
    local rows = {}
    addRowsWithPrefix(rows, self.GetLootDecisionRows and self:GetLootDecisionRows(itemId) or {}, "", 8)
    addRowsWithPrefix(rows, self.GetWhoNeedsThisRows and self:GetWhoNeedsThisRows(itemId, 20) or {}, "Need: ", 20)
    addRowsWithPrefix(rows, self.GetLootCouncilSessionRows and self:GetLootCouncilSessionRows(itemId, 10) or {}, "Council: ", 10)
    local winners = self.GetRaidMemoryItemWinners and self:GetRaidMemoryItemWinners(itemId, 20) or {}
    if #winners > 0 then
        for _, winner in ipairs(winners) do
            table.insert(rows, {
                label = "Previous winner: " .. shortName(winner.playerName),
                detail = formatDate(winner.timestamp) .. tostring(winner.bossName and (" / " .. winner.bossName) or ""),
                state = "selected",
                routeId = "memory.player",
                params = { playerName = winner.playerName },
            })
        end
    else
        table.insert(rows, routeRow("No previous winner", "No tracked winner for this item yet; decision can prioritize wishlist and attendance.", "tools.whoneeds", { itemId = itemId }, "expanded"))
    end
    limit = limit or 100
    while #rows > limit do table.remove(rows) end
    return rows
end

function Addon:GetRaidSplitPlannerRows(raidQuery, limit)
    local raidId = selectedRaidId(self, raidQuery)
    local session = latestRaidSession(self)
    local memory = ensureMemory(self)
    local candidates = {}
    if session and session.playerOrder and #session.playerOrder > 0 then
        for _, key in ipairs(session.playerOrder) do
            local player = memory.players[key] or (session.players and session.players[key])
            if player then
                table.insert(candidates, player)
            end
        end
    else
        for _, player in pairs(memory.players or {}) do
            table.insert(candidates, player)
        end
    end
    table.sort(candidates, function(left, right)
        local leftScore = (tonumber(left.lootCount) or 0) * 3 + (left.tag == "toxic" and 20 or left.tag == "avoid" and 10 or 0)
        local rightScore = (tonumber(right.lootCount) or 0) * 3 + (right.tag == "toxic" and 20 or right.tag == "avoid" and 10 or 0)
        if leftScore == rightScore then
            return tostring(left.name or left.displayName) < tostring(right.name or right.displayName)
        end
        return leftScore > rightScore
    end)
    local splitStats = {
        A = { count = 0, loot = 0, classes = {} },
        B = { count = 0, loot = 0, classes = {} },
    }
    local rows = {
        routeRow("Raid split planner", "Alternates high-loot/tagged players across Split A and B, then shows class and loot balance.", "tools.raidplanner", raidId and { raidId = raidId } or nil, #candidates > 0 and "selected" or "muted"),
    }
    for index, player in ipairs(candidates) do
        local split = (splitStats.A.loot <= splitStats.B.loot and "A" or "B")
        if index % 2 == 0 and splitStats.A.count ~= splitStats.B.count then
            split = splitStats.A.count < splitStats.B.count and "A" or "B"
        end
        local stats = splitStats[split]
        stats.count = stats.count + 1
        stats.loot = stats.loot + (tonumber(player.lootCount) or 0)
        stats.classes[player.classFile or "UNKNOWN"] = (stats.classes[player.classFile or "UNKNOWN"] or 0) + 1
        table.insert(rows, {
            label = "Split " .. split .. ": " .. shortName(player.name or player.displayName),
            detail = tostring(player.classFile or "Unknown class") .. " / loot " .. tostring(player.lootCount or 0) .. " / tag " .. tostring(player.tag or "none"),
            state = (player.tag == "toxic" or player.tag == "avoid") and "danger" or "expanded",
            routeId = "memory.player",
            params = { playerName = player.name or player.displayName },
        })
    end
    rows[1].detail = rows[1].detail .. " Split A " .. tostring(splitStats.A.count) .. " player(s), loot " .. tostring(splitStats.A.loot) .. " / Split B " .. tostring(splitStats.B.count) .. " player(s), loot " .. tostring(splitStats.B.loot) .. "."
    if #candidates == 0 then
        table.insert(rows, routeRow("No roster to split", "Record a raid roster before split planning.", "memory.home", nil, "muted"))
    end
    limit = limit or 100
    while #rows > limit do table.remove(rows) end
    return rows
end

function Addon:GetOfficerRecapWriterRows(sessionId, limit)
    local session = latestStoredSession(self, sessionId)
    local rows = {}
    if not session then
        return { routeRow("No officer recap", "Record a raid before writing the officer recap.", "memory.sessions", nil, "muted") }
    end
    addRowsWithPrefix(rows, self.GetAutoRaidRecapRows and self:GetAutoRaidRecapRows(session.id, 30) or {}, "", 30)
    for index, line in ipairs(self.GetRaidExportLines and self:GetRaidExportLines("discord") or {}) do
        if index <= 12 then
            table.insert(rows, {
                label = "Discord line " .. tostring(index),
                detail = tostring(line),
                state = "expanded",
                routeId = "memory.export",
                params = { sessionId = session.id, format = "discord" },
            })
        end
    end
    for _, noLoot in ipairs(self.GetRaidMemorySessionNoLootPlayers and self:GetRaidMemorySessionNoLootPlayers(session, 12) or {}) do
        table.insert(rows, {
            label = "Mention no-loot: " .. shortName(noLoot.displayName or noLoot.name),
            detail = "Useful for transparent follow-up before the next raid.",
            state = "selected",
            routeId = "memory.player",
            params = { playerName = noLoot.name },
        })
    end
    limit = limit or 100
    while #rows > limit do table.remove(rows) end
    return rows
end

function Addon:GetLiveBossCalloutRows(encounterOrId, limit)
    local encounter = resolveEncounter(self, encounterOrId)
    if not encounter then
        return { routeRow("No boss selected", "Target a boss or open a boss guide to show live callouts.", "raids.home", nil, "muted") }
    end
    local rows = {
        routeRow("Live callout board: " .. tostring(encounter.name), "Quick officer prompts for the current boss, backed by timers and guide mechanics.", "boss.guide", { encounterId = encounter.id, section = "overview" }, "selected"),
    }
    addRowsWithPrefix(rows, self.GetLiveTimelineRows and self:GetLiveTimelineRows(encounter, 8) or {}, "Timer: ", 8)
    for _, ability in ipairs(encounter.abilities or {}) do
        local detail = ability.castInterval and ("Every " .. tostring(ability.castInterval) .. "s") or ability.cooldown and ("Cooldown " .. tostring(ability.cooldown) .. "s") or ability.timer and tostring(ability.timer) or tostring(ability.normalText or ability.impact or "Review guide text.")
        table.insert(rows, {
            label = tostring(ability.name or ability.id or "Mechanic"),
            detail = detail,
            state = (ability.priority == "high" or ability.category == "wipe") and "danger" or "expanded",
            routeId = "boss.guide",
            params = { encounterId = encounter.id, section = "mechanics" },
        })
    end
    addRowsWithPrefix(rows, self.GetEncounterConfidenceGateRows and self:GetEncounterConfidenceGateRows(encounter, 5) or {}, "Gate: ", 5)
    limit = limit or 80
    while #rows > limit do table.remove(rows) end
    return rows
end

function Addon:GetDataFixQueueRows(raidQuery, limit)
    local raidId = selectedRaidId(self, raidQuery)
    local rows = {
        routeRow("Data fix queue", "Prioritized routes for data gaps, bad routes, boss QA, evidence, saved-data pressure, and completeness.", "tools.datafixqueue", raidId and { raidId = raidId } or nil, "danger"),
    }
    addRowsWithPrefix(rows, self.GetRouteSmokeRows and self:GetRouteSmokeRows(12) or {}, "Route: ", 12)
    addRowsWithPrefix(rows, self.GetEncounterRegressionRows and self:GetEncounterRegressionRows(raidId, nil, 12) or {}, "Regression: ", 12)
    addRowsWithPrefix(rows, self.GetBossDataAutoFixRows and self:GetBossDataAutoFixRows(raidId, nil, 12) or {}, "Auto-Fix: ", 12)
    addRowsWithPrefix(rows, self.GetLiveRecorderCaptureGoalRows and self:GetLiveRecorderCaptureGoalRows(raidId, nil, 12) or {}, "Capture: ", 12)
    addRowsWithPrefix(rows, self.GetObservedTimerCalibrationRows and self:GetObservedTimerCalibrationRows(raidId, nil, 12) or {}, "Timer Cal: ", 12)
    addRowsWithPrefix(rows, self.GetBossDataSourceAuditRows and self:GetBossDataSourceAuditRows(raidId, nil, 12) or {}, "Source: ", 12)
    addRowsWithPrefix(rows, self.GetAssignmentConflictRows and self:GetAssignmentConflictRows(raidId, nil, 10) or {}, "Assign: ", 10)
    addRowsWithPrefix(rows, self.GetBossDataDiffReviewRows and self:GetBossDataDiffReviewRows(raidId, nil, 12) or {}, "Diff: ", 12)
    addRowsWithPrefix(rows, self.GetEncounterEvidenceV2Rows and self:GetEncounterEvidenceV2Rows(raidId, nil, 16) or {}, "Evidence: ", 16)
    addRowsWithPrefix(rows, self.GetBossQAChecklistRows and self:GetBossQAChecklistRows(raidId, nil, 16) or {}, "QA: ", 16)
    addRowsWithPrefix(rows, self.GetRaidCompletenessRows and self:GetRaidCompletenessRows(raidId, 10) or {}, "Complete: ", 10)
    addRowsWithPrefix(rows, self.GetSavedVariablesQuickGuardRows and self:GetSavedVariablesQuickGuardRows(3) or {}, "Storage: ", 3)
    limit = limit or 120
    while #rows > limit do table.remove(rows) end
    return rows
end

function Addon:GetRaidTimelineReplayRows(sessionId, limit)
    local session = latestStoredSession(self, sessionId)
    if not session then
        return { routeRow("No timeline replay", "Record a raid session to replay first mob, boss attempts, loot, and pacing.", "memory.sessions", nil, "muted") }
    end
    local rows = {}
    local base = session.firstMobKillAt or session.startedAt or now()
    for _, row in ipairs(self.GetRaidNightTimelineRows and self:GetRaidNightTimelineRows(session.id, 120) or {}) do
        local timestamp = rowTimestamp(row)
        table.insert(rows, {
            label = "+" .. formatDuration(timestamp - base) .. " " .. tostring(row.label or row.title or "Event"),
            detail = row.detail,
            timestamp = timestamp,
            state = row.state,
            routeId = row.routeId,
            params = row.params,
            itemId = row.itemId,
            itemName = row.itemName,
            itemLink = row.itemLink,
            itemQuality = row.itemQuality,
        })
    end
    table.sort(rows, function(left, right)
        return rowTimestamp(left) < rowTimestamp(right)
    end)
    limit = limit or 120
    while #rows > limit do table.remove(rows) end
    return rows
end

local officerNoteTemplateDefaults = {
    late = "Late arrival. Track whether this repeats before assigning critical jobs.",
    left = "Left early. Confirm availability before next invite.",
    loot = "Loot issue. Record decision reason, prior winners, and follow-up before next raid.",
    mechanic = "Mechanic failure. Reassign or give a simpler job next pull.",
    excellent = "Strong performance. Good candidate for critical assignment or priority invite.",
    gear = "Gear not fixed. Recheck enchants, gems, and won-but-not-equipped items before invite.",
}

local officerNoteTemplateOrder = { "late", "left", "loot", "mechanic", "excellent", "gear" }
local queueResolutionKey
local markQueueRows

local function rowSeverityValue(state)
    if state == "danger" then
        return 4
    elseif state == "selected" then
        return 3
    elseif state == "expanded" then
        return 2
    end
    return 1
end

local function addQueueRows(rows, sourceRows, prefix, maxRows)
    local added = 0
    for _, source in ipairs(sourceRows or {}) do
        local state = source.state or "expanded"
        if state == "danger" or state == "selected" then
            table.insert(rows, {
                label = tostring(prefix or "") .. tostring(source.label or source.title or "Action"),
                detail = source.detail,
                state = state,
                routeId = source.routeId,
                params = source.params,
                itemId = source.itemId,
                itemName = source.itemName,
                itemLink = source.itemLink,
                itemQuality = source.itemQuality,
                priority = rowSeverityValue(state),
            })
            added = added + 1
            if maxRows and added >= maxRows then
                break
            end
        end
    end
end

local function sessionDisplayName(session)
    if not session then
        return "unknown"
    end
    return tostring(session.instanceName or session.raidId or session.id or "Recorded raid") .. " " .. formatDate(session.startedAt)
end

function Addon:GetRaidNightCommandQueueRows(raidQuery, encounterOrId, limit, includeResolved)
    local profilerStartedAt = profilerNowMs()
    local encounter = resolveEncounter(self, encounterOrId)
    local raidId = (encounter and encounter.raidId) or selectedRaidId(self, raidQuery)
    local rows = {
        routeRow("Raid night command queue", "Merged next-action feed from health, pull gate, loot, pace, data quality, and recap signals.", "tools.commandqueue", raidId and { raidId = raidId } or nil, "selected"),
    }
    addQueueRows(rows, self.GetPendingLootDecisionRows and self:GetPendingLootDecisionRows(6) or {}, "Loot Queue: ", 4)
    addQueueRows(rows, self.GetRaidHealthScoreRows and self:GetRaidHealthScoreRows(raidId, 8) or {}, "Health: ", 4)
    addQueueRows(rows, self.GetNextThirtySecondsRows and self:GetNextThirtySecondsRows(encounter, 8) or {}, "Next: ", 4)
    addQueueRows(rows, self.GetPullReadinessAutoGateRows and self:GetPullReadinessAutoGateRows(encounter, raidId, 8) or {}, "Auto-gate: ", 4)
    addQueueRows(rows, self.GetAssignmentConflictRows and self:GetAssignmentConflictRows(raidId, encounter, 8) or {}, "Assign: ", 4)
    addQueueRows(rows, self.GetEncounterConfidenceGateRows and self:GetEncounterConfidenceGateRows(encounter, 8) or {}, "Gate: ", 4)
    addQueueRows(rows, self.GetRosterHealthRows and self:GetRosterHealthRows(10) or {}, "Roster: ", 5)
    addQueueRows(rows, self.GetReadinessInspectionQueueRows and self:GetReadinessInspectionQueueRows(raidId, 10) or {}, "Inspect: ", 4)
    addQueueRows(rows, self.GetLootDramaPreventionRows and self:GetLootDramaPreventionRows(nil, 12) or {}, "Loot: ", 5)
    addQueueRows(rows, self.GetRaidPaceCoachRows and self:GetRaidPaceCoachRows(nil, 10) or {}, "Pace: ", 5)
    addQueueRows(rows, self.GetBossFarmDriftRows and self:GetBossFarmDriftRows(raidId, 12) or {}, "Farm: ", 5)
    addQueueRows(rows, self.GetBossFarmAutomationRows and self:GetBossFarmAutomationRows(raidId, 10) or {}, "Farm Auto: ", 3)
    addQueueRows(rows, self.GetWipeRootCauseRows and self:GetWipeRootCauseRows(raidId, encounter, 8) or {}, "Wipe: ", 4)
    addQueueRows(rows, self.GetMechanicFailureOwnershipRows and self:GetMechanicFailureOwnershipRows(encounter, 8) or {}, "Failure: ", 4)
    addQueueRows(rows, self.GetDataFixQueueRows and self:GetDataFixQueueRows(raidId, 12) or {}, "Data: ", 5)
    addQueueRows(rows, self.GetBossDataSourceAuditRows and self:GetBossDataSourceAuditRows(raidId, encounter, 8) or {}, "Source: ", 4)
    addQueueRows(rows, self.GetProgressionReadinessRows and self:GetProgressionReadinessRows(raidId, encounter, 12) or {}, "Progression: ", 5)
    addQueueRows(rows, self.GetRaidReviewInboxRows and self:GetRaidReviewInboxRows(nil, 12) or {}, "Inbox: ", 5)
    addQueueRows(rows, self.GetSavedVariablesQuickGuardRows and self:GetSavedVariablesQuickGuardRows(3) or {}, "Storage: ", 3)
    addQueueRows(rows, self.GetOfficerRecapWriterRows and self:GetOfficerRecapWriterRows(nil, 8) or {}, "Recap: ", 3)
    if #rows == 1 then
        table.insert(rows, routeRow("No urgent queue items", "Record a roster, pull, loot award, or raid session to populate the command queue.", "tools.raidautopilot", raidId and { raidId = raidId } or nil, "expanded"))
    end
    for _, row in ipairs(rows) do
        row.resolutionKey = queueResolutionKey and queueResolutionKey(row) or nil
    end
    if not includeResolved then
        rows = markQueueRows and markQueueRows(ensureMemory(self), rows) or rows
    end
    table.sort(rows, function(left, right)
        if (left.priority or 0) == (right.priority or 0) then
            return tostring(left.label) < tostring(right.label)
        end
        return (left.priority or 0) > (right.priority or 0)
    end)
    limit = limit or 120
    while #rows > limit do table.remove(rows) end
    self:RecordProfilerProviderTiming("GetRaidNightCommandQueueRows", profilerNowMs() - profilerStartedAt, "rows " .. tostring(#rows))
    return rows
end

function Addon:GetWonItemAdoptionRows(playerName, limit)
    local memory = ensureMemory(self)
    local rows = {}
    local function addForPlayer(profile)
        if not profile or profile.missing then
            return
        end
        local checks = self.GetRaidMemoryPlayerGearChecks and self:GetRaidMemoryPlayerGearChecks(profile.playerName or (profile.player and profile.player.name)) or {}
        local equipped = {}
        for _, item in ipairs((profile.latestGear and profile.latestGear.items) or {}) do
            if item.itemId then
                equipped[tonumber(item.itemId)] = item
            end
        end
        for _, loot in ipairs(profile.loot or {}) do
            if loot.itemId then
                local adopted = equipped[tonumber(loot.itemId)] ~= nil
                table.insert(rows, {
                    label = shortName(profile.playerName or loot.playerName) .. " - " .. tostring(loot.itemName or loot.itemLink or loot.itemId),
                    detail = adopted and ("Equipped in latest gear snapshot / won " .. formatDate(loot.timestamp)) or ("Won " .. formatDate(loot.timestamp) .. " but not equipped in latest known gear."),
                    state = adopted and "expanded" or "danger",
                    routeId = adopted and "memory.player" or "tools.gearaudit",
                    params = { playerName = profile.playerName or loot.playerName },
                    itemId = loot.itemId,
                    itemName = loot.itemName,
                    itemLink = loot.itemLink,
                    itemQuality = loot.itemQuality,
                    timestamp = loot.timestamp,
                })
            end
        end
        for _, loot in ipairs(checks.wonNotEquipped or {}) do
            table.insert(rows, {
                label = "Not adopted: " .. shortName(profile.playerName or loot.playerName) .. " - " .. tostring(loot.itemName or loot.itemLink or loot.itemId),
                detail = "Gear audit still sees this won item missing from latest known gear.",
                state = "danger",
                routeId = "tools.gearaudit",
                params = { playerName = profile.playerName or loot.playerName },
                itemId = loot.itemId,
                itemName = loot.itemName,
                itemLink = loot.itemLink,
                itemQuality = loot.itemQuality,
                timestamp = loot.timestamp,
            })
        end
    end

    if playerName and tostring(playerName) ~= "" then
        addForPlayer(self.GetRaidMemoryPlayerProfile and self:GetRaidMemoryPlayerProfile(playerName) or nil)
    else
        for _, player in pairs(memory.players or {}) do
            addForPlayer(self.GetRaidMemoryPlayerProfile and self:GetRaidMemoryPlayerProfile(player.name or player.displayName) or nil)
        end
    end
    table.sort(rows, function(left, right)
        if left.state == right.state then
            return (left.timestamp or 0) > (right.timestamp or 0)
        end
        return rowSeverityValue(left.state) > rowSeverityValue(right.state)
    end)
    if #rows == 0 then
        table.insert(rows, routeRow("No adoption evidence", "Record loot and capture latest gear to track whether won items are actually used.", "tools.gearaudit", playerName and { playerName = playerName } or nil, "muted"))
    end
    limit = limit or 120
    while #rows > limit do table.remove(rows) end
    return rows
end

function Addon:GetBossTimerAccuracyRows(encounterOrId, limit)
    local encounter = resolveEncounter(self, encounterOrId)
    local rows = {}
    local status = self.GetBossModIntegrationStatus and self:GetBossModIntegrationStatus() or { available = false, timerCount = 0 }
    table.insert(rows, {
        label = "Timer accuracy audit",
        detail = (status.available and "Boss-mod feed available" or "No boss-mod feed detected") .. " / cached timers " .. tostring(status.timerCount or 0) .. ".",
        state = status.available and "selected" or "muted",
        routeId = "tools.timers",
        params = encounter and { encounterId = encounter.id } or nil,
    })
    if not encounter then
        table.insert(rows, routeRow("No boss selected", "Select or target a boss to audit static timing against DBM/BigWigs timers.", "raids.home", nil, "muted"))
        return rows
    end
    if self.GetTimerCoverageRows then
        for _, coverageRow in ipairs(self:GetTimerCoverageRows(encounter, 8) or {}) do
            table.insert(rows, coverageRow)
            if limit and #rows >= limit then
                return rows
            end
        end
    end
    local timersBySpellId, unmatchedTimers = {}, 0
    for _, timer in ipairs(self.GetExternalTimersForEncounter and self:GetExternalTimersForEncounter(encounter) or {}) do
        if timer.spellId then
            timersBySpellId[tonumber(timer.spellId)] = timer
        else
            unmatchedTimers = unmatchedTimers + 1
        end
    end
    local function timerForAbility(ability)
        if ability.spellId and timersBySpellId[tonumber(ability.spellId)] then
            return timersBySpellId[tonumber(ability.spellId)]
        end
        for _, spellId in ipairs(ability.spellIds or {}) do
            local timer = timersBySpellId[tonumber(spellId)]
            if timer then
                return timer
            end
        end
        return nil
    end
    for _, ability in ipairs(encounter.abilities or {}) do
        local expected = ability.castInterval or ability.cooldown or ability.frequency or ability.timing or ability.timer
        local matched = timerForAbility(ability)
        local observed = self.GetObservedTimerForAbility and self:GetObservedTimerForAbility(encounter, ability) or nil
        local observedText = "TRC not learned"
        if observed and observed.remaining then
            observedText = "TRC next " .. formatDuration(observed.remaining) .. ", interval " .. formatDuration(observed.interval or observed.avgInterval or observed.expectedInterval)
        elseif observed and observed.avgInterval then
            observedText = "TRC every " .. formatDuration(observed.avgInterval) .. " (" .. tostring(observed.samples or 0) .. " samples)"
        elseif observed and observed.expectedInterval then
            observedText = "TRC waiting; guide " .. formatDuration(observed.expectedInterval)
        end
        local state
        if observed and observed.remaining and observed.remaining <= 10 then
            state = "danger"
        elseif matched and expected then
            state = "expanded"
        elseif matched then
            state = "selected"
        elseif expected or (observed and observed.avgInterval) then
            state = status.available and "danger" or "selected"
        else
            state = "muted"
        end
        table.insert(rows, {
            label = tostring(ability.name or ability.id or "Mechanic"),
            detail = "Guide timing " .. tostring(expected or "missing") .. " / boss-mod " .. tostring(matched and (matched.label or matched.spellName or matched.spellId) or "not matched") .. " / " .. observedText,
            state = state,
            routeId = "tools.dataeditor",
            params = { encounterId = encounter.id, abilityId = ability.id },
        })
    end
    if unmatchedTimers > 0 then
        table.insert(rows, routeRow("Unmapped boss-mod timers", tostring(unmatchedTimers) .. " timer(s) had no spell ID mapping in the guide data.", "tools.timers", { encounterId = encounter.id }, "selected"))
    end
    limit = limit or 100
    while #rows > limit do table.remove(rows) end
    return rows
end

function Addon:SavePullReadySnapshot(encounterOrId, note)
    local encounter = resolveEncounter(self, encounterOrId)
    if not encounter then
        return false, "Choose a boss before saving a pull-ready snapshot."
    end
    local memory = ensureMemory(self)
    local key = recordKey("ready")
    local rosterRows = self.GetCurrentRaidWarningRows and self:GetCurrentRaidWarningRows(80) or {}
    local readinessRows = self.GetRaidReadinessRows and self:GetRaidReadinessRows(encounter) or {}
    local gateRows = self.GetEncounterConfidenceGateRows and self:GetEncounterConfidenceGateRows(encounter, 80) or {}
    local danger, review = 0, 0
    for _, row in ipairs(readinessRows) do
        if row.state == "danger" then danger = danger + 1 elseif row.state == "selected" then review = review + 1 end
    end
    for _, row in ipairs(gateRows) do
        if row.state == "danger" then danger = danger + 1 elseif row.state == "selected" then review = review + 1 end
    end
    local assignments = self.charDB and self.charDB.rosterAssignments and self.charDB.rosterAssignments[encounter.id] or {}
    local session = latestRaidSession(self)
    memory.pullReadySnapshots.snapshots[key] = {
        key = key,
        encounterId = encounter.id,
        encounterName = encounter.name,
        raidId = encounter.raidId,
        sessionId = session and session.id,
        assignmentCount = tableCount(assignments),
        warningCount = #rosterRows,
        dangerCount = danger,
        reviewCount = review,
        strategySnapshot = self.GetEncounterStrategySnapshot and self:GetEncounterStrategySnapshot(encounter) or nil,
        note = Utils.Trim(note or ""),
        savedAt = now(),
    }
    table.insert(memory.pullReadySnapshots.order, 1, key)
    capOrderedMap(memory.pullReadySnapshots.snapshots, memory.pullReadySnapshots.order, 80)
    self:RecordOfficerChangelog("Pull-ready snapshot", tostring(encounter.name) .. " saved with " .. tostring(danger) .. " blocker(s).", "tools.pullready", { encounterId = encounter.id }, danger > 0 and "danger" or "expanded")
    return true, "Saved pull-ready snapshot for " .. tostring(encounter.name) .. "."
end

function Addon:GetPullReadySnapshotRows(encounterOrId, limit)
    local encounter = resolveEncounter(self, encounterOrId)
    local memory = ensureMemory(self)
    local rows = {}
    if encounter then
        addRowsWithPrefix(rows, self.GetEncounterConfidenceGateRows and self:GetEncounterConfidenceGateRows(encounter, 12) or {}, "Current gate: ", 12)
    end
    for _, key in ipairs(memory.pullReadySnapshots.order or {}) do
        local snap = memory.pullReadySnapshots.snapshots[key]
        if snap and (not encounter or snap.encounterId == encounter.id) then
            table.insert(rows, {
                label = tostring(snap.encounterName or snap.encounterId) .. " - " .. formatDate(snap.savedAt),
                detail = "Assignments " .. tostring(snap.assignmentCount or 0) .. " / warnings " .. tostring(snap.warningCount or 0) .. " / blockers " .. tostring(snap.dangerCount or 0) .. " / review " .. tostring(snap.reviewCount or 0) .. (snap.note ~= "" and (" / " .. snap.note) or ""),
                state = (snap.dangerCount or 0) > 0 and "danger" or ((snap.reviewCount or 0) > 0 and "selected" or "expanded"),
                routeId = "tools.pullready",
                params = { encounterId = snap.encounterId },
            })
        end
    end
    if #rows == 0 then
        table.insert(rows, routeRow("No pull-ready snapshots", "Save a snapshot before pulling to compare setup against kill/wipe results later.", "tools.confidencegate", encounter and { encounterId = encounter.id } or nil, "muted"))
    end
    limit = limit or 100
    while #rows > limit do table.remove(rows) end
    return rows
end

function Addon:RecordLootDecisionReceipt(entryOrItemValue, reason, decision, playerName)
    local memory = ensureMemory(self)
    local entry = type(entryOrItemValue) == "table" and entryOrItemValue or nil
    local itemValue = entry and (entry.itemLink or entry.itemId) or entryOrItemValue
    local itemId = itemIdFromValue(itemValue) or (entry and entry.itemId)
    if not itemId then
        return false, "Choose an item before saving a loot decision receipt."
    end
    if self.IsTrackedEpicLootAward then
        local tracked = self:IsTrackedEpicLootAward(entry or { itemId = itemId, itemLink = itemValue })
        if not tracked then
            return false, "Loot decision receipts only track epic-or-better awards."
        end
    end
    local lootKey = entry and entry.key
    local key = lootKey and ("loot:" .. tostring(lootKey)) or recordKey("receipt")
    local existing = memory.lootDecisionReceipts.receipts[key]
    if not existing then
        table.insert(memory.lootDecisionReceipts.order, 1, key)
    end
    local intel = self.lootByItemId and self.lootByItemId[tonumber(itemId)] or nil
    local receipt = existing or { key = key, lootKey = lootKey, createdAt = now() }
    receipt.itemId = itemId
    receipt.itemName = entry and entry.itemName or (intel and intel.name) or receipt.itemName
    receipt.itemLink = entry and entry.itemLink or (intel and intel.itemLink) or receipt.itemLink
    receipt.itemQuality = entry and entry.itemQuality or (intel and intel.quality) or receipt.itemQuality
    receipt.playerName = (playerName and playerName ~= "" and playerName) or (entry and entry.playerName) or receipt.playerName
    receipt.reason = Utils.Trim(reason or receipt.reason or "Award recorded; confirm wishlist, upgrade, roll, attendance, and prior winners.")
    receipt.decision = Utils.Trim(decision or receipt.decision or "Awarded")
    receipt.updatedAt = now()
    memory.lootDecisionReceipts.receipts[key] = receipt
    capOrderedMap(memory.lootDecisionReceipts.receipts, memory.lootDecisionReceipts.order, 140)
    self:RecordOfficerChangelog("Loot receipt", tostring(receipt.itemName or itemId) .. " / " .. tostring(receipt.playerName or "manual") .. ".", "tools.lootreceipt", { itemId = itemId }, "expanded")
    return true, "Loot decision receipt saved for " .. tostring(receipt.itemName or itemId) .. "."
end

function Addon:GetLootDecisionReceiptRows(itemValue, limit)
    local itemId = itemIdFromValue(itemValue)
    local memory = ensureMemory(self)
    local rows = {}
    if itemId then
        addRowsWithPrefix(rows, self.GetLootDecisionRows and self:GetLootDecisionRows(itemId) or {}, "Decision: ", 6)
        addRowsWithPrefix(rows, self.GetWhoNeedsThisRows and self:GetWhoNeedsThisRows(itemId, 10) or {}, "Need: ", 10)
    end
    for _, key in ipairs(memory.lootDecisionReceipts.order or {}) do
        local receipt = memory.lootDecisionReceipts.receipts[key]
        if receipt and (not itemId or tonumber(receipt.itemId) == tonumber(itemId)) then
            table.insert(rows, {
                label = tostring(receipt.itemName or receipt.itemLink or receipt.itemId) .. " receipt",
                detail = "Winner " .. tostring(shortName(receipt.playerName)) .. " / " .. tostring(receipt.decision or "Awarded") .. " / " .. tostring(receipt.reason or "") .. " / " .. formatDate(receipt.updatedAt or receipt.createdAt),
                state = "selected",
                routeId = "tools.lootdecision",
                params = { itemId = receipt.itemId },
                itemId = receipt.itemId,
                itemName = receipt.itemName,
                itemLink = receipt.itemLink,
                itemQuality = receipt.itemQuality,
            })
        end
    end
    if #rows == 0 then
        table.insert(rows, routeRow("No loot receipts", "Save a receipt on contested or important drops to preserve the decision reason.", "tools.lootdrama", itemId and { itemId = itemId } or nil, "muted"))
    end
    limit = limit or 100
    while #rows > limit do table.remove(rows) end
    return rows
end

function Addon:GetPlayerReliabilityTrendRows(playerName, limit)
    local memory = ensureMemory(self)
    local rows = {}
    local function addTrend(player)
        local name = player and (player.name or player.displayName)
        if not name then
            return
        end
        local profile = self.GetRaidMemoryPlayerProfile and self:GetRaidMemoryPlayerProfile(name) or nil
        if not profile or profile.missing then
            return
        end
        local sessions = {}
        for _, sessionId in ipairs(memory.sessionOrder or {}) do
            local session = memory.sessions[sessionId]
            if isRecordedRaidSession(self, session) then
                table.insert(sessions, session)
            end
        end
        local recentSeen, olderSeen, recentTotal, olderTotal = 0, 0, 0, 0
        for index = 1, #sessions do
            local session = sessions[index]
            if session then
                local recent = index > #sessions - math.min(4, #sessions)
                if recent then
                    recentTotal = recentTotal + 1
                    if session.players and session.players[profile.key] then recentSeen = recentSeen + 1 end
                else
                    olderTotal = olderTotal + 1
                    if session.players and session.players[profile.key] then olderSeen = olderSeen + 1 end
                end
            end
        end
        local recentRate = recentTotal > 0 and recentSeen / recentTotal * 100 or 0
        local olderRate = olderTotal > 0 and olderSeen / olderTotal * 100 or recentRate
        local delta = recentRate - olderRate
        local reliability = self.GetRaidMemoryPlayerReliability and self:GetRaidMemoryPlayerReliability(name) or { score = profile.attendanceRate or 0 }
        table.insert(rows, {
            label = shortName(name) .. " trend " .. (delta > 10 and "improving" or (delta < -10 and "declining" or "stable")),
            detail = "Recent attendance " .. formatPercent(recentRate) .. " / prior " .. formatPercent(olderRate) .. " / trust " .. tostring(math.floor((reliability.score or 0) + 0.5)) .. "/100 / loot " .. tostring(player.lootCount or 0) .. " / tag " .. tostring(player.tag or "none"),
            state = delta < -10 and "danger" or (delta > 10 and "expanded" or "selected"),
            routeId = "memory.player",
            params = { playerName = name },
            delta = delta,
        })
    end
    if playerName and tostring(playerName) ~= "" then
        local profile = self.GetRaidMemoryPlayerProfile and self:GetRaidMemoryPlayerProfile(playerName) or nil
        addTrend(profile and profile.player)
    else
        for _, player in pairs(memory.players or {}) do
            addTrend(player)
        end
    end
    table.sort(rows, function(left, right)
        if left.state == right.state then
            return (left.delta or 0) < (right.delta or 0)
        end
        return rowSeverityValue(left.state) > rowSeverityValue(right.state)
    end)
    if #rows == 0 then
        table.insert(rows, routeRow("No reliability trend", "Record multiple raid sessions before trend rows can compare recent and prior attendance.", "memory.attendance", nil, "muted"))
    end
    limit = limit or 120
    while #rows > limit do table.remove(rows) end
    return rows
end

function Addon:GetBossFarmDriftRows(raidQuery, limit)
    local raidId = selectedRaidId(self, raidQuery)
    local rows = {}
    local bosses = raidId and self:GetBossesForRaid(raidId) or {}
    for _, encounter in ipairs(bosses) do
        local pulls = {}
        for _, pull in ipairs((self.charDB and self.charDB.pullHistory) or {}) do
            if pull.encounterId == encounter.id then
                table.insert(pulls, pull)
            end
        end
        if #pulls >= 3 then
            local recentDuration, recentCount, olderDuration, olderCount, recentWipes = 0, 0, 0, 0, 0
            for index, pull in ipairs(pulls) do
                if index > #pulls - math.min(3, #pulls) then
                    recentDuration = recentDuration + (tonumber(pull.duration) or 0)
                    recentCount = recentCount + 1
                    if not pull.success then recentWipes = recentWipes + 1 end
                else
                    olderDuration = olderDuration + (tonumber(pull.duration) or 0)
                    olderCount = olderCount + 1
                end
            end
            local recentAvg = recentCount > 0 and recentDuration / recentCount or 0
            local olderAvg = olderCount > 0 and olderDuration / olderCount or recentAvg
            local drift = olderAvg > 0 and (recentAvg - olderAvg) / olderAvg * 100 or 0
            local status = ensureMemory(self).bossFarmStatus[encounter.id]
            if recentWipes > 0 or drift > 20 or (status and status.status == "farm" and drift > 10) then
                table.insert(rows, {
                    label = encounter.name .. " farm drift",
                    detail = "Recent avg " .. formatDuration(recentAvg) .. " / prior " .. formatDuration(olderAvg) .. " / drift " .. formatPercent(drift) .. " / recent wipes " .. tostring(recentWipes) .. " / status " .. tostring(status and status.status or "unset"),
                    state = recentWipes > 0 and "danger" or "selected",
                    routeId = "tools.farmstatus",
                    params = { encounterId = encounter.id, raidId = encounter.raidId },
                    drift = drift,
                })
            end
        end
    end
    if #rows == 0 then
        table.insert(rows, routeRow("No farm drift detected", "Farm drift needs at least three tracked pulls on a boss; recent wipes or slower kills will appear here.", "tools.bossprogress", raidId and { raidId = raidId } or nil, "expanded"))
    end
    table.sort(rows, function(left, right)
        if left.state == right.state then
            return (left.drift or 0) > (right.drift or 0)
        end
        return rowSeverityValue(left.state) > rowSeverityValue(right.state)
    end)
    limit = limit or 80
    while #rows > limit do table.remove(rows) end
    return rows
end

function Addon:GetRaidPaceCoachRows(sessionId, limit)
    local session = latestStoredSession(self, sessionId)
    local rows = {}
    addRowsWithPrefix(rows, self.GetPullDisciplineRows and self:GetPullDisciplineRows(12) or {}, "Discipline: ", 12)
    if session then
        local timeline = self.GetRaidNightTimelineRows and self:GetRaidNightTimelineRows(session.id, 120) or {}
        local previous
        for _, row in ipairs(timeline) do
            local timestamp = rowTimestamp(row)
            if previous and timestamp > 0 and previous.timestamp > 0 then
                local gap = timestamp - previous.timestamp
                if gap > 180 then
                    table.insert(rows, {
                        label = "Pace gap: " .. formatDuration(gap),
                        detail = tostring(previous.label or "Event") .. " -> " .. tostring(row.label or "Event") .. ".",
                        state = gap > 420 and "danger" or "selected",
                        routeId = "tools.timelinereplay",
                        params = { sessionId = session.id },
                    })
                end
            end
            previous = { timestamp = timestamp, label = row.label }
        end
        local summary = self.GetRaidMemorySessionSummary and self:GetRaidMemorySessionSummary(session) or nil
        if summary then
            table.insert(rows, {
                label = "Clear pace",
                detail = "Clear duration " .. formatDuration(summary.clearDuration) .. " / attempts " .. tostring(summary.attempts or 0) .. " / loot " .. tostring(summary.lootCount or 0) .. ".",
                state = "expanded",
                routeId = "memory.session",
                params = { sessionId = session.id },
            })
        end
    else
        table.insert(rows, routeRow("No recorded session", "Record a raid session to measure boss-to-boss and loot-to-pull gaps.", "memory.sessions", nil, "muted"))
    end
    limit = limit or 100
    while #rows > limit do table.remove(rows) end
    return rows
end

function Addon:GetOfficerNoteTemplateRows(limit)
    local memory = ensureMemory(self)
    local rows = {}
    for _, id in ipairs(officerNoteTemplateOrder) do
        table.insert(rows, {
            label = tostring(id:gsub("^%l", string.upper)),
            detail = officerNoteTemplateDefaults[id],
            state = (id == "loot" or id == "mechanic" or id == "gear") and "danger" or "expanded",
            templateId = id,
        })
    end
    for _, key in ipairs(memory.officerNoteTemplates.order or {}) do
        local template = memory.officerNoteTemplates.templates[key]
        if template then
            table.insert(rows, {
                label = tostring(template.label or key),
                detail = tostring(template.text or ""),
                state = "selected",
                templateId = key,
            })
        end
    end
    limit = limit or 80
    while #rows > limit do table.remove(rows) end
    return rows
end

function Addon:ApplyOfficerNoteTemplate(surface, key, templateId, extra)
    surface = Utils.Trim(surface or "")
    key = Utils.Trim(key or "")
    templateId = tostring(templateId or "")
    if surface == "" or key == "" then
        return false, "Usage: /coach notetemplate <surface> <key> <template>"
    end
    local memory = ensureMemory(self)
    local custom = memory.officerNoteTemplates.templates[templateId]
    local text = custom and custom.text or officerNoteTemplateDefaults[templateId]
    if not text then
        return false, "Unknown note template."
    end
    if extra and extra ~= "" then
        text = text .. " " .. Utils.Trim(extra)
    end
    if self.SetOfficerAnnotation then
        return self:SetOfficerAnnotation(surface, key, text)
    end
    return false, "Officer annotations are not loaded."
end

function Addon:GetRaidSessionComparisonRows(leftSessionId, rightSessionId, limit)
    local sessions = self.GetRaidMemorySessions and self:GetRaidMemorySessions(4) or {}
    local left = latestStoredSession(self, leftSessionId)
    local right = rightSessionId and latestStoredSession(self, rightSessionId) or nil
    if not right then
        for _, session in ipairs(sessions) do
            if left and session.id ~= left.id then
                right = session
                break
            end
        end
    end
    if not left or not right then
        return { routeRow("Need two sessions", "Record at least two raids before session comparison can calculate deltas.", "memory.sessions", nil, "muted") }
    end
    local leftSummary = self.GetRaidMemorySessionSummary and self:GetRaidMemorySessionSummary(left) or {}
    local rightSummary = self.GetRaidMemorySessionSummary and self:GetRaidMemorySessionSummary(right) or {}
    local rows = {
        routeRow("Session comparison", sessionDisplayName(left) .. " vs " .. sessionDisplayName(right), "tools.sessioncompare", { leftSessionId = left.id, rightSessionId = right.id }, "selected"),
        routeRow("Clear duration", formatDuration(leftSummary.clearDuration) .. " vs " .. formatDuration(rightSummary.clearDuration), "memory.session", { sessionId = left.id }, (leftSummary.clearDuration or 0) > (rightSummary.clearDuration or 0) and "danger" or "expanded"),
        routeRow("Attempts", tostring(leftSummary.attempts or 0) .. " vs " .. tostring(rightSummary.attempts or 0), "memory.session", { sessionId = left.id }, (leftSummary.attempts or 0) > (rightSummary.attempts or 0) and "selected" or "expanded"),
        routeRow("Loot count", tostring(leftSummary.lootCount or 0) .. " vs " .. tostring(rightSummary.lootCount or 0), "memory.loot", nil, "expanded"),
        routeRow("Roster size", tostring(#(left.playerOrder or {})) .. " vs " .. tostring(#(right.playerOrder or {})), "tools.rosterchurn", { sessionId = left.id }, #(left.playerOrder or {}) ~= #(right.playerOrder or {}) and "selected" or "expanded"),
    }
    local rightPlayers = sessionPlayerMap(right)
    for _, key in ipairs(left.playerOrder or {}) do
        if not rightPlayers[key] then
            table.insert(rows, routeRow("New/missing delta: " .. shortName(key), "In left session but not comparison session.", "memory.player", { playerName = key }, "selected"))
        end
    end
    limit = limit or 80
    while #rows > limit do table.remove(rows) end
    return rows
end

function Addon:GetAssignmentMemoryQualityRows(raidQuery, encounterOrId, limit)
    local encounter = resolveEncounter(self, encounterOrId)
    local raidId = (encounter and encounter.raidId) or selectedRaidId(self, raidQuery)
    local bosses = encounter and { encounter } or (raidId and self:GetBossesForRaid(raidId) or {})
    local rows = {}
    for _, boss in ipairs(bosses) do
        local currentAssignments = tableCount(self.charDB and self.charDB.rosterAssignments and self.charDB.rosterAssignments[boss.id] or {})
        local pulls, kills, wipes, assignedPulls = 0, 0, 0, 0
        for _, pull in ipairs((self.charDB and self.charDB.pullHistory) or {}) do
            if pull.encounterId == boss.id then
                pulls = pulls + 1
                if pull.success then kills = kills + 1 else wipes = wipes + 1 end
                if pull.strategySnapshot and (pull.strategySnapshot.assignmentCount or 0) > 0 then
                    assignedPulls = assignedPulls + 1
                end
            end
        end
        local quality = pulls > 0 and assignedPulls / pulls * 100 or (currentAssignments > 0 and 60 or 0)
        table.insert(rows, {
            label = boss.name .. " assignment memory " .. tostring(math.floor(quality + 0.5)) .. "/100",
            detail = "Current assignments " .. tostring(currentAssignments) .. " / tracked pulls " .. tostring(pulls) .. " / assigned pulls " .. tostring(assignedPulls) .. " / kills " .. tostring(kills) .. " / wipes " .. tostring(wipes),
            state = quality < 50 and "danger" or (quality < 80 and "selected" or "expanded"),
            routeId = "tools.assignmentdiff",
            params = { encounterId = boss.id },
            score = quality,
        })
    end
    if #rows == 0 then
        table.insert(rows, routeRow("No assignment scope", "Choose a raid or boss to inspect assignment memory quality.", "raids.home", nil, "muted"))
    end
    table.sort(rows, function(left, right)
        return (left.score or 0) < (right.score or 0)
    end)
    limit = limit or 100
    while #rows > limit do table.remove(rows) end
    return rows
end

function Addon:GetRaidHealthScoreRows(raidQuery, limit)
    local raidId = selectedRaidId(self, raidQuery)
    local score, rows = 100, {}
    local function component(label, penalty, detail, routeId, params, state)
        score = score - penalty
        table.insert(rows, {
            label = label,
            detail = detail,
            state = state or (penalty >= 15 and "danger" or (penalty > 0 and "selected" or "expanded")),
            routeId = routeId,
            params = params,
            penalty = penalty,
        })
    end
    local rosterDanger = 0
    for _, row in ipairs(self.GetRosterHealthRows and self:GetRosterHealthRows(30) or {}) do
        if row.state == "danger" then rosterDanger = rosterDanger + 1 end
    end
    component("Roster health", math.min(25, rosterDanger * 5), tostring(rosterDanger) .. " dangerous roster signal(s).", "tools.rosterhealth", nil, rosterDanger > 0 and "danger" or "expanded")
    local dataDanger = 0
    for _, row in ipairs(self.GetDataFixQueueRows and self:GetDataFixQueueRows(raidId, 30) or {}) do
        if row.state == "danger" then dataDanger = dataDanger + 1 end
    end
    component("Data quality", math.min(20, dataDanger * 4), tostring(dataDanger) .. " urgent data-fix row(s).", "tools.datafixqueue", raidId and { raidId = raidId } or nil, dataDanger > 0 and "danger" or "expanded")
    local lootDanger = 0
    for _, row in ipairs(self.GetLootDramaPreventionRows and self:GetLootDramaPreventionRows(nil, 30) or {}) do
        if row.state == "danger" then lootDanger = lootDanger + 1 end
    end
    component("Loot pressure", math.min(15, lootDanger * 3), tostring(lootDanger) .. " loot conflict/adoption risk row(s).", "tools.lootdrama", nil, lootDanger > 0 and "danger" or "expanded")
    local paceDanger = 0
    for _, row in ipairs(self.GetRaidPaceCoachRows and self:GetRaidPaceCoachRows(nil, 30) or {}) do
        if row.state == "danger" then paceDanger = paceDanger + 1 end
    end
    component("Raid pace", math.min(15, paceDanger * 5), tostring(paceDanger) .. " long pace gap(s).", "tools.raidpace", nil, paceDanger > 0 and "danger" or "expanded")
    local farmDanger = 0
    for _, row in ipairs(self.GetBossFarmDriftRows and self:GetBossFarmDriftRows(raidId, 30) or {}) do
        if row.state == "danger" then farmDanger = farmDanger + 1 end
    end
    component("Farm drift", math.min(15, farmDanger * 5), tostring(farmDanger) .. " farm boss drift signal(s).", "tools.farmdrift", raidId and { raidId = raidId } or nil, farmDanger > 0 and "danger" or "expanded")
    score = math.max(0, math.min(100, score))
    table.insert(rows, 1, {
        label = "Raid health score " .. tostring(math.floor(score + 0.5)) .. "/100",
        detail = "Composite of roster, data, loot, pace, and farm drift signals.",
        state = score < 70 and "danger" or (score < 90 and "selected" or "expanded"),
        routeId = "tools.commandqueue",
        params = raidId and { raidId = raidId } or nil,
    })
    limit = limit or 40
    while #rows > limit do table.remove(rows) end
    return rows
end

local function paramsFingerprint(params)
    local keys = {}
    for key in pairs(params or {}) do
        table.insert(keys, tostring(key))
    end
    table.sort(keys)
    local parts = {}
    for _, key in ipairs(keys) do
        table.insert(parts, key .. "=" .. tostring(params[key]))
    end
    return table.concat(parts, "&")
end

queueResolutionKey = function(row)
    return tostring(row and row.routeId or "row") .. "|" .. tostring(row and (row.label or row.title) or "") .. "|" .. paramsFingerprint(row and row.params)
end

markQueueRows = function(memory, rows)
    local visible = {}
    for _, row in ipairs(rows or {}) do
        local key = queueResolutionKey(row)
        local resolved = memory.resolvedOfficerQueue.items[key]
        row.resolutionKey = key
        if resolved then
            row.resolutionStatus = resolved.status
            row.resolutionNote = resolved.note
            row.resolvedAt = resolved.resolvedAt
        end
        if not resolved or resolved.status == "followup" then
            table.insert(visible, row)
        end
    end
    return visible
end

function Addon:ResolveOfficerQueueItem(key, status, note)
    key = tostring(key or "")
    if key == "" then
        return false, "Choose a queue row first."
    end
    status = tostring(status or "resolved"):lower()
    if status ~= "resolved" and status ~= "ignored" and status ~= "followup" and status ~= "open" then
        status = "resolved"
    end
    local memory = ensureMemory(self)
    if status == "open" then
        if memory.resolvedOfficerQueue.items[key] then
            memory.resolvedOfficerQueue.items[key] = nil
            removeListValue(memory.resolvedOfficerQueue.order, key)
        end
        self:RecordOfficerChangelog("Queue reopened", key, "tools.resolvedqueue", nil, "selected")
        return true, "Queue item reopened."
    end
    local existing = memory.resolvedOfficerQueue.items[key]
    if not existing then
        table.insert(memory.resolvedOfficerQueue.order, 1, key)
    end
    memory.resolvedOfficerQueue.items[key] = {
        key = key,
        status = status,
        note = Utils.Trim(note or ""),
        resolvedAt = now(),
    }
    capOrderedMap(memory.resolvedOfficerQueue.items, memory.resolvedOfficerQueue.order, 240)
    self:RecordOfficerChangelog("Queue " .. status, key, "tools.resolvedqueue", nil, status == "followup" and "selected" or "expanded")
    return true, "Queue item marked " .. status .. "."
end

function Addon:GetResolvedOfficerQueueRows(raidQuery, limit)
    local memory = ensureMemory(self)
    local rows = {}
    for _, row in ipairs(self.GetRaidNightCommandQueueRows and self:GetRaidNightCommandQueueRows(raidQuery, nil, 80, true) or {}) do
        local key = row.resolutionKey or queueResolutionKey(row)
        local resolved = memory.resolvedOfficerQueue.items[key]
        table.insert(rows, {
            label = tostring(row.label or "Queue row"),
            detail = (resolved and ("Status " .. tostring(resolved.status) .. " / " .. formatDate(resolved.resolvedAt) .. (resolved.note ~= "" and (" / " .. resolved.note) or "")) or "Open generated queue signal.") .. " / " .. tostring(row.detail or ""),
            state = resolved and (resolved.status == "followup" and "selected" or "expanded") or row.state,
            routeId = row.routeId,
            params = row.params,
            actionId = row.actionId,
            resolutionKey = key,
            resolutionStatus = resolved and resolved.status or "open",
        })
    end
    for _, key in ipairs(memory.resolvedOfficerQueue.order or {}) do
        local item = memory.resolvedOfficerQueue.items[key]
        if item and item.status ~= "followup" then
            table.insert(rows, {
                label = "Resolved: " .. tostring(key:match("|([^|]+)|") or key),
                detail = tostring(item.status) .. " / " .. formatDate(item.resolvedAt) .. (item.note ~= "" and (" / " .. item.note) or ""),
                state = item.status == "ignored" and "muted" or "expanded",
                resolutionKey = key,
                resolutionStatus = item.status,
            })
        end
    end
    if #rows == 0 then
        table.insert(rows, routeRow("No queue rows", "Command queue signals appear here after roster, loot, pull, or raid-session data exists.", "tools.commandqueue", nil, "muted"))
    end
    limit = limit or 120
    while #rows > limit do table.remove(rows) end
    return rows
end

function Addon:GetEnhancementResolverRows(playerName, limit)
    local memory = ensureMemory(self)
    local rows, seen = {}, {}
    local function addEnhancement(kind, id, owner, slotName, itemName)
        id = tonumber(id)
        if not id then
            return
        end
        local key = tostring(kind) .. ":" .. tostring(id)
        if seen[key] then
            return
        end
        seen[key] = true
        local name = self:GetEnhancementDisplayName(kind, id)
        local unresolved = (kind == "gem" and name == ("Gem item " .. tostring(id))) or (kind == "enchant" and name == ("Enchant ID " .. tostring(id)))
        table.insert(rows, {
            label = tostring(kind == "gem" and "Gem" or "Enchant") .. " " .. tostring(id),
            detail = tostring(name or "unknown") .. " / seen on " .. tostring(shortName(owner)) .. " " .. tostring(slotName or "gear") .. " / " .. tostring(itemName or ""),
            state = unresolved and "danger" or "expanded",
            routeId = "memory.player",
            params = owner and { playerName = owner } or nil,
            enhancementKind = kind,
            enhancementId = id,
        })
    end
    local function scanProfile(profile)
        if not profile or profile.missing then
            return
        end
        local owner = profile.playerName or (profile.player and profile.player.name)
        for _, item in ipairs((profile.latestGear and profile.latestGear.items) or {}) do
            addEnhancement("enchant", item.enchantId, owner, item.slotName, item.itemName)
            for _, gemId in ipairs(item.gemIds or {}) do
                addEnhancement("gem", gemId, owner, item.slotName, item.itemName)
            end
        end
    end
    if playerName and tostring(playerName) ~= "" then
        scanProfile(self.GetRaidMemoryPlayerProfile and self:GetRaidMemoryPlayerProfile(playerName) or nil)
    else
        for _, player in pairs(memory.players or {}) do
            scanProfile(self.GetRaidMemoryPlayerProfile and self:GetRaidMemoryPlayerProfile(player.name or player.displayName) or nil)
        end
    end
    table.sort(rows, function(left, right)
        if left.state == right.state then
            return tostring(left.label) < tostring(right.label)
        end
        return rowSeverityValue(left.state) > rowSeverityValue(right.state)
    end)
    if #rows == 0 then
        table.insert(rows, routeRow("No enhancement IDs found", "Inspect player gear snapshots to discover enchant and gem IDs.", "memory.players", nil, "muted"))
    end
    addRowsWithPrefix(rows, self.GetGearChangeHistoryRows and self:GetGearChangeHistoryRows(playerName, 8) or {}, "Gear source: ", 8)
    limit = limit or 120
    while #rows > limit do table.remove(rows) end
    return rows
end

function Addon:GetPlayerProfileFilterRows(playerName, raidQuery, limit, sinceDays)
    local raidId = selectedRaidId(self, raidQuery)
    local profile = self.GetRaidMemoryPlayerProfile and self:GetRaidMemoryPlayerProfile(playerName) or nil
    if not profile or profile.missing then
        return { routeRow("No player profile", "Open or scan Raid Memory for this player first.", "memory.players", nil, "muted") }
    end
    local memory = ensureMemory(self)
    sinceDays = tonumber(sinceDays)
    local cutoff = sinceDays and sinceDays > 0 and (now() - sinceDays * 86400) or nil
    local scopeParts = {}
    table.insert(scopeParts, tostring(raidId and ((self.raids and self.raids[raidId] and self.raids[raidId].name) or raidId) or "all raids"))
    table.insert(scopeParts, cutoff and ("last " .. tostring(sinceDays) .. " day(s)") or "all dates")
    local rows = {
        routeRow(shortName(playerName) .. " filtered profile", "Scope: " .. table.concat(scopeParts, " / ") .. ".", "memory.player", { playerName = playerName }, "selected"),
    }
    local scopedSessions, attendance, loot, deaths = 0, 0, 0, 0
    for _, sessionKey in ipairs(memory.sessionOrder or {}) do
        local session = memory.sessions[sessionKey]
        if isRecordedRaidSession(self, session) and (not raidId or session.raidId == raidId) and (not cutoff or (session.startedAt or 0) >= cutoff) then
            scopedSessions = scopedSessions + 1
            local present = session.players and session.players[profile.key]
            if present then
                attendance = attendance + 1
            end
            for _, lootKey in ipairs(session.lootOrder or {}) do
                local entry = memory.lootLog[lootKey]
                if entry and entry.playerKey == profile.key then
                    loot = loot + 1
                end
            end
            for _, death in ipairs(session.deaths or {}) do
                if death.playerKey == profile.key or death.playerName == playerName then
                    deaths = deaths + 1
                end
            end
        end
    end
    table.insert(rows, routeRow("Recorded sessions in scope", tostring(scopedSessions) .. " session(s) match the raid/date filters.", "memory.sessions", nil, scopedSessions == 0 and "selected" or "expanded"))
    table.insert(rows, routeRow("Attendance in scope", tostring(attendance) .. " recorded raid(s).", "memory.attendance", nil, attendance == 0 and "danger" or "expanded"))
    table.insert(rows, routeRow("Loot in scope", tostring(loot) .. " item(s) won.", "memory.loot", nil, loot == 0 and "selected" or "expanded"))
    table.insert(rows, routeRow("Deaths in scope", tostring(deaths) .. " recorded death signal(s).", "tools.deathchain", { playerName = playerName }, deaths > 0 and "selected" or "expanded"))
    addRowsWithPrefix(rows, self.GetPlayerReliabilityTrendRows and self:GetPlayerReliabilityTrendRows(playerName, 8) or {}, "Trend: ", 8)
    limit = limit or 80
    while #rows > limit do table.remove(rows) end
    return rows
end

function Addon:GetRaidReviewInboxRows(sessionId, limit)
    local profilerStartedAt = profilerNowMs()
    local session = latestStoredSession(self, sessionId)
    if not session then
        self:RecordProfilerProviderTiming("GetRaidReviewInboxRows", profilerNowMs() - profilerStartedAt, "empty")
        return { routeRow("No raid review inbox", "Record a raid session to generate post-raid inbox items.", "memory.sessions", nil, "muted") }
    end
    local rows = {
        routeRow("Raid review inbox", sessionDisplayName(session), "memory.session", { sessionId = session.id }, "selected"),
    }
    local noLoot = self.GetRaidMemorySessionNoLootPlayers and self:GetRaidMemorySessionNoLootPlayers(session, 12) or {}
    for _, player in ipairs(noLoot) do
        table.insert(rows, routeRow("No loot: " .. tostring(player.displayName or player.name), "Review attendance, standby, and next-week priority.", "memory.player", { playerName = player.name }, "selected"))
    end
    for _, loot in ipairs(self.GetRaidMemorySessionLootEntries and self:GetRaidMemorySessionLootEntries(session, 20) or {}) do
        table.insert(rows, {
            label = "Loot follow-up: " .. tostring(loot.itemName or loot.itemLink or loot.itemId),
            detail = "Winner " .. tostring(shortName(loot.playerName)) .. " / source " .. tostring(loot.bossName or loot.source or "unknown") .. ".",
            state = "expanded",
            routeId = "tools.lootreceipt",
            params = { itemId = loot.itemId, itemValue = loot.itemLink or loot.itemId },
            itemId = loot.itemId,
            itemName = loot.itemName,
            itemLink = loot.itemLink,
            itemQuality = loot.itemQuality,
        })
    end
    addRowsWithPrefix(rows, self.GetBossPullAutopsyRows and self:GetBossPullAutopsyRows(nil, 10) or {}, "Pull: ", 10)
    addRowsWithPrefix(rows, self.GetWonItemAdoptionRows and self:GetWonItemAdoptionRows(nil, 12) or {}, "Adoption: ", 12)
    limit = limit or 120
    while #rows > limit do table.remove(rows) end
    self:RecordProfilerProviderTiming("GetRaidReviewInboxRows", profilerNowMs() - profilerStartedAt, "rows " .. tostring(#rows))
    return rows
end

function Addon:GetOfficerDecisionHistoryRows(limit)
    local rows = {}
    addRowsWithPrefix(rows, self.GetOfficerChangelogRows and self:GetOfficerChangelogRows(40) or {}, "Change: ", 40)
    addRowsWithPrefix(rows, self.GetLootDecisionReceiptRows and self:GetLootDecisionReceiptRows(nil, 30) or {}, "Receipt: ", 30)
    addRowsWithPrefix(rows, self.GetOfficerAnnotationRows and self:GetOfficerAnnotationRows(30) or {}, "Note: ", 30)
    for _, row in ipairs(self.GetResolvedOfficerQueueRows and self:GetResolvedOfficerQueueRows(nil, 30) or {}) do
        if row.resolutionStatus and row.resolutionStatus ~= "open" then
            row.label = "Queue: " .. tostring(row.label)
            table.insert(rows, row)
        end
    end
    if #rows == 0 then
        table.insert(rows, routeRow("No officer decision history", "Loot receipts, annotations, resolved queue rows, imports, and setup changes will appear here.", "tools.officerdashboard", nil, "muted"))
    end
    limit = limit or 120
    while #rows > limit do table.remove(rows) end
    return rows
end

function Addon:GetProgressionReadinessRows(raidQuery, encounterOrId, limit)
    local encounter = resolveEncounter(self, encounterOrId)
    local raidId = (encounter and encounter.raidId) or selectedRaidId(self, raidQuery)
    local bosses = encounter and { encounter } or (raidId and self:GetBossesForRaid(raidId) or {})
    local rows = {}
    for _, boss in ipairs(bosses) do
        local score, blockers, review = 100, 0, 0
        local function audit(sourceRows, weight)
            for _, row in ipairs(sourceRows or {}) do
                if row.state == "danger" then
                    score = score - weight
                    blockers = blockers + 1
                elseif row.state == "selected" then
                    score = score - math.floor(weight / 2)
                    review = review + 1
                end
            end
        end
        audit(self.GetEncounterConfidenceGateRows and self:GetEncounterConfidenceGateRows(boss, 30) or {}, 8)
        audit(self.GetAssignmentMemoryQualityRows and self:GetAssignmentMemoryQualityRows(boss.raidId, boss, 10) or {}, 10)
        audit(self.GetBossTimerAccuracyRows and self:GetBossTimerAccuracyRows(boss, 30) or {}, 4)
        audit(self.GetBossQAChecklistRows and self:GetBossQAChecklistRows(boss.raidId, boss, 20) or {}, 5)
        score = math.max(0, math.min(100, score))
        table.insert(rows, {
            label = boss.name .. " progression readiness " .. tostring(math.floor(score + 0.5)) .. "/100",
            detail = tostring(blockers) .. " blocker(s), " .. tostring(review) .. " review item(s).",
            state = score < 70 and "danger" or (score < 90 and "selected" or "expanded"),
            routeId = "tools.confidencegate",
            params = { encounterId = boss.id },
            score = score,
        })
    end
    if #rows == 0 then
        table.insert(rows, routeRow("No progression scope", "Choose a raid or boss to score progression readiness.", "raids.home", nil, "muted"))
    end
    table.sort(rows, function(left, right) return (left.score or 0) < (right.score or 0) end)
    limit = limit or 120
    while #rows > limit do table.remove(rows) end
    return rows
end

function Addon:GetDataFreshnessRows(limit)
    local rows = {}
    local generatedAt = self.lootTablesGeneratedAt or "2026-08-14T06:17:55.855Z"
    table.insert(rows, {
        label = "Loot table generation",
        detail = "Generated at " .. tostring(generatedAt) .. " / data version " .. tostring(self.dataVersion or "unknown") .. ".",
        state = "selected",
        routeId = "tools.lootbrowser",
    })
    local stale = 0
    for _, row in ipairs(self.GetDataFixQueueRows and self:GetDataFixQueueRows(nil, 40) or {}) do
        if row.state == "danger" then
            stale = stale + 1
        end
    end
    table.insert(rows, routeRow("Data fix pressure", tostring(stale) .. " urgent generated-data or route QA row(s).", "tools.datafixqueue", nil, stale > 0 and "danger" or "expanded"))
    local lootCount = 0
    for _ in pairs(self.lootByItemId or {}) do lootCount = lootCount + 1 end
    table.insert(rows, routeRow("Loot metadata count", tostring(lootCount) .. " item(s) loaded from generated tables.", "tools.lootbrowser", nil, lootCount == 0 and "danger" or "expanded"))
    table.insert(rows, routeRow("Regeneration command", "Run node tools/generate-loot-tables.mjs when source CSV/Wowhead statistics change.", "tools.datafreshness", nil, "muted"))
    limit = limit or 40
    while #rows > limit do table.remove(rows) end
    return rows
end

local classRoleMap = {
    WARRIOR = "tank/melee",
    PALADIN = "tank/healer/melee",
    HUNTER = "ranged",
    ROGUE = "melee",
    PRIEST = "healer/ranged",
    SHAMAN = "healer/melee/ranged",
    MAGE = "ranged",
    WARLOCK = "ranged/special",
    DRUID = "tank/healer/melee/ranged",
}

function Addon:GetClassRoleCheatSheetRows(encounterOrId, classFile, role, limit)
    local encounter = resolveEncounter(self, encounterOrId)
    if not encounter then
        return { routeRow("No boss selected", "Choose a boss for class and role cheat sheets.", "raids.home", nil, "muted") }
    end
    classFile = tostring(classFile or (select(2, UnitClass and UnitClass("player") or nil)) or ""):upper()
    role = tostring(role or self.mainRole or ""):lower()
    local rows = {
        routeRow(tostring(classFile ~= "" and classFile or "Class") .. " / " .. tostring(role ~= "" and role or "role") .. " on " .. encounter.name, "Class role family: " .. tostring(classRoleMap[classFile] or "unknown") .. ".", "boss.guide", { encounterId = encounter.id, section = "overview" }, "selected"),
    }
    for _, text in ipairs((encounter.roles and encounter.roles[role]) or {}) do
        table.insert(rows, routeRow("Role job", text, "boss.guide", { encounterId = encounter.id, section = "roles" }, "expanded"))
    end
    for _, ability in ipairs(encounter.abilities or {}) do
        local roleText = ability.roleText and (ability.roleText[role] or ability.roleText[classFile:lower()])
        if roleText or ability.priority == "role_warning" then
            table.insert(rows, {
                label = tostring(ability.name or ability.id or "Mechanic"),
                detail = tostring(roleText or ability.normalText or ability.newPlayerText or ability.impact or "Review mechanic."),
                state = ability.priority == "role_warning" and "danger" or "expanded",
                routeId = "boss.guide",
                params = { encounterId = encounter.id, section = "mechanics" },
            })
        end
    end
    limit = limit or 100
    while #rows > limit do table.remove(rows) end
    return rows
end

function Addon:GetReportExportVariantRows(sessionId, limit)
    local variants = {
        { "Discord", "discord", "Post-ready narrative raid report." },
        { "CSV", "csv", "Spreadsheet-safe rows." },
        { "Attendance", "attendance", "One-line attendance list." },
        { "Loot", "loot", "Winner and item list." },
    }
    local rows = {}
    for _, variant in ipairs(variants) do
        local lines = self.GetRaidExportLines and self:GetRaidExportLines(variant[2], sessionId) or {}
        table.insert(rows, {
            label = variant[1] .. " export",
            detail = variant[3] .. " / " .. tostring(#lines) .. " line(s).",
            state = #lines > 1 and "expanded" or "muted",
            routeId = "memory.export",
            params = { sessionId = sessionId, format = variant[2] },
            format = variant[2],
        })
    end
    limit = limit or 40
    while #rows > limit do table.remove(rows) end
    return rows
end

function Addon:GetSavedVariablesGuardRows(limit)
    local rows = {}
    addRowsWithPrefix(rows, self.GetSavedDataSizeRows and self:GetSavedDataSizeRows(20) or {}, "Size: ", 20)
    local memory = ensureMemory(self)
    table.insert(rows, routeRow("Watchdog event rows", tostring(#(memory.runtimeWatchdog.order or {})) .. " runtime diagnostic row(s). Prune with section watchdog.", "tools.watchdog", nil, #(memory.runtimeWatchdog.order or {}) > 90 and "selected" or "expanded"))
    table.insert(rows, routeRow("Trade safety rows", tostring(#(memory.lootTradeSafety.order or {})) .. " trade context row(s). Prune with section trades.", "tools.tradesafety", nil, #(memory.lootTradeSafety.order or {}) > 90 and "selected" or "expanded"))
    table.insert(rows, routeRow("Regression rows", tostring(#(memory.regressionSimulator.order or {})) .. " simulator result row(s). Prune with section regression.", "tools.regression", nil, #(memory.regressionSimulator.order or {}) > 80 and "selected" or "expanded"))
    table.insert(rows, routeRow("Auto-fix suggestions", tostring(#(memory.dataAutoFixQueue.order or {})) .. " boss data suggestion row(s). Prune with section autofix.", "tools.autofix", nil, #(memory.dataAutoFixQueue.order or {}) > 140 and "selected" or "expanded"))
    table.insert(rows, routeRow("Sync diff previews", tostring(#(memory.syncPackDiffs.order or {})) .. " sync preview row(s). Prune with section syncdiff.", "tools.syncdiff", nil, #(memory.syncPackDiffs.order or {}) > 12 and "selected" or "expanded"))
    table.insert(rows, routeRow("Social memory rows", tostring(#(memory.socialMemory.order or {})) .. " evidence row(s). Prune with section social.", "tools.socialmemory", nil, #(memory.socialMemory.order or {}) > 220 and "selected" or "expanded"))
    table.insert(rows, routeRow("Demo tour state", "Step " .. tostring(memory.demoTour.step or 1) .. " / completed " .. tostring(memory.demoTour.completed == true) .. ".", "tools.demotour", nil, "muted"))
    local danger = 0
    for _, row in ipairs(rows) do
        if row.state == "danger" then
            danger = danger + 1
        end
    end
    table.insert(rows, 1, routeRow("SavedVariables guard", tostring(danger) .. " large section(s). Use safe pruning when this grows before raid.", "tools.datasize", nil, danger > 0 and "danger" or "expanded"))
    limit = limit or 80
    while #rows > limit do table.remove(rows) end
    return rows
end

function Addon:GetSavedVariablesQuickGuardRows(limit)
    local memory = ensureMemory(self)
    local charPulls = self.charDB and self.charDB.pullHistory and #self.charDB.pullHistory or 0
    local rows = {
        routeRow("SavedVariables quick guard", tostring(#(memory.sessionOrder or {})) .. " session key(s), " .. tostring(#(memory.lootOrder or {})) .. " loot row(s), " .. tostring(charPulls) .. " character pull(s). Open Saved Data Size for full byte estimates.", "tools.datasize", nil, (#(memory.sessionOrder or {}) > 80 or #(memory.lootOrder or {}) > 600 or charPulls > 80) and "selected" or "expanded"),
        routeRow("Runtime rows", tostring(#(memory.runtimeWatchdog.order or {})) .. " watchdog row(s).", "tools.watchdog", nil, #(memory.runtimeWatchdog.order or {}) > 90 and "selected" or "expanded"),
        routeRow("Recorder/cache maintenance", "Run full storage/cache checks from Saved Data Size or Cache Resolver, not from nested dashboards.", "tools.cache", nil, "muted"),
    }
    limit = limit or 3
    while #rows > limit do table.remove(rows) end
    return rows
end

local function bossDataConfidenceScore(addon, encounter)
    local score = 100
    local blockers, reviews = 0, 0
    local notes = {}
    local function penalize(label, amount, blocker)
        score = score - (tonumber(amount) or 0)
        table.insert(notes, label)
        if blocker then
            blockers = blockers + 1
        else
            reviews = reviews + 1
        end
    end

    local audit = addon.GetEncounterAuditScore and addon:GetEncounterAuditScore(encounter) or { value = 0, notes = { "Audit unavailable" } }
    local auditValue = tonumber(audit.value) or 0
    if auditValue < 80 then
        penalize("audit " .. tostring(auditValue) .. "/100", math.min(35, math.floor((80 - auditValue) * 0.6)), auditValue < 55)
    end

    local abilityCount, missingSpellIds, missingIcons, missingDamage = 0, 0, 0, 0
    for _, ability in ipairs(encounter.abilities or {}) do
        abilityCount = abilityCount + 1
        if not ability.spellId and not ability.spellIds then missingSpellIds = missingSpellIds + 1 end
        if not ability.icon then missingIcons = missingIcons + 1 end
        if not ability.damage and not ability.damageTaken and not ability.impact then missingDamage = missingDamage + 1 end
    end
    if abilityCount == 0 then
        penalize("no ability rows", 18, true)
    else
        if missingSpellIds > 0 then penalize(tostring(missingSpellIds) .. " missing spell id(s)", math.min(18, missingSpellIds * 3), missingSpellIds >= 4) end
        if missingIcons > 0 then penalize(tostring(missingIcons) .. " missing icon(s)", math.min(8, missingIcons), false) end
        if missingDamage > 0 then penalize(tostring(missingDamage) .. " weak damage/impact row(s)", math.min(10, missingDamage), false) end
    end

    local actorCount, actorVisualCount = 0, 0
    for _, actor in ipairs(encounter.actors or {}) do
        actorCount = actorCount + 1
        if actor.npcId or actor.portraitNpcId or actor.icon then
            actorVisualCount = actorVisualCount + 1
        end
    end
    if actorCount > 0 and actorVisualCount < actorCount then
        penalize(tostring(actorCount - actorVisualCount) .. " actor visual gap(s)", math.min(10, actorCount - actorVisualCount), false)
    elseif actorCount == 0 and #(encounter.stages or {}) > 1 then
        penalize("multi-phase fight has no actor rows", 10, false)
    end

    local lootRows = addon.GetEncounterLootRows and addon:GetEncounterLootRows(encounter, 200) or {}
    if #lootRows == 0 then
        penalize("no mapped boss loot", 12, false)
    end
    local templates = addon.GetAssignmentTemplates and addon:GetAssignmentTemplates(encounter.id) or {}
    if #templates == 0 then
        penalize("no assignment template", 10, false)
    end
    local validation = addon.GetContentValidation and addon:GetContentValidation(encounter.id, "encounter") or nil
    if not validation then
        penalize("no local raid validation", 6, false)
    end
    local tuning = (addon.modelTuning and addon.modelTuning[encounter.id]) or encounter.modelTuning
    if not tuning and not encounter.npcId and not encounter.portraitNpcId and actorVisualCount == 0 then
        penalize("no boss model tuning/visual", 8, false)
    end

    score = math.max(0, math.min(100, math.floor(score + 0.5)))
    return score, blockers, reviews, notes, audit
end

local function selectedBosses(addon, raidQuery, encounterOrId)
    local hasRaidQuery = raidQuery ~= nil and tostring(raidQuery) ~= ""
    local encounter = encounterOrId ~= nil and resolveEncounter(addon, encounterOrId) or nil
    if encounter then
        return { encounter }, encounter.raidId
    end
    if not hasRaidQuery then
        encounter = resolveEncounter(addon)
        if encounter then
            return { encounter }, encounter.raidId
        end
    end
    local raidId = selectedRaidId(addon, raidQuery)
    return raidId and addon.GetBossesForRaid and addon:GetBossesForRaid(raidId) or {}, raidId
end

function Addon:GetBossDataConfidenceScoreRows(raidQuery, encounterOrId, limit)
    local bosses, raidId = selectedBosses(self, raidQuery, encounterOrId)
    local rows = {}
    for _, boss in ipairs(bosses) do
        local score, blockers, reviews, notes = bossDataConfidenceScore(self, boss)
        table.insert(rows, {
            label = boss.name .. " data confidence " .. tostring(score) .. "/100",
            detail = tostring(blockers) .. " blocker(s), " .. tostring(reviews) .. " review item(s)" .. (#notes > 0 and (": " .. table.concat(notes, ", ")) or "."),
            state = stateForScore(score),
            routeId = "tools.bossqachecklist",
            params = { encounterId = boss.id, raidId = boss.raidId },
            score = score,
        })
    end
    if #rows == 0 then
        table.insert(rows, routeRow("No boss data scope", "Choose a raid or boss to score boss data confidence.", "raids.home", nil, "muted"))
    end
    table.sort(rows, function(left, right)
        if (left.score or 0) == (right.score or 0) then
            return tostring(left.label) < tostring(right.label)
        end
        return (left.score or 0) < (right.score or 0)
    end)
    if raidId then
        table.insert(rows, 1, routeRow("Boss data score scope", tostring((self.raids and self.raids[raidId] and self.raids[raidId].name) or raidId), "tools.repairinbox", { raidId = raidId }, "selected"))
    end
    limit = limit or 120
    while #rows > limit do table.remove(rows) end
    return rows
end

function Addon:GetBiSWishlistIntelligenceRows(raidQuery, playerName, limit)
    local raidId = selectedRaidId(self, raidQuery)
    playerName = Utils.Trim(playerName or "")
    local rows = {}
    if playerName ~= "" then
        local profile = self.GetRaidMemoryPlayerProfile and self:GetRaidMemoryPlayerProfile(playerName) or nil
        table.insert(rows, routeRow(shortName(playerName) .. " wishlist intelligence", profile and not profile.missing and playerGearSummary(profile) or "No Raid Memory profile yet.", "memory.player", { playerName = playerName }, profile and not profile.missing and "selected" or "danger"))
        addRowsWithPrefix(rows, self.GetUpgradeFinderRows and self:GetUpgradeFinderRows(playerName, 20) or {}, "Upgrade: ", 20)
        addRowsWithPrefix(rows, self.GetWonItemAdoptionRows and self:GetWonItemAdoptionRows(playerName, 12) or {}, "Adoption: ", 12)
        for _, wish in ipairs(self.GetRaidMemoryPlayerWishlist and self:GetRaidMemoryPlayerWishlist(playerName, 30) or {}) do
            local intel = self.lootByItemId and self.lootByItemId[tonumber(wish.itemId or 0)] or nil
            local bestSource
            for _, source in ipairs(intel and intel.sources or {}) do
                if not raidId or source.raidId == raidId then
                    bestSource = source
                    break
                end
            end
            local winners = self.GetRaidMemoryItemWinners and self:GetRaidMemoryItemWinners(wish.itemId, 10) or {}
            table.insert(rows, {
                itemId = wish.itemId,
                itemName = wish.itemName or (intel and intel.name),
                itemLink = wish.itemLink or (intel and intel.itemLink),
                icon = itemIconFor(wish.itemId, wish.itemLink or (intel and intel.itemLink)),
                label = tostring(wish.itemName or (intel and intel.name) or wish.itemId),
                detail = tostring(wish.priority or "Want") .. " / " .. tostring(wish.note or "No note") .. " / " .. tostring(bestSource and (bestSource.sourceName or bestSource.statisticBossName or bestSource.raidName) or "source outside scope") .. " / previous winners " .. tostring(#winners),
                state = bestSource and (#winners > 0 and "selected" or "expanded") or "muted",
                routeId = "tools.lootcouncilv2",
                params = { itemId = wish.itemId, itemValue = wish.itemLink or wish.itemId },
            })
        end
    else
        table.insert(rows, routeRow("BiS/wishlist intelligence", raidId and tostring((self.raids and self.raids[raidId] and self.raids[raidId].name) or raidId) or "All raids", "memory.wishlist", nil, "selected"))
        addRowsWithPrefix(rows, self.GetWishlistCoverageRows and self:GetWishlistCoverageRows(raidId, 30) or {}, "Coverage: ", 30)
        addRowsWithPrefix(rows, self.GetLootWishlistConflictRows and self:GetLootWishlistConflictRows(raidId, 30) or {}, "Conflict: ", 30)
        addRowsWithPrefix(rows, self.GetWishlistAgingRows and self:GetWishlistAgingRows(16) or {}, "Aging: ", 16)
    end
    if #rows <= 1 then
        table.insert(rows, routeRow("No wishlist evidence", "Add wishlist/BiS entries or apply presets before this page can rank upgrades.", "memory.wishlist", nil, "muted"))
    end
    limit = limit or 120
    while #rows > limit do table.remove(rows) end
    return rows
end

function Addon:GetLiveLootCouncilV2Rows(itemValue, limit)
    local entry = latestLootEntry(self, itemValue)
    local itemId = itemIdFromValue(itemValue) or (entry and entry.itemId)
    if not itemId then
        return { routeRow("No epic loot selected", "Wait for the next epic drop or paste an item ID/link.", "tools.lootatlasv2", nil, "muted") }
    end
    local intel = self.lootByItemId and self.lootByItemId[tonumber(itemId)] or nil
    local wishes = self.GetRaidMemoryItemWishlist and self:GetRaidMemoryItemWishlist(itemId, 80) or {}
    local winners = self.GetRaidMemoryItemWinners and self:GetRaidMemoryItemWinners(itemId, 80) or {}
    local topWish, topScore
    for _, wish in ipairs(wishes) do
        local reliability = self.GetRaidMemoryPlayerReliability and self:GetRaidMemoryPlayerReliability(wish.playerName) or nil
        local checks = self.GetRaidMemoryPlayerGearChecks and self:GetRaidMemoryPlayerGearChecks(wish.playerName) or {}
        local score = (reliability and reliability.score or 50) + (#(checks.wishlistEquipped or {}) > 0 and 8 or 0) - (#(checks.wonNotEquipped or {}) * 4)
        if not topScore or score > topScore then
            topWish, topScore = wish, score
        end
    end
    local rows = {
        {
            itemId = itemId,
            itemName = intel and intel.name or (entry and entry.itemName),
            itemLink = (entry and entry.itemLink) or (intel and intel.itemLink),
            icon = itemIconFor(itemId, (entry and entry.itemLink) or (intel and intel.itemLink)),
            label = "Live loot council V2",
            detail = tostring((intel and intel.name) or (entry and entry.itemName) or itemId) .. " / wishes " .. tostring(#wishes) .. " / previous winners " .. tostring(#winners),
            state = #wishes > 0 and "selected" or "expanded",
            routeId = "tools.lootdecision",
            params = { itemId = itemId, itemValue = (entry and entry.itemLink) or itemId },
        },
    }
    if topWish then
        table.insert(rows, routeRow("Suggested first review: " .. shortName(topWish.playerName), "Score " .. tostring(math.floor((topScore or 0) + 0.5)) .. " / " .. tostring(topWish.priority or "Want") .. " / " .. tostring(topWish.note or "No note"), "tools.whoneeds", { itemId = itemId }, "danger"))
    else
        table.insert(rows, routeRow("No wishlist owner", "Decision should rely on role priority, current gear, attendance, and officer notes.", "tools.whoneeds", { itemId = itemId }, "muted"))
    end
    addRowsWithPrefix(rows, self.GetLootDecisionRows and self:GetLootDecisionRows(itemId) or {}, "Item: ", 8)
    addRowsWithPrefix(rows, self.GetWhoNeedsThisRows and self:GetWhoNeedsThisRows(itemId, 20) or {}, "Candidate: ", 20)
    addRowsWithPrefix(rows, self.GetLootDecisionReceiptRows and self:GetLootDecisionReceiptRows(itemId, 8) or {}, "Receipt: ", 8)
    limit = limit or 120
    while #rows > limit do table.remove(rows) end
    return rows
end

function Addon:GetRaidNightTimelineV2Rows(sessionId, limit)
    local session = latestStoredSession(self, sessionId)
    if not session then
        return { routeRow("No recorded raid timeline", "Record a raid to build the visual timeline.", "memory.sessions", nil, "muted") }
    end
    local summary = self.GetRaidMemorySessionSummary and self:GetRaidMemorySessionSummary(session) or {}
    local rows = {
        routeRow("Timeline V2: " .. sessionDisplayName(session), "Clear " .. formatDuration(summary.clearDuration) .. " / bosses " .. tostring(summary.bossKills or 0) .. " / attempts " .. tostring(summary.attempts or 0) .. " / loot " .. tostring(summary.lootCount or 0), "memory.session", { sessionId = session.id }, "selected"),
    }
    addRowsWithPrefix(rows, self.GetRaidTimelineReplayRows and self:GetRaidTimelineReplayRows(session.id, 80) or {}, "Event: ", 80)
    addRowsWithPrefix(rows, self.GetRaidPaceCoachRows and self:GetRaidPaceCoachRows(session.id, 10) or {}, "Pace: ", 10)
    addRowsWithPrefix(rows, self.GetRaidRecapScorecardRows and self:GetRaidRecapScorecardRows(session.id, 10) or {}, "Score: ", 10)
    limit = limit or 120
    while #rows > limit do table.remove(rows) end
    return rows
end

function Addon:GetPlayerRiskRadarRows(limit)
    local rows = {}
    local riskRows = self.GetPlayerRiskRows and self:GetPlayerRiskRows(80) or {}
    local danger, selected = 0, 0
    for _, row in ipairs(riskRows) do
        if row.state == "danger" then danger = danger + 1 elseif row.state == "selected" then selected = selected + 1 end
    end
    table.insert(rows, routeRow("Player risk radar", tostring(danger) .. " high risk / " .. tostring(selected) .. " review player(s).", "tools.risk", nil, danger > 0 and "danger" or (selected > 0 and "selected" or "expanded")))
    addRowsWithPrefix(rows, riskRows, "Roster: ", 40)
    addRowsWithPrefix(rows, self.GetPlayerAbsenceStreakRows and self:GetPlayerAbsenceStreakRows(16) or {}, "Absence: ", 16)
    addRowsWithPrefix(rows, self.GetLootEconomyRows and self:GetLootEconomyRows(16) or {}, "Loot: ", 16)
    limit = limit or 120
    while #rows > limit do table.remove(rows) end
    return rows
end

local function assignmentAckKey(encounterId, playerName)
    return tostring(encounterId or "unknown") .. ":" .. shortName(playerName)
end

function Addon:SetAssignmentAcknowledgement(encounterOrId, playerName, status, note)
    local encounter = resolveEncounter(self, encounterOrId)
    playerName = Utils.Trim(playerName or "")
    if not encounter or playerName == "" then
        return false, "Usage: /coach ack <boss> <player> <accepted|declined|pending|clear> <note>"
    end
    status = tostring(status or "accepted"):lower()
    if status == "yes" or status == "ok" or status == "accept" then status = "accepted" end
    if status == "no" or status == "decline" then status = "declined" end
    local memory = ensureMemory(self)
    local key = assignmentAckKey(encounter.id, playerName)
    if status == "clear" or status == "reset" or status == "open" then
        memory.assignmentAcknowledgements.acks[key] = nil
        removeListValue(memory.assignmentAcknowledgements.order, key)
        self:RecordOfficerChangelog("Assignment ack cleared", encounter.name .. " / " .. shortName(playerName), "tools.assignmentack", { encounterId = encounter.id }, "muted")
        return true, "Assignment acknowledgement cleared."
    end
    if status ~= "accepted" and status ~= "declined" and status ~= "pending" then
        status = "accepted"
    end
    if not memory.assignmentAcknowledgements.acks[key] then
        table.insert(memory.assignmentAcknowledgements.order, 1, key)
    end
    memory.assignmentAcknowledgements.acks[key] = {
        key = key,
        encounterId = encounter.id,
        encounterName = encounter.name,
        playerName = playerName,
        status = status,
        note = Utils.Trim(note or ""),
        updatedAt = now(),
    }
    capOrderedMap(memory.assignmentAcknowledgements.acks, memory.assignmentAcknowledgements.order, 400)
    self:RecordOfficerChangelog("Assignment ack " .. status, encounter.name .. " / " .. shortName(playerName), "tools.assignmentack", { encounterId = encounter.id }, status == "declined" and "danger" or "expanded")
    return true, shortName(playerName) .. " marked " .. status .. " for " .. encounter.name .. "."
end

function Addon:GetAssignmentAcknowledgementRows(encounterOrId, limit)
    local encounter = resolveEncounter(self, encounterOrId)
    if not encounter then
        return { routeRow("No boss selected", "Choose a boss to track assignment acknowledgements.", "tools.assignv2", nil, "muted") }
    end
    local memory = ensureMemory(self)
    local assignments = self.charDB and self.charDB.rosterAssignments and self.charDB.rosterAssignments[encounter.id] or {}
    local rows = {}
    local total, accepted, declined = 0, 0, 0
    for playerName, assignment in pairs(assignments or {}) do
        total = total + 1
        local key = assignmentAckKey(encounter.id, playerName)
        local ack = memory.assignmentAcknowledgements.acks[key]
        if ack and ack.status == "accepted" then accepted = accepted + 1 end
        if ack and ack.status == "declined" then declined = declined + 1 end
        table.insert(rows, {
            label = shortName(playerName) .. " - " .. tostring(assignment.encounterRole or "Assignment"),
            detail = "Ack " .. tostring(ack and ack.status or "pending") .. " / " .. tostring(assignment.position or "No position") .. " / " .. tostring(assignment.customText or "No note") .. (ack and ack.note ~= "" and (" / " .. ack.note) or ""),
            state = ack and (ack.status == "declined" and "danger" or (ack.status == "accepted" and "expanded" or "selected")) or "selected",
            routeId = "memory.player",
            params = { playerName = playerName },
            ackKey = key,
            playerName = playerName,
            encounterId = encounter.id,
        })
    end
    table.insert(rows, 1, routeRow("Assignment acknowledgements", tostring(accepted) .. "/" .. tostring(total) .. " accepted / " .. tostring(declined) .. " declined for " .. encounter.name .. ".", "tools.assignv2", { encounterId = encounter.id }, declined > 0 and "danger" or (accepted < total and "selected" or "expanded")))
    if total == 0 then
        table.insert(rows, routeRow("No assignments saved", "Use Assign V2 or Autofill before requesting acknowledgements.", "tools.assignv2", { encounterId = encounter.id }, "muted"))
    end
    limit = limit or 120
    while #rows > limit do table.remove(rows) end
    return rows
end

function Addon:GetPhasePullChecklistRows(encounterOrId, limit)
    local encounter = resolveEncounter(self, encounterOrId)
    if not encounter then
        return { routeRow("No boss selected", "Choose a boss to build a phase-specific pull checklist.", "raids.home", nil, "muted") }
    end
    local rows = {
        routeRow(encounter.name .. " phase pull checklist", tostring(#(encounter.stages or {})) .. " stage(s), " .. tostring(#(encounter.actors or {})) .. " actor(s), " .. tostring(#(encounter.abilities or {})) .. " mechanic(s).", "boss.guide", { encounterId = encounter.id, section = "overview" }, "selected"),
    }
    for _, stage in ipairs(encounter.stages or {}) do
        table.insert(rows, routeRow(tostring(stage.name or stage.id), tostring(stage.summary or "Stage-specific assignments and mechanic checks."), "boss.guide", { encounterId = encounter.id, stage = stage.id }, "selected"))
        for _, actorId in ipairs(stage.actorIds or {}) do
            local actor
            for _, candidate in ipairs(encounter.actors or {}) do
                if candidate.id == actorId then
                    actor = candidate
                    break
                end
            end
            table.insert(rows, routeRow("Actor: " .. tostring(actor and actor.name or actorId), tostring(actor and (actor.summary or actor.tactic) or "Assign owner and backup."), "tools.assignv2", { encounterId = encounter.id }, "expanded"))
        end
    end
    addRowsWithPrefix(rows, self.GetRaidNightChecklistRows and self:GetRaidNightChecklistRows(encounter) or {}, "Global: ", 12)
    addRowsWithPrefix(rows, self.GetAssignmentAcknowledgementRows and self:GetAssignmentAcknowledgementRows(encounter, 12) or {}, "Ack: ", 12)
    limit = limit or 140
    while #rows > limit do table.remove(rows) end
    return rows
end

function Addon:GetRoleCheatSheetV2Rows(encounterOrId, classFile, role, limit)
    local encounter = resolveEncounter(self, encounterOrId)
    if not encounter then
        return { routeRow("No boss selected", "Choose a boss to build a role cheat sheet.", "raids.home", nil, "muted") }
    end
    classFile = tostring(classFile or (select(2, UnitClass and UnitClass("player") or nil)) or ""):upper()
    role = tostring(role or self.mainRole or "auto"):lower()
    local rows = {
        routeRow("Role sheet V2: " .. encounter.name, tostring(classFile ~= "" and classFile or "CLASS") .. " / " .. tostring(role), "tools.rolepager", { encounterId = encounter.id, role = role }, "selected"),
    }
    addRowsWithPrefix(rows, self.GetClassRoleCheatSheetRows and self:GetClassRoleCheatSheetRows(encounter, classFile, role, 20) or {}, "Job: ", 20)
    addRowsWithPrefix(rows, self.GetRoleOnePagerRows and self:GetRoleOnePagerRows(encounter, role, 20) or {}, "Pager: ", 20)
    for _, ability in ipairs(encounter.abilities or {}) do
        if ability.priority == "role_warning" or ability.roleText then
            local roleText = ability.roleText and (ability.roleText[role] or ability.roleText[classFile:lower()])
            table.insert(rows, {
                label = "Watch: " .. tostring(ability.name or ability.id or "Mechanic"),
                detail = tostring(roleText or ability.normalText or ability.newPlayerText or ability.impact or "React immediately."),
                state = ability.priority == "role_warning" and "danger" or "selected",
                routeId = "boss.guide",
                params = { encounterId = encounter.id, section = "mechanics" },
            })
        end
    end
    limit = limit or 120
    while #rows > limit do table.remove(rows) end
    return rows
end

function Addon:GetDataRepairInboxRows(raidQuery, limit)
    local profilerStartedAt = profilerNowMs()
    local raidId = selectedRaidId(self, raidQuery)
    local rows = {
        routeRow("Data repair inbox", raidId and tostring((self.raids and self.raids[raidId] and self.raids[raidId].name) or raidId) or "All raids", "tools.datafixqueue", raidId and { raidId = raidId } or nil, "selected"),
    }
    addRowsWithPrefix(rows, self.GetDataFixQueueRows and self:GetDataFixQueueRows(raidId, 30) or {}, "Fix: ", 30)
    for _, row in ipairs(self.GetBossDataConfidenceScoreRows and self:GetBossDataConfidenceScoreRows(raidId, nil, 60) or {}) do
        if row.score and row.score < 85 then
            table.insert(rows, {
                label = "Confidence: " .. tostring(row.label),
                detail = row.detail,
                state = row.state,
                routeId = row.routeId,
                params = row.params,
                score = row.score,
            })
        end
    end
    addRowsWithPrefix(rows, self.GetDataFreshnessRows and self:GetDataFreshnessRows(8) or {}, "Freshness: ", 8)
    addRowsWithPrefix(rows, self.GetRouteSmokeRows and self:GetRouteSmokeRows(8) or {}, "Route: ", 8)
    limit = limit or 140
    while #rows > limit do table.remove(rows) end
    self:RecordProfilerProviderTiming("GetDataRepairInboxRows", profilerNowMs() - profilerStartedAt, "rows " .. tostring(#rows))
    return rows
end

local ROLE_HOME_MODE_ORDER = { "auto", "raid_leader", "loot_master", "class_lead", "raider" }
local ROLE_HOME_MODE_LABELS = {
    auto = "Auto",
    raid_leader = "Raid Leader",
    loot_master = "Loot Master",
    class_lead = "Class Lead",
    raider = "Regular Raider",
}
local ROLE_HOME_MODE_ALIASES = {
    auto = "auto",
    leader = "raid_leader",
    raidleader = "raid_leader",
    raid_leader = "raid_leader",
    raidlead = "raid_leader",
    rl = "raid_leader",
    loot = "loot_master",
    lootmaster = "loot_master",
    loot_master = "loot_master",
    lm = "loot_master",
    class = "class_lead",
    classlead = "class_lead",
    class_lead = "class_lead",
    cl = "class_lead",
    raider = "raider",
    regular = "raider",
}

local SYNC_V3_PRIVACY_ORDER = { "public", "officer", "private" }
local SYNC_V3_PRIVACY_LABELS = {
    public = "Public",
    officer = "Officer",
    private = "Private",
}
local SYNC_V3_PRIVACY_DETAILS = {
    public = "Strategy pack only. No assignment acknowledgements, queue state, private tags, notes, or wishlists.",
    officer = "Strategy pack plus assignment acknowledgements and resolved officer queue state.",
    private = "Full trusted-officer scope with strategy, acks, queue, player tags/notes, and wishlists.",
}

local FIRST_RUN_DEMO_TOUR_STEPS = {
    { label = "Open Today", detail = "Start with live context, next actions, loot queue, and the fast raid-night paths.", routeId = "home", state = "selected" },
    { label = "Seed sandbox raid memory", detail = "Create removable SSC sample data for players, loot, timeline, risk, and wishlists.", routeId = "tools.demoharness", state = "expanded" },
    { label = "Review Fix First", detail = "See one ranked list across setup, loot, player risk, and data problems.", routeId = "tools.fixfirst", state = "danger" },
    { label = "Open loot council flow", detail = "Use hoverable item rows, who-needs-this, receipts, and trade safety.", routeId = "tools.lootcouncilv2", state = "selected" },
    { label = "Check a boss guide", detail = "Compare guide mechanics to observed pulls and personal weakness coaching.", routeId = "tools.guidereality", state = "expanded" },
    { label = "Share safely", detail = "Choose Public, Officer, or Private Sync v3 export scope before copying data.", routeId = "tools.syncprivacy", state = "selected" },
}

local function normalizeRoleHomeMode(value)
    local raw = tostring(value or "auto"):lower():gsub("%s+", "_"):gsub("%-", "_")
    local compact = raw:gsub("_", "")
    return ROLE_HOME_MODE_ALIASES[raw] or ROLE_HOME_MODE_ALIASES[compact] or "auto"
end

local function normalizeSyncV3PrivacyLevel(value)
    local raw = tostring(value or "private"):lower():gsub("%s+", "_"):gsub("%-", "_")
    if raw == "pub" or raw == "strategy" then
        return "public"
    elseif raw == "officers" or raw == "trusted" then
        return "officer"
    elseif raw == "full" or raw == "trusted_private" then
        return "private"
    elseif raw == "public" or raw == "officer" or raw == "private" then
        return raw
    end
    return "private"
end

local function countRowsByState(rows)
    local danger, selected, expanded, muted = 0, 0, 0, 0
    for _, row in ipairs(rows or {}) do
        if row.state == "danger" then
            danger = danger + 1
        elseif row.state == "selected" then
            selected = selected + 1
        elseif row.state == "expanded" then
            expanded = expanded + 1
        elseif row.state == "muted" then
            muted = muted + 1
        end
    end
    return danger, selected, expanded, muted
end

local function appendRowsWithWeight(rows, sourceRows, prefix, limit, baseWeight)
    local count = 0
    for _, row in ipairs(sourceRows or {}) do
        count = count + 1
        if not limit or count <= limit then
            table.insert(rows, {
                label = tostring(prefix or "") .. tostring(row.label or row.title or "Row"),
                detail = row.detail,
                state = row.state,
                routeId = row.routeId,
                params = row.params,
                itemId = row.itemId,
                itemName = row.itemName,
                itemLink = row.itemLink,
                icon = row.icon,
                weight = (row.weight or baseWeight or 0) + (row.state == "danger" and 15 or (row.state == "selected" and 5 or 0)),
            })
        end
    end
end

local function trimChatLine(line)
    line = tostring(line or "")
    if line:len() > 230 then
        return line:sub(1, 227) .. "..."
    end
    return line
end

local function defaultGroupChannel(addon, preferWarning)
    return addon.Utils and addon.Utils.GetDefaultGroupChatChannel and addon.Utils.GetDefaultGroupChatChannel(preferWarning) or nil
end

local function sendChatOrPrint(addon, lines, channel, preferWarning)
    channel = channel or defaultGroupChannel(addon, preferWarning)
    if not channel or not SendChatMessage then
        for _, line in ipairs(lines or {}) do
            addon:Print(trimChatLine(line))
        end
        return false, "No group chat available. Printed locally."
    end
    for _, line in ipairs(lines or {}) do
        SendChatMessage(trimChatLine(line), channel)
    end
    return true, "Sent to " .. tostring(channel) .. "."
end

local function formatLargeNumber(value)
    value = tonumber(value) or 0
    if value >= 1000000 then
        return string.format("%.1fm", value / 1000000)
    elseif value >= 1000 then
        return string.format("%.1fk", value / 1000)
    end
    return tostring(math.floor(value + 0.5))
end

local function playerNameMatches(left, right)
    left = shortName(left):lower()
    right = shortName(right):lower()
    return left ~= "" and right ~= "" and left == right
end

local function roleModeEffective(addon)
    local data = productivityData(addon)
    local mode = normalizeRoleHomeMode(data.roleHomeMode)
    if mode ~= "auto" then
        return mode, mode
    end
    local effective = "raider"
    if addon.Utils and addon.Utils.IsLeaderOrAssistant and addon.Utils.IsLeaderOrAssistant() then
        effective = "raid_leader"
    elseif latestLootEntry(addon) then
        effective = "loot_master"
    elseif addon.mainRole == "healer" or addon.mainRole == "tank" then
        effective = "class_lead"
    end
    return "auto", effective
end

function Addon:GetRoleHomeMode()
    local data = productivityData(self)
    data.roleHomeMode = normalizeRoleHomeMode(data.roleHomeMode)
    return data.roleHomeMode
end

function Addon:SetRoleHomeMode(mode)
    local normalized = normalizeRoleHomeMode(mode)
    local data = productivityData(self)
    data.roleHomeMode = normalized
    self:RecordOfficerChangelog("Role home mode", "Set to " .. tostring(ROLE_HOME_MODE_LABELS[normalized] or normalized) .. ".", "tools.rolemode", nil, "selected")
    return true, "Role home mode set to " .. tostring(ROLE_HOME_MODE_LABELS[normalized] or normalized) .. "."
end

function Addon:GetRoleHomeModeRows(limit)
    local savedMode, effectiveMode = roleModeEffective(self)
    local raidId = selectedRaidId(self)
    local encounter = resolveEncounter(self)
    local rows = {
        routeRow("Role home mode", "Saved " .. tostring(ROLE_HOME_MODE_LABELS[savedMode]) .. " / effective " .. tostring(ROLE_HOME_MODE_LABELS[effectiveMode]) .. ".", "tools.rolemode", nil, "selected"),
    }
    for _, mode in ipairs(ROLE_HOME_MODE_ORDER) do
        table.insert(rows, routeRow(ROLE_HOME_MODE_LABELS[mode], mode == "auto" and "Auto chooses raid lead, loot master, class lead, or raider from current context." or "Click to make this the first-screen priority mode.", "tools.rolemode", { mode = mode }, mode == savedMode and "selected" or "expanded"))
    end
    local focus = {
        raid_leader = {
            { "Fix First", "Single ranked list across setup, loot, players, data, and runtime issues.", "tools.fixfirst", encounter and { encounterId = encounter.id, raidId = encounter.raidId } or (raidId and { raidId = raidId } or nil), "danger" },
            { "Pull Broadcast", "One-button readiness summary for raid chat.", "tools.pullbroadcast", encounter and { encounterId = encounter.id, raidId = encounter.raidId } or nil, "selected" },
            { "Voice Script", "Short pre-pull callout script per boss and phase.", "tools.voicescript", encounter and { encounterId = encounter.id } or nil, "expanded" },
            { "Watchdog", "Lua errors, blocked actions, route smoke, item cache, and model load issues.", "tools.watchdog", nil, "danger" },
        },
        loot_master = {
            { "Loot Council V2", "Live epic-item decision flow with hoverable rows.", "tools.lootcouncilv2", nil, "selected" },
            { "Trade Safety", "Before/after Gargul trade guard with recipient, reason, winners, and receipts.", "tools.tradesafety", nil, "danger" },
            { "Loot Drama", "Prior winners and who-needs-this signals before awarding.", "tools.lootdrama", nil, "danger" },
            { "Loot Atlas V2", "Filtered hoverable boss loot grid.", "tools.lootatlasv2", raidId and { raidId = raidId } or nil, "expanded" },
        },
        class_lead = {
            { "Role Sheet V2", "Class/role one-pager for the current boss.", "tools.rolecheatsheetv2", encounter and { encounterId = encounter.id, role = self.mainRole } or { role = self.mainRole }, "selected" },
            { "Personal Coach", "Repeated mechanic mistakes prioritized by player.", "tools.personalcoach", encounter and { encounterId = encounter.id }, "danger" },
            { "Assignment Ack", "Accepted, declined, and pending assignment confirmations.", "tools.assignmentack", encounter and { encounterId = encounter.id } or nil, "selected" },
            { "Guide Reality", "Guide timing/damage versus observed combat-log evidence.", "tools.guidereality", encounter and { encounterId = encounter.id } or nil, "expanded" },
        },
        raider = {
            { "Personal Prep", "Your role, gear, enchants, wishlist, and consumables.", "tools.personalprep", nil, "selected" },
            { "Personal Coach", "Mechanics you personally need to fix first.", "tools.personalcoach", encounter and { encounterId = encounter.id }, "danger" },
            { "Role Sheet V2", "Your compact boss job sheet.", "tools.rolecheatsheetv2", encounter and { encounterId = encounter.id, role = self.mainRole } or { role = self.mainRole }, "selected" },
            { "Demo Tour", "Practice the major flows with sandbox data.", "tools.demotour", nil, "expanded" },
        },
    }
    for _, row in ipairs(focus[effectiveMode] or {}) do
        table.insert(rows, routeRow(row[1], row[2], row[3], row[4], row[5]))
    end
    limit = limit or 40
    while #rows > limit do table.remove(rows) end
    return rows
end

function Addon:BuildPullReadinessBroadcastLines(encounterOrId, raidQuery)
    local encounter = resolveEncounter(self, encounterOrId)
    local raidId = (encounter and encounter.raidId) or selectedRaidId(self, raidQuery)
    local readinessRows = self.GetRaidReadinessRows and self:GetRaidReadinessRows(encounter) or {}
    local readinessDanger, readinessReview = countRowsByState(readinessRows)
    local ackRows = self.GetAssignmentAcknowledgementRows and self:GetAssignmentAcknowledgementRows(encounter, 120) or {}
    local ackTotal, ackAccepted, ackDeclined = 0, 0, 0
    for _, row in ipairs(ackRows or {}) do
        if row.ackKey then
            ackTotal = ackTotal + 1
            local detail = tostring(row.detail or "")
            if detail:find("Ack accepted", 1, true) then
                ackAccepted = ackAccepted + 1
            elseif detail:find("Ack declined", 1, true) then
                ackDeclined = ackDeclined + 1
            end
        end
    end
    local riskDanger = 0
    for _, row in ipairs(self.GetPlayerRiskRadarRows and self:GetPlayerRiskRadarRows(12) or {}) do
        if row.state == "danger" then
            riskDanger = riskDanger + 1
        end
    end
    local dataDanger = 0
    for _, row in ipairs(self.GetBossDataConfidenceScoreRows and self:GetBossDataConfidenceScoreRows(raidId, encounter, 40) or {}) do
        if row.state == "danger" or (row.score and row.score < 85) then
            dataDanger = dataDanger + 1
        end
    end
    local latest = latestLootEntry(self)
    local bossName = encounter and encounter.name or (self.raids and self.raids[raidId] and self.raids[raidId].name) or "current raid"
    local lines = {
        "[TRC] Pull readiness: " .. tostring(bossName),
        "Readiness blockers " .. tostring(readinessDanger) .. ", review " .. tostring(readinessReview) .. ".",
        ackTotal > 0 and ("Assignments accepted " .. tostring(ackAccepted) .. "/" .. tostring(ackTotal) .. ", declined " .. tostring(ackDeclined) .. ".") or "Assignments: no saved acknowledgement board.",
        "Risk/data: " .. tostring(riskDanger) .. " risky player row(s), " .. tostring(dataDanger) .. " boss-data repair row(s).",
        latest and ("Loot pending: " .. tostring(latest.itemName or latest.itemLink or latest.itemId) .. " -> " .. tostring(shortName(latest.playerName or "unassigned")) .. ".") or "Loot pending: none tracked.",
        "Next: /coach fixfirst or /coach voicescript for the short call.",
    }
    return lines
end

function Addon:BroadcastPullReadinessSummary(encounterOrId, raidQuery, channel)
    return sendChatOrPrint(self, self:BuildPullReadinessBroadcastLines(encounterOrId, raidQuery), channel, false)
end

function Addon:GetPullReadinessBroadcastRows(encounterOrId, raidQuery, limit)
    local encounter = resolveEncounter(self, encounterOrId)
    local raidId = (encounter and encounter.raidId) or selectedRaidId(self, raidQuery)
    local rows = {
        routeRow("Pull readiness broadcast", "One clean chat summary for " .. tostring(encounter and encounter.name or "current raid") .. ".", "tools.pullbroadcast", encounter and { encounterId = encounter.id, raidId = raidId } or (raidId and { raidId = raidId } or nil), "selected"),
    }
    for index, line in ipairs(self:BuildPullReadinessBroadcastLines(encounter, raidId)) do
        table.insert(rows, routeRow("Line " .. tostring(index), line, "tools.pullbroadcast", encounter and { encounterId = encounter.id, raidId = raidId } or nil, index == 1 and "selected" or "expanded"))
    end
    appendRowsWithWeight(rows, self.GetRaidReadinessRows and self:GetRaidReadinessRows(encounter) or {}, "Readiness: ", 8, 50)
    appendRowsWithWeight(rows, self.GetAssignmentAcknowledgementRows and self:GetAssignmentAcknowledgementRows(encounter, 8) or {}, "Ack: ", 8, 45)
    limit = limit or 80
    while #rows > limit do table.remove(rows) end
    return rows
end

function Addon:GetObservedGuideRealityRows(encounterOrId, limit)
    local encounter = resolveEncounter(self, encounterOrId)
    if not encounter then
        return { routeRow("No boss selected", "Choose a boss to compare guide timing and observed combat-log reality.", "raids.home", nil, "muted") }
    end
    local observedById, observedByName = {}, {}
    local pullCount, killCount, totalDuration = 0, 0, 0
    for _, pull in ipairs((self.charDB and self.charDB.pullHistory) or {}) do
        if pull and pull.encounterId == encounter.id then
            pullCount = pullCount + 1
            if pull.success then killCount = killCount + 1 end
            totalDuration = totalDuration + (tonumber(pull.duration) or 0)
            for abilityId, data in pairs(pull.damageByAbility or {}) do
                local key = tostring(abilityId)
                local row = observedById[key] or { name = data.name, count = 0, amount = 0, pulls = 0 }
                row.count = row.count + (tonumber(data.count) or 0)
                row.amount = row.amount + (tonumber(data.amount) or 0)
                row.pulls = row.pulls + 1
                observedById[key] = row
                if data.name then
                    observedByName[normalizeSearch(data.name)] = row
                end
            end
        end
    end
    local rows = {
        routeRow("Observed vs guide: " .. encounter.name, tostring(pullCount) .. " pull(s), " .. tostring(killCount) .. " kill(s), avg duration " .. formatDuration(pullCount > 0 and totalDuration / pullCount or nil) .. ".", "boss.guide", { encounterId = encounter.id, section = "mechanics" }, pullCount == 0 and "muted" or "selected"),
    }
    local abilities = self.Utils.CopyTable(encounter.abilities or {})
    table.sort(abilities, function(left, right)
        return self:GetAlertPriority(left.priority) > self:GetAlertPriority(right.priority)
    end)
    for _, ability in ipairs(abilities) do
        local observed = observedById[tostring(ability.id)] or observedByName[normalizeSearch(ability.name)]
        local timing = self.FormatSpellTiming and self:FormatSpellTiming(encounter, ability) or tostring(ability.cooldown or ability.frequency or ability.interval or "timing unknown")
        local damage = self.GetSpellDamageText and self:GetSpellDamageText(ability) or tostring(ability.damage or ability.healing or ability.impact or "damage unknown")
        local observedText = observed and (tostring(observed.count or 0) .. " event(s), " .. formatLargeNumber(observed.amount or 0) .. " observed damage, seen in " .. tostring(observed.pulls or 0) .. " pull(s)") or "no matching observed combat-log events"
        table.insert(rows, {
            label = tostring(ability.name or ability.id),
            detail = "Guide: " .. tostring(timing) .. " / " .. tostring(damage) .. ". Observed: " .. observedText .. ".",
            state = observed and "expanded" or (pullCount > 0 and "danger" or "muted"),
            routeId = "boss.guide",
            params = { encounterId = encounter.id, section = "mechanics", abilityId = ability.id },
            abilityId = ability.id,
        })
    end
    appendRowsWithWeight(rows, self.GetBossTimerAccuracyRows and self:GetBossTimerAccuracyRows(encounter, 8) or {}, "Timer: ", 8, 35)
    limit = limit or 120
    while #rows > limit do table.remove(rows) end
    return rows
end

function Addon:SetOfficerSyncV3PrivacyLevel(level)
    local normalized = normalizeSyncV3PrivacyLevel(level)
    local data = productivityData(self)
    data.syncV3PrivacyLevel = normalized
    self:RecordOfficerChangelog("Sync v3 privacy", "Set to " .. tostring(SYNC_V3_PRIVACY_LABELS[normalized]) .. ".", "tools.syncprivacy", nil, "selected")
    return true, "Officer Sync v3 privacy set to " .. tostring(SYNC_V3_PRIVACY_LABELS[normalized]) .. "."
end

function Addon:GetOfficerSyncV3PrivacyLevel()
    local data = productivityData(self)
    data.syncV3PrivacyLevel = normalizeSyncV3PrivacyLevel(data.syncV3PrivacyLevel)
    return data.syncV3PrivacyLevel
end

function Addon:GetOfficerSyncPrivacyRows(raidQuery, limit)
    local raidId = selectedRaidId(self, raidQuery)
    local currentLevel = self:GetOfficerSyncV3PrivacyLevel()
    local rows = {
        routeRow("Sync v3 privacy", "Current scope: " .. tostring(SYNC_V3_PRIVACY_LABELS[currentLevel]) .. ".", "tools.syncv3", raidId and { raidId = raidId, privacyLevel = currentLevel } or nil, "selected"),
    }
    for _, level in ipairs(SYNC_V3_PRIVACY_ORDER) do
        local export = self.ExportOfficerSyncPackV3 and self:ExportOfficerSyncPackV3(raidId, level) or nil
        table.insert(rows, routeRow(SYNC_V3_PRIVACY_LABELS[level], tostring(SYNC_V3_PRIVACY_DETAILS[level]) .. " Export size " .. tostring(export and export:len() or 0) .. " characters.", "tools.syncprivacy", { raidId = raidId, privacyLevel = level }, level == currentLevel and "selected" or "expanded"))
    end
    limit = limit or 30
    while #rows > limit do table.remove(rows) end
    return rows
end

function Addon:RecordRuntimeWatchdogEvent(eventName, ...)
    local memory = ensureMemory(self)
    local args = {}
    for index = 1, math.min(5, select("#", ...)) do
        args[index] = tostring(select(index, ...))
    end
    local message = args[1] or ""
    eventName = tostring(eventName or "runtime")
    if eventName == "ADDON_ACTION_BLOCKED" or eventName == "ADDON_ACTION_FORBIDDEN" then
        message = tostring(args[1] or "addon") .. " blocked action " .. tostring(args[2] or "unknown")
    elseif eventName == "MODEL_LOAD_FAILED" then
        message = "Creature model failed: " .. tostring(args[1] or "unknown")
    elseif eventName == "ROUTE_FAILED" then
        message = tostring(args[1] or "Route failed")
    end
    local key = recordKey("watch")
    memory.runtimeWatchdog.events[key] = {
        key = key,
        eventName = eventName,
        message = message,
        args = args,
        timestamp = now(),
        inCombat = InCombatLockdown and InCombatLockdown() or false,
    }
    table.insert(memory.runtimeWatchdog.order, 1, key)
    capOrderedMap(memory.runtimeWatchdog.events, memory.runtimeWatchdog.order, 160)
    return key
end

function Addon:ClearRuntimeWatchdogEvents()
    local memory = ensureMemory(self)
    memory.runtimeWatchdog.events = {}
    memory.runtimeWatchdog.order = {}
    self:RecordOfficerChangelog("Watchdog cleared", "Runtime watchdog events were cleared.", "tools.watchdog", nil, "muted")
    return true, "Runtime watchdog cleared."
end

function Addon:GetRuntimeWatchdogRows(limit)
    local profilerStartedAt = profilerNowMs()
    local memory = ensureMemory(self)
    local rows = {}
    local eventCount, dangerEvents = #(memory.runtimeWatchdog.order or {}), 0
    for _, key in ipairs(memory.runtimeWatchdog.order or {}) do
        local event = memory.runtimeWatchdog.events[key]
        if event and (event.eventName == "LUA_ERROR" or event.eventName == "ADDON_ACTION_BLOCKED" or event.eventName == "ADDON_ACTION_FORBIDDEN" or event.eventName == "MODEL_LOAD_FAILED" or event.eventName == "ROUTE_FAILED") then
            dangerEvents = dangerEvents + 1
        end
    end
    table.insert(rows, routeRow("Raid error watchdog", tostring(eventCount) .. " runtime event(s), " .. tostring(dangerEvents) .. " blocker(s).", "tools.watchdog", nil, dangerEvents > 0 and "danger" or "expanded"))
    local smokeDanger = 0
    local lastSmokeAt = memory.routeSmoke and memory.routeSmoke.lastRunAt or nil
    for _, key in ipairs((memory.routeSmoke and memory.routeSmoke.order) or {}) do
        local result = memory.routeSmoke.results[key]
        if result and result.state == "danger" then
            smokeDanger = smokeDanger + 1
        end
    end
    table.insert(rows, routeRow("Route smoke", tostring(smokeDanger) .. " failed route(s)." .. (lastSmokeAt and (" Last run " .. formatDate(lastSmokeAt) .. ".") or " Not run yet."), "tools.routesmoke", nil, smokeDanger > 0 and "danger" or "expanded"))
    local embedded = limit and limit <= 20
    local cacheBudget = embedded and 80 or 800
    local cache = self.ResolveItemCacheNow and self:ResolveItemCacheNow(cacheBudget) or nil
    table.insert(rows, routeRow("Item cache", cache and ("Client tooltips pending " .. tostring(cache.pending or 0) .. " / display missing " .. tostring(cache.displayPending or 0) .. " / actionable " .. tostring(cache.pendingActionable or 0) .. ".") or "GetItemInfo unavailable outside WoW.", "tools.cache", nil, cache and ((cache.pendingActionable or 0) > 0 and "danger" or ((cache.displayPending or 0) > 0 and "selected" or "expanded")) or "muted"))
    if embedded then
        addRowsWithPrefix(rows, self.GetSavedVariablesQuickGuardRows and self:GetSavedVariablesQuickGuardRows(3) or {}, "Storage: ", 3)
    else
        addRowsWithPrefix(rows, self.GetSavedVariablesGuardRows and self:GetSavedVariablesGuardRows(5) or {}, "Storage: ", 5)
    end
    for _, key in ipairs(memory.runtimeWatchdog.order or {}) do
        local event = memory.runtimeWatchdog.events[key]
        if event then
            local state = (event.eventName == "LUA_ERROR" or event.eventName == "MODEL_LOAD_FAILED" or event.eventName == "ROUTE_FAILED" or event.eventName == "ADDON_ACTION_BLOCKED" or event.eventName == "ADDON_ACTION_FORBIDDEN") and "danger" or "selected"
            table.insert(rows, routeRow(tostring(event.eventName), formatDate(event.timestamp) .. " / " .. tostring(event.message or "") .. (event.inCombat and " / combat lockdown" or ""), "tools.watchdog", nil, state))
        end
    end
    limit = limit or 120
    while #rows > limit do table.remove(rows) end
    self:RecordProfilerProviderTiming("GetRuntimeWatchdogRows", profilerNowMs() - profilerStartedAt, "rows " .. tostring(#rows))
    return rows
end

local FIX_FIRST_CACHE_TTL = 20
local FIX_FIRST_REFRESH_DELAY = 1.5
local FIX_FIRST_REFRESH_COOLDOWN = 8

local function fixFirstCacheKey(raidId, encounterOrId)
    local encounterId = type(encounterOrId) == "table" and encounterOrId.id or encounterOrId
    return tostring(raidId or "none") .. ":" .. tostring(encounterId or "none")
end

local function storeFixFirstCache(addon, raidId, encounterOrId, rows)
    addon._trcFixFirstRowsCache = addon._trcFixFirstRowsCache or {}
    addon._trcFixFirstRowsCache[fixFirstCacheKey(raidId, encounterOrId)] = {
        builtAt = currentTime(),
        rows = copyRouteRows(rows),
    }
end

function Addon:ScheduleFixFirstRowsRefresh(raidQuery, encounterOrId, limit, options)
    options = options or {}
    if not C_Timer or not C_Timer.After then
        return false, "timer-unavailable"
    end
    if InCombatLockdown and InCombatLockdown() then
        return false, "combat"
    end

    local encounter = resolveEncounter(self, encounterOrId)
    local raidId = (encounter and encounter.raidId) or selectedRaidId(self, raidQuery)
    local encounterId = encounter and encounter.id or encounterOrId
    local key = fixFirstCacheKey(raidId, encounterId)
    local refreshes = self._trcFixFirstRowsRefreshes or {}
    self._trcFixFirstRowsRefreshes = refreshes

    local current = currentTime()
    local cooldown = tonumber(options.cooldown) or FIX_FIRST_REFRESH_COOLDOWN
    if refreshes[key] and current - refreshes[key] < cooldown then
        return false, "cooldown"
    end
    refreshes[key] = current

    local targetRaidId = raidId
    local targetEncounterId = encounterId
    local targetLimit = tonumber(limit) or 12
    local delay = tonumber(options.delay) or FIX_FIRST_REFRESH_DELAY
    C_Timer.After(delay, function()
        if InCombatLockdown and InCombatLockdown() then
            return
        end
        if Addon.GetFixFirstRows then
            Addon:GetFixFirstRows(targetRaidId, targetEncounterId, targetLimit)
        end
    end)
    return true
end

function Addon:GetCachedFixFirstRows(raidQuery, encounterOrId, limit, options)
    options = options or {}
    local encounter = resolveEncounter(self, encounterOrId)
    local raidId = (encounter and encounter.raidId) or selectedRaidId(self, raidQuery)
    local encounterId = encounter and encounter.id or encounterOrId
    local key = fixFirstCacheKey(raidId, encounterId)
    local cache = self._trcFixFirstRowsCache and self._trcFixFirstRowsCache[key] or nil
    local ttl = tonumber(options.ttl) or FIX_FIRST_CACHE_TTL
    local cacheAge = cache and (currentTime() - (cache.builtAt or 0)) or nil
    local rows = {}
    if cache and cache.rows and ((cacheAge or ttl + 1) <= ttl or options.allowStale == true) then
        rows = copyRouteRows(cache.rows, limit, { skipHeader = options.skipHeader ~= false })
    end
    if options.scheduleRefresh == true and (not cache or (cacheAge or ttl + 1) > ttl) then
        self:ScheduleFixFirstRowsRefresh(raidId, encounterId, options.refreshLimit or 12, options)
    end
    return rows
end

function Addon:GetFixFirstRows(raidQuery, encounterOrId, limit)
    local profilerStartedAt = profilerNowMs()
    local encounter = resolveEncounter(self, encounterOrId)
    local raidId = (encounter and encounter.raidId) or selectedRaidId(self, raidQuery)
    local header = routeRow("What should I fix first?", tostring(encounter and encounter.name or (self.raids and self.raids[raidId] and self.raids[raidId].name) or "current raid") .. " prioritized across setup, loot, players, data, and runtime.", "tools.fixfirst", encounter and { encounterId = encounter.id, raidId = raidId } or (raidId and { raidId = raidId } or nil), "selected")
    header.weight = 1000
    local rows = { header }
    appendRowsWithWeight(rows, self.GetProductPerfectionRows and self:GetProductPerfectionRows(raidId, encounter, 10) or {}, "Perfect: ", 10, 90)
    appendRowsWithWeight(rows, self.GetSmartTodoRows and self:GetSmartTodoRows(raidId, encounter, 20) or {}, "TODO: ", 20, 80)
    appendRowsWithWeight(rows, self.GetRuntimeWatchdogRows and self:GetRuntimeWatchdogRows(12) or {}, "Runtime: ", 12, 76)
    appendRowsWithWeight(rows, self.GetPullReadinessBroadcastRows and self:GetPullReadinessBroadcastRows(encounter, raidId, 8) or {}, "Pull: ", 8, 68)
    appendRowsWithWeight(rows, self.GetPullReadinessAutoGateRows and self:GetPullReadinessAutoGateRows(encounter, raidId, 8) or {}, "Auto-gate: ", 8, 69)
    appendRowsWithWeight(rows, self.GetNextThirtySecondsRows and self:GetNextThirtySecondsRows(encounter, 8) or {}, "Next: ", 8, 67)
    appendRowsWithWeight(rows, self.GetAssignmentConflictRows and self:GetAssignmentConflictRows(raidId, encounter, 8) or {}, "Assign: ", 8, 66)
    appendRowsWithWeight(rows, self.GetWipeRootCauseRows and self:GetWipeRootCauseRows(raidId, encounter, 8) or {}, "Wipe: ", 8, 66)
    appendRowsWithWeight(rows, self.GetMechanicFailureOwnershipRows and self:GetMechanicFailureOwnershipRows(encounter, 8) or {}, "Failure: ", 8, 65)
    appendRowsWithWeight(rows, self.GetReadinessInspectionQueueRows and self:GetReadinessInspectionQueueRows(raidId, 8) or {}, "Inspect: ", 8, 65)
    appendRowsWithWeight(rows, self.GetLootTradeSafetyRows and self:GetLootTradeSafetyRows(nil, 8) or {}, "Loot trade: ", 8, 64)
    appendRowsWithWeight(rows, self.GetMechanicOwnershipMatrixRows and self:GetMechanicOwnershipMatrixRows(encounter, 8) or {}, "Owners: ", 8, 63)
    appendRowsWithWeight(rows, self.GetDataRepairInboxRows and self:GetDataRepairInboxRows(raidId, 12) or {}, "Data: ", 12, 62)
    appendRowsWithWeight(rows, self.GetFullQADashboardRows and self:GetFullQADashboardRows(raidId, 8) or {}, "QA: ", 8, 61)
    appendRowsWithWeight(rows, self.GetBossDataAutoFixRows and self:GetBossDataAutoFixRows(raidId, encounter, 8) or {}, "Auto-Fix: ", 8, 60)
    appendRowsWithWeight(rows, self.GetEncounterRegressionRows and self:GetEncounterRegressionRows(raidId, encounter, 8) or {}, "Regression: ", 8, 59)
    appendRowsWithWeight(rows, self.GetLiveRecorderCaptureGoalRows and self:GetLiveRecorderCaptureGoalRows(raidId, encounter, 8) or {}, "Capture: ", 8, 58)
    appendRowsWithWeight(rows, self.GetObservedTimerCalibrationRows and self:GetObservedTimerCalibrationRows(raidId, encounter, 8) or {}, "Timer Cal: ", 8, 57)
    appendRowsWithWeight(rows, self.GetBossDataSourceAuditRows and self:GetBossDataSourceAuditRows(raidId, encounter, 8) or {}, "Source: ", 8, 57)
    appendRowsWithWeight(rows, self.GetBossDataDiffReviewRows and self:GetBossDataDiffReviewRows(raidId, encounter, 8) or {}, "Diff: ", 8, 56)
    appendRowsWithWeight(rows, self.GetBossFarmAutomationRows and self:GetBossFarmAutomationRows(raidId, 8) or {}, "Farm Auto: ", 8, 54)
    appendRowsWithWeight(rows, self.GetWishlistAgingRows and self:GetWishlistAgingRows(8) or {}, "Wishlist: ", 8, 52)
    table.sort(rows, function(left, right)
        if (left.weight or 0) == (right.weight or 0) then
            return tostring(left.label) < tostring(right.label)
        end
        return (left.weight or 0) > (right.weight or 0)
    end)
    if #rows == 1 then
        table.insert(rows, routeRow("No urgent fixes", "No high-priority setup, runtime, loot, player, or data issue is visible right now.", "tools.officerdashboard", raidId and { raidId = raidId } or nil, "expanded"))
    end
    limit = limit or 120
    while #rows > limit do table.remove(rows) end
    storeFixFirstCache(self, raidId, encounter and encounter.id or encounterOrId, rows)
    self:RecordProfilerProviderTiming("GetFixFirstRows", profilerNowMs() - profilerStartedAt, "rows " .. tostring(#rows))
    return rows
end

function Addon:GetPersonalWeaknessCoachingRows(encounterOrId, playerName, limit)
    local encounter = resolveEncounter(self, encounterOrId)
    playerName = playerName and playerName ~= "" and playerName or (UnitName and UnitName("player") or "")
    local mechanicCounts = {}
    local pullsChecked, deaths = 0, 0
    for _, pull in ipairs((self.charDB and self.charDB.pullHistory) or {}) do
        if pull and (not encounter or pull.encounterId == encounter.id) then
            pullsChecked = pullsChecked + 1
            for _, death in ipairs(pull.deaths or {}) do
                if playerNameMatches(death.name, playerName) then
                    deaths = deaths + 1
                    local key = death.lastAlert and death.lastAlert.abilityId or "death"
                    mechanicCounts[key] = mechanicCounts[key] or { key = key, name = (death.lastAlert and death.lastAlert.text) or "Death chain", count = 0, deaths = 0 }
                    mechanicCounts[key].count = mechanicCounts[key].count + 1
                    mechanicCounts[key].deaths = (mechanicCounts[key].deaths or 0) + 1
                end
            end
            for abilityId, data in pairs(pull.avoidable or {}) do
                for hitPlayer, count in pairs(data.players or {}) do
                    if playerNameMatches(hitPlayer, playerName) then
                        mechanicCounts[abilityId] = mechanicCounts[abilityId] or { key = abilityId, name = data.name, count = 0, avoidable = 0 }
                        mechanicCounts[abilityId].count = mechanicCounts[abilityId].count + (tonumber(count) or 0)
                        mechanicCounts[abilityId].avoidable = (mechanicCounts[abilityId].avoidable or 0) + (tonumber(count) or 0)
                    end
                end
            end
        end
    end
    local list = {}
    for _, data in pairs(mechanicCounts) do
        table.insert(list, data)
    end
    table.sort(list, function(left, right)
        if (left.count or 0) == (right.count or 0) then
            return tostring(left.name) < tostring(right.name)
        end
        return (left.count or 0) > (right.count or 0)
    end)
    local rows = {
        routeRow("Personal weakness coach: " .. tostring(shortName(playerName)), tostring(pullsChecked) .. " pull(s) checked / " .. tostring(deaths) .. " death(s).", "tools.personalcoach", { playerName = playerName, encounterId = encounter and encounter.id or nil }, #list > 0 and "danger" or "expanded"),
    }
    for _, item in ipairs(list) do
        local ability = encounter and self.FindAbilityByAlias and self:FindAbilityByAlias(encounter, item.key) or nil
        table.insert(rows, routeRow(tostring(item.name or item.key), tostring(item.count or 0) .. " repeated signal(s), deaths " .. tostring(item.deaths or 0) .. ", avoidable hits " .. tostring(item.avoidable or 0) .. ". " .. tostring(ability and (ability.normalText or ability.newPlayerText or ability.impact) or "Open the boss guide and put this mechanic first for the player."), "boss.guide", encounter and { encounterId = encounter.id, section = "mechanics", abilityId = item.key } or nil, "danger"))
    end
    if #list == 0 then
        table.insert(rows, routeRow("No repeated personal mechanic yet", "Record more pull history or select a boss/player with known avoidable hits.", "tools.pullreplay", encounter and { encounterId = encounter.id } or nil, "muted"))
    end
    appendRowsWithWeight(rows, self.GetPlayerReliabilityTrendRows and self:GetPlayerReliabilityTrendRows(playerName, 8) or {}, "Trend: ", 8, 30)
    limit = limit or 80
    while #rows > limit do table.remove(rows) end
    return rows
end

local function safeTradePartnerName()
    if TradeFrameRecipientNameText and TradeFrameRecipientNameText.GetText then
        local text = TradeFrameRecipientNameText:GetText()
        if text and text ~= "" then
            return text
        end
    end
    if UnitExists and UnitExists("target") and UnitIsPlayer and UnitIsPlayer("target") and UnitName then
        return UnitName("target")
    end
    return "Unknown"
end

local function collectTradeItems(infoFunction, linkFunction, owner)
    local items = {}
    if not infoFunction then
        return items
    end
    for slot = 1, 7 do
        local ok, name, texture, quantity, quality = pcall(infoFunction, slot)
        if ok and name then
            local link
            if linkFunction then
                local linkOk, resolvedLink = pcall(linkFunction, slot)
                if linkOk then
                    link = resolvedLink
                end
            end
            table.insert(items, {
                owner = owner,
                slot = slot,
                name = name,
                itemLink = link,
                itemId = itemIdFromValue(link),
                texture = texture,
                quantity = quantity,
                quality = quality,
            })
        end
    end
    return items
end

local function tradeItemsText(items)
    local labels = {}
    for _, item in ipairs(items or {}) do
        table.insert(labels, tostring(item.name or item.itemId or "item"))
    end
    return #labels > 0 and table.concat(labels, ", ") or "no items"
end

function Addon:RecordLootTradeSafetyEvent(eventName, ...)
    local memory = ensureMemory(self)
    local playerItems = collectTradeItems(GetTradePlayerItemInfo, GetTradePlayerItemLink, "player")
    local targetItems = collectTradeItems(GetTradeTargetItemInfo, GetTradeTargetItemLink, "target")
    local latest = latestLootEntry(self)
    local key = recordKey("trade")
    memory.lootTradeSafety.rows[key] = {
        key = key,
        eventName = tostring(eventName or "TRADE"),
        timestamp = now(),
        partner = safeTradePartnerName(),
        playerItems = playerItems,
        targetItems = targetItems,
        latestItemId = latest and latest.itemId or nil,
        latestItemName = latest and (latest.itemName or latest.itemLink) or nil,
        args = { ... },
    }
    table.insert(memory.lootTradeSafety.order, 1, key)
    capOrderedMap(memory.lootTradeSafety.rows, memory.lootTradeSafety.order, 120)
    return key
end

function Addon:ClearLootTradeSafetyRows()
    local memory = ensureMemory(self)
    memory.lootTradeSafety.rows = {}
    memory.lootTradeSafety.order = {}
    self:RecordOfficerChangelog("Trade safety cleared", "Loot trade safety events were cleared.", "tools.tradesafety", nil, "muted")
    return true, "Loot trade safety rows cleared."
end

function Addon:GetLootTradeSafetyRows(itemValue, limit)
    local itemId = itemIdFromValue(itemValue)
    local latest = latestLootEntry(self, itemValue)
    itemId = itemId or (latest and latest.itemId)
    local intel = itemId and self.lootByItemId and self.lootByItemId[tonumber(itemId)] or nil
    local memory = ensureMemory(self)
    local rows = {
        {
            itemId = itemId,
            itemName = (intel and intel.name) or (latest and latest.itemName),
            itemLink = (latest and latest.itemLink) or (intel and intel.itemLink),
            icon = itemId and itemIconFor(itemId, (latest and latest.itemLink) or (intel and intel.itemLink)) or nil,
            label = "Loot trade safety",
            detail = itemId and ("Checking " .. tostring((intel and intel.name) or (latest and latest.itemName) or itemId) .. " before/after trade.") or "No item selected. Uses the latest tracked epic loot when available.",
            state = itemId and "selected" or "muted",
            routeId = "tools.tradesafety",
            params = itemId and { itemId = itemId, itemValue = (latest and latest.itemLink) or itemId } or nil,
        },
    }
    if itemId then
        appendRowsWithWeight(rows, self.GetLiveLootCouncilV2Rows and self:GetLiveLootCouncilV2Rows(itemId, 8) or {}, "Council: ", 8, 70)
        appendRowsWithWeight(rows, self.GetLootDecisionReceiptRows and self:GetLootDecisionReceiptRows(itemId, 8) or {}, "Receipt: ", 8, 55)
        appendRowsWithWeight(rows, self.GetWhoNeedsThisRows and self:GetWhoNeedsThisRows(itemId, 10) or {}, "Need: ", 10, 50)
    end
    local eventRows = 0
    for _, key in ipairs(memory.lootTradeSafety.order or {}) do
        local event = memory.lootTradeSafety.rows[key]
        if event then
            local matchesItem = not itemId or tonumber(event.latestItemId or 0) == tonumber(itemId)
            if not matchesItem then
                for _, item in ipairs(event.playerItems or {}) do
                    if tonumber(item.itemId or 0) == tonumber(itemId) then matchesItem = true end
                end
                for _, item in ipairs(event.targetItems or {}) do
                    if tonumber(item.itemId or 0) == tonumber(itemId) then matchesItem = true end
                end
            end
            if matchesItem then
                eventRows = eventRows + 1
                table.insert(rows, routeRow(tostring(event.eventName) .. " with " .. tostring(shortName(event.partner)), formatDate(event.timestamp) .. " / you: " .. tradeItemsText(event.playerItems) .. " / target: " .. tradeItemsText(event.targetItems) .. " / latest loot: " .. tostring(event.latestItemName or "none"), "tools.tradesafety", itemId and { itemId = itemId } or nil, event.eventName == "TRADE_CLOSED" and "expanded" or "selected"))
            end
        end
    end
    if eventRows == 0 then
        table.insert(rows, routeRow("No trade events recorded", "Open a player trade window around Gargul awards to capture safety context.", "tools.tradesafety", itemId and { itemId = itemId } or nil, "muted"))
    end
    limit = limit or 120
    while #rows > limit do table.remove(rows) end
    return rows
end

function Addon:BuildRaidLeadVoiceScriptLines(encounterOrId)
    local encounter = resolveEncounter(self, encounterOrId)
    if not encounter then
        return { "[TRC] Voice script: choose or target a supported boss first." }
    end
    local lines = { "[TRC] Voice script: " .. encounter.name }
    if #(encounter.stages or {}) > 0 then
        local stageNames = {}
        for index, stage in ipairs(encounter.stages or {}) do
            if index <= 5 then
                table.insert(stageNames, tostring(stage.name or stage.id))
            end
        end
        table.insert(lines, "Phases: " .. table.concat(stageNames, " -> "))
    end
    local coverage = self.GetAssignmentCoverage and self:GetAssignmentCoverage(encounter) or nil
    if coverage then
        table.insert(lines, "Assignments: " .. tostring((coverage.total or 0) - (coverage.missing or 0)) .. "/" .. tostring(coverage.total or 0) .. " covered.")
    end
    local abilities = self.Utils.CopyTable(encounter.abilities or {})
    table.sort(abilities, function(left, right)
        return self:GetAlertPriority(left.priority) > self:GetAlertPriority(right.priority)
    end)
    for index = 1, math.min(5, #abilities) do
        local ability = abilities[index]
        local timing = self.FormatSpellTiming and self:FormatSpellTiming(encounter, ability) or tostring(ability.cooldown or ability.frequency or ability.interval or "watch timer")
        local response = ability.normalText or ability.newPlayerText or ability.impact or "react fast"
        table.insert(lines, "Call " .. tostring(ability.name) .. ": " .. tostring(timing) .. " - " .. tostring(response))
    end
    return lines
end

function Addon:SendRaidLeadVoiceScript(encounterOrId, channel)
    return sendChatOrPrint(self, self:BuildRaidLeadVoiceScriptLines(encounterOrId), channel, true)
end

function Addon:GetRaidLeadVoiceScriptRows(encounterOrId, limit)
    local encounter = resolveEncounter(self, encounterOrId)
    local rows = {
        routeRow("Raid lead voice script", encounter and ("Short callout script for " .. encounter.name .. ".") or "Choose a boss to generate script lines.", "tools.voicescript", encounter and { encounterId = encounter.id } or nil, encounter and "selected" or "muted"),
    }
    for index, line in ipairs(self:BuildRaidLeadVoiceScriptLines(encounter)) do
        table.insert(rows, routeRow("Script " .. tostring(index), line, "tools.voicescript", encounter and { encounterId = encounter.id } or nil, index == 1 and "selected" or "expanded"))
    end
    appendRowsWithWeight(rows, self.GetPhasePullChecklistRows and self:GetPhasePullChecklistRows(encounter, 8) or {}, "Checklist: ", 8, 35)
    limit = limit or 60
    while #rows > limit do table.remove(rows) end
    return rows
end

function Addon:SetFirstRunDemoTourAction(action)
    local memory = ensureMemory(self)
    action = tostring(action or "start"):lower()
    if action == "start" or action == "seed" then
        if self.SeedRaidMemorySandbox then
            self:SeedRaidMemorySandbox()
        end
        memory.demoTour.step = 1
        memory.demoTour.completed = false
    elseif action == "next" then
        memory.demoTour.step = math.min(#FIRST_RUN_DEMO_TOUR_STEPS, (tonumber(memory.demoTour.step) or 1) + 1)
    elseif action == "prev" or action == "back" then
        memory.demoTour.step = math.max(1, (tonumber(memory.demoTour.step) or 1) - 1)
    elseif action == "reset" then
        memory.demoTour.step = 1
        memory.demoTour.completed = false
    elseif action == "complete" or action == "done" then
        memory.demoTour.step = #FIRST_RUN_DEMO_TOUR_STEPS
        memory.demoTour.completed = true
    end
    memory.demoTour.updatedAt = now()
    self:RecordOfficerChangelog("Demo tour", "Action " .. action .. ", step " .. tostring(memory.demoTour.step) .. ".", "tools.demotour", nil, memory.demoTour.completed and "expanded" or "selected")
    return true, "Demo tour " .. action .. " / step " .. tostring(memory.demoTour.step) .. "."
end

function Addon:GetFirstRunDemoTourRows(limit)
    local memory = ensureMemory(self)
    local step = math.max(1, math.min(#FIRST_RUN_DEMO_TOUR_STEPS, tonumber(memory.demoTour.step) or 1))
    local rows = {
        routeRow("First-run demo tour", "Step " .. tostring(step) .. "/" .. tostring(#FIRST_RUN_DEMO_TOUR_STEPS) .. (memory.demoTour.completed and " / completed." or "."), "tools.demotour", nil, memory.demoTour.completed and "expanded" or "selected"),
    }
    for index, data in ipairs(FIRST_RUN_DEMO_TOUR_STEPS) do
        table.insert(rows, routeRow(tostring(index) .. ". " .. data.label, data.detail, data.routeId, data.params, index == step and "selected" or (index < step and "expanded" or data.state)))
    end
    addRowsWithPrefix(rows, self.GetDemoHarnessRows and self:GetDemoHarnessRows(8) or {}, "Sandbox: ", 8)
    limit = limit or 50
    while #rows > limit do table.remove(rows) end
    return rows
end

function Addon:ExportOfficerSyncPackV3(raidQuery, privacyLevel)
    local raidId = selectedRaidId(self, raidQuery)
    if not raidId or not (self.raids and self.raids[raidId]) then
        return nil
    end
    privacyLevel = normalizeSyncV3PrivacyLevel(privacyLevel or (self.GetOfficerSyncV3PrivacyLevel and self:GetOfficerSyncV3PrivacyLevel()) or "private")
    local memory = ensureMemory(self)
    local parts = {
        "TRCOP3",
        "version=" .. encode(self.version or ""),
        "data=" .. encode(self.dataVersion or ""),
        "raid=" .. encode(raidId),
        "privacy=" .. encode(privacyLevel),
        "exportedAt=" .. encode(tostring(now())),
    }
    if privacyLevel == "public" then
        for _, encounter in ipairs(self:GetBossesForRaid(raidId) or {}) do
            local strategy = self.GetSelectedStrategy and self:GetSelectedStrategy(encounter.id) or nil
            if strategy and strategy ~= "" then
                table.insert(parts, "strategy_" .. tostring(encounter.id) .. "=" .. encode(strategy))
            end
        end
    else
        local v2 = self.ExportOfficerPackV2 and self:ExportOfficerPackV2(raidId) or nil
        if v2 then
            table.insert(parts, "v2=" .. encode(v2))
        end
        for _, key in ipairs(memory.assignmentAcknowledgements.order or {}) do
            local ack = memory.assignmentAcknowledgements.acks[key]
            local encounter = ack and self:GetEncounter(ack.encounterId)
            if ack and encounter and encounter.raidId == raidId then
                table.insert(parts, "ack_" .. tostring(#parts) .. "=" .. encodeFieldList({ ack.encounterId, ack.playerName or "", ack.status or "", ack.note or "" }))
            end
        end
        for _, key in ipairs(memory.resolvedOfficerQueue.order or {}) do
            local item = memory.resolvedOfficerQueue.items[key]
            if item then
                table.insert(parts, "queue_" .. tostring(#parts) .. "=" .. encodeFieldList({ key, item.status or "", item.note or "" }))
            end
        end
    end
    if privacyLevel == "private" then
        for playerKey, player in pairs(memory.players or {}) do
            if player and (player.tag or (player.note and player.note ~= "")) then
                table.insert(parts, "tag_" .. tostring(#parts) .. "=" .. encodeFieldList({ player.name or playerKey, player.tag or "note", player.note or "" }))
            end
        end
        for _, wishKey in ipairs(memory.wishlistOrder or {}) do
            local wish = memory.wishlist[wishKey]
            if wish then
                table.insert(parts, "wish_" .. tostring(#parts) .. "=" .. encodeFieldList({ wish.playerName or wish.playerKey or "", wish.itemLink or tostring(wish.itemId or ""), wish.note or "", wish.priority or "" }))
            end
        end
    end
    return table.concat(parts, ";")
end

function Addon:ImportOfficerSyncPackV3(importString)
    importString = Utils.Trim(importString or "")
    if importString:sub(1, 6) ~= "TRCOP3" then
        return false, "Import failed: officer sync v3 must start with TRCOP3."
    end
    local memory = ensureMemory(self)
    local imported = { v2 = 0, strategies = 0, acks = 0, queue = 0, tags = 0, wishes = 0, privacy = "unknown" }
    for part in importString:gmatch("[^;]+") do
        local key, rawValue = part:match("^([^=]+)=(.*)$")
        if key == "privacy" then
            imported.privacy = normalizeSyncV3PrivacyLevel(decode(rawValue))
        elseif key == "v2" and self.ImportOfficerPackV2 then
            local ok = self:ImportOfficerPackV2(decode(rawValue))
            if ok then imported.v2 = imported.v2 + 1 end
        elseif key and key:find("^strategy_") and self.SetSelectedStrategy then
            local encounterId = key:gsub("^strategy_", "")
            self:SetSelectedStrategy(encounterId, decode(rawValue))
            imported.strategies = imported.strategies + 1
        elseif key and key:find("^ack_") then
            local fields = decodeFieldList(rawValue)
            local ok = self:SetAssignmentAcknowledgement(fields[1], fields[2], fields[3], fields[4])
            if ok then imported.acks = imported.acks + 1 end
        elseif key and key:find("^queue_") then
            local fields = decodeFieldList(rawValue)
            if self.ResolveOfficerQueueItem then
                local ok = self:ResolveOfficerQueueItem(fields[1], fields[2], fields[3])
                if ok then imported.queue = imported.queue + 1 end
            end
        elseif key and key:find("^tag_") and self.SetRaidMemoryTag then
            local fields = decodeFieldList(rawValue)
            local ok = self:SetRaidMemoryTag(fields[1], fields[2], fields[3])
            if ok then imported.tags = imported.tags + 1 end
        elseif key and key:find("^wish_") and self.SetRaidMemoryWishlist then
            local fields = decodeFieldList(rawValue)
            local ok = self:SetRaidMemoryWishlist(fields[1], fields[2], fields[3], fields[4])
            if ok then imported.wishes = imported.wishes + 1 end
        end
    end
    local importKey = recordKey("packv3")
    memory.officerPackV3.imports[importKey] = {
        key = importKey,
        importedAt = now(),
        size = importString:len(),
        summary = imported,
    }
    table.insert(memory.officerPackV3.order, 1, importKey)
    capOrderedMap(memory.officerPackV3.imports, memory.officerPackV3.order, 20)
    local message = "Imported officer sync v3 (" .. tostring(SYNC_V3_PRIVACY_LABELS[imported.privacy] or imported.privacy) .. "): v2 " .. tostring(imported.v2) .. ", strategies " .. tostring(imported.strategies) .. ", acks " .. tostring(imported.acks) .. ", queue " .. tostring(imported.queue) .. ", tags " .. tostring(imported.tags) .. ", wishes " .. tostring(imported.wishes) .. "."
    self:RecordOfficerChangelog("Officer Sync v3 import", message, "tools.syncv3", nil, "selected")
    return true, message
end

function Addon:GetOfficerSyncV3Rows(raidQuery, limit, privacyLevel)
    local raidId = selectedRaidId(self, raidQuery)
    local memory = ensureMemory(self)
    privacyLevel = normalizeSyncV3PrivacyLevel(privacyLevel or (self.GetOfficerSyncV3PrivacyLevel and self:GetOfficerSyncV3PrivacyLevel()) or "private")
    local export = self.ExportOfficerSyncPackV3 and self:ExportOfficerSyncPackV3(raidId, privacyLevel) or nil
    local rows = {
        routeRow("Officer Sync V3", export and ("Export ready for " .. tostring((self.raids and self.raids[raidId] and self.raids[raidId].name) or raidId) .. " / " .. tostring(SYNC_V3_PRIVACY_LABELS[privacyLevel]) .. " / " .. tostring(export:len()) .. " characters.") or "Choose a raid to export officer sync v3.", "tools.syncv3", raidId and { raidId = raidId, privacyLevel = privacyLevel } or nil, export and "selected" or "muted"),
        routeRow("V3 sharing scope", tostring(SYNC_V3_PRIVACY_DETAILS[privacyLevel]), "tools.syncprivacy", raidId and { raidId = raidId, privacyLevel = privacyLevel } or nil, "expanded"),
    }
    addRowsWithPrefix(rows, self.GetOfficerSyncPrivacyRows and self:GetOfficerSyncPrivacyRows(raidId, 4) or {}, "Scope: ", 4)
    addRowsWithPrefix(rows, self.GetAssignmentAcknowledgementRows and self:GetAssignmentAcknowledgementRows(resolveEncounter(self), 10) or {}, "Ack: ", 10)
    addRowsWithPrefix(rows, self.GetResolvedOfficerQueueRows and self:GetResolvedOfficerQueueRows(raidId, 10) or {}, "Queue: ", 10)
    for _, key in ipairs(memory.officerPackV3.order or {}) do
        local import = memory.officerPackV3.imports[key]
        if import then
            local summary = import.summary or {}
            table.insert(rows, routeRow("Imported " .. formatDate(import.importedAt), "Size " .. tostring(import.size or 0) .. " / acks " .. tostring(summary.acks or 0) .. " / queue " .. tostring(summary.queue or 0) .. " / tags " .. tostring(summary.tags or 0) .. " / wishes " .. tostring(summary.wishes or 0), "tools.syncv3", raidId and { raidId = raidId } or nil, "expanded"))
        end
    end
    limit = limit or 80
    while #rows > limit do table.remove(rows) end
    return rows
end

local function simpleChecksum(value)
    value = tostring(value or "")
    local sum = 0
    for index = 1, #value do
        sum = (sum + (string.byte(value, index) or 0) * index) % 4294967296
    end
    return string.format("%08X", sum)
end

local function appendRegressionCheck(result, label, ok, detail)
    result.checks = result.checks + 1
    if ok then
        result.passed = result.passed + 1
    else
        result.failed = result.failed + 1
        table.insert(result.failures, label .. ": " .. tostring(detail or "failed"))
    end
end

function Addon:RunEncounterRegressionSimulator(raidQuery, encounterOrId)
    local bosses, raidId = selectedBosses(self, raidQuery, encounterOrId)
    local memory = ensureMemory(self)
    memory.regressionSimulator.results = {}
    memory.regressionSimulator.order = {}
    memory.regressionSimulator.lastRunAt = now()
    local totalFailed, totalChecks = 0, 0
    for _, boss in ipairs(bosses or {}) do
        local result = {
            key = boss.id,
            encounterId = boss.id,
            encounterName = boss.name,
            raidId = boss.raidId,
            checks = 0,
            passed = 0,
            failed = 0,
            failures = {},
            ranAt = memory.regressionSimulator.lastRunAt,
        }
        local stages = self.GetEncounterStages and self:GetEncounterStages(boss) or (boss.stages or {})
        appendRegressionCheck(result, "stages", #(stages or {}) > 0, "no phase/stage rows")
        appendRegressionCheck(result, "abilities", #(boss.abilities or {}) > 0, "no ability rows")
        appendRegressionCheck(result, "actors", #(boss.actors or {}) > 0 or #(stages or {}) <= 1, "multi-phase fight has no actor rows")
        appendRegressionCheck(result, "phase rules", not self.GetEncounterPhaseRules or self:GetEncounterPhaseRules(boss) ~= nil or #(stages or {}) <= 1, "multi-phase fight has no phase rule table")
        local lootRows = self.GetEncounterLootRows and self:GetEncounterLootRows(boss, 4) or {}
        appendRegressionCheck(result, "loot mapping", #lootRows > 0, "no generated loot source rows")
        local score = self.GetEncounterAuditScore and self:GetEncounterAuditScore(boss) or nil
        appendRegressionCheck(result, "audit score", score and (tonumber(score.value) or 0) >= 55, score and ("audit " .. tostring(score.value)) or "audit unavailable")
        local tuning = (self.modelTuning and self.modelTuning[boss.id]) or boss.modelTuning
        appendRegressionCheck(result, "model", tuning or boss.npcId or boss.portraitNpcId or #(boss.actors or {}) > 0, "no model or actor visual source")
        local spellChecks, spellFailures = 0, 0
        for _, ability in ipairs(boss.abilities or {}) do
            local spellIds = {}
            if ability.spellId then table.insert(spellIds, ability.spellId) end
            for _, spellId in ipairs(ability.spellIds or {}) do table.insert(spellIds, spellId) end
            for _, spellId in ipairs(spellIds) do
                spellChecks = spellChecks + 1
                local foundEncounter, foundAbility
                if self.FindEncounterByAbility then
                    foundEncounter, foundAbility = self:FindEncounterByAbility(spellId)
                end
                if not foundEncounter or foundEncounter.id ~= boss.id or not foundAbility then
                    spellFailures = spellFailures + 1
                end
            end
        end
        appendRegressionCheck(result, "spell index", spellChecks == 0 or spellFailures == 0, tostring(spellFailures) .. "/" .. tostring(spellChecks) .. " spell index miss(es)")
        totalFailed = totalFailed + result.failed
        totalChecks = totalChecks + result.checks
        memory.regressionSimulator.results[result.key] = result
        table.insert(memory.regressionSimulator.order, result.key)
    end
    capOrderedMap(memory.regressionSimulator.results, memory.regressionSimulator.order, 120)
    self:RecordOfficerChangelog("Encounter regression simulator", tostring(#(bosses or {})) .. " boss(es), " .. tostring(totalChecks) .. " check(s), " .. tostring(totalFailed) .. " failure(s).", "tools.regression", raidId and { raidId = raidId } or nil, totalFailed > 0 and "danger" or "expanded")
    return totalFailed == 0, "Regression simulator: " .. tostring(#(bosses or {})) .. " boss(es), " .. tostring(totalChecks) .. " check(s), " .. tostring(totalFailed) .. " failure(s)."
end

function Addon:GetEncounterRegressionRows(raidQuery, encounterOrId, limit)
    local memory = ensureMemory(self)
    local selectedEncounter = encounterOrId and resolveEncounter(self, encounterOrId) or nil
    local rows = {
        routeRow("Encounter regression simulator", memory.regressionSimulator.lastRunAt and ("Last run " .. formatDate(memory.regressionSimulator.lastRunAt) .. ".") or "Not run yet.", "tools.regression", raidQuery and { raidId = selectedRaidId(self, raidQuery) } or nil, memory.regressionSimulator.lastRunAt and "selected" or "muted"),
    }
    for _, key in ipairs(memory.regressionSimulator.order or {}) do
        local result = memory.regressionSimulator.results[key]
        if result and (not selectedEncounter or result.encounterId == selectedEncounter.id) then
            table.insert(rows, routeRow(tostring(result.encounterName or result.encounterId), tostring(result.passed or 0) .. "/" .. tostring(result.checks or 0) .. " passed" .. (#(result.failures or {}) > 0 and (": " .. table.concat(result.failures, "; ")) or "."), result.failed and result.failed > 0 and "tools.autofix" or "boss.guide", result.failed and result.failed > 0 and { encounterId = result.encounterId, raidId = result.raidId } or { encounterId = result.encounterId }, result.failed and result.failed > 0 and "danger" or "expanded"))
        end
    end
    if #rows == 1 then
        table.insert(rows, routeRow("No simulation rows yet", "Click Run or use /coach regression <boss|raid>.", "tools.regression", nil, "muted"))
    end
    limit = limit or 120
    while #rows > limit do table.remove(rows) end
    return rows
end

local function autoFixKey(kind, encounterId, subject)
    return tostring(kind or "fix") .. ":" .. tostring(encounterId or "unknown") .. ":" .. tostring(subject or "encounter")
end

local function storeAutoFixSuggestion(memory, suggestion)
    if not suggestion or not suggestion.key then
        return
    end
    if not memory.dataAutoFixQueue.suggestions[suggestion.key] then
        table.insert(memory.dataAutoFixQueue.order, 1, suggestion.key)
    end
    memory.dataAutoFixQueue.suggestions[suggestion.key] = suggestion
    capOrderedMap(memory.dataAutoFixQueue.suggestions, memory.dataAutoFixQueue.order, 220)
end

local function recorderAutoFixSuggestionStillActionable(addon, suggestion)
    if not suggestion or (suggestion.kind ~= "spell" and suggestion.kind ~= "npc") then
        return true
    end
    local subject = tostring(suggestion.key or ""):match("^[^:]+:[^:]+:(.+)$")
    if not subject or subject == "" then
        return true
    end
    local recorder = addon.charDB and addon.charDB.liveRecorder or {}
    local map = suggestion.kind == "spell" and recorder.unknownSpells or recorder.unknownNpcs
    for _, item in pairs(map or {}) do
        if item and item.encounterId == suggestion.encounterId then
            local itemSubject = suggestion.kind == "spell" and item.spellId or item.npcId
            if tostring(itemSubject or "") == subject and recorderItemIsActionable(addon, item, suggestion.kind) then
                return true
            end
        end
    end
    return false
end

function Addon:RefreshBossDataAutoFixSuggestions(raidQuery, encounterOrId)
    local memory = ensureMemory(self)
    local bosses, raidId = selectedBosses(self, raidQuery, encounterOrId)
    local allowed = {}
    for _, boss in ipairs(bosses or {}) do
        allowed[boss.id] = boss
    end
    local added = 0
    local recorder = self.charDB and self.charDB.liveRecorder or {}
    for spellId, item in pairs(recorder.unknownSpells or {}) do
        local encounter = item.encounterId and self:GetEncounter(item.encounterId) or nil
        if encounter and allowed[encounter.id] and recorderItemIsActionable(self, item, "spell") then
            local key = autoFixKey("spell", encounter.id, spellId)
            storeAutoFixSuggestion(memory, {
                key = key,
                kind = "spell",
                encounterId = encounter.id,
                raidId = encounter.raidId,
                abilityId = "encounter",
                field = "observed_spell",
                value = "Observed unmapped spell " .. tostring(spellId) .. " " .. tostring(item.spellName or "") .. " x" .. tostring(item.count or 0) .. " source=" .. tostring(item.sourceName or "unknown") .. " phase=" .. tostring(item.phase or "unknown"),
                label = "Map spell " .. tostring(spellId) .. " on " .. tostring(encounter.name),
                detail = tostring(item.spellName or "unknown") .. " x" .. tostring(item.count or 0) .. " / source " .. tostring(item.sourceName or "unknown"),
                status = memory.dataAutoFixQueue.suggestions[key] and memory.dataAutoFixQueue.suggestions[key].status or "open",
                updatedAt = now(),
            })
            added = added + 1
        end
    end
    for npcId, item in pairs(recorder.unknownNpcs or {}) do
        local encounter = item.encounterId and self:GetEncounter(item.encounterId) or nil
        if encounter and allowed[encounter.id] and recorderItemIsActionable(self, item, "npc") then
            local key = autoFixKey("npc", encounter.id, npcId)
            storeAutoFixSuggestion(memory, {
                key = key,
                kind = "npc",
                encounterId = encounter.id,
                raidId = encounter.raidId,
                abilityId = "encounter",
                field = "observed_npc",
                value = "Observed unmapped NPC " .. tostring(npcId) .. " " .. tostring(item.name or "") .. " x" .. tostring(item.count or 0),
                label = "Map NPC " .. tostring(npcId) .. " on " .. tostring(encounter.name),
                detail = tostring(item.name or "unknown") .. " x" .. tostring(item.count or 0),
                status = memory.dataAutoFixQueue.suggestions[key] and memory.dataAutoFixQueue.suggestions[key].status or "open",
                updatedAt = now(),
            })
            added = added + 1
        end
    end
    for _, boss in ipairs(bosses or {}) do
        local score, _, _, notes = bossDataConfidenceScore(self, boss)
        if score < 85 then
            local key = autoFixKey("confidence", boss.id, "audit")
            storeAutoFixSuggestion(memory, {
                key = key,
                kind = "confidence",
                encounterId = boss.id,
                raidId = boss.raidId,
                abilityId = "encounter",
                field = "qa_note",
                value = "Boss data confidence " .. tostring(score) .. "/100. Review: " .. table.concat(notes or {}, ", "),
                label = "Improve " .. tostring(boss.name) .. " data confidence",
                detail = tostring(score) .. "/100 / " .. table.concat(notes or {}, ", "),
                status = memory.dataAutoFixQueue.suggestions[key] and memory.dataAutoFixQueue.suggestions[key].status or "open",
                updatedAt = now(),
            })
            added = added + 1
        end
    end
    self:RecordOfficerChangelog("Boss data auto-fix refresh", tostring(added) .. " suggestion(s) refreshed.", "tools.autofix", raidId and { raidId = raidId } or nil, added > 0 and "selected" or "muted")
    return true, "Auto-fix suggestions refreshed: " .. tostring(added) .. "."
end

function Addon:ApplyBossDataAutoFixSuggestion(key)
    local memory = ensureMemory(self)
    local suggestion = memory.dataAutoFixQueue.suggestions[tostring(key or "")]
    if not suggestion then
        return false, "Auto-fix suggestion not found."
    end
    local ok, message = self:SetBossDataEdit(suggestion.encounterId, suggestion.abilityId or "encounter", suggestion.field or "note", suggestion.value or suggestion.detail or "")
    if ok then
        suggestion.status = "applied"
        suggestion.appliedAt = now()
        self:RecordOfficerChangelog("Boss data auto-fix applied", tostring(suggestion.label or key), "tools.autofix", { encounterId = suggestion.encounterId, raidId = suggestion.raidId }, "expanded")
    end
    return ok, message
end

function Addon:ApplyFirstBossDataAutoFixSuggestion(raidQuery, encounterOrId)
    local memory = ensureMemory(self)
    local encounter = resolveEncounter(self, encounterOrId)
    local raidId = (encounter and encounter.raidId) or selectedRaidId(self, raidQuery)
    for _, key in ipairs(memory.dataAutoFixQueue.order or {}) do
        local suggestion = memory.dataAutoFixQueue.suggestions[key]
        if suggestion and suggestion.status ~= "applied" and recorderAutoFixSuggestionStillActionable(self, suggestion) and (not encounter or suggestion.encounterId == encounter.id) and (not raidId or suggestion.raidId == raidId or not suggestion.raidId) then
            return self:ApplyBossDataAutoFixSuggestion(key)
        end
    end
    return false, "No open auto-fix suggestion for this scope."
end

function Addon:GetBossDataAutoFixRows(raidQuery, encounterOrId, limit)
    local memory = ensureMemory(self)
    local encounter = resolveEncounter(self, encounterOrId)
    local raidId = (encounter and encounter.raidId) or selectedRaidId(self, raidQuery)
    local rows = {
        routeRow("Boss data auto-fixer", "Suggestions from live recorder, regression, boss score, and observed pull gaps.", "tools.autofix", encounter and { encounterId = encounter.id, raidId = encounter.raidId } or (raidId and { raidId = raidId } or nil), "selected"),
    }
    for _, key in ipairs(memory.dataAutoFixQueue.order or {}) do
        local suggestion = memory.dataAutoFixQueue.suggestions[key]
        if suggestion and recorderAutoFixSuggestionStillActionable(self, suggestion) and (not encounter or suggestion.encounterId == encounter.id) and (not raidId or suggestion.raidId == raidId or not suggestion.raidId) then
            table.insert(rows, routeRow(tostring(suggestion.label or key), tostring(suggestion.detail or suggestion.value or "") .. " / " .. tostring(suggestion.status or "open"), "tools.dataeditor", { encounterId = suggestion.encounterId, abilityId = suggestion.abilityId, field = suggestion.field }, suggestion.status == "applied" and "expanded" or "danger"))
        end
    end
    addRowsWithPrefix(rows, self.GetEncounterRegressionRows and self:GetEncounterRegressionRows(raidId, encounter, 8) or {}, "Regression: ", 8)
    if #rows == 1 then
        table.insert(rows, routeRow("No auto-fix suggestions", "Enable recorder during pulls or run regression to generate repair hints.", "tools.recorder", nil, "muted"))
    end
    limit = limit or 120
    while #rows > limit do table.remove(rows) end
    return rows
end

function Addon:SetAssignmentWhiteboardSlot(encounterOrId, slotId, playerName, note)
    local encounter = resolveEncounter(self, encounterOrId)
    slotId = Utils.NormalizeKey(slotId or "")
    playerName = Utils.Trim(playerName or "")
    if not encounter or slotId == "" or playerName == "" then
        return false, "Usage: /coach whiteboard <boss> <slot> <player> <note>"
    end
    local memory = ensureMemory(self)
    local board = memory.assignmentWhiteboard.boards[encounter.id] or { encounterId = encounter.id, slots = {}, updatedAt = nil }
    memory.assignmentWhiteboard.boards[encounter.id] = board
    board.slots[slotId] = {
        slotId = slotId,
        playerName = playerName,
        note = Utils.Trim(note or ""),
        updatedAt = now(),
    }
    board.updatedAt = now()
    self:RecordOfficerChangelog("Assignment whiteboard", encounter.name .. " / " .. slotId .. " -> " .. shortName(playerName), "tools.whiteboard", { encounterId = encounter.id }, "expanded")
    return true, "Whiteboard slot saved for " .. encounter.name .. "."
end

function Addon:GetAssignmentWhiteboardRows(encounterOrId, limit)
    local encounter = resolveEncounter(self, encounterOrId)
    if not encounter then
        return { routeRow("No boss selected", "Choose a boss to open the assignment whiteboard.", "raids.home", nil, "muted") }
    end
    local memory = ensureMemory(self)
    local board = memory.assignmentWhiteboard.boards[encounter.id] or { slots = {} }
    local rows = {
        routeRow("Assignment whiteboard: " .. encounter.name, tostring(#(encounter.stages or {})) .. " phase(s), " .. tostring(#(encounter.actors or {})) .. " actor(s), " .. tostring(#(encounter.abilities or {})) .. " mechanic(s).", "tools.whiteboard", { encounterId = encounter.id }, "selected"),
    }
    for _, stage in ipairs(encounter.stages or {}) do
        local slotId = Utils.NormalizeKey("stage_" .. tostring(stage.id or stage.name))
        local saved = board.slots[slotId]
        table.insert(rows, routeRow("Phase: " .. tostring(stage.name or stage.id), tostring(saved and ("Owner " .. shortName(saved.playerName) .. " / " .. tostring(saved.note or "")) or (stage.summary or "Assign owner and backup.")), "boss.guide", { encounterId = encounter.id, stage = stage.id }, saved and "expanded" or "selected"))
    end
    for _, actor in ipairs(encounter.actors or {}) do
        local slotId = Utils.NormalizeKey("actor_" .. tostring(actor.id or actor.name))
        local saved = board.slots[slotId]
        table.insert(rows, routeRow("Actor: " .. tostring(actor.name or actor.id), tostring(saved and ("Owner " .. shortName(saved.playerName) .. " / " .. tostring(saved.note or "")) or (actor.summary or actor.tactic or "Assign tank, interrupt, or focus owner.")), "tools.assignv2", { encounterId = encounter.id }, saved and "expanded" or "selected"))
    end
    for _, ability in ipairs(encounter.abilities or {}) do
        local role = assignmentRoleForAbility(self, ability)
        local slotId = Utils.NormalizeKey("ability_" .. tostring(ability.id or ability.name))
        local saved = board.slots[slotId]
        if ability.assignmentType or ability.priority == "role_warning" or self:GetAlertPriority(ability.priority) >= 70 then
            table.insert(rows, routeRow(role .. ": " .. tostring(ability.name or ability.id), tostring(saved and ("Owner " .. shortName(saved.playerName) .. " / " .. tostring(saved.note or "")) or (ability.normalText or ability.newPlayerText or ability.impact or "Assign owner and backup.")), "tools.assignv2", { encounterId = encounter.id }, saved and "expanded" or "danger"))
        end
    end
    addRowsWithPrefix(rows, self.GetAssignmentAcknowledgementRows and self:GetAssignmentAcknowledgementRows(encounter, 10) or {}, "Ack: ", 10)
    limit = limit or 160
    while #rows > limit do table.remove(rows) end
    return rows
end

function Addon:SetRaidNightModeEnabled(enabled, raidQuery)
    local data = productivityData(self)
    local raidId = selectedRaidId(self, raidQuery)
    data.raidNightMode.enabled = enabled == true
    data.raidNightMode.raidId = data.raidNightMode.enabled and raidId or nil
    data.raidNightMode.startedAt = data.raidNightMode.enabled and now() or data.raidNightMode.startedAt
    if data.raidNightMode.enabled then
        if self.SetCompactRaidModeEnabled then self:SetCompactRaidModeEnabled(true) end
        if self.SetRaidNightLockEnabled then self:SetRaidNightLockEnabled(true) end
        if self.RecordRaidMemoryRoster then self:RecordRaidMemoryRoster("raid night mode") end
        if self.RunRaidStartAutoScan then self:RunRaidStartAutoScan("raid night mode") end
        if self.CaptureRaidMemoryUnitGear then self:CaptureRaidMemoryUnitGear("player", "raid night mode") end
    end
    self:RecordOfficerChangelog("Raid night mode", data.raidNightMode.enabled and "Enabled live raid operating mode." or "Disabled live raid operating mode.", "tools.raidnightmode", raidId and { raidId = raidId } or nil, data.raidNightMode.enabled and "selected" or "muted")
    return true, "Raid night mode " .. (data.raidNightMode.enabled and "enabled." or "disabled.")
end

function Addon:GetRaidNightModeRows(raidQuery, limit)
    local data = productivityData(self)
    local raidId = selectedRaidId(self, raidQuery) or data.raidNightMode.raidId
    local rows = {
        routeRow("Raid night mode", (data.raidNightMode.enabled and "ON" or "OFF") .. (data.raidNightMode.startedAt and (" / started " .. formatDate(data.raidNightMode.startedAt)) or ""), "tools.raidnightmode", raidId and { raidId = raidId } or nil, data.raidNightMode.enabled and "selected" or "muted"),
        routeRow("Live UI pack", "Compact mode, raid-night lock, roster scan, player gear snapshot, command queue, and QA guard.", "tools.compactmode", nil, data.raidNightMode.enabled and "expanded" or "selected"),
    }
    addRowsWithPrefix(rows, self.GetNextThirtySecondsRows and self:GetNextThirtySecondsRows(resolveEncounter(self), 8) or {}, "Next: ", 8)
    addRowsWithPrefix(rows, self.GetRaidLeadTimelineOverlayRows and self:GetRaidLeadTimelineOverlayRows(resolveEncounter(self), 8) or {}, "Lead: ", 8)
    addRowsWithPrefix(rows, self.GetPullReadinessAutoGateRows and self:GetPullReadinessAutoGateRows(resolveEncounter(self), raidId, 8) or {}, "Gate: ", 8)
    addRowsWithPrefix(rows, self.GetReadinessInspectionQueueRows and self:GetReadinessInspectionQueueRows(raidId, 8) or {}, "Inspect: ", 8)
    addRowsWithPrefix(rows, self.GetAssignmentConflictRows and self:GetAssignmentConflictRows(raidId, resolveEncounter(self), 8) or {}, "Assign: ", 8)
    addRowsWithPrefix(rows, self.GetMechanicOwnershipMatrixRows and self:GetMechanicOwnershipMatrixRows(resolveEncounter(self), 8) or {}, "Owners: ", 8)
    addRowsWithPrefix(rows, self.GetFixFirstRows and self:GetFixFirstRows(raidId, nil, 8) or {}, "Fix: ", 8)
    addRowsWithPrefix(rows, self.GetRaidNightCommandQueueRows and self:GetRaidNightCommandQueueRows(raidId, nil, 8) or {}, "Queue: ", 8)
    addRowsWithPrefix(rows, self.GetFullQADashboardRows and self:GetFullQADashboardRows(raidId, 8) or {}, "QA: ", 8)
    limit = limit or 80
    while #rows > limit do table.remove(rows) end
    return rows
end

function Addon:PreviewOfficerSyncPackDiff(importString)
    importString = Utils.Trim(importString or "")
    local memory = ensureMemory(self)
    local rows = {}
    local prefix = importString:sub(1, 6)
    local checksum = simpleChecksum(importString)
    local counts = { strategies = 0, acks = 0, queue = 0, tags = 0, wishes = 0, v2 = 0, unknown = 0 }
    if prefix ~= "TRCOP3" and prefix ~= "TRCOP2" then
        table.insert(rows, routeRow("Invalid sync pack", "Expected TRCOP2 or TRCOP3. Checksum " .. checksum .. ".", "tools.syncdiff", nil, "danger"))
    else
        for part in importString:gmatch("[^;]+") do
            local key = part:match("^([^=]+)=")
            if key == "v2" or key == "v1" then counts.v2 = counts.v2 + 1
            elseif key and key:find("^strategy_") then counts.strategies = counts.strategies + 1
            elseif key and key:find("^ack_") then counts.acks = counts.acks + 1
            elseif key and key:find("^queue_") then counts.queue = counts.queue + 1
            elseif key and key:find("^tag_") then counts.tags = counts.tags + 1
            elseif key and key:find("^wish_") then counts.wishes = counts.wishes + 1
            elseif key and key ~= "TRCOP3" and key ~= "TRCOP2" and key ~= "version" and key ~= "data" and key ~= "raid" and key ~= "privacy" and key ~= "exportedAt" then counts.unknown = counts.unknown + 1 end
        end
        table.insert(rows, routeRow("Sync pack diff", prefix .. " / checksum " .. checksum .. " / size " .. tostring(importString:len()) .. ".", "tools.syncdiff", nil, "selected"))
        table.insert(rows, routeRow("Incoming scope", "v2 " .. tostring(counts.v2) .. " / strategies " .. tostring(counts.strategies) .. " / acks " .. tostring(counts.acks) .. " / queue " .. tostring(counts.queue) .. " / tags " .. tostring(counts.tags) .. " / wishes " .. tostring(counts.wishes) .. " / unknown " .. tostring(counts.unknown) .. ".", "tools.syncdiff", nil, counts.unknown > 0 and "danger" or "expanded"))
        if counts.tags > 0 or counts.wishes > 0 then
            table.insert(rows, routeRow("Private-data warning", "This pack contains player tags/wishlists. Confirm source before importing.", "tools.syncprivacy", nil, "danger"))
        end
    end
    local key = recordKey("syncdiff")
    memory.syncPackDiffs.previews[key] = {
        key = key,
        checkedAt = now(),
        checksum = checksum,
        size = importString:len(),
        rows = rows,
    }
    table.insert(memory.syncPackDiffs.order, 1, key)
    memory.syncPackDiffs.lastChecksum = checksum
    capOrderedMap(memory.syncPackDiffs.previews, memory.syncPackDiffs.order, 20)
    self:RecordOfficerChangelog("Sync pack diff", "Checksum " .. checksum .. " / rows " .. tostring(#rows) .. ".", "tools.syncdiff", nil, #rows > 0 and rows[1].state or "expanded")
    return true, "Sync diff preview ready. Checksum " .. checksum .. "."
end

function Addon:GetOfficerSyncPackDiffRows(limit)
    local memory = ensureMemory(self)
    local rows = {}
    for _, key in ipairs(memory.syncPackDiffs.order or {}) do
        local preview = memory.syncPackDiffs.previews[key]
        if preview then
            table.insert(rows, routeRow("Preview " .. tostring(preview.checksum), formatDate(preview.checkedAt) .. " / size " .. tostring(preview.size or 0) .. ".", "tools.syncdiff", nil, "selected"))
            addRowsWithPrefix(rows, preview.rows or {}, "", 6)
        end
    end
    if #rows == 0 then
        table.insert(rows, routeRow("No sync diff preview", "Paste a Sync v2/v3 pack and preview it before importing.", "tools.syncv3", nil, "muted"))
    end
    limit = limit or 80
    while #rows > limit do table.remove(rows) end
    return rows
end

local WISHLIST_TEMPLATE_PROFILES = {
    { id = "warrior_prot", label = "Warrior Protection", classFile = "WARRIOR", role = "tank", keywords = { "shield", "defender", "bulwark", "guardian", "battleworn", "girdle", "faceguard", "gauntlets" } },
    { id = "warrior_fury", label = "Warrior Fury", classFile = "WARRIOR", role = "melee", keywords = { "axe", "blade", "fist", "cleaver", "ring", "band", "cloak", "trinket" } },
    { id = "paladin_holy", label = "Paladin Holy", classFile = "PALADIN", role = "healer", keywords = { "healing", "light", "redeemer", "mender", "spiritual", "faith", "ring" } },
    { id = "paladin_prot", label = "Paladin Protection", classFile = "PALADIN", role = "tank", keywords = { "shield", "protector", "guardian", "defender", "righteous", "girdle" } },
    { id = "hunter_bm", label = "Hunter BM/Survival", classFile = "HUNTER", role = "ranged", keywords = { "bow", "crossbow", "gun", "stalker", "beast", "tracker", "ring", "trinket" } },
    { id = "rogue_combat", label = "Rogue Combat", classFile = "ROGUE", role = "melee", keywords = { "dagger", "blade", "fist", "swift", "shadow", "slayer", "ring", "trinket" } },
    { id = "priest_heal", label = "Priest Healer", classFile = "PRIEST", role = "healer", keywords = { "healing", "mender", "faith", "spiritual", "soul", "light", "wand" } },
    { id = "mage_fire", label = "Mage Fire/Arcane", classFile = "MAGE", role = "ranged", keywords = { "spell", "arcane", "fire", "mind", "wand", "staff", "trinket", "ring" } },
    { id = "warlock_destruction", label = "Warlock Destruction", classFile = "WARLOCK", role = "ranged", keywords = { "spell", "shadow", "void", "chaos", "wand", "staff", "trinket", "ring" } },
    { id = "druid_resto", label = "Druid Restoration", classFile = "DRUID", role = "healer", keywords = { "healing", "nature", "living", "mender", "staff", "idol", "ring" } },
    { id = "shaman_resto", label = "Shaman Restoration", classFile = "SHAMAN", role = "healer", keywords = { "healing", "wave", "totem", "spiritual", "mender", "ring" } },
}

local function findWishlistTemplateProfile(templateId)
    local key = Utils.NormalizeKey(templateId or "")
    for _, profile in ipairs(WISHLIST_TEMPLATE_PROFILES) do
        if profile.id == key or Utils.NormalizeKey(profile.label) == key then
            return profile
        end
    end
    return WISHLIST_TEMPLATE_PROFILES[1]
end

local function itemMatchesTemplate(itemName, profile)
    local lower = tostring(itemName or ""):lower()
    for _, word in ipairs(profile.keywords or {}) do
        if lower:find(word, 1, true) then
            return true
        end
    end
    return false
end

function Addon:BuildWishlistTemplateItems(templateId, raidQuery, limit)
    local profile = findWishlistTemplateProfile(templateId)
    local raidId = selectedRaidId(self, raidQuery)
    local items = {}
    for itemId, intel in pairs(self.lootByItemId or {}) do
        if intel and itemMatchesTemplate(intel.name, profile) then
            local sourceMatch
            for _, source in ipairs(intel.sources or {}) do
                if not raidId or source.raidId == raidId then
                    sourceMatch = source
                    break
                end
            end
            if sourceMatch then
                table.insert(items, {
                    itemId = tonumber(itemId),
                    itemName = intel.name,
                    itemLink = intel.itemLink,
                    icon = itemIconFor(itemId, intel.itemLink),
                    source = sourceMatch,
                    score = (tonumber(sourceMatch.phase) or 0) * 10 + (tonumber(sourceMatch.dropRate) or 0),
                })
            end
        end
    end
    table.sort(items, function(left, right)
        if (left.score or 0) == (right.score or 0) then
            return tostring(left.itemName) < tostring(right.itemName)
        end
        return (left.score or 0) > (right.score or 0)
    end)
    limit = limit or 16
    while #items > limit do table.remove(items) end
    return profile, items
end

function Addon:ApplyWishlistTemplate(templateId, playerName, raidQuery)
    playerName = Utils.Trim(playerName or "")
    if playerName == "" and UnitName then
        playerName = UnitName("player") or ""
    end
    if playerName == "" then
        return false, "Target player is required."
    end
    local profile, items = self:BuildWishlistTemplateItems(templateId, raidQuery, 12)
    local applied = 0
    for _, item in ipairs(items or {}) do
        local ok = self.SetRaidMemoryWishlist and self:SetRaidMemoryWishlist(playerName, item.itemLink or item.itemId, "Template: " .. tostring(profile.label), "bis")
        if ok then
            applied = applied + 1
        end
    end
    self:RecordOfficerChangelog("Wishlist template applied", tostring(profile.label) .. " -> " .. shortName(playerName) .. " / " .. tostring(applied) .. " item(s).", "tools.wishlisttemplates", nil, applied > 0 and "expanded" or "muted")
    return applied > 0, "Applied " .. tostring(applied) .. " " .. tostring(profile.label) .. " wishlist item(s) to " .. tostring(playerName) .. "."
end

function Addon:GetWishlistTemplateRows(templateId, raidQuery, playerName, limit)
    local profile, items = self:BuildWishlistTemplateItems(templateId, raidQuery, 24)
    local rows = {
        routeRow("Wishlist template: " .. tostring(profile.label), tostring(profile.classFile) .. " / " .. tostring(profile.role) .. " / local loot-derived starter list.", "tools.wishlisttemplates", { templateId = profile.id, raidId = selectedRaidId(self, raidQuery), playerName = playerName }, "selected"),
    }
    for _, template in ipairs(WISHLIST_TEMPLATE_PROFILES) do
        table.insert(rows, routeRow(template.label, "Open starter items for " .. tostring(template.classFile) .. " " .. tostring(template.role) .. ".", "tools.wishlisttemplates", { templateId = template.id, raidId = selectedRaidId(self, raidQuery), playerName = playerName }, template.id == profile.id and "selected" or "expanded"))
    end
    for _, item in ipairs(items) do
        table.insert(rows, {
            itemId = item.itemId,
            itemName = item.itemName,
            itemLink = item.itemLink,
            icon = item.icon,
            label = tostring(item.itemName or item.itemId),
            detail = tostring(item.source and (item.source.sourceName or item.source.statisticBossName or item.source.raidName) or "source") .. " / drop " .. tostring(item.source and item.source.dropRate and formatPercent(item.source.dropRate) or "unknown"),
            state = "expanded",
            routeId = "tools.lootdecision",
            params = { itemId = item.itemId },
        })
    end
    limit = limit or 120
    while #rows > limit do table.remove(rows) end
    return rows
end

function Addon:GetLootDramaPreventionV2Rows(itemValue, limit)
    local rows = {
        routeRow("Loot drama prevention V2", "Award review from item, wishlists, previous winners, social risk, receipts, and trade safety.", "tools.lootdrama2", itemValue and { itemValue = itemValue } or nil, "danger"),
    }
    addRowsWithPrefix(rows, self.GetLiveLootCouncilV2Rows and self:GetLiveLootCouncilV2Rows(itemValue, 12) or {}, "Council: ", 12)
    addRowsWithPrefix(rows, self.GetLootTradeSafetyRows and self:GetLootTradeSafetyRows(itemValue, 8) or {}, "Trade: ", 8)
    addRowsWithPrefix(rows, self.GetSocialMemoryRows and self:GetSocialMemoryRows(nil, 12) or {}, "Social: ", 12)
    addRowsWithPrefix(rows, self.GetLootDecisionReceiptRows and self:GetLootDecisionReceiptRows(itemValue, 8) or {}, "Receipt: ", 8)
    limit = limit or 120
    while #rows > limit do table.remove(rows) end
    return rows
end

local function formatProfilerMs(value)
    value = tonumber(value) or 0
    if value >= 1000 then
        return string.format("%.2fs", value / 1000)
    end
    return tostring(math.floor(value + 0.5)) .. "ms"
end

function Addon:RecordProfilerEvent(eventName)
    local data = productivityData(self)
    if data.profiler.enabled == false then
        return
    end
    eventName = tostring(eventName or "event")
    local event = data.profiler.events[eventName] or { eventName = eventName, count = 0 }
    if not data.profiler.events[eventName] then
        table.insert(data.profiler.order, 1, eventName)
    end
    event.count = (event.count or 0) + 1
    event.lastAt = now()
    data.profiler.events[eventName] = event
    while #data.profiler.order > 80 do
        local key = table.remove(data.profiler.order)
        data.profiler.events[key] = nil
    end
end

function Addon:RecordProfilerRouteOpen(routeId, tabId, contentHeight)
    local data = productivityData(self)
    if data.profiler.enabled == false then
        return
    end
    routeId = tostring(routeId or tabId or "unknown")
    local row = data.profiler.routeStats[routeId] or { routeId = routeId, count = 0 }
    row.count = (row.count or 0) + 1
    row.lastAt = now()
    row.tabId = tabId
    row.contentHeight = contentHeight
    data.profiler.routeStats[routeId] = row
end

function Addon:RecordProfilerRouteTiming(routeId, elapsedMs)
    elapsedMs = tonumber(elapsedMs)
    if not elapsedMs then
        return
    end
    local data = productivityData(self)
    if data.profiler.enabled == false then
        return
    end
    routeId = tostring(routeId or "unknown")
    local row = data.profiler.routeStats[routeId] or { routeId = routeId, count = 0 }
    row.renderCount = (row.renderCount or 0) + 1
    row.lastMs = elapsedMs
    row.maxMs = math.max(tonumber(row.maxMs) or 0, elapsedMs)
    row.totalMs = (tonumber(row.totalMs) or 0) + elapsedMs
    row.avgMs = row.totalMs / row.renderCount
    row.lastAt = now()
    if elapsedMs >= 250 then
        row.slowCount = (row.slowCount or 0) + 1
    end
    data.profiler.routeStats[routeId] = row
end

function Addon:RecordProfilerProviderTiming(providerId, elapsedMs, detail)
    elapsedMs = tonumber(elapsedMs)
    if not elapsedMs then
        return
    end
    local data = productivityData(self)
    if data.profiler.enabled == false then
        return
    end
    providerId = tostring(providerId or "provider")
    local row = data.profiler.providers[providerId]
    if not row then
        row = { providerId = providerId, count = 0 }
        data.profiler.providers[providerId] = row
        table.insert(data.profiler.providerOrder, 1, providerId)
    end
    row.count = (row.count or 0) + 1
    row.lastMs = elapsedMs
    row.maxMs = math.max(tonumber(row.maxMs) or 0, elapsedMs)
    row.totalMs = (tonumber(row.totalMs) or 0) + elapsedMs
    row.avgMs = row.totalMs / row.count
    row.lastAt = now()
    row.detail = detail
    if elapsedMs >= 100 then
        row.slowCount = (row.slowCount or 0) + 1
    end
    while #data.profiler.providerOrder > 80 do
        local key = table.remove(data.profiler.providerOrder)
        data.profiler.providers[key] = nil
    end
end

function Addon:MeasureProvider(providerId, callback, detail)
    if type(callback) ~= "function" then
        return nil
    end
    local startedAt = profilerNowMs()
    local results = { callback() }
    self:RecordProfilerProviderTiming(providerId, profilerNowMs() - startedAt, detail)
    return unpack(results)
end

function Addon:ClearPerformanceProfiler()
    local data = productivityData(self)
    data.profiler.routeStats = {}
    data.profiler.events = {}
    data.profiler.order = {}
    data.profiler.providers = {}
    data.profiler.providerOrder = {}
    self:RecordOfficerChangelog("Performance profiler cleared", "Route and event counters cleared.", "tools.profiler", nil, "muted")
    return true, "Performance profiler cleared."
end

function Addon:GetPerformanceProfilerRows(limit)
    local data = productivityData(self)
    local rows = {
        routeRow("Performance profiler", data.profiler.enabled and "ON: route opens, event counters, storage pressure, and watchdog rows." or "OFF.", "tools.profiler", nil, data.profiler.enabled and "selected" or "muted"),
    }
    local routeRows = {}
    for _, row in pairs(data.profiler.routeStats or {}) do
        table.insert(routeRows, row)
    end
    table.sort(routeRows, function(left, right)
        if (left.maxMs or 0) == (right.maxMs or 0) then
            return (left.count or 0) > (right.count or 0)
        end
        return (left.maxMs or 0) > (right.maxMs or 0)
    end)
    for index, row in ipairs(routeRows) do
        local timing = row.lastMs and (" / last " .. formatProfilerMs(row.lastMs) .. " / avg " .. formatProfilerMs(row.avgMs) .. " / max " .. formatProfilerMs(row.maxMs)) or ""
        table.insert(rows, routeRow("Route: " .. tostring(row.routeId), tostring(row.count or 0) .. " open(s)" .. timing .. ", last " .. formatDate(row.lastAt) .. ", height " .. tostring(row.contentHeight or "unknown") .. ".", row.routeId, nil, (row.maxMs or 0) >= 500 and "danger" or (index <= 3 and "selected" or "expanded")))
        if index >= 16 then break end
    end
    local providerRows = {}
    for _, row in pairs(data.profiler.providers or {}) do
        table.insert(providerRows, row)
    end
    table.sort(providerRows, function(left, right)
        if (left.maxMs or 0) == (right.maxMs or 0) then
            return tostring(left.providerId) < tostring(right.providerId)
        end
        return (left.maxMs or 0) > (right.maxMs or 0)
    end)
    for index, row in ipairs(providerRows) do
        table.insert(rows, routeRow("Provider: " .. tostring(row.providerId), tostring(row.count or 0) .. " call(s) / last " .. formatProfilerMs(row.lastMs) .. " / avg " .. formatProfilerMs(row.avgMs) .. " / max " .. formatProfilerMs(row.maxMs) .. (row.detail and (" / " .. tostring(row.detail)) or ""), "tools.profiler", nil, (row.maxMs or 0) >= 250 and "danger" or "expanded"))
        if index >= 16 then break end
    end
    for _, eventName in ipairs(data.profiler.order or {}) do
        local event = data.profiler.events[eventName]
        if event then
            table.insert(rows, routeRow("Event: " .. tostring(eventName), tostring(event.count or 0) .. " event(s), last " .. formatDate(event.lastAt) .. ".", "tools.profiler", nil, (event.count or 0) > 200 and "danger" or "expanded"))
        end
    end
    addRowsWithPrefix(rows, self.GetSavedDataSizeRows and self:GetSavedDataSizeRows(6) or {}, "Storage: ", 6)
    addRowsWithPrefix(rows, self.GetRuntimeWatchdogRows and self:GetRuntimeWatchdogRows(6) or {}, "Watchdog: ", 6)
    limit = limit or 120
    while #rows > limit do table.remove(rows) end
    return rows
end

function Addon:SetSocialMemoryEvidence(playerName, severity, evidence, note, days)
    playerName = Utils.Trim(playerName or "")
    if playerName == "" then
        return false, "Player name is required."
    end
    severity = Utils.NormalizeKey(severity or "watch")
    if severity == "toxic" then severity = "avoid" end
    if severity ~= "watch" and severity ~= "avoid" and severity ~= "block" and severity ~= "good" and severity ~= "clear" then
        severity = "watch"
    end
    local memory = ensureMemory(self)
    local player = self.EnsureRaidMemoryPlayer and self:EnsureRaidMemoryPlayer(playerName) or nil
    local key = recordKey("social")
    local expiresAt
    days = tonumber(days)
    if days and days > 0 then
        expiresAt = now() + math.floor(days * 86400)
    end
    memory.socialMemory.entries[key] = {
        key = key,
        playerName = playerName,
        severity = severity,
        evidence = Utils.Trim(evidence or ""),
        note = Utils.Trim(note or ""),
        createdAt = now(),
        expiresAt = expiresAt,
    }
    table.insert(memory.socialMemory.order, 1, key)
    capOrderedMap(memory.socialMemory.entries, memory.socialMemory.order, 300)
    if player then
        player.socialSeverity = severity ~= "clear" and severity or nil
        player.socialEvidenceCount = (player.socialEvidenceCount or 0) + 1
        player.socialLastEvidence = Utils.Trim(evidence or note or "")
        player.socialExpiresAt = expiresAt
    end
    if severity == "block" then
        self:SetRaidMemoryTag(playerName, "toxic", note ~= "" and note or evidence)
    elseif severity == "avoid" or severity == "watch" then
        self:SetRaidMemoryTag(playerName, severity == "avoid" and "avoid" or "note", note ~= "" and note or evidence)
    elseif severity == "good" then
        self:SetRaidMemoryTag(playerName, "good", note ~= "" and note or evidence)
    elseif severity == "clear" then
        self:SetRaidMemoryTag(playerName, "clear")
    end
    self:RecordOfficerChangelog("Social memory", shortName(playerName) .. " / " .. severity .. " / " .. tostring(evidence or note or ""), "tools.socialmemory", { playerName = playerName }, severity == "block" and "danger" or "expanded")
    return true, "Social memory saved for " .. shortName(playerName) .. "."
end

function Addon:GetSocialMemoryRows(playerName, limit)
    local memory = ensureMemory(self)
    local rows = {
        routeRow("Social memory", "Evidence-based player memory with severity, expiry, and private tags.", "tools.socialmemory", playerName and { playerName = playerName } or nil, "selected"),
    }
    for _, key in ipairs(memory.socialMemory.order or {}) do
        local entry = memory.socialMemory.entries[key]
        if entry and (not playerName or playerNameMatches(entry.playerName, playerName)) then
            local expired = entry.expiresAt and entry.expiresAt < now()
            table.insert(rows, routeRow(shortName(entry.playerName) .. " - " .. tostring(entry.severity), tostring(entry.evidence or "") .. (entry.note ~= "" and (" / " .. tostring(entry.note)) or "") .. (entry.expiresAt and (" / expires " .. formatDate(entry.expiresAt)) or " / no expiry"), "memory.player", { playerName = entry.playerName }, expired and "muted" or (entry.severity == "block" and "danger" or (entry.severity == "avoid" and "selected" or "expanded"))))
        end
    end
    if #rows == 1 then
        table.insert(rows, routeRow("No social evidence saved", "Use /coach social <player> <watch|avoid|block|good|clear> <evidence>.", "memory.players", nil, "muted"))
    end
    limit = limit or 120
    while #rows > limit do table.remove(rows) end
    return rows
end

function Addon:GetFullQADashboardRows(raidQuery, limit)
    local raidId = selectedRaidId(self, raidQuery)
    local rows = {
        routeRow("Release QA dashboard", raidId and tostring((self.raids and self.raids[raidId] and self.raids[raidId].name) or raidId) or "Current addon state", "tools.qadashboard", raidId and { raidId = raidId } or nil, "selected"),
    }
    addRowsWithPrefix(rows, self.GetRouteSmokeRows and self:GetRouteSmokeRows(8) or {}, "Route: ", 8)
    addRowsWithPrefix(rows, self.GetEncounterRegressionRows and self:GetEncounterRegressionRows(raidId, nil, 10) or {}, "Regression: ", 10)
    addRowsWithPrefix(rows, self.GetBossDataAutoFixRows and self:GetBossDataAutoFixRows(raidId, nil, 10) or {}, "Auto-fix: ", 10)
    addRowsWithPrefix(rows, self.GetLiveRecorderCaptureGoalRows and self:GetLiveRecorderCaptureGoalRows(raidId, nil, 8) or {}, "Capture: ", 8)
    addRowsWithPrefix(rows, self.GetObservedTimerCalibrationRows and self:GetObservedTimerCalibrationRows(raidId, nil, 8) or {}, "Timer cal: ", 8)
    addRowsWithPrefix(rows, self.GetBossDataSourceAuditRows and self:GetBossDataSourceAuditRows(raidId, nil, 8) or {}, "Source: ", 8)
    addRowsWithPrefix(rows, self.GetAssignmentConflictRows and self:GetAssignmentConflictRows(raidId, nil, 8) or {}, "Assign: ", 8)
    addRowsWithPrefix(rows, self.GetBossDataDiffReviewRows and self:GetBossDataDiffReviewRows(raidId, nil, 8) or {}, "Diff: ", 8)
    addRowsWithPrefix(rows, self.GetDataRepairInboxRows and self:GetDataRepairInboxRows(raidId, 10) or {}, "Repair: ", 10)
    addRowsWithPrefix(rows, self.GetPerformanceProfilerRows and self:GetPerformanceProfilerRows(8) or {}, "Profiler: ", 8)
    addRowsWithPrefix(rows, self.GetOfficerSyncPackDiffRows and self:GetOfficerSyncPackDiffRows(6) or {}, "Sync: ", 6)
    addRowsWithPrefix(rows, self.GetSavedVariablesGuardRows and self:GetSavedVariablesGuardRows(6) or {}, "SV: ", 6)
    limit = limit or 140
    while #rows > limit do table.remove(rows) end
    return rows
end

local function hasAbilitySpellId(ability)
    if not ability then
        return false
    end
    if ability.spellId then
        return true
    end
    return #(ability.spellIds or {}) > 0
end

local function hasAbilityTiming(ability)
    if not ability then
        return false
    end
    return ability.timing or ability.cooldown or ability.frequency or ability.interval or ability.firstCast or ability.castInterval
end

local function hasAbilityDamage(addon, ability)
    if not ability then
        return false
    end
    if ability.damage or ability.healing or ability.amount or ability.effect then
        return true
    end
    local text = addon.GetSpellDamageText and addon:GetSpellDamageText(ability) or nil
    text = tostring(text or ""):lower()
    return text ~= "" and text ~= "damage unknown" and text ~= "unknown"
end

local function abilityIconMissing(ability)
    if not ability then
        return false
    end
    return not ability.icon and not ability.spellId and #(ability.spellIds or {}) == 0
end

local function recorderItemIsActionable(addon, item, kind)
    if kind == "spell" and addon.IsRecorderUnknownSpellItem then
        return addon:IsRecorderUnknownSpellItem(item)
    elseif kind == "npc" and addon.IsRecorderUnknownNpcItem then
        return addon:IsRecorderUnknownNpcItem(item)
    end
    return item ~= nil
end

local function countRecorderItemsForEncounter(addon, recorderMap, encounterId, kind)
    local count = 0
    for _, item in pairs(recorderMap or {}) do
        if item and item.encounterId == encounterId and recorderItemIsActionable(addon, item, kind) then
            count = count + 1
        end
    end
    return count
end

local function countPullObservedAbility(addon, encounter, ability)
    local byId, byName = {}, normalizeSearch(ability and ability.name or "")
    local count, amount, pulls = 0, 0, 0
    if ability then
        if ability.id then byId[tostring(ability.id)] = true end
        if ability.spellId then byId[tostring(ability.spellId)] = true end
        for _, spellId in ipairs(ability.spellIds or {}) do
            byId[tostring(spellId)] = true
        end
    end
    for _, pull in ipairs((addon.charDB and addon.charDB.pullHistory) or {}) do
        if pull and encounter and pull.encounterId == encounter.id then
            local seenInPull = false
            for abilityId, data in pairs(pull.damageByAbility or {}) do
                local nameMatch = byName ~= "" and normalizeSearch(data and data.name or "") == byName
                if byId[tostring(abilityId)] or nameMatch then
                    count = count + (tonumber(data and data.count) or 0)
                    amount = amount + (tonumber(data and data.amount) or 0)
                    seenInPull = true
                end
            end
            if seenInPull then
                pulls = pulls + 1
            end
        end
    end

    local recorder = addon.charDB and addon.charDB.liveRecorder or {}
    local recorderSeen = false
    for _, event in ipairs(recorder.events or {}) do
        if event and encounter and event.encounterId == encounter.id then
            local eventNameMatch = byName ~= "" and normalizeSearch(event.spellName or "") == byName
            if byId[tostring(event.abilityId)] or byId[tostring(event.spellId)] or eventNameMatch then
                count = count + 1
                recorderSeen = true
            end
        end
    end
    for _, item in pairs(recorder.unknownSpells or {}) do
        if item and encounter and item.encounterId == encounter.id and byId[tostring(item.spellId)] then
            local sourceMatches = true
            if addon.RecorderNpcNameMatchesMappedNpc and item.sourceNpcId then
                sourceMatches = addon:RecorderNpcNameMatchesMappedNpc(item.sourceNpcId, item.sourceName)
            end
            if sourceMatches then
                count = count + (tonumber(item.count) or 1)
                recorderSeen = true
            end
        end
    end
    if recorderSeen and pulls == 0 then
        pulls = 1
    end
    return count, amount, pulls
end

local function timerDriftForAbility(addon, encounter, ability)
    if addon.GetEncounterTimerDriftSummary then
        return addon:GetEncounterTimerDriftSummary(encounter, ability and ability.id)
    end
    local memory = addon.profile and addon.profile.raidMemory
    local stats = memory and memory.encounterTimerDrift and memory.encounterTimerDrift.stats
    return stats and encounter and ability and stats[tostring(encounter.id) .. ":" .. tostring(ability.id or "unknown")] or nil
end

local function driftState(stat)
    if not stat or (tonumber(stat.count) or 0) == 0 then
        return "muted"
    end
    local avgAbs = tonumber(stat.avgAbsDrift) or 0
    if avgAbs > 6 then
        return "danger"
    elseif avgAbs > 2.5 then
        return "selected"
    end
    return "expanded"
end

local function driftText(stat)
    if not stat or (tonumber(stat.count) or 0) == 0 then
        return "drift no samples"
    end
    return "drift avg " .. formatDuration(stat.avgAbsDrift) ..
        ", last " .. formatSignedDuration(stat.lastDrift) ..
        ", samples " .. tostring(stat.count)
end

local function buildCaptureGoalSnapshot(addon, boss)
    local recorder = addon.charDB and addon.charDB.liveRecorder or {}
    local stages = addon.GetEncounterStages and addon:GetEncounterStages(boss) or (boss.stages or {})
    local phaseRules = addon.GetEncounterPhaseRules and addon:GetEncounterPhaseRules(boss) or nil
    local snapshot = {
        encounterId = boss.id,
        raidId = boss.raidId,
        encounterName = boss.name,
        capturedAt = now(),
        gaps = {},
        score = 100,
    }
    local missingSpellIds, missingTiming, missingDamage, missingIcons = 0, 0, 0, 0
    for _, ability in ipairs(boss.abilities or {}) do
        if not hasAbilitySpellId(ability) then missingSpellIds = missingSpellIds + 1 end
        if not hasAbilityTiming(ability) then missingTiming = missingTiming + 1 end
        if not hasAbilityDamage(addon, ability) then missingDamage = missingDamage + 1 end
        if abilityIconMissing(ability) then missingIcons = missingIcons + 1 end
    end
    local actorVisualGaps = 0
    for _, actor in ipairs(boss.actors or {}) do
        if not actor.npcId and not actor.portraitNpcId and not actor.icon then
            actorVisualGaps = actorVisualGaps + 1
        end
    end
    local unknownSpells = countRecorderItemsForEncounter(addon, recorder.unknownSpells, boss.id, "spell")
    local unknownNpcs = countRecorderItemsForEncounter(addon, recorder.unknownNpcs, boss.id, "npc")
    local function addGap(kind, count, detail, state)
        if count and count > 0 then
            table.insert(snapshot.gaps, {
                kind = kind,
                count = count,
                detail = detail,
                state = state or "danger",
            })
            snapshot.score = snapshot.score - math.min(25, count * 5)
        end
    end
    addGap("spell_id", missingSpellIds, "Spell IDs let the recorder, timers, and tooltips map events to guide rows.")
    addGap("timing", missingTiming, "Timing/cooldown data drives countdowns and next-30-second calls.", "selected")
    addGap("damage", missingDamage, "Damage/healing/impact text is needed for total unmitigated damage context.", "selected")
    addGap("icon", missingIcons, "Missing icon source. Add spell IDs first when possible.", "expanded")
    addGap("actor_visual", actorVisualGaps, "Actors without NPC/model/icon data make multi-target phases harder to read.", "selected")
    if #(stages or {}) > 1 and not phaseRules then
        addGap("phase_rules", 1, "Multi-phase fight needs explicit phase rules for recorder and model switching.", "danger")
    end
    addGap("unknown_spell", unknownSpells, "Live recorder saw unmapped spell(s) for this encounter.", "danger")
    addGap("unknown_npc", unknownNpcs, "Live recorder saw unmapped NPC(s) for this encounter.", "selected")
    snapshot.score = math.max(0, math.min(100, snapshot.score))
    return snapshot
end

function Addon:RefreshLiveRecorderCaptureGoals(raidQuery, encounterOrId)
    local bosses, raidId = selectedBosses(self, raidQuery, encounterOrId)
    local memory = ensureMemory(self)
    local totalGaps = 0
    for _, boss in ipairs(bosses or {}) do
        local snapshot = buildCaptureGoalSnapshot(self, boss)
        local key = tostring(boss.id)
        removeListValue(memory.captureGoals.order, key)
        memory.captureGoals.snapshots[key] = snapshot
        table.insert(memory.captureGoals.order, 1, key)
        totalGaps = totalGaps + #(snapshot.gaps or {})
    end
    capOrderedMap(memory.captureGoals.snapshots, memory.captureGoals.order, 120)
    self:RecordOfficerChangelog("Live recorder capture goals", tostring(#(bosses or {})) .. " boss(es), " .. tostring(totalGaps) .. " gap group(s).", "tools.capturegoals", raidId and { raidId = raidId } or nil, totalGaps > 0 and "danger" or "expanded")
    return true, "Capture goals refreshed: " .. tostring(#(bosses or {})) .. " boss(es), " .. tostring(totalGaps) .. " gap group(s)."
end

function Addon:GetLiveRecorderCaptureGoalRows(raidQuery, encounterOrId, limit)
    local memory = ensureMemory(self)
    local bosses, raidId = selectedBosses(self, raidQuery, encounterOrId)
    local allowed = {}
    for _, boss in ipairs(bosses or {}) do
        allowed[boss.id] = boss
    end
    local rows = {
        routeRow("Live recorder capture goals", "Target the missing evidence that would improve boss guides, timers, models, and damage truth.", "tools.capturegoals", raidId and { raidId = raidId } or nil, "selected"),
    }
    local seen = {}
    local function addSnapshot(snapshot)
        if not snapshot or not allowed[snapshot.encounterId] then
            return
        end
        seen[snapshot.encounterId] = true
        local state = #(snapshot.gaps or {}) > 0 and "danger" or "expanded"
        table.insert(rows, routeRow(tostring(snapshot.encounterName or snapshot.encounterId) .. " capture score " .. tostring(snapshot.score or 0) .. "/100", tostring(#(snapshot.gaps or {})) .. " gap group(s), refreshed " .. formatDate(snapshot.capturedAt) .. ".", "tools.capturegoals", { encounterId = snapshot.encounterId, raidId = snapshot.raidId }, state))
        for _, gap in ipairs(snapshot.gaps or {}) do
            table.insert(rows, routeRow("Capture: " .. tostring(gap.kind) .. " x" .. tostring(gap.count or 0), tostring(gap.detail or ""), gap.kind == "unknown_spell" and "tools.autofix" or "tools.dataeditor", { encounterId = snapshot.encounterId, raidId = snapshot.raidId }, gap.state or "selected"))
        end
    end
    for _, key in ipairs(memory.captureGoals.order or {}) do
        addSnapshot(memory.captureGoals.snapshots[key])
    end
    for _, boss in ipairs(bosses or {}) do
        if not seen[boss.id] then
            addSnapshot(buildCaptureGoalSnapshot(self, boss))
        end
    end
    if #rows == 1 then
        table.insert(rows, routeRow("No boss scope", "Choose a raid or boss, then click Refresh.", "raids.home", nil, "muted"))
    end
    limit = limit or 160
    while #rows > limit do table.remove(rows) end
    return rows
end

local function buildTimerCalibrationSummary(addon, boss)
    local summary = {
        encounterId = boss.id,
        raidId = boss.raidId,
        encounterName = boss.name,
        calibratedAt = now(),
        rows = {},
        observed = 0,
        missingTiming = 0,
        driftSamples = 0,
        driftTotalAbs = 0,
        highDrift = 0,
    }
    for _, ability in ipairs(boss.abilities or {}) do
        local count, amount, pulls = countPullObservedAbility(addon, boss, ability)
        local timing = addon.FormatSpellTiming and addon:FormatSpellTiming(boss, ability) or tostring(ability.timing or ability.cooldown or ability.frequency or ability.interval or "timing unknown")
        local hasTiming = hasAbilityTiming(ability)
        local observed = addon.GetObservedTimerForAbility and addon:GetObservedTimerForAbility(boss, ability) or nil
        local drift = timerDriftForAbility(addon, boss, ability)
        local observedText = "TRC no cadence sample yet"
        if observed and observed.remaining then
            observedText = "TRC next " .. formatDuration(observed.remaining) .. ", interval " .. formatDuration(observed.interval or observed.avgInterval or observed.expectedInterval)
        elseif observed and observed.avgInterval then
            observedText = "TRC observed every " .. formatDuration(observed.avgInterval) .. " from " .. tostring(observed.samples or 0) .. " interval sample(s)"
        elseif observed and observed.expectedInterval then
            observedText = "TRC waiting for evidence; guide interval " .. formatDuration(observed.expectedInterval)
        end
        if drift and (tonumber(drift.count) or 0) > 0 then
            local driftCount = tonumber(drift.count) or 0
            local avgAbs = tonumber(drift.avgAbsDrift) or 0
            summary.driftSamples = summary.driftSamples + driftCount
            summary.driftTotalAbs = summary.driftTotalAbs + (avgAbs * driftCount)
            if avgAbs > 6 then
                summary.highDrift = summary.highDrift + 1
            end
        end
        if count > 0 then
            summary.observed = summary.observed + 1
        end
        if not hasTiming then
            summary.missingTiming = summary.missingTiming + 1
        end
        if count > 0 or hasTiming or (drift and (tonumber(drift.count) or 0) > 0) or (observed and ((observed.samples or 0) > 0 or observed.expectedInterval)) then
            table.insert(summary.rows, {
                label = tostring(ability.name or ability.id),
                detail = "Guide " .. tostring(timing) .. " / " .. observedText .. " / " .. driftText(drift) .. " / pull evidence " .. tostring(count) .. " event(s), " .. formatLargeNumber(amount) .. " damage, " .. tostring(pulls) .. " pull(s).",
                state = driftState(drift) == "danger" and "danger" or ((observed and observed.remaining and observed.remaining <= 10) and "danger" or ((count > 0 and hasTiming) and "expanded" or ((count > 0 or not hasTiming) and "danger" or "muted"))),
                routeId = "tools.guidereality",
                params = { encounterId = boss.id },
            })
        end
    end
    table.sort(summary.rows, function(left, right)
        if rowSeverityValue(left.state) == rowSeverityValue(right.state) then
            return tostring(left.label) < tostring(right.label)
        end
        return rowSeverityValue(left.state) > rowSeverityValue(right.state)
    end)
    if summary.driftSamples > 0 then
        summary.avgAbsDrift = summary.driftTotalAbs / math.max(1, summary.driftSamples)
    end
    return summary
end

function Addon:RefreshObservedTimerCalibration(raidQuery, encounterOrId)
    local bosses, raidId = selectedBosses(self, raidQuery, encounterOrId)
    local memory = ensureMemory(self)
    local totalObserved = 0
    local totalDriftSamples = 0
    local highDrift = 0
    for _, boss in ipairs(bosses or {}) do
        local summary = buildTimerCalibrationSummary(self, boss)
        local key = tostring(boss.id)
        removeListValue(memory.timerCalibration.order, key)
        memory.timerCalibration.summaries[key] = summary
        table.insert(memory.timerCalibration.order, 1, key)
        totalObserved = totalObserved + (summary.observed or 0)
        totalDriftSamples = totalDriftSamples + (summary.driftSamples or 0)
        highDrift = highDrift + (summary.highDrift or 0)
    end
    capOrderedMap(memory.timerCalibration.summaries, memory.timerCalibration.order, 120)
    self:RecordOfficerChangelog("Timer calibration", tostring(#(bosses or {})) .. " boss(es), " .. tostring(totalObserved) .. " observed mechanic(s), " .. tostring(totalDriftSamples) .. " drift sample(s).", "tools.timercalibration", raidId and { raidId = raidId } or nil, highDrift > 0 and "danger" or (totalObserved > 0 and "selected" or "muted"))
    return true, "Timer calibration refreshed: " .. tostring(totalObserved) .. " observed mechanic(s), " .. tostring(totalDriftSamples) .. " drift sample(s)."
end

function Addon:GetObservedTimerCalibrationRows(raidQuery, encounterOrId, limit)
    local memory = ensureMemory(self)
    local bosses, raidId = selectedBosses(self, raidQuery, encounterOrId)
    local allowed = {}
    for _, boss in ipairs(bosses or {}) do
        allowed[boss.id] = boss
    end
    local rows = {
        routeRow("Observed timer calibration", "Compares guide timing coverage against recorded combat-log evidence.", "tools.timercalibration", raidId and { raidId = raidId } or nil, "selected"),
    }
    local seen = {}
    local function addSummary(summary)
        if not summary or not allowed[summary.encounterId] then
            return
        end
        seen[summary.encounterId] = true
        local driftDetail = (tonumber(summary.driftSamples) or 0) > 0
            and (", drift avg " .. formatDuration(summary.avgAbsDrift) .. " from " .. tostring(summary.driftSamples) .. " sample(s)")
            or ", no drift samples yet"
        table.insert(rows, routeRow(tostring(summary.encounterName or summary.encounterId), tostring(summary.observed or 0) .. " observed mechanic(s), " .. tostring(summary.missingTiming or 0) .. " missing timing field(s)" .. driftDetail .. ", TRC learned cadence included, refreshed " .. formatDate(summary.calibratedAt) .. ".", "tools.timercalibration", { encounterId = summary.encounterId, raidId = summary.raidId }, (summary.highDrift or 0) > 0 and "danger" or ((summary.missingTiming or 0) > 0 and "selected" or "expanded")))
        addRowsWithPrefix(rows, summary.rows or {}, "Ability: ", 12)
    end
    for _, key in ipairs(memory.timerCalibration.order or {}) do
        addSummary(memory.timerCalibration.summaries[key])
    end
    for _, boss in ipairs(bosses or {}) do
        if not seen[boss.id] then
            addSummary(buildTimerCalibrationSummary(self, boss))
        end
    end
    if #rows == 1 then
        table.insert(rows, routeRow("No calibration scope", "Record pulls or choose a boss with timing data.", "tools.recorder", nil, "muted"))
    end
    limit = limit or 160
    while #rows > limit do table.remove(rows) end
    return rows
end

local function classifyPullRootCause(addon, pull)
    local encounter = pull and pull.encounterId and addon:GetEncounter(pull.encounterId) or nil
    local deathCount = #(pull and pull.deaths or {})
    local avoidableCount, avoidableAmount = 0, 0
    for _, data in pairs((pull and pull.damageByAbility) or {}) do
        avoidableCount = avoidableCount + (tonumber(data.count) or 0)
        avoidableAmount = avoidableAmount + (tonumber(data.amount) or 0)
    end
    local missingAssignments = 0
    if encounter and addon.GetAssignmentCoverage then
        local coverage = addon:GetAssignmentCoverage(encounter)
        missingAssignments = tonumber(coverage and coverage.missing) or 0
    end
    local cause, detail, state = "Execution drift", "Review deaths, positioning, and call timing.", "selected"
    if deathCount >= 5 then
        cause, detail, state = "Death cascade", tostring(deathCount) .. " death(s) before kill. Check first deaths and healer cooldown plan.", "danger"
    elseif avoidableCount >= 8 then
        cause, detail, state = "Avoidable mechanics", tostring(avoidableCount) .. " avoidable hit(s), " .. formatLargeNumber(avoidableAmount) .. " damage.", "danger"
    elseif missingAssignments > 0 then
        cause, detail, state = "Assignment gap", tostring(missingAssignments) .. " missing assignment(s) on the boss plan.", "danger"
    elseif deathCount > 0 then
        cause, detail, state = "Targeted deaths", tostring(deathCount) .. " death(s). Check personal weakness and death chain.", "selected"
    elseif pull and tonumber(pull.duration) and tonumber(pull.duration) < 45 then
        cause, detail, state = "Early wipe", "Attempt ended in " .. formatDuration(pull.duration) .. ". Check pull setup, tanks, and first mechanic.", "danger"
    end
    return {
        encounterId = pull and pull.encounterId,
        raidId = encounter and encounter.raidId,
        encounterName = encounter and encounter.name or (pull and pull.encounterName) or "Unknown pull",
        timestamp = pull and (pull.endedAt or pull.timestamp or pull.startedAt),
        duration = pull and pull.duration,
        deathCount = deathCount,
        avoidableCount = avoidableCount,
        avoidableAmount = avoidableAmount,
        missingAssignments = missingAssignments,
        cause = cause,
        detail = detail,
        state = state,
    }
end

function Addon:ClassifyWipeRootCauses(raidQuery, encounterOrId)
    local bosses, raidId = selectedBosses(self, raidQuery, encounterOrId)
    local allowed = {}
    for _, boss in ipairs(bosses or {}) do
        allowed[boss.id] = true
    end
    local memory = ensureMemory(self)
    memory.wipeRootCauses.pulls = {}
    memory.wipeRootCauses.order = {}
    local count = 0
    for index = #((self.charDB and self.charDB.pullHistory) or {}), 1, -1 do
        local pull = self.charDB.pullHistory[index]
        if pull and pull.success ~= true and (not pull.encounterId or allowed[pull.encounterId]) then
            local row = classifyPullRootCause(self, pull)
            local key = tostring(pull.encounterId or "unknown") .. ":" .. tostring(row.timestamp or index) .. ":" .. tostring(index)
            row.key = key
            memory.wipeRootCauses.pulls[key] = row
            table.insert(memory.wipeRootCauses.order, key)
            count = count + 1
            if count >= 80 then
                break
            end
        end
    end
    self:RecordOfficerChangelog("Wipe root-cause classifier", tostring(count) .. " wipe(s) classified.", "tools.wipecauses", raidId and { raidId = raidId } or nil, count > 0 and "danger" or "muted")
    return true, "Wipe root causes classified: " .. tostring(count) .. "."
end

function Addon:GetWipeRootCauseRows(raidQuery, encounterOrId, limit)
    local memory = ensureMemory(self)
    local bosses, raidId = selectedBosses(self, raidQuery, encounterOrId)
    local allowed = {}
    for _, boss in ipairs(bosses or {}) do
        allowed[boss.id] = true
    end
    local rows = {
        routeRow("Wipe root-cause classifier", "Heuristic classifier from deaths, avoidable hits, assignment gaps, and pull duration.", "tools.wipecauses", raidId and { raidId = raidId } or nil, "danger"),
    }
    for _, key in ipairs(memory.wipeRootCauses.order or {}) do
        local row = memory.wipeRootCauses.pulls[key]
        if row and (not row.encounterId or allowed[row.encounterId]) then
            table.insert(rows, routeRow(tostring(row.encounterName) .. " - " .. tostring(row.cause), tostring(row.detail) .. " / deaths " .. tostring(row.deathCount or 0) .. " / avoidable " .. tostring(row.avoidableCount or 0) .. " / " .. formatDate(row.timestamp) .. ".", row.encounterId and "tools.pullreplay" or "memory.sessions", row.encounterId and { encounterId = row.encounterId } or nil, row.state or "selected"))
        end
    end
    if #rows == 1 then
        table.insert(rows, routeRow("No classified wipes", "Click Classify after a recorded wipe or seed sandbox data.", "tools.pullreplay", nil, "muted"))
    end
    addRowsWithPrefix(rows, self.GetDeathChainRows and self:GetDeathChainRows(nil, 8) or {}, "Death: ", 8)
    limit = limit or 120
    while #rows > limit do table.remove(rows) end
    return rows
end

function Addon:SetNextThirtyModeEnabled(enabled)
    local data = productivityData(self)
    data.nextThirty.enabled = enabled == true
    self:RecordOfficerChangelog("Next 30 seconds mode", data.nextThirty.enabled and "Enabled compact live call mode." or "Disabled compact live call mode.", "tools.nextthirty", nil, data.nextThirty.enabled and "selected" or "muted")
    return true, "Next 30 Seconds mode " .. (data.nextThirty.enabled and "enabled." or "disabled.")
end

local function currentOwnerForMechanic(addon, encounter, ability)
    local memory = ensureMemory(addon)
    local matrix = encounter and memory.mechanicOwnership.matrices[encounter.id] or nil
    local slotId = ability and Utils.NormalizeKey("ability_" .. tostring(ability.id or ability.name)) or ""
    local slot = matrix and matrix.slots and matrix.slots[slotId] or nil
    if slot and slot.playerName and slot.playerName ~= "" then
        return shortName(slot.playerName), slot.backupName and slot.backupName ~= "" and shortName(slot.backupName) or nil
    end
    local board = encounter and memory.assignmentWhiteboard.boards[encounter.id] or nil
    local whiteboard = board and board.slots and board.slots[slotId] or nil
    if whiteboard and whiteboard.playerName and whiteboard.playerName ~= "" then
        return shortName(whiteboard.playerName), nil
    end
    return nil, nil
end

function Addon:GetNextThirtySecondsRows(encounterOrId, limit)
    local encounter = resolveEncounter(self, encounterOrId)
    local data = productivityData(self)
    local rows = {
        routeRow("Next 30 Seconds", (data.nextThirty.enabled and "ON" or "OFF") .. " / live call board for the current boss.", "tools.nextthirty", encounter and { encounterId = encounter.id } or nil, data.nextThirty.enabled and "selected" or "muted"),
    }
    if not encounter then
        table.insert(rows, routeRow("No boss selected", "Target/open a boss to get immediate calls.", "raids.home", nil, "muted"))
        return rows
    end
    local added = 0
    for _, row in ipairs(self.GetLiveTimelineRows and self:GetLiveTimelineRows(encounter, 10) or {}) do
        local seconds = tonumber(row.seconds) or 999
        if seconds <= 30 then
            table.insert(rows, routeRow("Now: " .. tostring(row.label), tostring(row.detail or "") .. " / call owner " .. tostring(row.owner or "raid lead"), "tools.timers", { encounterId = encounter.id }, seconds <= 10 and "danger" or "selected"))
            added = added + 1
        end
    end
    local abilities = self.Utils.CopyTable(encounter.abilities or {})
    table.sort(abilities, function(left, right)
        return self:GetAlertPriority(left.priority) > self:GetAlertPriority(right.priority)
    end)
    for _, ability in ipairs(abilities) do
        if added >= 6 then
            break
        end
        local owner, backup = currentOwnerForMechanic(self, encounter, ability)
        local timing = self.FormatSpellTiming and self:FormatSpellTiming(encounter, ability) or tostring(ability.timing or ability.cooldown or ability.frequency or "watch timer")
        table.insert(rows, routeRow("Prep: " .. tostring(ability.name or ability.id), tostring(timing) .. " / " .. tostring(ability.normalText or ability.newPlayerText or ability.impact or "react") .. " / owner " .. tostring(owner or "unassigned") .. tostring(backup and (" / backup " .. backup) or ""), "tools.ownershipmatrix", { encounterId = encounter.id }, owner and "expanded" or "danger"))
        added = added + 1
    end
    addRowsWithPrefix(rows, self.GetRaidLeadVoiceScriptRows and self:GetRaidLeadVoiceScriptRows(encounter, 4) or {}, "Voice: ", 4)
    limit = limit or 80
    while #rows > limit do table.remove(rows) end
    return rows
end

function Addon:BuildBossDataDiffReview(raidQuery, encounterOrId)
    local bosses, raidId = selectedBosses(self, raidQuery, encounterOrId)
    local memory = ensureMemory(self)
    local created = 0
    for _, boss in ipairs(bosses or {}) do
        local review = {
            encounterId = boss.id,
            raidId = boss.raidId,
            encounterName = boss.name,
            reviewedAt = now(),
            rows = {},
            openFixes = 0,
            localEdits = 0,
        }
        for _, key in ipairs(memory.dataAutoFixQueue.order or {}) do
            local suggestion = memory.dataAutoFixQueue.suggestions[key]
            if suggestion and suggestion.encounterId == boss.id then
                if suggestion.status ~= "applied" then
                    review.openFixes = review.openFixes + 1
                end
                table.insert(review.rows, routeRow("Auto-fix: " .. tostring(suggestion.label or key), tostring(suggestion.detail or suggestion.value or "") .. " / status " .. tostring(suggestion.status or "open"), "tools.autofix", { encounterId = boss.id, raidId = boss.raidId }, suggestion.status == "applied" and "expanded" or "danger"))
            end
        end
        local edits = self.charDB and self.charDB.bossDataEdits and self.charDB.bossDataEdits[boss.id] or {}
        for abilityId, fields in pairs(edits or {}) do
            for field, edit in pairs(fields or {}) do
                review.localEdits = review.localEdits + 1
                table.insert(review.rows, routeRow("Local edit: " .. tostring(abilityId) .. " / " .. tostring(field), tostring(edit and edit.value or "") .. " / updated " .. formatDate(edit and edit.updatedAt), "tools.dataeditor", { encounterId = boss.id, abilityId = abilityId, field = field }, "selected"))
            end
        end
        if #review.rows == 0 then
            table.insert(review.rows, routeRow("No pending boss data diffs", "Regression, recorder, and manual data edits are clean for this boss.", "boss.guide", { encounterId = boss.id, section = "overview" }, "expanded"))
        end
        local key = tostring(boss.id)
        removeListValue(memory.bossDataDiffs.order, key)
        memory.bossDataDiffs.reviews[key] = review
        table.insert(memory.bossDataDiffs.order, 1, key)
        created = created + 1
    end
    capOrderedMap(memory.bossDataDiffs.reviews, memory.bossDataDiffs.order, 120)
    self:RecordOfficerChangelog("Boss data diff review", tostring(created) .. " boss review(s) built.", "tools.datadiffreview", raidId and { raidId = raidId } or nil, "selected")
    return true, "Boss data diff review built for " .. tostring(created) .. " boss(es)."
end

function Addon:GetBossDataDiffReviewRows(raidQuery, encounterOrId, limit)
    local memory = ensureMemory(self)
    local bosses, raidId = selectedBosses(self, raidQuery, encounterOrId)
    local allowed = {}
    for _, boss in ipairs(bosses or {}) do
        allowed[boss.id] = true
    end
    local rows = {
        routeRow("Boss data diff review", "Review manual boss edits and auto-fix suggestions before applying or sharing.", "tools.datadiffreview", raidId and { raidId = raidId } or nil, "selected"),
    }
    for _, key in ipairs(memory.bossDataDiffs.order or {}) do
        local review = memory.bossDataDiffs.reviews[key]
        if review and allowed[review.encounterId] then
            table.insert(rows, routeRow(tostring(review.encounterName), tostring(review.openFixes or 0) .. " open fix(es), " .. tostring(review.localEdits or 0) .. " local edit(s), reviewed " .. formatDate(review.reviewedAt) .. ".", "tools.datadiffreview", { encounterId = review.encounterId, raidId = review.raidId }, (review.openFixes or 0) > 0 and "danger" or "expanded"))
            addRowsWithPrefix(rows, review.rows or {}, "", 10)
        end
    end
    if #rows == 1 then
        table.insert(rows, routeRow("No diff review yet", "Click Build Review after running regression or auto-fix refresh.", "tools.autofix", raidId and { raidId = raidId } or nil, "muted"))
    end
    limit = limit or 140
    while #rows > limit do table.remove(rows) end
    return rows
end

local function buildMrtLines(addon, encounter)
    local lines = { "TRC MRT NOTE: " .. tostring(encounter and encounter.name or "Raid") }
    if encounter then
        local stages = addon.GetEncounterStages and addon:GetEncounterStages(encounter) or (encounter.stages or {})
        if #stages > 0 then
            local names = {}
            for _, stage in ipairs(stages) do
                table.insert(names, tostring(stage.name or stage.id))
            end
            table.insert(lines, "Phases: " .. table.concat(names, " -> "))
        end
        local abilities = addon.Utils.CopyTable(encounter.abilities or {})
        table.sort(abilities, function(left, right) return addon:GetAlertPriority(left.priority) > addon:GetAlertPriority(right.priority) end)
        for index = 1, math.min(8, #abilities) do
            local ability = abilities[index]
            local owner, backup = currentOwnerForMechanic(addon, encounter, ability)
            table.insert(lines, tostring(index) .. ". " .. tostring(ability.name or ability.id) .. " - " .. tostring(owner or "assign") .. tostring(backup and (" / backup " .. backup) or "") .. " - " .. tostring(ability.normalText or ability.newPlayerText or ability.impact or "react"))
        end
    else
        table.insert(lines, "Open a boss to export boss-specific assignments and callouts.")
    end
    return lines
end

local function buildWeakAuraHelperLines(addon, encounter)
    local lines = { "TRC WeakAura helper: " .. tostring(encounter and encounter.name or "Raid"), "Use these watched spell IDs/names for custom triggers; this is source text, not a compressed WA import." }
    if encounter then
        for _, ability in ipairs(encounter.abilities or {}) do
            local ids = {}
            if ability.spellId then table.insert(ids, tostring(ability.spellId)) end
            for _, spellId in ipairs(ability.spellIds or {}) do table.insert(ids, tostring(spellId)) end
            table.insert(lines, tostring(ability.name or ability.id) .. " / ids " .. (#ids > 0 and table.concat(ids, ",") or "missing") .. " / priority " .. tostring(ability.priority or "normal"))
        end
    end
    return lines
end

function Addon:BuildExternalExportSnippet(kind, encounterOrId, raidQuery)
    kind = Utils.NormalizeKey(kind or "mrt")
    if kind == "wa" then kind = "weakaura" end
    local encounter = resolveEncounter(self, encounterOrId)
    local raidId = (encounter and encounter.raidId) or selectedRaidId(self, raidQuery)
    local lines
    if kind == "mrt" or kind == "methodraidtools" then
        kind = "mrt"
        lines = buildMrtLines(self, encounter)
    elseif kind == "weakaura" or kind == "weakauras" then
        kind = "weakaura"
        lines = buildWeakAuraHelperLines(self, encounter)
    elseif kind == "assignments" then
        lines = {}
        for _, row in ipairs(self.GetMechanicOwnershipMatrixRows and self:GetMechanicOwnershipMatrixRows(encounter, 80) or {}) do
            table.insert(lines, tostring(row.label) .. " - " .. tostring(row.detail or ""))
        end
    else
        kind = "raidreport"
        lines = self.GetRaidExportLines and self:GetRaidExportLines("discord") or { "No raid export provider loaded." }
    end
    local memory = ensureMemory(self)
    local key = recordKey("export")
    memory.exportSnippets.snippets[key] = {
        key = key,
        kind = kind,
        encounterId = encounter and encounter.id or nil,
        raidId = raidId,
        createdAt = now(),
        lines = lines,
    }
    table.insert(memory.exportSnippets.order, 1, key)
    capOrderedMap(memory.exportSnippets.snippets, memory.exportSnippets.order, 30)
    self:RecordOfficerChangelog("External export snippet", tostring(kind) .. " / " .. tostring(encounter and encounter.name or raidId or "raid"), "tools.externalexports", encounter and { encounterId = encounter.id, raidId = raidId } or (raidId and { raidId = raidId } or nil), "expanded")
    return true, "Export snippet built: " .. tostring(kind) .. " (" .. tostring(#(lines or {})) .. " line(s))."
end

function Addon:GetExternalExportHelperRows(encounterOrId, raidQuery, limit)
    local encounter = resolveEncounter(self, encounterOrId)
    local raidId = (encounter and encounter.raidId) or selectedRaidId(self, raidQuery)
    local memory = ensureMemory(self)
    local rows = {
        routeRow("External export helpers", "MRT notes, WeakAura source lists, assignment text, and raid-report snippets.", "tools.externalexports", encounter and { encounterId = encounter.id, raidId = raidId } or (raidId and { raidId = raidId } or nil), "selected"),
    }
    for _, key in ipairs(memory.exportSnippets.order or {}) do
        local snippet = memory.exportSnippets.snippets[key]
        if snippet and (not encounter or snippet.encounterId == encounter.id) and (not raidId or snippet.raidId == raidId or not snippet.raidId) then
            table.insert(rows, routeRow("Snippet: " .. tostring(snippet.kind), tostring(#(snippet.lines or {})) .. " line(s), created " .. formatDate(snippet.createdAt) .. ".", "tools.externalexports", { encounterId = snippet.encounterId, raidId = snippet.raidId, snippetKey = key }, "expanded"))
            for index, line in ipairs(snippet.lines or {}) do
                if index > 10 then
                    break
                end
                table.insert(rows, routeRow("Line " .. tostring(index), line, "tools.externalexports", { encounterId = snippet.encounterId, raidId = snippet.raidId, snippetKey = key }, index == 1 and "selected" or "muted"))
            end
        end
    end
    if #rows == 1 then
        table.insert(rows, routeRow("No snippets built", "Click MRT, WeakAura, Assignments, or Raid Report to generate shareable text.", "tools.externalexports", encounter and { encounterId = encounter.id, raidId = raidId } or nil, "muted"))
    end
    limit = limit or 120
    while #rows > limit do table.remove(rows) end
    return rows
end

function Addon:RefreshReadinessInspectionQueue(raidQuery)
    local memory = ensureMemory(self)
    local roster = self.RecordRaidMemoryRoster and self:RecordRaidMemoryRoster("inspection queue") or {}
    memory.inspectionQueue.players = {}
    memory.inspectionQueue.order = {}
    memory.inspectionQueue.lastScanAt = now()
    local session = self.GetLastRaidMemorySession and self:GetLastRaidMemorySession() or nil
    local playerKeys = {}
    if session and session.playerOrder then
        for _, key in ipairs(session.playerOrder) do
            table.insert(playerKeys, key)
        end
    elseif #roster > 0 then
        for _, player in ipairs(roster) do
            table.insert(playerKeys, Utils.NormalizeKey(player.name or player.playerName or ""))
        end
    else
        for key in pairs(memory.players or {}) do
            table.insert(playerKeys, key)
        end
    end
    local queued = 0
    for _, key in ipairs(playerKeys) do
        local player = memory.players[key]
        local name = player and player.name or key
        if name and name ~= "" then
            local latest = player and player.latestGear or nil
            local age = latest and latest.capturedAt and (now() - latest.capturedAt) or nil
            local status = not latest and "missing" or (age and age > 86400 and "stale" or "fresh")
            local rowKey = Utils.NormalizeKey(name)
            memory.inspectionQueue.players[rowKey] = {
                playerName = name,
                status = status,
                capturedAt = latest and latest.capturedAt or nil,
                age = age,
                itemCount = latest and #(latest.items or {}) or 0,
            }
            table.insert(memory.inspectionQueue.order, rowKey)
            if status ~= "fresh" and self.QueueRaidMemoryGearScan then
                queued = queued + (self:QueueRaidMemoryGearScan(name, false) or 0)
            end
        end
    end
    self:RecordOfficerChangelog("Inspection queue refresh", tostring(#memory.inspectionQueue.order) .. " player(s), " .. tostring(queued) .. " queued inspect(s).", "tools.inspectqueue", nil, queued > 0 and "selected" or "expanded")
    return true, "Inspection queue refreshed: " .. tostring(#memory.inspectionQueue.order) .. " player(s), " .. tostring(queued) .. " queued inspect(s)."
end

function Addon:RequestReadinessInspection(playerName)
    if self.RequestRaidMemoryPlayerGearScan then
        return self:RequestRaidMemoryPlayerGearScan(playerName)
    end
    return false, "Gear scanner is not loaded."
end

function Addon:GetReadinessInspectionQueueRows(raidQuery, limit)
    local memory = ensureMemory(self)
    local rows = {
        routeRow("Readiness inspection queue", memory.inspectionQueue.lastScanAt and ("Last refresh " .. formatDate(memory.inspectionQueue.lastScanAt) .. ".") or "Not refreshed yet.", "tools.inspectqueue", selectedRaidId(self, raidQuery) and { raidId = selectedRaidId(self, raidQuery) } or nil, memory.inspectionQueue.lastScanAt and "selected" or "muted"),
    }
    for _, key in ipairs(memory.inspectionQueue.order or {}) do
        local item = memory.inspectionQueue.players[key]
        if item then
            local detail = item.status == "fresh" and ("Fresh gear snapshot / " .. tostring(item.itemCount or 0) .. " item(s).") or (item.status == "stale" and ("Stale gear snapshot from " .. formatDate(item.capturedAt) .. ".") or "No gear snapshot captured.")
            table.insert(rows, routeRow(shortName(item.playerName) .. " - " .. tostring(item.status), detail, "tools.gearaudit", { playerName = item.playerName }, item.status == "fresh" and "expanded" or "danger"))
        end
    end
    if #rows == 1 then
        table.insert(rows, routeRow("No inspection queue", "Click Refresh Queue in raid to capture roster and queue stale gear inspections.", "memory.players", nil, "muted"))
    end
    addRowsWithPrefix(rows, self.GetRaidReadinessRows and self:GetRaidReadinessRows(resolveEncounter(self)) or {}, "Readiness: ", 8)
    limit = limit or 120
    while #rows > limit do table.remove(rows) end
    return rows
end

local function mechanicSlotId(subject)
    return Utils.NormalizeKey(tostring(subject or "mechanic"))
end

function Addon:SetMechanicOwner(encounterOrId, mechanicId, playerName, backupName, note)
    local encounter = resolveEncounter(self, encounterOrId)
    mechanicId = mechanicSlotId(mechanicId)
    playerName = Utils.Trim(playerName or "")
    if not encounter or mechanicId == "" or playerName == "" then
        return false, "Usage: /coach owner <boss> <mechanic> <player> <backup> <note>"
    end
    local memory = ensureMemory(self)
    local matrix = memory.mechanicOwnership.matrices[encounter.id] or { encounterId = encounter.id, slots = {}, updatedAt = nil }
    memory.mechanicOwnership.matrices[encounter.id] = matrix
    matrix.slots[mechanicId] = {
        mechanicId = mechanicId,
        playerName = playerName,
        backupName = Utils.Trim(backupName or ""),
        note = Utils.Trim(note or ""),
        updatedAt = now(),
    }
    matrix.updatedAt = now()
    self:RecordOfficerChangelog("Mechanic owner", encounter.name .. " / " .. mechanicId .. " -> " .. shortName(playerName), "tools.ownershipmatrix", { encounterId = encounter.id }, "expanded")
    return true, "Mechanic owner saved for " .. encounter.name .. "."
end

function Addon:GetMechanicOwnershipMatrixRows(encounterOrId, limit)
    local encounter = resolveEncounter(self, encounterOrId)
    if not encounter then
        return { routeRow("No boss selected", "Choose a boss to build mechanic ownership.", "raids.home", nil, "muted") }
    end
    local memory = ensureMemory(self)
    local matrix = memory.mechanicOwnership.matrices[encounter.id] or { slots = {} }
    local rows = {
        routeRow("Mechanic ownership: " .. encounter.name, "Assign one owner and one backup per dangerous mechanic, actor, or phase.", "tools.ownershipmatrix", { encounterId = encounter.id }, "selected"),
    }
    local function addSlot(prefix, id, label, detail, routeId, state)
        local slotId = mechanicSlotId(id)
        local slot = matrix.slots and matrix.slots[slotId] or nil
        local assignment = slot and ("Owner " .. shortName(slot.playerName) .. (slot.backupName ~= "" and (" / backup " .. shortName(slot.backupName)) or "") .. (slot.note ~= "" and (" / " .. slot.note) or "")) or tostring(detail or "Unassigned.")
        table.insert(rows, routeRow(prefix .. tostring(label), assignment, routeId or "tools.ownershipmatrix", { encounterId = encounter.id, mechanicId = slotId }, slot and "expanded" or (state or "danger")))
    end
    for _, stage in ipairs(encounter.stages or {}) do
        addSlot("Phase: ", "stage_" .. tostring(stage.id or stage.name), stage.name or stage.id, stage.summary or "Assign phase caller.", "boss.guide", "selected")
    end
    for _, actor in ipairs(encounter.actors or {}) do
        addSlot("Actor: ", "actor_" .. tostring(actor.id or actor.name), actor.name or actor.id, actor.summary or actor.tactic or "Assign tank/interrupt/focus owner.", "tools.assignv2", "selected")
    end
    local abilities = self.Utils.CopyTable(encounter.abilities or {})
    table.sort(abilities, function(left, right) return self:GetAlertPriority(left.priority) > self:GetAlertPriority(right.priority) end)
    for _, ability in ipairs(abilities) do
        if ability.assignmentType or self:GetAlertPriority(ability.priority) >= 65 then
            addSlot("Mechanic: ", "ability_" .. tostring(ability.id or ability.name), ability.name or ability.id, ability.normalText or ability.newPlayerText or ability.impact or "Assign mechanic owner.", "boss.guide", "danger")
        end
    end
    addRowsWithPrefix(rows, self.GetAssignmentAcknowledgementRows and self:GetAssignmentAcknowledgementRows(encounter, 10) or {}, "Ack: ", 10)
    limit = limit or 160
    while #rows > limit do table.remove(rows) end
    return rows
end

function Addon:RefreshBossFarmAutomation(raidQuery)
    local raidId = selectedRaidId(self, raidQuery)
    local memory = ensureMemory(self)
    memory.farmAutomation.suggestions = {}
    memory.farmAutomation.order = {}
    memory.farmAutomation.lastRunAt = now()
    local count = 0
    for _, encounter in ipairs(raidId and self:GetBossesForRaid(raidId) or {}) do
        local kills, wipes, attempts = bossProgressCounts(self, encounter)
        local status, note, state = "progression", "No repeated kill evidence yet.", "selected"
        if attempts == 0 then
            status, note, state = "progression", "No local pulls recorded. Keep progression until evidence exists.", "muted"
        elseif kills >= 3 and wipes == 0 then
            status, note, state = "farm", tostring(kills) .. " clean kill(s), no recorded wipes.", "expanded"
        elseif kills > 0 and wipes > 0 then
            status, note, state = "unstable", tostring(kills) .. " kill(s) with " .. tostring(wipes) .. " wipe(s). Keep key assignments visible.", "danger"
        elseif wipes > 0 then
            status, note, state = "progression", tostring(wipes) .. " wipe(s), no kill evidence.", "danger"
        end
        local key = tostring(encounter.id)
        memory.farmAutomation.suggestions[key] = {
            key = key,
            encounterId = encounter.id,
            raidId = encounter.raidId,
            encounterName = encounter.name,
            status = status,
            note = note,
            state = state,
            kills = kills,
            wipes = wipes,
            attempts = attempts,
            suggestedAt = memory.farmAutomation.lastRunAt,
        }
        table.insert(memory.farmAutomation.order, key)
        count = count + 1
    end
    self:RecordOfficerChangelog("Farm automation", tostring(count) .. " boss status suggestion(s).", "tools.farmautomation", raidId and { raidId = raidId } or nil, "selected")
    return true, "Farm automation refreshed: " .. tostring(count) .. " suggestion(s)."
end

function Addon:ApplyBossFarmAutomationSuggestion(encounterOrId)
    local encounter = resolveEncounter(self, encounterOrId)
    if not encounter then
        return false, "Choose a boss."
    end
    local memory = ensureMemory(self)
    local suggestion = memory.farmAutomation.suggestions[tostring(encounter.id)]
    if not suggestion then
        return false, "No farm automation suggestion for this boss."
    end
    return self:SetBossFarmStatus(encounter, suggestion.status, suggestion.note)
end

function Addon:GetBossFarmAutomationRows(raidQuery, limit)
    local raidId = selectedRaidId(self, raidQuery)
    local memory = ensureMemory(self)
    local rows = {
        routeRow("Boss farm automation", memory.farmAutomation.lastRunAt and ("Last run " .. formatDate(memory.farmAutomation.lastRunAt) .. ".") or "Not run yet.", "tools.farmautomation", raidId and { raidId = raidId } or nil, memory.farmAutomation.lastRunAt and "selected" or "muted"),
    }
    for _, key in ipairs(memory.farmAutomation.order or {}) do
        local suggestion = memory.farmAutomation.suggestions[key]
        if suggestion and (not raidId or suggestion.raidId == raidId) then
            table.insert(rows, routeRow(tostring(suggestion.encounterName) .. " -> " .. tostring(suggestion.status), "Kills " .. tostring(suggestion.kills or 0) .. " / wipes " .. tostring(suggestion.wipes or 0) .. " / attempts " .. tostring(suggestion.attempts or 0) .. " / " .. tostring(suggestion.note or ""), "tools.farmstatus", { encounterId = suggestion.encounterId, raidId = suggestion.raidId }, suggestion.state or "selected"))
        end
    end
    if #rows == 1 then
        table.insert(rows, routeRow("No farm automation rows", "Click Refresh after recording several pulls/kills.", "tools.bossprogress", raidId and { raidId = raidId } or nil, "muted"))
    end
    addRowsWithPrefix(rows, self.GetBossFarmDriftRows and self:GetBossFarmDriftRows(raidId, 8) or {}, "Drift: ", 8)
    limit = limit or 120
    while #rows > limit do table.remove(rows) end
    return rows
end

local function playerSessionDeaths(addon, playerName, session)
    local target = shortName(playerName)
    local deaths, avoidable = 0, 0
    local startedAt = session and session.startedAt or nil
    local endedAt = session and (session.endedAt or session.lastSeenAt or now()) or nil
    for _, pull in ipairs((addon.charDB and addon.charDB.pullHistory) or {}) do
        local timestamp = pull.endedAt or pull.timestamp or pull.startedAt
        if (not startedAt or not timestamp or timestamp >= startedAt) and (not endedAt or not timestamp or timestamp <= endedAt) then
            for _, death in ipairs(pull.deaths or {}) do
                if shortName(death.name) == target then
                    deaths = deaths + 1
                end
            end
            for _, data in pairs(pull.damageByAbility or {}) do
                for name, count in pairs(data.players or {}) do
                    if shortName(name) == target then
                        avoidable = avoidable + (tonumber(count) or 0)
                    end
                end
            end
        end
    end
    return deaths, avoidable
end

function Addon:BuildPostRaidImprovementPack(sessionId)
    local session = latestStoredSession(self, sessionId)
    if not session then
        return false, "No recorded raid session."
    end
    local memory = ensureMemory(self)
    local rows = {
        routeRow("Post-raid improvement pack", sessionDisplayName(session), "memory.session", { sessionId = session.id }, "selected"),
    }
    local noLoot = {}
    for _, player in ipairs(self.GetRaidMemorySessionNoLootPlayers and self:GetRaidMemorySessionNoLootPlayers(session, 80) or {}) do
        local key = Utils.NormalizeKey(player.name or player.displayName or "")
        noLoot[key] = true
        if player.name then
            noLoot[tostring(player.name)] = true
        end
    end
    for _, key in ipairs(session.playerOrder or {}) do
        local player = memory.players[key]
        if player then
            local profile = self.GetRaidMemoryPlayerProfile and self:GetRaidMemoryPlayerProfile(player.name) or nil
            local deaths, avoidable = playerSessionDeaths(self, player.name, session)
            local latestGear = profile and profile.latestGear
            local gearText = latestGear and ("gear " .. tostring(#(latestGear.items or {})) .. " item(s), " .. formatDate(latestGear.capturedAt)) or "no gear snapshot"
            local missedLoot = noLoot[key] or noLoot[Utils.NormalizeKey(player.name or "")]
            local state = (deaths >= 2 or avoidable >= 5 or missedLoot) and "danger" or "expanded"
            table.insert(rows, routeRow(shortName(player.name), "Loot " .. tostring(player.lootCount or 0) .. " / rolls " .. tostring(player.rollCount or 0) .. " / deaths " .. tostring(deaths) .. " / avoidable " .. tostring(avoidable) .. " / " .. gearText .. (missedLoot and " / no loot this raid" or ""), "memory.player", { playerName = player.name }, state))
        end
    end
    addRowsWithPrefix(rows, self.GetRaidReviewInboxRows and self:GetRaidReviewInboxRows(session.id, 12) or {}, "Inbox: ", 12)
    addRowsWithPrefix(rows, self.GetWonItemAdoptionRows and self:GetWonItemAdoptionRows(nil, 12) or {}, "Adoption: ", 12)
    local key = tostring(session.id or recordKey("pack"))
    memory.improvementPacks.packs[key] = {
        key = key,
        sessionId = session.id,
        builtAt = now(),
        rows = rows,
    }
    removeListValue(memory.improvementPacks.order, key)
    table.insert(memory.improvementPacks.order, 1, key)
    capOrderedMap(memory.improvementPacks.packs, memory.improvementPacks.order, 20)
    self:RecordOfficerChangelog("Post-raid improvement pack", tostring(#rows) .. " row(s) for " .. sessionDisplayName(session) .. ".", "tools.improvementpack", { sessionId = session.id }, "selected")
    return true, "Post-raid improvement pack built: " .. tostring(#rows) .. " row(s)."
end

function Addon:GetPostRaidImprovementPackRows(sessionId, limit)
    local memory = ensureMemory(self)
    local session = latestStoredSession(self, sessionId)
    local rows = {
        routeRow("Post-raid improvement pack", session and sessionDisplayName(session) or "No recorded raid selected.", "tools.improvementpack", session and { sessionId = session.id } or nil, session and "selected" or "muted"),
    }
    local pack = session and memory.improvementPacks.packs[tostring(session.id)] or nil
    if pack then
        addRowsWithPrefix(rows, pack.rows or {}, "", 120)
    else
        table.insert(rows, routeRow("No pack built", "Click Build Pack after the raid to generate per-player follow-ups.", "tools.reviewinbox", session and { sessionId = session.id } or nil, "muted"))
    end
    limit = limit or 140
    while #rows > limit do table.remove(rows) end
    return rows
end

local function expectedMechanicSlots(addon, encounter)
    local slots = {}
    if not encounter then
        return slots
    end
    for _, stage in ipairs(encounter.stages or {}) do
        table.insert(slots, {
            id = "stage_" .. tostring(stage.id or stage.name),
            label = "Phase: " .. tostring(stage.name or stage.id),
            detail = stage.summary or "Assign a phase caller and recovery owner.",
            state = "selected",
        })
    end
    for _, actor in ipairs(encounter.actors or {}) do
        table.insert(slots, {
            id = "actor_" .. tostring(actor.id or actor.name),
            label = "Actor: " .. tostring(actor.name or actor.id),
            detail = actor.summary or actor.tactic or "Assign tank, interrupt, focus, or caller ownership.",
            state = "selected",
        })
    end
    for _, ability in ipairs(encounter.abilities or {}) do
        if ability.assignmentType or addon:GetAlertPriority(ability.priority) >= 65 then
            table.insert(slots, {
                id = "ability_" .. tostring(ability.id or ability.name),
                label = "Mechanic: " .. tostring(ability.name or ability.id),
                detail = ability.normalText or ability.newPlayerText or ability.impact or "Assign a mechanic owner.",
                state = addon:GetAlertPriority(ability.priority) >= 85 and "danger" or "selected",
                ability = ability,
            })
        end
    end
    return slots
end

local function storedMechanicSlot(addon, encounter, slotId)
    local memory = ensureMemory(addon)
    slotId = mechanicSlotId(slotId)
    local matrix = encounter and memory.mechanicOwnership.matrices[encounter.id] or nil
    local matrixSlot = matrix and matrix.slots and matrix.slots[slotId] or nil
    if matrixSlot and matrixSlot.playerName and matrixSlot.playerName ~= "" then
        return {
            slotId = slotId,
            playerName = matrixSlot.playerName,
            backupName = matrixSlot.backupName,
            note = matrixSlot.note,
            source = "ownership matrix",
        }
    end
    local board = encounter and memory.assignmentWhiteboard.boards[encounter.id] or nil
    local boardSlot = board and board.slots and board.slots[slotId] or nil
    if boardSlot and boardSlot.playerName and boardSlot.playerName ~= "" then
        return {
            slotId = slotId,
            playerName = boardSlot.playerName,
            backupName = "",
            note = boardSlot.note,
            source = "whiteboard",
        }
    end
    return nil
end

local function assignmentAckStatus(addon, encounter, playerName)
    if not encounter or not playerName or playerName == "" then
        return nil
    end
    local memory = ensureMemory(addon)
    local key = assignmentAckKey(encounter.id, playerName)
    return memory.assignmentAcknowledgements.acks[key]
end

local function buildAssignmentConflictResult(addon, encounter)
    local result = {
        encounterId = encounter and encounter.id,
        raidId = encounter and encounter.raidId,
        encounterName = encounter and encounter.name or "No boss",
        checkedAt = now(),
        rows = {},
        conflicts = 0,
        reviews = 0,
        assigned = 0,
        total = 0,
    }
    if not encounter then
        table.insert(result.rows, routeRow("No boss selected", "Choose a boss or raid to detect assignment conflicts.", "raids.home", nil, "muted"))
        return result
    end

    local ownerLoad = {}
    for _, expected in ipairs(expectedMechanicSlots(addon, encounter)) do
        result.total = result.total + 1
        local slot = storedMechanicSlot(addon, encounter, expected.id)
        if not slot then
            result.conflicts = result.conflicts + 1
            table.insert(result.rows, routeRow("Missing owner: " .. tostring(expected.label), tostring(expected.detail or "Assign an owner before pull."), "tools.ownershipmatrix", { encounterId = encounter.id, mechanicId = mechanicSlotId(expected.id) }, expected.state == "danger" and "danger" or "selected"))
        else
            result.assigned = result.assigned + 1
            local owner = shortName(slot.playerName)
            ownerLoad[owner] = ownerLoad[owner] or {}
            table.insert(ownerLoad[owner], expected.label)
            if slot.backupName and slot.backupName ~= "" and shortName(slot.backupName) == owner then
                result.conflicts = result.conflicts + 1
                table.insert(result.rows, routeRow("Owner equals backup: " .. tostring(expected.label), owner .. " is both owner and backup. Use a second player for recovery.", "tools.ownershipmatrix", { encounterId = encounter.id, mechanicId = slot.slotId }, "danger"))
            end
            local ack = assignmentAckStatus(addon, encounter, slot.playerName)
            if ack and ack.status == "declined" then
                result.conflicts = result.conflicts + 1
                table.insert(result.rows, routeRow("Declined owner: " .. owner, tostring(expected.label) .. " / " .. tostring(ack.note or "declined acknowledgement"), "tools.assignmentack", { encounterId = encounter.id, playerName = slot.playerName }, "danger"))
            elseif not ack or ack.status == "pending" then
                result.reviews = result.reviews + 1
                table.insert(result.rows, routeRow("Unconfirmed owner: " .. owner, tostring(expected.label) .. " / saved in " .. tostring(slot.source) .. " but not accepted yet.", "tools.assignmentack", { encounterId = encounter.id, playerName = slot.playerName }, "selected"))
            end
        end
    end

    for owner, labels in pairs(ownerLoad) do
        if #labels >= 4 then
            result.conflicts = result.conflicts + 1
            table.insert(result.rows, routeRow("Overloaded owner: " .. owner, tostring(#labels) .. " mechanics: " .. table.concat(labels, ", "), "tools.ownershipmatrix", { encounterId = encounter.id }, "danger"))
        elseif #labels == 3 then
            result.reviews = result.reviews + 1
            table.insert(result.rows, routeRow("Heavy owner load: " .. owner, "3 assigned mechanics: " .. table.concat(labels, ", "), "tools.ownershipmatrix", { encounterId = encounter.id }, "selected"))
        end
    end

    if #result.rows == 0 then
        table.insert(result.rows, routeRow("No assignment conflicts", tostring(result.assigned) .. "/" .. tostring(result.total) .. " mechanic slot(s) assigned with no obvious owner conflict.", "tools.ownershipmatrix", { encounterId = encounter.id }, "expanded"))
    end
    return result
end

function Addon:RunAssignmentConflictDetector(raidQuery, encounterOrId)
    local bosses, raidId = selectedBosses(self, raidQuery, encounterOrId)
    local memory = ensureMemory(self)
    local conflictCount, reviewCount = 0, 0
    memory.assignmentConflicts.lastRunAt = now()
    for _, boss in ipairs(bosses or {}) do
        local result = buildAssignmentConflictResult(self, boss)
        local key = tostring(boss.id)
        memory.assignmentConflicts.results[key] = result
        removeListValue(memory.assignmentConflicts.order, key)
        table.insert(memory.assignmentConflicts.order, 1, key)
        conflictCount = conflictCount + (result.conflicts or 0)
        reviewCount = reviewCount + (result.reviews or 0)
    end
    capOrderedMap(memory.assignmentConflicts.results, memory.assignmentConflicts.order, 120)
    self:RecordOfficerChangelog("Assignment conflict detector", tostring(#(bosses or {})) .. " boss(es), " .. tostring(conflictCount) .. " conflict(s), " .. tostring(reviewCount) .. " review(s).", "tools.assignmentconflicts", raidId and { raidId = raidId } or nil, conflictCount > 0 and "danger" or (reviewCount > 0 and "selected" or "expanded"))
    return true, "Assignment conflicts checked: " .. tostring(conflictCount) .. " conflict(s), " .. tostring(reviewCount) .. " review(s)."
end

function Addon:GetAssignmentConflictRows(raidQuery, encounterOrId, limit)
    local bosses, raidId = selectedBosses(self, raidQuery, encounterOrId)
    local memory = ensureMemory(self)
    local allowed = {}
    for _, boss in ipairs(bosses or {}) do
        allowed[boss.id] = boss
    end
    local rows = {
        routeRow("Assignment conflict detector", memory.assignmentConflicts.lastRunAt and ("Last run " .. formatDate(memory.assignmentConflicts.lastRunAt) .. ".") or "Checks missing owners, overloads, duplicate backups, and acknowledgement risk.", "tools.assignmentconflicts", raidId and { raidId = raidId } or nil, "selected"),
    }
    local seen = {}
    local function addResult(result)
        if not result or not allowed[result.encounterId] then
            return
        end
        seen[result.encounterId] = true
        local state = (result.conflicts or 0) > 0 and "danger" or ((result.reviews or 0) > 0 and "selected" or "expanded")
        table.insert(rows, routeRow(tostring(result.encounterName), tostring(result.assigned or 0) .. "/" .. tostring(result.total or 0) .. " assigned / " .. tostring(result.conflicts or 0) .. " conflict(s) / " .. tostring(result.reviews or 0) .. " review(s).", "tools.assignmentconflicts", { encounterId = result.encounterId, raidId = result.raidId }, state))
        addRowsWithPrefix(rows, result.rows or {}, "", 18)
    end
    for _, key in ipairs(memory.assignmentConflicts.order or {}) do
        addResult(memory.assignmentConflicts.results[key])
    end
    for _, boss in ipairs(bosses or {}) do
        if not seen[boss.id] then
            addResult(buildAssignmentConflictResult(self, boss))
        end
    end
    if #rows == 1 then
        table.insert(rows, routeRow("No boss scope", "Choose a raid or boss, then run the detector.", "raids.home", nil, "muted"))
    end
    limit = limit or 180
    while #rows > limit do table.remove(rows) end
    return rows
end

local function pullAbilityData(pull, ability)
    if not pull or not ability then
        return nil
    end
    local ids = {}
    if ability.id then ids[tostring(ability.id)] = true end
    if ability.spellId then ids[tostring(ability.spellId)] = true end
    for _, spellId in ipairs(ability.spellIds or {}) do
        ids[tostring(spellId)] = true
    end
    local abilityName = normalizeSearch(ability.name)
    for abilityId, data in pairs(pull.damageByAbility or {}) do
        if ids[tostring(abilityId)] or (abilityName ~= "" and normalizeSearch(data and data.name or "") == abilityName) then
            return data, abilityId
        end
    end
    return nil
end

local function pullAvoidableCount(pull)
    local count = 0
    for _, data in pairs((pull and pull.avoidable) or {}) do
        count = count + (tonumber(data.count) or 0)
    end
    return count
end

local function pullDamageTotal(pull)
    local total = 0
    for _, data in pairs((pull and pull.damageByAbility) or {}) do
        total = total + (tonumber(data.amount) or 0)
    end
    return total
end

local function playerListText(players, limit)
    local names = {}
    for playerName, count in pairs(players or {}) do
        table.insert(names, shortName(playerName) .. " x" .. tostring(count or 0))
    end
    table.sort(names)
    limit = limit or 5
    while #names > limit do table.remove(names) end
    return #names > 0 and table.concat(names, ", ") or "no player breakdown"
end

local function pullLabel(addon, pull)
    local encounter = pull and pull.encounterId and addon:GetEncounter(pull.encounterId) or nil
    return tostring(encounter and encounter.name or (pull and pull.encounterName) or "Unknown pull") .. " " .. formatDate(pull and (pull.endedAt or pull.startedAt))
end

local function buildPullRealityComparison(addon, encounter)
    local comparison = {
        encounterId = encounter and encounter.id,
        raidId = encounter and encounter.raidId,
        encounterName = encounter and encounter.name or "No boss",
        builtAt = now(),
        rows = {},
    }
    if not encounter then
        table.insert(comparison.rows, routeRow("No boss selected", "Choose a boss to compare guide timing against recorded pull reality.", "raids.home", nil, "muted"))
        return comparison
    end
    local latest = lastPullFor(addon, encounter)
    table.insert(comparison.rows, routeRow("Ideal vs real pull: " .. encounter.name, latest and ("Latest pull " .. formatDuration(latest.duration) .. " / deaths " .. tostring(#(latest.deaths or {})) .. " / avoidable " .. tostring(pullAvoidableCount(latest)) .. ".") or "No local pull history yet.", "tools.pullreality", { encounterId = encounter.id }, latest and "selected" or "muted"))
    if latest then
        table.insert(comparison.rows, routeRow("Latest outcome", latest.success and "Kill" or "Wipe", "tools.pullautopsy", { encounterId = encounter.id }, latest.success and "expanded" or "danger"))
        table.insert(comparison.rows, routeRow("Recorded damage total", formatLargeNumber(pullDamageTotal(latest)) .. " unmitigated/tracked damage across mapped mechanics.", "tools.guidereality", { encounterId = encounter.id }, pullDamageTotal(latest) > 0 and "selected" or "muted"))
    end
    local abilities = addon.Utils.CopyTable(encounter.abilities or {})
    table.sort(abilities, function(left, right)
        return addon:GetAlertPriority(left.priority) > addon:GetAlertPriority(right.priority)
    end)
    for _, ability in ipairs(abilities) do
        if addon:GetAlertPriority(ability.priority) >= 45 or hasAbilityTiming(ability) then
            local actual = latest and pullAbilityData(latest, ability) or nil
            local observedCount, observedAmount, observedPulls = countPullObservedAbility(addon, encounter, ability)
            local timing = addon.FormatSpellTiming and addon:FormatSpellTiming(encounter, ability) or tostring(ability.timing or ability.cooldown or ability.frequency or ability.interval or "timing unknown")
            local damageText = addon.GetSpellDamageText and addon:GetSpellDamageText(ability) or tostring(ability.damage or ability.effect or "damage unknown")
            local state = actual and "expanded" or ((observedCount > 0 or hasAbilityTiming(ability)) and "selected" or "muted")
            if latest and hasAbilityTiming(ability) and not actual and addon:GetAlertPriority(ability.priority) >= 75 then
                state = "danger"
            end
            table.insert(comparison.rows, routeRow(tostring(ability.name or ability.id), "Guide " .. tostring(timing) .. " / impact " .. tostring(damageText) .. " / latest " .. tostring(actual and ((actual.count or 0) .. " hit(s), " .. formatLargeNumber(actual.amount or 0)) or "not seen") .. " / lifetime " .. tostring(observedCount) .. " event(s), " .. formatLargeNumber(observedAmount) .. ", " .. tostring(observedPulls) .. " pull(s).", "boss.guide", { encounterId = encounter.id, section = "mechanics", abilityId = ability.id }, state))
        end
    end
    return comparison
end

function Addon:BuildIdealPullRealityComparison(encounterOrId)
    local encounter = resolveEncounter(self, encounterOrId)
    if not encounter then
        return false, "Choose a boss."
    end
    local memory = ensureMemory(self)
    local comparison = buildPullRealityComparison(self, encounter)
    local key = tostring(encounter.id)
    memory.pullRealityComparisons.comparisons[key] = comparison
    removeListValue(memory.pullRealityComparisons.order, key)
    table.insert(memory.pullRealityComparisons.order, 1, key)
    capOrderedMap(memory.pullRealityComparisons.comparisons, memory.pullRealityComparisons.order, 80)
    self:RecordOfficerChangelog("Ideal vs real pull", encounter.name .. " / " .. tostring(#(comparison.rows or {})) .. " row(s).", "tools.pullreality", { encounterId = encounter.id }, "selected")
    return true, "Ideal vs real pull comparison built for " .. encounter.name .. "."
end

function Addon:GetIdealPullRealityRows(encounterOrId, limit)
    local encounter = resolveEncounter(self, encounterOrId)
    if not encounter then
        return { routeRow("No boss selected", "Choose a boss to compare ideal guide calls to recorded pull reality.", "raids.home", nil, "muted") }
    end
    local memory = ensureMemory(self)
    local comparison = memory.pullRealityComparisons.comparisons[tostring(encounter.id)] or buildPullRealityComparison(self, encounter)
    local rows = {}
    addRowsWithPrefix(rows, comparison.rows or {}, "", limit or 160)
    limit = limit or 160
    while #rows > limit do table.remove(rows) end
    return rows
end

local function pullReplayScore(pull)
    return (tonumber(pull and pull.duration) or 9999) + #(pull and pull.deaths or {}) * 20 + pullAvoidableCount(pull) * 8 + (tonumber(pull and pull.missedSurvival) or 0) * 12
end

local function sortedPullDamageRows(pull)
    local rows = {}
    for abilityId, data in pairs((pull and pull.damageByAbility) or {}) do
        table.insert(rows, {
            abilityId = abilityId,
            name = data.name or abilityId,
            count = tonumber(data.count) or 0,
            amount = tonumber(data.amount) or 0,
            players = data.players,
        })
    end
    table.sort(rows, function(left, right)
        if left.amount == right.amount then
            return left.count > right.count
        end
        return left.amount > right.amount
    end)
    return rows
end

local function buildBestKillReplay(addon, encounter)
    local replay = {
        encounterId = encounter and encounter.id,
        raidId = encounter and encounter.raidId,
        encounterName = encounter and encounter.name or "No boss",
        builtAt = now(),
        rows = {},
    }
    if not encounter then
        table.insert(replay.rows, routeRow("No boss selected", "Choose a boss to find the cleanest local kill replay.", "raids.home", nil, "muted"))
        return replay
    end
    local best, bestScore, kills = nil, nil, 0
    for _, pull in ipairs((addon.charDB and addon.charDB.pullHistory) or {}) do
        if pull and pull.encounterId == encounter.id and pull.success == true then
            kills = kills + 1
            local score = pullReplayScore(pull)
            if not best or score < bestScore then
                best, bestScore = pull, score
            end
        end
    end
    if not best then
        table.insert(replay.rows, routeRow("No kill replay for " .. encounter.name, "Record at least one successful pull, then build the best-kill replay.", "tools.pullreplay", { encounterId = encounter.id }, "muted"))
        return replay
    end
    replay.bestScore = bestScore
    table.insert(replay.rows, routeRow("Best kill replay: " .. encounter.name, tostring(kills) .. " kill(s) checked / " .. formatDuration(best.duration) .. " / deaths " .. tostring(#(best.deaths or {})) .. " / avoidable " .. tostring(pullAvoidableCount(best)) .. " / tracked damage " .. formatLargeNumber(pullDamageTotal(best)) .. ".", "tools.bestkill", { encounterId = encounter.id }, "expanded"))
    local latest = lastPullFor(addon, encounter)
    if latest and latest ~= best then
        local durationDelta = (tonumber(latest.duration) or 0) - (tonumber(best.duration) or 0)
        table.insert(replay.rows, routeRow("Latest vs best", tostring(latest.success and "Kill" or "Wipe") .. " / duration delta " .. formatDuration(durationDelta) .. " / latest deaths " .. tostring(#(latest.deaths or {})) .. " vs best " .. tostring(#(best.deaths or {})) .. " / latest avoidable " .. tostring(pullAvoidableCount(latest)) .. " vs best " .. tostring(pullAvoidableCount(best)) .. ".", "tools.pullreality", { encounterId = encounter.id }, (not latest.success or #(latest.deaths or {}) > #(best.deaths or {}) or pullAvoidableCount(latest) > pullAvoidableCount(best)) and "danger" or "selected"))
    end
    for index, row in ipairs(sortedPullDamageRows(best)) do
        if index > 8 then break end
        table.insert(replay.rows, routeRow("Best kill mechanic: " .. tostring(row.name), tostring(row.count) .. " event(s), " .. formatLargeNumber(row.amount) .. " damage / " .. playerListText(row.players, 4), "boss.guide", { encounterId = encounter.id, section = "mechanics", abilityId = row.abilityId }, index <= 3 and "selected" or "expanded"))
    end
    return replay
end

function Addon:BuildBestKillReplay(encounterOrId)
    local encounter = resolveEncounter(self, encounterOrId)
    if not encounter then
        return false, "Choose a boss."
    end
    local memory = ensureMemory(self)
    local replay = buildBestKillReplay(self, encounter)
    local key = tostring(encounter.id)
    memory.bestKillReplays.replays[key] = replay
    removeListValue(memory.bestKillReplays.order, key)
    table.insert(memory.bestKillReplays.order, 1, key)
    capOrderedMap(memory.bestKillReplays.replays, memory.bestKillReplays.order, 80)
    self:RecordOfficerChangelog("Best kill replay", encounter.name .. " / " .. tostring(#(replay.rows or {})) .. " row(s).", "tools.bestkill", { encounterId = encounter.id }, replay.bestScore and "expanded" or "muted")
    return true, "Best kill replay built for " .. encounter.name .. "."
end

function Addon:GetBestKillReplayRows(encounterOrId, limit)
    local encounter = resolveEncounter(self, encounterOrId)
    if not encounter then
        return { routeRow("No boss selected", "Choose a boss to find the cleanest local kill.", "raids.home", nil, "muted") }
    end
    local memory = ensureMemory(self)
    local replay = memory.bestKillReplays.replays[tostring(encounter.id)] or buildBestKillReplay(self, encounter)
    local rows = {}
    addRowsWithPrefix(rows, replay.rows or {}, "", limit or 120)
    limit = limit or 120
    while #rows > limit do table.remove(rows) end
    return rows
end

function Addon:GetConsumableBuffTruthRows(encounterOrId, limit)
    local encounter = resolveEncounter(self, encounterOrId)
    local rows = {
        routeRow("Consumable and buff truth", encounter and ("Boss-specific prep for " .. encounter.name .. ".") or "Select a boss or run a buff scan.", "tools.bufftruth", encounter and { encounterId = encounter.id } or nil, encounter and "selected" or "muted"),
    }
    if encounter and self.GetEncounterConsumableStatuses then
        local ready, total = 0, 0
        for _, status in ipairs(self:GetEncounterConsumableStatuses(encounter)) do
            total = total + 1
            local state = "danger"
            local detail = "Missing from bags or not visible to the addon."
            if status.manual then
                state = "selected"
                detail = "Manual check required."
            elseif status.ready then
                ready = ready + 1
                state = "expanded"
                detail = "Ready now."
            elseif status.count and status.count > 0 then
                state = "selected"
                detail = "In bags, cooldown " .. tostring(math.floor(status.cooldownRemaining or 0)) .. "s."
            end
            table.insert(rows, routeRow(tostring(status.label or "Consumable"), detail, "tools.prepull", { encounterId = encounter.id }, state))
        end
        if total == 0 then
            table.insert(rows, routeRow("No boss-specific consumables", "Use the general buff snapshot and personal prep checks for this fight.", "tools.personalprep", nil, "muted"))
        else
            table.insert(rows, 2, routeRow("Consumable coverage", tostring(ready) .. "/" .. tostring(total) .. " ready for this boss.", "tools.prepull", { encounterId = encounter.id }, ready == total and "expanded" or "danger"))
        end
    end
    addRowsWithPrefix(rows, self.GetBuffComplianceRows and self:GetBuffComplianceRows(24) or {}, "Buff: ", 24)
    addRowsWithPrefix(rows, self.GetRaidReadinessRows and self:GetRaidReadinessRows(encounter) or {}, "Readiness: ", 8)
    limit = limit or 120
    while #rows > limit do table.remove(rows) end
    return rows
end

local function buildMechanicFailureOwnership(addon, encounter)
    local result = {
        encounterId = encounter and encounter.id,
        raidId = encounter and encounter.raidId,
        encounterName = encounter and encounter.name or "No boss",
        builtAt = now(),
        rows = {},
    }
    if not encounter then
        table.insert(result.rows, routeRow("No boss selected", "Choose a boss to connect failures to owners.", "raids.home", nil, "muted"))
        return result
    end
    local failed
    for index = #((addon.charDB and addon.charDB.pullHistory) or {}), 1, -1 do
        local pull = addon.charDB.pullHistory[index]
        if pull and pull.encounterId == encounter.id and pull.success ~= true then
            failed = pull
            break
        end
    end
    if not failed then
        table.insert(result.rows, routeRow("No failed pull recorded", "Record a wipe to map mechanic failures back to owners and backups.", "tools.pullreplay", { encounterId = encounter.id }, "muted"))
        return result
    end
    table.insert(result.rows, routeRow("Mechanic failure ownership: " .. encounter.name, pullLabel(addon, failed) .. " / deaths " .. tostring(#(failed.deaths or {})) .. " / avoidable " .. tostring(pullAvoidableCount(failed)) .. ".", "tools.failureowners", { encounterId = encounter.id }, "danger"))
    local avoidableRows = {}
    for abilityId, data in pairs(failed.avoidable or {}) do
        table.insert(avoidableRows, { abilityId = abilityId, data = data, count = tonumber(data.count) or 0 })
    end
    table.sort(avoidableRows, function(left, right) return left.count > right.count end)
    for _, item in ipairs(avoidableRows) do
        local ability = addon.FindAbilityByAlias and addon:FindAbilityByAlias(encounter, item.abilityId) or nil
        local owner, backup = currentOwnerForMechanic(addon, encounter, ability or { id = item.abilityId, name = item.data and item.data.name })
        table.insert(result.rows, routeRow(tostring(item.data and item.data.name or item.abilityId), tostring(item.count) .. " avoidable hit(s) / owner " .. tostring(owner or "unassigned") .. (backup and (" / backup " .. backup) or "") .. " / " .. playerListText(item.data and item.data.players, 6), owner and "tools.ownershipmatrix" or "tools.assignv2", { encounterId = encounter.id, mechanicId = mechanicSlotId("ability_" .. tostring(item.abilityId)) }, owner and "selected" or "danger"))
    end
    for index, death in ipairs(failed.deaths or {}) do
        if index > 8 then break end
        local abilityId = death.lastAlert and death.lastAlert.abilityId
        local ability = abilityId and addon.FindAbilityByAlias and addon:FindAbilityByAlias(encounter, abilityId) or nil
        local owner, backup = currentOwnerForMechanic(addon, encounter, ability or { id = abilityId, name = death.lastAlert and death.lastAlert.text })
        table.insert(result.rows, routeRow("Death: " .. shortName(death.name), tostring(death.lastAlert and death.lastAlert.text or "No linked alert") .. " / owner " .. tostring(owner or "unassigned") .. (backup and (" / backup " .. backup) or ""), "memory.player", { playerName = death.name }, owner and "selected" or "danger"))
    end
    if #result.rows == 1 then
        table.insert(result.rows, routeRow("No mapped failure rows", "The failed pull had no avoidable buckets or linked deaths yet.", "tools.recorder", nil, "muted"))
    end
    return result
end

function Addon:RefreshMechanicFailureOwnership(encounterOrId)
    local encounter = resolveEncounter(self, encounterOrId)
    if not encounter then
        return false, "Choose a boss."
    end
    local memory = ensureMemory(self)
    local result = buildMechanicFailureOwnership(self, encounter)
    local key = tostring(encounter.id)
    memory.mechanicFailures.rows[key] = result
    removeListValue(memory.mechanicFailures.order, key)
    table.insert(memory.mechanicFailures.order, 1, key)
    capOrderedMap(memory.mechanicFailures.rows, memory.mechanicFailures.order, 80)
    self:RecordOfficerChangelog("Mechanic failure ownership", encounter.name .. " / " .. tostring(#(result.rows or {})) .. " row(s).", "tools.failureowners", { encounterId = encounter.id }, "danger")
    return true, "Mechanic failure ownership refreshed for " .. encounter.name .. "."
end

function Addon:GetMechanicFailureOwnershipRows(encounterOrId, limit)
    local encounter = resolveEncounter(self, encounterOrId)
    if not encounter then
        return { routeRow("No boss selected", "Choose a boss to connect pull failures to owner assignments.", "raids.home", nil, "muted") }
    end
    local memory = ensureMemory(self)
    local result = memory.mechanicFailures.rows[tostring(encounter.id)] or buildMechanicFailureOwnership(self, encounter)
    local rows = {}
    addRowsWithPrefix(rows, result.rows or {}, "", limit or 120)
    limit = limit or 120
    while #rows > limit do table.remove(rows) end
    return rows
end

local function rowStateCounts(rows)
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

function Addon:EvaluatePullReadinessAutoGate(encounterOrId, raidQuery, silent)
    local encounter = resolveEncounter(self, encounterOrId)
    local raidId = (encounter and encounter.raidId) or selectedRaidId(self, raidQuery)
    local memory = ensureMemory(self)
    local evaluation = {
        key = tostring(encounter and encounter.id or raidId or "current"),
        encounterId = encounter and encounter.id or nil,
        raidId = raidId,
        encounterName = encounter and encounter.name or "No boss",
        checkedAt = now(),
        rows = {},
        danger = 0,
        review = 0,
    }
    if not encounter then
        table.insert(evaluation.rows, routeRow("NO BOSS", "Select or target a supported boss before the auto-gate can make a pull call.", "raids.home", nil, "danger"))
    else
        local sources = {
            { "Confidence", self.GetEncounterConfidenceGateRows and self:GetEncounterConfidenceGateRows(encounter, 20) or {} },
            { "Assignments", self.GetAssignmentConflictRows and self:GetAssignmentConflictRows(raidId, encounter, 20) or {} },
            { "Buffs", self.GetConsumableBuffTruthRows and self:GetConsumableBuffTruthRows(encounter, 20) or {} },
            { "Inspections", self.GetReadinessInspectionQueueRows and self:GetReadinessInspectionQueueRows(raidId, 12) or {} },
            { "Source Audit", self.GetBossDataSourceAuditRows and self:GetBossDataSourceAuditRows(raidId, encounter, 16) or {} },
        }
        for _, source in ipairs(sources) do
            local danger, selected = rowStateCounts(source[2])
            evaluation.danger = evaluation.danger + danger
            evaluation.review = evaluation.review + selected
            table.insert(evaluation.rows, routeRow(source[1], tostring(danger) .. " blocker(s), " .. tostring(selected) .. " review row(s).", "tools.pullgate", { encounterId = encounter.id, raidId = raidId }, danger > 0 and "danger" or (selected > 0 and "selected" or "expanded")))
            local added = 0
            for _, row in ipairs(source[2]) do
                if row.state == "danger" or row.state == "selected" then
                    table.insert(evaluation.rows, {
                        label = source[1] .. ": " .. tostring(row.label or "Review"),
                        detail = row.detail,
                        state = row.state,
                        routeId = row.routeId,
                        params = row.params,
                        itemId = row.itemId,
                        itemName = row.itemName,
                        itemLink = row.itemLink,
                        icon = row.icon,
                    })
                    added = added + 1
                    if added >= 4 then
                        break
                    end
                end
            end
        end
    end
    local verdict, state
    if not encounter then
        verdict, state = "NO BOSS", "danger"
    elseif evaluation.danger > 0 then
        verdict, state = "HOLD PULL", "danger"
    elseif evaluation.review >= 4 then
        verdict, state = "REVIEW BEFORE PULL", "selected"
    else
        verdict, state = "PULL READY", "expanded"
    end
    evaluation.verdict = verdict
    evaluation.state = state
    table.insert(evaluation.rows, 1, routeRow(verdict, tostring(evaluation.danger) .. " blocker(s), " .. tostring(evaluation.review) .. " review row(s)" .. (encounter and (" for " .. encounter.name) or "") .. ".", "tools.pullgate", encounter and { encounterId = encounter.id, raidId = raidId } or (raidId and { raidId = raidId } or nil), state))
    memory.pullAutoGate.evaluations[evaluation.key] = evaluation
    removeListValue(memory.pullAutoGate.order, evaluation.key)
    table.insert(memory.pullAutoGate.order, 1, evaluation.key)
    memory.pullAutoGate.lastVerdict = verdict
    capOrderedMap(memory.pullAutoGate.evaluations, memory.pullAutoGate.order, 80)
    if not silent then
        self:RecordOfficerChangelog("Pull readiness auto-gate", verdict .. " / " .. tostring(evaluation.danger) .. " blocker(s), " .. tostring(evaluation.review) .. " review(s).", "tools.pullgate", encounter and { encounterId = encounter.id, raidId = raidId } or nil, state)
    end
    return true, verdict .. ": " .. tostring(evaluation.danger) .. " blocker(s), " .. tostring(evaluation.review) .. " review row(s)."
end

function Addon:GetPullReadinessAutoGateRows(encounterOrId, raidQuery, limit)
    local encounter = resolveEncounter(self, encounterOrId)
    local raidId = (encounter and encounter.raidId) or selectedRaidId(self, raidQuery)
    local key = tostring(encounter and encounter.id or raidId or "current")
    local memory = ensureMemory(self)
    local evaluation = memory.pullAutoGate.evaluations[key]
    if not evaluation then
        self:EvaluatePullReadinessAutoGate(encounter, raidId, true)
        evaluation = memory.pullAutoGate.evaluations[key]
    end
    local rows = {}
    addRowsWithPrefix(rows, evaluation and evaluation.rows or {}, "", limit or 140)
    if #rows == 0 then
        table.insert(rows, routeRow("No auto-gate result", "Select a boss and click Evaluate.", "tools.pullgate", nil, "muted"))
    end
    limit = limit or 140
    while #rows > limit do table.remove(rows) end
    return rows
end

function Addon:GetRaidLeadTimelineOverlayRows(encounterOrId, limit)
    local encounter = resolveEncounter(self, encounterOrId) or (self.GetActiveEncounter and self:GetActiveEncounter() or nil)
    local rows = {
        routeRow("Raid lead timeline overlay", self:GetSetting("showRaidLeadTimelineOverlay") == false and "Hidden." or "Visible when a boss context exists.", "tools.leadtimeline", encounter and { encounterId = encounter.id } or nil, self:GetSetting("showRaidLeadTimelineOverlay") == false and "muted" or "selected"),
    }
    if not encounter then
        table.insert(rows, routeRow("No boss context", "Target or open a boss to fill the overlay.", "raids.home", nil, "muted"))
        return rows
    end
    addRowsWithPrefix(rows, self.GetPullReadinessAutoGateRows and self:GetPullReadinessAutoGateRows(encounter, encounter.raidId, 5) or {}, "Gate: ", 5)
    addRowsWithPrefix(rows, self.GetRaidLeadCommandTimerRows and self:GetRaidLeadCommandTimerRows(encounter, 5) or {}, "Command: ", 5)
    addRowsWithPrefix(rows, self.GetTimerOverlapRows and self:GetTimerOverlapRows(encounter, 3) or {}, "Overlap: ", 3)
    addRowsWithPrefix(rows, self.GetTimerPushTimingAdviceRows and self:GetTimerPushTimingAdviceRows(encounter, 3) or {}, "Push: ", 3)
    addRowsWithPrefix(rows, self.GetEncounterTimerRows and self:GetEncounterTimerRows(encounter, 6) or {}, "Timer: ", 6)
    addRowsWithPrefix(rows, self.GetNextThirtySecondsRows and self:GetNextThirtySecondsRows(encounter, 6) or {}, "Next: ", 6)
    addRowsWithPrefix(rows, self.GetMechanicOwnershipMatrixRows and self:GetMechanicOwnershipMatrixRows(encounter, 6) or {}, "Owner: ", 6)
    addRowsWithPrefix(rows, self.GetRaidLeadVoiceScriptRows and self:GetRaidLeadVoiceScriptRows(encounter, 4) or {}, "Voice: ", 4)
    limit = limit or 80
    while #rows > limit do table.remove(rows) end
    return rows
end

local ITEM_SLOT_KEYWORDS = {
    { slot = "Head", words = { "helm", "hood", "cowl", "head", "faceguard", "circlet" } },
    { slot = "Neck", words = { "neck", "pendant", "choker", "amulet" } },
    { slot = "Shoulder", words = { "shoulder", "mantle", "spauld", "pauldron" } },
    { slot = "Back", words = { "cloak", "cape", "drape" } },
    { slot = "Chest", words = { "chest", "robe", "tunic", "breastplate", "vest", "hauberk" } },
    { slot = "Wrist", words = { "wrist", "bracer", "cuff" } },
    { slot = "Hands", words = { "hand", "glove", "gauntlet", "grip" } },
    { slot = "Waist", words = { "waist", "belt", "girdle", "cord" } },
    { slot = "Legs", words = { "leg", "pant", "greave", "leggings", "kilt" } },
    { slot = "Feet", words = { "feet", "boot", "sandal", "treads" } },
    { slot = "Finger", words = { "ring", "band", "signet", "seal" } },
    { slot = "Trinket", words = { "trinket", "icon", "trophy", "hourglass", "brooch" } },
    { slot = "Weapon", words = { "sword", "mace", "axe", "dagger", "staff", "blade", "fist", "hammer", "spear", "bow", "crossbow", "gun", "wand" } },
    { slot = "Off Hand", words = { "shield", "off-hand", "off hand", "tome", "book", "orb" } },
    { slot = "Relic", words = { "idol", "libram", "totem" } },
}

local function inferItemSlotName(itemName)
    local text = tostring(itemName or ""):lower()
    for _, data in ipairs(ITEM_SLOT_KEYWORDS) do
        for _, word in ipairs(data.words) do
            if text:find(word, 1, true) then
                return data.slot
            end
        end
    end
    return nil
end

local function gearItemForSlot(profile, slotName)
    if not profile or not slotName then
        return nil
    end
    local target = slotName:lower()
    for _, item in ipairs((profile.latestGear and profile.latestGear.items) or {}) do
        local currentSlot = tostring(item.slotName or ""):lower()
        if currentSlot:find(target, 1, true) or target:find(currentSlot, 1, true) then
            return item
        end
    end
    return nil
end

local function playerHasEquippedItem(profile, itemId)
    for _, item in ipairs((profile and profile.latestGear and profile.latestGear.items) or {}) do
        if tonumber(item.itemId or 0) == tonumber(itemId or 0) then
            return true, item
        end
    end
    return false, nil
end

local function playerLootEntry(profile, itemId)
    for _, loot in ipairs((profile and profile.loot) or {}) do
        if tonumber(loot.itemId or 0) == tonumber(itemId or 0) then
            return loot
        end
    end
    return nil
end

local function buildLootUpgradePreview(addon, itemValue, playerName)
    local latest = latestLootEntry(addon, itemValue)
    local itemId = itemIdFromValue(itemValue) or (latest and latest.itemId)
    local intel = itemId and addon.lootByItemId and addon.lootByItemId[tonumber(itemId)] or nil
    local itemName = (intel and intel.name) or (latest and latest.itemName) or (itemId and ("Item " .. tostring(itemId))) or "No item"
    local slotName = inferItemSlotName(itemName)
    local preview = {
        key = tostring(itemId or "latest") .. ":" .. Utils.NormalizeKey(playerName or "raid"),
        itemId = itemId,
        itemName = itemName,
        itemLink = (latest and latest.itemLink) or (intel and intel.itemLink),
        builtAt = now(),
        rows = {},
    }
    table.insert(preview.rows, {
        itemId = itemId,
        itemName = itemName,
        itemLink = preview.itemLink,
        icon = itemIconFor(itemId, preview.itemLink),
        label = "Loot upgrade preview: " .. tostring(itemName),
        detail = itemId and ("Slot guess " .. tostring(slotName or "unknown") .. " / hover item for native tooltip and local loot intelligence.") or "No item selected. Uses latest tracked loot when possible.",
        state = itemId and "selected" or "muted",
        routeId = "tools.lootupgradepreview",
        params = itemId and { itemId = itemId, itemValue = preview.itemLink or itemId, playerName = playerName } or nil,
    })
    if not itemId then
        return preview
    end
    addRowsWithPrefix(preview.rows, addon.GetLootDecisionRows and addon:GetLootDecisionRows(itemId) or {}, "Source: ", 6)
    local wishes = addon.GetRaidMemoryItemWishlist and addon:GetRaidMemoryItemWishlist(itemId, 80) or {}
    local wishByPlayer = {}
    for _, wish in ipairs(wishes) do
        wishByPlayer[Utils.NormalizeKey(wish.playerName or "")] = wish
    end
    local memory = ensureMemory(addon)
    local candidates = {}
    if playerName and playerName ~= "" then
        table.insert(candidates, playerName)
    else
        for _, player in pairs(memory.players or {}) do
            if player and player.name then
                table.insert(candidates, player.name)
            end
        end
        table.sort(candidates, function(left, right) return tostring(left) < tostring(right) end)
    end
    local added = 0
    for _, candidate in ipairs(candidates) do
        local profile = addon.GetRaidMemoryPlayerProfile and addon:GetRaidMemoryPlayerProfile(candidate) or nil
        if profile and not profile.missing then
            local key = Utils.NormalizeKey(profile.playerName or candidate)
            local wish = wishByPlayer[key]
            local equipped = playerHasEquippedItem(profile, itemId)
            local won = playerLootEntry(profile, itemId)
            local currentItem = gearItemForSlot(profile, slotName)
            local state, reason
            if equipped then
                state = "muted"
                reason = "Already equipped in latest known gear."
            elseif won then
                state = "selected"
                reason = "Won before on " .. formatDate(won.timestamp) .. " but latest gear does not show it equipped."
            elseif wish then
                state = "danger"
                reason = "Wishlist/soft reserve: " .. tostring(wish.note or "wanted")
            elseif currentItem then
                state = "selected"
                reason = "Possible " .. tostring(slotName) .. " upgrade over " .. tostring(currentItem.itemName or currentItem.itemLink or currentItem.itemId)
            elseif not profile.latestGear then
                state = "selected"
                reason = "No latest gear snapshot. Inspect before awarding."
            else
                state = "muted"
                reason = "No wishlist, winner, or slot evidence."
            end
            if state ~= "muted" or playerName and playerName ~= "" then
                table.insert(preview.rows, {
                    itemId = itemId,
                    itemName = itemName,
                    itemLink = preview.itemLink,
                    icon = itemIconFor(itemId, preview.itemLink),
                    label = shortName(profile.playerName or candidate),
                    detail = reason .. (currentItem and (" / current " .. tostring(currentItem.itemName or currentItem.itemLink or currentItem.itemId)) or "") .. (profile.latestGear and (" / gear " .. formatDate(profile.latestGear.capturedAt)) or ""),
                    state = state,
                    routeId = "memory.player",
                    params = { playerName = profile.playerName or candidate },
                })
                added = added + 1
                if added >= 40 then
                    break
                end
            end
        end
    end
    if added == 0 then
        table.insert(preview.rows, routeRow("No upgrade candidates found", "Add wishlist entries, record loot winners, or capture latest gear snapshots to rank this item.", "memory.wishlist", itemId and { itemId = itemId } or nil, "muted"))
    end
    return preview
end

function Addon:BuildLootUpgradePreview(itemValue, playerName)
    local preview = buildLootUpgradePreview(self, itemValue, playerName)
    local memory = ensureMemory(self)
    memory.lootUpgradePreview.previews[preview.key] = preview
    removeListValue(memory.lootUpgradePreview.order, preview.key)
    table.insert(memory.lootUpgradePreview.order, 1, preview.key)
    capOrderedMap(memory.lootUpgradePreview.previews, memory.lootUpgradePreview.order, 40)
    self:RecordOfficerChangelog("Loot upgrade preview", tostring(preview.itemName) .. " / " .. tostring(#(preview.rows or {})) .. " row(s).", "tools.lootupgradepreview", preview.itemId and { itemId = preview.itemId } or nil, preview.itemId and "selected" or "muted")
    return preview.itemId ~= nil, preview.itemId and ("Loot upgrade preview built for " .. tostring(preview.itemName) .. ".") or "No item selected."
end

function Addon:GetLootUpgradePreviewRows(itemValue, playerName, limit)
    local preview = buildLootUpgradePreview(self, itemValue, playerName)
    local rows = {}
    addRowsWithPrefix(rows, preview.rows or {}, "", limit or 120)
    limit = limit or 120
    while #rows > limit do table.remove(rows) end
    return rows
end

local function bossDataEditCount(addon, encounter, ability)
    local edits = addon.charDB and addon.charDB.bossDataEdits and encounter and addon.charDB.bossDataEdits[encounter.id] or nil
    local count = 0
    local ids = {
        tostring(ability and ability.id or ""),
        tostring(ability and ability.name or ""),
    }
    for _, id in ipairs(ids) do
        if id ~= "" and edits and edits[id] then
            for _ in pairs(edits[id]) do
                count = count + 1
            end
        end
    end
    return count
end

local function buildBossDataSourceAudit(addon, encounter)
    local audit = {
        encounterId = encounter and encounter.id,
        raidId = encounter and encounter.raidId,
        encounterName = encounter and encounter.name or "No boss",
        auditedAt = now(),
        rows = {},
        score = 100,
    }
    if not encounter then
        table.insert(audit.rows, routeRow("No boss selected", "Choose a boss or raid to audit boss data sources.", "raids.home", nil, "muted"))
        audit.score = 0
        return audit
    end
    local missingSpellIds, missingTiming, missingDamage, missingIcons, observedRows, editRows = 0, 0, 0, 0, 0, 0
    local abilityRows = {}
    for _, ability in ipairs(encounter.abilities or {}) do
        local observedCount, observedAmount, observedPulls = countPullObservedAbility(addon, encounter, ability)
        local editCount = bossDataEditCount(addon, encounter, ability)
        if observedCount > 0 then observedRows = observedRows + 1 end
        if editCount > 0 then editRows = editRows + 1 end
        if not hasAbilitySpellId(ability) then missingSpellIds = missingSpellIds + 1 end
        if not hasAbilityTiming(ability) then missingTiming = missingTiming + 1 end
        if not hasAbilityDamage(addon, ability) then missingDamage = missingDamage + 1 end
        if abilityIconMissing(ability) then missingIcons = missingIcons + 1 end
        local issues = {}
        if not hasAbilitySpellId(ability) then table.insert(issues, "spell id") end
        if not hasAbilityTiming(ability) then table.insert(issues, "timing") end
        if not hasAbilityDamage(addon, ability) then table.insert(issues, "damage") end
        if abilityIconMissing(ability) then table.insert(issues, "icon") end
        local state = #issues > 1 and "danger" or (#issues == 1 and "selected" or "expanded")
        table.insert(abilityRows, routeRow(tostring(ability.name or ability.id), "Sources: spell " .. (hasAbilitySpellId(ability) and "yes" or "missing") .. " / timing " .. (hasAbilityTiming(ability) and "yes" or "missing") .. " / damage " .. (hasAbilityDamage(addon, ability) and "yes" or "missing") .. " / observed " .. tostring(observedCount) .. " event(s), " .. formatLargeNumber(observedAmount) .. ", " .. tostring(observedPulls) .. " pull(s) / local edits " .. tostring(editCount) .. (#issues > 0 and (" / fix " .. table.concat(issues, ", ")) or ""), #issues > 0 and "tools.dataeditor" or "boss.guide", { encounterId = encounter.id, abilityId = ability.id, section = "mechanics" }, state))
    end
    audit.score = 100 - math.min(30, missingSpellIds * 4) - math.min(20, missingTiming * 3) - math.min(20, missingDamage * 3) - math.min(10, missingIcons * 2)
    if observedRows == 0 then audit.score = audit.score - 8 end
    audit.score = math.max(0, math.min(100, audit.score))
    local unknownSpells = countRecorderItemsForEncounter(addon, addon.charDB and addon.charDB.liveRecorder and addon.charDB.liveRecorder.unknownSpells, encounter.id, "spell")
    local unknownNpcs = countRecorderItemsForEncounter(addon, addon.charDB and addon.charDB.liveRecorder and addon.charDB.liveRecorder.unknownNpcs, encounter.id, "npc")
    table.insert(audit.rows, routeRow("Boss data source audit: " .. encounter.name, "Score " .. tostring(audit.score) .. "/100 / observed abilities " .. tostring(observedRows) .. " / edited abilities " .. tostring(editRows) .. " / recorder unknown spells " .. tostring(unknownSpells) .. " / unknown NPCs " .. tostring(unknownNpcs) .. ".", "tools.sourceaudit", { encounterId = encounter.id, raidId = encounter.raidId }, stateForScore(audit.score)))
    table.insert(audit.rows, routeRow("Missing source summary", "Spell IDs " .. tostring(missingSpellIds) .. " / timing " .. tostring(missingTiming) .. " / damage " .. tostring(missingDamage) .. " / icons " .. tostring(missingIcons) .. ".", "tools.capturegoals", { encounterId = encounter.id, raidId = encounter.raidId }, (missingSpellIds + missingTiming + missingDamage) > 0 and "danger" or "expanded"))
    if unknownSpells > 0 or unknownNpcs > 0 then
        table.insert(audit.rows, routeRow("Recorder evidence waiting", tostring(unknownSpells) .. " unknown spell(s), " .. tostring(unknownNpcs) .. " unknown NPC(s) can be promoted into boss data edits.", "tools.autofix", { encounterId = encounter.id, raidId = encounter.raidId }, "danger"))
    end
    addRowsWithPrefix(audit.rows, abilityRows, "Ability: ", 36)
    return audit
end

function Addon:BuildBossDataSourceAudit(raidQuery, encounterOrId)
    local bosses, raidId = selectedBosses(self, raidQuery, encounterOrId)
    local memory = ensureMemory(self)
    local lowest = 100
    for _, boss in ipairs(bosses or {}) do
        local audit = buildBossDataSourceAudit(self, boss)
        local key = tostring(boss.id)
        memory.bossDataSourceAudit.audits[key] = audit
        removeListValue(memory.bossDataSourceAudit.order, key)
        table.insert(memory.bossDataSourceAudit.order, 1, key)
        lowest = math.min(lowest, tonumber(audit.score) or 0)
    end
    capOrderedMap(memory.bossDataSourceAudit.audits, memory.bossDataSourceAudit.order, 120)
    self:RecordOfficerChangelog("Boss data source audit", tostring(#(bosses or {})) .. " boss(es), lowest score " .. tostring(lowest) .. "/100.", "tools.sourceaudit", raidId and { raidId = raidId } or nil, lowest < 80 and "danger" or "expanded")
    return true, "Boss data source audit built: " .. tostring(#(bosses or {})) .. " boss(es)."
end

function Addon:GetBossDataSourceAuditRows(raidQuery, encounterOrId, limit)
    local bosses, raidId = selectedBosses(self, raidQuery, encounterOrId)
    local memory = ensureMemory(self)
    local allowed = {}
    for _, boss in ipairs(bosses or {}) do
        allowed[boss.id] = boss
    end
    local rows = {
        routeRow("Boss data source audit", "Single source-of-truth check for spell IDs, timing, damage, icons, observed logs, recorder unknowns, and local edits.", "tools.sourceaudit", raidId and { raidId = raidId } or nil, "selected"),
    }
    local seen = {}
    local function addAudit(audit)
        if not audit or not allowed[audit.encounterId] then
            return
        end
        seen[audit.encounterId] = true
        addRowsWithPrefix(rows, audit.rows or {}, "", 42)
    end
    for _, key in ipairs(memory.bossDataSourceAudit.order or {}) do
        addAudit(memory.bossDataSourceAudit.audits[key])
    end
    for _, boss in ipairs(bosses or {}) do
        if not seen[boss.id] then
            addAudit(buildBossDataSourceAudit(self, boss))
        end
    end
    if #rows == 1 then
        table.insert(rows, routeRow("No boss scope", "Choose a raid or boss to audit data sources.", "raids.home", nil, "muted"))
    end
    limit = limit or 180
    while #rows > limit do table.remove(rows) end
    return rows
end

local AUTOPILOT_V2_STEPS = {
    { id = "lock", label = "1. Lock raid", detail = "Enable raid-night mode, compact overlays, lock route set, roster scan, and QA guard.", routeId = "tools.raidnightmode" },
    { id = "inspect", label = "2. Inspect roster", detail = "Queue missing or stale gear inspections before pull decisions.", routeId = "tools.inspectqueue" },
    { id = "buffs", label = "3. Buff truth", detail = "Check boss consumables and latest visible buff snapshot.", routeId = "tools.bufftruth" },
    { id = "assign", label = "4. Assignment conflicts", detail = "Detect unowned mechanics, owner overload, and declined acknowledgements.", routeId = "tools.assignmentconflicts" },
    { id = "source", label = "5. Source audit", detail = "Confirm boss data has spell IDs, timing, damage, icons, observed evidence, and edits.", routeId = "tools.sourceaudit" },
    { id = "gate", label = "6. Pull gate", detail = "Make a pull, review, or hold call from the merged blockers.", routeId = "tools.pullgate" },
    { id = "timeline", label = "7. Lead timeline", detail = "Keep the live overlay focused on next calls, owners, and voice lines.", routeId = "tools.leadtimeline" },
    { id = "reality", label = "8. Pull reality", detail = "Compare latest pull to ideal guide timing and cleanest local kill.", routeId = "tools.pullreality" },
    { id = "loot", label = "9. Loot upgrade", detail = "When an epic drops, preview who needs it and what they already use.", routeId = "tools.lootupgradepreview" },
    { id = "improve", label = "10. Improvement pack", detail = "After raid, generate per-player follow-up rows from loot, deaths, gear, and attendance.", routeId = "tools.improvementpack" },
}

function Addon:SetRaidNightAutopilotV2Action(action, raidQuery, encounterOrId)
    local memory = ensureMemory(self)
    action = tostring(action or "open"):lower()
    local encounter = resolveEncounter(self, encounterOrId)
    local raidId = (encounter and encounter.raidId) or selectedRaidId(self, raidQuery)
    local maxStep = #AUTOPILOT_V2_STEPS
    if action == "start" or action == "on" then
        memory.autopilotV2.step = 1
        memory.autopilotV2.raidId = raidId
        if self.SetRaidNightModeEnabled then
            self:SetRaidNightModeEnabled(true, raidId)
        end
    elseif action == "next" then
        memory.autopilotV2.step = math.min(maxStep, (tonumber(memory.autopilotV2.step) or 1) + 1)
    elseif action == "prev" or action == "back" then
        memory.autopilotV2.step = math.max(1, (tonumber(memory.autopilotV2.step) or 1) - 1)
    elseif action == "reset" then
        memory.autopilotV2.step = 1
    elseif action == "run" or action == "scan" then
        local step = AUTOPILOT_V2_STEPS[math.max(1, math.min(maxStep, tonumber(memory.autopilotV2.step) or 1))]
        if step.id == "inspect" and self.RefreshReadinessInspectionQueue then
            self:RefreshReadinessInspectionQueue(raidId)
        elseif step.id == "assign" and self.RunAssignmentConflictDetector then
            self:RunAssignmentConflictDetector(raidId, encounter)
        elseif step.id == "source" and self.BuildBossDataSourceAudit then
            self:BuildBossDataSourceAudit(raidId, encounter)
        elseif step.id == "gate" and self.EvaluatePullReadinessAutoGate then
            self:EvaluatePullReadinessAutoGate(encounter, raidId)
        elseif step.id == "reality" and encounter and self.BuildIdealPullRealityComparison then
            self:BuildIdealPullRealityComparison(encounter)
            if self.BuildBestKillReplay then self:BuildBestKillReplay(encounter) end
        elseif step.id == "improve" and self.BuildPostRaidImprovementPack then
            self:BuildPostRaidImprovementPack()
        end
    end
    memory.autopilotV2.raidId = raidId or memory.autopilotV2.raidId
    memory.autopilotV2.updatedAt = now()
    self:RecordOfficerChangelog("Raid night autopilot v2", "Action " .. action .. ", step " .. tostring(memory.autopilotV2.step) .. ".", "tools.autopilotv2", raidId and { raidId = raidId } or nil, "selected")
    return true, "Raid Night Autopilot v2 " .. action .. " / step " .. tostring(memory.autopilotV2.step) .. "."
end

function Addon:GetRaidNightAutopilotV2Rows(raidQuery, encounterOrId, limit)
    local memory = ensureMemory(self)
    local encounter = resolveEncounter(self, encounterOrId)
    local raidId = (encounter and encounter.raidId) or selectedRaidId(self, raidQuery) or memory.autopilotV2.raidId
    local currentStep = math.max(1, math.min(#AUTOPILOT_V2_STEPS, tonumber(memory.autopilotV2.step) or 1))
    local current = AUTOPILOT_V2_STEPS[currentStep]
    local rows = {
        routeRow("Raid Night Autopilot v2", "Step " .. tostring(currentStep) .. "/" .. tostring(#AUTOPILOT_V2_STEPS) .. ": " .. tostring(current.label) .. (memory.autopilotV2.updatedAt and (" / updated " .. formatDate(memory.autopilotV2.updatedAt)) or ""), "tools.autopilotv2", raidId and { raidId = raidId } or nil, "selected"),
    }
    for index, step in ipairs(AUTOPILOT_V2_STEPS) do
        table.insert(rows, routeRow(step.label, step.detail, step.routeId, encounter and { encounterId = encounter.id, raidId = raidId } or (raidId and { raidId = raidId } or nil), index == currentStep and "selected" or (index < currentStep and "expanded" or "muted")))
    end
    if current.id == "lock" then
        addRowsWithPrefix(rows, self.GetRaidNightModeRows and self:GetRaidNightModeRows(raidId, 10) or {}, "Now: ", 10)
    elseif current.id == "inspect" then
        addRowsWithPrefix(rows, self.GetReadinessInspectionQueueRows and self:GetReadinessInspectionQueueRows(raidId, 12) or {}, "Now: ", 12)
    elseif current.id == "buffs" then
        addRowsWithPrefix(rows, self.GetConsumableBuffTruthRows and self:GetConsumableBuffTruthRows(encounter, 14) or {}, "Now: ", 14)
    elseif current.id == "assign" then
        addRowsWithPrefix(rows, self.GetAssignmentConflictRows and self:GetAssignmentConflictRows(raidId, encounter, 14) or {}, "Now: ", 14)
    elseif current.id == "source" then
        addRowsWithPrefix(rows, self.GetBossDataSourceAuditRows and self:GetBossDataSourceAuditRows(raidId, encounter, 14) or {}, "Now: ", 14)
    elseif current.id == "gate" then
        addRowsWithPrefix(rows, self.GetPullReadinessAutoGateRows and self:GetPullReadinessAutoGateRows(encounter, raidId, 14) or {}, "Now: ", 14)
    elseif current.id == "timeline" then
        addRowsWithPrefix(rows, self.GetRaidLeadTimelineOverlayRows and self:GetRaidLeadTimelineOverlayRows(encounter, 14) or {}, "Now: ", 14)
    elseif current.id == "reality" then
        addRowsWithPrefix(rows, self.GetIdealPullRealityRows and self:GetIdealPullRealityRows(encounter, 10) or {}, "Reality: ", 10)
        addRowsWithPrefix(rows, self.GetBestKillReplayRows and self:GetBestKillReplayRows(encounter, 8) or {}, "Best: ", 8)
    elseif current.id == "loot" then
        addRowsWithPrefix(rows, self.GetPendingLootDecisionRows and self:GetPendingLootDecisionRows(6) or {}, "Queue: ", 6)
        addRowsWithPrefix(rows, self.GetLootUpgradePreviewRows and self:GetLootUpgradePreviewRows(nil, nil, 14) or {}, "Now: ", 14)
    elseif current.id == "improve" then
        addRowsWithPrefix(rows, self.GetPostRaidImprovementPackRows and self:GetPostRaidImprovementPackRows(nil, 14) or {}, "Now: ", 14)
    end
    limit = limit or 140
    while #rows > limit do table.remove(rows) end
    return rows
end

function Addon:SetCompactRaidModeEnabled(enabled)
    local turnOn = enabled == true
    self:SetSetting("minimalCombatMode", turnOn)
    self:SetSetting("showContextDock", turnOn)
    self:SetSetting("showLiveTimelineBar", turnOn)
    self:SetSetting("showPlayerRiskOverlay", turnOn)
    self:SetSetting("showRaidLeadTimelineOverlay", turnOn)
    self:SetSetting("showHealerManaPanel", turnOn)
    self:SetSetting("showHealerManaRestoreButton", turnOn)
    if turnOn then
        if self.CreateContextDock then self:CreateContextDock() end
        if self.CreateLiveTimelineBar then self:CreateLiveTimelineBar() end
        if self.CreatePlayerRiskOverlay then self:CreatePlayerRiskOverlay() end
        if self.CreateRaidLeadTimelineOverlay then self:CreateRaidLeadTimelineOverlay() end
        if self.CreateHealerManaPanel then self:CreateHealerManaPanel() end
        if self.RefreshLiveTimelineBar then self:RefreshLiveTimelineBar(resolveEncounter(self)) end
        if self.RefreshPlayerRiskOverlay then self:RefreshPlayerRiskOverlay() end
        if self.RefreshRaidLeadTimelineOverlay then self:RefreshRaidLeadTimelineOverlay(resolveEncounter(self)) end
        if self.RefreshHealerManaPanel then self:RefreshHealerManaPanel() end
    else
        if self.ContextDock then self.ContextDock:Hide() end
        if self.LiveTimelineBar then self.LiveTimelineBar:Hide() end
        if self.PlayerRiskOverlay then self.PlayerRiskOverlay:Hide() end
        if self.RaidLeadTimelineOverlay then self.RaidLeadTimelineOverlay:Hide() end
        if self.HealerManaPanel then self.HealerManaPanel:Hide() end
        if self.HealerManaRestoreButton then self.HealerManaRestoreButton:Hide() end
    end
    self:RecordOfficerChangelog("Compact raid mode", turnOn and "Enabled compact live overlays." or "Disabled compact live overlays.", "tools.compactmode", nil, turnOn and "selected" or "muted")
    return true, "Compact raid mode " .. (turnOn and "enabled." or "disabled.")
end

function Addon:GetCompactRaidModeRows(limit)
    local encounter = resolveEncounter(self)
    local rows = {
        routeRow("Compact raid mode", self:GetSetting("minimalCombatMode") and "Minimal prompts enabled." or "Minimal prompts disabled.", "tools.compactmode", nil, self:GetSetting("minimalCombatMode") and "selected" or "muted"),
        routeRow("Current context", encounter and encounter.name or "No active boss detected.", encounter and "boss.guide" or "live.dashboard", encounter and { encounterId = encounter.id, section = "overview" } or nil, encounter and "selected" or "muted"),
    }
    addRowsWithPrefix(rows, self.GetLiveTimelineRows and self:GetLiveTimelineRows(encounter, 4) or {}, "Next: ", 4)
    addRowsWithPrefix(rows, self.GetRaidLeadTimelineOverlayRows and self:GetRaidLeadTimelineOverlayRows(encounter, 4) or {}, "Lead: ", 4)
    addRowsWithPrefix(rows, self.GetHealerMonitorRows and self:GetHealerMonitorRows(4) or {}, "Healers: ", 4)
    addRowsWithPrefix(rows, self.GetPlayerRiskRadarRows and self:GetPlayerRiskRadarRows(6) or {}, "Risk: ", 6)
    local latest = latestLootEntry(self)
    if latest then
        table.insert(rows, {
            itemId = latest.itemId,
            itemLink = latest.itemLink,
            itemName = latest.itemName,
            label = "Loot button: " .. tostring(latest.itemName or latest.itemLink or latest.itemId),
            detail = tostring(latest.playerName or "Unknown") .. " / " .. formatDate(latest.timestamp),
            state = "expanded",
            routeId = "tools.lootcouncilv2",
            params = { itemId = latest.itemId, itemValue = latest.itemLink or latest.itemId },
        })
    end
    addRowsWithPrefix(rows, self.GetAssignmentAcknowledgementRows and self:GetAssignmentAcknowledgementRows(encounter, 6) or {}, "Ack: ", 6)
    limit = limit or 80
    while #rows > limit do table.remove(rows) end
    return rows
end

function Addon:GetDemoHarnessRows(limit)
    local memory = ensureMemory(self)
    local sessions, players, loot, wishes = 0, 0, 0, 0
    for _, session in pairs(memory.sessions or {}) do if session.sandbox then sessions = sessions + 1 end end
    for _, player in pairs(memory.players or {}) do if player.sandbox then players = players + 1 end end
    for _, entry in pairs(memory.lootLog or {}) do if entry.sandbox then loot = loot + 1 end end
    for _, wish in pairs(memory.wishlist or {}) do if wish.sandbox then wishes = wishes + 1 end end
    local rows = {
        routeRow("Demo/test harness", "Sandbox sessions " .. tostring(sessions) .. " / players " .. tostring(players) .. " / loot " .. tostring(loot) .. " / wishes " .. tostring(wishes) .. ".", "tools.demoharness", nil, sessions > 0 and "selected" or "muted"),
        routeRow("Seed scenario", "Creates removable SSC test data for timeline, loot, risk, wishlist, and profiles.", "tools.sandbox", nil, "selected"),
        routeRow("Route smoke", "Render major routed pages and record Lua errors.", "tools.routesmoke", nil, "expanded"),
    }
    addRowsWithPrefix(rows, self.GetRouteSmokeRows and self:GetRouteSmokeRows(12) or {}, "Smoke: ", 12)
    addRowsWithPrefix(rows, self.GetDataRepairInboxRows and self:GetDataRepairInboxRows(nil, 12) or {}, "Repair: ", 12)
    limit = limit or 80
    while #rows > limit do table.remove(rows) end
    return rows
end

function Addon:ExportOfficerSyncPack(raidQuery)
    local raidId = selectedRaidId(self, raidQuery)
    if not raidId or not (self.raids and self.raids[raidId]) then
        return nil
    end
    local parts = {
        "TRCOP1",
        "version=" .. encode(self.version or ""),
        "data=" .. encode(self.dataVersion or ""),
        "raid=" .. encode(raidId),
        "exportedAt=" .. encode(tostring(now())),
    }
    local plan = self.profile and self.profile.raidNightPlan or nil
    if plan and plan.raidId == raidId then
        table.insert(parts, "plan=" .. encodeFieldList({ plan.raidId or "", plan.note or "" }))
    end
    for _, encounter in ipairs(self:GetBossesForRaid(raidId)) do
        local strategy = self.GetSelectedStrategy and self:GetSelectedStrategy(encounter.id) or nil
        if strategy then
            table.insert(parts, "strategy_" .. encounter.id .. "=" .. encode(strategy))
        end
        local note = self.GetCustomBossNote and self:GetCustomBossNote(encounter.id) or ""
        if note and note ~= "" then
            table.insert(parts, "note_" .. encounter.id .. "=" .. encode(note))
        end
        local rosterAssignments = self.charDB and self.charDB.rosterAssignments and self.charDB.rosterAssignments[encounter.id] or nil
        local index = 1
        for playerName, assignment in pairs(rosterAssignments or {}) do
            table.insert(parts, "roster_" .. encounter.id .. "_" .. tostring(index) .. "=" .. encodeFieldList({
                encounter.id,
                playerName,
                assignment.encounterRole or "None",
                assignment.position or "",
                assignment.assignmentType or self:InferAssignmentType(assignment.encounterRole, assignment.position, assignment.customText) or "",
                assignment.customText or "",
            }))
            index = index + 1
        end
        for key, validation in pairs((self.charDB and self.charDB.contentValidation) or {}) do
            local validationEncounterId, abilityId = tostring(key):match("^(.-):(.*)$")
            if validationEncounterId == encounter.id then
                table.insert(parts, "validation_" .. tostring(#parts) .. "=" .. encodeFieldList({
                    validationEncounterId,
                    abilityId,
                    validation.status or "",
                    validation.note or "",
                }))
            end
        end
        local edits = self.charDB and self.charDB.bossDataEdits and self.charDB.bossDataEdits[encounter.id] or nil
        for abilityId, fields in pairs(edits or {}) do
            for field, edit in pairs(fields or {}) do
                table.insert(parts, "bossedit_" .. tostring(#parts) .. "=" .. encodeFieldList({
                    encounter.id,
                    abilityId,
                    field,
                    edit.value or "",
                }))
            end
        end
    end
    return table.concat(parts, ";")
end

function Addon:ImportOfficerSyncPack(importString)
    importString = Utils.Trim(importString or "")
    if importString:sub(1, 6) ~= "TRCOP1" then
        return false, "Import failed: officer sync pack must start with TRCOP1."
    end
    local imported = { plan = 0, strategies = 0, notes = 0, roster = 0, validations = 0, edits = 0 }
    for part in importString:gmatch("[^;]+") do
        local key, rawValue = part:match("^([^=]+)=(.*)$")
        if key == "plan" then
            local fields = decodeFieldList(rawValue)
            if fields[1] and fields[1] ~= "" then
                self:SetRaidNightPlan(fields[1], fields[2])
                imported.plan = imported.plan + 1
            end
        elseif key and key:find("^strategy_") then
            local encounterId = key:gsub("^strategy_", "")
            if self.encounters[encounterId] then
                self:SetSelectedStrategy(encounterId, decode(rawValue))
                imported.strategies = imported.strategies + 1
            end
        elseif key and key:find("^note_") then
            local encounterId = key:gsub("^note_", "")
            if self.encounters[encounterId] then
                self:SetCustomBossNote(encounterId, decode(rawValue))
                imported.notes = imported.notes + 1
            end
        elseif key and key:find("^roster_") then
            local fields = decodeFieldList(rawValue)
            if fields[1] and self.encounters[fields[1]] and fields[2] and fields[2] ~= "" then
                self:SetRosterAssignment(fields[1], fields[2], {
                    encounterRole = fields[3] ~= "" and fields[3] or "None",
                    position = fields[4] or "",
                    assignmentType = fields[5] ~= "" and fields[5] or nil,
                    customText = fields[6] or "",
                })
                imported.roster = imported.roster + 1
            end
        elseif key and key:find("^validation_") then
            local fields = decodeFieldList(rawValue)
            if fields[1] and self.encounters[fields[1]] and self.SetContentValidation then
                self:SetContentValidation(fields[1], fields[2] ~= "" and fields[2] or "encounter", fields[3] ~= "" and fields[3] or "needs_review", fields[4] or "")
                imported.validations = imported.validations + 1
            end
        elseif key and key:find("^bossedit_") then
            local fields = decodeFieldList(rawValue)
            if fields[1] and self.encounters[fields[1]] then
                self:SetBossDataEdit(fields[1], fields[2], fields[3], fields[4])
                imported.edits = imported.edits + 1
            end
        end
    end
    return true, "Imported officer pack: plan " .. tostring(imported.plan) .. ", strategies " .. tostring(imported.strategies) .. ", notes " .. tostring(imported.notes) .. ", assignments " .. tostring(imported.roster) .. ", validations " .. tostring(imported.validations) .. ", edits " .. tostring(imported.edits) .. "."
end
