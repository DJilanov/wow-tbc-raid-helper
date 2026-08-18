local ADDON_NAME, ns = ...
local Addon = TbcRaidCoach
local UI = Addon.UI

function Addon:CreatePlayerRiskOverlay()
    if self.PlayerRiskOverlay then
        return self.PlayerRiskOverlay
    end

    local frame = UI.CreatePanel("TbcRaidCoachPlayerRiskOverlay", UIParent, 360, 126, 0.025, 0.035, 0.045, 0.94)
    frame:SetFrameStrata("DIALOG")
    frame:Hide()
    UI.PositionFromSaved(frame, self:GetSetting("playerRiskOverlayPosition"), "RIGHT", -90, 80)
    UI.MakeMovable(frame, function(moved)
        if Addon.profile then
            Addon.profile.playerRiskOverlayPosition = Addon.profile.playerRiskOverlayPosition or {}
            UI.SavePosition(moved, Addon.profile.playerRiskOverlayPosition)
        end
    end)

    frame.title = UI.CreateText(frame, "Player Risk", "GameFontNormal", 250, "LEFT")
    frame.title:SetPoint("TOPLEFT", frame, "TOPLEFT", 14, -12)
    frame.title:SetTextColor(UI.Theme.gold.r, UI.Theme.gold.g, UI.Theme.gold.b, 1)

    frame.hideButton = UI.CreateButton(nil, frame, "Hide", 58, 22)
    frame.hideButton:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -12, -10)
    UI.SetButtonAccent(frame.hideButton, "muted")
    frame.hideButton:SetScript("OnClick", function()
        Addon:SetSetting("showPlayerRiskOverlay", false)
        frame:Hide()
        Addon:Print("Player risk overlay hidden. Use /coach riskoverlay to show it again.")
    end)

    frame.rows = {}
    for index = 1, 3 do
        local row = UI.CreateText(frame, "", "GameFontHighlightSmall", 330, "LEFT")
        row:SetPoint("TOPLEFT", frame, "TOPLEFT", 14, -38 - (index - 1) * 25)
        row:SetTextColor(UI.Theme.text.r, UI.Theme.text.g, UI.Theme.text.b, 1)
        frame.rows[index] = row
    end

    self.PlayerRiskOverlay = frame
    return frame
end

function Addon:RefreshPlayerRiskOverlay()
    local frame = self.PlayerRiskOverlay or (self:GetSetting("showPlayerRiskOverlay") and self:CreatePlayerRiskOverlay())
    if not frame then
        return
    end
    if self:GetSetting("showPlayerRiskOverlay") == false then
        frame:Hide()
        return
    end

    local visibleRows = {}
    for _, row in ipairs(self.GetPlayerRiskRows and self:GetPlayerRiskRows(8) or {}) do
        if row.state == "danger" or row.state == "selected" then
            table.insert(visibleRows, row)
        end
        if #visibleRows >= 3 then
            break
        end
    end
    if #visibleRows == 0 then
        frame:Hide()
        return
    end

    for index, text in ipairs(frame.rows) do
        local row = visibleRows[index]
        if row then
            text:SetText(tostring(row.label) .. " - " .. tostring(row.detail or ""))
            if row.state == "danger" then
                text:SetTextColor(UI.Theme.ember.r, UI.Theme.ember.g, UI.Theme.ember.b, 1)
            else
                text:SetTextColor(UI.Theme.gold.r, UI.Theme.gold.g, UI.Theme.gold.b, 1)
            end
            text:Show()
        else
            text:SetText("")
            text:Hide()
        end
    end
    frame:Show()
end

function Addon:TogglePlayerRiskOverlay()
    local enabled = self:GetSetting("showPlayerRiskOverlay") ~= false
    self:SetSetting("showPlayerRiskOverlay", not enabled)
    if enabled then
        if self.PlayerRiskOverlay then
            self.PlayerRiskOverlay:Hide()
        end
        self:Print("Player risk overlay hidden.")
    else
        self:CreatePlayerRiskOverlay()
        self:RefreshPlayerRiskOverlay()
        self:Print("Player risk overlay shown.")
    end
end
