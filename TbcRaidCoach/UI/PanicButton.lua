local ADDON_NAME, ns = ...
local Addon = TbcRaidCoach
local UI = Addon.UI

local MIN_PANIC_SIZE = 24
local MAX_PANIC_SIZE = 72
local DEFAULT_PANIC_SIZE = 38

local function clampPanicSize(value)
    value = tonumber(value) or DEFAULT_PANIC_SIZE
    return math.floor(math.max(MIN_PANIC_SIZE, math.min(MAX_PANIC_SIZE, value)) + 0.5)
end

function Addon:GetPanicButtonSize()
    return clampPanicSize(self:GetSetting("panicButtonSize"))
end

function Addon:SetPanicButtonSize(value)
    self:SetSetting("panicButtonSize", clampPanicSize(value))
    self:UpdatePanicButton()
end

function Addon:ApplyPanicButtonLayout()
    local button = self.PanicButton
    if not button then
        return
    end

    local size = self:GetPanicButtonSize()
    button:SetSize(size, size)
    if button.icon then
        button.icon:SetSize(math.max(16, size - 8), math.max(16, size - 8))
    end
    if self.profile and self.profile.panicButtonPosition then
        UI.PositionFromSaved(button, self.profile.panicButtonPosition, "CENTER", 320, -120)
    else
        button:ClearAllPoints()
        button:SetPoint("CENTER", UIParent, "CENTER", 320, -120)
    end
end

function Addon:CreatePanicButton()
    if self.PanicButton then
        return self.PanicButton
    end

    local button = UI.CreateIconButton("TbcRaidCoachPanicButton", UIParent, self.logoTexture or "Interface\\Icons\\INV_Misc_QuestionMark", self:GetPanicButtonSize())
    button:SetFrameStrata("MEDIUM")
    button:SetScript("OnClick", function()
        Addon:ShowPanicInstruction()
    end)
    UI.MakeMovable(button, function(frame)
        Addon.profile = Addon.profile or {}
        Addon.profile.panicButtonPosition = Addon.profile.panicButtonPosition or {}
        UI.SavePosition(frame, Addon.profile.panicButtonPosition)
    end)
    UI.AddTooltip(button, "What do I do?", "Shows the current best role-aware instruction.")
    self.PanicButton = button
    self:ApplyPanicButtonLayout()

    if not self:GetSetting("showPanicButton") then
        button:Hide()
    end

    return button
end

function Addon:UpdatePanicButton()
    local button = self:CreatePanicButton()
    self:ApplyPanicButtonLayout()
    if self:GetSetting("showPanicButton") then
        button:Show()
    else
        button:Hide()
    end
end
