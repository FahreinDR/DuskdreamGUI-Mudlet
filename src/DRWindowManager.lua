
-- =========================================================
-- DragonRealms Frontend
-- DRWindowManager v0.2.0
-- Theme-aware floating window management
-- =========================================================

DRWindowManager = DRWindowManager or {}

local WM = DRWindowManager
local TM = DRThemeManager

WM.version = "0.2.0"
WM.windows = WM.windows or {}

-- =========================================================
-- DEPENDENCIES
-- =========================================================

if not TM then
    error("DRThemeManager must load before DRWindowManager.")
end

-- =========================================================
-- CLEANUP
-- =========================================================

if WM.themeHandler then
    killAnonymousEventHandler(WM.themeHandler)
    WM.themeHandler = nil
end

-- =========================================================
-- HTML UTILITIES
-- =========================================================

function WM.escape(value)

    local s = tostring(value or "")

    s = s:gsub("&", "&amp;")
    s = s:gsub("<", "&lt;")
    s = s:gsub(">", "&gt;")
    s = s:gsub('"', "&quot;")

    return s
end

-- =========================================================
-- THEME STYLING
-- =========================================================

function WM.getStyles()

    local t = TM.get()
    local f = TM.getFonts()

    return {

        frame = string.format([[
            background-color: %s;
            border: 1px solid %s;
            qproperty-alignment: 'AlignLeft | AlignTop';
            font-family: "%s";
        ]],
            t.panel,
            t.accent,
            f.interface
        ),

        button = string.format([[
            background-color: %s;
            color: %s;
            border: 1px solid %s;
        ]],
            t.button,
            t.foreground,
            t.border
        ),

        titleColor = t.accent,

        background = t.panel,

        foreground = t.foreground,

        border = t.border,

        accent = t.accent
    }
end

-- =========================================================
-- APPLY THEME TO INDIVIDUAL WINDOW
-- =========================================================

function WM.applyWindowTheme(id)

    local entry = WM.windows[id]

    if not entry or not entry.container then
        return false
    end

    local w = entry.container
    local styles = WM.getStyles()

    -- Update stored native properties.
    -- These are reused during lock/unlock operations.

    w.adjLabelstyle = styles.frame
    w.buttonstyle = styles.button
    w.titleTxtColor = styles.titleColor

    -- Update the visible window frame.

    if w.adjLabel then

        w.adjLabel:setStyleSheet(
            w.adjLabelstyle
        )

        w.adjLabel:echo(
            string.format(
                '<span style="color:%s;">%s</span>',
                styles.titleColor,
                WM.escape(
                    w.titleText or entry.title or id
                )
            )
        )
    end

    -- Native close button.

    if w.exitLabel then

        w.exitLabel:setStyleSheet(
            w.buttonstyle
        )

    end

    -- Native minimize button.

    if w.minimizeLabel then

        w.minimizeLabel:setStyleSheet(
            w.buttonstyle
        )

    end

    -- Theme-aware test window.

    if entry.testLabel then

        entry.testLabel:setStyleSheet(
            TM.panelStyle()
        )

        entry.testLabel:echo(
            string.format([[
                <center>
                <span style="color:%s;">
                <h2>DRWindowManager</h2>
                Version %s<br><br>
                Floating Window Test<br><br>
                Drag this window.<br>
                Resize this window.<br>
                Test its native controls.
                </span>
                </center>
            ]],
                styles.foreground,
                WM.version
            )
        )
    end

    return true
end

-- =========================================================
-- APPLY THEME TO ALL WINDOWS
-- =========================================================

function WM.applyTheme()

    local styles = WM.getStyles()

    -- Maintain compatibility with existing scripts
    -- that reference WM.colors.

    WM.colors = {
        background = styles.background,
        foreground = styles.foreground,
        border = styles.border,
        accent = styles.accent
    }

    for id, entry in pairs(WM.windows) do

        local ok, err = pcall(
            WM.applyWindowTheme,
            id
        )

        if not ok then

            cecho(
                "\n<red>[DuskdreamGUI] " ..
                "Window theme error (" ..
                tostring(id) .. "): " ..
                tostring(err) .. "\n"
            )

        end
    end
end

-- =========================================================
-- CREATE WINDOW
-- =========================================================

function WM.create(id, options)

    options = options or {}

    -- Preserve existing registered windows.

    if WM.windows[id] then
        WM.applyWindowTheme(id)
        return WM.windows[id]
    end

    local styles = WM.getStyles()

    local window = Adjustable.Container:new({

        name = "DRWindow_" .. id,

        x = options.x or 250,
        y = options.y or 100,

        width = options.width or 350,
        height = options.height or 300,

        titleText = options.title or id,
        titleTxtColor = styles.titleColor,

        adjLabelstyle = styles.frame,
        buttonstyle = styles.button,

        autoSave = true,
        autoLoad = true,
        raiseOnClick = true
    })

    -- Shared content container.

    local content = Geyser.Container:new({

        name = "DRContent_" .. id,

        x = 0,
        y = 0,

        width = "100%",
        height = "100%"

    }, window)

    local entry = {

        id = id,

        title = options.title or id,

        container = window,
        content = content,

        visible = false,
        locked = false,

        options = options
    }

    WM.windows[id] = entry

    WM.applyWindowTheme(id)

    if options.visible == true then
        WM.show(id)
    else
        WM.hide(id)
    end

    return entry
end

-- =========================================================
-- WINDOW ACCESS
-- =========================================================

function WM.get(id)

    return WM.windows[id]

end

function WM.isVisible(id)

    local entry = WM.get(id)

    if not entry then
        return false
    end

    return not entry.container.hidden
end

-- =========================================================
-- SHOW / HIDE / TOGGLE
-- =========================================================

function WM.show(id)

    local entry = WM.get(id)

    if not entry then
        return false
    end

    entry.container:show()
    entry.container:raise()

    entry.visible = true

    WM.applyWindowTheme(id)

    return true
end

function WM.hide(id)

    local entry = WM.get(id)

    if not entry then
        return false
    end

    entry.container:hide()

    entry.visible = false

    return true
end

function WM.toggle(id)

    local entry = WM.get(id)

    if not entry then
        return false
    end

    if entry.container.hidden then
        return WM.show(id)
    end

    return WM.hide(id)
end

-- =========================================================
-- WINDOW POSITION
-- =========================================================

function WM.move(id, x, y)

    local entry = WM.get(id)

    if not entry then
        return false
    end

    entry.container:move(x, y)

    return true
end

-- =========================================================
-- WINDOW DIMENSIONS
-- =========================================================

function WM.resize(id, width, height)

    local entry = WM.get(id)

    if not entry then
        return false
    end

    entry.container:resize(width, height)

    return true
end

-- =========================================================
-- RESET WINDOW GEOMETRY
-- =========================================================

function WM.reset(id)

    local entry = WM.get(id)

    if not entry then
        return false
    end

    local options = entry.options or {}

    WM.move(
        id,
        options.x or 250,
        options.y or 100
    )

    WM.resize(
        id,
        options.width or 350,
        options.height or 300
    )

    return true
end

-- =========================================================
-- WINDOW TITLES
-- =========================================================

function WM.setTitle(id, title)

    local entry = WM.get(id)

    if not entry then
        return false
    end

    entry.title = tostring(title)

    entry.container.titleText = entry.title

    WM.applyWindowTheme(id)

    return true
end

-- =========================================================
-- WINDOW INFORMATION
-- =========================================================

function WM.list()

    local t = TM.get()

    decho(
        "\n" ..
        TM.dechoColor(t.accent) ..
        "DRWindowManager - Registered Windows\n"
    )

    decho(
        TM.dechoColor(t.muted) ..
        "----------------------------------------\n"
    )

    local ids = {}

    for id in pairs(WM.windows) do
        table.insert(ids, id)
    end

    table.sort(ids)

    for _, id in ipairs(ids) do

        local entry = WM.windows[id]

        local state =
            entry.container.hidden
            and "Hidden"
            or "Visible"

        local lockState =
            entry.container.locked
            and "Locked"
            or "Unlocked"

        decho(
            string.format(
                "%s%-15s %s%-10s %s\n",

                TM.dechoColor(t.foreground),

                id,

                TM.dechoColor(t.muted),

                state,

                lockState
            )
        )
    end
end

-- =========================================================
-- TEST WINDOW
-- =========================================================

function WM.test()

    local entry = WM.create("test", {

        title = "Window Manager Test",

        x = 300,
        y = 150,

        width = 380,
        height = 260,

        visible = true
    })

    if not entry.testLabel then

        entry.testLabel = Geyser.Label:new({

            name = "DRWindow_TestLabel",

            x = "5%",
            y = "10%",

            width = "90%",
            height = "80%"

        }, entry.content)

    end

    WM.applyWindowTheme("test")
    WM.show("test")

    return entry
end

-- =========================================================
-- THEME CHANGE EVENT
-- =========================================================

WM.themeHandler = registerAnonymousEventHandler(
    "DRThemeChanged",
    "DRWindowManager.applyTheme"
)

-- =========================================================
-- INITIALIZATION
-- =========================================================

-- Restyle existing windows without recreating them.

WM.applyTheme()

decho(
    "\n" ..
    TM.dechoColor(TM.semantic.success) ..
    "[DuskdreamGUI] " ..
    TM.dechoColor(TM.get().foreground) ..
    "Window Manager v" ..
    WM.version ..
    " loaded.\n"
)
