local ADDON_NAME, ns = ...
local Addon = TbcRaidCoach
local UI = Addon.UI

local NORMAL_WIDTH = 380
local NORMAL_HEIGHT = 132
local EMPHASIS_WIDTH = 380
local EMPHASIS_HEIGHT = 132
local NORMAL_ROWS = 3
local EMPHASIS_ROWS = 0
local ROW_HEIGHT = 30
local WHITE_TEXTURE = "Interface\\Buttons\\WHITE8X8"

local function currentTime()
    return GetTime and GetTime() or 0
end

local function formatSeconds(seconds)
    seconds = tonumber(seconds or 0) or 0
    if seconds <= 0.5 then
        return "NOW"
    end
    if seconds >= 60 then
        local whole = math.floor(seconds + 0.5)
        return string.format("%d:%02d", math.floor(whole / 60), whole % 60)
    end
    return tostring(math.max(1, math.floor(seconds + 0.5))) .. "s"
end

local function trim(value)
    value = tostring(value or "")
    return value:gsub("^%s+", ""):gsub("%s+$", "")
end

local function shortName(name)
    name = tostring(name or "")
    return name:match("^([^-]+)") or name
end

local function sentence(value)
    value = trim(value)
    local first = value:match("^([^%.!%?]+)[%.!%?]?")
    return trim(first or value)
end

local function capitalize(value)
    value = trim(value)
    if value == "" then
        return value
    end
    return value:sub(1, 1):upper() .. value:sub(2)
end

local function shorten(value, limit)
    value = trim(value)
    limit = limit or 46
    if value:len() <= limit then
        return value
    end
    return trim(value:sub(1, limit - 3)) .. "..."
end

local function priorityValue(priority)
    if Addon.GetAlertPriority then
        return Addon:GetAlertPriority(priority)
    end
    return tonumber(priority) or 0
end

local function timerColor(timer)
    local remaining = tonumber(timer and timer.remaining or 999) or 999
    local priority = priorityValue(timer and timer.priority)
    if timer and timer.noiseAction == "quiet" then
        return UI.Theme.textMuted, "muted"
    elseif remaining <= 5 or (priority >= 90 and remaining <= 10) then
        return UI.Theme.ember, "danger"
    elseif remaining <= 15 or (timer and timer.roleRelevant) then
        return UI.Theme.gold, "selected"
    elseif timer and timer.riskState == "danger" then
        return UI.Theme.gold, "selected"
    end
    return UI.Theme.arcane, "expanded"
end

local function abilityForTimer(timer)
    if timer and timer.ability then
        return timer.ability
    end
    if not timer or not timer.encounterId or not timer.abilityId or not Addon.GetEncounter then
        return nil
    end
    local encounter = Addon:GetEncounter(timer.encounterId)
    for _, ability in ipairs(encounter and encounter.abilities or {}) do
        if tostring(ability.id or "") == tostring(timer.abilityId or "") then
            return ability
        end
    end
    return nil
end

local function timerLabel(timer)
    local label = tostring(timer and timer.label or "Boss timer")
    label = label:gsub("^Learned:%s*", "")
    if timer and timer.targetName and not label:find(tostring(timer.targetName), 1, true) then
        label = label .. " - " .. shortName(timer.targetName)
    end
    return shorten(label, 34)
end

local function actionHint(timer, remaining)
    local ability = abilityForTimer(timer)
    if timer and timer.targetName then
        return "Target: " .. shorten(shortName(timer.targetName), 34)
    end

    local roleText
    if ability and ability.roleText and Addon.BuildPlayerContext then
        local encounter = Addon.GetEncounter and timer and timer.encounterId and Addon:GetEncounter(timer.encounterId) or nil
        local context = Addon:BuildPlayerContext(encounter)
        roleText = context and context.mainRole and ability.roleText[context.mainRole] or nil
    end

    local text = roleText or (ability and ability.normalText) or (ability and ability.expertText) or nil
    if text then
        text = sentence(text:match("%-%s*(.+)$") or text)
        if text ~= "" then
            return shorten(capitalize(text), 46)
        end
    end

    if timer and timer.ownerLabel and timer.ownerLabel ~= "raid lead" and timer.ownerLabel ~= "everyone" then
        return "Owner: " .. shorten(timer.ownerLabel, 36)
    end
    if remaining <= 5 then
        return "Act now"
    elseif remaining <= 15 then
        return "Get ready"
    end
    return "Upcoming raid timer"
end

local function createWash(parent, color, alpha)
    local texture = parent:CreateTexture(nil, "BACKGROUND")
    texture:SetTexture(WHITE_TEXTURE)
    texture:SetVertexColor(color.r, color.g, color.b, alpha or color.a or 1)
    texture:SetAllPoints(parent)
    texture:SetBlendMode("ADD")
    return texture
end

local function createTimerRow(parent, width)
    local row = CreateFrame("Frame", nil, parent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    row:SetSize(width, ROW_HEIGHT)
    UI.ApplyBackdrop(row, 0.015, 0.022, 0.03, 0.82, false)
    row.wash = createWash(row, UI.Theme.arcane, 0.05)

    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetPoint("LEFT", row, "LEFT", 5, 0)
    row.icon:SetSize(22, 22)
    row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    row.icon:SetTexture("Interface\\Icons\\INV_Misc_QuestionMark")

    row.label = UI.CreateText(row, "", "GameFontNormal", width - 128, "LEFT")
    row.label:SetPoint("TOPLEFT", row.icon, "RIGHT", 8, -3)

    row.source = UI.CreateText(row, "", "GameFontDisableSmall", width - 134, "LEFT")
    row.source:SetPoint("TOPLEFT", row.label, "BOTTOMLEFT", 0, -2)
    row.source:SetTextColor(UI.Theme.textMuted.r, UI.Theme.textMuted.g, UI.Theme.textMuted.b, 1)

    row.time = UI.CreateText(row, "", "GameFontNormal", 66, "RIGHT")
    row.time:SetPoint("RIGHT", row, "RIGHT", -9, 0)

    row.progress = UI.CreateProgressBar(nil, row, width - 92, 5)
    row.progress:SetPoint("BOTTOMLEFT", row.icon, "RIGHT", 8, 4)
    row.progress:SetPoint("RIGHT", row.time, "LEFT", -10, 0)
    row.progress._trcWidth = width - 136

    return row
end

local function buildAnchor(name, title, width, height, savedPosition, fallbackPoint, x, y)
    local frame = UI.CreatePanel(name, UIParent, width, height, 0.012, 0.02, 0.03, 0.82)
    frame:SetFrameStrata("HIGH")
    frame:Hide()
    UI.PositionFromSaved(frame, savedPosition, fallbackPoint, x, y)
    UI.MakeMovable(frame, function(moved)
        if not Addon.profile then
            return
        end
        if name == "TbcRaidCoachEncounterTimerEmphasisBars" then
            Addon.profile.emphasizedTimerBarPosition = Addon.profile.emphasizedTimerBarPosition or {}
            UI.SavePosition(moved, Addon.profile.emphasizedTimerBarPosition)
        else
            Addon.profile.timerBarPosition = Addon.profile.timerBarPosition or {}
            UI.SavePosition(moved, Addon.profile.timerBarPosition)
        end
    end)

    frame.title = UI.CreateText(frame, title, "GameFontNormalSmall", width - 64, "LEFT")
    frame.title:SetPoint("TOPLEFT", frame, "TOPLEFT", 10, -7)
    frame.title:SetTextColor(UI.Theme.gold.r, UI.Theme.gold.g, UI.Theme.gold.b, 1)

    frame.hideButton = UI.CreateButton(nil, frame, "Hide", 44, 18)
    frame.hideButton:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -8, -5)
    UI.SetButtonAccent(frame.hideButton, "muted")
    frame.hideButton:SetScript("OnClick", function()
        Addon:SetSetting("showEncounterTimerBars", false)
        if Addon.EncounterTimerBars then
            Addon.EncounterTimerBars:Hide()
        end
        if Addon.EncounterTimerEmphasisBars then
            Addon.EncounterTimerEmphasisBars:Hide()
        end
        Addon:Print("Encounter timer bars hidden. Use /coach timerbars to show them again.")
    end)

    frame.rows = {}
    return frame
end

local function applyRow(row, timer, width)
    local remaining = tonumber(timer.remaining or 0) or 0
    local duration = math.max(remaining, tonumber(timer.duration or remaining) or remaining, 0.1)
    local color, state = timerColor(timer)

    row.icon:SetTexture(timer.icon or "Interface\\Icons\\INV_Misc_QuestionMark")
    row.label:SetText(timerLabel(timer))
    row.label:SetTextColor(color.r, color.g, color.b, 1)
    row.source:SetText(actionHint(timer, remaining))
    row.time:SetText(formatSeconds(remaining))
    row.time:SetTextColor(color.r, color.g, color.b, 1)
    row.progress._trcWidth = width - 136
    row.progress:SetProgress(math.max(0, math.min(1, remaining / duration)), color)
    row.wash:SetVertexColor(color.r, color.g, color.b, state == "danger" and 0.14 or 0.07)
    if row.SetBackdropBorderColor then
        row:SetBackdropBorderColor(color.r, color.g, color.b, state == "danger" and 0.9 or 0.45)
    end
    row:Show()
end

local function hideUnusedRows(rows, startIndex)
    for index = startIndex, #(rows or {}) do
        rows[index]:Hide()
    end
end

local function ensureRows(frame, count, width)
    for index = 1, count do
        if not frame.rows[index] then
            local row = createTimerRow(frame, width - 18)
            row:SetPoint("TOPLEFT", frame, "TOPLEFT", 9, -30 - (index - 1) * (ROW_HEIGHT + 3))
            frame.rows[index] = row
        end
    end
end

function Addon:CreateEncounterTimerBars()
    if self.EncounterTimerBars and self.EncounterTimerEmphasisBars then
        return self.EncounterTimerBars, self.EncounterTimerEmphasisBars
    end

    local normal = buildAnchor(
        "TbcRaidCoachEncounterTimerBars",
        "Next Mechanics",
        NORMAL_WIDTH,
        NORMAL_HEIGHT,
        self:GetSetting("timerBarPosition"),
        "RIGHT",
        -132,
        100
    )
    ensureRows(normal, NORMAL_ROWS, NORMAL_WIDTH)

    local emphasis = buildAnchor(
        "TbcRaidCoachEncounterTimerEmphasisBars",
        "Timer Alerts",
        EMPHASIS_WIDTH,
        EMPHASIS_HEIGHT,
        self:GetSetting("emphasizedTimerBarPosition"),
        "CENTER",
        0,
        72
    )
    ensureRows(emphasis, EMPHASIS_ROWS, EMPHASIS_WIDTH)

    local function refreshOnUpdate(self, elapsed)
        self.elapsed = (self.elapsed or 0) + (elapsed or 0)
        if self.elapsed >= 0.12 then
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
        return
    end

    local normal, emphasis = self:CreateEncounterTimerBars()
    encounter = encounter or (self.GetActiveEncounter and self:GetActiveEncounter() or nil)
    if not encounter or (self.IsEncounterAllowedForLiveSurface and not self:IsEncounterAllowedForLiveSurface(encounter)) then
        normal:Hide()
        emphasis:Hide()
        return
    end

    local timers = self.GetEnrichedEncounterTimers and self:GetEnrichedEncounterTimers(encounter, 12, { includeHidden = false }) or (self.GetActiveEncounterTimers and self:GetActiveEncounterTimers(encounter, 12) or {})
    local displayTimers = {}
    local now = currentTime()
    for _, timer in ipairs(timers) do
        if timer.noiseAction == "lead" and not (Addon.Utils and Addon.Utils.IsLeaderOrAssistant and Addon.Utils.IsLeaderOrAssistant()) then
            timer = nil
        end
        if timer then
            timer.remaining = timer.remaining or ((timer.expiresAt or now) - now)
            table.insert(displayTimers, timer)
        end
    end

    normal.title:SetText("Next Mechanics - " .. tostring(encounter.name or "Boss"))
    emphasis:Hide()
    hideUnusedRows(emphasis.rows, 1)

    for index = 1, NORMAL_ROWS do
        local timer = displayTimers[index]
        if timer then
            applyRow(normal.rows[index], timer, NORMAL_WIDTH)
        else
            normal.rows[index]:Hide()
        end
    end
    hideUnusedRows(normal.rows, NORMAL_ROWS + 1)

    if #displayTimers > 0 then
        normal:Show()
    else
        normal:Hide()
    end
end

function Addon:ToggleEncounterTimerBars()
    local enabled = self:GetSetting("showEncounterTimerBars") ~= false
    self:SetSetting("showEncounterTimerBars", not enabled)
    if enabled then
        if self.EncounterTimerBars then
            self.EncounterTimerBars:Hide()
        end
        if self.EncounterTimerEmphasisBars then
            self.EncounterTimerEmphasisBars:Hide()
        end
        self:Print("Encounter timer bars hidden.")
    else
        self:CreateEncounterTimerBars()
        self:RefreshEncounterTimerBars()
        self:Print("Encounter timer bars shown.")
    end
end
