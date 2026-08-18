local ADDON_NAME, ns = ...
local Addon = TbcRaidCoach
local UI = Addon.UI

function Addon:CreateHistoryDashboard()
    if self.HistoryDashboard then
        return self.HistoryDashboard
    end

    local frame = UI.CreatePanel("TbcRaidCoachHistoryDashboard", UIParent, 560, 430, 0.035, 0.04, 0.05, 0.97)
    frame:SetFrameStrata("DIALOG")
    frame:SetPoint("CENTER", UIParent, "CENTER", -60, -30)
    frame:Hide()
    UI.MakeMovable(frame)

    frame.title = UI.CreateText(frame, "Performance History", "GameFontNormalLarge", 500, "LEFT")
    frame.title:SetPoint("TOPLEFT", frame, "TOPLEFT", 18, -16)
    frame.title:SetTextColor(UI.Theme.gold.r, UI.Theme.gold.g, UI.Theme.gold.b, 1)

    frame.close = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
    frame.close:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -4, -4)

    frame.body = UI.CreateText(frame, "", "GameFontHighlight", 520, "LEFT")
    frame.body:SetPoint("TOPLEFT", frame.title, "BOTTOMLEFT", 0, -16)

    self.HistoryDashboard = frame
    return frame
end

function Addon:ShowHistoryDashboard()
    local frame = self:CreateHistoryDashboard()
    local lines = self:GetHistoricalSummary()
    local encounter = self.selectedEncounterId and self:GetEncounter(self.selectedEncounterId) or self:GetActiveEncounter()
    if encounter then
        table.insert(lines, "")
        table.insert(lines, "Current boss learning:")
        for _, line in ipairs(self:GetLearningSummary(encounter)) do
            table.insert(lines, line)
        end
    end
    frame.body:SetText(table.concat(lines, "\n"))
    frame:Show()
end

function Addon:ShowHistoryDashboardInFrame(options)
    local encounter = self.selectedEncounterId and self:GetEncounter(self.selectedEncounterId) or self:GetActiveEncounter()
    local frame, parent, y = self:BeginMainTab("history", "Performance History", 760, self:MainRouteOptions("tools.history", options, encounter and { encounterId = encounter.id } or nil))
    local lines = self:GetHistoricalSummary()
    if encounter then
        table.insert(lines, "")
        table.insert(lines, "Current boss learning:")
        for _, line in ipairs(self:GetLearningSummary(encounter)) do
            table.insert(lines, line)
        end
    end

    for _, line in ipairs(lines) do
        local text = UI.Track(parent, UI.CreateText(parent, line, "GameFontHighlight", 590, "LEFT"))
        text:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
        if line == "Current boss learning:" then
            text:SetTextColor(UI.Theme.gold.r, UI.Theme.gold.g, UI.Theme.gold.b, 1)
        end
        y = y - math.max(22, text:GetStringHeight() + 6)
    end

    frame.scrollChild:SetHeight(math.max(760, math.abs(y) + 80))
end
