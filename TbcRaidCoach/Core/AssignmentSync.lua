local ADDON_NAME, ns = ...
local Addon = TbcRaidCoach
local Utils = Addon.Utils

local function escape(value)
    value = tostring(value or "")
    return value:gsub("([^A-Za-z0-9_%-%.])", function(char)
        return string.format("%%%02X", string.byte(char))
    end)
end

local function unescape(value)
    value = tostring(value or "")
    return value:gsub("%%(%x%x)", function(hex)
        return string.char(tonumber(hex, 16))
    end)
end

local function shortName(name)
    name = tostring(name or "")
    return name:match("^([^-]+)") or name
end

local function encodeKV(kind, values)
    local parts = { kind }
    for key, value in pairs(values or {}) do
        table.insert(parts, key .. "=" .. escape(value))
    end
    return table.concat(parts, ";")
end

local function decodeKV(message)
    local values = {}
    local kind = nil
    local first = true

    for part in tostring(message or ""):gmatch("[^;]+") do
        if first then
            kind = part
            first = false
        else
            local key, value = part:match("^([^=]+)=(.*)$")
            if key then
                values[key] = unescape(value)
            end
        end
    end

    return kind, values
end

local function isTrustedTimerSender(sender)
    if not sender or sender == "" then
        return false
    end
    local wanted = shortName(sender)
    if UnitName and shortName(UnitName("player")) == wanted then
        return true
    end
    if not GetNumGroupMembers then
        return false
    end
    local prefix = IsInRaid and IsInRaid() and "raid" or "party"
    local count = GetNumGroupMembers() or 0
    if prefix == "party" and count > 0 then
        count = count - 1
    end
    for index = 1, count do
        local unit = prefix .. tostring(index)
        local name = UnitName and UnitName(unit) or nil
        if name and shortName(name) == wanted then
            if UnitIsGroupLeader and UnitIsGroupLeader(unit) then
                return true
            end
            if UnitIsGroupAssistant and UnitIsGroupAssistant(unit) then
                return true
            end
            return false
        end
    end
    return false
end

local function stableHash(value)
    value = tostring(value or "")
    local total = 0
    for index = 1, #value do
        total = (total + string.byte(value, index) * index) % 9973
    end
    return total
end

local function selfShortName()
    return UnitName and shortName(UnitName("player")) or "Player"
end

local function groupSize()
    if GetNumGroupMembers then
        return GetNumGroupMembers() or 0
    end
    return 0
end

local function isPlayerLeader()
    return UnitIsGroupLeader and UnitIsGroupLeader("player") == true
end

local function isPlayerAssistant()
    return UnitIsGroupAssistant and UnitIsGroupAssistant("player") == true
end

local function ensureTimerSyncState(addon)
    addon.timerSyncState = addon.timerSyncState or {
        lastRequestAt = 0,
        snapshotCooldowns = {},
        quorum = {},
        events = {},
    }
    addon.timerSyncState.snapshotCooldowns = addon.timerSyncState.snapshotCooldowns or {}
    addon.timerSyncState.quorum = addon.timerSyncState.quorum or {}
    addon.timerSyncState.events = addon.timerSyncState.events or {}
    return addon.timerSyncState
end

local function ensureItemCacheSyncState(addon)
    addon.itemCacheSyncState = addon.itemCacheSyncState or {
        lastRequestAt = 0,
        responseCooldowns = {},
    }
    addon.itemCacheSyncState.responseCooldowns = addon.itemCacheSyncState.responseCooldowns or {}
    return addon.itemCacheSyncState
end

local function parseItemCacheIds(value, limit)
    local ids, seen = {}, {}
    limit = tonumber(limit) or 40
    for token in tostring(value or ""):gmatch("%d+") do
        local itemId = tonumber(token)
        if itemId and not seen[itemId] then
            seen[itemId] = true
            table.insert(ids, itemId)
            if #ids >= limit then
                break
            end
        end
    end
    return ids
end

local function recordTimerSyncEvent(addon, label, detail, state)
    local store = ensureTimerSyncState(addon)
    table.insert(store.events, 1, {
        label = label,
        detail = detail,
        state = state or "expanded",
        at = GetTime and GetTime() or 0,
    })
    while #store.events > 30 do
        table.remove(store.events)
    end
end

local function shouldAnswerTimerSyncRequest(addon, sender, encounterId)
    if addon:GetSetting("timerSync") == false or not sender or sender == "" then
        return false
    end
    if shortName(sender) == selfShortName() then
        return false
    end
    if not addon.GetActiveEncounterTimers then
        return false
    end
    local encounter = addon.GetActiveEncounter and addon:GetActiveEncounter() or nil
    if encounterId and encounterId ~= "" and encounter and encounter.id ~= encounterId then
        return false
    end
    if not encounter then
        return false
    end

    local store = ensureTimerSyncState(addon)
    local now = GetTime and GetTime() or 0
    local cooldownKey = tostring(sender) .. ":" .. tostring(encounter.id)
    if now - (store.snapshotCooldowns[cooldownKey] or 0) < 8 then
        return false
    end

    local size = groupSize()
    if isPlayerLeader() and size >= 6 then
        recordTimerSyncEvent(addon, "Sync skipped", "Raid leader was spared; distributed helper clients can answer " .. shortName(sender) .. ".", "muted")
        return false
    end

    local score = stableHash(selfShortName() .. ":" .. tostring(sender) .. ":" .. tostring(encounter.id)) % 10
    local allowed
    if size <= 5 then
        allowed = score <= 5
    elseif isPlayerAssistant() then
        allowed = score <= 2
    else
        allowed = score <= 1
    end
    if allowed then
        store.snapshotCooldowns[cooldownKey] = now
    end
    return allowed
end

local function shouldAnswerItemCacheRequest(addon, sender, ids)
    if not sender or sender == "" or not ids or #ids == 0 then
        return false
    end
    if shortName(sender) == selfShortName() then
        return false
    end
    if not addon.GetItemCacheSyncEntries then
        return false
    end
    local store = ensureItemCacheSyncState(addon)
    local now = GetTime and GetTime() or 0
    local key = tostring(shortName(sender)) .. ":" .. table.concat(ids, ",")
    if now - (store.responseCooldowns[key] or 0) < 8 then
        return false
    end
    local size = groupSize()
    local score = stableHash(selfShortName() .. ":" .. key) % 10
    local allowed
    if size <= 5 then
        allowed = true
    elseif isPlayerLeader() or isPlayerAssistant() then
        allowed = score <= 7
    else
        allowed = score <= 3
    end
    if allowed then
        store.responseCooldowns[key] = now
    end
    return allowed
end

local function timerQuorumKey(values)
    return table.concat({
        tostring(values.encounter or ""),
        tostring(values.spec or ""),
        tostring(values.ability or ""),
        tostring(values.label or ""),
    }, ":")
end

local function defaultGroupCommChannel()
    return Utils.GetDefaultAddonCommChannel and Utils.GetDefaultAddonCommChannel() or nil
end

function Addon:SendComm(message, channel, target)
    if not channel then
        channel = defaultGroupCommChannel()
    elseif Utils.IsPvPInstance and Utils.IsPvPInstance() and (channel == "RAID" or channel == "PARTY" or channel == "INSTANCE_CHAT") then
        return false
    end

    if not channel then
        return false
    end

    if C_ChatInfo and C_ChatInfo.SendAddonMessage then
        local ok = pcall(C_ChatInfo.SendAddonMessage, self.commPrefix, message, channel, target)
        return ok == true
    elseif SendAddonMessage then
        local ok = pcall(SendAddonMessage, self.commPrefix, message, channel, target)
        return ok == true
    end
    return false
end

function Addon:RegisterCommPrefix()
    if C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix then
        pcall(C_ChatInfo.RegisterAddonMessagePrefix, self.commPrefix)
    elseif RegisterAddonMessagePrefix then
        pcall(RegisterAddonMessagePrefix, self.commPrefix)
    end
end

function Addon:InferAssignmentType(encounterRole, position, customText)
    local key = Utils.NormalizeKey((encounterRole or "") .. " " .. (position or "") .. " " .. (customText or ""))
    if key:find("interrupt", 1, true) or key:find("kick", 1, true) or key:find("pummel", 1, true) then
        return "interrupt"
    end
    if key:find("dispel", 1, true) or key:find("decurse", 1, true) or key:find("decurser", 1, true) or key:find("cleanse", 1, true) then
        return "dispel"
    end
    return nil
end

function Addon:BroadcastHello()
    if not defaultGroupCommChannel() then
        return false
    end
    local context = self:BuildPlayerContext()
    return self:SendComm(encodeKV("HELLO", {
        version = self.version,
        data = self.dataVersion,
        role = context.mainRole,
        detail = context.detailLevel,
    }))
end

function Addon:BroadcastEncounterTimer(kind, encounter, timer)
    if self:GetSetting("timerSync") == false or not encounter or not timer then
        return false
    end
    if tostring(timer.source or "") == "TRC sync" then
        return false
    end
    if not (Utils.IsLeaderOrAssistant() or timer.source == "Officer" or timer.source == "Pull" or timer.source == "Break") then
        return false
    end
    local remaining = timer.expiresAt and math.max(0, timer.expiresAt - (GetTime and GetTime() or 0)) or timer.duration
    if not remaining or remaining <= 0 then
        return false
    end
    return self:SendComm(encodeKV("TIMER_START", {
        kind = kind or "start",
        encounter = encounter.id,
        spec = timer.specId or timer.id or timer.label or "timer",
        ability = timer.abilityId or "",
        label = timer.label or "Boss timer",
        remaining = string.format("%.2f", remaining),
        priority = timer.priority or "timer",
        source = timer.source or "TRC",
        generated = timer.generated and "1" or "0",
    }))
end

function Addon:ReceiveSyncedEncounterTimer(values, sender)
    if self:GetSetting("timerSync") == false then
        return false
    end
    local encounterId = values.encounter
    local encounter = encounterId and self:GetEncounter(encounterId) or nil
    if not encounter then
        return false
    end
    local remaining = tonumber(values.remaining)
    if not remaining or remaining <= 0 then
        return false
    end
    local trusted = isTrustedTimerSender(sender)
    local quorumCount = 1
    if not trusted then
        local store = ensureTimerSyncState(self)
        local quorumKey = timerQuorumKey(values)
        local quorum = store.quorum[quorumKey] or {
            senders = {},
            count = 0,
            firstAt = GetTime and GetTime() or 0,
        }
        store.quorum[quorumKey] = quorum
        local senderKey = shortName(sender)
        if senderKey ~= "" and not quorum.senders[senderKey] then
            quorum.senders[senderKey] = true
            quorum.count = (quorum.count or 0) + 1
        end
        quorum.lastAt = GetTime and GetTime() or 0
        quorumCount = quorum.count or 1
        local requiredQuorum = groupSize() <= 5 and 1 or 2
        if quorumCount < requiredQuorum then
            recordTimerSyncEvent(self, "Sync pending quorum", tostring(values.label or "Timer") .. " from " .. shortName(sender) .. " needs one more non-leader confirmation.", "selected")
            return false
        end
    end
    if self.SetActiveEncounter and not (self.GetActiveEncounter and self:GetActiveEncounter()) then
        self:SetActiveEncounter(encounter.id)
    end
    if self.StartEncounterTimer then
        self:StartEncounterTimer(encounter, {
            id = "sync:" .. tostring(values.spec or values.label or "timer"),
            abilityId = values.ability ~= "" and values.ability or nil,
            label = values.label or "Boss timer",
            duration = remaining,
            priority = values.priority or "timer",
            source = "TRC sync",
            emphasizeAt = math.min(12, math.max(5, remaining / 4)),
            soonAt = math.min(8, math.max(3, remaining / 5)),
            detail = "Synced from " .. shortName(sender) .. " / quorum " .. tostring(quorumCount) .. " / original source " .. tostring(values.source or "TRC") .. ".",
            generated = values.generated == "1",
        }, {
            kind = "sync",
            source = sender,
        }, {
            duration = remaining,
            source = "TRC sync",
            noBroadcast = true,
        })
        recordTimerSyncEvent(self, "Sync accepted", tostring(values.label or "Timer") .. " from " .. shortName(sender) .. " / quorum " .. tostring(quorumCount) .. ".", trusted and "expanded" or "selected")
        return true
    end
    return false
end

function Addon:SendEncounterTimerSnapshot(target, requestedEncounterId)
    if self:GetSetting("timerSync") == false or not target or target == "" then
        return false
    end
    local encounter = self.GetActiveEncounter and self:GetActiveEncounter() or nil
    if requestedEncounterId and requestedEncounterId ~= "" and encounter and encounter.id ~= requestedEncounterId then
        return false
    end
    if not encounter or not self.GetActiveEncounterTimers then
        return false
    end
    local sent = 0
    for _, timer in ipairs(self:GetActiveEncounterTimers(encounter, 18, { includeObserved = false }) or {}) do
        local remaining = timer.expiresAt and math.max(0, timer.expiresAt - (GetTime and GetTime() or 0)) or timer.remaining
        if remaining and remaining > 0 then
            local message = encodeKV("TIMER_START", {
                kind = "snapshot",
                encounter = encounter.id,
                spec = timer.specId or timer.id or timer.label or "timer",
                ability = timer.abilityId or "",
                label = timer.label or "Boss timer",
                remaining = string.format("%.2f", remaining),
                priority = timer.priority or "timer",
                source = timer.source or "TRC",
                generated = timer.generated and "1" or "0",
            })
            if self:SendComm(message, "WHISPER", target) then
                sent = sent + 1
            end
        end
    end
    if sent > 0 then
        recordTimerSyncEvent(self, "Sync snapshot sent", tostring(sent) .. " timer(s) to " .. shortName(target) .. " without requiring raid-lead response.", "expanded")
    end
    return sent > 0
end

function Addon:QueueEncounterTimerSnapshot(target, requestedEncounterId)
    if not shouldAnswerTimerSyncRequest(self, target, requestedEncounterId) then
        return false
    end
    local delay = (stableHash(selfShortName() .. ":" .. tostring(target) .. ":" .. tostring(requestedEncounterId or "")) % 12) / 10
    if C_Timer and C_Timer.After then
        C_Timer.After(delay, function()
            Addon:SendEncounterTimerSnapshot(target, requestedEncounterId)
        end)
    else
        self:SendEncounterTimerSnapshot(target, requestedEncounterId)
    end
    recordTimerSyncEvent(self, "Sync snapshot queued", "Will answer " .. shortName(target) .. " after " .. string.format("%.1f", delay) .. "s; leader is not required.", "selected")
    return true
end

function Addon:RequestEncounterTimerSync()
    if self:GetSetting("timerSync") == false then
        return false
    end
    if not defaultGroupCommChannel() then
        return false
    end
    local store = ensureTimerSyncState(self)
    local now = GetTime and GetTime() or 0
    if now - (store.lastRequestAt or 0) < 10 then
        return false
    end
    local encounter = self.GetActiveEncounter and self:GetActiveEncounter() or nil
    local sent = self:SendComm(encodeKV("TIMER_REQ", {
        encounter = encounter and encounter.id or "",
    }))
    if sent then
        store.lastRequestAt = now
        recordTimerSyncEvent(self, "Sync requested", "Asked distributed helper clients for active timers; raid leader is deprioritized.", "selected")
    end
    return sent
end

function Addon:RequestItemCacheSync(limit)
    if not self.GetPendingItemCacheIds then
        return false, "Cache resolver is not loaded."
    end
    if not defaultGroupCommChannel() then
        return false, "Cache sync needs a party or raid with updated addon clients."
    end
    local store = ensureItemCacheSyncState(self)
    local current = GetTime and GetTime() or 0
    if current - (store.lastRequestAt or 0) < 8 then
        return false, "Cache sync was just requested."
    end
    local ids = self:GetPendingItemCacheIds(limit or 40)
    if #ids == 0 then
        return false, "No unresolved item/gem IDs need peer sync."
    end
    local encodedIds = {}
    for _, itemId in ipairs(ids) do
        table.insert(encodedIds, tostring(itemId))
    end
    local sent = self:SendComm(encodeKV("CACHE_REQ", {
        ids = table.concat(encodedIds, ","),
        count = tostring(#ids),
        version = self.version or "",
    }))
    if sent then
        store.lastRequestAt = current
        if self.NoteItemCacheSyncRequest then
            self:NoteItemCacheSyncRequest(#ids)
        end
        return true, "Requested cache names/icons for " .. tostring(#ids) .. " unresolved id(s)."
    end
    return false, "Cache sync needs a party or raid with updated addon clients."
end

function Addon:SendItemCacheSyncEntries(target, ids)
    if not target or target == "" or not self.GetItemCacheSyncEntries then
        return false
    end
    local entries = self:GetItemCacheSyncEntries(ids, groupSize() > 5 and 8 or 14)
    local sent = 0
    for _, entry in ipairs(entries or {}) do
        local message = encodeKV("CACHE_ITEM", {
            id = tostring(entry.itemId or ""),
            name = entry.name or "",
            texture = entry.texture or "",
            source = entry.source or "",
        })
        if self:SendComm(message, "WHISPER", target) then
            sent = sent + 1
        end
    end
    if sent > 0 and self.NoteItemCacheSyncAnswer then
        self:NoteItemCacheSyncAnswer(target, sent)
    end
    return sent > 0
end

function Addon:QueueItemCacheSyncResponse(sender, idText)
    local ids = parseItemCacheIds(idText, 40)
    if not shouldAnswerItemCacheRequest(self, sender, ids) then
        return false
    end
    local delay = (stableHash(selfShortName() .. ":" .. tostring(sender) .. ":" .. tostring(idText or "")) % 14) / 10
    if C_Timer and C_Timer.After then
        C_Timer.After(delay, function()
            Addon:SendItemCacheSyncEntries(sender, ids)
        end)
    else
        self:SendItemCacheSyncEntries(sender, ids)
    end
    return true
end

function Addon:BroadcastAssignment(targetName, encounterId, assignment)
    if not Utils.IsLeaderOrAssistant() then
        self:Print("Only raid leaders or assistants can broadcast assignments.")
        return false
    end

    if not targetName or targetName == "" or not encounterId then
        self:Print("Usage: /coach assign <player> <boss> <role> <position or note>")
        return false
    end

    assignment = assignment or {}
    local message = encodeKV("ASSIGN", {
        target = targetName,
        encounter = encounterId,
        encounterRole = assignment.encounterRole or "None",
        position = assignment.position or "",
        assignmentType = assignment.assignmentType or self:InferAssignmentType(assignment.encounterRole, assignment.position, assignment.customText) or "",
        customText = assignment.customText or "",
        senderVersion = self.version,
    })

    if self:SendComm(message) then
        self:Print("Assignment sent to " .. targetName .. ".")
        return true
    end

    self:Print("Assignment was not sent because you are not in a group.")
    return false
end

function Addon:IsMessageForPlayer(target)
    if not target or target == "" then
        return false
    end

    local player = UnitName and UnitName("player") or ""
    local full = Utils.GetPlayerFullName()
    target = target:lower()
    return target == player:lower() or target == full:lower()
end

function Addon:HandleComm(prefix, message, channel, sender)
    if prefix ~= self.commPrefix then
        return
    end

    local kind, values = decodeKV(message)
    if kind == "HELLO" then
        self.peerVersions[sender or "unknown"] = {
            version = values.version,
            data = values.data,
            role = values.role,
            detail = values.detail,
            channel = channel,
            seenAt = GetTime and GetTime() or 0,
        }
        recordTimerSyncEvent(self, "Peer hello", shortName(sender) .. " reported role " .. tostring(values.role or "unknown") .. ". Timer recovery waits for a distributed request.", "muted")
    elseif kind == "ASSIGN" then
        if self:IsMessageForPlayer(values.target) then
            local encounterId = values.encounter
            if not self.encounters[encounterId] then
                self:Print("Ignored assignment for unsupported boss: " .. tostring(encounterId))
                return
            end
            local assignment = {
                encounterRole = values.encounterRole ~= "" and values.encounterRole or nil,
                position = values.position ~= "" and values.position or nil,
                assignmentType = values.assignmentType ~= "" and values.assignmentType or nil,
                customText = values.customText ~= "" and values.customText or nil,
                sender = sender,
            }
            self:SetAssignment(encounterId, assignment)
            if assignment.encounterRole then
                self:SetEncounterRole(assignment.encounterRole)
            end
            if assignment.position then
                self:SetPosition(assignment.position)
            end
            self:Print("Assignment received for " .. (self:GetEncounter(encounterId) and self:GetEncounter(encounterId).name or encounterId) .. ".")
            if self.RefreshBossGuide then
                self:RefreshBossGuide()
            end
        end
    elseif kind == "STRATEGY" then
        local encounterId = values.encounter
        local strategy = values.strategy
        if self.encounters[encounterId] and strategy and strategy ~= "" then
            self:SetSelectedStrategy(encounterId, strategy)
            self:Print("Strategy synced for " .. self.encounters[encounterId].name .. ": " .. strategy .. ".")
            if self.RefreshBossGuide then
                self:RefreshBossGuide()
            end
        end
    elseif kind == "TIMER_START" then
        if self.ReceiveSyncedEncounterTimer then
            self:ReceiveSyncedEncounterTimer(values, sender)
        end
    elseif kind == "TIMER_REQ" then
        if self.QueueEncounterTimerSnapshot then
            self:QueueEncounterTimerSnapshot(sender, values.encounter)
        end
    elseif kind == "CACHE_REQ" then
        if self.QueueItemCacheSyncResponse then
            self:QueueItemCacheSyncResponse(sender, values.ids)
        end
    elseif kind == "CACHE_ITEM" then
        if self.ReceiveItemCacheSyncEntry then
            self:ReceiveItemCacheSyncEntry(values, sender)
        end
    elseif kind == "MECH_CAL" then
        if self.ReceiveMechanicCalibration then
            self:ReceiveMechanicCalibration(values, sender)
        end
    end
end
