local ADDON_NAME, ns = ...
local Addon = TbcRaidCoach
local Utils = Addon.Utils

local HP_SOURCE = "Questie TBC tbcNpcDB.lua local install"
local DAMAGE_SOURCE = "Encounter scripts plus local HP database; raw spell damage needs combat-log validation"
local DAMAGE_CONFIDENCE = "hp-verified, raw-damage-open"
local RAW_DAMAGE_NOTE = "Exact unmitigated numeric hit table is not present in the local DBM/Questie data."

local function addUnique(list, value)
    if not list or value == nil then
        return
    end
    for _, existing in ipairs(list) do
        if existing == value then
            return
        end
    end
    table.insert(list, value)
end

local function isArray(value)
    return type(value) == "table" and value[1] ~= nil
end

local function merge(target, source)
    if type(target) ~= "table" or type(source) ~= "table" then
        return target
    end

    for key, value in pairs(source) do
        if type(value) == "table" and type(target[key]) == "table" and not isArray(value) then
            merge(target[key], value)
        else
            target[key] = value
        end
    end
    return target
end

local function hp(value, notes)
    return {
        value = value,
        notes = notes,
        source = HP_SOURCE,
        confidence = "exact local-db",
    }
end

local function hpComponents(value, components, notes)
    return {
        value = value,
        components = components,
        notes = notes,
        source = HP_SOURCE,
        confidence = "exact local-db",
    }
end

local function damageProfile(fields)
    fields = fields or {}
    fields.source = fields.source or DAMAGE_SOURCE
    fields.confidence = fields.confidence or DAMAGE_CONFIDENCE
    fields.unmitigated = fields.unmitigated or RAW_DAMAGE_NOTE
    fields.mitigation = fields.mitigation or "Armor, resistance, blocks, absorbs, and cooldowns change received damage."
    return fields
end

local function encounter(encounterId)
    return Addon:GetEncounter(encounterId)
end

local function actor(encounterId, actorId, data)
    local current = encounter(encounterId)
    local currentActor = Addon:GetActorById(current, actorId)
    if currentActor then
        merge(currentActor, data)
    end
end

local function stage(encounterId, stageId, data)
    local current = encounter(encounterId)
    if not current then
        return
    end
    for _, currentStage in ipairs(Addon:GetEncounterStages(current)) do
        if currentStage.id == stageId then
            merge(currentStage, data)
            return
        end
    end
end

local function refreshAbilityLookup(current, ability)
    ability.encounterId = current.id
    ability.key = ability.key or Utils.NormalizeKey(ability.name or ability.id)
    ability.aliases = ability.aliases or {}
    addUnique(ability.aliases, ability.id)
    addUnique(ability.aliases, ability.key)
    if ability.name then
        addUnique(ability.aliases, Utils.NormalizeKey(ability.name))
    end
    for _, alias in ipairs(ability.testAliases or {}) do
        addUnique(ability.aliases, alias)
    end
    for _, spellId in ipairs(ability.spellIds or {}) do
        Addon.encounterByAbilityId[tonumber(spellId)] = {
            encounter = current,
            ability = ability,
        }
    end
end

local function ability(encounterId, abilityId, data)
    local current = encounter(encounterId)
    if not current then
        return
    end
    for _, currentAbility in ipairs(current.abilities or {}) do
        if currentAbility.id == abilityId then
            merge(currentAbility, data)
            return
        end
    end
end

local function addAbility(encounterId, data)
    local current = encounter(encounterId)
    if not current then
        return
    end
    current.abilities = current.abilities or {}
    table.insert(current.abilities, data)
    refreshAbilityLookup(current, data)
end

-- Kael'thas Sunstrider
actor("kaelthas", "kael", {
    health = hp(3642000, "Primary Kael'thas unit HP."),
    damageProfile = damageProfile({
        melee = "Main-tank physical pressure while Fireball, Shock Barrier, Phoenix, and Flamestrike decisions compete for globals.",
        raid = "Fire and Arcane raid pressure from Flamestrike, Arcane Disruption, Phoenixes, and Gravity Lapse.",
        schools = { "Physical", "Fire", "Arcane" },
    }),
})
actor("kaelthas", "thaladred", {
    health = hp(273168, "Advisor HP on the local TBC NPC record."),
    damageProfile = damageProfile({
        melee = "Contact damage is a lethal kiting failure for the Gaze target.",
        school = "Physical",
    }),
})
actor("kaelthas", "sanguinar", {
    health = hp(273168, "Advisor HP on the local TBC NPC record."),
    damageProfile = damageProfile({
        melee = "Tank physical pressure plus raid-position disruption from fear.",
        school = "Physical",
    }),
})
actor("kaelthas", "capernian", {
    health = hp(191196, "Advisor HP on the local TBC NPC record."),
    damageProfile = damageProfile({
        raid = "Fire caster pressure and Conflagration splash if players are close.",
        schools = { "Fire", "Arcane" },
    }),
})
actor("kaelthas", "telonicus", {
    health = hp(273168, "Advisor HP on the local TBC NPC record."),
    damageProfile = damageProfile({
        melee = "Physical tank pressure while Remote Toy creates control loss.",
        schools = { "Physical", "Arcane" },
    }),
})
actor("kaelthas", "weapons", {
    portraitNpcId = 21273,
    health = hpComponents(1625043, {
        { name = "Netherstrand Longbow", value = 191496 },
        { name = "Devastation", value = 220059 },
        { name = "Cosmic Infuser", value = 251496 },
        { name = "Infinity Blades", value = 210000 },
        { name = "Warp Slicer", value = 251496 },
        { name = "Phaseshift Bulwark", value = 340000 },
        { name = "Staff of Disintegration", value = 160496 },
    }, "Total enemy HP for the seven legendary weapons before loot/equip assignments."),
    damageProfile = damageProfile({
        melee = "Multiple uncontrolled weapons can melee or cast at once; tanks should treat loose weapons as lethal assignment failures.",
        raid = "Danger comes from loose weapon casts, Devastation Whirlwind, missed interrupts, and late loot/equip checks.",
        schools = { "Physical", "Fire", "Holy", "Arcane" },
    }),
})
actor("kaelthas", "phoenix", {
    health = hpComponents(243650, {
        { name = "Phoenix", value = 174650 },
        { name = "Phoenix Egg", value = 69000 },
    }, "Phoenix and egg HP are separate local NPC records."),
    damageProfile = damageProfile({
        tank = "Phoenix tank damage plus fire aura positioning pressure.",
        raid = "Egg rebirth extends the fight and stacks with Shock Barrier or Gravity Lapse pressure.",
        school = "Fire",
    }),
})
stage("kaelthas", "advisors", {
    health = hpComponents(1010700, {
        { name = "Thaladred", value = 273168 },
        { name = "Sanguinar", value = 273168 },
        { name = "Capernian", value = 191196 },
        { name = "Telonicus", value = 273168 },
    }, "Phase-one advisor total from local NPC HP records."),
})
stage("kaelthas", "weapons", {
    health = hpComponents(1625043, {
        { name = "Netherstrand Longbow", value = 191496 },
        { name = "Devastation", value = 220059 },
        { name = "Cosmic Infuser", value = 251496 },
        { name = "Infinity Blades", value = 210000 },
        { name = "Warp Slicer", value = 251496 },
        { name = "Phaseshift Bulwark", value = 340000 },
        { name = "Staff of Disintegration", value = 160496 },
    }, "Phase-two weapon total from local NPC HP records."),
})
stage("kaelthas", "resurrection", {
    health = hpComponents(1010700, {
        { name = "Thaladred", value = 273168 },
        { name = "Sanguinar", value = 273168 },
        { name = "Capernian", value = 191196 },
        { name = "Telonicus", value = 273168 },
    }, "Advisor return uses the same local advisor HP records."),
})
stage("kaelthas", "kael", { health = hp(3642000, "Kael'thas primary HP before the 50% Gravity Lapse transition.") })
stage("kaelthas", "gravity", { health = hp(1821000, "Approximate remaining HP after the 50% Gravity Lapse transition.") })
ability("kaelthas", "legendary_weapons", {
    impact = "Seven active weapon enemies with 1,625,043 total HP. The phase is won only after kill, loot, equip, and assignment checks.",
    damage = {
        summary = "No single hit: phase total is 1,625,043 weapon HP plus loose-weapon incoming damage.",
        unmitigated = RAW_DAMAGE_NOTE,
        confidence = "hp-verified",
    },
})
ability("kaelthas", "shock_barrier", {
    damage = {
        summary = "Pyroblast is treated as lethal if Shock Barrier is not broken and the cast is not interrupted.",
        unmitigated = RAW_DAMAGE_NOTE,
        school = "Fire",
        confidence = "mechanic-verified",
    },
})
ability("kaelthas", "flamestrike", {
    damage = {
        summary = "Lethal Fire ground damage for players who stay in the strike.",
        unmitigated = RAW_DAMAGE_NOTE,
        school = "Fire",
        confidence = "mechanic-verified",
    },
})
addAbility("kaelthas", {
    id = "weapon_devastation",
    name = "Devastation",
    actorId = "weapons",
    stageIds = { "weapons" },
    spellIds = {},
    priority = "personal_lethal",
    duration = 12,
    normalText = "Axe - avoid Whirlwind",
    expertText = "Axe",
    newPlayerText = "Devastation is active. Tanks keep it away from the raid and melee leave Whirlwind space immediately.",
    roleText = {
        tank = "Keep Devastation pointed and moved away from the stack.",
        melee = "Do not stand in Whirlwind range for uptime.",
        special = "Call Devastation control early; it is the weapon most likely to kill clustered players.",
    },
    impact = "Two-handed axe weapon with 220,059 HP and lethal melee-range spin risk.",
    damage = { summary = "220,059 HP weapon; Whirlwind/contact damage is lethal to non-tanks.", unmitigated = RAW_DAMAGE_NOTE, school = "Physical", confidence = "hp-verified" },
    deathExplanation = "Devastation was loose or players stayed in Whirlwind range.",
    testAliases = { "devastation", "axe", "weapon" },
})
addAbility("kaelthas", {
    id = "weapon_cosmic_infuser",
    name = "Cosmic Infuser",
    actorId = "weapons",
    stageIds = { "weapons" },
    spellIds = {},
    priority = "assigned_due",
    duration = 10,
    normalText = "Mace - stop heals",
    expertText = "Mace",
    newPlayerText = "Cosmic Infuser is active. Interrupt or kill it quickly so weapon healing does not extend the phase.",
    roleText = {
        melee = "Interrupt or burn Cosmic Infuser if assigned.",
        healer = "Loot/use the mace only if it is your assignment.",
        special = "Confirm mace pickup and heal-interrupt responsibility.",
    },
    impact = "Healing mace weapon with 251,496 HP. Missed control extends the phase and delays equipment assignments.",
    damage = { summary = "251,496 HP healer weapon; danger is phase extension rather than one lethal hit.", confidence = "hp-verified" },
    deathExplanation = "Cosmic Infuser healing or late kill delayed weapon-equipment readiness.",
    testAliases = { "cosmic", "infuser", "mace", "weapon" },
})
addAbility("kaelthas", {
    id = "weapon_phaseshift_bulwark",
    name = "Phaseshift Bulwark",
    actorId = "weapons",
    stageIds = { "weapons" },
    spellIds = {},
    priority = "assigned_due",
    duration = 10,
    normalText = "Shield - tank pickup",
    expertText = "Shield",
    newPlayerText = "Phaseshift Bulwark is active. Kill and loot it for the Pyroblast shield assignment.",
    roleText = {
        tank = "Loot/equip the shield if assigned before Kael phase.",
        special = "Confirm shield owner before advisors return.",
    },
    impact = "Shield weapon with 340,000 HP. Missing the pickup makes Shock Barrier/Pyroblast handling fail later.",
    damage = { summary = "340,000 HP objective; required defensive tool for Pyroblast handling.", confidence = "hp-verified" },
    deathExplanation = "The shield was not ready for Kael's Pyroblast cycle.",
    testAliases = { "bulwark", "shield", "weapon" },
})
addAbility("kaelthas", {
    id = "weapon_staff",
    name = "Staff of Disintegration",
    actorId = "weapons",
    stageIds = { "weapons" },
    spellIds = {},
    priority = "assigned_due",
    duration = 10,
    normalText = "Staff - loot utility",
    expertText = "Staff",
    newPlayerText = "Staff of Disintegration is active. Assigned players kill, loot, and equip it before advisors return.",
    roleText = {
        ranged = "Loot/equip staff only if assigned.",
        healer = "Loot/equip staff only if assigned.",
        special = "Confirm staff owner and utility coverage before phase three.",
    },
    impact = "Staff weapon with 160,496 HP. The value is the required raid utility, not a boss nuke.",
    damage = { summary = "160,496 HP objective; required utility item for later control.", confidence = "hp-verified" },
    deathExplanation = "Staff utility was missing when later control mechanics arrived.",
    testAliases = { "staff", "disintegration", "weapon" },
})
addAbility("kaelthas", {
    id = "weapon_blades",
    name = "Infinity Blades and Warp Slicer",
    actorId = "weapons",
    stageIds = { "weapons" },
    spellIds = {},
    priority = "assigned_due",
    duration = 10,
    normalText = "Blades - kill and loot",
    expertText = "Blades",
    newPlayerText = "Infinity Blades and Warp Slicer are active. Kill assigned targets and prepare later Mind Control handling.",
    roleText = {
        melee = "Loot Infinity Blade only if assigned for Mind Control breaks.",
        tank = "Keep blade threat stable while DPS follows the kill order.",
        special = "Name MC-break weapon owners before the phase ends.",
    },
    impact = "Infinity Blades have 210,000 HP; Warp Slicer has 251,496 HP. They feed later MC/control assignments.",
    damage = { summary = "461,496 combined HP across the two blade weapons.", unmitigated = RAW_DAMAGE_NOTE, school = "Physical", confidence = "hp-verified" },
    deathExplanation = "Blade assignments were late or MC-break tools were missing.",
    testAliases = { "blade", "blades", "warp", "infinity", "weapon" },
})
addAbility("kaelthas", {
    id = "weapon_longbow",
    name = "Netherstrand Longbow",
    actorId = "weapons",
    stageIds = { "weapons" },
    spellIds = {},
    priority = "role_warning",
    duration = 10,
    normalText = "Bow - kill by order",
    expertText = "Bow",
    newPlayerText = "Netherstrand Longbow is active. Follow the weapon kill order and avoid loose threat.",
    roleText = {
        ranged = "Swap to the bow if your weapon priority calls for it.",
        special = "Keep bow target calls aligned with your raid's loot plan.",
    },
    impact = "Ranged weapon with 191,496 HP. Dangerous mostly when loose or killed too late for assignments.",
    damage = { summary = "191,496 HP ranged weapon; exact ranged hit table needs combat-log validation.", confidence = "hp-verified" },
    deathExplanation = "Longbow was uncontrolled or delayed the weapon phase.",
    testAliases = { "bow", "netherstrand", "weapon" },
})

-- Gruul's Lair - High King Maulgar
actor("high_king_maulgar", "maulgar", { health = hp(758800), damageProfile = damageProfile({ melee = "Primary boss melee plus Whirlwind cleave danger.", school = "Physical" }) })
actor("high_king_maulgar", "krosh", { health = hp(303500), damageProfile = damageProfile({ raid = "Fire caster pressure on the mage tank assignment.", school = "Fire" }) })
actor("high_king_maulgar", "olm", { health = hp(303500), damageProfile = damageProfile({ tank = "Warlock/add pressure from Olm and Felhunter control.", schools = { "Shadow", "Physical" } }) })
actor("high_king_maulgar", "wild_fel_stalker", { damageProfile = damageProfile({ tank = "Summoned Fel Stalker pressure; control failure adds physical/shadow chaos to split healing.", schools = { "Physical", "Shadow" }, confidence = "saved-recorder-verified" }) })
actor("high_king_maulgar", "kiggler", { health = hp(303500), damageProfile = damageProfile({ tank = "Kite or tank instability; danger comes from movement through other add groups.", schools = { "Nature", "Physical" } }) })
actor("high_king_maulgar", "blindeye", { health = hp(212450), damageProfile = damageProfile({ raid = "Heal/shield extension pressure; missed interrupts extend all incoming damage.", schools = { "Holy", "Physical" } }) })
stage("high_king_maulgar", "council_pull", {
    health = hpComponents(1881750, {
        { name = "High King Maulgar", value = 758800 },
        { name = "Krosh Firehand", value = 303500 },
        { name = "Olm the Summoner", value = 303500 },
        { name = "Kiggler the Crazed", value = 303500 },
        { name = "Blindeye the Seer", value = 212450 },
    }, "Five-target pull total from local NPC HP records."),
})
ability("high_king_maulgar", "whirlwind", { damage = { summary = "Lethal physical melee-range damage if players remain near Maulgar.", unmitigated = RAW_DAMAGE_NOTE, school = "Physical", confidence = "mechanic-verified" } })
ability("high_king_maulgar", "blindeye_heals", { damage = { summary = "No direct damage; missed shield/heal handling extends 1,881,750 total pull HP pressure.", confidence = "hp-verified" } })

-- Serpentshrine Cavern - Leotheras and Karathress
actor("hydross", "hydross", { damageProfile = damageProfile({ tank = "Resist tank pressure changes with frost/nature form.", raid = "Mark stacks plus Tomb/Sludge pressure scale with transition timing.", schools = { "Frost", "Nature" } }) })
actor("hydross", "pure_spawn", { damageProfile = damageProfile({ tank = "Transition add pickup after form change.", raid = "Uncontrolled adds turn the resist swap into raid damage.", schools = { "Frost", "Physical" }, confidence = "saved-recorder-verified" }) })
actor("hydross", "tainted_spawn", { damageProfile = damageProfile({ tank = "Transition add pickup after form change.", raid = "Uncontrolled adds stack with Vile Sludge and mark pressure.", schools = { "Nature", "Physical" }, confidence = "saved-recorder-verified" }) })

actor("lurker_below", "lurker", { damageProfile = damageProfile({ melee = "Whirl contact and tank pressure.", raid = "Spout and submerge transitions punish late movement.", schools = { "Physical", "Frost" } }) })
actor("lurker_below", "ambusher", { damageProfile = damageProfile({ raid = "Submerge add pressure on platform groups.", school = "Physical", confidence = "saved-recorder-verified" }) })
actor("lurker_below", "guardian", { damageProfile = damageProfile({ tank = "Submerge guardian tank pickup check.", school = "Physical", confidence = "saved-recorder-verified" }) })

actor("leotheras", "human", { health = hp(3794000), damageProfile = damageProfile({ melee = "Human-form tank and Whirlwind contact pressure.", school = "Physical" }) })
actor("leotheras", "spellbinder", { damageProfile = damageProfile({ raid = "Release add pressure before Leotheras activates; clean control keeps the opener stable.", schools = { "Shadow", "Physical" }, confidence = "saved-recorder-verified" }) })
actor("leotheras", "demon", { health = hp(3794000), damageProfile = damageProfile({ raid = "Demon-form fire/shadow caster pressure while Inner Demon checks happen.", schools = { "Fire", "Shadow" } }) })
actor("leotheras", "inner_demon", { health = hp(10395), damageProfile = damageProfile({ raid = "Personal DPS check; failure kills or controls the player.", school = "Shadow" }) })
actor("leotheras", "shadow", { health = hp(3794000), damageProfile = damageProfile({ raid = "Final split overlaps human Whirlwind and shadow pressure.", schools = { "Physical", "Shadow" } }) })
ability("leotheras", "whirlwind", { damage = { summary = "Lethal physical contact damage while Whirlwind is active.", unmitigated = RAW_DAMAGE_NOTE, school = "Physical", confidence = "mechanic-verified" } })
ability("leotheras", "inner_demon", { damage = { summary = "10,395 HP personal add; failure is lethal even though the add has low HP.", confidence = "hp-verified" } })

actor("fathomlord_karathress", "karathress", { health = hp(1821000), damageProfile = damageProfile({ tank = "Main boss tank pressure plus inherited guard powers.", raid = "Cataclysmic Bolt, Sear Nova, and transferred powers punish low players.", schools = { "Physical", "Shadow", "Fire", "Frost" } }) })
actor("fathomlord_karathress", "tidalvess", { health = hp(861600), damageProfile = damageProfile({ tank = "Highest early tank spike risk from shaman-style burst.", raid = "Spitfire Totem creates repeated raid Fire damage until killed.", schools = { "Physical", "Frost", "Fire" } }) })
actor("fathomlord_karathress", "spitfire_totem", { damageProfile = damageProfile({ raid = "Repeated Fire pulses while alive; target-swap latency is the real danger.", school = "Fire", confidence = "saved-recorder-verified" }) })
actor("fathomlord_karathress", "sharkkis", { health = hp(861600), damageProfile = damageProfile({ tank = "Hunter plus pet pressure; Beast Within increases danger.", raid = "Multi-Toss and Leeching Throw add spread damage.", schools = { "Physical", "Nature" } }) })
actor("fathomlord_karathress", "fathom_lurker", { damageProfile = damageProfile({ tank = "Sharkkis summon pressure; becomes more dangerous during Beast Within.", schools = { "Physical", "Nature" }, confidence = "saved-recorder-verified" }) })
actor("fathomlord_karathress", "fathom_sporebat", { damageProfile = damageProfile({ tank = "Sharkkis summon pressure; control failure adds damage while the council is split.", schools = { "Physical", "Nature" }, confidence = "saved-recorder-verified" }) })
actor("fathomlord_karathress", "caribdis", { health = hp(861600), damageProfile = damageProfile({ raid = "Water Bolt Volley and Tidal Surge punish stacked interrupters.", schools = { "Frost", "Nature" } }) })
stage("fathomlord_karathress", "guards", {
    health = hpComponents(4405800, {
        { name = "Fathom-Lord Karathress", value = 1821000 },
        { name = "Fathom-Guard Tidalvess", value = 861600 },
        { name = "Fathom-Guard Sharkkis", value = 861600 },
        { name = "Fathom-Guard Caribdis", value = 861600 },
    }, "Council-start total from local NPC HP records."),
})
ability("fathomlord_karathress", "cataclysmic_bolt", { damage = { summary = "50% of target maximum health.", amount = "50% max HP", unmitigated = "Percent-health hit; mitigation is not represented as a flat local NPC DB number.", school = "Shadow", confidence = "encounter-data" } })
ability("fathomlord_karathress", "sear_nova", { damage = { summary = "Short-range Fire AoE around Karathress.", unmitigated = RAW_DAMAGE_NOTE, school = "Fire", confidence = "mechanic-verified" } })
ability("fathomlord_karathress", "spitfire_totem", { damage = { summary = "Repeated Fire raid hits while the totem lives.", unmitigated = RAW_DAMAGE_NOTE, school = "Fire", confidence = "mechanic-verified" } })
ability("fathomlord_karathress", "water_bolt_volley", { damage = { summary = "Heavy Frost volley around Caribdis.", unmitigated = RAW_DAMAGE_NOTE, school = "Frost", confidence = "mechanic-verified" } })

actor("morogrim_tidewalker", "morogrim", { damageProfile = damageProfile({ tank = "Tidal Wave and melee pressure.", raid = "Watery Grave, Earthquake, murlocs, and late globules create healer overload.", schools = { "Physical", "Frost", "Nature" } }) })
actor("morogrim_tidewalker", "murloc_wave", { damageProfile = damageProfile({ raid = "Murloc wave pressure; pickup and slows decide whether healers get overwhelmed.", school = "Physical", confidence = "saved-recorder-verified" }) })
actor("morogrim_tidewalker", "water_globule", { damageProfile = damageProfile({ raid = "Late-fight water add pressure; unsafe movement can turn globules into deaths.", school = "Frost", confidence = "saved-recorder-verified" }) })

actor("vashj", "vashj", { damageProfile = damageProfile({ tank = "Boss pressure plus Static Charge handling.", raid = "Static Charge, Entangle, and final poison movement create lethal overlaps.", schools = { "Nature", "Physical" } }) })
actor("vashj", "enchanted_elemental", { damageProfile = damageProfile({ raid = "Shield phase add pressure; missed kills feed Vashj and delay core progress.", schools = { "Nature", "Physical" }, confidence = "saved-recorder-verified" }) })
actor("vashj", "tainted_elemental", { damageProfile = damageProfile({ raid = "Core objective add; missed kill or pickup delays shield generators.", schools = { "Nature", "Physical" }, confidence = "saved-recorder-verified" }) })
actor("vashj", "coilfang_elite", { damageProfile = damageProfile({ tank = "Naga pickup and positioning check during shield phase.", school = "Physical", confidence = "saved-recorder-verified" }) })
actor("vashj", "coilfang_strider", { damageProfile = damageProfile({ raid = "Kiting/control add that can crush pathing and fear the raid if slows fail.", schools = { "Physical", "Nature" }, confidence = "saved-recorder-verified" }) })
actor("vashj", "toxic_sporebat", { damageProfile = damageProfile({ raid = "Final-phase poison patch source; movement failure is lethal when Static Charge overlaps.", school = "Nature", confidence = "saved-recorder-verified" }) })

-- Black Temple - Reliquary and Illidari Council
actor("reliquary_of_souls", "suffering", { health = hp(4100000), damageProfile = damageProfile({ tank = "Fixate and Frenzy change normal tank/healer assumptions.", school = "Physical" }) })
actor("reliquary_of_souls", "desire", { health = hp(4100000), damageProfile = damageProfile({ raid = "Spirit Shock, Deaden, Rune Shield, and reflected damage define the phase.", schools = { "Shadow", "Arcane" } }) })
actor("reliquary_of_souls", "anger", { health = hp(4100000), damageProfile = damageProfile({ tank = "Soul Scream and late-phase scaling pressure.", raid = "Spite and rising raid damage compress healing windows.", schools = { "Shadow", "Physical" } }) })
ability("reliquary_of_souls", "spirit_shock", { damage = { summary = "Interrupt failure causes dangerous shadow/control pressure.", unmitigated = RAW_DAMAGE_NOTE, school = "Shadow", confidence = "mechanic-verified" } })
ability("reliquary_of_souls", "soul_scream", { damage = { summary = "Tank danger tied to resources and phase-three scaling.", unmitigated = RAW_DAMAGE_NOTE, school = "Shadow", confidence = "mechanic-verified" } })
ability("reliquary_of_souls", "spite", { damage = { summary = "Targeted burst during rising raid damage.", unmitigated = RAW_DAMAGE_NOTE, school = "Shadow", confidence = "mechanic-verified" } })

actor("illidari_council", "gathios", { health = hp(1517500, "Displayed unit HP; fight strategy treats council damage as shared-pressure control."), damageProfile = damageProfile({ melee = "Paladin tank pressure plus Consecration movement.", raid = "Auras and blessings convert poor target choice into longer total damage taken.", schools = { "Physical", "Holy" } }) })
actor("illidari_council", "zerevor", { health = hp(1517500, "Displayed unit HP; fight strategy treats council damage as shared-pressure control."), damageProfile = damageProfile({ raid = "Flamestrike and Blizzard are lethal if players keep casting in them.", schools = { "Fire", "Frost", "Arcane" } }) })
actor("illidari_council", "malande", { health = hp(1517500, "Displayed unit HP; fight strategy treats council damage as shared-pressure control."), damageProfile = damageProfile({ raid = "Circle of Healing and Reflective Shield extend and reflect damage if assignments fail.", schools = { "Holy", "Shadow" } }) })
actor("illidari_council", "veras", { health = hp(1897000, "Displayed unit HP; fight strategy treats council damage as shared-pressure control."), damageProfile = damageProfile({ melee = "Vanish/reappearance creates threat instability.", raid = "Deadly Poison adds stacking Nature damage.", schools = { "Physical", "Nature" } }) })
stage("illidari_council", "council", {
    health = hpComponents(6449500, {
        { name = "Gathios", value = 1517500 },
        { name = "Zerevor", value = 1517500 },
        { name = "Malande", value = 1517500 },
        { name = "Veras", value = 1897000 },
    }, "Sum of displayed local NPC HP records; gameplay decisions should still follow shared-health council target calls."),
})
ability("illidari_council", "consecration", { damage = { summary = "Lethal Holy ground damage if melee/tanks stand in it.", unmitigated = RAW_DAMAGE_NOTE, school = "Holy", confidence = "mechanic-verified" } })
ability("illidari_council", "zerevor_ground", { damage = { summary = "Lethal Fire/Frost ground damage for stationary players.", unmitigated = RAW_DAMAGE_NOTE, schools = { "Fire", "Frost" }, confidence = "mechanic-verified" } })
ability("illidari_council", "deadly_poison", { damage = { summary = "Stacking Nature DoT from Veras.", unmitigated = RAW_DAMAGE_NOTE, school = "Nature", confidence = "mechanic-verified" } })
ability("illidari_council", "reflective_shield", { damage = { summary = "Reflects player damage back into the attacker.", unmitigated = "Depends on the player's own unmitigated outgoing damage into the shield.", school = "Holy", confidence = "mechanic-verified" } })

-- Sunwell Plateau
actor("kalecgos", "kalecgos", { health = hp(2883250), damageProfile = damageProfile({ tank = "Frost Breath and melee pressure outside.", raid = "Arcane Buffet stacks turn every follow-up hit into a larger danger.", schools = { "Physical", "Frost", "Arcane" } }) })
actor("kalecgos", "sathrovarr", { health = hp(2883250), damageProfile = damageProfile({ tank = "Corrupting Strike pressure inside the spectral realm.", raid = "Realm-side separation makes every strike harder to stabilize.", schools = { "Physical", "Shadow" } }) })
stage("kalecgos", "balance", {
    health = hpComponents(5766500, {
        { name = "Kalecgos", value = 2883250 },
        { name = "Sathrovarr", value = 2883250 },
    }, "Combined displayed HP across the linked finish targets."),
})
ability("kalecgos", "frost_breath", { damage = { summary = "Frontal Frost tank hit, worse with Arcane Buffet stacks.", unmitigated = RAW_DAMAGE_NOTE, school = "Frost", confidence = "mechanic-verified" } })
ability("kalecgos", "arcane_buffet", { damage = { summary = "Stacking Arcane damage taken increase; each stack amplifies later damage.", unmitigated = "Modifier rather than a flat hit total.", school = "Arcane", confidence = "mechanic-verified" } })
ability("kalecgos", "corrupting_strike", { damage = { summary = "Realm-side tank/target hit that must be stabilized without outside help.", unmitigated = RAW_DAMAGE_NOTE, school = "Shadow", confidence = "mechanic-verified" } })

actor("eredar_twins", "sacrolash", { health = hp(2883250), damageProfile = damageProfile({ tank = "Shadow Blades and Confounding Blow pressure.", raid = "Shadow Nova and Dark Touch punish bad lanes.", schools = { "Physical", "Shadow" } }) })
actor("eredar_twins", "alythess", { health = hp(2883250), damageProfile = damageProfile({ raid = "Conflagration, Flame Touch, and Pyrogenics amplify fire-side damage.", school = "Fire" }) })
stage("eredar_twins", "twins", {
    health = hpComponents(5766500, {
        { name = "Grand Warlock Sacrolash", value = 2883250 },
        { name = "Lady Alythess", value = 2883250 },
    }, "Combined displayed HP for both twins from local NPC records."),
})
ability("eredar_twins", "conflagration", { damage = { summary = "Targeted Fire explosion that is lethal if it clips the stack.", unmitigated = RAW_DAMAGE_NOTE, school = "Fire", confidence = "mechanic-verified" } })
ability("eredar_twins", "shadow_nova", { damage = { summary = "Targeted Shadow explosion that is lethal if it clips the stack.", unmitigated = RAW_DAMAGE_NOTE, school = "Shadow", confidence = "mechanic-verified" } })
ability("eredar_twins", "shadow_blades", { damage = { summary = "Physical/shadow weapon pressure on tank or melee range.", unmitigated = RAW_DAMAGE_NOTE, schools = { "Physical", "Shadow" }, confidence = "mechanic-verified" } })

actor("muru", "muru", { health = hp(2731680), damageProfile = damageProfile({ raid = "Darkness plus add waves is the phase-one damage budget.", schools = { "Shadow", "Physical" } }) })
actor("muru", "humanoids", { damageProfile = damageProfile({ tank = "Wave pickup failure creates unbounded healer pressure.", raid = "Uncontrolled casters and melee adds are the common phase-one wipe.", schools = { "Physical", "Shadow" } }) })
actor("muru", "void_sentinel", { damageProfile = damageProfile({ tank = "Large-add tank pressure plus spawned void cleanup.", raid = "Void spawns punish late target swaps.", schools = { "Physical", "Shadow" } }) })
actor("muru", "dark_fiend", { damageProfile = damageProfile({ raid = "Contact/control failure is lethal; exact add HP is not in the local NPC query set.", school = "Shadow" }) })
actor("muru", "entropius", { health = hp(2048760), damageProfile = damageProfile({ raid = "Black Hole movement and escalating shadow damage define the burn.", school = "Shadow" }) })
stage("muru", "phase_one", { health = hp(2731680, "M'uru boss HP; add HP varies by wave and should be validated from combat logs.") })
stage("muru", "entropius", { health = hp(2048760, "Entropius HP after transition.") })
ability("muru", "darkness", { damage = { summary = "Shadow phase window that overlaps waves and raid pressure.", unmitigated = RAW_DAMAGE_NOTE, school = "Shadow", confidence = "mechanic-verified" } })
ability("muru", "black_hole", { damage = { summary = "Lethal Shadow ground danger during Entropius burn.", unmitigated = RAW_DAMAGE_NOTE, school = "Shadow", confidence = "mechanic-verified" } })

-- Karazhan multi-variant encounters
actor("opera_event", "wolf", { health = hp(379400), damageProfile = damageProfile({ melee = "Kite-target contact is lethal; fear can break the route.", school = "Physical" }) })
actor("opera_event", "romulo", { health = hp(189700), damageProfile = damageProfile({ melee = "Melee pressure plus final synchronized-kill risk.", schools = { "Physical", "Nature" } }) })
actor("opera_event", "julianne", { health = hp(151750), damageProfile = damageProfile({ raid = "Heal casts extend the play; caster pressure lands while interrupts are late.", schools = { "Holy", "Shadow" } }) })
actor("opera_event", "dorothee", { health = hp(151750), damageProfile = damageProfile({ raid = "Oz opener pressure; kill order controls total incoming damage.", school = "Frost" }) })
actor("opera_event", "strawman", { health = hp(110700), damageProfile = damageProfile({ raid = "Control target; loose damage comes from broken add order.", school = "Physical" }) })
actor("opera_event", "roar", { health = hp(110700), damageProfile = damageProfile({ raid = "Fear recovery target; loose fear creates extra damage from other Oz actors.", school = "Physical" }) })
actor("opera_event", "tinhead", { health = hp(110700), damageProfile = damageProfile({ tank = "Tank-pressure Oz add; damage becomes dangerous if slowed/control plan fails.", school = "Physical" }) })
actor("opera_event", "tito", { health = hp(34930), damageProfile = damageProfile({ raid = "Small add that distracts from the kill order if ignored.", school = "Physical" }) })
actor("opera_event", "crone", { health = hp(151750), damageProfile = damageProfile({ raid = "Final Oz caster pressure after add cleanup.", school = "Nature" }) })
stage("opera_event", "romulo_julianne", {
    health = hpComponents(341450, {
        { name = "Romulo", value = 189700 },
        { name = "Julianne", value = 151750 },
    }, "Combined displayed HP for the romance variant."),
})
stage("opera_event", "oz", {
    health = hpComponents(670530, {
        { name = "Dorothee", value = 151750 },
        { name = "Strawman", value = 110700 },
        { name = "Roar", value = 110700 },
        { name = "Tinhead", value = 110700 },
        { name = "Tito", value = 34930 },
        { name = "The Crone", value = 151750 },
    }, "Combined displayed HP for the Oz actors."),
})
ability("opera_event", "little_red_riding_hood", { damage = { summary = "Wolf contact is lethal for the kited target.", unmitigated = RAW_DAMAGE_NOTE, school = "Physical", confidence = "mechanic-verified" } })
ability("opera_event", "julianne_heal", { damage = { summary = "No direct damage; missed heal increases total HP to remove in the variant.", confidence = "mechanic-verified" } })

actor("servant_quarters", "hyakiss", { health = hp(265580), damageProfile = damageProfile({ raid = "Web pressure and extra room pulls create the danger.", schools = { "Nature", "Physical" } }) })
actor("servant_quarters", "shadikith", { health = hp(265580), damageProfile = damageProfile({ raid = "Small-room movement and bat pressure punish poor spacing.", schools = { "Physical", "Sonic" } }) })
actor("servant_quarters", "rokad", { health = hp(227640), damageProfile = damageProfile({ tank = "Straight tank damage that becomes dangerous with uncleared beasts.", school = "Physical" }) })
