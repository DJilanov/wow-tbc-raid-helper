local ADDON_NAME, ns = ...
local Addon = TbcRaidCoach
local UI = Addon.UI

local MAX_ROWS = 8
local MAX_CAST_ICONS = 5
local SPELL_ICON_SIZE = 22
local WHITE_TEXTURE = "Interface\\Buttons\\WHITE8X8"
local UNKNOWN_SPELL_ICON = "Interface\\Icons\\INV_Misc_QuestionMark"

local function manaColor(percent)
    if percent == nil then
        return UI.Theme.textMuted
    elseif percent <= 25 then
        return UI.Theme.ember
    elseif percent <= 50 then
        return UI.Theme.gold
    elseif percent <= 75 then
        return UI.Theme.fel
    end
    return UI.Theme.arcane
end

local function classColor(classFile)
    if RAID_CLASS_COLORS and classFile and RAID_CLASS_COLORS[classFile] then
        return RAID_CLASS_COLORS[classFile]
    end
    return UI.Theme.text
end

local function fightContext(addon)
    if addon.GetActiveEncounter and addon:GetActiveEncounter() then
        return true
    end
    if addon.healerMonitor and addon.healerMonitor.inPull then
        return true
    end
    return UnitAffectingCombat and UnitAffectingCombat("player") or false
end

local function createSpellIcon(parent)
    local button = CreateFrame("Button", nil, parent)
    button:SetSize(SPELL_ICON_SIZE, SPELL_ICON_SIZE)
    button.icon = button:CreateTexture(nil, "ARTWORK")
    button.icon:SetAllPoints(button)
    button.icon:SetTexture(UNKNOWN_SPELL_ICON)
    button.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

    button.shade = button:CreateTexture(nil, "OVERLAY")
    button.shade:SetTexture(WHITE_TEXTURE)
    button.shade:SetPoint("BOTTOMLEFT", button, "BOTTOMLEFT", 0, 0)
    button.shade:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", 0, 0)
    button.shade:SetHeight(10)
    button.shade:SetVertexColor(0, 0, 0, 0.72)

    button.badge = button:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    button.badge:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", -1, 0)
    button.badge:SetWidth(SPELL_ICON_SIZE - 2)
    button.badge:SetJustifyH("RIGHT")
    button.badge:SetJustifyV("BOTTOM")
    button.badge:SetTextColor(UI.Theme.gold.r, UI.Theme.gold.g, UI.Theme.gold.b, 1)

    button.empty = button:CreateTexture(nil, "BACKGROUND")
    button.empty:SetTexture(WHITE_TEXTURE)
    button.empty:SetAllPoints(button)
    button.empty:SetVertexColor(UI.Theme.glassInner.r, UI.Theme.glassInner.g, UI.Theme.glassInner.b, 0.5)

    button:SetScript("OnLeave", function()
        if GameTooltip then
            GameTooltip:Hide()
        end
    end)
    button:Hide()
    return button
end

local function setSpellIcon(button, spell, index)
    if not button then
        return
    end
    if not spell then
        button:Hide()
        return
    end
    button.icon:SetTexture(spell.icon or UNKNOWN_SPELL_ICON)
    button.badge:SetText(tostring(spell.badgeText or ""))
    button.empty:Hide()
    local alpha = math.max(0.58, 1 - ((index or 1) - 1) * 0.1)
    button:SetAlpha(alpha)
    button:SetScript("OnEnter", function(self)
        if not GameTooltip then
            return
        end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine(tostring(spell.spellName or "Spell"))
        GameTooltip:AddLine(tostring(spell.timeText or "?") .. " ago", UI.Theme.textMuted.r, UI.Theme.textMuted.g, UI.Theme.textMuted.b, true)
        if spell.spellId then
            GameTooltip:AddLine("Spell ID " .. tostring(spell.spellId), UI.Theme.textMuted.r, UI.Theme.textMuted.g, UI.Theme.textMuted.b, true)
        end
        GameTooltip:Show()
    end)
    button:Show()
end

function Addon:CreateHealerManaPanel()
    if self.HealerManaPanel then
        return self.HealerManaPanel
    end

    local frame = UI.CreatePanel("TbcRaidCoachHealerManaPanel", UIParent, 600, 326, 0.02, 0.032, 0.044, 0.94)
    frame:SetFrameStrata("HIGH")
    frame:Hide()
    UI.PositionFromSaved(frame, self:GetSetting("healerManaPanelPosition"), "RIGHT", -84, -78)
    UI.MakeMovable(frame, function(moved)
        if Addon.profile then
            Addon.profile.healerManaPanelPosition = Addon.profile.healerManaPanelPosition or {}
            UI.SavePosition(moved, Addon.profile.healerManaPanelPosition)
        end
    end)

    frame.title = UI.CreateText(frame, "Healer Mana", "GameFontNormal", 170, "LEFT")
    frame.title:SetPoint("TOPLEFT", frame, "TOPLEFT", 14, -10)
    frame.title:SetTextColor(UI.Theme.gold.r, UI.Theme.gold.g, UI.Theme.gold.b, 1)

    frame.summary = UI.CreateText(frame, "Avg --", "GameFontNormalSmall", 150, "RIGHT")
    frame.summary:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -128, -11)
    frame.summary:SetTextColor(UI.Theme.arcane.r, UI.Theme.arcane.g, UI.Theme.arcane.b, 1)

    frame.openButton = UI.CreateButton(nil, frame, "Open", 50, 18)
    frame.openButton:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -72, -8)
    UI.SetButtonAccent(frame.openButton, "selected")
    frame.openButton:SetScript("OnClick", function()
        Addon:NavigateToRoute("tools.healermana")
    end)

    frame.hideButton = UI.CreateButton(nil, frame, "Hide", 52, 18)
    frame.hideButton:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -14, -8)
    UI.SetButtonAccent(frame.hideButton, "muted")
    frame.hideButton:SetScript("OnClick", function()
        Addon:SetSetting("showHealerManaPanel", false)
        frame:Hide()
        Addon:Print("Healer mana panel hidden. Use /coach healers on to show it again.")
    end)

    frame.status = UI.CreateText(frame, "Waiting for pull data", "GameFontHighlightSmall", 300, "LEFT")
    frame.status:SetPoint("TOPLEFT", frame, "TOPLEFT", 14, -34)
    frame.status:SetTextColor(UI.Theme.textMuted.r, UI.Theme.textMuted.g, UI.Theme.textMuted.b, 1)

    frame.avgBar = UI.CreateProgressBar(nil, frame, 572, 12)
    frame.avgBar:SetPoint("TOPLEFT", frame, "TOPLEFT", 14, -55)

    frame.headerName = UI.CreateText(frame, "Healer", "GameFontNormalSmall", 90, "LEFT")
    frame.headerName:SetPoint("TOPLEFT", frame, "TOPLEFT", 14, -78)
    frame.headerName:SetTextColor(UI.Theme.textMuted.r, UI.Theme.textMuted.g, UI.Theme.textMuted.b, 1)

    frame.headerMana = UI.CreateText(frame, "Mana", "GameFontNormalSmall", 90, "LEFT")
    frame.headerMana:SetPoint("TOPLEFT", frame, "TOPLEFT", 106, -78)
    frame.headerMana:SetTextColor(UI.Theme.textMuted.r, UI.Theme.textMuted.g, UI.Theme.textMuted.b, 1)

    frame.headerPot = UI.CreateText(frame, "Pot", "GameFontNormalSmall", 55, "LEFT")
    frame.headerPot:SetPoint("TOPLEFT", frame, "TOPLEFT", 240, -78)
    frame.headerPot:SetTextColor(UI.Theme.textMuted.r, UI.Theme.textMuted.g, UI.Theme.textMuted.b, 1)

    frame.headerSpells = UI.CreateText(frame, "Last 5", "GameFontNormalSmall", 280, "LEFT")
    frame.headerSpells:SetPoint("TOPLEFT", frame, "TOPLEFT", 300, -78)
    frame.headerSpells:SetTextColor(UI.Theme.textMuted.r, UI.Theme.textMuted.g, UI.Theme.textMuted.b, 1)

    frame.rows = {}
    for index = 1, MAX_ROWS do
        local y = -100 - (index - 1) * 25
        local row = {}
        row.name = UI.CreateText(frame, "", "GameFontHighlightSmall", 88, "LEFT")
        row.name:SetPoint("TOPLEFT", frame, "TOPLEFT", 14, y)
        row.bar = UI.CreateProgressBar(nil, frame, 82, 10)
        row.bar:SetPoint("TOPLEFT", frame, "TOPLEFT", 106, y - 1)
        row.mana = UI.CreateText(frame, "", "GameFontHighlightSmall", 42, "RIGHT")
        row.mana:SetPoint("TOPLEFT", frame, "TOPLEFT", 192, y)
        row.potion = UI.CreateText(frame, "", "GameFontHighlightSmall", 54, "LEFT")
        row.potion:SetPoint("TOPLEFT", frame, "TOPLEFT", 240, y)
        row.icons = {}
        for iconIndex = 1, MAX_CAST_ICONS do
            local icon = createSpellIcon(frame)
            icon:SetPoint("TOPLEFT", frame, "TOPLEFT", 300 + (iconIndex - 1) * 27, y + 1)
            row.icons[iconIndex] = icon
        end
        row.empty = UI.CreateText(frame, "", "GameFontHighlightSmall", 286, "LEFT")
        row.empty:SetPoint("TOPLEFT", frame, "TOPLEFT", 300, y)
        row.empty:SetTextColor(UI.Theme.textMuted.r, UI.Theme.textMuted.g, UI.Theme.textMuted.b, 1)
        frame.rows[index] = row
    end

    frame.footer = UI.CreateText(frame, "Potion CD is inferred for other players. Hover cast icons for spell names.", "GameFontNormalSmall", 560, "LEFT")
    frame.footer:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 14, 11)
    frame.footer:SetTextColor(UI.Theme.textMuted.r, UI.Theme.textMuted.g, UI.Theme.textMuted.b, 1)

    frame.elapsed = 0
    frame:SetScript("OnUpdate", function(self, elapsed)
        self.elapsed = (self.elapsed or 0) + (elapsed or 0)
        if self.elapsed >= 0.5 then
            self.elapsed = 0
            Addon:RefreshHealerManaPanel()
        end
    end)

    self.HealerManaPanel = frame
    return frame
end

function Addon:RefreshHealerManaPanel()
    local frame = self.HealerManaPanel or (self:GetSetting("showHealerManaPanel") ~= false and self:CreateHealerManaPanel())
    if not frame then
        return
    end
    if self:GetSetting("showHealerManaPanel") == false then
        frame:Hide()
        return
    end

    local summary = self.UpdateHealerMonitorMana and self:UpdateHealerMonitorMana() or nil
    local rows = self.GetHealerMonitorDisplayRows and self:GetHealerMonitorDisplayRows(MAX_ROWS) or {}
    if #rows == 0 and not fightContext(self) then
        frame:Hide()
        return
    end

    local color = manaColor(summary and summary.averagePercent or nil)
    if summary and summary.averagePercent then
        frame.summary:SetText("Avg " .. tostring(summary.averagePercent) .. "%")
        frame.summary:SetTextColor(color.r, color.g, color.b, 1)
        frame.status:SetText(tostring(summary.status or "Stable") .. " / " .. tostring(summary.knownMana or 0) .. "/" .. tostring(summary.activeHealers or 0) .. " mana known")
        frame.avgBar:SetProgress((summary.averagePercent or 0) / 100, color)
    else
        frame.summary:SetText("Avg --")
        frame.summary:SetTextColor(UI.Theme.textMuted.r, UI.Theme.textMuted.g, UI.Theme.textMuted.b, 1)
        frame.status:SetText("Waiting for healer mana data")
        frame.avgBar:SetProgress(0, UI.Theme.textMuted)
    end

    for index, widgets in ipairs(frame.rows) do
        local row = rows[index]
        if row then
            local nameColor = classColor(row.classFile)
            local rowColor = manaColor(row.manaPercent)
            widgets.name:SetText(row.name or "Healer")
            widgets.name:SetTextColor(nameColor.r, nameColor.g, nameColor.b, 1)
            widgets.bar:SetProgress((row.manaPercent or 0) / 100, rowColor)
            widgets.mana:SetText(row.manaPercent and (tostring(row.manaPercent) .. "%") or "?")
            widgets.mana:SetTextColor(rowColor.r, rowColor.g, rowColor.b, 1)
            widgets.potion:SetText(row.potionText or "?")
            if row.potionReady then
                widgets.potion:SetTextColor(UI.Theme.fel.r, UI.Theme.fel.g, UI.Theme.fel.b, 1)
            elseif row.potionKnown then
                widgets.potion:SetTextColor(UI.Theme.gold.r, UI.Theme.gold.g, UI.Theme.gold.b, 1)
            else
                widgets.potion:SetTextColor(UI.Theme.textMuted.r, UI.Theme.textMuted.g, UI.Theme.textMuted.b, 1)
            end
            for iconIndex, icon in ipairs(widgets.icons or {}) do
                setSpellIcon(icon, row.spells and row.spells[iconIndex] or nil, iconIndex)
            end
            widgets.empty:SetText("")
            widgets.name:Show()
            widgets.bar:Show()
            widgets.mana:Show()
            widgets.potion:Show()
            widgets.empty:Hide()
        elseif index == 1 and #rows == 0 then
            widgets.name:SetText("No data")
            widgets.name:SetTextColor(UI.Theme.textMuted.r, UI.Theme.textMuted.g, UI.Theme.textMuted.b, 1)
            widgets.bar:SetProgress(0, UI.Theme.textMuted)
            widgets.mana:SetText("")
            widgets.potion:SetText("")
            widgets.empty:SetText("Assign healer roles, wait for healing casts, or /coach healers add <name>.")
            for _, icon in ipairs(widgets.icons or {}) do
                icon:Hide()
            end
            widgets.name:Show()
            widgets.bar:Hide()
            widgets.mana:Show()
            widgets.potion:Show()
            widgets.empty:Show()
        else
            widgets.name:SetText("")
            widgets.mana:SetText("")
            widgets.potion:SetText("")
            widgets.empty:SetText("")
            for _, icon in ipairs(widgets.icons or {}) do
                icon:Hide()
            end
            widgets.name:Hide()
            widgets.bar:Hide()
            widgets.mana:Hide()
            widgets.potion:Hide()
            widgets.empty:Hide()
        end
    end

    frame:Show()
end

function Addon:ToggleHealerManaPanel()
    local enabled = self:GetSetting("showHealerManaPanel") ~= false
    self:SetSetting("showHealerManaPanel", not enabled)
    if enabled then
        if self.HealerManaPanel then
            self.HealerManaPanel:Hide()
        end
        self:Print("Healer mana panel hidden.")
    else
        self:CreateHealerManaPanel()
        self:RefreshHealerManaPanel()
        self:Print("Healer mana panel shown.")
    end
end
