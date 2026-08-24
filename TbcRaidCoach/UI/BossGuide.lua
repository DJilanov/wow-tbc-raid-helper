local ADDON_NAME, ns = ...
local Addon = TbcRaidCoach
local UI = Addon.UI

local function contentWidth(parent)
    return parent._trcContentWidth or 590
end

local function addHeader(parent, text, y)
    local header = UI.Track(parent, UI.CreateText(parent, text, "GameFontNormalLarge", contentWidth(parent), "LEFT"))
    header:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
    header:SetTextColor(UI.Theme.arcane.r, UI.Theme.arcane.g, UI.Theme.arcane.b, 1)
    return y - 28
end

local function addLine(parent, text, y, font, color)
    local line = UI.Track(parent, UI.CreateText(parent, text, font or "GameFontHighlight", contentWidth(parent), "LEFT"))
    line:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
    if color then
        line:SetTextColor(color.r, color.g, color.b, color.a or 1)
    end
    return y - 22
end

local function addWrapped(parent, text, y, font)
    local line = UI.Track(parent, UI.CreateText(parent, text, font or "GameFontHighlight", contentWidth(parent), "LEFT"))
    line:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
    local height = math.max(24, line:GetStringHeight() + 8)
    return y - height
end

local function addCompactHeader(parent, text, y)
    local header = UI.Track(parent, UI.CreateText(parent, text, "GameFontNormal", contentWidth(parent), "LEFT"))
    header:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
    header:SetTextColor(UI.Theme.gold.r, UI.Theme.gold.g, UI.Theme.gold.b, 1)
    return y - 22
end

local function addCompactWrapped(parent, text, y, font, color)
    local line = UI.Track(parent, UI.CreateText(parent, text, font or "GameFontHighlightSmall", contentWidth(parent), "LEFT"))
    line:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
    if color then
        line:SetTextColor(color.r, color.g, color.b, color.a or 1)
    end
    return y - math.max(19, line:GetStringHeight() + 6)
end

local function addWrappedButton(parent, button, x, y, buttonWidth)
    local width = contentWidth(parent)
    if x > 0 and x + buttonWidth > width then
        x = 0
        y = y - 29
    end
    button:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    return x + buttonWidth + 6, y
end

local function formatRole(role)
    if role == "tank" then
        return "Tank"
    elseif role == "healer" then
        return "Healer"
    elseif role == "melee" then
        return "Melee"
    elseif role == "ranged" then
        return "Ranged"
    end
    return "Special"
end

local function addCardLine(card, text, y, font, color)
    local line = UI.CreateText(card, text, font or "GameFontHighlightSmall", card._trcTextWidth or 256, "LEFT")
    line:SetPoint("TOPLEFT", card, "TOPLEFT", 14, y)
    if color then
        line:SetTextColor(color.r, color.g, color.b, color.a or 1)
    end
    return y - math.max(18, line:GetStringHeight() + 4)
end

local function addLimitedLines(target, source, limit)
    for _, line in ipairs(source or {}) do
        table.insert(target, line)
        if #target >= limit then
            return true
        end
    end
    return false
end

local function listContains(list, value)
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

local function formatNumber(value)
    local number = tonumber(value)
    if not number then
        return tostring(value or "")
    end

    local text = tostring(math.floor(number + 0.5))
    while true do
        local formatted, count = string.gsub(text, "^(-?%d+)(%d%d%d)", "%1,%2")
        text = formatted
        if count == 0 then
            break
        end
    end
    return text
end

local function addBossSectionTabs(addon, parent, y, encounter, selectedSection)
    return addon:AddRouteTabs(parent, y, {
        { key = "overview", label = "Overview", routeId = "boss.guide", params = { encounterId = encounter.id, section = "overview" }, width = 92 },
        { key = "mechanics", label = "Mechanics", routeId = "boss.guide", params = { encounterId = encounter.id, section = "mechanics" }, width = 104 },
        { key = "role", label = "Role", routeId = "boss.guide", params = { encounterId = encounter.id, section = "role" }, width = 66 },
        { key = "assignments", label = "Assignments", routeId = "boss.guide", params = { encounterId = encounter.id, section = "assignments" }, width = 116 },
        { key = "loot", label = "Loot", routeId = "boss.guide", params = { encounterId = encounter.id, section = "loot" }, width = 66 },
        { key = "prep", label = "Prep", routeId = "boss.guide", params = { encounterId = encounter.id, section = "prep" }, width = 66 },
    }, "boss.guide", selectedSection)
end

local function bossLootSourceMatches(source, encounter)
    if not source or not encounter or not source.encounterId then
        return false
    end
    local sourceId = tostring(source.encounterId)
    if sourceId == tostring(encounter.id) then
        return true
    end
    for _, alias in ipairs(encounter.aliases or {}) do
        if sourceId == tostring(alias) then
            return true
        end
    end
    return false
end

local function findBossLootRowsFallback(encounter, limit)
    local rows = {}
    if not encounter or not Addon.lootByItemId then
        return rows
    end
    for itemId, intel in pairs(Addon.lootByItemId or {}) do
        for _, source in ipairs(intel.sources or {}) do
            if bossLootSourceMatches(source, encounter) then
                table.insert(rows, {
                    itemId = itemId,
                    itemName = intel.name,
                    itemLink = intel.itemLink,
                    quality = intel.quality,
                    source = source,
                    label = intel.name or ("Item " .. tostring(itemId)),
                    detail = tostring(source.sourceName or source.statisticBossName or encounter.name) .. " / expected " .. (source.dropRate and string.format("%.2f%%", tonumber(source.dropRate) or 0) or "unknown"),
                    state = "muted",
                    routeId = "tools.lootdecision",
                    params = { itemId = itemId },
                })
                break
            end
        end
    end
    table.sort(rows, function(left, right)
        return tostring(left.itemName) < tostring(right.itemName)
    end)
    limit = limit or #rows
    while #rows > limit do
        table.remove(rows)
    end
    return rows
end

local function addBossLoot(parent, encounter, y)
    y = addHeader(parent, "Loot", y)
    local rows = Addon.GetEncounterLootRows and Addon:GetEncounterLootRows(encounter, 40) or {}
    if #rows == 0 then
        rows = findBossLootRowsFallback(encounter, 40)
    end
    if #rows == 0 then
        local loadedCount = 0
        for _ in pairs(Addon.lootByItemId or {}) do
            loadedCount = loadedCount + 1
        end
        if loadedCount == 0 then
            return addWrapped(parent, "Loot table data is not loaded. Check Data\\LootTables.lua in the addon file list, then /reload.", y, "GameFontDisable")
        end
        return addWrapped(parent, "No mapped loot table rows for " .. tostring(encounter and encounter.name or "this boss") .. " (" .. tostring(encounter and encounter.id or "unknown") .. "). Loaded loot items: " .. tostring(loadedCount) .. ".", y, "GameFontDisable")
    end
    local width = contentWidth(parent)
    for index, row in ipairs(rows) do
        if index > 24 then
            y = addLine(parent, "+" .. tostring(#rows - 24) .. " more mapped item(s). Use /coach loot <item> for details.", y, "GameFontDisableSmall")
            break
        end
        local card = UI.Track(parent, UI.CreateCard(nil, parent, width, 76, nil, row.state))
        card:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
        card:EnableMouse(true)
        card:SetScript("OnMouseUp", function(_, button)
            if button == "LeftButton" then
                Addon:NavigateToRoute("tools.lootdecision", { itemId = row.itemId })
            end
        end)

        local icon = UI.Track(card, UI.CreateLootItemButton(nil, card, row, 46))
        icon:SetPoint("TOPLEFT", card, "TOPLEFT", 14, -15)

        local title = UI.CreateText(card, tostring(row.itemName or row.itemId), "GameFontNormal", width - 84, "LEFT")
        title:SetPoint("TOPLEFT", card, "TOPLEFT", 72, -10)
        title:SetTextColor(UI.Theme.gold.r, UI.Theme.gold.g, UI.Theme.gold.b, 1)

        local detail = UI.CreateText(card, tostring(row.detail or ""), "GameFontHighlightSmall", width - 84, "LEFT")
        detail:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -6)
        detail:SetTextColor(UI.Theme.textMuted.r, UI.Theme.textMuted.g, UI.Theme.textMuted.b, 1)
        y = y - 86
    end
    return y - 8
end

local function addOneScreenSummary(addon, parent, encounter, context, filteredAbilities, y)
    y = addHeader(parent, "One Screen Summary", y)
    local width = contentWidth(parent)
    local card = UI.Track(parent, UI.CreateCard(nil, parent, width, 188, nil, "selected"))
    card:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
    card._trcTextWidth = width - 28

    local lineY = -14
    local topNames = {}
    for index, ability in ipairs(filteredAbilities or {}) do
        if index > 3 then
            break
        end
        table.insert(topNames, tostring(ability.name))
    end
    if #topNames == 0 then
        table.insert(topNames, "No mechanics in this focus.")
    end
    lineY = addCardLine(card, "Kill Risk: " .. table.concat(topNames, ", "), lineY, "GameFontHighlightSmall", UI.Theme.gold)

    local jobs = addon:GetMyJobSummaryLines(encounter, context, nil, nil, 5)
    local jobText = jobs[2] or jobs[1] or "No role job registered."
    lineY = addCardLine(card, "Your Job: " .. tostring(jobText), lineY, "GameFontHighlightSmall", UI.Theme.text)

    local coverage = addon.GetAssignmentCoverage and addon:GetAssignmentCoverage(encounter) or { total = 0, covered = 0, missing = 0 }
    lineY = addCardLine(card, "Setup: " .. tostring(coverage.covered or 0) .. "/" .. tostring(coverage.total or 0) .. " assignment checks covered, " .. tostring(coverage.missing or 0) .. " missing.", lineY, "GameFontHighlightSmall", (coverage.missing or 0) > 0 and UI.Theme.ember or UI.Theme.fel)

    local missingConsumables = 0
    if addon.GetEncounterConsumableStatuses then
        for _, status in ipairs(addon:GetEncounterConsumableStatuses(encounter)) do
            if not status.manual and not status.ready and not (status.count and status.count > 0) then
                missingConsumables = missingConsumables + 1
            end
        end
    end
    lineY = addCardLine(card, "Prep: " .. tostring(missingConsumables) .. " missing tracked consumable/status item(s).", lineY, "GameFontHighlightSmall", missingConsumables > 0 and UI.Theme.ember or UI.Theme.fel)

    local lootNames = {}
    if Addon.lootByItemId then
        for itemId, intel in pairs(Addon.lootByItemId) do
            for _, source in ipairs(intel.sources or {}) do
                if source.encounterId == encounter.id then
                    table.insert(lootNames, tostring(intel.name or itemId))
                    break
                end
            end
            if #lootNames >= 3 then
                break
            end
        end
    end
    table.sort(lootNames)
    lineY = addCardLine(card, "Loot: " .. (#lootNames > 0 and table.concat(lootNames, ", ") or "No mapped loot yet."), lineY, "GameFontHighlightSmall", UI.Theme.arcane)
    return y - 204
end

local function formatDossierValue(value)
    if value == nil then
        return nil
    end
    if type(value) == "table" then
        if value.summary then
            return tostring(value.summary)
        end
        if value.unmitigated then
            return tostring(value.unmitigated)
        end
        if value.amount then
            return tostring(value.amount)
        end
        local parts = {}
        for _, item in ipairs(value) do
            table.insert(parts, tostring(item))
        end
        if #parts > 0 then
            return table.concat(parts, ", ")
        end
        return nil
    end
    return tostring(value)
end

local function appendLines(target, source, limit)
    if not source then
        return
    end
    if type(source) ~= "table" then
        table.insert(target, tostring(source))
        return
    end
    for _, line in ipairs(source) do
        table.insert(target, tostring(line))
        if limit and #target >= limit then
            return
        end
    end
end

local function getHealthLines(health)
    local lines = {}
    if not health then
        return lines
    end
    if type(health) == "number" then
        table.insert(lines, "Health: " .. formatNumber(health) .. " HP")
        return lines
    end
    if type(health) == "string" then
        table.insert(lines, "Health: " .. health)
        return lines
    end
    if type(health) ~= "table" then
        return lines
    end

    local value = health.value or health.total
    if value then
        table.insert(lines, "Health: " .. formatNumber(value) .. " HP")
    end
    if health.shared then
        table.insert(lines, "Shared pool: " .. formatNumber(health.shared) .. " HP")
    end
    if health.components then
        for _, component in ipairs(health.components) do
            local label = component.name or component.id or "Component"
            local componentValue = component.value or component.health or component.hp
            if componentValue then
                table.insert(lines, label .. ": " .. formatNumber(componentValue) .. " HP")
            elseif component.note then
                table.insert(lines, label .. ": " .. tostring(component.note))
            end
        end
    end
    appendLines(lines, health.notes)
    if health.source then
        table.insert(lines, "Source: " .. tostring(health.source))
    end
    if health.confidence then
        table.insert(lines, "Confidence: " .. tostring(health.confidence))
    end
    return lines
end

local function getDamageProfileLines(profile)
    local lines = {}
    if not profile then
        return lines
    end
    if type(profile) ~= "table" then
        table.insert(lines, tostring(profile))
        return lines
    end

    local fields = {
        { "Melee", profile.melee },
        { "Tank", profile.tank },
        { "Raid", profile.raid },
        { "Unmitigated", profile.unmitigated },
        { "School", profile.school },
        { "Schools", profile.schools },
        { "Mitigation", profile.mitigation },
        { "Notes", profile.notes },
    }
    for _, field in ipairs(fields) do
        local value = formatDossierValue(field[2])
        if value and value ~= "" then
            table.insert(lines, field[1] .. ": " .. value)
        end
    end
    appendLines(lines, profile.lines)
    if profile.source then
        table.insert(lines, "Source: " .. tostring(profile.source))
    end
    if profile.confidence then
        table.insert(lines, "Confidence: " .. tostring(profile.confidence))
    end
    return lines
end

local function abilityHasActor(ability, actor)
    if not ability or not actor then
        return false
    end
    if ability.actorId and ability.actorId == actor.id then
        return true
    end
    return listContains(ability.actorIds, actor.id)
end

local function abilityHasStage(ability, stage)
    if not ability or not stage then
        return false
    end
    if ability.stageId ~= nil then
        return ability.stageId == stage.id
    end
    return listContains(ability.stageIds, stage.id)
end

local function getDossierAbilities(encounter, selectedStage, selectedActor, filteredAbilities)
    if filteredAbilities and #filteredAbilities > 0 then
        return filteredAbilities
    end

    local fallback = {}
    if selectedActor then
        for _, ability in ipairs((encounter and encounter.abilities) or {}) do
            if abilityHasActor(ability, selectedActor) then
                table.insert(fallback, ability)
            end
        end
        if #fallback > 0 then
            return fallback
        end
    end

    if selectedStage then
        for _, ability in ipairs((encounter and encounter.abilities) or {}) do
            if abilityHasStage(ability, selectedStage) then
                table.insert(fallback, ability)
            end
        end
    end
    return fallback
end

local function getActorStageNames(addon, encounter, actor)
    local names = {}
    if not actor then
        return names
    end
    for _, stage in ipairs(addon:GetEncounterStages(encounter)) do
        if listContains(stage.actorIds, actor.id) then
            table.insert(names, stage.shortName or stage.name or stage.id)
        end
    end
    return names
end

local function addDossierSection(parent, title, lines, y, emptyText, limit)
    y = addCompactHeader(parent, title, y)
    if not lines or #lines == 0 then
        y = addCompactWrapped(parent, emptyText or "Not verified yet.", y, "GameFontDisableSmall", UI.Theme.textMuted)
        return y - 6
    end

    local shown = 0
    for _, line in ipairs(lines) do
        shown = shown + 1
        if limit and shown > limit then
            y = addCompactWrapped(parent, "+" .. tostring(#lines - limit) .. " more entries.", y, "GameFontDisableSmall", UI.Theme.textMuted)
            break
        end
        y = addCompactWrapped(parent, line, y)
    end
    return y - 6
end

local function getRoleJobLines(encounter, context, selectedStage, selectedActor)
    local lines = {}
    if selectedActor and selectedActor.roleText then
        local actorLines = selectedActor.roleText[context.mainRole] or selectedActor.roleText.special
        if addLimitedLines(lines, actorLines, 3) then
            return lines
        end
    end
    if selectedStage and selectedStage.roleText then
        local stageLines = selectedStage.roleText[context.mainRole] or selectedStage.roleText.special
        if addLimitedLines(lines, stageLines, 3) then
            return lines
        end
    end
    local roleLines = encounter.roles and (encounter.roles[context.mainRole] or encounter.roles.special) or {}
    if addLimitedLines(lines, roleLines, 3) then
        return lines
    end
    if selectedActor and addLimitedLines(lines, selectedActor.tactics, 3) then
        return lines
    end
    if selectedStage and addLimitedLines(lines, selectedStage.tactics, 3) then
        return lines
    end
    if addLimitedLines(lines, encounter.summary, 3) then
        return lines
    end
    return lines
end

local function getWipeRiskLines(encounter, abilities)
    local lines = {}
    for _, ability in ipairs(abilities or encounter.abilities or {}) do
        if Addon:GetAlertPriority(ability.priority) >= 90 and ability.deathExplanation then
            table.insert(lines, ability.deathExplanation)
            if #lines >= 3 then
                return lines
            end
        end
    end
    if addLimitedLines(lines, encounter.summary, 3) then
        return lines
    end
    return lines
end

local function abilityAppliesToRole(ability, context)
    if ability.roleText and ability.roleText[context.mainRole] then
        return true
    end
    if ability.priority == "personal_lethal" or ability.priority == "personal_danger" then
        return true
    end
    if ability.priority == "assigned_due" then
        return true
    end
    return false
end

local function sortAbilitiesForRole(addon, abilities, context)
    if addon:GetSetting("roleFocusedGuide") == false then
        return
    end
    table.sort(abilities, function(left, right)
        local leftApplies = abilityAppliesToRole(left, context)
        local rightApplies = abilityAppliesToRole(right, context)
        if leftApplies ~= rightApplies then
            return leftApplies
        end
        return addon:GetAlertPriority(left.priority) > addon:GetAlertPriority(right.priority)
    end)
end

local function formatSpellIds(ability)
    if not ability or not ability.spellIds or #ability.spellIds == 0 then
        return "unknown"
    end
    return table.concat(ability.spellIds, ", ")
end

local function addMechanicDetailLine(card, label, text, x, y, width, color)
    local line = UI.CreateText(card, label .. ": " .. tostring(text or ""), "GameFontHighlightSmall", width, "LEFT")
    line:SetPoint("TOPLEFT", card, "TOPLEFT", x, y)
    if color then
        line:SetTextColor(color.r, color.g, color.b, color.a or 1)
    end
    return line, y - math.max(20, line:GetStringHeight() + 8)
end

local function createSpellIcon(parent, texturePath)
    local template = BackdropTemplateMixin and "BackdropTemplate" or nil
    local frame = CreateFrame("Frame", nil, parent, template)
    frame:SetSize(52, 52)
    frame:EnableMouse(true)
    UI.ApplyBackdrop(frame, 0.012, 0.02, 0.026, 0.94, false)

    frame.icon = frame:CreateTexture(nil, "ARTWORK")
    frame.icon:SetPoint("TOPLEFT", frame, "TOPLEFT", 5, -5)
    frame.icon:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -5, 5)
    frame.icon:SetTexture(texturePath or "Interface\\Icons\\INV_Misc_QuestionMark")
    frame.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

    local glow = frame:CreateTexture(nil, "OVERLAY")
    glow:SetTexture("Interface\\Buttons\\WHITE8X8")
    glow:SetPoint("TOPLEFT", frame, "TOPLEFT", 5, -5)
    glow:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -5, 5)
    glow:SetVertexColor(UI.Theme.arcane.r, UI.Theme.arcane.g, UI.Theme.arcane.b, 0.12)
    glow:SetBlendMode("ADD")
    return frame
end

local function getSelectedStage(addon, encounter)
    local stages = addon:GetEncounterStages(encounter)
    if not encounter or not stages or #stages == 0 then
        return nil
    end
    addon.selectedGuidePhase = addon.selectedGuidePhase or {}
    local selectedStageId = addon.selectedGuidePhase[encounter.id] or stages[1].id
    for _, stage in ipairs(stages) do
        if stage.id == selectedStageId then
            return stage
        end
    end
    return stages[1]
end

local function getSelectedActor(addon, encounter, selectedStage)
    if not encounter or not encounter.actors or #encounter.actors == 0 then
        return nil
    end

    local actors = addon:GetActorsForStage(encounter, selectedStage)
    if not actors or #actors == 0 then
        return nil
    end

    addon.selectedGuideActor = addon.selectedGuideActor or {}
    local selectedActorId = addon.selectedGuideActor[encounter.id]
    for _, actor in ipairs(actors) do
        if actor.id == selectedActorId then
            return actor
        end
    end
    return nil
end

local function renderLeftGuideDetails(addon, parent, encounter, selectedStage, selectedActor, filteredAbilities)
    local y = -2
    local stages = addon:GetEncounterStages(encounter)
    if stages and #stages > 0 then
        y = addCompactHeader(parent, "Stages", y)
        local selectedStageId = selectedStage and selectedStage.id or stages[1].id
        local stageX = 0
        local stageY = y
        local stageWidth = (#stages > 4 and 86) or 92
        for _, stage in ipairs(stages) do
            local label = stage.shortName or stage.name or ("Stage " .. tostring(stage.id))
            local button = UI.Track(parent, UI.CreateButton(nil, parent, label, stageWidth, 23))
            stageX, stageY = addWrappedButton(parent, button, stageX, stageY, stageWidth)
            UI.SetButtonAccent(button, stage.id == selectedStageId and "selected" or "muted")
            button:SetScript("OnClick", function()
                Addon.selectedGuidePhase = Addon.selectedGuidePhase or {}
                Addon.selectedGuidePhase[encounter.id] = stage.id
                Addon.selectedGuideActor = Addon.selectedGuideActor or {}
                Addon.selectedGuideActor[encounter.id] = nil
                Addon:RefreshBossGuide({ scroll = 0 })
            end)
            UI.AddTooltip(button, stage.name or label, stage.summary or "")
        end
        y = stageY - 34

        local actors = addon:GetActorsForStage(encounter, selectedStage)
        if actors and #actors > 0 then
            y = addCompactHeader(parent, "Focus", y)
            local actorX = 0
            local actorY = y
            local allButton = UI.Track(parent, UI.CreateButton(nil, parent, "All", 58, 23))
            actorX, actorY = addWrappedButton(parent, allButton, actorX, actorY, 58)
            UI.SetButtonAccent(allButton, selectedActor and "muted" or "selected")
            allButton:SetScript("OnClick", function()
                Addon.selectedGuideActor = Addon.selectedGuideActor or {}
                Addon.selectedGuideActor[encounter.id] = nil
                Addon:RefreshBossGuide({ scroll = 0 })
            end)
            UI.AddTooltip(allButton, "All Members", "Show every mechanic for the selected stage.")

            local actorWidth = 132
            for _, actor in ipairs(actors) do
                local label = actor.shortName or actor.name
                local button = UI.Track(parent, UI.CreateButton(nil, parent, label, actorWidth, 23))
                actorX, actorY = addWrappedButton(parent, button, actorX, actorY, actorWidth)
                UI.SetButtonAccent(button, selectedActor and actor.id == selectedActor.id and "selected" or "muted")
                button:SetScript("OnClick", function()
                    Addon.selectedGuideActor = Addon.selectedGuideActor or {}
                    Addon.selectedGuideActor[encounter.id] = actor.id
                    Addon:RefreshBossGuide({ scroll = 0 })
                end)
                UI.AddTooltip(button, actor.name or label, actor.summary or "")
            end
            y = actorY - 34
        end
    end

    local focusName = (selectedActor and selectedActor.name) or (selectedStage and selectedStage.name) or encounter.name
    y = addCompactHeader(parent, "Dossier", y)
    y = addCompactWrapped(parent, focusName, y, "GameFontHighlight")

    local summary = (selectedActor and selectedActor.summary) or (selectedStage and selectedStage.summary) or encounter.summary
    if type(summary) == "table" then
        y = addCompactWrapped(parent, summary[1] or "", y, "GameFontHighlightSmall", UI.Theme.textMuted)
    elseif summary then
        y = addCompactWrapped(parent, summary, y, "GameFontHighlightSmall", UI.Theme.textMuted)
    end
    y = y - 4

    local healthLines = getHealthLines((selectedActor and selectedActor.health) or (selectedStage and selectedStage.health) or encounter.health)
    y = addDossierSection(parent, "Health", healthLines, y, "No verified health data attached yet.", 10)

    local damageLines = getDamageProfileLines((selectedActor and selectedActor.damageProfile) or (selectedStage and selectedStage.damageProfile) or encounter.damageProfile)
    y = addDossierSection(parent, "Damage Profile", damageLines, y, "Damage profile needs raid-log validation.", 10)

    if selectedActor then
        local stageNames = getActorStageNames(addon, encounter, selectedActor)
        if #stageNames > 0 then
            y = addDossierSection(parent, "Appears In", { table.concat(stageNames, ", ") }, y, nil, 2)
        end
    end

    local tacticLines = {}
    appendLines(tacticLines, selectedActor and selectedActor.tactics, 4)
    appendLines(tacticLines, selectedStage and selectedStage.tactics, 4)
    if #tacticLines > 0 then
        y = addDossierSection(parent, "Tactics", tacticLines, y, nil, 5)
    end

    local mechanicLines = {}
    for _, ability in ipairs(getDossierAbilities(encounter, selectedStage, selectedActor, filteredAbilities)) do
        local text = ability.name or ability.id
        local damage = Addon.GetSpellDamageText and Addon:GetSpellDamageText(ability) or nil
        if damage and damage ~= "" then
            text = text .. " - " .. damage
        else
            text = text .. " - " .. Addon:FormatSpellTiming(encounter, ability)
        end
        table.insert(mechanicLines, text)
        if #mechanicLines >= 7 then
            break
        end
    end
    y = addDossierSection(parent, "Key Mechanics", mechanicLines, y, "No actor-tagged mechanics yet; use All for the stage view.", 7)

    parent:SetHeight(math.max(320, math.abs(y) + 34))
    return y
end

local function addExecutiveCards(parent, encounter, context, selectedStage, selectedActor, abilities, y)
    local width = contentWidth(parent)
    local cardWidth = math.floor((width - 14) / 2)
    local roleCard = UI.Track(parent, UI.CreateCard(nil, parent, cardWidth, 148, "Your Jobs", "expanded"))
    roleCard._trcTextWidth = cardWidth - 30
    roleCard:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
    local lineY = -32
    for index, line in ipairs(getRoleJobLines(encounter, context, selectedStage, selectedActor)) do
        lineY = addCardLine(roleCard, tostring(index) .. ". " .. line, lineY, "GameFontHighlightSmall", UI.Theme.text)
    end

    local riskCard = UI.Track(parent, UI.CreateCard(nil, parent, cardWidth, 148, "Wipe Risks", "danger"))
    riskCard._trcTextWidth = cardWidth - 30
    riskCard:SetPoint("TOPLEFT", roleCard, "TOPRIGHT", 14, 0)
    lineY = -32
    for index, line in ipairs(getWipeRiskLines(encounter, abilities)) do
        lineY = addCardLine(riskCard, tostring(index) .. ". " .. line, lineY, "GameFontHighlightSmall", UI.Theme.text)
    end

    return y - 162
end

local function addModelControl(parent, label, x, deltaField, deltaValue, encounter)
    local button = UI.Track(parent, UI.CreateButton(nil, parent, label, 42, 21))
    button:SetPoint("BOTTOMLEFT", parent, "BOTTOMLEFT", x, 10)
    button:SetScript("OnClick", function()
        local ok, message = Addon:AdjustCurrentModelTuning(deltaField, deltaValue, encounter)
        Addon:Print(message)
        if ok then
            Addon:RefreshBossGuide({ scroll = 0 })
        end
    end)
    UI.AddTooltip(button, "Model Calibration", "Saved for this boss stage/focus. Use /coach model for finer control.")
    return x + 46
end

local function addQualityBadges(parent, encounter, y)
    local width = contentWidth(parent)
    local x = 0
    local rowY = y
    for _, data in ipairs(Addon:GetBossQualityBadges(encounter)) do
        local label = tostring(data.label or "")
        local badgeWidth = math.min(116, math.max(82, string.len(label) * 7 + 20))
        if x > 0 and x + badgeWidth > width then
            x = 0
            rowY = rowY - 24
        end
        local badge = UI.Track(parent, UI.CreateBadge(parent, label, badgeWidth, data.state))
        badge:SetPoint("TOPLEFT", parent, "TOPLEFT", x, rowY)
        UI.AddTooltip(badge, label, data.tooltip or "")
        x = x + badgeWidth + 6
    end
    return rowY - 30
end

function Addon:ShowBossGuide(encounterId, options)
    options = options or {}
    local encounter = self:GetEncounter(encounterId)
    if not encounter then
        local raidId = self.GetCurrentRaidId and self:GetCurrentRaidId() or self.selectedRaidId
        self:Print("Unknown boss guide; opening raid overview instead.")
        if raidId and self.raids and self.raids[raidId] and self.ShowRaidOverview then
            return self:ShowRaidOverview(raidId, {
                skipHistory = true,
                replace = true,
                routeId = "raid.detail",
                routeParams = { raidId = raidId },
            })
        end
        if self.ShowRaidHome then
            return self:ShowRaidHome({
                skipHistory = true,
                replace = true,
                routeId = "raids.home",
            })
        end
        return
    end

    local frame = self:CreateEncyclopedia()
    frame:Show()
    local params = options.routeParams or {
        encounterId = encounter.id,
        section = options.section or "overview",
    }
    params.encounterId = params.encounterId or encounter.id
    params.section = params.section or "overview"
    local route = { kind = "route", id = options.routeId or "boss.guide", params = params }
    self:PushMainView(route, options)
    self.currentMainRoute = route
    self.selectedMainTab = "guide"
    self:RefreshHeaderTabs()
    self.selectedEncounterId = encounter.id
    self.selectedRaidId = encounter.raidId
    self.navExpanded = self.navExpanded or {}
    self.navPhaseExpanded = self.navPhaseExpanded or {}
    self.navExpanded[encounter.raidId] = true
    local raidTheme = UI.RaidThemes[encounter.raidId]
    self.navPhaseExpanded[raidTheme and ("phase" .. tostring(raidTheme.phase)) or "other"] = true
    self:RefreshEncyclopediaNav()
    self:RenderBossGuide(encounter, {
        scroll = options.restoreScroll or 0,
        section = params.section,
    })
end

function Addon:RefreshBossGuide(options)
    options = options or {}
    if self.selectedEncounterId then
        local encounter = self:GetEncounter(self.selectedEncounterId)
        if encounter and self.MainFrame and self.MainFrame:IsShown() then
            local scroll = options.scroll
            if scroll == nil then
                scroll = self.MainFrame.bossScroll and self.MainFrame.bossScroll:GetVerticalScroll() or 0
            end
            self:RenderBossGuide(encounter, { scroll = scroll })
        end
    end
end

function Addon:RenderBossGuide(encounter, options)
    options = options or {}
    local frame, left, info, scrollFrame = self:UseBossGuideContent()

    local context = self:BuildPlayerContext(encounter)
    local section = options.section or (self:GetCurrentRouteParams() and self:GetCurrentRouteParams().section) or "overview"
    if section ~= "overview" and section ~= "mechanics" and section ~= "role" and section ~= "assignments" and section ~= "loot" and section ~= "prep" then
        section = "overview"
    end
    local selectedStage = getSelectedStage(self, encounter)
    local selectedActor = getSelectedActor(self, encounter, selectedStage)
    local filteredAbilities = self:GetAbilitiesForGuideFilter(encounter, selectedStage, selectedActor)
    sortAbilitiesForRole(self, filteredAbilities, context)
    local modelWidth = contentWidth(left)
    local rightWidth = contentWidth(info)
    local modelSubject = selectedActor or selectedStage

    local modelPane = UI.Track(left, UI.CreateCard(nil, left, modelWidth, 344, nil, "expanded"))
    modelPane._trcContentWidth = modelWidth - 28
    modelPane:SetPoint("TOPLEFT", left, "TOPLEFT", 0, 0)

    local modelTuning = self.GetModelTuning and self:GetModelTuning(encounter, modelSubject) or (encounter.modelTuning or {})
    local model = UI.CreateBossPortrait(modelPane, encounter, nil, {
        alpha = 0.94,
        phase = modelSubject,
        width = modelWidth - 24,
        height = 252,
        camDistanceScale = modelTuning.camDistanceScale or 2.55,
        portraitZoom = modelTuning.portraitZoom or 0,
        position = modelTuning.position,
        rotation = modelTuning.rotation or 0.32,
        facing = modelTuning.facing,
    })
    model:SetPoint("TOPLEFT", modelPane, "TOPLEFT", 12, -12)

    local modelTitle = UI.CreateText(modelPane, (selectedActor and selectedActor.name) or encounter.name, "GameFontNormalLarge", modelWidth - 28, "CENTER")
    modelTitle:SetPoint("TOP", model, "BOTTOM", 0, -14)
    modelTitle:SetTextColor(UI.Theme.gold.r, UI.Theme.gold.g, UI.Theme.gold.b, 1)

    local modelSubText = UI.CreateText(modelPane, (selectedStage and selectedStage.name) or (encounter.raidName or ""), "GameFontHighlightSmall", modelWidth - 32, "CENTER")
    modelSubText:SetPoint("TOP", modelTitle, "BOTTOM", 0, -7)
    modelSubText:SetTextColor(UI.Theme.arcane.r, UI.Theme.arcane.g, UI.Theme.arcane.b, 1)

    local phaseSummaryText = (selectedActor and (selectedActor.summary or selectedActor.tactic)) or (selectedStage and selectedStage.summary) or "Phase-aware model"
    local phaseSummary = UI.CreateText(modelPane, phaseSummaryText, "GameFontHighlightSmall", modelWidth - 32, "CENTER")
    phaseSummary:SetPoint("BOTTOM", modelPane, "BOTTOM", 0, 36)
    phaseSummary:SetTextColor(UI.Theme.textMuted.r, UI.Theme.textMuted.g, UI.Theme.textMuted.b, 1)

    local controlX = 12
    controlX = addModelControl(modelPane, "Z-", controlX, "zoom", -0.15, encounter)
    controlX = addModelControl(modelPane, "Z+", controlX, "zoom", 0.15, encounter)
    controlX = addModelControl(modelPane, "R-", controlX, "rotate", -0.12, encounter)
    controlX = addModelControl(modelPane, "R+", controlX, "rotate", 0.12, encounter)
    controlX = addModelControl(modelPane, "Up", controlX, "z", 0.04, encounter)
    addModelControl(modelPane, "Reset", controlX, "reset", 0, encounter)

    local leftScroll = UI.Track(left, CreateFrame("ScrollFrame", nil, left, "UIPanelScrollFrameTemplate"))
    leftScroll:SetPoint("TOPLEFT", left, "TOPLEFT", 0, -356)
    leftScroll:SetPoint("BOTTOMRIGHT", left, "BOTTOMRIGHT", -24, 0)

    local leftDetails = UI.Track(left, CreateFrame("Frame", nil, leftScroll))
    leftDetails:SetSize(modelWidth - 28, 420)
    leftDetails._trcContentWidth = modelWidth - 32
    leftScroll:SetScrollChild(leftDetails)
    renderLeftGuideDetails(self, leftDetails, encounter, selectedStage, selectedActor, filteredAbilities)
    leftScroll:SetVerticalScroll(0)

    local y = -4
    local title = UI.Track(info, UI.CreateText(info, encounter.name, "GameFontNormalHuge", math.max(220, rightWidth - 300), "LEFT"))
    title:SetPoint("TOPLEFT", info, "TOPLEFT", 0, y)
    title:SetTextColor(UI.Theme.gold.r, UI.Theme.gold.g, UI.Theme.gold.b, 1)

    local focusText = encounter.raidName or ""
    if selectedStage and selectedStage.name then
        focusText = focusText .. " / " .. selectedStage.name
    end
    if selectedActor and selectedActor.name then
        focusText = focusText .. " / " .. selectedActor.name
    end
    local raidText = UI.Track(info, UI.CreateText(info, focusText, "GameFontHighlight", math.max(220, rightWidth - 300), "LEFT"))
    raidText:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -6)
    raidText:SetTextColor(UI.Theme.arcane.r, UI.Theme.arcane.g, UI.Theme.arcane.b, 1)

    local testButton = UI.Track(info, UI.CreateButton(nil, info, "Test First Alert", 118, 24))
    testButton:SetPoint("TOPRIGHT", info, "TOPRIGHT", 0, y)
    testButton:SetScript("OnClick", function()
        local ability = filteredAbilities and filteredAbilities[1]
        if ability then
            Addon:TriggerAbility(encounter.id, ability.id)
        end
    end)
    local headerButtonAnchor = testButton

    local validateButton = UI.Track(info, UI.CreateButton(nil, info, "Validate", 86, 24))
    validateButton:SetPoint("RIGHT", headerButtonAnchor, "LEFT", -8, 0)
    UI.SetButtonAccent(validateButton, "expanded")
    validateButton:SetScript("OnClick", function()
        Addon:NavigateToRoute("tools.validationmode", { encounterId = encounter.id })
    end)
    headerButtonAnchor = validateButton

    local route = self.currentMainRoute
    if route and self.IsRouteFavorite then
        local favorite = self:IsRouteFavorite(route.id, route.params)
        local pinButton = UI.Track(info, UI.CreateButton(nil, info, favorite and "Pinned" or "Pin", 68, 24))
        pinButton:SetPoint("RIGHT", headerButtonAnchor, "LEFT", -8, 0)
        UI.SetButtonAccent(pinButton, favorite and "selected" or "muted")
        pinButton:SetScript("OnClick", function()
            Addon:ToggleRouteFavorite(route.id, route.params)
            Addon:NavigateToRoute(route.id, route.params, { replace = true })
        end)
    end

    y = y - 50
    if self.RenderRouteBreadcrumbs then
        y = self:RenderRouteBreadcrumbs(info, y, self.currentMainRoute)
    end
    y = addBossSectionTabs(self, info, y, encounter, section)
    y = addQualityBadges(info, encounter, y)
    y = y - 8

    if section == "loot" then
        y = addBossLoot(info, encounter, y)
    end

    if section == "overview" then
    y = addHeader(info, "Officer Snapshot", y)
    local notesButton = UI.Track(info, UI.CreateButton(nil, info, "Notes", 74, 24))
    notesButton:SetPoint("TOPRIGHT", info, "TOPRIGHT", 0, y + 28)
    UI.SetButtonAccent(notesButton, "expanded")
    notesButton:SetScript("OnClick", function()
        Addon:NavigateToRoute("tools.officernotes", { kind = "encounter", key = encounter.id, encounterId = encounter.id })
    end)
    local checklistButton = UI.Track(info, UI.CreateButton(nil, info, "Checklist", 92, 24))
    checklistButton:SetPoint("RIGHT", notesButton, "LEFT", -8, 0)
    UI.SetButtonAccent(checklistButton, "selected")
    checklistButton:SetScript("OnClick", function()
        Addon:NavigateToRoute("tools.checklist", { encounterId = encounter.id })
    end)
    local confidenceButton = UI.Track(info, UI.CreateButton(nil, info, "Confidence", 104, 24))
    confidenceButton:SetPoint("RIGHT", checklistButton, "LEFT", -8, 0)
    UI.SetButtonAccent(confidenceButton, "selected")
    confidenceButton:SetScript("OnClick", function()
        Addon:NavigateToRoute("tools.confidence", { kind = "boss", key = encounter.id, encounterId = encounter.id })
    end)
    local officerNote = self.GetOfficerNote and self:GetOfficerNote("encounter", encounter.id) or nil
    if officerNote and officerNote.note and officerNote.note ~= "" then
        y = addWrapped(info, "Officer note: " .. officerNote.note, y, "GameFontHighlightSmall")
    else
        y = addWrapped(info, "No private officer note saved for this boss.", y, "GameFontDisableSmall")
    end
    local checklistRows = self.GetRaidNightChecklistRows and self:GetRaidNightChecklistRows(encounter) or {}
    for index, row in ipairs(checklistRows) do
        if index > 4 then
            break
        end
        local color = row.state == "danger" and UI.Theme.ember or (row.state == "selected" and UI.Theme.gold or UI.Theme.textMuted)
        y = addWrapped(info, tostring(row.label or "Check") .. ": " .. tostring(row.detail or ""), y, "GameFontHighlightSmall", color)
    end
    y = y - 8

    y = addOneScreenSummary(self, info, encounter, context, filteredAbilities, y)
    y = y - 4

    y = addHeader(info, "Fight Signal", y)
    local confidence = self:GetEncounterConfidence(encounter)
    local confidenceBadge = UI.Track(info, UI.CreateBadge(info, confidence.label, 84, confidence.state))
    confidenceBadge:SetPoint("TOPRIGHT", info, "TOPRIGHT", 0, y + 28)
    UI.AddTooltip(confidenceBadge, "Encounter Confidence", confidence.detail)
    y = addLine(info, "Phase: " .. tostring(confidence.phaseLabel or "unknown"), y, "GameFontHighlight", UI.Theme.arcane)
    y = addWrapped(info, confidence.detail, y, "GameFontHighlightSmall")
    y = y - 6

    y = addHeader(info, "Raid Requirement Fit", y)
    local compButton = UI.Track(info, UI.CreateButton(nil, info, "Comp", 74, 24))
    compButton:SetPoint("TOPRIGHT", info, "TOPRIGHT", 0, y + 28)
    UI.SetButtonAccent(compButton, "selected")
    compButton:SetScript("OnClick", function()
        Addon:NavigateToRoute("tools.comp", { encounterId = encounter.id })
    end)
    local autofillButton = UI.Track(info, UI.CreateButton(nil, info, "Autofill", 86, 24))
    autofillButton:SetPoint("RIGHT", compButton, "LEFT", -8, 0)
    UI.SetButtonAccent(autofillButton, "expanded")
    autofillButton:SetScript("OnClick", function()
        Addon:NavigateToRoute("tools.autofill", { encounterId = encounter.id })
    end)
    for _, row in ipairs(self.GetBossRequirementRows and self:GetBossRequirementRows(encounter) or {}) do
        local color = row.state == "danger" and UI.Theme.ember or (row.state == "expanded" and UI.Theme.fel or UI.Theme.textMuted)
        y = addLine(info, tostring(row.label) .. ": " .. tostring(row.detail), y, "GameFontHighlightSmall", color)
    end
    y = y - 8

    y = addHeader(info, "Phase Timeline", y)
    for _, line in ipairs(self:GetPhaseTimelineLines(encounter, selectedStage)) do
        y = addLine(info, line, y, "GameFontHighlightSmall")
    end
    y = y - 8

    y = addExecutiveCards(info, encounter, context, selectedStage, selectedActor, filteredAbilities, y)

    y = addHeader(info, "3 Things You Must Know", y)
    local summaryLines = {}
    if selectedActor and selectedActor.summary then
        table.insert(summaryLines, selectedActor.summary)
    end
    addLimitedLines(summaryLines, selectedActor and selectedActor.tactics, 3)
    if selectedStage and selectedStage.summary then
        table.insert(summaryLines, selectedStage.summary)
    end
    addLimitedLines(summaryLines, selectedStage and selectedStage.tactics, 3)
    if #summaryLines == 0 then
        addLimitedLines(summaryLines, encounter.summary, 3)
    end
    for index, line in ipairs(summaryLines) do
        y = addLine(info, index .. ". " .. line, y)
    end
    y = y - 8
    end

    if section == "role" then
    y = addHeader(info, "My Job This Fight", y)
    for _, line in ipairs(self:GetMyJobSummaryLines(encounter, context, selectedStage, selectedActor, 7)) do
        y = addLine(info, "- " .. line, y, "GameFontHighlightSmall")
    end
    y = y - 6

    y = addHeader(info, "Role Tabs", y)
    local roles = { "tank", "healer", "melee", "ranged", "special" }
    local roleX = 0
    local roleY = y
    for _, role in ipairs(roles) do
        local buttonWidth = 92
        local button = UI.Track(info, UI.CreateButton(nil, info, formatRole(role), buttonWidth, 23))
        roleX, roleY = addWrappedButton(info, button, roleX, roleY, buttonWidth)
        UI.SetButtonAccent(button, role == context.mainRole and "selected" or nil)
        button:SetScript("OnClick", function()
            if role ~= "special" then
                Addon:SetMainRole(role)
            else
                Addon:SetEncounterRole("Special")
            end
            Addon:RefreshBossGuide()
        end)
    end
    y = roleY - 34

    local roleLines = getRoleJobLines(encounter, context, selectedStage, selectedActor)
    for _, line in ipairs(roleLines or {}) do
        y = addLine(info, "- " .. line, y)
    end
    y = y - 8

    y = addHeader(info, "Strategy Profile", y)
    local selectedStrategy = self:GetSelectedStrategy(encounter.id) or encounter.defaultStrategy or (encounter.strategyProfiles and encounter.strategyProfiles[1]) or "default"
    local strategyX = 0
    local strategyY = y
    local profileIds = self.Utils.CopyTable(encounter.strategyProfiles or { "default" })
    if not self.Utils.TableContains(profileIds, "guild_custom") then
        table.insert(profileIds, "guild_custom")
    end
    for _, profileId in ipairs(profileIds) do
        local profile = self:GetStrategyProfile(profileId)
        local label = profile and profile.name or profileId
        if profileId == selectedStrategy then
            label = "* " .. label
        end
        local buttonWidth = 136
        local button = UI.Track(info, UI.CreateButton(nil, info, label, buttonWidth, 23))
        strategyX, strategyY = addWrappedButton(info, button, strategyX, strategyY, buttonWidth)
        UI.SetButtonAccent(button, profileId == selectedStrategy and "selected" or nil)
        button:SetScript("OnClick", function()
            Addon:SetSelectedStrategy(encounter.id, profileId)
            Addon:RefreshBossGuide()
        end)
        UI.AddTooltip(button, label, profile and profile.description or "")
    end
    y = strategyY - 36
    local selectedProfile = self:GetStrategyProfile(selectedStrategy)
    if selectedProfile and selectedProfile.description then
        y = addWrapped(info, "Selected strategy: " .. selectedProfile.description, y, "GameFontHighlightSmall")
    end
    local customStrategy = self:GetCustomStrategy(encounter.id)
    if customStrategy and customStrategy.note and customStrategy.note ~= "" then
        y = addWrapped(info, "Custom strategy: " .. customStrategy.note, y, "GameFontHighlightSmall")
    end
    y = y - 4
    end

    if section == "assignments" then
    y = addHeader(info, "Assignment Coverage", y)
    for _, line in ipairs(self:GetAssignmentCoverageLines(encounter, 6)) do
        y = addLine(info, line, y, "GameFontHighlightSmall")
    end
    y = y - 8
    end

    if section == "prep" then
    y = addHeader(info, "Damage Truth Table", y)
    for _, line in ipairs(self:GetDamageTruthLines(encounter, selectedStage, selectedActor, 7)) do
        y = addWrapped(info, line, y, "GameFontHighlightSmall")
    end
    y = y - 8
    end

    if section == "mechanics" then
    y = addHeader(info, "Mechanics", y)
    if #filteredAbilities == 0 then
        y = addWrapped(info, "No mechanics are tagged for this focus yet. Switch to All or another stage/member.", y, "GameFontDisable")
    end
    for _, ability in ipairs(filteredAbilities or {}) do
        local state, priorityLabel, priorityHelp = UI.GetPriorityState(ability.priority)
        local mechanic = UI.Track(info, UI.CreateCard(nil, info, rightWidth, 212, nil, state))
        mechanic:SetPoint("TOPLEFT", info, "TOPLEFT", 0, y)

        local icon = createSpellIcon(mechanic, Addon:GetSpellIconForAbility(ability, encounter.icon))
        icon:SetPoint("TOPLEFT", mechanic, "TOPLEFT", 14, -12)

        local textX = 78
        local textWidth = rightWidth - 202
        local name = UI.CreateText(mechanic, ability.name, "GameFontNormalLarge", textWidth, "LEFT")
        name:SetPoint("TOPLEFT", mechanic, "TOPLEFT", textX, -10)
        name:SetTextColor(UI.Theme.gold.r, UI.Theme.gold.g, UI.Theme.gold.b, 1)

        local priorityBadge = UI.CreateBadge(mechanic, priorityLabel, 96, state)
        priorityBadge:SetPoint("TOPRIGHT", mechanic, "TOPRIGHT", -12, -10)
        UI.AddTooltip(priorityBadge, priorityLabel, priorityHelp)

        local applies = abilityAppliesToRole(ability, context)
        local roleBadge = UI.CreateBadge(mechanic, applies and "For You" or "Raid Note", 82, applies and "expanded" or "muted")
        roleBadge:SetPoint("TOPRIGHT", priorityBadge, "BOTTOMRIGHT", 0, -5)
        UI.AddTooltip(roleBadge, applies and "Relevant to Your Role" or "Raid Context", applies and "This mechanic applies to your current role or personal survival." or "Useful fight context, but not usually your immediate role job.")

        local timing = UI.CreateText(mechanic, "Timing: " .. Addon:FormatSpellTiming(encounter, ability), "GameFontDisableSmall", textWidth, "LEFT")
        timing:SetPoint("TOPLEFT", name, "BOTTOMLEFT", 0, -6)
        timing:SetTextColor(UI.Theme.arcane.r, UI.Theme.arcane.g, UI.Theme.arcane.b, 1)
        local timingSource = Addon:GetSpellTimingSourceForAbility(ability)
        if timingSource then
            UI.AddTooltip(icon, ability.name, "Timing seed: " .. timingSource .. "\nSpell IDs: " .. formatSpellIds(ability))
        else
            UI.AddTooltip(icon, ability.name, "Spell IDs: " .. formatSpellIds(ability))
        end

        local practice = UI.CreateButton(nil, mechanic, "Practice", 82, 22)
        practice:SetPoint("BOTTOMRIGHT", mechanic, "BOTTOMRIGHT", -12, 9)
        UI.SetButtonAccent(practice, state)
        practice:SetScript("OnClick", function()
            Addon:TriggerAbility(encounter.id, ability.id)
        end)

        local lineY = -76
        local detailsWidth = rightWidth - 30
        local _
        _, lineY = addMechanicDetailLine(mechanic, "Impact", Addon:GetSpellImpactText(ability), 14, lineY, detailsWidth, UI.Theme.text)
        local damageText = Addon:GetSpellDamageText(ability)
        if damageText and damageText ~= "" then
            _, lineY = addMechanicDetailLine(mechanic, "Damage", damageText, 14, lineY, detailsWidth, UI.Theme.gold)
        end
        _, lineY = addMechanicDetailLine(mechanic, "During", Addon:GetSpellDuringText(ability, context), 14, lineY, detailsWidth, UI.Theme.fel)
        _, lineY = addMechanicDetailLine(mechanic, "Trick", Addon:GetSpellTrickText(ability, context), 14, lineY, detailsWidth, UI.Theme.textMuted)

        local source = UI.CreateText(mechanic, "Spell IDs: " .. formatSpellIds(ability), "GameFontDisableSmall", rightWidth - 106, "LEFT")
        source:SetPoint("BOTTOMLEFT", mechanic, "BOTTOMLEFT", 14, 10)

        local detailDepth = math.abs(lineY + 76)
        local mechanicHeight = math.max(212, 126 + detailDepth)
        mechanic:SetHeight(mechanicHeight)
        y = y - mechanicHeight - 10
    end
    end

    if section == "prep" then
    y = y - 4
    y = addHeader(info, "Pre-Pull Checklist", y)
    local prepButton = UI.Track(info, UI.CreateButton(nil, info, "Open In Main Panel", 150, 24))
    prepButton:SetPoint("TOPRIGHT", info, "TOPRIGHT", 0, y + 28)
    prepButton:SetScript("OnClick", function()
        Addon:ShowPrePullChecklist()
    end)
    local planButton = UI.Track(info, UI.CreateButton(nil, info, "Pull Plan", 94, 24))
    planButton:SetPoint("RIGHT", prepButton, "LEFT", -8, 0)
    UI.SetButtonAccent(planButton, "selected")
    planButton:SetScript("OnClick", function()
        Addon:NavigateToRoute("tools.pullplan", { encounterId = encounter.id })
    end)
    local reviewButton = UI.Track(info, UI.CreateButton(nil, info, "Review", 78, 24))
    reviewButton:SetPoint("RIGHT", planButton, "LEFT", -8, 0)
    UI.SetButtonAccent(reviewButton, "expanded")
    reviewButton:SetScript("OnClick", function()
        Addon:NavigateToRoute("tools.review")
    end)
    y = addLine(info, "Role: " .. context.mainRoleLabel, y)
    y = addLine(info, "Assignment: " .. ((context.assignment and context.assignment.customText) or context.encounterRole or "None"), y)
    for _, status in ipairs(self:GetEncounterConsumableStatuses(encounter)) do
        local ready
        if status.manual then
            ready = "manual check"
        elseif status.ready then
            ready = "ready"
        elseif status.count and status.count > 0 then
            ready = "cooldown"
        else
            ready = "missing"
        end
        y = addLine(info, status.label .. ": " .. ready, y)
    end
    y = y - 8
    end

    if section == "overview" then
    y = addHeader(info, "Metadata and Limitations", y)
    if encounter.metadata then
        y = addLine(info, "Verified: " .. (encounter.metadata.verified and "yes" or "needs raid validation"), y)
        y = addWrapped(info, "Source: " .. tostring(encounter.metadata.source or "unknown"), y)
        y = addLine(info, "Last updated: " .. tostring(encounter.metadata.lastUpdated or "unknown"), y)
        y = addLine(info, "Exact direction guidance: not assumed by this addon", y)
    end
    for _, line in ipairs(self:GetEncounterAuditScoreLines(encounter)) do
        y = addLine(info, line, y, "GameFontHighlightSmall")
    end
    local localValidation = self:GetContentValidation(encounter.id, "encounter")
    y = addLine(info, "Local raid validation: " .. (localValidation and localValidation.status or "not recorded"), y)
    local validateButton = UI.Track(info, UI.CreateButton(nil, info, "Validation Panel", 130, 24))
    validateButton:SetPoint("TOPRIGHT", info, "TOPRIGHT", 0, y + 26)
    validateButton:SetScript("OnClick", function()
        Addon:NavigateToRoute("tools.validation", { encounterId = encounter.id })
    end)
    y = y - 8
    end

    if section == "assignments" then
    y = addHeader(info, "Raid Leader Notes", y)
    local note = self:GetCustomBossNote(encounter.id)
    if note == "" then
        y = addWrapped(info, "No custom note saved. Use /coach note " .. encounter.key .. " <note text> to add one.", y, "GameFontDisable")
    else
        y = addWrapped(info, note, y)
    end

    if not InCombatLockdown or not InCombatLockdown() then
        local edit = UI.Track(info, CreateFrame("EditBox", nil, info, "InputBoxTemplate"))
        edit:SetSize(math.max(220, rightWidth - 112), 28)
        edit:SetAutoFocus(false)
        edit:SetText(note or "")
        edit:SetPoint("TOPLEFT", info, "TOPLEFT", 0, y - 6)

        local save = UI.Track(info, UI.CreateButton(nil, info, "Save Note", 92, 24))
        save:SetPoint("LEFT", edit, "RIGHT", 12, 0)
        save:SetScript("OnClick", function()
            Addon:SetCustomBossNote(encounter.id, edit:GetText() or "")
            edit:ClearFocus()
            Addon:RefreshBossGuide()
        end)
        y = y - 46
    end
    end

    if section == "overview" then
    y = y - 8
    y = addHeader(info, "Learning", y)
    for _, line in ipairs(self:GetLearningSummary(encounter)) do
        y = addLine(info, line, y, "GameFontHighlightSmall")
    end
    end

    local pageHeight = math.max(900, math.abs(y) + 80, 520)
    info:SetHeight(pageHeight)
    scrollFrame:SetVerticalScroll(options.scroll or 0)
end
