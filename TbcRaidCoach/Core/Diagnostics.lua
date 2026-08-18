local ADDON_NAME, ns = ...
local Addon = TbcRaidCoach

local function addResult(results, name, passed, detail)
    table.insert(results, {
        name = name,
        passed = passed == true,
        detail = detail or "",
    })
end

local function safeCall(name, fn)
    local ok, result = pcall(fn)
    if ok then
        return true, result
    end
    return false, tostring(result)
end

function Addon:RunSelfTest()
    local results = {}

    addResult(results, "Saved variables", self.db ~= nil and self.charDB ~= nil, "profile and character DB")
    addResult(results, "Encounter registry", #self.encounterOrder >= 24, tostring(#self.encounterOrder) .. " encounters")
    addResult(results, "Raid registry", #self.raidOrder >= 4, tostring(#self.raidOrder) .. " raids")

    local missingAbilities = 0
    local missingMetadata = 0
    for _, encounterId in ipairs(self.encounterOrder or {}) do
        local encounter = self:GetEncounter(encounterId)
        if encounter then
            if not encounter.metadata then
                missingMetadata = missingMetadata + 1
            end
            if not encounter.abilities or #encounter.abilities == 0 then
                missingAbilities = missingAbilities + 1
            end
        end
    end
    addResult(results, "Encounter abilities", missingAbilities == 0, tostring(missingAbilities) .. " boss(es) missing abilities")
    addResult(results, "Encounter metadata", missingMetadata == 0, tostring(missingMetadata) .. " boss(es) missing metadata")
    if self.RunDataAudit then
        local audit = self:RunDataAudit()
        addResult(results, "Data references", #audit.errors == 0 and (audit.duplicateSpellIds or 0) == 0, tostring(#audit.errors) .. " error(s), " .. tostring(audit.missingSpellIds) .. " missing spell ID(s), " .. tostring(audit.duplicateSpellIds or 0) .. " duplicate spell ID(s)")
    end
    addResult(results, "Live recorder", true, self:IsLiveRecorderEnabled() and "enabled" or "disabled")

    local uiOk, uiResult = safeCall("ui", function()
        self:CreateCombatOverlay()
        self:CreatePanicButton()
        self:CreateGuideButton()
        self:CreateEncyclopedia()
        self:CreateRaidLeaderConsole()
        self:CreateStudyModeFrame()
        return "core frames created"
    end)
    addResult(results, "Core UI frames", uiOk, uiResult)

    local secureOk, secureResult = safeCall("secure", function()
        if InCombatLockdown and InCombatLockdown() then
            return "skipped in combat"
        end
        self:CreateKeybindHelper()
        return "secure item helper created out of combat"
    end)
    addResult(results, "Secure helper", secureOk, secureResult)

    local alertOk, alertResult = safeCall("alert", function()
        local encounter = self:GetEncounter("mother_shahraz")
        local ability = encounter and self:FindAbilityByAlias(encounter, "fatal")
        if not encounter or not ability then
            return "missing Mother Shahraz fatal data"
        end
        local context = self:BuildPlayerContext(encounter)
        local alert = self:BuildAbilityAlert(encounter, ability, context, {
            subevent = "SELF_TEST",
            spellId = ability.spellIds[1],
            affectsPlayer = true,
        })
        return alert and alert.mainText and "alert built" or "alert missing text"
    end)
    addResult(results, "Alert builder", alertOk and alertResult == "alert built", alertResult)

    local bossMod = self:GetBossModIntegrationStatus()
    addResult(results, "Boss-mod integration", true, (bossMod.available and "boss mod loaded" or "no boss mod loaded") .. ", callbacks " .. (bossMod.callbacksRegistered and "registered" or "not registered"))

    return results
end

function Addon:PrintSelfTest()
    local results = self:RunSelfTest()
    self:Print("=== Self Test ===")
    for _, result in ipairs(results) do
        self:Print((result.passed and "PASS " or "FAIL ") .. result.name .. (result.detail ~= "" and (": " .. result.detail) or ""))
    end
end

function Addon:CreateDiagnosticsFrame()
    if self.DiagnosticsFrame then
        return self.DiagnosticsFrame
    end

    local UI = self.UI
    local frame = UI.CreatePanel("TbcRaidCoachDiagnostics", UIParent, 600, 430, 0.035, 0.04, 0.05, 0.97)
    frame:SetFrameStrata("DIALOG")
    frame:SetPoint("CENTER", UIParent, "CENTER", 40, -20)
    frame:Hide()
    UI.MakeMovable(frame)

    frame.title = UI.CreateText(frame, "Diagnostics and Live Test Checklist", "GameFontNormalLarge", 540, "LEFT")
    frame.title:SetPoint("TOPLEFT", frame, "TOPLEFT", 18, -16)
    frame.title:SetTextColor(UI.Theme.gold.r, UI.Theme.gold.g, UI.Theme.gold.b, 1)

    frame.close = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
    frame.close:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -4, -4)

    frame.body = UI.CreateText(frame, "", "GameFontHighlight", 560, "LEFT")
    frame.body:SetPoint("TOPLEFT", frame.title, "BOTTOMLEFT", 0, -14)

    frame.run = UI.CreateButton(nil, frame, "Run Self Test", 120, 25)
    frame.run:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 18, 18)
    frame.run:SetScript("OnClick", function()
        Addon:RefreshDiagnosticsFrame()
        Addon:PrintSelfTest()
    end)

    frame.replay = UI.CreateButton(nil, frame, "Replay Fatal", 110, 25)
    frame.replay:SetPoint("LEFT", frame.run, "RIGHT", 8, 0)
    frame.replay:SetScript("OnClick", function()
        Addon:ReplayScenario("mother", "fatal")
    end)

    frame.report = UI.CreateButton(nil, frame, "Print Report", 112, 25)
    frame.report:SetPoint("LEFT", frame.replay, "RIGHT", 8, 0)
    frame.report:SetScript("OnClick", function()
        Addon:PrintSupportReport()
    end)

    self.DiagnosticsFrame = frame
    return frame
end

function Addon:RefreshDiagnosticsFrame()
    local frame = self:CreateDiagnosticsFrame()
    local lines = {
        "Run these after /console scriptErrors 1 and /reload.",
        "",
        "Self-test results:",
    }

    for _, result in ipairs(self:RunSelfTest()) do
        table.insert(lines, (result.passed and "PASS " or "FAIL ") .. result.name .. (result.detail ~= "" and (": " .. result.detail) or ""))
    end

    table.insert(lines, "")
    table.insert(lines, "Live validation checklist:")
    table.insert(lines, "1. /coach health")
    table.insert(lines, "2. /coach guide mother")
    table.insert(lines, "3. /coach replay mother fatal")
    table.insert(lines, "4. /coach keys out of combat")
    table.insert(lines, "5. Enter combat and confirm no secure-button creation errors")
    table.insert(lines, "6. Target a supported boss and confirm the Guide button appears")
    table.insert(lines, "7. Record validation with /coach verify <boss> <mechanic> combat_log_tested <note>")
    table.insert(lines, "8. Use /coach report after a failed test and copy the chat output")
    if self.GetDataAuditLines then
        table.insert(lines, "")
        for _, line in ipairs(self:GetDataAuditLines(4)) do
            table.insert(lines, line)
        end
    end
    if self.GetWeakestEncounterAuditLines then
        table.insert(lines, "")
        for _, line in ipairs(self:GetWeakestEncounterAuditLines(4)) do
            table.insert(lines, line)
        end
    end
    if self.GetRecorderSummaryLines then
        table.insert(lines, "")
        for _, line in ipairs(self:GetRecorderSummaryLines(4)) do
            table.insert(lines, line)
        end
    end

    frame.body:SetText(table.concat(lines, "\n"))
end

function Addon:ShowDiagnostics()
    local frame = self:CreateDiagnosticsFrame()
    self:RefreshDiagnosticsFrame()
    frame:Show()
end

function Addon:ShowDiagnosticsInFrame(options)
    local UI = self.UI
    local frame, parent, y = self:BeginMainTab("diagnostics", "Diagnostics and Live Test Checklist", 820, self:MainRouteOptions("tools.diagnostics", options))

    local run = UI.Track(parent, UI.CreateButton(nil, parent, "Run Self Test", 120, 25))
    run:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
    run:SetScript("OnClick", function()
        Addon:PrintSelfTest()
        Addon:ShowDiagnosticsInFrame()
    end)

    local replay = UI.Track(parent, UI.CreateButton(nil, parent, "Replay Fatal", 110, 25))
    replay:SetPoint("LEFT", run, "RIGHT", 8, 0)
    replay:SetScript("OnClick", function()
        Addon:ReplayScenario("mother", "fatal")
    end)

    local report = UI.Track(parent, UI.CreateButton(nil, parent, "Print Report", 112, 25))
    report:SetPoint("LEFT", replay, "RIGHT", 8, 0)
    report:SetScript("OnClick", function()
        Addon:PrintSupportReport()
    end)

    y = y - 42
    local lines = {
        "Self-test results:",
    }

    for _, result in ipairs(self:RunSelfTest()) do
        table.insert(lines, (result.passed and "PASS " or "FAIL ") .. result.name .. (result.detail ~= "" and (": " .. result.detail) or ""))
    end

    table.insert(lines, "")
    table.insert(lines, "Live validation checklist:")
    table.insert(lines, "1. /coach health")
    table.insert(lines, "2. /coach guide mother")
    table.insert(lines, "3. /coach replay mother fatal")
    table.insert(lines, "4. /coach keys out of combat")
    table.insert(lines, "5. Enter combat and confirm no secure-button creation errors")
    table.insert(lines, "6. Target a supported boss and confirm the Guide button appears")
    table.insert(lines, "7. Record validation with /coach verify <boss> <mechanic> combat_log_tested <note>")
    table.insert(lines, "8. Use /coach report after a failed test and copy the chat output")
    if self.GetDataAuditLines then
        table.insert(lines, "")
        for _, line in ipairs(self:GetDataAuditLines(4)) do
            table.insert(lines, line)
        end
    end
    if self.GetWeakestEncounterAuditLines then
        table.insert(lines, "")
        for _, line in ipairs(self:GetWeakestEncounterAuditLines(4)) do
            table.insert(lines, line)
        end
    end
    if self.GetRecorderSummaryLines then
        table.insert(lines, "")
        for _, line in ipairs(self:GetRecorderSummaryLines(4)) do
            table.insert(lines, line)
        end
    end

    for _, line in ipairs(lines) do
        local text = UI.Track(parent, UI.CreateText(parent, line, "GameFontHighlight", 590, "LEFT"))
        text:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
        if line == "Self-test results:" or line == "Live validation checklist:" then
            text:SetTextColor(UI.Theme.gold.r, UI.Theme.gold.g, UI.Theme.gold.b, 1)
        end
        y = y - math.max(22, text:GetStringHeight() + 6)
    end

    frame.scrollChild:SetHeight(math.max(820, math.abs(y) + 80))
end
