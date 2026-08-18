local ADDON_NAME, ns = ...
local Addon = TbcRaidCoach
local UI = Addon.UI

function Addon:CreateRaidLeadTimelineOverlay()
    if self.RaidLeadTimelineOverlay then
        return self.RaidLeadTimelineOverlay
    end

    local frame = UI.CreatePanel("TbcRaidCoachRaidLeadTimelineOverlay", UIParent, 420, 72, 0.018, 0.028, 0.04, 0.86)
    frame:SetFrameStrata("HIGH")
    frame:Hide()
    UI.PositionFromSaved(frame, self:GetSetting("raidLeadTimelineOverlayPosition"), "TOP", 0, -315)
    UI.MakeMovable(frame, function(moved)
        if Addon.profile then
            Addon.profile.raidLeadTimelineOverlayPosition = Addon.profile.raidLeadTimelineOverlayPosition or {}
            UI.SavePosition(moved, Addon.profile.raidLeadTimelineOverlayPosition)
        end
    end)

    frame.title = UI.CreateText(frame, "Raid Lead Timeline", "GameFontNormalSmall", 230, "LEFT")
    frame.title:SetPoint("TOPLEFT", frame, "TOPLEFT", 10, -7)
    frame.title:SetTextColor(UI.Theme.gold.r, UI.Theme.gold.g, UI.Theme.gold.b, 1)

    frame.openButton = UI.CreateButton(nil, frame, "Open", 50, 18)
    frame.openButton:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -62, -6)
    UI.SetButtonAccent(frame.openButton, "selected")
    frame.openButton:SetScript("OnClick", function()
        local encounter = Addon:GetActiveEncounter() or (Addon.selectedEncounterId and Addon:GetEncounter(Addon.selectedEncounterId)) or nil
        Addon:NavigateToRoute("tools.leadtimeline", encounter and { encounterId = encounter.id } or nil)
    end)

    frame.hideButton = UI.CreateButton(nil, frame, "Hide", 46, 18)
    frame.hideButton:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -10, -6)
    UI.SetButtonAccent(frame.hideButton, "muted")
    frame.hideButton:SetScript("OnClick", function()
        Addon:SetSetting("showRaidLeadTimelineOverlay", false)
        frame:Hide()
        Addon:Print("Raid lead timeline overlay hidden. Use /coach leadtimeline to show it again.")
    end)

    frame.rows = {}
    for index = 1, 2 do
        local row = UI.CreateText(frame, "", "GameFontHighlightSmall", 396, "LEFT")
        row:SetPoint("TOPLEFT", frame, "TOPLEFT", 10, -30 - (index - 1) * 17)
        row:SetTextColor(UI.Theme.text.r, UI.Theme.text.g, UI.Theme.text.b, 1)
        frame.rows[index] = row
    end

    frame.elapsed = 0
    frame:SetScript("OnUpdate", function(self, elapsed)
        self.elapsed = (self.elapsed or 0) + (elapsed or 0)
        if self.elapsed >= 0.35 then
            self.elapsed = 0
            Addon:RefreshRaidLeadTimelineOverlay()
        end
    end)

    self.RaidLeadTimelineOverlay = frame
    return frame
end

function Addon:RefreshRaidLeadTimelineOverlay(encounter)
    local frame = self.RaidLeadTimelineOverlay or (self:GetSetting("showRaidLeadTimelineOverlay") and self:CreateRaidLeadTimelineOverlay())
    if not frame then
        return
    end
    if self:GetSetting("showRaidLeadTimelineOverlay") == false then
        frame:Hide()
        return
    end

    encounter = encounter or (self.GetActiveEncounter and self:GetActiveEncounter() or nil)
    if not encounter and self.selectedEncounterId then
        encounter = self:GetEncounter(self.selectedEncounterId)
    end
    if encounter and self.IsEncounterAllowedForLiveSurface and not self:IsEncounterAllowedForLiveSurface(encounter) then
        encounter = nil
    end
    if not encounter then
        frame:Hide()
        return
    end

    local visibleRows = {}
    for _, row in ipairs(self.GetRaidLeadTimelineOverlayRows and self:GetRaidLeadTimelineOverlayRows(encounter, 12) or {}) do
        if row.label ~= "Raid lead timeline overlay" then
            table.insert(visibleRows, row)
        end
        if #visibleRows >= 2 then
            break
        end
    end

    frame.title:SetText(encounter and ("Raid Lead - " .. encounter.name) or "Raid Lead Timeline")
    for index, text in ipairs(frame.rows) do
        local row = visibleRows[index]
        if row then
            text:SetText(tostring(row.label) .. "  " .. tostring(row.detail or ""))
            if row.state == "danger" then
                text:SetTextColor(UI.Theme.ember.r, UI.Theme.ember.g, UI.Theme.ember.b, 1)
            elseif row.state == "selected" then
                text:SetTextColor(UI.Theme.gold.r, UI.Theme.gold.g, UI.Theme.gold.b, 1)
            else
                text:SetTextColor(UI.Theme.text.r, UI.Theme.text.g, UI.Theme.text.b, 1)
            end
            text:Show()
        else
            text:SetText("")
            text:Hide()
        end
    end
    frame:Show()
end

function Addon:ToggleRaidLeadTimelineOverlay()
    local enabled = self:GetSetting("showRaidLeadTimelineOverlay") ~= false
    self:SetSetting("showRaidLeadTimelineOverlay", not enabled)
    if enabled then
        if self.RaidLeadTimelineOverlay then
            self.RaidLeadTimelineOverlay:Hide()
        end
        self:Print("Raid lead timeline overlay hidden.")
    else
        self:CreateRaidLeadTimelineOverlay()
        self:RefreshRaidLeadTimelineOverlay()
        self:Print("Raid lead timeline overlay shown.")
    end
end
