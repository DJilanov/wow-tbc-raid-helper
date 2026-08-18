local ADDON_NAME, ns = ...
local Addon = TbcRaidCoach

local function capList(list, maxItems)
    while #list > maxItems do
        table.remove(list, 1)
    end
end

function Addon:RecordTrustEvent(event)
    if not self.charDB then
        return
    end

    self.charDB.trustLog = self.charDB.trustLog or {}
    event.time = date and date("%Y-%m-%d %H:%M:%S") or tostring(GetTime and GetTime() or 0)
    table.insert(self.charDB.trustLog, event)
    capList(self.charDB.trustLog, 60)
end

function Addon:GetRecentTrustEvents(limit)
    local events = {}
    local source = self.charDB and self.charDB.trustLog or {}
    limit = limit or 5

    local startIndex = math.max(1, #source - limit + 1)
    for index = startIndex, #source do
        table.insert(events, source[index])
    end
    return events
end

function Addon:RecordDamageEvent(event)
    self.recentDamage = self.recentDamage or {}
    event.time = GetTime and GetTime() or 0
    table.insert(self.recentDamage, event)
    capList(self.recentDamage, 30)
end

function Addon:RecordDeathEvent(event)
    if not self.charDB then
        return
    end

    self.charDB.deathLog = self.charDB.deathLog or {}
    event.time = date and date("%Y-%m-%d %H:%M:%S") or tostring(GetTime and GetTime() or 0)
    table.insert(self.charDB.deathLog, event)
    capList(self.charDB.deathLog, 30)
end
