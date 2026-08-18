local ADDON_NAME, ns = ...
local Addon = TbcRaidCoach

Addon.dataBrokerMinimapRegistered = Addon.dataBrokerMinimapRegistered or false

function Addon:CreateDataBroker()
    if self.dataBrokerObject then
        return self.dataBrokerObject
    end

    if not LibStub then
        return nil
    end

    local ldb = LibStub("LibDataBroker-1.1", true)
    if not ldb then
        return nil
    end

    local object = ldb:NewDataObject("DJ TBC Raid Assistant", {
        type = "launcher",
        text = "DJ TBC Raid Assistant",
        icon = Addon.logoTexture or "Interface\\Icons\\Ability_Warrior_BattleShout",
        OnClick = function(_, button)
            if button == "RightButton" then
                Addon:ShowPanicInstruction()
            else
                Addon:ToggleEncyclopedia()
            end
        end,
        OnTooltipShow = function(tooltip)
            tooltip:AddLine("DJ TBC Raid Assistant")
            tooltip:AddLine("Left-click: open guide", 1, 1, 1)
            tooltip:AddLine("Right-click: what do I do?", 1, 1, 1)
        end,
    })

    self.dataBrokerObject = object

    local dbIcon = LibStub("LibDBIcon-1.0", true)
    if dbIcon and self.db then
        self.db.minimap = self.db.minimap or {}
        if self.db.minimap.hide == nil then
            self.db.minimap.hide = not self:GetSetting("showMinimapButton")
        end
        dbIcon:Register("DJ TBC Raid Assistant", object, self.db.minimap)
        self.dataBrokerMinimapRegistered = true
    end

    return object
end
