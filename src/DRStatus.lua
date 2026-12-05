-- =========================================================
-- DragonRealms Frontend
-- DRStatus v0.2.0
-- Docked status panel (left sidebar)
--
--   Hands      right / left always; spell row only while prepared
--   Compass    lit exits are clickable; up / down / out beside it
--   Posture    stick figure; condition icons only while active
--   Injuries   header + count + mode chips; doll only when injured
--
-- Replaces the floating DRStatus v0.1.1 window.
-- Load order: DragonRealms UI group, after Vitals Panel and
-- Skills Window. Needs DRThemeManager, DRIcons, Vitals Panel.
-- =========================================================

DRStatus = DRStatus or {}

local ST = DRStatus

ST.version = "0.2.0"

-- =========================================================
-- DEPENDENCIES
-- =========================================================

do
    local missing = {}

    if not DRThemeManager then table.insert(missing, "DRThemeManager") end
    if not DRIcons then table.insert(missing, "DRIcons") end
    if not (DRUI and DRUI.panel) then table.insert(missing, "Vitals Panel") end

    if #missing > 0 then
        cecho(
            "\n<red>[DuskdreamGUI] Status panel skipped. <white>Load these first: " ..
            table.concat(missing, ", ") .. "\n"
        )
        return
    end
end

local TM = DRThemeManager
local IC = DRIcons
local UI = DRUI

-- =========================================================
-- CLEANUP
-- =========================================================

for _, key in ipairs({"bridgeHandler", "themeHandler"}) do
    if ST[key] then
        killAnonymousEventHandler(ST[key])
        ST[key] = nil
    end
end

-- Retire the v0.1.1 floating window if it is still open.

if ST.entry and ST.entry.container then
    ST.entry.container:hide()
end

ST.entry = nil
ST.console = nil

if ST.container then
    ST.container:hide()
end

-- =========================================================
-- CONFIGURATION
-- =========================================================

ST.startY = 235     -- directly below the four vital gauges
ST.gap = 10         -- space between sections
ST.handRow = 22     -- height of one hand row incl. spacing

ST.exitKeys = {
    north = "n", northeast = "ne", east = "e", southeast = "se",
    south = "s", southwest = "sw", west = "w", northwest = "nw",
    up = "up", down = "down", out = "out"
}

ST.exitCommands = {
    n = "north", ne = "northeast", e = "east", se = "southeast",
    s = "south", sw = "southwest", w = "west", nw = "northwest",
    up = "up", down = "down", out = "out"
}

ST.postures = {
    {"IconSTANDING", "standing", "Standing"},
    {"IconSITTING", "sitting", "Sitting"},
    {"IconKNEELING", "kneeling", "Kneeling"},
    {"IconPRONE", "prone", "Prone"}
}

-- Shown only while active, in this order.

ST.conditions = {
    {"IconDEAD", "dead", "Dead"},
    {"IconBLEEDING", "bleeding", "Bleeding"},
    {"IconSTUNNED", "stunned", "Stunned"},
    {"IconWEBBED", "webbed", "Webbed"},
    {"IconHIDDEN", "hidden", "Hidden"},
    {"IconINVISIBLE", "invisible", "Invisible"},
    {"IconJOINED", "joined", "Joined"}
}

-- Marker centers in doll coordinates (doll is 100 x 200).
-- The character's right side is on the viewer's left.

ST.bodyParts = {
    head      = {50, 15,  "Head"},
    rightEye  = {34, 8,   "Right eye"},
    leftEye   = {66, 8,   "Left eye"},
    neck      = {50, 31,  "Neck"},
    chest     = {50, 52,  "Chest"},
    abdomen   = {50, 82,  "Abdomen"},
    rightArm  = {22, 64,  "Right arm"},
    leftArm   = {78, 64,  "Left arm"},
    rightHand = {17, 103, "Right hand"},
    leftHand  = {83, 103, "Left hand"},
    rightLeg  = {40, 140, "Right leg"},
    leftLeg   = {60, 140, "Left leg"},
    rightFoot = {35, 190, "Right foot"},
    leftFoot  = {65, 190, "Left foot"},
    back      = {8, 128,  "Back"},
    nsys      = {92, 128, "Nerves"}
}

-- Injury view chips. "command" is what the chip sends to the
-- game to switch the injury view. These are left nil until we
-- confirm the real commands from an XML capture; until then a
-- chip only changes which colors the doll uses.

ST.injuryModes = {
    {key = "EW", tip = "External wounds", command = nil, internal = false},
    {key = "IW", tip = "Internal wounds", command = nil, internal = true},
    {key = "ES", tip = "External scars",  command = nil, internal = false},
    {key = "IS", tip = "Internal scars",  command = nil, internal = true}
}

ST.injuryMode = ST.injuryMode or "EW"

-- =========================================================
-- UTILITIES
-- =========================================================

local function escape(value)
    local s = tostring(value or "")
    s = s:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;")
    return s
end

-- Bridge sends "" for empty hands / no spell.
local function text(value)
    if type(value) == "string" and value ~= "" then return value end
    return nil
end

local function active(value)
    return value == true or tostring(value):lower() == "y"
end

local function shorten(text, limit)
    text = tostring(text or "")
    if #text > limit then
        return text:sub(1, limit - 1) .. "…"
    end
    return text
end

local function contrast(hex)
    local r, g, b = TM.rgb(hex)
    return (r * 0.299 + g * 0.587 + b * 0.114) > 145 and "#171717" or "#FFFFFF"
end

-- Only restyles a label when its image actually changes.

local function setImage(label, name)
    local path = IC.path(name)
    if label._img ~= path then
        label:setStyleSheet(string.format(
            "background-color: transparent; border: none; border-image: url(%s);",
            path
        ))
        label._img = path
    end
end

local function setShown(widget, shown)
    if widget._shown ~= shown then
        if shown then widget:show() else widget:hide() end
        widget._shown = shown
    end
end

-- =========================================================
-- BUILD
-- =========================================================

function ST.build()

    local W = UI.sidebarWidth - 24
    ST.width = W

    ST.container = Geyser.Container:new({
        name = "DRStatusPanel",
        x = 12, y = ST.startY,
        width = W, height = 400
    }, UI.panel)

    -- ---------- Hands ----------

    ST.hands = {}

    for _, key in ipairs({"right", "left", "spell"}) do
        ST.hands[key] = {
            icon = Geyser.Label:new({
                name = "DRStatusHandIcon_" .. key,
                x = 0, y = 0, width = 18, height = 18
            }, ST.container),
            text = Geyser.Label:new({
                name = "DRStatusHandText_" .. key,
                x = 24, y = 0, width = W - 24, height = 18
            }, ST.container)
        }
    end

    -- ---------- Navigation: compass, posture, conditions ----------

    ST.nav = Geyser.Container:new({
        name = "DRStatusNav",
        x = 0, y = 0, width = W, height = 110
    }, ST.container)

    ST.rose = Geyser.Label:new({
        name = "DRStatusRose",
        x = 38, y = 38, width = 34, height = 34
    }, ST.nav)

    ST.exits = {}

    for dir, deg in pairs(IC.compassAngles) do
        local rad = math.rad(deg)
        local label = Geyser.Label:new({
            name = "DRStatusExit_" .. dir,
            x = math.floor(55 + 40 * math.sin(rad) - 11 + 0.5),
            y = math.floor(55 - 40 * math.cos(rad) - 11 + 0.5),
            width = 22, height = 22
        }, ST.nav)
        ST.exits[dir] = label
    end

    for i, dir in ipairs({"up", "down", "out"}) do
        ST.exits[dir] = Geyser.Label:new({
            name = "DRStatusExit_" .. dir,
            x = 114, y = 10 + (i - 1) * 33,
            width = 22, height = 22
        }, ST.nav)
    end

    for dir, label in pairs(ST.exits) do
        local command = ST.exitCommands[dir]
        label:setClickCallback(function()
            if label._lit then send(command) end
        end)
        label:setToolTip(command)
    end

    ST.figure = Geyser.Label:new({
        name = "DRStatusFigure",
        x = W - 110, y = 6, width = 40, height = 60
    }, ST.nav)

    ST.postureText = Geyser.Label:new({
        name = "DRStatusPostureText",
        x = W - 122, y = 72, width = 64, height = 16
    }, ST.nav)

    -- Eight slots, two columns. Active conditions fill them in order.

    ST.condSlots = {}

    for i = 1, 8 do
        ST.condSlots[i] = Geyser.Label:new({
            name = "DRStatusCond_" .. i,
            x = W - 54 + ((i - 1) % 2) * 28,
            y = 2 + math.floor((i - 1) / 2) * 27,
            width = 24, height = 24
        }, ST.nav)
        ST.condSlots[i]:hide()
        ST.condSlots[i]._shown = false
    end

    -- ---------- Injuries ----------

    ST.inj = Geyser.Container:new({
        name = "DRStatusInjuries",
        x = 0, y = 0, width = W, height = 226
    }, ST.container)

    ST.injHeader = Geyser.Label:new({
        name = "DRStatusInjHeader",
        x = 0, y = 0, width = W - 116, height = 16
    }, ST.inj)

    ST.chips = {}

    for i, mode in ipairs(ST.injuryModes) do
        local chip = Geyser.Label:new({
            name = "DRStatusInjChip_" .. mode.key,
            x = W - 4 * 28 + (i - 1) * 28, y = 1,
            width = 26, height = 14
        }, ST.inj)
        chip:echo("<center>" .. mode.key .. "</center>")
        chip:setToolTip(mode.tip)
        chip:setClickCallback(function() ST.setInjuryMode(mode.key) end)
        ST.chips[mode.key] = chip
    end

    ST.dollX = math.floor((W - 100) / 2)
    ST.dollY = 22

    ST.doll = Geyser.Label:new({
        name = "DRStatusDoll",
        x = ST.dollX, y = ST.dollY, width = 100, height = 200
    }, ST.inj)

    ST.markers = {}

    for part, info in pairs(ST.bodyParts) do
        local marker = Geyser.Label:new({
            name = "DRStatusInj_" .. part,
            x = ST.dollX + info[1] - 7,
            y = ST.dollY + info[2] - 7,
            width = 14, height = 14
        }, ST.inj)
        marker:hide()
        marker._shown = false
        ST.markers[part] = marker
    end

    ST.state = {}
end

-- =========================================================
-- LAYOUT
-- Sections stack top to bottom; hidden rows take no space.
-- =========================================================

function ST.layout()

    local hasSpell = ST.state.spell ~= nil
    local injured = (ST.state.injuryCount or 0) > 0

    local y = 0

    ST.hands.right.icon:move(0, y); ST.hands.right.text:move(24, y)
    y = y + ST.handRow
    ST.hands.left.icon:move(0, y); ST.hands.left.text:move(24, y)
    y = y + ST.handRow

    setShown(ST.hands.spell.icon, hasSpell)
    setShown(ST.hands.spell.text, hasSpell)

    if hasSpell then
        ST.hands.spell.icon:move(0, y); ST.hands.spell.text:move(24, y)
        y = y + ST.handRow
    end

    y = y - 4 + ST.gap
    ST.nav:move(0, y)
    y = y + 110 + ST.gap

    ST.inj:move(0, y)
    setShown(ST.doll, injured)
    y = y + (injured and 226 or 18)

    ST.height = y
    ST.container:resize(ST.width, y)

    if UI.layoutSidebar then
        UI.layoutSidebar()
    end
end

function ST.getHeight()
    return ST.height or 0
end

-- =========================================================
-- THEME STYLING
-- =========================================================

function ST.style()

    if not ST.container then return end

    IC.ensure()

    local t = TM.get()
    local f = TM.getFonts()

    ST.textStyle = string.format(
        "background-color: transparent; color: %s; font-family: \"%s\"; font-size: %dpt;",
        t.foreground, f.data, math.max(8, f.dataSize - 1)
    )

    for _, row in pairs(ST.hands) do
        row.text:setStyleSheet(ST.textStyle)
    end

    ST.postureText:setStyleSheet(string.format(
        "background-color: transparent; color: %s; font-family: \"%s\"; " ..
        "font-size: 8pt; qproperty-alignment: AlignCenter;",
        t.muted, f.interface
    ))

    ST.injHeader:setStyleSheet(string.format(
        "background-color: transparent; color: %s; font-family: \"%s\"; " ..
        "font-size: 8pt; font-weight: bold;",
        t.accent, f.interface
    ))

    -- Theme paths changed, so force every image and marker to redraw.

    for _, label in pairs(ST.exits) do label._img = nil end
    for _, row in pairs(ST.hands) do row.icon._img = nil end
    for _, slot in ipairs(ST.condSlots) do slot._img = nil end
    for _, marker in pairs(ST.markers) do marker._sig = nil end
    for _, row in pairs(ST.hands) do row.text._value = nil end
    ST.rose._img, ST.figure._img, ST.doll._img = nil, nil, nil
    ST.injHeader._count = nil

    setImage(ST.rose, "rose")
    setImage(ST.doll, "doll")
    setImage(ST.hands.right.icon, "hand_right")
    setImage(ST.hands.left.icon, "hand_left")
    setImage(ST.hands.spell.icon, "hand_spell")

    ST.state = {}
    ST.styleChips()
    ST.update()
end

function ST.styleChips()

    local t = TM.get()
    local f = TM.getFonts()

    for key, chip in pairs(ST.chips) do
        local on = key == ST.injuryMode
        chip:setStyleSheet(string.format(
            "background-color: %s; color: %s; border: 1px solid %s; " ..
            "border-radius: 3px; font-family: \"%s\"; font-size: 7pt;",
            on and t.buttonActive or t.button,
            on and t.foreground or t.muted,
            on and t.accent or t.border,
            f.interface
        ))
    end
end

-- =========================================================
-- INJURY VIEW
-- =========================================================

function ST.currentMode()
    for _, mode in ipairs(ST.injuryModes) do
        if mode.key == ST.injuryMode then return mode end
    end
    return ST.injuryModes[1]
end

function ST.setInjuryMode(key)

    ST.injuryMode = key

    local mode = ST.currentMode()

    if mode.command then
        send(mode.command, false)
    end

    for _, marker in pairs(ST.markers) do marker._sig = nil end

    ST.styleChips()
    ST.updateInjuries(true)
end

-- =========================================================
-- UPDATE SECTIONS
-- =========================================================

function ST.updateHands()

    local t = TM.get()
    local B = DRBridge

    local function row(key, value, emptyText)
        local text = ST.hands[key].text
        local shown = value or emptyText
        if text._value ~= shown then
            text._value = shown
            local color = value and t.foreground or t.muted
            text:echo(string.format(
                '<span style="color:%s;">%s</span>',
                color, escape(shorten(shown, 34))
            ))
        end
    end

    local right, left, spell =
        text(B.right_hand), text(B.left_hand), text(B.prepared_spell)

    row("right", right, "Empty")
    row("left", left, "Empty")
    row("spell", spell, "")

    ST.hands.spell.text:setToolTip(spell or "")
    ST.hands.right.text:setToolTip(right or "Empty")
    ST.hands.left.text:setToolTip(left or "Empty")
end

function ST.updateCompass()

    local available = {}

    for _, name in ipairs(DRBridge.room_exits or {}) do
        local key = ST.exitKeys[tostring(name):lower()]
        if key then available[key] = true end
    end

    for dir, label in pairs(ST.exits) do
        local lit = available[dir] == true
        label._lit = lit
        setImage(label, (IC.compassAngles[dir] and ("arrow_" .. dir) or dir) ..
            (lit and "_on" or "_off"))
    end
end

function ST.updatePosture()

    local indicators = DRBridge.indicators or {}

    local posture, label = "unknown", ""

    for _, item in ipairs(ST.postures) do
        if active(indicators[item[1]]) then
            posture, label = item[2], item[3]
            break
        end
    end

    setImage(ST.figure, "posture_" .. posture)

    if ST.postureText._value ~= label then
        ST.postureText._value = label
        ST.postureText:echo(label)
    end

    local slot = 1

    for _, item in ipairs(ST.conditions) do
        if active(indicators[item[1]]) and ST.condSlots[slot] then
            local s = ST.condSlots[slot]
            setImage(s, "cond_" .. item[2])
            s:setToolTip(item[3])
            setShown(s, true)
            slot = slot + 1
        end
    end

    for i = slot, #ST.condSlots do
        setShown(ST.condSlots[i], false)
    end
end

function ST.updateInjuries(force)

    local injuries = DRBridge.injuries or {}
    local mode = ST.currentMode()
    local count = 0

    for part, marker in pairs(ST.markers) do

        local data = injuries[part] or {}
        local wound = tonumber(data.wound) or 0
        local scar = tonumber(data.scar) or 0
        local level = math.max(wound, scar)

        if level > 0 then
            count = count + 1

            local colorKey
            if part == "nsys" then
                colorKey = "twitching"
            elseif wound > 0 then
                colorKey = mode.internal and "internalWound" or "externalWound"
            else
                colorKey = mode.internal and "internalScar" or "externalScar"
            end

            local sig = colorKey .. level

            if force or marker._sig ~= sig then
                marker._sig = sig
                local color = TM.getColor(colorKey) or "#FF00FF"
                marker:setStyleSheet(string.format(
                    "background-color: %s; color: %s; border: 1px solid %s; " ..
                    "border-radius: 7px; font-size: 7pt; font-weight: bold;",
                    color, contrast(color), TM.get().panel
                ))
                marker:echo("<center>" .. level .. "</center>")
                marker:setToolTip(string.format("%s: %s %d",
                    ST.bodyParts[part][3], wound > 0 and "wound" or "scar", level))
            end

            setShown(marker, true)
        else
            marker._sig = nil
            setShown(marker, false)
        end
    end

    local t = TM.get()

    if force or ST.injHeader._count ~= count then
        ST.injHeader._count = count
        if count > 0 then
            ST.injHeader:echo(string.format(
                'INJURIES <span style="color:%s;">%d</span>',
                t.foreground, count
            ))
        else
            ST.injHeader:echo(string.format(
                'INJURIES <span style="color:%s; font-weight:normal;">none</span>',
                t.muted
            ))
        end
    end

    return count
end

-- =========================================================
-- MAIN UPDATE
-- =========================================================

function ST.update()

    if not ST.container or type(DRBridge) ~= "table" then return end

    ST.updateHands()
    ST.updateCompass()
    ST.updatePosture()

    local count = ST.updateInjuries()
    local spell = text(DRBridge.prepared_spell)

    -- Re-run layout only when a row appears or disappears.

    local hasSpell = spell ~= nil
    local injured = count > 0

    if ST.state.hasSpell ~= hasSpell or ST.state.injured ~= injured then
        ST.state.hasSpell = hasSpell
        ST.state.injured = injured
        ST.state.spell = spell
        ST.state.injuryCount = count
        ST.layout()
    end
end

-- =========================================================
-- EVENT HANDLERS
-- =========================================================

ST.bridgeHandler = registerAnonymousEventHandler(
    "DRBridgeUpdated", "DRStatus.update"
)

ST.themeHandler = registerAnonymousEventHandler(
    "DRThemeChanged", "DRStatus.style"
)

-- =========================================================
-- INITIALIZE
-- =========================================================

ST.build()
ST.style()
ST.layout()

cecho(
    "\n<green>[DuskdreamGUI] <white>Status v" ..
    ST.version .. " loaded.\n"
)
