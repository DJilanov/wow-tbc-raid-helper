local ADDON_NAME, ns = ...
local Addon = TbcRaidCoach

local function itemIdFromLink(value)
    if type(value) == "number" then
        return value
    end
    value = tostring(value or "")
    local itemId = value:match("Hitem:(%d+):") or value:match("item=(%d+)") or value:match("^(%d+)$")
    return itemId and tonumber(itemId) or nil
end

local function now()
    if GetServerTime then
        return GetServerTime()
    end
    return math.floor(GetTime and GetTime() or 0)
end

local function formatDate(timestamp)
    timestamp = tonumber(timestamp)
    if not timestamp then
        return "unknown date"
    end
    if date then
        return date("%Y-%m-%d", timestamp)
    end
    return tostring(timestamp)
end

local function normalizeTimestamp(value)
    value = tonumber(value)
    if value and value > 100000000000 then
        value = math.floor(value / 1000)
    end
    return value
end

local function formatDropRate(source)
    if not source or not source.dropRate then
        return nil
    end
    local text = string.format("%.2f%%", tonumber(source.dropRate) or 0)
    if source.count and source.outOf then
        text = text .. " (" .. tostring(source.count) .. "/" .. tostring(source.outOf) .. ")"
    end
    return text
end

local function formatPercent(value)
    value = tonumber(value)
    if not value then
        return nil
    end
    return string.format("%.2f%%", value)
end

local function rngSummary(stats)
    if not stats or not stats.killCount or stats.killCount <= 0 then
        return nil
    end
    local actual = formatPercent(stats.actualRate) or "0.00%"
    local text = tostring(stats.dropCount or 0) .. "/" .. tostring(stats.killCount or 0) .. " = " .. actual
    if stats.delta then
        local prefix = stats.delta >= 0 and "+" or ""
        local mood = "even RNG"
        if stats.delta > 0.01 then
            mood = "good RNG"
        elseif stats.delta < -0.01 then
            mood = "bad RNG"
        end
        text = text .. " (" .. prefix .. tostring(formatPercent(stats.delta)) .. " vs expected, " .. mood .. ")"
    end
    return text
end

local function sourceLabel(source, stats)
    if not source then
        return "Unknown source"
    end
    local name = source.sourceName or source.statisticBossName or "Unknown"
    local label = tostring(source.raidName or "Raid") .. " - " .. tostring(name)
    local rate = formatDropRate(source)
    if rate then
        label = label .. " | expected " .. rate
    end
    local actual = rngSummary(stats)
    if actual then
        label = label .. " | your raids " .. actual
    end
    return label
end

local function wishlistLabel(wish)
    local player = wish and (wish.playerName or wish.displayName or wish.playerKey) or "Unknown"
    local note = wish and wish.note and wish.note ~= "" and (" - " .. tostring(wish.note)) or ""
    return tostring(player) .. note
end

local function qualityColor(quality)
    if quality == "legendary" then
        return 1.0, 0.5, 0.0
    elseif quality == "epic" then
        return 0.64, 0.21, 0.93
    elseif quality == "rare" then
        return 0.0, 0.44, 0.87
    end
    return 1, 1, 1
end

function Addon:GetLootItemId(value)
    return itemIdFromLink(value)
end

function Addon:GetLootIntel(value)
    local itemId = itemIdFromLink(value)
    if not itemId or not self.lootByItemId then
        return nil, itemId
    end
    return self.lootByItemId[itemId], itemId
end

function Addon:GetRecentLootEncounterId()
    local active = self.GetActiveEncounter and self:GetActiveEncounter() or nil
    if active then
        return active.id
    end

    local state = self.state or {}
    if state.lastLootEncounterId and state.lastLootEncounterAt and now() - state.lastLootEncounterAt <= 7200 then
        return state.lastLootEncounterId
    end

    return self.charDB and self.charDB.lastEncounterId or nil
end

function Addon:FindLootSourceForItem(value, preferredEncounterId)
    local intel = self:GetLootIntel(value)
    if not intel then
        return nil
    end

    if preferredEncounterId then
        for _, source in ipairs(intel.sources or {}) do
            if source.encounterId == preferredEncounterId then
                return source
            end
        end
    end

    local bossSource
    local bossCount = 0
    local seenEncounters = {}
    for _, source in ipairs(intel.sources or {}) do
        if source.encounterId and not seenEncounters[source.encounterId] then
            bossSource = source
            seenEncounters[source.encounterId] = true
            bossCount = bossCount + 1
        end
    end
    if bossCount == 1 then
        return bossSource
    end
    if bossCount > 1 then
        return nil
    end

    return (intel.sources or {})[1]
end

function Addon:ApplyLootIntelToEntry(entry, details, itemId)
    if not entry then
        return entry
    end
    itemId = itemId or itemIdFromLink(entry.itemLink)
    local preferredEncounterId = details and details.encounterId or nil
    local sourceName = details and details.source or nil
    local detailTimestamp = details and normalizeTimestamp(details.timestamp) or nil
    if not preferredEncounterId and sourceName ~= "gargul_import" and (not detailTimestamp or math.abs(now() - detailTimestamp) <= 7200) then
        preferredEncounterId = self:GetRecentLootEncounterId()
    end
    local source = self:FindLootSourceForItem(itemId, preferredEncounterId)
    if not source then
        return entry
    end

    entry.raidId = source.raidId or entry.raidId
    entry.raidName = source.raidName or entry.raidName
    entry.encounterId = source.encounterId or entry.encounterId
    entry.bossName = source.sourceName or source.statisticBossName or entry.bossName
    entry.lootSourceKind = source.sourceKind or entry.lootSourceKind
    entry.dropRate = source.dropRate or entry.dropRate
    entry.dropCount = source.count or entry.dropCount
    entry.dropOutOf = source.outOf or entry.dropOutOf
    return entry
end

function Addon:GetLootIntelLines(value, ownerLimit)
    local intel, itemId = self:GetLootIntel(value)
    local lines = {}
    if not itemId then
        return { "Usage: /coach loot <item link or item id>" }
    end

    if intel then
        table.insert(lines, tostring(intel.name or ("item " .. tostring(itemId))))
        for _, source in ipairs(intel.sources or {}) do
            local stats = self.GetRaidMemoryLootRngStats and self:GetRaidMemoryLootRngStats(itemId, source) or nil
            table.insert(lines, sourceLabel(source, stats))
            if source.encounterId and (not stats or not stats.killCount or stats.killCount == 0) then
                table.insert(lines, "Your raids: no recorded kills for " .. tostring(source.sourceName or source.statisticBossName or "this boss") .. " yet.")
            end
        end
    else
        table.insert(lines, "No TBC raid source metadata for item " .. tostring(itemId) .. ".")
    end

    local winners = self.GetRaidMemoryItemWinners and self:GetRaidMemoryItemWinners(itemId, ownerLimit or 8) or {}
    local wishes = self.GetRaidMemoryItemWishlist and self:GetRaidMemoryItemWishlist(itemId, ownerLimit or 8) or {}
    if #wishes > 0 then
        table.insert(lines, "Wishlist / soft reserve:")
        for _, wish in ipairs(wishes) do
            table.insert(lines, wishlistLabel(wish))
        end
    end

    if #winners > 0 then
        table.insert(lines, "Tracked winners:")
        for _, winner in ipairs(winners) do
            local countText = winner.count and winner.count > 1 and (" x" .. tostring(winner.count)) or ""
            local bossText = winner.bossName and (" / " .. winner.bossName) or ""
            table.insert(lines, tostring(winner.playerName) .. countText .. " - " .. formatDate(winner.timestamp) .. bossText)
        end
    else
        table.insert(lines, "No tracked raid winners yet.")
    end
    return lines
end

function Addon:PrintLootIntel(value)
    for _, line in ipairs(self:GetLootIntelLines(value, 10)) do
        self:Print(line)
    end
end

function Addon:AddLootIntelTooltipLines(tooltip, itemLink)
    if not tooltip or not itemLink then
        return
    end
    local intel, itemId = self:GetLootIntel(itemLink)
    local winners = itemId and self.GetRaidMemoryItemWinners and self:GetRaidMemoryItemWinners(itemId, 6) or {}
    local wishes = itemId and self.GetRaidMemoryItemWishlist and self:GetRaidMemoryItemWishlist(itemId, 6) or {}
    if not intel and #winners == 0 and #wishes == 0 then
        return
    end
    if tooltip._trcLootIntelItemId == itemId then
        return
    end
    tooltip._trcLootIntelItemId = itemId

    tooltip:AddLine(" ")
    tooltip:AddLine("DJ TBC Raid Assistant", 0.42, 0.88, 1.0)
    if intel then
        local r, g, b = qualityColor(intel.quality)
        tooltip:AddLine(tostring(intel.name or itemLink), r, g, b)
        for index, source in ipairs(intel.sources or {}) do
            if index > 4 then
                tooltip:AddLine("+" .. tostring(#intel.sources - 4) .. " more source(s)", 0.66, 0.78, 0.86)
                break
            end
            local stats = self.GetRaidMemoryLootRngStats and self:GetRaidMemoryLootRngStats(itemId, source) or nil
            tooltip:AddLine(sourceLabel(source, stats), 1, 0.78, 0.25)
        end
    end

    if #wishes > 0 then
        tooltip:AddLine("Wishlist / soft reserve:", 0.42, 0.88, 1.0)
        for index, wish in ipairs(wishes) do
            if index > 5 then
                tooltip:AddLine("+" .. tostring(#wishes - 5) .. " more player(s)", 0.66, 0.78, 0.86)
                break
            end
            tooltip:AddLine(wishlistLabel(wish), 0.9, 0.96, 1.0)
        end
    end

    if #winners > 0 then
        tooltip:AddLine("Won in your raids:", 0.52, 1.0, 0.34)
        for _, winner in ipairs(winners) do
            local countText = winner.count and winner.count > 1 and (" x" .. tostring(winner.count)) or ""
            local bossText = winner.bossName and (" / " .. winner.bossName) or ""
            tooltip:AddLine(tostring(winner.playerName) .. countText .. " - " .. formatDate(winner.timestamp) .. bossText, 0.9, 0.96, 1.0)
        end
    else
        tooltip:AddLine("No tracked raid winners yet.", 0.66, 0.78, 0.86)
    end
    tooltip:Show()
end

function Addon:RegisterLootIntelTooltipHooks()
    if self.lootIntelTooltipHooked then
        return
    end

    local function hookTooltip(tooltip)
        if not tooltip or tooltip._trcLootIntelHooked then
            return
        end
        tooltip._trcLootIntelHooked = true
        tooltip:HookScript("OnTooltipSetItem", function(self)
            local _, link = self:GetItem()
            Addon:AddLootIntelTooltipLines(self, link)
        end)
        tooltip:HookScript("OnTooltipCleared", function(self)
            self._trcLootIntelItemId = nil
        end)
    end

    hookTooltip(GameTooltip)
    hookTooltip(ItemRefTooltip)
    hookTooltip(ShoppingTooltip1)
    hookTooltip(ShoppingTooltip2)
    self.lootIntelTooltipHooked = true
end
