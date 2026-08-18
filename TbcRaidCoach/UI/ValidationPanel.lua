local ADDON_NAME, ns = ...
local Addon = TbcRaidCoach
local UI = Addon.UI

local function getEncounter()
    return Addon.selectedEncounterId and Addon:GetEncounter(Addon.selectedEncounterId) or Addon:GetActiveEncounter() or Addon:FindEncounterByUnit("target")
end

function Addon:CreateValidationPanel()
    if self.ValidationPanel then
        return self.ValidationPanel
    end

    local frame = UI.CreatePanel("TbcRaidCoachValidationPanel", UIParent, 580, 430, 0.035, 0.04, 0.05, 0.97)
    frame:SetFrameStrata("DIALOG")
    frame:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
    frame:Hide()
    UI.MakeMovable(frame)

    frame.title = UI.CreateText(frame, "Encounter Validation", "GameFontNormalLarge", 500, "LEFT")
    frame.title:SetPoint("TOPLEFT", frame, "TOPLEFT", 18, -16)
    frame.title:SetTextColor(UI.Theme.gold.r, UI.Theme.gold.g, UI.Theme.gold.b, 1)

    frame.close = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
    frame.close:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -4, -4)

    frame.body = UI.CreateText(frame, "", "GameFontHighlight", 540, "LEFT")
    frame.body:SetPoint("TOPLEFT", frame.title, "BOTTOMLEFT", 0, -14)

    frame.note = CreateFrame("EditBox", nil, frame, "InputBoxTemplate")
    frame.note:SetSize(360, 28)
    frame.note:SetAutoFocus(false)
    frame.note:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 18, 18)

    frame.mark = UI.CreateButton(nil, frame, "Mark Boss Tested", 132, 25)
    frame.mark:SetPoint("LEFT", frame.note, "RIGHT", 12, 0)
    frame.mark:SetScript("OnClick", function()
        local encounter = getEncounter()
        if encounter then
            Addon:SetContentValidation(encounter.id, "encounter", "combat_log_tested", frame.note:GetText() or "")
            Addon:RefreshValidationPanel()
            frame.note:ClearFocus()
        end
    end)

    self.ValidationPanel = frame
    return frame
end

function Addon:RefreshValidationPanel()
    local frame = self:CreateValidationPanel()
    local encounter = getEncounter()
    if not encounter then
        frame.body:SetText("Select or target a supported boss first.")
        return
    end

    local lines = {
        "Boss: " .. encounter.name,
        "Static metadata: " .. (encounter.metadata and encounter.metadata.source or "unknown"),
        "",
        "Local validation:",
    }

    local bossValidation = self:GetContentValidation(encounter.id, "encounter")
    table.insert(lines, "Encounter: " .. (bossValidation and bossValidation.status or "not locally tested"))

    for _, ability in ipairs(encounter.abilities or {}) do
        local validation = self:GetContentValidation(encounter.id, ability.id)
        table.insert(lines, ability.name .. ": " .. (validation and validation.status or "not locally tested"))
    end

    frame.body:SetText(table.concat(lines, "\n"))
end

function Addon:ShowValidationPanel(options)
    local encounter = getEncounter()
    local frame, parent, y = self:BeginMainTab("validation", "Encounter Validation", 860, self:MainRouteOptions("tools.validation", options, encounter and { encounterId = encounter.id } or nil))
    if not encounter then
        local line = UI.Track(parent, UI.CreateText(parent, "Select or target a supported boss first.", "GameFontHighlight", 590, "LEFT"))
        line:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
        frame.scrollChild:SetHeight(700)
        return
    end

    local lines = {
        "Boss: " .. encounter.name,
        "Static metadata: " .. (encounter.metadata and encounter.metadata.source or "unknown"),
        "",
        "Local validation:",
    }

    local bossValidation = self:GetContentValidation(encounter.id, "encounter")
    table.insert(lines, "Encounter: " .. (bossValidation and bossValidation.status or "not locally tested"))

    for _, ability in ipairs(encounter.abilities or {}) do
        local validation = self:GetContentValidation(encounter.id, ability.id)
        table.insert(lines, ability.name .. ": " .. (validation and validation.status or "not locally tested"))
    end

    for _, line in ipairs(lines) do
        local text = UI.Track(parent, UI.CreateText(parent, line, "GameFontHighlight", 760, "LEFT"))
        text:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
        if line == "Local validation:" then
            text:SetTextColor(UI.Theme.gold.r, UI.Theme.gold.g, UI.Theme.gold.b, 1)
        end
        y = y - math.max(22, text:GetStringHeight() + 6)
    end

    y = y - 16
    local note = UI.Track(parent, CreateFrame("EditBox", nil, parent, "InputBoxTemplate"))
    note:SetSize(420, 28)
    note:SetAutoFocus(false)
    note:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)

    local mark = UI.Track(parent, UI.CreateButton(nil, parent, "Mark Boss Tested", 132, 25))
    mark:SetPoint("LEFT", note, "RIGHT", 12, 0)
    UI.SetButtonAccent(mark, "expanded")
    mark:SetScript("OnClick", function()
        Addon:SetContentValidation(encounter.id, "encounter", "combat_log_tested", note:GetText() or "")
        note:ClearFocus()
        Addon:NavigateToRoute("tools.validation", { encounterId = encounter.id }, { replace = true })
    end)

    frame.scrollChild:SetHeight(math.max(860, math.abs(y) + 80))
end
