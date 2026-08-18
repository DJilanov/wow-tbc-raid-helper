local ADDON_NAME, ns = ...
local Addon = TbcRaidCoach

Addon.ClassData = {
    DRUID = {
        defaultRole = "healer",
        survival = "Use Barkskin before heavy damage. Innervate early if assigned.",
        dispel = "Remove Curse or poison if assigned; survival comes first during personal mechanics.",
        mechanics = {
            air_burst = "Cat form is not a substitute for Tears. Use Tears before landing.",
            fatal_attraction = "Barkskin can help while you spread.",
            bloodboil = "HoT the active Fel Rage target if healing.",
        },
    },
    HUNTER = {
        defaultRole = "ranged",
        survival = "Keep range, use Deterrence if trapped in lethal melee danger, and use Healthstone early.",
        assignment = "Misdirection assignments matter most on pull and add pickups.",
        mechanics = {
            inferno = "Move first, then help slow or misdirect the infernal if assigned.",
            parasite = "Move away before parasites spawn so they do not hit the raid.",
        },
    },
    MAGE = {
        defaultRole = "ranged",
        survival = "Ice Block can save a bad personal mechanic, but it is not a positioning fix.",
        dispel = "Decurse immediately when assigned and safe.",
        mechanics = {
            air_burst = "Use Tears before landing. Slow Fall can help, but do not delay Tears.",
            fatal_attraction = "Blink away from other players if it is safe.",
            doomfire = "Blink sideways out of Doomfire, not through the raid.",
        },
    },
    PALADIN = {
        defaultRole = "healer",
        survival = "Divine Shield can save you, but keep cleanse and tank duties assigned.",
        dispel = "Cleanse priority targets when assigned.",
        mechanics = {
            silence = "Pre-position before silence and avoid losing line of sight on tanks.",
            bloodboil = "Use Blessing of Protection only if your raid strategy calls for it.",
        },
    },
    PRIEST = {
        defaultRole = "healer",
        survival = "Shield yourself before predictable raid damage if you can spare the global.",
        dispel = "Dispel assigned targets quickly; do not chase dispels through lethal ground.",
        mechanics = {
            fear = "Fear Ward or Tremor coverage must be planned before the pull.",
            air_burst = "Levitate can help, but use Tears if the strategy requires it.",
            grip = "Dispel Grip if assigned and the target is safe to reach.",
        },
    },
    ROGUE = {
        defaultRole = "melee",
        survival = "Cloak of Shadows can save magic damage if timed before the lethal tick.",
        interrupt = "Kick only your assigned order unless the raid leader calls emergency backup.",
        mechanics = {
            fatal_attraction = "Sprint out immediately, then return after the debuff ends.",
            spirit_shock = "Save energy for your interrupt turn.",
            bloodboil = "Stay out of cleave range unless your group is soaking.",
        },
    },
    SHAMAN = {
        defaultRole = "healer",
        survival = "Use Nature's Swiftness or a potion before the next predictable raid hit.",
        dispel = "Cleanse poison or disease only if assigned and safe.",
        mechanics = {
            fear = "Drop Tremor Totem before fear if your group relies on you.",
            bloodlust = "Use Bloodlust/Heroism only at the assigned timing.",
            air_burst = "Do not rely on self-healing while falling; use Tears.",
        },
    },
    WARLOCK = {
        defaultRole = "ranged",
        survival = "Healthstone early. Shadow Ward before predictable shadow damage.",
        assignment = "If warlock tanking, threat and survival beat damage.",
        mechanics = {
            fatal_attraction = "Shadow Ward or Healthstone if low while you spread.",
            shadow_demon = "If demon tanking, keep range and threat; call if cooldowns are missing.",
            bloodboil = "Soulstone assignment should be set before pull.",
        },
    },
    WARRIOR = {
        defaultRole = "tank",
        survival = "Shield Wall and Last Stand are for predictable lethal spikes, not after you are already dead.",
        interrupt = "Pummel or Shield Bash on your assigned order.",
        mechanics = {
            shear = "Keep Shield Block active for Shear windows.",
            spirit_shock = "Save rage for interrupt turns.",
            spine = "Taunt immediately if the active tank is spined.",
        },
    },
}

function Addon:GetClassDefaultRole(classFileName)
    local classData = self.ClassData and self.ClassData[classFileName]
    return (classData and classData.defaultRole) or "ranged"
end

function Addon:GetClassMechanicTip(classFileName, ability)
    if not classFileName or not ability then
        return nil
    end

    if ability.classText and ability.classText[classFileName] then
        return ability.classText[classFileName]
    end

    local classData = self.ClassData and self.ClassData[classFileName]
    if classData and classData.mechanics and classData.mechanics[ability.id] then
        return classData.mechanics[ability.id]
    end

    if classData then
        if ability.assignmentType == "interrupt" and classData.interrupt then
            return classData.interrupt
        end
        if ability.assignmentType == "dispel" and classData.dispel then
            return classData.dispel
        end
        if ability.priority == "personal_lethal" or ability.priority == "survival" then
            return classData.survival
        end
    end

    return nil
end
