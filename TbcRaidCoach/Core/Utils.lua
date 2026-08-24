local ADDON_NAME, ns = ...
local Addon = TbcRaidCoach

local Utils = {}
Addon.Utils = Utils

function Utils.CopyTable(value)
    if type(value) ~= "table" then
        return value
    end

    local copy = {}
    for key, child in pairs(value) do
        copy[key] = Utils.CopyTable(child)
    end
    return copy
end

function Utils.MergeDefaults(target, defaults)
    if type(target) ~= "table" then
        target = {}
    end

    for key, value in pairs(defaults or {}) do
        if target[key] == nil then
            target[key] = Utils.CopyTable(value)
        elseif type(value) == "table" and type(target[key]) == "table" then
            Utils.MergeDefaults(target[key], value)
        end
    end

    return target
end

function Utils.TableContains(list, value)
    if type(list) ~= "table" then
        return false
    end

    for _, item in ipairs(list) do
        if item == value then
            return true
        end
    end
    return false
end

function Utils.Trim(value)
    value = tostring(value or "")
    return value:match("^%s*(.-)%s*$")
end

function Utils.Truncate(value, maxLength)
    value = tostring(value or "")
    maxLength = tonumber(maxLength) or 0
    if maxLength <= 0 or value:len() <= maxLength then
        return value
    end
    if maxLength <= 3 then
        return value:sub(1, maxLength)
    end
    return value:sub(1, maxLength - 3) .. "..."
end

function Utils.SplitWords(message)
    local words = {}
    for word in tostring(message or ""):gmatch("%S+") do
        table.insert(words, word)
    end
    return words
end

function Utils.JoinFrom(words, startIndex)
    local text = ""
    for index = startIndex, #words do
        if text ~= "" then
            text = text .. " "
        end
        text = text .. words[index]
    end
    return text
end

function Utils.NormalizeKey(value)
    value = tostring(value or ""):lower()
    value = value:gsub("[^a-z0-9]+", "_")
    value = value:gsub("^_+", "")
    value = value:gsub("_+$", "")
    return value
end

function Utils.Clamp(value, minimum, maximum)
    if value < minimum then
        return minimum
    end
    if value > maximum then
        return maximum
    end
    return value
end

function Utils.FormatList(list, separator)
    separator = separator or ", "
    if type(list) ~= "table" or #list == 0 then
        return ""
    end

    local text = tostring(list[1])
    for index = 2, #list do
        text = text .. separator .. tostring(list[index])
    end
    return text
end

function Utils.GetPlayerFullName()
    local name = UnitName and UnitName("player") or "Player"
    local realm = GetRealmName and GetRealmName() or nil
    if realm and realm ~= "" then
        return name .. "-" .. realm
    end
    return name
end

function Utils.GetUnitNpcId(unit)
    if not UnitGUID then
        return nil
    end

    local guid = UnitGUID(unit)
    if not guid then
        return nil
    end

    return Utils.GetNpcIdFromGUID(guid)
end

function Utils.GetNpcIdFromGUID(guid)
    if type(guid) ~= "string" then
        return nil
    end

    local unitType, _, _, _, _, npcId = strsplit("-", guid)
    if unitType == "Creature" or unitType == "Vehicle" then
        return tonumber(npcId)
    end

    return nil
end

function Utils.SafeGetSpellName(spellId)
    if not spellId then
        return nil
    end
    if GetSpellInfo then
        local name = GetSpellInfo(spellId)
        if name then
            return name
        end
    end
    return tostring(spellId)
end

function Utils.SafeGetItemName(itemId)
    if not itemId then
        return nil
    end
    if GetItemInfo then
        local name = GetItemInfo(itemId)
        if name then
            return name
        end
    end
    return tostring(itemId)
end

function Utils.IsLeaderOrAssistant()
    if UnitIsGroupLeader and UnitIsGroupLeader("player") then
        return true
    end
    if UnitIsGroupAssistant and UnitIsGroupAssistant("player") then
        return true
    end
    return false
end

function Utils.GetInstanceType()
    if IsInInstance then
        local ok, inInstance, instanceType = pcall(IsInInstance)
        if ok then
            return inInstance == true, instanceType
        end
    end
    if GetInstanceInfo then
        local ok, _, instanceType = pcall(GetInstanceInfo)
        if ok then
            return instanceType ~= nil and instanceType ~= "none", instanceType
        end
    end
    return false, nil
end

function Utils.IsPvPInstance()
    local inInstance, instanceType = Utils.GetInstanceType()
    return inInstance and (instanceType == "pvp" or instanceType == "arena")
end

function Utils.GetDefaultAddonCommChannel()
    if Utils.IsPvPInstance() then
        return nil
    end
    if IsInRaid and IsInRaid() then
        return "RAID"
    elseif IsInGroup and IsInGroup() then
        return "PARTY"
    end
    return nil
end

function Utils.GetDefaultGroupChatChannel(preferWarning)
    if Utils.IsPvPInstance() then
        return nil
    end
    if IsInRaid and IsInRaid() then
        if preferWarning and Utils.IsLeaderOrAssistant() then
            return "RAID_WARNING"
        end
        return "RAID"
    elseif IsInGroup and IsInGroup() then
        return "PARTY"
    end
    return nil
end

function Utils.CallSafely(owner, methodName, ...)
    if owner and owner[methodName] then
        local ok, err = pcall(owner[methodName], owner, ...)
        if not ok and Addon and Addon.Debug then
            Addon:Debug(methodName .. " failed: " .. tostring(err))
        end
        return ok
    end
    return false
end
