local ADDON_NAME, ns = ...
local Addon = TbcRaidCoach
local Utils = Addon.Utils

local function encode(value)
    value = tostring(value or "")
    return value:gsub("([^A-Za-z0-9_%-%.])", function(char)
        return string.format("%%%02X", string.byte(char))
    end)
end

local function decode(value)
    value = tostring(value or "")
    return value:gsub("%%(%x%x)", function(hex)
        return string.char(tonumber(hex, 16))
    end)
end

local function encodeBoolean(value)
    return value and "1" or "0"
end

local function decodeBoolean(value)
    value = tostring(value or ""):lower()
    return value == "1" or value == "true" or value == "on" or value == "yes"
end

local function encodeFieldList(fields)
    local encoded = {}
    for index, field in ipairs(fields or {}) do
        encoded[index] = encode(field)
    end
    return table.concat(encoded, ",")
end

local function decodeFieldList(value)
    local fields = {}
    value = tostring(value or "")
    local startIndex = 1
    while true do
        local commaIndex = value:find(",", startIndex, true)
        local field
        if commaIndex then
            field = value:sub(startIndex, commaIndex - 1)
            startIndex = commaIndex + 1
        else
            field = value:sub(startIndex)
        end
        table.insert(fields, decode(field))
        if not commaIndex then
            break
        end
    end
    return fields
end

local function sortedKeys(values)
    local keys = {}
    for key in pairs(values or {}) do
        table.insert(keys, key)
    end
    table.sort(keys)
    return keys
end

local function raidIdFromQuery(query)
    local raidId = Utils.NormalizeKey(query or "")
    if raidId == "bt" or raidId == "blacktemple" then
        return "black_temple"
    end
    if raidId == "hyjal" or raidId == "mount" then
        return "mount_hyjal"
    end
    if raidId == "ssc" or raidId == "serpentshrine" or raidId == "serpentshrinecavern" then
        return "serpentshrine_cavern"
    end
    if raidId == "tk" or raidId == "ttk" or raidId == "theeye" or raidId == "tempest" or raidId == "tempestkeep" then
        return "tempest_keep"
    end
    return raidId
end

function Addon:ExportStrategy(raidQuery)
    local raidId = raidIdFromQuery(raidQuery or "black_temple")
    if not self.raids[raidId] then
        self:Print("Unknown raid for export.")
        return
    end

    local parts = {
        "TRC2",
        "raid=" .. encode(raidId),
        "version=" .. encode(self.version),
        "data=" .. encode(self.dataVersion),
        "mode=" .. encode(self:GetCompatibilityMode()),
        "detail=" .. encode(self:GetDetailLevel()),
        "role=" .. encode(self:GetSetting("mainRole") or "auto"),
        "erole=" .. encode(self:GetSetting("encounterRole") or "None"),
        "position=" .. encode(self:GetSetting("position") or ""),
        "sound=" .. encode(self:GetSoundStyle()),
        "classTips=" .. encodeBoolean(self:GetSetting("classTips")),
        "deathCoach=" .. encodeBoolean(self:GetSetting("deathCoach")),
        "autoSay=" .. encodeBoolean(self:GetSetting("autoSay")),
        "autoSayNewPlayerOnly=" .. encodeBoolean(self:GetSetting("autoSayNewPlayerOnly")),
    }

    for _, encounter in ipairs(self:GetBossesForRaid(raidId)) do
        local strategy = self:GetSelectedStrategy(encounter.id)
        if strategy then
            table.insert(parts, "strategy_" .. encounter.id .. "=" .. encode(strategy))
        end

        local note = self:GetCustomBossNote(encounter.id)
        if note and note ~= "" then
            table.insert(parts, "note_" .. encounter.id .. "=" .. encode(note))
        end

        local assignment = self:GetAssignment(encounter.id)
        if assignment and assignment.customText then
            table.insert(parts, "assignment_" .. encounter.id .. "=" .. encode(assignment.customText))
        end
        if assignment then
            table.insert(parts, "personalAssignment_" .. encounter.id .. "=" .. encodeFieldList({
                assignment.encounterRole or "None",
                assignment.position or "",
                assignment.assignmentType or self:InferAssignmentType(assignment.encounterRole, assignment.position, assignment.customText) or "",
                assignment.customText or "",
                assignment.interruptOrder or "",
                assignment.dispelGroup or "",
            }))
        end

        local customStrategy = self:GetCustomStrategy(encounter.id)
        if customStrategy and customStrategy.note and customStrategy.note ~= "" then
            table.insert(parts, "customStrategy_" .. encounter.id .. "=" .. encode(customStrategy.note))
        end

        local rosterAssignments = self.charDB and self.charDB.rosterAssignments and self.charDB.rosterAssignments[encounter.id]
        local rosterIndex = 1
        for _, playerName in ipairs(sortedKeys(rosterAssignments)) do
            local rosterAssignment = rosterAssignments[playerName]
            table.insert(parts, "roster_" .. encounter.id .. "_" .. rosterIndex .. "=" .. encodeFieldList({
                playerName,
                rosterAssignment.encounterRole or "None",
                rosterAssignment.position or "",
                rosterAssignment.assignmentType or self:InferAssignmentType(rosterAssignment.encounterRole, rosterAssignment.position, rosterAssignment.customText) or "",
                rosterAssignment.customText or "",
            }))
            rosterIndex = rosterIndex + 1
        end
    end

    self:Print(table.concat(parts, ";"))
end

function Addon:ImportStrategy(importString)
    if not importString or (importString:sub(1, 4) ~= "TRC1" and importString:sub(1, 4) ~= "TRC2") then
        self:Print("Import failed: string must start with TRC1 or TRC2.")
        return
    end

    local version = importString:sub(1, 4)
    for part in importString:gmatch("[^;]+") do
        local key, value = part:match("^([^=]+)=(.*)$")
        if key then
            local rawValue = value
            if version == "TRC2" then
                value = decode(value)
            end
            if key == "mode" then
                self:SetCompatibilityMode(value)
            elseif key == "detail" then
                self:SetDetailLevel(value)
            elseif key == "role" then
                self:SetMainRole(value)
            elseif key == "erole" then
                self:SetEncounterRole(value)
            elseif key == "position" then
                self:SetPosition(value)
            elseif key == "sound" then
                self:SetSoundStyle(value)
            elseif key == "classTips" then
                self:SetSetting("classTips", decodeBoolean(value))
            elseif key == "deathCoach" then
                self:SetSetting("deathCoach", decodeBoolean(value))
            elseif key == "autoSay" then
                self:SetSetting("autoSay", decodeBoolean(value))
            elseif key == "autoSayNewPlayerOnly" then
                self:SetSetting("autoSayNewPlayerOnly", decodeBoolean(value))
            elseif key:find("^strategy_") then
                local encounterId = key:gsub("^strategy_", "")
                if self.encounters[encounterId] then
                    self:SetSelectedStrategy(encounterId, value)
                end
            elseif key:find("^note_") then
                local encounterId = key:gsub("^note_", "")
                if self.encounters[encounterId] then
                    self:SetCustomBossNote(encounterId, value)
                end
            elseif key:find("^assignment_") then
                local encounterId = key:gsub("^assignment_", "")
                if self.encounters[encounterId] then
                    self:SetAssignment(encounterId, { customText = value })
                end
            elseif key:find("^personalAssignment_") then
                local encounterId = key:gsub("^personalAssignment_", "")
                local fields = version == "TRC2" and decodeFieldList(rawValue) or {}
                if self.encounters[encounterId] then
                    self:SetAssignment(encounterId, {
                        encounterRole = fields[1] ~= "" and fields[1] or "None",
                        position = fields[2] or "",
                        assignmentType = fields[3] ~= "" and fields[3] or self:InferAssignmentType(fields[1], fields[2], fields[4]),
                        customText = fields[4] or "",
                        interruptOrder = fields[5] ~= "" and fields[5] or nil,
                        dispelGroup = fields[6] ~= "" and fields[6] or nil,
                    })
                end
            elseif key:find("^customStrategy_") then
                local encounterId = key:gsub("^customStrategy_", "")
                if self.encounters[encounterId] then
                    self:SetCustomStrategy(encounterId, {
                        note = value,
                        updatedAt = date and date("%Y-%m-%d %H:%M:%S") or tostring(GetTime and GetTime() or 0),
                    })
                end
            elseif key:find("^roster_") then
                local encounterId = key:match("^roster_(.-)_%d+$")
                local fields = version == "TRC2" and decodeFieldList(rawValue) or {}
                local playerName = fields[1]
                if playerName and playerName ~= "" and self.encounters[encounterId] then
                    self:SetRosterAssignment(encounterId, playerName, {
                        encounterRole = fields[2] ~= "" and fields[2] or "None",
                        position = fields[3] or "",
                        assignmentType = fields[4] ~= "" and fields[4] or nil,
                        customText = fields[5] or "",
                    })
                end
            end
        end
    end

    self:Print("Strategy import applied.")
    self:RefreshBossGuide()
end

function Addon:BroadcastStrategy(encounterId)
    if not self.Utils.IsLeaderOrAssistant() then
        self:Print("Only raid leaders or assistants can broadcast strategies.")
        return false
    end

    local encounter = self:GetEncounter(encounterId) or self:GetActiveEncounter()
    if not encounter then
        self:Print("Select a supported boss before broadcasting strategy.")
        return false
    end

    local strategy = self:GetSelectedStrategy(encounter.id) or encounter.defaultStrategy or "default"
    if self:SendComm("STRATEGY;encounter=" .. encounter.id .. ";strategy=" .. strategy) then
        self:Print("Strategy synced for " .. encounter.name .. ".")
        return true
    end
    self:Print("Strategy was not sent because you are not in a group.")
    return false
end
