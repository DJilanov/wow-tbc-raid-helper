local ADDON_NAME, ns = ...
local Addon = TbcRaidCoach

local specNames = {
    DRUID = { "Balance", "Feral", "Restoration" },
    HUNTER = { "Beast Mastery", "Marksmanship", "Survival" },
    MAGE = { "Arcane", "Fire", "Frost" },
    PALADIN = { "Holy", "Protection", "Retribution" },
    PRIEST = { "Discipline", "Holy", "Shadow" },
    ROGUE = { "Assassination", "Combat", "Subtlety" },
    SHAMAN = { "Elemental", "Enhancement", "Restoration" },
    WARLOCK = { "Affliction", "Demonology", "Destruction" },
    WARRIOR = { "Arms", "Fury", "Protection" },
}

local specRole = {
    DRUID = { Balance = "ranged", Feral = "melee", Restoration = "healer" },
    HUNTER = { ["Beast Mastery"] = "ranged", Marksmanship = "ranged", Survival = "ranged" },
    MAGE = { Arcane = "ranged", Fire = "ranged", Frost = "ranged" },
    PALADIN = { Holy = "healer", Protection = "tank", Retribution = "melee" },
    PRIEST = { Discipline = "healer", Holy = "healer", Shadow = "ranged" },
    ROGUE = { Assassination = "melee", Combat = "melee", Subtlety = "melee" },
    SHAMAN = { Elemental = "ranged", Enhancement = "melee", Restoration = "healer" },
    WARLOCK = { Affliction = "ranged", Demonology = "ranged", Destruction = "ranged" },
    WARRIOR = { Arms = "melee", Fury = "melee", Protection = "tank" },
}

function Addon:DetectTalentSpec()
    if not GetNumTalentTabs or not GetTalentTabInfo then
        return nil, "talent API unavailable"
    end

    local bestName = nil
    local bestPoints = -1
    for index = 1, GetNumTalentTabs() do
        local name, icon, pointsSpent = GetTalentTabInfo(index)
        pointsSpent = tonumber(pointsSpent) or 0
        if pointsSpent > bestPoints then
            bestName = name
            bestPoints = pointsSpent
        end
    end

    if bestName and bestPoints > 0 then
        return bestName, "talent points"
    end
    return nil, "no spent talent points detected"
end

function Addon:GetSpecRole(classFileName, specName)
    local classSpecs = specRole[classFileName or ""]
    if classSpecs and specName and classSpecs[specName] then
        return classSpecs[specName]
    end
    return nil
end

function Addon:GetSpecSuggestion(classFileName)
    local spec, source = self:DetectTalentSpec()
    local role = self:GetSpecRole(classFileName, spec)
    return {
        spec = spec,
        source = source,
        role = role,
        knownSpecs = specNames[classFileName or ""] or {},
    }
end
