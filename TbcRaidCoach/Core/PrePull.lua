local ADDON_NAME, ns = ...
local Addon = TbcRaidCoach

local function getPeerStats(peers)
    local total = 0
    local outdatedVersion = 0
    local outdatedData = 0
    local noRole = 0
    for _, data in pairs(peers or {}) do
        total = total + 1
        if data.version and data.version ~= Addon.version then
            outdatedVersion = outdatedVersion + 1
        end
        if data.data and data.data ~= Addon.dataVersion then
            outdatedData = outdatedData + 1
        end
        if not data.role or data.role == "" or data.role == "auto" then
            noRole = noRole + 1
        end
    end
    return total, outdatedVersion, outdatedData, noRole
end

local function countAssignmentNeeds(encounter)
    local needs = {
        interrupt = 0,
        dispel = 0,
        special = 0,
    }
    for _, ability in ipairs((encounter and encounter.abilities) or {}) do
        if ability.assignmentType == "interrupt" then
            needs.interrupt = needs.interrupt + 1
        elseif ability.assignmentType == "dispel" then
            needs.dispel = needs.dispel + 1
        elseif ability.priority == "assigned_due" then
            needs.special = needs.special + 1
        end
    end
    return needs
end

local function getStaticDataRisks(encounter)
    local risks = {}
    local staged = encounter and Addon:GetEncounterStages(encounter) or {}
    for _, ability in ipairs((encounter and encounter.abilities) or {}) do
        if not ability.spellIds or #ability.spellIds == 0 then
            table.insert(risks, ability.name .. " has no spell ID")
        end
        if staged and #staged > 0 and not ability.stageId and not ability.stageIds then
            table.insert(risks, ability.name .. " has no stage tag")
        end
        if #risks >= 4 then
            return risks
        end
    end
    return risks
end

function Addon:BuildPrePullChecklist(encounter)
    local context = self:BuildPlayerContext(encounter)
    encounter = encounter or context.activeEncounter
    local lines = {}

    table.insert(lines, "Player checklist:")
    table.insert(lines, "Role: " .. context.mainRoleLabel)
    table.insert(lines, "Spec: " .. tostring(context.spec or "unknown"))
    table.insert(lines, "Encounter role: " .. (context.encounterRole or "None"))
    table.insert(lines, "Position: " .. ((context.position ~= "" and context.position) or "not set"))
    table.insert(lines, "New Player Mode: " .. (self:IsNewPlayerMode() and "On" or "Off"))

    if encounter then
        for _, status in ipairs(self:GetEncounterConsumableStatuses(encounter)) do
            local state = "missing"
            if status.manual then
                state = "manual check"
            elseif status.ready then
                state = "ready"
            elseif status.count and status.count > 0 then
                state = "in bags, cooldown"
            end
            table.insert(lines, status.label .. ": " .. state)
        end
        local note = self:GetCustomBossNote(encounter.id)
        if note and note ~= "" then
            table.insert(lines, "Raid note: " .. self.Utils.Truncate(note, 140))
        end
        local customStrategy = self:GetCustomStrategy(encounter.id)
        if customStrategy and customStrategy.note and customStrategy.note ~= "" then
            table.insert(lines, "Strategy note: " .. self.Utils.Truncate(customStrategy.note, 140))
        end
    else
        table.insert(lines, "Boss: no supported boss detected")
    end

    if self.Utils.IsLeaderOrAssistant() then
        local total, outdatedVersion, outdatedData, noRole = getPeerStats(self.peerVersions)
        table.insert(lines, "")
        table.insert(lines, "Raid leader checklist:")
        table.insert(lines, tostring(total) .. " addon peers reported")
        table.insert(lines, tostring(outdatedVersion) .. " players have outdated addon versions")
        table.insert(lines, tostring(outdatedData) .. " players have outdated encounter data")
        table.insert(lines, tostring(noRole) .. " players have no explicit role selected")
        if encounter then
            table.insert(lines, "Selected strategy: " .. (self:GetSelectedStrategy(encounter.id) or encounter.defaultStrategy or "default"))
            local assigned = 0
            local rosterAssignments = self.charDB and self.charDB.rosterAssignments and self.charDB.rosterAssignments[encounter.id] or {}
            for _, assignment in pairs(rosterAssignments or {}) do
                if assignment.encounterRole and assignment.encounterRole ~= "None" then
                    assigned = assigned + 1
                end
            end
            table.insert(lines, tostring(assigned) .. " saved roster assignments for this boss")
            local needs = countAssignmentNeeds(encounter)
            if needs.interrupt > 0 then
                table.insert(lines, "Interrupt mechanics needing owners: " .. tostring(needs.interrupt))
            end
            if needs.dispel > 0 then
                table.insert(lines, "Dispel mechanics needing owners: " .. tostring(needs.dispel))
            end
            if needs.special > 0 then
                table.insert(lines, "Special assignment mechanics: " .. tostring(needs.special))
            end
            if self.GetAssignmentCoverageLines then
                for _, line in ipairs(self:GetAssignmentCoverageLines(encounter, 5)) do
                    table.insert(lines, line)
                end
            end
            local risks = getStaticDataRisks(encounter)
            if #risks > 0 then
                table.insert(lines, "Data risks to validate tonight:")
                for _, risk in ipairs(risks) do
                    table.insert(lines, "- " .. risk)
                end
            end
        end
    end

    return lines
end

function Addon:PrintPrePullChecklist()
    local encounter = self.selectedEncounterId and self:GetEncounter(self.selectedEncounterId) or self:GetActiveEncounter()
    for _, line in ipairs(self:BuildPrePullChecklist(encounter)) do
        self:Print(line)
    end
end

function Addon:ShowPrePullChecklist(options)
    return self:ShowPrePullChecklistInFrame(options)
end

local function prePullStateLabel(state)
    if state == "danger" then
        return "Missing"
    elseif state == "selected" then
        return "Active"
    elseif state == "expanded" then
        return "Ready"
    end
    return "Check"
end

local function runPrePullAction(action, encounter, itemId)
    if action == "toggle" then
        Addon:TogglePrePullManualCheck(itemId, encounter)
        Addon:NavigateToRoute("tools.prepull", encounter and { encounterId = encounter.id } or nil, { replace = true })
    elseif action == "settings" then
        Addon:NavigateToRoute("tools.settings")
    elseif action == "assign" then
        Addon:NavigateToRoute("tools.assignments", encounter and { encounterId = encounter.id } or nil)
    elseif action == "strategy" then
        Addon:NavigateToRoute("tools.strategy", encounter and { encounterId = encounter.id } or nil)
    elseif action == "keys" then
        if Addon.ShowKeybindHelper then
            Addon:ShowKeybindHelper()
        end
    elseif action == "diagnostics" then
        Addon:NavigateToRoute("tools.diagnostics")
    elseif action == "pullplan" then
        Addon:NavigateToRoute("tools.pullplan", encounter and { encounterId = encounter.id } or nil)
    elseif action == "recorder" then
        if not Addon:IsLiveRecorderEnabled() then
            Addon:SetLiveRecorderEnabled(true)
        end
        if Addon.NavigateToRoute then
            Addon:NavigateToRoute("tools.recorder")
        elseif Addon.ShowRecorderAnalysisInFrame then
            Addon:ShowRecorderAnalysisInFrame()
        else
            Addon:PrintRecorderSummary()
        end
    elseif action == "guide" then
        if encounter then
            Addon:NavigateToRoute("boss.guide", { encounterId = encounter.id, section = "overview" })
        else
            Addon:NavigateToRoute("raids.home")
        end
    end
end

local function addPrePullButton(parent, label, x, y, width, onClick, state)
    local UI = Addon.UI
    width = width or 106
    if x > 0 and x + width > 590 then
        x = 0
        y = y - 30
    end
    local button = UI.Track(parent, UI.CreateButton(nil, parent, label, width, 24))
    button:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    if state then
        UI.SetButtonAccent(button, state)
    end
    button:SetScript("OnClick", onClick)
    return x + width + 8, y
end

function Addon:ShowPrePullChecklistInFrame(options)
    local UI = self.UI
    options = options or {}
    local encounter = self.selectedEncounterId and self:GetEncounter(self.selectedEncounterId) or self:GetActiveEncounter()
    local params = encounter and { encounterId = encounter.id } or nil
    local frame, parent, y = self:BeginMainTab("prepull", "Pre-Pull Assistant", 820, self:MainRouteOptions("tools.prepull", options, params))

    local boss = UI.Track(parent, UI.CreateText(parent, "Boss: " .. (encounter and encounter.name or "no supported boss detected"), "GameFontHighlight", 590, "LEFT"))
    boss:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
    boss:SetTextColor(UI.Theme.arcane.r, UI.Theme.arcane.g, UI.Theme.arcane.b, 1)
    y = y - 34

    if self:GetSetting("prePullInteractive") ~= false and self.GetPrePullChecklistItems then
        local x = 0
        x, y = addPrePullButton(parent, "Pull Plan", x, y, 104, function()
            Addon:NavigateToRoute("tools.pullplan", encounter and { encounterId = encounter.id } or nil)
        end, encounter and "selected" or "muted")
        x, y = addPrePullButton(parent, "Assignments", x, y, 116, function()
            Addon:NavigateToRoute("tools.assignments", encounter and { encounterId = encounter.id } or nil)
        end, encounter and "expanded" or "muted")
        x, y = addPrePullButton(parent, "Strategy", x, y, 96, function()
            Addon:NavigateToRoute("tools.strategy", encounter and { encounterId = encounter.id } or nil)
        end, encounter and "expanded" or "muted")
        x, y = addPrePullButton(parent, "Review", x, y, 86, function()
            Addon:NavigateToRoute("tools.review")
        end, "expanded")
        x, y = addPrePullButton(parent, self:IsLiveRecorderEnabled() and "Recorder On" or "Recorder Off", x, y, 120, function()
            Addon:SetLiveRecorderEnabled(not Addon:IsLiveRecorderEnabled())
            Addon:NavigateToRoute("tools.prepull", encounter and { encounterId = encounter.id } or nil, { replace = true })
        end, self:IsLiveRecorderEnabled() and "selected" or "muted")
        y = y - 42

        for _, item in ipairs(self:GetPrePullChecklistItems(encounter)) do
            local checklistItem = item
            local card = UI.Track(parent, UI.CreateCard(nil, parent, 590, 88, item.label, item.state))
            card:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)

            local badge = UI.CreateBadge(card, prePullStateLabel(item.state), 82, item.state)
            badge:SetPoint("TOPRIGHT", card, "TOPRIGHT", -12, -10)

            local detail = UI.CreateText(card, item.detail or "", "GameFontHighlightSmall", 448, "LEFT")
            detail:SetPoint("TOPLEFT", card, "TOPLEFT", 14, -34)
            detail:SetTextColor(UI.Theme.text.r, UI.Theme.text.g, UI.Theme.text.b, 1)

            local action = UI.CreateButton(nil, card, item.actionText or "Open", 88, 22)
            action:SetPoint("BOTTOMRIGHT", card, "BOTTOMRIGHT", -12, 10)
            UI.SetButtonAccent(action, item.state)
            action:SetScript("OnClick", function()
                runPrePullAction(checklistItem.action, encounter, checklistItem.id)
            end)

            local cardHeight = math.max(88, 58 + detail:GetStringHeight())
            card:SetHeight(cardHeight)
            y = y - cardHeight - 10
        end

        frame.scrollChild:SetHeight(math.max(900, math.abs(y) + 80))
        return
    end

    for _, line in ipairs(self:BuildPrePullChecklist(encounter)) do
        local text = UI.Track(parent, UI.CreateText(parent, line, "GameFontHighlight", 590, "LEFT"))
        text:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
        if line == "Player checklist:" or line == "Raid leader checklist:" then
            text:SetTextColor(UI.Theme.gold.r, UI.Theme.gold.g, UI.Theme.gold.b, 1)
        end
        y = y - math.max(22, text:GetStringHeight() + 6)
    end

    frame.scrollChild:SetHeight(math.max(820, math.abs(y) + 80))
end
