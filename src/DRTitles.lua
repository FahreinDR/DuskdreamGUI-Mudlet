-- =========================================================
-- DragonRealms Frontend
-- DRTitles v0.1.0
-- Titles window: every title category and the titles you
-- have earned, clickable.
--
--   click a title        TITLE PRE CHOOSE <category> <title>
--   "post" beside it     TITLE POST CHOOSE <category> <title>
--   "?" beside it        TITLE FIND <title> (requirements)
--   Pretend section      TITLE PRETEND CHOOSE <title>
--
-- The permanent pretend-GUILD command is deliberately not
-- offered anywhere in this window.
--
-- Data comes from ;mudlet-titles scan (Rescan button).
-- Load order: DragonRealms UI group, after DRInventory.
-- =========================================================

DRTitles = DRTitles or {}

local TT = DRTitles

TT.version = "0.3.0"
TT.expanded = TT.expanded or {}

if not (DRThemeManager and DRWindowManager) then
    cecho("\n<red>[DuskdreamGUI] Titles skipped: <white>theme and window managers must load first.\n")
    return
end

local TM = DRThemeManager
local WM = DRWindowManager

for _, key in ipairs({"bridgeHandler", "themeHandler"}) do
    if TT[key] then
        killAnonymousEventHandler(TT[key])
        TT[key] = nil
    end
end

local function c(hex) return TM.dechoColor(hex) end

-- Last finished scan, saved per character so the window opens
-- with your titles without rescanning.
local function cacheFile()
    local name = (DRBridge and DRBridge.name) or getProfileName() or "character"
    return getMudletHomeDir():gsub("\\", "/") .. "/DuskdreamGUI_data/titles-" .. name .. ".lua"
end

function TT.loadCache()
    local file = cacheFile()
    if io.exists(file) then
        local data = {}
        if pcall(table.load, file, data) and data.categories then
            TT.data = data
        end
    end
end

function TT.saveCache()
    if not TT.data or TT.data.error then return end
    lfs.mkdir(getMudletHomeDir():gsub("\\", "/") .. "/DuskdreamGUI_data")
    pcall(table.save, cacheFile(), TT.data)
end

-- =========================================================
-- BUILD
-- =========================================================

function TT.ensure()

    local entry = WM.get("titles")
    if entry and TT.console then return entry end

    local sw = getMainWindowSize()

    entry = WM.create("titles", {
        title = "Titles",
        x = math.max(300, sw - 900), y = 60,
        width = 400, height = 520,
        visible = false
    })

    local buttons = {
        {"Rescan", 6, 70, function() TT.scan() end},
        {"Clear pre", 82, 76, function() send("title pre off", false) end},
        {"Clear post", 164, 80, function() send("title post off", false) end}
    }

    TT.buttons = {}
    for _, b in ipairs(buttons) do
        local label = Geyser.Label:new({
            name = "DRTitles_" .. b[1]:gsub("%s", ""),
            x = b[2], y = 26, width = b[3], height = 20
        }, entry.content)
        label:echo("<center>" .. b[1] .. "</center>")
        label:setClickCallback(b[4])
        TT.buttons[#TT.buttons + 1] = label
    end

    TT.console = Geyser.MiniConsole:new({
        name = "DRTitlesConsole",
        x = 6, y = 52, width = "-6px", height = "-6px",
        autoWrap = true,
        scrollBar = true
    }, entry.content)

    TT.style()
    return entry
end

function TT.style()
    if not TT.console then return end
    local t = TM.get()
    local f = TM.getFonts()
    TT.console:setColor(TM.rgb(t.panel))
    if TT.console.setFont then TT.console:setFont(f.data) end
    TT.console:setFontSize(math.max(8, f.dataSize - 1))
    for _, b in ipairs(TT.buttons or {}) do
        b:setStyleSheet(TM.buttonStyle(false) .. " font-size: 8pt;")
    end
end

function TT.isOpen()
    local entry = WM.get("titles")
    return entry ~= nil and not entry.container.hidden
end

-- =========================================================
-- RENDER
-- =========================================================

local function link(console, text, color, fn, hint)
    console:dechoLink(c(color) .. text, fn, hint, true)
end

function TT.render()

    if not TT.console or not TT.isOpen() then return end

    local t = TM.get()
    local console = TT.console
    console:clear()

    local data = TT.data

    if TT.find then
        local f = TT.find
        if f.url then
            link(console, f.title, t.accent, function() openUrl(f.url) end,
                "Open on Elanthipedia")
        else
            console:decho(c(t.accent) .. f.title)
        end
        console:decho(c(t.muted) .. (f.source and ("  (" .. f.source .. ")") or "") .. "\n")
        for _, line in ipairs(TT.find.lines or {}) do
            console:decho(c(t.muted) .. "  " .. line .. "\n")
        end
        link(console, "  (close)", t.muted, function() TT.find = nil TT.render() end, "Hide")
        console:decho("\n\n")
    end

    if TT.scanning then
        local p = TT.progress
        if p and p.total and p.total > 0 then
            console:decho(c(t.accent) .. string.format("Scanning %d / %d ...\n\n", p.done or 0, p.total))
        else
            console:decho(c(t.muted) .. "Scanning titles...\n\n")
        end
    elseif data and data.saved then
        console:decho(c(t.muted) .. "From your last scan (" .. data.saved .. "). Rescan after earning new titles.\n\n")
    end

    if TT.stalled then
        console:decho(c(TM.getColor("warning") or t.accent) ..
            "No answer from the Lich title scanner after 20 seconds.\n" ..
            c(t.muted) .. "Look in the main window for a line starting with 'mudlet-titles' " ..
            "(or a Lich error) and send it to Claude. You can also type  ;mudlet-titles scan\n\n")
    end

    if data and data.error then
        console:decho(c(TM.getColor("danger") or t.accent) .. "Scan problem: " .. data.error .. "\n\n")
    end

    if not data then
        if TT.scanning then return end
        console:decho(c(t.muted) .. "No title data yet. Press Rescan.\n" ..
            "(Runs TITLE LIST for each category; the output is kept out of the main window.)\n")
        return
    end

    local cats = data.categories or {}

    if #cats == 0 then
        if TT.scanning then return end
        console:decho(c(t.muted) .. "Couldn't read the category list.\n")
        for _, line in ipairs(data.raw_categories or {}) do
            console:decho(c(t.muted) .. "  " .. line .. "\n")
        end
        return
    end

    for _, cat in ipairs(cats) do
        local titles = cat.titles or {}
        local open = TT.expanded[cat.name]
        local color = #titles > 0 and t.foreground or t.muted

        link(console, (open and "- " or "+ "), t.accent,
            function() TT.expanded[cat.name] = not open or nil TT.render() end,
            open and "Collapse" or "Expand")
        link(console, cat.name, color,
            function() TT.expanded[cat.name] = not open or nil TT.render() end,
            open and "Collapse" or "Expand")
        console:decho(c(t.muted) .. "  " .. #titles .. "\n")

        if open then
            if #titles == 0 then
                console:decho(c(t.muted) .. "     (none yet)\n")
            end
            for _, title in ipairs(titles) do
                console:decho("     ")
                link(console, title, t.foreground,
                    function() send("title pre choose " .. cat.name .. " " .. title, false) end,
                    "Set as pre-title")
                console:decho("  ")
                link(console, "post", t.muted,
                    function() send("title post choose " .. cat.name .. " " .. title, false) end,
                    "Set as post-title")
                console:decho("  ")
                link(console, "?", t.muted,
                    function() TT.lookup(title, cat.name) end,
                    "Show requirements (Elanthipedia)")
                console:decho("\n")
            end
        end
    end

    -- Pretend-guild titles
    local pretend = data.pretend or {}
    console:decho("\n")
    local open = TT.expanded["#pretend"]
    link(console, (open and "- " or "+ "), t.accent,
        function() TT.expanded["#pretend"] = not open or nil TT.render() end, "Expand")
    link(console, "Pretend guild", t.foreground,
        function() TT.expanded["#pretend"] = not open or nil TT.render() end, "Expand")
    console:decho(c(t.muted) .. "  " .. #pretend .. "\n")

    if open then
        if #pretend == 0 then
            console:decho(c(t.muted) .. "     (couldn't list them)\n")
            for _, line in ipairs(data.pretend_raw or {}) do
                console:decho(c(t.muted) .. "     " .. line .. "\n")
            end
        end
        for _, title in ipairs(pretend) do
            console:decho("     ")
            link(console, title, t.foreground,
                function() send("title pretend choose " .. title, false) end,
                "Use as your pretend-guild title")
            console:decho("  ")
            link(console, "?", t.muted,
                function() TT.lookup(title, data.pretend_name or "Ranger") end,
                "Show requirements (Elanthipedia)")
            console:decho("\n")
        end
    end
end

-- =========================================================
-- ACTIONS / EVENTS
-- =========================================================

-- Requirements: Elanthipedia first (no game command, no
-- roundtime); the in-game TITLE FIND only when the wiki has none.
function TT.lookup(title, category)
    TT.find = {title = title, lines = {"Looking it up on Elanthipedia..."}}
    TT.render()

    local function fallback()
        TT.find = {title = title, source = "game",
            lines = {"Not on Elanthipedia; asking the game (TITLE FIND, 5 s roundtime)..."}}
        TT.render()
        send(";mudlet-titles find " .. title, false)
    end

    if not (DRWiki and DRWiki.titleInfo) then return fallback() end

    DRWiki.titleInfo(title, category, function(info)
        if info and info.lines and #info.lines > 0 then
            TT.find = {title = title, lines = info.lines, url = info.url, source = "Elanthipedia"}
            TT.render()
        else
            fallback()
        end
    end)
end

function TT.scan()
    TT.scanning = true
    TT.progress = nil
    TT.stalled = false
    TT.render()
    send(";mudlet-titles scan", false)

    -- If the scanner never answers, say so instead of "Scanning..." forever.
    if TT.watchdog then killTimer(TT.watchdog) end
    TT.watchdog = tempTimer(20, function()
        TT.watchdog = nil
        if TT.scanning and not TT.progress then
            TT.scanning = false
            TT.stalled = true
            TT.render()
        end
    end)
end

function TT.toggle()
    TT.ensure()
    WM.toggle("titles")
    if TT.isOpen() then TT.render() end
    if DRWindows and DRWindows.refreshMenu then DRWindows.refreshMenu() end
end

function TT.onBridge()
    local B = DRBridge or {}
    local changed = false

    -- Progress: one category at a time while the scan runs.
    local p = B.titles_progress
    if type(p) == "table" and (p.run ~= TT.progressRun or p.done ~= (TT.progress or {}).done) then
        if p.run ~= TT.progressRun then
            TT.progressRun = p.run
            TT.data = {categories = {}, pretend = {}}
        end
        TT.scanning = true
        TT.progress = {done = p.done, total = p.total}
        if type(p.category) == "table" then
            table.insert(TT.data.categories, p.category)
        end
        changed = true
    end

    if type(B.titles) == "table" and B.titles.seq ~= TT.lastSeq then
        TT.lastSeq = B.titles.seq
        TT.data = B.titles
        TT.data.saved = os.date("%b %d %H:%M")
        TT.scanning = false
        TT.saveCache()
        changed = true
    end

    if type(B.title_find) == "table" and B.title_find.seq ~= TT.lastFind then
        TT.lastFind = B.title_find.seq
        TT.find = B.title_find
        TT.find.source = "game"
        changed = true
    end

    if changed then TT.render() end
end

function TT.onTheme()
    TT.style()
    TT.render()
end

TT.bridgeHandler = registerAnonymousEventHandler("DRBridgeUpdated", "DRTitles.onBridge")
TT.themeHandler = registerAnonymousEventHandler("DRThemeChanged", "DRTitles.onTheme")

TT.loadCache()

if WM.get("titles") then TT.ensure() TT.style() end

cecho("\n<green>[DuskdreamGUI] <white>Titles v" .. TT.version .. " loaded.\n")
