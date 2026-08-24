local ADDON_NAME, ns = ...
local Addon = TbcRaidCoach
local Utils = Addon.Utils

local function printHelp()
    Addon:Print("=== DJ TBC Raid Assistant Commands ===")
    Addon:Print("/coach - Open the current raid overview, or Home outside supported raids")
    Addon:Print("/coach guide <boss> - Open a boss guide")
    Addon:Print("/coach role <auto|tank|healer|melee|ranged> - Set role")
    Addon:Print("/coach erole <role text> - Set encounter role")
    Addon:Print("/coach position <text> - Set fight position")
    Addon:Print("/coach level <new|normal|expert> - Set alert detail")
    Addon:Print("/coach dbm <coach|timers|full> - Set compatibility mode")
    Addon:Print("/coach test <boss> <mechanic> - Practice an alert")
    Addon:Print("/coach ghost - Open Teron ghost trainer")
    Addon:Print("/coach study <bt|hyjal|ssc|tk> - Open 10-minute study plan")
    Addon:Print("/coach setup - Reopen first-run setup")
    Addon:Print("/coach panic - Show current best instruction")
    Addon:Print("/coach prep - Show pre-pull checklist")
    Addon:Print("/coach wipe - Show last wipe summary")
    Addon:Print("/coach progress - Show mechanic learning history")
    Addon:Print("/coach keys - Show protected item/spell buttons for encounter mechanics")
    Addon:Print("/coach assignboard - Open visual assignment board")
    Addon:Print("/coach assign <player> <boss> <role> <position> - Send one assignment")
    Addon:Print("/coach strategy - Open strategy editor")
    Addon:Print("/coach settings - Open settings/accessibility")
    Addon:Print("/coach validate - Open validation panel")
    Addon:Print("/coach audit - Print encounter data audit")
    Addon:Print("/coach review - Open raid-night review")
    Addon:Print("/coach palette <query> - Open command palette")
    Addon:Print("/coach search <query> - Focus global addon search")
    Addon:Print("/coach live - Open live raid dashboard")
    Addon:Print("/coach memory - Open raid roster, loot, private player tags, and recorded raids")
    Addon:Print("/coach raids - Open recorded raid history")
    Addon:Print("/coach attendance - Open raid attendance calendar")
    Addon:Print("/coach intel - Open Raid Memory intelligence dashboard")
    Addon:Print("/coach council - Open loot council board")
    Addon:Print("/coach warnings - Open current raid player warnings")
    Addon:Print("/coach wishlist - Open loot wishlist and soft reserves")
    Addon:Print("/coach profile <player> - Open a Raid Memory player profile")
    Addon:Print("/coach tag <player> <toxic|avoid|good|reliable|note|clear> <note> - Save private player tag")
    Addon:Print("/coach toxic <player> <note> - Shortcut for private Toxic tag")
    Addon:Print("/coach wish <player> <item link or id> <note> - Add/update wishlist soft reserve")
    Addon:Print("/coach unwish <player> <item link or id> - Remove wishlist soft reserve")
    Addon:Print("/coach preset <save|apply|delete> <name> <player> - Manage wishlist/BiS presets")
    Addon:Print("/coach enhance <enchant|gem> <id> <name> - Name an enchant or gem ID")
    Addon:Print("/coach raidexport <discord|csv|attendance|loot> - Open latest recorded raid export")
    Addon:Print("/coach backup <open|save|print|import> - Backup or import tags/wishes/validation notes")
    Addon:Print("/coach raidnote <note> - Save officer note on latest recorded raid")
    Addon:Print("/coach lootimport <hours> - Import recent Gargul awards")
    Addon:Print("/coach loot <item link or id> - Print boss, drop rate, and tracked winners")
    Addon:Print("/coach plan <boss> - Open one-page pull plan")
    Addon:Print("/coach transitions <boss> - Replay registered boss phases")
    Addon:Print("/coach record <on|off|clear|status|open> - Capture live unknown spell/NPC signals")
    Addon:Print("/coach coverage <boss> - Print assignment coverage")
    Addon:Print("/coach job <boss> - Print your boss-specific job list")
    Addon:Print("/coach damage <boss> - Print damage/timing truth table")
    Addon:Print("/coach model <zoom|rotate|x|y|z|reset|open> <amount> - Tune current boss model")
    Addon:Print("/coach quality - Open boss data quality dashboard")
    Addon:Print("/coach compare <raidA> <raidB> - Open raid comparison")
    Addon:Print("/coach personalprep - Open character prep checklist")
    Addon:Print("/coach timeline <boss> - Open raid-lead boss timeline")
    Addon:Print("/coach pullreplay <boss> - Open recent pull replay")
    Addon:Print("/coach assignsuggest <boss> - Open assignment suggestions")
    Addon:Print("/coach assignmentdiff <boss> - Compare current assignments against templates")
    Addon:Print("/coach readiness <boss> - Open raid readiness score")
    Addon:Print("/coach commandmode <boss> - Open raid command mode")
    Addon:Print("/coach commander <boss> - Open between-pull commander")
    Addon:Print("/coach announce <boss> - Open officer announce generator")
    Addon:Print("/coach comp <boss> - Open raid comp analyzer")
    Addon:Print("/coach autofill <boss> - Draft boss assignments from current roster")
    Addon:Print("/coach raidplan <raid> - Open raid-night plan")
    Addon:Print("/coach heatmap - Open mistake heatmap")
    Addon:Print("/coach lootpriority <item link or id> - Open loot priority helper")
    Addon:Print("/coach lootbrowser <raid> - Open Atlas-style loot browser")
    Addon:Print("/coach lootdecision <item link or id> - Open icon loot decision card")
    Addon:Print("/coach loothistory <item link or id> - Open item loot history timeline")
    Addon:Print("/coach gearaudit <player> - Open player gear audit score")
    Addon:Print("/coach upgrades <player> - Open player upgrade finder")
    Addon:Print("/coach coreraiders - Open core raider score")
    Addon:Print("/coach bossprogress <raid> - Open boss progression memory")
    Addon:Print("/coach practice <boss> - Open mechanic practice drills")
    Addon:Print("/coach accountability - Open mechanic accountability")
    Addon:Print("/coach postraid - Open post-raid coach")
    Addon:Print("/coach postreport - Open post-raid report export")
    Addon:Print("/coach dataeditor <boss> - Open boss data editor")
    Addon:Print("/coach workbench - Open data quality workbench")
    Addon:Print("/coach risk - Open player risk list")
    Addon:Print("/coach mastery <boss> - Open personal boss mastery")
    Addon:Print("/coach timelinebar - Toggle/open live timeline bar")
    Addon:Print("/coach timerbars - Toggle TRC boss-mod timer bars")
    Addon:Print("/coach raidtimer <seconds> <label> - Start an officer custom boss timer")
    Addon:Print("/coach pulltimer <seconds> - Start a synced pull timer for the selected boss")
    Addon:Print("/coach break <minutes> <note> - Start a synced break timer for the selected boss")
    Addon:Print("/coach timeroption <boss?> <ability> <on|off|countdownon|countdownoff> - Tune one timer")
    Addon:Print("/coach rolepack <role> <boss> - Set your local role and open self-service boss jobs")
    Addon:Print("/coach timersync - Request distributed timer recovery without relying on the raid leader")
    Addon:Print("/coach timerfactory <boss> - Open exact timer replacement worklist")
    Addon:Print("/coach bossmodscore <boss> - Score TRC boss-mod replacement readiness")
    Addon:Print("/coach timerreplay <boss> - Run/open timer replay harness")
    Addon:Print("/coach radar <boss> - Open boss proximity/radar timer rows")
    Addon:Print("/coach miniframes <boss> - Open boss mechanic mini-frame rows")
    Addon:Print("/coach noiseauto <refresh|on|off> <boss> - Tune timer noise autopilot")
    Addon:Print("/coach migratebigwigs <boss> - Open BigWigs migration readiness")
    Addon:Print("/coach tears - Capture Archimonde Tears click timing after /use Tears of the Goddess")
    Addon:Print("/coach tears failed - Apply/share the last Air Burst fall/death timing suggestion")
    Addon:Print("/coach calibrate archimonde <seconds> - Manually set/share Archimonde Tears warning timing")
    Addon:Print("/coach syncpack <raid> - Open officer sync pack")
    Addon:Print("/coach cache <sync> - Open inspect/item cache resolver or request peer names/icons")
    Addon:Print("/coach officernotes - Open private officer notes")
    Addon:Print("/coach checklist <boss> - Open automated raid-night checklist")
    Addon:Print("/coach whoneeds <item link or id> - Rank who needs a loot item")
    Addon:Print("/coach compareplayers <playerA> <playerB> - Compare two player profiles")
    Addon:Print("/coach rosterdiff - Compare current/latest roster to previous raid")
    Addon:Print("/coach confidence <boss|item|player> <value> - Inspect data confidence")
    Addon:Print("/coach presets <all|plan|assignments|validation|notes> - Import/export setup presets")
    Addon:Print("/coach opsboard <boss> - Open live raid operations board")
    Addon:Print("/coach assignaccount <boss> - Open assignment accountability")
    Addon:Print("/coach lootsession <item link or id> - Open loot council session mode")
    Addon:Print("/coach standby <player> <note> - Mark/open standby fairness")
    Addon:Print("/coach weakness <raid> - Open progression weakness dashboard")
    Addon:Print("/coach rolepager <tank|healer|melee|ranged|special> <boss> - Open role one-pager")
    Addon:Print("/coach autoscan <run> - Open or run raid start auto-scan")
    Addon:Print("/coach wishlistcoverage <raid> - Open wishlist coverage")
    Addon:Print("/coach notesurface - Open officer notes everywhere")
    Addon:Print("/coach encounterqa <boss> - Open encounter QA mode")
    Addon:Print("/coach scorecard <sessionId> - Open raid recap scorecard")
    Addon:Print("/coach notifications - Open notification rules")
    Addon:Print("/coach readymemory - Open ready-check memory")
    Addon:Print("/coach buffhistory <boss> - Open or scan buff compliance")
    Addon:Print("/coach deathchain <player> - Open death chain analyzer")
    Addon:Print("/coach cooldowns <boss> - Open cooldown ledger")
    Addon:Print("/coach trashroute <raid> - Open trash route coach")
    Addon:Print("/coach trashfarm <start|run|sr|award|mark|heart|export> - Track BT trash-farm SRs and resources")
    Addon:Print("/coach pulldiscipline <break|endbreak> <note> - Open pull discipline")
    Addon:Print("/coach strategyapproval <raid> - Open or approve strategy snapshot")
    Addon:Print("/coach signupforecast <raid> <names/classes> - Save/open signup forecast")
    Addon:Print("/coach improvement <player> - Open player improvement timeline")
    Addon:Print("/coach farmstatus <boss> <progression|unstable|farm|skip> - Set/open boss farm status")
    Addon:Print("/coach looteconomy - Open loot economy dashboard")
    Addon:Print("/coach bossqachecklist <boss> - Open strict boss QA checklist")
    Addon:Print("/coach officerdashboard <boss> - Open unified officer dashboard")
    Addon:Print("/coach smarttodo <boss> - Open prioritized officer TODOs")
    Addon:Print("/coach raidcompleteness <raid> - Open raid completeness scores")
    Addon:Print("/coach officerpackv2 <raid> - Open full officer pack import/export")
    Addon:Print("/coach trustv2 <player> - Open explainable player trust score")
    Addon:Print("/coach raidtimeline <sessionId> - Open recorded raid timeline")
    Addon:Print("/coach rosterchurn <sessionId> - Open roster churn detector")
    Addon:Print("/coach wishlistconflicts <raid> - Open contested wishlist loot")
    Addon:Print("/coach autorecap <sessionId> - Open generated raid recap")
    Addon:Print("/coach confidencegate <boss> - Open pull/hold confidence gate")
    Addon:Print("/coach annotate <surface> <key> <note> - Save/open officer annotation layer")
    Addon:Print("/coach navhub - Open grouped navigation hub")
    Addon:Print("/coach lootdesk <raid|item> - Open consolidated loot workflow")
    Addon:Print("/coach rosterhub <raid|player> - Open consolidated player and roster workflow")
    Addon:Print("/coach reviewhub <sessionId> - Open consolidated recorded-raid review workflow")
    Addon:Print("/coach pullprep <boss> - Open consolidated boss-pull workflow")
    Addon:Print("/coach dataqa <raid|boss> - Open consolidated data QA workflow")
    Addon:Print("/coach routesmoke <run> - Open or run routed-page smoke test")
    Addon:Print("/coach importpreview <pack> - Preview Officer Pack v2 changes")
    Addon:Print("/coach datasize <safe|ready|cooldowns|pulls|gargul|imports|queue> - Inspect or prune saved data")
    Addon:Print("/coach raidlock <on|off> - Toggle focused raid-night navigation")
    Addon:Print("/coach gargulcorrelation <import> - Open Gargul award/roll matches")
    Addon:Print("/coach bench <raid> - Open bench rotation optimizer")
    Addon:Print("/coach strategyhistory <boss> - Open boss strategy pull history")
    Addon:Print("/coach absences - Open player absence streaks")
    Addon:Print("/coach wishlistaging - Open stale wishlist entries")
    Addon:Print("/coach wishconfirm <player> <item link or id> - Reconfirm a wishlist item")
    Addon:Print("/coach evidencev2 <boss|raid> - Open strict evidence scoring")
    Addon:Print("/coach changelog - Open officer audit trail")
    Addon:Print("/coach cmdfav <slot> <routeId|clear> - Set or clear command favorite")
    Addon:Print("/coach autopilot <raid> - Open raid flow autopilot")
    Addon:Print("/coach autoloot <on|off|reviewed> - Toggle or clear loot decision queue logging")
    Addon:Print("/coach strategyversions <save> <raid> - Open or save strategy snapshots")
    Addon:Print("/coach rosterhealth - Open roster health panel")
    Addon:Print("/coach gearchanges <player> - Open hoverable gear change history")
    Addon:Print("/coach pullautopsy <boss> - Open latest pull autopsy")
    Addon:Print("/coach lootdrama <item link or id> - Open loot drama prevention")
    Addon:Print("/coach raidplanner <raid> - Open raid split planner")
    Addon:Print("/coach officerrecap <sessionId> - Open officer recap writer")
    Addon:Print("/coach callouts <boss> - Open live boss callout board")
    Addon:Print("/coach datafixqueue <raid> - Open data fix queue")
    Addon:Print("/coach timelinereplay <sessionId> - Replay a recorded raid timeline")
    Addon:Print("/coach commandqueue <raid> - Open merged raid-night command queue")
    Addon:Print("/coach itemadoption <player> - Open won item adoption tracker")
    Addon:Print("/coach timeraudit <boss> - Open boss timer accuracy audit")
    Addon:Print("/coach pullready <boss> - Open or save pull-ready snapshots")
    Addon:Print("/coach lootreceipt <item link or id> <reason> - Record loot decision receipt")
    Addon:Print("/coach reliabilitytrend <player> - Open player reliability trend")
    Addon:Print("/coach farmdrift <raid> - Open boss farm drift detector")
    Addon:Print("/coach raidpace <sessionId> - Open raid pace coach")
    Addon:Print("/coach notetemplate <surface> <key> <template> - Apply/open officer note templates")
    Addon:Print("/coach sessioncompare <leftSessionId> <rightSessionId> - Compare recorded raids")
    Addon:Print("/coach assignmentquality <boss|raid> - Open assignment memory quality")
    Addon:Print("/coach raidhealth <raid> - Open raid health score")
    Addon:Print("/coach enhancements <player> - Resolve enchant and gem IDs from gear snapshots")
    Addon:Print("/coach resolvequeue <key> <resolved|ignored|followup|open> - Work generated queue items")
    Addon:Print("/coach assignv2 <boss> - Open per-phase/per-actor assignments")
    Addon:Print("/coach atlasv2 <raid> <filter> - Open filtered hoverable loot atlas")
    Addon:Print("/coach playerfilters <player> <raid> <days> - Filter player profile by raid/date")
    Addon:Print("/coach reviewinbox <sessionId> - Open post-raid review inbox")
    Addon:Print("/coach decisions - Open officer decision history")
    Addon:Print("/coach progressionready <boss|raid> - Open progression readiness score")
    Addon:Print("/coach datafreshness - Check generated data freshness")
    Addon:Print("/coach rolesheet <boss> <role> - Open class/role boss cheat sheet")
    Addon:Print("/coach exportvariants <sessionId> - Compare report export variants")
    Addon:Print("/coach svguard <safe|ready|cooldowns|pulls|gargul|imports|queue|acks|packv3|watchdog|trades|regression|autofix|syncdiff|social|assignmentconflicts|pullreality|bestkill|failureowners|pullgate|lootupgrade|sourceaudit|profiler|tour> - Inspect/prune SavedVariables")
    Addon:Print("/coach bossdatascore <boss|raid> - Open strict boss data confidence scoring")
    Addon:Print("/coach bisintel <player> <raid> - Open wishlist/BiS intelligence")
    Addon:Print("/coach lootcouncilv2 <item link or id> - Open live epic loot council V2")
    Addon:Print("/coach timelinev2 <sessionId> - Open merged recorded raid timeline")
    Addon:Print("/coach riskradar - Open merged player risk radar")
    Addon:Print("/coach ack <boss> <player> <accepted|declined|pending|clear> <note> - Track assignment acknowledgement")
    Addon:Print("/coach phasechecklist <boss> - Open phase pull checklist")
    Addon:Print("/coach rolesheetv2 <boss> <role> - Open combined role cheat sheet")
    Addon:Print("/coach repairinbox <raid> - Open data repair inbox")
    Addon:Print("/coach syncv3 <raid|import|print> - Share/import Officer Sync v3")
    Addon:Print("/coach compactmode <on|off> - Toggle compact raid overlays")
    Addon:Print("/coach demoharness <seed|clear|smoke> - Manage sandbox test harness")
    Addon:Print("/coach homemode <auto|raidlead|lootmaster|classlead|raider> - Set role-based home mode")
    Addon:Print("/coach pullbroadcast <boss|send|print> - Open/send pull readiness summary")
    Addon:Print("/coach reality <boss> - Compare guide timing/damage with observed pulls")
    Addon:Print("/coach syncprivacy <public|officer|private> <raid> - Set/open Sync v3 privacy")
    Addon:Print("/coach watchdog <clear|smoke> - Open raid error watchdog")
    Addon:Print("/coach fixfirst <boss|raid> - Open single ranked next-fix list")
    Addon:Print("/coach personalcoach <player> <boss> - Open repeated mechanic coaching")
    Addon:Print("/coach tradesafety <item link or id|clear> - Open loot trade safety")
    Addon:Print("/coach voicescript <boss|send|print> - Open/send raid lead voice script")
    Addon:Print("/coach demotour <start|next|prev|complete|reset> - Open first-run demo tour")
    Addon:Print("/coach regression <boss|raid|run> - Open or run encounter regression simulator")
    Addon:Print("/coach autofix <boss|raid|refresh|apply> - Open/apply boss data auto-fix suggestions")
    Addon:Print("/coach whiteboard <boss> <slot> <player> <note> - Open/set assignment whiteboard")
    Addon:Print("/coach raidnightmode <on|off|raid> - Toggle raid-night mode")
    Addon:Print("/coach syncdiff <pack> - Preview/checksum Officer Sync pack")
    Addon:Print("/coach wishtemplate <template> <player> <raid> - Open/apply wishlist templates")
    Addon:Print("/coach lootdrama2 <item link or id> - Open loot drama prevention V2")
    Addon:Print("/coach profiler <clear|open> - Open performance profiler")
    Addon:Print("/coach social <player> <watch|avoid|block|good|clear> <evidence> - Save/open social memory")
    Addon:Print("/coach qadashboard <raid|run> - Open full in-game QA dashboard")
    Addon:Print("/coach capturegoals <boss|raid|refresh> - Open or refresh live recorder capture goals")
    Addon:Print("/coach timercalibration <boss|raid|refresh> - Open or refresh observed timer calibration")
    Addon:Print("/coach wipecauses <boss|raid|classify> - Open or classify wipe root causes")
    Addon:Print("/coach next30 <boss|on|off> - Open/toggle Next 30 Seconds live board")
    Addon:Print("/coach assignconflicts <boss|raid|run> - Detect missing/conflicting mechanic owners")
    Addon:Print("/coach pullreality <boss|build> - Compare guide timing against latest recorded pull")
    Addon:Print("/coach bestkill <boss|build> - Open or build cleanest local kill replay")
    Addon:Print("/coach bufftruth <boss|scan> - Open or scan consumable and buff truth")
    Addon:Print("/coach failureowners <boss|refresh> - Map failures back to mechanic owners")
    Addon:Print("/coach pullgate <boss|evaluate> - Evaluate pull readiness auto-gate")
    Addon:Print("/coach gates <on|off|status> - Show or hide gate cards in navigation surfaces")
    Addon:Print("/coach leadtimeline <boss|on|off> - Open/toggle raid-lead timeline overlay")
    Addon:Print("/coach lootupgrade <item link or id> <player> - Preview who needs a loot item")
    Addon:Print("/coach sourceaudit <boss|raid|build> - Audit boss data sources")
    Addon:Print("/coach autopilotv2 <start|next|prev|run|reset> <raid> - Open raid-night autopilot v2")
    Addon:Print("/coach lockouts <raid> - Open raid lockout planner")
    Addon:Print("/coach newraiders <raid> - Open first-time raider assistant")
    Addon:Print("/coach perfectux <boss|raid> - Open the perfect UX suite")
    Addon:Print("/coach perfection <boss|raid> - Open product perfection audit")
    Addon:Print("/coach datadiff <boss|raid|build> - Open or build boss data diff review")
    Addon:Print("/coach externalexport <mrt|weakaura|assignments|raidreport> <boss|raid> - Build export helper snippet")
    Addon:Print("/coach inspectqueue <refresh|player> - Queue stale/missing gear inspections")
    Addon:Print("/coach owner <boss> <mechanic> <player> <backup> <note> - Set mechanic owner/backup")
    Addon:Print("/coach farmauto <raid|refresh|apply> - Open or apply farm automation")
    Addon:Print("/coach improvementpack <sessionId|build> - Open or build post-raid improvement pack")
    Addon:Print("/coach dock - Toggle context dock")
    Addon:Print("/coach timers <boss> - Open boss-mod timer intelligence")
    Addon:Print("/coach validationmode <boss> - Open guide validation mode")
    Addon:Print("/coach sandbox <open|seed|clear> - Manage local fake test data")
    Addon:Print("/coach minimal <on|off|status> - Toggle compact combat status prompts")
    Addon:Print("/coach selftest - Run diagnostics")
    Addon:Print("/coach replay <boss> <mechanic> - Replay a combat-log-like event")
    Addon:Print("/coach replaywipe <boss> - Replay wipe summary data")
    Addon:Print("/coach verify <boss> <mechanic> <status> <note> - Save validation note")
    Addon:Print("/coach export <bt|hyjal|ssc|tk> - Export strategy string")
    Addon:Print("/coach import <string> - Import strategy string")
    Addon:Print("/coach health - Run addon health check")
    Addon:Print("/coach report - Print support report")
    Addon:Print("/coach resetui - Reset addon window positions")
end

local function joinWords(words, startIndex, endIndex)
    local text = ""
    for index = startIndex, endIndex do
        if text ~= "" then
            text = text .. " "
        end
        text = text .. tostring(words[index] or "")
    end
    return text
end

local function parseEncounterAndAbility(words, startIndex)
    for size = 3, 1, -1 do
        if words[startIndex + size - 1] then
            local encounter = Addon:FindEncounterByAlias(joinWords(words, startIndex, startIndex + size - 1))
            if encounter then
                return encounter, Utils.JoinFrom(words, startIndex + size)
            end
        end
    end

    return nil, Utils.JoinFrom(words, startIndex + 1)
end

local function resolveEncounterFromWords(words, startIndex)
    local query = Utils.JoinFrom(words, startIndex)
    local encounter = query ~= "" and Addon:FindEncounterByAlias(query) or Addon:GetActiveEncounter()
    if not encounter and query == "" and Addon.selectedEncounterId then
        encounter = Addon:GetEncounter(Addon.selectedEncounterId)
    end
    return encounter, query
end

local function escapePattern(value)
    return tostring(value or ""):gsub("([%(%)%.%%%+%-%*%?%[%]%^%$])", "%%%1")
end

local function findItemLink(value)
    return tostring(value or ""):match("(|c%x%x%x%x%x%x%x%x|Hitem:.-|h%[.-%]|h|r)")
end

local function parseWishlistCommand(raw)
    local tail = Utils.Trim(tostring(raw or ""):gsub("^%S+%s*", ""))
    local playerName, rest = tail:match("^(%S+)%s+(.+)$")
    if not playerName or not rest then
        return nil, nil, nil
    end

    local itemLink = findItemLink(rest)
    if itemLink then
        local note = Utils.Trim(rest:gsub(escapePattern(itemLink), "", 1))
        return playerName, itemLink, note
    end

    local itemToken, note = rest:match("^(%S+)%s*(.*)$")
    return playerName, itemToken, Utils.Trim(note or "")
end

local encounterRoleAliases = {
    main_tank = "Main Tank",
    mt = "Main Tank",
    off_tank = "Off Tank",
    ot = "Off Tank",
    tank_healer = "Tank Healer",
    raid_healer = "Raid Healer",
    decurser = "Decurser",
    interrupt = "Interrupt",
    kiter = "Kiter",
    soaker = "Soaker",
    special_tank = "Special Tank",
    assigned_bait = "Assigned Bait",
    special = "Special",
    none = "None",
}

local function parseEncounterRoleAndText(words, startIndex)
    for size = 3, 1, -1 do
        if words[startIndex + size - 1] then
            local role = encounterRoleAliases[Utils.NormalizeKey(joinWords(words, startIndex, startIndex + size - 1))]
            if role then
                return role, Utils.JoinFrom(words, startIndex + size)
            end
        end
    end
    return words[startIndex] or "Special", Utils.JoinFrom(words, startIndex + 1)
end

function Addon:HandleSlash(message)
    local raw = Utils.Trim(message or "")
    local words = Utils.SplitWords(raw)
    local cmd = tostring(words[1] or ""):lower()

    if cmd == "" or cmd == "open" then
        if self.OpenEncyclopedia then
            self:OpenEncyclopedia()
        else
            self:ToggleEncyclopedia()
        end
    elseif cmd == "help" or cmd == "?" then
        printHelp()
    elseif cmd == "guide" or cmd == "boss" then
        local query = Utils.JoinFrom(words, 2)
        local encounter = query ~= "" and self:FindEncounterByAlias(query) or self:FindEncounterByUnit("target")
        if encounter then
            if self.NavigateToRoute then
                self:NavigateToRoute("boss.guide", { encounterId = encounter.id, section = "overview" })
            else
                self:ShowBossGuide(encounter.id)
            end
        else
            self:Print("Target a supported boss or use /coach guide <boss>.")
        end
    elseif cmd == "role" then
        if self:SetMainRole(words[2]) then
            self:Print("Main role set to " .. self:GetRoleLabel(self:GetMainRole()) .. ".")
            self:RefreshBossGuide()
        else
            self:Print("Usage: /coach role <auto|tank|healer|melee|ranged>")
        end
    elseif cmd == "rolepack" or cmd == "myrole" or cmd == "selfrole" then
        local requestedRole = tostring(words[2] or ""):lower()
        local encounterStart = 2
        if requestedRole == "auto" or requestedRole == "tank" or requestedRole == "healer" or requestedRole == "melee" or requestedRole == "ranged" then
            self:SetMainRole(requestedRole)
            self:Print("Personal role pack set to " .. self:GetRoleLabel(self:GetMainRole()) .. ".")
            encounterStart = 3
        elseif words[2] then
            self:Print("Keeping current role pack: " .. self:GetRoleLabel(self:GetMainRole()) .. ".")
        end
        local encounter = resolveEncounterFromWords(words, encounterStart)
        local role = self:GetMainRole()
        if self.RefreshBossGuide then
            self:RefreshBossGuide()
        end
        self:NavigateToRoute("tools.rolepager", encounter and { encounterId = encounter.id, role = role } or { role = role })
    elseif cmd == "erole" or cmd == "encounterrole" then
        local role = Utils.JoinFrom(words, 2)
        self:SetEncounterRole(role ~= "" and role or "None")
        self:Print("Encounter role set to " .. (role ~= "" and role or "None") .. ".")
        self:RefreshBossGuide()
    elseif cmd == "position" or cmd == "pos" then
        local position = Utils.JoinFrom(words, 2)
        self:SetPosition(position)
        self:Print("Position set to " .. (position ~= "" and position or "blank") .. ".")
        self:RefreshBossGuide()
    elseif cmd == "level" or cmd == "detail" then
        if self:SetDetailLevel(words[2]) then
            self:Print("Detail level set to " .. self:GetDetailLevel() .. ".")
        else
            self:Print("Usage: /coach level <new|normal|expert>")
        end
    elseif cmd == "newplayer" then
        local value = tostring(words[2] or ""):lower()
        if value == "off" or value == "false" or value == "0" then
            self:SetDetailLevel("normal")
            self:Print("New Player Mode off.")
        else
            self:SetDetailLevel("new")
            self:Print("New Player Mode on.")
        end
    elseif cmd == "dbm" or cmd == "compat" then
        if self:SetCompatibilityMode(words[2]) then
            self:Print("Compatibility mode: " .. self:GetCompatibilitySummary() .. ".")
        else
            self:Print("Usage: /coach dbm <coach|timers|full>")
        end
    elseif cmd == "test" then
        local encounter, mechanic = parseEncounterAndAbility(words, 2)
        if words[2] and not words[3] then
            self:RunNamedTestScenario(words[2])
        elseif encounter and mechanic ~= "" then
            self:TriggerAbility(encounter.id, mechanic)
        else
            self:Print("Usage: /coach test <boss> <mechanic>")
        end
    elseif cmd == "ghost" then
        self:ShowTeronGhostTrainer()
    elseif cmd == "panic" or cmd == "what" then
        self:ShowPanicInstruction()
    elseif cmd == "prep" or cmd == "prepull" then
        local encounter = self.selectedEncounterId and self:GetEncounter(self.selectedEncounterId) or self:GetActiveEncounter()
        self:NavigateToRoute("tools.prepull", encounter and { encounterId = encounter.id } or nil)
    elseif cmd == "wipe" then
        self:ShowWipeCoach()
    elseif cmd == "progress" or cmd == "learning" then
        local encounter = words[2] and self:FindEncounterByAlias(Utils.JoinFrom(words, 2)) or nil
        self:PrintLearningSummary(encounter and encounter.id or nil)
    elseif cmd == "keys" or cmd == "keybind" then
        self:ShowKeybindHelper()
    elseif cmd == "assignboard" or cmd == "board" then
        local encounter = self.selectedEncounterId and self:GetEncounter(self.selectedEncounterId) or self:GetActiveEncounter()
        self:NavigateToRoute("tools.assignments", encounter and { encounterId = encounter.id } or nil)
    elseif cmd == "settings" or cmd == "options" then
        self:NavigateToRoute("tools.settings")
    elseif cmd == "history" then
        local encounter = self.selectedEncounterId and self:GetEncounter(self.selectedEncounterId) or self:GetActiveEncounter()
        self:NavigateToRoute("tools.history", encounter and { encounterId = encounter.id } or nil)
    elseif cmd == "validate" or cmd == "validation" then
        local encounter = self.selectedEncounterId and self:GetEncounter(self.selectedEncounterId) or self:GetActiveEncounter()
        self:NavigateToRoute("tools.validation", encounter and { encounterId = encounter.id } or nil)
    elseif cmd == "audit" or cmd == "dataaudit" then
        self:PrintDataAudit()
    elseif cmd == "review" or cmd == "raidreview" then
        if self.NavigateToRoute then
            self:NavigateToRoute("tools.review")
        elseif self.ShowRaidNightReviewInFrame then
            self:ShowRaidNightReviewInFrame()
        else
            self:PrintRaidNightReview()
        end
    elseif cmd == "palette" or cmd == "command" or cmd == "commands" then
        local query = Utils.JoinFrom(words, 2)
        self:NavigateToRoute("tools.palette", { query = query })
    elseif cmd == "live" or cmd == "dashboard" or cmd == "now" then
        self:NavigateToRoute("live.dashboard")
    elseif cmd == "memory" or cmd == "raidmemory" or cmd == "roster" or cmd == "raids" or cmd == "raidhistory" then
        if self.NavigateToRoute then
            local routeId = (cmd == "raids" or cmd == "raidhistory") and "memory.sessions" or "memory.home"
            self:NavigateToRoute(routeId)
        elseif self.ShowRaidMemoryInFrame then
            self:ShowRaidMemoryInFrame()
        elseif self.PrintRaidMemorySummary then
            self:PrintRaidMemorySummary()
        end
    elseif cmd == "intel" or cmd == "raidintel" or cmd == "memoryintel" then
        if self.NavigateToRoute then
            self:NavigateToRoute("memory.intel")
        elseif self.ShowRaidMemoryIntelligence then
            self:ShowRaidMemoryIntelligence()
        else
            self:Print("Raid Memory intelligence UI is not loaded.")
        end
    elseif cmd == "attendance" or cmd == "calendar" or cmd == "raidcalendar" then
        self:NavigateToRoute("memory.attendance")
    elseif cmd == "council" or cmd == "lootcouncil" or cmd == "lootboard" then
        local raidId = words[2] and self:FindRaidByInstance(Utils.JoinFrom(words, 2)) or (self.GetCurrentRaidId and self:GetCurrentRaidId() or nil)
        self:NavigateToRoute("memory.council", raidId and { raidId = raidId } or nil)
    elseif cmd == "warnings" or cmd == "warns" or cmd == "toxiclist" then
        self:NavigateToRoute("memory.warnings")
    elseif cmd == "wishlist" or cmd == "wishes" or cmd == "softreserve" or cmd == "softreserves" then
        if self.NavigateToRoute then
            self:NavigateToRoute("memory.wishlist")
        elseif self.ShowRaidMemoryWishlist then
            self:ShowRaidMemoryWishlist()
        else
            self:Print("Raid Memory wishlist UI is not loaded.")
        end
    elseif cmd == "profile" or cmd == "playerprofile" then
        local query = Utils.JoinFrom(words, 2)
        if query ~= "" and self.NavigateToRoute then
            self:NavigateToRoute("memory.player", { playerName = query })
        elseif query ~= "" and self.ShowRaidMemoryPlayerProfile then
            self:ShowRaidMemoryPlayerProfile(query)
        else
            self:Print("Usage: /coach profile <player>")
        end
    elseif cmd == "tag" or cmd == "player" then
        local ok, message = self:SetRaidMemoryTag(words[2], words[3], Utils.JoinFrom(words, 4))
        self:Print(message)
        if ok and self.NavigateToRoute then
            self:NavigateToRoute("memory.home", nil, { replace = true })
        elseif ok and self.ShowRaidMemoryInFrame then
            self:ShowRaidMemoryInFrame()
        end
    elseif cmd == "toxic" then
        local ok, message = self:SetRaidMemoryTag(words[2], "toxic", Utils.JoinFrom(words, 3))
        self:Print(message)
        if ok and self.NavigateToRoute then
            self:NavigateToRoute("memory.home", nil, { replace = true })
        elseif ok and self.ShowRaidMemoryInFrame then
            self:ShowRaidMemoryInFrame()
        end
    elseif cmd == "wish" or cmd == "reserve" then
        local playerName, itemValue, note = parseWishlistCommand(raw)
        local ok, message = self:SetRaidMemoryWishlist(playerName, itemValue, note)
        self:Print(message)
        if ok and self.NavigateToRoute then
            self:NavigateToRoute("memory.wishlist")
        elseif ok and self.ShowRaidMemoryWishlist then
            self:ShowRaidMemoryWishlist()
        end
    elseif cmd == "unwish" or cmd == "unreserve" or cmd == "clearwish" then
        local playerName, itemValue = parseWishlistCommand(raw)
        local ok, message = self:ClearRaidMemoryWishlist(playerName, itemValue)
        self:Print(message)
        if ok and self.NavigateToRoute then
            self:NavigateToRoute("memory.wishlist")
        elseif ok and self.ShowRaidMemoryWishlist then
            self:ShowRaidMemoryWishlist()
        end
    elseif cmd == "preset" or cmd == "wishpreset" or cmd == "bis" then
        local subcmd = tostring(words[2] or "open"):lower()
        if subcmd == "save" then
            local ok, message = self:SaveRaidMemoryWishlistPreset(words[3], Utils.JoinFrom(words, 4))
            self:Print(message)
            if ok then
                self:NavigateToRoute("memory.wishlist")
            end
        elseif subcmd == "apply" then
            local ok, message = self:ApplyRaidMemoryWishlistPreset(words[3], Utils.JoinFrom(words, 4))
            self:Print(message)
            if ok then
                self:NavigateToRoute("memory.wishlist")
            end
        elseif subcmd == "delete" or subcmd == "remove" then
            local ok, message = self:DeleteRaidMemoryWishlistPreset(words[3])
            self:Print(message)
            if ok then
                self:NavigateToRoute("memory.wishlist")
            end
        else
            self:NavigateToRoute("memory.wishlist")
        end
    elseif cmd == "enhance" or cmd == "enhancement" then
        local ok, message = self:SetEnhancementDisplayName(words[2] or "enchant", words[3], Utils.JoinFrom(words, 4))
        self:Print(message)
        if ok then
            self:NavigateToRoute("tools.personalprep")
        end
    elseif cmd == "raidexport" or cmd == "exportraid" or cmd == "sessionexport" then
        if self.NavigateToRoute then
            self:NavigateToRoute("memory.export", { format = words[2] or "discord" })
        elseif self.ShowRaidMemoryExport then
            self:ShowRaidMemoryExport()
        elseif self.PrintRaidMemorySessionExport then
            self:PrintRaidMemorySessionExport()
        else
            self:Print("Raid export is not loaded.")
        end
    elseif cmd == "backup" or cmd == "databackup" or cmd == "savedata" then
        local subcmd = tostring(words[2] or "open"):lower()
        if subcmd == "save" or subcmd == "snapshot" then
            local backup = self:SaveRaidMemoryBackupSnapshot()
            self:Print("Backup snapshot saved: " .. tostring(backup and backup.size or 0) .. " characters.")
            self:NavigateToRoute("tools.backup")
        elseif subcmd == "print" or subcmd == "export" then
            for _, line in ipairs(self:GetRaidMemoryBackupLines(360)) do
                self:Print(line)
            end
            self:NavigateToRoute("tools.backup")
        elseif subcmd == "import" then
            local ok, message = self:ImportRaidMemoryBackup(Utils.JoinFrom(words, 3))
            self:Print(message)
            self:NavigateToRoute("tools.backup")
        else
            self:NavigateToRoute("tools.backup")
        end
    elseif cmd == "raidnote" or cmd == "sessionnote" then
        local note = Utils.Trim(raw:gsub("^%S+%s*", ""))
        local ok, message = self:SetRaidMemorySessionNote(nil, note)
        self:Print(message)
        if ok and self.NavigateToRoute then
            self:NavigateToRoute("memory.export")
        elseif ok and self.ShowRaidMemoryInFrame then
            self:ShowRaidMemoryInFrame()
        end
    elseif cmd == "lootimport" or cmd == "gargulimport" then
        if self.RecordRaidMemoryRoster then
            self:RecordRaidMemoryRoster("loot import")
        end
        local _, message = self:ImportRecentGargulAwards(tonumber(words[2]) or 12)
        self:Print(message)
        if self.NavigateToRoute then
            self:NavigateToRoute("memory.loot")
        elseif self.ShowRaidMemoryInFrame then
            self:ShowRaidMemoryInFrame()
        end
    elseif cmd == "loot" or cmd == "item" or cmd == "lootintel" then
        local query = raw:gsub("^%S+%s*", "")
        if self.PrintLootIntel then
            self:PrintLootIntel(query)
        else
            self:Print("Loot intelligence is not loaded.")
        end
    elseif cmd == "plan" or cmd == "pullplan" then
        local encounter = words[2] and self:FindEncounterByAlias(Utils.JoinFrom(words, 2)) or self:GetActiveEncounter()
        if not encounter and self.selectedEncounterId then
            encounter = self:GetEncounter(self.selectedEncounterId)
        end
        if self.ShowPullPlanInFrame then
            self:NavigateToRoute("tools.pullplan", encounter and { encounterId = encounter.id } or nil)
        else
            self:PrintPullPlan(encounter)
        end
    elseif cmd == "transition" or cmd == "transitions" then
        self:ReplayEncounterTransitions(Utils.JoinFrom(words, 2))
    elseif cmd == "record" or cmd == "recorder" then
        local subcmd = tostring(words[2] or "status"):lower()
        if subcmd == "on" or subcmd == "start" then
            self:SetLiveRecorderEnabled(true)
            self:Print("Live recorder ON. Pull data will collect unknown spell/NPC signals.")
        elseif subcmd == "off" or subcmd == "stop" then
            self:SetLiveRecorderEnabled(false)
            self:Print("Live recorder OFF.")
        elseif subcmd == "clear" or subcmd == "reset" then
            self:ClearLiveRecorder()
            self:Print("Live recorder data cleared.")
        elseif subcmd == "open" or subcmd == "ui" or subcmd == "analysis" then
            if self.NavigateToRoute then
                self:NavigateToRoute("tools.recorder")
            elseif self.ShowRecorderAnalysisInFrame then
                self:ShowRecorderAnalysisInFrame()
            else
                self:PrintRecorderSummary()
            end
        else
            self:PrintRecorderSummary()
        end
    elseif cmd == "coverage" or cmd == "assignments" then
        local encounter = words[2] and self:FindEncounterByAlias(Utils.JoinFrom(words, 2)) or self:GetActiveEncounter()
        if not encounter and self.selectedEncounterId then
            encounter = self:GetEncounter(self.selectedEncounterId)
        end
        if encounter then
            for _, line in ipairs(self:GetAssignmentCoverageLines(encounter, 12)) do
                self:Print(line)
            end
        else
            self:Print("Usage: /coach coverage <boss>")
        end
    elseif cmd == "job" or cmd == "myjob" then
        local encounter = words[2] and self:FindEncounterByAlias(Utils.JoinFrom(words, 2)) or self:GetActiveEncounter()
        if not encounter and self.selectedEncounterId then
            encounter = self:GetEncounter(self.selectedEncounterId)
        end
        if encounter then
            for _, line in ipairs(self:GetMyJobSummaryLines(encounter, self:BuildPlayerContext(encounter), nil, nil, 10)) do
                self:Print(line)
            end
        else
            self:Print("Usage: /coach job <boss>")
        end
    elseif cmd == "damage" or cmd == "truth" then
        local encounter = words[2] and self:FindEncounterByAlias(Utils.JoinFrom(words, 2)) or self:GetActiveEncounter()
        if not encounter and self.selectedEncounterId then
            encounter = self:GetEncounter(self.selectedEncounterId)
        end
        if encounter then
            for _, line in ipairs(self:GetDamageTruthLines(encounter, nil, nil, 12)) do
                self:Print(line)
            end
        else
            self:Print("Usage: /coach damage <boss>")
        end
    elseif cmd == "model" or cmd == "modelcal" then
        local field = tostring(words[2] or ""):lower()
        if field == "open" or field == "ui" or field == "screen" or field == "status" then
            if self.NavigateToRoute then
                local encounter = self.selectedEncounterId and self:GetEncounter(self.selectedEncounterId) or self:GetActiveEncounter()
                self:NavigateToRoute("tools.modelcal", encounter and { encounterId = encounter.id } or nil)
            elseif self.ShowModelCalibrationInFrame then
                self:ShowModelCalibrationInFrame()
            else
                self:PrintModelCalibration()
            end
            return
        end
        local value = tostring(words[3] or ""):lower()
        local delta = tonumber(value)
        if not delta then
            if value == "+" or value == "plus" then
                delta = (field == "rotate" or field == "rotation") and 0.12 or ((field == "zoom" or field == "distance") and 0.15 or 0.04)
            elseif value == "-" or value == "minus" then
                delta = (field == "rotate" or field == "rotation") and -0.12 or ((field == "zoom" or field == "distance") and -0.15 or -0.04)
            else
                delta = 0
            end
        end
        local ok, message = self:AdjustCurrentModelTuning(field, delta)
        self:Print(message)
        if ok then
            self:RefreshBossGuide()
        end
    elseif cmd == "quality" or cmd == "dataquality" or cmd == "bossquality" then
        self:NavigateToRoute("tools.quality")
    elseif cmd == "compare" or cmd == "guidecompare" then
        local left = words[2] and self:FindRaidByInstance(words[2]) or (self.raidOrder and self.raidOrder[1])
        local rightQuery = Utils.JoinFrom(words, 3)
        local right = rightQuery ~= "" and self:FindRaidByInstance(rightQuery) or (self.raidOrder and self.raidOrder[2]) or left
        self:NavigateToRoute("tools.compare", { leftRaidId = left, rightRaidId = right })
    elseif cmd == "personalprep" or cmd == "ready" then
        self:NavigateToRoute("tools.personalprep")
    elseif cmd == "timeline" then
        local encounter = words[2] and self:FindEncounterByAlias(Utils.JoinFrom(words, 2)) or self:GetActiveEncounter()
        if not encounter and self.selectedEncounterId then
            encounter = self:GetEncounter(self.selectedEncounterId)
        end
        self:NavigateToRoute("tools.timeline", encounter and { encounterId = encounter.id } or nil)
    elseif cmd == "pullreplay" or cmd == "replaypull" or cmd == "pulltimeline" then
        local encounter = words[2] and self:FindEncounterByAlias(Utils.JoinFrom(words, 2)) or self:GetActiveEncounter()
        if not encounter and self.selectedEncounterId then
            encounter = self:GetEncounter(self.selectedEncounterId)
        end
        self:NavigateToRoute("tools.pullreplay", encounter and { encounterId = encounter.id } or nil)
    elseif cmd == "assignsuggest" or cmd == "suggestassign" or cmd == "autosuggest" then
        local encounter = words[2] and self:FindEncounterByAlias(Utils.JoinFrom(words, 2)) or self:GetActiveEncounter()
        if not encounter and self.selectedEncounterId then
            encounter = self:GetEncounter(self.selectedEncounterId)
        end
        self:NavigateToRoute("tools.assignsuggest", encounter and { encounterId = encounter.id } or nil)
    elseif cmd == "assignmentdiff" or cmd == "assigndiff" or cmd == "diffassign" then
        local encounter = words[2] and self:FindEncounterByAlias(Utils.JoinFrom(words, 2)) or self:GetActiveEncounter()
        if not encounter and self.selectedEncounterId then
            encounter = self:GetEncounter(self.selectedEncounterId)
        end
        self:NavigateToRoute("tools.assignmentdiff", encounter and { encounterId = encounter.id } or nil)
    elseif cmd == "readiness" or cmd == "readycheck" or cmd == "readyscore" then
        local encounter = words[2] and self:FindEncounterByAlias(Utils.JoinFrom(words, 2)) or self:GetActiveEncounter()
        if not encounter and self.selectedEncounterId then
            encounter = self:GetEncounter(self.selectedEncounterId)
        end
        self:NavigateToRoute("tools.readiness", encounter and { encounterId = encounter.id } or nil)
    elseif cmd == "commandmode" or cmd == "raidcommand" or cmd == "command" then
        local encounter = words[2] and self:FindEncounterByAlias(Utils.JoinFrom(words, 2)) or self:GetActiveEncounter()
        if not encounter and self.selectedEncounterId then
            encounter = self:GetEncounter(self.selectedEncounterId)
        end
        self:NavigateToRoute("tools.commandmode", encounter and { encounterId = encounter.id } or nil)
    elseif cmd == "commander" or cmd == "betweenpull" or cmd == "nextpull" then
        local encounter = words[2] and self:FindEncounterByAlias(Utils.JoinFrom(words, 2)) or self:GetActiveEncounter()
        if not encounter and self.selectedEncounterId then
            encounter = self:GetEncounter(self.selectedEncounterId)
        end
        self:NavigateToRoute("tools.commander", encounter and { encounterId = encounter.id } or nil)
    elseif cmd == "announce" or cmd == "announcer" or cmd == "officerannounce" then
        local encounter = words[2] and self:FindEncounterByAlias(Utils.JoinFrom(words, 2)) or self:GetActiveEncounter()
        if not encounter and self.selectedEncounterId then
            encounter = self:GetEncounter(self.selectedEncounterId)
        end
        self:NavigateToRoute("tools.announcer", encounter and { encounterId = encounter.id } or nil)
    elseif cmd == "comp" or cmd == "raidcomp" or cmd == "composition" then
        local encounter = words[2] and self:FindEncounterByAlias(Utils.JoinFrom(words, 2)) or self:GetActiveEncounter()
        if not encounter and self.selectedEncounterId then
            encounter = self:GetEncounter(self.selectedEncounterId)
        end
        self:NavigateToRoute("tools.comp", encounter and { encounterId = encounter.id } or nil)
    elseif cmd == "autofill" or cmd == "assignfill" or cmd == "autoassign" then
        local encounter = words[2] and self:FindEncounterByAlias(Utils.JoinFrom(words, 2)) or self:GetActiveEncounter()
        if not encounter and self.selectedEncounterId then
            encounter = self:GetEncounter(self.selectedEncounterId)
        end
        self:NavigateToRoute("tools.autofill", encounter and { encounterId = encounter.id } or nil)
    elseif cmd == "raidplan" or cmd == "nightplan" or cmd == "tonight" then
        local query = Utils.JoinFrom(words, 2)
        local raidId = query ~= "" and self:FindRaidByInstance(query) or (self.GetCurrentRaidId and self:GetCurrentRaidId() or nil)
        if raidId then
            local ok, message = self:SetRaidNightPlan(raidId)
            self:Print(message)
            self:NavigateToRoute("tools.raidplan", { raidId = raidId })
        else
            self:NavigateToRoute("tools.raidplan")
        end
    elseif cmd == "heatmap" or cmd == "mistakes" or cmd == "mistake" then
        self:NavigateToRoute("tools.heatmap")
    elseif cmd == "lootpriority" or cmd == "lootprio" or cmd == "prio" then
        local query = raw:gsub("^%S+%s*", "")
        self:NavigateToRoute("tools.lootpriority", query ~= "" and { itemValue = query } or nil)
    elseif cmd == "lootbrowser" or cmd == "atlasloot" or cmd == "lootgrid" then
        local query = Utils.JoinFrom(words, 2)
        local raidId = query ~= "" and self:FindRaidByInstance(query) or (self.GetCurrentRaidId and self:GetCurrentRaidId() or nil)
        self:NavigateToRoute("tools.lootbrowser", raidId and { raidId = raidId } or nil)
    elseif cmd == "lootdecision" or cmd == "lootcard" or cmd == "itemcard" then
        local query = raw:gsub("^%S+%s*", "")
        self:NavigateToRoute("tools.lootdecision", query ~= "" and { itemValue = query } or nil)
    elseif cmd == "loothistory" or cmd == "itemhistory" or cmd == "drophistory" then
        local query = raw:gsub("^%S+%s*", "")
        self:NavigateToRoute("tools.loothistory", query ~= "" and { itemValue = query } or nil)
    elseif cmd == "gearaudit" or cmd == "auditgear" then
        local query = Utils.JoinFrom(words, 2)
        self:NavigateToRoute("tools.gearaudit", query ~= "" and { playerName = query } or nil)
    elseif cmd == "upgrades" or cmd == "upgradefinder" then
        local query = Utils.JoinFrom(words, 2)
        self:NavigateToRoute("tools.upgrades", query ~= "" and { playerName = query } or nil)
    elseif cmd == "coreraiders" or cmd == "corescore" or cmd == "reliability" then
        self:NavigateToRoute("tools.coreraiders")
    elseif cmd == "bossprogress" or cmd == "progression" or cmd == "farm" then
        local query = Utils.JoinFrom(words, 2)
        local raidId = query ~= "" and self:FindRaidByInstance(query) or (self.GetCurrentRaidId and self:GetCurrentRaidId() or nil)
        self:NavigateToRoute("tools.bossprogress", raidId and { raidId = raidId } or nil)
    elseif cmd == "practice" or cmd == "drill" or cmd == "trainer" then
        local encounter = words[2] and self:FindEncounterByAlias(Utils.JoinFrom(words, 2)) or self:GetActiveEncounter()
        if not encounter and self.selectedEncounterId then
            encounter = self:GetEncounter(self.selectedEncounterId)
        end
        self:NavigateToRoute("tools.practice", encounter and { encounterId = encounter.id } or nil)
    elseif cmd == "accountability" or cmd == "accountable" or cmd == "mechanicaccountability" then
        self:NavigateToRoute("tools.accountability")
    elseif cmd == "postraid" or cmd == "afterraid" or cmd == "afteraction" then
        self:NavigateToRoute("tools.postraid")
    elseif cmd == "postreport" or cmd == "raidreport" or cmd == "discordreport" then
        self:NavigateToRoute("tools.postreport")
    elseif cmd == "dataeditor" or cmd == "bosseditor" or cmd == "editboss" then
        local encounter = words[2] and self:FindEncounterByAlias(Utils.JoinFrom(words, 2)) or self:GetActiveEncounter()
        if not encounter and self.selectedEncounterId then
            encounter = self:GetEncounter(self.selectedEncounterId)
        end
        self:NavigateToRoute("tools.dataeditor", encounter and { encounterId = encounter.id } or nil)
    elseif cmd == "workbench" or cmd == "dataworkbench" or cmd == "qualityworkbench" then
        local encounter = words[2] and self:FindEncounterByAlias(Utils.JoinFrom(words, 2)) or nil
        self:NavigateToRoute("tools.workbench", encounter and { encounterId = encounter.id } or nil)
    elseif cmd == "risk" or cmd == "playerrisk" then
        self:NavigateToRoute("tools.risk")
    elseif cmd == "riskoverlay" then
        if self.TogglePlayerRiskOverlay then
            self:TogglePlayerRiskOverlay()
        else
            self:Print("Player risk overlay UI is not loaded.")
        end
    elseif cmd == "healers" or cmd == "healermana" or cmd == "manapanel" then
        local action = tostring(words[2] or "open"):lower()
        if action == "on" or action == "show" then
            if self.ShowHealerManaPanel then
                self:ShowHealerManaPanel(true)
            else
                self:SetSetting("showHealerManaPanel", true)
                if self.CreateHealerManaPanel then self:CreateHealerManaPanel() end
                if self.RefreshHealerManaPanel then self:RefreshHealerManaPanel() end
            end
            self:Print("Healer mana panel shown.")
        elseif action == "off" or action == "hide" then
            if self.HideHealerManaPanel then
                self:HideHealerManaPanel()
            else
                self:SetSetting("showHealerManaPanel", false)
                if self.HealerManaPanel then self.HealerManaPanel:Hide() end
            end
            self:Print("Healer mana panel hidden.")
        elseif action == "dps" or action == "damage" then
            if self.SetHealerManaPanelMode then self:SetHealerManaPanelMode("dps") end
            if self.ShowHealerManaPanel then self:ShowHealerManaPanel(true) end
            self:Print("Live panel set to DPS mode.")
        elseif action == "heal" or action == "healer" or action == "mana" then
            if self.SetHealerManaPanelMode then self:SetHealerManaPanelMode("healers") end
            if self.ShowHealerManaPanel then self:ShowHealerManaPanel(true) end
            self:Print("Live panel set to healer mode.")
        elseif action == "alerts" then
            local enabled = tostring(words[3] or ""):lower()
            if enabled == "on" then
                self:SetSetting("healerManaAlerts", true)
            elseif enabled == "off" then
                self:SetSetting("healerManaAlerts", false)
            else
                self:SetSetting("healerManaAlerts", self:GetSetting("healerManaAlerts") == false)
            end
            self:Print("Healer mana alerts " .. (self:GetSetting("healerManaAlerts") == false and "off." or "on."))
        elseif action == "raidwarn" or action == "rw" then
            local enabled = tostring(words[3] or ""):lower()
            if enabled == "on" then
                self:SetSetting("healerManaRaidWarnings", true)
            elseif enabled == "off" then
                self:SetSetting("healerManaRaidWarnings", false)
            else
                self:SetSetting("healerManaRaidWarnings", not self:GetSetting("healerManaRaidWarnings"))
            end
            self:Print("Healer mana raid warnings " .. (self:GetSetting("healerManaRaidWarnings") and "on." or "off."))
        elseif action == "add" or action == "include" then
            local playerName = Utils.JoinFrom(words, 3)
            local _, message = self:SetHealerMonitorManualHealer(playerName, "include")
            self:Print(message)
        elseif action == "remove" or action == "ignore" or action == "exclude" then
            local playerName = Utils.JoinFrom(words, 3)
            local _, message = self:SetHealerMonitorManualHealer(playerName, "exclude")
            self:Print(message)
        elseif action == "clear" then
            local playerName = Utils.JoinFrom(words, 3)
            local _, message = self:SetHealerMonitorManualHealer(playerName, "clear")
            self:Print(message)
        elseif action == "reset" then
            local _, message = self:ClearHealerMonitorManualHealers()
            self:Print(message)
        else
            self:NavigateToRoute("tools.healermana")
        end
    elseif cmd == "mastery" or cmd == "bossmastery" then
        local encounter = words[2] and self:FindEncounterByAlias(Utils.JoinFrom(words, 2)) or self:GetActiveEncounter()
        if not encounter and self.selectedEncounterId then
            encounter = self:GetEncounter(self.selectedEncounterId)
        end
        self:NavigateToRoute("tools.mastery", encounter and { encounterId = encounter.id } or nil)
    elseif cmd == "timelinebar" or cmd == "livetimeline" then
        local subcmd = tostring(words[2] or "open"):lower()
        if subcmd == "toggle" or subcmd == "on" or subcmd == "off" then
            if self.ToggleLiveTimelineBar then
                self:ToggleLiveTimelineBar()
            end
        else
            local encounter = words[2] and self:FindEncounterByAlias(Utils.JoinFrom(words, 2)) or self:GetActiveEncounter()
            if not encounter and self.selectedEncounterId then
                encounter = self:GetEncounter(self.selectedEncounterId)
            end
            self:NavigateToRoute("tools.timelinebar", encounter and { encounterId = encounter.id } or nil)
        end
    elseif cmd == "timerbars" or cmd == "bossbars" or cmd == "trcbars" then
        if self.ToggleEncounterTimerBars then
            self:ToggleEncounterTimerBars()
        else
            self:Print("Encounter timer bar UI is not loaded.")
        end
    elseif cmd == "raidtimer" or cmd == "customtimer" or cmd == "officertimer" or cmd == "timer" then
        local seconds = tonumber(words[2])
        local label = Utils.JoinFrom(words, 3)
        local encounter = self:GetActiveEncounter()
        if not encounter and self.selectedEncounterId then
            encounter = self:GetEncounter(self.selectedEncounterId)
        end
        if not seconds then
            self:NavigateToRoute("tools.timers", encounter and { encounterId = encounter.id } or nil)
        elseif self.CreateCustomEncounterTimer then
            local timer, errorMessage = self:CreateCustomEncounterTimer(encounter, seconds, label)
            if timer then
                self:Print("Officer timer started: " .. tostring(timer.label or label or "Timer") .. " in " .. tostring(seconds) .. "s.")
            else
                self:Print(errorMessage or "Could not start officer timer.")
            end
        else
            self:Print("Timer intelligence module is not loaded.")
        end
    elseif cmd == "pulltimer" or cmd == "pullbar" or cmd == "pull" then
        local seconds = tonumber(words[2]) or 10
        local encounter = self:GetActiveEncounter()
        if not encounter and self.selectedEncounterId then
            encounter = self:GetEncounter(self.selectedEncounterId)
        end
        local ok, message
        if self.StartPullCountdown then
            ok, message = self:StartPullCountdown(seconds, encounter)
        else
            ok, message = false, "Timer intelligence module is not loaded."
        end
        self:Print(message)
    elseif cmd == "break" or cmd == "breakbar" then
        local minutes = tonumber(words[2]) or 5
        local note = Utils.JoinFrom(words, 3)
        local encounter = self:GetActiveEncounter()
        if not encounter and self.selectedEncounterId then
            encounter = self:GetEncounter(self.selectedEncounterId)
        end
        local ok, message
        if self.StartBreakCountdown then
            ok, message = self:StartBreakCountdown(minutes, note, encounter)
        else
            ok, message = false, "Timer intelligence module is not loaded."
        end
        self:Print(message)
    elseif cmd == "timeroption" or cmd == "timeroptions" or cmd == "timeropt" then
        local encounter = self:FindEncounterByAlias(words[2] or "")
        local abilityToken
        local action
        if encounter then
            abilityToken = words[3]
            action = tostring(words[4] or ""):lower()
        else
            encounter = self:GetActiveEncounter()
            if not encounter and self.selectedEncounterId then
                encounter = self:GetEncounter(self.selectedEncounterId)
            end
            abilityToken = words[2]
            action = tostring(words[3] or ""):lower()
        end
        local ability
        local abilityKey = Utils.NormalizeKey(abilityToken or "")
        for _, candidate in ipairs(encounter and encounter.abilities or {}) do
            if Utils.NormalizeKey(candidate.id or "") == abilityKey or Utils.NormalizeKey(candidate.name or ""):find(abilityKey, 1, true) then
                ability = candidate
                break
            end
        end
        if not encounter or not ability or action == "" then
            self:Print("Usage: /coach timeroption <boss?> <ability> <on|off|countdownon|countdownoff>")
        elseif action == "on" or action == "show" then
            self:SetTimerAbilityOption(encounter.id, ability.id, "enabled", true)
            self:Print("Timer enabled: " .. tostring(ability.name) .. ".")
        elseif action == "off" or action == "hide" then
            self:SetTimerAbilityOption(encounter.id, ability.id, "enabled", false)
            self:Print("Timer disabled: " .. tostring(ability.name) .. ".")
        elseif action == "countdownon" or action == "countdown" then
            self:SetTimerAbilityOption(encounter.id, ability.id, "countdown", true)
            self:Print("Countdown enabled: " .. tostring(ability.name) .. ".")
        elseif action == "countdownoff" or action == "silent" then
            self:SetTimerAbilityOption(encounter.id, ability.id, "countdown", false)
            self:Print("Countdown disabled: " .. tostring(ability.name) .. ".")
        else
            self:Print("Unknown timer option action: " .. tostring(action))
        end
    elseif cmd == "timersync" or cmd == "timerrecover" or cmd == "synctimers" then
        local encounter = resolveEncounterFromWords(words, 2)
        local sent = self.RequestEncounterTimerSync and self:RequestEncounterTimerSync()
        self:Print(sent and "Distributed timer recovery requested. Helpers can answer; raid leader is deprioritized." or "Timer recovery request skipped, throttled, or unavailable.")
        self:NavigateToRoute("tools.timers", encounter and { encounterId = encounter.id } or nil)
    elseif cmd == "tears" or cmd == "airburstclick" or cmd == "airburst" then
        local action = tostring(words[2] or "click"):lower()
        local ok, message
        if action == "failed" or action == "fail" or action == "death" or action == "wipe" then
            if self.ApplyLastArchimondeTearsFailureCalibration then
                ok, message = self:ApplyLastArchimondeTearsFailureCalibration()
            else
                ok, message = false, "Mechanic calibration is not loaded."
            end
        elseif action == "share" then
            if self.BroadcastMechanicCalibration and self.GetMechanicCalibrationProfile then
                local profile = self:GetMechanicCalibrationProfile("archimonde:air_burst:tears")
                ok = self:BroadcastMechanicCalibration("archimonde:air_burst:tears", profile)
                message = ok and "Archimonde Tears calibration shared." or "Calibration was not shared: not grouped, disabled, or throttled."
            else
                ok, message = false, "Mechanic calibration is not loaded."
            end
        elseif action == "status" then
            ok = true
            message = self.GetArchimondeTearsCalibrationSummary and self:GetArchimondeTearsCalibrationSummary() or "Mechanic calibration is not loaded."
        elseif tonumber(action) and self.RecordArchimondeTearsManualDelay then
            ok, message = self:RecordArchimondeTearsManualDelay(tonumber(action))
        elseif self.RecordArchimondeTearsClick then
            ok, message = self:RecordArchimondeTearsClick()
        else
            ok, message = false, "Mechanic calibration is not loaded."
        end
        self:Print(message)
        self:NavigateToRoute("tools.timers", { encounterId = "archimonde" })
    elseif cmd == "calibrate" or cmd == "mechaniccal" or cmd == "calibration" then
        local mechanic = Utils.NormalizeKey(words[2] or "")
        local seconds = tonumber(words[3])
        local ok, message
        if mechanic == "archimonde" or mechanic == "tears" or mechanic == "airburst" then
            if seconds and self.RecordArchimondeTearsManualDelay then
                ok, message = self:RecordArchimondeTearsManualDelay(seconds)
            elseif self.GetArchimondeTearsCalibrationSummary then
                ok, message = true, self:GetArchimondeTearsCalibrationSummary()
            else
                ok, message = false, "Mechanic calibration is not loaded."
            end
            self:Print(message)
            self:NavigateToRoute("tools.timers", { encounterId = "archimonde" })
        else
            self:Print("Usage: /coach calibrate archimonde <seconds>")
        end
    elseif cmd == "timerfactory" or cmd == "timerworklist" or cmd == "exacttimers" then
        local encounter = resolveEncounterFromWords(words, 2)
        self:NavigateToRoute("tools.timeraudit", encounter and { encounterId = encounter.id } or nil)
    elseif cmd == "bossmodscore" or cmd == "bossmodhealth" or cmd == "modulehealth" then
        local encounter = resolveEncounterFromWords(words, 2)
        if encounter and self.GetBossModuleHealthScore then
            local score = self:GetBossModuleHealthScore(encounter)
            self:Print("TRC boss-module health for " .. tostring(encounter.name) .. ": " .. tostring(score and score.score or 0) .. "%.")
        end
        self:NavigateToRoute("tools.timers", encounter and { encounterId = encounter.id } or nil)
    elseif cmd == "timerreplay" or cmd == "timerharness" or cmd == "replaytimers" then
        local encounter = resolveEncounterFromWords(words, 2)
        if encounter and self.RunTimerReplayHarness then
            local _, message = self:RunTimerReplayHarness(encounter)
            self:Print(message)
        elseif not encounter then
            self:Print("Choose a boss before running timer replay.")
        end
        self:NavigateToRoute("tools.timers", encounter and { encounterId = encounter.id } or nil)
    elseif cmd == "radar" or cmd == "proximity" or cmd == "proxradar" or cmd == "bossradar" then
        local encounter, query = resolveEncounterFromWords(words, 2)
        if cmd == "radar" and not encounter and query == "" then
            self:NavigateToRoute("tools.riskradar")
        else
            self:NavigateToRoute("tools.timers", encounter and { encounterId = encounter.id } or nil)
        end
    elseif cmd == "miniframes" or cmd == "mechanicframes" or cmd == "bossframes" then
        local encounter = resolveEncounterFromWords(words, 2)
        self:NavigateToRoute("tools.timers", encounter and { encounterId = encounter.id } or nil)
    elseif cmd == "noiseauto" or cmd == "timerautopilot" or cmd == "noisepilot" then
        local action = tostring(words[2] or ""):lower()
        local encounterStart = 2
        if action == "on" or action == "enable" then
            self:SetSetting("timerNoiseAutopilot", true)
            self:Print("Timer noise autopilot enabled.")
            encounterStart = 3
        elseif action == "off" or action == "disable" then
            self:SetSetting("timerNoiseAutopilot", false)
            self:Print("Timer noise autopilot disabled.")
            encounterStart = 3
        elseif action == "refresh" or action == "run" then
            encounterStart = 3
        end
        local encounter = resolveEncounterFromWords(words, encounterStart)
        if encounter and self.RefreshTimerNoiseAutopilot and (action == "refresh" or action == "run") then
            local _, message = self:RefreshTimerNoiseAutopilot(encounter)
            self:Print(message)
        end
        self:NavigateToRoute("tools.timers", encounter and { encounterId = encounter.id } or nil)
    elseif cmd == "migratebigwigs" or cmd == "bigwigsmode" or cmd == "bigwigsready" then
        local encounter = resolveEncounterFromWords(words, 2)
        if encounter and self.GetBossModuleHealthScore then
            local score = self:GetBossModuleHealthScore(encounter)
            self:Print("BigWigs migration check for " .. tostring(encounter.name) .. ": TRC module health " .. tostring(score and score.score or 0) .. "%.")
        end
        self:NavigateToRoute("tools.timers", encounter and { encounterId = encounter.id } or nil)
    elseif cmd == "syncpack" or cmd == "officersync" then
        local query = Utils.JoinFrom(words, 2)
        local raidId = query ~= "" and self:FindRaidByInstance(query) or (self.GetCurrentRaidId and self:GetCurrentRaidId() or nil)
        self:NavigateToRoute("tools.syncpack", raidId and { raidId = raidId } or nil)
    elseif cmd == "cache" or cmd == "itemcache" or cmd == "inspectcache" then
        local action = tostring(words[2] or ""):lower()
        if action == "sync" or action == "share" then
            local message
            if self.RequestItemCacheSync then
                local _
                _, message = self:RequestItemCacheSync(40)
            else
                message = "Cache sync is not loaded."
            end
            self:Print(message)
        elseif action == "resolve" or action == "scan" or action == "refresh" then
            if self.ResolveItemCacheNow then
                self:ResolveItemCacheNow(1200)
            end
        end
        self:NavigateToRoute("tools.cache")
    elseif cmd == "officernotes" or cmd == "officernote" or cmd == "notes" then
        self:NavigateToRoute("tools.officernotes")
    elseif cmd == "checklist" or cmd == "raidchecklist" or cmd == "precheck" then
        local encounter = words[2] and self:FindEncounterByAlias(Utils.JoinFrom(words, 2)) or self:GetActiveEncounter()
        if not encounter and self.selectedEncounterId then
            encounter = self:GetEncounter(self.selectedEncounterId)
        end
        self:NavigateToRoute("tools.checklist", encounter and { encounterId = encounter.id } or nil)
    elseif cmd == "whoneeds" or cmd == "need" or cmd == "needs" then
        local query = raw:gsub("^%S+%s*", "")
        self:NavigateToRoute("tools.whoneeds", query ~= "" and { itemValue = query } or nil)
    elseif cmd == "compareplayers" or cmd == "playercompare" then
        local leftPlayer = words[2] or ""
        local rightPlayer = words[3] or ""
        self:NavigateToRoute("tools.playercompare", { leftPlayer = leftPlayer, rightPlayer = rightPlayer })
    elseif cmd == "rosterdiff" or cmd == "snapshotdiff" then
        self:NavigateToRoute("tools.rosterdiff")
    elseif cmd == "confidence" or cmd == "dataconfidence" then
        local kind = tostring(words[2] or ""):lower()
        local value = Utils.JoinFrom(words, 3)
        if kind == "" then
            self:NavigateToRoute("tools.confidence")
        elseif kind == "item" or kind == "loot" then
            self:NavigateToRoute("tools.confidence", { kind = "item", key = value, itemValue = value })
        elseif kind == "player" then
            self:NavigateToRoute("tools.confidence", { kind = "player", key = value, playerName = value })
        else
            local encounter = self:FindEncounterByAlias(value ~= "" and value or kind)
            self:NavigateToRoute("tools.confidence", encounter and { kind = "boss", key = encounter.id, encounterId = encounter.id } or { kind = "boss", key = value ~= "" and value or kind })
        end
    elseif cmd == "presets" or cmd == "presetexport" then
        local kind = tostring(words[2] or "all"):lower()
        local query = Utils.JoinFrom(words, 3)
        local raidId = query ~= "" and self:FindRaidByInstance(query) or (self.GetCurrentRaidId and self:GetCurrentRaidId() or nil)
        self:NavigateToRoute("tools.presets", { kind = kind, raidId = raidId })
    elseif cmd == "opsboard" or cmd == "ops" then
        local encounter = words[2] and self:FindEncounterByAlias(Utils.JoinFrom(words, 2)) or self:GetActiveEncounter()
        if not encounter and self.selectedEncounterId then
            encounter = self:GetEncounter(self.selectedEncounterId)
        end
        self:NavigateToRoute("tools.opsboard", encounter and { encounterId = encounter.id } or nil)
    elseif cmd == "assignaccount" or cmd == "assignmentaccountability" or cmd == "assignmentscore" then
        local encounter = words[2] and self:FindEncounterByAlias(Utils.JoinFrom(words, 2)) or self:GetActiveEncounter()
        if not encounter and self.selectedEncounterId then
            encounter = self:GetEncounter(self.selectedEncounterId)
        end
        self:NavigateToRoute("tools.assignaccount", encounter and { encounterId = encounter.id } or nil)
    elseif cmd == "lootsession" or cmd == "lootcouncilsession" or cmd == "dropsession" then
        local query = raw:gsub("^%S+%s*", "")
        self:NavigateToRoute("tools.lootsession", query ~= "" and { itemValue = query } or nil)
    elseif cmd == "standby" or cmd == "bench" then
        local subcmd = tostring(words[2] or ""):lower()
        if subcmd == "clear" or subcmd == "remove" then
            local playerName = Utils.JoinFrom(words, 3)
            if playerName ~= "" and self.ClearStandbyPlayer then
                local ok, message = self:ClearStandbyPlayer(playerName)
                self:Print(message)
                self:NavigateToRoute("tools.standby", ok and nil or { playerName = playerName })
            else
                self:NavigateToRoute("tools.standby")
            end
        else
            local playerName = words[2] or ""
            local note = Utils.JoinFrom(words, 3)
            if playerName ~= "" and self.SetStandbyPlayer then
                local ok, message = self:SetStandbyPlayer(playerName, note)
                self:Print(message)
                self:NavigateToRoute("tools.standby", ok and { playerName = playerName } or nil)
            else
                self:NavigateToRoute("tools.standby")
            end
        end
    elseif cmd == "weakness" or cmd == "progressionweakness" or cmd == "weaknesses" then
        local query = Utils.JoinFrom(words, 2)
        local raidId = query ~= "" and self:FindRaidByInstance(query) or (self.GetCurrentRaidId and self:GetCurrentRaidId() or nil)
        self:NavigateToRoute("tools.weakness", raidId and { raidId = raidId } or nil)
    elseif cmd == "rolepager" or cmd == "rolepage" or cmd == "onepager" then
        local roleId = tostring(words[2] or ""):lower()
        local hasRole = roleId == "tank" or roleId == "healer" or roleId == "melee" or roleId == "ranged" or roleId == "special"
        local encounterStart = hasRole and 3 or 2
        local encounter = words[encounterStart] and self:FindEncounterByAlias(Utils.JoinFrom(words, encounterStart)) or self:GetActiveEncounter()
        if not encounter and self.selectedEncounterId then
            encounter = self:GetEncounter(self.selectedEncounterId)
        end
        local params = encounter and { encounterId = encounter.id } or {}
        if hasRole then
            params.role = roleId
        end
        self:NavigateToRoute("tools.rolepager", params)
    elseif cmd == "autoscan" or cmd == "raidscan" or cmd == "startscan" then
        local subcmd = tostring(words[2] or ""):lower()
        if (subcmd == "run" or subcmd == "scan" or subcmd == "now") and self.RunRaidStartAutoScan then
            local ok, message = self:RunRaidStartAutoScan("slash")
            self:Print(message)
        end
        self:NavigateToRoute("tools.autoscan")
    elseif cmd == "wishlistcoverage" or cmd == "wishcoverage" or cmd == "lootcoverage" then
        local query = Utils.JoinFrom(words, 2)
        local raidId = query ~= "" and self:FindRaidByInstance(query) or (self.GetCurrentRaidId and self:GetCurrentRaidId() or nil)
        self:NavigateToRoute("tools.wishlistcoverage", raidId and { raidId = raidId } or nil)
    elseif cmd == "notesurface" or cmd == "noteseverywhere" or cmd == "surfacednotes" then
        self:NavigateToRoute("tools.notesurface")
    elseif cmd == "encounterqa" or cmd == "bossqa" or cmd == "qa" then
        local encounter = words[2] and self:FindEncounterByAlias(Utils.JoinFrom(words, 2)) or self:GetActiveEncounter()
        if not encounter and self.selectedEncounterId then
            encounter = self:GetEncounter(self.selectedEncounterId)
        end
        self:NavigateToRoute("tools.encounterqa", encounter and { encounterId = encounter.id } or nil)
    elseif cmd == "scorecard" or cmd == "raidscorecard" or cmd == "recap" then
        local sessionId = Utils.JoinFrom(words, 2)
        self:NavigateToRoute("tools.scorecard", sessionId ~= "" and { sessionId = sessionId } or nil)
    elseif cmd == "notifications" or cmd == "notifyrules" or cmd == "notificationrules" then
        self:NavigateToRoute("tools.notifications")
    elseif cmd == "readymemory" or cmd == "readychecks" or cmd == "readycheckmemory" then
        self:NavigateToRoute("tools.readymemory")
    elseif cmd == "buffhistory" or cmd == "buffs" or cmd == "buffcompliance" then
        local subcmd = tostring(words[2] or ""):lower()
        local encounterStart = (subcmd == "scan" or subcmd == "now") and 3 or 2
        local encounter = words[encounterStart] and self:FindEncounterByAlias(Utils.JoinFrom(words, encounterStart)) or self:GetActiveEncounter()
        if not encounter and self.selectedEncounterId then
            encounter = self:GetEncounter(self.selectedEncounterId)
        end
        if (subcmd == "scan" or subcmd == "now") and self.RecordBuffComplianceSnapshot then
            local ok, message = self:RecordBuffComplianceSnapshot("slash", encounter)
            self:Print(message)
        end
        self:NavigateToRoute("tools.buffhistory", encounter and { encounterId = encounter.id } or nil)
    elseif cmd == "deathchain" or cmd == "deathanalyzer" or cmd == "deathchains" then
        local playerName = Utils.JoinFrom(words, 2)
        self:NavigateToRoute("tools.deathchain", playerName ~= "" and { playerName = playerName } or nil)
    elseif cmd == "cooldowns" or cmd == "cooldownledger" or cmd == "cdledger" then
        local subcmd = tostring(words[2] or ""):lower()
        if subcmd == "plan" then
            local encounter = words[3] and self:FindEncounterByAlias(words[3]) or self:GetActiveEncounter()
            local label = words[4] or ""
            local note = Utils.JoinFrom(words, 5)
            local ok, message = self:SetCooldownPlan(encounter, label, note)
            self:Print(message)
            self:NavigateToRoute("tools.cooldowns", encounter and { encounterId = encounter.id } or nil)
        else
            local encounter = words[2] and self:FindEncounterByAlias(Utils.JoinFrom(words, 2)) or self:GetActiveEncounter()
            if not encounter and self.selectedEncounterId then
                encounter = self:GetEncounter(self.selectedEncounterId)
            end
            self:NavigateToRoute("tools.cooldowns", encounter and { encounterId = encounter.id } or nil)
        end
    elseif cmd == "trashfarm" or cmd == "btfarm" then
        local subcmd = tostring(words[2] or "open"):lower()
        local function itemAndCount(startIndex)
            local endIndex = #words
            local count = tonumber(words[endIndex])
            if count and endIndex > startIndex then
                endIndex = endIndex - 1
            else
                count = nil
            end
            return joinWords(words, startIndex, endIndex), count
        end
        if subcmd == "start" or subcmd == "begin" then
            local ok, message = self:StartTrashFarm("bt_trash")
            self:Print(message)
        elseif subcmd == "scan" or subcmd == "refresh" then
            local ok, message = self:ScanTrashFarmRoster("slash")
            self:Print(message)
        elseif subcmd == "run" or subcmd == "complete" or subcmd == "nextrun" then
            local ok, message = self:CompleteTrashFarmRun()
            self:Print(message)
        elseif subcmd == "end" or subcmd == "stop" or subcmd == "finish" then
            local ok, message = self:EndTrashFarm()
            self:Print(message)
        elseif subcmd == "sr" or subcmd == "reserve" or subcmd == "softreserve" then
            local playerName = words[3]
            local itemValue, count = itemAndCount(4)
            local ok, message = self:SetTrashFarmReserve(playerName, itemValue, count)
            self:Print(message)
        elseif subcmd == "clearsr" or subcmd == "unreserve" or subcmd == "clearreserve" then
            local playerName = words[3]
            local itemValue = Utils.JoinFrom(words, 4)
            local ok, message = self:ClearTrashFarmReserve(playerName, itemValue)
            self:Print(message)
        elseif subcmd == "award" or subcmd == "win" or subcmd == "loot" then
            local playerName = words[3]
            local itemValue = Utils.JoinFrom(words, 4)
            local ok, message = self:RecordTrashFarmAward(itemValue, playerName, "manual", "slash")
            self:Print(message)
        elseif subcmd == "mark" or subcmd == "marks" then
            local playerName = words[3]
            local count = tonumber(words[4]) or 1
            local ok, message = self:RecordTrashFarmMark(playerName, count, "slash")
            self:Print(message)
        elseif subcmd == "heart" or subcmd == "hearts" then
            local bucket = tostring(words[3] or "auto"):lower()
            local isBucket = bucket == "guild" or bucket == "hr" or bucket == "guildbank" or bucket == "raid" or bucket == "free" or bucket == "player" or bucket == "auto"
            local playerName
            local count
            if isBucket then
                if tonumber(words[4]) then
                    count = tonumber(words[4])
                else
                    playerName = words[4]
                    count = tonumber(words[5])
                end
            else
                playerName = words[3]
                bucket = "auto"
                count = tonumber(words[4])
            end
            local ok, message = self:RecordTrashFarmHeart(bucket, playerName, count, "slash")
            self:Print(message)
        elseif subcmd == "export" or subcmd == "print" then
            local ok, message = self:PrintTrashFarmExport()
            self:Print(message)
        end
        self:NavigateToRoute("tools.trashfarm")
    elseif cmd == "trashroute" or cmd == "trash" or cmd == "routecoach" then
        local query = Utils.JoinFrom(words, 2)
        local raidId = query ~= "" and self:FindRaidByInstance(query) or (self.GetCurrentRaidId and self:GetCurrentRaidId() or nil)
        self:NavigateToRoute("tools.trashroute", raidId and { raidId = raidId } or nil)
    elseif cmd == "pulldiscipline" or cmd == "pacing" or cmd == "breaktimer" then
        local subcmd = tostring(words[2] or ""):lower()
        if subcmd == "break" or subcmd == "start" or subcmd == "startbreak" then
            local ok, message = self:StartBreakTimer(Utils.JoinFrom(words, 3))
            self:Print(message)
        elseif subcmd == "endbreak" or subcmd == "end" or subcmd == "stop" then
            local ok, message = self:EndBreakTimer()
            self:Print(message)
        end
        self:NavigateToRoute("tools.pulldiscipline")
    elseif cmd == "strategyapproval" or cmd == "approveplan" or cmd == "approval" then
        local subcmd = tostring(words[2] or ""):lower()
        if subcmd == "approve" then
            local query = words[3] or ""
            local raidId = query ~= "" and self:FindRaidByInstance(query) or (self.GetCurrentRaidId and self:GetCurrentRaidId() or nil)
            local ok, message = self:ApproveStrategySnapshot(raidId, Utils.JoinFrom(words, 4))
            self:Print(message)
            self:NavigateToRoute("tools.strategyapproval", raidId and { raidId = raidId } or nil)
        else
            local query = Utils.JoinFrom(words, 2)
            local raidId = query ~= "" and self:FindRaidByInstance(query) or (self.GetCurrentRaidId and self:GetCurrentRaidId() or nil)
            self:NavigateToRoute("tools.strategyapproval", raidId and { raidId = raidId } or nil)
        end
    elseif cmd == "signupforecast" or cmd == "signup" or cmd == "attendanceforecast" then
        local query = Utils.JoinFrom(words, 2)
        local raidId = query ~= "" and self:FindRaidByInstance(query) or (self.GetCurrentRaidId and self:GetCurrentRaidId() or nil)
        if #words > 3 and self.SaveSignupForecastText then
            local text = Utils.JoinFrom(words, 3)
            local ok, message = self:SaveSignupForecastText(text)
            self:Print(message)
        end
        self:NavigateToRoute("tools.signupforecast", raidId and { raidId = raidId } or nil)
    elseif cmd == "improvement" or cmd == "playerimprovement" or cmd == "trend" then
        local playerName = Utils.JoinFrom(words, 2)
        self:NavigateToRoute("tools.improvement", playerName ~= "" and { playerName = playerName } or nil)
    elseif cmd == "farmstatus" or cmd == "bossstatus" or cmd == "farm" then
        local status = tostring(words[#words] or ""):lower()
        local hasStatus = status == "progression" or status == "unstable" or status == "farm" or status == "skip" or status == "clear"
        local encounterQuery = hasStatus and joinWords(words, 2, #words - 1) or Utils.JoinFrom(words, 2)
        local encounter = encounterQuery ~= "" and self:FindEncounterByAlias(encounterQuery) or self:GetActiveEncounter()
        if not encounter and self.selectedEncounterId then
            encounter = self:GetEncounter(self.selectedEncounterId)
        end
        if hasStatus then
            local ok, message = self:SetBossFarmStatus(encounter, status, "")
            self:Print(message)
        end
        self:NavigateToRoute("tools.farmstatus", encounter and { encounterId = encounter.id, raidId = encounter.raidId } or nil)
    elseif cmd == "looteconomy" or cmd == "economy" or cmd == "lootfairness" then
        self:NavigateToRoute("tools.looteconomy")
    elseif cmd == "bossqachecklist" or cmd == "strictqa" or cmd == "qachecklist" then
        local encounter = words[2] and self:FindEncounterByAlias(Utils.JoinFrom(words, 2)) or self:GetActiveEncounter()
        if not encounter and self.selectedEncounterId then
            encounter = self:GetEncounter(self.selectedEncounterId)
        end
        self:NavigateToRoute("tools.bossqachecklist", encounter and { encounterId = encounter.id, raidId = encounter.raidId } or nil)
    elseif cmd == "officerdashboard" or cmd == "officer" then
        local encounter = words[2] and self:FindEncounterByAlias(Utils.JoinFrom(words, 2)) or self:GetActiveEncounter()
        if not encounter and self.selectedEncounterId then
            encounter = self:GetEncounter(self.selectedEncounterId)
        end
        local raidId = encounter and encounter.raidId or (self.GetCurrentRaidId and self:GetCurrentRaidId() or nil)
        self:NavigateToRoute("tools.officerdashboard", encounter and { encounterId = encounter.id, raidId = raidId } or (raidId and { raidId = raidId } or nil))
    elseif cmd == "smarttodo" or cmd == "todo" or cmd == "officertodo" then
        local encounter = words[2] and self:FindEncounterByAlias(Utils.JoinFrom(words, 2)) or self:GetActiveEncounter()
        if not encounter and self.selectedEncounterId then
            encounter = self:GetEncounter(self.selectedEncounterId)
        end
        local raidId = encounter and encounter.raidId or (self.GetCurrentRaidId and self:GetCurrentRaidId() or nil)
        self:NavigateToRoute("tools.smarttodo", encounter and { encounterId = encounter.id, raidId = raidId } or (raidId and { raidId = raidId } or nil))
    elseif cmd == "raidcompleteness" or cmd == "completeness" or cmd == "datascore" then
        local query = Utils.JoinFrom(words, 2)
        local raidId = query ~= "" and self:FindRaidByInstance(query) or (self.GetCurrentRaidId and self:GetCurrentRaidId() or nil)
        self:NavigateToRoute("tools.raidcompleteness", raidId and { raidId = raidId } or nil)
    elseif cmd == "officerpackv2" or cmd == "packv2" or cmd == "op2" then
        local query = Utils.JoinFrom(words, 2)
        local raidId = query ~= "" and self:FindRaidByInstance(query) or (self.GetCurrentRaidId and self:GetCurrentRaidId() or nil)
        self:NavigateToRoute("tools.officerpackv2", raidId and { raidId = raidId } or nil)
    elseif cmd == "trustv2" or cmd == "trustscore" or cmd == "trust" then
        local playerName = Utils.JoinFrom(words, 2)
        self:NavigateToRoute("tools.trustv2", playerName ~= "" and { playerName = playerName } or nil)
    elseif cmd == "raidtimeline" or cmd == "nighttimeline" or cmd == "timeline2" then
        local sessionId = Utils.JoinFrom(words, 2)
        self:NavigateToRoute("tools.raidtimeline", sessionId ~= "" and { sessionId = sessionId } or nil)
    elseif cmd == "rosterchurn" or cmd == "churn" then
        local sessionId = Utils.JoinFrom(words, 2)
        self:NavigateToRoute("tools.rosterchurn", sessionId ~= "" and { sessionId = sessionId } or nil)
    elseif cmd == "wishlistconflicts" or cmd == "wishconflicts" or cmd == "lootconflicts" then
        local query = Utils.JoinFrom(words, 2)
        local raidId = query ~= "" and self:FindRaidByInstance(query) or (self.GetCurrentRaidId and self:GetCurrentRaidId() or nil)
        self:NavigateToRoute("tools.wishlistconflicts", raidId and { raidId = raidId } or nil)
    elseif cmd == "autorecap" or cmd == "raidrecap" then
        local sessionId = Utils.JoinFrom(words, 2)
        self:NavigateToRoute("tools.autorecap", sessionId ~= "" and { sessionId = sessionId } or nil)
    elseif cmd == "confidencegate" or cmd == "gate" then
        local encounter = words[2] and self:FindEncounterByAlias(Utils.JoinFrom(words, 2)) or self:GetActiveEncounter()
        if not encounter and self.selectedEncounterId then
            encounter = self:GetEncounter(self.selectedEncounterId)
        end
        self:NavigateToRoute("tools.confidencegate", encounter and { encounterId = encounter.id } or nil)
    elseif cmd == "annotations" or cmd == "annotate" or cmd == "officerannotations" then
        if cmd == "annotate" and words[2] and words[3] and words[4] and self.SetOfficerAnnotation then
            local ok, message = self:SetOfficerAnnotation(words[2], words[3], Utils.JoinFrom(words, 4))
            self:Print(message)
        end
        self:NavigateToRoute("tools.annotations")
    elseif cmd == "navhub" or cmd == "navigation" or cmd == "uxhub" then
        self:NavigateToRoute("tools.navhub")
    elseif cmd == "lootdesk" or cmd == "lootdeskhub" or cmd == "lootworkflow" then
        local query = Utils.JoinFrom(words, 2)
        local raidId = query ~= "" and self:FindRaidByInstance(query) or (self.GetCurrentRaidId and self:GetCurrentRaidId() or nil)
        local params = raidId and { raidId = raidId } or nil
        if query ~= "" and not raidId then
            params = { itemValue = query, section = "council" }
        end
        self:NavigateToRoute("tools.lootdesk", params)
    elseif cmd == "rosterhub" or cmd == "playerhub" or cmd == "rosterworkflow" then
        local query = Utils.JoinFrom(words, 2)
        local raidId = query ~= "" and self:FindRaidByInstance(query) or (self.GetCurrentRaidId and self:GetCurrentRaidId() or nil)
        local params = raidId and { raidId = raidId } or nil
        if query ~= "" and not raidId then
            params = { playerName = query, section = "players" }
        end
        self:NavigateToRoute("tools.rosterhub", params)
    elseif cmd == "reviewhub" or cmd == "raidhub" or cmd == "reviewworkflow" then
        local sessionId = Utils.JoinFrom(words, 2)
        self:NavigateToRoute("tools.reviewhub", sessionId ~= "" and { sessionId = sessionId } or nil)
    elseif cmd == "pullprep" or cmd == "pullprephub" or cmd == "bossworkflow" then
        local query = Utils.JoinFrom(words, 2)
        local encounter = query ~= "" and self:FindEncounterByAlias(query) or (self.GetActiveEncounter and self:GetActiveEncounter() or nil)
        local raidId = (encounter and encounter.raidId) or (query ~= "" and self:FindRaidByInstance(query) or (self.GetCurrentRaidId and self:GetCurrentRaidId() or nil))
        self:NavigateToRoute("tools.pullprephub", encounter and { encounterId = encounter.id, raidId = raidId } or (raidId and { raidId = raidId } or nil))
    elseif cmd == "dataqa" or cmd == "dataqahub" or cmd == "qahub" then
        local query = Utils.JoinFrom(words, 2)
        local encounter = query ~= "" and self:FindEncounterByAlias(query) or nil
        local raidId = (encounter and encounter.raidId) or (query ~= "" and self:FindRaidByInstance(query) or (self.GetCurrentRaidId and self:GetCurrentRaidId() or nil))
        self:NavigateToRoute("tools.dataqahub", encounter and { encounterId = encounter.id, raidId = raidId } or (raidId and { raidId = raidId } or nil))
    elseif cmd == "routesmoke" or cmd == "smoke" then
        if tostring(words[2] or ""):lower() == "run" and self.RunRouteSmokeTest then
            local _, message = self:RunRouteSmokeTest()
            self:Print(message)
        end
        self:NavigateToRoute("tools.routesmoke")
    elseif cmd == "importpreview" or cmd == "previewpack" or cmd == "packpreview" then
        local importString = Utils.JoinFrom(words, 2)
        if importString ~= "" and self.PreviewOfficerPackV2 then
            local _, message = self:PreviewOfficerPackV2(importString)
            self:Print(message)
        end
        self:NavigateToRoute("tools.importpreview")
    elseif cmd == "datasize" or cmd == "savedsize" or cmd == "saveddata" then
        local subcmd = tostring(words[2] or ""):lower()
        if subcmd == "prune" then
            local _, message = self:PruneSavedData(words[3] or "safe")
            self:Print(message)
        elseif subcmd == "safe" or subcmd == "ready" or subcmd == "cooldowns" or subcmd == "pulls" or subcmd == "gargul" or subcmd == "imports" then
            local _, message = self:PruneSavedData(subcmd)
            self:Print(message)
        end
        self:NavigateToRoute("tools.datasize")
    elseif cmd == "raidlock" or cmd == "lockraid" then
        local subcmd = tostring(words[2] or ""):lower()
        if subcmd == "on" or subcmd == "enable" or subcmd == "1" then
            local _, message = self:SetRaidNightLockEnabled(true)
            self:Print(message)
        elseif subcmd == "off" or subcmd == "disable" or subcmd == "0" then
            local _, message = self:SetRaidNightLockEnabled(false)
            self:Print(message)
        elseif subcmd == "toggle" and self.GetRaidNightLockRows then
            local data = self.profile and self.profile.productivity and self.profile.productivity.raidNightLock or {}
            local _, message = self:SetRaidNightLockEnabled(not data.enabled)
            self:Print(message)
        end
        self:NavigateToRoute("tools.raidlock")
    elseif cmd == "gargulcorrelation" or cmd == "gargullink" or cmd == "rolllink" then
        if tostring(words[2] or ""):lower() == "import" then
            local _, message
            if self.ImportRecentGargulAwards then
                _, message = self:ImportRecentGargulAwards(12)
            else
                message = "Gargul import is not loaded."
            end
            self:Print(message)
        end
        self:NavigateToRoute("tools.gargulcorrelation")
    elseif cmd == "bench" or cmd == "benchrotation" or cmd == "benchoptimizer" then
        local query = Utils.JoinFrom(words, 2)
        local raidId = query ~= "" and self:FindRaidByInstance(query) or (self.GetCurrentRaidId and self:GetCurrentRaidId() or nil)
        self:NavigateToRoute("tools.benchoptimizer", raidId and { raidId = raidId } or nil)
    elseif cmd == "strategyhistory" or cmd == "strathistory" or cmd == "pullstrategy" then
        local encounter = words[2] and self:FindEncounterByAlias(Utils.JoinFrom(words, 2)) or self:GetActiveEncounter()
        if not encounter and self.selectedEncounterId then
            encounter = self:GetEncounter(self.selectedEncounterId)
        end
        self:NavigateToRoute("tools.strategyhistory", encounter and { encounterId = encounter.id } or nil)
    elseif cmd == "absences" or cmd == "absencestreaks" or cmd == "streaks" then
        self:NavigateToRoute("tools.absencestreaks")
    elseif cmd == "wishlistaging" or cmd == "wishaging" or cmd == "stalewishlist" then
        self:NavigateToRoute("tools.wishlistaging")
    elseif cmd == "wishconfirm" or cmd == "wishlistconfirm" then
        local playerName, itemValue = words[2], Utils.JoinFrom(words, 3)
        if self.ConfirmWishlistEntry then
            local _, message = self:ConfirmWishlistEntry(playerName, itemValue)
            self:Print(message)
        end
        self:NavigateToRoute("tools.wishlistaging", playerName and itemValue ~= "" and { playerName = playerName, itemValue = itemValue } or nil)
    elseif cmd == "evidencev2" or cmd == "evidence" or cmd == "evidencebadge" then
        local query = Utils.JoinFrom(words, 2)
        local encounter = query ~= "" and self:FindEncounterByAlias(query) or self:GetActiveEncounter()
        local raidId = not encounter and query ~= "" and self:FindRaidByInstance(query) or nil
        if not encounter and not raidId and self.selectedEncounterId then
            encounter = self:GetEncounter(self.selectedEncounterId)
        end
        raidId = raidId or (encounter and encounter.raidId) or (self.GetCurrentRaidId and self:GetCurrentRaidId() or nil)
        self:NavigateToRoute("tools.evidencev2", encounter and { encounterId = encounter.id, raidId = raidId } or (raidId and { raidId = raidId } or nil))
    elseif cmd == "changelog" or cmd == "changes" or cmd == "auditlog" then
        self:NavigateToRoute("tools.changelog")
    elseif cmd == "cmdfav" or cmd == "commandfavorite" or cmd == "commandfavorites" then
        local slot = tonumber(words[2])
        local action = tostring(words[3] or ""):lower()
        if slot and action == "clear" and self.ClearCommandFavoriteSlot then
            local _, message = self:ClearCommandFavoriteSlot(slot)
            self:Print(message)
        elseif slot and words[3] and self.SetCommandFavoriteSlot then
            local _, message = self:SetCommandFavoriteSlot(slot, words[3], nil)
            self:Print(message)
        elseif slot and self.OpenCommandFavoriteSlot then
            local ok, message = self:OpenCommandFavoriteSlot(slot)
            self:Print(message)
            if ok then
                return
            end
        end
        self:NavigateToRoute("tools.commandfavorites", slot and { slot = slot, routeId = action ~= "clear" and words[3] or nil } or nil)
    elseif cmd == "autopilot" or cmd == "raidautopilot" or cmd == "raidflow" then
        local query = Utils.JoinFrom(words, 2)
        local raidId = query ~= "" and self:FindRaidByInstance(query) or (self.GetCurrentRaidId and self:GetCurrentRaidId() or nil)
        self:NavigateToRoute("tools.raidautopilot", raidId and { raidId = raidId } or nil)
    elseif cmd == "autoloot" or cmd == "autolootdecision" then
        local subcmd = tostring(words[2] or ""):lower()
        if subcmd == "on" or subcmd == "enable" or subcmd == "1" then
            local _, message = self:SetAutoOpenLootDecisionEnabled(true)
            self:Print(message)
        elseif subcmd == "off" or subcmd == "disable" or subcmd == "0" then
            local _, message = self:SetAutoOpenLootDecisionEnabled(false)
            self:Print(message)
        elseif subcmd == "reviewed" or subcmd == "clear" or subcmd == "done" then
            local _, message = self:MarkLootDecisionQueueReviewed()
            self:Print(message)
        end
        self:NavigateToRoute("tools.autolootdecision")
    elseif cmd == "strategyversions" or cmd == "strategyversion" or cmd == "stratversions" then
        local subcmd = tostring(words[2] or ""):lower()
        local query = Utils.JoinFrom(words, subcmd == "save" and 3 or 2)
        local raidId = query ~= "" and self:FindRaidByInstance(query) or (self.GetCurrentRaidId and self:GetCurrentRaidId() or nil)
        if subcmd == "save" and self.SaveStrategyVersion then
            local _, message = self:SaveStrategyVersion(raidId, query)
            self:Print(message)
        end
        self:NavigateToRoute("tools.strategyversions", raidId and { raidId = raidId } or nil)
    elseif cmd == "rosterhealth" or cmd == "rosterhp" then
        self:NavigateToRoute("tools.rosterhealth")
    elseif cmd == "gearchanges" or cmd == "gearchange" or cmd == "gearhistory" then
        local playerName = Utils.JoinFrom(words, 2)
        self:NavigateToRoute("tools.gearchanges", playerName ~= "" and { playerName = playerName } or nil)
    elseif cmd == "pullautopsy" or cmd == "autopsy" or cmd == "wipeautopsy" then
        local encounter = words[2] and self:FindEncounterByAlias(Utils.JoinFrom(words, 2)) or self:GetActiveEncounter()
        if not encounter and self.selectedEncounterId then
            encounter = self:GetEncounter(self.selectedEncounterId)
        end
        self:NavigateToRoute("tools.pullautopsy", encounter and { encounterId = encounter.id } or nil)
    elseif cmd == "lootdrama" or cmd == "lootguard" or cmd == "lootdramas" then
        local itemValue = Utils.JoinFrom(words, 2)
        self:NavigateToRoute("tools.lootdrama", itemValue ~= "" and { itemValue = itemValue } or nil)
    elseif cmd == "raidplanner" or cmd == "splitplanner" or cmd == "splits" then
        local query = Utils.JoinFrom(words, 2)
        local raidId = query ~= "" and self:FindRaidByInstance(query) or (self.GetCurrentRaidId and self:GetCurrentRaidId() or nil)
        self:NavigateToRoute("tools.raidplanner", raidId and { raidId = raidId } or nil)
    elseif cmd == "officerrecap" or cmd == "recapwriter" then
        local sessionId = Utils.JoinFrom(words, 2)
        self:NavigateToRoute("tools.officerrecap", sessionId ~= "" and { sessionId = sessionId } or nil)
    elseif cmd == "callouts" or cmd == "calloutboard" or cmd == "bosscallouts" then
        local encounter = words[2] and self:FindEncounterByAlias(Utils.JoinFrom(words, 2)) or self:GetActiveEncounter()
        if not encounter and self.selectedEncounterId then
            encounter = self:GetEncounter(self.selectedEncounterId)
        end
        self:NavigateToRoute("tools.calloutboard", encounter and { encounterId = encounter.id } or nil)
    elseif cmd == "datafixqueue" or cmd == "fixqueue" or cmd == "datafix" then
        local query = Utils.JoinFrom(words, 2)
        local raidId = query ~= "" and self:FindRaidByInstance(query) or (self.GetCurrentRaidId and self:GetCurrentRaidId() or nil)
        self:NavigateToRoute("tools.datafixqueue", raidId and { raidId = raidId } or nil)
    elseif cmd == "timelinereplay" or cmd == "raidreplay" then
        local sessionId = Utils.JoinFrom(words, 2)
        self:NavigateToRoute("tools.timelinereplay", sessionId ~= "" and { sessionId = sessionId } or nil)
    elseif cmd == "commandqueue" or cmd == "cmdqueue" or cmd == "queue" then
        local query = Utils.JoinFrom(words, 2)
        local raidId = query ~= "" and self:FindRaidByInstance(query) or (self.GetCurrentRaidId and self:GetCurrentRaidId() or nil)
        self:NavigateToRoute("tools.commandqueue", raidId and { raidId = raidId } or nil)
    elseif cmd == "itemadoption" or cmd == "adoption" or cmd == "wonitems" then
        local playerName = Utils.JoinFrom(words, 2)
        self:NavigateToRoute("tools.itemadoption", playerName ~= "" and { playerName = playerName } or nil)
    elseif cmd == "timeraudit" or cmd == "timingqa" or cmd == "timerqa" then
        local encounter = words[2] and self:FindEncounterByAlias(Utils.JoinFrom(words, 2)) or self:GetActiveEncounter()
        if not encounter and self.selectedEncounterId then
            encounter = self:GetEncounter(self.selectedEncounterId)
        end
        self:NavigateToRoute("tools.timeraudit", encounter and { encounterId = encounter.id } or nil)
    elseif cmd == "pullready" or cmd == "pullsnapshot" then
        local subcmd = tostring(words[2] or ""):lower()
        local encounter
        local note = ""
        if subcmd == "save" then
            encounter, note = parseEncounterAndAbility(words, 3)
            encounter = encounter or self:GetActiveEncounter()
            if not encounter and self.selectedEncounterId then
                encounter = self:GetEncounter(self.selectedEncounterId)
            end
            if encounter and self.SavePullReadySnapshot then
                local _, message = self:SavePullReadySnapshot(encounter, note)
                self:Print(message)
            end
        else
            encounter = words[2] and self:FindEncounterByAlias(Utils.JoinFrom(words, 2)) or self:GetActiveEncounter()
            if not encounter and self.selectedEncounterId then
                encounter = self:GetEncounter(self.selectedEncounterId)
            end
        end
        self:NavigateToRoute("tools.pullready", encounter and { encounterId = encounter.id } or nil)
    elseif cmd == "lootreceipt" or cmd == "receipt" or cmd == "decisionreceipt" then
        local tail = Utils.Trim(raw:gsub("^%S+%s*", ""))
        local itemValue = findItemLink(tail) or tail:match("^(%S+)")
        local reason = ""
        if itemValue and itemValue ~= "" then
            if itemValue:find("|Hitem:", 1, true) then
                reason = Utils.Trim(tail:gsub(escapePattern(itemValue), "", 1))
            else
                reason = Utils.Trim(tail:gsub("^%S+%s*", ""))
            end
        end
        if itemValue and itemValue ~= "" and reason ~= "" and self.RecordLootDecisionReceipt then
            local _, message = self:RecordLootDecisionReceipt(itemValue, reason, "Awarded")
            self:Print(message)
        end
        self:NavigateToRoute("tools.lootreceipt", itemValue and itemValue ~= "" and { itemValue = itemValue } or nil)
    elseif cmd == "reliabilitytrend" or cmd == "reltrend" or cmd == "playertrend" then
        local playerName = Utils.JoinFrom(words, 2)
        self:NavigateToRoute("tools.reliabilitytrend", playerName ~= "" and { playerName = playerName } or nil)
    elseif cmd == "farmdrift" or cmd == "farmqa" then
        local query = Utils.JoinFrom(words, 2)
        local raidId = query ~= "" and self:FindRaidByInstance(query) or (self.GetCurrentRaidId and self:GetCurrentRaidId() or nil)
        self:NavigateToRoute("tools.farmdrift", raidId and { raidId = raidId } or nil)
    elseif cmd == "raidpace" or cmd == "pacecoach" then
        local sessionId = Utils.JoinFrom(words, 2)
        self:NavigateToRoute("tools.raidpace", sessionId ~= "" and { sessionId = sessionId } or nil)
    elseif cmd == "notetemplate" or cmd == "notetemplates" or cmd == "template" then
        local surface = words[2]
        local key = words[3]
        local templateId = words[4]
        if surface and key and templateId and self.ApplyOfficerNoteTemplate then
            local _, message = self:ApplyOfficerNoteTemplate(surface, key, templateId, Utils.JoinFrom(words, 5))
            self:Print(message)
        end
        self:NavigateToRoute("tools.notetemplates")
    elseif cmd == "sessioncompare" or cmd == "raidcompare" then
        local leftSessionId = words[2]
        local rightSessionId = words[3]
        self:NavigateToRoute("tools.sessioncompare", leftSessionId and { leftSessionId = leftSessionId, rightSessionId = rightSessionId } or nil)
    elseif cmd == "assignmentquality" or cmd == "assignquality" or cmd == "assignmentqa" then
        local query = Utils.JoinFrom(words, 2)
        local encounter = query ~= "" and self:FindEncounterByAlias(query) or self:GetActiveEncounter()
        local raidId = nil
        if not encounter and query ~= "" then
            raidId = self:FindRaidByInstance(query)
        end
        if not encounter and not raidId and self.selectedEncounterId then
            encounter = self:GetEncounter(self.selectedEncounterId)
        end
        raidId = raidId or (encounter and encounter.raidId) or (self.GetCurrentRaidId and self:GetCurrentRaidId() or nil)
        self:NavigateToRoute("tools.assignmentquality", encounter and { encounterId = encounter.id, raidId = raidId } or (raidId and { raidId = raidId } or nil))
    elseif cmd == "raidhealth" or cmd == "healthscore" or cmd == "raidscore" then
        local query = Utils.JoinFrom(words, 2)
        local raidId = query ~= "" and self:FindRaidByInstance(query) or (self.GetCurrentRaidId and self:GetCurrentRaidId() or nil)
        self:NavigateToRoute("tools.raidhealth", raidId and { raidId = raidId } or nil)
    elseif cmd == "enhancements" or cmd == "enhancementnames" or cmd == "gems" or cmd == "enchants" then
        local playerName = Utils.JoinFrom(words, 2)
        self:NavigateToRoute("tools.enhancements", playerName ~= "" and { playerName = playerName } or nil)
    elseif cmd == "resolvequeue" or cmd == "resolvedqueue" or cmd == "queuehistory" then
        local key = words[2]
        local status = words[3]
        if key and status and self.ResolveOfficerQueueItem then
            local _, message = self:ResolveOfficerQueueItem(key, status, Utils.JoinFrom(words, 4))
            self:Print(message)
        end
        self:NavigateToRoute("tools.resolvedqueue")
    elseif cmd == "assignv2" or cmd == "assignmentsv2" or cmd == "bossassignments" then
        local encounter = words[2] and self:FindEncounterByAlias(Utils.JoinFrom(words, 2)) or self:GetActiveEncounter()
        if not encounter and self.selectedEncounterId then
            encounter = self:GetEncounter(self.selectedEncounterId)
        end
        self:NavigateToRoute("tools.assignv2", encounter and { encounterId = encounter.id } or nil)
    elseif cmd == "atlasv2" or cmd == "lootatlasv2" then
        local raidId = words[2] and self:FindRaidByInstance(words[2]) or (self.GetCurrentRaidId and self:GetCurrentRaidId() or nil)
        local mode = words[3] or "all"
        self:NavigateToRoute("tools.lootatlasv2", { raidId = raidId, mode = mode })
    elseif cmd == "playerfilters" or cmd == "profilefilter" or cmd == "profilefilters" then
        local playerName = words[2]
        local raidId = words[3] and self:FindRaidByInstance(words[3]) or nil
        local days = tonumber(words[4])
        self:NavigateToRoute("tools.playerfilters", playerName and { playerName = playerName, raidId = raidId, days = days } or nil)
    elseif cmd == "reviewinbox" or cmd == "raidinbox" or cmd == "postinbox" then
        local sessionId = Utils.JoinFrom(words, 2)
        self:NavigateToRoute("tools.reviewinbox", sessionId ~= "" and { sessionId = sessionId } or nil)
    elseif cmd == "decisions" or cmd == "decisionhistory" then
        self:NavigateToRoute("tools.decisionhistory")
    elseif cmd == "progressionready" or cmd == "progready" or cmd == "readinessv2" then
        local query = Utils.JoinFrom(words, 2)
        local encounter = query ~= "" and self:FindEncounterByAlias(query) or self:GetActiveEncounter()
        local raidId = nil
        if not encounter and query ~= "" then
            raidId = self:FindRaidByInstance(query)
        end
        raidId = raidId or (encounter and encounter.raidId) or (self.GetCurrentRaidId and self:GetCurrentRaidId() or nil)
        self:NavigateToRoute("tools.progressionready", encounter and { encounterId = encounter.id, raidId = raidId } or (raidId and { raidId = raidId } or nil))
    elseif cmd == "datafreshness" or cmd == "freshness" then
        self:NavigateToRoute("tools.datafreshness")
    elseif cmd == "rolesheet" or cmd == "cheatsheet" or cmd == "rolecheatsheet" then
        local encounter, role = parseEncounterAndAbility(words, 2)
        encounter = encounter or self:GetActiveEncounter()
        if not encounter and self.selectedEncounterId then
            encounter = self:GetEncounter(self.selectedEncounterId)
        end
        self:NavigateToRoute("tools.rolecheatsheet", encounter and { encounterId = encounter.id, role = role ~= "" and role or self.mainRole } or { role = role })
    elseif cmd == "exportvariants" or cmd == "exports2" then
        local sessionId = Utils.JoinFrom(words, 2)
        self:NavigateToRoute("tools.exportvariants", sessionId ~= "" and { sessionId = sessionId } or nil)
    elseif cmd == "svguard" or cmd == "savedguard" or cmd == "storageguard" then
        local section = tostring(words[2] or "")
        if section ~= "" and self.PruneSavedData then
            local _, message = self:PruneSavedData(section)
            self:Print(message)
        end
        self:NavigateToRoute("tools.svguard")
    elseif cmd == "bossdatascore" or cmd == "datascore" or cmd == "bossscore" then
        local query = Utils.JoinFrom(words, 2)
        local encounter = query ~= "" and self:FindEncounterByAlias(query) or self:GetActiveEncounter()
        if not encounter and query == "" and self.selectedEncounterId then
            encounter = self:GetEncounter(self.selectedEncounterId)
        end
        local raidId = nil
        if not encounter and query ~= "" then
            raidId = self:FindRaidByInstance(query)
        end
        raidId = raidId or (encounter and encounter.raidId) or (self.GetCurrentRaidId and self:GetCurrentRaidId() or nil)
        self:NavigateToRoute("tools.bossdatascore", encounter and { encounterId = encounter.id, raidId = raidId } or (raidId and { raidId = raidId } or nil))
    elseif cmd == "bisintel" or cmd == "wishlistintel" or cmd == "bis" then
        local playerName = ""
        local raidId
        if words[2] then
            local fullQuery = Utils.JoinFrom(words, 2)
            raidId = self:FindRaidByInstance(fullQuery)
            if not raidId then
                playerName = words[2]
                local raidQuery = Utils.JoinFrom(words, 3)
                raidId = raidQuery ~= "" and self:FindRaidByInstance(raidQuery) or nil
            end
        end
        raidId = raidId or (self.GetCurrentRaidId and self:GetCurrentRaidId() or nil)
        self:NavigateToRoute("tools.bisintel", { playerName = playerName, raidId = raidId })
    elseif cmd == "lootcouncilv2" or cmd == "lcv2" or cmd == "livecouncil" then
        local tail = Utils.Trim(raw:gsub("^%S+%s*", ""))
        local itemValue = findItemLink(tail) or tail
        self:NavigateToRoute("tools.lootcouncilv2", itemValue ~= "" and { itemValue = itemValue } or nil)
    elseif cmd == "timelinev2" or cmd == "raidtimelinev2" or cmd == "tlv2" then
        local sessionId = Utils.JoinFrom(words, 2)
        self:NavigateToRoute("tools.timelinev2", sessionId ~= "" and { sessionId = sessionId } or nil)
    elseif cmd == "riskradar" or cmd == "radar" then
        self:NavigateToRoute("tools.riskradar")
    elseif cmd == "ack" or cmd == "assignmentack" or cmd == "assignack" then
        local encounter, rest = parseEncounterAndAbility(words, 2)
        if not encounter then
            encounter = self:GetActiveEncounter()
            if not encounter and self.selectedEncounterId then
                encounter = self:GetEncounter(self.selectedEncounterId)
            end
            rest = Utils.JoinFrom(words, 2)
        end
        local restWords = Utils.SplitWords(rest or "")
        local playerName = restWords[1]
        local status = restWords[2]
        if encounter and playerName and status and self.SetAssignmentAcknowledgement then
            local _, message = self:SetAssignmentAcknowledgement(encounter, playerName, status, Utils.JoinFrom(restWords, 3))
            self:Print(message)
        end
        self:NavigateToRoute("tools.assignmentack", encounter and { encounterId = encounter.id } or nil)
    elseif cmd == "phasechecklist" or cmd == "phasepull" or cmd == "pullcheck" then
        local encounter = words[2] and self:FindEncounterByAlias(Utils.JoinFrom(words, 2)) or self:GetActiveEncounter()
        if not encounter and self.selectedEncounterId then
            encounter = self:GetEncounter(self.selectedEncounterId)
        end
        self:NavigateToRoute("tools.phasechecklist", encounter and { encounterId = encounter.id } or nil)
    elseif cmd == "rolesheetv2" or cmd == "rolejobsv2" or cmd == "rolev2" then
        local encounter, role = parseEncounterAndAbility(words, 2)
        encounter = encounter or self:GetActiveEncounter()
        if not encounter and self.selectedEncounterId then
            encounter = self:GetEncounter(self.selectedEncounterId)
        end
        self:NavigateToRoute("tools.rolecheatsheetv2", encounter and { encounterId = encounter.id, role = role ~= "" and role or self.mainRole } or { role = role })
    elseif cmd == "repairinbox" or cmd == "datainbox" then
        local query = Utils.JoinFrom(words, 2)
        local raidId = query ~= "" and self:FindRaidByInstance(query) or (self.GetCurrentRaidId and self:GetCurrentRaidId() or nil)
        self:NavigateToRoute("tools.repairinbox", raidId and { raidId = raidId } or nil)
    elseif cmd == "syncv3" or cmd == "officersyncv3" or cmd == "packv3" then
        local subcmd = tostring(words[2] or ""):lower()
        if subcmd == "import" and self.ImportOfficerSyncPackV3 then
            local ok, message = self:ImportOfficerSyncPackV3(Utils.JoinFrom(words, 3))
            self:Print(message)
            self:NavigateToRoute("tools.syncv3")
        elseif (subcmd == "print" or subcmd == "export") and self.ExportOfficerSyncPackV3 then
            local query = Utils.JoinFrom(words, 3)
            local raidId = query ~= "" and self:FindRaidByInstance(query) or (self.GetCurrentRaidId and self:GetCurrentRaidId() or nil)
            self:Print(tostring(self:ExportOfficerSyncPackV3(raidId) or "Choose a raid before exporting Officer Sync v3."))
            self:NavigateToRoute("tools.syncv3", raidId and { raidId = raidId } or nil)
        else
            local query = Utils.JoinFrom(words, 2)
            local raidId = query ~= "" and self:FindRaidByInstance(query) or (self.GetCurrentRaidId and self:GetCurrentRaidId() or nil)
            self:NavigateToRoute("tools.syncv3", raidId and { raidId = raidId } or nil)
        end
    elseif cmd == "compactmode" or cmd == "raidcompact" then
        local value = tostring(words[2] or "open"):lower()
        if value == "on" or value == "true" or value == "1" then
            local _, message = self:SetCompactRaidModeEnabled(true)
            self:Print(message)
        elseif value == "off" or value == "false" or value == "0" then
            local _, message = self:SetCompactRaidModeEnabled(false)
            self:Print(message)
        end
        self:NavigateToRoute("tools.compactmode")
    elseif cmd == "demoharness" or cmd == "demo" then
        local subcmd = tostring(words[2] or "open"):lower()
        if subcmd == "seed" or subcmd == "add" then
            local _, message = self:SeedRaidMemorySandbox()
            self:Print(message)
        elseif subcmd == "clear" or subcmd == "remove" then
            local _, message = self:ClearRaidMemorySandbox()
            self:Print(message)
        elseif subcmd == "smoke" or subcmd == "test" then
            local _, message = self:RunRouteSmokeTest()
            self:Print(message)
        end
        self:NavigateToRoute("tools.demoharness")
    elseif cmd == "homemode" or cmd == "rolemode" or cmd == "rolehome" then
        local mode = tostring(words[2] or "open")
        if mode ~= "open" and self.SetRoleHomeMode then
            local _, message = self:SetRoleHomeMode(mode)
            self:Print(message)
        end
        self:NavigateToRoute("tools.rolemode", mode ~= "open" and { mode = mode } or nil)
    elseif cmd == "pullbroadcast" or cmd == "readybroadcast" or cmd == "pullcast" then
        local subcmd = tostring(words[2] or ""):lower()
        local encounter
        if subcmd ~= "send" and subcmd ~= "print" then
            encounter = words[2] and self:FindEncounterByAlias(Utils.JoinFrom(words, 2)) or self:GetActiveEncounter()
        else
            encounter = self:GetActiveEncounter()
            if not encounter and self.selectedEncounterId then
                encounter = self:GetEncounter(self.selectedEncounterId)
            end
        end
        if subcmd == "send" and self.BroadcastPullReadinessSummary then
            local _, message = self:BroadcastPullReadinessSummary(encounter)
            self:Print(message)
        elseif subcmd == "print" and self.BuildPullReadinessBroadcastLines then
            for _, line in ipairs(self:BuildPullReadinessBroadcastLines(encounter)) do
                self:Print(line)
            end
        end
        self:NavigateToRoute("tools.pullbroadcast", encounter and { encounterId = encounter.id, raidId = encounter.raidId } or nil)
    elseif cmd == "reality" or cmd == "guidereality" or cmd == "observed" then
        local encounter = words[2] and self:FindEncounterByAlias(Utils.JoinFrom(words, 2)) or self:GetActiveEncounter()
        if not encounter and self.selectedEncounterId then
            encounter = self:GetEncounter(self.selectedEncounterId)
        end
        self:NavigateToRoute("tools.guidereality", encounter and { encounterId = encounter.id } or nil)
    elseif cmd == "syncprivacy" or cmd == "syncscope" or cmd == "privacy" then
        local level = tostring(words[2] or "open")
        local raidQueryStart = (level == "public" or level == "officer" or level == "private") and 3 or 2
        if raidQueryStart == 3 and self.SetOfficerSyncV3PrivacyLevel then
            local _, message = self:SetOfficerSyncV3PrivacyLevel(level)
            self:Print(message)
        else
            level = self.GetOfficerSyncV3PrivacyLevel and self:GetOfficerSyncV3PrivacyLevel() or "private"
        end
        local query = Utils.JoinFrom(words, raidQueryStart)
        local raidId = query ~= "" and self:FindRaidByInstance(query) or (self.GetCurrentRaidId and self:GetCurrentRaidId() or nil)
        self:NavigateToRoute("tools.syncprivacy", raidId and { raidId = raidId, privacyLevel = level } or { privacyLevel = level })
    elseif cmd == "watchdog" or cmd == "errors" or cmd == "errorwatch" then
        local subcmd = tostring(words[2] or "open"):lower()
        if subcmd == "clear" and self.ClearRuntimeWatchdogEvents then
            local _, message = self:ClearRuntimeWatchdogEvents()
            self:Print(message)
        elseif (subcmd == "smoke" or subcmd == "run") and self.RunRouteSmokeTest then
            local _, message = self:RunRouteSmokeTest()
            self:Print(message)
        end
        self:NavigateToRoute("tools.watchdog")
    elseif cmd == "fixfirst" or cmd == "whatfix" or cmd == "fix" then
        local query = Utils.JoinFrom(words, 2)
        local encounter = query ~= "" and self:FindEncounterByAlias(query) or self:GetActiveEncounter()
        if not encounter and query == "" and self.selectedEncounterId then
            encounter = self:GetEncounter(self.selectedEncounterId)
        end
        local raidId = encounter and encounter.raidId or (query ~= "" and self:FindRaidByInstance(query) or nil) or (self.GetCurrentRaidId and self:GetCurrentRaidId() or nil)
        self:NavigateToRoute("tools.fixfirst", encounter and { encounterId = encounter.id, raidId = raidId } or (raidId and { raidId = raidId } or nil))
    elseif cmd == "personalcoach" or cmd == "weakcoach" or cmd == "playercoach" then
        local playerName = words[2] or (UnitName and UnitName("player") or "")
        local bossQuery = Utils.JoinFrom(words, 3)
        local encounter = bossQuery ~= "" and self:FindEncounterByAlias(bossQuery) or self:GetActiveEncounter()
        if not encounter and self.selectedEncounterId then
            encounter = self:GetEncounter(self.selectedEncounterId)
        end
        self:NavigateToRoute("tools.personalcoach", { playerName = playerName, encounterId = encounter and encounter.id or nil })
    elseif cmd == "tradesafety" or cmd == "lootsafety" or cmd == "tradesafe" then
        local subcmd = tostring(words[2] or ""):lower()
        if subcmd == "clear" and self.ClearLootTradeSafetyRows then
            local _, message = self:ClearLootTradeSafetyRows()
            self:Print(message)
            self:NavigateToRoute("tools.tradesafety")
        else
            local tail = Utils.Trim(raw:gsub("^%S+%s*", ""))
            local itemValue = findItemLink(tail) or tail
            self:NavigateToRoute("tools.tradesafety", itemValue ~= "" and { itemValue = itemValue } or nil)
        end
    elseif cmd == "voicescript" or cmd == "voice" or cmd == "raidvoice" then
        local subcmd = tostring(words[2] or ""):lower()
        local encounter
        if subcmd ~= "send" and subcmd ~= "print" then
            encounter = words[2] and self:FindEncounterByAlias(Utils.JoinFrom(words, 2)) or self:GetActiveEncounter()
        else
            encounter = self:GetActiveEncounter()
        end
        if not encounter and self.selectedEncounterId then
            encounter = self:GetEncounter(self.selectedEncounterId)
        end
        if subcmd == "send" and self.SendRaidLeadVoiceScript then
            local _, message = self:SendRaidLeadVoiceScript(encounter)
            self:Print(message)
        elseif subcmd == "print" and self.BuildRaidLeadVoiceScriptLines then
            for _, line in ipairs(self:BuildRaidLeadVoiceScriptLines(encounter)) do
                self:Print(line)
            end
        end
        self:NavigateToRoute("tools.voicescript", encounter and { encounterId = encounter.id } or nil)
    elseif cmd == "demotour" or cmd == "firsttour" or cmd == "tour" then
        local action = tostring(words[2] or "open"):lower()
        if action ~= "open" and self.SetFirstRunDemoTourAction then
            local _, message = self:SetFirstRunDemoTourAction(action)
            self:Print(message)
        end
        self:NavigateToRoute("tools.demotour")
    elseif cmd == "regression" or cmd == "regress" or cmd == "simregress" then
        local action = tostring(words[2] or "open"):lower()
        local query = Utils.JoinFrom(words, action == "run" and 3 or 2)
        local encounter = query ~= "" and self:FindEncounterByAlias(query) or self:GetActiveEncounter()
        if not encounter and query == "" and self.selectedEncounterId then
            encounter = self:GetEncounter(self.selectedEncounterId)
        end
        local raidId = encounter and encounter.raidId or (query ~= "" and self:FindRaidByInstance(query) or nil) or (self.GetCurrentRaidId and self:GetCurrentRaidId() or nil)
        if action == "run" and self.RunEncounterRegressionSimulator then
            local _, message = self:RunEncounterRegressionSimulator(raidId, encounter)
            self:Print(message)
        end
        self:NavigateToRoute("tools.regression", encounter and { encounterId = encounter.id, raidId = raidId } or (raidId and { raidId = raidId } or nil))
    elseif cmd == "autofix" or cmd == "bossfix" or cmd == "datafix" then
        local action = tostring(words[2] or "open"):lower()
        local queryStart = (action == "refresh" or action == "run" or action == "apply") and 3 or 2
        local query = Utils.JoinFrom(words, queryStart)
        local encounter = query ~= "" and self:FindEncounterByAlias(query) or self:GetActiveEncounter()
        if not encounter and query == "" and self.selectedEncounterId then
            encounter = self:GetEncounter(self.selectedEncounterId)
        end
        local raidId = encounter and encounter.raidId or (query ~= "" and self:FindRaidByInstance(query) or nil) or (self.GetCurrentRaidId and self:GetCurrentRaidId() or nil)
        if (action == "refresh" or action == "run") and self.RefreshBossDataAutoFixSuggestions then
            local _, message = self:RefreshBossDataAutoFixSuggestions(raidId, encounter)
            self:Print(message)
        elseif action == "apply" then
            local key = tostring(words[3] or "")
            local ok, message
            if key ~= "" and self.ApplyBossDataAutoFixSuggestion then
                ok, message = self:ApplyBossDataAutoFixSuggestion(key)
            elseif self.ApplyFirstBossDataAutoFixSuggestion then
                ok, message = self:ApplyFirstBossDataAutoFixSuggestion(raidId, encounter)
            end
            self:Print(message or (ok and "Auto-fix applied." or "No auto-fix suggestion applied."))
        end
        self:NavigateToRoute("tools.autofix", encounter and { encounterId = encounter.id, raidId = raidId } or (raidId and { raidId = raidId } or nil))
    elseif cmd == "whiteboard" or cmd == "assignwhiteboard" or cmd == "board" then
        local encounter, tail = parseEncounterAndAbility(words, 2)
        if not encounter then
            encounter = self:GetActiveEncounter()
        end
        if not encounter and self.selectedEncounterId then
            encounter = self:GetEncounter(self.selectedEncounterId)
        end
        local tailWords = Utils.SplitWords(tail or "")
        local slotId = tailWords[1]
        local playerName = tailWords[2]
        local note = Utils.JoinFrom(tailWords, 3)
        if encounter and slotId and playerName and self.SetAssignmentWhiteboardSlot then
            local _, message = self:SetAssignmentWhiteboardSlot(encounter, slotId, playerName, note)
            self:Print(message)
        end
        self:NavigateToRoute("tools.whiteboard", encounter and { encounterId = encounter.id } or nil)
    elseif cmd == "raidnightmode" or cmd == "nightmode" or cmd == "raidnight" then
        local action = tostring(words[2] or "open"):lower()
        local query = Utils.JoinFrom(words, (action == "on" or action == "off") and 3 or 2)
        local raidId = query ~= "" and self:FindRaidByInstance(query) or (self.GetCurrentRaidId and self:GetCurrentRaidId() or nil)
        if (action == "on" or action == "enable") and self.SetRaidNightModeEnabled then
            local _, message = self:SetRaidNightModeEnabled(true, raidId)
            self:Print(message)
        elseif (action == "off" or action == "disable") and self.SetRaidNightModeEnabled then
            local _, message = self:SetRaidNightModeEnabled(false, raidId)
            self:Print(message)
        end
        self:NavigateToRoute("tools.raidnightmode", raidId and { raidId = raidId } or nil)
    elseif cmd == "syncdiff" or cmd == "packdiff" then
        local tail = Utils.Trim(raw:gsub("^%S+%s*", ""))
        if tail ~= "" and self.PreviewOfficerSyncPackDiff then
            local _, message = self:PreviewOfficerSyncPackDiff(tail)
            self:Print(message)
        end
        self:NavigateToRoute("tools.syncdiff")
    elseif cmd == "wishtemplate" or cmd == "wishtemplates" or cmd == "wishlisttemplate" then
        local action = tostring(words[2] or ""):lower()
        local offset = action == "open" and 1 or 0
        local templateId = words[2 + offset] or "warrior_prot"
        local playerName = words[3 + offset] or ""
        local raidQuery = Utils.JoinFrom(words, 4 + offset)
        local raidId = raidQuery ~= "" and self:FindRaidByInstance(raidQuery) or (self.GetCurrentRaidId and self:GetCurrentRaidId() or nil)
        if action ~= "open" and playerName ~= "" and self.ApplyWishlistTemplate then
            local _, message = self:ApplyWishlistTemplate(templateId, playerName, raidId)
            self:Print(message)
        end
        self:NavigateToRoute("tools.wishlisttemplates", { templateId = templateId, playerName = playerName, raidId = raidId })
    elseif cmd == "lootdrama2" or cmd == "dramav2" or cmd == "lootguard2" then
        local tail = Utils.Trim(raw:gsub("^%S+%s*", ""))
        local itemValue = findItemLink(tail) or tail
        self:NavigateToRoute("tools.lootdrama2", itemValue ~= "" and { itemValue = itemValue } or nil)
    elseif cmd == "profiler" or cmd == "perf" then
        local action = tostring(words[2] or "open"):lower()
        if action == "clear" and self.ClearPerformanceProfiler then
            local _, message = self:ClearPerformanceProfiler()
            self:Print(message)
        end
        self:NavigateToRoute("tools.profiler")
    elseif cmd == "social" or cmd == "socialmemory" then
        local playerName = words[2] or ""
        local severity = words[3]
        local evidence = Utils.JoinFrom(words, 4)
        if playerName ~= "" and severity and self.SetSocialMemoryEvidence then
            local _, message = self:SetSocialMemoryEvidence(playerName, severity, evidence, "")
            self:Print(message)
        end
        self:NavigateToRoute("tools.socialmemory", playerName ~= "" and { playerName = playerName } or nil)
    elseif cmd == "qadashboard" or cmd == "fullqa" or cmd == "qaall" then
        local action = tostring(words[2] or "open"):lower()
        local query = Utils.JoinFrom(words, action == "run" and 3 or 2)
        local raidId = query ~= "" and self:FindRaidByInstance(query) or (self.GetCurrentRaidId and self:GetCurrentRaidId() or nil)
        if action == "run" then
            if self.RunRouteSmokeTest then
                local _, message = self:RunRouteSmokeTest()
                self:Print(message)
            end
            if self.RunEncounterRegressionSimulator then
                local _, message = self:RunEncounterRegressionSimulator(raidId)
                self:Print(message)
            end
            if self.RefreshBossDataAutoFixSuggestions then
                local _, message = self:RefreshBossDataAutoFixSuggestions(raidId)
                self:Print(message)
            end
        end
        self:NavigateToRoute("tools.qadashboard", raidId and { raidId = raidId } or nil)
    elseif cmd == "capturegoals" or cmd == "capture" or cmd == "recordergoals" then
        local action = tostring(words[2] or "open"):lower()
        local query = Utils.JoinFrom(words, (action == "refresh" or action == "run") and 3 or 2)
        local encounter = query ~= "" and self:FindEncounterByAlias(query) or self:GetActiveEncounter()
        if not encounter and query == "" and self.selectedEncounterId then
            encounter = self:GetEncounter(self.selectedEncounterId)
        end
        local raidId = encounter and encounter.raidId or (query ~= "" and self:FindRaidByInstance(query) or nil) or (self.GetCurrentRaidId and self:GetCurrentRaidId() or nil)
        if (action == "refresh" or action == "run") and self.RefreshLiveRecorderCaptureGoals then
            local _, message = self:RefreshLiveRecorderCaptureGoals(raidId, encounter)
            self:Print(message)
        end
        self:NavigateToRoute("tools.capturegoals", encounter and { encounterId = encounter.id, raidId = raidId } or (raidId and { raidId = raidId } or nil))
    elseif cmd == "timercalibration" or cmd == "calibratetimers" or cmd == "timercal" then
        local action = tostring(words[2] or "open"):lower()
        local query = Utils.JoinFrom(words, (action == "refresh" or action == "run") and 3 or 2)
        local encounter = query ~= "" and self:FindEncounterByAlias(query) or self:GetActiveEncounter()
        if not encounter and query == "" and self.selectedEncounterId then
            encounter = self:GetEncounter(self.selectedEncounterId)
        end
        local raidId = encounter and encounter.raidId or (query ~= "" and self:FindRaidByInstance(query) or nil) or (self.GetCurrentRaidId and self:GetCurrentRaidId() or nil)
        if (action == "refresh" or action == "run") and self.RefreshObservedTimerCalibration then
            local _, message = self:RefreshObservedTimerCalibration(raidId, encounter)
            self:Print(message)
        end
        self:NavigateToRoute("tools.timercalibration", encounter and { encounterId = encounter.id, raidId = raidId } or (raidId and { raidId = raidId } or nil))
    elseif cmd == "wipecauses" or cmd == "wipewhy" or cmd == "rootcause" then
        local action = tostring(words[2] or "open"):lower()
        local query = Utils.JoinFrom(words, (action == "classify" or action == "run") and 3 or 2)
        local encounter = query ~= "" and self:FindEncounterByAlias(query) or self:GetActiveEncounter()
        if not encounter and query == "" and self.selectedEncounterId then
            encounter = self:GetEncounter(self.selectedEncounterId)
        end
        local raidId = encounter and encounter.raidId or (query ~= "" and self:FindRaidByInstance(query) or nil) or (self.GetCurrentRaidId and self:GetCurrentRaidId() or nil)
        if (action == "classify" or action == "run") and self.ClassifyWipeRootCauses then
            local _, message = self:ClassifyWipeRootCauses(raidId, encounter)
            self:Print(message)
        end
        self:NavigateToRoute("tools.wipecauses", encounter and { encounterId = encounter.id, raidId = raidId } or (raidId and { raidId = raidId } or nil))
    elseif cmd == "next30" or cmd == "nextthirty" or cmd == "nextcall" then
        local action = tostring(words[2] or "open"):lower()
        local encounter
        if action == "on" or action == "enable" then
            local _, message = self:SetNextThirtyModeEnabled(true)
            self:Print(message)
            encounter = self:GetActiveEncounter()
        elseif action == "off" or action == "disable" then
            local _, message = self:SetNextThirtyModeEnabled(false)
            self:Print(message)
            encounter = self:GetActiveEncounter()
        else
            encounter = words[2] and self:FindEncounterByAlias(Utils.JoinFrom(words, 2)) or self:GetActiveEncounter()
        end
        if not encounter and self.selectedEncounterId then
            encounter = self:GetEncounter(self.selectedEncounterId)
        end
        self:NavigateToRoute("tools.nextthirty", encounter and { encounterId = encounter.id } or nil)
    elseif cmd == "assignconflicts" or cmd == "assignmentconflicts" or cmd == "conflicts" then
        local action = tostring(words[2] or "open"):lower()
        local query = Utils.JoinFrom(words, (action == "run" or action == "refresh") and 3 or 2)
        local encounter = query ~= "" and self:FindEncounterByAlias(query) or self:GetActiveEncounter()
        if not encounter and query == "" and self.selectedEncounterId then
            encounter = self:GetEncounter(self.selectedEncounterId)
        end
        local raidId = encounter and encounter.raidId or (query ~= "" and self:FindRaidByInstance(query) or nil) or (self.GetCurrentRaidId and self:GetCurrentRaidId() or nil)
        if (action == "run" or action == "refresh") and self.RunAssignmentConflictDetector then
            local _, message = self:RunAssignmentConflictDetector(raidId, encounter)
            self:Print(message)
        end
        self:NavigateToRoute("tools.assignmentconflicts", encounter and { encounterId = encounter.id, raidId = raidId } or (raidId and { raidId = raidId } or nil))
    elseif cmd == "pullreality" or cmd == "idealreal" or cmd == "realpull" then
        local action = tostring(words[2] or "open"):lower()
        local query = Utils.JoinFrom(words, (action == "build" or action == "run" or action == "refresh") and 3 or 2)
        local encounter = query ~= "" and self:FindEncounterByAlias(query) or self:GetActiveEncounter()
        if not encounter and query == "" and self.selectedEncounterId then
            encounter = self:GetEncounter(self.selectedEncounterId)
        end
        if (action == "build" or action == "run" or action == "refresh") and encounter and self.BuildIdealPullRealityComparison then
            local _, message = self:BuildIdealPullRealityComparison(encounter)
            self:Print(message)
        end
        self:NavigateToRoute("tools.pullreality", encounter and { encounterId = encounter.id } or nil)
    elseif cmd == "bestkill" or cmd == "killreplay" then
        local action = tostring(words[2] or "open"):lower()
        local query = Utils.JoinFrom(words, (action == "build" or action == "run" or action == "refresh") and 3 or 2)
        local encounter = query ~= "" and self:FindEncounterByAlias(query) or self:GetActiveEncounter()
        if not encounter and query == "" and self.selectedEncounterId then
            encounter = self:GetEncounter(self.selectedEncounterId)
        end
        if (action == "build" or action == "run" or action == "refresh") and encounter and self.BuildBestKillReplay then
            local _, message = self:BuildBestKillReplay(encounter)
            self:Print(message)
        end
        self:NavigateToRoute("tools.bestkill", encounter and { encounterId = encounter.id } or nil)
    elseif cmd == "bufftruth" or cmd == "consumabletruth" or cmd == "buffscan" then
        local action = tostring(words[2] or "open"):lower()
        local query = Utils.JoinFrom(words, (action == "scan" or action == "run" or action == "refresh") and 3 or 2)
        local encounter = query ~= "" and self:FindEncounterByAlias(query) or self:GetActiveEncounter()
        if not encounter and query == "" and self.selectedEncounterId then
            encounter = self:GetEncounter(self.selectedEncounterId)
        end
        if (action == "scan" or action == "run" or action == "refresh") and self.RecordBuffComplianceSnapshot then
            local _, message = self:RecordBuffComplianceSnapshot("manual truth scan", encounter)
            self:Print(message)
        end
        self:NavigateToRoute("tools.bufftruth", encounter and { encounterId = encounter.id } or nil)
    elseif cmd == "failureowners" or cmd == "failowners" or cmd == "mechanicfailures" then
        local action = tostring(words[2] or "open"):lower()
        local query = Utils.JoinFrom(words, (action == "refresh" or action == "run") and 3 or 2)
        local encounter = query ~= "" and self:FindEncounterByAlias(query) or self:GetActiveEncounter()
        if not encounter and query == "" and self.selectedEncounterId then
            encounter = self:GetEncounter(self.selectedEncounterId)
        end
        if (action == "refresh" or action == "run") and encounter and self.RefreshMechanicFailureOwnership then
            local _, message = self:RefreshMechanicFailureOwnership(encounter)
            self:Print(message)
        end
        self:NavigateToRoute("tools.failureowners", encounter and { encounterId = encounter.id } or nil)
    elseif cmd == "pullgate" or cmd == "autogate" or cmd == "readygate" then
        local action = tostring(words[2] or "open"):lower()
        local query = Utils.JoinFrom(words, (action == "evaluate" or action == "run" or action == "refresh") and 3 or 2)
        local encounter = query ~= "" and self:FindEncounterByAlias(query) or self:GetActiveEncounter()
        if not encounter and query == "" and self.selectedEncounterId then
            encounter = self:GetEncounter(self.selectedEncounterId)
        end
        local raidId = encounter and encounter.raidId or (query ~= "" and self:FindRaidByInstance(query) or nil) or (self.GetCurrentRaidId and self:GetCurrentRaidId() or nil)
        if (action == "evaluate" or action == "run" or action == "refresh") and self.EvaluatePullReadinessAutoGate then
            local _, message = self:EvaluatePullReadinessAutoGate(encounter, raidId)
            self:Print(message)
        end
        self:NavigateToRoute("tools.pullgate", encounter and { encounterId = encounter.id, raidId = raidId } or (raidId and { raidId = raidId } or nil))
    elseif cmd == "gates" or cmd == "gatecards" then
        local action = tostring(words[2] or "status"):lower()
        if action == "off" or action == "hide" or action == "disable" then
            self:SetSetting("showGateSurfaces", false)
        elseif action == "on" or action == "show" or action == "enable" then
            self:SetSetting("showGateSurfaces", true)
        end
        self:Print("Gate cards: " .. (self:GetSetting("showGateSurfaces") == false and "hidden" or "shown") .. ".")
        self:NavigateToRoute("tools.settings")
    elseif cmd == "leadtimeline" or cmd == "leadbar" or cmd == "rltimeline" then
        local action = tostring(words[2] or "open"):lower()
        local encounter
        if action == "on" or action == "show" then
            self:SetSetting("showRaidLeadTimelineOverlay", true)
            if self.CreateRaidLeadTimelineOverlay then self:CreateRaidLeadTimelineOverlay() end
            if self.RefreshRaidLeadTimelineOverlay then self:RefreshRaidLeadTimelineOverlay() end
            encounter = self:GetActiveEncounter()
        elseif action == "off" or action == "hide" then
            self:SetSetting("showRaidLeadTimelineOverlay", false)
            if self.RaidLeadTimelineOverlay then self.RaidLeadTimelineOverlay:Hide() end
            encounter = self:GetActiveEncounter()
        else
            encounter = words[2] and self:FindEncounterByAlias(Utils.JoinFrom(words, 2)) or self:GetActiveEncounter()
        end
        if not encounter and self.selectedEncounterId then
            encounter = self:GetEncounter(self.selectedEncounterId)
        end
        self:NavigateToRoute("tools.leadtimeline", encounter and { encounterId = encounter.id } or nil)
    elseif cmd == "lootupgrade" or cmd == "upgradepreview" then
        local itemValue = words[2] or ""
        local playerName = Utils.JoinFrom(words, 3)
        if self.BuildLootUpgradePreview then
            local _, message = self:BuildLootUpgradePreview(itemValue, playerName)
            self:Print(message)
        end
        self:NavigateToRoute("tools.lootupgradepreview", { itemValue = itemValue, playerName = playerName })
    elseif cmd == "sourceaudit" or cmd == "datasource" or cmd == "bossdatasource" then
        local action = tostring(words[2] or "open"):lower()
        local query = Utils.JoinFrom(words, (action == "build" or action == "run" or action == "refresh") and 3 or 2)
        local encounter = query ~= "" and self:FindEncounterByAlias(query) or self:GetActiveEncounter()
        if not encounter and query == "" and self.selectedEncounterId then
            encounter = self:GetEncounter(self.selectedEncounterId)
        end
        local raidId = encounter and encounter.raidId or (query ~= "" and self:FindRaidByInstance(query) or nil) or (self.GetCurrentRaidId and self:GetCurrentRaidId() or nil)
        if (action == "build" or action == "run" or action == "refresh") and self.BuildBossDataSourceAudit then
            local _, message = self:BuildBossDataSourceAudit(raidId, encounter)
            self:Print(message)
        end
        self:NavigateToRoute("tools.sourceaudit", encounter and { encounterId = encounter.id, raidId = raidId } or (raidId and { raidId = raidId } or nil))
    elseif cmd == "autopilotv2" or cmd == "raidpilotv2" then
        local action = tostring(words[2] or "open"):lower()
        local query = Utils.JoinFrom(words, action ~= "open" and 3 or 2)
        local encounter = query ~= "" and self:FindEncounterByAlias(query) or self:GetActiveEncounter()
        local raidId = encounter and encounter.raidId or (query ~= "" and self:FindRaidByInstance(query) or nil) or (self.GetCurrentRaidId and self:GetCurrentRaidId() or nil)
        if action ~= "open" and self.SetRaidNightAutopilotV2Action then
            local _, message = self:SetRaidNightAutopilotV2Action(action, raidId, encounter)
            self:Print(message)
        end
        self:NavigateToRoute("tools.autopilotv2", encounter and { encounterId = encounter.id, raidId = raidId } or (raidId and { raidId = raidId } or nil))
    elseif cmd == "lockout" or cmd == "lockouts" or cmd == "lockoutplanner" then
        local query = Utils.JoinFrom(words, 2)
        local raidId = query ~= "" and self:FindRaidByInstance(query) or (self.GetCurrentRaidId and self:GetCurrentRaidId() or nil)
        self:NavigateToRoute("tools.lockoutplanner", raidId and { raidId = raidId } or nil)
    elseif cmd == "newraiders" or cmd == "firsttimeraiders" or cmd == "newbie" or cmd == "firsttime" then
        local query = Utils.JoinFrom(words, 2)
        local raidId = query ~= "" and self:FindRaidByInstance(query) or (self.GetCurrentRaidId and self:GetCurrentRaidId() or nil)
        self:NavigateToRoute("tools.firsttimeraiders", raidId and { raidId = raidId } or nil)
    elseif cmd == "perfectux" or cmd == "uxsuite" or cmd == "raidos" or cmd == "perfection" or cmd == "perfect" then
        local query = Utils.JoinFrom(words, 2)
        local encounter = query ~= "" and self:FindEncounterByAlias(query) or self:GetActiveEncounter()
        local raidId = encounter and encounter.raidId or (query ~= "" and self:FindRaidByInstance(query) or nil) or (self.GetCurrentRaidId and self:GetCurrentRaidId() or nil)
        self:NavigateToRoute("tools.perfectux", encounter and { encounterId = encounter.id, raidId = raidId } or (raidId and { raidId = raidId } or nil))
    elseif cmd == "datadiff" or cmd == "bossdatadiff" or cmd == "diffreview" then
        local action = tostring(words[2] or "open"):lower()
        local query = Utils.JoinFrom(words, (action == "build" or action == "refresh" or action == "run") and 3 or 2)
        local encounter = query ~= "" and self:FindEncounterByAlias(query) or self:GetActiveEncounter()
        if not encounter and query == "" and self.selectedEncounterId then
            encounter = self:GetEncounter(self.selectedEncounterId)
        end
        local raidId = encounter and encounter.raidId or (query ~= "" and self:FindRaidByInstance(query) or nil) or (self.GetCurrentRaidId and self:GetCurrentRaidId() or nil)
        if (action == "build" or action == "refresh" or action == "run") and self.BuildBossDataDiffReview then
            local _, message = self:BuildBossDataDiffReview(raidId, encounter)
            self:Print(message)
        end
        self:NavigateToRoute("tools.datadiffreview", encounter and { encounterId = encounter.id, raidId = raidId } or (raidId and { raidId = raidId } or nil))
    elseif cmd == "externalexport" or cmd == "exporthelper" or cmd == "mrtexport" or cmd == "waexport" then
        local kind = tostring(words[2] or (cmd == "waexport" and "weakaura" or "mrt")):lower()
        if cmd == "mrtexport" then kind = "mrt" end
        if cmd == "waexport" then kind = "weakaura" end
        local knownKind = kind == "mrt" or kind == "methodraidtools" or kind == "weakaura" or kind == "weakauras" or kind == "wa" or kind == "assignments" or kind == "raidreport"
        local query = knownKind and Utils.JoinFrom(words, 3) or Utils.JoinFrom(words, 2)
        if not knownKind then
            kind = "mrt"
        end
        local encounter = query ~= "" and self:FindEncounterByAlias(query) or self:GetActiveEncounter()
        if not encounter and query == "" and self.selectedEncounterId then
            encounter = self:GetEncounter(self.selectedEncounterId)
        end
        local raidId = encounter and encounter.raidId or (query ~= "" and self:FindRaidByInstance(query) or nil) or (self.GetCurrentRaidId and self:GetCurrentRaidId() or nil)
        if self.BuildExternalExportSnippet then
            local _, message = self:BuildExternalExportSnippet(kind, encounter, raidId)
            self:Print(message)
        end
        self:NavigateToRoute("tools.externalexports", encounter and { encounterId = encounter.id, raidId = raidId } or (raidId and { raidId = raidId } or nil))
    elseif cmd == "inspectqueue" or cmd == "inspectionqueue" or cmd == "gearqueue" then
        local action = tostring(words[2] or "open"):lower()
        local playerName = Utils.JoinFrom(words, 2)
        local raidId = self.GetCurrentRaidId and self:GetCurrentRaidId() or nil
        if action == "refresh" or action == "run" then
            local _, message = self:RefreshReadinessInspectionQueue(raidId)
            self:Print(message)
            playerName = Utils.JoinFrom(words, 3)
        elseif playerName ~= "" and self.RequestReadinessInspection then
            local _, message = self:RequestReadinessInspection(playerName)
            self:Print(message)
        end
        self:NavigateToRoute("tools.inspectqueue", { raidId = raidId, playerName = playerName })
    elseif cmd == "owner" or cmd == "mechanicowner" or cmd == "owners" then
        local encounter, tail = parseEncounterAndAbility(words, 2)
        if not encounter then
            encounter = self:GetActiveEncounter()
        end
        if not encounter and self.selectedEncounterId then
            encounter = self:GetEncounter(self.selectedEncounterId)
        end
        local tailWords = Utils.SplitWords(tail or "")
        local mechanicId = tailWords[1]
        local playerName = tailWords[2]
        local backupName = tailWords[3]
        local note = Utils.JoinFrom(tailWords, 4)
        if encounter and mechanicId and playerName and self.SetMechanicOwner then
            local _, message = self:SetMechanicOwner(encounter, mechanicId, playerName, backupName, note)
            self:Print(message)
        end
        self:NavigateToRoute("tools.ownershipmatrix", encounter and { encounterId = encounter.id, mechanicId = mechanicId, playerName = playerName, backupName = backupName, note = note } or nil)
    elseif cmd == "farmauto" or cmd == "farmautomation" then
        local action = tostring(words[2] or "open"):lower()
        local query = Utils.JoinFrom(words, (action == "refresh" or action == "run" or action == "apply") and 3 or 2)
        local encounter = query ~= "" and self:FindEncounterByAlias(query) or self:GetActiveEncounter()
        if not encounter and query == "" and self.selectedEncounterId then
            encounter = self:GetEncounter(self.selectedEncounterId)
        end
        local raidId = encounter and encounter.raidId or (query ~= "" and self:FindRaidByInstance(query) or nil) or (self.GetCurrentRaidId and self:GetCurrentRaidId() or nil)
        if (action == "refresh" or action == "run") and self.RefreshBossFarmAutomation then
            local _, message = self:RefreshBossFarmAutomation(raidId)
            self:Print(message)
        elseif action == "apply" and encounter and self.ApplyBossFarmAutomationSuggestion then
            local _, message = self:ApplyBossFarmAutomationSuggestion(encounter)
            self:Print(message)
        end
        self:NavigateToRoute("tools.farmautomation", encounter and { encounterId = encounter.id, raidId = raidId } or (raidId and { raidId = raidId } or nil))
    elseif cmd == "improvementpack" or cmd == "postraidpack" or cmd == "raidpack" then
        local action = tostring(words[2] or "open"):lower()
        local sessionId = action == "build" and words[3] or words[2]
        if (action == "build" or action == "run") and self.BuildPostRaidImprovementPack then
            local _, message = self:BuildPostRaidImprovementPack(sessionId)
            self:Print(message)
        end
        self:NavigateToRoute("tools.improvementpack", sessionId and { sessionId = sessionId } or nil)
    elseif cmd == "search" or cmd == "find" then
        local query = Utils.JoinFrom(words, 2)
        if self.FocusGlobalSearch then
            self:FocusGlobalSearch(query)
        else
            self:NavigateToRoute("search.results", { query = query })
        end
    elseif cmd == "dock" or cmd == "contextdock" then
        if self.ToggleContextDock then
            self:ToggleContextDock()
        else
            self:Print("Context dock UI is not loaded.")
        end
    elseif cmd == "timers" or cmd == "timerintel" or cmd == "bossmods" then
        local encounter = words[2] and self:FindEncounterByAlias(Utils.JoinFrom(words, 2)) or self:GetActiveEncounter()
        if not encounter and self.selectedEncounterId then
            encounter = self:GetEncounter(self.selectedEncounterId)
        end
        self:NavigateToRoute("tools.timers", encounter and { encounterId = encounter.id } or nil)
    elseif cmd == "validationmode" or cmd == "guidevalidate" or cmd == "bossvalidate" then
        local encounter = words[2] and self:FindEncounterByAlias(Utils.JoinFrom(words, 2)) or self:GetActiveEncounter()
        if not encounter and self.selectedEncounterId then
            encounter = self:GetEncounter(self.selectedEncounterId)
        end
        self:NavigateToRoute("tools.validationmode", encounter and { encounterId = encounter.id } or nil)
    elseif cmd == "sandbox" or cmd == "testdata" then
        local subcmd = tostring(words[2] or "open"):lower()
        if subcmd == "seed" or subcmd == "add" then
            local ok, message = self:SeedRaidMemorySandbox()
            self:Print(message)
            self:NavigateToRoute("tools.sandbox")
        elseif subcmd == "clear" or subcmd == "remove" then
            local ok, message = self:ClearRaidMemorySandbox()
            self:Print(message)
            self:NavigateToRoute("tools.sandbox")
        else
            self:NavigateToRoute("tools.sandbox")
        end
    elseif cmd == "minimal" or cmd == "compact" then
        local value = tostring(words[2] or "status"):lower()
        if value == "on" or value == "true" or value == "1" then
            self:SetSetting("minimalCombatMode", true)
            self:Print("Minimal combat mode ON.")
            self:ShowMinimalCombatStatus()
        elseif value == "off" or value == "false" or value == "0" then
            self:SetSetting("minimalCombatMode", false)
            self:Print("Minimal combat mode OFF.")
        else
            self:Print("Minimal combat mode: " .. (self:GetSetting("minimalCombatMode") ~= false and "ON" or "OFF"))
            self:ShowMinimalCombatStatus()
        end
    elseif cmd == "diagnostics" or cmd == "diag" then
        self:NavigateToRoute("tools.diagnostics")
    elseif cmd == "selftest" then
        self:PrintSelfTest()
        self:NavigateToRoute("tools.diagnostics")
    elseif cmd == "replay" then
        local encounter, mechanic = parseEncounterAndAbility(words, 2)
        if encounter and mechanic ~= "" then
            self:ReplayScenario(encounter.id, mechanic)
        else
            self:Print("Usage: /coach replay <boss> <mechanic>")
        end
    elseif cmd == "replaywipe" then
        local encounter = words[2] and self:FindEncounterByAlias(Utils.JoinFrom(words, 2)) or self:GetActiveEncounter()
        self:ReplayWipe(encounter and encounter.id or "mother")
    elseif cmd == "health" or cmd == "check" then
        self:PrintHealthCheck()
        self:NavigateToRoute("tools.health")
    elseif cmd == "report" or cmd == "support" then
        self:PrintSupportReport()
    elseif cmd == "resetui" or cmd == "resetpos" then
        if self:ResetUIPositions() then
            self:Print("UI positions, scale, opacity, minimap angle, and panic button layout reset.")
        end
    elseif cmd == "study" then
        self:ShowStudyMode(words[2] or "black_temple")
    elseif cmd == "setup" or cmd == "firstrun" then
        self:ShowFirstRunSetup()
    elseif cmd == "assign" then
        local targetName = words[2]
        local encounter, rest = parseEncounterAndAbility(words, 3)
        local restWords = Utils.SplitWords(rest)
        local encounterRole, custom = parseEncounterRoleAndText(restWords, 1)
        if encounter then
            self:BroadcastAssignment(targetName, encounter.id, {
                encounterRole = encounterRole,
                position = custom,
                assignmentType = self:InferAssignmentType(encounterRole, custom, custom),
                customText = custom,
            })
        else
            self:Print("Usage: /coach assign <player> <boss> <role> <position or note>")
        end
    elseif cmd == "export" then
        self:ExportStrategy(words[2] or "black_temple")
    elseif cmd == "import" then
        self:ImportStrategy(Utils.JoinFrom(words, 2))
    elseif cmd == "strategy" then
        local subcmd = tostring(words[2] or ""):lower()
        if subcmd == "sync" or subcmd == "broadcast" then
            local encounter = words[3] and self:FindEncounterByAlias(Utils.JoinFrom(words, 3)) or self:GetActiveEncounter()
            self:BroadcastStrategy(encounter and encounter.id or nil)
        else
            local encounter = self.selectedEncounterId and self:GetEncounter(self.selectedEncounterId) or self:GetActiveEncounter()
            self:NavigateToRoute("tools.strategy", encounter and { encounterId = encounter.id } or nil)
        end
    elseif cmd == "verify" then
        local encounter, rest = parseEncounterAndAbility(words, 2)
        if encounter then
            local restWords = Utils.SplitWords(rest)
            local ability = restWords[1] and self:FindAbilityByAlias(encounter, restWords[1]) or nil
            local status = restWords[2] or "combat_log_tested"
            local note = Utils.JoinFrom(restWords, 3)
            self:SetContentValidation(encounter.id, ability and ability.id or "encounter", status, note)
            self:Print("Validation saved for " .. encounter.name .. (ability and (" - " .. ability.name) or "") .. ".")
        else
            self:Print("Usage: /coach verify <boss> <mechanic> <status> <note>")
        end
    elseif cmd == "note" then
        local encounter, note = parseEncounterAndAbility(words, 2)
        if encounter then
            self:SetCustomBossNote(encounter.id, note)
            self:Print("Note saved for " .. encounter.name .. ".")
            self:RefreshBossGuide()
        else
            self:Print("Usage: /coach note <boss> <note text>")
        end
    elseif cmd == "debug" then
        self.debugMode = not self.debugMode
        self:Print("Debug mode: " .. (self.debugMode and "ON" or "OFF"))
    else
        printHelp()
    end
end

SLASH_TBCRAIDCOACH1 = "/coach"
SLASH_TBCRAIDCOACH2 = "/trc"
SlashCmdList["TBCRAIDCOACH"] = function(message)
    local ok, err = pcall(function()
        Addon:HandleSlash(message)
    end)
    if not ok then
        print("|cffff0000[TRC Error]|r " .. tostring(err))
    end
end
