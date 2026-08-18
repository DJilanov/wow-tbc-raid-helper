local ADDON_NAME, ns = ...
local Addon = TbcRaidCoach

Addon.modelTuning = Addon.modelTuning or {}

local function tuning(encounterId, values)
    Addon.modelTuning[encounterId] = Addon.modelTuning[encounterId] or {}
    Addon.modelTuning[encounterId].default = values
end

local function actor(encounterId, actorId, values)
    Addon.modelTuning[encounterId] = Addon.modelTuning[encounterId] or {}
    Addon.modelTuning[encounterId].actors = Addon.modelTuning[encounterId].actors or {}
    Addon.modelTuning[encounterId].actors[actorId] = values
end

local function stage(encounterId, stageId, values)
    Addon.modelTuning[encounterId] = Addon.modelTuning[encounterId] or {}
    Addon.modelTuning[encounterId].stages = Addon.modelTuning[encounterId].stages or {}
    Addon.modelTuning[encounterId].stages[stageId] = values
end

function Addon:GetModelTuning(encounter, subject)
    if not encounter then
        return {}
    end

    local tuningSet = self.modelTuning and self.modelTuning[encounter.id] or nil
    local values = self.Utils.CopyTable((tuningSet and tuningSet.default) or encounter.modelTuning or {})
    if subject then
        local subjectValues = subject.modelTuning
        if tuningSet and subject.id then
            if tuningSet.actors and tuningSet.actors[subject.id] then
                subjectValues = tuningSet.actors[subject.id]
            elseif tuningSet.stages and tuningSet.stages[subject.id] then
                subjectValues = tuningSet.stages[subject.id]
            end
        end
        if subjectValues then
            for key, value in pairs(subjectValues) do
                values[key] = value
            end
        end
    end
    local override = self.GetModelTuningOverride and self:GetModelTuningOverride(encounter, subject) or nil
    if override then
        for key, value in pairs(override) do
            values[key] = value
        end
    end
    return values
end

-- Broad defaults for large TBC models. These are conservative so they keep more
-- of the body in-frame without needing perfect per-display-id camera data.
tuning("rage_winterchill", { camDistanceScale = 3.1, rotation = 0.18, position = { 0, 0, -0.08 } })
tuning("gruul", { camDistanceScale = 3.4, rotation = 0.28, position = { 0, 0, -0.12 } })
tuning("magtheridon", { camDistanceScale = 3.6, rotation = 0.22, position = { 0, 0, -0.14 } })
tuning("nightbane", { camDistanceScale = 3.6, rotation = 0.28, position = { 0, 0, -0.18 } })
tuning("hydross", { camDistanceScale = 3.1, rotation = 0.22, position = { 0, 0, -0.1 } })
tuning("lurker_below", { camDistanceScale = 3.6, rotation = 0.24, position = { 0, 0, -0.16 } })
tuning("morogrim_tidewalker", { camDistanceScale = 3.5, rotation = 0.22, position = { 0, 0, -0.15 } })
tuning("vashj", { camDistanceScale = 2.45, rotation = 0.28, position = { 0, 0, -0.04 } })
tuning("kalecgos", { camDistanceScale = 3.8, rotation = 0.35, position = { 0, 0, -0.2 } })
tuning("felmyst", { camDistanceScale = 3.8, rotation = 0.3, position = { 0, 0, -0.2 } })
tuning("kiljaeden", { camDistanceScale = 3.1, rotation = 0.2, position = { 0, 0, -0.1 } })

actor("kaelthas", "weapons", { camDistanceScale = 2.25, rotation = 0.45, position = { 0, 0, 0 } })
actor("kaelthas", "phoenix", { camDistanceScale = 2.8, rotation = 0.25, position = { 0, 0, -0.08 } })
actor("hydross", "pure_spawn", { camDistanceScale = 2.55, rotation = 0.24, position = { 0, 0, -0.02 } })
actor("hydross", "tainted_spawn", { camDistanceScale = 2.55, rotation = 0.24, position = { 0, 0, -0.02 } })
actor("lurker_below", "ambusher", { camDistanceScale = 2.2, rotation = 0.25, position = { 0, 0, 0 } })
actor("lurker_below", "guardian", { camDistanceScale = 2.4, rotation = 0.25, position = { 0, 0, -0.02 } })
actor("leotheras", "spellbinder", { camDistanceScale = 2.25, rotation = 0.2, position = { 0, 0, 0 } })
actor("leotheras", "demon", { camDistanceScale = 3.0, rotation = 0.18, position = { 0, 0, -0.08 } })
actor("leotheras", "shadow", { camDistanceScale = 3.0, rotation = 0.18, position = { 0, 0, -0.08 } })
actor("fathomlord_karathress", "spitfire_totem", { camDistanceScale = 1.7, rotation = 0.32, position = { 0, 0, 0.05 } })
actor("fathomlord_karathress", "fathom_lurker", { camDistanceScale = 2.25, rotation = 0.25, position = { 0, 0, -0.02 } })
actor("fathomlord_karathress", "fathom_sporebat", { camDistanceScale = 2.3, rotation = 0.35, position = { 0, 0, 0 } })
actor("morogrim_tidewalker", "murloc_wave", { camDistanceScale = 2.2, rotation = 0.25, position = { 0, 0, 0 } })
actor("morogrim_tidewalker", "water_globule", { camDistanceScale = 1.9, rotation = 0.25, position = { 0, 0, 0.05 } })
actor("vashj", "enchanted_elemental", { camDistanceScale = 2.35, rotation = 0.25, position = { 0, 0, -0.02 } })
actor("vashj", "tainted_elemental", { camDistanceScale = 2.35, rotation = 0.25, position = { 0, 0, -0.02 } })
actor("vashj", "coilfang_elite", { camDistanceScale = 2.55, rotation = 0.24, position = { 0, 0, -0.04 } })
actor("vashj", "coilfang_strider", { camDistanceScale = 3.15, rotation = 0.24, position = { 0, 0, -0.12 } })
actor("vashj", "toxic_sporebat", { camDistanceScale = 2.3, rotation = 0.35, position = { 0, 0, 0 } })
actor("high_king_maulgar", "wild_fel_stalker", { camDistanceScale = 2.1, rotation = 0.25, position = { 0, 0, 0 } })
actor("muru", "entropius", { camDistanceScale = 3.25, rotation = 0.24, position = { 0, 0, -0.12 } })
actor("kalecgos", "kalecgos", { camDistanceScale = 3.8, rotation = 0.35, position = { 0, 0, -0.2 } })
actor("kalecgos", "sathrovarr", { camDistanceScale = 3.0, rotation = 0.22, position = { 0, 0, -0.1 } })

stage("kaelthas", "weapons", { camDistanceScale = 2.25, rotation = 0.45, position = { 0, 0, 0 } })
stage("illidan", "opening", { camDistanceScale = 3.0, rotation = 0.18, position = { 0, 0, -0.08 } })
stage("illidan", "flames", { camDistanceScale = 3.2, rotation = 0.22, position = { 0, 0, -0.12 } })
stage("illidan", "demon_human", { camDistanceScale = 3.0, rotation = 0.18, position = { 0, 0, -0.08 } })
stage("illidan", "final", { camDistanceScale = 3.0, rotation = 0.18, position = { 0, 0, -0.08 } })
stage("kalecgos", "dragon_realm", { camDistanceScale = 3.8, rotation = 0.35, position = { 0, 0, -0.2 } })
stage("kalecgos", "balance", { camDistanceScale = 3.8, rotation = 0.35, position = { 0, 0, -0.2 } })
