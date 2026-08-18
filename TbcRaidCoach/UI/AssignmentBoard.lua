local ADDON_NAME, ns = ...
local Addon = TbcRaidCoach
local UI = Addon.UI

local roleCycle = { "None", "Main Tank", "Off Tank", "Tank Healer", "Raid Healer", "Decurser", "Interrupt", "Kiter", "Soaker", "Special Tank", "Assigned Bait" }

local function nextRole(current)
    for index, role in ipairs(roleCycle) do
        if role == current then
            return roleCycle[(index % #roleCycle) + 1]
        end
    end
    return roleCycle[2]
end

local function getRoster()
    local roster = {}
    if IsInRaid and IsInRaid() then
        local count = GetNumGroupMembers and GetNumGroupMembers() or 0
        for index = 1, count do
            local unit = "raid" .. index
            local name = UnitName and UnitName(unit)
            if name then
                local _, classFile = UnitClass(unit)
                table.insert(roster, {
                    name = name,
                    classFile = classFile,
                    unit = unit,
                    groupRole = UnitGroupRolesAssigned and UnitGroupRolesAssigned(unit) or "NONE",
                })
            end
        end
    elseif IsInGroup and IsInGroup() then
        local playerName = UnitName and UnitName("player") or "Player"
        table.insert(roster, { name = playerName, unit = "player", groupRole = UnitGroupRolesAssigned and UnitGroupRolesAssigned("player") or "NONE" })
        local count = GetNumSubgroupMembers and GetNumSubgroupMembers() or 0
        for index = 1, count do
            local unit = "party" .. index
            local name = UnitName and UnitName(unit)
            if name then
                table.insert(roster, { name = name, unit = unit, groupRole = UnitGroupRolesAssigned and UnitGroupRolesAssigned(unit) or "NONE" })
            end
        end
    else
        table.insert(roster, { name = UnitName and UnitName("player") or "Player", unit = "player", groupRole = "NONE" })
    end
    table.sort(roster, function(left, right)
        return left.name < right.name
    end)
    return roster
end

local function selectedEncounter()
    return Addon.selectedEncounterId and Addon:GetEncounter(Addon.selectedEncounterId) or Addon:GetActiveEncounter() or Addon:FindEncounterByUnit("target")
end

local function saveRows(addon, rows, encounter, broadcast)
    if not encounter then
        addon:Print("Select or target a supported boss first.")
        return false
    end

    for _, row in ipairs(rows or {}) do
        local role = row.roleButton.role
        local assignment = {
            encounterRole = role,
            position = row.position:GetText() or "",
            assignmentType = row.roleButton.assignmentType or addon:InferAssignmentType(role, row.position:GetText(), row.note:GetText()),
            customText = row.note:GetText() or "",
        }
        addon:SetRosterAssignment(encounter.id, row.player.name, assignment)
        if broadcast and role and role ~= "None" then
            addon:BroadcastAssignment(row.player.name, encounter.id, assignment)
        end
    end

    addon:Print("Assignments saved for " .. encounter.name .. ".")
    return true
end

local function applyTemplateToRows(addon, rows, encounter)
    if not encounter then
        addon:Print("Select or target a supported boss first.")
        return false
    end

    local template = addon:GetAssignmentTemplates(encounter.id)[1]
    if not template then
        addon:Print("No assignment template exists for " .. encounter.name .. ".")
        return false
    end

    for index, row in ipairs(rows or {}) do
        local slot = template.slots[((index - 1) % #template.slots) + 1]
        row.roleButton.role = slot.encounterRole or "None"
        row.roleButton.assignmentType = slot.assignmentType or addon:InferAssignmentType(slot.encounterRole, slot.position, slot.customText)
        row.roleButton:SetText(row.roleButton.role)
        row.position:SetText(slot.position or "")
        row.note:SetText(slot.customText or "")
    end

    addon:Print("Applied template: " .. template.name .. ".")
    return true
end

function Addon:CreateAssignmentBoard()
    if self.AssignmentBoard then
        return self.AssignmentBoard
    end

    local frame = UI.CreatePanel("TbcRaidCoachAssignmentBoard", UIParent, 760, 620, 0.035, 0.04, 0.05, 0.97)
    frame:SetFrameStrata("DIALOG")
    frame:SetPoint("CENTER", UIParent, "CENTER", 20, 20)
    frame:Hide()
    UI.MakeMovable(frame)

    frame.title = UI.CreateText(frame, "Assignment Board", "GameFontNormalLarge", 560, "LEFT")
    frame.title:SetPoint("TOPLEFT", frame, "TOPLEFT", 18, -16)
    frame.title:SetTextColor(UI.Theme.gold.r, UI.Theme.gold.g, UI.Theme.gold.b, 1)

    frame.close = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
    frame.close:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -4, -4)

    frame.encounter = UI.CreateText(frame, "", "GameFontHighlight", 560, "LEFT")
    frame.encounter:SetPoint("TOPLEFT", frame.title, "BOTTOMLEFT", 0, -8)

    frame.scroll = CreateFrame("ScrollFrame", "TbcRaidCoachAssignmentScroll", frame, "UIPanelScrollFrameTemplate")
    frame.scroll:SetPoint("TOPLEFT", frame, "TOPLEFT", 18, -78)
    frame.scroll:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -36, 56)
    UI.StyleScrollFrame(frame.scroll)

    frame.child = CreateFrame("Frame", nil, frame.scroll)
    frame.child:SetSize(690, 900)
    frame.scroll:SetScrollChild(frame.child)

    frame.broadcast = UI.CreateButton(nil, frame, "Broadcast All", 120, 26)
    frame.broadcast:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 18, 18)
    frame.broadcast:SetScript("OnClick", function()
        Addon:BroadcastAssignmentBoard()
    end)

    frame.save = UI.CreateButton(nil, frame, "Save Local", 100, 26)
    frame.save:SetPoint("LEFT", frame.broadcast, "RIGHT", 8, 0)
    frame.save:SetScript("OnClick", function()
        Addon:SaveAssignmentBoard()
    end)

    frame.template = UI.CreateButton(nil, frame, "Apply Template", 124, 26)
    frame.template:SetPoint("LEFT", frame.save, "RIGHT", 8, 0)
    frame.template:SetScript("OnClick", function()
        Addon:ApplyFirstAssignmentTemplate()
    end)

    self.AssignmentBoard = frame
    return frame
end

function Addon:RenderAssignmentBoard()
    local frame = self:CreateAssignmentBoard()
    local encounter = selectedEncounter()
    UI.Clear(frame.child)
    frame.encounter:SetText("Boss: " .. (encounter and encounter.name or "select or target a supported boss"))
    frame.rows = {}

    local y = -2
    for index, player in ipairs(getRoster()) do
        local saved = encounter and self:GetRosterAssignment(encounter.id, player.name) or nil
        local role = saved and saved.encounterRole or "None"

        local name = UI.Track(frame.child, UI.CreateText(frame.child, player.name, "GameFontNormal", 150, "LEFT"))
        name:SetPoint("TOPLEFT", frame.child, "TOPLEFT", 0, y - 4)

        local roleButton = UI.Track(frame.child, UI.CreateButton(nil, frame.child, role, 126, 24))
        roleButton:SetPoint("LEFT", name, "RIGHT", 6, 0)
        roleButton.role = role
        roleButton.assignmentType = saved and saved.assignmentType or Addon:InferAssignmentType(role, saved and saved.position or "", saved and saved.customText or "")
        roleButton:SetScript("OnClick", function(self)
            self.role = nextRole(self.role)
            self.assignmentType = Addon:InferAssignmentType(self.role)
            self:SetText(self.role)
        end)

        local position = UI.Track(frame.child, CreateFrame("EditBox", nil, frame.child, "InputBoxTemplate"))
        position:SetSize(160, 24)
        position:SetAutoFocus(false)
        position:SetText(saved and saved.position or "")
        position:SetPoint("LEFT", roleButton, "RIGHT", 10, 0)

        local note = UI.Track(frame.child, CreateFrame("EditBox", nil, frame.child, "InputBoxTemplate"))
        note:SetSize(210, 24)
        note:SetAutoFocus(false)
        note:SetText(saved and saved.customText or "")
        note:SetPoint("LEFT", position, "RIGHT", 10, 0)

        local send = UI.Track(frame.child, UI.CreateButton(nil, frame.child, "Send", 62, 22))
        send:SetPoint("LEFT", note, "RIGHT", 8, 0)
        send:SetScript("OnClick", function()
            if encounter then
                local assignment = {
                    encounterRole = roleButton.role,
                    position = position:GetText() or "",
                    assignmentType = roleButton.assignmentType or Addon:InferAssignmentType(roleButton.role, position:GetText(), note:GetText()),
                    customText = note:GetText() or "",
                }
                Addon:SetRosterAssignment(encounter.id, player.name, assignment)
                Addon:BroadcastAssignment(player.name, encounter.id, assignment)
            end
        end)

        frame.rows[index] = {
            player = player,
            roleButton = roleButton,
            position = position,
            note = note,
        }

        y = y - 30
    end

    frame.child:SetHeight(math.max(900, math.abs(y) + 40))
end

function Addon:SaveAssignmentBoard()
    local frame = self:CreateAssignmentBoard()
    local encounter = selectedEncounter()
    saveRows(self, frame.rows, encounter, false)
end

function Addon:BroadcastAssignmentBoard()
    local frame = self:CreateAssignmentBoard()
    local encounter = selectedEncounter()
    saveRows(self, frame.rows, encounter, true)
end

function Addon:ApplyFirstAssignmentTemplate()
    local frame = self:CreateAssignmentBoard()
    local encounter = selectedEncounter()
    applyTemplateToRows(self, frame.rows, encounter)
end

function Addon:ShowAssignmentBoard()
    local frame = self:CreateAssignmentBoard()
    self:RenderAssignmentBoard()
    frame:Show()
end

function Addon:ShowAssignmentBoardInFrame(options)
    local encounter = selectedEncounter()
    local frame, parent, y = self:BeginMainTab("assign", "Assignment Board", 1100, self:MainRouteOptions("tools.assignments", options, encounter and { encounterId = encounter.id } or nil))
    local rows = {}
    self.embeddedAssignmentRows = rows

    local bossName = encounter and encounter.name or "select or target a supported boss"
    if self.Utils and self.Utils.Truncate then
        bossName = self.Utils.Truncate(bossName, 26)
    end
    local boss = UI.Track(parent, UI.CreateText(parent, "Boss: " .. bossName, "GameFontHighlight", 210, "LEFT"))
    boss:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
    boss:SetTextColor(UI.Theme.arcane.r, UI.Theme.arcane.g, UI.Theme.arcane.b, 1)

    local broadcast = UI.Track(parent, UI.CreateButton(nil, parent, "Broadcast All", 120, 24))
    broadcast:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -8, y + 2)
    broadcast:SetScript("OnClick", function()
        saveRows(Addon, rows, encounter, true)
    end)

    local save = UI.Track(parent, UI.CreateButton(nil, parent, "Save Local", 100, 24))
    save:SetPoint("RIGHT", broadcast, "LEFT", -8, 0)
    save:SetScript("OnClick", function()
        saveRows(Addon, rows, encounter, false)
    end)

    local template = UI.Track(parent, UI.CreateButton(nil, parent, "Apply Template", 124, 24))
    template:SetPoint("RIGHT", save, "LEFT", -8, 0)
    template:SetScript("OnClick", function()
        applyTemplateToRows(Addon, rows, encounter)
    end)

    y = y - 38
    local headers = {
        { text = "Player", x = 0, width = 112 },
        { text = "Role", x = 118, width = 112 },
        { text = "Position", x = 238, width = 120 },
        { text = "Note", x = 366, width = 150 },
    }
    for _, item in ipairs(headers) do
        local label = UI.Track(parent, UI.CreateText(parent, item.text, "GameFontNormalSmall", item.width, "LEFT"))
        label:SetPoint("TOPLEFT", parent, "TOPLEFT", item.x, y)
        label:SetTextColor(UI.Theme.gold.r, UI.Theme.gold.g, UI.Theme.gold.b, 1)
    end
    y = y - 24

    for index, player in ipairs(getRoster()) do
        local saved = encounter and self:GetRosterAssignment(encounter.id, player.name) or nil
        local role = saved and saved.encounterRole or "None"

        local name = UI.Track(parent, UI.CreateText(parent, player.name, "GameFontNormalSmall", 112, "LEFT"))
        name:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y - 4)

        local roleButton = UI.Track(parent, UI.CreateButton(nil, parent, role, 112, 23))
        roleButton:SetPoint("TOPLEFT", parent, "TOPLEFT", 118, y)
        roleButton.role = role
        roleButton.assignmentType = saved and saved.assignmentType or Addon:InferAssignmentType(role, saved and saved.position or "", saved and saved.customText or "")
        roleButton:SetScript("OnClick", function(self)
            self.role = nextRole(self.role)
            self.assignmentType = Addon:InferAssignmentType(self.role)
            self:SetText(self.role)
        end)

        local position = UI.Track(parent, CreateFrame("EditBox", nil, parent, "InputBoxTemplate"))
        position:SetSize(120, 23)
        position:SetAutoFocus(false)
        position:SetText(saved and saved.position or "")
        position:SetPoint("TOPLEFT", parent, "TOPLEFT", 238, y)

        local note = UI.Track(parent, CreateFrame("EditBox", nil, parent, "InputBoxTemplate"))
        note:SetSize(150, 23)
        note:SetAutoFocus(false)
        note:SetText(saved and saved.customText or "")
        note:SetPoint("TOPLEFT", parent, "TOPLEFT", 366, y)

        local send = UI.Track(parent, UI.CreateButton(nil, parent, "Send", 50, 21))
        send:SetPoint("TOPLEFT", parent, "TOPLEFT", 526, y + 1)
        send:SetScript("OnClick", function()
            saveRows(Addon, { rows[index] }, encounter, true)
        end)

        rows[index] = {
            player = player,
            roleButton = roleButton,
            position = position,
            note = note,
        }

        y = y - 30
    end

    frame.scrollChild:SetHeight(math.max(900, math.abs(y) + 80))
end
