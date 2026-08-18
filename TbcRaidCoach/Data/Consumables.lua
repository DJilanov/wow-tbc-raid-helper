local ADDON_NAME, ns = ...
local Addon = TbcRaidCoach

Addon.Consumables = {
    healthstone = {
        label = "Healthstone",
        itemIds = { 22103, 22104, 22105, 36892 },
        aliases = { "healthstone", "hs" },
    },
    super_healing_potion = {
        label = "Super Healing Potion",
        itemIds = { 22829 },
        aliases = { "healing potion", "pot" },
    },
    mana_potion = {
        label = "Mana Potion",
        itemIds = { 22832, 13444, 31677, 18253 },
        aliases = { "mana potion", "super mana", "fel mana", "major mana" },
    },
    major_shadow_protection_potion = {
        label = "Major Shadow Protection Potion",
        itemIds = { 22836 },
        aliases = { "shadow protection", "shadow pot", "mspp" },
    },
    major_fire_protection_potion = {
        label = "Major Fire Protection Potion",
        itemIds = { 22841 },
        aliases = { "fire protection", "fire pot" },
    },
    major_frost_protection_potion = {
        label = "Major Frost Protection Potion",
        itemIds = { 22842 },
        aliases = { "frost protection", "frost pot" },
    },
    major_nature_protection_potion = {
        label = "Major Nature Protection Potion",
        itemIds = { 22844 },
        aliases = { "nature protection", "nature pot" },
    },
    major_arcane_protection_potion = {
        label = "Major Arcane Protection Potion",
        itemIds = { 22845 },
        aliases = { "arcane protection", "arcane pot" },
    },
    tears_of_the_goddess = {
        label = "Tears of the Goddess",
        itemIds = { 24494, 32111 },
        aliases = { "tears", "tear" },
    },
    flask = {
        label = "Raid flask or elixirs",
        itemIds = {},
        aliases = { "flask", "elixirs" },
        manual = true,
    },
}

local function getItemCount(itemId)
    if not GetItemCount then
        return 0
    end
    local ok, count = pcall(GetItemCount, itemId, false, false)
    if ok and count then
        return count
    end
    return 0
end

local function getItemCooldown(itemId)
    if not GetItemCooldown then
        return 0, 0, 0
    end
    local ok, start, duration, enable = pcall(GetItemCooldown, itemId)
    if ok then
        return start or 0, duration or 0, enable or 0
    end
    return 0, 0, 0
end

function Addon:GetConsumableStatus(key)
    local data = self.Consumables and self.Consumables[key]
    if not data then
        return {
            label = tostring(key),
            count = 0,
            ready = false,
            known = false,
        }
    end

    if data.manual then
        return {
            label = data.label,
            count = nil,
            ready = nil,
            known = false,
            manual = true,
        }
    end

    local total = 0
    local ready = false
    local cooldownRemaining = nil

    for _, itemId in ipairs(data.itemIds or {}) do
        local count = getItemCount(itemId)
        total = total + count
        if count > 0 then
            local start, duration, enable = getItemCooldown(itemId)
            if enable ~= 0 and (not duration or duration == 0 or start == 0) then
                ready = true
                cooldownRemaining = 0
            elseif start and duration then
                local remaining = math.max(0, start + duration - (GetTime and GetTime() or 0))
                cooldownRemaining = cooldownRemaining and math.min(cooldownRemaining, remaining) or remaining
                if remaining <= 0 then
                    ready = true
                end
            end
        end
    end

    return {
        label = data.label,
        count = total,
        ready = ready,
        cooldownRemaining = cooldownRemaining,
        known = true,
    }
end

function Addon:GetEncounterConsumableStatuses(encounter)
    local statuses = {}
    for _, key in ipairs((encounter and encounter.consumables) or {}) do
        table.insert(statuses, self:GetConsumableStatus(key))
    end
    return statuses
end
