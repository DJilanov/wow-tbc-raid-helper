local ADDON_NAME, ns = ...
local Addon = TbcRaidCoach
local Utils = Addon.Utils

local DEFAULT_FARM_ID = "bt_trash"
local DEFAULT_LOCKOUT_RUNS = 5

local FARM_PRESETS = {
    bt_trash = {
        id = DEFAULT_FARM_ID,
        raidId = "black_temple",
        name = "Black Temple Trash Farm",
        durationSeconds = 5 * 60 * 60,
        lockoutRuns = DEFAULT_LOCKOUT_RUNS,
        idealComp = {
            MAGE = 4,
            WARLOCK = 2,
            HEALER = 2,
            TANK = 2,
        },
        trackedItems = {
            [32488] = {
                itemId = 32488,
                name = "Ashtongue Talisman of Insight",
                kind = "sr",
                targetCopies = 1,
                note = "Ultra BiS trash soft-reserve target.",
            },
            [32527] = {
                itemId = 32527,
                name = "Ring of Ancient Knowledge",
                kind = "sr",
                targetCopies = 2,
                note = "Trash BoP ring; default target is two copies.",
            },
            [32897] = {
                itemId = 32897,
                name = "Mark of the Illidari",
                kind = "mark",
                note = "Tracked for flask and haste/destro potion handouts.",
            },
            [32428] = {
                itemId = 32428,
                name = "Heart of Darkness",
                kind = "heart",
                guildReservePercent = 50,
                note = "50% guild HR for warlock tank shadow-resistance sets.",
            },
        },
        itemOrder = { 32488, 32527, 32897, 32428 },
    },
}

local ROLE_LABELS = {
    MAGE = "Mages",
    WARLOCK = "Warlocks",
    HEALER = "Healers",
    TANK = "Tanks",
    FLEX = "Flex",
}

local function now()
    if GetServerTime then
        return GetServerTime()
    end
    return math.floor(GetTime and GetTime() or 0)
end

local function trim(value)
    if Utils and Utils.Trim then
        return Utils.Trim(value)
    end
    return tostring(value or ""):gsub("^%s+", ""):gsub("%s+$", "")
end

local function shortName(name)
    if Addon.GetRaidMemoryPlayerShortName then
        return Addon:GetRaidMemoryPlayerShortName(name)
    end
    name = tostring(name or "")
    return name:match("^([^-]+)") or name
end

local function normalizePlayerName(name)
    if Addon.NormalizeRaidMemoryPlayerName then
        return Addon:NormalizeRaidMemoryPlayerName(name)
    end
    name = trim(name):gsub("%s+", "")
    if name == "" then
        return nil
    end
    if name == "You" or name == "you" then
        name = UnitName and UnitName("player") or name
    end
    if not name:find("-", 1, true) then
        local realm = GetNormalizedRealmName and GetNormalizedRealmName() or nil
        realm = realm and realm ~= "" and realm or (GetRealmName and GetRealmName() or nil)
        realm = realm and tostring(realm):gsub("%s+", "") or nil
        if realm and realm ~= "" then
            name = name .. "-" .. realm
        end
    end
    local player, realm = name:match("^([^-]+)%-(.+)$")
    if player and realm then
        return player:sub(1, 1):upper() .. player:sub(2) .. "-" .. realm:gsub("%s+", "")
    end
    return name
end

local function formatDuration(seconds)
    seconds = tonumber(seconds)
    if not seconds then
        return "0s"
    end
    seconds = math.max(0, math.floor(seconds + 0.5))
    local hours = math.floor(seconds / 3600)
    local minutes = math.floor((seconds % 3600) / 60)
    local secs = seconds % 60
    if hours > 0 then
        return tostring(hours) .. "h " .. tostring(minutes) .. "m"
    elseif minutes > 0 then
        return tostring(minutes) .. "m " .. tostring(secs) .. "s"
    end
    return tostring(secs) .. "s"
end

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

local function itemIdFromValue(value)
    if type(value) == "number" then
        return value
    end
    value = tostring(value or "")
    local itemId = value:match("Hitem:(%d+)") or value:match("item:(%d+)") or value:match("(%d+)")
    if itemId then
        return tonumber(itemId)
    end

    local lowered = value:lower()
    if lowered:find("heart", 1, true) then
        return 32428
    elseif lowered:find("mark", 1, true) then
        return 32897
    elseif lowered:find("ring", 1, true) or lowered:find("ancient knowledge", 1, true) then
        return 32527
    elseif lowered:find("ashtongue", 1, true) or lowered:find("talisman", 1, true) then
        return 32488
    end
    return nil
end

local function itemLinkFromValue(value)
    return tostring(value or ""):match("(|c%x%x%x%x%x%x%x%x|Hitem:[^|]+|h%[[^%]]+%]|h|r)")
        or tostring(value or ""):match("(|Hitem:[^|]+|h%[[^%]]+%]|h)")
end

local function itemInfo(addon, farm, itemId, value)
    itemId = tonumber(itemId)
    local rule = farm and farm.trackedItems and farm.trackedItems[itemId] or nil
    local itemName = rule and rule.name or nil
    local itemLink = itemLinkFromValue(value)
    local icon
    if GetItemInfo and itemId then
        local ok, resolvedName, resolvedLink, _, _, _, _, _, _, _, resolvedIcon = pcall(GetItemInfo, itemLink or itemId)
        if ok then
            itemName = itemName or resolvedName
            itemLink = itemLink or resolvedLink
            icon = resolvedIcon
        end
    end
    if GetItemIcon and itemId then
        local ok, resolvedIcon = pcall(GetItemIcon, itemId)
        if ok and resolvedIcon then
            icon = icon or resolvedIcon
        end
    end
    if not itemName and addon.lootByItemId and addon.lootByItemId[itemId] then
        local loot = addon.lootByItemId[itemId]
        if type(loot) == "table" then
            itemName = (loot[1] and loot[1].name) or loot.name or itemName
        end
    end
    return {
        itemId = itemId,
        itemName = itemName or (itemId and ("Item " .. tostring(itemId)) or "Unknown item"),
        itemLink = itemLink,
        icon = icon,
        rule = rule,
    }
end

local function farmPreset(farmId)
    return FARM_PRESETS[farmId or DEFAULT_FARM_ID] or FARM_PRESETS[DEFAULT_FARM_ID]
end

local function ensureMemory(addon)
    addon.profile = addon.profile or {}
    addon.profile.trashFarm = addon.profile.trashFarm or {}
    local memory = addon.profile.trashFarm
    memory.sessions = memory.sessions or {}
    memory.sessionOrder = memory.sessionOrder or {}
    memory.version = memory.version or 1
    return memory
end

local function activeSession(addon)
    local memory = ensureMemory(addon)
    local id = memory.activeSessionId
    local session = id and memory.sessions[id] or nil
    if session and not session.endedAt then
        return session, memory
    end
    memory.activeSessionId = nil
    return nil, memory
end

local function sessionDuration(session, timestamp)
    if not session or not session.startedAt then
        return 0
    end
    return (session.endedAt or timestamp or now()) - session.startedAt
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
    if UnitClass then
        local _, classFile = UnitClass(unit)
        return classFile
    end
    return nil
end

local function unitGroupRole(unit)
    if not UnitGroupRolesAssigned then
        return "NONE"
    end
    local ok, role = pcall(UnitGroupRolesAssigned, unit)
    if ok and role and role ~= "" then
        return role
    end
    return "NONE"
end

local function roleBucket(addon, playerName, classFile, groupRole)
    if classFile == "MAGE" then
        return "MAGE"
    elseif classFile == "WARLOCK" then
        return "WARLOCK"
    elseif groupRole == "HEALER" or (addon.IsHealerMonitorKnownHealer and addon:IsHealerMonitorKnownHealer(playerName)) then
        return "HEALER"
    elseif groupRole == "TANK" then
        return "TANK"
    end
    return "FLEX"
end

local function collectCurrentRoster(addon)
    local roster = {}
    local seen = {}

    local function addUnit(unit, subgroup)
        local fullName = unitFullName(unit)
        local key = normalizePlayerName(fullName)
        if not key or seen[key] then
            return
        end
        local classFile = unitClassFile(unit)
        local groupRole = unitGroupRole(unit)
        seen[key] = true
        table.insert(roster, {
            playerName = key,
            displayName = shortName(key),
            classFile = classFile,
            groupRole = groupRole,
            roleBucket = roleBucket(addon, key, classFile, groupRole),
            unit = unit,
            subgroup = subgroup,
        })
    end

    if IsInRaid and IsInRaid() then
        local count = GetNumGroupMembers and GetNumGroupMembers() or 0
        for index = 1, count do
            local subgroup = GetRaidRosterInfo and select(3, GetRaidRosterInfo(index)) or nil
            addUnit("raid" .. tostring(index), subgroup)
        end
    elseif IsInGroup and IsInGroup() then
        addUnit("player")
        local count = GetNumSubgroupMembers and GetNumSubgroupMembers() or 0
        for index = 1, count do
            addUnit("party" .. tostring(index))
        end
    else
        addUnit("player")
    end

    table.sort(roster, function(left, right)
        return tostring(left.displayName or left.playerName) < tostring(right.displayName or right.playerName)
    end)
    return roster
end

local function ensureSessionShape(session)
    session.players = session.players or {}
    session.playerOrder = session.playerOrder or {}
    session.reserves = session.reserves or {}
    session.reserveOrder = session.reserveOrder or {}
    session.awards = session.awards or {}
    session.awardOrder = session.awardOrder or {}
    session.awardBySource = session.awardBySource or {}
    session.resources = session.resources or {}
    session.resources.marks = session.resources.marks or {}
    session.resources.hearts = session.resources.hearts or { total = 0, guild = 0, raid = 0 }
    session.resources.hearts.total = session.resources.hearts.total or 0
    session.resources.hearts.guild = session.resources.hearts.guild or 0
    session.resources.hearts.raid = session.resources.hearts.raid or 0
    session.drops = session.drops or {}
    session.dropOrder = session.dropOrder or {}
    session.seenLootMessages = session.seenLootMessages or {}
    return session
end

local function settleAttendance(session, timestamp)
    session = ensureSessionShape(session)
    timestamp = timestamp or now()
    for _, player in pairs(session.players or {}) do
        if player.present and player.lastSeenAt then
            local delta = math.max(0, timestamp - player.lastSeenAt)
            player.attendanceSeconds = (player.attendanceSeconds or 0) + delta
        end
        player.present = false
    end
end

local function ensureSessionPlayer(session, entry)
    session = ensureSessionShape(session)
    local playerName = entry and entry.playerName and normalizePlayerName(entry.playerName)
    if not playerName then
        return nil
    end
    local player = session.players[playerName]
    if not player then
        player = {
            playerName = playerName,
            displayName = entry.displayName or shortName(playerName),
            classFile = entry.classFile,
            groupRole = entry.groupRole,
            roleBucket = entry.roleBucket,
            firstSeenAt = now(),
            runsPresent = 0,
            lootWins = 0,
            srWins = 0,
            marksReceived = 0,
            heartsReceived = 0,
            attendanceSeconds = 0,
        }
        session.players[playerName] = player
        table.insert(session.playerOrder, playerName)
    end
    player.displayName = entry.displayName or player.displayName or shortName(playerName)
    player.classFile = entry.classFile or player.classFile
    player.groupRole = entry.groupRole or player.groupRole
    player.roleBucket = entry.roleBucket or player.roleBucket
    return player
end

local function createSession(addon, farmId)
    local memory = ensureMemory(addon)
    local farm = farmPreset(farmId)
    local timestamp = now()
    local id = "trashfarm:" .. tostring(timestamp) .. ":" .. tostring(#memory.sessionOrder + 1)
    local session = ensureSessionShape({
        id = id,
        farmId = farm.id,
        raidId = farm.raidId,
        name = farm.name,
        startedAt = timestamp,
        runCount = 0,
        farmVersion = 1,
    })
    memory.sessions[id] = session
    table.insert(memory.sessionOrder, id)
    memory.activeSessionId = id
    return session, memory
end

local function reserveKey(playerName, itemId)
    return tostring(normalizePlayerName(playerName) or "") .. ":" .. tostring(tonumber(itemId) or 0)
end

local function reserveStatus(session, reserve)
    if not session or not reserve then
        return "unknown", "No reserve data."
    end
    local target = math.max(1, tonumber(reserve.targetCopies) or 1)
    local wins = tonumber(reserve.wins) or 0
    if wins >= target then
        return "complete", "Complete " .. tostring(wins) .. "/" .. tostring(target) .. "."
    end

    local otherWaiting = false
    for _, key in ipairs(session.reserveOrder or {}) do
        local other = session.reserves and session.reserves[key] or nil
        if other and other.itemId == reserve.itemId and other.playerName ~= reserve.playerName then
            if (tonumber(other.wins) or 0) <= 0 then
                otherWaiting = true
                break
            end
        end
    end

    local lockedUntilRun = tonumber(reserve.lockedUntilRun)
    if otherWaiting and lockedUntilRun and (tonumber(session.runCount) or 0) <= lockedUntilRun then
        return "locked", "Locked until after run " .. tostring(lockedUntilRun) .. " or until other SRs win first."
    end
    return "eligible", "Eligible now."
end

local function statusState(status)
    if status == "locked" then
        return "danger"
    elseif status == "eligible" then
        return "selected"
    elseif status == "complete" then
        return "expanded"
    end
    return "muted"
end

local function addRow(rows, label, detail, state, routeId, params, extra)
    local row = {
        label = label,
        detail = detail,
        state = state or "muted",
        routeId = routeId,
        params = params,
    }
    for key, value in pairs(extra or {}) do
        row[key] = value
    end
    table.insert(rows, row)
end

local function findRecentAward(session, itemId, playerName, timestamp)
    itemId = tonumber(itemId)
    playerName = normalizePlayerName(playerName)
    timestamp = timestamp or now()
    if not itemId or not playerName then
        return nil
    end
    for _, key in ipairs(session.awardOrder or {}) do
        local award = session.awards and session.awards[key] or nil
        if award and award.itemId == itemId and normalizePlayerName(award.playerName) == playerName then
            if math.abs((award.timestamp or timestamp) - timestamp) <= 20 then
                return award
            end
        end
    end
    return nil
end

local function reserveCountsByItem(session, itemId)
    local counts = { total = 0, eligible = 0, locked = 0, complete = 0 }
    local names = {}
    for _, key in ipairs(session.reserveOrder or {}) do
        local reserve = session.reserves and session.reserves[key] or nil
        if reserve and reserve.itemId == itemId then
            counts.total = counts.total + 1
            local status = reserveStatus(session, reserve)
            counts[status] = (counts[status] or 0) + 1
            if status == "eligible" and #names < 5 then
                table.insert(names, shortName(reserve.playerName) .. " " .. tostring(reserve.wins or 0) .. "/" .. tostring(reserve.targetCopies or 1))
            end
        end
    end
    return counts, names
end

local function compCounts(session)
    local counts = { MAGE = 0, WARLOCK = 0, HEALER = 0, TANK = 0, FLEX = 0 }
    for _, key in ipairs(session.playerOrder or {}) do
        local player = session.players and session.players[key] or nil
        if player and player.present then
            local bucket = player.roleBucket or "FLEX"
            counts[bucket] = (counts[bucket] or 0) + 1
        end
    end
    return counts
end

local function heartNextBucket(session)
    local hearts = session and session.resources and session.resources.hearts or {}
    local guild = tonumber(hearts.guild) or 0
    local raid = tonumber(hearts.raid) or 0
    if guild <= raid then
        return "guild"
    end
    return "raid"
end

local function heartSplitText(session)
    local hearts = session and session.resources and session.resources.hearts or {}
    local total = tonumber(hearts.total) or 0
    local guild = tonumber(hearts.guild) or 0
    local raid = tonumber(hearts.raid) or 0
    local share = total > 0 and math.floor((guild / total) * 100 + 0.5) or 0
    return "Guild HR " .. tostring(guild) .. " / raid " .. tostring(raid) .. " / total " .. tostring(total) .. " / guild share " .. tostring(share) .. "% / next " .. heartNextBucket(session)
end

local function topMarkText(session)
    local marks = session and session.resources and session.resources.marks or {}
    local total = 0
    local rows = {}
    for playerName, count in pairs(marks) do
        count = tonumber(count) or 0
        total = total + count
        table.insert(rows, { playerName = playerName, count = count })
    end
    table.sort(rows, function(left, right)
        if left.count == right.count then
            return tostring(left.playerName) < tostring(right.playerName)
        end
        return left.count > right.count
    end)
    local top = {}
    for index, row in ipairs(rows) do
        if index > 5 then
            break
        end
        table.insert(top, shortName(row.playerName) .. " x" .. tostring(row.count))
    end
    return tostring(total) .. " tracked" .. (#top > 0 and (" / " .. table.concat(top, ", ")) or "")
end

local function playerReserveSummary(session, playerName)
    local parts = {}
    for _, key in ipairs(session.reserveOrder or {}) do
        local reserve = session.reserves and session.reserves[key] or nil
        if reserve and reserve.playerName == playerName then
            local info = itemInfo(Addon, farmPreset(session.farmId), reserve.itemId)
            local status = reserveStatus(session, reserve)
            table.insert(parts, tostring(info.itemName) .. " " .. tostring(reserve.wins or 0) .. "/" .. tostring(reserve.targetCopies or 1) .. " " .. status)
        end
    end
    return #parts > 0 and table.concat(parts, " / ") or "No SR recorded."
end

local function priorityRows(session, rows, limit)
    local candidates = {}
    local maxRuns = tonumber(session.runCount) or 0
    for _, key in ipairs(session.playerOrder or {}) do
        local player = session.players and session.players[key] or nil
        if player then
            local pending = 0
            local locked = 0
            for _, reserveKeyValue in ipairs(session.reserveOrder or {}) do
                local reserve = session.reserves and session.reserves[reserveKeyValue] or nil
                if reserve and reserve.playerName == key then
                    local status = reserveStatus(session, reserve)
                    if status == "eligible" then
                        pending = pending + 1
                    elseif status == "locked" then
                        locked = locked + 1
                    end
                end
            end
            local attendanceDebt = math.max(0, maxRuns - (tonumber(player.runsPresent) or 0))
            local score = pending * 60 + attendanceDebt * 12 - (tonumber(player.srWins) or 0) * 25 - locked * 20
            if pending > 0 or attendanceDebt > 0 then
                table.insert(candidates, {
                    player = player,
                    score = score,
                    pending = pending,
                    locked = locked,
                    attendanceDebt = attendanceDebt,
                })
            end
        end
    end
    table.sort(candidates, function(left, right)
        if left.score == right.score then
            return tostring(left.player.displayName or left.player.playerName) < tostring(right.player.displayName or right.player.playerName)
        end
        return left.score > right.score
    end)
    local added = 0
    for _, candidate in ipairs(candidates) do
        if added >= (limit or 8) then
            break
        end
        local player = candidate.player
        local state = candidate.pending > 0 and "selected" or "expanded"
        addRow(
            rows,
            "Priority: " .. shortName(player.playerName),
            "SR eligible " .. tostring(candidate.pending) .. " / locked " .. tostring(candidate.locked) .. " / runs " .. tostring(player.runsPresent or 0) .. "/" .. tostring(maxRuns) .. " / " .. playerReserveSummary(session, player.playerName),
            state,
            "memory.player",
            { playerName = player.playerName }
        )
        added = added + 1
    end
end

function Addon:GetTrashFarmPreset(farmId)
    return farmPreset(farmId)
end

function Addon:GetTrashFarmMemory()
    return ensureMemory(self)
end

function Addon:GetActiveTrashFarmSession()
    return activeSession(self)
end

function Addon:StartTrashFarm(farmId)
    local existing = activeSession(self)
    if existing then
        return false, "Trash farm already active: " .. tostring(existing.name or existing.id) .. "."
    end
    local session = createSession(self, farmId)
    self:ScanTrashFarmRoster("start")
    return true, "Started " .. tostring(session.name or "trash farm") .. "."
end

function Addon:EnsureActiveTrashFarmSession(farmId)
    local session = activeSession(self)
    if session then
        return session
    end
    session = createSession(self, farmId)
    self:ScanTrashFarmRoster("auto start")
    return session
end

function Addon:EndTrashFarm()
    local session, memory = activeSession(self)
    if not session then
        return false, "No active trash farm session."
    end
    local timestamp = now()
    settleAttendance(session, timestamp)
    session.endedAt = timestamp
    memory.activeSessionId = nil
    return true, "Ended " .. tostring(session.name or "trash farm") .. " after " .. formatDuration(sessionDuration(session, timestamp)) .. "."
end

function Addon:ScanTrashFarmRoster(reason)
    local session = activeSession(self)
    if not session then
        return false, "No active trash farm session."
    end
    local timestamp = now()
    settleAttendance(session, timestamp)
    local roster = collectCurrentRoster(self)
    for _, entry in ipairs(roster) do
        local player = ensureSessionPlayer(session, entry)
        if player then
            player.present = true
            player.lastSeenAt = timestamp
            player.lastScanReason = reason or "scan"
        end
    end
    session.lastRosterScanAt = timestamp
    session.lastRosterCount = #roster
    return true, "Trash farm roster scanned: " .. tostring(#roster) .. " player(s)."
end

function Addon:CompleteTrashFarmRun()
    local session = self:EnsureActiveTrashFarmSession(DEFAULT_FARM_ID)
    self:ScanTrashFarmRoster("run complete")
    session.runCount = (tonumber(session.runCount) or 0) + 1
    for _, key in ipairs(session.playerOrder or {}) do
        local player = session.players and session.players[key] or nil
        if player and player.present then
            player.runsPresent = (tonumber(player.runsPresent) or 0) + 1
        end
    end
    return true, "Trash farm run " .. tostring(session.runCount) .. " recorded."
end

function Addon:SetTrashFarmReserve(playerName, itemValue, targetCopies, note)
    local session = self:EnsureActiveTrashFarmSession(DEFAULT_FARM_ID)
    local itemId = itemIdFromValue(itemValue)
    if not itemId then
        return false, "Could not read the SR item. Use an item link, item ID, ring, talisman, mark, or heart."
    end
    local farm = farmPreset(session.farmId)
    local info = itemInfo(self, farm, itemId, itemValue)
    if not info.rule or info.rule.kind ~= "sr" then
        return false, tostring(info.itemName) .. " is not a trash-farm SR item."
    end
    local playerKey = normalizePlayerName(playerName)
    if not playerKey then
        return false, "Missing player name."
    end
    ensureSessionPlayer(session, { playerName = playerKey, displayName = shortName(playerKey) })
    local key = reserveKey(playerKey, itemId)
    local reserve = session.reserves[key]
    if not reserve then
        reserve = {
            key = key,
            playerName = playerKey,
            itemId = itemId,
            itemName = info.itemName,
            itemLink = info.itemLink,
            targetCopies = tonumber(targetCopies) or info.rule.targetCopies or 1,
            wins = 0,
            createdAt = now(),
            note = note,
        }
        session.reserves[key] = reserve
        table.insert(session.reserveOrder, key)
    else
        reserve.targetCopies = tonumber(targetCopies) or reserve.targetCopies or info.rule.targetCopies or 1
        reserve.itemName = info.itemName or reserve.itemName
        reserve.itemLink = info.itemLink or reserve.itemLink
        reserve.note = note or reserve.note
        reserve.updatedAt = now()
    end
    return true, shortName(playerKey) .. " SR saved for " .. tostring(info.itemName) .. " x" .. tostring(reserve.targetCopies) .. "."
end

function Addon:ClearTrashFarmReserve(playerName, itemValue)
    local session = activeSession(self)
    if not session then
        return false, "No active trash farm session."
    end
    local itemId = itemIdFromValue(itemValue)
    local playerKey = normalizePlayerName(playerName)
    if not itemId or not playerKey then
        return false, "Use /coach trashfarm clearsr <player> <item>."
    end
    local key = reserveKey(playerKey, itemId)
    if not session.reserves[key] then
        return false, "No matching trash-farm SR found."
    end
    session.reserves[key] = nil
    for index = #session.reserveOrder, 1, -1 do
        if session.reserveOrder[index] == key then
            table.remove(session.reserveOrder, index)
        end
    end
    return true, "Trash-farm SR cleared for " .. shortName(playerKey) .. "."
end

function Addon:RecordTrashFarmMark(playerName, count, source)
    local session = self:EnsureActiveTrashFarmSession(DEFAULT_FARM_ID)
    local playerKey = normalizePlayerName(playerName)
    if not playerKey then
        return false, "Missing player for mark tracking."
    end
    count = math.max(1, tonumber(count) or 1)
    local player = ensureSessionPlayer(session, { playerName = playerKey, displayName = shortName(playerKey) })
    session.resources.marks[playerKey] = (tonumber(session.resources.marks[playerKey]) or 0) + count
    if player then
        player.marksReceived = (tonumber(player.marksReceived) or 0) + count
    end
    session.resources.markTotal = (tonumber(session.resources.markTotal) or 0) + count
    return true, "Tracked " .. tostring(count) .. " Mark of the Illidari for " .. shortName(playerKey) .. "."
end

function Addon:RecordTrashFarmHeart(bucket, playerName, count, source)
    local session = self:EnsureActiveTrashFarmSession(DEFAULT_FARM_ID)
    bucket = tostring(bucket or "auto"):lower()
    if bucket == "hr" or bucket == "guildbank" then
        bucket = "guild"
    elseif bucket == "free" or bucket == "player" then
        bucket = "raid"
    elseif bucket == "auto" or bucket == "" then
        bucket = heartNextBucket(session)
    end
    if bucket ~= "guild" and bucket ~= "raid" then
        return false, "Heart bucket must be guild, raid, or auto."
    end
    count = math.max(1, tonumber(count) or 1)
    session.resources.hearts.total = (tonumber(session.resources.hearts.total) or 0) + count
    session.resources.hearts[bucket] = (tonumber(session.resources.hearts[bucket]) or 0) + count
    local playerKey = normalizePlayerName(playerName)
    if playerKey then
        local player = ensureSessionPlayer(session, { playerName = playerKey, displayName = shortName(playerKey) })
        if player then
            player.heartsReceived = (tonumber(player.heartsReceived) or 0) + count
        end
    end
    return true, "Tracked " .. tostring(count) .. " Heart of Darkness for " .. bucket .. "."
end

function Addon:RecordTrashFarmAward(itemValue, playerName, source, note, details)
    local session = self:EnsureActiveTrashFarmSession(DEFAULT_FARM_ID)
    local itemId = itemIdFromValue(itemValue)
    local playerKey = normalizePlayerName(playerName)
    if not itemId or not playerKey then
        return false, "Use /coach trashfarm award <player> <item>."
    end
    session = ensureSessionShape(session)
    details = details or {}
    if details.sourceKey and session.awardBySource[details.sourceKey] then
        return false, "Trash-farm award already tracked."
    end
    local timestamp = tonumber(details.timestamp) or now()
    local recent = source ~= "manual" and findRecentAward(session, itemId, playerKey, timestamp) or nil
    if recent then
        return false, "Trash-farm award already tracked recently."
    end

    local farm = farmPreset(session.farmId)
    local info = itemInfo(self, farm, itemId, itemValue)
    local key = "award:" .. tostring(timestamp) .. ":" .. tostring(#session.awardOrder + 1)
    local award = {
        key = key,
        itemId = itemId,
        itemName = info.itemName,
        itemLink = info.itemLink,
        playerName = playerKey,
        timestamp = timestamp,
        runCount = tonumber(session.runCount) or 0,
        source = source or "manual",
        note = note,
        sourceKey = details.sourceKey,
    }
    session.awards[key] = award
    table.insert(session.awardOrder, key)
    if details.sourceKey then
        session.awardBySource[details.sourceKey] = key
    end

    local player = ensureSessionPlayer(session, { playerName = playerKey, displayName = shortName(playerKey) })
    if player then
        player.lootWins = (tonumber(player.lootWins) or 0) + 1
        player.lastLootAt = timestamp
    end

    local rule = info.rule
    if rule and rule.kind == "sr" then
        local srKey = reserveKey(playerKey, itemId)
        local reserve = session.reserves[srKey]
        if reserve then
            reserve.wins = (tonumber(reserve.wins) or 0) + 1
            reserve.lastWonRun = tonumber(session.runCount) or 0
            reserve.lockedUntilRun = (tonumber(session.runCount) or 0) + (farm.lockoutRuns or DEFAULT_LOCKOUT_RUNS)
            reserve.lastAwardAt = timestamp
            if player then
                player.srWins = (tonumber(player.srWins) or 0) + 1
            end
        else
            award.noReserve = true
        end
    elseif rule and rule.kind == "mark" then
        self:RecordTrashFarmMark(playerKey, 1, source)
    elseif rule and rule.kind == "heart" then
        award.needsHeartBucket = true
    end

    if self.RecordOfficerChangelog then
        self:RecordOfficerChangelog("Trash farm award", shortName(playerKey) .. " -> " .. tostring(info.itemName), "tools.trashfarm", nil, "expanded")
    end
    return true, "Trash-farm award tracked: " .. shortName(playerKey) .. " -> " .. tostring(info.itemName) .. "."
end

function Addon:RecordTrashFarmDrop(itemValue, playerName, source, message, entry)
    local session = activeSession(self)
    if not session then
        return false
    end
    local itemId = itemIdFromValue(itemValue)
    if not itemId then
        return false
    end
    local farm = farmPreset(session.farmId)
    local info = itemInfo(self, farm, itemId, itemValue)
    if not info.rule then
        return false
    end
    local timestamp = now()
    local messageKey = message and ("lootmsg:" .. tostring(message)) or nil
    local sourceKey = message and (messageKey .. ":" .. tostring(math.floor(timestamp / 3))) or nil
    local lastSeenMessageAt = messageKey and tonumber(session.seenLootMessages[messageKey]) or nil
    if lastSeenMessageAt and timestamp - lastSeenMessageAt <= 2 then
        return false
    end
    if messageKey then
        session.seenLootMessages[messageKey] = timestamp
    end

    local playerKey = normalizePlayerName(playerName)
    if info.rule.kind == "mark" and playerKey then
        return self:RecordTrashFarmMark(playerKey, 1, source or "loot_chat")
    elseif info.rule.kind == "sr" and playerKey then
        return self:RecordTrashFarmAward(itemValue, playerKey, source or "loot_chat", "Tracked from loot chat.", {
            sourceKey = sourceKey,
            timestamp = entry and entry.timestamp,
        })
    end

    local key = "drop:" .. tostring(timestamp) .. ":" .. tostring(#session.dropOrder + 1)
    session.drops[key] = {
        key = key,
        itemId = itemId,
        itemName = info.itemName,
        itemLink = info.itemLink,
        playerName = playerKey,
        source = source or "loot_chat",
        timestamp = timestamp,
        message = message,
    }
    table.insert(session.dropOrder, key)
    return true, "Trash-farm drop seen: " .. tostring(info.itemName) .. "."
end

function Addon:RecordTrashFarmLootChat(message, entry)
    local session = activeSession(self)
    if not session then
        return false
    end
    local itemId = entry and (tonumber(entry.itemId) or itemIdFromValue(entry.itemLink)) or itemIdFromValue(message)
    if not itemId then
        return false
    end
    local farm = farmPreset(session.farmId)
    local rule = farm.trackedItems and farm.trackedItems[itemId] or nil
    if not rule then
        return false
    end
    local playerName = entry and entry.playerName or nil
    if not playerName then
        local itemLink = itemLinkFromValue(message)
        local normalized = tostring(message or "")
        if itemLink then
            local escaped = itemLink:gsub("([%(%)%.%%%+%-%*%?%[%]%^%$])", "%%%1")
            normalized = normalized:gsub(escaped, "ITEM", 1)
        end
        playerName = normalized:match("^(.+) receives .-: ITEM")
            or normalized:match("^(.+) won: ITEM")
            or normalized:match("ITEM was awarded to%s+([^%.]+)")
        if normalized:find("^You receive", 1, false) or normalized:find("^You won", 1, false) then
            playerName = UnitName and UnitName("player") or playerName
        end
        playerName = playerName and trim(playerName:gsub("%s+for%s+.-$", ""))
    end
    return self:RecordTrashFarmDrop(entry and (entry.itemLink or entry.itemId) or message, playerName, entry and entry.source or "loot_chat", message, entry)
end

function Addon:RecordTrashFarmGargulAward(entry)
    local session = activeSession(self)
    if not session or not entry then
        return false
    end
    local itemId = tonumber(entry.itemId) or itemIdFromValue(entry.itemLink)
    local farm = farmPreset(session.farmId)
    if not itemId or not farm.trackedItems[itemId] then
        return false
    end
    local sourceKey = entry.gargulChecksum and ("gargul:" .. tostring(entry.gargulChecksum)) or (entry.key and ("raidmemory:" .. tostring(entry.key)) or nil)
    return self:RecordTrashFarmAward(entry.itemLink or entry.itemId, entry.playerName, entry.source or "gargul_award", "Tracked from Gargul award.", {
        sourceKey = sourceKey,
        timestamp = entry.timestamp,
    })
end

function Addon:GetTrashFarmRows(limit)
    local rows = {}
    local session = activeSession(self)
    local memory = ensureMemory(self)
    if not session and #memory.sessionOrder > 0 then
        session = memory.sessions[memory.sessionOrder[#memory.sessionOrder]]
    end

    if not session then
        addRow(rows, "BT trash farm not started", "Use Start BT or /coach trashfarm start. The tool tracks SR lockouts, marks, Heart HR split, comp, and run attendance.", "selected")
        addRow(rows, "Default rules", "4 mages, 2 warlocks, 2 healers, 2 tanks. SR winners cannot roll again for 5 runs unless everyone else on that item has won.", "expanded")
        addRow(rows, "Tracked drops", "32488 Ashtongue Talisman, 32527 Ring, 32897 Mark, 32428 Heart of Darkness.", "muted")
        return rows
    end

    ensureSessionShape(session)
    local farm = farmPreset(session.farmId)
    local active = not session.endedAt
    local rosterCount = 0
    for _, key in ipairs(session.playerOrder or {}) do
        local player = session.players and session.players[key] or nil
        if player and player.present then
            rosterCount = rosterCount + 1
        end
    end
    addRow(
        rows,
        tostring(session.name or farm.name),
        (active and "Active" or "Ended") .. " / runs " .. tostring(session.runCount or 0) .. " / roster " .. tostring(rosterCount) .. " / duration " .. formatDuration(sessionDuration(session)) .. " / started " .. formatDate(session.startedAt),
        active and "selected" or "expanded"
    )

    local counts = compCounts(session)
    for _, bucket in ipairs({ "MAGE", "WARLOCK", "HEALER", "TANK" }) do
        local want = farm.idealComp[bucket] or 0
        local have = counts[bucket] or 0
        local missing = math.max(0, want - have)
        addRow(
            rows,
            "Comp: " .. tostring(ROLE_LABELS[bucket] or bucket) .. " " .. tostring(have) .. "/" .. tostring(want),
            missing > 0 and ("Need " .. tostring(missing) .. " more for the ideal first-pull farm comp.") or "Covered for the ideal first-pull farm comp.",
            missing > 0 and "danger" or "expanded"
        )
    end

    addRow(rows, "Heart split", heartSplitText(session), "selected", nil, nil, { itemId = 32428, itemName = "Heart of Darkness" })
    addRow(rows, "Marks", topMarkText(session), "expanded", nil, nil, { itemId = 32897, itemName = "Mark of the Illidari" })

    for _, itemId in ipairs({ 32488, 32527 }) do
        local info = itemInfo(self, farm, itemId)
        local countsForItem, names = reserveCountsByItem(session, itemId)
        addRow(
            rows,
            "SR: " .. tostring(info.itemName),
            "Total " .. tostring(countsForItem.total) .. " / eligible " .. tostring(countsForItem.eligible) .. " / locked " .. tostring(countsForItem.locked) .. " / complete " .. tostring(countsForItem.complete) .. (#names > 0 and (" / next " .. table.concat(names, ", ")) or ""),
            countsForItem.eligible > 0 and "selected" or (countsForItem.locked > 0 and "danger" or "muted"),
            "tools.whoneeds",
            { itemId = itemId },
            { itemId = itemId, itemName = info.itemName, itemLink = info.itemLink, icon = info.icon }
        )
    end

    for _, key in ipairs(session.reserveOrder or {}) do
        local reserve = session.reserves and session.reserves[key] or nil
        if reserve then
            local info = itemInfo(self, farm, reserve.itemId, reserve.itemLink)
            local status, detail = reserveStatus(session, reserve)
            local player = session.players and session.players[reserve.playerName] or nil
            local runs = player and player.runsPresent or 0
            addRow(
                rows,
                shortName(reserve.playerName) .. " - " .. tostring(info.itemName) .. " " .. tostring(reserve.wins or 0) .. "/" .. tostring(reserve.targetCopies or 1),
                string.upper(status) .. " / " .. detail .. " / present " .. tostring(runs) .. "/" .. tostring(session.runCount or 0) .. " run(s).",
                statusState(status),
                "memory.player",
                { playerName = reserve.playerName }
            )
        end
    end

    priorityRows(session, rows, 8)

    local awardStart = math.max(1, #(session.awardOrder or {}) - 7)
    for index = #(session.awardOrder or {}), awardStart, -1 do
        local key = session.awardOrder[index]
        local award = session.awards and session.awards[key] or nil
        if award then
            local state = award.noReserve and "danger" or "expanded"
            addRow(
                rows,
                "Award: " .. shortName(award.playerName) .. " - " .. tostring(award.itemName or award.itemId),
                "Run " .. tostring(award.runCount or 0) .. " / " .. tostring(award.source or "manual") .. (award.noReserve and " / no SR recorded" or ""),
                state,
                "memory.player",
                { playerName = award.playerName }
            )
        end
    end

    local dropStart = math.max(1, #(session.dropOrder or {}) - 5)
    for index = #(session.dropOrder or {}), dropStart, -1 do
        local key = session.dropOrder[index]
        local drop = session.drops and session.drops[key] or nil
        if drop then
            addRow(
                rows,
                "Drop seen: " .. tostring(drop.itemName or drop.itemId),
                (drop.playerName and ("Looted by " .. shortName(drop.playerName) .. " / ") or "") .. "Use award, mark, or heart command if this needs officer accounting.",
                "muted",
                nil,
                nil,
                { itemId = drop.itemId, itemName = drop.itemName, itemLink = drop.itemLink }
            )
        end
    end

    limit = tonumber(limit) or 120
    while #rows > limit do
        table.remove(rows)
    end
    return rows
end

function Addon:GetTrashFarmExportLines()
    local lines = {}
    local session = activeSession(self)
    if not session then
        return { "No active trash farm session." }
    end
    local farm = farmPreset(session.farmId)
    table.insert(lines, "**" .. tostring(session.name or farm.name) .. "**")
    table.insert(lines, "Runs: " .. tostring(session.runCount or 0) .. " / Duration: " .. formatDuration(sessionDuration(session)) .. " / Started: " .. formatDate(session.startedAt))
    local counts = compCounts(session)
    table.insert(lines, "Comp: mage " .. tostring(counts.MAGE or 0) .. "/4, lock " .. tostring(counts.WARLOCK or 0) .. "/2, healer " .. tostring(counts.HEALER or 0) .. "/2, tank " .. tostring(counts.TANK or 0) .. "/2")
    table.insert(lines, "Hearts: " .. heartSplitText(session))
    table.insert(lines, "Marks: " .. topMarkText(session))
    for _, itemId in ipairs({ 32488, 32527 }) do
        local info = itemInfo(self, farm, itemId)
        local countsForItem, names = reserveCountsByItem(session, itemId)
        table.insert(lines, tostring(info.itemName) .. ": eligible " .. tostring(countsForItem.eligible) .. ", locked " .. tostring(countsForItem.locked) .. ", complete " .. tostring(countsForItem.complete) .. (#names > 0 and (" / next " .. table.concat(names, ", ")) or ""))
    end
    for _, key in ipairs(session.reserveOrder or {}) do
        local reserve = session.reserves and session.reserves[key] or nil
        if reserve then
            local status, detail = reserveStatus(session, reserve)
            table.insert(lines, "- " .. shortName(reserve.playerName) .. " " .. tostring(reserve.itemName or reserve.itemId) .. " " .. tostring(reserve.wins or 0) .. "/" .. tostring(reserve.targetCopies or 1) .. " " .. status .. " (" .. detail .. ")")
        end
    end
    return lines
end

function Addon:PrintTrashFarmExport()
    for _, line in ipairs(self:GetTrashFarmExportLines()) do
        self:Print(line)
    end
    return true, "Trash farm export printed."
end
