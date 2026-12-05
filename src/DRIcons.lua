-- =========================================================
-- DragonRealms Frontend
-- DRIcons v0.1.0
-- Theme-colored SVG artwork
--
-- Every graphic is an SVG template with color placeholders
-- such as {accent} or {externalWound}. For the active theme
-- the placeholders are filled from DRThemeManager and the
-- files are written to:
--   <profile>/DuskdreamGUI_data/icons/v<artVersion>/<themeId>/
--
-- Each theme gets its own folder so Qt never shows a cached
-- image from a different theme.
--
-- Load order: DuskdreamGUI group, directly after DRThemeManager.
-- =========================================================

DRIcons = DRIcons or {}

local IC = DRIcons

IC.version = "0.1.0"
IC.artVersion = 1
IC.generated = {}

-- =========================================================
-- DEPENDENCIES
-- =========================================================

if not DRThemeManager then
    cecho(
        "\n<red>[DuskdreamGUI] DRIcons skipped: " ..
        "<white>move DRThemeManager above DRIcons in the Scripts editor.\n"
    )
    return
end

local TM = DRThemeManager

-- =========================================================
-- PATHS
-- =========================================================

IC.root = getMudletHomeDir():gsub("\\", "/") ..
    "/DuskdreamGUI_data/icons/v" .. IC.artVersion

local function mkdirs(path)

    local current = path:sub(1, 1) == "/" and "/" or ""

    for part in path:gmatch("[^/]+") do

        if current == "" or current == "/" then
            current = current .. part
        else
            current = current .. "/" .. part
        end

        -- Skip bare drive letters such as "C:".
        if not part:match("^%a:$") then
            lfs.mkdir(current)
        end
    end
end

function IC.themeDir(themeId)
    return IC.root .. "/" ..
        tostring(themeId or TM.currentId or TM.defaultTheme)
end

function IC.path(name)
    return IC.themeDir() .. "/" .. name .. ".svg"
end

-- =========================================================
-- PALETTE
-- =========================================================

function IC.palette(themeId)

    local theme = TM.themes[themeId] or TM.get()
    local p = {}

    for key, value in pairs(TM.semantic or {}) do
        p[key] = value
    end

    for key, value in pairs(theme) do
        if type(value) == "string" and value:match("^#%x%x%x%x%x%x$") then
            p[key] = value
        end
    end

    return p
end

local function fill(template, p)
    return (template:gsub("{(%w+)}", function(key)
        return p[key] or "#FF00FF"
    end))
end

-- pw/ph: pixel size the SVG is rasterized at (2x display size)
-- vw/vh: drawing coordinates

local function svg(pw, ph, vw, vh, body)
    return string.format(
        '<svg xmlns="http://www.w3.org/2000/svg" ' ..
        'width="%d" height="%d" viewBox="0 0 %d %d">%s</svg>',
        pw, ph, vw, vh, body
    )
end

-- =========================================================
-- TEMPLATES
-- =========================================================

IC.templates = {}

local T = IC.templates

-- ---------- Compass ----------

local ARROW = "M12 2 L20 13 L15 13 L15 21 L9 21 L9 13 L4 13 Z"

IC.compassAngles = {
    n = 0, ne = 45, e = 90, se = 135,
    s = 180, sw = 225, w = 270, nw = 315
}

local ARROW_ON = '<g transform="rotate(%d 12 12)">' ..
    '<path d="' .. ARROW .. '" fill="{accent}" stroke="{foreground}" ' ..
    'stroke-width="0.8" stroke-linejoin="round"/></g>'

local ARROW_OFF = '<g transform="rotate(%d 12 12)">' ..
    '<path d="' .. ARROW .. '" fill="{border}" fill-opacity="0.35" ' ..
    'stroke="{border}" stroke-opacity="0.7" stroke-width="0.8" ' ..
    'stroke-linejoin="round"/></g>'

for dir, deg in pairs(IC.compassAngles) do
    T["arrow_" .. dir .. "_on"] = svg(44, 44, 24, 24, string.format(ARROW_ON, deg))
    T["arrow_" .. dir .. "_off"] = svg(44, 44, 24, 24, string.format(ARROW_OFF, deg))
end

local UP = '<path d="M12 3 L21 15 L3 15 Z" %s/>' ..
    '<rect x="5" y="18" width="14" height="3" rx="1" %s/>'

local DOWN = '<path d="M12 21 L21 9 L3 9 Z" %s/>' ..
    '<rect x="5" y="3" width="14" height="3" rx="1" %s/>'

local OUT = '<rect x="3" y="3" width="10" height="18" rx="1" fill="none" ' ..
    'stroke-width="2" %s/>' ..
    '<path d="M9 12 H21 M17 8 L21 12 L17 16" fill="none" stroke-width="2.4" ' ..
    'stroke-linecap="round" stroke-linejoin="round" %s/>'

local ON_FILL = 'fill="{accent}" stroke="{foreground}" stroke-width="0.6"'
local OFF_FILL = 'fill="{border}" fill-opacity="0.35" stroke="{border}" stroke-width="0.6"'
local ON_LINE = 'stroke="{accent}"'
local OFF_LINE = 'stroke="{border}" stroke-opacity="0.7"'

T.up_on = svg(44, 44, 24, 24, string.format(UP, ON_FILL, ON_FILL))
T.up_off = svg(44, 44, 24, 24, string.format(UP, OFF_FILL, OFF_FILL))
T.down_on = svg(44, 44, 24, 24, string.format(DOWN, ON_FILL, ON_FILL))
T.down_off = svg(44, 44, 24, 24, string.format(DOWN, OFF_FILL, OFF_FILL))
T.out_on = svg(44, 44, 24, 24, string.format(OUT, ON_LINE, ON_LINE))
T.out_off = svg(44, 44, 24, 24, string.format(OUT, OFF_LINE, OFF_LINE))

T.rose = svg(68, 68, 24, 24,
    '<circle cx="12" cy="12" r="10.5" fill="none" stroke="{border}" stroke-width="1"/>' ..
    '<path d="M12 3 L13.8 10.2 L21 12 L13.8 13.8 L12 21 L10.2 13.8 L3 12 L10.2 10.2 Z" ' ..
    'fill="{muted}" fill-opacity="0.5"/>' ..
    '<circle cx="12" cy="12" r="1.8" fill="{accent}"/>'
)

-- ---------- Posture figures (40 x 60) ----------

local FIGURE = '<g fill="none" stroke="{accent}" stroke-width="3.2" ' ..
    'stroke-linecap="round" stroke-linejoin="round">%s</g>'

local HEAD = '<circle cx="%d" cy="%d" r="5" fill="{accent}" stroke="none"/>'

T.posture_standing = svg(80, 120, 40, 60, string.format(FIGURE,
    string.format(HEAD, 20, 8) ..
    '<path d="M20 15 V35 M20 19 L11 29 M20 19 L29 29 M20 35 L13 56 M20 35 L27 56"/>'
))

T.posture_sitting = svg(80, 120, 40, 60, string.format(FIGURE,
    string.format(HEAD, 14, 18) ..
    '<path d="M14 25 V43 M14 29 L23 37 M14 43 H30 V57"/>' ..
    '<path d="M6 58 H36" stroke="{border}" stroke-width="2"/>'
))

T.posture_kneeling = svg(80, 120, 40, 60, string.format(FIGURE,
    string.format(HEAD, 18, 12) ..
    '<path d="M18 19 V38 M18 23 L27 31 M18 38 L29 41 L29 57 M18 38 L15 56 L5 56"/>' ..
    '<path d="M2 58 H38" stroke="{border}" stroke-width="2"/>'
))

T.posture_prone = svg(80, 120, 40, 60, string.format(FIGURE,
    string.format(HEAD, 6, 49) ..
    '<path d="M12 50 H29 M16 50 L21 44 M29 50 L38 47 M29 50 L38 54"/>' ..
    '<path d="M1 58 H39" stroke="{border}" stroke-width="2"/>'
))

T.posture_unknown = svg(80, 120, 40, 60,
    '<g opacity="0.35">' .. string.format(FIGURE,
        string.format(HEAD, 20, 8) ..
        '<path d="M20 15 V35 M20 19 L11 29 M20 19 L29 29 M20 35 L13 56 M20 35 L27 56"/>'
    ) .. '</g>'
)

-- ---------- Conditions (24 x 24) ----------

T.cond_bleeding = svg(48, 48, 24, 24,
    '<path d="M12 2.5 C12 2.5 5 10.5 5 15 A7 7 0 0 0 19 15 C19 10.5 12 2.5 12 2.5 Z" ' ..
    'fill="{bleeding}"/>' ..
    '<path d="M8.8 15.2 A3.2 3.2 0 0 0 12 18.4" fill="none" stroke="#FFFFFF" ' ..
    'stroke-opacity="0.45" stroke-width="1.4" stroke-linecap="round"/>'
)

T.cond_stunned = svg(48, 48, 24, 24,
    '<ellipse cx="12" cy="15" rx="9.5" ry="3.6" fill="none" stroke="{stunned}" ' ..
    'stroke-width="1.4"/>' ..
    '<path d="M7 2.5 L8.1 5.9 L11.5 7 L8.1 8.1 L7 11.5 L5.9 8.1 L2.5 7 L5.9 5.9 Z" ' ..
    'fill="{stunned}"/>' ..
    '<path d="M17 6 L17.9 8.6 L20.5 9.5 L17.9 10.4 L17 13 L16.1 10.4 L13.5 9.5 ' ..
    'L16.1 8.6 Z" fill="{stunned}"/>'
)

T.cond_webbed = svg(48, 48, 24, 24,
    '<g fill="none" stroke="{warning}" stroke-width="1.2" stroke-linecap="round" ' ..
    'stroke-linejoin="round">' ..
    '<path d="M12 2 V22 M2 12 H22 M4.9 4.9 L19.1 19.1 M19.1 4.9 L4.9 19.1"/>' ..
    '<path d="M12 5 L17 7 L19 12 L17 17 L12 19 L7 17 L5 12 L7 7 Z"/>' ..
    '<path d="M12 8.6 L14.4 9.6 L15.4 12 L14.4 14.4 L12 15.4 L9.6 14.4 L8.6 12 ' ..
    'L9.6 9.6 Z"/></g>'
)

T.cond_dead = svg(48, 48, 24, 24,
    '<path d="M6 21 V10 A6 6 0 0 1 18 10 V21 Z" fill="{danger}"/>' ..
    '<path d="M12 8 V17 M9 11 H15" stroke="{panel}" stroke-width="2" ' ..
    'stroke-linecap="round"/>' ..
    '<rect x="3" y="20.5" width="18" height="2" rx="1" fill="{danger}"/>'
)

T.cond_hidden = svg(48, 48, 24, 24,
    '<path d="M2 12 C5 6.5 19 6.5 22 12 C19 17.5 5 17.5 2 12 Z" fill="none" ' ..
    'stroke="{accent}" stroke-width="1.6"/>' ..
    '<circle cx="12" cy="12" r="3" fill="{accent}"/>' ..
    '<path d="M4 20 L20 4" stroke="{accent}" stroke-width="2" stroke-linecap="round"/>'
)

T.cond_invisible = svg(48, 48, 24, 24,
    '<path d="M2 12 C5 6.5 19 6.5 22 12 C19 17.5 5 17.5 2 12 Z" fill="none" ' ..
    'stroke="{secondary}" stroke-width="1.6" stroke-dasharray="2.2 1.8"/>' ..
    '<circle cx="12" cy="12" r="3" fill="none" stroke="{secondary}" ' ..
    'stroke-width="1.4" stroke-dasharray="1.6 1.4"/>'
)

T.cond_joined = svg(48, 48, 24, 24,
    '<circle cx="9" cy="12" r="5.5" fill="none" stroke="{success}" stroke-width="2"/>' ..
    '<circle cx="15" cy="12" r="5.5" fill="none" stroke="{success}" stroke-width="2"/>'
)

-- ---------- Hands (24 x 24) ----------

local HAND = 'M8.5 21 C6.5 19.5 4.5 16.5 3.5 14 C3 12.8 4.4 11.9 5.3 12.8 ' ..
    'L7.5 15 V5.5 C7.5 4.3 9.5 4.3 9.5 5.5 V11 V3.5 C9.5 2.3 11.5 2.3 11.5 3.5 ' ..
    'V11 V4 C11.5 2.8 13.5 2.8 13.5 4 V11 V5.5 C13.5 4.3 15.5 4.3 15.5 5.5 ' ..
    'V15 C15.5 18.5 14 21 11.5 21 Z'

local HAND_STYLE = 'fill="{accent}" fill-opacity="0.25" stroke="{accent}" ' ..
    'stroke-width="1.3" stroke-linejoin="round"'

T.hand_right = svg(36, 36, 24, 24,
    '<path transform="translate(2.5 0)" d="' .. HAND .. '" ' .. HAND_STYLE .. '/>'
)

T.hand_left = svg(36, 36, 24, 24,
    '<path transform="translate(21.5 0) scale(-1 1)" d="' .. HAND .. '" ' ..
    HAND_STYLE .. '/>'
)

T.hand_spell = svg(36, 36, 24, 24,
    '<path d="M12 2 L13.8 9.2 L21 12 L13.8 14.8 L12 22 L10.2 14.8 L3 12 ' ..
    'L10.2 9.2 Z" fill="{mana}" fill-opacity="0.9"/>' ..
    '<circle cx="19" cy="5" r="1.4" fill="{mana}"/>' ..
    '<circle cx="5" cy="19" r="1" fill="{mana}"/>'
)

-- ---------- Injury doll (100 x 200) ----------
-- Front view: the character's right side is on the viewer's left.

T.doll = svg(200, 400, 100, 200,
    '<g fill="{border}" fill-opacity="0.85">' ..
        '<circle cx="50" cy="17" r="11"/>' ..
        '<rect x="45" y="26" width="10" height="10" rx="2"/>' ..
        '<path d="M31 38 Q50 33 69 38 L67 70 Q66 88 64 98 L36 98 Q34 88 33 70 Z"/>' ..
        '<circle cx="17" cy="103" r="5"/>' ..
        '<circle cx="83" cy="103" r="5"/>' ..
        '<ellipse cx="35" cy="190" rx="7" ry="4"/>' ..
        '<ellipse cx="65" cy="190" rx="7" ry="4"/>' ..
    '</g>' ..
    '<g fill="none" stroke="{border}" stroke-opacity="0.85" ' ..
    'stroke-linecap="round" stroke-linejoin="round">' ..
        '<path d="M31 41 Q23 52 21 70 L18 96" stroke-width="8"/>' ..
        '<path d="M69 41 Q77 52 79 70 L82 96" stroke-width="8"/>' ..
        '<path d="M42 97 L40 146 L37 185" stroke-width="10"/>' ..
        '<path d="M58 97 L60 146 L63 185" stroke-width="10"/>' ..
    '</g>' ..
    '<g fill="none" stroke="{border}" stroke-width="1" stroke-dasharray="2 2">' ..
        '<circle cx="8" cy="128" r="7"/>' ..
        '<circle cx="92" cy="128" r="7"/>' ..
    '</g>' ..
    '<g font-family="sans-serif" font-size="9" fill="{muted}" text-anchor="middle">' ..
        '<text x="6" y="10">R</text>' ..
        '<text x="94" y="10">L</text>' ..
        '<text x="8" y="146">B</text>' ..
        '<text x="92" y="146">N</text>' ..
    '</g>'
)

-- =========================================================
-- GENERATION
-- =========================================================

function IC.generate(themeId)

    themeId = themeId or TM.currentId or TM.defaultTheme

    local dir = IC.themeDir(themeId)
    local p = IC.palette(themeId)

    mkdirs(dir)

    local written, failed = 0, 0

    for name, template in pairs(T) do

        local file = io.open(dir .. "/" .. name .. ".svg", "w")

        if file then
            file:write(fill(template, p))
            file:close()
            written = written + 1
        else
            failed = failed + 1
        end
    end

    if failed > 0 then
        cecho(string.format(
            "\n<red>[DuskdreamGUI] DRIcons could not write %d file(s) to %s\n",
            failed, dir
        ))
    end

    IC.generated[themeId] = true

    return written, failed
end

-- Generate once per theme per session. Callers use this
-- before reading IC.path(), so handler order never matters.

function IC.ensure(themeId)

    themeId = themeId or TM.currentId or TM.defaultTheme

    if not IC.generated[themeId] then
        IC.generate(themeId)
    end
end

-- Regenerates every file for the active theme. Use after
-- editing a theme's colors:  lua DRIcons.refresh()
-- If Mudlet keeps showing the old colors (Qt caches images by
-- path), raise IC.artVersion above by one instead.

function IC.refresh()
    IC.generated = {}
    IC.generate()
    raiseEvent("DRThemeChanged", TM.currentId)
end

-- =========================================================
-- INITIALIZE
-- =========================================================

IC.ensure()

cecho(
    "\n<green>[DuskdreamGUI] <white>Icons v" ..
    IC.version .. " loaded.\n"
)
