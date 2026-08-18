local ADDON_NAME, ns = ...
local Addon = TbcRaidCoach

Addon.ContentMetadata = {
    lastUpdated = "2026-08-13",
    source = "Local DBM-Raids-BC spell trigger comparison plus TBC encounter guide modeling",
    verificationLevels = {
        combat_log = "Spell ID is used by combat log or cast events in tested boss mod data.",
        guide = "Guide behavior is strategic guidance and should be raid-tested.",
        limited = "API limitations prevent exact positional certainty.",
    },
    limitations = {
        exactDirection = false,
        exactPlayerPosition = false,
        talentSpecDetection = false,
        secureCombatButtonChanges = false,
    },
}

function Addon:BuildMetadata(source, verified)
    return {
        verified = verified == true,
        source = source or self.ContentMetadata.source,
        lastUpdated = self.ContentMetadata.lastUpdated,
        limitations = {
            exactDirection = false,
            exactPlayerPosition = false,
            talentSpecDetection = false,
            secureCombatButtonChanges = false,
        },
    }
end
