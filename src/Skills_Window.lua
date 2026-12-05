
-- =========================================================
-- DragonRealms UI
-- Skills Window v0.4.0
-- Theme-aware; opens from the Windows menu
-- Integrated with DRWindowManager
-- =========================================================

DRUI = DRUI or {}

if not DRWindowManager then
    error("DRWindowManager must be loaded before Skills.")
end

local WM = DRWindowManager

-- =========================================================
-- CLEANUP
-- =========================================================

if DRUI.skillsHandler then
    killAnonymousEventHandler(DRUI.skillsHandler)
    DRUI.skillsHandler = nil
end

if DRUI.skillsThemeHandler then
    killAnonymousEventHandler(DRUI.skillsThemeHandler)
    DRUI.skillsThemeHandler = nil
end

if DRUI.skillsVisibilityTimer then
    killTimer(DRUI.skillsVisibilityTimer)
    DRUI.skillsVisibilityTimer = nil
end

if DRUI.skillsWindow then
    DRUI.skillsWindow:hide()
end

if DRUI.skillsButton then
    DRUI.skillsButton:hide()
end

DRUI.skillsVisible = false
DRUI.skillsTrainingOnly = DRUI.skillsTrainingOnly or false
DRUI.lastSkillsOutput = nil

-- =========================================================
-- CONFIGURATION
-- =========================================================

DRUI.skillsetOrder = {
    "Survival",
    "Weapon",
    "Armor",
    "Magic",
    "Lore"
}

DRUI.skillColors = {
    normal = "<220,215,230>",
    training = "<190,145,245>",
    locked = "<255,170,65>",
    heading = "<196,161,236>",
    divider = "<85,75,100>",
    muted = "<140,130,155>",
    white = "<255,255,255>"
}

DRUI.skillsStyles = {
    buttonNormal = [[
        background-color: #30243e;
        color: #d7baf8;
        border: 1px solid #59416e;
        border-radius: 5px;
    ]],

    buttonActive = [[
        background-color: #65488c;
        color: #ffffff;
        border: 1px solid #a581ce;
        border-radius: 5px;
    ]],

    background = [[
        background-color: #14121b;
    ]],

    filter = [[
        background-color: #30243e;
        color: #d7baf8;
        border: 1px solid #59416e;
        border-radius: 4px;
    ]]
}

-- =========================================================
-- WINDOW VISIBILITY
-- =========================================================

function DRUI.syncSkillsVisibility()

    local entry = WM.get("skills")

    if not entry then
        return
    end

    local visible = not entry.container.hidden
    local changed = visible ~= DRUI.skillsVisible

    DRUI.skillsVisible = visible
    entry.visible = visible

    if changed and DRUI.skillsButton then

        if visible then
            DRUI.skillsButton:setStyleSheet(
                DRUI.skillsStyles.buttonActive
            )
        else
            DRUI.skillsButton:setStyleSheet(
                DRUI.skillsStyles.buttonNormal
            )
        end

    end

    if changed and visible then
        DRUI.updateSkills(true)
    end
end

-- =========================================================
-- SKILL DISPLAY
-- =========================================================

function DRUI.updateSkills(force)

    if not DRUI.skillsWindow then
        return
    end

    if DRUI.skillsWindow.hidden then
        return
    end

    if not DRUI.skillsConsole then
        return
    end

    local console = DRUI.skillsConsole
    local colors = DRUI.skillColors

    if not DRBridge or not DRBridge.skills then

        local waiting = colors.muted ..
            "Waiting for Lich data...\n"

        if DRUI.lastSkillsOutput ~= waiting then
            console:clear()
            console:decho(waiting)
            DRUI.lastSkillsOutput = waiting
        end

        return
    end

    local groups = {}
    local training = 0
    local locked = 0
    local output = {}

    for _, skill in ipairs(DRBridge.skills) do

        local group = skill.skillset or "Other"
        local xp = tonumber(skill.xp) or 0

        groups[group] = groups[group] or {}

        if xp > 0 then
            training = training + 1
        end

        if xp >= 34 then
            locked = locked + 1
        end

        if not DRUI.skillsTrainingOnly or xp > 0 then
            table.insert(groups[group], skill)
        end
    end

    -- Training summary

    table.insert(output, string.format(
        "%sTraining: %s%d  %sMindlocked: %s%d\n\n",
        colors.white,
        colors.training,
        training,
        colors.white,
        colors.locked,
        locked
    ))

    -- Column headings

    table.insert(output, string.format(
        "%s%-17s %4s %5s %5s\n",
        colors.muted,
        "Skill",
        "Rank",
        "Prog",
        "Mind"
    ))

    -- Build group order, including unknown skillsets

    local groupOrder = {}
    local knownGroups = {}

    for _, groupName in ipairs(DRUI.skillsetOrder) do
        table.insert(groupOrder, groupName)
        knownGroups[groupName] = true
    end

    local extraGroups = {}

    for groupName in pairs(groups) do
        if not knownGroups[groupName] then
            table.insert(extraGroups, groupName)
        end
    end

    table.sort(extraGroups)

    for _, groupName in ipairs(extraGroups) do
        table.insert(groupOrder, groupName)
    end

    -- Render skills

    for _, groupName in ipairs(groupOrder) do

        local skills = groups[groupName]

        if skills and #skills > 0 then

            table.insert(output,
                "\n" .. colors.heading ..
                string.upper(groupName) .. "\n"
            )

            table.insert(output,
                colors.divider ..
                string.rep("-", 35) .. "\n"
            )

            for _, skill in ipairs(skills) do

                local rank = tonumber(skill.rank) or 0
                local percent = tonumber(skill.percent) or 0
                local xp = tonumber(skill.xp) or 0

                local color = colors.normal

                if xp >= 34 then
                    color = colors.locked
                elseif xp > 0 then
                    color = colors.training
                end

                table.insert(output, string.format(
                    "%s%-17s %4d %4d%% %2d/34\n",
                    color,
                    skill.name or "Unknown",
                    rank,
                    percent,
                    xp
                ))
            end
        end
    end

    if DRUI.skillsTrainingOnly and training == 0 then

        table.insert(output,
            "\n" .. colors.muted ..
            "No skills currently training.\n"
        )

    end

    local rendered = table.concat(output)

    -- Prevent unnecessary redraws

    if force ~= true and
       rendered == DRUI.lastSkillsOutput then
        return
    end

    DRUI.lastSkillsOutput = rendered

    console:clear()
    console:decho(rendered)
end

-- =========================================================
-- TOGGLE SKILLS WINDOW
-- =========================================================

function DRUI.toggleSkills()

    local entry = WM.get("skills")

    if not entry then
        return
    end

    WM.toggle("skills")

    if not entry.container.hidden then
        entry.container:raise()
    end

    DRUI.syncSkillsVisibility()
end

-- =========================================================
-- TRAINING FILTER
-- =========================================================

function DRUI.toggleTrainingFilter()

    DRUI.skillsTrainingOnly =
        not DRUI.skillsTrainingOnly

    if DRUI.skillsTrainingOnly then

        DRUI.skillsFilter:echo(
            "<center>Training Only</center>"
        )

    else

        DRUI.skillsFilter:echo(
            "<center>All Skills</center>"
        )

    end

    DRUI.updateSkills(true)
end

-- =========================================================
-- BUILD SKILLS WINDOW
-- =========================================================

function DRUI.buildSkills()

    -- The Skills window opens from the Windows menu, so there
    -- is no sidebar button any more.

    -- Calculate initial right-side position

    local screenWidth, screenHeight =
        getMainWindowSize()

    local windowWidth = 445

    local windowHeight =
        math.max(300, math.floor(screenHeight * 0.85))

    -- Create managed floating window

    local entry = WM.create("skills", {
        title = "Character Skills",
        x = math.max((DRUI.sidebarWidth or 240) + 10, screenWidth - windowWidth - 20),
        y = 15,
        width = windowWidth,
        height = windowHeight,
        visible = false
    })

    DRUI.skillsWindow = entry.container
    DRUI.skillsContent = entry.content

    -- Only construct children once

    if not entry.skillsBackground then

        entry.skillsBackground = Geyser.Label:new({
            name = "DRManagedSkillsBackground",
            x = 0,
            y = 0,
            width = "100%",
            height = "100%"
        }, entry.content)

        entry.skillsBackground:setStyleSheet(
            DRUI.skillsStyles.background
        )

        -- Responsive training filter

        entry.skillsFilter = Geyser.Label:new({
            name = "DRManagedSkillsFilter",
            x = 10,
            y = 30,
            width = "-10px",
            height = 28
        }, entry.content)

        entry.skillsFilter:setStyleSheet(
            DRUI.skillsStyles.filter
        )

        -- Responsive scrollable skill console

        entry.skillsConsole = Geyser.MiniConsole:new({
            name = "DRManagedSkillsConsole",
            x = 10,
            y = 68,
            width = "-10px",
            height = "-10px"
        }, entry.content)

        entry.skillsConsole:enableScrollBar()
        entry.skillsConsole:disableAutoWrap()
        entry.skillsConsole:enableHorizontalScrollBar()

    end

    -- Restore references

    DRUI.skillsBackground = entry.skillsBackground
    DRUI.skillsFilter = entry.skillsFilter
    DRUI.skillsConsole = entry.skillsConsole

    DRUI.skillsFilter:setClickCallback(
        "DRUI.toggleTrainingFilter"
    )

    if DRUI.skillsTrainingOnly then

        DRUI.skillsFilter:echo(
            "<center>Training Only</center>"
        )

    else

        DRUI.skillsFilter:echo(
            "<center>All Skills</center>"
        )

    end

    WM.hide("skills")
    DRUI.syncSkillsVisibility()
end

-- =========================================================
-- THEME
-- Every color in the window comes from the active theme.
-- =========================================================

function DRUI.applySkillsTheme()

    local TM = DRThemeManager
    if not TM then return end

    local t = TM.get()
    local f = TM.getFonts()
    local col = TM.dechoColor

    DRUI.skillColors = {
        normal = col(t.foreground),
        training = col(t.accent),
        locked = col(TM.getColor("mindlocked") or t.accent),
        heading = col(t.accent),
        divider = col(t.border),
        muted = col(t.muted),
        white = col(t.foreground)
    }

    DRUI.skillsStyles = {
        buttonNormal = TM.buttonStyle(false),
        buttonActive = TM.buttonStyle(true),
        background = string.format("background-color: %s;", t.panel),
        filter = TM.buttonStyle(false)
    }

    if DRUI.skillsBackground then
        DRUI.skillsBackground:setStyleSheet(DRUI.skillsStyles.background)
    end

    if DRUI.skillsFilter then
        DRUI.skillsFilter:setStyleSheet(DRUI.skillsStyles.filter)
    end

    if DRUI.skillsConsole then
        DRUI.skillsConsole:setColor(TM.rgb(t.panel))
        if DRUI.skillsConsole.setFont then
            DRUI.skillsConsole:setFont(f.data)
        end
        DRUI.skillsConsole:setFontSize(f.dataSize)
    end

    DRUI.lastSkillsOutput = nil
    DRUI.updateSkills(true)
end

-- =========================================================
-- VISIBILITY MONITOR
-- =========================================================

-- Native window controls can change visibility without
-- invoking our sidebar button callback.

function DRUI.monitorSkillsVisibility()

    DRUI.syncSkillsVisibility()

    DRUI.skillsVisibilityTimer = tempTimer(
        0.25,
        function()
            DRUI.monitorSkillsVisibility()
        end
    )
end

-- =========================================================
-- INITIALIZATION
-- =========================================================

DRUI.buildSkills()
DRUI.applySkillsTheme()

DRUI.skillsThemeHandler = registerAnonymousEventHandler(
    "DRThemeChanged",
    "DRUI.applySkillsTheme"
)

DRUI.skillsHandler = registerAnonymousEventHandler(
    "DRBridgeUpdated",
    "DRUI.updateSkills"
)

DRUI.monitorSkillsVisibility()

cecho(
    "\n<green>[DuskdreamGUI] " ..
    "<white>Skills Window v0.4.0 loaded.\n"
)
