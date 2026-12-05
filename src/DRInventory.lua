-- =========================================================
-- DragonRealms Frontend
-- DRInventory v0.1.0
-- Inventory window: worn items as a tree, containers open
-- and close with a click, nested containers included.
--
-- Data:
--   DRBridge.inventory   worn items + known container contents
--                        (with game ids), from mudlet-bridge
--   DRBridge.inv_look    the result of a container lookup,
--                        from mudlet-inv.lic
--
-- Clicking a container the bridge has no contents for runs
--   ;mudlet-inv look <key>
-- which looks inside (never opens anything) and sends back
-- the item list.
--
-- Load order: DragonRealms UI group, after Vitals Panel.
-- =========================================================

DRInventory = DRInventory or {}

local DI = DRInventory

DI.version = "0.1.0"
DI.expanded = DI.expanded or {}
DI.looked = DI.looked or {}
DI.pending = DI.pending or {}

-- =========================================================
-- DEPENDENCIES
-- =========================================================

if not (DRThemeManager and DRWindowManager) then
    cecho(
        "\n<red>[DuskdreamGUI] Inventory skipped: " ..
        "<white>DRThemeManager and DRWindowManager must load first.\n"
    )
    return
end

local TM = DRThemeManager
local WM = DRWindowManager

for _, key in ipairs({"bridgeHandler", "themeHandler"}) do
    if DI[key] then
        killAnonymousEventHandler(DI[key])
        DI[key] = nil
    end
end

-- Nouns treated as containers (same list as mudlet-inv.lic).

DI.containerNouns = {}
for noun in ([[
  backpack haversack lootsack rucksack knapsack pack satchel duffel sack
  bag pouch lootpouch purse carrier toolbelt belt moneybelt case kit
  quiver bandolier sheath scabbard bundle box chest coffer basket
  tube caddy wallet
]]):gmatch("%S+") do
    DI.containerNouns[noun] = true
end

local function c(hex) return TM.dechoColor(hex) end

local function isContainer(noun)
    return DI.containerNouns[tostring(noun or ""):lower()] == true
end

-- =========================================================
-- BUILD
-- =========================================================

function DI.ensure()

    local entry = WM.get("inventory")
    if entry and DI.console then return entry end

    local sw = getMainWindowSize()

    entry = WM.create("inventory", {
        title = "Inventory",
        x = math.max(300, sw - 480),
        y = 40,
        width = 420,
        height = 520,
        visible = false
    })

    DI.refreshButton = Geyser.Label:new({
        name = "DRInventoryRefresh",
        x = 6, y = 26, width = 80, height = 20
    }, entry.content)
    DI.refreshButton:echo("<center>Refresh</center>")
    DI.refreshButton:setClickCallback(function() DI.refresh() end)

    DI.collapseButton = Geyser.Label:new({
        name = "DRInventoryCollapse",
        x = 92, y = 26, width = 90, height = 20
    }, entry.content)
    DI.collapseButton:echo("<center>Collapse all</center>")
    DI.collapseButton:setClickCallback(function() DI.collapseAll() end)

    DI.console = Geyser.MiniConsole:new({
        name = "DRInventoryConsole",
        x = 6, y = 52, width = "-6px", height = "-6px",
        autoWrap = true,
        scrollBar = true
    }, entry.content)

    DI.style()
    return entry
end

function DI.style()
    if not DI.console then return end
    local t = TM.get()
    local f = TM.getFonts()
    DI.console:setColor(TM.rgb(t.panel))
    if DI.console.setFont then DI.console:setFont(f.data) end
    DI.console:setFontSize(math.max(8, f.dataSize - 1))
    local small = TM.buttonStyle(false) .. " font-size: 8pt;"
    DI.refreshButton:setStyleSheet(small)
    DI.collapseButton:setStyleSheet(small)
end

-- =========================================================
-- TREE
-- =========================================================

-- Children of a node: known contents (with ids) first, then
-- the result of a lookup. Returns list, status.

function DI.children(node)

    local inv = (DRBridge and DRBridge.inventory) or {}
    local known = node.id and inv.containers and inv.containers[node.id]

    if type(known) == "table" and #known > 0 then
        local list = {}
        for _, obj in ipairs(known) do
            list[#list + 1] = {
                key = "#" .. obj.id .. ":" .. obj.noun,
                id = obj.id, noun = obj.noun, name = obj.name,
                container = isContainer(obj.noun)
            }
        end
        return list, "ok"
    end

    local result = DI.looked[node.key]
    if not result then return nil, DI.pending[node.key] and "pending" or nil end

    local list = {}
    for _, item in ipairs(result.items or {}) do
        list[#list + 1] = {
            key = node.key .. "/" .. item.ord .. ":" .. item.noun,
            noun = item.noun, name = item.name,
            container = item.container == true
        }
    end
    return list, result.status
end

local STATUS_TEXT = {
    pending = "looking...",
    closed = "(closed)",
    tied = "(tied off)",
    empty = "(empty)",
    not_found = "(couldn't look inside)",
    unreadable = "(no answer)",
    bad_key = "(couldn't look inside)"
}

function DI.renderNode(node, depth)

    local t = TM.get()
    local console = DI.console
    local indent = string.rep("   ", depth)

    if node.container then
        local open = DI.expanded[node.key]
        console:decho(c(t.muted) .. indent)
        console:dechoLink(
            c(t.accent) .. (open and "- " or "+ ") .. c(t.foreground) .. node.name,
            function() DI.click(node) end,
            open and "Click to close" or "Click to look inside",
            true
        )
        console:decho("\n")

        if open then
            local kids, status = DI.children(node)
            if kids and #kids > 0 then
                for _, kid in ipairs(kids) do
                    DI.renderNode(kid, depth + 1)
                end
            else
                console:decho(c(t.muted) .. indent .. "   " ..
                    (STATUS_TEXT[status] or STATUS_TEXT.empty) .. "\n")
            end
        end
    else
        console:decho(c(t.muted) .. indent .. "  " .. c(t.foreground) .. node.name .. "\n")
    end
end

function DI.render()

    if not DI.console or not DI.isOpen() then return end

    local t = TM.get()
    local console = DI.console
    console:clear()

    local B = DRBridge or {}
    local inv = B.inventory or {}

    local function hand(label, value)
        local shown = (type(value) == "string" and value ~= "") and value or "Empty"
        console:decho(c(t.muted) .. label .. c(t.foreground) .. shown .. "\n")
    end

    console:decho(c(t.accent) .. "HANDS\n")
    hand("Right  ", B.right_hand)
    hand("Left   ", B.left_hand)
    console:decho("\n")

    local worn = inv.worn or {}

    console:decho(c(t.accent) .. "WORN " .. c(t.muted) .. #worn .. "\n")

    if #worn == 0 then
        console:decho(c(t.muted) ..
            "  Waiting for the worn list. It arrives the next time your hands change.\n")
        return
    end

    for _, obj in ipairs(worn) do
        DI.renderNode({
            key = "#" .. obj.id .. ":" .. obj.noun,
            id = obj.id, noun = obj.noun, name = obj.name,
            container = isContainer(obj.noun) or obj.id == inv.stow_id
        }, 0)
    end
end

-- =========================================================
-- ACTIONS
-- =========================================================

function DI.click(node)

    if DI.expanded[node.key] then
        DI.expanded[node.key] = nil
        DI.render()
        return
    end

    DI.expanded[node.key] = true

    local kids = DI.children(node)
    if not kids and not DI.pending[node.key] then
        DI.pending[node.key] = true
        send(";mudlet-inv look " .. node.key, false)
    end

    DI.render()
end

-- Forgets looked-up contents and looks again at every open
-- container.

function DI.refresh()
    local keys = {}
    for key in pairs(DI.expanded) do keys[#keys + 1] = key end
    DI.looked = {}
    DI.pending = {}
    table.sort(keys)
    for _, key in ipairs(keys) do
        local inv = (DRBridge and DRBridge.inventory) or {}
        local id = key:match("^#([^:/]+):[^/]+$")
        if not (id and inv.containers and inv.containers[id]) then
            DI.pending[key] = true
            send(";mudlet-inv look " .. key, false)
        end
    end
    DI.render()
end

function DI.collapseAll()
    DI.expanded = {}
    DI.render()
end

function DI.isOpen()
    local entry = WM.get("inventory")
    return entry ~= nil and not entry.container.hidden
end

function DI.toggle()
    DI.ensure()
    WM.toggle("inventory")
    if DI.isOpen() then DI.render() end
    if DRWindows and DRWindows.refreshMenu then DRWindows.refreshMenu() end
end

-- =========================================================
-- EVENTS
-- =========================================================

function DI.onBridge()

    local B = DRBridge or {}
    local changed = false

    local look = B.inv_look
    if type(look) == "table" and look.seq and look.seq ~= DI.lastSeq then
        DI.lastSeq = look.seq
        DI.looked[look.key] = {status = look.status, items = look.items or {}}
        DI.pending[look.key] = nil
        changed = true
    end

    local inv = B.inventory
    local sig = tostring(B.right_hand) .. "|" .. tostring(B.left_hand)
    if type(inv) == "table" then
        local parts = {}
        for _, obj in ipairs(inv.worn or {}) do parts[#parts + 1] = obj.id end
        for id, list in pairs(inv.containers or {}) do
            parts[#parts + 1] = id .. "=" .. #list
        end
        sig = sig .. "|" .. table.concat(parts, ",")
    end
    if sig ~= DI.lastSig then
        DI.lastSig = sig
        changed = true
    end

    if changed then DI.render() end
end

function DI.onTheme()
    DI.style()
    DI.render()
end

DI.bridgeHandler = registerAnonymousEventHandler("DRBridgeUpdated", "DRInventory.onBridge")
DI.themeHandler = registerAnonymousEventHandler("DRThemeChanged", "DRInventory.onTheme")

if WM.get("inventory") then DI.ensure() DI.style() end

cecho(
    "\n<green>[DuskdreamGUI] <white>Inventory v" ..
    DI.version .. " loaded.\n"
)
