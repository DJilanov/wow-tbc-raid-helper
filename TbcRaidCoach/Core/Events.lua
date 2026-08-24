local ADDON_NAME, ns = ...
local Addon = TbcRaidCoach

local frame = CreateFrame("Frame", "TbcRaidCoachEventFrame")
Addon.eventFrame = frame

local LURKER_EMERGE_SECONDS = 62

local function initializeAddon()
    if Addon.loaded then
        return
    end

    Addon:InitializeDB()
    Addon:RegisterCommPrefix()
    Addon.loaded = true

    frame:RegisterEvent("PLAYER_LOGIN")
    frame:RegisterEvent("PLAYER_ENTERING_WORLD")
    frame:RegisterEvent("ZONE_CHANGED_NEW_AREA")
    frame:RegisterEvent("PLAYER_TARGET_CHANGED")
    frame:RegisterEvent("UPDATE_MOUSEOVER_UNIT")
    frame:RegisterEvent("COMBAT_LOG_EVENT_UNFILTERED")
    frame:RegisterEvent("UNIT_SPELLCAST_SUCCEEDED")
    frame:RegisterEvent("CHAT_MSG_MONSTER_YELL")
    frame:RegisterEvent("CHAT_MSG_MONSTER_EMOTE")
    frame:RegisterEvent("CHAT_MSG_RAID_BOSS_EMOTE")
    frame:RegisterEvent("CHAT_MSG_RAID_BOSS_WHISPER")
    frame:RegisterEvent("PLAYER_REGEN_DISABLED")
    frame:RegisterEvent("PLAYER_REGEN_ENABLED")
    frame:RegisterEvent("PLAYER_DEAD")
    frame:RegisterEvent("UNIT_HEALTH")
    frame:RegisterEvent("READY_CHECK")
    frame:RegisterEvent("READY_CHECK_CONFIRM")
    frame:RegisterEvent("READY_CHECK_FINISHED")
    frame:RegisterEvent("ENCOUNTER_START")
    frame:RegisterEvent("ENCOUNTER_END")
    frame:RegisterEvent("CHAT_MSG_ADDON")
    frame:RegisterEvent("CHAT_MSG_LOOT")
    frame:RegisterEvent("CHAT_MSG_RAID")
    frame:RegisterEvent("CHAT_MSG_RAID_WARNING")
    frame:RegisterEvent("CHAT_MSG_SYSTEM")
    frame:RegisterEvent("GROUP_ROSTER_UPDATE")
    frame:RegisterEvent("INSPECT_READY")
    frame:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
    frame:RegisterEvent("BAG_UPDATE_DELAYED")
    frame:RegisterEvent("BAG_UPDATE_COOLDOWN")
    frame:RegisterEvent("LUA_ERROR")
    frame:RegisterEvent("ADDON_ACTION_BLOCKED")
    frame:RegisterEvent("ADDON_ACTION_FORBIDDEN")
    frame:RegisterEvent("TRADE_SHOW")
    frame:RegisterEvent("TRADE_CLOSED")
    frame:RegisterEvent("TRADE_ACCEPT_UPDATE")
    frame:RegisterEvent("TRADE_PLAYER_ITEM_CHANGED")
    frame:RegisterEvent("TRADE_TARGET_ITEM_CHANGED")
end

local function handleCombatLog()
    if not CombatLogGetCurrentEventInfo then
        return
    end
    Addon:HandleCombatLogEvent(CombatLogGetCurrentEventInfo())
end

local function scheduleLurkerSurfacePhase()
    if not C_Timer or not C_Timer.After then
        return
    end
    C_Timer.After(LURKER_EMERGE_SECONDS, function()
        local encounter = Addon.GetActiveEncounter and Addon:GetActiveEncounter() or nil
        if not encounter or encounter.id ~= "lurker_below" then
            return
        end
        if Addon.GetEncounterPhase and Addon:GetEncounterPhase() ~= "submerge" then
            return
        end
        if Addon.ApplyEncounterPhase then
            Addon:ApplyEncounterPhase(encounter, "surface", "Lurker emerge timer")
        end
    end)
end

local function handleUnitSpellcastSucceeded(unit, _, spellId)
    spellId = tonumber(spellId)
    if not spellId or type(unit) ~= "string" or not unit:match("^boss%d+$") then
        return false
    end

    local encounter = Addon.GetActiveEncounter and Addon:GetActiveEncounter() or nil
    if not encounter and Addon.FindEncounterByUnit then
        encounter = Addon:FindEncounterByUnit(unit)
        if encounter and Addon.SetActiveEncounter then
            Addon:SetActiveEncounter(encounter.id)
        end
    end
    if not encounter then
        return false
    end

    if encounter.id == "lurker_below" and spellId == 28819 then
        if Addon.ApplyEncounterPhase then
            Addon:ApplyEncounterPhase(encounter, "submerge", "Lurker submerge visual")
            scheduleLurkerSurfacePhase()
        end
        return true
    elseif encounter.id == "lurker_below" and spellId == 37660 then
        if Addon.ProcessEncounterTimerTrigger then
            Addon:ProcessEncounterTimerTrigger(encounter, {
                kind = "combat",
                subevent = "UNIT_SPELLCAST_SUCCEEDED",
                spellId = spellId,
                sourceName = encounter.name,
            })
        end
        return true
    end

    local handled = false
    local event = {
        subevent = "UNIT_SPELLCAST_SUCCEEDED",
        spellId = spellId,
        sourceName = UnitName and UnitName(unit) or encounter.name,
    }
    local ability
    if Addon.FindEncounterByAbility then
        local foundEncounter, foundAbility = Addon:FindEncounterByAbility(spellId)
        if foundEncounter and foundEncounter.id == encounter.id then
            ability = foundAbility
        end
    end
    if Addon.UpdatePhaseFromCombatLog then
        handled = Addon:UpdatePhaseFromCombatLog(encounter, ability, event) or handled
    end
    if ability and Addon.RecordEncounterTimerDrift then
        Addon:RecordEncounterTimerDrift(encounter, ability, event)
    end
    if Addon.ProcessEncounterTimerTrigger then
        handled = (Addon:ProcessEncounterTimerTrigger(encounter, {
            kind = "combat",
            subevent = "UNIT_SPELLCAST_SUCCEEDED",
            spellId = spellId,
            sourceName = event.sourceName,
        }) or 0) > 0 or handled
    end
    return handled
end

frame:SetScript("OnEvent", function(self, event, ...)
    if event == "ADDON_LOADED" then
        local loadedName = ...
        if loadedName == ADDON_NAME then
            initializeAddon()
        elseif loadedName == "Gargul" and Addon.loaded and Addon.RegisterGargulLootHooks then
            Addon:RegisterGargulLootHooks()
        end
        return
    end

    if Addon.RecordProfilerEvent then
        Addon:RecordProfilerEvent(event)
    end

    if event == "LUA_ERROR" or event == "ADDON_ACTION_BLOCKED" or event == "ADDON_ACTION_FORBIDDEN" then
        if Addon.RecordRuntimeWatchdogEvent then
            Addon:RecordRuntimeWatchdogEvent(event, ...)
        end
        return
    end

    if event == "TRADE_SHOW" or event == "TRADE_CLOSED" or event == "TRADE_ACCEPT_UPDATE" or event == "TRADE_PLAYER_ITEM_CHANGED" or event == "TRADE_TARGET_ITEM_CHANGED" then
        if Addon.RecordLootTradeSafetyEvent then
            Addon:RecordLootTradeSafetyEvent(event, ...)
        end
        return
    end

    if event == "PLAYER_LOGIN" then
        if Addon.CreateCombatOverlay then
            Addon:CreateCombatOverlay()
        end
        if Addon.CreatePanicButton then
            Addon:CreatePanicButton()
        end
        if Addon.CreateGuideButton then
            Addon:CreateGuideButton()
        end
        if Addon.CreateContextDock and Addon:GetSetting("showContextDock") then
            Addon:CreateContextDock()
            Addon:RefreshContextDock()
        end
        if Addon.CreatePlayerRiskOverlay and Addon:GetSetting("showPlayerRiskOverlay") then
            Addon:CreatePlayerRiskOverlay()
            Addon:RefreshPlayerRiskOverlay()
        end
        if Addon.CreateLiveTimelineBar and Addon:GetSetting("showLiveTimelineBar") then
            Addon:CreateLiveTimelineBar()
            Addon:RefreshLiveTimelineBar()
        end
        if Addon.CreateEncounterTimerBars and Addon:GetSetting("showEncounterTimerBars") then
            Addon:CreateEncounterTimerBars()
            Addon:RefreshEncounterTimerBars()
        end
        if Addon.RefreshEncounterTimerRestoreButton then
            Addon:RefreshEncounterTimerRestoreButton()
        end
        if Addon.CreateRaidLeadTimelineOverlay and Addon:GetSetting("showRaidLeadTimelineOverlay") then
            Addon:CreateRaidLeadTimelineOverlay()
            Addon:RefreshRaidLeadTimelineOverlay()
        end
        if Addon.CreateHealerMonitorTicker then
            Addon:CreateHealerMonitorTicker()
        end
        if Addon.CreateHealerManaPanel and Addon:GetSetting("showHealerManaPanel") then
            Addon:CreateHealerManaPanel()
            Addon:RefreshHealerManaPanel()
        end
        if Addon.RefreshHealerManaRestoreButton then
            Addon:RefreshHealerManaRestoreButton()
        end
        if Addon.CreateDataBroker then
            Addon:CreateDataBroker()
        end
        if Addon.CreateMinimapButton and not Addon.dataBrokerMinimapRegistered then
            Addon:CreateMinimapButton()
        end
        if Addon.CreateKeybindHelper and Addon:GetSetting("showSecureButtons") then
            Addon:CreateKeybindHelper()
        end
        if Addon.RegisterBossModCallbacks then
            Addon:RegisterBossModCallbacks()
        end
        if Addon.RegisterGargulLootHooks then
            Addon:RegisterGargulLootHooks()
        end
        if Addon.RegisterLootIntelTooltipHooks then
            Addon:RegisterLootIntelTooltipHooks()
        end
        if Addon.RecordRaidMemoryRoster then
            Addon:RecordRaidMemoryRoster("login")
        end
        if Addon.RunRaidStartAutoScan then
            Addon:RunRaidStartAutoScan("login")
        end
        if Addon.CaptureRaidMemoryUnitGear then
            Addon:CaptureRaidMemoryUnitGear("player", "login")
        end
        Addon:BroadcastHello()
        if Addon.RequestEncounterTimerSync then
            Addon:RequestEncounterTimerSync()
        end
        Addon:Print("Loaded. Type /coach for the raid encyclopedia.")
        return
    end

    if event == "PLAYER_ENTERING_WORLD" or event == "ZONE_CHANGED_NEW_AREA" then
        if Addon.ClearActiveEncounterIfOutsideSupportedRaid then
            Addon:ClearActiveEncounterIfOutsideSupportedRaid()
        end
        if Addon.RunRaidStartAutoScan then
            Addon:RunRaidStartAutoScan(event)
        end
        if Addon.RequestEncounterTimerSync then
            Addon:RequestEncounterTimerSync()
        end
        return
    end

    if event == "PLAYER_TARGET_CHANGED" or event == "UPDATE_MOUSEOVER_UNIT" then
        if Addon.UpdateGuideButton then
            Addon:UpdateGuideButton()
        end
        if Addon.RefreshContextDock then
            Addon:RefreshContextDock()
        end
        if Addon.RefreshLiveTimelineBar then
            Addon:RefreshLiveTimelineBar()
        end
        if Addon.RefreshRaidLeadTimelineOverlay then
            Addon:RefreshRaidLeadTimelineOverlay()
        end
        return
    end

    if event == "COMBAT_LOG_EVENT_UNFILTERED" then
        handleCombatLog()
        return
    end

    if event == "UNIT_SPELLCAST_SUCCEEDED" then
        handleUnitSpellcastSucceeded(...)
        return
    end

    if event == "CHAT_MSG_MONSTER_YELL" or event == "CHAT_MSG_MONSTER_EMOTE" or event == "CHAT_MSG_RAID_BOSS_EMOTE" or event == "CHAT_MSG_RAID_BOSS_WHISPER" then
        if Addon.HandleBossMessageTimerEvent then
            Addon:HandleBossMessageTimerEvent(event, ...)
        end
        return
    end

    if event == "PLAYER_REGEN_DISABLED" then
        local encounter = Addon:FindEncounterByUnit("target")
        if encounter and Addon.IsEncounterAllowedForCombatEvent and not Addon:IsEncounterAllowedForCombatEvent(encounter, nil) then
            encounter = nil
        end
        if Addon.StartHealerMonitorPull then
            Addon:StartHealerMonitorPull(encounter)
        end
        if encounter then
            Addon:SetActiveEncounter(encounter.id)
            Addon:StartPullTracking(encounter.id)
            if Addon.StartEncounterTimerSchedule then
                Addon:StartEncounterTimerSchedule(encounter, "combat start", true)
            end
            if Addon.RecordPullDisciplineEvent then
                Addon:RecordPullDisciplineEvent("pull_start", encounter)
            end
            if Addon.RecordBuffComplianceSnapshot then
                Addon:RecordBuffComplianceSnapshot("combat start", encounter)
            end
            if Addon.ShowMinimalCombatStatus then
                Addon:ShowMinimalCombatStatus(encounter)
            end
            if Addon.RefreshContextDock then
                Addon:RefreshContextDock()
            end
            if Addon.RefreshLiveTimelineBar then
                Addon:RefreshLiveTimelineBar(encounter)
            end
            if Addon.RefreshRaidLeadTimelineOverlay then
                Addon:RefreshRaidLeadTimelineOverlay(encounter)
            end
            if Addon.RefreshHealerManaPanel then
                Addon:RefreshHealerManaPanel()
            end
            if Addon.EvaluateRaidNotifications then
                Addon:EvaluateRaidNotifications(encounter)
            end
        end
        return
    end

    if event == "PLAYER_REGEN_ENABLED" then
        Addon.currentAlert = nil
        if Addon.HideAlertOverlay then
            Addon:HideAlertOverlay()
        end
        if Addon.ClearEncounterTimers then
            Addon:ClearEncounterTimers()
        end
        if Addon.EndHealerMonitorPull then
            Addon:EndHealerMonitorPull()
        end
        if Addon.ClearActiveEncounter then
            Addon:ClearActiveEncounter()
        end
        if Addon.RefreshHealerManaPanel then
            Addon:RefreshHealerManaPanel()
        end
        if Addon.RefreshKeybindHelper then
            Addon:RefreshKeybindHelper()
        end
        if Addon.pendingKeybindHelper and Addon.CreateKeybindHelper then
            Addon.pendingKeybindHelper = nil
            local frame = Addon:CreateKeybindHelper()
            if frame then
                Addon:RefreshKeybindHelper()
                frame:Show()
            end
        end
        if Addon.ProcessRaidMemoryInspectQueue then
            Addon:ProcessRaidMemoryInspectQueue()
        end
        return
    end

    if event == "UNIT_HEALTH" then
        local unit = ...
        if unit == "player" then
            Addon:EvaluateCurrentState()
        elseif unit == "target" or unit == "focus" or unit == "mouseover" then
            local encounter = Addon:FindEncounterByUnit(unit)
            if encounter and Addon.UpdatePhaseFromHealth then
                local phaseChanged = Addon:UpdatePhaseFromHealth(encounter, unit)
                if phaseChanged and Addon.ShowMinimalCombatStatus then
                    Addon:ShowMinimalCombatStatus(encounter)
                end
            end
        end
        return
    end

    if event == "PLAYER_DEAD" then
        if Addon.ShowDeathReview then
            Addon:ShowDeathReview()
        end
        return
    end

    if event == "READY_CHECK" then
        if Addon.StartReadyCheckMemory then
            Addon:StartReadyCheckMemory(...)
        end
        return
    end

    if event == "READY_CHECK_CONFIRM" then
        if Addon.RecordReadyCheckConfirm then
            Addon:RecordReadyCheckConfirm(...)
        end
        return
    end

    if event == "READY_CHECK_FINISHED" then
        if Addon.FinishReadyCheckMemory then
            Addon:FinishReadyCheckMemory()
        end
        if Addon.RecordBuffComplianceSnapshot then
            Addon:RecordBuffComplianceSnapshot("ready check", Addon:GetActiveEncounter())
        end
        return
    end

    if event == "ENCOUNTER_START" then
        local encounterId, encounterName = ...
        local encounter = Addon:FindEncounterByAlias(encounterName)
        if encounter and Addon.IsEncounterAllowedForCombatEvent and not Addon:IsEncounterAllowedForCombatEvent(encounter, nil) then
            encounter = nil
        end
        if encounter then
            Addon:SetActiveEncounter(encounter.id)
            Addon:StartPullTracking(encounter.id)
            if Addon.StartHealerMonitorPull then
                Addon:StartHealerMonitorPull(encounter)
            end
            if Addon.StartEncounterTimerSchedule then
                Addon:StartEncounterTimerSchedule(encounter, "encounter start", true)
            end
            if Addon.RecordPullDisciplineEvent then
                Addon:RecordPullDisciplineEvent("pull_start", encounter)
            end
            if Addon.RecordBuffComplianceSnapshot then
                Addon:RecordBuffComplianceSnapshot("encounter start", encounter)
            end
            if Addon.ShowMinimalCombatStatus then
                Addon:ShowMinimalCombatStatus(encounter)
            end
            if Addon.RefreshContextDock then
                Addon:RefreshContextDock()
            end
            if Addon.RefreshLiveTimelineBar then
                Addon:RefreshLiveTimelineBar(encounter)
            end
            if Addon.RefreshRaidLeadTimelineOverlay then
                Addon:RefreshRaidLeadTimelineOverlay(encounter)
            end
            if Addon.RefreshHealerManaPanel then
                Addon:RefreshHealerManaPanel()
            end
            if Addon.EvaluateRaidNotifications then
                Addon:EvaluateRaidNotifications(encounter)
            end
        else
            Addon.state.encounterBlizzardId = encounterId
        end
        return
    end

    if event == "ENCOUNTER_END" then
        local encounterId, encounterName, difficultyId, groupSize, success = ...
        local encounter = Addon:GetActiveEncounter() or Addon:FindEncounterByAlias(encounterName)
        if Addon.RecordPullDisciplineEvent then
            Addon:RecordPullDisciplineEvent("pull_end", encounter, success == 1)
        end
        if Addon.FinishPullTracking then
            Addon:FinishPullTracking(success == 1)
        end
        if Addon.EndHealerMonitorPull then
            Addon:EndHealerMonitorPull()
        end
        if Addon.ClearEncounterTimers then
            Addon:ClearEncounterTimers(encounter)
        end
        if success == 1 then
            if Addon.RecordRaidMemoryBossKill then
                Addon:RecordRaidMemoryBossKill(encounter, encounterName)
            end
            Addon:ClearActiveEncounter()
            if Addon.RefreshContextDock then
                Addon:RefreshContextDock()
            end
            if Addon.RefreshLiveTimelineBar then
                Addon:RefreshLiveTimelineBar()
            end
            if Addon.RefreshRaidLeadTimelineOverlay then
                Addon:RefreshRaidLeadTimelineOverlay()
            end
            if Addon.RefreshHealerManaPanel then
                Addon:RefreshHealerManaPanel()
            end
        elseif Addon:GetSetting("wipeCoach") and Addon.ShowWipeCoach then
            Addon:ShowWipeCoach()
            if Addon.RefreshContextDock then
                Addon:RefreshContextDock()
            end
            if Addon.RefreshLiveTimelineBar then
                Addon:RefreshLiveTimelineBar(encounter)
            end
            if Addon.RefreshRaidLeadTimelineOverlay then
                Addon:RefreshRaidLeadTimelineOverlay(encounter)
            end
            if Addon.RefreshHealerManaPanel then
                Addon:RefreshHealerManaPanel()
            end
            Addon:ClearActiveEncounter()
        else
            Addon:ClearActiveEncounter()
            if Addon.RefreshContextDock then
                Addon:RefreshContextDock()
            end
            if Addon.RefreshLiveTimelineBar then
                Addon:RefreshLiveTimelineBar()
            end
            if Addon.RefreshRaidLeadTimelineOverlay then
                Addon:RefreshRaidLeadTimelineOverlay()
            end
            if Addon.RefreshHealerManaPanel then
                Addon:RefreshHealerManaPanel()
            end
        end
        return
    end

    if event == "CHAT_MSG_ADDON" then
        Addon:HandleComm(...)
        return
    end

    if event == "CHAT_MSG_LOOT" then
        local message = ...
        local entry
        if Addon.RecordLootFromChat then
            local changed
            changed, entry = Addon:RecordLootFromChat(...)
            if changed and Addon.EvaluateLootNotification then
                Addon:EvaluateLootNotification(entry)
            end
        end
        if Addon.RecordTrashFarmLootChat then
            Addon:RecordTrashFarmLootChat(message, entry)
        end
        return
    end

    if event == "CHAT_MSG_RAID" or event == "CHAT_MSG_RAID_WARNING" then
        local message = ...
        local entry
        if Addon.RecordLootFromChat then
            local changed
            changed, entry = Addon:RecordLootFromChat(...)
            if changed and Addon.EvaluateLootNotification then
                Addon:EvaluateLootNotification(entry)
            end
        end
        if Addon.RecordTrashFarmLootChat then
            Addon:RecordTrashFarmLootChat(message, entry)
        end
        return
    end

    if event == "CHAT_MSG_SYSTEM" then
        if Addon.RecordRaidMemoryRoll then
            Addon:RecordRaidMemoryRoll(...)
        end
        return
    end

    if event == "GROUP_ROSTER_UPDATE" then
        if Addon.RecordRaidMemoryRoster then
            Addon:RecordRaidMemoryRoster("roster update")
        end
        if Addon.ScanHealerMonitorRoster then
            Addon:ScanHealerMonitorRoster(true)
        end
        if Addon.GetActiveTrashFarmSession and Addon.ScanTrashFarmRoster and Addon:GetActiveTrashFarmSession() then
            Addon:ScanTrashFarmRoster("roster update")
        end
        if Addon.RefreshContextDock then
            Addon:RefreshContextDock()
        end
        if Addon.RefreshPlayerRiskOverlay then
            Addon:RefreshPlayerRiskOverlay()
        end
        if Addon.RefreshRaidLeadTimelineOverlay then
            Addon:RefreshRaidLeadTimelineOverlay()
        end
        if Addon.RefreshHealerManaPanel then
            Addon:RefreshHealerManaPanel()
        end
        if Addon.EvaluateRaidNotifications then
            Addon:EvaluateRaidNotifications(Addon:GetActiveEncounter())
        end
        Addon:BroadcastHello()
        if Addon.RequestEncounterTimerSync then
            Addon:RequestEncounterTimerSync()
        end
        return
    end

    if event == "INSPECT_READY" then
        if Addon.HandleRaidMemoryInspectReady then
            Addon:HandleRaidMemoryInspectReady(...)
        end
        return
    end

    if event == "PLAYER_EQUIPMENT_CHANGED" then
        if Addon.CaptureRaidMemoryUnitGear then
            Addon:CaptureRaidMemoryUnitGear("player", "equipment")
        end
        return
    end

    if event == "BAG_UPDATE_DELAYED" or event == "BAG_UPDATE_COOLDOWN" then
        if Addon.RefreshKeybindHelper then
            Addon:RefreshKeybindHelper()
        end
    end
end)

frame:RegisterEvent("ADDON_LOADED")
