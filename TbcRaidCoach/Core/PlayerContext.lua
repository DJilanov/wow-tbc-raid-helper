local ADDON_NAME, ns = ...
local Addon = TbcRaidCoach
local Utils = Addon.Utils

local roleLabels = {
    auto = "Auto",
    tank = "Tank",
    healer = "Healer",
    melee = "Melee",
    ranged = "Ranged",
}

local function getPlayerClass()
    if UnitClass then
        local localizedClass, classFileName = UnitClass("player")
        return localizedClass or "Player", classFileName or "WARRIOR"
    end
    return "Player", "WARRIOR"
end

local function normalizeRole(role)
    role = tostring(role or ""):lower()
    if role == "damager" or role == "damage" or role == "dps" then
        return "ranged"
    end
    if role == "heal" then
        return "healer"
    end
    if role == "mt" or role == "ot" then
        return "tank"
    end
    if role == "tank" or role == "healer" or role == "melee" or role == "ranged" then
        return role
    end
    return "ranged"
end

function Addon:NormalizeRole(role)
    return normalizeRole(role)
end

function Addon:GetRoleLabel(role)
    return roleLabels[role] or tostring(role or "Unknown")
end

function Addon:SuggestMainRole()
    local _, classFileName = getPlayerClass()
    local specSuggestion = self:GetSpecSuggestion(classFileName)

    if UnitGroupRolesAssigned then
        local assigned = UnitGroupRolesAssigned("player")
        if assigned == "TANK" then
            return "tank"
        elseif assigned == "HEALER" then
            return "healer"
        elseif assigned == "DAMAGER" then
            if classFileName == "ROGUE" or classFileName == "WARRIOR" then
                return "melee"
            end
            return "ranged"
        end
    end

    if specSuggestion and specSuggestion.role then
        return specSuggestion.role
    end

    if classFileName == "ROGUE" then
        return "melee"
    end
    if classFileName == "WARRIOR" then
        return "tank"
    end
    return self:GetClassDefaultRole(classFileName)
end

function Addon:GetMainRole()
    local stored = self:GetSetting("mainRole") or "auto"
    if stored == "auto" then
        return self:SuggestMainRole()
    end
    return normalizeRole(stored)
end

local function scanPlayerDebuffs()
    local byName = {}
    local bySpellId = {}

    if not UnitDebuff then
        return byName, bySpellId
    end

    for index = 1, 40 do
        local name, icon, count, debuffType, duration, expirationTime, source, isStealable, nameplateShowPersonal, spellId = UnitDebuff("player", index)
        if not name then
            break
        end

        local debuff = {
            name = name,
            icon = icon,
            count = count or 0,
            debuffType = debuffType,
            duration = duration,
            expirationTime = expirationTime,
            source = source,
            spellId = spellId,
        }
        byName[name] = debuff
        if spellId then
            bySpellId[tonumber(spellId)] = debuff
        end
    end

    return byName, bySpellId
end

function Addon:BuildPlayerContext(encounter)
    local localizedClass, classFileName = getPlayerClass()
    local specSuggestion = self:GetSpecSuggestion(classFileName)
    local healthMax = UnitHealthMax and UnitHealthMax("player") or 1
    local health = UnitHealth and UnitHealth("player") or healthMax
    local powerMax = UnitPowerMax and UnitPowerMax("player") or 0
    local power = UnitPower and UnitPower("player") or 0
    local debuffsByName, debuffsBySpellId = scanPlayerDebuffs()
    local targetEncounter = self:FindEncounterByUnit("target")
    local mouseoverEncounter = self:FindEncounterByUnit("mouseover")
    local activeEncounter = encounter or self:GetActiveEncounter() or targetEncounter or mouseoverEncounter
    local healthstone = self:GetConsumableStatus("healthstone")
    local potion = self:GetConsumableStatus("super_healing_potion")
    local assignment = activeEncounter and self:GetAssignment(activeEncounter.id) or nil
    local mainRole = self:GetMainRole()

    return {
        playerName = UnitName and UnitName("player") or "Player",
        playerFullName = Utils.GetPlayerFullName(),
        localizedClass = localizedClass,
        classFileName = classFileName,
        spec = specSuggestion and specSuggestion.spec or nil,
        specSource = specSuggestion and specSuggestion.source or nil,
        mainRole = mainRole,
        mainRoleLabel = self:GetRoleLabel(mainRole),
        storedMainRole = self:GetSetting("mainRole") or "auto",
        encounterRole = self:GetSetting("encounterRole") or "None",
        position = self:GetSetting("position") or "",
        detailLevel = self:GetDetailLevel(),
        isNewPlayerMode = self:IsNewPlayerMode(),
        health = health,
        healthMax = healthMax,
        healthPercent = healthMax > 0 and (health / healthMax * 100) or 100,
        power = power,
        powerMax = powerMax,
        powerPercent = powerMax > 0 and (power / powerMax * 100) or 0,
        inCombat = UnitAffectingCombat and UnitAffectingCombat("player") or false,
        debuffsByName = debuffsByName,
        debuffsBySpellId = debuffsBySpellId,
        targetEncounter = targetEncounter,
        mouseoverEncounter = mouseoverEncounter,
        activeEncounter = activeEncounter,
        assignment = assignment,
        healthstoneReady = healthstone.ready == true,
        potionReady = potion.ready == true,
        bossPhase = self:GetEncounterPhase(),
        externalBossMods = self:DetectBossModCompatibility(),
    }
end

function Addon:PlayerHasAbilityDebuff(context, ability)
    if not context or not ability then
        return nil
    end

    for _, spellId in ipairs(ability.spellIds or {}) do
        local debuff = context.debuffsBySpellId[tonumber(spellId)]
        if debuff then
            return debuff
        end
    end

    if ability.name and context.debuffsByName[ability.name] then
        return context.debuffsByName[ability.name]
    end

    return nil
end

function Addon:IsAssignedToAbility(context, ability)
    if not context or not ability then
        return false
    end

    local assignment = context.assignment
    if not assignment then
        return false
    end

    if assignment.abilityId and assignment.abilityId == ability.id then
        return true
    end
    if ability.assignmentType and assignment.assignmentType == ability.assignmentType then
        return true
    end
    if ability.assignmentType == "interrupt" and assignment.interruptOrder then
        return true
    end
    if ability.assignmentType == "dispel" and assignment.dispelGroup then
        return true
    end

    return false
end

function Addon:GetMyJobText(encounter, context)
    context = context or self:BuildPlayerContext(encounter)
    encounter = encounter or context.activeEncounter

    local lines = {}
    table.insert(lines, "Role: " .. context.mainRoleLabel)
    if context.encounterRole and context.encounterRole ~= "None" then
        table.insert(lines, "Encounter role: " .. context.encounterRole)
    end
    if context.position and context.position ~= "" then
        table.insert(lines, "Position: " .. context.position)
    end

    if context.assignment then
        if context.assignment.customText and context.assignment.customText ~= "" then
            table.insert(lines, "Assignment: " .. context.assignment.customText)
        end
        if context.assignment.interruptOrder then
            table.insert(lines, "Interrupt order: " .. tostring(context.assignment.interruptOrder))
        end
        if context.assignment.dispelGroup then
            table.insert(lines, "Dispel group: " .. tostring(context.assignment.dispelGroup))
        end
    end

    if encounter and encounter.roles then
        local roleLines = encounter.roles[context.mainRole] or {}
        if roleLines[1] then
            table.insert(lines, "First job: " .. roleLines[1])
        end
    end

    return table.concat(lines, "\n")
end
