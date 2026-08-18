local ADDON_NAME, ns = ...
local Addon = TbcRaidCoach

local function serverNow()
    if GetServerTime then
        return GetServerTime()
    end
    return math.floor(GetTime and GetTime() or 0)
end

local function clientNow()
    return GetTime and GetTime() or 0
end

local function newPullId(startedServerAt, startedAt)
    return tostring(startedServerAt or serverNow()) .. ":" .. tostring(math.floor((startedAt or clientNow()) * 1000))
end

local function newPull()
    local startedAt = clientNow()
    local startedServerAt = serverNow()
    return {
        encounterId = nil,
        pullId = newPullId(startedServerAt, startedAt),
        startedAt = startedAt,
        startedServerAt = startedServerAt,
        deaths = {},
        avoidable = {},
        damageByAbility = {},
        analytics = {
            bossDamageToPlayers = {
                total = 0,
                count = 0,
                max = 0,
                mitigated = 0,
                raw = 0,
                crushingCount = 0,
                crushingMax = 0,
                blocked = 0,
                absorbed = 0,
                resisted = 0,
                criticalCount = 0,
                glancingCount = 0,
                byType = {},
                hitRows = {},
                byPlayer = {},
            },
            raidDamageToBoss = {
                total = 0,
                count = 0,
                byPlayer = {},
                bySpell = {},
                byTarget = {},
            },
            raidHealing = {
                total = 0,
                overheal = 0,
                count = 0,
                byPlayer = {},
            },
            interrupts = {
                total = 0,
                byPlayer = {},
                bySpell = {},
                rows = {},
            },
            dispels = {
                total = 0,
                byPlayer = {},
                bySpell = {},
                rows = {},
            },
            crowdControlBreaks = {
                total = 0,
                byPlayer = {},
                bySpell = {},
                rows = {},
            },
            bossCasts = {
                total = 0,
                bySpell = {},
                rows = {},
            },
            cooldowns = {
                total = 0,
                byPlayer = {},
                bySpell = {},
                byKind = {},
                rows = {},
            },
        },
        missedSurvival = 0,
    }
end

Addon.pull = Addon.pull or newPull()

function Addon:StartPullTracking(encounterId)
    self.pull = newPull()
    self.pull.encounterId = encounterId
    self.pull.pullId = tostring(encounterId or "unknown") .. ":" .. tostring(self.pull.pullId)
end

function Addon:RecordPullDamage(encounter, ability, destName, amount)
    if not encounter or not ability then
        return
    end

    if not self.pull or self.pull.encounterId ~= encounter.id then
        self:StartPullTracking(encounter.id)
    end

    local key = ability.id
    local damage = self.pull.damageByAbility[key] or {
        name = ability.name,
        count = 0,
        amount = 0,
        players = {},
    }
    damage.count = damage.count + 1
    damage.amount = damage.amount + (tonumber(amount) or 0)
    if destName then
        damage.players[destName] = (damage.players[destName] or 0) + 1
    end
    self.pull.damageByAbility[key] = damage

    if ability.priority == "personal_lethal" or ability.priority == "personal_danger" then
        local avoidable = self.pull.avoidable[key] or {
            name = ability.name,
            count = 0,
            players = {},
        }
        avoidable.count = avoidable.count + 1
        if destName then
            avoidable.players[destName] = (avoidable.players[destName] or 0) + 1
        end
        self.pull.avoidable[key] = avoidable
    end
end

local function band(flags, flag)
    if not flags or not flag then
        return false
    end
    if bit and bit.band then
        return bit.band(flags, flag) ~= 0
    end
    if bit32 and bit32.band then
        return bit32.band(flags, flag) ~= 0
    end
    return false
end

local function isPlayerFlags(flags)
    return band(flags, COMBATLOG_OBJECT_TYPE_PLAYER)
end

local function isPetOrGuardianFlags(flags)
    return band(flags, COMBATLOG_OBJECT_TYPE_PET) or band(flags, COMBATLOG_OBJECT_TYPE_GUARDIAN)
end

local function normalizedUnitName(unit)
    if not UnitName or not unit then
        return nil
    end
    local name, realm = UnitName(unit)
    if not name or name == "" then
        return nil
    end
    if realm and realm ~= "" then
        return name .. "-" .. realm
    end
    return name
end

local function ownerNameForPetGUID(guid)
    if not guid or not UnitGUID then
        return nil
    end
    if UnitGUID("pet") == guid then
        return normalizedUnitName("player")
    end
    if IsInRaid and IsInRaid() and GetNumGroupMembers then
        for index = 1, GetNumGroupMembers() do
            local unit = "raid" .. tostring(index)
            if UnitGUID(unit .. "pet") == guid then
                return normalizedUnitName(unit)
            end
        end
    elseif IsInGroup and IsInGroup() and GetNumGroupMembers then
        for index = 1, GetNumGroupMembers() - 1 do
            local unit = "party" .. tostring(index)
            if UnitGUID(unit .. "pet") == guid then
                return normalizedUnitName(unit)
            end
        end
    end
    return nil
end

local function combatLogPlayerName(guid, name, flags)
    if isPlayerFlags(flags) then
        return name or "Unknown", false
    end
    if isPetOrGuardianFlags(flags) then
        local owner = ownerNameForPetGUID(guid)
        if owner then
            return owner, true
        end
        if name and name ~= "" then
            return "Pet: " .. tostring(name), true
        end
    end
    return nil, false
end

local trackedCooldownsBySpellId = {
    [871] = { label = "Shield Wall", kind = "tank" },
    [12975] = { label = "Last Stand", kind = "tank" },
    [22812] = { label = "Barkskin", kind = "personal" },
    [10278] = { label = "Blessing of Protection", kind = "external" },
    [633] = { label = "Lay on Hands", kind = "external" },
    [33206] = { label = "Pain Suppression", kind = "external" },
    [974] = { label = "Earth Shield", kind = "tank" },
    [31224] = { label = "Cloak of Shadows", kind = "personal" },
    [2825] = { label = "Bloodlust", kind = "raid dps" },
    [32182] = { label = "Heroism", kind = "raid dps" },
    [10060] = { label = "Power Infusion", kind = "raid dps" },
    [34477] = { label = "Misdirection", kind = "threat" },
    [29166] = { label = "Innervate", kind = "mana" },
    [16190] = { label = "Mana Tide Totem", kind = "mana" },
    [20484] = { label = "Rebirth", kind = "battle res" },
    [20707] = { label = "Soulstone Resurrection", kind = "battle res" },
    [20748] = { label = "Rebirth", kind = "battle res" },
    [20752] = { label = "Rebirth", kind = "battle res" },
    [20755] = { label = "Rebirth", kind = "battle res" },
    [20756] = { label = "Rebirth", kind = "battle res" },
    [26994] = { label = "Rebirth", kind = "battle res" },
}

local trackedCooldownNameHints = {
    ["shield wall"] = { label = "Shield Wall", kind = "tank" },
    ["last stand"] = { label = "Last Stand", kind = "tank" },
    ["barkskin"] = { label = "Barkskin", kind = "personal" },
    ["blessing of protection"] = { label = "Blessing of Protection", kind = "external" },
    ["lay on hands"] = { label = "Lay on Hands", kind = "external" },
    ["pain suppression"] = { label = "Pain Suppression", kind = "external" },
    ["earth shield"] = { label = "Earth Shield", kind = "tank" },
    ["cloak of shadows"] = { label = "Cloak of Shadows", kind = "personal" },
    ["bloodlust"] = { label = "Bloodlust", kind = "raid dps" },
    ["heroism"] = { label = "Heroism", kind = "raid dps" },
    ["power infusion"] = { label = "Power Infusion", kind = "raid dps" },
    ["misdirection"] = { label = "Misdirection", kind = "threat" },
    ["innervate"] = { label = "Innervate", kind = "mana" },
    ["mana tide"] = { label = "Mana Tide Totem", kind = "mana" },
    ["rebirth"] = { label = "Rebirth", kind = "battle res" },
    ["soulstone"] = { label = "Soulstone", kind = "battle res" },
}

local function trackedCooldownInfo(spellId, spellName)
    local byId = trackedCooldownsBySpellId[tonumber(spellId or 0)]
    if byId then
        return byId
    end
    local normalized = tostring(spellName or ""):lower()
    for hint, info in pairs(trackedCooldownNameHints) do
        if normalized:find(hint, 1, true) then
            return info
        end
    end
    return nil
end

local function npcIdFromGuid(guid)
    guid = tostring(guid or "")
    local parts = { strsplit("-", guid) }
    return tonumber(parts[6])
end

local function encounterNpcSet(encounter)
    local set = {}
    for _, npcId in ipairs(encounter and encounter.npcIds or {}) do
        set[tonumber(npcId)] = true
    end
    for _, actor in ipairs(encounter and encounter.actors or {}) do
        if actor.npcId then
            set[tonumber(actor.npcId)] = true
        end
        for _, npcId in ipairs(actor.npcIds or {}) do
            set[tonumber(npcId)] = true
        end
    end
    return set
end

local function isEncounterUnit(encounter, guid, name)
    if not encounter then
        return false
    end
    local npcId = npcIdFromGuid(guid)
    if npcId and encounterNpcSet(encounter)[npcId] then
        return true
    end
    name = tostring(name or "")
    if name ~= "" and name == tostring(encounter.name or "") then
        return true
    end
    for _, actor in ipairs(encounter.actors or {}) do
        if name ~= "" and name == tostring(actor.name or "") then
            return true
        end
    end
    return false
end

local function ensurePlayerBucket(map, playerName)
    playerName = tostring(playerName or "Unknown")
    local bucket = map[playerName]
    if not bucket then
        bucket = {
            total = 0,
            count = 0,
            max = 0,
            mitigated = 0,
            raw = 0,
            crushingCount = 0,
            crushingMax = 0,
            blocked = 0,
            absorbed = 0,
            resisted = 0,
            criticalCount = 0,
            glancingCount = 0,
            byType = {},
        }
        map[playerName] = bucket
    end
    return bucket
end

local function ensureDoneBucket(map, playerName)
    playerName = tostring(playerName or "Unknown")
    local bucket = map[playerName]
    if not bucket then
        bucket = {
            total = 0,
            count = 0,
            overheal = 0,
            max = 0,
            firstAt = nil,
            lastAt = nil,
            petDamage = 0,
            bySpell = {},
            byTarget = {},
        }
        map[playerName] = bucket
    end
    return bucket
end

local function ensureMetricBucket(map, key, label, id)
    key = tostring(key or label or "unknown")
    local bucket = map[key]
    if not bucket then
        bucket = {
            id = id,
            name = label or key,
            total = 0,
            count = 0,
            max = 0,
        }
        map[key] = bucket
    end
    if label and label ~= "" then
        bucket.name = label
    end
    if id and not bucket.id then
        bucket.id = id
    end
    return bucket
end

local function hitTypeForEvent(event)
    if event.crushing then
        return "crushing"
    elseif event.critical then
        return "critical"
    elseif event.glancing then
        return "glancing"
    elseif (tonumber(event.blocked) or 0) > 0 then
        return "blocked"
    elseif (tonumber(event.absorbed) or 0) > 0 then
        return "absorbed"
    elseif (tonumber(event.resisted) or 0) > 0 then
        return "resisted"
    end
    return "normal"
end

local function addMetricAmount(map, key, label, id, amount)
    local bucket = ensureMetricBucket(map, key, label, id)
    amount = tonumber(amount) or 0
    bucket.total = (tonumber(bucket.total) or 0) + amount
    bucket.count = (tonumber(bucket.count) or 0) + 1
    bucket.max = math.max(tonumber(bucket.max) or 0, amount)
    return bucket
end

local function capRows(rows, limit)
    while #rows > limit do
        table.remove(rows, 1)
    end
end

local function recordEvidenceBucket(bucket, event, spellId, spellName, sourcePlayerName)
    if not bucket or not event then
        return
    end
    sourcePlayerName = tostring(sourcePlayerName or event.sourceName or "Unknown")
    spellName = spellName or event.extraSpellName or event.spellName or "Unknown spell"
    spellId = spellId or event.extraSpellId or event.spellId
    bucket.total = (tonumber(bucket.total) or 0) + 1
    addMetricAmount(bucket.byPlayer, sourcePlayerName, sourcePlayerName, nil, 1)
    addMetricAmount(bucket.bySpell, spellId or spellName, spellName, spellId, 1)
    bucket.rows = bucket.rows or {}
    table.insert(bucket.rows, {
        at = clientNow(),
        subevent = event.subevent,
        sourceName = sourcePlayerName,
        destName = event.destName,
        spellId = event.spellId,
        spellName = event.spellName,
        extraSpellId = event.extraSpellId,
        extraSpellName = event.extraSpellName,
    })
    capRows(bucket.rows, 30)
end

local function shortCombatName(name)
    name = tostring(name or "")
    return name:match("^([^-]+)") or name
end

local function recordTankHitRow(bossDamage, event, amount, raw, mitigated, hitType)
    bossDamage.hitRows = bossDamage.hitRows or {}
    table.insert(bossDamage.hitRows, {
        at = clientNow(),
        sourceName = event.sourceName,
        destName = event.destName,
        spellId = event.spellId,
        spellName = event.spellName or (event.subevent == "SWING_DAMAGE" and "Melee") or "Damage",
        amount = amount,
        raw = raw,
        mitigated = mitigated,
        blocked = tonumber(event.blocked) or 0,
        absorbed = tonumber(event.absorbed) or 0,
        resisted = tonumber(event.resisted) or 0,
        hitType = hitType,
    })
    table.sort(bossDamage.hitRows, function(left, right)
        return (tonumber(left.amount) or 0) > (tonumber(right.amount) or 0)
    end)
    capRows(bossDamage.hitRows, 24)
end

local function recordCooldownOutcomeDamage(analytics, destName, amount, raw, hitType)
    local cooldowns = analytics and analytics.cooldowns
    if not cooldowns or not cooldowns.rows then
        return
    end
    local now = clientNow()
    local target = shortCombatName(destName)
    for index = #cooldowns.rows, 1, -1 do
        local row = cooldowns.rows[index]
        if row then
            local age = now - (tonumber(row.at) or now)
            if age > 12 then
                break
            end
            local rowTarget = shortCombatName(row.targetName or row.sourceName)
            local rowSource = shortCombatName(row.sourceName)
            if target ~= "" and (target == rowTarget or target == rowSource) then
                row.followupHits = (tonumber(row.followupHits) or 0) + 1
                row.followupDamage = (tonumber(row.followupDamage) or 0) + (tonumber(amount) or 0)
                row.followupRaw = (tonumber(row.followupRaw) or 0) + (tonumber(raw) or tonumber(amount) or 0)
                row.followupMax = math.max(tonumber(row.followupMax) or 0, tonumber(amount) or 0)
                row.lastHitType = hitType or row.lastHitType
            end
        end
    end
end

local function recordPullCooldown(analytics, event, sourcePlayerName)
    local info = trackedCooldownInfo(event.spellId, event.spellName)
    if not info then
        return false
    end
    local cooldowns = analytics.cooldowns or newPull().analytics.cooldowns
    analytics.cooldowns = cooldowns
    local spellName = info.label or event.spellName or "Cooldown"
    local kind = info.kind or "cooldown"
    local targetName = event.destName or sourcePlayerName
    cooldowns.total = (tonumber(cooldowns.total) or 0) + 1
    addMetricAmount(cooldowns.byPlayer, sourcePlayerName, sourcePlayerName, nil, 1)
    addMetricAmount(cooldowns.bySpell, event.spellId or spellName, spellName, event.spellId, 1)
    addMetricAmount(cooldowns.byKind, kind, kind, nil, 1)
    cooldowns.rows = cooldowns.rows or {}
    table.insert(cooldowns.rows, {
        at = clientNow(),
        sourceName = sourcePlayerName,
        targetName = targetName,
        spellId = event.spellId,
        spellName = spellName,
        kind = kind,
        followupHits = 0,
        followupDamage = 0,
        followupRaw = 0,
        followupMax = 0,
    })
    capRows(cooldowns.rows, 30)
    return true
end

function Addon:RecordPullAnalyticsEvent(event)
    local encounter = self:GetActiveEncounter()
    if not encounter or not event then
        return
    end
    if not self.pull or self.pull.encounterId ~= encounter.id then
        self:StartPullTracking(encounter.id)
    end

    local analytics = self.pull.analytics or newPull().analytics
    self.pull.analytics = analytics
    local amount = tonumber(event.amount) or 0

    local sourceIsBoss = isEncounterUnit(encounter, event.sourceGUID, event.sourceName)
    local destIsBoss = isEncounterUnit(encounter, event.destGUID, event.destName)
    local sourcePlayerName, sourceIsPet = combatLogPlayerName(event.sourceGUID, event.sourceName, event.sourceFlags)
    local sourceIsPlayer = sourcePlayerName ~= nil
    local destIsPlayer = isPlayerFlags(event.destFlags)

    if event.damageEvent and sourceIsBoss and destIsPlayer then
        if amount <= 0 then
            return
        end
        local mitigated = (tonumber(event.blocked) or 0) + (tonumber(event.absorbed) or 0) + (tonumber(event.resisted) or 0)
        local raw = amount + mitigated
        local hitType = hitTypeForEvent(event)
        local bossDamage = analytics.bossDamageToPlayers
        bossDamage.total = (bossDamage.total or 0) + amount
        bossDamage.count = (bossDamage.count or 0) + 1
        bossDamage.max = math.max(tonumber(bossDamage.max) or 0, amount)
        bossDamage.mitigated = (bossDamage.mitigated or 0) + mitigated
        bossDamage.raw = (bossDamage.raw or 0) + raw
        bossDamage.blocked = (tonumber(bossDamage.blocked) or 0) + (tonumber(event.blocked) or 0)
        bossDamage.absorbed = (tonumber(bossDamage.absorbed) or 0) + (tonumber(event.absorbed) or 0)
        bossDamage.resisted = (tonumber(bossDamage.resisted) or 0) + (tonumber(event.resisted) or 0)
        if event.critical then
            bossDamage.criticalCount = (tonumber(bossDamage.criticalCount) or 0) + 1
        end
        if event.glancing then
            bossDamage.glancingCount = (tonumber(bossDamage.glancingCount) or 0) + 1
        end
        addMetricAmount(bossDamage.byType, hitType, hitType, nil, amount)
        recordTankHitRow(bossDamage, event, amount, raw, mitigated, hitType)
        recordCooldownOutcomeDamage(analytics, event.destName, amount, raw, hitType)
        if event.crushing then
            bossDamage.crushingCount = (bossDamage.crushingCount or 0) + 1
            bossDamage.crushingMax = math.max(tonumber(bossDamage.crushingMax) or 0, amount)
        end

        local player = ensurePlayerBucket(bossDamage.byPlayer, event.destName)
        player.total = player.total + amount
        player.count = player.count + 1
        player.max = math.max(player.max or 0, amount)
        player.mitigated = (player.mitigated or 0) + mitigated
        player.raw = (player.raw or 0) + raw
        player.blocked = (tonumber(player.blocked) or 0) + (tonumber(event.blocked) or 0)
        player.absorbed = (tonumber(player.absorbed) or 0) + (tonumber(event.absorbed) or 0)
        player.resisted = (tonumber(player.resisted) or 0) + (tonumber(event.resisted) or 0)
        if event.critical then
            player.criticalCount = (tonumber(player.criticalCount) or 0) + 1
        end
        if event.glancing then
            player.glancingCount = (tonumber(player.glancingCount) or 0) + 1
        end
        addMetricAmount(player.byType, hitType, hitType, nil, amount)
        if event.crushing then
            player.crushingCount = (player.crushingCount or 0) + 1
            player.crushingMax = math.max(tonumber(player.crushingMax) or 0, amount)
        end
    elseif event.damageEvent and sourceIsPlayer and destIsBoss then
        if amount <= 0 then
            return
        end
        local eventTime = clientNow()
        local damage = analytics.raidDamageToBoss
        damage.total = (damage.total or 0) + amount
        damage.count = (damage.count or 0) + 1
        damage.bySpell = damage.bySpell or {}
        damage.byTarget = damage.byTarget or {}
        local spellName = event.spellName or (event.subevent == "SWING_DAMAGE" and "Melee") or "Unknown damage"
        addMetricAmount(damage.bySpell, event.spellId or spellName, spellName, event.spellId, amount)
        addMetricAmount(damage.byTarget, event.destName or event.destGUID or "Encounter", event.destName or "Encounter", npcIdFromGuid(event.destGUID), amount)

        local player = ensureDoneBucket(damage.byPlayer, sourcePlayerName)
        player.total = player.total + amount
        player.count = player.count + 1
        player.max = math.max(tonumber(player.max) or 0, amount)
        player.firstAt = player.firstAt and math.min(player.firstAt, eventTime) or eventTime
        player.lastAt = player.lastAt and math.max(player.lastAt, eventTime) or eventTime
        if sourceIsPet then
            player.petDamage = (tonumber(player.petDamage) or 0) + amount
        end
        addMetricAmount(player.bySpell, event.spellId or spellName, spellName, event.spellId, amount)
        addMetricAmount(player.byTarget, event.destName or event.destGUID or "Encounter", event.destName or "Encounter", npcIdFromGuid(event.destGUID), amount)
    elseif event.healEvent and sourceIsPlayer and destIsPlayer then
        if amount <= 0 then
            return
        end
        local healing = analytics.raidHealing
        healing.total = (healing.total or 0) + amount
        healing.overheal = (healing.overheal or 0) + (tonumber(event.overhealing) or 0)
        healing.count = (healing.count or 0) + 1
        local player = ensureDoneBucket(healing.byPlayer, sourcePlayerName)
        player.total = player.total + amount
        player.count = player.count + 1
        player.max = math.max(tonumber(player.max) or 0, amount)
        player.overheal = (player.overheal or 0) + (tonumber(event.overhealing) or 0)
    elseif event.subevent == "SPELL_INTERRUPT" and sourceIsPlayer and destIsBoss then
        analytics.interrupts = analytics.interrupts or newPull().analytics.interrupts
        recordEvidenceBucket(analytics.interrupts, event, event.extraSpellId, event.extraSpellName, sourcePlayerName)
    elseif (event.subevent == "SPELL_DISPEL" or event.subevent == "SPELL_STOLEN") and sourceIsPlayer then
        analytics.dispels = analytics.dispels or newPull().analytics.dispels
        recordEvidenceBucket(analytics.dispels, event, event.extraSpellId, event.extraSpellName, sourcePlayerName)
    elseif (event.subevent == "SPELL_AURA_BROKEN" or event.subevent == "SPELL_AURA_BROKEN_SPELL") and sourceIsPlayer then
        analytics.crowdControlBreaks = analytics.crowdControlBreaks or newPull().analytics.crowdControlBreaks
        recordEvidenceBucket(analytics.crowdControlBreaks, event, event.extraSpellId or event.spellId, event.extraSpellName or event.spellName, sourcePlayerName)
    elseif event.subevent == "SPELL_CAST_SUCCESS" and sourceIsPlayer then
        recordPullCooldown(analytics, event, sourcePlayerName)
    elseif (event.subevent == "SPELL_CAST_START" or event.subevent == "SPELL_CAST_SUCCESS") and sourceIsBoss then
        analytics.bossCasts = analytics.bossCasts or newPull().analytics.bossCasts
        recordEvidenceBucket(analytics.bossCasts, event, event.spellId, event.spellName, event.sourceName)
    end
end

function Addon:RecordPullDeath(destName, destGUID)
    self.pull = self.pull or newPull()
    local context = self:BuildPlayerContext()
    local lastAlert = self.currentAlert and {
        encounterId = self.currentAlert.encounterId,
        abilityId = self.currentAlert.abilityId,
        text = self.currentAlert.mainText,
        reason = self.currentAlert.reason,
        startedAt = self.currentAlert.startedAt,
    } or nil
    local damageWindow = self.GetRecentDamageChainForPlayer and self:GetRecentDamageChainForPlayer(destName, nil, 6) or nil
    table.insert(self.pull.deaths, {
        name = destName or "Unknown",
        guid = destGUID,
        time = clientNow(),
        healthstoneReady = context.healthstoneReady,
        potionReady = context.potionReady,
        lastAlert = lastAlert,
        damageWindow = damageWindow and #damageWindow > 0 and damageWindow or nil,
    })

    if destGUID and UnitGUID and destGUID == UnitGUID("player") and (context.healthstoneReady or context.potionReady) then
        self.pull.missedSurvival = (self.pull.missedSurvival or 0) + 1
    end
end

function Addon:FinishPullTracking(success)
    if not self.charDB or not self.pull then
        return
    end

    self.charDB.pullHistory = self.charDB.pullHistory or {}
    local pull = self.pull
    pull.endedAt = clientNow()
    pull.endedServerAt = serverNow()
    pull.success = success == true
    pull.duration = math.max(0, (pull.endedAt or 0) - (pull.startedAt or 0))
    if pull.encounterId and self.GetEncounterStrategySnapshot then
        pull.strategySnapshot = self:GetEncounterStrategySnapshot(pull.encounterId)
    end
    table.insert(self.charDB.pullHistory, pull)
    while #self.charDB.pullHistory > 40 do
        table.remove(self.charDB.pullHistory, 1)
    end
    if self.RecordRaidMemoryPull then
        self:RecordRaidMemoryPull(pull)
    end
end

function Addon:BuildWipeSummary()
    local pull = self.pull or newPull()
    local encounter = pull.encounterId and self:GetEncounter(pull.encounterId) or self:GetActiveEncounter()
    local lines = {}
    table.insert(lines, "Likely wipe causes:")

    local avoidableList = {}
    for abilityId, data in pairs(pull.avoidable or {}) do
        table.insert(avoidableList, {
            abilityId = abilityId,
            name = data.name,
            count = data.count or 0,
        })
    end
    table.sort(avoidableList, function(left, right)
        return left.count > right.count
    end)

    if #avoidableList == 0 and #pull.deaths == 0 then
        table.insert(lines, "No tracked avoidable deaths or damage yet. Real raid combat logs will improve this.")
    else
        for index, data in ipairs(avoidableList) do
            if index <= 5 then
                table.insert(lines, tostring(data.count) .. " avoidable hits from " .. data.name)
            end
        end
        if #pull.deaths > 0 then
            table.insert(lines, tostring(#pull.deaths) .. " tracked deaths this pull")
        end
    end

    if pull.deaths[1] then
        table.insert(lines, "")
        table.insert(lines, "First deaths:")
        for index = 1, math.min(5, #pull.deaths) do
            local death = pull.deaths[index]
            local alertText = death.lastAlert and death.lastAlert.text and (" after alert: " .. death.lastAlert.text) or ""
            local reasonText = death.lastAlert and death.lastAlert.reason and (" (" .. death.lastAlert.reason .. ")") or ""
            table.insert(lines, tostring(index) .. ". " .. death.name .. alertText .. reasonText)
        end
    end

    if (pull.missedSurvival or 0) > 0 then
        table.insert(lines, "")
        table.insert(lines, "Missed survival prompts:")
        table.insert(lines, tostring(pull.missedSurvival) .. " death(s) happened while a tracked survival item appeared ready")
    end

    table.insert(lines, "")
    if encounter then
        table.insert(lines, "Suggested next pull adjustment:")
        local firstAvoidable = avoidableList[1]
        if firstAvoidable then
            local ability = self:FindAbilityByAlias(encounter, firstAvoidable.abilityId)
            table.insert(lines, ability and (ability.normalText or ability.name) or ("Practice " .. firstAvoidable.name))
        else
            table.insert(lines, "Reconfirm assignments for " .. encounter.name .. " before pulling again.")
        end
        if self.GetAssignmentCoverageLines then
            table.insert(lines, "")
            table.insert(lines, "Assignment coverage to re-check:")
            local count = 0
            for _, line in ipairs(self:GetAssignmentCoverageLines(encounter, 4)) do
                if line:find("^MISS ") then
                    table.insert(lines, line)
                    count = count + 1
                end
            end
            if count == 0 then
                table.insert(lines, "No missing registered assignments from the local roster matrix.")
            end
        end
    else
        table.insert(lines, "Suggested next pull adjustment: target or open the boss guide before pull.")
    end

    return lines
end

function Addon:GetHistoricalSummary()
    local history = self.charDB and self.charDB.pullHistory or {}
    local lines = {}
    local pulls = #history
    local kills = 0
    local wipes = 0
    local recurring = {}

    for _, pull in ipairs(history) do
        if pull.success then
            kills = kills + 1
        else
            wipes = wipes + 1
        end
        for abilityId, data in pairs(pull.avoidable or {}) do
            recurring[abilityId] = recurring[abilityId] or {
                name = data.name,
                count = 0,
            }
            recurring[abilityId].count = recurring[abilityId].count + (data.count or 0)
        end
    end

    table.insert(lines, "Tracked pulls: " .. tostring(pulls))
    table.insert(lines, "Kills: " .. tostring(kills))
    table.insert(lines, "Wipes: " .. tostring(wipes))

    local list = {}
    for abilityId, data in pairs(recurring) do
        table.insert(list, {
            abilityId = abilityId,
            name = data.name,
            count = data.count,
        })
    end
    table.sort(list, function(left, right)
        return left.count > right.count
    end)

    if list[1] then
        table.insert(lines, "")
        table.insert(lines, "Repeated avoidable problems:")
        for index = 1, math.min(5, #list) do
            table.insert(lines, tostring(list[index].count) .. " hits - " .. list[index].name)
        end
    end

    return lines
end

function Addon:CreateWipeCoachFrame()
    if self.WipeCoachFrame then
        return self.WipeCoachFrame
    end

    local UI = self.UI
    local frame = UI.CreatePanel("TbcRaidCoachWipeCoach", UIParent, 540, 330, 0.035, 0.04, 0.05, 0.97)
    frame:SetFrameStrata("DIALOG")
    frame:SetPoint("CENTER", UIParent, "CENTER", 0, 80)
    frame:Hide()
    UI.MakeMovable(frame)

    frame.title = UI.CreateText(frame, "Wipe Coach", "GameFontNormalLarge", 470, "LEFT")
    frame.title:SetPoint("TOPLEFT", frame, "TOPLEFT", 18, -16)
    frame.title:SetTextColor(1, 0.64, 0.36, 1)

    frame.close = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
    frame.close:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -4, -4)

    frame.body = UI.CreateText(frame, "", "GameFontHighlight", 500, "LEFT")
    frame.body:SetPoint("TOPLEFT", frame.title, "BOTTOMLEFT", 0, -14)

    self.WipeCoachFrame = frame
    return frame
end

function Addon:ShowWipeCoach()
    local frame = self:CreateWipeCoachFrame()
    frame.body:SetText(table.concat(self:BuildWipeSummary(), "\n"))
    frame:Show()
end

function Addon:PrintWipeSummary()
    for _, line in ipairs(self:BuildWipeSummary()) do
        self:Print(line)
    end
end
