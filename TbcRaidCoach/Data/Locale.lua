local ADDON_NAME, ns = ...
local Addon = TbcRaidCoach

Addon.Locales = Addon.Locales or {
    enUS = {
        addonName = "DJ TBC Raid Assistant",
        openGuide = "Open guide",
        panic = "What do I do?",
    },
}

function Addon:GetLocaleTable()
    local locale = GetLocale and GetLocale() or "enUS"
    return self.Locales[locale] or self.Locales.enUS
end

function Addon:L(key)
    local locale = self:GetLocaleTable()
    return locale[key] or key
end
