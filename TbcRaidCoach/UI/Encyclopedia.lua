local ADDON_NAME, ns = ...
local Addon = TbcRaidCoach
local UI = Addon.UI

local function addEscFrame(name)
    if not UISpecialFrames then
        return
    end
    for _, existing in ipairs(UISpecialFrames) do
        if existing == name then
            return
        end
    end
    table.insert(UISpecialFrames, name)
end

local raidPhaseGroups = {
    { id = "phase1", label = "Phase 1", raids = { "karazhan", "gruuls_lair", "magtheridons_lair" } },
    { id = "phase2", label = "Phase 2", raids = { "serpentshrine_cavern", "tempest_keep" } },
    { id = "phase3", label = "Phase 3", raids = { "mount_hyjal", "black_temple" } },
    { id = "phase4", label = "Phase 4", raids = { "zulaman" } },
    { id = "phase5", label = "Phase 5", raids = { "sunwell_plateau" } },
}

local function buildRaidPhaseGroups(addon)
    local used = {}
    local groups = {}

    for _, group in ipairs(raidPhaseGroups) do
        local raids = {}
        for _, raidId in ipairs(group.raids) do
            if addon.raids and addon.raids[raidId] then
                table.insert(raids, raidId)
                used[raidId] = true
            end
        end
        if #raids > 0 then
            table.insert(groups, { id = group.id, label = group.label, raids = raids })
        end
    end

    local other = {}
    for _, raidId in ipairs(addon.raidOrder or {}) do
        if not used[raidId] then
            table.insert(other, raidId)
        end
    end
    if #other > 0 then
        table.insert(groups, { id = "other", label = "Other", raids = other })
    end

    return groups
end

local function getPhaseGroupIdForRaid(raidId)
    for _, group in ipairs(raidPhaseGroups) do
        for _, groupRaidId in ipairs(group.raids) do
            if groupRaidId == raidId then
                return group.id
            end
        end
    end
    return "other"
end

local function alignButtonText(button, xOffset, width)
    local text = button and button:GetFontString()
    if not text then
        return
    end
    text:ClearAllPoints()
    text:SetPoint("LEFT", button, "LEFT", xOffset or 8, 0)
    text:SetWidth(width or math.max(20, button:GetWidth() - (xOffset or 8) - 6))
    text:SetJustifyH("LEFT")
end

local function getEncounterSignal(addon, encounter)
    local highest = 0
    local hasAssignment = false

    for _, ability in ipairs(encounter.abilities or {}) do
        highest = math.max(highest, addon:GetAlertPriority(ability.priority))
        if ability.priority == "assigned_due" or ability.assignmentType then
            hasAssignment = true
        end
    end

    local templates = addon.GetAssignmentTemplates and addon:GetAssignmentTemplates(encounter.id) or {}
    if templates and #templates > 0 then
        hasAssignment = true
    end

    if highest >= 90 then
        return "danger", "Survival", "This boss has mechanics where late movement or survival response can kill players."
    elseif hasAssignment then
        return "selected", "Needs Setup", "This boss has templates or mechanics that should be assigned before pull."
    elseif highest >= 60 then
        return "expanded", "Role Tips", "This boss has role-specific coaching, but fewer strict assignments."
    end
    return nil, "Ready", "Basic awareness guide. Open the row for details."
end

local function copyParams(params)
    local copy = {}
    for key, value in pairs(params or {}) do
        copy[key] = value
    end
    return copy
end

local function sameParams(left, right)
    left = left or {}
    right = right or {}
    for key, value in pairs(left) do
        if tostring(value) ~= tostring(right[key]) then
            return false
        end
    end
    for key, value in pairs(right) do
        if tostring(value) ~= tostring(left[key]) then
            return false
        end
    end
    return true
end

local function profileNowMs()
    if debugprofilestop then
        return debugprofilestop()
    end
    return (GetTime and GetTime() or 0) * 1000
end

local function measuredProvider(addon, providerId, fallback, callback)
    if type(callback) ~= "function" then
        return fallback
    end
    if addon and addon.MeasureProvider then
        local value = addon:MeasureProvider(providerId, callback)
        if value == nil then
            return fallback
        end
        return value
    end
    local value = callback()
    if value == nil then
        return fallback
    end
    return value
end

local function copyMainView(view)
    if not view then
        return nil
    end
    return {
        kind = view.kind,
        id = view.id,
        params = copyParams(view.params),
        scroll = view.scroll,
    }
end

local function sameMainView(left, right)
    if not left or not right then
        return false
    end
    if left.kind ~= right.kind or left.id ~= right.id then
        return false
    end
    if left.kind == "route" then
        return sameParams(left.params, right.params)
    end
    return true
end

local function fallbackToSafeRoute(addon, attemptedRouteId, attemptedParams, options)
    options = options or {}
    if attemptedRouteId then
        addon:Print("Could not open " .. tostring(attemptedRouteId) .. "; showing raid home instead.")
    end
    addon.mainBackStack = addon.mainBackStack or {}
    return addon:ShowRaidHome({
        skipHistory = true,
        replace = true,
        routeId = "raids.home",
        routeParams = attemptedParams,
    })
end

function Addon:CaptureMainView()
    if self.currentMainRoute then
        local route = copyMainView(self.currentMainRoute)
        route.scroll = self:GetMainViewScroll()
        return route
    end
    if self.selectedMainTab == "home" then
        return { kind = "home", id = "home" }
    elseif self.selectedMainTab == "guide" then
        if self.selectedEncounterId then
            return { kind = "boss", id = self.selectedEncounterId }
        elseif self.selectedRaidId then
            return { kind = "raid", id = self.selectedRaidId }
        end
    elseif self.selectedMainTab then
        return { kind = "tab", id = self.selectedMainTab }
    end
    return nil
end

local function setScrollValue(scrollFrame, value)
    if not scrollFrame or not value then
        return
    end
    value = math.max(0, tonumber(value) or 0)
    local maxScroll = scrollFrame.GetVerticalScrollRange and scrollFrame:GetVerticalScrollRange() or value
    value = math.min(value, maxScroll or value)
    scrollFrame:SetVerticalScroll(value)
    if scrollFrame.GetName then
        local name = scrollFrame:GetName()
        local scrollbar = name and _G[name .. "ScrollBar"] or nil
        if scrollbar then
            scrollbar:SetValue(value)
        end
    end
end

function Addon:GetMainViewScroll()
    local frame = self.MainFrame
    if not frame then
        return 0
    end
    if frame.bossLayout and frame.bossLayout:IsShown() and frame.bossScroll then
        return frame.bossScroll:GetVerticalScroll() or 0
    end
    if frame.scroll then
        return frame.scroll:GetVerticalScroll() or 0
    end
    return 0
end

function Addon:ApplyMainViewScroll(value)
    local frame = self.MainFrame
    if not frame or not value then
        return
    end
    local scrollFrame = frame.scroll
    if frame.bossLayout and frame.bossLayout:IsShown() and frame.bossScroll then
        scrollFrame = frame.bossScroll
    end
    setScrollValue(scrollFrame, value)
    if C_Timer and C_Timer.After then
        C_Timer.After(0, function()
            setScrollValue(scrollFrame, value)
        end)
    end
end

function Addon:PushMainView(target, options)
    if self.restoringMainView or (options and (options.skipHistory or options.replace)) then
        return
    end

    local current = self:CaptureMainView()
    if not current or sameMainView(current, target) then
        return
    end

    self.mainBackStack = self.mainBackStack or {}
    if not sameMainView(self.mainBackStack[#self.mainBackStack], current) then
        table.insert(self.mainBackStack, copyMainView(current))
    end
    while #self.mainBackStack > 12 do
        table.remove(self.mainBackStack, 1)
    end
end

function Addon:ShowMainView(view)
    if not view then
        return
    end

    self.restoringMainView = true
    if view.kind == "route" then
        self:ShowRoute(view, { skipHistory = true, restoreScroll = view.scroll })
    elseif view.kind == "boss" then
        self:ShowBossGuide(view.id, { skipHistory = true })
    elseif view.kind == "raid" then
        self:ShowRaidOverview(view.id, { skipHistory = true })
    elseif view.kind == "home" then
        self:ShowCoachHomeInFrame({ skipHistory = true, routeId = "home" })
    elseif view.kind == "tab" then
        if view.id == "health" then
            self:ShowHealthCheckInFrame()
        elseif view.id == "raidLead" then
            self:ShowRaidLeaderConsoleInFrame()
        elseif view.id == "settings" then
            self:ShowSettingsInFrame()
        elseif view.id == "assign" then
            self:ShowAssignmentBoardInFrame()
        elseif view.id == "strategy" then
            self:ShowStrategyEditorInFrame()
        elseif view.id == "history" then
            self:ShowHistoryDashboardInFrame()
        elseif view.id == "diagnostics" then
            self:ShowDiagnosticsInFrame()
        elseif view.id == "prepull" then
            self:ShowPrePullChecklistInFrame({ skipHistory = true })
        elseif view.id == "review" then
            self:ShowRaidNightReviewInFrame()
        elseif view.id == "memory" then
            self:ShowRaidMemoryInFrame()
        elseif view.id == "recorder" then
            self:ShowRecorderAnalysisInFrame()
        elseif view.id == "pullplan" then
            self:ShowPullPlanInFrame()
        elseif view.id == "modelcal" then
            self:ShowModelCalibrationInFrame()
        elseif view.id == "setup" then
            self:ShowFirstRunSetup({ skipHistory = true })
        end
    end
    self.restoringMainView = nil
    self:ApplyMainViewScroll(view.scroll)
    self:RefreshBackButton()
end

function Addon:GoBack()
    local stack = self.mainBackStack or {}
    local view = table.remove(stack)
    self.mainBackStack = stack
    self:ShowMainView(view)
end

function Addon:NavigateToRoute(routeId, params, options)
    return self:ShowRoute({ kind = "route", id = routeId, params = copyParams(params) }, options)
end

function Addon:GetCurrentRouteId()
    return self.currentMainRoute and self.currentMainRoute.id or nil
end

function Addon:GetCurrentRouteParams()
    return self.currentMainRoute and self.currentMainRoute.params or {}
end

function Addon:CloseEncyclopedia()
    local frame = self.MainFrame
    if not frame then
        return
    end
    local view = self.CaptureMainView and self:CaptureMainView() or nil
    if view then
        self.lastClosedMainView = copyMainView(view)
    end
    if frame.quickJump then
        frame.quickJump:ClearFocus()
    end
    if GameTooltip then
        GameTooltip:Hide()
    end
    frame:Hide()
end

function Addon:MainRouteOptions(defaultRouteId, options, params)
    options = options or {}
    local routeParams = options.routeParams
    if params then
        local hasExisting = false
        for _ in pairs(routeParams or {}) do
            hasExisting = true
            break
        end
        if not hasExisting then
            routeParams = params
        end
    end
    return {
        routeId = options.routeId or defaultRouteId,
        routeParams = routeParams,
        skipHistory = options.skipHistory,
        replace = options.replace,
    }
end

local function routeCrumb(label, routeId, params)
    return { label = label, routeId = routeId, params = params }
end

local function shortCrumb(value, fallback)
    value = tostring(value or fallback or "")
    if value == "" then
        value = "Unknown"
    end
    if value:len() > 26 then
        value = value:sub(1, 23) .. "..."
    end
    return value
end

function Addon:GetRouteBreadcrumbs(route)
    route = route or self.currentMainRoute or {}
    local params = route.params or {}
    local id = route.id
    local crumbs = { routeCrumb("Today", "home") }
    local toolLabels = {
        ["tools.health"] = "Health",
        ["tools.settings"] = "Settings",
        ["tools.diagnostics"] = "Diagnostics",
        ["tools.palette"] = "Palette",
        ["tools.validation"] = "Validation",
        ["tools.history"] = "History",
        ["tools.quality"] = "Data Quality",
        ["tools.compare"] = "Compare",
        ["tools.personalprep"] = "Personal Prep",
        ["tools.timeline"] = "Timeline",
        ["tools.pullreplay"] = "Pull Replay",
        ["tools.assignsuggest"] = "Assign Suggest",
        ["tools.assignmentdiff"] = "Assignment Diff",
        ["tools.readiness"] = "Readiness",
        ["tools.commandmode"] = "Command Mode",
        ["tools.commander"] = "Commander",
        ["tools.announcer"] = "Announce",
        ["tools.comp"] = "Comp",
        ["tools.autofill"] = "Autofill",
        ["tools.raidplan"] = "Raid Plan",
        ["tools.heatmap"] = "Heatmap",
        ["tools.lootpriority"] = "Loot Priority",
        ["tools.lootbrowser"] = "Loot Browser",
        ["tools.lootdecision"] = "Loot Decision",
        ["tools.loothistory"] = "Loot History",
        ["tools.upgrades"] = "Upgrades",
        ["tools.gearaudit"] = "Gear Audit",
        ["tools.coreraiders"] = "Core Raiders",
        ["tools.bossprogress"] = "Boss Progress",
        ["tools.practice"] = "Practice",
        ["tools.accountability"] = "Accountability",
        ["tools.postraid"] = "Post-Raid",
        ["tools.postreport"] = "Post Report",
        ["tools.dataeditor"] = "Data Editor",
        ["tools.workbench"] = "Workbench",
        ["tools.risk"] = "Player Risk",
        ["tools.mastery"] = "Mastery",
        ["tools.timelinebar"] = "Timeline Bar",
        ["tools.syncpack"] = "Sync Pack",
        ["tools.cache"] = "Cache Resolver",
        ["tools.officernotes"] = "Officer Notes",
        ["tools.playercompare"] = "Player Compare",
        ["tools.rosterdiff"] = "Roster Diff",
        ["tools.whoneeds"] = "Who Needs This",
        ["tools.confidence"] = "Confidence",
        ["tools.presets"] = "Presets",
        ["tools.checklist"] = "Checklist",
        ["tools.opsboard"] = "Ops Board",
        ["tools.assignaccount"] = "Assign Accountability",
        ["tools.lootsession"] = "Loot Session",
        ["tools.standby"] = "Standby",
        ["tools.weakness"] = "Weakness",
        ["tools.rolepager"] = "Role One-Pager",
        ["tools.autoscan"] = "Auto-Scan",
        ["tools.wishlistcoverage"] = "Wishlist Coverage",
        ["tools.notesurface"] = "Notes Everywhere",
        ["tools.encounterqa"] = "Encounter QA",
        ["tools.scorecard"] = "Scorecard",
        ["tools.notifications"] = "Notifications",
        ["tools.readymemory"] = "Ready Memory",
        ["tools.buffhistory"] = "Buff Compliance",
        ["tools.deathchain"] = "Death Chain",
        ["tools.cooldowns"] = "Cooldown Ledger",
        ["tools.trashroute"] = "Trash Route",
        ["tools.trashfarm"] = "Trash Farm",
        ["tools.pulldiscipline"] = "Pull Discipline",
        ["tools.strategyapproval"] = "Strategy Approval",
        ["tools.signupforecast"] = "Signup Forecast",
        ["tools.improvement"] = "Improvement",
        ["tools.farmstatus"] = "Farm Status",
        ["tools.looteconomy"] = "Loot Economy",
        ["tools.bossqachecklist"] = "Boss QA Checklist",
        ["tools.officerdashboard"] = "Officer Dashboard",
        ["tools.smarttodo"] = "Smart TODO",
        ["tools.raidcompleteness"] = "Raid Completeness",
        ["tools.officerpackv2"] = "Officer Pack v2",
        ["tools.trustv2"] = "Trust v2",
        ["tools.raidtimeline"] = "Raid Timeline",
        ["tools.rosterchurn"] = "Roster Churn",
        ["tools.wishlistconflicts"] = "Wishlist Conflicts",
        ["tools.autorecap"] = "Auto Recap",
        ["tools.confidencegate"] = "Confidence Gate",
        ["tools.annotations"] = "Annotations",
        ["tools.navhub"] = "Navigation Hub",
        ["tools.lootdesk"] = "Loot Desk",
        ["tools.rosterhub"] = "Roster Hub",
        ["tools.reviewhub"] = "Review Hub",
        ["tools.pullprephub"] = "Pull Prep Hub",
        ["tools.dataqahub"] = "Data QA Hub",
        ["tools.routesmoke"] = "Route Smoke",
        ["tools.importpreview"] = "Import Preview",
        ["tools.datasize"] = "Data Size",
        ["tools.raidlock"] = "Raid Lock",
        ["tools.gargulcorrelation"] = "Gargul Link",
        ["tools.benchoptimizer"] = "Bench Optimizer",
        ["tools.strategyhistory"] = "Strategy History",
        ["tools.absencestreaks"] = "Absence Streaks",
        ["tools.wishlistaging"] = "Wishlist Aging",
        ["tools.evidencev2"] = "Evidence v2",
        ["tools.changelog"] = "Changelog",
        ["tools.commandfavorites"] = "Command Favorites",
        ["tools.raidautopilot"] = "Raid Autopilot",
        ["tools.autolootdecision"] = "Loot Queue",
        ["tools.strategyversions"] = "Strategy Versions",
        ["tools.rosterhealth"] = "Roster Health",
        ["tools.gearchanges"] = "Gear Changes",
        ["tools.pullautopsy"] = "Pull Autopsy",
        ["tools.lootdrama"] = "Loot Drama",
        ["tools.raidplanner"] = "Split Planner",
        ["tools.officerrecap"] = "Officer Recap",
        ["tools.calloutboard"] = "Callouts",
        ["tools.datafixqueue"] = "Data Fix Queue",
        ["tools.timelinereplay"] = "Timeline Replay",
        ["tools.commandqueue"] = "Command Queue",
        ["tools.itemadoption"] = "Item Adoption",
        ["tools.timeraudit"] = "Timer Audit",
        ["tools.pullready"] = "Pull Snapshot",
        ["tools.lootreceipt"] = "Loot Receipt",
        ["tools.reliabilitytrend"] = "Reliability Trend",
        ["tools.farmdrift"] = "Farm Drift",
        ["tools.raidpace"] = "Raid Pace",
        ["tools.notetemplates"] = "Note Templates",
        ["tools.sessioncompare"] = "Session Compare",
        ["tools.assignmentquality"] = "Assignment Quality",
        ["tools.raidhealth"] = "Raid Health",
        ["tools.enhancements"] = "Enhancements",
        ["tools.resolvedqueue"] = "Resolved Queue",
        ["tools.assignv2"] = "Assign V2",
        ["tools.lootatlasv2"] = "Loot Atlas V2",
        ["tools.playerfilters"] = "Player Filters",
        ["tools.reviewinbox"] = "Review Inbox",
        ["tools.decisionhistory"] = "Decision History",
        ["tools.progressionready"] = "Progression Ready",
        ["tools.datafreshness"] = "Data Freshness",
        ["tools.rolecheatsheet"] = "Role Sheet",
        ["tools.exportvariants"] = "Export Variants",
        ["tools.svguard"] = "SV Guard",
        ["tools.bossdatascore"] = "Boss Data Score",
        ["tools.bisintel"] = "BiS Intel",
        ["tools.lootcouncilv2"] = "Loot Council V2",
        ["tools.timelinev2"] = "Timeline V2",
        ["tools.riskradar"] = "Risk Radar",
        ["tools.assignmentack"] = "Assignment Ack",
        ["tools.phasechecklist"] = "Phase Checklist",
        ["tools.rolecheatsheetv2"] = "Role Sheet V2",
        ["tools.repairinbox"] = "Repair Inbox",
        ["tools.syncv3"] = "Sync v3",
        ["tools.compactmode"] = "Compact Mode",
        ["tools.demoharness"] = "Demo Harness",
        ["tools.rolemode"] = "Role Mode",
        ["tools.pullbroadcast"] = "Pull Broadcast",
        ["tools.guidereality"] = "Guide Reality",
        ["tools.syncprivacy"] = "Sync Privacy",
        ["tools.watchdog"] = "Watchdog",
        ["tools.fixfirst"] = "Fix First",
        ["tools.personalcoach"] = "Personal Coach",
        ["tools.tradesafety"] = "Trade Safety",
        ["tools.voicescript"] = "Voice Script",
        ["tools.demotour"] = "Demo Tour",
        ["tools.regression"] = "Regression",
        ["tools.autofix"] = "Auto-Fix",
        ["tools.whiteboard"] = "Whiteboard",
        ["tools.raidnightmode"] = "Raid Night Mode",
        ["tools.syncdiff"] = "Sync Diff",
        ["tools.wishlisttemplates"] = "Wishlist Templates",
        ["tools.lootdrama2"] = "Loot Drama V2",
        ["tools.profiler"] = "Profiler",
        ["tools.socialmemory"] = "Social Memory",
        ["tools.qadashboard"] = "QA Dashboard",
        ["tools.capturegoals"] = "Capture Goals",
        ["tools.timercalibration"] = "Timer Calibration",
        ["tools.wipecauses"] = "Wipe Causes",
        ["tools.nextthirty"] = "Next 30",
        ["tools.assignmentconflicts"] = "Assignment Conflicts",
        ["tools.pullreality"] = "Ideal vs Real",
        ["tools.bestkill"] = "Best Kill",
        ["tools.bufftruth"] = "Buff Truth",
        ["tools.failureowners"] = "Failure Owners",
        ["tools.pullgate"] = "Pull Gate",
        ["tools.leadtimeline"] = "Lead Timeline",
        ["tools.healermana"] = "Healer Mana",
        ["tools.lootupgradepreview"] = "Upgrade Preview",
        ["tools.sourceaudit"] = "Source Audit",
        ["tools.autopilotv2"] = "Autopilot v2",
        ["tools.lockoutplanner"] = "Lockouts",
        ["tools.firsttimeraiders"] = "First-Time Raiders",
        ["tools.perfectux"] = "Perfect UX",
        ["tools.datadiffreview"] = "Data Diff Review",
        ["tools.externalexports"] = "External Exports",
        ["tools.inspectqueue"] = "Inspect Queue",
        ["tools.ownershipmatrix"] = "Ownership Matrix",
        ["tools.farmautomation"] = "Farm Automation",
        ["tools.improvementpack"] = "Improvement Pack",
        ["tools.timers"] = "Timers",
        ["tools.validationmode"] = "Validation Mode",
        ["tools.backup"] = "Backup",
        ["tools.sandbox"] = "Sandbox",
        ["tools.review"] = "Review",
        ["tools.recorder"] = "Recorder",
        ["tools.assignments"] = "Assignments",
        ["tools.strategy"] = "Strategy",
        ["tools.prepull"] = "Pre-Pull",
        ["tools.pullplan"] = "Pull Plan",
        ["tools.modelcal"] = "Model Calibration",
    }

    if id == "home" then
        return crumbs
    elseif id == "live.dashboard" then
        table.insert(crumbs, routeCrumb("Live Raid", "live.dashboard"))
    elseif id == "raids.home" then
        table.insert(crumbs, routeCrumb("Raids", "raids.home"))
    elseif id == "raid.detail" then
        local raid = self.raids and self.raids[params.raidId]
        table.insert(crumbs, routeCrumb("Raids", "raids.home"))
        table.insert(crumbs, routeCrumb(shortCrumb(raid and raid.name, params.raidId), "raid.detail", { raidId = params.raidId }))
    elseif id == "boss.guide" then
        local encounter = self:GetEncounter(params.encounterId)
        local raid = encounter and self.raids and self.raids[encounter.raidId] or nil
        table.insert(crumbs, routeCrumb("Raids", "raids.home"))
        if encounter and encounter.raidId then
            table.insert(crumbs, routeCrumb(shortCrumb(raid and raid.name, encounter.raidId), "raid.detail", { raidId = encounter.raidId }))
        end
        table.insert(crumbs, routeCrumb(shortCrumb(encounter and encounter.name, params.encounterId), "boss.guide", { encounterId = params.encounterId, section = params.section or "overview" }))
    elseif id == "memory.home" then
        table.insert(crumbs, routeCrumb("Guild", "memory.home"))
    elseif id == "memory.intel" then
        table.insert(crumbs, routeCrumb("Guild", "memory.home"))
        table.insert(crumbs, routeCrumb("Intel", "memory.intel"))
    elseif id == "memory.sessions" then
        table.insert(crumbs, routeCrumb("Guild", "memory.home"))
        table.insert(crumbs, routeCrumb("Recorded Raids", "memory.sessions"))
    elseif id == "memory.raidrosters" then
        table.insert(crumbs, routeCrumb("Guild", "memory.home"))
        table.insert(crumbs, routeCrumb("Raid Rosters", "memory.raidrosters"))
        if params.sessionId then
            local session = self.GetRaidMemorySession and self:GetRaidMemorySession(params.sessionId) or nil
            local sessionLabel = session and tostring(session.instanceName or "Raid") or "Raid"
            if session and session.startedAt and date then
                sessionLabel = date("%Y-%m-%d", session.startedAt) .. " " .. sessionLabel
            end
            table.insert(crumbs, routeCrumb(shortCrumb(sessionLabel, "Raid"), "memory.raidrosters", { sessionId = params.sessionId }))
        end
    elseif id == "memory.players" then
        table.insert(crumbs, routeCrumb("Guild", "memory.home"))
        table.insert(crumbs, routeCrumb("Players", "memory.players"))
    elseif id == "memory.loot" then
        table.insert(crumbs, routeCrumb("Guild", "memory.home"))
        table.insert(crumbs, routeCrumb("Loot", "memory.loot"))
    elseif id == "memory.council" then
        table.insert(crumbs, routeCrumb("Guild", "memory.home"))
        table.insert(crumbs, routeCrumb("Loot Council", "memory.council", { raidId = params.raidId }))
    elseif id == "memory.warnings" then
        table.insert(crumbs, routeCrumb("Guild", "memory.home"))
        table.insert(crumbs, routeCrumb("Player Warnings", "memory.warnings"))
    elseif id == "memory.attendance" then
        table.insert(crumbs, routeCrumb("Guild", "memory.home"))
        table.insert(crumbs, routeCrumb("Attendance", "memory.attendance"))
    elseif id == "memory.wishlist" then
        table.insert(crumbs, routeCrumb("Guild", "memory.home"))
        table.insert(crumbs, routeCrumb("Wishlist", "memory.wishlist"))
    elseif id == "memory.export" then
        table.insert(crumbs, routeCrumb("Guild", "memory.home"))
        table.insert(crumbs, routeCrumb("Reports", "memory.export", { sessionId = params.sessionId }))
    elseif id == "memory.session" then
        local session = self.GetRaidMemorySession and self:GetRaidMemorySession(params.sessionId) or nil
        local sessionLabel = "Raid"
        if session then
            sessionLabel = tostring(session.instanceName or "Raid")
            if session.startedAt and date then
                sessionLabel = date("%Y-%m-%d", session.startedAt) .. " " .. sessionLabel
            end
        end
        table.insert(crumbs, routeCrumb("Guild", "memory.home"))
        table.insert(crumbs, routeCrumb("Recorded Raids", "memory.sessions"))
        table.insert(crumbs, routeCrumb(shortCrumb(sessionLabel, "Raid"), "memory.session", { sessionId = params.sessionId }))
    elseif id == "memory.player" then
        table.insert(crumbs, routeCrumb("Guild", "memory.home"))
        table.insert(crumbs, routeCrumb("Players", "memory.players"))
        table.insert(crumbs, routeCrumb(shortCrumb(params.playerName or params.player, "Player"), "memory.player", { playerName = params.playerName or params.player }))
    elseif id == "tools.home" or toolLabels[id] then
        table.insert(crumbs, routeCrumb("More", "tools.home"))
        if id ~= "tools.home" then
            table.insert(crumbs, routeCrumb(toolLabels[id] or "Tool", id, params))
        end
    elseif id == "search.results" then
        table.insert(crumbs, routeCrumb("Search", "search.results", { query = params.query }))
    elseif id == "raidLead" then
        table.insert(crumbs, routeCrumb("Raid Lead", "raidLead"))
    end
    return crumbs
end

function Addon:RenderRouteBreadcrumbs(parent, y, route)
    local breadcrumbs = self:GetRouteBreadcrumbs(route)
    if not breadcrumbs or #breadcrumbs == 0 then
        return y
    end

    local width = parent._trcContentWidth or 836
    local x = 0
    local rowY = y
    for index, crumb in ipairs(breadcrumbs) do
        local label = tostring(crumb.label or "")
        local buttonWidth = math.min(170, math.max(54, label:len() * 7 + 20))
        if x > 0 and x + buttonWidth > width then
            x = 0
            rowY = rowY - 26
        end
        local button = UI.Track(parent, UI.CreateButton(nil, parent, label, buttonWidth, 21))
        button:SetPoint("TOPLEFT", parent, "TOPLEFT", x, rowY)
        UI.SetButtonAccent(button, index == #breadcrumbs and "selected" or "muted")
        button:SetScript("OnClick", function()
            if crumb.routeId and index ~= #breadcrumbs then
                Addon:NavigateToRoute(crumb.routeId, crumb.params, { replace = true })
            end
        end)
        x = x + buttonWidth + 4
        if index < #breadcrumbs then
            local separator = UI.Track(parent, UI.CreateText(parent, ">", "GameFontDisableSmall", 12, "CENTER"))
            separator:SetPoint("TOPLEFT", parent, "TOPLEFT", x, rowY - 3)
            separator:SetTextColor(UI.Theme.textMuted.r, UI.Theme.textMuted.g, UI.Theme.textMuted.b, 1)
            x = x + 16
        end
    end
    return rowY - 30
end

function Addon:AddRouteTabs(parent, y, tabs, selectedRouteId, selectedKey)
    local width = parent._trcContentWidth or 836
    local x = 0
    local rowY = y
    for _, tab in ipairs(tabs or {}) do
        local buttonWidth = tab.width or math.min(126, math.max(72, tostring(tab.label or ""):len() * 7 + 26))
        if x > 0 and x + buttonWidth > width then
            x = 0
            rowY = rowY - 30
        end
        local button = UI.Track(parent, UI.CreateButton(nil, parent, tab.label, buttonWidth, 24))
        button:SetPoint("TOPLEFT", parent, "TOPLEFT", x, rowY)
        local selected = (tab.routeId == selectedRouteId) and (not selectedKey or tab.key == selectedKey)
        UI.SetButtonAccent(button, selected and "selected" or (tab.state or nil))
        button:SetScript("OnClick", function()
            Addon:NavigateToRoute(tab.routeId, tab.params, { replace = true })
        end)
        if tab.tooltip then
            UI.AddTooltip(button, tab.label, tab.tooltip)
        end
        x = x + buttonWidth + 8
    end
    return rowY - 34
end

function Addon:RenderRouteFavoriteButton(parent, route, y)
    if not route or route.kind ~= "route" or not route.id or route.id == "home" or route.id == "search.results" then
        return
    end
    local width = parent._trcContentWidth or 836
    local favorite = self.IsRouteFavorite and self:IsRouteFavorite(route.id, route.params)
    local button = UI.Track(parent, UI.CreateButton(nil, parent, favorite and "Pinned" or "Pin", 72, 22))
    button:SetPoint("TOPRIGHT", parent, "TOPRIGHT", 0, y)
    UI.SetButtonAccent(button, favorite and "selected" or "muted")
    button:SetScript("OnClick", function()
        local pinned = Addon:ToggleRouteFavorite(route.id, route.params)
        Addon:Print(pinned and "Pinned current page." or "Unpinned current page.")
        Addon:NavigateToRoute(route.id, route.params, { replace = true })
    end)
    UI.AddTooltip(button, favorite and "Pinned" or "Pin Page", "Pinned pages appear on Today and More.")
end

function Addon:ShowRoute(route, options)
    if not route or not route.id then
        return
    end
    options = options or {}
    local params = copyParams(route.params)
    local routeOptions = {
        skipHistory = options.skipHistory,
        replace = options.replace,
        routeId = route.id,
        routeParams = params,
        restoreScroll = options.restoreScroll,
        section = params.section,
    }
    local function selectEncounterFromParams()
        local encounter = params.encounterId and self:GetEncounter(params.encounterId) or nil
        if encounter then
            self.selectedEncounterId = encounter.id
            self.selectedRaidId = encounter.raidId
        end
        return encounter
    end
    if self.TrackRecentRoute and not options.skipHistory and not options.replace then
        self:TrackRecentRoute(route.id, params)
    end

    if route.id == "home" then
        return self:ShowCoachHomeInFrame(routeOptions)
    elseif route.id == "live.dashboard" then
        return self:ShowLiveRaidDashboardInFrame(routeOptions)
    elseif route.id == "raids.home" then
        return self:ShowRaidHome(routeOptions)
    elseif route.id == "raid.detail" then
        return self:ShowRaidOverview(params.raidId, routeOptions)
    elseif route.id == "boss.guide" then
        return self:ShowBossGuide(params.encounterId, routeOptions)
    elseif route.id == "memory.home" then
        return self:ShowRaidMemoryInFrame(routeOptions)
    elseif route.id == "memory.intel" then
        return self:ShowRaidMemoryIntelligence(routeOptions)
    elseif route.id == "memory.sessions" then
        return self:ShowRaidMemorySessions(routeOptions)
    elseif route.id == "memory.raidrosters" then
        return self:ShowRaidMemoryRaidRosters(routeOptions)
    elseif route.id == "memory.players" then
        return self:ShowRaidMemoryPlayers(routeOptions)
    elseif route.id == "memory.loot" then
        return self:ShowRaidMemoryLoot(routeOptions)
    elseif route.id == "memory.council" then
        return self:ShowRaidMemoryLootCouncil(routeOptions)
    elseif route.id == "memory.warnings" then
        return self:ShowRaidMemoryWarnings(routeOptions)
    elseif route.id == "memory.attendance" then
        return self:ShowRaidMemoryAttendance(routeOptions)
    elseif route.id == "memory.wishlist" then
        return self:ShowRaidMemoryWishlist(routeOptions)
    elseif route.id == "memory.export" then
        return self:ShowRaidMemoryExport(params.sessionId, routeOptions)
    elseif route.id == "memory.session" then
        return self:ShowRaidMemorySessionDetail(params.sessionId, routeOptions)
    elseif route.id == "memory.wipereport" then
        return self:ShowRaidMemoryWipeReportInFrame(routeOptions)
    elseif route.id == "memory.pullreport" then
        return self:ShowRaidMemoryPullReportInFrame(routeOptions)
    elseif route.id == "memory.player" then
        return self:ShowRaidMemoryPlayerProfile(params.playerName or params.player, routeOptions)
    elseif route.id == "tools.home" then
        return self:ShowToolsHubInFrame(routeOptions)
    elseif route.id == "tools.health" then
        return self:ShowHealthCheckInFrame(routeOptions)
    elseif route.id == "tools.settings" then
        return self:ShowSettingsInFrame(routeOptions)
    elseif route.id == "tools.diagnostics" then
        return self:ShowDiagnosticsInFrame(routeOptions)
    elseif route.id == "tools.palette" then
        return self:ShowCommandPaletteInFrame(routeOptions)
    elseif route.id == "tools.validation" then
        selectEncounterFromParams()
        return self:ShowValidationPanel(routeOptions)
    elseif route.id == "tools.history" then
        selectEncounterFromParams()
        return self:ShowHistoryDashboardInFrame(routeOptions)
    elseif route.id == "tools.quality" then
        return self:ShowBossDataQualityInFrame(routeOptions)
    elseif route.id == "tools.compare" then
        return self:ShowGuideCompareInFrame(routeOptions)
    elseif route.id == "tools.personalprep" then
        return self:ShowPersonalPrepInFrame(routeOptions)
    elseif route.id == "tools.timeline" then
        return self:ShowRaidTimelineInFrame(selectEncounterFromParams(), routeOptions)
    elseif route.id == "tools.pullreplay" then
        return self:ShowPullReplayInFrame(selectEncounterFromParams(), routeOptions)
    elseif route.id == "tools.assignsuggest" then
        return self:ShowAssignmentSuggestionsInFrame(selectEncounterFromParams(), routeOptions)
    elseif route.id == "tools.assignmentdiff" then
        return self:ShowAssignmentDiffInFrame(selectEncounterFromParams(), routeOptions)
    elseif route.id == "tools.readiness" then
        return self:ShowRaidReadinessInFrame(selectEncounterFromParams(), routeOptions)
    elseif route.id == "tools.commandmode" then
        return self:ShowRaidCommandModeInFrame(selectEncounterFromParams(), routeOptions)
    elseif route.id == "tools.commander" then
        return self:ShowBetweenPullCommanderInFrame(selectEncounterFromParams(), routeOptions)
    elseif route.id == "tools.announcer" then
        return self:ShowOfficerAnnounceInFrame(selectEncounterFromParams(), routeOptions)
    elseif route.id == "tools.comp" then
        return self:ShowRaidCompAnalyzerInFrame(selectEncounterFromParams(), routeOptions)
    elseif route.id == "tools.autofill" then
        return self:ShowAssignmentAutofillInFrame(selectEncounterFromParams(), routeOptions)
    elseif route.id == "tools.raidplan" then
        return self:ShowRaidNightPlanInFrame(routeOptions)
    elseif route.id == "tools.heatmap" then
        return self:ShowMistakeHeatmapInFrame(routeOptions)
    elseif route.id == "tools.lootpriority" then
        return self:ShowLootPriorityHelperInFrame(routeOptions)
    elseif route.id == "tools.lootbrowser" then
        return self:ShowLootBrowserInFrame(routeOptions)
    elseif route.id == "tools.lootdecision" then
        return self:ShowLootDecisionCardInFrame(routeOptions)
    elseif route.id == "tools.loothistory" then
        return self:ShowLootHistoryTimelineInFrame(routeOptions)
    elseif route.id == "tools.upgrades" then
        return self:ShowUpgradeFinderInFrame(routeOptions)
    elseif route.id == "tools.gearaudit" then
        return self:ShowGearAuditInFrame(routeOptions)
    elseif route.id == "tools.coreraiders" then
        return self:ShowCoreRaiderScoreInFrame(routeOptions)
    elseif route.id == "tools.bossprogress" then
        return self:ShowBossProgressionMemoryInFrame(routeOptions)
    elseif route.id == "tools.practice" then
        return self:ShowMechanicPracticeInFrame(selectEncounterFromParams(), routeOptions)
    elseif route.id == "tools.accountability" then
        return self:ShowMechanicAccountabilityInFrame(routeOptions)
    elseif route.id == "tools.postraid" then
        return self:ShowPostRaidCoachInFrame(routeOptions)
    elseif route.id == "tools.postreport" then
        return self:ShowPostRaidReportExportInFrame(routeOptions)
    elseif route.id == "tools.dataeditor" then
        return self:ShowBossDataEditorInFrame(selectEncounterFromParams(), routeOptions)
    elseif route.id == "tools.workbench" then
        return self:ShowDataQualityWorkbenchInFrame(selectEncounterFromParams(), routeOptions)
    elseif route.id == "tools.risk" then
        return self:ShowPlayerRiskInFrame(routeOptions)
    elseif route.id == "tools.mastery" then
        return self:ShowBossMasteryInFrame(selectEncounterFromParams(), routeOptions)
    elseif route.id == "tools.timelinebar" then
        return self:ShowLiveTimelineBarInFrame(selectEncounterFromParams(), routeOptions)
    elseif route.id == "tools.syncpack" then
        return self:ShowOfficerSyncPackInFrame(routeOptions)
    elseif route.id == "tools.cache" then
        return self:ShowInspectCacheResolverInFrame(routeOptions)
    elseif route.id == "tools.officernotes" then
        return self:ShowOfficerNotesInFrame(routeOptions)
    elseif route.id == "tools.playercompare" then
        return self:ShowPlayerCompareInFrame(routeOptions)
    elseif route.id == "tools.rosterdiff" then
        return self:ShowRosterSnapshotDiffInFrame(routeOptions)
    elseif route.id == "tools.whoneeds" then
        return self:ShowWhoNeedsThisInFrame(routeOptions)
    elseif route.id == "tools.confidence" then
        return self:ShowDataConfidenceInFrame(routeOptions)
    elseif route.id == "tools.presets" then
        return self:ShowPresetExchangeInFrame(routeOptions)
    elseif route.id == "tools.checklist" then
        return self:ShowRaidNightChecklistAutomationInFrame(selectEncounterFromParams(), routeOptions)
    elseif route.id == "tools.opsboard" then
        return self:ShowLiveOpsBoardInFrame(selectEncounterFromParams(), routeOptions)
    elseif route.id == "tools.assignaccount" then
        return self:ShowAssignmentAccountabilityInFrame(selectEncounterFromParams(), routeOptions)
    elseif route.id == "tools.lootsession" then
        return self:ShowLootCouncilSessionModeInFrame(routeOptions)
    elseif route.id == "tools.standby" then
        return self:ShowStandbyFairnessInFrame(routeOptions)
    elseif route.id == "tools.weakness" then
        return self:ShowProgressionWeaknessDashboardInFrame(routeOptions)
    elseif route.id == "tools.rolepager" then
        return self:ShowRoleOnePagerInFrame(selectEncounterFromParams(), routeOptions)
    elseif route.id == "tools.autoscan" then
        return self:ShowRaidStartAutoScanInFrame(routeOptions)
    elseif route.id == "tools.wishlistcoverage" then
        return self:ShowWishlistCoverageInFrame(routeOptions)
    elseif route.id == "tools.notesurface" then
        return self:ShowOfficerNoteSurfaceInFrame(routeOptions)
    elseif route.id == "tools.encounterqa" then
        return self:ShowEncounterQAModeInFrame(selectEncounterFromParams(), routeOptions)
    elseif route.id == "tools.scorecard" then
        return self:ShowRaidRecapScorecardInFrame(routeOptions)
    elseif route.id == "tools.notifications" then
        return self:ShowNotificationRulesInFrame(routeOptions)
    elseif route.id == "tools.readymemory" then
        return self:ShowReadyCheckMemoryInFrame(routeOptions)
    elseif route.id == "tools.buffhistory" then
        return self:ShowBuffComplianceHistoryInFrame(selectEncounterFromParams(), routeOptions)
    elseif route.id == "tools.deathchain" then
        return self:ShowDeathChainAnalyzerInFrame(routeOptions)
    elseif route.id == "tools.cooldowns" then
        return self:ShowCooldownLedgerInFrame(selectEncounterFromParams(), routeOptions)
    elseif route.id == "tools.trashroute" then
        return self:ShowTrashRouteCoachInFrame(routeOptions)
    elseif route.id == "tools.trashfarm" then
        return self:ShowTrashFarmInFrame(routeOptions)
    elseif route.id == "tools.pulldiscipline" then
        return self:ShowPullDisciplineInFrame(routeOptions)
    elseif route.id == "tools.strategyapproval" then
        return self:ShowStrategyApprovalInFrame(routeOptions)
    elseif route.id == "tools.signupforecast" then
        return self:ShowSignupForecastInFrame(routeOptions)
    elseif route.id == "tools.improvement" then
        return self:ShowPlayerImprovementTimelineInFrame(routeOptions)
    elseif route.id == "tools.farmstatus" then
        return self:ShowBossFarmStatusInFrame(selectEncounterFromParams(), routeOptions)
    elseif route.id == "tools.looteconomy" then
        return self:ShowLootEconomyInFrame(routeOptions)
    elseif route.id == "tools.bossqachecklist" then
        return self:ShowBossQAChecklistInFrame(selectEncounterFromParams(), routeOptions)
    elseif route.id == "tools.officerdashboard" then
        return self:ShowUnifiedOfficerDashboardInFrame(selectEncounterFromParams(), routeOptions)
    elseif route.id == "tools.smarttodo" then
        return self:ShowSmartTodoInFrame(selectEncounterFromParams(), routeOptions)
    elseif route.id == "tools.raidcompleteness" then
        return self:ShowRaidCompletenessInFrame(routeOptions)
    elseif route.id == "tools.officerpackv2" then
        return self:ShowOfficerPackV2InFrame(routeOptions)
    elseif route.id == "tools.trustv2" then
        return self:ShowPlayerTrustV2InFrame(routeOptions)
    elseif route.id == "tools.raidtimeline" then
        return self:ShowRaidNightTimelineRecordedInFrame(routeOptions)
    elseif route.id == "tools.rosterchurn" then
        return self:ShowRosterChurnInFrame(routeOptions)
    elseif route.id == "tools.wishlistconflicts" then
        return self:ShowWishlistConflictFinderInFrame(routeOptions)
    elseif route.id == "tools.autorecap" then
        return self:ShowAutoRaidRecapInFrame(routeOptions)
    elseif route.id == "tools.confidencegate" then
        return self:ShowEncounterConfidenceGateInFrame(selectEncounterFromParams(), routeOptions)
    elseif route.id == "tools.annotations" then
        return self:ShowOfficerAnnotationsInFrame(routeOptions)
    elseif route.id == "tools.navhub" then
        return self:ShowNavigationHubInFrame(routeOptions)
    elseif route.id == "tools.lootdesk" then
        return self:ShowLootDeskHubInFrame(routeOptions)
    elseif route.id == "tools.rosterhub" then
        return self:ShowRosterHubInFrame(routeOptions)
    elseif route.id == "tools.reviewhub" then
        return self:ShowRaidReviewHubInFrame(routeOptions)
    elseif route.id == "tools.pullprephub" then
        return self:ShowPullPrepHubInFrame(routeOptions)
    elseif route.id == "tools.dataqahub" then
        return self:ShowDataQAHubInFrame(routeOptions)
    elseif route.id == "tools.routesmoke" then
        return self:ShowRouteSmokeTestInFrame(routeOptions)
    elseif route.id == "tools.importpreview" then
        return self:ShowOfficerPackImportPreviewInFrame(routeOptions)
    elseif route.id == "tools.datasize" then
        return self:ShowSavedDataSizeInspectorInFrame(routeOptions)
    elseif route.id == "tools.raidlock" then
        return self:ShowRaidNightLockInFrame(routeOptions)
    elseif route.id == "tools.gargulcorrelation" then
        return self:ShowGargulCorrelationInFrame(routeOptions)
    elseif route.id == "tools.benchoptimizer" then
        return self:ShowBenchRotationOptimizerInFrame(routeOptions)
    elseif route.id == "tools.strategyhistory" then
        return self:ShowBossStrategyHistoryInFrame(selectEncounterFromParams(), routeOptions)
    elseif route.id == "tools.absencestreaks" then
        return self:ShowPlayerAbsenceStreaksInFrame(routeOptions)
    elseif route.id == "tools.wishlistaging" then
        return self:ShowWishlistAgingInFrame(routeOptions)
    elseif route.id == "tools.evidencev2" then
        return self:ShowEncounterEvidenceV2InFrame(selectEncounterFromParams(), routeOptions)
    elseif route.id == "tools.changelog" then
        return self:ShowOfficerChangelogInFrame(routeOptions)
    elseif route.id == "tools.commandfavorites" then
        return self:ShowCommandFavoritesInFrame(routeOptions)
    elseif route.id == "tools.raidautopilot" then
        return self:ShowRaidFlowAutopilotInFrame(routeOptions)
    elseif route.id == "tools.autolootdecision" then
        return self:ShowAutoOpenLootDecisionInFrame(routeOptions)
    elseif route.id == "tools.strategyversions" then
        return self:ShowStrategyVersionsInFrame(routeOptions)
    elseif route.id == "tools.rosterhealth" then
        return self:ShowRosterHealthPanelInFrame(routeOptions)
    elseif route.id == "tools.gearchanges" then
        return self:ShowGearChangeHistoryInFrame(routeOptions)
    elseif route.id == "tools.pullautopsy" then
        return self:ShowBossPullAutopsyInFrame(selectEncounterFromParams(), routeOptions)
    elseif route.id == "tools.lootdrama" then
        return self:ShowLootDramaPreventionInFrame(routeOptions)
    elseif route.id == "tools.raidplanner" then
        return self:ShowRaidSplitPlannerInFrame(routeOptions)
    elseif route.id == "tools.officerrecap" then
        return self:ShowOfficerRecapWriterInFrame(routeOptions)
    elseif route.id == "tools.calloutboard" then
        return self:ShowLiveBossCalloutBoardInFrame(selectEncounterFromParams(), routeOptions)
    elseif route.id == "tools.datafixqueue" then
        return self:ShowDataFixQueueInFrame(routeOptions)
    elseif route.id == "tools.timelinereplay" then
        return self:ShowRaidTimelineReplayInFrame(routeOptions)
    elseif route.id == "tools.commandqueue" then
        return self:ShowRaidNightCommandQueueInFrame(routeOptions)
    elseif route.id == "tools.itemadoption" then
        return self:ShowWonItemAdoptionTrackerInFrame(routeOptions)
    elseif route.id == "tools.timeraudit" then
        return self:ShowBossTimerAccuracyAuditInFrame(selectEncounterFromParams(), routeOptions)
    elseif route.id == "tools.pullready" then
        return self:ShowPullReadySnapshotExportInFrame(selectEncounterFromParams(), routeOptions)
    elseif route.id == "tools.lootreceipt" then
        return self:ShowLootDecisionReceiptInFrame(routeOptions)
    elseif route.id == "tools.reliabilitytrend" then
        return self:ShowPlayerReliabilityTrendInFrame(routeOptions)
    elseif route.id == "tools.farmdrift" then
        return self:ShowBossFarmDriftDetectorInFrame(routeOptions)
    elseif route.id == "tools.raidpace" then
        return self:ShowRaidPaceCoachInFrame(routeOptions)
    elseif route.id == "tools.notetemplates" then
        return self:ShowOfficerNoteTemplatesInFrame(routeOptions)
    elseif route.id == "tools.sessioncompare" then
        return self:ShowRaidSessionComparisonInFrame(routeOptions)
    elseif route.id == "tools.assignmentquality" then
        return self:ShowAssignmentMemoryQualityInFrame(selectEncounterFromParams(), routeOptions)
    elseif route.id == "tools.raidhealth" then
        return self:ShowRaidHealthScoreInFrame(routeOptions)
    elseif route.id == "tools.enhancements" then
        return self:ShowEnhancementResolverInFrame(routeOptions)
    elseif route.id == "tools.resolvedqueue" then
        return self:ShowResolvedOfficerQueueInFrame(routeOptions)
    elseif route.id == "tools.assignv2" then
        return self:ShowBossAssignmentsV2InFrame(selectEncounterFromParams(), routeOptions)
    elseif route.id == "tools.lootatlasv2" then
        return self:ShowLootAtlasV2InFrame(routeOptions)
    elseif route.id == "tools.playerfilters" then
        return self:ShowPlayerProfileFiltersInFrame(routeOptions)
    elseif route.id == "tools.reviewinbox" then
        return self:ShowRaidReviewInboxInFrame(routeOptions)
    elseif route.id == "tools.decisionhistory" then
        return self:ShowOfficerDecisionHistoryInFrame(routeOptions)
    elseif route.id == "tools.progressionready" then
        return self:ShowProgressionReadinessInFrame(selectEncounterFromParams(), routeOptions)
    elseif route.id == "tools.datafreshness" then
        return self:ShowDataFreshnessInFrame(routeOptions)
    elseif route.id == "tools.rolecheatsheet" then
        return self:ShowClassRoleCheatSheetInFrame(selectEncounterFromParams(), routeOptions)
    elseif route.id == "tools.exportvariants" then
        return self:ShowReportExportVariantsInFrame(routeOptions)
    elseif route.id == "tools.svguard" then
        return self:ShowSavedVariablesGuardInFrame(routeOptions)
    elseif route.id == "tools.bossdatascore" then
        return self:ShowBossDataConfidenceScoreInFrame(selectEncounterFromParams(), routeOptions)
    elseif route.id == "tools.bisintel" then
        return self:ShowBiSWishlistIntelligenceInFrame(routeOptions)
    elseif route.id == "tools.lootcouncilv2" then
        return self:ShowLiveLootCouncilV2InFrame(routeOptions)
    elseif route.id == "tools.timelinev2" then
        return self:ShowRaidNightTimelineV2InFrame(routeOptions)
    elseif route.id == "tools.riskradar" then
        return self:ShowPlayerRiskRadarInFrame(routeOptions)
    elseif route.id == "tools.assignmentack" then
        return self:ShowAssignmentAcknowledgementInFrame(selectEncounterFromParams(), routeOptions)
    elseif route.id == "tools.phasechecklist" then
        return self:ShowPhasePullChecklistInFrame(selectEncounterFromParams(), routeOptions)
    elseif route.id == "tools.rolecheatsheetv2" then
        return self:ShowRoleCheatSheetV2InFrame(selectEncounterFromParams(), routeOptions)
    elseif route.id == "tools.repairinbox" then
        return self:ShowDataRepairInboxInFrame(routeOptions)
    elseif route.id == "tools.syncv3" then
        return self:ShowOfficerSyncV3InFrame(routeOptions)
    elseif route.id == "tools.compactmode" then
        return self:ShowCompactRaidModeInFrame(routeOptions)
    elseif route.id == "tools.demoharness" then
        return self:ShowDemoHarnessInFrame(routeOptions)
    elseif route.id == "tools.rolemode" then
        return self:ShowRoleHomeModeInFrame(routeOptions)
    elseif route.id == "tools.pullbroadcast" then
        return self:ShowPullReadinessBroadcastInFrame(selectEncounterFromParams(), routeOptions)
    elseif route.id == "tools.guidereality" then
        return self:ShowObservedGuideRealityInFrame(selectEncounterFromParams(), routeOptions)
    elseif route.id == "tools.syncprivacy" then
        return self:ShowOfficerSyncPrivacyInFrame(routeOptions)
    elseif route.id == "tools.watchdog" then
        return self:ShowRuntimeWatchdogInFrame(routeOptions)
    elseif route.id == "tools.fixfirst" then
        return self:ShowFixFirstInFrame(selectEncounterFromParams(), routeOptions)
    elseif route.id == "tools.personalcoach" then
        return self:ShowPersonalWeaknessCoachingInFrame(selectEncounterFromParams(), routeOptions)
    elseif route.id == "tools.tradesafety" then
        return self:ShowLootTradeSafetyInFrame(routeOptions)
    elseif route.id == "tools.voicescript" then
        return self:ShowRaidLeadVoiceScriptInFrame(selectEncounterFromParams(), routeOptions)
    elseif route.id == "tools.demotour" then
        return self:ShowFirstRunDemoTourInFrame(routeOptions)
    elseif route.id == "tools.regression" then
        return self:ShowEncounterRegressionSimulatorInFrame(selectEncounterFromParams(), routeOptions)
    elseif route.id == "tools.autofix" then
        return self:ShowBossDataAutoFixerInFrame(selectEncounterFromParams(), routeOptions)
    elseif route.id == "tools.whiteboard" then
        return self:ShowAssignmentWhiteboardInFrame(selectEncounterFromParams(), routeOptions)
    elseif route.id == "tools.raidnightmode" then
        return self:ShowRaidNightModeInFrame(routeOptions)
    elseif route.id == "tools.syncdiff" then
        return self:ShowOfficerSyncDiffInFrame(routeOptions)
    elseif route.id == "tools.wishlisttemplates" then
        return self:ShowWishlistTemplateBuilderInFrame(routeOptions)
    elseif route.id == "tools.lootdrama2" then
        return self:ShowLootDramaPreventionV2InFrame(routeOptions)
    elseif route.id == "tools.profiler" then
        return self:ShowPerformanceProfilerInFrame(routeOptions)
    elseif route.id == "tools.socialmemory" then
        return self:ShowSocialMemoryInFrame(routeOptions)
    elseif route.id == "tools.qadashboard" then
        return self:ShowFullQADashboardInFrame(routeOptions)
    elseif route.id == "tools.capturegoals" then
        return self:ShowLiveRecorderCaptureGoalsInFrame(selectEncounterFromParams(), routeOptions)
    elseif route.id == "tools.timercalibration" then
        return self:ShowObservedTimerCalibrationInFrame(selectEncounterFromParams(), routeOptions)
    elseif route.id == "tools.wipecauses" then
        return self:ShowWipeRootCauseClassifierInFrame(selectEncounterFromParams(), routeOptions)
    elseif route.id == "tools.nextthirty" then
        return self:ShowNextThirtySecondsInFrame(selectEncounterFromParams(), routeOptions)
    elseif route.id == "tools.assignmentconflicts" then
        return self:ShowAssignmentConflictDetectorInFrame(selectEncounterFromParams(), routeOptions)
    elseif route.id == "tools.pullreality" then
        return self:ShowIdealPullRealityComparatorInFrame(selectEncounterFromParams(), routeOptions)
    elseif route.id == "tools.bestkill" then
        return self:ShowBestKillReplayInFrame(selectEncounterFromParams(), routeOptions)
    elseif route.id == "tools.bufftruth" then
        return self:ShowConsumableBuffTruthInFrame(selectEncounterFromParams(), routeOptions)
    elseif route.id == "tools.failureowners" then
        return self:ShowMechanicFailureOwnershipInFrame(selectEncounterFromParams(), routeOptions)
    elseif route.id == "tools.pullgate" then
        return self:ShowPullReadinessAutoGateInFrame(selectEncounterFromParams(), routeOptions)
    elseif route.id == "tools.leadtimeline" then
        return self:ShowRaidLeadTimelineOverlayInFrame(selectEncounterFromParams(), routeOptions)
    elseif route.id == "tools.healermana" then
        return self:ShowHealerManaMonitorInFrame(routeOptions)
    elseif route.id == "tools.lootupgradepreview" then
        return self:ShowLootUpgradePreviewInFrame(routeOptions)
    elseif route.id == "tools.sourceaudit" then
        return self:ShowBossDataSourceAuditInFrame(selectEncounterFromParams(), routeOptions)
    elseif route.id == "tools.autopilotv2" then
        return self:ShowRaidNightAutopilotV2InFrame(routeOptions)
    elseif route.id == "tools.lockoutplanner" then
        return self:ShowRaidLockoutPlannerInFrame(routeOptions)
    elseif route.id == "tools.firsttimeraiders" then
        return self:ShowFirstTimeRaiderAssistantInFrame(routeOptions)
    elseif route.id == "tools.perfectux" then
        return self:ShowPerfectUXSuiteInFrame(routeOptions)
    elseif route.id == "tools.datadiffreview" then
        return self:ShowBossDataDiffReviewInFrame(selectEncounterFromParams(), routeOptions)
    elseif route.id == "tools.externalexports" then
        return self:ShowExternalExportHelpersInFrame(selectEncounterFromParams(), routeOptions)
    elseif route.id == "tools.inspectqueue" then
        return self:ShowReadinessInspectionQueueInFrame(routeOptions)
    elseif route.id == "tools.ownershipmatrix" then
        return self:ShowMechanicOwnershipMatrixInFrame(selectEncounterFromParams(), routeOptions)
    elseif route.id == "tools.farmautomation" then
        return self:ShowBossFarmAutomationInFrame(routeOptions)
    elseif route.id == "tools.improvementpack" then
        return self:ShowPostRaidImprovementPackInFrame(routeOptions)
    elseif route.id == "tools.timers" then
        return self:ShowBossModTimerIntelligenceInFrame(selectEncounterFromParams(), routeOptions)
    elseif route.id == "tools.validationmode" then
        return self:ShowGuideValidationModeInFrame(selectEncounterFromParams(), routeOptions)
    elseif route.id == "tools.backup" then
        return self:ShowSavedDataBackupInFrame(routeOptions)
    elseif route.id == "tools.sandbox" then
        return self:ShowTestSandboxInFrame(routeOptions)
    elseif route.id == "tools.review" then
        return self:ShowRaidNightReviewInFrame(routeOptions)
    elseif route.id == "tools.recorder" then
        return self:ShowRecorderAnalysisInFrame(routeOptions)
    elseif route.id == "tools.assignments" then
        selectEncounterFromParams()
        return self:ShowAssignmentBoardInFrame(routeOptions)
    elseif route.id == "tools.strategy" then
        selectEncounterFromParams()
        return self:ShowStrategyEditorInFrame(routeOptions)
    elseif route.id == "tools.prepull" then
        selectEncounterFromParams()
        return self:ShowPrePullChecklistInFrame(routeOptions)
    elseif route.id == "tools.pullplan" then
        return self:ShowPullPlanInFrame(selectEncounterFromParams(), routeOptions)
    elseif route.id == "tools.modelcal" then
        return self:ShowModelCalibrationInFrame(selectEncounterFromParams(), routeOptions)
    elseif route.id == "raidLead" then
        return self:ShowRaidLeaderConsoleInFrame(routeOptions)
    elseif route.id == "search.results" then
        return self:ShowQuickJumpResults(params.query, routeOptions)
    end

    return fallbackToSafeRoute(self, route.id, params, options)
end

function Addon:CreateEncyclopedia()
    if self.MainFrame then
        return self.MainFrame
    end

    local frame = UI.CreatePanel("TbcRaidCoachFrame", UIParent, 920, 650, 0.025, 0.03, 0.04, 0.96)
    frame:SetFrameStrata("DIALOG")
    frame:Hide()
    frame:SetScale(self:GetSetting("mainFrameScale") or 1)
    UI.PositionFromSaved(frame, self:GetSetting("mainFramePosition"), "CENTER", 0, 0)
    UI.MakeMovable(frame, function(moved)
        if Addon.profile then
            Addon.profile.mainFramePosition = Addon.profile.mainFramePosition or {}
            UI.SavePosition(moved, Addon.profile.mainFramePosition)
        end
    end)
    addEscFrame("TbcRaidCoachFrame")

    frame.title = UI.CreateText(frame, "DJ TBC Raid Assistant", "GameFontNormalLarge", 220, "LEFT")
    frame.title:SetPoint("TOPLEFT", frame, "TOPLEFT", 18, -16)
    frame.title:SetTextColor(UI.Theme.gold.r, UI.Theme.gold.g, UI.Theme.gold.b, 1)

    frame.backButton = UI.CreateButton(nil, frame, "< Back", 74, 24)
    frame.backButton:SetPoint("TOPLEFT", frame, "TOPLEFT", 248, -14)
    frame.backButton:SetScript("OnClick", function()
        Addon:GoBack()
    end)
    frame.backButton:Hide()

    frame.quickJump = CreateFrame("EditBox", "TbcRaidCoachQuickJump", frame, "InputBoxTemplate")
    frame.quickJump:SetSize(160, 22)
    frame.quickJump:SetAutoFocus(false)
    frame.quickJump:SetPoint("TOPLEFT", frame, "TOPLEFT", 338, -15)
    frame.quickJump:SetText("")
    frame.quickJump:SetScript("OnEnterPressed", function(self)
        local query = self:GetText()
        self:ClearFocus()
        Addon:NavigateToRoute("search.results", { query = query })
    end)
    frame.quickJump:SetScript("OnEscapePressed", function(self)
        self:SetText("")
        self:ClearFocus()
    end)
    UI.AddTooltip(frame.quickJump, "Global Search", "Type a raid, boss, player, item ID, recorded raid date, or tool name, then press Enter.")

    frame.quickJumpLabel = UI.CreateText(frame, "Search", "GameFontDisableSmall", 50, "LEFT")
    frame.quickJumpLabel:SetPoint("BOTTOMLEFT", frame.quickJump, "TOPLEFT", 2, 0)
    frame.quickJumpLabel:SetTextColor(UI.Theme.textMuted.r, UI.Theme.textMuted.g, UI.Theme.textMuted.b, 1)

    frame.close = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
    frame.close:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -6, -6)
    frame.close:RegisterForClicks("LeftButtonUp")
    frame.close:SetScript("OnClick", function()
        Addon:CloseEncyclopedia()
    end)

    frame.tabButtons = {}

    frame.toolsButton = UI.CreateButton(nil, frame, "More", 70, 24)
    frame.toolsButton:SetPoint("TOPRIGHT", frame.close, "TOPLEFT", -8, -6)
    frame.tabButtons.tools = frame.toolsButton
    frame.toolsButton:SetScript("OnClick", function()
        Addon:NavigateToRoute("tools.home")
    end)
    UI.AddTooltip(frame.toolsButton, "More", "Settings, maintenance, diagnostics, imports, exports, and advanced tools.")

    frame.memoryButton = UI.CreateButton(nil, frame, "Guild", 74, 24)
    frame.memoryButton:SetPoint("RIGHT", frame.toolsButton, "LEFT", -6, 0)
    frame.tabButtons.memory = frame.memoryButton
    frame.memoryButton:SetScript("OnClick", function()
        Addon:NavigateToRoute("memory.home")
    end)
    UI.AddTooltip(frame.memoryButton, "Guild", "Recorded raids, player profiles, epic loot memory, reports, and roster management.")

    frame.raidsButton = UI.CreateButton(nil, frame, "Raids", 70, 24)
    frame.raidsButton:SetPoint("RIGHT", frame.memoryButton, "LEFT", -6, 0)
    frame.tabButtons.guide = frame.raidsButton
    frame.raidsButton:SetScript("OnClick", function()
        Addon:NavigateToRoute("raids.home")
    end)
    UI.AddTooltip(frame.raidsButton, "Raids", "Visual TBC raid atlas, boss guides, role jobs, phases, and loot sources.")

    frame.homeButton = UI.CreateButton(nil, frame, "Today", 70, 24)
    frame.homeButton:SetPoint("RIGHT", frame.raidsButton, "LEFT", -6, 0)
    frame.tabButtons.home = frame.homeButton
    frame.homeButton:SetScript("OnClick", function()
        Addon:NavigateToRoute("home")
    end)
    UI.AddTooltip(frame.homeButton, "Today", "Current raid context, next actions, live alerts, loot queue, and latest history.")

    frame.content = UI.CreatePanel(nil, frame, 884, 566, 0.035, 0.04, 0.045, 0.82)
    frame.content:SetPoint("TOPLEFT", frame, "TOPLEFT", 16, -58)

    frame.scroll = CreateFrame("ScrollFrame", "TbcRaidCoachScrollFrame", frame.content, "UIPanelScrollFrameTemplate")
    frame.scroll:SetPoint("TOPLEFT", frame.content, "TOPLEFT", 10, -10)
    frame.scroll:SetPoint("BOTTOMRIGHT", frame.content, "BOTTOMRIGHT", -30, 10)
    UI.StyleScrollFrame(frame.scroll)

    frame.scrollChild = CreateFrame("Frame", nil, frame.scroll)
    frame.scrollChild:SetSize(836, 1200)
    frame.scrollChild._trcContentWidth = 836
    frame.scroll:SetScrollChild(frame.scrollChild)

    frame.bossLayout = CreateFrame("Frame", nil, frame.content)
    frame.bossLayout:SetPoint("TOPLEFT", frame.content, "TOPLEFT", 10, -10)
    frame.bossLayout:SetPoint("BOTTOMRIGHT", frame.content, "BOTTOMRIGHT", -10, 10)
    frame.bossLayout:Hide()

    frame.bossLeft = CreateFrame("Frame", nil, frame.bossLayout)
    frame.bossLeft:SetPoint("TOPLEFT", frame.bossLayout, "TOPLEFT", 0, 0)
    frame.bossLeft:SetSize(300, 546)
    frame.bossLeft._trcContentWidth = 300

    frame.bossScroll = CreateFrame("ScrollFrame", "TbcRaidCoachBossScrollFrame", frame.bossLayout, "UIPanelScrollFrameTemplate")
    frame.bossScroll:SetPoint("TOPLEFT", frame.bossLayout, "TOPLEFT", 316, 0)
    frame.bossScroll:SetPoint("BOTTOMRIGHT", frame.bossLayout, "BOTTOMRIGHT", -28, 0)
    UI.StyleScrollFrame(frame.bossScroll)

    frame.bossScrollChild = CreateFrame("Frame", nil, frame.bossScroll)
    frame.bossScrollChild:SetSize(508, 1200)
    frame.bossScrollChild._trcContentWidth = 508
    frame.bossScroll:SetScrollChild(frame.bossScrollChild)

    self.MainFrame = frame
    return frame
end

function Addon:FocusGlobalSearch(query)
    local frame = self:CreateEncyclopedia()
    frame:Show()
    if frame.quickJump then
        frame.quickJump:SetText(tostring(query or ""))
        frame.quickJump:SetFocus()
        frame.quickJump:HighlightText()
    end
end

function Addon:UseStandardEncyclopediaContent()
    local frame = self:CreateEncyclopedia()
    if frame.bossLayout then
        UI.Clear(frame.bossLeft)
        UI.Clear(frame.bossScrollChild)
        frame.bossLayout:Hide()
    end
    frame.scroll:Show()
    return frame, frame.scrollChild
end

function Addon:UseBossGuideContent()
    local frame = self:CreateEncyclopedia()
    frame.scroll:Hide()
    UI.Clear(frame.scrollChild)
    UI.Clear(frame.bossLeft)
    UI.Clear(frame.bossScrollChild)
    frame.bossLeft._trcContentWidth = 300
    frame.bossScrollChild._trcContentWidth = 508
    frame.bossScrollChild:SetHeight(1200)
    frame.bossLayout:Show()
    return frame, frame.bossLeft, frame.bossScrollChild, frame.bossScroll
end

function Addon:RefreshHeaderTabs()
    local frame = self.MainFrame
    if not frame or not frame.tabButtons then
        return
    end

    local selectedTab = self.selectedMainTab
    local routeId = self:GetCurrentRouteId()
    if (routeId and routeId:find("^tools%.")) or selectedTab == "health" or selectedTab == "assign" or selectedTab == "strategy" or selectedTab == "history" or selectedTab == "diagnostics" or selectedTab == "settings" or selectedTab == "review" or selectedTab == "recorder" or selectedTab == "pullplan" or selectedTab == "modelcal" or selectedTab == "prepull" then
        selectedTab = "tools"
    elseif routeId and routeId:find("^memory%.") then
        selectedTab = "memory"
    elseif routeId == "raids.home" or routeId == "raid.detail" or routeId == "boss.guide" then
        selectedTab = "guide"
    elseif routeId == "home" or routeId == "live.dashboard" or routeId == "raidLead" then
        selectedTab = "home"
    end

    for tabId, button in pairs(frame.tabButtons) do
        UI.SetButtonAccent(button, selectedTab == tabId and "selected" or nil)
    end
    self:RefreshBackButton()
end

function Addon:RefreshBackButton()
    local frame = self.MainFrame
    if not frame or not frame.backButton then
        return
    end
    if self.mainBackStack and #self.mainBackStack > 0 then
        frame.backButton:Show()
        UI.SetButtonAccent(frame.backButton, "expanded")
    else
        frame.backButton:Hide()
    end
end

function Addon:BeginMainTab(tabId, title, contentHeight, options)
    options = options or {}
    local frame = self:CreateEncyclopedia()
    frame:Show()
    self:UseStandardEncyclopediaContent()
    local route = options.routeId and { kind = "route", id = options.routeId, params = copyParams(options.routeParams) } or { kind = "tab", id = tabId }
    self:PushMainView(route, options)
    self.currentMainRoute = copyMainView(route)
    self.selectedMainTab = tabId
    if self.RecordProfilerRouteOpen then
        self:RecordProfilerRouteOpen(route.id, tabId, contentHeight)
    end
    self:RefreshHeaderTabs()

    UI.Clear(frame.scrollChild)
    frame.scrollChild:SetHeight(contentHeight or 900)
    frame.scroll:SetVerticalScroll(0)

    local y = -4
    local contentWidth = frame.scrollChild._trcContentWidth or 836
    local titleWidth = options.routeId and math.max(260, contentWidth - 86) or contentWidth
    local titleText = UI.Track(frame.scrollChild, UI.CreateText(frame.scrollChild, title or "", "GameFontNormalHuge", titleWidth, "LEFT"))
    titleText:SetPoint("TOPLEFT", frame.scrollChild, "TOPLEFT", 0, y)
    titleText:SetTextColor(UI.Theme.gold.r, UI.Theme.gold.g, UI.Theme.gold.b, 1)
    if options.routeId then
        self:RenderRouteFavoriteButton(frame.scrollChild, route, y - 2)
    end
    y = y - 40
    if options.routeId then
        y = self:RenderRouteBreadcrumbs(frame.scrollChild, y, route)
    end
    return frame, frame.scrollChild, y - 6
end

function Addon:GetDefaultEncyclopediaRoute()
    return "home", nil
end

function Addon:ShowEncyclopediaEntry()
    local routeId, params = self:GetDefaultEncyclopediaRoute()
    if routeId and routeId ~= "home" then
        self.mainBackStack = { { kind = "home", id = "home" } }
        self:NavigateToRoute(routeId, params, { skipHistory = true })
        return
    end

    self.mainBackStack = {}
    self:NavigateToRoute("home", nil, { skipHistory = true })
end

function Addon:RestoreLastEncyclopediaPage()
    local view = self.lastClosedMainView or (self.CaptureMainView and self:CaptureMainView() or nil)
    if not view then
        return false
    end
    self:ShowMainView(copyMainView(view))
    return true
end

function Addon:OpenEncyclopedia(options)
    options = options or {}
    local frame = self:CreateEncyclopedia()
    local wasShown = frame:IsShown()
    frame:Show()
    if not wasShown and not options.forceDefault and self:RestoreLastEncyclopediaPage() then
        return
    end
    self:ShowEncyclopediaEntry()
end

function Addon:ToggleEncyclopedia()
    local frame = self:CreateEncyclopedia()
    if frame:IsShown() then
        self:CloseEncyclopedia()
    else
        self:OpenEncyclopedia()
    end
end

function Addon:CreateMinimapButton()
    if self.MinimapButton then
        return self.MinimapButton
    end

    local button = UI.CreateIconButton("TbcRaidCoachMinimapButton", Minimap or UIParent, Addon.logoTexture or "Interface\\Icons\\Ability_Warrior_BattleShout", 32)
    button:SetFrameStrata("MEDIUM")
    button:SetScript("OnClick", function()
        Addon:ToggleEncyclopedia()
    end)
    UI.AddTooltip(button, "DJ TBC Raid Assistant", "Open the raid encyclopedia.")
    self.MinimapButton = button
    self:UpdateMinimapButton()
    return button
end

function Addon:UpdateMinimapButton()
    local button = self.MinimapButton
    if not button then
        return
    end

    if not self:GetSetting("showMinimapButton") then
        button:Hide()
        return
    end

    local angle = math.rad(self:GetSetting("minimapButtonAngle") or 225)
    local radius = 78
    button:ClearAllPoints()
    button:SetPoint("CENTER", Minimap or UIParent, "CENTER", math.cos(angle) * radius, math.sin(angle) * radius)
    button:Show()
end

function Addon:RefreshEncyclopediaNav()
    local frame = self:CreateEncyclopedia()
    local parent = frame.navScrollChild
    if not parent then
        return
    end
    UI.Clear(parent)

    self.navExpanded = self.navExpanded or {}
    self.navPhaseExpanded = self.navPhaseExpanded or {}
    if not self.navExpandedInitialized then
        local defaultRaidId = self.selectedRaidId
        if self.selectedEncounterId and self:GetEncounter(self.selectedEncounterId) then
            defaultRaidId = self:GetEncounter(self.selectedEncounterId).raidId
        end
        defaultRaidId = defaultRaidId or (self.raidOrder and self.raidOrder[1])
        if defaultRaidId then
            self.navExpanded[defaultRaidId] = true
            self.navPhaseExpanded[getPhaseGroupIdForRaid(defaultRaidId)] = true
        end
        self.navExpandedInitialized = true
    end
    if not self.navPhaseExpandedInitialized then
        for _, group in ipairs(buildRaidPhaseGroups(self)) do
            self.navPhaseExpanded[group.id] = true
        end
        self.navPhaseExpandedInitialized = true
    end

    local selectedRaidId = self.selectedRaidId
    if self.selectedEncounterId and self:GetEncounter(self.selectedEncounterId) then
        selectedRaidId = self:GetEncounter(self.selectedEncounterId).raidId
    end
    if selectedRaidId then
        self.navPhaseExpanded[getPhaseGroupIdForRaid(selectedRaidId)] = true
    end

    local y = -2
    for _, group in ipairs(buildRaidPhaseGroups(self)) do
        local phaseExpanded = self.navPhaseExpanded[group.id] == true
        local phaseButton = UI.Track(parent, UI.CreateButton(nil, parent, (phaseExpanded and "- " or "+ ") .. group.label, 158, 22))
        phaseButton:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
        alignButtonText(phaseButton, 10, 138)
        UI.SetButtonAccent(phaseButton, phaseExpanded and "expanded" or "muted")
        phaseButton:SetScript("OnClick", function()
            Addon.navPhaseExpanded = Addon.navPhaseExpanded or {}
            Addon.navPhaseExpanded[group.id] = not phaseExpanded
            Addon:RefreshEncyclopediaNav()
        end)
        UI.AddTooltip(phaseButton, group.label, phaseExpanded and "Collapse this content phase." or "Expand this content phase.")
        y = y - 28

        if phaseExpanded then
            for _, raidId in ipairs(group.raids) do
                local raid = self.raids[raidId]
                if raid then
                    local expanded = self.navExpanded[raidId] == true
                    local label = (expanded and "- " or "+ ") .. (raid.shortName or raid.name)
                    if selectedRaidId == raidId then
                        label = "* " .. label
                    end
                    local raidButton = UI.Track(parent, UI.CreateButton(nil, parent, label, 158, 24))
                    raidButton:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
                    alignButtonText(raidButton, 26, 126)
                    local icon = raidButton:CreateTexture(nil, "ARTWORK")
                    icon:SetPoint("LEFT", raidButton, "LEFT", 7, 0)
                    icon:SetSize(15, 15)
                    icon:SetTexture(raid.texture or "Interface\\Icons\\Ability_Warrior_BattleShout")
                    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
                    local raidTheme = UI.GetRaidTheme(raidId)
                    icon:SetVertexColor(raidTheme.primary.r, raidTheme.primary.g, raidTheme.primary.b, 1)
                    UI.SetButtonAccent(raidButton, selectedRaidId == raidId and "selected" or (expanded and "expanded" or nil))
                    raidButton:SetScript("OnClick", function()
                        Addon.navExpanded = Addon.navExpanded or {}
                        Addon.navExpanded[raidId] = not expanded
                        Addon:NavigateToRoute("raid.detail", { raidId = raidId })
                    end)
                    UI.AddTooltip(raidButton, raid.name, expanded and "Collapse boss list." or "Expand boss list.")
                    y = y - 30

                    if expanded then
                        for _, encounter in ipairs(self:GetBossesForRaid(raidId)) do
                            local bossLabel = encounter.name
                            if self.selectedEncounterId == encounter.id then
                                bossLabel = "* " .. bossLabel
                            end
                            local bossButton = UI.Track(parent, UI.CreateButton(nil, parent, bossLabel, 158, 22))
                            bossButton:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
                            alignButtonText(bossButton, 14, 138)
                            UI.SetButtonAccent(bossButton, self.selectedEncounterId == encounter.id and "selected" or nil)
                            bossButton:SetScript("OnClick", function()
                                Addon.navExpanded = Addon.navExpanded or {}
                                Addon.navExpanded[raidId] = true
                                Addon:NavigateToRoute("boss.guide", { encounterId = encounter.id, section = "overview" })
                            end)
                            UI.AddTooltip(bossButton, encounter.name, encounter.raidName or "")
                            y = y - 25
                        end
                    end

                    y = y - 6
                end
            end
        end

        y = y - 8
    end

    parent:SetHeight(math.max(520, -y + 20))
    if frame.navScroll then
        if frame.navScroll.UpdateScrollChildRect then
            frame.navScroll:UpdateScrollChildRect()
        end
        local maxScroll = frame.navScroll:GetVerticalScrollRange() or 0
        local currentScroll = frame.navScroll:GetVerticalScroll() or 0
        if currentScroll > maxScroll then
            frame.navScroll:SetVerticalScroll(maxScroll)
            local scrollbar = _G[frame.navScroll:GetName() .. "ScrollBar"]
            if scrollbar then
                scrollbar:SetValue(maxScroll)
            end
        end
    end
end

local function addOverviewHeader(parent, text, y)
    local width = parent._trcContentWidth or 590
    local header = UI.Track(parent, UI.CreateText(parent, text, "GameFontNormalLarge", width, "LEFT"))
    header:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
    return y - 26
end

local function addOverviewLine(parent, text, y, font)
    local width = parent._trcContentWidth or 590
    local line = UI.Track(parent, UI.CreateText(parent, text, font or "GameFontHighlight", width, "LEFT"))
    line:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
    return y - 24
end

local function collectRaidStrategyNames(raidId)
    local seen = {}
    local names = {}
    for _, encounter in ipairs(Addon:GetBossesForRaid(raidId)) do
        for _, profileId in ipairs(encounter.strategyProfiles or {}) do
            if not seen[profileId] then
                local profile = Addon:GetStrategyProfile(profileId)
                table.insert(names, profile and profile.name or profileId)
                seen[profileId] = true
            end
        end
    end
    return names
end

local function collectRaidAssignmentTemplates(raidId)
    local names = {}
    for _, encounter in ipairs(Addon:GetBossesForRaid(raidId)) do
        for _, template in ipairs(Addon:GetAssignmentTemplates(encounter.id)) do
            table.insert(names, encounter.name .. ": " .. template.name)
        end
    end
    return names
end

local function raidNormalizeText(value)
    return tostring(value or ""):lower():gsub("[^%w]+", "")
end

local function raidDuration(seconds)
    seconds = tonumber(seconds)
    if not seconds or seconds <= 0 then
        return "n/a"
    end
    seconds = math.floor(seconds + 0.5)
    if seconds >= 3600 then
        return tostring(math.floor(seconds / 3600)) .. "h " .. string.format("%02dm", math.floor((seconds % 3600) / 60))
    elseif seconds >= 60 then
        return tostring(math.floor(seconds / 60)) .. "m " .. string.format("%02ds", seconds % 60)
    end
    return tostring(seconds) .. "s"
end

local function raidTrim(text, limit)
    text = tostring(text or "")
    limit = limit or 80
    if text:len() <= limit then
        return text
    end
    return text:sub(1, math.max(1, limit - 3)) .. "..."
end

local function raidSizeLabel(raid)
    local name = tostring(raid and raid.name or "")
    if name == "Karazhan" or name == "Zul'Aman" then
        return "10-player"
    end
    return "25-player"
end

local function raidMatchesSession(addon, raidId, session)
    if not session or not raidId then
        return false
    end
    if session.raidId == raidId then
        return true
    end
    local raid = addon.raids and addon.raids[raidId]
    local sessionName = raidNormalizeText(session.instanceName)
    return sessionName ~= "" and (sessionName == raidNormalizeText(raidId) or sessionName == raidNormalizeText(raid and raid.name) or sessionName == raidNormalizeText(raid and raid.shortName))
end

local function collectRaidMemoryStats(addon, raidId)
    if addon.GetRaidMemoryRaidStats then
        return addon:GetRaidMemoryRaidStats(raidId)
    end
    local stats = {
        sessions = 0,
        bossKills = 0,
        attempts = 0,
        wipes = 0,
        lootCount = 0,
        totalClear = 0,
        clearCount = 0,
        bestClear = nil,
        lastSummary = nil,
    }
    for _, session in ipairs(addon.GetRaidMemorySessions and addon:GetRaidMemorySessions(160) or {}) do
        if raidMatchesSession(addon, raidId, session) then
            local summary = addon.GetRaidMemorySessionSummary and addon:GetRaidMemorySessionSummary(session) or nil
            if summary then
                stats.sessions = stats.sessions + 1
                stats.bossKills = stats.bossKills + (summary.bossKills or 0)
                stats.attempts = stats.attempts + (summary.attempts or 0)
                stats.lootCount = stats.lootCount + (summary.lootCount or 0)
                if not stats.lastSummary then
                    stats.lastSummary = summary
                end
                if summary.clearDuration and summary.clearDuration > 0 then
                    stats.totalClear = stats.totalClear + summary.clearDuration
                    stats.clearCount = stats.clearCount + 1
                    if not stats.bestClear or summary.clearDuration < stats.bestClear then
                        stats.bestClear = summary.clearDuration
                    end
                end
            end
            for _, boss in ipairs(addon.GetRaidMemorySessionBossRows and addon:GetRaidMemorySessionBossRows(session) or {}) do
                stats.wipes = stats.wipes + (boss.wipes or 0)
            end
        end
    end
    stats.avgClear = stats.clearCount > 0 and (stats.totalClear / stats.clearCount) or nil
    return stats
end

local function collectRaidBossProgress(addon, raidId)
    local map = {}
    for _, row in ipairs(addon.GetRaidMemoryBossFarmRows and addon:GetRaidMemoryBossFarmRows(240) or {}) do
        if row.raidId == raidId and row.encounterId then
            map[row.encounterId] = row
        end
    end
    return map
end

local function countRaidLootRows(addon, raidId)
    addon.raidAtlasLootCountCache = addon.raidAtlasLootCountCache or {}
    local cacheKey = tostring(addon.dataVersion or "data") .. ":" .. tostring(raidId or "")
    local cached = addon.raidAtlasLootCountCache[cacheKey]
    if cached ~= nil then
        return cached
    end

    local count = 0
    for _, encounter in ipairs(addon:GetBossesForRaid(raidId) or {}) do
        count = count + #(addon.GetEncounterLootRows and addon:GetEncounterLootRows(encounter, 200) or {})
    end
    addon.raidAtlasLootCountCache[cacheKey] = count
    return count
end

local function raidCompleteness(addon, raidId)
    local row = addon.GetRaidCompletenessRows and addon:GetRaidCompletenessRows(raidId, 1)[1] or nil
    if not row then
        return "n/a", "No raid completeness data yet.", "muted"
    end
    return row.score and (tostring(row.score) .. "/100") or "n/a", row.detail or row.label, row.state or "muted"
end

local function topRaidBossRisk(addon, encounter)
    local best
    local bestPriority = -1
    for _, ability in ipairs((encounter and encounter.abilities) or {}) do
        local priority = addon.GetAlertPriority and addon:GetAlertPriority(ability.priority) or 0
        if priority > bestPriority then
            bestPriority = priority
            best = ability
        end
    end
    if best then
        return best.name or best.id, bestPriority
    end
    return "Open guide", 0
end

local function addRaidKpi(parent, label, value, detail, x, y, width, state, routeId, params)
    local card = UI.Track(parent, UI.CreateCard(nil, parent, width, 72, nil, state))
    card:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    card:EnableMouse(true)
    card:SetScript("OnMouseUp", function(_, button)
        if button == "LeftButton" and routeId then
            Addon:NavigateToRoute(routeId, params)
        end
    end)
    local valueText = UI.CreateText(card, tostring(value or "0"), "GameFontNormalLarge", width - 28, "LEFT")
    valueText:SetPoint("TOPLEFT", card, "TOPLEFT", 12, -9)
    valueText:SetTextColor(UI.Theme.gold.r, UI.Theme.gold.g, UI.Theme.gold.b, 1)
    local labelText = UI.CreateText(card, tostring(label or ""), "GameFontHighlightSmall", width - 28, "LEFT")
    labelText:SetPoint("TOPLEFT", valueText, "BOTTOMLEFT", 0, -4)
    labelText:SetTextColor(UI.Theme.text.r, UI.Theme.text.g, UI.Theme.text.b, 1)
    local detailText = UI.CreateText(card, raidTrim(detail, 42), "GameFontDisableSmall", width - 28, "LEFT")
    detailText:SetPoint("BOTTOMLEFT", card, "BOTTOMLEFT", 12, 8)
    detailText:SetTextColor(UI.Theme.textMuted.r, UI.Theme.textMuted.g, UI.Theme.textMuted.b, 1)
    local info = UI.Track(card, UI.CreateInfoIcon(nil, card, label, tostring(detail or "") .. (routeId and "\nClick to open." or "")))
    info:SetPoint("TOPRIGHT", card, "TOPRIGHT", -9, -8)
    return card
end

local function addRaidAction(parent, title, detail, x, y, width, routeId, params, state, iconPath)
    local card = UI.Track(parent, UI.CreateCard(nil, parent, width, 78, nil, state))
    card:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    card:EnableMouse(true)
    card:SetScript("OnMouseUp", function(_, button)
        if button == "LeftButton" and routeId then
            Addon:NavigateToRoute(routeId, params)
        end
    end)
    local icon = card:CreateTexture(nil, "ARTWORK")
    icon:SetPoint("TOPLEFT", card, "TOPLEFT", 14, -17)
    icon:SetSize(32, 32)
    icon:SetTexture(iconPath or "Interface\\Icons\\INV_Misc_Map_01")
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    local titleText = UI.CreateText(card, tostring(title or ""), "GameFontNormal", width - 70, "LEFT")
    titleText:SetPoint("TOPLEFT", card, "TOPLEFT", 58, -12)
    titleText:SetTextColor(UI.Theme.gold.r, UI.Theme.gold.g, UI.Theme.gold.b, 1)
    local detailText = UI.CreateText(card, raidTrim(detail, 72), "GameFontHighlightSmall", width - 70, "LEFT")
    detailText:SetPoint("TOPLEFT", titleText, "BOTTOMLEFT", 0, -7)
    detailText:SetTextColor(UI.Theme.textMuted.r, UI.Theme.textMuted.g, UI.Theme.textMuted.b, 1)
    local info = UI.Track(card, UI.CreateInfoIcon(nil, card, title, tostring(detail or "") .. (routeId and "\nClick to open." or "")))
    info:SetPoint("TOPRIGHT", card, "TOPRIGHT", -9, -9)
    return card
end

local function addRaidPanel(parent, title, detail, x, y, width, height, state)
    local panel = UI.Track(parent, UI.CreateCard(nil, parent, width, height, nil, state))
    panel:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    local titleText = UI.CreateText(panel, tostring(title or ""), "GameFontNormal", width - 50, "LEFT")
    titleText:SetPoint("TOPLEFT", panel, "TOPLEFT", 14, -11)
    titleText:SetTextColor(UI.Theme.gold.r, UI.Theme.gold.g, UI.Theme.gold.b, 1)
    local detailText = UI.CreateText(panel, raidTrim(detail, 84), "GameFontDisableSmall", width - 56, "LEFT")
    detailText:SetPoint("TOPLEFT", titleText, "BOTTOMLEFT", 0, -5)
    detailText:SetTextColor(UI.Theme.textMuted.r, UI.Theme.textMuted.g, UI.Theme.textMuted.b, 1)
    local info = UI.Track(panel, UI.CreateInfoIcon(nil, panel, title, detail))
    info:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -10, -10)
    return panel, -48
end

local function addRaidPanelRow(panel, row, y, width)
    row = row or {}
    local button = UI.Track(panel, CreateFrame("Button", nil, panel))
    button:SetSize(width - 24, 42)
    button:SetPoint("TOPLEFT", panel, "TOPLEFT", 12, y)
    button:RegisterForClicks("LeftButtonUp")
    button:SetScript("OnClick", function()
        if row.routeId then
            Addon:NavigateToRoute(row.routeId, row.params)
        end
    end)
    local state = row.state or "muted"
    local color = state == "danger" and UI.Theme.ember or (state == "selected" and UI.Theme.gold or (state == "expanded" and UI.Theme.arcane or UI.Theme.textMuted))
    local bg = button:CreateTexture(nil, "BACKGROUND")
    bg:SetTexture("Interface\\Buttons\\WHITE8X8")
    bg:SetAllPoints(button)
    bg:SetVertexColor(color.r, color.g, color.b, state == "danger" and 0.13 or 0.08)
    local accent = button:CreateTexture(nil, "ARTWORK")
    accent:SetTexture("Interface\\Buttons\\WHITE8X8")
    accent:SetPoint("TOPLEFT", button, "TOPLEFT", 0, -3)
    accent:SetPoint("BOTTOMLEFT", button, "BOTTOMLEFT", 0, 3)
    accent:SetWidth(3)
    accent:SetVertexColor(color.r, color.g, color.b, 0.85)
    local title = UI.CreateText(button, raidTrim(row.label or row.title or "Signal", 42), "GameFontNormalSmall", width - 116, "LEFT")
    title:SetPoint("TOPLEFT", button, "TOPLEFT", 10, -5)
    title:SetTextColor(UI.Theme.text.r, UI.Theme.text.g, UI.Theme.text.b, 1)
    local detail = UI.CreateText(button, raidTrim(row.detail or "", 60), "GameFontDisableSmall", width - 116, "LEFT")
    detail:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -3)
    detail:SetTextColor(UI.Theme.textMuted.r, UI.Theme.textMuted.g, UI.Theme.textMuted.b, 1)
    local badgeText = state == "danger" and "Risk" or (state == "selected" and "Review" or (state == "expanded" and "Ready" or "Info"))
    local badge = UI.Track(button, UI.CreateBadge(button, badgeText, 66, state))
    badge:SetPoint("RIGHT", button, "RIGHT", -8, 0)
    UI.AddTooltip(button, row.label or row.title or "Signal", tostring(row.detail or "") .. (row.routeId and "\nClick to open." or ""))
    return y - 49
end

local function addRaidPanelRows(panel, rows, y, width, limit, emptyRow)
    rows = rows or {}
    if #rows == 0 and emptyRow then
        rows = { emptyRow }
    end
    limit = limit or #rows
    local shown = 0
    for _, row in ipairs(rows) do
        if shown >= limit then
            break
        end
        y = addRaidPanelRow(panel, row, y, width)
        shown = shown + 1
    end
    if #rows > limit then
        local more = UI.CreateText(panel, "+" .. tostring(#rows - limit) .. " more", "GameFontDisableSmall", width - 24, "LEFT")
        more:SetPoint("TOPLEFT", panel, "TOPLEFT", 14, y)
        more:SetTextColor(UI.Theme.textMuted.r, UI.Theme.textMuted.g, UI.Theme.textMuted.b, 1)
    end
    return y
end

local function addRaidLootIcons(parent, rows, x, y, limit)
    local shown = 0
    for _, row in ipairs(rows or {}) do
        if row.itemId and shown < (limit or 5) then
            local item = {
                itemId = row.itemId,
                itemName = row.itemName or row.label,
                itemLink = row.itemLink,
                quality = row.quality or row.itemQuality,
                routeId = "tools.lootdecision",
                routeParams = { itemId = row.itemId },
                extraTooltipLines = { row.detail },
            }
            local icon = UI.Track(parent, UI.CreateLootItemButton(nil, parent, item, 34))
            icon:SetPoint("TOPLEFT", parent, "TOPLEFT", x + (shown * 40), y)
            shown = shown + 1
        end
    end
    return shown
end

local function addRaidBossCard(parent, encounter, y, width, progress)
    local state, signal, signalHelp = getEncounterSignal(Addon, encounter)
    local riskName, riskPriority = topRaidBossRisk(Addon, encounter)
    if riskPriority >= 90 then
        state = "danger"
    end
    local lootRows = Addon.GetEncounterLootRows and Addon:GetEncounterLootRows(encounter, 5) or {}
    local stages = Addon:GetEncounterStages(encounter)
    local coverage = Addon.GetAssignmentCoverage and Addon:GetAssignmentCoverage(encounter) or nil
    local card = UI.Track(parent, UI.CreateCard(nil, parent, width, 118, nil, state))
    card:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
    card:EnableMouse(true)
    card:SetScript("OnMouseUp", function(_, button)
        if button == "LeftButton" then
            Addon:NavigateToRoute("boss.guide", { encounterId = encounter.id, section = "overview" })
        end
    end)
    UI.AddTooltip(card, encounter.name, "Click anywhere on this row to open the boss guide.")

    local portrait = UI.CreateBossPortrait(card, encounter, 70, { alpha = 0.82, rotation = 0.2 })
    portrait:SetPoint("TOPLEFT", card, "TOPLEFT", 14, -18)

    local name = UI.CreateText(card, encounter.name, "GameFontNormalLarge", width - 280, "LEFT")
    name:SetPoint("TOPLEFT", portrait, "TOPRIGHT", 12, -1)
    name:SetTextColor(UI.Theme.gold.r, UI.Theme.gold.g, UI.Theme.gold.b, 1)

    local summary = encounter.summary and encounter.summary[1] or "Open the boss guide for role-specific coaching."
    local summaryText = UI.CreateText(card, raidTrim(summary, 92), "GameFontHighlightSmall", width - 300, "LEFT")
    summaryText:SetPoint("TOPLEFT", name, "BOTTOMLEFT", 0, -6)
    summaryText:SetTextColor(UI.Theme.textMuted.r, UI.Theme.textMuted.g, UI.Theme.textMuted.b, 1)

    local risk = UI.CreateText(card, "Top risk: " .. tostring(riskName), "GameFontDisableSmall", width - 300, "LEFT")
    risk:SetPoint("TOPLEFT", summaryText, "BOTTOMLEFT", 0, -6)
    risk:SetTextColor(UI.Theme.arcane.r, UI.Theme.arcane.g, UI.Theme.arcane.b, 1)

    local badge = UI.Track(card, UI.CreateBadge(card, signal, 104, state))
    badge:SetPoint("TOPRIGHT", card, "TOPRIGHT", -12, -10)
    UI.AddTooltip(badge, signal, signalHelp)
    local stageBadge = UI.Track(card, UI.CreateBadge(card, tostring(#stages) .. " phase", 86, #stages > 1 and "selected" or "muted"))
    stageBadge:SetPoint("TOPRIGHT", badge, "BOTTOMRIGHT", 0, -5)
    UI.AddTooltip(stageBadge, "Phase Coverage", tostring(#stages) .. " registered guide phase(s).")
    local setupState = coverage and (coverage.missing or 0) > 0 and "danger" or "expanded"
    local setupBadge = UI.Track(card, UI.CreateBadge(card, coverage and (tostring(coverage.covered or 0) .. "/" .. tostring(coverage.total or 0) .. " setup") or "Setup", 104, setupState))
    setupBadge:SetPoint("TOPRIGHT", stageBadge, "BOTTOMRIGHT", 0, -5)
    UI.AddTooltip(setupBadge, "Assignment Coverage", coverage and (tostring(coverage.missing or 0) .. " missing assignment check(s).") or "Assignment coverage unavailable.")

    local progText = progress and ("K " .. tostring(progress.kills or 0) .. " / W " .. tostring(progress.wipes or 0) .. " / Best " .. raidDuration(progress.bestKillDuration)) or "No local kills yet"
    local prog = UI.CreateText(card, progText, "GameFontDisableSmall", 180, "RIGHT")
    prog:SetPoint("BOTTOMRIGHT", card, "BOTTOMRIGHT", -14, 12)
    prog:SetTextColor(UI.Theme.textMuted.r, UI.Theme.textMuted.g, UI.Theme.textMuted.b, 1)

    addRaidLootIcons(card, lootRows, width - 300, -74, 5)
    return y - 128
end

local function addRaidTextList(parent, title, lines, x, y, width, height, state, emptyText)
    local panel, innerY = addRaidPanel(parent, title, tostring(#(lines or {}) > 0 and "Raid-specific quick reference." or emptyText or "No rows registered."), x, y, width, height, state)
    lines = lines or {}
    if #lines == 0 then
        lines = { emptyText or "No rows registered." }
    end
    for index, line in ipairs(lines) do
        if index > 5 then
            local more = UI.CreateText(panel, "+" .. tostring(#lines - 5) .. " more", "GameFontDisableSmall", width - 28, "LEFT")
            more:SetPoint("TOPLEFT", panel, "TOPLEFT", 14, innerY)
            more:SetTextColor(UI.Theme.textMuted.r, UI.Theme.textMuted.g, UI.Theme.textMuted.b, 1)
            break
        end
        local text = UI.CreateText(panel, tostring(index) .. ". " .. tostring(line), "GameFontHighlightSmall", width - 28, "LEFT")
        text:SetPoint("TOPLEFT", panel, "TOPLEFT", 14, innerY)
        text:SetTextColor(UI.Theme.text.r, UI.Theme.text.g, UI.Theme.text.b, 1)
        innerY = innerY - math.max(20, text:GetStringHeight() + 7)
    end
    return panel
end

local function addRaidOverviewTabs(addon, parent, y, raidId, selectedSection)
    return addon:AddRouteTabs(parent, y, {
        { key = "bosses", label = "Bosses", routeId = "raid.detail", params = { raidId = raidId, section = "bosses" }, width = 88, tooltip = "Boss command board with guide, setup, loot, and progress signals." },
        { key = "loot", label = "Loot", routeId = "raid.detail", params = { raidId = raidId, section = "loot" }, width = 72, tooltip = "Atlas-style raid loot with hoverable item icons." },
        { key = "prep", label = "Prep", routeId = "raid.detail", params = { raidId = raidId, section = "prep" }, width = 72, tooltip = "Trash, consumables, resistance, wipe causes, and raid-lead prep." },
        { key = "progress", label = "Progress", routeId = "raid.detail", params = { raidId = raidId, section = "progress" }, width = 96, tooltip = "Recorded raid memory, farm status, attempts, and clear pace." },
        { key = "notes", label = "Notes", routeId = "raid.detail", params = { raidId = raidId, section = "notes" }, width = 76, tooltip = "Strategy profiles, assignment templates, and officer note shortcuts." },
    }, "raid.detail", selectedSection)
end

local function addRaidAtlasCard(parent, raid, raidId, x, y, width, height, selected)
    local raidTheme = UI.GetRaidTheme(raidId)
    local bosses = Addon:GetBossesForRaid(raidId)
    local stats = collectRaidMemoryStats(Addon, raidId)
    local lootCount = countRaidLootRows(Addon, raidId)
    local state = selected and "selected" or (stats.sessions > 0 and "expanded" or nil)
    local card = UI.Track(parent, UI.CreateCard(nil, parent, width, height, nil, state))
    card:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    card:EnableMouse(true)
    card:SetScript("OnMouseUp", function(_, button)
        if button == "LeftButton" then
            Addon:NavigateToRoute("raid.detail", { raidId = raidId, section = "bosses" })
        end
    end)

    local image = card:CreateTexture(nil, "ARTWORK")
    image:SetPoint("TOPLEFT", card, "TOPLEFT", 5, -5)
    image:SetPoint("BOTTOMRIGHT", card, "BOTTOMRIGHT", -5, 5)
    image:SetTexture(raid.homeImage or raid.texture or "Interface\\Icons\\INV_Misc_Map_01")
    image:SetTexCoord(0.02, 0.98, 0.02, 0.98)
    image:SetAlpha(0.82)

    local shade = card:CreateTexture(nil, "OVERLAY")
    shade:SetTexture("Interface\\Buttons\\WHITE8X8")
    shade:SetPoint("TOPLEFT", card, "TOPLEFT", 5, -5)
    shade:SetPoint("BOTTOMRIGHT", card, "BOTTOMRIGHT", -5, 5)
    shade:SetVertexColor(0, 0, 0, 0.28)

    local bottom = card:CreateTexture(nil, "OVERLAY")
    bottom:SetTexture("Interface\\Buttons\\WHITE8X8")
    bottom:SetPoint("BOTTOMLEFT", card, "BOTTOMLEFT", 5, 5)
    bottom:SetPoint("BOTTOMRIGHT", card, "BOTTOMRIGHT", -5, 5)
    bottom:SetHeight(72)
    bottom:SetVertexColor(0, 0, 0, 0.76)

    local phase = UI.Track(card, UI.CreateBadge(card, raidTheme.phaseLabel, 82, "expanded"))
    phase:SetPoint("TOPLEFT", card, "TOPLEFT", 12, -12)
    local size = UI.Track(card, UI.CreateBadge(card, raidSizeLabel(raid), 90, "muted"))
    size:SetPoint("LEFT", phase, "RIGHT", 6, 0)
    if selected then
        local current = UI.Track(card, UI.CreateBadge(card, "Current", 78, "selected"))
        current:SetPoint("TOPRIGHT", card, "TOPRIGHT", -12, -12)
    end

    local info = UI.Track(card, UI.CreateInfoIcon(nil, card, raid.name, "Open raid overview, boss board, loot atlas, prep cards, progression, and notes."))
    info:SetPoint("TOPRIGHT", card, "TOPRIGHT", -12, -42)

    local name = UI.CreateText(card, raid.name, "GameFontNormalLarge", width - 28, "LEFT")
    name:SetPoint("BOTTOMLEFT", card, "BOTTOMLEFT", 14, 47)
    name:SetTextColor(UI.Theme.gold.r, UI.Theme.gold.g, UI.Theme.gold.b, 1)

    local detail = tostring(#bosses) .. " bosses / " .. tostring(lootCount) .. " loot / " .. tostring(stats.sessions) .. " recorded"
    if stats.lastSummary and stats.lastSummary.clearDuration then
        detail = detail .. " / last " .. raidDuration(stats.lastSummary.clearDuration)
    end
    local meta = UI.CreateText(card, raidTrim(detail, 64), "GameFontHighlightSmall", width - 28, "LEFT")
    meta:SetPoint("TOPLEFT", name, "BOTTOMLEFT", 0, -5)
    meta:SetTextColor(UI.Theme.textMuted.r, UI.Theme.textMuted.g, UI.Theme.textMuted.b, 1)

    local desc = UI.CreateText(card, raidTrim(raid.description, 86), "GameFontDisableSmall", width - 28, "LEFT")
    desc:SetPoint("TOPLEFT", meta, "BOTTOMLEFT", 0, -4)
    desc:SetTextColor(UI.Theme.textMuted.r, UI.Theme.textMuted.g, UI.Theme.textMuted.b, 1)

    UI.AddTooltip(card, raid.name, "Click anywhere on this tile to open the raid dashboard.")
    return card
end

function Addon:ShowRaidOverview(raidId, options)
    options = options or {}
    local frame = self:CreateEncyclopedia()
    local raid = self.raids[raidId]
    if not raid then
        local fallbackRaidId = (self.GetCurrentRaidId and self:GetCurrentRaidId() or nil) or self.selectedRaidId
        if fallbackRaidId and fallbackRaidId ~= raidId and self.raids and self.raids[fallbackRaidId] then
            return self:ShowRaidOverview(fallbackRaidId, {
                skipHistory = true,
                replace = true,
                routeId = "raid.detail",
                routeParams = { raidId = fallbackRaidId },
            })
        end
        return fallbackToSafeRoute(self, "raid.detail", { raidId = raidId }, options)
    end

    frame:Show()
    self:UseStandardEncyclopediaContent()
    local routeParams = copyParams(options.routeParams or { raidId = raidId })
    routeParams.raidId = raidId
    routeParams.section = routeParams.section or options.section or "bosses"
    local section = routeParams.section
    if section ~= "bosses" and section ~= "loot" and section ~= "prep" and section ~= "progress" and section ~= "notes" then
        section = "bosses"
        routeParams.section = section
    end
    local route = { kind = "route", id = options.routeId or "raid.detail", params = routeParams }
    self:PushMainView(route, options)
    self.currentMainRoute = copyMainView(route)
    self.selectedMainTab = "guide"
    self:RefreshHeaderTabs()
    self.selectedRaidId = raidId
    self.selectedEncounterId = nil
    self.navExpanded = self.navExpanded or {}
    self.navPhaseExpanded = self.navPhaseExpanded or {}
    self.navPhaseExpanded[getPhaseGroupIdForRaid(raidId)] = true
    if self.navExpanded[raidId] == nil then
        self.navExpanded[raidId] = true
    end
    self:RefreshEncyclopediaNav()
    UI.Clear(frame.scrollChild)
    frame.scrollChild._trcContentWidth = frame.scrollChild._trcContentWidth or 836
    frame.scrollChild:SetHeight(1600)
    local contentWidth = frame.scrollChild._trcContentWidth or 836

    local y = -4
    local raidTheme = UI.GetRaidTheme(raidId)
    local stats = collectRaidMemoryStats(self, raidId)
    local progressMap = collectRaidBossProgress(self, raidId)
    local bosses = self:GetBossesForRaid(raidId)
    local lootCount = countRaidLootRows(self, raidId)
    local completeValue, completeDetail, completeState = raidCompleteness(self, raidId)
    local currentRaidId = self.GetCurrentRaidId and self:GetCurrentRaidId() or nil
    local current = currentRaidId == raidId
    local pendingLoot = self.GetPendingLootDecisionSummary and self:GetPendingLootDecisionSummary() or { count = 0 }

    local hero = UI.Track(frame.scrollChild, UI.CreateCard(nil, frame.scrollChild, contentWidth, 156, nil, current and "selected" or "expanded"))
    hero:SetPoint("TOPLEFT", frame.scrollChild, "TOPLEFT", 0, y)

    local image = hero:CreateTexture(nil, "ARTWORK")
    image:SetPoint("TOPLEFT", hero, "TOPLEFT", 5, -5)
    image:SetPoint("BOTTOMRIGHT", hero, "BOTTOMRIGHT", -5, 5)
    image:SetTexture(raid.homeImage or raid.texture or "Interface\\Icons\\INV_Misc_Map_01")
    image:SetTexCoord(0.02, 0.98, 0.02, 0.98)
    image:SetAlpha(0.32)

    local shade = hero:CreateTexture(nil, "OVERLAY")
    shade:SetTexture("Interface\\Buttons\\WHITE8X8")
    shade:SetAllPoints(hero)
    shade:SetVertexColor(0, 0, 0, 0.48)

    local eyebrow = UI.CreateText(hero, current and "Current Raid Atlas" or "Raid Atlas", "GameFontDisableSmall", 190, "LEFT")
    eyebrow:SetPoint("TOPLEFT", hero, "TOPLEFT", 18, -14)
    eyebrow:SetTextColor(raidTheme.primary.r, raidTheme.primary.g, raidTheme.primary.b, 1)

    local title = UI.Track(hero, UI.CreateText(hero, raid.name, "GameFontNormalHuge", contentWidth - 310, "LEFT"))
    title:SetPoint("TOPLEFT", eyebrow, "BOTTOMLEFT", 0, -6)
    title:SetTextColor(UI.Theme.gold.r, UI.Theme.gold.g, UI.Theme.gold.b, 1)

    local desc = UI.Track(hero, UI.CreateText(hero, raidTrim(raid.description, 150), "GameFontHighlight", contentWidth - 330, "LEFT"))
    desc:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -8)
    desc:SetTextColor(UI.Theme.text.r, UI.Theme.text.g, UI.Theme.text.b, 1)

    local phaseBadge = UI.Track(hero, UI.CreateBadge(hero, raidTheme.phaseLabel, 88, "expanded"))
    phaseBadge:SetPoint("TOPRIGHT", hero, "TOPRIGHT", -16, -14)
    local sizeBadge = UI.Track(hero, UI.CreateBadge(hero, raidSizeLabel(raid), 94, "muted"))
    sizeBadge:SetPoint("TOPRIGHT", phaseBadge, "BOTTOMRIGHT", 0, -7)
    local bossBadge = UI.Track(hero, UI.CreateBadge(hero, tostring(#bosses) .. " bosses", 94, "selected"))
    bossBadge:SetPoint("TOPRIGHT", sizeBadge, "BOTTOMRIGHT", 0, -7)

    local routeFavorite = self.IsRouteFavorite and self:IsRouteFavorite(route.id, route.params)
    local pinButton = UI.Track(hero, UI.CreateButton(nil, hero, routeFavorite and "Pinned" or "Pin", 70, 24))
    pinButton:SetPoint("BOTTOMRIGHT", hero, "BOTTOMRIGHT", -16, 14)
    UI.SetButtonAccent(pinButton, routeFavorite and "selected" or "muted")
    pinButton:SetScript("OnClick", function()
        Addon:ToggleRouteFavorite(route.id, route.params)
        Addon:NavigateToRoute(route.id, route.params, { replace = true })
    end)
    UI.AddTooltip(pinButton, routeFavorite and "Pinned" or "Pin Raid", "Pinned pages appear on Home.")

    local bossButton = UI.Track(hero, UI.CreateButton(nil, hero, "Bosses", 82, 26))
    bossButton:SetPoint("BOTTOMLEFT", hero, "BOTTOMLEFT", 18, 15)
    UI.SetButtonAccent(bossButton, section == "bosses" and "selected" or "expanded")
    bossButton:SetScript("OnClick", function()
        Addon:NavigateToRoute("raid.detail", { raidId = raidId, section = "bosses" }, { replace = true })
    end)
    local lootButton = UI.Track(hero, UI.CreateButton(nil, hero, "Loot", 72, 26))
    lootButton:SetPoint("LEFT", bossButton, "RIGHT", 8, 0)
    UI.SetButtonAccent(lootButton, section == "loot" and "selected" or "expanded")
    lootButton:SetScript("OnClick", function()
        Addon:NavigateToRoute("raid.detail", { raidId = raidId, section = "loot" }, { replace = true })
    end)
    local prepButton = UI.Track(hero, UI.CreateButton(nil, hero, "Prep", 72, 26))
    prepButton:SetPoint("LEFT", lootButton, "RIGHT", 8, 0)
    UI.SetButtonAccent(prepButton, section == "prep" and "selected" or "expanded")
    prepButton:SetScript("OnClick", function()
        Addon:NavigateToRoute("raid.detail", { raidId = raidId, section = "prep" }, { replace = true })
    end)
    local memoryButton = UI.Track(hero, UI.CreateButton(nil, hero, "Memory", 82, 26))
    memoryButton:SetPoint("LEFT", prepButton, "RIGHT", 8, 0)
    UI.SetButtonAccent(memoryButton, "muted")
    memoryButton:SetScript("OnClick", function()
        Addon:NavigateToRoute("memory.sessions")
    end)

    y = y - 172
    y = self:RenderRouteBreadcrumbs(frame.scrollChild, y, route)

    local metricWidth = math.floor((contentWidth - 50) / 6)
    addRaidKpi(frame.scrollChild, "Bosses", tostring(#bosses), "Registered boss guides in this raid.", 0, y, metricWidth, "expanded", "raid.detail", { raidId = raidId, section = "bosses" })
    addRaidKpi(frame.scrollChild, "Loot", tostring(lootCount), "Mapped boss loot items with hoverable tooltips.", metricWidth + 10, y, metricWidth, lootCount > 0 and "selected" or "muted", "raid.detail", { raidId = raidId, section = "loot" })
    addRaidKpi(frame.scrollChild, "Recorded", tostring(stats.sessions), "Local recorded raid sessions for this raid.", (metricWidth + 10) * 2, y, metricWidth, stats.sessions > 0 and "selected" or "muted", "memory.sessions")
    addRaidKpi(frame.scrollChild, "Avg Clear", raidDuration(stats.avgClear), "Average clear duration from first mob kill.", (metricWidth + 10) * 3, y, metricWidth, stats.avgClear and "expanded" or "muted", "raid.detail", { raidId = raidId, section = "progress" })
    addRaidKpi(frame.scrollChild, "Loot Queue", tostring(pendingLoot.count or 0), "Pending epic loot decisions queued for after combat.", (metricWidth + 10) * 4, y, metricWidth, (pendingLoot.count or 0) > 0 and "selected" or "expanded", "tools.autolootdecision")
    addRaidKpi(frame.scrollChild, "Data", completeValue, completeDetail, (metricWidth + 10) * 5, y, metricWidth, completeState, "tools.raidcompleteness", { raidId = raidId })
    y = y - 92

    local actionWidth = math.floor((contentWidth - 30) / 4)
    addRaidAction(frame.scrollChild, "Command Queue", "One prioritized raid-lead action list for this raid.", 0, y, actionWidth, "tools.commandqueue", { raidId = raidId }, "danger", "Interface\\Icons\\Ability_Warrior_RallyingCry")
    addRaidAction(frame.scrollChild, "Progression", "Boss attempts, wipes, farm status, and readiness signals.", actionWidth + 10, y, actionWidth, "raid.detail", { raidId = raidId, section = "progress" }, "selected", "Interface\\Icons\\INV_Misc_Note_06")
    addRaidAction(frame.scrollChild, "Loot Atlas", "Boss loot icons, expected drops, actual RNG, wants, and winners.", (actionWidth + 10) * 2, y, actionWidth, "raid.detail", { raidId = raidId, section = "loot" }, "selected", "Interface\\Icons\\INV_Misc_Gem_Pearl_05")
    addRaidAction(frame.scrollChild, "Officer Notes", "Strategy profiles, assignment templates, and raid-level notes.", (actionWidth + 10) * 3, y, actionWidth, "raid.detail", { raidId = raidId, section = "notes" }, "expanded", "Interface\\Icons\\INV_Misc_Book_09")
    y = y - 96

    y = addRaidOverviewTabs(self, frame.scrollChild, y, raidId, section)
    y = y - 8

    if section == "bosses" then
        y = addOverviewHeader(frame.scrollChild, "Boss Command Board", y)
        for _, encounter in ipairs(bosses) do
            y = addRaidBossCard(frame.scrollChild, encounter, y, contentWidth, progressMap[encounter.id])
        end
    elseif section == "loot" then
        y = addOverviewHeader(frame.scrollChild, "Loot Atlas", y)
        for _, encounter in ipairs(bosses) do
            local lootRows = self.GetEncounterLootRows and self:GetEncounterLootRows(encounter, 24) or {}
            local panel, innerY = addRaidPanel(frame.scrollChild, encounter.name, tostring(#lootRows) .. " mapped item(s). Hover icons for in-game item details.", 0, y, contentWidth, 126, #lootRows > 0 and "selected" or "muted")
            local shown = addRaidLootIcons(panel, lootRows, 14, innerY + 4, 12)
            if shown == 0 then
                local empty = UI.CreateText(panel, "No mapped loot for this boss yet.", "GameFontDisableSmall", contentWidth - 28, "LEFT")
                empty:SetPoint("TOPLEFT", panel, "TOPLEFT", 14, innerY)
                empty:SetTextColor(UI.Theme.textMuted.r, UI.Theme.textMuted.g, UI.Theme.textMuted.b, 1)
            end
            local detailY = innerY - 46
            for index, row in ipairs(lootRows) do
                if index > 2 then
                    break
                end
                local text = UI.CreateText(panel, raidTrim(tostring(row.itemName or row.itemId) .. " - " .. tostring(row.detail or ""), 112), "GameFontDisableSmall", contentWidth - 28, "LEFT")
                text:SetPoint("TOPLEFT", panel, "TOPLEFT", 14, detailY)
                text:SetTextColor(UI.Theme.textMuted.r, UI.Theme.textMuted.g, UI.Theme.textMuted.b, 1)
                detailY = detailY - 17
            end
            y = y - 138
        end
    elseif section == "prep" then
        y = addOverviewHeader(frame.scrollChild, "Raid Prep", y)
        local resistanceLines = {}
        for _, line in ipairs(raid.consumables or {}) do
            local key = tostring(line):lower()
            if key:find("resist") or key:find("protection") then
                table.insert(resistanceLines, line)
            end
        end
        local columnWidth = math.floor((contentWidth - 12) / 2)
        addRaidTextList(frame.scrollChild, "Trash Route", raid.trash, 0, y, columnWidth, 178, "expanded", "No trash notes registered.")
        addRaidTextList(frame.scrollChild, "Consumables", raid.consumables, columnWidth + 12, y, columnWidth, 178, "selected", "No consumable notes registered.")
        y = y - 194
        addRaidTextList(frame.scrollChild, "Resistance And Protection", resistanceLines, 0, y, columnWidth, 160, #resistanceLines > 0 and "selected" or "muted", "No resistance-specific consumables registered.")
        addRaidTextList(frame.scrollChild, "Common Wipe Causes", raid.wipeCauses, columnWidth + 12, y, columnWidth, 160, "danger", "No wipe causes registered.")
        y = y - 176
        addRaidTextList(frame.scrollChild, "Raid Leader Checklist", {
            "Poll versions from Raid Lead before pull.",
            "Open Assignments to apply boss templates and broadcast jobs.",
            "Select or sync Strategy after changing the raid plan.",
            "Use Pre-Pull to check role gaps, addon data, and saved assignments.",
            "Review loot queue after combat, not during pulls.",
        }, 0, y, contentWidth, 170, "expanded")
        y = y - 190
    elseif section == "progress" then
        y = addOverviewHeader(frame.scrollChild, "Raid Memory Progress", y)
        local columnWidth = math.floor((contentWidth - 12) / 2)
        local latestRows = {}
        if stats.lastSummary then
            table.insert(latestRows, {
                label = tostring(stats.lastSummary.instanceName or raid.name),
                detail = "Last clear " .. raidDuration(stats.lastSummary.clearDuration) .. " / bosses " .. tostring(stats.lastSummary.bossKills or 0) .. " / attempts " .. tostring(stats.lastSummary.attempts or 0) .. " / loot " .. tostring(stats.lastSummary.lootCount or 0),
                state = "selected",
                routeId = "memory.session",
                params = { sessionId = stats.lastSummary.id },
            })
        end
        table.insert(latestRows, {
            label = "Aggregate pace",
            detail = tostring(stats.sessions) .. " session(s), " .. tostring(stats.bossKills) .. " boss kill(s), " .. tostring(stats.wipes) .. " wipe(s), best clear " .. raidDuration(stats.bestClear),
            state = stats.sessions > 0 and "expanded" or "muted",
            routeId = "memory.sessions",
        })
        local leftPanel, leftY = addRaidPanel(frame.scrollChild, "Latest And Pace", "Recorded raid duration, kills, wipes, and loot pressure.", 0, y, columnWidth, 218, stats.sessions > 0 and "selected" or "muted")
        addRaidPanelRows(leftPanel, latestRows, leftY, columnWidth, 4)
        local farmRows = self.GetBossFarmStatusRows and self:GetBossFarmStatusRows(raidId, 6) or {}
        local rightPanel, rightY = addRaidPanel(frame.scrollChild, "Farm Status", "Manual and inferred boss farm/progression state.", columnWidth + 12, y, columnWidth, 218, "expanded")
        addRaidPanelRows(rightPanel, farmRows, rightY, columnWidth, 4, { label = "No farm memory yet", detail = "Kill or mark bosses to populate progression state.", state = "muted", routeId = "tools.farmstatus", params = { raidId = raidId } })
        y = y - 234
        local progressRows = self.GetBossProgressionRows and self:GetBossProgressionRows(raidId, 12) or {}
        local weaknessRows = self.GetProgressionWeaknessRows and self:GetProgressionWeaknessRows(raidId, 12) or {}
        leftPanel, leftY = addRaidPanel(frame.scrollChild, "Boss Attempts", "Kills, wipes, attempts, average and best durations.", 0, y, columnWidth, 260, "selected")
        addRaidPanelRows(leftPanel, progressRows, leftY, columnWidth, 5, { label = "No boss progression data", detail = "Recorded boss attempts populate this panel.", state = "muted", routeId = "memory.sessions" })
        rightPanel, rightY = addRaidPanel(frame.scrollChild, "Weakness", "Repeated wipe, assignment, and data pain points.", columnWidth + 12, y, columnWidth, 260, "danger")
        addRaidPanelRows(rightPanel, weaknessRows, rightY, columnWidth, 5, { label = "No weakness signals", detail = "No repeated progression issue is visible for this raid.", state = "expanded", routeId = "tools.weakness", params = { raidId = raidId } })
        y = y - 280
    elseif section == "notes" then
        y = addOverviewHeader(frame.scrollChild, "Officer Notes And Setup", y)
        local strategyNames = collectRaidStrategyNames(raidId)
        local templateNames = collectRaidAssignmentTemplates(raidId)
        local columnWidth = math.floor((contentWidth - 12) / 2)
        addRaidTextList(frame.scrollChild, "Strategy Profiles", strategyNames, 0, y, columnWidth, 200, #strategyNames > 0 and "expanded" or "muted", "No strategy profiles registered for this raid.")
        addRaidTextList(frame.scrollChild, "Assignment Templates", templateNames, columnWidth + 12, y, columnWidth, 200, #templateNames > 0 and "selected" or "muted", "No assignment templates registered for this raid.")
        y = y - 216
        local noteRows = {
            { label = "Raid notes", detail = "Open private officer notes for raid-level reminders.", state = "expanded", routeId = "tools.officernotes", params = { kind = "raid", key = raidId, raidId = raidId } },
            { label = "Strategy editor", detail = "Edit or sync custom strategy text for this raid.", state = "selected", routeId = "tools.strategy", params = { raidId = raidId } },
            { label = "Officer pack", detail = "Export/import raid assignments, notes, and strategy setup.", state = "expanded", routeId = "tools.officerpackv2", params = { raidId = raidId } },
            { label = "Data completeness", detail = completeDetail, state = completeState, routeId = "tools.raidcompleteness", params = { raidId = raidId } },
        }
        local panel, innerY = addRaidPanel(frame.scrollChild, "Setup Shortcuts", "The main maintenance links for this raid.", 0, y, contentWidth, 230, "expanded")
        addRaidPanelRows(panel, noteRows, innerY, contentWidth, 4)
        y = y - 252
    end

    frame.scrollChild:SetHeight(math.max(900, math.abs(y) + 80))
    frame.scroll:SetVerticalScroll(0)
end

function Addon:ShowRaidHome(options)
    local renderStartedAt = profileNowMs()
    options = options or {}
    local frame = self:CreateEncyclopedia()
    frame:Show()
    self:UseStandardEncyclopediaContent()
    if options.resetHistory then
        self.mainBackStack = {}
    end
    local routeParams = copyParams(options.routeParams)
    local selectedPhase = routeParams.phase or self.selectedRaidAtlasPhase or "all"
    routeParams.phase = selectedPhase
    self.selectedRaidAtlasPhase = selectedPhase
    local route = { kind = "route", id = options.routeId or "raids.home", params = routeParams }
    self:PushMainView(route, options)
    self.currentMainRoute = copyMainView(route)
    self.selectedMainTab = "guide"
    self.selectedRaidId = nil
    self.selectedEncounterId = nil
    self:RefreshHeaderTabs()
    self:RefreshEncyclopediaNav()
    UI.Clear(frame.scrollChild)
    frame.scrollChild._trcContentWidth = frame.scrollChild._trcContentWidth or 836
    frame.scrollChild:SetHeight(1400)
    local contentWidth = frame.scrollChild._trcContentWidth or 836

    local y = -4
    local currentRaidId = self.GetCurrentRaidId and self:GetCurrentRaidId() or nil
    local currentRaid = currentRaidId and self.raids and self.raids[currentRaidId] or nil
    local totalBosses, totalLoot, totalSessions = 0, 0, 0
    for _, raidKey in ipairs(self.raidOrder or {}) do
        totalBosses = totalBosses + #(self:GetBossesForRaid(raidKey) or {})
        totalLoot = totalLoot + countRaidLootRows(self, raidKey)
        totalSessions = totalSessions + collectRaidMemoryStats(self, raidKey).sessions
    end

    local hero = UI.Track(frame.scrollChild, UI.CreateCard(nil, frame.scrollChild, contentWidth, 146, nil, currentRaid and "selected" or "expanded"))
    hero:SetPoint("TOPLEFT", frame.scrollChild, "TOPLEFT", 0, y)
    local heroImage = hero:CreateTexture(nil, "ARTWORK")
    heroImage:SetPoint("TOPLEFT", hero, "TOPLEFT", 5, -5)
    heroImage:SetPoint("BOTTOMRIGHT", hero, "BOTTOMRIGHT", -5, 5)
    heroImage:SetTexture((currentRaid and currentRaid.homeImage) or Addon.logoTexture or "Interface\\Icons\\INV_Misc_Map_01")
    heroImage:SetTexCoord(0.02, 0.98, 0.02, 0.98)
    heroImage:SetAlpha(currentRaid and 0.30 or 0.16)

    local shade = hero:CreateTexture(nil, "OVERLAY")
    shade:SetTexture("Interface\\Buttons\\WHITE8X8")
    shade:SetAllPoints(hero)
    shade:SetVertexColor(0, 0, 0, 0.48)

    local eyebrow = UI.CreateText(hero, "Raid Atlas", "GameFontDisableSmall", 190, "LEFT")
    eyebrow:SetPoint("TOPLEFT", hero, "TOPLEFT", 18, -14)
    eyebrow:SetTextColor(UI.Theme.arcane.r, UI.Theme.arcane.g, UI.Theme.arcane.b, 1)

    local titleText = currentRaid and ("Current: " .. tostring(currentRaid.name)) or "TBC Raid Encyclopedia"
    local title = UI.Track(hero, UI.CreateText(hero, titleText, "GameFontNormalHuge", contentWidth - 300, "LEFT"))
    title:SetPoint("TOPLEFT", eyebrow, "BOTTOMLEFT", 0, -6)
    title:SetTextColor(UI.Theme.gold.r, UI.Theme.gold.g, UI.Theme.gold.b, 1)

    local introText = currentRaid and "You are inside a supported raid. Open it directly, or browse all phases below."
        or "Choose a raid to open its boss board, loot atlas, prep, progression, and officer notes."
    local intro = UI.Track(hero, UI.CreateText(hero, introText, "GameFontHighlight", contentWidth - 320, "LEFT"))
    intro:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -8)
    intro:SetTextColor(UI.Theme.text.r, UI.Theme.text.g, UI.Theme.text.b, 1)

    local raidBadge = UI.Track(hero, UI.CreateBadge(hero, tostring(#(self.raidOrder or {})) .. " raids", 88, "expanded"))
    raidBadge:SetPoint("TOPRIGHT", hero, "TOPRIGHT", -16, -14)
    local bossBadge = UI.Track(hero, UI.CreateBadge(hero, tostring(totalBosses) .. " bosses", 94, "selected"))
    bossBadge:SetPoint("TOPRIGHT", raidBadge, "BOTTOMRIGHT", 0, -7)
    local lootBadge = UI.Track(hero, UI.CreateBadge(hero, tostring(totalLoot) .. " loot", 94, "muted"))
    lootBadge:SetPoint("TOPRIGHT", bossBadge, "BOTTOMRIGHT", 0, -7)

    local primary = UI.Track(hero, UI.CreateButton(nil, hero, currentRaid and "Open Current" or "Phase 1", currentRaid and 112 or 84, 26))
    primary:SetPoint("BOTTOMLEFT", hero, "BOTTOMLEFT", 18, 15)
    UI.SetButtonAccent(primary, "selected")
    primary:SetScript("OnClick", function()
        if currentRaidId then
            Addon:NavigateToRoute("raid.detail", { raidId = currentRaidId, section = "bosses" })
        else
            Addon:NavigateToRoute("raids.home", { phase = "phase1" }, { replace = true })
        end
    end)
    local search = UI.Track(hero, UI.CreateButton(nil, hero, "Search", 82, 26))
    search:SetPoint("LEFT", primary, "RIGHT", 8, 0)
    UI.SetButtonAccent(search, "expanded")
    search:SetScript("OnClick", function()
        Addon:FocusGlobalSearch("")
    end)
    local memory = UI.Track(hero, UI.CreateButton(nil, hero, "Recorded", 92, 26))
    memory:SetPoint("LEFT", search, "RIGHT", 8, 0)
    UI.SetButtonAccent(memory, totalSessions > 0 and "selected" or "muted")
    memory:SetScript("OnClick", function()
        Addon:NavigateToRoute("memory.sessions")
    end)

    y = y - 162
    y = self:RenderRouteBreadcrumbs(frame.scrollChild, y, route)

    local metricWidth = math.floor((contentWidth - 30) / 4)
    addRaidKpi(frame.scrollChild, "Supported", tostring(#(self.raidOrder or {})), "Every TBC phase raid from Karazhan to Sunwell.", 0, y, metricWidth, "expanded", "raids.home", { phase = "all" })
    addRaidKpi(frame.scrollChild, "Boss Guides", tostring(totalBosses), "Phase-aware boss guides with models, mechanics, roles, loot, and prep.", metricWidth + 10, y, metricWidth, "selected", "raids.home", { phase = selectedPhase })
    addRaidKpi(frame.scrollChild, "Loot Items", tostring(totalLoot), "Mapped loot rows are shown as hoverable atlas-style icons.", (metricWidth + 10) * 2, y, metricWidth, totalLoot > 0 and "selected" or "muted", "raids.home", { phase = selectedPhase })
    addRaidKpi(frame.scrollChild, "Recorded", tostring(totalSessions), "Local recorded raid sessions connected to supported raids.", (metricWidth + 10) * 3, y, metricWidth, totalSessions > 0 and "expanded" or "muted", "memory.sessions")
    y = y - 92

    y = addOverviewHeader(frame.scrollChild, "Phase Filter", y)
    local filterTabs = {
        { key = "all", label = "All", width = 62 },
        { key = "phase1", label = "Phase 1", width = 86 },
        { key = "phase2", label = "Phase 2", width = 86 },
        { key = "phase3", label = "Phase 3", width = 86 },
        { key = "phase4", label = "Phase 4", width = 86 },
        { key = "phase5", label = "Phase 5", width = 86 },
    }
    local tabX = 0
    for _, tab in ipairs(filterTabs) do
        local button = UI.Track(frame.scrollChild, UI.CreateButton(nil, frame.scrollChild, tab.label, tab.width, 24))
        button:SetPoint("TOPLEFT", frame.scrollChild, "TOPLEFT", tabX, y)
        UI.SetButtonAccent(button, selectedPhase == tab.key and "selected" or "muted")
        button:SetScript("OnClick", function()
            Addon.selectedRaidAtlasPhase = tab.key
            Addon:NavigateToRoute("raids.home", { phase = tab.key }, { replace = true })
        end)
        UI.AddTooltip(button, tab.label, "Filter the raid atlas by content phase.")
        tabX = tabX + tab.width + 8
    end
    y = y - 44

    local columns = 3
    local cardWidth = math.floor((contentWidth - 24) / columns)
    local cardHeight = 170
    local gap = 12
    for _, group in ipairs(buildRaidPhaseGroups(self)) do
        if selectedPhase == "all" or selectedPhase == group.id then
            local header = UI.Track(frame.scrollChild, UI.CreateText(frame.scrollChild, group.label, "GameFontNormalLarge", contentWidth, "LEFT"))
            header:SetPoint("TOPLEFT", frame.scrollChild, "TOPLEFT", 0, y)
            header:SetTextColor(UI.Theme.arcane.r, UI.Theme.arcane.g, UI.Theme.arcane.b, 1)
            y = y - 30

            local column = 0
            local rowStartY = y
            for _, raidId in ipairs(group.raids) do
                local raid = self.raids and self.raids[raidId]
                if raid then
                    local x = column * (cardWidth + gap)
                    addRaidAtlasCard(frame.scrollChild, raid, raidId, x, rowStartY, cardWidth, cardHeight, currentRaidId == raidId)
                    column = column + 1
                    if column >= columns then
                        column = 0
                        rowStartY = rowStartY - cardHeight - gap
                    end
                end
            end
            if column > 0 then
                rowStartY = rowStartY - cardHeight - gap
            end
            y = rowStartY - 12
        end
    end

    frame.scrollChild:SetHeight(math.max(900, math.abs(y) + 80))
    frame.scroll:SetVerticalScroll(0)
    if self.RecordProfilerRouteTiming then
        self:RecordProfilerRouteTiming("raids.home", profileNowMs() - renderStartedAt)
    end
end

function Addon:ShowHealthCheckInFrame(options)
    local frame, parent, y = self:BeginMainTab("health", "Addon Health Check", 700, self:MainRouteOptions("tools.health", options))

    for _, line in ipairs(self:RunHealthCheck()) do
        local text = UI.Track(parent, UI.CreateText(parent, line, "GameFontHighlight", 590, "LEFT"))
        text:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
        y = y - 24
    end
    frame.scrollChild:SetHeight(math.max(700, math.abs(y) + 80))
end

local function addRouteCard(parent, title, detail, x, y, width, height, routeId, params, state)
    if (routeId == "tools.confidencegate" or routeId == "tools.pullgate") and Addon:GetSetting("showGateSurfaces") == false then
        return nil
    end
    local card = UI.Track(parent, UI.CreateCard(nil, parent, width, height, nil, state))
    card:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    card:EnableMouse(true)
    card:SetScript("OnMouseUp", function(_, button)
        if button == "LeftButton" and routeId then
            Addon:NavigateToRoute(routeId, params)
        end
    end)

    local tooltipBody = tostring(detail or "")
    if routeId then
        tooltipBody = tooltipBody .. "\nClick to open."
    end

    local info = UI.Track(card, UI.CreateInfoIcon(nil, card, title, tooltipBody))
    info:SetPoint("TOPRIGHT", card, "TOPRIGHT", -10, -10)

    local titleText = UI.CreateText(card, title, "GameFontNormal", width - 52, "LEFT")
    titleText:SetPoint("TOPLEFT", card, "TOPLEFT", 14, -12)
    titleText:SetTextColor(UI.Theme.gold.r, UI.Theme.gold.g, UI.Theme.gold.b, 1)

    local detailText = UI.CreateText(card, detail or "", "GameFontHighlightSmall", width - 24, "LEFT")
    detailText:SetPoint("TOPLEFT", titleText, "BOTTOMLEFT", 0, -8)
    detailText:SetTextColor(UI.Theme.textMuted.r, UI.Theme.textMuted.g, UI.Theme.textMuted.b, 1)
    UI.AddTooltip(card, title, tooltipBody)
    return card
end

local function addRouteRow(parent, row, y, state)
    if row and (row.routeId == "tools.confidencegate" or row.routeId == "tools.pullgate") and Addon:GetSetting("showGateSurfaces") == false then
        return y
    end
    local width = parent._trcContentWidth or 836
    local card = UI.Track(parent, UI.CreateCard(nil, parent, width, 56, nil, state or row.state))
    card:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
    card:EnableMouse(true)
    card:SetScript("OnMouseUp", function(_, button)
        if button == "LeftButton" and row.routeId then
            Addon:NavigateToRoute(row.routeId, row.params)
        end
    end)

    local tooltipTitle = tostring(row.label or "Route")
    local tooltipBody = tostring(row.tooltip or row.detail or "")
    if row.routeId then
        tooltipBody = tooltipBody .. "\nClick to open."
    end
    local info = UI.Track(card, UI.CreateInfoIcon(nil, card, tooltipTitle, tooltipBody))
    info:SetPoint("TOPRIGHT", card, "TOPRIGHT", -12, -10)

    local title = UI.CreateText(card, tooltipTitle, "GameFontNormal", math.max(220, width - 56), "LEFT")
    title:SetPoint("TOPLEFT", card, "TOPLEFT", 14, -10)
    title:SetTextColor(UI.Theme.gold.r, UI.Theme.gold.g, UI.Theme.gold.b, 1)

    local detail = UI.CreateText(card, tostring(row.detail or ""), "GameFontHighlightSmall", width - 56, "LEFT")
    detail:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -6)
    detail:SetTextColor(UI.Theme.textMuted.r, UI.Theme.textMuted.g, UI.Theme.textMuted.b, 1)
    UI.AddTooltip(card, tooltipTitle, tooltipBody)
    return y - 66
end

local function addRouteRows(parent, y, title, rows, emptyText, limit)
    y = addOverviewHeader(parent, title, y)
    rows = rows or {}
    if #rows == 0 then
        return addOverviewLine(parent, emptyText or "None yet.", y, "GameFontHighlightSmall") - 8
    end
    limit = limit or #rows
    for index, row in ipairs(rows) do
        if index > limit then
            y = addOverviewLine(parent, "+" .. tostring(#rows - limit) .. " more.", y, "GameFontDisableSmall")
            break
        end
        y = addRouteRow(parent, row, y)
    end
    return y - 8
end

local function dashboardDuration(seconds)
    seconds = tonumber(seconds)
    if not seconds or seconds <= 0 then
        return "n/a"
    end
    seconds = math.floor(seconds + 0.5)
    if seconds >= 3600 then
        return tostring(math.floor(seconds / 3600)) .. "h " .. string.format("%02dm", math.floor((seconds % 3600) / 60))
    elseif seconds >= 60 then
        return tostring(math.floor(seconds / 60)) .. "m " .. string.format("%02ds", seconds % 60)
    end
    return tostring(seconds) .. "s"
end

local function dashboardShortName(name)
    name = tostring(name or "")
    return name:match("^([^-]+)") or name
end

local function dashboardTrim(text, limit)
    text = tostring(text or "")
    limit = limit or 72
    if text:len() <= limit then
        return text
    end
    return text:sub(1, math.max(1, limit - 3)) .. "..."
end

local function dashboardStateColor(state)
    if state == "danger" then
        return UI.Theme.ember
    elseif state == "selected" then
        return UI.Theme.gold
    elseif state == "expanded" then
        return UI.Theme.arcane
    elseif state == "muted" then
        return UI.Theme.textMuted
    end
    return UI.Theme.fel
end

local function dashboardStateLabel(state)
    if state == "danger" then
        return "Risk"
    elseif state == "selected" then
        return "Review"
    elseif state == "expanded" then
        return "Ready"
    end
    return "Info"
end

local function dashboardClickable(frame, routeId, params, title, detail)
    if not frame or not routeId then
        return
    end
    frame:EnableMouse(true)
    if frame.RegisterForClicks then
        frame:RegisterForClicks("LeftButtonUp")
    end
    frame:SetScript("OnMouseUp", function(_, button)
        if button == "LeftButton" then
            Addon:NavigateToRoute(routeId, params)
        end
    end)
    UI.AddTooltip(frame, title, tostring(detail or "") .. "\nClick to open.")
end

local function refreshDashboardActionRows()
    local routeId = Addon.GetCurrentRouteId and Addon:GetCurrentRouteId() or "home"
    local params = Addon.GetCurrentRouteParams and Addon:GetCurrentRouteParams() or nil
    if routeId then
        Addon:NavigateToRoute(routeId, params, { replace = true })
    end
end

local function addDashboardDismissButton(button, row)
    if not Addon.IsActionRowDismissible or not Addon:IsActionRowDismissible(row) then
        return 0
    end
    local dismiss = UI.Track(button, UI.CreateButton(nil, button, "x", 22, 18))
    dismiss:SetPoint("RIGHT", button, "RIGHT", -78, 0)
    UI.SetButtonAccent(dismiss, "muted")
    dismiss:SetScript("OnClick", function()
        local ok, message = Addon:DismissActionRow(row)
        if Addon.Print and message then
            Addon:Print(message)
        end
        if ok then
            refreshDashboardActionRows()
        end
    end)
    UI.AddTooltip(dismiss, row.dismissVerb or (Addon.GetActionRowDismissVerb and Addon:GetActionRowDismissVerb(row)) or "Dismiss", "Hide this exact row until it changes. Live pull gates are snoozed instead of hidden forever.")
    return 28
end

local function addDashboardMetric(parent, label, value, detail, x, y, width, state, routeId, params)
    local card = UI.Track(parent, UI.CreateCard(nil, parent, width, 74, nil, state))
    card:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    dashboardClickable(card, routeId, params, label, detail)

    local valueText = UI.CreateText(card, tostring(value or "0"), "GameFontNormalLarge", width - 30, "LEFT")
    valueText:SetPoint("TOPLEFT", card, "TOPLEFT", 12, -9)
    valueText:SetTextColor(UI.Theme.gold.r, UI.Theme.gold.g, UI.Theme.gold.b, 1)

    local labelText = UI.CreateText(card, tostring(label or ""), "GameFontHighlightSmall", width - 28, "LEFT")
    labelText:SetPoint("TOPLEFT", valueText, "BOTTOMLEFT", 0, -4)
    labelText:SetTextColor(UI.Theme.text.r, UI.Theme.text.g, UI.Theme.text.b, 1)

    local detailText = UI.CreateText(card, dashboardTrim(detail, 42), "GameFontDisableSmall", width - 28, "LEFT")
    detailText:SetPoint("BOTTOMLEFT", card, "BOTTOMLEFT", 12, 9)
    detailText:SetTextColor(UI.Theme.textMuted.r, UI.Theme.textMuted.g, UI.Theme.textMuted.b, 1)

    local info = UI.Track(card, UI.CreateInfoIcon(nil, card, label, detail))
    info:SetPoint("TOPRIGHT", card, "TOPRIGHT", -9, -8)
    return card
end

local function addDashboardAction(parent, title, detail, x, y, width, height, routeId, params, state, texture)
    local card = UI.Track(parent, UI.CreateCard(nil, parent, width, height, nil, state))
    card:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    dashboardClickable(card, routeId, params, title, detail)

    local icon = card:CreateTexture(nil, "ARTWORK")
    icon:SetPoint("TOPLEFT", card, "TOPLEFT", 14, -17)
    icon:SetSize(34, 34)
    icon:SetTexture(texture or "Interface\\Icons\\INV_Misc_Map_01")
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    local color = dashboardStateColor(state)
    icon:SetVertexColor(color.r, color.g, color.b, 0.95)

    local titleText = UI.CreateText(card, tostring(title or ""), "GameFontNormal", width - 70, "LEFT")
    titleText:SetPoint("TOPLEFT", card, "TOPLEFT", 58, -12)
    titleText:SetTextColor(UI.Theme.gold.r, UI.Theme.gold.g, UI.Theme.gold.b, 1)

    local detailText = UI.CreateText(card, dashboardTrim(detail, 76), "GameFontHighlightSmall", width - 70, "LEFT")
    detailText:SetPoint("TOPLEFT", titleText, "BOTTOMLEFT", 0, -7)
    detailText:SetTextColor(UI.Theme.textMuted.r, UI.Theme.textMuted.g, UI.Theme.textMuted.b, 1)

    local info = UI.Track(card, UI.CreateInfoIcon(nil, card, title, detail))
    info:SetPoint("TOPRIGHT", card, "TOPRIGHT", -9, -9)
    return card
end

local function addDashboardPanel(parent, title, detail, x, y, width, height, state)
    local panel = UI.Track(parent, UI.CreateCard(nil, parent, width, height, nil, state))
    panel:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)

    local titleText = UI.CreateText(panel, tostring(title or ""), "GameFontNormal", width - 50, "LEFT")
    titleText:SetPoint("TOPLEFT", panel, "TOPLEFT", 14, -11)
    titleText:SetTextColor(UI.Theme.gold.r, UI.Theme.gold.g, UI.Theme.gold.b, 1)

    local detailText = UI.CreateText(panel, dashboardTrim(detail, 84), "GameFontDisableSmall", width - 56, "LEFT")
    detailText:SetPoint("TOPLEFT", titleText, "BOTTOMLEFT", 0, -5)
    detailText:SetTextColor(UI.Theme.textMuted.r, UI.Theme.textMuted.g, UI.Theme.textMuted.b, 1)

    local info = UI.Track(panel, UI.CreateInfoIcon(nil, panel, title, detail))
    info:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -10, -10)
    return panel, -48
end

local function addDashboardPanelRow(panel, row, y, width)
    row = row or {}
    local height = 42
    local button = UI.Track(panel, CreateFrame("Button", nil, panel))
    button:SetSize(width - 24, height)
    button:SetPoint("TOPLEFT", panel, "TOPLEFT", 12, y)
    button:EnableMouse(true)
    button:RegisterForClicks("LeftButtonUp")
    if row.routeId then
        button:SetScript("OnClick", function()
            Addon:NavigateToRoute(row.routeId, row.params)
        end)
    end

    local color = dashboardStateColor(row.state)
    local bg = button:CreateTexture(nil, "BACKGROUND")
    bg:SetTexture("Interface\\Buttons\\WHITE8X8")
    bg:SetAllPoints(button)
    bg:SetVertexColor(color.r, color.g, color.b, row.state == "danger" and 0.13 or 0.08)

    local accent = button:CreateTexture(nil, "ARTWORK")
    accent:SetTexture("Interface\\Buttons\\WHITE8X8")
    accent:SetPoint("TOPLEFT", button, "TOPLEFT", 0, -3)
    accent:SetPoint("BOTTOMLEFT", button, "BOTTOMLEFT", 0, 3)
    accent:SetWidth(3)
    accent:SetVertexColor(color.r, color.g, color.b, 0.85)

    local dismissReserve = addDashboardDismissButton(button, row)

    local title = UI.CreateText(button, dashboardTrim(row.label or row.title or "Signal", 42), "GameFontNormalSmall", width - 118 - dismissReserve, "LEFT")
    title:SetPoint("TOPLEFT", button, "TOPLEFT", 10, -5)
    title:SetTextColor(UI.Theme.text.r, UI.Theme.text.g, UI.Theme.text.b, 1)

    local detail = UI.CreateText(button, dashboardTrim(row.detail or "", 58), "GameFontDisableSmall", width - 118 - dismissReserve, "LEFT")
    detail:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -3)
    detail:SetTextColor(UI.Theme.textMuted.r, UI.Theme.textMuted.g, UI.Theme.textMuted.b, 1)

    local badge = UI.Track(button, UI.CreateBadge(button, dashboardStateLabel(row.state), 66, row.state))
    badge:SetPoint("RIGHT", button, "RIGHT", -8, 0)
    UI.AddTooltip(button, row.label or row.title or "Signal", tostring(row.detail or "") .. (row.routeId and "\nClick to open." or ""))
    return y - height - 7
end

local function addDashboardPanelRows(panel, rows, y, width, limit, emptyRow)
    rows = rows or {}
    local hiddenCount = 0
    if Addon.FilterActionRows then
        rows, hiddenCount = Addon:FilterActionRows(rows)
    end
    if #rows == 0 and emptyRow then
        rows = { emptyRow }
    end
    limit = limit or #rows
    local shown = 0
    for _, row in ipairs(rows) do
        if shown >= limit then
            break
        end
        y = addDashboardPanelRow(panel, row, y, width)
        shown = shown + 1
    end
    if #rows > limit then
        local more = UI.CreateText(panel, "+" .. tostring(#rows - limit) .. " more", "GameFontDisableSmall", width - 24, "LEFT")
        more:SetPoint("TOPLEFT", panel, "TOPLEFT", 14, y)
        more:SetTextColor(UI.Theme.textMuted.r, UI.Theme.textMuted.g, UI.Theme.textMuted.b, 1)
        y = y - 18
    end
    if hiddenCount > 0 then
        local hidden = UI.CreateText(panel, tostring(hiddenCount) .. " hidden reviewed", "GameFontDisableSmall", width - 24, "LEFT")
        hidden:SetPoint("TOPLEFT", panel, "TOPLEFT", 14, y)
        hidden:SetTextColor(UI.Theme.textMuted.r, UI.Theme.textMuted.g, UI.Theme.textMuted.b, 1)
    end
    return y
end

local function addDashboardLootIcons(panel, rows, y, width, limit)
    rows = rows or {}
    limit = limit or 5
    local x = 14
    local shown = 0
    for _, row in ipairs(rows) do
        if row.itemId and shown < limit then
            local item = {
                itemId = row.itemId,
                itemName = row.itemName or row.label,
                itemLink = row.itemLink,
                quality = row.itemQuality,
                routeId = "tools.lootdecision",
                routeParams = function()
                    return row.params or { itemId = row.itemId, itemValue = row.itemLink or row.itemId }
                end,
                extraTooltipLines = { row.detail },
            }
            local icon = UI.Track(panel, UI.CreateLootItemButton(nil, panel, item, 38))
            icon:SetPoint("TOPLEFT", panel, "TOPLEFT", x, y)
            x = x + 46
            shown = shown + 1
        end
    end
    if shown == 0 then
        local text = UI.CreateText(panel, "No pending epic loot icons.", "GameFontDisableSmall", width - 28, "LEFT")
        text:SetPoint("TOPLEFT", panel, "TOPLEFT", 14, y - 8)
        text:SetTextColor(UI.Theme.textMuted.r, UI.Theme.textMuted.g, UI.Theme.textMuted.b, 1)
    end
    return y - 48
end

local function addDashboardFooter(parent, y, width, items)
    local buttonWidth = math.floor((width - 50) / 6)
    local x = 0
    for _, item in ipairs(items) do
        local button = UI.Track(parent, UI.CreateButton(nil, parent, item.label, buttonWidth, 28))
        button:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
        UI.SetButtonAccent(button, item.state or "muted")
        button:SetScript("OnClick", function()
            Addon:NavigateToRoute(item.routeId, item.params)
        end)
        UI.AddTooltip(button, item.label, item.detail or "")
        x = x + buttonWidth + 10
    end
    return y - 42
end

function Addon:ShowCoachHomeInFrame(options)
    local renderStartedAt = profileNowMs()
    options = options or {}
    local frame, parent, y = self:BeginMainTab("home", "Today", 1500, self:MainRouteOptions("home", options))
    local width = parent._trcContentWidth or 836

    local currentRaidId = measuredProvider(self, "home.current_raid", nil, function()
        return self.GetCurrentRaidId and self:GetCurrentRaidId() or nil
    end)
    local currentRaid = currentRaidId and self.raids and self.raids[currentRaidId] or nil
    local activeEncounter = measuredProvider(self, "home.active_encounter", nil, function()
        return self.GetActiveEncounter and self:GetActiveEncounter() or nil
    end)
    local lastSession = measuredProvider(self, "home.last_session", nil, function()
        return self.GetLastRaidMemorySession and self:GetLastRaidMemorySession() or nil
    end)

    if self:GetSetting("simpleNavigation") ~= false then
        if not activeEncounter and self.FindEncounterByUnit then
            activeEncounter = self:FindEncounterByUnit("target")
        end
        if not currentRaidId and activeEncounter then
            currentRaidId = activeEncounter.raidId
            currentRaid = currentRaidId and self.raids and self.raids[currentRaidId] or nil
        end

        local summary = lastSession and measuredProvider(self, "home.session_summary", nil, function()
            return self.GetRaidMemorySessionSummary and self:GetRaidMemorySessionSummary(lastSession) or nil
        end) or nil
        local currentRoster = measuredProvider(self, "home.roster", {}, function()
            return self.GetCurrentRaidMemoryRoster and self:GetCurrentRaidMemoryRoster() or {}
        end) or {}
        local warningRows = measuredProvider(self, "home.warnings", {}, function()
            return self.GetCurrentRaidWarningRows and self:GetCurrentRaidWarningRows(12) or {}
        end) or {}
        local pendingLoot = measuredProvider(self, "home.pending_loot_summary", { count = 0 }, function()
            return self.GetPendingLootDecisionSummary and self:GetPendingLootDecisionSummary() or { count = 0 }
        end) or { count = 0 }
        local pendingLootRows = measuredProvider(self, "home.pending_loot_rows", {}, function()
            return self.GetPendingLootDecisionRows and self:GetPendingLootDecisionRows(6) or {}
        end) or {}
        local recorderOn = self.IsLiveRecorderEnabled and self:IsLiveRecorderEnabled()
        local roleRows = measuredProvider(self, "home.role_mode", {}, function()
            return self.GetRoleHomeModeRows and self:GetRoleHomeModeRows(1) or {}
        end) or {}
        local roleDetail = roleRows[1] and roleRows[1].detail or "Role home mode not configured."
        local roleLabel = dashboardTrim(tostring(roleDetail):gsub("^Saved ", ""), 24)
        local cachedFixRows = measuredProvider(self, "home.cached_fix_rows", {}, function()
            return self.GetCachedFixFirstRows and self:GetCachedFixFirstRows(currentRaidId, activeEncounter, 4, {
                ttl = 20,
                allowStale = true,
                scheduleRefresh = true,
                refreshLimit = 12,
                delay = 4,
                cooldown = 30,
            }) or {}
        end) or {}
        local fastActionRows = {}
        if (pendingLoot.count or 0) > 0 then
            table.insert(fastActionRows, {
                label = "Review queued loot",
                detail = tostring(pendingLoot.count or 0) .. " pending epic award(s). Latest: " .. tostring(pendingLoot.latestLabel or "unknown item"),
                state = "selected",
                routeId = "tools.autolootdecision",
            })
        end
        for index, row in ipairs(warningRows) do
            if index > 2 then
                break
            end
            table.insert(fastActionRows, {
                label = dashboardShortName(row.displayName or row.playerName) .. " - " .. tostring(row.tag or "tag"),
                detail = row.note and row.note ~= "" and row.note or tostring(row.detail or "Tagged player in the current raid context."),
                state = row.state or "danger",
                routeId = row.routeId or "memory.player",
                params = row.params or (row.playerName and { playerName = row.playerName } or nil),
            })
        end
        if activeEncounter then
            table.insert(fastActionRows, {
                label = "Open boss checks",
                detail = "Deep pull, timer, assignment, and data checks are scoped to " .. tostring(activeEncounter.name) .. ".",
                state = "expanded",
                routeId = "tools.fixfirst",
                params = { encounterId = activeEncounter.id, raidId = activeEncounter.raidId },
            })
        elseif currentRaid then
            table.insert(fastActionRows, {
                label = "Review raid context",
                detail = "Open the raid overview, boss list, and loot sources for " .. tostring(currentRaid.name) .. ".",
                state = "expanded",
                routeId = "raid.detail",
                params = { raidId = currentRaidId },
            })
        elseif summary then
            table.insert(fastActionRows, {
                label = "Latest recorded raid",
                detail = tostring(summary.instanceName or "Recorded raid") .. " is available for review.",
                state = "selected",
                routeId = "memory.session",
                params = { sessionId = summary.id },
            })
        end
        local primaryRoute = activeEncounter and "boss.guide" or (currentRaidId and "raid.detail" or "raids.home")
        local primaryParams = activeEncounter and { encounterId = activeEncounter.id, section = "overview" } or (currentRaidId and { raidId = currentRaidId } or nil)
        local primaryLabel = activeEncounter and "Boss Guide" or (currentRaidId and "Current Raid" or "Choose Raid")
        local heroState = activeEncounter and "selected" or (currentRaid and "expanded" or "muted")
        local heroTitle = activeEncounter and activeEncounter.name or (currentRaid and currentRaid.name or "Ready Room")
        local heroDetail = activeEncounter and ("Active boss context in " .. tostring(currentRaid and currentRaid.name or activeEncounter.raidName or "raid") .. ".")
            or (currentRaid and "Supported raid detected. Today is scoped to this instance, roster, loot queue, and alerts."
            or "No supported raid detected. Choose a raid, review guild history, or search for a player, boss, item, or tool.")

        local hero = UI.Track(parent, UI.CreateCard(nil, parent, width, 148, nil, heroState))
        hero:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
        dashboardClickable(hero, primaryRoute, primaryParams, heroTitle, heroDetail)

        local heroImage = hero:CreateTexture(nil, "ARTWORK")
        heroImage:SetPoint("TOPLEFT", hero, "TOPLEFT", 5, -5)
        heroImage:SetPoint("BOTTOMRIGHT", hero, "BOTTOMRIGHT", -5, 5)
        heroImage:SetTexture((currentRaid and (currentRaid.homeImage or currentRaid.texture)) or Addon.logoTexture or "Interface\\Icons\\INV_Misc_Map_01")
        heroImage:SetTexCoord(0.02, 0.98, 0.02, 0.98)
        heroImage:SetAlpha(currentRaid and 0.28 or 0.16)

        local shade = hero:CreateTexture(nil, "OVERLAY")
        shade:SetTexture("Interface\\Buttons\\WHITE8X8")
        shade:SetAllPoints(hero)
        shade:SetVertexColor(0, 0, 0, 0.44)

        local eyebrow = UI.CreateText(hero, "Today", "GameFontDisableSmall", 250, "LEFT")
        eyebrow:SetPoint("TOPLEFT", hero, "TOPLEFT", 18, -14)
        eyebrow:SetTextColor(UI.Theme.arcane.r, UI.Theme.arcane.g, UI.Theme.arcane.b, 1)

        local heroName = UI.CreateText(hero, heroTitle, "GameFontNormalHuge", width - 300, "LEFT")
        heroName:SetPoint("TOPLEFT", eyebrow, "BOTTOMLEFT", 0, -6)
        heroName:SetTextColor(UI.Theme.gold.r, UI.Theme.gold.g, UI.Theme.gold.b, 1)

        local heroLine = UI.CreateText(hero, heroDetail, "GameFontHighlight", width - 320, "LEFT")
        heroLine:SetPoint("TOPLEFT", heroName, "BOTTOMLEFT", 0, -8)
        heroLine:SetTextColor(UI.Theme.text.r, UI.Theme.text.g, UI.Theme.text.b, 1)

        local roleBadge = UI.Track(hero, UI.CreateBadge(hero, roleLabel, 170, "selected"))
        roleBadge:SetPoint("TOPRIGHT", hero, "TOPRIGHT", -16, -14)
        UI.AddTooltip(roleBadge, "Role Home Mode", roleDetail)
        local recorderBadge = UI.Track(hero, UI.CreateBadge(hero, recorderOn and "Recorder ON" or "Recorder OFF", 112, recorderOn and "expanded" or "muted"))
        recorderBadge:SetPoint("TOPRIGHT", roleBadge, "BOTTOMRIGHT", 0, -7)
        UI.AddTooltip(recorderBadge, "Live Recorder", recorderOn and "Progression capture is enabled." or "Recorder is off. Turn it on when validating progression data.")
        local rosterBadge = UI.Track(hero, UI.CreateBadge(hero, tostring(#currentRoster) .. " raiders", 112, #currentRoster >= 10 and "expanded" or "muted"))
        rosterBadge:SetPoint("TOPRIGHT", recorderBadge, "BOTTOMRIGHT", 0, -7)
        UI.AddTooltip(rosterBadge, "Current Raid Roster", "Valid recorded raids require at least 10 raid members in a supported raid.")

        local primary = UI.Track(hero, UI.CreateButton(nil, hero, primaryLabel, 118, 28))
        primary:SetPoint("BOTTOMLEFT", hero, "BOTTOMLEFT", 18, 15)
        UI.SetButtonAccent(primary, heroState)
        primary:SetScript("OnClick", function()
            Addon:NavigateToRoute(primaryRoute, primaryParams)
        end)
        local fix = UI.Track(hero, UI.CreateButton(nil, hero, "Next Actions", 112, 28))
        fix:SetPoint("LEFT", primary, "RIGHT", 10, 0)
        UI.SetButtonAccent(fix, "danger")
        fix:SetScript("OnClick", function()
            Addon:NavigateToRoute("tools.fixfirst", activeEncounter and { encounterId = activeEncounter.id, raidId = activeEncounter.raidId } or (currentRaidId and { raidId = currentRaidId } or nil))
        end)
        local queue = UI.Track(hero, UI.CreateButton(nil, hero, "Loot Queue", 100, 28))
        queue:SetPoint("LEFT", fix, "RIGHT", 10, 0)
        UI.SetButtonAccent(queue, (pendingLoot.count or 0) > 0 and "selected" or "muted")
        queue:SetScript("OnClick", function()
            Addon:NavigateToRoute("tools.autolootdecision")
        end)
        y = y - 164

        local metricWidth = math.floor((width - 40) / 5)
        addDashboardMetric(parent, "Raid", currentRaid and "Detected" or "None", currentRaid and currentRaid.name or "Open the raid encyclopedia.", 0, y, metricWidth, currentRaid and "expanded" or "muted", currentRaidId and "raid.detail" or "raids.home", currentRaidId and { raidId = currentRaidId } or nil)
        addDashboardMetric(parent, "Roster", tostring(#currentRoster), #currentRoster >= 10 and "Valid raid-size roster." or "Need 10+ supported raid members.", metricWidth + 10, y, metricWidth, #currentRoster >= 10 and "expanded" or "muted", "memory.raidrosters")
        addDashboardMetric(parent, "Warnings", tostring(#warningRows), #warningRows > 0 and "Tagged players need attention." or "No current tagged-player warnings.", (metricWidth + 10) * 2, y, metricWidth, #warningRows > 0 and "danger" or "expanded", "memory.warnings")
        addDashboardMetric(parent, "Loot Queue", tostring(pendingLoot.count or 0), (pendingLoot.count or 0) > 0 and tostring(pendingLoot.latestLabel or "Pending award") or "No pending epic review.", (metricWidth + 10) * 3, y, metricWidth, (pendingLoot.count or 0) > 0 and "selected" or "expanded", "tools.autolootdecision")
        addDashboardMetric(parent, "History", summary and dashboardDuration(summary.clearDuration) or "None", summary and (tostring(summary.bossKills or 0) .. " boss kill(s), " .. tostring(summary.lootCount or 0) .. " loot.") or "No recorded raid yet.", (metricWidth + 10) * 4, y, metricWidth, summary and "selected" or "muted", summary and "memory.session" or "memory.sessions", summary and { sessionId = summary.id } or nil)
        y = y - 92

        local actionWidth = math.floor((width - 30) / 4)
        addDashboardAction(parent, "Next Actions", "One merged priority queue for pull, loot, roster, and data follow-ups.", 0, y, actionWidth, 84, "tools.fixfirst", activeEncounter and { encounterId = activeEncounter.id, raidId = activeEncounter.raidId } or (currentRaidId and { raidId = currentRaidId } or nil), "danger", "Interface\\Icons\\Ability_Warrior_RallyingCry")
        addDashboardAction(parent, "Pull Readiness", "Boss gate, assignments, inspections, and readiness blockers.", actionWidth + 10, y, actionWidth, 84, "tools.pullgate", activeEncounter and { encounterId = activeEncounter.id, raidId = activeEncounter.raidId } or (currentRaidId and { raidId = currentRaidId } or nil), "selected", "Interface\\Icons\\Ability_Warrior_ShieldWall")
        addDashboardAction(parent, "Loot Decision", "Hoverable item decision flow for queued or manual epic loot.", (actionWidth + 10) * 2, y, actionWidth, 84, "tools.lootcouncilv2", nil, (pendingLoot.count or 0) > 0 and "selected" or "expanded", "Interface\\Icons\\INV_Misc_Gem_Pearl_05")
        addDashboardAction(parent, "Player Memory", "Raiders, tags, attendance, loot history, and latest gear.", (actionWidth + 10) * 3, y, actionWidth, 84, "memory.players", nil, #warningRows > 0 and "danger" or "expanded", "Interface\\Icons\\INV_Misc_GroupLooking")
        y = y - 102

        local columnWidth = math.floor((width - 12) / 2)
        local fixRows = #cachedFixRows > 0 and cachedFixRows or fastActionRows
        local leftPanel, leftY = addDashboardPanel(parent, "Next Actions", #cachedFixRows > 0 and "Cached deep priority rows. Open Fix First to refresh every scan." or "Fast live signals only. Deep checks open from Fix First.", 0, y, columnWidth, 236, #fixRows > 0 and "danger" or "expanded")
        addDashboardPanelRows(leftPanel, fixRows, leftY, columnWidth, 4, { label = "No urgent signals", detail = "No assignment, loot, roster, or data blocker is visible.", state = "expanded", routeId = "tools.officerdashboard", params = currentRaidId and { raidId = currentRaidId } or nil })

        local rightPanel, rightY = addDashboardPanel(parent, "Live Context", "Current instance, active boss, roster, recorder, and player warnings.", columnWidth + 12, y, columnWidth, 236, currentRaid and "selected" or "muted")
        local liveRows = {}
        table.insert(liveRows, {
            label = currentRaid and currentRaid.name or "No supported raid detected",
            detail = activeEncounter and ("Active boss: " .. tostring(activeEncounter.name)) or (currentRaid and "Open the raid overview or boss list." or "Use Raids to choose a TBC instance."),
            state = currentRaid and "selected" or "muted",
            routeId = currentRaidId and "raid.detail" or "raids.home",
            params = currentRaidId and { raidId = currentRaidId } or nil,
        })
        table.insert(liveRows, {
            label = "Roster snapshot",
            detail = tostring(#currentRoster) .. " current raid member(s). Valid memory sessions require 10+.",
            state = #currentRoster >= 10 and "expanded" or "muted",
            routeId = "memory.raidrosters",
        })
        if #warningRows > 0 then
            for index, row in ipairs(warningRows) do
                if index > 2 then break end
                table.insert(liveRows, {
                    label = dashboardShortName(row.displayName or row.playerName) .. " - " .. tostring(row.tag or "tag"),
                    detail = row.note and row.note ~= "" and row.note or "Tagged player in current/latest roster.",
                    state = row.state or "danger",
                    routeId = "memory.player",
                    params = { playerName = row.playerName },
                })
            end
        else
            table.insert(liveRows, { label = "No tagged-player warning", detail = "Current/latest roster has no toxic or avoid tag surfaced.", state = "expanded", routeId = "memory.warnings" })
        end
        addDashboardPanelRows(rightPanel, liveRows, rightY, columnWidth, 4)
        y = y - 252

        leftPanel, leftY = addDashboardPanel(parent, "Loot Intelligence", "Queued epic awards, hoverable icons, wishlist conflicts, and RNG checks.", 0, y, columnWidth, 208, (pendingLoot.count or 0) > 0 and "selected" or "expanded")
        leftY = addDashboardLootIcons(leftPanel, pendingLootRows, leftY + 6, columnWidth, 5)
        local lootRows = {}
        if (pendingLoot.count or 0) > 0 then
            table.insert(lootRows, {
                label = "Review queued loot",
                detail = tostring(pendingLoot.count) .. " pending epic award(s). Latest: " .. tostring(pendingLoot.latestLabel or "unknown item"),
                state = "selected",
                routeId = "tools.autolootdecision",
            })
        end
        for _, row in ipairs(measuredProvider(self, "home.loot_conflicts", {}, function()
            return self.GetLootWishlistConflictRows and self:GetLootWishlistConflictRows(currentRaidId, 3) or {}
        end) or {}) do
            table.insert(lootRows, row)
        end
        addDashboardPanelRows(leftPanel, lootRows, leftY, columnWidth, 2, { label = "No loot pressure", detail = "No queued epic loot or local wishlist conflict surfaced.", state = "expanded", routeId = "memory.council", params = currentRaidId and { raidId = currentRaidId } or nil })

        rightPanel, rightY = addDashboardPanel(parent, "Latest Raid", "Recorded clear, boss attempts, loot totals, and no-loot pressure.", columnWidth + 12, y, columnWidth, 208, summary and "selected" or "muted")
        local latestRows = {}
        if summary then
            table.insert(latestRows, {
                label = tostring(summary.instanceName or "Recorded raid"),
                detail = "Clear " .. dashboardDuration(summary.clearDuration) .. " / bosses " .. tostring(summary.bossKills or 0) .. " / tries " .. tostring(summary.attempts or 0) .. " / loot " .. tostring(summary.lootCount or 0),
                state = "selected",
                routeId = "memory.session",
                params = { sessionId = summary.id },
            })
            local noLoot = measuredProvider(self, "home.session_no_loot", {}, function()
                return self.GetRaidMemorySessionNoLootPlayers and self:GetRaidMemorySessionNoLootPlayers(lastSession, 3) or {}
            end) or {}
            if #noLoot > 0 then
                local names = {}
                for _, player in ipairs(noLoot) do
                    table.insert(names, dashboardShortName(player.displayName or player.name))
                end
                table.insert(latestRows, {
                    label = "No-loot players",
                    detail = table.concat(names, ", "),
                    state = "selected",
                    routeId = "tools.scorecard",
                    params = { sessionId = summary.id },
                })
            end
            local bossRows = measuredProvider(self, "home.session_boss_rows", {}, function()
                return self.GetRaidMemorySessionBossRows and self:GetRaidMemorySessionBossRows(lastSession) or {}
            end) or {}
            for index, boss in ipairs(bossRows) do
                if index > 2 then break end
                table.insert(latestRows, {
                    label = tostring(boss.encounterName or "Boss"),
                    detail = "kills " .. tostring(boss.kills or 0) .. " / wipes " .. tostring(boss.wipes or 0) .. " / best " .. dashboardDuration(boss.bestKillDuration),
                    state = (boss.wipes or 0) > 0 and "danger" or "expanded",
                    routeId = boss.encounterId and "boss.guide" or "memory.session",
                    params = boss.encounterId and { encounterId = boss.encounterId, section = "overview" } or { sessionId = summary.id },
                })
            end
        end
        addDashboardPanelRows(rightPanel, latestRows, rightY, columnWidth, 3, { label = "No recorded raid yet", detail = "Join a supported 10+ player raid and scan or kill bosses to populate this.", state = "muted", routeId = "memory.sessions" })
        y = y - 224

        y = addDashboardFooter(parent, y, width, {
            { label = "Raids", routeId = currentRaidId and "raid.detail" or "raids.home", params = currentRaidId and { raidId = currentRaidId } or nil, state = "expanded", detail = "Raid overview and boss guides." },
            { label = "Guild", routeId = "memory.home", state = "expanded", detail = "Guild memory dashboard." },
            { label = "History", routeId = "memory.sessions", state = "selected", detail = "Recorded raids and scorecards." },
            { label = "Loot", routeId = "memory.council", params = currentRaidId and { raidId = currentRaidId } or nil, state = "selected", detail = "Loot council, wishlist, and RNG." },
            { label = "Raid Lead", routeId = "raidLead", params = currentRaidId and { raidId = currentRaidId } or nil, state = "expanded", detail = "Live command deck." },
            { label = "More", routeId = "tools.home", state = "muted", detail = "Settings, maintenance, and advanced addon surfaces." },
        })

        frame.scrollChild:SetHeight(math.max(980, math.abs(y) + 80))
        if self.RecordProfilerRouteTiming then
            self:RecordProfilerRouteTiming("home", profileNowMs() - renderStartedAt)
        end
        return
    end

    if currentRaid then
        y = addOverviewLine(parent, "Current raid: " .. tostring(currentRaid.name), y, "GameFontHighlight")
    elseif activeEncounter then
        y = addOverviewLine(parent, "Active boss: " .. tostring(activeEncounter.name), y, "GameFontHighlight")
    else
        y = addOverviewLine(parent, "Choose a major workspace or type in Search.", y, "GameFontHighlight")
    end
    if lastSession then
        y = addOverviewLine(parent, "Last recorded raid: " .. tostring(lastSession.instanceName or "Unknown raid"), y, "GameFontHighlightSmall")
    end
    y = y - 10
    local contextRows = measuredProvider(self, "home.legacy_context_rows", {}, function()
        return self.GetContextAwareHomeRows and self:GetContextAwareHomeRows(6) or {}
    end) or {}
    y = addRouteRows(parent, y, "Recommended Now", contextRows, "Open a raid, boss, or recorded session to populate context recommendations.", 6)

    local cardWidth = math.floor((width - 20) / 3)
    addRouteCard(parent, "Live Raid", "Current raid, roster warnings, next prep, and recent loot.", 0, y, cardWidth, 92, "live.dashboard", nil, currentRaid and "selected" or "expanded")
    addRouteCard(parent, "Memory", "Roster, recorded raids, players, loot, wishlist, and reports.", cardWidth + 10, y, cardWidth, 92, "memory.home", nil, "selected")
    addRouteCard(parent, "Raid Lead", "Assignments, strategy, pre-pull, recorder, and review flow.", (cardWidth + 10) * 2, y, cardWidth, 92, "raidLead", nil, "expanded")
    y = y - 112

    addRouteCard(parent, "Raids", "Raid home, raid overviews, and boss guides.", 0, y, cardWidth, 92, currentRaidId and "raid.detail" or "raids.home", currentRaidId and { raidId = currentRaidId } or nil, "expanded")
    addRouteCard(parent, "Loot Council", "Boss loot, soft reserves, winners, and actual RNG.", cardWidth + 10, y, cardWidth, 92, "memory.council", currentRaidId and { raidId = currentRaidId } or nil, "selected")
    addRouteCard(parent, "Data Quality", "Find weakest bosses, missing data, and validation gaps.", (cardWidth + 10) * 2, y, cardWidth, 92, "tools.quality", nil, "muted")
    y = y - 122

    addRouteCard(parent, "Raid Comp", "Current roster utility, boss requirements, and coverage risk.", 0, y, cardWidth, 92, "tools.comp", activeEncounter and { encounterId = activeEncounter.id } or nil, "selected")
    addRouteCard(parent, "Raid Plan", "Tonight's raid target, boss order, and officer note.", cardWidth + 10, y, cardWidth, 92, "tools.raidplan", currentRaidId and { raidId = currentRaidId } or nil, "expanded")
    addRouteCard(parent, "Post-Raid Coach", "Hardest boss, no-loot players, and repeated mistake signals.", (cardWidth + 10) * 2, y, cardWidth, 92, "tools.postraid", nil, "danger")
    y = y - 122

    addRouteCard(parent, "Readiness", "One score for comp, assignments, consumables, warnings, timers, and guide confidence.", 0, y, cardWidth, 92, "tools.readiness", activeEncounter and { encounterId = activeEncounter.id } or nil, "selected")
    addRouteCard(parent, "Commander", "Between-pull fix list after wipes and kills.", cardWidth + 10, y, cardWidth, 92, "tools.commander", activeEncounter and { encounterId = activeEncounter.id } or nil, "danger")
    addRouteCard(parent, "Loot Decision", "Icon-first loot card with source, RNG, wants, and winners.", (cardWidth + 10) * 2, y, cardWidth, 92, "tools.lootdecision", nil, "expanded")
    y = y - 122

    addRouteCard(parent, "Command Mode", "Officer command screen for current boss, risk, timers, and loot.", 0, y, cardWidth, 92, "tools.commandmode", activeEncounter and { encounterId = activeEncounter.id } or nil, "selected")
    addRouteCard(parent, "Loot Browser", "Atlas-style boss loot icons with hoverable item cards.", cardWidth + 10, y, cardWidth, 92, "tools.lootbrowser", currentRaidId and { raidId = currentRaidId } or nil, "expanded")
    addRouteCard(parent, "Gear Audit", "Player gear score, enchants, gems, and upgrade state.", (cardWidth + 10) * 2, y, cardWidth, 92, "tools.gearaudit", nil, "selected")
    y = y - 122

    addRouteCard(parent, "Raid Checklist", "Automated pre-pull scan: readiness, roster, cache, warnings, plan, and confidence.", 0, y, cardWidth, 92, "tools.checklist", activeEncounter and { encounterId = activeEncounter.id } or nil, "selected")
    addRouteCard(parent, "Who Needs This?", "Rank wishlist owners by need, reliability, equipped state, and winner history.", cardWidth + 10, y, cardWidth, 92, "tools.whoneeds", nil, "expanded")
    addRouteCard(parent, "Roster Diff", "Current/latest roster compared to the previous recorded raid.", (cardWidth + 10) * 2, y, cardWidth, 92, "tools.rosterdiff", nil, "selected")
    y = y - 122

    addRouteCard(parent, "Player Compare", "Compare reliability, attendance, loot, tags, notes, and latest gear.", 0, y, cardWidth, 92, "tools.playercompare", nil, "expanded")
    addRouteCard(parent, "Data Confidence", "Boss, player, and item evidence badges in one inspection page.", cardWidth + 10, y, cardWidth, 92, "tools.confidence", activeEncounter and { kind = "boss", encounterId = activeEncounter.id, key = activeEncounter.id } or nil, "selected")
    addRouteCard(parent, "Presets", "Import/export repeatable plans, assignments, validation, and notes.", (cardWidth + 10) * 2, y, cardWidth, 92, "tools.presets", currentRaidId and { raidId = currentRaidId, kind = "all" } or nil, "expanded")
    y = y - 122

    addRouteCard(parent, "Ops Board", "Dense live raid board for current context, checklist, warnings, loot, and next pull.", 0, y, cardWidth, 92, "tools.opsboard", activeEncounter and { encounterId = activeEncounter.id } or nil, "selected")
    addRouteCard(parent, "Loot Session", "Current drop decision mode with wishlist, fairness, winner history, and hoverable item.", cardWidth + 10, y, cardWidth, 92, "tools.lootsession", nil, "expanded")
    addRouteCard(parent, "Weakness", "Progression pain points from wipes, boss attempts, assignments, and data QA.", (cardWidth + 10) * 2, y, cardWidth, 92, "tools.weakness", currentRaidId and { raidId = currentRaidId } or nil, "danger")
    y = y - 122

    addRouteCard(parent, "Role One-Pager", "Tank/healer/melee/ranged one-page job sheet for the selected boss.", 0, y, cardWidth, 92, "tools.rolepager", activeEncounter and { encounterId = activeEncounter.id } or nil, "selected")
    addRouteCard(parent, "Wishlist Coverage", "Which raid drops are wanted and which bosses still matter for the group.", cardWidth + 10, y, cardWidth, 92, "tools.wishlistcoverage", currentRaidId and { raidId = currentRaidId } or nil, "expanded")
    addRouteCard(parent, "Scorecard", "Post-raid clear time, boss tries, loot, no-loot players, and recap rows.", (cardWidth + 10) * 2, y, cardWidth, 92, "tools.scorecard", nil, "selected")
    y = y - 122

    addRouteCard(parent, "Standby", "Bench fairness for players available but not inside the raid.", 0, y, cardWidth, 92, "tools.standby", nil, "expanded")
    addRouteCard(parent, "Encounter QA", "Audit boss data, phase rules, loot coverage, validation, and guide gaps.", cardWidth + 10, y, cardWidth, 92, "tools.encounterqa", currentRaidId and { raidId = currentRaidId } or nil, "danger")
    addRouteCard(parent, "Notifications", "Configure toxic player, wished item, assignment, cache, recorder, and plan alerts.", (cardWidth + 10) * 2, y, cardWidth, 92, "tools.notifications", nil, "muted")
    y = y - 122

    addRouteCard(parent, "Ready Memory", "Track failed ready checks, no-response players, and repeated AFK-at-pull patterns.", 0, y, cardWidth, 92, "tools.readymemory", nil, "danger")
    addRouteCard(parent, "Buff Compliance", "Snapshot visible food, flask/elixir, scroll, and weapon-buff compliance.", cardWidth + 10, y, cardWidth, 92, "tools.buffhistory", activeEncounter and { encounterId = activeEncounter.id } or nil, "selected")
    addRouteCard(parent, "Death Chain", "Explain deaths from the recent damage chain, alert context, and pull aggregate.", (cardWidth + 10) * 2, y, cardWidth, 92, "tools.deathchain", nil, "danger")
    y = y - 122

    addRouteCard(parent, "Cooldowns", "Planned and detected raid cooldown usage by boss, player, target, and timing.", 0, y, cardWidth, 92, "tools.cooldowns", activeEncounter and { encounterId = activeEncounter.id } or nil, "selected")
    addRouteCard(parent, "Trash Route", "Raid trash route notes, kill priorities, CC reminders, and wipe-point warnings.", cardWidth + 10, y, cardWidth, 92, "tools.trashroute", currentRaidId and { raidId = currentRaidId } or nil, "expanded")
    addRouteCard(parent, "Trash Farm", "BT trash-farm sessions, SR lockouts, marks, Hearts, comp, and fair spread.", (cardWidth + 10) * 2, y, cardWidth, 92, "tools.trashfarm", nil, "selected")
    y = y - 122

    addRouteCard(parent, "Pull Discipline", "Break timer, pull gaps, time lost between bosses, and pacing history.", 0, y, cardWidth, 92, "tools.pulldiscipline", nil, "selected")
    addRouteCard(parent, "Strategy Approval", "Approve current tactics and detect drift after assignment or note changes.", cardWidth + 10, y, cardWidth, 92, "tools.strategyapproval", currentRaidId and { raidId = currentRaidId } or nil, "expanded")
    addRouteCard(parent, "Signup Forecast", "Paste signup names/classes to forecast roles, tags, and raid coverage.", (cardWidth + 10) * 2, y, cardWidth, 92, "tools.signupforecast", currentRaidId and { raidId = currentRaidId } or nil, "selected")
    y = y - 122

    addRouteCard(parent, "Improvement", "Player trend timeline for deaths, avoidable hits, attendance, loot, and rolls.", 0, y, cardWidth, 92, "tools.improvement", nil, "expanded")
    addRouteCard(parent, "Farm Status", "Mark bosses as progression, unstable, farm, or skip and compare to pull history.", cardWidth + 10, y, cardWidth, 92, "tools.farmstatus", activeEncounter and { encounterId = activeEncounter.id } or (currentRaidId and { raidId = currentRaidId } or nil), "selected")
    addRouteCard(parent, "Loot Economy", "Attendance-adjusted loot distribution, no-loot pressure, and over-reward signals.", (cardWidth + 10) * 2, y, cardWidth, 92, "tools.looteconomy", nil, "expanded")
    y = y - 122

    addRouteCard(parent, "Boss QA Checklist", "Strict per-boss checklist for spells, role text, damage, phases, loot, and validation.", 0, y, cardWidth, 92, "tools.bossqachecklist", activeEncounter and { encounterId = activeEncounter.id } or (currentRaidId and { raidId = currentRaidId } or nil), "danger")
    addRouteCard(parent, "Officer Dashboard", "Unified officer view with TODOs, warnings, readiness, data, loot, and pacing.", cardWidth + 10, y, cardWidth, 92, "tools.officerdashboard", activeEncounter and { encounterId = activeEncounter.id, raidId = activeEncounter.raidId } or (currentRaidId and { raidId = currentRaidId } or nil), "selected")
    addRouteCard(parent, "Smart TODO", "Prioritized raid-lead action list across assignments, buffs, strategy, data, and loot.", (cardWidth + 10) * 2, y, cardWidth, 92, "tools.smarttodo", activeEncounter and { encounterId = activeEncounter.id, raidId = activeEncounter.raidId } or (currentRaidId and { raidId = currentRaidId } or nil), "danger")
    y = y - 122

    addRouteCard(parent, "Confidence Gate", "Pull/hold gate for the selected boss.", 0, y, cardWidth, 92, "tools.confidencegate", activeEncounter and { encounterId = activeEncounter.id } or nil, "danger")
    addRouteCard(parent, "Raid Completeness", "Per-raid score for boss QA, loot, validation, strategy, and operations coverage.", cardWidth + 10, y, cardWidth, 92, "tools.raidcompleteness", currentRaidId and { raidId = currentRaidId } or nil, "expanded")
    addRouteCard(parent, "Raid Timeline", "Chronological recorded raid timeline with bosses, loot, pacing, and session events.", (cardWidth + 10) * 2, y, cardWidth, 92, "tools.raidtimeline", nil, "expanded")
    y = y - 122

    addRouteCard(parent, "Auto Recap", "Generated post-raid recap and next-week follow-up list.", 0, y, cardWidth, 92, "tools.autorecap", nil, "selected")
    addRouteCard(parent, "Roster Churn", "New, missing, and no-loot players compared to the previous recorded raid.", cardWidth + 10, y, cardWidth, 92, "tools.rosterchurn", nil, "selected")
    addRouteCard(parent, "Trust v2", "Explainable player trust score from tags, attendance, ready checks, deaths, rolls, and gear.", (cardWidth + 10) * 2, y, cardWidth, 92, "tools.trustv2", nil, "selected")
    y = y - 122

    addRouteCard(parent, "Wishlist Conflicts", "Contested items with wishlist owners, previous winners, and source rates.", 0, y, cardWidth, 92, "tools.wishlistconflicts", currentRaidId and { raidId = currentRaidId } or nil, "danger")
    addRouteCard(parent, "Officer Pack v2", "Export/import a full officer setup without private player risk tags.", cardWidth + 10, y, cardWidth, 92, "tools.officerpackv2", currentRaidId and { raidId = currentRaidId } or nil, "expanded")
    addRouteCard(parent, "Annotations", "Officer context notes for bosses, players, loot, raids, and decisions.", (cardWidth + 10) * 2, y, cardWidth, 92, "tools.annotations", nil, "expanded")
    y = y - 122

    addRouteCard(parent, "Navigation Hub", "Grouped UX hub for the growing toolset.", 0, y, cardWidth, 92, "tools.navhub", nil, "selected")
    addRouteCard(parent, "Route Smoke", "Open every major routed screen and report Lua errors before raid.", cardWidth + 10, y, cardWidth, 92, "tools.routesmoke", nil, "danger")
    addRouteCard(parent, "Import Preview", "Diff Officer Pack v2 strings before applying them.", (cardWidth + 10) * 2, y, cardWidth, 92, "tools.importpreview", currentRaidId and { raidId = currentRaidId } or nil, "expanded")
    y = y - 122

    addRouteCard(parent, "Data Size", "Inspect saved-variable size and prune safe noisy stores.", 0, y, cardWidth, 92, "tools.datasize", nil, "selected")
    addRouteCard(parent, "Raid Lock", "Focus navigation to the live raid-night route set.", cardWidth + 10, y, cardWidth, 92, "tools.raidlock", nil, "selected")
    addRouteCard(parent, "Gargul Link", "Attach Gargul awards to rolls and tracked loot records.", (cardWidth + 10) * 2, y, cardWidth, 92, "tools.gargulcorrelation", nil, "expanded")
    y = y - 122

    addRouteCard(parent, "Bench Rotation", "Fair sit candidates from attendance, loot, tags, and latest raid.", 0, y, cardWidth, 92, "tools.benchoptimizer", currentRaidId and { raidId = currentRaidId } or nil, "expanded")
    addRouteCard(parent, "Strategy History", "Compare pull outcomes by saved strategy snapshot.", cardWidth + 10, y, cardWidth, 92, "tools.strategyhistory", activeEncounter and { encounterId = activeEncounter.id } or nil, "selected")
    addRouteCard(parent, "Absence Streaks", "Show missed/attended streaks across recorded raids.", (cardWidth + 10) * 2, y, cardWidth, 92, "tools.absencestreaks", nil, "danger")
    y = y - 122

    addRouteCard(parent, "Evidence v2", "Rank bosses by validation, observed pull data, spell IDs, and loot coverage.", 0, y, cardWidth, 92, "tools.evidencev2", activeEncounter and { encounterId = activeEncounter.id, raidId = activeEncounter.raidId } or (currentRaidId and { raidId = currentRaidId } or nil), "danger")
    addRouteCard(parent, "Changelog", "Officer audit trail for imports, pruning, annotations, and setup changes.", cardWidth + 10, y, cardWidth, 92, "tools.changelog", nil, "expanded")
    addRouteCard(parent, "Command Favorites", "Eight slash-friendly route shortcuts for repeated raid-night pages.", (cardWidth + 10) * 2, y, cardWidth, 92, "tools.commandfavorites", nil, "selected")
    y = y - 122

    addRouteCard(parent, "Raid Autopilot", "Step-by-step live raid flow from lock-in through recap.", 0, y, cardWidth, 92, "tools.raidautopilot", currentRaidId and { raidId = currentRaidId } or nil, "selected")
    addRouteCard(parent, "Roster Health", "Warnings, absence streaks, bench pressure, and no-loot pressure.", cardWidth + 10, y, cardWidth, 92, "tools.rosterhealth", nil, "danger")
    addRouteCard(parent, "Live Callouts", "Compact boss callout board backed by timers and guide mechanics.", (cardWidth + 10) * 2, y, cardWidth, 92, "tools.calloutboard", activeEncounter and { encounterId = activeEncounter.id } or nil, "selected")
    y = y - 122

    addRouteCard(parent, "Loot Drama", "Hoverable item decision context, prior winners, and who-needs-this signals.", 0, y, cardWidth, 92, "tools.lootdrama", nil, "danger")
    addRouteCard(parent, "Gear Changes", "Latest known gear changes by player with hoverable item rows.", cardWidth + 10, y, cardWidth, 92, "tools.gearchanges", nil, "expanded")
    addRouteCard(parent, "Data Fix Queue", "One queue for route smoke, boss QA, evidence, completeness, and storage.", (cardWidth + 10) * 2, y, cardWidth, 92, "tools.datafixqueue", currentRaidId and { raidId = currentRaidId } or nil, "danger")
    y = y - 122

    addRouteCard(parent, "Strategy Versions", "Save and compare raid strategy snapshots against current setup.", 0, y, cardWidth, 92, "tools.strategyversions", currentRaidId and { raidId = currentRaidId } or nil, "expanded")
    addRouteCard(parent, "Pull Autopsy", "Latest pull deaths, avoidable hits, strategy snapshot, and replay links.", cardWidth + 10, y, cardWidth, 92, "tools.pullautopsy", activeEncounter and { encounterId = activeEncounter.id } or nil, "danger")
    addRouteCard(parent, "Timeline Replay", "Replay a recorded raid from first mob kill through loot and boss events.", (cardWidth + 10) * 2, y, cardWidth, 92, "tools.timelinereplay", nil, "expanded")
    y = y - 122

    addRouteCard(parent, "Split Planner", "Draft balanced raid splits from latest roster, loot, and tags.", 0, y, cardWidth, 92, "tools.raidplanner", currentRaidId and { raidId = currentRaidId } or nil, "selected")
    addRouteCard(parent, "Officer Recap", "Officer-facing recap writer with no-loot follow-up and export lines.", cardWidth + 10, y, cardWidth, 92, "tools.officerrecap", nil, "selected")
    addRouteCard(parent, "Loot Queue", "Capture fresh awards without opening a dialog during the raid.", (cardWidth + 10) * 2, y, cardWidth, 92, "tools.autolootdecision", nil, "expanded")
    y = y - 122

    addRouteCard(parent, "Command Queue", "Merged next-action feed across health, pull gates, loot, pace, data, and recap.", 0, y, cardWidth, 92, "tools.commandqueue", currentRaidId and { raidId = currentRaidId } or nil, "danger")
    addRouteCard(parent, "Item Adoption", "Show whether won items are actually equipped in latest known gear snapshots.", cardWidth + 10, y, cardWidth, 92, "tools.itemadoption", nil, "selected")
    addRouteCard(parent, "Timer Audit", "Compare boss-mod timer mappings against guide timing and spell coverage.", (cardWidth + 10) * 2, y, cardWidth, 92, "tools.timeraudit", activeEncounter and { encounterId = activeEncounter.id } or nil, "danger")
    y = y - 122

    addRouteCard(parent, "Pull Snapshot", "Save pull-ready setup snapshots before important attempts.", 0, y, cardWidth, 92, "tools.pullready", activeEncounter and { encounterId = activeEncounter.id } or nil, "selected")
    addRouteCard(parent, "Loot Receipt", "Record why a loot decision was made and keep an officer audit row.", cardWidth + 10, y, cardWidth, 92, "tools.lootreceipt", nil, "expanded")
    addRouteCard(parent, "Reliability Trend", "Player trend rows for attendance, loot, deaths, rolls, and tags.", (cardWidth + 10) * 2, y, cardWidth, 92, "tools.reliabilitytrend", nil, "selected")
    y = y - 122

    addRouteCard(parent, "Farm Drift", "Compare boss farm status against recent pull and wipe history.", 0, y, cardWidth, 92, "tools.farmdrift", currentRaidId and { raidId = currentRaidId } or nil, "danger")
    addRouteCard(parent, "Raid Pace", "Clear-time pace coaching from first mob through bosses and loot.", cardWidth + 10, y, cardWidth, 92, "tools.raidpace", nil, "selected")
    addRouteCard(parent, "Note Templates", "Reusable officer note templates for late, left, loot, mechanic, gear, and praise.", (cardWidth + 10) * 2, y, cardWidth, 92, "tools.notetemplates", nil, "expanded")
    y = y - 122

    addRouteCard(parent, "Session Compare", "Compare two recorded raid sessions for time, loot, attempts, and roster churn.", 0, y, cardWidth, 92, "tools.sessioncompare", nil, "expanded")
    addRouteCard(parent, "Assignment Quality", "Measure assignment memory coverage by boss and raid.", cardWidth + 10, y, cardWidth, 92, "tools.assignmentquality", activeEncounter and { encounterId = activeEncounter.id, raidId = activeEncounter.raidId } or (currentRaidId and { raidId = currentRaidId } or nil), "danger")
    addRouteCard(parent, "Raid Health", "Single officer score from roster, assignments, loot, data, pace, and readiness.", (cardWidth + 10) * 2, y, cardWidth, 92, "tools.raidhealth", currentRaidId and { raidId = currentRaidId } or nil, "selected")
    y = y - 122

    addRouteCard(parent, "Enhancement Names", "Resolve enchant and gem IDs found in latest known gear snapshots.", 0, y, cardWidth, 92, "tools.enhancements", nil, "selected")
    addRouteCard(parent, "Resolved Queue", "Mark generated officer queue items done, ignored, followed up, or reopened.", cardWidth + 10, y, cardWidth, 92, "tools.resolvedqueue", currentRaidId and { raidId = currentRaidId } or nil, "expanded")
    addRouteCard(parent, "Assign V2", "Per-phase and per-actor boss assignment planning for complex fights.", (cardWidth + 10) * 2, y, cardWidth, 92, "tools.assignv2", activeEncounter and { encounterId = activeEncounter.id } or nil, "danger")
    y = y - 122

    addRouteCard(parent, "Loot Atlas V2", "Hoverable loot grid with phase, kind, recipe, token, wanted, and RNG filters.", 0, y, cardWidth, 92, "tools.lootatlasv2", currentRaidId and { raidId = currentRaidId } or nil, "selected")
    addRouteCard(parent, "Player Filters", "View player profile signals scoped to a raid tier or instance.", cardWidth + 10, y, cardWidth, 92, "tools.playerfilters", nil, "expanded")
    addRouteCard(parent, "Review Inbox", "Post-raid inbox for loot follow-ups, no-loot players, deaths, and adoption gaps.", (cardWidth + 10) * 2, y, cardWidth, 92, "tools.reviewinbox", nil, "danger")
    y = y - 122

    addRouteCard(parent, "Decision History", "Timeline of officer changes, loot receipts, notes, and queue decisions.", 0, y, cardWidth, 92, "tools.decisionhistory", nil, "expanded")
    addRouteCard(parent, "Progression Ready", "Boss readiness score from gate, assignments, timers, QA, and pull evidence.", cardWidth + 10, y, cardWidth, 92, "tools.progressionready", activeEncounter and { encounterId = activeEncounter.id, raidId = activeEncounter.raidId } or (currentRaidId and { raidId = currentRaidId } or nil), "danger")
    addRouteCard(parent, "Data Freshness", "Check generated loot/date metadata and data-fix pressure.", (cardWidth + 10) * 2, y, cardWidth, 92, "tools.datafreshness", nil, "selected")
    y = y - 122

    addRouteCard(parent, "Role Sheet", "Class and role cheat sheet for the selected boss.", 0, y, cardWidth, 92, "tools.rolecheatsheet", activeEncounter and { encounterId = activeEncounter.id, role = self.mainRole } or nil, "selected")
    addRouteCard(parent, "Export Variants", "Compare Discord, CSV, attendance, and loot export formats.", cardWidth + 10, y, cardWidth, 92, "tools.exportvariants", nil, "expanded")
    addRouteCard(parent, "SV Guard", "SavedVariables size guard with safe pruning controls.", (cardWidth + 10) * 2, y, cardWidth, 92, "tools.svguard", nil, "selected")
    y = y - 122

    addRouteCard(parent, "Boss Data Score", "Strict score for boss spells, damage, actors, loot, assignments, validation, and models.", 0, y, cardWidth, 92, "tools.bossdatascore", activeEncounter and { encounterId = activeEncounter.id, raidId = activeEncounter.raidId } or (currentRaidId and { raidId = currentRaidId } or nil), "danger")
    addRouteCard(parent, "BiS Intel", "Wishlist intelligence connected to upgrades, adoption, conflicts, and raid sources.", cardWidth + 10, y, cardWidth, 92, "tools.bisintel", currentRaidId and { raidId = currentRaidId } or nil, "selected")
    addRouteCard(parent, "Loot Council V2", "Live epic item decision flow with hoverable item rows and need ranking.", (cardWidth + 10) * 2, y, cardWidth, 92, "tools.lootcouncilv2", nil, "selected")
    y = y - 122

    addRouteCard(parent, "Timeline V2", "Merged raid replay, pace, scorecard, boss attempts, and loot events.", 0, y, cardWidth, 92, "tools.timelinev2", nil, "expanded")
    addRouteCard(parent, "Risk Radar", "Merged player risk from tags, absences, roster warnings, and loot pressure.", cardWidth + 10, y, cardWidth, 92, "tools.riskradar", nil, "danger")
    addRouteCard(parent, "Assignment Ack", "Track accepted, declined, and pending assignment confirmations.", (cardWidth + 10) * 2, y, cardWidth, 92, "tools.assignmentack", activeEncounter and { encounterId = activeEncounter.id } or nil, "selected")
    y = y - 122

    addRouteCard(parent, "Phase Checklist", "Per-phase actor checklist plus global pre-pull and assignment ack rows.", 0, y, cardWidth, 92, "tools.phasechecklist", activeEncounter and { encounterId = activeEncounter.id } or nil, "selected")
    addRouteCard(parent, "Role Sheet V2", "Combined class/role and one-pager boss jobs for the selected role.", cardWidth + 10, y, cardWidth, 92, "tools.rolecheatsheetv2", activeEncounter and { encounterId = activeEncounter.id, role = self.mainRole } or nil, "selected")
    addRouteCard(parent, "Repair Inbox", "One inbox for confidence gaps, freshness, route smoke, and fix queue rows.", (cardWidth + 10) * 2, y, cardWidth, 92, "tools.repairinbox", currentRaidId and { raidId = currentRaidId } or nil, "danger")
    y = y - 122

    addRouteCard(parent, "Sync v3", "Share Officer Pack v2 plus acknowledgements, queue state, tags, notes, and wishlists.", 0, y, cardWidth, 92, "tools.syncv3", currentRaidId and { raidId = currentRaidId } or nil, "expanded")
    addRouteCard(parent, "Compact Mode", "Toggle minimal prompts, context dock, live timeline bar, and risk overlay together.", cardWidth + 10, y, cardWidth, 92, "tools.compactmode", nil, "selected")
    addRouteCard(parent, "Demo Harness", "Seed, clear, and smoke-test removable sandbox raid data.", (cardWidth + 10) * 2, y, cardWidth, 92, "tools.demoharness", nil, "muted")
    y = y - 122

    addRouteCard(parent, "Role Mode", "First-screen priorities for raid lead, loot master, class lead, or raider.", 0, y, cardWidth, 92, "tools.rolemode", nil, "selected")
    addRouteCard(parent, "Fix First", "One ranked list across setup, loot, players, data, and runtime issues.", cardWidth + 10, y, cardWidth, 92, "tools.fixfirst", activeEncounter and { encounterId = activeEncounter.id, raidId = activeEncounter.raidId } or (currentRaidId and { raidId = currentRaidId } or nil), "danger")
    addRouteCard(parent, "Watchdog", "Lua errors, blocked actions, route failures, item cache, and model load issues.", (cardWidth + 10) * 2, y, cardWidth, 92, "tools.watchdog", nil, "danger")
    y = y - 122

    addRouteCard(parent, "Pull Broadcast", "One-button raid chat summary for blockers, acks, risk, data, and loot.", 0, y, cardWidth, 92, "tools.pullbroadcast", activeEncounter and { encounterId = activeEncounter.id, raidId = activeEncounter.raidId } or (currentRaidId and { raidId = currentRaidId } or nil), "selected")
    addRouteCard(parent, "Voice Script", "Short pre-pull callout lines per boss, phase, and critical mechanic.", cardWidth + 10, y, cardWidth, 92, "tools.voicescript", activeEncounter and { encounterId = activeEncounter.id } or nil, "selected")
    addRouteCard(parent, "Guide Reality", "Compare guide timing and damage to observed combat-log evidence.", (cardWidth + 10) * 2, y, cardWidth, 92, "tools.guidereality", activeEncounter and { encounterId = activeEncounter.id } or nil, "danger")
    y = y - 122

    addRouteCard(parent, "Personal Coach", "Repeated personal deaths and avoidable mechanics first in the guide flow.", 0, y, cardWidth, 92, "tools.personalcoach", activeEncounter and { encounterId = activeEncounter.id } or nil, "danger")
    addRouteCard(parent, "Trade Safety", "Before/after Gargul trade context with recipient, winners, wants, and receipts.", cardWidth + 10, y, cardWidth, 92, "tools.tradesafety", nil, "danger")
    addRouteCard(parent, "Sync Privacy", "Public, Officer, and Private export scopes for safer sharing.", (cardWidth + 10) * 2, y, cardWidth, 92, "tools.syncprivacy", currentRaidId and { raidId = currentRaidId } or nil, "expanded")
    y = y - 122

    addRouteCard(parent, "Demo Tour", "Guided sandbox walkthrough for the major raid-night workflows.", 0, y, cardWidth, 92, "tools.demotour", nil, "expanded")
    addRouteCard(parent, "Loot Trade", "Open trade safety for the latest tracked item or paste an item link.", cardWidth + 10, y, cardWidth, 92, "tools.tradesafety", nil, "selected")
    addRouteCard(parent, "Reality Fixes", "Use observed pulls to decide which guide data and player habits need work.", (cardWidth + 10) * 2, y, cardWidth, 92, "tools.guidereality", activeEncounter and { encounterId = activeEncounter.id } or nil, "selected")
    y = y - 122

    addRouteCard(parent, "Full QA", "Run smoke, regression, auto-fix, profiler, sync, and storage checks from one page.", 0, y, cardWidth, 92, "tools.qadashboard", currentRaidId and { raidId = currentRaidId } or nil, "danger")
    addRouteCard(parent, "Regression", "Simulate boss coverage for phases, actors, spells, loot, models, and routes.", cardWidth + 10, y, cardWidth, 92, "tools.regression", activeEncounter and { encounterId = activeEncounter.id, raidId = activeEncounter.raidId } or (currentRaidId and { raidId = currentRaidId } or nil), "danger")
    addRouteCard(parent, "Auto-Fix", "Turn observed recorder and QA gaps into local boss data edit suggestions.", (cardWidth + 10) * 2, y, cardWidth, 92, "tools.autofix", activeEncounter and { encounterId = activeEncounter.id, raidId = activeEncounter.raidId } or (currentRaidId and { raidId = currentRaidId } or nil), "selected")
    y = y - 122

    addRouteCard(parent, "Assign Conflicts", "Missing owners, overloads, duplicate backups, and declined acknowledgements.", 0, y, cardWidth, 92, "tools.assignmentconflicts", activeEncounter and { encounterId = activeEncounter.id, raidId = activeEncounter.raidId } or (currentRaidId and { raidId = currentRaidId } or nil), "danger")
    addRouteCard(parent, "Pull Gate", "Merged pull, review, or hold verdict from assignments, buffs, inspections, and data.", cardWidth + 10, y, cardWidth, 92, "tools.pullgate", activeEncounter and { encounterId = activeEncounter.id, raidId = activeEncounter.raidId } or (currentRaidId and { raidId = currentRaidId } or nil), "danger")
    addRouteCard(parent, "Autopilot v2", "Live flow from raid lock to pull gate, loot review, and improvement pack.", (cardWidth + 10) * 2, y, cardWidth, 92, "tools.autopilotv2", currentRaidId and { raidId = currentRaidId } or nil, "selected")
    y = y - 122

    addRouteCard(parent, "Ideal vs Real", "Compare guide timing and damage with your latest recorded pull.", 0, y, cardWidth, 92, "tools.pullreality", activeEncounter and { encounterId = activeEncounter.id } or nil, "danger")
    addRouteCard(parent, "Best Kill", "Use the cleanest local kill as a practical replay target.", cardWidth + 10, y, cardWidth, 92, "tools.bestkill", activeEncounter and { encounterId = activeEncounter.id } or nil, "expanded")
    addRouteCard(parent, "Failure Owners", "Map avoidable hits and deaths back to mechanic owners.", (cardWidth + 10) * 2, y, cardWidth, 92, "tools.failureowners", activeEncounter and { encounterId = activeEncounter.id } or nil, "danger")
    y = y - 122

    addRouteCard(parent, "Buff Truth", "Boss consumables and latest visible buff snapshot in one prep panel.", 0, y, cardWidth, 92, "tools.bufftruth", activeEncounter and { encounterId = activeEncounter.id } or nil, "selected")
    addRouteCard(parent, "Lead Timeline", "Draggable raid-lead overlay for gate, next calls, owners, and voice snippets.", cardWidth + 10, y, cardWidth, 92, "tools.leadtimeline", activeEncounter and { encounterId = activeEncounter.id } or nil, "selected")
    addRouteCard(parent, "Source Audit", "Check boss data sources for spell IDs, timing, damage, icons, logs, and edits.", (cardWidth + 10) * 2, y, cardWidth, 92, "tools.sourceaudit", activeEncounter and { encounterId = activeEncounter.id, raidId = activeEncounter.raidId } or (currentRaidId and { raidId = currentRaidId } or nil), "danger")
    y = y - 122

    addRouteCard(parent, "Upgrade Preview", "Hoverable item preview against wishlist, winners, latest gear, and source RNG.", 0, y, cardWidth, 92, "tools.lootupgradepreview", nil, "selected")
    y = y - 122

    addRouteCard(parent, "Whiteboard", "Editable phase, actor, and mechanic owner board for the current boss.", 0, y, cardWidth, 92, "tools.whiteboard", activeEncounter and { encounterId = activeEncounter.id } or nil, "expanded")
    addRouteCard(parent, "Raid Night Mode", "One switch for compact UI, raid lock, roster scan, command queue, and QA guard.", cardWidth + 10, y, cardWidth, 92, "tools.raidnightmode", currentRaidId and { raidId = currentRaidId } or nil, "selected")
    addRouteCard(parent, "Profiler", "Route-open, event, watchdog, and storage pressure counters.", (cardWidth + 10) * 2, y, cardWidth, 92, "tools.profiler", nil, "selected")
    y = y - 122

    addRouteCard(parent, "Sync Diff", "Checksum and preview incoming Officer Sync packs before applying them.", 0, y, cardWidth, 92, "tools.syncdiff", nil, "expanded")
    addRouteCard(parent, "Wish Templates", "Class/spec starter wishlists built from local loot data.", cardWidth + 10, y, cardWidth, 92, "tools.wishlisttemplates", currentRaidId and { raidId = currentRaidId } or nil, "expanded")
    addRouteCard(parent, "Social Memory", "Evidence-based player memory with severity, expiry, and private tags.", (cardWidth + 10) * 2, y, cardWidth, 92, "tools.socialmemory", nil, "danger")
    y = y - 122

    addRouteCard(parent, "Loot Drama V2", "Council, social memory, receipts, and trade safety for high-risk loot.", 0, y, cardWidth, 92, "tools.lootdrama2", nil, "danger")
    y = y - 122

    addRouteCard(parent, "Capture Goals", "Missing recorder evidence for spell IDs, timing, damage, actors, and phases.", 0, y, cardWidth, 92, "tools.capturegoals", activeEncounter and { encounterId = activeEncounter.id, raidId = activeEncounter.raidId } or (currentRaidId and { raidId = currentRaidId } or nil), "danger")
    addRouteCard(parent, "Timer Calibration", "Compare observed pull evidence with guide timing coverage.", cardWidth + 10, y, cardWidth, 92, "tools.timercalibration", activeEncounter and { encounterId = activeEncounter.id, raidId = activeEncounter.raidId } or (currentRaidId and { raidId = currentRaidId } or nil), "danger")
    addRouteCard(parent, "Wipe Causes", "Classify wipe causes from deaths, avoidable hits, and assignment gaps.", (cardWidth + 10) * 2, y, cardWidth, 92, "tools.wipecauses", activeEncounter and { encounterId = activeEncounter.id, raidId = activeEncounter.raidId } or (currentRaidId and { raidId = currentRaidId } or nil), "danger")
    y = y - 122

    addRouteCard(parent, "Next 30", "Compact live raid-lead board for immediate calls and owners.", 0, y, cardWidth, 92, "tools.nextthirty", activeEncounter and { encounterId = activeEncounter.id } or nil, "selected")
    addRouteCard(parent, "Data Diff", "Review local boss edits and auto-fix suggestions before applying.", cardWidth + 10, y, cardWidth, 92, "tools.datadiffreview", activeEncounter and { encounterId = activeEncounter.id, raidId = activeEncounter.raidId } or (currentRaidId and { raidId = currentRaidId } or nil), "selected")
    addRouteCard(parent, "External Exports", "Build MRT, WeakAura source, assignment, and raid-report snippets.", (cardWidth + 10) * 2, y, cardWidth, 92, "tools.externalexports", activeEncounter and { encounterId = activeEncounter.id, raidId = activeEncounter.raidId } or (currentRaidId and { raidId = currentRaidId } or nil), "expanded")
    y = y - 122

    addRouteCard(parent, "Inspect Queue", "Queue missing or stale gear inspections from the current raid.", 0, y, cardWidth, 92, "tools.inspectqueue", currentRaidId and { raidId = currentRaidId } or nil, "danger")
    addRouteCard(parent, "Owners Matrix", "Owner and backup matrix for phases, actors, and mechanics.", cardWidth + 10, y, cardWidth, 92, "tools.ownershipmatrix", activeEncounter and { encounterId = activeEncounter.id } or nil, "danger")
    addRouteCard(parent, "Farm Automation", "Infer farm, unstable, or progression status from local evidence.", (cardWidth + 10) * 2, y, cardWidth, 92, "tools.farmautomation", currentRaidId and { raidId = currentRaidId } or nil, "selected")
    y = y - 122

    addRouteCard(parent, "Improvement Pack", "Post-raid per-player follow-ups from loot, deaths, gear, and attendance.", 0, y, cardWidth, 92, "tools.improvementpack", nil, "danger")
    addRouteCard(parent, "Lockout Planner", "Your saved instances plus local roster and attendance evidence.", cardWidth + 10, y, cardWidth, 92, "tools.lockoutplanner", currentRaidId and { raidId = currentRaidId } or nil, "selected")
    addRouteCard(parent, "First-Time Raiders", "New and low-history raiders with briefing links.", (cardWidth + 10) * 2, y, cardWidth, 92, "tools.firsttimeraiders", currentRaidId and { raidId = currentRaidId } or nil, "danger")
    y = y - 122

    addRouteCard(parent, "Perfect UX", "One hub for the high-value raid operating-system surfaces.", 0, y, cardWidth, 92, "tools.perfectux", activeEncounter and { encounterId = activeEncounter.id, raidId = activeEncounter.raidId } or (currentRaidId and { raidId = currentRaidId } or nil), "selected")
    y = y - 122

    y = addRouteRows(parent, y, "Pinned", self.GetRouteFavoriteRows and self:GetRouteFavoriteRows(5) or {}, "Pin a raid, boss, player, loot item, or tool with the Pin button.", 5)
    y = addRouteRows(parent, y, "Recent", self.GetRecentRouteRows and self:GetRecentRouteRows(5) or {}, "Open a few pages and they will appear here.", 5)

    y = addOverviewHeader(parent, "Fast Paths", y)
    local x = 0
    local buttons = {
        { "Raid Intel", "memory.intel", nil, "selected", 100 },
        { "Recorded Raids", "memory.sessions", nil, "expanded", 122 },
        { "Players", "memory.players", nil, nil, 82 },
        { "Loot", "memory.loot", nil, nil, 72 },
        { "Warnings", "memory.warnings", nil, "selected", 92 },
        { "Attendance", "memory.attendance", nil, "expanded", 104 },
        { "Palette", "tools.palette", nil, "selected", 82 },
        { "Officer", "tools.officerdashboard", activeEncounter and { encounterId = activeEncounter.id, raidId = activeEncounter.raidId } or (currentRaidId and { raidId = currentRaidId } or nil), "selected", 78 },
        { "TODO", "tools.smarttodo", activeEncounter and { encounterId = activeEncounter.id, raidId = activeEncounter.raidId } or (currentRaidId and { raidId = currentRaidId } or nil), "danger", 62 },
        { "Gate", "tools.confidencegate", activeEncounter and { encounterId = activeEncounter.id } or nil, "danger", 62 },
        { "Complete", "tools.raidcompleteness", currentRaidId and { raidId = currentRaidId } or nil, "expanded", 86 },
        { "Recap", "tools.autorecap", nil, "selected", 72 },
        { "Churn", "tools.rosterchurn", nil, "selected", 72 },
        { "Trust", "tools.trustv2", nil, "selected", 68 },
        { "Wish Clash", "tools.wishlistconflicts", currentRaidId and { raidId = currentRaidId } or nil, "danger", 96 },
        { "Pack v2", "tools.officerpackv2", currentRaidId and { raidId = currentRaidId } or nil, "expanded", 82 },
        { "Nav Hub", "tools.navhub", nil, "selected", 82 },
        { "Perfect UX", "tools.perfectux", activeEncounter and { encounterId = activeEncounter.id, raidId = activeEncounter.raidId } or (currentRaidId and { raidId = currentRaidId } or nil), "selected", 94 },
        { "Lockouts", "tools.lockoutplanner", currentRaidId and { raidId = currentRaidId } or nil, "selected", 86 },
        { "New Raiders", "tools.firsttimeraiders", currentRaidId and { raidId = currentRaidId } or nil, "danger", 104 },
        { "Smoke", "tools.routesmoke", nil, "danger", 72 },
        { "Preview", "tools.importpreview", currentRaidId and { raidId = currentRaidId } or nil, "expanded", 82 },
        { "Data Size", "tools.datasize", nil, "selected", 92 },
        { "Raid Lock", "tools.raidlock", nil, "selected", 92 },
        { "Gargul Link", "tools.gargulcorrelation", nil, "expanded", 106 },
        { "Bench", "tools.benchoptimizer", currentRaidId and { raidId = currentRaidId } or nil, "expanded", 72 },
        { "Strat Hist", "tools.strategyhistory", activeEncounter and { encounterId = activeEncounter.id } or nil, "selected", 92 },
        { "Absences", "tools.absencestreaks", nil, "danger", 88 },
        { "Wish Age", "tools.wishlistaging", nil, "selected", 90 },
        { "Evidence", "tools.evidencev2", activeEncounter and { encounterId = activeEncounter.id, raidId = activeEncounter.raidId } or (currentRaidId and { raidId = currentRaidId } or nil), "danger", 86 },
        { "Changes", "tools.changelog", nil, "expanded", 86 },
        { "Cmd Fav", "tools.commandfavorites", nil, "selected", 82 },
        { "Autopilot", "tools.raidautopilot", currentRaidId and { raidId = currentRaidId } or nil, "selected", 94 },
        { "Roster HP", "tools.rosterhealth", nil, "danger", 96 },
        { "Callouts", "tools.calloutboard", activeEncounter and { encounterId = activeEncounter.id } or nil, "selected", 86 },
        { "Loot Guard", "tools.lootdrama", nil, "danger", 96 },
        { "Gear Chg", "tools.gearchanges", nil, "expanded", 88 },
        { "Fix Queue", "tools.datafixqueue", currentRaidId and { raidId = currentRaidId } or nil, "danger", 92 },
        { "Versions", "tools.strategyversions", currentRaidId and { raidId = currentRaidId } or nil, "expanded", 86 },
        { "Autopsy", "tools.pullautopsy", activeEncounter and { encounterId = activeEncounter.id } or nil, "danger", 82 },
        { "Replay", "tools.timelinereplay", nil, "expanded", 78 },
        { "Splits", "tools.raidplanner", currentRaidId and { raidId = currentRaidId } or nil, "selected", 72 },
        { "Officer Recap", "tools.officerrecap", nil, "selected", 112 },
        { "Loot Queue", "tools.autolootdecision", nil, "expanded", 92 },
        { "Cmd Queue", "tools.commandqueue", currentRaidId and { raidId = currentRaidId } or nil, "danger", 92 },
        { "Adoption", "tools.itemadoption", nil, "selected", 86 },
        { "Timer Audit", "tools.timeraudit", activeEncounter and { encounterId = activeEncounter.id } or nil, "danger", 98 },
        { "Pull Snap", "tools.pullready", activeEncounter and { encounterId = activeEncounter.id } or nil, "selected", 90 },
        { "Receipt", "tools.lootreceipt", nil, "expanded", 82 },
        { "Trend", "tools.reliabilitytrend", nil, "selected", 72 },
        { "Farm Drift", "tools.farmdrift", currentRaidId and { raidId = currentRaidId } or nil, "danger", 94 },
        { "Raid Pace", "tools.raidpace", nil, "selected", 88 },
        { "Templates", "tools.notetemplates", nil, "expanded", 92 },
        { "Compare", "tools.sessioncompare", nil, "expanded", 84 },
        { "Assign QA", "tools.assignmentquality", activeEncounter and { encounterId = activeEncounter.id, raidId = activeEncounter.raidId } or (currentRaidId and { raidId = currentRaidId } or nil), "danger", 90 },
        { "Raid HP", "tools.raidhealth", currentRaidId and { raidId = currentRaidId } or nil, "selected", 82 },
        { "Enhance", "tools.enhancements", nil, "selected", 84 },
        { "Resolved", "tools.resolvedqueue", currentRaidId and { raidId = currentRaidId } or nil, "expanded", 88 },
        { "Assign V2", "tools.assignv2", activeEncounter and { encounterId = activeEncounter.id } or nil, "danger", 88 },
        { "Atlas V2", "tools.lootatlasv2", currentRaidId and { raidId = currentRaidId } or nil, "selected", 84 },
        { "P Filters", "tools.playerfilters", nil, "expanded", 84 },
        { "Inbox", "tools.reviewinbox", nil, "danger", 72 },
        { "Decisions", "tools.decisionhistory", nil, "expanded", 92 },
        { "Prog Ready", "tools.progressionready", activeEncounter and { encounterId = activeEncounter.id, raidId = activeEncounter.raidId } or (currentRaidId and { raidId = currentRaidId } or nil), "danger", 96 },
        { "Freshness", "tools.datafreshness", nil, "selected", 92 },
        { "Role Sheet", "tools.rolecheatsheet", activeEncounter and { encounterId = activeEncounter.id, role = self.mainRole } or nil, "selected", 94 },
        { "Exports", "tools.exportvariants", nil, "expanded", 80 },
        { "SV Guard", "tools.svguard", nil, "selected", 86 },
        { "Data Score", "tools.bossdatascore", activeEncounter and { encounterId = activeEncounter.id, raidId = activeEncounter.raidId } or (currentRaidId and { raidId = currentRaidId } or nil), "danger", 96 },
        { "BiS Intel", "tools.bisintel", currentRaidId and { raidId = currentRaidId } or nil, "selected", 84 },
        { "LC V2", "tools.lootcouncilv2", nil, "selected", 66 },
        { "TL V2", "tools.timelinev2", nil, "expanded", 66 },
        { "Radar", "tools.riskradar", nil, "danger", 72 },
        { "Ack", "tools.assignmentack", activeEncounter and { encounterId = activeEncounter.id } or nil, "selected", 58 },
        { "Phase", "tools.phasechecklist", activeEncounter and { encounterId = activeEncounter.id } or nil, "selected", 70 },
        { "Role V2", "tools.rolecheatsheetv2", activeEncounter and { encounterId = activeEncounter.id, role = self.mainRole } or nil, "selected", 78 },
        { "Repair", "tools.repairinbox", currentRaidId and { raidId = currentRaidId } or nil, "danger", 76 },
        { "Sync V3", "tools.syncv3", currentRaidId and { raidId = currentRaidId } or nil, "expanded", 80 },
        { "Compact", "tools.compactmode", nil, "selected", 84 },
        { "Demo", "tools.demoharness", nil, "muted", 66 },
        { "Role Mode", "tools.rolemode", nil, "selected", 92 },
        { "Fix First", "tools.fixfirst", activeEncounter and { encounterId = activeEncounter.id, raidId = activeEncounter.raidId } or (currentRaidId and { raidId = currentRaidId } or nil), "danger", 84 },
        { "Pull Cast", "tools.pullbroadcast", activeEncounter and { encounterId = activeEncounter.id, raidId = activeEncounter.raidId } or nil, "selected", 86 },
        { "Reality", "tools.guidereality", activeEncounter and { encounterId = activeEncounter.id } or nil, "danger", 78 },
        { "Privacy", "tools.syncprivacy", currentRaidId and { raidId = currentRaidId } or nil, "expanded", 78 },
        { "Watchdog", "tools.watchdog", nil, "danger", 88 },
        { "Coach", "tools.personalcoach", activeEncounter and { encounterId = activeEncounter.id } or nil, "danger", 70 },
        { "Trade Safe", "tools.tradesafety", nil, "danger", 90 },
        { "Voice", "tools.voicescript", activeEncounter and { encounterId = activeEncounter.id } or nil, "selected", 68 },
        { "Tour", "tools.demotour", nil, "expanded", 62 },
        { "Full QA", "tools.qadashboard", currentRaidId and { raidId = currentRaidId } or nil, "danger", 78 },
        { "Regress", "tools.regression", activeEncounter and { encounterId = activeEncounter.id, raidId = activeEncounter.raidId } or (currentRaidId and { raidId = currentRaidId } or nil), "danger", 78 },
        { "Auto-Fix", "tools.autofix", activeEncounter and { encounterId = activeEncounter.id, raidId = activeEncounter.raidId } or (currentRaidId and { raidId = currentRaidId } or nil), "selected", 86 },
        { "Board", "tools.whiteboard", activeEncounter and { encounterId = activeEncounter.id } or nil, "expanded", 70 },
        { "Night", "tools.raidnightmode", currentRaidId and { raidId = currentRaidId } or nil, "selected", 66 },
        { "Sync Diff", "tools.syncdiff", nil, "expanded", 88 },
        { "Wish Tpl", "tools.wishlisttemplates", currentRaidId and { raidId = currentRaidId } or nil, "expanded", 86 },
        { "Drama V2", "tools.lootdrama2", nil, "danger", 88 },
        { "Profiler", "tools.profiler", nil, "selected", 84 },
        { "Social", "tools.socialmemory", nil, "danger", 74 },
        { "Capture", "tools.capturegoals", activeEncounter and { encounterId = activeEncounter.id, raidId = activeEncounter.raidId } or (currentRaidId and { raidId = currentRaidId } or nil), "danger", 80 },
        { "Calibrate", "tools.timercalibration", activeEncounter and { encounterId = activeEncounter.id, raidId = activeEncounter.raidId } or (currentRaidId and { raidId = currentRaidId } or nil), "danger", 88 },
        { "Wipe Why", "tools.wipecauses", activeEncounter and { encounterId = activeEncounter.id, raidId = activeEncounter.raidId } or (currentRaidId and { raidId = currentRaidId } or nil), "danger", 86 },
        { "Next 30", "tools.nextthirty", activeEncounter and { encounterId = activeEncounter.id } or nil, "selected", 78 },
        { "Pull Gate", "tools.pullgate", activeEncounter and { encounterId = activeEncounter.id, raidId = activeEncounter.raidId } or (currentRaidId and { raidId = currentRaidId } or nil), "danger", 86 },
        { "Auto v2", "tools.autopilotv2", currentRaidId and { raidId = currentRaidId } or nil, "selected", 76 },
        { "Conflicts", "tools.assignmentconflicts", activeEncounter and { encounterId = activeEncounter.id, raidId = activeEncounter.raidId } or (currentRaidId and { raidId = currentRaidId } or nil), "danger", 86 },
        { "Best Kill", "tools.bestkill", activeEncounter and { encounterId = activeEncounter.id } or nil, "expanded", 82 },
        { "Real Pull", "tools.pullreality", activeEncounter and { encounterId = activeEncounter.id } or nil, "danger", 82 },
        { "Buff Truth", "tools.bufftruth", activeEncounter and { encounterId = activeEncounter.id } or nil, "selected", 86 },
        { "Lead TL", "tools.leadtimeline", activeEncounter and { encounterId = activeEncounter.id } or nil, "selected", 76 },
        { "Fail Own", "tools.failureowners", activeEncounter and { encounterId = activeEncounter.id } or nil, "danger", 82 },
        { "Source", "tools.sourceaudit", activeEncounter and { encounterId = activeEncounter.id, raidId = activeEncounter.raidId } or (currentRaidId and { raidId = currentRaidId } or nil), "danger", 72 },
        { "Upgrade", "tools.lootupgradepreview", nil, "selected", 78 },
        { "Data Diff", "tools.datadiffreview", activeEncounter and { encounterId = activeEncounter.id, raidId = activeEncounter.raidId } or (currentRaidId and { raidId = currentRaidId } or nil), "selected", 86 },
        { "MRT/WA", "tools.externalexports", activeEncounter and { encounterId = activeEncounter.id, raidId = activeEncounter.raidId } or (currentRaidId and { raidId = currentRaidId } or nil), "expanded", 78 },
        { "Inspect Q", "tools.inspectqueue", currentRaidId and { raidId = currentRaidId } or nil, "danger", 86 },
        { "Owners", "tools.ownershipmatrix", activeEncounter and { encounterId = activeEncounter.id } or nil, "danger", 76 },
        { "Farm Auto", "tools.farmautomation", currentRaidId and { raidId = currentRaidId } or nil, "selected", 88 },
        { "Improve Pack", "tools.improvementpack", nil, "danger", 104 },
        { "Autofill", "tools.autofill", activeEncounter and { encounterId = activeEncounter.id } or nil, "expanded", 88 },
        { "Practice", "tools.practice", activeEncounter and { encounterId = activeEncounter.id } or nil, "selected", 86 },
        { "Heatmap", "tools.heatmap", nil, "danger", 88 },
        { "Loot Priority", "tools.lootpriority", nil, "selected", 112 },
        { "Loot Browser", "tools.lootbrowser", currentRaidId and { raidId = currentRaidId } or nil, "expanded", 112 },
        { "Gear Audit", "tools.gearaudit", nil, "selected", 100 },
        { "Upgrades", "tools.upgrades", nil, "selected", 90 },
        { "Core", "tools.coreraiders", nil, "expanded", 64 },
        { "Boss Progress", "tools.bossprogress", currentRaidId and { raidId = currentRaidId } or nil, "selected", 118 },
        { "Assign Diff", "tools.assignmentdiff", activeEncounter and { encounterId = activeEncounter.id } or nil, "danger", 98 },
        { "Prep", "tools.personalprep", nil, "expanded", 72 },
        { "Data Editor", "tools.dataeditor", activeEncounter and { encounterId = activeEncounter.id } or nil, "muted", 104 },
        { "Announce", "tools.announcer", activeEncounter and { encounterId = activeEncounter.id } or nil, "expanded", 92 },
        { "Risk", "tools.risk", nil, "danger", 68 },
        { "Mastery", "tools.mastery", activeEncounter and { encounterId = activeEncounter.id } or nil, "selected", 84 },
        { "Notes", "tools.officernotes", activeEncounter and { encounterId = activeEncounter.id, kind = "encounter", key = activeEncounter.id } or nil, "expanded", 72 },
        { "Checklist", "tools.checklist", activeEncounter and { encounterId = activeEncounter.id } or nil, "selected", 92 },
        { "Who Needs", "tools.whoneeds", nil, "expanded", 102 },
        { "Roster Diff", "tools.rosterdiff", nil, "selected", 104 },
        { "Compare", "tools.playercompare", nil, "expanded", 86 },
        { "Confidence", "tools.confidence", activeEncounter and { kind = "boss", encounterId = activeEncounter.id, key = activeEncounter.id } or nil, "selected", 104 },
        { "Presets", "tools.presets", currentRaidId and { raidId = currentRaidId, kind = "all" } or nil, "expanded", 82 },
        { "Ops", "tools.opsboard", activeEncounter and { encounterId = activeEncounter.id } or nil, "selected", 62 },
        { "Loot Session", "tools.lootsession", nil, "expanded", 116 },
        { "Standby", "tools.standby", nil, "expanded", 82 },
        { "Weakness", "tools.weakness", currentRaidId and { raidId = currentRaidId } or nil, "danger", 90 },
        { "Role Page", "tools.rolepager", activeEncounter and { encounterId = activeEncounter.id } or nil, "selected", 96 },
        { "Auto Scan", "tools.autoscan", nil, "expanded", 94 },
        { "Wish Coverage", "tools.wishlistcoverage", currentRaidId and { raidId = currentRaidId } or nil, "expanded", 124 },
        { "Notes Everywhere", "tools.notesurface", nil, "expanded", 138 },
        { "QA Mode", "tools.encounterqa", currentRaidId and { raidId = currentRaidId } or nil, "danger", 88 },
        { "Scorecard", "tools.scorecard", nil, "selected", 94 },
        { "Notify", "tools.notifications", nil, "muted", 74 },
        { "Ready", "tools.readymemory", nil, "danger", 72 },
        { "Buffs", "tools.buffhistory", activeEncounter and { encounterId = activeEncounter.id } or nil, "selected", 72 },
        { "Deaths", "tools.deathchain", nil, "danger", 76 },
        { "CDs", "tools.cooldowns", activeEncounter and { encounterId = activeEncounter.id } or nil, "selected", 56 },
        { "Trash", "tools.trashroute", currentRaidId and { raidId = currentRaidId } or nil, "expanded", 72 },
        { "Pacing", "tools.pulldiscipline", nil, "selected", 76 },
        { "Approve", "tools.strategyapproval", currentRaidId and { raidId = currentRaidId } or nil, "expanded", 86 },
        { "Signup", "tools.signupforecast", currentRaidId and { raidId = currentRaidId } or nil, "selected", 78 },
        { "Improve", "tools.improvement", nil, "expanded", 86 },
        { "Farm", "tools.farmstatus", activeEncounter and { encounterId = activeEncounter.id } or (currentRaidId and { raidId = currentRaidId } or nil), "selected", 68 },
        { "Economy", "tools.looteconomy", nil, "expanded", 88 },
        { "Boss QA", "tools.bossqachecklist", activeEncounter and { encounterId = activeEncounter.id } or (currentRaidId and { raidId = currentRaidId } or nil), "danger", 82 },
        { "Report", "tools.postreport", nil, "expanded", 74 },
        { "Sync", "tools.syncpack", currentRaidId and { raidId = currentRaidId } or nil, "expanded", 64 },
        { "Settings", "tools.settings", nil, "muted", 82 },
        { "Health", "tools.health", nil, "muted", 72 },
    }
    for _, item in ipairs(buttons) do
        local button = UI.Track(parent, UI.CreateButton(nil, parent, item[1], item[5], 24))
        if x > 0 and x + item[5] > width then
            x = 0
            y = y - 30
        end
        button:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
        UI.SetButtonAccent(button, item[4])
        button:SetScript("OnClick", function()
            Addon:NavigateToRoute(item[2], item[3])
        end)
        x = x + item[5] + 8
    end
    y = y - 46

    y = addOverviewHeader(parent, "Search Examples", y)
    for _, line in ipairs({
        "Type kael, vashj, black temple, Playername, 28830, wishlist, whoneeds, or reports in the Search box.",
        "Back restores your previous scroll position for player, raid, and boss pages.",
    }) do
        y = addOverviewLine(parent, line, y, "GameFontHighlightSmall")
    end

    frame.scrollChild:SetHeight(math.max(900, math.abs(y) + 80))
    if self.RecordProfilerRouteTiming then
        self:RecordProfilerRouteTiming("home", profileNowMs() - renderStartedAt)
    end
end

function Addon:ShowToolsHubInFrame(options)
    local renderStartedAt = profileNowMs()
    options = options or {}
    local frame, parent, y = self:BeginMainTab("tools", "More", 900, self:MainRouteOptions("tools.home", options))
    local width = parent._trcContentWidth or 836
    local cardWidth = math.floor((width - 20) / 3)
    local currentRaidId = self.GetCurrentRaidId and self:GetCurrentRaidId() or nil
    local activeEncounter = self.GetActiveEncounter and self:GetActiveEncounter() or nil
    if self:GetSetting("simpleNavigation") ~= false then
        if not activeEncounter and self.FindEncounterByUnit then
            activeEncounter = self:FindEncounterByUnit("target")
        end
        if not currentRaidId and activeEncounter then
            currentRaidId = activeEncounter.raidId
        end
        local function measured(providerId, fallback, callback)
            if self.MeasureProvider then
                local value = self:MeasureProvider(providerId, callback)
                if value == nil then
                    return fallback
                end
                return value
            end
            local value = callback()
            return value or fallback
        end

        local currentRaid = currentRaidId and self.raids and self.raids[currentRaidId] or nil
        local lastSession = measured("tools.home.last_session", nil, function()
            return self.GetLastRaidMemorySession and self:GetLastRaidMemorySession() or nil
        end)
        local summary = lastSession and measured("tools.home.session_summary", nil, function()
            return self.GetRaidMemorySessionSummary and self:GetRaidMemorySessionSummary(lastSession) or nil
        end) or nil
        local currentRoster = measured("tools.home.roster", {}, function()
            return self.GetCurrentRaidMemoryRoster and self:GetCurrentRaidMemoryRoster() or {}
        end) or {}
        local warningRows = measured("tools.home.warnings", {}, function()
            return self.GetCurrentRaidWarningRows and self:GetCurrentRaidWarningRows(4) or {}
        end) or {}
        local pendingLoot = measured("tools.home.pending_loot_summary", { count = 0 }, function()
            return self.GetPendingLootDecisionSummary and self:GetPendingLootDecisionSummary() or { count = 0 }
        end) or { count = 0 }
        local pendingLootRows = measured("tools.home.pending_loot_rows", {}, function()
            return self.GetPendingLootDecisionRows and self:GetPendingLootDecisionRows(5) or {}
        end) or {}
        local favoriteRows = measured("tools.home.favorites", {}, function()
            return self.GetRouteFavoriteRows and self:GetRouteFavoriteRows(4) or {}
        end) or {}
        local recentRows = measured("tools.home.recent", {}, function()
            return self.GetRecentRouteRows and self:GetRecentRouteRows(4) or {}
        end) or {}
        local recorderOn = self.IsLiveRecorderEnabled and self:IsLiveRecorderEnabled()
        local attentionRows = {}
        if (pendingLoot.count or 0) > 0 then
            table.insert(attentionRows, {
                label = "Loot queue",
                detail = tostring(pendingLoot.count or 0) .. " pending epic award(s) need review after the pull.",
                state = "selected",
                routeId = "tools.autolootdecision",
            })
        end
        for index, row in ipairs(warningRows) do
            if index > 2 then
                break
            end
            table.insert(attentionRows, {
                label = tostring(row.displayName or row.playerName or row.label or "Roster warning"),
                detail = tostring(row.note or row.detail or "Tagged player in the current raid context."),
                state = row.state or "danger",
                routeId = row.routeId or "memory.warnings",
                params = row.params,
            })
        end
        if activeEncounter then
            table.insert(attentionRows, {
                label = "Boss context",
                detail = "Deep setup, timer, data, and assignment checks are scoped to " .. tostring(activeEncounter.name) .. ".",
                state = "expanded",
                routeId = "tools.fixfirst",
                params = { encounterId = activeEncounter.id, raidId = activeEncounter.raidId },
            })
        end
        local reviewCount = summary and 1 or 0
        local dataCount = activeEncounter and 1 or 0
        local actionCount = #attentionRows
        local primaryRoute = "tools.palette"
        local primaryParams = nil
        local primaryLabel = "Search"
        local heroTitle = activeEncounter and activeEncounter.name or (currentRaid and currentRaid.name or "Advanced Tools")
        local heroDetail = activeEncounter and ("Advanced tools are scoped to " .. tostring(activeEncounter.name) .. " in " .. tostring(currentRaid and currentRaid.name or activeEncounter.raidName or "raid") .. ".")
            or (currentRaid and "Detected raid context. Day-to-day work lives in Today, Raids, and Guild; advanced setup lives here."
            or "Settings, diagnostics, data repair, imports, exports, and deep tools live here. Use Search for anything specific.")
        local heroState = activeEncounter and "selected" or (currentRaid and "expanded" or "muted")

        local hero = UI.Track(parent, UI.CreateCard(nil, parent, width, 146, nil, heroState))
        hero:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
        dashboardClickable(hero, primaryRoute, primaryParams, heroTitle, heroDetail)

        local heroImage = hero:CreateTexture(nil, "ARTWORK")
        heroImage:SetPoint("TOPLEFT", hero, "TOPLEFT", 5, -5)
        heroImage:SetPoint("BOTTOMRIGHT", hero, "BOTTOMRIGHT", -5, 5)
        heroImage:SetTexture((currentRaid and (currentRaid.homeImage or currentRaid.texture)) or Addon.logoTexture or "Interface\\Icons\\INV_Misc_Map_01")
        heroImage:SetTexCoord(0.02, 0.98, 0.02, 0.98)
        heroImage:SetAlpha(currentRaid and 0.26 or 0.16)

        local shade = hero:CreateTexture(nil, "OVERLAY")
        shade:SetTexture("Interface\\Buttons\\WHITE8X8")
        shade:SetAllPoints(hero)
        shade:SetVertexColor(0, 0, 0, 0.44)

        local eyebrow = UI.CreateText(hero, "More", "GameFontDisableSmall", 240, "LEFT")
        eyebrow:SetPoint("TOPLEFT", hero, "TOPLEFT", 18, -14)
        eyebrow:SetTextColor(UI.Theme.arcane.r, UI.Theme.arcane.g, UI.Theme.arcane.b, 1)

        local heroName = UI.CreateText(hero, heroTitle, "GameFontNormalHuge", width - 300, "LEFT")
        heroName:SetPoint("TOPLEFT", eyebrow, "BOTTOMLEFT", 0, -6)
        heroName:SetTextColor(UI.Theme.gold.r, UI.Theme.gold.g, UI.Theme.gold.b, 1)

        local heroLine = UI.CreateText(hero, heroDetail, "GameFontHighlight", width - 320, "LEFT")
        heroLine:SetPoint("TOPLEFT", heroName, "BOTTOMLEFT", 0, -8)
        heroLine:SetTextColor(UI.Theme.text.r, UI.Theme.text.g, UI.Theme.text.b, 1)

        local raidBadge = UI.Track(hero, UI.CreateBadge(hero, currentRaid and dashboardTrim(currentRaid.shortName or currentRaid.name, 16) or "No raid", 118, currentRaid and "expanded" or "muted"))
        raidBadge:SetPoint("TOPRIGHT", hero, "TOPRIGHT", -16, -14)
        UI.AddTooltip(raidBadge, "Current Raid", currentRaid and currentRaid.name or "No supported raid detected.")
        local bossBadge = UI.Track(hero, UI.CreateBadge(hero, activeEncounter and dashboardTrim(activeEncounter.name, 16) or "No boss", 118, activeEncounter and "selected" or "muted"))
        bossBadge:SetPoint("TOPRIGHT", raidBadge, "BOTTOMRIGHT", 0, -7)
        UI.AddTooltip(bossBadge, "Boss Context", activeEncounter and activeEncounter.name or "Target or select a boss to scope boss tools.")
        local recorderBadge = UI.Track(hero, UI.CreateBadge(hero, recorderOn and "Recorder ON" or "Recorder OFF", 118, recorderOn and "expanded" or "muted"))
        recorderBadge:SetPoint("TOPRIGHT", bossBadge, "BOTTOMRIGHT", 0, -7)
        UI.AddTooltip(recorderBadge, "Live Recorder", recorderOn and "Combat evidence capture is enabled." or "Enable the recorder for richer review, timer, and source evidence.")

        local today = UI.Track(hero, UI.CreateButton(nil, hero, "Today", 82, 28))
        today:SetPoint("BOTTOMLEFT", hero, "BOTTOMLEFT", 18, 15)
        UI.SetButtonAccent(today, "selected")
        today:SetScript("OnClick", function()
            Addon:NavigateToRoute("home")
        end)
        local primary = UI.Track(hero, UI.CreateButton(nil, hero, primaryLabel, 118, 28))
        primary:SetPoint("LEFT", today, "RIGHT", 10, 0)
        UI.SetButtonAccent(primary, heroState)
        primary:SetScript("OnClick", function()
            Addon:NavigateToRoute(primaryRoute, primaryParams)
        end)
        local hub = UI.Track(hero, UI.CreateButton(nil, hero, "Settings", 92, 28))
        hub:SetPoint("LEFT", primary, "RIGHT", 10, 0)
        UI.SetButtonAccent(hub, "expanded")
        hub:SetScript("OnClick", function()
            Addon:NavigateToRoute("tools.settings")
        end)
        y = y - 162

        local metricWidth = math.floor((width - 40) / 5)
        addDashboardMetric(parent, "Actions", tostring(actionCount), actionCount > 0 and "Fast live signals visible on this page." or "Open Fix First for full deep checks.", 0, y, metricWidth, actionCount > 1 and "danger" or "expanded", "tools.fixfirst", currentRaidId and { raidId = currentRaidId } or nil)
        addDashboardMetric(parent, "Loot", tostring(pendingLoot.count or 0), (pendingLoot.count or 0) > 0 and tostring(pendingLoot.latestLabel or "Pending epic award") or "No pending epic review.", metricWidth + 10, y, metricWidth, (pendingLoot.count or 0) > 0 and "selected" or "expanded", "tools.lootdesk", currentRaidId and { raidId = currentRaidId } or nil)
        addDashboardMetric(parent, "Guild", tostring(#currentRoster), #currentRoster >= 10 and "Raid-size roster visible." or "Need 10+ raiders for recorded raid memory.", (metricWidth + 10) * 2, y, metricWidth, #warningRows > 0 and "danger" or (#currentRoster >= 10 and "expanded" or "muted"), "memory.players", nil)
        addDashboardMetric(parent, "Review", tostring(reviewCount), summary and "Latest raid available. Open Review Hub for full follow-ups." or "Record a raid to populate review.", (metricWidth + 10) * 3, y, metricWidth, summary and "selected" or "muted", "tools.reviewhub", summary and { sessionId = summary.id } or nil)
        addDashboardMetric(parent, "Data", tostring(dataCount), activeEncounter and "Boss-scoped checks available on Data QA." or "Open Data QA only when you want deep checks.", (metricWidth + 10) * 4, y, metricWidth, activeEncounter and "selected" or "expanded", "tools.dataqahub", currentRaidId and { raidId = currentRaidId } or nil)
        y = y - 92

        local actionWidth = math.floor((width - 30) / 4)
        addDashboardAction(parent, "Settings", "Navigation, alerts, recorder, overlays, buttons, and accessibility.", 0, y, actionWidth, 84, "tools.settings", nil, "expanded", "Interface\\Icons\\Trade_Engineering")
        addDashboardAction(parent, "Raid Lead", "Command console for live flow, assignments, prep, and review.", actionWidth + 10, y, actionWidth, 84, "raidLead", currentRaidId and { raidId = currentRaidId } or nil, "selected", "Interface\\Icons\\Ability_Warrior_RallyingCry")
        addDashboardAction(parent, "Loot Workspace", "Loot council, atlas, wishlist pressure, receipts, and trade safety.", (actionWidth + 10) * 2, y, actionWidth, 84, "tools.lootdesk", currentRaidId and { raidId = currentRaidId } or nil, (pendingLoot.count or 0) > 0 and "selected" or "expanded", "Interface\\Icons\\INV_Box_01")
        addDashboardAction(parent, "Maintenance", "Repair inbox, route smoke, boss score, source audit, and freshness.", (actionWidth + 10) * 3, y, actionWidth, 84, "tools.dataqahub", currentRaidId and { raidId = currentRaidId } or nil, "danger", "Interface\\Icons\\INV_Misc_EngGizmos_19")
        y = y - 102

        local columnWidth = math.floor((width - 12) / 2)
        local leftPanel, leftY = addDashboardPanel(parent, "Need Attention", "Fast live signals only. Deep checks open from Fix First.", 0, y, columnWidth, 236, #attentionRows > 0 and "danger" or "expanded")
        addDashboardPanelRows(leftPanel, attentionRows, leftY, columnWidth, 4, { label = "No urgent tool signal", detail = "Use Today for normal raid flow, or open Fix First for deep checks.", state = "expanded", routeId = "tools.fixfirst", params = currentRaidId and { raidId = currentRaidId } or nil })

        local rightPanel, rightY = addDashboardPanel(parent, "Where Things Live", "The simplified map of the product. Advanced pages stay searchable here.", columnWidth + 12, y, columnWidth, 236, "selected")
        addDashboardPanelRows(rightPanel, {
            { label = "Today", detail = "Live context, alerts, next actions, and current raid-night work.", state = "selected", routeId = "home" },
            { label = "Raids", detail = "Raid atlas, boss guide, role jobs, phases, and loot sources.", state = "expanded", routeId = currentRaidId and "raid.detail" or "raids.home", params = currentRaidId and { raidId = currentRaidId } or nil },
            { label = "Guild", detail = "Recorded raids, players, loot history, warnings, and reports.", state = "expanded", routeId = "memory.home" },
            { label = "Advanced", detail = "Diagnostics, repair, sync, imports, exports, and route launcher.", state = "muted", routeId = "tools.navhub", params = { section = "all" } },
        }, rightY, columnWidth, 4)
        y = y - 252

        leftPanel, leftY = addDashboardPanel(parent, "Loot Desk", "Queued epic awards, hoverable icons, wishlist conflicts, and council follow-ups.", 0, y, columnWidth, 220, (pendingLoot.count or 0) > 0 and "selected" or "expanded")
        leftY = addDashboardLootIcons(leftPanel, pendingLootRows, leftY + 6, columnWidth, 5)
        addDashboardPanelRows(leftPanel, pendingLootRows, leftY, columnWidth, 2, { label = "No queued epic loot", detail = "Epic drops are logged into the queue without opening combat dialogs.", state = "expanded", routeId = "tools.lootdesk", params = currentRaidId and { raidId = currentRaidId } or nil })

        rightPanel, rightY = addDashboardPanel(parent, "Quality And Review", "Entry points only; heavy scans run on their dedicated pages.", columnWidth + 12, y, columnWidth, 220, "selected")
        local qualityRows = {
            {
                label = "Review Hub",
                detail = summary and "Open latest raid follow-ups, loot, no-loot players, and recap rows." or "Record a raid to populate post-raid review.",
                state = summary and "selected" or "muted",
                routeId = "tools.reviewhub",
                params = summary and { sessionId = summary.id } or nil,
            },
            {
                label = "Data QA",
                detail = activeEncounter and ("Run boss data checks for " .. tostring(activeEncounter.name) .. ".") or "Run source, freshness, route, and repair checks when needed.",
                state = activeEncounter and "selected" or "expanded",
                routeId = "tools.dataqahub",
                params = currentRaidId and { raidId = currentRaidId } or nil,
            },
            {
                label = "Profiler",
                detail = "See slow route and provider timings after opening heavy pages.",
                state = "expanded",
                routeId = "tools.profiler",
            },
        }
        addDashboardPanelRows(rightPanel, qualityRows, rightY, columnWidth, 3, { label = "No quality pressure", detail = "Data and post-raid review rows are quiet.", state = "expanded", routeId = "tools.dataqahub", params = currentRaidId and { raidId = currentRaidId } or nil })
        y = y - 236

        leftPanel, leftY = addDashboardPanel(parent, "Pinned And Recent", "Fast return paths for repeated officer pages.", 0, y, columnWidth, 190, #favoriteRows > 0 and "selected" or "muted")
        local quickRows = {}
        for _, row in ipairs(favoriteRows) do
            table.insert(quickRows, row)
        end
        for _, row in ipairs(recentRows) do
            table.insert(quickRows, row)
        end
        addDashboardPanelRows(leftPanel, quickRows, leftY, columnWidth, 3, { label = "No pinned routes", detail = "Pin pages from their header to make your own command shortcuts.", state = "muted", routeId = "tools.commandfavorites" })

        rightPanel, rightY = addDashboardPanel(parent, "Last Recorded Raid", "Clear duration, boss kills, loot count, and review entry point.", columnWidth + 12, y, columnWidth, 190, summary and "selected" or "muted")
        local latestRows = {}
        if summary then
            table.insert(latestRows, {
                label = tostring(summary.instanceName or "Recorded raid"),
                detail = "Clear " .. dashboardDuration(summary.clearDuration) .. " / bosses " .. tostring(summary.bossKills or 0) .. " / loot " .. tostring(summary.lootCount or 0),
                state = "selected",
                routeId = "memory.session",
                params = { sessionId = summary.id },
            })
            table.insert(latestRows, {
                label = "Review inbox",
                detail = "Open Review Hub for full follow-up rows.",
                state = "expanded",
                routeId = "tools.reviewhub",
                params = summary.id and { sessionId = summary.id } or nil,
            })
        end
        addDashboardPanelRows(rightPanel, latestRows, rightY, columnWidth, 3, { label = "No recorded raid", detail = "Recorded raids appear here after a 10+ player supported raid session.", state = "muted", routeId = "memory.sessions" })
        y = y - 206

        y = addDashboardFooter(parent, y, width, {
            { label = "Today", routeId = "home", state = "selected", detail = "Live context and next actions." },
            { label = "Raids", routeId = currentRaidId and "raid.detail" or "raids.home", params = currentRaidId and { raidId = currentRaidId } or nil, state = "expanded", detail = "Raid atlas and boss guides." },
            { label = "Guild", routeId = "memory.home", state = "expanded", detail = "Raid history and raider management." },
            { label = "Loot", routeId = "tools.lootdesk", params = currentRaidId and { raidId = currentRaidId } or nil, state = "expanded", detail = "Advanced loot workspace." },
            { label = "Data", routeId = "tools.dataqahub", params = currentRaidId and { raidId = currentRaidId } or nil, state = "danger", detail = "Data quality and repair." },
            { label = "Search", routeId = "tools.palette", state = "muted", detail = "Find any advanced route." },
        })

        frame.scrollChild:SetHeight(math.max(1200, math.abs(y) + 80))
        if self.RecordProfilerRouteTiming then
            self:RecordProfilerRouteTiming("tools.home", profileNowMs() - renderStartedAt)
        end
        return
    end
    local cards = {
        { "Loot Desk", "Consolidated loot workflow for queued epics, Atlas icons, council decisions, Gargul, receipts, and RNG.", "tools.lootdesk", nil, "selected" },
        { "Roster Hub", "Consolidated player workflow for rosters, attendance, warnings, tags, gear, and reliability.", "tools.rosterhub", nil, "selected" },
        { "Raid Review Hub", "Consolidated post-raid workflow for recorded raids, timelines, scorecards, loot, no-loot players, and exports.", "tools.reviewhub", nil, "selected" },
        { "Pull Prep Hub", "Consolidated boss-pull workflow for assignments, readiness, gates, callouts, and replay.", "tools.pullprephub", nil, "danger" },
        { "Data QA Hub", "Consolidated data workflow for repair, validation, source audit, smoke tests, runtime, and storage.", "tools.dataqahub", nil, "danger" },
        { "Command Palette", "One-screen command launcher and navigation palette.", "tools.palette", nil, "selected" },
        { "Officer Dashboard", "Unified officer summary with TODOs, warnings, readiness, data, loot, and pacing.", "tools.officerdashboard", nil, "selected" },
        { "Smart TODO", "Prioritized raid-lead action list across assignments, buffs, strategy, data, and loot.", "tools.smarttodo", nil, "danger" },
        { "Raid Completeness", "Per-raid score for boss QA, loot, validation, strategy, and operations coverage.", "tools.raidcompleteness", nil, "expanded" },
        { "Officer Pack v2", "Share full officer setup while private player risk tags stay local.", "tools.officerpackv2", nil, "expanded" },
        { "Trust Score v2", "Explainable player trust from attendance, tags, ready checks, deaths, rolls, and gear.", "tools.trustv2", nil, "selected" },
        { "Raid Timeline", "Recorded raid-night chronology with bosses, loot, pacing, and session events.", "tools.raidtimeline", nil, "expanded" },
        { "Roster Churn", "New, missing, and no-loot players compared to the previous recorded raid.", "tools.rosterchurn", nil, "selected" },
        { "Wishlist Conflicts", "Contested wishlist items with previous winners and source rates.", "tools.wishlistconflicts", nil, "danger" },
        { "Auto Raid Recap", "Generated post-raid recap and next-week follow-up list.", "tools.autorecap", nil, "selected" },
        { "Confidence Gate", "Pull/hold gate for selected boss readiness, assignments, QA, and cooldowns.", "tools.confidencegate", nil, "danger" },
        { "Officer Annotations", "Context annotation layer for bosses, players, loot, raids, and decisions.", "tools.annotations", nil, "expanded" },
        { "Navigation Hub", "Grouped UX hub for the most important workflows.", "tools.navhub", nil, "selected" },
        { "Perfect UX Suite", "One hub for the high-value raid operating-system surfaces.", "tools.perfectux", nil, "selected" },
        { "Raid Lockout Planner", "Saved-instance, roster, and attendance evidence for raid ID planning.", "tools.lockoutplanner", nil, "selected" },
        { "First-Time Raider Assistant", "New and low-history raiders with loot, role, and danger briefing links.", "tools.firsttimeraiders", nil, "danger" },
        { "Route Smoke Test", "Render major addon routes and surface Lua errors before raid.", "tools.routesmoke", nil, "danger" },
        { "Full In-Game QA", "Route smoke, regression, auto-fix, profiler, sync diff, and storage guard.", "tools.qadashboard", nil, "danger" },
        { "Encounter Regression", "Simulate boss data coverage for phases, actors, spells, loot, models, and routes.", "tools.regression", nil, "danger" },
        { "Boss Data Auto-Fix", "Observed recorder and QA gaps converted into local data edit suggestions.", "tools.autofix", nil, "selected" },
        { "Assignment Whiteboard", "Editable owner board for phases, actors, mechanics, and acknowledgements.", "tools.whiteboard", nil, "expanded" },
        { "Raid Night Mode", "Compact UI, raid lock, roster scan, command queue, gear snapshot, and QA guard.", "tools.raidnightmode", nil, "selected" },
        { "Sync Pack Diff", "Checksum and preview incoming Officer Sync packs before applying them.", "tools.syncdiff", nil, "expanded" },
        { "Wishlist Templates", "Class/spec starter wishlists built from local loot data.", "tools.wishlisttemplates", nil, "expanded" },
        { "Loot Drama V2", "Council, social memory, receipts, and trade safety in one loot guard.", "tools.lootdrama2", nil, "danger" },
        { "Performance Profiler", "Route-open, event, watchdog, and storage pressure counters.", "tools.profiler", nil, "selected" },
        { "Social Memory", "Evidence-based player memory with severity, expiry, and private tags.", "tools.socialmemory", nil, "danger" },
        { "Assignment Conflict Detector", "Missing owners, overloaded players, duplicate backups, and declined acknowledgements.", "tools.assignmentconflicts", nil, "danger" },
        { "Ideal vs Real Pull", "Guide timing and damage compared against latest recorded pull evidence.", "tools.pullreality", nil, "danger" },
        { "Best Kill Replay", "Cleanest local kill replay with practical comparison against the latest pull.", "tools.bestkill", nil, "expanded" },
        { "Consumable Buff Truth", "Boss consumables plus latest visible buff snapshot in one prep panel.", "tools.bufftruth", nil, "selected" },
        { "Mechanic Failure Ownership", "Avoidable hits and deaths mapped back to owners and backups.", "tools.failureowners", nil, "danger" },
        { "Pull Readiness Auto-Gate", "Merged pull, review, or hold verdict from live raid evidence.", "tools.pullgate", nil, "danger" },
        { "Raid Lead Timeline Overlay", "Draggable overlay for gate verdicts, next calls, owners, and voice lines.", "tools.leadtimeline", nil, "selected" },
        { "Healer Mana Monitor", "Live healer panel with average mana alerts, last casts, and inferred potion cooldowns.", "tools.healermana", nil, "selected" },
        { "Loot Upgrade Preview", "Hoverable item preview against wishlist, winners, latest gear, and source RNG.", "tools.lootupgradepreview", nil, "selected" },
        { "Boss Data Source Audit", "Spell ID, timing, damage, icon, observed log, and local edit audit.", "tools.sourceaudit", nil, "danger" },
        { "Raid Night Autopilot v2", "Step-by-step live raid-night flow from lock-in through post-raid pack.", "tools.autopilotv2", nil, "selected" },
        { "Live Recorder Capture Goals", "Missing evidence list for spell IDs, timing, damage, actors, phase rules, and recorder gaps.", "tools.capturegoals", nil, "danger" },
        { "Observed Timer Calibration", "Recorded pull evidence compared with guide timing and timer coverage.", "tools.timercalibration", nil, "danger" },
        { "Wipe Root Causes", "Classify wipes from deaths, avoidable hits, assignment gaps, and early failures.", "tools.wipecauses", nil, "danger" },
        { "Next 30 Seconds", "Compact raid-lead call board for immediate timers, owners, and voice lines.", "tools.nextthirty", nil, "selected" },
        { "Boss Data Diff Review", "Review local boss edits and auto-fix suggestions before applying or sharing.", "tools.datadiffreview", nil, "selected" },
        { "External Export Helpers", "MRT notes, WeakAura source lists, assignment text, and raid-report snippets.", "tools.externalexports", nil, "expanded" },
        { "Readiness Inspection Queue", "Queue missing or stale gear inspections from the current raid roster.", "tools.inspectqueue", nil, "danger" },
        { "Mechanic Ownership Matrix", "Owner and backup matrix for phases, actors, and dangerous mechanics.", "tools.ownershipmatrix", nil, "danger" },
        { "Boss Farm Automation", "Infer farm/progression/unstable status from local kill and wipe evidence.", "tools.farmautomation", nil, "selected" },
        { "Post-Raid Improvement Pack", "Per-player post-raid follow-ups from loot, deaths, attendance, gear, and adoption.", "tools.improvementpack", nil, "danger" },
        { "Import Preview", "Preview Officer Pack v2 changes before applying a shared string.", "tools.importpreview", nil, "expanded" },
        { "Saved Data Size", "Inspect saved-variable size and prune safe noisy history stores.", "tools.datasize", nil, "selected" },
        { "Raid Night Lock", "Focus the route set for live raid operations.", "tools.raidlock", nil, "selected" },
        { "Gargul Correlation", "Link Gargul awards to rolls and tracked loot rows.", "tools.gargulcorrelation", nil, "expanded" },
        { "Bench Rotation", "Rank fair sit candidates from attendance, loot, tags, and latest raid.", "tools.benchoptimizer", nil, "expanded" },
        { "Strategy History", "Group pull outcomes by the strategy snapshot used at pull end.", "tools.strategyhistory", nil, "selected" },
        { "Absence Streaks", "Show current missed/attended streaks across recorded raids.", "tools.absencestreaks", nil, "danger" },
        { "Wishlist Aging", "Flag stale wanted items and reconfirm soft reserves.", "tools.wishlistaging", nil, "selected" },
        { "Evidence v2", "Score boss evidence from validation, observed pull data, spell IDs, and loot.", "tools.evidencev2", nil, "danger" },
        { "Officer Changelog", "In-game audit trail for imports, pruning, annotations, and route setup.", "tools.changelog", nil, "expanded" },
        { "Command Favorites", "Eight reusable route shortcuts for repeated raid-night commands.", "tools.commandfavorites", nil, "selected" },
        { "Raid Autopilot", "Step-by-step live raid flow from lock-in through recap.", "tools.raidautopilot", nil, "selected" },
        { "Loot Decision Queue", "Capture fresh tracked awards without opening a dialog during the raid.", "tools.autolootdecision", nil, "expanded" },
        { "Strategy Versions", "Save and compare raid strategy snapshots against current setup.", "tools.strategyversions", nil, "expanded" },
        { "Roster Health", "Warnings, absence streaks, bench pressure, and no-loot pressure.", "tools.rosterhealth", nil, "danger" },
        { "Gear Changes", "Hoverable latest-known gear changes from retained snapshots.", "tools.gearchanges", nil, "expanded" },
        { "Pull Autopsy", "Latest pull deaths, avoidable hits, strategy snapshot, and replay links.", "tools.pullautopsy", nil, "danger" },
        { "Loot Drama Prevention", "Hoverable item decision context, prior winners, and who-needs-this signals.", "tools.lootdrama", nil, "danger" },
        { "Raid Split Planner", "Draft balanced raid splits from latest roster, loot, and tags.", "tools.raidplanner", nil, "selected" },
        { "Officer Recap Writer", "Officer-facing recap writer with no-loot follow-up and export lines.", "tools.officerrecap", nil, "selected" },
        { "Live Boss Callouts", "Compact boss callout board backed by timers and guide mechanics.", "tools.calloutboard", nil, "selected" },
        { "Data Fix Queue", "One queue for route smoke, boss QA, evidence, completeness, and storage.", "tools.datafixqueue", nil, "danger" },
        { "Timeline Replay", "Replay a recorded raid from first mob kill through loot and boss events.", "tools.timelinereplay", nil, "expanded" },
        { "Command Queue", "Merged next-action feed across health, pull gates, loot, pace, data, and recap.", "tools.commandqueue", nil, "danger" },
        { "Item Adoption", "Track whether won items are equipped in latest known gear snapshots.", "tools.itemadoption", nil, "selected" },
        { "Timer Accuracy Audit", "Compare boss-mod timer mappings against guide timing and spell coverage.", "tools.timeraudit", nil, "danger" },
        { "Pull Snapshot Export", "Save pull-ready setup snapshots before important attempts.", "tools.pullready", nil, "selected" },
        { "Loot Decision Receipt", "Record why a loot decision was made and keep an officer audit row.", "tools.lootreceipt", nil, "expanded" },
        { "Reliability Trend", "Player trend rows for attendance, loot, deaths, rolls, and tags.", "tools.reliabilitytrend", nil, "selected" },
        { "Boss Farm Drift", "Compare boss farm status against recent pull and wipe history.", "tools.farmdrift", nil, "danger" },
        { "Raid Pace Coach", "Clear-time pace coaching from first mob through bosses and loot.", "tools.raidpace", nil, "selected" },
        { "Officer Note Templates", "Reusable officer note templates for common player, boss, loot, and gear notes.", "tools.notetemplates", nil, "expanded" },
        { "Session Compare", "Compare two recorded raid sessions for time, loot, attempts, and roster churn.", "tools.sessioncompare", nil, "expanded" },
        { "Assignment Quality", "Measure assignment memory coverage by boss and raid.", "tools.assignmentquality", nil, "danger" },
        { "Raid Health Score", "Single officer score from roster, assignments, loot, data, pace, and readiness.", "tools.raidhealth", nil, "selected" },
        { "Enhancement Names", "Resolve enchant and gem IDs found in latest known gear snapshots.", "tools.enhancements", nil, "selected" },
        { "Resolved Queue", "Mark generated officer queue items done, ignored, followed up, or reopened.", "tools.resolvedqueue", nil, "expanded" },
        { "Boss Assignments V2", "Per-phase and per-actor boss assignment planning for complex fights.", "tools.assignv2", nil, "danger" },
        { "Loot Atlas V2", "Hoverable loot grid with phase, kind, recipe, token, wanted, and RNG filters.", "tools.lootatlasv2", nil, "selected" },
        { "Player Profile Filters", "View player profile signals scoped to a raid tier or instance.", "tools.playerfilters", nil, "expanded" },
        { "Raid Review Inbox", "Post-raid inbox for loot follow-ups, no-loot players, deaths, and adoption gaps.", "tools.reviewinbox", nil, "danger" },
        { "Officer Decision History", "Timeline of officer changes, loot receipts, notes, and queue decisions.", "tools.decisionhistory", nil, "expanded" },
        { "Progression Readiness", "Boss readiness score from gate, assignments, timers, QA, and pull evidence.", "tools.progressionready", nil, "danger" },
        { "Data Freshness", "Check generated loot/date metadata and data-fix pressure.", "tools.datafreshness", nil, "selected" },
        { "Class Role Cheat Sheet", "Class and role cheat sheet for the selected boss.", "tools.rolecheatsheet", nil, "selected" },
        { "Export Variants", "Compare Discord, CSV, attendance, and loot export formats.", "tools.exportvariants", nil, "expanded" },
        { "SavedVariables Guard", "SavedVariables size guard with safe pruning controls.", "tools.svguard", nil, "selected" },
        { "Boss Data Score", "Strict per-boss score for missing spell IDs, icons, damage, actors, loot, assignments, validation, and models.", "tools.bossdatascore", nil, "danger" },
        { "BiS Intelligence", "Wishlist intelligence connected to upgrades, adoption, conflicts, and raid sources.", "tools.bisintel", nil, "selected" },
        { "Loot Council V2", "Live epic item decision flow with hoverable item rows and need ranking.", "tools.lootcouncilv2", nil, "selected" },
        { "Timeline V2", "Merged raid replay, pace, scorecard, boss attempts, and loot events.", "tools.timelinev2", nil, "expanded" },
        { "Player Risk Radar", "Merged player risk from tags, absences, roster warnings, and loot pressure.", "tools.riskradar", nil, "danger" },
        { "Assignment Acknowledgements", "Track accepted, declined, and pending assignment confirmations.", "tools.assignmentack", nil, "selected" },
        { "Phase Pull Checklist", "Per-phase actor checklist plus global pre-pull and assignment acknowledgements.", "tools.phasechecklist", nil, "selected" },
        { "Role Cheat Sheet V2", "Combined class/role and one-pager boss jobs.", "tools.rolecheatsheetv2", nil, "selected" },
        { "Data Repair Inbox", "One inbox for confidence gaps, freshness, route smoke, and fix queue rows.", "tools.repairinbox", nil, "danger" },
        { "Officer Sync v3", "Share Officer Pack v2 plus acknowledgements, queue state, tags, notes, and wishlists.", "tools.syncv3", nil, "expanded" },
        { "Compact Raid Mode", "Toggle minimal prompts, context dock, live timeline bar, and risk overlay together.", "tools.compactmode", nil, "selected" },
        { "Demo Harness", "Seed, clear, and smoke-test removable sandbox raid data.", "tools.demoharness", nil, "muted" },
        { "Role Home Mode", "Raid leader, loot master, class lead, and raider first-screen priorities.", "tools.rolemode", nil, "selected" },
        { "Pull Readiness Broadcast", "One-button chat summary for blockers, acks, risk, data, and loot.", "tools.pullbroadcast", nil, "selected" },
        { "Observed Guide Reality", "Compare guide timing and damage to observed combat-log evidence.", "tools.guidereality", nil, "danger" },
        { "Sync v3 Privacy", "Public, Officer, and Private export scopes for safer sharing.", "tools.syncprivacy", nil, "expanded" },
        { "Raid Error Watchdog", "Lua errors, blocked actions, failed routes, item cache, and model-load issues.", "tools.watchdog", nil, "danger" },
        { "Fix First", "One ranked list across setup, loot, players, data, and runtime issues.", "tools.fixfirst", nil, "danger" },
        { "Personal Weakness Coach", "Repeated personal deaths and avoidable mechanics first in the guide flow.", "tools.personalcoach", nil, "danger" },
        { "Loot Trade Safety", "Before/after Gargul trade context with recipient, winners, wants, and receipts.", "tools.tradesafety", nil, "danger" },
        { "Raid Lead Voice Script", "Short pre-pull voice lines per boss, phase, and critical mechanic.", "tools.voicescript", nil, "selected" },
        { "First-Run Demo Tour", "Guided sandbox walkthrough for major raid-night workflows.", "tools.demotour", nil, "expanded" },
        { "Health Check", "Addon integrity, load, and dependency checks.", "tools.health", nil, "expanded" },
        { "Personal Prep", "Role, gear snapshot, enchants, wishlist, and consumables.", "tools.personalprep", nil, "selected" },
        { "Data Quality", "Weak bosses, missing spell data, models, loot, and validation.", "tools.quality", nil, "danger" },
        { "Compare", "Compare raids by bosses, mechanics, setup load, and loot.", "tools.compare", nil, "expanded" },
        { "Timeline", "Static raid-lead timeline for selected/current boss.", "tools.timeline", nil, "selected" },
        { "Pull Replay", "Recent pull deaths, damage buckets, and wipe signals.", "tools.pullreplay", nil, "danger" },
        { "Assignment Ideas", "Missing coverage, templates, and setup suggestions.", "tools.assignsuggest", nil, "expanded" },
        { "Assignment Diff", "Compare current assignments to template and missing mechanic coverage.", "tools.assignmentdiff", nil, "danger" },
        { "Raid Readiness", "One score for comp, assignments, consumables, warnings, timers, and guide confidence.", "tools.readiness", nil, "selected" },
        { "Command Mode", "Officer command screen for current boss, risk, timers, and loot.", "tools.commandmode", nil, "selected" },
        { "Between-Pull Commander", "After a wipe/kill, show what failed and what to fix next.", "tools.commander", nil, "danger" },
        { "Officer Announce", "Generate raid chat scripts for pull plan, assignments, loot, and post-raid.", "tools.announcer", nil, "expanded" },
        { "Raid Comp", "Current roster utility and boss requirement coverage.", "tools.comp", nil, "selected" },
        { "Assignment Autofill", "Draft assignments from current roster and boss templates.", "tools.autofill", nil, "expanded" },
        { "Raid Night Plan", "Tonight's target raid, boss order, and officer note.", "tools.raidplan", nil, "selected" },
        { "Mistake Heatmap", "Repeated deaths and damage patterns from pull history.", "tools.heatmap", nil, "danger" },
        { "Loot Priority", "Wishlist, owners, source rates, actual RNG, and fairness.", "tools.lootpriority", nil, "selected" },
        { "Loot Browser", "Atlas-style raid and boss loot icon grid.", "tools.lootbrowser", nil, "expanded" },
        { "Loot Decision", "Icon-first item decision with source, RNG, wants, and winners.", "tools.lootdecision", nil, "expanded" },
        { "Loot History", "Item drop, winner, source, and RNG timeline.", "tools.loothistory", nil, "expanded" },
        { "Upgrade Finder", "Player wishlist and won-but-not-equipped upgrade targets.", "tools.upgrades", nil, "selected" },
        { "Gear Audit", "Score latest known gear, enchants, gems, and pending upgrades.", "tools.gearaudit", nil, "selected" },
        { "Core Raiders", "Reliability ranking from attendance, tags, loot, and history.", "tools.coreraiders", nil, "expanded" },
        { "Boss Progress", "Boss kills, wipes, attempts, duration, and farm memory.", "tools.bossprogress", nil, "selected" },
        { "Mechanic Practice", "Boss alert drills and phase walkthroughs.", "tools.practice", nil, "expanded" },
        { "Accountability", "Repeat mechanic failure and death accountability rows.", "tools.accountability", nil, "danger" },
        { "Post-Raid Coach", "After-action review from the latest recorded raid.", "tools.postraid", nil, "danger" },
        { "Post Report", "Discord/chat-ready report from latest recorded raid.", "tools.postreport", nil, "expanded" },
        { "Boss Data Editor", "Local timing, damage, tactic, and model correction notes.", "tools.dataeditor", nil, "muted" },
        { "Data Workbench", "Ranked boss data, loot, template, and validation gaps.", "tools.workbench", nil, "danger" },
        { "Player Risk", "Current roster tags, reliability, and gear warnings.", "tools.risk", nil, "danger" },
        { "Boss Mastery", "Personal learning and mechanic practice priorities.", "tools.mastery", nil, "selected" },
        { "Live Timeline Bar", "Persistent boss-mod and guide timing strip.", "tools.timelinebar", nil, "selected" },
        { "Officer Sync Pack", "Export/import shareable raid operations data.", "tools.syncpack", nil, "expanded" },
        { "Cache Resolver", "Refresh item/gem names, icons, and tooltip cache state.", "tools.cache", nil, "muted" },
        { "Officer Notes", "Private player and boss notes for raid-leading decisions.", "tools.officernotes", nil, "expanded" },
        { "Player Comparison", "Compare reliability, attendance, loot, tags, notes, and latest gear.", "tools.playercompare", nil, "expanded" },
        { "Roster Snapshot Diff", "Compare current/latest roster against the previous recorded raid.", "tools.rosterdiff", nil, "selected" },
        { "Who Needs This?", "Rank item need by wishlist, winner history, equipped state, and reliability.", "tools.whoneeds", nil, "expanded" },
        { "Data Confidence", "Inspect evidence strength for bosses, loot items, and player profiles.", "tools.confidence", nil, "selected" },
        { "Import/Export Presets", "Move plans, assignments, validation, and notes between setups.", "tools.presets", nil, "expanded" },
        { "Raid Night Checklist", "Automated pre-pull checks for context, roster, assignments, cache, and confidence.", "tools.checklist", nil, "selected" },
        { "Live Ops Board", "Dense live raid board for current context, checklist, warnings, loot, and next pull.", "tools.opsboard", nil, "selected" },
        { "Assignment Accountability", "Compare saved assignments against pull deaths and avoidable damage signals.", "tools.assignaccount", nil, "danger" },
        { "Loot Council Session", "Current drop decision mode with wishlist, fairness, winner history, and hoverable item.", "tools.lootsession", nil, "expanded" },
        { "Standby Fairness", "Track benched but available players beside attendance and loot fairness.", "tools.standby", nil, "expanded" },
        { "Progression Weakness", "Progression pain points from wipes, boss attempts, assignments, and data QA.", "tools.weakness", nil, "danger" },
        { "Role One-Pager", "Tank/healer/melee/ranged one-page job sheet for the selected boss.", "tools.rolepager", nil, "selected" },
        { "Raid Start Auto-Scan", "Auto-snapshot roster, cache, and warnings when entering supported raids.", "tools.autoscan", nil, "expanded" },
        { "Wishlist Coverage", "Which raid drops are wanted and which bosses still matter for the group.", "tools.wishlistcoverage", nil, "expanded" },
        { "Officer Notes Everywhere", "Audit missing private notes for current boss and tagged players.", "tools.notesurface", nil, "expanded" },
        { "Encounter QA Mode", "Audit boss data, phase rules, loot coverage, validation, and guide gaps.", "tools.encounterqa", nil, "danger" },
        { "Raid Recap Scorecard", "Post-raid clear time, boss tries, loot, no-loot players, and recap rows.", "tools.scorecard", nil, "selected" },
        { "Notification Rules", "Configure toxic player, wished item, assignment, cache, recorder, and plan alerts.", "tools.notifications", nil, "muted" },
        { "Ready Check Memory", "Track failed ready checks, no-response players, and repeated AFK-at-pull patterns.", "tools.readymemory", nil, "danger" },
        { "Buff Compliance", "Snapshot visible food, flask/elixir, scroll, and weapon-buff compliance.", "tools.buffhistory", nil, "selected" },
        { "Death Chain Analyzer", "Explain deaths from recent damage, alert context, and pull aggregate.", "tools.deathchain", nil, "danger" },
        { "Cooldown Ledger", "Planned and detected raid cooldown usage by boss, player, target, and timing.", "tools.cooldowns", nil, "selected" },
        { "Trash Route Coach", "Raid trash route notes, kill priorities, CC reminders, and wipe-point warnings.", "tools.trashroute", nil, "expanded" },
        { "Pull Discipline", "Break timer, pull gaps, time lost between bosses, and pacing history.", "tools.pulldiscipline", nil, "selected" },
        { "Strategy Approval", "Approve current tactics and detect drift after assignment or note changes.", "tools.strategyapproval", nil, "expanded" },
        { "Signup Forecast", "Paste signup names/classes to forecast roles, tags, and raid coverage.", "tools.signupforecast", nil, "selected" },
        { "Player Improvement", "Player trend timeline for deaths, avoidable hits, attendance, loot, and rolls.", "tools.improvement", nil, "expanded" },
        { "Boss Farm Status", "Mark bosses as progression, unstable, farm, or skip and compare to pull history.", "tools.farmstatus", nil, "selected" },
        { "Loot Economy", "Attendance-adjusted loot distribution, no-loot pressure, and over-reward signals.", "tools.looteconomy", nil, "expanded" },
        { "Boss QA Checklist", "Strict per-boss checklist for spells, role text, damage, phases, loot, and validation.", "tools.bossqachecklist", nil, "danger" },
        { "Timer Intelligence", "DBM/BigWigs timers mapped to guide mechanics.", "tools.timers", nil, "selected" },
        { "Validation Mode", "Mark mechanics validated or needing review.", "tools.validationmode", nil, "expanded" },
        { "Backup", "Export/import local tags, wishes, and validation notes.", "tools.backup", nil, "selected" },
        { "Sandbox", "Seed fake local raid data for UI testing.", "tools.sandbox", nil, "muted" },
        { "Diagnostics", "Self-test, replay tools, and debug panels.", "tools.diagnostics", nil, "selected" },
        { "Validation", "Live raid validation notes and audit status.", "tools.validation", nil, "expanded" },
        { "History", "Mechanic learning and performance history.", "tools.history", nil, nil },
        { "Review", "Raid-night review and live recorder analysis.", "tools.review", nil, "selected" },
        { "Assignments", "Visual assignment board.", "tools.assignments", nil, nil },
        { "Strategy", "Strategy profile editor and sync.", "tools.strategy", nil, nil },
        { "Pre-Pull", "Checklist and raid readiness flow.", "tools.prepull", nil, "expanded" },
        { "Settings", "Accessibility, sounds, buttons, and behavior.", "tools.settings", nil, "muted" },
    }

    local column = 0
    local rowY = y
    for _, data in ipairs(cards) do
        local x = column * (cardWidth + 10)
        local card = UI.Track(parent, UI.CreateCard(nil, parent, cardWidth, 82, nil, data[5]))
        card:SetPoint("TOPLEFT", parent, "TOPLEFT", x, rowY)
        card:EnableMouse(true)
        card:SetScript("OnMouseUp", function(_, button)
            if button == "LeftButton" then
                Addon:NavigateToRoute(data[3], data[4])
            end
        end)
        local title = UI.CreateText(card, data[1], "GameFontNormal", cardWidth - 24, "LEFT")
        title:SetPoint("TOPLEFT", card, "TOPLEFT", 14, -12)
        title:SetTextColor(UI.Theme.gold.r, UI.Theme.gold.g, UI.Theme.gold.b, 1)
        local detail = UI.CreateText(card, data[2], "GameFontHighlightSmall", cardWidth - 24, "LEFT")
        detail:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -8)
        detail:SetTextColor(UI.Theme.textMuted.r, UI.Theme.textMuted.g, UI.Theme.textMuted.b, 1)
        column = column + 1
        if column >= 3 then
            column = 0
            rowY = rowY - 94
        end
    end
    if column > 0 then
        rowY = rowY - 94
    end
    y = rowY
    frame.scrollChild:SetHeight(math.max(900, math.abs(y) + 80))
    if self.RecordProfilerRouteTiming then
        self:RecordProfilerRouteTiming("tools.home", profileNowMs() - renderStartedAt)
    end
end

local function liveLocationText()
    local instanceName, instanceType = GetInstanceInfo and GetInstanceInfo() or nil, nil
    if GetInstanceInfo then
        instanceName, instanceType = GetInstanceInfo()
    end
    local zoneName = GetRealZoneText and GetRealZoneText() or nil
    if instanceName and instanceName ~= "" then
        return instanceName, instanceType
    end
    return zoneName or "World", instanceType
end

local function addLiveLootIconStrip(panel, entries, y, width, limit)
    entries = entries or {}
    limit = limit or 5
    local x = 14
    local shown = 0
    for _, entry in ipairs(entries) do
        if entry.itemId and shown < limit then
            local item = {
                itemId = entry.itemId,
                itemName = entry.itemName,
                itemLink = entry.itemLink,
                routeId = "tools.lootdecision",
                routeParams = { itemId = entry.itemId, itemValue = entry.itemLink or entry.itemId },
                extraTooltipLines = {
                    tostring(entry.playerName or "Unknown winner"),
                    tostring(entry.bossName or entry.raidName or "Unknown source"),
                },
            }
            local icon = UI.Track(panel, UI.CreateLootItemButton(nil, panel, item, 38))
            icon:SetPoint("TOPLEFT", panel, "TOPLEFT", x, y)
            x = x + 46
            shown = shown + 1
        end
    end
    if shown == 0 then
        local text = UI.CreateText(panel, "No tracked epic loot icons for this context.", "GameFontDisableSmall", width - 28, "LEFT")
        text:SetPoint("TOPLEFT", panel, "TOPLEFT", 14, y - 8)
        text:SetTextColor(UI.Theme.textMuted.r, UI.Theme.textMuted.g, UI.Theme.textMuted.b, 1)
    end
    return y - 48
end

function Addon:ShowLiveRaidDashboardInFrame(options)
    options = options or {}
    local frame, parent, y = self:BeginMainTab("home", "Live Raid", 1260, self:MainRouteOptions("live.dashboard", options))
    local width = parent._trcContentWidth or 836
    local currentRaidId = self.GetCurrentRaidId and self:GetCurrentRaidId() or nil
    local currentRaid = currentRaidId and self.raids and self.raids[currentRaidId] or nil
    local activeEncounter = self.GetActiveEncounter and self:GetActiveEncounter() or nil
    if currentRaid and not activeEncounter and self.FindEncounterByUnit then
        activeEncounter = self:FindEncounterByUnit("target")
    end
    local inSupportedRaid = currentRaidId and currentRaid
    local currentRoster = {}
    if inSupportedRaid and self.RecordRaidMemoryRoster then
        currentRoster = self:RecordRaidMemoryRoster("live dashboard")
    end
    local session = self.GetCurrentRaidMemorySession and self:GetCurrentRaidMemorySession() or nil
    if not inSupportedRaid then
        session = nil
    end
    local latestSession = self.GetLastRaidMemorySession and self:GetLastRaidMemorySession() or nil
    local liveSummary = session and self.GetRaidMemorySessionSummary and self:GetRaidMemorySessionSummary(session) or nil
    local latestSummary = latestSession and self.GetRaidMemorySessionSummary and self:GetRaidMemorySessionSummary(latestSession) or nil
    local pendingLoot = self.GetPendingLootDecisionSummary and self:GetPendingLootDecisionSummary() or { count = 0 }
    local pendingCount = pendingLoot and pendingLoot.count or 0
    local pendingLootRows = self.GetPendingLootDecisionRows and self:GetPendingLootDecisionRows(6) or {}
    local recorderOn = self.IsLiveRecorderEnabled and self:IsLiveRecorderEnabled()
    local locationName, instanceType = liveLocationText()

    local heroState = inSupportedRaid and "selected" or "muted"
    local heroTitle = inSupportedRaid and tostring(currentRaid.name) or "No Live Raid Detected"
    local heroDetail = inSupportedRaid
        and "Supported TBC raid detected. Live roster, boss prep, warnings, and loot queue are scoped to this instance."
        or ("You are in " .. tostring(locationName or "the world") .. ". Live raid tools stay quiet until a supported TBC raid is detected.")
    local primaryRoute = activeEncounter and "boss.guide" or (currentRaidId and "raid.detail" or "raids.home")
    local primaryParams = activeEncounter and { encounterId = activeEncounter.id, section = "overview" } or (currentRaidId and { raidId = currentRaidId } or nil)
    local primaryLabel = activeEncounter and "Boss Guide" or (currentRaidId and "Raid Board" or "Choose Raid")

    local hero = UI.Track(parent, UI.CreateCard(nil, parent, width, 150, nil, heroState))
    hero:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
    dashboardClickable(hero, primaryRoute, primaryParams, heroTitle, heroDetail)

    local heroImage = hero:CreateTexture(nil, "ARTWORK")
    heroImage:SetPoint("TOPLEFT", hero, "TOPLEFT", 5, -5)
    heroImage:SetPoint("BOTTOMRIGHT", hero, "BOTTOMRIGHT", -5, 5)
    heroImage:SetTexture((currentRaid and (currentRaid.homeImage or currentRaid.texture)) or Addon.logoTexture or "Interface\\Icons\\INV_Misc_Map_01")
    heroImage:SetTexCoord(0.02, 0.98, 0.02, 0.98)
    heroImage:SetAlpha(currentRaid and 0.28 or 0.14)

    local shade = hero:CreateTexture(nil, "OVERLAY")
    shade:SetTexture("Interface\\Buttons\\WHITE8X8")
    shade:SetAllPoints(hero)
    shade:SetVertexColor(0, 0, 0, currentRaid and 0.42 or 0.50)

    local eyebrow = UI.CreateText(hero, inSupportedRaid and "Live Raid Dashboard" or "Ready Room", "GameFontDisableSmall", 260, "LEFT")
    eyebrow:SetPoint("TOPLEFT", hero, "TOPLEFT", 18, -14)
    eyebrow:SetTextColor(UI.Theme.arcane.r, UI.Theme.arcane.g, UI.Theme.arcane.b, 1)

    local title = UI.CreateText(hero, heroTitle, "GameFontNormalHuge", width - 315, "LEFT")
    title:SetPoint("TOPLEFT", eyebrow, "BOTTOMLEFT", 0, -6)
    title:SetTextColor(UI.Theme.gold.r, UI.Theme.gold.g, UI.Theme.gold.b, 1)

    local detail = UI.CreateText(hero, heroDetail, "GameFontHighlight", width - 330, "LEFT")
    detail:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -8)
    detail:SetTextColor(UI.Theme.text.r, UI.Theme.text.g, UI.Theme.text.b, 1)

    local locationBadge = UI.Track(hero, UI.CreateBadge(hero, inSupportedRaid and "LIVE" or "OUTSIDE", 112, inSupportedRaid and "selected" or "muted"))
    locationBadge:SetPoint("TOPRIGHT", hero, "TOPRIGHT", -16, -14)
    UI.AddTooltip(locationBadge, "Location", inSupportedRaid and tostring(currentRaid.name) or ("Current location: " .. tostring(locationName or "unknown") .. (instanceType and (" / " .. tostring(instanceType)) or "")))
    local rosterBadge = UI.Track(hero, UI.CreateBadge(hero, tostring(#currentRoster) .. " raiders", 112, #currentRoster >= 10 and "expanded" or "muted"))
    rosterBadge:SetPoint("TOPRIGHT", locationBadge, "BOTTOMRIGHT", 0, -7)
    UI.AddTooltip(rosterBadge, "Live Roster", inSupportedRaid and "Visible raid members captured from the current supported raid." or "No live roster is shown outside a supported raid.")
    local recorderBadge = UI.Track(hero, UI.CreateBadge(hero, recorderOn and "Recorder ON" or "Recorder OFF", 112, recorderOn and "expanded" or "muted"))
    recorderBadge:SetPoint("TOPRIGHT", rosterBadge, "BOTTOMRIGHT", 0, -7)
    UI.AddTooltip(recorderBadge, "Live Recorder", recorderOn and "Recorder is enabled for progression evidence." or "Recorder is off.")

    local primary = UI.Track(hero, UI.CreateButton(nil, hero, primaryLabel, 116, 28))
    primary:SetPoint("BOTTOMLEFT", hero, "BOTTOMLEFT", 18, 15)
    UI.SetButtonAccent(primary, heroState)
    primary:SetScript("OnClick", function()
        Addon:NavigateToRoute(primaryRoute, primaryParams)
    end)
    local secondary = UI.Track(hero, UI.CreateButton(nil, hero, inSupportedRaid and "Prep" or "Recorded", 96, 28))
    secondary:SetPoint("LEFT", primary, "RIGHT", 10, 0)
    UI.SetButtonAccent(secondary, "expanded")
    secondary:SetScript("OnClick", function()
        if inSupportedRaid then
            Addon:NavigateToRoute("tools.prepull", activeEncounter and { encounterId = activeEncounter.id } or nil)
        else
            Addon:NavigateToRoute("memory.sessions")
        end
    end)
    local lootButton = UI.Track(hero, UI.CreateButton(nil, hero, "Loot", 74, 28))
    lootButton:SetPoint("LEFT", secondary, "RIGHT", 10, 0)
    UI.SetButtonAccent(lootButton, pendingCount > 0 and "selected" or "muted")
    lootButton:SetScript("OnClick", function()
        Addon:NavigateToRoute("tools.autolootdecision")
    end)
    y = y - 166

    local metricWidth = math.floor((width - 40) / 5)
    addDashboardMetric(parent, "Raid", currentRaid and "Detected" or "None", currentRaid and currentRaid.name or "No supported raid at current location.", 0, y, metricWidth, currentRaid and "selected" or "muted", currentRaidId and "raid.detail" or "raids.home", currentRaidId and { raidId = currentRaidId } or nil)
    addDashboardMetric(parent, "Roster", tostring(#currentRoster), inSupportedRaid and "Live visible raid roster." or "Only shown while inside a supported raid.", metricWidth + 10, y, metricWidth, #currentRoster >= 10 and "expanded" or "muted", "memory.raidrosters")
    addDashboardMetric(parent, "Boss", activeEncounter and "Active" or "None", activeEncounter and activeEncounter.name or "No active boss detected.", (metricWidth + 10) * 2, y, metricWidth, activeEncounter and "selected" or "muted", activeEncounter and "boss.guide" or nil, activeEncounter and { encounterId = activeEncounter.id, section = "overview" } or nil)
    addDashboardMetric(parent, "Loot Queue", tostring(pendingCount or 0), pendingCount > 0 and tostring(pendingLoot.latestLabel or "Pending epic award") or "No pending epic review.", (metricWidth + 10) * 3, y, metricWidth, pendingCount > 0 and "selected" or "expanded", "tools.autolootdecision")
    addDashboardMetric(parent, "Latest Raid", latestSummary and dashboardShortName(latestSummary.instanceName) or "None", latestSummary and ("Bosses " .. tostring(latestSummary.bossKills or 0) .. " / loot " .. tostring(latestSummary.lootCount or 0)) or "No recorded raid yet.", (metricWidth + 10) * 4, y, metricWidth, latestSummary and "selected" or "muted", latestSummary and "memory.session" or "memory.sessions", latestSummary and { sessionId = latestSummary.id } or nil)
    y = y - 94

    local actionWidth = math.floor((width - 30) / 4)
    if inSupportedRaid then
        addDashboardAction(parent, "Boss Board", "Open boss rows, loot, prep, progress, and raid notes for the detected raid.", 0, y, actionWidth, 84, "raid.detail", { raidId = currentRaidId, section = "bosses" }, "selected", "Interface\\Icons\\INV_Misc_Map_01")
        addDashboardAction(parent, "Pull Prep", "Readiness, assignments, consumables, and next pull blockers.", actionWidth + 10, y, actionWidth, 84, "tools.prepull", activeEncounter and { encounterId = activeEncounter.id } or nil, "expanded", "Interface\\Icons\\Ability_Warrior_ShieldWall")
        addDashboardAction(parent, "Assignments", "Per-phase owners, acknowledgements, and role sheets.", (actionWidth + 10) * 2, y, actionWidth, 84, "tools.assignv2", activeEncounter and { encounterId = activeEncounter.id } or nil, activeEncounter and "selected" or "muted", "Interface\\Icons\\INV_Misc_Note_06")
        addDashboardAction(parent, "Loot Desk", "Queued epic awards, hoverable item icons, and loot council flow.", (actionWidth + 10) * 3, y, actionWidth, 84, "tools.lootcouncilv2", nil, pendingCount > 0 and "selected" or "expanded", "Interface\\Icons\\INV_Misc_Gem_Pearl_05")
    else
        addDashboardAction(parent, "Choose Raid", "Open the visual TBC raid atlas and boss guides.", 0, y, actionWidth, 84, "raids.home", nil, "expanded", "Interface\\Icons\\INV_Misc_Map_01")
        addDashboardAction(parent, "Recorded Raids", "Review clears, boss attempts, loot, and rosters already captured.", actionWidth + 10, y, actionWidth, 84, "memory.sessions", nil, "selected", "Interface\\Icons\\INV_Misc_Book_09")
        addDashboardAction(parent, "Raid Rosters", "Pick a recorded raid first, then inspect its saved roster.", (actionWidth + 10) * 2, y, actionWidth, 84, "memory.raidrosters", nil, "selected", "Interface\\Icons\\INV_Misc_GroupLooking")
        addDashboardAction(parent, "Tools", "Open the toolbox dashboard for setup, QA, loot, roster, and review.", (actionWidth + 10) * 3, y, actionWidth, 84, "tools.home", nil, "muted", "Interface\\Icons\\Trade_Engineering")
    end
    y = y - 102

    local columnWidth = math.floor((width - 12) / 2)
    if inSupportedRaid then
        local warningRows = self.GetCurrentRaidWarningRows and self:GetCurrentRaidWarningRows(8, { liveOnly = true }) or {}
        local leftPanel, leftY = addDashboardPanel(parent, "Live Warnings", "Only current supported raid roster warnings are shown here.", 0, y, columnWidth, 238, #warningRows > 0 and "danger" or "expanded")
        addDashboardPanelRows(leftPanel, warningRows, leftY, columnWidth, 4, { label = "No live roster warnings", detail = "No toxic or avoid tag appears in the current live roster.", state = "expanded", routeId = "memory.warnings" })

        local bossRows = {}
        for index, encounter in ipairs(self:GetBossesForRaid(currentRaidId) or {}) do
            if index > 8 then break end
            local state, signal = getEncounterSignal(self, encounter)
            table.insert(bossRows, {
                label = tostring(encounter.name),
                detail = tostring(signal or "Ready") .. " / click for guide",
                state = state or "expanded",
                routeId = "boss.guide",
                params = { encounterId = encounter.id, section = "overview" },
            })
        end
        local rightPanel, rightY = addDashboardPanel(parent, "Boss Board", "Next guides and data signals for the detected raid.", columnWidth + 12, y, columnWidth, 238, "selected")
        addDashboardPanelRows(rightPanel, bossRows, rightY, columnWidth, 4, { label = "No boss rows", detail = "Open the raid atlas to choose a supported raid.", state = "muted", routeId = "raids.home" })
        y = y - 254

        local lootPanel, lootY = addDashboardPanel(parent, "Loot Desk", "Pending epic decisions first, then recent live raid loot.", 0, y, columnWidth, 212, pendingCount > 0 and "selected" or "expanded")
        lootY = addDashboardLootIcons(lootPanel, pendingLootRows, lootY + 6, columnWidth, 5)
        addDashboardPanelRows(lootPanel, pendingLootRows, lootY, columnWidth, 2, { label = "No pending epic loot", detail = "Loot awards will queue here after combat.", state = "expanded", routeId = "tools.autolootdecision" })

        local sessionRows = {}
        if liveSummary then
            table.insert(sessionRows, { label = "Live session", detail = "Players " .. tostring(liveSummary.playerCount or 0) .. " / bosses " .. tostring(liveSummary.bossKills or 0) .. " / loot " .. tostring(liveSummary.lootCount or 0), state = "selected", routeId = "memory.session", params = { sessionId = liveSummary.id } })
            table.insert(sessionRows, { label = "Started", detail = formatDate(liveSummary.startedAt), state = "expanded", routeId = "memory.session", params = { sessionId = liveSummary.id } })
            if liveSummary.clearDuration then
                table.insert(sessionRows, { label = "Clear clock", detail = dashboardDuration(liveSummary.clearDuration), state = "expanded", routeId = "memory.session", params = { sessionId = liveSummary.id } })
            end
        end
        local sessionPanel, sessionY = addDashboardPanel(parent, "Live Session", "Current recorded raid evidence for this instance.", columnWidth + 12, y, columnWidth, 212, liveSummary and "selected" or "muted")
        addDashboardPanelRows(sessionPanel, sessionRows, sessionY, columnWidth, 3, { label = "No live session yet", detail = "A supported 10+ player raid roster starts the live session.", state = "muted", routeId = "memory.home" })
        y = y - 228
    else
        local leftPanel, leftY = addDashboardPanel(parent, "Ready Room", "No supported raid is active. These rows never borrow stale live data.", 0, y, columnWidth, 238, "muted")
        local readyRows = {
            { label = "Current location", detail = tostring(locationName or "World") .. (instanceType and (" / " .. tostring(instanceType)) or ""), state = "muted", routeId = "raids.home" },
            { label = "Live session", detail = "Closed or unavailable outside supported TBC raids.", state = "expanded", routeId = "memory.sessions" },
            { label = "Raid atlas", detail = "Choose a raid manually when planning outside an instance.", state = "expanded", routeId = "raids.home" },
            { label = "Player search", detail = "Use Search or Players for random player lookup.", state = "selected", routeId = "memory.players" },
        }
        addDashboardPanelRows(leftPanel, readyRows, leftY, columnWidth, 4)

        local latestRows = {}
        if latestSummary then
            table.insert(latestRows, { label = tostring(latestSummary.instanceName or "Recorded raid"), detail = "Bosses " .. tostring(latestSummary.bossKills or 0) .. " / tries " .. tostring(latestSummary.attempts or 0) .. " / loot " .. tostring(latestSummary.lootCount or 0), state = "selected", routeId = "memory.session", params = { sessionId = latestSummary.id } })
            table.insert(latestRows, { label = "Clear time", detail = dashboardDuration(latestSummary.clearDuration), state = latestSummary.clearDuration and "expanded" or "muted", routeId = "memory.session", params = { sessionId = latestSummary.id } })
            table.insert(latestRows, { label = "Saved roster", detail = tostring(latestSummary.playerCount or 0) .. " player(s) captured.", state = "expanded", routeId = "memory.raidrosters", params = { sessionId = latestSummary.id } })
            table.insert(latestRows, { label = "Post report", detail = "Open the review/export flow for this recorded raid.", state = "selected", routeId = "tools.postreport", params = { sessionId = latestSummary.id } })
        end
        local rightPanel, rightY = addDashboardPanel(parent, "Latest Recorded Raid", "Archived raid data is shown here separately from live state.", columnWidth + 12, y, columnWidth, 238, latestSummary and "selected" or "muted")
        addDashboardPanelRows(rightPanel, latestRows, rightY, columnWidth, 4, { label = "No recorded raid yet", detail = "Join a supported 10+ player raid to create history.", state = "muted", routeId = "memory.sessions" })
        y = y - 254

        local lootPanel, lootY = addDashboardPanel(parent, "Latest Epic Loot", "Hoverable icons from the latest recorded raid, not a live claim.", 0, y, columnWidth, 190, latestSummary and "selected" or "muted")
        local latestLoot = latestSession and self.GetRaidMemorySessionLootEntries and self:GetRaidMemorySessionLootEntries(latestSession, 5) or {}
        lootY = addLiveLootIconStrip(lootPanel, latestLoot, lootY + 6, columnWidth, 5)
        local lootRows = {}
        for index, entry in ipairs(latestLoot) do
            if index > 2 then break end
            table.insert(lootRows, { label = tostring(entry.itemName or entry.itemLink or entry.itemId or "Loot"), detail = tostring(entry.playerName or "Unknown winner") .. " / " .. tostring(entry.bossName or "Unknown boss"), state = "selected", routeId = "tools.lootdecision", params = { itemId = entry.itemId, itemValue = entry.itemLink or entry.itemId } })
        end
        addDashboardPanelRows(lootPanel, lootRows, lootY, columnWidth, 2, { label = "No latest epic loot", detail = "Recorded epic loot will appear here after a raid.", state = "muted", routeId = "memory.loot" })

        local prepPanel, prepY = addDashboardPanel(parent, "Next Setup", "Useful prep surfaces while you are outside a raid.", columnWidth + 12, y, columnWidth, 190, "expanded")
        local prepRows = {
            { label = "Raid Lead", detail = "Open the command deck without pretending a raid is live.", state = "expanded", routeId = "raidLead" },
            { label = "Tools Hub", detail = "Settings, diagnostics, loot, roster, and QA workflows.", state = "muted", routeId = "tools.home" },
            { label = "Recorded Rosters", detail = "Pick a raid first, then inspect players from that raid.", state = "selected", routeId = "memory.raidrosters" },
        }
        addDashboardPanelRows(prepPanel, prepRows, prepY, columnWidth, 3)
        y = y - 206
    end

    frame.scrollChild:SetHeight(math.max(980, math.abs(y) + 80))
end

function Addon:ShowBossDataQualityInFrame(options)
    options = options or {}
    local frame, parent, y = self:BeginMainTab("tools", "Boss Data Quality", 1800, self:MainRouteOptions("tools.quality", options))
    local width = parent._trcContentWidth or 836

    y = addOverviewHeader(parent, "Global Audit", y)
    for _, line in ipairs(self.GetDataAuditLines and self:GetDataAuditLines(6) or { "Data audit is not loaded." }) do
        y = addOverviewLine(parent, line, y, "GameFontHighlightSmall")
    end
    y = y - 8

    y = addOverviewHeader(parent, "Weakest Bosses", y)
    local rows = self.GetBossDataQualityRows and self:GetBossDataQualityRows(30) or {}
    if #rows == 0 then
        y = addOverviewLine(parent, "No encounter data available.", y, "GameFontHighlightSmall")
    else
        for _, row in ipairs(rows) do
            local encounter = row.encounter
            local card = UI.Track(parent, UI.CreateCard(nil, parent, width, 68, nil, row.state))
            card:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
            card:EnableMouse(true)
            card:SetScript("OnMouseUp", function(_, button)
                if button == "LeftButton" then
                    Addon:NavigateToRoute("boss.guide", { encounterId = encounter.id, section = "overview" })
                end
            end)
            local title = UI.CreateText(card, tostring(encounter.name), "GameFontNormal", 260, "LEFT")
            title:SetPoint("TOPLEFT", card, "TOPLEFT", 14, -10)
            title:SetTextColor(UI.Theme.gold.r, UI.Theme.gold.g, UI.Theme.gold.b, 1)
            local score = UI.CreateBadge(card, tostring(row.score.value or 0) .. "/100", 72, row.state)
            score:SetPoint("TOPRIGHT", card, "TOPRIGHT", -12, -10)
            local note = #(row.score.notes or {}) > 0 and table.concat(row.score.notes, ", ") or "No major audit gaps."
            local validation = row.validation and (" / validation " .. tostring(row.validation.status)) or " / not locally validated"
            local detail = UI.CreateText(card, "Loot rows " .. tostring(row.lootCount or 0) .. validation .. " / " .. note, "GameFontHighlightSmall", width - 30, "LEFT")
            detail:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -8)
            detail:SetTextColor(UI.Theme.textMuted.r, UI.Theme.textMuted.g, UI.Theme.textMuted.b, 1)
            y = y - 78
        end
    end

    frame.scrollChild:SetHeight(math.max(1800, math.abs(y) + 80))
end

function Addon:ShowGuideCompareInFrame(options)
    options = options or {}
    local params = options.routeParams or {}
    local leftRaidId = params.leftRaidId or (self.raidOrder and self.raidOrder[1])
    local rightRaidId = params.rightRaidId or (self.raidOrder and self.raidOrder[2]) or leftRaidId
    local frame, parent, y = self:BeginMainTab("tools", "Guide Compare", 1200, self:MainRouteOptions("tools.compare", options, { leftRaidId = leftRaidId, rightRaidId = rightRaidId }))
    local compare = self.GetRaidComparisonRows and self:GetRaidComparisonRows(leftRaidId, rightRaidId) or nil
    local width = parent._trcContentWidth or 836

    y = addOverviewHeader(parent, "Raid Pair", y)
    local x = 0
    for _, raidId in ipairs(self.raidOrder or {}) do
        local raid = self.raids and self.raids[raidId]
        local button = UI.Track(parent, UI.CreateButton(nil, parent, raid and (raid.shortName or raid.name) or raidId, 100, 24))
        if x > 0 and x + 100 > width then
            x = 0
            y = y - 30
        end
        button:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
        UI.SetButtonAccent(button, raidId == leftRaidId and "selected" or (raidId == rightRaidId and "expanded" or nil))
        button:SetScript("OnClick", function()
            Addon:NavigateToRoute("tools.compare", { leftRaidId = rightRaidId, rightRaidId = raidId }, { replace = true })
        end)
        x = x + 108
    end
    y = y - 44

    if compare then
        local function addStats(side, state)
            local card = UI.Track(parent, UI.CreateCard(nil, parent, math.floor((width - 12) / 2), 150, nil, state))
            return card
        end
        local half = math.floor((width - 12) / 2)
        local leftCard = addStats(compare.left, "selected")
        leftCard:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
        local rightCard = addStats(compare.right, "expanded")
        rightCard:SetPoint("TOPLEFT", parent, "TOPLEFT", half + 12, y)
        local function fill(card, stats)
            local cy = -12
            local title = UI.CreateText(card, tostring(stats.name), "GameFontNormal", half - 24, "LEFT")
            title:SetPoint("TOPLEFT", card, "TOPLEFT", 14, cy)
            title:SetTextColor(UI.Theme.gold.r, UI.Theme.gold.g, UI.Theme.gold.b, 1)
            cy = cy - 32
            for _, line in ipairs({
                "Bosses: " .. tostring(stats.bosses),
                "Tracked mechanics: " .. tostring(stats.abilities),
                "Assignment-gated mechanics: " .. tostring(stats.assignments),
                "Mapped loot rows: " .. tostring(stats.loot),
            }) do
                local text = UI.CreateText(card, line, "GameFontHighlightSmall", half - 24, "LEFT")
                text:SetPoint("TOPLEFT", card, "TOPLEFT", 14, cy)
                cy = cy - 24
            end
        end
        fill(leftCard, compare.left)
        fill(rightCard, compare.right)
        y = y - 170
    else
        y = addOverviewLine(parent, "Comparison data is not available.", y, "GameFontHighlightSmall")
    end

    y = addOverviewHeader(parent, "How To Read", y)
    for _, line in ipairs({
        "Higher assignment count means more pre-pull setup pressure.",
        "Higher mapped loot rows means the loot council board has more source data.",
        "Use the raid buttons above: selected color is left side, expanded color is right side.",
    }) do
        y = addOverviewLine(parent, line, y, "GameFontHighlightSmall")
    end
    frame.scrollChild:SetHeight(math.max(1200, math.abs(y) + 80))
end

function Addon:ShowPersonalPrepInFrame(options)
    options = options or {}
    local frame, parent, y = self:BeginMainTab("tools", "Personal Prep", 1000, self:MainRouteOptions("tools.personalprep", options))
    local x = 0
    local buttons = {
        { "Player Profile", function()
            local name = UnitName and UnitName("player") or nil
            if name then
                Addon:NavigateToRoute("memory.player", { playerName = name })
            end
        end, "expanded", 112 },
        { "Inspect Gear", function()
            local name = UnitName and UnitName("player") or nil
            if name and Addon.RequestRaidMemoryPlayerGearScan then
                local ok, message = Addon:RequestRaidMemoryPlayerGearScan(name)
                Addon:Print(message)
                Addon:NavigateToRoute("tools.personalprep", nil, { replace = true })
            end
        end, "selected", 104 },
        { "Settings", function() Addon:NavigateToRoute("tools.settings") end, "muted", 86 },
    }
    for _, data in ipairs(buttons) do
        local button = UI.Track(parent, UI.CreateButton(nil, parent, data[1], data[4], 24))
        button:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
        UI.SetButtonAccent(button, data[3])
        button:SetScript("OnClick", data[2])
        x = x + data[4] + 8
    end
    y = y - 44

    y = addOverviewHeader(parent, "Readiness", y)
    for _, line in ipairs(self.GetPersonalPrepLines and self:GetPersonalPrepLines(18) or { "Personal prep is not available." }) do
        if line == "" then
            y = y - 10
        else
            y = addOverviewLine(parent, line, y, "GameFontHighlightSmall")
        end
    end
    frame.scrollChild:SetHeight(math.max(1000, math.abs(y) + 80))
end

local function normalizedSearch(value)
    return tostring(value or ""):lower():gsub("%s+", " ")
end

local function addQuickResult(results, label, detail, routeId, params, state)
    table.insert(results, {
        label = label,
        detail = detail,
        routeId = routeId,
        params = params,
        state = state,
    })
end

function Addon:GetQuickJumpResults(query, limit)
    local needle = normalizedSearch(query)
    local results = {}
    if needle == "" then
        addQuickResult(results, "Raid Encyclopedia", "Browse all raids.", "raids.home", nil, "expanded")
        addQuickResult(results, "Raid Memory", "Roster, loot, players, and reports.", "memory.home", nil, "selected")
        addQuickResult(results, "Raid Comp", "Current roster utility and boss requirement coverage.", "tools.comp", nil, "selected")
        addQuickResult(results, "Raid Readiness", "One score before pulling.", "tools.readiness", nil, "selected")
        addQuickResult(results, "Raid Command Mode", "Officer command screen for current boss.", "tools.commandmode", nil, "selected")
        addQuickResult(results, "Between-Pull Commander", "Next-pull fix list after wipe/kill.", "tools.commander", nil, "danger")
        addQuickResult(results, "Loot Browser", "Atlas-style raid loot icons.", "tools.lootbrowser", nil, "expanded")
        addQuickResult(results, "Gear Audit", "Player gear score and item audit.", "tools.gearaudit", nil, "selected")
        addQuickResult(results, "Raid Night Checklist", "Automated pre-pull officer checklist.", "tools.checklist", nil, "selected")
        addQuickResult(results, "Who Needs This?", "Rank item need with wishlist, history, and reliability.", "tools.whoneeds", nil, "expanded")
        addQuickResult(results, "Roster Snapshot Diff", "Current/latest roster compared to previous raid.", "tools.rosterdiff", nil, "selected")
        addQuickResult(results, "Data Confidence", "Evidence badges for bosses, items, and players.", "tools.confidence", nil, "selected")
        addQuickResult(results, "Live Ops Board", "Dense live raid operations board.", "tools.opsboard", nil, "selected")
        addQuickResult(results, "Loot Council Session", "Current drop decision workflow.", "tools.lootsession", nil, "expanded")
        addQuickResult(results, "Progression Weakness", "Wipe, boss, assignment, and QA pain points.", "tools.weakness", nil, "danger")
        addQuickResult(results, "Raid Recap Scorecard", "Post-raid scorecard.", "tools.scorecard", nil, "selected")
        addQuickResult(results, "Ready Check Memory", "Failed/no-response ready-check history.", "tools.readymemory", nil, "danger")
        addQuickResult(results, "Buff Compliance", "Visible raid buff snapshots.", "tools.buffhistory", nil, "selected")
        addQuickResult(results, "Death Chain Analyzer", "Recent damage chain before deaths.", "tools.deathchain", nil, "danger")
        addQuickResult(results, "Cooldown Ledger", "Planned and detected cooldown usage.", "tools.cooldowns", nil, "selected")
        addQuickResult(results, "Trash Route Coach", "Raid trash notes and route warnings.", "tools.trashroute", nil, "expanded")
        addQuickResult(results, "Pull Discipline", "Break timer and between-pull pacing.", "tools.pulldiscipline", nil, "selected")
        addQuickResult(results, "Strategy Approval", "Approved tactics and drift detection.", "tools.strategyapproval", nil, "expanded")
        addQuickResult(results, "Signup Forecast", "Roster signup import and coverage forecast.", "tools.signupforecast", nil, "selected")
        addQuickResult(results, "Player Improvement", "Player trend timeline.", "tools.improvement", nil, "expanded")
        addQuickResult(results, "Boss Farm Status", "Progression/farm/skip status.", "tools.farmstatus", nil, "selected")
        addQuickResult(results, "Loot Economy", "Attendance-adjusted loot fairness.", "tools.looteconomy", nil, "expanded")
        addQuickResult(results, "Boss QA Checklist", "Strict per-boss data QA checklist.", "tools.bossqachecklist", nil, "danger")
        addQuickResult(results, "Officer Dashboard", "Unified officer summary.", "tools.officerdashboard", nil, "selected")
        addQuickResult(results, "Smart TODO", "Prioritized officer actions.", "tools.smarttodo", nil, "danger")
        addQuickResult(results, "Raid Completeness", "Per-raid data completeness score.", "tools.raidcompleteness", nil, "expanded")
        addQuickResult(results, "Officer Pack v2", "Full officer import/export.", "tools.officerpackv2", nil, "expanded")
        addQuickResult(results, "Trust Score v2", "Explainable player trust score.", "tools.trustv2", nil, "selected")
        addQuickResult(results, "Raid Night Timeline", "Chronological recorded raid timeline.", "tools.raidtimeline", nil, "expanded")
        addQuickResult(results, "Roster Churn", "New and missing player detector.", "tools.rosterchurn", nil, "selected")
        addQuickResult(results, "Wishlist Conflicts", "Contested loot wishlist finder.", "tools.wishlistconflicts", nil, "danger")
        addQuickResult(results, "Auto Raid Recap", "Generated post-raid recap.", "tools.autorecap", nil, "selected")
        addQuickResult(results, "Confidence Gate", "Pull/hold boss gate.", "tools.confidencegate", nil, "danger")
        addQuickResult(results, "Officer Annotations", "Context notes for bosses, players, loot, and decisions.", "tools.annotations", nil, "expanded")
        addQuickResult(results, "Navigation Hub", "Grouped UX hub.", "tools.navhub", nil, "selected")
        addQuickResult(results, "Route Smoke Test", "Render major routes and report Lua errors.", "tools.routesmoke", nil, "danger")
        addQuickResult(results, "Import Preview", "Preview Officer Pack v2 changes.", "tools.importpreview", nil, "expanded")
        addQuickResult(results, "Saved Data Size", "Saved-variable size and pruning.", "tools.datasize", nil, "selected")
        addQuickResult(results, "Raid Night Lock", "Focused live raid route set.", "tools.raidlock", nil, "selected")
        addQuickResult(results, "Gargul Correlation", "Gargul awards matched to rolls.", "tools.gargulcorrelation", nil, "expanded")
        addQuickResult(results, "Bench Rotation", "Fair sit candidates.", "tools.benchoptimizer", nil, "expanded")
        addQuickResult(results, "Strategy History", "Pull outcomes grouped by strategy.", "tools.strategyhistory", nil, "selected")
        addQuickResult(results, "Absence Streaks", "Attendance and missed-raid streaks.", "tools.absencestreaks", nil, "danger")
        addQuickResult(results, "Wishlist Aging", "Stale wishlist entries.", "tools.wishlistaging", nil, "selected")
        addQuickResult(results, "Evidence v2", "Strict boss evidence scoring.", "tools.evidencev2", nil, "danger")
        addQuickResult(results, "Officer Changelog", "In-game officer audit trail.", "tools.changelog", nil, "expanded")
        addQuickResult(results, "Command Favorites", "Reusable route shortcut slots.", "tools.commandfavorites", nil, "selected")
        addQuickResult(results, "Raid Autopilot", "Step-by-step live raid flow.", "tools.raidautopilot", nil, "selected")
        addQuickResult(results, "Roster Health", "Warnings, absences, bench, and no-loot pressure.", "tools.rosterhealth", nil, "danger")
        addQuickResult(results, "Live Boss Callouts", "Compact boss callout board.", "tools.calloutboard", nil, "selected")
        addQuickResult(results, "Loot Drama Prevention", "Hoverable loot decision safety.", "tools.lootdrama", nil, "danger")
        addQuickResult(results, "Gear Changes", "Hoverable gear snapshot changes.", "tools.gearchanges", nil, "expanded")
        addQuickResult(results, "Data Fix Queue", "QA, evidence, smoke, and storage queue.", "tools.datafixqueue", nil, "danger")
        addQuickResult(results, "Timeline Replay", "Replay a recorded raid timeline.", "tools.timelinereplay", nil, "expanded")
        addQuickResult(results, "Command Queue", "Merged next-action officer feed.", "tools.commandqueue", nil, "danger")
        addQuickResult(results, "Item Adoption", "Won items equipped or still pending.", "tools.itemadoption", nil, "selected")
        addQuickResult(results, "Timer Accuracy Audit", "Boss-mod timer mapping QA.", "tools.timeraudit", nil, "danger")
        addQuickResult(results, "Pull Snapshot", "Save pull-ready setup snapshots.", "tools.pullready", nil, "selected")
        addQuickResult(results, "Loot Receipt", "Audit loot decision reasons.", "tools.lootreceipt", nil, "expanded")
        addQuickResult(results, "Reliability Trend", "Player reliability over raids.", "tools.reliabilitytrend", nil, "selected")
        addQuickResult(results, "Farm Drift", "Farm status vs wipe history.", "tools.farmdrift", nil, "danger")
        addQuickResult(results, "Raid Pace", "Clear-time pacing coach.", "tools.raidpace", nil, "selected")
        addQuickResult(results, "Note Templates", "Reusable officer note text.", "tools.notetemplates", nil, "expanded")
        addQuickResult(results, "Session Compare", "Compare two recorded raids.", "tools.sessioncompare", nil, "expanded")
        addQuickResult(results, "Assignment Quality", "Assignment memory coverage.", "tools.assignmentquality", nil, "danger")
        addQuickResult(results, "Raid Health", "Single raid operations health score.", "tools.raidhealth", nil, "selected")
        addQuickResult(results, "Enhancement Names", "Resolve enchant and gem IDs.", "tools.enhancements", nil, "selected")
        addQuickResult(results, "Resolved Queue", "Work generated officer queue rows.", "tools.resolvedqueue", nil, "expanded")
        addQuickResult(results, "Boss Assignments V2", "Per-phase and actor assignment planning.", "tools.assignv2", nil, "danger")
        addQuickResult(results, "Loot Atlas V2", "Filtered hoverable loot atlas.", "tools.lootatlasv2", nil, "selected")
        addQuickResult(results, "Player Filters", "Player profile by raid scope.", "tools.playerfilters", nil, "expanded")
        addQuickResult(results, "Review Inbox", "Post-raid follow-up inbox.", "tools.reviewinbox", nil, "danger")
        addQuickResult(results, "Decision History", "Officer decision timeline.", "tools.decisionhistory", nil, "expanded")
        addQuickResult(results, "Progression Readiness", "Boss progression readiness score.", "tools.progressionready", nil, "danger")
        addQuickResult(results, "Data Freshness", "Generated data age and pressure.", "tools.datafreshness", nil, "selected")
        addQuickResult(results, "Role Cheat Sheet", "Class and role boss jobs.", "tools.rolecheatsheet", nil, "selected")
        addQuickResult(results, "Export Variants", "Discord, CSV, attendance, loot exports.", "tools.exportvariants", nil, "expanded")
        addQuickResult(results, "SavedVariables Guard", "Storage guard and pruning.", "tools.svguard", nil, "selected")
        addQuickResult(results, "Boss Data Score", "Strict per-boss completeness score.", "tools.bossdatascore", nil, "danger")
        addQuickResult(results, "BiS Intelligence", "Wishlist upgrades, adoption, and raid source intel.", "tools.bisintel", nil, "selected")
        addQuickResult(results, "Loot Council V2", "Live epic item council card.", "tools.lootcouncilv2", nil, "selected")
        addQuickResult(results, "Timeline V2", "Merged recorded raid timeline.", "tools.timelinev2", nil, "expanded")
        addQuickResult(results, "Risk Radar", "Merged player risk radar.", "tools.riskradar", nil, "danger")
        addQuickResult(results, "Assignment Ack", "Assignment confirmations.", "tools.assignmentack", nil, "selected")
        addQuickResult(results, "Phase Checklist", "Per-phase pull checklist.", "tools.phasechecklist", nil, "selected")
        addQuickResult(results, "Role Sheet V2", "Combined role job sheet.", "tools.rolecheatsheetv2", nil, "selected")
        addQuickResult(results, "Repair Inbox", "Data repair inbox.", "tools.repairinbox", nil, "danger")
        addQuickResult(results, "Sync v3", "Officer sync with acknowledgements and notes.", "tools.syncv3", nil, "expanded")
        addQuickResult(results, "Compact Mode", "Compact live raid overlays.", "tools.compactmode", nil, "selected")
        addQuickResult(results, "Demo Harness", "Seed and smoke-test sandbox data.", "tools.demoharness", nil, "muted")
        addQuickResult(results, "Role Home Mode", "Role-based first-screen priorities.", "tools.rolemode", nil, "selected")
        addQuickResult(results, "Pull Readiness Broadcast", "Send blocker/ack/risk/data summary.", "tools.pullbroadcast", nil, "selected")
        addQuickResult(results, "Observed Guide Reality", "Guide timing/damage versus observed pulls.", "tools.guidereality", nil, "danger")
        addQuickResult(results, "Sync v3 Privacy", "Public, Officer, Private export scopes.", "tools.syncprivacy", nil, "expanded")
        addQuickResult(results, "Raid Error Watchdog", "Lua, route, cache, and model diagnostics.", "tools.watchdog", nil, "danger")
        addQuickResult(results, "Fix First", "Single ranked next-fix list.", "tools.fixfirst", nil, "danger")
        addQuickResult(results, "Personal Weakness Coach", "Repeated mechanic coaching by player.", "tools.personalcoach", nil, "danger")
        addQuickResult(results, "Loot Trade Safety", "Gargul trade context and receipt guard.", "tools.tradesafety", nil, "danger")
        addQuickResult(results, "Raid Lead Voice Script", "Short pre-pull callout lines.", "tools.voicescript", nil, "selected")
        addQuickResult(results, "First-Run Demo Tour", "Sandbox walkthrough for major flows.", "tools.demotour", nil, "expanded")
        addQuickResult(results, "Full In-Game QA", "Smoke, regression, auto-fix, profiler, sync, and storage.", "tools.qadashboard", nil, "danger")
        addQuickResult(results, "Encounter Regression", "Boss data and route coverage simulator.", "tools.regression", nil, "danger")
        addQuickResult(results, "Boss Data Auto-Fix", "Observed data gap suggestions.", "tools.autofix", nil, "selected")
        addQuickResult(results, "Assignment Whiteboard", "Editable owner board.", "tools.whiteboard", nil, "expanded")
        addQuickResult(results, "Raid Night Mode", "One-switch live raid operating mode.", "tools.raidnightmode", nil, "selected")
        addQuickResult(results, "Sync Pack Diff", "Checksum and preview imports.", "tools.syncdiff", nil, "expanded")
        addQuickResult(results, "Wishlist Templates", "Class/spec starter wishlists.", "tools.wishlisttemplates", nil, "expanded")
        addQuickResult(results, "Loot Drama V2", "Council, social, receipt, and trade guard.", "tools.lootdrama2", nil, "danger")
        addQuickResult(results, "Performance Profiler", "Route, event, watchdog, and storage counters.", "tools.profiler", nil, "selected")
        addQuickResult(results, "Social Memory", "Evidence-based player memory.", "tools.socialmemory", nil, "danger")
        addQuickResult(results, "Live Recorder Capture Goals", "Missing evidence for spell IDs, timing, damage, actors, and phases.", "tools.capturegoals", nil, "danger")
        addQuickResult(results, "Observed Timer Calibration", "Guide timing compared to recorded pull evidence.", "tools.timercalibration", nil, "danger")
        addQuickResult(results, "Wipe Root Causes", "Classify wipes from deaths, avoidable hits, and assignments.", "tools.wipecauses", nil, "danger")
        addQuickResult(results, "Next 30 Seconds", "Compact live raid-lead call board.", "tools.nextthirty", nil, "selected")
        addQuickResult(results, "Assignment Conflict Detector", "Missing owners, overloads, duplicate backups, and declined acks.", "tools.assignmentconflicts", nil, "danger")
        addQuickResult(results, "Ideal vs Real Pull", "Guide timing compared with latest recorded pull.", "tools.pullreality", nil, "danger")
        addQuickResult(results, "Best Kill Replay", "Cleanest local kill target.", "tools.bestkill", nil, "expanded")
        addQuickResult(results, "Consumable Buff Truth", "Consumables and latest buff snapshot.", "tools.bufftruth", nil, "selected")
        addQuickResult(results, "Mechanic Failure Ownership", "Map failures to owners.", "tools.failureowners", nil, "danger")
        addQuickResult(results, "Pull Readiness Auto-Gate", "Merged pull, review, or hold verdict.", "tools.pullgate", nil, "danger")
        addQuickResult(results, "Raid Lead Timeline Overlay", "Draggable live lead overlay.", "tools.leadtimeline", nil, "selected")
        addQuickResult(results, "Loot Upgrade Preview", "Hoverable item upgrade preview.", "tools.lootupgradepreview", nil, "selected")
        addQuickResult(results, "Boss Data Source Audit", "Spell, timing, damage, icon, log, and edit audit.", "tools.sourceaudit", nil, "danger")
        addQuickResult(results, "Raid Night Autopilot v2", "Step-by-step live raid flow.", "tools.autopilotv2", nil, "selected")
        addQuickResult(results, "Perfect UX Suite", "High-value raid operating-system hub.", "tools.perfectux", nil, "selected")
        addQuickResult(results, "Raid Lockout Planner", "Saved-instance and roster evidence.", "tools.lockoutplanner", nil, "selected")
        addQuickResult(results, "First-Time Raider Assistant", "New and low-history raider briefing.", "tools.firsttimeraiders", nil, "danger")
        addQuickResult(results, "Boss Data Diff Review", "Review local boss edits and auto-fix suggestions.", "tools.datadiffreview", nil, "selected")
        addQuickResult(results, "External Export Helpers", "MRT, WeakAura source, assignment, and raid-report snippets.", "tools.externalexports", nil, "expanded")
        addQuickResult(results, "Readiness Inspection Queue", "Queue stale or missing gear inspections.", "tools.inspectqueue", nil, "danger")
        addQuickResult(results, "Mechanic Ownership Matrix", "Owner and backup matrix for mechanics.", "tools.ownershipmatrix", nil, "danger")
        addQuickResult(results, "Boss Farm Automation", "Infer boss farm status from local evidence.", "tools.farmautomation", nil, "selected")
        addQuickResult(results, "Post-Raid Improvement Pack", "Per-player post-raid follow-up pack.", "tools.improvementpack", nil, "danger")
        addQuickResult(results, "Raid Night Plan", "Tonight's raid target and boss order.", "tools.raidplan", nil, "expanded")
        addQuickResult(results, "Post-Raid Coach", "After-action review from the latest recorded raid.", "tools.postraid", nil, "danger")
        addQuickResult(results, "Command Palette", "One-screen command and navigation launcher.", "tools.palette", nil, "selected")
        addQuickResult(results, "Tools", "Health, settings, diagnostics, and validation.", "tools.home", nil, "muted")
        return results
    end

    local function matches(...)
        for index = 1, select("#", ...) do
            local value = normalizedSearch(select(index, ...))
            if value ~= "" and value:find(needle, 1, true) then
                return true
            end
        end
        return false
    end

    for _, raidId in ipairs(self.raidOrder or {}) do
        local raid = self.raids and self.raids[raidId]
        if raid and matches(raid.name, raid.shortName, raidId) then
            addQuickResult(results, raid.name, "Raid overview", "raid.detail", { raidId = raidId }, "expanded")
        end
    end
    for _, encounter in ipairs(self.encounterOrder or {}) do
        local boss = type(encounter) == "table" and encounter or self:GetEncounter(encounter)
        if boss and matches(boss.name, boss.key, boss.raidName) then
            addQuickResult(results, boss.name, tostring(boss.raidName or "Boss guide"), "boss.guide", { encounterId = boss.id, section = "overview" }, "selected")
        end
    end
    if self.GetRaidMemoryReliabilityRows then
        for _, player in ipairs(self:GetRaidMemoryReliabilityRows(120)) do
            if matches(player.playerName, player.displayName, player.playerKey) then
                addQuickResult(results, tostring(player.displayName or player.playerName), "Player profile / loot " .. tostring(player.lootCount or 0), "memory.player", { playerName = player.playerName }, player.tag == "toxic" and "danger" or nil)
            end
        end
    end
    if self.GetRaidMemorySessions then
        for _, session in ipairs(self:GetRaidMemorySessions(40)) do
            local started = session.startedAt and date and date("%Y-%m-%d", session.startedAt) or tostring(session.startedAt or "")
            if matches(session.instanceName, session.raidId, started) then
                addQuickResult(results, started .. " " .. tostring(session.instanceName or "Recorded raid"), "Recorded raid detail", "memory.session", { sessionId = session.id }, "expanded")
            end
        end
    end
    if self.lootByItemId then
        for itemId, intel in pairs(self.lootByItemId) do
            if matches(tostring(itemId), intel.name) then
                addQuickResult(results, tostring(intel.name or itemId), "Loot item " .. tostring(itemId), "memory.loot", { itemId = itemId }, "selected")
                addQuickResult(results, "Loot Priority: " .. tostring(intel.name or itemId), "Decision helper for item " .. tostring(itemId), "tools.lootpriority", { itemId = itemId }, "expanded")
                addQuickResult(results, "Loot Decision: " .. tostring(intel.name or itemId), "Icon card for item " .. tostring(itemId), "tools.lootdecision", { itemId = itemId }, "selected")
                addQuickResult(results, "Loot Council V2: " .. tostring(intel.name or itemId), "Live council view for item " .. tostring(itemId), "tools.lootcouncilv2", { itemId = itemId }, "selected")
                addQuickResult(results, "Loot Drama V2: " .. tostring(intel.name or itemId), "Council/social/receipt guard for item " .. tostring(itemId), "tools.lootdrama2", { itemId = itemId }, "danger")
                addQuickResult(results, "Loot History: " .. tostring(intel.name or itemId), "Winner timeline for item " .. tostring(itemId), "tools.loothistory", { itemId = itemId }, "expanded")
            end
        end
    end

    for _, tool in ipairs({
        { "Wishlist", "Soft reserves and wanted loot.", "memory.wishlist", "wishlist soft reserve reserve" },
        { "Loot Council", "Raid loot board, wishlists, winners, RNG.", "memory.council", "loot council soft reserve rng winners" },
        { "Player Warnings", "Tagged players in your latest raid.", "memory.warnings", "warning toxic avoid tagged players" },
        { "Attendance", "Raid calendar and attendance matrix.", "memory.attendance", "attendance calendar raid dates absences misses" },
        { "Raid Intel", "Roster compare and reliability.", "memory.intel", "intel reliability attendance fairness" },
        { "Reports", "Raid export.", "memory.export", "report export raidexport" },
        { "Command Palette", "One-screen command and navigation launcher.", "tools.palette", "command palette launcher action" },
        { "Loot Desk", "Loot council, Atlas icons, Gargul, receipts, wishlist pressure, and RNG in one workflow.", "tools.lootdesk", "loot desk hub council atlas icon gargul receipt wishlist rng" },
        { "Roster Hub", "Roster, attendance, player risk, tags, gear, and reliability in one workflow.", "tools.rosterhub", "roster hub player attendance toxic tags gear reliability" },
        { "Raid Review Hub", "Recorded raids, timelines, scorecards, loot winners, no-loot players, and exports.", "tools.reviewhub", "review hub recorded raid timeline scorecard loot no loot export" },
        { "Pull Prep Hub", "Assignments, readiness, pull gates, callouts, buffs, cooldowns, and replay.", "tools.pullprephub", "pull prep hub boss assignments readiness gate callout replay" },
        { "Data QA Hub", "Repair inbox, boss score, source audit, smoke test, watchdog, and storage.", "tools.dataqahub", "data qa hub repair boss score source audit smoke watchdog storage" },
        { "Health Check", "Addon health.", "tools.health", "health check diagnostic" },
        { "Settings", "Settings and accessibility.", "tools.settings", "settings options accessibility" },
        { "Live Raid", "Current raid dashboard.", "live.dashboard", "live current raid dashboard now" },
        { "Data Quality", "Boss data gaps and validation priorities.", "tools.quality", "quality audit data gaps boss validation" },
        { "Compare", "Raid and guide comparison.", "tools.compare", "compare raid boss mechanics" },
        { "Personal Prep", "Character readiness and gear snapshot.", "tools.personalprep", "personal prep gear enchant gems readiness" },
        { "Timeline", "Raid-lead boss timeline.", "tools.timeline", "timeline phase raid lead pull plan" },
        { "Pull Replay", "Recent pull damage/death replay.", "tools.pullreplay", "pull replay wipe deaths damage timeline" },
        { "Assignment Suggestions", "Missing assignment coverage and templates.", "tools.assignsuggest", "assignment suggestions templates coverage" },
        { "Smart Assignment Diff", "Template/current assignment comparison.", "tools.assignmentdiff", "assignment diff template current missing coverage" },
        { "Raid Readiness", "One score before pulling.", "tools.readiness", "raid readiness score ready check prep consumables assignments" },
        { "Raid Command Mode", "Officer command screen.", "tools.commandmode", "raid command mode officer current boss risk timers loot" },
        { "Between-Pull Commander", "After wipe/kill next action list.", "tools.commander", "between pull commander wipe kill next fix" },
        { "Officer Announce", "Raid chat scripts and announcements.", "tools.announcer", "officer announce raid warning script assignments loot" },
        { "Raid Comp", "Current roster utility and boss requirement coverage.", "tools.comp", "raid comp analyzer roster class utility boss requirements" },
        { "Assignment Autofill", "Draft boss assignments from roster and templates.", "tools.autofill", "assignment autofill auto roster template slots" },
        { "Raid Night Plan", "Tonight's raid target, boss order, and officer note.", "tools.raidplan", "raid night plan boss order officer note" },
        { "Mistake Heatmap", "Repeated death and damage patterns.", "tools.heatmap", "mistake heatmap death damage pull history coaching" },
        { "Loot Priority", "Wishlist, owners, rates, RNG, and fairness.", "tools.lootpriority", "loot priority helper wishlist owners drop rate rng fairness" },
        { "Loot Browser", "Atlas-style raid loot icon browser.", "tools.lootbrowser", "loot browser atlas icon raid boss item grid" },
        { "Loot Decision", "Icon-first item decision card.", "tools.lootdecision", "loot decision icon atlas tooltip item card" },
        { "Loot History", "Item winner timeline.", "tools.loothistory", "loot history timeline item winners drops dates" },
        { "Upgrade Finder", "Player wishlist and won-not-equipped upgrades.", "tools.upgrades", "upgrade finder player wishlist gear won not equipped" },
        { "Gear Audit", "Player gear score, enchants, gems.", "tools.gearaudit", "gear audit score enchant gem latest known gear" },
        { "Core Raider Score", "Reliability and attendance ranking.", "tools.coreraiders", "core raider score reliability attendance loot consistency" },
        { "Boss Progression", "Boss kills, wipes, duration memory.", "tools.bossprogress", "boss progression memory kills wipes duration farm" },
        { "Mechanic Practice", "Boss alert drills and phase walkthroughs.", "tools.practice", "mechanic practice trainer drill boss alert phase" },
        { "Mechanic Accountability", "Repeat mistake accountability.", "tools.accountability", "mechanic accountability repeat mistakes deaths players" },
        { "Post-Raid Coach", "After-action latest raid review.", "tools.postraid", "post raid coach review no loot hardest boss heatmap" },
        { "Post-Raid Report", "Discord-ready raid report.", "tools.postreport", "post raid report export discord chat clear loot bosses" },
        { "Boss Data Editor", "Local boss guide correction notes.", "tools.dataeditor", "boss data editor correction timing damage tactic model note" },
        { "Data Workbench", "Ranked boss data quality gaps.", "tools.workbench", "data quality workbench boss gaps loot templates validation" },
        { "Player Risk", "Roster risk tags and gear warnings.", "tools.risk", "player risk toxic avoid reliability gear overlay" },
        { "Boss Mastery", "Personal mechanic learning.", "tools.mastery", "boss mastery learning mistakes practice" },
        { "Live Timeline Bar", "Persistent boss timer strip.", "tools.timelinebar", "live timeline bar dbm bigwigs timers" },
        { "Officer Sync Pack", "Share operations pack.", "tools.syncpack", "officer sync pack export import assignments validation boss edits" },
        { "Inspect Cache Resolver", "Item and gem cache refresh.", "tools.cache", "inspect cache resolver item gem icon tooltip gear" },
        { "Officer Notes", "Private player and boss notes.", "tools.officernotes", "officer notes player boss private note" },
        { "Player Comparison", "Compare reliability, attendance, loot, tags, notes, and latest gear.", "tools.playercompare", "player comparison compare players reliability attendance loot gear tags notes" },
        { "Roster Snapshot Diff", "Compare current and previous raid rosters.", "tools.rosterdiff", "roster snapshot diff compare current previous new missing tagged players" },
        { "Who Needs This?", "Rank item need for loot council.", "tools.whoneeds", "who needs this item loot wishlist winners equipped reliability" },
        { "Data Confidence", "Inspect evidence strength for boss, item, or player data.", "tools.confidence", "data confidence evidence badge boss item player audit source cache" },
        { "Import/Export Presets", "Move plans, assignments, validation, and notes.", "tools.presets", "preset import export plan assignments validation notes" },
        { "Raid Night Checklist", "Automated pre-pull officer checklist.", "tools.checklist", "raid night checklist prepull automation readiness roster cache assignments confidence" },
        { "Live Ops Board", "Dense live raid operations board.", "tools.opsboard", "live ops board current raid operation warning loot next pull officer" },
        { "Assignment Accountability", "Assignment results against pull signals.", "tools.assignaccount", "assignment accountability assigned players avoidable deaths pull replay" },
        { "Loot Council Session", "Current drop decision workflow.", "tools.lootsession", "loot council session current drop decision wishlist fairness winner history" },
        { "Standby Fairness", "Bench and standby fairness.", "tools.standby", "standby bench fairness available attendance loot" },
        { "Progression Weakness", "Progression weakness dashboard.", "tools.weakness", "progression weakness wipe boss attempts assignment data qa" },
        { "Role One-Pager", "Role-specific boss page.", "tools.rolepager", "role one pager tank healer melee ranged boss job" },
        { "Raid Start Auto-Scan", "Auto-scan roster and warnings on raid entry.", "tools.autoscan", "raid start auto scan roster cache warning entering instance" },
        { "Wishlist Coverage", "Wanted drops by raid and boss.", "tools.wishlistcoverage", "wishlist coverage wanted drops bosses value loot" },
        { "Officer Notes Everywhere", "Surface missing notes for context.", "tools.notesurface", "officer notes everywhere current boss tagged players missing note" },
        { "Encounter QA Mode", "Encounter data QA.", "tools.encounterqa", "encounter qa audit data phase loot validation model" },
        { "Raid Recap Scorecard", "Post-raid scorecard.", "tools.scorecard", "raid recap scorecard clear time attempts loot no loot" },
        { "Notification Rules", "Configure raid notifications.", "tools.notifications", "notification rules toxic wished item assignment cache recorder plan" },
        { "Ready Check Memory", "Failed/no-response ready-check history.", "tools.readymemory", "ready check memory afk no response not ready pull" },
        { "Buff Compliance", "Visible raid buff snapshots.", "tools.buffhistory", "buff compliance flask elixir food scroll weapon oil consumable history" },
        { "Death Chain Analyzer", "Damage chain before deaths.", "tools.deathchain", "death chain analyzer recent damage killed deaths avoidable last hits" },
        { "Cooldown Ledger", "Planned and detected cooldown usage.", "tools.cooldowns", "cooldown ledger bloodlust heroism shield wall innervate rebirth plan used" },
        { "Trash Route Coach", "Raid trash notes and route warnings.", "tools.trashroute", "trash route coach pack cc kill priority patrol skips gauntlet" },
        { "Pull Discipline", "Break timer and between-pull pacing.", "tools.pulldiscipline", "pull discipline break timer between pull gap downtime pacing delay" },
        { "Strategy Approval", "Approved tactics and drift detection.", "tools.strategyapproval", "strategy approval officer approved version diff tactic assignment notes" },
        { "Signup Forecast", "Roster signup import and coverage forecast.", "tools.signupforecast", "signup forecast sign up roster import attendance predict class role coverage" },
        { "Player Improvement", "Player trend timeline.", "tools.improvement", "player improvement timeline deaths avoidable attendance loot trend progress" },
        { "Boss Farm Status", "Progression/farm/skip status.", "tools.farmstatus", "boss farm status progression unstable farm skip clear" },
        { "Loot Economy", "Attendance-adjusted loot fairness.", "tools.looteconomy", "loot economy fairness attendance reward no loot over rewarded distribution" },
        { "Boss QA Checklist", "Strict per-boss data QA checklist.", "tools.bossqachecklist", "boss qa checklist spell ids role text damage phases loot validation strict" },
        { "Officer Dashboard", "Unified officer summary.", "tools.officerdashboard", "officer dashboard unified summary todo warnings readiness data loot pacing" },
        { "Smart TODO", "Prioritized officer action list.", "tools.smarttodo", "smart todo priority action assignment readiness strategy data buffs loot" },
        { "Raid Completeness", "Per-raid data completeness score.", "tools.raidcompleteness", "raid completeness score boss qa loot validation strategy data coverage" },
        { "Officer Pack v2", "Full officer import/export.", "tools.officerpackv2", "officer pack v2 import export share cooldown annotations signup farm status" },
        { "Trust Score v2", "Explainable player trust score.", "tools.trustv2", "trust score v2 player reliability attendance tags ready deaths rolls gear" },
        { "Raid Night Timeline", "Chronological recorded raid timeline.", "tools.raidtimeline", "raid night timeline chronology clear bosses loot pacing events" },
        { "Roster Churn", "New and missing player detector.", "tools.rosterchurn", "roster churn detector new missing no loot previous raid" },
        { "Wishlist Conflicts", "Contested loot wishlist finder.", "tools.wishlistconflicts", "wishlist conflict finder contested loot owners winners wanted item" },
        { "Auto Raid Recap", "Generated post-raid recap.", "tools.autorecap", "auto generated raid recap post report summary next week" },
        { "Confidence Gate", "Pull/hold boss gate.", "tools.confidencegate", "encounter confidence gate pull hold review ready blocker" },
        { "Officer Annotations", "Context notes for bosses, players, loot, and decisions.", "tools.annotations", "officer annotation layer notes boss player loot raid decision" },
        { "Navigation Hub", "Grouped UX hub.", "tools.navhub", "navigation hub ux cleanup route grouped workflows" },
        { "Route Smoke Test", "Render major routes and report Lua errors.", "tools.routesmoke", "route smoke test selftest navigation lua error render page" },
        { "Import Preview", "Preview Officer Pack v2 changes.", "tools.importpreview", "import preview diff officer pack v2 compare changes" },
        { "Saved Data Size", "Saved-variable size and pruning.", "tools.datasize", "saved data size variables prune storage memory inspector" },
        { "Raid Night Lock", "Focused live raid route set.", "tools.raidlock", "raid night lock focus live routes mode" },
        { "Gargul Correlation", "Gargul awards matched to rolls.", "tools.gargulcorrelation", "gargul correlation award roll loot match import" },
        { "Bench Rotation", "Fair sit candidates.", "tools.benchoptimizer", "bench rotation optimizer standby sit fairness attendance loot" },
        { "Strategy History", "Pull outcomes grouped by strategy.", "tools.strategyhistory", "strategy history boss pull tactic snapshot kills wipes" },
        { "Absence Streaks", "Attendance and missed-raid streaks.", "tools.absencestreaks", "absence streak missed raid attendance roster player" },
        { "Wishlist Aging", "Stale wishlist entries.", "tools.wishlistaging", "wishlist aging stale confirm soft reserve old wish" },
        { "Evidence v2", "Strict boss evidence scoring.", "tools.evidencev2", "evidence v2 badge boss validation observed spell loot score" },
        { "Officer Changelog", "In-game officer audit trail.", "tools.changelog", "officer changelog audit changes import annotation prune" },
        { "Command Favorites", "Reusable route shortcut slots.", "tools.commandfavorites", "command favorites shortcut route slash slots" },
        { "Raid Autopilot", "Step-by-step live raid flow.", "tools.raidautopilot", "raid flow autopilot live raid lead sequence lock roster pull loot recap" },
        { "Loot Decision Queue", "Capture fresh awards without opening a dialog.", "tools.autolootdecision", "loot decision queue gargul award current drop icon" },
        { "Strategy Versions", "Save and compare strategy snapshots.", "tools.strategyversions", "strategy versions snapshot save compare drift assignments notes" },
        { "Roster Health", "Warnings, absences, bench, and no-loot pressure.", "tools.rosterhealth", "roster health warnings absence bench no loot pressure toxic gear" },
        { "Gear Changes", "Hoverable latest-known gear changes.", "tools.gearchanges", "gear changes latest known gear history hover item snapshot enchant gem" },
        { "Pull Autopsy", "Latest pull deaths and strategy evidence.", "tools.pullautopsy", "pull autopsy wipe death avoidable strategy replay boss" },
        { "Loot Drama Prevention", "Hoverable loot decision safety.", "tools.lootdrama", "loot drama guard prevention item winner who needs wishlist council fairness" },
        { "Raid Split Planner", "Draft balanced raid splits.", "tools.raidplanner", "raid split planner groups roster balance loot tag class" },
        { "Officer Recap Writer", "Officer-facing recap and export lines.", "tools.officerrecap", "officer recap writer discord report no loot follow up" },
        { "Live Boss Callouts", "Compact boss callout board.", "tools.calloutboard", "live boss callout board timers mechanics guide ability raid warning" },
        { "Data Fix Queue", "QA, evidence, smoke, and storage queue.", "tools.datafixqueue", "data fix queue route smoke boss qa evidence completeness storage" },
        { "Timeline Replay", "Replay a recorded raid timeline.", "tools.timelinereplay", "timeline replay recorded raid first mob boss loot pacing" },
        { "Command Queue", "Merged next-action officer feed.", "tools.commandqueue", "command queue next action officer health pull gate loot pace data recap" },
        { "Item Adoption", "Won items equipped or still pending.", "tools.itemadoption", "item adoption won item equipped latest known gear pending upgrade" },
        { "Timer Accuracy Audit", "Boss-mod timer mapping QA.", "tools.timeraudit", "timer accuracy audit dbm bigwigs guide spell timing mapping" },
        { "Pull Snapshot", "Save pull-ready setup snapshots.", "tools.pullready", "pull ready snapshot export setup assignments strategy pre pull" },
        { "Loot Receipt", "Audit loot decision reasons.", "tools.lootreceipt", "loot receipt decision reason winner item audit council" },
        { "Reliability Trend", "Player reliability over raids.", "tools.reliabilitytrend", "reliability trend player attendance deaths rolls loot tags" },
        { "Farm Drift", "Farm status vs wipe history.", "tools.farmdrift", "farm drift boss progression unstable farm wipe pull history" },
        { "Raid Pace", "Clear-time pacing coach.", "tools.raidpace", "raid pace coach clear time first mob boss duration pull gaps" },
        { "Note Templates", "Reusable officer note text.", "tools.notetemplates", "officer note templates late left loot mechanic excellent gear" },
        { "Session Compare", "Compare two recorded raids.", "tools.sessioncompare", "session compare recorded raids duration loot attempts roster clear" },
        { "Assignment Quality", "Assignment memory coverage.", "tools.assignmentquality", "assignment quality memory coverage boss raid template assignments" },
        { "Raid Health", "Single raid operations health score.", "tools.raidhealth", "raid health score operations roster assignment loot data pace readiness" },
        { "Enhancement Names", "Resolve enchant and gem IDs.", "tools.enhancements", "enhancement names enchant gem resolver latest known gear id cache" },
        { "Resolved Queue", "Work generated officer queue rows.", "tools.resolvedqueue", "resolved queue officer done ignored followup command queue" },
        { "Boss Assignments V2", "Per-phase and actor assignment planning.", "tools.assignv2", "boss assignment v2 phase actor advisor weapon council assignment" },
        { "Loot Atlas V2", "Filtered hoverable loot atlas.", "tools.lootatlasv2", "loot atlas v2 hover icon phase token recipe weapon armor wanted rng filter" },
        { "Player Filters", "Player profile by raid scope.", "tools.playerfilters", "player profile filters raid tier date scope attendance loot deaths" },
        { "Review Inbox", "Post-raid follow-up inbox.", "tools.reviewinbox", "raid review inbox post raid followup loot no loot death adoption" },
        { "Decision History", "Officer decision timeline.", "tools.decisionhistory", "officer decision history timeline receipt annotation resolved queue changelog" },
        { "Progression Readiness", "Boss progression readiness score.", "tools.progressionready", "progression readiness boss score gate assignments timers qa pull evidence" },
        { "Data Freshness", "Generated data age and pressure.", "tools.datafreshness", "data freshness generated loot table source age data fix pressure" },
        { "Role Cheat Sheet", "Class and role boss jobs.", "tools.rolecheatsheet", "role cheat sheet class tank healer melee ranged special boss job" },
        { "Export Variants", "Discord, CSV, attendance, loot exports.", "tools.exportvariants", "export variants discord csv attendance loot report" },
        { "SavedVariables Guard", "Storage guard and pruning.", "tools.svguard", "savedvariables guard saved data size prune storage memory" },
        { "Boss Data Score", "Strict per-boss completeness score.", "tools.bossdatascore", "boss data score confidence completeness spell icon damage model phase actor loot assignment validation" },
        { "BiS Intelligence", "Wishlist upgrades, adoption, conflicts, and raid source intel.", "tools.bisintel", "bis wishlist intelligence upgrade adoption conflict source soft reserve" },
        { "Loot Council V2", "Live epic item council card.", "tools.lootcouncilv2", "loot council v2 live epic item icon tooltip winner receipt who needs" },
        { "Timeline V2", "Merged recorded raid timeline.", "tools.timelinev2", "timeline v2 replay pace scorecard boss attempts loot events" },
        { "Player Risk Radar", "Merged player risk radar.", "tools.riskradar", "risk radar toxic tags absence roster warning loot pressure" },
        { "Assignment Acknowledgements", "Assignment confirmations.", "tools.assignmentack", "assignment acknowledgement ack accepted declined pending confirmation" },
        { "Phase Pull Checklist", "Per-phase pull checklist.", "tools.phasechecklist", "phase pull checklist actors stage pre pull assignment ack" },
        { "Role Cheat Sheet V2", "Combined role job sheet.", "tools.rolecheatsheetv2", "role cheat sheet v2 class one pager boss jobs mechanics" },
        { "Data Repair Inbox", "Data repair inbox.", "tools.repairinbox", "data repair inbox confidence freshness smoke fix queue" },
        { "Officer Sync v3", "Officer sync with acknowledgements and notes.", "tools.syncv3", "officer sync v3 import export ack queue tags notes wishlists" },
        { "Compact Raid Mode", "Compact live raid overlays.", "tools.compactmode", "compact raid mode minimal context dock timeline risk overlay" },
        { "Demo Harness", "Seed and smoke-test sandbox data.", "tools.demoharness", "demo harness sandbox seed clear smoke test data" },
        { "Role Home Mode", "Role-based first-screen priorities.", "tools.rolemode", "role home mode raid leader loot master class lead raider first screen" },
        { "Pull Readiness Broadcast", "Send blocker/ack/risk/data summary.", "tools.pullbroadcast", "pull readiness broadcast chat assignments acknowledgements risk data loot" },
        { "Observed Guide Reality", "Guide timing/damage versus observed pulls.", "tools.guidereality", "observed guide reality combat log timing damage actual spell" },
        { "Sync v3 Privacy", "Public, Officer, Private export scopes.", "tools.syncprivacy", "sync privacy public officer private export scope safe share" },
        { "Raid Error Watchdog", "Lua, route, cache, and model diagnostics.", "tools.watchdog", "watchdog lua error blocked action route smoke item cache model load" },
        { "Fix First", "Single ranked next-fix list.", "tools.fixfirst", "fix first priority brain todo runtime loot players data" },
        { "Personal Weakness Coach", "Repeated mechanic coaching by player.", "tools.personalcoach", "personal weakness coach repeated mechanic death avoidable player" },
        { "Loot Trade Safety", "Gargul trade context and receipt guard.", "tools.tradesafety", "loot trade safety gargul recipient winners wishlist receipt" },
        { "Raid Lead Voice Script", "Short pre-pull callout lines.", "tools.voicescript", "raid lead voice script pre pull callout phase mechanic" },
        { "First-Run Demo Tour", "Sandbox walkthrough for major flows.", "tools.demotour", "first run demo tour sandbox walkthrough onboarding" },
        { "Full In-Game QA", "Smoke, regression, auto-fix, profiler, sync, and storage checks.", "tools.qadashboard", "full in game qa dashboard smoke regression auto fix profiler sync storage" },
        { "Encounter Regression", "Boss data and route coverage simulator.", "tools.regression", "encounter regression simulator boss data spell index phase actor loot model route" },
        { "Boss Data Auto-Fix", "Observed recorder and confidence suggestions.", "tools.autofix", "boss data auto fix recorder unknown spell npc confidence suggestion edit" },
        { "Assignment Whiteboard", "Editable phase, actor, and mechanic owner board.", "tools.whiteboard", "assignment whiteboard phase actor mechanic owner ack" },
        { "Raid Night Mode", "Compact live raid operating mode.", "tools.raidnightmode", "raid night mode compact lock roster gear command queue qa guard" },
        { "Sync Pack Diff", "Checksum and preview incoming Officer Sync packs.", "tools.syncdiff", "sync pack diff checksum preview import officer pack" },
        { "Wishlist Templates", "Class/spec starter wishlists from loot data.", "tools.wishlisttemplates", "wishlist templates bis class spec starter loot soft reserve" },
        { "Loot Drama V2", "Council, social memory, receipt, and trade guard.", "tools.lootdrama2", "loot drama v2 council social memory receipt trade safety item guard" },
        { "Performance Profiler", "Route, event, watchdog, and storage counters.", "tools.profiler", "performance profiler route event watchdog storage slow ui" },
        { "Social Memory", "Evidence-based player memory.", "tools.socialmemory", "social memory toxic avoid watch block evidence expiry player tag" },
        { "Live Recorder Capture Goals", "Missing boss evidence for recorder and data completion.", "tools.capturegoals", "live recorder capture goals missing spell id timing damage actor phase evidence" },
        { "Observed Timer Calibration", "Observed pull evidence compared with guide timing.", "tools.timercalibration", "observed timer calibration guide reality combat log timing cooldown" },
        { "Wipe Root Causes", "Classify wipe causes from recorded pull evidence.", "tools.wipecauses", "wipe root cause classifier deaths avoidable assignment early failure" },
        { "Next 30 Seconds", "Compact live raid-lead call board.", "tools.nextthirty", "next 30 seconds live call board timer owner voice" },
        { "Assignment Conflict Detector", "Missing owners, overloads, duplicate backups, and declined acknowledgements.", "tools.assignmentconflicts", "assignment conflict detector missing owner overload duplicate backup declined ack" },
        { "Ideal vs Real Pull", "Guide timing and damage compared with recorded pull evidence.", "tools.pullreality", "ideal real pull reality guide combat log timing damage latest" },
        { "Best Kill Replay", "Cleanest local kill replay target.", "tools.bestkill", "best kill replay clean pull duration deaths avoidable" },
        { "Consumable Buff Truth", "Consumables and buff snapshot prep panel.", "tools.bufftruth", "consumable buff truth flask elixir food scroll scan prepull" },
        { "Mechanic Failure Ownership", "Map avoidable hits and deaths to mechanic owners.", "tools.failureowners", "mechanic failure ownership owner backup avoidable death pull" },
        { "Pull Readiness Auto-Gate", "Merged pull hold review verdict.", "tools.pullgate", "pull readiness auto gate hold review ready blocker" },
        { "Raid Lead Timeline Overlay", "Draggable live overlay for gate, next calls, and owners.", "tools.leadtimeline", "raid lead timeline overlay draggable gate next call owner voice" },
        { "Healer Mana Monitor", "Live healer mana, last casts, and potion cooldown panel.", "tools.healermana", "healer mana monitor average low mana potion cooldown last spells cast healer panel" },
        { "Loot Upgrade Preview", "Hoverable item preview against wishlist winners and latest gear.", "tools.lootupgradepreview", "loot upgrade preview hover item gear wishlist winner source rng" },
        { "Boss Data Source Audit", "Audit spell IDs, timing, damage, icons, observed logs, and edits.", "tools.sourceaudit", "boss data source audit spell id timing damage icon observed log edit" },
        { "Raid Night Autopilot v2", "Step live raid flow from lock to loot and post raid.", "tools.autopilotv2", "raid night autopilot v2 live flow lock gate loot improvement" },
        { "Perfect UX Suite", "High-value raid operating-system hub.", "tools.perfectux", "perfect ux suite raid operating system lockout first time calibration report loot fairness" },
        { "Raid Lockout Planner", "Saved-instance and roster evidence.", "tools.lockoutplanner", "raid lockout planner saved instance id roster attendance lockout" },
        { "First-Time Raider Assistant", "New and low-history raider briefing.", "tools.firsttimeraiders", "first time raider new player low history briefing loot role danger" },
        { "Boss Data Diff Review", "Review boss edits and auto-fix suggestions.", "tools.datadiffreview", "boss data diff review local edit auto fix suggestion" },
        { "External Export Helpers", "MRT, WeakAura, assignment, and raid report snippets.", "tools.externalexports", "external export mrt weakaura assignment raid report note snippet" },
        { "Readiness Inspection Queue", "Queue stale or missing gear inspections.", "tools.inspectqueue", "readiness inspection queue gear scan stale missing inspect" },
        { "Mechanic Ownership Matrix", "Owner and backup matrix for dangerous mechanics.", "tools.ownershipmatrix", "mechanic ownership matrix owner backup phase actor mechanic" },
        { "Boss Farm Automation", "Infer farm/progression/unstable boss status.", "tools.farmautomation", "boss farm automation progression unstable kill wipe evidence" },
        { "Post-Raid Improvement Pack", "Per-player post-raid follow-up pack.", "tools.improvementpack", "post raid improvement pack player follow up loot deaths attendance gear" },
        { "Timer Intelligence", "DBM/BigWigs timers and guide mapping.", "tools.timers", "dbm bigwigs timers bossmod bars" },
        { "Validation Mode", "Mark boss mechanics validated.", "tools.validationmode", "validation mode verify guide mechanic" },
        { "Backup", "Saved data export/import.", "tools.backup", "backup import export saved data" },
        { "Sandbox", "Seed or clear fake local test data.", "tools.sandbox", "sandbox test data demo" },
    }) do
        if matches(tool[1], tool[4]) then
            addQuickResult(results, tool[1], tool[2], tool[3], nil, "muted")
        end
    end

    table.sort(results, function(left, right)
        return tostring(left.label) < tostring(right.label)
    end)
    limit = limit or 30
    while #results > limit do
        table.remove(results)
    end
    return results
end

function Addon:ShowQuickJumpResults(query, options)
    options = options or {}
    local frame, parent, y = self:BeginMainTab("search", "Search", 1000, {
        routeId = options.routeId or "search.results",
        routeParams = options.routeParams or { query = query },
        skipHistory = options.skipHistory,
        replace = options.replace,
    })
    query = tostring(query or "")
    y = addOverviewLine(parent, "Search: " .. (query ~= "" and query or "all"), y, "GameFontHighlight")
    y = y - 8

    local rows = self:GetQuickJumpResults(query, 40)
    if #rows == 0 then
        y = addOverviewLine(parent, "No matches. Try a boss, raid, player, item ID, or tool name.", y, "GameFontHighlightSmall")
    else
        for _, row in ipairs(rows) do
            local card = UI.Track(parent, UI.CreateCard(nil, parent, parent._trcContentWidth or 836, 56, nil, row.state))
            card:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
            card:EnableMouse(true)
            card:SetScript("OnMouseUp", function(_, button)
                if button == "LeftButton" then
                    Addon:NavigateToRoute(row.routeId, row.params)
                end
            end)
            local title = UI.CreateText(card, tostring(row.label), "GameFontNormal", 310, "LEFT")
            title:SetPoint("TOPLEFT", card, "TOPLEFT", 14, -10)
            title:SetTextColor(UI.Theme.gold.r, UI.Theme.gold.g, UI.Theme.gold.b, 1)
            local detail = UI.CreateText(card, tostring(row.detail or ""), "GameFontHighlightSmall", 470, "LEFT")
            detail:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -6)
            detail:SetTextColor(UI.Theme.textMuted.r, UI.Theme.textMuted.g, UI.Theme.textMuted.b, 1)
            y = y - 66
        end
    end
    frame.scrollChild:SetHeight(math.max(1000, math.abs(y) + 80))
end

function Addon:ShowFirstRunSetup(options)
    local frame = self:CreateEncyclopedia()
    frame:Show()
    self:UseStandardEncyclopediaContent()
    local route = { kind = "tab", id = "setup" }
    self:PushMainView(route, options)
    self.currentMainRoute = copyMainView(route)
    self.selectedMainTab = "setup"
    self.selectedRaidId = nil
    self.selectedEncounterId = nil
    self:RefreshHeaderTabs()
    self:RefreshEncyclopediaNav()
    UI.Clear(frame.scrollChild)
    frame.scrollChild:SetHeight(820)
    frame.scroll:SetVerticalScroll(0)

    local y = -4
    local title = UI.Track(frame.scrollChild, UI.CreateText(frame.scrollChild, "First Run Setup", "GameFontNormalHuge", 590, "LEFT"))
    title:SetPoint("TOPLEFT", frame.scrollChild, "TOPLEFT", 0, y)
    title:SetTextColor(UI.Theme.gold.r, UI.Theme.gold.g, UI.Theme.gold.b, 1)
    y = y - 40

    local intro = UI.Track(frame.scrollChild, UI.CreateText(frame.scrollChild, "Pick conservative defaults now. You can change every option later with /coach.", "GameFontHighlight", 590, "LEFT"))
    intro:SetPoint("TOPLEFT", frame.scrollChild, "TOPLEFT", 0, y)
    y = y - 48

    local detail = UI.Track(frame.scrollChild, UI.CreateText(frame.scrollChild, "Alert detail", "GameFontNormalLarge", 590, "LEFT"))
    detail:SetPoint("TOPLEFT", frame.scrollChild, "TOPLEFT", 0, y)
    y = y - 30

    local previous = nil
    for _, item in ipairs({
        { id = "new", label = "New Player" },
        { id = "normal", label = "Normal" },
        { id = "expert", label = "Expert" },
    }) do
        local button = UI.Track(frame.scrollChild, UI.CreateButton(nil, frame.scrollChild, item.label, 112, 25))
        if previous then
            button:SetPoint("LEFT", previous, "RIGHT", 8, 0)
        else
            button:SetPoint("TOPLEFT", frame.scrollChild, "TOPLEFT", 0, y)
        end
        previous = button
        UI.SetButtonAccent(button, self:GetDetailLevel() == item.id and "selected" or "muted")
        button:SetScript("OnClick", function()
            Addon:SetDetailLevel(item.id)
            Addon:ShowFirstRunSetup()
        end)
    end
    y = y - 42

    local role = UI.Track(frame.scrollChild, UI.CreateText(frame.scrollChild, "Main role", "GameFontNormalLarge", 590, "LEFT"))
    role:SetPoint("TOPLEFT", frame.scrollChild, "TOPLEFT", 0, y)
    y = y - 30

    previous = nil
    for _, item in ipairs({
        { id = "auto", label = "Auto" },
        { id = "tank", label = "Tank" },
        { id = "healer", label = "Healer" },
        { id = "melee", label = "Melee" },
        { id = "ranged", label = "Ranged" },
    }) do
        local button = UI.Track(frame.scrollChild, UI.CreateButton(nil, frame.scrollChild, item.label, 92, 25))
        if previous then
            button:SetPoint("LEFT", previous, "RIGHT", 8, 0)
        else
            button:SetPoint("TOPLEFT", frame.scrollChild, "TOPLEFT", 0, y)
        end
        previous = button
        UI.SetButtonAccent(button, (Addon:GetSetting("mainRole") or "auto") == item.id and "selected" or "muted")
        button:SetScript("OnClick", function()
            Addon:SetMainRole(item.id)
            Addon:ShowFirstRunSetup()
        end)
    end
    y = y - 50

    local options = UI.Track(frame.scrollChild, UI.CreateText(frame.scrollChild, "Coaching options", "GameFontNormalLarge", 590, "LEFT"))
    options:SetPoint("TOPLEFT", frame.scrollChild, "TOPLEFT", 0, y)
    y = y - 30

    previous = nil
    for _, item in ipairs({
        { key = "classTips", label = "Class Tips" },
        { key = "deathCoach", label = "Death Coach" },
        { key = "autoSay", label = "Auto-say" },
    }) do
        local enabled = Addon:GetSetting(item.key)
        local button = UI.Track(frame.scrollChild, UI.CreateButton(nil, frame.scrollChild, item.label .. ": " .. (enabled and "On" or "Off"), 132, 25))
        if previous then
            button:SetPoint("LEFT", previous, "RIGHT", 8, 0)
        else
            button:SetPoint("TOPLEFT", frame.scrollChild, "TOPLEFT", 0, y)
        end
        previous = button
        UI.SetButtonAccent(button, enabled and "expanded" or "muted")
        button:SetScript("OnClick", function()
            Addon:SetSetting(item.key, not Addon:GetSetting(item.key))
            Addon:ShowFirstRunSetup()
        end)
    end
    y = y - 42

    local sound = UI.Track(frame.scrollChild, UI.CreateText(frame.scrollChild, "Sound style", "GameFontNormalLarge", 590, "LEFT"))
    sound:SetPoint("TOPLEFT", frame.scrollChild, "TOPLEFT", 0, y)
    y = y - 30

    previous = nil
    for _, style in ipairs({ "off", "soft", "sharp", "voice" }) do
        local label = style
        if self:GetSoundStyle() == style then
            label = "* " .. label
        end
        local button = UI.Track(frame.scrollChild, UI.CreateButton(nil, frame.scrollChild, label, 82, 25))
        if previous then
            button:SetPoint("LEFT", previous, "RIGHT", 8, 0)
        else
            button:SetPoint("TOPLEFT", frame.scrollChild, "TOPLEFT", 0, y)
        end
        previous = button
        UI.SetButtonAccent(button, self:GetSoundStyle() == style and "selected" or "muted")
        button:SetScript("OnClick", function()
            Addon:SetSoundStyle(style)
            Addon:ShowFirstRunSetup()
        end)
    end
    y = y - 48

    local selectedText = "Current: " .. self:GetDetailLevel() .. " detail, " .. self:GetRoleLabel(self:GetMainRole()) .. " role, " .. self:GetCompatibilitySummary()
    selectedText = selectedText .. ", class tips " .. (self:GetSetting("classTips") and "on" or "off")
    selectedText = selectedText .. ", death coach " .. (self:GetSetting("deathCoach") and "on" or "off")
    selectedText = selectedText .. ", auto-say " .. (self:GetSetting("autoSay") and "on" or "off")
    selectedText = selectedText .. ", sound " .. self:GetSoundStyle()

    local selected = UI.Track(frame.scrollChild, UI.CreateText(frame.scrollChild, selectedText, "GameFontHighlight", 590, "LEFT"))
    selected:SetPoint("TOPLEFT", frame.scrollChild, "TOPLEFT", 0, y)
    y = y - 42

    local finish = UI.Track(frame.scrollChild, UI.CreateButton(nil, frame.scrollChild, "Start Coaching", 140, 28))
    finish:SetPoint("TOPLEFT", frame.scrollChild, "TOPLEFT", 0, y)
    finish:SetScript("OnClick", function()
        Addon:SetSetting("firstRun", false)
        if Addon.charDB then
            Addon.charDB.setupComplete = true
        end
        Addon.mainBackStack = {}
        Addon:NavigateToRoute("home", nil, { skipHistory = true, replace = true })
    end)

    local skip = UI.Track(frame.scrollChild, UI.CreateButton(nil, frame.scrollChild, "Skip", 90, 28))
    skip:SetPoint("LEFT", finish, "RIGHT", 8, 0)
    skip:SetScript("OnClick", function()
        Addon:SetSetting("firstRun", false)
        Addon.mainBackStack = {}
        Addon:NavigateToRoute("home", nil, { skipHistory = true, replace = true })
    end)
end
