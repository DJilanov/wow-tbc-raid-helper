local ADDON_NAME, ns = ...
local Addon = TbcRaidCoach
local Utils = Addon.Utils

local function addUnique(list, value)
    if value == nil then
        return
    end
    for _, existing in ipairs(list or {}) do
        if existing == value then
            return
        end
    end
    table.insert(list, value)
end

local function contains(list, value)
    if not list or value == nil then
        return false
    end
    for _, item in ipairs(list) do
        if item == value then
            return true
        end
    end
    return false
end

local function normalizeStageId(stage)
    if not stage then
        return nil
    end
    if stage.id ~= nil then
        return stage.id
    end
    return stage.name and Utils.NormalizeKey(stage.name) or nil
end

local function normalizeActorId(actor)
    if not actor then
        return nil
    end
    if actor.id ~= nil then
        return actor.id
    end
    return actor.name and Utils.NormalizeKey(actor.name) or nil
end

local function normalizeEncounterStructure(encounter)
    encounter.npcIds = encounter.npcIds or {}
    encounter.actors = encounter.actors or {}
    encounter.actorById = {}

    for _, actor in ipairs(encounter.actors) do
        actor.id = normalizeActorId(actor)
        if actor.id then
            encounter.actorById[actor.id] = actor
        end
        if actor.npcId then
            addUnique(encounter.npcIds, actor.npcId)
        end
        if actor.npcIds then
            for _, npcId in ipairs(actor.npcIds) do
                addUnique(encounter.npcIds, npcId)
            end
        end
    end

    if encounter.stages then
        for _, stage in ipairs(encounter.stages) do
            stage.id = normalizeStageId(stage)
        end
    end

    for _, phase in ipairs(encounter.phases or {}) do
        phase.id = normalizeStageId(phase)
    end
end

function Addon:RegisterRaid(raid)
    if type(raid) ~= "table" or not raid.id then
        return
    end

    if not self.raids[raid.id] then
        table.insert(self.raidOrder, raid.id)
    end
    self.raids[raid.id] = raid
end

function Addon:RegisterEncounter(encounter)
    if type(encounter) ~= "table" or not encounter.id then
        return
    end

    normalizeEncounterStructure(encounter)

    encounter.key = encounter.key or Utils.NormalizeKey(encounter.name or encounter.id)
    encounter.aliases = encounter.aliases or {}
    table.insert(encounter.aliases, encounter.id)
    table.insert(encounter.aliases, encounter.key)
    if encounter.name then
        table.insert(encounter.aliases, Utils.NormalizeKey(encounter.name))
    end

    if not self.encounters[encounter.id] then
        table.insert(self.encounterOrder, encounter.id)
    end

    self.encounters[encounter.id] = encounter

    for _, npcId in ipairs(encounter.npcIds or {}) do
        self.encounterByNpcId[tonumber(npcId)] = encounter
    end

    for _, ability in ipairs(encounter.abilities or {}) do
        ability.encounterId = encounter.id
        ability.key = ability.key or Utils.NormalizeKey(ability.name or ability.id)
        ability.aliases = ability.aliases or {}
        table.insert(ability.aliases, ability.id)
        table.insert(ability.aliases, ability.key)
        if ability.name then
            table.insert(ability.aliases, Utils.NormalizeKey(ability.name))
        end
        for _, alias in ipairs(ability.testAliases or {}) do
            table.insert(ability.aliases, alias)
        end
        for _, spellId in ipairs(ability.spellIds or {}) do
            local numericSpellId = tonumber(spellId)
            if numericSpellId then
                self.encounterAbilityMatchesBySpellId = self.encounterAbilityMatchesBySpellId or {}
                self.encounterAbilityMatchesBySpellId[numericSpellId] = self.encounterAbilityMatchesBySpellId[numericSpellId] or {}
                table.insert(self.encounterAbilityMatchesBySpellId[numericSpellId], {
                    encounter = encounter,
                    ability = ability,
                })
                self.encounterByAbilityId[numericSpellId] = {
                    encounter = encounter,
                    ability = ability,
                }
            end
        end
    end
end

function Addon:GetEncounterStages(encounter)
    if not encounter then
        return {}
    end
    if encounter.stages and #encounter.stages > 0 then
        return encounter.stages
    end
    return encounter.phases or {}
end

function Addon:GetActorById(encounter, actorId)
    if not encounter or not actorId then
        return nil
    end
    if encounter.actorById and encounter.actorById[actorId] then
        return encounter.actorById[actorId]
    end
    for _, actor in ipairs(encounter.actors or {}) do
        if actor.id == actorId then
            return actor
        end
    end
    return nil
end

function Addon:GetActorsForStage(encounter, stage)
    if not encounter then
        return {}
    end

    if stage and stage.actorIds and #stage.actorIds > 0 then
        local actors = {}
        for _, actorId in ipairs(stage.actorIds) do
            local actor = self:GetActorById(encounter, actorId)
            if actor then
                table.insert(actors, actor)
            end
        end
        return actors
    end

    return encounter.actors or {}
end

function Addon:AbilityMatchesGuideFilter(encounter, ability, stage, actor)
    if not ability then
        return false
    end

    if actor then
        if ability.actorId and ability.actorId ~= actor.id then
            return false
        end
        if ability.actorIds and not contains(ability.actorIds, actor.id) then
            return false
        end
        if not ability.actorId and not ability.actorIds and encounter and encounter.actors and #encounter.actors > 0 then
            return false
        end
    end

    if not stage then
        return true
    end

    if ability.stageId ~= nil then
        return ability.stageId == stage.id
    end
    if ability.stageIds then
        return contains(ability.stageIds, stage.id)
    end

    if encounter and encounter.stages and #encounter.stages > 0 then
        return false
    end
    return true
end

function Addon:GetAbilitiesForGuideFilter(encounter, stage, actor)
    local abilities = {}
    for _, ability in ipairs((encounter and encounter.abilities) or {}) do
        if self:AbilityMatchesGuideFilter(encounter, ability, stage, actor) then
            table.insert(abilities, ability)
        end
    end
    return abilities
end

function Addon:GetEncounter(encounterId)
    if not encounterId then
        return nil
    end
    return self.encounters and self.encounters[encounterId]
end

function Addon:GetRaid(raidId)
    if not raidId then
        return nil
    end
    return self.raids and self.raids[raidId]
end

function Addon:GetBossesForRaid(raidId)
    local bosses = {}
    for _, encounterId in ipairs(self.encounterOrder or {}) do
        local encounter = self.encounters[encounterId]
        if encounter and encounter.raidId == raidId then
            table.insert(bosses, encounter)
        end
    end
    return bosses
end

local function raidNameMatches(raid, instanceKey)
    if not raid or not instanceKey or instanceKey == "" then
        return false
    end

    if Utils.NormalizeKey(raid.id) == instanceKey or Utils.NormalizeKey(raid.name) == instanceKey or Utils.NormalizeKey(raid.shortName) == instanceKey then
        return true
    end

    for _, alias in ipairs(raid.instanceAliases or {}) do
        if Utils.NormalizeKey(alias) == instanceKey then
            return true
        end
    end
    return false
end

function Addon:FindRaidByInstance(instanceName, instanceId)
    local numericInstanceId = tonumber(instanceId)
    if numericInstanceId then
        for _, raidId in ipairs(self.raidOrder or {}) do
            local raid = self.raids and self.raids[raidId]
            if raid and tonumber(raid.instanceId) == numericInstanceId then
                return raidId
            end
        end
    end

    local instanceKey = Utils.NormalizeKey(instanceName)
    if instanceKey == "" then
        return nil
    end

    for _, raidId in ipairs(self.raidOrder or {}) do
        local raid = self.raids and self.raids[raidId]
        if raidNameMatches(raid, instanceKey) then
            return raidId
        end
    end
    return nil
end

function Addon:GetCurrentRaidId()
    if not GetInstanceInfo then
        return nil
    end

    local instanceName, instanceType, _, _, _, _, _, instanceId = GetInstanceInfo()
    if not instanceName or instanceName == "" then
        return nil
    end

    if instanceType and instanceType ~= "" and instanceType ~= "raid" then
        return nil
    end

    local raidId = self:FindRaidByInstance(instanceName, instanceId)
    if raidId then
        return raidId
    end

    if GetRealZoneText then
        return self:FindRaidByInstance(GetRealZoneText(), nil)
    end
    return nil
end

function Addon:FindEncounterByNpcId(npcId)
    return self.encounterByNpcId and self.encounterByNpcId[tonumber(npcId)]
end

function Addon:FindEncounterByUnit(unit)
    local npcId = Utils.GetUnitNpcId(unit)
    if npcId then
        return self:FindEncounterByNpcId(npcId)
    end
    return nil
end

function Addon:FindEncounterByAbility(spellId)
    local match = self.encounterByAbilityId and self.encounterByAbilityId[tonumber(spellId)]
    if match then
        return match.encounter, match.ability
    end
    return nil, nil
end

function Addon:CombatEventNpcMatchesEncounter(encounter, event)
    if not encounter or not event then
        return false
    end

    for _, guid in ipairs({ event.sourceGUID or false, event.destGUID or false }) do
        local npcId = Utils.GetNpcIdFromGUID(guid)
        if npcId then
            local npcEncounter = self:FindEncounterByNpcId(npcId)
            if npcEncounter and npcEncounter.id == encounter.id then
                return true
            end
        end
    end

    return false
end

local function actorMatchesNpcId(actor, npcId)
    npcId = tonumber(npcId)
    if not actor or not npcId then
        return false
    end
    if tonumber(actor.npcId) == npcId then
        return true
    end
    for _, actorNpcId in ipairs(actor.npcIds or {}) do
        if tonumber(actorNpcId) == npcId then
            return true
        end
    end
    return false
end

local function abilityRequiredActorIds(ability)
    local ids = {}
    if not ability then
        return ids
    end
    addUnique(ids, ability.requiredActorId)
    for _, actorId in ipairs(ability.requiredActorIds or {}) do
        addUnique(ids, actorId)
    end
    return ids
end

function Addon:CombatEventMatchesAbilityRequiredActors(encounter, ability, event)
    local requiredActorIds = abilityRequiredActorIds(ability)
    if #requiredActorIds == 0 then
        return true
    end
    if not encounter or not event then
        return false
    end

    for _, guid in ipairs({ event.sourceGUID or false, event.destGUID or false }) do
        local npcId = Utils.GetNpcIdFromGUID(guid)
        if npcId then
            for _, actorId in ipairs(requiredActorIds) do
                if actorMatchesNpcId(self:GetActorById(encounter, actorId), npcId) then
                    return true
                end
            end
        end
    end

    return false
end

function Addon:CombatEventHasNpc(event)
    if not event then
        return false
    end

    for _, guid in ipairs({ event.sourceGUID or false, event.destGUID or false }) do
        if Utils.GetNpcIdFromGUID(guid) then
            return true
        end
    end

    return false
end

function Addon:IsEncounterAllowedForCombatEvent(encounter, event)
    if not encounter then
        return false
    end

    local currentRaidId = self.GetCurrentRaidId and self:GetCurrentRaidId() or nil
    if currentRaidId then
        return currentRaidId == encounter.raidId
    end

    if GetInstanceInfo then
        local _, instanceType = GetInstanceInfo()
        if instanceType and instanceType ~= "" and instanceType ~= "none" then
            return false
        end
    end

    return event and self:CombatEventNpcMatchesEncounter(encounter, event) or false
end

function Addon:IsEncounterAllowedForAbilityEvent(encounter, event, ability)
    if not encounter or not self:IsEncounterAllowedForCombatEvent(encounter, event) then
        return false
    end

    local active = self.GetActiveEncounter and self:GetActiveEncounter() or nil
    if ability and ability.requiresActiveEncounter and (not active or active.id ~= encounter.id) then
        return false
    end

    if active and active.id == encounter.id then
        if event and self:CombatEventHasNpc(event) then
            if ability and not self:CombatEventMatchesAbilityRequiredActors(encounter, ability, event) then
                return false
            end
            return self:CombatEventNpcMatchesEncounter(encounter, event)
        end
        return not ability or self:CombatEventMatchesAbilityRequiredActors(encounter, ability, event)
    end

    if not event then
        return false
    end
    if ability and not self:CombatEventMatchesAbilityRequiredActors(encounter, ability, event) then
        return false
    end
    return self:CombatEventNpcMatchesEncounter(encounter, event)
end

function Addon:IsEncounterAllowedForLiveSurface(encounterOrId)
    local encounter = type(encounterOrId) == "table" and encounterOrId or (encounterOrId and self.GetEncounter and self:GetEncounter(encounterOrId) or nil)
    if not encounter then
        return false
    end

    local currentRaidId = self.GetCurrentRaidId and self:GetCurrentRaidId() or nil
    if currentRaidId then
        return currentRaidId == encounter.raidId
    end

    if GetInstanceInfo then
        local _, instanceType = GetInstanceInfo()
        if instanceType and instanceType ~= "" and instanceType ~= "none" then
            return false
        end
    end

    return false
end

function Addon:GetValidActiveEncounterForCombatEvent(event)
    local active = self.GetActiveEncounter and self:GetActiveEncounter() or nil
    if active and self:IsEncounterAllowedForAbilityEvent(active, event) then
        return active
    end
    return nil
end

function Addon:FindEncounterByCombatEventAbility(spellId, event)
    local numericSpellId = tonumber(spellId)
    if not numericSpellId then
        return nil, nil
    end

    local matches = self.encounterAbilityMatchesBySpellId and self.encounterAbilityMatchesBySpellId[numericSpellId] or nil
    if matches then
        for _, match in ipairs(matches) do
            if match.encounter and self:IsEncounterAllowedForAbilityEvent(match.encounter, event, match.ability) then
                return match.encounter, match.ability
            end
        end
    else
        local encounter, ability = self:FindEncounterByAbility(numericSpellId)
        if encounter and self:IsEncounterAllowedForAbilityEvent(encounter, event, ability) then
            return encounter, ability
        end
    end

    return nil, nil
end

function Addon:ClearActiveEncounterIfOutsideSupportedRaid()
    local active = self.GetActiveEncounter and self:GetActiveEncounter() or nil
    if not active then
        return false
    end
    if self:IsEncounterAllowedForCombatEvent(active, nil) then
        return false
    end
    self:ClearActiveEncounter()
    return true
end

function Addon:FindEncounterByAlias(query)
    local key = Utils.NormalizeKey(query)
    if key == "" then
        return nil
    end
    local compactKey = key:gsub("_", "")

    for _, encounterId in ipairs(self.encounterOrder or {}) do
        local encounter = self.encounters[encounterId]
        if encounter then
            for _, alias in ipairs(encounter.aliases or {}) do
                local normalized = Utils.NormalizeKey(alias)
                local compact = normalized:gsub("_", "")
                if normalized == key or normalized:find(key, 1, true) == 1 or compact == compactKey or compact:find(compactKey, 1, true) == 1 then
                    return encounter
                end
            end
        end
    end

    for _, encounterId in ipairs(self.encounterOrder or {}) do
        local encounter = self.encounters[encounterId]
        if encounter and Utils.NormalizeKey(encounter.name):find(key, 1, true) then
            return encounter
        end
    end

    return nil
end

function Addon:FindAbilityByAlias(encounter, query)
    if not encounter then
        return nil
    end

    local key = Utils.NormalizeKey(query)
    if key == "" then
        return nil
    end
    local compactKey = key:gsub("_", "")

    for _, ability in ipairs(encounter.abilities or {}) do
        for _, alias in ipairs(ability.aliases or {}) do
            local normalized = Utils.NormalizeKey(alias)
            local compact = normalized:gsub("_", "")
            if normalized == key or normalized:find(key, 1, true) == 1 or compact == compactKey or compact:find(compactKey, 1, true) == 1 then
                return ability
            end
        end
    end

    for _, ability in ipairs(encounter.abilities or {}) do
        if Utils.NormalizeKey(ability.name):find(key, 1, true) then
            return ability
        end
    end

    return nil
end
