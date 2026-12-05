-- =========================================================
-- DragonRealms Frontend
-- DRWindows v0.1.0
-- Windows menu, stream windows, ESP tabs, alerts
--
-- Every window is a DRWindowManager window, so it moves,
-- resizes, remembers its place and follows the theme.
-- Stream windows keep their recent history while closed, so
-- opening one shows what you missed.
--
-- Load order: DuskdreamGUI group, after DRStreams.
-- =========================================================

DRWindows = DRWindows or {}

local DW = DRWindows

DW.version = "0.1.4"
DW.historyLimit = 300
DW.history = DW.history or {}
DW.consoles = DW.consoles or {}

-- =========================================================
-- DEPENDENCIES
-- =========================================================

if not (DRThemeManager and DRWindowManager) then
    cecho(
        "\n<red>[DuskdreamGUI] DRWindows skipped: " ..
        "<white>DRThemeManager and DRWindowManager must load first.\n"
    )
    return
end

local TM = DRThemeManager
local WM = DRWindowManager

-- =========================================================
-- CLEANUP
-- =========================================================

for _, key in ipairs({"themeHandler", "bridgeHandler"}) do
    if DW[key] then
        killAnonymousEventHandler(DW[key])
        DW[key] = nil
    end
end

if DW.menu then
    DW.menu:hide()
    DW.menu = nil
    DW.menuItems = nil
end

-- =========================================================
-- WINDOW LIST (order = Windows menu order)
--   kind "log"      stream text with timestamps
--   kind "esp"      ESP with channel tabs
--   kind "scripts"  Lich script list with pause/unpause links
--   kind "spells"   active spells from the bridge
--   kind "external" a window owned by another script
-- =========================================================

DW.defs = {
    {id = "esp", title = "ESP", kind = "esp", width = 440, height = 260},
    {id = "conversation", title = "Conversation", kind = "log"},
    {id = "talk", title = "Talk", kind = "log"},
    {id = "whispers", title = "Whispers", kind = "log"},
    {id = "arrivals", title = "Arrivals", kind = "log"},
    {id = "deaths", title = "Deaths", kind = "log"},
    {id = "atmospherics", title = "Atmospherics", kind = "log"},
    {id = "familiar", title = "Familiar", kind = "log"},
    {id = "assess", title = "Assess", kind = "log"},
    {id = "spells", title = "Active Spells", kind = "spells", width = 300, height = 260},
    {id = "scripts", title = "Lich Scripts", kind = "scripts", width = 320, height = 120},
    {id = "skills", title = "Skills", kind = "external",
        toggle = function() if DRUI and DRUI.toggleSkills then DRUI.toggleSkills() end end,
        wmId = "skills"},
    {id = "highlights", title = "Highlights", kind = "external",
        toggle = function() if DRHighlights and DRHighlights.toggle then DRHighlights.toggle() end end,
        wmId = "highlights"},
    {id = "titles", title = "Titles", kind = "external",
        toggle = function() if DRTitles and DRTitles.toggle then DRTitles.toggle() end end,
        wmId = "titles"},
    {id = "inventory", title = "Inventory", kind = "external",
        toggle = function() if DRInventory and DRInventory.toggle then DRInventory.toggle() end end,
        wmId = "inventory"}
}

DW.byId = {}
for i, def in ipairs(DW.defs) do
    def.order = i
    DW.byId[def.id] = def
end

-- =========================================================
-- ESP CHANNELS
-- Channel lines look like  [General][Name] "message"
-- (format quoted in Lich's drparser.rb). Your own direct
-- thinks ("You hear your mental voice echo to ...") go to
-- Personal. Anything unlabeled goes to General.
-- =========================================================

DW.espTabs = {"All", "General", "Trade", "Guild", "Race", "Local", "Private", "Personal"}

DW.esp = DW.esp or {messages = {}, unread = {}, active = "All"}

-- Each channel's color (fitted to the theme like highlights).
DW.espColors = {
    General = "#8A9AB8", Trade = "#D1A643", Guild = "#56BC97", Race = "#B07AD9",
    Local = "#4FB0B0", Private = "#E65151", Personal = "#E685DE"
}

function DW.espColor(name, background)
    local color = DW.espColors[name]
    if not color then return nil end
    if DRHighlights and DRHighlights.fit then return DRHighlights.fit(color, background) end
    return color
end

function DW.espChannel(plain)

    local label = plain:match("^%s*%[([%a ]+)%]")
    if label then
        for _, name in ipairs(DW.espTabs) do
            if name:lower() == label:lower() then
                return name
            end
        end
    end

    if plain:find("mental voice echo to")
        or plain:find("thoughts to you")
        or plain:find("^%s*%S+ thinks to you") then
        return "Personal"
    end

    return "General"
end

-- =========================================================
-- HELPERS
-- =========================================================

local function plain(raw)
    if DRStreams and DRStreams.plain then
        return DRStreams.plain(raw)
    end
    return (tostring(raw or ""):gsub("<[^>]*>", ""))
end

local function c(hex)
    return TM.dechoColor(hex)
end

local function wmId(id)
    local def = DW.byId[id]
    if def and def.wmId then return def.wmId end
    return "win_" .. id
end

function DW.isOpen(id)
    local entry = WM.get(wmId(id))
    return entry ~= nil and entry.container and not entry.container.hidden or false
end

local function stamp()
    if type(getTime) == "function" then
        return getTime(true, "hh:mm")
    end
    return os.date("%H:%M")
end

local function styleConsole(console)
    local t = TM.get()
    local f = TM.getFonts()
    console:setColor(TM.rgb(t.panel))
    if console.setFont then console:setFont(f.data) end
    console:setFontSize(math.max(8, f.dataSize - 1))
end

-- =========================================================
-- BUILD A WINDOW
-- =========================================================

function DW.ensure(id)

    local def = DW.byId[id]
    if not def or def.kind == "external" then return nil end

    local entry = WM.get(wmId(id))
    if entry and DW.consoles[id] then return entry end

    local sw = getMainWindowSize()
    local offset = (def.order - 1) * 22

    entry = WM.create(wmId(id), {
        title = def.title,
        x = math.max(300, sw - (def.width or 380) - 480) + offset,
        y = 40 + offset,
        width = def.width or 380,
        height = def.height or 220,
        visible = false
    })

    local top = 26

    if def.kind == "esp" then
        DW.esp.tabBox = Geyser.HBox:new({
            name = "DRWin_esp_tabs",
            x = 6, y = top, width = "-6px", height = 18
        }, entry.content)

        DW.esp.tabLabels = {}

        for _, name in ipairs(DW.espTabs) do
            local tab = Geyser.Label:new({name = "DRWin_esp_tab_" .. name}, DW.esp.tabBox)
            tab:setClickCallback(function() DW.selectEspTab(name) end)
            DW.esp.tabLabels[name] = tab
        end

        top = top + 22
    end

    DW.consoles[id] = Geyser.MiniConsole:new({
        name = "DRWin_console_" .. id,
        x = 6, y = top,
        width = "-6px", height = "-6px",
        autoWrap = true,
        scrollBar = true
    }, entry.content)

    styleConsole(DW.consoles[id])

    if def.kind == "esp" then DW.styleEspTabs() end

    return entry
end

-- =========================================================
-- RENDERING
-- =========================================================

local function renderLine(item)
    local t = TM.get()
    return c(t.muted) .. "[" .. item.time .. "] " .. c(t.foreground) .. item.text .. "\n"
end

function DW.renderScripts(console, raw)

    local t = TM.get()
    console:clear()

    if not raw or not raw:find("%S") then
        console:decho(c(t.muted) .. "No scripts running.\n")
        return
    end

    local pos = 1
    while true do
        local s, e, cmd, text = raw:find("<d cmd=['\"]([^'\"]*)['\"]>(.-)</d>", pos)
        local before = raw:sub(pos, (s or 0) - 1)
        if not s then before = raw:sub(pos) end
        if before ~= "" then
            console:decho(c(t.muted) .. plain(before))
        end
        if not s then break end
        local label = plain(text)
        console:dechoLink(c(t.accent) .. label, function() send(cmd, false) end,
            cmd, true)
        pos = e + 1
    end

    console:decho("\n")
end

function DW.renderSpells(console)

    local t = TM.get()
    console:clear()

    local spells = (DRBridge and DRBridge.active_spells) or {}
    local list = {}

    for name, minutes in pairs(spells) do
        list[#list + 1] = {name = name, minutes = tonumber(minutes) or 0}
    end

    if #list == 0 then
        console:decho(c(t.muted) .. "No active spells.\n")
        return
    end

    table.sort(list, function(a, b) return a.minutes > b.minutes end)

    for _, spell in ipairs(list) do
        local left
        if spell.minutes >= 1000 then
            left = "  --"
        else
            left = string.format("%3dm", spell.minutes)
        end
        local color = spell.minutes > 0 and spell.minutes <= 2 and
            (TM.getColor("warning") or t.accent) or t.foreground
        console:decho(c(t.muted) .. left .. "  " .. c(color) .. spell.name .. "\n")
    end
end

function DW.renderEsp()

    local console = DW.consoles.esp
    if not console then return end

    console:clear()

    local active = DW.esp.active
    local shown = 0

    for _, item in ipairs(DW.esp.messages) do
        if active == "All" or item.channel == active then
            -- [Channel - Name] "message"   (channel left out on its own tab)
            local t = TM.get()
            local chan = c(DW.espColor(item.channel) or t.secondary or t.muted)
            local label = chan .. "["
            if active == "All" then
                label = label .. item.channel .. (item.sender and (c(t.muted) .. " - ") or "")
            end
            if item.sender then
                local nameColor = DRHighlights and DRHighlights.nameColor(item.sender) or t.accent
                -- direct thinks say which way they went
                local dir = ""
                if item.outgoing then
                    dir = c(t.muted) .. "to "
                elseif item.channel == "Personal" then
                    dir = c(t.muted) .. "from "
                end
                label = label .. dir .. c(nameColor) .. item.sender
            end
            label = label .. chan .. "] "
            if label == chan .. "[" .. chan .. "] " then label = "" end
            -- what you sent is in your own "Me" color
            local textColor = t.foreground
            if item.outgoing and DRHighlights and DRHighlights.data then
                local me = DRHighlights.data.categories.Me
                if me then textColor = DRHighlights.fit(me.color) end
            end
            console:decho(c(t.muted) .. "[" .. item.time .. "] " .. label ..
                c(textColor) .. item.text .. "\n")
            shown = shown + 1
        end
    end

    if shown == 0 then
        console:decho(c(TM.get().muted) .. "Nothing on " .. active .. " yet.\n")
    end
end

function DW.render(id)

    local def = DW.byId[id]
    local console = DW.consoles[id]
    if not def or not console then return end

    if def.kind == "esp" then
        DW.renderEsp()
    elseif def.kind == "scripts" then
        DW.renderScripts(console, DW.history.scripts)
    elseif def.kind == "spells" then
        DW.renderSpells(console)
    else
        console:clear()
        for _, item in ipairs(DW.history[id] or {}) do
            console:decho(renderLine(item))
        end
    end
end

-- =========================================================
-- ESP TABS
-- =========================================================

function DW.styleEspTabs()

    if not DW.esp.tabLabels then return end

    local t = TM.get()
    local f = TM.getFonts()

    for name, tab in pairs(DW.esp.tabLabels) do
        local active = name == DW.esp.active
        local unread = DW.esp.unread[name] or 0
        local own = DW.espColor(name, active and t.buttonActive or t.button)
        local color = own or (active and t.foreground or (unread > 0 and t.accent or t.muted))

        tab:setStyleSheet(string.format(
            "background-color: %s; color: %s; border: 1px solid %s; " ..
            "border-radius: 3px; font-family: \"%s\"; font-size: 7pt;",
            active and t.buttonActive or t.button,
            color,
            (active or unread > 0) and (own or t.accent) or t.border,
            f.interface
        ))

        local text = name
        if unread > 0 and not active then
            text = name .. " " .. unread
        end
        tab:echo("<center>" .. text .. "</center>")
    end
end

function DW.selectEspTab(name)
    DW.esp.active = name
    DW.esp.unread[name] = 0
    if name == "All" then DW.esp.unread = {} end
    DW.styleEspTabs()
    DW.renderEsp()
end

function DW.addEsp(raw)

    local text = plain(raw):gsub("^%s+", "")
    if not text:find("%S") then return end

    local channel = DW.espChannel(text)

    -- Split "[General][Name] message" into sender and message.
    local body = text:gsub("^%[[%a ]+%]%s*", "", 1)
    local sender, rest = body:match("^%[([^%]]+)%]%s*(.*)$")
    local outgoing = false
    if not sender then
        -- "Your mind hears Roxxana thinking, "Good morning""
        sender, rest = body:match("^Your mind hears (%u%l+) thinking[^,]*,%s*(.*)$")
    end
    if not sender then
        sender, rest = body:match("^(%u%l+) thinks to you,%s*(.*)$")
    end
    if not sender then
        -- your own think: "You hear your mental voice echo to PLAYERNAME, "Hello""
        sender, rest = body:match("^You hear your mental voice echo to (%u%l+),%s*(.*)$")
        outgoing = sender ~= nil
    end

    local item = {time = stamp(), channel = channel, text = rest or body, sender = sender,
                  outgoing = outgoing}

    if sender and DRHighlights and DRHighlights.markSeen then
        DRHighlights.markSeen(sender)
    end
    table.insert(DW.esp.messages, item)

    while #DW.esp.messages > DW.historyLimit do
        table.remove(DW.esp.messages, 1)
    end

    if DW.esp.active ~= "All" and DW.esp.active ~= item.channel then
        DW.esp.unread[item.channel] = (DW.esp.unread[item.channel] or 0) + 1
    end

    if DW.consoles.esp and DW.isOpen("esp") then
        DW.styleEspTabs()
        if DW.esp.active == "All" or DW.esp.active == item.channel then
            DW.renderEsp()
        end
    end
end

-- =========================================================
-- API USED BY DRStreams
-- =========================================================

function DW.append(id, raw, streamId)

    local def = DW.byId[id]
    if not def then return end

    if def.kind == "esp" then
        DW.addEsp(raw)
        return
    end

    if def.kind == "scripts" then
        DW.history.scripts = raw
        if DW.consoles.scripts and DW.isOpen("scripts") then
            DW.renderScripts(DW.consoles.scripts, raw)
        end
        return
    end

    local text = plain(raw):gsub("^%s+", "")
    if not text:find("%S") then return end

    DW.history[id] = DW.history[id] or {}
    local item = {time = stamp(), text = text}
    table.insert(DW.history[id], item)

    while #DW.history[id] > DW.historyLimit do
        table.remove(DW.history[id], 1)
    end

    if DW.consoles[id] and DW.isOpen(id) then
        DW.consoles[id]:decho(renderLine(item))
    end
end

function DW.clear(id)
    local def = DW.byId[id]
    if not def then return end
    if def.kind == "scripts" then
        DW.history.scripts = ""
    elseif def.kind == "log" then
        DW.history[id] = {}
    end
    if DW.consoles[id] and DW.isOpen(id) then
        DW.consoles[id]:clear()
    end
end

function DW.open(id)

    local def = DW.byId[id]
    if not def then return end

    if def.kind == "external" then
        if not DW.isOpen(id) and def.toggle then def.toggle() end
        return
    end

    if DW.isOpen(id) then return end

    DW.ensure(id)
    WM.show(wmId(id))
    DW.render(id)
    DW.refreshMenu()
end

function DW.close(id)
    local def = DW.byId[id]
    if not def then return end
    if def.kind == "external" then
        if DW.isOpen(id) and def.toggle then def.toggle() end
    else
        WM.hide(wmId(id))
    end
    DW.refreshMenu()
end

function DW.toggle(id)
    if DW.isOpen(id) then DW.close(id) else DW.open(id) end
end

-- =========================================================
-- WINDOWS MENU
-- =========================================================

function DW.buildMenu()

    local UI = DRUI or {}
    local x = (UI.sidebarWidth or 280) + 4
    local y = 200

    if UI.windowsButton then
        y = UI.windowsButton:get_y() - (#DW.defs * 22 + 8) + 30
        y = math.max(10, y)
    end

    DW.menu = Geyser.Label:new({
        name = "DRWindowsMenu",
        x = x, y = y,
        width = 180, height = #DW.defs * 22 + 8
    })

    DW.menuItems = {}

    for i, def in ipairs(DW.defs) do
        local item = Geyser.Label:new({
            name = "DRWindowsMenu_" .. def.id,
            x = 4, y = 4 + (i - 1) * 22,
            width = 172, height = 20
        }, DW.menu)
        item:setClickCallback(function() DW.toggle(def.id) end)
        DW.menuItems[def.id] = item
    end
end

function DW.refreshMenu()

    if not DW.menu or DW.menu.hidden then return end

    local t = TM.get()
    local f = TM.getFonts()

    DW.menu:setStyleSheet(string.format(
        "background-color: %s; border: 1px solid %s; border-radius: 4px;",
        t.panel, t.accent
    ))

    for id, item in pairs(DW.menuItems or {}) do
        local open = DW.isOpen(id)
        item:setStyleSheet(string.format(
            "QLabel { background-color: transparent; color: %s; " ..
            "font-family: \"%s\"; font-size: %dpt; padding-left: 6px; } " ..
            "QLabel:hover { background-color: %s; }",
            open and t.foreground or t.muted, f.interface,
            math.max(8, f.interfaceSize - 2), t.button
        ))
        item:echo(string.format(
            '<span style="color:%s;">%s</span>&nbsp;&nbsp;%s',
            open and t.accent or t.border,
            open and "&#9679;" or "&#9675;",
            DW.byId[id].title
        ))
    end
end

function DW.toggleMenu()

    if not DW.menu then
        DW.buildMenu()
    elseif not DW.menu.hidden then
        DW.menu:hide()
        DW.styleButton(false)
        return
    end

    DW.menu:show()
    DW.menu:raise()
    -- The items sit on top of the menu background: raise them
    -- after it, or the background covers them.
    for _, item in pairs(DW.menuItems or {}) do
        item:show()
        item:raise()
    end
    DW.refreshMenu()
    DW.styleButton(true)
end

function DW.styleButton(active)
    if DRUI and DRUI.windowsButton then
        DRUI.windowsButton:setStyleSheet(TM.buttonStyle(active))
    end
end

-- =========================================================
-- ALERT FLASH
-- Flashes the Windows button. ESP also opens its window, so
-- the ESP tab that got the message lights up there.
-- =========================================================

function DW.flash(kind)

    if DW.flashTimer then return end

    local steps = 10
    local on = false

    local function step()
        on = not on
        DW.styleButton(on)
        steps = steps - 1
        if steps > 0 then
            DW.flashTimer = tempTimer(0.35, step)
        else
            DW.flashTimer = nil
            DW.styleButton(DW.menu ~= nil and not DW.menu.hidden)
        end
    end

    step()
end

-- =========================================================
-- THEME / BRIDGE EVENTS
-- =========================================================

function DW.applyTheme()
    for id, console in pairs(DW.consoles) do
        styleConsole(console)
        if DW.isOpen(id) then DW.render(id) end
    end
    DW.styleEspTabs()
    DW.refreshMenu()
end

function DW.onBridge()
    if DW.consoles.spells and DW.isOpen("spells") then
        DW.renderSpells(DW.consoles.spells)
    end
end

DW.themeHandler = registerAnonymousEventHandler("DRThemeChanged", "DRWindows.applyTheme")
DW.bridgeHandler = registerAnonymousEventHandler("DRBridgeUpdated", "DRWindows.onBridge")

-- Restyle windows that already exist (script reload).
DW.applyTheme()

cecho(
    "\n<green>[DuskdreamGUI] <white>Windows v" ..
    DW.version .. " loaded.\n"
)
