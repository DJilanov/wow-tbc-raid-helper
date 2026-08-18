local ADDON_NAME, ns = ...
local Addon = TbcRaidCoach
local UI = Addon.UI

local function getEncounter()
    return Addon.selectedEncounterId and Addon:GetEncounter(Addon.selectedEncounterId) or Addon:GetActiveEncounter() or Addon:FindEncounterByUnit("target")
end

function Addon:CreateStrategyEditor()
    if self.StrategyEditor then
        return self.StrategyEditor
    end

    local frame = UI.CreatePanel("TbcRaidCoachStrategyEditor", UIParent, 620, 480, 0.035, 0.04, 0.05, 0.97)
    frame:SetFrameStrata("DIALOG")
    frame:SetPoint("CENTER", UIParent, "CENTER", -40, 30)
    frame:Hide()
    UI.MakeMovable(frame)

    frame.title = UI.CreateText(frame, "Strategy Profile Editor", "GameFontNormalLarge", 520, "LEFT")
    frame.title:SetPoint("TOPLEFT", frame, "TOPLEFT", 18, -16)
    frame.title:SetTextColor(UI.Theme.gold.r, UI.Theme.gold.g, UI.Theme.gold.b, 1)

    frame.close = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
    frame.close:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -4, -4)

    frame.body = UI.CreateText(frame, "", "GameFontHighlight", 570, "LEFT")
    frame.body:SetPoint("TOPLEFT", frame.title, "BOTTOMLEFT", 0, -12)

    frame.profileArea = CreateFrame("Frame", nil, frame)
    frame.profileArea:SetSize(570, 80)
    frame.profileArea:SetPoint("TOPLEFT", frame.body, "BOTTOMLEFT", 0, -14)

    frame.note = CreateFrame("EditBox", nil, frame, "InputBoxTemplate")
    frame.note:SetSize(420, 28)
    frame.note:SetAutoFocus(false)
    frame.note:SetPoint("TOPLEFT", frame.profileArea, "BOTTOMLEFT", 0, -34)

    frame.save = UI.CreateButton(nil, frame, "Save Custom", 110, 25)
    frame.save:SetPoint("LEFT", frame.note, "RIGHT", 12, 0)
    frame.save:SetScript("OnClick", function()
        local encounter = getEncounter()
        if encounter then
            Addon:SetCustomStrategy(encounter.id, {
                note = frame.note:GetText() or "",
                updatedAt = date and date("%Y-%m-%d %H:%M:%S") or tostring(GetTime and GetTime() or 0),
            })
            Addon:Print("Custom strategy saved for " .. encounter.name .. ".")
            frame.note:ClearFocus()
            Addon:RefreshStrategyEditor()
        end
    end)

    frame.export = UI.CreateButton(nil, frame, "Export Raid", 100, 25)
    frame.export:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 18, 18)
    frame.export:SetScript("OnClick", function()
        local encounter = getEncounter()
        Addon:ExportStrategy(encounter and encounter.raidId or "black_temple")
    end)

    frame.sync = UI.CreateButton(nil, frame, "Sync Strategy", 112, 25)
    frame.sync:SetPoint("LEFT", frame.export, "RIGHT", 8, 0)
    frame.sync:SetScript("OnClick", function()
        local encounter = getEncounter()
        Addon:BroadcastStrategy(encounter and encounter.id or nil)
    end)

    frame.importText = CreateFrame("EditBox", nil, frame, "InputBoxTemplate")
    frame.importText:SetSize(420, 28)
    frame.importText:SetAutoFocus(false)
    frame.importText:SetPoint("BOTTOMLEFT", frame.export, "TOPLEFT", 0, 16)

    frame.import = UI.CreateButton(nil, frame, "Import", 90, 25)
    frame.import:SetPoint("LEFT", frame.importText, "RIGHT", 12, 0)
    frame.import:SetScript("OnClick", function()
        Addon:ImportStrategy(frame.importText:GetText() or "")
        frame.importText:SetText("")
        frame.importText:ClearFocus()
        Addon:RefreshStrategyEditor()
        Addon:RefreshBossGuide()
    end)

    self.StrategyEditor = frame
    return frame
end

function Addon:RefreshStrategyEditor()
    local frame = self:CreateStrategyEditor()
    local encounter = getEncounter()
    if not encounter then
        frame.body:SetText("Select or target a supported boss first.")
        frame.note:SetText("")
        return
    end

    local lines = {}
    table.insert(lines, "Boss: " .. encounter.name)
    table.insert(lines, "Selected: " .. (self:GetSelectedStrategy(encounter.id) or encounter.defaultStrategy or "default"))
    table.insert(lines, "")
    table.insert(lines, "Choose a profile, then add a short custom strategy note.")
    table.insert(lines, "Paste a TRC2 import string in the bottom field to apply a raid setup.")

    UI.Clear(frame.profileArea)
    local profiles = self.Utils.CopyTable(encounter.strategyProfiles or { "default" })
    if not self.Utils.TableContains(profiles, "guild_custom") then
        table.insert(profiles, "guild_custom")
    end

    local previous = nil
    for index, profileId in ipairs(profiles) do
        local profile = self:GetStrategyProfile(profileId)
        local selected = (self:GetSelectedStrategy(encounter.id) or "default") == profileId
        local label = (selected and "* " or "") .. (profile and profile.name or profileId)
        local button = UI.Track(frame.profileArea, UI.CreateButton(nil, frame.profileArea, label, 132, 24))
        if previous and ((index - 1) % 4) ~= 0 then
            button:SetPoint("LEFT", previous, "RIGHT", 8, 0)
        else
            local row = math.floor((index - 1) / 4)
            button:SetPoint("TOPLEFT", frame.profileArea, "TOPLEFT", 0, -row * 32)
        end
        previous = button
        button:SetScript("OnClick", function()
            Addon:SetSelectedStrategy(encounter.id, profileId)
            Addon:RefreshStrategyEditor()
            Addon:RefreshBossGuide()
        end)
        UI.AddTooltip(button, label, profile and profile.description or "")
    end

    local custom = self:GetCustomStrategy(encounter.id)
    frame.note:SetText(custom and custom.note or "")
    table.insert(lines, "")
    table.insert(lines, "Custom strategy note:")
    frame.body:SetText(table.concat(lines, "\n"))
end

function Addon:ShowStrategyEditor()
    local frame = self:CreateStrategyEditor()
    self:RefreshStrategyEditor()
    frame:Show()
end

function Addon:ShowStrategyEditorInFrame(options)
    local encounter = getEncounter()
    local frame, parent, y = self:BeginMainTab("strategy", "Strategy Profile Editor", 820, self:MainRouteOptions("tools.strategy", options, encounter and { encounterId = encounter.id } or nil))
    if not encounter then
        local line = UI.Track(parent, UI.CreateText(parent, "Select or target a supported boss first.", "GameFontHighlight", 590, "LEFT"))
        line:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
        frame.scrollChild:SetHeight(700)
        return
    end

    local boss = UI.Track(parent, UI.CreateText(parent, "Boss: " .. encounter.name, "GameFontHighlight", 590, "LEFT"))
    boss:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
    boss:SetTextColor(UI.Theme.arcane.r, UI.Theme.arcane.g, UI.Theme.arcane.b, 1)
    y = y - 32

    local selected = self:GetSelectedStrategy(encounter.id) or encounter.defaultStrategy or "default"
    local selectedLine = UI.Track(parent, UI.CreateText(parent, "Selected: " .. selected, "GameFontHighlightSmall", 590, "LEFT"))
    selectedLine:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
    y = y - 34

    local profiles = self.Utils.CopyTable(encounter.strategyProfiles or { "default" })
    if not self.Utils.TableContains(profiles, "guild_custom") then
        table.insert(profiles, "guild_custom")
    end

    local profileLabel = UI.Track(parent, UI.CreateText(parent, "Profiles", "GameFontNormal", 590, "LEFT"))
    profileLabel:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
    profileLabel:SetTextColor(UI.Theme.gold.r, UI.Theme.gold.g, UI.Theme.gold.b, 1)
    y = y - 28

    local previous = nil
    for index, profileId in ipairs(profiles) do
        local profile = self:GetStrategyProfile(profileId)
        local isSelected = selected == profileId
        local label = (isSelected and "* " or "") .. (profile and profile.name or profileId)
        local button = UI.Track(parent, UI.CreateButton(nil, parent, label, 136, 24))
        if previous and ((index - 1) % 4) ~= 0 then
            button:SetPoint("LEFT", previous, "RIGHT", 8, 0)
        else
            local row = math.floor((index - 1) / 4)
            button:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y - row * 32)
        end
        previous = button
        UI.SetButtonAccent(button, isSelected and "selected" or nil)
        button:SetScript("OnClick", function()
            Addon:SetSelectedStrategy(encounter.id, profileId)
            Addon:NavigateToRoute("tools.strategy", { encounterId = encounter.id }, { replace = true })
            Addon:RefreshBossGuide()
        end)
        UI.AddTooltip(button, label, profile and profile.description or "")
    end

    y = y - math.ceil(#profiles / 4) * 32 - 24
    local custom = self:GetCustomStrategy(encounter.id)
    local noteLabel = UI.Track(parent, UI.CreateText(parent, "Custom strategy note", "GameFontNormal", 590, "LEFT"))
    noteLabel:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
    noteLabel:SetTextColor(UI.Theme.gold.r, UI.Theme.gold.g, UI.Theme.gold.b, 1)
    y = y - 30

    local note = UI.Track(parent, CreateFrame("EditBox", nil, parent, "InputBoxTemplate"))
    note:SetSize(430, 28)
    note:SetAutoFocus(false)
    note:SetText(custom and custom.note or "")
    note:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)

    local save = UI.Track(parent, UI.CreateButton(nil, parent, "Save Custom", 110, 25))
    save:SetPoint("LEFT", note, "RIGHT", 12, 0)
    save:SetScript("OnClick", function()
        Addon:SetCustomStrategy(encounter.id, {
            note = note:GetText() or "",
            updatedAt = date and date("%Y-%m-%d %H:%M:%S") or tostring(GetTime and GetTime() or 0),
        })
        Addon:Print("Custom strategy saved for " .. encounter.name .. ".")
        note:ClearFocus()
        Addon:NavigateToRoute("tools.strategy", { encounterId = encounter.id }, { replace = true })
    end)

    y = y - 58
    local importLabel = UI.Track(parent, UI.CreateText(parent, "Import / export", "GameFontNormal", 590, "LEFT"))
    importLabel:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
    importLabel:SetTextColor(UI.Theme.gold.r, UI.Theme.gold.g, UI.Theme.gold.b, 1)
    y = y - 30

    local importText = UI.Track(parent, CreateFrame("EditBox", nil, parent, "InputBoxTemplate"))
    importText:SetSize(380, 28)
    importText:SetAutoFocus(false)
    importText:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)

    local import = UI.Track(parent, UI.CreateButton(nil, parent, "Import", 90, 25))
    import:SetPoint("LEFT", importText, "RIGHT", 12, 0)
    import:SetScript("OnClick", function()
        Addon:ImportStrategy(importText:GetText() or "")
        importText:SetText("")
        importText:ClearFocus()
        Addon:NavigateToRoute("tools.strategy", { encounterId = encounter.id }, { replace = true })
        Addon:RefreshBossGuide()
    end)

    local export = UI.Track(parent, UI.CreateButton(nil, parent, "Export Raid", 100, 25))
    export:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y - 42)
    export:SetScript("OnClick", function()
        Addon:ExportStrategy(encounter.raidId or "black_temple")
    end)

    local sync = UI.Track(parent, UI.CreateButton(nil, parent, "Sync Strategy", 112, 25))
    sync:SetPoint("LEFT", export, "RIGHT", 8, 0)
    sync:SetScript("OnClick", function()
        Addon:BroadcastStrategy(encounter.id)
    end)

    frame.scrollChild:SetHeight(820)
end
