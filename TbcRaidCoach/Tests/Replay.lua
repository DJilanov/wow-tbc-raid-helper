local ADDON_NAME, ns = ...
local Addon = TbcRaidCoach

local function getScenario(encounterQuery, abilityQuery)
    local encounter = Addon:FindEncounterByAlias(encounterQuery)
    if not encounter then
        return nil, nil
    end
    local ability = Addon:FindAbilityByAlias(encounter, abilityQuery)
    return encounter, ability
end

function Addon:ReplayScenario(encounterQuery, abilityQuery)
    if not encounterQuery or encounterQuery == "" then
        self:Print("Usage: /coach replay <boss> <mechanic>")
        return false
    end

    local encounter, ability = getScenario(encounterQuery, abilityQuery or "")
    if not encounter or not ability then
        self:Print("Replay scenario not found.")
        return false
    end

    local playerGUID = UnitGUID and UnitGUID("player") or "Player-0-0000"
    local playerName = UnitName and UnitName("player") or "Player"
    local spellId = ability.spellIds and ability.spellIds[1]
    local spellName = ability.name

    self:SetActiveEncounter(encounter.id)
    self:StartPullTracking(encounter.id)
    self:HandleCombatLogEvent(GetTime and GetTime() or 0, "SPELL_AURA_APPLIED", false, "Creature-0-0-0-0-0-0", encounter.name, 0, 0, playerGUID, playerName, 0, 0, spellId, spellName, 0)
    self:HandleCombatLogEvent((GetTime and GetTime() or 0) + 1, "SPELL_DAMAGE", false, "Creature-0-0-0-0-0-0", encounter.name, 0, 0, playerGUID, playerName, 0, 0, spellId, spellName, 0, 12000)
    self:HandleCombatLogEvent((GetTime and GetTime() or 0) + 2, "SPELL_AURA_REMOVED", false, "Creature-0-0-0-0-0-0", encounter.name, 0, 0, playerGUID, playerName, 0, 0, spellId, spellName, 0)
    self:RecordExternalTimer("Replay", encounter.id, spellId, spellName .. " again", 20)

    self:Print("Replay complete: " .. encounter.name .. " - " .. ability.name .. ".")
    return true
end

function Addon:ReplayWipe(encounterQuery)
    local encounter = self:FindEncounterByAlias(encounterQuery or "mother")
    if not encounter then
        self:Print("Replay wipe requires a supported boss.")
        return false
    end

    local ability = encounter.abilities and encounter.abilities[1]
    if not ability then
        self:Print("Replay wipe found no mechanic data.")
        return false
    end

    self:SetActiveEncounter(encounter.id)
    self:StartPullTracking(encounter.id)
    self:RecordPullDamage(encounter, ability, "PlayerOne", 18000)
    self:RecordPullDamage(encounter, ability, "PlayerTwo", 16000)
    self:RecordPullDeath("PlayerOne", "Player-0-0001")
    self:RecordPullDeath("PlayerTwo", "Player-0-0002")
    self:FinishPullTracking(false)
    self:ShowWipeCoach()
    self:Print("Replay wipe generated for " .. encounter.name .. ".")
    return true
end
