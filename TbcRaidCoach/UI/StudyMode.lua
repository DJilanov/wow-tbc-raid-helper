local ADDON_NAME, ns = ...
local Addon = TbcRaidCoach
local UI = Addon.UI

function Addon:CreateStudyModeFrame()
    if self.StudyModeFrame then
        return self.StudyModeFrame
    end

    local frame = UI.CreatePanel("TbcRaidCoachStudyMode", UIParent, 560, 430, 0.035, 0.04, 0.05, 0.97)
    frame:SetFrameStrata("DIALOG")
    frame:SetPoint("CENTER", UIParent, "CENTER", -30, 30)
    frame:Hide()
    UI.MakeMovable(frame)

    frame.title = UI.CreateText(frame, "Before Tonight Study Mode", "GameFontNormalLarge", 500, "LEFT")
    frame.title:SetPoint("TOPLEFT", frame, "TOPLEFT", 18, -16)
    frame.title:SetTextColor(UI.Theme.gold.r, UI.Theme.gold.g, UI.Theme.gold.b, 1)

    frame.close = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
    frame.close:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -4, -4)

    frame.body = UI.CreateText(frame, "", "GameFontHighlight", 520, "LEFT")
    frame.body:SetPoint("TOPLEFT", frame.title, "BOTTOMLEFT", 0, -16)

    frame.practice = UI.CreateButton(nil, frame, "Practice High Risk", 140, 25)
    frame.practice:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 18, 16)

    frame.next = UI.CreateButton(nil, frame, "Next Lesson", 110, 25)
    frame.next:SetPoint("LEFT", frame.practice, "RIGHT", 8, 0)

    self.StudyModeFrame = frame
    return frame
end

function Addon:ShowStudyMode(raidQuery)
    local key = self.Utils.NormalizeKey(raidQuery or "black_temple")
    if key == "bt" or key == "blacktemple" then
        key = "black_temple"
    elseif key == "hyjal" or key == "mount" then
        key = "mount_hyjal"
    elseif key == "ssc" or key == "serpentshrine" or key == "serpentshrinecavern" then
        key = "serpentshrine_cavern"
    elseif key == "tk" or key == "ttk" or key == "theeye" or key == "tempest" or key == "tempestkeep" then
        key = "tempest_keep"
    end

    local raid = self.raids[key] or self.raids.black_temple
    local context = self:BuildPlayerContext()
    local frame = self:CreateStudyModeFrame()
    local lines = {}
    local lessons = {}
    table.insert(lines, "Tonight's raid: " .. raid.name)
    table.insert(lines, "Role: " .. context.mainRoleLabel)
    table.insert(lines, "Time available: 10 minutes")
    table.insert(lines, "")
    table.insert(lines, "Highest-value lessons:")

    for _, encounter in ipairs(self:GetBossesForRaid(raid.id)) do
        for _, ability in ipairs(encounter.abilities or {}) do
            local roleRelevant = ability.roleText and ability.roleText[context.mainRole]
            if roleRelevant or ability.priority == "personal_lethal" or ability.priority == "personal_danger" or ability.assignmentType then
                table.insert(lessons, {
                    encounter = encounter,
                    ability = ability,
                    score = self:GetAlertPriority(ability.priority) + (roleRelevant and 15 or 0) + (ability.assignmentType and 8 or 0),
                })
            end
        end
    end

    table.sort(lessons, function(left, right)
        return left.score > right.score
    end)

    while #lessons > 8 do
        table.remove(lessons)
    end

    for index, lesson in ipairs(lessons) do
        table.insert(lines, tostring(index) .. ". " .. lesson.encounter.name .. ": " .. (lesson.ability.normalText or lesson.ability.name))
    end

    table.insert(lines, "")
    table.insert(lines, "Consumables to check:")
    local seenConsumables = {}
    for _, encounter in ipairs(self:GetBossesForRaid(raid.id)) do
        for _, keyName in ipairs(encounter.consumables or {}) do
            if not seenConsumables[keyName] then
                local status = self:GetConsumableStatus(keyName)
                table.insert(lines, "- " .. status.label)
                seenConsumables[keyName] = true
            end
        end
    end

    frame.lessonIndex = 1
    frame.lessons = lessons
    frame.body:SetText(table.concat(lines, "\n"))
    frame.practice:SetScript("OnClick", function()
        local lesson = frame.lessons and frame.lessons[frame.lessonIndex or 1]
        if lesson then
            Addon:TriggerAbility(lesson.encounter.id, lesson.ability.id)
        end
    end)
    frame.next:SetScript("OnClick", function()
        if frame.lessons and #frame.lessons > 0 then
            frame.lessonIndex = ((frame.lessonIndex or 1) % #frame.lessons) + 1
            local lesson = frame.lessons[frame.lessonIndex]
            Addon:Print("Study lesson " .. tostring(frame.lessonIndex) .. ": " .. lesson.encounter.name .. " - " .. lesson.ability.name)
        end
    end)
    frame:Show()
end
