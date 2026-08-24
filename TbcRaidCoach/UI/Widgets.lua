local ADDON_NAME, ns = ...
local Addon = TbcRaidCoach

local UI = {}
Addon.UI = UI

local WHITE_TEXTURE = "Interface\\Buttons\\WHITE8X8"
local BORDER_TEXTURE = "Interface\\Tooltips\\UI-Tooltip-Border"

UI.Theme = {
    glass = { r = 0.018, g = 0.032, b = 0.045, a = 0.88 },
    glassStrong = { r = 0.025, g = 0.04, b = 0.06, a = 0.96 },
    glassInner = { r = 0.06, g = 0.12, b = 0.14, a = 0.28 },
    button = { r = 0.035, g = 0.055, b = 0.07, a = 0.92 },
    buttonSelected = { r = 0.16, g = 0.11, b = 0.035, a = 0.96 },
    border = { r = 0.24, g = 0.78, b = 0.95, a = 0.86 },
    borderSoft = { r = 0.15, g = 0.45, b = 0.55, a = 0.72 },
    arcane = { r = 0.42, g = 0.88, b = 1.0, a = 1 },
    fel = { r = 0.52, g = 1.0, b = 0.34, a = 1 },
    violet = { r = 0.48, g = 0.28, b = 0.9, a = 1 },
    gold = { r = 1.0, g = 0.78, b = 0.25, a = 1 },
    ember = { r = 1.0, g = 0.38, b = 0.22, a = 1 },
    text = { r = 0.9, g = 0.96, b = 1.0, a = 1 },
    textMuted = { r = 0.66, g = 0.78, b = 0.86, a = 1 },
}

UI.RaidThemes = {
    karazhan = {
        phase = 1,
        phaseLabel = "Phase 1",
        accent = "arcane_tower",
        primary = { r = 0.62, g = 0.38, b = 1.0, a = 1 },
        secondary = { r = 1.0, g = 0.78, b = 0.25, a = 1 },
    },
    gruuls_lair = {
        phase = 1,
        phaseLabel = "Phase 1",
        accent = "ogre",
        primary = { r = 0.86, g = 0.56, b = 0.24, a = 1 },
        secondary = { r = 0.52, g = 0.86, b = 1.0, a = 1 },
    },
    magtheridons_lair = {
        phase = 1,
        phaseLabel = "Phase 1",
        accent = "fel_prison",
        primary = { r = 0.52, g = 1.0, b = 0.34, a = 1 },
        secondary = { r = 1.0, g = 0.38, b = 0.22, a = 1 },
    },
    serpentshrine_cavern = {
        phase = 2,
        phaseLabel = "Phase 2",
        accent = "water",
        primary = { r = 0.18, g = 0.86, b = 0.86, a = 1 },
        secondary = { r = 0.24, g = 0.5, b = 0.95, a = 1 },
    },
    tempest_keep = {
        phase = 2,
        phaseLabel = "Phase 2",
        accent = "arcane",
        primary = { r = 0.42, g = 0.88, b = 1.0, a = 1 },
        secondary = { r = 0.62, g = 0.38, b = 1.0, a = 1 },
    },
    mount_hyjal = {
        phase = 3,
        phaseLabel = "Phase 3",
        accent = "nature",
        primary = { r = 0.52, g = 1.0, b = 0.34, a = 1 },
        secondary = { r = 1.0, g = 0.72, b = 0.24, a = 1 },
    },
    black_temple = {
        phase = 3,
        phaseLabel = "Phase 3",
        accent = "fel",
        primary = { r = 0.52, g = 1.0, b = 0.34, a = 1 },
        secondary = { r = 0.9, g = 0.2, b = 0.8, a = 1 },
    },
    zulaman = {
        phase = 4,
        phaseLabel = "Phase 4",
        accent = "amani",
        primary = { r = 1.0, g = 0.62, b = 0.18, a = 1 },
        secondary = { r = 0.18, g = 0.78, b = 0.48, a = 1 },
    },
    sunwell_plateau = {
        phase = 5,
        phaseLabel = "Phase 5",
        accent = "sunwell",
        primary = { r = 1.0, g = 0.78, b = 0.25, a = 1 },
        secondary = { r = 0.95, g = 0.28, b = 0.42, a = 1 },
    },
}

local function template(name)
    if BackdropTemplateMixin then
        return name and (name .. ",BackdropTemplate") or "BackdropTemplate"
    end
    return name
end

local function applyColor(region, color, alpha)
    if not region or not color then
        return
    end
    region:SetVertexColor(color.r, color.g, color.b, alpha or color.a or 1)
end

local function createColorTexture(parent, layer, color, alpha)
    local texture = parent:CreateTexture(nil, layer or "ARTWORK")
    texture:SetTexture(WHITE_TEXTURE)
    applyColor(texture, color, alpha)
    return texture
end

function UI.GetRaidTheme(raidId)
    return UI.RaidThemes[raidId] or {
        phase = 0,
        phaseLabel = "Raid",
        accent = "arcane",
        primary = UI.Theme.arcane,
        secondary = UI.Theme.gold,
    }
end

function UI.GetPriorityState(priority)
    local value = priority
    if Addon.GetAlertPriority then
        value = Addon:GetAlertPriority(priority)
    end
    value = tonumber(value) or 0
    if value >= 90 then
        return "danger", "Survival", "This mechanic can kill or heavily punish you if you react late."
    elseif value >= 75 then
        return "selected", "Assigned Job", "This mechanic expects a named player, rotation, interrupt, dispel, soak, or raid job."
    elseif value >= 60 then
        return "expanded", "Role Tip", "This mechanic has role-specific guidance for tanks, healers, melee, ranged, or raid leads."
    end
    return nil, "Awareness", "This is useful raid context, but it is usually not your immediate personal danger."
end

local function addDecor(frame, region)
    frame._trcDecor = frame._trcDecor or {}
    table.insert(frame._trcDecor, region)
    return region
end

function UI.SetDecorVisible(frame, visible)
    if not frame or not frame._trcDecor then
        return
    end
    for _, region in ipairs(frame._trcDecor) do
        if visible then
            region:Show()
        else
            region:Hide()
        end
    end
end

function UI.DecoratePanel(frame)
    if not frame then
        return
    end
    if frame._trcGlassDecorated then
        UI.SetDecorVisible(frame, true)
        return
    end

    local theme = UI.Theme
    frame._trcGlassDecorated = true

    local glow = addDecor(frame, createColorTexture(frame, "BACKGROUND", theme.arcane, 0.08))
    glow:SetPoint("TOPLEFT", frame, "TOPLEFT", -5, 5)
    glow:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 5, -5)
    glow:SetBlendMode("ADD")

    local inner = addDecor(frame, createColorTexture(frame, "BORDER", theme.glassInner, theme.glassInner.a))
    inner:SetPoint("TOPLEFT", frame, "TOPLEFT", 4, -4)
    inner:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -4, 4)
    inner:SetBlendMode("ADD")

    local topWash = addDecor(frame, createColorTexture(frame, "ARTWORK", theme.violet, 0.16))
    topWash:SetPoint("TOPLEFT", frame, "TOPLEFT", 4, -4)
    topWash:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -4, -4)
    topWash:SetHeight(30)
    topWash:SetBlendMode("ADD")

    local topLine = addDecor(frame, createColorTexture(frame, "ARTWORK", theme.gold, 0.72))
    topLine:SetPoint("TOPLEFT", frame, "TOPLEFT", 10, -4)
    topLine:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -10, -4)
    topLine:SetHeight(1)
    topLine:SetBlendMode("ADD")

    local leftLine = addDecor(frame, createColorTexture(frame, "ARTWORK", theme.fel, 0.38))
    leftLine:SetPoint("TOPLEFT", frame, "TOPLEFT", 4, -10)
    leftLine:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 4, 10)
    leftLine:SetWidth(2)
    leftLine:SetBlendMode("ADD")

    local bottomLine = addDecor(frame, createColorTexture(frame, "ARTWORK", theme.arcane, 0.26))
    bottomLine:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 10, 4)
    bottomLine:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -10, 4)
    bottomLine:SetHeight(1)
    bottomLine:SetBlendMode("ADD")

    local cornerTop = addDecor(frame, createColorTexture(frame, "OVERLAY", theme.gold, 0.86))
    cornerTop:SetPoint("TOPLEFT", frame, "TOPLEFT", 11, -9)
    cornerTop:SetSize(32, 2)
    cornerTop:SetBlendMode("ADD")

    local cornerLeft = addDecor(frame, createColorTexture(frame, "OVERLAY", theme.fel, 0.58))
    cornerLeft:SetPoint("TOPLEFT", frame, "TOPLEFT", 11, -9)
    cornerLeft:SetSize(2, 32)
    cornerLeft:SetBlendMode("ADD")
end

function UI.ApplyBackdrop(frame, r, g, b, a, decorate)
    if not frame or not frame.SetBackdrop then
        return
    end

    frame:SetBackdrop({
        bgFile = WHITE_TEXTURE,
        edgeFile = BORDER_TEXTURE,
        tile = false,
        edgeSize = 14,
        insets = { left = 4, right = 4, top = 4, bottom = 4 },
    })
    if Addon.GetSetting and Addon:GetSetting("highContrast") then
        frame:SetBackdropColor(0, 0, 0, math.max(a or 0.94, 0.98))
        frame:SetBackdropBorderColor(0.85, 0.85, 0.85, 1)
        UI.SetDecorVisible(frame, false)
    else
        local theme = UI.Theme
        frame:SetBackdropColor(r or theme.glass.r, g or theme.glass.g, b or theme.glass.b, a or theme.glass.a)
        frame:SetBackdropBorderColor(theme.border.r, theme.border.g, theme.border.b, theme.border.a)
        if decorate ~= false then
            UI.DecoratePanel(frame)
        end
    end
end

function UI.CreatePanel(name, parent, width, height, r, g, b, a)
    local frame = CreateFrame("Frame", name, parent or UIParent, template(nil))
    frame:SetSize(width or 300, height or 200)
    UI.ApplyBackdrop(frame, r, g, b, a)
    return frame
end

function UI.StyleButton(button)
    if not button or button._trcStyledButton then
        return
    end
    button._trcStyledButton = true

    local theme = UI.Theme
    if button.SetBackdrop then
        button:SetBackdrop({
            bgFile = WHITE_TEXTURE,
            edgeFile = BORDER_TEXTURE,
            tile = false,
            edgeSize = 10,
            insets = { left = 3, right = 3, top = 3, bottom = 3 },
        })
        button:SetBackdropColor(theme.button.r, theme.button.g, theme.button.b, theme.button.a)
        button:SetBackdropBorderColor(theme.borderSoft.r, theme.borderSoft.g, theme.borderSoft.b, theme.borderSoft.a)
    end

    local wash = createColorTexture(button, "BACKGROUND", theme.glassInner, 0.28)
    wash:SetPoint("TOPLEFT", button, "TOPLEFT", 3, -3)
    wash:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", -3, 3)
    wash:SetBlendMode("ADD")

    button._trcAccentLine = createColorTexture(button, "ARTWORK", theme.arcane, 0.65)
    button._trcAccentLine:SetPoint("TOPLEFT", button, "TOPLEFT", 4, -4)
    button._trcAccentLine:SetPoint("BOTTOMLEFT", button, "BOTTOMLEFT", 4, 4)
    button._trcAccentLine:SetWidth(2)
    button._trcAccentLine:SetBlendMode("ADD")

    local topLine = createColorTexture(button, "ARTWORK", theme.gold, 0.35)
    topLine:SetPoint("TOPLEFT", button, "TOPLEFT", 7, -4)
    topLine:SetPoint("TOPRIGHT", button, "TOPRIGHT", -7, -4)
    topLine:SetHeight(1)
    topLine:SetBlendMode("ADD")

    local highlight = createColorTexture(button, "HIGHLIGHT", theme.fel, 0.2)
    highlight:SetAllPoints(button)
    highlight:SetBlendMode("ADD")
    button:SetHighlightTexture(highlight)

    local pushed = createColorTexture(button, "ARTWORK", theme.violet, 0.28)
    pushed:SetAllPoints(button)
    pushed:SetBlendMode("ADD")
    if button.SetPushedTexture then
        button:SetPushedTexture(pushed)
    end

    local disabled = createColorTexture(button, "ARTWORK", { r = 0.18, g = 0.18, b = 0.18, a = 0.45 }, 0.45)
    disabled:SetAllPoints(button)
    if button.SetDisabledTexture then
        button:SetDisabledTexture(disabled)
    end

    if button.SetPushedTextOffset then
        button:SetPushedTextOffset(1, -1)
    end

    local font = button:GetFontString()
    if font then
        font:SetTextColor(theme.text.r, theme.text.g, theme.text.b, theme.text.a)
        font:SetShadowColor(0, 0, 0, 0.95)
        font:SetShadowOffset(1, -1)
    end
end

function UI.SetButtonAccent(button, state)
    if not button then
        return
    end

    local theme = UI.Theme
    local border = theme.borderSoft
    local fill = theme.button
    local text = theme.text
    local accent = theme.arcane

    if state == "selected" then
        border = theme.gold
        fill = theme.buttonSelected
        text = theme.gold
        accent = theme.fel
    elseif state == "expanded" then
        border = theme.arcane
        text = theme.arcane
        accent = theme.gold
    elseif state == "danger" then
        border = theme.ember
        text = theme.ember
        accent = theme.ember
    elseif state == "muted" then
        border = theme.textMuted
        fill = { r = 0.035, g = 0.04, b = 0.045, a = 0.75 }
        text = theme.textMuted
        accent = theme.textMuted
    end

    if button.SetBackdropColor then
        button:SetBackdropColor(fill.r, fill.g, fill.b, fill.a)
    end
    if button.SetBackdropBorderColor then
        button:SetBackdropBorderColor(border.r, border.g, border.b, border.a)
    end
    if button._trcAccentLine then
        applyColor(button._trcAccentLine, accent, 0.78)
    end

    local font = button:GetFontString()
    if font then
        font:SetTextColor(text.r, text.g, text.b, text.a)
    end
end

local function setBackdropToState(frame, state)
    local theme = UI.Theme
    local border = theme.borderSoft
    local fill = theme.button
    local text = theme.text
    local accent = theme.arcane

    if state == "selected" then
        border = theme.gold
        fill = theme.buttonSelected
        text = theme.gold
        accent = theme.fel
    elseif state == "expanded" then
        border = theme.arcane
        text = theme.arcane
        accent = theme.gold
    elseif state == "danger" then
        border = theme.ember
        fill = { r = 0.14, g = 0.03, b = 0.03, a = 0.94 }
        text = theme.ember
        accent = theme.ember
    elseif state == "muted" then
        border = theme.textMuted
        fill = { r = 0.035, g = 0.04, b = 0.045, a = 0.75 }
        text = theme.textMuted
        accent = theme.textMuted
    end

    if frame.SetBackdropColor then
        frame:SetBackdropColor(fill.r, fill.g, fill.b, fill.a)
    end
    if frame.SetBackdropBorderColor then
        frame:SetBackdropBorderColor(border.r, border.g, border.b, border.a)
    end
    if frame._trcAccentLine then
        applyColor(frame._trcAccentLine, accent, 0.78)
    end
    if frame.text then
        frame.text:SetTextColor(text.r, text.g, text.b, text.a)
    end
    return border, fill, text, accent
end

function UI.SetCardAccent(card, state)
    setBackdropToState(card, state)
end

function UI.CreateCard(name, parent, width, height, title, state)
    local card = CreateFrame("Frame", name, parent or UIParent, template(nil))
    card:SetSize(width or 300, height or 90)
    UI.ApplyBackdrop(card, 0.025, 0.04, 0.052, 0.82, false)

    card._trcAccentLine = createColorTexture(card, "ARTWORK", UI.Theme.arcane, 0.65)
    card._trcAccentLine:SetPoint("TOPLEFT", card, "TOPLEFT", 4, -5)
    card._trcAccentLine:SetPoint("BOTTOMLEFT", card, "BOTTOMLEFT", 4, 5)
    card._trcAccentLine:SetWidth(2)
    card._trcAccentLine:SetBlendMode("ADD")

    local topLine = createColorTexture(card, "ARTWORK", UI.Theme.gold, 0.22)
    topLine:SetPoint("TOPLEFT", card, "TOPLEFT", 9, -5)
    topLine:SetPoint("TOPRIGHT", card, "TOPRIGHT", -9, -5)
    topLine:SetHeight(1)
    topLine:SetBlendMode("ADD")

    if title and title ~= "" then
        card.title = UI.CreateText(card, title, "GameFontNormal", (width or 300) - 24, "LEFT")
        card.title:SetPoint("TOPLEFT", card, "TOPLEFT", 12, -8)
        card.title:SetTextColor(UI.Theme.gold.r, UI.Theme.gold.g, UI.Theme.gold.b, 1)
    end

    UI.SetCardAccent(card, state)
    return card
end

function UI.GetEncounterPortraitNpcId(encounter, phase)
    if not encounter then
        return nil
    end
    if phase then
        return phase.portraitNpcId or phase.npcId or encounter.portraitNpcId or (encounter.npcIds and encounter.npcIds[1])
    end
    return encounter.portraitNpcId or (encounter.npcIds and encounter.npcIds[1])
end

local function applyModelOptions(model, options)
    if model.SetCamDistanceScale and options.camDistanceScale then
        model:SetCamDistanceScale(options.camDistanceScale)
    end
    if model.SetPortraitZoom and options.portraitZoom then
        model:SetPortraitZoom(options.portraitZoom)
    end
    if model.SetPosition and options.position then
        model:SetPosition(options.position.x or options.position[1] or 0, options.position.y or options.position[2] or 0, options.position.z or options.position[3] or 0)
    end
    if model.SetFacing then
        model:SetFacing(options.facing or options.rotation or 0.35)
    elseif model.SetRotation then
        model:SetRotation(options.rotation or 0.35)
    end
end

local function loadPortraitCreature(frame, model, fallback, npcId, options, token)
    if not frame or frame._trcModelToken ~= token or not model or not npcId then
        return
    end
    if frame.GetParent and not frame:GetParent() then
        return
    end

    local ok = pcall(function()
        if model.ClearModel then
            model:ClearModel()
        end
        model:SetCreature(npcId)
        applyModelOptions(model, options)
    end)

    if ok then
        model:Show()
        fallback:Hide()
    else
        model:Hide()
        fallback:Show()
        if Addon.RecordRuntimeWatchdogEvent then
            Addon:RecordRuntimeWatchdogEvent("MODEL_LOAD_FAILED", tostring(npcId), options and options.encounterName or "")
        end
    end
end

local function schedulePortraitCreatureLoad(frame, model, fallback, npcId, options, token)
    loadPortraitCreature(frame, model, fallback, npcId, options, token)
    if not C_Timer or not C_Timer.After then
        return
    end

    C_Timer.After(0, function()
        loadPortraitCreature(frame, model, fallback, npcId, options, token)
    end)
    C_Timer.After(0.08, function()
        loadPortraitCreature(frame, model, fallback, npcId, options, token)
    end)
    C_Timer.After(0.2, function()
        loadPortraitCreature(frame, model, fallback, npcId, options, token)
    end)
end

function UI.CreateBossPortrait(parent, encounter, size, options)
    options = options or {}
    options.encounterName = options.encounterName or (encounter and encounter.name)
    local frame = CreateFrame("Frame", nil, parent or UIParent, template(nil))
    frame:SetSize(options.width or size or 64, options.height or size or 64)
    frame:EnableMouse(false)
    if frame.SetClipsChildren then
        frame:SetClipsChildren(true)
    end
    UI.ApplyBackdrop(frame, 0.01, 0.014, 0.018, options.alpha or 0.86, false)

    local wash = createColorTexture(frame, "BACKGROUND", UI.Theme.arcane, 0.08)
    wash:SetPoint("TOPLEFT", frame, "TOPLEFT", 4, -4)
    wash:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -4, 4)
    wash:SetBlendMode("ADD")

    local fallback = frame:CreateTexture(nil, "ARTWORK")
    fallback:SetPoint("TOPLEFT", frame, "TOPLEFT", 6, -6)
    fallback:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -6, 6)
    fallback:SetTexture((encounter and encounter.icon) or "Interface\\Icons\\Ability_Warrior_BattleShout")
    fallback:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    fallback:SetAlpha(0.82)
    frame.fallback = fallback

    local npcId = UI.GetEncounterPortraitNpcId(encounter, options.phase)
    if CreateFrame and npcId then
        local model = CreateFrame("PlayerModel", nil, frame)
        if model.EnableMouse then
            model:EnableMouse(false)
        end
        if model.SetClipsChildren then
            model:SetClipsChildren(true)
        end
        model:SetPoint("TOPLEFT", frame, "TOPLEFT", 5, -5)
        model:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -5, 5)
        frame.model = model

        local token = {}
        frame._trcModelToken = token
        frame:SetScript("OnShow", function(self)
            schedulePortraitCreatureLoad(self, model, fallback, npcId, options, token)
        end)
        schedulePortraitCreatureLoad(frame, model, fallback, npcId, options, token)
    end

    local line = createColorTexture(frame, "OVERLAY", UI.Theme.gold, 0.5)
    line:SetPoint("TOPLEFT", frame, "TOPLEFT", 7, -5)
    line:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -7, -5)
    line:SetHeight(1)
    line:SetBlendMode("ADD")

    return frame
end

function UI.CreateBadge(parent, text, width, state)
    local badge = CreateFrame("Frame", nil, parent or UIParent, template(nil))
    badge:SetSize(width or 86, 18)
    UI.ApplyBackdrop(badge, 0.035, 0.055, 0.07, 0.84, false)
    badge.text = UI.CreateText(badge, text or "", "GameFontNormalSmall", (width or 86) - 8, "CENTER")
    badge.text:SetPoint("CENTER", badge, "CENTER", 0, 0)
    badge.text:SetJustifyV("MIDDLE")
    function badge:SetText(value)
        self.text:SetText(value or "")
    end
    function badge:SetState(value)
        setBackdropToState(self, value)
    end
    badge:SetState(state)
    return badge
end

function UI.CreateProgressBar(name, parent, width, height)
    local bar = CreateFrame("Frame", name, parent or UIParent, template(nil))
    bar:SetSize(width or 160, height or 8)
    bar._trcWidth = width or 160
    UI.ApplyBackdrop(bar, 0.015, 0.02, 0.025, 0.78, false)

    bar.fill = createColorTexture(bar, "ARTWORK", UI.Theme.arcane, 0.86)
    bar.fill:SetPoint("LEFT", bar, "LEFT", 3, 0)
    bar.fill:SetHeight(math.max(1, (height or 8) - 6))
    bar.fill:SetWidth(1)
    bar.fill:SetBlendMode("ADD")

    bar.spark = createColorTexture(bar, "OVERLAY", UI.Theme.gold, 0.9)
    bar.spark:SetPoint("LEFT", bar.fill, "RIGHT", -1, 0)
    bar.spark:SetSize(2, math.max(2, (height or 8) - 2))
    bar.spark:SetBlendMode("ADD")

    function bar:SetProgress(value, color)
        local amount = math.max(0, math.min(1, tonumber(value) or 0))
        local fillWidth = math.max(1, (self._trcWidth - 6) * amount)
        self.fill:SetWidth(fillWidth)
        if color then
            self.fill:SetVertexColor(color.r, color.g, color.b, color.a or 0.86)
            self.spark:SetVertexColor(color.r, color.g, color.b, color.a or 0.9)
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

function UI.CreateButton(name, parent, text, width, height)
    local button = CreateFrame("Button", name, parent, template(nil))
    button:SetSize(width or 110, height or 26)
    button.text = button:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    button.text:SetPoint("CENTER", button, "CENTER", 0, 0)
    button.text:SetWidth(math.max(20, (width or 110) - 12))
    button.text:SetJustifyH("CENTER")
    button.text:SetJustifyV("MIDDLE")
    button:SetFontString(button.text)
    button:SetText(text or "")
    button:RegisterForClicks("LeftButtonUp")
    UI.StyleButton(button)
    return button
end

function UI.CreateIconButton(name, parent, texturePath, size)
    local button = CreateFrame("Button", name, parent, template(nil))
    button:SetSize(size or 32, size or 32)
    UI.ApplyBackdrop(button, 0.035, 0.055, 0.07, 0.92, false)
    button.icon = button:CreateTexture(nil, "ARTWORK")
    button.icon:SetPoint("CENTER")
    button.icon:SetSize((size or 32) - 8, (size or 32) - 8)
    button.icon:SetTexture(texturePath or "Interface\\Icons\\Ability_Warrior_BattleShout")
    button.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    local glow = createColorTexture(button, "HIGHLIGHT", UI.Theme.fel, 0.24)
    glow:SetAllPoints(button)
    glow:SetBlendMode("ADD")
    button:SetHighlightTexture(glow)
    button:RegisterForClicks("LeftButtonUp")
    return button
end

local function itemTexture(itemId, itemLink)
    local texture
    if itemLink and GetItemInfo then
        local _
        _, _, _, _, _, _, _, _, _, texture = GetItemInfo(itemLink)
    end
    if not texture and itemId and GetItemIcon then
        texture = GetItemIcon(itemId)
    end
    return texture or "Interface\\Icons\\INV_Misc_QuestionMark"
end

local function itemIdentity(item)
    item = item or {}
    local itemId = tonumber(item.itemId)
    local itemLink = item.itemLink or item.link
    if not itemLink and itemId then
        itemLink = "item:" .. tostring(itemId)
    end
    return itemId, itemLink
end

local function qualityColor(quality)
    local qualityId = tonumber(quality)
    if qualityId and GetItemQualityColor then
        local r, g, b = GetItemQualityColor(qualityId)
        return { r = r, g = g, b = b, a = 1 }
    elseif qualityId and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[qualityId] then
        local color = ITEM_QUALITY_COLORS[qualityId]
        return { r = color.r, g = color.g, b = color.b, a = 1 }
    end

    quality = tostring(quality or ""):lower()
    if quality == "legendary" then
        return UI.Theme.gold
    elseif quality == "epic" then
        return UI.Theme.violet
    elseif quality == "rare" then
        return UI.Theme.arcane
    elseif quality == "uncommon" then
        return UI.Theme.fel
    end
    return UI.Theme.text
end

local function itemState(quality)
    local qualityId = tonumber(quality)
    if qualityId then
        if qualityId >= 5 then
            return "selected"
        elseif qualityId >= 4 then
            return "expanded"
        elseif qualityId >= 3 then
            return "muted"
        end
    end

    quality = tostring(quality or ""):lower()
    if quality == "legendary" then
        return "selected"
    elseif quality == "epic" then
        return "expanded"
    elseif quality == "rare" then
        return "muted"
    end
    return nil
end

local function itemVisualInfo(item)
    item = item or {}
    local itemId, itemLink = itemIdentity(item)
    local itemName = item.itemName or item.name or item.label
    local quality = item.quality
    local texture = item.icon

    if GetItemInfo and (itemLink or itemId) then
        local ok, resolvedName, resolvedLink, resolvedQuality, _, _, _, _, _, _, resolvedTexture = pcall(GetItemInfo, itemLink or itemId)
        if ok then
            itemName = itemName or resolvedName
            itemLink = item.itemLink or item.link or resolvedLink or itemLink
            quality = quality or resolvedQuality
            texture = texture or resolvedTexture
        end
    end

    texture = texture or itemTexture(itemId, itemLink)
    return {
        itemId = itemId,
        itemLink = itemLink,
        itemName = itemName,
        quality = quality,
        texture = texture,
        color = qualityColor(quality),
    }
end

function UI.GetItemVisualInfo(item)
    return itemVisualInfo(item)
end

function UI.ShowItemTooltip(owner, item, anchor)
    if not owner or not GameTooltip then
        return
    end

    item = item or {}
    local info = itemVisualInfo(item)
    GameTooltip:SetOwner(owner, anchor or "ANCHOR_RIGHT")
    local shown = false
    if info.itemLink and GameTooltip.SetHyperlink then
        shown = pcall(function()
            GameTooltip:SetHyperlink(info.itemLink)
        end)
    end
    if not shown then
        GameTooltip:SetText(tostring(info.itemName or info.itemId or "Item"))
    end

    if item.extraTooltipLines then
        GameTooltip:AddLine(" ")
        for _, line in ipairs(item.extraTooltipLines) do
            if type(line) == "table" then
                local color = line.color or UI.Theme.textMuted
                GameTooltip:AddLine(tostring(line.text or ""), color.r, color.g, color.b, line.wrap ~= false)
            elseif line and line ~= "" then
                GameTooltip:AddLine(tostring(line), UI.Theme.textMuted.r, UI.Theme.textMuted.g, UI.Theme.textMuted.b, true)
            end
        end
    end

    if Addon.AddLootIntelTooltipLines and info.itemId then
        Addon:AddLootIntelTooltipLines(GameTooltip, info.itemLink or ("item:" .. tostring(info.itemId)))
    end
    GameTooltip:Show()
end

function UI.BindItemTooltip(frame, item, options)
    if not frame then
        return frame
    end

    options = options or {}
    frame._trcItem = item or {}
    frame:EnableMouse(true)
    if frame.RegisterForClicks then
        frame:RegisterForClicks("LeftButtonUp")
    end

    if options.hover ~= false and frame.CreateTexture and not frame._trcItemHover then
        frame._trcItemHover = createColorTexture(frame, "OVERLAY", UI.Theme.arcane, 0.11)
        frame._trcItemHover:SetAllPoints(frame)
        frame._trcItemHover:SetBlendMode("ADD")
        frame._trcItemHover:Hide()
    end

    frame:SetScript("OnEnter", function(self)
        if self._trcItemHover then
            self._trcItemHover:Show()
        end
        UI.ShowItemTooltip(self, self._trcItem, options.anchor)
    end)
    frame:SetScript("OnLeave", function(self)
        if self._trcItemHover then
            self._trcItemHover:Hide()
        end
        if GameTooltip then
            GameTooltip:Hide()
        end
    end)
    frame:SetScript("OnMouseUp", function(self, button)
        if button ~= "LeftButton" then
            return
        end

        local info = itemVisualInfo(self._trcItem)
        if info.itemLink and IsModifiedClick and HandleModifiedItemClick then
            local modified = IsModifiedClick("CHATLINK") or IsModifiedClick("DRESSUP") or IsModifiedClick("COMPAREITEMS")
            if modified then
                local ok, handled = pcall(HandleModifiedItemClick, info.itemLink)
                if ok and handled then
                    return
                end
            end
        end

        if options.onClick then
            options.onClick(self, info)
            return
        end

        local routeId = options.routeId
        if routeId == false then
            return
        end
        routeId = routeId or "tools.lootdecision"
        if Addon.NavigateToRoute and routeId and info.itemId then
            local routeParams = options.routeParams
            if type(routeParams) == "function" then
                routeParams = routeParams(info, self._trcItem)
            end
            Addon:NavigateToRoute(routeId, routeParams or { itemId = info.itemId, itemValue = info.itemLink or info.itemId })
        end
    end)
    return frame
end

function UI.CreateLootItemButton(name, parent, item, size)
    item = item or {}
    local info = itemVisualInfo(item)
    local button = UI.CreateIconButton(name, parent, info.texture, size or 42)
    UI.SetButtonAccent(button, item.state or itemState(info.quality or item.quality))
    button.itemId = info.itemId
    button.itemLink = info.itemLink
    button.itemName = info.itemName
    UI.BindItemTooltip(button, item, {
        anchor = "ANCHOR_RIGHT",
        hover = false,
        routeId = item.routeId,
        routeParams = item.routeParams,
    })
    return button
end

function UI.StyleScrollFrame(scrollFrame)
    if not scrollFrame or not scrollFrame.GetName then
        return
    end

    local name = scrollFrame:GetName()
    if not name then
        return
    end

    local theme = UI.Theme
    local scrollbar = _G[name .. "ScrollBar"]
    local thumb = _G[name .. "ScrollBarThumbTexture"]
    if thumb then
        thumb:SetVertexColor(theme.arcane.r, theme.arcane.g, theme.arcane.b, 0.82)
    end
    if scrollbar and scrollbar.SetBackdrop then
        UI.ApplyBackdrop(scrollbar, 0.015, 0.025, 0.035, 0.48, false)
    end

    for _, suffix in ipairs({ "ScrollUpButton", "ScrollDownButton" }) do
        local button = _G[name .. "ScrollBar" .. suffix]
        if button then
            local normal = button:GetNormalTexture()
            local pushed = button:GetPushedTexture()
            local disabled = button:GetDisabledTexture()
            if normal then
                normal:SetVertexColor(theme.gold.r, theme.gold.g, theme.gold.b, 0.88)
            end
            if pushed then
                pushed:SetVertexColor(theme.fel.r, theme.fel.g, theme.fel.b, 0.9)
            end
            if disabled then
                disabled:SetVertexColor(theme.textMuted.r, theme.textMuted.g, theme.textMuted.b, 0.4)
            end
        end
    end
end

function UI.CreateText(parent, text, fontObject, width, justify)
    local fs = parent:CreateFontString(nil, "OVERLAY", fontObject or "GameFontNormal")
    fs:SetText(text or "")
    if Addon.GetSetting then
        fs:SetScale(Addon:GetSetting("fontScale") or 1)
    end
    if width then
        fs:SetWidth(width)
    end
    fs:SetJustifyH(justify or "LEFT")
    fs:SetJustifyV("TOP")
    return fs
end

function UI.Track(parent, region)
    parent._trcRegions = parent._trcRegions or {}
    table.insert(parent._trcRegions, region)
    return region
end

function UI.Clear(parent)
    if not parent then
        return
    end

    for _, region in ipairs(parent._trcRegions or {}) do
        region:Hide()
        if region.SetParent and region:GetObjectType() ~= "FontString" then
            region:SetParent(nil)
        end
    end
    parent._trcRegions = {}

    local children = { parent:GetChildren() }
    for _, child in ipairs(children) do
        if child.GetChildren then
            UI.Clear(child)
        end
        child:Hide()
        child:SetParent(nil)
    end
end

function UI.AddTooltip(frame, title, body)
    frame:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(title or "")
        if body and body ~= "" then
            GameTooltip:AddLine(body, 1, 1, 1, true)
        end
        GameTooltip:Show()
    end)
    frame:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)
end

function UI.CreateInfoIcon(name, parent, title, body)
    local button = CreateFrame("Button", name, parent, template(nil))
    button:SetSize(18, 18)
    button:RegisterForClicks("LeftButtonUp")
    UI.ApplyBackdrop(button, 0.035, 0.055, 0.07, 0.82, false)
    button.text = button:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    button.text:SetPoint("CENTER", button, "CENTER", 0, 0)
    button.text:SetText("?")
    button.text:SetTextColor(UI.Theme.arcane.r, UI.Theme.arcane.g, UI.Theme.arcane.b, 1)
    button:SetScript("OnClick", function() end)
    UI.AddTooltip(button, title, body)
    return button
end

function UI.PositionFromSaved(frame, saved, fallbackPoint, x, y)
    frame:ClearAllPoints()
    if saved and saved.point then
        frame:SetPoint(saved.point, UIParent, saved.relativePoint or saved.point, saved.xOfs or 0, saved.yOfs or 0)
    else
        frame:SetPoint(fallbackPoint or "CENTER", UIParent, fallbackPoint or "CENTER", x or 0, y or 0)
    end
end

function UI.SavePosition(frame, target)
    if not frame or not target then
        return
    end

    local point, _, relativePoint, xOfs, yOfs = frame:GetPoint()
    target.point = point
    target.relativePoint = relativePoint
    target.xOfs = xOfs
    target.yOfs = yOfs
end

local function clampSize(value, minValue, maxValue)
    value = tonumber(value)
    if not value then
        return nil
    end
    if minValue then
        value = math.max(minValue, value)
    end
    if maxValue then
        value = math.min(maxValue, value)
    end
    return value
end

function UI.PositionAndSizeFromSaved(frame, position, size, fallbackPoint, x, y, fallbackWidth, fallbackHeight, minWidth, minHeight, maxWidth, maxHeight)
    if not frame then
        return
    end
    frame:SetSize(
        clampSize(size and size.width, minWidth, maxWidth) or fallbackWidth or minWidth or 300,
        clampSize(size and size.height, minHeight, maxHeight) or fallbackHeight or minHeight or 200
    )
    UI.PositionFromSaved(frame, position, fallbackPoint, x, y)
end

function UI.SaveSize(frame, target)
    if not frame or not target then
        return
    end
    target.width = math.floor((frame:GetWidth() or 0) + 0.5)
    target.height = math.floor((frame:GetHeight() or 0) + 0.5)
end

function UI.MakeMovable(frame, saveCallback)
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetClampedToScreen(true)
    frame:SetScript("OnDragStart", function(self)
        self:StartMoving()
    end)
    frame:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        if saveCallback then
            saveCallback(self)
        end
    end)
end

local resizeHandlePoints = {
    "TOP",
    "BOTTOM",
    "LEFT",
    "RIGHT",
    "TOPLEFT",
    "TOPRIGHT",
    "BOTTOMLEFT",
    "BOTTOMRIGHT",
}

local defaultResizeHandlePoints = {
    "BOTTOMLEFT",
    "BOTTOMRIGHT",
}

local function selectedResizeHandlePoints(handles)
    if type(handles) == "table" then
        return handles
    elseif handles == "all" then
        return resizeHandlePoints
    end
    return defaultResizeHandlePoints
end

local function positionResizeHandle(handle, owner, point, edgeSize, cornerSize)
    if point == "TOP" then
        handle:SetPoint("TOPLEFT", owner, "TOPLEFT", cornerSize, edgeSize / 2)
        handle:SetPoint("TOPRIGHT", owner, "TOPRIGHT", -cornerSize, edgeSize / 2)
        handle:SetHeight(edgeSize)
    elseif point == "BOTTOM" then
        handle:SetPoint("BOTTOMLEFT", owner, "BOTTOMLEFT", cornerSize, -edgeSize / 2)
        handle:SetPoint("BOTTOMRIGHT", owner, "BOTTOMRIGHT", -cornerSize, -edgeSize / 2)
        handle:SetHeight(edgeSize)
    elseif point == "LEFT" then
        handle:SetPoint("TOPLEFT", owner, "TOPLEFT", -edgeSize / 2, -cornerSize)
        handle:SetPoint("BOTTOMLEFT", owner, "BOTTOMLEFT", -edgeSize / 2, cornerSize)
        handle:SetWidth(edgeSize)
    elseif point == "RIGHT" then
        handle:SetPoint("TOPRIGHT", owner, "TOPRIGHT", edgeSize / 2, -cornerSize)
        handle:SetPoint("BOTTOMRIGHT", owner, "BOTTOMRIGHT", edgeSize / 2, cornerSize)
        handle:SetWidth(edgeSize)
    else
        handle:SetPoint(point, owner, point, 0, 0)
        handle:SetSize(cornerSize, cornerSize)
    end
end

local function createResizeGripArtwork(handle, point)
    if point ~= "BOTTOMLEFT" and point ~= "BOTTOMRIGHT" then
        return
    end
    local right = point == "BOTTOMRIGHT"
    local line1 = createColorTexture(handle, "OVERLAY", UI.Theme.arcane, 0.72)
    local line2 = createColorTexture(handle, "OVERLAY", UI.Theme.arcane, 0.5)
    local line3 = createColorTexture(handle, "OVERLAY", UI.Theme.arcane, 0.72)
    local line4 = createColorTexture(handle, "OVERLAY", UI.Theme.arcane, 0.5)
    if right then
        line1:SetPoint("BOTTOMRIGHT", handle, "BOTTOMRIGHT", -1, 1)
        line2:SetPoint("BOTTOMRIGHT", handle, "BOTTOMRIGHT", -1, 5)
        line3:SetPoint("BOTTOMRIGHT", handle, "BOTTOMRIGHT", -1, 1)
        line4:SetPoint("BOTTOMRIGHT", handle, "BOTTOMRIGHT", -5, 1)
    else
        line1:SetPoint("BOTTOMLEFT", handle, "BOTTOMLEFT", 1, 1)
        line2:SetPoint("BOTTOMLEFT", handle, "BOTTOMLEFT", 1, 5)
        line3:SetPoint("BOTTOMLEFT", handle, "BOTTOMLEFT", 1, 1)
        line4:SetPoint("BOTTOMLEFT", handle, "BOTTOMLEFT", 5, 1)
    end
    line1:SetSize(10, 1)
    line2:SetSize(6, 1)
    line3:SetSize(1, 10)
    line4:SetSize(1, 6)
    handle._trcResizeLines = { line1, line2, line3, line4 }
end

local function setResizeGripActive(handle, active)
    if not handle or not handle._trcResizeLines then
        return
    end
    local primary = active and UI.Theme.gold or UI.Theme.arcane
    local secondary = active and UI.Theme.fel or UI.Theme.arcane
    local primaryAlpha = active and 0.95 or 0.72
    local secondaryAlpha = active and 0.72 or 0.5
    for index, line in ipairs(handle._trcResizeLines) do
        local color = (index == 1 or index == 3) and primary or secondary
        local alpha = (index == 1 or index == 3) and primaryAlpha or secondaryAlpha
        line:SetVertexColor(color.r, color.g, color.b, alpha)
    end
end

function UI.MakeResizable(frame, options)
    if not frame or frame._trcResizable then
        return
    end
    frame._trcResizable = true
    options = options or {}

    local minWidth = options.minWidth or 220
    local minHeight = options.minHeight or 120
    local maxWidth = options.maxWidth or 900
    local maxHeight = options.maxHeight or 700
    local edgeSize = options.edgeSize or 12
    local cornerSize = options.cornerSize or 18
    local handlePoints = selectedResizeHandlePoints(options.handles)

    if frame.SetResizable then
        frame:SetResizable(true)
    end
    if frame.SetResizeBounds then
        frame:SetResizeBounds(minWidth, minHeight, maxWidth, maxHeight)
    else
        if frame.SetMinResize then
            frame:SetMinResize(minWidth, minHeight)
        end
        if frame.SetMaxResize then
            frame:SetMaxResize(maxWidth, maxHeight)
        end
    end
    if frame.SetClampedToScreen then
        frame:SetClampedToScreen(true)
    end

    local function stopSizing(handle)
        if handle then
            handle:SetScript("OnUpdate", nil)
            setResizeGripActive(handle, false)
        end
        if not frame._trcIsResizing then
            return
        end
        frame._trcIsResizing = nil
        if frame.StopMovingOrSizing then
            frame:StopMovingOrSizing()
        end
        if options.saveCallback then
            options.saveCallback(frame)
        end
        if options.onResizeStop then
            options.onResizeStop(frame)
        end
    end

    local function anchorForBottomResize(point)
        local top = frame:GetTop()
        if not top then
            return
        end
        if point == "BOTTOMLEFT" then
            local right = frame:GetRight()
            if right then
                frame:ClearAllPoints()
                frame:SetPoint("TOPRIGHT", UIParent, "BOTTOMLEFT", right, top)
            end
        else
            local left = frame:GetLeft()
            if left then
                frame:ClearAllPoints()
                frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top)
            end
        end
    end

    local function startSizingFromGrip(handle, point)
        local cursorX, cursorY = GetCursorPosition()
        handle._trcStartCursorX = cursorX
        handle._trcStartCursorY = cursorY
        handle._trcStartWidth = frame:GetWidth() or minWidth
        handle._trcStartHeight = frame:GetHeight() or minHeight
        frame._trcIsResizing = true
        anchorForBottomResize(point)
        handle:SetScript("OnUpdate", function(grip)
            if IsMouseButtonDown and not IsMouseButtonDown("LeftButton") then
                stopSizing(grip)
                return
            end
            local x, y = GetCursorPosition()
            local scale = frame:GetEffectiveScale() or 1
            local deltaX = (x - (grip._trcStartCursorX or x)) / scale
            local deltaY = (y - (grip._trcStartCursorY or y)) / scale
            local width
            if point == "BOTTOMLEFT" then
                width = (grip._trcStartWidth or minWidth) - deltaX
            else
                width = (grip._trcStartWidth or minWidth) + deltaX
            end
            local height = (grip._trcStartHeight or minHeight) - deltaY
            frame:SetSize(
                clampSize(width, minWidth, maxWidth) or minWidth,
                clampSize(height, minHeight, maxHeight) or minHeight
            )
        end)
    end

    frame._trcResizeHandles = frame._trcResizeHandles or {}
    for _, point in ipairs(handlePoints) do
        local handle = CreateFrame("Frame", nil, frame)
        handle:EnableMouse(true)
        handle:SetFrameLevel((frame:GetFrameLevel() or 1) + 8)
        positionResizeHandle(handle, frame, point, edgeSize, cornerSize)
        createResizeGripArtwork(handle, point)
        handle:SetScript("OnEnter", function(self)
            setResizeGripActive(self, true)
        end)
        handle:SetScript("OnLeave", function(self)
            if not frame._trcIsResizing then
                setResizeGripActive(self, false)
            end
        end)
        handle:SetScript("OnMouseDown", function(self, button)
            if button ~= "LeftButton" then
                return
            end
            setResizeGripActive(self, true)
            if point == "BOTTOMLEFT" or point == "BOTTOMRIGHT" then
                startSizingFromGrip(self, point)
            elseif frame.StartSizing then
                frame._trcIsResizing = true
                frame:StartSizing(point)
            end
        end)
        handle:SetScript("OnMouseUp", function(self)
            stopSizing(self)
        end)
        frame._trcResizeHandles[point] = handle
    end

    if options.onResize then
        frame:HookScript("OnSizeChanged", function(self, width, height)
            options.onResize(self, width, height)
        end)
    end
end
