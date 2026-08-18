local ADDON_NAME, ns = ...
local Addon = TbcRaidCoach
local UI = Addon.UI

local WHITE_TEXTURE = "Interface\\Buttons\\WHITE8X8"
local PANEL_WIDTH = 670
local PANEL_HEIGHT = 420
local BUTTON_SIZE = 42
local BUTTON_STEP_X = 104
local BUTTON_STEP_Y = 72
local BUTTON_COLUMNS = 6

local protectedActions = {
    {
        key = "healthstone",
        label = "Healthstone",
        item = "item:22105",
        itemIds = { 22105, 22104, 22103, 36892 },
        actionType = "item",
        category = "Survival",
        texture = "Interface\\Icons\\INV_Stone_04",
        reminder = "Bind any Healthstone slot and press it before lethal health.",
    },
    {
        key = "super_healing_potion",
        label = "Healing Potion",
        item = "item:22829",
        itemIds = { 22829 },
        actionType = "item",
        category = "Survival",
        texture = "Interface\\Icons\\INV_Potion_54",
        reminder = "Potion shares cooldown with protection potions.",
    },
    {
        key = "tears_of_the_goddess",
        label = "Tears",
        item = "item:24494",
        itemIds = { 24494, 32111 },
        actionType = "item",
        category = "Encounter Items",
        encounterIds = { archimonde = true },
        texture = "Interface\\Icons\\INV_Misc_Gem_Pearl_06",
        reminder = "Use after Archimonde Air Burst, before landing. TRC can glow/warn, but you must click.",
        postClick = "archimonde_tears",
    },
    {
        key = "tainted_core",
        label = "Tainted Core",
        item = "item:31088",
        itemIds = { 31088 },
        actionType = "item",
        category = "Encounter Items",
        encounterIds = { vashj = true },
        texture = "Interface\\Icons\\INV_Misc_Gem_Emerald_01",
        reminder = "Lady Vashj: target the next runner and click to throw the core. The target must be in range.",
        postClick = "vashj_core",
    },
    {
        key = "najentus_spine",
        label = "Naj'entus Spine",
        item = "item:32408",
        itemIds = { 32408 },
        actionType = "item",
        category = "Encounter Items",
        encounterIds = { najentus = true },
        texture = "Interface\\Icons\\INV_Spear_05",
        reminder = "Naj'entus: target the boss and click only on the shield-break call.",
    },
    {
        key = "kael_staff",
        label = "Kael Staff",
        item = "item:30313",
        itemIds = { 30313 },
        actionType = "item",
        category = "Kael Weapons",
        encounterIds = { kaelthas = true },
        texture = "Interface\\Icons\\INV_Staff_62",
        reminder = "Kael: assigned staff users can click after looting/equipping. Prepare before advisors return.",
    },
    {
        key = "kael_bulwark",
        label = "Kael Shield",
        item = "item:30314",
        itemIds = { 30314 },
        actionType = "item",
        category = "Kael Weapons",
        encounterIds = { kaelthas = true },
        texture = "Interface\\Icons\\INV_Shield_48",
        reminder = "Kael: assigned tank shield. Use/equip for Pyroblast coverage by raid plan.",
    },
    {
        key = "kael_mace",
        label = "Kael Mace",
        item = "item:30317",
        itemIds = { 30317 },
        actionType = "item",
        category = "Kael Weapons",
        encounterIds = { kaelthas = true },
        texture = "Interface\\Icons\\INV_Mace_52",
        reminder = "Kael: assigned healer mace. Keep it ready before phase three/four utility checks.",
    },
    {
        key = "kael_blade",
        label = "Kael Blade",
        item = "item:30312",
        itemIds = { 30312 },
        actionType = "item",
        category = "Kael Weapons",
        encounterIds = { kaelthas = true },
        texture = "Interface\\Icons\\INV_Sword_2H_Blood_C_01",
        reminder = "Kael: assigned Mind Control break weapon. Loot/equip before Kael becomes active.",
    },
    {
        key = "teron_lance",
        label = "Spirit Lance",
        actionType = "spell",
        spell = "Spirit Lance",
        category = "Teron Ghost",
        encounterIds = { teron_gorefiend = true },
        texture = "Interface\\Icons\\Spell_Holy_SearingLight",
        reminder = "Teron ghost: use if the temporary ghost spell is available. Default pet/action bar remains backup.",
    },
    {
        key = "teron_chains",
        label = "Spirit Chains",
        actionType = "spell",
        spell = "Spirit Chains",
        category = "Teron Ghost",
        encounterIds = { teron_gorefiend = true },
        texture = "Interface\\Icons\\Spell_Shadow_AbominationExplosion",
        reminder = "Teron ghost: root constructs when they approach the raid.",
    },
    {
        key = "teron_volley",
        label = "Spirit Volley",
        actionType = "spell",
        spell = "Spirit Volley",
        category = "Teron Ghost",
        encounterIds = { teron_gorefiend = true },
        texture = "Interface\\Icons\\Spell_Shadow_ShadowBolt",
        reminder = "Teron ghost: AoE constructs when controlled. Use default pet/action bar if this spell button is unavailable.",
    },
}
Addon.ProtectedActions = protectedActions

local function itemToken(itemId)
    return itemId and ("item:" .. tostring(itemId)) or nil
end

local function getOwnedItemToken(action)
    for _, itemId in ipairs(action.itemIds or {}) do
        local count = 0
        if GetItemCount then
            local ok, value = pcall(GetItemCount, itemId, false, false)
            if ok then
                count = tonumber(value) or 0
            end
        end
        if count > 0 then
            return itemToken(itemId)
        end
    end
    return action.item or itemToken(action.itemIds and action.itemIds[1])
end

local function getActionStatus(addon, action)
    if action.actionType == "spell" then
        return { count = nil, ready = nil, known = true }
    end
    if addon.GetConsumableStatus and addon.Consumables and addon.Consumables[action.key] then
        return addon:GetConsumableStatus(action.key)
    end
    local total = 0
    for _, itemId in ipairs(action.itemIds or {}) do
        if GetItemCount then
            local ok, value = pcall(GetItemCount, itemId, false, false)
            if ok then
                total = total + (tonumber(value) or 0)
            end
        end
    end
    return {
        count = total,
        ready = total > 0,
        known = true,
    }
end

local function currentEncounterId()
    local encounter = Addon.GetActiveEncounter and Addon:GetActiveEncounter() or nil
    return encounter and encounter.id or Addon.selectedEncounterId
end

local function actionRelevant(action)
    if not action.encounterIds then
        return true
    end
    local encounterId = currentEncounterId()
    return encounterId and action.encounterIds[encounterId] == true
end

local function runPostClick(action)
    if action.postClick == "archimonde_tears" and Addon.RecordArchimondeTearsClick then
        local ok, message = Addon:RecordArchimondeTearsClick()
        if message then
            Addon:Print(message)
        end
    elseif action.postClick == "vashj_core" then
        local target = UnitName and UnitName("target") or nil
        if target and target ~= "" then
            if SendChatMessage then
                SendChatMessage("<------- TAINTED CORE TO: " .. tostring(target) .. " ! ! !", "YELL")
                SendChatMessage("!!! YOU HAVE THE CORE !!!", "WHISPER", nil, target)
            end
        elseif Addon.Print then
            Addon:Print("Tainted Core clicked. Target the next runner before clicking to throw it.")
        end
    end
end

local function createSecureActionButton(parent, index, action)
    local template = BackdropTemplateMixin and "SecureActionButtonTemplate,BackdropTemplate" or "SecureActionButtonTemplate"
    local button = CreateFrame("Button", "TbcRaidCoachSecureAction" .. index, parent, template)
    button:SetSize(BUTTON_SIZE, BUTTON_SIZE)
    button:RegisterForClicks("AnyUp")
    if action.actionType == "spell" then
        button:SetAttribute("type", "spell")
        button:SetAttribute("spell", action.spell)
    else
        button:SetAttribute("type", "item")
        button:SetAttribute("item", getOwnedItemToken(action))
    end
    UI.ApplyBackdrop(button, 0.07, 0.08, 0.09, 0.95)

    button.icon = button:CreateTexture(nil, "ARTWORK")
    button.icon:SetPoint("CENTER")
    button.icon:SetSize(34, 34)
    button.icon:SetTexture(action.texture)

    button.pulse = button:CreateTexture(nil, "OVERLAY")
    button.pulse:SetPoint("TOPLEFT", button, "TOPLEFT", -3, 3)
    button.pulse:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", 3, -3)
    button.pulse:SetTexture(WHITE_TEXTURE)
    button.pulse:SetBlendMode("ADD")
    button.pulse:SetVertexColor(UI.Theme.gold.r, UI.Theme.gold.g, UI.Theme.gold.b, 0.85)
    button.pulse:SetAlpha(0)

    button.count = UI.CreateText(button, "", "GameFontNormalSmall", 40, "RIGHT")
    button.count:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", -2, 2)

    button.action = action
    button:SetScript("PostClick", function()
        runPostClick(action)
    end)
    UI.AddTooltip(button, action.label, action.reminder)
    return button
end

local function closeProtectedHelper(frame)
    if InCombatLockdown and InCombatLockdown() then
        Addon:Print("Protected action helper can be closed after combat ends.")
        return
    end
    frame:Hide()
end

function Addon:CreateKeybindHelper()
    if self.KeybindHelperFrame then
        return self.KeybindHelperFrame
    end

    if InCombatLockdown and InCombatLockdown() then
        self.pendingKeybindHelper = true
        self:Print("Keybind helper will open after combat ends.")
        return nil
    end

    local frame = UI.CreatePanel("TbcRaidCoachKeybindHelper", UIParent, PANEL_WIDTH, PANEL_HEIGHT, 0.035, 0.04, 0.05, 0.97)
    frame:SetFrameStrata("DIALOG")
    frame:SetPoint("CENTER", UIParent, "CENTER", 90, -80)
    frame:Hide()
    UI.MakeMovable(frame)

    frame.title = UI.CreateText(frame, "Protected Action Helper", "GameFontNormalLarge", 590, "LEFT")
    frame.title:SetPoint("TOPLEFT", frame, "TOPLEFT", 18, -16)
    frame.title:SetTextColor(UI.Theme.gold.r, UI.Theme.gold.g, UI.Theme.gold.b, 1)

    frame.close = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
    frame.close:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -4, -4)
    frame.close:SetScript("OnClick", function()
        closeProtectedHelper(frame)
    end)

    frame.body = UI.CreateText(frame, "Open and position this before combat. These are real secure buttons: TRC can warn and glow, but the player must click the item/spell.", "GameFontHighlight", 620, "LEFT")
    frame.body:SetPoint("TOPLEFT", frame.title, "BOTTOMLEFT", 0, -12)

    frame.scroll = CreateFrame("ScrollFrame", "TbcRaidCoachKeybindHelperScroll", frame, "UIPanelScrollFrameTemplate")
    frame.scroll:SetPoint("TOPLEFT", frame.body, "BOTTOMLEFT", 0, -16)
    frame.scroll:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -34, 18)
    UI.StyleScrollFrame(frame.scroll)

    frame.scrollChild = CreateFrame("Frame", nil, frame.scroll)
    frame.scrollChild:SetSize(620, 320)
    frame.scroll:SetScrollChild(frame.scrollChild)

    frame.buttons = {}
    local x, y = 0, 0
    local previousCategory = nil
    local column = 0
    for index, action in ipairs(protectedActions) do
        if action.category ~= previousCategory then
            if previousCategory then
                if column > 0 then
                    y = y - BUTTON_STEP_Y
                end
                y = y - 16
            end
            previousCategory = action.category
            column = 0
            local category = UI.CreateText(frame.scrollChild, tostring(action.category), "GameFontNormal", 220, "LEFT")
            category:SetPoint("TOPLEFT", frame.scrollChild, "TOPLEFT", x, y)
            category:SetTextColor(UI.Theme.gold.r, UI.Theme.gold.g, UI.Theme.gold.b, 1)
            y = y - 28
        end
        local button = createSecureActionButton(frame.scrollChild, index, action)
        button:SetPoint("TOPLEFT", frame.scrollChild, "TOPLEFT", x + column * BUTTON_STEP_X, y)
        frame.buttons[action.key] = button

        local label = UI.CreateText(frame.scrollChild, action.label, "GameFontNormalSmall", 92, "CENTER")
        label:SetPoint("TOP", button, "BOTTOM", 0, -4)
        frame.buttons[action.key .. "_label"] = label

        column = column + 1
        if column >= BUTTON_COLUMNS then
            column = 0
            y = y - BUTTON_STEP_Y
        end
    end
    if column > 0 then
        y = y - BUTTON_STEP_Y
    end
    frame.scrollChild:SetHeight(math.max(320, math.abs(y) + 24))

    self.KeybindHelperFrame = frame
    return frame
end

function Addon:RefreshKeybindHelper()
    local frame = self.KeybindHelperFrame
    if not frame then
        return
    end

    for _, action in ipairs(protectedActions) do
        local button = frame.buttons[action.key]
        local label = frame.buttons[action.key .. "_label"]
        local status = getActionStatus(self, action)
        local relevant = actionRelevant(action)
        if button and not (InCombatLockdown and InCombatLockdown()) then
            if action.actionType == "spell" then
                button:SetAttribute("type", "spell")
                button:SetAttribute("spell", action.spell)
            else
                button:SetAttribute("type", "item")
                button:SetAttribute("item", getOwnedItemToken(action))
            end
            button:SetAlpha(relevant and 1 or 0.38)
            if label then
                label:SetAlpha(relevant and 1 or 0.5)
            end
        end
        if button and button.count then
            button.count:SetText(status.count and status.count > 0 and tostring(status.count) or "")
        end
    end
end

function Addon:PulseProtectedAction(actionKeys, duration)
    local frame = self.KeybindHelperFrame
    if not frame or not frame.buttons then
        return false
    end

    local keys = type(actionKeys) == "table" and actionKeys or { actionKeys }
    local now = GetTime and GetTime() or 0
    local pulsed = false
    for _, key in ipairs(keys) do
        local button = key and frame.buttons[key] or nil
        if button and button.pulse then
            button._trcPulseUntil = now + (duration or 4)
            button.pulse:SetAlpha(0.9)
            pulsed = true
        end
    end

    if pulsed and not frame._trcPulseActive then
        frame._trcPulseActive = true
        frame:SetScript("OnUpdate", function(self)
            local active = false
            local current = GetTime and GetTime() or 0
            for _, button in pairs(self.buttons or {}) do
                if type(button) == "table" and button.pulse and button._trcPulseUntil then
                    local remaining = button._trcPulseUntil - current
                    if remaining > 0 then
                        active = true
                        local alpha = math.floor(current * 6) % 2 == 0 and 0.9 or 0.35
                        button.pulse:SetAlpha(alpha)
                    else
                        button._trcPulseUntil = nil
                        button.pulse:SetAlpha(0)
                    end
                end
            end
            if not active then
                self._trcPulseActive = nil
                self:SetScript("OnUpdate", nil)
            end
        end)
    end

    return pulsed
end

function Addon:ShowKeybindHelper()
    if InCombatLockdown and InCombatLockdown() then
        local existing = self.KeybindHelperFrame
        if not existing or not existing:IsShown() then
            self.pendingKeybindHelper = true
            self:Print("Protected action helper will open after combat ends. Open it before pull to click encounter items during combat.")
            return
        end
    end

    local frame = self:CreateKeybindHelper()
    if not frame then
        return
    end
    self:RefreshKeybindHelper()
    frame:Show()
end
