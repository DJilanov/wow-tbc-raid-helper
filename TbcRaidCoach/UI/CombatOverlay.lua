local ADDON_NAME, ns = ...
local Addon = TbcRaidCoach
local UI = Addon.UI

local NORMAL_WIDTH = 420
local NORMAL_HEIGHT = 112
local MINIMAL_WIDTH = 380
local MINIMAL_HEIGHT = 82

function Addon:CreateCombatOverlay()
    if self.CombatOverlay then
        return self.CombatOverlay
    end

    local frame = UI.CreatePanel("TbcRaidCoachCombatOverlay", UIParent, NORMAL_WIDTH, NORMAL_HEIGHT, 0.03, 0.04, 0.05, self:GetSetting("overlayOpacity") or 0.88)
    frame:SetFrameStrata("HIGH")
    frame:Hide()
    frame:SetScale(self:GetSetting("overlayScale") or 1)
    UI.PositionFromSaved(frame, self:GetSetting("alertPosition"), "CENTER", 0, 180)
    UI.MakeMovable(frame, function(moved)
        if Addon.profile then
            Addon.profile.alertPosition = Addon.profile.alertPosition or {}
            UI.SavePosition(moved, Addon.profile.alertPosition)
        end
    end)

    frame.title = UI.CreateText(frame, "", "GameFontNormal", 298, "LEFT")
    frame.title:SetPoint("TOPLEFT", frame, "TOPLEFT", 14, -12)
    frame.title:SetTextColor(1, 0.82, 0.2, 1)

    frame.urgencyBadge = UI.CreateBadge(frame, "", 74, "expanded")
    frame.urgencyBadge:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -12, -10)
    frame.urgencyBadge:Hide()

    frame.detail = UI.CreateText(frame, "", "GameFontHighlightSmall", 386, "CENTER")
    frame.detail:SetPoint("TOP", frame, "TOP", 0, -31)
    frame.detail:SetTextColor(0.86, 0.92, 1, 1)

    frame.classHint = UI.CreateText(frame, "", "GameFontDisableSmall", 386, "CENTER")
    frame.classHint:SetPoint("TOP", frame.detail, "BOTTOM", 0, -4)
    frame.classHint:SetTextColor(0.72, 0.92, 0.78, 1)

    frame.progress = UI.CreateProgressBar(nil, frame, 320, 7)
    frame.progress:SetPoint("TOP", frame.classHint, "BOTTOM", -20, -6)

    frame.countdown = UI.CreateText(frame, "", "GameFontNormalSmall", 48, "RIGHT")
    frame.countdown:SetPoint("LEFT", frame.progress, "RIGHT", 5, 0)
    frame.countdown:SetTextColor(UI.Theme.gold.r, UI.Theme.gold.g, UI.Theme.gold.b, 1)

    frame.timelineTitle = UI.CreateText(frame, "Next", "GameFontNormalSmall", 52, "LEFT")
    frame.timelineTitle:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 14, 20)
    frame.timelineTitle:SetTextColor(0.68, 0.82, 1, 1)

    frame.timeline = {}
    for index = 1, 2 do
        local row = UI.CreateText(frame, "", "GameFontHighlightSmall", 390, "LEFT")
        row:SetPoint("TOPLEFT", frame.timelineTitle, "BOTTOMLEFT", 0, -((index - 1) * 13 + 1))
        row:SetTextColor(0.92, 0.94, 0.96, 1)
        frame.timeline[index] = row
    end

    frame:SetScript("OnUpdate", function(self)
        if Addon.currentAlert and Addon.currentAlert.expiresAt and GetTime and GetTime() >= Addon.currentAlert.expiresAt then
            Addon.currentAlert = nil
            self:Hide()
            return
        end

        if Addon.currentAlert and Addon.currentAlert.expiresAt and GetTime then
            local now = GetTime()
            local left = math.max(0, Addon.currentAlert.expiresAt - now)
            local duration = math.max(0.1, Addon.currentAlert.duration or ((Addon.currentAlert.expiresAt or now) - (Addon.currentAlert.startedAt or now)))
            local priority = Addon:GetAlertPriority(Addon.currentAlert.priority)
            local color = UI.Theme.arcane
            if priority >= 90 then
                color = UI.Theme.ember
            elseif priority >= 75 then
                color = UI.Theme.gold
            end
            if Addon.currentAlert.hideProgress then
                self.progress:Hide()
            else
                self.progress:Show()
                self.progress:SetProgress(left / duration, color)
            end
            if Addon.currentAlert.hideCountdown then
                self.countdown:Hide()
            else
                self.countdown:Show()
                self.countdown:SetText(string.format("%.1fs", left))
            end
        end
    end)

    self.CombatOverlay = frame
    return frame
end

function Addon:RefreshOverlayTimeline(encounter)
    local frame = self.CombatOverlay
    if not frame then
        return
    end

    if not self:GetSetting("showTimeline") or (self.currentAlert and self.currentAlert.minimal) then
        frame.timelineTitle:Hide()
        for _, row in ipairs(frame.timeline) do
            row:Hide()
        end
        return
    end

    frame.timelineTitle:Show()
    local context = self:BuildPlayerContext(encounter)
    local timeline = self:GetTimelineForPlayer(encounter, context)

    for index, row in ipairs(frame.timeline) do
        local item = timeline[index]
        if item then
            row:SetText((item.seconds or "?") .. "s - " .. item.text)
            row:Show()
        else
            row:SetText("")
            row:Hide()
        end
    end
end

local function applyOverlayMode(addon, frame, alert)
    local minimal = alert and alert.minimal and addon:GetSetting("minimalCombatMode") ~= false
    if minimal then
        frame:SetSize(MINIMAL_WIDTH, MINIMAL_HEIGHT)
        frame.title:SetWidth(246)
        frame.detail:SetWidth(336)
        frame.classHint:Hide()
        frame.progress:ClearAllPoints()
        frame.progress:SetWidth(280)
        frame.progress._trcWidth = 280
        frame.progress:SetPoint("TOP", frame.detail, "BOTTOM", -20, -8)
        frame.countdown:ClearAllPoints()
        frame.countdown:SetPoint("LEFT", frame.progress, "RIGHT", 5, 0)
        frame.timelineTitle:Hide()
        for _, row in ipairs(frame.timeline) do
            row:Hide()
        end
    else
        frame:SetSize(NORMAL_WIDTH, NORMAL_HEIGHT)
        frame.title:SetWidth(298)
        frame.detail:SetWidth(386)
        frame.classHint:SetWidth(386)
        frame.progress:ClearAllPoints()
        frame.progress:SetWidth(320)
        frame.progress._trcWidth = 320
        frame.progress:SetPoint("TOP", frame.classHint, "BOTTOM", -20, -6)
        frame.countdown:ClearAllPoints()
        frame.countdown:SetPoint("LEFT", frame.progress, "RIGHT", 5, 0)
    end
    return minimal
end

function Addon:ShowAlertOverlay(alert)
    local frame = self:CreateCombatOverlay()
    frame:SetScale(self:GetSetting("overlayScale") or 1)
    local minimal = applyOverlayMode(self, frame, alert)
    if frame.SetBackdropColor then
        local priority = self:GetAlertPriority(alert.priority)
        if priority >= 90 then
            frame:SetBackdropColor(0.18, 0.03, 0.03, self:GetSetting("overlayOpacity") or 0.88)
            frame.title:SetTextColor(1, 0.38, 0.28, 1)
            frame.urgencyBadge:SetText("LETHAL")
            frame.urgencyBadge:SetState("danger")
        elseif priority >= 75 then
            frame:SetBackdropColor(0.16, 0.1, 0.02, self:GetSetting("overlayOpacity") or 0.88)
            frame.title:SetTextColor(1, 0.82, 0.22, 1)
            frame.urgencyBadge:SetText("ASSIGNED")
            frame.urgencyBadge:SetState("selected")
        else
            frame:SetBackdropColor(0.03, 0.05, 0.08, self:GetSetting("overlayOpacity") or 0.88)
            frame.title:SetTextColor(0.68, 0.86, 1, 1)
            frame.urgencyBadge:SetText("WATCH")
            frame.urgencyBadge:SetState("expanded")
        end
    end
    frame.urgencyBadge:Show()

    frame.title:SetText(alert.mainText or "")
    frame.detail:SetText(alert.detailText or "")
    frame.classHint:SetText(alert.classHint or "")
    if not minimal and alert.classHint and alert.classHint ~= "" then
        frame.classHint:Show()
    else
        frame.classHint:Hide()
    end

    if not minimal then
        self:RefreshOverlayTimeline(alert.encounterId and self:GetEncounter(alert.encounterId) or nil)
    end
    if frame.progress then
        if alert.hideProgress then
            frame.progress:Hide()
        else
            frame.progress:Show()
        end
        frame.progress:SetProgress(1, UI.Theme.arcane)
    end
    if frame.countdown then
        if alert.hideCountdown then
            frame.countdown:Hide()
        else
            frame.countdown:Show()
            frame.countdown:SetText(string.format("%.1fs", alert.duration or 4))
        end
    end
    frame:Show()

    if not alert.silent then
        self:PlayCoachSound(alert.priority)
    end
end

function Addon:HideAlertOverlay()
    if self.CombatOverlay then
        self.CombatOverlay:Hide()
    end
end
