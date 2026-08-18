local ADDON_NAME, ns = ...
local Addon = TbcRaidCoach

local function hasStages(encounter)
    local stages = Addon:GetEncounterStages(encounter)
    return stages and #stages > 0
end

local function actorExists(encounter, actorId)
    return Addon:GetActorById(encounter, actorId) ~= nil
end

local function stageExists(encounter, stageId)
    for _, stage in ipairs(Addon:GetEncounterStages(encounter)) do
        if stage.id == stageId then
            return true
        end
    end
    return false
end

local function checkAbilityReferences(encounter, ability, findings)
    if ability.actorId and not actorExists(encounter, ability.actorId) then
        table.insert(findings.errors, encounter.name .. " / " .. ability.name .. ": missing actor " .. ability.actorId)
    end
    for _, actorId in ipairs(ability.actorIds or {}) do
        if not actorExists(encounter, actorId) then
            table.insert(findings.errors, encounter.name .. " / " .. ability.name .. ": missing actor " .. actorId)
        end
    end

    if ability.stageId and not stageExists(encounter, ability.stageId) then
        table.insert(findings.errors, encounter.name .. " / " .. ability.name .. ": missing stage " .. ability.stageId)
    end
    for _, stageId in ipairs(ability.stageIds or {}) do
        if not stageExists(encounter, stageId) then
            table.insert(findings.errors, encounter.name .. " / " .. ability.name .. ": missing stage " .. stageId)
        end
    end
end

local function checkPhaseRuleReferences(encounter, findings)
    if not Addon.GetEncounterPhaseRules then
        return
    end
    local rules = Addon:GetEncounterPhaseRules(encounter)
    if not rules then
        return
    end

    for phaseId in pairs(rules.order or {}) do
        if not stageExists(encounter, phaseId) then
            table.insert(findings.errors, encounter.name .. " phase order: missing stage " .. tostring(phaseId))
        end
    end

    local groups = { rules.health, rules.casts, rules.deaths }
    for _, group in ipairs(groups) do
        for _, rule in pairs(group or {}) do
            if rule.phase and not stageExists(encounter, rule.phase) then
                table.insert(findings.errors, encounter.name .. " phase rule: missing stage " .. tostring(rule.phase))
            end
        end
    end
end

function Addon:RunDataAudit()
    local findings = {
        encounters = 0,
        abilities = 0,
        missingSpellIds = 0,
        missingStageTags = 0,
        missingActorTags = 0,
        missingRoleText = 0,
        missingDamage = 0,
        missingPhaseRules = 0,
        missingActorNpcIds = 0,
        duplicateSpellIds = 0,
        errors = {},
        warnings = {},
    }
    local spellOwners = {}

    for _, encounterId in ipairs(self.encounterOrder or {}) do
        local encounter = self:GetEncounter(encounterId)
        if encounter then
            findings.encounters = findings.encounters + 1
            if not encounter.metadata then
                table.insert(findings.warnings, encounter.name .. ": missing metadata")
            end
            local staged = hasStages(encounter)
            local stages = self:GetEncounterStages(encounter)
            if staged and #stages > 1 and self.GetEncounterPhaseRules and not self:GetEncounterPhaseRules(encounter) then
                findings.missingPhaseRules = findings.missingPhaseRules + 1
                table.insert(findings.warnings, encounter.name .. ": staged fight has no automatic phase rules")
            end
            for _, actor in ipairs(encounter.actors or {}) do
                if not actor.npcId and not actor.portraitNpcId and (not actor.npcIds or #actor.npcIds == 0) then
                    findings.missingActorNpcIds = findings.missingActorNpcIds + 1
                    table.insert(findings.warnings, encounter.name .. " / " .. tostring(actor.name or actor.id) .. ": actor has no NPC/model ID")
                end
            end
            for _, ability in ipairs(encounter.abilities or {}) do
                findings.abilities = findings.abilities + 1
                if not ability.spellIds or #ability.spellIds == 0 then
                    findings.missingSpellIds = findings.missingSpellIds + 1
                end
                if staged and not ability.stageId and not ability.stageIds then
                    findings.missingStageTags = findings.missingStageTags + 1
                end
                if encounter.actors and #encounter.actors > 0 and not ability.actorId and not ability.actorIds then
                    findings.missingActorTags = findings.missingActorTags + 1
                end
                if not ability.roleText then
                    findings.missingRoleText = findings.missingRoleText + 1
                end
                if not ability.damage and not ability.healing and not ability.impact then
                    findings.missingDamage = findings.missingDamage + 1
                end
                for _, spellId in ipairs(ability.spellIds or {}) do
                    local numericSpellId = tonumber(spellId)
                    if numericSpellId then
                        local owner = encounter.name .. " / " .. ability.name
                        if spellOwners[numericSpellId] and spellOwners[numericSpellId] ~= owner then
                            findings.duplicateSpellIds = findings.duplicateSpellIds + 1
                            table.insert(findings.warnings, "Spell ID " .. tostring(numericSpellId) .. " reused by " .. spellOwners[numericSpellId] .. " and " .. owner)
                        else
                            spellOwners[numericSpellId] = owner
                        end
                    end
                end
                checkAbilityReferences(encounter, ability, findings)
            end
            checkPhaseRuleReferences(encounter, findings)
        end
    end

    return findings
end

function Addon:GetDataAuditLines(limit)
    local audit = self:RunDataAudit()
    local lines = {
        "Encounter data audit:",
        "Encounters: " .. tostring(audit.encounters),
        "Abilities: " .. tostring(audit.abilities),
        "Missing spell IDs: " .. tostring(audit.missingSpellIds),
        "Missing stage tags: " .. tostring(audit.missingStageTags),
        "Missing actor tags: " .. tostring(audit.missingActorTags),
        "Missing role text: " .. tostring(audit.missingRoleText),
        "Missing damage/impact: " .. tostring(audit.missingDamage),
        "Staged fights without phase rules: " .. tostring(audit.missingPhaseRules),
        "Actors without NPC/model IDs: " .. tostring(audit.missingActorNpcIds),
        "Duplicate spell IDs: " .. tostring(audit.duplicateSpellIds),
        "Reference errors: " .. tostring(#audit.errors),
        "Warnings: " .. tostring(#audit.warnings),
    }

    limit = limit or 6
    if #audit.errors > 0 then
        table.insert(lines, "")
        table.insert(lines, "Errors:")
        for index = 1, math.min(limit, #audit.errors) do
            table.insert(lines, "- " .. audit.errors[index])
        end
    end
    if #audit.warnings > 0 then
        table.insert(lines, "")
        table.insert(lines, "Warnings:")
        for index = 1, math.min(limit, #audit.warnings) do
            table.insert(lines, "- " .. audit.warnings[index])
        end
    end
    return lines
end

function Addon:PrintDataAudit()
    for _, line in ipairs(self:GetDataAuditLines(10)) do
        self:Print(line)
    end
end
