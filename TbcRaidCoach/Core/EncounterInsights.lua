local ADDON_NAME, ns = ...
local Addon = TbcRaidCoach
local Utils = Addon.Utils

local function contains(list, value)
    if not list or value == nil then
        return false
    end
    for _, item in ipairs(list) do
        if item == value then
            return true
        end
    end
    return false
end

local function capList(list, maxEntries)
    while #list > maxEntries do
        table.remove(list, 1)
    end
end

local function hasCombatLogFlag(flags, flag)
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

local function hasAnyCombatLogFlag(flags, ...)
    if not flags then
        return false
    end
    for index = 1, select("#", ...) do
        if hasCombatLogFlag(flags, select(index, ...)) then
            return true
        end
    end
    return false
end

local recorderIgnoredNpcIds = {
    -- Friendly pets, totems, temporary helpers, and open-world noise captured while the recorder was enabled.
    [1964] = true, [2630] = true, [5913] = true, [5923] = true, [5924] = true, [5925] = true,
    [7555] = true, [10467] = true, [10557] = true, [15430] = true, [15438] = true, [15439] = true,
    [15447] = true, [15463] = true, [15464] = true, [15474] = true, [15479] = true, [15480] = true,
    [15488] = true, [15489] = true, [15496] = true, [15497] = true, [17539] = true, [19668] = true,
    [22486] = true, [22487] = true, [24025] = true, [24780] = true, [25305] = true,

    -- SSC and Gruul trash/helper NPCs observed in saved raids. These should not lower boss-data confidence.
    [21218] = true, [21220] = true, [21221] = true, [21225] = true, [21226] = true, [21228] = true,
    [21229] = true, [21230] = true, [21231] = true, [21232] = true, [21246] = true, [21251] = true,
    [21253] = true, [21263] = true, [21298] = true, [21299] = true, [21301] = true, [21339] = true,
    [21863] = true, [21934] = true, [21987] = true, [22207] = true, [22238] = true, [22250] = true,
    [22335] = true, [22347] = true, [22352] = true, [19389] = true, [21350] = true,

    -- Non-raid/open-world leftovers found in existing SavedVariables while the recorder was left on.
    [570] = true, [1122] = true, [1123] = true, [1124] = true, [1125] = true, [1127] = true,
    [1128] = true, [1131] = true, [1134] = true, [1135] = true, [1138] = true, [1201] = true,
    [1211] = true, [1260] = true, [1397] = true, [14822] = true, [17901] = true, [18136] = true,
    [18137] = true, [18214] = true, [18282] = true, [18912] = true, [19947] = true, [21508] = true,
    [22144] = true, [4973] = true, [5143] = true, [5618] = true, [8720] = true, [11053] = true,
    [173754] = true,
}

local recorderIgnoredSpellIds = {
    [1604] = true, -- common Dazed
    [2062] = true, -- player Earth Elemental Totem collision in old spell-ID-only rows
    [2893] = true, -- player Abolish Poison collision in old spell-ID-only rows
}

local recorderIgnoredNpcNamePatterns = {
    "totem",
    "shadowfiend",
    "treant",
    "fire elemental",
    "earth elemental",
    "dancing flames",
    "field repair bot",
    "firework helper",
    "theramore",
    "combat dummy",
    "practicing guard",
    "archery target",
    "a'dal",
}

local recorderSpellEvents = {
    SPELL_CAST_START = true,
    SPELL_CAST_SUCCESS = true,
    SPELL_AURA_APPLIED = true,
    SPELL_AURA_APPLIED_DOSE = true,
    SPELL_AURA_REFRESH = true,
    SPELL_AURA_REMOVED = true,
    SPELL_DAMAGE = true,
    SPELL_PERIODIC_DAMAGE = true,
    SPELL_MISSED = true,
    SPELL_PERIODIC_MISSED = true,
    SPELL_SUMMON = true,
    SPELL_CREATE = true,
    SPELL_INTERRUPT = true,
}

local function normalizeRecorderName(name)
    name = tostring(name or ""):lower()
    name = name:gsub("^%s+", ""):gsub("%s+$", "")
    return name
end

local function isFriendlyOrPlayerControlled(flags)
    return hasAnyCombatLogFlag(
        flags,
        COMBATLOG_OBJECT_TYPE_PLAYER,
        COMBATLOG_OBJECT_CONTROL_PLAYER,
        COMBATLOG_OBJECT_AFFILIATION_MINE,
        COMBATLOG_OBJECT_AFFILIATION_PARTY,
        COMBATLOG_OBJECT_AFFILIATION_RAID,
        COMBATLOG_OBJECT_REACTION_FRIENDLY
    )
end

local function isNpcCombatObject(flags)
    if not flags then
        return true
    end
    if isFriendlyOrPlayerControlled(flags) then
        return false
    end
    if COMBATLOG_OBJECT_TYPE_NPC then
        return hasCombatLogFlag(flags, COMBATLOG_OBJECT_TYPE_NPC)
    end
    return true
end

local function isInvalidRecorderSpell(spellId, spellName)
    spellId = tonumber(spellId)
    if not spellId or spellId <= 20 then
        return true
    end
    if recorderIgnoredSpellIds[spellId] then
        return true
    end
    if type(spellName) ~= "string" then
        return true
    end
    return spellName == "" or spellName == "-1"
end

local function recorderUnknownSpellKey(encounterId, sourceNpcId, spellId)
    return tostring(encounterId or "none") .. ":" .. tostring(sourceNpcId or "none") .. ":" .. tostring(spellId or "unknown")
end

local function normalizedNameMatches(left, right)
    left = normalizeRecorderName(left)
    right = normalizeRecorderName(right)
    if left == "" or right == "" then
        return false
    end
    return left == right
end

local function actorHasNpcId(actor, npcId)
    if not actor or not npcId then
        return false
    end
    if tonumber(actor.npcId) == npcId or tonumber(actor.portraitNpcId) == npcId then
        return true
    end
    for _, actorNpcId in ipairs(actor.npcIds or {}) do
        if tonumber(actorNpcId) == npcId then
            return true
        end
    end
    return false
end

local function formatStageName(addon, encounter, phaseId)
    for _, stage in ipairs(addon:GetEncounterStages(encounter)) do
        if stage.id == phaseId then
            return stage.shortName or stage.name or stage.id
        end
    end
    return tostring(phaseId or "unknown")
end

local function abilityNeedsAssignment(ability)
    return ability and (ability.assignmentType or ability.priority == "assigned_due")
end

local function assignmentMatchesAbility(addon, assignment, ability)
    if not assignment or not ability then
        return false
    end
    if assignment.abilityId and assignment.abilityId == ability.id then
        return true
    end
    if ability.assignmentType and assignment.assignmentType == ability.assignmentType then
        return true
    end

    local text = Utils.NormalizeKey((assignment.encounterRole or "") .. " " .. (assignment.position or "") .. " " .. (assignment.customText or ""))
    if text == "" then
        return false
    end
    if text:find(Utils.NormalizeKey(ability.id), 1, true) then
        return true
    end
    if ability.name and text:find(Utils.NormalizeKey(ability.name), 1, true) then
        return true
    end
    if ability.assignmentType and text:find(Utils.NormalizeKey(ability.assignmentType), 1, true) then
        return true
    end
    return false
end

local function abilityAppliesToRole(addon, ability, context)
    if not ability then
        return false
    end
    if addon:IsAssignedToAbility(context, ability) then
        return true
    end
    if ability.roleText and context and ability.roleText[context.mainRole] then
        return true
    end
    if ability.priority == "personal_lethal" or ability.priority == "personal_danger" or ability.priority == "assigned_due" then
        return true
    end
    return false
end

local function getSubjectKey(subject)
    return subject and subject.id or "default"
end

function Addon:GetEncounterConfidence(encounter)
    local active = self:GetActiveEncounter()
    local phaseInfo = self.GetEncounterPhaseInfo and self:GetEncounterPhaseInfo() or {}
    local phase = phaseInfo.phase or self:GetEncounterPhase()
    local target = self:FindEncounterByUnit("target")
    local mouseover = self:FindEncounterByUnit("mouseover")
    local selectedPhase = encounter and self.selectedGuidePhase and self.selectedGuidePhase[encounter.id]

    local result = {
        label = "Low",
        state = "muted",
        phase = phase,
        phaseLabel = encounter and formatStageName(self, encounter, selectedPhase or phase) or tostring(phase or "unknown"),
        detail = "Guide is open from manual selection; no live boss signal yet.",
    }

    if encounter and active and active.id == encounter.id and phaseInfo.reason then
        result.label = "High"
        result.state = "selected"
        result.phase = phase
        result.phaseLabel = formatStageName(self, encounter, phase)
        result.detail = "Detected from live combat signal: " .. tostring(phaseInfo.reason)
    elseif encounter and active and active.id == encounter.id then
        result.label = "Medium"
        result.state = "expanded"
        result.phase = phase
        result.phaseLabel = formatStageName(self, encounter, phase)
        result.detail = "Boss is the active encounter, but phase is still inferred from opener/default state."
    elseif encounter and target and target.id == encounter.id then
        result.label = "Medium"
        result.state = "expanded"
        result.phaseLabel = formatStageName(self, encounter, selectedPhase or phase)
        result.detail = "Target matches this boss; phase will become stronger after health, death, or cast signals."
    elseif encounter and mouseover and mouseover.id == encounter.id then
        result.label = "Medium"
        result.state = "expanded"
        result.detail = "Mouseover matches this boss; target it or start combat for stronger detection."
    end

    if self:IsLiveRecorderEnabled() then
        result.detail = result.detail .. " Recorder is on."
    end
    return result
end

function Addon:GetPhaseTimelineLines(encounter, selectedStage)
    local lines = {}
    if not encounter then
        return lines
    end

    local confidence = self:GetEncounterConfidence(encounter)
    local livePhase = confidence and confidence.phase
    local selectedId = selectedStage and selectedStage.id
    for index, stage in ipairs(self:GetEncounterStages(encounter)) do
        local prefix = "  "
        if livePhase and stage.id == livePhase then
            prefix = "* "
        elseif selectedId and stage.id == selectedId then
            prefix = "> "
        end
        local text = prefix .. tostring(index) .. ". " .. (stage.shortName or stage.name or stage.id)
        if stage.summary then
            text = text .. " - " .. Utils.Truncate(stage.summary, 92)
        end
        table.insert(lines, text)
    end
    if #lines == 0 then
        table.insert(lines, "Single-stage encounter.")
    end
    return lines
end

function Addon:GetAssignmentCoverage(encounter)
    local result = {
        total = 0,
        covered = 0,
        missing = 0,
        lines = {},
    }
    if not encounter then
        return result
    end

    local roster = self.charDB and self.charDB.rosterAssignments and self.charDB.rosterAssignments[encounter.id] or {}
    for _, ability in ipairs(encounter.abilities or {}) do
        if abilityNeedsAssignment(ability) then
            result.total = result.total + 1
            local assigned = 0
            for _, assignment in pairs(roster or {}) do
                if assignmentMatchesAbility(self, assignment, ability) then
                    assigned = assigned + 1
                end
            end
            local kind = ability.assignmentType or "special"
            if assigned > 0 then
                result.covered = result.covered + 1
            else
                result.missing = result.missing + 1
            end
            table.insert(result.lines, {
                ability = ability,
                assigned = assigned,
                kind = kind,
                text = ability.name .. ": " .. tostring(assigned) .. " assigned (" .. kind .. ")",
            })
        end
    end
    return result
end

function Addon:GetAssignmentCoverageLines(encounter, limit)
    local coverage = self:GetAssignmentCoverage(encounter)
    local lines = {
        "Assignment coverage: " .. tostring(coverage.covered) .. "/" .. tostring(coverage.total) .. " covered",
    }
    limit = limit or 8
    if coverage.total == 0 then
        table.insert(lines, "No assignment-gated mechanics registered for this boss.")
        return lines
    end

    table.sort(coverage.lines, function(left, right)
        if left.assigned == right.assigned then
            return self:GetAlertPriority(left.ability.priority) > self:GetAlertPriority(right.ability.priority)
        end
        return left.assigned < right.assigned
    end)

    for index, entry in ipairs(coverage.lines) do
        if index > limit then
            table.insert(lines, "+" .. tostring(#coverage.lines - limit) .. " more assignment checks.")
            break
        end
        table.insert(lines, (entry.assigned > 0 and "OK " or "MISS ") .. entry.text)
    end
    return lines
end

function Addon:GetMyJobSummaryLines(encounter, context, selectedStage, selectedActor, limit)
    context = context or self:BuildPlayerContext(encounter)
    encounter = encounter or context.activeEncounter
    local lines = {}
    if not encounter then
        return { "No supported boss detected." }
    end

    table.insert(lines, "Role: " .. context.mainRoleLabel)
    if context.encounterRole and context.encounterRole ~= "None" then
        table.insert(lines, "Encounter role: " .. context.encounterRole)
    end
    if context.assignment and context.assignment.customText then
        table.insert(lines, "Assignment: " .. context.assignment.customText)
    elseif context.position and context.position ~= "" then
        table.insert(lines, "Position: " .. context.position)
    end

    local candidates = {}
    for _, ability in ipairs(encounter.abilities or {}) do
        local stageOk = not selectedStage or self:AbilityMatchesGuideFilter(encounter, ability, selectedStage, selectedActor)
        if stageOk and abilityAppliesToRole(self, ability, context) then
            table.insert(candidates, ability)
        end
    end
    table.sort(candidates, function(left, right)
        return self:GetAlertPriority(left.priority) > self:GetAlertPriority(right.priority)
    end)

    limit = limit or 6
    for _, ability in ipairs(candidates) do
        if #lines >= limit then
            break
        end
        table.insert(lines, ability.name .. ": " .. self:GetSpellDuringText(ability, context))
    end
    return lines
end

function Addon:GetDamageTruthLines(encounter, selectedStage, selectedActor, limit)
    local lines = {}
    if not encounter then
        return lines
    end
    local abilities = {}
    for _, ability in ipairs(encounter.abilities or {}) do
        if not selectedStage or self:AbilityMatchesGuideFilter(encounter, ability, selectedStage, selectedActor) then
            table.insert(abilities, ability)
        end
    end
    table.sort(abilities, function(left, right)
        return self:GetAlertPriority(left.priority) > self:GetAlertPriority(right.priority)
    end)

    limit = limit or 8
    for _, ability in ipairs(abilities) do
        if #lines >= limit then
            break
        end
        local damage = self:GetSpellDamageText(ability)
        local impact = self:GetSpellImpactText(ability)
        local timing = self:FormatSpellTiming(encounter, ability)
        local text = ability.name .. " - " .. (damage and damage ~= "" and damage or impact)
        if timing and timing ~= "" then
            text = text .. " / " .. timing
        end
        table.insert(lines, text)
    end
    if #lines == 0 then
        table.insert(lines, "No damage or impact entries for this focus yet.")
    end
    return lines
end

function Addon:GetEncounterAuditScore(encounter)
    local score = {
        value = 100,
        missingSpellIds = 0,
        missingStageTags = 0,
        missingActorTags = 0,
        missingRoleText = 0,
        missingDamage = 0,
        notes = {},
    }
    if not encounter then
        score.value = 0
        table.insert(score.notes, "No encounter.")
        return score
    end

    local staged = #self:GetEncounterStages(encounter) > 0
    local hasActors = encounter.actors and #encounter.actors > 0
    for _, ability in ipairs(encounter.abilities or {}) do
        if not ability.spellIds or #ability.spellIds == 0 then
            score.missingSpellIds = score.missingSpellIds + 1
        end
        if staged and not ability.stageId and not ability.stageIds then
            score.missingStageTags = score.missingStageTags + 1
        end
        if hasActors and not ability.actorId and not ability.actorIds then
            score.missingActorTags = score.missingActorTags + 1
        end
        if not ability.roleText then
            score.missingRoleText = score.missingRoleText + 1
        end
        if not ability.damage and not ability.healing and not ability.impact then
            score.missingDamage = score.missingDamage + 1
        end
    end

    score.value = score.value - score.missingSpellIds * 7 - score.missingStageTags * 5 - score.missingActorTags * 4 - score.missingRoleText * 2 - score.missingDamage
    score.value = math.max(0, math.min(100, score.value))
    if score.missingSpellIds > 0 then
        table.insert(score.notes, tostring(score.missingSpellIds) .. " missing spell ID(s)")
    end
    if score.missingStageTags > 0 then
        table.insert(score.notes, tostring(score.missingStageTags) .. " missing stage tag(s)")
    end
    if score.missingActorTags > 0 then
        table.insert(score.notes, tostring(score.missingActorTags) .. " missing actor tag(s)")
    end
    if score.missingDamage > 0 then
        table.insert(score.notes, tostring(score.missingDamage) .. " missing damage/impact note(s)")
    end
    if #score.notes == 0 then
        table.insert(score.notes, "Data structure is complete for registered fields.")
    end
    return score
end

function Addon:GetEncounterAuditScoreLines(encounter)
    local score = self:GetEncounterAuditScore(encounter)
    local lines = { "Audit score: " .. tostring(score.value) .. "/100" }
    for _, note in ipairs(score.notes) do
        table.insert(lines, note)
    end
    return lines
end

function Addon:GetWeakestEncounterAuditLines(limit)
    local scores = {}
    for _, encounterId in ipairs(self.encounterOrder or {}) do
        local encounter = self:GetEncounter(encounterId)
        if encounter then
            local score = self:GetEncounterAuditScore(encounter)
            table.insert(scores, {
                encounter = encounter,
                score = score,
            })
        end
    end
    table.sort(scores, function(left, right)
        return left.score.value < right.score.value
    end)

    local lines = { "Lowest audit scores:" }
    limit = limit or 5
    for index = 1, math.min(limit, #scores) do
        local entry = scores[index]
        table.insert(lines, entry.encounter.name .. ": " .. tostring(entry.score.value) .. "/100 - " .. table.concat(entry.score.notes, ", "))
    end
    return lines
end

function Addon:IsLiveRecorderEnabled()
    return self:GetSetting("liveRecorder") == true
end

function Addon:IsRecorderIgnoredNpc(npcId, name, flags)
    npcId = tonumber(npcId)
    if not npcId then
        return true
    end
    if self.FindEncounterByNpcId and self:FindEncounterByNpcId(npcId) then
        return false
    end
    if recorderIgnoredNpcIds[npcId] then
        return true
    end
    if isFriendlyOrPlayerControlled(flags) then
        return true
    end

    local normalizedName = normalizeRecorderName(name)
    if normalizedName == "" then
        return false
    end
    for _, pattern in ipairs(recorderIgnoredNpcNamePatterns) do
        if normalizedName:find(pattern, 1, true) then
            return true
        end
    end
    return false
end

function Addon:IsRecorderUnknownNpcCandidate(npcId, name, flags)
    npcId = tonumber(npcId)
    if not npcId then
        return false
    end
    if self.FindEncounterByNpcId and self:FindEncounterByNpcId(npcId) then
        return false
    end
    if self:IsRecorderIgnoredNpc(npcId, name, flags) then
        return false
    end
    return isNpcCombatObject(flags)
end

function Addon:IsRecorderUnknownNpcItem(item)
    if not item then
        return false
    end
    if item.encounterId == nil then
        return false
    end
    return self:IsRecorderUnknownNpcCandidate(item.npcId or item.id, item.name, item.flags or item.sourceFlags or item.destFlags)
end

function Addon:IsRecorderUnknownSpellEvent(event, sourceNpcId, encounter)
    if not event then
        return false
    end
    if not recorderSpellEvents[event.subevent] then
        return false
    end
    local spellId = tonumber(event.spellId)
    if isInvalidRecorderSpell(spellId, event.spellName) then
        return false
    end

    sourceNpcId = tonumber(sourceNpcId)
    if not sourceNpcId then
        return false
    end
    if self:IsRecorderIgnoredNpc(sourceNpcId, event.sourceName, event.sourceFlags) then
        return false
    end
    if not isNpcCombatObject(event.sourceFlags) then
        return false
    end
    if self.FindEncounterByNpcId and self:FindEncounterByNpcId(sourceNpcId) then
        return true
    end
    return encounter ~= nil and self:IsRecorderUnknownNpcCandidate(sourceNpcId, event.sourceName, event.sourceFlags)
end

function Addon:RecorderNpcNameMatchesMappedNpc(npcId, name)
    npcId = tonumber(npcId)
    if not npcId then
        return false
    end
    if not name or tostring(name) == "" then
        return true
    end
    local encounter = self.FindEncounterByNpcId and self:FindEncounterByNpcId(npcId) or nil
    if not encounter then
        return false
    end
    if normalizedNameMatches(name, encounter.name) or normalizedNameMatches(name, encounter.shortName) then
        return true
    end
    for _, actor in ipairs(encounter.actors or {}) do
        if actorHasNpcId(actor, npcId) then
            return normalizedNameMatches(name, actor.name) or normalizedNameMatches(name, actor.shortName)
        end
    end
    return false
end

function Addon:IsRecorderUnknownSpellItem(item)
    if not item then
        return false
    end
    if isInvalidRecorderSpell(item.spellId, item.spellName) then
        return false
    end
    if self.FindEncounterByAbility and self:FindEncounterByAbility(item.spellId) then
        return false
    end
    local sourceNpcId = tonumber(item.sourceNpcId)
    if not sourceNpcId then
        return false
    end
    if self:IsRecorderIgnoredNpc(sourceNpcId, item.sourceName, item.sourceFlags) then
        return false
    end
    if self.FindEncounterByNpcId and self:FindEncounterByNpcId(sourceNpcId) then
        return self:RecorderNpcNameMatchesMappedNpc(sourceNpcId, item.sourceName)
    end
    return item.encounterId ~= nil and self:IsRecorderUnknownNpcCandidate(sourceNpcId, item.sourceName, item.sourceFlags)
end

function Addon:SetLiveRecorderEnabled(enabled)
    self:SetSetting("liveRecorder", enabled == true)
    self.charDB = self.charDB or {}
    self.charDB.liveRecorder = self.charDB.liveRecorder or { events = {}, unknownSpells = {}, unknownNpcs = {} }
    self.charDB.liveRecorder.enabledAt = enabled and (GetTime and GetTime() or 0) or nil
    return self:IsLiveRecorderEnabled()
end

function Addon:ClearLiveRecorder()
    if not self.charDB then
        return
    end
    self.charDB.liveRecorder = { events = {}, unknownSpells = {}, unknownNpcs = {} }
end

function Addon:RecordLiveCombatEvent(event, encounter, ability)
    if not self:IsLiveRecorderEnabled() or not event then
        return
    end
    self.charDB = self.charDB or {}
    local recorder = self.charDB.liveRecorder or { events = {}, unknownSpells = {}, unknownNpcs = {} }
    recorder.events = recorder.events or {}
    recorder.unknownSpells = recorder.unknownSpells or {}
    recorder.unknownNpcs = recorder.unknownNpcs or {}
    self.charDB.liveRecorder = recorder

    local active = nil
    if encounter and (not self.IsEncounterAllowedForAbilityEvent or self:IsEncounterAllowedForAbilityEvent(encounter, event)) then
        active = encounter
    end
    if not active and self.GetValidActiveEncounterForCombatEvent then
        active = self:GetValidActiveEncounterForCombatEvent(event)
    end
    local phaseInfo = active and self.GetEncounterPhaseInfo and self:GetEncounterPhaseInfo() or {}
    local spellId = tonumber(event.spellId)
    local sourceNpcId = Utils.GetNpcIdFromGUID(event.sourceGUID)
    local destNpcId = Utils.GetNpcIdFromGUID(event.destGUID)
    local now = GetTime and GetTime() or event.timestamp or 0

    table.insert(recorder.events, {
        t = now,
        subevent = event.subevent,
        encounterId = active and active.id or nil,
        phase = phaseInfo.phase,
        spellId = spellId,
        spellName = event.spellName,
        sourceName = event.sourceName,
        sourceFlags = event.sourceFlags,
        sourceNpcId = sourceNpcId,
        destName = event.destName,
        destFlags = event.destFlags,
        destNpcId = destNpcId,
        abilityId = ability and ability.id or nil,
    })
    capList(recorder.events, 300)

    if not ability and self:IsRecorderUnknownSpellEvent(event, sourceNpcId, active) then
        local key = recorderUnknownSpellKey(active and active.id, sourceNpcId, spellId)
        local item = recorder.unknownSpells[key] or {
            key = key,
            spellId = spellId,
            spellName = event.spellName,
            count = 0,
            firstSeenAt = now,
        }
        item.count = item.count + 1
        item.lastSeenAt = now
        item.encounterId = item.encounterId or (active and active.id)
        item.phase = phaseInfo.phase or item.phase
        item.sourceName = event.sourceName or item.sourceName
        item.sourceFlags = event.sourceFlags or item.sourceFlags
        item.sourceNpcId = sourceNpcId or item.sourceNpcId
        recorder.unknownSpells[key] = item
    end

    for _, npc in ipairs({ { id = sourceNpcId, name = event.sourceName, flags = event.sourceFlags }, { id = destNpcId, name = event.destName, flags = event.destFlags } }) do
        if active and self:IsRecorderUnknownNpcCandidate(npc.id, npc.name, npc.flags) then
            local item = recorder.unknownNpcs[npc.id] or {
                npcId = npc.id,
                name = npc.name,
                count = 0,
                firstSeenAt = now,
            }
            item.count = item.count + 1
            item.lastSeenAt = now
            item.encounterId = item.encounterId or (active and active.id)
            item.flags = npc.flags or item.flags
            recorder.unknownNpcs[npc.id] = item
        end
    end
end

function Addon:GetRecorderSummaryLines(limit)
    local recorder = self.charDB and self.charDB.liveRecorder or {}
    local lines = {
        "Live recorder: " .. (self:IsLiveRecorderEnabled() and "ON" or "OFF"),
        "Events stored: " .. tostring(#(recorder.events or {})),
    }
    limit = limit or 8

    local unknownSpells = {}
    local ignoredSpells = 0
    for _, item in pairs(recorder.unknownSpells or {}) do
        if self:IsRecorderUnknownSpellItem(item) then
            table.insert(unknownSpells, item)
        else
            ignoredSpells = ignoredSpells + 1
        end
    end
    table.sort(unknownSpells, function(left, right)
        return (left.count or 0) > (right.count or 0)
    end)
    table.insert(lines, "Unknown spell IDs: " .. tostring(#unknownSpells) .. (ignoredSpells > 0 and (" / ignored noise " .. tostring(ignoredSpells)) or ""))
    for index = 1, math.min(limit, #unknownSpells) do
        local item = unknownSpells[index]
        table.insert(lines, tostring(item.spellId) .. " " .. tostring(item.spellName or "") .. " x" .. tostring(item.count or 0) .. " source=" .. tostring(item.sourceName or "unknown") .. " phase=" .. tostring(item.phase or "unknown"))
    end

    local unknownNpcs = {}
    local ignoredNpcs = 0
    for _, item in pairs(recorder.unknownNpcs or {}) do
        if self:IsRecorderUnknownNpcItem(item) then
            table.insert(unknownNpcs, item)
        else
            ignoredNpcs = ignoredNpcs + 1
        end
    end
    table.sort(unknownNpcs, function(left, right)
        return (left.count or 0) > (right.count or 0)
    end)
    table.insert(lines, "Unknown NPC IDs: " .. tostring(#unknownNpcs) .. (ignoredNpcs > 0 and (" / ignored noise " .. tostring(ignoredNpcs)) or ""))
    for index = 1, math.min(4, #unknownNpcs) do
        local item = unknownNpcs[index]
        table.insert(lines, tostring(item.npcId) .. " " .. tostring(item.name or "") .. " x" .. tostring(item.count or 0))
    end
    return lines
end

function Addon:PrintRecorderSummary(limit)
    for _, line in ipairs(self:GetRecorderSummaryLines(limit or 10)) do
        self:Print(line)
    end
end

function Addon:GetModelTuningOverride(encounter, subject)
    if not encounter or not self.charDB or not self.charDB.modelTuningOverrides then
        return nil
    end
    local overrides = self.charDB.modelTuningOverrides[encounter.id]
    return overrides and overrides[getSubjectKey(subject)] or nil
end

function Addon:AdjustCurrentModelTuning(field, delta, encounter)
    encounter = encounter or (self.selectedEncounterId and self:GetEncounter(self.selectedEncounterId)) or self:GetActiveEncounter()
    if not encounter then
        return false, "Open a boss guide first."
    end

    local selectedStage
    local selectedStageId = self.selectedGuidePhase and self.selectedGuidePhase[encounter.id]
    for _, stage in ipairs(self:GetEncounterStages(encounter)) do
        if stage.id == selectedStageId then
            selectedStage = stage
            break
        end
    end
    selectedStage = selectedStage or self:GetEncounterStages(encounter)[1]

    local selectedActor
    local selectedActorId = self.selectedGuideActor and self.selectedGuideActor[encounter.id]
    if selectedActorId then
        selectedActor = self:GetActorById(encounter, selectedActorId)
    end
    local subject = selectedActor or selectedStage
    local key = getSubjectKey(subject)

    self.charDB = self.charDB or {}
    self.charDB.modelTuningOverrides = self.charDB.modelTuningOverrides or {}
    self.charDB.modelTuningOverrides[encounter.id] = self.charDB.modelTuningOverrides[encounter.id] or {}
    local tuning = self.charDB.modelTuningOverrides[encounter.id][key] or {}
    self.charDB.modelTuningOverrides[encounter.id][key] = tuning
    local base = self.GetModelTuning and self:GetModelTuning(encounter, subject) or {}

    delta = tonumber(delta) or 0
    if field == "zoom" or field == "distance" then
        tuning.camDistanceScale = math.max(0.5, math.min(8, tonumber(tuning.camDistanceScale) or tonumber(base.camDistanceScale) or 2.55) + delta)
        return true, "Model distance " .. string.format("%.2f", tuning.camDistanceScale)
    elseif field == "rotate" or field == "rotation" then
        tuning.rotation = (tonumber(tuning.rotation) or tonumber(base.rotation) or 0.32) + delta
        return true, "Model rotation " .. string.format("%.2f", tuning.rotation)
    elseif field == "x" or field == "y" or field == "z" then
        local basePosition = base.position or {}
        tuning.position = tuning.position or { basePosition[1] or basePosition.x or 0, basePosition[2] or basePosition.y or 0, basePosition[3] or basePosition.z or 0 }
        local index = field == "x" and 1 or (field == "y" and 2 or 3)
        tuning.position[index] = (tonumber(tuning.position[index]) or 0) + delta
        return true, "Model " .. field .. " " .. string.format("%.2f", tuning.position[index])
    elseif field == "reset" then
        self.charDB.modelTuningOverrides[encounter.id][key] = nil
        return true, "Model tuning reset for " .. (subject and (subject.name or subject.id) or encounter.name)
    end
    return false, "Usage: /coach model <zoom|rotate|x|y|z|reset> <amount>"
end

local function getPreferredEncounter(addon, encounter)
    if type(encounter) == "string" then
        local found = addon:GetEncounter(encounter) or addon:FindEncounterByAlias(encounter)
        if found then
            return found
        end
        encounter = nil
    end
    if encounter then
        return encounter
    end
    local target = addon.FindEncounterByUnit and addon:FindEncounterByUnit("target") or nil
    if target then
        return target
    end
    local active = addon.GetActiveEncounter and addon:GetActiveEncounter() or nil
    if active then
        return active
    end
    if addon.selectedEncounterId then
        return addon:GetEncounter(addon.selectedEncounterId)
    end
    return nil
end

local function appendSection(lines, title, source, limit)
    table.insert(lines, "")
    table.insert(lines, title)
    local shown = 0
    for _, line in ipairs(source or {}) do
        shown = shown + 1
        if limit and shown > limit then
            table.insert(lines, "+" .. tostring(#source - limit) .. " more.")
            return
        end
        table.insert(lines, tostring(line))
    end
    if shown == 0 then
        table.insert(lines, "No data yet.")
    end
end

local function formatDuration(seconds)
    seconds = tonumber(seconds) or 0
    if seconds >= 90 then
        return tostring(math.floor(seconds / 60 + 0.5)) .. "m"
    end
    return tostring(math.floor(seconds + 0.5)) .. "s"
end

local function recorderItemIsActionable(addon, item, kind)
    if kind == "spell" and addon.IsRecorderUnknownSpellItem then
        return addon:IsRecorderUnknownSpellItem(item)
    elseif kind == "npc" and addon.IsRecorderUnknownNpcItem then
        return addon:IsRecorderUnknownNpcItem(item)
    end
    return item ~= nil
end

local function countMapItems(addon, map, kind)
    local count = 0
    for _, item in pairs(map or {}) do
        if recorderItemIsActionable(addon, item, kind) then
            count = count + 1
        end
    end
    return count
end

local function countIgnoredMapItems(addon, map, kind)
    local count = 0
    for _, item in pairs(map or {}) do
        if not recorderItemIsActionable(addon, item, kind) then
            count = count + 1
        end
    end
    return count
end

local function collectRecorderItems(addon, map, kind)
    local list = {}
    for _, item in pairs(map or {}) do
        if recorderItemIsActionable(addon, item, kind) then
            table.insert(list, item)
        end
    end
    table.sort(list, function(left, right)
        return (left.count or 0) > (right.count or 0)
    end)
    return list
end

local function getSelectedModelSubject(addon, encounter)
    local selectedStage
    local selectedStageId = encounter and addon.selectedGuidePhase and addon.selectedGuidePhase[encounter.id]
    for _, stage in ipairs(addon:GetEncounterStages(encounter)) do
        if stage.id == selectedStageId then
            selectedStage = stage
            break
        end
    end
    selectedStage = selectedStage or addon:GetEncounterStages(encounter)[1]

    local selectedActor
    local selectedActorId = encounter and addon.selectedGuideActor and addon.selectedGuideActor[encounter.id]
    if selectedActorId then
        selectedActor = addon:GetActorById(encounter, selectedActorId)
    end
    return selectedActor or selectedStage, selectedStage, selectedActor
end

local function formatTuningValue(value)
    if value == nil then
        return "default"
    end
    if type(value) == "table" then
        local x = value[1] or value.x or 0
        local y = value[2] or value.y or 0
        local z = value[3] or value.z or 0
        return string.format("%.2f, %.2f, %.2f", tonumber(x) or 0, tonumber(y) or 0, tonumber(z) or 0)
    end
    if type(value) == "number" then
        return string.format("%.2f", value)
    end
    return tostring(value)
end

local function statusForConsumable(status)
    if status.manual then
        return "manual check"
    elseif status.ready then
        return "ready"
    elseif status.count and status.count > 0 then
        return "in bags, cooldown"
    end
    return "missing"
end

local function sortAbilitiesByPriority(addon, abilities)
    table.sort(abilities, function(left, right)
        local leftPriority = addon:GetAlertPriority(left.priority)
        local rightPriority = addon:GetAlertPriority(right.priority)
        if leftPriority == rightPriority then
            return tostring(left.name or left.id) < tostring(right.name or right.id)
        end
        return leftPriority > rightPriority
    end)
end

function Addon:GetRecorderAnalysisLines(limit)
    local recorder = self.charDB and self.charDB.liveRecorder or {}
    local events = recorder.events or {}
    limit = limit or 8

    local lines = {
        "Live recorder: " .. (self:IsLiveRecorderEnabled() and "ON" or "OFF"),
        "Events stored: " .. tostring(#events),
        "Known mechanic events: " .. tostring((function()
            local count = 0
            for _, event in ipairs(events) do
                if event.abilityId then
                    count = count + 1
                end
            end
            return count
        end)()),
        "Unknown spell IDs: " .. tostring(countMapItems(self, recorder.unknownSpells, "spell")) .. " / ignored noise " .. tostring(countIgnoredMapItems(self, recorder.unknownSpells, "spell")),
        "Unknown NPC IDs: " .. tostring(countMapItems(self, recorder.unknownNpcs, "npc")) .. " / ignored noise " .. tostring(countIgnoredMapItems(self, recorder.unknownNpcs, "npc")),
    }

    local unknownSpells = collectRecorderItems(self, recorder.unknownSpells, "spell")
    appendSection(lines, "Top unmapped spells:", {}, nil)
    if #unknownSpells == 0 then
        lines[#lines] = "No unmapped spells recorded."
    else
        table.remove(lines)
        for index = 1, math.min(limit, #unknownSpells) do
            local item = unknownSpells[index]
            table.insert(lines, tostring(item.spellId) .. " " .. tostring(item.spellName or "unknown") .. " x" .. tostring(item.count or 0) .. " source=" .. tostring(item.sourceName or "unknown") .. " phase=" .. tostring(item.phase or "unknown"))
        end
    end

    local unknownNpcs = collectRecorderItems(self, recorder.unknownNpcs, "npc")
    appendSection(lines, "Top unmapped NPCs:", {}, nil)
    if #unknownNpcs == 0 then
        lines[#lines] = "No unmapped NPCs recorded."
    else
        table.remove(lines)
        for index = 1, math.min(5, #unknownNpcs) do
            local item = unknownNpcs[index]
            table.insert(lines, tostring(item.npcId) .. " " .. tostring(item.name or "unknown") .. " x" .. tostring(item.count or 0))
        end
    end

    local recent = {}
    for index = #events, math.max(1, #events - limit + 1), -1 do
        local event = events[index]
        if event then
            local encounter = event.encounterId and self:GetEncounter(event.encounterId)
            local label = tostring(event.subevent or "event") .. " " .. tostring(event.spellName or event.spellId or "")
            table.insert(recent, label .. " / " .. tostring(event.sourceName or "unknown") .. " -> " .. tostring(event.destName or "unknown") .. " / " .. tostring(encounter and encounter.name or event.encounterId or "no boss") .. " / phase " .. tostring(event.phase or "unknown"))
        end
    end
    appendSection(lines, "Recent captured events:", recent, limit)

    table.insert(lines, "")
    table.insert(lines, "Recommended cleanup:")
    if #unknownSpells > 0 then
        table.insert(lines, "Map the highest-count unknown spell to an encounter ability or mark it harmless.")
    end
    if #unknownNpcs > 0 then
        table.insert(lines, "Add missing NPC IDs to the correct encounter actor or boss registration.")
    end
    if #unknownSpells == 0 and #unknownNpcs == 0 then
        table.insert(lines, "Recorder has no mapping gaps. Keep it on during progression pulls.")
    end
    return lines
end

function Addon:GetRaidNightReviewLines(limit)
    local lines = { "Raid Night Review" }
    local history = self.charDB and self.charDB.pullHistory or {}
    local pulls = #history
    local kills = 0
    local wipes = 0
    local recurring = {}

    for _, pull in ipairs(history) do
        if pull.success then
            kills = kills + 1
        else
            wipes = wipes + 1
        end
        for abilityId, data in pairs(pull.avoidable or {}) do
            recurring[abilityId] = recurring[abilityId] or {
                abilityId = abilityId,
                name = data.name or abilityId,
                count = 0,
            }
            recurring[abilityId].count = recurring[abilityId].count + (data.count or 0)
        end
    end

    table.insert(lines, "Tracked pulls: " .. tostring(pulls) .. " / kills: " .. tostring(kills) .. " / wipes: " .. tostring(wipes))
    local latest = history[#history]
    if latest then
        local encounter = latest.encounterId and self:GetEncounter(latest.encounterId)
        table.insert(lines, "Last pull: " .. tostring(encounter and encounter.name or latest.encounterId or "unknown") .. " / " .. (latest.success and "kill" or "wipe") .. " / " .. formatDuration(latest.duration))
    else
        table.insert(lines, "Last pull: none recorded yet.")
    end

    local recurringList = {}
    for _, item in pairs(recurring) do
        table.insert(recurringList, item)
    end
    table.sort(recurringList, function(left, right)
        return (left.count or 0) > (right.count or 0)
    end)

    local recurringLines = {}
    for index = 1, math.min(limit or 5, #recurringList) do
        local item = recurringList[index]
        table.insert(recurringLines, tostring(item.count or 0) .. " repeated avoidable hit(s): " .. tostring(item.name or item.abilityId))
    end
    appendSection(lines, "Repeated problems:", recurringLines, limit or 5)

    appendSection(lines, "Recorder health:", self:GetRecorderSummaryLines(5), 7)
    appendSection(lines, "Weakest encounter data:", self:GetWeakestEncounterAuditLines(5), 6)

    local encounter = getPreferredEncounter(self)
    if encounter then
        appendSection(lines, "Current boss setup:", self:GetAssignmentCoverageLines(encounter, 5), 6)
    end

    table.insert(lines, "")
    table.insert(lines, "Next pull actions:")
    if not self:IsLiveRecorderEnabled() then
        table.insert(lines, "Turn on live recorder before progression so unknown spell/NPC signals are captured.")
    end
    if recurringList[1] then
        table.insert(lines, "Brief the raid on " .. tostring(recurringList[1].name or recurringList[1].abilityId) .. " before the next pull.")
    end
    if encounter then
        local coverage = self:GetAssignmentCoverage(encounter)
        if coverage.missing > 0 then
            table.insert(lines, "Fill " .. tostring(coverage.missing) .. " missing assignment coverage item(s) for " .. encounter.name .. ".")
        else
            table.insert(lines, "Use the pull plan for " .. encounter.name .. " as the next ready check script.")
        end
    else
        table.insert(lines, "Select or target a boss to get a specific pull plan.")
    end
    return lines
end

function Addon:PrintRaidNightReview(limit)
    for _, line in ipairs(self:GetRaidNightReviewLines(limit or 6)) do
        self:Print(line)
    end
end

function Addon:GetPullPlanLines(encounter, limit)
    encounter = getPreferredEncounter(self, encounter)
    if not encounter then
        return { "No supported boss selected. Target a supported boss or open a guide first." }
    end

    limit = limit or 6
    local context = self:BuildPlayerContext(encounter)
    local confidence = self:GetEncounterConfidence(encounter)
    local selectedStrategy = self:GetSelectedStrategy(encounter.id) or encounter.defaultStrategy or "default"
    local profile = self:GetStrategyProfile(selectedStrategy)
    local lines = {
        "Pull Plan: " .. encounter.name,
        "Raid: " .. tostring(encounter.raidName or encounter.raidId or "unknown"),
        "Strategy: " .. tostring(profile and profile.name or selectedStrategy),
        "Signal: " .. tostring(confidence.label) .. " / phase " .. tostring(confidence.phaseLabel or "unknown"),
    }

    appendSection(lines, "Your job:", self:GetMyJobSummaryLines(encounter, context, nil, nil, limit), limit)

    local consumableLines = {}
    for _, status in ipairs(self:GetEncounterConsumableStatuses(encounter)) do
        table.insert(consumableLines, status.label .. ": " .. statusForConsumable(status))
    end
    if #consumableLines == 0 then
        table.insert(consumableLines, "No boss-specific consumables registered.")
    end
    appendSection(lines, "Consumables:", consumableLines, limit)

    appendSection(lines, "Assignment coverage:", self:GetAssignmentCoverageLines(encounter, limit), limit + 1)
    appendSection(lines, "Phase order:", self:GetPhaseTimelineLines(encounter), limit)

    local abilities = self.Utils.CopyTable(encounter.abilities or {})
    sortAbilitiesByPriority(self, abilities)
    local mechanicLines = {}
    for index = 1, math.min(limit, #abilities) do
        local ability = abilities[index]
        local detail = ability.name .. " - " .. self:GetSpellDuringText(ability, context)
        local damage = self:GetSpellDamageText(ability)
        if damage and damage ~= "" then
            detail = detail .. " / " .. damage
        end
        detail = detail .. " / " .. self:FormatSpellTiming(encounter, ability)
        table.insert(mechanicLines, detail)
    end
    appendSection(lines, "Top mechanics:", mechanicLines, limit)

    local wipeLines = {}
    for _, ability in ipairs(abilities) do
        if self:GetAlertPriority(ability.priority) >= 90 then
            table.insert(wipeLines, ability.deathExplanation or (ability.name .. ": late personal response can kill players."))
            if #wipeLines >= 4 then
                break
            end
        end
    end
    appendSection(lines, "What wipes the pull:", wipeLines, 4)
    return lines
end

function Addon:PrintPullPlan(encounter)
    for _, line in ipairs(self:GetPullPlanLines(encounter, 8)) do
        self:Print(line)
    end
end

function Addon:ReplayEncounterTransitions(encounterQuery)
    local encounter = type(encounterQuery) == "table" and encounterQuery or nil
    if not encounter and encounterQuery and encounterQuery ~= "" then
        encounter = self:FindEncounterByAlias(encounterQuery)
    end
    encounter = getPreferredEncounter(self, encounter)
    if not encounter then
        self:Print("Usage: /coach transitions <boss>")
        return false
    end

    local stages = self:GetEncounterStages(encounter)
    if not stages or #stages == 0 then
        self:Print(encounter.name .. " has no registered phase transitions to replay.")
        return false
    end

    self:SetActiveEncounter(encounter.id)
    self:SetEncounterPhase(stages[1].id, "transition replay reset")
    self.charDB = self.charDB or {}
    self.charDB.transitionReplayHistory = self.charDB.transitionReplayHistory or {}
    table.insert(self.charDB.transitionReplayHistory, {
        encounterId = encounter.id,
        startedAt = GetTime and GetTime() or 0,
        stages = #stages,
    })
    capList(self.charDB.transitionReplayHistory, 20)

    self:Print("Transition replay: " .. encounter.name .. " (" .. tostring(#stages) .. " stages)")
    for index, stage in ipairs(stages) do
        local replayIndex = index
        local replayStage = stage
        if self.RecordExternalTimer then
            self:RecordExternalTimer("TRC Replay", encounter.id, nil, "Stage " .. tostring(replayIndex) .. ": " .. tostring(replayStage.shortName or replayStage.name or replayStage.id), replayIndex * 3)
        end
        local function applyStage()
            Addon:ApplyEncounterPhase(encounter, replayStage.id, "transition replay: " .. tostring(replayStage.name or replayStage.id))
            Addon.selectedGuidePhase = Addon.selectedGuidePhase or {}
            Addon.selectedGuidePhase[encounter.id] = replayStage.id
            Addon:Print(tostring(replayIndex) .. ". " .. tostring(replayStage.name or replayStage.id) .. (replayStage.summary and (" - " .. replayStage.summary) or ""))
            if Addon.ShowMinimalCombatStatus then
                Addon:ShowMinimalCombatStatus(encounter)
            end
            if Addon.RefreshBossGuide then
                Addon:RefreshBossGuide({ scroll = 0 })
            end
        end
        if C_Timer and C_Timer.After then
            C_Timer.After((replayIndex - 1) * 1.2, applyStage)
        else
            applyStage()
        end
    end
    return true
end

function Addon:GetModelCalibrationLines(encounter)
    encounter = getPreferredEncounter(self, encounter)
    if not encounter then
        return { "Open a boss guide first." }
    end

    local subject, selectedStage, selectedActor = getSelectedModelSubject(self, encounter)
    local tuning = self.GetModelTuning and self:GetModelTuning(encounter, subject) or {}
    local override = self:GetModelTuningOverride(encounter, subject)
    local subjectName = subject and (subject.name or subject.id) or encounter.name
    return {
        "Boss: " .. encounter.name,
        "Subject: " .. tostring(subjectName),
        "Stage: " .. tostring(selectedStage and selectedStage.name or "default"),
        "Actor: " .. tostring(selectedActor and selectedActor.name or "none"),
        "Saved override: " .. (override and "yes" or "no"),
        "Distance: " .. formatTuningValue(tuning.camDistanceScale),
        "Portrait zoom: " .. formatTuningValue(tuning.portraitZoom),
        "Rotation: " .. formatTuningValue(tuning.rotation or tuning.facing),
        "Position: " .. formatTuningValue(tuning.position),
        "Use the buttons here or /coach model <zoom|rotate|x|y|z|reset> <amount>.",
    }
end

function Addon:PrintModelCalibration(encounter)
    for _, line in ipairs(self:GetModelCalibrationLines(encounter)) do
        self:Print(line)
    end
end

function Addon:GetBossQualityBadges(encounter)
    local badges = {}
    if not encounter then
        return badges
    end

    local score = self:GetEncounterAuditScore(encounter)
    local auditState = score.value >= 90 and "expanded" or (score.value >= 70 and "selected" or "danger")
    table.insert(badges, {
        label = "Audit " .. tostring(score.value),
        state = auditState,
        tooltip = table.concat(score.notes, "\n"),
    })

    local stages = self:GetEncounterStages(encounter)
    local rules = self:GetEncounterPhaseRules(encounter)
    if stages and #stages > 1 then
        table.insert(badges, {
            label = rules and "Phase Map" or "Manual Phase",
            state = rules and "expanded" or "selected",
            tooltip = rules and "Combat-log or health rules can auto-select major stages." or "Stages exist, but this fight still needs more automatic phase rules.",
        })
    else
        table.insert(badges, {
            label = "Single Stage",
            state = "muted",
            tooltip = "No multi-stage phase model is registered for this boss.",
        })
    end

    local damageState = score.missingDamage == 0 and "expanded" or (score.missingDamage <= 3 and "selected" or "danger")
    table.insert(badges, {
        label = score.missingDamage == 0 and "Damage OK" or "Damage Gaps",
        state = damageState,
        tooltip = tostring(score.missingDamage) .. " mechanic(s) still need damage, healing, or impact notes.",
    })

    local coverage = self:GetAssignmentCoverage(encounter)
    local assignmentLabel = coverage.total == 0 and "No Assign" or (coverage.missing == 0 and "Assign OK" or ("Assign " .. tostring(coverage.missing)))
    table.insert(badges, {
        label = assignmentLabel,
        state = coverage.total == 0 and "muted" or (coverage.missing == 0 and "expanded" or "danger"),
        tooltip = tostring(coverage.covered) .. "/" .. tostring(coverage.total) .. " assignment-gated mechanics covered.",
    })

    local validation = self:GetContentValidation(encounter.id, "encounter")
    local validationStatus = validation and validation.status or nil
    local validated = validationStatus and (validationStatus:find("test", 1, true) or validationStatus:find("valid", 1, true) or validationStatus:find("verified", 1, true))
    table.insert(badges, {
        label = validated and "Live Tested" or "Needs Test",
        state = validated and "expanded" or "muted",
        tooltip = validation and (validation.status .. (validation.note ~= "" and ("\n" .. validation.note) or "")) or "No local validation note saved for this encounter.",
    })

    local recorder = self.charDB and self.charDB.liveRecorder or {}
    table.insert(badges, {
        label = self:IsLiveRecorderEnabled() and "Recorder On" or (#(recorder.events or {}) > 0 and "Data Logs" or "Recorder Off"),
        state = self:IsLiveRecorderEnabled() and "selected" or (#(recorder.events or {}) > 0 and "expanded" or "muted"),
        tooltip = tostring(#(recorder.events or {})) .. " live recorder events stored.",
    })
    return badges
end

function Addon:GetPrePullManualCheck(checkId, encounter)
    encounter = getPreferredEncounter(self, encounter)
    if not self.charDB or not encounter or not checkId then
        return false
    end
    self.charDB.prePullChecks = self.charDB.prePullChecks or {}
    local checks = self.charDB.prePullChecks[encounter.id] or {}
    return checks[checkId] == true
end

function Addon:TogglePrePullManualCheck(checkId, encounter)
    encounter = getPreferredEncounter(self, encounter)
    if not self.charDB or not encounter or not checkId then
        return false
    end
    self.charDB.prePullChecks = self.charDB.prePullChecks or {}
    self.charDB.prePullChecks[encounter.id] = self.charDB.prePullChecks[encounter.id] or {}
    local checks = self.charDB.prePullChecks[encounter.id]
    checks[checkId] = not checks[checkId]
    return checks[checkId]
end

function Addon:GetPrePullChecklistItems(encounter)
    encounter = getPreferredEncounter(self, encounter)
    local context = self:BuildPlayerContext(encounter)
    local items = {}

    table.insert(items, {
        id = "role",
        label = "Player role",
        state = context.mainRole and "expanded" or "danger",
        detail = "Role: " .. tostring(context.mainRoleLabel or "unknown") .. " / encounter role: " .. tostring(context.encounterRole or "None") .. " / position: " .. tostring((context.position ~= "" and context.position) or "not set"),
        action = "settings",
        actionText = "Edit",
    })

    if encounter then
        local coverage = self:GetAssignmentCoverage(encounter)
        table.insert(items, {
            id = "assignments",
            label = "Assignment coverage",
            state = coverage.total == 0 and "muted" or (coverage.missing == 0 and "expanded" or "danger"),
            detail = tostring(coverage.covered) .. "/" .. tostring(coverage.total) .. " assignment-gated mechanics covered.",
            action = "assign",
            actionText = "Assign",
        })

        local selectedStrategy = self:GetSelectedStrategy(encounter.id) or encounter.defaultStrategy or "default"
        local profile = self:GetStrategyProfile(selectedStrategy)
        table.insert(items, {
            id = "strategy",
            label = "Strategy profile",
            state = "selected",
            detail = tostring(profile and profile.name or selectedStrategy),
            action = "strategy",
            actionText = "Open",
        })

        local missingConsumables = 0
        local consumableParts = {}
        for _, status in ipairs(self:GetEncounterConsumableStatuses(encounter)) do
            local ready = statusForConsumable(status)
            if ready == "missing" then
                missingConsumables = missingConsumables + 1
            end
            table.insert(consumableParts, status.label .. " " .. ready)
        end
        table.insert(items, {
            id = "consumables",
            label = "Consumables",
            state = missingConsumables > 0 and "danger" or "expanded",
            detail = #consumableParts > 0 and table.concat(consumableParts, "; ") or "No boss-specific consumables registered.",
            action = "keys",
            actionText = "Items",
        })

        local score = self:GetEncounterAuditScore(encounter)
        table.insert(items, {
            id = "data_confidence",
            label = "Data confidence",
            state = score.value >= 90 and "expanded" or (score.value >= 70 and "selected" or "danger"),
            detail = "Audit " .. tostring(score.value) .. "/100: " .. table.concat(score.notes, ", "),
            action = "diagnostics",
            actionText = "Audit",
        })

        table.insert(items, {
            id = "pull_plan",
            label = "Pull plan",
            state = "selected",
            detail = "Open the single-page script for ready check, phase order, assignments, and wipe risks.",
            action = "pullplan",
            actionText = "Plan",
        })

        table.insert(items, {
            id = "fatal_brief",
            label = "Fatal mechanic briefed",
            state = self:GetPrePullManualCheck("fatal_brief", encounter) and "expanded" or "muted",
            detail = "Manual check: call the top personal survival mechanic before the pull timer.",
            action = "toggle",
            actionText = self:GetPrePullManualCheck("fatal_brief", encounter) and "Done" or "Mark",
        })

        table.insert(items, {
            id = "ready_call",
            label = "Pull call ready",
            state = self:GetPrePullManualCheck("ready_call", encounter) and "expanded" or "muted",
            detail = "Manual check: assignments called, pull timer requested, and questions handled.",
            action = "toggle",
            actionText = self:GetPrePullManualCheck("ready_call", encounter) and "Done" or "Mark",
        })
    else
        table.insert(items, {
            id = "boss",
            label = "Boss detection",
            state = "danger",
            detail = "No supported boss selected. Target a boss or open a guide before pull.",
            action = "guide",
            actionText = "Book",
        })
    end

    table.insert(items, {
        id = "recorder",
        label = "Live recorder",
        state = self:IsLiveRecorderEnabled() and "selected" or "muted",
        detail = self:IsLiveRecorderEnabled() and "Capturing unknown spell and NPC signals this pull." or "Off. Turn on during progression to improve the data set.",
        action = "recorder",
        actionText = self:IsLiveRecorderEnabled() and "Review" or "Turn On",
    })
    return items
end

function Addon:BuildMinimalCombatStatus(encounter)
    if self:GetSetting("minimalCombatMode") == false then
        return nil
    end
    encounter = getPreferredEncounter(self, encounter)
    if not encounter then
        return nil
    end

    local context = self:BuildPlayerContext(encounter)
    local confidence = self:GetEncounterConfidence(encounter)
    local timeline = self:GetTimelineForPlayer(encounter, context)
    local jobs = self:GetMyJobSummaryLines(encounter, context, nil, nil, 4)
    local nextText = timeline[1] and ("Next: " .. tostring(timeline[1].text) .. " in " .. tostring(timeline[1].seconds or "?") .. "s") or "No immediate timer. Hold assignment."
    local hint = jobs[2] or jobs[1] or "Follow your saved role and encounter assignment."
    return {
        id = "minimal_status:" .. encounter.id .. ":" .. tostring(confidence.phaseLabel or "unknown"),
        encounterId = encounter.id,
        priority = "info",
        mainText = encounter.name .. " - " .. tostring(confidence.phaseLabel or "Phase"),
        detailText = nextText,
        classHint = hint,
        reason = "minimal combat status",
        duration = 5,
        cooldown = 1,
        silent = true,
        minimal = true,
    }
end

function Addon:ShowMinimalCombatStatus(encounter)
    local alert = self:BuildMinimalCombatStatus(encounter)
    if not alert then
        return false
    end
    return self:SubmitAlert(alert)
end
