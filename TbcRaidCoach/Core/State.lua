local ADDON_NAME, ns = ...
local Addon = TbcRaidCoach

Addon.state = Addon.state or {}

function Addon:SetActiveEncounter(encounterId)
    self.state.activeEncounterId = encounterId
    local phase = 1
    if encounterId and self.GetEncounter and self.GetEncounterStages then
        local encounter = self:GetEncounter(encounterId)
        local stages = self:GetEncounterStages(encounter)
        if stages and stages[1] and stages[1].id then
            phase = stages[1].id
        end
    end
    self.state.phase = phase
    self.state.phaseReason = nil
    self.state.phaseUpdatedAt = nil
    self.state.startedAt = GetTime and GetTime() or 0
    self.state.lastLootEncounterId = encounterId
    self.state.lastLootEncounterAt = GetServerTime and GetServerTime() or math.floor(GetTime and GetTime() or 0)
    if self.charDB then
        self.charDB.lastEncounterId = encounterId
    end
    if self.ResetObservedAbilityTimers then
        self:ResetObservedAbilityTimers(encounterId)
    end
    if self.StartEncounterTimerSchedule then
        self:StartEncounterTimerSchedule(encounterId, "active encounter", false)
    end
end

function Addon:GetActiveEncounter()
    local encounterId = self.state and self.state.activeEncounterId
    if encounterId and self.encounters then
        return self.encounters[encounterId]
    end
    return nil
end

function Addon:ClearActiveEncounter()
    self.currentAlert = nil
    if self.state then
        self.state.activeEncounterId = nil
        self.state.phase = 1
        self.state.phaseReason = nil
        self.state.phaseUpdatedAt = nil
        self.state.startedAt = nil
        self.state.lastAlertAt = nil
    end
    if self.ResetObservedAbilityTimers then
        self:ResetObservedAbilityTimers()
    end
    if self.ClearEncounterTimers then
        self:ClearEncounterTimers()
    end
    if self.HideAlertOverlay then
        self:HideAlertOverlay()
    end
    if self.RefreshContextDock then
        self:RefreshContextDock()
    end
    if self.RefreshLiveTimelineBar then
        self:RefreshLiveTimelineBar()
    end
    if self.RefreshRaidLeadTimelineOverlay then
        self:RefreshRaidLeadTimelineOverlay()
    end
    if self.RefreshEncounterTimerBars then
        self:RefreshEncounterTimerBars()
    end
    if self.RefreshHealerManaPanel then
        self:RefreshHealerManaPanel()
    end
end

function Addon:GetEncounterPhase()
    return (self.state and self.state.phase) or 1
end

function Addon:GetFightElapsed()
    if not self.state or not self.state.startedAt or not GetTime then
        return 0
    end
    return math.max(0, GetTime() - self.state.startedAt)
end
