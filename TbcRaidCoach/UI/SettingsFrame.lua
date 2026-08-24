local ADDON_NAME, ns = ...
local Addon = TbcRaidCoach
local UI = Addon.UI

local toggles = {
    { key = "classTips", label = "Class tips" },
    { key = "deathCoach", label = "Death Coach" },
    { key = "wipeCoach", label = "Wipe Coach" },
    { key = "adaptiveLearning", label = "Adaptive learning" },
    { key = "autoSay", label = "Auto-say personal" },
    { key = "noFlash", label = "No-flash/silent" },
    { key = "highContrast", label = "High contrast" },
    { key = "showTimeline", label = "Timeline" },
    { key = "showEncounterTimerBars", label = "TRC timer bars" },
    { key = "bossModTimers", label = "Boss-mod timers" },
    { key = "observedAbilityTimers", label = "Learned timers" },
    { key = "timerNoiseBudget", label = "Timer noise budget" },
    { key = "timerSync", label = "Timer sync" },
    { key = "timerCountdownAlerts", label = "Timer cue alerts" },
    { key = "showPullBreakTimers", label = "Pull/break timers" },
    { key = "timerNoiseAutopilot", label = "Noise autopilot" },
    { key = "proximityRadar", label = "Proximity radar" },
    { key = "selfServiceRolePacks", label = "Self-role packs" },
    { key = "adaptiveMechanicCalibration", label = "Adaptive mechanics" },
    { key = "shareMechanicCalibration", label = "Share mechanics" },
    { key = "specialEarlyWarnings", label = "Early warnings" },
    { key = "minimalCombatMode", label = "Minimal combat" },
    { key = "roleFocusedGuide", label = "Role-focused guide" },
    { key = "liveRecorder", label = "Live recorder" },
    { key = "raidMemoryWarnings", label = "Raid memory warn" },
    { key = "prePullInteractive", label = "Interactive prep" },
    { key = "simpleNavigation", label = "Simple nav" },
    { key = "showGateSurfaces", label = "Gate cards" },
    { key = "showSecureButtons", label = "Item helper" },
    { key = "showGuideButton", label = "Guide button" },
    { key = "showPanicButton", label = "Panic button" },
    { key = "showMinimapButton", label = "Launcher button" },
}

local function toggleText(key, label)
    return label .. ": " .. (Addon:GetSetting(key) and "On" or "Off")
end

local function panicButtonSizeText()
    local size = Addon.GetPanicButtonSize and Addon:GetPanicButtonSize() or (Addon:GetSetting("panicButtonSize") or 38)
    return "Panic size: " .. tostring(size) .. "px"
end

local function changePanicButtonSize(delta)
    if Addon.SetPanicButtonSize then
        Addon:SetPanicButtonSize((Addon:GetPanicButtonSize() or 38) + delta)
    else
        Addon:SetSetting("panicButtonSize", math.max(24, math.min(72, (Addon:GetSetting("panicButtonSize") or 38) + delta)))
    end
end

local function resetPanicButtonPosition()
    Addon.profile = Addon.profile or {}
    Addon.profile.panicButtonPosition = {
        point = "CENTER",
        relativePoint = "CENTER",
        xOfs = 320,
        yOfs = -120,
    }
    if Addon.UpdatePanicButton then
        Addon:UpdatePanicButton()
    end
end

local function refreshToggleSideEffect(key)
    if key == "showSecureButtons" and Addon:GetSetting(key) then
        Addon:CreateKeybindHelper()
    elseif key == "showGuideButton" then
        if Addon:GetSetting(key) then
            Addon:UpdateGuideButton()
        elseif Addon.GuideButton then
            Addon.GuideButton:Hide()
        end
    elseif key == "showPanicButton" then
        if Addon.UpdatePanicButton then
            Addon:UpdatePanicButton()
        elseif Addon.PanicButton then
            if Addon:GetSetting(key) then
                Addon.PanicButton:Show()
            else
                Addon.PanicButton:Hide()
            end
        end
    elseif key == "showMinimapButton" then
        if Addon.dataBrokerMinimapRegistered and LibStub then
            local dbIcon = LibStub("LibDBIcon-1.0", true)
            if dbIcon then
                if Addon:GetSetting(key) then
                    dbIcon:Show("DJ TBC Raid Assistant")
                else
                    dbIcon:Hide("DJ TBC Raid Assistant")
                end
            end
        elseif Addon:GetSetting(key) then
            Addon:CreateMinimapButton()
            Addon:UpdateMinimapButton()
        elseif Addon.MinimapButton then
            Addon.MinimapButton:Hide()
        end
    elseif key == "liveRecorder" and Addon.SetLiveRecorderEnabled then
        Addon:SetLiveRecorderEnabled(Addon:GetSetting(key) == true)
    elseif key == "showEncounterTimerBars" then
        if Addon:GetSetting(key) then
            if Addon.ShowEncounterTimerBars then
                Addon:ShowEncounterTimerBars(true)
            elseif Addon.CreateEncounterTimerBars then
                Addon:CreateEncounterTimerBars()
                Addon:RefreshEncounterTimerBars()
            end
        elseif Addon.HideEncounterTimerBars then
            Addon:HideEncounterTimerBars()
        elseif Addon.EncounterTimerBars then
            Addon.EncounterTimerBars:Hide()
            if Addon.EncounterTimerEmphasisBars then
                Addon.EncounterTimerEmphasisBars:Hide()
            end
        end
    elseif key == "timerNoiseBudget" or key == "timerCountdownAlerts" or key == "showPullBreakTimers" or key == "timerNoiseAutopilot" then
        if Addon.RefreshEncounterTimerBars then
            Addon:RefreshEncounterTimerBars()
        end
    end
end

function Addon:CreateSettingsFrame()
    if self.SettingsFrame then
        return self.SettingsFrame
    end

    local frame = UI.CreatePanel("TbcRaidCoachSettings", UIParent, 560, 720, 0.035, 0.04, 0.05, 0.97)
    frame:SetFrameStrata("DIALOG")
    frame:SetPoint("CENTER", UIParent, "CENTER", 80, 40)
    frame:Hide()
    UI.MakeMovable(frame)

    frame.title = UI.CreateText(frame, "Settings and Accessibility", "GameFontNormalLarge", 480, "LEFT")
    frame.title:SetPoint("TOPLEFT", frame, "TOPLEFT", 18, -16)
    frame.title:SetTextColor(UI.Theme.gold.r, UI.Theme.gold.g, UI.Theme.gold.b, 1)

    frame.close = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
    frame.close:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -4, -4)

    frame.buttons = {}
    local y = -58
    local toggleRows = math.ceil(#toggles / 2)
    for index, item in ipairs(toggles) do
        local button = UI.CreateButton(nil, frame, toggleText(item.key, item.label), 180, 24)
        local col = (index - 1) % 2
        local row = math.floor((index - 1) / 2)
        button:SetPoint("TOPLEFT", frame, "TOPLEFT", 18 + col * 206, y - row * 32)
        button:SetScript("OnClick", function(self)
            Addon:SetSetting(item.key, not Addon:GetSetting(item.key))
            self:SetText(toggleText(item.key, item.label))
            refreshToggleSideEffect(item.key)
        end)
        frame.buttons[item.key] = button
    end

    frame.soundLabel = UI.CreateText(frame, "Sound style", "GameFontNormal", 120, "LEFT")
    frame.soundLabel:SetPoint("TOPLEFT", frame, "TOPLEFT", 18, y - toggleRows * 32 - 20)

    local previous = nil
    for _, style in ipairs({ "off", "soft", "sharp", "voice" }) do
        local button = UI.CreateButton(nil, frame, style, 78, 24)
        if previous then
            button:SetPoint("LEFT", previous, "RIGHT", 6, 0)
        else
            button:SetPoint("LEFT", frame.soundLabel, "RIGHT", 8, 0)
        end
        previous = button
        button:SetScript("OnClick", function()
            Addon:SetSoundStyle(style)
            Addon:Print("Sound style: " .. style .. ".")
        end)
    end

    frame.scaleDown = UI.CreateButton(nil, frame, "Overlay -", 90, 24)
    frame.scaleDown:SetPoint("TOPLEFT", frame.soundLabel, "BOTTOMLEFT", 0, -24)
    frame.scaleDown:SetScript("OnClick", function()
        Addon:SetSetting("overlayScale", math.max(0.7, (Addon:GetSetting("overlayScale") or 1) - 0.1))
        if Addon.CombatOverlay then
            Addon.CombatOverlay:SetScale(Addon:GetSetting("overlayScale"))
        end
    end)

    frame.scaleUp = UI.CreateButton(nil, frame, "Overlay +", 90, 24)
    frame.scaleUp:SetPoint("LEFT", frame.scaleDown, "RIGHT", 8, 0)
    frame.scaleUp:SetScript("OnClick", function()
        Addon:SetSetting("overlayScale", math.min(1.6, (Addon:GetSetting("overlayScale") or 1) + 0.1))
        if Addon.CombatOverlay then
            Addon.CombatOverlay:SetScale(Addon:GetSetting("overlayScale"))
        end
    end)

    frame.fontDown = UI.CreateButton(nil, frame, "Font -", 80, 24)
    frame.fontDown:SetPoint("LEFT", frame.scaleUp, "RIGHT", 8, 0)
    frame.fontDown:SetScript("OnClick", function()
        Addon:SetSetting("fontScale", math.max(0.85, (Addon:GetSetting("fontScale") or 1) - 0.05))
        Addon:Print("Font scale: " .. string.format("%.2f", Addon:GetSetting("fontScale")) .. ". Reopen panels to apply.")
    end)

    frame.fontUp = UI.CreateButton(nil, frame, "Font +", 80, 24)
    frame.fontUp:SetPoint("LEFT", frame.fontDown, "RIGHT", 8, 0)
    frame.fontUp:SetScript("OnClick", function()
        Addon:SetSetting("fontScale", math.min(1.3, (Addon:GetSetting("fontScale") or 1) + 0.05))
        Addon:Print("Font scale: " .. string.format("%.2f", Addon:GetSetting("fontScale")) .. ". Reopen panels to apply.")
    end)

    frame.opacityDown = UI.CreateButton(nil, frame, "Opacity -", 90, 24)
    frame.opacityDown:SetPoint("TOPLEFT", frame.scaleDown, "BOTTOMLEFT", 0, -14)
    frame.opacityDown:SetScript("OnClick", function()
        Addon:SetSetting("overlayOpacity", math.max(0.55, (Addon:GetSetting("overlayOpacity") or 0.92) - 0.05))
        Addon:Print("Overlay opacity: " .. string.format("%.2f", Addon:GetSetting("overlayOpacity")) .. ".")
    end)

    frame.opacityUp = UI.CreateButton(nil, frame, "Opacity +", 90, 24)
    frame.opacityUp:SetPoint("LEFT", frame.opacityDown, "RIGHT", 8, 0)
    frame.opacityUp:SetScript("OnClick", function()
        Addon:SetSetting("overlayOpacity", math.min(1.0, (Addon:GetSetting("overlayOpacity") or 0.92) + 0.05))
        Addon:Print("Overlay opacity: " .. string.format("%.2f", Addon:GetSetting("overlayOpacity")) .. ".")
    end)

    frame.panicSizeLabel = UI.CreateText(frame, panicButtonSizeText(), "GameFontNormalSmall", 120, "LEFT")
    frame.panicSizeLabel:SetPoint("TOPLEFT", frame.opacityDown, "BOTTOMLEFT", 0, -18)

    frame.panicSizeDown = UI.CreateButton(nil, frame, "Panic -", 82, 24)
    frame.panicSizeDown:SetPoint("LEFT", frame.panicSizeLabel, "RIGHT", 8, 0)
    frame.panicSizeDown:SetScript("OnClick", function()
        changePanicButtonSize(-4)
        frame.panicSizeLabel:SetText(panicButtonSizeText())
    end)

    frame.panicSizeUp = UI.CreateButton(nil, frame, "Panic +", 82, 24)
    frame.panicSizeUp:SetPoint("LEFT", frame.panicSizeDown, "RIGHT", 8, 0)
    frame.panicSizeUp:SetScript("OnClick", function()
        changePanicButtonSize(4)
        frame.panicSizeLabel:SetText(panicButtonSizeText())
    end)

    frame.panicReset = UI.CreateButton(nil, frame, "Reset Panic", 104, 24)
    frame.panicReset:SetPoint("LEFT", frame.panicSizeUp, "RIGHT", 8, 0)
    frame.panicReset:SetScript("OnClick", function()
        resetPanicButtonPosition()
        frame.panicSizeLabel:SetText(panicButtonSizeText())
    end)

    self.SettingsFrame = frame
    return frame
end

function Addon:ShowSettingsFrame()
    local frame = self:CreateSettingsFrame()
    for _, item in ipairs(toggles) do
        if frame.buttons[item.key] then
            frame.buttons[item.key]:SetText(toggleText(item.key, item.label))
        end
    end
    if frame.panicSizeLabel then
        frame.panicSizeLabel:SetText(panicButtonSizeText())
    end
    frame:Show()
end

function Addon:ShowSettingsInFrame(options)
    local frame, parent, y = self:BeginMainTab("settings", "Settings and Accessibility", 980, self:MainRouteOptions("tools.settings", options))

    local toggleRows = math.ceil(#toggles / 2)
    for index, item in ipairs(toggles) do
        local button = UI.Track(parent, UI.CreateButton(nil, parent, toggleText(item.key, item.label), 180, 24))
        local col = (index - 1) % 2
        local row = math.floor((index - 1) / 2)
        button:SetPoint("TOPLEFT", parent, "TOPLEFT", col * 206, y - row * 32)
        UI.SetButtonAccent(button, Addon:GetSetting(item.key) and "expanded" or "muted")
        button:SetScript("OnClick", function(self)
            Addon:SetSetting(item.key, not Addon:GetSetting(item.key))
            self:SetText(toggleText(item.key, item.label))
            UI.SetButtonAccent(self, Addon:GetSetting(item.key) and "expanded" or "muted")
            refreshToggleSideEffect(item.key)
        end)
    end

    y = y - toggleRows * 32 - 30
    local soundLabel = UI.Track(parent, UI.CreateText(parent, "Sound style", "GameFontNormal", 120, "LEFT"))
    soundLabel:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y - 3)
    soundLabel:SetTextColor(UI.Theme.gold.r, UI.Theme.gold.g, UI.Theme.gold.b, 1)

    local previous = nil
    for _, style in ipairs({ "off", "soft", "sharp", "voice" }) do
        local button = UI.Track(parent, UI.CreateButton(nil, parent, style, 78, 24))
        if previous then
            button:SetPoint("LEFT", previous, "RIGHT", 6, 0)
        else
            button:SetPoint("LEFT", soundLabel, "RIGHT", 8, 0)
        end
        previous = button
        UI.SetButtonAccent(button, Addon:GetSoundStyle() == style and "selected" or nil)
        button:SetScript("OnClick", function()
            Addon:SetSoundStyle(style)
            Addon:ShowSettingsInFrame()
        end)
    end

    y = y - 52
    local layout = UI.Track(parent, UI.CreateCard(nil, parent, 590, 154, "Layout and Readability", "expanded"))
    layout:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)

    local scaleDown = UI.CreateButton(nil, layout, "Overlay -", 90, 24)
    scaleDown:SetPoint("TOPLEFT", layout, "TOPLEFT", 14, -36)
    scaleDown:SetScript("OnClick", function()
        Addon:SetSetting("overlayScale", math.max(0.7, (Addon:GetSetting("overlayScale") or 1) - 0.1))
        if Addon.CombatOverlay then
            Addon.CombatOverlay:SetScale(Addon:GetSetting("overlayScale"))
        end
    end)

    local scaleUp = UI.CreateButton(nil, layout, "Overlay +", 90, 24)
    scaleUp:SetPoint("LEFT", scaleDown, "RIGHT", 8, 0)
    scaleUp:SetScript("OnClick", function()
        Addon:SetSetting("overlayScale", math.min(1.6, (Addon:GetSetting("overlayScale") or 1) + 0.1))
        if Addon.CombatOverlay then
            Addon.CombatOverlay:SetScale(Addon:GetSetting("overlayScale"))
        end
    end)

    local fontDown = UI.CreateButton(nil, layout, "Font -", 80, 24)
    fontDown:SetPoint("LEFT", scaleUp, "RIGHT", 8, 0)
    fontDown:SetScript("OnClick", function()
        Addon:SetSetting("fontScale", math.max(0.85, (Addon:GetSetting("fontScale") or 1) - 0.05))
        Addon:Print("Font scale: " .. string.format("%.2f", Addon:GetSetting("fontScale")) .. ". Reopen panels to apply.")
    end)

    local fontUp = UI.CreateButton(nil, layout, "Font +", 80, 24)
    fontUp:SetPoint("LEFT", fontDown, "RIGHT", 8, 0)
    fontUp:SetScript("OnClick", function()
        Addon:SetSetting("fontScale", math.min(1.3, (Addon:GetSetting("fontScale") or 1) + 0.05))
        Addon:Print("Font scale: " .. string.format("%.2f", Addon:GetSetting("fontScale")) .. ". Reopen panels to apply.")
    end)

    local opacityDown = UI.CreateButton(nil, layout, "Opacity -", 90, 24)
    opacityDown:SetPoint("TOPLEFT", scaleDown, "BOTTOMLEFT", 0, -14)
    opacityDown:SetScript("OnClick", function()
        Addon:SetSetting("overlayOpacity", math.max(0.55, (Addon:GetSetting("overlayOpacity") or 0.92) - 0.05))
        Addon:Print("Overlay opacity: " .. string.format("%.2f", Addon:GetSetting("overlayOpacity")) .. ".")
    end)

    local opacityUp = UI.CreateButton(nil, layout, "Opacity +", 90, 24)
    opacityUp:SetPoint("LEFT", opacityDown, "RIGHT", 8, 0)
    opacityUp:SetScript("OnClick", function()
        Addon:SetSetting("overlayOpacity", math.min(1.0, (Addon:GetSetting("overlayOpacity") or 0.92) + 0.05))
        Addon:Print("Overlay opacity: " .. string.format("%.2f", Addon:GetSetting("overlayOpacity")) .. ".")
    end)

    local panicSizeLabel = UI.CreateText(layout, panicButtonSizeText(), "GameFontNormalSmall", 120, "LEFT")
    panicSizeLabel:SetPoint("TOPLEFT", opacityDown, "BOTTOMLEFT", 0, -16)

    local panicSizeDown = UI.CreateButton(nil, layout, "Panic -", 82, 24)
    panicSizeDown:SetPoint("LEFT", panicSizeLabel, "RIGHT", 8, 0)
    panicSizeDown:SetScript("OnClick", function()
        changePanicButtonSize(-4)
        panicSizeLabel:SetText(panicButtonSizeText())
    end)

    local panicSizeUp = UI.CreateButton(nil, layout, "Panic +", 82, 24)
    panicSizeUp:SetPoint("LEFT", panicSizeDown, "RIGHT", 8, 0)
    panicSizeUp:SetScript("OnClick", function()
        changePanicButtonSize(4)
        panicSizeLabel:SetText(panicButtonSizeText())
    end)

    local panicReset = UI.CreateButton(nil, layout, "Reset Panic", 104, 24)
    panicReset:SetPoint("LEFT", panicSizeUp, "RIGHT", 8, 0)
    panicReset:SetScript("OnClick", function()
        resetPanicButtonPosition()
        panicSizeLabel:SetText(panicButtonSizeText())
    end)

    frame.scrollChild:SetHeight(760)
end
