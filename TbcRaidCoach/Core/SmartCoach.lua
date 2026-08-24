local ADDON_NAME, ns = ...
local Addon = TbcRaidCoach

local personalEvents = {
    SPELL_AURA_APPLIED = true,
    SPELL_AURA_APPLIED_DOSE = true,
    SPELL_DAMAGE = true,
    SPELL_PERIODIC_DAMAGE = true,
    SPELL_MISSED = true,
    SPELL_PERIODIC_MISSED = true,
}

local assignmentEvents = {
    SPELL_CAST_START = true,
    SPELL_CAST_SUCCESS = true,
    SPELL_AURA_APPLIED = true,
}

local analyticsEvidenceEvents = {
    SPELL_CAST_START = true,
    SPELL_CAST_SUCCESS = true,
    SPELL_INTERRUPT = true,
    SPELL_DISPEL = true,
    SPELL_STOLEN = true,
    SPELL_AURA_BROKEN = true,
    SPELL_AURA_BROKEN_SPELL = true,
}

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

local function isPlayerDeath(destGUID, destFlags)
    if UnitGUID and destGUID and destGUID == UnitGUID("player") then
        return true
    end
    return hasCombatLogFlag(destFlags, COMBATLOG_OBJECT_TYPE_PLAYER)
end

local function listContainsNumber(list, value)
    value = tonumber(value)
    if type(list) ~= "table" or not value then
        return false
    end
    for _, item in ipairs(list) do
        if tonumber(item) == value then
            return true
        end
    end
    return false
end

local function normalizedName(name)
    name = tostring(name or ""):lower()
    name = name:gsub("%s+", " ")
    name = name:gsub("^%s+", "")
    name = name:gsub("%s+$", "")
    return name
end

local function isActiveEncounterBossDeath(encounter, destGUID, destName)
    if not encounter then
        return false
    end

    local utils = Addon and Addon.Utils
    local destNpcId = utils and utils.GetNpcIdFromGUID and utils.GetNpcIdFromGUID(destGUID) or nil
    if encounter.killNpcIds and listContainsNumber(encounter.killNpcIds, destNpcId) then
        return true
    end

    if destName and encounter.name and normalizedName(destName) == normalizedName(encounter.name) then
        return true
    end

    if not encounter.killNpcIds and #(encounter.npcIds or {}) == 1 and listContainsNumber(encounter.npcIds, destNpcId) then
        return true
    end

    return false
end

local function clearLiveEncounterSurfaces(addon, encounter)
    addon.currentAlert = nil
    if addon.ClearEncounterTimers then
        addon:ClearEncounterTimers(encounter)
    end
    if addon.EndHealerMonitorPull then
        addon:EndHealerMonitorPull()
    end
    if addon.ClearActiveEncounter then
        addon:ClearActiveEncounter()
    end
    if addon.RefreshContextDock then
        addon:RefreshContextDock()
    end
    if addon.RefreshLiveTimelineBar then
        addon:RefreshLiveTimelineBar()
    end
    if addon.RefreshRaidLeadTimelineOverlay then
        addon:RefreshRaidLeadTimelineOverlay()
    end
    if addon.RefreshEncounterTimerBars then
        addon:RefreshEncounterTimerBars()
    end
    if addon.RefreshHealerManaPanel then
        addon:RefreshHealerManaPanel()
    end
end

local function formatSeconds(seconds)
    seconds = tonumber(seconds or 0) or 0
    if seconds <= 0 then
        return "ready"
    end
    return string.format("%.0fs", seconds)
end

local function shouldSuppressStandaloneOverlay(addon, alert)
    if not alert then
        return false
    end
    if alert.suppressAlertOverlay then
        return true
    end
    return alert.reason == "timer_countdown" and addon.GetSetting and addon:GetSetting("showEncounterTimerBars") ~= false
end

local function getRoleText(ability, context)
    if not ability or not ability.roleText or not context then
        return nil
    end

    if context.mainRole and ability.roleText[context.mainRole] then
        return ability.roleText[context.mainRole]
    end

    local encounterRoleKey = Addon.Utils.NormalizeKey(context.encounterRole or "")
    if encounterRoleKey ~= "" and ability.roleText[encounterRoleKey] then
        return ability.roleText[encounterRoleKey]
    end

    if context.encounterRole and ability.roleText[context.encounterRole] then
        return ability.roleText[context.encounterRole]
    end

    return nil
end

function Addon:BuildAbilityAlert(encounter, ability, context, event)
    local detailLevel = context.detailLevel or "new"
    local mainText = ability.normalText or ability.name
    local confidence = self:GetMechanicConfidence(encounter.id, ability.id)

    if self:GetSetting("adaptiveLearning") and detailLevel == "new" and confidence == "comfortable" and ability.normalText then
        mainText = ability.normalText
    elseif self:GetSetting("adaptiveLearning") and detailLevel == "normal" and confidence == "comfortable" and ability.expertText then
        mainText = ability.expertText
    elseif detailLevel == "new" and ability.newPlayerText then
        mainText = ability.newPlayerText
    elseif detailLevel == "expert" and ability.expertText then
        mainText = ability.expertText
    end

    local roleText = getRoleText(ability, context)
    if roleText and detailLevel ~= "expert" then
        mainText = roleText
    end

    local classHint = nil
    if self:GetSetting("classTips") then
        classHint = self:GetClassMechanicTip(context.classFileName, ability)
    end

    local alertId = encounter.id .. ":" .. ability.id
    return {
        id = alertId,
        encounterId = encounter.id,
        encounterName = encounter.name,
        abilityId = ability.id,
        abilityName = ability.name,
        spellId = event and event.spellId,
        priority = ability.priority or "info",
        mainText = mainText,
        detailText = ability.name,
        classHint = classHint,
        duration = ability.duration or 4,
        sound = ability.sound or "RaidWarning",
        chatText = ability.chatText or ability.normalText or ability.name,
        reason = self:BuildAlertReason(ability, context, event),
        confidence = confidence,
        event = event,
    }
end

function Addon:BuildAlertReason(ability, context, event)
    local parts = {}
    if event and event.affectsPlayer then
        table.insert(parts, "the combat log event targeted you")
    end
    if self:PlayerHasAbilityDebuff(context, ability) then
        table.insert(parts, "you have " .. ability.name)
    end
    if self:IsAssignedToAbility(context, ability) then
        table.insert(parts, "your assignment matches this mechanic")
    end
    if context.healthPercent and context.healthPercent < 45 then
        table.insert(parts, "your health is below 45%")
    end
    if #parts == 0 then
        table.insert(parts, "this mechanic is relevant to your current role")
    end
    return table.concat(parts, ", ")
end

function Addon:BuildSurvivalAlert(context)
    if not context or not context.inCombat or context.healthPercent > 35 then
        return nil
    end

    local mainText = "Use a survival item now"
    local classData = self.ClassData and self.ClassData[context.classFileName]
    local classHint = classData and classData.survival or nil

    if context.healthstoneReady then
        mainText = "Use Healthstone now"
    elseif context.potionReady then
        mainText = "Use healing potion now"
    end

    return {
        id = "survival:low_health",
        priority = "survival",
        mainText = mainText,
        detailText = "Low health",
        classHint = classHint,
        duration = 4,
        sound = "RaidWarning",
        reason = "your health is below 35%",
    }
end

function Addon:ShouldCoachAbilityEvent(ability, context, event)
    if not ability or not context or not event then
        return false
    end

    if event.affectsPlayer and personalEvents[event.subevent] then
        return true
    end

    if self:PlayerHasAbilityDebuff(context, ability) then
        return true
    end

    if assignmentEvents[event.subevent] and self:IsAssignedToAbility(context, ability) then
        return true
    end

    if self:ShouldShowGeneralAlerts() and (ability.priority == "role_warning" or ability.priority == "assigned_due") then
        return true
    end

    return false
end

function Addon:SubmitAlert(alert)
    if not alert then
        return false
    end

    if alert.encounterId and not alert.allowOutOfContext and self.IsEncounterAllowedForLiveSurface and not self:IsEncounterAllowedForLiveSurface(alert.encounterId) then
        return false
    end

    if self:IsAlertOnCooldown(alert.id, alert.cooldown or 2) then
        return false
    end

    if not self:CanReplaceCurrentAlert(alert) then
        return false
    end

    local now = GetTime and GetTime() or 0
    alert.startedAt = now
    alert.expiresAt = now + (alert.duration or 4)
    self.currentAlert = alert
    self:MarkAlertCooldown(alert.id)

    self:RecordTrustEvent({
        type = "alert",
        encounterId = alert.encounterId,
        abilityId = alert.abilityId,
        text = alert.mainText,
        reason = alert.reason,
        priority = alert.priority,
    })

    if alert.encounterId and alert.abilityId then
        self:RecordMechanicSeen(alert.encounterId, alert.abilityId)
    end

    local shownInTimerPanel = self.ShowEncounterTimerWarning and self:ShowEncounterTimerWarning(alert) == true
    local suppressStandaloneOverlay = shouldSuppressStandaloneOverlay(self, alert)
    if suppressStandaloneOverlay then
        if self.currentAlert == alert then
            self.currentAlert = nil
        end
        if self.HideAlertOverlay then
            self:HideAlertOverlay()
        end
    elseif not shownInTimerPanel and self.ShowAlertOverlay then
        self:ShowAlertOverlay(alert)
    end

    if self.PulseProtectedAction then
        if alert.protectedActionKey then
            self:PulseProtectedAction(alert.protectedActionKey, alert.duration or 4)
        end
        if alert.protectedActionKeys then
            self:PulseProtectedAction(alert.protectedActionKeys, alert.duration or 4)
        end
    end

    self:MaybeSendPersonalSay(alert)
    return true
end

function Addon:MaybeSendPersonalSay(alert)
    if not alert or not self:GetSetting("autoSay") then
        return
    end

    if alert.suppressAutoSay then
        return
    end

    if self:GetSetting("autoSayNewPlayerOnly") and not self:IsNewPlayerMode() then
        return
    end

    if not SendChatMessage or not UnitAffectingCombat or not UnitAffectingCombat("player") then
        return
    end

    if alert.priority ~= "personal_lethal" and alert.priority ~= "personal_danger" then
        return
    end

    SendChatMessage(alert.chatText or alert.abilityName or "Mechanic on me", "SAY")
end

function Addon:EvaluateCurrentState(encounter)
    local context = self:BuildPlayerContext(encounter)
    encounter = encounter or context.activeEncounter

    local survivalAlert = self:BuildSurvivalAlert(context)
    if survivalAlert then
        self:SubmitAlert(survivalAlert)
        return survivalAlert
    end

    if encounter then
        for _, ability in ipairs(encounter.abilities or {}) do
            if self:PlayerHasAbilityDebuff(context, ability) then
                local alert = self:BuildAbilityAlert(encounter, ability, context, {
                    subevent = "UNIT_AURA",
                    affectsPlayer = true,
                })
                self:SubmitAlert(alert)
                return alert
            end
        end
    end

    return nil
end

function Addon:HandleCombatLogEvent(timestamp, subevent, hideCaster, sourceGUID, sourceName, sourceFlags, sourceRaidFlags, destGUID, destName, destFlags, destRaidFlags, ...)
    local args = { ... }
    local spellId, spellName, spellSchool, amount, overhealing, resisted, blocked, absorbed, critical, glancing, crushing, environmentalType
    local extraSpellId, extraSpellName, extraSpellSchool, auraType
    local damageEvent = subevent == "SWING_DAMAGE" or subevent == "SPELL_DAMAGE" or subevent == "SPELL_PERIODIC_DAMAGE" or subevent == "RANGE_DAMAGE"
    local healEvent = subevent == "SPELL_HEAL" or subevent == "SPELL_PERIODIC_HEAL"
    if subevent == "SWING_DAMAGE" then
        amount = args[1]
        resisted = args[4]
        blocked = args[5]
        absorbed = args[6]
        critical = args[7]
        glancing = args[8]
        crushing = args[9]
        spellName = "Melee"
    elseif damageEvent then
        spellId = args[1]
        spellName = args[2]
        spellSchool = args[3]
        amount = args[4]
        resisted = args[7]
        blocked = args[8]
        absorbed = args[9]
        critical = args[10]
        glancing = args[11]
        crushing = args[12]
    elseif healEvent then
        spellId = args[1]
        spellName = args[2]
        spellSchool = args[3]
        amount = args[4]
        overhealing = args[5]
        absorbed = args[6]
        critical = args[7]
    elseif subevent == "ENVIRONMENTAL_DAMAGE" then
        environmentalType = args[1]
        spellName = environmentalType
        amount = args[2]
        resisted = args[5]
        blocked = args[6]
        absorbed = args[7]
        critical = args[8]
        glancing = args[9]
        crushing = args[10]
    elseif subevent == "SPELL_INTERRUPT" or subevent == "SPELL_DISPEL" or subevent == "SPELL_STOLEN" or subevent == "SPELL_AURA_BROKEN_SPELL" then
        spellId = args[1]
        spellName = args[2]
        spellSchool = args[3]
        extraSpellId = args[4]
        extraSpellName = args[5]
        extraSpellSchool = args[6]
        auraType = args[7]
    elseif subevent == "SPELL_AURA_BROKEN" then
        spellId = args[1]
        spellName = args[2]
        spellSchool = args[3]
        auraType = args[4]
    else
        spellId = args[1]
        spellName = args[2]
        spellSchool = args[3]
    end
    local playerGUID = UnitGUID and UnitGUID("player") or nil
    local affectsPlayer = playerGUID and destGUID == playerGUID
    local rawEvent = {
        timestamp = timestamp,
        subevent = subevent,
        sourceGUID = sourceGUID,
        sourceName = sourceName,
        sourceFlags = sourceFlags,
        sourceRaidFlags = sourceRaidFlags,
        destGUID = destGUID,
        destName = destName,
        destFlags = destFlags,
        destRaidFlags = destRaidFlags,
        spellId = spellId,
        spellName = spellName,
        spellSchool = spellSchool,
        extraSpellId = extraSpellId,
        extraSpellName = extraSpellName,
        extraSpellSchool = extraSpellSchool,
        auraType = auraType,
        amount = amount,
        overhealing = overhealing,
        resisted = resisted,
        blocked = blocked,
        absorbed = absorbed,
        critical = critical,
        glancing = glancing,
        crushing = crushing,
        environmentalType = environmentalType,
        damageEvent = damageEvent,
        healEvent = healEvent,
        affectsPlayer = affectsPlayer,
    }

    if self.HandleMechanicCalibrationCombatLog then
        self:HandleMechanicCalibrationCombatLog(rawEvent)
    end
    if self.HandleHealerMonitorCombatEvent then
        self:HandleHealerMonitorCombatEvent(rawEvent)
    end

    if subevent == "UNIT_DIED" then
        if self.RecordRaidMemoryMobKill then
            self:RecordRaidMemoryMobKill(destGUID, destName)
        end
        local activeEncounter = self:GetActiveEncounter()
        if activeEncounter and self.UpdatePhaseFromCombatLog then
            local phaseChanged = self:UpdatePhaseFromCombatLog(activeEncounter, nil, {
                subevent = subevent,
                destGUID = destGUID,
                destName = destName,
            })
            if phaseChanged and self.ShowMinimalCombatStatus then
                self:ShowMinimalCombatStatus(activeEncounter)
            end
        end
        if activeEncounter and isActiveEncounterBossDeath(activeEncounter, destGUID, destName) then
            clearLiveEncounterSurfaces(self, activeEncounter)
            return
        end
        if activeEncounter and self.ProcessEncounterTimerTrigger then
            local utils = self.Utils or Addon.Utils
            local npcId = utils and utils.GetNpcIdFromGUID and utils.GetNpcIdFromGUID(destGUID) or nil
            self:ProcessEncounterTimerTrigger(activeEncounter, {
                kind = "combat",
                subevent = subevent,
                npcId = npcId,
                destName = destName,
            })
        end
        if not isPlayerDeath(destGUID, destFlags) then
            return
        end
        self:RecordPullDeath(destName, destGUID)
        return
    end

    if affectsPlayer and (subevent == "SPELL_DAMAGE" or subevent == "SPELL_PERIODIC_DAMAGE" or subevent == "RANGE_DAMAGE") then
        self:RecordDamageEvent({
            spellId = spellId,
            spellName = spellName,
            sourceName = sourceName,
            amount = amount,
            subevent = subevent,
        })
    end
    if self.RecordRaidDamageWindowEvent and (subevent == "SPELL_DAMAGE" or subevent == "SPELL_PERIODIC_DAMAGE" or subevent == "RANGE_DAMAGE") then
        self:RecordRaidDamageWindowEvent({
            spellId = spellId,
            spellName = spellName,
            sourceName = sourceName,
            destName = destName,
            amount = amount,
            subevent = subevent,
        })
    end
    if self.RecordCooldownUsage then
        self:RecordCooldownUsage(timestamp, subevent, sourceName, destName, spellId, spellName)
    end

    if self.RecordPullAnalyticsEvent and (damageEvent or healEvent or analyticsEvidenceEvents[subevent]) then
        self:RecordPullAnalyticsEvent({
            timestamp = timestamp,
            subevent = subevent,
            sourceGUID = sourceGUID,
            sourceName = sourceName,
            sourceFlags = sourceFlags,
            destGUID = destGUID,
            destName = destName,
            destFlags = destFlags,
            spellId = spellId,
            spellName = spellName,
            spellSchool = spellSchool,
            extraSpellId = extraSpellId,
            extraSpellName = extraSpellName,
            extraSpellSchool = extraSpellSchool,
            auraType = auraType,
            amount = amount,
            overhealing = overhealing,
            resisted = resisted,
            blocked = blocked,
            absorbed = absorbed,
            critical = critical,
            glancing = glancing,
            crushing = crushing == true,
            damageEvent = damageEvent,
            healEvent = healEvent,
        })
    end

    if not spellId then
        if self.RecordLiveCombatEvent then
            self:RecordLiveCombatEvent(rawEvent, nil, nil)
        end
        return
    end

    local encounter, ability
    if self.FindEncounterByCombatEventAbility then
        encounter, ability = self:FindEncounterByCombatEventAbility(spellId, rawEvent)
    else
        encounter, ability = self:FindEncounterByAbility(spellId)
    end
    if self.RecordLiveCombatEvent then
        self:RecordLiveCombatEvent(rawEvent, encounter, ability)
    end
    if not encounter or not ability then
        return
    end

    if subevent == "SPELL_DAMAGE" or subevent == "SPELL_PERIODIC_DAMAGE" or subevent == "RANGE_DAMAGE" then
        self:RecordPullDamage(encounter, ability, destName, amount)
    end

    local activeEncounter = self:GetActiveEncounter()
    if not activeEncounter or activeEncounter.id ~= encounter.id then
        self:SetActiveEncounter(encounter.id)
    end

    local context = self:BuildPlayerContext(encounter)
    local event = rawEvent
    event.affectsPlayer = affectsPlayer or destName == context.playerName

    if self.UpdatePhaseFromCombatLog then
        local phaseChanged = self:UpdatePhaseFromCombatLog(encounter, ability, event)
        if phaseChanged and self.ShowMinimalCombatStatus then
            self:ShowMinimalCombatStatus(encounter)
        end
    end

    if self.RecordEncounterTimerCombatEvent then
        self:RecordEncounterTimerCombatEvent(encounter, ability, event)
    end

    if self.RecordObservedAbilityTimerEvent then
        self:RecordObservedAbilityTimerEvent(encounter, ability, event)
    end

    if event.affectsPlayer and subevent == "SPELL_AURA_REMOVED" then
        self:RecordMechanicHandled(encounter.id, ability.id)
        return
    end

    if self:HandleSpecialMechanicTiming(encounter, ability, context, event) then
        return
    end

    if not self:ShouldCoachAbilityEvent(ability, context, event) then
        return
    end

    local alert = self:BuildAbilityAlert(encounter, ability, context, event)
    self:SubmitAlert(alert)
end

function Addon:GetTimelineForPlayer(encounter, context)
    context = context or self:BuildPlayerContext(encounter)
    encounter = encounter or context.activeEncounter
    local timeline = {}

    if not encounter then
        return timeline
    end

    for _, item in ipairs(encounter.timeline or {}) do
        if item.role == "all" or item.role == context.mainRole or item.role == self.Utils.NormalizeKey(context.encounterRole or "") then
            table.insert(timeline, item)
        end
    end

    if self.GetActiveObservedAbilityTimers and self:GetSetting("observedAbilityTimers") ~= false then
        for _, timer in ipairs(self:GetActiveObservedAbilityTimers(encounter, 8)) do
            local skipForBossMod = false
            if self.GetLiveTimerForAbility and timer.ability then
                local liveTimer = self:GetLiveTimerForAbility(encounter, timer.ability)
                skipForBossMod = liveTimer and liveTimer.remaining and math.abs((liveTimer.remaining or 0) - (timer.remaining or 0)) <= 2
            end
            if not skipForBossMod then
                table.insert(timeline, {
                    role = "all",
                    seconds = math.max(0, math.floor((timer.remaining or 0) + 0.5)),
                    text = "TRC: " .. tostring(timer.abilityName or "Boss ability"),
                    source = "TRC Observed",
                    detail = tostring(timer.source or "TRC observed") .. ", interval ~" .. tostring(timer.interval and formatSeconds(timer.interval) or "unknown"),
                    abilityId = timer.abilityId,
                    encounterId = encounter.id,
                })
            end
        end
    end

    if self:GetSetting("bossModTimers") and self:ShouldShowGeneralTimers() then
        local now = GetTime and GetTime() or 0
        for _, timer in ipairs(self:GetExternalTimersForEncounter(encounter)) do
            table.insert(timeline, {
                role = "all",
                seconds = math.max(0, math.floor((timer.expiresAt or now) - now + 0.5)),
                text = timer.source .. ": " .. timer.label,
            })
        end
    end

    table.sort(timeline, function(left, right)
        return (left.seconds or 999) < (right.seconds or 999)
    end)

    while #timeline > 4 do
        table.remove(timeline)
    end

    return timeline
end

function Addon:GetBestInstruction(encounter)
    local context = self:BuildPlayerContext(encounter)
    encounter = encounter or context.activeEncounter

    local active = self:EvaluateCurrentState(encounter)
    if active then
        return active
    end

    local timeline = self:GetTimelineForPlayer(encounter, context)
    local nextText = "You are safe right now."
    local phaseInfo = self.GetEncounterPhaseInfo and self:GetEncounterPhaseInfo() or nil
    local reason = "panic button requested the current best instruction"
    if timeline[1] then
        nextText = "Next job: " .. timeline[1].text .. "."
        reason = reason .. ", next timer is " .. tostring(timeline[1].text)
    elseif encounter then
        nextText = "You are safe right now. Keep your " .. context.mainRoleLabel .. " assignment."
    end
    if phaseInfo and phaseInfo.reason then
        reason = reason .. ", phase: " .. phaseInfo.reason
    end

    return {
        id = "panic",
        priority = "info",
        mainText = nextText,
        detailText = encounter and encounter.name or "No boss detected",
        classHint = self:GetMyJobText(encounter, context),
        duration = 5,
        reason = reason,
    }
end

function Addon:ShowPanicInstruction()
    local alert = self:GetBestInstruction()
    self:SubmitAlert(alert)
    if alert and alert.mainText then
        self:Print(alert.mainText)
    end
end

function Addon:TriggerAbility(encounterId, abilityId)
    local encounter = self:GetEncounter(encounterId)
    if not encounter then
        self:Print("Unknown encounter.")
        return false
    end

    local ability = self:FindAbilityByAlias(encounter, abilityId)
    if not ability then
        self:Print("Unknown mechanic for " .. encounter.name .. ".")
        return false
    end

    self:SetActiveEncounter(encounter.id)
    local context = self:BuildPlayerContext(encounter)
    local alert = self:BuildAbilityAlert(encounter, ability, context, {
        subevent = "PRACTICE",
        spellId = ability.spellIds and ability.spellIds[1],
        spellName = ability.name,
        affectsPlayer = true,
    })
    alert.reason = "practice mode simulated " .. ability.name
    alert.allowOutOfContext = true
    self:SubmitAlert(alert)
    self:Print("Practice: " .. encounter.name .. " - " .. ability.name)
    if ability.deathExplanation then
        self:Print("Why it matters: " .. ability.deathExplanation)
    end
    return true
end
