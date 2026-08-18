local ADDON_NAME, ns = ...
local Addon = TbcRaidCoach
local UI = Addon.UI

local function savePosition(frame)
    if Addon.profile then
        Addon.profile.contextDockPosition = Addon.profile.contextDockPosition or {}
        UI.SavePosition(frame, Addon.profile.contextDockPosition)
    end
end

function Addon:CreateContextDock()
    if self.ContextDock then
        return self.ContextDock
    end

    local frame = UI.CreatePanel("TbcRaidCoachContextDock", UIParent, 430, 68, 0.018, 0.032, 0.045, 0.9)
    frame:SetFrameStrata("MEDIUM")
    UI.PositionFromSaved(frame, self:GetSetting("contextDockPosition"), "TOP", 0, -120)
    UI.MakeMovable(frame, savePosition)

    frame.title = UI.CreateText(frame, "DJ TBC Raid Assistant", "GameFontNormal", 220, "LEFT")
    frame.title:SetPoint("TOPLEFT", frame, "TOPLEFT", 14, -10)
    frame.title:SetTextColor(UI.Theme.gold.r, UI.Theme.gold.g, UI.Theme.gold.b, 1)

    frame.detail = UI.CreateText(frame, "", "GameFontHighlightSmall", 270, "LEFT")
    frame.detail:SetPoint("TOPLEFT", frame.title, "BOTTOMLEFT", 0, -5)
    frame.detail:SetTextColor(UI.Theme.textMuted.r, UI.Theme.textMuted.g, UI.Theme.textMuted.b, 1)

    frame.guide = UI.CreateButton(nil, frame, "Guide", 62, 22)
    frame.guide:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -14, -9)
    UI.SetButtonAccent(frame.guide, "selected")
    frame.guide:SetScript("OnClick", function()
        local encounter = Addon:GetContextDockEncounter()
        if encounter then
            Addon:NavigateToRoute("boss.guide", { encounterId = encounter.id, section = "overview" })
        else
            Addon:NavigateToRoute("live.dashboard")
        end
    end)

    frame.prep = UI.CreateButton(nil, frame, "Prep", 56, 22)
    frame.prep:SetPoint("RIGHT", frame.guide, "LEFT", -6, 0)
    UI.SetButtonAccent(frame.prep, "expanded")
    frame.prep:SetScript("OnClick", function()
        local encounter = Addon:GetContextDockEncounter()
        Addon:NavigateToRoute("tools.prepull", encounter and { encounterId = encounter.id } or nil)
    end)

    frame.more = UI.CreateButton(nil, frame, "Live", 56, 22)
    frame.more:SetPoint("RIGHT", frame.prep, "LEFT", -6, 0)
    frame.more:SetScript("OnClick", function()
        Addon:NavigateToRoute("live.dashboard")
    end)

    frame.hide = UI.CreateButton(nil, frame, "Hide", 52, 20)
    frame.hide:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -14, 8)
    UI.SetButtonAccent(frame.hide, "muted")
    frame.hide:SetScript("OnClick", function()
        Addon:SetSetting("showContextDock", false)
        frame:Hide()
    end)

    self.ContextDock = frame
    return frame
end

function Addon:GetContextDockEncounter()
    local target = self.FindEncounterByUnit and self:FindEncounterByUnit("target") or nil
    if target then
        return target
    end
    local active = self.GetActiveEncounter and self:GetActiveEncounter() or nil
    if active then
        return active
    end
    if self.selectedEncounterId then
        return self:GetEncounter(self.selectedEncounterId)
    end
    return nil
end

function Addon:RefreshContextDock()
    local frame = self.ContextDock or (self:GetSetting("showContextDock") and self:CreateContextDock())
    if not frame then
        return
    end
    if self:GetSetting("showContextDock") == false then
        frame:Hide()
        return
    end

    local state = self.GetContextDockState and self:GetContextDockState() or nil
    frame.title:SetText(state and state.title or "DJ TBC Raid Assistant")
    frame.detail:SetText(state and state.detail or "Open Live for raid context.")
    if state and state.state then
        UI.SetButtonAccent(frame.guide, state.state)
    end
    frame:Show()
end

function Addon:ToggleContextDock()
    local enabled = self:GetSetting("showContextDock") ~= false
    self:SetSetting("showContextDock", not enabled)
    if not enabled then
        self:CreateContextDock()
        self:RefreshContextDock()
        self:Print("Context dock shown.")
    elseif self.ContextDock then
        self.ContextDock:Hide()
        self:Print("Context dock hidden.")
    end
end
