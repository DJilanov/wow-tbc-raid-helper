local ADDON_NAME, ns = ...
local Addon = TbcRaidCoach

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

local phaseRules = {
    kaelthas = {
        health = {
            { pct = 50, phase = "gravity", note = "Kael reached 50%: Gravity Lapse phase." },
        },
        casts = {
            [35941] = { phase = "gravity", note = "Gravity Lapse detected." },
            [35966] = { phase = "gravity", note = "Gravity Lapse movement detected." },
            [36815] = { phase = "kael", note = "Shock Barrier/Pyroblast cycle detected." },
        },
        deaths = {
            [20064] = { phase = "advisors", note = "Thaladred defeated." },
            [20060] = { phase = "advisors", note = "Sanguinar defeated." },
            [20062] = { phase = "advisors", note = "Capernian defeated." },
            [20063] = { phase = "advisors", note = "Telonicus defeated." },
            [21268] = { phase = "weapons", note = "Weapon defeated." },
            [21269] = { phase = "weapons", note = "Weapon defeated." },
            [21270] = { phase = "weapons", note = "Weapon defeated." },
            [21271] = { phase = "weapons", note = "Weapon defeated." },
            [21272] = { phase = "weapons", note = "Weapon defeated." },
            [21273] = { phase = "weapons", note = "Weapon defeated." },
            [21274] = { phase = "weapons", note = "Weapon defeated." },
        },
    },
    vashj = {
        order = {
            phase_one = 1,
            shield = 2,
            final = 3,
        },
        health = {
            { pct = 70, phase = "shield", note = "Vashj near 70%: core/shield phase." },
            { pct = 50, phase = "final", note = "Vashj below 50%: final burn pressure." },
        },
        casts = {
            [38112] = { phase = "shield", note = "Tainted Core handoff detected." },
            [38132] = { phase = "shield", note = "Tainted Core phase mechanic detected." },
            [38575] = { phase = "final", note = "Toxic Spore detected." },
        },
    },
    illidan = {
        order = {
            opening = 1,
            flames = 2,
            demon_human = 3,
            final = 4,
        },
        health = {
            { pct = 65, phase = "flames", note = "Illidan near 65%: Flame of Azzinoth transition." },
            { pct = 30, phase = "final", note = "Illidan near 30%: Maiev and final burn." },
        },
        casts = {
            [40585] = { phase = "demon_human", note = "Dark Barrage detected." },
            [40683] = { phase = "final", note = "Final-phase enrage detected." },
            [40695] = { phase = "final", note = "Maiev cage detected." },
            [41083] = { phase = "demon_human", note = "Shadow Demon detected." },
            [41117] = { phase = "demon_human", note = "Shadow Demon detected." },
            [41131] = { phase = "flames", note = "Flame Burst detected." },
            [39857] = { phase = "flames", note = "Flame Blast detected." },
        },
    },
    leotheras = {
        order = {
            human = 1,
            demon = 1,
            final = 2,
        },
        health = {
            { pct = 15, phase = "final", note = "Leotheras near 15%: final split phase." },
        },
        casts = {
            [37640] = { phase = "human", note = "Whirlwind detected." },
            [37676] = { phase = "demon", note = "Inner Demon detected." },
            [37749] = { phase = "final", note = "Mind Control detected." },
        },
    },
    reliquary_of_souls = {
        order = {
            suffering = 1,
            desire = 2,
            anger = 3,
        },
        deaths = {
            [23418] = { phase = "desire", note = "Suffering ended; Desire next." },
            [23419] = { phase = "anger", note = "Desire ended; Anger next." },
        },
        casts = {
            [41426] = { phase = "desire", note = "Spirit Shock detected." },
            [41545] = { phase = "anger", note = "Soul Scream detected." },
        },
    },
    muru = {
        order = {
            phase_one = 1,
            entropius = 2,
        },
        deaths = {
            [25741] = { phase = "entropius", note = "M'uru defeated; Entropius phase." },
        },
        casts = {
            [45996] = { phase = "phase_one", note = "Darkness detected." },
            [46282] = { phase = "entropius", note = "Black Hole detected." },
        },
    },
    kalecgos = {
        order = {
            dragon_realm = 1,
            spectral_realm = 1,
            balance = 2,
        },
        health = {
            { pct = 10, phase = "balance", note = "Kalecgos low health: balance both realms." },
        },
        casts = {
            [46021] = { phase = "spectral_realm", note = "Spectral Realm portal detected." },
            [45018] = { phase = "dragon_realm", note = "Arcane Buffet detected." },
            [45029] = { phase = "spectral_realm", note = "Corrupting Strike detected." },
        },
    },
    eredar_twins = {
        order = {
            twins = 1,
            final_twin = 2,
        },
        deaths = {
            [25165] = { phase = "final_twin", note = "Sacrolash defeated; final twin phase." },
            [25166] = { phase = "final_twin", note = "Alythess defeated; final twin phase." },
        },
    },
}

local function npcIdFromGUID(guid)
    if type(guid) ~= "string" then
        return nil
    end
    local npcId = guid:match("Creature%-%d+%-%d+%-%d+%-%d+%-(%d+)%-") or guid:match("Vehicle%-%d+%-%d+%-%d+%-%d+%-(%d+)%-")
    return npcId and tonumber(npcId) or nil
end

local function stageExists(encounter, phaseId)
    if not encounter or not phaseId then
        return false
    end
    for _, stage in ipairs(Addon:GetEncounterStages(encounter)) do
        if stage.id == phaseId then
            return true
        end
    end
    return false
end

function Addon:SetEncounterPhase(phase, reason)
    if not self.state then
        self.state = {}
    end
    self.state.phase = phase or 1
    self.state.phaseReason = reason
    self.state.phaseUpdatedAt = GetTime and GetTime() or 0
end

function Addon:GetEncounterPhaseInfo()
    return {
        phase = self:GetEncounterPhase(),
        reason = self.state and self.state.phaseReason or nil,
        updatedAt = self.state and self.state.phaseUpdatedAt or nil,
    }
end

function Addon:GetEncounterPhaseRules(encounter)
    return encounter and phaseRules[encounter.id] or nil
end

function Addon:ApplyEncounterPhase(encounter, phaseId, reason)
    if not encounter or not phaseId then
        return false
    end
    if not stageExists(encounter, phaseId) then
        return false
    end
    local rules = self:GetEncounterPhaseRules(encounter)
    if rules and rules.order then
        local currentPhase = self:GetEncounterPhase()
        local currentRank = rules.order[currentPhase]
        local nextRank = rules.order[phaseId]
        if currentRank and nextRank and nextRank < currentRank then
            return false
        end
    end

    self:SetEncounterPhase(phaseId, reason)
    self.selectedGuidePhase = self.selectedGuidePhase or {}
    self.selectedGuidePhase[encounter.id] = phaseId
    if self.StartEncounterPhaseTimers then
        self:StartEncounterPhaseTimers(encounter, phaseId, reason)
    end
    return true
end

function Addon:UpdatePhaseFromHealth(encounter, unit)
    if not encounter or not unit or not UnitHealth or not UnitHealthMax then
        return false
    end
    local rules = self:GetEncounterPhaseRules(encounter)
    if not rules or not rules.health then
        return false
    end

    local maxHealth = UnitHealthMax(unit)
    if not maxHealth or maxHealth <= 0 then
        return false
    end
    local pct = (UnitHealth(unit) or maxHealth) / maxHealth * 100
    local matched
    for _, rule in ipairs(rules.health) do
        if pct <= rule.pct then
            if not matched or rule.pct < matched.pct then
                matched = rule
            end
        end
    end
    if matched then
        return self:ApplyEncounterPhase(encounter, matched.phase, matched.note or ("health <= " .. tostring(matched.pct) .. "%"))
    end
    return false
end

function Addon:UpdatePhaseFromCombatLog(encounter, ability, event)
    if not encounter or not event then
        return false
    end
    local rules = self:GetEncounterPhaseRules(encounter)
    if not rules then
        return false
    end

    local rule
    if event.subevent == "UNIT_DIED" and rules.deaths then
        rule = rules.deaths[npcIdFromGUID(event.destGUID)]
    elseif rules.casts and event.spellId then
        rule = rules.casts[tonumber(event.spellId)]
    end

    if rule then
        return self:ApplyEncounterPhase(encounter, rule.phase, rule.note)
    end

    if ability and ability.stageIds and #ability.stageIds == 1 and not contains(ability.stageIds, self:GetEncounterPhase()) then
        return self:ApplyEncounterPhase(encounter, ability.stageIds[1], "mechanic stage tag: " .. tostring(ability.name or ability.id))
    end
    return false
end
