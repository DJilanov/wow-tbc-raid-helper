local ADDON_NAME, ns = ...
local Addon = TbcRaidCoach
local Utils = Addon.Utils

local tagLabels = {
    toxic = "Toxic",
    avoid = "Avoid",
    good = "Good",
    reliable = "Reliable",
    note = "Note",
}

local warningTags = {
    toxic = true,
    avoid = true,
}

local MIN_RECORDED_RAID_PLAYERS = 10
local GARGUL_RECONCILE_SECONDS = 1800

local classColors = {
    WARRIOR = "C79C6E",
    PALADIN = "F58CBA",
    HUNTER = "ABD473",
    ROGUE = "FFF569",
    PRIEST = "FFFFFF",
    SHAMAN = "0070DE",
    MAGE = "69CCF0",
    WARLOCK = "9482C9",
    DRUID = "FF7D0A",
}

local classFilesByGargulId = {
    [1] = "WARRIOR",
    [2] = "PALADIN",
    [3] = "HUNTER",
    [4] = "ROGUE",
    [5] = "PRIEST",
    [6] = "DEATHKNIGHT",
    [7] = "SHAMAN",
    [8] = "MAGE",
    [9] = "WARLOCK",
    [10] = "MONK",
    [11] = "DRUID",
    [12] = "DEMONHUNTER",
    [13] = "EVOKER",
}

local gearSlots = {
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

local function now()
    if GetServerTime then
        return GetServerTime()
    end
    return math.floor(GetTime and GetTime() or 0)
end

local function capListByKeys(map, order, limit)
    while #order > limit do
        local key = table.remove(order, 1)
        if key then
            map[key] = nil
        end
    end
end

local function removeListValue(list, value)
    for index = #(list or {}), 1, -1 do
        if list[index] == value then
            table.remove(list, index)
        end
    end
end

local function currentRealm()
    if GetNormalizedRealmName then
        local realm = GetNormalizedRealmName()
        if realm and realm ~= "" then
            return realm
        end
    end
    local realm = GetRealmName and GetRealmName() or ""
    realm = tostring(realm or ""):gsub("%s+", "")
    return realm ~= "" and realm or nil
end

local function stripColor(value)
    value = tostring(value or "")
    value = value:gsub("|c%x%x%x%x%x%x%x%x", "")
    value = value:gsub("|r", "")
    return value
end

local function stripLinkDecor(value)
    value = stripColor(value)
    value = value:gsub("|Hplayer:.-|h%[(.-)%]|h", "%1")
    value = value:gsub("|Hplayer:.-|h(.-)|h", "%1")
    return Utils.Trim(value)
end

local function normalizePlayerName(name)
    name = stripLinkDecor(name)
    name = name:gsub("%s+", "")
    if name == "" then
        return nil
    end
    if name == "You" or name == "you" then
        name = UnitName and UnitName("player") or name
    end
    if not name:find("-", 1, true) then
        local realm = currentRealm()
        if realm then
            name = name .. "-" .. realm
        end
    end
    local player, realm = name:match("^([^-]+)%-(.+)$")
    if player and realm then
        name = player:sub(1, 1):upper() .. player:sub(2) .. "-" .. realm:gsub("%s+", "")
    end
    return name
end

local function shortName(name)
    name = tostring(name or "")
    return name:match("^([^-]+)") or name
end

local function unitFullName(unit)
    if not UnitName then
        return nil
    end
    local name, realm = UnitName(unit)
    if not name then
        return nil
    end
    if realm and realm ~= "" then
        return name .. "-" .. realm
    end
    return name
end

local function unitClassFile(unit)
    if not UnitClass then
        return nil
    end
    local _, classFile = UnitClass(unit)
    return classFile
end

local function itemIdFromLink(itemLink)
    local itemId = tostring(itemLink or ""):match("Hitem:(%d+):")
    return itemId and tonumber(itemId) or nil
end

local function itemIdFromValue(value)
    if type(value) == "number" then
        return value
    end
    value = tostring(value or "")
    local itemId = value:match("Hitem:(%d+):") or value:match("item=(%d+)") or value:match("^(%d+)$")
    return itemId and tonumber(itemId) or nil
end

local function itemNameFromLink(itemLink)
    return tostring(itemLink or ""):match("%[(.-)%]") or tostring(itemLink or "")
end

local function isGargulSource(source)
    return tostring(source or ""):find("^gargul") ~= nil
end

local function isTemporaryLootSource(source)
    source = tostring(source or "")
    return source == "" or source == "loot" or source == "chat_loot"
end

local function textLooksLikeDisenchant(value)
    value = tostring(value or ""):lower()
    return value:find("disenchant", 1, true) ~= nil
        or value:find("disenchanted", 1, true) ~= nil
        or value:find("disenchanter", 1, true) ~= nil
        or value == "de"
        or value:find("%f[%w]de%f[%W]") ~= nil
        or value:find("shard", 1, true) ~= nil
end

local function normalizeClassFile(classFile)
    if type(classFile) == "number" then
        return classFilesByGargulId[classFile]
    end
    classFile = tostring(classFile or "")
    if classFile == "" then
        return nil
    end
    classFile = classFile:upper():gsub("%s+", "")
    if classColors[classFile] then
        return classFile
    end
    return nil
end

local function findItemLink(message)
    return tostring(message or ""):match("(|c%x%x%x%x%x%x%x%x|Hitem:.-|h%[.-%]|h|r)")
end

local function itemNameFromValue(addon, value, itemId)
    local itemLink = findItemLink(value)
    if itemLink then
        return itemNameFromLink(itemLink), itemLink
    end
    itemId = itemId or itemIdFromValue(value)
    local intel = itemId and addon.lootByItemId and addon.lootByItemId[itemId] or nil
    if intel and intel.name then
        return intel.name, nil
    end
    if itemId and Utils.SafeGetItemName then
        return Utils.SafeGetItemName(itemId), nil
    end
    return tostring(value or "Unknown item"), nil
end

local qualityLabels = {
    [0] = "poor",
    [1] = "common",
    [2] = "uncommon",
    [3] = "rare",
    [4] = "epic",
    [5] = "legendary",
    [6] = "artifact",
}

local qualityRanks = {
    poor = 0,
    common = 1,
    uncommon = 2,
    rare = 3,
    epic = 4,
    legendary = 5,
    artifact = 6,
    heirloom = 6,
}

local function itemQualityRank(value)
    local numeric = tonumber(value)
    if numeric then
        return numeric, qualityLabels[numeric] or tostring(numeric)
    end
    value = tostring(value or ""):lower()
    local rank = qualityRanks[value]
    return rank, rank and qualityLabels[rank] or nil
end

local function itemQualityRankFromLink(link)
    local color = tostring(link or ""):match("|c(%x%x%x%x%x%x%x%x)")
    color = color and color:lower()
    if color == "ff9d9d9d" then
        return 0, "poor"
    elseif color == "ffffffff" then
        return 1, "common"
    elseif color == "ff1eff00" then
        return 2, "uncommon"
    elseif color == "ff0070dd" then
        return 3, "rare"
    elseif color == "ffa335ee" then
        return 4, "epic"
    elseif color == "ffff8000" then
        return 5, "legendary"
    elseif color == "ffe6cc80" then
        return 6, "artifact"
    end
    return nil, nil
end

local function itemQualityRankFromCache(itemLink, itemId)
    if not GetItemInfo then
        return nil, nil
    end
    local ok, _, _, quality = pcall(GetItemInfo, itemLink or itemId)
    if not ok then
        return nil, nil
    end
    return itemQualityRank(quality)
end

local function resolveLootAwardQuality(addon, details, itemId)
    details = details or {}
    local rank, label = itemQualityRank(details.itemQualityRank or details.qualityRank or details.itemQuality or details.quality or details.rarity or details.itemRarity)
    if rank then
        return rank, label, "details"
    end

    rank, label = itemQualityRankFromLink(details.itemLink)
    if rank then
        return rank, label, "link"
    end

    itemId = tonumber(itemId or details.itemId or details.itemID or itemIdFromLink(details.itemLink))
    local intel = itemId and addon.lootByItemId and addon.lootByItemId[itemId] or nil
    if intel then
        rank, label = itemQualityRank(intel.quality)
        if rank then
            return rank, label, "loot_table"
        end
    end

    rank, label = itemQualityRankFromCache(details.itemLink, itemId)
    if rank then
        return rank, label, "item_cache"
    end
    return nil, nil, "unknown"
end

local enchantingMaterialItemIds = {
    [10938] = true, -- Lesser Magic Essence
    [10939] = true, -- Greater Magic Essence
    [10940] = true, -- Strange Dust
    [10978] = true, -- Small Glimmering Shard
    [11082] = true, -- Greater Astral Essence
    [11083] = true, -- Soul Dust
    [11084] = true, -- Large Glimmering Shard
    [11134] = true, -- Lesser Mystic Essence
    [11135] = true, -- Greater Mystic Essence
    [11137] = true, -- Vision Dust
    [11138] = true, -- Small Glowing Shard
    [11139] = true, -- Large Glowing Shard
    [11174] = true, -- Lesser Nether Essence
    [11175] = true, -- Greater Nether Essence
    [11176] = true, -- Dream Dust
    [11177] = true, -- Small Radiant Shard
    [11178] = true, -- Large Radiant Shard
    [14343] = true, -- Small Brilliant Shard
    [14344] = true, -- Large Brilliant Shard
    [16202] = true, -- Lesser Eternal Essence
    [16203] = true, -- Greater Eternal Essence
    [16204] = true, -- Illusion Dust
    [20725] = true, -- Nexus Crystal
    [22445] = true, -- Arcane Dust
    [22446] = true, -- Greater Planar Essence
    [22447] = true, -- Lesser Planar Essence
    [22448] = true, -- Small Prismatic Shard
    [22449] = true, -- Large Prismatic Shard
    [22450] = true, -- Void Crystal
}

local enchantingMaterialNamePatterns = {
    "arcane dust",
    "dream dust",
    "illusion dust",
    "soul dust",
    "strange dust",
    "vision dust",
    "eternal essence",
    "magic essence",
    "mystic essence",
    "nether essence",
    "planar essence",
    "radiant shard",
    "brilliant shard",
    "glimmering shard",
    "glowing shard",
    "prismatic shard",
    "nexus crystal",
    "void crystal",
}

local function isEnchantingMaterialLoot(addon, entry)
    if not entry then
        return false
    end

    local itemId = tonumber(entry.itemId or entry.itemID or itemIdFromLink(entry.itemLink))
    if itemId and enchantingMaterialItemIds[itemId] then
        return true
    end

    local name = entry.itemName or itemNameFromLink(entry.itemLink)
    if (not name or name == "") and itemId and addon and addon.lootByItemId and addon.lootByItemId[itemId] then
        name = addon.lootByItemId[itemId].name
    end
    name = tostring(name or ""):lower()
    for _, pattern in ipairs(enchantingMaterialNamePatterns) do
        if name:find(pattern, 1, true) then
            return true
        end
    end
    return false
end

local function isTrackedEpicLoot(addon, entry)
    local rank = resolveLootAwardQuality(addon, entry, entry and entry.itemId)
    return rank and rank >= 4 and not isEnchantingMaterialLoot(addon, entry)
end

local function sameShortPlayer(left, right)
    if not left or not right then
        return false
    end
    return shortName(stripLinkDecor(left)):lower() == shortName(stripLinkDecor(right)):lower()
end

local function isTemporaryMasterLootHolder(entry)
    if not entry or entry.finalizedByGargul or isGargulSource(entry.source) then
        return false
    end

    local source = tostring(entry.source or "")
    if source ~= "" and source ~= "loot" and source ~= "chat_loot" then
        return false
    end

    local playerName = entry.playerName or entry.playerKey
    if entry.masterLooter and sameShortPlayer(playerName, entry.masterLooter) then
        return true
    end
    if entry.lootMethod == "master" and entry.awardedBy and sameShortPlayer(playerName, entry.awardedBy) then
        return true
    end
    if entry.lootMethod == "master" and entry.raidLeaderName and sameShortPlayer(playerName, entry.raidLeaderName) then
        return true
    end
    return false
end

local function isCountedEpicLootAward(addon, entry)
    return isTrackedEpicLoot(addon, entry) and not isTemporaryMasterLootHolder(entry) and not entry.sentForDisenchant
end

local function currentRaidLeaderName()
    if not UnitIsGroupLeader then
        return nil
    end
    if UnitIsGroupLeader("player") then
        return normalizePlayerName(unitFullName("player"))
    end
    if IsInRaid and IsInRaid() then
        local count = GetNumGroupMembers and GetNumGroupMembers() or 0
        for index = 1, count do
            local unit = "raid" .. index
            if UnitIsGroupLeader(unit) then
                return normalizePlayerName(unitFullName(unit))
            end
        end
    elseif IsInGroup and IsInGroup() then
        local count = GetNumSubgroupMembers and GetNumSubgroupMembers() or 0
        for index = 1, count do
            local unit = "party" .. index
            if UnitIsGroupLeader(unit) then
                return normalizePlayerName(unitFullName(unit))
            end
        end
    end
    return nil
end

local function currentLootMethodInfo()
    if not GetLootMethod then
        return nil, nil
    end
    local method, partyMaster, raidMaster = GetLootMethod()
    local unit
    if method == "master" then
        if raidMaster and raidMaster > 0 then
            unit = "raid" .. tostring(raidMaster)
        elseif partyMaster == 0 then
            unit = "player"
        elseif partyMaster and partyMaster > 0 then
            unit = "party" .. tostring(partyMaster)
        end
    end
    return method, unit and normalizePlayerName(unitFullName(unit)) or nil
end

local function sessionPlayerCount(session)
    return #(session and session.playerOrder or {})
end

local function getRaidSessionLabel(addon, raidId)
    local raid = raidId and addon.raids and addon.raids[raidId] or nil
    if raid then
        return raid.name, "raid", nil, raid.instanceId
    end

    if GetInstanceInfo then
        local instanceName, instanceType, _, difficultyName, maxPlayers, _, _, instanceId = GetInstanceInfo()
        if instanceType == "raid" and instanceName and instanceName ~= "" then
            raidId = addon.FindRaidByInstance and addon:FindRaidByInstance(instanceName, instanceId) or nil
            raid = raidId and addon.raids and addon.raids[raidId] or nil
            if raid then
                return raid.name, instanceType, difficultyName, raid.instanceId or instanceId, raidId, maxPlayers
            end
            return instanceName, instanceType, difficultyName, instanceId, nil, maxPlayers
        end
    end
    return nil, nil, nil, nil, nil, nil
end

local function ensureMemory(addon)
    addon.profile = addon.profile or {}
    addon.profile.raidMemory = addon.profile.raidMemory or {}
    local memory = addon.profile.raidMemory
    memory.players = memory.players or {}
    memory.sessions = memory.sessions or {}
    memory.sessionOrder = memory.sessionOrder or {}
    memory.lootLog = memory.lootLog or {}
    memory.lootOrder = memory.lootOrder or {}
    memory.bossKills = memory.bossKills or {}
    memory.bossKillOrder = memory.bossKillOrder or {}
    memory.rollLog = memory.rollLog or {}
    memory.rollOrder = memory.rollOrder or {}
    memory.wishlist = memory.wishlist or {}
    memory.wishlistOrder = memory.wishlistOrder or {}
    memory.gargulCorrelation = memory.gargulCorrelation or { rows = {}, order = {} }
    memory.gargulCorrelation.rows = memory.gargulCorrelation.rows or {}
    memory.gargulCorrelation.order = memory.gargulCorrelation.order or {}
    return memory
end

local function ensureSessionTracking(session)
    if not session then
        return
    end
    session.attempts = session.attempts or {}
    session.attemptOrder = session.attemptOrder or {}
    session.kills = session.kills or {}
    session.killOrder = session.killOrder or {}
    session.rolls = session.rolls or {}
    session.rollOrder = session.rollOrder or {}
    session.pullReports = session.pullReports or {}
    session.pullReportOrder = session.pullReportOrder or {}
end

local function copyCountMap(map, limit)
    local rows = {}
    for key, value in pairs(map or {}) do
        table.insert(rows, { key = key, value = tonumber(value) or 0 })
    end
    table.sort(rows, function(left, right)
        if left.value == right.value then
            return tostring(left.key) < tostring(right.key)
        end
        return left.value > right.value
    end)

    local copy = {}
    for index, row in ipairs(rows) do
        if limit and index > limit then
            break
        end
        copy[row.key] = row.value
    end
    return copy
end

local function compactDamageBuckets(buckets, limit)
    local rows = {}
    for abilityId, data in pairs(buckets or {}) do
        table.insert(rows, {
            abilityId = abilityId,
            name = data.name,
            count = tonumber(data.count) or 0,
            amount = tonumber(data.amount) or 0,
            players = copyCountMap(data.players, 10),
        })
    end
    table.sort(rows, function(left, right)
        if left.amount == right.amount then
            return left.count > right.count
        end
        return left.amount > right.amount
    end)

    local copy = {}
    for index, row in ipairs(rows) do
        if limit and index > limit then
            break
        end
        copy[row.abilityId] = {
            name = row.name,
            count = row.count,
            amount = row.amount,
            players = row.players,
        }
    end
    return copy
end

local function compactAvoidableBuckets(buckets, limit)
    local rows = {}
    for abilityId, data in pairs(buckets or {}) do
        table.insert(rows, {
            abilityId = abilityId,
            name = data.name,
            count = tonumber(data.count) or 0,
            players = copyCountMap(data.players, 10),
        })
    end
    table.sort(rows, function(left, right)
        if left.count == right.count then
            return tostring(left.name or left.abilityId) < tostring(right.name or right.abilityId)
        end
        return left.count > right.count
    end)

    local copy = {}
    for index, row in ipairs(rows) do
        if limit and index > limit then
            break
        end
        copy[row.abilityId] = {
            name = row.name,
            count = row.count,
            players = row.players,
        }
    end
    return copy
end

local function compactDeathRows(deaths, limit)
    local copy = {}
    for index, death in ipairs(deaths or {}) do
        if limit and index > limit then
            break
        end

        local damageWindow
        if death.damageWindow then
            damageWindow = {}
            for damageIndex, damage in ipairs(death.damageWindow) do
                if damageIndex > 6 then
                    break
                end
                table.insert(damageWindow, {
                    time = damage.time,
                    spellId = damage.spellId,
                    spellName = damage.spellName,
                    sourceName = damage.sourceName,
                    amount = damage.amount,
                })
            end
        end

        table.insert(copy, {
            name = death.name,
            guid = death.guid,
            time = death.time,
            healthstoneReady = death.healthstoneReady,
            potionReady = death.potionReady,
            lastAlert = death.lastAlert and {
                encounterId = death.lastAlert.encounterId,
                abilityId = death.lastAlert.abilityId,
                text = death.lastAlert.text,
                reason = death.lastAlert.reason,
                startedAt = death.lastAlert.startedAt,
            } or nil,
            damageWindow = damageWindow,
        })
    end
    return copy
end

local function countTableEntries(map)
    local count = 0
    for _ in pairs(map or {}) do
        count = count + 1
    end
    return count
end

local compactMetricBreakdown

local function compactMetricPlayers(players, limit)
    local rows = {}
    for playerName, data in pairs(players or {}) do
        local row = {
            playerName = playerName,
            total = tonumber(data.total) or 0,
            count = tonumber(data.count) or 0,
            max = tonumber(data.max) or 0,
            mitigated = tonumber(data.mitigated) or 0,
            raw = tonumber(data.raw) or 0,
            crushingCount = tonumber(data.crushingCount) or 0,
            crushingMax = tonumber(data.crushingMax) or 0,
            overheal = tonumber(data.overheal) or 0,
            petDamage = tonumber(data.petDamage) or 0,
        }
        if data.firstAt and data.lastAt then
            row.firstAt = tonumber(data.firstAt)
            row.lastAt = tonumber(data.lastAt)
            row.activeSeconds = math.max(0, (tonumber(data.lastAt) or 0) - (tonumber(data.firstAt) or 0))
        end
        if countTableEntries(data.bySpell) > 0 then
            row.bySpell = compactMetricBreakdown(data.bySpell, 5)
        end
        if countTableEntries(data.byTarget) > 0 then
            row.byTarget = compactMetricBreakdown(data.byTarget, 5)
        end
        table.insert(rows, row)
    end
    table.sort(rows, function(left, right)
        if left.total == right.total then
            return tostring(left.playerName) < tostring(right.playerName)
        end
        return left.total > right.total
    end)
    while limit and #rows > limit do
        table.remove(rows)
    end
    return rows
end

compactMetricBreakdown = function(map, limit)
    local rows = {}
    for key, data in pairs(map or {}) do
        table.insert(rows, {
            key = tostring(key),
            id = data.id,
            name = data.name or key,
            total = tonumber(data.total) or 0,
            count = tonumber(data.count) or 0,
            max = tonumber(data.max) or 0,
        })
    end
    table.sort(rows, function(left, right)
        if left.total == right.total then
            if left.count == right.count then
                return tostring(left.name) < tostring(right.name)
            end
            return left.count > right.count
        end
        return left.total > right.total
    end)
    while limit and #rows > limit do
        table.remove(rows)
    end
    return rows
end

local function compactEvidenceRows(rows, limit)
    local compacted = {}
    local startIndex = 1
    if limit and #(rows or {}) > limit then
        startIndex = #rows - limit + 1
    end
    for index = startIndex, #(rows or {}) do
        local row = rows[index]
        if row then
            table.insert(compacted, {
                at = row.at,
                subevent = row.subevent,
                sourceName = row.sourceName,
                destName = row.destName,
                spellId = row.spellId,
                spellName = row.spellName,
                extraSpellId = row.extraSpellId,
                extraSpellName = row.extraSpellName,
            })
        end
    end
    return compacted
end

local function compactEvidenceBucket(bucket, limitRows)
    bucket = bucket or {}
    return {
        total = tonumber(bucket.total) or 0,
        byPlayer = compactMetricBreakdown(bucket.byPlayer, 12),
        bySpell = compactMetricBreakdown(bucket.bySpell, 12),
        rows = compactEvidenceRows(bucket.rows, limitRows or 20),
    }
end

local function compactPullAnalytics(analytics)
    analytics = analytics or {}
    local bossDamage = analytics.bossDamageToPlayers or {}
    local raidDamage = analytics.raidDamageToBoss or {}
    local raidHealing = analytics.raidHealing or {}
    return {
        bossDamageToPlayers = {
            total = tonumber(bossDamage.total) or 0,
            count = tonumber(bossDamage.count) or 0,
            max = tonumber(bossDamage.max) or 0,
            mitigated = tonumber(bossDamage.mitigated) or 0,
            raw = tonumber(bossDamage.raw) or 0,
            crushingCount = tonumber(bossDamage.crushingCount) or 0,
            crushingMax = tonumber(bossDamage.crushingMax) or 0,
            byPlayer = compactMetricPlayers(bossDamage.byPlayer, 10),
        },
        raidDamageToBoss = {
            total = tonumber(raidDamage.total) or 0,
            count = tonumber(raidDamage.count) or 0,
            byPlayer = compactMetricPlayers(raidDamage.byPlayer, 20),
            bySpell = compactMetricBreakdown(raidDamage.bySpell, 16),
            byTarget = compactMetricBreakdown(raidDamage.byTarget, 12),
        },
        raidHealing = {
            total = tonumber(raidHealing.total) or 0,
            overheal = tonumber(raidHealing.overheal) or 0,
            count = tonumber(raidHealing.count) or 0,
            byPlayer = compactMetricPlayers(raidHealing.byPlayer, 20),
        },
        interrupts = compactEvidenceBucket(analytics.interrupts, 20),
        dispels = compactEvidenceBucket(analytics.dispels, 20),
        crowdControlBreaks = compactEvidenceBucket(analytics.crowdControlBreaks, 20),
        bossCasts = compactEvidenceBucket(analytics.bossCasts, 24),
    }
end

local function compactPullReport(pull, session, encounter)
    local pullId = pull.pullId
        or (tostring(pull.encounterId or "unknown") .. ":" .. tostring(pull.startedServerAt or pull.startedAt or now()) .. ":" .. tostring(math.floor((pull.startedAt or 0) * 1000)))
    return {
        pullId = tostring(pullId),
        sessionId = session and session.id or pull.sessionId,
        raidId = encounter and encounter.raidId or pull.raidId,
        raidName = encounter and encounter.raidName or pull.raidName,
        encounterId = pull.encounterId,
        encounterName = encounter and encounter.name or pull.encounterName,
        success = pull.success == true,
        duration = tonumber(pull.duration) or 0,
        startedAt = pull.startedAt,
        endedAt = pull.endedAt,
        startedServerAt = pull.startedServerAt,
        endedServerAt = pull.endedServerAt,
        deathCount = #(pull.deaths or {}),
        avoidableCount = countTableEntries(pull.avoidable),
        damageBucketCount = countTableEntries(pull.damageByAbility),
        missedSurvival = pull.missedSurvival or 0,
        analytics = compactPullAnalytics(pull.analytics),
        deaths = compactDeathRows(pull.deaths, 12),
        avoidable = compactAvoidableBuckets(pull.avoidable, 10),
        damageByAbility = compactDamageBuckets(pull.damageByAbility, 12),
        strategySnapshot = pull.strategySnapshot,
    }
end

local function inferSessionRaidId(addon, session)
    if not session then
        return nil
    end
    if session.raidId and addon.raids and addon.raids[session.raidId] then
        return session.raidId
    end
    if addon.FindRaidByInstance then
        local raidId = addon:FindRaidByInstance(session.instanceName, session.instanceId)
        if raidId and addon.raids and addon.raids[raidId] then
            return raidId
        end
    end
    for _, encounterId in ipairs(session.attemptOrder or {}) do
        local attempt = session.attempts and session.attempts[encounterId] or nil
        if attempt and attempt.raidId and addon.raids and addon.raids[attempt.raidId] then
            return attempt.raidId
        end
        local encounter = addon.GetEncounter and addon:GetEncounter(encounterId) or nil
        if encounter and encounter.raidId and addon.raids and addon.raids[encounter.raidId] then
            return encounter.raidId
        end
    end
    for _, encounterId in ipairs(session.killOrder or {}) do
        local encounter = addon.GetEncounter and addon:GetEncounter(encounterId) or nil
        if encounter and encounter.raidId and addon.raids and addon.raids[encounter.raidId] then
            return encounter.raidId
        end
    end
    return nil
end

local function normalizeSessionRaid(addon, session)
    local raidId = inferSessionRaidId(addon, session)
    local raid = raidId and addon.raids and addon.raids[raidId] or nil
    if not raid then
        return nil
    end
    session.raidId = raidId
    session.instanceName = raid.name
    session.instanceType = "raid"
    session.instanceId = raid.instanceId or session.instanceId
    return raidId
end

local function isDisplayableRaidSession(addon, session)
    if not session then
        return false
    end
    if not normalizeSessionRaid(addon, session) then
        return false
    end
    return sessionPlayerCount(session) >= MIN_RECORDED_RAID_PLAYERS
end

local RAID_MEMORY_INDEX_MAX_AGE = 8

local function runtimeTimestamp()
    return GetTime and GetTime() or now()
end

local function invalidateRaidMemoryCache(addon, reason)
    addon.raidMemoryCacheRevision = (addon.raidMemoryCacheRevision or 0) + 1
    addon.raidMemoryCacheInvalidatedBy = reason
    addon.raidMemoryIndex = nil
end

local function raidMemorySignature(memory)
    return table.concat({
        tostring(#(memory.sessionOrder or {})),
        tostring(#(memory.lootOrder or {})),
        tostring(#(memory.rollOrder or {})),
        tostring(#(memory.wishlistOrder or {})),
        tostring(#(memory.bossKillOrder or {})),
    }, ":")
end

local function calculateSessionSummary(addon, session, lootCount)
    if not session then
        return nil
    end

    ensureSessionTracking(session)
    local attempts = 0
    local bossKills = 0
    for _, attempt in pairs(session.attempts or {}) do
        attempts = attempts + (attempt.attempts or 0)
    end
    for _, count in pairs(session.kills or {}) do
        bossKills = bossKills + (tonumber(count) or 0)
    end

    local startAt = session.firstMobKillAt or session.startedAt
    local endAt = session.lastBossKillAt or session.endedAt or session.lastSeenAt
    local clearDuration
    if startAt and endAt and endAt >= startAt then
        clearDuration = endAt - startAt
    end

    if lootCount == nil then
        lootCount = 0
        local memory = ensureMemory(addon)
        for _, lootKey in ipairs(session.lootOrder or {}) do
            local entry = memory.lootLog[lootKey]
            if entry and isCountedEpicLootAward(addon, entry) then
                lootCount = lootCount + 1
            end
        end
    end

    return {
        id = session.id,
        instanceName = session.instanceName,
        raidId = session.raidId,
        startedAt = session.startedAt,
        endedAt = session.endedAt,
        firstMobKillAt = session.firstMobKillAt,
        firstMobKillName = session.firstMobKillName,
        lastBossKillAt = session.lastBossKillAt,
        playerCount = sessionPlayerCount(session),
        lootCount = lootCount or 0,
        bossKills = bossKills,
        attempts = attempts,
        clearDuration = clearDuration,
    }
end

local function copyIndexedRows(rows, limit)
    local copy = {}
    for index, row in ipairs(rows or {}) do
        if limit and index > limit then
            break
        end
        table.insert(copy, row)
    end
    return copy
end

local function ensureBossIndexRow(addon, rowsByBoss, encounterId, attempt, fallback)
    if not encounterId then
        return nil
    end
    local encounter = addon.GetEncounter and addon:GetEncounter(encounterId) or nil
    local row = rowsByBoss[encounterId]
    if not row then
        row = {
            encounterId = encounterId,
            encounterName = (attempt and attempt.encounterName) or (fallback and fallback.encounterName) or (encounter and encounter.name) or encounterId,
            raidId = (attempt and attempt.raidId) or (fallback and fallback.raidId) or (encounter and encounter.raidId),
            raidName = (attempt and attempt.raidName) or (fallback and fallback.raidName) or (encounter and encounter.raidName),
            attempts = 0,
            kills = 0,
            wipes = 0,
            totalDuration = 0,
            killDuration = 0,
            bestKillDuration = nil,
            lootCount = 0,
        }
        rowsByBoss[encounterId] = row
    end
    return row
end

local function ensureRaidMemoryIndex(addon, options)
    options = options or {}
    local memory = ensureMemory(addon)
    local signature = raidMemorySignature(memory)
    local revision = addon.raidMemoryCacheRevision or 0
    local timestamp = runtimeTimestamp()
    local maxAge = options.maxAge or RAID_MEMORY_INDEX_MAX_AGE
    local cached = addon.raidMemoryIndex
    if cached
        and cached.signature == signature
        and cached.revision == revision
        and timestamp - (cached.builtAt or 0) <= maxAge
    then
        return cached
    end

    local buildStartedAt = debugprofilestop and debugprofilestop() or (runtimeTimestamp() * 1000)
    local index = {
        builtAt = timestamp,
        signature = signature,
        revision = revision,
        sessions = {},
        sessionsById = {},
        sessionsByRaid = {},
        summaries = {},
        raidStats = {},
        sessionLootCounts = {},
        playerSessionCounts = {},
        playerLoot = {},
        itemWinners = {},
        dropCountsByEncounter = {},
        bossFarmRows = {},
        lootFairnessRows = {},
        totalDisplayableSessions = 0,
        totalLoot = 0,
    }

    local bossRowsByEncounter = {}
    for orderIndex = #(memory.sessionOrder or {}), 1, -1 do
        local sessionId = memory.sessionOrder[orderIndex]
        local session = memory.sessions[sessionId]
        if isDisplayableRaidSession(addon, session) then
            ensureSessionTracking(session)
            index.totalDisplayableSessions = index.totalDisplayableSessions + 1
            table.insert(index.sessions, session)
            index.sessionsById[session.id] = session

            local raidId = session.raidId
            if raidId then
                index.sessionsByRaid[raidId] = index.sessionsByRaid[raidId] or {}
                table.insert(index.sessionsByRaid[raidId], session)
            end

            for _, playerKey in ipairs(session.playerOrder or {}) do
                index.playerSessionCounts[playerKey] = (index.playerSessionCounts[playerKey] or 0) + 1
            end

            for _, encounterId in ipairs(session.attemptOrder or {}) do
                local attempt = session.attempts and session.attempts[encounterId]
                if attempt then
                    local row = ensureBossIndexRow(addon, bossRowsByEncounter, encounterId, attempt)
                    row.attempts = row.attempts + (attempt.attempts or 0)
                    row.kills = row.kills + (attempt.kills or 0)
                    row.wipes = row.wipes + (attempt.wipes or 0)
                    row.totalDuration = row.totalDuration + (attempt.totalDuration or 0)
                    row.killDuration = row.killDuration + (attempt.killDuration or 0)
                    if attempt.bestKillDuration and (not row.bestKillDuration or attempt.bestKillDuration < row.bestKillDuration) then
                        row.bestKillDuration = attempt.bestKillDuration
                    end
                end
            end
        end
    end

    for indexInOrder = #(memory.lootOrder or {}), 1, -1 do
        local lootKey = memory.lootOrder[indexInOrder]
        local entry = memory.lootLog[lootKey]
        if entry and isCountedEpicLootAward(addon, entry) then
            index.totalLoot = index.totalLoot + 1
            if entry.sessionId then
                index.sessionLootCounts[entry.sessionId] = (index.sessionLootCounts[entry.sessionId] or 0) + 1
            end
            if entry.playerKey then
                index.playerLoot[entry.playerKey] = index.playerLoot[entry.playerKey] or {}
                table.insert(index.playerLoot[entry.playerKey], entry)
            end
            if entry.itemId and entry.playerKey then
                local itemId = tonumber(entry.itemId)
                if itemId then
                    local winners = index.itemWinners[itemId] or {}
                    local winner = winners[entry.playerKey]
                    if winner then
                        winner.count = (winner.count or 1) + 1
                        winner.firstTimestamp = math.min(winner.firstTimestamp or entry.timestamp or 0, entry.timestamp or winner.firstTimestamp or 0)
                    else
                        winners[entry.playerKey] = {
                            playerKey = entry.playerKey,
                            playerName = entry.playerName,
                            timestamp = entry.timestamp,
                            firstTimestamp = entry.timestamp,
                            itemLink = entry.itemLink,
                            bossName = entry.bossName,
                            raidName = entry.raidName,
                            count = 1,
                        }
                    end
                    index.itemWinners[itemId] = winners
                end
            end
            if entry.encounterId then
                local row = ensureBossIndexRow(addon, bossRowsByEncounter, entry.encounterId, nil, {
                    encounterName = entry.bossName,
                    raidId = entry.raidId,
                    raidName = entry.raidName,
                })
                row.lootCount = (row.lootCount or 0) + 1
                row.lootByItem = row.lootByItem or {}
                local itemName = tostring(entry.itemName or entry.itemLink or entry.itemId or "Unknown item")
                row.lootByItem[itemName] = (row.lootByItem[itemName] or 0) + 1

                local itemId = tonumber(entry.itemId)
                if itemId then
                    index.dropCountsByEncounter[entry.encounterId] = index.dropCountsByEncounter[entry.encounterId] or {}
                    index.dropCountsByEncounter[entry.encounterId][itemId] = (index.dropCountsByEncounter[entry.encounterId][itemId] or 0) + 1
                end
            end
        end
    end

    for _, encounterId in ipairs(memory.bossKillOrder or {}) do
        local bucket = memory.bossKills[encounterId]
        if bucket then
            local row = ensureBossIndexRow(addon, bossRowsByEncounter, encounterId, nil, bucket)
            row.kills = math.max(row.kills or 0, tonumber(bucket.count) or 0)
        end
    end

    for _, session in ipairs(index.sessions) do
        local summary = calculateSessionSummary(addon, session, index.sessionLootCounts[session.id] or 0)
        index.summaries[session.id] = summary
        local raidId = session.raidId
        local stats = raidId and index.raidStats[raidId] or nil
        if raidId and not stats then
            stats = {
                sessions = 0,
                bossKills = 0,
                attempts = 0,
                wipes = 0,
                lootCount = 0,
                totalClear = 0,
                clearCount = 0,
                bestClear = nil,
                lastSummary = nil,
            }
            index.raidStats[raidId] = stats
        end
        if stats and summary then
            stats.sessions = stats.sessions + 1
            stats.bossKills = stats.bossKills + (summary.bossKills or 0)
            stats.attempts = stats.attempts + (summary.attempts or 0)
            stats.lootCount = stats.lootCount + (summary.lootCount or 0)
            stats.lastSummary = stats.lastSummary or summary
            if summary.clearDuration and summary.clearDuration > 0 then
                stats.totalClear = stats.totalClear + summary.clearDuration
                stats.clearCount = stats.clearCount + 1
                if not stats.bestClear or summary.clearDuration < stats.bestClear then
                    stats.bestClear = summary.clearDuration
                end
            end
        end
    end

    for _, row in pairs(bossRowsByEncounter) do
        if row.raidId and index.raidStats[row.raidId] then
            index.raidStats[row.raidId].wipes = (index.raidStats[row.raidId].wipes or 0) + (row.wipes or 0)
        end
        if row.lootByItem then
            for itemName, count in pairs(row.lootByItem) do
                if not row.topLoot or count > row.topLoot.count then
                    row.topLoot = { itemName = itemName, count = count }
                end
            end
        end
        table.insert(index.bossFarmRows, row)
    end
    table.sort(index.bossFarmRows, function(left, right)
        if (left.kills or 0) == (right.kills or 0) then
            return tostring(left.encounterName) < tostring(right.encounterName)
        end
        return (left.kills or 0) > (right.kills or 0)
    end)

    for _, stats in pairs(index.raidStats) do
        stats.avgClear = stats.clearCount > 0 and (stats.totalClear / stats.clearCount) or nil
    end

    for key, player in pairs(memory.players or {}) do
        local attended = index.playerSessionCounts[key] or 0
        if attended > 0 then
            local lootCount = tonumber(player.lootCount) or 0
            table.insert(index.lootFairnessRows, {
                playerKey = key,
                playerName = player.name or key,
                displayName = player.displayName or shortName(key),
                classFile = player.classFile,
                attended = attended,
                lootCount = lootCount,
                lootPerRaid = lootCount / attended,
                lastLootAt = player.lastLootAt,
                lastLoot = player.lastLoot,
                tag = player.tag,
            })
        end
    end
    table.sort(index.lootFairnessRows, function(left, right)
        if left.lootPerRaid == right.lootPerRaid then
            return left.attended > right.attended
        end
        return left.lootPerRaid < right.lootPerRaid
    end)

    addon.raidMemoryIndex = index
    if addon.RecordProfilerProviderTiming then
        local buildFinishedAt = debugprofilestop and debugprofilestop() or (runtimeTimestamp() * 1000)
        addon:RecordProfilerProviderTiming("RaidMemoryIndex", buildFinishedAt - buildStartedAt, "sessions " .. tostring(#index.sessions) .. " / loot " .. tostring(index.totalLoot or 0))
    end
    return index
end

function Addon:InvalidateRaidMemoryCache(reason)
    invalidateRaidMemoryCache(self, reason)
end

function Addon:GetRaidMemoryIndex(options)
    return ensureRaidMemoryIndex(self, options)
end

function Addon:GetRaidMemoryRaidStats(raidId)
    local index = ensureRaidMemoryIndex(self)
    local stats = raidId and index.raidStats[raidId] or nil
    if stats then
        return stats
    end
    return {
        sessions = 0,
        bossKills = 0,
        attempts = 0,
        wipes = 0,
        lootCount = 0,
        totalClear = 0,
        clearCount = 0,
        bestClear = nil,
        lastSummary = nil,
        avgClear = nil,
    }
end

local function markRaidMemorySessionEnded(session)
    if not session or session.endedAt then
        return
    end
    session.endedAt = now()
    session.duration = math.max(0, session.endedAt - (session.startedAt or session.endedAt))
    session.lastSeenAt = session.lastSeenAt or session.endedAt
end

local function currentRaidGroupSize()
    if not IsInRaid or not IsInRaid() then
        return 0
    end
    return GetNumGroupMembers and GetNumGroupMembers() or 0
end

local function canCreateRaidMemorySession(addon, raidId)
    raidId = raidId or (addon.GetCurrentRaidId and addon:GetCurrentRaidId() or nil)
    if not raidId or not addon.raids or not addon.raids[raidId] then
        return false, nil
    end
    if currentRaidGroupSize() < MIN_RECORDED_RAID_PLAYERS then
        return false, raidId
    end
    return true, raidId
end

local function chooseLootSession(addon, timestamp)
    local session = addon:GetCurrentRaidMemorySession()
    if session and not session.endedAt then
        return session
    end

    local lastSession = addon:GetLastRaidMemorySession()
    if lastSession and timestamp and lastSession.startedAt then
        local sessionEnd = lastSession.endedAt or lastSession.lastSeenAt or lastSession.startedAt
        if timestamp >= lastSession.startedAt - 1800 and timestamp <= sessionEnd + 21600 then
            return lastSession
        end
    end

    local canCreate = canCreateRaidMemorySession(addon)
    if canCreate then
        return addon:EnsureRaidMemorySession()
    end
    return nil
end

local function attachLootToSession(session, lootKey)
    if not session or not lootKey then
        return
    end
    ensureSessionTracking(session)
    session.loot = session.loot or {}
    session.lootOrder = session.lootOrder or {}
    if not session.loot[lootKey] then
        table.insert(session.lootOrder, lootKey)
    end
    session.loot[lootKey] = true
end

local function syncLootEntryReferences(memory, entry)
    if not entry or not entry.key then
        return
    end

    local function copyFields(row)
        row.itemId = entry.itemId
        row.itemName = entry.itemName
        row.itemLink = entry.itemLink
        row.itemQuality = entry.itemQuality
        row.playerName = entry.playerName
        row.gargulChecksum = entry.gargulChecksum
        row.finalizedByGargul = entry.finalizedByGargul
        row.temporaryLootPlayerName = entry.temporaryLootPlayerName
    end

    local decisionQueue = memory.lootDecisionOpens
    if decisionQueue and decisionQueue.rows then
        for _, row in pairs(decisionQueue.rows) do
            if row and row.lootKey == entry.key then
                copyFields(row)
            end
        end
    end

    local receipts = memory.lootDecisionReceipts
    if receipts and receipts.receipts then
        for _, receipt in pairs(receipts.receipts) do
            if receipt and receipt.lootKey == entry.key then
                copyFields(receipt)
            end
        end
    end
end

local function refreshPlayerLootSummary(memory, playerKey)
    local player = playerKey and memory.players and memory.players[playerKey] or nil
    if not player then
        return
    end

    local lootCount = 0
    local lastLootAt
    local lastLoot
    for _, lootKey in ipairs(memory.lootOrder or {}) do
        local entry = memory.lootLog[lootKey]
        if entry and entry.playerKey == playerKey and isCountedEpicLootAward(Addon, entry) then
            lootCount = lootCount + 1
            if not lastLootAt or (entry.timestamp or 0) >= lastLootAt then
                lastLootAt = entry.timestamp
                lastLoot = entry.itemLink or entry.itemName
            end
        end
    end
    player.lootCount = lootCount
    player.lastLootAt = lastLootAt
    player.lastLoot = lastLoot
end

local function updateLootEntry(memory, entry, player, playerKey, session, details, itemId, timestamp, source)
    local changed = false
    local oldPlayerKey

    if entry.playerKey ~= playerKey then
        oldPlayerKey = entry.playerKey
        entry.playerKey = playerKey
        entry.playerName = player.name
        changed = true
    end

    local function setField(key, value)
        if value ~= nil and entry[key] ~= value then
            entry[key] = value
            changed = true
        end
    end

    if session then
        setField("sessionId", session.id)
    end
    setField("itemLink", details.itemLink)
    setField("itemName", itemNameFromLink(details.itemLink))
    setField("itemId", itemId)
    setField("timestamp", timestamp)
    if source == "gargul_edit" or not isGargulSource(entry.source) then
        setField("source", source)
    end
    setField("cost", details.cost)
    setField("received", details.received)
    setField("awardRoll", details.awardRoll)
    setField("rollSource", details.rollSource)
    setField("gargulChecksum", details.gargulChecksum)
    setField("gargulAwardedTo", details.gargulAwardedTo)
    setField("gargulAwardedBy", details.gargulAwardedBy)
    setField("gargulSessionId", details.gargulSessionId)
    setField("gargulAwardSource", details.gargulAwardSource)
    setField("gargulWinnerField", details.gargulWinnerField)
    setField("rawMessage", details.rawMessage)
    setField("itemQuality", details.itemQuality)
    setField("itemQualityRank", details.itemQualityRank)
    setField("qualitySource", details.qualitySource)
    setField("awardedBy", details.awardedBy)
    setField("masterLooter", details.masterLooter)
    setField("raidLeaderName", details.raidLeaderName)
    setField("lootMethod", details.lootMethod)
    setField("temporaryLootPlayerName", details.temporaryLootPlayerName)
    setField("temporaryLootPlayerKey", details.temporaryLootPlayerKey)
    setField("finalizedByGargul", details.finalizedByGargul)
    setField("sentForDisenchant", details.sentForDisenchant)
    setField("disenchantPlayerName", details.disenchantPlayerName)
    setField("disenchantReason", details.disenchantReason)

    attachLootToSession(session, entry.key)
    if Addon.ApplyLootIntelToEntry then
        Addon:ApplyLootIntelToEntry(entry, details, itemId)
    end
    syncLootEntryReferences(memory, entry)
    if oldPlayerKey then
        refreshPlayerLootSummary(memory, oldPlayerKey)
    end
    refreshPlayerLootSummary(memory, playerKey)
    if changed then
        invalidateRaidMemoryCache(Addon, "loot update")
    end
    return changed
end

local function tagLabel(tag)
    return tagLabels[tag] or tostring(tag or "None")
end

local function formatTime(timestamp)
    timestamp = tonumber(timestamp)
    if not timestamp then
        return "unknown"
    end
    if date then
        return date("%Y-%m-%d %H:%M", timestamp)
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

local function sameLootSession(entry, session)
    if not session then
        return true
    end
    return not entry.sessionId or entry.sessionId == session.id
end

local function findLootEntryByGargulChecksum(memory, checksum)
    if not checksum or checksum == "" then
        return nil
    end
    for _, key in ipairs(memory.lootOrder or {}) do
        local entry = memory.lootLog[key]
        if entry and tostring(entry.gargulChecksum or "") == tostring(checksum) then
            return entry
        end
    end
    return nil
end

local function findTemporaryLootEntryForGargul(memory, itemId, timestamp, session)
    if not itemId then
        return nil
    end

    local best
    local bestDelta
    for index = #(memory.lootOrder or {}), 1, -1 do
        local entry = memory.lootLog[memory.lootOrder[index]]
        if entry
            and tonumber(entry.itemId) == tonumber(itemId)
            and isTemporaryLootSource(entry.source)
            and not entry.finalizedByGargul
            and sameLootSession(entry, session)
        then
            local delta = math.abs((normalizeTimestamp(entry.timestamp) or 0) - (timestamp or 0))
            if delta <= GARGUL_RECONCILE_SECONDS and (not bestDelta or delta < bestDelta) then
                best = entry
                bestDelta = delta
            end
        end
    end
    return best, bestDelta
end

local function parseItemEnhancements(itemLink)
    local itemString = tostring(itemLink or ""):match("Hitem:([^|]+)")
    if not itemString then
        return nil, nil, {}
    end

    local fields = {}
    local startIndex = 1
    for index = 1, 6 do
        local nextIndex = itemString:find(":", startIndex, true)
        if nextIndex then
            fields[index] = itemString:sub(startIndex, nextIndex - 1)
            startIndex = nextIndex + 1
        else
            fields[index] = itemString:sub(startIndex)
            startIndex = #itemString + 1
        end
    end

    local itemId = tonumber(fields[1])
    local enchantId = tonumber(fields[2])
    if enchantId == 0 then
        enchantId = nil
    end
    local gems = {}
    for index = 3, 6 do
        local gemId = tonumber(fields[index])
        if gemId and gemId > 0 then
            table.insert(gems, gemId)
        end
    end
    return itemId, enchantId, gems
end

local function currentGroupRoster()
    local roster = {}
    if IsInRaid and IsInRaid() then
        local count = GetNumGroupMembers and GetNumGroupMembers() or 0
        for index = 1, count do
            local unit = "raid" .. index
            local name = unitFullName(unit)
            if name then
                local subgroup = GetRaidRosterInfo and select(3, GetRaidRosterInfo(index)) or nil
                table.insert(roster, {
                    name = normalizePlayerName(name),
                    shortName = shortName(name),
                    classFile = unitClassFile(unit),
                    unit = unit,
                    subgroup = subgroup,
                })
            end
        end
    elseif IsInGroup and IsInGroup() then
        local playerName = unitFullName("player") or "Player"
        table.insert(roster, {
            name = normalizePlayerName(playerName),
            shortName = shortName(playerName),
            classFile = unitClassFile("player"),
            unit = "player",
        })
        local count = GetNumSubgroupMembers and GetNumSubgroupMembers() or 0
        for index = 1, count do
            local unit = "party" .. index
            local name = unitFullName(unit)
            if name then
                table.insert(roster, {
                    name = normalizePlayerName(name),
                    shortName = shortName(name),
                    classFile = unitClassFile(unit),
                    unit = unit,
                })
            end
        end
    end
    table.sort(roster, function(left, right)
        return tostring(left.name) < tostring(right.name)
    end)
    return roster
end

local function parseEnglishLootMessage(message)
    message = tostring(message or "")
    local itemLink = findItemLink(message)
    if not itemLink then
        return nil
    end

    local escapedItemLink = itemLink:gsub("([%(%)%.%%%+%-%*%?%[%]%^%$])", "%%%1")
    local normalized = message:gsub(escapedItemLink, "ITEM", 1)
    local player
    local source = "chat_loot"
    local awardReason
    if normalized:find("ITEM was awarded to", 1, true) then
        player = normalized:match("ITEM was awarded to%s+(.+)$")
        awardReason = player and player:match("%s+for%s+(.-)%.%s*Congrats!$") or nil
        awardReason = awardReason or (player and player:match("%s+for%s+(.+)$") or nil)
        source = "gargul_chat"
    elseif normalized:find("^You receive", 1, false) or normalized:find("^You won", 1, false) then
        player = UnitName and UnitName("player") or "You"
    else
        player = normalized:match("^(.+) receives .-: ITEM")
        player = player or normalized:match("^(.+) won: ITEM")
    end

    if not player or player == "" then
        return nil
    end

    player = Utils.Trim(player)
    if source == "gargul_chat" then
        player = player:gsub("%s+for%s+.-%.%s*Congrats!$", "")
        player = player:gsub("%s+for%s+.-$", "")
        player = player:gsub("%.%s*Congrats!$", "")
        player = player:gsub("%.$", "")
    else
        player = player:gsub(" bonus loot$", "")
        player = player:gsub(" loot$", "")
    end
    player = Utils.Trim(player)
    local qualityRank, qualityLabel = itemQualityRankFromLink(itemLink)
    local sentForDisenchant = textLooksLikeDisenchant(awardReason)
    return {
        playerName = player,
        itemLink = itemLink,
        itemId = itemIdFromLink(itemLink),
        itemQuality = qualityLabel,
        itemQualityRank = qualityRank,
        source = source,
        rawMessage = message,
        sentForDisenchant = sentForDisenchant,
        disenchantPlayerName = sentForDisenchant and player or nil,
        disenchantReason = awardReason,
    }
end

function Addon:GetRaidMemoryTagLabels()
    return tagLabels
end

function Addon:NormalizeRaidMemoryPlayerName(name)
    return normalizePlayerName(name)
end

function Addon:GetRaidMemoryPlayerShortName(name)
    return shortName(name)
end

function Addon:GetRaidMemoryPlayer(playerName)
    local key = normalizePlayerName(playerName)
    if not key then
        return nil
    end
    local memory = ensureMemory(self)
    return memory.players[key], key
end

function Addon:EnsureRaidMemoryPlayer(playerName, details)
    local key = normalizePlayerName(playerName)
    if not key then
        return nil, nil
    end

    local memory = ensureMemory(self)
    local timestamp = now()
    local player = memory.players[key] or {
        name = key,
        displayName = shortName(key),
        firstSeenAt = timestamp,
        joins = 0,
        lootCount = 0,
    }
    memory.players[key] = player
    player.name = key
    player.displayName = details and (details.displayName or details.shortName) or player.displayName or shortName(key)
    player.classFile = normalizeClassFile(details and details.classFile) or player.classFile
    player.lastSeenAt = timestamp
    return player, key
end

function Addon:GetCurrentRaidMemorySession()
    local memory = ensureMemory(self)
    local sessionId = self.charDB and self.charDB.currentRaidMemorySessionId
    local session = sessionId and memory.sessions[sessionId] or nil
    if not session then
        return nil
    end
    if not normalizeSessionRaid(self, session) then
        if self.charDB then
            self.charDB.currentRaidMemorySessionId = nil
        end
        return nil
    end
    local currentRaidId = self.GetCurrentRaidId and self:GetCurrentRaidId() or nil
    if not currentRaidId or currentRaidId ~= session.raidId then
        markRaidMemorySessionEnded(session)
        invalidateRaidMemoryCache(self, "session auto-ended")
        if self.charDB then
            self.charDB.currentRaidMemorySessionId = nil
        end
        return nil
    end
    if sessionPlayerCount(session) < MIN_RECORDED_RAID_PLAYERS and currentRaidGroupSize() < MIN_RECORDED_RAID_PLAYERS then
        if self.charDB then
            self.charDB.currentRaidMemorySessionId = nil
        end
        return nil
    end
    return session
end

function Addon:GetLastRaidMemorySession()
    local sessionId = self.charDB and self.charDB.currentRaidMemorySessionId
    local index = ensureRaidMemoryIndex(self)
    if sessionId and index.sessionsById[sessionId] then
        return index.sessionsById[sessionId]
    end
    return index.sessions[1]
end

function Addon:EnsureRaidMemorySession(options)
    if not self.charDB then
        return nil
    end
    options = options or {}
    local canCreate, raidId = canCreateRaidMemorySession(self, options.raidId)
    if not canCreate then
        return nil
    end

    local memory = ensureMemory(self)
    local session = self:GetCurrentRaidMemorySession()
    if session and not session.endedAt and session.raidId == raidId then
        normalizeSessionRaid(self, session)
        return session
    elseif session and not session.endedAt then
        markRaidMemorySessionEnded(session)
    end

    local timestamp = now()
    local instanceName, instanceType, difficultyName, instanceId, resolvedRaidId = getRaidSessionLabel(self, raidId)
    raidId = resolvedRaidId or raidId
    if not instanceName or not raidId then
        return nil
    end
    local sessionId = tostring(timestamp) .. ":" .. Utils.NormalizeKey(instanceName) .. ":" .. tostring(math.floor((GetTime and GetTime() or 0) * 1000))
    session = {
        id = sessionId,
        startedAt = timestamp,
        lastSeenAt = timestamp,
        instanceName = instanceName,
        instanceType = instanceType,
        difficultyName = difficultyName,
        instanceId = instanceId,
        raidId = raidId,
        players = {},
        playerOrder = {},
        loot = {},
        lootOrder = {},
        attempts = {},
        attemptOrder = {},
        kills = {},
        killOrder = {},
        rolls = {},
        rollOrder = {},
        pullReports = {},
        pullReportOrder = {},
    }
    memory.sessions[sessionId] = session
    table.insert(memory.sessionOrder, sessionId)
    capListByKeys(memory.sessions, memory.sessionOrder, 60)
    self.charDB.currentRaidMemorySessionId = sessionId
    invalidateRaidMemoryCache(self, "session created")
    return session
end

function Addon:GetRaidMemoryGearSlots()
    return gearSlots
end

function Addon:FindRaidMemoryUnitForPlayer(playerName)
    local key = normalizePlayerName(playerName)
    if not key then
        return nil
    end
    for _, entry in ipairs(currentGroupRoster()) do
        if entry.name == key then
            return entry.unit, entry
        end
    end
    return nil
end

function Addon:CaptureRaidMemoryUnitGear(unit, source)
    if not unit or not UnitExists or not UnitExists(unit) or not GetInventoryItemLink then
        return false
    end

    local fullName = unitFullName(unit)
    local player, key = self:EnsureRaidMemoryPlayer(fullName, {
        classFile = unitClassFile(unit),
    })
    if not player or not key then
        return false
    end

    local session = self:GetCurrentRaidMemorySession()
    if not session and canCreateRaidMemorySession(self) then
        session = self:EnsureRaidMemorySession()
    end
    if not session then
        return false
    end

    local items = {}
    for _, slot in ipairs(gearSlots) do
        local itemLink = GetInventoryItemLink(unit, slot.id)
        if itemLink then
            local itemId, enchantId, gemIds = parseItemEnhancements(itemLink)
            table.insert(items, {
                slotId = slot.id,
                slotName = slot.name,
                itemLink = itemLink,
                itemName = itemNameFromLink(itemLink),
                itemId = itemId,
                enchantId = enchantId,
                gemIds = gemIds,
            })
        end
    end

    if #items == 0 then
        return false
    end

    local timestamp = now()
    local snapshot = {
        capturedAt = timestamp,
        source = source or "inspect",
        sessionId = session.id,
        instanceName = session.instanceName,
        raidId = session.raidId,
        itemCount = #items,
        items = items,
    }
    player.latestGear = snapshot
    player.gearHistory = player.gearHistory or {}
    table.insert(player.gearHistory, 1, snapshot)
    while #player.gearHistory > 5 do
        table.remove(player.gearHistory)
    end
    player.lastGearCapturedAt = timestamp
    player.lastSeenAt = timestamp
    invalidateRaidMemoryCache(self, "gear snapshot")
    return true, snapshot
end

local function queueHas(queue, key)
    for _, entry in ipairs(queue or {}) do
        if entry.key == key then
            return true
        end
    end
    return false
end

function Addon:QueueRaidMemoryGearScan(rosterOrPlayerName, force)
    self.raidMemoryInspectQueue = self.raidMemoryInspectQueue or {}
    local queue = self.raidMemoryInspectQueue
    local entries = {}

    if type(rosterOrPlayerName) == "string" then
        local unit, rosterEntry = self:FindRaidMemoryUnitForPlayer(rosterOrPlayerName)
        if unit and rosterEntry then
            table.insert(entries, rosterEntry)
        end
    elseif type(rosterOrPlayerName) == "table" then
        entries = rosterOrPlayerName
    else
        entries = currentGroupRoster()
    end

    local added = 0
    local timestamp = now()
    for _, entry in ipairs(entries) do
        if added >= 6 then
            break
        end
        local unit = entry.unit
        local key = normalizePlayerName(entry.name)
        if unit and key then
            local player = self:GetRaidMemoryPlayer(key)
            local fresh = player and player.latestGear and player.latestGear.capturedAt and timestamp - player.latestGear.capturedAt < 1800
            if UnitIsUnit and UnitIsUnit(unit, "player") then
                if (force or not fresh) and self:CaptureRaidMemoryUnitGear(unit, "player") then
                    added = added + 1
                end
            else
                local guid = UnitGUID and UnitGUID(unit) or nil
                if guid and (force or not fresh) and not queueHas(queue, key) then
                    table.insert(queue, {
                        key = key,
                        unit = unit,
                        guid = guid,
                    })
                    added = added + 1
                end
            end
        end
    end

    if added > 0 then
        self:ProcessRaidMemoryInspectQueue()
    end
    return added
end

function Addon:ProcessRaidMemoryInspectQueue()
    local queue = self.raidMemoryInspectQueue
    if not queue or #queue == 0 or self.raidMemoryInspectPending then
        return false
    end
    if InCombatLockdown and InCombatLockdown() then
        return false
    end
    if not NotifyInspect or not CanInspect then
        return false
    end

    local entry = table.remove(queue, 1)
    if not entry or not entry.unit or not UnitExists or not UnitExists(entry.unit) or (UnitGUID and UnitGUID(entry.unit) ~= entry.guid) then
        return self:ProcessRaidMemoryInspectQueue()
    end

    local ok, canInspect = pcall(CanInspect, entry.unit)
    if not ok or not canInspect then
        return self:ProcessRaidMemoryInspectQueue()
    end

    self.raidMemoryInspectPending = entry
    local notified = pcall(NotifyInspect, entry.unit)
    if not notified then
        self.raidMemoryInspectPending = nil
        return self:ProcessRaidMemoryInspectQueue()
    end

    if C_Timer and C_Timer.After then
        C_Timer.After(4, function()
            if Addon.raidMemoryInspectPending == entry then
                Addon.raidMemoryInspectPending = nil
                Addon:ProcessRaidMemoryInspectQueue()
            end
        end)
    end
    return true
end

function Addon:HandleRaidMemoryInspectReady(guid)
    local entry = self.raidMemoryInspectPending
    if not entry or (guid and entry.guid ~= guid) then
        return false
    end
    self:CaptureRaidMemoryUnitGear(entry.unit, "inspect")
    if ClearInspectPlayer then
        ClearInspectPlayer()
    end
    self.raidMemoryInspectPending = nil
    if C_Timer and C_Timer.After then
        C_Timer.After(1, function()
            Addon:ProcessRaidMemoryInspectQueue()
        end)
    else
        self:ProcessRaidMemoryInspectQueue()
    end
    return true
end

function Addon:RequestRaidMemoryPlayerGearScan(playerName)
    local unit = self:FindRaidMemoryUnitForPlayer(playerName)
    if not unit then
        return false, "Player is not in your current group or raid."
    end
    if UnitIsUnit and UnitIsUnit(unit, "player") then
        local captured = self:CaptureRaidMemoryUnitGear(unit, "player")
        return captured, captured and "Captured your current gear." or "Could not read current gear."
    end
    local added = self:QueueRaidMemoryGearScan(playerName, true)
    return added > 0, added > 0 and "Queued inspect gear snapshot." or "Could not queue inspect. The player may be out of range or not inspectable."
end

local function resolveEncounter(addon, encounterOrId, encounterName)
    if type(encounterOrId) == "table" then
        return encounterOrId
    end
    if encounterOrId and addon.GetEncounter then
        local encounter = addon:GetEncounter(encounterOrId)
        if encounter then
            return encounter
        end
    end
    if encounterName and addon.FindEncounterByAlias then
        return addon:FindEncounterByAlias(encounterName)
    end
    return nil
end

function Addon:RecordRaidMemoryMobKill(destGUID, destName)
    local npcId = Utils.GetNpcIdFromGUID and Utils.GetNpcIdFromGUID(destGUID) or nil
    if not npcId then
        return false
    end

    local activeEncounter = self.GetActiveEncounter and self:GetActiveEncounter() or nil
    local raidId = (self.GetCurrentRaidId and self:GetCurrentRaidId() or nil) or (activeEncounter and activeEncounter.raidId)
    if not raidId then
        return false
    end

    local session = self:EnsureRaidMemorySession({ raidId = raidId })
    if not session then
        return false
    end

    local timestamp = now()
    if not session.firstMobKillAt then
        session.firstMobKillAt = timestamp
        session.firstMobKillName = destName
        session.firstMobKillNpcId = npcId
    end
    session.lastMobKillAt = timestamp
    session.mobKills = (session.mobKills or 0) + 1
    invalidateRaidMemoryCache(self, "mob kill")
    return true
end

function Addon:RecordRaidMemoryPull(pull)
    if not pull or not pull.encounterId then
        return false
    end

    local encounter = self:GetEncounter(pull.encounterId)
    if not encounter then
        return false
    end

    local session = self:EnsureRaidMemorySession({ raidId = encounter.raidId })
    if not session then
        return false
    end

    ensureSessionTracking(session)
    local attempt = session.attempts[encounter.id]
    if not attempt then
        attempt = {
            encounterId = encounter.id,
            encounterName = encounter.name,
            raidId = encounter.raidId,
            raidName = encounter.raidName,
            attempts = 0,
            kills = 0,
            wipes = 0,
            totalDuration = 0,
            killDuration = 0,
            pullIds = {},
            wipePullIds = {},
            killPullIds = {},
        }
        session.attempts[encounter.id] = attempt
        table.insert(session.attemptOrder, encounter.id)
    end

    local duration = tonumber(pull.duration) or 0
    attempt.attempts = (attempt.attempts or 0) + 1
    attempt.totalDuration = (attempt.totalDuration or 0) + duration
    attempt.lastDuration = duration
    attempt.lastAttemptAt = now()
    attempt.lastSuccess = pull.success == true
    if pull.success == true then
        attempt.kills = (attempt.kills or 0) + 1
        attempt.killDuration = (attempt.killDuration or 0) + duration
        attempt.lastKilledAt = attempt.lastAttemptAt
        if not attempt.bestKillDuration or duration < attempt.bestKillDuration then
            attempt.bestKillDuration = duration
        end
    else
        attempt.wipes = (attempt.wipes or 0) + 1
    end

    pull.sessionId = session.id
    pull.raidId = encounter.raidId
    pull.raidName = encounter.raidName
    pull.encounterName = encounter.name

    local report = compactPullReport(pull, session, encounter)
    if report and report.pullId then
        session.pullReports[report.pullId] = report
        removeListValue(session.pullReportOrder, report.pullId)
        table.insert(session.pullReportOrder, report.pullId)
        capListByKeys(session.pullReports, session.pullReportOrder, 120)

        attempt.pullIds = attempt.pullIds or {}
        removeListValue(attempt.pullIds, report.pullId)
        table.insert(attempt.pullIds, report.pullId)
        while #attempt.pullIds > 40 do
            table.remove(attempt.pullIds, 1)
        end

        if pull.success ~= true then
            attempt.wipePullIds = attempt.wipePullIds or {}
            removeListValue(attempt.wipePullIds, report.pullId)
            table.insert(attempt.wipePullIds, report.pullId)
            while #attempt.wipePullIds > 30 do
                table.remove(attempt.wipePullIds, 1)
            end
        else
            attempt.killPullIds = attempt.killPullIds or {}
            removeListValue(attempt.killPullIds, report.pullId)
            table.insert(attempt.killPullIds, report.pullId)
            while #attempt.killPullIds > 30 do
                table.remove(attempt.killPullIds, 1)
            end
        end
    end
    invalidateRaidMemoryCache(self, "pull recorded")
    return true
end

function Addon:RecordRaidMemoryBossKill(encounterOrId, encounterName, timestamp)
    local encounter = resolveEncounter(self, encounterOrId, encounterName)
    if not encounter then
        return false
    end

    local memory = ensureMemory(self)
    timestamp = tonumber(timestamp) or now()
    local bucket = memory.bossKills[encounter.id]
    if bucket and bucket.lastKilledAt and timestamp - bucket.lastKilledAt <= 90 then
        return false
    end

    if not bucket then
        bucket = {
            encounterId = encounter.id,
            encounterName = encounter.name,
            raidId = encounter.raidId,
            raidName = encounter.raidName,
            count = 0,
        }
        memory.bossKills[encounter.id] = bucket
        table.insert(memory.bossKillOrder, encounter.id)
    end

    bucket.encounterName = encounter.name or bucket.encounterName
    bucket.raidId = encounter.raidId or bucket.raidId
    bucket.raidName = encounter.raidName or bucket.raidName
    bucket.count = (bucket.count or 0) + 1
    bucket.firstKilledAt = bucket.firstKilledAt or timestamp
    bucket.lastKilledAt = timestamp

    local session = self:EnsureRaidMemorySession({ raidId = encounter.raidId })
    if session then
        ensureSessionTracking(session)
        if not session.kills[encounter.id] then
            table.insert(session.killOrder, encounter.id)
        end
        session.kills[encounter.id] = (session.kills[encounter.id] or 0) + 1
        session.lastBossKillAt = timestamp
        session.lastSeenAt = timestamp
    end
    invalidateRaidMemoryCache(self, "boss kill")
    return true
end

function Addon:GetRaidMemoryBossKillCount(encounterId)
    if not encounterId then
        return 0
    end
    local memory = ensureMemory(self)
    local bucket = memory.bossKills[encounterId]
    return bucket and tonumber(bucket.count) or 0
end

function Addon:GetRaidMemoryLootRngStats(itemId, source)
    itemId = tonumber(itemId)
    if not itemId or not source or not source.encounterId then
        return nil
    end

    local memory = ensureMemory(self)
    local bucket = memory.bossKills[source.encounterId]
    local killCount = bucket and tonumber(bucket.count) or 0
    local index = ensureRaidMemoryIndex(self)
    local encounterDrops = index.dropCountsByEncounter[source.encounterId] or {}
    local dropCount = encounterDrops[itemId] or 0

    local actualRate
    if killCount > 0 then
        actualRate = dropCount / killCount * 100
    end
    local expectedRate = tonumber(source.dropRate)
    local delta
    if actualRate and expectedRate then
        delta = actualRate - expectedRate
    end
    return {
        itemId = itemId,
        encounterId = source.encounterId,
        dropCount = dropCount,
        killCount = killCount,
        actualRate = actualRate,
        expectedRate = expectedRate,
        delta = delta,
    }
end

function Addon:EndRaidMemorySession()
    local session = self:GetCurrentRaidMemorySession()
    if not session then
        return false
    end
    markRaidMemorySessionEnded(session)
    if self.charDB then
        self.charDB.currentRaidMemorySessionId = nil
    end
    invalidateRaidMemoryCache(self, "session ended")
    return true
end

function Addon:RecordRaidMemoryRoster(reason)
    if currentRaidGroupSize() < MIN_RECORDED_RAID_PLAYERS then
        return {}
    end

    local roster = currentGroupRoster()
    if #roster < MIN_RECORDED_RAID_PLAYERS then
        return {}
    end

    local memory = ensureMemory(self)
    local session = self:EnsureRaidMemorySession()
    if not session then
        return {}
    end
    local taggedSeen = {}
    local timestamp = now()

    session.lastSeenAt = timestamp
    for _, entry in ipairs(roster) do
        local player, key = self:EnsureRaidMemoryPlayer(entry.name, entry)
        if player and key then
            if not session.players[key] then
                session.players[key] = {
                    name = key,
                    displayName = player.displayName or shortName(key),
                    classFile = entry.classFile or player.classFile,
                    joinedAt = timestamp,
                }
                table.insert(session.playerOrder, key)
                player.joins = (player.joins or 0) + 1
            else
                session.players[key].classFile = entry.classFile or session.players[key].classFile
            end
            player.lastRaid = session.instanceName
            player.lastRaidId = session.raidId
            player.lastSessionId = session.id
            if player.tag and warningTags[player.tag] then
                table.insert(taggedSeen, player)
            end
        end
    end

    if self:GetSetting("raidMemoryWarnings") ~= false then
        for _, player in ipairs(taggedSeen) do
            self:WarnForRaidMemoryPlayer(player, reason)
        end
    end

    if self.QueueRaidMemoryGearScan then
        self:QueueRaidMemoryGearScan(roster, false)
    end

    invalidateRaidMemoryCache(self, "roster recorded")
    return roster
end

local function parseRollMessage(message)
    local playerName, roll, minRoll, maxRoll = tostring(message or ""):match("^(.+) rolls (%d+) %((%d+)%-(%d+)%)$")
    if not playerName then
        return nil
    end
    return stripLinkDecor(playerName), tonumber(roll), tonumber(minRoll), tonumber(maxRoll)
end

function Addon:RecordRaidMemoryRoll(message)
    local playerName, roll, minRoll, maxRoll = parseRollMessage(message)
    if not playerName or not roll then
        return false
    end

    local player, key = self:EnsureRaidMemoryPlayer(playerName)
    if not player or not key then
        return false
    end

    local memory = ensureMemory(self)
    local session = self:GetCurrentRaidMemorySession() or self:GetLastRaidMemorySession()
    local timestamp = now()
    local rollKey = "roll:" .. tostring(key) .. ":" .. tostring(timestamp) .. ":" .. tostring(roll)
    local entry = {
        key = rollKey,
        playerKey = key,
        playerName = player.name,
        roll = roll,
        minRoll = minRoll,
        maxRoll = maxRoll,
        timestamp = timestamp,
        sessionId = session and session.id or nil,
        instanceName = session and session.instanceName or nil,
        raidId = session and session.raidId or nil,
    }

    memory.rollLog[rollKey] = entry
    table.insert(memory.rollOrder, rollKey)
    capListByKeys(memory.rollLog, memory.rollOrder, 500)

    if session then
        ensureSessionTracking(session)
        session.rolls[rollKey] = true
        table.insert(session.rollOrder, rollKey)
    end

    player.rollCount = (player.rollCount or 0) + 1
    player.rollTotal = (player.rollTotal or 0) + roll
    player.rollAverage = player.rollTotal / player.rollCount
    if minRoll == 1 and maxRoll == 100 then
        player.roll100Count = (player.roll100Count or 0) + 1
        player.roll100Total = (player.roll100Total or 0) + roll
        player.roll100Average = player.roll100Total / player.roll100Count
    end
    player.highestRoll = math.max(player.highestRoll or roll, roll)
    player.lowestRoll = math.min(player.lowestRoll or roll, roll)
    player.recentRolls = player.recentRolls or {}
    table.insert(player.recentRolls, 1, entry)
    while #player.recentRolls > 30 do
        table.remove(player.recentRolls)
    end
    invalidateRaidMemoryCache(self, "roll recorded")
    return true, entry
end

function Addon:WarnForRaidMemoryPlayer(player, reason)
    if not player or not player.tag or not warningTags[player.tag] then
        return false
    end
    local timestamp = now()
    if player.lastWarnedAt and timestamp - player.lastWarnedAt < 300 then
        return false
    end
    player.lastWarnedAt = timestamp
    local label = tagLabel(player.tag)
    local note = player.note and player.note ~= "" and (" Note: " .. player.note) or ""
    local text = "Raid Memory: " .. tostring(player.name) .. " is marked " .. label .. "." .. note
    self:Print(text)
    if self.SubmitAlert then
        self:SubmitAlert({
            id = "raid_memory:" .. tostring(player.name),
            priority = "role_warning",
            mainText = label .. ": " .. shortName(player.name),
            detailText = player.note or "Tagged player joined the raid.",
            classHint = "Private local note. Not broadcast.",
            reason = "tagged player in roster" .. (reason and (": " .. tostring(reason)) or ""),
            duration = 6,
            cooldown = 300,
            silent = true,
        })
    end
    return true
end

function Addon:SetRaidMemoryTag(playerName, tag, note)
    local key = normalizePlayerName(playerName)
    if not key then
        return false, "Usage: /coach tag <player> <toxic|avoid|good|reliable|note|clear> <note>"
    end
    tag = Utils.NormalizeKey(tag or "")
    if tag == "clear" or tag == "none" or tag == "remove" then
        tag = nil
    elseif not tagLabels[tag] then
        return false, "Unknown tag. Use toxic, avoid, good, reliable, note, or clear."
    end

    local player = self:EnsureRaidMemoryPlayer(key)
    player.tag = tag
    if note ~= nil and note ~= "" then
        player.note = Utils.Trim(note)
    elseif tag == nil then
        player.note = nil
    end
    player.tagUpdatedAt = now()
    invalidateRaidMemoryCache(self, "tag changed")
    return true, tag and (shortName(key) .. " marked " .. tagLabel(tag) .. ".") or (shortName(key) .. " tag cleared.")
end

function Addon:ParseRaidMemoryLootMessage(message)
    return parseEnglishLootMessage(message)
end

function Addon:IsTrackedEpicLootAward(details)
    local itemId = details and tonumber(details.itemId or details.itemID or itemIdFromLink(details.itemLink)) or nil
    local rank, label, source = resolveLootAwardQuality(self, details, itemId)
    return rank and rank >= 4, rank, label, source
end

function Addon:RecordLootAward(details)
    if not details or not details.itemLink or not details.playerName then
        return false
    end

    local itemId = tonumber(details.itemId or details.itemID or itemIdFromLink(details.itemLink))
    local qualityRank, qualityLabel, qualitySource = resolveLootAwardQuality(self, details, itemId)
    if not qualityRank or qualityRank < 4 then
        return false
    end
    details.itemQualityRank = qualityRank
    details.itemQuality = qualityLabel
    details.qualitySource = qualitySource

    local lootMethod, masterLooter = currentLootMethodInfo()
    local raidLeaderName = currentRaidLeaderName()
    details.lootMethod = details.lootMethod or lootMethod
    details.masterLooter = normalizePlayerName(details.masterLooter) or masterLooter
    details.raidLeaderName = normalizePlayerName(details.raidLeaderName) or raidLeaderName
    details.awardedBy = normalizePlayerName(details.awardedBy) or details.masterLooter or details.raidLeaderName
    details.sentForDisenchant = details.sentForDisenchant == true
    if details.sentForDisenchant then
        details.disenchantPlayerName = normalizePlayerName(details.disenchantPlayerName or details.playerName)
        details.disenchantReason = details.disenchantReason or "Gargul marked this award for disenchant."
    end

    local player, playerKey = self:EnsureRaidMemoryPlayer(details.playerName, {
        classFile = details.classFile,
    })
    if not player or not playerKey then
        return false
    end

    local memory = ensureMemory(self)
    local timestamp = normalizeTimestamp(details.timestamp) or now()
    local session = chooseLootSession(self, timestamp)
    local source = details.source or "loot"
    local lootKey = details.key or (source .. ":" .. tostring(playerKey) .. ":" .. tostring(itemId or itemNameFromLink(details.itemLink)) .. ":" .. tostring(timestamp))

    local existingByKey = memory.lootLog[lootKey]
    if existingByKey then
        if isGargulSource(source) then
            local changed = updateLootEntry(memory, existingByKey, player, playerKey, session, details, itemId, timestamp, source)
            return changed, existingByKey
        end
        return false, existingByKey
    end

    if isGargulSource(source) then
        local existingByChecksum = findLootEntryByGargulChecksum(memory, details.gargulChecksum)
        if existingByChecksum then
            local changed = updateLootEntry(memory, existingByChecksum, player, playerKey, session, details, itemId, timestamp, source)
            return changed, existingByChecksum
        end

        local temporaryEntry = findTemporaryLootEntryForGargul(memory, itemId, timestamp, session)
        if temporaryEntry then
            details.temporaryLootPlayerName = temporaryEntry.temporaryLootPlayerName or temporaryEntry.playerName
            details.temporaryLootPlayerKey = temporaryEntry.temporaryLootPlayerKey or temporaryEntry.playerKey
            details.finalizedByGargul = true
            local changed = updateLootEntry(memory, temporaryEntry, player, playerKey, session, details, itemId, timestamp, source)
            return changed, temporaryEntry
        end
    end

    for _, key in ipairs(memory.lootOrder or {}) do
        local existing = memory.lootLog[key]
        if existing and existing.playerKey == playerKey and tonumber(existing.itemId) == tonumber(itemId) and math.abs((existing.timestamp or 0) - timestamp) <= 8 then
            if isGargulSource(source) then
                local changed = updateLootEntry(memory, existing, player, playerKey, session, details, itemId, timestamp, source)
                return changed, existing
            end
            return false, existing
        end
    end

    local entry = {
        key = lootKey,
        sessionId = session and session.id or nil,
        playerKey = playerKey,
        playerName = player.name,
        itemLink = details.itemLink,
        itemName = itemNameFromLink(details.itemLink),
        itemId = itemId,
        timestamp = timestamp,
        source = source,
        cost = details.cost,
        received = details.received,
        awardRoll = details.awardRoll,
        rollSource = details.rollSource,
        gargulChecksum = details.gargulChecksum,
        gargulAwardedTo = details.gargulAwardedTo,
        gargulAwardedBy = details.gargulAwardedBy,
        gargulSessionId = details.gargulSessionId,
        gargulAwardSource = details.gargulAwardSource,
        gargulWinnerField = details.gargulWinnerField,
        rawMessage = details.rawMessage,
        itemQuality = qualityLabel,
        itemQualityRank = qualityRank,
        qualitySource = qualitySource,
        awardedBy = details.awardedBy,
        masterLooter = details.masterLooter,
        raidLeaderName = details.raidLeaderName,
        lootMethod = details.lootMethod,
        temporaryLootPlayerName = details.temporaryLootPlayerName,
        temporaryLootPlayerKey = details.temporaryLootPlayerKey,
        finalizedByGargul = details.finalizedByGargul,
        sentForDisenchant = details.sentForDisenchant,
        disenchantPlayerName = details.disenchantPlayerName,
        disenchantReason = details.disenchantReason,
    }
    if self.ApplyLootIntelToEntry then
        self:ApplyLootIntelToEntry(entry, details, itemId)
    end

    memory.lootLog[lootKey] = entry
    table.insert(memory.lootOrder, lootKey)
    capListByKeys(memory.lootLog, memory.lootOrder, 500)

    if session then
        attachLootToSession(session, lootKey)
    end

    refreshPlayerLootSummary(memory, playerKey)
    if self.MaybeAutoOpenLootDecision then
        self:MaybeAutoOpenLootDecision(entry)
    end
    if self.RecordLootDecisionReceipt then
        self:RecordLootDecisionReceipt(entry, "Award recorded from " .. tostring(source) .. "; confirm the final decision reason if this item was contested.", "Awarded")
    end
    invalidateRaidMemoryCache(self, "loot recorded")
    return true, entry
end

function Addon:RecordLootFromChat(message)
    local parsed = self:ParseRaidMemoryLootMessage(message)
    if not parsed then
        return false
    end
    return self:RecordLootAward(parsed)
end

local function detachLootKeyFromSessions(memory, lootKey)
    for _, session in pairs(memory.sessions or {}) do
        if session.loot and session.loot[lootKey] then
            session.loot[lootKey] = nil
        end
        if session.lootOrder then
            removeListValue(session.lootOrder, lootKey)
        end
    end
end

local function rebuildLootCounters(memory)
    for _, player in pairs(memory.players or {}) do
        player.lootCount = 0
        player.lastLootAt = nil
        player.lastLoot = nil
    end
    for _, lootKey in ipairs(memory.lootOrder or {}) do
        local entry = memory.lootLog[lootKey]
        local player = entry and entry.playerKey and memory.players[entry.playerKey] or nil
        if player and isCountedEpicLootAward(Addon, entry) then
            player.lootCount = (player.lootCount or 0) + 1
            if not player.lastLootAt or (entry.timestamp or 0) >= player.lastLootAt then
                player.lastLootAt = entry.timestamp
                player.lastLoot = entry.itemLink or entry.itemName
            end
        end
    end
end

local function cleanupNonEpicItemRows(addon, store, order, itemGetter)
    local removed = 0
    if type(store) ~= "table" or type(order) ~= "table" then
        return removed
    end
    for index = #order, 1, -1 do
        local key = order[index]
        local row = store[key]
        local item = itemGetter and itemGetter(row) or row
        if not row or not isTrackedEpicLoot(addon, item) then
            store[key] = nil
            table.remove(order, index)
            removed = removed + 1
        end
    end
    return removed
end

function Addon:NormalizeRaidMemoryLootHistory()
    local memory = ensureMemory(self)
    local removed = 0

    for index = #(memory.lootOrder or {}), 1, -1 do
        local lootKey = memory.lootOrder[index]
        local entry = memory.lootLog[lootKey]
        if not entry or not isTrackedEpicLoot(self, entry) then
            memory.lootLog[lootKey] = nil
            table.remove(memory.lootOrder, index)
            detachLootKeyFromSessions(memory, lootKey)
            removed = removed + 1
        else
            local qualityRank, qualityLabel, qualitySource = resolveLootAwardQuality(self, entry, entry.itemId)
            entry.itemQualityRank = qualityRank
            entry.itemQuality = qualityLabel
            entry.qualitySource = entry.qualitySource or qualitySource
        end
    end

    for lootKey in pairs(memory.lootLog or {}) do
        local seen = false
        for _, orderedKey in ipairs(memory.lootOrder or {}) do
            if orderedKey == lootKey then
                seen = true
                break
            end
        end
        if not seen then
            memory.lootLog[lootKey] = nil
            detachLootKeyFromSessions(memory, lootKey)
            removed = removed + 1
        end
    end

    for _, session in pairs(memory.sessions or {}) do
        session.loot = session.loot or {}
        session.lootOrder = session.lootOrder or {}
        for index = #session.lootOrder, 1, -1 do
            local lootKey = session.lootOrder[index]
            local entry = memory.lootLog[lootKey]
            if not entry or not isTrackedEpicLoot(self, entry) then
                session.loot[lootKey] = nil
                table.remove(session.lootOrder, index)
            end
        end
    end

    local correlations = memory.gargulCorrelation
    if correlations then
        cleanupNonEpicItemRows(self, correlations.rows, correlations.order, function(row)
            if row and row.lootKey then
                return memory.lootLog[row.lootKey]
            end
            return row
        end)
    end

    local decisionQueue = memory.lootDecisionOpens
    if decisionQueue then
        cleanupNonEpicItemRows(self, decisionQueue.rows, decisionQueue.order)
    end

    local receipts = memory.lootDecisionReceipts
    if receipts then
        cleanupNonEpicItemRows(self, receipts.receipts, receipts.order, function(row)
            if row and row.lootKey then
                return memory.lootLog[row.lootKey]
            end
            return row
        end)
    end

    rebuildLootCounters(memory)
    memory.lootTrackingMode = "epic_awards_only"
    memory.epicLootCleanupRemoved = (memory.epicLootCleanupRemoved or 0) + removed
    memory.epicLootCleanupAt = now()
    if removed > 0 then
        invalidateRaidMemoryCache(self, "loot normalized")
    end
    return removed
end

local function rollFromAwardValue(value, playerName)
    if type(value) == "number" then
        return value
    elseif type(value) == "string" then
        return tonumber(value:match("(%d+)"))
    elseif type(value) == "table" then
        local direct = tonumber(value.roll or value.value or value.result or value[1])
        local directPlayer = value.playerName or value.name or value.player or value.character
        if direct and (not directPlayer or shortName(directPlayer) == shortName(playerName)) then
            return direct
        end
        for key, row in pairs(value) do
            if type(row) == "table" then
                local name = row.playerName or row.name or row.player or row.character
                if not name or shortName(name) == shortName(playerName) then
                    local roll = tonumber(row.roll or row.value or row.result or row[1])
                    if roll then
                        return roll
                    end
                end
            elseif shortName(key) == shortName(playerName) then
                local roll = tonumber(row)
                if roll then
                    return roll
                end
            end
        end
    end
    return nil
end

local function findAwardRoll(award, playerName)
    if type(award) ~= "table" then
        return nil, nil
    end
    for _, key in ipairs({ "roll", "winnerRoll", "winningRoll", "awardRoll", "rollValue", "rolls", "Rolls" }) do
        local roll = rollFromAwardValue(award[key], playerName)
        if roll then
            return roll, "gargul:" .. key
        end
    end
    return nil, nil
end

local function findNearbySystemRoll(memory, playerName, timestamp)
    local target = shortName(playerName)
    local best
    for index = #(memory.rollOrder or {}), 1, -1 do
        local roll = memory.rollLog[memory.rollOrder[index]]
        if roll and shortName(roll.playerName) == target then
            local delta = math.abs((roll.timestamp or 0) - (timestamp or 0))
            if delta <= 90 and (not best or delta < best.delta) then
                best = {
                    roll = roll.roll,
                    source = "system:/roll",
                    delta = delta,
                }
            end
        end
    end
    return best and best.roll, best and best.source, best and best.delta
end

local ROLL_ITEM_CONTEXT_SECONDS = 120

local function rollMatchesLootContext(roll, entry)
    if not roll or not entry then
        return false
    end
    if roll.sessionId and entry.sessionId and roll.sessionId ~= entry.sessionId then
        return false
    end
    if roll.raidId and entry.raidId and roll.raidId ~= entry.raidId then
        return false
    end
    return true
end

local function lootAwardCanContextualizeRoll(addon, entry)
    return entry
        and isCountedEpicLootAward(addon, entry)
        and (isGargulSource(entry.source) or entry.gargulChecksum or entry.awardRoll)
end

local function applyLootContextToRoll(roll, entry, delta)
    if not roll or not entry then
        return false
    end
    delta = tonumber(delta) or ROLL_ITEM_CONTEXT_SECONDS
    local existingDelta = tonumber(roll.lootRollDelta)
    if roll.itemId and existingDelta and existingDelta <= delta then
        return false
    end

    roll.itemId = entry.itemId
    roll.itemName = entry.itemName
    roll.itemLink = entry.itemLink
    roll.lootKey = entry.key
    roll.bossName = entry.bossName
    roll.lootSessionId = entry.sessionId
    roll.winnerName = entry.playerName
    roll.awardRoll = entry.awardRoll or roll.awardRoll
    roll.rollWon = sameShortPlayer(roll.playerName, entry.playerName)
    roll.rollOutcome = roll.rollWon and "won" or "lost"
    roll.lootRollDelta = delta
    return true
end

local function attachLootContextToNearbyRolls(addon, memory, entry, timestamp)
    if not lootAwardCanContextualizeRoll(addon, entry) then
        return 0
    end

    timestamp = normalizeTimestamp(timestamp or entry.timestamp) or now()
    local attached = 0
    for index = #(memory.rollOrder or {}), 1, -1 do
        local roll = memory.rollLog[memory.rollOrder[index]]
        local rollTimestamp = normalizeTimestamp(roll and roll.timestamp)
        if roll and rollTimestamp and rollMatchesLootContext(roll, entry) then
            local delta = math.abs(rollTimestamp - timestamp)
            if delta <= ROLL_ITEM_CONTEXT_SECONDS and applyLootContextToRoll(roll, entry, delta) then
                attached = attached + 1
            end
        end
    end
    return attached
end

local function copyRollEntry(entry)
    local copy = {}
    for key, value in pairs(entry or {}) do
        copy[key] = value
    end
    return copy
end

local function decorateRollWithLootContext(addon, memory, entry)
    local roll = copyRollEntry(entry)
    if not roll.key or roll.itemId then
        return roll
    end

    local bestEntry
    local bestDelta
    local rollTimestamp = normalizeTimestamp(roll.timestamp)
    if not rollTimestamp then
        return roll
    end

    for _, lootKey in ipairs(memory.lootOrder or {}) do
        local loot = memory.lootLog[lootKey]
        local lootTimestamp = normalizeTimestamp(loot and loot.timestamp)
        if lootAwardCanContextualizeRoll(addon, loot) and lootTimestamp and rollMatchesLootContext(roll, loot) then
            local delta = math.abs(lootTimestamp - rollTimestamp)
            if delta <= ROLL_ITEM_CONTEXT_SECONDS and (not bestDelta or delta < bestDelta) then
                bestEntry = loot
                bestDelta = delta
            end
        end
    end

    if bestEntry then
        applyLootContextToRoll(roll, bestEntry, bestDelta)
    end
    return roll
end

local function tablePathValue(root, path)
    local value = root
    for _, key in ipairs(path or {}) do
        if type(value) ~= "table" then
            return nil
        end
        value = value[key]
    end
    return value
end

local function gargulCleanName(value)
    if value == nil then
        return nil
    end
    value = stripLinkDecor(value)
    return value ~= "" and value or nil
end

local function gargulNameFromValue(value)
    if type(value) == "string" or type(value) == "number" then
        return gargulCleanName(value)
    elseif type(value) == "table" then
        local name = value.fqn
            or value.fullName
            or value.playerName
            or value.name
            or value.character
            or value.char
            or value[1]
        if type(name) == "table" then
            name = gargulNameFromValue(name)
        else
            name = gargulCleanName(name)
        end
        local realm = gargulCleanName(value.realm or value.realmName or value.server)
        if name and realm and not name:find("-", 1, true) then
            return name .. "-" .. realm
        end
        return name
    end
    return nil
end

local function firstGargulName(award, paths)
    for _, path in ipairs(paths) do
        local name = gargulNameFromValue(tablePathValue(award, path))
        if name then
            return name, table.concat(path, ".")
        end
    end
    return nil, nil
end

local function findGargulAwardWinner(award)
    return firstGargulName(award, {
        { "awardedTo" },
        { "winner" },
        { "winnerName" },
        { "Winner" },
        { "recipient" },
        { "recipientName" },
        { "playerName" },
        { "player" },
        { "character" },
        { "buyer" },
        { "buyerName" },
    })
end

local function findGargulAwardedBy(award)
    return firstGargulName(award, {
        { "awardedBy" },
        { "awarder" },
        { "createdBy" },
        { "CreatedBy" },
        { "owner" },
        { "sender" },
        { "masterLooter" },
    })
end

local function findGargulItemLink(award)
    for _, path in ipairs({
        { "itemLink" },
        { "ItemLink" },
        { "link" },
        { "item", "link" },
        { "Item", "link" },
    }) do
        local value = tablePathValue(award, path)
        if type(value) == "string" and value ~= "" then
            return findItemLink(value) or value
        end
    end
    return nil
end

local function findGargulItemId(award, itemLink)
    local itemId = itemIdFromLink(itemLink)
    if itemId then
        return itemId
    end
    for _, path in ipairs({
        { "itemID" },
        { "itemId" },
        { "item", "id" },
        { "Item", "id" },
    }) do
        itemId = itemIdFromValue(tablePathValue(award, path))
        if itemId then
            return itemId
        end
    end
    return nil
end

local function findGargulChecksum(award)
    local checksum = award.checksum or award.awardChecksum or award.ID or award.id
    return checksum and checksum ~= "" and checksum or nil
end

local function findGargulTimestamp(award)
    return normalizeTimestamp(award.timestamp or award.awardedAt or award.createdAt or award.date)
end

local function findGargulCost(award)
    return award.GDKPCost or award.gdkpCost or award.price or award.cost or award.BRCost or award.brCost
end

local function findGargulDisenchantReason(award)
    if type(award) ~= "table" then
        return nil
    end
    for _, path in ipairs({
        { "sentForDisenchant" },
        { "disenchant" },
        { "disenchanted" },
        { "isDisenchant" },
        { "isDE" },
        { "de" },
        { "forDisenchant" },
    }) do
        if tablePathValue(award, path) == true then
            return table.concat(path, ".")
        end
    end
    for _, path in ipairs({
        { "reason" },
        { "disenchantReason" },
        { "awardReason" },
        { "response" },
        { "Response" },
        { "status" },
        { "type" },
        { "action" },
        { "note" },
        { "comment" },
        { "lootAction" },
        { "rollType" },
        { "winner" },
        { "winnerName" },
        { "awardedTo" },
        { "award", "reason" },
        { "award", "response" },
        { "award", "type" },
        { "loot", "reason" },
        { "loot", "action" },
    }) do
        local value = tablePathValue(award, path)
        if textLooksLikeDisenchant(value) then
            return tostring(value)
        end
    end
    return nil
end

local function findGargulWinnerClass(award)
    return normalizeClassFile(award.winnerClass)
        or normalizeClassFile(tablePathValue(award, { "Winner", "class" }))
        or normalizeClassFile(tablePathValue(award, { "winner", "class" }))
end

local function recordGargulCorrelation(addon, award, entry, source)
    if not entry then
        return
    end
    local memory = ensureMemory(addon)
    local timestamp = (award and findGargulTimestamp(award)) or entry.timestamp or now()
    local roll, rollSource = findAwardRoll(award, entry.playerName)
    local delta
    if not roll then
        roll, rollSource, delta = findNearbySystemRoll(memory, entry.playerName, timestamp)
    end
    local checksum = award and findGargulChecksum(award)
    local key = "gargulcorr:" .. tostring(checksum or entry.key or tostring(timestamp))
    removeListValue(memory.gargulCorrelation.order, key)
    local confidence = roll and "strong" or (checksum and "medium" or "weak")
    local attachedRolls = attachLootContextToNearbyRolls(addon, memory, entry, timestamp)
    memory.gargulCorrelation.rows[key] = {
        key = key,
        timestamp = timestamp,
        playerName = entry.playerName,
        itemId = entry.itemId,
        itemName = entry.itemName,
        itemLink = entry.itemLink,
        roll = roll,
        rollSource = rollSource,
        rollDelta = delta,
        source = source,
        lootKey = entry.key,
        confidence = confidence,
        attachedRolls = attachedRolls,
    }
    table.insert(memory.gargulCorrelation.order, key)
    capListByKeys(memory.gargulCorrelation.rows, memory.gargulCorrelation.order, 160)
    if addon.RecordOfficerChangelog then
        addon:RecordOfficerChangelog(
            "Gargul roll correlation",
            shortName(entry.playerName) .. " / " .. tostring(entry.itemName or entry.itemId or "loot") .. " / roll " .. tostring(roll or "unknown"),
            "tools.gargulcorrelation",
            entry.itemId and { itemId = entry.itemId } or nil,
            confidence == "weak" and "muted" or "expanded"
        )
    end
end

function Addon:RecordGargulLootAward(award, source)
    if type(award) ~= "table" then
        return false
    end
    local checksum = findGargulChecksum(award)
    local key = checksum and ("gargul:" .. tostring(checksum)) or nil
    local playerName, winnerField = findGargulAwardWinner(award)
    if not playerName then
        return false
    end
    local itemLink = findGargulItemLink(award)
    if not itemLink then
        return false
    end
    local itemId = findGargulItemId(award, itemLink)
    local awardedBy = findGargulAwardedBy(award)
    local awardRoll, rollSource = findAwardRoll(award, playerName)
    local disenchantReason = findGargulDisenchantReason(award)
    local changed, entry = self:RecordLootAward({
        key = key,
        playerName = playerName,
        itemLink = itemLink,
        itemId = itemId,
        itemQuality = award.itemQuality or award.quality or award.rarity or award.itemRarity,
        itemQualityRank = award.itemQualityRank or award.qualityRank or award.qualityID or award.qualityId,
        timestamp = findGargulTimestamp(award),
        source = source or "gargul_award",
        cost = findGargulCost(award),
        received = award.received,
        awardRoll = awardRoll,
        rollSource = rollSource,
        gargulChecksum = checksum,
        gargulAwardedTo = playerName,
        gargulAwardedBy = awardedBy,
        gargulSessionId = award.GDKPSession or award.gdkpSession or award.sessionID or award.sessionId,
        gargulAwardSource = source or "gargul_award",
        gargulWinnerField = winnerField,
        awardedBy = awardedBy,
        masterLooter = award.masterLooter,
        classFile = findGargulWinnerClass(award),
        sentForDisenchant = disenchantReason ~= nil,
        disenchantPlayerName = disenchantReason and playerName or nil,
        disenchantReason = disenchantReason,
    })
    if entry then
        recordGargulCorrelation(self, award, entry, source or "gargul_award")
        if self.RecordTrashFarmGargulAward then
            self:RecordTrashFarmGargulAward(entry)
        end
    end
    return changed, entry
end

function Addon:RegisterGargulLootHooks()
    if self.gargulLootHooked then
        return true
    end
    local gargul = _G and _G.Gargul
    if not gargul or not gargul.Events or not gargul.Events.register then
        return false
    end

    local ok = pcall(function()
        gargul.Events:register("TbcRaidCoachRaidMemoryItemAwarded", "GL.ITEM_AWARDED", function(_, award)
            Addon:RecordGargulLootAward(award, "gargul_award")
        end)
        gargul.Events:register("TbcRaidCoachRaidMemoryItemAwardEdited", "GL.ITEM_AWARD_EDITED", function(_, award)
            Addon:RecordGargulLootAward(award, "gargul_edit")
        end)
    end)
    self.gargulLootHooked = ok == true
    return self.gargulLootHooked
end

function Addon:ImportRecentGargulAwards(hours)
    local gargul = _G and _G.Gargul
    if not gargul or not gargul.DB then
        return 0, "Gargul is not loaded."
    end

    hours = tonumber(hours) or 12
    local since = now() - hours * 3600
    local history
    local ok = pcall(function()
        if gargul.DB.get then
            history = gargul.DB:get("AwardHistory", {})
        else
            history = gargul.DB.AwardHistory
        end
    end)
    if not ok or type(history) ~= "table" then
        return 0, "Could not read Gargul AwardHistory."
    end

    local imported = 0
    for _, award in pairs(history) do
        if type(award) == "table" and (normalizeTimestamp(award.timestamp) or 0) >= since then
            local recorded = self:RecordGargulLootAward(award, "gargul_import")
            if recorded then
                imported = imported + 1
            end
        end
    end
    return imported, "Imported " .. tostring(imported) .. " recent Gargul award(s)."
end

function Addon:GetRaidMemoryRosterLines(limit)
    local session = self:GetLastRaidMemorySession()
    if not session then
        return { "No raid session tracked yet." }
    end
    local memory = ensureMemory(self)
    local lines = {
        "Session: " .. tostring(session.instanceName or "Unknown raid") .. " / started " .. formatTime(session.startedAt),
        "Players seen: " .. tostring(#(session.playerOrder or {})),
        "Epic loot tracked: " .. tostring(#(self:GetRaidMemorySessionLootEntries(session) or {})),
    }
    limit = limit or 12
    for index, key in ipairs(session.playerOrder or {}) do
        if index > limit then
            table.insert(lines, "+" .. tostring(#session.playerOrder - limit) .. " more players.")
            break
        end
        local player = memory.players[key]
        if player then
            local tagText = player.tag and (" [" .. tagLabel(player.tag) .. "]") or ""
            table.insert(lines, tostring(index) .. ". " .. tostring(player.name) .. tagText .. " loot=" .. tostring(player.lootCount or 0))
        end
    end
    return lines
end

function Addon:GetRaidMemoryLootLines(limit)
    local session = self:GetLastRaidMemorySession()
    if not session then
        return { "No raid session tracked yet." }
    end
    local memory = ensureMemory(self)
    local lines = {}
    limit = limit or 12
    for index = #(session.lootOrder or {}), 1, -1 do
        if #lines >= limit then
            table.insert(lines, "+" .. tostring(#session.lootOrder - limit) .. " more loot entries.")
            break
        end
        local lootKey = session.lootOrder[index]
        local loot = lootKey and memory.lootLog[lootKey]
        if loot and isCountedEpicLootAward(self, loot) then
            local metadata = { tostring(loot.source or "loot") }
            if loot.bossName then
                table.insert(metadata, tostring(loot.bossName))
            end
            if loot.dropRate then
                local dropText = string.format("%.2f%%", tonumber(loot.dropRate) or 0)
                if loot.dropCount and loot.dropOutOf then
                    dropText = dropText .. " " .. tostring(loot.dropCount) .. "/" .. tostring(loot.dropOutOf)
                end
                table.insert(metadata, dropText)
            end
            if loot.cost then
                table.insert(metadata, "cost " .. tostring(loot.cost))
            end
            if loot.received == true then
                table.insert(metadata, "traded")
            elseif loot.received == false then
                table.insert(metadata, "pending trade")
            end
            table.insert(lines, formatTime(loot.timestamp) .. " - " .. tostring(loot.playerName) .. " received " .. tostring(loot.itemLink or loot.itemName) .. " (" .. table.concat(metadata, ", ") .. ")")
        end
    end
    if #lines == 0 then
        table.insert(lines, "No loot tracked for this session yet.")
    end
    return lines
end

function Addon:GetLootRngComparisonRows(limit, encounterId, raidId)
    local rows = {}
    if not self.lootByItemId or not self.GetRaidMemoryLootRngStats then
        return rows
    end

    for itemId, intel in pairs(self.lootByItemId) do
        for _, source in ipairs(intel.sources or {}) do
            if source.encounterId and source.dropRate and (not encounterId or source.encounterId == encounterId) and (not raidId or source.raidId == raidId) then
                local stats = self:GetRaidMemoryLootRngStats(itemId, source)
                if stats and stats.killCount and stats.killCount > 0 then
                    table.insert(rows, {
                        itemId = itemId,
                        itemName = intel.name,
                        itemQuality = intel.quality,
                        source = source,
                        stats = stats,
                    })
                end
            end
        end
    end

    table.sort(rows, function(left, right)
        local leftDelta = math.abs((left.stats and left.stats.delta) or 0)
        local rightDelta = math.abs((right.stats and right.stats.delta) or 0)
        if leftDelta == rightDelta then
            local leftBoss = left.source and (left.source.sourceName or left.source.statisticBossName) or ""
            local rightBoss = right.source and (right.source.sourceName or right.source.statisticBossName) or ""
            if leftBoss == rightBoss then
                return tostring(left.itemName) < tostring(right.itemName)
            end
            return tostring(leftBoss) < tostring(rightBoss)
        end
        return leftDelta > rightDelta
    end)

    if limit and #rows > limit then
        while #rows > limit do
            table.remove(rows)
        end
    end
    return rows
end

function Addon:GetRaidMemorySessions(limit)
    local index = ensureRaidMemoryIndex(self)
    return copyIndexedRows(index.sessions, limit)
end

function Addon:GetRaidMemorySession(sessionId)
    local index = ensureRaidMemoryIndex(self)
    return sessionId and index.sessionsById[sessionId] or nil
end

function Addon:IsRecordedRaidMemorySession(session)
    return isDisplayableRaidSession(self, session)
end

function Addon:GetRecordedRaidMinimumPlayers()
    return MIN_RECORDED_RAID_PLAYERS
end

function Addon:GetRaidMemorySessionSummary(session)
    if type(session) == "string" then
        session = self:GetRaidMemorySession(session)
    end
    if not session then
        return nil
    end

    local index = ensureRaidMemoryIndex(self)
    return (session.id and index.summaries[session.id]) or calculateSessionSummary(self, session)
end

local function summarizePullReportDps(report)
    local analytics = report and report.analytics or {}
    local raidDamage = analytics.raidDamageToBoss or {}
    local byPlayer = raidDamage.byPlayer or {}
    local duration = tonumber(report and report.duration) or 0
    local total = tonumber(raidDamage.total) or 0
    local top = byPlayer[1]
    local dpsTotal = 0
    local dpsPlayers = 0
    local trainingFlags = 0
    local uptimeFlags = 0

    for _, row in ipairs(byPlayer) do
        local playerTotal = tonumber(row.total) or 0
        if playerTotal > 0 and duration > 0 then
            dpsTotal = dpsTotal + (playerTotal / duration)
            dpsPlayers = dpsPlayers + 1
        end
    end

    local averageDps = dpsPlayers > 0 and (dpsTotal / dpsPlayers) or nil
    for _, row in ipairs(byPlayer) do
        local playerTotal = tonumber(row.total) or 0
        local dps = duration > 0 and (playerTotal / duration) or nil
        local ratio = averageDps and averageDps > 0 and dps and (dps / averageDps) or nil
        if ratio and ratio < 0.8 then
            trainingFlags = trainingFlags + 1
        elseif row.activeSeconds and duration > 45 and tonumber(row.activeSeconds) < duration * 0.55 then
            uptimeFlags = uptimeFlags + 1
        end
    end

    return {
        hasDps = total > 0 and duration > 0,
        raidDamage = total,
        raidDps = duration > 0 and (total / duration) or nil,
        averagePlayerDps = averageDps,
        dpsPlayers = dpsPlayers,
        topPlayerName = top and top.playerName or nil,
        topPlayerDamage = top and top.total or nil,
        topPlayerDps = top and duration > 0 and ((tonumber(top.total) or 0) / duration) or nil,
        trainingFlags = trainingFlags,
        uptimeFlags = uptimeFlags,
        interrupts = analytics.interrupts and analytics.interrupts.total or 0,
        dispels = analytics.dispels and analytics.dispels.total or 0,
        bossCasts = analytics.bossCasts and analytics.bossCasts.total or 0,
    }
end

function Addon:GetRaidMemorySessionBossRows(session)
    if type(session) == "string" then
        session = self:GetRaidMemorySession(session)
    end
    if not session then
        return {}
    end

    ensureSessionTracking(session)
    local seen = {}
    local rows = {}
    local function addRow(encounterId)
        if seen[encounterId] then
            return
        end
        seen[encounterId] = true
        local attempt = session.attempts and session.attempts[encounterId] or nil
        local encounter = self:GetEncounter(encounterId)
        local kills = session.kills and session.kills[encounterId] or 0
        local wipePullIds = attempt and attempt.wipePullIds or nil
        local killPullIds = attempt and attempt.killPullIds or nil
        local latestWipePullId = wipePullIds and wipePullIds[#wipePullIds] or nil
        local latestKillPullId = killPullIds and killPullIds[#killPullIds] or nil
        local latestReport = session.pullReports and (session.pullReports[latestKillPullId] or session.pullReports[latestWipePullId]) or nil
        local latestDps = summarizePullReportDps(latestReport)
        table.insert(rows, {
            encounterId = encounterId,
            encounterName = (attempt and attempt.encounterName) or (encounter and encounter.name) or encounterId,
            attempts = attempt and attempt.attempts or 0,
            kills = kills,
            wipes = attempt and attempt.wipes or 0,
            totalDuration = attempt and attempt.totalDuration or 0,
            killDuration = attempt and attempt.killDuration or 0,
            bestKillDuration = attempt and attempt.bestKillDuration or nil,
            lastKilledAt = (attempt and attempt.lastKilledAt) or nil,
            latestWipePullId = latestWipePullId,
            latestKillPullId = latestKillPullId,
            hasWipeReport = latestWipePullId and session.pullReports and session.pullReports[latestWipePullId] ~= nil or false,
            hasBossDpsReport = latestDps.hasDps,
            latestBossRaidDps = latestDps.raidDps,
            latestBossAveragePlayerDps = latestDps.averagePlayerDps,
            latestBossDpsPlayers = latestDps.dpsPlayers,
            latestBossTopPlayerName = latestDps.topPlayerName,
            latestBossTopPlayerDps = latestDps.topPlayerDps,
            latestBossTrainingFlags = (latestDps.trainingFlags or 0) + (latestDps.uptimeFlags or 0),
            latestBossInterrupts = latestDps.interrupts,
            latestBossDispels = latestDps.dispels,
            latestBossCasts = latestDps.bossCasts,
        })
    end

    for _, encounterId in ipairs(session.attemptOrder or {}) do
        addRow(encounterId)
    end
    for _, encounterId in ipairs(session.killOrder or {}) do
        addRow(encounterId)
    end
    return rows
end

function Addon:GetRaidMemorySessionPullRows(session, limit)
    if type(session) == "string" then
        session = self:GetRaidMemorySession(session)
    end
    if not session then
        return {}
    end

    ensureSessionTracking(session)
    local rows = {}
    for _, pullId in ipairs(session.pullReportOrder or {}) do
        local report = session.pullReports and session.pullReports[pullId] or nil
        if report then
            local encounter = report.encounterId and self:GetEncounter(report.encounterId) or nil
            local dps = summarizePullReportDps(report)
            table.insert(rows, {
                pullId = pullId,
                sessionId = session.id,
                encounterId = report.encounterId,
                encounterName = report.encounterName or (encounter and encounter.name) or report.encounterId,
                success = report.success == true,
                duration = report.duration,
                startedServerAt = report.startedServerAt,
                endedServerAt = report.endedServerAt,
                startedAt = report.startedAt,
                endedAt = report.endedAt,
                deathCount = report.deathCount or #(report.deaths or {}),
                state = report.success and "expanded" or "danger",
                hasBossDpsReport = dps.hasDps,
                bossRaidDps = dps.raidDps,
                bossAveragePlayerDps = dps.averagePlayerDps,
                bossDpsPlayers = dps.dpsPlayers,
                bossTopPlayerName = dps.topPlayerName,
                bossTopPlayerDps = dps.topPlayerDps,
                bossTrainingFlags = (dps.trainingFlags or 0) + (dps.uptimeFlags or 0),
                interruptCount = dps.interrupts,
                dispelCount = dps.dispels,
            })
        end
    end
    table.sort(rows, function(left, right)
        return tonumber(left.startedServerAt or left.startedAt or 0) < tonumber(right.startedServerAt or right.startedAt or 0)
    end)
    if limit then
        while #rows > limit do
            table.remove(rows)
        end
    end
    return rows
end

local function sumAvoidableHits(report)
    local hits = 0
    for _, data in pairs(report and report.avoidable or {}) do
        hits = hits + (tonumber(data.count) or 0)
    end
    return hits
end

local function sumAvoidableDamage(report)
    local total = 0
    local avoidable = report and report.avoidable or {}
    for abilityId, data in pairs(report and report.damageByAbility or {}) do
        if avoidable[abilityId] then
            total = total + (tonumber(data.amount) or 0)
        end
    end
    return total
end

local function bucketPlayerLine(players, limit)
    local rows = {}
    for playerName, count in pairs(players or {}) do
        table.insert(rows, { name = playerName, count = tonumber(count) or 0 })
    end
    table.sort(rows, function(left, right)
        if left.count == right.count then
            return tostring(left.name) < tostring(right.name)
        end
        return left.count > right.count
    end)

    local names = {}
    for index, row in ipairs(rows) do
        if limit and index > limit then
            table.insert(names, "+" .. tostring(#rows - limit) .. " more")
            break
        end
        table.insert(names, tostring(row.name) .. " x" .. tostring(row.count))
    end
    if #names == 0 then
        return "No player breakdown captured."
    end
    return table.concat(names, ", ")
end

local function sortedReportBuckets(buckets, limit, byAmount)
    local rows = {}
    for abilityId, data in pairs(buckets or {}) do
        table.insert(rows, {
            abilityId = abilityId,
            name = data.name or abilityId,
            count = tonumber(data.count) or 0,
            amount = tonumber(data.amount) or 0,
            players = data.players,
        })
    end
    table.sort(rows, function(left, right)
        if byAmount and left.amount ~= right.amount then
            return left.amount > right.amount
        end
        if left.count == right.count then
            return tostring(left.name) < tostring(right.name)
        end
        return left.count > right.count
    end)
    while limit and #rows > limit do
        table.remove(rows)
    end
    return rows
end

local function pullOffset(pull, timestamp)
    timestamp = tonumber(timestamp)
    if not timestamp then
        return nil
    end
    return math.max(0, timestamp - (tonumber(pull and pull.startedAt) or timestamp))
end

local function firstDeathRows(report, limit)
    local rows = {}
    for index, death in ipairs(report and report.deaths or {}) do
        if limit and index > limit then
            break
        end
        local detail = "Died"
        local offset = pullOffset(report, death.time)
        if offset then
            detail = detail .. " " .. tostring(math.floor(offset + 0.5)) .. "s into pull"
        end
        if death.lastAlert then
            detail = detail .. " / alert " .. tostring(death.lastAlert.text or death.lastAlert.reason or "saved")
        end
        if death.healthstoneReady or death.potionReady then
            detail = detail .. " / survival ready"
        end
        table.insert(rows, {
            name = death.name or "Unknown",
            detail = detail,
            state = "danger",
            damageWindow = death.damageWindow,
        })
    end
    return rows
end

local function findPullReport(session, encounterId, pullId, wipeOnly)
    ensureSessionTracking(session)
    if pullId and session.pullReports and session.pullReports[pullId] then
        local report = session.pullReports[pullId]
        if (not encounterId or report.encounterId == encounterId) and (not wipeOnly or report.success ~= true) then
            return report
        end
    end

    for index = #(session.pullReportOrder or {}), 1, -1 do
        local report = session.pullReports and session.pullReports[session.pullReportOrder[index]] or nil
        if report and (not wipeOnly or report.success ~= true) and (not encounterId or report.encounterId == encounterId) then
            return report
        end
    end

    for _, report in pairs(session.pullReports or {}) do
        if report and (not wipeOnly or report.success ~= true) and (not encounterId or report.encounterId == encounterId) then
            return report
        end
    end
    return nil
end

local function findWipePullReport(session, encounterId, pullId)
    return findPullReport(session, encounterId, pullId, true)
end

local function buildWipeRootCause(addon, encounter, report)
    if not report then
        return "Aggregate only", "This older raid has wipe counts but no saved pull evidence.", "muted"
    end

    local deathCount = #(report.deaths or {})
    if deathCount == 0 then
        deathCount = tonumber(report.deathCount) or 0
    end
    local avoidableHits = sumAvoidableHits(report)
    local avoidableDamage = sumAvoidableDamage(report)
    local coverage = encounter and addon.GetAssignmentCoverage and addon:GetAssignmentCoverage(encounter) or nil
    local missingAssignments = tonumber(coverage and coverage.missing) or 0

    if deathCount >= 5 then
        return "Death cascade", tostring(deathCount) .. " tracked death(s). Start with the first deaths and healer cooldown plan.", "danger"
    elseif avoidableHits >= 8 then
        return "Avoidable mechanics", tostring(avoidableHits) .. " avoidable hit(s)" .. (avoidableDamage > 0 and (" for " .. tostring(avoidableDamage) .. " damage") or "") .. ".", "danger"
    elseif missingAssignments > 0 then
        return "Assignment gap", tostring(missingAssignments) .. " assignment-gated mechanic(s) have no saved owner.", "danger"
    elseif deathCount > 0 then
        return "Targeted deaths", tostring(deathCount) .. " tracked death(s). Review death order and linked alerts.", "selected"
    elseif tonumber(report.duration) and tonumber(report.duration) < 45 then
        return "Early wipe", "Attempt ended in " .. tostring(math.floor((tonumber(report.duration) or 0) + 0.5)) .. "s. Check pull setup, tanks, and first mechanic.", "danger"
    end
    return "Execution drift", "No single hard signal dominated. Review damage buckets, positioning, assignments, and call timing.", "selected"
end

local function buildWipeFixRows(addon, encounter, report, rootCause)
    local rows = {}
    local function add(label, detail, state, routeId, params)
        table.insert(rows, { label = label, detail = detail, state = state or "selected", routeId = routeId, params = params })
    end

    if rootCause == "Death cascade" then
        add("Fix first deaths", "Assign a caller to name the first two deaths and decide whether healer cooldowns move earlier.", "danger", "tools.deathchain")
    elseif rootCause == "Avoidable mechanics" then
        local avoidable = sortedReportBuckets(report and report.avoidable, 1, false)[1]
        add("Reduce avoidable hits", avoidable and ("Focus " .. tostring(avoidable.name) .. " offenders: " .. bucketPlayerLine(avoidable.players, 5)) or "Focus the largest avoidable bucket.", "danger", "boss.guide", encounter and { encounterId = encounter.id, section = "mechanics" } or nil)
    elseif rootCause == "Assignment gap" then
        add("Fill assignments", "Open assignments and cover missing owner/backup slots before the next pull.", "danger", "tools.assignments", encounter and { encounterId = encounter.id } or nil)
    elseif rootCause == "Early wipe" then
        add("Re-check pull setup", "Review tank start, first mechanic positioning, and ready-check blockers before pulling again.", "danger", "tools.pullgate", encounter and { encounterId = encounter.id } or nil)
    else
        add("Review replay", "Read the pull timeline, first deaths, damage buckets, and strategy snapshot together.", "selected", "tools.pullreplay", encounter and { encounterId = encounter.id } or nil)
    end

    if encounter then
        add("Open boss guide", "Compare the wipe signals against the boss mechanics and role jobs.", "expanded", "boss.guide", { encounterId = encounter.id, section = "overview" })
        add("Check assignments", "Confirm required interrupts, dispels, tanks, soaks, and backups are covered.", "selected", "tools.assignments", { encounterId = encounter.id })
    end
    return rows
end

local function breakdownName(row)
    return tostring(row and (row.name or row.playerName or row.key or row.id) or "Unknown")
end

local function buildBossDpsRows(report, limit)
    local analytics = report and report.analytics or {}
    local raidDamage = analytics.raidDamageToBoss or {}
    local duration = tonumber(report and report.duration) or 0
    local totalDamage = tonumber(raidDamage.total) or 0
    local sourceRows = raidDamage.byPlayer or {}
    local averageDps = nil
    local dpsTotal = 0
    local dpsPlayers = 0

    for _, row in ipairs(sourceRows) do
        local total = tonumber(row.total) or 0
        if total > 0 and duration > 0 then
            dpsTotal = dpsTotal + (total / duration)
            dpsPlayers = dpsPlayers + 1
        end
    end
    if dpsPlayers > 0 then
        averageDps = dpsTotal / dpsPlayers
    end

    local rows = {}
    local lowCount = 0
    local idleCount = 0
    for index, row in ipairs(sourceRows) do
        if not limit or index <= limit then
            local total = tonumber(row.total) or 0
            local dps = duration > 0 and (total / duration) or nil
            local activeSeconds = tonumber(row.activeSeconds)
            local activeDps = activeSeconds and activeSeconds > 0 and (total / activeSeconds) or nil
            local share = totalDamage > 0 and (total / totalDamage) * 100 or nil
            local ratio = averageDps and averageDps > 0 and dps and (dps / averageDps) or nil
            local topSpell = row.bySpell and row.bySpell[1] or nil
            local topTarget = row.byTarget and row.byTarget[1] or nil
            local state = "expanded"
            local note = "Healthy boss damage contribution."

            if ratio and ratio < 0.55 then
                state = "danger"
                note = "Training priority: far below the raid's boss DPS average."
                lowCount = lowCount + 1
            elseif ratio and ratio < 0.8 then
                state = "selected"
                note = "Review opener, uptime, target swaps, and consumables."
                lowCount = lowCount + 1
            elseif activeSeconds and duration > 45 and activeSeconds < duration * 0.55 then
                state = "selected"
                note = "Damage uptime looks low compared with pull duration."
                idleCount = idleCount + 1
            end

            table.insert(rows, {
                playerName = row.playerName,
                total = total,
                dps = dps,
                activeSeconds = activeSeconds,
                activeDps = activeDps,
                share = share,
                ratio = ratio,
                count = tonumber(row.count) or 0,
                max = tonumber(row.max) or 0,
                petDamage = tonumber(row.petDamage) or 0,
                topSpell = topSpell,
                topTarget = topTarget,
                bySpell = row.bySpell or {},
                byTarget = row.byTarget or {},
                state = state,
                note = note,
            })
        end
    end

    return rows, averageDps, lowCount, idleCount
end

local function pullAnalyticsSummary(report)
    local analytics = report and report.analytics or {}
    local bossDamage = analytics.bossDamageToPlayers or {}
    local raidDamage = analytics.raidDamageToBoss or {}
    local healing = analytics.raidHealing or {}
    local tank = (bossDamage.byPlayer or {})[1]
    local duration = tonumber(report and report.duration) or 0
    local bossDpsRows, bossDpsAverage, lowDpsCount, lowUptimeCount = buildBossDpsRows(report, 25)
    local mitigation
    if tank and (tonumber(tank.raw) or 0) > 0 then
        mitigation = ((tonumber(tank.mitigated) or 0) / (tonumber(tank.raw) or 1)) * 100
    elseif (tonumber(bossDamage.raw) or 0) > 0 then
        mitigation = ((tonumber(bossDamage.mitigated) or 0) / (tonumber(bossDamage.raw) or 1)) * 100
    end
    return {
        tankName = tank and tank.playerName or nil,
        tankTotalDamage = tank and tank.total or nil,
        tankHitCount = tank and tank.count or nil,
        bossMaxHit = tank and tank.max or bossDamage.max,
        averageMitigation = mitigation,
        crushingCount = tank and tank.crushingCount or bossDamage.crushingCount,
        crushingMax = tank and tank.crushingMax or bossDamage.crushingMax,
        raidDamage = raidDamage.total or 0,
        raidDps = duration > 0 and ((raidDamage.total or 0) / duration) or nil,
        raidHealing = healing.total or 0,
        raidHps = duration > 0 and ((healing.total or 0) / duration) or nil,
        overheal = healing.overheal or 0,
        topDamage = raidDamage.byPlayer or {},
        bossDpsRows = bossDpsRows,
        bossDpsAverage = bossDpsAverage,
        bossDpsLowCount = lowDpsCount,
        bossDpsLowUptimeCount = lowUptimeCount,
        bossDamageSpells = raidDamage.bySpell or {},
        bossDamageTargets = raidDamage.byTarget or {},
        topHealing = healing.byPlayer or {},
        interrupts = analytics.interrupts or {},
        dispels = analytics.dispels or {},
        crowdControlBreaks = analytics.crowdControlBreaks or {},
        bossCasts = analytics.bossCasts or {},
        captured = bossDamage.count and bossDamage.count > 0 or raidDamage.count and raidDamage.count > 0 or healing.count and healing.count > 0,
    }
end

local function lootMatchesEncounter(entry, encounter)
    if not entry then
        return false
    end
    if not encounter then
        return true
    end
    if entry.encounterId and entry.encounterId == encounter.id then
        return true
    end
    if entry.bossName and tostring(entry.bossName) == tostring(encounter.name) then
        return true
    end
    return false
end

local function lootMatchesPull(entry, encounter, pull)
    if not entry then
        return false
    end
    if pull then
        if not lootMatchesEncounter(entry, encounter) then
            return false
        end
        local lootTime = normalizeTimestamp(entry.timestamp)
        local pullStart = normalizeTimestamp(pull.startedServerAt)
        local pullEnd = normalizeTimestamp(pull.endedServerAt)
        if lootTime and pullEnd and lootTime >= pullEnd - 30 and lootTime <= pullEnd + 600 then
            return true
        end
        local duration = tonumber(pull.duration) or 0
        if lootTime and pullStart and lootTime >= pullStart and lootTime <= pullStart + duration + 600 then
            return true
        end
        return false
    end
    return lootMatchesEncounter(entry, encounter)
end

function Addon:GetRaidMemorySessionBossLootEntries(session, encounterId, pull, limit)
    if type(session) == "string" then
        session = self:GetRaidMemorySession(session)
    end
    if not session then
        return {}
    end
    local encounter = encounterId and self:GetEncounter(encounterId) or nil
    local memory = ensureMemory(self)
    local loot = {}
    for index = #(session.lootOrder or {}), 1, -1 do
        local entry = memory.lootLog[session.lootOrder[index]]
        if entry and (isCountedEpicLootAward(self, entry) or entry.sentForDisenchant) and lootMatchesPull(entry, encounter, pull) then
            table.insert(loot, entry)
            if limit and #loot >= limit then
                break
            end
        end
    end
    table.sort(loot, function(left, right)
        return (left.timestamp or 0) < (right.timestamp or 0)
    end)
    return loot
end

function Addon:GetRaidMemoryPullReport(sessionId, encounterId, pullId, wipeOnly)
    local session = self:GetRaidMemorySession(sessionId)
    if not session then
        return nil
    end

    ensureSessionTracking(session)
    local encounter = encounterId and self:GetEncounter(encounterId) or nil
    local bossRow
    for _, row in ipairs(self:GetRaidMemorySessionBossRows(session)) do
        if row.encounterId == encounterId then
            bossRow = row
            break
        end
    end
    local report = wipeOnly and findWipePullReport(session, encounterId, pullId) or findPullReport(session, encounterId, pullId, false)
    local cause, detail, state = buildWipeRootCause(self, encounter, report)
    if report and report.success == true then
        cause, detail, state = "Kill", "Boss died after " .. tostring(math.floor((tonumber(report.duration) or 0) + 0.5)) .. "s. Review tank damage, throughput, and loot.", "expanded"
    end
    return {
        session = session,
        summary = self:GetRaidMemorySessionSummary(session),
        encounter = encounter,
        boss = bossRow,
        pull = report,
        aggregateOnly = report == nil,
        success = report and report.success == true or false,
        rootCause = {
            label = cause,
            detail = detail,
            state = state,
        },
        analytics = pullAnalyticsSummary(report),
        loot = self:GetRaidMemorySessionBossLootEntries(session, encounterId, report, 20),
        deaths = firstDeathRows(report, 8),
        avoidable = sortedReportBuckets(report and report.avoidable, 8, false),
        damage = sortedReportBuckets(report and report.damageByAbility, 8, true),
        fixes = report and report.success == true and {} or buildWipeFixRows(self, encounter, report, cause),
        reportCount = countTableEntries(session.pullReports),
    }
end

function Addon:GetRaidMemoryWipeReport(sessionId, encounterId, pullId)
    return self:GetRaidMemoryPullReport(sessionId, encounterId, pullId, true)
end

function Addon:GetRaidMemorySessionLootEntries(session, limit)
    if type(session) == "string" then
        session = self:GetRaidMemorySession(session)
    end
    if not session then
        return {}
    end

    local memory = ensureMemory(self)
    local loot = {}
    for index = #(session.lootOrder or {}), 1, -1 do
        local entry = memory.lootLog[session.lootOrder[index]]
        if entry and isCountedEpicLootAward(self, entry) then
            table.insert(loot, entry)
            if limit and #loot >= limit then
                break
            end
        end
    end
    return loot
end

function Addon:GetRaidMemorySessionNoLootPlayers(session, limit)
    if type(session) == "string" then
        session = self:GetRaidMemorySession(session)
    end
    if not session then
        return {}
    end

    local memory = ensureMemory(self)
    local lootByPlayer = {}
    for _, lootKey in ipairs(session.lootOrder or {}) do
        local loot = memory.lootLog[lootKey]
        if loot and isCountedEpicLootAward(self, loot) and loot.playerKey then
            lootByPlayer[loot.playerKey] = true
        end
    end

    local players = {}
    for _, key in ipairs(session.playerOrder or {}) do
        if not lootByPlayer[key] then
            local sessionPlayer = session.players and session.players[key]
            local player = memory.players[key] or sessionPlayer
            table.insert(players, {
                name = key,
                displayName = (player and player.displayName) or shortName(key),
                classFile = (sessionPlayer and sessionPlayer.classFile) or (player and player.classFile),
            })
            if limit and #players >= limit then
                break
            end
        end
    end
    return players
end

function Addon:GetRaidMemoryPlayerRolls(playerName, limit)
    local player = self:GetRaidMemoryPlayer(playerName)
    if not player then
        return {}
    end
    local memory = ensureMemory(self)
    local rolls = {}
    for index, entry in ipairs(player.recentRolls or {}) do
        table.insert(rolls, decorateRollWithLootContext(self, memory, entry))
        if limit and #rolls >= limit then
            break
        end
    end
    return rolls
end

function Addon:GetRaidMemoryPlayerBossDpsRows(playerName, limit)
    local _, key = self:GetRaidMemoryPlayer(playerName)
    key = key or shortName(playerName)
    if not key or key == "" then
        return {}
    end

    local target = shortName(key)
    local memory = ensureMemory(self)
    local rows = {}
    for sessionIndex = #(memory.sessionOrder or {}), 1, -1 do
        local session = memory.sessions[memory.sessionOrder[sessionIndex]]
        if isDisplayableRaidSession(self, session) then
            for pullIndex = #(session.pullReportOrder or {}), 1, -1 do
                local report = session.pullReports and session.pullReports[session.pullReportOrder[pullIndex]] or nil
                local analytics = report and report.analytics or {}
                local raidDamage = analytics.raidDamageToBoss or {}
                local duration = tonumber(report and report.duration) or 0
                if duration > 0 and (tonumber(raidDamage.total) or 0) > 0 then
                    local summary = summarizePullReportDps(report)
                    for _, playerRow in ipairs(raidDamage.byPlayer or {}) do
                        if shortName(playerRow.playerName) == target then
                            local total = tonumber(playerRow.total) or 0
                            local dps = total / duration
                            local ratio = summary.averagePlayerDps and summary.averagePlayerDps > 0 and (dps / summary.averagePlayerDps) or nil
                            local activeSeconds = tonumber(playerRow.activeSeconds)
                            local state = "expanded"
                            local note = "Solid boss damage record."
                            if ratio and ratio < 0.55 then
                                state = "danger"
                                note = "Needs coaching: far below average boss DPS for this pull."
                            elseif ratio and ratio < 0.8 then
                                state = "selected"
                                note = "Review rotation, uptime, target swaps, and consumables."
                            elseif activeSeconds and duration > 45 and activeSeconds < duration * 0.55 then
                                state = "selected"
                                note = "Damage uptime was low compared with pull duration."
                            end
                            table.insert(rows, {
                                sessionId = session.id,
                                pullId = report.pullId,
                                encounterId = report.encounterId,
                                encounterName = report.encounterName,
                                raidName = session.instanceName,
                                success = report.success == true,
                                startedServerAt = report.startedServerAt,
                                endedServerAt = report.endedServerAt,
                                duration = duration,
                                total = total,
                                dps = dps,
                                activeSeconds = activeSeconds,
                                activeDps = activeSeconds and activeSeconds > 0 and (total / activeSeconds) or nil,
                                averagePlayerDps = summary.averagePlayerDps,
                                ratio = ratio,
                                topSpell = playerRow.bySpell and playerRow.bySpell[1] or nil,
                                topTarget = playerRow.byTarget and playerRow.byTarget[1] or nil,
                                petDamage = tonumber(playerRow.petDamage) or 0,
                                state = state,
                                note = note,
                            })
                            break
                        end
                    end
                end
                if limit and #rows >= limit then
                    return rows
                end
            end
        end
    end
    return rows
end

function Addon:GetRaidMemoryPlayerProfile(playerName)
    local player, key = self:GetRaidMemoryPlayer(playerName)
    if not player or not key then
        return {
            playerName = playerName,
            missing = true,
        }
    end

    local index = ensureRaidMemoryIndex(self)
    local totalSessions = index.totalDisplayableSessions or 0
    local attendedCount = index.playerSessionCounts[key] or 0
    local attendedSessions = {}
    local missedSessions = {}
    for _, session in ipairs(index.sessions or {}) do
        local summary = session.id and index.summaries[session.id] or nil
        if summary then
            if session.players and session.players[key] then
                table.insert(attendedSessions, summary)
            else
                table.insert(missedSessions, summary)
            end
        end
    end

    local attendanceRate
    if totalSessions > 0 then
        attendanceRate = attendedCount / totalSessions * 100
    end

    return {
        key = key,
        player = player,
        totalSessions = totalSessions,
        attendedCount = attendedCount,
        missedCount = totalSessions - attendedCount,
        attendanceRate = attendanceRate,
        alwaysRaided = totalSessions > 0 and attendedCount == totalSessions,
        attendedSessions = attendedSessions,
        missedSessions = missedSessions,
        loot = self:GetRaidMemoryPlayerLoot(key, 30),
        rolls = self:GetRaidMemoryPlayerRolls(key, 12),
        bossDps = self:GetRaidMemoryPlayerBossDpsRows(key, 30),
        latestGear = player.latestGear,
    }
end

local function clamp(value, minimum, maximum)
    value = tonumber(value) or 0
    if value < minimum then
        return minimum
    elseif value > maximum then
        return maximum
    end
    return value
end

function Addon:SetRaidMemoryWishlist(playerName, itemValue, note, priority)
    local itemId = itemIdFromValue(itemValue)
    if not itemId then
        return false, "Usage: /coach wish <player> <item link or item id> <note>"
    end
    local player, key = self:EnsureRaidMemoryPlayer(playerName)
    if not player or not key then
        return false, "Could not resolve player."
    end

    local memory = ensureMemory(self)
    local itemName, itemLink = itemNameFromValue(self, itemValue, itemId)
    local wishKey = key .. ":" .. tostring(itemId)
    local existing = memory.wishlist[wishKey]
    if not existing then
        table.insert(memory.wishlistOrder, wishKey)
    end

    local timestamp = now()
    local entry = existing or {
        key = wishKey,
        playerKey = key,
        playerName = player.name,
        itemId = itemId,
        addedAt = timestamp,
    }
    entry.itemName = itemName
    entry.itemLink = itemLink or entry.itemLink
    entry.note = Utils.Trim(note or "")
    entry.priority = priority or entry.priority or "Want"
    entry.updatedAt = timestamp
    memory.wishlist[wishKey] = entry

    player.wishlist = player.wishlist or {}
    player.wishlistOrder = player.wishlistOrder or {}
    if not player.wishlist[tostring(itemId)] then
        table.insert(player.wishlistOrder, tostring(itemId))
    end
    player.wishlist[tostring(itemId)] = entry
    invalidateRaidMemoryCache(self, "wishlist changed")
    return true, shortName(key) .. " wants " .. tostring(itemName or itemId) .. "."
end

function Addon:ClearRaidMemoryWishlist(playerName, itemValue)
    local itemId = itemIdFromValue(itemValue)
    local _, key = self:GetRaidMemoryPlayer(playerName)
    if not itemId or not key then
        return false, "Usage: /coach unwish <player> <item link or item id>"
    end

    local memory = ensureMemory(self)
    local wishKey = key .. ":" .. tostring(itemId)
    local entry = memory.wishlist[wishKey]
    memory.wishlist[wishKey] = nil
    removeListValue(memory.wishlistOrder, wishKey)
    local player = memory.players[key]
    if player and player.wishlist then
        player.wishlist[tostring(itemId)] = nil
        removeListValue(player.wishlistOrder, tostring(itemId))
    end
    if entry then
        invalidateRaidMemoryCache(self, "wishlist cleared")
    end
    return entry ~= nil, entry and (shortName(key) .. " wishlist cleared for " .. tostring(entry.itemName or itemId) .. ".") or "Wishlist entry not found."
end

function Addon:GetRaidMemoryPlayerWishlist(playerName, limit)
    local player = self:GetRaidMemoryPlayer(playerName)
    if not player then
        return {}
    end
    local rows = {}
    for _, itemKey in ipairs(player.wishlistOrder or {}) do
        local entry = player.wishlist and player.wishlist[itemKey]
        if entry then
            table.insert(rows, entry)
        end
    end
    table.sort(rows, function(left, right)
        return (left.updatedAt or left.addedAt or 0) > (right.updatedAt or right.addedAt or 0)
    end)
    if limit and #rows > limit then
        while #rows > limit do
            table.remove(rows)
        end
    end
    return rows
end

function Addon:GetRaidMemoryItemWishlist(itemValue, limit)
    local itemId = itemIdFromValue(itemValue)
    if not itemId then
        return {}
    end
    local memory = ensureMemory(self)
    local rows = {}
    for _, key in ipairs(memory.wishlistOrder or {}) do
        local entry = memory.wishlist[key]
        if entry and tonumber(entry.itemId) == itemId then
            table.insert(rows, entry)
        end
    end
    table.sort(rows, function(left, right)
        return tostring(left.playerName) < tostring(right.playerName)
    end)
    if limit and #rows > limit then
        while #rows > limit do
            table.remove(rows)
        end
    end
    return rows
end

function Addon:GetRaidMemoryWishlistRows(limit)
    local memory = ensureMemory(self)
    local rows = {}
    for index = #(memory.wishlistOrder or {}), 1, -1 do
        local entry = memory.wishlist[memory.wishlistOrder[index]]
        if entry then
            table.insert(rows, entry)
            if limit and #rows >= limit then
                break
            end
        end
    end
    return rows
end

function Addon:GetRaidMemoryPlayerReliability(playerName)
    local profile = self:GetRaidMemoryPlayerProfile(playerName)
    if not profile or profile.missing then
        return { score = 0, label = "Unknown", state = "muted", reasons = { "No local raid history." } }
    end

    local player = profile.player
    local attendanceRate = profile.attendanceRate or 0
    local score = 35 + attendanceRate * 0.45
    local reasons = {
        tostring(profile.attendedCount or 0) .. "/" .. tostring(profile.totalSessions or 0) .. " recorded raid(s)",
    }

    if profile.attendedCount >= 8 then
        score = score + 8
        table.insert(reasons, "Long-term attendance.")
    elseif profile.attendedCount <= 1 and profile.totalSessions >= 4 then
        score = score - 8
        table.insert(reasons, "Very little attendance history.")
    end

    if player.tag == "toxic" then
        score = score - 45
        table.insert(reasons, "Marked Toxic.")
    elseif player.tag == "avoid" then
        score = score - 25
        table.insert(reasons, "Marked Avoid.")
    elseif player.tag == "reliable" then
        score = score + 14
        table.insert(reasons, "Marked Reliable.")
    elseif player.tag == "good" then
        score = score + 9
        table.insert(reasons, "Marked Good.")
    end

    local lootCount = tonumber(player.lootCount) or 0
    if profile.attendedCount > 0 and lootCount / profile.attendedCount >= 1.5 and profile.attendedCount <= 3 then
        score = score - 8
        table.insert(reasons, "High loot per low attendance sample.")
    elseif profile.attendedCount >= 4 and lootCount == 0 then
        score = score + 4
        table.insert(reasons, "No tracked loot despite attendance.")
    end

    if player.latestGear then
        score = score + 2
        table.insert(reasons, "Recent gear snapshot available.")
    end

    score = clamp(math.floor(score + 0.5), 0, 100)
    local label = "Occasional"
    local state = "muted"
    if score >= 85 then
        label = "Core Raider"
        state = "expanded"
    elseif score >= 70 then
        label = "Reliable"
        state = "expanded"
    elseif score >= 50 then
        label = "Occasional"
        state = "selected"
    elseif score >= 35 then
        label = "Watch"
        state = "selected"
    else
        label = "Risk"
        state = "danger"
    end
    return {
        score = score,
        label = label,
        state = state,
        reasons = reasons,
    }
end

function Addon:GetRaidMemoryReliabilityRows(limit)
    local memory = ensureMemory(self)
    local rows = {}
    for key, player in pairs(memory.players or {}) do
        local reliability = self:GetRaidMemoryPlayerReliability(key)
        table.insert(rows, {
            playerKey = key,
            playerName = player.name or key,
            displayName = player.displayName or shortName(key),
            classFile = player.classFile,
            lootCount = player.lootCount or 0,
            tag = player.tag,
            reliability = reliability,
        })
    end
    table.sort(rows, function(left, right)
        return (left.reliability.score or 0) < (right.reliability.score or 0)
    end)
    if limit and #rows > limit then
        while #rows > limit do
            table.remove(rows)
        end
    end
    return rows
end

function Addon:GetRaidMemoryAttendanceRows(limit)
    local sessions = self:GetRaidMemorySessions(limit or 12)
    local rows = {}
    for _, session in ipairs(sessions) do
        table.insert(rows, self:GetRaidMemorySessionSummary(session))
    end
    return rows
end

function Addon:GetRaidMemoryBossFarmRows(limit)
    local index = ensureRaidMemoryIndex(self)
    return copyIndexedRows(index.bossFarmRows, limit)
end

function Addon:GetRaidMemoryLootFairnessRows(limit)
    local index = ensureRaidMemoryIndex(self)
    return copyIndexedRows(index.lootFairnessRows, limit)
end

function Addon:GetRaidMemoryRosterCompare()
    local memory = ensureMemory(self)
    local current = self:GetCurrentRaidMemorySession() or self:GetLastRaidMemorySession()
    if not current then
        return nil
    end

    local previous
    for index = #(memory.sessionOrder or {}), 1, -1 do
        local session = memory.sessions[memory.sessionOrder[index]]
        if isDisplayableRaidSession(self, session) and session.id ~= current.id then
            previous = session
            break
        end
    end

    local result = {
        current = current,
        previous = previous,
        newPlayers = {},
        missingPlayers = {},
        returningPlayers = {},
        taggedPlayers = {},
    }
    local previousPlayers = previous and previous.players or {}
    for _, key in ipairs(current.playerOrder or {}) do
        local player = memory.players[key] or (current.players and current.players[key])
        if not previousPlayers[key] then
            table.insert(result.newPlayers, player or { name = key })
        else
            table.insert(result.returningPlayers, player or { name = key })
        end
        if player and player.tag then
            table.insert(result.taggedPlayers, player)
        end
    end
    if previous then
        for _, key in ipairs(previous.playerOrder or {}) do
            if not (current.players and current.players[key]) then
                table.insert(result.missingPlayers, memory.players[key] or previous.players[key] or { name = key })
            end
        end
    end
    return result
end

local enchantRecommendedSlots = {
    [1] = true,
    [3] = true,
    [15] = true,
    [5] = true,
    [9] = true,
    [10] = true,
    [7] = true,
    [8] = true,
    [16] = true,
    [17] = true,
}

function Addon:GetRaidMemoryPlayerGearChecks(playerName)
    local profile = self:GetRaidMemoryPlayerProfile(playerName)
    local checks = {
        missingEnchantSlots = {},
        wonNotEquipped = {},
        wishlistNeeded = {},
        wishlistEquipped = {},
        gemmedItems = 0,
    }
    if not profile or profile.missing or not profile.latestGear then
        checks.noGear = true
        return checks
    end

    local equipped = {}
    for _, item in ipairs(profile.latestGear.items or {}) do
        if item.itemId then
            equipped[tonumber(item.itemId)] = true
        end
        if enchantRecommendedSlots[item.slotId] and not item.enchantId then
            table.insert(checks.missingEnchantSlots, item)
        end
        if item.gemIds and #item.gemIds > 0 then
            checks.gemmedItems = checks.gemmedItems + 1
        end
    end

    local seenWon = {}
    for _, entry in ipairs(profile.loot or {}) do
        local itemId = tonumber(entry.itemId)
        if itemId and not equipped[itemId] and not seenWon[itemId] then
            table.insert(checks.wonNotEquipped, entry)
            seenWon[itemId] = true
        end
    end

    for _, wish in ipairs(self:GetRaidMemoryPlayerWishlist(playerName, 40)) do
        if equipped[tonumber(wish.itemId)] then
            table.insert(checks.wishlistEquipped, wish)
        else
            table.insert(checks.wishlistNeeded, wish)
        end
    end
    return checks
end

function Addon:SetRaidMemorySessionNote(sessionId, note)
    local session = self:GetRaidMemorySession(sessionId) or self:GetLastRaidMemorySession()
    if not session then
        return false, "No recorded raid session found."
    end
    session.officerNote = Utils.Trim(note or "")
    session.officerNoteUpdatedAt = now()
    return true, "Raid note saved."
end

function Addon:GetRaidMemorySessionExportLines(session)
    if type(session) == "string" then
        session = self:GetRaidMemorySession(session)
    end
    session = session or self:GetLastRaidMemorySession()
    if not session then
        return { "No recorded raid session found." }
    end

    local summary = self:GetRaidMemorySessionSummary(session)
    local lines = {
        "DJ TBC Raid Assistant Report",
        "Raid: " .. tostring(summary.instanceName or "Unknown raid"),
        "Started: " .. formatTime(summary.startedAt),
        "Players: " .. tostring(summary.playerCount or 0) .. " / Boss kills: " .. tostring(summary.bossKills or 0) .. " / Tries: " .. tostring(summary.attempts or 0) .. " / Loot: " .. tostring(summary.lootCount or 0),
    }
    if summary.clearDuration then
        local clearSeconds = math.floor((tonumber(summary.clearDuration) or 0) + 0.5)
        table.insert(lines, "Clear time: " .. tostring(math.floor(clearSeconds / 60)) .. "m " .. tostring(clearSeconds % 60) .. "s")
    end
    if session.officerNote and session.officerNote ~= "" then
        table.insert(lines, "Officer note: " .. session.officerNote)
    end

    table.insert(lines, "")
    table.insert(lines, "Bosses:")
    local bossRows = self:GetRaidMemorySessionBossRows(session)
    if #bossRows == 0 then
        table.insert(lines, "- No boss attempts recorded.")
    else
        for _, row in ipairs(bossRows) do
            local avg = row.attempts and row.attempts > 0 and math.floor((row.totalDuration / row.attempts) + 0.5) or 0
            local line = "- " .. tostring(row.encounterName) .. ": kills " .. tostring(row.kills or 0) .. ", wipes " .. tostring(row.wipes or 0) .. ", attempts " .. tostring(row.attempts or 0) .. ", avg pull " .. tostring(avg) .. "s"
            if row.hasBossDpsReport then
                line = line
                    .. ", latest boss DPS " .. tostring(math.floor((tonumber(row.latestBossRaidDps) or 0) + 0.5))
                    .. ", top " .. tostring(row.latestBossTopPlayerName or "Unknown") .. " " .. tostring(math.floor((tonumber(row.latestBossTopPlayerDps) or 0) + 0.5))
                if (row.latestBossTrainingFlags or 0) > 0 then
                    line = line .. ", training flags " .. tostring(row.latestBossTrainingFlags)
                end
            end
            table.insert(lines, line)
        end
    end

    table.insert(lines, "")
    table.insert(lines, "Loot:")
    local loot = self:GetRaidMemorySessionLootEntries(session, 60)
    if #loot == 0 then
        table.insert(lines, "- No loot recorded.")
    else
        for _, entry in ipairs(loot) do
            local bossText = entry.bossName and (" / " .. tostring(entry.bossName)) or ""
            table.insert(lines, "- " .. tostring(entry.playerName) .. ": " .. tostring(entry.itemName or entry.itemLink or entry.itemId or "Unknown item") .. bossText)
        end
    end

    local noLoot = self:GetRaidMemorySessionNoLootPlayers(session, 80)
    table.insert(lines, "")
    table.insert(lines, "Players without loot:")
    if #noLoot == 0 then
        table.insert(lines, "- None tracked.")
    else
        local names = {}
        for _, player in ipairs(noLoot) do
            table.insert(names, tostring(player.displayName or player.name))
        end
        table.insert(lines, "- " .. table.concat(names, ", "))
    end

    local rngRows = self.GetLootRngComparisonRows and self:GetLootRngComparisonRows(5, nil, session.raidId) or {}
    if #rngRows > 0 then
        table.insert(lines, "")
        table.insert(lines, "Loot RNG watch:")
        for _, row in ipairs(rngRows) do
            local stats = row.stats or {}
            local deltaValue = tonumber(stats.delta)
            local delta = deltaValue and ((deltaValue >= 0 and "+" or "") .. string.format("%.2f", deltaValue)) or "0.00"
            table.insert(lines, "- " .. tostring(row.itemName or row.itemId) .. ": expected " .. string.format("%.2f", stats.expectedRate or 0) .. "%, actual " .. string.format("%.2f", stats.actualRate or 0) .. "% (" .. delta .. ")")
        end
    end
    return lines
end

function Addon:PrintRaidMemorySessionExport(sessionId)
    for _, line in ipairs(self:GetRaidMemorySessionExportLines(sessionId)) do
        self:Print(line)
    end
end

function Addon:GetRaidMemoryTaggedPlayers()
    local memory = ensureMemory(self)
    local players = {}
    for key, player in pairs(memory.players or {}) do
        if player.tag then
            table.insert(players, player)
        end
    end
    table.sort(players, function(left, right)
        local leftWarn = warningTags[left.tag] and 0 or 1
        local rightWarn = warningTags[right.tag] and 0 or 1
        if leftWarn == rightWarn then
            return tostring(left.name) < tostring(right.name)
        end
        return leftWarn < rightWarn
    end)
    return players
end

function Addon:GetCurrentRaidMemoryRoster()
    local roster = self:RecordRaidMemoryRoster("ui")
    return roster
end

function Addon:GetRaidMemorySessionRoster(session)
    session = session or self:GetLastRaidMemorySession()
    if not session then
        return {}
    end

    local memory = ensureMemory(self)
    local lootByPlayer = {}
    for _, lootKey in ipairs(session.lootOrder or {}) do
        local loot = memory.lootLog[lootKey]
        if loot and isCountedEpicLootAward(self, loot) and loot.playerKey then
            lootByPlayer[loot.playerKey] = (lootByPlayer[loot.playerKey] or 0) + 1
        end
    end

    local roster = {}
    for _, key in ipairs(session.playerOrder or {}) do
        local sessionPlayer = session.players and session.players[key]
        local player = memory.players[key] or sessionPlayer
        if player then
            table.insert(roster, {
                name = key,
                shortName = shortName(key),
                classFile = (sessionPlayer and sessionPlayer.classFile) or player.classFile,
                joinedAt = sessionPlayer and sessionPlayer.joinedAt or player.firstSeenAt,
                lootCount = player.lootCount or 0,
                sessionLootCount = lootByPlayer[key] or 0,
            })
        end
    end
    return roster
end

function Addon:GetRaidMemoryPlayerLoot(playerName, limit, session)
    local _, key = self:GetRaidMemoryPlayer(playerName)
    if not key then
        return {}
    end
    local memory = ensureMemory(self)
    local loot = {}
    if not session then
        local index = ensureRaidMemoryIndex(self)
        return copyIndexedRows(index.playerLoot[key], limit)
    end

    for index = #(session.lootOrder or {}), 1, -1 do
        local entry = memory.lootLog[session.lootOrder[index]]
        if entry and isCountedEpicLootAward(self, entry) and entry.playerKey == key then
            table.insert(loot, entry)
            if limit and #loot >= limit then
                break
            end
        end
    end
    return loot
end

function Addon:GetRaidMemoryItemWinners(itemId, limit)
    itemId = tonumber(itemId)
    if not itemId then
        return {}
    end

    local index = ensureRaidMemoryIndex(self)
    local byPlayer = index.itemWinners[itemId] or {}
    local winners = {}
    for _, winner in pairs(byPlayer) do
        table.insert(winners, winner)
    end
    table.sort(winners, function(left, right)
        return (left.timestamp or 0) > (right.timestamp or 0)
    end)
    if limit and #winners > limit then
        while #winners > limit do
            table.remove(winners)
        end
    end
    return winners
end

function Addon:PrintRaidMemorySummary()
    for _, line in ipairs(self:GetRaidMemoryRosterLines(15)) do
        self:Print(line)
    end
    for _, line in ipairs(self:GetRaidMemoryLootLines(10)) do
        self:Print(line)
    end
end

function Addon:GetRaidMemoryClassColor(classFile)
    return classColors[classFile or ""] or "FFFFFF"
end
