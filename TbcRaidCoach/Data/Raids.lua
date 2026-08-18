local ADDON_NAME, ns = ...
local Addon = TbcRaidCoach

Addon:RegisterRaid({
    id = "karazhan",
    name = "Karazhan",
    shortName = "Kara",
    phase = 1,
    instanceId = 532,
    texture = "Interface\\Icons\\INV_Misc_Key_13",
    homeImage = "Interface\\AddOns\\TbcRaidCoach\\Assets\\Raids\\karazhan",
    description = "Phase 1 10-player raid with assignment checks, personal movement, dispels, and several unique event-style bosses.",
    trash = {
        "Keep crowd control and interrupts assigned; loose trash can punish small raid groups quickly.",
        "Confirm boss-specific jobs before Opera, Netherspite, Nightbane, and Prince.",
        "Use the raid as a learning path: mechanics start simple, then become assignment-heavy late in the tower.",
    },
    consumables = {
        "Healthstone",
        "Super Healing Potion",
        "Protection potions for arcane, fire, or shadow-heavy bosses as assigned",
    },
    wipeCauses = {
        "Players move during Flame Wreath or fail to run from Arcane Explosion.",
        "Netherspite beam rotations are unclear.",
        "Prince infernals or Nightbane air phase adds collapse safe positioning.",
    },
})

Addon:RegisterRaid({
    id = "gruuls_lair",
    name = "Gruul's Lair",
    shortName = "Gruul",
    phase = 1,
    instanceId = 565,
    texture = "Interface\\Icons\\Ability_Warrior_Devastate",
    homeImage = "Interface\\AddOns\\TbcRaidCoach\\Assets\\Raids\\gruuls_lair",
    description = "Phase 1 25-player raid focused on council assignments, interrupts, spread discipline, and scaling tank pressure.",
    trash = {
        "Keep pulls compact and assign interrupts before engaging ogre packs.",
        "Review Maulgar add assignments before the pull; the encounter starts at full complexity.",
        "For Gruul, remind players that Shatter spacing matters more than uptime.",
    },
    consumables = {
        "Healthstone",
        "Super Healing Potion",
        "Fire protection tools for Krosh or Maulgar assignments if needed",
    },
    wipeCauses = {
        "Maulgar add tanks or interrupts are not assigned clearly.",
        "Melee stay in Whirlwind.",
        "Players stack too close before Shatter.",
    },
})

Addon:RegisterRaid({
    id = "magtheridons_lair",
    name = "Magtheridon's Lair",
    shortName = "Mag",
    phase = 1,
    instanceId = 544,
    texture = "Interface\\Icons\\Spell_Shadow_DemonForm",
    homeImage = "Interface\\AddOns\\TbcRaidCoach\\Assets\\Raids\\magtheridons_lair",
    description = "Phase 1 25-player raid built around channeler control, interrupts, cube rotations, and phase three movement.",
    trash = {
        "There is no long trash route; spend setup time on channeler tanks and cube assignments.",
        "Confirm cube clicker backups before pulling.",
        "Interrupt and control Hellfire Channelers cleanly before Magtheridon releases.",
    },
    consumables = {
        "Healthstone",
        "Super Healing Potion",
        "Major Fire Protection Potion for channeler and infernal pressure",
    },
    wipeCauses = {
        "Dark Mending casts are not interrupted.",
        "Cube clickers miss Blast Nova assignments.",
        "Phase three debris forces movement while cube positions are unclear.",
    },
})

Addon:RegisterRaid({
    id = "mount_hyjal",
    name = "Mount Hyjal",
    shortName = "Hyjal",
    phase = 3,
    instanceId = 534,
    instanceAliases = { "Hyjal Summit", "The Battle for Mount Hyjal", "Caverns of Time: Hyjal Summit" },
    texture = "Interface\\Icons\\Spell_Frost_ChillingBlast",
    homeImage = "Interface\\AddOns\\TbcRaidCoach\\Assets\\Raids\\mount_hyjal",
    description = "Wave pressure, personal ground danger, fear handling, and boss-specific survival checks.",
    trash = {
        "Control the wave, do not chase loose mobs through healer range.",
        "Call abominations and banshees early; cleanse or decurse assigned targets.",
        "Drink and rebuff quickly between waves.",
    },
    consumables = {
        "Healthstone",
        "Super Healing Potion",
        "Protection potions for fire or shadow-heavy assignments",
    },
    wipeCauses = {
        "Players stand in Death and Decay or Rain of Fire.",
        "Infernal or Doom targets run through the raid.",
        "Air Burst victims miss Tears of the Goddess on Archimonde.",
    },
})

Addon:RegisterRaid({
    id = "black_temple",
    name = "Black Temple",
    shortName = "BT",
    phase = 3,
    instanceId = 564,
    texture = "Interface\\Icons\\Spell_Shadow_ShadowBolt",
    homeImage = "Interface\\AddOns\\TbcRaidCoach\\Assets\\Raids\\black_temple",
    description = "Phase 3 raid with punishing personal mechanics, assignments, shadow damage, and add control.",
    trash = {
        "Respect pulls with casters and demons; interrupts and crowd control prevent healer overload.",
        "Mother Shahraz trash and council trash punish loose positioning.",
        "Keep soulstones, healthstones, and resistance gear ready before the next boss.",
    },
    consumables = {
        "Healthstone",
        "Super Healing Potion",
        "Major Shadow Protection Potion for Mother Shahraz",
        "Fire resistance and protection tools for Illidan assignments",
    },
    wipeCauses = {
        "Fatal Attraction targets return too early.",
        "Teron ghosts are not controlled quickly.",
        "Illidan phase assignments are unclear.",
    },
})

Addon:RegisterRaid({
    id = "serpentshrine_cavern",
    name = "Serpentshrine Cavern",
    shortName = "SSC",
    phase = 2,
    instanceId = 548,
    texture = "Interface\\Icons\\Spell_Frost_SummonWaterElemental",
    homeImage = "Interface\\AddOns\\TbcRaidCoach\\Assets\\Raids\\serpentshrine_cavern",
    description = "Phase 2 raid with resist swaps, add control, personal movement, and Vashj core assignments.",
    trash = {
        "Keep crowd control and interrupts assigned; loose casters punish healers.",
        "Respect patrols and water pulls; avoid starting boss trash while rebuffs are incomplete.",
        "Confirm resist tanks and Vashj core runners before moving deeper.",
    },
    consumables = {
        "Healthstone",
        "Super Healing Potion",
        "Major Frost Protection Potion for Hydross frost exposure",
        "Major Nature Protection Potion for Hydross poison exposure",
    },
    wipeCauses = {
        "Hydross transitions happen with the wrong resist tank ready.",
        "Lurker Spout or Whirl catches players who do not move.",
        "Vashj phase two assignments collapse around cores, striders, or tainted elementals.",
    },
})

Addon:RegisterRaid({
    id = "tempest_keep",
    name = "Tempest Keep",
    shortName = "TK",
    phase = 2,
    instanceId = 550,
    instanceAliases = { "The Eye", "TK", "Tempest Keep: The Eye" },
    texture = "Interface\\Icons\\Spell_Arcane_Arcane04",
    homeImage = "Interface\\AddOns\\TbcRaidCoach\\Assets\\Raids\\tempest_keep",
    description = "Phase 2 raid centered on movement checks, add control, weapon/advisor assignments, and Kael'thas phase discipline.",
    trash = {
        "Assign interrupts and dispels for blood elves before pulls begin.",
        "Keep phoenix, weapon, and advisor target calls clear on Kael trash and boss prep.",
        "Rebuff and confirm assigned tanks before crossing into boss rooms.",
    },
    consumables = {
        "Healthstone",
        "Super Healing Potion",
        "Major Fire Protection Potion for Al'ar and Kael'thas danger windows",
        "Major Arcane Protection Potion for Solarian and Void Reaver exposure",
    },
    wipeCauses = {
        "Players fail to move from Arcane Orb, Wrath, Flame Patch, or Flamestrike.",
        "Kael'thas weapons or advisors are uncontrolled.",
        "Shock Barrier, Pyroblast, phoenix eggs, or Mind Control are handled late.",
    },
})

Addon:RegisterRaid({
    id = "zulaman",
    name = "Zul'Aman",
    shortName = "ZA",
    phase = 4,
    instanceId = 568,
    texture = "Interface\\Icons\\INV_Misc_Bone_TaurenSkull_01",
    homeImage = "Interface\\AddOns\\TbcRaidCoach\\Assets\\Raids\\zulaman",
    description = "Phase 4 10-player raid with timed-route pressure, fast personal movement checks, dispels, interrupts, and boss-specific add control.",
    trash = {
        "Keep the timed route moving without skipping assignment calls for each animal avatar.",
        "Assign dispels and interrupts before Halazzi, Malacrass, and Zul'jin.",
        "Call patrols and scout packs early; the timer is lost through messy recovery more than cautious pulls.",
    },
    consumables = {
        "Healthstone",
        "Super Healing Potion",
        "Protection potions for nature, fire, or shadow-heavy assignments as needed",
    },
    wipeCauses = {
        "Akil'zon storm stack or Jan'alai bomb movement is late.",
        "Halazzi totems, Malacrass interrupts, or Zul'jin paralysis dispels are missed.",
        "Timed run speed causes unclear pull recovery or boss assignments.",
    },
})

Addon:RegisterRaid({
    id = "sunwell_plateau",
    name = "Sunwell Plateau",
    shortName = "SWP",
    phase = 5,
    instanceId = 580,
    texture = "Interface\\Icons\\Spell_Holy_Sunwell",
    homeImage = "Interface\\AddOns\\TbcRaidCoach\\Assets\\Raids\\sunwell_plateau",
    description = "Phase 5 25-player raid with strict assignment execution, heavy raid damage, portal and add rotations, and lethal late-tier movement checks.",
    trash = {
        "Assign crowd control, interrupts, dispels, and kill marks before each pack; trash pressure is raid-level content.",
        "Confirm Sunwell-specific consumables and drums before boss pulls.",
        "Treat every recovery as a raid cooldown reset check before moving forward.",
    },
    consumables = {
        "Healthstone",
        "Super Healing Potion",
        "Major Fire Protection Potion for Brutallus, Twins, and Kil'jaeden pressure",
        "Major Shadow Protection Potion for Twins, M'uru, and Kil'jaeden pressure",
        "Major Arcane Protection Potion for Kalecgos exposure if assigned",
    },
    wipeCauses = {
        "Kalecgos portal groups, Brutallus Burn movement, or Felmyst flight calls are unclear.",
        "Twins debuffs and M'uru add waves overwhelm healers or assignments.",
        "Kil'jaeden Darkness shields, orb control, Fire Bloom, or Armageddon movement fail late.",
    },
})
