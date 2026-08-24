local ADDON_NAME, ns = ...
local Addon = TbcRaidCoach

local function eventMap(...)
    local map = {}
    for index = 1, select("#", ...) do
        map[select(index, ...)] = true
    end
    return map
end

local CAST_EVENTS = eventMap("SPELL_CAST_START", "SPELL_CAST_SUCCESS")
local CAST_SUCCESS_EVENTS = eventMap("SPELL_CAST_SUCCESS")
local CAST_AND_CREATE_EVENTS = eventMap("SPELL_CAST_START", "SPELL_CAST_SUCCESS", "SPELL_CREATE", "SPELL_SUMMON")
local AURA_EVENTS = eventMap("SPELL_AURA_APPLIED", "SPELL_AURA_APPLIED_DOSE")
local CAST_OR_AURA_EVENTS = eventMap("SPELL_CAST_START", "SPELL_CAST_SUCCESS", "SPELL_AURA_APPLIED", "SPELL_AURA_APPLIED_DOSE")

local archimondeAirBurstEvents = eventMap("SPELL_DAMAGE", "SPELL_MISSED", "SPELL_AURA_APPLIED", "SPELL_CAST_SUCCESS")
local archimondeTearsSchedule = {
    { id = "ready", delay = 1.6, duration = 1.4, mainText = "Tears soon" },
    { id = "press", delay = 3.1, duration = 1.2, mainText = "Press Tears now" },
    { id = "last", delay = 4.8, duration = 1.6, mainText = "Tears now - last call" },
}

local specialWarningRules = {
    -- Phase 1
    { id = "attumen_intangible", encounterId = "attumen", abilityId = "intangible_presence", events = AURA_EVENTS, target = "player", precision = "exact_target", priority = "personal_danger", mainText = "Curse on you", detailText = "Call/expect dispel and avoid stacking extra damage.", cooldown = 8 },
    { id = "attumen_mounted", encounterId = "attumen", abilityId = "mounted_phase", events = CAST_OR_AURA_EVENTS, target = "any", precision = "sequence", priority = "assigned_due", mainText = "Mounted phase", detailText = "Reposition and settle threat before damage greed.", cooldown = 14 },
    { id = "moroes_vanish", encounterId = "moroes", abilityId = "vanish", events = CAST_OR_AURA_EVENTS, target = "any", precision = "sequence", priority = "role_warning", mainText = "Moroes vanished", detailText = "Tanks prepare pickup; DPS hold threat.", cooldown = 12 },
    { id = "moroes_garrote", encounterId = "moroes", abilityId = "garrote", events = AURA_EVENTS, target = "any", precision = "exact_target", priority = "personal_danger", mainText = "Garrote on {target}", playerMainText = "Garrote on you", detailText = "Track bleed target and use removal/healing plan.", cooldown = 6, perTarget = true },
    { id = "moroes_guest_heal", encounterId = "moroes", abilityId = "guest_heals", events = CAST_EVENTS, target = "any", precision = "exact_cast", priority = "assigned_due", mainText = "Guest heal cast", detailText = "Interrupt or control the healer add now.", cooldown = 5 },
    { id = "maiden_repentance", encounterId = "maiden_of_virtue", abilityId = "repentance", events = CAST_OR_AURA_EVENTS, target = "any", precision = "sequence", priority = "role_warning", mainText = "Repentance", detailText = "Execute break/healer recovery plan.", cooldown = 18 },
    { id = "maiden_holy_fire", encounterId = "maiden_of_virtue", abilityId = "holy_fire", events = AURA_EVENTS, target = "any", precision = "exact_target", priority = "personal_danger", mainText = "Holy Fire on {target}", playerMainText = "Holy Fire on you", detailText = "Dispel fast and cover the tick damage.", cooldown = 5, perTarget = true },
    { id = "maiden_holy_ground", encounterId = "maiden_of_virtue", abilityId = "holy_ground", events = CAST_AND_CREATE_EVENTS, target = "any", precision = "area_awareness", priority = "personal_danger", mainText = "Holy Ground", detailText = "Melee check your feet and leave the damage ring.", cooldown = 6 },
    { id = "opera_lrrh", encounterId = "opera_event", abilityId = "little_red_riding_hood", events = AURA_EVENTS, target = "any", precision = "exact_target", priority = "personal_lethal", mainText = "Wolf chase on {target}", playerMainText = "Wolf chasing you", detailText = "Run the kite path and do not cut through raid.", cooldown = 6, perTarget = true },
    { id = "opera_howl", encounterId = "opera_event", abilityId = "terrifying_howl", events = CAST_EVENTS, target = "any", precision = "exact_cast", priority = "role_warning", mainText = "Fear cast", detailText = "Use fear break or keep distance by plan.", cooldown = 8 },
    { id = "opera_julianne_heal", encounterId = "opera_event", abilityId = "julianne_heal", events = CAST_EVENTS, target = "any", precision = "exact_cast", priority = "assigned_due", mainText = "Julianne heal", detailText = "Interrupt heal immediately.", cooldown = 4 },
    { id = "opera_romulo_buffs", encounterId = "opera_event", abilityId = "romulo_buffs", events = CAST_OR_AURA_EVENTS, target = "any", precision = "exact_cast", priority = "assigned_due", mainText = "Romulo buff", detailText = "Dispel/purge the buff before melee spikes.", cooldown = 8 },
    { id = "opera_oz_adds", encounterId = "opera_event", abilityId = "oz_add_order", events = CAST_OR_AURA_EVENTS, target = "any", precision = "add_control", priority = "assigned_due", mainText = "Oz add order", detailText = "Follow assigned kill/control priority.", cooldown = 12 },
    { id = "opera_crone_chain", encounterId = "opera_event", abilityId = "crone_chain_lightning", events = CAST_EVENTS, target = "any", precision = "exact_cast", priority = "personal_danger", mainText = "Chain Lightning", detailText = "Spread and stabilize raid damage.", cooldown = 6 },
    { id = "curator_flare", encounterId = "curator", abilityId = "astral_flare", events = CAST_AND_CREATE_EVENTS, target = "any", precision = "add_control", priority = "assigned_due", mainText = "Astral Flare", detailText = "Swap and kill before raid damage stacks.", cooldown = 5 },
    { id = "curator_evocation", encounterId = "curator", abilityId = "evocation", events = CAST_OR_AURA_EVENTS, target = "any", precision = "sequence", priority = "role_warning", mainText = "Evocation - burn", detailText = "Use damage window after flare control is safe.", cooldown = 25 },
    { id = "curator_infusion", encounterId = "curator", abilityId = "arcane_infusion", events = AURA_EVENTS, target = "player", precision = "exact_target", priority = "role_warning", mainText = "Infusion on you", detailText = "Use damage window but do not ignore active flares.", cooldown = 8 },
    { id = "illhoof_sacrifice", encounterId = "terestian_illhoof", abilityId = "sacrifice", events = AURA_EVENTS, target = "any", precision = "exact_target", priority = "personal_lethal", mainText = "Sacrifice on {target}", playerMainText = "Sacrifice on you", detailText = "Swap chains immediately and keep target alive.", cooldown = 4, perTarget = true },
    { id = "illhoof_weakened", encounterId = "terestian_illhoof", abilityId = "weakened", events = AURA_EVENTS, target = "any", precision = "sequence", priority = "role_warning", mainText = "Illhoof weakened", detailText = "Burn boss hard during the vulnerability window.", cooldown = 12 },
    { id = "illhoof_imps", encounterId = "terestian_illhoof", abilityId = "imp_spawn", events = CAST_AND_CREATE_EVENTS, target = "any", precision = "add_control", priority = "assigned_due", mainText = "Imp wave", detailText = "Control imps before they overwhelm healers.", cooldown = 10 },
    { id = "shade_flame_wreath", encounterId = "shade_of_aran", abilityId = "flame_wreath", events = CAST_OR_AURA_EVENTS, target = "any", precision = "exact_cast", priority = "personal_lethal", mainText = "Flame Wreath - stop", detailText = "Do not move until it ends.", duration = 3, cooldown = 8 },
    { id = "shade_arcane_explosion", encounterId = "shade_of_aran", abilityId = "arcane_explosion", events = CAST_EVENTS, target = "any", precision = "exact_cast", priority = "personal_lethal", mainText = "Arcane Explosion - wall", detailText = "Run out immediately.", duration = 4, cooldown = 8 },
    { id = "shade_blizzard", encounterId = "shade_of_aran", abilityId = "blizzard", events = CAST_AND_CREATE_EVENTS, target = "any", precision = "area_awareness", priority = "personal_danger", mainText = "Blizzard active", detailText = "Move if the path is near you; exact path is visual.", cooldown = 8 },
    { id = "shade_chains", encounterId = "shade_of_aran", abilityId = "chains_of_ice", events = AURA_EVENTS, target = "player", precision = "exact_target", priority = "personal_danger", mainText = "Chains on you", detailText = "Use freedom/dispel help and do not get trapped in Blizzard.", cooldown = 6 },
    { id = "shade_elementals", encounterId = "shade_of_aran", abilityId = "water_elementals", events = CAST_AND_CREATE_EVENTS, target = "any", precision = "add_control", priority = "assigned_due", mainText = "Water Elementals", detailText = "Swap/control adds and stabilize the raid.", cooldown = 15 },
    { id = "prince_enfeeble_nova", encounterId = "prince_malchezaar", abilityId = "enfeeble", events = AURA_EVENTS, target = "player", precision = "sequence", priority = "personal_lethal", mainText = "Enfeeble - get out", detailText = "Shadow Nova follows. Stay away from Prince.", cooldown = 10, followups = {
        { id = "nova", delay = 2.6, mainText = "Nova soon - stay out", detailText = "Do not re-enter until Shadow Nova resolves.", duration = 2.4 },
    } },
    { id = "prince_shadow_nova", encounterId = "prince_malchezaar", abilityId = "shadow_nova", events = CAST_EVENTS, target = "any", precision = "exact_cast", priority = "personal_lethal", mainText = "Shadow Nova - out", detailText = "Melee and Enfeeble targets stay away.", cooldown = 8 },
    { id = "prince_infernal", encounterId = "prince_malchezaar", abilityId = "infernal", events = CAST_AND_CREATE_EVENTS, target = "any", precision = "area_awareness", priority = "personal_danger", mainText = "Infernal landing", detailText = "Check fire position and move if boxed in.", cooldown = 10 },
    { id = "prince_axes", encounterId = "prince_malchezaar", abilityId = "summon_axes", events = CAST_OR_AURA_EVENTS, target = "any", precision = "sequence", priority = "role_warning", mainText = "Axes active", detailText = "Avoid overlaps with Infernal and Shadow Nova.", cooldown = 18 },
    { id = "nightbane_roar", encounterId = "nightbane", abilityId = "bellowing_roar", events = CAST_EVENTS, target = "any", precision = "exact_cast", priority = "role_warning", mainText = "Fear - break plan", detailText = "Use tremor/fear break and keep Charred Earth awareness.", cooldown = 15 },
    { id = "nightbane_charred_earth", encounterId = "nightbane", abilityId = "charred_earth", events = CAST_AND_CREATE_EVENTS, target = "any", precision = "area_awareness", priority = "personal_danger", mainText = "Charred Earth", detailText = "Move if the ground effect is under or near you.", cooldown = 8 },
    { id = "nightbane_smoking_blast", encounterId = "nightbane", abilityId = "smoking_blast", events = AURA_EVENTS, target = "any", precision = "exact_target", priority = "personal_danger", mainText = "Smoking Blast on {target}", playerMainText = "Smoking Blast on you", detailText = "Healers cover the air-phase target.", cooldown = 6, perTarget = true },
    { id = "nightbane_bones", encounterId = "nightbane", abilityId = "rain_of_bones", events = CAST_AND_CREATE_EVENTS, target = "any", precision = "add_control", priority = "assigned_due", mainText = "Skeletons soon", detailText = "Stack/control according to the air-phase plan.", cooldown = 12 },
    { id = "netherspite_breath", encounterId = "netherspite", abilityId = "nether_breath", events = CAST_EVENTS, target = "any", precision = "exact_cast", priority = "personal_danger", mainText = "Nether Breath", detailText = "Beam groups stabilize and avoid unnecessary stack damage.", cooldown = 6 },
    { id = "netherspite_void_zone", encounterId = "netherspite", abilityId = "void_zone", events = CAST_AND_CREATE_EVENTS, target = "any", precision = "area_awareness", priority = "personal_lethal", mainText = "Void Zone", detailText = "Move if the ground effect is near you.", cooldown = 7 },
    { id = "netherspite_portals", encounterId = "netherspite", abilityId = "portal_phase", events = CAST_OR_AURA_EVENTS, target = "any", precision = "sequence", priority = "assigned_due", mainText = "Portal phase", detailText = "Beam owners rotate and do not miss the handoff.", cooldown = 20 },
    { id = "gruul_ground_slam", encounterId = "gruul", abilityId = "ground_slam", events = CAST_OR_AURA_EVENTS, target = "any", precision = "sequence", priority = "personal_danger", mainText = "Ground Slam - spread", detailText = "Shatter follows. Get away from players.", cooldown = 12, followups = {
        { id = "shatter_soon", delay = 2.7, mainText = "Shatter soon", detailText = "Keep distance until Shatter resolves.", duration = 2 },
        { id = "shatter_now", delay = 4.8, priority = "personal_lethal", mainText = "Shatter - stay spread", detailText = "Do not run back early.", duration = 2 },
    } },
    { id = "gruul_cave_in", encounterId = "gruul", abilityId = "cave_in", events = CAST_AND_CREATE_EVENTS, target = "any", precision = "area_awareness", priority = "personal_lethal", mainText = "Cave In", detailText = "Move if the falling rocks are near you.", cooldown = 6 },
    { id = "maulgar_whirlwind", encounterId = "high_king_maulgar", abilityId = "whirlwind", events = CAST_OR_AURA_EVENTS, target = "any", precision = "exact_cast", priority = "personal_lethal", mainText = "Maulgar Whirlwind", detailText = "Run out before the spin reaches you.", cooldown = 10 },
    { id = "mag_blast_nova", encounterId = "magtheridon", abilityId = "blast_nova", events = CAST_EVENTS, target = "any", precision = "exact_cast", priority = "personal_lethal", mainText = "Blast Nova - cubes", detailText = "Assigned clickers click now; backups watch failures.", cooldown = 12 },
    { id = "mag_debris", encounterId = "magtheridon", abilityId = "debris", events = CAST_AND_CREATE_EVENTS, target = "any", precision = "area_awareness", priority = "personal_danger", mainText = "Debris falling", detailText = "Move if the impact is near you; keep cube lane open.", cooldown = 8 },
    { id = "mag_dark_mending", encounterId = "magtheridon", abilityId = "dark_mending", events = CAST_EVENTS, target = "any", precision = "exact_cast", priority = "assigned_due", mainText = "Interrupt Dark Mending", detailText = "Stop channeler healing immediately.", cooldown = 4 },
    { id = "mag_infernal", encounterId = "magtheridon", abilityId = "summon_infernal", events = CAST_AND_CREATE_EVENTS, target = "any", precision = "add_control", priority = "assigned_due", mainText = "Infernal add", detailText = "Control infernal and keep cube assignments clean.", cooldown = 8 },

    -- Phase 2
    { id = "hydross_phase_change", encounterId = "hydross", abilityId = "phase_change", events = CAST_OR_AURA_EVENTS, target = "any", precision = "add_control", priority = "assigned_due", mainText = "Hydross phase swap", detailText = "Tanks swap and adds spawn. Pickups now.", cooldown = 8 },
    { id = "hydross_water_tomb", encounterId = "hydross", abilityId = "water_tomb", events = AURA_EVENTS, target = "player", precision = "exact_target", priority = "personal_danger", mainText = "Water Tomb on you", detailText = "Survive the stun and avoid stacking for chains.", cooldown = 8 },
    { id = "hydross_mark", encounterId = "hydross", abilityId = "mark", events = AURA_EVENTS, target = "any", precision = "sequence", priority = "role_warning", mainText = "Hydross mark stack", detailText = "Watch resistance phase timing and tank swap threshold.", cooldown = 10 },
    { id = "lurker_spout", encounterId = "lurker_below", abilityId = "spout", events = CAST_EVENTS, target = "any", precision = "exact_cast", priority = "personal_lethal", mainText = "Spout - move", detailText = "Avoid the beam path immediately.", cooldown = 9 },
    { id = "lurker_whirl", encounterId = "lurker_below", abilityId = "whirl", events = CAST_OR_AURA_EVENTS, target = "any", precision = "exact_cast", priority = "personal_danger", mainText = "Whirl", detailText = "Melee leave edge/knockback danger and reset position.", cooldown = 8 },
    { id = "lurker_geyser", encounterId = "lurker_below", abilityId = "geyser", events = AURA_EVENTS, target = "any", precision = "exact_target", priority = "personal_danger", mainText = "Geyser on {target}", playerMainText = "Geyser on you", detailText = "Spread and avoid knocking others into water.", cooldown = 6, perTarget = true },
    { id = "lurker_submerge", encounterId = "lurker_below", abilityId = "submerge", events = CAST_OR_AURA_EVENTS, target = "any", precision = "sequence", priority = "assigned_due", mainText = "Submerge - adds", detailText = "Swap to add plan and watch platforms.", cooldown = 20 },
    { id = "leotheras_whirlwind", encounterId = "leotheras", abilityId = "whirlwind", events = CAST_OR_AURA_EVENTS, target = "any", precision = "exact_cast", priority = "personal_lethal", mainText = "Whirlwind - run", detailText = "Leave melee and avoid the path.", cooldown = 10 },
    { id = "leotheras_inner_demon", encounterId = "leotheras", abilityId = "inner_demon", events = AURA_EVENTS, target = "player", precision = "exact_target", priority = "personal_lethal", mainText = "Inner Demon - kill yours", detailText = "Swap instantly. Nobody else can save this for you.", cooldown = 8 },
    { id = "leotheras_mind_control", encounterId = "leotheras", abilityId = "mind_control", events = AURA_EVENTS, target = "any", precision = "exact_target", priority = "assigned_due", mainText = "Mind Control on {target}", playerMainText = "Mind Control on you", detailText = "CC/dispel by raid plan; do not cleave controlled players.", cooldown = 5, perTarget = true },
    { id = "leotheras_chaos_blast", encounterId = "leotheras", abilityId = "chaos_blast", events = CAST_EVENTS, target = "any", precision = "exact_cast", priority = "role_warning", mainText = "Chaos Blast", detailText = "Warlock tank and healers stabilize demon phase burst.", cooldown = 8 },
    { id = "leotheras_spellbinders", encounterId = "leotheras", abilityId = "spellbinder_control", events = CAST_AND_CREATE_EVENTS, target = "any", precision = "add_control", priority = "assigned_due", mainText = "Spellbinder control", detailText = "Keep banish/CC assignments covered.", cooldown = 12 },
    { id = "karathress_spitfire", encounterId = "fathomlord_karathress", abilityId = "spitfire_totem", events = CAST_AND_CREATE_EVENTS, target = "any", precision = "add_control", priority = "assigned_due", mainText = "Spitfire Totem", detailText = "Swap and kill before raid damage stacks.", cooldown = 7 },
    { id = "karathress_heal", encounterId = "fathomlord_karathress", abilityId = "heal", events = CAST_EVENTS, target = "any", precision = "exact_cast", priority = "assigned_due", mainText = "Interrupt Caribdis", detailText = "Healing Wave cast detected.", cooldown = 5 },
    { id = "karathress_tidal_surge", encounterId = "fathomlord_karathress", abilityId = "tidal_surge", events = CAST_OR_AURA_EVENTS, target = "any", precision = "exact_cast", priority = "personal_danger", mainText = "Tidal Surge", detailText = "Tank stun window. Healers cover the burst.", cooldown = 8 },
    { id = "karathress_volley", encounterId = "fathomlord_karathress", abilityId = "water_bolt_volley", events = CAST_EVENTS, target = "any", precision = "exact_cast", priority = "role_warning", mainText = "Water Bolt Volley", detailText = "Raid damage incoming; interrupts if assigned.", cooldown = 6 },
    { id = "karathress_cyclone", encounterId = "fathomlord_karathress", abilityId = "caribdis_cyclone", events = AURA_EVENTS, target = "any", precision = "exact_target", priority = "personal_danger", mainText = "Cyclone on {target}", playerMainText = "Cyclone on you", detailText = "Lost control. Nearby players adjust and healers cover.", cooldown = 5, perTarget = true },
    { id = "karathress_blessing", encounterId = "fathomlord_karathress", abilityId = "blessing_of_the_tides", events = CAST_OR_AURA_EVENTS, target = "any", precision = "sequence", priority = "role_warning", mainText = "Blessing of the Tides", detailText = "Finish add plan cleanly before Karathress pressure spikes.", cooldown = 12 },
    { id = "morogrim_murlocs", encounterId = "morogrim_tidewalker", abilityId = "murlocs", events = CAST_AND_CREATE_EVENTS, target = "any", precision = "add_control", priority = "assigned_due", mainText = "Murloc wave", detailText = "Pickup and AoE plan now.", cooldown = 14 },
    { id = "morogrim_grave", encounterId = "morogrim_tidewalker", abilityId = "watery_grave", events = AURA_EVENTS, target = "player", precision = "exact_target", priority = "personal_danger", mainText = "Watery Grave on you", detailText = "Survive landing and avoid follow-up globules.", cooldown = 8 },
    { id = "morogrim_globules", encounterId = "morogrim_tidewalker", abilityId = "water_globules", events = CAST_AND_CREATE_EVENTS, target = "any", precision = "area_awareness", priority = "personal_lethal", mainText = "Water Globules", detailText = "Watch grave paths and do not stand near incoming globules.", cooldown = 8 },
    { id = "morogrim_tidal_wave", encounterId = "morogrim_tidewalker", abilityId = "tidal_wave", events = CAST_OR_AURA_EVENTS, target = "any", precision = "exact_cast", priority = "personal_danger", mainText = "Tidal Wave", detailText = "Tank/healer burst window. Stabilize before murlocs.", cooldown = 8 },
    { id = "vashj_static_charge", encounterId = "vashj", abilityId = "static_charge", events = AURA_EVENTS, target = "player", precision = "exact_target", priority = "personal_lethal", mainText = "Static Charge - leave raid", detailText = "Move out without crossing players.", cooldown = 8 },
    { id = "vashj_toxic_spore", encounterId = "vashj", abilityId = "toxic_spore", events = CAST_AND_CREATE_EVENTS, target = "any", phaseIds = { final = true }, precision = "area_awareness", priority = "personal_danger", mainText = "Sporebat Toxic Spore", detailText = "Move and check ground. Exact landing point is not exposed.", cooldown = 3.2 },
    { id = "vashj_tainted", encounterId = "vashj", abilityId = "tainted_elemental", events = CAST_AND_CREATE_EVENTS, target = "any", precision = "add_control", priority = "assigned_due", mainText = "Tainted elemental", detailText = "Kill and start core handoff.", cooldown = 10, protectedActionKey = "tainted_core" },
    { id = "vashj_entangle", encounterId = "vashj", abilityId = "entangle", events = AURA_EVENTS, target = "player", precision = "exact_target", priority = "personal_danger", mainText = "Entangle on you", detailText = "Use freedom/help and be ready for Toxic Spore movement.", cooldown = 8 },
    { id = "vashj_shock_blast", encounterId = "vashj", abilityId = "shock_blast", events = CAST_OR_AURA_EVENTS, target = "any", precision = "exact_cast", priority = "personal_danger", mainText = "Shock Blast", detailText = "Tank stun burst. Healers cover and tanks recover control.", cooldown = 8 },
    { id = "vashj_elite", encounterId = "vashj", abilityId = "coilfang_elite", events = CAST_AND_CREATE_EVENTS, target = "any", precision = "add_control", priority = "assigned_due", mainText = "Naga add", detailText = "Tank pickup now; keep core lanes clear.", cooldown = 10 },
    { id = "vashj_strider", encounterId = "vashj", abilityId = "coilfang_strider", events = CAST_AND_CREATE_EVENTS, target = "any", precision = "add_control", priority = "assigned_due", mainText = "Strider add", detailText = "Kiter/slows execute before it reaches the raid.", cooldown = 10 },
    { id = "vashj_core", encounterId = "vashj", abilityId = "shield_core", events = CAST_OR_AURA_EVENTS, target = "any", precision = "sequence", priority = "assigned_due", mainText = "Core handoff", detailText = "Pass cleanly to the generator chain.", cooldown = 5, protectedActionKey = "tainted_core" },
    { id = "void_reaver_orb", encounterId = "void_reaver", abilityId = "arcane_orb", events = CAST_SUCCESS_EVENTS, target = "any", precision = "area_awareness", priority = "personal_lethal", mainText = "Arcane Orb on {target}", playerMainText = "Arcane Orb on you - move", detailText = "Move if the orb path is near you; exact travel path is visual.", playerDetailText = "Move now and do not drag the orb through players.", cooldown = 1, perTarget = true },
    { id = "void_reaver_pounding", encounterId = "void_reaver", abilityId = "pounding", events = CAST_OR_AURA_EVENTS, target = "any", precision = "exact_cast", priority = "personal_danger", mainText = "Pounding", detailText = "Melee/outside stack follow the damage plan.", cooldown = 10 },
    { id = "void_reaver_knock", encounterId = "void_reaver", abilityId = "knock_away", events = CAST_OR_AURA_EVENTS, target = "any", precision = "sequence", priority = "personal_danger", mainText = "Knock Away", detailText = "Tank threat reset risk. DPS watch threat.", cooldown = 8 },
    { id = "alar_quills", encounterId = "alar", abilityId = "flame_quills", events = CAST_EVENTS, target = "any", precision = "exact_cast", priority = "personal_lethal", mainText = "Flame Quills - shelter", detailText = "Get behind line-of-sight now.", cooldown = 15 },
    { id = "alar_flame_patch", encounterId = "alar", abilityId = "flame_patch", events = CAST_AND_CREATE_EVENTS, target = "any", precision = "area_awareness", priority = "personal_lethal", mainText = "Flame Patch", detailText = "Move if fire is near your platform.", cooldown = 6 },
    { id = "alar_meteor", encounterId = "alar", abilityId = "meteor", events = CAST_OR_AURA_EVENTS, target = "any", precision = "sequence", priority = "assigned_due", mainText = "Meteor phase", detailText = "Adds split and tanks reset positioning.", cooldown = 12 },
    { id = "alar_melt_armor", encounterId = "alar", abilityId = "melt_armor", events = AURA_EVENTS, target = "any", precision = "exact_target", priority = "role_warning", mainText = "Melt Armor on {target}", playerMainText = "Melt Armor on you", detailText = "Tank swap/defensive window.", cooldown = 6, perTarget = true },
    { id = "solarion_wrath", encounterId = "solarian", abilityId = "wrath", events = AURA_EVENTS, target = "player", precision = "exact_target", priority = "personal_lethal", mainText = "Wrath - leave raid", detailText = "Move away before the explosion.", cooldown = 8 },
    { id = "solarian_domination", encounterId = "solarian", abilityId = "domination", events = AURA_EVENTS, target = "any", precision = "exact_target", priority = "assigned_due", mainText = "Domination on {target}", playerMainText = "Domination on you", detailText = "CC controlled target without cleaving them.", cooldown = 5, perTarget = true },
    { id = "solarian_split", encounterId = "solarian", abilityId = "split", events = CAST_OR_AURA_EVENTS, target = "any", precision = "sequence", priority = "assigned_due", mainText = "Split phase", detailText = "Priests/adds now. Swap by assignment.", cooldown = 18 },
    { id = "kael_gaze", encounterId = "kaelthas", abilityId = "gaze", events = AURA_EVENTS, target = "any", precision = "exact_target", priority = "personal_lethal", mainText = "Thaladred on {target}", playerMainText = "Thaladred on you - run", detailText = "Kite away from the raid path.", cooldown = 5 },
    { id = "kael_fear", encounterId = "kaelthas", abilityId = "fear", events = CAST_EVENTS, target = "any", precision = "exact_cast", priority = "role_warning", mainText = "Sanguinar fear", detailText = "Fear break/tremor plan now.", cooldown = 8 },
    { id = "kael_conflagration", encounterId = "kaelthas", abilityId = "conflagration", events = AURA_EVENTS, target = "any", precision = "exact_target", priority = "personal_lethal", mainText = "Conflag on {target}", playerMainText = "Conflag on you", detailText = "Spread from Capernian and keep warlock tank space clear.", cooldown = 5, perTarget = true },
    { id = "kael_remote_toy", encounterId = "kaelthas", abilityId = "remote_toy", events = AURA_EVENTS, target = "player", precision = "exact_target", priority = "personal_danger", mainText = "Remote Toy on you", detailText = "You may lose control. Avoid dangerous positioning before it triggers.", cooldown = 8 },
    { id = "kael_weapons", encounterId = "kaelthas", abilityId = "legendary_weapons", events = CAST_AND_CREATE_EVENTS, target = "any", precision = "add_control", priority = "assigned_due", mainText = "Weapons active", detailText = "Kill/loot/equip by assignment. Do not miss shield, staff, or mace.", cooldown = 18, protectedActionKeys = { "kael_staff", "kael_bulwark", "kael_mace", "kael_blade" } },
    { id = "kael_mind_control", encounterId = "kaelthas", abilityId = "mind_control", events = AURA_EVENTS, target = "any", precision = "exact_target", priority = "assigned_due", mainText = "Mind Control on {target}", playerMainText = "Mind Control on you", detailText = "CC controlled player quickly. Do not kill them.", cooldown = 5, perTarget = true },
    { id = "kael_shock_barrier", encounterId = "kaelthas", abilityId = "shock_barrier", events = CAST_OR_AURA_EVENTS, target = "any", precision = "exact_cast", priority = "assigned_due", mainText = "Shock Barrier - break", detailText = "Burn shield and interrupt Pyroblast.", cooldown = 8 },
    { id = "kael_phoenix", encounterId = "kaelthas", abilityId = "phoenix", events = CAST_AND_CREATE_EVENTS, target = "any", precision = "add_control", priority = "assigned_due", mainText = "Phoenix active", detailText = "Tank/kite phoenix and kill egg before rebirth.", cooldown = 8 },
    { id = "kael_flamestrike", encounterId = "kaelthas", abilityId = "flamestrike", events = CAST_AND_CREATE_EVENTS, target = "any", precision = "area_awareness", priority = "personal_lethal", mainText = "Flamestrike", detailText = "Move if the target circle is near you.", cooldown = 6 },
    { id = "kael_arcane_disruption", encounterId = "kaelthas", abilityId = "arcane_disruption", events = CAST_EVENTS, target = "any", precision = "exact_cast", priority = "role_warning", mainText = "Arcane Disruption", detailText = "Staff aura/positioning check. Stabilize caster damage.", cooldown = 8 },
    { id = "kael_gravity_lapse", encounterId = "kaelthas", abilityId = "gravity_lapse", events = CAST_OR_AURA_EVENTS, target = "any", precision = "sequence", priority = "personal_danger", mainText = "Gravity Lapse", detailText = "Spread in air and avoid Nether Vapor/orbs.", cooldown = 12 },

    -- Phase 3
    { id = "winterchill_icebolt", encounterId = "rage_winterchill", abilityId = "icebolt", events = AURA_EVENTS, target = "any", precision = "exact_target", priority = "personal_lethal", mainText = "Icebolt on {target}", playerMainText = "Icebolt on you", detailText = "Break/heal the target immediately.", cooldown = 5, perTarget = true },
    { id = "winterchill_decay", encounterId = "rage_winterchill", abilityId = "death_and_decay", events = CAST_AND_CREATE_EVENTS, target = "any", precision = "area_awareness", priority = "personal_lethal", mainText = "Death and Decay", detailText = "Move if the ground effect is near you.", cooldown = 6 },
    { id = "anetheron_carrion", encounterId = "anetheron", abilityId = "carrion_swarm", events = CAST_EVENTS, target = "any", precision = "exact_cast", priority = "role_warning", mainText = "Carrion Swarm", detailText = "Raid damage/healing reduction. Stabilize before Inferno.", cooldown = 6 },
    { id = "anetheron_sleep", encounterId = "anetheron", abilityId = "sleep", events = AURA_EVENTS, target = "any", precision = "exact_target", priority = "personal_danger", mainText = "Sleep on {target}", playerMainText = "Sleep on you", detailText = "Dispel/cover depending on assignment.", cooldown = 5, perTarget = true },
    { id = "anetheron_inferno", encounterId = "anetheron", abilityId = "inferno", events = CAST_OR_AURA_EVENTS, target = "any", precision = "exact_target", priority = "personal_lethal", mainText = "Inferno on {target}", playerMainText = "Inferno on you - move out", detailText = "Target leaves raid; infernal tank prepares pickup.", cooldown = 8 },
    { id = "kazrogal_mark", encounterId = "kazrogal", abilityId = "mark_of_kazrogal", events = AURA_EVENTS, target = "any", precision = "sequence", priority = "role_warning", mainText = "Mark of Kaz'rogal", detailText = "Mana users check resources and move if explosion risk.", cooldown = 12 },
    { id = "kazrogal_stomp", encounterId = "kazrogal", abilityId = "war_stomp", events = CAST_EVENTS, target = "any", precision = "exact_cast", priority = "personal_danger", mainText = "War Stomp", detailText = "Tank/healer stun window. Cover boss melee follow-up.", cooldown = 8 },
    { id = "archimonde_fear", encounterId = "archimonde", abilityId = "fear", events = CAST_EVENTS, target = "any", precision = "exact_cast", priority = "role_warning", mainText = "Fear - counter now", detailText = "Use assigned fear tool and avoid Doomfire.", cooldown = 15 },
    { id = "archimonde_air_burst", encounterId = "archimonde", abilityId = "air_burst", events = archimondeAirBurstEvents, target = "player", precision = "sequence", custom = "archimonde_tears" },
    { id = "archimonde_doomfire", encounterId = "archimonde", abilityId = "doomfire", events = CAST_AND_CREATE_EVENTS, target = "any", precision = "area_awareness", priority = "personal_lethal", mainText = "Doomfire moving", detailText = "Move sideways if the path is near you.", cooldown = 5 },
    { id = "azgalor_rain", encounterId = "azgalor", abilityId = "rain_of_fire", events = CAST_AND_CREATE_EVENTS, target = "any", precision = "area_awareness", priority = "personal_lethal", mainText = "Rain of Fire", detailText = "Move if the ground effect is near you.", cooldown = 6 },
    { id = "azgalor_doom", encounterId = "azgalor", abilityId = "doom", events = AURA_EVENTS, target = "player", precision = "exact_target", priority = "personal_lethal", mainText = "Doom on you", detailText = "Leave raid to assigned doom position.", cooldown = 12 },
    { id = "azgalor_howl", encounterId = "azgalor", abilityId = "howl_of_azgalor", events = CAST_EVENTS, target = "any", precision = "exact_cast", priority = "role_warning", mainText = "Howl silence", detailText = "Healers pre-cover and casters avoid being locked in danger.", cooldown = 10 },
    { id = "najentus_spine", encounterId = "najentus", abilityId = "impaling_spine", events = AURA_EVENTS, target = "player", precision = "exact_target", priority = "personal_danger", mainText = "Spine on you", detailText = "Call it and let someone remove it.", cooldown = 8 },
    { id = "najentus_shield", encounterId = "najentus", abilityId = "tidal_shield", events = CAST_OR_AURA_EVENTS, target = "any", precision = "sequence", priority = "assigned_due", mainText = "Tidal Shield", detailText = "Break only after heal-up call.", cooldown = 20, protectedActionKey = "najentus_spine" },
    { id = "akama_defenders", encounterId = "shade_of_akama", abilityId = "defender_spawn", events = CAST_AND_CREATE_EVENTS, target = "any", precision = "add_control", priority = "assigned_due", mainText = "Defenders spawning", detailText = "Tank/pickup adds before they reach the channelers.", cooldown = 8 },
    { id = "akama_sorcerers", encounterId = "shade_of_akama", abilityId = "sorcerer_spawn", events = CAST_AND_CREATE_EVENTS, target = "any", precision = "add_control", priority = "assigned_due", mainText = "Sorcerers spawning", detailText = "Swap and kill channelers/sorcerers by plan.", cooldown = 8 },
    { id = "supremus_fixate", encounterId = "supremus", abilityId = "fixate", events = AURA_EVENTS, target = "any", precision = "exact_target", priority = "personal_lethal", mainText = "Supremus on {target}", playerMainText = "Supremus on you - kite", detailText = "Run the kite path and do not cut through raid.", cooldown = 6 },
    { id = "supremus_volcanic", encounterId = "supremus", abilityId = "volcanic_fire", events = CAST_AND_CREATE_EVENTS, target = "any", precision = "area_awareness", priority = "personal_lethal", mainText = "Volcanic fire", detailText = "Move if fire appears near you.", cooldown = 5 },
    { id = "teron_shadow_death", encounterId = "teron_gorefiend", abilityId = "shadow_of_death", events = AURA_EVENTS, target = "player", precision = "sequence", priority = "personal_lethal", mainText = "Shadow of Death - ghost soon", detailText = "Move to ghost spot and prepare construct controls.", cooldown = 20, followups = {
        { id = "ghost_soon", delay = 40, mainText = "Ghost duty soon", detailText = "Stop tunneling and prepare construct keybinds.", duration = 3, protectedActionKeys = { "teron_chains", "teron_lance", "teron_volley" } },
        { id = "ghost_now", delay = 52, mainText = "Constructs now", detailText = "Use ghost controls immediately after death.", duration = 3, protectedActionKeys = { "teron_chains", "teron_lance", "teron_volley" } },
    } },
    { id = "teron_crushing", encounterId = "teron_gorefiend", abilityId = "crushing_shadows", events = AURA_EVENTS, target = "any", precision = "exact_target", priority = "personal_danger", mainText = "Crushing Shadows on {target}", playerMainText = "Crushing Shadows on you", detailText = "Shadow damage vulnerability. Avoid follow-up damage and stabilize.", cooldown = 6, perTarget = true },
    { id = "teron_incinerate", encounterId = "teron_gorefiend", abilityId = "incinerate", events = AURA_EVENTS, target = "any", precision = "exact_target", priority = "personal_danger", mainText = "Incinerate on {target}", playerMainText = "Incinerate on you", detailText = "Dispel/cover the target immediately.", cooldown = 5, perTarget = true },
    { id = "gurtogg_bloodboil", encounterId = "gurtogg_bloodboil", abilityId = "bloodboil", events = AURA_EVENTS, target = "any", precision = "sequence", priority = "role_warning", mainText = "Bloodboil stack", detailText = "Rotation group check. Do not take the wrong stack.", cooldown = 8 },
    { id = "gurtogg_acidic", encounterId = "gurtogg_bloodboil", abilityId = "acidic_wound", events = AURA_EVENTS, target = "any", precision = "exact_target", priority = "personal_danger", mainText = "Acidic Wound on {target}", playerMainText = "Acidic Wound on you", detailText = "Tank mitigation/healing pressure is rising.", cooldown = 8 },
    { id = "gurtogg_fel_rage", encounterId = "gurtogg_bloodboil", abilityId = "fel_rage", events = AURA_EVENTS, target = "any", precision = "exact_target", priority = "personal_lethal", mainText = "Fel Rage on {target}", playerMainText = "Fel Rage on you - survive", detailText = "Use defensives and stabilize positioning.", cooldown = 8 },
    { id = "reliquary_fixate", encounterId = "reliquary_of_souls", abilityId = "fixate", events = AURA_EVENTS, target = "player", precision = "exact_target", priority = "personal_danger", mainText = "Fixate on you", detailText = "Move by phase plan and avoid dragging boss through raid.", cooldown = 8 },
    { id = "reliquary_frenzy", encounterId = "reliquary_of_souls", abilityId = "frenzy", events = CAST_OR_AURA_EVENTS, target = "any", precision = "sequence", priority = "personal_danger", mainText = "Frenzy", detailText = "Tank danger. Use soothe/tranq plan or cover damage.", cooldown = 8 },
    { id = "reliquary_drain", encounterId = "reliquary_of_souls", abilityId = "drain_soul", events = CAST_OR_AURA_EVENTS, target = "any", precision = "sequence", priority = "role_warning", mainText = "Drain Soul", detailText = "Phase transition pressure. Stop risky greed and recover.", cooldown = 12 },
    { id = "reliquary_spirit_shock", encounterId = "reliquary_of_souls", abilityId = "spirit_shock", events = CAST_EVENTS, target = "any", precision = "exact_cast", priority = "assigned_due", mainText = "Interrupt Spirit Shock", detailText = "Assigned interrupter now.", cooldown = 5 },
    { id = "reliquary_deaden", encounterId = "reliquary_of_souls", abilityId = "deaden", events = CAST_EVENTS, target = "any", precision = "exact_cast", priority = "assigned_due", mainText = "Deaden", detailText = "Interrupt or exploit by plan. Do not miss the call.", cooldown = 5 },
    { id = "reliquary_rune_shield", encounterId = "reliquary_of_souls", abilityId = "rune_shield", events = CAST_OR_AURA_EVENTS, target = "any", precision = "exact_cast", priority = "assigned_due", mainText = "Dispel Rune Shield", detailText = "Purge or dispel immediately.", cooldown = 8 },
    { id = "reliquary_soul_scream", encounterId = "reliquary_of_souls", abilityId = "soul_scream", events = CAST_EVENTS, target = "any", precision = "exact_cast", priority = "personal_danger", mainText = "Soul Scream", detailText = "Tank resource/damage check. Healers cover burst.", cooldown = 8 },
    { id = "reliquary_spite", encounterId = "reliquary_of_souls", abilityId = "spite", events = AURA_EVENTS, target = "player", precision = "exact_target", priority = "personal_danger", mainText = "Spite on you", detailText = "Use invulnerability/avoid damage plan until it ends.", cooldown = 8 },
    { id = "mother_fatal", encounterId = "mother_shahraz", abilityId = "fatal_attraction", events = AURA_EVENTS, target = "any", precision = "exact_target", priority = "personal_lethal", mainText = "Fatal Attraction", playerMainText = "Fatal Attraction on you", detailText = "Linked players spread cleanly before explosion chains.", cooldown = 6 },
    { id = "mother_beam", encounterId = "mother_shahraz", abilityId = "sinful_beam", events = CAST_OR_AURA_EVENTS, target = "any", precision = "exact_cast", priority = "personal_danger", mainText = "Sinful Beam", detailText = "Check health and avoid stacking with Fatal Attraction.", cooldown = 6 },
    { id = "council_poison", encounterId = "illidari_council", abilityId = "deadly_poison", events = AURA_EVENTS, target = "player", precision = "exact_target", priority = "personal_danger", mainText = "Poison on you", detailText = "Dispel or use survival before stacks become lethal.", cooldown = 5 },
    { id = "council_vanish", encounterId = "illidari_council", abilityId = "vanish", events = CAST_OR_AURA_EVENTS, target = "any", precision = "sequence", priority = "personal_danger", mainText = "Veras vanished", detailText = "Watch poison target and keep space for reappear.", cooldown = 12 },
    { id = "council_heal", encounterId = "illidari_council", abilityId = "circle_of_healing", events = CAST_EVENTS, target = "any", precision = "exact_cast", priority = "assigned_due", mainText = "Interrupt Council heal", detailText = "Circle of Healing cast detected.", cooldown = 5 },
    { id = "council_reflect", encounterId = "illidari_council", abilityId = "reflective_shield", events = CAST_OR_AURA_EVENTS, target = "any", precision = "sequence", priority = "assigned_due", mainText = "Reflective Shield", detailText = "Stop/adjust damage and dispel by plan.", cooldown = 8 },
    { id = "council_auras", encounterId = "illidari_council", abilityId = "gathios_auras", events = CAST_OR_AURA_EVENTS, target = "any", precision = "sequence", priority = "role_warning", mainText = "Gathios aura swap", detailText = "Adjust damage type and tank pressure expectations.", cooldown = 8 },
    { id = "council_blessing", encounterId = "illidari_council", abilityId = "blessing_immunities", events = CAST_OR_AURA_EVENTS, target = "any", precision = "sequence", priority = "assigned_due", mainText = "Council immunity", detailText = "Purge/dispel or swap target by plan.", cooldown = 8 },
    { id = "council_ground", encounterId = "illidari_council", abilityId = "zerevor_ground", events = CAST_AND_CREATE_EVENTS, target = "any", precision = "area_awareness", priority = "personal_lethal", mainText = "Council ground effect", detailText = "Move from Flamestrike/Blizzard if it is near you.", cooldown = 6 },
    { id = "council_consecration", encounterId = "illidari_council", abilityId = "consecration", events = CAST_AND_CREATE_EVENTS, target = "any", precision = "area_awareness", priority = "personal_lethal", mainText = "Consecration", detailText = "Leave melee ground effect.", cooldown = 5 },
    { id = "illidan_parasite", encounterId = "illidan", abilityId = "parasite", events = AURA_EVENTS, target = "player", precision = "exact_target", priority = "personal_lethal", mainText = "Parasite - move out", detailText = "Leave raid before fiends spawn.", cooldown = 8 },
    { id = "illidan_dark_barrage", encounterId = "illidan", abilityId = "dark_barrage", events = AURA_EVENTS, target = "player", precision = "exact_target", priority = "personal_lethal", mainText = "Dark Barrage - run out", detailText = "Use defensive and leave raid path.", cooldown = 8 },
    { id = "illidan_flame_crash", encounterId = "illidan", abilityId = "flame_crash", events = CAST_AND_CREATE_EVENTS, target = "any", precision = "area_awareness", priority = "personal_lethal", mainText = "Flame Crash", detailText = "Move if the ground effect is under or near you.", cooldown = 6 },
    { id = "illidan_shadow_demon", encounterId = "illidan", abilityId = "shadow_demon", events = CAST_AND_CREATE_EVENTS, target = "any", precision = "add_control", priority = "assigned_due", mainText = "Shadow Demons", detailText = "Swap, slow, and kill before targets die.", cooldown = 8 },
    { id = "illidan_shear", encounterId = "illidan", abilityId = "shear", events = CAST_EVENTS, target = "any", precision = "exact_cast", priority = "role_warning", mainText = "Shear", detailText = "Tank block/mitigation check. Healers watch follow-up.", cooldown = 5 },
    { id = "illidan_eye_beam", encounterId = "illidan", abilityId = "eye_beam", events = CAST_AND_CREATE_EVENTS, target = "any", precision = "area_awareness", priority = "personal_lethal", mainText = "Eye Beam", detailText = "Move if beam path is near you.", cooldown = 6 },
    { id = "illidan_flame_burst", encounterId = "illidan", abilityId = "flame_burst", events = CAST_OR_AURA_EVENTS, target = "any", precision = "sequence", priority = "personal_danger", mainText = "Flame Burst", detailText = "Flame tanks/healers stabilize and avoid Eye Beam overlap.", cooldown = 8 },
    { id = "illidan_final_control", encounterId = "illidan", abilityId = "enrage_caged", events = CAST_OR_AURA_EVENTS, target = "any", precision = "sequence", priority = "assigned_due", mainText = "Final control", detailText = "Use final cooldowns and do not greed through Caged/Enrage.", cooldown = 12 },

    -- Phase 4
    { id = "nalorakk_bear", encounterId = "nalorakk", abilityId = "bear_form", events = CAST_OR_AURA_EVENTS, target = "any", precision = "sequence", priority = "role_warning", mainText = "Bear form", detailText = "Tank swap and bleed/healing pressure now.", cooldown = 10 },
    { id = "nalorakk_silence", encounterId = "nalorakk", abilityId = "silence", events = CAST_OR_AURA_EVENTS, target = "any", precision = "exact_cast", priority = "personal_danger", mainText = "Silence", detailText = "Healers pre-cover and casters avoid danger during lockout.", cooldown = 8 },
    { id = "akilzon_storm", encounterId = "akilzon", abilityId = "electrical_storm", events = AURA_EVENTS, target = "any", precision = "exact_target", priority = "personal_lethal", mainText = "Storm on {target}", playerMainText = "Storm on you", detailText = "Raid stacks under storm target.", cooldown = 8 },
    { id = "janalai_breath", encounterId = "janalai", abilityId = "flame_breath", events = CAST_EVENTS, target = "any", precision = "exact_cast", priority = "personal_danger", mainText = "Flame Breath", detailText = "Avoid cone/line overlap and stabilize the tank.", cooldown = 8 },
    { id = "janalai_bombs", encounterId = "janalai", abilityId = "fire_bombs", events = CAST_AND_CREATE_EVENTS, target = "any", precision = "area_awareness", priority = "personal_lethal", mainText = "Fire Bombs", detailText = "Find a safe gap and stop casting if needed.", cooldown = 10 },
    { id = "janalai_hatchers", encounterId = "janalai", abilityId = "hatchers", events = CAST_AND_CREATE_EVENTS, target = "any", precision = "add_control", priority = "assigned_due", mainText = "Hatchers", detailText = "Control hatchers and eggs by the raid plan.", cooldown = 10 },
    { id = "halazzi_flame_shock", encounterId = "halazzi", abilityId = "flame_shock", events = AURA_EVENTS, target = "any", precision = "exact_target", priority = "personal_danger", mainText = "Flame Shock on {target}", playerMainText = "Flame Shock on you", detailText = "Dispel/cover target before totem damage overlaps.", cooldown = 5, perTarget = true },
    { id = "halazzi_enrage", encounterId = "halazzi", abilityId = "enrage", events = CAST_OR_AURA_EVENTS, target = "any", precision = "sequence", priority = "personal_danger", mainText = "Halazzi enrage", detailText = "Tank danger. Use soothe/tranq or cover the burst.", cooldown = 8 },
    { id = "halazzi_totem", encounterId = "halazzi", abilityId = "lightning_totem", events = CAST_AND_CREATE_EVENTS, target = "any", precision = "add_control", priority = "assigned_due", mainText = "Lightning Totem", detailText = "Swap and kill it now.", cooldown = 6 },
    { id = "malacrass_siphon", encounterId = "hex_lord_malacrass", abilityId = "siphon_soul", events = CAST_OR_AURA_EVENTS, target = "any", precision = "sequence", priority = "role_warning", mainText = "Siphon Soul", detailText = "Copied class mechanics are active. Adjust interrupts/dispels.", cooldown = 12 },
    { id = "malacrass_bolts", encounterId = "hex_lord_malacrass", abilityId = "spirit_bolts", events = CAST_EVENTS, target = "any", precision = "exact_cast", priority = "personal_danger", mainText = "Spirit Bolts", detailText = "Raid damage channel. Defensive/healing plan now.", cooldown = 12 },
    { id = "malacrass_heals", encounterId = "hex_lord_malacrass", abilityId = "copied_heals", events = CAST_EVENTS, target = "any", precision = "exact_cast", priority = "assigned_due", mainText = "Copied heal", detailText = "Interrupt or purge copied healer ability.", cooldown = 5 },
    { id = "zuljin_throw", encounterId = "zuljin", abilityId = "grievous_throw", events = AURA_EVENTS, target = "player", precision = "exact_target", priority = "personal_danger", mainText = "Grievous Throw on you", detailText = "Stop extra damage and get healed above the bleed threshold.", cooldown = 8 },
    { id = "zuljin_whirlwind", encounterId = "zuljin", abilityId = "whirlwind", events = CAST_OR_AURA_EVENTS, target = "any", precision = "exact_cast", priority = "personal_lethal", mainText = "Whirlwind - move out", detailText = "Leave melee until it ends.", cooldown = 8 },
    { id = "zuljin_paralysis", encounterId = "zuljin", abilityId = "creeping_paralysis", events = AURA_EVENTS, target = "any", precision = "exact_target", priority = "assigned_due", mainText = "Paralysis - dispel", detailText = "Cleanse before the stun lands.", cooldown = 8 },
    { id = "zuljin_claw", encounterId = "zuljin", abilityId = "claw_rage", events = AURA_EVENTS, target = "any", precision = "exact_target", priority = "personal_lethal", mainText = "Claw Rage on {target}", playerMainText = "Claw Rage on you", detailText = "Target survives; healers and defensives now.", cooldown = 8 },
    { id = "zuljin_flame_whirl", encounterId = "zuljin", abilityId = "flame_whirl", events = CAST_OR_AURA_EVENTS, target = "any", precision = "exact_cast", priority = "personal_danger", mainText = "Flame Whirl", detailText = "Stop unnecessary casts/movement mistakes during fire pressure.", cooldown = 8 },

    -- Phase 5
    { id = "kalecgos_portal", encounterId = "kalecgos", abilityId = "spectral_portal", events = CAST_AND_CREATE_EVENTS, target = "any", precision = "sequence", priority = "assigned_due", mainText = "Spectral portal", detailText = "Assigned group enters on rotation.", cooldown = 10 },
    { id = "kalecgos_balance", encounterId = "kalecgos", abilityId = "balance", events = CAST_OR_AURA_EVENTS, target = "any", precision = "sequence", priority = "role_warning", mainText = "Realm balance check", detailText = "Do not desync dragon/demon health or portal teams.", cooldown = 12 },
    { id = "kalecgos_buffet", encounterId = "kalecgos", abilityId = "arcane_buffet", events = AURA_EVENTS, target = "any", precision = "sequence", priority = "role_warning", mainText = "Arcane Buffet stack", detailText = "Portal rotation and tank/healer pressure check.", cooldown = 6 },
    { id = "kalecgos_frost_breath", encounterId = "kalecgos", abilityId = "frost_breath", events = CAST_EVENTS, target = "any", precision = "exact_cast", priority = "personal_danger", mainText = "Frost Breath", detailText = "Tank/raid frost damage. Avoid bad overlap with portal movement.", cooldown = 8 },
    { id = "kalecgos_corrupting", encounterId = "kalecgos", abilityId = "corrupting_strike", events = AURA_EVENTS, target = "any", precision = "exact_target", priority = "personal_danger", mainText = "Corrupting Strike on {target}", playerMainText = "Corrupting Strike on you", detailText = "Tank/healer danger in spectral realm.", cooldown = 8 },
    { id = "kalecgos_wild_magic", encounterId = "kalecgos", abilityId = "wild_magic", events = AURA_EVENTS, target = "player", precision = "exact_target", priority = "role_warning", mainText = "Wild Magic on you", detailText = "Adjust play for the temporary modifier.", cooldown = 8 },
    { id = "kalecgos_health_balance", encounterId = "kalecgos", abilityId = "health_balance", events = CAST_OR_AURA_EVENTS, target = "any", precision = "sequence", priority = "assigned_due", mainText = "Health balance", detailText = "Throttle or push assigned side so both bosses die together.", cooldown = 12 },
    { id = "brutallus_burn", encounterId = "brutallus", abilityId = "burn", events = AURA_EVENTS, target = "player", precision = "exact_target", priority = "personal_lethal", mainText = "Burn on you - lane", detailText = "Move to assigned lane and do not cross stacks.", cooldown = 8 },
    { id = "brutallus_meteor", encounterId = "brutallus", abilityId = "meteor_slash", events = CAST_OR_AURA_EVENTS, target = "any", precision = "sequence", priority = "role_warning", mainText = "Meteor Slash", detailText = "Soak group and tank stack rotation check.", cooldown = 8 },
    { id = "brutallus_stomp", encounterId = "brutallus", abilityId = "stomp", events = AURA_EVENTS, target = "any", precision = "exact_target", priority = "personal_danger", mainText = "Stomp on {target}", playerMainText = "Stomp on you", detailText = "Armor reduction burst window. Tanks/healers react.", cooldown = 8 },
    { id = "felmyst_encapsulate", encounterId = "felmyst", abilityId = "encapsulate", events = AURA_EVENTS, target = "any", precision = "exact_target", priority = "personal_lethal", mainText = "Encapsulate on {target}", playerMainText = "Encapsulate on you", detailText = "Target leaves raid; everyone else move away.", cooldown = 8 },
    { id = "felmyst_vapor", encounterId = "felmyst", abilityId = "demonic_vapor", events = CAST_AND_CREATE_EVENTS, target = "any", precision = "area_awareness", priority = "assigned_due", mainText = "Demonic Vapor", detailText = "Kite safely and avoid trail path.", cooldown = 8 },
    { id = "felmyst_gas_nova", encounterId = "felmyst", abilityId = "gas_nova", events = CAST_OR_AURA_EVENTS, target = "any", precision = "exact_cast", priority = "assigned_due", mainText = "Gas Nova", detailText = "Mass dispel/cleanse and healing plan now.", cooldown = 10 },
    { id = "felmyst_corrosion", encounterId = "felmyst", abilityId = "corrosion", events = AURA_EVENTS, target = "any", precision = "exact_target", priority = "personal_danger", mainText = "Corrosion on {target}", playerMainText = "Corrosion on you", detailText = "Tank/healer burst window.", cooldown = 8 },
    { id = "felmyst_breath", encounterId = "felmyst", abilityId = "fog_breath", events = CAST_EVENTS, target = "any", precision = "exact_cast", priority = "personal_lethal", mainText = "Breath lane - dodge", detailText = "Move out of the incoming breath lane.", cooldown = 8 },
    { id = "twins_conflag", encounterId = "eredar_twins", abilityId = "conflagration", events = AURA_EVENTS, target = "any", precision = "exact_target", priority = "personal_lethal", mainText = "Conflag on {target}", playerMainText = "Conflag on you - lane", detailText = "Move away without crossing the raid.", cooldown = 6 },
    { id = "twins_shadow_nova", encounterId = "eredar_twins", abilityId = "shadow_nova", events = AURA_EVENTS, target = "any", precision = "exact_target", priority = "personal_lethal", mainText = "Shadow Nova on {target}", playerMainText = "Shadow Nova on you", detailText = "Move to safe lane away from stack.", cooldown = 6 },
    { id = "twins_pyrogenics", encounterId = "eredar_twins", abilityId = "pyrogenics", events = CAST_OR_AURA_EVENTS, target = "any", precision = "exact_cast", priority = "assigned_due", mainText = "Purge Pyrogenics", detailText = "Remove Alythess damage buff immediately.", cooldown = 8 },
    { id = "twins_touch", encounterId = "eredar_twins", abilityId = "touch_stacks", events = AURA_EVENTS, target = "player", precision = "sequence", priority = "personal_danger", mainText = "Touch stack on you", detailText = "Swap side/cleanse by plan before stacks become lethal.", cooldown = 6 },
    { id = "twins_blades", encounterId = "eredar_twins", abilityId = "shadow_blades", events = CAST_OR_AURA_EVENTS, target = "any", precision = "sequence", priority = "personal_danger", mainText = "Shadow Blades", detailText = "Tank/healer pressure. Avoid Conflag/Nova overlap.", cooldown = 8 },
    { id = "twins_confounding", encounterId = "eredar_twins", abilityId = "confounding_blow", events = AURA_EVENTS, target = "any", precision = "exact_target", priority = "personal_danger", mainText = "Confounding Blow on {target}", playerMainText = "Confounding Blow on you", detailText = "Tank threat/position danger. Backups prepare.", cooldown = 8 },
    { id = "muru_darkness", encounterId = "muru", abilityId = "darkness", events = CAST_EVENTS, target = "any", precision = "exact_cast", priority = "role_warning", mainText = "Darkness - control wave", detailText = "Add control and healing pressure spike now.", cooldown = 12 },
    { id = "muru_humanoid_wave", encounterId = "muru", abilityId = "humanoid_wave", events = CAST_AND_CREATE_EVENTS, target = "any", precision = "add_control", priority = "assigned_due", mainText = "Humanoid wave", detailText = "Pickup, CC, and interrupts by side assignment.", cooldown = 10 },
    { id = "muru_void_sentinel", encounterId = "muru", abilityId = "void_sentinel", events = CAST_AND_CREATE_EVENTS, target = "any", precision = "add_control", priority = "assigned_due", mainText = "Void Sentinel", detailText = "Tank pickup and kill before add pressure snowballs.", cooldown = 10 },
    { id = "muru_dark_fiend", encounterId = "muru", abilityId = "dark_fiend", events = CAST_AND_CREATE_EVENTS, target = "any", precision = "add_control", priority = "assigned_due", mainText = "Dark Fiends", detailText = "Slow/kill before they reach players.", cooldown = 8 },
    { id = "muru_transition", encounterId = "muru", abilityId = "phase_transition", events = CAST_OR_AURA_EVENTS, target = "any", precision = "sequence", priority = "assigned_due", mainText = "Entropius transition", detailText = "Clean adds and reposition for burn phase.", cooldown = 20 },
    { id = "muru_black_hole", encounterId = "muru", abilityId = "black_hole", events = CAST_AND_CREATE_EVENTS, target = "any", precision = "area_awareness", priority = "personal_lethal", mainText = "Black Hole", detailText = "Move if the void zone is near you.", cooldown = 6 },
    { id = "kiljaeden_reflections", encounterId = "kiljaeden", abilityId = "reflections", events = CAST_AND_CREATE_EVENTS, target = "any", precision = "add_control", priority = "assigned_due", mainText = "Reflections", detailText = "Pickup/control mirror images immediately.", cooldown = 10 },
    { id = "kiljaeden_fire_bloom", encounterId = "kiljaeden", abilityId = "fire_bloom", events = AURA_EVENTS, target = "any", precision = "exact_target", priority = "personal_lethal", mainText = "Fire Bloom on {target}", playerMainText = "Fire Bloom on you - spread", detailText = "Spread immediately without crossing other Bloom targets.", cooldown = 5 },
    { id = "kiljaeden_armageddon", encounterId = "kiljaeden", abilityId = "armageddon", events = CAST_AND_CREATE_EVENTS, target = "any", precision = "area_awareness", priority = "personal_lethal", mainText = "Armageddon", detailText = "Move if the impact marker is near you.", cooldown = 5 },
    { id = "kiljaeden_darkness", encounterId = "kiljaeden", abilityId = "darkness", events = CAST_EVENTS, target = "any", precision = "exact_cast", priority = "personal_lethal", mainText = "Darkness - shield", detailText = "Get under the dragon shield now.", cooldown = 15 },
    { id = "kiljaeden_shadow_spike", encounterId = "kiljaeden", abilityId = "shadow_spike", events = CAST_AND_CREATE_EVENTS, target = "any", precision = "area_awareness", priority = "personal_danger", mainText = "Shadow Spike", detailText = "Avoid incoming spike impact if it is near you.", cooldown = 5 },
    { id = "kiljaeden_orb", encounterId = "kiljaeden", abilityId = "orb_control", events = CAST_AND_CREATE_EVENTS, target = "any", precision = "add_control", priority = "assigned_due", mainText = "Shield orb", detailText = "Dragon orb owner execute shield timing.", cooldown = 12 },
    { id = "kiljaeden_flame_dart", encounterId = "kiljaeden", abilityId = "flame_dart", events = CAST_EVENTS, target = "any", precision = "exact_cast", priority = "personal_danger", mainText = "Flame Dart", detailText = "Raid damage incoming. Stabilize before Bloom/Armageddon.", cooldown = 6 },
}

Addon.specialWarningRules = specialWarningRules

local function currentTime()
    return GetTime and GetTime() or 0
end

local function serverTime()
    if GetServerTime then
        return GetServerTime()
    end
    return math.floor(currentTime())
end

local function shortName(name)
    name = tostring(name or "")
    return name:match("^([^-]+)") or name
end

local function formatSeconds(seconds)
    seconds = tonumber(seconds or 0) or 0
    if seconds <= 0 then
        return "ready"
    end
    return string.format("%.0fs", seconds)
end

local function getPlayerFallingState()
    if not IsFalling then
        return nil
    end
    local ok, falling = pcall(IsFalling)
    if ok then
        return falling == true
    end
    return nil
end

local function isPlayerDeadOrGhost()
    return UnitIsDeadOrGhost and UnitIsDeadOrGhost("player")
end

local function copyEvent(event)
    local copied = {}
    for key, value in pairs(event or {}) do
        copied[key] = value
    end
    return copied
end

local function textValue(value, encounter, ability, event)
    if type(value) == "function" then
        return value(encounter, ability, event)
    end
    value = tostring(value or "")
    local target = event and event.affectsPlayer and "you" or shortName(event and event.destName or "target")
    return value
        :gsub("{target}", target)
        :gsub("{source}", shortName(event and event.sourceName or "boss"))
        :gsub("{ability}", tostring(ability and ability.name or "mechanic"))
        :gsub("{boss}", tostring(encounter and encounter.name or "boss"))
end

local function ensureStore(addon)
    addon.profile = addon.profile or {}
    addon.profile.raidMemory = addon.profile.raidMemory or {}
    local memory = addon.profile.raidMemory
    memory.specialWarnings = memory.specialWarnings or { rows = {}, order = {} }
    memory.specialWarnings.rows = memory.specialWarnings.rows or {}
    memory.specialWarnings.order = memory.specialWarnings.order or {}
    return memory.specialWarnings
end

local function capStore(store, limit)
    limit = limit or 600
    while #(store.order or {}) > limit do
        local key = table.remove(store.order)
        if key then
            store.rows[key] = nil
        end
    end
end

function Addon:RecordSpecialWarningEvent(rule, encounter, ability, event, stage, fired)
    if not rule or not encounter or not ability then
        return
    end
    local store = ensureStore(self)
    local timestamp = serverTime()
    local key = tostring(rule.id) .. ":" .. tostring(stage and stage.id or "main") .. ":" .. tostring(timestamp) .. ":" .. tostring(math.floor(currentTime() * 1000))
    local phaseInfo = self.GetEncounterPhaseInfo and self:GetEncounterPhaseInfo() or {}
    store.rows[key] = {
        key = key,
        firedAt = timestamp,
        fightSecond = self.GetFightElapsed and self:GetFightElapsed() or nil,
        ruleId = rule.id,
        encounterId = encounter.id,
        encounterName = encounter.name,
        raidId = encounter.raidId,
        abilityId = ability.id,
        abilityName = ability.name,
        spellId = event and event.spellId or nil,
        subevent = event and event.subevent or nil,
        sourceName = event and event.sourceName or nil,
        destName = event and event.destName or nil,
        phase = phaseInfo.phase,
        precision = rule.precision or "combat_log",
        alertText = textValue((stage and (event and event.affectsPlayer and stage.playerMainText or stage.mainText)) or (event and event.affectsPlayer and rule.playerMainText or rule.mainText), encounter, ability, event),
        fired = fired == true,
    }
    table.insert(store.order, 1, key)
    capStore(store, 600)
end

local rulesByKey

local function buildRulesByKey()
    if rulesByKey then
        return rulesByKey
    end
    rulesByKey = {}
    for _, rule in ipairs(specialWarningRules) do
        local key = tostring(rule.encounterId) .. ":" .. tostring(rule.abilityId)
        rulesByKey[key] = rulesByKey[key] or {}
        table.insert(rulesByKey[key], rule)
    end
    return rulesByKey
end

local function ruleMatches(addon, rule, encounter, ability, event)
    if not rule or not event then
        return false
    end
    if rule.events and not rule.events[event.subevent] then
        return false
    end
    if rule.target == "player" and not event.affectsPlayer then
        return false
    end
    if rule.phaseIds then
        local phaseInfo = addon.GetEncounterPhaseInfo and addon:GetEncounterPhaseInfo() or {}
        if not phaseInfo.phase or not rule.phaseIds[phaseInfo.phase] then
            return false
        end
    end
    return true
end

local function alertIdFor(rule, stage, event)
    local id = "special:" .. tostring(rule.id) .. ":" .. tostring(stage and stage.id or "main")
    if event and event.affectsPlayer then
        id = id .. ":player"
    elseif rule.perTarget and event and event.destName then
        id = id .. ":" .. shortName(event.destName)
    end
    return id
end

local function submitRuleAlert(addon, rule, encounter, ability, event, stage)
    stage = stage or rule
    local mainText = event and event.affectsPlayer and (stage.playerMainText or rule.playerMainText) or nil
    mainText = mainText or stage.mainText or rule.mainText or ability.name
    local detailText = event and event.affectsPlayer and (stage.playerDetailText or rule.playerDetailText) or nil
    detailText = detailText or stage.detailText or rule.detailText or ability.name
    local alert = {
        id = alertIdFor(rule, stage, event),
        encounterId = encounter.id,
        encounterName = encounter.name,
        abilityId = ability.id,
        abilityName = ability.name,
        spellId = event and event.spellId,
        priority = stage.priority or rule.priority or ability.priority or "info",
        mainText = textValue(mainText, encounter, ability, event),
        detailText = textValue(detailText, encounter, ability, event),
        classHint = textValue(stage.classHint or rule.classHint or "", encounter, ability, event),
        duration = stage.duration or rule.duration or 2.5,
        sound = stage.sound or rule.sound or "RaidWarning",
        reason = tostring(rule.precision or "special warning") .. " from combat-log " .. tostring(event and event.subevent or "event"),
        cooldown = stage.cooldown or rule.cooldown or 4,
        minimal = stage.minimal ~= false and rule.minimal ~= false,
        suppressAutoSay = stage.suppressAutoSay ~= false and rule.suppressAutoSay ~= false,
        protectedActionKey = stage.protectedActionKey or rule.protectedActionKey,
        protectedActionKeys = stage.protectedActionKeys or rule.protectedActionKeys,
    }
    if alert.classHint == "" then
        alert.classHint = nil
    end
    local fired = addon:SubmitAlert(alert)
    if fired then
        addon:RecordSpecialWarningEvent(rule, encounter, ability, event, stage, true)
    end
    return fired
end

local function scheduleFollowups(addon, rule, encounter, ability, event)
    if not rule.followups or #rule.followups == 0 or not C_Timer or not C_Timer.After then
        return false
    end
    addon.specialWarningTokens = addon.specialWarningTokens or {}
    local token = {}
    addon.specialWarningTokens[rule.id] = token
    local copiedEvent = copyEvent(event)
    for _, followup in ipairs(rule.followups) do
        local scheduled = followup
        if scheduled.delay and scheduled.delay > 0 then
            C_Timer.After(scheduled.delay, function()
                if addon.specialWarningTokens and addon.specialWarningTokens[rule.id] ~= token then
                    return
                end
                if scheduled.skipIfDead ~= false and isPlayerDeadOrGhost() then
                    return
                end
                submitRuleAlert(addon, rule, encounter, ability, copiedEvent, scheduled)
            end)
        end
    end
    return true
end

function Addon:GetArchimondeTearsInstruction()
    local status = self.GetConsumableStatus and self:GetConsumableStatus("tears_of_the_goddess") or nil
    local calibration = self.GetArchimondeTearsCalibrationSummary and self:GetArchimondeTearsCalibrationSummary() or nil
    if status and status.known then
        if status.count == 0 then
            return "No Tears seen: use Slow Fall, Levitate, or backup."
        end
        if status.ready == false and status.cooldownRemaining and status.cooldownRemaining > 0.5 then
            return "Tears cooldown " .. formatSeconds(status.cooldownRemaining) .. ": use backup."
        end
    end
    return "Press your Tears key/button before landing." .. (calibration and (" " .. calibration .. ".") or "")
end

function Addon:SubmitArchimondeTearsReminder(token, reminder, startedAt)
    if not reminder or self.archimondeAirBurstToken ~= token or isPlayerDeadOrGhost() then
        return false
    end

    local now = currentTime()
    local elapsed = now - (startedAt or now)
    local falling = getPlayerFallingState()
    if falling == false and elapsed > 5.0 then
        return false
    end

    local instruction = self:GetArchimondeTearsInstruction()
    if falling == true then
        instruction = "Falling: " .. instruction
    end

    return self:SubmitAlert({
        id = "archimonde:air_burst:" .. reminder.id,
        encounterId = "archimonde",
        encounterName = "Archimonde",
        abilityId = "air_burst",
        abilityName = "Air Burst",
        spellId = 32014,
        priority = "personal_lethal",
        mainText = reminder.mainText,
        detailText = instruction,
        classHint = "WoW blocks automatic item use in combat; press the item/key yourself.",
        duration = reminder.duration or 1.5,
        sound = "RaidWarning",
        reason = "timed Air Burst fall watcher from combat log",
        cooldown = 0.2,
        minimal = true,
        suppressAutoSay = true,
        protectedActionKey = "tears_of_the_goddess",
    })
end

function Addon:StartArchimondeAirBurstWatcher(encounter, ability, event, rule)
    local now = currentTime()
    if self.archimondeAirBurstActiveUntil and self.archimondeAirBurstActiveUntil > now then
        return true
    end

    local token = {}
    self.archimondeAirBurstToken = token
    self.archimondeAirBurstActiveUntil = now + 7

    local fired = self:SubmitAlert({
        id = "archimonde:air_burst:launch",
        encounterId = encounter.id,
        encounterName = encounter.name,
        abilityId = ability.id,
        abilityName = ability.name,
        spellId = event and event.spellId or 32014,
        priority = "personal_lethal",
        mainText = "Air Burst - get ready",
        detailText = (self.GetArchimondeTearsCalibrationSummary and self:GetArchimondeTearsCalibrationSummary() or "Timed Tears warnings will follow."),
        classHint = "Use the secure Tears button or your keybind; addons cannot auto-use it in combat.",
        duration = 1.35,
        sound = "RaidWarning",
        reason = "Air Burst targeted you in the combat log",
        cooldown = 0.2,
        minimal = true,
        suppressAutoSay = true,
        protectedActionKey = "tears_of_the_goddess",
    })
    if fired and rule then
        self:RecordSpecialWarningEvent(rule, encounter, ability, event, { id = "launch", mainText = "Air Burst - get ready" }, true)
    end

    if C_Timer and C_Timer.After then
        local tearsSchedule = self.GetArchimondeTearsSchedule and self:GetArchimondeTearsSchedule() or archimondeTearsSchedule
        for _, reminder in ipairs(tearsSchedule) do
            local scheduledReminder = reminder
            C_Timer.After(scheduledReminder.delay, function()
                local reminderFired = Addon:SubmitArchimondeTearsReminder(token, scheduledReminder, now)
                if reminderFired and rule then
                    Addon:RecordSpecialWarningEvent(rule, encounter, ability, event, scheduledReminder, true)
                end
            end)
        end
    else
        local tearsSchedule = self.GetArchimondeTearsSchedule and self:GetArchimondeTearsSchedule() or archimondeTearsSchedule
        local fallbackReminder = tearsSchedule[2] or archimondeTearsSchedule[2]
        local reminderFired = self:SubmitArchimondeTearsReminder(token, fallbackReminder, now)
        if reminderFired and rule then
            self:RecordSpecialWarningEvent(rule, encounter, ability, event, fallbackReminder, true)
        end
    end

    return true
end

local customHandlers = {
    archimonde_tears = function(addon, rule, encounter, ability, context, event)
        return addon:StartArchimondeAirBurstWatcher(encounter, ability, event, rule)
    end,
}

function Addon:HandleSpecialMechanicTiming(encounter, ability, context, event)
    if self.GetSetting and self:GetSetting("specialEarlyWarnings") == false then
        return false
    end
    if not encounter or not ability or not event then
        return false
    end

    local rules = buildRulesByKey()[tostring(encounter.id) .. ":" .. tostring(ability.id)]
    if not rules then
        return false
    end

    local handled = false
    for _, rule in ipairs(rules) do
        if ruleMatches(self, rule, encounter, ability, event) then
            local fired = false
            if rule.custom and customHandlers[rule.custom] then
                fired = customHandlers[rule.custom](self, rule, encounter, ability, context, event)
            else
                fired = submitRuleAlert(self, rule, encounter, ability, event, rule)
                if fired and scheduleFollowups(self, rule, encounter, ability, event) then
                    fired = true
                end
            end
            handled = handled or (fired and rule.suppressNormal ~= false)
        end
    end

    return handled
end

function Addon:GetSpecialWarningRows(encounterOrId, limit)
    local encounter = type(encounterOrId) == "table" and encounterOrId or (encounterOrId and self.GetEncounter and self:GetEncounter(encounterOrId) or nil)
    encounter = encounter or (self.GetActiveEncounter and self:GetActiveEncounter()) or nil
    local rows = {}
    table.insert(rows, {
        label = "Special early warnings",
        detail = (self.GetSetting and self:GetSetting("specialEarlyWarnings") == false) and "Disabled in Settings." or "Exact target, sequence, add-control, and area-awareness warnings.",
        state = (self.GetSetting and self:GetSetting("specialEarlyWarnings") == false) and "muted" or "selected",
        routeId = "tools.timers",
        params = encounter and { encounterId = encounter.id } or nil,
    })

    local ruleCount = 0
    if encounter then
        for _, rule in ipairs(specialWarningRules) do
            if rule.encounterId == encounter.id then
                ruleCount = ruleCount + 1
                if ruleCount <= 6 then
                    local ability = self.FindAbilityByAlias and self:FindAbilityByAlias(encounter, rule.abilityId) or nil
                    table.insert(rows, {
                        label = tostring(ability and ability.name or rule.abilityId),
                        detail = tostring(rule.precision or "combat_log") .. " / " .. tostring(rule.detailText or rule.mainText or "early warning"),
                        state = rule.precision == "area_awareness" and "selected" or "expanded",
                        routeId = "boss.guide",
                        params = { encounterId = encounter.id, section = "mechanics", abilityId = rule.abilityId },
                    })
                end
            end
        end
        if ruleCount > 6 then
            table.insert(rows, {
                label = "More warning rules",
                detail = tostring(ruleCount - 6) .. " additional special rule(s) are active for this boss.",
                state = "muted",
                routeId = "tools.timers",
                params = { encounterId = encounter.id },
            })
        end
    end

    local store = self.profile and self.profile.raidMemory and self.profile.raidMemory.specialWarnings or nil
    local addedLogs = 0
    for _, key in ipairs(store and store.order or {}) do
        local row = store.rows and store.rows[key] or nil
        if row and (not encounter or row.encounterId == encounter.id) then
            table.insert(rows, {
                label = "Log: " .. tostring(row.alertText or row.abilityName or row.ruleId),
                detail = tostring(row.precision or "combat_log") .. " / " .. tostring(row.subevent or "event") .. " / target " .. tostring(row.destName or "none"),
                state = row.precision == "area_awareness" and "selected" or "expanded",
                routeId = "tools.timers",
                params = row.encounterId and { encounterId = row.encounterId } or nil,
            })
            addedLogs = addedLogs + 1
            if addedLogs >= 6 then
                break
            end
        end
    end

    if encounter and ruleCount == 0 then
        table.insert(rows, {
            label = "No special rules for this boss",
            detail = "The learned timer system still tracks mapped ability cadence.",
            state = "muted",
            routeId = "tools.timercalibration",
            params = { encounterId = encounter.id, raidId = encounter.raidId },
        })
    end

    limit = limit or 80
    while #rows > limit do
        table.remove(rows)
    end
    return rows
end
