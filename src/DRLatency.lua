-- =========================================================
-- DragonRealms Frontend
-- DRLatency v0.1.0
-- Lag dot: a small dot and number at the top of the left bar
--
-- Timed from the moment Mudlet sends a command to the game's
-- next prompt (the game prompts after every reply).
--
--   green / amber / red dot + "142"   last reply time in ms
--   pulsing hollow dot + "1.8s"       sent, no reply yet
--   red + flash after 5s              still no reply
--
-- Lich commands (;...) aren't timed: they never reach the game.
-- Commands Lich scripts send are not seen here.
-- Load order: DuskdreamGUI group, after DRThemeManager.
-- =========================================================

DRLatency = DRLatency or {}

local LT = DRLatency

LT.version = "0.1.0"

if not DRThemeManager then
    cecho("\n<red>[DuskdreamGUI] Latency skipped: <white>DRThemeManager must load first.\n")
    return
end

local TM = DRThemeManager

for _, key in ipairs({"sendHandler", "promptHandler", "themeHandler", "bridgeHandler"}) do
    if LT[key] then killAnonymousEventHandler(LT[key]) LT[key] = nil end
end
if LT.timer then killTimer(LT.timer) LT.timer = nil end

LT.slow = 400        -- ms: amber from here
LT.bad = 1000        -- ms: red from here
LT.lost = 5          -- seconds waiting before red + flash
LT.history = LT.history or {}
LT.pending = nil

-- =========================================================
-- DISPLAY
-- =========================================================

local function color(key, fallback)
    local c = TM.getColor(key) or fallback
    local t = TM.get()
    if DRHighlights and DRHighlights.fit then c = DRHighlights.fit(c, t.background) end
    return c
end

function LT.ensure()
    local panel = DRUI and DRUI.panel
    if not panel then return nil end
    if LT.label and LT.parent == panel then return LT.label end
    LT.parent = panel
    LT.label = Geyser.Label:new({
        name = "DRLatencyDot",
        x = (DRUI.sidebarWidth or 280) - 74, y = 1,
        width = 70, height = 14
    }, panel)
    LT.label:setStyleSheet("background-color: transparent;")
    LT.label:setClickCallback(function() LT.showHistory() end)
    LT.label:raise()
    LT.render()
    return LT.label
end

local function average()
    local n, sum = 0, 0
    for _, ms in ipairs(LT.history) do n = n + 1 sum = sum + ms end
    return n > 0 and math.floor(sum / n + 0.5) or nil
end

function LT.render()
    local label = LT.label
    if not label then return end
    local t = TM.get()
    local dot, dotColor, text

    if LT.pending then
        local waited = getEpoch() - LT.pending
        if waited >= LT.lost then
            dot, dotColor = "●", color("danger", "#E65151")
            text = string.format("no reply %ds", math.floor(waited))
        else
            -- pulse: hollow / filled every half second
            dot = (math.floor(waited * 2) % 2 == 0) and "○" or "●"
            dotColor = color("warning", "#D1A643")
            text = string.format("%.1fs", waited)
        end
    elseif LT.last then
        dot = "●"
        if LT.last < LT.slow then dotColor = color("success", "#56BC97")
        elseif LT.last < LT.bad then dotColor = color("warning", "#D1A643")
        else dotColor = color("danger", "#E65151") end
        text = LT.last < 10000 and tostring(LT.last) or string.format("%.0fs", LT.last / 1000)
    else
        dot, dotColor, text = "○", t.muted, ""
    end

    label:echo(string.format(
        "<div align='right' style='font-size:8pt;'>" ..
        "<span style='color:%s;'>%s</span> <span style='color:%s;'>%s</span>&nbsp;%s</div>",
        t.muted, text, dotColor, dot, ""))

    if label.setToolTip then
        local avg = average()
        local tip = LT.last and string.format("Last reply %d ms", LT.last) or "No replies timed yet"
        if avg then tip = tip .. string.format("  ·  average %d ms (last %d)", avg, #LT.history) end
        label:setToolTip(tip .. "\nClick for the recent list.")
    end
end

function LT.showHistory()
    local list = {}
    for i = #LT.history, math.max(1, #LT.history - 9), -1 do
        list[#list + 1] = LT.history[i] .. " ms"
    end
    cecho("\n<white>[Latency] " .. (#list > 0 and table.concat(list, ", ") or "nothing timed yet") ..
        (average() and ("  (average " .. average() .. " ms)") or "") .. "\n")
end

-- =========================================================
-- TIMING
-- =========================================================

local function tick()
    if not LT.pending then
        if LT.timer then killTimer(LT.timer) LT.timer = nil end
        return
    end
    local waited = getEpoch() - LT.pending
    if waited >= LT.lost and not LT.flashed then
        LT.flashed = true
        if DRStreams and DRStreams.alert then DRStreams.alert("lag", "No reply for " .. LT.lost .. "s") end
    end
    LT.render()
end

function LT.onSend(_, command)
    command = tostring(command or "")
    if command:find("^%s*;") then return end    -- Lich command
    if not LT.pending then
        LT.pending = getEpoch()
        LT.flashed = false
    end
    if not LT.timer then LT.timer = tempTimer(0.1, tick, true) end
    LT.ensure()
    LT.render()
end

function LT.onPrompt()
    if not LT.pending then return end
    LT.last = math.floor((getEpoch() - LT.pending) * 1000 + 0.5)
    LT.pending = nil
    table.insert(LT.history, LT.last)
    while #LT.history > 20 do table.remove(LT.history, 1) end
    if LT.timer then killTimer(LT.timer) LT.timer = nil end
    LT.ensure()
    LT.render()
end

LT.sendHandler = registerAnonymousEventHandler("sysDataSendRequest", "DRLatency.onSend")
LT.promptHandler = registerAnonymousEventHandler("DRPrompt", "DRLatency.onPrompt")
LT.themeHandler = registerAnonymousEventHandler("DRThemeChanged", function() LT.render() end)
-- the left bar can be rebuilt; put the dot back if so
LT.bridgeHandler = registerAnonymousEventHandler("DRBridgeUpdated", function()
    if DRUI and DRUI.panel and LT.parent ~= DRUI.panel then LT.ensure() end
end)

LT.ensure()

cecho("\n<green>[DuskdreamGUI] <white>Latency v" .. LT.version .. " loaded.\n")
