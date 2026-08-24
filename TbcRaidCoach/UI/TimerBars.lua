local ADDON_NAME, ns = ...
local Addon = TbcRaidCoach
local UI = Addon.UI

local PANEL_WIDTH = 390
local PANEL_HEIGHT = 222
local DEFAULT_ROWS = 8
local MIN_ROWS = 3
local MAX_ROWS = 24
local PANEL_MIN_WIDTH = 340
local PANEL_MIN_HEIGHT = 154
local PANEL_MAX_WIDTH = 620
local PANEL_MAX_HEIGHT = 520
local MARGIN = 10
local ROW_START_Y = -76
local ROW_HEIGHT = 17
local ICON_SIZE = 16
local WARNING_DISPLAY_SECONDS = 5
local RESTORE_WIDTH = 62
local RESTORE_HEIGHT = 20
local WHITE_TEXTURE = "Interface\\Buttons\\WHITE8X8"
local UNKNOWN_ICON = "Interface\\Icons\\INV_Misc_QuestionMark"

local function currentTime()
    return GetTime and GetTime() or 0
end

local function normalize(value)
    value = tostring(value or ""):lower()
    value = value:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
    value = value:gsub("^learned:%s*", "")
    value = value:gsub("%s+", " ")
    value = value:gsub("^%s+", ""):gsub("%s+$", "")
    return value
end

local function shortName(name)
    name = tostring(name or "")
    return name:match("^([^-]+)") or name
end

local function shorten(value, limit)
    value = tostring(value or "")
    limit = limit or 22
    if value:len() <= limit then
        return value
    end
    return value:sub(1, limit - 3) .. "..."
end

local function setPoint(frame, point, relativeTo, relativePoint, x, y)
    frame:ClearAllPoints()
    frame:SetPoint(point, relativeTo, relativePoint, x, y)
end

local function timerMode(addon)
    return addon:GetSetting("encounterTimerPanelMode") == "all" and "all" or "live"
end

local function visibleRowCount(frame)
    local height = frame and frame.GetHeight and frame:GetHeight() or PANEL_HEIGHT
    return math.max(MIN_ROWS, math.min(MAX_ROWS, math.floor(((height or PANEL_HEIGHT) - 86) / ROW_HEIGHT)))
end

local function formatCountdown(seconds)
    seconds = tonumber(seconds)
    if not seconds then
        return "--"
    end
    if seconds <= 0.5 then
        return "NOW"
    end
    local whole = math.max(1, math.floor(seconds + 0.5))
    if whole >= 60 then
        return string.format("%d:%02d", math.floor(whole / 60), whole % 60)
    end
    return tostring(whole) .. "s"
end

local function formatFightTime(seconds)
    seconds = tonumber(seconds)
    if not seconds then
        return "--"
    end
    seconds = math.max(0, math.floor(seconds + 0.5))
    return string.format("%d:%02d", math.floor(seconds / 60), seconds % 60)
end

local function alertColor(addon, alert)
    local priority = addon.GetAlertPriority and addon:GetAlertPriority(alert and alert.priority) or 0
    if priority >= 90 then
        return UI.Theme.ember, "LETHAL"
    elseif priority >= 75 then
        return UI.Theme.gold, "ASSIGNED"
    end
    return UI.Theme.arcane, "WATCH"
end

local function timerColor(row)
    local remaining = tonumber(row and row.remaining)
    if not remaining then
        return UI.Theme.textMuted
    elseif remaining <= 5 then
        return UI.Theme.ember
    elseif remaining <= 15 then
        return UI.Theme.gold
    end
    return UI.Theme.arcane
end

local function sourceText(timer)
    local source = tostring((timer and timer.externalSource) or (timer and timer.source) or "")
    local lower = source:lower()
    if lower:find("dbm", 1, true) then
        return "DBM"
    elseif lower:find("bigwigs", 1, true) then
        return "BW"
    elseif lower:find("sync", 1, true) then
        return "Sync"
    elseif lower:find("observed", 1, true) or lower:find("learned", 1, true) then
        return "Obs"
    elseif lower:find("guide", 1, true) or lower:find("static", 1, true) then
        return "Guide"
    elseif lower:find("pull", 1, true) then
        return "Pull"
    elseif lower:find("officer", 1, true) then
        return "Off"
    elseif source ~= "" then
        return "TRC"
    end
    return "TRC"
end

local function sourcePriority(timer)
    local source = tostring((timer and timer.externalSource) or (timer and timer.source) or ""):lower()
    if source:find("dbm", 1, true) or source:find("bigwigs", 1, true) then
        return 50
    elseif source:find("sync", 1, true) then
        return 45
    elseif source:find("officer", 1, true) or source:find("pull", 1, true) then
        return 42
    elseif timer and timer.virtual and (source:find("observed", 1, true) or source:find("learned", 1, true)) then
        return 30
    elseif source:find("observed", 1, true) or source:find("learned", 1, true) then
        return 30
    elseif timer and timer.generated then
        return 24
    elseif source:find("guide", 1, true) or source:find("static", 1, true) then
        return 20
    elseif source ~= "" then
        return 36
    end
    return 10
end

local function accuracyColor(row)
    local label = tostring(row and (row.accuracyLabel or row.accuracyShort) or ""):lower()
    if label == "exact" then
        return UI.Theme.arcane
    elseif label == "variable" or label == "var" then
        return UI.Theme.ember
    elseif label == "approx" then
        return UI.Theme.gold
    end
    return UI.Theme.textMuted
end

local function resolveAbility(encounter, abilityId)
    if not encounter or not abilityId then
        return nil
    end
    for _, ability in ipairs(encounter.abilities or {}) do
        if tostring(ability.id or "") == tostring(abilityId or "") then
            return ability
        end
    end
    return nil
end

local function rowKey(timer)
    if timer and timer.abilityId then
        return "ability:" .. tostring(timer.abilityId)
    end
    return "label:" .. normalize(timer and timer.label or "")
end

local function timerLabel(timer)
    local label = tostring(timer and (timer.label or timer.abilityName) or "Boss timer")
    label = label:gsub("^Learned:%s*", "")
    if timer and timer.targetName and not label:find(shortName(timer.targetName), 1, true) then
        label = label .. " - " .. shortName(timer.targetName)
    end
    return label
end

local function shouldShowTimer(timer)
    if not timer then
        return false
    end
    if timer.kind == "target" or timer.targetName then
        return false
    end
    return true
end

local function fightAt(addon, remaining)
    remaining = tonumber(remaining)
    if not remaining then
        return nil
    end
    local elapsed = addon.GetFightElapsed and addon:GetFightElapsed() or 0
    return elapsed + remaining
end

local function iconFor(addon, encounter, timer, ability)
    if timer and timer.icon then
        return timer.icon
    end
    if ability and addon.GetSpellIconForAbility then
        return addon:GetSpellIconForAbility(ability)
    end
    return (encounter and encounter.icon) or UNKNOWN_ICON
end

local function buildActiveRows(addon, encounter, limit, includeHidden)
    local timers = addon.GetEnrichedEncounterTimers
        and addon:GetEnrichedEncounterTimers(encounter, math.max(limit or DEFAULT_ROWS, 32), { includeHidden = includeHidden == true })
        or (addon.GetActiveEncounterTimers and addon:GetActiveEncounterTimers(encounter, math.max(limit or DEFAULT_ROWS, 32)) or {})
    local byKey = {}
    local activeKeys = {}
    local now = currentTime()
    for _, timer in ipairs(timers or {}) do
        if timer.noiseAction == "lead" and not (Addon.Utils and Addon.Utils.IsLeaderOrAssistant and Addon.Utils.IsLeaderOrAssistant()) then
            timer = nil
        end
        if shouldShowTimer(timer) then
            local remaining = tonumber(timer.remaining) or (timer.expiresAt and ((timer.expiresAt or now) - now)) or nil
            if remaining and remaining >= 0 then
                local key = rowKey(timer)
                local ability = timer.ability or resolveAbility(encounter, timer.abilityId)
                local tag = sourceText(timer)
                local row = {
                    key = key,
                    active = true,
                    abilityId = timer.abilityId,
                    ability = ability,
                    label = timerLabel(timer),
                    fullLabel = timerLabel(timer),
                    icon = iconFor(addon, encounter, timer, ability),
                    remaining = remaining,
                    at = fightAt(addon, remaining),
                    source = tag,
                    sourcePriority = sourcePriority(timer),
                    sourceDetail = tostring((timer.externalSource or timer.source or "TRC")),
                    accuracyLabel = timer.accuracyLabel,
                    accuracyShort = timer.accuracyShort,
                    accuracyDetail = timer.accuracyDetail,
                    confidenceLabel = timer.confidenceLabel,
                    confidenceDetail = timer.confidenceDetail,
                    riskLabel = timer.riskLabel,
                    riskDetail = timer.riskDetail,
                    roleLabel = timer.roleLabel,
                    roleDetail = timer.roleDetail,
                    ownerLabel = timer.ownerLabel,
                    detail = timer.detail,
                    interval = timer.duration,
                    noiseAction = timer.noiseAction,
                    noiseLabel = timer.noiseLabel,
                    priority = timer.priority,
                }
                local existing = byKey[key]
                if not existing
                    or row.sourcePriority > (existing.sourcePriority or 0)
                    or (row.sourcePriority == existing.sourcePriority and row.remaining < (existing.remaining or 99999)) then
                    byKey[key] = row
                end
                if timer.abilityId then
                    activeKeys[tostring(timer.abilityId)] = true
                end
            end
        end
    end

    local rows = {}
    for _, row in pairs(byKey) do
        table.insert(rows, row)
    end
    table.sort(rows, function(left, right)
        if (left.remaining or 99999) == (right.remaining or 99999) then
            return tostring(left.label or "") < tostring(right.label or "")
        end
        return (left.remaining or 99999) < (right.remaining or 99999)
    end)
    return rows, activeKeys
end

local function buildDormantRows(addon, encounter, activeKeys)
    local rows = {}
    activeKeys = activeKeys or {}
    for _, ability in ipairs(encounter and encounter.abilities or {}) do
        local abilityId = tostring(ability.id or "")
        if abilityId ~= "" and not activeKeys[abilityId] and (not addon.IsEncounterTimerEnabled or addon:IsEncounterTimerEnabled(encounter.id, ability.id)) then
            local observed = addon.GetObservedTimerForAbility and addon:GetObservedTimerForAbility(encounter, ability) or nil
            local expected, source
            if addon.GetAbilityExpectedTimerSeconds then
                expected, source = addon:GetAbilityExpectedTimerSeconds(ability)
            end
            local interval = observed and (observed.interval or observed.avgInterval or observed.expectedInterval) or expected
            if interval then
                local tag = "Guide"
                local observedSamples = observed and (tonumber(observed.samples) or 0) or 0
                local observedAccuracy = observedSamples >= 3 and "Exact" or "Approx"
                if observed and observed.avgInterval then
                    tag = "Obs"
                elseif source and tostring(source):lower():find("spell", 1, true) then
                    tag = "Guide"
                end
                table.insert(rows, {
                    key = "ability:" .. abilityId,
                    active = false,
                    abilityId = ability.id,
                    ability = ability,
                    label = tostring(ability.name or ability.id),
                    fullLabel = tostring(ability.name or ability.id),
                    icon = iconFor(addon, encounter, nil, ability),
                    remaining = observed and observed.remaining or nil,
                    at = observed and observed.remaining and fightAt(addon, observed.remaining) or nil,
                    source = tag,
                    sourcePriority = tag == "Obs" and 30 or 20,
                    sourceDetail = observed and tostring(observed.source or tag) or tostring(source or "Guide timing"),
                    accuracyLabel = observedAccuracy,
                    accuracyShort = observedAccuracy,
                    accuracyDetail = observedSamples >= 3 and "Observed cadence with local samples." or "Guide or low-sample observed cadence.",
                    confidenceLabel = observed and observed.confidence or "guide",
                    detail = "Expected interval " .. formatCountdown(interval),
                    interval = interval,
                })
            end
        end
    end
    table.sort(rows, function(left, right)
        local leftRemaining = tonumber(left.remaining)
        local rightRemaining = tonumber(right.remaining)
        if leftRemaining and rightRemaining and leftRemaining ~= rightRemaining then
            return leftRemaining < rightRemaining
        elseif leftRemaining and not rightRemaining then
            return true
        elseif rightRemaining and not leftRemaining then
            return false
        end
        return tostring(left.label or "") < tostring(right.label or "")
    end)
    return rows
end

local function buildRows(addon, encounter, limit, mode)
    local rows, activeKeys = buildActiveRows(addon, encounter, math.max(limit or DEFAULT_ROWS, 24), false)
    if mode == "all" then
        for _, row in ipairs(buildDormantRows(addon, encounter, activeKeys)) do
            table.insert(rows, row)
        end
    end
    limit = limit or DEFAULT_ROWS
    while #rows > limit do
        table.remove(rows)
    end
    return rows
end

local function tooltipLines(row)
    local lines = {}
    if row.accuracyLabel then
        table.insert(lines, "Accuracy: " .. tostring(row.accuracyLabel))
    end
    table.insert(lines, "Source: " .. tostring(row.sourceDetail or row.source or "TRC"))
    if row.confidenceLabel then
        table.insert(lines, "Confidence: " .. tostring(row.confidenceLabel))
    end
    if row.riskLabel then
        table.insert(lines, "Risk: " .. tostring(row.riskLabel))
    end
    if row.ownerLabel and row.ownerLabel ~= "" then
        table.insert(lines, "Owner: " .. tostring(row.ownerLabel))
    end
    if row.roleLabel and row.roleLabel ~= "" then
        table.insert(lines, "Role: " .. tostring(row.roleLabel))
    end
    if row.interval then
        table.insert(lines, "Window: " .. formatCountdown(row.interval))
    end
    if row.detail and row.detail ~= "" then
        table.insert(lines, tostring(row.detail))
    end
    if row.accuracyDetail and row.accuracyDetail ~= "" then
        table.insert(lines, tostring(row.accuracyDetail))
    end
    if row.confidenceDetail and row.confidenceDetail ~= "" then
        table.insert(lines, tostring(row.confidenceDetail))
    end
    if row.riskDetail and row.riskDetail ~= "" then
        table.insert(lines, tostring(row.riskDetail))
    end
    if row.roleDetail and row.roleDetail ~= "" then
        table.insert(lines, tostring(row.roleDetail))
    end
    return table.concat(lines, "\n")
end

local function createRow(parent)
    local row = CreateFrame("Frame", nil, parent)
    row:SetSize(PANEL_WIDTH - MARGIN * 2, ROW_HEIGHT)
    row:EnableMouse(true)
    row.bg = row:CreateTexture(nil, "BACKGROUND")
    row.bg:SetTexture(WHITE_TEXTURE)
    row.bg:SetAllPoints(row)
    row.bg:SetVertexColor(UI.Theme.glassInner.r, UI.Theme.glassInner.g, UI.Theme.glassInner.b, 0.14)
    row.topLine = row:CreateTexture(nil, "ARTWORK")
    row.topLine:SetTexture(WHITE_TEXTURE)
    row.topLine:SetPoint("TOPLEFT", row, "TOPLEFT", 7, 0)
    row.topLine:SetHeight(1)
    row.topLine:SetVertexColor(UI.Theme.arcane.r, UI.Theme.arcane.g, UI.Theme.arcane.b, 0.12)
    row.topLine:SetBlendMode("ADD")
    row.accent = row:CreateTexture(nil, "ARTWORK")
    row.accent:SetTexture(WHITE_TEXTURE)
    row.accent:SetPoint("LEFT", row, "LEFT", 0, 0)
    row.accent:SetSize(2, ROW_HEIGHT - 3)
    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetPoint("LEFT", row, "LEFT", 6, 0)
    row.icon:SetSize(ICON_SIZE, ICON_SIZE)
    row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    row.spell = UI.CreateText(row, "", "GameFontHighlightSmall", 160, "LEFT")
    row.spell:SetPoint("LEFT", row.icon, "RIGHT", 7, 0)
    row.inText = UI.CreateText(row, "", "GameFontNormalSmall", 46, "RIGHT")
    row.inText:SetPoint("LEFT", row, "LEFT", 204, 0)
    row.atText = UI.CreateText(row, "", "GameFontNormalSmall", 46, "RIGHT")
    row.atText:SetPoint("LEFT", row, "LEFT", 254, 0)
    row.sourceText = UI.CreateText(row, "", "GameFontDisableSmall", 50, "RIGHT")
    row.sourceText:SetPoint("LEFT", row, "LEFT", 312, 0)
    return row
end

local function layoutTimerPanel(frame)
    local width = frame:GetWidth() or PANEL_WIDTH
    local contentWidth = math.max(280, width - MARGIN * 2)
    local spellLeft = 31
    local sourceWidth = 44
    local atWidth = 44
    local inWidth = 48
    local sourceRightInset = 6
    local spellWidth = math.max(90, contentWidth - spellLeft - sourceWidth - atWidth - inWidth - 38)

    frame.status:SetWidth(math.max(120, width - MARGIN * 2))
    setPoint(frame.headerSrc, "TOPRIGHT", frame, "TOPRIGHT", -MARGIN - sourceRightInset, -58)
    frame.headerSrc:SetWidth(sourceWidth)
    setPoint(frame.headerAt, "TOPRIGHT", frame.headerSrc, "TOPLEFT", -8, 0)
    frame.headerAt:SetWidth(atWidth)
    setPoint(frame.headerIn, "TOPRIGHT", frame.headerAt, "TOPLEFT", -6, 0)
    frame.headerIn:SetWidth(inWidth)
    setPoint(frame.headerSpell, "TOPLEFT", frame, "TOPLEFT", spellLeft, -58)
    frame.headerSpell:SetWidth(spellWidth)

    for index, row in ipairs(frame.rows or {}) do
        row:SetSize(contentWidth, ROW_HEIGHT)
        setPoint(row, "TOPLEFT", frame, "TOPLEFT", MARGIN, ROW_START_Y - (index - 1) * ROW_HEIGHT)
        row.topLine:SetWidth(math.max(24, contentWidth - 14))
        setPoint(row.icon, "LEFT", row, "LEFT", 6, 0)
        setPoint(row.sourceText, "RIGHT", row, "RIGHT", -sourceRightInset, 0)
        row.sourceText:SetWidth(sourceWidth)
        setPoint(row.atText, "RIGHT", row.sourceText, "LEFT", -8, 0)
        row.atText:SetWidth(atWidth)
        setPoint(row.inText, "RIGHT", row.atText, "LEFT", -6, 0)
        row.inText:SetWidth(inWidth)
        setPoint(row.spell, "LEFT", row.icon, "RIGHT", 7, 0)
        row.spell:SetWidth(spellWidth)
        row.spellLimit = math.max(14, math.floor(spellWidth / 7))
    end
end

local function setTimerRowHover(row, hover)
    if not row then
        return
    end
    row._trcHover = hover == true
    local baseAlpha = row._trcBaseBgAlpha or 0.12
    local bgAlpha = row._trcHover and math.min(0.34, baseAlpha + 0.13) or baseAlpha
    local lineAlpha = row._trcHover and 0.34 or (row._trcActive and 0.16 or 0.08)
    local accent = row._trcAccentColor or UI.Theme.arcane
    row.bg:SetVertexColor(UI.Theme.glassInner.r, UI.Theme.glassInner.g, UI.Theme.glassInner.b, bgAlpha)
    row.topLine:SetVertexColor(accent.r, accent.g, accent.b, lineAlpha)
    row.accent:SetVertexColor(accent.r, accent.g, accent.b, row._trcActive and 0.95 or 0.35)
end

local function setRowTooltip(row, timerRow)
    row:SetScript("OnEnter", function(self)
        setTimerRowHover(self, true)
        if not GameTooltip then
            return
        end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(tostring(timerRow.fullLabel or timerRow.label or "Boss timer"))
        local body = tooltipLines(timerRow)
        if body ~= "" then
            GameTooltip:AddLine(body, 1, 1, 1, true)
        end
        GameTooltip:Show()
    end)
    row:SetScript("OnLeave", function(self)
        setTimerRowHover(self, false)
        if GameTooltip then
            GameTooltip:Hide()
        end
    end)
end

local function applyRow(row, timerRow)
    local color = timerColor(timerRow)
    local tagColor = accuracyColor(timerRow)
    row.icon:SetTexture(timerRow.icon or UNKNOWN_ICON)
    row.spell:SetText(shorten(timerRow.label or "Boss timer", row.spellLimit or (timerRow.remaining and 24 or 22)))
    row.spell:SetTextColor(UI.Theme.text.r, UI.Theme.text.g, UI.Theme.text.b, timerRow.active and 1 or 0.72)
    row.inText:SetText(formatCountdown(timerRow.remaining))
    row.inText:SetTextColor(color.r, color.g, color.b, timerRow.remaining and 1 or 0.62)
    row.atText:SetText(formatFightTime(timerRow.at))
    row.atText:SetTextColor(UI.Theme.textMuted.r, UI.Theme.textMuted.g, UI.Theme.textMuted.b, 1)
    row.sourceText:SetText(tostring(timerRow.accuracyShort or timerRow.accuracyLabel or timerRow.source or "TRC"))
    row.sourceText:SetTextColor(tagColor.r, tagColor.g, tagColor.b, timerRow.active and 1 or 0.7)
    row.accent:SetVertexColor(color.r, color.g, color.b, timerRow.remaining and 0.95 or 0.35)
    row._trcActive = timerRow.active == true
    row._trcAccentColor = color
    row._trcBaseBgAlpha = timerRow.active and 0.17 or 0.08
    setTimerRowHover(row, row._trcHover == true)
    setRowTooltip(row, timerRow)
    row:Show()
end

local function hideRows(frame, startIndex)
    for index = startIndex, #(frame.rows or {}) do
        frame.rows[index]:Hide()
    end
end

local function setHeadersShown(frame, shown)
    if not frame then
        return
    end
    local method = shown and "Show" or "Hide"
    frame.headerSpell[method](frame.headerSpell)
    frame.headerIn[method](frame.headerIn)
    frame.headerAt[method](frame.headerAt)
    frame.headerSrc[method](frame.headerSrc)
end

local function ensureWarningFrame(frame)
    if frame.warning then
        return frame.warning
    end

    local warning = CreateFrame("Frame", nil, frame)
    warning:SetPoint("TOPLEFT", frame, "TOPLEFT", MARGIN, -47)
    warning:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -MARGIN, MARGIN)

    warning.accent = warning:CreateTexture(nil, "ARTWORK")
    warning.accent:SetTexture(WHITE_TEXTURE)
    warning.accent:SetPoint("TOPLEFT", warning, "TOPLEFT", 0, -1)
    warning.accent:SetPoint("BOTTOMLEFT", warning, "BOTTOMLEFT", 0, 1)
    warning.accent:SetWidth(3)
    warning.accent:SetBlendMode("ADD")

    warning.main = UI.CreateText(warning, "", "GameFontNormalLarge", 320, "LEFT")
    warning.main:SetPoint("TOPLEFT", warning, "TOPLEFT", 10, -3)

    warning.detail = UI.CreateText(warning, "", "GameFontHighlightSmall", 320, "LEFT")
    warning.detail:SetPoint("TOPLEFT", warning.main, "BOTTOMLEFT", 0, -5)
    warning.detail:SetTextColor(UI.Theme.text.r, UI.Theme.text.g, UI.Theme.text.b, 1)

    warning.hint = UI.CreateText(warning, "", "GameFontDisableSmall", 320, "LEFT")
    warning.hint:SetPoint("TOPLEFT", warning.detail, "BOTTOMLEFT", 0, -4)
    warning.hint:SetTextColor(UI.Theme.arcane.r, UI.Theme.arcane.g, UI.Theme.arcane.b, 1)

    warning.progress = UI.CreateProgressBar(nil, warning, 260, 7)
    warning.progress:SetPoint("BOTTOMLEFT", warning, "BOTTOMLEFT", 10, 5)

    warning.countdown = UI.CreateText(warning, "", "GameFontNormalSmall", 46, "RIGHT")
    warning.countdown:SetPoint("LEFT", warning.progress, "RIGHT", 6, 0)
    warning.countdown:SetTextColor(UI.Theme.gold.r, UI.Theme.gold.g, UI.Theme.gold.b, 1)

    warning:Hide()
    frame.warning = warning
    return warning
end

local function layoutWarningFrame(frame)
    local warning = ensureWarningFrame(frame)
    local width = frame:GetWidth() or PANEL_WIDTH
    local contentWidth = math.max(190, width - MARGIN * 2)
    local textWidth = math.max(150, contentWidth - 20)
    warning.main:SetWidth(textWidth)
    warning.detail:SetWidth(textWidth)
    warning.hint:SetWidth(textWidth)
    warning.progress:SetWidth(math.max(120, contentWidth - 72))
    warning.progress._trcWidth = math.max(120, contentWidth - 72)
end

local function restoreTimerPanelChrome(frame)
    if not frame then
        return
    end
    frame.title:SetText("Boss Timers")
    frame.title:SetWidth(90)
    frame.title:SetTextColor(UI.Theme.gold.r, UI.Theme.gold.g, UI.Theme.gold.b, 1)
    frame.modeButton:Show()
    frame.openButton:Show()
    setHeadersShown(frame, true)
    if frame.warning then
        frame.warning:Hide()
    end
end

local function updateTimerWarning(addon, frame)
    local state = frame and frame._trcTimerWarning
    if not state then
        return false
    end

    local now = currentTime()
    if state.expiresAt and state.expiresAt <= now then
        local active = addon and addon.currentAlert or nil
        if active and state.token and active._trcTimerPanelWarningToken == state.token then
            addon.currentAlert = nil
        end
        if addon and addon.HideAlertOverlay then
            addon:HideAlertOverlay()
        end
        frame._trcTimerWarning = nil
        if frame.warning then
            frame.warning:Hide()
        end
        return false
    end

    local alert = state.alert or {}
    if addon and addon.HideAlertOverlay then
        addon:HideAlertOverlay()
    end
    local left = math.max(0, (state.expiresAt or now) - now)
    local duration = math.max(0.1, tonumber(state.duration) or WARNING_DISPLAY_SECONDS)
    local color, label = alertColor(addon, alert)
    local warning = ensureWarningFrame(frame)
    layoutWarningFrame(frame)

    frame.title:SetText("Warning")
    frame.title:SetWidth(90)
    frame.title:SetTextColor(color.r, color.g, color.b, 1)
    frame.modeButton:Hide()
    frame.openButton:Hide()
    frame.summary:SetText(label .. " " .. formatCountdown(left))
    frame.summary:SetTextColor(color.r, color.g, color.b, 1)
    frame.status:SetText("Timers resume in " .. formatCountdown(left))
    frame.status:SetTextColor(UI.Theme.textMuted.r, UI.Theme.textMuted.g, UI.Theme.textMuted.b, 1)
    setHeadersShown(frame, false)
    hideRows(frame, 1)

    warning.main:SetText(tostring(alert.mainText or alert.abilityName or "Warning"))
    warning.main:SetTextColor(color.r, color.g, color.b, 1)
    warning.detail:SetText(tostring(alert.detailText or alert.reason or ""))
    warning.hint:SetText(tostring(alert.classHint or ""))
    warning.progress:SetProgress(left / duration, color)
    warning.countdown:SetText(formatCountdown(left))
    warning.countdown:SetTextColor(color.r, color.g, color.b, 1)
    warning.accent:SetVertexColor(color.r, color.g, color.b, 0.92)
    warning:Show()
    frame:Show()
    return true
end

local function ensureRows(frame, count)
    count = math.max(MIN_ROWS, math.min(MAX_ROWS, count or DEFAULT_ROWS))
    for index = 1, count do
        if not frame.rows[index] then
            local row = createRow(frame)
            row:SetPoint("TOPLEFT", frame, "TOPLEFT", MARGIN, ROW_START_Y - (index - 1) * ROW_HEIGHT)
            frame.rows[index] = row
        end
    end
end

local function resizeTimerPanel(frame)
    local rowCount = visibleRowCount(frame)
    ensureRows(frame, rowCount)
    layoutTimerPanel(frame)
    if frame._trcVisibleRowCount ~= rowCount then
        frame._trcVisibleRowCount = rowCount
        if Addon.RefreshEncounterTimerBars then
            Addon:RefreshEncounterTimerBars()
        end
    end
end

function Addon:SetEncounterTimerPanelMode(mode)
    mode = tostring(mode or ""):lower() == "all" and "all" or "live"
    self:SetSetting("encounterTimerPanelMode", mode)
    self.encounterTimerPanelManualOpen = true
    if self.RefreshEncounterTimerBars then
        self:RefreshEncounterTimerBars()
    end
end

function Addon:CreateEncounterTimerRestoreButton()
    if self.EncounterTimerRestoreButton then
        return self.EncounterTimerRestoreButton
    end

    local button = UI.CreateButton("TbcRaidCoachEncounterTimerRestoreButton", UIParent, "Timers", RESTORE_WIDTH, RESTORE_HEIGHT)
    button:SetFrameStrata("HIGH")
    UI.PositionFromSaved(button, self:GetSetting("encounterTimerRestoreButtonPosition"), "RIGHT", -132, 100)
    UI.MakeMovable(button, function(moved)
        if Addon.profile then
            Addon.profile.encounterTimerRestoreButtonPosition = Addon.profile.encounterTimerRestoreButtonPosition or {}
            UI.SavePosition(moved, Addon.profile.encounterTimerRestoreButtonPosition)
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
    UI.AddTooltip(button, "Show Boss Timers", "Restore the compact boss timer table. Drag to move this button.")
    button:SetScript("OnClick", function(clicked)
        if clicked.suppressRestoreClick then
            clicked.suppressRestoreClick = nil
            return
        end
        Addon:ShowEncounterTimerBars(true)
    end)
    button:Hide()

    self.EncounterTimerRestoreButton = button
    return button
end

function Addon:RefreshEncounterTimerRestoreButton()
    if self:GetSetting("showEncounterTimerBars") == false and self:GetSetting("showEncounterTimerRestoreButton") ~= false then
        local button = self.EncounterTimerRestoreButton or self:CreateEncounterTimerRestoreButton()
        button:Show()
    elseif self.EncounterTimerRestoreButton then
        self.EncounterTimerRestoreButton:Hide()
    end
end

function Addon:ShowEncounterTimerBars(manual)
    self:SetSetting("showEncounterTimerBars", true)
    self:SetSetting("showEncounterTimerRestoreButton", true)
    self.encounterTimerPanelManualOpen = manual == true
    if self.EncounterTimerRestoreButton then
        self.EncounterTimerRestoreButton:Hide()
    end
    self:CreateEncounterTimerBars()
    self:RefreshEncounterTimerBars()
end

function Addon:HideEncounterTimerBars(showRestore)
    self:SetSetting("showEncounterTimerBars", false)
    self:SetSetting("showEncounterTimerRestoreButton", showRestore ~= false)
    self.encounterTimerPanelManualOpen = nil
    if self.EncounterTimerBars then
        self.EncounterTimerBars:Hide()
    end
    if self.EncounterTimerEmphasisBars then
        self.EncounterTimerEmphasisBars:Hide()
    end
    self:RefreshEncounterTimerRestoreButton()
end

local function createPanel(name, savedPosition, fallbackPoint, x, y)
    local frame = UI.CreatePanel(name, UIParent, PANEL_WIDTH, PANEL_HEIGHT, 0.012, 0.02, 0.03, 0.9)
    frame:SetFrameStrata("HIGH")
    frame:Hide()
    if UI.PositionAndSizeFromSaved then
        UI.PositionAndSizeFromSaved(
            frame,
            savedPosition,
            Addon:GetSetting("encounterTimerPanelSize"),
            fallbackPoint,
            x,
            y,
            PANEL_WIDTH,
            PANEL_HEIGHT,
            PANEL_MIN_WIDTH,
            PANEL_MIN_HEIGHT,
            PANEL_MAX_WIDTH,
            PANEL_MAX_HEIGHT
        )
    else
        UI.PositionFromSaved(frame, savedPosition, fallbackPoint, x, y)
    end
    UI.MakeMovable(frame, function(moved)
        if Addon.profile then
            Addon.profile.timerBarPosition = Addon.profile.timerBarPosition or {}
            UI.SavePosition(moved, Addon.profile.timerBarPosition)
        end
    end)

    frame.title = UI.CreateText(frame, "Boss Timers", "GameFontNormalSmall", 90, "LEFT")
    frame.title:SetPoint("TOPLEFT", frame, "TOPLEFT", MARGIN, -8)
    frame.title:SetTextColor(UI.Theme.gold.r, UI.Theme.gold.g, UI.Theme.gold.b, 1)

    frame.modeButton = UI.CreateButton(nil, frame, "All", 42, 16)
    frame.modeButton:SetPoint("TOPLEFT", frame, "TOPLEFT", 102, -6)
    UI.SetButtonAccent(frame.modeButton, "expanded")
    frame.modeButton:SetScript("OnClick", function()
        Addon:SetEncounterTimerPanelMode(timerMode(Addon) == "all" and "live" or "all")
    end)
    UI.AddTooltip(frame.modeButton, "Timer Mode", "Switch between live timers and all known timer spells.")

    frame.summary = UI.CreateText(frame, "Live 0", "GameFontNormalSmall", 86, "RIGHT")
    frame.summary:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -74, -8)
    frame.summary:SetTextColor(UI.Theme.arcane.r, UI.Theme.arcane.g, UI.Theme.arcane.b, 1)

    frame.openButton = UI.CreateButton(nil, frame, "Open", 38, 16)
    frame.openButton:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -32, -6)
    UI.SetButtonAccent(frame.openButton, "selected")
    frame.openButton:SetScript("OnClick", function()
        local encounter = Addon.GetActiveEncounter and Addon:GetActiveEncounter() or nil
        Addon:NavigateToRoute("tools.timers", encounter and { encounterId = encounter.id } or nil)
    end)

    frame.hideButton = UI.CreateButton(nil, frame, "X", 18, 16)
    frame.hideButton:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -MARGIN, -6)
    UI.SetButtonAccent(frame.hideButton, "muted")
    frame.hideButton:SetScript("OnClick", function()
        Addon:HideEncounterTimerBars()
        Addon:Print("Boss timers hidden. Click Timers to restore it, or use /coach timerbars.")
    end)

    frame.status = UI.CreateText(frame, "Waiting", "GameFontHighlightSmall", PANEL_WIDTH - MARGIN * 2, "LEFT")
    frame.status:SetPoint("TOPLEFT", frame, "TOPLEFT", MARGIN, -27)
    frame.status:SetTextColor(UI.Theme.textMuted.r, UI.Theme.textMuted.g, UI.Theme.textMuted.b, 1)

    frame.headerSpell = UI.CreateText(frame, "Spell", "GameFontNormalSmall", 150, "LEFT")
    frame.headerSpell:SetPoint("TOPLEFT", frame, "TOPLEFT", 31, -58)
    frame.headerSpell:SetTextColor(UI.Theme.textMuted.r, UI.Theme.textMuted.g, UI.Theme.textMuted.b, 1)
    frame.headerIn = UI.CreateText(frame, "In", "GameFontNormalSmall", 46, "RIGHT")
    frame.headerIn:SetPoint("TOPLEFT", frame, "TOPLEFT", 204, -58)
    frame.headerIn:SetTextColor(UI.Theme.textMuted.r, UI.Theme.textMuted.g, UI.Theme.textMuted.b, 1)
    frame.headerAt = UI.CreateText(frame, "At", "GameFontNormalSmall", 46, "RIGHT")
    frame.headerAt:SetPoint("TOPLEFT", frame, "TOPLEFT", 254, -58)
    frame.headerAt:SetTextColor(UI.Theme.textMuted.r, UI.Theme.textMuted.g, UI.Theme.textMuted.b, 1)
    frame.headerSrc = UI.CreateText(frame, "Acc", "GameFontNormalSmall", 50, "RIGHT")
    frame.headerSrc:SetPoint("TOPLEFT", frame, "TOPLEFT", 312, -58)
    frame.headerSrc:SetTextColor(UI.Theme.textMuted.r, UI.Theme.textMuted.g, UI.Theme.textMuted.b, 1)

    frame.rows = {}
    ensureRows(frame, visibleRowCount(frame))
    layoutTimerPanel(frame)
    ensureWarningFrame(frame)
    if UI.MakeResizable then
        UI.MakeResizable(frame, {
            minWidth = PANEL_MIN_WIDTH,
            minHeight = PANEL_MIN_HEIGHT,
            maxWidth = PANEL_MAX_WIDTH,
            maxHeight = PANEL_MAX_HEIGHT,
            saveCallback = function(resized)
                if Addon.profile then
                    Addon.profile.timerBarPosition = Addon.profile.timerBarPosition or {}
                    Addon.profile.encounterTimerPanelSize = Addon.profile.encounterTimerPanelSize or {}
                    UI.SavePosition(resized, Addon.profile.timerBarPosition)
                    UI.SaveSize(resized, Addon.profile.encounterTimerPanelSize)
                end
            end,
            onResize = function()
                resizeTimerPanel(frame)
            end,
            onResizeStop = function()
                if Addon.RefreshEncounterTimerBars then
                    Addon:RefreshEncounterTimerBars()
                end
            end,
        })
    end
    return frame
end

function Addon:CreateEncounterTimerBars()
    if self.EncounterTimerBars and self.EncounterTimerEmphasisBars then
        return self.EncounterTimerBars, self.EncounterTimerEmphasisBars
    end

    local normal = createPanel(
        "TbcRaidCoachEncounterTimerBars",
        self:GetSetting("timerBarPosition"),
        "RIGHT",
        -132,
        100
    )

    local emphasis = CreateFrame("Frame", "TbcRaidCoachEncounterTimerEmphasisBars", UIParent)
    emphasis.rows = {}
    emphasis:Hide()

    local function refreshOnUpdate(self, elapsed)
        if self._trcIsResizing then
            self.elapsed = 0
            return
        end
        self.elapsed = (self.elapsed or 0) + (elapsed or 0)
        if self.elapsed >= 0.25 then
            self.elapsed = 0
            Addon:RefreshEncounterTimerBars()
        end
    end

    normal.elapsed = 0
    normal:SetScript("OnUpdate", refreshOnUpdate)
    emphasis.elapsed = 0
    emphasis:SetScript("OnUpdate", refreshOnUpdate)

    self.EncounterTimerBars = normal
    self.EncounterTimerEmphasisBars = emphasis
    return normal, emphasis
end

function Addon:RefreshEncounterTimerBars(encounter)
    if self:GetSetting("showEncounterTimerBars") == false then
        if self.EncounterTimerBars then
            self.EncounterTimerBars:Hide()
        end
        if self.EncounterTimerEmphasisBars then
            self.EncounterTimerEmphasisBars:Hide()
        end
        self:RefreshEncounterTimerRestoreButton()
        return
    end

    if self.EncounterTimerRestoreButton then
        self.EncounterTimerRestoreButton:Hide()
    end

    local normal, emphasis = self:CreateEncounterTimerBars()
    local rowCount = visibleRowCount(normal)
    ensureRows(normal, rowCount)
    layoutTimerPanel(normal)
    normal._trcVisibleRowCount = rowCount
    encounter = encounter or (self.GetActiveEncounter and self:GetActiveEncounter() or nil)
    if emphasis then
        emphasis:Hide()
    end
    if updateTimerWarning(self, normal) then
        self:RefreshEncounterTimerRestoreButton()
        return
    end
    restoreTimerPanelChrome(normal)
    if not encounter or (self.IsEncounterAllowedForLiveSurface and not self:IsEncounterAllowedForLiveSurface(encounter)) then
        local mode = timerMode(self)
        normal.modeButton:SetText(mode == "all" and "Live" or "All")
        UI.SetButtonAccent(normal.modeButton, mode == "all" and "selected" or "expanded")
        normal.summary:SetText(mode == "all" and "All 0" or "Live 0")
        normal.summary:SetTextColor(UI.Theme.textMuted.r, UI.Theme.textMuted.g, UI.Theme.textMuted.b, 1)
        normal.status:SetText(encounter and "Boss timers disabled here" or "No active boss")
        hideRows(normal, 1)
        if self.encounterTimerPanelManualOpen then
            normal:Show()
        else
            normal:Hide()
        end
        self:RefreshEncounterTimerRestoreButton()
        return
    end

    local mode = timerMode(self)
    local rows = buildRows(self, encounter, rowCount, mode)
    local liveCount = 0
    for _, row in ipairs(rows) do
        if row.active then
            liveCount = liveCount + 1
        end
    end

    normal.modeButton:SetText(mode == "all" and "Live" or "All")
    UI.SetButtonAccent(normal.modeButton, mode == "all" and "selected" or "expanded")
    normal.summary:SetText((mode == "all" and "All " or "Live ") .. tostring(mode == "all" and #rows or liveCount))
    normal.summary:SetTextColor((liveCount > 0 and UI.Theme.arcane or UI.Theme.textMuted).r, (liveCount > 0 and UI.Theme.arcane or UI.Theme.textMuted).g, (liveCount > 0 and UI.Theme.arcane or UI.Theme.textMuted).b, 1)

    local phase = self.GetEncounterPhase and self:GetEncounterPhase() or nil
    normal.status:SetText(shorten(tostring(encounter.name or "Boss"), 32) .. (phase and (" / P" .. tostring(phase)) or ""))

    for index = 1, rowCount do
        local row = rows[index]
        if row then
            applyRow(normal.rows[index], row)
        else
            normal.rows[index]:Hide()
        end
    end
    hideRows(normal, rowCount + 1)

    if #rows > 0 or self.encounterTimerPanelManualOpen then
        normal:Show()
    else
        normal:Hide()
    end
    self:RefreshEncounterTimerRestoreButton()
end

function Addon:ShowEncounterTimerWarning(alert)
    if not alert or alert.reason == "timer_countdown" or alert.suppressTimerPanelWarning then
        return false
    end
    if not alert.encounterId and not alert.abilityId then
        return false
    end
    if self:GetSetting("showEncounterTimerBars") == false then
        return false
    end
    if alert.encounterId and self.IsEncounterAllowedForLiveSurface and not self:IsEncounterAllowedForLiveSurface(alert.encounterId) then
        return false
    end

    local frame = self:CreateEncounterTimerBars()
    if not frame then
        return false
    end

    local now = currentTime()
    local token = {}
    alert._trcTimerPanelWarningToken = token
    alert.startedAt = now
    alert.duration = WARNING_DISPLAY_SECONDS
    alert.expiresAt = now + WARNING_DISPLAY_SECONDS
    frame._trcTimerWarning = {
        alert = alert,
        token = token,
        startedAt = now,
        duration = WARNING_DISPLAY_SECONDS,
        expiresAt = alert.expiresAt,
    }
    if self.HideAlertOverlay then
        self:HideAlertOverlay()
    end
    self:RefreshEncounterTimerBars(alert.encounterId and self.GetEncounter and self:GetEncounter(alert.encounterId) or nil)
    if not alert.silent and self.PlayCoachSound then
        self:PlayCoachSound(alert.priority)
    end
    return true
end

function Addon:ToggleEncounterTimerBars()
    local enabled = self:GetSetting("showEncounterTimerBars") ~= false
    if enabled then
        self:HideEncounterTimerBars()
        self:Print("Boss timers hidden. Click Timers to restore it.")
    else
        self:ShowEncounterTimerBars(true)
        self:Print("Boss timers shown.")
    end
end
