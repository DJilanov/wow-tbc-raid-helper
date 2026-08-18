local ADDON_NAME, ns = ...
local Addon = TbcRaidCoach

function Addon:GetContentValidation(encounterId, abilityId)
    if not self.charDB then
        return nil
    end
    self.charDB.contentValidation = self.charDB.contentValidation or {}
    local key = tostring(encounterId or "unknown") .. ":" .. tostring(abilityId or "encounter")
    return self.charDB.contentValidation[key]
end

function Addon:SetContentValidation(encounterId, abilityId, status, note)
    if not self.charDB then
        return
    end
    self.charDB.contentValidation = self.charDB.contentValidation or {}
    local key = tostring(encounterId or "unknown") .. ":" .. tostring(abilityId or "encounter")
    self.charDB.contentValidation[key] = {
        status = status or "needs_review",
        note = self.Utils.Trim(note or ""),
        updatedAt = date and date("%Y-%m-%d %H:%M:%S") or tostring(GetTime and GetTime() or 0),
    }
end

function Addon:PrintValidationSummary(encounterId)
    local encounter = self:GetEncounter(encounterId) or self:GetActiveEncounter()
    if not encounter then
        self:Print("Open or target a supported encounter first.")
        return
    end

    self:Print("=== Validation: " .. encounter.name .. " ===")
    for _, ability in ipairs(encounter.abilities or {}) do
        local validation = self:GetContentValidation(encounter.id, ability.id)
        self:Print(ability.name .. ": " .. (validation and validation.status or "not locally validated"))
    end
end
