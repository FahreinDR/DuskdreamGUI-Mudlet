-- =========================================================
-- DragonRealms Frontend
-- DRInvFormat v0.1.0
-- Sorted inventory: INVENTORY shown head to toe, by slot
--
--   i / inv / inventory    the sorted layout
--   inv raw                the game's own paragraph
--
-- Slots come from INVENTORY SLOTS FULL. That command costs
-- roundtime, so it never runs on its own: whenever you run it,
-- the slots are remembered (DuskdreamGUI_data/invslots.lua). Items not
-- learned yet show in an "Unsorted" row.
--
-- Runs from the "DR Inventory Format" trigger (DuskdreamGUI
-- trigger group) and the "inv" alias.
-- Load order: DuskdreamGUI group, after DRThemeManager.
-- =========================================================

DRInvFormat = DRInvFormat or {}

local IF = DRInvFormat

IF.version = "0.1.0"

if not DRThemeManager then
    cecho("\n<red>[DuskdreamGUI] Inventory format skipped: <white>DRThemeManager must load first.\n")
    return
end

local TM = DRThemeManager

IF.file = getMudletHomeDir():gsub("\\", "/") .. "/DuskdreamGUI_data/invslots.lua"

-- =========================================================
-- ROWS (head to toe, the game's SORT HEADTOTOE order)
-- =========================================================

IF.rows = {
    {"Head",      {"on the head", "like head armor", "tied to the hair", "placed in the hair"}},
    {"Eyes",      {"over the right eye", "over the left eye"}},
    {"Ears",      {"on an ear", "on both ears"}},
    {"Nose",      {"in/on the nose"}},
    {"Neck",      {"around the neck"}},
    {"Shoulders", {"on shoulders"}},
    {"Body",      {"on the body"}},
    {"Slung",     {"over the shoulder"}},
    {"Back",      {"on the back"}},
    {"Torso",     {"as a shirt with armor", "like a shirt"}},
    {"Arms",      {"on the upper arm", "like arm armor"}},
    {"Wrists",    {"on the wrist"}},
    {"Hands",     {"on the hands"}},
    {"Fingers",   {"on a finger"}},
    {"Waist",     {"around the waist"}},
    {"Belt",      {"attached to the belt"}},
    {"Tail",      {"on the tail"}},
    {"Legs",      {"like pants", "like leg armor"}},
    {"Thighs",    {"on the thigh"}},
    {"Ankles",    {"on an ankle"}},
    {"Feet",      {"on the feet"}},
    {"Weapons",   {"as a hand weapon", "as an elbow weapon", "as a left arm shield",
                   "as a parry stick", "as a knee weapon", "as a foot weapon"}}
}

IF.rowOf = {}
for i, row in ipairs(IF.rows) do
    for _, slot in ipairs(row[2]) do IF.rowOf[slot] = i end
end

-- =========================================================
-- DATA
-- =========================================================

function IF.load()
    local data = {}
    if io.exists(IF.file) then pcall(table.load, IF.file, data) end
    data.slots = data.slots or {}      -- item text (lowercase) -> slot phrase
    data.seen = data.seen or {}        -- item text -> first time seen in INV
    data.captured = data.captured or 0
    IF.data = data
end

function IF.save()
    lfs.mkdir(getMudletHomeDir():gsub("\\", "/") .. "/DuskdreamGUI_data")
    pcall(table.save, IF.file, IF.data)
end

local function plain(s)
    if DRStreams and DRStreams.plain then return DRStreams.plain(s) end
    return (tostring(s or ""):gsub("<[^>]*>", ""))
end

local function key(item)
    return item:lower():gsub("^%s+", ""):gsub("%s+$", "")
end

-- =========================================================
-- SHORT NAMES
-- "a heavy tursa chain dangling a small vial..." -> "heavy tursa chain"
-- =========================================================

IF.cutWords = {
    "with", "depicting", "dangling", "set", "inset", "sealed", "showcasing", "patterned",
    "composed", "bound", "strung", "fastened", "studded", "secured", "reinforced",
    "carved", "whorled", "gilded", "shimmering", "emblazoned", "embroidered", "encircled",
    "adorned", "decorated", "trimmed", "edged", "lined", "inlaid", "engraved", "etched",
    "painted", "accented", "banded", "bearing", "covered", "crafted", "dyed", "featuring",
    "fitted", "hanging", "inscribed", "made", "mounted", "outlined", "shaped", "stitched",
    "suspended", "tied", "tipped", "topped", "woven", "wrapped", "from", "on", "in", "that",
    "which", "bearing", "displaying", "showing", "glimmering", "glittering", "gleaming",
    "glowing", "sparkling", "swirling", "flecked", "veined", "threaded", "hung", "laced",
    "framed", "capped", "crowned", "worked", "wound", "attached", "strapped", "dotted"
}
IF.cutSet = {}
for _, w in ipairs(IF.cutWords) do IF.cutSet[w] = true end

-- "pair of zills" keeps its "of"
IF.keepOf = {pair = true, set = true, suit = true, bunch = true, bundle = true, cloth = true,
             length = true, piece = true, handful = true, sprig = true, strand = true}

function IF.shortName(item)
    local s = item:gsub("^%s*(%a+)%s+", function(article)
        local a = article:lower()
        if a == "a" or a == "an" or a == "some" or a == "the" then return "" end
        return article .. " "
    end)
    local words = {}
    for w in s:gmatch("%S+") do words[#words + 1] = w end
    for i = 2, #words do
        local w = words[i]:lower()
        local cut = false
        if w == "of" then
            cut = i >= 3 and not IF.keepOf[words[i - 1]:lower()]
        elseif w == "with" then
            cut = true
        elseif IF.cutSet[w] then
            cut = i >= 3
        end
        if cut then
            return table.concat(words, " ", 1, i - 1)
        end
    end
    return s
end

-- =========================================================
-- CAPTURE: INVENTORY SLOTS FULL (shown as normal, remembered)
-- =========================================================

function IF.slotsLine(text)
    local slot = text:match("^Items worn (.-): %[%d+/%d+%]%s*$")
    if slot then
        IF.capture = IF.capture or {}
        IF.captureSlot = slot
        return true
    end
    if IF.capture then
        local item = text:match("^%s%s+(%S.-)%s*$")
        if item and IF.captureSlot then
            IF.capture[key(item)] = IF.captureSlot
            return true
        end
        if text:find("^You are currently wearing %d+ items") or text:find("^You aren't wearing anything") then
            IF.data.slots = IF.capture
            IF.data.captured = os.time()
            IF.capture, IF.captureSlot = nil, nil
            IF.save()
            return true
        end
    end
    return false
end

-- =========================================================
-- INV OUTPUT
-- =========================================================

IF.pending = false

function IF.request(raw)
    if raw then
        IF.pending = false
        send("inventory", false)
        return
    end
    IF.pending = true
    IF.held, IF.worn, IF.partial = nil, nil, nil
    if IF.pendingTimer then killTimer(IF.pendingTimer) end
    IF.pendingTimer = tempTimer(5, function() IF.pending = false IF.pendingTimer = nil end)
    send("inventory", false)
end

local function splitList(list)
    list = list:gsub("%.%s*$", "")
    local items = {}
    for piece in (list .. ", "):gmatch("(.-), ") do
        piece = piece:gsub("^and ", "")
        if piece:find("%S") then items[#items + 1] = piece end
    end
    return items
end

function IF.onLine()

    if not IF.data then return end
    local raw = line or getCurrentLine()
    if not raw then return end

    -- XML clients get item links: <d cmd='remove #123'>an item</d>
    if raw:find("<d ", 1, true) then
        IF.ids = IF.ids or {}
        for id, body in raw:gmatch("<d cmd=[\"']%a+ #(%d+)[\"'][^>]*>(.-)</d>") do
            IF.ids[key(plain(body))] = id
        end
    end
    local text = plain(raw)

    IF.slotsLine(text)
    if not IF.pending then return end

    -- the wearing paragraph, possibly split across lines
    if IF.partial then
        IF.partial = IF.partial .. " " .. text
        deleteLine()
        if text:find("%.%s*$") then
            IF.worn = splitList(IF.partial)
            IF.partial = nil
        end
        return
    end

    if text:find("^You are holding ") or text:find("^Both of your hands are empty") or
       text:find("^You are not holding anything") or text:find("^Your hands are empty") then
        IF.held = {
            right = text:match("holding (.-) in your right hand"),
            left = text:match("holding (.-) in your left hand") or text:match(" and (.-) in your left hand")
        }
        deleteLine()
        return
    end

    local list = text:match("^You are wearing (.+)$")
    if list then
        deleteLine()
        if list:find("%.%s*$") then
            IF.worn = splitList(list)
        else
            IF.partial = list
        end
        return
    end

    if text:find("^You aren't wearing anything") then
        IF.worn = {}
        deleteLine()
        return
    end

    if text:find("^%[Use INVENTORY HELP") then
        deleteLine()
        IF.pending = false
        if IF.pendingTimer then killTimer(IF.pendingTimer) IF.pendingTimer = nil end
        tempTimer(0, IF.render)
        return
    end

    -- blank lines inside the INV reply
    if not text:find("%S") and (IF.held or IF.worn) then
        deleteLine()
    end
end

-- =========================================================
-- DISPLAY
-- =========================================================

local function c(hex) return TM.dechoColor(hex) end

-- id from the bridge's worn list, so a click can LOOK at the exact item
local function wornId(item)
    if IF.ids and IF.ids[key(item)] then return IF.ids[key(item)] end
    local inv = DRBridge and DRBridge.inventory
    if not inv then return nil end
    local k = key(item):gsub("^an? ", ""):gsub("^some ", "")
    for _, obj in ipairs(inv.worn or {}) do
        local n = key(tostring(obj.name or "")):gsub("^an? ", ""):gsub("^some ", "")
        if n == k then return obj.id end
    end
end

local function noun(name)
    return (name:match("(%S+)$") or name):gsub("[^%w'%-]", ""):lower()
end

function IF.render()

    local t = TM.get()
    local worn = IF.worn or {}
    local now = os.time()

    -- sort into rows
    local rows, unsorted, other = {}, {}, {}
    local seenChanged = false
    for _, item in ipairs(worn) do
        local k = key(item)
        if not IF.data.seen[k] then IF.data.seen[k] = now seenChanged = true end
        local slot = IF.data.slots[k]
        local r = slot and IF.rowOf[slot]
        if r then
            rows[r] = rows[r] or {}
            table.insert(rows[r], item)
        elseif slot then
            other[#other + 1] = item
        elseif IF.data.captured > 0 and IF.data.seen[k] < IF.data.captured then
            -- worn when you last listed slots, but not in any slot
            other[#other + 1] = item
        else
            unsorted[#unsorted + 1] = item
        end
    end
    if seenChanged then IF.save() end

    local wrap = (getWindowWrap and getWindowWrap("main")) or 100
    if wrap < 40 then wrap = 100 end
    local labelW = 11
    local colW = 28
    local cols = math.max(1, math.floor((wrap - labelW) / colW))

    local function label(text)
        decho(c(t.muted) .. text .. string.rep(" ", labelW - #text))
    end

    local function itemLink(item, cell)
        local short = IF.shortName(item)
        local id = wornId(item)
        local cmd = id and ("look #" .. id) or ("look my " .. noun(short))
        local shown = short
        if #shown > colW * cell - 2 then shown = shown:sub(1, colW * cell - 4) .. ".." end
        dechoLink(c(t.foreground) .. shown, function() send(cmd, false) end, item, true)
        decho(string.rep(" ", colW * cell - #shown))
    end

    local function row(name, items)
        if #items == 0 then return end
        label(name)
        local used = 0
        for _, item in ipairs(items) do
            local len = #IF.shortName(item)
            local cell = math.min(cols, math.max(1, math.ceil((len + 2) / colW)))
            if used > 0 and used + cell > cols then
                decho("\n")
                label("")
                used = 0
            end
            itemLink(item, cell)
            used = used + cell
        end
        decho("\n")
    end

    decho("\n")

    -- hands
    local held = IF.held or {}
    label("Held")
    local right = held.right and IF.shortName(held.right) or "(empty)"
    local left = held.left and IF.shortName(held.left) or "(empty)"
    decho(c(t.muted) .. "R: " .. c(t.foreground) .. right ..
        string.rep(" ", math.max(2, colW - 3 - #right)) ..
        c(t.muted) .. "L: " .. c(t.foreground) .. left .. "\n")

    for i, r in ipairs(IF.rows) do
        row(r[1], rows[i] or {})
    end
    row("Other", other)
    row("Unsorted", unsorted)

    local total = #worn
    decho(c(t.muted) .. string.format("%d worn", total))
    if #unsorted > 0 then
        decho(c(t.muted) .. string.format(".  %d not sorted yet: type ", #unsorted))
        decho(c(t.accent) .. "inv slots full")
        decho(c(t.muted) .. " to sort them (it takes roundtime)")
    end
    decho(c(t.muted) .. ".  ")
    dechoLink(c(t.accent) .. "inv raw", function() IF.request(true) end, "The game's own inventory text", true)
    decho("\n")
end

IF.load()

cecho("\n<green>[DuskdreamGUI] <white>Inventory format v" .. IF.version .. " loaded.\n")
