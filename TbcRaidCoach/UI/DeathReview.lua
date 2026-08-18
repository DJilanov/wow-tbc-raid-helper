local ADDON_NAME, ns = ...
local Addon = TbcRaidCoach
local UI = Addon.UI

local function findLastDamage()
    local damage = Addon.recentDamage or {}
    return damage[#damage]
end

local function buildDamageTimeline()
    local damage = Addon.recentDamage or {}
    local lines = {}
    local startIndex = math.max(1, #damage - 4)
    for index = startIndex, #damage do
        local event = damage[index]
        local amount = event.amount and (" - " .. tostring(event.amount)) or ""
        table.insert(lines, (event.spellName or tostring(event.spellId or "Unknown")) .. amount)
    end
    if #lines == 0 then
        table.insert(lines, "No recent personal damage recorded.")
    end
    return table.concat(lines, "\n")
end

local function findRecentAlertReason(ability)
    if not Addon.GetRecentTrustEvents then
        return nil
    end

    local events = Addon:GetRecentTrustEvents(12)
    for index = #events, 1, -1 do
        local event = events[index]
        if event.type == "alert" then
            if ability and event.abilityId == ability.id then
                return event.reason
            end
            if Addon.currentAlert and event.text == Addon.currentAlert.mainText then
                return event.reason
            end
        end
    end

    return Addon.currentAlert and Addon.currentAlert.reason or nil
end

function Addon:CreateDeathReview()
    if self.DeathReviewFrame then
        return self.DeathReviewFrame
    end

    local frame = UI.CreatePanel("TbcRaidCoachDeathReview", UIParent, 560, 400, 0.04, 0.035, 0.035, 0.96)
    frame:SetFrameStrata("DIALOG")
    frame:SetPoint("CENTER", UIParent, "CENTER", 0, -80)
    frame:Hide()
    frame.title = UI.CreateText(frame, "Death Review", "GameFontNormalLarge", 450, "LEFT")
    frame.title:SetPoint("TOPLEFT", frame, "TOPLEFT", 18, -16)
    frame.title:SetTextColor(1, 0.55, 0.42, 1)

    frame.close = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
    frame.close:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -4, -4)

    frame.body = UI.CreateText(frame, "", "GameFontHighlight", 520, "LEFT")
    frame.body:SetPoint("TOPLEFT", frame.title, "BOTTOMLEFT", 0, -14)

    frame.practice = UI.CreateButton(nil, frame, "Practice This", 120, 25)
    frame.practice:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 18, 16)

    self.DeathReviewFrame = frame
    return frame
end

function Addon:ShowDeathReview()
    if not self:GetSetting("deathCoach") then
        return
    end

    local frame = self:CreateDeathReview()
    local last = findLastDamage()
    local encounter = self:GetActiveEncounter()
    local ability = nil

    if last and last.spellId then
        local foundEncounter, foundAbility = self:FindEncounterByAbility(last.spellId)
        encounter = foundEncounter or encounter
        ability = foundAbility
    end

    if not ability and self.currentAlert and self.currentAlert.abilityId then
        encounter = self.currentAlert.encounterId and self:GetEncounter(self.currentAlert.encounterId) or encounter
        ability = encounter and self:FindAbilityByAlias(encounter, self.currentAlert.abilityId) or nil
    end

    local killedBy = last and (last.spellName or tostring(last.spellId)) or "Unknown"
    local amount = last and last.amount and (" (" .. tostring(last.amount) .. " damage)") or ""
    local cause = ability and ability.deathExplanation or "Review the last mechanic and check whether a survival item or movement response was missed."
    local nextTime = ability and (ability.normalText or ability.newPlayerText or "Handle the mechanic earlier.") or "Use /coach panic during the pull if you are unsure."
    local alertReason = findRecentAlertReason(ability)
    local alertReasonText = alertReason and ("\n\nWhy alert showed: " .. self.Utils.Truncate(alertReason, 180)) or ""

    frame.body:SetText("You died to: " .. killedBy .. amount .. "\n\nLikely cause: " .. cause .. alertReasonText .. "\n\nDamage timeline:\n" .. buildDamageTimeline() .. "\n\nNext time: " .. nextTime)
    frame.practice:SetScript("OnClick", function()
        if encounter and ability then
            Addon:TriggerAbility(encounter.id, ability.id)
        else
            Addon:ShowPanicInstruction()
        end
    end)
    frame:Show()

    self:RecordDeathEvent({
        encounterId = encounter and encounter.id,
        abilityId = ability and ability.id,
        spellId = last and last.spellId,
        spellName = killedBy,
        cause = cause,
        alertReason = alertReason,
    })

    if encounter and ability then
        self:RecordMechanicFailure(encounter.id, ability.id)
    end
end
