local ADDON_NAME, ns = ...
local Addon = TbcRaidCoach
local UI = Addon.UI

local function contentWidth(parent)
    return parent._trcContentWidth or 590
end

local function resolveEncounter(addon, encounter)
    if type(encounter) == "string" then
        return addon:GetEncounter(encounter) or addon:FindEncounterByAlias(encounter)
    end
    if encounter then
        return encounter
    end
    local target = addon.FindEncounterByUnit and addon:FindEncounterByUnit("target") or nil
    if target then
        return target
    end
    local active = addon.GetActiveEncounter and addon:GetActiveEncounter() or nil
    if active then
        return active
    end
    if addon.selectedEncounterId then
        return addon:GetEncounter(addon.selectedEncounterId)
    end
    return nil
end

local function findEncounterActor(encounter, actorId)
    for _, actor in ipairs((encounter and encounter.actors) or {}) do
        if actor.id == actorId then
            return actor
        end
    end
    return nil
end

local function addLine(parent, text, y, font, color)
    local width = contentWidth(parent)
    local line = UI.Track(parent, UI.CreateText(parent, tostring(text or ""), font or "GameFontHighlightSmall", width, "LEFT"))
    line:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
    if color then
        line:SetTextColor(color.r, color.g, color.b, color.a or 1)
    end
    return y - math.max(20, line:GetStringHeight() + 6)
end

local function isSectionLine(line)
    if line == "" then
        return false
    end
    if line:sub(-1) == ":" then
        return true
    end
    return line == "Raid Night Review" or line == "Next pull actions:" or line == "Recommended cleanup:"
end

local function addLines(parent, lines, y)
    for _, line in ipairs(lines or {}) do
        if line == "" then
            y = y - 12
        elseif isSectionLine(line) then
            y = addLine(parent, line, y, "GameFontNormal", UI.Theme.gold)
        else
            y = addLine(parent, line, y, "GameFontHighlightSmall", UI.Theme.text)
        end
    end
    return y
end

local function addButton(parent, label, x, y, width, onClick, state)
    local button = UI.Track(parent, UI.CreateButton(nil, parent, label, width or 116, 24))
    button:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    if state then
        UI.SetButtonAccent(button, state)
    end
    button:SetScript("OnClick", onClick)
    return button
end

local function addWrappedButton(parent, label, x, y, width, onClick, state)
    local fullWidth = contentWidth(parent)
    width = width or 116
    if x > 0 and x + width > fullWidth then
        x = 0
        y = y - 30
    end
    addButton(parent, label, x, y, width, onClick, state)
    return x + width + 8, y
end

local function copyRouteParams(params)
    local copy = {}
    for key, value in pairs(params or {}) do
        if value ~= nil then
            copy[key] = value
        end
    end
    return copy
end

local function showHiddenActionRows(params)
    local value = params and params.showHidden
    return value == true or tostring(value or "") == "1" or tostring(value or ""):lower() == "true"
end

local function refreshActionRows(parent)
    local routeId = parent and parent._trcActionRowRouteId or nil
    local params = parent and parent._trcActionRowRouteParams or nil
    routeId = routeId or (Addon.GetCurrentRouteId and Addon:GetCurrentRouteId()) or nil
    params = params or (Addon.GetCurrentRouteParams and Addon:GetCurrentRouteParams()) or nil
    if routeId then
        Addon:NavigateToRoute(routeId, params, { replace = true })
    end
end

local function printActionRowMessage(message)
    if Addon.Print and message then
        Addon:Print(message)
    end
end

local function addActionRowDismissButton(card, row, parent)
    if not Addon.IsActionRowDismissible or not Addon:IsActionRowDismissible(row) then
        return 0
    end
    local hidden = row.actionRowHidden == true
    local label = hidden and "Undo" or "x"
    local width = hidden and 50 or 24
    local button = UI.Track(card, UI.CreateButton(nil, card, label, width, 20))
    button:SetPoint("TOPRIGHT", card, "TOPRIGHT", -12, -10)
    UI.SetButtonAccent(button, hidden and "expanded" or "muted")
    button:SetScript("OnClick", function()
        local ok, message
        if hidden then
            local key = row.dismissKey or (Addon.GetActionRowDismissKey and Addon:GetActionRowDismissKey(row))
            ok, message = Addon:RestoreActionRow(key)
        else
            ok, message = Addon:DismissActionRow(row)
        end
        printActionRowMessage(message)
        if ok then
            refreshActionRows(parent)
        end
    end)
    UI.AddTooltip(button, hidden and "Restore Row" or (row.dismissVerb or (Addon.GetActionRowDismissVerb and Addon:GetActionRowDismissVerb(row)) or "Dismiss"), hidden and "Show this row again." or "Hide this exact row until it changes. Live pull gates are snoozed instead of hidden forever.")
    return width + 8
end

local function prepareActionRows(parent, y, routeId, routeParams, rows, options)
    rows = rows or {}
    routeParams = copyRouteParams(routeParams or (options and options.routeParams) or {})
    local showHidden = showHiddenActionRows(options and options.routeParams)
    if showHidden then
        routeParams.showHidden = "1"
    else
        routeParams.showHidden = nil
    end
    parent._trcActionRowRouteId = routeId
    parent._trcActionRowRouteParams = routeParams
    parent._trcActionRowsPrepared = true

    local visibleRows, hiddenCount = rows, 0
    if Addon.FilterActionRows then
        visibleRows, hiddenCount = Addon:FilterActionRows(rows, { showHidden = showHidden })
    end

    if hiddenCount > 0 or showHidden then
        local text = showHidden
            and ("Showing " .. tostring(hiddenCount) .. " hidden reviewed row(s).")
            or (tostring(hiddenCount) .. " reviewed row(s) hidden until they change.")
        y = addLine(parent, text, y, "GameFontHighlightSmall", UI.Theme.textMuted)
        local x = 0
        x, y = addWrappedButton(parent, showHidden and "Hide Hidden" or ("Hidden " .. tostring(hiddenCount)), x, y, showHidden and 112 or 104, function()
            local nextParams = copyRouteParams(routeParams)
            nextParams.showHidden = showHidden and nil or "1"
            Addon:NavigateToRoute(routeId, nextParams, { replace = true })
        end, hiddenCount > 0 and "selected" or "muted")
        if hiddenCount > 0 then
            x, y = addWrappedButton(parent, "Restore Visible", x, y, 132, function()
                local restored = Addon.RestoreActionRows and Addon:RestoreActionRows(rows) or 0
                printActionRowMessage("Restored " .. tostring(restored) .. " hidden row(s).")
                local nextParams = copyRouteParams(routeParams)
                nextParams.showHidden = nil
                Addon:NavigateToRoute(routeId, nextParams, { replace = true })
            end, "expanded")
        end
        y = y - 42
    end
    return visibleRows, y, hiddenCount
end

local function addCardRow(parent, row, y, onClick, height)
    if row and (row.routeId == "tools.confidencegate" or row.routeId == "tools.pullgate") and Addon:GetSetting("showGateSurfaces") == false then
        return y, nil
    end
    if parent and not parent._trcActionRowsPrepared and Addon.IsActionRowDismissed and Addon:IsActionRowDismissed(row) then
        return y, nil
    end
    local width = contentWidth(parent)
    height = height or 60
    local card = UI.Track(parent, UI.CreateCard(nil, parent, width, height, nil, row and row.state))
    card:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
    if onClick then
        card:EnableMouse(true)
        card:SetScript("OnMouseUp", function(_, button)
            if button == "LeftButton" then
                onClick(row)
            end
        end)
    end

    local tooltipTitle = tostring(row and (row.label or row.title) or "Row")
    local tooltipBody = tostring(row and (row.tooltip or row.detail) or "")
    if row and (row.routeId or row.actionId) then
        tooltipBody = tooltipBody .. "\nClick to open."
    end
    local dismissReserve = addActionRowDismissButton(card, row, parent)
    local info = UI.Track(card, UI.CreateInfoIcon(nil, card, tooltipTitle, tooltipBody))
    info:SetPoint("TOPRIGHT", card, "TOPRIGHT", -12 - dismissReserve, -10)

    local title = UI.CreateText(card, tooltipTitle, "GameFontNormal", math.min(330, width - 56 - dismissReserve), "LEFT")
    title:SetPoint("TOPLEFT", card, "TOPLEFT", 14, -10)
    title:SetTextColor(UI.Theme.gold.r, UI.Theme.gold.g, UI.Theme.gold.b, 1)

    local detail = UI.CreateText(card, tostring(row and row.detail or ""), "GameFontHighlightSmall", width - 56 - dismissReserve, "LEFT")
    detail:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -6)
    detail:SetTextColor(UI.Theme.textMuted.r, UI.Theme.textMuted.g, UI.Theme.textMuted.b, 1)
    UI.AddTooltip(card, tooltipTitle, tooltipBody)
    return y - height - 10, card
end

local function addItemCardRow(parent, row, y, onClick, height)
    if row and (row.routeId == "tools.confidencegate" or row.routeId == "tools.pullgate") and Addon:GetSetting("showGateSurfaces") == false then
        return y, nil
    end
    if parent and not parent._trcActionRowsPrepared and Addon.IsActionRowDismissed and Addon:IsActionRowDismissed(row) then
        return y, nil
    end
    if not row or not row.itemId or not UI.CreateLootItemButton then
        return addCardRow(parent, row, y, onClick, height)
    end

    local width = contentWidth(parent)
    height = height or 74
    local card = UI.Track(parent, UI.CreateCard(nil, parent, width, height, nil, row.state))
    card:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
    if UI.BindItemTooltip then
        UI.BindItemTooltip(card, row, {
            routeId = row.routeId or "tools.lootdecision",
            routeParams = row.params or { itemId = row.itemId, itemValue = row.itemLink or row.itemId },
        })
    elseif onClick then
        card:EnableMouse(true)
        card:SetScript("OnMouseUp", function(_, button)
            if button == "LeftButton" then
                onClick(row)
            end
        end)
    end

    local icon = UI.Track(card, UI.CreateLootItemButton(nil, card, row, 48))
    icon:SetPoint("TOPLEFT", card, "TOPLEFT", 14, -13)
    local tooltipTitle = tostring(row.label or row.itemName or row.itemId)
    local tooltipBody = tostring(row.tooltip or row.detail or "Hover the item icon for the native item tooltip.")
    local dismissReserve = addActionRowDismissButton(card, row, parent)
    local info = UI.Track(card, UI.CreateInfoIcon(nil, card, tooltipTitle, tooltipBody))
    info:SetPoint("TOPRIGHT", card, "TOPRIGHT", -12 - dismissReserve, -10)
    local title = UI.CreateText(card, tooltipTitle, "GameFontNormal", width - 108 - dismissReserve, "LEFT")
    title:SetPoint("TOPLEFT", card, "TOPLEFT", 74, -10)
    title:SetTextColor(UI.Theme.gold.r, UI.Theme.gold.g, UI.Theme.gold.b, 1)
    local detail = UI.CreateText(card, tostring(row.detail or ""), "GameFontHighlightSmall", width - 108 - dismissReserve, "LEFT")
    detail:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -7)
    detail:SetTextColor(UI.Theme.textMuted.r, UI.Theme.textMuted.g, UI.Theme.textMuted.b, 1)
    return y - height - 10, card
end

local function applyRouteOrAction(row)
    if not row then
        return
    end
    if row.actionId then
        local ok, message, routeId, routeParams = Addon:RunCommandPaletteAction(row.actionId, row.params)
        Addon:Print(message)
        if routeId then
            Addon:NavigateToRoute(routeId, routeParams)
        elseif ok then
            Addon:NavigateToRoute("tools.palette", row.params, { replace = true })
        end
    elseif row.routeId then
        Addon:NavigateToRoute(row.routeId, row.params)
    end
end

local function toolTrim(text, limit)
    text = tostring(text or "")
    limit = limit or 80
    if text:len() <= limit then
        return text
    end
    return text:sub(1, math.max(1, limit - 3)) .. "..."
end

local function toolStateColor(state)
    if state == "danger" then
        return UI.Theme.ember
    elseif state == "selected" then
        return UI.Theme.gold
    elseif state == "expanded" then
        return UI.Theme.arcane
    elseif state == "muted" then
        return UI.Theme.textMuted
    end
    return UI.Theme.fel
end

local function toolClickable(frame, routeId, params, title, detail)
    if not frame or not routeId then
        return
    end
    frame:EnableMouse(true)
    if frame.RegisterForClicks then
        frame:RegisterForClicks("LeftButtonUp")
    end
    frame:SetScript("OnMouseUp", function(_, button)
        if button == "LeftButton" then
            Addon:NavigateToRoute(routeId, params)
        end
    end)
    UI.AddTooltip(frame, title, tostring(detail or "") .. "\nClick to open.")
end

local function addToolHero(parent, title, detail, y, options)
    options = options or {}
    local width = contentWidth(parent)
    local height = options.height or 118
    local state = options.state or "selected"
    local card = UI.Track(parent, UI.CreateCard(nil, parent, width, height, nil, state))
    card:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
    toolClickable(card, options.routeId, options.params, title, detail)

    local art = card:CreateTexture(nil, "ARTWORK")
    art:SetPoint("TOPRIGHT", card, "TOPRIGHT", -5, -5)
    art:SetPoint("BOTTOMRIGHT", card, "BOTTOMRIGHT", -5, 5)
    art:SetWidth(math.max(150, math.floor(width * 0.3)))
    art:SetTexture(options.texture or Addon.logoTexture or "Interface\\Icons\\INV_Misc_Map_01")
    art:SetTexCoord(0.04, 0.96, 0.04, 0.96)
    art:SetAlpha(options.textureAlpha or 0.18)

    local shade = card:CreateTexture(nil, "OVERLAY")
    shade:SetTexture("Interface\\Buttons\\WHITE8X8")
    shade:SetAllPoints(card)
    shade:SetVertexColor(0, 0, 0, 0.38)

    local eyebrow = UI.CreateText(card, options.eyebrow or "Tool Surface", "GameFontDisableSmall", 220, "LEFT")
    eyebrow:SetPoint("TOPLEFT", card, "TOPLEFT", 16, -12)
    eyebrow:SetTextColor(UI.Theme.arcane.r, UI.Theme.arcane.g, UI.Theme.arcane.b, 1)

    local titleWidth = math.max(260, width - 210)
    local name = UI.CreateText(card, tostring(title or "Tool"), "GameFontNormalLarge", titleWidth, "LEFT")
    name:SetPoint("TOPLEFT", eyebrow, "BOTTOMLEFT", 0, -6)
    name:SetTextColor(UI.Theme.gold.r, UI.Theme.gold.g, UI.Theme.gold.b, 1)

    local line = UI.CreateText(card, toolTrim(detail, 120), "GameFontHighlightSmall", titleWidth, "LEFT")
    line:SetPoint("TOPLEFT", name, "BOTTOMLEFT", 0, -7)
    line:SetTextColor(UI.Theme.text.r, UI.Theme.text.g, UI.Theme.text.b, 1)

    local badgeX = 16
    for _, badge in ipairs(options.badges or {}) do
        local badgeWidth = badge.width or math.min(150, math.max(74, tostring(badge.label or ""):len() * 7 + 22))
        local badgeFrame = UI.Track(card, UI.CreateBadge(card, badge.label, badgeWidth, badge.state or state))
        badgeFrame:SetPoint("BOTTOMLEFT", card, "BOTTOMLEFT", badgeX, 13)
        if badge.detail then
            UI.AddTooltip(badgeFrame, badge.label, badge.detail)
        end
        badgeX = badgeX + badgeWidth + 8
        if badgeX > width - 220 then
            break
        end
    end

    if options.primaryLabel and options.primaryRoute then
        local button = UI.Track(card, UI.CreateButton(nil, card, options.primaryLabel, options.primaryWidth or 116, 28))
        button:SetPoint("BOTTOMRIGHT", card, "BOTTOMRIGHT", -16, 14)
        UI.SetButtonAccent(button, state)
        button:SetScript("OnClick", function()
            Addon:NavigateToRoute(options.primaryRoute, options.primaryParams or options.params)
        end)
        UI.AddTooltip(button, options.primaryLabel, options.primaryDetail or "Open the primary page for this workflow.")
    end

    local info = UI.Track(card, UI.CreateInfoIcon(nil, card, title, detail))
    info:SetPoint("TOPRIGHT", card, "TOPRIGHT", -12, -10)
    return y - height - 16
end

local function addToolActionStrip(parent, y, actions)
    local width = contentWidth(parent)
    local columns = width >= 760 and 4 or 2
    local gap = 10
    local tileWidth = math.floor((width - ((columns - 1) * gap)) / columns)
    local tileHeight = 58
    local x = 0
    local rowY = y
    local bottomY = y
    for index, action in ipairs(actions or {}) do
        if index > 1 and x + tileWidth > width then
            x = 0
            rowY = rowY - tileHeight - gap
        end
        local state = action.state or "expanded"
        local card = UI.Track(parent, UI.CreateCard(nil, parent, tileWidth, tileHeight, nil, state))
        card:SetPoint("TOPLEFT", parent, "TOPLEFT", x, rowY)
        toolClickable(card, action.routeId, action.params, action.label, action.detail)

        local icon = card:CreateTexture(nil, "ARTWORK")
        icon:SetPoint("LEFT", card, "LEFT", 12, 0)
        icon:SetSize(30, 30)
        icon:SetTexture(action.icon or "Interface\\Icons\\INV_Misc_Map_01")
        icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        local color = toolStateColor(state)
        icon:SetVertexColor(color.r, color.g, color.b, 0.95)

        local title = UI.CreateText(card, tostring(action.label or "Open"), "GameFontNormalSmall", tileWidth - 60, "LEFT")
        title:SetPoint("TOPLEFT", card, "TOPLEFT", 52, -10)
        title:SetTextColor(UI.Theme.gold.r, UI.Theme.gold.g, UI.Theme.gold.b, 1)

        local detail = UI.CreateText(card, toolTrim(action.detail, 52), "GameFontDisableSmall", tileWidth - 60, "LEFT")
        detail:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -5)
        detail:SetTextColor(UI.Theme.textMuted.r, UI.Theme.textMuted.g, UI.Theme.textMuted.b, 1)

        local info = UI.Track(card, UI.CreateInfoIcon(nil, card, action.label, action.detail))
        info:SetPoint("TOPRIGHT", card, "TOPRIGHT", -8, -8)
        x = x + tileWidth + gap
        bottomY = rowY - tileHeight
    end
    return bottomY - 16
end

local function addToolMetricRow(parent, y, metrics)
    local width = contentWidth(parent)
    local columns = math.max(1, #metrics)
    local gap = 10
    local metricWidth = math.floor((width - ((columns - 1) * gap)) / columns)
    for index, metric in ipairs(metrics or {}) do
        local x = (metricWidth + gap) * (index - 1)
        local card = UI.Track(parent, UI.CreateCard(nil, parent, metricWidth, 70, nil, metric.state))
        card:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
        toolClickable(card, metric.routeId, metric.params, metric.label, metric.detail)
        local value = UI.CreateText(card, tostring(metric.value or "0"), "GameFontNormalLarge", metricWidth - 28, "LEFT")
        value:SetPoint("TOPLEFT", card, "TOPLEFT", 12, -8)
        value:SetTextColor(UI.Theme.gold.r, UI.Theme.gold.g, UI.Theme.gold.b, 1)
        local label = UI.CreateText(card, tostring(metric.label or ""), "GameFontHighlightSmall", metricWidth - 28, "LEFT")
        label:SetPoint("TOPLEFT", value, "BOTTOMLEFT", 0, -4)
        label:SetTextColor(UI.Theme.text.r, UI.Theme.text.g, UI.Theme.text.b, 1)
        local detail = UI.CreateText(card, toolTrim(metric.detail, 40), "GameFontDisableSmall", metricWidth - 28, "LEFT")
        detail:SetPoint("BOTTOMLEFT", card, "BOTTOMLEFT", 12, 8)
        detail:SetTextColor(UI.Theme.textMuted.r, UI.Theme.textMuted.g, UI.Theme.textMuted.b, 1)
    end
    return y - 86
end

local TOOL_NAV_CATEGORIES = {
    { key = "raid", label = "Raid Night", state = "selected", detail = "Live operating pages: queue, health, timeline, pace, and pull flow." },
    { key = "boss", label = "Boss Prep", state = "danger", detail = "Boss assignments, phases, timers, mechanics, and readiness." },
    { key = "loot", label = "Loot", state = "selected", detail = "Loot council, atlas, wishlist, receipts, trade safety, and RNG." },
    { key = "roster", label = "Roster", state = "expanded", detail = "Players, attendance, tags, gear, reliability, and raid composition." },
    { key = "review", label = "Review", state = "expanded", detail = "Post-raid recap, decision history, notes, scorecards, and reports." },
    { key = "data", label = "Data", state = "danger", detail = "Data repair, QA, source audit, smoke tests, profiler, and storage." },
    { key = "setup", label = "Setup", state = "muted", detail = "Settings, sharing, imports, favorites, UX modes, and demos." },
    { key = "all", label = "All", state = "muted", detail = "Every advanced route." },
}

local TOOL_PREFIX_CATEGORIES = {
    Officer = "raid",
    Live = "raid",
    Raid = "raid",
    Pull = "boss",
    Boss = "boss",
    Assignments = "boss",
    Role = "boss",
    Mechanics = "boss",
    Timers = "boss",
    Buffs = "boss",
    Wipes = "review",
    Loot = "loot",
    Roster = "roster",
    Player = "roster",
    Gear = "roster",
    Strategy = "review",
    Report = "review",
    Notes = "review",
    Data = "data",
    QA = "data",
    Reliability = "data",
    Storage = "data",
    Recorder = "data",
    Share = "setup",
    UX = "setup",
    Setup = "setup",
}

local TOOL_CATEGORY_TOKENS = {
    loot = { "loot", "wishlist", "bis", "item", "gargul", "trade", "rng", "receipt", "upgrade" },
    roster = { "roster", "player", "attendance", "absence", "bench", "trust", "risk", "tag", "gear", "inspect", "split" },
    boss = { "boss", "encounter", "assignment", "phase", "mechanic", "timer", "pull", "readiness", "gate", "voice", "cooldown", "buff" },
    review = { "review", "recap", "history", "scorecard", "report", "decision", "timeline", "replay", "wipe", "improvement" },
    data = { "data", "qa", "smoke", "regression", "audit", "freshness", "source", "repair", "fix", "profiler", "watchdog", "storage" },
    setup = { "settings", "sync", "import", "export", "preset", "favorite", "navigation", "mode", "demo", "privacy", "share" },
    raid = { "raid", "command", "autopilot", "officer", "live", "pace", "health", "lockout", "night" },
}

local function normalizeNavigationSection(section)
    section = tostring(section or "raid")
    for _, category in ipairs(TOOL_NAV_CATEGORIES) do
        if category.key == section then
            return section
        end
    end
    return "raid"
end

local function rowText(row)
    return (tostring(row and row.label or "") .. " " .. tostring(row and row.detail or "") .. " " .. tostring(row and row.routeId or "") .. " " .. tostring(row and row.actionId or "")):lower()
end

local function navigationCategoryForRow(row)
    local label = tostring(row and row.label or "")
    local prefix = label:match("^%s*([^%-]+)%s+%-%s+")
    if prefix then
        prefix = prefix:gsub("^%s+", ""):gsub("%s+$", "")
        if TOOL_PREFIX_CATEGORIES[prefix] then
            return TOOL_PREFIX_CATEGORIES[prefix]
        end
    end
    local text = rowText(row)
    for _, key in ipairs({ "loot", "roster", "boss", "review", "data", "setup", "raid" }) do
        for _, token in ipairs(TOOL_CATEGORY_TOKENS[key]) do
            if text:find(token, 1, true) then
                return key
            end
        end
    end
    return "raid"
end

local function collectNavigationRows(addon, selectedSection, limit)
    selectedSection = normalizeNavigationSection(selectedSection)
    local rows = addon.GetNavigationHubRows and addon:GetNavigationHubRows(220) or {}
    local counts = { all = #rows, raid = 0, boss = 0, loot = 0, roster = 0, review = 0, data = 0, setup = 0 }
    local filtered = {}
    for _, row in ipairs(rows) do
        local category = navigationCategoryForRow(row)
        counts[category] = (counts[category] or 0) + 1
        if selectedSection == "all" or selectedSection == category then
            table.insert(filtered, row)
        end
    end
    limit = limit or 120
    while #filtered > limit do
        table.remove(filtered)
    end
    return filtered, counts, rows
end

local function addNavigationTabs(addon, parent, y, selectedSection, counts)
    local tabs = {}
    for _, category in ipairs(TOOL_NAV_CATEGORIES) do
        local count = counts and counts[category.key] or 0
        table.insert(tabs, {
            key = category.key,
            label = category.label .. " " .. tostring(count),
            tooltip = category.detail,
            routeId = "tools.navhub",
            params = { section = category.key },
            state = category.state,
            width = category.key == "all" and 78 or 118,
        })
    end
    return addon:AddRouteTabs(parent, y, tabs, "tools.navhub", selectedSection)
end

function Addon:ShowCommandPaletteInFrame(options)
    options = options or {}
    local params = options.routeParams or {}
    local query = params.query or ""
    local frame, parent, y = self:BeginMainTab("tools", "Command Palette", 1500, self:MainRouteOptions("tools.palette", options, { query = query }))
    local width = contentWidth(parent)

    local input = UI.Track(parent, CreateFrame("EditBox", nil, parent, "InputBoxTemplate"))
    input:SetSize(math.min(430, width - 160), 24)
    input:SetAutoFocus(false)
    input:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
    input:SetText(query)
    input:SetScript("OnEnterPressed", function(self)
        local value = self:GetText()
        self:ClearFocus()
        Addon:NavigateToRoute("tools.palette", { query = value }, { replace = true })
    end)
    input:SetScript("OnEscapePressed", function(self)
        self:ClearFocus()
    end)

    local search = UI.Track(parent, UI.CreateButton(nil, parent, "Search", 72, 24))
    search:SetPoint("LEFT", input, "RIGHT", 10, 0)
    UI.SetButtonAccent(search, "selected")
    search:SetScript("OnClick", function()
        Addon:NavigateToRoute("tools.palette", { query = input:GetText() }, { replace = true })
    end)

    local clear = UI.Track(parent, UI.CreateButton(nil, parent, "Clear", 66, 24))
    clear:SetPoint("LEFT", search, "RIGHT", 8, 0)
    clear:SetScript("OnClick", function()
        Addon:NavigateToRoute("tools.palette", { query = "" }, { replace = true })
    end)
    y = y - 44

    y = addLine(parent, query ~= "" and ("Showing matches for: " .. query) or "Click a command or type a boss, player, item, raid, or tool name.", y, "GameFontHighlightSmall", UI.Theme.textMuted)
    local rows = self.GetCommandPaletteRows and self:GetCommandPaletteRows(query, 60) or {}
    if #rows == 0 then
        y = addLine(parent, "No command palette matches.", y, "GameFontHighlightSmall", UI.Theme.textMuted)
    else
        for _, row in ipairs(rows) do
            y = addCardRow(parent, row, y, applyRouteOrAction, 60)
        end
    end
    frame.scrollChild:SetHeight(math.max(1500, math.abs(y) + 80))
end

function Addon:ShowRaidNightReviewInFrame(options)
    local frame, parent, y = self:BeginMainTab("review", "Raid Night Review", 1040, self:MainRouteOptions("tools.review", options))
    local x = 0

    x, y = addWrappedButton(parent, "Recorder", x, y, 104, function()
        Addon:NavigateToRoute("tools.recorder")
    end, "expanded")
    x, y = addWrappedButton(parent, "Pull Plan", x, y, 104, function()
        local encounter = resolveEncounter(Addon)
        Addon:NavigateToRoute("tools.pullplan", encounter and { encounterId = encounter.id } or nil)
    end, "selected")
    x, y = addWrappedButton(parent, "Pre-Pull", x, y, 104, function()
        local encounter = resolveEncounter(Addon)
        Addon:NavigateToRoute("tools.prepull", encounter and { encounterId = encounter.id } or nil)
    end, "expanded")
    x, y = addWrappedButton(parent, "Diagnostics", x, y, 112, function()
        Addon:NavigateToRoute("tools.diagnostics")
    end, "muted")
    x, y = addWrappedButton(parent, self:IsLiveRecorderEnabled() and "Recorder Off" or "Recorder On", x, y, 118, function()
        Addon:SetLiveRecorderEnabled(not Addon:IsLiveRecorderEnabled())
        Addon:NavigateToRoute("tools.review", nil, { replace = true })
    end, self:IsLiveRecorderEnabled() and "selected" or "muted")

    y = y - 42
    y = addLines(parent, self:GetRaidNightReviewLines(6), y)
    frame.scrollChild:SetHeight(math.max(1040, math.abs(y) + 80))
end

function Addon:ShowRecorderAnalysisInFrame(options)
    local frame, parent, y = self:BeginMainTab("recorder", "Live Recorder Analysis", 1040, self:MainRouteOptions("tools.recorder", options))
    local x = 0

    x, y = addWrappedButton(parent, self:IsLiveRecorderEnabled() and "Stop Recorder" or "Start Recorder", x, y, 128, function()
        Addon:SetLiveRecorderEnabled(not Addon:IsLiveRecorderEnabled())
        Addon:NavigateToRoute("tools.recorder", nil, { replace = true })
    end, self:IsLiveRecorderEnabled() and "selected" or "expanded")
    x, y = addWrappedButton(parent, "Clear Data", x, y, 104, function()
        Addon:ClearLiveRecorder()
        Addon:NavigateToRoute("tools.recorder", nil, { replace = true })
    end, "danger")
    x, y = addWrappedButton(parent, "Raid Review", x, y, 112, function()
        Addon:NavigateToRoute("tools.review")
    end, "expanded")
    x, y = addWrappedButton(parent, "Diagnostics", x, y, 112, function()
        Addon:NavigateToRoute("tools.diagnostics")
    end, "muted")

    y = y - 42
    y = addLines(parent, self:GetRecorderAnalysisLines(10), y)
    frame.scrollChild:SetHeight(math.max(1040, math.abs(y) + 80))
end

function Addon:ShowPullPlanInFrame(encounter, options)
    encounter = resolveEncounter(self, encounter)
    if encounter then
        self.selectedEncounterId = encounter.id
        self.selectedRaidId = encounter.raidId
    end

    local frame, parent, y = self:BeginMainTab("pullplan", "Pull Plan", 1180, self:MainRouteOptions("tools.pullplan", options, encounter and { encounterId = encounter.id } or nil))
    local x = 0

    x, y = addWrappedButton(parent, "Boss Guide", x, y, 110, function()
        local current = resolveEncounter(Addon, encounter)
        if current then
            Addon:NavigateToRoute("boss.guide", { encounterId = current.id, section = "overview" })
        else
            Addon:NavigateToRoute("raids.home")
        end
    end, encounter and "expanded" or "muted")
    x, y = addWrappedButton(parent, "Pre-Pull", x, y, 104, function()
        Addon:NavigateToRoute("tools.prepull", encounter and { encounterId = encounter.id } or nil)
    end, "selected")
    x, y = addWrappedButton(parent, "Assignments", x, y, 118, function()
        Addon:NavigateToRoute("tools.assignments", encounter and { encounterId = encounter.id } or nil)
    end, encounter and "expanded" or "muted")
    x, y = addWrappedButton(parent, "Strategy", x, y, 96, function()
        Addon:NavigateToRoute("tools.strategy", encounter and { encounterId = encounter.id } or nil)
    end, encounter and "expanded" or "muted")
    x, y = addWrappedButton(parent, "Transitions", x, y, 112, function()
        local current = resolveEncounter(Addon, encounter)
        Addon:ReplayEncounterTransitions(current)
    end, encounter and "selected" or "muted")

    y = y - 42
    y = addLines(parent, self:GetPullPlanLines(encounter, 8), y)
    frame.scrollChild:SetHeight(math.max(1180, math.abs(y) + 80))
end

function Addon:ShowRaidTimelineInFrame(encounter, options)
    encounter = resolveEncounter(self, encounter)
    if encounter then
        self.selectedEncounterId = encounter.id
        self.selectedRaidId = encounter.raidId
    end

    local frame, parent, y = self:BeginMainTab("timeline", "Raid Leader Timeline", 1180, self:MainRouteOptions("tools.timeline", options, encounter and { encounterId = encounter.id } or nil))
    local x = 0
    x, y = addWrappedButton(parent, "Pull Plan", x, y, 104, function()
        Addon:NavigateToRoute("tools.pullplan", encounter and { encounterId = encounter.id } or nil)
    end, "selected")
    x, y = addWrappedButton(parent, "Boss Guide", x, y, 110, function()
        if encounter then
            Addon:NavigateToRoute("boss.guide", { encounterId = encounter.id, section = "overview" })
        else
            Addon:NavigateToRoute("raids.home")
        end
    end, encounter and "expanded" or "muted")
    x, y = addWrappedButton(parent, "Assignments", x, y, 118, function()
        Addon:NavigateToRoute("tools.assignments", encounter and { encounterId = encounter.id } or nil)
    end, encounter and "expanded" or "muted")
    y = y - 42

    if not encounter then
        y = addLine(parent, "Select or target a supported boss first.", y, "GameFontHighlight", UI.Theme.textMuted)
        frame.scrollChild:SetHeight(math.max(900, math.abs(y) + 80))
        return
    end

    y = addLine(parent, "Boss: " .. tostring(encounter.name), y, "GameFontHighlight", UI.Theme.gold)
    y = y - 8
    y = addLine(parent, "Phase order:", y, "GameFontNormal", UI.Theme.gold)
    for _, line in ipairs(self:GetPhaseTimelineLines(encounter)) do
        y = addLine(parent, line, y, "GameFontHighlightSmall", UI.Theme.text)
    end
    y = y - 8

    local abilities = self.Utils.CopyTable(encounter.abilities or {})
    table.sort(abilities, function(left, right)
        return Addon:GetAlertPriority(left.priority) > Addon:GetAlertPriority(right.priority)
    end)
    y = addLine(parent, "High-impact moments:", y, "GameFontNormal", UI.Theme.gold)
    if #abilities == 0 then
        y = addLine(parent, "No mechanics registered.", y, "GameFontHighlightSmall", UI.Theme.textMuted)
    else
        for index, ability in ipairs(abilities) do
            if index > 12 then
                y = addLine(parent, "+" .. tostring(#abilities - 12) .. " more mechanic(s).", y, "GameFontDisableSmall", UI.Theme.textMuted)
                break
            end
            local timing = self.FormatSpellTiming and self:FormatSpellTiming(encounter, ability) or "timing unknown"
            local damage = self.GetSpellDamageText and self:GetSpellDamageText(ability) or ""
            local detail = tostring(ability.name) .. " - " .. timing
            if damage and damage ~= "" then
                detail = detail .. " / " .. damage
            end
            y = addLine(parent, detail, y, "GameFontHighlightSmall", UI.Theme.text)
        end
    end

    frame.scrollChild:SetHeight(math.max(1180, math.abs(y) + 80))
end

function Addon:ShowPullReplayInFrame(encounter, options)
    encounter = resolveEncounter(self, encounter)
    if encounter then
        self.selectedEncounterId = encounter.id
        self.selectedRaidId = encounter.raidId
    end

    local frame, parent, y = self:BeginMainTab("pullreplay", "Pull Replay", 1500, self:MainRouteOptions("tools.pullreplay", options, encounter and { encounterId = encounter.id } or nil))
    local x = 0
    x, y = addWrappedButton(parent, "Recorder", x, y, 96, function()
        Addon:NavigateToRoute("tools.recorder")
    end, "expanded")
    x, y = addWrappedButton(parent, "Raid Review", x, y, 108, function()
        Addon:NavigateToRoute("tools.review")
    end, "selected")
    x, y = addWrappedButton(parent, "Boss Guide", x, y, 106, function()
        if encounter then
            Addon:NavigateToRoute("boss.guide", { encounterId = encounter.id, section = "overview" })
        else
            Addon:NavigateToRoute("raids.home")
        end
    end, encounter and "expanded" or "muted")
    x, y = addWrappedButton(parent, "Timeline", x, y, 94, function()
        Addon:NavigateToRoute("tools.timeline", encounter and { encounterId = encounter.id } or nil)
    end, encounter and "selected" or "muted")
    y = y - 42

    if encounter then
        y = addLine(parent, "Boss: " .. encounter.name, y, "GameFontHighlight", UI.Theme.gold)
    else
        y = addLine(parent, "No boss selected. The list falls back to latest tracked pulls.", y, "GameFontHighlightSmall", UI.Theme.textMuted)
    end
    y = y - 8

    for _, row in ipairs(self.GetPullReplayRows and self:GetPullReplayRows(encounter, 90) or {}) do
        y = addCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, row.kind == "pull" and 64 or 58)
    end
    frame.scrollChild:SetHeight(math.max(1500, math.abs(y) + 80))
end

function Addon:ShowAssignmentSuggestionsInFrame(encounter, options)
    encounter = resolveEncounter(self, encounter)
    if encounter then
        self.selectedEncounterId = encounter.id
        self.selectedRaidId = encounter.raidId
    end

    local frame, parent, y = self:BeginMainTab("assignsuggest", "Assignment Suggestions", 1500, self:MainRouteOptions("tools.assignsuggest", options, encounter and { encounterId = encounter.id } or nil))
    local x = 0
    x, y = addWrappedButton(parent, "Assignment Board", x, y, 134, function()
        Addon:NavigateToRoute("tools.assignments", encounter and { encounterId = encounter.id } or nil)
    end, encounter and "expanded" or "muted")
    x, y = addWrappedButton(parent, "Pre-Pull", x, y, 96, function()
        Addon:NavigateToRoute("tools.prepull", encounter and { encounterId = encounter.id } or nil)
    end, "selected")
    x, y = addWrappedButton(parent, "Boss Guide", x, y, 106, function()
        if encounter then
            Addon:NavigateToRoute("boss.guide", { encounterId = encounter.id, section = "assignments" })
        else
            Addon:NavigateToRoute("raids.home")
        end
    end, encounter and "expanded" or "muted")
    y = y - 42

    if encounter then
        for _, line in ipairs(self:GetAssignmentCoverageLines(encounter, 6)) do
            y = addLine(parent, line, y, "GameFontHighlightSmall", line:find("^MISS ") and UI.Theme.ember or UI.Theme.text)
        end
        y = y - 8
    end

    local rows = self.GetAssignmentSuggestionRows and self:GetAssignmentSuggestionRows(encounter, 60) or {}
    for _, row in ipairs(rows) do
        y = addCardRow(parent, row, y, applyRouteOrAction, 64)
    end
    frame.scrollChild:SetHeight(math.max(1500, math.abs(y) + 80))
end

function Addon:ShowRaidCompAnalyzerInFrame(encounter, options)
    encounter = resolveEncounter(self, encounter)
    if encounter then
        self.selectedEncounterId = encounter.id
        self.selectedRaidId = encounter.raidId
    end

    local frame, parent, y = self:BeginMainTab("comp", "Raid Comp Analyzer", 1500, self:MainRouteOptions("tools.comp", options, encounter and { encounterId = encounter.id } or nil))
    local x = 0
    x, y = addWrappedButton(parent, "Scan Roster", x, y, 112, function()
        if Addon.RecordRaidMemoryRoster then
            Addon:RecordRaidMemoryRoster("comp analyzer")
        end
        Addon:NavigateToRoute("tools.comp", encounter and { encounterId = encounter.id } or nil, { replace = true })
    end, "expanded")
    x, y = addWrappedButton(parent, "Autofill", x, y, 90, function()
        Addon:NavigateToRoute("tools.autofill", encounter and { encounterId = encounter.id } or nil)
    end, encounter and "selected" or "muted")
    x, y = addWrappedButton(parent, "Raid Plan", x, y, 96, function()
        local raidId = encounter and encounter.raidId or (Addon.GetCurrentRaidId and Addon:GetCurrentRaidId() or nil)
        Addon:NavigateToRoute("tools.raidplan", raidId and { raidId = raidId } or nil)
    end, "selected")
    x, y = addWrappedButton(parent, "Boss Guide", x, y, 106, function()
        if encounter then
            Addon:NavigateToRoute("boss.guide", { encounterId = encounter.id, section = "overview" })
        else
            Addon:NavigateToRoute("raids.home")
        end
    end, encounter and "expanded" or "muted")
    y = y - 42

    if encounter then
        y = addLine(parent, "Boss: " .. encounter.name, y, "GameFontHighlight", UI.Theme.gold)
    else
        y = addLine(parent, "No boss selected. Roster utility checks still run against your current group.", y, "GameFontHighlightSmall", UI.Theme.textMuted)
    end
    y = y - 8

    local rows = self.GetRaidCompRows and self:GetRaidCompRows(encounter) or {}
    for _, row in ipairs(rows) do
        y = addCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, 62)
    end
    frame.scrollChild:SetHeight(math.max(1500, math.abs(y) + 80))
end

function Addon:ShowAssignmentAutofillInFrame(encounter, options)
    encounter = resolveEncounter(self, encounter)
    if encounter then
        self.selectedEncounterId = encounter.id
        self.selectedRaidId = encounter.raidId
    end

    local frame, parent, y = self:BeginMainTab("autofill", "Assignment Autofill", 1700, self:MainRouteOptions("tools.autofill", options, encounter and { encounterId = encounter.id } or nil))
    local x = 0
    x, y = addWrappedButton(parent, "Apply Draft", x, y, 110, function()
        local ok, message = Addon:ApplyAssignmentAutofill(encounter)
        Addon:Print(message)
        if ok then
            Addon:NavigateToRoute("tools.assignments", encounter and { encounterId = encounter.id } or nil)
        end
    end, encounter and "selected" or "muted")
    x, y = addWrappedButton(parent, "Board", x, y, 78, function()
        Addon:NavigateToRoute("tools.assignments", encounter and { encounterId = encounter.id } or nil)
    end, "expanded")
    x, y = addWrappedButton(parent, "Comp", x, y, 76, function()
        Addon:NavigateToRoute("tools.comp", encounter and { encounterId = encounter.id } or nil)
    end, "selected")
    x, y = addWrappedButton(parent, "Boss Guide", x, y, 106, function()
        if encounter then
            Addon:NavigateToRoute("boss.guide", { encounterId = encounter.id, section = "assignments" })
        else
            Addon:NavigateToRoute("raids.home")
        end
    end, encounter and "expanded" or "muted")
    y = y - 42

    if not encounter then
        y = addLine(parent, "Select or target a supported boss first.", y, "GameFontHighlight", UI.Theme.textMuted)
        frame.scrollChild:SetHeight(math.max(900, math.abs(y) + 80))
        return
    end

    for _, line in ipairs(self:GetAssignmentCoverageLines(encounter, 7)) do
        y = addLine(parent, line, y, "GameFontHighlightSmall", line:find("^MISS ") and UI.Theme.ember or UI.Theme.text)
    end
    y = y - 8

    local rows = self.GetAssignmentAutofillRows and self:GetAssignmentAutofillRows(encounter) or {}
    if #rows == 0 then
        y = addLine(parent, "No assignment draft rows were generated.", y, "GameFontHighlightSmall", UI.Theme.textMuted)
    else
        for _, row in ipairs(rows) do
            local label = tostring(row.playerName ~= "" and row.playerName or "Unassigned") .. " -> " .. tostring(row.encounterRole or "Special")
            local detail = tostring(row.position or "Mechanic") .. " / " .. tostring(row.customText or "") .. " / " .. tostring(row.reason or "")
            y = addCardRow(parent, {
                label = label,
                detail = detail,
                state = row.state,
            }, y, nil, 70)
        end
    end
    frame.scrollChild:SetHeight(math.max(1700, math.abs(y) + 80))
end

function Addon:ShowRaidNightPlanInFrame(options)
    options = options or {}
    local params = options.routeParams or {}
    local selectedRaidId = params.raidId or (self.profile and self.profile.raidNightPlan and self.profile.raidNightPlan.raidId) or (self.GetCurrentRaidId and self:GetCurrentRaidId() or nil)
    if selectedRaidId and selectedRaidId ~= "" and self.raids and self.raids[selectedRaidId] and (not self.profile or not self.profile.raidNightPlan or self.profile.raidNightPlan.raidId ~= selectedRaidId) then
        self:SetRaidNightPlan(selectedRaidId)
    end
    local frame, parent, y = self:BeginMainTab("raidplan", "Raid Night Plan", 1500, self:MainRouteOptions("tools.raidplan", options, selectedRaidId and { raidId = selectedRaidId } or nil))
    local width = contentWidth(parent)

    local x = 0
    for _, raidId in ipairs(self.raidOrder or {}) do
        local raid = self.raids and self.raids[raidId]
        local label = raid and (raid.shortName or raid.name) or raidId
        x, y = addWrappedButton(parent, label, x, y, 112, function()
            local ok, message = Addon:SetRaidNightPlan(raidId)
            Addon:Print(message)
            Addon:NavigateToRoute("tools.raidplan", { raidId = raidId }, { replace = true })
        end, raidId == selectedRaidId and "selected" or "expanded")
    end
    y = y - 42

    local plan = self.profile and self.profile.raidNightPlan or {}
    y = addLine(parent, "Officer Note", y, "GameFontNormal", UI.Theme.gold)
    local note = UI.Track(parent, CreateFrame("EditBox", nil, parent, "InputBoxTemplate"))
    note:SetSize(math.min(560, width - 110), 24)
    note:SetAutoFocus(false)
    note:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
    note:SetText(tostring(plan.note or ""))
    note:SetScript("OnEscapePressed", function(self)
        self:ClearFocus()
    end)
    note:SetScript("OnEnterPressed", function(self)
        self:ClearFocus()
        local ok, message = Addon:SetRaidNightPlan(selectedRaidId, self:GetText())
        Addon:Print(message)
        if ok then
            Addon:NavigateToRoute("tools.raidplan", selectedRaidId and { raidId = selectedRaidId } or nil, { replace = true })
        end
    end)
    local save = UI.Track(parent, UI.CreateButton(nil, parent, "Save", 72, 24))
    save:SetPoint("LEFT", note, "RIGHT", 10, 0)
    UI.SetButtonAccent(save, "selected")
    save:SetScript("OnClick", function()
        local ok, message = Addon:SetRaidNightPlan(selectedRaidId, note:GetText())
        Addon:Print(message)
        if ok then
            Addon:NavigateToRoute("tools.raidplan", selectedRaidId and { raidId = selectedRaidId } or nil, { replace = true })
        end
    end)
    y = y - 44

    x = 0
    x, y = addWrappedButton(parent, "Live Raid", x, y, 96, function()
        Addon:NavigateToRoute("live.dashboard")
    end, "expanded")
    x, y = addWrappedButton(parent, "Comp", x, y, 76, function()
        Addon:NavigateToRoute("tools.comp")
    end, "selected")
    x, y = addWrappedButton(parent, "Clear", x, y, 76, function()
        local _, message = Addon:ClearRaidNightPlan()
        Addon:Print(message)
        Addon:NavigateToRoute("tools.raidplan", nil, { replace = true })
    end, "danger")
    y = y - 42

    for _, row in ipairs(self.GetRaidNightPlanRows and self:GetRaidNightPlanRows() or {}) do
        y = addCardRow(parent, row, y, applyRouteOrAction, 64)
    end
    frame.scrollChild:SetHeight(math.max(1500, math.abs(y) + 80))
end

function Addon:ShowMistakeHeatmapInFrame(options)
    local frame, parent, y = self:BeginMainTab("heatmap", "Mistake Heatmap", 1600, self:MainRouteOptions("tools.heatmap", options))
    local x = 0
    x, y = addWrappedButton(parent, "Pull Replay", x, y, 104, function()
        Addon:NavigateToRoute("tools.pullreplay")
    end, "danger")
    x, y = addWrappedButton(parent, "Post-Raid", x, y, 104, function()
        Addon:NavigateToRoute("tools.postraid")
    end, "selected")
    x, y = addWrappedButton(parent, "Recorder", x, y, 92, function()
        Addon:NavigateToRoute("tools.recorder")
    end, "expanded")
    y = y - 42

    y = addLine(parent, "Repeated signals are weighted higher when they caused deaths. Click a player row to open their profile.", y, "GameFontHighlightSmall", UI.Theme.textMuted)
    y = y - 8
    for _, row in ipairs(self.GetMistakeHeatmapRows and self:GetMistakeHeatmapRows(60) or {}) do
        local click = row.playerName and function(data)
            Addon:NavigateToRoute("memory.player", { playerName = data.playerName })
        end or (row.routeId and applyRouteOrAction or nil)
        y = addCardRow(parent, row, y, click, 64)
    end
    frame.scrollChild:SetHeight(math.max(1600, math.abs(y) + 80))
end

function Addon:ShowLootPriorityHelperInFrame(options)
    options = options or {}
    local params = options.routeParams or {}
    local itemValue = params.itemValue or params.itemId or ""
    local frame, parent, y = self:BeginMainTab("lootpriority", "Loot Priority Helper", 1700, self:MainRouteOptions("tools.lootpriority", options, itemValue ~= "" and { itemValue = itemValue } or nil))
    local width = contentWidth(parent)

    y = addLine(parent, "Item Link Or ID", y, "GameFontNormal", UI.Theme.gold)
    local input = UI.Track(parent, CreateFrame("EditBox", nil, parent, "InputBoxTemplate"))
    input:SetSize(math.min(500, width - 120), 24)
    input:SetAutoFocus(false)
    input:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
    input:SetText(tostring(itemValue or ""))
    input:SetScript("OnEscapePressed", function(self)
        self:ClearFocus()
    end)
    input:SetScript("OnEnterPressed", function(self)
        self:ClearFocus()
        Addon:NavigateToRoute("tools.lootpriority", { itemValue = self:GetText() }, { replace = true })
    end)
    local search = UI.Track(parent, UI.CreateButton(nil, parent, "Open", 76, 24))
    search:SetPoint("LEFT", input, "RIGHT", 10, 0)
    UI.SetButtonAccent(search, "selected")
    search:SetScript("OnClick", function()
        Addon:NavigateToRoute("tools.lootpriority", { itemValue = input:GetText() }, { replace = true })
    end)
    y = y - 44

    local x = 0
    x, y = addWrappedButton(parent, "Loot Board", x, y, 102, function()
        Addon:NavigateToRoute("memory.council")
    end, "expanded")
    x, y = addWrappedButton(parent, "Wishlist", x, y, 92, function()
        Addon:NavigateToRoute("memory.wishlist")
    end, "selected")
    x, y = addWrappedButton(parent, "Who Needs", x, y, 102, function()
        Addon:NavigateToRoute("tools.whoneeds", { itemValue = input:GetText(), itemId = params.itemId })
    end, "selected")
    x, y = addWrappedButton(parent, "Confidence", x, y, 104, function()
        Addon:NavigateToRoute("tools.confidence", { kind = "item", key = input:GetText(), itemValue = input:GetText(), itemId = params.itemId })
    end, "expanded")
    x, y = addWrappedButton(parent, "Recorded Raids", x, y, 124, function()
        Addon:NavigateToRoute("memory.sessions")
    end, "muted")
    y = y - 42

    local rows = self.GetLootPriorityRows and self:GetLootPriorityRows(itemValue) or {}
    for _, row in ipairs(rows) do
        y = addCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, 64)
    end
    frame.scrollChild:SetHeight(math.max(1700, math.abs(y) + 80))
end

function Addon:ShowMechanicPracticeInFrame(encounter, options)
    encounter = resolveEncounter(self, encounter)
    if encounter then
        self.selectedEncounterId = encounter.id
        self.selectedRaidId = encounter.raidId
    end

    local frame, parent, y = self:BeginMainTab("practice", "Mechanic Practice", 1600, self:MainRouteOptions("tools.practice", options, encounter and { encounterId = encounter.id } or nil))
    local x = 0
    x, y = addWrappedButton(parent, "Boss Guide", x, y, 106, function()
        if encounter then
            Addon:NavigateToRoute("boss.guide", { encounterId = encounter.id, section = "mechanics" })
        else
            Addon:NavigateToRoute("raids.home")
        end
    end, encounter and "expanded" or "muted")
    x, y = addWrappedButton(parent, "Timeline", x, y, 90, function()
        Addon:NavigateToRoute("tools.timeline", encounter and { encounterId = encounter.id } or nil)
    end, encounter and "selected" or "muted")
    x, y = addWrappedButton(parent, "Pull Plan", x, y, 98, function()
        Addon:NavigateToRoute("tools.pullplan", encounter and { encounterId = encounter.id } or nil)
    end, encounter and "expanded" or "muted")
    y = y - 42

    if encounter then
        y = addLine(parent, "Click a drill to replay the matching coach alert or boss phase walkthrough.", y, "GameFontHighlightSmall", UI.Theme.textMuted)
    else
        y = addLine(parent, "Select or target a supported boss first.", y, "GameFontHighlightSmall", UI.Theme.textMuted)
    end
    y = y - 8

    for _, row in ipairs(self.GetPracticeTrainerRows and self:GetPracticeTrainerRows(encounter) or {}) do
        y = addCardRow(parent, row, y, function(data)
            local ok, message = Addon:StartPracticeTrainer(data.trainerId, data.encounterId or encounter, data.abilityId)
            Addon:Print(message)
        end, 64)
    end
    frame.scrollChild:SetHeight(math.max(1600, math.abs(y) + 80))
end

function Addon:ShowPostRaidCoachInFrame(options)
    options = options or {}
    local params = options.routeParams or {}
    local frame, parent, y = self:BeginMainTab("postraid", "Post-Raid Coach", 1700, self:MainRouteOptions("tools.postraid", options, params.sessionId and { sessionId = params.sessionId } or nil))
    local x = 0
    x, y = addWrappedButton(parent, "Recorded Raids", x, y, 124, function()
        Addon:NavigateToRoute("memory.sessions")
    end, "expanded")
    x, y = addWrappedButton(parent, "Reports", x, y, 88, function()
        Addon:NavigateToRoute("memory.export", params.sessionId and { sessionId = params.sessionId } or nil)
    end, "selected")
    x, y = addWrappedButton(parent, "Heatmap", x, y, 92, function()
        Addon:NavigateToRoute("tools.heatmap")
    end, "danger")
    y = y - 42

    for _, row in ipairs(self.GetPostRaidCoachRows and self:GetPostRaidCoachRows(params.sessionId) or {}) do
        y = addCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, 66)
    end
    frame.scrollChild:SetHeight(math.max(1700, math.abs(y) + 80))
end

function Addon:ShowBossDataEditorInFrame(encounter, options)
    options = options or {}
    local params = options.routeParams or {}
    encounter = resolveEncounter(self, encounter)
    if encounter then
        self.selectedEncounterId = encounter.id
        self.selectedRaidId = encounter.raidId
    end

    local frame, parent, y = self:BeginMainTab("dataeditor", "Boss Data Editor", 1900, self:MainRouteOptions("tools.dataeditor", options, encounter and { encounterId = encounter.id, abilityId = params.abilityId, field = params.field } or nil))
    local width = contentWidth(parent)
    local x = 0
    x, y = addWrappedButton(parent, "Data Quality", x, y, 108, function()
        Addon:NavigateToRoute("tools.quality")
    end, "selected")
    x, y = addWrappedButton(parent, "Validation", x, y, 98, function()
        Addon:NavigateToRoute("tools.validationmode", encounter and { encounterId = encounter.id } or nil)
    end, "expanded")
    x, y = addWrappedButton(parent, "Boss Guide", x, y, 106, function()
        if encounter then
            Addon:NavigateToRoute("boss.guide", { encounterId = encounter.id, section = "overview" })
        else
            Addon:NavigateToRoute("raids.home")
        end
    end, encounter and "expanded" or "muted")
    y = y - 42

    if not encounter then
        y = addLine(parent, "Select or target a supported boss first.", y, "GameFontHighlight", UI.Theme.textMuted)
        frame.scrollChild:SetHeight(math.max(900, math.abs(y) + 80))
        return
    end

    y = addLine(parent, encounter.name .. " local corrections", y, "GameFontHighlight", UI.Theme.gold)
    y = addLine(parent, "Use this to capture live-test corrections without editing encounter files during raid.", y, "GameFontHighlightSmall", UI.Theme.textMuted)
    y = y - 8

    local fieldWidth = math.floor((width - 20) / 3)
    local abilityBox = UI.Track(parent, CreateFrame("EditBox", nil, parent, "InputBoxTemplate"))
    abilityBox:SetSize(fieldWidth, 24)
    abilityBox:SetAutoFocus(false)
    abilityBox:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
    abilityBox:SetText(tostring(params.abilityId or "encounter"))

    local fieldBox = UI.Track(parent, CreateFrame("EditBox", nil, parent, "InputBoxTemplate"))
    fieldBox:SetSize(fieldWidth, 24)
    fieldBox:SetAutoFocus(false)
    fieldBox:SetPoint("TOPLEFT", parent, "TOPLEFT", fieldWidth + 10, y)
    fieldBox:SetText(tostring(params.field or "note"))

    local valueBox = UI.Track(parent, CreateFrame("EditBox", nil, parent, "InputBoxTemplate"))
    valueBox:SetSize(fieldWidth, 24)
    valueBox:SetAutoFocus(false)
    valueBox:SetPoint("TOPLEFT", parent, "TOPLEFT", (fieldWidth + 10) * 2, y)
    valueBox:SetText(tostring(params.value or ""))
    for _, box in ipairs({ abilityBox, fieldBox, valueBox }) do
        box:SetScript("OnEscapePressed", function(self)
            self:ClearFocus()
        end)
    end
    y = y - 34

    x = 0
    x, y = addWrappedButton(parent, "Save Edit", x, y, 100, function()
        local ok, message = Addon:SetBossDataEdit(encounter.id, abilityBox:GetText(), fieldBox:GetText(), valueBox:GetText())
        Addon:Print(message)
        if ok then
            Addon:NavigateToRoute("tools.dataeditor", { encounterId = encounter.id, abilityId = abilityBox:GetText(), field = fieldBox:GetText() }, { replace = true })
        end
    end, "selected")
    x, y = addWrappedButton(parent, "Print Export", x, y, 112, function()
        Addon:Print(Addon:ExportBossDataEdits(encounter))
    end, "expanded")
    y = y - 42

    y = addLine(parent, "Current Local Edits", y, "GameFontNormal", UI.Theme.gold)
    local editRows = self.GetBossDataEditorRows and self:GetBossDataEditorRows(encounter) or {}
    if #editRows == 0 then
        y = addLine(parent, "No local edits saved for this boss.", y, "GameFontHighlightSmall", UI.Theme.textMuted)
    else
        for _, row in ipairs(editRows) do
            y = addCardRow(parent, row, y, nil, 58)
        end
    end
    y = y - 8

    y = addLine(parent, "Mechanics", y, "GameFontNormal", UI.Theme.gold)
    for _, ability in ipairs(encounter.abilities or {}) do
        local timing = self.FormatSpellTiming and self:FormatSpellTiming(encounter, ability) or "timing unknown"
        local damage = self.GetSpellDamageText and self:GetSpellDamageText(ability) or ""
        local detail = tostring(ability.id or "ability") .. " / " .. timing
        if damage and damage ~= "" then
            detail = detail .. " / " .. damage
        end
        y = addCardRow(parent, {
            label = ability.name,
            detail = detail,
            state = UI.GetPriorityState and select(1, UI.GetPriorityState(ability.priority)) or nil,
            routeId = "tools.dataeditor",
            params = { encounterId = encounter.id, abilityId = ability.id, field = "note" },
        }, y, applyRouteOrAction, 58)
    end
    frame.scrollChild:SetHeight(math.max(1900, math.abs(y) + 80))
end

function Addon:ShowRaidReadinessInFrame(encounter, options)
    encounter = resolveEncounter(self, encounter)
    if encounter then
        self.selectedEncounterId = encounter.id
        self.selectedRaidId = encounter.raidId
    end

    local frame, parent, y = self:BeginMainTab("readiness", "Raid Readiness", 1500, self:MainRouteOptions("tools.readiness", options, encounter and { encounterId = encounter.id } or nil))
    local width = contentWidth(parent)
    local x = 0
    x, y = addWrappedButton(parent, "Commander", x, y, 110, function()
        Addon:NavigateToRoute("tools.commander", encounter and { encounterId = encounter.id } or nil)
    end, "danger")
    x, y = addWrappedButton(parent, "Announce", x, y, 98, function()
        Addon:NavigateToRoute("tools.announcer", encounter and { encounterId = encounter.id } or nil)
    end, "selected")
    x, y = addWrappedButton(parent, "Pre-Pull", x, y, 96, function()
        Addon:NavigateToRoute("tools.prepull", encounter and { encounterId = encounter.id } or nil)
    end, "expanded")
    x, y = addWrappedButton(parent, "Comp", x, y, 76, function()
        Addon:NavigateToRoute("tools.comp", encounter and { encounterId = encounter.id } or nil)
    end, "selected")
    y = y - 42

    local rows = self.GetRaidReadinessRows and self:GetRaidReadinessRows(encounter) or {}
    local first = rows[1]
    if first and first.score then
        local card = UI.Track(parent, UI.CreateCard(nil, parent, width, 94, nil, first.state))
        card:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
        local title = UI.CreateText(card, tostring(first.label), "GameFontNormalLarge", width - 28, "LEFT")
        title:SetPoint("TOPLEFT", card, "TOPLEFT", 14, -12)
        title:SetTextColor(UI.Theme.gold.r, UI.Theme.gold.g, UI.Theme.gold.b, 1)
        local detail = UI.CreateText(card, tostring(first.detail), "GameFontHighlightSmall", width - 28, "LEFT")
        detail:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -8)
        local bar = UI.CreateProgressBar(nil, card, width - 28, 10)
        bar:SetPoint("BOTTOMLEFT", card, "BOTTOMLEFT", 14, 12)
        bar:SetProgress((first.score or 0) / 100, first.state == "danger" and UI.Theme.ember or (first.state == "selected" and UI.Theme.gold or UI.Theme.fel))
        y = y - 108
    end
    for index, row in ipairs(rows) do
        if index > 1 then
            y = addCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, 64)
        end
    end
    frame.scrollChild:SetHeight(math.max(1500, math.abs(y) + 80))
end

function Addon:ShowBetweenPullCommanderInFrame(encounter, options)
    encounter = resolveEncounter(self, encounter)
    if encounter then
        self.selectedEncounterId = encounter.id
        self.selectedRaidId = encounter.raidId
    end

    local frame, parent, y = self:BeginMainTab("commander", "Between-Pull Commander", 1600, self:MainRouteOptions("tools.commander", options, encounter and { encounterId = encounter.id } or nil))
    local x = 0
    x, y = addWrappedButton(parent, "Announce Fix", x, y, 118, function()
        Addon:NavigateToRoute("tools.announcer", encounter and { encounterId = encounter.id, kind = "next" } or nil)
    end, "danger")
    x, y = addWrappedButton(parent, "Readiness", x, y, 104, function()
        Addon:NavigateToRoute("tools.readiness", encounter and { encounterId = encounter.id } or nil)
    end, "selected")
    x, y = addWrappedButton(parent, "Pull Replay", x, y, 110, function()
        Addon:NavigateToRoute("tools.pullreplay", encounter and { encounterId = encounter.id } or nil)
    end, "expanded")
    x, y = addWrappedButton(parent, "Heatmap", x, y, 88, function()
        Addon:NavigateToRoute("tools.heatmap")
    end, "danger")
    y = y - 42

    for _, row in ipairs(self.GetBetweenPullCommanderRows and self:GetBetweenPullCommanderRows(encounter) or {}) do
        y = addCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, 66)
    end
    frame.scrollChild:SetHeight(math.max(1600, math.abs(y) + 80))
end

function Addon:ShowOfficerAnnounceInFrame(encounter, options)
    options = options or {}
    local params = options.routeParams or {}
    encounter = resolveEncounter(self, encounter)
    if encounter then
        self.selectedEncounterId = encounter.id
        self.selectedRaidId = encounter.raidId
    end

    local frame, parent, y = self:BeginMainTab("announcer", "Officer Announce", 1700, self:MainRouteOptions("tools.announcer", options, encounter and { encounterId = encounter.id, kind = params.kind } or nil))
    local x = 0
    x, y = addWrappedButton(parent, "Readiness", x, y, 104, function()
        Addon:NavigateToRoute("tools.readiness", encounter and { encounterId = encounter.id } or nil)
    end, "selected")
    x, y = addWrappedButton(parent, "Commander", x, y, 110, function()
        Addon:NavigateToRoute("tools.commander", encounter and { encounterId = encounter.id } or nil)
    end, "danger")
    x, y = addWrappedButton(parent, "Sync Pack", x, y, 98, function()
        Addon:NavigateToRoute("tools.syncpack", encounter and { raidId = encounter.raidId } or nil)
    end, "expanded")
    y = y - 42

    for _, row in ipairs(self.GetOfficerAnnouncementRows and self:GetOfficerAnnouncementRows(encounter) or {}) do
        local width = contentWidth(parent)
        local card = UI.Track(parent, UI.CreateCard(nil, parent, width, 92, nil, row.state))
        card:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
        local title = UI.CreateText(card, tostring(row.label), "GameFontNormal", width - 130, "LEFT")
        title:SetPoint("TOPLEFT", card, "TOPLEFT", 14, -10)
        title:SetTextColor(UI.Theme.gold.r, UI.Theme.gold.g, UI.Theme.gold.b, 1)
        local send = UI.CreateButton(nil, card, "Send", 72, 22)
        send:SetPoint("TOPRIGHT", card, "TOPRIGHT", -12, -10)
        UI.SetButtonAccent(send, row.state)
        send:SetScript("OnClick", function()
            local _, message = Addon:SendOfficerAnnouncement(row.kind, encounter)
            Addon:Print(message)
        end)
        local print = UI.CreateButton(nil, card, "Print", 72, 22)
        print:SetPoint("RIGHT", send, "LEFT", -8, 0)
        UI.SetButtonAccent(print, "muted")
        print:SetScript("OnClick", function()
            for _, line in ipairs(row.lines or {}) do
                Addon:Print(line)
            end
        end)
        local detail = UI.CreateText(card, tostring(row.detail or ""), "GameFontHighlightSmall", width - 28, "LEFT")
        detail:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -8)
        detail:SetTextColor(UI.Theme.textMuted.r, UI.Theme.textMuted.g, UI.Theme.textMuted.b, 1)
        y = y - 104
    end
    frame.scrollChild:SetHeight(math.max(1700, math.abs(y) + 80))
end

function Addon:ShowDataQualityWorkbenchInFrame(encounter, options)
    encounter = resolveEncounter(self, encounter)
    if encounter then
        self.selectedEncounterId = encounter.id
        self.selectedRaidId = encounter.raidId
    end
    local frame, parent, y = self:BeginMainTab("workbench", "Data Quality Workbench", 2200, self:MainRouteOptions("tools.workbench", options, encounter and { encounterId = encounter.id } or nil))
    local x = 0
    x, y = addWrappedButton(parent, "Validation", x, y, 98, function()
        Addon:NavigateToRoute("tools.validationmode", encounter and { encounterId = encounter.id } or nil)
    end, "expanded")
    x, y = addWrappedButton(parent, "Data Editor", x, y, 108, function()
        Addon:NavigateToRoute("tools.dataeditor", encounter and { encounterId = encounter.id } or nil)
    end, "selected")
    x, y = addWrappedButton(parent, "Recorder", x, y, 92, function()
        Addon:NavigateToRoute("tools.recorder")
    end, "muted")
    y = y - 42

    for _, row in ipairs(self.GetDataQualityWorkbenchRows and self:GetDataQualityWorkbenchRows(80) or {}) do
        y = addCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, 70)
    end
    frame.scrollChild:SetHeight(math.max(2200, math.abs(y) + 80))
end

function Addon:ShowPlayerRiskInFrame(options)
    local frame, parent, y = self:BeginMainTab("risk", "Player Risk", 1500, self:MainRouteOptions("tools.risk", options))
    local x = 0
    x, y = addWrappedButton(parent, "Scan Now", x, y, 96, function()
        if Addon.RecordRaidMemoryRoster then
            Addon:RecordRaidMemoryRoster("risk scan")
        end
        if Addon.RefreshPlayerRiskOverlay then
            Addon:RefreshPlayerRiskOverlay()
        end
        Addon:NavigateToRoute("tools.risk", nil, { replace = true })
    end, "expanded")
    x, y = addWrappedButton(parent, "Toggle Overlay", x, y, 126, function()
        if Addon.TogglePlayerRiskOverlay then
            Addon:TogglePlayerRiskOverlay()
        end
        Addon:NavigateToRoute("tools.risk", nil, { replace = true })
    end, self:GetSetting("showPlayerRiskOverlay") ~= false and "selected" or "muted")
    x, y = addWrappedButton(parent, "Warnings", x, y, 94, function()
        Addon:NavigateToRoute("memory.warnings")
    end, "danger")
    y = y - 42

    for _, row in ipairs(self.GetPlayerRiskRows and self:GetPlayerRiskRows(60) or {}) do
        y = addCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, 64)
    end
    frame.scrollChild:SetHeight(math.max(1500, math.abs(y) + 80))
end

function Addon:ShowBossMasteryInFrame(encounter, options)
    encounter = resolveEncounter(self, encounter)
    if encounter then
        self.selectedEncounterId = encounter.id
        self.selectedRaidId = encounter.raidId
    end
    local frame, parent, y = self:BeginMainTab("mastery", "Boss Mastery", 1600, self:MainRouteOptions("tools.mastery", options, encounter and { encounterId = encounter.id } or nil))
    local x = 0
    x, y = addWrappedButton(parent, "Practice", x, y, 92, function()
        Addon:NavigateToRoute("tools.practice", encounter and { encounterId = encounter.id } or nil)
    end, "expanded")
    x, y = addWrappedButton(parent, "Heatmap", x, y, 88, function()
        Addon:NavigateToRoute("tools.heatmap")
    end, "danger")
    x, y = addWrappedButton(parent, "Boss Guide", x, y, 106, function()
        if encounter then
            Addon:NavigateToRoute("boss.guide", { encounterId = encounter.id, section = "mechanics" })
        else
            Addon:NavigateToRoute("raids.home")
        end
    end, encounter and "selected" or "muted")
    y = y - 42

    for _, row in ipairs(self.GetBossMasteryRows and self:GetBossMasteryRows(encounter, 60) or {}) do
        y = addCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, 64)
    end
    frame.scrollChild:SetHeight(math.max(1600, math.abs(y) + 80))
end

function Addon:ShowLootDecisionCardInFrame(options)
    options = options or {}
    local params = options.routeParams or {}
    local itemValue = params.itemValue or params.itemId or ""
    local frame, parent, y = self:BeginMainTab("lootdecision", "Loot Decision Card", 1800, self:MainRouteOptions("tools.lootdecision", options, itemValue ~= "" and { itemValue = itemValue, itemId = params.itemId } or nil))
    local width = contentWidth(parent)

    y = addLine(parent, "Item Link Or ID", y, "GameFontNormal", UI.Theme.gold)
    local input = UI.Track(parent, CreateFrame("EditBox", nil, parent, "InputBoxTemplate"))
    input:SetSize(math.min(500, width - 120), 24)
    input:SetAutoFocus(false)
    input:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
    input:SetText(tostring(itemValue or ""))
    input:SetScript("OnEscapePressed", function(self)
        self:ClearFocus()
    end)
    input:SetScript("OnEnterPressed", function(self)
        self:ClearFocus()
        Addon:NavigateToRoute("tools.lootdecision", { itemValue = self:GetText() }, { replace = true })
    end)
    local open = UI.Track(parent, UI.CreateButton(nil, parent, "Open", 76, 24))
    open:SetPoint("LEFT", input, "RIGHT", 10, 0)
    UI.SetButtonAccent(open, "selected")
    open:SetScript("OnClick", function()
        Addon:NavigateToRoute("tools.lootdecision", { itemValue = input:GetText() }, { replace = true })
    end)
    y = y - 44

    local x = 0
    x, y = addWrappedButton(parent, "Who Needs", x, y, 102, function()
        Addon:NavigateToRoute("tools.whoneeds", { itemValue = input:GetText(), itemId = params.itemId })
    end, "selected")
    x, y = addWrappedButton(parent, "Confidence", x, y, 104, function()
        Addon:NavigateToRoute("tools.confidence", { kind = "item", key = input:GetText(), itemValue = input:GetText(), itemId = params.itemId })
    end, "expanded")
    x, y = addWrappedButton(parent, "History", x, y, 82, function()
        Addon:NavigateToRoute("tools.loothistory", { itemValue = input:GetText(), itemId = params.itemId })
    end, "muted")
    y = y - 42

    local rows = self.GetLootDecisionRows and self:GetLootDecisionRows(itemValue) or {}
    local first = rows[1]
    if first and first.itemId and UI.CreateLootItemButton then
        local hero = UI.Track(parent, UI.CreateCard(nil, parent, width, 92, nil, first.state))
        hero:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
        local icon = UI.Track(hero, UI.CreateLootItemButton(nil, hero, first, 54))
        icon:SetPoint("TOPLEFT", hero, "TOPLEFT", 14, -18)
        local title = UI.CreateText(hero, tostring(first.label), "GameFontNormalLarge", width - 92, "LEFT")
        title:SetPoint("TOPLEFT", hero, "TOPLEFT", 82, -14)
        title:SetTextColor(UI.Theme.gold.r, UI.Theme.gold.g, UI.Theme.gold.b, 1)
        local detail = UI.CreateText(hero, tostring(first.detail or ""), "GameFontHighlightSmall", width - 92, "LEFT")
        detail:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -8)
        detail:SetTextColor(UI.Theme.textMuted.r, UI.Theme.textMuted.g, UI.Theme.textMuted.b, 1)
        y = y - 106
    end
    for index, row in ipairs(rows) do
        if index > 1 then
            y = addCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, 64)
        end
    end
    frame.scrollChild:SetHeight(math.max(1800, math.abs(y) + 80))
end

function Addon:ShowLiveTimelineBarInFrame(encounter, options)
    encounter = resolveEncounter(self, encounter)
    if encounter then
        self.selectedEncounterId = encounter.id
        self.selectedRaidId = encounter.raidId
    end
    local frame, parent, y = self:BeginMainTab("timelinebar", "Live Timeline Bar", 1300, self:MainRouteOptions("tools.timelinebar", options, encounter and { encounterId = encounter.id } or nil))
    local x = 0
    x, y = addWrappedButton(parent, "Toggle Bar", x, y, 104, function()
        if Addon.ToggleLiveTimelineBar then
            Addon:ToggleLiveTimelineBar()
        end
        Addon:NavigateToRoute("tools.timelinebar", encounter and { encounterId = encounter.id } or nil, { replace = true })
    end, self:GetSetting("showLiveTimelineBar") ~= false and "selected" or "muted")
    x, y = addWrappedButton(parent, "Timers", x, y, 78, function()
        Addon:NavigateToRoute("tools.timers", encounter and { encounterId = encounter.id } or nil)
    end, "expanded")
    x, y = addWrappedButton(parent, "Timeline", x, y, 90, function()
        Addon:NavigateToRoute("tools.timeline", encounter and { encounterId = encounter.id } or nil)
    end, "selected")
    y = y - 42

    for _, row in ipairs(self.GetLiveTimelineRows and self:GetLiveTimelineRows(encounter, 12) or {}) do
        y = addCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, 60)
    end
    frame.scrollChild:SetHeight(math.max(1300, math.abs(y) + 80))
end

function Addon:ShowOfficerSyncPackInFrame(options)
    options = options or {}
    local params = options.routeParams or {}
    local raidId = params.raidId or (self.GetCurrentRaidId and self:GetCurrentRaidId() or nil) or (self.profile and self.profile.raidNightPlan and self.profile.raidNightPlan.raidId) or (self.raidOrder and self.raidOrder[1])
    local frame, parent, y = self:BeginMainTab("syncpack", "Officer Sync Pack", 2100, self:MainRouteOptions("tools.syncpack", options, raidId and { raidId = raidId } or nil))
    local width = contentWidth(parent)

    local x = 0
    for _, candidateRaidId in ipairs(self.raidOrder or {}) do
        local raid = self.raids and self.raids[candidateRaidId]
        x, y = addWrappedButton(parent, raid and (raid.shortName or raid.name) or candidateRaidId, x, y, 108, function()
            Addon:NavigateToRoute("tools.syncpack", { raidId = candidateRaidId }, { replace = true })
        end, candidateRaidId == raidId and "selected" or "expanded")
    end
    y = y - 42

    for _, row in ipairs(self.GetOfficerSyncPackRows and self:GetOfficerSyncPackRows(raidId) or {}) do
        y = addCardRow(parent, row, y, nil, 62)
    end
    y = y - 8

    local export = self.ExportOfficerSyncPack and self:ExportOfficerSyncPack(raidId) or ""
    y = addLine(parent, "Export", y, "GameFontNormal", UI.Theme.gold)
    local exportBox = UI.Track(parent, CreateFrame("EditBox", nil, parent, "InputBoxTemplate"))
    exportBox:SetSize(math.min(620, width - 120), 24)
    exportBox:SetAutoFocus(false)
    exportBox:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
    exportBox:SetText(tostring(export or ""))
    local print = UI.Track(parent, UI.CreateButton(nil, parent, "Print", 74, 24))
    print:SetPoint("LEFT", exportBox, "RIGHT", 10, 0)
    UI.SetButtonAccent(print, "expanded")
    print:SetScript("OnClick", function()
        Addon:Print(tostring(export or ""))
    end)
    y = y - 48

    y = addLine(parent, "Import", y, "GameFontNormal", UI.Theme.gold)
    local importBox = UI.Track(parent, CreateFrame("EditBox", nil, parent, "InputBoxTemplate"))
    importBox:SetSize(math.min(620, width - 120), 24)
    importBox:SetAutoFocus(false)
    importBox:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
    local import = UI.Track(parent, UI.CreateButton(nil, parent, "Import", 74, 24))
    import:SetPoint("LEFT", importBox, "RIGHT", 10, 0)
    UI.SetButtonAccent(import, "selected")
    import:SetScript("OnClick", function()
        local ok, message = Addon:ImportOfficerSyncPack(importBox:GetText())
        Addon:Print(message)
        if ok then
            Addon:NavigateToRoute("tools.syncpack", { raidId = raidId }, { replace = true })
        end
    end)
    y = y - 44
    y = addLine(parent, "Private player tags are intentionally excluded. Use Saved Data Backup when you explicitly want to export private memory data.", y, "GameFontHighlightSmall", UI.Theme.textMuted)
    frame.scrollChild:SetHeight(math.max(2100, math.abs(y) + 80))
end

local function defaultPlayerName(options)
    local params = options and options.routeParams or {}
    if params.playerName and params.playerName ~= "" then
        return params.playerName
    end
    if UnitExists and UnitExists("target") and UnitIsPlayer and UnitIsPlayer("target") and UnitName then
        local target = UnitName("target")
        if target and target ~= "" then
            return target
        end
    end
    return UnitName and UnitName("player") or ""
end

local function playerSearchRouteParams(playerName, extraParams)
    local params = {}
    if type(extraParams) == "table" then
        for key, value in pairs(extraParams) do
            params[key] = value
        end
    end
    params.playerName = playerName
    return params
end

local function addPlayerSearch(parent, y, label, routeId, playerName, extraParams)
    local width = contentWidth(parent)
    y = addLine(parent, label or "Player", y, "GameFontNormal", UI.Theme.gold)
    local input = UI.Track(parent, CreateFrame("EditBox", nil, parent, "InputBoxTemplate"))
    input:SetSize(math.min(430, width - 120), 24)
    input:SetAutoFocus(false)
    input:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
    input:SetText(tostring(playerName or ""))
    input:SetScript("OnEscapePressed", function(self)
        self:ClearFocus()
    end)
    input:SetScript("OnEnterPressed", function(self)
        self:ClearFocus()
        Addon:NavigateToRoute(routeId, playerSearchRouteParams(self:GetText(), extraParams), { replace = true })
    end)
    local open = UI.Track(parent, UI.CreateButton(nil, parent, "Open", 74, 24))
    open:SetPoint("LEFT", input, "RIGHT", 10, 0)
    UI.SetButtonAccent(open, "selected")
    open:SetScript("OnClick", function()
        Addon:NavigateToRoute(routeId, playerSearchRouteParams(input:GetText(), extraParams), { replace = true })
    end)
    return y - 44, input
end

function Addon:ShowGearAuditInFrame(options)
    options = options or {}
    local playerName = defaultPlayerName(options)
    local frame, parent, y = self:BeginMainTab("gearaudit", "Gear Audit Score", 1800, self:MainRouteOptions("tools.gearaudit", options, { playerName = playerName }))
    local x = 0
    x, y = addWrappedButton(parent, "Player Profile", x, y, 116, function()
        Addon:NavigateToRoute("memory.player", { playerName = playerName })
    end, "selected")
    x, y = addWrappedButton(parent, "Inspect Gear", x, y, 108, function()
        local ok, message = Addon:RequestRaidMemoryPlayerGearScan(playerName)
        Addon:Print(message)
        Addon:NavigateToRoute("tools.gearaudit", { playerName = playerName }, { replace = true })
    end, "expanded")
    x, y = addWrappedButton(parent, "Upgrades", x, y, 88, function()
        Addon:NavigateToRoute("tools.upgrades", { playerName = playerName })
    end, "selected")
    y = y - 42
    y = addPlayerSearch(parent, y, "Player", "tools.gearaudit", playerName)
    for index, row in ipairs(self.GetPlayerGearAuditRows and self:GetPlayerGearAuditRows(playerName) or {}) do
        y = addItemCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, index == 1 and 82 or 74)
    end
    frame.scrollChild:SetHeight(math.max(1800, math.abs(y) + 80))
end

function Addon:ShowLootBrowserInFrame(options)
    options = options or {}
    local params = options.routeParams or {}
    local routeId = options.routeId or "tools.lootbrowser"
    local tabId = options.tabId or "lootbrowser"
    local title = options.title or "Loot Browser"
    local raidId = params.raidId or (self.GetCurrentRaidId and self:GetCurrentRaidId() or nil) or (self.raidOrder and self.raidOrder[1])
    local encounterId = params.encounterId
    local query = params.query or ""
    local mode = params.mode or "all"
    local frame, parent, y = self:BeginMainTab(tabId, title, 3200, self:MainRouteOptions(routeId, options, { raidId = raidId, encounterId = encounterId, query = query, mode = mode }))
    local width = contentWidth(parent)
    local x = 0
    for _, candidateRaidId in ipairs(self.raidOrder or {}) do
        local raid = self.raids and self.raids[candidateRaidId]
        x, y = addWrappedButton(parent, raid and (raid.shortName or raid.name) or candidateRaidId, x, y, 108, function()
            Addon:NavigateToRoute(routeId, { raidId = candidateRaidId, query = query, mode = mode }, { replace = true })
        end, candidateRaidId == raidId and "selected" or "expanded")
    end
    y = y - 38

    x = 0
    x, y = addWrappedButton(parent, "All Bosses", x, y, 98, function()
        Addon:NavigateToRoute(routeId, { raidId = raidId, query = query, mode = mode }, { replace = true })
    end, not encounterId and "selected" or "muted")
    for _, encounter in ipairs(self:GetBossesForRaid(raidId) or {}) do
        x, y = addWrappedButton(parent, encounter.shortName or encounter.name, x, y, 112, function()
            Addon:NavigateToRoute(routeId, { raidId = raidId, encounterId = encounter.id, query = query, mode = mode }, { replace = true })
        end, encounter.id == encounterId and "selected" or "expanded")
    end
    y = y - 42

    y = addLine(parent, "Filter", y, "GameFontNormal", UI.Theme.gold)
    local input = UI.Track(parent, CreateFrame("EditBox", nil, parent, "InputBoxTemplate"))
    input:SetSize(math.min(430, width - 120), 24)
    input:SetAutoFocus(false)
    input:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
    input:SetText(tostring(query or ""))
    input:SetScript("OnEscapePressed", function(self)
        self:ClearFocus()
    end)
    input:SetScript("OnEnterPressed", function(self)
        self:ClearFocus()
        Addon:NavigateToRoute(routeId, { raidId = raidId, encounterId = encounterId, query = self:GetText(), mode = mode }, { replace = true })
    end)
    local search = UI.Track(parent, UI.CreateButton(nil, parent, "Search", 74, 24))
    search:SetPoint("LEFT", input, "RIGHT", 10, 0)
    UI.SetButtonAccent(search, "selected")
    search:SetScript("OnClick", function()
        Addon:NavigateToRoute(routeId, { raidId = raidId, encounterId = encounterId, query = input:GetText(), mode = mode }, { replace = true })
    end)
    y = y - 42

    x = 0
    for _, filter in ipairs({
        { "All", "all", 62 },
        { "Wanted", "wanted", 84 },
        { "Dropped", "dropped", 88 },
        { "Bad RNG", "badrng", 88 },
        { "Unwon", "unwon", 78 },
        { "Tokens", "tokens", 78 },
        { "Recipes", "recipes", 84 },
        { "Weapons", "weapons", 92 },
        { "Armor", "armor", 76 },
        { "P1", "phase1", 54 },
        { "P2", "phase2", 54 },
        { "P3", "phase3", 54 },
        { "P4", "phase4", 54 },
        { "P5", "phase5", 54 },
    }) do
        x, y = addWrappedButton(parent, filter[1], x, y, filter[3], function()
            Addon:NavigateToRoute(routeId, { raidId = raidId, encounterId = encounterId, query = input:GetText(), mode = filter[2] }, { replace = true })
        end, mode == filter[2] and "selected" or "expanded")
    end
    y = y - 42

    local rows = self.GetLootBrowserRows and self:GetLootBrowserRows(raidId, encounterId, 240, { query = query, mode = mode }) or {}
    if #rows == 0 then
        y = addLine(parent, "No loot rows match this raid, boss, search text, and filter.", y, "GameFontHighlightSmall", UI.Theme.textMuted)
    else
        local cardWidth = math.floor((width - 20) / 3)
        local cardHeight = 106
        local column = 0
        local rowY = y
        for _, row in ipairs(rows) do
            local xOffset = column * (cardWidth + 10)
            local card = UI.Track(parent, UI.CreateCard(nil, parent, cardWidth, cardHeight, nil, row.state))
            card:SetPoint("TOPLEFT", parent, "TOPLEFT", xOffset, rowY)
            if UI.BindItemTooltip then
                UI.BindItemTooltip(card, row, {
                    routeId = "tools.lootdecision",
                    routeParams = { itemId = row.itemId, itemValue = row.itemLink or row.itemId },
                })
            end
            local icon = UI.Track(card, UI.CreateLootItemButton(nil, card, row, 46))
            icon:SetPoint("TOPLEFT", card, "TOPLEFT", 12, -12)
            local title = UI.CreateText(card, tostring(row.itemName or row.itemId), "GameFontNormal", cardWidth - 74, "LEFT")
            title:SetPoint("TOPLEFT", card, "TOPLEFT", 68, -10)
            title:SetTextColor(UI.Theme.gold.r, UI.Theme.gold.g, UI.Theme.gold.b, 1)
            local detail = UI.CreateText(card, tostring(row.detail or ""), "GameFontHighlightSmall", cardWidth - 24, "LEFT")
            detail:SetPoint("TOPLEFT", card, "TOPLEFT", 12, -66)
            detail:SetTextColor(UI.Theme.textMuted.r, UI.Theme.textMuted.g, UI.Theme.textMuted.b, 1)
            column = column + 1
            if column >= 3 then
                column = 0
                rowY = rowY - cardHeight - 10
            end
        end
        if column > 0 then
            rowY = rowY - cardHeight - 10
        end
        y = rowY
    end
    frame.scrollChild:SetHeight(math.max(3200, math.abs(y) + 80))
end

function Addon:ShowRaidCommandModeInFrame(encounter, options)
    encounter = resolveEncounter(self, encounter)
    if encounter then
        self.selectedEncounterId = encounter.id
        self.selectedRaidId = encounter.raidId
    end
    local frame, parent, y = self:BeginMainTab("commandmode", "Raid Command Mode", 1800, self:MainRouteOptions("tools.commandmode", options, encounter and { encounterId = encounter.id } or nil))
    local x = 0
    x, y = addWrappedButton(parent, "Readiness", x, y, 104, function()
        Addon:NavigateToRoute("tools.readiness", encounter and { encounterId = encounter.id } or nil)
    end, "selected")
    x, y = addWrappedButton(parent, "Commander", x, y, 110, function()
        Addon:NavigateToRoute("tools.commander", encounter and { encounterId = encounter.id } or nil)
    end, "danger")
    x, y = addWrappedButton(parent, "Announce", x, y, 96, function()
        Addon:NavigateToRoute("tools.announcer", encounter and { encounterId = encounter.id } or nil)
    end, "expanded")
    x, y = addWrappedButton(parent, "Loot Browser", x, y, 116, function()
        Addon:NavigateToRoute("tools.lootbrowser", encounter and { raidId = encounter.raidId, encounterId = encounter.id } or nil)
    end, "selected")
    y = y - 42
    for _, row in ipairs(self.GetRaidCommandModeRows and self:GetRaidCommandModeRows(encounter) or {}) do
        y = addCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, 66)
    end
    frame.scrollChild:SetHeight(math.max(1800, math.abs(y) + 80))
end

function Addon:ShowUpgradeFinderInFrame(options)
    options = options or {}
    local playerName = defaultPlayerName(options)
    local frame, parent, y = self:BeginMainTab("upgrades", "Upgrade Finder", 1900, self:MainRouteOptions("tools.upgrades", options, { playerName = playerName }))
    local x = 0
    x, y = addWrappedButton(parent, "Gear Audit", x, y, 100, function()
        Addon:NavigateToRoute("tools.gearaudit", { playerName = playerName })
    end, "selected")
    x, y = addWrappedButton(parent, "Wishlist", x, y, 86, function()
        Addon:NavigateToRoute("memory.wishlist")
    end, "expanded")
    x, y = addWrappedButton(parent, "Profile", x, y, 80, function()
        Addon:NavigateToRoute("memory.player", { playerName = playerName })
    end, "muted")
    y = y - 42
    y = addPlayerSearch(parent, y, "Player", "tools.upgrades", playerName)
    for _, row in ipairs(self.GetUpgradeFinderRows and self:GetUpgradeFinderRows(playerName, 60) or {}) do
        y = addItemCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, 74)
    end
    frame.scrollChild:SetHeight(math.max(1900, math.abs(y) + 80))
end

local function addItemSearch(parent, y, routeId, itemValue)
    local width = contentWidth(parent)
    y = addLine(parent, "Item Link Or ID", y, "GameFontNormal", UI.Theme.gold)
    local input = UI.Track(parent, CreateFrame("EditBox", nil, parent, "InputBoxTemplate"))
    input:SetSize(math.min(500, width - 120), 24)
    input:SetAutoFocus(false)
    input:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
    input:SetText(tostring(itemValue or ""))
    input:SetScript("OnEscapePressed", function(self)
        self:ClearFocus()
    end)
    input:SetScript("OnEnterPressed", function(self)
        self:ClearFocus()
        Addon:NavigateToRoute(routeId, { itemValue = self:GetText() }, { replace = true })
    end)
    local open = UI.Track(parent, UI.CreateButton(nil, parent, "Open", 74, 24))
    open:SetPoint("LEFT", input, "RIGHT", 10, 0)
    UI.SetButtonAccent(open, "selected")
    open:SetScript("OnClick", function()
        Addon:NavigateToRoute(routeId, { itemValue = input:GetText() }, { replace = true })
    end)
    return y - 44
end

function Addon:ShowLootHistoryTimelineInFrame(options)
    options = options or {}
    local params = options.routeParams or {}
    local itemValue = params.itemValue or params.itemId or ""
    local frame, parent, y = self:BeginMainTab("loothistory", "Loot History Timeline", 1900, self:MainRouteOptions("tools.loothistory", options, itemValue ~= "" and { itemValue = itemValue, itemId = params.itemId } or nil))
    y = addItemSearch(parent, y, "tools.loothistory", itemValue)
    for _, row in ipairs(self.GetLootHistoryTimelineRows and self:GetLootHistoryTimelineRows(itemValue, 60) or {}) do
        y = addItemCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, 72)
    end
    frame.scrollChild:SetHeight(math.max(1900, math.abs(y) + 80))
end

function Addon:ShowCoreRaiderScoreInFrame(options)
    local frame, parent, y = self:BeginMainTab("coreraiders", "Core Raider Score", 1900, self:MainRouteOptions("tools.coreraiders", options))
    local x = 0
    x, y = addWrappedButton(parent, "Players", x, y, 82, function()
        Addon:NavigateToRoute("memory.players")
    end, "expanded")
    x, y = addWrappedButton(parent, "Attendance", x, y, 98, function()
        Addon:NavigateToRoute("memory.attendance")
    end, "selected")
    x, y = addWrappedButton(parent, "Risk", x, y, 70, function()
        Addon:NavigateToRoute("tools.risk")
    end, "danger")
    y = y - 42
    for _, row in ipairs(self.GetCoreRaiderRows and self:GetCoreRaiderRows(80) or {}) do
        y = addCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, 66)
    end
    frame.scrollChild:SetHeight(math.max(1900, math.abs(y) + 80))
end

function Addon:ShowBossProgressionMemoryInFrame(options)
    options = options or {}
    local params = options.routeParams or {}
    local raidId = params.raidId or (self.GetCurrentRaidId and self:GetCurrentRaidId() or nil) or (self.raidOrder and self.raidOrder[1])
    local frame, parent, y = self:BeginMainTab("bossprogress", "Boss Progression Memory", 2100, self:MainRouteOptions("tools.bossprogress", options, { raidId = raidId }))
    local x = 0
    for _, candidateRaidId in ipairs(self.raidOrder or {}) do
        local raid = self.raids and self.raids[candidateRaidId]
        x, y = addWrappedButton(parent, raid and (raid.shortName or raid.name) or candidateRaidId, x, y, 108, function()
            Addon:NavigateToRoute("tools.bossprogress", { raidId = candidateRaidId }, { replace = true })
        end, candidateRaidId == raidId and "selected" or "expanded")
    end
    y = y - 42
    for _, row in ipairs(self.GetBossProgressionRows and self:GetBossProgressionRows(raidId, 80) or {}) do
        y = addCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, 66)
    end
    frame.scrollChild:SetHeight(math.max(2100, math.abs(y) + 80))
end

function Addon:ShowAssignmentDiffInFrame(encounter, options)
    encounter = resolveEncounter(self, encounter)
    if encounter then
        self.selectedEncounterId = encounter.id
        self.selectedRaidId = encounter.raidId
    end
    local frame, parent, y = self:BeginMainTab("assignmentdiff", "Smart Assignment Diff", 1900, self:MainRouteOptions("tools.assignmentdiff", options, encounter and { encounterId = encounter.id } or nil))
    local x = 0
    x, y = addWrappedButton(parent, "Autofill", x, y, 86, function()
        Addon:NavigateToRoute("tools.autofill", encounter and { encounterId = encounter.id } or nil)
    end, "expanded")
    x, y = addWrappedButton(parent, "Assignments", x, y, 108, function()
        Addon:NavigateToRoute("tools.assignments", encounter and { encounterId = encounter.id } or nil)
    end, "selected")
    x, y = addWrappedButton(parent, "Readiness", x, y, 102, function()
        Addon:NavigateToRoute("tools.readiness", encounter and { encounterId = encounter.id } or nil)
    end, "muted")
    y = y - 42
    for _, row in ipairs(self.GetAssignmentDiffRows and self:GetAssignmentDiffRows(encounter) or {}) do
        y = addCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, 66)
    end
    frame.scrollChild:SetHeight(math.max(1900, math.abs(y) + 80))
end

function Addon:ShowInspectCacheResolverInFrame(options)
    local frame, parent, y = self:BeginMainTab("cache", "Inspect Cache Resolver", 1300, self:MainRouteOptions("tools.cache", options))
    local x = 0
    x, y = addWrappedButton(parent, "Resolve Now", x, y, 112, function()
        Addon:ResolveItemCacheNow(1200)
        Addon:NavigateToRoute("tools.cache", nil, { replace = true })
    end, "selected")
    x, y = addWrappedButton(parent, "Sync Missing", x, y, 124, function()
        local message
        if Addon.RequestItemCacheSync then
            local _
            _, message = Addon:RequestItemCacheSync(40)
        else
            message = "Cache sync is not loaded."
        end
        Addon:Print(message)
        Addon:NavigateToRoute("tools.cache", nil, { replace = true })
    end, "expanded")
    x, y = addWrappedButton(parent, "Scan Roster", x, y, 108, function()
        if Addon.RecordRaidMemoryRoster then
            Addon:RecordRaidMemoryRoster("cache resolver")
        end
        Addon:NavigateToRoute("tools.cache", nil, { replace = true })
    end, "expanded")
    x, y = addWrappedButton(parent, "Gear Audit", x, y, 100, function()
        Addon:NavigateToRoute("tools.gearaudit")
    end, "muted")
    y = y - 42
    for _, row in ipairs(self.GetInspectCacheResolverRows and self:GetInspectCacheResolverRows() or {}) do
        y = addCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, 64)
    end
    frame.scrollChild:SetHeight(math.max(1300, math.abs(y) + 80))
end

function Addon:ShowOfficerNotesInFrame(options)
    options = options or {}
    local params = options.routeParams or {}
    local encounter = params.encounterId and self:GetEncounter(params.encounterId) or resolveEncounter(self)
    local kind = params.kind or (encounter and "encounter" or "player")
    local key = params.key or params.playerName or (encounter and encounter.id) or defaultPlayerName(options)
    local frame, parent, y = self:BeginMainTab("officernotes", "Officer Notes", 1900, self:MainRouteOptions("tools.officernotes", options, { kind = kind, key = key, encounterId = encounter and encounter.id or nil, playerName = kind == "player" and key or nil }))
    local width = contentWidth(parent)
    local x = 0
    x, y = addWrappedButton(parent, "Player Note", x, y, 108, function()
        Addon:NavigateToRoute("tools.officernotes", { kind = "player", key = defaultPlayerName(options), playerName = defaultPlayerName(options) }, { replace = true })
    end, kind == "player" and "selected" or "expanded")
    x, y = addWrappedButton(parent, "Boss Note", x, y, 96, function()
        Addon:NavigateToRoute("tools.officernotes", encounter and { kind = "encounter", key = encounter.id, encounterId = encounter.id } or { kind = "encounter" }, { replace = true })
    end, kind == "encounter" and "selected" or "expanded")
    y = y - 42

    y = addLine(parent, "Target", y, "GameFontNormal", UI.Theme.gold)
    local keyBox = UI.Track(parent, CreateFrame("EditBox", nil, parent, "InputBoxTemplate"))
    keyBox:SetSize(math.min(240, width - 360), 24)
    keyBox:SetAutoFocus(false)
    keyBox:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
    keyBox:SetText(tostring(key or ""))
    local noteBox = UI.Track(parent, CreateFrame("EditBox", nil, parent, "InputBoxTemplate"))
    noteBox:SetSize(math.min(360, width - 260), 24)
    noteBox:SetAutoFocus(false)
    noteBox:SetPoint("LEFT", keyBox, "RIGHT", 10, 0)
    local current = self.GetOfficerNote and self:GetOfficerNote(kind, key) or nil
    noteBox:SetText(tostring(current and current.note or ""))
    local save = UI.Track(parent, UI.CreateButton(nil, parent, "Save", 74, 24))
    save:SetPoint("LEFT", noteBox, "RIGHT", 10, 0)
    UI.SetButtonAccent(save, "selected")
    save:SetScript("OnClick", function()
        local ok, message = Addon:SetOfficerNote(kind, keyBox:GetText(), noteBox:GetText())
        Addon:Print(message)
        if ok then
            Addon:NavigateToRoute("tools.officernotes", { kind = kind, key = keyBox:GetText(), playerName = kind == "player" and keyBox:GetText() or nil }, { replace = true })
        end
    end)
    y = y - 48
    for _, row in ipairs(self.GetOfficerNoteRows and self:GetOfficerNoteRows(80) or {}) do
        y = addCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, 66)
    end
    frame.scrollChild:SetHeight(math.max(1900, math.abs(y) + 80))
end

function Addon:ShowPostRaidReportExportInFrame(options)
    options = options or {}
    local params = options.routeParams or {}
    local frame, parent, y = self:BeginMainTab("postreport", "Post-Raid Report Export", 1900, self:MainRouteOptions("tools.postreport", options, { sessionId = params.sessionId }))
    local x = 0
    x, y = addWrappedButton(parent, "Print Report", x, y, 112, function()
        for _, line in ipairs(Addon:BuildPostRaidReportLines(params.sessionId)) do
            Addon:Print(line)
        end
    end, "selected")
    x, y = addWrappedButton(parent, "Recorded Raids", x, y, 122, function()
        Addon:NavigateToRoute("memory.sessions")
    end, "expanded")
    x, y = addWrappedButton(parent, "Post-Raid Coach", x, y, 132, function()
        Addon:NavigateToRoute("tools.postraid", params.sessionId and { sessionId = params.sessionId } or nil)
    end, "danger")
    y = y - 42
    for _, row in ipairs(self.GetPostRaidReportRows and self:GetPostRaidReportRows(params.sessionId) or {}) do
        y = addCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, 64)
    end
    frame.scrollChild:SetHeight(math.max(1900, math.abs(y) + 80))
end

function Addon:ShowMechanicAccountabilityInFrame(options)
    local frame, parent, y = self:BeginMainTab("accountability", "Mechanic Accountability", 1900, self:MainRouteOptions("tools.accountability", options))
    local x = 0
    x, y = addWrappedButton(parent, "Heatmap", x, y, 86, function()
        Addon:NavigateToRoute("tools.heatmap")
    end, "danger")
    x, y = addWrappedButton(parent, "Pull Replay", x, y, 110, function()
        Addon:NavigateToRoute("tools.pullreplay")
    end, "expanded")
    x, y = addWrappedButton(parent, "Boss Mastery", x, y, 116, function()
        Addon:NavigateToRoute("tools.mastery")
    end, "selected")
    y = y - 42
    for _, row in ipairs(self.GetMechanicAccountabilityRows and self:GetMechanicAccountabilityRows(80) or {}) do
        y = addCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, 66)
    end
    frame.scrollChild:SetHeight(math.max(1900, math.abs(y) + 80))
end

function Addon:ShowPlayerCompareInFrame(options)
    options = options or {}
    local params = options.routeParams or {}
    local leftPlayer = params.leftPlayer or params.playerName or defaultPlayerName(options)
    local rightPlayer = params.rightPlayer or ""
    if rightPlayer == "" and UnitExists and UnitExists("target") and UnitIsPlayer and UnitIsPlayer("target") and UnitName then
        rightPlayer = UnitName("target") or ""
    end
    local frame, parent, y = self:BeginMainTab("playercompare", "Player Comparison", 1500, self:MainRouteOptions("tools.playercompare", options, { leftPlayer = leftPlayer, rightPlayer = rightPlayer }))
    local width = contentWidth(parent)

    y = addLine(parent, "Players", y, "GameFontNormal", UI.Theme.gold)
    local leftBox = UI.Track(parent, CreateFrame("EditBox", nil, parent, "InputBoxTemplate"))
    leftBox:SetSize(math.min(230, math.floor((width - 110) / 2)), 24)
    leftBox:SetAutoFocus(false)
    leftBox:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
    leftBox:SetText(tostring(leftPlayer or ""))
    local rightBox = UI.Track(parent, CreateFrame("EditBox", nil, parent, "InputBoxTemplate"))
    rightBox:SetSize(math.min(230, math.floor((width - 110) / 2)), 24)
    rightBox:SetAutoFocus(false)
    rightBox:SetPoint("LEFT", leftBox, "RIGHT", 10, 0)
    rightBox:SetText(tostring(rightPlayer or ""))
    local compare = UI.Track(parent, UI.CreateButton(nil, parent, "Compare", 84, 24))
    compare:SetPoint("LEFT", rightBox, "RIGHT", 10, 0)
    UI.SetButtonAccent(compare, "selected")
    local function openCompare()
        leftBox:ClearFocus()
        rightBox:ClearFocus()
        Addon:NavigateToRoute("tools.playercompare", { leftPlayer = leftBox:GetText(), rightPlayer = rightBox:GetText() }, { replace = true })
    end
    leftBox:SetScript("OnEnterPressed", openCompare)
    rightBox:SetScript("OnEnterPressed", openCompare)
    compare:SetScript("OnClick", openCompare)
    y = y - 48

    for _, row in ipairs(self.GetPlayerComparisonRows and self:GetPlayerComparisonRows(leftPlayer, rightPlayer) or {}) do
        y = addCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, 66)
    end
    frame.scrollChild:SetHeight(math.max(1500, math.abs(y) + 80))
end

function Addon:ShowRosterSnapshotDiffInFrame(options)
    local frame, parent, y = self:BeginMainTab("rosterdiff", "Roster Snapshot Diff", 1800, self:MainRouteOptions("tools.rosterdiff", options))
    local x = 0
    x, y = addWrappedButton(parent, "Scan Roster", x, y, 112, function()
        if Addon.RecordRaidMemoryRoster then
            Addon:RecordRaidMemoryRoster("roster diff")
        end
        Addon:NavigateToRoute("tools.rosterdiff", nil, { replace = true })
    end, "selected")
    x, y = addWrappedButton(parent, "Warnings", x, y, 92, function()
        Addon:NavigateToRoute("tools.risk")
    end, "danger")
    x, y = addWrappedButton(parent, "Raid Intel", x, y, 96, function()
        Addon:NavigateToRoute("memory.intel")
    end, "expanded")
    x, y = addWrappedButton(parent, "Recorded Raids", x, y, 126, function()
        Addon:NavigateToRoute("memory.sessions")
    end, "expanded")
    y = y - 42
    for _, row in ipairs(self.GetRosterSnapshotDiffRows and self:GetRosterSnapshotDiffRows(80) or {}) do
        y = addCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, 66)
    end
    frame.scrollChild:SetHeight(math.max(1800, math.abs(y) + 80))
end

function Addon:ShowWhoNeedsThisInFrame(options)
    options = options or {}
    local params = options.routeParams or {}
    local itemValue = params.itemValue or params.itemId or ""
    local frame, parent, y = self:BeginMainTab("whoneeds", "Who Needs This?", 2200, self:MainRouteOptions("tools.whoneeds", options, itemValue ~= "" and { itemValue = itemValue, itemId = params.itemId } or nil))
    local x = 0
    x, y = addWrappedButton(parent, "Loot Browser", x, y, 116, function()
        Addon:NavigateToRoute("tools.lootbrowser")
    end, "expanded")
    x, y = addWrappedButton(parent, "Loot Decision", x, y, 120, function()
        Addon:NavigateToRoute("tools.lootdecision", itemValue ~= "" and { itemValue = itemValue, itemId = params.itemId } or nil)
    end, "selected")
    x, y = addWrappedButton(parent, "Wishlist", x, y, 92, function()
        Addon:NavigateToRoute("memory.wishlist")
    end, "muted")
    y = y - 42
    y = addItemSearch(parent, y, "tools.whoneeds", itemValue)
    for index, row in ipairs(self.GetWhoNeedsThisRows and self:GetWhoNeedsThisRows(itemValue, 90) or {}) do
        y = addItemCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, index == 1 and 82 or 74)
    end
    frame.scrollChild:SetHeight(math.max(2200, math.abs(y) + 80))
end

function Addon:ShowDataConfidenceInFrame(options)
    options = options or {}
    local params = options.routeParams or {}
    local encounter = params.encounterId and self:GetEncounter(params.encounterId) or resolveEncounter(self)
    local inferredKind = params.kind
    if not inferredKind then
        if params.itemValue or params.itemId then
            inferredKind = "item"
        elseif encounter then
            inferredKind = "boss"
        else
            inferredKind = "player"
        end
    end
    local kind = tostring(inferredKind):lower()
    local key = params.key or params.itemValue or params.itemId or params.playerName or (encounter and encounter.id) or defaultPlayerName(options)
    local frame, parent, y = self:BeginMainTab("confidence", "Data Confidence", 1800, self:MainRouteOptions("tools.confidence", options, { kind = kind, key = key, encounterId = encounter and encounter.id or nil }))
    local width = contentWidth(parent)

    local x = 0
    x, y = addWrappedButton(parent, "Boss", x, y, 70, function()
        Addon:NavigateToRoute("tools.confidence", { kind = "boss", key = encounter and encounter.id or key, encounterId = encounter and encounter.id or nil }, { replace = true })
    end, (kind == "boss" or kind == "encounter") and "selected" or "expanded")
    x, y = addWrappedButton(parent, "Item", x, y, 68, function()
        Addon:NavigateToRoute("tools.confidence", { kind = "item", key = key, itemValue = key }, { replace = true })
    end, (kind == "item" or kind == "loot") and "selected" or "expanded")
    x, y = addWrappedButton(parent, "Player", x, y, 82, function()
        Addon:NavigateToRoute("tools.confidence", { kind = "player", key = key, playerName = key }, { replace = true })
    end, kind == "player" and "selected" or "expanded")
    y = y - 42

    y = addLine(parent, "Boss Alias, Player, Or Item Link/ID", y, "GameFontNormal", UI.Theme.gold)
    local input = UI.Track(parent, CreateFrame("EditBox", nil, parent, "InputBoxTemplate"))
    input:SetSize(math.min(500, width - 120), 24)
    input:SetAutoFocus(false)
    input:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
    input:SetText(tostring(key or ""))
    local open = UI.Track(parent, UI.CreateButton(nil, parent, "Open", 74, 24))
    open:SetPoint("LEFT", input, "RIGHT", 10, 0)
    UI.SetButtonAccent(open, "selected")
    local function openConfidence()
        input:ClearFocus()
        local value = input:GetText()
        Addon:NavigateToRoute("tools.confidence", {
            kind = kind,
            key = value,
            playerName = kind == "player" and value or nil,
            itemValue = kind == "item" and value or nil,
            encounterId = kind == "boss" and params.encounterId or nil,
        }, { replace = true })
    end
    input:SetScript("OnEnterPressed", openConfidence)
    open:SetScript("OnClick", openConfidence)
    y = y - 48

    for _, row in ipairs(self.GetDataConfidenceRows and self:GetDataConfidenceRows(kind, key, 80) or {}) do
        y = addItemCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, row.itemId and 76 or 66)
    end
    frame.scrollChild:SetHeight(math.max(1800, math.abs(y) + 80))
end

function Addon:ShowPresetExchangeInFrame(options)
    options = options or {}
    local params = options.routeParams or {}
    local kind = tostring(params.kind or "all"):lower()
    local raidId = params.raidId or (self.GetCurrentRaidId and self:GetCurrentRaidId() or nil) or (self.profile and self.profile.raidNightPlan and self.profile.raidNightPlan.raidId) or (self.raidOrder and self.raidOrder[1])
    local encounterId = params.encounterId
    local frame, parent, y = self:BeginMainTab("presets", "Import/Export Presets", 2100, self:MainRouteOptions("tools.presets", options, { kind = kind, raidId = raidId, encounterId = encounterId }))
    local width = contentWidth(parent)

    local x = 0
    for _, presetKind in ipairs({
        { "All", "all", 62 },
        { "Plan", "plan", 70 },
        { "Assignments", "assignments", 112 },
        { "Validation", "validation", 96 },
        { "Notes", "notes", 72 },
    }) do
        x, y = addWrappedButton(parent, presetKind[1], x, y, presetKind[3], function()
            Addon:NavigateToRoute("tools.presets", { kind = presetKind[2], raidId = raidId, encounterId = encounterId }, { replace = true })
        end, kind == presetKind[2] and "selected" or "expanded")
    end
    y = y - 38

    x = 0
    for _, candidateRaidId in ipairs(self.raidOrder or {}) do
        local raid = self.raids and self.raids[candidateRaidId]
        x, y = addWrappedButton(parent, raid and (raid.shortName or raid.name) or candidateRaidId, x, y, 108, function()
            Addon:NavigateToRoute("tools.presets", { kind = kind, raidId = candidateRaidId }, { replace = true })
        end, candidateRaidId == raidId and "selected" or "expanded")
    end
    y = y - 42

    for _, row in ipairs(self.GetPresetExchangeRows and self:GetPresetExchangeRows(kind, raidId, encounterId) or {}) do
        y = addCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, 62)
    end
    y = y - 8

    local export = self.ExportPreset and self:ExportPreset(kind, raidId, encounterId) or ""
    y = addLine(parent, "Export", y, "GameFontNormal", UI.Theme.gold)
    local exportBox = UI.Track(parent, CreateFrame("EditBox", nil, parent, "InputBoxTemplate"))
    exportBox:SetSize(math.min(620, width - 120), 24)
    exportBox:SetAutoFocus(false)
    exportBox:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
    exportBox:SetText(tostring(export or ""))
    local print = UI.Track(parent, UI.CreateButton(nil, parent, "Print", 74, 24))
    print:SetPoint("LEFT", exportBox, "RIGHT", 10, 0)
    UI.SetButtonAccent(print, "expanded")
    print:SetScript("OnClick", function()
        Addon:Print(tostring(export or ""))
    end)
    y = y - 48

    y = addLine(parent, "Import", y, "GameFontNormal", UI.Theme.gold)
    local importBox = UI.Track(parent, CreateFrame("EditBox", nil, parent, "InputBoxTemplate"))
    importBox:SetSize(math.min(620, width - 120), 24)
    importBox:SetAutoFocus(false)
    importBox:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
    local import = UI.Track(parent, UI.CreateButton(nil, parent, "Import", 74, 24))
    import:SetPoint("LEFT", importBox, "RIGHT", 10, 0)
    UI.SetButtonAccent(import, "selected")
    import:SetScript("OnClick", function()
        local ok, message = Addon:ImportPreset(importBox:GetText())
        Addon:Print(message)
        if ok then
            Addon:NavigateToRoute("tools.presets", { kind = kind, raidId = raidId, encounterId = encounterId }, { replace = true })
        end
    end)
    y = y - 44
    y = addLine(parent, "Use presets for repeatable officer setup. Use Saved Data Backup only when exporting private player memory.", y, "GameFontHighlightSmall", UI.Theme.textMuted)
    frame.scrollChild:SetHeight(math.max(2100, math.abs(y) + 80))
end

function Addon:ShowRaidNightChecklistAutomationInFrame(encounter, options)
    encounter = resolveEncounter(self, encounter)
    local frame, parent, y = self:BeginMainTab("checklist", "Raid Night Checklist", 1800, self:MainRouteOptions("tools.checklist", options, encounter and { encounterId = encounter.id } or nil))
    local x = 0
    x, y = addWrappedButton(parent, "Scan Roster", x, y, 112, function()
        if Addon.RecordRaidMemoryRoster then
            Addon:RecordRaidMemoryRoster("raid checklist")
        end
        Addon:NavigateToRoute("tools.checklist", encounter and { encounterId = encounter.id } or nil, { replace = true })
    end, "selected")
    x, y = addWrappedButton(parent, "Resolve Cache", x, y, 118, function()
        if Addon.ResolveItemCacheNow then
            Addon:ResolveItemCacheNow(1200)
        end
        Addon:NavigateToRoute("tools.checklist", encounter and { encounterId = encounter.id } or nil, { replace = true })
    end, "expanded")
    x, y = addWrappedButton(parent, "Readiness", x, y, 102, function()
        Addon:NavigateToRoute("tools.readiness", encounter and { encounterId = encounter.id } or nil)
    end, "selected")
    x, y = addWrappedButton(parent, "Command", x, y, 96, function()
        Addon:NavigateToRoute("tools.commandmode", encounter and { encounterId = encounter.id } or nil)
    end, "expanded")
    x, y = addWrappedButton(parent, "Pre-Pull", x, y, 92, function()
        Addon:NavigateToRoute("tools.prepull", encounter and { encounterId = encounter.id } or nil)
    end, "selected")
    y = y - 42
    for _, row in ipairs(self.GetRaidNightChecklistRows and self:GetRaidNightChecklistRows(encounter) or {}) do
        y = addCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, 66)
    end
    frame.scrollChild:SetHeight(math.max(1800, math.abs(y) + 80))
end

function Addon:ShowLiveOpsBoardInFrame(encounter, options)
    options = options or {}
    local params = options.routeParams or {}
    encounter = resolveEncounter(self, encounter)
    local routeParams = encounter and { encounterId = encounter.id } or (params.raidId and { raidId = params.raidId } or nil)
    local frame, parent, y = self:BeginMainTab("opsboard", "Live Ops Board", 2200, self:MainRouteOptions("tools.opsboard", options, routeParams))
    local x = 0
    x, y = addWrappedButton(parent, "Scan", x, y, 72, function()
        if Addon.RecordRaidMemoryRoster then
            Addon:RecordRaidMemoryRoster("ops board")
        end
        Addon:NavigateToRoute("tools.opsboard", routeParams, { replace = true })
    end, "selected")
    x, y = addWrappedButton(parent, "Checklist", x, y, 94, function()
        Addon:NavigateToRoute("tools.checklist", encounter and { encounterId = encounter.id } or nil)
    end, "selected")
    x, y = addWrappedButton(parent, "Loot Session", x, y, 122, function()
        Addon:NavigateToRoute("tools.lootsession")
    end, "expanded")
    x, y = addWrappedButton(parent, "Notifications", x, y, 118, function()
        Addon:NavigateToRoute("tools.notifications")
    end, "muted")
    y = y - 42
    for _, row in ipairs(self.GetLiveOpsBoardRows and self:GetLiveOpsBoardRows(encounter, params.raidId) or {}) do
        y = addItemCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, row.itemId and 76 or 66)
    end
    frame.scrollChild:SetHeight(math.max(2200, math.abs(y) + 80))
end

function Addon:ShowAssignmentAccountabilityInFrame(encounter, options)
    encounter = resolveEncounter(self, encounter)
    local frame, parent, y = self:BeginMainTab("assignaccount", "Assignment Accountability", 2200, self:MainRouteOptions("tools.assignaccount", options, encounter and { encounterId = encounter.id } or nil))
    local x = 0
    x, y = addWrappedButton(parent, "Assignments", x, y, 112, function()
        Addon:NavigateToRoute("tools.assignments", encounter and { encounterId = encounter.id } or nil)
    end, "selected")
    x, y = addWrappedButton(parent, "Autofill", x, y, 86, function()
        Addon:NavigateToRoute("tools.autofill", encounter and { encounterId = encounter.id } or nil)
    end, "expanded")
    x, y = addWrappedButton(parent, "Pull Replay", x, y, 110, function()
        Addon:NavigateToRoute("tools.pullreplay", encounter and { encounterId = encounter.id } or nil)
    end, "danger")
    y = y - 42
    for _, row in ipairs(self.GetAssignmentAccountabilityRows and self:GetAssignmentAccountabilityRows(encounter, 100) or {}) do
        y = addCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, 68)
    end
    frame.scrollChild:SetHeight(math.max(2200, math.abs(y) + 80))
end

function Addon:ShowLootCouncilSessionModeInFrame(options)
    options = options or {}
    local params = options.routeParams or {}
    local itemValue = params.itemValue or params.itemId or ""
    local frame, parent, y = self:BeginMainTab("lootsession", "Loot Council Session", 2400, self:MainRouteOptions("tools.lootsession", options, itemValue ~= "" and { itemValue = itemValue, itemId = params.itemId } or nil))
    local x = 0
    x, y = addWrappedButton(parent, "Who Needs", x, y, 102, function()
        Addon:NavigateToRoute("tools.whoneeds", itemValue ~= "" and { itemValue = itemValue, itemId = params.itemId } or nil)
    end, "selected")
    x, y = addWrappedButton(parent, "Loot Browser", x, y, 116, function()
        Addon:NavigateToRoute("tools.lootbrowser")
    end, "expanded")
    x, y = addWrappedButton(parent, "Council Board", x, y, 122, function()
        Addon:NavigateToRoute("memory.council")
    end, "expanded")
    y = y - 42
    y = addItemSearch(parent, y, "tools.lootsession", itemValue)
    for index, row in ipairs(self.GetLootCouncilSessionRows and self:GetLootCouncilSessionRows(itemValue, 80) or {}) do
        y = addItemCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, index == 1 and 84 or 74)
    end
    frame.scrollChild:SetHeight(math.max(2400, math.abs(y) + 80))
end

function Addon:ShowStandbyFairnessInFrame(options)
    options = options or {}
    local params = options.routeParams or {}
    local playerName = params.playerName or ""
    local frame, parent, y = self:BeginMainTab("standby", "Standby Fairness", 1800, self:MainRouteOptions("tools.standby", options, playerName ~= "" and { playerName = playerName } or nil))
    local width = contentWidth(parent)
    y = addLine(parent, "Standby Player", y, "GameFontNormal", UI.Theme.gold)
    local input = UI.Track(parent, CreateFrame("EditBox", nil, parent, "InputBoxTemplate"))
    input:SetSize(math.min(250, width - 360), 24)
    input:SetAutoFocus(false)
    input:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
    input:SetText(tostring(playerName or ""))
    local note = UI.Track(parent, CreateFrame("EditBox", nil, parent, "InputBoxTemplate"))
    note:SetSize(math.min(280, width - 350), 24)
    note:SetAutoFocus(false)
    note:SetPoint("LEFT", input, "RIGHT", 10, 0)
    local mark = UI.Track(parent, UI.CreateButton(nil, parent, "Mark", 70, 24))
    mark:SetPoint("LEFT", note, "RIGHT", 10, 0)
    UI.SetButtonAccent(mark, "selected")
    mark:SetScript("OnClick", function()
        local ok, message = Addon:SetStandbyPlayer(input:GetText(), note:GetText())
        Addon:Print(message)
        if ok then
            Addon:NavigateToRoute("tools.standby", { playerName = input:GetText() }, { replace = true })
        end
    end)
    y = y - 44
    local x = 0
    x, y = addWrappedButton(parent, "Clear Player", x, y, 112, function()
        local ok, message = Addon:ClearStandbyPlayer(input:GetText())
        Addon:Print(message)
        Addon:NavigateToRoute("tools.standby", nil, { replace = true })
    end, "muted")
    x, y = addWrappedButton(parent, "Clear All", x, y, 88, function()
        local ok, message = Addon:ClearStandbyPlayer("all")
        Addon:Print(message)
        Addon:NavigateToRoute("tools.standby", nil, { replace = true })
    end, "danger")
    x, y = addWrappedButton(parent, "Attendance", x, y, 104, function()
        Addon:NavigateToRoute("memory.attendance")
    end, "expanded")
    y = y - 42
    for _, row in ipairs(self.GetStandbyFairnessRows and self:GetStandbyFairnessRows(80) or {}) do
        y = addCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, 66)
    end
    frame.scrollChild:SetHeight(math.max(1800, math.abs(y) + 80))
end

function Addon:ShowProgressionWeaknessDashboardInFrame(options)
    options = options or {}
    local params = options.routeParams or {}
    local raidId = params.raidId or (self.GetCurrentRaidId and self:GetCurrentRaidId() or nil) or (self.raidOrder and self.raidOrder[1])
    local frame, parent, y = self:BeginMainTab("weakness", "Progression Weakness", 2600, self:MainRouteOptions("tools.weakness", options, { raidId = raidId }))
    local x = 0
    for _, candidateRaidId in ipairs(self.raidOrder or {}) do
        local raid = self.raids and self.raids[candidateRaidId]
        x, y = addWrappedButton(parent, raid and (raid.shortName or raid.name) or candidateRaidId, x, y, 108, function()
            Addon:NavigateToRoute("tools.weakness", { raidId = candidateRaidId }, { replace = true })
        end, candidateRaidId == raidId and "selected" or "expanded")
    end
    y = y - 42
    for _, row in ipairs(self.GetProgressionWeaknessRows and self:GetProgressionWeaknessRows(raidId, 100) or {}) do
        y = addCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, 68)
    end
    frame.scrollChild:SetHeight(math.max(2600, math.abs(y) + 80))
end

function Addon:ShowRoleOnePagerInFrame(encounter, options)
    options = options or {}
    local params = options.routeParams or {}
    encounter = resolveEncounter(self, encounter)
    local role = params.role or (self:GetSetting("mainRole") or "auto")
    local frame, parent, y = self:BeginMainTab("rolepager", "Role One-Pager", 2200, self:MainRouteOptions("tools.rolepager", options, encounter and { encounterId = encounter.id, role = role } or { role = role }))
    local x = 0
    for _, roleId in ipairs({ "tank", "healer", "melee", "ranged", "special" }) do
        x, y = addWrappedButton(parent, roleId:gsub("^%l", string.upper), x, y, 86, function()
            Addon:NavigateToRoute("tools.rolepager", encounter and { encounterId = encounter.id, role = roleId } or { role = roleId }, { replace = true })
        end, role == roleId and "selected" or "expanded")
    end
    y = y - 42
    for _, row in ipairs(self.GetRoleOnePagerRows and self:GetRoleOnePagerRows(encounter, role, 90) or {}) do
        y = addCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, 68)
    end
    frame.scrollChild:SetHeight(math.max(2200, math.abs(y) + 80))
end

function Addon:ShowRaidStartAutoScanInFrame(options)
    local frame, parent, y = self:BeginMainTab("autoscan", "Raid Start Auto-Scan", 1400, self:MainRouteOptions("tools.autoscan", options))
    local enabled = self:GetSetting("autoRaidStartScan") ~= false
    local x = 0
    x, y = addWrappedButton(parent, enabled and "Disable" or "Enable", x, y, 92, function()
        Addon:SetSetting("autoRaidStartScan", not enabled)
        Addon:NavigateToRoute("tools.autoscan", nil, { replace = true })
    end, enabled and "danger" or "selected")
    x, y = addWrappedButton(parent, "Scan Now", x, y, 96, function()
        local ok, message = Addon:RunRaidStartAutoScan("manual")
        Addon:Print(message)
        Addon:NavigateToRoute("tools.autoscan", nil, { replace = true })
    end, "selected")
    x, y = addWrappedButton(parent, "Ops Board", x, y, 100, function()
        Addon:NavigateToRoute("tools.opsboard")
    end, "expanded")
    y = y - 42
    for _, row in ipairs(self.GetRaidStartAutoScanRows and self:GetRaidStartAutoScanRows() or {}) do
        y = addCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, 66)
    end
    frame.scrollChild:SetHeight(math.max(1400, math.abs(y) + 80))
end

function Addon:ShowWishlistCoverageInFrame(options)
    options = options or {}
    local params = options.routeParams or {}
    local raidId = params.raidId or (self.GetCurrentRaidId and self:GetCurrentRaidId() or nil) or (self.raidOrder and self.raidOrder[1])
    local frame, parent, y = self:BeginMainTab("wishlistcoverage", "Wishlist Coverage", 2800, self:MainRouteOptions("tools.wishlistcoverage", options, { raidId = raidId }))
    local x = 0
    for _, candidateRaidId in ipairs(self.raidOrder or {}) do
        local raid = self.raids and self.raids[candidateRaidId]
        x, y = addWrappedButton(parent, raid and (raid.shortName or raid.name) or candidateRaidId, x, y, 108, function()
            Addon:NavigateToRoute("tools.wishlistcoverage", { raidId = candidateRaidId }, { replace = true })
        end, candidateRaidId == raidId and "selected" or "expanded")
    end
    y = y - 42
    for _, row in ipairs(self.GetWishlistCoverageRows and self:GetWishlistCoverageRows(raidId, 120) or {}) do
        y = addItemCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, row.itemId and 74 or 66)
    end
    frame.scrollChild:SetHeight(math.max(2800, math.abs(y) + 80))
end

function Addon:ShowOfficerNoteSurfaceInFrame(options)
    local frame, parent, y = self:BeginMainTab("notesurface", "Officer Notes Everywhere", 1900, self:MainRouteOptions("tools.notesurface", options))
    local x = 0
    x, y = addWrappedButton(parent, "Add Note", x, y, 86, function()
        Addon:NavigateToRoute("tools.officernotes")
    end, "selected")
    x, y = addWrappedButton(parent, "Warnings", x, y, 92, function()
        Addon:NavigateToRoute("tools.risk")
    end, "danger")
    y = y - 42
    for _, row in ipairs(self.GetOfficerNoteSurfaceRows and self:GetOfficerNoteSurfaceRows(80) or {}) do
        y = addCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, 66)
    end
    frame.scrollChild:SetHeight(math.max(1900, math.abs(y) + 80))
end

function Addon:ShowEncounterQAModeInFrame(encounter, options)
    options = options or {}
    local params = options.routeParams or {}
    encounter = resolveEncounter(self, encounter)
    local raidId = params.raidId or (encounter and encounter.raidId) or (self.GetCurrentRaidId and self:GetCurrentRaidId() or nil) or (self.raidOrder and self.raidOrder[1])
    local frame, parent, y = self:BeginMainTab("encounterqa", "Encounter QA Mode", 2800, self:MainRouteOptions("tools.encounterqa", options, encounter and { encounterId = encounter.id, raidId = raidId } or { raidId = raidId }))
    local x = 0
    for _, candidateRaidId in ipairs(self.raidOrder or {}) do
        local raid = self.raids and self.raids[candidateRaidId]
        x, y = addWrappedButton(parent, raid and (raid.shortName or raid.name) or candidateRaidId, x, y, 108, function()
            Addon:NavigateToRoute("tools.encounterqa", { raidId = candidateRaidId }, { replace = true })
        end, candidateRaidId == raidId and "selected" or "expanded")
    end
    y = y - 42
    for _, row in ipairs(self.GetEncounterQARows and self:GetEncounterQARows(raidId, encounter, 120) or {}) do
        y = addCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, 68)
    end
    frame.scrollChild:SetHeight(math.max(2800, math.abs(y) + 80))
end

function Addon:ShowRaidRecapScorecardInFrame(options)
    options = options or {}
    local params = options.routeParams or {}
    local frame, parent, y = self:BeginMainTab("scorecard", "Raid Recap Scorecard", 2600, self:MainRouteOptions("tools.scorecard", options, { sessionId = params.sessionId }))
    local x = 0
    x, y = addWrappedButton(parent, "Recorded Raids", x, y, 124, function()
        Addon:NavigateToRoute("memory.sessions")
    end, "expanded")
    x, y = addWrappedButton(parent, "Post Report", x, y, 108, function()
        Addon:NavigateToRoute("tools.postreport", params.sessionId and { sessionId = params.sessionId } or nil)
    end, "selected")
    x, y = addWrappedButton(parent, "Post Coach", x, y, 108, function()
        Addon:NavigateToRoute("tools.postraid", params.sessionId and { sessionId = params.sessionId } or nil)
    end, "danger")
    y = y - 42
    for _, row in ipairs(self.GetRaidRecapScorecardRows and self:GetRaidRecapScorecardRows(params.sessionId, 120) or {}) do
        y = addItemCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, row.itemId and 74 or 66)
    end
    frame.scrollChild:SetHeight(math.max(2600, math.abs(y) + 80))
end

function Addon:ShowNotificationRulesInFrame(options)
    local frame, parent, y = self:BeginMainTab("notifications", "Notification Rules", 1700, self:MainRouteOptions("tools.notifications", options))
    local width = contentWidth(parent)
    for _, row in ipairs(self.GetNotificationRuleRows and self:GetNotificationRuleRows() or {}) do
        local card = UI.Track(parent, UI.CreateCard(nil, parent, width, 66, nil, row.state))
        card:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
        local title = UI.CreateText(card, tostring(row.label), "GameFontNormal", width - 130, "LEFT")
        title:SetPoint("TOPLEFT", card, "TOPLEFT", 14, -10)
        title:SetTextColor(UI.Theme.gold.r, UI.Theme.gold.g, UI.Theme.gold.b, 1)
        local detail = UI.CreateText(card, tostring(row.detail or ""), "GameFontHighlightSmall", width - 130, "LEFT")
        detail:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -6)
        detail:SetTextColor(UI.Theme.textMuted.r, UI.Theme.textMuted.g, UI.Theme.textMuted.b, 1)
        if row.ruleId then
            local toggle = UI.Track(card, UI.CreateButton(nil, card, row.state == "muted" and "Enable" or "Disable", 82, 24))
            toggle:SetPoint("TOPRIGHT", card, "TOPRIGHT", -12, -20)
            UI.SetButtonAccent(toggle, row.state == "muted" and "selected" or "danger")
            toggle:SetScript("OnClick", function()
                local ok, message = Addon:SetNotificationRule(row.ruleId, row.state == "muted")
                Addon:Print(message)
                Addon:NavigateToRoute("tools.notifications", nil, { replace = true })
            end)
        end
        y = y - 76
    end
    frame.scrollChild:SetHeight(math.max(1700, math.abs(y) + 80))
end

function Addon:ShowReadyCheckMemoryInFrame(options)
    local frame, parent, y = self:BeginMainTab("readymemory", "Ready Check Memory", 2000, self:MainRouteOptions("tools.readymemory", options))
    local x = 0
    x, y = addWrappedButton(parent, "Scan Roster", x, y, 104, function()
        if Addon.RecordRaidMemoryRoster then
            Addon:RecordRaidMemoryRoster("ready memory")
        end
        Addon:NavigateToRoute("tools.readymemory", nil, { replace = true })
    end, "selected")
    x, y = addWrappedButton(parent, "Ops Board", x, y, 96, function()
        Addon:NavigateToRoute("tools.opsboard")
    end, "expanded")
    y = y - 42
    for _, row in ipairs(self.GetReadyCheckMemoryRows and self:GetReadyCheckMemoryRows(100) or {}) do
        y = addCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, 66)
    end
    frame.scrollChild:SetHeight(math.max(2000, math.abs(y) + 80))
end

function Addon:ShowBuffComplianceHistoryInFrame(encounter, options)
    encounter = resolveEncounter(self, encounter)
    local frame, parent, y = self:BeginMainTab("buffhistory", "Buff Compliance", 2200, self:MainRouteOptions("tools.buffhistory", options, encounter and { encounterId = encounter.id } or nil))
    local x = 0
    x, y = addWrappedButton(parent, "Scan Now", x, y, 96, function()
        local ok, message = Addon:RecordBuffComplianceSnapshot("manual", encounter)
        Addon:Print(message)
        Addon:NavigateToRoute("tools.buffhistory", encounter and { encounterId = encounter.id } or nil, { replace = true })
    end, "selected")
    x, y = addWrappedButton(parent, "Readiness", x, y, 96, function()
        Addon:NavigateToRoute("tools.readiness", encounter and { encounterId = encounter.id } or nil)
    end, "expanded")
    y = y - 42
    for _, row in ipairs(self.GetBuffComplianceRows and self:GetBuffComplianceRows(110) or {}) do
        y = addCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, 66)
    end
    frame.scrollChild:SetHeight(math.max(2200, math.abs(y) + 80))
end

function Addon:ShowDeathChainAnalyzerInFrame(options)
    options = options or {}
    local params = options.routeParams or {}
    local playerName = params.playerName or ""
    local frame, parent, y = self:BeginMainTab("deathchain", "Death Chain Analyzer", 2400, self:MainRouteOptions("tools.deathchain", options, playerName ~= "" and { playerName = playerName } or nil))
    local width = contentWidth(parent)
    local input = UI.Track(parent, CreateFrame("EditBox", nil, parent, "InputBoxTemplate"))
    input:SetSize(math.min(260, width - 100), 24)
    input:SetAutoFocus(false)
    input:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
    input:SetText(playerName)
    local search = UI.Track(parent, UI.CreateButton(nil, parent, "Filter", 72, 24))
    search:SetPoint("LEFT", input, "RIGHT", 10, 0)
    UI.SetButtonAccent(search, "selected")
    search:SetScript("OnClick", function()
        Addon:NavigateToRoute("tools.deathchain", input:GetText() ~= "" and { playerName = input:GetText() } or nil, { replace = true })
    end)
    y = y - 44
    for _, row in ipairs(self.GetDeathChainAnalyzerRows and self:GetDeathChainAnalyzerRows(playerName, 120) or {}) do
        y = addCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, row.label and row.label:find("^  ") and 56 or 68)
    end
    frame.scrollChild:SetHeight(math.max(2400, math.abs(y) + 80))
end

function Addon:ShowCooldownLedgerInFrame(encounter, options)
    encounter = resolveEncounter(self, encounter)
    local frame, parent, y = self:BeginMainTab("cooldowns", "Cooldown Ledger", 2300, self:MainRouteOptions("tools.cooldowns", options, encounter and { encounterId = encounter.id } or nil))
    local width = contentWidth(parent)
    local label = UI.Track(parent, CreateFrame("EditBox", nil, parent, "InputBoxTemplate"))
    label:SetSize(math.min(230, width - 360), 24)
    label:SetAutoFocus(false)
    label:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
    label:SetText("")
    local note = UI.Track(parent, CreateFrame("EditBox", nil, parent, "InputBoxTemplate"))
    note:SetSize(math.min(270, width - 350), 24)
    note:SetAutoFocus(false)
    note:SetPoint("LEFT", label, "RIGHT", 10, 0)
    local add = UI.Track(parent, UI.CreateButton(nil, parent, "Add Plan", 86, 24))
    add:SetPoint("LEFT", note, "RIGHT", 10, 0)
    UI.SetButtonAccent(add, encounter and "selected" or "muted")
    add:SetScript("OnClick", function()
        local ok, message = Addon:SetCooldownPlan(encounter, label:GetText(), note:GetText())
        Addon:Print(message)
        if ok then
            Addon:NavigateToRoute("tools.cooldowns", encounter and { encounterId = encounter.id } or nil, { replace = true })
        end
    end)
    y = y - 44
    for _, row in ipairs(self.GetCooldownLedgerRows and self:GetCooldownLedgerRows(encounter, 110) or {}) do
        y = addCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, 66)
    end
    frame.scrollChild:SetHeight(math.max(2300, math.abs(y) + 80))
end

function Addon:ShowTrashRouteCoachInFrame(options)
    options = options or {}
    local params = options.routeParams or {}
    local raidId = params.raidId or (self.GetCurrentRaidId and self:GetCurrentRaidId() or nil) or (self.raidOrder and self.raidOrder[1])
    local frame, parent, y = self:BeginMainTab("trashroute", "Trash Route Coach", 2200, self:MainRouteOptions("tools.trashroute", options, raidId and { raidId = raidId } or nil))
    local x = 0
    for _, candidateRaidId in ipairs(self.raidOrder or {}) do
        local raid = self.raids and self.raids[candidateRaidId]
        x, y = addWrappedButton(parent, raid and (raid.shortName or raid.name) or candidateRaidId, x, y, 108, function()
            Addon:NavigateToRoute("tools.trashroute", { raidId = candidateRaidId }, { replace = true })
        end, candidateRaidId == raidId and "selected" or "expanded")
    end
    y = y - 42
    for _, row in ipairs(self.GetTrashRouteRows and self:GetTrashRouteRows(raidId, 90) or {}) do
        y = addCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, 68)
    end
    frame.scrollChild:SetHeight(math.max(2200, math.abs(y) + 80))
end

function Addon:ShowPullDisciplineInFrame(options)
    local frame, parent, y = self:BeginMainTab("pulldiscipline", "Pull Discipline", 2200, self:MainRouteOptions("tools.pulldiscipline", options))
    local width = contentWidth(parent)
    local note = UI.Track(parent, CreateFrame("EditBox", nil, parent, "InputBoxTemplate"))
    note:SetSize(math.min(280, width - 210), 24)
    note:SetAutoFocus(false)
    note:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
    local start = UI.Track(parent, UI.CreateButton(nil, parent, "Start Break", 104, 24))
    start:SetPoint("LEFT", note, "RIGHT", 10, 0)
    UI.SetButtonAccent(start, "selected")
    start:SetScript("OnClick", function()
        local ok, message = Addon:StartBreakTimer(note:GetText())
        Addon:Print(message)
        Addon:NavigateToRoute("tools.pulldiscipline", nil, { replace = true })
    end)
    local finish = UI.Track(parent, UI.CreateButton(nil, parent, "End Break", 92, 24))
    finish:SetPoint("LEFT", start, "RIGHT", 8, 0)
    UI.SetButtonAccent(finish, "danger")
    finish:SetScript("OnClick", function()
        local ok, message = Addon:EndBreakTimer()
        Addon:Print(message)
        Addon:NavigateToRoute("tools.pulldiscipline", nil, { replace = true })
    end)
    y = y - 44
    for _, row in ipairs(self.GetPullDisciplineRows and self:GetPullDisciplineRows(100) or {}) do
        y = addCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, 66)
    end
    frame.scrollChild:SetHeight(math.max(2200, math.abs(y) + 80))
end

function Addon:ShowStrategyApprovalInFrame(options)
    options = options or {}
    local params = options.routeParams or {}
    local raidId = params.raidId or (self.GetCurrentRaidId and self:GetCurrentRaidId() or nil) or (self.raidOrder and self.raidOrder[1])
    local frame, parent, y = self:BeginMainTab("strategyapproval", "Strategy Approval", 2200, self:MainRouteOptions("tools.strategyapproval", options, raidId and { raidId = raidId } or nil))
    local x = 0
    for _, candidateRaidId in ipairs(self.raidOrder or {}) do
        local raid = self.raids and self.raids[candidateRaidId]
        x, y = addWrappedButton(parent, raid and (raid.shortName or raid.name) or candidateRaidId, x, y, 108, function()
            Addon:NavigateToRoute("tools.strategyapproval", { raidId = candidateRaidId }, { replace = true })
        end, candidateRaidId == raidId and "selected" or "expanded")
    end
    y = y - 36
    local width = contentWidth(parent)
    local note = UI.Track(parent, CreateFrame("EditBox", nil, parent, "InputBoxTemplate"))
    note:SetSize(math.min(360, width - 130), 24)
    note:SetAutoFocus(false)
    note:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
    local approve = UI.Track(parent, UI.CreateButton(nil, parent, "Approve", 92, 24))
    approve:SetPoint("LEFT", note, "RIGHT", 10, 0)
    UI.SetButtonAccent(approve, "selected")
    approve:SetScript("OnClick", function()
        local ok, message = Addon:ApproveStrategySnapshot(raidId, note:GetText())
        Addon:Print(message)
        Addon:NavigateToRoute("tools.strategyapproval", raidId and { raidId = raidId } or nil, { replace = true })
    end)
    y = y - 44
    for _, row in ipairs(self.GetStrategyApprovalRows and self:GetStrategyApprovalRows(raidId, 80) or {}) do
        y = addCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, 66)
    end
    frame.scrollChild:SetHeight(math.max(2200, math.abs(y) + 80))
end

function Addon:ShowSignupForecastInFrame(options)
    options = options or {}
    local params = options.routeParams or {}
    local raidId = params.raidId or (self.GetCurrentRaidId and self:GetCurrentRaidId() or nil) or (self.raidOrder and self.raidOrder[1])
    local memory = self.profile and self.profile.raidMemory or {}
    local forecast = memory.signupForecast or {}
    local frame, parent, y = self:BeginMainTab("signupforecast", "Signup Forecast", 2600, self:MainRouteOptions("tools.signupforecast", options, raidId and { raidId = raidId } or nil))
    local width = contentWidth(parent)
    local input = UI.Track(parent, CreateFrame("EditBox", nil, parent, "InputBoxTemplate"))
    input:SetSize(math.min(460, width - 170), 24)
    input:SetAutoFocus(false)
    input:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
    input:SetText(tostring(forecast.text or ""))
    local save = UI.Track(parent, UI.CreateButton(nil, parent, "Save List", 86, 24))
    save:SetPoint("LEFT", input, "RIGHT", 10, 0)
    UI.SetButtonAccent(save, "selected")
    save:SetScript("OnClick", function()
        local ok, message = Addon:SaveSignupForecastText(input:GetText())
        Addon:Print(message)
        Addon:NavigateToRoute("tools.signupforecast", raidId and { raidId = raidId } or nil, { replace = true })
    end)
    y = y - 44
    local x = 0
    for _, candidateRaidId in ipairs(self.raidOrder or {}) do
        local raid = self.raids and self.raids[candidateRaidId]
        x, y = addWrappedButton(parent, raid and (raid.shortName or raid.name) or candidateRaidId, x, y, 108, function()
            Addon:NavigateToRoute("tools.signupforecast", { raidId = candidateRaidId }, { replace = true })
        end, candidateRaidId == raidId and "selected" or "expanded")
    end
    y = y - 42
    for _, row in ipairs(self.GetSignupForecastRows and self:GetSignupForecastRows(raidId, 120) or {}) do
        y = addCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, 66)
    end
    frame.scrollChild:SetHeight(math.max(2600, math.abs(y) + 80))
end

function Addon:ShowPlayerImprovementTimelineInFrame(options)
    options = options or {}
    local params = options.routeParams or {}
    local playerName = params.playerName or (UnitName and UnitName("player") or "")
    local frame, parent, y = self:BeginMainTab("improvement", "Player Improvement", 2300, self:MainRouteOptions("tools.improvement", options, playerName ~= "" and { playerName = playerName } or nil))
    local width = contentWidth(parent)
    local input = UI.Track(parent, CreateFrame("EditBox", nil, parent, "InputBoxTemplate"))
    input:SetSize(math.min(260, width - 110), 24)
    input:SetAutoFocus(false)
    input:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
    input:SetText(playerName)
    local open = UI.Track(parent, UI.CreateButton(nil, parent, "Open", 72, 24))
    open:SetPoint("LEFT", input, "RIGHT", 10, 0)
    UI.SetButtonAccent(open, "selected")
    open:SetScript("OnClick", function()
        Addon:NavigateToRoute("tools.improvement", input:GetText() ~= "" and { playerName = input:GetText() } or nil, { replace = true })
    end)
    y = y - 44
    for _, row in ipairs(self.GetPlayerImprovementTimelineRows and self:GetPlayerImprovementTimelineRows(playerName, 100) or {}) do
        y = addCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, 66)
    end
    frame.scrollChild:SetHeight(math.max(2300, math.abs(y) + 80))
end

function Addon:ShowBossFarmStatusInFrame(encounter, options)
    options = options or {}
    local params = options.routeParams or {}
    encounter = resolveEncounter(self, encounter)
    local raidId = params.raidId or (encounter and encounter.raidId) or (self.GetCurrentRaidId and self:GetCurrentRaidId() or nil) or (self.raidOrder and self.raidOrder[1])
    local frame, parent, y = self:BeginMainTab("farmstatus", "Boss Farm Status", 2400, self:MainRouteOptions("tools.farmstatus", options, encounter and { encounterId = encounter.id, raidId = raidId } or { raidId = raidId }))
    local x = 0
    for _, status in ipairs({ "progression", "unstable", "farm", "skip" }) do
        x, y = addWrappedButton(parent, status:gsub("^%l", string.upper), x, y, 104, function()
            local ok, message = Addon:SetBossFarmStatus(encounter, status, "")
            Addon:Print(message)
            Addon:NavigateToRoute("tools.farmstatus", encounter and { encounterId = encounter.id, raidId = raidId } or { raidId = raidId }, { replace = true })
        end, encounter and "selected" or "muted")
    end
    y = y - 42
    for _, row in ipairs(self.GetBossFarmStatusRows and self:GetBossFarmStatusRows(raidId, 100) or {}) do
        y = addCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, 66)
    end
    frame.scrollChild:SetHeight(math.max(2400, math.abs(y) + 80))
end

function Addon:ShowLootEconomyInFrame(options)
    local frame, parent, y = self:BeginMainTab("looteconomy", "Loot Economy", 2600, self:MainRouteOptions("tools.looteconomy", options))
    local x = 0
    x, y = addWrappedButton(parent, "Council", x, y, 86, function()
        Addon:NavigateToRoute("memory.council")
    end, "selected")
    x, y = addWrappedButton(parent, "Who Needs", x, y, 98, function()
        Addon:NavigateToRoute("tools.whoneeds")
    end, "expanded")
    y = y - 42
    for _, row in ipairs(self.GetLootEconomyRows and self:GetLootEconomyRows(120) or {}) do
        y = addCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, 66)
    end
    frame.scrollChild:SetHeight(math.max(2600, math.abs(y) + 80))
end

function Addon:ShowBossQAChecklistInFrame(encounter, options)
    options = options or {}
    local params = options.routeParams or {}
    encounter = resolveEncounter(self, encounter)
    local raidId = params.raidId or (encounter and encounter.raidId) or (self.GetCurrentRaidId and self:GetCurrentRaidId() or nil) or (self.raidOrder and self.raidOrder[1])
    local frame, parent, y = self:BeginMainTab("bossqachecklist", "Boss QA Checklist", 3200, self:MainRouteOptions("tools.bossqachecklist", options, encounter and { encounterId = encounter.id, raidId = raidId } or { raidId = raidId }))
    local x = 0
    x, y = addWrappedButton(parent, "Encounter QA", x, y, 112, function()
        Addon:NavigateToRoute("tools.encounterqa", encounter and { encounterId = encounter.id, raidId = raidId } or { raidId = raidId })
    end, "selected")
    x, y = addWrappedButton(parent, "Data Editor", x, y, 104, function()
        Addon:NavigateToRoute("tools.dataeditor", encounter and { encounterId = encounter.id } or nil)
    end, encounter and "danger" or "muted")
    y = y - 42
    for _, row in ipairs(self.GetBossQAChecklistRows and self:GetBossQAChecklistRows(raidId, encounter, 160) or {}) do
        y = addCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, 66)
    end
    frame.scrollChild:SetHeight(math.max(3200, math.abs(y) + 80))
end

local function routeRaidId(addon, params)
    local raidId = params and params.raidId
    if raidId and raidId ~= "" then
        return raidId
    end
    raidId = addon.GetCurrentRaidId and addon:GetCurrentRaidId() or nil
    if raidId and raidId ~= "" then
        return raidId
    end
    raidId = addon.profile and addon.profile.raidNightPlan and addon.profile.raidNightPlan.raidId or nil
    if raidId and raidId ~= "" then
        return raidId
    end
    return addon.raidOrder and addon.raidOrder[1]
end

local function addRaidSwitchButtons(parent, y, routeId, raidId)
    local x = 0
    for _, candidateRaidId in ipairs(Addon.raidOrder or {}) do
        local raid = Addon.raids and Addon.raids[candidateRaidId]
        x, y = addWrappedButton(parent, raid and (raid.shortName or raid.name) or candidateRaidId, x, y, 108, function()
            Addon:NavigateToRoute(routeId, { raidId = candidateRaidId }, { replace = true })
        end, candidateRaidId == raidId and "selected" or "expanded")
    end
    return y - 42
end

function Addon:ShowUnifiedOfficerDashboardInFrame(encounter, options)
    options = options or {}
    local params = options.routeParams or {}
    encounter = resolveEncounter(self, encounter)
    local raidId = params.raidId or (encounter and encounter.raidId) or routeRaidId(self, params)
    local frame, parent, y = self:BeginMainTab("officerdashboard", "Officer Dashboard", 3200, self:MainRouteOptions("tools.officerdashboard", options, encounter and { encounterId = encounter.id, raidId = raidId } or { raidId = raidId }))
    local x = 0
    x, y = addWrappedButton(parent, "Smart TODO", x, y, 106, function()
        Addon:NavigateToRoute("tools.smarttodo", encounter and { encounterId = encounter.id, raidId = raidId } or { raidId = raidId })
    end, "danger")
    x, y = addWrappedButton(parent, "Gate", x, y, 68, function()
        Addon:NavigateToRoute("tools.confidencegate", encounter and { encounterId = encounter.id } or nil)
    end, encounter and "selected" or "muted")
    x, y = addWrappedButton(parent, "Timeline", x, y, 88, function()
        Addon:NavigateToRoute("tools.raidtimeline")
    end, "expanded")
    x, y = addWrappedButton(parent, "Pack v2", x, y, 88, function()
        Addon:NavigateToRoute("tools.officerpackv2", raidId and { raidId = raidId } or nil)
    end, "expanded")
    y = y - 42
    for _, row in ipairs(self.GetUnifiedOfficerDashboardRows and self:GetUnifiedOfficerDashboardRows(raidId, encounter, 120) or {}) do
        y = addItemCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, row.itemId and 74 or 66)
    end
    frame.scrollChild:SetHeight(math.max(3200, math.abs(y) + 80))
end

function Addon:ShowSmartTodoInFrame(encounter, options)
    options = options or {}
    local params = options.routeParams or {}
    encounter = resolveEncounter(self, encounter)
    local raidId = params.raidId or (encounter and encounter.raidId) or routeRaidId(self, params)
    local routeParams = encounter and { encounterId = encounter.id, raidId = raidId } or (raidId and { raidId = raidId } or nil)
    local frame, parent, y = self:BeginMainTab("smarttodo", "Smart TODO", 2600, self:MainRouteOptions("tools.smarttodo", options, routeParams))
    local x = 0
    x, y = addWrappedButton(parent, "Dashboard", x, y, 104, function()
        Addon:NavigateToRoute("tools.officerdashboard", encounter and { encounterId = encounter.id, raidId = raidId } or { raidId = raidId })
    end, "selected")
    x, y = addWrappedButton(parent, "Readiness", x, y, 104, function()
        Addon:NavigateToRoute("tools.readiness", encounter and { encounterId = encounter.id } or nil)
    end, encounter and "expanded" or "muted")
    x, y = addWrappedButton(parent, "QA", x, y, 54, function()
        Addon:NavigateToRoute("tools.bossqachecklist", encounter and { encounterId = encounter.id, raidId = raidId } or { raidId = raidId })
    end, "danger")
    y = y - 42
    local rows = self.GetSmartTodoRows and self:GetSmartTodoRows(raidId, encounter, 100) or {}
    rows, y = prepareActionRows(parent, y, "tools.smarttodo", routeParams, rows, options)
    for _, row in ipairs(rows) do
        y = addCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, 66)
    end
    frame.scrollChild:SetHeight(math.max(2600, math.abs(y) + 80))
end

function Addon:ShowRaidCompletenessInFrame(options)
    options = options or {}
    local params = options.routeParams or {}
    local raidId = routeRaidId(self, params)
    local frame, parent, y = self:BeginMainTab("raidcompleteness", "Raid Completeness", 2600, self:MainRouteOptions("tools.raidcompleteness", options, raidId and { raidId = raidId } or nil))
    y = addRaidSwitchButtons(parent, y, "tools.raidcompleteness", raidId)
    for _, row in ipairs(self.GetRaidCompletenessRows and self:GetRaidCompletenessRows(raidId, 80) or {}) do
        y = addCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, 66)
    end
    frame.scrollChild:SetHeight(math.max(2600, math.abs(y) + 80))
end

function Addon:ShowOfficerPackV2InFrame(options)
    options = options or {}
    local params = options.routeParams or {}
    local raidId = routeRaidId(self, params)
    local frame, parent, y = self:BeginMainTab("officerpackv2", "Officer Pack v2", 2600, self:MainRouteOptions("tools.officerpackv2", options, raidId and { raidId = raidId } or nil))
    local width = contentWidth(parent)
    y = addRaidSwitchButtons(parent, y, "tools.officerpackv2", raidId)
    for _, row in ipairs(self.GetOfficerPackV2Rows and self:GetOfficerPackV2Rows(raidId) or {}) do
        y = addCardRow(parent, row, y, nil, 66)
    end
    y = y - 8

    local export = self.ExportOfficerPackV2 and self:ExportOfficerPackV2(raidId) or ""
    y = addLine(parent, "Export", y, "GameFontNormal", UI.Theme.gold)
    local exportBox = UI.Track(parent, CreateFrame("EditBox", nil, parent, "InputBoxTemplate"))
    exportBox:SetSize(math.min(620, width - 120), 24)
    exportBox:SetAutoFocus(false)
    exportBox:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
    exportBox:SetText(tostring(export or ""))
    local print = UI.Track(parent, UI.CreateButton(nil, parent, "Print", 74, 24))
    print:SetPoint("LEFT", exportBox, "RIGHT", 10, 0)
    UI.SetButtonAccent(print, "expanded")
    print:SetScript("OnClick", function()
        Addon:Print(tostring(export or ""))
    end)
    y = y - 48

    y = addLine(parent, "Import", y, "GameFontNormal", UI.Theme.gold)
    local importBox = UI.Track(parent, CreateFrame("EditBox", nil, parent, "InputBoxTemplate"))
    importBox:SetSize(math.min(620, width - 120), 24)
    importBox:SetAutoFocus(false)
    importBox:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
    local import = UI.Track(parent, UI.CreateButton(nil, parent, "Import", 74, 24))
    import:SetPoint("LEFT", importBox, "RIGHT", 10, 0)
    UI.SetButtonAccent(import, "selected")
    import:SetScript("OnClick", function()
        local ok, message = Addon:ImportOfficerPackV2(importBox:GetText())
        Addon:Print(message)
        if ok then
            Addon:NavigateToRoute("tools.officerpackv2", raidId and { raidId = raidId } or nil, { replace = true })
        end
    end)
    local preview = UI.Track(parent, UI.CreateButton(nil, parent, "Preview", 82, 24))
    preview:SetPoint("LEFT", import, "RIGHT", 8, 0)
    UI.SetButtonAccent(preview, "expanded")
    preview:SetScript("OnClick", function()
        local _, message = Addon:PreviewOfficerPackV2(importBox:GetText())
        Addon:Print(message)
        Addon:NavigateToRoute("tools.importpreview", raidId and { raidId = raidId } or nil, { replace = true })
    end)
    y = y - 44
    y = addLine(parent, "Officer Pack v2 keeps local private toxic/avoid tags out of the shared string.", y, "GameFontHighlightSmall", UI.Theme.textMuted)
    frame.scrollChild:SetHeight(math.max(2600, math.abs(y) + 80))
end

function Addon:ShowPlayerTrustV2InFrame(options)
    options = options or {}
    local params = options.routeParams or {}
    local playerName = params.playerName or defaultPlayerName(options)
    local frame, parent, y = self:BeginMainTab("trustv2", "Trust Score v2", 2200, self:MainRouteOptions("tools.trustv2", options, playerName ~= "" and { playerName = playerName } or nil))
    local width = contentWidth(parent)
    local input = UI.Track(parent, CreateFrame("EditBox", nil, parent, "InputBoxTemplate"))
    input:SetSize(math.min(270, width - 110), 24)
    input:SetAutoFocus(false)
    input:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
    input:SetText(playerName)
    local open = UI.Track(parent, UI.CreateButton(nil, parent, "Open", 72, 24))
    open:SetPoint("LEFT", input, "RIGHT", 10, 0)
    UI.SetButtonAccent(open, "selected")
    open:SetScript("OnClick", function()
        Addon:NavigateToRoute("tools.trustv2", input:GetText() ~= "" and { playerName = input:GetText() } or nil, { replace = true })
    end)
    y = y - 44
    for _, row in ipairs(self.GetPlayerTrustV2Rows and self:GetPlayerTrustV2Rows(playerName, 60) or {}) do
        y = addCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, 66)
    end
    frame.scrollChild:SetHeight(math.max(2200, math.abs(y) + 80))
end

function Addon:ShowRaidNightTimelineRecordedInFrame(options)
    options = options or {}
    local params = options.routeParams or {}
    local frame, parent, y = self:BeginMainTab("raidtimeline", "Raid Night Timeline", 3200, self:MainRouteOptions("tools.raidtimeline", options, params.sessionId and { sessionId = params.sessionId } or nil))
    local x = 0
    x, y = addWrappedButton(parent, "Recorded Raids", x, y, 124, function()
        Addon:NavigateToRoute("memory.sessions")
    end, "expanded")
    x, y = addWrappedButton(parent, "Auto Recap", x, y, 104, function()
        Addon:NavigateToRoute("tools.autorecap", params.sessionId and { sessionId = params.sessionId } or nil)
    end, "selected")
    x, y = addWrappedButton(parent, "Churn", x, y, 72, function()
        Addon:NavigateToRoute("tools.rosterchurn", params.sessionId and { sessionId = params.sessionId } or nil)
    end, "expanded")
    y = y - 42
    for _, row in ipairs(self.GetRaidNightTimelineRows and self:GetRaidNightTimelineRows(params.sessionId, 140) or {}) do
        y = addItemCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, row.itemId and 74 or 66)
    end
    frame.scrollChild:SetHeight(math.max(3200, math.abs(y) + 80))
end

function Addon:ShowRosterChurnInFrame(options)
    options = options or {}
    local params = options.routeParams or {}
    local frame, parent, y = self:BeginMainTab("rosterchurn", "Roster Churn", 2600, self:MainRouteOptions("tools.rosterchurn", options, params.sessionId and { sessionId = params.sessionId } or nil))
    local x = 0
    x, y = addWrappedButton(parent, "Timeline", x, y, 88, function()
        Addon:NavigateToRoute("tools.raidtimeline", params.sessionId and { sessionId = params.sessionId } or nil)
    end, "expanded")
    x, y = addWrappedButton(parent, "Players", x, y, 82, function()
        Addon:NavigateToRoute("memory.players")
    end, "selected")
    x, y = addWrappedButton(parent, "Attendance", x, y, 104, function()
        Addon:NavigateToRoute("memory.attendance")
    end, "selected")
    y = y - 42
    for _, row in ipairs(self.GetRosterChurnRows and self:GetRosterChurnRows(params.sessionId, 100) or {}) do
        y = addCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, 66)
    end
    frame.scrollChild:SetHeight(math.max(2600, math.abs(y) + 80))
end

function Addon:ShowWishlistConflictFinderInFrame(options)
    options = options or {}
    local params = options.routeParams or {}
    local raidId = routeRaidId(self, params)
    local frame, parent, y = self:BeginMainTab("wishlistconflicts", "Wishlist Conflicts", 3200, self:MainRouteOptions("tools.wishlistconflicts", options, raidId and { raidId = raidId } or nil))
    y = addRaidSwitchButtons(parent, y, "tools.wishlistconflicts", raidId)
    for _, row in ipairs(self.GetLootWishlistConflictRows and self:GetLootWishlistConflictRows(raidId, 140) or {}) do
        y = addItemCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, row.itemId and 78 or 66)
    end
    frame.scrollChild:SetHeight(math.max(3200, math.abs(y) + 80))
end

function Addon:ShowAutoRaidRecapInFrame(options)
    options = options or {}
    local params = options.routeParams or {}
    local frame, parent, y = self:BeginMainTab("autorecap", "Auto Raid Recap", 3000, self:MainRouteOptions("tools.autorecap", options, params.sessionId and { sessionId = params.sessionId } or nil))
    local x = 0
    x, y = addWrappedButton(parent, "Timeline", x, y, 88, function()
        Addon:NavigateToRoute("tools.raidtimeline", params.sessionId and { sessionId = params.sessionId } or nil)
    end, "expanded")
    x, y = addWrappedButton(parent, "Scorecard", x, y, 96, function()
        Addon:NavigateToRoute("tools.scorecard", params.sessionId and { sessionId = params.sessionId } or nil)
    end, "selected")
    x, y = addWrappedButton(parent, "Post Report", x, y, 108, function()
        Addon:NavigateToRoute("tools.postreport", params.sessionId and { sessionId = params.sessionId } or nil)
    end, "expanded")
    y = y - 42
    for _, row in ipairs(self.GetAutoRaidRecapRows and self:GetAutoRaidRecapRows(params.sessionId, 120) or {}) do
        y = addItemCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, row.itemId and 74 or 66)
    end
    frame.scrollChild:SetHeight(math.max(3000, math.abs(y) + 80))
end

function Addon:ShowEncounterConfidenceGateInFrame(encounter, options)
    options = options or {}
    encounter = resolveEncounter(self, encounter)
    local frame, parent, y = self:BeginMainTab("confidencegate", "Confidence Gate", 2100, self:MainRouteOptions("tools.confidencegate", options, encounter and { encounterId = encounter.id } or nil))
    local x = 0
    x, y = addWrappedButton(parent, "Dashboard", x, y, 104, function()
        Addon:NavigateToRoute("tools.officerdashboard", encounter and { encounterId = encounter.id, raidId = encounter.raidId } or nil)
    end, "selected")
    x, y = addWrappedButton(parent, "Assignments", x, y, 114, function()
        Addon:NavigateToRoute("tools.assignmentdiff", encounter and { encounterId = encounter.id } or nil)
    end, encounter and "danger" or "muted")
    x, y = addWrappedButton(parent, "Cooldowns", x, y, 102, function()
        Addon:NavigateToRoute("tools.cooldowns", encounter and { encounterId = encounter.id } or nil)
    end, encounter and "expanded" or "muted")
    y = y - 42
    for _, row in ipairs(self.GetEncounterConfidenceGateRows and self:GetEncounterConfidenceGateRows(encounter, 60) or {}) do
        y = addCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, 66)
    end
    frame.scrollChild:SetHeight(math.max(2100, math.abs(y) + 80))
end

function Addon:ShowOfficerAnnotationsInFrame(options)
    options = options or {}
    local params = options.routeParams or {}
    local frame, parent, y = self:BeginMainTab("annotations", "Officer Annotations", 2600, self:MainRouteOptions("tools.annotations", options))
    local width = contentWidth(parent)
    local surface = UI.Track(parent, CreateFrame("EditBox", nil, parent, "InputBoxTemplate"))
    surface:SetSize(110, 24)
    surface:SetAutoFocus(false)
    surface:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
    surface:SetText(params.surface or "boss")
    local key = UI.Track(parent, CreateFrame("EditBox", nil, parent, "InputBoxTemplate"))
    key:SetSize(180, 24)
    key:SetAutoFocus(false)
    key:SetPoint("LEFT", surface, "RIGHT", 10, 0)
    key:SetText(params.key or (self.selectedEncounterId or ""))
    local note = UI.Track(parent, CreateFrame("EditBox", nil, parent, "InputBoxTemplate"))
    note:SetSize(math.max(140, math.min(320, width - 410)), 24)
    note:SetAutoFocus(false)
    note:SetPoint("LEFT", key, "RIGHT", 10, 0)
    note:SetText(params.note or "")
    local save = UI.Track(parent, UI.CreateButton(nil, parent, "Save", 70, 24))
    save:SetPoint("LEFT", note, "RIGHT", 10, 0)
    UI.SetButtonAccent(save, "selected")
    save:SetScript("OnClick", function()
        local ok, message = Addon:SetOfficerAnnotation(surface:GetText(), key:GetText(), note:GetText())
        Addon:Print(message)
        if ok then
            Addon:NavigateToRoute("tools.annotations", nil, { replace = true })
        end
    end)
    y = y - 44
    y = addLine(parent, "Surface examples: boss, player, loot, raid, decision.", y, "GameFontHighlightSmall", UI.Theme.textMuted)
    for _, row in ipairs(self.GetOfficerAnnotationRows and self:GetOfficerAnnotationRows(100) or {}) do
        y = addCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, 66)
    end
    frame.scrollChild:SetHeight(math.max(2600, math.abs(y) + 80))
end

function Addon:ShowNavigationHubInFrame(options)
    options = options or {}
    local params = options.routeParams or {}
    local selectedSection = normalizeNavigationSection(params.section)
    local rows, counts = collectNavigationRows(self, selectedSection, 140)
    local frame, parent, y = self:BeginMainTab("navhub", "Navigation Hub", 3600, self:MainRouteOptions("tools.navhub", options, { section = selectedSection }))
    y = addToolHero(parent, "Navigation Hub", "Filtered command map for the advanced addon surfaces. Use the workflow tabs instead of scanning one huge route list.", y, {
        eyebrow = "More Router",
        state = selectedSection == "data" and "danger" or "selected",
        texture = Addon.logoTexture,
        badges = {
            { label = "Raid " .. tostring(counts.raid or 0), state = "selected", detail = "Live raid-night and command pages." },
            { label = "Boss " .. tostring(counts.boss or 0), state = "danger", detail = "Boss prep, assignments, timers, and pull gates." },
            { label = "Loot " .. tostring(counts.loot or 0), state = "expanded", detail = "Loot council, atlas, wishlist, and RNG pages." },
        },
        primaryLabel = "Search",
        primaryRoute = "tools.palette",
        primaryDetail = "Open the command palette when you know the name.",
    })
    y = addToolMetricRow(parent, y, {
        { label = "All Routes", value = tostring(counts.all or 0), detail = "Every advanced page.", state = "muted", routeId = "tools.navhub", params = { section = "all" } },
        { label = "Live", value = tostring(counts.raid or 0), detail = "Raid-night control.", state = "selected", routeId = "tools.navhub", params = { section = "raid" } },
        { label = "Boss", value = tostring(counts.boss or 0), detail = "Prep and pulls.", state = "danger", routeId = "tools.navhub", params = { section = "boss" } },
        { label = "Loot", value = tostring(counts.loot or 0), detail = "Items and council.", state = "expanded", routeId = "tools.navhub", params = { section = "loot" } },
    })
    y = addNavigationTabs(self, parent, y, selectedSection, counts)
    local primaryActions
    if selectedSection == "loot" then
        primaryActions = {
            { label = "Loot Desk", detail = "Start with queued epics, council, Atlas icons, Gargul, receipts, and RNG.", routeId = "tools.lootdesk", params = { section = "overview" }, state = "selected", icon = "Interface\\Icons\\INV_Box_01" },
            { label = "Council", detail = "Jump straight to item decision rows.", routeId = "tools.lootdesk", params = { section = "council" }, state = "selected", icon = "Interface\\Icons\\INV_Misc_Note_05" },
            { label = "Atlas", detail = "Loot browser inside the consolidated desk.", routeId = "tools.lootdesk", params = { section = "atlas" }, state = "expanded", icon = "Interface\\Icons\\INV_Misc_Map_01" },
            { label = "Safety", detail = "Trade safety, drama prevention, upgrades, and adoption.", routeId = "tools.lootdesk", params = { section = "safety" }, state = "danger", icon = "Interface\\Icons\\INV_Misc_Coin_01" },
        }
    elseif selectedSection == "roster" then
        primaryActions = {
            { label = "Roster Hub", detail = "Roster health, attendance, player risk, and gear in one workflow.", routeId = "tools.rosterhub", params = { section = "overview" }, state = "selected", icon = "Interface\\Icons\\INV_Misc_GroupLooking" },
            { label = "Attendance", detail = "Attendance, absence streaks, churn, and standby fairness.", routeId = "tools.rosterhub", params = { section = "attendance" }, state = "expanded", icon = "Interface\\Icons\\INV_Misc_Book_11" },
            { label = "Players", detail = "Searchable player trust, risk, and profile rows.", routeId = "tools.rosterhub", params = { section = "players" }, state = "selected", icon = "Interface\\Icons\\INV_Misc_Note_05" },
            { label = "Gear", detail = "Latest gear, upgrades, adoption, and inspect queue.", routeId = "tools.rosterhub", params = { section = "gear" }, state = "expanded", icon = "Interface\\Icons\\INV_Chest_Cloth_17" },
        }
    elseif selectedSection == "review" then
        primaryActions = {
            { label = "Review Hub", detail = "Recorded raids, timelines, scorecards, player follow-ups, and exports.", routeId = "tools.reviewhub", params = { section = "overview" }, state = "selected", icon = "Interface\\Icons\\INV_Misc_Note_06" },
            { label = "Timeline", detail = "Replay and pace inside the consolidated review hub.", routeId = "tools.reviewhub", params = { section = "timeline" }, state = "expanded", icon = "Interface\\Icons\\INV_Misc_Hourglass_01" },
            { label = "Scorecard", detail = "Clear time, attempts, loot, and boss status.", routeId = "tools.reviewhub", params = { section = "scorecard" }, state = "selected", icon = "Interface\\Icons\\INV_Scroll_03" },
            { label = "Exports", detail = "Reports and copy-ready export formats.", routeId = "tools.reviewhub", params = { section = "exports" }, state = "expanded", icon = "Interface\\Icons\\INV_Misc_Note_05" },
        }
    elseif selectedSection == "boss" or selectedSection == "raid" then
        primaryActions = {
            { label = "Pull Prep", detail = "Command queue, assignments, readiness, callouts, and replay.", routeId = "tools.pullprephub", params = { section = "overview" }, state = "selected", icon = "Interface\\Icons\\Ability_Warrior_RallyingCry" },
            { label = "Assignments", detail = "Owners, backups, conflicts, and acknowledgements.", routeId = "tools.pullprephub", params = { section = "assignments" }, state = "danger", icon = "Interface\\Icons\\INV_Misc_Note_05" },
            { label = "Readiness", detail = "Pull gates, checklist, buffs, comp, and cooldowns.", routeId = "tools.pullprephub", params = { section = "readiness" }, state = "selected", icon = "Interface\\Icons\\Spell_Holy_Aspiration" },
            { label = "Replay", detail = "Pull replay, autopsy, wipe causes, and best kill.", routeId = "tools.pullprephub", params = { section = "replay" }, state = "danger", icon = "Interface\\Icons\\Ability_Rogue_FindWeakness" },
        }
    elseif selectedSection == "data" then
        primaryActions = {
            { label = "Data QA", detail = "Repair, validation, source audit, runtime, and storage in one workflow.", routeId = "tools.dataqahub", params = { section = "overview" }, state = "danger", icon = "Interface\\Icons\\INV_Misc_EngGizmos_19" },
            { label = "Repair", detail = "Repair inbox, fix queue, and auto-fix suggestions.", routeId = "tools.dataqahub", params = { section = "repair" }, state = "danger", icon = "Interface\\Icons\\INV_Misc_Wrench_01" },
            { label = "Validation", detail = "Boss score, checklist, regression, and route smoke.", routeId = "tools.dataqahub", params = { section = "validation" }, state = "danger", icon = "Interface\\Icons\\Spell_Holy_BorrowedTime" },
            { label = "Runtime", detail = "Watchdog, profiler, SavedVariables, cache, and backups.", routeId = "tools.dataqahub", params = { section = "runtime" }, state = "expanded", icon = "Interface\\Icons\\Ability_Rogue_FindWeakness" },
        }
    elseif selectedSection == "all" then
        primaryActions = {
            { label = "Loot Desk", detail = "Consolidated loot workflow.", routeId = "tools.lootdesk", state = "selected", icon = "Interface\\Icons\\INV_Box_01" },
            { label = "Roster Hub", detail = "Consolidated player and roster workflow.", routeId = "tools.rosterhub", state = "selected", icon = "Interface\\Icons\\INV_Misc_GroupLooking" },
            { label = "Review Hub", detail = "Consolidated post-raid workflow.", routeId = "tools.reviewhub", state = "expanded", icon = "Interface\\Icons\\INV_Misc_Note_06" },
            { label = "Data QA", detail = "Consolidated data quality workflow.", routeId = "tools.dataqahub", state = "danger", icon = "Interface\\Icons\\INV_Misc_EngGizmos_19" },
        }
    end
    if primaryActions then
        y = addToolActionStrip(parent, y, primaryActions)
    end
    y = addLine(parent, "Showing " .. tostring(#rows) .. " route(s) in this workflow. Hover info icons for intent; click any row to open it.", y, "GameFontHighlightSmall", UI.Theme.textMuted)
    for _, row in ipairs(rows) do
        y = addCardRow(parent, row, y, (row.routeId or row.actionId) and applyRouteOrAction or nil, 66)
    end
    frame.scrollChild:SetHeight(math.max(3600, math.abs(y) + 80))
end

function Addon:ShowRouteSmokeTestInFrame(options)
    local frame, parent, y = self:BeginMainTab("routesmoke", "Route Smoke Test", 4200, self:MainRouteOptions("tools.routesmoke", options))
    local x = 0
    x, y = addWrappedButton(parent, "Run Smoke Test", x, y, 132, function()
        local ok, message = Addon:RunRouteSmokeTest()
        Addon:Print(message)
        Addon:NavigateToRoute("tools.routesmoke", nil, { replace = true })
    end, "danger")
    x, y = addWrappedButton(parent, "Navigation Hub", x, y, 126, function()
        Addon:NavigateToRoute("tools.navhub")
    end, "expanded")
    y = y - 42
    for _, row in ipairs(self.GetRouteSmokeRows and self:GetRouteSmokeRows(140) or {}) do
        y = addCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, row.state == "danger" and 78 or 66)
    end
    frame.scrollChild:SetHeight(math.max(4200, math.abs(y) + 80))
end

function Addon:ShowOfficerPackImportPreviewInFrame(options)
    options = options or {}
    local params = options.routeParams or {}
    local raidId = routeRaidId(self, params)
    local frame, parent, y = self:BeginMainTab("importpreview", "Import Preview", 3000, self:MainRouteOptions("tools.importpreview", options, raidId and { raidId = raidId } or nil))
    local width = contentWidth(parent)
    local input = UI.Track(parent, CreateFrame("EditBox", nil, parent, "InputBoxTemplate"))
    input:SetSize(math.max(160, math.min(520, width - 180)), 24)
    input:SetAutoFocus(false)
    input:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
    input:SetText(tostring(params.importString or ""))
    local preview = UI.Track(parent, UI.CreateButton(nil, parent, "Preview", 82, 24))
    preview:SetPoint("LEFT", input, "RIGHT", 10, 0)
    UI.SetButtonAccent(preview, "selected")
    preview:SetScript("OnClick", function()
        local _, message = Addon:PreviewOfficerPackV2(input:GetText())
        Addon:Print(message)
        Addon:NavigateToRoute("tools.importpreview", raidId and { raidId = raidId } or nil, { replace = true })
    end)
    local pack = UI.Track(parent, UI.CreateButton(nil, parent, "Pack v2", 82, 24))
    pack:SetPoint("LEFT", preview, "RIGHT", 8, 0)
    UI.SetButtonAccent(pack, "expanded")
    pack:SetScript("OnClick", function()
        Addon:NavigateToRoute("tools.officerpackv2", raidId and { raidId = raidId } or nil)
    end)
    y = y - 44
    for _, row in ipairs(self.GetOfficerPackV2PreviewRows and self:GetOfficerPackV2PreviewRows(100) or {}) do
        y = addCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, 66)
    end
    frame.scrollChild:SetHeight(math.max(3000, math.abs(y) + 80))
end

function Addon:ShowSavedDataSizeInspectorInFrame(options)
    local frame, parent, y = self:BeginMainTab("datasize", "Saved Data Size", 2600, self:MainRouteOptions("tools.datasize", options))
    local x = 0
    for _, section in ipairs({
        { "Prune Safe", "safe", "selected", 104 },
        { "Ready", "ready", "danger", 72 },
        { "Cooldowns", "cooldowns", "expanded", 100 },
        { "Pulls", "pulls", "danger", 70 },
        { "Gargul", "gargul", "expanded", 78 },
        { "Imports", "imports", "muted", 82 },
    }) do
        x, y = addWrappedButton(parent, section[1], x, y, section[4], function()
            local _, message = Addon:PruneSavedData(section[2])
            Addon:Print(message)
            Addon:NavigateToRoute("tools.datasize", nil, { replace = true })
        end, section[3])
    end
    y = y - 42
    for _, row in ipairs(self.GetSavedDataSizeRows and self:GetSavedDataSizeRows(80) or {}) do
        y = addCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, 66)
    end
    frame.scrollChild:SetHeight(math.max(2600, math.abs(y) + 80))
end

function Addon:ShowRaidNightLockInFrame(options)
    local frame, parent, y = self:BeginMainTab("raidlock", "Raid Night Lock", 1800, self:MainRouteOptions("tools.raidlock", options))
    local x = 0
    x, y = addWrappedButton(parent, "Enable", x, y, 82, function()
        local _, message = Addon:SetRaidNightLockEnabled(true)
        Addon:Print(message)
        Addon:NavigateToRoute("tools.raidlock", nil, { replace = true })
    end, "selected")
    x, y = addWrappedButton(parent, "Disable", x, y, 82, function()
        local _, message = Addon:SetRaidNightLockEnabled(false)
        Addon:Print(message)
        Addon:NavigateToRoute("tools.raidlock", nil, { replace = true })
    end, "muted")
    x, y = addWrappedButton(parent, "Ops Board", x, y, 96, function()
        Addon:NavigateToRoute("tools.opsboard")
    end, "expanded")
    y = y - 42
    for _, row in ipairs(self.GetRaidNightLockRows and self:GetRaidNightLockRows(60) or {}) do
        y = addCardRow(parent, row, y, row and row.routeId and applyRouteOrAction or nil, 66)
    end
    frame.scrollChild:SetHeight(math.max(1800, math.abs(y) + 80))
end

function Addon:ShowGargulCorrelationInFrame(options)
    local frame, parent, y = self:BeginMainTab("gargulcorrelation", "Gargul Correlation", 3200, self:MainRouteOptions("tools.gargulcorrelation", options))
    local x = 0
    x, y = addWrappedButton(parent, "Import Recent", x, y, 116, function()
        local _, message
        if Addon.ImportRecentGargulAwards then
            _, message = Addon:ImportRecentGargulAwards(12)
        else
            message = "Gargul import is not loaded."
        end
        Addon:Print(message)
        Addon:NavigateToRoute("tools.gargulcorrelation", nil, { replace = true })
    end, "selected")
    x, y = addWrappedButton(parent, "Loot Memory", x, y, 104, function()
        Addon:NavigateToRoute("memory.loot")
    end, "expanded")
    y = y - 42
    for _, row in ipairs(self.GetGargulCorrelationRows and self:GetGargulCorrelationRows(120) or {}) do
        y = addItemCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, row.itemId and 78 or 66)
    end
    frame.scrollChild:SetHeight(math.max(3200, math.abs(y) + 80))
end

function Addon:ShowBenchRotationOptimizerInFrame(options)
    options = options or {}
    local params = options.routeParams or {}
    local raidId = routeRaidId(self, params)
    local frame, parent, y = self:BeginMainTab("benchoptimizer", "Bench Rotation", 3000, self:MainRouteOptions("tools.benchoptimizer", options, raidId and { raidId = raidId } or nil))
    y = addRaidSwitchButtons(parent, y, "tools.benchoptimizer", raidId)
    for _, row in ipairs(self.GetBenchRotationRows and self:GetBenchRotationRows(raidId, 80) or {}) do
        y = addCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, 66)
    end
    frame.scrollChild:SetHeight(math.max(3000, math.abs(y) + 80))
end

function Addon:ShowBossStrategyHistoryInFrame(encounter, options)
    encounter = resolveEncounter(self, encounter)
    if encounter then
        self.selectedEncounterId = encounter.id
        self.selectedRaidId = encounter.raidId
    end
    local frame, parent, y = self:BeginMainTab("strategyhistory", "Strategy History", 2600, self:MainRouteOptions("tools.strategyhistory", options, encounter and { encounterId = encounter.id } or nil))
    local x = 0
    x, y = addWrappedButton(parent, "Pull Replay", x, y, 104, function()
        Addon:NavigateToRoute("tools.pullreplay", encounter and { encounterId = encounter.id } or nil)
    end, encounter and "danger" or "muted")
    x, y = addWrappedButton(parent, "Strategy", x, y, 90, function()
        Addon:NavigateToRoute("tools.strategy", encounter and { encounterId = encounter.id } or nil)
    end, encounter and "expanded" or "muted")
    x, y = addWrappedButton(parent, "Boss Guide", x, y, 106, function()
        if encounter then
            Addon:NavigateToRoute("boss.guide", { encounterId = encounter.id, section = "overview" })
        else
            Addon:NavigateToRoute("raids.home")
        end
    end, encounter and "selected" or "muted")
    y = y - 42
    for _, row in ipairs(self.GetBossStrategyHistoryRows and self:GetBossStrategyHistoryRows(encounter, 100) or {}) do
        y = addCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, 66)
    end
    frame.scrollChild:SetHeight(math.max(2600, math.abs(y) + 80))
end

function Addon:ShowPlayerAbsenceStreaksInFrame(options)
    local frame, parent, y = self:BeginMainTab("absencestreaks", "Absence Streaks", 3200, self:MainRouteOptions("tools.absencestreaks", options))
    local x = 0
    x, y = addWrappedButton(parent, "Attendance", x, y, 104, function()
        Addon:NavigateToRoute("memory.attendance")
    end, "expanded")
    x, y = addWrappedButton(parent, "Players", x, y, 82, function()
        Addon:NavigateToRoute("memory.players")
    end, "selected")
    y = y - 42
    for _, row in ipairs(self.GetPlayerAbsenceStreakRows and self:GetPlayerAbsenceStreakRows(120) or {}) do
        y = addCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, 66)
    end
    frame.scrollChild:SetHeight(math.max(3200, math.abs(y) + 80))
end

function Addon:ShowWishlistAgingInFrame(options)
    options = options or {}
    local params = options.routeParams or {}
    local frame, parent, y = self:BeginMainTab("wishlistaging", "Wishlist Aging", 3600, self:MainRouteOptions("tools.wishlistaging", options))
    local width = contentWidth(parent)
    local player = UI.Track(parent, CreateFrame("EditBox", nil, parent, "InputBoxTemplate"))
    player:SetSize(160, 24)
    player:SetAutoFocus(false)
    player:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
    player:SetText(tostring(params.playerName or ""))
    local item = UI.Track(parent, CreateFrame("EditBox", nil, parent, "InputBoxTemplate"))
    item:SetSize(math.max(150, math.min(320, width - 340)), 24)
    item:SetAutoFocus(false)
    item:SetPoint("LEFT", player, "RIGHT", 10, 0)
    item:SetText(tostring(params.itemValue or params.itemId or ""))
    local confirm = UI.Track(parent, UI.CreateButton(nil, parent, "Confirm", 86, 24))
    confirm:SetPoint("LEFT", item, "RIGHT", 10, 0)
    UI.SetButtonAccent(confirm, "selected")
    confirm:SetScript("OnClick", function()
        local _, message = Addon:ConfirmWishlistEntry(player:GetText(), item:GetText())
        Addon:Print(message)
        Addon:NavigateToRoute("tools.wishlistaging", nil, { replace = true })
    end)
    y = y - 44
    for _, row in ipairs(self.GetWishlistAgingRows and self:GetWishlistAgingRows(140) or {}) do
        y = addItemCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, row.itemId and 78 or 66)
    end
    frame.scrollChild:SetHeight(math.max(3600, math.abs(y) + 80))
end

function Addon:ShowEncounterEvidenceV2InFrame(encounter, options)
    options = options or {}
    local params = options.routeParams or {}
    encounter = resolveEncounter(self, encounter)
    if encounter then
        self.selectedEncounterId = encounter.id
        self.selectedRaidId = encounter.raidId
    end
    local raidId = params.raidId or (encounter and encounter.raidId) or routeRaidId(self, params)
    local frame, parent, y = self:BeginMainTab("evidencev2", "Evidence v2", 3200, self:MainRouteOptions("tools.evidencev2", options, encounter and { encounterId = encounter.id, raidId = raidId } or { raidId = raidId }))
    y = addRaidSwitchButtons(parent, y, "tools.evidencev2", raidId)
    local x = 0
    x, y = addWrappedButton(parent, "Encounter QA", x, y, 112, function()
        Addon:NavigateToRoute("tools.encounterqa", encounter and { encounterId = encounter.id, raidId = raidId } or { raidId = raidId })
    end, "danger")
    x, y = addWrappedButton(parent, "Validation", x, y, 94, function()
        Addon:NavigateToRoute("tools.validationmode", encounter and { encounterId = encounter.id } or nil)
    end, encounter and "expanded" or "muted")
    y = y - 42
    for _, row in ipairs(self.GetEncounterEvidenceV2Rows and self:GetEncounterEvidenceV2Rows(raidId, encounter, 120) or {}) do
        y = addCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, 66)
    end
    frame.scrollChild:SetHeight(math.max(3200, math.abs(y) + 80))
end

function Addon:ShowOfficerChangelogInFrame(options)
    local frame, parent, y = self:BeginMainTab("changelog", "Officer Changelog", 3200, self:MainRouteOptions("tools.changelog", options))
    local x = 0
    x, y = addWrappedButton(parent, "Dashboard", x, y, 104, function()
        Addon:NavigateToRoute("tools.officerdashboard")
    end, "selected")
    x, y = addWrappedButton(parent, "Import Preview", x, y, 120, function()
        Addon:NavigateToRoute("tools.importpreview")
    end, "expanded")
    y = y - 42
    for _, row in ipairs(self.GetOfficerChangelogRows and self:GetOfficerChangelogRows(120) or {}) do
        y = addCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, 66)
    end
    frame.scrollChild:SetHeight(math.max(3200, math.abs(y) + 80))
end

function Addon:ShowCommandFavoritesInFrame(options)
    options = options or {}
    local params = options.routeParams or {}
    local frame, parent, y = self:BeginMainTab("commandfavorites", "Command Favorites", 2400, self:MainRouteOptions("tools.commandfavorites", options))
    local width = contentWidth(parent)
    local slot = UI.Track(parent, CreateFrame("EditBox", nil, parent, "InputBoxTemplate"))
    slot:SetSize(48, 24)
    slot:SetAutoFocus(false)
    slot:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
    slot:SetText(tostring(params.slot or "1"))
    local route = UI.Track(parent, CreateFrame("EditBox", nil, parent, "InputBoxTemplate"))
    route:SetSize(math.max(160, math.min(420, width - 240)), 24)
    route:SetAutoFocus(false)
    route:SetPoint("LEFT", slot, "RIGHT", 10, 0)
    route:SetText(tostring(params.routeId or ""))
    local save = UI.Track(parent, UI.CreateButton(nil, parent, "Save", 70, 24))
    save:SetPoint("LEFT", route, "RIGHT", 10, 0)
    UI.SetButtonAccent(save, "selected")
    save:SetScript("OnClick", function()
        local _, message = Addon:SetCommandFavoriteSlot(slot:GetText(), route:GetText(), nil)
        Addon:Print(message)
        Addon:NavigateToRoute("tools.commandfavorites", nil, { replace = true })
    end)
    local clear = UI.Track(parent, UI.CreateButton(nil, parent, "Clear", 70, 24))
    clear:SetPoint("LEFT", save, "RIGHT", 8, 0)
    UI.SetButtonAccent(clear, "muted")
    clear:SetScript("OnClick", function()
        local _, message = Addon:ClearCommandFavoriteSlot(slot:GetText())
        Addon:Print(message)
        Addon:NavigateToRoute("tools.commandfavorites", nil, { replace = true })
    end)
    y = y - 44
    for _, row in ipairs(self.GetCommandFavoriteRows and self:GetCommandFavoriteRows(60) or {}) do
        y = addCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, 66)
    end
    frame.scrollChild:SetHeight(math.max(2400, math.abs(y) + 80))
end

function Addon:ShowRaidFlowAutopilotInFrame(options)
    options = options or {}
    local params = options.routeParams or {}
    local encounter = resolveEncounter(self, nil)
    local raidId = params.raidId or (encounter and encounter.raidId) or routeRaidId(self, params)
    local frame, parent, y = self:BeginMainTab("raidautopilot", "Raid Flow Autopilot", 3200, self:MainRouteOptions("tools.raidautopilot", options, raidId and { raidId = raidId } or nil))
    y = addRaidSwitchButtons(parent, y, "tools.raidautopilot", raidId)
    local x = 0
    x, y = addWrappedButton(parent, "Raid Lock", x, y, 94, function()
        Addon:NavigateToRoute("tools.raidlock")
    end, "selected")
    x, y = addWrappedButton(parent, "Roster Health", x, y, 126, function()
        Addon:NavigateToRoute("tools.rosterhealth")
    end, "danger")
    x, y = addWrappedButton(parent, "Callouts", x, y, 90, function()
        Addon:NavigateToRoute("tools.calloutboard", encounter and { encounterId = encounter.id } or nil)
    end, encounter and "expanded" or "muted")
    y = y - 42
    for _, row in ipairs(self.GetRaidFlowAutopilotRows and self:GetRaidFlowAutopilotRows(raidId, encounter, 120) or {}) do
        y = addCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, 66)
    end
    frame.scrollChild:SetHeight(math.max(3200, math.abs(y) + 80))
end

function Addon:ShowAutoOpenLootDecisionInFrame(options)
    options = options or {}
    local frame, parent, y = self:BeginMainTab("autolootdecision", "Loot Decision Queue", 2600, self:MainRouteOptions("tools.autolootdecision", options))
    local x = 0
    x, y = addWrappedButton(parent, "Queue On", x, y, 92, function()
        local _, message = Addon:SetAutoOpenLootDecisionEnabled(true)
        Addon:Print(message)
        Addon:NavigateToRoute("tools.autolootdecision", nil, { replace = true })
    end, "selected")
    x, y = addWrappedButton(parent, "Queue Off", x, y, 92, function()
        local _, message = Addon:SetAutoOpenLootDecisionEnabled(false)
        Addon:Print(message)
        Addon:NavigateToRoute("tools.autolootdecision", nil, { replace = true })
    end, "muted")
    x, y = addWrappedButton(parent, "Reviewed", x, y, 96, function()
        local _, message = Addon:MarkLootDecisionQueueReviewed()
        Addon:Print(message)
        Addon:NavigateToRoute("tools.autolootdecision", nil, { replace = true })
    end, "expanded")
    x, y = addWrappedButton(parent, "Loot Session", x, y, 112, function()
        Addon:NavigateToRoute("tools.lootsession")
    end, "expanded")
    y = y - 42
    for _, row in ipairs(self.GetAutoOpenLootDecisionRows and self:GetAutoOpenLootDecisionRows(100) or {}) do
        y = addItemCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, row.itemId and 78 or 66)
    end
    frame.scrollChild:SetHeight(math.max(2600, math.abs(y) + 80))
end

function Addon:ShowStrategyVersionsInFrame(options)
    options = options or {}
    local params = options.routeParams or {}
    local raidId = routeRaidId(self, params)
    local frame, parent, y = self:BeginMainTab("strategyversions", "Strategy Versions", 3000, self:MainRouteOptions("tools.strategyversions", options, raidId and { raidId = raidId } or nil))
    y = addRaidSwitchButtons(parent, y, "tools.strategyversions", raidId)
    local width = contentWidth(parent)
    local note = UI.Track(parent, CreateFrame("EditBox", nil, parent, "InputBoxTemplate"))
    note:SetSize(math.max(160, math.min(420, width - 130)), 24)
    note:SetAutoFocus(false)
    note:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
    note:SetText(tostring(params.note or ""))
    local save = UI.Track(parent, UI.CreateButton(nil, parent, "Save", 78, 24))
    save:SetPoint("LEFT", note, "RIGHT", 10, 0)
    UI.SetButtonAccent(save, "selected")
    save:SetScript("OnClick", function()
        local _, message = Addon:SaveStrategyVersion(raidId, note:GetText())
        Addon:Print(message)
        Addon:NavigateToRoute("tools.strategyversions", raidId and { raidId = raidId } or nil, { replace = true })
    end)
    y = y - 44
    for _, row in ipairs(self.GetStrategyVersionRows and self:GetStrategyVersionRows(raidId, 100) or {}) do
        y = addCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, 66)
    end
    frame.scrollChild:SetHeight(math.max(3000, math.abs(y) + 80))
end

function Addon:ShowRosterHealthPanelInFrame(options)
    local frame, parent, y = self:BeginMainTab("rosterhealth", "Roster Health", 3600, self:MainRouteOptions("tools.rosterhealth", options))
    local x = 0
    x, y = addWrappedButton(parent, "Scan Roster", x, y, 112, function()
        local roster = Addon.RecordRaidMemoryRoster and Addon:RecordRaidMemoryRoster("roster health") or {}
        Addon:Print("Roster scanned: " .. tostring(#(roster or {})) .. " player(s).")
        Addon:NavigateToRoute("tools.rosterhealth", nil, { replace = true })
    end, "selected")
    x, y = addWrappedButton(parent, "Bench", x, y, 76, function()
        Addon:NavigateToRoute("tools.benchoptimizer")
    end, "expanded")
    x, y = addWrappedButton(parent, "Absences", x, y, 92, function()
        Addon:NavigateToRoute("tools.absencestreaks")
    end, "danger")
    y = y - 42
    for _, row in ipairs(self.GetRosterHealthRows and self:GetRosterHealthRows(140) or {}) do
        y = addCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, 66)
    end
    frame.scrollChild:SetHeight(math.max(3600, math.abs(y) + 80))
end

function Addon:ShowGearChangeHistoryInFrame(options)
    options = options or {}
    local params = options.routeParams or {}
    local playerName = params.playerName or ""
    local frame, parent, y = self:BeginMainTab("gearchanges", "Gear Change History", 3200, self:MainRouteOptions("tools.gearchanges", options, playerName ~= "" and { playerName = playerName } or nil))
    local width = contentWidth(parent)
    local input = UI.Track(parent, CreateFrame("EditBox", nil, parent, "InputBoxTemplate"))
    input:SetSize(math.max(160, math.min(420, width - 130)), 24)
    input:SetAutoFocus(false)
    input:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
    input:SetText(tostring(playerName or ""))
    input:SetScript("OnEnterPressed", function(self)
        self:ClearFocus()
        Addon:NavigateToRoute("tools.gearchanges", { playerName = self:GetText() }, { replace = true })
    end)
    local open = UI.Track(parent, UI.CreateButton(nil, parent, "Open", 78, 24))
    open:SetPoint("LEFT", input, "RIGHT", 10, 0)
    UI.SetButtonAccent(open, "selected")
    open:SetScript("OnClick", function()
        Addon:NavigateToRoute("tools.gearchanges", { playerName = input:GetText() }, { replace = true })
    end)
    y = y - 44
    for _, row in ipairs(self.GetGearChangeHistoryRows and self:GetGearChangeHistoryRows(playerName, 100) or {}) do
        y = addItemCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, row.itemId and 78 or 66)
    end
    frame.scrollChild:SetHeight(math.max(3200, math.abs(y) + 80))
end

function Addon:ShowBossPullAutopsyInFrame(encounter, options)
    encounter = resolveEncounter(self, encounter)
    if encounter then
        self.selectedEncounterId = encounter.id
        self.selectedRaidId = encounter.raidId
    end
    local frame, parent, y = self:BeginMainTab("pullautopsy", "Boss Pull Autopsy", 3200, self:MainRouteOptions("tools.pullautopsy", options, encounter and { encounterId = encounter.id } or nil))
    local x = 0
    x, y = addWrappedButton(parent, "Pull Replay", x, y, 106, function()
        Addon:NavigateToRoute("tools.pullreplay", encounter and { encounterId = encounter.id } or nil)
    end, "danger")
    x, y = addWrappedButton(parent, "Strategy History", x, y, 136, function()
        Addon:NavigateToRoute("tools.strategyhistory", encounter and { encounterId = encounter.id } or nil)
    end, "selected")
    x, y = addWrappedButton(parent, "Death Chain", x, y, 112, function()
        Addon:NavigateToRoute("tools.deathchain")
    end, "danger")
    y = y - 42
    for _, row in ipairs(self.GetBossPullAutopsyRows and self:GetBossPullAutopsyRows(encounter, 120) or {}) do
        y = addCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, 66)
    end
    frame.scrollChild:SetHeight(math.max(3200, math.abs(y) + 80))
end

function Addon:ShowLootDramaPreventionInFrame(options)
    options = options or {}
    local params = options.routeParams or {}
    local itemValue = params.itemValue or params.itemId or ""
    local frame, parent, y = self:BeginMainTab("lootdrama", "Loot Drama Prevention", 3600, self:MainRouteOptions("tools.lootdrama", options, itemValue ~= "" and { itemValue = itemValue, itemId = params.itemId } or nil))
    local width = contentWidth(parent)
    local input = UI.Track(parent, CreateFrame("EditBox", nil, parent, "InputBoxTemplate"))
    input:SetSize(math.max(160, math.min(420, width - 130)), 24)
    input:SetAutoFocus(false)
    input:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
    input:SetText(tostring(itemValue or ""))
    input:SetScript("OnEnterPressed", function(self)
        self:ClearFocus()
        Addon:NavigateToRoute("tools.lootdrama", { itemValue = self:GetText() }, { replace = true })
    end)
    local open = UI.Track(parent, UI.CreateButton(nil, parent, "Open", 78, 24))
    open:SetPoint("LEFT", input, "RIGHT", 10, 0)
    UI.SetButtonAccent(open, "selected")
    open:SetScript("OnClick", function()
        Addon:NavigateToRoute("tools.lootdrama", { itemValue = input:GetText() }, { replace = true })
    end)
    y = y - 44
    for _, row in ipairs(self.GetLootDramaPreventionRows and self:GetLootDramaPreventionRows(itemValue, 140) or {}) do
        y = addItemCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, row.itemId and 78 or 66)
    end
    frame.scrollChild:SetHeight(math.max(3600, math.abs(y) + 80))
end

function Addon:ShowRaidSplitPlannerInFrame(options)
    options = options or {}
    local params = options.routeParams or {}
    local raidId = routeRaidId(self, params)
    local frame, parent, y = self:BeginMainTab("raidplanner", "Raid Split Planner", 3400, self:MainRouteOptions("tools.raidplanner", options, raidId and { raidId = raidId } or nil))
    y = addRaidSwitchButtons(parent, y, "tools.raidplanner", raidId)
    for _, row in ipairs(self.GetRaidSplitPlannerRows and self:GetRaidSplitPlannerRows(raidId, 120) or {}) do
        y = addCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, 66)
    end
    frame.scrollChild:SetHeight(math.max(3400, math.abs(y) + 80))
end

function Addon:ShowOfficerRecapWriterInFrame(options)
    options = options or {}
    local params = options.routeParams or {}
    local sessionId = params.sessionId or ""
    local frame, parent, y = self:BeginMainTab("officerrecap", "Officer Recap Writer", 3600, self:MainRouteOptions("tools.officerrecap", options, sessionId ~= "" and { sessionId = sessionId } or nil))
    local x = 0
    x, y = addWrappedButton(parent, "Auto Recap", x, y, 106, function()
        Addon:NavigateToRoute("tools.autorecap", sessionId ~= "" and { sessionId = sessionId } or nil)
    end, "selected")
    x, y = addWrappedButton(parent, "Export", x, y, 82, function()
        Addon:NavigateToRoute("memory.export", sessionId ~= "" and { sessionId = sessionId } or nil)
    end, "expanded")
    x, y = addWrappedButton(parent, "Recorded Raids", x, y, 126, function()
        Addon:NavigateToRoute("memory.sessions")
    end, "muted")
    y = y - 42
    for _, row in ipairs(self.GetOfficerRecapWriterRows and self:GetOfficerRecapWriterRows(sessionId, 140) or {}) do
        y = addItemCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, row.itemId and 78 or 66)
    end
    frame.scrollChild:SetHeight(math.max(3600, math.abs(y) + 80))
end

function Addon:ShowLiveBossCalloutBoardInFrame(encounter, options)
    encounter = resolveEncounter(self, encounter)
    if encounter then
        self.selectedEncounterId = encounter.id
        self.selectedRaidId = encounter.raidId
    end
    local frame, parent, y = self:BeginMainTab("calloutboard", "Live Boss Callouts", 3200, self:MainRouteOptions("tools.calloutboard", options, encounter and { encounterId = encounter.id } or nil))
    local x = 0
    x, y = addWrappedButton(parent, "Timers", x, y, 82, function()
        Addon:NavigateToRoute("tools.timers", encounter and { encounterId = encounter.id } or nil)
    end, "selected")
    x, y = addWrappedButton(parent, "Timeline Bar", x, y, 114, function()
        Addon:NavigateToRoute("tools.timelinebar", encounter and { encounterId = encounter.id } or nil)
    end, "expanded")
    x, y = addWrappedButton(parent, "Guide", x, y, 74, function()
        if encounter then
            Addon:NavigateToRoute("boss.guide", { encounterId = encounter.id, section = "overview" })
        else
            Addon:NavigateToRoute("raids.home")
        end
    end, encounter and "selected" or "muted")
    y = y - 42
    for _, row in ipairs(self.GetLiveBossCalloutRows and self:GetLiveBossCalloutRows(encounter, 120) or {}) do
        y = addCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, 66)
    end
    frame.scrollChild:SetHeight(math.max(3200, math.abs(y) + 80))
end

function Addon:ShowDataFixQueueInFrame(options)
    options = options or {}
    local params = options.routeParams or {}
    local raidId = routeRaidId(self, params)
    local routeParams = raidId and { raidId = raidId } or nil
    local frame, parent, y = self:BeginMainTab("datafixqueue", "Data Fix Queue", 4200, self:MainRouteOptions("tools.datafixqueue", options, routeParams))
    y = addRaidSwitchButtons(parent, y, "tools.datafixqueue", raidId)
    local x = 0
    x, y = addWrappedButton(parent, "Run Smoke", x, y, 104, function()
        local _, message = Addon:RunRouteSmokeTest()
        Addon:Print(message)
        Addon:NavigateToRoute("tools.datafixqueue", raidId and { raidId = raidId } or nil, { replace = true })
    end, "danger")
    x, y = addWrappedButton(parent, "Completeness", x, y, 118, function()
        Addon:NavigateToRoute("tools.raidcompleteness", raidId and { raidId = raidId } or nil)
    end, "expanded")
    y = y - 42
    local rows = self.GetDataFixQueueRows and self:GetDataFixQueueRows(raidId, 160) or {}
    rows, y = prepareActionRows(parent, y, "tools.datafixqueue", routeParams, rows, options)
    for _, row in ipairs(rows) do
        y = addItemCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, row.itemId and 78 or 66)
    end
    frame.scrollChild:SetHeight(math.max(4200, math.abs(y) + 80))
end

function Addon:ShowRaidTimelineReplayInFrame(options)
    options = options or {}
    local params = options.routeParams or {}
    local sessionId = params.sessionId or ""
    local frame, parent, y = self:BeginMainTab("timelinereplay", "Timeline Replay", 4200, self:MainRouteOptions("tools.timelinereplay", options, sessionId ~= "" and { sessionId = sessionId } or nil))
    local x = 0
    x, y = addWrappedButton(parent, "Timeline", x, y, 92, function()
        Addon:NavigateToRoute("tools.raidtimeline", sessionId ~= "" and { sessionId = sessionId } or nil)
    end, "expanded")
    x, y = addWrappedButton(parent, "Recap", x, y, 76, function()
        Addon:NavigateToRoute("tools.officerrecap", sessionId ~= "" and { sessionId = sessionId } or nil)
    end, "selected")
    x, y = addWrappedButton(parent, "Sessions", x, y, 90, function()
        Addon:NavigateToRoute("memory.sessions")
    end, "muted")
    y = y - 42
    for _, row in ipairs(self.GetRaidTimelineReplayRows and self:GetRaidTimelineReplayRows(sessionId, 160) or {}) do
        y = addItemCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, row.itemId and 78 or 66)
    end
    frame.scrollChild:SetHeight(math.max(4200, math.abs(y) + 80))
end

function Addon:ShowRaidNightCommandQueueInFrame(options)
    options = options or {}
    local params = options.routeParams or {}
    local encounter = resolveEncounter(self, nil)
    local raidId = params.raidId or (encounter and encounter.raidId) or routeRaidId(self, params)
    local rows = self.GetRaidNightCommandQueueRows and self:GetRaidNightCommandQueueRows(raidId, encounter, 160) or {}
    local dangerCount = 0
    for _, row in ipairs(rows) do
        if row.state == "danger" then
            dangerCount = dangerCount + 1
        end
    end
    local routeParams = raidId and { raidId = raidId } or nil
    local frame, parent, y = self:BeginMainTab("commandqueue", "Command Queue", 4200, self:MainRouteOptions("tools.commandqueue", options, routeParams))
    y = addToolHero(parent, "Command Queue", "Merged next-action feed across health, pull gates, loot, pace, roster, data, and recap signals.", y, {
        eyebrow = "Raid Night Control",
        state = dangerCount > 0 and "danger" or "selected",
        routeId = "tools.commandqueue",
        params = raidId and { raidId = raidId } or nil,
        badges = {
            { label = tostring(#rows) .. " rows", state = "selected", detail = "Visible command signals in this raid context." },
            { label = tostring(dangerCount) .. " urgent", state = dangerCount > 0 and "danger" or "expanded", detail = "Rows marked as risk or blocker." },
            { label = encounter and encounter.name or "Raid scoped", width = 150, state = encounter and "expanded" or "muted", detail = "Current boss context used for pull-specific rows." },
        },
        primaryLabel = "Fix First",
        primaryRoute = "tools.fixfirst",
        primaryParams = encounter and { encounterId = encounter.id, raidId = raidId } or (raidId and { raidId = raidId } or nil),
    })
    y = addToolActionStrip(parent, y, {
        { label = "Raid Health", detail = "Single score for roster, data, pace, loot, and readiness.", routeId = "tools.raidhealth", params = raidId and { raidId = raidId } or nil, state = "selected", icon = "Interface\\Icons\\Ability_Paladin_BeaconofLight" },
        { label = "Autopilot", detail = "Step-by-step live raid flow.", routeId = "tools.raidautopilot", params = raidId and { raidId = raidId } or nil, state = "expanded", icon = "Interface\\Icons\\Ability_Hunter_Pathfinding" },
        { label = "Data Fix", detail = "Repair the data issues blocking confidence.", routeId = "tools.datafixqueue", params = raidId and { raidId = raidId } or nil, state = "danger", icon = "Interface\\Icons\\INV_Misc_EngGizmos_19" },
        { label = "Resolved", detail = "Review done, ignored, and follow-up queue rows.", routeId = "tools.resolvedqueue", params = raidId and { raidId = raidId } or nil, state = "muted", icon = "Interface\\Icons\\INV_Misc_Note_01" },
    })
    y = addRaidSwitchButtons(parent, y, "tools.commandqueue", raidId)
    rows, y = prepareActionRows(parent, y, "tools.commandqueue", routeParams, rows, options)
    for _, row in ipairs(rows) do
        y = addItemCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, row.itemId and 78 or 66)
    end
    frame.scrollChild:SetHeight(math.max(4200, math.abs(y) + 80))
end

function Addon:ShowWonItemAdoptionTrackerInFrame(options)
    options = options or {}
    local params = options.routeParams or {}
    local playerName = params.playerName or ""
    local frame, parent, y = self:BeginMainTab("itemadoption", "Item Adoption", 3600, self:MainRouteOptions("tools.itemadoption", options, playerName ~= "" and { playerName = playerName } or nil))
    local width = contentWidth(parent)
    local input = UI.Track(parent, CreateFrame("EditBox", nil, parent, "InputBoxTemplate"))
    input:SetSize(math.max(160, math.min(420, width - 130)), 24)
    input:SetAutoFocus(false)
    input:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
    input:SetText(tostring(playerName or ""))
    input:SetScript("OnEnterPressed", function(self)
        self:ClearFocus()
        Addon:NavigateToRoute("tools.itemadoption", { playerName = self:GetText() }, { replace = true })
    end)
    local open = UI.Track(parent, UI.CreateButton(nil, parent, "Open", 78, 24))
    open:SetPoint("LEFT", input, "RIGHT", 10, 0)
    UI.SetButtonAccent(open, "selected")
    open:SetScript("OnClick", function()
        Addon:NavigateToRoute("tools.itemadoption", { playerName = input:GetText() }, { replace = true })
    end)
    y = y - 44
    for _, row in ipairs(self.GetWonItemAdoptionRows and self:GetWonItemAdoptionRows(playerName, 140) or {}) do
        y = addItemCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, row.itemId and 78 or 66)
    end
    frame.scrollChild:SetHeight(math.max(3600, math.abs(y) + 80))
end

function Addon:ShowBossTimerAccuracyAuditInFrame(encounter, options)
    encounter = resolveEncounter(self, encounter)
    if encounter then
        self.selectedEncounterId = encounter.id
        self.selectedRaidId = encounter.raidId
    end
    local frame, parent, y = self:BeginMainTab("timeraudit", "Timer Accuracy", 3200, self:MainRouteOptions("tools.timeraudit", options, encounter and { encounterId = encounter.id } or nil))
    local x = 0
    x, y = addWrappedButton(parent, "Timers", x, y, 82, function()
        Addon:NavigateToRoute("tools.timers", encounter and { encounterId = encounter.id } or nil)
    end, "selected")
    x, y = addWrappedButton(parent, "Data Editor", x, y, 108, function()
        Addon:NavigateToRoute("tools.dataeditor", encounter and { encounterId = encounter.id } or nil)
    end, encounter and "expanded" or "muted")
    y = y - 42
    for _, row in ipairs(self.GetBossTimerAccuracyRows and self:GetBossTimerAccuracyRows(encounter, 120) or {}) do
        y = addCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, 66)
    end
    frame.scrollChild:SetHeight(math.max(3200, math.abs(y) + 80))
end

function Addon:ShowPullReadySnapshotExportInFrame(encounter, options)
    encounter = resolveEncounter(self, encounter)
    if encounter then
        self.selectedEncounterId = encounter.id
        self.selectedRaidId = encounter.raidId
    end
    options = options or {}
    local params = options.routeParams or {}
    local frame, parent, y = self:BeginMainTab("pullready", "Pull-Ready Snapshot", 3600, self:MainRouteOptions("tools.pullready", options, encounter and { encounterId = encounter.id } or nil))
    local width = contentWidth(parent)
    local note = UI.Track(parent, CreateFrame("EditBox", nil, parent, "InputBoxTemplate"))
    note:SetSize(math.max(160, math.min(420, width - 150)), 24)
    note:SetAutoFocus(false)
    note:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
    note:SetText(tostring(params.note or ""))
    local save = UI.Track(parent, UI.CreateButton(nil, parent, "Save", 78, 24))
    save:SetPoint("LEFT", note, "RIGHT", 10, 0)
    UI.SetButtonAccent(save, "selected")
    save:SetScript("OnClick", function()
        local _, message = Addon:SavePullReadySnapshot(encounter, note:GetText())
        Addon:Print(message)
        Addon:NavigateToRoute("tools.pullready", encounter and { encounterId = encounter.id } or nil, { replace = true })
    end)
    y = y - 44
    for _, row in ipairs(self.GetPullReadySnapshotRows and self:GetPullReadySnapshotRows(encounter, 140) or {}) do
        y = addCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, 66)
    end
    frame.scrollChild:SetHeight(math.max(3600, math.abs(y) + 80))
end

function Addon:ShowLootDecisionReceiptInFrame(options)
    options = options or {}
    local params = options.routeParams or {}
    local itemValue = params.itemValue or params.itemId or ""
    local frame, parent, y = self:BeginMainTab("lootreceipt", "Loot Receipt", 3800, self:MainRouteOptions("tools.lootreceipt", options, itemValue ~= "" and { itemValue = itemValue, itemId = params.itemId } or nil))
    local width = contentWidth(parent)
    local item = UI.Track(parent, CreateFrame("EditBox", nil, parent, "InputBoxTemplate"))
    item:SetSize(math.max(130, math.min(250, width - 360)), 24)
    item:SetAutoFocus(false)
    item:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
    item:SetText(tostring(itemValue or ""))
    local winner = UI.Track(parent, CreateFrame("EditBox", nil, parent, "InputBoxTemplate"))
    winner:SetSize(120, 24)
    winner:SetAutoFocus(false)
    winner:SetPoint("LEFT", item, "RIGHT", 10, 0)
    winner:SetText(tostring(params.playerName or ""))
    local reason = UI.Track(parent, CreateFrame("EditBox", nil, parent, "InputBoxTemplate"))
    reason:SetSize(math.max(150, math.min(300, width - 410)), 24)
    reason:SetAutoFocus(false)
    reason:SetPoint("LEFT", winner, "RIGHT", 10, 0)
    reason:SetText(tostring(params.reason or ""))
    local save = UI.Track(parent, UI.CreateButton(nil, parent, "Save", 70, 24))
    save:SetPoint("LEFT", reason, "RIGHT", 10, 0)
    UI.SetButtonAccent(save, "selected")
    save:SetScript("OnClick", function()
        local _, message = Addon:RecordLootDecisionReceipt(item:GetText(), reason:GetText(), "Manual receipt", winner:GetText())
        Addon:Print(message)
        Addon:NavigateToRoute("tools.lootreceipt", { itemValue = item:GetText() }, { replace = true })
    end)
    y = y - 44
    for _, row in ipairs(self.GetLootDecisionReceiptRows and self:GetLootDecisionReceiptRows(itemValue, 140) or {}) do
        y = addItemCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, row.itemId and 78 or 66)
    end
    frame.scrollChild:SetHeight(math.max(3800, math.abs(y) + 80))
end

function Addon:ShowPlayerReliabilityTrendInFrame(options)
    options = options or {}
    local params = options.routeParams or {}
    local playerName = params.playerName or ""
    local frame, parent, y = self:BeginMainTab("reliabilitytrend", "Reliability Trend", 3600, self:MainRouteOptions("tools.reliabilitytrend", options, playerName ~= "" and { playerName = playerName } or nil))
    local width = contentWidth(parent)
    local input = UI.Track(parent, CreateFrame("EditBox", nil, parent, "InputBoxTemplate"))
    input:SetSize(math.max(160, math.min(420, width - 130)), 24)
    input:SetAutoFocus(false)
    input:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
    input:SetText(tostring(playerName or ""))
    input:SetScript("OnEnterPressed", function(self)
        self:ClearFocus()
        Addon:NavigateToRoute("tools.reliabilitytrend", { playerName = self:GetText() }, { replace = true })
    end)
    local open = UI.Track(parent, UI.CreateButton(nil, parent, "Open", 78, 24))
    open:SetPoint("LEFT", input, "RIGHT", 10, 0)
    UI.SetButtonAccent(open, "selected")
    open:SetScript("OnClick", function()
        Addon:NavigateToRoute("tools.reliabilitytrend", { playerName = input:GetText() }, { replace = true })
    end)
    y = y - 44
    for _, row in ipairs(self.GetPlayerReliabilityTrendRows and self:GetPlayerReliabilityTrendRows(playerName, 140) or {}) do
        y = addCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, 66)
    end
    frame.scrollChild:SetHeight(math.max(3600, math.abs(y) + 80))
end

function Addon:ShowBossFarmDriftDetectorInFrame(options)
    options = options or {}
    local params = options.routeParams or {}
    local raidId = routeRaidId(self, params)
    local frame, parent, y = self:BeginMainTab("farmdrift", "Farm Drift", 3200, self:MainRouteOptions("tools.farmdrift", options, raidId and { raidId = raidId } or nil))
    y = addRaidSwitchButtons(parent, y, "tools.farmdrift", raidId)
    for _, row in ipairs(self.GetBossFarmDriftRows and self:GetBossFarmDriftRows(raidId, 120) or {}) do
        y = addCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, 66)
    end
    frame.scrollChild:SetHeight(math.max(3200, math.abs(y) + 80))
end

function Addon:ShowRaidPaceCoachInFrame(options)
    options = options or {}
    local params = options.routeParams or {}
    local sessionId = params.sessionId or ""
    local frame, parent, y = self:BeginMainTab("raidpace", "Raid Pace Coach", 3400, self:MainRouteOptions("tools.raidpace", options, sessionId ~= "" and { sessionId = sessionId } or nil))
    local x = 0
    x, y = addWrappedButton(parent, "Timeline Replay", x, y, 126, function()
        Addon:NavigateToRoute("tools.timelinereplay", sessionId ~= "" and { sessionId = sessionId } or nil)
    end, "expanded")
    x, y = addWrappedButton(parent, "Pull Discipline", x, y, 128, function()
        Addon:NavigateToRoute("tools.pulldiscipline")
    end, "selected")
    y = y - 42
    for _, row in ipairs(self.GetRaidPaceCoachRows and self:GetRaidPaceCoachRows(sessionId, 120) or {}) do
        y = addCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, 66)
    end
    frame.scrollChild:SetHeight(math.max(3400, math.abs(y) + 80))
end

function Addon:ShowOfficerNoteTemplatesInFrame(options)
    options = options or {}
    local params = options.routeParams or {}
    local frame, parent, y = self:BeginMainTab("notetemplates", "Note Templates", 3000, self:MainRouteOptions("tools.notetemplates", options))
    local width = contentWidth(parent)
    local surface = UI.Track(parent, CreateFrame("EditBox", nil, parent, "InputBoxTemplate"))
    surface:SetSize(92, 24)
    surface:SetAutoFocus(false)
    surface:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
    surface:SetText(tostring(params.surface or "player"))
    local key = UI.Track(parent, CreateFrame("EditBox", nil, parent, "InputBoxTemplate"))
    key:SetSize(math.max(120, math.min(220, width - 380)), 24)
    key:SetAutoFocus(false)
    key:SetPoint("LEFT", surface, "RIGHT", 10, 0)
    key:SetText(tostring(params.key or ""))
    local template = UI.Track(parent, CreateFrame("EditBox", nil, parent, "InputBoxTemplate"))
    template:SetSize(98, 24)
    template:SetAutoFocus(false)
    template:SetPoint("LEFT", key, "RIGHT", 10, 0)
    template:SetText(tostring(params.templateId or "mechanic"))
    local apply = UI.Track(parent, UI.CreateButton(nil, parent, "Apply", 76, 24))
    apply:SetPoint("LEFT", template, "RIGHT", 10, 0)
    UI.SetButtonAccent(apply, "selected")
    apply:SetScript("OnClick", function()
        local _, message = Addon:ApplyOfficerNoteTemplate(surface:GetText(), key:GetText(), template:GetText(), nil)
        Addon:Print(message)
        Addon:NavigateToRoute("tools.notetemplates", nil, { replace = true })
    end)
    y = y - 44
    for _, row in ipairs(self.GetOfficerNoteTemplateRows and self:GetOfficerNoteTemplateRows(80) or {}) do
        y = addCardRow(parent, row, y, nil, 66)
    end
    frame.scrollChild:SetHeight(math.max(3000, math.abs(y) + 80))
end

function Addon:ShowRaidSessionComparisonInFrame(options)
    options = options or {}
    local params = options.routeParams or {}
    local frame, parent, y = self:BeginMainTab("sessioncompare", "Session Compare", 3200, self:MainRouteOptions("tools.sessioncompare", options, { leftSessionId = params.leftSessionId, rightSessionId = params.rightSessionId }))
    local width = contentWidth(parent)
    local left = UI.Track(parent, CreateFrame("EditBox", nil, parent, "InputBoxTemplate"))
    left:SetSize(math.max(120, math.min(260, width / 2 - 60)), 24)
    left:SetAutoFocus(false)
    left:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
    left:SetText(tostring(params.leftSessionId or ""))
    local right = UI.Track(parent, CreateFrame("EditBox", nil, parent, "InputBoxTemplate"))
    right:SetSize(math.max(120, math.min(260, width / 2 - 60)), 24)
    right:SetAutoFocus(false)
    right:SetPoint("LEFT", left, "RIGHT", 10, 0)
    right:SetText(tostring(params.rightSessionId or ""))
    local open = UI.Track(parent, UI.CreateButton(nil, parent, "Open", 78, 24))
    open:SetPoint("LEFT", right, "RIGHT", 10, 0)
    UI.SetButtonAccent(open, "selected")
    open:SetScript("OnClick", function()
        Addon:NavigateToRoute("tools.sessioncompare", { leftSessionId = left:GetText(), rightSessionId = right:GetText() }, { replace = true })
    end)
    y = y - 44
    for _, row in ipairs(self.GetRaidSessionComparisonRows and self:GetRaidSessionComparisonRows(params.leftSessionId, params.rightSessionId, 100) or {}) do
        y = addCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, 66)
    end
    frame.scrollChild:SetHeight(math.max(3200, math.abs(y) + 80))
end

function Addon:ShowAssignmentMemoryQualityInFrame(encounter, options)
    options = options or {}
    local params = options.routeParams or {}
    encounter = resolveEncounter(self, encounter)
    if encounter then
        self.selectedEncounterId = encounter.id
        self.selectedRaidId = encounter.raidId
    end
    local raidId = params.raidId or (encounter and encounter.raidId) or routeRaidId(self, params)
    local frame, parent, y = self:BeginMainTab("assignmentquality", "Assignment Quality", 3600, self:MainRouteOptions("tools.assignmentquality", options, encounter and { encounterId = encounter.id, raidId = raidId } or { raidId = raidId }))
    y = addRaidSwitchButtons(parent, y, "tools.assignmentquality", raidId)
    for _, row in ipairs(self.GetAssignmentMemoryQualityRows and self:GetAssignmentMemoryQualityRows(raidId, encounter, 140) or {}) do
        y = addCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, 66)
    end
    frame.scrollChild:SetHeight(math.max(3600, math.abs(y) + 80))
end

function Addon:ShowRaidHealthScoreInFrame(options)
    options = options or {}
    local params = options.routeParams or {}
    local raidId = routeRaidId(self, params)
    local rows = self.GetRaidHealthScoreRows and self:GetRaidHealthScoreRows(raidId, 80) or {}
    local dangerCount = 0
    for _, row in ipairs(rows) do
        if row.state == "danger" then
            dangerCount = dangerCount + 1
        end
    end
    local frame, parent, y = self:BeginMainTab("raidhealth", "Raid Health", 2600, self:MainRouteOptions("tools.raidhealth", options, raidId and { raidId = raidId } or nil))
    y = addToolHero(parent, "Raid Health", "Single officer score from roster, assignments, loot, data, pace, and readiness.", y, {
        eyebrow = "Raid Night Control",
        state = dangerCount > 0 and "danger" or "selected",
        routeId = "tools.raidhealth",
        params = raidId and { raidId = raidId } or nil,
        badges = {
            { label = tostring(#rows) .. " signals", state = "selected", detail = "Health rows for the selected raid." },
            { label = tostring(dangerCount) .. " blockers", state = dangerCount > 0 and "danger" or "expanded", detail = "Rows currently marked as dangerous." },
        },
        primaryLabel = "Queue",
        primaryRoute = "tools.commandqueue",
        primaryParams = raidId and { raidId = raidId } or nil,
    })
    y = addToolActionStrip(parent, y, {
        { label = "Command Queue", detail = "Next action list built from this score.", routeId = "tools.commandqueue", params = raidId and { raidId = raidId } or nil, state = "selected", icon = "Interface\\Icons\\Ability_Warrior_RallyingCry" },
        { label = "Autopilot", detail = "Run raid-night flow from setup through recap.", routeId = "tools.raidautopilot", params = raidId and { raidId = raidId } or nil, state = "expanded", icon = "Interface\\Icons\\Ability_Hunter_Pathfinding" },
        { label = "Fix First", detail = "Ranked cleanup list across all blockers.", routeId = "tools.fixfirst", params = raidId and { raidId = raidId } or nil, state = "danger", icon = "Interface\\Icons\\INV_Misc_Wrench_01" },
        { label = "Roster", detail = "Player warnings, absence streaks, and loot pressure.", routeId = "tools.rosterhealth", params = raidId and { raidId = raidId } or nil, state = "expanded", icon = "Interface\\Icons\\INV_Misc_GroupLooking" },
    })
    y = addRaidSwitchButtons(parent, y, "tools.raidhealth", raidId)
    for _, row in ipairs(rows) do
        y = addCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, 66)
    end
    frame.scrollChild:SetHeight(math.max(2600, math.abs(y) + 80))
end

local function renderRowsTool(addon, tabId, title, routeId, options, rows, contentHeight, decor)
    local frame, parent, y = addon:BeginMainTab(tabId, title, contentHeight or 3000, addon:MainRouteOptions(routeId, options, options and options.routeParams or nil))
    if decor and decor.hero then
        y = addToolHero(parent, decor.hero.title or title, decor.hero.detail, y, decor.hero)
    end
    if decor and decor.actions then
        y = addToolActionStrip(parent, y, decor.actions)
    end
    if decor and decor.metrics then
        y = addToolMetricRow(parent, y, decor.metrics)
    end
    for _, row in ipairs(rows or {}) do
        y = addItemCardRow(parent, row, y, (row.routeId or row.actionId) and applyRouteOrAction or nil, row.itemId and 78 or 66)
    end
    frame.scrollChild:SetHeight(math.max(contentHeight or 3000, math.abs(y) + 80))
end

function Addon:ShowEnhancementResolverInFrame(options)
    options = options or {}
    local params = options.routeParams or {}
    local playerName = params.playerName or ""
    local frame, parent, y = self:BeginMainTab("enhancements", "Enhancement Names", 3400, self:MainRouteOptions("tools.enhancements", options, playerName ~= "" and { playerName = playerName } or nil))
    y = addPlayerSearch(parent, y, "Player", "tools.enhancements", playerName)
    y = addLine(parent, "Unknown entries can be named with /coach enhance enchant 2673 Mongoose or /coach enhance gem 24030 Runed Living Ruby.", y, "GameFontHighlightSmall", UI.Theme.textMuted)
    y = y - 8
    for _, row in ipairs(self.GetEnhancementResolverRows and self:GetEnhancementResolverRows(playerName, 160) or {}) do
        y = addCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, 66)
    end
    frame.scrollChild:SetHeight(math.max(3400, math.abs(y) + 80))
end

function Addon:ShowResolvedOfficerQueueInFrame(options)
    options = options or {}
    local params = options.routeParams or {}
    local frame, parent, y = self:BeginMainTab("resolvedqueue", "Resolved Queue", 4200, self:MainRouteOptions("tools.resolvedqueue", options, params))
    local x = 0
    x, y = addWrappedButton(parent, "Command Queue", x, y, 124, function()
        Addon:NavigateToRoute("tools.commandqueue")
    end, "danger")
    x, y = addWrappedButton(parent, "Decision History", x, y, 132, function()
        Addon:NavigateToRoute("tools.decisionhistory")
    end, "expanded")
    y = y - 42

    for _, row in ipairs(self.GetResolvedOfficerQueueRows and self:GetResolvedOfficerQueueRows(params.raidId, 160) or {}) do
        local height = 92
        local width = contentWidth(parent)
        local card = UI.Track(parent, UI.CreateCard(nil, parent, width, height, nil, row.state))
        card:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
        local title = UI.CreateText(card, tostring(row.label or "Queue row"), "GameFontNormal", width - 280, "LEFT")
        title:SetPoint("TOPLEFT", card, "TOPLEFT", 14, -10)
        title:SetTextColor(UI.Theme.gold.r, UI.Theme.gold.g, UI.Theme.gold.b, 1)
        local detail = UI.CreateText(card, tostring(row.detail or ""), "GameFontHighlightSmall", width - 28, "LEFT")
        detail:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -6)
        detail:SetTextColor(UI.Theme.textMuted.r, UI.Theme.textMuted.g, UI.Theme.textMuted.b, 1)
        local bx = width - 260
        for _, buttonData in ipairs({
            { "Done", "resolved", "expanded", 68 },
            { "Ignore", "ignored", "muted", 72 },
            { "Follow", "followup", "selected", 72 },
            { "Open", "open", "danger", 64 },
        }) do
            local button = UI.Track(card, UI.CreateButton(nil, card, buttonData[1], buttonData[4], 22))
            button:SetPoint("TOPLEFT", card, "TOPLEFT", bx, -10)
            UI.SetButtonAccent(button, buttonData[3])
            button:SetScript("OnClick", function()
                local ok, message = Addon:ResolveOfficerQueueItem(row.resolutionKey, buttonData[2], "")
                Addon:Print(message)
                if ok then
                    Addon:NavigateToRoute("tools.resolvedqueue", params, { replace = true })
                end
            end)
            bx = bx + buttonData[4] + 6
        end
        y = y - height - 10
    end
    frame.scrollChild:SetHeight(math.max(4200, math.abs(y) + 80))
end

function Addon:ShowBossAssignmentsV2InFrame(encounter, options)
    options = options or {}
    encounter = resolveEncounter(self, encounter)
    if encounter then
        self.selectedEncounterId = encounter.id
        self.selectedRaidId = encounter.raidId
    end
    local stageCount = encounter and #(encounter.stages or {}) or 0
    local actorCount = 0
    if encounter then
        for _, stage in ipairs(encounter.stages or {}) do
            actorCount = actorCount + #(stage.actorIds or {})
        end
    end
    local frame, parent, y = self:BeginMainTab("assignv2", "Boss Assignments V2", 4200, self:MainRouteOptions("tools.assignv2", options, encounter and { encounterId = encounter.id } or nil))
    y = addToolHero(parent, encounter and encounter.name or "Boss Assignments", "Per-phase owners, backups, actor jobs, acknowledgements, and failover planning for complex fights.", y, {
        eyebrow = "Boss Prep",
        state = encounter and "selected" or "muted",
        routeId = "tools.assignv2",
        params = encounter and { encounterId = encounter.id } or nil,
        texture = encounter and encounter.icon or nil,
        textureAlpha = encounter and 0.28 or 0.16,
        badges = {
            { label = tostring(stageCount) .. " phases", state = stageCount > 0 and "selected" or "muted", detail = "Fight stages available for assignment planning." },
            { label = tostring(actorCount) .. " actors", state = actorCount > 0 and "expanded" or "muted", detail = "Named actors or phase-specific assignment rows." },
            { label = encounter and tostring(encounter.raidName or encounter.raidId or "Raid") or "No boss", width = 150, state = encounter and "expanded" or "muted", detail = "Raid context for this assignment sheet." },
        },
        primaryLabel = "Autofill",
        primaryRoute = "tools.autofill",
        primaryParams = encounter and { encounterId = encounter.id } or nil,
    })
    y = addToolActionStrip(parent, y, {
        { label = "Autofill", detail = "Generate owners and backups from the current roster.", routeId = "tools.autofill", params = encounter and { encounterId = encounter.id } or nil, state = "expanded", icon = "Interface\\Icons\\INV_Misc_Note_05" },
        { label = "Assign Diff", detail = "Find missing owners, duplicate backups, and changed jobs.", routeId = "tools.assignmentdiff", params = encounter and { encounterId = encounter.id } or nil, state = "danger", icon = "Interface\\Icons\\INV_Misc_QuestionMark" },
        { label = "Quality", detail = "Measure assignment coverage and memory quality.", routeId = "tools.assignmentquality", params = encounter and { encounterId = encounter.id } or nil, state = "selected", icon = "Interface\\Icons\\Spell_Holy_RighteousFury" },
        { label = "Acks", detail = "Track accepted, declined, and pending assignments.", routeId = "tools.assignmentack", params = encounter and { encounterId = encounter.id } or nil, state = "selected", icon = "Interface\\Icons\\INV_Misc_Checkbox" },
    })
    if not encounter then
        y = addLine(parent, "Select a boss to show per-phase and per-actor assignment rows.", y, "GameFontHighlightSmall", UI.Theme.textMuted)
    else
        for _, stage in ipairs(encounter.stages or {}) do
            y = addLine(parent, tostring(stage.name or stage.id), y, "GameFontNormal", UI.Theme.gold)
            y = addLine(parent, tostring(stage.summary or ""), y, "GameFontHighlightSmall", UI.Theme.textMuted)
            for _, actorId in ipairs(stage.actorIds or {}) do
                local actor = findEncounterActor(encounter, actorId)
                y = addCardRow(parent, {
                    label = tostring(actor and actor.name or actorId),
                    detail = tostring(actor and actor.summary or stage.summary or "Assign owner, backup, position, and failover before pull."),
                    state = "selected",
                    routeId = "tools.autofill",
                    params = { encounterId = encounter.id },
                }, y, applyRouteOrAction, 66)
            end
        end
        for _, row in ipairs(self.GetAssignmentSuggestionRows and self:GetAssignmentSuggestionRows(encounter, 30) or {}) do
            y = addCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, 66)
        end
    end
    frame.scrollChild:SetHeight(math.max(4200, math.abs(y) + 80))
end

function Addon:ShowLootAtlasV2InFrame(options)
    options = options or {}
    local params = options.routeParams or {}
    params.mode = params.mode or "all"
    self:ShowLootBrowserInFrame({ routeParams = params, replace = options.replace, routeId = "tools.lootatlasv2", tabId = "lootatlasv2", title = "Loot Atlas V2" })
end

function Addon:ShowPlayerProfileFiltersInFrame(options)
    options = options or {}
    local params = options.routeParams or {}
    local playerName = params.playerName or ""
    local raidId = params.raidId or (self.GetCurrentRaidId and self:GetCurrentRaidId() or nil)
    local days = tonumber(params.days)
    local frame, parent, y = self:BeginMainTab("playerfilters", "Player Filters", 3400, self:MainRouteOptions("tools.playerfilters", options, { playerName = playerName, raidId = raidId, days = days }))
    y = addPlayerSearch(parent, y, "Player", "tools.playerfilters", playerName)
    local x = 0
    for _, candidateRaidId in ipairs(self.raidOrder or {}) do
        local raid = self.raids and self.raids[candidateRaidId]
        x, y = addWrappedButton(parent, raid and (raid.shortName or raid.name) or candidateRaidId, x, y, 108, function()
            Addon:NavigateToRoute("tools.playerfilters", { playerName = playerName, raidId = candidateRaidId, days = days }, { replace = true })
        end, candidateRaidId == raidId and "selected" or "expanded")
    end
    y = y - 42
    x = 0
    for _, window in ipairs({
        { "All Dates", nil, 92 },
        { "30d", 30, 58 },
        { "60d", 60, 58 },
        { "90d", 90, 58 },
    }) do
        x, y = addWrappedButton(parent, window[1], x, y, window[3], function()
            Addon:NavigateToRoute("tools.playerfilters", { playerName = playerName, raidId = raidId, days = window[2] }, { replace = true })
        end, days == window[2] and "selected" or "expanded")
    end
    y = y - 42
    for _, row in ipairs(self.GetPlayerProfileFilterRows and self:GetPlayerProfileFilterRows(playerName, raidId, 120, days) or {}) do
        y = addCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, 66)
    end
    frame.scrollChild:SetHeight(math.max(3400, math.abs(y) + 80))
end

function Addon:ShowRaidReviewInboxInFrame(options)
    options = options or {}
    local params = options.routeParams or {}
    local rows = self.GetRaidReviewInboxRows and self:GetRaidReviewInboxRows(params.sessionId, 160) or {}
    local lootRows = 0
    local dangerCount = 0
    for _, row in ipairs(rows) do
        if row.itemId then
            lootRows = lootRows + 1
        end
        if row.state == "danger" then
            dangerCount = dangerCount + 1
        end
    end
    renderRowsTool(self, "reviewinbox", "Raid Review Inbox", "tools.reviewinbox", options, rows, 4600, {
        hero = {
            title = "Raid Review Inbox",
            detail = "Post-raid follow-up list for loot, no-loot players, pull issues, adoption gaps, and officer recap work.",
            eyebrow = "Post Raid",
            state = dangerCount > 0 and "danger" or "selected",
            badges = {
                { label = tostring(#rows) .. " rows", state = "selected", detail = "Follow-up rows for the selected or latest raid." },
                { label = tostring(lootRows) .. " loot", state = lootRows > 0 and "expanded" or "muted", detail = "Rows with hoverable item context." },
                { label = tostring(dangerCount) .. " urgent", state = dangerCount > 0 and "danger" or "expanded", detail = "Rows marked as risk or blocker." },
            },
            primaryLabel = "Recap",
            primaryRoute = "tools.autorecap",
            primaryParams = params.sessionId and { sessionId = params.sessionId } or nil,
        },
        actions = {
            { label = "Scorecard", detail = "Clear time, boss tries, loot, and no-loot pressure.", routeId = "tools.scorecard", params = params.sessionId and { sessionId = params.sessionId } or nil, state = "selected", icon = "Interface\\Icons\\INV_Misc_Note_06" },
            { label = "Timeline", detail = "Replay the recorded raid chronology.", routeId = "tools.timelinev2", params = params.sessionId and { sessionId = params.sessionId } or nil, state = "expanded", icon = "Interface\\Icons\\INV_Misc_Hourglass_01" },
            { label = "Recap", detail = "Generate officer recap and next-week follow-ups.", routeId = "tools.autorecap", params = params.sessionId and { sessionId = params.sessionId } or nil, state = "expanded", icon = "Interface\\Icons\\INV_Scroll_03" },
            { label = "Improve", detail = "Per-player follow-up pack from loot, deaths, attendance, and gear.", routeId = "tools.improvementpack", params = params.sessionId and { sessionId = params.sessionId } or nil, state = "danger", icon = "Interface\\Icons\\Ability_Paladin_InfusionofLight" },
        },
    })
end

function Addon:ShowOfficerDecisionHistoryInFrame(options)
    renderRowsTool(self, "decisionhistory", "Decision History", "tools.decisionhistory", options or {}, self.GetOfficerDecisionHistoryRows and self:GetOfficerDecisionHistoryRows(160) or {}, 4600)
end

function Addon:ShowProgressionReadinessInFrame(encounter, options)
    options = options or {}
    encounter = resolveEncounter(self, encounter)
    local params = options.routeParams or {}
    local raidId = params.raidId or (encounter and encounter.raidId) or (self.GetCurrentRaidId and self:GetCurrentRaidId() or nil)
    local frame, parent, y = self:BeginMainTab("progressionready", "Progression Readiness", 4200, self:MainRouteOptions("tools.progressionready", options, encounter and { encounterId = encounter.id, raidId = raidId } or { raidId = raidId }))
    y = addRaidSwitchButtons(parent, y, "tools.progressionready", raidId)
    for _, row in ipairs(self.GetProgressionReadinessRows and self:GetProgressionReadinessRows(raidId, encounter, 160) or {}) do
        y = addCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, 70)
    end
    frame.scrollChild:SetHeight(math.max(4200, math.abs(y) + 80))
end

function Addon:ShowDataFreshnessInFrame(options)
    renderRowsTool(self, "datafreshness", "Data Freshness", "tools.datafreshness", options or {}, self.GetDataFreshnessRows and self:GetDataFreshnessRows(80) or {}, 2200)
end

function Addon:ShowClassRoleCheatSheetInFrame(encounter, options)
    options = options or {}
    local params = options.routeParams or {}
    encounter = resolveEncounter(self, encounter)
    local classFile = params.classFile
    local role = params.role or self.mainRole or "auto"
    local frame, parent, y = self:BeginMainTab("rolecheatsheet", "Role Cheat Sheet", 3600, self:MainRouteOptions("tools.rolecheatsheet", options, encounter and { encounterId = encounter.id, classFile = classFile, role = role } or params))
    local x = 0
    for _, roleName in ipairs({ "tank", "healer", "melee", "ranged", "special" }) do
        x, y = addWrappedButton(parent, roleName, x, y, 82, function()
            Addon:NavigateToRoute("tools.rolecheatsheet", encounter and { encounterId = encounter.id, classFile = classFile, role = roleName } or { role = roleName }, { replace = true })
        end, role == roleName and "selected" or "expanded")
    end
    y = y - 42
    for _, row in ipairs(self.GetClassRoleCheatSheetRows and self:GetClassRoleCheatSheetRows(encounter, classFile, role, 120) or {}) do
        y = addCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, 66)
    end
    frame.scrollChild:SetHeight(math.max(3600, math.abs(y) + 80))
end

function Addon:ShowReportExportVariantsInFrame(options)
    options = options or {}
    local params = options.routeParams or {}
    local frame, parent, y = self:BeginMainTab("exportvariants", "Export Variants", 2600, self:MainRouteOptions("tools.exportvariants", options, { sessionId = params.sessionId }))
    local x = 0
    for _, format in ipairs({ "discord", "csv", "attendance", "loot" }) do
        x, y = addWrappedButton(parent, format, x, y, 92, function()
            Addon:NavigateToRoute("memory.export", { sessionId = params.sessionId, format = format })
        end, "expanded")
    end
    y = y - 42
    for _, row in ipairs(self.GetReportExportVariantRows and self:GetReportExportVariantRows(params.sessionId, 40) or {}) do
        y = addCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, 66)
    end
    frame.scrollChild:SetHeight(math.max(2600, math.abs(y) + 80))
end

function Addon:ShowSavedVariablesGuardInFrame(options)
    local frame, parent, y = self:BeginMainTab("svguard", "SavedVariables Guard", 2800, self:MainRouteOptions("tools.svguard", options or {}))
    local x = 0
    for _, section in ipairs({ "safe", "ready", "cooldowns", "pulls", "gargul", "imports", "queue", "acks", "packv3", "watchdog", "trades", "tour" }) do
        x, y = addWrappedButton(parent, "Prune " .. section, x, y, 112, function()
            local ok, message = Addon:PruneSavedData(section)
            Addon:Print(message)
            if ok then
                Addon:NavigateToRoute("tools.svguard", nil, { replace = true })
            end
        end, section == "safe" and "selected" or "expanded")
    end
    y = y - 42
    for _, row in ipairs(self.GetSavedVariablesGuardRows and self:GetSavedVariablesGuardRows(100) or {}) do
        y = addCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, 66)
    end
    frame.scrollChild:SetHeight(math.max(2800, math.abs(y) + 80))
end

function Addon:ShowBossDataConfidenceScoreInFrame(encounter, options)
    options = options or {}
    local params = options.routeParams or {}
    encounter = params.encounterId and resolveEncounter(self, params.encounterId) or (encounter and resolveEncounter(self, encounter) or nil)
    if encounter then
        self.selectedEncounterId = encounter.id
        self.selectedRaidId = encounter.raidId
    end
    local raidId = params.raidId or (encounter and encounter.raidId) or routeRaidId(self, params)
    local frame, parent, y = self:BeginMainTab("bossdatascore", "Boss Data Score", 4200, self:MainRouteOptions("tools.bossdatascore", options, encounter and { encounterId = encounter.id, raidId = raidId } or (raidId and { raidId = raidId } or nil)))
    y = addRaidSwitchButtons(parent, y, "tools.bossdatascore", raidId)
    local x = 0
    x, y = addWrappedButton(parent, "Repair Inbox", x, y, 112, function()
        Addon:NavigateToRoute("tools.repairinbox", raidId and { raidId = raidId } or nil)
    end, "danger")
    x, y = addWrappedButton(parent, "Boss QA", x, y, 86, function()
        Addon:NavigateToRoute("tools.bossqachecklist", encounter and { encounterId = encounter.id, raidId = raidId } or (raidId and { raidId = raidId } or nil))
    end, "selected")
    x, y = addWrappedButton(parent, "Freshness", x, y, 90, function()
        Addon:NavigateToRoute("tools.datafreshness")
    end, "expanded")
    y = y - 42
    for _, row in ipairs(self.GetBossDataConfidenceScoreRows and self:GetBossDataConfidenceScoreRows(raidId, encounter, 180) or {}) do
        y = addCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, 70)
    end
    frame.scrollChild:SetHeight(math.max(4200, math.abs(y) + 80))
end

function Addon:ShowBiSWishlistIntelligenceInFrame(options)
    options = options or {}
    local params = options.routeParams or {}
    local playerName = params.playerName or ""
    local raidId = routeRaidId(self, params)
    local frame, parent, y = self:BeginMainTab("bisintel", "BiS Intelligence", 4200, self:MainRouteOptions("tools.bisintel", options, { playerName = playerName, raidId = raidId }))
    local width = contentWidth(parent)

    y = addLine(parent, "Player Filter", y, "GameFontNormal", UI.Theme.gold)
    local input = UI.Track(parent, CreateFrame("EditBox", nil, parent, "InputBoxTemplate"))
    input:SetSize(math.min(430, width - 120), 24)
    input:SetAutoFocus(false)
    input:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
    input:SetText(tostring(playerName or ""))
    input:SetScript("OnEscapePressed", function(self)
        self:ClearFocus()
    end)
    input:SetScript("OnEnterPressed", function(self)
        self:ClearFocus()
        Addon:NavigateToRoute("tools.bisintel", { playerName = self:GetText(), raidId = raidId }, { replace = true })
    end)
    local open = UI.Track(parent, UI.CreateButton(nil, parent, "Open", 74, 24))
    open:SetPoint("LEFT", input, "RIGHT", 10, 0)
    UI.SetButtonAccent(open, "selected")
    open:SetScript("OnClick", function()
        Addon:NavigateToRoute("tools.bisintel", { playerName = input:GetText(), raidId = raidId }, { replace = true })
    end)
    y = y - 44

    local x = 0
    for _, candidateRaidId in ipairs(self.raidOrder or {}) do
        local raid = self.raids and self.raids[candidateRaidId]
        x, y = addWrappedButton(parent, raid and (raid.shortName or raid.name) or candidateRaidId, x, y, 108, function()
            Addon:NavigateToRoute("tools.bisintel", { playerName = playerName, raidId = candidateRaidId }, { replace = true })
        end, candidateRaidId == raidId and "selected" or "expanded")
    end
    y = y - 42

    for _, row in ipairs(self.GetBiSWishlistIntelligenceRows and self:GetBiSWishlistIntelligenceRows(raidId, playerName, 180) or {}) do
        y = addItemCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, row.itemId and 78 or 66)
    end
    frame.scrollChild:SetHeight(math.max(4200, math.abs(y) + 80))
end

function Addon:ShowLiveLootCouncilV2InFrame(options)
    options = options or {}
    local params = options.routeParams or {}
    local itemValue = params.itemValue or params.itemId or ""
    local rows = self.GetLiveLootCouncilV2Rows and self:GetLiveLootCouncilV2Rows(itemValue ~= "" and itemValue or params.itemId, 160) or {}
    local itemRows = 0
    for _, row in ipairs(rows) do
        if row.itemId then
            itemRows = itemRows + 1
        end
    end
    local frame, parent, y = self:BeginMainTab("lootcouncilv2", "Loot Council V2", 3600, self:MainRouteOptions("tools.lootcouncilv2", options, itemValue ~= "" and { itemValue = itemValue, itemId = params.itemId } or nil))
    y = addToolHero(parent, itemValue ~= "" and "Loot Decision Context" or "Loot Council V2", "Icon-first epic loot decision page with need ranking, prior winners, wishlist pressure, receipts, and hoverable item rows.", y, {
        eyebrow = "Loot Workflow",
        state = itemValue ~= "" and "selected" or "expanded",
        routeId = "tools.lootcouncilv2",
        params = itemValue ~= "" and { itemValue = itemValue, itemId = params.itemId } or nil,
        badges = {
            { label = itemValue ~= "" and "Item selected" or "No item", width = 118, state = itemValue ~= "" and "selected" or "muted", detail = "Paste an item link or item id to scope the council view." },
            { label = tostring(#rows) .. " rows", state = "expanded", detail = "Decision signals currently visible." },
            { label = tostring(itemRows) .. " icons", state = itemRows > 0 and "selected" or "muted", detail = "Rows with native hoverable item icons." },
        },
        primaryLabel = "Loot Atlas",
        primaryRoute = "tools.lootatlasv2",
    })
    y = addItemSearch(parent, y, "tools.lootcouncilv2", itemValue)
    y = addToolActionStrip(parent, y, {
        { label = "Loot Atlas", detail = "Boss loot icons with source and RNG filters.", routeId = "tools.lootatlasv2", state = "expanded", icon = "Interface\\Icons\\INV_Box_01" },
        { label = "Who Needs", detail = "Rank players by wishlist, gear, and prior wins.", routeId = "tools.whoneeds", params = itemValue ~= "" and { itemValue = itemValue, itemId = params.itemId } or nil, state = "selected", icon = "Interface\\Icons\\INV_Misc_GroupLooking" },
        { label = "Receipt", detail = "Record why the decision was made.", routeId = "tools.lootreceipt", params = itemValue ~= "" and { itemValue = itemValue, itemId = params.itemId } or nil, state = "expanded", icon = "Interface\\Icons\\INV_Scroll_03" },
        { label = "Trade Safety", detail = "Before/after Gargul trade context.", routeId = "tools.tradesafety", params = itemValue ~= "" and { itemValue = itemValue, itemId = params.itemId } or nil, state = "danger", icon = "Interface\\Icons\\INV_Misc_Coin_01" },
    })
    for _, row in ipairs(rows) do
        y = addItemCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, row.itemId and 82 or 66)
    end
    frame.scrollChild:SetHeight(math.max(3600, math.abs(y) + 80))
end

function Addon:ShowRaidNightTimelineV2InFrame(options)
    options = options or {}
    local params = options.routeParams or {}
    local sessionId = params.sessionId or ""
    local frame, parent, y = self:BeginMainTab("timelinev2", "Timeline V2", 4200, self:MainRouteOptions("tools.timelinev2", options, sessionId ~= "" and { sessionId = sessionId } or nil))
    local width = contentWidth(parent)
    local input = UI.Track(parent, CreateFrame("EditBox", nil, parent, "InputBoxTemplate"))
    input:SetSize(math.min(430, width - 120), 24)
    input:SetAutoFocus(false)
    input:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
    input:SetText(tostring(sessionId or ""))
    input:SetScript("OnEscapePressed", function(self)
        self:ClearFocus()
    end)
    input:SetScript("OnEnterPressed", function(self)
        self:ClearFocus()
        Addon:NavigateToRoute("tools.timelinev2", { sessionId = self:GetText() }, { replace = true })
    end)
    local open = UI.Track(parent, UI.CreateButton(nil, parent, "Open", 74, 24))
    open:SetPoint("LEFT", input, "RIGHT", 10, 0)
    UI.SetButtonAccent(open, "selected")
    open:SetScript("OnClick", function()
        Addon:NavigateToRoute("tools.timelinev2", { sessionId = input:GetText() }, { replace = true })
    end)
    y = y - 44
    local x = 0
    x, y = addWrappedButton(parent, "Recorded Raids", x, y, 122, function()
        Addon:NavigateToRoute("memory.sessions")
    end, "expanded")
    x, y = addWrappedButton(parent, "Replay", x, y, 76, function()
        Addon:NavigateToRoute("tools.timelinereplay", sessionId ~= "" and { sessionId = sessionId } or nil)
    end, "selected")
    x, y = addWrappedButton(parent, "Pace", x, y, 66, function()
        Addon:NavigateToRoute("tools.raidpace", sessionId ~= "" and { sessionId = sessionId } or nil)
    end, "selected")
    y = y - 42
    for _, row in ipairs(self.GetRaidNightTimelineV2Rows and self:GetRaidNightTimelineV2Rows(sessionId, 180) or {}) do
        y = addItemCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, row.itemId and 78 or 66)
    end
    frame.scrollChild:SetHeight(math.max(4200, math.abs(y) + 80))
end

function Addon:ShowPlayerRiskRadarInFrame(options)
    local frame, parent, y = self:BeginMainTab("riskradar", "Player Risk Radar", 3600, self:MainRouteOptions("tools.riskradar", options or {}))
    local x = 0
    x, y = addWrappedButton(parent, "Risk List", x, y, 90, function()
        Addon:NavigateToRoute("tools.risk")
    end, "danger")
    x, y = addWrappedButton(parent, "Roster Health", x, y, 118, function()
        Addon:NavigateToRoute("tools.rosterhealth")
    end, "selected")
    x, y = addWrappedButton(parent, "Absences", x, y, 88, function()
        Addon:NavigateToRoute("tools.absencestreaks")
    end, "danger")
    y = y - 42
    for _, row in ipairs(self.GetPlayerRiskRadarRows and self:GetPlayerRiskRadarRows(160) or {}) do
        y = addCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, 68)
    end
    frame.scrollChild:SetHeight(math.max(3600, math.abs(y) + 80))
end

function Addon:ShowAssignmentAcknowledgementInFrame(encounter, options)
    options = options or {}
    local params = options.routeParams or {}
    encounter = resolveEncounter(self, encounter or params.encounterId)
    if encounter then
        self.selectedEncounterId = encounter.id
        self.selectedRaidId = encounter.raidId
    end
    local frame, parent, y = self:BeginMainTab("assignmentack", "Assignment Acknowledgements", 4200, self:MainRouteOptions("tools.assignmentack", options, encounter and { encounterId = encounter.id } or nil))
    local x = 0
    x, y = addWrappedButton(parent, "Assign V2", x, y, 86, function()
        Addon:NavigateToRoute("tools.assignv2", encounter and { encounterId = encounter.id } or nil)
    end, "danger")
    x, y = addWrappedButton(parent, "Autofill", x, y, 82, function()
        Addon:NavigateToRoute("tools.autofill", encounter and { encounterId = encounter.id } or nil)
    end, "expanded")
    x, y = addWrappedButton(parent, "Checklist", x, y, 88, function()
        Addon:NavigateToRoute("tools.phasechecklist", encounter and { encounterId = encounter.id } or nil)
    end, "selected")
    y = y - 42

    for _, row in ipairs(self.GetAssignmentAcknowledgementRows and self:GetAssignmentAcknowledgementRows(encounter, 160) or {}) do
        if row.playerName and row.encounterId then
            local width = contentWidth(parent)
            local height = 92
            local card = UI.Track(parent, UI.CreateCard(nil, parent, width, height, nil, row.state))
            card:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
            local title = UI.CreateText(card, tostring(row.label or "Assignment"), "GameFontNormal", width - 306, "LEFT")
            title:SetPoint("TOPLEFT", card, "TOPLEFT", 14, -10)
            title:SetTextColor(UI.Theme.gold.r, UI.Theme.gold.g, UI.Theme.gold.b, 1)
            local detail = UI.CreateText(card, tostring(row.detail or ""), "GameFontHighlightSmall", width - 28, "LEFT")
            detail:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -6)
            detail:SetTextColor(UI.Theme.textMuted.r, UI.Theme.textMuted.g, UI.Theme.textMuted.b, 1)
            local bx = width - 288
            for _, buttonData in ipairs({
                { "Accept", "accepted", "expanded", 70 },
                { "Decline", "declined", "danger", 76 },
                { "Pending", "pending", "selected", 78 },
                { "Clear", "clear", "muted", 62 },
            }) do
                local button = UI.Track(card, UI.CreateButton(nil, card, buttonData[1], buttonData[4], 22))
                button:SetPoint("TOPLEFT", card, "TOPLEFT", bx, -10)
                UI.SetButtonAccent(button, buttonData[3])
                button:SetScript("OnClick", function()
                    local ok, message = Addon:SetAssignmentAcknowledgement(row.encounterId, row.playerName, buttonData[2], "")
                    Addon:Print(message)
                    if ok then
                        Addon:NavigateToRoute("tools.assignmentack", { encounterId = row.encounterId }, { replace = true })
                    end
                end)
                bx = bx + buttonData[4] + 6
            end
            y = y - height - 10
        else
            y = addCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, 66)
        end
    end
    frame.scrollChild:SetHeight(math.max(4200, math.abs(y) + 80))
end

function Addon:ShowPhasePullChecklistInFrame(encounter, options)
    encounter = resolveEncounter(self, encounter)
    if encounter then
        self.selectedEncounterId = encounter.id
        self.selectedRaidId = encounter.raidId
    end
    local frame, parent, y = self:BeginMainTab("phasechecklist", "Phase Pull Checklist", 4200, self:MainRouteOptions("tools.phasechecklist", options, encounter and { encounterId = encounter.id } or nil))
    local x = 0
    x, y = addWrappedButton(parent, "Boss Guide", x, y, 102, function()
        Addon:NavigateToRoute(encounter and "boss.guide" or "raids.home", encounter and { encounterId = encounter.id, section = "overview" } or nil)
    end, encounter and "selected" or "muted")
    x, y = addWrappedButton(parent, "Assign V2", x, y, 86, function()
        Addon:NavigateToRoute("tools.assignv2", encounter and { encounterId = encounter.id } or nil)
    end, "danger")
    x, y = addWrappedButton(parent, "Ack", x, y, 60, function()
        Addon:NavigateToRoute("tools.assignmentack", encounter and { encounterId = encounter.id } or nil)
    end, "selected")
    x, y = addWrappedButton(parent, "Pre-Pull", x, y, 84, function()
        Addon:NavigateToRoute("tools.prepull", encounter and { encounterId = encounter.id } or nil)
    end, "expanded")
    y = y - 42
    for _, row in ipairs(self.GetPhasePullChecklistRows and self:GetPhasePullChecklistRows(encounter, 180) or {}) do
        y = addCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, 68)
    end
    frame.scrollChild:SetHeight(math.max(4200, math.abs(y) + 80))
end

function Addon:ShowRoleCheatSheetV2InFrame(encounter, options)
    options = options or {}
    local params = options.routeParams or {}
    encounter = resolveEncounter(self, encounter or params.encounterId)
    if encounter then
        self.selectedEncounterId = encounter.id
        self.selectedRaidId = encounter.raidId
    end
    local classFile = params.classFile
    local role = params.role or self.mainRole or "auto"
    local frame, parent, y = self:BeginMainTab("rolecheatsheetv2", "Role Cheat Sheet V2", 4200, self:MainRouteOptions("tools.rolecheatsheetv2", options, encounter and { encounterId = encounter.id, classFile = classFile, role = role } or { classFile = classFile, role = role }))
    local x = 0
    for _, roleName in ipairs({ "tank", "healer", "melee", "ranged", "special" }) do
        x, y = addWrappedButton(parent, roleName, x, y, 82, function()
            Addon:NavigateToRoute("tools.rolecheatsheetv2", encounter and { encounterId = encounter.id, classFile = classFile, role = roleName } or { classFile = classFile, role = roleName }, { replace = true })
        end, role == roleName and "selected" or "expanded")
    end
    y = y - 42
    for _, row in ipairs(self.GetRoleCheatSheetV2Rows and self:GetRoleCheatSheetV2Rows(encounter, classFile, role, 160) or {}) do
        y = addCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, 68)
    end
    frame.scrollChild:SetHeight(math.max(4200, math.abs(y) + 80))
end

function Addon:ShowDataRepairInboxInFrame(options)
    options = options or {}
    local params = options.routeParams or {}
    local raidId = routeRaidId(self, params)
    local rows = self.GetDataRepairInboxRows and self:GetDataRepairInboxRows(raidId, 180) or {}
    local dangerCount = 0
    for _, row in ipairs(rows) do
        if row.state == "danger" then
            dangerCount = dangerCount + 1
        end
    end
    local frame, parent, y = self:BeginMainTab("repairinbox", "Data Repair Inbox", 4600, self:MainRouteOptions("tools.repairinbox", options, raidId and { raidId = raidId } or nil))
    y = addToolHero(parent, "Data Repair Inbox", "One inbox for boss confidence gaps, freshness, route smoke, source audit, storage pressure, and generated fix rows.", y, {
        eyebrow = "Data Quality",
        state = dangerCount > 0 and "danger" or "selected",
        routeId = "tools.repairinbox",
        params = raidId and { raidId = raidId } or nil,
        badges = {
            { label = tostring(#rows) .. " checks", state = "selected", detail = "Data checks currently visible." },
            { label = tostring(dangerCount) .. " critical", state = dangerCount > 0 and "danger" or "expanded", detail = "Checks requiring cleanup before trusting the data." },
        },
        primaryLabel = "Fix Queue",
        primaryRoute = "tools.datafixqueue",
        primaryParams = raidId and { raidId = raidId } or nil,
    })
    y = addToolActionStrip(parent, y, {
        { label = "Boss Score", detail = "Strict boss data score for spell ids, icons, phases, loot, and models.", routeId = "tools.bossdatascore", params = raidId and { raidId = raidId } or nil, state = "danger", icon = "Interface\\Icons\\Spell_Holy_BorrowedTime" },
        { label = "Fix Queue", detail = "Ranked cleanup rows from QA and data audits.", routeId = "tools.datafixqueue", params = raidId and { raidId = raidId } or nil, state = "danger", icon = "Interface\\Icons\\INV_Misc_Wrench_01" },
        { label = "Smoke", detail = "Open and validate major addon routes.", routeId = "tools.routesmoke", state = "expanded", icon = "Interface\\Icons\\INV_Misc_EngGizmos_19" },
        { label = "Freshness", detail = "Generated metadata and local source-age checks.", routeId = "tools.datafreshness", state = "selected", icon = "Interface\\Icons\\INV_Misc_Hourglass_01" },
    })
    y = addRaidSwitchButtons(parent, y, "tools.repairinbox", raidId)
    for _, row in ipairs(rows) do
        y = addCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, 68)
    end
    frame.scrollChild:SetHeight(math.max(4600, math.abs(y) + 80))
end

function Addon:ShowOfficerSyncV3InFrame(options)
    options = options or {}
    local params = options.routeParams or {}
    local raidId = routeRaidId(self, params)
    local privacyLevel = params.privacyLevel or (self.GetOfficerSyncV3PrivacyLevel and self:GetOfficerSyncV3PrivacyLevel()) or "private"
    local frame, parent, y = self:BeginMainTab("syncv3", "Officer Sync v3", 3600, self:MainRouteOptions("tools.syncv3", options, raidId and { raidId = raidId, privacyLevel = privacyLevel } or { privacyLevel = privacyLevel }))
    local width = contentWidth(parent)
    y = addRaidSwitchButtons(parent, y, "tools.syncv3", raidId)
    local x = 0
    for _, data in ipairs({
        { "Public", "public", 78 },
        { "Officer", "officer", 82 },
        { "Private", "private", 82 },
    }) do
        x, y = addWrappedButton(parent, data[1], x, y, data[3], function()
            if Addon.SetOfficerSyncV3PrivacyLevel then
                Addon:SetOfficerSyncV3PrivacyLevel(data[2])
            end
            Addon:NavigateToRoute("tools.syncv3", raidId and { raidId = raidId, privacyLevel = data[2] } or { privacyLevel = data[2] }, { replace = true })
        end, privacyLevel == data[2] and "selected" or "expanded")
    end
    x, y = addWrappedButton(parent, "Privacy", x, y, 82, function()
        Addon:NavigateToRoute("tools.syncprivacy", raidId and { raidId = raidId, privacyLevel = privacyLevel } or { privacyLevel = privacyLevel })
    end, "expanded")
    y = y - 42
    for _, row in ipairs(self.GetOfficerSyncV3Rows and self:GetOfficerSyncV3Rows(raidId, 100, privacyLevel) or {}) do
        y = addCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, 66)
    end
    y = y - 8

    local export = self.ExportOfficerSyncPackV3 and self:ExportOfficerSyncPackV3(raidId, privacyLevel) or ""
    y = addLine(parent, "Export - " .. tostring(privacyLevel), y, "GameFontNormal", UI.Theme.gold)
    local exportBox = UI.Track(parent, CreateFrame("EditBox", nil, parent, "InputBoxTemplate"))
    exportBox:SetSize(math.min(620, width - 120), 24)
    exportBox:SetAutoFocus(false)
    exportBox:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
    exportBox:SetText(tostring(export or ""))
    local print = UI.Track(parent, UI.CreateButton(nil, parent, "Print", 74, 24))
    print:SetPoint("LEFT", exportBox, "RIGHT", 10, 0)
    UI.SetButtonAccent(print, "expanded")
    print:SetScript("OnClick", function()
        Addon:Print(tostring(export or ""))
    end)
    y = y - 48

    y = addLine(parent, "Import", y, "GameFontNormal", UI.Theme.gold)
    local importBox = UI.Track(parent, CreateFrame("EditBox", nil, parent, "InputBoxTemplate"))
    importBox:SetSize(math.min(620, width - 120), 24)
    importBox:SetAutoFocus(false)
    importBox:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
    local import = UI.Track(parent, UI.CreateButton(nil, parent, "Import", 74, 24))
    import:SetPoint("LEFT", importBox, "RIGHT", 10, 0)
    UI.SetButtonAccent(import, "selected")
    import:SetScript("OnClick", function()
        local ok, message = Addon:ImportOfficerSyncPackV3(importBox:GetText())
        Addon:Print(message)
        if ok then
            Addon:NavigateToRoute("tools.syncv3", raidId and { raidId = raidId, privacyLevel = privacyLevel } or { privacyLevel = privacyLevel }, { replace = true })
        end
    end)
    y = y - 44
    y = addLine(parent, "Public exports selected strategies only. Officer adds acknowledgements and queue state. Private adds player tags, notes, and wishlists.", y, "GameFontHighlightSmall", UI.Theme.textMuted)
    frame.scrollChild:SetHeight(math.max(3600, math.abs(y) + 80))
end

function Addon:ShowCompactRaidModeInFrame(options)
    local frame, parent, y = self:BeginMainTab("compactmode", "Compact Raid Mode", 2200, self:MainRouteOptions("tools.compactmode", options or {}))
    local x = 0
    x, y = addWrappedButton(parent, "Enable", x, y, 78, function()
        local ok, message = Addon:SetCompactRaidModeEnabled(true)
        Addon:Print(message)
        if ok then
            Addon:NavigateToRoute("tools.compactmode", nil, { replace = true })
        end
    end, self:GetSetting("minimalCombatMode") and "selected" or "expanded")
    x, y = addWrappedButton(parent, "Disable", x, y, 82, function()
        local ok, message = Addon:SetCompactRaidModeEnabled(false)
        Addon:Print(message)
        if ok then
            Addon:NavigateToRoute("tools.compactmode", nil, { replace = true })
        end
    end, self:GetSetting("minimalCombatMode") and "danger" or "selected")
    x, y = addWrappedButton(parent, "Live Raid", x, y, 88, function()
        Addon:NavigateToRoute("live.dashboard")
    end, "expanded")
    y = y - 42
    for _, row in ipairs(self.GetCompactRaidModeRows and self:GetCompactRaidModeRows(100) or {}) do
        y = addItemCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, row.itemId and 78 or 66)
    end
    frame.scrollChild:SetHeight(math.max(2200, math.abs(y) + 80))
end

function Addon:ShowDemoHarnessInFrame(options)
    local frame, parent, y = self:BeginMainTab("demoharness", "Demo Harness", 2600, self:MainRouteOptions("tools.demoharness", options or {}))
    local x = 0
    x, y = addWrappedButton(parent, "Seed", x, y, 70, function()
        local ok, message = Addon:SeedRaidMemorySandbox()
        Addon:Print(message)
        if ok then
            Addon:NavigateToRoute("tools.demoharness", nil, { replace = true })
        end
    end, "expanded")
    x, y = addWrappedButton(parent, "Clear", x, y, 70, function()
        local ok, message = Addon:ClearRaidMemorySandbox()
        Addon:Print(message)
        if ok then
            Addon:NavigateToRoute("tools.demoharness", nil, { replace = true })
        end
    end, "danger")
    x, y = addWrappedButton(parent, "Smoke", x, y, 78, function()
        local ok, message = Addon:RunRouteSmokeTest()
        Addon:Print(message)
        if ok then
            Addon:NavigateToRoute("tools.demoharness", nil, { replace = true })
        end
    end, "selected")
    x, y = addWrappedButton(parent, "Sandbox", x, y, 90, function()
        Addon:NavigateToRoute("tools.sandbox")
    end, "expanded")
    y = y - 42
    for _, row in ipairs(self.GetDemoHarnessRows and self:GetDemoHarnessRows(120) or {}) do
        y = addCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, 68)
    end
    frame.scrollChild:SetHeight(math.max(2600, math.abs(y) + 80))
end

function Addon:ShowRoleHomeModeInFrame(options)
    options = options or {}
    local params = options.routeParams or {}
    local frame, parent, y = self:BeginMainTab("rolemode", "Role Home Mode", 2400, self:MainRouteOptions("tools.rolemode", options or {}))
    local currentMode = self.GetRoleHomeMode and self:GetRoleHomeMode() or "auto"
    local x = 0
    for _, data in ipairs({
        { "Auto", "auto", 68 },
        { "Raid Lead", "raid_leader", 98 },
        { "Loot Master", "loot_master", 112 },
        { "Class Lead", "class_lead", 98 },
        { "Raider", "raider", 76 },
    }) do
        x, y = addWrappedButton(parent, data[1], x, y, data[3], function()
            local ok, message = Addon:SetRoleHomeMode(data[2])
            Addon:Print(message)
            if ok then
                Addon:NavigateToRoute("tools.rolemode", { mode = data[2] }, { replace = true })
            end
        end, (currentMode == data[2] or params.mode == data[2]) and "selected" or "expanded")
    end
    y = y - 42
    for _, row in ipairs(self.GetRoleHomeModeRows and self:GetRoleHomeModeRows(90) or {}) do
        y = addItemCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, row.itemId and 78 or 66)
    end
    frame.scrollChild:SetHeight(math.max(2400, math.abs(y) + 80))
end

function Addon:ShowPullReadinessBroadcastInFrame(encounter, options)
    options = options or {}
    local params = options.routeParams or {}
    encounter = resolveEncounter(self, encounter or params.encounterId)
    if encounter then
        self.selectedEncounterId = encounter.id
        self.selectedRaidId = encounter.raidId
    end
    local raidId = params.raidId or (encounter and encounter.raidId) or routeRaidId(self, params)
    local frame, parent, y = self:BeginMainTab("pullbroadcast", "Pull Broadcast", 2600, self:MainRouteOptions("tools.pullbroadcast", options, encounter and { encounterId = encounter.id, raidId = raidId } or (raidId and { raidId = raidId } or nil)))
    local x = 0
    x, y = addWrappedButton(parent, "Send", x, y, 68, function()
        local _, message = Addon:BroadcastPullReadinessSummary(encounter, raidId)
        Addon:Print(message)
    end, encounter and "selected" or "muted")
    x, y = addWrappedButton(parent, "Print", x, y, 70, function()
        for _, line in ipairs(Addon:BuildPullReadinessBroadcastLines(encounter, raidId)) do
            Addon:Print(line)
        end
    end, "expanded")
    x, y = addWrappedButton(parent, "Fix First", x, y, 88, function()
        Addon:NavigateToRoute("tools.fixfirst", encounter and { encounterId = encounter.id, raidId = raidId } or (raidId and { raidId = raidId } or nil))
    end, "danger")
    x, y = addWrappedButton(parent, "Voice", x, y, 72, function()
        Addon:NavigateToRoute("tools.voicescript", encounter and { encounterId = encounter.id } or nil)
    end, "selected")
    y = y - 42
    for _, row in ipairs(self.GetPullReadinessBroadcastRows and self:GetPullReadinessBroadcastRows(encounter, raidId, 120) or {}) do
        y = addCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, 66)
    end
    frame.scrollChild:SetHeight(math.max(2600, math.abs(y) + 80))
end

function Addon:ShowObservedGuideRealityInFrame(encounter, options)
    options = options or {}
    local params = options.routeParams or {}
    encounter = resolveEncounter(self, encounter or params.encounterId)
    if encounter then
        self.selectedEncounterId = encounter.id
        self.selectedRaidId = encounter.raidId
    end
    local frame, parent, y = self:BeginMainTab("guidereality", "Observed Guide Reality", 4200, self:MainRouteOptions("tools.guidereality", options, encounter and { encounterId = encounter.id } or nil))
    local x = 0
    x, y = addWrappedButton(parent, "Boss Guide", x, y, 102, function()
        Addon:NavigateToRoute(encounter and "boss.guide" or "raids.home", encounter and { encounterId = encounter.id, section = "mechanics" } or nil)
    end, encounter and "selected" or "muted")
    x, y = addWrappedButton(parent, "Timer Audit", x, y, 98, function()
        Addon:NavigateToRoute("tools.timeraudit", encounter and { encounterId = encounter.id } or nil)
    end, encounter and "danger" or "muted")
    x, y = addWrappedButton(parent, "Personal", x, y, 88, function()
        Addon:NavigateToRoute("tools.personalcoach", encounter and { encounterId = encounter.id } or nil)
    end, "expanded")
    y = y - 42
    for _, row in ipairs(self.GetObservedGuideRealityRows and self:GetObservedGuideRealityRows(encounter, 180) or {}) do
        y = addCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, 72)
    end
    frame.scrollChild:SetHeight(math.max(4200, math.abs(y) + 80))
end

function Addon:ShowOfficerSyncPrivacyInFrame(options)
    options = options or {}
    local params = options.routeParams or {}
    local raidId = routeRaidId(self, params)
    local currentLevel = params.privacyLevel or (self.GetOfficerSyncV3PrivacyLevel and self:GetOfficerSyncV3PrivacyLevel()) or "private"
    local frame, parent, y = self:BeginMainTab("syncprivacy", "Sync v3 Privacy", 2400, self:MainRouteOptions("tools.syncprivacy", options, raidId and { raidId = raidId, privacyLevel = currentLevel } or { privacyLevel = currentLevel }))
    y = addRaidSwitchButtons(parent, y, "tools.syncprivacy", raidId)
    local x = 0
    for _, data in ipairs({
        { "Public", "public", 78 },
        { "Officer", "officer", 82 },
        { "Private", "private", 82 },
    }) do
        x, y = addWrappedButton(parent, data[1], x, y, data[3], function()
            local ok, message = Addon:SetOfficerSyncV3PrivacyLevel(data[2])
            Addon:Print(message)
            if ok then
                Addon:NavigateToRoute("tools.syncprivacy", raidId and { raidId = raidId, privacyLevel = data[2] } or { privacyLevel = data[2] }, { replace = true })
            end
        end, currentLevel == data[2] and "selected" or "expanded")
    end
    x, y = addWrappedButton(parent, "Open Sync", x, y, 98, function()
        Addon:NavigateToRoute("tools.syncv3", raidId and { raidId = raidId, privacyLevel = currentLevel } or { privacyLevel = currentLevel })
    end, "selected")
    y = y - 42
    for _, row in ipairs(self.GetOfficerSyncPrivacyRows and self:GetOfficerSyncPrivacyRows(raidId, 80) or {}) do
        y = addCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, 70)
    end
    frame.scrollChild:SetHeight(math.max(2400, math.abs(y) + 80))
end

function Addon:ShowRuntimeWatchdogInFrame(options)
    local frame, parent, y = self:BeginMainTab("watchdog", "Raid Error Watchdog", 3600, self:MainRouteOptions("tools.watchdog", options or {}))
    local x = 0
    x, y = addWrappedButton(parent, "Smoke", x, y, 76, function()
        local ok, message = Addon:RunRouteSmokeTest()
        Addon:Print(message)
        if ok then
            Addon:NavigateToRoute("tools.watchdog", nil, { replace = true })
        end
    end, "danger")
    x, y = addWrappedButton(parent, "Clear", x, y, 70, function()
        local ok, message = Addon:ClearRuntimeWatchdogEvents()
        Addon:Print(message)
        if ok then
            Addon:NavigateToRoute("tools.watchdog", nil, { replace = true })
        end
    end, "expanded")
    x, y = addWrappedButton(parent, "SV Guard", x, y, 88, function()
        Addon:NavigateToRoute("tools.svguard")
    end, "selected")
    y = y - 42
    local rows = self.GetRuntimeWatchdogRows and self:GetRuntimeWatchdogRows(160) or {}
    rows, y = prepareActionRows(parent, y, "tools.watchdog", nil, rows, options or {})
    for _, row in ipairs(rows) do
        y = addCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, 68)
    end
    frame.scrollChild:SetHeight(math.max(3600, math.abs(y) + 80))
end

function Addon:ShowFixFirstInFrame(encounter, options)
    options = options or {}
    local params = options.routeParams or {}
    encounter = resolveEncounter(self, encounter or params.encounterId)
    if encounter then
        self.selectedEncounterId = encounter.id
        self.selectedRaidId = encounter.raidId
    end
    local raidId = params.raidId or (encounter and encounter.raidId) or routeRaidId(self, params)
    local routeParams = encounter and { encounterId = encounter.id, raidId = raidId } or (raidId and { raidId = raidId } or nil)
    local frame, parent, y = self:BeginMainTab("fixfirst", "Fix First", 5200, self:MainRouteOptions("tools.fixfirst", options, routeParams))
    y = addRaidSwitchButtons(parent, y, "tools.fixfirst", raidId)
    local x = 0
    x, y = addWrappedButton(parent, "Pull", x, y, 62, function()
        Addon:NavigateToRoute("tools.pullbroadcast", encounter and { encounterId = encounter.id, raidId = raidId } or (raidId and { raidId = raidId } or nil))
    end, "selected")
    x, y = addWrappedButton(parent, "Watchdog", x, y, 92, function()
        Addon:NavigateToRoute("tools.watchdog")
    end, "danger")
    x, y = addWrappedButton(parent, "Repair", x, y, 80, function()
        Addon:NavigateToRoute("tools.repairinbox", raidId and { raidId = raidId } or nil)
    end, "danger")
    x, y = addWrappedButton(parent, "Trade", x, y, 70, function()
        Addon:NavigateToRoute("tools.tradesafety")
    end, "expanded")
    y = y - 42
    local rows = self.GetFixFirstRows and self:GetFixFirstRows(raidId, encounter, 220) or {}
    rows, y = prepareActionRows(parent, y, "tools.fixfirst", routeParams, rows, options)
    for _, row in ipairs(rows) do
        y = addItemCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, row.itemId and 82 or 70)
    end
    frame.scrollChild:SetHeight(math.max(5200, math.abs(y) + 80))
end

function Addon:ShowPersonalWeaknessCoachingInFrame(encounter, options)
    options = options or {}
    local params = options.routeParams or {}
    encounter = resolveEncounter(self, encounter or params.encounterId)
    if encounter then
        self.selectedEncounterId = encounter.id
        self.selectedRaidId = encounter.raidId
    end
    local playerName = params.playerName or defaultPlayerName(options)
    local frame, parent, y = self:BeginMainTab("personalcoach", "Personal Weakness Coach", 3600, self:MainRouteOptions("tools.personalcoach", options, { playerName = playerName, encounterId = encounter and encounter.id or nil }))
    local x = 0
    x, y = addWrappedButton(parent, "Boss Guide", x, y, 102, function()
        Addon:NavigateToRoute(encounter and "boss.guide" or "raids.home", encounter and { encounterId = encounter.id, section = "mechanics" } or nil)
    end, encounter and "selected" or "muted")
    x, y = addWrappedButton(parent, "Pull Replay", x, y, 100, function()
        Addon:NavigateToRoute("tools.pullreplay", encounter and { encounterId = encounter.id } or nil)
    end, "danger")
    y = y - 42
    y = addPlayerSearch(parent, y, "Player", "tools.personalcoach", playerName, encounter and { encounterId = encounter.id, raidId = encounter.raidId } or nil)
    for _, row in ipairs(self.GetPersonalWeaknessCoachingRows and self:GetPersonalWeaknessCoachingRows(encounter, playerName, 140) or {}) do
        y = addCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, 74)
    end
    frame.scrollChild:SetHeight(math.max(3600, math.abs(y) + 80))
end

function Addon:ShowLootTradeSafetyInFrame(options)
    options = options or {}
    local params = options.routeParams or {}
    local itemValue = params.itemValue or params.itemId or ""
    local frame, parent, y = self:BeginMainTab("tradesafety", "Loot Trade Safety", 4200, self:MainRouteOptions("tools.tradesafety", options, itemValue ~= "" and { itemValue = itemValue, itemId = params.itemId } or nil))
    y = addItemSearch(parent, y, "tools.tradesafety", itemValue)
    local x = 0
    x, y = addWrappedButton(parent, "Council", x, y, 82, function()
        Addon:NavigateToRoute("tools.lootcouncilv2", itemValue ~= "" and { itemValue = itemValue, itemId = params.itemId } or nil)
    end, "selected")
    x, y = addWrappedButton(parent, "Receipt", x, y, 82, function()
        Addon:NavigateToRoute("tools.lootreceipt", itemValue ~= "" and { itemValue = itemValue, itemId = params.itemId } or nil)
    end, "expanded")
    x, y = addWrappedButton(parent, "Who Needs", x, y, 98, function()
        Addon:NavigateToRoute("tools.whoneeds", itemValue ~= "" and { itemValue = itemValue, itemId = params.itemId } or nil)
    end, "danger")
    x, y = addWrappedButton(parent, "Clear", x, y, 70, function()
        local ok, message = Addon:ClearLootTradeSafetyRows()
        Addon:Print(message)
        if ok then
            Addon:NavigateToRoute("tools.tradesafety", itemValue ~= "" and { itemValue = itemValue, itemId = params.itemId } or nil, { replace = true })
        end
    end, "expanded")
    y = y - 42
    for _, row in ipairs(self.GetLootTradeSafetyRows and self:GetLootTradeSafetyRows(itemValue ~= "" and itemValue or params.itemId, 180) or {}) do
        y = addItemCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, row.itemId and 82 or 70)
    end
    frame.scrollChild:SetHeight(math.max(4200, math.abs(y) + 80))
end

function Addon:ShowRaidLeadVoiceScriptInFrame(encounter, options)
    options = options or {}
    local params = options.routeParams or {}
    encounter = resolveEncounter(self, encounter or params.encounterId)
    if encounter then
        self.selectedEncounterId = encounter.id
        self.selectedRaidId = encounter.raidId
    end
    local frame, parent, y = self:BeginMainTab("voicescript", "Raid Lead Voice Script", 3200, self:MainRouteOptions("tools.voicescript", options, encounter and { encounterId = encounter.id } or nil))
    local x = 0
    x, y = addWrappedButton(parent, "Send", x, y, 68, function()
        local _, message = Addon:SendRaidLeadVoiceScript(encounter)
        Addon:Print(message)
    end, encounter and "selected" or "muted")
    x, y = addWrappedButton(parent, "Print", x, y, 70, function()
        for _, line in ipairs(Addon:BuildRaidLeadVoiceScriptLines(encounter)) do
            Addon:Print(line)
        end
    end, "expanded")
    x, y = addWrappedButton(parent, "Guide", x, y, 72, function()
        Addon:NavigateToRoute(encounter and "boss.guide" or "raids.home", encounter and { encounterId = encounter.id, section = "overview" } or nil)
    end, encounter and "selected" or "muted")
    x, y = addWrappedButton(parent, "Broadcast", x, y, 96, function()
        Addon:NavigateToRoute("tools.pullbroadcast", encounter and { encounterId = encounter.id, raidId = encounter.raidId } or nil)
    end, "selected")
    y = y - 42
    for _, row in ipairs(self.GetRaidLeadVoiceScriptRows and self:GetRaidLeadVoiceScriptRows(encounter, 120) or {}) do
        y = addCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, 72)
    end
    frame.scrollChild:SetHeight(math.max(3200, math.abs(y) + 80))
end

function Addon:ShowFirstRunDemoTourInFrame(options)
    local frame, parent, y = self:BeginMainTab("demotour", "First-Run Demo Tour", 2600, self:MainRouteOptions("tools.demotour", options or {}))
    local x = 0
    for _, data in ipairs({
        { "Start", "start", 72, "selected" },
        { "Prev", "prev", 62, "expanded" },
        { "Next", "next", 62, "selected" },
        { "Complete", "complete", 86, "expanded" },
        { "Reset", "reset", 70, "danger" },
    }) do
        x, y = addWrappedButton(parent, data[1], x, y, data[3], function()
            local ok, message = Addon:SetFirstRunDemoTourAction(data[2])
            Addon:Print(message)
            if ok then
                Addon:NavigateToRoute("tools.demotour", nil, { replace = true })
            end
        end, data[4])
    end
    y = y - 42
    for _, row in ipairs(self.GetFirstRunDemoTourRows and self:GetFirstRunDemoTourRows(80) or {}) do
        y = addCardRow(parent, row, y, row.routeId and applyRouteOrAction or nil, 68)
    end
    frame.scrollChild:SetHeight(math.max(2600, math.abs(y) + 80))
end

local function addInlineInput(parent, label, x, y, width, value)
    local caption = UI.Track(parent, UI.CreateText(parent, label, "GameFontHighlightSmall", width, "LEFT"))
    caption:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    caption:SetTextColor(UI.Theme.gold.r, UI.Theme.gold.g, UI.Theme.gold.b, 1)
    local input = UI.Track(parent, CreateFrame("EditBox", nil, parent, "InputBoxTemplate"))
    input:SetSize(width, 24)
    input:SetAutoFocus(false)
    input:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y - 18)
    input:SetText(tostring(value or ""))
    input:SetScript("OnEscapePressed", function(self)
        self:ClearFocus()
    end)
    return input
end

local function addRoutedRows(parent, y, rows)
    for _, row in ipairs(rows or {}) do
        y = addItemCardRow(parent, row, y, (row.routeId or row.actionId) and applyRouteOrAction or nil, row.itemId and 78 or 66)
    end
    return y
end

local function compactRowColor(state)
    if state == "danger" then
        return UI.Theme.ember
    elseif state == "selected" then
        return UI.Theme.gold
    elseif state == "expanded" then
        return UI.Theme.arcane
    end
    return UI.Theme.textMuted
end

local function truncateText(value, limit)
    value = tostring(value or "")
    limit = limit or 80
    if value:len() <= limit then
        return value
    end
    return value:sub(1, math.max(1, limit - 3)) .. "..."
end

local function addCompactRoutedRows(parent, y, rows, options)
    options = options or {}
    local width = contentWidth(parent)
    local rowHeight = tonumber(options.rowHeight) or 24
    local gap = tonumber(options.gap) or 2
    local labelWidth = math.min(190, math.max(128, math.floor(width * 0.34)))
    local detailWidth = math.max(160, width - labelWidth - 36)
    local labelLimit = math.max(18, math.floor(labelWidth / 7))
    local detailLimit = math.max(26, math.floor(detailWidth / 6))

    for _, row in ipairs(rows or {}) do
        if row and (not row.itemId) then
            local frame = UI.Track(parent, CreateFrame("Frame", nil, parent))
            frame:SetSize(width, rowHeight)
            frame:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
            frame:EnableMouse(true)

            local color = compactRowColor(row.state)
            local line = frame:CreateTexture(nil, "ARTWORK")
            line:SetTexture("Interface\\Buttons\\WHITE8X8")
            line:SetPoint("LEFT", frame, "LEFT", 0, 0)
            line:SetSize(2, rowHeight - 4)
            line:SetVertexColor(color.r, color.g, color.b, row.state == "muted" and 0.45 or 0.9)

            local label = UI.CreateText(frame, truncateText(row.label or row.title or "Row", labelLimit), "GameFontNormalSmall", labelWidth, "LEFT")
            label:SetPoint("LEFT", frame, "LEFT", 8, 0)
            label:SetTextColor(color.r, color.g, color.b, row.state == "muted" and 0.75 or 1)

            local detail = UI.CreateText(frame, truncateText(row.detail or "", detailLimit), "GameFontDisableSmall", detailWidth, "LEFT")
            detail:SetPoint("LEFT", label, "RIGHT", 10, 0)
            detail:SetTextColor(UI.Theme.textMuted.r, UI.Theme.textMuted.g, UI.Theme.textMuted.b, row.state == "muted" and 0.68 or 1)

            local tooltipTitle = tostring(row.label or row.title or "Row")
            local tooltipBody = tostring(row.tooltip or row.detail or "")
            if row.routeId or row.actionId then
                tooltipBody = tooltipBody .. "\nClick to open."
                frame:SetScript("OnMouseUp", function(_, button)
                    if button == "LeftButton" then
                        applyRouteOrAction(row)
                    end
                end)
            end
            UI.AddTooltip(frame, tooltipTitle, tooltipBody)
            y = y - rowHeight - gap
        else
            y = addItemCardRow(parent, row, y, (row and (row.routeId or row.actionId)) and applyRouteOrAction or nil, row and row.itemId and 78 or 66)
        end
    end
    return y
end

local function workflowCopyParams(params)
    local copy = {}
    if type(params) == "table" then
        for key, value in pairs(params) do
            copy[key] = value
        end
    end
    return copy
end

local function workflowParams(params, updates)
    local copy = workflowCopyParams(params)
    if type(updates) == "table" then
        for key, value in pairs(updates) do
            copy[key] = value
        end
    end
    return copy
end

local function normalizeWorkflowSection(section, sections, fallback)
    section = tostring(section or fallback or "overview")
    for _, entry in ipairs(sections or {}) do
        if entry.key == section then
            return section
        end
    end
    return fallback or (sections and sections[1] and sections[1].key) or "overview"
end

local function countWorkflowRows(rows, state)
    local count = 0
    for _, row in ipairs(rows or {}) do
        if not state or row.state == state then
            count = count + 1
        end
    end
    return count
end

local function countWorkflowItems(rows)
    local count = 0
    for _, row in ipairs(rows or {}) do
        if row.itemId then
            count = count + 1
        end
    end
    return count
end

local function workflowDate(timestamp)
    if timestamp and date then
        return date("%Y-%m-%d", timestamp)
    end
    return timestamp and tostring(timestamp) or nil
end

local function workflowDuration(seconds)
    seconds = tonumber(seconds)
    if not seconds or seconds <= 0 then
        return nil
    end
    local minutes = math.floor(seconds / 60)
    local rest = math.floor(seconds % 60)
    return tostring(minutes) .. "m " .. tostring(rest) .. "s"
end

local function workflowRowLabel(row)
    return row.label
        or row.itemName
        or row.displayName
        or row.playerName
        or row.name
        or row.encounterName
        or row.instanceName
        or row.raidName
        or row.itemId
        or row.id
        or "Row"
end

local function workflowRowDetail(row)
    if row.detail then
        return row.detail
    end
    local parts = {}
    if row.startedAt then
        table.insert(parts, workflowDate(row.startedAt))
    end
    if row.clearDuration then
        table.insert(parts, "clear " .. tostring(workflowDuration(row.clearDuration) or row.clearDuration))
    end
    if row.playerCount then
        table.insert(parts, "players " .. tostring(row.playerCount))
    end
    if row.bossKills then
        table.insert(parts, "bosses " .. tostring(row.bossKills))
    end
    if row.attempts then
        table.insert(parts, "tries " .. tostring(row.attempts))
    end
    if row.lootCount then
        table.insert(parts, "loot " .. tostring(row.lootCount))
    end
    if row.reliability and row.reliability.score then
        table.insert(parts, "trust " .. tostring(row.reliability.score))
    end
    if row.tag then
        table.insert(parts, "tag " .. tostring(row.tag))
    end
    if row.attended then
        table.insert(parts, "attended " .. tostring(row.attended))
    end
    if row.kills then
        table.insert(parts, "kills " .. tostring(row.kills))
    end
    if row.wipes then
        table.insert(parts, "wipes " .. tostring(row.wipes))
    end
    if row.stats and row.stats.killCount then
        local source = row.source and (row.source.sourceName or row.source.statisticBossName) or "source"
        table.insert(parts, tostring(source) .. " kills " .. tostring(row.stats.killCount))
        if row.source and row.source.dropRate then
            table.insert(parts, "public " .. tostring(row.source.dropRate) .. "%")
        end
        if row.stats.actualRate then
            table.insert(parts, "ours " .. tostring(math.floor((row.stats.actualRate * 100) + 0.5)) .. "%")
        end
    end
    return #parts > 0 and table.concat(parts, " / ") or ""
end

local function appendWorkflowRows(target, rows, prefix, limit)
    limit = limit or 20
    local added = 0
    for _, row in ipairs(rows or {}) do
        if added >= limit then
            break
        end
        if type(row) == "table" then
            local copy = workflowCopyParams(row)
            if prefix and prefix ~= "" then
                copy.label = tostring(prefix) .. tostring(workflowRowLabel(copy))
            elseif not copy.label then
                copy.label = workflowRowLabel(copy)
            end
            if not copy.detail then
                copy.detail = workflowRowDetail(copy)
            end
            if not copy.routeId then
                if copy.playerName or copy.name or copy.displayName then
                    copy.routeId = "memory.player"
                    copy.params = { playerName = copy.playerName or copy.name or copy.displayName }
                elseif copy.sessionId or copy.id and copy.instanceName then
                    copy.routeId = "memory.session"
                    copy.params = { sessionId = copy.sessionId or copy.id }
                elseif copy.encounterId then
                    copy.routeId = "boss.guide"
                    copy.params = { encounterId = copy.encounterId, section = "overview" }
                elseif copy.itemId then
                    copy.routeId = "tools.lootdecision"
                    copy.params = { itemId = copy.itemId, itemValue = copy.itemLink or copy.itemId }
                end
            end
            table.insert(target, copy)
            added = added + 1
        end
    end
end

local function addWorkflowTabs(addon, parent, y, routeId, sections, selectedSection, baseParams)
    local tabs = {}
    for _, section in ipairs(sections or {}) do
        table.insert(tabs, {
            key = section.key,
            label = section.label,
            tooltip = section.detail,
            routeId = routeId,
            params = workflowParams(baseParams, { section = section.key }),
            state = section.state,
            width = section.width,
        })
    end
    return addon:AddRouteTabs(parent, y, tabs, routeId, selectedSection)
end

local function addWorkflowInput(parent, y, label, routeId, params, key, value, width)
    local fullWidth = contentWidth(parent)
    y = addLine(parent, label, y, "GameFontNormal", UI.Theme.gold)
    local input = UI.Track(parent, CreateFrame("EditBox", nil, parent, "InputBoxTemplate"))
    input:SetSize(math.max(140, math.min(width or 430, fullWidth - 120)), 24)
    input:SetAutoFocus(false)
    input:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
    input:SetText(tostring(value or ""))
    input:SetScript("OnEscapePressed", function(self)
        self:ClearFocus()
    end)
    input:SetScript("OnEnterPressed", function(self)
        self:ClearFocus()
        Addon:NavigateToRoute(routeId, workflowParams(params, { [key] = self:GetText() }), { replace = true })
    end)
    local open = UI.Track(parent, UI.CreateButton(nil, parent, "Open", 74, 24))
    open:SetPoint("LEFT", input, "RIGHT", 10, 0)
    UI.SetButtonAccent(open, "selected")
    open:SetScript("OnClick", function()
        Addon:NavigateToRoute(routeId, workflowParams(params, { [key] = input:GetText() }), { replace = true })
    end)
    return y - 44, input
end

local function addWorkflowRaidButtons(parent, y, routeId, selectedRaidId, baseParams)
    local x = 0
    for _, candidateRaidId in ipairs(Addon.raidOrder or {}) do
        local raid = Addon.raids and Addon.raids[candidateRaidId]
        x, y = addWrappedButton(parent, raid and (raid.shortName or raid.name) or candidateRaidId, x, y, 108, function()
            Addon:NavigateToRoute(routeId, workflowParams(baseParams, { raidId = candidateRaidId }), { replace = true })
        end, candidateRaidId == selectedRaidId and "selected" or "expanded")
    end
    return y - 42
end

local function addWorkflowModeButtons(parent, y, routeId, selectedMode, baseParams, modes)
    local x = 0
    for _, mode in ipairs(modes or {}) do
        x, y = addWrappedButton(parent, mode[1], x, y, mode[3] or 86, function()
            Addon:NavigateToRoute(routeId, workflowParams(baseParams, { mode = mode[2] }), { replace = true })
        end, selectedMode == mode[2] and "selected" or "expanded")
    end
    return y - 42
end

local function latestWorkflowSessionId(addon, params)
    if params and params.sessionId and params.sessionId ~= "" then
        return params.sessionId
    end
    local session = addon.GetLastRaidMemorySession and addon:GetLastRaidMemorySession() or nil
    return session and session.id or nil
end

local function workflowEncounter(addon, params)
    local encounter = params and params.encounterId and resolveEncounter(addon, params.encounterId) or resolveEncounter(addon)
    local raidId = (params and params.raidId) or (encounter and encounter.raidId) or routeRaidId(addon, params or {})
    if encounter then
        addon.selectedEncounterId = encounter.id
        addon.selectedRaidId = encounter.raidId
    end
    return encounter, raidId
end

local LOOT_DESK_SECTIONS = {
    { key = "overview", label = "Overview", state = "selected", detail = "Pending awards, wishlist pressure, and RNG signals.", width = 104 },
    { key = "council", label = "Council", state = "selected", detail = "Icon-first item decision and who-needs-this rows.", width = 96 },
    { key = "atlas", label = "Atlas", state = "expanded", detail = "Raid and boss loot browser with filters.", width = 82 },
    { key = "history", label = "History", state = "expanded", detail = "Winners, Gargul correlation, receipts, and item timeline.", width = 96 },
    { key = "safety", label = "Safety", state = "danger", detail = "Trade safety, drama prevention, upgrades, and adoption.", width = 88 },
}

local ROSTER_HUB_SECTIONS = {
    { key = "overview", label = "Overview", state = "selected", detail = "Roster health, warnings, and reliability.", width = 104 },
    { key = "attendance", label = "Attendance", state = "expanded", detail = "Attendance, absences, churn, and standby fairness.", width = 116 },
    { key = "players", label = "Players", state = "selected", detail = "Searchable player risk, trust, and profile scope.", width = 92 },
    { key = "gear", label = "Gear", state = "expanded", detail = "Latest gear, upgrades, adoption, and inspect queue.", width = 74 },
    { key = "risk", label = "Risk", state = "danger", detail = "Toxic tags, warnings, ready-check memory, and social memory.", width = 72 },
}

local REVIEW_HUB_SECTIONS = {
    { key = "overview", label = "Overview", state = "selected", detail = "Review inbox, recap, and after-action rows.", width = 104 },
    { key = "timeline", label = "Timeline", state = "expanded", detail = "Recorded raid replay, pace, and events.", width = 96 },
    { key = "scorecard", label = "Scorecard", state = "selected", detail = "Clear time, boss tries, loot, and raid performance.", width = 106 },
    { key = "players", label = "Players", state = "danger", detail = "No-loot players, improvement pack, and roster churn.", width = 90 },
    { key = "exports", label = "Exports", state = "expanded", detail = "Post-raid report and export formats.", width = 88 },
}

local PULL_PREP_SECTIONS = {
    { key = "overview", label = "Overview", state = "selected", detail = "Command queue, TODOs, health, and autopilot.", width = 104 },
    { key = "assignments", label = "Assignments", state = "danger", detail = "Owners, backups, conflicts, and acknowledgements.", width = 124 },
    { key = "readiness", label = "Readiness", state = "selected", detail = "Pull gates, checklist, buffs, comp, and cooldowns.", width = 104 },
    { key = "callouts", label = "Callouts", state = "expanded", detail = "Next calls, voice script, live board, and timeline.", width = 98 },
    { key = "replay", label = "Replay", state = "danger", detail = "Pull replay, autopsy, wipe causes, and best kill.", width = 82 },
}

local DATA_QA_SECTIONS = {
    { key = "overview", label = "Overview", state = "selected", detail = "Repair inbox, completeness, and freshness.", width = 104 },
    { key = "repair", label = "Repair", state = "danger", detail = "Fix queue, auto-fix suggestions, and repair rows.", width = 84 },
    { key = "validation", label = "Validation", state = "danger", detail = "Boss score, QA checklist, regression, and smoke tests.", width = 110 },
    { key = "source", label = "Source", state = "expanded", detail = "Source audit, data diff, evidence, and exports.", width = 88 },
    { key = "runtime", label = "Runtime", state = "expanded", detail = "Watchdog, profiler, SavedVariables, cache, and backups.", width = 96 },
}

function Addon:ShowLootDeskHubInFrame(options)
    options = options or {}
    local params = options.routeParams or {}
    local section = normalizeWorkflowSection(params.section, LOOT_DESK_SECTIONS, "overview")
    local raidId = routeRaidId(self, params)
    local itemValue = params.itemValue or params.itemLink or params.itemId or ""
    local playerName = params.playerName or defaultPlayerName(options)
    local mode = params.mode or "all"
    local baseParams = workflowParams(params, { section = section, raidId = raidId, itemValue = itemValue, itemId = params.itemId, playerName = playerName, mode = mode })
    local pending = self.GetPendingLootDecisionSummary and self:GetPendingLootDecisionSummary() or { count = 0 }
    local pendingRows = self.GetPendingLootDecisionRows and self:GetPendingLootDecisionRows(20) or {}
    local conflictRows = self.GetLootWishlistConflictRows and self:GetLootWishlistConflictRows(raidId, 20) or {}
    local rngRows = self.GetLootRngComparisonRows and self:GetLootRngComparisonRows(16, nil, raidId) or {}
    local rows = {}
    local frame, parent, y = self:BeginMainTab("lootdesk", "Loot Desk", 5200, self:MainRouteOptions("tools.lootdesk", options, baseParams))

    y = addToolHero(parent, "Loot Desk", "One loot workflow for queued epics, council decisions, Atlas-style item icons, receipts, Gargul correlation, and your real raid RNG.", y, {
        eyebrow = "Loot Workflow Hub",
        state = (pending.count or 0) > 0 and "selected" or "expanded",
        texture = "Interface\\Icons\\INV_Box_01",
        badges = {
            { label = tostring(pending.count or 0) .. " queued", state = (pending.count or 0) > 0 and "selected" or "expanded", detail = "Epic drops captured without opening combat dialogs." },
            { label = tostring(#conflictRows) .. " conflicts", state = #conflictRows > 0 and "danger" or "expanded", detail = "Contested wishlist or priority signals for this raid." },
            { label = tostring(#rngRows) .. " RNG rows", state = #rngRows > 0 and "expanded" or "muted", detail = "Wowhead/statistical drop rate versus your local raid history." },
        },
        primaryLabel = "Council",
        primaryRoute = "tools.lootdesk",
        primaryParams = workflowParams(baseParams, { section = "council" }),
    })
    y = addToolMetricRow(parent, y, {
        { label = "Queued", value = tostring(pending.count or 0), detail = pending.latestLabel or "Pending epic decisions.", state = (pending.count or 0) > 0 and "selected" or "expanded", routeId = "tools.lootdesk", params = workflowParams(baseParams, { section = "overview" }) },
        { label = "Wishlist", value = tostring(#conflictRows), detail = "Contested or pressure items.", state = #conflictRows > 0 and "danger" or "expanded", routeId = "tools.lootdesk", params = workflowParams(baseParams, { section = "overview" }) },
        { label = "Item Icons", value = tostring(countWorkflowItems(pendingRows) + countWorkflowItems(conflictRows)), detail = "Hoverable item rows visible.", state = "selected", routeId = "tools.lootdesk", params = workflowParams(baseParams, { section = "atlas" }) },
        { label = "Safety", value = tostring(countWorkflowRows(self.GetLootDramaPreventionV2Rows and self:GetLootDramaPreventionV2Rows(itemValue, 20) or {}, "danger")), detail = "Drama, trade, and receipt pressure.", state = "danger", routeId = "tools.lootdesk", params = workflowParams(baseParams, { section = "safety" }) },
    })
    y = addWorkflowTabs(self, parent, y, "tools.lootdesk", LOOT_DESK_SECTIONS, section, baseParams)
    y = addToolActionStrip(parent, y, {
        { label = "Detailed Atlas", detail = "Open the original full loot browser.", routeId = "tools.lootatlasv2", params = { raidId = raidId, mode = mode }, state = "expanded", icon = "Interface\\Icons\\INV_Box_01" },
        { label = "Decision Card", detail = "Open the detailed item decision page.", routeId = "tools.lootdecision", params = itemValue ~= "" and { itemValue = itemValue, itemId = params.itemId } or nil, state = "selected", icon = "Interface\\Icons\\INV_Misc_Note_05" },
        { label = "Gargul Link", detail = "Match Gargul awards to tracked rolls and loot rows.", routeId = "tools.gargulcorrelation", state = "expanded", icon = "Interface\\Icons\\INV_Misc_Coin_01" },
        { label = "Receipts", detail = "Audit why an item went to a player.", routeId = "tools.lootreceipt", params = itemValue ~= "" and { itemValue = itemValue, itemId = params.itemId } or nil, state = "expanded", icon = "Interface\\Icons\\INV_Scroll_03" },
    })

    if section == "overview" then
        appendWorkflowRows(rows, pendingRows, "Queue: ", 10)
        appendWorkflowRows(rows, conflictRows, "Wishlist: ", 8)
        appendWorkflowRows(rows, rngRows, "RNG: ", 8)
        appendWorkflowRows(rows, self.GetLootEconomyRows and self:GetLootEconomyRows(8) or {}, "Fairness: ", 8)
    elseif section == "council" then
        y = addWorkflowInput(parent, y, "Item Link Or ID", "tools.lootdesk", baseParams, "itemValue", itemValue, 500)
        appendWorkflowRows(rows, self.GetLiveLootCouncilV2Rows and self:GetLiveLootCouncilV2Rows(itemValue ~= "" and itemValue or params.itemId, 120) or {}, nil, 120)
        if itemValue == "" then
            appendWorkflowRows(rows, pendingRows, "Queued: ", 8)
        end
    elseif section == "atlas" then
        y = addWorkflowRaidButtons(parent, y, "tools.lootdesk", raidId, baseParams)
        y = addWorkflowModeButtons(parent, y, "tools.lootdesk", mode, baseParams, {
            { "All", "all", 62 },
            { "Wanted", "wanted", 84 },
            { "Dropped", "dropped", 88 },
            { "Bad RNG", "badrng", 88 },
            { "Unwon", "unwon", 78 },
            { "Tokens", "tokens", 78 },
            { "Recipes", "recipes", 84 },
            { "Weapons", "weapons", 92 },
            { "Armor", "armor", 76 },
        })
        appendWorkflowRows(rows, self.GetLootBrowserRows and self:GetLootBrowserRows(raidId, params.encounterId, 160, { query = params.query or "", mode = mode }) or {}, nil, 160)
    elseif section == "history" then
        y = addWorkflowInput(parent, y, "Item Link Or ID", "tools.lootdesk", baseParams, "itemValue", itemValue, 500)
        appendWorkflowRows(rows, self.GetLootHistoryTimelineRows and self:GetLootHistoryTimelineRows(itemValue, 50) or {}, "Timeline: ", 50)
        appendWorkflowRows(rows, self.GetLootDecisionReceiptRows and self:GetLootDecisionReceiptRows(itemValue, 40) or {}, "Receipt: ", 40)
        appendWorkflowRows(rows, self.GetGargulCorrelationRows and self:GetGargulCorrelationRows(50) or {}, "Gargul: ", 50)
    elseif section == "safety" then
        y = addWorkflowInput(parent, y, "Item Link Or ID", "tools.lootdesk", baseParams, "itemValue", itemValue, 500)
        y = addWorkflowInput(parent, y, "Player", "tools.lootdesk", baseParams, "playerName", playerName, 430)
        appendWorkflowRows(rows, self.GetLootTradeSafetyRows and self:GetLootTradeSafetyRows(itemValue, 40) or {}, "Trade: ", 40)
        appendWorkflowRows(rows, self.GetLootDramaPreventionV2Rows and self:GetLootDramaPreventionV2Rows(itemValue, 40) or {}, "Drama: ", 40)
        appendWorkflowRows(rows, self.GetLootUpgradePreviewRows and self:GetLootUpgradePreviewRows(itemValue, playerName, 40) or {}, "Upgrade: ", 40)
        appendWorkflowRows(rows, self.GetWonItemAdoptionRows and self:GetWonItemAdoptionRows(playerName, 30) or {}, "Adoption: ", 30)
    end

    if #rows == 0 then
        table.insert(rows, { label = "No loot rows yet", detail = "Record epic loot, open a raid loot atlas, or paste an item link to populate this workflow.", routeId = "tools.lootatlasv2", params = raidId and { raidId = raidId } or nil, state = "muted" })
    end
    y = addRoutedRows(parent, y, rows)
    frame.scrollChild:SetHeight(math.max(5200, math.abs(y) + 80))
end

function Addon:ShowRosterHubInFrame(options)
    options = options or {}
    local params = options.routeParams or {}
    local section = normalizeWorkflowSection(params.section, ROSTER_HUB_SECTIONS, "overview")
    local raidId = routeRaidId(self, params)
    local sessionId = latestWorkflowSessionId(self, params)
    local playerName = params.playerName or defaultPlayerName(options)
    local baseParams = workflowParams(params, { section = section, raidId = raidId, sessionId = sessionId, playerName = playerName })
    local currentRoster = self.GetCurrentRaidMemoryRoster and self:GetCurrentRaidMemoryRoster() or {}
    local warningRows = self.GetCurrentRaidWarningRows and self:GetCurrentRaidWarningRows(18) or {}
    local healthRows = self.GetRosterHealthRows and self:GetRosterHealthRows(20) or {}
    local rows = {}
    local frame, parent, y = self:BeginMainTab("rosterhub", "Roster Hub", 5200, self:MainRouteOptions("tools.rosterhub", options, baseParams))

    y = addToolHero(parent, "Players And Roster", "One player workflow for raid rosters, attendance, reliability, warnings, toxic tags, loot history, and hoverable latest gear.", y, {
        eyebrow = "Roster Workflow Hub",
        state = #warningRows > 0 and "danger" or "selected",
        texture = "Interface\\Icons\\INV_Misc_GroupLooking",
        badges = {
            { label = tostring(#currentRoster) .. " visible", state = #currentRoster >= 10 and "selected" or "muted", detail = "Current raid roster seen by the addon." },
            { label = tostring(#warningRows) .. " warnings", state = #warningRows > 0 and "danger" or "expanded", detail = "Current player warning rows." },
            { label = playerName ~= "" and toolTrim(playerName, 14) or "No player", state = playerName ~= "" and "expanded" or "muted", detail = "Player scoped rows use this name." },
        },
        primaryLabel = "Roster",
        primaryRoute = "memory.raidrosters",
        primaryParams = sessionId and { sessionId = sessionId } or nil,
    })
    y = addToolMetricRow(parent, y, {
        { label = "Roster", value = tostring(#currentRoster), detail = "10+ players creates raid memory.", state = #currentRoster >= 10 and "selected" or "muted", routeId = "tools.rosterhub", params = workflowParams(baseParams, { section = "overview" }) },
        { label = "Warnings", value = tostring(#warningRows), detail = "Tags and current warning rows.", state = #warningRows > 0 and "danger" or "expanded", routeId = "tools.rosterhub", params = workflowParams(baseParams, { section = "risk" }) },
        { label = "Health", value = tostring(#healthRows), detail = "Roster health signals.", state = countWorkflowRows(healthRows, "danger") > 0 and "danger" or "selected", routeId = "tools.rosterhub", params = workflowParams(baseParams, { section = "overview" }) },
        { label = "Gear", value = tostring(countWorkflowItems(self.GetPlayerGearAuditRows and self:GetPlayerGearAuditRows(playerName) or {})), detail = "Hoverable latest known gear rows.", state = "expanded", routeId = "tools.rosterhub", params = workflowParams(baseParams, { section = "gear" }) },
    })
    y = addWorkflowTabs(self, parent, y, "tools.rosterhub", ROSTER_HUB_SECTIONS, section, baseParams)
    y = addToolActionStrip(parent, y, {
        { label = "Raid Rosters", detail = "Choose a recorded raid, then see that raid's roster.", routeId = "memory.raidrosters", params = sessionId and { sessionId = sessionId } or nil, state = "selected", icon = "Interface\\Icons\\INV_Misc_GroupLooking" },
        { label = "Player Profile", detail = "Open the full player profile.", routeId = "memory.player", params = playerName ~= "" and { playerName = playerName } or nil, state = "selected", icon = "Interface\\Icons\\INV_Misc_Note_05" },
        { label = "Gear Audit", detail = "Latest known gear, enchants, gems, and pending upgrades.", routeId = "tools.gearaudit", params = playerName ~= "" and { playerName = playerName } or nil, state = "expanded", icon = "Interface\\Icons\\INV_Chest_Cloth_17" },
        { label = "Social Memory", detail = "Private evidence-backed player tags and notes.", routeId = "tools.socialmemory", params = playerName ~= "" and { playerName = playerName } or nil, state = "danger", icon = "Interface\\Icons\\Spell_Shadow_MindSteal" },
    })

    if section == "overview" then
        appendWorkflowRows(rows, healthRows, "Health: ", 14)
        appendWorkflowRows(rows, warningRows, "Warning: ", 10)
        appendWorkflowRows(rows, self.GetRaidMemoryReliabilityRows and self:GetRaidMemoryReliabilityRows(14) or {}, "Reliability: ", 14)
        appendWorkflowRows(rows, self.GetCoreRaiderRows and self:GetCoreRaiderRows(10) or {}, "Core: ", 10)
    elseif section == "attendance" then
        appendWorkflowRows(rows, self.GetRaidMemoryAttendanceRows and self:GetRaidMemoryAttendanceRows(40) or {}, "Attendance: ", 40)
        appendWorkflowRows(rows, self.GetPlayerAbsenceStreakRows and self:GetPlayerAbsenceStreakRows(40) or {}, "Absence: ", 40)
        appendWorkflowRows(rows, self.GetRosterChurnRows and self:GetRosterChurnRows(sessionId, 40) or {}, "Churn: ", 40)
        appendWorkflowRows(rows, self.GetStandbyFairnessRows and self:GetStandbyFairnessRows(30) or {}, "Bench: ", 30)
    elseif section == "players" then
        y = addWorkflowInput(parent, y, "Player", "tools.rosterhub", baseParams, "playerName", playerName, 430)
        appendWorkflowRows(rows, self.GetPlayerProfileFilterRows and self:GetPlayerProfileFilterRows(playerName, raidId, 40, params.days) or {}, "Profile: ", 40)
        appendWorkflowRows(rows, self.GetPlayerTrustV2Rows and self:GetPlayerTrustV2Rows(playerName, 40) or {}, "Trust: ", 40)
        appendWorkflowRows(rows, self.GetPlayerReliabilityTrendRows and self:GetPlayerReliabilityTrendRows(playerName, 40) or {}, "Trend: ", 40)
        appendWorkflowRows(rows, self.GetPlayerRiskRows and self:GetPlayerRiskRows(30) or {}, "Risk: ", 30)
    elseif section == "gear" then
        y = addWorkflowInput(parent, y, "Player", "tools.rosterhub", baseParams, "playerName", playerName, 430)
        appendWorkflowRows(rows, self.GetPlayerGearAuditRows and self:GetPlayerGearAuditRows(playerName) or {}, "Gear: ", 50)
        appendWorkflowRows(rows, self.GetUpgradeFinderRows and self:GetUpgradeFinderRows(playerName, 40) or {}, "Upgrade: ", 40)
        appendWorkflowRows(rows, self.GetWonItemAdoptionRows and self:GetWonItemAdoptionRows(playerName, 40) or {}, "Adoption: ", 40)
        appendWorkflowRows(rows, self.GetReadinessInspectionQueueRows and self:GetReadinessInspectionQueueRows(raidId, 30) or {}, "Inspect: ", 30)
    elseif section == "risk" then
        y = addWorkflowInput(parent, y, "Player", "tools.rosterhub", baseParams, "playerName", playerName, 430)
        appendWorkflowRows(rows, self.GetPlayerRiskRadarRows and self:GetPlayerRiskRadarRows(60) or {}, "Radar: ", 60)
        appendWorkflowRows(rows, self.GetSocialMemoryRows and self:GetSocialMemoryRows(playerName, 40) or {}, "Social: ", 40)
        appendWorkflowRows(rows, self.GetReadyCheckMemoryRows and self:GetReadyCheckMemoryRows(30) or {}, "Ready: ", 30)
        appendWorkflowRows(rows, warningRows, "Warning: ", 30)
    end

    if #rows == 0 then
        table.insert(rows, { label = "No roster rows yet", detail = "Join a supported 10+ player raid, scan the roster, or search a known player.", routeId = "memory.players", state = "muted" })
    end
    y = addRoutedRows(parent, y, rows)
    frame.scrollChild:SetHeight(math.max(5200, math.abs(y) + 80))
end

function Addon:ShowRaidReviewHubInFrame(options)
    options = options or {}
    local params = options.routeParams or {}
    local section = normalizeWorkflowSection(params.section, REVIEW_HUB_SECTIONS, "overview")
    local raidId = routeRaidId(self, params)
    local sessionId = latestWorkflowSessionId(self, params)
    local baseParams = workflowParams(params, { section = section, raidId = raidId, sessionId = sessionId })
    local reviewRows = self.GetRaidReviewInboxRows and self:GetRaidReviewInboxRows(sessionId, 24) or {}
    local timelineRows = self.GetRaidNightTimelineV2Rows and self:GetRaidNightTimelineV2Rows(sessionId, 24) or {}
    local rows = {}
    local frame, parent, y = self:BeginMainTab("reviewhub", "Raid Review Hub", 5200, self:MainRouteOptions("tools.reviewhub", options, baseParams))

    y = addToolHero(parent, "Raid Review", "One post-raid workflow for recorded raids, clear pace, boss attempts, loot winners, no-loot players, recap, timeline replay, and export formats.", y, {
        eyebrow = "Post-Raid Workflow Hub",
        state = #reviewRows > 0 and "danger" or "selected",
        texture = "Interface\\Icons\\INV_Misc_Note_06",
        badges = {
            { label = sessionId and "Session set" or "No session", state = sessionId and "selected" or "muted", detail = "The selected or latest recorded raid." },
            { label = tostring(#reviewRows) .. " review", state = #reviewRows > 0 and "danger" or "expanded", detail = "Post-raid follow-up rows." },
            { label = tostring(#timelineRows) .. " timeline", state = #timelineRows > 0 and "expanded" or "muted", detail = "Timeline and pace rows." },
        },
        primaryLabel = "Recorded",
        primaryRoute = "memory.sessions",
    })
    y = addToolMetricRow(parent, y, {
        { label = "Inbox", value = tostring(#reviewRows), detail = "Post-raid follow-ups.", state = #reviewRows > 0 and "danger" or "expanded", routeId = "tools.reviewhub", params = workflowParams(baseParams, { section = "overview" }) },
        { label = "Timeline", value = tostring(#timelineRows), detail = "Replay and pace rows.", state = "expanded", routeId = "tools.reviewhub", params = workflowParams(baseParams, { section = "timeline" }) },
        { label = "Score", value = tostring(countWorkflowRows(self.GetRaidRecapScorecardRows and self:GetRaidRecapScorecardRows(sessionId, 20) or {})), detail = "Clear and boss scorecard.", state = "selected", routeId = "tools.reviewhub", params = workflowParams(baseParams, { section = "scorecard" }) },
        { label = "Players", value = tostring(countWorkflowRows(self.GetPostRaidImprovementPackRows and self:GetPostRaidImprovementPackRows(sessionId, 20) or {})), detail = "Player follow-ups.", state = "danger", routeId = "tools.reviewhub", params = workflowParams(baseParams, { section = "players" }) },
    })
    y = addWorkflowTabs(self, parent, y, "tools.reviewhub", REVIEW_HUB_SECTIONS, section, baseParams)
    y = addToolActionStrip(parent, y, {
        { label = "Recorded Raids", detail = "Choose a raid memory session.", routeId = "memory.sessions", state = "selected", icon = "Interface\\Icons\\INV_Misc_Book_11" },
        { label = "Session Detail", detail = "Boss kills, loot, attempts, and no-loot players.", routeId = "memory.session", params = sessionId and { sessionId = sessionId } or nil, state = sessionId and "expanded" or "muted", icon = "Interface\\Icons\\INV_Scroll_03" },
        { label = "Timeline V2", detail = "Open detailed raid replay.", routeId = "tools.timelinev2", params = sessionId and { sessionId = sessionId } or nil, state = "expanded", icon = "Interface\\Icons\\INV_Misc_Hourglass_01" },
        { label = "Export", detail = "Post-raid report and copy-ready formats.", routeId = "tools.exportvariants", params = sessionId and { sessionId = sessionId } or nil, state = "selected", icon = "Interface\\Icons\\INV_Misc_Note_05" },
    })

    if section == "overview" then
        appendWorkflowRows(rows, reviewRows, "Review: ", 20)
        appendWorkflowRows(rows, self.GetAutoRaidRecapRows and self:GetAutoRaidRecapRows(sessionId, 20) or {}, "Recap: ", 20)
        appendWorkflowRows(rows, self.GetPostRaidCoachRows and self:GetPostRaidCoachRows(sessionId) or {}, "Coach: ", 20)
    elseif section == "timeline" then
        appendWorkflowRows(rows, timelineRows, "Timeline: ", 40)
        appendWorkflowRows(rows, self.GetRaidTimelineReplayRows and self:GetRaidTimelineReplayRows(sessionId, 50) or {}, "Replay: ", 50)
        appendWorkflowRows(rows, self.GetRaidPaceCoachRows and self:GetRaidPaceCoachRows(sessionId, 30) or {}, "Pace: ", 30)
    elseif section == "scorecard" then
        appendWorkflowRows(rows, self.GetRaidRecapScorecardRows and self:GetRaidRecapScorecardRows(sessionId, 50) or {}, "Score: ", 50)
        appendWorkflowRows(rows, self.GetBossProgressionRows and self:GetBossProgressionRows(raidId, 30) or {}, "Boss: ", 30)
        appendWorkflowRows(rows, self.GetBossFarmStatusRows and self:GetBossFarmStatusRows(raidId, 30) or {}, "Farm: ", 30)
    elseif section == "players" then
        appendWorkflowRows(rows, self.GetPostRaidImprovementPackRows and self:GetPostRaidImprovementPackRows(sessionId, 60) or {}, "Improve: ", 60)
        appendWorkflowRows(rows, self.GetRosterChurnRows and self:GetRosterChurnRows(sessionId, 40) or {}, "Churn: ", 40)
        local session = self.GetRaidMemorySession and self:GetRaidMemorySession(sessionId) or nil
        appendWorkflowRows(rows, self.GetRaidMemorySessionNoLootPlayers and self:GetRaidMemorySessionNoLootPlayers(session, 40) or {}, "No loot: ", 40)
    elseif section == "exports" then
        appendWorkflowRows(rows, self.GetPostRaidReportRows and self:GetPostRaidReportRows(sessionId) or {}, "Report: ", 40)
        appendWorkflowRows(rows, self.GetReportExportVariantRows and self:GetReportExportVariantRows(sessionId, 40) or {}, "Export: ", 40)
        appendWorkflowRows(rows, self.GetOfficerRecapWriterRows and self:GetOfficerRecapWriterRows(sessionId, 40) or {}, "Officer: ", 40)
    end

    if #rows == 0 then
        table.insert(rows, { label = "No recorded raid selected", detail = "Record a supported 10+ player raid or choose one from Recorded Raids.", routeId = "memory.sessions", state = "muted" })
    end
    y = addRoutedRows(parent, y, rows)
    frame.scrollChild:SetHeight(math.max(5200, math.abs(y) + 80))
end

function Addon:ShowPullPrepHubInFrame(options)
    options = options or {}
    local params = options.routeParams or {}
    local section = normalizeWorkflowSection(params.section, PULL_PREP_SECTIONS, "overview")
    local encounter, raidId = workflowEncounter(self, params)
    local routeParams = encounter and { encounterId = encounter.id, raidId = raidId, section = section } or { raidId = raidId, section = section }
    local rows = {}
    local queueRows = self.GetRaidNightCommandQueueRows and self:GetRaidNightCommandQueueRows(raidId, encounter, 24) or {}
    local gateRows = self.GetPullReadinessAutoGateRows and self:GetPullReadinessAutoGateRows(encounter, raidId, 20) or {}
    local frame, parent, y = self:BeginMainTab("pullprephub", "Pull Prep Hub", 5400, self:MainRouteOptions("tools.pullprephub", options, routeParams))

    y = addToolHero(parent, encounter and encounter.name or "Pull Prep", "One boss-pull workflow for assignments, readiness, gates, buffs, cooldowns, callouts, replay, and what to fix before the next pull.", y, {
        eyebrow = "Raid Lead Workflow Hub",
        state = countWorkflowRows(queueRows, "danger") > 0 and "danger" or "selected",
        texture = encounter and encounter.icon or "Interface\\Icons\\Ability_Warrior_RallyingCry",
        textureAlpha = encounter and 0.28 or 0.16,
        badges = {
            { label = encounter and toolTrim(encounter.name, 16) or "No boss", state = encounter and "selected" or "muted", detail = "Target or select a boss to scope pull-specific rows." },
            { label = tostring(#queueRows) .. " queue", state = #queueRows > 0 and "danger" or "expanded", detail = "Next action rows for the current raid and boss." },
            { label = tostring(#gateRows) .. " gates", state = countWorkflowRows(gateRows, "danger") > 0 and "danger" or "expanded", detail = "Readiness gate and pull/hold signals." },
        },
        primaryLabel = "Queue",
        primaryRoute = "tools.commandqueue",
        primaryParams = raidId and { raidId = raidId, encounterId = encounter and encounter.id or nil } or nil,
    })
    y = addToolMetricRow(parent, y, {
        { label = "Queue", value = tostring(#queueRows), detail = "Merged next actions.", state = #queueRows > 1 and "danger" or "expanded", routeId = "tools.pullprephub", params = workflowParams(routeParams, { section = "overview" }) },
        { label = "Assign", value = tostring(countWorkflowRows(self.GetAssignmentSuggestionRows and self:GetAssignmentSuggestionRows(encounter, 30) or {})), detail = "Assignment gaps.", state = "danger", routeId = "tools.pullprephub", params = workflowParams(routeParams, { section = "assignments" }) },
        { label = "Ready", value = tostring(#gateRows), detail = "Pull gates and blockers.", state = countWorkflowRows(gateRows, "danger") > 0 and "danger" or "selected", routeId = "tools.pullprephub", params = workflowParams(routeParams, { section = "readiness" }) },
        { label = "Replay", value = tostring(countWorkflowRows(self.GetPullReplayRows and self:GetPullReplayRows(encounter, 20) or {})), detail = "Recent pull evidence.", state = "expanded", routeId = "tools.pullprephub", params = workflowParams(routeParams, { section = "replay" }) },
    })
    y = addWorkflowTabs(self, parent, y, "tools.pullprephub", PULL_PREP_SECTIONS, section, routeParams)
    y = addToolActionStrip(parent, y, {
        { label = "Boss Guide", detail = "Open the boss encyclopedia guide.", routeId = encounter and "boss.guide" or "raids.home", params = encounter and { encounterId = encounter.id, section = "overview" } or nil, state = encounter and "selected" or "muted", icon = "Interface\\Icons\\INV_Misc_Book_09" },
        { label = "Assignments", detail = "Open per-phase assignment planning.", routeId = "tools.assignv2", params = encounter and { encounterId = encounter.id, raidId = raidId } or raidId and { raidId = raidId } or nil, state = "danger", icon = "Interface\\Icons\\INV_Misc_Note_05" },
        { label = "Pull Gate", detail = "Hold/pull verdict for the selected boss.", routeId = "tools.pullgate", params = encounter and { encounterId = encounter.id, raidId = raidId } or raidId and { raidId = raidId } or nil, state = "danger", icon = "Interface\\Icons\\Spell_Holy_Aspiration" },
        { label = "Callouts", detail = "Next 30 seconds, voice script, and live board.", routeId = "tools.nextthirty", params = encounter and { encounterId = encounter.id, raidId = raidId } or raidId and { raidId = raidId } or nil, state = "selected", icon = "Interface\\Icons\\Ability_Hunter_SniperShot" },
    })

    if section == "overview" then
        appendWorkflowRows(rows, queueRows, "Queue: ", 24)
        appendWorkflowRows(rows, self.GetUnifiedOfficerDashboardRows and self:GetUnifiedOfficerDashboardRows(raidId, encounter, 20) or {}, "Officer: ", 20)
        appendWorkflowRows(rows, self.GetSmartTodoRows and self:GetSmartTodoRows(raidId, encounter, 20) or {}, "TODO: ", 20)
        appendWorkflowRows(rows, self.GetRaidNightAutopilotV2Rows and self:GetRaidNightAutopilotV2Rows(raidId, encounter, 20) or {}, "Autopilot: ", 20)
    elseif section == "assignments" then
        if encounter then
            for _, stage in ipairs(encounter.stages or {}) do
                table.insert(rows, { label = tostring(stage.name or stage.id), detail = tostring(stage.summary or "Assign owners and backups before pull."), routeId = "tools.assignv2", params = { encounterId = encounter.id, raidId = raidId }, state = "selected" })
            end
        end
        appendWorkflowRows(rows, self.GetAssignmentSuggestionRows and self:GetAssignmentSuggestionRows(encounter, 30) or {}, "Suggest: ", 30)
        appendWorkflowRows(rows, self.GetAssignmentAutofillRows and self:GetAssignmentAutofillRows(encounter) or {}, "Autofill: ", 30)
        appendWorkflowRows(rows, self.GetAssignmentConflictRows and self:GetAssignmentConflictRows(raidId, encounter, 30) or {}, "Conflict: ", 30)
        appendWorkflowRows(rows, self.GetAssignmentAcknowledgementRows and self:GetAssignmentAcknowledgementRows(encounter, 30) or {}, "Ack: ", 30)
    elseif section == "readiness" then
        appendWorkflowRows(rows, gateRows, "Gate: ", 30)
        appendWorkflowRows(rows, self.GetRaidReadinessRows and self:GetRaidReadinessRows(encounter) or {}, "Ready: ", 30)
        appendWorkflowRows(rows, self.GetPhasePullChecklistRows and self:GetPhasePullChecklistRows(encounter, 30) or {}, "Checklist: ", 30)
        appendWorkflowRows(rows, self.GetBuffComplianceRows and self:GetBuffComplianceRows(30) or {}, "Buff: ", 30)
        appendWorkflowRows(rows, self.GetCooldownLedgerRows and self:GetCooldownLedgerRows(encounter, 30) or {}, "Cooldown: ", 30)
        appendWorkflowRows(rows, self.GetRaidCompRows and self:GetRaidCompRows(encounter) or {}, "Comp: ", 30)
    elseif section == "callouts" then
        appendWorkflowRows(rows, self.GetNextThirtySecondsRows and self:GetNextThirtySecondsRows(encounter, 40) or {}, "Next: ", 40)
        appendWorkflowRows(rows, self.GetRaidLeadVoiceScriptRows and self:GetRaidLeadVoiceScriptRows(encounter, 40) or {}, "Voice: ", 40)
        appendWorkflowRows(rows, self.GetLiveBossCalloutRows and self:GetLiveBossCalloutRows(encounter, 40) or {}, "Callout: ", 40)
        appendWorkflowRows(rows, self.GetLiveTimelineRows and self:GetLiveTimelineRows(encounter, 40) or {}, "Timeline: ", 40)
    elseif section == "replay" then
        appendWorkflowRows(rows, self.GetPullReplayRows and self:GetPullReplayRows(encounter, 50) or {}, "Replay: ", 50)
        appendWorkflowRows(rows, self.GetBossPullAutopsyRows and self:GetBossPullAutopsyRows(encounter, 40) or {}, "Autopsy: ", 40)
        appendWorkflowRows(rows, self.GetWipeRootCauseRows and self:GetWipeRootCauseRows(raidId, encounter, 40) or {}, "Wipe: ", 40)
        appendWorkflowRows(rows, self.GetBestKillReplayRows and self:GetBestKillReplayRows(encounter, 30) or {}, "Best: ", 30)
    end

    if #rows == 0 then
        table.insert(rows, { label = "No boss context yet", detail = "Target a boss, open a raid guide, or enter a supported raid to scope pull prep.", routeId = "raids.home", state = "muted" })
    end
    y = addRoutedRows(parent, y, rows)
    frame.scrollChild:SetHeight(math.max(5400, math.abs(y) + 80))
end

function Addon:ShowDataQAHubInFrame(options)
    options = options or {}
    local params = options.routeParams or {}
    local section = normalizeWorkflowSection(params.section, DATA_QA_SECTIONS, "overview")
    local encounter, raidId = workflowEncounter(self, params)
    local routeParams = encounter and { encounterId = encounter.id, raidId = raidId, section = section } or { raidId = raidId, section = section }
    local repairRows = self.GetDataRepairInboxRows and self:GetDataRepairInboxRows(raidId, 24) or {}
    local scoreRows = self.GetBossDataConfidenceScoreRows and self:GetBossDataConfidenceScoreRows(raidId, encounter, 24) or {}
    local rows = {}
    local frame, parent, y = self:BeginMainTab("dataqahub", "Data QA Hub", 5600, self:MainRouteOptions("tools.dataqahub", options, routeParams))

    y = addToolHero(parent, "Data QA", "One data workflow for repair inbox, route smoke, boss scores, source audit, regression, freshness, runtime watchdog, storage pressure, and cache cleanup.", y, {
        eyebrow = "Data Workflow Hub",
        state = (countWorkflowRows(repairRows, "danger") + countWorkflowRows(scoreRows, "danger")) > 0 and "danger" or "selected",
        texture = "Interface\\Icons\\INV_Misc_EngGizmos_19",
        badges = {
            { label = tostring(#repairRows) .. " repair", state = countWorkflowRows(repairRows, "danger") > 0 and "danger" or "expanded", detail = "Repair inbox rows for the selected raid." },
            { label = tostring(#scoreRows) .. " score", state = countWorkflowRows(scoreRows, "danger") > 0 and "danger" or "selected", detail = "Strict boss data score rows." },
            { label = encounter and toolTrim(encounter.name, 16) or "Raid scoped", state = encounter and "selected" or "expanded", detail = "Boss context used by validation and source audit sections." },
        },
        primaryLabel = "Repair",
        primaryRoute = "tools.dataqahub",
        primaryParams = workflowParams(routeParams, { section = "repair" }),
    })
    y = addToolMetricRow(parent, y, {
        { label = "Repair", value = tostring(#repairRows), detail = "Inbox rows.", state = countWorkflowRows(repairRows, "danger") > 0 and "danger" or "expanded", routeId = "tools.dataqahub", params = workflowParams(routeParams, { section = "repair" }) },
        { label = "Boss Score", value = tostring(#scoreRows), detail = "Data score rows.", state = countWorkflowRows(scoreRows, "danger") > 0 and "danger" or "selected", routeId = "tools.dataqahub", params = workflowParams(routeParams, { section = "validation" }) },
        { label = "Freshness", value = tostring(countWorkflowRows(self.GetDataFreshnessRows and self:GetDataFreshnessRows(20) or {})), detail = "Generated data age.", state = "expanded", routeId = "tools.dataqahub", params = workflowParams(routeParams, { section = "overview" }) },
        { label = "Runtime", value = tostring(countWorkflowRows(self.GetRuntimeWatchdogRows and self:GetRuntimeWatchdogRows(20) or {})), detail = "Watchdog rows.", state = "danger", routeId = "tools.dataqahub", params = workflowParams(routeParams, { section = "runtime" }) },
    })
    y = addWorkflowTabs(self, parent, y, "tools.dataqahub", DATA_QA_SECTIONS, section, routeParams)
    y = addToolActionStrip(parent, y, {
        { label = "Repair Inbox", detail = "Open the detailed repair inbox.", routeId = "tools.repairinbox", params = raidId and { raidId = raidId } or nil, state = "danger", icon = "Interface\\Icons\\INV_Misc_Wrench_01" },
        { label = "Smoke Test", detail = "Render major routes and catch Lua errors.", routeId = "tools.routesmoke", state = "danger", icon = "Interface\\Icons\\INV_Misc_EngGizmos_19" },
        { label = "Boss Score", detail = "Strict per-boss data completeness.", routeId = "tools.bossdatascore", params = encounter and { encounterId = encounter.id, raidId = raidId } or raidId and { raidId = raidId } or nil, state = "danger", icon = "Interface\\Icons\\Spell_Holy_BorrowedTime" },
        { label = "Watchdog", detail = "Runtime errors, blocked actions, cache, and model issues.", routeId = "tools.watchdog", state = "expanded", icon = "Interface\\Icons\\Ability_Rogue_FindWeakness" },
    })

    if section == "overview" then
        appendWorkflowRows(rows, repairRows, "Repair: ", 18)
        appendWorkflowRows(rows, self.GetRaidCompletenessRows and self:GetRaidCompletenessRows(raidId, 20) or {}, "Complete: ", 20)
        appendWorkflowRows(rows, self.GetDataFreshnessRows and self:GetDataFreshnessRows(20) or {}, "Fresh: ", 20)
        appendWorkflowRows(rows, self.GetBossDataQualityRows and self:GetBossDataQualityRows(20) or {}, "Quality: ", 20)
    elseif section == "repair" then
        appendWorkflowRows(rows, repairRows, "Repair: ", 40)
        appendWorkflowRows(rows, self.GetDataFixQueueRows and self:GetDataFixQueueRows(raidId, 40) or {}, "Fix: ", 40)
        appendWorkflowRows(rows, self.GetBossDataAutoFixRows and self:GetBossDataAutoFixRows(raidId, encounter, 40) or {}, "Auto: ", 40)
    elseif section == "validation" then
        appendWorkflowRows(rows, scoreRows, "Score: ", 40)
        appendWorkflowRows(rows, self.GetBossQAChecklistRows and self:GetBossQAChecklistRows(raidId, encounter, 40) or {}, "Checklist: ", 40)
        appendWorkflowRows(rows, self.GetEncounterRegressionRows and self:GetEncounterRegressionRows(raidId, encounter, 40) or {}, "Regression: ", 40)
        appendWorkflowRows(rows, self.GetRouteSmokeRows and self:GetRouteSmokeRows(40) or {}, "Smoke: ", 40)
    elseif section == "source" then
        appendWorkflowRows(rows, self.GetBossDataSourceAuditRows and self:GetBossDataSourceAuditRows(raidId, encounter, 50) or {}, "Source: ", 50)
        appendWorkflowRows(rows, self.GetBossDataDiffReviewRows and self:GetBossDataDiffReviewRows(raidId, encounter, 40) or {}, "Diff: ", 40)
        appendWorkflowRows(rows, self.GetEncounterEvidenceV2Rows and self:GetEncounterEvidenceV2Rows(raidId, encounter, 40) or {}, "Evidence: ", 40)
        appendWorkflowRows(rows, self.GetExternalExportHelperRows and self:GetExternalExportHelperRows(encounter, raidId, 30) or {}, "Export: ", 30)
    elseif section == "runtime" then
        appendWorkflowRows(rows, self.GetRuntimeWatchdogRows and self:GetRuntimeWatchdogRows(40) or {}, "Watchdog: ", 40)
        appendWorkflowRows(rows, self.GetPerformanceProfilerRows and self:GetPerformanceProfilerRows(40) or {}, "Profiler: ", 40)
        appendWorkflowRows(rows, self.GetSavedDataSizeRows and self:GetSavedDataSizeRows(30) or {}, "Size: ", 30)
        appendWorkflowRows(rows, self.GetSavedVariablesGuardRows and self:GetSavedVariablesGuardRows(30) or {}, "Guard: ", 30)
        appendWorkflowRows(rows, self.GetInspectCacheResolverRows and self:GetInspectCacheResolverRows() or {}, "Cache: ", 20)
    end

    if #rows == 0 then
        table.insert(rows, { label = "No QA rows", detail = "Run route smoke, open a supported raid, or select a boss to populate validation data.", routeId = "tools.routesmoke", state = "muted" })
    end
    y = addRoutedRows(parent, y, rows)
    frame.scrollChild:SetHeight(math.max(5600, math.abs(y) + 80))
end

function Addon:ShowEncounterRegressionSimulatorInFrame(encounter, options)
    options = options or {}
    local params = options.routeParams or {}
    encounter = resolveEncounter(self, encounter)
    local raidId = params.raidId or (encounter and encounter.raidId) or routeRaidId(self, params)
    local routeParams = encounter and { encounterId = encounter.id, raidId = raidId } or (raidId and { raidId = raidId } or nil)
    local frame, parent, y = self:BeginMainTab("regression", "Encounter Regression", 3600, self:MainRouteOptions("tools.regression", options, routeParams))
    y = addRaidSwitchButtons(parent, y, "tools.regression", raidId)
    local x = 0
    x, y = addWrappedButton(parent, encounter and "Run Boss" or "Run Raid", x, y, 112, function()
        local ok, message = Addon:RunEncounterRegressionSimulator(raidId, encounter)
        Addon:Print(message)
        Addon:NavigateToRoute("tools.regression", routeParams, { replace = true })
    end, "danger")
    x, y = addWrappedButton(parent, "QA Dashboard", x, y, 120, function()
        Addon:NavigateToRoute("tools.qadashboard", raidId and { raidId = raidId } or nil)
    end, "selected")
    x, y = addWrappedButton(parent, "Auto-Fix", x, y, 86, function()
        Addon:NavigateToRoute("tools.autofix", routeParams)
    end, "expanded")
    x, y = addWrappedButton(parent, "Smoke", x, y, 72, function()
        local _, message = Addon:RunRouteSmokeTest()
        Addon:Print(message)
        Addon:NavigateToRoute("tools.routesmoke")
    end, "danger")
    y = y - 42
    y = addRoutedRows(parent, y, self.GetEncounterRegressionRows and self:GetEncounterRegressionRows(raidId, encounter, 160) or {})
    frame.scrollChild:SetHeight(math.max(3600, math.abs(y) + 80))
end

function Addon:ShowBossDataAutoFixerInFrame(encounter, options)
    options = options or {}
    local params = options.routeParams or {}
    encounter = resolveEncounter(self, encounter)
    local raidId = params.raidId or (encounter and encounter.raidId) or routeRaidId(self, params)
    local routeParams = encounter and { encounterId = encounter.id, raidId = raidId } or (raidId and { raidId = raidId } or nil)
    local frame, parent, y = self:BeginMainTab("autofix", "Boss Data Auto-Fix", 3600, self:MainRouteOptions("tools.autofix", options, routeParams))
    y = addRaidSwitchButtons(parent, y, "tools.autofix", raidId)
    local x = 0
    x, y = addWrappedButton(parent, "Refresh", x, y, 82, function()
        local _, message = Addon:RefreshBossDataAutoFixSuggestions(raidId, encounter)
        Addon:Print(message)
        Addon:NavigateToRoute("tools.autofix", routeParams, { replace = true })
    end, "selected")
    x, y = addWrappedButton(parent, "Apply First", x, y, 102, function()
        local _, message = Addon:ApplyFirstBossDataAutoFixSuggestion(raidId, encounter)
        Addon:Print(message)
        Addon:NavigateToRoute("tools.autofix", routeParams, { replace = true })
    end, "danger")
    x, y = addWrappedButton(parent, "Regression", x, y, 104, function()
        Addon:NavigateToRoute("tools.regression", routeParams)
    end, "expanded")
    x, y = addWrappedButton(parent, "Data Editor", x, y, 104, function()
        Addon:NavigateToRoute("tools.dataeditor", encounter and { encounterId = encounter.id } or nil)
    end, encounter and "selected" or "muted")
    y = y - 42
    y = addRoutedRows(parent, y, self.GetBossDataAutoFixRows and self:GetBossDataAutoFixRows(raidId, encounter, 160) or {})
    frame.scrollChild:SetHeight(math.max(3600, math.abs(y) + 80))
end

function Addon:ShowAssignmentWhiteboardInFrame(encounter, options)
    options = options or {}
    local params = options.routeParams or {}
    encounter = resolveEncounter(self, encounter)
    local routeParams = encounter and { encounterId = encounter.id } or nil
    local frame, parent, y = self:BeginMainTab("whiteboard", "Assignment Whiteboard", 4200, self:MainRouteOptions("tools.whiteboard", options, routeParams))
    local width = contentWidth(parent)
    local col = math.floor((width - 20) / 3)
    local slotInput = addInlineInput(parent, "Slot", 0, y, col, params.slotId or "stage_1")
    local playerInput = addInlineInput(parent, "Player", col + 10, y, col, params.playerName or defaultPlayerName(options))
    local noteInput = addInlineInput(parent, "Note", (col + 10) * 2, y, col, params.note or "")
    y = y - 58
    local x = 0
    x, y = addWrappedButton(parent, "Save Slot", x, y, 96, function()
        local _, message = Addon:SetAssignmentWhiteboardSlot(encounter, slotInput:GetText(), playerInput:GetText(), noteInput:GetText())
        Addon:Print(message)
        Addon:NavigateToRoute("tools.whiteboard", routeParams, { replace = true })
    end, encounter and "selected" or "muted")
    x, y = addWrappedButton(parent, "Assign V2", x, y, 92, function()
        Addon:NavigateToRoute("tools.assignv2", routeParams)
    end, encounter and "danger" or "muted")
    x, y = addWrappedButton(parent, "Autofill", x, y, 86, function()
        Addon:NavigateToRoute("tools.autofill", routeParams)
    end, encounter and "expanded" or "muted")
    x, y = addWrappedButton(parent, "Acks", x, y, 66, function()
        Addon:NavigateToRoute("tools.assignmentack", routeParams)
    end, encounter and "selected" or "muted")
    y = y - 42
    y = addRoutedRows(parent, y, self.GetAssignmentWhiteboardRows and self:GetAssignmentWhiteboardRows(encounter, 180) or {})
    frame.scrollChild:SetHeight(math.max(4200, math.abs(y) + 80))
end

function Addon:ShowRaidNightModeInFrame(options)
    options = options or {}
    local params = options.routeParams or {}
    local raidId = routeRaidId(self, params)
    local frame, parent, y = self:BeginMainTab("raidnightmode", "Raid Night Mode", 3200, self:MainRouteOptions("tools.raidnightmode", options, raidId and { raidId = raidId } or nil))
    y = addRaidSwitchButtons(parent, y, "tools.raidnightmode", raidId)
    local x = 0
    x, y = addWrappedButton(parent, "Enable", x, y, 82, function()
        local _, message = Addon:SetRaidNightModeEnabled(true, raidId)
        Addon:Print(message)
        Addon:NavigateToRoute("tools.raidnightmode", raidId and { raidId = raidId } or nil, { replace = true })
    end, "selected")
    x, y = addWrappedButton(parent, "Disable", x, y, 82, function()
        local _, message = Addon:SetRaidNightModeEnabled(false, raidId)
        Addon:Print(message)
        Addon:NavigateToRoute("tools.raidnightmode", raidId and { raidId = raidId } or nil, { replace = true })
    end, "muted")
    x, y = addWrappedButton(parent, "Auto Scan", x, y, 96, function()
        local _, message = Addon:RunRaidStartAutoScan("raid night mode")
        Addon:Print(message)
        Addon:NavigateToRoute("tools.raidnightmode", raidId and { raidId = raidId } or nil, { replace = true })
    end, "expanded")
    x, y = addWrappedButton(parent, "QA", x, y, 58, function()
        Addon:NavigateToRoute("tools.qadashboard", raidId and { raidId = raidId } or nil)
    end, "danger")
    y = y - 42
    y = addRoutedRows(parent, y, self.GetRaidNightModeRows and self:GetRaidNightModeRows(raidId, 120) or {})
    frame.scrollChild:SetHeight(math.max(3200, math.abs(y) + 80))
end

function Addon:ShowOfficerSyncDiffInFrame(options)
    options = options or {}
    local params = options.routeParams or {}
    local frame, parent, y = self:BeginMainTab("syncdiff", "Sync Pack Diff", 2600, self:MainRouteOptions("tools.syncdiff", options, nil))
    local width = contentWidth(parent)
    local input = addInlineInput(parent, "Paste TRCOP2/TRCOP3 Pack", 0, y, math.min(width - 120, 560), params.pack or "")
    local preview = UI.Track(parent, UI.CreateButton(nil, parent, "Preview", 92, 24))
    preview:SetPoint("TOPLEFT", parent, "TOPLEFT", math.min(width - 102, 580), y - 18)
    UI.SetButtonAccent(preview, "selected")
    preview:SetScript("OnClick", function()
        local _, message = Addon:PreviewOfficerSyncPackDiff(input:GetText())
        Addon:Print(message)
        Addon:NavigateToRoute("tools.syncdiff", nil, { replace = true })
    end)
    y = y - 58
    local x = 0
    x, y = addWrappedButton(parent, "Sync v3", x, y, 84, function()
        Addon:NavigateToRoute("tools.syncv3")
    end, "expanded")
    x, y = addWrappedButton(parent, "Privacy", x, y, 82, function()
        Addon:NavigateToRoute("tools.syncprivacy")
    end, "danger")
    y = y - 42
    y = addRoutedRows(parent, y, self.GetOfficerSyncPackDiffRows and self:GetOfficerSyncPackDiffRows(100) or {})
    frame.scrollChild:SetHeight(math.max(2600, math.abs(y) + 80))
end

function Addon:ShowWishlistTemplateBuilderInFrame(options)
    options = options or {}
    local params = options.routeParams or {}
    local raidId = routeRaidId(self, params)
    local playerName = params.playerName or defaultPlayerName(options)
    local templateId = params.templateId or "warrior_prot"
    local frame, parent, y = self:BeginMainTab("wishlisttemplates", "Wishlist Templates", 4200, self:MainRouteOptions("tools.wishlisttemplates", options, { templateId = templateId, raidId = raidId, playerName = playerName }))
    y = addRaidSwitchButtons(parent, y, "tools.wishlisttemplates", raidId)
    local width = contentWidth(parent)
    local templateInput = addInlineInput(parent, "Template ID", 0, y, math.floor((width - 10) / 2), templateId)
    local playerInput = addInlineInput(parent, "Player", math.floor((width + 10) / 2), y, math.floor((width - 10) / 2), playerName)
    y = y - 58
    local x = 0
    x, y = addWrappedButton(parent, "Open", x, y, 72, function()
        Addon:NavigateToRoute("tools.wishlisttemplates", { templateId = templateInput:GetText(), raidId = raidId, playerName = playerInput:GetText() }, { replace = true })
    end, "selected")
    x, y = addWrappedButton(parent, "Apply", x, y, 76, function()
        local _, message = Addon:ApplyWishlistTemplate(templateInput:GetText(), playerInput:GetText(), raidId)
        Addon:Print(message)
        Addon:NavigateToRoute("tools.wishlisttemplates", { templateId = templateInput:GetText(), raidId = raidId, playerName = playerInput:GetText() }, { replace = true })
    end, "danger")
    x, y = addWrappedButton(parent, "Wishlist", x, y, 86, function()
        Addon:NavigateToRoute("memory.wishlist")
    end, "expanded")
    y = y - 42
    y = addRoutedRows(parent, y, self.GetWishlistTemplateRows and self:GetWishlistTemplateRows(templateId, raidId, playerName, 160) or {})
    frame.scrollChild:SetHeight(math.max(4200, math.abs(y) + 80))
end

function Addon:ShowLootDramaPreventionV2InFrame(options)
    options = options or {}
    local params = options.routeParams or {}
    local itemValue = params.itemValue or params.itemId or ""
    local frame, parent, y = self:BeginMainTab("lootdrama2", "Loot Drama Prevention V2", 3600, self:MainRouteOptions("tools.lootdrama2", options, itemValue ~= "" and { itemValue = itemValue } or nil))
    y = addItemSearch(parent, y, "tools.lootdrama2", itemValue)
    local x = 0
    x, y = addWrappedButton(parent, "Council V2", x, y, 96, function()
        Addon:NavigateToRoute("tools.lootcouncilv2", itemValue ~= "" and { itemValue = itemValue } or nil)
    end, "selected")
    x, y = addWrappedButton(parent, "Trade Safety", x, y, 112, function()
        Addon:NavigateToRoute("tools.tradesafety", itemValue ~= "" and { itemValue = itemValue } or nil)
    end, "danger")
    x, y = addWrappedButton(parent, "Receipt", x, y, 82, function()
        Addon:NavigateToRoute("tools.lootreceipt", itemValue ~= "" and { itemValue = itemValue } or nil)
    end, "expanded")
    y = y - 42
    y = addRoutedRows(parent, y, self.GetLootDramaPreventionV2Rows and self:GetLootDramaPreventionV2Rows(itemValue, 140) or {})
    frame.scrollChild:SetHeight(math.max(3600, math.abs(y) + 80))
end

function Addon:ShowPerformanceProfilerInFrame(options)
    local frame, parent, y = self:BeginMainTab("profiler", "Performance Profiler", 3000, self:MainRouteOptions("tools.profiler", options or {}))
    local x = 0
    x, y = addWrappedButton(parent, "Clear", x, y, 72, function()
        local _, message = Addon:ClearPerformanceProfiler()
        Addon:Print(message)
        Addon:NavigateToRoute("tools.profiler", nil, { replace = true })
    end, "danger")
    x, y = addWrappedButton(parent, "Watchdog", x, y, 90, function()
        Addon:NavigateToRoute("tools.watchdog")
    end, "expanded")
    x, y = addWrappedButton(parent, "SV Guard", x, y, 86, function()
        Addon:NavigateToRoute("tools.svguard")
    end, "selected")
    x, y = addWrappedButton(parent, "QA", x, y, 58, function()
        Addon:NavigateToRoute("tools.qadashboard")
    end, "danger")
    y = y - 42
    y = addRoutedRows(parent, y, self.GetPerformanceProfilerRows and self:GetPerformanceProfilerRows(140) or {})
    frame.scrollChild:SetHeight(math.max(3000, math.abs(y) + 80))
end

function Addon:ShowSocialMemoryInFrame(options)
    options = options or {}
    local params = options.routeParams or {}
    local playerName = params.playerName or defaultPlayerName(options)
    local frame, parent, y = self:BeginMainTab("socialmemory", "Social Memory", 3600, self:MainRouteOptions("tools.socialmemory", options, playerName ~= "" and { playerName = playerName } or nil))
    local playerInput
    y, playerInput = addPlayerSearch(parent, y, "Player", "tools.socialmemory", playerName)
    local width = contentWidth(parent)
    local col = math.floor((width - 20) / 3)
    local severityInput = addInlineInput(parent, "Severity", 0, y, col, params.severity or "watch")
    local evidenceInput = addInlineInput(parent, "Evidence", col + 10, y, col, params.evidence or "")
    local daysInput = addInlineInput(parent, "Days", (col + 10) * 2, y, col, params.days or "")
    y = y - 58
    local noteInput = addInlineInput(parent, "Private Note", 0, y, width, params.note or "")
    y = y - 58
    local x = 0
    x, y = addWrappedButton(parent, "Save", x, y, 72, function()
        local currentPlayer = playerInput and playerInput:GetText() or playerName
        local _, message = Addon:SetSocialMemoryEvidence(currentPlayer, severityInput:GetText(), evidenceInput:GetText(), noteInput:GetText(), daysInput:GetText())
        Addon:Print(message)
        Addon:NavigateToRoute("tools.socialmemory", { playerName = currentPlayer }, { replace = true })
    end, "danger")
    x, y = addWrappedButton(parent, "Profile", x, y, 82, function()
        Addon:NavigateToRoute("memory.player", { playerName = playerInput and playerInput:GetText() or playerName })
    end, "expanded")
    x, y = addWrappedButton(parent, "Warnings", x, y, 92, function()
        Addon:NavigateToRoute("memory.warnings")
    end, "selected")
    y = y - 42
    y = addRoutedRows(parent, y, self.GetSocialMemoryRows and self:GetSocialMemoryRows(playerName ~= "" and playerName or nil, 150) or {})
    frame.scrollChild:SetHeight(math.max(3600, math.abs(y) + 80))
end

function Addon:ShowFullQADashboardInFrame(options)
    options = options or {}
    local params = options.routeParams or {}
    local raidId = routeRaidId(self, params)
    local frame, parent, y = self:BeginMainTab("qadashboard", "Full In-Game QA", 4600, self:MainRouteOptions("tools.qadashboard", options, raidId and { raidId = raidId } or nil))
    y = addRaidSwitchButtons(parent, y, "tools.qadashboard", raidId)
    local x = 0
    x, y = addWrappedButton(parent, "Route Smoke", x, y, 104, function()
        local _, message = Addon:RunRouteSmokeTest()
        Addon:Print(message)
        Addon:NavigateToRoute("tools.qadashboard", raidId and { raidId = raidId } or nil, { replace = true })
    end, "danger")
    x, y = addWrappedButton(parent, "Regression", x, y, 104, function()
        local _, message = Addon:RunEncounterRegressionSimulator(raidId)
        Addon:Print(message)
        Addon:NavigateToRoute("tools.qadashboard", raidId and { raidId = raidId } or nil, { replace = true })
    end, "selected")
    x, y = addWrappedButton(parent, "Auto-Fix", x, y, 88, function()
        local _, message = Addon:RefreshBossDataAutoFixSuggestions(raidId)
        Addon:Print(message)
        Addon:NavigateToRoute("tools.qadashboard", raidId and { raidId = raidId } or nil, { replace = true })
    end, "expanded")
    x, y = addWrappedButton(parent, "Profiler", x, y, 82, function()
        Addon:NavigateToRoute("tools.profiler")
    end, "selected")
    y = y - 42
    y = addRoutedRows(parent, y, self.GetFullQADashboardRows and self:GetFullQADashboardRows(raidId, 180) or {})
    frame.scrollChild:SetHeight(math.max(4600, math.abs(y) + 80))
end

function Addon:ShowLiveRecorderCaptureGoalsInFrame(encounter, options)
    options = options or {}
    local params = options.routeParams or {}
    encounter = resolveEncounter(self, encounter or params.encounterId)
    local raidId = params.raidId or (encounter and encounter.raidId) or routeRaidId(self, params)
    local routeParams = encounter and { encounterId = encounter.id, raidId = raidId } or (raidId and { raidId = raidId } or nil)
    local frame, parent, y = self:BeginMainTab("capturegoals", "Live Recorder Capture Goals", 4200, self:MainRouteOptions("tools.capturegoals", options, routeParams))
    y = addRaidSwitchButtons(parent, y, "tools.capturegoals", raidId)
    local x = 0
    x, y = addWrappedButton(parent, "Refresh", x, y, 82, function()
        local _, message = Addon:RefreshLiveRecorderCaptureGoals(raidId, encounter)
        Addon:Print(message)
        Addon:NavigateToRoute("tools.capturegoals", routeParams, { replace = true })
    end, "selected")
    x, y = addWrappedButton(parent, "Recorder", x, y, 92, function()
        Addon:NavigateToRoute("tools.recorder", routeParams)
    end, "expanded")
    x, y = addWrappedButton(parent, "Auto-Fix", x, y, 86, function()
        Addon:NavigateToRoute("tools.autofix", routeParams)
    end, "danger")
    x, y = addWrappedButton(parent, "Data Editor", x, y, 104, function()
        Addon:NavigateToRoute("tools.dataeditor", encounter and { encounterId = encounter.id } or nil)
    end, encounter and "selected" or "muted")
    y = y - 42
    y = addRoutedRows(parent, y, self.GetLiveRecorderCaptureGoalRows and self:GetLiveRecorderCaptureGoalRows(raidId, encounter, 180) or {})
    frame.scrollChild:SetHeight(math.max(4200, math.abs(y) + 80))
end

function Addon:ShowObservedTimerCalibrationInFrame(encounter, options)
    options = options or {}
    local params = options.routeParams or {}
    encounter = resolveEncounter(self, encounter or params.encounterId)
    local raidId = params.raidId or (encounter and encounter.raidId) or routeRaidId(self, params)
    local routeParams = encounter and { encounterId = encounter.id, raidId = raidId } or (raidId and { raidId = raidId } or nil)
    local frame, parent, y = self:BeginMainTab("timercalibration", "Observed Timer Calibration", 1800, self:MainRouteOptions("tools.timercalibration", options, routeParams))
    y = addRaidSwitchButtons(parent, y, "tools.timercalibration", raidId)
    local x = 0
    x, y = addWrappedButton(parent, "Refresh", x, y, 82, function()
        local _, message = Addon:RefreshObservedTimerCalibration(raidId, encounter)
        Addon:Print(message)
        Addon:NavigateToRoute("tools.timercalibration", routeParams, { replace = true })
    end, "selected")
    x, y = addWrappedButton(parent, "Timers", x, y, 72, function()
        Addon:NavigateToRoute("tools.timers", encounter and { encounterId = encounter.id } or nil)
    end, encounter and "expanded" or "muted")
    x, y = addWrappedButton(parent, "Guide Reality", x, y, 116, function()
        Addon:NavigateToRoute("tools.guidereality", encounter and { encounterId = encounter.id } or nil)
    end, encounter and "danger" or "muted")
    x, y = addWrappedButton(parent, "Recorder", x, y, 92, function()
        Addon:NavigateToRoute("tools.recorder", routeParams)
    end, "selected")
    y = y - 42
    y = addCompactRoutedRows(parent, y, self.GetObservedTimerCalibrationRows and self:GetObservedTimerCalibrationRows(raidId, encounter, 180) or {}, { rowHeight = 22, gap = 1 })
    frame.scrollChild:SetHeight(math.max(900, math.abs(y) + 80))
end

function Addon:ShowWipeRootCauseClassifierInFrame(encounter, options)
    options = options or {}
    local params = options.routeParams or {}
    encounter = resolveEncounter(self, encounter or params.encounterId)
    local raidId = params.raidId or (encounter and encounter.raidId) or routeRaidId(self, params)
    local routeParams = encounter and { encounterId = encounter.id, raidId = raidId } or (raidId and { raidId = raidId } or nil)
    local frame, parent, y = self:BeginMainTab("wipecauses", "Wipe Root Causes", 3800, self:MainRouteOptions("tools.wipecauses", options, routeParams))
    y = addRaidSwitchButtons(parent, y, "tools.wipecauses", raidId)
    local x = 0
    x, y = addWrappedButton(parent, "Classify", x, y, 86, function()
        local _, message = Addon:ClassifyWipeRootCauses(raidId, encounter)
        Addon:Print(message)
        Addon:NavigateToRoute("tools.wipecauses", routeParams, { replace = true })
    end, "danger")
    x, y = addWrappedButton(parent, "Pull Replay", x, y, 102, function()
        Addon:NavigateToRoute("tools.pullreplay", encounter and { encounterId = encounter.id } or nil)
    end, encounter and "expanded" or "muted")
    x, y = addWrappedButton(parent, "Personal Coach", x, y, 126, function()
        Addon:NavigateToRoute("tools.personalcoach", encounter and { encounterId = encounter.id } or nil)
    end, encounter and "selected" or "muted")
    x, y = addWrappedButton(parent, "Assignments", x, y, 112, function()
        Addon:NavigateToRoute("tools.assignments", encounter and { encounterId = encounter.id } or nil)
    end, encounter and "danger" or "muted")
    y = y - 42
    y = addRoutedRows(parent, y, self.GetWipeRootCauseRows and self:GetWipeRootCauseRows(raidId, encounter, 160) or {})
    frame.scrollChild:SetHeight(math.max(3800, math.abs(y) + 80))
end

function Addon:ShowNextThirtySecondsInFrame(encounter, options)
    options = options or {}
    local params = options.routeParams or {}
    encounter = resolveEncounter(self, encounter or params.encounterId)
    local routeParams = encounter and { encounterId = encounter.id } or nil
    local frame, parent, y = self:BeginMainTab("nextthirty", "Next 30 Seconds", 3200, self:MainRouteOptions("tools.nextthirty", options, routeParams))
    local x = 0
    x, y = addWrappedButton(parent, "Enable", x, y, 78, function()
        local _, message = Addon:SetNextThirtyModeEnabled(true)
        Addon:Print(message)
        Addon:NavigateToRoute("tools.nextthirty", routeParams, { replace = true })
    end, "selected")
    x, y = addWrappedButton(parent, "Disable", x, y, 82, function()
        local _, message = Addon:SetNextThirtyModeEnabled(false)
        Addon:Print(message)
        Addon:NavigateToRoute("tools.nextthirty", routeParams, { replace = true })
    end, "muted")
    x, y = addWrappedButton(parent, "Timers", x, y, 72, function()
        Addon:NavigateToRoute("tools.timers", routeParams)
    end, encounter and "expanded" or "muted")
    x, y = addWrappedButton(parent, "Voice", x, y, 68, function()
        Addon:NavigateToRoute("tools.voicescript", routeParams)
    end, encounter and "selected" or "muted")
    x, y = addWrappedButton(parent, "Owners", x, y, 78, function()
        Addon:NavigateToRoute("tools.ownershipmatrix", routeParams)
    end, encounter and "danger" or "muted")
    y = y - 42
    y = addRoutedRows(parent, y, self.GetNextThirtySecondsRows and self:GetNextThirtySecondsRows(encounter, 120) or {})
    frame.scrollChild:SetHeight(math.max(3200, math.abs(y) + 80))
end

function Addon:ShowBossDataDiffReviewInFrame(encounter, options)
    options = options or {}
    local params = options.routeParams or {}
    encounter = resolveEncounter(self, encounter or params.encounterId)
    local raidId = params.raidId or (encounter and encounter.raidId) or routeRaidId(self, params)
    local routeParams = encounter and { encounterId = encounter.id, raidId = raidId } or (raidId and { raidId = raidId } or nil)
    local frame, parent, y = self:BeginMainTab("datadiffreview", "Boss Data Diff Review", 4200, self:MainRouteOptions("tools.datadiffreview", options, routeParams))
    y = addRaidSwitchButtons(parent, y, "tools.datadiffreview", raidId)
    local x = 0
    x, y = addWrappedButton(parent, "Build Review", x, y, 112, function()
        local _, message = Addon:BuildBossDataDiffReview(raidId, encounter)
        Addon:Print(message)
        Addon:NavigateToRoute("tools.datadiffreview", routeParams, { replace = true })
    end, "selected")
    x, y = addWrappedButton(parent, "Auto-Fix", x, y, 86, function()
        Addon:NavigateToRoute("tools.autofix", routeParams)
    end, "danger")
    x, y = addWrappedButton(parent, "Data Editor", x, y, 104, function()
        Addon:NavigateToRoute("tools.dataeditor", encounter and { encounterId = encounter.id } or nil)
    end, encounter and "expanded" or "muted")
    x, y = addWrappedButton(parent, "Sync Diff", x, y, 88, function()
        Addon:NavigateToRoute("tools.syncdiff")
    end, "selected")
    y = y - 42
    y = addRoutedRows(parent, y, self.GetBossDataDiffReviewRows and self:GetBossDataDiffReviewRows(raidId, encounter, 180) or {})
    frame.scrollChild:SetHeight(math.max(4200, math.abs(y) + 80))
end

function Addon:ShowExternalExportHelpersInFrame(encounter, options)
    options = options or {}
    local params = options.routeParams or {}
    encounter = resolveEncounter(self, encounter or params.encounterId)
    local raidId = params.raidId or (encounter and encounter.raidId) or routeRaidId(self, params)
    local routeParams = encounter and { encounterId = encounter.id, raidId = raidId } or (raidId and { raidId = raidId } or nil)
    local frame, parent, y = self:BeginMainTab("externalexports", "External Export Helpers", 3800, self:MainRouteOptions("tools.externalexports", options, routeParams))
    y = addRaidSwitchButtons(parent, y, "tools.externalexports", raidId)
    local x = 0
    for _, data in ipairs({
        { "MRT", "mrt", 64, "selected" },
        { "WeakAura", "weakaura", 96, "expanded" },
        { "Assignments", "assignments", 112, "danger" },
        { "Raid Report", "raidreport", 108, "selected" },
    }) do
        x, y = addWrappedButton(parent, data[1], x, y, data[3], function()
            local _, message = Addon:BuildExternalExportSnippet(data[2], encounter, raidId)
            Addon:Print(message)
            Addon:NavigateToRoute("tools.externalexports", routeParams, { replace = true })
        end, data[4])
    end
    y = y - 42
    y = addRoutedRows(parent, y, self.GetExternalExportHelperRows and self:GetExternalExportHelperRows(encounter, raidId, 160) or {})
    frame.scrollChild:SetHeight(math.max(3800, math.abs(y) + 80))
end

function Addon:ShowReadinessInspectionQueueInFrame(options)
    options = options or {}
    local params = options.routeParams or {}
    local raidId = routeRaidId(self, params)
    local frame, parent, y = self:BeginMainTab("inspectqueue", "Readiness Inspection Queue", 3800, self:MainRouteOptions("tools.inspectqueue", options, raidId and { raidId = raidId } or nil))
    y = addRaidSwitchButtons(parent, y, "tools.inspectqueue", raidId)
    local playerInput
    y, playerInput = addPlayerSearch(parent, y, "Player", "tools.inspectqueue", params.playerName or defaultPlayerName(options))
    local x = 0
    x, y = addWrappedButton(parent, "Refresh Queue", x, y, 122, function()
        local _, message = Addon:RefreshReadinessInspectionQueue(raidId)
        Addon:Print(message)
        Addon:NavigateToRoute("tools.inspectqueue", raidId and { raidId = raidId, playerName = playerInput and playerInput:GetText() or nil } or nil, { replace = true })
    end, "selected")
    x, y = addWrappedButton(parent, "Scan Player", x, y, 110, function()
        local _, message = Addon:RequestReadinessInspection(playerInput and playerInput:GetText() or "")
        Addon:Print(message)
        Addon:NavigateToRoute("tools.inspectqueue", raidId and { raidId = raidId, playerName = playerInput and playerInput:GetText() or nil } or nil, { replace = true })
    end, "danger")
    x, y = addWrappedButton(parent, "Gear Audit", x, y, 98, function()
        Addon:NavigateToRoute("tools.gearaudit", playerInput and playerInput:GetText() ~= "" and { playerName = playerInput:GetText() } or nil)
    end, "expanded")
    x, y = addWrappedButton(parent, "Readiness", x, y, 94, function()
        Addon:NavigateToRoute("tools.readiness")
    end, "selected")
    y = y - 42
    y = addRoutedRows(parent, y, self.GetReadinessInspectionQueueRows and self:GetReadinessInspectionQueueRows(raidId, 160) or {})
    frame.scrollChild:SetHeight(math.max(3800, math.abs(y) + 80))
end

function Addon:ShowMechanicOwnershipMatrixInFrame(encounter, options)
    options = options or {}
    local params = options.routeParams or {}
    encounter = resolveEncounter(self, encounter or params.encounterId)
    local routeParams = encounter and { encounterId = encounter.id } or nil
    local frame, parent, y = self:BeginMainTab("ownershipmatrix", "Mechanic Ownership Matrix", 4600, self:MainRouteOptions("tools.ownershipmatrix", options, routeParams))
    local width = contentWidth(parent)
    local col = math.floor((width - 30) / 4)
    local mechanicInput = addInlineInput(parent, "Mechanic ID", 0, y, col, params.mechanicId or "ability_")
    local playerInput = addInlineInput(parent, "Owner", col + 10, y, col, params.playerName or defaultPlayerName(options))
    local backupInput = addInlineInput(parent, "Backup", (col + 10) * 2, y, col, params.backupName or "")
    local noteInput = addInlineInput(parent, "Note", (col + 10) * 3, y, col, params.note or "")
    y = y - 58
    local x = 0
    x, y = addWrappedButton(parent, "Save Owner", x, y, 104, function()
        local _, message = Addon:SetMechanicOwner(encounter, mechanicInput:GetText(), playerInput:GetText(), backupInput:GetText(), noteInput:GetText())
        Addon:Print(message)
        Addon:NavigateToRoute("tools.ownershipmatrix", routeParams, { replace = true })
    end, encounter and "selected" or "muted")
    x, y = addWrappedButton(parent, "Whiteboard", x, y, 104, function()
        Addon:NavigateToRoute("tools.whiteboard", routeParams)
    end, encounter and "expanded" or "muted")
    x, y = addWrappedButton(parent, "Acks", x, y, 62, function()
        Addon:NavigateToRoute("tools.assignmentack", routeParams)
    end, encounter and "danger" or "muted")
    x, y = addWrappedButton(parent, "Next 30", x, y, 82, function()
        Addon:NavigateToRoute("tools.nextthirty", routeParams)
    end, encounter and "selected" or "muted")
    y = y - 42
    y = addRoutedRows(parent, y, self.GetMechanicOwnershipMatrixRows and self:GetMechanicOwnershipMatrixRows(encounter, 200) or {})
    frame.scrollChild:SetHeight(math.max(4600, math.abs(y) + 80))
end

function Addon:ShowBossFarmAutomationInFrame(options)
    options = options or {}
    local params = options.routeParams or {}
    local encounter = resolveEncounter(self, params.encounterId)
    local raidId = params.raidId or (encounter and encounter.raidId) or routeRaidId(self, params)
    local routeParams = encounter and { encounterId = encounter.id, raidId = raidId } or (raidId and { raidId = raidId } or nil)
    local frame, parent, y = self:BeginMainTab("farmautomation", "Boss Farm Automation", 3800, self:MainRouteOptions("tools.farmautomation", options, routeParams))
    y = addRaidSwitchButtons(parent, y, "tools.farmautomation", raidId)
    local x = 0
    x, y = addWrappedButton(parent, "Refresh", x, y, 82, function()
        local _, message = Addon:RefreshBossFarmAutomation(raidId)
        Addon:Print(message)
        Addon:NavigateToRoute("tools.farmautomation", routeParams, { replace = true })
    end, "selected")
    x, y = addWrappedButton(parent, "Apply Boss", x, y, 104, function()
        local _, message = Addon:ApplyBossFarmAutomationSuggestion(encounter)
        Addon:Print(message)
        Addon:NavigateToRoute("tools.farmautomation", routeParams, { replace = true })
    end, encounter and "danger" or "muted")
    x, y = addWrappedButton(parent, "Farm Drift", x, y, 96, function()
        Addon:NavigateToRoute("tools.farmdrift", raidId and { raidId = raidId } or nil)
    end, "expanded")
    x, y = addWrappedButton(parent, "Progress", x, y, 86, function()
        Addon:NavigateToRoute("tools.bossprogress", raidId and { raidId = raidId } or nil)
    end, "selected")
    y = y - 42
    y = addRoutedRows(parent, y, self.GetBossFarmAutomationRows and self:GetBossFarmAutomationRows(raidId, 160) or {})
    frame.scrollChild:SetHeight(math.max(3800, math.abs(y) + 80))
end

function Addon:ShowTrashFarmInFrame(options)
    options = options or {}
    local params = options.routeParams or {}
    local frame, parent, y = self:BeginMainTab("trashfarm", "Trash Farm", 3000, self:MainRouteOptions("tools.trashfarm", options))
    local width = contentWidth(parent)
    local activeSession = self.GetActiveTrashFarmSession and self:GetActiveTrashFarmSession() or nil
    local x = 0

    x, y = addWrappedButton(parent, "Start BT", x, y, 82, function()
        local _, message = Addon:StartTrashFarm("bt_trash")
        Addon:Print(message)
        Addon:NavigateToRoute("tools.trashfarm", nil, { replace = true })
    end, activeSession and "muted" or "selected")
    x, y = addWrappedButton(parent, "Scan", x, y, 66, function()
        local _, message = Addon:ScanTrashFarmRoster("ui")
        Addon:Print(message)
        Addon:NavigateToRoute("tools.trashfarm", nil, { replace = true })
    end, activeSession and "expanded" or "muted")
    x, y = addWrappedButton(parent, "Run +1", x, y, 74, function()
        local _, message = Addon:CompleteTrashFarmRun()
        Addon:Print(message)
        Addon:NavigateToRoute("tools.trashfarm", nil, { replace = true })
    end, "selected")
    x, y = addWrappedButton(parent, "Export", x, y, 72, function()
        local _, message = Addon:PrintTrashFarmExport()
        Addon:Print(message)
    end, activeSession and "expanded" or "muted")
    x, y = addWrappedButton(parent, "End", x, y, 58, function()
        local _, message = Addon:EndTrashFarm()
        Addon:Print(message)
        Addon:NavigateToRoute("tools.trashfarm", nil, { replace = true })
    end, activeSession and "danger" or "muted")
    y = y - 42

    local col = math.floor((width - 20) / 3)
    local playerInput = addInlineInput(parent, "Player", 0, y, col, params.playerName or "")
    local itemInput = addInlineInput(parent, "Item ID Or Link", col + 10, y, col, params.itemValue or "")
    local countInput = addInlineInput(parent, "Copies Or Count", (col + 10) * 2, y, col, params.count or "")
    y = y - 58

    x = 0
    x, y = addWrappedButton(parent, "Save SR", x, y, 84, function()
        local _, message = Addon:SetTrashFarmReserve(playerInput:GetText(), itemInput:GetText(), countInput:GetText())
        Addon:Print(message)
        Addon:NavigateToRoute("tools.trashfarm", nil, { replace = true })
    end, "selected")
    x, y = addWrappedButton(parent, "Clear SR", x, y, 82, function()
        local _, message = Addon:ClearTrashFarmReserve(playerInput:GetText(), itemInput:GetText())
        Addon:Print(message)
        Addon:NavigateToRoute("tools.trashfarm", nil, { replace = true })
    end, "muted")
    x, y = addWrappedButton(parent, "Award", x, y, 76, function()
        local _, message = Addon:RecordTrashFarmAward(itemInput:GetText(), playerInput:GetText(), "manual", "UI")
        Addon:Print(message)
        Addon:NavigateToRoute("tools.trashfarm", nil, { replace = true })
    end, "expanded")
    x, y = addWrappedButton(parent, "Mark", x, y, 66, function()
        local _, message = Addon:RecordTrashFarmMark(playerInput:GetText(), countInput:GetText(), "manual")
        Addon:Print(message)
        Addon:NavigateToRoute("tools.trashfarm", nil, { replace = true })
    end, "selected")
    x, y = addWrappedButton(parent, "Heart Auto", x, y, 100, function()
        local _, message = Addon:RecordTrashFarmHeart("auto", playerInput:GetText(), countInput:GetText(), "manual")
        Addon:Print(message)
        Addon:NavigateToRoute("tools.trashfarm", nil, { replace = true })
    end, "selected")
    x, y = addWrappedButton(parent, "Heart Guild", x, y, 104, function()
        local _, message = Addon:RecordTrashFarmHeart("guild", playerInput:GetText(), countInput:GetText(), "manual")
        Addon:Print(message)
        Addon:NavigateToRoute("tools.trashfarm", nil, { replace = true })
    end, "danger")
    x, y = addWrappedButton(parent, "Heart Raid", x, y, 96, function()
        local _, message = Addon:RecordTrashFarmHeart("raid", playerInput:GetText(), countInput:GetText(), "manual")
        Addon:Print(message)
        Addon:NavigateToRoute("tools.trashfarm", nil, { replace = true })
    end, "expanded")
    y = y - 40

    y = addLine(parent, "Slash shortcuts: /coach trashfarm sr Player 32527 2, /coach trashfarm award Player 32527, /coach trashfarm heart auto, /coach trashfarm run.", y, "GameFontHighlightSmall", UI.Theme.textMuted)
    y = y - 8
    y = addCompactRoutedRows(parent, y, self.GetTrashFarmRows and self:GetTrashFarmRows(180) or {}, { rowHeight = 28, gap = 3 })
    frame.scrollChild:SetHeight(math.max(3000, math.abs(y) + 80))
end

function Addon:ShowPostRaidImprovementPackInFrame(options)
    options = options or {}
    local params = options.routeParams or {}
    local sessionId = params.sessionId
    local frame, parent, y = self:BeginMainTab("improvementpack", "Post-Raid Improvement Pack", 4400, self:MainRouteOptions("tools.improvementpack", options, sessionId and { sessionId = sessionId } or nil))
    local x = 0
    x, y = addWrappedButton(parent, "Build Pack", x, y, 104, function()
        local _, message = Addon:BuildPostRaidImprovementPack(sessionId)
        Addon:Print(message)
        Addon:NavigateToRoute("tools.improvementpack", sessionId and { sessionId = sessionId } or nil, { replace = true })
    end, "selected")
    x, y = addWrappedButton(parent, "Review Inbox", x, y, 112, function()
        Addon:NavigateToRoute("tools.reviewinbox", sessionId and { sessionId = sessionId } or nil)
    end, "danger")
    x, y = addWrappedButton(parent, "Sessions", x, y, 82, function()
        Addon:NavigateToRoute("memory.sessions")
    end, "expanded")
    x, y = addWrappedButton(parent, "Post-Raid", x, y, 92, function()
        Addon:NavigateToRoute("tools.postraid", sessionId and { sessionId = sessionId } or nil)
    end, "selected")
    y = y - 42
    y = addRoutedRows(parent, y, self.GetPostRaidImprovementPackRows and self:GetPostRaidImprovementPackRows(sessionId, 180) or {})
    frame.scrollChild:SetHeight(math.max(4400, math.abs(y) + 80))
end

function Addon:ShowAssignmentConflictDetectorInFrame(encounter, options)
    options = options or {}
    local params = options.routeParams or {}
    encounter = resolveEncounter(self, encounter or params.encounterId)
    local raidId = params.raidId or (encounter and encounter.raidId) or routeRaidId(self, params)
    local routeParams = encounter and { encounterId = encounter.id, raidId = raidId } or (raidId and { raidId = raidId } or nil)
    local frame, parent, y = self:BeginMainTab("assignmentconflicts", "Assignment Conflict Detector", 4600, self:MainRouteOptions("tools.assignmentconflicts", options, routeParams))
    y = addRaidSwitchButtons(parent, y, "tools.assignmentconflicts", raidId)
    local x = 0
    x, y = addWrappedButton(parent, encounter and "Run Boss" or "Run Raid", x, y, 104, function()
        local _, message = Addon:RunAssignmentConflictDetector(raidId, encounter)
        Addon:Print(message)
        Addon:NavigateToRoute("tools.assignmentconflicts", routeParams, { replace = true })
    end, "danger")
    x, y = addWrappedButton(parent, "Owners", x, y, 76, function()
        Addon:NavigateToRoute("tools.ownershipmatrix", encounter and { encounterId = encounter.id } or nil)
    end, encounter and "selected" or "muted")
    x, y = addWrappedButton(parent, "Acks", x, y, 62, function()
        Addon:NavigateToRoute("tools.assignmentack", encounter and { encounterId = encounter.id } or nil)
    end, encounter and "expanded" or "muted")
    x, y = addWrappedButton(parent, "Whiteboard", x, y, 104, function()
        Addon:NavigateToRoute("tools.whiteboard", encounter and { encounterId = encounter.id } or nil)
    end, encounter and "selected" or "muted")
    y = y - 42
    y = addRoutedRows(parent, y, self.GetAssignmentConflictRows and self:GetAssignmentConflictRows(raidId, encounter, 200) or {})
    frame.scrollChild:SetHeight(math.max(4600, math.abs(y) + 80))
end

function Addon:ShowIdealPullRealityComparatorInFrame(encounter, options)
    options = options or {}
    local params = options.routeParams or {}
    encounter = resolveEncounter(self, encounter or params.encounterId)
    local routeParams = encounter and { encounterId = encounter.id } or nil
    local frame, parent, y = self:BeginMainTab("pullreality", "Ideal vs Real Pull", 4200, self:MainRouteOptions("tools.pullreality", options, routeParams))
    local x = 0
    x, y = addWrappedButton(parent, "Build", x, y, 72, function()
        local _, message = Addon:BuildIdealPullRealityComparison(encounter)
        Addon:Print(message)
        Addon:NavigateToRoute("tools.pullreality", routeParams, { replace = true })
    end, encounter and "selected" or "muted")
    x, y = addWrappedButton(parent, "Best Kill", x, y, 92, function()
        Addon:NavigateToRoute("tools.bestkill", routeParams)
    end, encounter and "expanded" or "muted")
    x, y = addWrappedButton(parent, "Pull Replay", x, y, 104, function()
        Addon:NavigateToRoute("tools.pullreplay", routeParams)
    end, encounter and "danger" or "muted")
    x, y = addWrappedButton(parent, "Guide", x, y, 70, function()
        Addon:NavigateToRoute(encounter and "boss.guide" or "raids.home", encounter and { encounterId = encounter.id, section = "mechanics" } or nil)
    end, encounter and "selected" or "muted")
    y = y - 42
    y = addRoutedRows(parent, y, self.GetIdealPullRealityRows and self:GetIdealPullRealityRows(encounter, 180) or {})
    frame.scrollChild:SetHeight(math.max(4200, math.abs(y) + 80))
end

function Addon:ShowBestKillReplayInFrame(encounter, options)
    options = options or {}
    local params = options.routeParams or {}
    encounter = resolveEncounter(self, encounter or params.encounterId)
    local routeParams = encounter and { encounterId = encounter.id } or nil
    local frame, parent, y = self:BeginMainTab("bestkill", "Best Kill Replay", 3600, self:MainRouteOptions("tools.bestkill", options, routeParams))
    local x = 0
    x, y = addWrappedButton(parent, "Build", x, y, 72, function()
        local _, message = Addon:BuildBestKillReplay(encounter)
        Addon:Print(message)
        Addon:NavigateToRoute("tools.bestkill", routeParams, { replace = true })
    end, encounter and "selected" or "muted")
    x, y = addWrappedButton(parent, "Ideal vs Real", x, y, 118, function()
        Addon:NavigateToRoute("tools.pullreality", routeParams)
    end, encounter and "danger" or "muted")
    x, y = addWrappedButton(parent, "Autopsy", x, y, 82, function()
        Addon:NavigateToRoute("tools.pullautopsy", routeParams)
    end, encounter and "expanded" or "muted")
    y = y - 42
    y = addRoutedRows(parent, y, self.GetBestKillReplayRows and self:GetBestKillReplayRows(encounter, 140) or {})
    frame.scrollChild:SetHeight(math.max(3600, math.abs(y) + 80))
end

function Addon:ShowConsumableBuffTruthInFrame(encounter, options)
    options = options or {}
    local params = options.routeParams or {}
    encounter = resolveEncounter(self, encounter or params.encounterId)
    local routeParams = encounter and { encounterId = encounter.id } or nil
    local frame, parent, y = self:BeginMainTab("bufftruth", "Consumable And Buff Truth", 3600, self:MainRouteOptions("tools.bufftruth", options, routeParams))
    local x = 0
    x, y = addWrappedButton(parent, "Scan Buffs", x, y, 102, function()
        local _, message = Addon:RecordBuffComplianceSnapshot("manual truth scan", encounter)
        Addon:Print(message)
        Addon:NavigateToRoute("tools.bufftruth", routeParams, { replace = true })
    end, "selected")
    x, y = addWrappedButton(parent, "Pre-Pull", x, y, 92, function()
        Addon:NavigateToRoute("tools.prepull", routeParams)
    end, encounter and "expanded" or "muted")
    x, y = addWrappedButton(parent, "Readiness", x, y, 94, function()
        Addon:NavigateToRoute("tools.readiness", routeParams)
    end, encounter and "danger" or "muted")
    y = y - 42
    y = addRoutedRows(parent, y, self.GetConsumableBuffTruthRows and self:GetConsumableBuffTruthRows(encounter, 150) or {})
    frame.scrollChild:SetHeight(math.max(3600, math.abs(y) + 80))
end

function Addon:ShowMechanicFailureOwnershipInFrame(encounter, options)
    options = options or {}
    local params = options.routeParams or {}
    encounter = resolveEncounter(self, encounter or params.encounterId)
    local routeParams = encounter and { encounterId = encounter.id } or nil
    local frame, parent, y = self:BeginMainTab("failureowners", "Mechanic Failure Ownership", 3800, self:MainRouteOptions("tools.failureowners", options, routeParams))
    local x = 0
    x, y = addWrappedButton(parent, "Refresh", x, y, 82, function()
        local _, message = Addon:RefreshMechanicFailureOwnership(encounter)
        Addon:Print(message)
        Addon:NavigateToRoute("tools.failureowners", routeParams, { replace = true })
    end, encounter and "danger" or "muted")
    x, y = addWrappedButton(parent, "Owners", x, y, 76, function()
        Addon:NavigateToRoute("tools.ownershipmatrix", routeParams)
    end, encounter and "selected" or "muted")
    x, y = addWrappedButton(parent, "Pull Replay", x, y, 104, function()
        Addon:NavigateToRoute("tools.pullreplay", routeParams)
    end, encounter and "expanded" or "muted")
    y = y - 42
    y = addRoutedRows(parent, y, self.GetMechanicFailureOwnershipRows and self:GetMechanicFailureOwnershipRows(encounter, 160) or {})
    frame.scrollChild:SetHeight(math.max(3800, math.abs(y) + 80))
end

function Addon:ShowPullReadinessAutoGateInFrame(encounter, options)
    options = options or {}
    local params = options.routeParams or {}
    encounter = resolveEncounter(self, encounter or params.encounterId)
    local raidId = params.raidId or (encounter and encounter.raidId) or routeRaidId(self, params)
    local routeParams = encounter and { encounterId = encounter.id, raidId = raidId } or (raidId and { raidId = raidId } or nil)
    local frame, parent, y = self:BeginMainTab("pullgate", "Pull Readiness Auto-Gate", 4200, self:MainRouteOptions("tools.pullgate", options, routeParams))
    local x = 0
    x, y = addWrappedButton(parent, "Evaluate", x, y, 92, function()
        local _, message = Addon:EvaluatePullReadinessAutoGate(encounter, raidId)
        Addon:Print(message)
        Addon:NavigateToRoute("tools.pullgate", routeParams, { replace = true })
    end, encounter and "danger" or "muted")
    x, y = addWrappedButton(parent, "Broadcast", x, y, 96, function()
        Addon:NavigateToRoute("tools.pullbroadcast", routeParams)
    end, "selected")
    x, y = addWrappedButton(parent, "Fix First", x, y, 88, function()
        Addon:NavigateToRoute("tools.fixfirst", routeParams)
    end, "danger")
    x, y = addWrappedButton(parent, "Autopilot", x, y, 92, function()
        Addon:NavigateToRoute("tools.autopilotv2", raidId and { raidId = raidId } or nil)
    end, "expanded")
    y = y - 42
    y = addRoutedRows(parent, y, self.GetPullReadinessAutoGateRows and self:GetPullReadinessAutoGateRows(encounter, raidId, 180) or {})
    frame.scrollChild:SetHeight(math.max(4200, math.abs(y) + 80))
end

function Addon:ShowRaidLeadTimelineOverlayInFrame(encounter, options)
    options = options or {}
    local params = options.routeParams or {}
    encounter = resolveEncounter(self, encounter or params.encounterId)
    local routeParams = encounter and { encounterId = encounter.id } or nil
    local frame, parent, y = self:BeginMainTab("leadtimeline", "Raid Lead Timeline Overlay", 3200, self:MainRouteOptions("tools.leadtimeline", options, routeParams))
    local x = 0
    x, y = addWrappedButton(parent, "Show", x, y, 68, function()
        Addon:SetSetting("showRaidLeadTimelineOverlay", true)
        if Addon.CreateRaidLeadTimelineOverlay then Addon:CreateRaidLeadTimelineOverlay() end
        if Addon.RefreshRaidLeadTimelineOverlay then Addon:RefreshRaidLeadTimelineOverlay(encounter) end
        Addon:NavigateToRoute("tools.leadtimeline", routeParams, { replace = true })
    end, "selected")
    x, y = addWrappedButton(parent, "Hide", x, y, 64, function()
        Addon:SetSetting("showRaidLeadTimelineOverlay", false)
        if Addon.RaidLeadTimelineOverlay then Addon.RaidLeadTimelineOverlay:Hide() end
        Addon:NavigateToRoute("tools.leadtimeline", routeParams, { replace = true })
    end, "muted")
    x, y = addWrappedButton(parent, "Refresh", x, y, 84, function()
        if Addon.RefreshRaidLeadTimelineOverlay then Addon:RefreshRaidLeadTimelineOverlay(encounter) end
        Addon:NavigateToRoute("tools.leadtimeline", routeParams, { replace = true })
    end, "expanded")
    x, y = addWrappedButton(parent, "Next 30", x, y, 82, function()
        Addon:NavigateToRoute("tools.nextthirty", routeParams)
    end, encounter and "selected" or "muted")
    y = y - 42
    y = addRoutedRows(parent, y, self.GetRaidLeadTimelineOverlayRows and self:GetRaidLeadTimelineOverlayRows(encounter, 120) or {})
    frame.scrollChild:SetHeight(math.max(3200, math.abs(y) + 80))
end

function Addon:ShowHealerManaMonitorInFrame(options)
    options = options or {}
    local frame, parent, y = self:BeginMainTab("healermana", "Healer Mana Monitor", 2600, self:MainRouteOptions("tools.healermana", options))
    local x = 0
    x, y = addWrappedButton(parent, "Show Panel", x, y, 104, function()
        if Addon.ShowHealerManaPanel then
            Addon:ShowHealerManaPanel(true)
        else
            Addon:SetSetting("showHealerManaPanel", true)
            if Addon.CreateHealerManaPanel then Addon:CreateHealerManaPanel() end
            if Addon.RefreshHealerManaPanel then Addon:RefreshHealerManaPanel() end
        end
        Addon:NavigateToRoute("tools.healermana", nil, { replace = true })
    end, "selected")
    x, y = addWrappedButton(parent, "Hide Panel", x, y, 100, function()
        if Addon.HideHealerManaPanel then
            Addon:HideHealerManaPanel()
        else
            Addon:SetSetting("showHealerManaPanel", false)
            if Addon.HealerManaPanel then Addon.HealerManaPanel:Hide() end
        end
        Addon:NavigateToRoute("tools.healermana", nil, { replace = true })
    end, "muted")
    x, y = addWrappedButton(parent, "Refresh", x, y, 82, function()
        if Addon.ScanHealerMonitorRoster then Addon:ScanHealerMonitorRoster(true) end
        if Addon.RefreshHealerManaPanel then Addon:RefreshHealerManaPanel() end
        Addon:NavigateToRoute("tools.healermana", nil, { replace = true })
    end, "expanded")
    x, y = addWrappedButton(parent, Addon:GetSetting("healerManaAlerts") == false and "Alerts On" or "Alerts Off", x, y, 94, function()
        Addon:SetSetting("healerManaAlerts", Addon:GetSetting("healerManaAlerts") == false)
        Addon:NavigateToRoute("tools.healermana", nil, { replace = true })
    end, Addon:GetSetting("healerManaAlerts") == false and "muted" or "danger")
    x, y = addWrappedButton(parent, Addon:GetSetting("healerManaRaidWarnings") and "Raid Warn Off" or "Raid Warn On", x, y, 118, function()
        Addon:SetSetting("healerManaRaidWarnings", not Addon:GetSetting("healerManaRaidWarnings"))
        Addon:NavigateToRoute("tools.healermana", nil, { replace = true })
    end, Addon:GetSetting("healerManaRaidWarnings") and "danger" or "muted")
    y = y - 42

    local summary = self.UpdateHealerMonitorMana and self:UpdateHealerMonitorMana(true) or nil
    if summary and summary.averagePercent then
        y = addLine(parent, "Average healer mana: " .. tostring(summary.averagePercent) .. "% / " .. tostring(summary.status or "Stable") .. " / pots ready " .. tostring(summary.potionReady or 0) .. "/" .. tostring(summary.potionKnown or 0), y, "GameFontNormal", UI.Theme.gold)
    else
        y = addLine(parent, "Waiting for healer mana. Role-assigned healers appear immediately; other healers appear after observed healing or manual add.", y, "GameFontHighlightSmall", UI.Theme.textMuted)
    end
    y = addLine(parent, "Manual commands: /coach healers add Player, /coach healers remove Player, /coach healers clear Player, /coach healers reset.", y, "GameFontHighlightSmall", UI.Theme.textMuted)
    y = y - 10
    y = addRoutedRows(parent, y, self.GetHealerMonitorRows and self:GetHealerMonitorRows(120) or {})
    frame.scrollChild:SetHeight(math.max(2600, math.abs(y) + 80))
end

function Addon:ShowLootUpgradePreviewInFrame(options)
    options = options or {}
    local params = options.routeParams or {}
    local itemValue = params.itemValue or params.itemLink or params.itemId or ""
    local width = contentWidth(self.mainContent or UIParent)
    local frame, parent, y = self:BeginMainTab("lootupgradepreview", "Loot Upgrade Preview", 4400, self:MainRouteOptions("tools.lootupgradepreview", options, itemValue ~= "" and { itemValue = itemValue, itemId = params.itemId, playerName = params.playerName } or nil))
    width = contentWidth(parent)
    local col = math.floor((width - 12) / 2)
    local itemInput = addInlineInput(parent, "Item Link Or ID", 0, y, col, itemValue)
    local playerInput = addInlineInput(parent, "Player", col + 12, y, col, params.playerName or "")
    y = y - 58
    local x = 0
    x, y = addWrappedButton(parent, "Build", x, y, 72, function()
        local _, message = Addon:BuildLootUpgradePreview(itemInput:GetText(), playerInput:GetText())
        Addon:Print(message)
        Addon:NavigateToRoute("tools.lootupgradepreview", { itemValue = itemInput:GetText(), playerName = playerInput:GetText() }, { replace = true })
    end, "selected")
    x, y = addWrappedButton(parent, "Loot Decision", x, y, 118, function()
        Addon:NavigateToRoute("tools.lootdecision", { itemValue = itemInput:GetText(), itemId = params.itemId })
    end, "expanded")
    x, y = addWrappedButton(parent, "Who Needs", x, y, 96, function()
        Addon:NavigateToRoute("tools.whoneeds", { itemValue = itemInput:GetText(), itemId = params.itemId })
    end, "danger")
    x, y = addWrappedButton(parent, "Gear Audit", x, y, 96, function()
        Addon:NavigateToRoute("tools.gearaudit", playerInput:GetText() ~= "" and { playerName = playerInput:GetText() } or nil)
    end, "selected")
    y = y - 42
    y = addRoutedRows(parent, y, self.GetLootUpgradePreviewRows and self:GetLootUpgradePreviewRows(itemValue ~= "" and itemValue or nil, params.playerName, 180) or {})
    frame.scrollChild:SetHeight(math.max(4400, math.abs(y) + 80))
end

function Addon:ShowBossDataSourceAuditInFrame(encounter, options)
    options = options or {}
    local params = options.routeParams or {}
    encounter = resolveEncounter(self, encounter or params.encounterId)
    local raidId = params.raidId or (encounter and encounter.raidId) or routeRaidId(self, params)
    local routeParams = encounter and { encounterId = encounter.id, raidId = raidId } or (raidId and { raidId = raidId } or nil)
    local frame, parent, y = self:BeginMainTab("sourceaudit", "Boss Data Source Audit", 4800, self:MainRouteOptions("tools.sourceaudit", options, routeParams))
    y = addRaidSwitchButtons(parent, y, "tools.sourceaudit", raidId)
    local x = 0
    x, y = addWrappedButton(parent, encounter and "Audit Boss" or "Audit Raid", x, y, 106, function()
        local _, message = Addon:BuildBossDataSourceAudit(raidId, encounter)
        Addon:Print(message)
        Addon:NavigateToRoute("tools.sourceaudit", routeParams, { replace = true })
    end, "danger")
    x, y = addWrappedButton(parent, "Capture", x, y, 82, function()
        Addon:NavigateToRoute("tools.capturegoals", routeParams)
    end, "selected")
    x, y = addWrappedButton(parent, "Auto-Fix", x, y, 86, function()
        Addon:NavigateToRoute("tools.autofix", routeParams)
    end, "expanded")
    x, y = addWrappedButton(parent, "Data Editor", x, y, 104, function()
        Addon:NavigateToRoute("tools.dataeditor", encounter and { encounterId = encounter.id } or nil)
    end, encounter and "selected" or "muted")
    y = y - 42
    y = addRoutedRows(parent, y, self.GetBossDataSourceAuditRows and self:GetBossDataSourceAuditRows(raidId, encounter, 220) or {})
    frame.scrollChild:SetHeight(math.max(4800, math.abs(y) + 80))
end

function Addon:ShowRaidNightAutopilotV2InFrame(options)
    options = options or {}
    local params = options.routeParams or {}
    local encounter = resolveEncounter(self, params.encounterId)
    local raidId = params.raidId or (encounter and encounter.raidId) or routeRaidId(self, params)
    local routeParams = encounter and { encounterId = encounter.id, raidId = raidId } or (raidId and { raidId = raidId } or nil)
    local frame, parent, y = self:BeginMainTab("autopilotv2", "Raid Night Autopilot v2", 4600, self:MainRouteOptions("tools.autopilotv2", options, routeParams))
    y = addRaidSwitchButtons(parent, y, "tools.autopilotv2", raidId)
    local x = 0
    for _, data in ipairs({
        { "Start", "start", 70, "selected" },
        { "Prev", "prev", 62, "expanded" },
        { "Next", "next", 62, "selected" },
        { "Run Step", "run", 86, "danger" },
        { "Reset", "reset", 68, "muted" },
    }) do
        x, y = addWrappedButton(parent, data[1], x, y, data[3], function()
            local _, message = Addon:SetRaidNightAutopilotV2Action(data[2], raidId, encounter)
            Addon:Print(message)
            Addon:NavigateToRoute("tools.autopilotv2", routeParams, { replace = true })
        end, data[4])
    end
    y = y - 42
    y = addRoutedRows(parent, y, self.GetRaidNightAutopilotV2Rows and self:GetRaidNightAutopilotV2Rows(raidId, encounter, 180) or {})
    frame.scrollChild:SetHeight(math.max(4600, math.abs(y) + 80))
end

function Addon:ShowBossModTimerIntelligenceInFrame(encounter, options)
    encounter = resolveEncounter(self, encounter)
    if encounter then
        self.selectedEncounterId = encounter.id
        self.selectedRaidId = encounter.raidId
    end

    local frame, parent, y = self:BeginMainTab("timers", "Timer Intelligence", 1400, self:MainRouteOptions("tools.timers", options, encounter and { encounterId = encounter.id } or nil))
    local x = 0
    x, y = addWrappedButton(parent, "Register Hooks", x, y, 120, function()
        Addon:RegisterBossModCallbacks()
        Addon:NavigateToRoute("tools.timers", encounter and { encounterId = encounter.id } or nil, { replace = true })
    end, "expanded")
    x, y = addWrappedButton(parent, "Boss Guide", x, y, 106, function()
        if encounter then
            Addon:NavigateToRoute("boss.guide", { encounterId = encounter.id, section = "mechanics" })
        else
            Addon:NavigateToRoute("raids.home")
        end
    end, encounter and "selected" or "muted")
    x, y = addWrappedButton(parent, "Pull Plan", x, y, 96, function()
        Addon:NavigateToRoute("tools.pullplan", encounter and { encounterId = encounter.id } or nil)
    end, encounter and "expanded" or "muted")
    y = y - 42

    local rows = self.GetBossModTimerIntelligenceRows and self:GetBossModTimerIntelligenceRows(encounter, 50) or {}
    for _, row in ipairs(rows) do
        y = addCardRow(parent, row, y, (row.routeId or row.actionId) and applyRouteOrAction or nil, 64)
    end
    frame.scrollChild:SetHeight(math.max(1400, math.abs(y) + 80))
end

function Addon:ShowGuideValidationModeInFrame(encounter, options)
    encounter = resolveEncounter(self, encounter)
    if encounter then
        self.selectedEncounterId = encounter.id
        self.selectedRaidId = encounter.raidId
    end

    local frame, parent, y = self:BeginMainTab("validationmode", "Guide Validation Mode", 1900, self:MainRouteOptions("tools.validationmode", options, encounter and { encounterId = encounter.id } or nil))
    local width = contentWidth(parent)
    local x = 0
    x, y = addWrappedButton(parent, "Validation Panel", x, y, 124, function()
        Addon:NavigateToRoute("tools.validation", encounter and { encounterId = encounter.id } or nil)
    end, "expanded")
    x, y = addWrappedButton(parent, "Data Quality", x, y, 104, function()
        Addon:NavigateToRoute("tools.quality")
    end, "selected")
    x, y = addWrappedButton(parent, "Boss Guide", x, y, 106, function()
        if encounter then
            Addon:NavigateToRoute("boss.guide", { encounterId = encounter.id, section = "mechanics" })
        else
            Addon:NavigateToRoute("raids.home")
        end
    end, encounter and "expanded" or "muted")
    y = y - 42

    if not encounter then
        y = addLine(parent, "Select a boss first to validate mechanic rows.", y, "GameFontHighlight", UI.Theme.textMuted)
        frame.scrollChild:SetHeight(math.max(900, math.abs(y) + 80))
        return
    end

    local rows = self.GetBossValidationRows and self:GetBossValidationRows(encounter) or {}
    for _, row in ipairs(rows) do
        local card = UI.Track(parent, UI.CreateCard(nil, parent, width, 84, nil, row.state))
        card:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
        local title = UI.CreateText(card, tostring(row.label), "GameFontNormal", math.min(280, width - 280), "LEFT")
        title:SetPoint("TOPLEFT", card, "TOPLEFT", 14, -10)
        title:SetTextColor(UI.Theme.gold.r, UI.Theme.gold.g, UI.Theme.gold.b, 1)
        local status = row.validation and row.validation.status or "not validated"
        local detail = UI.CreateText(card, tostring(status) .. " / " .. tostring(row.detail), "GameFontHighlightSmall", width - 30, "LEFT")
        detail:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -6)
        detail:SetTextColor(UI.Theme.textMuted.r, UI.Theme.textMuted.g, UI.Theme.textMuted.b, 1)

        local bx = width - 318
        for _, buttonData in ipairs({
            { "Good", "combat_log_tested", "expanded", 72 },
            { "Needs Work", "needs_review", "selected", 96 },
            { "Mismatch", "mismatch", "danger", 84 },
        }) do
            local button = UI.Track(card, UI.CreateButton(nil, card, buttonData[1], buttonData[4], 22))
            button:SetPoint("TOPLEFT", card, "TOPLEFT", bx, -10)
            UI.SetButtonAccent(button, buttonData[3])
            button:SetScript("OnClick", function()
                Addon:SetContentValidation(encounter.id, row.abilityId or "encounter", buttonData[2], "Saved from guide validation mode.")
                Addon:NavigateToRoute("tools.validationmode", { encounterId = encounter.id }, { replace = true })
            end)
            bx = bx + buttonData[4] + 6
        end
        y = y - 94
    end
    frame.scrollChild:SetHeight(math.max(1900, math.abs(y) + 80))
end

function Addon:ShowSavedDataBackupInFrame(options)
    local frame, parent, y = self:BeginMainTab("backup", "Saved Data Backup", 2200, self:MainRouteOptions("tools.backup", options))
    local width = contentWidth(parent)
    local x = 0
    x, y = addWrappedButton(parent, "Save Snapshot", x, y, 120, function()
        local backup = Addon:SaveRaidMemoryBackupSnapshot()
        Addon:Print("Backup snapshot saved: " .. tostring(backup and backup.size or 0) .. " characters.")
        Addon:NavigateToRoute("tools.backup", nil, { replace = true })
    end, "expanded")
    x, y = addWrappedButton(parent, "Print Backup", x, y, 112, function()
        for _, line in ipairs(Addon:GetRaidMemoryBackupLines(360)) do
            Addon:Print(line)
        end
    end, "selected")
    x, y = addWrappedButton(parent, "Reports", x, y, 86, function()
        Addon:NavigateToRoute("memory.export")
    end, "muted")
    y = y - 42

    y = addLine(parent, "Portable backup covers tags, wishlist/BiS wants, and validation notes. Full raid sessions remain in SavedVariables.", y, "GameFontHighlightSmall", UI.Theme.textMuted)
    y = y - 8

    y = addLine(parent, "Import Backup", y, "GameFontNormal", UI.Theme.gold)
    local importBox = UI.Track(parent, CreateFrame("EditBox", nil, parent, "InputBoxTemplate"))
    importBox:SetSize(math.min(560, width - 120), 24)
    importBox:SetAutoFocus(false)
    importBox:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
    local import = UI.Track(parent, UI.CreateButton(nil, parent, "Import", 84, 24))
    import:SetPoint("LEFT", importBox, "RIGHT", 10, 0)
    UI.SetButtonAccent(import, "selected")
    import:SetScript("OnClick", function()
        local ok, message = Addon:ImportRaidMemoryBackup(importBox:GetText())
        Addon:Print(message)
        if ok then
            Addon:NavigateToRoute("tools.backup", nil, { replace = true })
        end
    end)
    y = y - 44

    y = addLine(parent, "Current Export Chunks", y, "GameFontNormal", UI.Theme.gold)
    for _, line in ipairs(self:GetRaidMemoryBackupLines(320)) do
        y = addLine(parent, line, y, "GameFontHighlightSmall", UI.Theme.text, width)
    end
    y = y - 8

    y = addLine(parent, "Saved Snapshots", y, "GameFontNormal", UI.Theme.gold)
    local backups = self.GetRaidMemoryBackupRows and self:GetRaidMemoryBackupRows(8) or {}
    if #backups == 0 then
        y = addLine(parent, "No snapshots saved yet.", y, "GameFontHighlightSmall", UI.Theme.textMuted)
    else
        for _, backup in ipairs(backups) do
            y = addCardRow(parent, {
                label = formatDate(backup.createdAt),
                detail = tostring(backup.size or 0) .. " characters. Use Print Backup for the current export string.",
                state = "muted",
            }, y, nil, 58)
        end
    end
    frame.scrollChild:SetHeight(math.max(2200, math.abs(y) + 80))
end

function Addon:ShowTestSandboxInFrame(options)
    local frame, parent, y = self:BeginMainTab("sandbox", "Test Data Sandbox", 1000, self:MainRouteOptions("tools.sandbox", options))
    local x = 0
    x, y = addWrappedButton(parent, "Seed Sandbox", x, y, 116, function()
        local ok, message = Addon:SeedRaidMemorySandbox()
        Addon:Print(message)
        if ok then
            Addon:NavigateToRoute("tools.sandbox", nil, { replace = true })
        end
    end, "expanded")
    x, y = addWrappedButton(parent, "Clear Sandbox", x, y, 120, function()
        local ok, message = Addon:ClearRaidMemorySandbox()
        Addon:Print(message)
        if ok then
            Addon:NavigateToRoute("tools.sandbox", nil, { replace = true })
        end
    end, "danger")
    x, y = addWrappedButton(parent, "Recorded Raids", x, y, 120, function()
        Addon:NavigateToRoute("memory.sessions")
    end, "selected")
    x, y = addWrappedButton(parent, "Attendance", x, y, 104, function()
        Addon:NavigateToRoute("memory.attendance")
    end, "selected")
    x, y = addWrappedButton(parent, "Players", x, y, 80, function()
        Addon:NavigateToRoute("memory.players")
    end, "muted")
    y = y - 42

    for _, line in ipairs(self:GetRaidMemorySandboxLines()) do
        y = addLine(parent, line, y, "GameFontHighlightSmall", UI.Theme.text)
    end
    frame.scrollChild:SetHeight(math.max(1000, math.abs(y) + 80))
end

function Addon:ShowRaidLockoutPlannerInFrame(options)
    options = options or {}
    local params = options.routeParams or {}
    local raidId = routeRaidId(self, params)
    local frame, parent, y = self:BeginMainTab("lockoutplanner", "Raid Lockout Planner", 2600, self:MainRouteOptions("tools.lockoutplanner", options, raidId and { raidId = raidId } or nil))
    y = addRaidSwitchButtons(parent, y, "tools.lockoutplanner", raidId)
    local x = 0
    x, y = addWrappedButton(parent, "Scan Roster", x, y, 112, function()
        local roster = Addon.RecordRaidMemoryRoster and Addon:RecordRaidMemoryRoster("lockout planner") or {}
        Addon:Print("Roster scan captured " .. tostring(#(roster or {})) .. " player(s).")
        Addon:NavigateToRoute("tools.lockoutplanner", raidId and { raidId = raidId } or nil, { replace = true })
    end, "selected")
    x, y = addWrappedButton(parent, "Attendance", x, y, 104, function()
        Addon:NavigateToRoute("memory.attendance")
    end, "expanded")
    x, y = addWrappedButton(parent, "First-Time", x, y, 104, function()
        Addon:NavigateToRoute("tools.firsttimeraiders", raidId and { raidId = raidId } or nil)
    end, "danger")
    x, y = addWrappedButton(parent, "Raid Health", x, y, 102, function()
        Addon:NavigateToRoute("tools.raidhealth", raidId and { raidId = raidId } or nil)
    end, "selected")
    y = y - 42
    y = addRoutedRows(parent, y, self.GetRaidLockoutPlannerRows and self:GetRaidLockoutPlannerRows(raidId, 140) or {})
    frame.scrollChild:SetHeight(math.max(2600, math.abs(y) + 80))
end

function Addon:ShowFirstTimeRaiderAssistantInFrame(options)
    options = options or {}
    local params = options.routeParams or {}
    local raidId = routeRaidId(self, params)
    local frame, parent, y = self:BeginMainTab("firsttimeraiders", "First-Time Raider Assistant", 2400, self:MainRouteOptions("tools.firsttimeraiders", options, raidId and { raidId = raidId } or nil))
    y = addRaidSwitchButtons(parent, y, "tools.firsttimeraiders", raidId)
    local x = 0
    x, y = addWrappedButton(parent, "Scan Roster", x, y, 112, function()
        local roster = Addon.RecordRaidMemoryRoster and Addon:RecordRaidMemoryRoster("first-time raider assistant") or {}
        Addon:Print("Roster scan captured " .. tostring(#(roster or {})) .. " player(s).")
        Addon:NavigateToRoute("tools.firsttimeraiders", raidId and { raidId = raidId } or nil, { replace = true })
    end, "selected")
    x, y = addWrappedButton(parent, "Role Sheet", x, y, 96, function()
        Addon:NavigateToRoute("tools.rolecheatsheetv2")
    end, "expanded")
    x, y = addWrappedButton(parent, "Next 30", x, y, 82, function()
        Addon:NavigateToRoute("tools.nextthirty")
    end, "selected")
    x, y = addWrappedButton(parent, "Loot Flow", x, y, 92, function()
        Addon:NavigateToRoute("tools.lootcouncilv2")
    end, "selected")
    y = y - 42
    y = addRoutedRows(parent, y, self.GetFirstTimeRaiderAssistantRows and self:GetFirstTimeRaiderAssistantRows(raidId, 120) or {})
    frame.scrollChild:SetHeight(math.max(2400, math.abs(y) + 80))
end

function Addon:ShowPerfectUXSuiteInFrame(options)
    options = options or {}
    local params = options.routeParams or {}
    local encounter = resolveEncounter(self, params.encounterId)
    local raidId = params.raidId or (encounter and encounter.raidId) or routeRaidId(self, params)
    local routeParams = encounter and { encounterId = encounter.id, raidId = raidId } or (raidId and { raidId = raidId } or nil)
    local frame, parent, y = self:BeginMainTab("perfectux", "Perfect UX Suite", 3000, self:MainRouteOptions("tools.perfectux", options, routeParams))
    y = addRaidSwitchButtons(parent, y, "tools.perfectux", raidId)
    local x = 0
    x, y = addWrappedButton(parent, "Lockouts", x, y, 90, function()
        Addon:NavigateToRoute("tools.lockoutplanner", raidId and { raidId = raidId } or nil)
    end, "selected")
    x, y = addWrappedButton(parent, "First-Time", x, y, 104, function()
        Addon:NavigateToRoute("tools.firsttimeraiders", raidId and { raidId = raidId } or nil)
    end, "danger")
    x, y = addWrappedButton(parent, "Compact", x, y, 84, function()
        Addon:NavigateToRoute("tools.compactmode")
    end, "selected")
    x, y = addWrappedButton(parent, "Pull Gate", x, y, 92, function()
        Addon:NavigateToRoute("tools.pullgate", routeParams)
    end, "danger")
    y = y - 42
    y = addRoutedRows(parent, y, self.GetPerfectUXSuiteRows and self:GetPerfectUXSuiteRows(raidId, encounter, 80) or {})
    frame.scrollChild:SetHeight(math.max(3000, math.abs(y) + 80))
end

function Addon:ShowModelCalibrationInFrame(encounter, options)
    encounter = resolveEncounter(self, encounter)
    if encounter then
        self.selectedEncounterId = encounter.id
        self.selectedRaidId = encounter.raidId
    end

    local frame, parent, y = self:BeginMainTab("modelcal", "Model Calibration", 820, self:MainRouteOptions("tools.modelcal", options, encounter and { encounterId = encounter.id } or nil))
    local x = 0
    local controls = {
        { "Zoom -", "zoom", -0.15 },
        { "Zoom +", "zoom", 0.15 },
        { "Rot -", "rotate", -0.12 },
        { "Rot +", "rotate", 0.12 },
        { "Up", "z", 0.04 },
        { "Down", "z", -0.04 },
        { "Left", "x", -0.04 },
        { "Right", "x", 0.04 },
        { "Reset", "reset", 0 },
    }
    for _, control in ipairs(controls) do
        local label = control[1]
        local field = control[2]
        local delta = control[3]
        x, y = addWrappedButton(parent, label, x, y, 76, function()
            local ok, message = Addon:AdjustCurrentModelTuning(field, delta, encounter)
            Addon:Print(message)
            if ok then
                Addon:NavigateToRoute("tools.modelcal", encounter and { encounterId = encounter.id } or nil, { replace = true })
            end
        end, field == "reset" and "danger" or "expanded")
    end

    y = y - 42
    y = addLines(parent, self:GetModelCalibrationLines(encounter), y)
    frame.scrollChild:SetHeight(math.max(820, math.abs(y) + 80))
end

function Addon:ShowReviewTools()
    return self:NavigateToRoute("tools.review")
end
