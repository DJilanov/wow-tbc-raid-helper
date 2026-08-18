local ADDON_NAME, ns = ...
local Addon = TbcRaidCoach

Addon.TestScenarios = {
    mother_fatal = { encounterId = "mother_shahraz", abilityId = "fatal_attraction" },
    archimonde_airburst = { encounterId = "archimonde", abilityId = "air_burst" },
    archimonde_doomfire = { encounterId = "archimonde", abilityId = "doomfire" },
    teron_ghost = { encounterId = "teron_gorefiend", abilityId = "shadow_of_death" },
    illidan_demonphase = { encounterId = "illidan", abilityId = "shadow_demon" },
    bloodboil_felrage = { encounterId = "gurtogg_bloodboil", abilityId = "fel_rage" },
    hydross_tomb = { encounterId = "hydross", abilityId = "water_tomb" },
    lurker_spout = { encounterId = "lurker_below", abilityId = "spout" },
    vashj_charge = { encounterId = "vashj", abilityId = "static_charge" },
    solarian_wrath = { encounterId = "solarian", abilityId = "wrath" },
    kael_pyro = { encounterId = "kaelthas", abilityId = "shock_barrier" },
}

function Addon:RunNamedTestScenario(name)
    local key = self.Utils.NormalizeKey(name)
    local scenario = self.TestScenarios[key]
    if not scenario then
        self:Print("Unknown scenario. Try mother_fatal, archimonde_airburst, lurker_spout, vashj_charge, kael_pyro.")
        return false
    end
    return self:TriggerAbility(scenario.encounterId, scenario.abilityId)
end
