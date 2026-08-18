local ADDON_NAME, ns = ...
local Addon = TbcRaidCoach
local UI = Addon.UI

local tagStates = {
    toxic = "danger",
    avoid = "selected",
    good = "expanded",
    reliable = "expanded",
    note = "muted",
}

local function formatDate(timestamp)
    timestamp = tonumber(timestamp)
    if not timestamp then
        return "unknown"
    end
    if date then
        return date("%Y-%m-%d %H:%M", timestamp)
    end
    return tostring(timestamp)
end

local function formatClock(timestamp)
    local formatted = formatDate(timestamp)
    if formatted == "unknown" then
        return formatted
    end
    return formatted:sub(12)
end

local function formatDuration(seconds)
    seconds = tonumber(seconds)
    if not seconds then
        return "unknown"
    end
    seconds = math.max(0, math.floor(seconds + 0.5))
    local hours = math.floor(seconds / 3600)
    local minutes = math.floor((seconds % 3600) / 60)
    local secs = seconds % 60
    if hours > 0 then
        return string.format("%dh %02dm", hours, minutes)
    elseif minutes > 0 then
        return string.format("%dm %02ds", minutes, secs)
    end
    return tostring(secs) .. "s"
end

local function formatPercent(value)
    value = tonumber(value)
    if not value then
        return "unknown"
    end
    return string.format("%.2f%%", value)
end

local function formatNumber(value)
    value = tonumber(value)
    if not value then
        return "unknown"
    end
    return string.format("%.1f", value)
end

local function formatWhole(value)
    value = tonumber(value)
    if not value then
        return "unknown"
    end
    return tostring(math.floor(value + 0.5))
end

local function gearEnhancementText(item)
    if Addon.FormatGearEnhancementText then
        return Addon:FormatGearEnhancementText(item)
    end
    return ""
end

local fallbackGearSlots = {
    { id = 1, name = "Head" },
    { id = 2, name = "Neck" },
    { id = 3, name = "Shoulder" },
    { id = 15, name = "Back" },
    { id = 5, name = "Chest" },
    { id = 9, name = "Wrist" },
    { id = 10, name = "Hands" },
    { id = 6, name = "Waist" },
    { id = 7, name = "Legs" },
    { id = 8, name = "Feet" },
    { id = 11, name = "Finger 1" },
    { id = 12, name = "Finger 2" },
    { id = 13, name = "Trinket 1" },
    { id = 14, name = "Trinket 2" },
    { id = 16, name = "Main Hand" },
    { id = 17, name = "Off Hand" },
    { id = 18, name = "Ranged" },
}

local gearSlotTextures = {
    [1] = "Interface\\PaperDoll\\UI-PaperDoll-Slot-Head",
    [2] = "Interface\\PaperDoll\\UI-PaperDoll-Slot-Neck",
    [3] = "Interface\\PaperDoll\\UI-PaperDoll-Slot-Shoulder",
    [15] = "Interface\\PaperDoll\\UI-PaperDoll-Slot-Chest",
    [5] = "Interface\\PaperDoll\\UI-PaperDoll-Slot-Chest",
    [9] = "Interface\\PaperDoll\\UI-PaperDoll-Slot-Wrists",
    [10] = "Interface\\PaperDoll\\UI-PaperDoll-Slot-Hands",
    [6] = "Interface\\PaperDoll\\UI-PaperDoll-Slot-Waist",
    [7] = "Interface\\PaperDoll\\UI-PaperDoll-Slot-Legs",
    [8] = "Interface\\PaperDoll\\UI-PaperDoll-Slot-Feet",
    [11] = "Interface\\PaperDoll\\UI-PaperDoll-Slot-Finger",
    [12] = "Interface\\PaperDoll\\UI-PaperDoll-Slot-Finger",
    [13] = "Interface\\PaperDoll\\UI-PaperDoll-Slot-Trinket",
    [14] = "Interface\\PaperDoll\\UI-PaperDoll-Slot-Trinket",
    [16] = "Interface\\PaperDoll\\UI-PaperDoll-Slot-MainHand",
    [17] = "Interface\\PaperDoll\\UI-PaperDoll-Slot-SecondaryHand",
    [18] = "Interface\\PaperDoll\\UI-PaperDoll-Slot-Ranged",
}

local function getGearSlots()
    if Addon.GetRaidMemoryGearSlots then
        return Addon:GetRaidMemoryGearSlots()
    end
    return fallbackGearSlots
end

local function gearStatus(item, missing)
    if not item then
        return "No item", "muted", "No gear item was captured for this equipment slot."
    end

    local gemCount = item.gemIds and #item.gemIds or 0
    if missing then
        return "No enchant", "danger", "This enchantable slot has no enchant in the latest snapshot."
    elseif item.enchantId and gemCount > 0 then
        return "Ench+Gems", "expanded", "Enchant and gems were captured on this item."
    elseif item.enchantId then
        return "Enchant", "expanded", "Enchant captured on this item."
    elseif gemCount > 0 then
        return tostring(gemCount) .. " gem(s)", "expanded", "Gem data captured on this item."
    end
    return "Equipped", "muted", "No enchant or gem data was captured for this item."
end

local function gearTooltipLines(slot, item, gear, missing, statusHelp)
    local lines = {
        { text = "Slot: " .. tostring(slot.name or slot.id), color = UI.Theme.gold },
        { text = "Captured: " .. formatDate(gear and gear.capturedAt) .. " / " .. tostring(gear and gear.instanceName or "Unknown raid"), color = UI.Theme.arcane },
    }
    if item then
        local enhancements = gearEnhancementText(item)
        if enhancements ~= "" then
            table.insert(lines, { text = enhancements, color = UI.Theme.textMuted })
        end
        if missing then
            table.insert(lines, { text = "Gear check: likely missing enchant.", color = UI.Theme.ember })
        end
    end
    if statusHelp and statusHelp ~= "" then
        table.insert(lines, { text = statusHelp, color = UI.Theme.textMuted })
    end
    return lines
end

local function namesLine(players, limit)
    local names = {}
    for index, player in ipairs(players or {}) do
        if limit and index > limit then
            table.insert(names, "+" .. tostring(#players - limit) .. " more")
            break
        end
        table.insert(names, tostring(player.displayName or player.name or player.playerName or player.playerKey or "Unknown"))
    end
    if #names == 0 then
        return "None"
    end
    return table.concat(names, ", ")
end

local function addLine(parent, text, y, font, color, width)
    local line = UI.Track(parent, UI.CreateText(parent, tostring(text or ""), font or "GameFontHighlightSmall", width or 590, "LEFT"))
    line:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
    if color then
        line:SetTextColor(color.r, color.g, color.b, color.a or 1)
    end
    return y - math.max(20, line:GetStringHeight() + 6)
end

local function addHeader(parent, text, y)
    return addLine(parent, text, y, "GameFontNormal", UI.Theme.gold)
end

local function addButton(parent, label, x, y, width, onClick, state)
    local button = UI.Track(parent, UI.CreateButton(nil, parent, label, width or 104, 24))
    button:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    if state then
        UI.SetButtonAccent(button, state)
    end
    button:SetScript("OnClick", onClick)
    return button
end

local function addWrappedButton(parent, label, x, y, width, onClick, state)
    width = width or 104
    if x > 0 and x + width > 590 then
        x = 0
        y = y - 30
    end
    addButton(parent, label, x, y, width, onClick, state)
    return x + width + 8, y
end

local function setClassColor(text, classFile)
    local hex = Addon:GetRaidMemoryClassColor(classFile)
    local r = tonumber(hex:sub(1, 2), 16) or 255
    local g = tonumber(hex:sub(3, 4), 16) or 255
    local b = tonumber(hex:sub(5, 6), 16) or 255
    text:SetTextColor(r / 255, g / 255, b / 255, 1)
end

local function tagLabel(player)
    local labels = Addon:GetRaidMemoryTagLabels()
    return player and player.tag and (labels[player.tag] or player.tag) or "None"
end

local function applyManualTag(playerInput, noteInput, tag)
    local playerName = playerInput:GetText()
    local note = noteInput:GetText()
    local ok, message = Addon:SetRaidMemoryTag(playerName, tag, note)
    Addon:Print(message)
    if ok then
        Addon:NavigateToRoute("memory.home", nil, { replace = true })
    end
end

local function refreshCurrentMemoryRoute()
    local routeId = Addon:GetCurrentRouteId() or "memory.home"
    local params = Addon:GetCurrentRouteParams()
    if routeId:find("^memory%.") then
        Addon:NavigateToRoute(routeId, params, { replace = true })
    else
        Addon:NavigateToRoute("memory.home", nil, { replace = true })
    end
end

local function memoryRouteOptions(defaultRouteId, options, params)
    options = options or {}
    return {
        routeId = options.routeId or defaultRouteId,
        routeParams = options.routeParams or params,
        skipHistory = options.skipHistory,
        replace = options.replace,
    }
end

local function addMemoryTabs(parent, y, selectedRouteId)
    local selected = selectedRouteId or Addon:GetCurrentRouteId() or "memory.home"
    if selected == "memory.intel" or selected == "memory.warnings" or selected == "memory.attendance" then
        selected = "memory.home"
    elseif selected == "memory.session" or selected == "memory.raidrosters" or selected == "memory.wipereport" or selected == "memory.pullreport" then
        selected = "memory.sessions"
    elseif selected == "memory.player" then
        selected = "memory.players"
    elseif selected == "memory.council" or selected == "memory.wishlist" then
        selected = "memory.loot"
    end
    return Addon:AddRouteTabs(parent, y, {
        { key = "dashboard", label = "Dashboard", routeId = "memory.home", width = 112, tooltip = "Live memory status, latest raid, warnings, loot pressure, and attention queue." },
        { key = "raids", label = "Raids", routeId = "memory.sessions", width = 84, tooltip = "Recorded raid browser and raid review details." },
        { key = "players", label = "Players", routeId = "memory.players", width = 94, tooltip = "Raider directory, profiles, attendance, gear, rolls, and tags." },
        { key = "loot", label = "Loot", routeId = "memory.loot", width = 76, tooltip = "Loot archive, council rows, wishlist, and expected versus actual drop rates." },
        { key = "reports", label = "Reports", routeId = "memory.export", width = 92, tooltip = "Copy-ready Discord, CSV, attendance, loot, and officer reports." },
    }, selected)
end

local function addTagButtons(parent, playerName, noteInput, x, y)
    local tags = {
        { "Toxic", "toxic", 64 },
        { "Avoid", "avoid", 60 },
        { "Good", "good", 58 },
        { "Clear", "clear", 58 },
    }
    for _, tag in ipairs(tags) do
        local label = tag[1]
        local key = tag[2]
        local width = tag[3]
        local button = UI.CreateButton(nil, parent, label, width, 22)
        button:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
        UI.SetButtonAccent(button, tagStates[key] or (key == "clear" and "muted" or nil))
        button:SetScript("OnClick", function()
            local note = noteInput and noteInput:GetText() or nil
            local ok, message = Addon:SetRaidMemoryTag(playerName, key, note)
            Addon:Print(message)
            if ok then
                refreshCurrentMemoryRoute()
            end
        end)
        x = x + width + 6
    end
    return x
end

local function addManualTagControls(parent, y)
    y = addHeader(parent, "Manual Player Tag", y)
    local playerInput = UI.Track(parent, CreateFrame("EditBox", nil, parent, "InputBoxTemplate"))
    playerInput:SetSize(156, 24)
    playerInput:SetAutoFocus(false)
    playerInput:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)

    local noteInput = UI.Track(parent, CreateFrame("EditBox", nil, parent, "InputBoxTemplate"))
    noteInput:SetSize(250, 24)
    noteInput:SetAutoFocus(false)
    noteInput:SetPoint("LEFT", playerInput, "RIGHT", 10, 0)

    local hint = UI.Track(parent, UI.CreateText(parent, "Player", "GameFontDisableSmall", 70, "LEFT"))
    hint:SetPoint("BOTTOMLEFT", playerInput, "TOPLEFT", 2, 2)
    local noteHint = UI.Track(parent, UI.CreateText(parent, "Private note", "GameFontDisableSmall", 110, "LEFT"))
    noteHint:SetPoint("BOTTOMLEFT", noteInput, "TOPLEFT", 2, 2)

    local x = 0
    y = y - 34
    x, y = addWrappedButton(parent, "Mark Toxic", x, y, 98, function()
        applyManualTag(playerInput, noteInput, "toxic")
    end, "danger")
    x, y = addWrappedButton(parent, "Mark Avoid", x, y, 94, function()
        applyManualTag(playerInput, noteInput, "avoid")
    end, "selected")
    x, y = addWrappedButton(parent, "Mark Good", x, y, 90, function()
        applyManualTag(playerInput, noteInput, "good")
    end, "expanded")
    x, y = addWrappedButton(parent, "Reliable", x, y, 86, function()
        applyManualTag(playerInput, noteInput, "reliable")
    end, "expanded")
    x, y = addWrappedButton(parent, "Clear Tag", x, y, 86, function()
        applyManualTag(playerInput, noteInput, "clear")
    end, "muted")
    return y - 44, noteInput
end

local function addWishlistPresetControls(parent, y)
    y = addHeader(parent, "Wishlist / BiS Presets", y)
    local presetInput = UI.Track(parent, CreateFrame("EditBox", nil, parent, "InputBoxTemplate"))
    presetInput:SetSize(170, 24)
    presetInput:SetAutoFocus(false)
    presetInput:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)

    local sourceInput = UI.Track(parent, CreateFrame("EditBox", nil, parent, "InputBoxTemplate"))
    sourceInput:SetSize(150, 24)
    sourceInput:SetAutoFocus(false)
    sourceInput:SetPoint("LEFT", presetInput, "RIGHT", 12, 0)

    local targetInput = UI.Track(parent, CreateFrame("EditBox", nil, parent, "InputBoxTemplate"))
    targetInput:SetSize(150, 24)
    targetInput:SetAutoFocus(false)
    targetInput:SetPoint("LEFT", sourceInput, "RIGHT", 12, 0)

    local presetHint = UI.Track(parent, UI.CreateText(parent, "Preset name", "GameFontDisableSmall", 100, "LEFT"))
    presetHint:SetPoint("BOTTOMLEFT", presetInput, "TOPLEFT", 2, 2)
    local sourceHint = UI.Track(parent, UI.CreateText(parent, "Save from player", "GameFontDisableSmall", 120, "LEFT"))
    sourceHint:SetPoint("BOTTOMLEFT", sourceInput, "TOPLEFT", 2, 2)
    local targetHint = UI.Track(parent, UI.CreateText(parent, "Apply to player", "GameFontDisableSmall", 120, "LEFT"))
    targetHint:SetPoint("BOTTOMLEFT", targetInput, "TOPLEFT", 2, 2)

    local x = 0
    y = y - 34
    x, y = addWrappedButton(parent, "Save Preset", x, y, 106, function()
        local ok, message = Addon:SaveRaidMemoryWishlistPreset(presetInput:GetText(), sourceInput:GetText())
        Addon:Print(message)
        if ok then
            Addon:NavigateToRoute("memory.loot", { section = "wishlist" }, { replace = true })
        end
    end, "expanded")
    x, y = addWrappedButton(parent, "Apply Preset", x, y, 112, function()
        local ok, message = Addon:ApplyRaidMemoryWishlistPreset(presetInput:GetText(), targetInput:GetText())
        Addon:Print(message)
        if ok then
            Addon:NavigateToRoute("memory.loot", { section = "wishlist" }, { replace = true })
        end
    end, "selected")
    x, y = addWrappedButton(parent, "Delete Preset", x, y, 112, function()
        local ok, message = Addon:DeleteRaidMemoryWishlistPreset(presetInput:GetText())
        Addon:Print(message)
        if ok then
            Addon:NavigateToRoute("memory.loot", { section = "wishlist" }, { replace = true })
        end
    end, "danger")

    y = y - 40
    local presets = Addon.GetRaidMemoryWishlistPresetRows and Addon:GetRaidMemoryWishlistPresetRows(12) or {}
    if #presets == 0 then
        y = addLine(parent, "No presets saved yet. Save a player's wishlist as a reusable BiS preset.", y, "GameFontHighlightSmall", UI.Theme.textMuted)
    else
        for _, preset in ipairs(presets) do
            local firstItems = {}
            for index, item in ipairs(preset.items or {}) do
                if index > 4 then
                    table.insert(firstItems, "+" .. tostring(#preset.items - 4) .. " more")
                    break
                end
                table.insert(firstItems, tostring(item.itemLink or item.itemName or item.itemId))
            end
            local card = UI.Track(parent, UI.CreateCard(nil, parent, 590, 62, nil, "selected"))
            card:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
            local title = UI.CreateText(card, tostring(preset.name or preset.key), "GameFontNormal", 250, "LEFT")
            title:SetPoint("TOPLEFT", card, "TOPLEFT", 14, -10)
            title:SetTextColor(UI.Theme.gold.r, UI.Theme.gold.g, UI.Theme.gold.b, 1)
            local meta = UI.CreateText(card, tostring(#(preset.items or {})) .. " item(s) / source " .. tostring(preset.sourcePlayer or "unknown") .. " / " .. formatDate(preset.updatedAt), "GameFontHighlightSmall", 300, "RIGHT")
            meta:SetPoint("TOPRIGHT", card, "TOPRIGHT", -14, -12)
            meta:SetTextColor(UI.Theme.arcane.r, UI.Theme.arcane.g, UI.Theme.arcane.b, 1)
            local details = UI.CreateText(card, table.concat(firstItems, ", "), "GameFontHighlightSmall", 540, "LEFT")
            details:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -8)
            details:SetTextColor(UI.Theme.text.r, UI.Theme.text.g, UI.Theme.text.b, 1)
            y = y - 72
        end
    end
    return y - 8
end

local function addSessionSummary(parent, y)
    local session = Addon:GetLastRaidMemorySession()
    y = addHeader(parent, "Session", y)
    if not session then
        y = addLine(parent, "No raid session tracked yet. Join a raid or press Scan Now.", y, "GameFontHighlightSmall", UI.Theme.textMuted)
        return y - 8
    end
    y = addLine(parent, tostring(session.instanceName or "Unknown raid") .. " / players " .. tostring(#(session.playerOrder or {})) .. " / loot " .. tostring(#(session.lootOrder or {})), y, "GameFontHighlightSmall", UI.Theme.arcane)
    if session.endedAt then
        y = addLine(parent, "Ended session. Scan Now starts a new one when you are grouped.", y, "GameFontDisableSmall", UI.Theme.textMuted)
    end
    return y - 8
end

local function addTaggedCurrent(parent, y, roster, title)
    y = addHeader(parent, title or "Tagged In Current Raid", y)
    local count = 0
    for _, entry in ipairs(roster or {}) do
        local player = Addon:GetRaidMemoryPlayer(entry.name)
        if player and player.tag then
            count = count + 1
            local line = tagLabel(player) .. ": " .. tostring(player.name)
            if player.note and player.note ~= "" then
                line = line .. " - " .. player.note
            end
            y = addLine(parent, line, y, "GameFontHighlightSmall", tagStates[player.tag] == "danger" and UI.Theme.ember or UI.Theme.gold)
        end
    end
    if count == 0 then
        y = addLine(parent, "No tagged players found in this roster.", y, "GameFontHighlightSmall", UI.Theme.textMuted)
    end
    return y - 8
end

local function addRoster(parent, y, roster, noteInput, title, emptyText, session)
    y = addHeader(parent, title or "Current Raid Roster", y)
    if not roster or #roster == 0 then
        y = addLine(parent, emptyText or "No raid roster available yet.", y, "GameFontHighlightSmall", UI.Theme.textMuted)
        return y - 8
    end

    for _, entry in ipairs(roster) do
        local player = Addon:GetRaidMemoryPlayer(entry.name)
        local state = player and player.tag and (tagStates[player.tag] or "muted") or nil
        local lootEntries = {}
        local lootCount = entry.sessionLootCount
        if session and Addon.GetRaidMemoryPlayerLoot then
            local sessionLoot = Addon:GetRaidMemoryPlayerLoot(entry.name, nil, session)
            lootCount = lootCount or #sessionLoot
            for index = 1, math.min(2, #sessionLoot) do
                table.insert(lootEntries, sessionLoot[index])
            end
        elseif Addon.GetRaidMemoryPlayerLoot then
            lootEntries = Addon:GetRaidMemoryPlayerLoot(entry.name, 2)
        end
        local cardHeight = #lootEntries > 0 and 84 or 62
        local card = UI.Track(parent, UI.CreateCard(nil, parent, 590, cardHeight, nil, state))
        card:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
        card:EnableMouse(true)
        card:SetScript("OnMouseUp", function(_, button)
            if button == "LeftButton" and Addon.ShowRaidMemoryPlayerProfile then
                Addon:NavigateToRoute("memory.player", { playerName = entry.name })
            end
        end)
        UI.AddTooltip(card, tostring(entry.name), "Open player profile.")

        local name = UI.CreateText(card, tostring(entry.name), "GameFontNormal", 190, "LEFT")
        name:SetPoint("TOPLEFT", card, "TOPLEFT", 14, -12)
        setClassColor(name, entry.classFile or (player and player.classFile))

        lootCount = lootCount or entry.lootCount or (player and player.lootCount) or 0
        local lootText = "Raid loot: " .. tostring(lootCount)
        if player and player.lootCount and player.lootCount ~= lootCount then
            lootText = lootText .. " / total " .. tostring(player.lootCount)
        end
        local tagText = tagLabel(player)
        local details = UI.CreateText(card, tagText .. " / " .. lootText, "GameFontHighlightSmall", 188, "LEFT")
        details:SetPoint("TOPLEFT", name, "BOTTOMLEFT", 0, -4)
        details:SetTextColor(UI.Theme.textMuted.r, UI.Theme.textMuted.g, UI.Theme.textMuted.b, 1)

        addTagButtons(card, entry.name, noteInput, 222, -12)
        if #lootEntries > 0 then
            local lootNames = {}
            for _, loot in ipairs(lootEntries) do
                table.insert(lootNames, tostring(loot.itemName or loot.itemLink or "Unknown item"))
            end
            local moreLoot = lootCount > #lootEntries and (" +" .. tostring(lootCount - #lootEntries) .. " more") or ""
            local lootLine = UI.CreateText(card, "Items: " .. table.concat(lootNames, ", ") .. moreLoot, "GameFontHighlightSmall", 542, "LEFT")
            lootLine:SetPoint("TOPLEFT", details, "BOTTOMLEFT", 0, -6)
            lootLine:SetTextColor(UI.Theme.text.r, UI.Theme.text.g, UI.Theme.text.b, 1)
        end
        y = y - cardHeight - 10
    end
    return y - 4
end

local function addLoot(parent, y)
    y = addHeader(parent, "Loot This Session", y)
    local session = Addon.GetLastRaidMemorySession and Addon:GetLastRaidMemorySession() or nil
    local entries = session and Addon.GetRaidMemorySessionLootEntries and Addon:GetRaidMemorySessionLootEntries(session, 14) or {}
    if #entries == 0 then
        for _, line in ipairs(Addon:GetRaidMemoryLootLines(14)) do
            y = addLine(parent, line, y, "GameFontHighlightSmall", UI.Theme.text)
        end
        return y - 8
    end
    for _, entry in ipairs(entries) do
        local card = UI.Track(parent, UI.CreateCard(nil, parent, 590, 72, nil, "selected"))
        card:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
        card:EnableMouse(true)
        card:SetScript("OnMouseUp", function(_, button)
            if button == "LeftButton" then
                Addon:NavigateToRoute("tools.lootdecision", { itemId = entry.itemId, itemValue = entry.itemLink or entry.itemId })
            end
        end)
        local icon = UI.Track(card, UI.CreateLootItemButton(nil, card, {
            itemId = entry.itemId,
            itemLink = entry.itemLink,
            itemName = entry.itemName,
        }, 44))
        icon:SetPoint("TOPLEFT", card, "TOPLEFT", 14, -14)
        local title = UI.CreateText(card, tostring(entry.itemLink or entry.itemName or entry.itemId or "Unknown item"), "GameFontNormal", 500, "LEFT")
        title:SetPoint("TOPLEFT", card, "TOPLEFT", 70, -10)
        title:SetTextColor(UI.Theme.gold.r, UI.Theme.gold.g, UI.Theme.gold.b, 1)
        local boss = entry.bossName and (" / " .. tostring(entry.bossName)) or ""
        local cost = entry.cost and (" / cost " .. tostring(entry.cost)) or ""
        local detail = UI.CreateText(card, tostring(entry.playerName or "Unknown") .. boss .. cost .. " / hover icon for item details", "GameFontHighlightSmall", 500, "LEFT")
        detail:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -7)
        detail:SetTextColor(UI.Theme.textMuted.r, UI.Theme.textMuted.g, UI.Theme.textMuted.b, 1)
        y = y - 82
    end
    return y - 8
end

local function addLootRngSnapshot(parent, y, session)
    y = addHeader(parent, "Loot RNG Snapshot", y)
    if not Addon.GetLootRngComparisonRows then
        y = addLine(parent, "Loot RNG comparison is not loaded.", y, "GameFontHighlightSmall", UI.Theme.textMuted)
        return y - 8
    end

    local rows = Addon:GetLootRngComparisonRows(10, nil, session and session.raidId or nil)
    if #rows == 0 then
        y = addLine(parent, "No recorded boss kills with matched drop-rate stats yet. Kill bosses with Raid Memory loaded to start actual rates.", y, "GameFontHighlightSmall", UI.Theme.textMuted)
        return y - 8
    end

    for _, row in ipairs(rows) do
        local stats = row.stats or {}
        local state = "muted"
        local delta = tonumber(stats.delta)
        if delta and delta > 0.01 then
            state = "expanded"
        elseif delta and delta < -0.01 then
            state = "danger"
        end

        local card = UI.Track(parent, UI.CreateCard(nil, parent, 590, 62, nil, state))
        card:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)

        local item = UI.CreateText(card, tostring(row.itemName or ("item " .. tostring(row.itemId))), "GameFontNormal", 248, "LEFT")
        item:SetPoint("TOPLEFT", card, "TOPLEFT", 14, -10)
        item:SetTextColor(UI.Theme.gold.r, UI.Theme.gold.g, UI.Theme.gold.b, 1)

        local bossName = row.source and (row.source.sourceName or row.source.statisticBossName) or "Unknown boss"
        local boss = UI.CreateText(card, tostring(bossName), "GameFontHighlightSmall", 270, "RIGHT")
        boss:SetPoint("TOPRIGHT", card, "TOPRIGHT", -14, -12)
        boss:SetTextColor(UI.Theme.arcane.r, UI.Theme.arcane.g, UI.Theme.arcane.b, 1)

        local expected = UI.CreateText(card, "Expected: " .. formatPercent(stats.expectedRate), "GameFontHighlightSmall", 180, "LEFT")
        expected:SetPoint("TOPLEFT", item, "BOTTOMLEFT", 0, -8)
        expected:SetTextColor(UI.Theme.textMuted.r, UI.Theme.textMuted.g, UI.Theme.textMuted.b, 1)

        local actualText = "Your raids: " .. tostring(stats.dropCount or 0) .. "/" .. tostring(stats.killCount or 0) .. " = " .. formatPercent(stats.actualRate)
        local actual = UI.CreateText(card, actualText, "GameFontHighlightSmall", 210, "LEFT")
        actual:SetPoint("LEFT", expected, "RIGHT", 10, 0)
        actual:SetTextColor(UI.Theme.text.r, UI.Theme.text.g, UI.Theme.text.b, 1)

        local deltaText = delta and ((delta >= 0 and "+" or "") .. formatPercent(delta)) or "unknown"
        local deltaLine = UI.CreateText(card, deltaText, "GameFontHighlightSmall", 110, "RIGHT")
        deltaLine:SetPoint("TOPRIGHT", card, "TOPRIGHT", -14, -38)
        local color = state == "danger" and UI.Theme.ember or (state == "expanded" and UI.Theme.fel or UI.Theme.textMuted)
        deltaLine:SetTextColor(color.r, color.g, color.b, 1)

        y = y - 72
    end
    return y - 8
end

local function addOfficerNoteControls(parent, y, session)
    y = addHeader(parent, "Officer Note", y)
    local input = UI.Track(parent, CreateFrame("EditBox", nil, parent, "InputBoxTemplate"))
    input:SetSize(450, 24)
    input:SetAutoFocus(false)
    input:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
    input:SetText(session.officerNote or "")

    local save = UI.Track(parent, UI.CreateButton(nil, parent, "Save Note", 102, 24))
    save:SetPoint("LEFT", input, "RIGHT", 12, 0)
    UI.SetButtonAccent(save, "selected")
    save:SetScript("OnClick", function()
        local ok, message = Addon:SetRaidMemorySessionNote(session.id, input:GetText())
        Addon:Print(message)
        if ok then
            Addon:NavigateToRoute("memory.session", { sessionId = session.id }, { replace = true })
        end
    end)
    return y - 42
end

local function addTaggedHistory(parent, y)
    y = addHeader(parent, "Tagged Player History", y)
    local tagged = Addon:GetRaidMemoryTaggedPlayers()
    if #tagged == 0 then
        y = addLine(parent, "No private player tags saved yet.", y, "GameFontHighlightSmall", UI.Theme.textMuted)
        return y
    end

    for index, player in ipairs(tagged) do
        if index > 16 then
            y = addLine(parent, "+" .. tostring(#tagged - 16) .. " more tagged players.", y, "GameFontDisableSmall", UI.Theme.textMuted)
            break
        end
        local text = tagLabel(player) .. ": " .. tostring(player.name)
        if player.note and player.note ~= "" then
            text = text .. " - " .. player.note
        end
        y = addLine(parent, text, y, "GameFontHighlightSmall", tagStates[player.tag] == "danger" and UI.Theme.ember or UI.Theme.text)
    end
    return y
end

local function memoryWidth(parent)
    return parent._trcContentWidth or 836
end

local function memoryTrim(text, limit)
    text = tostring(text or "")
    limit = limit or 42
    if text:len() <= limit then
        return text
    end
    return text:sub(1, math.max(1, limit - 3)) .. "..."
end

local function memoryMergeParams(base, extra)
    local result = {}
    for key, value in pairs(base or {}) do
        result[key] = value
    end
    for key, value in pairs(extra or {}) do
        result[key] = value
    end
    return result
end

local function memoryProgressColor(value)
    value = tonumber(value) or 0
    if value >= 0.8 then
        return UI.Theme.fel
    elseif value >= 0.45 then
        return UI.Theme.gold
    end
    return UI.Theme.ember
end

local function addMemoryInfo(parent, owner, title, body)
    if not UI.CreateInfoIcon then
        return nil
    end
    local info = UI.Track(parent, UI.CreateInfoIcon(nil, owner, title, body))
    info:SetPoint("TOPRIGHT", owner, "TOPRIGHT", -9, -8)
    return info
end

local function addMemoryHero(parent, title, detail, y, options)
    options = options or {}
    local width = memoryWidth(parent)
    local height = options.height or 138
    local hero = UI.Track(parent, UI.CreateCard(nil, parent, width, height, nil, options.state or "selected"))
    hero:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)

    if options.texture then
        local texture = hero:CreateTexture(nil, "BACKGROUND")
        texture:SetPoint("TOPRIGHT", hero, "TOPRIGHT", -6, -6)
        texture:SetPoint("BOTTOMRIGHT", hero, "BOTTOMRIGHT", -6, 6)
        texture:SetWidth(math.min(240, math.floor(width * 0.34)))
        texture:SetTexture(options.texture)
        texture:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        texture:SetAlpha(options.textureAlpha or 0.18)
        texture:SetBlendMode("ADD")
    end

    local eyebrow = UI.CreateText(hero, tostring(options.eyebrow or "Raid Memory"), "GameFontDisableSmall", width - 36, "LEFT")
    eyebrow:SetPoint("TOPLEFT", hero, "TOPLEFT", 16, -12)
    eyebrow:SetTextColor(UI.Theme.arcane.r, UI.Theme.arcane.g, UI.Theme.arcane.b, 1)

    local heading = UI.CreateText(hero, tostring(title or ""), "GameFontNormalLarge", width - 36, "LEFT")
    heading:SetPoint("TOPLEFT", eyebrow, "BOTTOMLEFT", 0, -6)
    heading:SetTextColor(UI.Theme.gold.r, UI.Theme.gold.g, UI.Theme.gold.b, 1)

    local body = UI.CreateText(hero, tostring(detail or ""), "GameFontHighlightSmall", width - 250, "LEFT")
    body:SetPoint("TOPLEFT", heading, "BOTTOMLEFT", 0, -8)
    body:SetTextColor(UI.Theme.text.r, UI.Theme.text.g, UI.Theme.text.b, 1)

    local x = 16
    local badgeY = -104
    for _, badge in ipairs(options.badges or {}) do
        local badgeWidth = badge.width or math.max(76, math.min(136, tostring(badge.label or ""):len() * 7 + 22))
        if x + badgeWidth > width - 22 then
            x = 16
            badgeY = badgeY - 22
        end
        local badgeFrame = UI.Track(hero, UI.CreateBadge(hero, tostring(badge.label or ""), badgeWidth, badge.state or "muted"))
        badgeFrame:SetPoint("TOPLEFT", hero, "TOPLEFT", x, badgeY)
        if badge.detail then
            UI.AddTooltip(badgeFrame, badge.label, badge.detail)
        end
        x = x + badgeWidth + 8
    end

    if options.primaryLabel and options.primaryRoute then
        local button = UI.Track(hero, UI.CreateButton(nil, hero, options.primaryLabel, options.primaryWidth or 116, 24))
        button:SetPoint("BOTTOMRIGHT", hero, "BOTTOMRIGHT", -14, 14)
        UI.SetButtonAccent(button, options.primaryState or "selected")
        button:SetScript("OnClick", function()
            Addon:NavigateToRoute(options.primaryRoute, options.primaryParams)
        end)
    end
    addMemoryInfo(parent, hero, options.infoTitle or title, options.infoBody or detail)
    return y - height - 12
end

local function addMemoryMetricCard(parent, label, value, detail, x, y, width, state, progress, routeId, params)
    local card = UI.Track(parent, UI.CreateCard(nil, parent, width or 150, 72, nil, state))
    card:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    if routeId then
        card:EnableMouse(true)
        card:SetScript("OnMouseUp", function(_, button)
            if button == "LeftButton" then
                Addon:NavigateToRoute(routeId, params)
            end
        end)
    end

    local valueText = UI.CreateText(card, tostring(value or "0"), "GameFontNormalLarge", (width or 150) - 42, "LEFT")
    valueText:SetPoint("TOPLEFT", card, "TOPLEFT", 12, -9)
    valueText:SetTextColor(UI.Theme.gold.r, UI.Theme.gold.g, UI.Theme.gold.b, 1)

    local labelText = UI.CreateText(card, tostring(label or ""), "GameFontHighlightSmall", (width or 150) - 24, "LEFT")
    labelText:SetPoint("TOPLEFT", valueText, "BOTTOMLEFT", 0, -4)
    labelText:SetTextColor(UI.Theme.text.r, UI.Theme.text.g, UI.Theme.text.b, 1)

    if progress then
        local bar = UI.Track(card, UI.CreateProgressBar(nil, card, (width or 150) - 24, 8))
        bar:SetPoint("BOTTOMLEFT", card, "BOTTOMLEFT", 12, 8)
        bar:SetProgress(progress, memoryProgressColor(progress))
    end
    if detail and detail ~= "" then
        addMemoryInfo(parent, card, label, tostring(detail) .. (routeId and "\nClick to open." or ""))
    end
    return card
end

local function addMemoryMetricRow(parent, y, metrics)
    local width = memoryWidth(parent)
    local count = math.max(1, #(metrics or {}))
    local gap = 10
    local cardWidth = math.floor((width - gap * (count - 1)) / count)
    for index, metric in ipairs(metrics or {}) do
        addMemoryMetricCard(parent, metric.label, metric.value, metric.detail, (cardWidth + gap) * (index - 1), y, cardWidth, metric.state, metric.progress, metric.routeId, metric.params)
    end
    return y - 86
end

local function addMemoryActionTiles(parent, y, actions)
    local width = memoryWidth(parent)
    local columns = width >= 800 and 4 or 2
    local gap = 10
    local cardWidth = math.floor((width - gap * (columns - 1)) / columns)
    local cardHeight = 92
    local rowY = y
    local column = 0
    for _, action in ipairs(actions or {}) do
        local card = UI.Track(parent, UI.CreateCard(nil, parent, cardWidth, cardHeight, nil, action.state or "selected"))
        card:SetPoint("TOPLEFT", parent, "TOPLEFT", column * (cardWidth + gap), rowY)
        card:EnableMouse(true)
        card:SetScript("OnMouseUp", function(_, button)
            if button ~= "LeftButton" then
                return
            end
            if action.onClick then
                action.onClick()
            elseif action.routeId then
                Addon:NavigateToRoute(action.routeId, action.params)
            end
        end)

        if action.icon then
            local icon = card:CreateTexture(nil, "ARTWORK")
            icon:SetPoint("TOPLEFT", card, "TOPLEFT", 12, -18)
            icon:SetSize(38, 38)
            icon:SetTexture(action.icon)
            icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
            icon:SetAlpha(0.92)
        end

        local textX = action.icon and 60 or 14
        local title = UI.CreateText(card, tostring(action.label or ""), "GameFontNormal", cardWidth - textX - 28, "LEFT")
        title:SetPoint("TOPLEFT", card, "TOPLEFT", textX, -12)
        title:SetTextColor(UI.Theme.gold.r, UI.Theme.gold.g, UI.Theme.gold.b, 1)

        local detail = UI.CreateText(card, tostring(action.detail or ""), "GameFontHighlightSmall", cardWidth - textX - 18, "LEFT")
        detail:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -7)
        detail:SetTextColor(UI.Theme.textMuted.r, UI.Theme.textMuted.g, UI.Theme.textMuted.b, 1)
        addMemoryInfo(parent, card, action.label, tostring(action.detail or "") .. (action.routeId and "\nClick to open." or ""))

        column = column + 1
        if column >= columns then
            column = 0
            rowY = rowY - cardHeight - gap
        end
    end
    if column > 0 then
        rowY = rowY - cardHeight - gap
    end
    return rowY - 8
end

local function addMemorySectionTabs(parent, y, routeId, selectedSection, sections, params)
    local tabs = {}
    for _, section in ipairs(sections or {}) do
        table.insert(tabs, {
            key = section.key,
            label = section.label,
            routeId = routeId,
            params = memoryMergeParams(params, { section = section.key }),
            width = section.width,
            state = section.state,
            tooltip = section.detail,
        })
    end
    return Addon:AddRouteTabs(parent, y, tabs, routeId, selectedSection)
end

local function addMemoryRoutedCard(parent, y, label, detail, state, routeId, params, options)
    options = options or {}
    local width = memoryWidth(parent)
    local height = options.height or 66
    local card = UI.Track(parent, UI.CreateCard(nil, parent, width, height, nil, state))
    card:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
    if routeId then
        card:EnableMouse(true)
        card:SetScript("OnMouseUp", function(_, button)
            if button == "LeftButton" then
                Addon:NavigateToRoute(routeId, params)
            end
        end)
    end

    if options.icon then
        local icon = card:CreateTexture(nil, "ARTWORK")
        icon:SetPoint("TOPLEFT", card, "TOPLEFT", 14, -14)
        icon:SetSize(38, 38)
        icon:SetTexture(options.icon)
        icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    end

    local left = options.icon and 66 or 14
    local title = UI.CreateText(card, tostring(label or ""), "GameFontNormal", width - left - 44, "LEFT")
    title:SetPoint("TOPLEFT", card, "TOPLEFT", left, -10)
    title:SetTextColor(UI.Theme.gold.r, UI.Theme.gold.g, UI.Theme.gold.b, 1)

    local line = UI.CreateText(card, tostring(detail or ""), "GameFontHighlightSmall", width - left - 30, "LEFT")
    line:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -7)
    line:SetTextColor(UI.Theme.textMuted.r, UI.Theme.textMuted.g, UI.Theme.textMuted.b, 1)
    addMemoryInfo(parent, card, label, tostring(detail or "") .. (routeId and "\nClick to open." or ""))
    return y - height - 10
end

local function addMemorySessionCard(parent, y, session, options)
    options = options or {}
    local summary = Addon:GetRaidMemorySessionSummary(session)
    if not summary then
        return y
    end
    local raid = summary.raidId and Addon.raids and Addon.raids[summary.raidId] or nil
    local state = not session.endedAt and "selected" or ((summary.bossKills or 0) > 0 and "expanded" or "muted")
    local detail = "Bosses " .. tostring(summary.bossKills or 0)
        .. " / tries " .. tostring(summary.attempts or 0)
        .. " / players " .. tostring(summary.playerCount or 0)
        .. " / epics " .. tostring(summary.lootCount or 0)
    if summary.clearDuration then
        detail = detail .. " / clear " .. formatDuration(summary.clearDuration)
    end
    if not session.endedAt then
        detail = detail .. " / live"
    end
    return addMemoryRoutedCard(parent, y, formatDate(summary.startedAt) .. " - " .. tostring(summary.instanceName or "Unknown raid"), detail, state, options.routeId or "memory.session", memoryMergeParams(options.params, { sessionId = session.id }), {
        icon = raid and raid.icon or "Interface\\Icons\\INV_Misc_Book_11",
        height = options.height or 78,
    })
end

local function memoryItemRouteParams(info)
    return {
        itemId = info.itemId,
        itemValue = info.itemLink or info.itemId,
    }
end

local function addMemoryItemCard(parent, y, entry, label, detail, state, routeId, params)
    local width = memoryWidth(parent)
    local card = UI.Track(parent, UI.CreateCard(nil, parent, width, 78, nil, state or "selected"))
    card:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)

    local itemData = {
        itemId = entry and entry.itemId,
        itemLink = entry and entry.itemLink,
        itemName = entry and (entry.itemName or entry.name),
        quality = entry and entry.quality,
        icon = entry and entry.icon,
        routeId = routeId or "tools.lootdecision",
        routeParams = memoryItemRouteParams,
    }
    if UI.BindItemTooltip then
        UI.BindItemTooltip(card, itemData, {
            routeId = routeId or "tools.lootdecision",
            routeParams = memoryItemRouteParams,
        })
    end
    local icon = UI.Track(card, UI.CreateLootItemButton(nil, card, itemData, 46))
    icon:SetPoint("TOPLEFT", card, "TOPLEFT", 14, -16)

    local title = UI.CreateText(card, tostring(label or itemData.itemLink or itemData.itemName or itemData.itemId or "Unknown item"), "GameFontNormal", width - 92, "LEFT")
    title:SetPoint("TOPLEFT", card, "TOPLEFT", 72, -10)
    local visual = UI.GetItemVisualInfo and UI.GetItemVisualInfo(itemData) or nil
    if visual and visual.color then
        title:SetTextColor(visual.color.r, visual.color.g, visual.color.b, visual.color.a or 1)
    else
        title:SetTextColor(UI.Theme.gold.r, UI.Theme.gold.g, UI.Theme.gold.b, 1)
    end

    local line = UI.CreateText(card, tostring(detail or ""), "GameFontHighlightSmall", width - 92, "LEFT")
    line:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -7)
    line:SetTextColor(UI.Theme.textMuted.r, UI.Theme.textMuted.g, UI.Theme.textMuted.b, 1)
    addMemoryInfo(parent, card, label, tostring(detail or "") .. "\nHover the icon for the in-game item tooltip.")
    return y - 88
end

local function addMemoryEmpty(parent, y, label, detail, routeId, params)
    return addMemoryRoutedCard(parent, y, label, detail, "muted", routeId, params, {
        icon = "Interface\\Icons\\INV_Misc_QuestionMark",
    })
end

local function pullReportParams(sessionId, encounterId, pullId)
    local params = { sessionId = sessionId, encounterId = encounterId }
    if pullId then
        params.pullId = pullId
    end
    return params
end

local function wipeReportParams(sessionId, encounterId, pullId)
    return pullReportParams(sessionId, encounterId, pullId)
end

local function bossRowRoute(session, row)
    if row and row.latestKillPullId then
        return "memory.pullreport", pullReportParams(session and session.id, row.encounterId, row.latestKillPullId), "latest kill report"
    elseif row and row.latestWipePullId then
        return "memory.wipereport", wipeReportParams(session and session.id, row.encounterId, row.latestWipePullId), "latest wipe report"
    elseif row and row.encounterId then
        return "boss.guide", { encounterId = row.encounterId, section = "overview" }, "boss guide"
    end
    return nil, nil, nil
end

function Addon:ShowRaidMemoryInFrame(options)
    local frame, parent, y = self:BeginMainTab("memory", "Guild Memory", 2600, memoryRouteOptions("memory.home", options))
    local currentRoster = self:GetCurrentRaidMemoryRoster()
    local session = self:GetLastRaidMemorySession()
    local roster = currentRoster
    local showingSavedRoster = false
    if #roster == 0 and self.GetRaidMemorySessionRoster then
        roster = self:GetRaidMemorySessionRoster()
        showingSavedRoster = #roster > 0
    end
    local sessions = self.GetRaidMemorySessions and self:GetRaidMemorySessions(8) or {}
    local summary = session and self:GetRaidMemorySessionSummary(session) or nil
    local tagged = self.GetRaidMemoryTaggedPlayers and self:GetRaidMemoryTaggedPlayers() or {}
    local warnings = self.GetCurrentRaidWarningRows and self:GetCurrentRaidWarningRows(8) or {}
    local reliabilityRows = self.GetRaidMemoryReliabilityRows and self:GetRaidMemoryReliabilityRows(8) or {}
    local fairnessRows = self.GetRaidMemoryLootFairnessRows and self:GetRaidMemoryLootFairnessRows(8) or {}
    local wishlistRows = self.GetRaidMemoryWishlistRows and self:GetRaidMemoryWishlistRows(8) or {}
    local lootRows = session and self.GetRaidMemorySessionLootEntries and self:GetRaidMemorySessionLootEntries(session, 6) or {}
    local rngRows = self.GetLootRngComparisonRows and self:GetLootRngComparisonRows(8, nil, summary and summary.raidId or nil) or {}

    y = addMemoryTabs(parent, y, "memory.home")

    local heroTitle = "Your TBC raid memory"
    local heroDetail = "One local source of truth for recorded raids, attendance, toxic/avoid tags, Gargul epic awards, wishlists, rolls, and latest known gear."
    local heroState = #warnings > 0 and "danger" or (#currentRoster >= 10 and "selected" or "expanded")
    y = addMemoryHero(parent, heroTitle, heroDetail, y, {
        eyebrow = #currentRoster >= 10 and "Live Raid Memory" or "Officer Memory Dashboard",
        state = heroState,
        texture = "Interface\\Icons\\INV_Misc_Book_11",
        badges = {
            { label = tostring(#currentRoster) .. " live", state = #currentRoster >= 10 and "selected" or "muted", detail = "Current supported raid roster seen by the addon." },
            { label = tostring(#sessions) .. " raids", state = #sessions > 0 and "expanded" or "muted", detail = "Valid 10+ player supported raid sessions stored locally." },
            { label = tostring(#warnings) .. " warnings", state = #warnings > 0 and "danger" or "expanded", detail = "Toxic or avoid tags currently visible in the latest raid roster." },
            { label = tostring(#wishlistRows) .. " wishes", state = #wishlistRows > 0 and "selected" or "muted", detail = "Soft reserves and wishlist rows stored locally." },
        },
        primaryLabel = "Recorded Raids",
        primaryRoute = "memory.sessions",
        primaryState = "selected",
        infoBody = "Memory is private local officer context. It should make raid review, loot, attendance, and player decisions faster without popping combat dialogs.",
    })

    y = addMemoryMetricRow(parent, y, {
        { label = "Live Roster", value = tostring(#currentRoster), detail = "10 or more players creates valid raid memory.", state = #currentRoster >= 10 and "selected" or "muted", routeId = "memory.raidrosters", params = session and { sessionId = session.id } or nil },
        { label = "Latest Clear", value = summary and (summary.clearDuration and formatDuration(summary.clearDuration) or "Open") or "None", detail = summary and tostring(summary.instanceName or "Unknown raid") or "No recorded raid yet.", state = summary and "expanded" or "muted", routeId = summary and "memory.session" or "memory.sessions", params = summary and { sessionId = summary.id } or nil },
        { label = "Epic Loot", value = tostring(summary and summary.lootCount or 0), detail = "Tracked English/Gargul epic awards in the latest raid.", state = summary and summary.lootCount and summary.lootCount > 0 and "selected" or "muted", routeId = "memory.loot" },
        { label = "Tagged", value = tostring(#tagged), detail = "Private toxic, avoid, good, reliable, or note tags.", state = #tagged > 0 and "danger" or "expanded", routeId = "memory.warnings" },
    })

    y = addHeader(parent, "Quick Actions", y)
    y = addMemoryActionTiles(parent, y, {
        {
            label = "Scan Roster",
            detail = "Capture current raid members and surface tagged players.",
            state = "expanded",
            icon = "Interface\\Icons\\INV_Misc_GroupLooking",
            onClick = function()
                Addon:RecordRaidMemoryRoster("manual scan")
                Addon:NavigateToRoute("memory.home", nil, { replace = true })
            end,
        },
        {
            label = "Import Gargul",
            detail = "Pull recent Gargul awards into epic loot memory.",
            state = "selected",
            icon = "Interface\\Icons\\INV_Misc_Coin_01",
            onClick = function()
                local _, message = Addon:ImportRecentGargulAwards(12)
                Addon:Print(message)
                Addon:NavigateToRoute("memory.home", nil, { replace = true })
            end,
        },
        { label = "Player Directory", detail = "Search raiders, tags, attendance, gear, loot, and rolls.", routeId = "memory.players", state = "selected", icon = "Interface\\Icons\\INV_Misc_Note_05" },
        { label = "Loot Memory", detail = "Icons, winners, wishlist pressure, and expected vs actual drop rates.", routeId = "memory.loot", state = "selected", icon = "Interface\\Icons\\INV_Box_01" },
        { label = "Attendance", detail = "Calendar cards and attendance matrix.", routeId = "memory.attendance", state = "expanded", icon = "Interface\\Icons\\INV_Misc_Hourglass_01" },
        { label = "Warnings", detail = "Risk board for toxic, avoid, watch, reliable, and note tags.", routeId = "memory.warnings", state = #warnings > 0 and "danger" or "expanded", icon = "Interface\\Icons\\Spell_Shadow_MindSteal" },
        { label = "Reports", detail = "Copy-ready Discord, CSV, attendance, loot, and officer reports.", routeId = "memory.export", params = session and { sessionId = session.id } or nil, state = "expanded", icon = "Interface\\Icons\\INV_Scroll_03" },
        {
            label = "End Session",
            detail = "Close the active raid memory session when testing or after raid.",
            state = "muted",
            icon = "Interface\\Icons\\Spell_Holy_BorrowedTime",
            onClick = function()
                if Addon:EndRaidMemorySession() then
                    Addon:Print("Raid Memory session ended.")
                else
                    Addon:Print("No active Raid Memory session.")
                end
                Addon:NavigateToRoute("memory.home", nil, { replace = true })
            end,
        },
    })

    y = addHeader(parent, "Needs Attention", y)
    local attentionCount = 0
    for _, row in ipairs(warnings) do
        attentionCount = attentionCount + 1
        y = addMemoryRoutedCard(parent, y, tostring(row.displayName or row.playerName), tostring(row.tag or "tag") .. ((row.note and row.note ~= "") and (" / " .. tostring(row.note)) or " / current raid warning"), row.state or "danger", "memory.player", { playerName = row.playerName, section = "notes" }, {
            icon = "Interface\\Icons\\Spell_Shadow_MindSteal",
        })
    end
    for _, row in ipairs(reliabilityRows) do
        if attentionCount >= 6 then break end
        local reliability = row.reliability or {}
        if reliability.state == "danger" or row.tag == "toxic" or row.tag == "avoid" then
            attentionCount = attentionCount + 1
            y = addMemoryRoutedCard(parent, y, tostring(row.displayName or row.playerName), tostring(reliability.label or "Risk") .. " / trust " .. tostring(reliability.score or 0) .. " / loot " .. tostring(row.lootCount or 0), reliability.state or tagStates[row.tag] or "danger", "memory.player", { playerName = row.playerName }, {
                icon = "Interface\\Icons\\Ability_Rogue_FindWeakness",
            })
        end
    end
    for _, row in ipairs(fairnessRows) do
        if attentionCount >= 8 then break end
        if (tonumber(row.lootCount) or 0) == 0 and (tonumber(row.attended) or 0) >= 2 then
            attentionCount = attentionCount + 1
            y = addMemoryRoutedCard(parent, y, tostring(row.displayName or row.playerName), "No tracked epic loot across " .. tostring(row.attended or 0) .. " recorded raid(s).", "selected", "memory.player", { playerName = row.playerName, section = "loot" }, {
                icon = "Interface\\Icons\\INV_Misc_Coin_01",
            })
        end
    end
    if attentionCount == 0 then
        y = addMemoryEmpty(parent, y, "No urgent memory signal", "No current tagged warning, high-risk player, or no-loot streak is surfaced from local data.", "memory.players")
    end

    y = addHeader(parent, "Latest Raid", y)
    if session then
        y = addMemorySessionCard(parent, y, session, { routeId = "memory.session" })
        if #lootRows > 0 then
            for index, entry in ipairs(lootRows) do
                if index > 3 then break end
                y = addMemoryItemCard(parent, y, entry, tostring(entry.itemLink or entry.itemName or entry.itemId), tostring(entry.playerName or "Unknown") .. " / " .. tostring(entry.bossName or session.instanceName or "Raid"), "selected")
            end
        end
    else
        y = addMemoryEmpty(parent, y, "No recorded raid yet", "Join a supported 10+ player TBC raid and scan or kill bosses to create Memory history.", "memory.sessions")
    end

    y = addHeader(parent, "Recorded Raids", y)
    if #sessions == 0 then
        y = addMemoryEmpty(parent, y, "No recorded raids", "Valid raid memory requires a supported TBC raid and at least 10 players.", "memory.sessions")
    else
        for index, recordedSession in ipairs(sessions) do
            if index > 4 then break end
            y = addMemorySessionCard(parent, y, recordedSession, { routeId = "memory.session" })
        end
    end

    y = addHeader(parent, "Loot RNG Snapshot", y)
    if #rngRows == 0 then
        y = addMemoryEmpty(parent, y, "No RNG comparison yet", "Kill tracked bosses and record epic drops to compare source drop rates with your actual raid history.", "memory.loot")
    else
        for index, row in ipairs(rngRows) do
            if index > 4 then break end
            local stats = row.stats or {}
            local source = row.source or {}
            local detail = tostring(source.sourceName or source.statisticBossName or "Unknown boss")
                .. " / expected " .. formatPercent(stats.expectedRate)
                .. " / your raids " .. tostring(stats.dropCount or 0) .. "/" .. tostring(stats.killCount or 0)
                .. " = " .. formatPercent(stats.actualRate)
            y = addMemoryRoutedCard(parent, y, tostring(row.itemName or row.itemId), detail, (stats.delta and stats.delta < -0.01) and "danger" or "expanded", "memory.loot", row.itemId and { itemId = row.itemId } or nil, {
                icon = "Interface\\Icons\\INV_Box_01",
            })
        end
    end

    local noteInput
    y = addHeader(parent, "Manual Tagging", y)
    y, noteInput = addManualTagControls(parent, y)
    y = addTaggedCurrent(parent, y, roster, showingSavedRoster and "Tagged In Saved Raid" or "Tagged In Current Raid")
    y = addTaggedHistory(parent, y)

    frame.scrollChild:SetHeight(math.max(2600, math.abs(y) + 80))
end

function Addon:ShowRaidMemorySessionDetail(sessionId, options)
    options = options or {}
    local params = options.routeParams or {}
    sessionId = params.sessionId or sessionId
    local section = tostring(params.section or "summary")
    local validSections = {
        summary = true,
        timeline = true,
        bosses = true,
        loot = true,
        roster = true,
        notes = true,
    }
    if not validSections[section] then
        section = "summary"
    end

    local session = self:GetRaidMemorySession(sessionId)
    local title = session and ("Raid: " .. tostring(session.instanceName or "Unknown raid")) or "Recorded Raid"
    local frame, parent, y = self:BeginMainTab("memory", title, 2600, memoryRouteOptions("memory.session", options, { sessionId = sessionId, section = section }))
    local width = memoryWidth(parent)
    y = addMemoryTabs(parent, y, "memory.sessions")

    if not session then
        y = addMemoryEmpty(parent, y, "Recorded raid not found", "This session was missing or filtered out because valid raid memory requires a supported raid with at least 10 players.", "memory.sessions")
        frame.scrollChild:SetHeight(math.max(900, math.abs(y) + 80))
        return
    end

    local summary = self:GetRaidMemorySessionSummary(session)
    local raid = summary and summary.raidId and self.raids and self.raids[summary.raidId] or nil
    local bossRows = self:GetRaidMemorySessionBossRows(session)
    local pullRows = self.GetRaidMemorySessionPullRows and self:GetRaidMemorySessionPullRows(session, 120) or {}
    local loot = self:GetRaidMemorySessionLootEntries(session, 80)
    local noLoot = self:GetRaidMemorySessionNoLootPlayers(session, 80)
    local roster = self:GetRaidMemorySessionRoster(session)

    y = addMemoryHero(parent, tostring(summary.instanceName or "Recorded Raid"), "Review this raid as a complete scorecard: clear time, boss attempts, epic winners, roster, no-loot players, and officer notes.", y, {
        eyebrow = session.endedAt and "Recorded Raid" or "Live Raid Session",
        state = session.endedAt and "expanded" or "selected",
        texture = raid and raid.icon or "Interface\\Icons\\INV_Misc_Book_11",
        badges = {
            { label = tostring(summary.playerCount or 0) .. " players", state = (summary.playerCount or 0) >= 10 and "selected" or "muted", detail = "Players captured in this valid raid session." },
            { label = tostring(summary.bossKills or 0) .. " kills", state = (summary.bossKills or 0) > 0 and "expanded" or "muted", detail = "Recorded boss kills in this raid." },
            { label = tostring(summary.lootCount or 0) .. " epics", state = (summary.lootCount or 0) > 0 and "selected" or "muted", detail = "Tracked epic awards for this session." },
            { label = summary.clearDuration and formatDuration(summary.clearDuration) or "No clear", state = summary.clearDuration and "expanded" or "muted", detail = "Clear timer starts at the first hostile NPC death." },
        },
        primaryLabel = "Export",
        primaryRoute = "memory.export",
        primaryParams = { sessionId = session.id },
        infoBody = "Raid detail is the post-raid truth page. Use it to inspect who came, what died, what dropped, who got loot, and who needs follow-up.",
    })

    y = addMemoryMetricRow(parent, y, {
        { label = "Duration", value = summary.clearDuration and formatDuration(summary.clearDuration) or "Open", detail = "First mob kill to last boss/session end.", state = summary.clearDuration and "expanded" or "muted", routeId = "memory.session", params = { sessionId = session.id, section = "timeline" } },
        { label = "Bosses", value = tostring(summary.bossKills or 0), detail = tostring(summary.attempts or 0) .. " total pull(s).", state = (summary.bossKills or 0) > 0 and "expanded" or "muted", routeId = "memory.session", params = { sessionId = session.id, section = "bosses" } },
        { label = "Epic Loot", value = tostring(#loot), detail = "Hoverable item winner cards.", state = #loot > 0 and "selected" or "muted", routeId = "memory.session", params = { sessionId = session.id, section = "loot" } },
        { label = "No Loot", value = tostring(#noLoot), detail = "Raiders present without tracked epic loot.", state = #noLoot > 0 and "selected" or "expanded", routeId = "memory.session", params = { sessionId = session.id, section = "loot" } },
    })

    y = addMemorySectionTabs(parent, y, "memory.session", section, {
        { key = "summary", label = "Summary", width = 96, state = "selected", detail = "Raid scorecard and quick actions." },
        { key = "timeline", label = "Timeline", width = 96, state = "expanded", detail = "Start, first mob, boss kills, and loot sequence." },
        { key = "bosses", label = "Bosses", width = 84, state = "expanded", detail = "Attempts, wipes, averages, and boss guide links." },
        { key = "loot", label = "Loot", width = 72, state = "selected", detail = "Epic winners and no-loot players." },
        { key = "roster", label = "Roster", width = 84, state = "selected", detail = "Players captured in this raid." },
        { key = "notes", label = "Notes", width = 76, state = "muted", detail = "Officer note and report actions." },
    }, { sessionId = session.id })

    y = addMemoryActionTiles(parent, y, {
        { label = "Raid List", detail = "Back to recorded raid browser.", routeId = "memory.sessions", state = "expanded", icon = "Interface\\Icons\\INV_Misc_Book_11" },
        { label = "Roster", detail = "Open this raid roster with player/boss/loot tabs.", routeId = "memory.raidrosters", params = { sessionId = session.id }, state = "selected", icon = "Interface\\Icons\\INV_Misc_GroupLooking" },
        { label = "Loot Report", detail = "Open copy-ready loot report for this raid.", routeId = "memory.export", params = { sessionId = session.id, format = "loot" }, state = "selected", icon = "Interface\\Icons\\INV_Box_01" },
        {
            label = "Import Gargul",
            detail = "Match recent Gargul awards to this raid memory.",
            state = "selected",
            icon = "Interface\\Icons\\INV_Misc_Coin_01",
            onClick = function()
                local _, message = Addon:ImportRecentGargulAwards(12)
                Addon:Print(message)
                Addon:NavigateToRoute("memory.session", { sessionId = session.id, section = section }, { replace = true })
            end,
        },
    })

    if section == "timeline" then
        y = addHeader(parent, "Raid Timeline", y)
        y = addMemoryRoutedCard(parent, y, "Entered instance", formatDate(summary.startedAt), "selected", nil, nil, { icon = "Interface\\Icons\\INV_Misc_Hourglass_01" })
        if summary.firstMobKillAt then
            y = addMemoryRoutedCard(parent, y, "First mob kill", formatDate(summary.firstMobKillAt) .. " / " .. tostring(summary.firstMobKillName or "unknown"), "expanded", nil, nil, { icon = "Interface\\Icons\\Ability_Warrior_BattleShout" })
        else
            y = addMemoryRoutedCard(parent, y, "Clear clock not started", "The clear timer begins after the first hostile NPC death recorded in a raid.", "muted", nil, nil, { icon = "Interface\\Icons\\INV_Misc_QuestionMark" })
        end
        if #pullRows > 0 then
            for _, row in ipairs(pullRows) do
                local result = row.success and "Kill" or "Wipe"
                local started = row.startedServerAt and formatClock(row.startedServerAt) or "start unknown"
                local detail = "Started " .. tostring(started)
                    .. " / duration " .. formatDuration(row.duration)
                    .. " / " .. result
                    .. " / deaths " .. tostring(row.deathCount or 0)
                if row.hasBossDpsReport then
                    detail = detail
                        .. " / boss DPS " .. formatWhole(row.bossRaidDps)
                        .. " / top " .. tostring(row.bossTopPlayerName or "Unknown") .. " " .. formatWhole(row.bossTopPlayerDps)
                    if (row.bossTrainingFlags or 0) > 0 then
                        detail = detail .. " / training " .. tostring(row.bossTrainingFlags)
                    end
                end
                detail = detail .. " / click for report"
                y = addMemoryRoutedCard(parent, y, tostring(row.encounterName or row.encounterId), detail, row.success and "expanded" or "danger", "memory.pullreport", pullReportParams(session.id, row.encounterId, row.pullId), {
                    icon = row.success and "Interface\\Icons\\Achievement_Boss_Illidan" or "Interface\\Icons\\Ability_Rogue_FindWeakness",
                    height = 74,
                })
            end
        else
            for _, row in ipairs(bossRows) do
                local killed = row.kills and row.kills > 0
                local hasWipes = (row.wipes or 0) > 0
                local routeId, routeParams, routeLabel = bossRowRoute(session, row)
                local detail = "Tries " .. tostring(row.attempts or 0) .. " / wipes " .. tostring(row.wipes or 0)
                if row.lastKilledAt then
                    detail = detail .. " / last kill " .. formatDate(row.lastKilledAt)
                end
                if routeLabel then
                    detail = detail .. " / click for " .. routeLabel
                end
                y = addMemoryRoutedCard(parent, y, tostring(row.encounterName or row.encounterId), detail, hasWipes and "danger" or (killed and "expanded" or "muted"), routeId, routeParams, { icon = hasWipes and "Interface\\Icons\\Ability_Rogue_FindWeakness" or "Interface\\Icons\\INV_Misc_Book_09" })
            end
        end
        for _, entry in ipairs(loot) do
            y = addMemoryItemCard(parent, y, entry, tostring(entry.itemLink or entry.itemName or entry.itemId), formatDate(entry.timestamp) .. " / " .. tostring(entry.playerName or "Unknown") .. " / " .. tostring(entry.bossName or "Raid loot"), "selected")
        end
        if summary.endedAt then
            y = addMemoryRoutedCard(parent, y, "Session ended", formatDate(summary.endedAt), "muted", nil, nil, { icon = "Interface\\Icons\\Spell_Holy_BorrowedTime" })
        end
    elseif section == "bosses" then
        y = addHeader(parent, "Boss Attempts", y)
        if #bossRows == 0 then
            y = addMemoryEmpty(parent, y, "No boss attempts recorded", "Boss pulls and kills will appear here after encounter tracking records them.", "memory.session", { sessionId = session.id, section = "summary" })
        else
            for _, row in ipairs(bossRows) do
                local killed = row.kills and row.kills > 0
                local average = row.attempts and row.attempts > 0 and row.totalDuration / row.attempts or nil
                local killAverage = row.kills and row.kills > 0 and row.killDuration / row.kills or nil
                local details = "Tries " .. tostring(row.attempts or 0)
                    .. " / wipes " .. tostring(row.wipes or 0)
                    .. " / avg pull " .. formatDuration(average)
                if killAverage then
                    details = details .. " / avg kill " .. formatDuration(killAverage)
                end
                if row.bestKillDuration then
                    details = details .. " / best " .. formatDuration(row.bestKillDuration)
                end
                if row.hasBossDpsReport then
                    details = details
                        .. " / latest boss DPS " .. formatWhole(row.latestBossRaidDps)
                        .. " / top " .. tostring(row.latestBossTopPlayerName or "Unknown") .. " " .. formatWhole(row.latestBossTopPlayerDps)
                    if (row.latestBossTrainingFlags or 0) > 0 then
                        details = details .. " / training flags " .. tostring(row.latestBossTrainingFlags)
                    end
                end
                local hasWipes = (row.wipes or 0) > 0
                if hasWipes then
                    details = details .. " / wipes recorded"
                end
                local routeId, routeParams, routeLabel = bossRowRoute(session, row)
                if routeLabel then
                    details = details .. " / click for " .. routeLabel
                end
                y = addMemoryRoutedCard(parent, y, tostring(row.encounterName or row.encounterId), details, hasWipes and "danger" or (killed and "expanded" or "muted"), routeId, routeParams, {
                    icon = hasWipes and "Interface\\Icons\\Ability_Rogue_FindWeakness" or "Interface\\Icons\\INV_Misc_Book_09",
                    height = 74,
                })
            end
        end
    elseif section == "loot" then
        y = addHeader(parent, "Epic Loot Winners", y)
        if #loot == 0 then
            y = addMemoryEmpty(parent, y, "No epic loot recorded", "Only tracked epic awards are stored for raid memory analysis.", "memory.loot")
        else
            for _, entry in ipairs(loot) do
                local detail = tostring(entry.playerName or "Unknown") .. " / " .. tostring(entry.bossName or summary.instanceName or "Raid")
                if entry.cost then
                    detail = detail .. " / cost " .. tostring(entry.cost)
                end
                if entry.gargulAwardSource then
                    detail = detail .. " / " .. tostring(entry.gargulAwardSource)
                end
                y = addMemoryItemCard(parent, y, entry, tostring(entry.itemLink or entry.itemName or entry.itemId), detail, "selected")
            end
        end
        y = addHeader(parent, "Players Without Epic Loot", y)
        if #noLoot == 0 then
            y = addMemoryRoutedCard(parent, y, "Everyone received tracked epic loot", "Every recorded player in this raid has at least one tracked epic award.", "expanded", nil, nil, { icon = "Interface\\Icons\\INV_Misc_Coin_01" })
        else
            for _, player in ipairs(noLoot) do
                y = addMemoryRoutedCard(parent, y, tostring(player.displayName or player.name), "Present in this raid with no tracked epic award.", "selected", "memory.player", { playerName = player.name or player.playerName, section = "loot" }, { icon = "Interface\\Icons\\INV_Misc_GroupLooking" })
            end
        end
        y = addLootRngSnapshot(parent, y, session)
    elseif section == "roster" then
        y = addTaggedCurrent(parent, y, roster, "Tagged In This Raid")
        y = addRoster(parent, y, roster, nil, "Raid Roster", "No roster was captured for this raid.", session)
    elseif section == "notes" then
        y = addOfficerNoteControls(parent, y, session)
        y = addHeader(parent, "Report Actions", y)
        y = addMemoryActionTiles(parent, y, {
            { label = "Discord", detail = "Open Discord report preview.", routeId = "memory.export", params = { sessionId = session.id, format = "discord" }, state = "selected", icon = "Interface\\Icons\\INV_Misc_Note_05" },
            { label = "Attendance", detail = "Open attendance export preview.", routeId = "memory.export", params = { sessionId = session.id, format = "attendance" }, state = "expanded", icon = "Interface\\Icons\\INV_Misc_GroupLooking" },
            { label = "Loot", detail = "Open loot export preview.", routeId = "memory.export", params = { sessionId = session.id, format = "loot" }, state = "selected", icon = "Interface\\Icons\\INV_Box_01" },
            { label = "Raid Lead", detail = "Open the raid lead command deck.", routeId = "raidLead", state = "expanded", icon = "Interface\\Icons\\Ability_Warrior_RallyingCry" },
        })
    else
        y = addHeader(parent, "Scorecard", y)
        y = addMemoryRoutedCard(parent, y, "Entered instance", formatDate(summary.startedAt), "selected", "memory.session", { sessionId = session.id, section = "timeline" }, { icon = "Interface\\Icons\\INV_Misc_Hourglass_01" })
        if summary.endedAt then
            y = addMemoryRoutedCard(parent, y, "Ended", formatDate(summary.endedAt), "muted", "memory.session", { sessionId = session.id, section = "timeline" }, { icon = "Interface\\Icons\\Spell_Holy_BorrowedTime" })
        end
        if summary.firstMobKillAt then
            y = addMemoryRoutedCard(parent, y, "First mob kill", formatDate(summary.firstMobKillAt) .. " / " .. tostring(summary.firstMobKillName or "unknown"), "expanded", "memory.session", { sessionId = session.id, section = "timeline" }, { icon = "Interface\\Icons\\Ability_Warrior_BattleShout" })
        end
        if session.officerNote and session.officerNote ~= "" then
            y = addMemoryRoutedCard(parent, y, "Officer note", session.officerNote, "selected", "memory.session", { sessionId = session.id, section = "notes" }, { icon = "Interface\\Icons\\INV_Scroll_03" })
        end
        y = addHeader(parent, "Fast Review", y)
        if #bossRows == 0 and #loot == 0 and #noLoot == 0 then
            y = addMemoryEmpty(parent, y, "No detailed raid data yet", "Boss attempts, epic loot, and no-loot players will populate as the recorder captures raid events.", "memory.sessions")
        else
            for index, row in ipairs(bossRows) do
                if index > 3 then break end
                local hasWipes = (row.wipes or 0) > 0
                local routeId, routeParams, routeLabel = bossRowRoute(session, row)
                y = addMemoryRoutedCard(parent, y, tostring(row.encounterName or row.encounterId), "Tries " .. tostring(row.attempts or 0) .. " / wipes " .. tostring(row.wipes or 0) .. (routeLabel and (" / click for " .. routeLabel) or ""), hasWipes and "danger" or (row.kills and row.kills > 0 and "expanded" or "muted"), routeId or "memory.session", routeParams or { sessionId = session.id, section = "bosses" }, { icon = hasWipes and "Interface\\Icons\\Ability_Rogue_FindWeakness" or "Interface\\Icons\\INV_Misc_Book_09" })
            end
            for index, entry in ipairs(loot) do
                if index > 3 then break end
                y = addMemoryItemCard(parent, y, entry, tostring(entry.itemLink or entry.itemName or entry.itemId), tostring(entry.playerName or "Unknown") .. " / " .. tostring(entry.bossName or "Raid loot"), "selected")
            end
        end
    end

    parent:SetHeight(math.max(width, math.abs(y) + 80))
    frame.scrollChild:SetHeight(math.max(2600, math.abs(y) + 80))
end

local function wipeReportTitle(report)
    local encounter = report and report.encounter
    local boss = report and report.boss
    return tostring((encounter and encounter.name) or (boss and boss.encounterName) or "Boss Wipe")
end

local function analyticsPlayerLine(rows, limit, includeRate, duration)
    local parts = {}
    for index, row in ipairs(rows or {}) do
        if limit and index > limit then
            table.insert(parts, "+" .. tostring(#rows - limit) .. " more")
            break
        end
        local total = tonumber(row.total) or 0
        local line = tostring(row.playerName or "Unknown") .. " " .. formatWhole(total)
        if includeRate and duration and duration > 0 then
            line = line .. " (" .. formatWhole(total / duration) .. "/s)"
        end
        table.insert(parts, line)
    end
    if #parts == 0 then
        return "No player buckets captured."
    end
    return table.concat(parts, ", ")
end

local function analyticsBreakdownLine(rows, limit, includeRate, duration)
    local parts = {}
    for index, row in ipairs(rows or {}) do
        if limit and index > limit then
            table.insert(parts, "+" .. tostring(#rows - limit) .. " more")
            break
        end
        local total = tonumber(row.total) or 0
        local name = tostring(row.name or row.playerName or row.key or row.id or "Unknown")
        local line
        if includeRate and duration and duration > 0 then
            line = name .. " " .. formatWhole(total)
            line = line .. " (" .. formatWhole(total / duration) .. "/s)"
        elseif row.count and tonumber(row.count) == total then
            line = name .. " x" .. tostring(row.count or 0)
        elseif row.count then
            line = name .. " " .. formatWhole(total)
            line = line .. " x" .. tostring(row.count or 0)
        else
            line = name .. " " .. formatWhole(total)
        end
        table.insert(parts, line)
    end
    if #parts == 0 then
        return "No breakdown captured."
    end
    return table.concat(parts, ", ")
end

local function bossDpsDetail(row, averageDps)
    local parts = {
        "DPS " .. formatWhole(row.dps),
        "total " .. formatWhole(row.total),
    }
    if row.share then
        table.insert(parts, formatPercent(row.share) .. " share")
    end
    if row.activeSeconds then
        table.insert(parts, "active " .. formatDuration(row.activeSeconds))
    end
    if row.activeDps then
        table.insert(parts, "active DPS " .. formatWhole(row.activeDps))
    end
    if row.petDamage and row.petDamage > 0 then
        table.insert(parts, "pet " .. formatWhole(row.petDamage))
    end
    if row.topSpell then
        table.insert(parts, "top spell " .. tostring(row.topSpell.name or row.topSpell.key or "Unknown"))
    end
    if row.topTarget then
        table.insert(parts, "target " .. tostring(row.topTarget.name or row.topTarget.key or "Encounter"))
    end
    if averageDps and row.ratio then
        table.insert(parts, formatPercent(row.ratio * 100) .. " of avg")
    end
    table.insert(parts, tostring(row.note or "Review boss damage contribution."))
    return table.concat(parts, " / ")
end

local function wipeReportDamageDetail(row)
    local parts = {}
    if row.amount and row.amount > 0 then
        table.insert(parts, tostring(row.amount) .. " damage")
    end
    table.insert(parts, tostring(row.count or 0) .. " hit(s)")
    if row.players then
        local names = {}
        for playerName, count in pairs(row.players or {}) do
            table.insert(names, tostring(playerName) .. " x" .. tostring(count))
        end
        table.sort(names)
        if #names > 0 then
            table.insert(parts, table.concat(names, ", "))
        end
    end
    return table.concat(parts, " / ")
end

function Addon:ShowRaidMemoryWipeReportInFrame(options)
    options = options or {}
    local params = options.routeParams or {}
    local sessionId = params.sessionId
    local encounterId = params.encounterId
    local pullId = params.pullId
    local requestedRoute = options.routeId or "memory.wipereport"
    local wipeOnly = requestedRoute == "memory.wipereport"
    local report = self:GetRaidMemoryPullReport(sessionId, encounterId, pullId, wipeOnly)
    local routeParams = pullReportParams(sessionId, encounterId, pullId)
    local isKill = report and report.success == true
    local reportKind = isKill and "Kill" or "Wipe"
    local reportRoute = isKill and "memory.pullreport" or (wipeOnly and "memory.wipereport" or "memory.pullreport")
    local title = report and (reportKind .. " Report: " .. wipeReportTitle(report)) or "Pull Report"
    local frame, parent, y = self:BeginMainTab("memory", title, 3600, memoryRouteOptions(reportRoute, options, routeParams))
    local width = memoryWidth(parent)
    y = addMemoryTabs(parent, y, "memory.sessions")

    if not report then
        y = addMemoryEmpty(parent, y, "Pull report not found", "Choose a recorded raid boss pull to open its kill or wipe report.", "memory.sessions")
        frame.scrollChild:SetHeight(math.max(900, math.abs(y) + 80))
        return
    end

    local session = report.session
    local summary = report.summary or {}
    local boss = report.boss or {}
    local encounter = report.encounter
    local pull = report.pull
    local root = report.rootCause or {}
    local avgPull = boss.attempts and boss.attempts > 0 and (boss.totalDuration or 0) / boss.attempts or nil
    local reportTime = pull and (pull.endedServerAt or pull.startedServerAt) or nil
    local analytics = report.analytics or {}

    y = addMemoryHero(parent, wipeReportTitle(report), tostring(root.label or "Pull analysis") .. " - " .. tostring(root.detail or "No detailed pull evidence captured."), y, {
        eyebrow = tostring(summary.instanceName or "Recorded Raid") .. " " .. reportKind .. " Report",
        state = root.state or "danger",
        texture = encounter and encounter.icon or (isKill and "Interface\\Icons\\Achievement_Boss_Illidan" or "Interface\\Icons\\Ability_Rogue_FindWeakness"),
        badges = {
            { label = tostring(boss.attempts or 0) .. " tries", state = (boss.attempts or 0) > 0 and "selected" or "muted", detail = "Recorded attempts for this boss in the selected raid." },
            { label = tostring(boss.wipes or 0) .. " wipes", state = (boss.wipes or 0) > 0 and "danger" or "expanded", detail = "Recorded failed pulls for this boss." },
            { label = tostring(boss.kills or 0) .. " kills", state = (boss.kills or 0) > 0 and "expanded" or "muted", detail = "Recorded kills for this boss in this raid." },
            { label = analytics.captured and "Analytics saved" or (pull and "Pull saved" or "Aggregate only"), state = analytics.captured and "selected" or (pull and "expanded" or "muted"), detail = analytics.captured and "Boss hits, mitigation, crushes, DPS, and HPS were captured." or (pull and "This report has pull timing/deaths but no throughput analytics." or "Older raid has no saved per-pull evidence.") },
        },
        primaryLabel = "Raid Detail",
        primaryRoute = "memory.session",
        primaryParams = { sessionId = session and session.id or sessionId, section = "bosses" },
        infoBody = "Pull reports are the post-fight analytics page for a recorded boss pull: result, timing, tank damage, mitigation, crushes, throughput, deaths, mechanics, and boss loot.",
    })

    y = addMemoryMetricRow(parent, y, {
        { label = isKill and "Result" or "Root Cause", value = tostring(root.label or "Unknown"), detail = tostring(root.detail or ""), state = root.state or "danger", routeId = reportRoute, params = routeParams },
        { label = "Avg Pull", value = formatDuration(avgPull), detail = "Average duration across recorded attempts.", state = avgPull and "selected" or "muted", routeId = "memory.session", params = { sessionId = session.id, section = "bosses" } },
        { label = "Pull Time", value = reportTime and formatDate(reportTime):sub(12) or "Unknown", detail = reportTime and formatDate(reportTime) or "No saved server timestamp for this pull.", state = reportTime and "expanded" or "muted", routeId = "memory.session", params = { sessionId = session.id, section = "timeline" } },
        { label = "Deaths", value = tostring(#(report.deaths or {})), detail = pull and "First tracked deaths from the saved pull." or "No detailed death rows captured.", state = #(report.deaths or {}) > 0 and "danger" or "muted", routeId = "tools.deathchain" },
    })
    y = addMemoryMetricRow(parent, y, {
        { label = "Boss Max Hit", value = analytics.captured and formatWhole(analytics.bossMaxHit) or "No data", detail = analytics.tankName and ("Inferred tank " .. tostring(analytics.tankName)) or "Highest captured boss hit on a player.", state = analytics.captured and "selected" or "muted", routeId = reportRoute, params = routeParams },
        { label = "Mitigation", value = analytics.captured and formatPercent(analytics.averageMitigation) or "No data", detail = "Average blocked, resisted, and absorbed share of raw boss damage.", state = analytics.averageMitigation and "expanded" or "muted", routeId = reportRoute, params = routeParams },
        { label = "Crushes", value = analytics.captured and tostring(analytics.crushingCount or 0) or "No data", detail = "Max crushing blow " .. formatWhole(analytics.crushingMax) .. ".", state = (analytics.crushingCount or 0) > 0 and "danger" or (analytics.captured and "expanded" or "muted"), routeId = reportRoute, params = routeParams },
        { label = "Raid DPS/HPS", value = analytics.captured and (formatWhole(analytics.raidDps) .. " / " .. formatWhole(analytics.raidHps)) or "No data", detail = "Total raid damage and healing per second during this pull.", state = analytics.captured and "selected" or "muted", routeId = reportRoute, params = routeParams },
    })
    y = addMemoryMetricRow(parent, y, {
        { label = "Boss DPS Avg", value = analytics.bossDpsAverage and formatWhole(analytics.bossDpsAverage) or "No data", detail = "Average player DPS against the boss and registered encounter actors. Pet damage is attributed to the visible owner when possible.", state = analytics.bossDpsAverage and "expanded" or "muted", routeId = reportRoute, params = routeParams },
        { label = "Training Flags", value = tostring((analytics.bossDpsLowCount or 0) + (analytics.bossDpsLowUptimeCount or 0)), detail = "Players below boss-DPS expectations or with low damage uptime.", state = ((analytics.bossDpsLowCount or 0) + (analytics.bossDpsLowUptimeCount or 0)) > 0 and "danger" or (analytics.bossDpsAverage and "expanded" or "muted"), routeId = reportRoute, params = routeParams },
        { label = "Interrupts", value = tostring(analytics.interrupts and analytics.interrupts.total or 0), detail = "Recorded interrupts on encounter actors during this pull.", state = (analytics.interrupts and (analytics.interrupts.total or 0) > 0) and "expanded" or "muted", routeId = reportRoute, params = routeParams },
        { label = "Dispels", value = tostring(analytics.dispels and analytics.dispels.total or 0), detail = "Recorded dispels, purges, and spell steals during this pull.", state = (analytics.dispels and (analytics.dispels.total or 0) > 0) and "expanded" or "muted", routeId = reportRoute, params = routeParams },
    })

    y = addMemoryActionTiles(parent, y, {
        { label = "Boss Attempts", detail = "Return to this raid's boss scorecard.", routeId = "memory.session", params = { sessionId = session.id, section = "bosses" }, state = "expanded", icon = "Interface\\Icons\\INV_Misc_Book_11" },
        { label = "Pull Replay", detail = "Open timeline and death/damage replay for this boss.", routeId = "tools.pullreplay", params = encounter and { encounterId = encounter.id } or nil, state = encounter and "danger" or "muted", icon = "Interface\\Icons\\Ability_Rogue_FindWeakness" },
        { label = "Autopsy", detail = "Open pull autopsy with strategy/death context.", routeId = "tools.pullautopsy", params = encounter and { encounterId = encounter.id } or nil, state = encounter and "selected" or "muted", icon = "Interface\\Icons\\INV_Misc_Spyglass_03" },
        { label = "Boss Guide", detail = "Compare the pull against boss mechanics.", routeId = "boss.guide", params = encounter and { encounterId = encounter.id, section = "overview" } or nil, state = encounter and "expanded" or "muted", icon = "Interface\\Icons\\INV_Misc_Book_09" },
    })

    if report.aggregateOnly then
        y = addMemoryEmpty(parent, y, "Detailed pull evidence was not captured", "This older recorded raid has aggregate attempts only. Future pulls save timing, death, damage, mitigation, throughput, and loot evidence automatically.", "tools.wipecauses", encounter and { encounterId = encounter.id, raidId = encounter.raidId } or nil)
    end

    y = addHeader(parent, "Tank And Throughput", y)
    if analytics.captured then
        y = addMemoryRoutedCard(parent, y, "Inferred tank", tostring(analytics.tankName or "Unknown") .. " / damage taken " .. formatWhole(analytics.tankTotalDamage) .. " / hits " .. tostring(analytics.tankHitCount or 0), "selected", "memory.session", { sessionId = session.id, section = "roster" }, { icon = "Interface\\Icons\\Ability_Warrior_DefensiveStance" })
        y = addMemoryRoutedCard(parent, y, "Boss tank damage", "Max hit " .. formatWhole(analytics.bossMaxHit) .. " / mitigation " .. formatPercent(analytics.averageMitigation) .. " / crushes " .. tostring(analytics.crushingCount or 0) .. " / max crush " .. formatWhole(analytics.crushingMax), (analytics.crushingCount or 0) > 0 and "danger" or "expanded", reportRoute, routeParams, { icon = "Interface\\Icons\\Ability_Warrior_ShieldWall" })
        y = addMemoryRoutedCard(parent, y, "Raid throughput", "Damage " .. formatWhole(analytics.raidDamage) .. " / DPS " .. formatWhole(analytics.raidDps) .. " / healing " .. formatWhole(analytics.raidHealing) .. " / HPS " .. formatWhole(analytics.raidHps) .. " / overheal " .. formatWhole(analytics.overheal), "selected", reportRoute, routeParams, { icon = "Interface\\Icons\\Spell_Holy_GreaterHeal" })
        y = addMemoryRoutedCard(parent, y, "Top damage", analyticsPlayerLine(analytics.topDamage, 5, true, pull and pull.duration), "expanded", "tools.pullreplay", encounter and { encounterId = encounter.id } or nil, { icon = "Interface\\Icons\\Ability_Rogue_SliceDice" })
        y = addMemoryRoutedCard(parent, y, "Top healing", analyticsPlayerLine(analytics.topHealing, 5, true, pull and pull.duration), "expanded", "tools.cooldowns", encounter and { encounterId = encounter.id } or nil, { icon = "Interface\\Icons\\Spell_Holy_HolyBolt" })
    else
        y = addMemoryEmpty(parent, y, "Analytics not captured for this pull", "Future pulls will record boss hits on tanks, mitigation, crushing blows, raid DPS, raid HPS, and top player buckets.", "memory.session", { sessionId = session.id, section = "timeline" })
    end

    y = addHeader(parent, "Boss DPS Training Log", y)
    if #(analytics.bossDpsRows or {}) == 0 then
        y = addMemoryRoutedCard(parent, y, "No boss DPS rows captured", "Future pulls will save per-player boss/add damage, DPS, active time, pet attribution, top spell, and target split.", "muted", "memory.session", { sessionId = session.id, section = "timeline" }, { icon = "Interface\\Icons\\INV_Misc_QuestionMark" })
    else
        for _, row in ipairs(analytics.bossDpsRows or {}) do
            y = addMemoryRoutedCard(parent, y, tostring(row.playerName or "Unknown"), bossDpsDetail(row, analytics.bossDpsAverage), row.state or "expanded", "memory.player", { playerName = row.playerName, section = "overview" }, {
                icon = row.state == "danger" and "Interface\\Icons\\Ability_Rogue_FindWeakness" or "Interface\\Icons\\Ability_Rogue_SliceDice",
                height = 80,
            })
        end
    end

    y = addHeader(parent, "Boss Damage Breakdown", y)
    if #(analytics.bossDamageSpells or {}) == 0 and #(analytics.bossDamageTargets or {}) == 0 then
        y = addMemoryRoutedCard(parent, y, "No spell or target split", "New pulls will show which player spells and boss/add targets carried the kill.", "muted", "tools.pullreplay", encounter and { encounterId = encounter.id } or nil, { icon = "Interface\\Icons\\INV_Misc_QuestionMark" })
    else
        y = addMemoryRoutedCard(parent, y, "Top boss-damage spells", analyticsBreakdownLine(analytics.bossDamageSpells, 8, true, pull and pull.duration), "expanded", "tools.pullreplay", encounter and { encounterId = encounter.id } or nil, { icon = "Interface\\Icons\\Spell_Fire_FlameBolt" })
        y = addMemoryRoutedCard(parent, y, "Damage by boss/add target", analyticsBreakdownLine(analytics.bossDamageTargets, 8, true, pull and pull.duration), "selected", "tools.pullreplay", encounter and { encounterId = encounter.id } or nil, { icon = "Interface\\Icons\\Ability_Hunter_SniperShot" })
    end

    y = addHeader(parent, "Mechanic Evidence Ledger", y)
    y = addMemoryRoutedCard(parent, y, "Interrupts", analyticsBreakdownLine(analytics.interrupts and analytics.interrupts.byPlayer, 8, false), (analytics.interrupts and (analytics.interrupts.total or 0) > 0) and "expanded" or "muted", "tools.assignments", encounter and { encounterId = encounter.id } or nil, { icon = "Interface\\Icons\\Ability_Kick" })
    y = addMemoryRoutedCard(parent, y, "Interrupted spells", analyticsBreakdownLine(analytics.interrupts and analytics.interrupts.bySpell, 8, false), (analytics.interrupts and (analytics.interrupts.total or 0) > 0) and "selected" or "muted", "tools.pullreplay", encounter and { encounterId = encounter.id } or nil, { icon = "Interface\\Icons\\Spell_Frost_IceShock" })
    y = addMemoryRoutedCard(parent, y, "Dispels / purges", analyticsBreakdownLine(analytics.dispels and analytics.dispels.byPlayer, 8, false), (analytics.dispels and (analytics.dispels.total or 0) > 0) and "expanded" or "muted", "tools.assignments", encounter and { encounterId = encounter.id } or nil, { icon = "Interface\\Icons\\Spell_Holy_DispelMagic" })
    y = addMemoryRoutedCard(parent, y, "Crowd control breaks", analyticsBreakdownLine(analytics.crowdControlBreaks and analytics.crowdControlBreaks.byPlayer, 8, false), (analytics.crowdControlBreaks and (analytics.crowdControlBreaks.total or 0) > 0) and "danger" or "muted", "tools.pullreplay", encounter and { encounterId = encounter.id } or nil, { icon = "Interface\\Icons\\Spell_Nature_Polymorph" })
    y = addMemoryRoutedCard(parent, y, "Boss casts observed", analyticsBreakdownLine(analytics.bossCasts and analytics.bossCasts.bySpell, 8, false), (analytics.bossCasts and (analytics.bossCasts.total or 0) > 0) and "selected" or "muted", "boss.guide", encounter and { encounterId = encounter.id, section = "mechanics" } or nil, { icon = "Interface\\Icons\\INV_Misc_Spyglass_03" })

    y = addHeader(parent, "Boss Loot", y)
    if #(report.loot or {}) == 0 then
        y = addMemoryRoutedCard(parent, y, isKill and "No boss loot matched" or "No loot on this pull", isKill and "No Gargul or English epic award was matched to this kill window." or "Wipe pulls should not have boss loot attached.", isKill and "muted" or "expanded", "memory.session", { sessionId = session.id, section = "loot" }, { icon = "Interface\\Icons\\INV_Misc_QuestionMark" })
    else
        for _, entry in ipairs(report.loot) do
            local detail
            if entry.sentForDisenchant then
                detail = "Disenchant / handled by " .. tostring(entry.disenchantPlayerName or entry.playerName or "Unknown")
                if entry.disenchantReason then
                    detail = detail .. " / " .. tostring(entry.disenchantReason)
                end
            else
                detail = "Won by " .. tostring(entry.playerName or "Unknown")
                if entry.cost then
                    detail = detail .. " / cost " .. tostring(entry.cost)
                end
            end
            if entry.gargulAwardSource then
                detail = detail .. " / " .. tostring(entry.gargulAwardSource)
            end
            y = addMemoryItemCard(parent, y, entry, tostring(entry.itemLink or entry.itemName or entry.itemId), detail, entry.sentForDisenchant and "muted" or "selected")
        end
    end

    if not isKill then
        y = addHeader(parent, "Fix Next Pull", y)
        for _, row in ipairs(report.fixes or {}) do
            y = addMemoryRoutedCard(parent, y, tostring(row.label), tostring(row.detail), row.state or "selected", row.routeId, row.params, { icon = "Interface\\Icons\\Ability_Warrior_RallyingCry" })
        end
    end

    y = addHeader(parent, "First Deaths", y)
    if #(report.deaths or {}) == 0 then
        y = addMemoryRoutedCard(parent, y, "No death rows captured", pull and "The pull ended without tracked deaths in the compact report." or "Older aggregate-only raid data has no per-player death evidence.", "muted", "tools.deathchain", nil, { icon = "Interface\\Icons\\INV_Misc_QuestionMark" })
    else
        for _, row in ipairs(report.deaths) do
            y = addMemoryRoutedCard(parent, y, tostring(row.name), tostring(row.detail), row.state or "danger", "tools.deathchain", nil, { icon = "Interface\\Icons\\Ability_Creature_Cursed_02" })
            if row.damageWindow and #row.damageWindow > 0 then
                local first = row.damageWindow[1]
                y = addMemoryRoutedCard(parent, y, "Last hit before " .. tostring(row.name), tostring(first.spellName or first.spellId or "Damage") .. " from " .. tostring(first.sourceName or "unknown") .. " / " .. tostring(first.amount or 0), "selected", "tools.pullreplay", encounter and { encounterId = encounter.id } or nil, { icon = "Interface\\Icons\\Spell_Shadow_LifeDrain" })
            end
        end
    end

    y = addHeader(parent, "Avoidable Mechanics", y)
    if #(report.avoidable or {}) == 0 then
        y = addMemoryRoutedCard(parent, y, "No avoidable bucket captured", "The compact report has no avoidable mechanic bucket for this pull.", "muted", "boss.guide", encounter and { encounterId = encounter.id, section = "mechanics" } or nil, { icon = "Interface\\Icons\\INV_Misc_QuestionMark" })
    else
        for _, row in ipairs(report.avoidable) do
            y = addMemoryRoutedCard(parent, y, tostring(row.name), wipeReportDamageDetail(row), row.count and row.count >= 3 and "danger" or "selected", "boss.guide", encounter and { encounterId = encounter.id, section = "mechanics" } or nil, { icon = "Interface\\Icons\\Spell_Fire_FelFire" })
        end
    end

    y = addHeader(parent, "Boss Damage Buckets", y)
    if #(report.damage or {}) == 0 then
        y = addMemoryRoutedCard(parent, y, "No damage buckets captured", "The compact report has no aggregate boss-damage bucket for this pull.", "muted", "tools.pullreplay", encounter and { encounterId = encounter.id } or nil, { icon = "Interface\\Icons\\INV_Misc_QuestionMark" })
    else
        for _, row in ipairs(report.damage) do
            y = addMemoryRoutedCard(parent, y, tostring(row.name), wipeReportDamageDetail(row), row.amount and row.amount > 0 and "selected" or "muted", "tools.pullreplay", encounter and { encounterId = encounter.id } or nil, { icon = "Interface\\Icons\\Spell_Shadow_ShadowBolt" })
        end
    end

    parent:SetHeight(math.max(width, math.abs(y) + 80))
    frame.scrollChild:SetHeight(math.max(3600, math.abs(y) + 80))
end

function Addon:ShowRaidMemoryPullReportInFrame(options)
    return self:ShowRaidMemoryWipeReportInFrame(options)
end

local playerProfileSections = {
    overview = true,
    gear = true,
    loot = true,
    attendance = true,
    rolls = true,
    notes = true,
}

local function currentTimestamp()
    if GetServerTime then
        return GetServerTime()
    end
    return math.floor(GetTime and GetTime() or 0)
end

local function shortName(name)
    name = tostring(name or "")
    return name:match("^([^-]+)") or name
end

local function normalizePlayerSection(section)
    section = tostring(section or "overview"):lower()
    if playerProfileSections[section] then
        return section
    end
    return "overview"
end

local function playerRouteParams(playerName, section)
    return {
        playerName = playerName,
        section = normalizePlayerSection(section),
    }
end

local function addPlayerProfileTabs(parent, y, playerName, selectedSection)
    selectedSection = normalizePlayerSection(selectedSection)
    return Addon:AddRouteTabs(parent, y, {
        { key = "overview", label = "Overview", routeId = "memory.player", params = playerRouteParams(playerName, "overview"), width = 92, tooltip = "Reliability, risks, recent activity, and next actions." },
        { key = "gear", label = "Gear", routeId = "memory.player", params = playerRouteParams(playerName, "gear"), width = 70, tooltip = "Latest hoverable gear snapshot, enchants, gems, and gear history." },
        { key = "loot", label = "Loot", routeId = "memory.player", params = playerRouteParams(playerName, "loot"), width = 70, tooltip = "Won loot, wishlist, equipped state, and item tooltips." },
        { key = "attendance", label = "Attendance", routeId = "memory.player", params = playerRouteParams(playerName, "attendance"), width = 104, tooltip = "Raid attendance, misses, and recent raid cards." },
        { key = "rolls", label = "Rolls", routeId = "memory.player", params = playerRouteParams(playerName, "rolls"), width = 70, tooltip = "Average roll, high/low rolls, and recent roll distribution." },
        { key = "notes", label = "Notes", routeId = "memory.player", params = playerRouteParams(playerName, "notes"), width = 72, tooltip = "Private tags, local notes, and officer note links." },
    }, "memory.player", selectedSection)
end

local function progressColor(value)
    value = tonumber(value) or 0
    if value >= 0.8 then
        return UI.Theme.fel
    elseif value >= 0.5 then
        return UI.Theme.gold
    end
    return UI.Theme.ember
end

local function attendanceState(value)
    value = tonumber(value) or 0
    if value >= 80 then
        return "expanded"
    elseif value >= 50 then
        return "selected"
    elseif value > 0 then
        return "danger"
    end
    return "muted"
end

local function gearFreshness(gear)
    if not gear or not gear.capturedAt then
        return "No Gear", "muted", 0, "No latest inspected gear snapshot is stored."
    end
    local age = math.max(0, currentTimestamp() - tonumber(gear.capturedAt))
    if age <= 86400 then
        return "Fresh", "expanded", 1, "Latest gear was captured in the last 24 hours."
    elseif age <= 604800 then
        return "Recent", "selected", 0.62, "Latest gear is less than one week old."
    end
    return "Stale", "danger", 0.25, "Latest gear is older than one week. Inspect again before loot decisions."
end

local function addMetricCard(parent, label, value, detail, x, y, width, state, progress)
    local card = UI.Track(parent, UI.CreateCard(nil, parent, width or 140, 68, nil, state))
    card:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)

    local valueText = UI.CreateText(card, tostring(value or "0"), "GameFontNormalLarge", (width or 140) - 18, "LEFT")
    valueText:SetPoint("TOPLEFT", card, "TOPLEFT", 12, -9)
    valueText:SetTextColor(UI.Theme.gold.r, UI.Theme.gold.g, UI.Theme.gold.b, 1)

    local labelText = UI.CreateText(card, tostring(label or ""), "GameFontHighlightSmall", (width or 140) - 18, "LEFT")
    labelText:SetPoint("TOPLEFT", valueText, "BOTTOMLEFT", 0, -4)
    labelText:SetTextColor(UI.Theme.text.r, UI.Theme.text.g, UI.Theme.text.b, 1)

    if detail and detail ~= "" then
        UI.AddTooltip(card, label, detail)
    end
    if progress then
        local bar = UI.Track(card, UI.CreateProgressBar(nil, card, (width or 140) - 24, 8))
        bar:SetPoint("BOTTOMLEFT", card, "BOTTOMLEFT", 12, 8)
        bar:SetProgress(progress, progressColor(progress))
    end
    return card
end

local function addSideButton(parent, label, x, y, width, onClick, state)
    width = width or 88
    local contentWidth = parent._trcContentWidth or 300
    if x > 0 and x + width > contentWidth then
        x = 0
        y = y - 30
    end
    local button = UI.Track(parent, UI.CreateButton(nil, parent, label, width, 24))
    button:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    UI.SetButtonAccent(button, state)
    button:SetScript("OnClick", onClick)
    return x + width + 7, y
end

local function addAlertCard(parent, y, label, detail, state, routeId, params)
    local width = parent._trcContentWidth or 508
    local card = UI.Track(parent, UI.CreateCard(nil, parent, width, 62, nil, state))
    card:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
    if routeId then
        card:EnableMouse(true)
        card:SetScript("OnMouseUp", function(_, button)
            if button == "LeftButton" then
                Addon:NavigateToRoute(routeId, params)
            end
        end)
    end

    local title = UI.CreateText(card, tostring(label or ""), "GameFontNormal", width - 30, "LEFT")
    title:SetPoint("TOPLEFT", card, "TOPLEFT", 14, -10)
    title:SetTextColor(UI.Theme.gold.r, UI.Theme.gold.g, UI.Theme.gold.b, 1)

    local line = UI.CreateText(card, tostring(detail or ""), "GameFontHighlightSmall", width - 30, "LEFT")
    line:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -6)
    line:SetTextColor(UI.Theme.textMuted.r, UI.Theme.textMuted.g, UI.Theme.textMuted.b, 1)
    return y - 72
end

local function itemRouteParams(info)
    return {
        itemId = info.itemId,
        itemValue = info.itemLink or info.itemId,
    }
end

local function addPlayerItemCard(parent, y, item, title, detail, state, routeId)
    local width = parent._trcContentWidth or 508
    local card = UI.Track(parent, UI.CreateCard(nil, parent, width, 74, nil, state))
    card:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)

    local itemData = {
        itemId = item and item.itemId,
        itemLink = item and item.itemLink,
        itemName = item and (item.itemName or item.name),
        quality = item and item.quality,
        icon = item and item.icon,
        extraTooltipLines = item and item.extraTooltipLines,
        routeId = routeId or "tools.lootdecision",
        routeParams = itemRouteParams,
    }
    if UI.BindItemTooltip then
        UI.BindItemTooltip(card, itemData, {
            routeId = routeId or "tools.lootdecision",
            routeParams = itemRouteParams,
        })
    end

    local icon = UI.Track(card, UI.CreateLootItemButton(nil, card, itemData, 46))
    icon:SetPoint("TOPLEFT", card, "TOPLEFT", 14, -14)

    local titleText = UI.CreateText(card, tostring(title or itemData.itemName or itemData.itemId or "Unknown item"), "GameFontNormal", width - 84, "LEFT")
    titleText:SetPoint("TOPLEFT", card, "TOPLEFT", 72, -10)
    local visual = UI.GetItemVisualInfo and UI.GetItemVisualInfo(itemData) or nil
    if visual and visual.color then
        titleText:SetTextColor(visual.color.r, visual.color.g, visual.color.b, visual.color.a or 1)
    else
        titleText:SetTextColor(UI.Theme.gold.r, UI.Theme.gold.g, UI.Theme.gold.b, 1)
    end

    local line = UI.CreateText(card, tostring(detail or ""), "GameFontHighlightSmall", width - 84, "LEFT")
    line:SetPoint("TOPLEFT", titleText, "BOTTOMLEFT", 0, -7)
    line:SetTextColor(UI.Theme.textMuted.r, UI.Theme.textMuted.g, UI.Theme.textMuted.b, 1)
    return y - 84
end

local function rollAverageForPlayer(player)
    local rollAverage = player and player.roll100Count and player.roll100Count > 0 and player.roll100Average or (player and player.rollAverage)
    local rollCount = player and player.roll100Count and player.roll100Count > 0 and player.roll100Count or (player and player.rollCount)
    return rollAverage, rollCount
end

local function rollRangeText(roll)
    if roll and roll.minRoll and roll.maxRoll then
        return " (" .. tostring(roll.minRoll) .. "-" .. tostring(roll.maxRoll) .. ")"
    end
    return ""
end

local function rollOutcomeText(roll)
    if not roll or not roll.itemId then
        return "No Item"
    end
    if roll.rollWon == true or roll.rollOutcome == "won" then
        return "Won"
    end
    if roll.winnerName then
        return "Lost"
    end
    return "Unknown"
end

local function rollOutcomeState(roll)
    local outcome = rollOutcomeText(roll)
    if outcome == "Won" then
        return "expanded"
    elseif outcome == "Lost" then
        return "selected"
    elseif outcome == "Unknown" then
        return "muted"
    end
    return "muted"
end

local function addPlayerRollCard(parent, y, roll)
    local width = parent._trcContentWidth or 508
    local state = rollOutcomeState(roll)
    local card = UI.Track(parent, UI.CreateCard(nil, parent, width, 82, nil, state))
    card:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)

    local itemData = roll and roll.itemId and {
        itemId = roll.itemId,
        itemLink = roll.itemLink,
        itemName = roll.itemName,
        routeParams = itemRouteParams,
    } or nil
    if itemData and UI.BindItemTooltip then
        UI.BindItemTooltip(card, itemData, {
            routeId = "tools.lootdecision",
            routeParams = itemRouteParams,
        })
    end

    if itemData then
        local icon = UI.Track(card, UI.CreateLootItemButton(nil, card, itemData, 44))
        icon:SetPoint("TOPLEFT", card, "TOPLEFT", 14, -18)
    else
        local icon = card:CreateTexture(nil, "ARTWORK")
        icon:SetPoint("TOPLEFT", card, "TOPLEFT", 16, -20)
        icon:SetSize(40, 40)
        icon:SetTexture("Interface\\Icons\\INV_Misc_Dice_01")
        icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    end

    local title = itemData and tostring(roll.itemLink or roll.itemName or roll.itemId) or "Unlinked /roll"
    local titleText = UI.CreateText(card, title, "GameFontNormal", width - 184, "LEFT")
    titleText:SetPoint("TOPLEFT", card, "TOPLEFT", 70, -10)
    titleText:SetTextColor(UI.Theme.gold.r, UI.Theme.gold.g, UI.Theme.gold.b, 1)

    local outcomeBadge = UI.Track(card, UI.CreateBadge(card, rollOutcomeText(roll), 76, state))
    outcomeBadge:SetPoint("TOPRIGHT", card, "TOPRIGHT", -12, -10)

    local score = UI.CreateText(card, "Score " .. tostring(roll and roll.roll or "?") .. rollRangeText(roll), "GameFontHighlightSmall", 150, "LEFT")
    score:SetPoint("TOPLEFT", titleText, "BOTTOMLEFT", 0, -7)
    score:SetTextColor(UI.Theme.arcane.r, UI.Theme.arcane.g, UI.Theme.arcane.b, 1)

    local detail = formatDate(roll and roll.timestamp)
    if roll and roll.bossName then
        detail = detail .. " / " .. tostring(roll.bossName)
    elseif roll and roll.instanceName then
        detail = detail .. " / " .. tostring(roll.instanceName)
    end
    if roll and roll.winnerName then
        detail = detail .. " / winner " .. shortName(roll.winnerName)
    elseif not itemData then
        detail = detail .. " / no Gargul item context matched yet"
    end
    local line = UI.CreateText(card, detail, "GameFontHighlightSmall", width - 84, "LEFT")
    line:SetPoint("TOPLEFT", score, "BOTTOMLEFT", 0, -6)
    line:SetTextColor(UI.Theme.textMuted.r, UI.Theme.textMuted.g, UI.Theme.textMuted.b, 1)
    return y - 92
end

local function loadPlayerAvatarModel(frame, model, fallback, unit, token)
    if not frame or frame._trcAvatarToken ~= token or not model or not unit then
        return
    end
    if UnitExists and not UnitExists(unit) then
        model:Hide()
        fallback:Show()
        return
    end

    local ok = pcall(function()
        if model.ClearModel then
            model:ClearModel()
        end
        model:SetUnit(unit)
        if model.SetPortraitZoom then
            model:SetPortraitZoom(0.55)
        end
        if model.SetCamDistanceScale then
            model:SetCamDistanceScale(0.72)
        end
        if model.SetPosition then
            model:SetPosition(0, 0, 0)
        end
        if model.SetFacing then
            model:SetFacing(0.12)
        elseif model.SetRotation then
            model:SetRotation(0.12)
        end
    end)

    if ok then
        model:Show()
        fallback:Hide()
    else
        model:Hide()
        fallback:Show()
    end
end

local function createPlayerAvatar(parent, displayName, player, size)
    size = size or 66
    local frame = UI.Track(parent, UI.CreateCard(nil, parent, size, size, nil, player and "expanded" or "muted"))
    if frame.SetClipsChildren then
        frame:SetClipsChildren(true)
    end

    local fallback = UI.CreateText(frame, shortName(displayName):sub(1, 1):upper(), "GameFontNormalHuge", size - 6, "CENTER")
    fallback:SetPoint("CENTER", frame, "CENTER", 0, 0)
    if player then
        setClassColor(fallback, player.classFile)
    else
        fallback:SetTextColor(UI.Theme.textMuted.r, UI.Theme.textMuted.g, UI.Theme.textMuted.b, 1)
    end

    local unit = Addon.FindRaidMemoryUnitForPlayer and Addon:FindRaidMemoryUnitForPlayer(displayName)
    if not unit and player and player.name then
        unit = Addon.FindRaidMemoryUnitForPlayer and Addon:FindRaidMemoryUnitForPlayer(player.name)
    end
    if unit and CreateFrame then
        local model = CreateFrame("PlayerModel", nil, frame)
        model:SetPoint("TOPLEFT", frame, "TOPLEFT", 4, -4)
        model:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -4, 4)
        if model.EnableMouse then
            model:EnableMouse(false)
        end
        if model.SetClipsChildren then
            model:SetClipsChildren(true)
        end
        frame.model = model
        frame.unit = unit

        local token = {}
        frame._trcAvatarToken = token
        frame:SetScript("OnShow", function(self)
            loadPlayerAvatarModel(self, model, fallback, unit, token)
        end)
        loadPlayerAvatarModel(frame, model, fallback, unit, token)
        if C_Timer and C_Timer.After then
            C_Timer.After(0, function()
                loadPlayerAvatarModel(frame, model, fallback, unit, token)
            end)
            C_Timer.After(0.15, function()
                loadPlayerAvatarModel(frame, model, fallback, unit, token)
            end)
        end
        UI.AddTooltip(frame, shortName(displayName), "Live character model from the current raid or party unit.")
    else
        UI.AddTooltip(frame, shortName(displayName), "Player is not currently visible to the addon. Showing class initial fallback.")
    end

    return frame
end

local function renderPlayerDossierLeft(addon, parent, profile, displayName, section)
    parent._trcContentWidth = parent._trcContentWidth or 300
    local width = parent._trcContentWidth
    local player = profile and profile.player or nil
    local y = -4

    local hero = UI.Track(parent, UI.CreateCard(nil, parent, width, 142, nil, player and (tagStates[player.tag] or "selected") or "muted"))
    hero:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)

    local avatar = createPlayerAvatar(hero, displayName, player, 66)
    avatar:SetPoint("TOPLEFT", hero, "TOPLEFT", 14, -16)

    local name = UI.CreateText(hero, shortName(displayName), "GameFontNormalLarge", width - 102, "LEFT")
    name:SetPoint("TOPLEFT", hero, "TOPLEFT", 94, -16)
    if player then
        setClassColor(name, player.classFile)
    else
        name:SetTextColor(UI.Theme.gold.r, UI.Theme.gold.g, UI.Theme.gold.b, 1)
    end

    local realm = displayName:match("%-(.+)$")
    local subtitle = UI.CreateText(hero, tostring(realm or "Local profile"), "GameFontHighlightSmall", width - 102, "LEFT")
    subtitle:SetPoint("TOPLEFT", name, "BOTTOMLEFT", 0, -7)
    subtitle:SetTextColor(UI.Theme.textMuted.r, UI.Theme.textMuted.g, UI.Theme.textMuted.b, 1)

    local classBadge = UI.Track(hero, UI.CreateBadge(hero, tostring(player and player.classFile or "Unknown"), 92, player and "expanded" or "muted"))
    classBadge:SetPoint("TOPLEFT", hero, "TOPLEFT", 94, -70)
    local tagBadge = UI.Track(hero, UI.CreateBadge(hero, tagLabel(player), 82, player and tagStates[player.tag] or "muted"))
    tagBadge:SetPoint("LEFT", classBadge, "RIGHT", 6, 0)

    local lastSeen = UI.CreateText(hero, player and ("Last: " .. formatDate(player.lastSeenAt)) or "No saved profile yet", "GameFontDisableSmall", width - 28, "LEFT")
    lastSeen:SetPoint("BOTTOMLEFT", hero, "BOTTOMLEFT", 14, 12)
    lastSeen:SetTextColor(UI.Theme.textMuted.r, UI.Theme.textMuted.g, UI.Theme.textMuted.b, 1)
    y = y - 154

    if not profile or profile.missing then
        addMetricCard(parent, "Profile", "Missing", "Scan the raid or click a known player first.", 0, y, width, "muted", 0)
        return
    end

    local reliability = addon.GetRaidMemoryPlayerReliability and addon:GetRaidMemoryPlayerReliability(displayName) or { score = 0, label = "Unknown", state = "muted", reasons = {} }
    local rollAverage, rollCount = rollAverageForPlayer(player)
    local gearLabel, gearState, gearProgress, gearHelp = gearFreshness(profile.latestGear)

    addMetricCard(parent, "Attendance", formatPercent(profile.attendanceRate or 0), tostring(profile.attendedCount or 0) .. "/" .. tostring(profile.totalSessions or 0) .. " recorded raid(s).", 0, y, 144, attendanceState(profile.attendanceRate), (profile.attendanceRate or 0) / 100)
    addMetricCard(parent, "Trust", tostring(reliability.score or 0), tostring(reliability.label or "Unknown") .. ": " .. table.concat(reliability.reasons or {}, " / "), 154, y, 146, reliability.state, (tonumber(reliability.score) or 0) / 100)
    y = y - 78
    addMetricCard(parent, "Loot", tostring(player.lootCount or 0), "Tracked epic awards won by this player.", 0, y, 144, (player.lootCount or 0) > 0 and "selected" or "muted", nil)
    addMetricCard(parent, "Roll Avg", rollCount and formatNumber(rollAverage) or "None", tostring(rollCount or 0) .. " tracked roll(s).", 154, y, 146, rollCount and "selected" or "muted", rollAverage and math.min(1, (rollAverage or 0) / 100) or 0)
    y = y - 78
    addMetricCard(parent, "Gear", gearLabel, gearHelp, 0, y, width, gearState, gearProgress)
    y = y - 84

    local x = 0
    x, y = addSideButton(parent, "Inspect", x, y, 82, function()
        local ok, message = Addon:RequestRaidMemoryPlayerGearScan(displayName)
        Addon:Print(message)
        if ok and C_Timer and C_Timer.After then
            C_Timer.After(1.2, function()
                Addon:NavigateToRoute("memory.player", playerRouteParams(displayName, section), { replace = true })
            end)
        else
            Addon:NavigateToRoute("memory.player", playerRouteParams(displayName, section), { replace = true })
        end
    end, "selected")
    x, y = addSideButton(parent, "Toxic", x, y, 70, function()
        local _, message = Addon:SetRaidMemoryTag(displayName, "toxic")
        Addon:Print(message)
        Addon:NavigateToRoute("memory.player", playerRouteParams(displayName, section), { replace = true })
    end, "danger")
    x, y = addSideButton(parent, "Good", x, y, 66, function()
        local _, message = Addon:SetRaidMemoryTag(displayName, "good")
        Addon:Print(message)
        Addon:NavigateToRoute("memory.player", playerRouteParams(displayName, section), { replace = true })
    end, "expanded")
    x, y = addSideButton(parent, "Clear", x, y, 66, function()
        local _, message = Addon:SetRaidMemoryTag(displayName, "clear")
        Addon:Print(message)
        Addon:NavigateToRoute("memory.player", playerRouteParams(displayName, section), { replace = true })
    end, "muted")
    x, y = addSideButton(parent, "Compare", x, y, 86, function()
        Addon:NavigateToRoute("tools.playercompare", { leftPlayer = displayName })
    end, "expanded")
    x, y = addSideButton(parent, "Notes", x, y, 72, function()
        Addon:NavigateToRoute("memory.player", playerRouteParams(displayName, "notes"), { replace = true })
    end, "selected")
end

local function playerBossDpsSummary(rows)
    local total = 0
    local count = 0
    local flags = 0
    for _, row in ipairs(rows or {}) do
        if row.dps then
            total = total + (tonumber(row.dps) or 0)
            count = count + 1
        end
        if row.state == "danger" or row.state == "selected" then
            flags = flags + 1
        end
    end
    return count > 0 and (total / count) or nil, count, flags
end

local function playerBossDpsDetail(row)
    local parts = {
        tostring(row.success and "Kill" or "Wipe"),
        "DPS " .. formatWhole(row.dps),
        "total " .. formatWhole(row.total),
        "duration " .. formatDuration(row.duration),
    }
    if row.ratio then
        table.insert(parts, formatPercent(row.ratio * 100) .. " of pull avg")
    end
    if row.activeSeconds then
        table.insert(parts, "active " .. formatDuration(row.activeSeconds))
    end
    if row.topSpell then
        table.insert(parts, "top spell " .. tostring(row.topSpell.name or row.topSpell.key or "Unknown"))
    end
    if row.topTarget then
        table.insert(parts, "target " .. tostring(row.topTarget.name or row.topTarget.key or "Encounter"))
    end
    if row.petDamage and row.petDamage > 0 then
        table.insert(parts, "pet " .. formatWhole(row.petDamage))
    end
    table.insert(parts, tostring(row.note or "Boss damage evidence saved."))
    return table.concat(parts, " / ")
end

local function renderPlayerOverview(addon, parent, profile, displayName, checks, startY)
    local player = profile.player
    local width = parent._trcContentWidth or 508
    local y = addHeader(parent, "At A Glance", startY or -4)
    local reliability = addon.GetRaidMemoryPlayerReliability and addon:GetRaidMemoryPlayerReliability(displayName) or { score = 0, label = "Unknown", state = "muted", reasons = {} }
    local rollAverage, rollCount = rollAverageForPlayer(player)
    local gearLabel, gearState, gearProgress = gearFreshness(profile.latestGear)
    local averageBossDps, bossDpsCount, bossDpsFlags = playerBossDpsSummary(profile.bossDps)

    local cardWidth = math.floor((width - 10) / 2)
    addMetricCard(parent, "Reliability", tostring(reliability.score or 0) .. "/100", tostring(reliability.label or "Unknown"), 0, y, cardWidth, reliability.state, (tonumber(reliability.score) or 0) / 100)
    addMetricCard(parent, "Attendance", formatPercent(profile.attendanceRate or 0), tostring(profile.attendedCount or 0) .. "/" .. tostring(profile.totalSessions or 0) .. " raids.", cardWidth + 10, y, cardWidth, attendanceState(profile.attendanceRate), (profile.attendanceRate or 0) / 100)
    y = y - 78
    addMetricCard(parent, "Loot Won", tostring(player.lootCount or 0), "Tracked epic awards.", 0, y, cardWidth, (player.lootCount or 0) > 0 and "selected" or "muted", nil)
    addMetricCard(parent, "Gear", gearLabel, "Latest inspected gear state.", cardWidth + 10, y, cardWidth, gearState, gearProgress)
    y = y - 78
    addMetricCard(parent, "Boss DPS", averageBossDps and formatWhole(averageBossDps) or "None", tostring(bossDpsCount or 0) .. " saved boss-damage pull(s).", 0, y, cardWidth, averageBossDps and "expanded" or "muted", nil)
    addMetricCard(parent, "Training", tostring(bossDpsFlags or 0), "Recent boss-DPS rows that need coaching or uptime review.", cardWidth + 10, y, cardWidth, bossDpsFlags > 0 and "danger" or (averageBossDps and "expanded" or "muted"), nil)
    y = y - 88

    y = addHeader(parent, "Signals", y)
    local hasSignal = false
    if player.tag == "toxic" or player.tag == "avoid" then
        hasSignal = true
        y = addAlertCard(parent, y, tagLabel(player) .. " tag", tostring(player.note or "Private local warning for this player."), tagStates[player.tag], "memory.player", playerRouteParams(displayName, "notes"))
    end
    if reliability.reasons and #reliability.reasons > 0 then
        hasSignal = true
        y = addAlertCard(parent, y, "Trust reasons", table.concat(reliability.reasons, " / "), reliability.state, nil, nil)
    end
    if checks.noGear then
        hasSignal = true
        y = addAlertCard(parent, y, "No gear snapshot", "Inspect the player nearby to enable hoverable gear and loot fit checks.", "selected", "memory.player", playerRouteParams(displayName, "gear"))
    elseif #checks.missingEnchantSlots > 0 then
        hasSignal = true
        y = addAlertCard(parent, y, "Missing enchant signals", tostring(#checks.missingEnchantSlots) .. " enchantable slot(s) look unenchanted.", "danger", "memory.player", playerRouteParams(displayName, "gear"))
    end
    if #checks.wonNotEquipped > 0 then
        hasSignal = true
        y = addAlertCard(parent, y, "Won but not equipped", tostring(#checks.wonNotEquipped) .. " won item(s) are not in the latest gear snapshot.", "selected", "memory.player", playerRouteParams(displayName, "loot"))
    end
    if not hasSignal then
        y = addAlertCard(parent, y, "No major risk signals", "No toxic/avoid tag, no obvious gear issue, and no won-not-equipped signal.", "expanded", nil, nil)
    end
    y = y - 8

    y = addHeader(parent, "Boss DPS Training History", y)
    if #(profile.bossDps or {}) == 0 then
        y = addAlertCard(parent, y, "No boss DPS logs yet", "Future recorded boss pulls will attach boss/add damage, DPS, active time, top spell, target split, and coaching flags to this player.", "muted", nil, nil)
    else
        for index, row in ipairs(profile.bossDps or {}) do
            if index > 8 then break end
            local label = tostring(row.encounterName or "Boss") .. " - " .. tostring(row.raidName or "Raid")
            y = addAlertCard(parent, y, label, playerBossDpsDetail(row), row.state or "expanded", "memory.pullreport", {
                sessionId = row.sessionId,
                encounterId = row.encounterId,
                pullId = row.pullId,
            })
        end
    end
    y = y - 8

    y = addHeader(parent, "Recent Activity", y)
    local added = 0
    if profile.latestGear then
        added = added + 1
        y = addAlertCard(parent, y, "Gear snapshot", formatDate(profile.latestGear.capturedAt) .. " / " .. tostring(profile.latestGear.instanceName or "Unknown raid"), gearState, "memory.player", playerRouteParams(displayName, "gear"))
    end
    for index, entry in ipairs(profile.loot or {}) do
        if index > 3 then break end
        added = added + 1
        y = addPlayerItemCard(parent, y, entry, tostring(entry.itemName or entry.itemLink or entry.itemId), formatDate(entry.timestamp) .. " / " .. tostring(entry.bossName or entry.raidName or "Raid loot"), "selected", "tools.lootdecision")
    end
    for index, roll in ipairs(profile.rolls or {}) do
        if index > 3 then break end
        added = added + 1
        local outcome = rollOutcomeText(roll)
        local itemText = roll.itemName or roll.itemLink or roll.itemId
        local detail = itemText and ("For " .. tostring(itemText) .. " / " .. outcome) or "No Gargul item context matched yet"
        if roll.winnerName then
            detail = detail .. " / winner " .. shortName(roll.winnerName)
        end
        y = addAlertCard(parent, y, "Score " .. tostring(roll.roll) .. rollRangeText(roll), formatDate(roll.timestamp) .. " / " .. detail, rollOutcomeState(roll), roll.itemId and "tools.lootdecision" or nil, roll.itemId and { itemId = roll.itemId, itemValue = roll.itemLink or roll.itemId } or nil)
    end
    if added == 0 then
        y = addAlertCard(parent, y, "No activity yet", "This profile has no loot, gear, or rolls recorded yet.", "muted", nil, nil)
    end
    parent:SetHeight(math.max(900, math.abs(y) + 80))
    return y
end

local function renderPlayerGear(addon, parent, profile, displayName, checks, startY)
    local width = parent._trcContentWidth or 508
    local y = addHeader(parent, "Latest Known Gear", startY or -4)
    local gear = profile.latestGear
    if not gear then
        y = addAlertCard(parent, y, "No inspected gear snapshot", "Use Inspect while the player is nearby and inspectable.", "selected", nil, nil)
        parent:SetHeight(math.max(900, math.abs(y) + 80))
        return y
    end

    local gearLabel, gearState, _, gearHelp = gearFreshness(gear)
    y = addAlertCard(parent, y, gearLabel .. " gear snapshot", formatDate(gear.capturedAt) .. " / " .. tostring(gear.instanceName or "Unknown raid") .. " / " .. tostring(gear.itemCount or #(gear.items or {})) .. " item(s). " .. gearHelp, gearState, nil, nil)

    local missingBySlot = {}
    for _, missing in ipairs(checks.missingEnchantSlots or {}) do
        missingBySlot[missing.slotId] = true
        missingBySlot[missing.slotName] = true
    end

    local itemsBySlot = {}
    for _, item in ipairs(gear.items or {}) do
        if item.slotId then
            itemsBySlot[tonumber(item.slotId)] = item
        end
    end

    local cardWidth = math.floor((width - 10) / 2)
    local cardHeight = 104
    local column = 0
    local rowY = y
    for _, slot in ipairs(getGearSlots()) do
        local slotId = tonumber(slot.id)
        local item = itemsBySlot[slotId]
        local missing = item and (missingBySlot[item.slotId] == true or missingBySlot[item.slotName] == true)
        local statusText, state, statusHelp = gearStatus(item, missing)
        local itemData
        if item then
            itemData = {
                itemId = item.itemId,
                itemLink = item.itemLink,
                itemName = item.itemName,
                quality = item.quality,
                icon = item.icon,
                extraTooltipLines = gearTooltipLines(slot, item, gear, missing, statusHelp),
                routeParams = itemRouteParams,
            }
        else
            itemData = {
                itemName = tostring(slot.name or "Empty slot") .. " not captured",
                icon = gearSlotTextures[slotId] or "Interface\\Icons\\INV_Misc_QuestionMark",
                extraTooltipLines = gearTooltipLines(slot, nil, gear, false, statusHelp),
            }
        end

        local card = UI.Track(parent, UI.CreateCard(nil, parent, cardWidth, cardHeight, nil, state))
        card:SetPoint("TOPLEFT", parent, "TOPLEFT", column * (cardWidth + 10), rowY)
        if UI.BindItemTooltip then
            UI.BindItemTooltip(card, itemData, {
                routeId = item and "tools.lootdecision" or false,
                routeParams = itemRouteParams,
            })
        end

        local icon = UI.Track(card, UI.CreateLootItemButton(nil, card, itemData, 42))
        icon:SetPoint("TOPLEFT", card, "TOPLEFT", 12, -22)

        local status = UI.Track(card, UI.CreateBadge(card, statusText, 82, state))
        status:SetPoint("TOPRIGHT", card, "TOPRIGHT", -9, -8)

        local slotText = UI.CreateText(card, tostring(slot.name or slot.id), "GameFontHighlightSmall", cardWidth - 112, "LEFT")
        slotText:SetPoint("TOPLEFT", card, "TOPLEFT", 64, -10)
        slotText:SetTextColor(UI.Theme.gold.r, UI.Theme.gold.g, UI.Theme.gold.b, 1)

        local itemText = UI.CreateText(card, tostring(item and (item.itemName or item.itemId) or "No item captured"), "GameFontHighlightSmall", cardWidth - 78, "LEFT")
        itemText:SetPoint("TOPLEFT", slotText, "BOTTOMLEFT", 0, -7)
        local visual = UI.GetItemVisualInfo and UI.GetItemVisualInfo(itemData) or nil
        if visual and visual.color then
            itemText:SetTextColor(visual.color.r, visual.color.g, visual.color.b, visual.color.a or 1)
        else
            itemText:SetTextColor(UI.Theme.text.r, UI.Theme.text.g, UI.Theme.text.b, 1)
        end

        local detailText = item and gearEnhancementText(item) or ""
        if detailText == "" then
            detailText = statusHelp
        end
        local detail = UI.CreateText(card, detailText, "GameFontDisableSmall", cardWidth - 24, "LEFT")
        detail:SetPoint("BOTTOMLEFT", card, "BOTTOMLEFT", 12, 10)
        detail:SetTextColor(state == "danger" and UI.Theme.ember.r or UI.Theme.textMuted.r, state == "danger" and UI.Theme.ember.g or UI.Theme.textMuted.g, state == "danger" and UI.Theme.ember.b or UI.Theme.textMuted.b, 1)

        column = column + 1
        if column >= 2 then
            column = 0
            rowY = rowY - cardHeight - 10
        end
    end
    if column > 0 then
        rowY = rowY - cardHeight - 10
    end
    y = rowY - 8

    y = addHeader(parent, "Gear History", y)
    local history = profile.player.gearHistory or {}
    if #history == 0 then
        y = addAlertCard(parent, y, "No saved history", "Future inspected snapshots will appear here.", "muted", nil, nil)
    else
        for index, snapshot in ipairs(history) do
            if index > 5 then break end
            y = addAlertCard(parent, y, "Snapshot " .. tostring(index), formatDate(snapshot.capturedAt) .. " / " .. tostring(snapshot.instanceName or "Unknown raid") .. " / " .. tostring(snapshot.itemCount or #(snapshot.items or {})) .. " item(s)", index == 1 and "selected" or "muted", nil, nil)
        end
    end
    parent:SetHeight(math.max(1500, math.abs(y) + 80))
    return y
end

local function renderPlayerLoot(addon, parent, profile, displayName, checks, startY)
    local y = addHeader(parent, "Loot Won", startY or -4)
    if not profile.loot or #profile.loot == 0 then
        y = addAlertCard(parent, y, "No tracked epic loot", "No English/Gargul epic award is attached to this player yet.", "muted", nil, nil)
    else
        for index, entry in ipairs(profile.loot) do
            if index > 24 then
                y = addAlertCard(parent, y, "More loot", tostring(#profile.loot - 24) .. " additional item(s) are stored in history.", "muted", nil, nil)
                break
            end
            local detail = formatDate(entry.timestamp) .. " / " .. tostring(entry.bossName or entry.raidName or "Raid")
            if entry.cost then
                detail = detail .. " / cost " .. tostring(entry.cost)
            end
            y = addPlayerItemCard(parent, y, entry, tostring(entry.itemName or entry.itemLink or entry.itemId), detail, "selected", "tools.lootdecision")
        end
    end
    y = y - 8

    y = addHeader(parent, "Wishlist", y)
    local wishes = addon:GetRaidMemoryPlayerWishlist(displayName, 30)
    if #wishes == 0 then
        y = addAlertCard(parent, y, "No wishlist", "Use /coach wish " .. shortName(displayName) .. " <item link> <note> to add soft reserves.", "muted", nil, nil)
    else
        for _, wish in ipairs(wishes) do
            local winners = addon.GetRaidMemoryItemWinners and addon:GetRaidMemoryItemWinners(wish.itemId, 3) or {}
            local winnerText = #winners > 0 and (" / won by " .. namesLine(winners, 3)) or " / no local winner yet"
            local noteText = wish.note and wish.note ~= "" and (" / " .. tostring(wish.note)) or ""
            local equipped = false
            for _, item in ipairs((profile.latestGear and profile.latestGear.items) or {}) do
                if tonumber(item.itemId) == tonumber(wish.itemId) then
                    equipped = true
                    break
                end
            end
            y = addPlayerItemCard(parent, y, wish, tostring(wish.itemName or wish.itemLink or wish.itemId), (equipped and "Equipped" or "Still needed") .. noteText .. winnerText, equipped and "expanded" or "selected", "tools.lootdecision")
        end
    end
    y = y - 8

    y = addHeader(parent, "Loot Fit Checks", y)
    if checks.noGear then
        y = addAlertCard(parent, y, "No gear comparison", "Inspect this player before comparing won loot to equipped items.", "selected", "memory.player", playerRouteParams(displayName, "gear"))
    elseif #checks.wonNotEquipped == 0 then
        y = addAlertCard(parent, y, "Won loot appears equipped or obsolete", "No won item in local history is missing from the latest gear snapshot.", "expanded", nil, nil)
    else
        for _, entry in ipairs(checks.wonNotEquipped) do
            y = addPlayerItemCard(parent, y, entry, tostring(entry.itemName or entry.itemLink or entry.itemId), "Won but not visible in latest gear snapshot.", "selected", "tools.lootdecision")
        end
    end
    parent:SetHeight(math.max(1400, math.abs(y) + 80))
    return y
end

local function renderPlayerAttendance(parent, profile, displayName, startY)
    local y = addHeader(parent, "Raid Attendance", startY or -4)
    if profile.totalSessions == 0 then
        y = addAlertCard(parent, y, "No recorded raids", "This player has no valid 10+ player supported raid history yet.", "muted", nil, nil)
        parent:SetHeight(math.max(900, math.abs(y) + 80))
        return y
    end

    y = addAlertCard(parent, y, "Attendance", tostring(profile.attendedCount) .. "/" .. tostring(profile.totalSessions) .. " recorded raid(s) / " .. formatPercent(profile.attendanceRate), attendanceState(profile.attendanceRate), nil, nil)
    if profile.alwaysRaided then
        y = addAlertCard(parent, y, "Always present", "This player appears in every valid recorded raid.", "expanded", nil, nil)
    elseif profile.missedCount > 0 then
        y = addAlertCard(parent, y, "Missed raids", tostring(profile.missedCount) .. " missed raid(s) in the current local history.", "selected", nil, nil)
    end
    y = y - 8

    y = addHeader(parent, "Recent Raid Cards", y)
    local combined = {}
    for _, session in ipairs(profile.attendedSessions or {}) do
        session.present = true
        table.insert(combined, session)
    end
    for _, session in ipairs(profile.missedSessions or {}) do
        session.present = false
        table.insert(combined, session)
    end
    table.sort(combined, function(left, right)
        return (left.startedAt or 0) > (right.startedAt or 0)
    end)
    for index, session in ipairs(combined) do
        if index > 24 then
            y = addAlertCard(parent, y, "More raids", tostring(#combined - 24) .. " older raid(s) hidden from this view.", "muted", nil, nil)
            break
        end
        local state = session.present and "expanded" or "danger"
        local status = session.present and "Present" or "Missed"
        local detail = formatDate(session.startedAt) .. " / " .. tostring(session.instanceName or "Unknown raid") .. " / bosses " .. tostring(session.bossKills or 0) .. " / loot " .. tostring(session.lootCount or 0)
        y = addAlertCard(parent, y, status, detail, state, session.id and "memory.session" or nil, session.id and { sessionId = session.id } or nil)
    end
    parent:SetHeight(math.max(1400, math.abs(y) + 80))
    return y
end

local function renderPlayerRolls(parent, profile, startY)
    local player = profile.player
    local y = addHeader(parent, "Roll Performance", startY or -4)
    local rollAverage, rollCount = rollAverageForPlayer(player)
    if not rollCount or rollCount == 0 then
        y = addAlertCard(parent, y, "No rolls tracked", "System /roll results for this player will appear here.", "muted", nil, nil)
        parent:SetHeight(math.max(900, math.abs(y) + 80))
        return y
    end

    local width = parent._trcContentWidth or 508
    local cardWidth = math.floor((width - 10) / 2)
    addMetricCard(parent, "Average", formatNumber(rollAverage), tostring(rollCount) .. " tracked roll(s).", 0, y, cardWidth, "selected", math.min(1, (rollAverage or 0) / 100))
    addMetricCard(parent, "High / Low", tostring(player.highestRoll or "?") .. " / " .. tostring(player.lowestRoll or "?"), "Best and worst tracked roll.", cardWidth + 10, y, cardWidth, "expanded", nil)
    y = y - 88

    y = addHeader(parent, "Distribution", y)
    local buckets = {
        { label = "1-20", min = 1, max = 20, count = 0 },
        { label = "21-40", min = 21, max = 40, count = 0 },
        { label = "41-60", min = 41, max = 60, count = 0 },
        { label = "61-80", min = 61, max = 80, count = 0 },
        { label = "81-100", min = 81, max = 100, count = 0 },
    }
    for _, roll in ipairs(profile.rolls or player.recentRolls or {}) do
        local value = tonumber(roll.roll)
        if value then
            for _, bucket in ipairs(buckets) do
                if value >= bucket.min and value <= bucket.max then
                    bucket.count = bucket.count + 1
                    break
                end
            end
        end
    end
    local maxCount = 1
    for _, bucket in ipairs(buckets) do
        maxCount = math.max(maxCount, bucket.count)
    end
    for _, bucket in ipairs(buckets) do
        local card = UI.Track(parent, UI.CreateCard(nil, parent, width, 42, nil, bucket.count > 0 and "selected" or "muted"))
        card:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
        local label = UI.CreateText(card, bucket.label, "GameFontNormal", 72, "LEFT")
        label:SetPoint("LEFT", card, "LEFT", 14, 0)
        label:SetTextColor(UI.Theme.gold.r, UI.Theme.gold.g, UI.Theme.gold.b, 1)
        local bar = UI.Track(card, UI.CreateProgressBar(nil, card, width - 130, 10))
        bar:SetPoint("LEFT", label, "RIGHT", 10, 0)
        bar:SetProgress(bucket.count / maxCount, progressColor(bucket.count / maxCount))
        local count = UI.CreateText(card, tostring(bucket.count), "GameFontHighlightSmall", 32, "RIGHT")
        count:SetPoint("RIGHT", card, "RIGHT", -12, 0)
        y = y - 50
    end
    y = y - 8

    y = addHeader(parent, "Recent Rolls", y)
    local contextual = 0
    for index, roll in ipairs(profile.rolls or {}) do
        if index > 16 then break end
        if roll.itemId then
            contextual = contextual + 1
        end
        y = addPlayerRollCard(parent, y, roll)
    end
    if contextual == 0 then
        y = addAlertCard(parent, y, "No item context matched yet", "Roll item context is attached from Gargul final awards and nearby system /roll messages.", "muted", nil, nil)
    end
    parent:SetHeight(math.max(1200, math.abs(y) + 80))
    return y
end

local function renderPlayerNotes(addon, parent, profile, displayName, startY)
    local player = profile.player
    local y = addHeader(parent, "Private Player Notes", startY or -4)
    local noteInput = UI.Track(parent, CreateFrame("EditBox", nil, parent, "InputBoxTemplate"))
    noteInput:SetSize((parent._trcContentWidth or 508) - 150, 24)
    noteInput:SetAutoFocus(false)
    noteInput:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
    noteInput:SetText(player.note or "")

    local save = UI.Track(parent, UI.CreateButton(nil, parent, "Save Tag Note", 128, 24))
    save:SetPoint("LEFT", noteInput, "RIGHT", 10, 0)
    UI.SetButtonAccent(save, "selected")
    save:SetScript("OnClick", function()
        local tag = player.tag or "note"
        local _, message = Addon:SetRaidMemoryTag(displayName, tag, noteInput:GetText())
        Addon:Print(message)
        Addon:NavigateToRoute("memory.player", playerRouteParams(displayName, "notes"), { replace = true })
    end)
    y = y - 42

    y = addAlertCard(parent, y, "Current tag", tagLabel(player), tagStates[player.tag] or "muted", nil, nil)
    if player.note and player.note ~= "" then
        y = addAlertCard(parent, y, "Tag note", player.note, tagStates[player.tag] or "selected", nil, nil)
    end
    local officerNote = addon.GetOfficerNote and addon:GetOfficerNote("player", displayName) or nil
    if officerNote and officerNote.note and officerNote.note ~= "" then
        y = addAlertCard(parent, y, "Officer note", officerNote.note, "selected", "tools.officernotes", { kind = "player", key = displayName, playerName = displayName })
    else
        y = addAlertCard(parent, y, "Officer note", "No officer note saved yet.", "muted", "tools.officernotes", { kind = "player", key = displayName, playerName = displayName })
    end
    y = y - 8

    y = addHeader(parent, "Tag Actions", y)
    local x = 0
    x, y = addWrappedButton(parent, "Toxic", x, y, 72, function()
        local _, message = Addon:SetRaidMemoryTag(displayName, "toxic", noteInput:GetText())
        Addon:Print(message)
        Addon:NavigateToRoute("memory.player", playerRouteParams(displayName, "notes"), { replace = true })
    end, "danger")
    x, y = addWrappedButton(parent, "Avoid", x, y, 70, function()
        local _, message = Addon:SetRaidMemoryTag(displayName, "avoid", noteInput:GetText())
        Addon:Print(message)
        Addon:NavigateToRoute("memory.player", playerRouteParams(displayName, "notes"), { replace = true })
    end, "selected")
    x, y = addWrappedButton(parent, "Good", x, y, 66, function()
        local _, message = Addon:SetRaidMemoryTag(displayName, "good", noteInput:GetText())
        Addon:Print(message)
        Addon:NavigateToRoute("memory.player", playerRouteParams(displayName, "notes"), { replace = true })
    end, "expanded")
    x, y = addWrappedButton(parent, "Reliable", x, y, 86, function()
        local _, message = Addon:SetRaidMemoryTag(displayName, "reliable", noteInput:GetText())
        Addon:Print(message)
        Addon:NavigateToRoute("memory.player", playerRouteParams(displayName, "notes"), { replace = true })
    end, "expanded")
    x, y = addWrappedButton(parent, "Clear", x, y, 66, function()
        local _, message = Addon:SetRaidMemoryTag(displayName, "clear")
        Addon:Print(message)
        Addon:NavigateToRoute("memory.player", playerRouteParams(displayName, "notes"), { replace = true })
    end, "muted")
    y = y - 44
    parent:SetHeight(math.max(900, math.abs(y) + 80))
    return y
end

function Addon:ShowRaidMemoryPlayerProfile(playerName, options)
    options = options or {}
    local profile = self:GetRaidMemoryPlayerProfile(playerName)
    local player = profile and profile.player or nil
    local displayName = player and tostring(player.name) or tostring(playerName or "Unknown player")
    local params = options.routeParams or playerRouteParams(displayName, options.section or "overview")
    params.playerName = params.playerName or displayName
    params.section = normalizePlayerSection(params.section)

    local frame = self:CreateEncyclopedia()
    frame:Show()
    local route = { kind = "route", id = options.routeId or "memory.player", params = params }
    self:PushMainView(route, options)
    self.currentMainRoute = route
    self.selectedMainTab = "memory"
    self:RefreshHeaderTabs()

    local _, left, parent, scrollFrame = self:UseBossGuideContent()
    left._trcContentWidth = 300
    parent._trcContentWidth = 508

    renderPlayerDossierLeft(self, left, profile, displayName, params.section)

    local y = -4
    local title = UI.Track(parent, UI.CreateText(parent, "Player Dossier", "GameFontNormalHuge", 300, "LEFT"))
    title:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
    title:SetTextColor(UI.Theme.gold.r, UI.Theme.gold.g, UI.Theme.gold.b, 1)

    local subtitle = UI.Track(parent, UI.CreateText(parent, shortName(displayName), "GameFontHighlight", 300, "LEFT"))
    subtitle:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -6)
    if player then
        setClassColor(subtitle, player.classFile)
    else
        subtitle:SetTextColor(UI.Theme.textMuted.r, UI.Theme.textMuted.g, UI.Theme.textMuted.b, 1)
    end

    local back = UI.Track(parent, UI.CreateButton(nil, parent, "Players", 78, 24))
    back:SetPoint("TOPRIGHT", parent, "TOPRIGHT", 0, y)
    UI.SetButtonAccent(back, "expanded")
    back:SetScript("OnClick", function()
        Addon:NavigateToRoute("memory.players", nil, { replace = true })
    end)

    local inspect = UI.Track(parent, UI.CreateButton(nil, parent, "Inspect", 78, 24))
    inspect:SetPoint("RIGHT", back, "LEFT", -8, 0)
    UI.SetButtonAccent(inspect, "selected")
    inspect:SetScript("OnClick", function()
        local ok, message = Addon:RequestRaidMemoryPlayerGearScan(displayName)
        Addon:Print(message)
        if ok and C_Timer and C_Timer.After then
            C_Timer.After(1.2, function()
                Addon:NavigateToRoute("memory.player", playerRouteParams(displayName, params.section), { replace = true })
            end)
        else
            Addon:NavigateToRoute("memory.player", playerRouteParams(displayName, params.section), { replace = true })
        end
    end)

    y = y - 52
    if self.RenderRouteBreadcrumbs then
        y = self:RenderRouteBreadcrumbs(parent, y, route)
    end
    y = addPlayerProfileTabs(parent, y, displayName, params.section)

    if not profile or profile.missing then
        y = addAlertCard(parent, y, "No saved profile", "Scan a supported 10+ player raid or click a known player from Raid Memory.", "muted", "memory.players", nil)
        parent:SetHeight(math.max(900, math.abs(y) + 80))
        scrollFrame:SetVerticalScroll(options.restoreScroll or 0)
        return
    end

    local checks = self:GetRaidMemoryPlayerGearChecks(displayName)

    if params.section == "gear" then
        y = renderPlayerGear(self, parent, profile, displayName, checks, y)
    elseif params.section == "loot" then
        y = renderPlayerLoot(self, parent, profile, displayName, checks, y)
    elseif params.section == "attendance" then
        y = renderPlayerAttendance(parent, profile, displayName, y)
    elseif params.section == "rolls" then
        y = renderPlayerRolls(parent, profile, y)
    elseif params.section == "notes" then
        y = renderPlayerNotes(self, parent, profile, displayName, y)
    else
        y = renderPlayerOverview(self, parent, profile, displayName, checks, y)
    end

    parent:SetHeight(math.max(parent:GetHeight() or 0, math.abs(y or 0) + 80))
    scrollFrame:SetVerticalScroll(options.restoreScroll or 0)
end

function Addon:ShowRaidMemoryIntelligence(options)
    if self.RecordRaidMemoryRoster then
        self:RecordRaidMemoryRoster("raid intel")
    end

    local frame, parent, y = self:BeginMainTab("memory", "Raid Intel", 2600, memoryRouteOptions("memory.intel", options))
    local compare = self:GetRaidMemoryRosterCompare()
    local reliabilityRows = self:GetRaidMemoryReliabilityRows(12)
    local attendanceRows = self:GetRaidMemoryAttendanceRows(12)
    local bossRows = self:GetRaidMemoryBossFarmRows(12)
    local fairnessRows = self:GetRaidMemoryLootFairnessRows(12)
    local wishRows = self:GetRaidMemoryWishlistRows(12)
    y = addMemoryTabs(parent, y, "memory.intel")

    y = addMemoryHero(parent, "Raid Intelligence Board", "The old Intel report is now an officer signal board: roster changes, reliability risks, attendance, boss farm progress, loot fairness, and wishlist pressure.", y, {
        eyebrow = "Dashboard Deep Link",
        state = compare and #(compare.taggedPlayers or {}) > 0 and "danger" or "selected",
        texture = "Interface\\Icons\\INV_Misc_Spyglass_02",
        badges = {
            { label = compare and tostring(#(compare.newPlayers or {})) .. " new" or "No compare", state = compare and "selected" or "muted", detail = "Players present now but not in the compared roster." },
            { label = compare and tostring(#(compare.missingPlayers or {})) .. " missing" or "No missing", state = compare and #(compare.missingPlayers or {}) > 0 and "selected" or "expanded", detail = "Regulars missing compared to the previous recorded roster." },
            { label = tostring(#reliabilityRows) .. " trust", state = #reliabilityRows > 0 and "expanded" or "muted", detail = "Reliability rows sorted by risk." },
            { label = tostring(#wishRows) .. " wishes", state = #wishRows > 0 and "selected" or "muted", detail = "Wishlist pressure rows." },
        },
        primaryLabel = "Export",
        primaryRoute = "memory.export",
        infoBody = "Intel is reachable from /coach intel, but the main Memory navigation now keeps this kind of data inside the dashboard and hubs.",
    })

    y = addMemoryMetricRow(parent, y, {
        { label = "Reliability", value = tostring(#reliabilityRows), detail = "Player trust rows.", state = #reliabilityRows > 0 and "expanded" or "muted", routeId = "memory.players", params = { filter = "risk" } },
        { label = "Raid Rows", value = tostring(#attendanceRows), detail = "Recent raid attendance rows.", state = #attendanceRows > 0 and "selected" or "muted", routeId = "memory.attendance" },
        { label = "Boss Farm", value = tostring(#bossRows), detail = "Boss farm rows with kills, wipes, and loot.", state = #bossRows > 0 and "expanded" or "muted", routeId = "memory.sessions" },
        { label = "Wishlist", value = tostring(#wishRows), detail = "Soft reserve rows.", state = #wishRows > 0 and "selected" or "muted", routeId = "memory.loot", params = { section = "wishlist" } },
    })

    y = addHeader(parent, "Roster Compare", y)
    if not compare then
        y = addMemoryEmpty(parent, y, "No recorded roster available", "Scan a supported raid or open Recorded Raids to create a comparison baseline.", "memory.home")
    else
        local previousName = compare.previous and tostring(compare.previous.instanceName or "previous raid") or "no previous raid"
        y = addMemoryRoutedCard(parent, y, "Compared against", previousName, "muted", "memory.sessions", nil, { icon = "Interface\\Icons\\INV_Misc_Book_11" })
        y = addMemoryRoutedCard(parent, y, "New players", namesLine(compare.newPlayers, 10), #(compare.newPlayers or {}) > 0 and "selected" or "muted", "memory.players", { filter = "current" }, { icon = "Interface\\Icons\\INV_Misc_GroupLooking" })
        y = addMemoryRoutedCard(parent, y, "Missing regulars", namesLine(compare.missingPlayers, 10), #(compare.missingPlayers or {}) > 0 and "danger" or "expanded", "memory.attendance", nil, { icon = "Interface\\Icons\\INV_Misc_Hourglass_01" })
        y = addMemoryRoutedCard(parent, y, "Tagged present", namesLine(compare.taggedPlayers, 10), #(compare.taggedPlayers or {}) > 0 and "danger" or "expanded", "memory.warnings", nil, { icon = "Interface\\Icons\\Spell_Shadow_MindSteal" })
    end

    y = addHeader(parent, "Reliability Watchlist", y)
    if #reliabilityRows == 0 then
        y = addMemoryEmpty(parent, y, "No player history", "Raid scans and recorded sessions populate reliability.", "memory.players")
    else
        for _, row in ipairs(reliabilityRows) do
            local reliability = row.reliability or {}
            y = addMemoryRoutedCard(parent, y, tostring(row.displayName or row.playerName), tostring(reliability.label or "Unknown") .. " / trust " .. tostring(reliability.score or 0) .. "/100 / loot " .. tostring(row.lootCount or 0), reliability.state or "muted", "memory.player", { playerName = row.playerName }, { icon = "Interface\\Icons\\Ability_Rogue_FindWeakness" })
        end
    end

    y = addHeader(parent, "Boss Farm Progress", y)
    if #bossRows == 0 then
        y = addMemoryEmpty(parent, y, "No boss attempts recorded", "Recorded boss attempts and kills will appear here.", "memory.sessions")
    else
        for _, row in ipairs(bossRows) do
            local avgKill = row.kills and row.kills > 0 and formatDuration(row.killDuration / row.kills) or "none"
            local topLoot = row.topLoot and (" / top loot " .. tostring(row.topLoot.itemName) .. " x" .. tostring(row.topLoot.count)) or ""
            y = addMemoryRoutedCard(parent, y, tostring(row.encounterName), "kills " .. tostring(row.kills or 0) .. " / wipes " .. tostring(row.wipes or 0) .. " / avg kill " .. avgKill .. " / loot " .. tostring(row.lootCount or 0) .. topLoot, (row.wipes or 0) > (row.kills or 0) and "selected" or "expanded", row.encounterId and "boss.guide" or "memory.sessions", row.encounterId and { encounterId = row.encounterId } or nil, { icon = "Interface\\Icons\\INV_Misc_Book_09" })
        end
    end

    y = addHeader(parent, "Loot Fairness", y)
    if #fairnessRows == 0 then
        y = addMemoryEmpty(parent, y, "No attendance and loot data", "Recorded raids plus epic awards populate fairness.", "memory.loot")
    else
        for _, row in ipairs(fairnessRows) do
            local lastLoot = row.lastLootAt and (" / last loot " .. formatDate(row.lastLootAt)) or " / no loot yet"
            y = addMemoryRoutedCard(parent, y, tostring(row.displayName or row.playerName), tostring(row.lootCount or 0) .. " epic(s) / " .. tostring(row.attended or 0) .. " raid(s) / " .. formatNumber(row.lootPerRaid) .. " loot per raid" .. lastLoot, row.lootCount == 0 and "selected" or "expanded", "memory.player", { playerName = row.playerName, section = "loot" }, { icon = "Interface\\Icons\\INV_Misc_Coin_01" })
        end
    end

    y = addHeader(parent, "Wishlist Pressure", y)
    if #wishRows == 0 then
        y = addMemoryEmpty(parent, y, "No wishlist entries", "Use /coach wish <player> <item link> <note> or the Loot hub wishlist section.", "memory.loot", { section = "wishlist" })
    else
        for _, wish in ipairs(wishRows) do
            local note = wish.note and wish.note ~= "" and (" / " .. tostring(wish.note)) or ""
            local winners = self.GetRaidMemoryItemWinners and self:GetRaidMemoryItemWinners(wish.itemId, 3) or {}
            local won = #winners > 0 and (" / won by " .. namesLine(winners, 3)) or " / no local winner"
            y = addMemoryItemCard(parent, y, wish, tostring(wish.itemLink or wish.itemName or wish.itemId), tostring(wish.playerName) .. note .. won, #winners > 0 and "expanded" or "selected")
        end
    end

    frame.scrollChild:SetHeight(math.max(2600, math.abs(y) + 80))
end

function Addon:ShowRaidMemorySessions(options)
    options = options or {}
    local frame, parent, y = self:BeginMainTab("memory", "Recorded Raids", 3000, memoryRouteOptions("memory.sessions", options))
    local sessions = self:GetRaidMemorySessions(60)
    local latest = sessions[1]
    local latestSummary = latest and self:GetRaidMemorySessionSummary(latest) or nil
    local totalBosses = 0
    local totalLoot = 0
    local totalPlayers = 0
    for _, session in ipairs(sessions) do
        local summary = self:GetRaidMemorySessionSummary(session)
        if summary then
            totalBosses = totalBosses + (summary.bossKills or 0)
            totalLoot = totalLoot + (summary.lootCount or 0)
            totalPlayers = math.max(totalPlayers, summary.playerCount or 0)
        end
    end

    y = addMemoryTabs(parent, y, "memory.sessions")

    y = addMemoryHero(parent, "Recorded Raid Browser", "Choose a raid to review clear time, boss attempts, roster, loot winners, no-loot players, and officer notes.", y, {
        eyebrow = "Raid History",
        state = #sessions > 0 and "selected" or "muted",
        texture = "Interface\\Icons\\INV_Misc_Book_11",
        badges = {
            { label = tostring(#sessions) .. " raids", state = #sessions > 0 and "selected" or "muted", detail = "Valid supported TBC raids with at least 10 players." },
            { label = tostring(totalBosses) .. " kills", state = totalBosses > 0 and "expanded" or "muted", detail = "Boss kills across all recorded raids." },
            { label = tostring(totalLoot) .. " epics", state = totalLoot > 0 and "selected" or "muted", detail = "Tracked epic awards across recorded raids." },
            { label = tostring(totalPlayers) .. " max roster", state = totalPlayers >= 10 and "expanded" or "muted", detail = "Largest valid roster captured." },
        },
        primaryLabel = latest and "Latest Raid" or "Dashboard",
        primaryRoute = latest and "memory.session" or "memory.home",
        primaryParams = latest and { sessionId = latest.id } or nil,
        infoBody = "This browser hides invalid party-sized or continent-labeled records so the page only represents real raid history.",
    })

    y = addMemoryMetricRow(parent, y, {
        { label = "Raids", value = tostring(#sessions), detail = "Recorded valid raids.", state = #sessions > 0 and "selected" or "muted", routeId = "memory.sessions" },
        { label = "Latest", value = latestSummary and memoryTrim(latestSummary.instanceName, 14) or "None", detail = latestSummary and formatDate(latestSummary.startedAt) or "No latest raid.", state = latestSummary and "expanded" or "muted", routeId = latestSummary and "memory.session" or nil, params = latestSummary and { sessionId = latestSummary.id } or nil },
        { label = "Boss Kills", value = tostring(totalBosses), detail = "All recorded boss kills.", state = totalBosses > 0 and "expanded" or "muted", routeId = "memory.home" },
        { label = "Epic Loot", value = tostring(totalLoot), detail = "All tracked epic awards.", state = totalLoot > 0 and "selected" or "muted", routeId = "memory.loot" },
    })

    y = addHeader(parent, "Raid Actions", y)
    y = addMemoryActionTiles(parent, y, {
        {
            label = "Scan Current",
            detail = "Capture the current supported raid roster.",
            state = "expanded",
            icon = "Interface\\Icons\\INV_Misc_GroupLooking",
            onClick = function()
                Addon:RecordRaidMemoryRoster("recorded raids scan")
                Addon:NavigateToRoute("memory.sessions", nil, { replace = true })
            end,
        },
        { label = "Raid Rosters", detail = "Choose a raid first, then inspect players, boss kills, and epic loot.", routeId = "memory.raidrosters", state = "selected", icon = "Interface\\Icons\\INV_Misc_GroupLooking" },
        { label = "Attendance", detail = "Open calendar and attendance matrix.", routeId = "memory.attendance", state = "expanded", icon = "Interface\\Icons\\INV_Misc_Hourglass_01" },
        { label = "Reports", detail = "Open export studio for latest or selected raids.", routeId = "memory.export", params = latest and { sessionId = latest.id } or nil, state = "selected", icon = "Interface\\Icons\\INV_Scroll_03" },
    })

    y = addHeader(parent, "Recorded Raids", y)
    if #sessions == 0 then
        y = addMemoryEmpty(parent, y, "No raids recorded yet", "Join a supported TBC raid with 10+ players, then scan or kill bosses to create history.", "memory.home")
    else
        for _, session in ipairs(sessions) do
            y = addMemorySessionCard(parent, y, session, { routeId = "memory.session" })
        end
    end
    frame.scrollChild:SetHeight(math.max(3000, math.abs(y) + 80))
end

local raidRosterSections = {
    players = true,
    bosses = true,
    loot = true,
}

local function normalizeRaidRosterSection(section)
    section = tostring(section or "players")
    if raidRosterSections[section] then
        return section
    end
    return "players"
end

local function addRaidRosterSectionTab(parent, session, selectedSection, label, value, detail, section, x, y, width, state)
    local selected = selectedSection == section
    local card = addMetricCard(parent, label, value, detail .. " Click to show this section below.", x, y, width, selected and "selected" or state, nil)
    card:EnableMouse(true)
    card:SetScript("OnMouseUp", function(_, button)
        if button == "LeftButton" and not selected then
            Addon:NavigateToRoute("memory.raidrosters", { sessionId = session.id, section = section }, { replace = true })
        end
    end)
    return card
end

local function addRaidRosterSectionTabs(parent, y, session, summary, section)
    local width = parent._trcContentWidth or 836
    local tabWidth = math.floor((width - 30) / 4)
    addRaidRosterSectionTab(parent, session, section, "Players", tostring(summary.playerCount or 0), "Show players captured in this recorded raid.", "players", 0, y, tabWidth, (summary.playerCount or 0) >= 10 and "expanded" or "muted")
    addRaidRosterSectionTab(parent, session, section, "Boss Kills", tostring(summary.bossKills or 0), "Show boss attempts, kills, wipes, and pull durations.", "bosses", tabWidth + 10, y, tabWidth, (summary.bossKills or 0) > 0 and "expanded" or "muted")
    addRaidRosterSectionTab(parent, session, section, "Epic Loot", tostring(summary.lootCount or 0), "Show tracked epic winners and loot context for this raid.", "loot", (tabWidth + 10) * 2, y, tabWidth, (summary.lootCount or 0) > 0 and "expanded" or "muted")
    addMetricCard(parent, "Clear", summary.clearDuration and formatDuration(summary.clearDuration) or "None", "First mob to last boss/session end.", (tabWidth + 10) * 3, y, tabWidth, summary.clearDuration and "expanded" or "muted", nil)
    return y - 92
end

local function addRaidRosterBosses(parent, y, session)
    local width = parent._trcContentWidth or 836
    y = addHeader(parent, "Boss Attempts", y)
    local bossRows = Addon:GetRaidMemorySessionBossRows(session)
    if #bossRows == 0 then
        y = addLine(parent, "No boss attempts recorded for this raid yet.", y, "GameFontHighlightSmall", UI.Theme.textMuted, width)
        return y - 8
    end

    for _, row in ipairs(bossRows) do
        local killed = row.kills and row.kills > 0
        local hasWipes = (row.wipes or 0) > 0
        local routeId, routeParams, routeLabel = bossRowRoute(session, row)
        local card = UI.Track(parent, UI.CreateCard(nil, parent, width, 70, nil, hasWipes and "danger" or (killed and "expanded" or "muted")))
        card:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
        if routeId then
            card:EnableMouse(true)
            card:SetScript("OnMouseUp", function(_, button)
                if button == "LeftButton" then
                    Addon:NavigateToRoute(routeId, routeParams)
                end
            end)
            UI.AddTooltip(card, tostring(row.encounterName or row.encounterId), "Open the " .. tostring(routeLabel or "boss page") .. ".")
        end

        local name = UI.CreateText(card, tostring(row.encounterName or row.encounterId), "GameFontNormal", width - 170, "LEFT")
        name:SetPoint("TOPLEFT", card, "TOPLEFT", 14, -10)
        name:SetTextColor(UI.Theme.gold.r, UI.Theme.gold.g, UI.Theme.gold.b, 1)

        local result = UI.CreateText(card, routeLabel or (killed and "Killed" or "Not killed"), "GameFontHighlightSmall", 130, "RIGHT")
        result:SetPoint("TOPRIGHT", card, "TOPRIGHT", -14, -12)
        local resultColor = hasWipes and UI.Theme.ember or (killed and UI.Theme.fel or UI.Theme.textMuted)
        result:SetTextColor(resultColor.r, resultColor.g, resultColor.b, 1)

        local average = row.attempts and row.attempts > 0 and row.totalDuration / row.attempts or nil
        local killAverage = row.kills and row.kills > 0 and row.killDuration / row.kills or nil
        local details = "Tries " .. tostring(row.attempts or 0)
            .. " / wipes " .. tostring(row.wipes or 0)
            .. " / avg pull " .. formatDuration(average)
        if killAverage then
            details = details .. " / avg kill " .. formatDuration(killAverage)
        end
        if row.bestKillDuration then
            details = details .. " / best " .. formatDuration(row.bestKillDuration)
        end
        if hasWipes then
            details = details .. " / wipes recorded"
        end
        if routeLabel then
            details = details .. " / click for " .. routeLabel
        end
        local line = UI.CreateText(card, details, "GameFontHighlightSmall", width - 28, "LEFT")
        line:SetPoint("TOPLEFT", name, "BOTTOMLEFT", 0, -8)
        line:SetTextColor(UI.Theme.text.r, UI.Theme.text.g, UI.Theme.text.b, 1)

        y = y - 80
    end
    return y - 8
end

local function addRaidRosterLoot(parent, y, session)
    local width = parent._trcContentWidth or 836
    y = addHeader(parent, "Epic Loot Winners", y)
    local loot = Addon:GetRaidMemorySessionLootEntries(session, 80)
    if #loot == 0 then
        y = addLine(parent, "No epic loot recorded for this raid.", y, "GameFontHighlightSmall", UI.Theme.textMuted, width)
    else
        for index, entry in ipairs(loot) do
            local card = UI.Track(parent, UI.CreateCard(nil, parent, width, 76, nil, "selected"))
            card:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
            card:EnableMouse(true)
            card:SetScript("OnMouseUp", function(_, button)
                if button == "LeftButton" then
                    Addon:NavigateToRoute("tools.lootdecision", { itemId = entry.itemId, itemValue = entry.itemLink or entry.itemId })
                end
            end)
            UI.AddTooltip(card, tostring(entry.itemName or entry.itemLink or entry.itemId or "Unknown item"), "Open loot decision details.")

            local icon = UI.Track(card, UI.CreateLootItemButton(nil, card, {
                itemId = entry.itemId,
                itemLink = entry.itemLink,
                itemName = entry.itemName,
            }, 44))
            icon:SetPoint("TOPLEFT", card, "TOPLEFT", 14, -15)

            local title = UI.CreateText(card, tostring(entry.itemLink or entry.itemName or entry.itemId or "Unknown item"), "GameFontNormal", width - 210, "LEFT")
            title:SetPoint("TOPLEFT", card, "TOPLEFT", 70, -10)
            title:SetTextColor(UI.Theme.gold.r, UI.Theme.gold.g, UI.Theme.gold.b, 1)

            local winner = UI.CreateText(card, tostring(index) .. ". " .. tostring(entry.playerName or "Unknown"), "GameFontHighlightSmall", 126, "RIGHT")
            winner:SetPoint("TOPRIGHT", card, "TOPRIGHT", -14, -12)
            winner:SetTextColor(UI.Theme.arcane.r, UI.Theme.arcane.g, UI.Theme.arcane.b, 1)

            local bossText = entry.bossName and ("Boss: " .. tostring(entry.bossName)) or "Boss: unknown"
            local costText = entry.cost and (" / cost " .. tostring(entry.cost)) or ""
            local sourceText = entry.gargulAwardSource and (" / " .. tostring(entry.gargulAwardSource)) or (entry.source and (" / " .. tostring(entry.source)) or "")
            local detail = UI.CreateText(card, bossText .. costText .. sourceText .. " / hover icon for item details", "GameFontHighlightSmall", width - 88, "LEFT")
            detail:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -7)
            detail:SetTextColor(UI.Theme.textMuted.r, UI.Theme.textMuted.g, UI.Theme.textMuted.b, 1)

            y = y - 86
        end
    end
    y = y - 8

    y = addHeader(parent, "Players Without Epic Loot", y)
    local noLoot = Addon:GetRaidMemorySessionNoLootPlayers(session, 80)
    if #noLoot == 0 then
        y = addLine(parent, "Every recorded player in this raid has at least one tracked epic item.", y, "GameFontHighlightSmall", UI.Theme.fel, width)
    else
        local names = {}
        for _, player in ipairs(noLoot) do
            table.insert(names, tostring(player.displayName or player.name))
        end
        y = addLine(parent, table.concat(names, ", "), y, "GameFontHighlightSmall", UI.Theme.text, width)
    end
    y = y - 8

    return addLootRngSnapshot(parent, y, session)
end

function Addon:ShowRaidMemoryRaidRosters(options)
    options = options or {}
    local params = options.routeParams or {}
    local session = params.sessionId and self:GetRaidMemorySession(params.sessionId) or nil
    local section = normalizeRaidRosterSection(params.section)
    local title = session and ("Roster: " .. tostring(session.instanceName or "Recorded Raid")) or "Raid Rosters"
    local frame, parent, y = self:BeginMainTab("memory", title, 2800, memoryRouteOptions("memory.raidrosters", options, params))
    local width = parent._trcContentWidth or 836
    y = addMemoryTabs(parent, y, "memory.raidrosters")

    if session then
        local summary = self:GetRaidMemorySessionSummary(session)
        local raid = summary and summary.raidId and self.raids and self.raids[summary.raidId] or nil
        y = addMemoryHero(parent, tostring(summary.instanceName or "Raid Roster"), "Inspect who came to this raid, which bosses were killed, who won epics, and who left without tracked loot.", y, {
            eyebrow = "Session Roster",
            state = (summary.playerCount or 0) >= 10 and "selected" or "muted",
            texture = raid and raid.icon or "Interface\\Icons\\INV_Misc_GroupLooking",
            badges = {
                { label = tostring(summary.playerCount or 0) .. " players", state = (summary.playerCount or 0) >= 10 and "selected" or "muted", detail = "Roster captured for this raid." },
                { label = tostring(summary.bossKills or 0) .. " kills", state = (summary.bossKills or 0) > 0 and "expanded" or "muted", detail = "Boss kills recorded in this raid." },
                { label = tostring(summary.lootCount or 0) .. " epics", state = (summary.lootCount or 0) > 0 and "selected" or "muted", detail = "Epic awards recorded in this raid." },
                { label = summary.clearDuration and formatDuration(summary.clearDuration) or "No clear", state = summary.clearDuration and "expanded" or "muted", detail = "First mob to last boss/session end." },
            },
            primaryLabel = "Raid Review",
            primaryRoute = "memory.session",
            primaryParams = { sessionId = session.id },
            infoBody = "Roster is scoped to one recorded raid. Use the global player search when you are looking for a random raider profile.",
        })

        y = addMemoryActionTiles(parent, y, {
            { label = "Raid List", detail = "Choose a different recorded raid.", routeId = "memory.raidrosters", state = "expanded", icon = "Interface\\Icons\\INV_Misc_Book_11" },
            { label = "Raid Details", detail = "Open full raid review scorecard.", routeId = "memory.session", params = { sessionId = session.id }, state = "selected", icon = "Interface\\Icons\\INV_Scroll_03" },
            { label = "Attendance", detail = "Open calendar and matrix for all recorded raids.", routeId = "memory.attendance", state = "expanded", icon = "Interface\\Icons\\INV_Misc_Hourglass_01" },
            { label = "Raid Lead", detail = "Open live command deck.", routeId = "raidLead", state = "expanded", icon = "Interface\\Icons\\Ability_Warrior_RallyingCry" },
        })

        y = addRaidRosterSectionTabs(parent, y, session, summary, section)

        local roster = self:GetRaidMemorySessionRoster(session)
        if section == "bosses" then
            y = addRaidRosterBosses(parent, y, session)
        elseif section == "loot" then
            y = addRaidRosterLoot(parent, y, session)
        else
            y = addTaggedCurrent(parent, y, roster, "Tagged In This Raid")
            y = addRoster(parent, y, roster, nil, "Raid Roster", "No roster was captured for this raid.", session)
        end
        frame.scrollChild:SetHeight(math.max(1200, math.abs(y) + 80))
        return
    end

    local sessions = self:GetRaidMemorySessions(60)
    y = addMemoryHero(parent, "Choose A Raid Roster", "Roster review starts from a specific recorded raid. Pick a raid card, then inspect Players, Boss Kills, and Epic Loot as tabs.", y, {
        eyebrow = "Roster Browser",
        state = #sessions > 0 and "selected" or "muted",
        texture = "Interface\\Icons\\INV_Misc_GroupLooking",
        badges = {
            { label = tostring(#sessions) .. " raids", state = #sessions > 0 and "selected" or "muted", detail = "Recorded raids available for roster review." },
            { label = "10+ required", state = "expanded", detail = "Party-sized records are intentionally hidden." },
            { label = "Player search", state = "muted", detail = "Use the top search bar or Players page for random player lookup." },
        },
        primaryLabel = "Players",
        primaryRoute = "memory.players",
        infoBody = "This page intentionally lists raids first. A roster without a raid context becomes confusing once you have many sessions.",
    })

    y = addHeader(parent, "Choose Raid", y)
    if #sessions == 0 then
        y = addMemoryEmpty(parent, y, "No raids recorded yet", "Join a supported 10+ player raid and scan the roster.", "memory.home")
    else
        for _, recordedSession in ipairs(sessions) do
            y = addMemorySessionCard(parent, y, recordedSession, { routeId = "memory.raidrosters" })
        end
    end

    frame.scrollChild:SetHeight(math.max(2800, math.abs(y) + 80))
end

function Addon:ShowRaidMemoryAttendance(options)
    local frame, parent, y = self:BeginMainTab("memory", "Attendance", 2800, memoryRouteOptions("memory.attendance", options))
    local width = parent._trcContentWidth or 836
    local calendarRows = self.GetRaidAttendanceCalendarRows and self:GetRaidAttendanceCalendarRows(24) or {}
    local matrixRows = self.GetRaidAttendanceMatrixRows and self:GetRaidAttendanceMatrixRows(80, 12) or {}
    local lowAttendance = 0
    local taggedCount = 0
    for _, row in ipairs(matrixRows) do
        if (tonumber(row.rate) or 0) < 70 then
            lowAttendance = lowAttendance + 1
        end
        if row.tag then
            taggedCount = taggedCount + 1
        end
    end

    y = addMemoryTabs(parent, y, "memory.attendance")

    y = addMemoryHero(parent, "Attendance Board", "Review raid attendance as calendar cards and a player matrix, then jump directly to the raid or player profile that needs attention.", y, {
        eyebrow = "Roster Memory",
        state = lowAttendance > 0 and "selected" or (#calendarRows > 0 and "expanded" or "muted"),
        texture = "Interface\\Icons\\INV_Misc_Hourglass_01",
        badges = {
            { label = tostring(#calendarRows) .. " raids", state = #calendarRows > 0 and "selected" or "muted", detail = "Recent valid recorded raids." },
            { label = tostring(#matrixRows) .. " players", state = #matrixRows > 0 and "expanded" or "muted", detail = "Players with attendance history in the matrix." },
            { label = tostring(lowAttendance) .. " low", state = lowAttendance > 0 and "selected" or "expanded", detail = "Players below 70% recent attendance." },
            { label = tostring(taggedCount) .. " tagged", state = taggedCount > 0 and "danger" or "expanded", detail = "Players with private tags in attendance rows." },
        },
        primaryLabel = "Export",
        primaryRoute = "memory.export",
        primaryParams = { format = "attendance" },
        infoBody = "Attendance only counts valid supported raid sessions. Party-sized sessions are filtered so the matrix stays useful for raid decisions.",
    })

    y = addMemoryMetricRow(parent, y, {
        { label = "Raids", value = tostring(#calendarRows), detail = "Recent recorded raids.", state = #calendarRows > 0 and "selected" or "muted", routeId = "memory.sessions" },
        { label = "Players", value = tostring(#matrixRows), detail = "Players in attendance matrix.", state = #matrixRows > 0 and "expanded" or "muted", routeId = "memory.players" },
        { label = "Low Attend", value = tostring(lowAttendance), detail = "Below 70% across recent raids.", state = lowAttendance > 0 and "selected" or "expanded", routeId = "memory.players", params = { filter = "lowattendance" } },
        { label = "Tagged", value = tostring(taggedCount), detail = "Tagged players appearing in attendance memory.", state = taggedCount > 0 and "danger" or "expanded", routeId = "memory.warnings" },
    })

    y = addHeader(parent, "Attendance Actions", y)
    y = addMemoryActionTiles(parent, y, {
        {
            label = "Scan Current",
            detail = "Capture the current raid roster for attendance.",
            state = "expanded",
            icon = "Interface\\Icons\\INV_Misc_GroupLooking",
            onClick = function()
                Addon:RecordRaidMemoryRoster("attendance scan")
                Addon:NavigateToRoute("memory.attendance", nil, { replace = true })
            end,
        },
        { label = "Export", detail = "Open attendance report preview.", routeId = "memory.export", params = { format = "attendance" }, state = "selected", icon = "Interface\\Icons\\INV_Scroll_03" },
        { label = "Players", detail = "Filter and inspect player profiles.", routeId = "memory.players", params = { sort = "attendance" }, state = "selected", icon = "Interface\\Icons\\INV_Misc_Note_05" },
        { label = "Recorded Raids", detail = "Open raid history cards.", routeId = "memory.sessions", state = "expanded", icon = "Interface\\Icons\\INV_Misc_Book_11" },
    })

    y = addHeader(parent, "Raid Calendar", y)
    if #calendarRows == 0 then
        y = addMemoryEmpty(parent, y, "No recorded raids yet", "Join a supported raid or seed sandbox test data from Tools.", "memory.sessions")
    else
        for _, row in ipairs(calendarRows) do
            local card = UI.Track(parent, UI.CreateCard(nil, parent, width, 74, nil, row.state))
            card:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
            card:EnableMouse(true)
            card:SetScript("OnMouseUp", function(_, button)
                if button == "LeftButton" then
                    Addon:NavigateToRoute("memory.session", { sessionId = row.session.id })
                end
            end)

            local title = UI.CreateText(card, tostring(row.label), "GameFontNormal", 360, "LEFT")
            title:SetPoint("TOPLEFT", card, "TOPLEFT", 14, -10)
            title:SetTextColor(UI.Theme.gold.r, UI.Theme.gold.g, UI.Theme.gold.b, 1)
            local detail = UI.CreateText(card, tostring(row.detail), "GameFontHighlightSmall", width - 30, "LEFT")
            detail:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -6)
            detail:SetTextColor(UI.Theme.textMuted.r, UI.Theme.textMuted.g, UI.Theme.textMuted.b, 1)
            local watch = UI.CreateText(card, "Warnings: " .. namesLine(row.tagged, 4) .. " / No loot: " .. namesLine(row.noLoot, 4), "GameFontHighlightSmall", width - 30, "LEFT")
            watch:SetPoint("TOPLEFT", detail, "BOTTOMLEFT", 0, -5)
            watch:SetTextColor(UI.Theme.text.r, UI.Theme.text.g, UI.Theme.text.b, 1)
            addMemoryInfo(parent, card, row.label, tostring(row.detail) .. "\nWarnings and no-loot players are shown for quick officer follow-up.")
            y = y - 84
        end
    end
    y = y - 8

    y = addHeader(parent, "Attendance Matrix", y)
    if #matrixRows == 0 then
        y = addMemoryEmpty(parent, y, "No player attendance matrix yet", "Record multiple valid raids to build the matrix.", "memory.sessions")
    else
        y = addMemoryRoutedCard(parent, y, "Matrix legend", "Recent raids are newest first: Y = present, . = absent. Click any player row for profile details.", "muted", nil, nil, { icon = "Interface\\Icons\\INV_Misc_Hourglass_01" })
        for _, row in ipairs(matrixRows) do
            local state = row.tag == "toxic" and "danger" or (row.rate >= 80 and "expanded" or (row.rate <= 40 and "selected" or "muted"))
            local card = UI.Track(parent, UI.CreateCard(nil, parent, width, 62, nil, state))
            card:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
            card:EnableMouse(true)
            card:SetScript("OnMouseUp", function(_, button)
                if button == "LeftButton" then
                    Addon:NavigateToRoute("memory.player", { playerName = row.playerName, section = "attendance" })
                end
            end)
            local name = UI.CreateText(card, tostring(row.displayName or row.playerName), "GameFontNormal", 180, "LEFT")
            name:SetPoint("TOPLEFT", card, "TOPLEFT", 14, -10)
            setClassColor(name, row.classFile)
            local detail = UI.CreateText(card, tostring(row.attended) .. "/" .. tostring(row.total) .. " raids / " .. formatPercent(row.rate) .. " / " .. tostring(row.marks), "GameFontHighlightSmall", width - 220, "LEFT")
            detail:SetPoint("TOPLEFT", name, "BOTTOMLEFT", 0, -6)
            detail:SetTextColor(UI.Theme.text.r, UI.Theme.text.g, UI.Theme.text.b, 1)
            local bar = UI.Track(card, UI.CreateProgressBar(nil, card, 154, 8))
            bar:SetPoint("RIGHT", card, "RIGHT", -14, -8)
            bar:SetProgress((tonumber(row.rate) or 0) / 100, memoryProgressColor((tonumber(row.rate) or 0) / 100))
            addMemoryInfo(parent, card, row.displayName or row.playerName, "Attendance " .. tostring(row.attended) .. "/" .. tostring(row.total) .. ". Click to open the player attendance profile.")
            y = y - 72
        end
    end

    frame.scrollChild:SetHeight(math.max(2800, math.abs(y) + 80))
end

function Addon:ShowRaidMemoryPlayers(options)
    options = options or {}
    local params = options.routeParams or {}
    local query = tostring(params.query or "")
    local filter = tostring(params.filter or "all")
    local sortKey = tostring(params.sort or "reliability")
    local frame, parent, y = self:BeginMainTab("memory", "Players", 2200, memoryRouteOptions("memory.players", options, { query = query, filter = filter, sort = sortKey }))
    local width = parent._trcContentWidth or 836
    y = addMemoryTabs(parent, y, "memory.players")

    local currentRoster = self:GetCurrentRaidMemoryRoster()
    local currentMap = {}
    for _, entry in ipairs(currentRoster or {}) do
        currentMap[tostring(entry.name or "")] = true
        currentMap[tostring(entry.shortName or "")] = true
    end
    local rows = self.GetRaidMemoryReliabilityRows and self:GetRaidMemoryReliabilityRows(160) or {}
    y = addMemoryHero(parent, "Raider Directory", "Search every remembered player, then review reliability, attendance, tags, epic loot, latest known gear, rolls, and private notes from one profile.", y, {
        eyebrow = "Player Memory",
        state = #rows > 0 and "selected" or "muted",
        texture = "Interface\\Icons\\INV_Misc_Note_05",
        badges = {
            { label = tostring(#rows) .. " players", state = #rows > 0 and "selected" or "muted", detail = "Players with local Raid Memory history." },
            { label = tostring(#currentRoster) .. " current", state = #currentRoster >= 10 and "expanded" or "muted", detail = "Current supported raid roster." },
            { label = tostring(filter), state = filter ~= "all" and "selected" or "muted", detail = "Active player filter." },
            { label = tostring(sortKey), state = "expanded", detail = "Current sort order." },
        },
        primaryLabel = "Warnings",
        primaryRoute = "memory.warnings",
        primaryState = "danger",
        infoBody = "Player cards are designed for repeated officer use. The full profile contains hoverable gear, loot timeline, attendance history, roll stats, and private notes.",
    })

    y = addMemoryActionTiles(parent, y, {
        { label = "Current Raid", detail = "Show only players in the current raid roster.", routeId = "memory.players", params = { filter = "current", sort = sortKey }, state = "expanded", icon = "Interface\\Icons\\INV_Misc_GroupLooking" },
        { label = "Risk", detail = "Show toxic, avoid, and low-trust rows first.", routeId = "memory.players", params = { filter = "risk", sort = "reliability" }, state = "danger", icon = "Interface\\Icons\\Ability_Rogue_FindWeakness" },
        { label = "No Loot", detail = "Find attendees without tracked epic awards.", routeId = "memory.players", params = { filter = "noloot", sort = "attendance" }, state = "selected", icon = "Interface\\Icons\\INV_Misc_Coin_01" },
        { label = "Stale Gear", detail = "Find missing or old inspected gear snapshots.", routeId = "memory.players", params = { filter = "stalegear", sort = "lastseen" }, state = "selected", icon = "Interface\\Icons\\INV_Chest_Cloth_17" },
    })

    if #currentRoster > 0 then
        y = addTaggedCurrent(parent, y, currentRoster, "Tagged In Current Raid")
    end

    y = addHeader(parent, "Find Raiders", y)
    local search = UI.Track(parent, CreateFrame("EditBox", nil, parent, "InputBoxTemplate"))
    search:SetSize(260, 24)
    search:SetAutoFocus(false)
    search:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
    search:SetText(query)
    search:SetScript("OnEnterPressed", function(self)
        local text = self:GetText()
        self:ClearFocus()
        Addon:NavigateToRoute("memory.players", { query = text, filter = filter, sort = sortKey }, { replace = true })
    end)
    local go = UI.Track(parent, UI.CreateButton(nil, parent, "Search", 78, 24))
    go:SetPoint("LEFT", search, "RIGHT", 10, 0)
    UI.SetButtonAccent(go, "selected")
    go:SetScript("OnClick", function()
        Addon:NavigateToRoute("memory.players", { query = search:GetText(), filter = filter, sort = sortKey }, { replace = true })
    end)
    local clear = UI.Track(parent, UI.CreateButton(nil, parent, "Clear", 66, 24))
    clear:SetPoint("LEFT", go, "RIGHT", 8, 0)
    UI.SetButtonAccent(clear, "muted")
    clear:SetScript("OnClick", function()
        Addon:NavigateToRoute("memory.players", { filter = filter, sort = sortKey }, { replace = true })
    end)
    y = y - 38

    local function routeList(newFilter, newSort)
        Addon:NavigateToRoute("memory.players", {
            query = search:GetText(),
            filter = newFilter or filter,
            sort = newSort or sortKey,
        }, { replace = true })
    end

    y = addHeader(parent, "Filters", y)
    local x = 0
    for _, item in ipairs({
        { "All", "all", 58 },
        { "Current", "current", 84 },
        { "Risk", "risk", 62 },
        { "No Loot", "noloot", 78 },
        { "Low Attend", "lowattendance", 102 },
        { "Stale Gear", "stalegear", 98 },
    }) do
        local button = UI.Track(parent, UI.CreateButton(nil, parent, item[1], item[3], 24))
        if x > 0 and x + item[3] > width then
            x = 0
            y = y - 30
        end
        button:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
        UI.SetButtonAccent(button, filter == item[2] and "selected" or "muted")
        button:SetScript("OnClick", function()
            routeList(item[2], sortKey)
        end)
        x = x + item[3] + 8
    end
    y = y - 38

    y = addHeader(parent, "Sort", y)
    x = 0
    for _, item in ipairs({
        { "Trust", "reliability", 70 },
        { "Attendance", "attendance", 98 },
        { "Loot", "loot", 62 },
        { "Last Seen", "lastseen", 88 },
        { "Class", "class", 66 },
    }) do
        local button = UI.Track(parent, UI.CreateButton(nil, parent, item[1], item[3], 24))
        if x > 0 and x + item[3] > width then
            x = 0
            y = y - 30
        end
        button:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
        UI.SetButtonAccent(button, sortKey == item[2] and "selected" or "muted")
        button:SetScript("OnClick", function()
            routeList(filter, item[2])
        end)
        x = x + item[3] + 8
    end
    y = y - 44

    local enriched = {}
    local riskCount = 0
    local staleGearCount = 0
    local noLootCount = 0
    local queryKey = query:lower()
    for _, row in ipairs(rows) do
        local profile = self.GetRaidMemoryPlayerProfile and self:GetRaidMemoryPlayerProfile(row.playerName) or nil
        local player = profile and profile.player
        local reliability = row.reliability or {}
        local checks = self.GetRaidMemoryPlayerGearChecks and self:GetRaidMemoryPlayerGearChecks(row.playerName) or {}
        local gearLabel, gearState = gearFreshness(profile and profile.latestGear)
        local inCurrent = currentMap[tostring(row.playerName or "")] or currentMap[tostring(row.displayName or "")]
        local attendance = profile and profile.attendanceRate or 0
        local lootCount = tonumber(row.lootCount) or 0
        local isRisk = row.tag == "toxic" or row.tag == "avoid" or reliability.state == "danger"
        local isStaleGear = gearState == "danger" or gearState == "muted"
        local matchesQuery = queryKey == ""
            or tostring(row.playerName or ""):lower():find(queryKey, 1, true)
            or tostring(row.displayName or ""):lower():find(queryKey, 1, true)
            or tostring(row.classFile or ""):lower():find(queryKey, 1, true)
            or tostring(row.tag or ""):lower():find(queryKey, 1, true)
        local matchesFilter = filter == "all"
            or (filter == "current" and inCurrent)
            or (filter == "risk" and isRisk)
            or (filter == "noloot" and lootCount == 0 and profile and profile.attendedCount and profile.attendedCount > 0)
            or (filter == "lowattendance" and profile and profile.totalSessions and profile.totalSessions > 0 and attendance < 70)
            or (filter == "stalegear" and isStaleGear)
        if isRisk then
            riskCount = riskCount + 1
        end
        if isStaleGear then
            staleGearCount = staleGearCount + 1
        end
        if lootCount == 0 then
            noLootCount = noLootCount + 1
        end
        if matchesQuery and matchesFilter then
            table.insert(enriched, {
                row = row,
                profile = profile,
                player = player,
                reliability = reliability,
                checks = checks,
                gearLabel = gearLabel,
                gearState = gearState,
                inCurrent = inCurrent,
                attendance = attendance,
                lootCount = lootCount,
                isRisk = isRisk,
            })
        end
    end

    table.sort(enriched, function(left, right)
        if sortKey == "attendance" then
            if left.attendance == right.attendance then
                return tostring(left.row.displayName or left.row.playerName) < tostring(right.row.displayName or right.row.playerName)
            end
            return left.attendance > right.attendance
        elseif sortKey == "loot" then
            if left.lootCount == right.lootCount then
                return tostring(left.row.displayName or left.row.playerName) < tostring(right.row.displayName or right.row.playerName)
            end
            return left.lootCount > right.lootCount
        elseif sortKey == "lastseen" then
            local leftSeen = left.player and left.player.lastSeenAt or 0
            local rightSeen = right.player and right.player.lastSeenAt or 0
            if leftSeen == rightSeen then
                return tostring(left.row.displayName or left.row.playerName) < tostring(right.row.displayName or right.row.playerName)
            end
            return leftSeen > rightSeen
        elseif sortKey == "class" then
            local leftClass = tostring(left.row.classFile or "")
            local rightClass = tostring(right.row.classFile or "")
            if leftClass == rightClass then
                return tostring(left.row.displayName or left.row.playerName) < tostring(right.row.displayName or right.row.playerName)
            end
            return leftClass < rightClass
        end
        local leftScore = tonumber(left.reliability.score) or 0
        local rightScore = tonumber(right.reliability.score) or 0
        if leftScore == rightScore then
            return tostring(left.row.displayName or left.row.playerName) < tostring(right.row.displayName or right.row.playerName)
        end
        return leftScore < rightScore
    end)

    local statWidth = math.floor((width - 40) / 5)
    addMetricCard(parent, "Shown", tostring(#enriched), "Players matching search and filters.", 0, y, statWidth, "selected", nil)
    addMetricCard(parent, "Current", tostring(#currentRoster), "Players in the current valid raid roster.", statWidth + 10, y, statWidth, #currentRoster > 0 and "expanded" or "muted", nil)
    addMetricCard(parent, "Risk", tostring(riskCount), "Toxic, Avoid, or low trust rows.", (statWidth + 10) * 2, y, statWidth, riskCount > 0 and "danger" or "expanded", nil)
    addMetricCard(parent, "No Loot", tostring(noLootCount), "Players with no tracked epic awards.", (statWidth + 10) * 3, y, statWidth, noLootCount > 0 and "selected" or "expanded", nil)
    addMetricCard(parent, "Stale Gear", tostring(staleGearCount), "Missing or old gear snapshots.", (statWidth + 10) * 4, y, statWidth, staleGearCount > 0 and "selected" or "expanded", nil)
    y = y - 88

    y = addHeader(parent, "Raider Index", y)
    if #enriched == 0 then
        y = addLine(parent, "No player history yet. Join a raid or press Scan Now from Overview.", y, "GameFontHighlightSmall", UI.Theme.textMuted)
    else
        for _, data in ipairs(enriched) do
            local row = data.row
            local profile = data.profile
            local player = data.player
            local reliability = data.reliability or {}
            local state = data.isRisk and "danger" or (data.inCurrent and "expanded" or reliability.state or (row.tag and tagStates[row.tag]) or nil)
            local card = UI.Track(parent, UI.CreateCard(nil, parent, width, 86, nil, state))
            card:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
            card:EnableMouse(true)
            card:SetScript("OnMouseUp", function(_, button)
                if button == "LeftButton" then
                    Addon:NavigateToRoute("memory.player", { playerName = row.playerName })
                end
            end)
            UI.AddTooltip(card, tostring(row.displayName or row.playerName), "Click to open the player dossier.")

            local avatar = UI.Track(card, UI.CreateCard(nil, card, 42, 42, nil, state))
            avatar:SetPoint("TOPLEFT", card, "TOPLEFT", 14, -18)
            local initial = UI.CreateText(avatar, shortName(row.displayName or row.playerName):sub(1, 1):upper(), "GameFontNormalLarge", 38, "CENTER")
            initial:SetPoint("CENTER", avatar, "CENTER", 0, 0)
            setClassColor(initial, row.classFile)

            local name = UI.CreateText(card, tostring(row.displayName or row.playerName), "GameFontNormal", 180, "LEFT")
            name:SetPoint("TOPLEFT", card, "TOPLEFT", 68, -11)
            setClassColor(name, row.classFile)

            local details = tostring(reliability.label or "Unknown")
                .. " / trust " .. tostring(reliability.score or 0)
                .. " / attendance " .. formatPercent(data.attendance or 0)
                .. " / loot " .. tostring(data.lootCount or 0)
            local line = UI.CreateText(card, details, "GameFontHighlightSmall", width - 260, "LEFT")
            line:SetPoint("TOPLEFT", name, "BOTTOMLEFT", 0, -6)
            line:SetTextColor(UI.Theme.textMuted.r, UI.Theme.textMuted.g, UI.Theme.textMuted.b, 1)

            local bottom = "Last: " .. formatDate(player and player.lastSeenAt) .. " / gear " .. tostring(data.gearLabel)
            if row.tag then
                bottom = bottom .. " / tag " .. tagLabel(row)
            end
            if data.inCurrent then
                bottom = bottom .. " / current raid"
            end
            local bottomLine = UI.CreateText(card, bottom, "GameFontDisableSmall", width - 260, "LEFT")
            bottomLine:SetPoint("TOPLEFT", line, "BOTTOMLEFT", 0, -5)
            bottomLine:SetTextColor(UI.Theme.text.r, UI.Theme.text.g, UI.Theme.text.b, 1)

            local scoreBadge = UI.Track(card, UI.CreateBadge(card, tostring(reliability.score or 0) .. "/100", 70, reliability.state))
            scoreBadge:SetPoint("TOPRIGHT", card, "TOPRIGHT", -12, -10)
            local gearBadge = UI.Track(card, UI.CreateBadge(card, tostring(data.gearLabel), 82, data.gearState))
            gearBadge:SetPoint("RIGHT", scoreBadge, "LEFT", -8, 0)
            local tagBadge = UI.Track(card, UI.CreateBadge(card, row.tag and tagLabel(row) or "No Tag", 82, row.tag and tagStates[row.tag] or "muted"))
            tagBadge:SetPoint("RIGHT", gearBadge, "LEFT", -8, 0)

            local trustBar = UI.Track(card, UI.CreateProgressBar(nil, card, 122, 8))
            trustBar:SetPoint("BOTTOMRIGHT", card, "BOTTOMRIGHT", -12, 12)
            trustBar:SetProgress((tonumber(reliability.score) or 0) / 100, progressColor((tonumber(reliability.score) or 0) / 100))
            local attendanceBar = UI.Track(card, UI.CreateProgressBar(nil, card, 122, 8))
            attendanceBar:SetPoint("RIGHT", trustBar, "LEFT", -10, 0)
            attendanceBar:SetProgress((data.attendance or 0) / 100, progressColor((data.attendance or 0) / 100))

            y = y - 96
        end
    end

    frame.scrollChild:SetHeight(math.max(2200, math.abs(y) + 80))
end

function Addon:ShowRaidMemoryLoot(options)
    options = options or {}
    local params = options.routeParams or {}
    local itemId = params.itemId
    local section = tostring(params.section or (itemId and "item" or "overview"))
    local validSections = {
        overview = true,
        council = true,
        wishlist = true,
        rng = true,
        item = true,
    }
    if not validSections[section] then
        section = "overview"
    end

    local currentRaidId = self.GetCurrentRaidId and self:GetCurrentRaidId() or nil
    local session = self.GetLastRaidMemorySession and self:GetLastRaidMemorySession() or nil
    local raidId = params.raidId or currentRaidId or (session and session.raidId) or (self.raidOrder and self.raidOrder[1])
    local lootEntries = session and self.GetRaidMemorySessionLootEntries and self:GetRaidMemorySessionLootEntries(session, 12) or {}
    local councilRows = self.GetLootCouncilRows and self:GetLootCouncilRows(raidId, 80) or {}
    local wishlistRows = self.GetRaidMemoryWishlistRows and self:GetRaidMemoryWishlistRows(80) or {}
    local rngRows = self.GetLootRngComparisonRows and self:GetLootRngComparisonRows(80, nil, raidId) or {}
    local frame, parent, y = self:BeginMainTab("memory", "Loot Memory", 3200, memoryRouteOptions("memory.loot", options, memoryMergeParams(params, { section = section, raidId = raidId, itemId = itemId })))
    y = addMemoryTabs(parent, y, "memory.loot")

    local raid = raidId and self.raids and self.raids[raidId] or nil
    y = addMemoryHero(parent, "Loot Memory Hub", "One icon-first place for epic winners, council decisions, wishlist pressure, item ownership, and expected drop rate versus your actual raids.", y, {
        eyebrow = "Loot Archive",
        state = #councilRows > 0 and "selected" or (#lootEntries > 0 and "expanded" or "muted"),
        texture = raid and raid.icon or "Interface\\Icons\\INV_Box_01",
        badges = {
            { label = tostring(#lootEntries) .. " latest", state = #lootEntries > 0 and "selected" or "muted", detail = "Latest session epic award rows." },
            { label = tostring(#councilRows) .. " council", state = #councilRows > 0 and "selected" or "muted", detail = "Loot council rows for the selected raid." },
            { label = tostring(#wishlistRows) .. " wishes", state = #wishlistRows > 0 and "selected" or "muted", detail = "Wishlist rows stored locally." },
            { label = tostring(#rngRows) .. " RNG", state = #rngRows > 0 and "expanded" or "muted", detail = "Drop-rate comparison rows." },
        },
        primaryLabel = "Council",
        primaryRoute = "memory.loot",
        primaryParams = { section = "council", raidId = raidId },
        infoBody = "Loot memory intentionally tracks epic awards, hoverable item icons, and local ownership. Non-epic noise should not drive officer decisions.",
    })

    y = addMemoryMetricRow(parent, y, {
        { label = "Latest Epics", value = tostring(#lootEntries), detail = "Latest raid epic award rows.", state = #lootEntries > 0 and "selected" or "muted", routeId = "memory.loot", params = { section = "overview", raidId = raidId } },
        { label = "Council", value = tostring(#councilRows), detail = "Item rows with wishlist/winner context.", state = #councilRows > 0 and "selected" or "muted", routeId = "memory.loot", params = { section = "council", raidId = raidId } },
        { label = "Wishlist", value = tostring(#wishlistRows), detail = "Soft reserve rows.", state = #wishlistRows > 0 and "selected" or "muted", routeId = "memory.loot", params = { section = "wishlist", raidId = raidId } },
        { label = "RNG Rows", value = tostring(#rngRows), detail = "Expected versus actual drop-rate rows.", state = #rngRows > 0 and "expanded" or "muted", routeId = "memory.loot", params = { section = "rng", raidId = raidId } },
    })

    y = addMemorySectionTabs(parent, y, "memory.loot", section, {
        { key = "overview", label = "Overview", width = 98, state = "selected", detail = "Latest winners and loot actions." },
        { key = "council", label = "Council", width = 88, state = "selected", detail = "Raid loot decision rows with icons and ownership." },
        { key = "wishlist", label = "Wishlist", width = 90, state = "selected", detail = "Soft reserves, presets, and who still wants what." },
        { key = "rng", label = "RNG", width = 66, state = "expanded", detail = "Source drop rate versus your actual local raids." },
        { key = "item", label = "Item", width = 68, state = "expanded", detail = "Selected item ownership and tooltip intelligence." },
    }, { raidId = raidId, itemId = itemId })

    y = addMemoryActionTiles(parent, y, {
        { label = "Loot Desk", detail = "Open the full tools workflow for loot decisions.", routeId = "tools.lootdesk", params = { section = "overview", raidId = raidId, itemId = itemId }, state = "selected", icon = "Interface\\Icons\\INV_Box_01" },
        { label = "Who Needs This", detail = "Paste/open an item to inspect need and history.", routeId = "tools.whoneedsthis", params = itemId and { itemId = itemId } or nil, state = "expanded", icon = "Interface\\Icons\\INV_Misc_GroupLooking" },
        { label = "Loot Report", detail = "Open copy-ready loot export.", routeId = "memory.export", params = session and { sessionId = session.id, format = "loot" } or { format = "loot" }, state = "selected", icon = "Interface\\Icons\\INV_Scroll_03" },
        { label = "Player Directory", detail = "Find player ownership and profile loot tabs.", routeId = "memory.players", params = { sort = "loot" }, state = "expanded", icon = "Interface\\Icons\\INV_Misc_Note_05" },
    })

    if section == "council" then
        y = addHeader(parent, "Raid Filter", y)
        local x = 0
        for _, candidateRaidId in ipairs(self.raidOrder or {}) do
            local candidate = self.raids and self.raids[candidateRaidId]
            local label = candidate and (candidate.shortName or candidate.name) or tostring(candidateRaidId)
            x, y = addWrappedButton(parent, label, x, y, 104, function()
                Addon:NavigateToRoute("memory.loot", { section = "council", raidId = candidateRaidId }, { replace = true })
            end, candidateRaidId == raidId and "selected" or "expanded")
        end
        y = y - 42

        y = addHeader(parent, tostring(raid and raid.name or raidId or "All Raids"), y)
        if #councilRows == 0 then
            y = addMemoryEmpty(parent, y, "No council rows for this raid", "Council rows need loot table data, wishlist rows, winners, or actual RNG history.", "tools.lootdesk", { section = "council", raidId = raidId })
        else
            for _, row in ipairs(councilRows) do
                local source = row.source or {}
                local expected = source.dropRate and formatPercent(source.dropRate) or "unknown"
                local actual = row.stats and row.stats.actualRate and formatPercent(row.stats.actualRate) or "no kills"
                local detail = tostring(source.sourceName or source.statisticBossName or "Unknown boss")
                    .. " / expected " .. expected
                    .. " / your raids " .. actual
                    .. " / wants " .. namesLine(row.wishes, 4)
                    .. " / won by " .. namesLine(row.winners, 4)
                y = addMemoryItemCard(parent, y, row, tostring(row.itemName or row.itemLink or row.itemId), detail, #(row.wishes or {}) > 0 and "selected" or "expanded")
            end
        end
    elseif section == "wishlist" then
        y = addWishlistPresetControls(parent, y)
        y = addHeader(parent, "Wishlist Entries", y)
        if #wishlistRows == 0 then
            y = addMemoryEmpty(parent, y, "No wishlist entries yet", "Use /coach wish <player> <item link or id> <note> to add a soft reserve.", "memory.loot", { section = "wishlist", raidId = raidId })
        else
            for _, wish in ipairs(wishlistRows) do
                local winners = self.GetRaidMemoryItemWinners and self:GetRaidMemoryItemWinners(wish.itemId, 4) or {}
                local wantedBy = self:GetRaidMemoryItemWishlist(wish.itemId, 8)
                local note = wish.note and wish.note ~= "" and (" / " .. tostring(wish.note)) or ""
                local contest = #wantedBy > 1 and (" / contested by " .. tostring(#wantedBy)) or ""
                local won = #winners > 0 and (" / already won by " .. namesLine(winners, 4)) or " / no local winner"
                y = addMemoryItemCard(parent, y, wish, tostring(wish.itemLink or wish.itemName or wish.itemId), tostring(wish.playerName) .. note .. contest .. won, #wantedBy > 1 and "selected" or "expanded")
            end
        end
    elseif section == "rng" then
        y = addHeader(parent, "Expected vs Actual Drop Rate", y)
        if #rngRows == 0 then
            y = addMemoryEmpty(parent, y, "No RNG comparison rows", "Kill tracked bosses and record epic drops to compare source drop rates with your raid history.", "memory.sessions")
        else
            for _, row in ipairs(rngRows) do
                local stats = row.stats or {}
                local source = row.source or {}
                local delta = tonumber(stats.delta)
                local state = "muted"
                if delta and delta > 0.01 then
                    state = "expanded"
                elseif delta and delta < -0.01 then
                    state = "danger"
                end
                local detail = tostring(source.sourceName or source.statisticBossName or "Unknown boss")
                    .. " / expected " .. formatPercent(stats.expectedRate)
                    .. " / your raids " .. tostring(stats.dropCount or 0) .. "/" .. tostring(stats.killCount or 0)
                    .. " = " .. formatPercent(stats.actualRate)
                    .. " / delta " .. (delta and ((delta >= 0 and "+" or "") .. formatPercent(delta)) or "unknown")
                y = addMemoryRoutedCard(parent, y, tostring(row.itemName or row.itemId), detail, state, "memory.loot", row.itemId and { section = "item", itemId = row.itemId, raidId = raidId } or { section = "rng", raidId = raidId }, { icon = "Interface\\Icons\\INV_Box_01", height = 76 })
            end
        end
    elseif section == "item" then
        y = addHeader(parent, "Selected Item", y)
        if not itemId then
            y = addMemoryEmpty(parent, y, "No item selected", "Open an item icon from Loot Memory or paste an item into the Loot Desk for full item intelligence.", "tools.lootdesk", { section = "council", raidId = raidId })
        else
            local decisionRows = self.GetLootDecisionRows and self:GetLootDecisionRows(itemId) or {}
            if #decisionRows == 0 then
                y = addMemoryEmpty(parent, y, "No item decision rows", "This item has no local decision data yet.", "tools.lootdecision", { itemId = itemId })
            else
                for _, row in ipairs(decisionRows) do
                    y = addMemoryItemCard(parent, y, row, tostring(row.label or row.itemLink or row.itemName or row.itemId), tostring(row.detail or "Hover icon for item details."), row.state or "selected")
                end
            end
            if self.GetLootIntelLines then
                y = addHeader(parent, "Ownership Intel", y)
                for _, line in ipairs(self:GetLootIntelLines(itemId, 12)) do
                    y = addMemoryRoutedCard(parent, y, memoryTrim(line, 52), line, "muted", nil, nil, { icon = "Interface\\Icons\\INV_Misc_Note_05" })
                end
            end
        end
    else
        y = addHeader(parent, "Latest Epic Winners", y)
        if #lootEntries == 0 then
            y = addMemoryEmpty(parent, y, "No latest epic loot", "Recent tracked epic awards will appear here after a raid or Gargul import.", "memory.loot", { section = "council", raidId = raidId })
        else
            for _, entry in ipairs(lootEntries) do
                local detail = tostring(entry.playerName or "Unknown") .. " / " .. tostring(entry.bossName or (session and session.instanceName) or "Raid")
                if entry.cost then
                    detail = detail .. " / cost " .. tostring(entry.cost)
                end
                y = addMemoryItemCard(parent, y, entry, tostring(entry.itemLink or entry.itemName or entry.itemId), detail, "selected")
            end
        end

        y = addHeader(parent, "RNG Snapshot", y)
        if #rngRows == 0 then
            y = addMemoryEmpty(parent, y, "No RNG comparison yet", "Actual drop rates populate after recorded boss kills and loot drops.", "memory.loot", { section = "rng", raidId = raidId })
        else
            for index, row in ipairs(rngRows) do
                if index > 5 then break end
                local stats = row.stats or {}
                local source = row.source or {}
                local detail = tostring(source.sourceName or source.statisticBossName or "Unknown boss")
                    .. " / expected " .. formatPercent(stats.expectedRate)
                    .. " / your raids " .. formatPercent(stats.actualRate)
                y = addMemoryRoutedCard(parent, y, tostring(row.itemName or row.itemId), detail, "expanded", "memory.loot", row.itemId and { section = "item", itemId = row.itemId, raidId = raidId } or { section = "rng", raidId = raidId }, { icon = "Interface\\Icons\\INV_Box_01" })
            end
        end
    end

    frame.scrollChild:SetHeight(math.max(3200, math.abs(y) + 80))
end

function Addon:ShowRaidMemoryLootCouncil(options)
    options = options or {}
    local params = memoryMergeParams(options.routeParams, { section = "council" })
    return self:ShowRaidMemoryLoot({
        routeId = "memory.loot",
        routeParams = params,
        skipHistory = options.skipHistory,
        replace = options.replace,
        restoreScroll = options.restoreScroll,
    })
end

function Addon:ShowRaidMemoryWarnings(options)
    local frame, parent, y = self:BeginMainTab("memory", "Player Risk Board", 2400, memoryRouteOptions("memory.warnings", options))
    local current = self.GetCurrentRaidWarningRows and self:GetCurrentRaidWarningRows(40) or {}
    local tagged = self.GetRaidMemoryTaggedPlayers and self:GetRaidMemoryTaggedPlayers() or {}
    local toxicCount = 0
    local avoidCount = 0
    local positiveCount = 0
    local noteCount = 0
    for _, player in ipairs(tagged) do
        if player.tag == "toxic" then
            toxicCount = toxicCount + 1
        elseif player.tag == "avoid" then
            avoidCount = avoidCount + 1
        elseif player.tag == "good" or player.tag == "reliable" then
            positiveCount = positiveCount + 1
        else
            noteCount = noteCount + 1
        end
    end

    y = addMemoryTabs(parent, y, "memory.warnings")

    y = addMemoryHero(parent, "Player Risk Board", "A private local board for toxic, avoid, watch, good, reliable, and note tags. Only toxic and avoid tags create current raid warnings.", y, {
        eyebrow = "Private Officer Context",
        state = (#current > 0 or toxicCount > 0 or avoidCount > 0) and "danger" or "expanded",
        texture = "Interface\\Icons\\Spell_Shadow_MindSteal",
        badges = {
            { label = tostring(#current) .. " current", state = #current > 0 and "danger" or "expanded", detail = "Toxic or avoid players visible in the current/latest roster." },
            { label = tostring(toxicCount) .. " toxic", state = toxicCount > 0 and "danger" or "expanded", detail = "Players marked Toxic locally." },
            { label = tostring(avoidCount) .. " avoid", state = avoidCount > 0 and "selected" or "expanded", detail = "Players marked Avoid locally." },
            { label = tostring(positiveCount) .. " good", state = positiveCount > 0 and "expanded" or "muted", detail = "Players marked Good or Reliable." },
        },
        primaryLabel = "Players",
        primaryRoute = "memory.players",
        primaryParams = { filter = "risk" },
        primaryState = "danger",
        infoBody = "Tags are local/private memory and should be used with evidence. Click any player to open notes and profile context.",
    })

    y = addMemoryMetricRow(parent, y, {
        { label = "Current", value = tostring(#current), detail = "Toxic or avoid players in current/latest roster.", state = #current > 0 and "danger" or "expanded", routeId = "memory.players", params = { filter = "current" } },
        { label = "Toxic", value = tostring(toxicCount), detail = "Local toxic tags.", state = toxicCount > 0 and "danger" or "expanded", routeId = "memory.players", params = { filter = "risk" } },
        { label = "Avoid", value = tostring(avoidCount), detail = "Local avoid tags.", state = avoidCount > 0 and "selected" or "expanded", routeId = "memory.players", params = { filter = "risk" } },
        { label = "Notes", value = tostring(noteCount), detail = "Other note tags.", state = noteCount > 0 and "muted" or "expanded", routeId = "memory.players" },
    })

    y = addMemoryActionTiles(parent, y, {
        {
            label = "Scan Current",
            detail = "Capture current raid and surface tagged players.",
            state = "expanded",
            icon = "Interface\\Icons\\INV_Misc_GroupLooking",
            onClick = function()
                Addon:RecordRaidMemoryRoster("warning scan")
                Addon:NavigateToRoute("memory.warnings", nil, { replace = true })
            end,
        },
        { label = "Risk Players", detail = "Open player directory filtered by risk.", routeId = "memory.players", params = { filter = "risk" }, state = "danger", icon = "Interface\\Icons\\Ability_Rogue_FindWeakness" },
        { label = "Attendance", detail = "Check whether risk players are current regulars.", routeId = "memory.attendance", state = "expanded", icon = "Interface\\Icons\\INV_Misc_Hourglass_01" },
        { label = "Dashboard", detail = "Return to Memory dashboard.", routeId = "memory.home", state = "muted", icon = "Interface\\Icons\\INV_Misc_Book_11" },
    })

    y = addHeader(parent, "Current Raid Warnings", y)
    if #current == 0 then
        y = addMemoryRoutedCard(parent, y, "No current warning players", "No toxic or avoid tag is present in the latest current raid roster.", "expanded", "memory.players", { filter = "current" }, { icon = "Interface\\Icons\\INV_Misc_GroupLooking" })
    else
        for _, row in ipairs(current) do
            local note = row.note and row.note ~= "" and (" / " .. tostring(row.note)) or ""
            y = addMemoryRoutedCard(parent, y, tostring(row.displayName or row.playerName), tostring(row.tag or "tag") .. note .. " / click for notes and profile.", row.state or "danger", "memory.player", { playerName = row.playerName, section = "notes" }, { icon = "Interface\\Icons\\Spell_Shadow_MindSteal" })
        end
    end

    local lanes = {
        { key = "toxic", label = "Toxic", state = "danger", icon = "Interface\\Icons\\Spell_Shadow_MindSteal" },
        { key = "avoid", label = "Avoid", state = "selected", icon = "Interface\\Icons\\Ability_Rogue_FindWeakness" },
        { key = "watch", label = "Watch / Notes", state = "muted", icon = "Interface\\Icons\\INV_Misc_Note_05" },
        { key = "good", label = "Good / Reliable", state = "expanded", icon = "Interface\\Icons\\Spell_Holy_Aspiration" },
    }
    for _, lane in ipairs(lanes) do
        y = addHeader(parent, lane.label, y)
        local count = 0
        for _, player in ipairs(tagged) do
            local inLane = (lane.key == "toxic" and player.tag == "toxic")
                or (lane.key == "avoid" and player.tag == "avoid")
                or (lane.key == "good" and (player.tag == "good" or player.tag == "reliable"))
                or (lane.key == "watch" and player.tag ~= "toxic" and player.tag ~= "avoid" and player.tag ~= "good" and player.tag ~= "reliable")
            if inLane then
                count = count + 1
                local note = player.note and player.note ~= "" and player.note or "No private note saved."
                y = addMemoryRoutedCard(parent, y, tagLabel(player) .. ": " .. tostring(player.displayName or player.name), note, tagStates[player.tag] or lane.state, "memory.player", { playerName = player.name, section = "notes" }, { icon = lane.icon })
            end
        end
        if count == 0 then
            y = addMemoryRoutedCard(parent, y, "No " .. lane.label:lower() .. " rows", "No players are currently stored in this lane.", "muted", nil, nil, { icon = lane.icon })
        end
    end

    frame.scrollChild:SetHeight(math.max(2400, math.abs(y) + 80))
end

function Addon:ShowRaidMemoryWishlist(options)
    options = options or {}
    local params = memoryMergeParams(options.routeParams, { section = "wishlist" })
    return self:ShowRaidMemoryLoot({
        routeId = "memory.loot",
        routeParams = params,
        skipHistory = options.skipHistory,
        replace = options.replace,
        restoreScroll = options.restoreScroll,
    })
end

function Addon:ShowRaidMemoryExport(sessionId, options)
    options = options or {}
    local incoming = options.routeParams or {}
    sessionId = incoming.sessionId or sessionId
    local format = incoming.format or "discord"
    local params = sessionId and { sessionId = sessionId, format = format } or { format = format }
    local lines = self:GetRaidExportLines(format, sessionId)
    local session = sessionId and self:GetRaidMemorySession(sessionId) or (self.GetLastRaidMemorySession and self:GetLastRaidMemorySession() or nil)
    local summary = session and self:GetRaidMemorySessionSummary(session) or nil
    local frame, parent, y = self:BeginMainTab("memory", "Export Studio", 2200, memoryRouteOptions("memory.export", options, params))
    y = addMemoryTabs(parent, y, "memory.export")

    y = addMemoryHero(parent, "Export Studio", "Preview copy-ready raid reports for Discord, CSV, attendance, loot, and officer review without leaving the main dialog.", y, {
        eyebrow = "Reports",
        state = #lines > 0 and "selected" or "muted",
        texture = "Interface\\Icons\\INV_Scroll_03",
        badges = {
            { label = tostring(format), state = "selected", detail = "Selected export format." },
            { label = tostring(#lines) .. " lines", state = #lines > 0 and "expanded" or "muted", detail = "Preview lines generated for this format." },
            { label = summary and memoryTrim(summary.instanceName, 14) or "Latest", state = summary and "expanded" or "muted", detail = summary and formatDate(summary.startedAt) or "No selected recorded raid." },
            { label = sessionId and "Session set" or "Latest", state = sessionId and "selected" or "muted", detail = "Report target." },
        },
        primaryLabel = "Print Chat",
        primaryRoute = nil,
        infoBody = "Officer/private notes can be sensitive. Review the preview before printing or sharing lines outside the addon.",
    })

    y = addMemoryMetricRow(parent, y, {
        { label = "Format", value = tostring(format), detail = "Current report format.", state = "selected", routeId = "memory.export", params = params },
        { label = "Lines", value = tostring(#lines), detail = "Generated preview lines.", state = #lines > 0 and "expanded" or "muted", routeId = "memory.export", params = params },
        { label = "Raid", value = summary and memoryTrim(summary.instanceName, 14) or "None", detail = summary and formatDate(summary.startedAt) or "No recorded raid selected.", state = summary and "expanded" or "muted", routeId = summary and "memory.session" or "memory.sessions", params = summary and { sessionId = summary.id } or nil },
        { label = "Privacy", value = "Review", detail = "Check player tags and officer context before sharing.", state = "selected", routeId = "memory.warnings" },
    })

    y = Addon:AddRouteTabs(parent, y, {
        { key = "discord", label = "Discord", routeId = "memory.export", params = { sessionId = sessionId, format = "discord" }, width = 86, state = "selected", tooltip = "Chat-friendly raid summary." },
        { key = "csv", label = "CSV", routeId = "memory.export", params = { sessionId = sessionId, format = "csv" }, width = 62, state = "expanded", tooltip = "Spreadsheet-friendly rows." },
        { key = "attendance", label = "Attendance", routeId = "memory.export", params = { sessionId = sessionId, format = "attendance" }, width = 116, state = "expanded", tooltip = "Roster and attendance report." },
        { key = "loot", label = "Loot", routeId = "memory.export", params = { sessionId = sessionId, format = "loot" }, width = 70, state = "selected", tooltip = "Epic loot winner report." },
        { key = "officer", label = "Officer", routeId = "memory.export", params = { sessionId = sessionId, format = "officer" }, width = 82, state = "selected", tooltip = "Private officer review with tags and no-loot follow-up." },
    }, "memory.export", format)

    y = addMemoryActionTiles(parent, y, {
        {
            label = "Print Chat",
            detail = "Print the preview lines into your local chat frame.",
            state = "expanded",
            icon = "Interface\\Icons\\INV_Scroll_03",
            onClick = function()
                for _, line in ipairs(Addon:GetRaidExportLines(format, sessionId)) do
                    Addon:Print(line)
                end
            end,
        },
        { label = "Choose Raid", detail = "Open recorded raids and pick a session.", routeId = "memory.sessions", state = "selected", icon = "Interface\\Icons\\INV_Misc_Book_11" },
        { label = "Raid Review", detail = "Open the selected/latest raid detail.", routeId = session and "memory.session" or "memory.sessions", params = session and { sessionId = session.id } or nil, state = session and "expanded" or "muted", icon = "Interface\\Icons\\INV_Misc_Note_06" },
        { label = "Warnings", detail = "Review private player tags before sharing reports.", routeId = "memory.warnings", state = "danger", icon = "Interface\\Icons\\Spell_Shadow_MindSteal" },
    })

    y = addHeader(parent, "Preview", y)
    if #lines == 0 then
        y = addMemoryEmpty(parent, y, "No export lines", "Record a raid or choose a different format to generate report lines.", "memory.sessions")
    else
        for index, line in ipairs(lines) do
            local text = tostring(line or "")
            if text == "" then
                y = addMemoryRoutedCard(parent, y, "Blank line", "The report intentionally includes spacing here.", "muted", nil, nil, { icon = "Interface\\Icons\\INV_Misc_Note_05", height = 54 })
            else
                y = addMemoryRoutedCard(parent, y, tostring(index) .. ". " .. memoryTrim(text, 64), text, "muted", nil, nil, { icon = "Interface\\Icons\\INV_Misc_Note_05", height = 64 })
            end
        end
    end

    frame.scrollChild:SetHeight(math.max(2200, math.abs(y) + 80))
end
