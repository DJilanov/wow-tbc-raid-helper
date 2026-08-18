local ADDON_NAME, ns = ...
local Addon = TbcRaidCoach
local UI = Addon.UI

function Addon:CreateLiveTimelineBar()
    if self.LiveTimelineBar then
        return self.LiveTimelineBar
    end

    local frame = UI.CreatePanel("TbcRaidCoachLiveTimelineBar", UIParent, 420, 64, 0.018, 0.028, 0.04, 0.86)
    frame:SetFrameStrata("HIGH")
    frame:Hide()
    UI.PositionFromSaved(frame, self:GetSetting("liveTimelineBarPosition"), "TOP", 0, -205)
    UI.MakeMovable(frame, function(moved)
        if Addon.profile then
            Addon.profile.liveTimelineBarPosition = Addon.profile.liveTimelineBarPosition or {}
            UI.SavePosition(moved, Addon.profile.liveTimelineBarPosition)
        end
    end)

    frame.title = UI.CreateText(frame, "Live Timeline", "GameFontNormalSmall", 230, "LEFT")
    frame.title:SetPoint("TOPLEFT", frame, "TOPLEFT", 10, -7)
    frame.title:SetTextColor(UI.Theme.arcane.r, UI.Theme.arcane.g, UI.Theme.arcane.b, 1)

    frame.openButton = UI.CreateButton(nil, frame, "Open", 50, 18)
    frame.openButton:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -62, -6)
    UI.SetButtonAccent(frame.openButton, "selected")
    frame.openButton:SetScript("OnClick", function()
        local encounter = Addon:GetActiveEncounter() or (Addon.selectedEncounterId and Addon:GetEncounter(Addon.selectedEncounterId)) or nil
        Addon:NavigateToRoute("tools.timelinebar", encounter and { encounterId = encounter.id } or nil)
    end)

    frame.hideButton = UI.CreateButton(nil, frame, "Hide", 46, 18)
    frame.hideButton:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -10, -6)
    UI.SetButtonAccent(frame.hideButton, "muted")
    frame.hideButton:SetScript("OnClick", function()
        Addon:SetSetting("showLiveTimelineBar", false)
        frame:Hide()
        Addon:Print("Live timeline bar hidden. Use /coach timelinebar to show it again.")
    end)

    frame.rows = {}
    for index = 1, 2 do
        local row = UI.CreateText(frame, "", "GameFontHighlightSmall", 396, "LEFT")
        row:SetPoint("TOPLEFT", frame, "TOPLEFT", 10, -28 - (index - 1) * 16)
        frame.rows[index] = row
    end

    frame.elapsed = 0
    frame:SetScript("OnUpdate", function(self, elapsed)
        self.elapsed = (self.elapsed or 0) + (elapsed or 0)
        if self.elapsed >= 0.35 then
            self.elapsed = 0
            Addon:RefreshLiveTimelineBar()
        end
    end)

    self.LiveTimelineBar = frame
    return frame
end

function Addon:RefreshLiveTimelineBar(encounter)
    local frame = self.LiveTimelineBar or (self:GetSetting("showLiveTimelineBar") and self:CreateLiveTimelineBar())
    if not frame then
        return
    end
    if self:GetSetting("showLiveTimelineBar") == false then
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

    local rows = self.GetLiveTimelineRows and self:GetLiveTimelineRows(encounter, 2) or {}
    frame.title:SetText(encounter and ("Live Timeline - " .. encounter.name) or "Live Timeline")
    for index, text in ipairs(frame.rows) do
        local row = rows[index]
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

function Addon:ToggleLiveTimelineBar()
    local enabled = self:GetSetting("showLiveTimelineBar") ~= false
    self:SetSetting("showLiveTimelineBar", not enabled)
    if enabled then
        if self.LiveTimelineBar then
            self.LiveTimelineBar:Hide()
        end
        self:Print("Live timeline bar hidden.")
    else
        self:CreateLiveTimelineBar()
        self:RefreshLiveTimelineBar()
        self:Print("Live timeline bar shown.")
    end
end
