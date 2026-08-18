local ADDON_NAME, ns = ...
local Addon = TbcRaidCoach

Addon.AssignmentTemplates = {
    moroes = {
        {
            id = "guest_control",
            name = "Guest Control",
            slots = {
                { encounterRole = "Special", position = "Skull guest", customText = "First kill target and interrupt focus" },
                { encounterRole = "Special", position = "CC 1", customText = "Maintain crowd control on assigned guest" },
                { encounterRole = "Special", position = "CC 2", customText = "Maintain backup crowd control on assigned guest" },
                { encounterRole = "Interrupt", position = "Healer guest", customText = "Interrupt Holy Light or Greater Heal", assignmentType = "interrupt" },
            },
        },
    },
    opera_event = {
        {
            id = "opera_variant_jobs",
            name = "Opera Variant Jobs",
            slots = {
                { encounterRole = "Assigned Bait", position = "Wolf kite", customText = "Run wide if Little Red Riding Hood targets you" },
                { encounterRole = "Interrupt", position = "Julianne", customText = "Interrupt Julianne heals", assignmentType = "interrupt" },
                { encounterRole = "Special", position = "Oz kill order", customText = "Follow active Oz add kill/control order" },
            },
        },
    },
    shade_of_aran = {
        {
            id = "elemental_control",
            name = "Elemental Control",
            slots = {
                { encounterRole = "Interrupt", position = "Aran kick 1", customText = "Interrupt assigned casts when safe", assignmentType = "interrupt" },
                { encounterRole = "Interrupt", position = "Aran kick 2", customText = "Backup interrupt for assigned casts", assignmentType = "interrupt" },
                { encounterRole = "Special", position = "Elementals", customText = "Control and kill Water Elementals" },
            },
        },
    },
    netherspite = {
        {
            id = "beam_rotation",
            name = "Beam Rotation",
            slots = {
                { encounterRole = "Special Tank", position = "Red beam 1", customText = "First red beam soak" },
                { encounterRole = "Special Tank", position = "Red beam 2", customText = "Second red beam soak" },
                { encounterRole = "Special", position = "Green beam", customText = "Green beam rotation" },
                { encounterRole = "Special", position = "Blue beam", customText = "Blue beam rotation" },
            },
        },
    },
    nightbane = {
        {
            id = "air_phase_jobs",
            name = "Air Phase Jobs",
            slots = {
                { encounterRole = "Special", position = "Skeleton control", customText = "Control and kill Rain of Bones skeletons" },
                { encounterRole = "Raid Healer", position = "Smoking Blast", customText = "Cover Smoking Blast targets" },
                { encounterRole = "Special", position = "Fear break", customText = "Use assigned fear tools for ground phase" },
            },
        },
    },
    high_king_maulgar = {
        {
            id = "council_assignments",
            name = "Council Assignments",
            slots = {
                { encounterRole = "Main Tank", position = "Maulgar", customText = "Tank High King Maulgar" },
                { encounterRole = "Special Tank", position = "Krosh", customText = "Mage tank Krosh Firehand" },
                { encounterRole = "Special Tank", position = "Olm", customText = "Control and tank Olm the Summoner" },
                { encounterRole = "Special Tank", position = "Kiggler", customText = "Tank or kite Kiggler the Crazed" },
                { encounterRole = "Interrupt", position = "Blindeye", customText = "Interrupt Blindeye heals", assignmentType = "interrupt" },
            },
        },
    },
    gruul = {
        {
            id = "spread_groups",
            name = "Shatter Spread",
            slots = {
                { encounterRole = "Assigned Bait", position = "North", customText = "Spread north after Ground Slam" },
                { encounterRole = "Assigned Bait", position = "East", customText = "Spread east after Ground Slam" },
                { encounterRole = "Assigned Bait", position = "West", customText = "Spread west after Ground Slam" },
            },
        },
    },
    magtheridon = {
        {
            id = "cube_rotation",
            name = "Cube Rotation",
            slots = {
                { encounterRole = "Special", position = "Cube 1", customText = "Click cube on assigned Blast Nova" },
                { encounterRole = "Special", position = "Cube 2", customText = "Click cube on assigned Blast Nova" },
                { encounterRole = "Special", position = "Cube 3", customText = "Click cube on assigned Blast Nova" },
                { encounterRole = "Special", position = "Cube 4", customText = "Click cube on assigned Blast Nova" },
                { encounterRole = "Special", position = "Cube 5", customText = "Click cube on assigned Blast Nova" },
                { encounterRole = "Interrupt", position = "Channeler", customText = "Interrupt Dark Mending", assignmentType = "interrupt" },
            },
        },
    },
    akilzon = {
        {
            id = "storm_stack",
            name = "Storm Stack",
            slots = {
                { encounterRole = "Special", position = "Storm stack", customText = "Call and collapse under Electrical Storm target" },
                { encounterRole = "Raid Healer", position = "Storm healing", customText = "Cover storm stack and recovery damage" },
            },
        },
    },
    janalai = {
        {
            id = "hatcher_control",
            name = "Hatcher Control",
            slots = {
                { encounterRole = "Special", position = "Left eggs", customText = "Control left-side hatchers and dragonhawks" },
                { encounterRole = "Special", position = "Right eggs", customText = "Control right-side hatchers and dragonhawks" },
                { encounterRole = "Assigned Bait", position = "Bomb spread", customText = "Lead movement during Fire Bombs" },
            },
        },
    },
    halazzi = {
        {
            id = "spirit_jobs",
            name = "Spirit and Totems",
            slots = {
                { encounterRole = "Interrupt", position = "Flame Shock", customText = "Dispel Flame Shock quickly", assignmentType = "dispel" },
                { encounterRole = "Special", position = "Totem swap", customText = "Kill lightning totems immediately" },
                { encounterRole = "Raid Healer", position = "Split healing", customText = "Cover tank and raid during spirit splits" },
            },
        },
    },
    hex_lord_malacrass = {
        {
            id = "interrupt_and_cleanses",
            name = "Interrupts and Cleanses",
            slots = {
                { encounterRole = "Interrupt", position = "Heal kick 1", customText = "Interrupt Healing Wave, Holy Light, or Flash Heal", assignmentType = "interrupt" },
                { encounterRole = "Interrupt", position = "Heal kick 2", customText = "Backup interrupt for copied healer spells", assignmentType = "interrupt" },
                { encounterRole = "Special", position = "Totem swap", customText = "Kill copied totems immediately" },
            },
        },
    },
    zuljin = {
        {
            id = "phase_clears",
            name = "Phase Clears",
            slots = {
                { encounterRole = "Interrupt", position = "Paralysis dispel", customText = "Dispel Creeping Paralysis before stun", assignmentType = "dispel" },
                { encounterRole = "Assigned Bait", position = "Claw Rage spread", customText = "Keep raid spread during Lynx phase" },
                { encounterRole = "Raid Healer", position = "Eagle phase", customText = "Cover movement damage while players stop casting as needed" },
            },
        },
    },
    kalecgos = {
        {
            id = "portal_rotation",
            name = "Portal Rotation",
            slots = {
                { encounterRole = "Special", position = "Portal group 1", customText = "Enter first Spectral Realm portal group" },
                { encounterRole = "Special", position = "Portal group 2", customText = "Enter second Spectral Realm portal group" },
                { encounterRole = "Special Tank", position = "Realm tank", customText = "Cover Sathrovarr tank duty inside realm" },
                { encounterRole = "Raid Healer", position = "Realm healing", customText = "Cover separated realm group" },
            },
        },
    },
    brutallus = {
        {
            id = "burn_and_slash",
            name = "Burn and Slash",
            slots = {
                { encounterRole = "Assigned Bait", position = "Burn lane", customText = "Move Burn away without crossing Meteor Slash groups" },
                { encounterRole = "Special Tank", position = "Slash tank 1", customText = "Lead Meteor Slash stack rotation" },
                { encounterRole = "Special Tank", position = "Slash tank 2", customText = "Taunt and stabilize after Stomp" },
            },
        },
    },
    felmyst = {
        {
            id = "flight_and_vapor",
            name = "Flight and Vapor",
            slots = {
                { encounterRole = "Assigned Bait", position = "Vapor kite", customText = "Lead Demonic Vapor safely during air phase" },
                { encounterRole = "Special", position = "Breath caller", customText = "Call Fog Breath lane and safe movement" },
                { encounterRole = "Raid Healer", position = "Encapsulate", customText = "Cover Encapsulate target and nearby raid damage" },
            },
        },
    },
    eredar_twins = {
        {
            id = "debuff_lanes",
            name = "Debuff Lanes",
            slots = {
                { encounterRole = "Assigned Bait", position = "Conflagration", customText = "Move Conflagration away from stack" },
                { encounterRole = "Assigned Bait", position = "Shadow Nova", customText = "Move Shadow Nova safely if targeted" },
                { encounterRole = "Interrupt", position = "Pyrogenics", customText = "Purge or dispel Pyrogenics from Alythess", assignmentType = "dispel" },
            },
        },
    },
    muru = {
        {
            id = "wave_assignments",
            name = "Wave Assignments",
            slots = {
                { encounterRole = "Special Tank", position = "Left humanoids", customText = "Pick up and control left-side humanoid waves" },
                { encounterRole = "Special Tank", position = "Right humanoids", customText = "Pick up and control right-side humanoid waves" },
                { encounterRole = "Special Tank", position = "Void Sentinel", customText = "Tank Void Sentinel and position spawned voids" },
                { encounterRole = "Special", position = "Dark Fiends", customText = "Kill or control Dark Fiends immediately" },
                { encounterRole = "Interrupt", position = "Add interrupts", customText = "Interrupt dangerous add casts during Darkness windows", assignmentType = "interrupt" },
                { encounterRole = "Raid Healer", position = "Darkness overlap", customText = "Cover Darkness plus wave damage overlap" },
                { encounterRole = "Assigned Bait", position = "Black Holes", customText = "Call safe movement in Entropius phase" },
            },
        },
    },
    kiljaeden = {
        {
            id = "dragon_orbs_and_shields",
            name = "Orbs and Shields",
            slots = {
                { encounterRole = "Special", position = "Dragon controller", customText = "Use blue orb and shield Darkness calls" },
                { encounterRole = "Assigned Bait", position = "Fire Bloom", customText = "Spread Fire Bloom away from the raid" },
                { encounterRole = "Assigned Bait", position = "Armageddon", customText = "Move out of Armageddon impact immediately" },
            },
        },
    },
    hydross = {
        {
            id = "resist_tanks",
            name = "Resist Tank Swap",
            slots = {
                { encounterRole = "Special Tank", position = "Frost tank", customText = "Tank Hydross in frost phase" },
                { encounterRole = "Special Tank", position = "Nature tank", customText = "Tank Hydross in nature phase" },
                { encounterRole = "Raid Healer", position = "Transition healing", customText = "Cover tanks during phase transitions" },
            },
        },
    },
    vashj = {
        {
            id = "phase_two_jobs",
            name = "Phase Two Jobs",
            slots = {
                { encounterRole = "Kiter", position = "Strider", customText = "Kite Coilfang Strider in phase two" },
                { encounterRole = "Special", position = "Strider slow", customText = "Keep slows on the Strider without pulling threat" },
                { encounterRole = "Main Tank", position = "Naga", customText = "Pick up Coilfang Elite/Naga adds" },
                { encounterRole = "Special", position = "Core runner north", customText = "Loot and pass Tainted Core toward north generator" },
                { encounterRole = "Special", position = "Core runner east", customText = "Loot and pass Tainted Core toward east generator" },
                { encounterRole = "Special", position = "Core runner south", customText = "Loot and pass Tainted Core toward south generator" },
                { encounterRole = "Special", position = "Core runner west", customText = "Loot and pass Tainted Core toward west generator" },
                { encounterRole = "Raid Healer", position = "Poison cleanup", customText = "Cover poison and add damage during generator phase" },
            },
        },
    },
    solarian = {
        {
            id = "domination_interrupts",
            name = "Priest Interrupts",
            slots = {
                { encounterRole = "Interrupt", position = "Priest kick 1", customText = "Interrupt Domination first", assignmentType = "interrupt" },
                { encounterRole = "Interrupt", position = "Priest kick 2", customText = "Interrupt Domination second", assignmentType = "interrupt" },
            },
        },
    },
    kaelthas = {
        {
            id = "kael_phase_jobs",
            name = "Weapons and Advisors",
            slots = {
                { encounterRole = "Assigned Bait", position = "Thaladred kite", customText = "Kite Gaze without dragging Thaladred through the raid" },
                { encounterRole = "Special Tank", position = "Sanguinar", customText = "Tank Sanguinar and manage fear recovery" },
                { encounterRole = "Special Tank", position = "Capernian warlock", customText = "Warlock tank Capernian at planned range" },
                { encounterRole = "Special Tank", position = "Telonicus", customText = "Tank Telonicus at resurrection position" },
                { encounterRole = "Special", position = "Devastation", customText = "Tank/control Devastation away from raid Whirlwind" },
                { encounterRole = "Special", position = "Cosmic Infuser", customText = "Kill mace early and assign healer pickup" },
                { encounterRole = "Special", position = "Staff", customText = "Assign staff pickup for disorient immunity" },
                { encounterRole = "Interrupt", position = "Shield/Pyro", customText = "Break Shock Barrier and interrupt Pyroblast", assignmentType = "interrupt" },
                { encounterRole = "Special", position = "Phoenix egg", customText = "Swap to phoenix egg immediately" },
                { encounterRole = "Special", position = "Mind Control", customText = "Use non-lethal CC on Mind Controlled players" },
            },
        },
    },
    fathomlord_karathress = {
        {
            id = "guard_kill_plan",
            name = "Guard Kill Plan",
            slots = {
                { encounterRole = "Main Tank", position = "Karathress", customText = "Hold Karathress and call stop damage before guards die" },
                { encounterRole = "Special Tank", position = "Tidalvess", customText = "Tank Tidalvess and call Spitfire Totem" },
                { encounterRole = "Special Tank", position = "Sharkkis", customText = "Tank Sharkkis and pet safely" },
                { encounterRole = "Special Tank", position = "Caribdis", customText = "Tank or control Caribdis away from healer line" },
                { encounterRole = "Interrupt", position = "Caribdis heals", customText = "Interrupt Healing Wave and Cyclone coverage", assignmentType = "interrupt" },
                { encounterRole = "Special", position = "Spitfire Totem", customText = "Swap instantly to Spitfire Totem" },
                { encounterRole = "Raid Healer", position = "Guard tanks", customText = "Dedicated guard-tank healing during inherited-power overlaps" },
            },
        },
    },
    mother_shahraz = {
        {
            id = "fatal_spread",
            name = "Fatal Attraction Spread",
            slots = {
                { encounterRole = "Assigned Bait", position = "Left spread", customText = "Spread left on Fatal Attraction" },
                { encounterRole = "Assigned Bait", position = "Right spread", customText = "Spread right on Fatal Attraction" },
                { encounterRole = "Assigned Bait", position = "Back spread", customText = "Spread back on Fatal Attraction" },
            },
        },
    },
    teron_gorefiend = {
        {
            id = "ghost_ready",
            name = "Ghost Ready",
            slots = {
                { encounterRole = "Special", position = "Ghost spot", customText = "Practice ghost constructs before pull" },
            },
        },
    },
    reliquary_of_souls = {
        {
            id = "interrupt_order",
            name = "Interrupt Order",
            slots = {
                { encounterRole = "Interrupt", position = "Kick 1", customText = "Spirit Shock interrupt 1", assignmentType = "interrupt" },
                { encounterRole = "Interrupt", position = "Kick 2", customText = "Spirit Shock interrupt 2", assignmentType = "interrupt" },
                { encounterRole = "Interrupt", position = "Kick 3", customText = "Spirit Shock interrupt 3", assignmentType = "interrupt" },
            },
        },
    },
    illidari_council = {
        {
            id = "council_interrupts",
            name = "Council Control Plan",
            slots = {
                { encounterRole = "Special Tank", position = "Gathios", customText = "Tank Gathios and call Consecration movement" },
                { encounterRole = "Special Tank", position = "Veras", customText = "Pick up Veras after vanish and stabilize poison pressure" },
                { encounterRole = "Raid Healer", position = "Poison/DoT coverage", customText = "Cover Deadly Poison and raid damage overlaps" },
                { encounterRole = "Interrupt", position = "CoH 1", customText = "Circle of Healing interrupt 1", assignmentType = "interrupt" },
                { encounterRole = "Interrupt", position = "CoH 2", customText = "Circle of Healing interrupt 2", assignmentType = "interrupt" },
                { encounterRole = "Interrupt", position = "CoH 3", customText = "Circle of Healing interrupt 3", assignmentType = "interrupt" },
                { encounterRole = "Interrupt", position = "Divine Wrath", customText = "Interrupt or stop casts during Divine Wrath danger windows", assignmentType = "interrupt" },
            },
        },
    },
    gurtogg_bloodboil = {
        {
            id = "bloodboil_groups",
            name = "Bloodboil Groups",
            slots = {
                { encounterRole = "Soaker", position = "Group 1", customText = "Bloodboil soak group 1" },
                { encounterRole = "Soaker", position = "Group 2", customText = "Bloodboil soak group 2" },
                { encounterRole = "Soaker", position = "Group 3", customText = "Bloodboil soak group 3" },
            },
        },
    },
    illidan = {
        {
            id = "phase_assignments",
            name = "Phase Assignments",
            slots = {
                { encounterRole = "Main Tank", position = "Illidan", customText = "Tank Illidan and call phase transitions" },
                { encounterRole = "Special Tank", position = "Warlock tank", customText = "Demon phase tank assignment" },
                { encounterRole = "Special Tank", position = "Flame left", customText = "Left Flame of Azzinoth tank" },
                { encounterRole = "Special Tank", position = "Flame right", customText = "Right Flame of Azzinoth tank" },
                { encounterRole = "Raid Healer", position = "Flame tanks", customText = "Dedicated Flame tank healing during Eye Beam movement" },
                { encounterRole = "Assigned Bait", position = "Shadowfiends", customText = "Call and kill Shadowfiends immediately" },
                { encounterRole = "Special", position = "Trap trigger", customText = "Coordinate Maiev trap timing for demon phase" },
            },
        },
    },
}

function Addon:GetAssignmentTemplates(encounterId)
    return self.AssignmentTemplates and self.AssignmentTemplates[encounterId] or {}
end
