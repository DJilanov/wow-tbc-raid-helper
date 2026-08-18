local ADDON_NAME, ns = ...
local Addon = TbcRaidCoach
local UI = Addon.UI

function Addon:CreateGuideButton()
    if self.GuideButton then
        return self.GuideButton
    end

    local button = UI.CreateButton("TbcRaidCoachGuideButton", UIParent, "Guide", 74, 24)
    button:SetFrameStrata("MEDIUM")
    button:Hide()
    button:SetScript("OnClick", function(self)
        if self.encounterId then
            Addon:NavigateToRoute("boss.guide", { encounterId = self.encounterId, section = "overview" })
        end
    end)
    UI.AddTooltip(button, "Open boss guide", "Role-aware guide for the targeted raid boss.")

    self.GuideButton = button
    return button
end

function Addon:UpdateGuideButton()
    local button = self:CreateGuideButton()
    if not self:GetSetting("showGuideButton") then
        button:Hide()
        return
    end

    local encounter = self:FindEncounterByUnit("target") or self:FindEncounterByUnit("mouseover")
    if not encounter then
        button:Hide()
        return
    end

    button.encounterId = encounter.id
    button:ClearAllPoints()
    if TargetFrame and UnitExists and UnitExists("target") then
        button:SetPoint("BOTTOMRIGHT", TargetFrame, "BOTTOMRIGHT", 18, -12)
    else
        button:SetPoint("CENTER", UIParent, "CENTER", 0, 120)
    end
    button:Show()
end
