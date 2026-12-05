-- =========================================================
-- DragonRealms Frontend
-- DRStreams v0.3.0
-- Stream router and alerts
--
-- The game and Lich wrap text that does not belong in the
-- main window:
--     <pushStream id="X"/> ... <popStream/>
--     <component id='exp Arcana'> ... </component>
-- Wrayth reads those ids and routes the text. This does the
-- same for Mudlet. It runs from the "DR Stream Router"
-- trigger, which sits above LichConnect so it sees each line
-- with its tags intact.
--
-- Route modes
--   window    always the window (history kept while closed)
--   fallback  the window while it is open, otherwise main
--   main      always main, also copied to the window history
--   (a copy feed like talk uses "window": main has the original)
--   discard   dropped (data Lich already reads, e.g. inv)
--
-- Unknown stream ids stay in main and are listed in
-- DRStreams.unknown so they can be given a route.
--
-- Load order: DuskdreamGUI group, after DRWindowManager.
-- =========================================================

DRStreams = DRStreams or {}

local DS = DRStreams

DS.version = "0.3.3"
DS.current = DS.current or nil
DS.unknown = DS.unknown or {}

-- =========================================================
-- ROUTES
-- =========================================================

DS.routes = {
    thoughts     = {window = "esp", mode = "window", alert = "esp", autoOpen = true},
    -- The game copies speech and whispers onto these feeds; main
    -- already has the original line, so the copy only goes to the
    -- window's history. (Whisper alerts come from the main line.)
    whispers     = {window = "whispers", mode = "window"},
    talk         = {window = "talk", mode = "window"},
    conversation = {window = "conversation", mode = "window"},
    familiar     = {window = "familiar", mode = "fallback"},
    assess       = {window = "assess", mode = "fallback"},
    logons       = {window = "arrivals", mode = "window"},
    death        = {window = "deaths", mode = "window"},
    atmospherics = {window = "atmospherics", mode = "window"},
    LichScripts  = {window = "scripts", mode = "window", replace = true},
    inv          = {mode = "discard"},
    bounty       = {mode = "fallback"},
    society      = {mode = "fallback"},
    loot         = {mode = "discard"},
    percWindow   = {mode = "discard"}   -- active spells; the status panel shows them
}

-- Main-window lines that should alert. Lua patterns, matched
-- against the line with tags removed. Adjust as needed.

DS.alertPatterns = {
    {kind = "whisper", pattern = "^%S+ whispers,"},
    {kind = "whisper", pattern = "^%S+ leans over and whispers"},
    {kind = "whisper", pattern = "whispers to you"},
    {kind = "sign",    pattern = "^%S+ signs,"},
    {kind = "sign",    pattern = "signs to you"}
}

-- =========================================================
-- TEXT HELPERS
-- =========================================================

function DS.plain(raw)
    local s = tostring(raw or "")
    s = s:gsub("<[^>]*>", "")
    s = s:gsub("&gt;", ">"):gsub("&lt;", "<"):gsub("&quot;", '"')
    s = s:gsub("&apos;", "'"):gsub("&amp;", "&")
    return s
end

local TOKENS = {
    {kind = "push",   pattern = "<pushStream id=[\"']([^\"']+)[\"'][^>]*/>"},
    {kind = "pop",    pattern = "<popStream[^>]*/>"},
    {kind = "clear",  pattern = "<clearStream id=[\"']([^\"']+)[\"'][^>]*/>"},
    {kind = "skip",   pattern = "<streamWindow[^>]*/>"},
    {kind = "skip",   pattern = "<exposeStream[^>]*/>"},
    {kind = "exp",    pattern = "<component id=[\"']exp [^\"']*[\"']>.-</component>"},
    {kind = "exp",    pattern = "<component id=[\"']exp [^\"']*[\"']/>"}
}

-- Splits one raw line into segments by stream.
-- Returns segments {stream = id or nil, raw = text}, the
-- stream that is open at the end of the line, the stream ids
-- that were cleared, and whether any token was found.

function DS.parse(raw, current)

    local segments, clears = {}, {}
    local pos, found = 1, false

    local function add(text)
        if text ~= "" then
            local last = segments[#segments]
            if last and not last.token and last.stream == current then
                last.raw = last.raw .. text
            else
                segments[#segments + 1] = {stream = current, raw = text}
            end
        end
    end

    while true do
        local best, bestS, bestE, bestCap

        for _, token in ipairs(TOKENS) do
            local s, e, cap = raw:find(token.pattern, pos)
            if s and (not bestS or s < bestS) then
                best, bestS, bestE, bestCap = token, s, e, cap
            end
        end

        if not best then
            add(raw:sub(pos))
            break
        end

        found = true
        add(raw:sub(pos, bestS - 1))

        if best.kind == "push" then
            current = bestCap
        elseif best.kind == "pop" then
            current = nil
        elseif best.kind == "clear" then
            clears[#clears + 1] = bestCap
        end

        segments[#segments + 1] = {token = true, raw = raw:sub(bestS, bestE)}
        pos = bestE + 1
    end

    return segments, current, clears, found
end

-- =========================================================
-- ALERTS
-- =========================================================

function DS.alert(kind, text)

    if type(alert) == "function" then
        alert(5)   -- flashes the taskbar icon when Mudlet is not focused
    end

    if DRWindows and DRWindows.flash then
        DRWindows.flash(kind)
    end

    raiseEvent("DRAlert", kind, text)
end

function DS.highlightLine()

    local t = DRThemeManager and DRThemeManager.get()
    if not t then return end

    local r, g, b = DRThemeManager.rgb(t.buttonActive or t.accent)

    selectCurrentLine()
    setBgColor(r, g, b)
    resetFormat()
    deselect()
end

function DS.checkAlerts(text)
    for _, item in ipairs(DS.alertPatterns) do
        if text:find(item.pattern) then
            DS.highlightLine()
            DS.alert(item.kind, text)
            return true
        end
    end
    return false
end

-- =========================================================
-- ROUTING
-- =========================================================

local function windowOpen(id)
    return DRWindows and DRWindows.isOpen and DRWindows.isOpen(id) or false
end

local function toWindow(route, id, raw)
    if DRWindows and DRWindows.append and route.window then
        DRWindows.append(route.window, raw, id)
    end
end

-- Decides for one stream segment: true keeps it in main.

function DS.routeSegment(id, raw)

    local route = DS.routes[id]

    if not route then
        if not DS.unknown[id] then
            DS.unknown[id] = DS.plain(raw):sub(1, 120)
            cecho(string.format(
                "\n<yellow>[DuskdreamGUI] <white>New stream '%s' has no route yet; " ..
                "showing it in main. (DRStreams.unknown)\n", id
            ))
        end
        return true
    end

    if route.mode == "discard" then
        return false
    end

    if route.mode == "main" then
        toWindow(route, id, raw)
        return true
    end

    if route.mode == "fallback" then
        if route.window and windowOpen(route.window) then
            toWindow(route, id, raw)
            return false
        end
        toWindow(route, id, raw)
        return true
    end

    -- window
    if route.autoOpen and route.window and DRWindows and DRWindows.open then
        DRWindows.open(route.window)
    end
    toWindow(route, id, raw)
    return false
end

-- Lines hidden outright: Lich's start/stop notices for the
-- helper scripts the windows run behind the scenes.
DS.quietPatterns = {
    "^%-%-%- Lich: [%w/]-mudlet%-titles active%.$",
    "^%-%-%- Lich: [%w/]-mudlet%-titles has exited%.$",
    "^%-%-%- Lich: [%w/]-mudlet%-inv active%.$",
    "^%-%-%- Lich: [%w/]-mudlet%-inv has exited%.$"
}

-- Called by the trigger for every incoming line.

function DS.onLine()

    local raw = line

    for _, pattern in ipairs(DS.quietPatterns) do
        if raw:find(pattern) then
            deleteLine()
            return
        end
    end

    -- Bridge data is never routed.
    if raw:find(": DRBRIDGE:", 1, true) then return end

    -- Hand and prepared-spell updates: the whole tag goes, item name
    -- included (the status panel gets hands from Lich).
    if raw:find("<left", 1, true) or raw:find("<right", 1, true) or raw:find("<spell", 1, true) then
        for _, tag in ipairs({"left", "right", "spell"}) do
            for piece in raw:gmatch("<" .. tag .. "[%s>/].-</" .. tag .. ">") do
                if selectString(piece, 1) > -1 then replace("") end
            end
            for piece in raw:gmatch("<" .. tag .. "[^>]*/>") do
                if selectString(piece, 1) > -1 then replace("") end
            end
            raw = raw:gsub("<" .. tag .. "[%s>/].-</" .. tag .. ">", ""):gsub("<" .. tag .. "[^>]*/>", "")
        end
        deselect()
        resetFormat()
        if not DS.plain(raw):find("%S") then
            deleteLine()
            return
        end
    end

    -- A prompt closes any open stream. The game often ends a stream
    -- (e.g. percWindow, the active spells) at the prompt without a
    -- popStream; left open, everything after it would be routed away.
    if raw:find("<prompt", 1, true) then
        DS.current = nil
        raiseEvent("DRPrompt")    -- the lag dot times replies to this
    end

    -- Prompts: never two in a row (hidden lines between them leave
    -- them stacked).
    local text = DS.plain(raw)
    if text:match("^%s*>%s*$") then
        if DS.lastPrompt then
            deleteLine()
        else
            DS.lastPrompt = true
        end
        return
    end

    -- Fast path: plain main-window text.
    if not DS.current and not raw:find("<", 1, true) then
        if text:find("%S") then DS.lastPrompt = false end
        DS.checkAlerts(text)
        return
    end

    local segments, newCurrent, clears, found = DS.parse(raw, DS.current)
    DS.current = newCurrent

    for _, id in ipairs(clears) do
        local route = DS.routes[id]
        if route and route.window and DRWindows and DRWindows.clear then
            DRWindows.clear(route.window)
        end
    end

    local remove, mainText = {}, {}
    local alerts = {}

    for _, seg in ipairs(segments) do
        if seg.token then
            -- exp components carry text: remove them from main
            if seg.raw:find("^<component") then
                remove[#remove + 1] = seg.raw
            end
        elseif seg.stream then
            local keep = DS.routeSegment(seg.stream, seg.raw)
            local route = DS.routes[seg.stream]
            if route and route.alert and DS.plain(seg.raw):find("%S") then
                alerts[#alerts + 1] = {route.alert, DS.plain(seg.raw), keep}
            end
            if keep then
                mainText[#mainText + 1] = seg.raw
            else
                remove[#remove + 1] = seg.raw
            end
        else
            mainText[#mainText + 1] = seg.raw
        end
    end

    local remaining = DS.plain(table.concat(mainText))

    if not remaining:find("%S") then
        deleteLine()
    else
        DS.lastPrompt = false
        for _, piece in ipairs(remove) do
            if selectString(piece, 1) > -1 then
                replace("")
            end
        end
        deselect()
        resetFormat()

        if not DS.checkAlerts(remaining) then
            for _, a in ipairs(alerts) do
                if a[3] then DS.highlightLine() break end
            end
        end
    end

    for _, a in ipairs(alerts) do
        DS.alert(a[1], a[2])
    end
end

-- =========================================================
-- BOLD TEXT
-- The game marks bold with <pushBold/> ... <popBold/>, and
-- the pair can span several lines. Bold text is drawn bold in
-- the theme's bold color. Runs from LichConnect's bold
-- trigger, after the link triggers have colored links, so the
-- bold color wins on bold creature names.
-- =========================================================

DS.bold = DS.bold or false

function DS.boldColor()
    local TM = DRThemeManager
    if not TM then return 255, 255, 255 end
    local t = TM.get()
    return TM.rgb(t.bold or t.accent)
end

function DS.applyBold()

    local raw = line
    if not DS.bold and not raw:find("<pushBold/>", 1, true) then
        return
    end

    local spans = {}
    local pos = 1
    local open = DS.bold and 1 or nil

    while true do
        local s, e, tag = raw:find("<(%a+)Bold/>", pos)
        if not s then break end
        if tag == "push" and not open then
            open = e + 1
        elseif tag == "pop" and open then
            spans[#spans + 1] = raw:sub(open, s - 1)
            open = nil
        end
        pos = e + 1
    end

    if open then
        spans[#spans + 1] = raw:sub(open)
    end

    DS.bold = open ~= nil

    local r, g, b = DS.boldColor()

    for _, span in ipairs(spans) do
        if span:find("%S") and selectString(span, 1) > -1 then
            setBold(true)
            setFgColor(r, g, b)
        end
    end

    deselect()
    resetFormat()
end

-- =========================================================
-- GAME LABEL COLORS
-- The game marks speech, whispers and thoughts with
-- <preset id='speech'> ... </preset>. Those spans get these
-- colors (fitted to the theme), so they win over the theme's
-- recoloring of plain text. Highlights still paint over them.
-- =========================================================

DS.presetColors = {
    speech = "#D1A643",
    whisper = "#B07AD9",
    thought = "#56A8D9",
    watching = "#8A9AB8"
}

function DS.applyPresets()

    local raw = line
    if not raw:find("<preset", 1, true) then return end

    local fit = DRHighlights and DRHighlights.fit or function(c) return c end
    local TM = DRThemeManager

    for id, body in raw:gmatch("<preset id=[\"']([^\"']+)[\"']>(.-)</preset>") do
        local color = DS.presetColors[id]
        if color and TM and body:find("%S") and selectString(body, 1) > -1 then
            setFgColor(TM.rgb(fit(color)))
        end
    end

    deselect()
    resetFormat()
end

cecho(
    "\n<green>[DuskdreamGUI] <white>Streams v" ..
    DS.version .. " loaded.\n"
)
