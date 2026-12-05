-- =========================================================
-- DragonRealms Frontend
-- DRWiki v0.1.0
-- Elanthipedia lookups
--
--  1. Highlight text in the main window, right-click, and
--     pick "Look up on Elanthipedia" to search for it.
--  2. When you LOOK at a player in the room, their main
--     Elanthipedia picture (if their page has one) appears
--     in a small portrait card. Pictures are cached in
--     <profile>/DuskdreamGUI_data/wiki/.
--
-- Load order: DuskdreamGUI group, after DRWindowManager.
-- =========================================================

DRWiki = DRWiki or {}

local WK = DRWiki

WK.version = "0.2.0"
WK.site = "https://elanthipedia.play.net"
WK.api = WK.site .. "/api.php"
WK.thumbWidth = 160
WK.foundDays = 30     -- re-check pages with a picture after this
WK.noneDays = 7       -- re-check pages without one after this
WK.requests = WK.requests or {}

-- Categories that confirm a player page (this is DR Prime).
-- A page with none of these is still accepted unless one of
-- the words below marks it as something else.
WK.playerCategories = {Player_Prime = true, Player_Characters = true}

-- Category words that mean a page is not a player's.
WK.notPlayer = {"npc", "creature", "item", "spell", "room", "area", "shop",
                "weapon", "armor", "quest", "guild", "race"}
WK.downloads = WK.downloads or {}

if not (DRThemeManager and DRWindowManager) then
    cecho("\n<red>[DuskdreamGUI] DRWiki skipped: <white>theme and window managers must load first.\n")
    return
end

local TM = DRThemeManager
local WM = DRWindowManager

for _, key in ipairs({"httpDone", "httpError", "dlDone", "dlError", "sendHandler",
                      "menuHandler", "themeHandler"}) do
    if WK[key] then
        killAnonymousEventHandler(WK[key])
        WK[key] = nil
    end
end

-- =========================================================
-- HELPERS
-- =========================================================

WK.dir = getMudletHomeDir():gsub("\\", "/") .. "/DuskdreamGUI_data/wiki"
WK.indexFile = WK.dir .. "/index.lua"

local function mkdirs(path)
    local current = path:sub(1, 1) == "/" and "/" or ""
    for part in path:gmatch("[^/]+") do
        current = (current == "" or current == "/") and (current .. part) or (current .. "/" .. part)
        if not part:match("^%a:$") then lfs.mkdir(current) end
    end
end

function WK.encode(text)
    return (tostring(text):gsub("([^%w%-%._~])", function(ch)
        if ch == " " then return "+" end
        return string.format("%%%02X", string.byte(ch))
    end))
end

function WK.loadIndex()
WK.loadTitles()
    WK.index = {}
    if io.exists(WK.indexFile) then
        local ok = pcall(table.load, WK.indexFile, WK.index)
        if not ok then WK.index = {} end
    end
end

function WK.saveIndex()
    mkdirs(WK.dir)
    pcall(table.save, WK.indexFile, WK.index)
end

-- =========================================================
-- 1. RIGHT-CLICK LOOKUP
-- =========================================================

function WK.search(text)
    text = tostring(text or ""):gsub("^%s+", ""):gsub("%s+$", "")
    if text == "" then return end
    openUrl(WK.site .. "/index.php?search=" .. WK.encode(text) .. "&title=Special%3ASearch")
end

-- The right-click event passes the highlighted region:
--   (event, menuName, window, startCol, startRow, endCol, endRow)
-- Rows are line numbers in that window, columns start at 0.

WK.debug = WK.debug or false

function WK.selectedText(window, c1, r1, c2, r2)

    window = (window == nil or window == "") and "main" or window
    c1, r1, c2, r2 = tonumber(c1), tonumber(r1), tonumber(c2), tonumber(r2)

    if c1 and r1 and c2 and r2 then
        if r2 < r1 or (r2 == r1 and c2 < c1) then
            c1, r1, c2, r2 = c2, r2, c1, r1
        end

        local ok, lines = pcall(getLines, window, r1, r2 + 1)
        if ok and type(lines) == "table" and #lines > 0 then
            local parts = {}
            local count = r2 - r1 + 1
            for i = 1, math.min(count, #lines) do
                local text = lines[i] or ""
                local from = (i == 1) and (c1 + 1) or 1
                local to = (i == count) and (c2 + 1) or #text
                parts[#parts + 1] = text:sub(from, to)
            end
            local text = table.concat(parts, " ")
            -- tidy the edges: spaces and trailing punctuation
            text = text:gsub("^%s+", ""):gsub("[%s%.,;:!%?\"']+$", "")
            if text ~= "" then return text end
        end
    end

    local ok, text = pcall(getSelection, window)
    if ok and type(text) == "string" and text ~= "" then return text end
    return nil
end

function WK.onMenu(event, menuName, window, c1, r1, c2, r2)
    if WK.debug then
        display({event = event, menu = menuName, window = window,
                 startCol = c1, startRow = r1, endCol = c2, endRow = r2})
    end
    local text = WK.selectedText(window, c1, r1, c2, r2)
    if text then
        WK.search(text)
    else
        cecho("\n<yellow>[DuskdreamGUI] <white>Highlight some text first, then right-click.\n")
    end
end

if type(addMouseEvent) == "function" then
    if type(removeMouseEvent) == "function" then
        pcall(removeMouseEvent, "Look up on Elanthipedia")
    end
    addMouseEvent("Look up on Elanthipedia", "DRWikiLookup",
        "Look up on Elanthipedia", "Search Elanthipedia for the highlighted text")
    WK.menuHandler = registerAnonymousEventHandler("DRWikiLookup", "DRWiki.onMenu")
else
    cecho("\n<yellow>[DuskdreamGUI] <white>This Mudlet has no addMouseEvent; " ..
        "use  lua DRWiki.search(\"words\")  instead.\n")
end

-- =========================================================
-- 2. PLAYER PORTRAITS
-- =========================================================

local function fresh(entry)
    if not entry then return false end
    local days = entry.none and WK.noneDays or WK.foundDays
    return os.time() - (entry.time or 0) < days * 86400
end

local function request(url, handler)
    WK.requests[url] = handler
    getHTTP(url)
end

WK.request = request   -- shared with DRHighlights

function WK.onHttpDone(event, url, body)
    local handler = WK.requests[url]
    if not handler then return end
    WK.requests[url] = nil
    local ok, data = pcall(yajl.to_value, body or "")
    handler(ok and type(data) == "table" and data or nil)
end

function WK.onHttpError(event, err, url)
    local handler = WK.requests[url]
    if not handler then return end
    WK.requests[url] = nil
    handler(nil)
end

function WK.onDownloadDone(event, file)
    local item = WK.downloads[file]
    if not item then return end
    WK.downloads[file] = nil
    WK.index[item.name] = {file = file, time = os.time()}
    WK.saveIndex()
    if item.show then WK.showCard(item.name) end
end

function WK.onDownloadError(event, err, file)
    local item = WK.downloads[file]
    if not item then return end
    WK.downloads[file] = nil
end

local function markNone(name)
    WK.index[name] = {none = true, time = os.time()}
    WK.saveIndex()
end

-- Finds the player's page, checks it is a player page, picks
-- the main picture, and downloads a thumbnail of it.

function WK.fetch(name, show)

    local page = name:sub(1, 1):upper() .. name:sub(2):lower()

    request(WK.api .. "?action=parse&format=json&formatversion=2&redirects=1" ..
        "&prop=images%7Ccategories&page=" .. WK.encode(page), function(data)

        if not data then return end              -- network error: try again next time
        local parse = data.parse
        if not parse then return markNone(name) end  -- no page with that name

        -- Only names Lich lists as players in the room are looked
        -- up, so a page with that name is taken as theirs unless
        -- its categories say it is something else. Player pages
        -- do not always carry Category:Player_Characters.
        local other, player = false, false
        for _, cat in ipairs(parse.categories or {}) do
            local title = tostring(type(cat) == "table" and (cat.category or cat["*"]) or cat)
            if WK.playerCategories[title] then
                player = true
            else
                for _, word in ipairs(WK.notPlayer) do
                    if title:lower():find(word) then other = true end
                end
            end
        end

        local images = parse.images or {}
        if (other and not player) or #images == 0 then return markNone(name) end

        -- The main portrait is the first image on the page.
        local pick = images[1]

        request(WK.api .. "?action=query&format=json&formatversion=2&prop=imageinfo" ..
            "&iiprop=url&iiurlwidth=" .. WK.thumbWidth ..
            "&titles=" .. WK.encode("File:" .. pick), function(info)

            local pages = info and info.query and info.query.pages
            local ii = pages and pages[1] and pages[1].imageinfo and pages[1].imageinfo[1]
            local url = ii and (ii.thumburl or ii.url)
            if not url then return markNone(name) end

            mkdirs(WK.dir)
            local ext = url:match("%.(%a+)$") or "png"
            local file = WK.dir .. "/" .. page .. "." .. ext:lower()
            WK.downloads[file] = {name = name, show = show}
            downloadFile(file, url)
        end)
    end)
end

-- =========================================================
-- PORTRAIT CARD
-- =========================================================

function WK.showCard(name)

    local entry = WK.index[name]
    if not entry or entry.none or not entry.file or not io.exists(entry.file) then
        return
    end

    local w, h = WK.thumbWidth, math.floor(WK.thumbWidth * 1.3)
    if type(getImageSize) == "function" then
        local iw, ih = getImageSize(entry.file)
        if iw and ih and iw > 0 then h = math.floor(w * ih / iw) end
    end

    local card = WM.get("portrait")
    if not card then
        local sw = getMainWindowSize()
        card = WM.create("portrait", {
            title = name, x = sw - w - 60, y = 60,
            width = w + 12, height = h + 38, visible = false
        })
        WK.image = Geyser.Label:new({
            name = "DRWikiPortrait", x = 6, y = 28, width = w, height = h
        }, card.content)
        WK.image:setClickCallback(function()
            openUrl(WK.site .. "/" .. WK.encode(WK.cardName or name))
        end)
    end

    WK.cardName = name
    WM.setTitle("portrait", name)
    WM.resize("portrait", w + 12, h + 38)
    WK.image:resize(w, h)
    WK.image:setStyleSheet(string.format(
        "border: 1px solid %s; border-image: url(%s);",
        TM.get().accent, entry.file:gsub("\\", "/")
    ))
    WK.image:setToolTip("Open " .. name .. " on Elanthipedia")
    WM.show("portrait")
end

function WK.portrait(name)
    WK.index = WK.index or {}
    local entry = WK.index[name]
    if fresh(entry) then
        if not entry.none then WK.showCard(name) end
        return
    end
    WK.fetch(name, true)
end

-- LOOK at someone in the room -> portrait card.

function WK.onSend(event, command)

    local verb, rest = tostring(command or ""):lower():match("^%s*(%a+)%s+(.-)%s*$")
    if not verb then return end
    if verb ~= "l" and verb ~= "lo" and verb ~= "loo" and verb ~= "look" then return end

    rest = rest:gsub("^at%s+", "")
    local target = rest:match("^(%a+)$")
    if not target then return end

    for _, pc in ipairs((DRBridge and DRBridge.room_pcs) or {}) do
        local first = tostring(pc):match("(%a+)$") or tostring(pc)
        if first:lower():sub(1, #target) == target then
            WK.portrait(first)
            return
        end
    end
end

-- =========================================================
-- 3. TITLE REQUIREMENTS
-- Title pages live at Title:<Name>, or Title:<Name>_(<Category>)
-- when two categories share a name. Requirements are listed
-- under a "Requirements" heading ("At least 400 in Attunement
-- skill."). Skill-rank titles ("Appraisal Professional") have no
-- page: they come from the Rank-Based Titles table on
-- Category:Titles ("Professional" = 400 ranks).
--
-- DRWiki.titleInfo(title, category, callback)
--   callback({lines = {...}, url = "..."})  or  callback(nil)
-- Results are remembered in <profile>/DuskdreamGUI_data/wiki/titles.lua
-- =========================================================

WK.titleFile = WK.dir .. "/titles.lua"
WK.titleCache = WK.titleCache or nil
WK.rankTable = WK.rankTable or nil

function WK.loadTitles()
    WK.titleCache = {}
    if io.exists(WK.titleFile) then
        pcall(table.load, WK.titleFile, WK.titleCache)
    end
    WK.rankTable = WK.titleCache["#ranks"]
end

function WK.saveTitles()
    mkdirs(WK.dir)
    WK.titleCache["#ranks"] = WK.rankTable
    pcall(table.save, WK.titleFile, WK.titleCache)
end

-- Rendered page HTML -> plain lines.
local function htmlLines(html)
    local s = tostring(html or "")
    s = s:gsub("<br%s*/?>", "\n")
    s = s:gsub("</%s*[pP]%s*>", "\n"):gsub("</%s*[lL][iI]%s*>", "\n")
    s = s:gsub("</%s*[dD][dD]%s*>", "\n"):gsub("</%s*[dD][iI][vV]%s*>", "\n")
    s = s:gsub("</%s*[dD][tT]%s*>", "\n")
    s = s:gsub("</%s*[tT][rR]%s*>", "\n"):gsub("</%s*[hH]%d%s*>", "\n")
    s = s:gsub("<[^>]*>", "")
    s = s:gsub("&nbsp;", " "):gsub("&amp;", "&"):gsub("&#39;", "'"):gsub("&quot;", '"')
    local out = {}
    for line in s:gmatch("[^\n]+") do
        line = line:gsub("^%s+", ""):gsub("%s+$", "")
        if line ~= "" then out[#out + 1] = line end
    end
    return out
end

-- The lines after "Requirements" until the next section.
local function requirementLines(lines)
    local out, on = {}, false
    for _, line in ipairs(lines) do
        if not on then
            if line:lower():find("^requirements?:?$") then on = true end
        else
            if line:find("^See [Aa]lso") or line:find("^Categor") or
               line:find("^Notes?:?$") or line:find("^Retrieved from") or
               line:find("^Navigation") then
                break
            end
            out[#out + 1] = line
            if #out >= 10 then break end
        end
    end
    return out
end

local function spaced(name)
    -- "PrimaryMagic" -> "Primary Magic", "MoonMage" -> "Moon Mage"
    return (tostring(name):gsub("(%l)(%u)", "%1 %2"))
end

local function pageUrl(page)
    local path = WK.encode(page):gsub("%+", "_"):gsub("%%3A", ":")
    return WK.site .. "/" .. path
end

-- Tries each candidate page in turn; calls done(page, lines) for
-- the first one that exists and lists requirements.
local function fetchFirst(pages, done)
    local i = 0
    local function nextPage()
        i = i + 1
        local page = pages[i]
        if not page then return done(nil) end
        request(WK.api .. "?action=parse&format=json&formatversion=2&redirects=1" ..
            "&prop=text&disablelimitreport=1&page=" .. WK.encode(page), function(data)
            if not data then return done(nil, "network") end
            local text = data.parse and data.parse.text
            if not text then return nextPage() end
            local reqs = requirementLines(htmlLines(text))
            if #reqs == 0 then return nextPage() end
            done(data.parse.title or page, reqs)
        end)
    end
    nextPage()
end

-- Rank-Based Titles table from Category:Titles.
function WK.loadRankTable(done)
    if WK.rankTable then return done(WK.rankTable) end
    request(WK.api .. "?action=parse&format=json&formatversion=2&prop=text" ..
        "&page=" .. WK.encode("Category:Titles"), function(data)
        local html = data and data.parse and data.parse.text
        if not html then return done(nil) end
        local section = html:match("Rank%-Based Titles(.-)</table>") or ""
        local ranks = {}
        for row in section:gmatch("<tr.->(.-)</tr>") do
            local cells = {}
            for cell in row:gmatch("<t[dh].->(.-)</t[dh]>") do
                cells[#cells + 1] = (cell:gsub("<[^>]*>", ""):gsub("^%s+", ""):gsub("%s+$", ""))
            end
            -- "1,000" -> 1000; "Grand Master" is keyed as "grandmaster"
            local value = tonumber(((cells[2] or ""):gsub(",", "")):match("%d+") or "")
            local name = cells[1]
            if name and value then ranks[(name:lower():gsub("%s", ""))] = value end
        end
        if next(ranks) then
            WK.rankTable = ranks
            WK.saveTitles()
            done(ranks)
        else
            done(nil)
        end
    end)
end

function WK.titleInfo(title, category, callback)

    if not WK.titleCache then WK.loadTitles() end

    local key = (tostring(category or "") .. "|" .. tostring(title)):lower()
    local cached = WK.titleCache[key]
    if cached and os.time() - (cached.time or 0) < WK.foundDays * 86400 then
        return callback(cached.none and nil or cached)
    end

    local function finish(info)
        WK.titleCache[key] = info and {lines = info.lines, url = info.url, time = os.time()}
            or {none = true, time = os.time()}
        WK.saveTitles()
        callback(info)
    end

    -- Skill-rank titles: "<Skill> <Rank>" or "<Rank> of <Skill>".
    local cat = tostring(category or "")
    local function rankTitle(ranks)
        local need = ranks and ranks[(cat:lower():gsub("%s", ""))]
        if not need then return nil end
        local skill = title:match("^(.-)%s+" .. cat .. "$") or title:match("^" .. cat .. " of (.+)$")
        if not skill or skill == "" then return nil end
        return {
            lines = {string.format("At least %d ranks in %s.", need, skill)},
            url = pageUrl("Category:Titles")
        }
    end

    WK.loadRankTable(function(ranks)
        local info = rankTitle(ranks)
        if info then return finish(info) end

        local pages = {}
        if cat ~= "" then
            pages[#pages + 1] = "Title:" .. title .. " (" .. cat .. ")"
            if spaced(cat) ~= cat then
                pages[#pages + 1] = "Title:" .. title .. " (" .. spaced(cat) .. ")"
            end
        end
        pages[#pages + 1] = "Title:" .. title

        fetchFirst(pages, function(page, lines)
            if page then
                finish({lines = lines, url = pageUrl(page)})
            elseif lines == "network" then
                callback(nil)            -- don't remember network errors
            else
                finish(nil)
            end
        end)
    end)
end

-- =========================================================
-- EVENTS
-- =========================================================

WK.loadIndex()

WK.httpDone = registerAnonymousEventHandler("sysGetHttpDone", "DRWiki.onHttpDone")
WK.httpError = registerAnonymousEventHandler("sysGetHttpError", "DRWiki.onHttpError")
WK.dlDone = registerAnonymousEventHandler("sysDownloadDone", "DRWiki.onDownloadDone")
WK.dlError = registerAnonymousEventHandler("sysDownloadError", "DRWiki.onDownloadError")
WK.sendHandler = registerAnonymousEventHandler("sysDataSendRequest", "DRWiki.onSend")

cecho(
    "\n<green>[DuskdreamGUI] <white>Elanthipedia v" ..
    WK.version .. " loaded.\n"
)
