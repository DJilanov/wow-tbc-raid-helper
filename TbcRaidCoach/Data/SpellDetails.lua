local ADDON_NAME, ns = ...
local Addon = TbcRaidCoach

local DEFAULT_ICON = "Interface\\Icons\\INV_Misc_QuestionMark"

Addon.spellTimings = {
    [25778] = { cooldown = 20, source = "DBM-Raids-BC TheEye/VoidReaver.lua" },
    [29425] = { duration = 6, source = "DBM-Raids-BC Karazhan/Moroes.lua" },
    [29448] = { cooldown = 22.6, source = "DBM-Raids-BC Karazhan/Moroes.lua" },
    [29522] = { duration = 12, source = "DBM-Raids-BC Karazhan/MaidenOfVirtue.lua" },
    [29833] = { cooldown = 27, source = "DBM-Raids-BC Karazhan/Attumen.lua" },
    [29946] = { duration = 20.2, castTime = 5, source = "DBM-Raids-BC Karazhan/ShadeOfAran.lua" },
    [29951] = { duration = 30, source = "DBM-Raids-BC Karazhan/ShadeOfAran.lua" },
    [29973] = { castTime = 10, source = "DBM-Raids-BC Karazhan/ShadeOfAran.lua" },
    [29991] = { duration = 10, source = "DBM-Raids-BC Karazhan/ShadeOfAran.lua" },
    [30065] = { duration = 31, source = "DBM-Raids-BC Karazhan/TerestianIllhoof.lua" },
    [30115] = { cooldown = 40.4, duration = 30, source = "DBM-Raids-BC Karazhan/TerestianIllhoof.lua" },
    [30254] = { cooldown = 115, duration = 20, source = "DBM-Raids-BC Karazhan/Curator.lua" },
    [30528] = { castTime = 2, source = "DBM-Raids-BC MagtheridonsLair/Magtheridon.lua" },
    [30529] = { duration = 10, source = "DBM-Raids-BC Karazhan/Chess.lua" },
    [30616] = { cooldown = 54, source = "DBM-Raids-BC MagtheridonsLair/Magtheridon.lua" },
    [30752] = { cooldown = 24, source = "DBM-Raids-BC Karazhan/BigBadWolf.lua" },
    [30753] = { cooldown = 30, duration = 20, source = "DBM-Raids-BC Karazhan/BigBadWolf.lua" },
    [30841] = { duration = 8, source = "DBM-Raids-BC Karazhan/RomuloAndJulianne.lua" },
    [30843] = { cooldown = 30, duration = 9, source = "DBM-Raids-BC Karazhan/PrinceMalchezaar.lua" },
    [30852] = { cooldown = 18.1, source = "DBM-Raids-BC Karazhan/PrinceMalchezaar.lua" },
    [30859] = { cooldown = 14.5, source = "DBM-Raids-BC Karazhan/PrinceMalchezaar.lua" },
    [30878] = { castTime = 2.5, source = "DBM-Raids-BC Karazhan/RomuloAndJulianne.lua" },
    [30887] = { duration = 10, source = "DBM-Raids-BC Karazhan/RomuloAndJulianne.lua" },
    [31013] = { cooldown = 19, source = "DBM-Raids-BC Karazhan/WizardOfOz.lua" },
    [31258] = { cooldown = 32, source = "DBM-Raids-BC Hyjal/RageWinterchill.lua" },
    [31298] = { cooldown = 19, duration = 10, source = "DBM-Raids-BC Hyjal/Anetheron.lua" },
    [31299] = { cooldown = 51, source = "DBM-Raids-BC Hyjal/Anetheron.lua" },
    [31306] = { duration = 20, source = "DBM-Raids-BC Hyjal/Anetheron.lua" },
    [31344] = { cooldown = 16.7, duration = 5, source = "DBM-Raids-BC Hyjal/Azgalor.lua" },
    [31347] = { duration = 20, source = "DBM-Raids-BC Hyjal/Azgalor.lua" },
    [31447] = { duration = 6.2, source = "DBM-Raids-BC Hyjal/Kazrogal.lua" },
    [31480] = { cooldown = 10, source = "DBM-Raids-BC Hyjal/Kazrogal.lua" },
    [31970] = { cooldown = 41, source = "DBM-Raids-BC Hyjal/Archimonde.lua" },
    [31972] = { cooldown = 6, source = "DBM-Raids-BC Hyjal/Archimonde.lua" },
    [33131] = { cooldown = 48.5, source = "DBM-Raids-BC GruulsLair/Maulgar.lua" },
    [33144] = { castTime = 2, source = "DBM-Raids-BC GruulsLair/Maulgar.lua" },
    [33152] = { castTime = 4, source = "DBM-Raids-BC GruulsLair/Maulgar.lua" },
    [33238] = { cooldown = 55, duration = 15, source = "DBM-Raids-BC GruulsLair/Maulgar.lua" },
    [33525] = { cooldown = 74, source = "DBM-Raids-BC GruulsLair/Gruul.lua" },
    [33654] = { cooldown = 10, source = "DBM-Raids-BC GruulsLair/Gruul.lua" },
    [34162] = { cooldown = 13, source = "DBM-Raids-BC TheEye/VoidReaver.lua" },
    [34229] = { castTime = 10, source = "DBM-Raids-BC TheEye/Alar.lua" },
    [34694] = { duration = 10, source = "DBM-Raids-BC Karazhan/Moroes.lua" },
    [35181] = { cooldown = 52, source = "DBM-Raids-BC TheEye/Alar.lua" },
    [35410] = { duration = 60, source = "DBM-Raids-BC TheEye/Alar.lua" },
    [35941] = { cooldown = 92, duration = 32, source = "DBM-Raids-BC TheEye/KaelThas.lua" },
    [36297] = { cooldown = 32, source = "DBM-Raids-BC GruulsLair/Gruul.lua" },
    [36300] = { cooldown = 30, source = "DBM-Raids-BC GruulsLair/Gruul.lua" },
    [36449] = { cooldown = 15, source = "DBM-Raids-BC MagtheridonsLair/Magtheridon.lua" },
    [36723] = { cooldown = 45, source = "DBM-Raids-BC TheEye/KaelThas.lua" },
    [36815] = { cooldown = 60, source = "DBM-Raids-BC TheEye/KaelThas.lua" },
    [36922] = { cooldown = 31.5, source = "DBM-Raids-BC Karazhan/Nightbane.lua" },
    [37027] = { duration = 60, source = "DBM-Raids-BC TheEye/KaelThas.lua" },
    [37053] = { duration = 90, source = "DBM-Raids-BC Karazhan/ShadeOfAran.lua" },
    [37098] = { duration = 11, source = "DBM-Raids-BC Karazhan/Nightbane.lua" },
    [37277] = { cooldown = 45, source = "DBM-Raids-BC Karazhan/PrinceMalchezaar.lua" },
    [37363] = { cooldown = 18, source = "DBM-Raids-BC Serpentshrine/TheLurkerBelow.lua" },
    [37433] = { cooldown = 50, duration = 22, source = "DBM-Raids-BC Serpentshrine/TheLurkerBelow.lua" },
    [37471] = { duration = 10, source = "DBM-Raids-BC Karazhan/Chess.lua" },
    [37472] = { duration = 10, source = "DBM-Raids-BC Karazhan/Chess.lua" },
    [37640] = { cooldown = 27, duration = 12, source = "DBM-Raids-BC Serpentshrine/Leotheras.lua" },
    [37676] = { cooldown = 23, duration = 30, source = "DBM-Raids-BC Serpentshrine/Leotheras.lua" },
    [38049] = { cooldown = 28.5, source = "DBM-Raids-BC Serpentshrine/Tidewalker.lua" },
    [38246] = { duration = 24, source = "DBM-Raids-BC Serpentshrine/Hydross.lua" },
    [38280] = { duration = 20, source = "DBM-Raids-BC Serpentshrine/Vashj.lua" },
    [38523] = { castTime = 2.5, source = "DBM-Raids-BC Karazhan/Netherspite.lua" },
    [39872] = { cooldown = 56, source = "DBM-Raids-BC BlackTemple/Najentus.lua" },
    [40243] = { duration = 15, source = "DBM-Raids-BC BlackTemple/TeronGorefiend.lua" },
    [40251] = { cooldown = 24.5, duration = 55, source = "DBM-Raids-BC BlackTemple/TeronGorefiend.lua" },
    [40585] = { cooldown = 44, duration = 10, source = "DBM-Raids-BC BlackTemple/Illidan.lua" },
    [40604] = { cooldown = 52, duration = 30, source = "DBM-Raids-BC BlackTemple/Bloodboil.lua" },
    [40823] = { cooldown = 15.8, source = "DBM-Raids-BC BlackTemple/Shahraz.lua" },
    [41001] = { cooldown = 20.7, source = "DBM-Raids-BC BlackTemple/Shahraz.lua" },
    [41117] = { cooldown = 34, source = "DBM-Raids-BC BlackTemple/Illidan.lua" },
    [41410] = { cooldown = 31, duration = 10, source = "DBM-Raids-BC BlackTemple/EssenceOfSouls.lua" },
    [41426] = { cooldown = 12, source = "DBM-Raids-BC BlackTemple/EssenceOfSouls.lua" },
    [41431] = { cooldown = 15, source = "DBM-Raids-BC BlackTemple/EssenceOfSouls.lua" },
    [41450] = { duration = 15, source = "DBM-Raids-BC BlackTemple/IllidariCouncil.lua" },
    [41451] = { duration = 15, source = "DBM-Raids-BC BlackTemple/IllidariCouncil.lua" },
    [41452] = { duration = 30, source = "DBM-Raids-BC BlackTemple/IllidariCouncil.lua" },
    [41453] = { duration = 30, source = "DBM-Raids-BC BlackTemple/IllidariCouncil.lua" },
    [41455] = { cooldown = 14, source = "DBM-Raids-BC BlackTemple/IllidariCouncil.lua" },
    [41476] = { duration = 31, source = "DBM-Raids-BC BlackTemple/IllidariCouncil.lua" },
    [41545] = { cooldown = 10, source = "DBM-Raids-BC BlackTemple/EssenceOfSouls.lua" },
    [41917] = { duration = 10, source = "DBM-Raids-BC BlackTemple/Illidan.lua" },
    [42005] = { cooldown = 10, source = "DBM-Raids-BC BlackTemple/Bloodboil.lua" },
    [42630] = { castTime = 12, source = "DBM-Raids-BC ZulAmanLegacy/Janalai.lua" },
    [43095] = { cooldown = 27, source = "DBM-Raids-BC ZulAmanLegacy/Zuljin.lua" },
    [43303] = { duration = 12, source = "DBM-Raids-BC ZulAmanLegacy/Halazzi.lua" },
    [43383] = { cooldown = 41, castTime = 10, source = "DBM-Raids-BC ZulAmanLegacy/Malacrass.lua" },
    [43429] = { duration = 20, source = "DBM-Raids-BC ZulAmanLegacy/Malacrass.lua" },
    [43501] = { duration = 30, source = "DBM-Raids-BC ZulAmanLegacy/Malacrass.lua" },
    [43648] = { cooldown = 34.1, castTime = 8, source = "DBM-Raids-BC ZulAmanLegacy/Akilzon.lua" },
    [43962] = { cooldown = 92, source = "DBM-Raids-BC ZulAmanLegacy/Janalai.lua" },
    [44799] = { cooldown = 15, source = "DBM-Raids-BC Sunwell/Kalecgos.lua" },
    [45018] = { cooldown = 8, source = "DBM-Raids-BC Sunwell/Kalecgos.lua" },
    [45150] = { cooldown = 12, source = "DBM-Raids-BC Sunwell/Brutallus.lua" },
    [45185] = { cooldown = 31, source = "DBM-Raids-BC Sunwell/Brutallus.lua" },
    [45248] = { cooldown = 11.5, source = "DBM-Raids-BC Sunwell/EredarTwins.lua" },
    [45256] = { cooldown = 20, source = "DBM-Raids-BC Sunwell/EredarTwins.lua" },
    [45329] = { cooldown = 31, castTime = 3.5, source = "DBM-Raids-BC Sunwell/EredarTwins.lua" },
    [45333] = { cooldown = 31, castTime = 3.5, source = "DBM-Raids-BC Sunwell/EredarTwins.lua" },
    [45641] = { cooldown = 20, source = "DBM-Raids-BC Sunwell/Kil'jaeden.lua" },
    [45665] = { duration = 7, source = "DBM-Raids-BC Sunwell/Felmyst.lua" },
    [45717] = { cooldown = 17, source = "DBM-Raids-BC Sunwell/Felmyst.lua" },
    [45740] = { cooldown = 20, source = "DBM-Raids-BC Sunwell/Kil'jaeden.lua" },
    [45855] = { cooldown = 19, source = "DBM-Raids-BC Sunwell/Felmyst.lua" },
    [45866] = { duration = 10, source = "DBM-Raids-BC Sunwell/Felmyst.lua" },
    [45996] = { cooldown = 45, source = "DBM-Raids-BC Sunwell/M'uru.lua" },
    [46021] = { duration = 60, source = "DBM-Raids-BC Sunwell/Kalecgos.lua" },
    [46282] = { cooldown = 15, source = "DBM-Raids-BC Sunwell/M'uru.lua" },
    [46394] = { cooldown = 20, duration = 60, source = "DBM-Raids-BC Sunwell/Brutallus.lua" },
    [46605] = { cooldown = 45, castTime = 9, source = "DBM-Raids-BC Sunwell/Kil'jaeden.lua" },
    [46680] = { castTime = 28, source = "DBM-Raids-BC Sunwell/Kil'jaeden.lua" },
}

Addon.spellDescriptionCache = Addon.spellDescriptionCache or {}

local function cleanText(value)
    value = tostring(value or "")
    value = value:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
    value = value:gsub("\r", " "):gsub("\n", " "):gsub("%s+", " ")
    value = value:gsub("^%s+", ""):gsub("%s+$", "")
    return value
end

local function firstSpellId(ability)
    for _, spellId in ipairs((ability and ability.spellIds) or {}) do
        if tonumber(spellId) then
            return tonumber(spellId)
        end
    end
    return nil
end

local function readSpellInfo(spellId)
    if not spellId then
        return nil, nil, nil
    end

    if C_Spell and C_Spell.GetSpellInfo then
        local ok, info = pcall(C_Spell.GetSpellInfo, spellId)
        if ok and info then
            return info.name, info.iconID, info.castTime
        end
    end

    if GetSpellInfo then
        local ok, name, _, icon, castTime = pcall(GetSpellInfo, spellId)
        if ok then
            return name, icon, castTime
        end
    end

    return nil, nil, nil
end

local function readSpellTexture(spellId)
    local _, icon = readSpellInfo(spellId)
    if icon then
        return icon
    end
    if GetSpellTexture then
        local ok, texture = pcall(GetSpellTexture, spellId)
        if ok and texture then
            return texture
        end
    end
    if C_Spell and C_Spell.GetSpellTexture then
        local ok, texture = pcall(C_Spell.GetSpellTexture, spellId)
        if ok and texture then
            return texture
        end
    end
    return nil
end

local function scanTooltipDescription(spellId)
    if not CreateFrame or not UIParent then
        return nil
    end

    local scannerName = "TbcRaidCoachSpellTooltipScanner"
    local scanner = Addon.spellTooltipScanner
    if not scanner then
        scanner = CreateFrame("GameTooltip", scannerName, UIParent, "GameTooltipTemplate")
        Addon.spellTooltipScanner = scanner
    end

    scanner:SetOwner(UIParent, "ANCHOR_NONE")
    scanner:ClearLines()
    if not scanner.SetSpellByID then
        return nil
    end
    local ok = pcall(scanner.SetSpellByID, scanner, spellId)
    if not ok then
        return nil
    end

    local lines = {}
    for index = 2, 8 do
        local fontString = _G[scannerName .. "TextLeft" .. tostring(index)]
        local text = fontString and cleanText(fontString:GetText())
        if text and text ~= "" and not text:match("^%d+ yd range$") and text ~= "Instant" then
            table.insert(lines, text)
        end
        if #lines >= 3 then
            break
        end
    end
    scanner:Hide()

    local description = cleanText(table.concat(lines, " "))
    if description ~= "" then
        return description
    end
    return nil
end

local function readSpellDescription(spellId)
    if C_Spell and C_Spell.GetSpellDescription then
        local ok, description = pcall(C_Spell.GetSpellDescription, spellId)
        description = ok and cleanText(description) or ""
        if description ~= "" then
            return description
        end
    end

    if GetSpellDescription then
        local ok, description = pcall(GetSpellDescription, spellId)
        description = ok and cleanText(description) or ""
        if description ~= "" then
            return description
        end
    end

    return scanTooltipDescription(spellId)
end

local function formatSeconds(seconds)
    seconds = tonumber(seconds)
    if not seconds then
        return nil
    end
    if seconds >= 60 then
        local minutes = math.floor(seconds / 60)
        local remainder = math.floor((seconds % 60) + 0.5)
        if remainder <= 0 then
            return tostring(minutes) .. "m"
        end
        return tostring(minutes) .. "m " .. tostring(remainder) .. "s"
    end
    if seconds == math.floor(seconds) then
        return tostring(seconds) .. "s"
    end
    return string.format("%.1fs", seconds)
end

local function getRoleText(ability, context)
    if not ability or not ability.roleText or not context then
        return nil
    end

    if context.mainRole and ability.roleText[context.mainRole] then
        return ability.roleText[context.mainRole]
    end

    local encounterRole = context.encounterRole or ""
    local normalized = Addon.Utils and Addon.Utils.NormalizeKey and Addon.Utils.NormalizeKey(encounterRole) or ""
    if normalized ~= "" and ability.roleText[normalized] then
        return ability.roleText[normalized]
    end
    if encounterRole ~= "" and ability.roleText[encounterRole] then
        return ability.roleText[encounterRole]
    end

    return nil
end

function Addon:GetSpellIconForAbility(ability, fallbackIcon)
    for _, spellId in ipairs((ability and ability.spellIds) or {}) do
        local icon = readSpellTexture(tonumber(spellId))
        if icon then
            return icon
        end
    end
    return (ability and ability.icon) or fallbackIcon or DEFAULT_ICON
end

function Addon:GetSpellDescriptionForAbility(ability)
    local spellId = firstSpellId(ability)
    if not spellId then
        return nil
    end

    if self.spellDescriptionCache[spellId] ~= nil then
        return self.spellDescriptionCache[spellId]
    end

    local description = readSpellDescription(spellId)
    self.spellDescriptionCache[spellId] = description or false
    return description
end

function Addon:GetSpellTimingForAbility(ability)
    local timing = {}
    for _, spellId in ipairs((ability and ability.spellIds) or {}) do
        local detail = self.spellTimings and self.spellTimings[tonumber(spellId)]
        if detail then
            timing.cooldown = timing.cooldown or detail.cooldown
            timing.duration = timing.duration or detail.duration
            timing.castTime = timing.castTime or detail.castTime
            timing.source = timing.source or detail.source
        end

        local _, _, castTimeMs = readSpellInfo(tonumber(spellId))
        if castTimeMs and castTimeMs > 0 and not timing.castTime then
            timing.castTime = castTimeMs / 1000
        end
    end

    if ability then
        timing.cooldown = ability.cooldown or ability.frequency or ability.interval or timing.cooldown
        timing.duration = timing.duration or ability.mechanicDuration or ability.duration
        timing.castTime = timing.castTime or ability.castTime
    end

    if not timing.cooldown and not timing.duration and not timing.castTime and not timing.source then
        return nil
    end
    return timing
end

function Addon:GetLiveTimerForAbility(encounter, ability)
    if not encounter or not ability or not self.GetExternalTimersForEncounter then
        return nil
    end

    local spellLookup = {}
    for _, spellId in ipairs(ability.spellIds or {}) do
        spellLookup[tonumber(spellId)] = true
    end

    local abilityName = tostring(ability.name or ""):lower()
    local now = GetTime and GetTime() or 0
    local best
    for _, timer in ipairs(self:GetExternalTimersForEncounter(encounter) or {}) do
        local matchesSpell = timer.spellId and spellLookup[tonumber(timer.spellId)] == true
        local label = tostring(timer.label or ""):lower()
        local matchesLabel = abilityName ~= "" and label:find(abilityName, 1, true) ~= nil
        if matchesSpell or matchesLabel then
            if not best or (timer.expiresAt or 0) < (best.expiresAt or 0) then
                best = timer
            end
        end
    end

    if best then
        best.remaining = math.max(0, (best.expiresAt or now) - now)
    end
    return best
end

function Addon:FormatSpellTiming(encounter, ability)
    local parts = {}
    local liveTimer = self:GetLiveTimerForAbility(encounter, ability)
    if liveTimer and liveTimer.remaining then
        table.insert(parts, "next in ~" .. formatSeconds(liveTimer.remaining) .. " (" .. tostring(liveTimer.source or "BossMod") .. ")")
    end

    local observedTimer = self.GetObservedTimerForAbility and self:GetObservedTimerForAbility(encounter, ability) or nil
    if observedTimer and observedTimer.remaining then
        table.insert(parts, "TRC next in ~" .. formatSeconds(observedTimer.remaining) .. " (" .. tostring(observedTimer.confidence or "learning") .. ")")
    elseif observedTimer and observedTimer.avgInterval then
        table.insert(parts, "TRC observed every ~" .. formatSeconds(observedTimer.avgInterval) .. " (" .. tostring(observedTimer.samples or 0) .. " samples)")
    end

    local timing = self:GetSpellTimingForAbility(ability)
    if timing then
        if timing.cooldown then
            table.insert(parts, "usually every ~" .. formatSeconds(timing.cooldown))
        end
        if timing.duration then
            table.insert(parts, "lasts ~" .. formatSeconds(timing.duration))
        end
        if timing.castTime then
            table.insert(parts, "cast " .. formatSeconds(timing.castTime))
        end
    end

    if #parts == 0 then
        return "Event-based; watch the boss cast, debuff, or raid call."
    end
    return table.concat(parts, " / ")
end

function Addon:GetSpellTimingSourceForAbility(ability)
    local timing = self:GetSpellTimingForAbility(ability)
    return timing and timing.source or nil
end

local function formatDamageValue(value)
    if value == nil or value == "" then
        return nil
    end
    if type(value) ~= "table" then
        return tostring(value)
    end

    local parts = {}
    if value.summary then
        table.insert(parts, tostring(value.summary))
    end
    if value.amount then
        table.insert(parts, "amount " .. tostring(value.amount))
    end
    if value.unmitigated then
        table.insert(parts, "unmitigated " .. tostring(value.unmitigated))
    end
    if value.school then
        table.insert(parts, tostring(value.school))
    end
    if value.mitigation then
        table.insert(parts, "mitigation: " .. tostring(value.mitigation))
    end
    if value.confidence then
        table.insert(parts, "confidence: " .. tostring(value.confidence))
    end

    if #parts == 0 then
        for _, item in ipairs(value) do
            table.insert(parts, tostring(item))
        end
    end

    if #parts == 0 then
        return nil
    end
    return table.concat(parts, " / ")
end

function Addon:GetSpellDamageText(ability)
    if not ability then
        return nil
    end
    return formatDamageValue(ability.damage or ability.healing)
end

function Addon:GetSpellImpactText(ability)
    if not ability then
        return "This mechanic can create avoidable raid damage."
    end

    local explicit = ability.impact or ability.effect or ability.damage or ability.healing
    if type(explicit) == "table" then
        explicit = explicit.impact or explicit.summary or explicit.unmitigated or explicit.amount
    end
    if explicit and explicit ~= "" then
        return tostring(explicit)
    end

    local description = self:GetSpellDescriptionForAbility(ability)
    if description and description ~= "" then
        return description
    end

    if ability.deathExplanation and ability.deathExplanation ~= "" then
        return ability.deathExplanation
    end
    if ability.priority == "personal_lethal" then
        return "Lethal personal mechanic if movement, immunity, or survival timing is late."
    end
    if ability.priority == "personal_danger" then
        return "Heavy personal damage or control pressure that can chain into a death."
    end
    if ability.priority == "assigned_due" then
        return "Assignment mechanic: missed handling usually creates raid-wide pressure or a wipe risk."
    end
    if ability.priority == "role_warning" then
        return "Role pressure window that needs positioning, healing, cooldowns, or target control."
    end
    return "Raid awareness mechanic; handle it cleanly to reduce avoidable pressure."
end

function Addon:GetSpellDuringText(ability, context)
    if not ability then
        return "Follow the raid call and preserve your assignment."
    end

    local roleText = getRoleText(ability, context)
    if roleText and roleText ~= "" then
        return roleText
    end
    if context and context.isNewPlayerMode and ability.newPlayerText then
        return ability.newPlayerText
    end
    return ability.normalText or ability.newPlayerText or ability.expertText or ability.name
end

function Addon:GetSpellTrickText(ability, context)
    if not ability then
        return "Move first, then resume throughput when the mechanic is stable."
    end

    local classTip = self.GetClassMechanicTip and context and self:GetClassMechanicTip(context.classFileName, ability)
    if classTip and classTip ~= "" then
        return classTip
    end
    if ability.tricks and ability.tricks ~= "" then
        return tostring(ability.tricks)
    end
    if ability.trick and ability.trick ~= "" then
        return tostring(ability.trick)
    end
    if ability.expertText and ability.expertText ~= "" and ability.expertText ~= ability.name and ability.expertText ~= ability.normalText then
        return ability.expertText
    end
    if ability.assignmentType == "interrupt" then
        return "Hold your interrupt for your assigned order; only backup early if the assigned player misses."
    end
    if ability.assignmentType == "dispel" then
        return "Pre-target or mouseover the assignment so the dispel happens before the next damage tick."
    end
    if ability.priority == "personal_lethal" or ability.priority == "personal_danger" then
        return "Spend the first global on survival or movement; damage after the mechanic is safe."
    end
    if ability.priority == "assigned_due" then
        return "Confirm the assignment before pull; during the cast, do your job and avoid duplicating another player's job."
    end
    return "Prepare before the cast so you are not solving positioning and throughput at the same time."
end
