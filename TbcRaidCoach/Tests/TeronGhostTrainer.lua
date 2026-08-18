local ADDON_NAME, ns = ...
local Addon = TbcRaidCoach
local UI = Addon.UI

function Addon:CreateTeronGhostTrainer()
    if self.TeronGhostTrainer then
        return self.TeronGhostTrainer
    end

    local frame = UI.CreatePanel("TbcRaidCoachTeronGhostTrainer", UIParent, 560, 430, 0.035, 0.04, 0.05, 0.97)
    frame:SetFrameStrata("DIALOG")
    frame:SetPoint("CENTER", UIParent, "CENTER", 0, 40)
    frame:Hide()
    UI.MakeMovable(frame)

    frame.title = UI.CreateText(frame, "Teron Gorefiend Ghost Trainer", "GameFontNormalLarge", 500, "LEFT")
    frame.title:SetPoint("TOPLEFT", frame, "TOPLEFT", 18, -16)
    frame.title:SetTextColor(UI.Theme.gold.r, UI.Theme.gold.g, UI.Theme.gold.b, 1)

    frame.close = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
    frame.close:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -4, -4)

    frame.body = UI.CreateText(frame, "", "GameFontHighlight", 520, "LEFT")
    frame.body:SetPoint("TOPLEFT", frame.title, "BOTTOMLEFT", 0, -16)
    frame.body:SetText(table.concat({
        "Goal: kill your constructs before they reach the raid.",
        "",
        "1. Move to the assigned ghost spot when Shadow of Death is on you.",
        "2. After death, slow and control constructs immediately.",
        "3. Kill the closest or most dangerous construct first.",
        "4. Keep constructs away from healers and the boss stack.",
        "5. The real fight is faster and messier than practice, so prepare early.",
        "",
        "This trainer uses the same alert overlay as combat practice.",
    }, "\n"))

    frame.shadow = UI.CreateButton(nil, frame, "Practice Shadow", 124, 25)
    frame.shadow:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 18, 16)
    frame.shadow:SetScript("OnClick", function()
        Addon:TriggerAbility("teron_gorefiend", "shadow_of_death")
    end)

    frame.crush = UI.CreateButton(nil, frame, "Practice Crush", 120, 25)
    frame.crush:SetPoint("LEFT", frame.shadow, "RIGHT", 8, 0)
    frame.crush:SetScript("OnClick", function()
        Addon:TriggerAbility("teron_gorefiend", "crushing_shadows")
    end)

    frame.incinerate = UI.CreateButton(nil, frame, "Practice Fire", 112, 25)
    frame.incinerate:SetPoint("LEFT", frame.crush, "RIGHT", 8, 0)
    frame.incinerate:SetScript("OnClick", function()
        Addon:TriggerAbility("teron_gorefiend", "incinerate")
    end)

    self.TeronGhostTrainer = frame
    return frame
end

function Addon:ShowTeronGhostTrainer()
    local frame = self:CreateTeronGhostTrainer()
    frame:Show()
end
