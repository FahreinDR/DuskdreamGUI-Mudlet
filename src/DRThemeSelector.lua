
-- =========================================================
-- DragonRealms Frontend
-- DRThemeSelector v0.1.0
-- =========================================================

DRThemeSelector = DRThemeSelector or {}

local TS = DRThemeSelector
local TM = DRThemeManager
local WM = DRWindowManager

TS.version = "0.1.0"

-- =========================================================
-- DEPENDENCIES
-- =========================================================

if not TM or not WM then
    error(
        "DRThemeSelector requires DRThemeManager " ..
        "and DRWindowManager."
    )
end

-- =========================================================
-- CLEANUP
-- =========================================================

if TS.themeHandler then
    killAnonymousEventHandler(TS.themeHandler)
    TS.themeHandler = nil
end

if TS.visibilityTimer then
    killTimer(TS.visibilityTimer)
    TS.visibilityTimer = nil
end

if TS.previewActive then
    TM.cancelPreview()
end

if TS.root then
    TS.root:hide()
    TS.root:delete()
    TS.root = nil
end

TS.cards = {}
TS.previewActive = false
TS.isOpen = false
TS.selected = TM.currentId or TM.defaultTheme

-- =========================================================
-- HTML UTILITIES
-- =========================================================

function TS.escape(value)

    local s = tostring(value or "")

    s = s:gsub("&", "&amp;")
    s = s:gsub("<", "&lt;")
    s = s:gsub(">", "&gt;")
    s = s:gsub('"', "&quot;")

    return s
end

-- =========================================================
-- PREVIEW CARD STYLING
-- =========================================================

function TS.styleCard(id)

    local card = TS.cards[id]
    local theme = TM.themes[id]
    local fonts = TM.getFonts(id)

    if not card then
        return
    end

    local selected = TS.selected == id

    local borderColor =
        selected and theme.accent or theme.border

    local borderWidth =
        selected and 3 or 1

    card.background:setStyleSheet(
        string.format([[
            background-color: %s;
            border: %dpx solid %s;
            border-radius: 6px;
        ]],
            theme.background,
            borderWidth,
            borderColor
        )
    )

    -- Theme name

    local title = theme.name

    if selected then
        title = title .. "  [Selected]"
    end

    card.title:setStyleSheet(
        string.format([[
            background-color: transparent;
            font-family: "%s";
            font-size: 11pt;
        ]],
            fonts.interface
        )
    )

    card.title:echo(
        string.format(
            '<span style="color:%s;">' ..
            '<b>%s</b></span>',
            theme.accent,
            TS.escape(title)
        )
    )

    -- Miniature sidebar

    card.sidebar:setStyleSheet(
        string.format([[
            background-color: %s;
            border: 1px solid %s;
            border-radius: 3px;
        ]],
            theme.panel,
            theme.border
        )
    )

    -- Miniature vital gauges

    local gaugeColors = {
        TM.semantic.health,
        TM.semantic.stamina,
        TM.semantic.concentration,
        TM.semantic.spirit
    }

    for i, gauge in ipairs(card.gauges) do

        gauge:setStyleSheet(
            string.format([[
                background-color: %s;
                border-radius: 2px;
            ]],
                gaugeColors[i]
            )
        )
    end

    -- Miniature sidebar button

    card.miniButton:setStyleSheet(
        string.format([[
            background-color: %s;
            border: 1px solid %s;
            border-radius: 2px;
        ]],
            theme.button,
            theme.border
        )
    )

    -- Miniature console

    card.console:setStyleSheet(
        string.format([[
            background-color: %s;
            font-family: "%s";
            font-size: 8pt;
        ]],
            theme.background,
            fonts.console
        )
    )

    card.console:echo(
        string.format(
            '<span style="color:%s;">' ..
            '[The Crossing]<br>' ..
            'A shadow moves nearby.<br>' ..
            'Obvious paths: north.<br>' ..
            '</span>' ..
            '<span style="color:%s;">' ..
            '&gt; look</span>',

            theme.foreground,
            theme.command
        )
    )

    -- Miniature command input

    card.input:setStyleSheet(
        string.format([[
            background-color: %s;
            border: 1px solid %s;
            border-radius: 2px;
        ]],
            theme.input,
            theme.border
        )
    )
end

-- =========================================================
-- SELECTOR STYLING
-- =========================================================

function TS.refresh()

    if not TS.root then
        return
    end

    local theme = TM.get()
    local fonts = TM.getFonts()

    TS.background:setStyleSheet(
        TM.panelStyle()
    )

    TS.heading:setStyleSheet(
        TM.headingStyle()
    )

    TS.heading:echo(
        string.format(
            '<span style="color:%s;">' ..
            '<b>THEME SELECTION</b></span>',
            theme.accent
        )
    )

    TS.subtitle:setStyleSheet(
        string.format([[
            background-color: transparent;
            font-family: "%s";
            font-size: 10pt;
        ]],
            fonts.interface
        )
    )

    TS.subtitle:echo(
        string.format(
            '<span style="color:%s;">' ..
            'Select a theme to preview its appearance.' ..
            '</span>',
            theme.muted
        )
    )

    TS.applyButton:setStyleSheet(
        TM.buttonStyle(true)
    )

    TS.cancelButton:setStyleSheet(
        TM.buttonStyle(false)
    )

    TS.applyButton:echo(
        string.format(
            '<center><span style="color:%s;">' ..
            '<b>Apply Theme</b></span></center>',
            theme.foreground
        )
    )

    TS.cancelButton:echo(
        string.format(
            '<center><span style="color:%s;">' ..
            'Cancel</span></center>',
            theme.foreground
        )
    )

    local selectedTheme =
        TM.themes[TS.selected]

    local savedTheme =
        TM.themes[TM.settings.selectedTheme]

    TS.status:setStyleSheet(
        string.format([[
            background-color: transparent;
            font-family: "%s";
            font-size: 10pt;
        ]],
            fonts.interface
        )
    )

    TS.status:echo(
        string.format(
            '<span style="color:%s;">' ..
            'Preview: <b>%s</b><br>' ..
            'Saved theme: %s</span>',

            theme.foreground,

            TS.escape(
                selectedTheme and
                selectedTheme.name or "Unknown"
            ),

            TS.escape(
                savedTheme and
                savedTheme.name or "Unknown"
            )
        )
    )

    for _, id in ipairs(TM.themeOrder) do
        TS.styleCard(id)
    end
end

-- =========================================================
-- PREVIEW / APPLY / CANCEL
-- =========================================================

function TS.select(id)

    if not TM.themes[id] then
        return
    end

    TS.selected = id
    TS.previewActive = true

    TM.preview(id)

    TS.refresh()
end

function TS.close()

    TS.isOpen = false

    WM.hide("themes")
end

function TS.apply()

    if not TM.commit() then

        cecho(
            "\n<red>[DuskdreamGUI] " ..
            "Unable to save theme preferences.\n"
        )

        return
    end

    TS.previewActive = false

    TS.close()
end

function TS.cancel()

    TS.previewActive = false

    TM.cancelPreview()

    TS.selected =
        TM.settings.selectedTheme

    TS.close()
end

function TS.show()

    if not TS.root then
        TS.build()
    end

    TS.selected =
        TM.currentId or TM.defaultTheme

    TS.previewActive = false
    TS.isOpen = true

    TS.refresh()

    WM.show("themes")

    local entry = WM.get("themes")

    if entry then
        entry.container:raise()
    end
end

function TS.toggle()

    local entry = WM.get("themes")

    if entry and not entry.container.hidden then
        TS.cancel()
    else
        TS.show()
    end
end

-- =========================================================
-- BUILD A SINGLE THEME CARD
-- =========================================================

function TS.buildCard(id, index)

    local column = (index - 1) % 2
    local row = math.floor((index - 1) / 2)

    local prefix = "DRThemeCard_" .. id

    local card = {}

    card.container = Geyser.Container:new({
        name = prefix,
        x = column == 0 and "1%" or "51%",
        y = tostring(row * 20) .. "%",
        width = "48%",
        height = "19%"
    }, TS.grid)

    card.background = Geyser.Label:new({
        name = prefix .. "_Background",
        x = 0,
        y = 0,
        width = "100%",
        height = "100%"
    }, card.container)

    card.title = Geyser.Label:new({
        name = prefix .. "_Title",
        x = "4%",
        y = "3%",
        width = "92%",
        height = "25%"
    }, card.container)

    card.sidebar = Geyser.Label:new({
        name = prefix .. "_Sidebar",
        x = "4%",
        y = "30%",
        width = "23%",
        height = "62%"
    }, card.container)

    card.gauges = {}

    for i = 1, 4 do

        card.gauges[i] = Geyser.Label:new({
            name = prefix .. "_Gauge_" .. i,
            x = "7%",
            y = tostring(35 + (i - 1) * 9) .. "%",
            width = "17%",
            height = "5%"
        }, card.container)

    end

    card.miniButton = Geyser.Label:new({
        name = prefix .. "_Button",
        x = "7%",
        y = "77%",
        width = "17%",
        height = "8%"
    }, card.container)

    card.console = Geyser.Label:new({
        name = prefix .. "_Console",
        x = "30%",
        y = "30%",
        width = "66%",
        height = "49%"
    }, card.container)

    card.input = Geyser.Label:new({
        name = prefix .. "_Input",
        x = "30%",
        y = "81%",
        width = "66%",
        height = "11%"
    }, card.container)

    -- Transparent click surface above the preview.
    -- Makes the entire card clickable.

    card.clickSurface = Geyser.Label:new({
        name = prefix .. "_Click",
        x = 0,
        y = 0,
        width = "100%",
        height = "100%"
    }, card.container)

    card.clickSurface:setStyleSheet(
        "background-color: transparent;"
    )

    card.clickSurface:setClickCallback(
        "DRThemeSelector.select",
        id
    )

    card.clickSurface:raise()

    TS.cards[id] = card

    TS.styleCard(id)
end

-- =========================================================
-- BUILD SELECTOR WINDOW
-- =========================================================

function TS.build()

    local entry = WM.create("themes", {
        title = "Theme Selection",
        x = 350,
        y = 80,
        width = 720,
        height = 760,
        visible = false
    })

    TS.window = entry.container

    TS.root = Geyser.Container:new({
        name = "DRThemeSelectorRoot",
        x = 0,
        y = 0,
        width = "100%",
        height = "100%"
    }, entry.content)

    TS.background = Geyser.Label:new({
        name = "DRThemeSelectorBackground",
        x = 0,
        y = 0,
        width = "100%",
        height = "100%"
    }, TS.root)

    TS.heading = Geyser.Label:new({
        name = "DRThemeSelectorHeading",
        x = "3%",
        y = "1%",
        width = "94%",
        height = "4%"
    }, TS.root)

    TS.subtitle = Geyser.Label:new({
        name = "DRThemeSelectorSubtitle",
        x = "3%",
        y = "5%",
        width = "94%",
        height = "4%"
    }, TS.root)

    -- Responsive two-column preview grid

    TS.grid = Geyser.Container:new({
        name = "DRThemeSelectorGrid",
        x = "2%",
        y = "10%",
        width = "96%",
        height = "77%"
    }, TS.root)

    for i, id in ipairs(TM.themeOrder) do
        TS.buildCard(id, i)
    end

    -- Current selection and saved theme

    TS.status = Geyser.Label:new({
        name = "DRThemeSelectorStatus",
        x = "3%",
        y = "88%",
        width = "50%",
        height = "10%"
    }, TS.root)

    -- Cancel button

    TS.cancelButton = Geyser.Label:new({
        name = "DRThemeSelectorCancel",
        x = "55%",
        y = "91%",
        width = "19%",
        height = "6%"
    }, TS.root)

    TS.cancelButton:setClickCallback(
        "DRThemeSelector.cancel"
    )

    -- Apply button

    TS.applyButton = Geyser.Label:new({
        name = "DRThemeSelectorApply",
        x = "76%",
        y = "91%",
        width = "21%",
        height = "6%"
    }, TS.root)

    TS.applyButton:setClickCallback(
        "DRThemeSelector.apply"
    )

    TS.refresh()

    WM.hide("themes")
end

-- =========================================================
-- THEME CHANGE EVENT
-- =========================================================

function TS.onThemeChanged()

    TS.selected =
        TM.currentId or TM.defaultTheme

    TS.refresh()
end

TS.themeHandler = registerAnonymousEventHandler(
    "DRThemeChanged",
    "DRThemeSelector.onThemeChanged"
)

-- =========================================================
-- NATIVE WINDOW CLOSE DETECTION
-- =========================================================

-- The native Adjustable.Container X button can hide
-- the window without calling our Cancel function.
-- Detect that and restore the saved theme.

function TS.watchVisibility()

    local entry = WM.get("themes")

    if TS.isOpen and entry then

        if entry.container.hidden then

            TS.isOpen = false

            if TS.previewActive then

                TS.previewActive = false

                TM.cancelPreview()

                TS.selected =
                    TM.settings.selectedTheme

            end
        end
    end

    TS.visibilityTimer = tempTimer(
        0.25,
        function()
            TS.watchVisibility()
        end
    )
end

-- =========================================================
-- INITIALIZATION
-- =========================================================

TS.build()
TS.watchVisibility()

cecho(
    "\n<green>[DuskdreamGUI] " ..
    "<white>Theme Selector v" ..
    TS.version .. " loaded.\n"
)
