-- =========================================================
-- DuskdreamGUI
-- Core v1.0.1
--
-- A DragonRealms interface for Mudlet, played through Lich.
-- This script loads first. It provides:
--   - the connection to Lich (Lich's session file), unless the
--     LichConnect package is installed, which then connects
--   - the game-tag cleanup, links and the bridge reader that the
--     DuskdreamGUI triggers call
--   - the commands  gui-help, gui-install-lich, gui-lichconnect,
--     gui-connect
--
-- Your settings live in <profile>/DuskdreamGUI_data/ (kept if
-- the package is removed). The package's own files are in
-- <profile>/DuskdreamGUI/.
-- =========================================================

DuskdreamGUI = DuskdreamGUI or {}

local DG = DuskdreamGUI

DG.version = "1.0.1"
DG.home = getMudletHomeDir():gsub("\\", "/")
DG.dataDir = DG.home .. "/DuskdreamGUI_data"
DG.packageDir = DG.home .. "/DuskdreamGUI"
DG.settingsFile = DG.dataDir .. "/core.lua"

lfs.mkdir(DG.dataDir)
lfs.mkdir(DG.dataDir .. "/portraits")

DG.settings = DG.settings or {}
if io.exists(DG.settingsFile) then pcall(table.load, DG.settingsFile, DG.settings) end

function DG.saveSettings()
    lfs.mkdir(DG.dataDir)
    pcall(table.save, DG.settingsFile, DG.settings)
end

local function say(msg) cecho("\n<white>[DuskdreamGUI] " .. msg .. "\n") end
DG.say = say

-- =========================================================
-- LICHCONNECT
-- =========================================================

function DG.hasLichConnect()
    if type(getPackages) == "function" then
        for _, name in ipairs(getPackages()) do
            if name == "LichConnect" then return true end
        end
    end
    return type(connectToLichSession) == "function"
end

-- LichConnect's own GemStone windows, paper doll and data triggers
-- overlap this interface. Off = only its connection stays active.
DG.lichConnectParts = {
    {"trigger", "GemStoneIV"}, {"script", "GemstoneIV"}, {"alias", "GemStoneIV"}
}

function DG.lichConnect(state)
    if not DG.hasLichConnect() then
        say("LichConnect isn't installed. DuskdreamGUI connects to Lich by itself.")
        return
    end
    state = tostring(state or ""):lower()
    if state ~= "on" and state ~= "off" then
        say("gui-lichconnect off   turn off LichConnect's GemStone windows and data (its connection stays)\n" ..
            "                gui-lichconnect on    turn them back on")
        return
    end
    for _, part in ipairs(DG.lichConnectParts) do
        local kind, name = part[1], part[2]
        if state == "off" then
            if kind == "trigger" then disableTrigger(name)
            elseif kind == "script" then disableScript(name)
            else disableAlias(name) end
        else
            if kind == "trigger" then enableTrigger(name)
            elseif kind == "script" then enableScript(name)
            else enableAlias(name) end
        end
    end
    DG.settings.lichConnectParts = state
    DG.saveSettings()
    saveProfile()
    say("LichConnect's GemStone parts are " .. state .. ". Close and reopen this profile to finish.")
end

-- =========================================================
-- CONNECTING THROUGH LICH
-- Lich writes <temp>/simutronics/sessions/<Character>.session
-- (JSON with host and port) when it logs a character in.
-- =========================================================

function DG.sessionFile(name)
    local tmp = getOS() == "windows" and (os.getenv("TEMP") or os.getenv("TMP") or "") or "/tmp"
    return tmp:gsub("\\", "/") .. "/simutronics/sessions/" .. name .. ".session"
end

function DG.connect(name, quiet)
    name = name and name ~= "" and name or getCharacterName() or getProfileName()
    if not name or name == "" then
        say("No character name. Use  gui-connect <name>.")
        return
    end
    name = name:gsub("^%l", string.upper)
    local path = DG.sessionFile(name)
    local file = io.open(path, "r")
    if not file then
        if not quiet then
            say("Lich hasn't opened a session for " .. name .. ". Log in through Lich (Mudlet as the\n" ..
                "front end; see  gui-help lich), and name this profile after the character.")
        end
        return
    end
    local text = file:read("*a")
    file:close()
    local ok, data = pcall(yajl.to_value, text)
    if not ok or type(data) ~= "table" or not data.host or not data.port then
        say("Couldn't read the Lich session file " .. path)
        return
    end
    say(string.format("Connecting to Lich for %s (%s:%s)...", name, data.host, data.port))
    connectToServer(data.host, tonumber(data.port))
    DG.connected = true
end

-- Connect at startup, unless LichConnect is installed (it connects).
if not DG.startupDone then
    DG.startupDone = true
    tempTimer(1.5, function()
        if DG.hasLichConnect() then
            if DG.settings.lichConnectParts ~= "off" then
                say("LichConnect is installed: it handles the connection. Its GemStone windows overlap this\n" ..
                    "interface; type  gui-lichconnect off  to turn them off (its connection keeps working).")
            end
        elseif not DG.connected and not (type(getConnectionInfo) == "function" and select(3, getConnectionInfo())) then
            -- only when the profile looks like a character name ("Yourcharname")
            local profile = getCharacterName() or getProfileName() or ""
            DG.connect(nil, not profile:match("^%u%l+$"))
        end
    end)
end

-- =========================================================
-- GAME TAG CLEANUP
-- The game sends XML around the text. Data tags (vitals,
-- compass, spells, inventory feed...) are removed with what
-- they hold; the bridge supplies that data. Every other tag is
-- removed at the end, leaving its text.
-- =========================================================

DG.dataTags = {
    "<dialogData[^>]*/>", "<dialogData.->.-</dialogData>",
    "<compass>.-</compass>", "<compDef.->.-</compDef>",
    "<component id=['\"]room [^'\"]*['\"]>.-</component>",
    "<inv id=[^>]*>.-</inv>", "<clearContainer[^>]*/>", "<exposeContainer[^>]*/>", "<container[^>]*/>",
    "<openDialog.->.-</openDialog>", "<closeDialog[^>]*/>",
    "<indicator[^>]*/>", "<progressBar[^>]*/>", "<castTime[^>]*/>", "<roundTime[^>]*/>",
    "<streamWindow[^>]*/>", "<nav[^>]*/>", "<mode[^>]*/>", "<app[^>]*/>", "<endSetup/>",
    "<settingsInfo[^>]*/>", "<switchQuickBar[^>]*/>", "<resource[^>]*/>", "<image[^>]*/>",
    "<LaunchURL[^>]*/>", "<output[^>]*/>", "<exposeStream[^>]*/>"
}

local function selectReplace(piece, with)
    if piece ~= "" and selectString(piece, 1) > -1 then replace(with or "") end
end

-- Runs after the stream router: removes the data tags.
function DG.cleanup()
    local text = getCurrentLine()
    if not text or not text:find("<", 1, true) then return end
    if text:find(": DRBRIDGE:", 1, true) then return end
    DG.hadTags = true
    for _, pattern in ipairs(DG.dataTags) do
        for piece in text:gmatch(pattern) do selectReplace(piece) end
    end
    deselect()
    resetFormat()
end

-- Clickable things: <a exist> (look), <d cmd> (send), <a href> (web).
function DG.links()
    local text = getCurrentLine()
    if not text or not text:find("<", 1, true) then return end
    if text:find(": DRBRIDGE:", 1, true) then return end
    local TM = DRThemeManager
    -- links in warm gold, adjusted to stay readable on the theme
    local color = "#C9A050"
    if DRHighlights and DRHighlights.fit then color = DRHighlights.fit(color) end
    local r, g, b = 201, 160, 80
    if TM and TM.rgb then r, g, b = TM.rgb(color) end

    -- The link goes on the whole tag; the final cleanup removes the tag
    -- characters and the text keeps the link.
    local function link(tag, action, hint)
        if selectString(tag, 1) > -1 then
            setLink(action, hint)
            setFgColor(r, g, b)
        end
    end

    for tag, id, noun, shown in text:gmatch("(<a exist=\"([%-%d]+)\"[^>]-noun=\"([^\"]*)\"[^>]*>([^<]*)</a>)") do
        -- players have negative ids: look at them by name
        local target = id:sub(1, 1) == "-" and noun or ("#" .. id)
        link(tag, function() send("look " .. target, false) end, "look " .. shown)
    end
    for tag, cmd in text:gmatch("(<d cmd=['\"]([^'\"]*)['\"]>[^<]*</d>)") do
        link(tag, function() send(cmd, false) end, cmd)
    end
    for tag, shown in text:gmatch("(<d>([^<]*)</d>)") do
        link(tag, function() send(shown, false) end, shown)
    end
    for tag, url in text:gmatch("(<a href=['\"]([^'\"]*)['\"]>[^<]*</a>)") do
        link(tag, function() openUrl(url) end, url)
    end
    deselect()
    resetFormat()
end

-- Last cleanup: every remaining tag goes, entities become symbols,
-- and a line that held only tags is removed.
function DG.final()
    local text = getCurrentLine()
    if not text or text:find(": DRBRIDGE:", 1, true) then return end
    if text:find("<", 1, true) or text:find("&", 1, true) then
        for tag in text:gmatch("<[^>]+>") do selectReplace(tag) end
        local entities = {["&gt;"] = ">", ["&lt;"] = "<", ["&quot;"] = '"', ["&apos;"] = "'", ["&amp;"] = "&"}
        for entity, symbol in pairs(entities) do
            while true do
                local now = getCurrentLine()
                if not now:find(entity, 1, true) or selectString(entity, 1) == -1 then break end
                replace(symbol)
            end
        end
        deselect()
        resetFormat()
    end
    -- the game's line (before any trigger changed it) had tags, and nothing
    -- visible is left: it was only data
    local raw = line or ""
    if raw:find("<", 1, true) and not getCurrentLine():find("%S") then
        deleteLine()
    end
end

-- Lich bridge lines: [custom/mudlet-bridge: DRBRIDGE:{json}]
function DG.bridge(json)
    DRBridge = DRBridge or {}
    local ok, data = pcall(yajl.to_value, json)
    if ok and type(data) == "table" then
        for key, value in pairs(data) do DRBridge[key] = value end
        deleteLine()
        raiseEvent("DRBridgeUpdated", DRBridge)
    end
end

-- =========================================================
-- gui-install-lich
-- Copies the Lich scripts the interface uses into Lich's
-- scripts/custom folder.
-- =========================================================

DG.lichScripts = {"mudlet-bridge.lic", "mudlet-inv.lic", "mudlet-titles.lic"}

local function isDir(path) return lfs.attributes(path, "mode") == "directory" end

function DG.findLich()
    if DG.settings.lichDir and isDir(DG.settings.lichDir .. "/scripts") then return DG.settings.lichDir end
    local home = (os.getenv("USERPROFILE") or os.getenv("HOME") or ""):gsub("\\", "/")
    local candidates = {
        "C:/Ruby4Lich5/Lich5", "C:/Ruby4Lich5/lich5", "C:/Lich5", "C:/lich5", "C:/Lich",
        home .. "/Lich5", home .. "/lich5", home .. "/Lich", home .. "/lich",
        home .. "/Desktop/Lich5", home .. "/Documents/Lich5"
    }
    for _, dir in ipairs(candidates) do
        if isDir(dir .. "/scripts") then return dir end
    end
end

function DG.installLich(dir)
    dir = tostring(dir or ""):gsub("\\", "/"):gsub("/+$", "")
    if dir ~= "" then
        if not isDir(dir .. "/scripts") then
            say("No scripts folder in " .. dir .. ". Point it at the Lich folder that holds 'scripts' and 'lich.rbw'.")
            return
        end
    else
        dir = DG.findLich()
        if not dir then
            say("Couldn't find Lich. Tell me where it is:  gui-install-lich C:\\path\\to\\Lich5")
            return
        end
    end
    local target = dir .. "/scripts/custom"
    lfs.mkdir(target)
    local copied = {}
    for _, file in ipairs(DG.lichScripts) do
        local from = io.open(DG.packageDir .. "/lich/" .. file, "rb")
        if not from then
            say("Missing " .. file .. " in the package folder (" .. DG.packageDir .. "/lich). Reinstall the package.")
            return
        end
        local data = from:read("*a")
        from:close()
        local to = io.open(target .. "/" .. file, "wb")
        if not to then
            say("Couldn't write to " .. target .. " (is it read-only?).")
            return
        end
        to:write(data)
        to:close()
        copied[#copied + 1] = file
    end
    DG.settings.lichDir = dir
    DG.saveSettings()
    say("Copied " .. table.concat(copied, ", ") .. " to " .. target .. ".\n" ..
        "Now start the bridge in Lich:  ;mudlet-bridge\n" ..
        "To have it start every login, add mudlet-bridge to your Lich autostart list.")
end

cecho("\n<green>[DuskdreamGUI] <white>Core v" .. DG.version .. " loaded. Type <yellow>gui-help<white> for commands.\n")
