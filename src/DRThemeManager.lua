
-- =========================================================
-- DragonRealms Frontend
-- DRThemeManager v0.2.2
-- =========================================================

DRThemeManager = DRThemeManager or {}

local TM = DRThemeManager
TM.fontPreview = nil

TM.version = "0.2.2"

-- =========================================================
-- CLEANUP
-- =========================================================

if TM.colorTrigger then
    killTrigger(TM.colorTrigger)
    TM.colorTrigger = nil
end

if DRThemeTest then
    killTrigger(DRThemeTest)
    DRThemeTest = nil
end

-- =========================================================
-- CONFIGURATION
-- =========================================================

TM.defaultTheme = "mudlet"
TM.settingsPath = getMudletHomeDir() .. "/DuskdreamGUI_theme.lua"

TM.installedFonts = getAvailableFonts()

TM.themeOrder = {
    "mudlet",
    "shadowsteel",
    "cyberpunk",
    "damaris",
    "spectral",
    "bloodash",
    "hollow",
    "vanguard",
    "overdrive",
    "parchment"
}

-- =========================================================
-- THEME DEFINITIONS
-- =========================================================

TM.themes = {

    mudlet = {
        roomTitle = "#66CCFF",
        name = "Mudlet Default",
        description = "Classic black and charcoal.",

        background = "#000000",
        panel = "#252525",
        foreground = "#C0C0C0",
        muted = "#909090",
        border = "#555555",
        accent = "#B0B0B0",
        secondary = "#808080",

        button = "#353535",
        buttonActive = "#555555",
        input = "#000000",
        command = "#808000",

        consoleFont = "Bitstream Vera Sans Mono",
        interfaceFont = "Bitstream Vera Sans",
        dataFont = "Bitstream Vera Sans Mono",

        consoleSize = 14,
        interfaceSize = 12,
        dataSize = 11,

        recolor = false
    },

    shadowsteel = {
        roomTitle = "#E5C77B",
        name = "Shadowsteel",
        description = "Industrial steel and aged gold.",

        background = "#181B20",
        panel = "#292D34",
        foreground = "#C7CBD1",
        muted = "#89919B",
        border = "#59616B",
        accent = "#B49A60",
        secondary = "#A44D55",

        button = "#343A43",
        buttonActive = "#62563C",
        input = "#20242A",
        command = "#D4B777",

        consoleFont = "Cascadia Mono",
        interfaceFont = "Bahnschrift",
        dataFont = "Cascadia Mono",

        consoleSize = 12,
        interfaceSize = 12,
        dataSize = 11,

        recolor = true
    },

    cyberpunk = {
        roomTitle = "#00D7E9",
        name = "Cyberpunk",
        description = "Neon cyan and ultraviolet graphite.",

        background = "#090D15",
        panel = "#17182A",
        foreground = "#A9DCE5",
        muted = "#708C9F",
        border = "#34445D",
        accent = "#00D7E9",
        secondary = "#BD65FF",

        button = "#1B2638",
        buttonActive = "#284B60",
        input = "#111B29",
        command = "#E5C365",

        consoleFont = "JetBrainsMono Nerd Font Mono",
        interfaceFont = "Electrolize",
        dataFont = "JetBrainsMono Nerd Font Mono",

        consoleSize = 12,
        interfaceSize = 12,
        dataSize = 11,

        recolor = true
    },

    damaris = {
        roomTitle = "#C7A0FF",
        name = "Damaris",
        description = "Midnight shadows and amethyst.",

        background = "#141020",
        panel = "#211C35",
        foreground = "#D9C9EC",
        muted = "#9687AC",
        border = "#59416E",
        accent = "#AC83E1",
        secondary = "#6478AC",

        button = "#30243E",
        buttonActive = "#65488C",
        input = "#1D172C",
        command = "#C4A1EC",

        consoleFont = "Bitstream Vera Sans Mono",
        interfaceFont = "Copperplate Gothic Light",
        dataFont = "Bitstream Vera Sans Mono",

        consoleSize = 13,
        interfaceSize = 12,
        dataSize = 11,

        recolor = true
    },

    spectral = {
        roomTitle = "#83E6C3",
        name = "Spectral",
        description = "Ethereal jade and ghostly mist.",

        background = "#101C1B",
        panel = "#1C302C",
        foreground = "#B9DFD2",
        muted = "#789B91",
        border = "#41665C",
        accent = "#65BBA0",
        secondary = "#8BA9B2",

        button = "#25423A",
        buttonActive = "#376C5B",
        input = "#182824",
        command = "#A5E3CE",

        consoleFont = "Ubuntu Mono",
        interfaceFont = "Gabriola",
        dataFont = "Ubuntu Mono",

        consoleSize = 14,
        interfaceSize = 14,
        dataSize = 12,

        recolor = true
    },

    bloodash = {
        roomTitle = "#F0B85D",
        name = "Blood & Ash",
        description = "Gothic iron, crimson and brass.",

        background = "#201411",
        panel = "#30201B",
        foreground = "#DFC3A3",
        muted = "#A88B75",
        border = "#684336",
        accent = "#C76B4B",
        secondary = "#B49A60",

        button = "#432921",
        buttonActive = "#713A2C",
        input = "#291A16",
        command = "#E3AA76",

        consoleFont = "Lucida Sans Typewriter",
        interfaceFont = "Georgia",
        headingFont = "Old English Text MT",
        headingSize = 24,
        dataFont = "Bitstream Vera Sans Mono",

        consoleSize = 13,
        interfaceSize = 14,
        dataSize = 11,

        recolor = true
    },

    hollow = {
        roomTitle = "#E1CB88",
        name = "Hollow Kingdom",
        description = "Weathered stone and tarnished gold.",

        background = "#20211B",
        panel = "#30312A",
        foreground = "#D0C8AE",
        muted = "#969780",
        border = "#646550",
        accent = "#B2A16C",
        secondary = "#68775A",

        button = "#3A3C31",
        buttonActive = "#5C5941",
        input = "#292B23",
        command = "#D5C58F",

        consoleFont = "Palatino Linotype",
        interfaceFont = "Perpetua Titling MT",
        dataFont = "Lucida Sans Typewriter",

        consoleSize = 14,
        interfaceSize = 12,
        dataSize = 11,

        recolor = true
    },

    vanguard = {
        roomTitle = "#82CFFF",
        name = "Vanguard",
        description = "Modern tactical command interface.",

        background = "#111C26",
        panel = "#202E3A",
        foreground = "#C5D7E6",
        muted = "#8197A9",
        border = "#41596D",
        accent = "#6AADDB",
        secondary = "#DBA449",

        button = "#2A4052",
        buttonActive = "#365E7A",
        input = "#192A38",
        command = "#DBA449",

        consoleFont = "Consolas",
        interfaceFont = "Agency FB",
        dataFont = "Consolas",

        consoleSize = 13,
        interfaceSize = 14,
        dataSize = 12,

        recolor = true
    },

    overdrive = {
        roomTitle = "#A5E63B",
        name = "Overdrive",
        description = "Carbon black and performance green.",

        background = "#131713",
        panel = "#242824",
        foreground = "#DCE3D8",
        muted = "#8C9B88",
        border = "#485344",
        accent = "#A5E63B",
        secondary = "#EF8838",

        button = "#303A2C",
        buttonActive = "#465D2D",
        input = "#1B2319",
        command = "#B8ED69",

        consoleFont = "Cascadia Code",
        interfaceFont = "Bahnschrift SemiBold",
        dataFont = "Cascadia Mono",

        consoleSize = 12,
        interfaceSize = 12,
        dataSize = 11,

        recolor = true
    },

    parchment = {
        roomTitle = "#793C20",
        name = "Ancient Parchment",
        description = "Aged paper, dark ink and bronze.",

        background = "#DBC49A",
        panel = "#DDC79C",
        foreground = "#38291C",
        muted = "#756047",
        border = "#80603C",
        accent = "#704627",
        secondary = "#984C36",

        button = "#C9AE80",
        buttonActive = "#B99A68",
        input = "#C9AE80",
        command = "#85422B",

        consoleFont = "Lucida Sans Typewriter",
        interfaceFont = "Papyrus",
        dataFont = "Lucida Sans Typewriter",

        consoleSize = 13,
        interfaceSize = 13,
        dataSize = 11,

        recolor = true
    }
}

-- =========================================================
-- SHARED SEMANTIC COLORS
-- =========================================================

TM.semantic = {
    health = "#429653",
    stamina = "#C2A44E",
    concentration = "#9872C8",
    spirit = "#548FC8",
    mana = "#447DD4",

    danger = "#E05252",
    warning = "#E6AA45",
    success = "#59B875",

    externalWound = "#D94A4A",
    internalWound = "#A15CD6",
    externalScar = "#D4A24C",
    internalScar = "#5796CF",
    twitching = "#C7B8E8",

    bleeding = "#D94A4A",
    stunned = "#E6AA45",

    mindlocked = "#FFAA41"
}

-- =========================================================
-- COLOR UTILITIES
-- =========================================================

function TM.rgb(hex)

    hex = hex:gsub("#", "")

    return
        tonumber(hex:sub(1, 2), 16),
        tonumber(hex:sub(3, 4), 16),
        tonumber(hex:sub(5, 6), 16)
end

function TM.dechoColor(hex)

    local r, g, b = TM.rgb(hex)

    return string.format(
        "<%d,%d,%d>",
        r, g, b
    )
end

-- =========================================================
-- FONT MANAGEMENT
-- =========================================================

function TM.refreshFonts()
    TM.installedFonts = getAvailableFonts()
end

function TM.resolveFont(font, fallback)

    if font and TM.installedFonts[font] then
        return font
    end

    if fallback and TM.installedFonts[fallback] then
        return fallback
    end

    return "Bitstream Vera Sans Mono"
end

function TM.listFonts()

    TM.refreshFonts()

    local fonts = {}

    for name, available in pairs(TM.installedFonts) do
        if available then
            table.insert(fonts, name)
        end
    end

    table.sort(fonts)

    echo(table.concat(fonts, "\n") .. "\n")
end

-- =========================================================
-- PERSISTENT SETTINGS
-- =========================================================

TM.fontPreview = nil
TM.settings = {
    selectedTheme = TM.defaultTheme,
    fontOverrides = {}
}

function TM.save()

    local ok, err = pcall(
        table.save,
        TM.settingsPath,
        TM.settings
    )

    if not ok then
        cecho(
            "\n<red>[DuskdreamGUI] Theme save failed: " ..
            tostring(err) .. "\n"
        )
        return false
    end

    return true
end

function TM.load()

    local file = io.open(TM.settingsPath, "r")

    if not file then
        return false
    end

    file:close()

    local loaded = {}

    local ok, err = pcall(
        table.load,
        TM.settingsPath,
        loaded
    )

    if not ok then

        cecho(
            "\n<red>[DuskdreamGUI] Theme load failed: " ..
            tostring(err) .. "\n"
        )

        return false
    end

    if TM.themes[loaded.selectedTheme] then
        TM.settings.selectedTheme = loaded.selectedTheme
    end

    if type(loaded.fontOverrides) == "table" then
        TM.settings.fontOverrides = loaded.fontOverrides
    end

    return true
end

-- =========================================================
-- ACTIVE THEME
-- =========================================================

function TM.get()

    local id = TM.currentId or TM.defaultTheme

    return TM.themes[id]
end

function TM.getColor(name)

    local theme = TM.get()

    return theme[name] or TM.semantic[name]
end

TM.fontRoles = {"console", "interface", "heading", "data"}

function TM.getDefaultFonts(id)
    local t = TM.themes[id or TM.currentId or TM.defaultTheme]
    if not t then return nil end
    return {
        console = t.consoleFont, consoleSize = t.consoleSize,
        interface = t.interfaceFont, interfaceSize = t.interfaceSize,
        heading = t.headingFont or t.interfaceFont,
        headingSize = t.headingSize or t.interfaceSize,
        data = t.dataFont, dataSize = t.dataSize
    }
end

function TM.getFonts(id)
    id = id or TM.currentId or TM.defaultTheme
    local defaults = TM.getDefaultFonts(id)
    if not defaults then return nil end
    local overrides = TM.settings.fontOverrides[id] or {}
    if TM.fontPreview and TM.fontPreview.id == id then
        overrides = TM.fontPreview.values
    end
    local result = {}
    for _, role in ipairs(TM.fontRoles) do
        local key = role .. "Size"
        result[role] = TM.resolveFont(overrides[role], defaults[role])
        local size = tonumber(overrides[key])
        result[key] = size and size >= 8 and size <= 32
            and math.floor(size) or defaults[key]
    end
    return result
end

-- =========================================================
-- INCOMING TEXT RECOLORING
-- =========================================================

function TM.stopRecoloring()
    if TM.roomTrigger then
        killTrigger(TM.roomTrigger)
        TM.roomTrigger = nil
    end

    if TM.colorTrigger then
        killTrigger(TM.colorTrigger)
        TM.colorTrigger = nil
    end
end

-- Determine the character count without treating UTF-8
-- continuation bytes as independent characters.

function TM.characterCount(value)

    local count = 0

    for _ in value:gmatch("[^\128-\191]") do
        count = count + 1
    end

    return count
end

function TM.recolorLine()

    local theme = TM.get()

    if not line or line == "" then
        return
    end

    -- Room headers are handled by the separate unanchored regex trigger.

    if not theme.recolor then return end

    local targetR, targetG, targetB =
        TM.rgb(theme.foreground)

    local length = TM.characterCount(line)

    local runStart = nil

    local function applyRun(finish)

        if runStart == nil then
            return
        end

        local runLength = finish - runStart

        if runLength > 0 then

            local selected =
                selectSection(runStart, runLength)

            if selected ~= -1 and selected ~= false then
                setFgColor(targetR, targetG, targetB)
            end
        end

        runStart = nil
    end

    -- Identify contiguous runs of ordinary game text.
    -- Explicitly colored game text is left alone.

    for i = 0, length - 1 do

        local selected = selectSection(i, 1)

        local ordinary = false

        if selected ~= -1 and selected ~= false then

            local r, g, b = getFgColor()

            ordinary =
                r == 192 and
                g == 192 and
                b == 192
        end

        if ordinary then

            if runStart == nil then
                runStart = i
            end

        else

            applyRun(i)

        end
    end

    applyRun(length)

    deselect()
    resetFormat()
end

function TM.startRecoloring()

    TM.stopRecoloring()
    if DRRoomTest then killTrigger(DRRoomTest); DRRoomTest = nil end

    TM.colorTrigger = tempRegexTrigger(
        "^.+$",
        function()
            TM.recolorLine()
        end
    )
    TM.roomTrigger = tempRegexTrigger(
        [=[\[([^\]]+)\]\s*(\(\d+\))]=],
        function()
            local theme = TM.get()
            local title = "[" .. matches[2] .. "]"
            local id = matches[3]
            if selectString(title, 1) ~= -1 then
                setFgColor(TM.rgb(theme.roomTitle))
                setBold(true)
            end
            if selectString(id, 1) ~= -1 then
                setFgColor(TM.rgb(theme.muted))
                setBold(false)
            end
            deselect()
            resetFormat()
        end
    )
end

-- =========================================================
-- REUSABLE STYLING API
-- =========================================================

function TM.panelStyle()

    local t = TM.get()
    local f = TM.getFonts()

    return string.format([[
        background-color: %s;
        color: %s;
        border: 1px solid %s;
        font-family: "%s";
        font-size: %dpt;
    ]],
        t.panel,
        t.foreground,
        t.border,
        f.interface,
        f.interfaceSize
    )
end

function TM.buttonStyle(active)

    local t = TM.get()
    local f = TM.getFonts()

    local background =
        active and t.buttonActive or t.button

    local border =
        active and t.accent or t.border

    return string.format([[
        background-color: %s;
        color: %s;
        border: 1px solid %s;
        border-radius: 4px;
        font-family: "%s";
        font-size: %dpt;
    ]],
        background,
        t.foreground,
        border,
        f.interface,
        f.interfaceSize
    )
end

function TM.headingStyle()

    local t = TM.get()
    local f = TM.getFonts()

    return string.format([[
        background-color: transparent;
        color: %s;
        font-family: "%s";
        font-size: %dpt;
        font-weight: bold;
    ]],
        t.accent,
        f.heading,
        f.headingSize
    )
end

-- =========================================================
-- APPLY MAIN CONSOLE STYLING
-- =========================================================

function TM.applyConsole()

    local t = TM.get()
    local f = TM.getFonts()

    local bgR, bgG, bgB = TM.rgb(t.background)
    local fgR, fgG, fgB = TM.rgb(t.foreground)
    local cmdR, cmdG, cmdB = TM.rgb(t.command)

    setBackgroundColor(bgR, bgG, bgB)
    setBgColor(bgR, bgG, bgB)
    setFgColor(fgR, fgG, fgB)

    setFont(f.console)
    setFontSize(f.consoleSize)

    setCommandForegroundColor(cmdR, cmdG, cmdB)
    setCommandBackgroundColor(bgR, bgG, bgB)

    if TM.currentId == "mudlet" then

        setCmdLineStyleSheet("")

    else

        setCmdLineStyleSheet(
            string.format([[
                background-color: %s;
                color: %s;
                border: 1px solid %s;
                font-family: "%s";
                font-size: %dpt;
            ]],
                t.input,
                t.foreground,
                t.border,
                f.console,
                f.consoleSize
            )
        )

    end

    resetFormat()
end

-- =========================================================
-- APPLY THEME
-- =========================================================

function TM.apply(id, persist)

    if TM.fontPreview and (id ~= TM.fontPreview.id or persist ~= false) then
        return false, "Finish the font preview first"
    end

    if not TM.themes[id] then

        cecho(
            "\n<red>[DuskdreamGUI] Unknown theme: " ..
            tostring(id) .. "\n"
        )

        return false
    end

    TM.stopRecoloring()

    TM.currentId = id

    TM.applyConsole()
    TM.startRecoloring()

    -- Notify all theme-aware windows.

    raiseEvent("DRThemeChanged", id)

    if persist ~= false then

        TM.settings.selectedTheme = id
        TM.save()

    end

    return true
end

-- =========================================================
-- PREVIEW / COMMIT / CANCEL
-- =========================================================

function TM.preview(id)

    return TM.apply(id, false)
end

function TM.commit()

    if TM.fontPreview then return false end

    TM.settings.selectedTheme =
        TM.currentId or TM.defaultTheme

    return TM.save()
end

function TM.cancelPreview()

    return TM.apply(
        TM.settings.selectedTheme,
        false
    )
end

-- =========================================================
-- FONT OVERRIDES
-- =========================================================

-- Validate a complete or partial set before changing any settings.
function TM.validateFonts(values)
    if type(values) ~= "table" then return nil, "Expected font table" end
    TM.refreshFonts()
    local clean = {}
    for _, role in ipairs(TM.fontRoles) do
        local key = role .. "Size"
        local font, size = values[role], values[key]
        if font ~= nil then
            if type(font) ~= "string" or not TM.installedFonts[font] then
                return nil, "Font not installed: " .. tostring(font)
            end
            clean[role] = font
        end
        if size ~= nil then
            size = tonumber(size)
            if not size or size < 8 or size > 32 then
                return nil, "Font size must be 8-32"
            end
            clean[key] = math.floor(size)
        end
    end
    return clean
end

function TM.beginFontPreview(id)
    if TM.fontPreview then return false, "Preview already open" end
    id = id or TM.currentId or TM.defaultTheme
    if not TM.themes[id] then return false, "Unknown theme" end
    TM.fontPreview = {id = id, previousId = TM.currentId,
        values = {}}
    for k, v in pairs(TM.settings.fontOverrides[id] or {}) do
        TM.fontPreview.values[k] = v
    end
    return TM.apply(id, false)
end

function TM.previewFonts(values)
    local p = TM.fontPreview
    if not p then return false, "No active font preview" end
    local clean, err = TM.validateFonts(values)
    if not clean then return false, err end
    for k, v in pairs(clean) do p.values[k] = v end
    return TM.apply(p.id, false)
end

function TM.previewDefaultFonts()
    local p = TM.fontPreview
    if not p then return false end
    p.values = {}
    return TM.apply(p.id, false)
end

function TM.cancelFontPreview()
    local p = TM.fontPreview
    if not p then return false end
    TM.fontPreview = nil
    return TM.apply(p.previousId or TM.settings.selectedTheme, false)
end

function TM.commitFontPreview()
    local p = TM.fontPreview
    if not p then return false end
    local old = TM.settings.fontOverrides[p.id]
    TM.settings.fontOverrides[p.id] = next(p.values) and p.values or nil
    if not TM.save() then
        TM.settings.fontOverrides[p.id] = old
        return false, "Unable to save font settings"
    end
    TM.fontPreview = nil
    return TM.apply(p.id, false)
end

function TM.setFontOverride(role, font, size)
    local valid = false
    for _, name in ipairs(TM.fontRoles) do
        if name == role then valid = true end
    end
    if not valid or TM.fontPreview then return false end
    local id = TM.currentId or TM.defaultTheme
    local clean, err = TM.validateFonts({[role] = font, [role .. "Size"] = size})
    if not clean then return false, err end
    local old = TM.settings.fontOverrides[id]
    local updated = {}
    for k, v in pairs(old or {}) do updated[k] = v end
    for k, v in pairs(clean) do updated[k] = v end
    TM.settings.fontOverrides[id] = updated
    if not TM.save() then
        TM.settings.fontOverrides[id] = old
        return false
    end
    return TM.apply(id, false)
end

function TM.resetFonts()
    if TM.fontPreview then return TM.previewDefaultFonts() end
    local id = TM.currentId or TM.defaultTheme
    local old = TM.settings.fontOverrides[id]
    TM.settings.fontOverrides[id] = nil
    if not TM.save() then
        TM.settings.fontOverrides[id] = old
        return false
    end
    return TM.apply(id, false)
end

-- =========================================================
-- INFORMATION
-- =========================================================

function TM.list()

    echo("\nDuskdreamGUI - Available Themes\n")
    echo("----------------------------------------\n")

    for _, id in ipairs(TM.themeOrder) do

        local t = TM.themes[id]

        local marker =
            id == TM.currentId and "*" or " "

        echo(string.format(
            "%s %-14s %s\n",
            marker,
            id,
            t.name
        ))
    end

    echo("\n")
end

function TM.status()

    local t = TM.get()
    local f = TM.getFonts()

    display({
        version = TM.version,
        activeTheme = TM.currentId,
        savedTheme = TM.settings.selectedTheme,
        themeName = t.name,

        consoleFont = f.console,
        consoleSize = f.consoleSize,

        interfaceFont = f.interface,
        interfaceSize = f.interfaceSize,

        headingFont = f.heading,
        headingSize = f.headingSize,

        dataFont = f.data,
        dataSize = f.dataSize,

        background = t.background,
        foreground = t.foreground,

        recoloring = TM.colorTrigger ~= nil,
        settingsPath = TM.settingsPath
    })
end

-- =========================================================
-- INITIALIZATION
-- =========================================================

TM.load()

TM.apply(
    TM.settings.selectedTheme,
    false
)

cecho(
    "\n<green>[DuskdreamGUI] <white>Theme Manager v" ..
    TM.version .. " loaded.\n"
)
