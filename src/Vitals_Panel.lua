
-- =========================================================
-- DragonRealms Frontend
-- Vitals Panel v0.4.0
-- Theme Manager Integration
-- =========================================================

DRUI = DRUI or {}

local UI = DRUI

-- =========================================================
-- DEPENDENCIES
-- =========================================================

if not DRThemeManager then
    error("DRThemeManager must load before Vitals Panel.")
end

local TM = DRThemeManager

-- =========================================================
-- CLEANUP
-- =========================================================

if UI.vitalsHandler then
    killAnonymousEventHandler(UI.vitalsHandler)
    UI.vitalsHandler = nil
end

if UI.extrasHandler then
    killAnonymousEventHandler(UI.extrasHandler)
    UI.extrasHandler = nil
end

if UI.vitalsThemeHandler then
    killAnonymousEventHandler(UI.vitalsThemeHandler)
    UI.vitalsThemeHandler = nil
end

-- =========================================================
-- CONFIGURATION
-- =========================================================

UI.sidebarWidth = 280
UI.sidebarInner = UI.sidebarWidth - 24

-- Character portraits: <profile>/DuskdreamGUI_data/portraits/<Name>.png
UI.portraitDir = getMudletHomeDir():gsub("\\", "/") .. "/DuskdreamGUI_data/portraits/"
UI.portraitWidth = 112
UI.portraitHeight = 140
UI.gaugeSpacing = 38

-- Set by the header layout: where the gauges and the status
-- panel start (they move down when a portrait is shown).
UI.gaugesTop = UI.gaugesTop or 65
UI.statusTop = UI.statusTop or 235

-- Full name (first + last) comes from the INFO "Name:" line,
-- remembered per character in <profile>/DuskdreamGUI_data/.
UI.charFile = getMudletHomeDir():gsub("\\", "/") .. "/DuskdreamGUI_data/character.lua"
UI.character = UI.character or {}

-- Players / NPCs list
UI.locationHeight = 90
UI.peopleMaxLines = 4     -- per section, then "+N more"

UI.vitalDefinitions = {
    {
        key = "health",
        name = "Health"
    },
    {
        key = "stamina",
        name = "Stamina"
    },
    {
        key = "concentration",
        name = "Concentration"
    },
    {
        key = "spirit",
        name = "Spirit"
    }
}

-- =========================================================
-- HTML UTILITIES
-- =========================================================

function UI.escapeVitalsText(value)

    local text = tostring(value or "")

    text = text:gsub("&", "&amp;")
    text = text:gsub("<", "&lt;")
    text = text:gsub(">", "&gt;")

    return text
end

-- =========================================================
-- THEME SELECTOR BUTTON
-- =========================================================

function UI.toggleThemes()

    if DRThemeSelector and DRThemeSelector.toggle then

        DRThemeSelector.toggle()

    else

        cecho(
            "\n<yellow>[DuskdreamGUI] " ..
            "<white>Theme selector is not installed yet.\n"
        )

    end
end

-- =========================================================
-- GAUGE TEXT CONTRAST
-- =========================================================

function UI.gaugeTextColor(hex)

    local r, g, b = TM.rgb(hex)

    local luminance =
        (r * 0.299) +
        (g * 0.587) +
        (b * 0.114)

    if luminance > 145 then
        return "#171717"
    end

    return "#FFFFFF"
end

-- =========================================================
-- APPLY SIDEBAR THEME
-- =========================================================

function UI.applyVitalsTheme()

    if not UI.panel then
        return
    end

    local t = TM.get()
    local f = TM.getFonts()

    -- Sidebar background

    UI.background:setStyleSheet(
        string.format([[
            background-color: %s;
            border-right: 1px solid %s;
        ]],
            t.panel,
            t.border
        )
    )

    -- Character name

    UI.header:setStyleSheet(
        string.format([[
            background-color: transparent;
            color: %s;
            font-family: "%s";
            font-size: %dpt;
            font-weight: bold;
        ]],
            t.accent,
            f.interface,
            f.interfaceSize + 5
        )
    )

    -- Location information

    UI.location:setStyleSheet(
        string.format([[
            background-color: transparent;
            color: %s;
            font-family: "%s";
            font-size: %dpt;
        ]],
            t.foreground,
            f.interface,
            f.interfaceSize
        )
    )

    -- Vital gauges

    for key, item in pairs(UI.gauges or {}) do

        local fill =
            TM.semantic[key] or t.accent

        local textColor =
            UI.gaugeTextColor(fill)

        item.gauge:setStyleSheet(

            string.format([[
                background-color: %s;
                border-radius: 4px;
            ]],
                fill
            ),

            string.format([[
                background-color: %s;
                border: 1px solid %s;
                border-radius: 4px;
            ]],
                t.background,
                t.border
            ),

            string.format([[
                background-color: transparent;
                color: %s;
                font-family: "%s";
                font-size: %dpt;
                font-weight: bold;
            ]],
                textColor,
                f.interface,
                math.max(9, f.interfaceSize - 2)
            )
        )
    end

    -- Compact Themes button

    if UI.themesButton then

        UI.themesButton:setStyleSheet(
            string.format([[
                background-color: %s;
                color: %s;
                border: 1px solid %s;
                border-radius: 3px;
                font-family: "%s";
                font-size: 9pt;
            ]],
                t.button,
                t.foreground,
                t.border,
                f.interface
            )
        )

        UI.themesButton:raise()
    end

    -- Temporary compatibility with the existing
    -- Skills Window v0.3.0.

    if UI.skillsStyles then

        UI.skillsStyles.buttonNormal =
            TM.buttonStyle(false)

        UI.skillsStyles.buttonActive =
            TM.buttonStyle(true)

    end

    if UI.skillsButton then

        UI.skillsButton:setStyleSheet(
            TM.buttonStyle(
                UI.skillsVisible == true
            )
        )

        UI.skillsButton:show()
        UI.skillsButton:raise()

    end

    -- Portrait ring, Inventory / Windows buttons, people list

    if UI.portraitRing then
        UI.portraitRing:setStyleSheet(string.format(
            "background-color: transparent; border: 2px solid %s; border-radius: 6px;",
            t.accent
        ))
    end

    if UI.charInfo then
        UI.charInfo:setStyleSheet(string.format(
            "background-color: transparent; color: %s; font-family: \"%s\"; " ..
            "font-size: %dpt; qproperty-alignment: 'AlignLeft | AlignTop';",
            t.foreground, f.interface, math.max(8, f.interfaceSize - 2)
        ))
        UI.charInfoSig = nil
    end

    for _, button in ipairs({UI.inventoryButton, UI.windowsButton}) do
        if button then button:setStyleSheet(TM.buttonStyle(false)) end
    end

    UI.peopleSig = nil
    UI.updateVitals()
    if UI.updatePeople then UI.updatePeople(true) end
end

-- =========================================================
-- UPDATE VITALS
-- =========================================================

function UI.updateVitals()

    if not DRBridge or not UI.gauges then
        return
    end

    local t = TM.get()

    -- Update gauge values

    for key, item in pairs(UI.gauges) do

        local value = tonumber(DRBridge[key])

        if value then

            value = math.max(
                0,
                math.min(100, value)
            )

            item.gauge:setValue(
                value,
                100,
                item.name .. ": " .. value .. "%"
            )
        end
    end

    -- Character name

    if DRBridge.name and UI.header then

        UI.header:echo(
            UI.escapeVitalsText(
                string.upper(DRBridge.name)
            )
        )

    end

    -- Current room

    local room = tostring(
        DRBridge.room_title or "Unknown"
    )

    room = room:gsub("^%[+", "")
    room = room:gsub("%]+$", "")

    local roomId = tostring(
        DRBridge.room_id or "--"
    )

    if UI.location then

        UI.location:echo(
            string.format(
                '<span style="color:%s;">' ..
                '<b>CURRENT LOCATION</b></span>' ..
                '<br><br>%s<br><br>' ..
                '<span style="color:%s;">' ..
                'Room ID: %s</span>',

                t.accent,

                UI.escapeVitalsText(room),

                t.muted,

                UI.escapeVitalsText(roomId)
            )
        )

    end
end

function UI.updateExtras()
    if DRBridge and DRBridge.name ~= UI.portraitName then
        UI.updatePortrait()
    end
    UI.updateCharInfo()
    UI.updatePeople()
end

-- =========================================================
-- SIDEBAR LAYOUT
-- Stacks the status panel, location and Skills button below
-- the gauges. DRStatus calls this whenever its height changes.
-- =========================================================

function UI.layoutSidebar()

    if not UI.panel then
        return
    end

    local y = UI.statusTop

    if DRStatus and DRStatus.container and DRStatus.getHeight then
        DRStatus.container:move(12, y)
        y = y + DRStatus.getHeight() + 14
    end

    if UI.location then
        UI.location:move(12, y)
    end

    y = y + UI.locationHeight

    if UI.people then
        local h = UI.peopleHeight or 0
        if h > 0 then
            UI.people:move(12, y)
            UI.people:resize(UI.sidebarInner, h)
            UI.people:show()
            y = y + h + 10
        else
            UI.people:hide()
        end
    end

    local half = math.floor((UI.sidebarInner - 8) / 2)

    if UI.inventoryButton then
        UI.inventoryButton:move(12, y)
        UI.inventoryButton:resize(half, 32)
    end

    if UI.windowsButton then
        UI.windowsButton:move(12 + half + 8, y)
        UI.windowsButton:resize(half, 32)
    end

    -- The Skills window now opens from the Windows menu.
    if UI.skillsButton then
        UI.skillsButton:hide()
    end
end

-- =========================================================
-- PORTRAIT
-- =========================================================

function UI.characterName()
    return (DRBridge and DRBridge.name) or getProfileName() or ""
end

function UI.loadCharacters()
    UI.character = {}
    if io.exists(UI.charFile) then
        pcall(table.load, UI.charFile, UI.character)
    end
end

function UI.saveCharacters()
    local dir = UI.charFile:match("^(.*)/[^/]+$")
    if dir then lfs.mkdir(dir) end
    pcall(table.save, UI.charFile, UI.character)
end

-- Positions the gauges and records where the status panel
-- starts, below either the portrait block or the name line.

function UI.layoutHeader(hasPortrait)

    local top
    if hasPortrait then
        top = 12 + UI.portraitHeight + 14
    else
        top = 65
    end

    UI.gaugesTop = top

    for i, vital in ipairs(UI.vitalDefinitions) do
        local item = UI.gauges and UI.gauges[vital.key]
        if item then
            item.gauge:move(12, top + (i - 1) * UI.gaugeSpacing)
        end
    end

    UI.statusTop = top + #UI.vitalDefinitions * UI.gaugeSpacing + 6

    if UI.layoutSidebar then UI.layoutSidebar() end
end

function UI.updatePortrait()

    if not UI.portrait then return end

    local name = UI.characterName()
    local file = UI.portraitDir .. name .. ".png"
    local has = name ~= "" and io.exists(file)

    if has then
        UI.portrait:setStyleSheet(string.format(
            "background-color: transparent; border-image: url(%s); border-radius: 6px;", file
        ))
        UI.portrait:show()
        UI.portraitRing:show()
        UI.charInfo:show()
        UI.header:hide()
    else
        UI.portrait:hide()
        UI.portraitRing:hide()
        UI.charInfo:hide()
        UI.header:show()
    end

    UI.portraitName = name
    UI.hasPortrait = has
    UI.charInfoSig = nil
    UI.layoutHeader(has)
    UI.updateCharInfo()
end

-- Name, last name, race, guild, circle beside the portrait.

function UI.updateCharInfo()

    if not UI.charInfo or not UI.hasPortrait then return end

    local B = DRBridge or {}
    local name = UI.characterName()
    local saved = UI.character[name] or {}

    local first, last = name, nil
    if saved.fullName then
        first, last = saved.fullName:match("^(%S+)%s+(.+)$")
        first = first or saved.fullName
    end

    local race = (B.race ~= "" and B.race) or saved.race
    local guild = (B.guild ~= "" and B.guild) or saved.guild
    local circle = tonumber(B.circle) or saved.circle
    if circle == 0 then circle = saved.circle end

    -- Remember what INFO told us, for the next login.
    if race or guild or circle then
        local changed = saved.race ~= race or saved.guild ~= guild or saved.circle ~= circle
        if changed then
            saved.race, saved.guild, saved.circle = race, guild, circle
            UI.character[name] = saved
            UI.saveCharacters()
        end
    end

    local sig = table.concat({tostring(first), tostring(last), tostring(race),
        tostring(guild), tostring(circle)}, "|")
    if sig == UI.charInfoSig then return end
    UI.charInfoSig = sig

    local t = TM.get()
    local f = TM.getFonts()
    local esc = UI.escapeVitalsText

    local function row(label, value)
        if not value or value == "" then return "" end
        return string.format('<span style="color:%s;">%s</span><br>%s<br>',
            t.muted, label, esc(value))
    end

    UI.charInfo:echo(
        string.format('<span style="color:%s; font-size:%dpt;"><b>%s</b></span><br>',
            t.accent, f.interfaceSize + 3, esc(string.upper(first or ""))) ..
        (last and string.format('<span style="color:%s;">%s</span><br>', t.foreground, esc(last)) or "") ..
        '<span style="font-size:4pt;"><br></span>' ..
        row("Race", race) ..
        row("Guild", guild) ..
        row("Circle", circle and circle > 0 and tostring(circle) or nil)
    )
end

-- INFO's "Name:" line carries the full name.

if UI.nameTrigger then killTrigger(UI.nameTrigger) end

UI.nameTrigger = tempRegexTrigger([[^Name:\s+(.+?)\s+Race:]], function()
    local full = matches[2]
    local name = UI.characterName()
    -- The line may start with a title ("Phantom Firstname Lastname"):
    -- keep everything from the first name on.
    local at = full and full:lower():find(name:lower(), 1, true)
    if at then
        full = full:sub(at)
        UI.character[name] = UI.character[name] or {}
        if UI.character[name].fullName ~= full then
            UI.character[name].fullName = full
            UI.saveCharacters()
            UI.charInfoSig = nil
            UI.updateCharInfo()
        end
    end
end)

UI.loadCharacters()

-- =========================================================
-- PLAYERS AND NPCS
-- Only shown when someone is in the room. Each section wraps
-- to a few lines, then "+N more" (hover for the full list).
-- Clicking a name looks at them.
-- =========================================================

local function lastWord(text)
    return tostring(text):match("(%S+)%s*$") or tostring(text)
end

function UI.updatePeople(force)

    if not UI.people or not DRBridge then return end

    local B = DRBridge
    local pcs = B.room_pcs or {}
    local npcs = B.room_npcs or {}
    local dead = B.room_dead_npcs or {}

    local sig = table.concat(pcs, ",") .. "|" .. table.concat(npcs, ",") ..
        "|" .. table.concat(dead, ",") .. "|" .. table.concat(B.room_group or {}, ",") ..
        "|" .. table.concat(B.room_pcs_sitting or {}, ",") ..
        "|" .. table.concat(B.room_pcs_prone or {}, ",")

    if not force and sig == UI.peopleSig then return end
    UI.peopleSig = sig

    local t = TM.get()
    local f = TM.getFonts()
    local size = math.max(8, f.dataSize - 1)

    UI.people:setColor(TM.rgb(t.panel))
    if UI.people.setFont then UI.people:setFont(f.data) end
    UI.people:setFontSize(size)

    local cw, ch = 7, 15
    if type(calcFontSize) == "function" then
        local w, h = calcFontSize(size, f.data)
        if w and w > 0 then cw, ch = w, h end
    end
    local perLine = math.max(10, math.floor((UI.sidebarInner - 8) / cw))

    local function set(list)
        local result = {}
        for _, v in ipairs(list or {}) do result[tostring(v):lower()] = true end
        return result
    end

    local group = set(B.room_group)
    local sitting = set(B.room_pcs_sitting)
    local prone = set(B.room_pcs_prone)

    local console = UI.people
    console:clear()
    local lines = 0

    -- Fits names into peopleMaxLines lines of perLine characters.
    -- Returns the names that fit, how many were left out, and
    -- the number of lines used.
    local function fit(names)
        local shown, used, col = {}, 1, 0
        for i, item in ipairs(names) do
            local width = #item.label + (col > 0 and 3 or 0)
            if col > 0 and col + width > perLine then
                used = used + 1
                col = 0
                width = #item.label
            end
            local roomForMore = col + width + 10 <= perLine
            if used > UI.peopleMaxLines or
               (used == UI.peopleMaxLines and i < #names and not roomForMore) then
                return shown, #names - #shown, math.min(used, UI.peopleMaxLines)
            end
            shown[#shown + 1] = item
            col = col + width
        end
        return shown, 0, used
    end

    local function section(title, names)
        if #names == 0 then return end
        if lines > 0 then
            console:decho("\n")
            lines = lines + 1
        end
        console:decho(TM.dechoColor(t.accent) .. title .. " " ..
            TM.dechoColor(t.muted) .. #names .. "\n")
        lines = lines + 1

        local shown, more, used = fit(names)
        for i, item in ipairs(shown) do
            if i > 1 then console:decho(TM.dechoColor(t.muted) .. " · ") end
            console:dechoLink(TM.dechoColor(item.color) .. item.label,
                function() send("look " .. item.target, false) end,
                "look " .. item.target, true)
        end
        if more > 0 then
            local all = {}
            for _, item in ipairs(names) do all[#all + 1] = item.label end
            console:decho(" ")
            console:dechoLink(TM.dechoColor(t.muted) .. "+" .. more .. " more",
                function()
                    cecho("\n<white>" .. title .. ": " .. table.concat(all, ", ") .. "\n")
                end,
                table.concat(all, ", "), true)
        end
        console:decho("\n")
        lines = lines + used
    end

    local players = {}
    for _, name in ipairs(pcs) do
        local key = tostring(name):lower()
        local HL = DRHighlights
        local label = HL and HL.nameLabel and HL.nameLabel(tostring(name)) or tostring(name)
        if sitting[key] then label = label .. " (sitting)" end
        if prone[key] then label = label .. " (prone)" end
        players[#players + 1] = {
            label = label,
            target = lastWord(name),
            color = group[key] and t.accent
                or (HL and HL.nameColor and HL.nameColor(tostring(name)))
                or t.foreground
        }
    end

    local others = {}
    for _, name in ipairs(npcs) do
        others[#others + 1] = {label = tostring(name), target = lastWord(name), color = t.foreground}
    end
    for _, name in ipairs(dead) do
        others[#others + 1] = {label = tostring(name) .. " (dead)", target = lastWord(name), color = t.muted}
    end

    section("PLAYERS", players)
    section("NPCS", others)

    local height = lines > 0 and (lines * ch + 8) or 0
    if height ~= UI.peopleHeight then
        UI.peopleHeight = height
        UI.layoutSidebar()
    end
end

-- =========================================================
-- BUILD SIDEBAR
-- =========================================================

function UI.buildVitals()

    -- Remove previous sidebar.

    if UI.panel then
        UI.panel:hide()
        UI.panel:delete()
        UI.panel = nil
    end

    setBorderLeft(UI.sidebarWidth)

    -- Main sidebar container

    UI.panel = Geyser.Container:new({
        name = "DRVitalsPanel",
        x = 0,
        y = 0,
        width = UI.sidebarWidth,
        height = "100%"
    })

    -- Background

    UI.background = Geyser.Label:new({
        name = "DRVitalsBackground",
        x = 0,
        y = 0,
        width = "100%",
        height = "100%"
    }, UI.panel)

    -- Character name

    UI.header = Geyser.Label:new({
        name = "DRVitalsHeader",
        x = 12,
        y = 12,
        width = UI.sidebarInner,
        height = 40
    }, UI.panel)

    UI.header:echo(
        UI.escapeVitalsText(
            DRBridge and DRBridge.name
            and string.upper(DRBridge.name)
            or "DRAGONREALMS"
        )
    )

    -- Portrait (shown only when a picture exists)

    UI.portrait = Geyser.Label:new({
        name = "DRVitalsPortrait",
        x = 12, y = 12,
        width = UI.portraitWidth, height = UI.portraitHeight
    }, UI.panel)

    UI.portraitRing = Geyser.Label:new({
        name = "DRVitalsPortraitRing",
        x = 12, y = 12,
        width = UI.portraitWidth, height = UI.portraitHeight
    }, UI.panel)

    -- Name, race, guild and circle beside the portrait

    UI.charInfo = Geyser.Label:new({
        name = "DRVitalsCharInfo",
        x = 12 + UI.portraitWidth + 10, y = 12,
        width = UI.sidebarInner - UI.portraitWidth - 10,
        height = UI.portraitHeight
    }, UI.panel)
    UI.charInfo:hide()

    -- Vital gauges

    UI.gauges = {}

    for i, vital in ipairs(UI.vitalDefinitions) do

        local gauge = Geyser.Gauge:new({
            name = "DRGauge_" .. vital.key,
            x = 12,
            y = UI.gaugesTop + ((i - 1) * UI.gaugeSpacing),
            width = UI.sidebarInner,
            height = 30
        }, UI.panel)

        gauge:setValue(
            0,
            100,
            vital.name .. ": --"
        )

        UI.gauges[vital.key] = {
            gauge = gauge,
            name = vital.name
        }
    end

    -- Current location

    UI.location = Geyser.Label:new({
        name = "DRVitalsLocation",
        x = 12,
        y = 235,
        width = UI.sidebarInner,
        height = UI.locationHeight
    }, UI.panel)

    -- Players and NPCs in the room

    UI.people = Geyser.MiniConsole:new({
        name = "DRVitalsPeople",
        x = 12, y = 335,
        width = UI.sidebarInner, height = 10,
        autoWrap = true
    }, UI.panel)
    UI.people:hide()
    UI.peopleHeight = 0
    UI.peopleSig = nil

    -- Inventory and Windows buttons

    UI.inventoryButton = Geyser.Label:new({
        name = "DRInventoryButton",
        x = 12, y = 400, width = 120, height = 32
    }, UI.panel)
    UI.inventoryButton:echo("<center><b>Inventory</b></center>")
    UI.inventoryButton:setClickCallback(function()
        if DRInventory and DRInventory.toggle then DRInventory.toggle() end
    end)

    UI.windowsButton = Geyser.Label:new({
        name = "DRWindowsButton",
        x = 140, y = 400, width = 120, height = 32
    }, UI.panel)
    UI.windowsButton:echo("<center><b>Windows</b></center>")
    UI.windowsButton:setClickCallback(function()
        if DRWindows and DRWindows.toggleMenu then DRWindows.toggleMenu() end
    end)

    -- Small Themes button, anchored to the bottom.

    UI.themesButton = Geyser.Label:new({
        name = "DRThemesButton",
        x = 12,
        y = "-37px",
        width = 84,
        height = 25
    }, UI.panel)

    UI.themesButton:echo(
        "<center>Themes</center>"
    )

    UI.themesButton:setClickCallback(
        "DRUI.toggleThemes"
    )

    -- Apply current theme and character data.

    UI.applyVitalsTheme()

    UI.panel:show()

    UI.themesButton:show()
    UI.themesButton:raise()

    UI.updatePortrait()
    UI.updatePeople(true)
    UI.layoutSidebar()
end

-- =========================================================
-- EVENT HANDLERS
-- =========================================================

UI.vitalsHandler = registerAnonymousEventHandler(
    "DRBridgeUpdated",
    "DRUI.updateVitals"
)

UI.extrasHandler = registerAnonymousEventHandler(
    "DRBridgeUpdated",
    "DRUI.updateExtras"
)

UI.vitalsThemeHandler = registerAnonymousEventHandler(
    "DRThemeChanged",
    "DRUI.applyVitalsTheme"
)

-- =========================================================
-- INITIALIZATION
-- =========================================================

UI.buildVitals()

cecho(
    "\n<green>[DuskdreamGUI] " ..
    "<white>Vitals Panel v0.4.0 loaded.\n"
)

