local ADDON_NAME, ns = ...
local Addon = TbcRaidCoach
local UI = Addon.UI

local function countPeers(peers)
    local total = 0
    local outdatedVersion = 0
    local noRole = 0
    for _, data in pairs(peers or {}) do
        total = total + 1
        if data.version and data.version ~= Addon.version then
            outdatedVersion = outdatedVersion + 1
        end
        if not data.role or data.role == "" or data.role == "auto" then
            noRole = noRole + 1
        end
    end
    return total, outdatedVersion, noRole
end

local function addCardLine(card, text, y, color, width)
    local line = UI.CreateText(card, text, "GameFontHighlightSmall", width or 286, "LEFT")
    line:SetPoint("TOPLEFT", card, "TOPLEFT", 14, y)
    if color then
        line:SetTextColor(color.r, color.g, color.b, color.a or 1)
    end
    return y - math.max(18, line:GetStringHeight() + 3)
end

local function addActionCard(parent, x, y, title, body, state, actionText, onClick, width)
    local cardWidth = width or 322
    local card = UI.Track(parent, UI.CreateCard(nil, parent, cardWidth, 92, title, state))
    card:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    addCardLine(card, body, -34, state == "danger" and UI.Theme.ember or UI.Theme.text, cardWidth - 36)
    if actionText and onClick then
        local button = UI.CreateButton(nil, card, actionText, 106, 22)
        button:SetPoint("BOTTOMRIGHT", card, "BOTTOMRIGHT", -12, 9)
        UI.SetButtonAccent(button, state)
        button:SetScript("OnClick", onClick)
    end
    return card
end

local function tableCount(values)
    local total = 0
    if type(values) ~= "table" then
        return total
    end
    for _ in pairs(values) do
        total = total + 1
    end
    return total
end

local function raidLeadTrim(text, limit)
    text = tostring(text or "")
    limit = limit or 72
    if text:len() <= limit then
        return text
    end
    return text:sub(1, math.max(1, limit - 3)) .. "..."
end

local function raidLeadStateColor(state)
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

local function raidLeadStateLabel(state)
    if state == "danger" then
        return "Blocker"
    elseif state == "selected" then
        return "Review"
    elseif state == "expanded" then
        return "Ready"
    elseif state == "muted" then
        return "Idle"
    end
    return "Info"
end

local function shouldHideGateRoute(routeId)
    if routeId ~= "tools.confidencegate" and routeId ~= "tools.pullgate" then
        return false
    end
    return Addon.GetSetting and Addon:GetSetting("showGateSurfaces") == false
end

local function refreshRaidLeadActionRows()
    local routeId = Addon.GetCurrentRouteId and Addon:GetCurrentRouteId() or "raidLead"
    local params = Addon.GetCurrentRouteParams and Addon:GetCurrentRouteParams() or nil
    if routeId then
        Addon:NavigateToRoute(routeId, params, { replace = true })
    end
end

local function addRaidLeadDismissButton(button, row)
    if not Addon.IsActionRowDismissible or not Addon:IsActionRowDismissible(row) then
        return 0
    end
    local offset = row and row.itemId and 50 or 80
    local dismiss = UI.Track(button, UI.CreateButton(nil, button, "x", 22, 18))
    dismiss:SetPoint("RIGHT", button, "RIGHT", -offset, 0)
    UI.SetButtonAccent(dismiss, "muted")
    dismiss:SetScript("OnClick", function()
        local ok, message = Addon:DismissActionRow(row)
        if Addon.Print and message then
            Addon:Print(message)
        end
        if ok then
            refreshRaidLeadActionRows()
        end
    end)
    UI.AddTooltip(dismiss, row.dismissVerb or (Addon.GetActionRowDismissVerb and Addon:GetActionRowDismissVerb(row)) or "Dismiss", "Hide this exact row until it changes. Live pull gates are snoozed instead of hidden forever.")
    return 28
end

local function gatesVisible()
    return not (Addon.GetSetting and Addon:GetSetting("showGateSurfaces") == false)
end

local function raidLeadParams(section, raidId, encounter)
    local params = { section = section or "command" }
    if raidId then
        params.raidId = raidId
    end
    if encounter and encounter.id then
        params.encounterId = encounter.id
    end
    return params
end

local function supportedRaid(addon, raidId)
    return raidId and addon.raids and addon.raids[raidId] or nil
end

local function resolveRaidLeadContext(addon, options)
    options = options or {}
    local params = options.routeParams or {}
    local requestedRaidId = supportedRaid(addon, params.raidId) and params.raidId or nil
    local currentRaidId = nil
    if addon.GetCurrentRaidId then
        local detectedRaidId = addon:GetCurrentRaidId()
        if supportedRaid(addon, detectedRaidId) then
            currentRaidId = detectedRaidId
        end
    end
    local scopeRaidId = requestedRaidId or currentRaidId
    local encounter = params.encounterId and addon.GetEncounter and addon:GetEncounter(params.encounterId) or nil
    if not encounter and addon.GetActiveEncounter then
        local active = addon:GetActiveEncounter()
        if active and (not scopeRaidId or active.raidId == scopeRaidId) then
            encounter = active
        end
    end
    if not encounter and addon.FindEncounterByUnit then
        local targeted = addon:FindEncounterByUnit("target")
        if targeted and (not scopeRaidId or targeted.raidId == scopeRaidId) then
            encounter = targeted
        end
    end
    if not encounter and addon.selectedEncounterId and addon.GetEncounter then
        local selected = addon:GetEncounter(addon.selectedEncounterId)
        if selected and (not scopeRaidId or selected.raidId == scopeRaidId) then
            encounter = selected
        end
    end

    local raidId = nil
    if encounter and encounter.raidId then
        raidId = encounter.raidId
    elseif requestedRaidId then
        raidId = requestedRaidId
    elseif currentRaidId then
        raidId = currentRaidId
    end
    if not supportedRaid(addon, raidId) and supportedRaid(addon, addon.selectedRaidId) then
        raidId = addon.selectedRaidId
    end

    local raid = supportedRaid(addon, raidId)
    if encounter then
        addon.selectedEncounterId = encounter.id
        addon.selectedRaidId = encounter.raidId
    elseif raidId then
        addon.selectedRaidId = raidId
    end

    local section = params.section or options.section or "command"
    if section ~= "command" and section ~= "prep" and section ~= "live" and section ~= "assignments" and section ~= "loot" and section ~= "review" then
        section = "command"
    end

    return {
        section = section,
        encounter = encounter,
        raidId = raidId,
        raid = raid,
    }
end

local function firstScoreValue(rows)
    local label = rows and rows[1] and rows[1].label
    local score = label and tostring(label):match("(%d+)%s*/%s*100")
    if score then
        return score .. "/100"
    end
    return "n/a"
end

local function bindRaidLeadRoute(frame, routeId, params, title, detail)
    if not frame or not routeId or shouldHideGateRoute(routeId) then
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

local function addRaidLeadMetric(parent, label, value, detail, x, y, width, state, routeId, params)
    local card = UI.Track(parent, UI.CreateCard(nil, parent, width, 74, nil, state))
    card:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    bindRaidLeadRoute(card, routeId, params, label, detail)

    local valueText = UI.CreateText(card, tostring(value or "0"), "GameFontNormalLarge", width - 30, "LEFT")
    valueText:SetPoint("TOPLEFT", card, "TOPLEFT", 12, -9)
    valueText:SetTextColor(UI.Theme.gold.r, UI.Theme.gold.g, UI.Theme.gold.b, 1)

    local labelText = UI.CreateText(card, tostring(label or ""), "GameFontHighlightSmall", width - 28, "LEFT")
    labelText:SetPoint("TOPLEFT", valueText, "BOTTOMLEFT", 0, -4)
    labelText:SetTextColor(UI.Theme.text.r, UI.Theme.text.g, UI.Theme.text.b, 1)

    local detailText = UI.CreateText(card, raidLeadTrim(detail, 42), "GameFontDisableSmall", width - 28, "LEFT")
    detailText:SetPoint("BOTTOMLEFT", card, "BOTTOMLEFT", 12, 9)
    detailText:SetTextColor(UI.Theme.textMuted.r, UI.Theme.textMuted.g, UI.Theme.textMuted.b, 1)

    local info = UI.Track(card, UI.CreateInfoIcon(nil, card, label, detail))
    info:SetPoint("TOPRIGHT", card, "TOPRIGHT", -9, -8)
    return card
end

local function addRaidLeadAction(parent, title, detail, x, y, width, routeId, params, state, texture)
    if shouldHideGateRoute(routeId) then
        return nil
    end
    local card = UI.Track(parent, UI.CreateCard(nil, parent, width, 84, nil, state))
    card:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    bindRaidLeadRoute(card, routeId, params, title, detail)

    local icon = card:CreateTexture(nil, "ARTWORK")
    icon:SetPoint("TOPLEFT", card, "TOPLEFT", 14, -17)
    icon:SetSize(34, 34)
    icon:SetTexture(texture or "Interface\\Icons\\Ability_Warrior_BattleShout")
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    local color = raidLeadStateColor(state)
    icon:SetVertexColor(color.r, color.g, color.b, 0.95)

    local titleText = UI.CreateText(card, tostring(title or ""), "GameFontNormal", width - 70, "LEFT")
    titleText:SetPoint("TOPLEFT", card, "TOPLEFT", 58, -12)
    titleText:SetTextColor(UI.Theme.gold.r, UI.Theme.gold.g, UI.Theme.gold.b, 1)

    local detailText = UI.CreateText(card, raidLeadTrim(detail, 74), "GameFontHighlightSmall", width - 70, "LEFT")
    detailText:SetPoint("TOPLEFT", titleText, "BOTTOMLEFT", 0, -7)
    detailText:SetTextColor(UI.Theme.textMuted.r, UI.Theme.textMuted.g, UI.Theme.textMuted.b, 1)

    local info = UI.Track(card, UI.CreateInfoIcon(nil, card, title, detail))
    info:SetPoint("TOPRIGHT", card, "TOPRIGHT", -9, -9)
    return card
end

local function addRaidLeadPanel(parent, title, detail, x, y, width, height, state, routeId, params)
    if shouldHideGateRoute(routeId) then
        return nil, y
    end
    local panel = UI.Track(parent, UI.CreateCard(nil, parent, width, height, nil, state))
    panel:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    bindRaidLeadRoute(panel, routeId, params, title, detail)

    local titleText = UI.CreateText(panel, tostring(title or ""), "GameFontNormal", width - 50, "LEFT")
    titleText:SetPoint("TOPLEFT", panel, "TOPLEFT", 14, -11)
    titleText:SetTextColor(UI.Theme.gold.r, UI.Theme.gold.g, UI.Theme.gold.b, 1)

    local detailText = UI.CreateText(panel, raidLeadTrim(detail, 84), "GameFontDisableSmall", width - 56, "LEFT")
    detailText:SetPoint("TOPLEFT", titleText, "BOTTOMLEFT", 0, -5)
    detailText:SetTextColor(UI.Theme.textMuted.r, UI.Theme.textMuted.g, UI.Theme.textMuted.b, 1)

    local info = UI.Track(panel, UI.CreateInfoIcon(nil, panel, title, detail))
    info:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -10, -10)
    return panel, -48
end

local function addRaidLeadPanelRow(panel, row, y, width)
    row = row or {}
    if shouldHideGateRoute(row.routeId) then
        return y, false
    end
    local height = 44
    local button = UI.Track(panel, CreateFrame("Button", nil, panel))
    button:SetSize(width - 24, height)
    button:SetPoint("TOPLEFT", panel, "TOPLEFT", 12, y)
    button:EnableMouse(true)
    button:RegisterForClicks("LeftButtonUp")
    if row.routeId then
        button:SetScript("OnClick", function()
            Addon:NavigateToRoute(row.routeId, row.params)
        end)
    end

    local state = row.state or "expanded"
    local color = raidLeadStateColor(state)
    local bg = button:CreateTexture(nil, "BACKGROUND")
    bg:SetTexture("Interface\\Buttons\\WHITE8X8")
    bg:SetAllPoints(button)
    bg:SetVertexColor(color.r, color.g, color.b, state == "danger" and 0.14 or 0.08)

    local accent = button:CreateTexture(nil, "ARTWORK")
    accent:SetTexture("Interface\\Buttons\\WHITE8X8")
    accent:SetPoint("TOPLEFT", button, "TOPLEFT", 0, -3)
    accent:SetPoint("BOTTOMLEFT", button, "BOTTOMLEFT", 0, 3)
    accent:SetWidth(3)
    accent:SetVertexColor(color.r, color.g, color.b, 0.85)

    local dismissReserve = addRaidLeadDismissButton(button, row)
    local rightReserve = (row.itemId and 58 or 78) + dismissReserve
    local title = UI.CreateText(button, raidLeadTrim(row.label or row.title or "Signal", 46), "GameFontNormalSmall", width - rightReserve - 28, "LEFT")
    title:SetPoint("TOPLEFT", button, "TOPLEFT", 10, -5)
    title:SetTextColor(UI.Theme.text.r, UI.Theme.text.g, UI.Theme.text.b, 1)

    local detail = UI.CreateText(button, raidLeadTrim(row.detail or "", 62), "GameFontDisableSmall", width - rightReserve - 28, "LEFT")
    detail:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -3)
    detail:SetTextColor(UI.Theme.textMuted.r, UI.Theme.textMuted.g, UI.Theme.textMuted.b, 1)

    if row.itemId and UI.CreateLootItemButton then
        local item = {
            itemId = row.itemId,
            itemName = row.itemName or row.label,
            itemLink = row.itemLink,
            quality = row.itemQuality,
            state = state,
            routeId = row.routeId or "tools.lootdecision",
            routeParams = function()
                return row.params or { itemId = row.itemId, itemValue = row.itemLink or row.itemId }
            end,
            extraTooltipLines = { row.detail },
        }
        local icon = UI.Track(button, UI.CreateLootItemButton(nil, button, item, 34))
        icon:SetPoint("RIGHT", button, "RIGHT", -8, 0)
    else
        local badge = UI.Track(button, UI.CreateBadge(button, raidLeadStateLabel(state), 66, state))
        badge:SetPoint("RIGHT", button, "RIGHT", -8, 0)
    end

    UI.AddTooltip(button, row.label or row.title or "Signal", tostring(row.detail or "") .. (row.routeId and "\nClick to open." or ""))
    return y - height - 7, true
end

local function addRaidLeadPanelRows(panel, rows, y, width, limit, emptyRow)
    if not panel then
        return y
    end
    rows = rows or {}
    local visibleRows = {}
    for _, row in ipairs(rows) do
        if not shouldHideGateRoute(row and row.routeId) then
            table.insert(visibleRows, row)
        end
    end
    local hiddenCount = 0
    if Addon.FilterActionRows then
        visibleRows, hiddenCount = Addon:FilterActionRows(visibleRows)
    end
    if #visibleRows == 0 and emptyRow then
        table.insert(visibleRows, emptyRow)
    end

    limit = limit or #visibleRows
    local rowHeight = 44
    local rowGap = 7
    local availableHeight = math.max(54, math.floor((panel:GetHeight() or 180) + y - 12))
    local needsScroll = #visibleRows > limit or (#visibleRows * (rowHeight + rowGap)) > availableHeight
    if needsScroll then
        local scroll = UI.Track(panel, CreateFrame("ScrollFrame", nil, panel, "UIPanelScrollFrameTemplate"))
        scroll:SetPoint("TOPLEFT", panel, "TOPLEFT", 12, y)
        scroll:SetSize(width - 38, availableHeight)
        scroll:EnableMouseWheel(true)
        scroll:SetScript("OnMouseWheel", function(self, delta)
            local current = self:GetVerticalScroll() or 0
            local maxScroll = self:GetVerticalScrollRange() or 0
            local nextValue = current - ((tonumber(delta) or 0) * 32)
            self:SetVerticalScroll(math.max(0, math.min(maxScroll, nextValue)))
        end)

        local scrollChild = CreateFrame("Frame", nil, scroll)
        scrollChild:SetSize(width - 54, math.max(availableHeight, #visibleRows * (rowHeight + rowGap) + 8))
        scroll:SetScrollChild(scrollChild)

        local marker = UI.Track(panel, UI.CreateBadge(panel, "Scroll", 60, "muted"))
        marker:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -14, 12)
        UI.AddTooltip(marker, "Scrollable Panel", "Use the mouse wheel inside this panel to review all rows.")

        local innerY = 0
        for _, row in ipairs(visibleRows) do
            innerY = addRaidLeadPanelRow(scrollChild, row, innerY, width - 30)
        end
        scrollChild:SetHeight(math.max(availableHeight, math.abs(innerY) + 8))
        return y - availableHeight
    end

    local shown = 0
    for _, row in ipairs(visibleRows) do
        if shown >= limit then
            break
        end
        local nextY, added = addRaidLeadPanelRow(panel, row, y, width)
        if added then
            y = nextY
            shown = shown + 1
        end
    end
    if #visibleRows > shown then
        local more = UI.CreateText(panel, "+" .. tostring(#visibleRows - shown) .. " more", "GameFontDisableSmall", width - 24, "LEFT")
        more:SetPoint("TOPLEFT", panel, "TOPLEFT", 14, y)
        more:SetTextColor(UI.Theme.textMuted.r, UI.Theme.textMuted.g, UI.Theme.textMuted.b, 1)
        y = y - 18
    end
    if hiddenCount > 0 then
        local hidden = UI.CreateText(panel, tostring(hiddenCount) .. " hidden reviewed", "GameFontDisableSmall", width - 24, "LEFT")
        hidden:SetPoint("TOPLEFT", panel, "TOPLEFT", 14, y)
        hidden:SetTextColor(UI.Theme.textMuted.r, UI.Theme.textMuted.g, UI.Theme.textMuted.b, 1)
    end
    return y
end

local function addRaidLeadTabs(addon, parent, y, section, raidId, encounter)
    return addon:AddRouteTabs(parent, y, {
        { key = "command", label = "Command", routeId = "raidLead", params = raidLeadParams("command", raidId, encounter), width = 98, tooltip = "Merged next-action queue, fix-first list, raid health, and smart TODOs." },
        { key = "prep", label = "Pull Prep", routeId = "raidLead", params = raidLeadParams("prep", raidId, encounter), width = 96, tooltip = "Readiness, broadcast lines, comp, checklist, and progression gate context." },
        { key = "live", label = "Live Pull", routeId = "raidLead", params = raidLeadParams("live", raidId, encounter), width = 94, tooltip = "Next 30 seconds, voice script, timeline, ownership, and timer reality." },
        { key = "assignments", label = "Assignments", routeId = "raidLead", params = raidLeadParams("assignments", raidId, encounter), width = 112, tooltip = "Phase assignments, conflicts, acknowledgements, owners, and role sheets." },
        { key = "loot", label = "Loot", routeId = "raidLead", params = raidLeadParams("loot", raidId, encounter), width = 72, tooltip = "Queued epic loot, council flow, trade safety, wishlist conflicts, and item adoption." },
        { key = "review", label = "Review", routeId = "raidLead", params = raidLeadParams("review", raidId, encounter), width = 82, tooltip = "Pull autopsy, wipe causes, review inbox, scorecard, pace, and recap." },
    }, "raidLead", section)
end

function Addon:CreateRaidLeaderConsole()
    if self.RaidLeaderConsole then
        return self.RaidLeaderConsole
    end

    local frame = UI.CreatePanel("TbcRaidCoachRaidLeaderConsole", UIParent, 700, 720, 0.035, 0.04, 0.05, 0.97)
    frame:SetFrameStrata("DIALOG")
    frame:SetPoint("CENTER", UIParent, "CENTER", 40, 20)
    frame:Hide()
    UI.MakeMovable(frame)

    frame.title = UI.CreateText(frame, "Raid Leader Console", "GameFontNormalLarge", 440, "LEFT")
    frame.title:SetPoint("TOPLEFT", frame, "TOPLEFT", 18, -16)
    frame.title:SetTextColor(UI.Theme.gold.r, UI.Theme.gold.g, UI.Theme.gold.b, 1)

    frame.close = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
    frame.close:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -4, -4)

    frame.content = CreateFrame("Frame", nil, frame)
    frame.content:SetPoint("TOPLEFT", frame.title, "BOTTOMLEFT", 0, -14)
    frame.content:SetSize(664, 594)

    frame.hello = UI.CreateButton(nil, frame, "Poll Versions", 112, 25)
    frame.hello:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 18, 16)
    frame.hello:SetScript("OnClick", function()
        Addon:BroadcastHello()
        Addon:RefreshRaidLeaderConsole()
    end)

    frame.health = UI.CreateButton(nil, frame, "Health Check", 112, 25)
    frame.health:SetPoint("LEFT", frame.hello, "RIGHT", 8, 0)
    frame.health:SetScript("OnClick", function()
        Addon:PrintHealthCheck()
        Addon:RefreshRaidLeaderConsole()
    end)

    frame.export = UI.CreateButton(nil, frame, "Export Raid", 112, 25)
    frame.export:SetPoint("LEFT", frame.health, "RIGHT", 8, 0)
    frame.export:SetScript("OnClick", function()
        local encounter = Addon.selectedEncounterId and Addon:GetEncounter(Addon.selectedEncounterId) or Addon:GetActiveEncounter()
        Addon:ExportStrategy((encounter and encounter.raidId) or Addon.selectedRaidId or "black_temple")
    end)

    frame.prep = UI.CreateButton(nil, frame, "Pre-Pull", 104, 25)
    frame.prep:SetPoint("LEFT", frame.export, "RIGHT", 8, 0)
    frame.prep:SetScript("OnClick", function()
        local current = Addon.selectedEncounterId and Addon:GetEncounter(Addon.selectedEncounterId) or Addon:GetActiveEncounter()
        Addon:NavigateToRoute("tools.prepull", current and { encounterId = current.id } or nil)
    end)

    frame.wipe = UI.CreateButton(nil, frame, "Wipe Summary", 120, 25)
    frame.wipe:SetPoint("LEFT", frame.prep, "RIGHT", 8, 0)
    frame.wipe:SetScript("OnClick", function()
        Addon:ShowWipeCoach()
    end)

    frame.assign = UI.CreateButton(nil, frame, "Assignments", 112, 25)
    frame.assign:SetPoint("TOPLEFT", frame.hello, "TOPLEFT", 0, -32)
    frame.assign:SetScript("OnClick", function()
        local current = Addon.selectedEncounterId and Addon:GetEncounter(Addon.selectedEncounterId) or Addon:GetActiveEncounter()
        Addon:NavigateToRoute("tools.assignments", current and { encounterId = current.id } or nil)
    end)

    frame.strategy = UI.CreateButton(nil, frame, "Strategy", 100, 25)
    frame.strategy:SetPoint("LEFT", frame.assign, "RIGHT", 8, 0)
    frame.strategy:SetScript("OnClick", function()
        local current = Addon.selectedEncounterId and Addon:GetEncounter(Addon.selectedEncounterId) or Addon:GetActiveEncounter()
        Addon:NavigateToRoute("tools.strategy", current and { encounterId = current.id } or nil)
    end)

    self.RaidLeaderConsole = frame
    return frame
end

function Addon:RefreshRaidLeaderConsole()
    local frame = self:CreateRaidLeaderConsole()
    self:RenderRaidLeaderConsoleContent(frame.content, 664, 0, true, {
        refresh = function()
            Addon:RefreshRaidLeaderConsole()
        end,
    })
end

function Addon:RenderRaidLeaderConsoleContent(parent, width, startY, clearFirst, options)
    local encounter = self.selectedEncounterId and self:GetEncounter(self.selectedEncounterId) or self:GetActiveEncounter()
    if clearFirst then
        UI.Clear(parent)
    end

    options = options or {}
    local refresh = options.refresh or function()
        Addon:RefreshRaidLeaderConsole()
    end
    width = width or 664
    startY = startY or 0
    local gap = 14
    local cardWidth = math.floor((width - gap) / 2)
    local rightX = cardWidth + gap

    local leaderState = self.Utils.IsLeaderOrAssistant() and "expanded" or "danger"
    addActionCard(
        parent,
        0,
        startY,
        "1. Raid Authority",
        self.Utils.IsLeaderOrAssistant() and "Broadcast tools are available." or "Promote to leader or assistant before broadcasts.",
        leaderState,
        "Health",
        function()
            Addon:PrintHealthCheck()
            refresh()
        end,
        cardWidth
    )

    addActionCard(
        parent,
        rightX,
        startY,
        "2. Current Boss",
        encounter and (encounter.name .. " - " .. (encounter.raidName or "")) or "No supported boss selected or detected.",
        encounter and "expanded" or "muted",
        encounter and "Guide" or "Open Book",
        function()
            if encounter then
                Addon:NavigateToRoute("boss.guide", { encounterId = encounter.id, section = "overview" })
            elseif options.embedded then
                Addon:NavigateToRoute("raid.detail", { raidId = Addon.raidOrder and Addon.raidOrder[1] or "mount_hyjal" })
            else
                Addon:ToggleEncyclopedia()
            end
        end,
        cardWidth
    )

    local peerTotal, outdatedVersion, noRole = countPeers(self.peerVersions)
    local peerState = peerTotal > 0 and (outdatedVersion > 0 and "danger" or "expanded") or "muted"
    addActionCard(
        parent,
        0,
        startY - 104,
        "3. Addon Versions",
        tostring(peerTotal) .. " peers, " .. tostring(outdatedVersion) .. " outdated, " .. tostring(noRole) .. " unset roles.",
        peerState,
        "Poll",
        function()
            Addon:BroadcastHello()
            refresh()
        end,
        cardWidth
    )

    local assignmentText = "Open templates and saved roster jobs."
    local assignmentState = encounter and "expanded" or "muted"
    if encounter then
        local assignment = self:GetAssignment(encounter.id)
        assignmentText = (assignment and assignment.customText) or "No personal assignment saved for this boss."
    end
    addActionCard(
        parent,
        rightX,
        startY - 104,
        "4. Assignments",
        assignmentText,
        assignmentState,
        "Assign",
        function()
            if options.embedded and Addon.NavigateToRoute then
                Addon:NavigateToRoute("tools.assignments", encounter and { encounterId = encounter.id } or nil)
            else
                Addon:ShowAssignmentBoard()
            end
        end,
        cardWidth
    )

    local strategyText = encounter and (self:GetSelectedStrategy(encounter.id) or encounter.defaultStrategy or "default") or "Select a boss first."
    addActionCard(
        parent,
        0,
        startY - 208,
        "5. Strategy",
        "Selected: " .. strategyText,
        encounter and "expanded" or "muted",
        "Strategy",
        function()
            if options.embedded and Addon.NavigateToRoute then
                Addon:NavigateToRoute("tools.strategy", encounter and { encounterId = encounter.id } or nil)
            else
                Addon:ShowStrategyEditor()
            end
        end,
        cardWidth
    )

    local prepLines = self:BuildPrePullChecklist(encounter)
    local prepSummary = encounter and "Checklist ready with " .. tostring(#prepLines) .. " signals." or "Pick a boss to get a specific checklist."
    addActionCard(
        parent,
        rightX,
        startY - 208,
        "6. Pre-Pull",
        prepSummary,
        encounter and "selected" or "muted",
        "Checklist",
        function()
            if options.embedded and Addon.ShowPrePullChecklistInFrame then
                Addon:ShowPrePullChecklistInFrame()
            else
                Addon:ShowPrePullChecklist()
            end
        end,
        cardWidth
    )

    addActionCard(
        parent,
        0,
        startY - 312,
        "7. Raid Review",
        "Review wipes, recurring avoidable hits, recorder gaps, and next pull actions.",
        "selected",
        "Review",
        function()
            if options.embedded and Addon.NavigateToRoute then
                Addon:NavigateToRoute("tools.review")
            else
                Addon:PrintRaidNightReview()
            end
        end,
        cardWidth
    )

    local recorder = self.charDB and self.charDB.liveRecorder or {}
    addActionCard(
        parent,
        rightX,
        startY - 312,
        "8. Recorder",
        (self:IsLiveRecorderEnabled() and "Recording live spell/NPC signals. " or "Recorder is off. ") .. tostring(#(recorder.events or {})) .. " stored events.",
        self:IsLiveRecorderEnabled() and "selected" or "muted",
        self:IsLiveRecorderEnabled() and "Analyze" or "Turn On",
        function()
            if not Addon:IsLiveRecorderEnabled() then
                Addon:SetLiveRecorderEnabled(true)
            end
            if options.embedded and Addon.NavigateToRoute then
                Addon:NavigateToRoute("tools.recorder")
            else
                Addon:PrintRecorderSummary()
                refresh()
            end
        end,
        cardWidth
    )

    local memorySession = self.GetLastRaidMemorySession and self:GetLastRaidMemorySession() or nil
    local memoryText = "No raid memory session tracked yet."
    local memoryState = "muted"
    if memorySession then
        memoryState = "selected"
        memoryText = tostring(memorySession.instanceName or "Unknown raid") .. ": " .. tostring(#(memorySession.playerOrder or {})) .. " players, " .. tostring(#(memorySession.lootOrder or {})) .. " loot entries."
    end
    addActionCard(
        parent,
        0,
        startY - 416,
        "9. Raid Memory",
        memoryText,
        memoryState,
        "Memory",
        function()
            Addon:NavigateToRoute("memory.home")
        end,
        width
    )

    local peerCard = UI.Track(parent, UI.CreateCard(nil, parent, width, 68, "Peer Snapshot", peerState))
    peerCard:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, startY - 520)
    local peerLine = "No peers reported yet. Poll after the raid has loaded."
    if peerTotal > 0 then
        peerLine = tostring(peerTotal) .. " addon peers reported. Outdated versions: " .. tostring(outdatedVersion) .. ". Unset roles: " .. tostring(noRole) .. "."
    end
    addCardLine(peerCard, peerLine, -34, UI.Theme.text, width - 36)
end

function Addon:ShowRaidLeaderConsole()
    local frame = self:CreateRaidLeaderConsole()
    self:RefreshRaidLeaderConsole()
    frame:Show()
end

function Addon:RenderRaidLeaderDashboardContent(parent, width, startY, context)
    context = context or resolveRaidLeadContext(self, {})
    width = width or parent._trcContentWidth or 836
    local y = startY or 0
    local section = context.section or "command"
    local encounter = context.encounter
    local raidId = context.raidId
    local raid = context.raid
    local routeParams = raidLeadParams(section, raidId, encounter)
    local currentRoster = self.GetCurrentRaidMemoryRoster and self:GetCurrentRaidMemoryRoster() or {}
    local rosterCount = tableCount(currentRoster)
    local peerTotal, outdatedVersion, noRole = countPeers(self.peerVersions)
    local pendingLoot = self.GetPendingLootDecisionSummary and self:GetPendingLootDecisionSummary() or { count = 0 }
    local healthRows = self.GetRaidHealthScoreRows and self:GetRaidHealthScoreRows(raidId, 8) or {}
    local healthValue = firstScoreValue(healthRows)
    local isLeader = self.Utils and self.Utils.IsLeaderOrAssistant and self.Utils.IsLeaderOrAssistant()
    local recorder = self.charDB and self.charDB.liveRecorder or {}
    local recorderOn = self.IsLiveRecorderEnabled and self:IsLiveRecorderEnabled()
    local lastSession = self.GetLastRaidMemorySession and self:GetLastRaidMemorySession() or nil
    local heroState = encounter and "selected" or (raid and "expanded" or "muted")
    local heroTitle = encounter and encounter.name or (raid and raid.name or "Raid Lead Command")
    local heroDetail = encounter and ("Active boss in " .. tostring(raid and raid.name or encounter.raidName or "raid") .. ".")
        or (raid and "Current raid context detected. Use the sections below to run the night."
        or "No supported TBC raid detected. Choose a raid, target a boss, or open a recorded session.")
    local primaryRoute = encounter and "boss.guide" or (raidId and "raid.detail" or "raids.home")
    local primaryParams = encounter and { encounterId = encounter.id, section = "overview" } or (raidId and { raidId = raidId, section = "bosses" } or nil)

    local hero = UI.Track(parent, UI.CreateCard(nil, parent, width, 150, nil, heroState))
    hero:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
    bindRaidLeadRoute(hero, primaryRoute, primaryParams, heroTitle, heroDetail)

    local image = hero:CreateTexture(nil, "ARTWORK")
    image:SetPoint("TOPLEFT", hero, "TOPLEFT", 5, -5)
    image:SetPoint("BOTTOMRIGHT", hero, "BOTTOMRIGHT", -5, 5)
    image:SetTexture((raid and (raid.homeImage or raid.texture)) or Addon.logoTexture or "Interface\\Icons\\INV_Misc_Map_01")
    image:SetTexCoord(0.02, 0.98, 0.02, 0.98)
    image:SetAlpha(raid and 0.28 or 0.16)

    local shade = hero:CreateTexture(nil, "OVERLAY")
    shade:SetTexture("Interface\\Buttons\\WHITE8X8")
    shade:SetAllPoints(hero)
    shade:SetVertexColor(0, 0, 0, 0.46)

    local eyebrow = UI.CreateText(hero, "Raid Lead Command Deck", "GameFontDisableSmall", 240, "LEFT")
    eyebrow:SetPoint("TOPLEFT", hero, "TOPLEFT", 18, -14)
    eyebrow:SetTextColor(UI.Theme.arcane.r, UI.Theme.arcane.g, UI.Theme.arcane.b, 1)

    local title = UI.CreateText(hero, heroTitle, "GameFontNormalHuge", width - 318, "LEFT")
    title:SetPoint("TOPLEFT", eyebrow, "BOTTOMLEFT", 0, -6)
    title:SetTextColor(UI.Theme.gold.r, UI.Theme.gold.g, UI.Theme.gold.b, 1)

    local detail = UI.CreateText(hero, heroDetail, "GameFontHighlight", width - 330, "LEFT")
    detail:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -8)
    detail:SetTextColor(UI.Theme.text.r, UI.Theme.text.g, UI.Theme.text.b, 1)

    local authorityBadge = UI.Track(hero, UI.CreateBadge(hero, isLeader and "Leader Tools" or "Need Assist", 124, isLeader and "expanded" or "danger"))
    authorityBadge:SetPoint("TOPRIGHT", hero, "TOPRIGHT", -16, -14)
    UI.AddTooltip(authorityBadge, "Raid Authority", isLeader and "Broadcast tools are available." or "Promote to raid leader or assistant before broadcasting.")
    local recorderBadge = UI.Track(hero, UI.CreateBadge(hero, recorderOn and "Recorder ON" or "Recorder OFF", 124, recorderOn and "selected" or "muted"))
    recorderBadge:SetPoint("TOPRIGHT", authorityBadge, "BOTTOMRIGHT", 0, -7)
    UI.AddTooltip(recorderBadge, "Live Recorder", recorderOn and ("Recording " .. tostring(#(recorder.events or {})) .. " stored event(s).") or "Recorder is off; progression evidence will be weaker.")
    local healthBadge = UI.Track(hero, UI.CreateBadge(hero, healthValue, 124, healthRows[1] and healthRows[1].state or "muted"))
    healthBadge:SetPoint("TOPRIGHT", recorderBadge, "BOTTOMRIGHT", 0, -7)
    UI.AddTooltip(healthBadge, "Raid Health", healthRows[1] and healthRows[1].detail or "No raid health score yet.")

    local primary = UI.Track(hero, UI.CreateButton(nil, hero, encounter and "Boss Guide" or (raid and "Raid Board" or "Choose Raid"), 116, 28))
    primary:SetPoint("BOTTOMLEFT", hero, "BOTTOMLEFT", 18, 15)
    UI.SetButtonAccent(primary, heroState)
    primary:SetScript("OnClick", function()
        Addon:NavigateToRoute(primaryRoute, primaryParams)
    end)
    UI.AddTooltip(primary, "Primary Context", "Open the current boss, current raid, or raid atlas.")

    local poll = UI.Track(hero, UI.CreateButton(nil, hero, "Poll", 72, 28))
    poll:SetPoint("LEFT", primary, "RIGHT", 10, 0)
    UI.SetButtonAccent(poll, outdatedVersion > 0 and "danger" or "expanded")
    poll:SetScript("OnClick", function()
        Addon:BroadcastHello()
        Addon:NavigateToRoute("raidLead", routeParams, { replace = true })
    end)
    UI.AddTooltip(poll, "Poll Addon Versions", "Ask visible addon peers to report version and role state.")

    local queue = UI.Track(hero, UI.CreateButton(nil, hero, "Queue", 82, 28))
    queue:SetPoint("LEFT", poll, "RIGHT", 10, 0)
    UI.SetButtonAccent(queue, "danger")
    queue:SetScript("OnClick", function()
        Addon:NavigateToRoute("tools.commandqueue", raidId and { raidId = raidId } or nil)
    end)
    UI.AddTooltip(queue, "Command Queue", "Open the merged priority feed for the raid night.")

    local loot = UI.Track(hero, UI.CreateButton(nil, hero, "Loot", 76, 28))
    loot:SetPoint("LEFT", queue, "RIGHT", 10, 0)
    UI.SetButtonAccent(loot, (pendingLoot.count or 0) > 0 and "selected" or "muted")
    loot:SetScript("OnClick", function()
        Addon:NavigateToRoute("tools.autolootdecision")
    end)
    UI.AddTooltip(loot, "Queued Epic Loot", "Review queued epic loot after combat without opening surprise dialogs.")
    y = y - 166

    local metricWidth = math.floor((width - 50) / 6)
    addRaidLeadMetric(parent, "Raid", raid and "Detected" or "None", raid and raid.name or "Open the raid atlas.", 0, y, metricWidth, raid and "expanded" or "muted", raidId and "raid.detail" or "raids.home", raidId and { raidId = raidId } or nil)
    addRaidLeadMetric(parent, "Boss", encounter and "Active" or "None", encounter and encounter.name or "Target or open a boss guide.", metricWidth + 10, y, metricWidth, encounter and "selected" or "muted", encounter and "boss.guide" or "raids.home", encounter and { encounterId = encounter.id, section = "overview" } or nil)
    addRaidLeadMetric(parent, "Raid Health", healthValue, healthRows[1] and healthRows[1].detail or "Composite roster, data, loot, pace, and farm signal.", (metricWidth + 10) * 2, y, metricWidth, healthRows[1] and healthRows[1].state or "muted", "tools.raidhealth", raidId and { raidId = raidId } or nil)
    addRaidLeadMetric(parent, "Roster", tostring(rosterCount), rosterCount >= 10 and "Valid raid-size roster." or "Need 10+ players for raid memory.", (metricWidth + 10) * 3, y, metricWidth, rosterCount >= 10 and "expanded" or "muted", "memory.raidrosters")
    addRaidLeadMetric(parent, "Loot Queue", tostring(pendingLoot.count or 0), (pendingLoot.count or 0) > 0 and tostring(pendingLoot.latestLabel or "Pending epic award") or "No pending epic loot review.", (metricWidth + 10) * 4, y, metricWidth, (pendingLoot.count or 0) > 0 and "selected" or "expanded", "tools.autolootdecision")
    addRaidLeadMetric(parent, "Peers", tostring(peerTotal), tostring(outdatedVersion) .. " outdated / " .. tostring(noRole) .. " unset role(s).", (metricWidth + 10) * 5, y, metricWidth, outdatedVersion > 0 and "danger" or (peerTotal > 0 and "expanded" or "muted"), "tools.health")
    y = y - 92

    local actionWidth = math.floor((width - 30) / 4)
    addRaidLeadAction(parent, "Command Queue", "One priority feed across pull, loot, roster, data, pace, and recap.", 0, y, actionWidth, "tools.commandqueue", raidId and { raidId = raidId } or nil, "danger", "Interface\\Icons\\Ability_Warrior_RallyingCry")
    addRaidLeadAction(parent, gatesVisible() and "Pull Gate" or "Readiness", gatesVisible() and "Merged pull/hold verdict for the selected boss." or "Readiness score without optional gate surfaces.", actionWidth + 10, y, actionWidth, gatesVisible() and "tools.pullgate" or "tools.readiness", encounter and { encounterId = encounter.id, raidId = raidId } or (raidId and { raidId = raidId } or nil), "selected", "Interface\\Icons\\Ability_Warrior_ShieldWall")
    addRaidLeadAction(parent, "Assignments", "Per-phase owners, conflicts, acknowledgements, and role sheets.", (actionWidth + 10) * 2, y, actionWidth, "tools.assignv2", encounter and { encounterId = encounter.id } or nil, encounter and "expanded" or "muted", "Interface\\Icons\\INV_Misc_Note_06")
    addRaidLeadAction(parent, "Loot Council", "Icon-first epic loot workflow with wants, winners, and receipts.", (actionWidth + 10) * 3, y, actionWidth, "tools.lootcouncilv2", nil, (pendingLoot.count or 0) > 0 and "selected" or "expanded", "Interface\\Icons\\INV_Misc_Gem_Pearl_05")
    y = y - 102

    y = addRaidLeadTabs(self, parent, y, section, raidId, encounter)
    y = y - 8

    local columnWidth = math.floor((width - 12) / 2)
    local leftPanel, leftY
    local rightPanel, rightY
    if section == "command" then
        local commandRows = self.GetRaidNightCommandQueueRows and self:GetRaidNightCommandQueueRows(raidId, encounter, 24) or {}
        local fixRows = self.GetFixFirstRows and self:GetFixFirstRows(raidId, encounter, 24) or {}
        leftPanel, leftY = addRaidLeadPanel(parent, "Command Queue", "Merged next-action feed for raid lead decisions.", 0, y, columnWidth, 250, "danger", "tools.commandqueue", raidId and { raidId = raidId } or nil)
        addRaidLeadPanelRows(leftPanel, commandRows, leftY, columnWidth, 4, { label = "No command rows", detail = "Record roster, pull, loot, or raid data to populate this feed.", state = "muted", routeId = "tools.commandqueue", params = raidId and { raidId = raidId } or nil })
        rightPanel, rightY = addRaidLeadPanel(parent, "Fix First", "The highest-value setup, runtime, loot, player, and data fixes.", columnWidth + 12, y, columnWidth, 250, "selected", "tools.fixfirst", encounter and { encounterId = encounter.id, raidId = raidId } or (raidId and { raidId = raidId } or nil))
        addRaidLeadPanelRows(rightPanel, fixRows, rightY, columnWidth, 4, { label = "No urgent fixes", detail = "No high-priority blocker is visible right now.", state = "expanded", routeId = "tools.officerdashboard", params = raidId and { raidId = raidId } or nil })
        y = y - 266

        local smartRows = self.GetSmartTodoRows and self:GetSmartTodoRows(raidId, encounter, 18) or {}
        leftPanel, leftY = addRaidLeadPanel(parent, "Raid Health", "Composite score from roster, data, loot, pace, and farm drift.", 0, y, columnWidth, 224, healthRows[1] and healthRows[1].state or "expanded", "tools.raidhealth", raidId and { raidId = raidId } or nil)
        addRaidLeadPanelRows(leftPanel, healthRows, leftY, columnWidth, 3)
        rightPanel, rightY = addRaidLeadPanel(parent, "Smart TODO", "Practical officer TODOs for the current raid context.", columnWidth + 12, y, columnWidth, 224, "selected", "tools.smarttodo", encounter and { encounterId = encounter.id, raidId = raidId } or (raidId and { raidId = raidId } or nil))
        addRaidLeadPanelRows(rightPanel, smartRows, rightY, columnWidth, 3, { label = "No TODO pressure", detail = "No prioritized TODO is visible for this context.", state = "expanded", routeId = "tools.officerdashboard", params = raidId and { raidId = raidId } or nil })
        y = y - 240

        local autoRows = self.GetRaidNightAutopilotV2Rows and self:GetRaidNightAutopilotV2Rows(raidId, encounter, 18) or {}
        leftPanel, leftY = addRaidLeadPanel(parent, "Autopilot", "Step-by-step flow from raid lock through recap.", 0, y, width, 214, "expanded", "tools.autopilotv2", raidId and { raidId = raidId } or nil)
        addRaidLeadPanelRows(leftPanel, autoRows, leftY, width, 3, { label = "Open raid autopilot", detail = "Use the guided flow for lock-in, pull gate, loot review, and recap.", state = "expanded", routeId = "tools.autopilotv2", params = raidId and { raidId = raidId } or nil })
        y = y - 236
    elseif section == "prep" then
        local gateRows = gatesVisible() and (self.GetPullReadinessAutoGateRows and self:GetPullReadinessAutoGateRows(encounter, raidId, 18) or {}) or (self.GetRaidReadinessRows and self:GetRaidReadinessRows(encounter) or {})
        local broadcastRows = self.GetPullReadinessBroadcastRows and self:GetPullReadinessBroadcastRows(encounter, raidId, 18) or {}
        leftPanel, leftY = addRaidLeadPanel(parent, gatesVisible() and "Pull Gate" or "Readiness", gatesVisible() and "Pull, review, or hold verdict from current setup." or "Readiness score with gate surfaces hidden.", 0, y, columnWidth, 250, "danger", gatesVisible() and "tools.pullgate" or "tools.readiness", encounter and { encounterId = encounter.id, raidId = raidId } or (raidId and { raidId = raidId } or nil))
        addRaidLeadPanelRows(leftPanel, gateRows, leftY, columnWidth, 4, { label = "Choose boss", detail = "Open or target a supported boss to evaluate pull readiness.", state = "muted", routeId = "raids.home" })
        rightPanel, rightY = addRaidLeadPanel(parent, "Pull Broadcast", "One clean raid-chat summary for blockers and readiness.", columnWidth + 12, y, columnWidth, 250, "selected", "tools.pullbroadcast", encounter and { encounterId = encounter.id, raidId = raidId } or (raidId and { raidId = raidId } or nil))
        addRaidLeadPanelRows(rightPanel, broadcastRows, rightY, columnWidth, 4, { label = "No broadcast lines", detail = "Select a boss to generate ready-check and blocker summary lines.", state = "muted", routeId = "tools.pullbroadcast", params = raidId and { raidId = raidId } or nil })
        y = y - 266

        local compRows = self.GetRaidCompRows and self:GetRaidCompRows(encounter) or {}
        local checklistRows = self.GetRaidNightChecklistRows and self:GetRaidNightChecklistRows(encounter) or {}
        leftPanel, leftY = addRaidLeadPanel(parent, "Raid Comp", "Role, class, resistance, interrupt, and utility coverage.", 0, y, columnWidth, 232, "expanded", "tools.comp", encounter and { encounterId = encounter.id } or nil)
        addRaidLeadPanelRows(leftPanel, compRows, leftY, columnWidth, 4, { label = "No comp context", detail = "Select a boss to check requirements against the current roster.", state = "muted", routeId = "tools.comp" })
        rightPanel, rightY = addRaidLeadPanel(parent, "Checklist", "Automated pre-pull checklist and raid-night setup checks.", columnWidth + 12, y, columnWidth, 232, "selected", "tools.checklist", encounter and { encounterId = encounter.id } or nil)
        addRaidLeadPanelRows(rightPanel, checklistRows, rightY, columnWidth, 4, { label = "Open checklist", detail = "Run the raid-night checklist after selecting the target boss.", state = "expanded", routeId = "tools.checklist", params = encounter and { encounterId = encounter.id } or nil })
        y = y - 248

        local progressionRows = self.GetProgressionReadinessRows and self:GetProgressionReadinessRows(raidId, encounter, 18) or {}
        leftPanel, leftY = addRaidLeadPanel(parent, "Progression Ready", "Boss readiness from assignments, timers, QA, and pull evidence.", 0, y, width, 214, "danger", "tools.progressionready", encounter and { encounterId = encounter.id, raidId = raidId } or (raidId and { raidId = raidId } or nil))
        addRaidLeadPanelRows(leftPanel, progressionRows, leftY, width, 3, { label = "No progression context", detail = "Open a raid or boss to evaluate progression readiness.", state = "muted", routeId = "tools.progressionready", params = raidId and { raidId = raidId } or nil })
        y = y - 236
    elseif section == "live" then
        local nextRows = self.GetNextThirtySecondsRows and self:GetNextThirtySecondsRows(encounter, 18) or {}
        local voiceRows = self.GetRaidLeadVoiceScriptRows and self:GetRaidLeadVoiceScriptRows(encounter, 18) or {}
        leftPanel, leftY = addRaidLeadPanel(parent, "Next 30 Seconds", "Immediate timer, owner, and mechanic calls.", 0, y, columnWidth, 250, "danger", "tools.nextthirty", encounter and { encounterId = encounter.id } or nil)
        addRaidLeadPanelRows(leftPanel, nextRows, leftY, columnWidth, 4, { label = "No boss selected", detail = "Target or open a boss to generate immediate callouts.", state = "muted", routeId = "raids.home" })
        rightPanel, rightY = addRaidLeadPanel(parent, "Voice Script", "Short pre-pull and phase callout lines.", columnWidth + 12, y, columnWidth, 250, "selected", "tools.voicescript", encounter and { encounterId = encounter.id } or nil)
        addRaidLeadPanelRows(rightPanel, voiceRows, rightY, columnWidth, 4, { label = "No script context", detail = "Select a boss to generate voice lines.", state = "muted", routeId = "tools.voicescript" })
        y = y - 266

        local overlayRows = self.GetRaidLeadTimelineOverlayRows and self:GetRaidLeadTimelineOverlayRows(encounter, 18) or {}
        local ownerRows = self.GetMechanicOwnershipMatrixRows and self:GetMechanicOwnershipMatrixRows(encounter, 18) or {}
        leftPanel, leftY = addRaidLeadPanel(parent, "Lead Timeline", "Draggable overlay source for gate, next calls, owners, and voice snippets.", 0, y, columnWidth, 232, "expanded", "tools.leadtimeline", encounter and { encounterId = encounter.id } or nil)
        addRaidLeadPanelRows(leftPanel, overlayRows, leftY, columnWidth, 4)
        rightPanel, rightY = addRaidLeadPanel(parent, "Owner Matrix", "Critical mechanics mapped to owners and backups.", columnWidth + 12, y, columnWidth, 232, "selected", "tools.ownershipmatrix", encounter and { encounterId = encounter.id } or nil)
        addRaidLeadPanelRows(rightPanel, ownerRows, rightY, columnWidth, 4, { label = "No ownership context", detail = "Select a boss with assignment-gated mechanics.", state = "muted", routeId = "tools.ownershipmatrix" })
        y = y - 248

        local timelineRows = self.GetLiveTimelineRows and self:GetLiveTimelineRows(encounter, 18) or {}
        leftPanel, leftY = addRaidLeadPanel(parent, "Timer Reality", "Live timeline rows and boss-mod timing context.", 0, y, width, 214, "expanded", "tools.timers", encounter and { encounterId = encounter.id } or nil)
        addRaidLeadPanelRows(leftPanel, timelineRows, leftY, width, 3, { label = "Open timer audit", detail = "Compare boss-mod timers against guide timing and observed evidence.", state = "expanded", routeId = "tools.timeraudit", params = encounter and { encounterId = encounter.id } or nil })
        y = y - 236
    elseif section == "assignments" then
        local conflictRows = self.GetAssignmentConflictRows and self:GetAssignmentConflictRows(raidId, encounter, 24) or {}
        local ackRows = self.GetAssignmentAcknowledgementRows and self:GetAssignmentAcknowledgementRows(encounter, 24) or {}
        leftPanel, leftY = addRaidLeadPanel(parent, "Assignment Conflicts", "Missing owners, overloads, duplicate backups, and declined acknowledgements.", 0, y, columnWidth, 250, "danger", "tools.assignmentconflicts", encounter and { encounterId = encounter.id, raidId = raidId } or (raidId and { raidId = raidId } or nil))
        addRaidLeadPanelRows(leftPanel, conflictRows, leftY, columnWidth, 4, { label = "No conflicts visible", detail = "Run assignment conflict detection for the current raid or boss.", state = "expanded", routeId = "tools.assignmentconflicts", params = raidId and { raidId = raidId } or nil })
        rightPanel, rightY = addRaidLeadPanel(parent, "Acknowledgements", "Accepted, declined, and pending assignment confirmations.", columnWidth + 12, y, columnWidth, 250, "selected", "tools.assignmentack", encounter and { encounterId = encounter.id } or nil)
        addRaidLeadPanelRows(rightPanel, ackRows, rightY, columnWidth, 4, { label = "No acknowledgements", detail = "Broadcast assignments and collect acceptance before the pull.", state = "muted", routeId = "tools.assignmentack", params = encounter and { encounterId = encounter.id } or nil })
        y = y - 266

        local phaseRows = self.GetPhasePullChecklistRows and self:GetPhasePullChecklistRows(encounter, 24) or {}
        local ownerRows = self.GetMechanicOwnershipMatrixRows and self:GetMechanicOwnershipMatrixRows(encounter, 24) or {}
        leftPanel, leftY = addRaidLeadPanel(parent, "Phase Checklist", "Per-phase actor and mechanic checklist.", 0, y, columnWidth, 232, "expanded", "tools.phasechecklist", encounter and { encounterId = encounter.id } or nil)
        addRaidLeadPanelRows(leftPanel, phaseRows, leftY, columnWidth, 4, { label = "No phase checklist", detail = "Select a complex boss to show phase-specific prep.", state = "muted", routeId = "tools.phasechecklist" })
        rightPanel, rightY = addRaidLeadPanel(parent, "Owner Matrix", "Owner and backup matrix for mechanics and phases.", columnWidth + 12, y, columnWidth, 232, "selected", "tools.ownershipmatrix", encounter and { encounterId = encounter.id } or nil)
        addRaidLeadPanelRows(rightPanel, ownerRows, rightY, columnWidth, 4)
        y = y - 248

        local shortcutRows = {
            { label = "Assign V2", detail = "Per-phase and per-actor boss assignment planning.", state = encounter and "selected" or "muted", routeId = "tools.assignv2", params = encounter and { encounterId = encounter.id } or nil },
            { label = "Autofill", detail = "Suggest owners from roster, class, and mechanic requirements.", state = encounter and "expanded" or "muted", routeId = "tools.autofill", params = encounter and { encounterId = encounter.id } or nil },
            { label = "Role Sheet", detail = "Role and class one-pager for the selected boss.", state = encounter and "expanded" or "muted", routeId = "tools.rolecheatsheetv2", params = encounter and { encounterId = encounter.id, role = self.mainRole } or nil },
        }
        leftPanel, leftY = addRaidLeadPanel(parent, "Assignment Shortcuts", "Direct routes for planning, filling, and explaining jobs.", 0, y, width, 214, "expanded", "tools.assignv2", encounter and { encounterId = encounter.id } or nil)
        addRaidLeadPanelRows(leftPanel, shortcutRows, leftY, width, 3)
        y = y - 236
    elseif section == "loot" then
        local pendingRows = self.GetPendingLootDecisionRows and self:GetPendingLootDecisionRows(32) or {}
        local safetyRows = self.GetLootTradeSafetyRows and self:GetLootTradeSafetyRows(nil, 32) or {}
        leftPanel, leftY = addRaidLeadPanel(parent, "Queued Epic Loot", "Captured awards waiting for after-combat review.", 0, y, columnWidth, 250, (pendingLoot.count or 0) > 0 and "selected" or "expanded", "tools.autolootdecision")
        addRaidLeadPanelRows(leftPanel, pendingRows, leftY, columnWidth, 4, { label = "No pending epic loot", detail = "Fresh epic awards are logged here without opening a combat dialog.", state = "expanded", routeId = "tools.autolootdecision" })
        rightPanel, rightY = addRaidLeadPanel(parent, "Trade Safety", "Recipient, winner, wishlist, receipt, and Gargul trade context.", columnWidth + 12, y, columnWidth, 250, "danger", "tools.tradesafety")
        addRaidLeadPanelRows(rightPanel, safetyRows, rightY, columnWidth, 4, { label = "No trade risk", detail = "Open trade safety when handing out tracked loot.", state = "expanded", routeId = "tools.tradesafety" })
        y = y - 266

        local conflictRows = self.GetLootWishlistConflictRows and self:GetLootWishlistConflictRows(raidId, 32) or {}
        local dramaRows = self.GetLootDramaPreventionRows and self:GetLootDramaPreventionRows(nil, 32) or {}
        leftPanel, leftY = addRaidLeadPanel(parent, "Wishlist Conflicts", "Contested items, previous winners, and source context.", 0, y, columnWidth, 232, "danger", "tools.wishlistconflicts", raidId and { raidId = raidId } or nil)
        addRaidLeadPanelRows(leftPanel, conflictRows, leftY, columnWidth, 4, { label = "No wishlist conflicts", detail = "No local contested wishlist item is surfaced for this raid.", state = "expanded", routeId = "memory.wishlist" })
        rightPanel, rightY = addRaidLeadPanel(parent, "Loot Drama", "Who needs this, prior winners, receipts, and adoption risk.", columnWidth + 12, y, columnWidth, 232, "selected", "tools.lootdrama")
        addRaidLeadPanelRows(rightPanel, dramaRows, rightY, columnWidth, 4, { label = "No item selected", detail = "Click a loot icon or import Gargul awards to evaluate decision risk.", state = "muted", routeId = "tools.lootdrama" })
        y = y - 248

        local lootShortcutRows = {
            { label = "Loot Council V2", detail = "Live epic item decision flow with hoverable item rows.", state = "selected", routeId = "tools.lootcouncilv2" },
            { label = "Loot Atlas V2", detail = "Raid loot grid with expected and actual RNG context.", state = raidId and "expanded" or "muted", routeId = "tools.lootatlasv2", params = raidId and { raidId = raidId } or nil },
            { label = "Item Adoption", detail = "See whether won items are equipped in latest gear snapshots.", state = "expanded", routeId = "tools.itemadoption" },
        }
        leftPanel, leftY = addRaidLeadPanel(parent, "Loot Shortcuts", "Council, atlas, adoption, and receipt surfaces.", 0, y, width, 214, "expanded", "tools.lootcouncilv2")
        addRaidLeadPanelRows(leftPanel, lootShortcutRows, leftY, width, 3)
        y = y - 236
    elseif section == "review" then
        local autopsyRows = self.GetBossPullAutopsyRows and self:GetBossPullAutopsyRows(encounter, 24) or {}
        local wipeRows = self.GetWipeRootCauseRows and self:GetWipeRootCauseRows(raidId, encounter, 24) or {}
        leftPanel, leftY = addRaidLeadPanel(parent, "Pull Autopsy", "Latest deaths, avoidable hits, and strategy snapshot context.", 0, y, columnWidth, 250, "danger", "tools.pullautopsy", encounter and { encounterId = encounter.id } or nil)
        addRaidLeadPanelRows(leftPanel, autopsyRows, leftY, columnWidth, 4, { label = "No pull autopsy", detail = "Record pull history to analyze recent attempts.", state = "muted", routeId = "tools.pullautopsy", params = encounter and { encounterId = encounter.id } or nil })
        rightPanel, rightY = addRaidLeadPanel(parent, "Wipe Causes", "Root-cause classifier from deaths, avoidable hits, and assignment gaps.", columnWidth + 12, y, columnWidth, 250, "danger", "tools.wipecauses", encounter and { encounterId = encounter.id, raidId = raidId } or (raidId and { raidId = raidId } or nil))
        addRaidLeadPanelRows(rightPanel, wipeRows, rightY, columnWidth, 4, { label = "No wipe causes", detail = "Record failed pulls to classify repeated problems.", state = "muted", routeId = "tools.wipecauses", params = raidId and { raidId = raidId } or nil })
        y = y - 266

        local inboxRows = self.GetRaidReviewInboxRows and self:GetRaidReviewInboxRows(lastSession and lastSession.id, 24) or {}
        local scoreRows = self.GetRaidRecapScorecardRows and self:GetRaidRecapScorecardRows(lastSession and lastSession.id, 24) or {}
        leftPanel, leftY = addRaidLeadPanel(parent, "Review Inbox", "Loot follow-ups, no-loot players, deaths, and adoption gaps.", 0, y, columnWidth, 232, "selected", "tools.reviewinbox")
        addRaidLeadPanelRows(leftPanel, inboxRows, leftY, columnWidth, 4)
        rightPanel, rightY = addRaidLeadPanel(parent, "Scorecard", "Clear time, boss tries, loot, and post-raid recap rows.", columnWidth + 12, y, columnWidth, 232, "expanded", "tools.scorecard", lastSession and { sessionId = lastSession.id } or nil)
        addRaidLeadPanelRows(rightPanel, scoreRows, rightY, columnWidth, 4, { label = "No scorecard", detail = "Record a raid session to populate scorecard rows.", state = "muted", routeId = "memory.sessions" })
        y = y - 248

        local weaknessRows = self.GetProgressionWeaknessRows and self:GetProgressionWeaknessRows(raidId, 24) or {}
        local paceRows = self.GetRaidPaceCoachRows and self:GetRaidPaceCoachRows(lastSession and lastSession.id, 24) or {}
        leftPanel, leftY = addRaidLeadPanel(parent, "Weakness And Pace", "Repeated progression issues plus raid clear pace.", 0, y, width, 214, "danger", "tools.weakness", raidId and { raidId = raidId } or nil)
        local combinedRows = {}
        for _, row in ipairs(weaknessRows) do table.insert(combinedRows, row) end
        for _, row in ipairs(paceRows) do table.insert(combinedRows, row) end
        addRaidLeadPanelRows(leftPanel, combinedRows, leftY, width, 3, { label = "No review signals", detail = "Record pulls, kills, and loot to populate post-raid review.", state = "muted", routeId = "tools.reviewinbox" })
        y = y - 236
    end

    return y
end

function Addon:ShowRaidLeaderConsoleInFrame(options)
    options = options or {}
    local context = resolveRaidLeadContext(self, options)
    local routeParams = raidLeadParams(context.section, context.raidId, context.encounter)
    local frame, parent, y = self:BeginMainTab("raidLead", "Raid Lead", 2200, {
        routeId = "raidLead",
        routeParams = routeParams,
        skipHistory = options.skipHistory,
        replace = options.replace,
    })
    y = self:RenderRaidLeaderDashboardContent(parent, parent._trcContentWidth or 836, y, context)
    frame.scrollChild:SetHeight(math.max(1100, math.abs(y) + 80))
end
