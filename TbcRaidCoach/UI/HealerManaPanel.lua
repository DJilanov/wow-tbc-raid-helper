local ADDON_NAME, ns = ...
local Addon = TbcRaidCoach
local UI = Addon.UI

local MIN_ROWS = 3
local MAX_ROWS = 24
local MAX_CAST_ICONS = 5
local PANEL_WIDTH = 424
local PANEL_HEIGHT = 222
local PANEL_MIN_WIDTH = 224
local PANEL_MIN_HEIGHT = 132
local PANEL_MAX_WIDTH = 620
local PANEL_MAX_HEIGHT = 520
local MARGIN = 10
local ROW_CONTENT_PADDING = 8
local ROW_START_Y = -50
local ROW_AREA_OFFSET = 58
local ROW_HEIGHT = 17
local TOP_RAIL_HEIGHT = 34
local STATUS_Y = -25
local AVG_BAR_Y = -39
local AVG_BAR_HEIGHT = 4
local IDENTITY_ICON_SIZE = 14
local NAME_TEXT_OFFSET = IDENTITY_ICON_SIZE + 4
local SPELL_ICON_SIZE = 16
local ICON_GAP = 18
local HEALER_CASTS_X = 268
local RESTORE_WIDTH = 58
local RESTORE_HEIGHT = 20
local WHITE_TEXTURE = "Interface\\Buttons\\WHITE8X8"
local UNKNOWN_SPELL_ICON = "Interface\\Icons\\INV_Misc_QuestionMark"
local CLASS_ICON_TEXTURE = "Interface\\GLUES\\CHARACTERCREATE\\UI-CHARACTERCREATE-CLASSES"

local updatePanelLayout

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

local function safeFloor(value)
    return math.floor((tonumber(value) or 0) + 0.5)
end

local function formatManaLeft(seconds)
    seconds = tonumber(seconds)
    if not seconds then
        return "--"
    end
    seconds = math.max(0, safeFloor(seconds))
    if seconds >= 6000 then
        return "99m+"
    elseif seconds >= 600 then
        return tostring(math.floor(seconds / 60)) .. "m"
    elseif seconds >= 60 then
        return string.format("%d:%02d", math.floor(seconds / 60), seconds % 60)
    end
    return tostring(seconds) .. "s"
end

local function manaLeftColor(row)
    if not row then
        return UI.Theme.textMuted
    end
    local status = tostring(row.manaTrendStatus or "")
    if status == "stable" then
        return UI.Theme.arcane
    elseif status == "regen" then
        return UI.Theme.fel
    elseif status == "learning" then
        return UI.Theme.textMuted
    end
    local seconds = tonumber(row.manaLeftSeconds)
    if not seconds then
        return UI.Theme.textMuted
    elseif seconds <= 30 then
        return UI.Theme.ember
    elseif seconds <= 90 then
        return UI.Theme.gold
    elseif seconds <= 180 then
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

local function classIconTexCoords(classFile)
    if CLASS_ICON_TCOORDS and classFile and CLASS_ICON_TCOORDS[classFile] then
        return CLASS_ICON_TCOORDS[classFile]
    end
    return nil
end

local function detailsSpecIcon(row)
    if not row then
        return nil
    end
    local details = _G and (_G._detalhes or _G.Details) or nil
    local specId = row.specId or row.spec
    if details and details.cached_specs and row.guid then
        specId = details.cached_specs[row.guid] or specId
    end
    if details and specId and details.GetSpecIcon then
        local ok, texture, left, right, top, bottom = pcall(details.GetSpecIcon, details, specId, false)
        if ok and texture then
            return texture, left, right, top, bottom, "spec"
        end
    end
    if details and specId and details.class_specs_coords and details.class_specs_coords[specId] then
        local coords = details.class_specs_coords[specId]
        return "Interface\\AddOns\\Details\\images\\spec_icons_normal", coords[1], coords[2], coords[3], coords[4], "spec"
    end
    if row.specIcon then
        return row.specIcon, 0.08, 0.92, 0.08, 0.92, "spec"
    end
    return nil
end

local function applyIdentityIcon(button, row)
    if not button then
        return
    end
    local texture, left, right, top, bottom, source = detailsSpecIcon(row)
    if texture then
        button.icon:SetTexture(texture)
        button.icon:SetTexCoord(left or 0.08, right or 0.92, top or 0.08, bottom or 0.92)
        button._trcIconSource = source
    else
        local coords = classIconTexCoords(row and row.classFile or nil)
        if coords then
            button.icon:SetTexture(CLASS_ICON_TEXTURE)
            button.icon:SetTexCoord(coords[1], coords[2], coords[3], coords[4])
            button._trcIconSource = "class"
        else
            button.icon:SetTexture(UNKNOWN_SPELL_ICON)
            button.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
            button._trcIconSource = "unknown"
        end
    end
    button:SetScript("OnEnter", function(self)
        if not GameTooltip then
            return
        end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine(tostring(row and row.name or "Player"))
        if self._trcIconSource == "spec" then
            GameTooltip:AddLine("Spec icon", UI.Theme.textMuted.r, UI.Theme.textMuted.g, UI.Theme.textMuted.b, true)
        elseif row and row.classFile then
            GameTooltip:AddLine("Class " .. tostring(row.classFile), UI.Theme.textMuted.r, UI.Theme.textMuted.g, UI.Theme.textMuted.b, true)
        else
            GameTooltip:AddLine("Class unknown", UI.Theme.textMuted.r, UI.Theme.textMuted.g, UI.Theme.textMuted.b, true)
        end
        if row and row.roleSource and row.roleSource ~= "" then
            GameTooltip:AddLine("Source " .. tostring(row.roleSource), UI.Theme.textMuted.r, UI.Theme.textMuted.g, UI.Theme.textMuted.b, true)
        end
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", function()
        if GameTooltip then
            GameTooltip:Hide()
        end
    end)
    button:Show()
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

local function panelMode(addon)
    return addon:GetSetting("healerManaPanelMode") == "dps" and "dps" or "healers"
end

local function metricColor(value)
    if tonumber(value) and tonumber(value) > 0 then
        return UI.Theme.arcane
    end
    return UI.Theme.textMuted
end

local function rowAccentColor(row, mode)
    if not row then
        return UI.Theme.textMuted
    elseif mode == "dps" then
        return tonumber(row.dps) and tonumber(row.dps) > 0 and classColor(row.classFile) or UI.Theme.textMuted
    end
    return manaColor(row.manaPercent)
end

local function setRowChrome(widgets, row, mode, index)
    if not widgets then
        return
    end
    local hasData = row ~= nil
    local alpha = hasData and (index % 2 == 0 and 0.18 or 0.24) or 0.09
    local accent = rowAccentColor(row, mode)
    widgets.bg:SetVertexColor(UI.Theme.glassInner.r, UI.Theme.glassInner.g, UI.Theme.glassInner.b, alpha)
    widgets.topLine:SetVertexColor(accent.r, accent.g, accent.b, hasData and 0.26 or 0.08)
    widgets.accent:SetVertexColor(accent.r, accent.g, accent.b, hasData and 0.96 or 0.22)
    widgets.bg:Show()
    widgets.topLine:Show()
    widgets.accent:Show()
    if widgets.bottomLine then
        widgets.bottomLine:SetVertexColor(UI.Theme.arcane.r, UI.Theme.arcane.g, UI.Theme.arcane.b, hasData and 0.08 or 0.04)
        widgets.bottomLine:Show()
    end
    if widgets.metricBg then
        if hasData then
            widgets.metricBg:SetVertexColor(accent.r, accent.g, accent.b, 0.11)
            widgets.metricBg:Show()
        else
            widgets.metricBg:Hide()
        end
    end
end

local function setPoint(frame, point, relativeTo, relativePoint, x, y)
    frame:ClearAllPoints()
    frame:SetPoint(point, relativeTo, relativePoint, x, y)
end

local function setCastIconX(row, x, y)
    for iconIndex, icon in ipairs(row.icons or {}) do
        setPoint(icon, "TOPLEFT", icon:GetParent(), "TOPLEFT", x + (iconIndex - 1) * ICON_GAP, y)
    end
end

local function resizeProgressBar(bar, width)
    if not bar then
        return
    end
    width = math.max(1, math.floor(tonumber(width) or 1))
    bar:SetWidth(width)
    bar._trcWidth = width
end

local function createMeterTexture(parent, layer, color, alpha, blendMode)
    local texture = parent:CreateTexture(nil, layer or "ARTWORK")
    texture:SetTexture(WHITE_TEXTURE)
    texture:SetVertexColor(color.r, color.g, color.b, alpha or color.a or 1)
    if blendMode then
        texture:SetBlendMode(blendMode)
    end
    return texture
end

local function createThinProgressBar(parent, width, height)
    local bar = CreateFrame("Frame", nil, parent)
    bar:SetSize(width or 160, height or AVG_BAR_HEIGHT)
    bar._trcWidth = width or 160

    bar.track = createMeterTexture(bar, "BORDER", UI.Theme.glassInner, 0.4)
    bar.track:SetAllPoints(bar)

    bar.fill = createMeterTexture(bar, "ARTWORK", UI.Theme.arcane, 0.88, "ADD")
    bar.fill:SetPoint("LEFT", bar, "LEFT", 0, 0)
    bar.fill:SetHeight(height or AVG_BAR_HEIGHT)
    bar.fill:SetWidth(1)

    bar.spark = createMeterTexture(bar, "OVERLAY", UI.Theme.gold, 0.8, "ADD")
    bar.spark:SetPoint("LEFT", bar.fill, "RIGHT", -1, 0)
    bar.spark:SetSize(2, math.max(2, height or AVG_BAR_HEIGHT))

    function bar:SetProgress(value, color)
        local amount = math.max(0, math.min(1, tonumber(value) or 0))
        local fillWidth = math.max(1, self._trcWidth * amount)
        self.fill:SetWidth(fillWidth)
        if color then
            self.fill:SetVertexColor(color.r, color.g, color.b, color.a or 0.88)
            self.spark:SetVertexColor(color.r, color.g, color.b, color.a or 0.8)
        end
        if amount <= 0 then
            self.fill:Hide()
            self.spark:Hide()
        else
            self.fill:Show()
            self.spark:Show()
        end
    end

    bar:SetProgress(0, UI.Theme.arcane)
    return bar
end

local function visibleRowCount(frame)
    local height = frame and frame.GetHeight and frame:GetHeight() or PANEL_HEIGHT
    return math.max(MIN_ROWS, math.min(MAX_ROWS, math.floor(((height or PANEL_HEIGHT) - ROW_AREA_OFFSET) / ROW_HEIGHT)))
end

local function setShown(frame, shown)
    if not frame then
        return
    end
    if shown then
        frame:Show()
    else
        frame:Hide()
    end
end

local function createPanelChrome(frame)
    frame.meterTopWash = createMeterTexture(frame, "BORDER", UI.Theme.glassInner, 0.34)
    frame.meterTopWash:SetBlendMode("ADD")
    frame.meterTopGlow = createMeterTexture(frame, "ARTWORK", UI.Theme.arcane, 0.1, "ADD")
    frame.meterTopLine = createMeterTexture(frame, "ARTWORK", UI.Theme.gold, 0.58, "ADD")
    frame.meterLeftGlow = createMeterTexture(frame, "ARTWORK", UI.Theme.fel, 0.28, "ADD")
    frame.meterDivider = createMeterTexture(frame, "ARTWORK", UI.Theme.arcane, 0.18, "ADD")
    frame.meterStatusWash = createMeterTexture(frame, "BORDER", UI.Theme.glassInner, 0.18)
    frame.meterBottomLine = createMeterTexture(frame, "ARTWORK", UI.Theme.arcane, 0.18, "ADD")
end

local function layoutPanelChrome(frame, width, dpsMode)
    if not frame or not frame.meterTopWash then
        return
    end
    local showChrome = not (Addon.GetSetting and Addon:GetSetting("highContrast"))
    setShown(frame.meterTopWash, showChrome)
    setShown(frame.meterTopGlow, showChrome)
    setShown(frame.meterTopLine, showChrome)
    setShown(frame.meterLeftGlow, showChrome)
    setShown(frame.meterDivider, showChrome)
    setShown(frame.meterStatusWash, showChrome)
    setShown(frame.meterBottomLine, showChrome)
    if not showChrome then
        return
    end
    local accent = dpsMode and UI.Theme.violet or UI.Theme.arcane
    frame.meterTopWash:SetVertexColor(UI.Theme.glassInner.r, UI.Theme.glassInner.g, UI.Theme.glassInner.b, 0.34)
    setPoint(frame.meterTopWash, "TOPLEFT", frame, "TOPLEFT", 5, -5)
    frame.meterTopWash:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -5, -5)
    frame.meterTopWash:SetHeight(TOP_RAIL_HEIGHT)

    frame.meterTopGlow:SetVertexColor(accent.r, accent.g, accent.b, 0.13)
    setPoint(frame.meterTopGlow, "TOPLEFT", frame, "TOPLEFT", 7, -7)
    frame.meterTopGlow:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -7, -7)
    frame.meterTopGlow:SetHeight(16)

    frame.meterTopLine:SetVertexColor(UI.Theme.gold.r, UI.Theme.gold.g, UI.Theme.gold.b, dpsMode and 0.42 or 0.58)
    setPoint(frame.meterTopLine, "TOPLEFT", frame, "TOPLEFT", 12, -6)
    frame.meterTopLine:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -12, -6)
    frame.meterTopLine:SetHeight(1)

    frame.meterLeftGlow:SetVertexColor(accent.r, accent.g, accent.b, 0.42)
    setPoint(frame.meterLeftGlow, "TOPLEFT", frame, "TOPLEFT", 6, -10)
    frame.meterLeftGlow:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 6, 10)
    frame.meterLeftGlow:SetWidth(2)

    frame.meterDivider:SetVertexColor(accent.r, accent.g, accent.b, dpsMode and 0.18 or 0.24)
    setPoint(frame.meterDivider, "TOPLEFT", frame, "TOPLEFT", MARGIN + ROW_CONTENT_PADDING, AVG_BAR_Y - 4)
    frame.meterDivider:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -MARGIN - ROW_CONTENT_PADDING, AVG_BAR_Y - 4)
    frame.meterDivider:SetHeight(1)

    frame.meterStatusWash:SetVertexColor(UI.Theme.glassInner.r, UI.Theme.glassInner.g, UI.Theme.glassInner.b, width < 280 and 0.1 or 0.18)
    setPoint(frame.meterStatusWash, "TOPLEFT", frame, "TOPLEFT", MARGIN, STATUS_Y + 3)
    frame.meterStatusWash:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -MARGIN, STATUS_Y + 3)
    frame.meterStatusWash:SetHeight(13)

    frame.meterBottomLine:SetVertexColor(accent.r, accent.g, accent.b, 0.15)
    setPoint(frame.meterBottomLine, "BOTTOMLEFT", frame, "BOTTOMLEFT", 12, 6)
    frame.meterBottomLine:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -12, 6)
    frame.meterBottomLine:SetHeight(1)
end

local function castColumnWidth(iconCount)
    iconCount = math.max(0, math.min(MAX_CAST_ICONS, tonumber(iconCount) or 0))
    if iconCount <= 0 then
        return 0
    end
    return (iconCount - 1) * ICON_GAP + SPELL_ICON_SIZE
end

local function panelLayout(frame, mode)
    local width = frame and frame.GetWidth and frame:GetWidth() or PANEL_WIDTH
    local contentLeft = MARGIN + ROW_CONTENT_PADDING
    local contentRight = width - MARGIN - ROW_CONTENT_PADDING
    local nameX = contentLeft + NAME_TEXT_OFFSET
    local dpsMode = mode == "dps"
    local layout = {
        width = width,
        contentLeft = contentLeft,
        contentRight = contentRight,
        nameX = nameX,
        dpsMode = dpsMode,
        iconCount = 0,
        castWidth = 0,
        showCasts = false,
        showManaBar = false,
        showLeft = false,
        showDps = false,
        showHps = false,
        showPot = false,
    }

    if dpsMode then
        if width >= 380 then
            layout.iconCount = MAX_CAST_ICONS
            layout.showHps = true
        elseif width >= 320 then
            layout.iconCount = 3
            layout.showHps = true
        elseif width >= 270 then
            layout.iconCount = 2
            layout.showHps = false
        else
            layout.iconCount = 0
            layout.showHps = false
        end
        layout.showDps = true
        layout.castWidth = castColumnWidth(layout.iconCount)
        layout.showCasts = layout.iconCount > 0
        layout.castX = layout.showCasts and math.max(nameX + 92, contentRight - layout.castWidth) or nil
        local cursor = layout.showCasts and (layout.castX - 8) or contentRight
        if layout.showHps then
            layout.hpsX = cursor - 42
            cursor = layout.hpsX - 8
        end
        layout.dpsX = cursor - 42
        layout.nameWidth = math.max(44, layout.dpsX - nameX - 8)
        return layout
    end

    if width >= 420 then
        layout.iconCount = MAX_CAST_ICONS
        layout.showManaBar = true
        layout.showLeft = true
        layout.showDps = true
        layout.showHps = true
        layout.showPot = true
        layout.castWidth = castColumnWidth(layout.iconCount)
        layout.showCasts = true
        layout.castX = math.max(HEALER_CASTS_X, contentRight - layout.castWidth)
        layout.potX = layout.castX - 42
        layout.hpsX = layout.potX - 44
        layout.dpsX = layout.hpsX - 42
        layout.leftX = layout.dpsX - 42
        layout.manaX = layout.leftX - 32
        layout.barX = layout.manaX - 40
        layout.barWidth = math.max(28, layout.manaX - layout.barX - 4)
    elseif width >= 350 then
        layout.iconCount = 3
        layout.showManaBar = true
        layout.showLeft = true
        layout.showHps = true
        layout.castWidth = castColumnWidth(layout.iconCount)
        layout.showCasts = true
        layout.castX = contentRight - layout.castWidth
        layout.hpsX = layout.castX - 44
        layout.leftX = layout.hpsX - 42
        layout.manaX = layout.leftX - 32
        layout.barX = layout.manaX - 40
        layout.barWidth = math.max(28, layout.manaX - layout.barX - 4)
    elseif width >= 286 then
        layout.iconCount = 2
        layout.showManaBar = true
        layout.showLeft = true
        layout.castWidth = castColumnWidth(layout.iconCount)
        layout.showCasts = true
        layout.castX = contentRight - layout.castWidth
        layout.leftX = layout.castX - 42
        layout.manaX = layout.leftX - 36
        layout.barX = layout.manaX - 40
        layout.barWidth = math.max(28, layout.manaX - layout.barX - 4)
    else
        layout.iconCount = 0
        layout.showManaBar = false
        layout.showLeft = false
        layout.manaX = contentRight - 36
        layout.barX = nil
        layout.barWidth = 0
    end

    layout.nameWidth = math.max(44, (layout.barX or layout.manaX) - nameX - 4)
    return layout
end

local function createSpellIcon(parent)
    local button = CreateFrame("Button", nil, parent)
    button:SetSize(SPELL_ICON_SIZE, SPELL_ICON_SIZE)
    button.glow = button:CreateTexture(nil, "BORDER")
    button.glow:SetTexture(WHITE_TEXTURE)
    button.glow:SetPoint("TOPLEFT", button, "TOPLEFT", -1, 1)
    button.glow:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", 1, -1)
    button.glow:SetVertexColor(UI.Theme.arcane.r, UI.Theme.arcane.g, UI.Theme.arcane.b, 0.14)
    button.glow:SetBlendMode("ADD")
    button.icon = button:CreateTexture(nil, "ARTWORK")
    button.icon:SetAllPoints(button)
    button.icon:SetTexture(UNKNOWN_SPELL_ICON)
    button.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

    button.shade = button:CreateTexture(nil, "OVERLAY")
    button.shade:SetTexture(WHITE_TEXTURE)
    button.shade:SetPoint("BOTTOMLEFT", button, "BOTTOMLEFT", 0, 0)
    button.shade:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", 0, 0)
    button.shade:SetHeight(7)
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

local function createIdentityIcon(parent)
    local button = CreateFrame("Button", nil, parent)
    button:SetSize(IDENTITY_ICON_SIZE, IDENTITY_ICON_SIZE)
    button.icon = button:CreateTexture(nil, "ARTWORK")
    button.icon:SetAllPoints(button)
    button.icon:SetTexture(UNKNOWN_SPELL_ICON)
    button.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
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

function Addon:CreateHealerManaRestoreButton()
    if self.HealerManaRestoreButton then
        return self.HealerManaRestoreButton
    end

    local button = UI.CreateButton("TbcRaidCoachHealerManaRestoreButton", UIParent, "Meter", RESTORE_WIDTH, RESTORE_HEIGHT)
    button:SetFrameStrata("HIGH")
    UI.PositionFromSaved(button, self:GetSetting("healerManaRestoreButtonPosition"), "RIGHT", -84, -78)
    UI.MakeMovable(button, function(moved)
        if Addon.profile then
            Addon.profile.healerManaRestoreButtonPosition = Addon.profile.healerManaRestoreButtonPosition or {}
            UI.SavePosition(moved, Addon.profile.healerManaRestoreButtonPosition)
        end
    end)
    button:HookScript("OnDragStop", function(moved)
        moved.suppressRestoreClick = true
        if C_Timer and C_Timer.After then
            C_Timer.After(0, function()
                moved.suppressRestoreClick = nil
            end)
        end
    end)
    UI.SetButtonAccent(button, "selected")
    UI.AddTooltip(button, "Show Live Meter", "Restore the compact healer and DPS panel. Drag to move this button.")
    button:SetScript("OnClick", function(clicked)
        if clicked.suppressRestoreClick then
            clicked.suppressRestoreClick = nil
            return
        end
        Addon:ShowHealerManaPanel(true)
    end)
    button:Hide()

    self.HealerManaRestoreButton = button
    return button
end

function Addon:RefreshHealerManaRestoreButton()
    if self:GetSetting("showHealerManaPanel") == false and self:GetSetting("showHealerManaRestoreButton") ~= false then
        local button = self.HealerManaRestoreButton or self:CreateHealerManaRestoreButton()
        button:Show()
    elseif self.HealerManaRestoreButton then
        self.HealerManaRestoreButton:Hide()
    end
end

function Addon:ShowHealerManaPanel(manual)
    self:SetSetting("showHealerManaPanel", true)
    self:SetSetting("showHealerManaRestoreButton", true)
    self.healerManaPanelManualOpen = manual == true
    if self.HealerManaRestoreButton then
        self.HealerManaRestoreButton:Hide()
    end
    self:CreateHealerManaPanel()
    self:RefreshHealerManaPanel()
end

function Addon:SetHealerManaPanelMode(mode)
    mode = tostring(mode or ""):lower() == "dps" and "dps" or "healers"
    self:SetSetting("healerManaPanelMode", mode)
    self.healerManaPanelManualOpen = true
    if self.RefreshHealerManaPanel then
        self:RefreshHealerManaPanel()
    end
end

function Addon:HideHealerManaPanel(showRestore)
    self:SetSetting("showHealerManaPanel", false)
    self:SetSetting("showHealerManaRestoreButton", showRestore ~= false)
    self.healerManaPanelManualOpen = nil
    if self.HealerManaPanel then
        self.HealerManaPanel:Hide()
    end
    self:RefreshHealerManaRestoreButton()
end

local function createHealerRow(frame, index)
    local y = ROW_START_Y - (index - 1) * ROW_HEIGHT
    local row = {}
    row.bg = frame:CreateTexture(nil, "BORDER")
    row.bg:SetTexture(WHITE_TEXTURE)
    row.bg:SetVertexColor(UI.Theme.glassInner.r, UI.Theme.glassInner.g, UI.Theme.glassInner.b, 0.12)
    row.topLine = frame:CreateTexture(nil, "ARTWORK")
    row.topLine:SetTexture(WHITE_TEXTURE)
    row.topLine:SetVertexColor(UI.Theme.arcane.r, UI.Theme.arcane.g, UI.Theme.arcane.b, 0.12)
    row.topLine:SetBlendMode("ADD")
    row.accent = frame:CreateTexture(nil, "ARTWORK")
    row.accent:SetTexture(WHITE_TEXTURE)
    row.accent:SetVertexColor(UI.Theme.arcane.r, UI.Theme.arcane.g, UI.Theme.arcane.b, 0.78)
    row.accent:SetBlendMode("ADD")
    row.metricBg = frame:CreateTexture(nil, "BORDER")
    row.metricBg:SetTexture(WHITE_TEXTURE)
    row.metricBg:SetVertexColor(UI.Theme.arcane.r, UI.Theme.arcane.g, UI.Theme.arcane.b, 0.08)
    row.metricBg:SetBlendMode("ADD")
    row.bottomLine = frame:CreateTexture(nil, "ARTWORK")
    row.bottomLine:SetTexture(WHITE_TEXTURE)
    row.bottomLine:SetVertexColor(UI.Theme.arcane.r, UI.Theme.arcane.g, UI.Theme.arcane.b, 0.08)
    row.bottomLine:SetBlendMode("ADD")
    row.identity = createIdentityIcon(frame)
    row.identity:SetPoint("TOPLEFT", frame, "TOPLEFT", MARGIN, y)
    row.name = UI.CreateText(frame, "", "GameFontHighlightSmall", 58, "LEFT")
    row.name:SetPoint("TOPLEFT", frame, "TOPLEFT", MARGIN + NAME_TEXT_OFFSET, y)
    row.bar = UI.CreateProgressBar(nil, frame, 34, 8)
    row.bar:SetPoint("TOPLEFT", frame, "TOPLEFT", 72, y - 1)
    row.mana = UI.CreateText(frame, "", "GameFontHighlightSmall", 28, "RIGHT")
    row.mana:SetPoint("TOPLEFT", frame, "TOPLEFT", 108, y)
    row.left = UI.CreateText(frame, "", "GameFontHighlightSmall", 38, "RIGHT")
    row.left:SetPoint("TOPLEFT", frame, "TOPLEFT", 140, y)
    row.dps = UI.CreateText(frame, "", "GameFontHighlightSmall", 38, "RIGHT")
    row.dps:SetPoint("TOPLEFT", frame, "TOPLEFT", 182, y)
    row.hps = UI.CreateText(frame, "", "GameFontHighlightSmall", 38, "RIGHT")
    row.hps:SetPoint("TOPLEFT", frame, "TOPLEFT", 224, y)
    row.potion = UI.CreateText(frame, "", "GameFontHighlightSmall", 36, "LEFT")
    row.potion:SetPoint("TOPLEFT", frame, "TOPLEFT", 268, y)
    row.icons = {}
    for iconIndex = 1, MAX_CAST_ICONS do
        local icon = createSpellIcon(frame)
        icon:SetPoint("TOPLEFT", frame, "TOPLEFT", HEALER_CASTS_X + (iconIndex - 1) * ICON_GAP, y)
        row.icons[iconIndex] = icon
    end
    row.empty = UI.CreateText(frame, "", "GameFontHighlightSmall", 230, "LEFT")
    row.empty:SetPoint("TOPLEFT", frame, "TOPLEFT", 72, y)
    row.empty:SetTextColor(UI.Theme.textMuted.r, UI.Theme.textMuted.g, UI.Theme.textMuted.b, 1)
    frame.rows[index] = row
    return row
end

local function ensureHealerRows(frame, count)
    frame.rows = frame.rows or {}
    for index = 1, count do
        if not frame.rows[index] then
            createHealerRow(frame, index)
        end
    end
end

local function hideHealerRow(widgets)
    if not widgets then
        return
    end
    widgets.name:SetText("")
    widgets.mana:SetText("")
    widgets.left:SetText("")
    widgets.dps:SetText("")
    widgets.hps:SetText("")
    widgets.potion:SetText("")
    widgets.empty:SetText("")
    for _, icon in ipairs(widgets.icons or {}) do
        icon:Hide()
    end
    widgets.bg:Hide()
    widgets.topLine:Hide()
    widgets.accent:Hide()
    if widgets.metricBg then
        widgets.metricBg:Hide()
    end
    if widgets.bottomLine then
        widgets.bottomLine:Hide()
    end
    widgets.identity:Hide()
    widgets.name:Hide()
    widgets.bar:Hide()
    widgets.mana:Hide()
    widgets.left:Hide()
    widgets.dps:Hide()
    widgets.hps:Hide()
    widgets.potion:Hide()
    widgets.empty:Hide()
end

local function resizeHealerManaPanel(frame)
    local rowCount = visibleRowCount(frame)
    ensureHealerRows(frame, rowCount)
    if updatePanelLayout then
        updatePanelLayout(frame, panelMode(Addon))
    end
    if frame._trcVisibleRowCount ~= rowCount then
        frame._trcVisibleRowCount = rowCount
        if Addon.RefreshHealerManaPanel then
            Addon:RefreshHealerManaPanel()
        end
    end
end

function Addon:CreateHealerManaPanel()
    if self.HealerManaPanel then
        return self.HealerManaPanel
    end

    local frame = UI.CreatePanel("TbcRaidCoachHealerManaPanel", UIParent, PANEL_WIDTH, PANEL_HEIGHT, 0.02, 0.032, 0.044, 0.94)
    frame:SetFrameStrata("HIGH")
    frame:Hide()
    if UI.PositionAndSizeFromSaved then
        UI.PositionAndSizeFromSaved(
            frame,
            self:GetSetting("healerManaPanelPosition"),
            self:GetSetting("healerManaPanelSize"),
            "RIGHT",
            -84,
            -78,
            PANEL_WIDTH,
            PANEL_HEIGHT,
            PANEL_MIN_WIDTH,
            PANEL_MIN_HEIGHT,
            PANEL_MAX_WIDTH,
            PANEL_MAX_HEIGHT
        )
    else
        UI.PositionFromSaved(frame, self:GetSetting("healerManaPanelPosition"), "RIGHT", -84, -78)
    end
    UI.MakeMovable(frame, function(moved)
        if Addon.profile then
            Addon.profile.healerManaPanelPosition = Addon.profile.healerManaPanelPosition or {}
            UI.SavePosition(moved, Addon.profile.healerManaPanelPosition)
        end
    end)

    createPanelChrome(frame)

    frame.title = UI.CreateText(frame, "Healers", "GameFontNormalSmall", 58, "LEFT")
    frame.title:SetPoint("TOPLEFT", frame, "TOPLEFT", MARGIN, -8)
    frame.title:SetTextColor(UI.Theme.gold.r, UI.Theme.gold.g, UI.Theme.gold.b, 1)

    frame.modeButton = UI.CreateButton(nil, frame, "DPS", 36, 16)
    frame.modeButton:SetPoint("TOPLEFT", frame, "TOPLEFT", 70, -6)
    UI.SetButtonAccent(frame.modeButton, "expanded")
    frame.modeButton:SetScript("OnClick", function()
        Addon:SetHealerManaPanelMode(panelMode(Addon) == "dps" and "healers" or "dps")
    end)
    UI.AddTooltip(frame.modeButton, "Panel Mode", "Switch between healer mana and DPS views.")

    frame.summary = UI.CreateText(frame, "Avg --", "GameFontNormalSmall", 74, "RIGHT")
    frame.summary:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -72, -8)
    frame.summary:SetTextColor(UI.Theme.arcane.r, UI.Theme.arcane.g, UI.Theme.arcane.b, 1)

    frame.openButton = UI.CreateButton(nil, frame, "Open", 38, 16)
    frame.openButton:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -31, -6)
    UI.SetButtonAccent(frame.openButton, "selected")
    frame.openButton:SetScript("OnClick", function()
        Addon:NavigateToRoute("tools.healermana")
    end)

    frame.hideButton = UI.CreateButton(nil, frame, "X", 18, 16)
    frame.hideButton:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -MARGIN, -6)
    UI.SetButtonAccent(frame.hideButton, "muted")
    frame.hideButton:SetScript("OnClick", function()
        Addon:HideHealerManaPanel()
        Addon:Print("Live meter hidden. Click Meter to restore it, or use /coach healers on.")
    end)

    frame.status = UI.CreateText(frame, "Waiting", "GameFontHighlightSmall", 190, "LEFT")
    frame.status:SetPoint("TOPLEFT", frame, "TOPLEFT", MARGIN, STATUS_Y)
    frame.status:SetTextColor(UI.Theme.textMuted.r, UI.Theme.textMuted.g, UI.Theme.textMuted.b, 1)
    if frame.status.SetWordWrap then
        frame.status:SetWordWrap(false)
    end

    frame.avgBar = createThinProgressBar(frame, PANEL_WIDTH - MARGIN * 2, AVG_BAR_HEIGHT)
    frame.avgBar:SetPoint("TOPLEFT", frame, "TOPLEFT", MARGIN, AVG_BAR_Y)

    frame.headerName = UI.CreateText(frame, "Healer", "GameFontNormalSmall", 58, "LEFT")
    frame.headerName:SetPoint("TOPLEFT", frame, "TOPLEFT", MARGIN, -59)
    frame.headerName:SetTextColor(UI.Theme.textMuted.r, UI.Theme.textMuted.g, UI.Theme.textMuted.b, 1)

    frame.headerMana = UI.CreateText(frame, "Mana", "GameFontNormalSmall", 62, "LEFT")
    frame.headerMana:SetPoint("TOPLEFT", frame, "TOPLEFT", 72, -59)
    frame.headerMana:SetTextColor(UI.Theme.textMuted.r, UI.Theme.textMuted.g, UI.Theme.textMuted.b, 1)

    frame.headerLeft = UI.CreateText(frame, "Left", "GameFontNormalSmall", 38, "RIGHT")
    frame.headerLeft:SetPoint("TOPLEFT", frame, "TOPLEFT", 140, -59)
    frame.headerLeft:SetTextColor(UI.Theme.textMuted.r, UI.Theme.textMuted.g, UI.Theme.textMuted.b, 1)

    frame.headerDps = UI.CreateText(frame, "DPS", "GameFontNormalSmall", 38, "RIGHT")
    frame.headerDps:SetPoint("TOPLEFT", frame, "TOPLEFT", 182, -59)
    frame.headerDps:SetTextColor(UI.Theme.textMuted.r, UI.Theme.textMuted.g, UI.Theme.textMuted.b, 1)

    frame.headerHps = UI.CreateText(frame, "HPS", "GameFontNormalSmall", 38, "RIGHT")
    frame.headerHps:SetPoint("TOPLEFT", frame, "TOPLEFT", 224, -59)
    frame.headerHps:SetTextColor(UI.Theme.textMuted.r, UI.Theme.textMuted.g, UI.Theme.textMuted.b, 1)

    frame.headerPot = UI.CreateText(frame, "Pot", "GameFontNormalSmall", 34, "LEFT")
    frame.headerPot:SetPoint("TOPLEFT", frame, "TOPLEFT", 268, -59)
    frame.headerPot:SetTextColor(UI.Theme.textMuted.r, UI.Theme.textMuted.g, UI.Theme.textMuted.b, 1)

    frame.headerSpells = UI.CreateText(frame, "Casts", "GameFontNormalSmall", 96, "LEFT")
    frame.headerSpells:SetPoint("TOPLEFT", frame, "TOPLEFT", HEALER_CASTS_X, -59)
    frame.headerSpells:SetTextColor(UI.Theme.textMuted.r, UI.Theme.textMuted.g, UI.Theme.textMuted.b, 1)

    frame.rows = {}
    ensureHealerRows(frame, visibleRowCount(frame))

    frame.elapsed = 0
    frame:SetScript("OnUpdate", function(self, elapsed)
        if self._trcIsResizing then
            self.elapsed = 0
            return
        end
        self.elapsed = (self.elapsed or 0) + (elapsed or 0)
        if self.elapsed >= 0.5 then
            self.elapsed = 0
            Addon:RefreshHealerManaPanel()
        end
    end)

    self.HealerManaPanel = frame
    if UI.MakeResizable then
        UI.MakeResizable(frame, {
            minWidth = PANEL_MIN_WIDTH,
            minHeight = PANEL_MIN_HEIGHT,
            maxWidth = PANEL_MAX_WIDTH,
            maxHeight = PANEL_MAX_HEIGHT,
            saveCallback = function(resized)
                if Addon.profile then
                    Addon.profile.healerManaPanelPosition = Addon.profile.healerManaPanelPosition or {}
                    Addon.profile.healerManaPanelSize = Addon.profile.healerManaPanelSize or {}
                    UI.SavePosition(resized, Addon.profile.healerManaPanelPosition)
                    UI.SaveSize(resized, Addon.profile.healerManaPanelSize)
                end
            end,
            onResize = function()
                resizeHealerManaPanel(frame)
            end,
            onResizeStop = function()
                if Addon.RefreshHealerManaPanel then
                    Addon:RefreshHealerManaPanel()
                end
            end,
        })
    end
    return frame
end

function updatePanelLayout(frame, mode)
    local layout = panelLayout(frame, mode)
    local dpsMode = layout.dpsMode
    local width = layout.width
    local contentRight = layout.contentRight
    local nameX = layout.nameX
    frame._trcPanelLayout = layout

    layoutPanelChrome(frame, width, dpsMode)
    frame.title:SetText(dpsMode and "DPS" or "Healers")
    local titleColor = dpsMode and UI.Theme.violet or UI.Theme.gold
    frame.title:SetTextColor(titleColor.r, titleColor.g, titleColor.b, 1)
    frame.title:SetWidth(width < 280 and 44 or 58)
    frame.modeButton:SetText(dpsMode and "Heal" or "DPS")
    setPoint(frame.modeButton, "TOPLEFT", frame, "TOPLEFT", width < 280 and 56 or 70, -6)
    UI.SetButtonAccent(frame.modeButton, dpsMode and "selected" or "expanded")
    setShown(frame.openButton, width >= 300)
    setPoint(frame.summary, "TOPRIGHT", frame, "TOPRIGHT", width >= 300 and -72 or -34, -8)
    frame.summary:SetWidth(width < 280 and 70 or 74)
    setPoint(frame.status, "TOPLEFT", frame, "TOPLEFT", MARGIN + ROW_CONTENT_PADDING, STATUS_Y)
    frame.status:SetWidth(math.max(96, width - MARGIN * 2 - ROW_CONTENT_PADDING * 2))
    resizeProgressBar(frame.avgBar, width - MARGIN * 2 - ROW_CONTENT_PADDING * 2)
    setPoint(frame.avgBar, "TOPLEFT", frame, "TOPLEFT", MARGIN + ROW_CONTENT_PADDING, AVG_BAR_Y)
    setShown(frame.avgBar, not dpsMode)
    setShown(frame.headerName, false)
    setShown(frame.headerMana, false)
    setShown(frame.headerLeft, false)
    setShown(frame.headerDps, false)
    setShown(frame.headerHps, false)
    setShown(frame.headerPot, false)
    setShown(frame.headerSpells, false)

    for index, row in ipairs(frame.rows or {}) do
        local y = ROW_START_Y - (index - 1) * ROW_HEIGHT
        setPoint(row.bg, "TOPLEFT", frame, "TOPLEFT", MARGIN, y + 2)
        row.bg:SetSize(math.max(120, width - MARGIN * 2), ROW_HEIGHT - 2)
        setPoint(row.topLine, "TOPLEFT", row.bg, "TOPLEFT", 6, 0)
        row.topLine:SetSize(math.max(24, width - MARGIN * 2 - 14), 1)
        setPoint(row.accent, "TOPLEFT", row.bg, "TOPLEFT", 0, -1)
        row.accent:SetSize(3, ROW_HEIGHT - 3)
        if row.bottomLine then
            setPoint(row.bottomLine, "BOTTOMLEFT", row.bg, "BOTTOMLEFT", 6, 1)
            row.bottomLine:SetSize(math.max(24, width - MARGIN * 2 - 18), 1)
        end
        setPoint(row.identity, "TOPLEFT", frame, "TOPLEFT", layout.contentLeft, y)
        if dpsMode then
            row.name:SetWidth(layout.nameWidth)
            row.mana:SetWidth(42)
            row.left:SetWidth(38)
            row.dps:SetWidth(42)
            if row.metricBg then
                setPoint(row.metricBg, "TOPLEFT", frame, "TOPLEFT", math.max(layout.contentLeft, layout.dpsX - 5), y + 3)
                row.metricBg:SetSize(52, ROW_HEIGHT - 6)
            end
            setPoint(row.name, "TOPLEFT", frame, "TOPLEFT", nameX, y)
            setPoint(row.mana, "TOPLEFT", frame, "TOPLEFT", layout.dpsX, y)
            setPoint(row.left, "TOPLEFT", frame, "TOPLEFT", layout.dpsX, y)
            setPoint(row.dps, "TOPLEFT", frame, "TOPLEFT", layout.hpsX or layout.dpsX, y)
            setPoint(row.empty, "TOPLEFT", frame, "TOPLEFT", math.min(layout.dpsX, 90), y)
            row.empty:SetWidth(math.max(120, contentRight - math.min(layout.dpsX, 90)))
            setCastIconX(row, layout.castX or contentRight, y)
        else
            row.name:SetWidth(layout.nameWidth)
            row.mana:SetWidth(layout.showManaBar and 28 or 34)
            row.left:SetWidth(38)
            row.dps:SetWidth(38)
            if row.metricBg then
                local metricX = layout.showManaBar and layout.barX or layout.manaX
                local metricRight = layout.showManaBar and (layout.manaX + 30) or (layout.manaX + 36)
                setPoint(row.metricBg, "TOPLEFT", frame, "TOPLEFT", math.max(layout.contentLeft, metricX - 4), y + 3)
                row.metricBg:SetSize(math.max(30, metricRight - metricX + 8), ROW_HEIGHT - 6)
            end
            setPoint(row.name, "TOPLEFT", frame, "TOPLEFT", nameX, y)
            if layout.showManaBar then
                resizeProgressBar(row.bar, layout.barWidth)
                setPoint(row.bar, "TOPLEFT", frame, "TOPLEFT", layout.barX, y - 1)
            end
            setPoint(row.mana, "TOPLEFT", frame, "TOPLEFT", layout.manaX, y)
            setPoint(row.left, "TOPLEFT", frame, "TOPLEFT", layout.leftX or layout.manaX, y)
            setPoint(row.dps, "TOPLEFT", frame, "TOPLEFT", layout.dpsX or layout.manaX, y)
            setPoint(row.hps, "TOPLEFT", frame, "TOPLEFT", layout.hpsX or layout.manaX, y)
            setPoint(row.potion, "TOPLEFT", frame, "TOPLEFT", layout.potX or layout.manaX, y)
            setPoint(row.empty, "TOPLEFT", frame, "TOPLEFT", layout.barX or layout.manaX, y)
            row.empty:SetWidth(math.max(120, contentRight - (layout.barX or layout.manaX)))
            setCastIconX(row, layout.castX or contentRight, y)
        end
    end
end

function Addon:RefreshHealerManaPanel()
    if self:GetSetting("showHealerManaPanel") == false then
        if self.HealerManaPanel then
            self.HealerManaPanel:Hide()
        end
        self:RefreshHealerManaRestoreButton()
        return
    end

    if self.HealerManaRestoreButton then
        self.HealerManaRestoreButton:Hide()
    end

    local frame = self.HealerManaPanel or self:CreateHealerManaPanel()
    if not frame then
        return
    end

    local mode = panelMode(self)
    local rowCount = visibleRowCount(frame)
    ensureHealerRows(frame, rowCount)
    updatePanelLayout(frame, mode)
    local layout = frame._trcPanelLayout or panelLayout(frame, mode)
    frame._trcVisibleRowCount = rowCount
    local summary = self.UpdateHealerMonitorMana and self:UpdateHealerMonitorMana() or nil
    local rows = self.GetHealerMonitorDisplayRows and self:GetHealerMonitorDisplayRows(rowCount, mode) or {}
    if #rows == 0 and not fightContext(self) and not self.healerManaPanelManualOpen then
        frame:Hide()
        return
    end

    if mode == "dps" then
        local totalDps = 0
        local totalHps = 0
        for _, row in ipairs(rows) do
            totalDps = totalDps + (tonumber(row.dps) or 0)
            totalHps = totalHps + (tonumber(row.hps) or 0)
        end
        frame.summary:SetText("DPS " .. tostring(self.FormatHealerMonitorRate and self:FormatHealerMonitorRate(totalDps) or "0"))
        frame.summary:SetTextColor(metricColor(totalDps).r, metricColor(totalDps).g, metricColor(totalDps).b, 1)
        frame.status:SetText(tostring(#rows) .. " players / HPS " .. tostring(self.FormatHealerMonitorRate and self:FormatHealerMonitorRate(totalHps) or "0"))
    else
        local color = manaColor(summary and summary.averagePercent or nil)
        if summary and summary.averagePercent then
            frame.summary:SetText("Avg " .. tostring(summary.averagePercent) .. "%")
            frame.summary:SetTextColor(color.r, color.g, color.b, 1)
            local leftText = summary.manaLeftSeconds and formatManaLeft(summary.manaLeftSeconds) or tostring(summary.manaLeftText or "Learn")
            frame.status:SetText(tostring(summary.status or "Stable") .. " " .. tostring(summary.knownMana or 0) .. "/" .. tostring(summary.activeHealers or 0) .. " / left " .. leftText)
            frame.avgBar:SetProgress((summary.averagePercent or 0) / 100, color)
        else
            frame.summary:SetText("Avg --")
            frame.summary:SetTextColor(UI.Theme.textMuted.r, UI.Theme.textMuted.g, UI.Theme.textMuted.b, 1)
            frame.status:SetText("Waiting")
            frame.avgBar:SetProgress(0, UI.Theme.textMuted)
        end
    end

    for index = 1, rowCount do
        local widgets = frame.rows[index]
        local row = rows[index]
        if row then
            local nameColor = classColor(row.classFile)
            setRowChrome(widgets, row, mode, index)
            widgets.name:SetText(row.name or (mode == "dps" and "Player" or "Healer"))
            widgets.name:SetTextColor(nameColor.r, nameColor.g, nameColor.b, 1)
            applyIdentityIcon(widgets.identity, row)

            if mode == "dps" then
                local dpsColor = metricColor(row.dps)
                local hpsColor = metricColor(row.hps)
                widgets.bar:Hide()
                widgets.mana:SetText(row.dpsText or "0")
                widgets.mana:SetTextColor(dpsColor.r, dpsColor.g, dpsColor.b, 1)
                widgets.left:SetText("")
                widgets.dps:SetText(layout.showHps and (row.hpsText or "0") or "")
                widgets.dps:SetTextColor(hpsColor.r, hpsColor.g, hpsColor.b, 1)
                widgets.hps:SetText("")
                widgets.potion:SetText("")
                widgets.left:Hide()
                setShown(widgets.dps, layout.showHps)
                widgets.hps:Hide()
                widgets.potion:Hide()
            else
                local rowColor = manaColor(row.manaPercent)
                local leftColor = manaLeftColor(row)
                local dpsColor = metricColor(row.dps)
                local hpsColor = metricColor(row.hps)
                widgets.bar:SetProgress((row.manaPercent or 0) / 100, rowColor)
                widgets.mana:SetText(row.manaPercent and (tostring(row.manaPercent) .. "%") or "?")
                widgets.mana:SetTextColor(rowColor.r, rowColor.g, rowColor.b, 1)
                widgets.left:SetText(layout.showLeft and (row.manaLeftSeconds and formatManaLeft(row.manaLeftSeconds) or tostring(row.manaLeftText or "Learn")) or "")
                widgets.left:SetTextColor(leftColor.r, leftColor.g, leftColor.b, 1)
                widgets.dps:SetText(layout.showDps and (row.dpsText or "0") or "")
                widgets.dps:SetTextColor(dpsColor.r, dpsColor.g, dpsColor.b, 1)
                widgets.hps:SetText(layout.showHps and (row.hpsText or "0") or "")
                widgets.hps:SetTextColor(hpsColor.r, hpsColor.g, hpsColor.b, 1)
                widgets.potion:SetText(layout.showPot and (row.potionText or "?") or "")
                if row.potionReady then
                    widgets.potion:SetTextColor(UI.Theme.fel.r, UI.Theme.fel.g, UI.Theme.fel.b, 1)
                elseif row.potionKnown then
                    widgets.potion:SetTextColor(UI.Theme.gold.r, UI.Theme.gold.g, UI.Theme.gold.b, 1)
                else
                    widgets.potion:SetTextColor(UI.Theme.textMuted.r, UI.Theme.textMuted.g, UI.Theme.textMuted.b, 1)
                end
                setShown(widgets.bar, layout.showManaBar)
                setShown(widgets.left, layout.showLeft)
                setShown(widgets.dps, layout.showDps)
                setShown(widgets.hps, layout.showHps)
                setShown(widgets.potion, layout.showPot)
            end
            for iconIndex, icon in ipairs(widgets.icons or {}) do
                if layout.showCasts and iconIndex <= (layout.iconCount or 0) then
                    setSpellIcon(icon, row.spells and row.spells[iconIndex] or nil, iconIndex)
                else
                    icon:Hide()
                end
            end
            widgets.empty:SetText("")
            widgets.identity:Show()
            widgets.name:Show()
            widgets.mana:Show()
            setShown(widgets.dps, mode == "dps" and layout.showHps or layout.showDps)
            widgets.empty:Hide()
        elseif index == 1 and #rows == 0 then
            setRowChrome(widgets, nil, mode, index)
            widgets.name:SetText("No data")
            widgets.name:SetTextColor(UI.Theme.textMuted.r, UI.Theme.textMuted.g, UI.Theme.textMuted.b, 1)
            widgets.bar:SetProgress(0, UI.Theme.textMuted)
            widgets.mana:SetText("")
            widgets.left:SetText("")
            widgets.dps:SetText("")
            widgets.hps:SetText("")
            widgets.potion:SetText("")
            widgets.empty:SetText(mode == "dps" and "No DPS data" or "No healer data")
            for _, icon in ipairs(widgets.icons or {}) do
                icon:Hide()
            end
            widgets.identity:Hide()
            widgets.name:Show()
            widgets.bar:Hide()
            widgets.mana:Show()
            widgets.left:Hide()
            widgets.dps:Hide()
            widgets.hps:Hide()
            widgets.potion:Hide()
            widgets.empty:Show()
        else
            hideHealerRow(widgets)
        end
    end
    for index = rowCount + 1, #(frame.rows or {}) do
        hideHealerRow(frame.rows[index])
    end

    frame:Show()
end

function Addon:ToggleHealerManaPanel()
    local enabled = self:GetSetting("showHealerManaPanel") ~= false
    if enabled then
        self:HideHealerManaPanel()
        self:Print("Healer mana panel hidden.")
    else
        self:ShowHealerManaPanel(true)
        self:Print("Healer mana panel shown.")
    end
end
