
-- =========================================================
-- DuskdreamGUI Help renderer      gui-help [section]
-- Colors: section titles gold, commands blue, <placeholders>
-- purple, YOURCHARNAME / PLAYERNAME green, step numbers gold,
-- "quoted text" amber, notes grey. All fitted to the theme.
-- =========================================================

local PALETTE = {
    title = "#D1A643", command = "#5FB7E6", placeholder = "#B98AE6", name = "#7DC86A",
    step = "#D1A643", quote = "#D9A86F"
}

local function fit(hex)
    if DRHighlights and DRHighlights.fit then return DRHighlights.fit(hex) end
    return hex
end

local function c(hex) return DRThemeManager and DRThemeManager.dechoColor(hex) or "" end

local function base()
    local TM = DRThemeManager
    if not TM then return {text = "#D8D8D8", muted = "#8A8A8A"} end
    local t = TM.get()
    return {text = t.foreground, muted = t.muted}
end

-- Colors one token; inCommand = it's part of a command.
local function token(word, inCommand, k)
    if word:find("YOURCHARNAME", 1, true) or word:find("PLAYERNAME", 1, true) then
        return c(fit(PALETTE.name)) .. word
    end
    if word:find("^%[?<.->%]?[%p]*$") or word:find("^%[[%w|]+%][%p]*$") then
        return c(fit(PALETTE.placeholder)) .. word
    end
    if inCommand or word:find("^;%a") or word:find("^gui%-%a") then
        return c(fit(PALETTE.command)) .. word
    end
    return c(k.text) .. word
end

-- Colors a line of text, keeping its spacing.
local function paint(s, inCommand)
    local k = base()
    local out = {}
    local first, quoting = true, false
    for space, word in s:gmatch("(%s*)(%S+)") do
        local opens = word:find('^"') ~= nil
        local closes = word:find('"[%p]*$') ~= nil and (not opens or #word > 1)
        if first and not inCommand and word:find("^%d+%.$") then
            out[#out + 1] = space .. c(fit(PALETTE.step)) .. word
        elseif quoting or opens then
            -- "a quoted phrase" stays one color, start to end
            out[#out + 1] = space .. c(fit(PALETTE.quote)) .. word
            quoting = not closes
        else
            out[#out + 1] = space .. token(word, inCommand, k)
        end
        first = false
    end
    return table.concat(out)
end

-- Help text marks things to type or click by putting two spaces around
-- them:  "Choose  Custom  and tick  Custom launch command."  Those parts
-- are drawn in the command color.
local function paintText(s)
    local indent, rest = s:match("^(%s*)(.*)$")
    local out, pos, highlight = {indent}, 1, false
    while pos <= #rest do
        local a, b = rest:find("%s%s+", pos)
        local piece = a and rest:sub(pos, a - 1) or rest:sub(pos)
        out[#out + 1] = paint(piece, highlight)
        if not a then break end
        out[#out + 1] = rest:sub(a, b)
        highlight = not highlight
        pos = b + 1
    end
    return table.concat(out)
end

local function row(cmd, desc)
    local k = base()
    local pad = string.rep(" ", math.max(1, 32 - #cmd))
    decho("  " .. paint(cmd, true) .. pad .. c(k.text) .. paint(desc, false) .. "\n")
end

local function render(section)
    local k = base()
    decho("\n" .. c(fit(PALETTE.title)) .. section.title:upper() ..
        (section.sub and (c(k.muted) .. "   " .. section.sub) or "") .. "\n\n")
    for _, it in ipairs(section.items) do
        if it[1] == "t" then
            decho("  " .. paintText(it[2]) .. "\n")
        else
            row(it[2], it[3])
        end
    end
end

function DG.help(which)
    which = tostring(which or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
    local k = base()
    for _, section in ipairs(DG.helpData) do
        if section.key == which then
            render(section)
            decho("\n")
            return
        end
    end
    if which == "all" then
        for _, section in ipairs(DG.helpData) do render(section) end
        decho("\n")
        return
    end
    decho("\n" .. c(fit(PALETTE.title)) .. "DUSKDREAMGUI " .. DG.helpVersion ..
        c(k.muted) .. "   a DragonRealms interface for Mudlet + Lich\n\n")
    decho("  " .. paintText("Click a section, or type  gui-help <section>  (gui-help all for everything):") .. "\n\n")
    for _, section in ipairs(DG.helpData) do
        decho("  ")
        dechoLink(c(fit(PALETTE.command)) .. section.key, function() DG.help(section.key) end,
            "gui-help " .. section.key, true)
        decho(string.rep(" ", math.max(1, 14 - #section.key)) .. c(k.text) .. section.title .. "\n")
    end
    decho("\n" .. c(fit(PALETTE.title)) .. "  COMMANDS\n")
    for _, cmd in ipairs(DG.helpCommands) do row(cmd[1], cmd[2]) end
    decho("\n" .. c(k.muted) .. "  The same text is in README.txt, in " .. (DG.packageDir or "the package folder") .. "\n\n")
end
