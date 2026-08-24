local ADDON_NAME, ns = ...
local Addon = TbcRaidCoach

local function now()
    if GetServerTime then
        return GetServerTime()
    end
    return math.floor(GetTime and GetTime() or 0)
end

local function copyParams(params)
    local copy = {}
    for key, value in pairs(params or {}) do
        copy[key] = value
    end
    return copy
end

local function routeKey(routeId, params)
    local keys = {}
    for key in pairs(params or {}) do
        table.insert(keys, tostring(key))
    end
    table.sort(keys)

    local parts = { tostring(routeId or "") }
    for _, key in ipairs(keys) do
        table.insert(parts, key .. "=" .. tostring(params[key]))
    end
    return table.concat(parts, "|")
end

local function removeListValue(list, value)
    for index = #(list or {}), 1, -1 do
        if list[index] == value then
            table.remove(list, index)
        end
    end
end

local function removeRecentRoute(list, key)
    for index = #(list or {}), 1, -1 do
        local row = list[index]
        if row and row.key == key then
            table.remove(list, index)
        end
    end
end

local function ensureProductivity(addon)
    addon.profile = addon.profile or {}
    addon.profile.productivity = addon.profile.productivity or {}
    local data = addon.profile.productivity
    data.routeFavorites = data.routeFavorites or {}
    data.routeFavoriteOrder = data.routeFavoriteOrder or {}
    data.recentRoutes = data.recentRoutes or {}
    data.raidNightLock = data.raidNightLock or { enabled = false, routes = {} }
    data.raidNightLock.routes = data.raidNightLock.routes or {}
    data.commandFavorites = data.commandFavorites or { slots = {} }
    data.commandFavorites.slots = data.commandFavorites.slots or {}
    data.autoOpenLootDecision = data.autoOpenLootDecision or { enabled = true, lastOpenedKey = nil, lastOpenedAt = nil, userConfigured = false }
    if data.autoOpenLootDecision.userConfigured == nil and data.autoOpenLootDecision.enabled == false and not data.autoOpenLootDecision.lastOpenedKey and not data.autoOpenLootDecision.lastOpenedAt then
        data.autoOpenLootDecision.enabled = true
        data.autoOpenLootDecision.userConfigured = false
    end
    data.roleHomeMode = data.roleHomeMode or "auto"
    data.syncV3PrivacyLevel = data.syncV3PrivacyLevel or "private"
    return data
end

local function formatDate(timestamp)
    timestamp = tonumber(timestamp)
    if not timestamp then
        return "unknown"
    end
    if date then
        return date("%Y-%m-%d %H:%M", timestamp)
    end
    return tostring(timestamp)
end

local function formatPercent(value)
    value = tonumber(value)
    if not value then
        return "unknown"
    end
    return string.format("%.2f%%", value)
end

local function shortName(value)
    value = tostring(value or "")
    return value:match("^([^-]+)") or value
end

local function firstSourceForEncounter(addon, itemId, encounterId)
    local intel = addon.lootByItemId and addon.lootByItemId[itemId] or nil
    if not intel then
        return nil
    end
    for _, source in ipairs(intel.sources or {}) do
        if source.encounterId == encounterId then
            return source
        end
    end
    return nil
end

function Addon:GetRouteDescriptor(routeId, params)
    params = params or {}
    if routeId == "home" then
        return "Today", "Current raid context, next actions, alerts, loot, and latest history."
    elseif routeId == "live.dashboard" then
        return "Live Raid", "Current raid, roster warnings, prep, and recent loot."
    elseif routeId == "raids.home" then
        return "Raid Encyclopedia", "Browse all raid guides."
    elseif routeId == "raid.detail" then
        local raid = self.raids and self.raids[params.raidId]
        return raid and raid.name or tostring(params.raidId or "Raid"), "Raid overview."
    elseif routeId == "boss.guide" then
        local encounter = self.GetEncounter and self:GetEncounter(params.encounterId) or nil
        return encounter and encounter.name or tostring(params.encounterId or "Boss"), "Boss guide / " .. tostring(params.section or "overview") .. "."
    elseif routeId == "memory.home" then
        return "Raid Memory", "Roster, loot, and local player history."
    elseif routeId == "memory.intel" then
        return "Raid Intel", "Roster comparison, reliability, fairness, and farm stats."
    elseif routeId == "memory.sessions" then
        return "Recorded Raids", "Raid clears, tries, duration, and loot."
    elseif routeId == "memory.raidrosters" then
        local session = params.sessionId and self.GetRaidMemorySession and self:GetRaidMemorySession(params.sessionId) or nil
        return session and ("Roster: " .. tostring(session.instanceName or "Raid")) or "Raid Rosters", "Pick a recorded raid, then inspect its saved roster."
    elseif routeId == "memory.players" then
        return "Players", "Raid Memory player index."
    elseif routeId == "memory.player" then
        return shortName(params.playerName or params.player or "Player"), "Player profile."
    elseif routeId == "memory.loot" then
        local intel = params.itemId and self.lootByItemId and self.lootByItemId[tonumber(params.itemId)] or nil
        return intel and intel.name or "Loot", "Loot sources, expected rate, actual rate, and owners."
    elseif routeId == "memory.wishlist" then
        return "Wishlist", "Soft reserves and wanted loot."
    elseif routeId == "memory.council" then
        return "Loot Council", "Raid loot board with wishes, winners, and RNG."
    elseif routeId == "memory.warnings" then
        return "Player Warnings", "Current raid warning list from local tags/history."
    elseif routeId == "memory.attendance" then
        return "Attendance", "Raid calendar and player attendance matrix."
    elseif routeId == "memory.export" then
        return "Reports", "Raid report export formats."
    elseif routeId == "memory.wipereport" then
        local encounter = self.GetEncounter and self:GetEncounter(params.encounterId) or nil
        return encounter and (encounter.name .. " Wipe Report") or "Wipe Report", "Recorded raid wipe cause, death order, damage, and next-pull fixes."
    elseif routeId == "memory.pullreport" then
        local encounter = self.GetEncounter and self:GetEncounter(params.encounterId) or nil
        return encounter and (encounter.name .. " Pull Report") or "Pull Report", "Recorded boss pull analytics with result, tank damage, mitigation, crushes, DPS, HPS, and loot."
    elseif routeId == "tools.home" then
        return "Tools", "Addon tools and raid-lead workflows."
    elseif routeId == "tools.palette" then
        return "Command Palette", "One-screen command and navigation launcher."
    elseif routeId == "tools.quality" then
        return "Data Quality", "Boss data gaps and validation priorities."
    elseif routeId == "tools.compare" then
        return "Compare", "Raid and boss comparison."
    elseif routeId == "tools.personalprep" then
        return "Personal Prep", "Character readiness and gear snapshot checks."
    elseif routeId == "tools.timeline" then
        local encounter = self.GetEncounter and self:GetEncounter(params.encounterId) or nil
        return encounter and (encounter.name .. " Timeline") or "Timeline", "Raid-lead pull timeline."
    elseif routeId == "tools.pullreplay" then
        local encounter = self.GetEncounter and self:GetEncounter(params.encounterId) or nil
        return encounter and (encounter.name .. " Replay") or "Pull Replay", "Recent pull damage, deaths, and summary rows."
    elseif routeId == "tools.assignsuggest" then
        local encounter = self.GetEncounter and self:GetEncounter(params.encounterId) or nil
        return encounter and (encounter.name .. " Assignments") or "Assignment Suggestions", "Missing setup coverage and template suggestions."
    elseif routeId == "tools.assignmentdiff" then
        local encounter = self.GetEncounter and self:GetEncounter(params.encounterId) or nil
        return encounter and (encounter.name .. " Assignment Diff") or "Smart Assignment Diff", "Template/current assignment comparison."
    elseif routeId == "tools.readiness" then
        local encounter = self.GetEncounter and self:GetEncounter(params.encounterId) or nil
        return encounter and (encounter.name .. " Readiness") or "Raid Readiness", "One score for comp, assignments, consumables, warnings, timers, and guide confidence."
    elseif routeId == "tools.commandmode" then
        return "Raid Command Mode", "Officer command screen for current boss, risk, timers, loot, and next actions."
    elseif routeId == "tools.commander" then
        return "Between-Pull Commander", "After wipe/kill next actions, readiness gaps, and raid-lead fixes."
    elseif routeId == "tools.announcer" then
        return "Officer Announce", "Raid chat scripts for pull plan, assignments, loot, and post-raid review."
    elseif routeId == "tools.comp" then
        local encounter = self.GetEncounter and self:GetEncounter(params.encounterId) or nil
        return encounter and (encounter.name .. " Comp") or "Raid Comp Analyzer", "Current roster utility and boss requirement coverage."
    elseif routeId == "tools.autofill" then
        local encounter = self.GetEncounter and self:GetEncounter(params.encounterId) or nil
        return encounter and (encounter.name .. " Autofill") or "Assignment Autofill", "Draft boss assignments from roster and templates."
    elseif routeId == "tools.raidplan" then
        local raid = self.raids and self.raids[params.raidId]
        return raid and (raid.name .. " Plan") or "Raid Night Plan", "Tonight's raid order and officer note."
    elseif routeId == "tools.heatmap" then
        return "Mistake Heatmap", "Repeated death and damage patterns from pull history."
    elseif routeId == "tools.lootpriority" then
        local intel = params.itemId and self.lootByItemId and self.lootByItemId[tonumber(params.itemId)] or nil
        return intel and (intel.name .. " Priority") or "Loot Priority", "Wishlist, owners, drop rates, and fairness context."
    elseif routeId == "tools.lootbrowser" then
        local raid = self.raids and self.raids[params.raidId]
        return raid and (raid.name .. " Loot") or "Loot Browser", "Atlas-style raid and boss loot icon browser."
    elseif routeId == "tools.loothistory" then
        local intel = params.itemId and self.lootByItemId and self.lootByItemId[tonumber(params.itemId)] or nil
        return intel and (intel.name .. " History") or "Loot History", "Item drop and winner timeline."
    elseif routeId == "tools.upgrades" then
        return shortName(params.playerName or "Player") .. " Upgrades", "Wishlist and won-but-not-equipped upgrade finder."
    elseif routeId == "tools.gearaudit" then
        return shortName(params.playerName or "Player") .. " Gear Audit", "Gear score, enchants, gems, and item-state checks."
    elseif routeId == "tools.coreraiders" then
        return "Core Raider Score", "Raid consistency, reliability, loot, and attendance ranking."
    elseif routeId == "tools.bossprogress" then
        local raid = self.raids and self.raids[params.raidId]
        return raid and (raid.name .. " Progress") or "Boss Progression", "Boss kill, wipe, duration, and farm memory."
    elseif routeId == "tools.practice" then
        local encounter = self.GetEncounter and self:GetEncounter(params.encounterId) or nil
        return encounter and (encounter.name .. " Practice") or "Mechanic Practice", "Boss alert drills and phase walkthroughs."
    elseif routeId == "tools.accountability" then
        return "Mechanic Accountability", "Repeated personal mechanic failure and death signals."
    elseif routeId == "tools.postraid" then
        return "Post-Raid Coach", "After-action review from the latest recorded raid."
    elseif routeId == "tools.postreport" then
        return "Post-Raid Report", "Discord/chat-ready raid report export."
    elseif routeId == "tools.dataeditor" then
        local encounter = self.GetEncounter and self:GetEncounter(params.encounterId) or nil
        return encounter and (encounter.name .. " Data Editor") or "Boss Data Editor", "Local corrections for timing, damage, tactics, and model notes."
    elseif routeId == "tools.workbench" then
        return "Data Workbench", "Ranked boss data, loot, template, and validation gaps."
    elseif routeId == "tools.risk" then
        return "Player Risk", "Current roster tags, reliability, and gear warnings."
    elseif routeId == "tools.mastery" then
        local encounter = self.GetEncounter and self:GetEncounter(params.encounterId) or nil
        return encounter and (encounter.name .. " Mastery") or "Boss Mastery", "Personal mechanic learning and practice priorities."
    elseif routeId == "tools.lootdecision" then
        local intel = params.itemId and self.lootByItemId and self.lootByItemId[tonumber(params.itemId)] or nil
        return intel and (intel.name .. " Decision") or "Loot Decision", "Icon-first loot decision card with source, RNG, wants, and winners."
    elseif routeId == "tools.timelinebar" then
        return "Live Timeline Bar", "Persistent boss-mod/guide timer strip."
    elseif routeId == "tools.syncpack" then
        return "Officer Sync Pack", "Share assignments, notes, validation, boss edits, and raid plan."
    elseif routeId == "tools.cache" then
        return "Inspect Cache Resolver", "Refresh item, gear, gem, and tooltip cache state."
    elseif routeId == "tools.officernotes" then
        return "Officer Notes", "Private player and boss notes surfaced in operations views."
    elseif routeId == "tools.playercompare" then
        return "Player Comparison", "Compare reliability, attendance, loot, tags, notes, and latest gear."
    elseif routeId == "tools.rosterdiff" then
        return "Roster Snapshot Diff", "Compare current/latest roster against the previous recorded raid."
    elseif routeId == "tools.whoneeds" then
        local intel = params.itemId and self.lootByItemId and self.lootByItemId[tonumber(params.itemId)] or nil
        return intel and ("Who Needs " .. intel.name) or "Who Needs This?", "Rank item need with wishlist, winners, equipped state, and reliability."
    elseif routeId == "tools.confidence" then
        return "Data Confidence", "Inspect evidence strength for bosses, loot items, and player profiles."
    elseif routeId == "tools.presets" then
        return "Import/Export Presets", "Move plans, assignments, validation, and notes between setups."
    elseif routeId == "tools.checklist" then
        local encounter = self.GetEncounter and self:GetEncounter(params.encounterId) or nil
        return encounter and (encounter.name .. " Checklist") or "Raid Night Checklist", "Automated pre-pull checks for context, roster, assignments, cache, and confidence."
    elseif routeId == "tools.opsboard" then
        local encounter = self.GetEncounter and self:GetEncounter(params.encounterId) or nil
        return encounter and (encounter.name .. " Ops") or "Live Ops Board", "Dense live raid board for context, warnings, assignments, loot, and next pull."
    elseif routeId == "tools.assignaccount" then
        local encounter = self.GetEncounter and self:GetEncounter(params.encounterId) or nil
        return encounter and (encounter.name .. " Assignment Accountability") or "Assignment Accountability", "Assignment results compared with pull, death, and mechanic signals."
    elseif routeId == "tools.lootsession" then
        return "Loot Council Session", "Current-drop workflow with need, wishlist, fairness, owners, and history."
    elseif routeId == "tools.standby" then
        return "Standby Fairness", "Bench list, attendance context, loot context, and standby fairness notes."
    elseif routeId == "tools.weakness" then
        local raid = self.raids and self.raids[params.raidId]
        return raid and (raid.name .. " Weakness") or "Progression Weakness", "Wipe, attempt, assignment, and guide-data weakness dashboard."
    elseif routeId == "tools.rolepager" then
        local encounter = self.GetEncounter and self:GetEncounter(params.encounterId) or nil
        return encounter and (encounter.name .. " Role Page") or "Role One-Pager", "Role-specific boss job sheet with critical mechanics and tactics."
    elseif routeId == "tools.autoscan" then
        return "Raid Start Auto-Scan", "Automatic raid-entry roster, warning, cache, assignment, and plan scan."
    elseif routeId == "tools.wishlistcoverage" then
        local raid = self.raids and self.raids[params.raidId]
        return raid and (raid.name .. " Wishlist Coverage") or "Wishlist Coverage", "Wanted drops by raid and boss with recent winner context."
    elseif routeId == "tools.notesurface" then
        return "Officer Notes Everywhere", "Current-context note surfacing for bosses, tagged players, and missing notes."
    elseif routeId == "tools.encounterqa" then
        local encounter = self.GetEncounter and self:GetEncounter(params.encounterId) or nil
        return encounter and (encounter.name .. " QA") or "Encounter QA Mode", "Encounter data completeness checks for phases, mechanics, loot, models, and validation."
    elseif routeId == "tools.scorecard" then
        return "Raid Recap Scorecard", "Post-raid scorecard for clear time, boss attempts, loot, no-loot players, and warnings."
    elseif routeId == "tools.notifications" then
        return "Notification Rules", "Configure live raid notifications for warnings, wished items, assignments, cache, recorder, and plan drift."
    elseif routeId == "tools.readymemory" then
        return "Ready Check Memory", "Track failed ready checks, no-response players, and repeated AFK-at-pull patterns."
    elseif routeId == "tools.buffhistory" then
        local encounter = self.GetEncounter and self:GetEncounter(params.encounterId) or nil
        return encounter and (encounter.name .. " Buffs") or "Buff Compliance", "Visible raid buff snapshots for food, flask/elixir, scroll, and weapon buffs."
    elseif routeId == "tools.deathchain" then
        return params.playerName and (shortName(params.playerName) .. " Death Chain") or "Death Chain Analyzer", "Recent damage chain, alert context, and aggregate pull signals before deaths."
    elseif routeId == "tools.cooldowns" then
        local encounter = self.GetEncounter and self:GetEncounter(params.encounterId) or nil
        return encounter and (encounter.name .. " Cooldowns") or "Cooldown Ledger", "Planned and detected raid cooldown usage."
    elseif routeId == "tools.trashroute" then
        local raid = self.raids and self.raids[params.raidId]
        return raid and (raid.name .. " Trash") or "Trash Route Coach", "Trash notes, CC reminders, kill priority, patrol warnings, and route discipline."
    elseif routeId == "tools.trashfarm" then
        return "Trash Farm", "BT trash-farm SR lockouts, fair run spread, marks, Heart HR split, and ideal comp."
    elseif routeId == "tools.pulldiscipline" then
        return "Pull Discipline", "Break timer, pull gaps, time lost between bosses, and pacing history."
    elseif routeId == "tools.strategyapproval" then
        local raid = self.raids and self.raids[params.raidId]
        return raid and (raid.name .. " Approval") or "Strategy Approval", "Approved current tactics and drift detection after note or assignment changes."
    elseif routeId == "tools.signupforecast" then
        local raid = self.raids and self.raids[params.raidId]
        return raid and (raid.name .. " Signup Forecast") or "Signup Forecast", "Imported signup names/classes and raid coverage forecast."
    elseif routeId == "tools.improvement" then
        return params.playerName and (shortName(params.playerName) .. " Improvement") or "Player Improvement", "Player trend timeline for deaths, avoidable hits, attendance, loot, and rolls."
    elseif routeId == "tools.farmstatus" then
        local encounter = self.GetEncounter and self:GetEncounter(params.encounterId) or nil
        local raid = self.raids and self.raids[params.raidId]
        return encounter and (encounter.name .. " Farm Status") or (raid and (raid.name .. " Farm Status") or "Boss Farm Status"), "Progression, unstable, farm, or skip status compared to pull history."
    elseif routeId == "tools.looteconomy" then
        return "Loot Economy", "Attendance-adjusted loot distribution, no-loot pressure, and over-reward signals."
    elseif routeId == "tools.bossqachecklist" then
        local encounter = self.GetEncounter and self:GetEncounter(params.encounterId) or nil
        return encounter and (encounter.name .. " QA Checklist") or "Boss QA Checklist", "Strict per-boss checks for spell IDs, role text, damage, phases, loot, and validation."
    elseif routeId == "tools.officerdashboard" then
        return "Officer Dashboard", "Unified officer summary with TODOs, warnings, readiness, data, loot, and pacing."
    elseif routeId == "tools.smarttodo" then
        return "Smart TODO", "Prioritized officer actions from assignments, readiness, strategy drift, data, buffs, and loot."
    elseif routeId == "tools.raidcompleteness" then
        return "Raid Completeness", "Per-raid data completeness score for boss QA, loot, validation, and strategy."
    elseif routeId == "tools.officerpackv2" then
        return "Officer Pack v2", "Export/import full officer setup without local private player risk tags."
    elseif routeId == "tools.trustv2" then
        return params.playerName and (shortName(params.playerName) .. " Trust v2") or "Trust Score v2", "Explainable player trust from tags, attendance, ready checks, deaths, rolls, and gear evidence."
    elseif routeId == "tools.raidtimeline" then
        return "Raid Night Timeline", "Chronological recorded raid timeline with bosses, loot, and pacing."
    elseif routeId == "tools.rosterchurn" then
        return "Roster Churn", "New, missing, and no-loot players compared to the previous recorded raid."
    elseif routeId == "tools.wishlistconflicts" then
        return "Wishlist Conflicts", "Contested wishlist items with previous winners and source rates."
    elseif routeId == "tools.autorecap" then
        return "Auto Raid Recap", "Generated post-raid recap and next-week action list."
    elseif routeId == "tools.confidencegate" then
        return "Confidence Gate", "Pull/hold gate for selected boss readiness, assignments, QA, and cooldowns."
    elseif routeId == "tools.annotations" then
        return "Officer Annotations", "Context annotation layer for bosses, players, loot, raids, and decisions."
    elseif routeId == "tools.navhub" then
        return "Navigation Hub", "Grouped UX hub for the most important raid-lead workflows."
    elseif routeId == "tools.routesmoke" then
        return "Route Smoke Test", "Render major routed pages and report Lua errors before raid."
    elseif routeId == "tools.importpreview" then
        return "Import Preview", "Diff Officer Pack v2 strings before applying a shared setup."
    elseif routeId == "tools.datasize" then
        return "Saved Data Size", "Saved-variable size inspector and safe pruning surface."
    elseif routeId == "tools.raidlock" then
        return "Raid Night Lock", "Focused live raid route set for raid-night operation."
    elseif routeId == "tools.gargulcorrelation" then
        return "Gargul Correlation", "Gargul loot awards linked to roll evidence and local loot memory."
    elseif routeId == "tools.benchoptimizer" then
        return "Bench Rotation", "Fair sit candidates from attendance, loot, tags, and latest raid context."
    elseif routeId == "tools.strategyhistory" then
        local encounter = self.GetEncounter and self:GetEncounter(params.encounterId) or nil
        return encounter and (encounter.name .. " Strategy History") or "Strategy History", "Pull outcomes grouped by saved strategy snapshot."
    elseif routeId == "tools.absencestreaks" then
        return "Absence Streaks", "Current missed/attended streaks across recorded raids."
    elseif routeId == "tools.wishlistaging" then
        return "Wishlist Aging", "Stale wishlist and soft-reserve entries that need reconfirming."
    elseif routeId == "tools.evidencev2" then
        local encounter = self.GetEncounter and self:GetEncounter(params.encounterId) or nil
        local raid = self.raids and self.raids[params.raidId]
        return encounter and (encounter.name .. " Evidence v2") or (raid and (raid.name .. " Evidence v2") or "Evidence v2"), "Boss evidence score from validation, observed pull data, spell IDs, and loot."
    elseif routeId == "tools.changelog" then
        return "Officer Changelog", "In-game audit trail for imports, pruning, annotations, and setup changes."
    elseif routeId == "tools.commandfavorites" then
        return "Command Favorites", "Reusable route shortcut slots for common raid-night pages."
    elseif routeId == "tools.raidautopilot" then
        return "Raid Autopilot", "Step-by-step live raid flow from lock-in through recap."
    elseif routeId == "tools.autolootdecision" then
        return "Loot Decision Queue", "Capture fresh tracked awards without opening a dialog during the raid."
    elseif routeId == "tools.strategyversions" then
        return "Strategy Versions", "Save and compare raid strategy snapshots against the current setup."
    elseif routeId == "tools.rosterhealth" then
        return "Roster Health", "Warnings, absence streaks, bench pressure, and no-loot pressure."
    elseif routeId == "tools.gearchanges" then
        return params.playerName and (shortName(params.playerName) .. " Gear Changes") or "Gear Changes", "Hoverable latest-known gear changes from retained snapshots."
    elseif routeId == "tools.pullautopsy" then
        local encounter = self.GetEncounter and self:GetEncounter(params.encounterId) or nil
        return encounter and (encounter.name .. " Pull Autopsy") or "Pull Autopsy", "Latest pull deaths, avoidable hits, strategy snapshot, and replay links."
    elseif routeId == "tools.lootdrama" then
        return "Loot Drama Prevention", "Hoverable item decision context, prior winners, and who-needs-this signals."
    elseif routeId == "tools.raidplanner" then
        return "Raid Split Planner", "Draft balanced raid splits from latest roster, loot, and tags."
    elseif routeId == "tools.officerrecap" then
        return "Officer Recap Writer", "Officer-facing recap writer with no-loot follow-up and export lines."
    elseif routeId == "tools.calloutboard" then
        local encounter = self.GetEncounter and self:GetEncounter(params.encounterId) or nil
        return encounter and (encounter.name .. " Callouts") or "Live Boss Callouts", "Compact boss callout board backed by timers and guide mechanics."
    elseif routeId == "tools.datafixqueue" then
        return "Data Fix Queue", "One queue for route smoke, boss QA, evidence, completeness, and storage."
    elseif routeId == "tools.timelinereplay" then
        return "Timeline Replay", "Replay a recorded raid from first mob kill through loot and boss events."
    elseif routeId == "tools.commandqueue" then
        return "Command Queue", "Merged next-action feed from health, pull gate, loot, pace, data, and recap signals."
    elseif routeId == "tools.itemadoption" then
        return params.playerName and (shortName(params.playerName) .. " Item Adoption") or "Item Adoption", "Track whether won items are equipped in latest known gear snapshots."
    elseif routeId == "tools.timeraudit" then
        local encounter = self.GetEncounter and self:GetEncounter(params.encounterId) or nil
        return encounter and (encounter.name .. " Timer Audit") or "Timer Accuracy", "Audit boss-mod timer mappings against guide timings and spell coverage."
    elseif routeId == "tools.pullready" then
        local encounter = self.GetEncounter and self:GetEncounter(params.encounterId) or nil
        return encounter and (encounter.name .. " Pull Snapshot") or "Pull Snapshot", "Save pull-ready setup snapshots before important attempts."
    elseif routeId == "tools.lootreceipt" then
        return "Loot Receipt", "Record why a loot decision was made and keep an officer audit row."
    elseif routeId == "tools.reliabilitytrend" then
        return params.playerName and (shortName(params.playerName) .. " Reliability Trend") or "Reliability Trend", "Player trend rows for attendance, loot, deaths, rolls, and tags."
    elseif routeId == "tools.farmdrift" then
        return "Boss Farm Drift", "Compare boss farm status against recent pull and wipe history."
    elseif routeId == "tools.raidpace" then
        return "Raid Pace", "Clear-time pace coaching from first mob through bosses and loot."
    elseif routeId == "tools.notetemplates" then
        return "Note Templates", "Reusable officer note templates for common player, boss, loot, and gear notes."
    elseif routeId == "tools.sessioncompare" then
        return "Session Compare", "Compare two recorded raid sessions for time, loot, attempts, and roster churn."
    elseif routeId == "tools.assignmentquality" then
        local encounter = self.GetEncounter and self:GetEncounter(params.encounterId) or nil
        return encounter and (encounter.name .. " Assignment Quality") or "Assignment Quality", "Measure assignment memory coverage by boss and raid."
    elseif routeId == "tools.raidhealth" then
        return "Raid Health", "Single officer score from roster, assignments, loot, data, pace, and readiness."
    elseif routeId == "tools.enhancements" then
        return params.playerName and (shortName(params.playerName) .. " Enhancements") or "Enhancement Names", "Resolve enchant and gem IDs found in latest known gear snapshots."
    elseif routeId == "tools.resolvedqueue" then
        return "Resolved Queue", "Mark generated officer queue items done, ignored, followed up, or reopened."
    elseif routeId == "tools.assignv2" then
        local encounter = self.GetEncounter and self:GetEncounter(params.encounterId) or nil
        return encounter and (encounter.name .. " Assignments V2") or "Boss Assignments V2", "Per-phase and per-actor assignment planning for complex fights."
    elseif routeId == "tools.lootatlasv2" then
        return "Loot Atlas V2", "Hoverable loot grid with phase, kind, recipe, token, wanted, and RNG filters."
    elseif routeId == "tools.playerfilters" then
        return params.playerName and (shortName(params.playerName) .. " Filters") or "Player Profile Filters", "View player profile signals scoped to a raid tier or instance."
    elseif routeId == "tools.reviewinbox" then
        return "Raid Review Inbox", "Post-raid inbox for loot follow-ups, no-loot players, deaths, and adoption gaps."
    elseif routeId == "tools.decisionhistory" then
        return "Decision History", "Timeline of officer changes, loot receipts, notes, and queue decisions."
    elseif routeId == "tools.progressionready" then
        local encounter = self.GetEncounter and self:GetEncounter(params.encounterId) or nil
        return encounter and (encounter.name .. " Progression Ready") or "Progression Readiness", "Boss readiness score from gate, assignments, timers, QA, and pull evidence."
    elseif routeId == "tools.datafreshness" then
        return "Data Freshness", "Check generated loot/date metadata and data-fix pressure."
    elseif routeId == "tools.rolecheatsheet" then
        local encounter = self.GetEncounter and self:GetEncounter(params.encounterId) or nil
        return encounter and (encounter.name .. " Role Sheet") or "Role Cheat Sheet", "Class and role cheat sheet for the selected boss."
    elseif routeId == "tools.exportvariants" then
        return "Export Variants", "Compare Discord, CSV, attendance, and loot export formats."
    elseif routeId == "tools.svguard" then
        return "SavedVariables Guard", "SavedVariables size guard with safe pruning controls."
    elseif routeId == "tools.bossdatascore" then
        local encounter = self.GetEncounter and self:GetEncounter(params.encounterId) or nil
        return encounter and (encounter.name .. " Data Score") or "Boss Data Score", "Strict score for boss spells, damage, actors, loot, assignments, validation, and models."
    elseif routeId == "tools.bisintel" then
        return params.playerName and (shortName(params.playerName) .. " BiS Intel") or "BiS Intelligence", "Wishlist intelligence connected to upgrades, adoption, conflicts, and raid sources."
    elseif routeId == "tools.lootcouncilv2" then
        return "Loot Council V2", "Live epic item decision flow with hoverable rows and need ranking."
    elseif routeId == "tools.timelinev2" then
        return "Timeline V2", "Merged raid replay, pace, scorecard, boss attempts, and loot events."
    elseif routeId == "tools.riskradar" then
        return "Player Risk Radar", "Merged player risk from tags, absences, roster warnings, and loot pressure."
    elseif routeId == "tools.assignmentack" then
        local encounter = self.GetEncounter and self:GetEncounter(params.encounterId) or nil
        return encounter and (encounter.name .. " Assignment Ack") or "Assignment Acknowledgements", "Track accepted, declined, and pending assignment confirmations."
    elseif routeId == "tools.phasechecklist" then
        local encounter = self.GetEncounter and self:GetEncounter(params.encounterId) or nil
        return encounter and (encounter.name .. " Phase Checklist") or "Phase Pull Checklist", "Per-phase actor checklist plus global pre-pull and assignment acknowledgement rows."
    elseif routeId == "tools.rolecheatsheetv2" then
        local encounter = self.GetEncounter and self:GetEncounter(params.encounterId) or nil
        return encounter and (encounter.name .. " Role Sheet V2") or "Role Cheat Sheet V2", "Combined class/role and one-pager boss jobs."
    elseif routeId == "tools.repairinbox" then
        return "Data Repair Inbox", "One inbox for confidence gaps, data freshness, route smoke, and fix queue rows."
    elseif routeId == "tools.syncv3" then
        return "Officer Sync v3", "Share Officer Pack v2 plus acknowledgements, queue state, tags, notes, and wishlists."
    elseif routeId == "tools.compactmode" then
        return "Compact Raid Mode", "Toggle minimal prompts, context dock, live timeline bar, and risk overlay together."
    elseif routeId == "tools.demoharness" then
        return "Demo Harness", "Seed, clear, and smoke-test removable sandbox raid data."
    elseif routeId == "tools.rolemode" then
        return "Role Home Mode", "Raid leader, loot master, class lead, and raider first-screen priorities."
    elseif routeId == "tools.pullbroadcast" then
        local encounter = self.GetEncounter and self:GetEncounter(params.encounterId) or nil
        return encounter and (encounter.name .. " Pull Broadcast") or "Pull Readiness Broadcast", "One-button chat summary for blockers, acks, risk, data, and loot."
    elseif routeId == "tools.guidereality" then
        local encounter = self.GetEncounter and self:GetEncounter(params.encounterId) or nil
        return encounter and (encounter.name .. " Guide Reality") or "Observed Guide Reality", "Guide timing and damage compared to observed combat-log pull evidence."
    elseif routeId == "tools.syncprivacy" then
        return "Sync v3 Privacy", "Public, Officer, and Private export scopes for safer sharing."
    elseif routeId == "tools.watchdog" then
        return "Raid Error Watchdog", "Lua errors, blocked actions, failed routes, item cache, and model-load issues."
    elseif routeId == "tools.fixfirst" then
        return "Fix First", "Single ranked priority list across setup, loot, players, data, and runtime."
    elseif routeId == "tools.personalcoach" then
        local encounter = self.GetEncounter and self:GetEncounter(params.encounterId) or nil
        return encounter and (encounter.name .. " Personal Coach") or "Personal Weakness Coach", "Repeated personal deaths and avoidable mechanics first in the guide flow."
    elseif routeId == "tools.tradesafety" then
        return "Loot Trade Safety", "Before/after Gargul trade context with recipient, winners, wants, and receipts."
    elseif routeId == "tools.voicescript" then
        local encounter = self.GetEncounter and self:GetEncounter(params.encounterId) or nil
        return encounter and (encounter.name .. " Voice Script") or "Raid Lead Voice Script", "Short pre-pull voice lines per boss, phase, and critical mechanic."
    elseif routeId == "tools.demotour" then
        return "First-Run Demo Tour", "Guided sandbox walkthrough for major raid-night workflows."
    elseif routeId == "tools.regression" then
        local encounter = self.GetEncounter and self:GetEncounter(params.encounterId) or nil
        local raid = self.raids and self.raids[params.raidId]
        return encounter and (encounter.name .. " Regression") or (raid and (raid.name .. " Regression") or "Encounter Regression"), "Simulate route, boss data, spell index, loot, phase, and model coverage."
    elseif routeId == "tools.autofix" then
        local encounter = self.GetEncounter and self:GetEncounter(params.encounterId) or nil
        return encounter and (encounter.name .. " Auto-Fix") or "Boss Data Auto-Fix", "Live-recorder and QA suggestions that can be applied into local boss data edits."
    elseif routeId == "tools.whiteboard" then
        local encounter = self.GetEncounter and self:GetEncounter(params.encounterId) or nil
        return encounter and (encounter.name .. " Whiteboard") or "Assignment Whiteboard", "Editable phase, actor, and mechanic owner board."
    elseif routeId == "tools.raidnightmode" then
        return "Raid Night Mode", "One switch for compact UI, raid-night lock, roster scan, gear snapshot, command queue, and QA guard."
    elseif routeId == "tools.syncdiff" then
        return "Sync Pack Diff", "Checksum and preview incoming Officer Sync packs before import."
    elseif routeId == "tools.wishlisttemplates" then
        return "Wishlist Templates", "Class/spec starter wishlists built from local loot data."
    elseif routeId == "tools.lootdrama2" then
        return "Loot Drama V2", "Loot decision guard combining council, social evidence, receipts, and trade safety."
    elseif routeId == "tools.profiler" then
        return "Performance Profiler", "Route-open, event, watchdog, and storage pressure counters."
    elseif routeId == "tools.socialmemory" then
        return params.playerName and (shortName(params.playerName) .. " Social Memory") or "Social Memory", "Evidence-based player memory with severity, expiry, and private tags."
    elseif routeId == "tools.qadashboard" then
        local raid = self.raids and self.raids[params.raidId]
        return raid and (raid.name .. " QA Dashboard") or "Full In-Game QA", "Route smoke, regression, auto-fix, repair inbox, profiler, sync, and SavedVariables guard."
    elseif routeId == "tools.capturegoals" then
        local encounter = self.GetEncounter and self:GetEncounter(params.encounterId) or nil
        return encounter and (encounter.name .. " Capture Goals") or "Live Recorder Capture Goals", "Missing evidence list for spell IDs, timing, damage, actors, phase rules, and recorder gaps."
    elseif routeId == "tools.timercalibration" then
        local encounter = self.GetEncounter and self:GetEncounter(params.encounterId) or nil
        return encounter and (encounter.name .. " Timer Calibration") or "Observed Timer Calibration", "Recorded pull evidence compared with guide timing and timer coverage."
    elseif routeId == "tools.wipecauses" then
        return "Wipe Root Causes", "Classify wipes from deaths, avoidable hits, missing assignments, and early pull failures."
    elseif routeId == "tools.nextthirty" then
        local encounter = self.GetEncounter and self:GetEncounter(params.encounterId) or nil
        return encounter and (encounter.name .. " Next 30") or "Next 30 Seconds", "Compact raid-lead call board for immediate timers, mechanics, owners, and voice lines."
    elseif routeId == "tools.assignmentconflicts" then
        local encounter = self.GetEncounter and self:GetEncounter(params.encounterId) or nil
        return encounter and (encounter.name .. " Assignment Conflicts") or "Assignment Conflict Detector", "Missing owners, overloads, duplicate backups, and acknowledgement conflicts."
    elseif routeId == "tools.pullreality" then
        local encounter = self.GetEncounter and self:GetEncounter(params.encounterId) or nil
        return encounter and (encounter.name .. " Ideal vs Real") or "Ideal vs Real Pull", "Guide timing and damage compared against recorded pull evidence."
    elseif routeId == "tools.bestkill" then
        local encounter = self.GetEncounter and self:GetEncounter(params.encounterId) or nil
        return encounter and (encounter.name .. " Best Kill") or "Best Kill Replay", "Cleanest local kill replay and comparison target."
    elseif routeId == "tools.bufftruth" then
        local encounter = self.GetEncounter and self:GetEncounter(params.encounterId) or nil
        return encounter and (encounter.name .. " Buff Truth") or "Consumable Buff Truth", "Boss consumables and latest visible buff snapshot."
    elseif routeId == "tools.failureowners" then
        local encounter = self.GetEncounter and self:GetEncounter(params.encounterId) or nil
        return encounter and (encounter.name .. " Failure Owners") or "Mechanic Failure Ownership", "Avoidable hits and deaths mapped back to owners and backups."
    elseif routeId == "tools.pullgate" then
        local encounter = self.GetEncounter and self:GetEncounter(params.encounterId) or nil
        return encounter and (encounter.name .. " Pull Gate") or "Pull Readiness Auto-Gate", "Merged pull, review, or hold verdict from raid evidence."
    elseif routeId == "tools.leadtimeline" then
        local encounter = self.GetEncounter and self:GetEncounter(params.encounterId) or nil
        return encounter and (encounter.name .. " Lead Timeline") or "Raid Lead Timeline Overlay", "Draggable overlay for gate, next calls, owners, and voice lines."
    elseif routeId == "tools.lootupgradepreview" then
        return "Loot Upgrade Preview", "Hoverable item preview against wishlist, winners, latest gear, and source RNG."
    elseif routeId == "tools.sourceaudit" then
        local encounter = self.GetEncounter and self:GetEncounter(params.encounterId) or nil
        return encounter and (encounter.name .. " Source Audit") or "Boss Data Source Audit", "Spell ID, timing, damage, icon, observed log, and local edit audit."
    elseif routeId == "tools.autopilotv2" then
        return "Raid Night Autopilot v2", "Step-by-step live raid-night flow from lock-in through post-raid pack."
    elseif routeId == "tools.lockoutplanner" then
        return "Raid Lockout Planner", "Your saved instances plus local roster and attendance evidence for raid ID planning."
    elseif routeId == "tools.firsttimeraiders" then
        return "First-Time Raider Assistant", "New and low-history raiders with the exact loot, role, and danger explanations they need."
    elseif routeId == "tools.perfectux" then
        return "Perfect UX Suite", "One hub for the high-value raid operating-system surfaces."
    elseif routeId == "tools.datadiffreview" then
        local encounter = self.GetEncounter and self:GetEncounter(params.encounterId) or nil
        return encounter and (encounter.name .. " Data Diff") or "Boss Data Diff Review", "Review local boss data edits and auto-fix suggestions before applying or sharing."
    elseif routeId == "tools.externalexports" then
        local encounter = self.GetEncounter and self:GetEncounter(params.encounterId) or nil
        return encounter and (encounter.name .. " Exports") or "External Export Helpers", "MRT notes, WeakAura source lists, assignment text, and raid-report snippets."
    elseif routeId == "tools.inspectqueue" then
        return "Readiness Inspection Queue", "Queue missing or stale gear inspections from the current raid roster."
    elseif routeId == "tools.ownershipmatrix" then
        local encounter = self.GetEncounter and self:GetEncounter(params.encounterId) or nil
        return encounter and (encounter.name .. " Ownership") or "Mechanic Ownership Matrix", "Owner and backup matrix for phases, actors, and dangerous mechanics."
    elseif routeId == "tools.farmautomation" then
        return "Boss Farm Automation", "Infer farm/progression/unstable status from local kill and wipe evidence."
    elseif routeId == "tools.improvementpack" then
        return "Post-Raid Improvement Pack", "Per-player post-raid follow-ups from loot, deaths, attendance, gear, and adoption."
    elseif routeId == "tools.timers" then
        return "Timer Intelligence", "DBM/BigWigs timers mapped to guide mechanics."
    elseif routeId == "tools.validationmode" then
        return "Validation Mode", "Mark boss guide rows from raid testing."
    elseif routeId == "tools.backup" then
        return "Saved Data Backup", "Portable export/import for local operations data."
    elseif routeId == "tools.sandbox" then
        return "Test Sandbox", "Seed and clear local fake raid-memory test data."
    elseif routeId == "raidLead" then
        return "Raid Lead", "Assignments, versions, strategy, and prep."
    end
    return tostring(routeId or "Route"), "Saved route."
end

function Addon:TrackRecentRoute(routeId, params)
    if not routeId or routeId == "home" or routeId == "search.results" then
        return
    end
    local data = ensureProductivity(self)
    local key = routeKey(routeId, params)
    removeRecentRoute(data.recentRoutes, key)
    table.insert(data.recentRoutes, 1, {
        key = key,
        routeId = routeId,
        params = copyParams(params),
        visitedAt = now(),
    })
    while #data.recentRoutes > 24 do
        table.remove(data.recentRoutes)
    end
end

function Addon:IsRouteFavorite(routeId, params)
    local data = ensureProductivity(self)
    return data.routeFavorites[routeKey(routeId, params)] ~= nil
end

function Addon:ToggleRouteFavorite(routeId, params)
    local data = ensureProductivity(self)
    local key = routeKey(routeId, params)
    if data.routeFavorites[key] then
        data.routeFavorites[key] = nil
        removeListValue(data.routeFavoriteOrder, key)
        return false
    end

    local label, detail = self:GetRouteDescriptor(routeId, params)
    data.routeFavorites[key] = {
        key = key,
        routeId = routeId,
        params = copyParams(params),
        label = label,
        detail = detail,
        addedAt = now(),
    }
    table.insert(data.routeFavoriteOrder, 1, key)
    while #data.routeFavoriteOrder > 30 do
        local oldKey = table.remove(data.routeFavoriteOrder)
        if oldKey then
            data.routeFavorites[oldKey] = nil
        end
    end
    return true
end

function Addon:GetRouteFavoriteRows(limit)
    local data = ensureProductivity(self)
    local rows = {}
    for _, key in ipairs(data.routeFavoriteOrder or {}) do
        local row = data.routeFavorites[key]
        if row then
            row.label, row.detail = self:GetRouteDescriptor(row.routeId, row.params)
            table.insert(rows, row)
            if limit and #rows >= limit then
                break
            end
        end
    end
    return rows
end

function Addon:GetRecentRouteRows(limit)
    local data = ensureProductivity(self)
    local rows = {}
    for _, row in ipairs(data.recentRoutes or {}) do
        if row then
            row.label, row.detail = self:GetRouteDescriptor(row.routeId, row.params)
            table.insert(rows, row)
            if limit and #rows >= limit then
                break
            end
        end
    end
    return rows
end

function Addon:GetCurrentRaidWarningRows(limit, options)
    options = options or {}
    local memory = self.profile and self.profile.raidMemory or {}
    local session = self.GetCurrentRaidMemorySession and self:GetCurrentRaidMemorySession() or nil
    if not session and not options.liveOnly then
        session = self.GetLastRaidMemorySession and self:GetLastRaidMemorySession() or nil
    end
    local rows = {}
    if not session then
        return rows
    end

    for _, key in ipairs(session.playerOrder or {}) do
        local player = memory.players and memory.players[key] or session.players and session.players[key]
        if player then
            local tag = player.tag
            local state
            if tag == "toxic" then
                state = "danger"
            elseif tag == "avoid" then
                state = "selected"
            end
            if state then
                table.insert(rows, {
                    playerKey = key,
                    playerName = player.name or key,
                    displayName = player.displayName or shortName(key),
                    tag = tag,
                    note = player.note,
                    state = state,
                    lastSeenAt = player.lastSeenAt,
                })
            end
        end
    end

    table.sort(rows, function(left, right)
        local leftWeight = left.tag == "toxic" and 0 or (left.tag == "avoid" and 1 or 2)
        local rightWeight = right.tag == "toxic" and 0 or (right.tag == "avoid" and 1 or 2)
        if leftWeight == rightWeight then
            return tostring(left.displayName) < tostring(right.displayName)
        end
        return leftWeight < rightWeight
    end)
    if limit and #rows > limit then
        while #rows > limit do
            table.remove(rows)
        end
    end
    return rows
end

function Addon:GetBossDataQualityRows(limit)
    local rows = {}
    for _, encounterId in ipairs(self.encounterOrder or {}) do
        local encounter = self:GetEncounter(encounterId)
        if encounter then
            local score = self.GetEncounterAuditScore and self:GetEncounterAuditScore(encounter) or { value = 0, notes = {} }
            local lootCount = 0
            if self.lootByItemId then
                for itemId, intel in pairs(self.lootByItemId) do
                    if firstSourceForEncounter(self, itemId, encounter.id) then
                        lootCount = lootCount + 1
                    end
                end
            end
            local validation = self.GetContentValidation and self:GetContentValidation(encounter.id, "encounter") or nil
            local state = score.value >= 90 and "expanded" or (score.value >= 70 and "selected" or "danger")
            table.insert(rows, {
                encounter = encounter,
                score = score,
                lootCount = lootCount,
                validation = validation,
                state = state,
            })
        end
    end
    table.sort(rows, function(left, right)
        if left.score.value == right.score.value then
            return tostring(left.encounter.name) < tostring(right.encounter.name)
        end
        return left.score.value < right.score.value
    end)
    if limit and #rows > limit then
        while #rows > limit do
            table.remove(rows)
        end
    end
    return rows
end

function Addon:GetLootCouncilRows(raidId, limit)
    raidId = raidId or (self.GetCurrentRaidId and self:GetCurrentRaidId() or nil)
    local rows = {}
    if not self.lootByItemId then
        return rows
    end
    for itemId, intel in pairs(self.lootByItemId) do
        for _, source in ipairs(intel.sources or {}) do
            if (not raidId or source.raidId == raidId) and source.encounterId then
                local stats = self.GetRaidMemoryLootRngStats and self:GetRaidMemoryLootRngStats(itemId, source) or nil
                local wishes = self.GetRaidMemoryItemWishlist and self:GetRaidMemoryItemWishlist(itemId, 8) or {}
                local winners = self.GetRaidMemoryItemWinners and self:GetRaidMemoryItemWinners(itemId, 8) or {}
                table.insert(rows, {
                    itemId = itemId,
                    itemName = intel.name,
                    quality = intel.quality,
                    source = source,
                    stats = stats,
                    wishes = wishes,
                    winners = winners,
                })
            end
        end
    end
    table.sort(rows, function(left, right)
        local leftWish = #(left.wishes or {})
        local rightWish = #(right.wishes or {})
        if leftWish == rightWish then
            local leftBoss = left.source and left.source.sourceName or ""
            local rightBoss = right.source and right.source.sourceName or ""
            if leftBoss == rightBoss then
                return tostring(left.itemName) < tostring(right.itemName)
            end
            return tostring(leftBoss) < tostring(rightBoss)
        end
        return leftWish > rightWish
    end)
    if limit and #rows > limit then
        while #rows > limit do
            table.remove(rows)
        end
    end
    return rows
end

function Addon:GetPersonalPrepLines(limit)
    local playerName = UnitName and UnitName("player") or nil
    local lines = {
        "Role: " .. tostring(self.GetRoleLabel and self:GetRoleLabel(self:GetMainRole()) or self:GetMainRole() or "auto"),
        "Encounter role: " .. tostring(self:GetSetting("encounterRole") or "None"),
        "Position: " .. tostring(self:GetSetting("position") or "blank"),
    }
    if playerName and self.GetRaidMemoryPlayerGearChecks then
        local checks = self:GetRaidMemoryPlayerGearChecks(playerName)
        if checks.noGear then
            table.insert(lines, "Gear snapshot: missing. Open player profile and Inspect Gear near raid.")
        else
            table.insert(lines, "Missing enchants: " .. tostring(#(checks.missingEnchantSlots or {})))
            table.insert(lines, "Won but not equipped: " .. tostring(#(checks.wonNotEquipped or {})))
            table.insert(lines, "Wishlist still needed: " .. tostring(#(checks.wishlistNeeded or {})))
            table.insert(lines, "Gemmed items in latest snapshot: " .. tostring(checks.gemmedItems or 0))
        end
    else
        table.insert(lines, "Gear snapshot: available after first inspect/player capture.")
    end

    local encounter = self.selectedEncounterId and self:GetEncounter(self.selectedEncounterId) or (self.GetActiveEncounter and self:GetActiveEncounter() or nil)
    if encounter and self.GetEncounterConsumableStatuses then
        table.insert(lines, "")
        table.insert(lines, "Current boss prep: " .. encounter.name)
        for _, status in ipairs(self:GetEncounterConsumableStatuses(encounter)) do
            if not limit or #lines < limit then
                local ready = status.manual and "manual" or (status.ready and "ready" or ((status.count and status.count > 0) and "cooldown" or "missing"))
                table.insert(lines, tostring(status.label) .. ": " .. ready)
            end
        end
    end
    return lines
end

function Addon:GetRaidComparisonRows(leftRaidId, rightRaidId)
    local function raidStats(raidId)
        local raid = self.raids and self.raids[raidId]
        local bosses = self.GetBossesForRaid and self:GetBossesForRaid(raidId) or {}
        local abilities = 0
        local assignments = 0
        local loot = 0
        for _, encounter in ipairs(bosses) do
            abilities = abilities + #(encounter.abilities or {})
            local coverage = self.GetAssignmentCoverage and self:GetAssignmentCoverage(encounter) or nil
            assignments = assignments + (coverage and coverage.total or 0)
        end
        if self.lootByItemId then
            for _, intel in pairs(self.lootByItemId) do
                for _, source in ipairs(intel.sources or {}) do
                    if source.raidId == raidId then
                        loot = loot + 1
                        break
                    end
                end
            end
        end
        return {
            raidId = raidId,
            name = raid and raid.name or tostring(raidId or "Raid"),
            bosses = #bosses,
            abilities = abilities,
            assignments = assignments,
            loot = loot,
        }
    end
    return {
        left = raidStats(leftRaidId),
        right = raidStats(rightRaidId),
    }
end

function Addon:GetRaidExportLines(format, sessionId)
    format = tostring(format or "discord"):lower()
    local session = sessionId and self.GetRaidMemorySession and self:GetRaidMemorySession(sessionId) or nil
    session = session or (self.GetLastRaidMemorySession and self:GetLastRaidMemorySession() or nil)
    local base = self.GetRaidMemorySessionExportLines and self:GetRaidMemorySessionExportLines(session) or { "No recorded raid session found." }
    if format == "csv" then
        local rows = { "section,value" }
        for _, line in ipairs(base) do
            table.insert(rows, "\"report\",\"" .. tostring(line):gsub("\"", "\"\"") .. "\"")
        end
        return rows
    elseif format == "attendance" then
        if not session then
            return { "No recorded raid session found." }
        end
        local rows = { "Attendance: " .. tostring(session.instanceName or "Unknown raid") }
        for _, key in ipairs(session.playerOrder or {}) do
            local player = session.players and session.players[key]
            table.insert(rows, "- " .. tostring((player and player.displayName) or shortName(key)))
        end
        return rows
    elseif format == "loot" then
        if not session then
            return { "No recorded raid session found." }
        end
        local rows = { "Loot: " .. tostring(session.instanceName or "Unknown raid") }
        for _, entry in ipairs(self:GetRaidMemorySessionLootEntries(session, 80)) do
            table.insert(rows, "- " .. tostring(entry.playerName) .. ": " .. tostring(entry.itemName or entry.itemLink or entry.itemId))
        end
        return rows
    elseif format == "officer" then
        if not session then
            return { "No recorded raid session found." }
        end
        local rows = {
            "Officer Review: " .. tostring(session.instanceName or "Unknown raid"),
            "Started: " .. formatDate(session.startedAt),
            "Private/local context. Review before sharing outside officer chat.",
        }
        if session.officerNote and session.officerNote ~= "" then
            table.insert(rows, "Officer note: " .. tostring(session.officerNote))
        end

        local memory = self.profile and self.profile.raidMemory or {}
        local tagged = {}
        for _, key in ipairs(session.playerOrder or {}) do
            local player = memory.players and memory.players[key]
            if player and player.tag then
                local note = player.note and player.note ~= "" and (" / " .. tostring(player.note)) or ""
                table.insert(tagged, tostring(player.tag) .. ": " .. tostring(player.displayName or player.name or shortName(key)) .. note)
            end
        end
        table.insert(rows, "")
        table.insert(rows, "Tagged players:")
        if #tagged == 0 then
            table.insert(rows, "- None in this raid.")
        else
            for _, line in ipairs(tagged) do
                table.insert(rows, "- " .. line)
            end
        end

        local noLoot = self.GetRaidMemorySessionNoLootPlayers and self:GetRaidMemorySessionNoLootPlayers(session, 80) or {}
        table.insert(rows, "")
        table.insert(rows, "Players without tracked epic loot:")
        if #noLoot == 0 then
            table.insert(rows, "- None tracked.")
        else
            local names = {}
            for _, player in ipairs(noLoot) do
                table.insert(names, tostring(player.displayName or player.name))
            end
            table.insert(rows, "- " .. table.concat(names, ", "))
        end
        return rows
    end
    return base
end
