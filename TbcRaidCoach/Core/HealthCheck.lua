local ADDON_NAME, ns = ...
local Addon = TbcRaidCoach

local function countPeers(peers)
    local count = 0
    for _ in pairs(peers or {}) do
        count = count + 1
    end
    return count
end

local function peerProblems(peers)
    local outdatedVersion = 0
    local outdatedData = 0
    local noRole = 0
    for _, data in pairs(peers or {}) do
        if data.version and data.version ~= Addon.version then
            outdatedVersion = outdatedVersion + 1
        end
        if data.data and data.data ~= Addon.dataVersion then
            outdatedData = outdatedData + 1
        end
        if not data.role or data.role == "" or data.role == "auto" then
            noRole = noRole + 1
        end
    end
    return outdatedVersion, outdatedData, noRole
end

function Addon:RunHealthCheck()
    local context = self:BuildPlayerContext()
    local lines = {}
    local missingSpellIds = 0
    local encounterCount = 0

    for _, encounterId in ipairs(self.encounterOrder or {}) do
        local encounter = self.encounters[encounterId]
        if encounter then
            encounterCount = encounterCount + 1
            for _, ability in ipairs(encounter.abilities or {}) do
                if not ability.spellIds or #ability.spellIds == 0 then
                    missingSpellIds = missingSpellIds + 1
                end
            end
        end
    end

    table.insert(lines, "Addon version: " .. self.version)
    table.insert(lines, "Encounter data: " .. encounterCount .. " bosses")
    table.insert(lines, "Spell-trigger coverage gaps: " .. missingSpellIds)
    table.insert(lines, "DBM/BigWigs compatibility: " .. self:GetCompatibilitySummary())
    table.insert(lines, "Selected role: " .. context.mainRoleLabel .. " (" .. (context.storedMainRole or "auto") .. ")")
    table.insert(lines, "Detected spec: " .. tostring(context.spec or "unknown") .. " (" .. tostring(context.specSource or "not detected") .. ")")
    table.insert(lines, "Encounter role: " .. (context.encounterRole or "None"))
    table.insert(lines, "Detail level: " .. self:GetDetailLevel())

    local leader = self.Utils.IsLeaderOrAssistant()
    if leader then
        local outdatedVersion, outdatedData, noRole = peerProblems(self.peerVersions)
        table.insert(lines, "Raid leader tools: available")
        table.insert(lines, "Known addon peers: " .. countPeers(self.peerVersions))
        table.insert(lines, "Outdated peer versions: " .. outdatedVersion)
        table.insert(lines, "Outdated peer data: " .. outdatedData)
        table.insert(lines, "Peers without explicit role: " .. noRole)
    else
        table.insert(lines, "Raid leader tools: leader or assistant required")
    end

    table.insert(lines, "Wipe Coach: " .. (self:GetSetting("wipeCoach") and "enabled" or "disabled"))
    table.insert(lines, "Adaptive learning: " .. (self:GetSetting("adaptiveLearning") and "enabled" or "disabled"))
    table.insert(lines, "Secure item helper: " .. (self:GetSetting("showSecureButtons") and "enabled" or "disabled"))
    local bossMod = self:GetBossModIntegrationStatus()
    table.insert(lines, "Boss-mod timer callbacks: " .. (bossMod.callbacksRegistered and "registered" or "not registered") .. " (" .. tostring(bossMod.timerCount) .. " timers cached)")
    table.insert(lines, "Guide packs: " .. tostring(self.GuidePacks and self.Utils.FormatList((function()
        local list = {}
        for id in pairs(self.GuidePacks or {}) do
            table.insert(list, id)
        end
        return list
    end)()) or "none"))

    return lines
end

function Addon:PrintHealthCheck()
    self:Print("=== Health Check ===")
    for _, line in ipairs(self:RunHealthCheck()) do
        self:Print(line)
    end
end

local function getClientBuild()
    if not GetBuildInfo then
        return "unknown"
    end

    local version, build, buildDate, tocVersion = GetBuildInfo()
    return tostring(version or "?") .. " build " .. tostring(build or "?") .. ", TOC " .. tostring(tocVersion or "?") .. ", " .. tostring(buildDate or "?")
end

local function getInstanceSummary()
    if not GetInstanceInfo then
        return "unknown"
    end

    local name, instanceType, difficultyId, difficultyName, maxPlayers, _, _, instanceId = GetInstanceInfo()
    if not name or name == "" then
        return "not in instance"
    end
    return tostring(name) .. " (" .. tostring(instanceType or "?") .. ", difficulty " .. tostring(difficultyName or difficultyId or "?") .. ", max " .. tostring(maxPlayers or "?") .. ", id " .. tostring(instanceId or "?") .. ")"
end

local function getGroupSummary()
    local size = GetNumGroupMembers and GetNumGroupMembers() or 0
    local groupType = "solo"
    if IsInRaid and IsInRaid() then
        groupType = "raid"
    elseif IsInGroup and IsInGroup() then
        groupType = "party"
    end
    return groupType .. " (" .. tostring(size) .. " members)"
end

function Addon:BuildSupportReport()
    local activeEncounter = self:GetActiveEncounter()
    local lines = {
        "DJ TBC Raid Assistant support report",
        "Addon version: " .. tostring(self.version),
        "Data version: " .. tostring(self.dataVersion),
        "DB schema: profile " .. tostring(self.profile and self.profile.schemaVersion or "?") .. ", char " .. tostring(self.charDB and self.charDB.schemaVersion or "?"),
        "First installed: " .. tostring(self.profile and self.profile.firstInstalledVersion or "?"),
        "Last loaded: " .. tostring(self.profile and self.profile.lastLoadedAt or "?"),
        "Client: " .. getClientBuild(),
        "Locale: " .. tostring(GetLocale and GetLocale() or "unknown"),
        "Instance: " .. getInstanceSummary(),
        "Group: " .. getGroupSummary(),
        "Combat lockdown: " .. ((InCombatLockdown and InCombatLockdown()) and "yes" or "no"),
        "Active encounter: " .. tostring(activeEncounter and activeEncounter.name or "none"),
        "Selected encounter: " .. tostring(self.selectedEncounterId or "none"),
    }

    local bossMod = self:GetBossModIntegrationStatus()
    table.insert(lines, "Boss-mod integration: " .. (bossMod.available and "available" or "not loaded") .. ", callbacks " .. (bossMod.callbacksRegistered and "registered" or "not registered") .. ", cached timers " .. tostring(bossMod.timerCount))

    table.insert(lines, "")
    table.insert(lines, "Health check:")
    for _, line in ipairs(self:RunHealthCheck()) do
        table.insert(lines, "- " .. line)
    end

    local events = self.GetRecentTrustEvents and self:GetRecentTrustEvents(3) or {}
    table.insert(lines, "")
    table.insert(lines, "Recent alert reasons:")
    if #events == 0 then
        table.insert(lines, "- none")
    else
        for _, event in ipairs(events) do
            table.insert(lines, "- " .. tostring(event.time or "?") .. " " .. tostring(event.text or event.type or "?") .. ": " .. tostring(event.reason or "no reason"))
        end
    end

    return lines
end

function Addon:PrintSupportReport()
    self:Print("=== Support Report ===")
    for _, line in ipairs(self:BuildSupportReport()) do
        self:Print(line)
    end
end
