local ADDON_NAME, ns = ...
local Addon = TbcRaidCoach
local Utils = Addon.Utils

local defaults = {
    profile = {
        schemaVersion = 1,
        firstInstalledVersion = "",
        lastLoadedVersion = "",
        lastLoadedAt = "",
        firstRun = true,
        detailLevel = "new",
        mainRole = "auto",
        encounterRole = "None",
        position = "",
        roleLocked = false,
        classTips = true,
        autoSay = false,
        autoSayNewPlayerOnly = true,
        deathCoach = true,
        wipeCoach = true,
        adaptiveLearning = true,
        showSecureButtons = true,
        showMinimapButton = true,
        minimapButtonAngle = 225,
        showGuideButton = true,
        showPanicButton = true,
        showContextDock = true,
        showPlayerRiskOverlay = true,
        showLiveTimelineBar = true,
        showEncounterTimerBars = true,
        showEncounterTimerRestoreButton = true,
        encounterTimerPanelMode = "live",
        showRaidLeadTimelineOverlay = true,
        showHealerManaPanel = true,
        showHealerManaRestoreButton = true,
        healerManaPanelMode = "healers",
        healerManaAlerts = true,
        healerManaRaidWarnings = false,
        healerMonitorManual = {
            include = {},
            exclude = {},
        },
        simpleNavigation = true,
        showGateSurfaces = true,
        actionRowDismissals = {
            rows = {},
            order = {},
            lastAction = nil,
        },
        autoRaidStartScan = true,
        panicButtonSize = 38,
        showTimeline = true,
        compatibilityMode = "coach",
        soundStyle = "soft",
        noFlash = false,
        highContrast = false,
        fontScale = 1.0,
        voiceAlerts = false,
        bossModTimers = true,
        observedAbilityTimers = true,
        timerNoiseBudget = true,
        timerSync = true,
        timerCountdownAlerts = true,
        showPullBreakTimers = true,
        timerNoiseAutopilot = true,
        proximityRadar = true,
        selfServiceRolePacks = true,
        adaptiveMechanicCalibration = true,
        shareMechanicCalibration = true,
        specialEarlyWarnings = true,
        liveRecorder = false,
        roleFocusedGuide = true,
        minimalCombatMode = true,
        prePullInteractive = true,
        raidMemoryWarnings = true,
        raidMemory = {
            players = {},
            sessions = {},
            sessionOrder = {},
            lootLog = {},
            lootOrder = {},
            bossKills = {},
            bossKillOrder = {},
            rollLog = {},
            rollOrder = {},
            wishlist = {},
            wishlistOrder = {},
            wishlistPresets = {},
            wishlistPresetOrder = {},
            backups = {},
            backupOrder = {},
            enhancementNames = {},
            itemCacheNames = {},
            itemCacheNameOrder = {},
            itemCacheResolver = nil,
            officerNotes = {
                players = {},
                encounters = {},
                order = {},
            },
            readyChecks = {
                checks = {},
                order = {},
            },
            buffSnapshots = {
                snapshots = {},
                order = {},
            },
            pullDiscipline = {
                events = {},
                order = {},
            },
            cooldownLedger = {
                events = {},
                order = {},
                plans = {},
            },
            strategyApprovals = {
                approvals = {},
                order = {},
            },
            signupForecast = {
                text = "",
                updatedAt = nil,
            },
            bossFarmStatus = {},
            officerAnnotations = {
                notes = {},
                order = {},
            },
            officerPackV2 = {
                imports = {},
                order = {},
            },
            routeSmoke = {
                results = {},
                order = {},
                lastRunAt = nil,
            },
            gargulCorrelation = {
                rows = {},
                order = {},
            },
            officerChangelog = {
                entries = {},
                order = {},
            },
            strategyVersions = {
                versions = {},
                order = {},
            },
            lootDecisionOpens = {
                rows = {},
                order = {},
            },
            pullReadySnapshots = {
                snapshots = {},
                order = {},
            },
            lootDecisionReceipts = {
                receipts = {},
                order = {},
            },
            officerNoteTemplates = {
                templates = {},
                order = {},
            },
            resolvedOfficerQueue = {
                items = {},
                order = {},
            },
            assignmentAcknowledgements = {
                acks = {},
                order = {},
            },
            officerPackV3 = {
                imports = {},
                order = {},
            },
            runtimeWatchdog = {
                events = {},
                order = {},
            },
            lootTradeSafety = {
                rows = {},
                order = {},
            },
            demoTour = {
                step = 1,
                completed = false,
                updatedAt = nil,
            },
            regressionSimulator = {
                results = {},
                order = {},
                lastRunAt = nil,
            },
            dataAutoFixQueue = {
                suggestions = {},
                order = {},
            },
            assignmentWhiteboard = {
                boards = {},
            },
            syncPackDiffs = {
                previews = {},
                order = {},
                lastChecksum = nil,
            },
            socialMemory = {
                entries = {},
                order = {},
            },
            captureGoals = {
                snapshots = {},
                order = {},
            },
            timerCalibration = {
                summaries = {},
                order = {},
            },
            observedAbilityTimers = {
                timers = {},
                order = {},
                eventLog = {},
                eventOrder = {},
            },
            specialWarnings = {
                rows = {},
                order = {},
            },
            mechanicCalibration = {
                profiles = {},
                order = {},
                events = {},
                eventOrder = {},
                peers = {},
            },
            encounterTimerEvidence = {
                rows = {},
                order = {},
            },
            customEncounterTimers = {
                definitions = {},
                order = {},
                history = {},
                historyOrder = {},
            },
            timerReplayHarness = {
                reports = {},
                order = {},
            },
            timerNoiseAutopilot = {
                recommendations = {},
                order = {},
            },
            wipeRootCauses = {
                pulls = {},
                order = {},
            },
            bossDataDiffs = {
                reviews = {},
                order = {},
            },
            exportSnippets = {
                snippets = {},
                order = {},
            },
            inspectionQueue = {
                players = {},
                order = {},
                lastScanAt = nil,
            },
            mechanicOwnership = {
                matrices = {},
            },
            farmAutomation = {
                suggestions = {},
                order = {},
                lastRunAt = nil,
            },
            improvementPacks = {
                packs = {},
                order = {},
            },
            assignmentConflicts = {
                results = {},
                order = {},
                lastRunAt = nil,
            },
            pullRealityComparisons = {
                comparisons = {},
                order = {},
            },
            bestKillReplays = {
                replays = {},
                order = {},
            },
            mechanicFailures = {
                rows = {},
                order = {},
            },
            pullAutoGate = {
                evaluations = {},
                order = {},
                lastVerdict = nil,
            },
            lootUpgradePreview = {
                previews = {},
                order = {},
            },
            bossDataSourceAudit = {
                audits = {},
                order = {},
            },
            autopilotV2 = {
                step = 1,
                updatedAt = nil,
                raidId = nil,
            },
        },
        productivity = {
            routeFavorites = {},
            routeFavoriteOrder = {},
            recentRoutes = {},
            roleHomeMode = "auto",
            syncV3PrivacyLevel = "private",
            raidNightMode = {
                enabled = false,
                startedAt = nil,
                raidId = nil,
            },
            profiler = {
                enabled = true,
                routeStats = {},
                events = {},
                order = {},
            },
            raidNightLock = {
                enabled = false,
                routes = {},
            },
            commandFavorites = {
                slots = {},
            },
            autoOpenLootDecision = {
                enabled = true,
                lastOpenedKey = nil,
                lastOpenedAt = nil,
                userConfigured = false,
            },
            nextThirty = {
                enabled = false,
                pinned = true,
            },
        },
        notificationRules = {
            toxicPlayer = true,
            wishedItem = true,
            assignedMissing = true,
            recorderOff = true,
            cachePending = true,
            raidPlanMismatch = true,
            cooldownSeconds = 90,
        },
        raidNightPlan = {
            raidId = "",
            note = "",
            updatedAt = nil,
        },
        overlayScale = 1.0,
        overlayOpacity = 0.88,
        alertPosition = {
            point = "CENTER",
            relativePoint = "CENTER",
            xOfs = 0,
            yOfs = 180,
        },
        mainFramePosition = {
            point = "CENTER",
            relativePoint = "CENTER",
            xOfs = 0,
            yOfs = 0,
        },
        panicButtonPosition = {
            point = "CENTER",
            relativePoint = "CENTER",
            xOfs = 320,
            yOfs = -120,
        },
        contextDockPosition = {
            point = "TOP",
            relativePoint = "TOP",
            xOfs = 0,
            yOfs = -120,
        },
        playerRiskOverlayPosition = {
            point = "RIGHT",
            relativePoint = "RIGHT",
            xOfs = -90,
            yOfs = 80,
        },
        liveTimelineBarPosition = {
            point = "TOP",
            relativePoint = "TOP",
            xOfs = 0,
            yOfs = -205,
        },
        timerBarPosition = {
            point = "RIGHT",
            relativePoint = "RIGHT",
            xOfs = -132,
            yOfs = 100,
        },
        encounterTimerPanelSize = {
            width = 390,
            height = 222,
        },
        encounterTimerRestoreButtonPosition = {
            point = "RIGHT",
            relativePoint = "RIGHT",
            xOfs = -132,
            yOfs = 100,
        },
        emphasizedTimerBarPosition = {
            point = "CENTER",
            relativePoint = "CENTER",
            xOfs = 0,
            yOfs = 72,
        },
        raidLeadTimelineOverlayPosition = {
            point = "TOP",
            relativePoint = "TOP",
            xOfs = 0,
            yOfs = -315,
        },
        healerManaPanelPosition = {
            point = "RIGHT",
            relativePoint = "RIGHT",
            xOfs = -84,
            yOfs = -78,
        },
        healerManaPanelSize = {
            width = 424,
            height = 222,
        },
        healerManaRestoreButtonPosition = {
            point = "RIGHT",
            relativePoint = "RIGHT",
            xOfs = -84,
            yOfs = -78,
        },
        mainFrameScale = 1.0,
    },
    char = {
        schemaVersion = 1,
        assignments = {},
        customBossNotes = {},
        selectedStrategies = {},
        mechanicHistory = {},
        trustLog = {},
        deathLog = {},
        pullHistory = {},
        contentValidation = {},
        customStrategies = {},
        rosterAssignments = {},
        liveRecorder = {
            events = {},
            unknownSpells = {},
            unknownNpcs = {},
        },
        prePullChecks = {},
        transitionReplayHistory = {},
        modelTuningOverrides = {},
        bossDataEdits = {},
        timerAbilityOptions = {},
        currentRaidMemorySessionId = nil,
        lastEncounterId = nil,
        setupComplete = false,
    },
}

function Addon:InitializeDB()
    TbcRaidCoachDB = Utils.MergeDefaults(TbcRaidCoachDB or {}, { profile = defaults.profile })
    TbcRaidCoachCharDB = Utils.MergeDefaults(TbcRaidCoachCharDB or {}, defaults.char)

    self.db = TbcRaidCoachDB
    self.profile = TbcRaidCoachDB.profile
    self.charDB = TbcRaidCoachCharDB

    if self.profile.firstInstalledVersion == "" then
        self.profile.firstInstalledVersion = self.version
    end
    self.profile.schemaVersion = defaults.profile.schemaVersion
    self.profile.lastLoadedVersion = self.version
    self.profile.lastLoadedAt = date and date("%Y-%m-%d %H:%M:%S") or tostring(GetTime and GetTime() or 0)
    self.charDB.schemaVersion = defaults.char.schemaVersion

    if self.NormalizeRaidMemoryLootHistory then
        self:NormalizeRaidMemoryLootHistory()
    end
end

function Addon:GetSetting(key)
    return self.profile and self.profile[key]
end

function Addon:SetSetting(key, value)
    if not self.profile then
        return
    end
    self.profile[key] = value
end

function Addon:GetCharData(key)
    return self.charDB and self.charDB[key]
end

function Addon:SetCharData(key, value)
    if not self.charDB then
        return
    end
    self.charDB[key] = value
end

function Addon:IsNewPlayerMode()
    return self:GetSetting("detailLevel") == "new"
end

function Addon:GetDetailLevel()
    return self:GetSetting("detailLevel") or "new"
end

function Addon:SetDetailLevel(level)
    level = tostring(level or ""):lower()
    if level == "new" or level == "newplayer" or level == "new_player" then
        self:SetSetting("detailLevel", "new")
        return true
    end
    if level == "normal" then
        self:SetSetting("detailLevel", "normal")
        return true
    end
    if level == "expert" then
        self:SetSetting("detailLevel", "expert")
        return true
    end
    return false
end

function Addon:SetMainRole(role)
    role = tostring(role or ""):lower()
    if role == "auto" or role == "tank" or role == "healer" or role == "melee" or role == "ranged" then
        self:SetSetting("mainRole", role)
        self:SetSetting("roleLocked", role ~= "auto")
        return true
    end
    return false
end

function Addon:SetEncounterRole(role)
    if not role or role == "" then
        role = "None"
    end
    self:SetSetting("encounterRole", role)
    return true
end

function Addon:SetPosition(position)
    self:SetSetting("position", Utils.Trim(position or ""))
    return true
end

function Addon:GetAssignment(encounterId)
    local assignments = self.charDB and self.charDB.assignments
    if not assignments or not encounterId then
        return nil
    end
    return assignments[encounterId]
end

function Addon:SetAssignment(encounterId, assignment)
    if not self.charDB or not encounterId then
        return
    end
    self.charDB.assignments[encounterId] = assignment
end

function Addon:GetSelectedStrategy(encounterId)
    if not self.charDB or not encounterId then
        return nil
    end
    return self.charDB.selectedStrategies[encounterId]
end

function Addon:SetSelectedStrategy(encounterId, strategyId)
    if not self.charDB or not encounterId then
        return
    end
    self.charDB.selectedStrategies[encounterId] = strategyId
end

function Addon:GetCustomBossNote(encounterId)
    if not self.charDB or not encounterId then
        return ""
    end
    return self.charDB.customBossNotes[encounterId] or ""
end

function Addon:SetCustomBossNote(encounterId, note)
    if not self.charDB or not encounterId then
        return
    end
    self.charDB.customBossNotes[encounterId] = Utils.Trim(note or "")
end

function Addon:GetCustomStrategy(encounterId)
    if not self.charDB or not encounterId then
        return nil
    end
    self.charDB.customStrategies = self.charDB.customStrategies or {}
    return self.charDB.customStrategies[encounterId]
end

function Addon:SetCustomStrategy(encounterId, strategy)
    if not self.charDB or not encounterId then
        return
    end
    self.charDB.customStrategies = self.charDB.customStrategies or {}
    self.charDB.customStrategies[encounterId] = strategy
end

function Addon:GetRosterAssignment(encounterId, playerName)
    if not self.charDB or not encounterId or not playerName then
        return nil
    end
    self.charDB.rosterAssignments = self.charDB.rosterAssignments or {}
    self.charDB.rosterAssignments[encounterId] = self.charDB.rosterAssignments[encounterId] or {}
    return self.charDB.rosterAssignments[encounterId][playerName]
end

function Addon:SetRosterAssignment(encounterId, playerName, assignment)
    if not self.charDB or not encounterId or not playerName then
        return
    end
    self.charDB.rosterAssignments = self.charDB.rosterAssignments or {}
    self.charDB.rosterAssignments[encounterId] = self.charDB.rosterAssignments[encounterId] or {}
    self.charDB.rosterAssignments[encounterId][playerName] = assignment
end

function Addon:ResetUIPositions()
    if not self.profile then
        return false
    end

    self.profile.alertPosition = Utils.CopyTable(defaults.profile.alertPosition)
    self.profile.mainFramePosition = Utils.CopyTable(defaults.profile.mainFramePosition)
    self.profile.minimapButtonAngle = defaults.profile.minimapButtonAngle
    self.profile.mainFrameScale = defaults.profile.mainFrameScale
    self.profile.overlayScale = defaults.profile.overlayScale
    self.profile.overlayOpacity = defaults.profile.overlayOpacity
    self.profile.panicButtonSize = defaults.profile.panicButtonSize
    self.profile.panicButtonPosition = Utils.CopyTable(defaults.profile.panicButtonPosition)
    self.profile.timerBarPosition = Utils.CopyTable(defaults.profile.timerBarPosition)
    self.profile.encounterTimerPanelSize = Utils.CopyTable(defaults.profile.encounterTimerPanelSize)
    self.profile.encounterTimerRestoreButtonPosition = Utils.CopyTable(defaults.profile.encounterTimerRestoreButtonPosition)
    self.profile.emphasizedTimerBarPosition = Utils.CopyTable(defaults.profile.emphasizedTimerBarPosition)
    self.profile.healerManaPanelPosition = Utils.CopyTable(defaults.profile.healerManaPanelPosition)
    self.profile.healerManaPanelSize = Utils.CopyTable(defaults.profile.healerManaPanelSize)
    self.profile.healerManaRestoreButtonPosition = Utils.CopyTable(defaults.profile.healerManaRestoreButtonPosition)

    if self.UI and self.UI.PositionFromSaved then
        if self.MainFrame then
            self.MainFrame:SetScale(self.profile.mainFrameScale)
            self.UI.PositionFromSaved(self.MainFrame, self.profile.mainFramePosition, "CENTER", 0, 0)
        end
        if self.CombatOverlay then
            self.CombatOverlay:SetScale(self.profile.overlayScale)
            self.UI.PositionFromSaved(self.CombatOverlay, self.profile.alertPosition, "CENTER", 0, 180)
        end
        if self.PanicButton then
            self.UI.PositionFromSaved(self.PanicButton, self.profile.panicButtonPosition, "CENTER", 320, -120)
        end
        if self.EncounterTimerBars then
            self.EncounterTimerBars:SetSize(self.profile.encounterTimerPanelSize.width or 390, self.profile.encounterTimerPanelSize.height or 222)
            self.UI.PositionFromSaved(self.EncounterTimerBars, self.profile.timerBarPosition, "RIGHT", -132, 100)
        end
        if self.EncounterTimerRestoreButton then
            self.UI.PositionFromSaved(self.EncounterTimerRestoreButton, self.profile.encounterTimerRestoreButtonPosition, "RIGHT", -132, 100)
        end
        if self.EncounterTimerEmphasisBars then
            self.UI.PositionFromSaved(self.EncounterTimerEmphasisBars, self.profile.emphasizedTimerBarPosition, "CENTER", 0, 72)
        end
        if self.HealerManaPanel then
            self.HealerManaPanel:SetSize(self.profile.healerManaPanelSize.width or 424, self.profile.healerManaPanelSize.height or 222)
            self.UI.PositionFromSaved(self.HealerManaPanel, self.profile.healerManaPanelPosition, "RIGHT", -84, -78)
        end
        if self.HealerManaRestoreButton then
            self.UI.PositionFromSaved(self.HealerManaRestoreButton, self.profile.healerManaRestoreButtonPosition, "RIGHT", -84, -78)
        end
    end

    if self.UpdateMinimapButton then
        self:UpdateMinimapButton()
    end
    if self.UpdatePanicButton then
        self:UpdatePanicButton()
    end

    return true
end
