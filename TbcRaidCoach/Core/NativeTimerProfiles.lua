local ADDON_NAME, ns = ...
local Addon = TbcRaidCoach

local MAX_GENERATED_TIMERS = 8

Addon.generatedEncounterTimerSpecs = Addon.generatedEncounterTimerSpecs or {}

local PRIORITY_INTERVALS = {
    personal_lethal = 30,
    personal_danger = 34,
    survival = 38,
    assigned_due = 45,
    role_warning = 40,
    timer = 45,
    info = 55,
}

local function normalize(value)
    if Addon.Utils and Addon.Utils.NormalizeKey then
        return Addon.Utils.NormalizeKey(value)
    end
    value = tostring(value or ""):lower()
    value = value:gsub("[^a-z0-9]+", "_")
    return value:gsub("^_+", ""):gsub("_+$", "")
end

local function simpleHash(value)
    local text = tostring(value or "")
    local total = 0
    for index = 1, #text do
        total = total + string.byte(text, index) * index
    end
    return total
end

local function numericValue(value)
    if type(value) == "number" then
        return value
    end
    if type(value) ~= "string" then
        return nil
    end
    local minutes = value:match("(%d+%.?%d*)%s*m")
    if minutes then
        return tonumber(minutes) * 60
    end
    local seconds = value:match("(%d+%.?%d*)%s*s")
    if seconds then
        return tonumber(seconds)
    end
    return tonumber(value:match("(%d+%.?%d*)"))
end

local function timedField(ability)
    if not ability then
        return nil
    end
    return numericValue(ability.castInterval)
        or numericValue(ability.cooldown)
        or numericValue(ability.frequency)
        or numericValue(ability.timing)
        or numericValue(ability.timer)
end

local function shouldGenerateAbilityTimer(ability)
    if not ability then
        return false
    end
    if timedField(ability) then
        return true
    end
    local priority = ability.priority or "info"
    return priority == "personal_lethal"
        or priority == "personal_danger"
        or priority == "survival"
        or priority == "assigned_due"
        or priority == "role_warning"
end

local function firstStageId(encounter)
    local stage = encounter and encounter.stages and encounter.stages[1]
    return stage and stage.id or nil
end

local function startsOnForAbility(encounter, ability)
    local stageId = ability and ability.stageIds and ability.stageIds[1]
    if stageId and stageId ~= firstStageId(encounter) then
        return "phase:" .. tostring(stageId)
    end
    return "engage"
end

local function generatedInterval(encounter, ability)
    local interval = timedField(ability)
    if interval and interval >= 3 then
        return interval
    end
    local base = PRIORITY_INTERVALS[ability.priority or "info"] or PRIORITY_INTERVALS.info
    local spread = simpleHash(tostring(encounter and encounter.id or "") .. ":" .. tostring(ability.id or ability.name)) % 11
    return base + spread
end

local function generatedDelay(encounter, ability, interval, index)
    local explicit = numericValue(ability.firstTimer) or numericValue(ability.firstDelay) or numericValue(ability.firstAt)
    if explicit and explicit > 0 then
        return explicit
    end
    local stagger = 8 + ((index - 1) % 5) * 4
    if ability.priority == "personal_lethal" or ability.priority == "personal_danger" then
        stagger = math.max(6, stagger - 3)
    end
    return math.min(math.max(5, interval * 0.72), stagger + (simpleHash(ability.id or ability.name) % 5))
end

local function abilityIcon(ability)
    local spellId = ability and ability.spellIds and ability.spellIds[1]
    if spellId then
        return spellId
    end
    return "Interface\\Icons\\INV_Misc_QuestionMark"
end

local function buildGeneratedSpecs(addon, encounter)
    local specs = {}
    local explicitByAbility = {}
    for _, spec in ipairs((addon.encounterTimerSpecs and addon.encounterTimerSpecs[encounter.id]) or {}) do
        if spec.abilityId then
            explicitByAbility[tostring(spec.abilityId)] = true
        end
    end

    local candidates = {}
    for _, ability in ipairs(encounter.abilities or {}) do
        if ability.id and not explicitByAbility[tostring(ability.id)] and shouldGenerateAbilityTimer(ability) then
            table.insert(candidates, ability)
        end
    end
    table.sort(candidates, function(left, right)
        local leftPriority = addon.GetAlertPriority and addon:GetAlertPriority(left.priority) or 0
        local rightPriority = addon.GetAlertPriority and addon:GetAlertPriority(right.priority) or 0
        if leftPriority == rightPriority then
            return tostring(left.name or left.id) < tostring(right.name or right.id)
        end
        return leftPriority > rightPriority
    end)

    for index, ability in ipairs(candidates) do
        if #specs >= MAX_GENERATED_TIMERS then
            break
        end
        local interval = generatedInterval(encounter, ability)
        local delay = generatedDelay(encounter, ability, interval, index)
        table.insert(specs, {
            id = "generated:" .. normalize(ability.id or ability.name),
            abilityId = ability.id,
            label = ability.name or ability.id,
            icon = abilityIcon(ability),
            startsOn = startsOnForAbility(encounter, ability),
            delay = delay,
            repeatEvery = interval,
            soonAt = math.min(8, math.max(3, interval / 6)),
            emphasizeAt = math.min(12, math.max(6, interval / 4)),
            priority = ability.priority or "timer",
            source = "TRC native scaffold",
            generated = true,
            detail = "Generated from guide data until local pull evidence or a hand-seeded timer profile improves it.",
        })
    end
    return specs
end

function Addon:GetGeneratedEncounterTimerSpecs(encounterOrId)
    local encounter = type(encounterOrId) == "table" and encounterOrId or (self.GetEncounter and self:GetEncounter(encounterOrId) or nil)
    if not encounter then
        return {}
    end
    if not self.generatedEncounterTimerSpecs[encounter.id] then
        self.generatedEncounterTimerSpecs[encounter.id] = buildGeneratedSpecs(self, encounter)
    end
    return self.generatedEncounterTimerSpecs[encounter.id]
end

function Addon:ResetGeneratedEncounterTimerSpecs(encounterId)
    if encounterId then
        self.generatedEncounterTimerSpecs[encounterId] = nil
    else
        self.generatedEncounterTimerSpecs = {}
    end
end
