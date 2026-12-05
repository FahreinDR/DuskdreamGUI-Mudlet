-- =========================================================
-- DragonRealms Frontend
-- DRHighlights v0.4.1
-- Highlights, player database, guild colors and materials
--
-- Categories hold a color (plus optional background, sound,
-- whole-line). Entries are words/phrases or player names put
-- in a category:   hl add PLAYERNAME spouse   hl add titanese fabric
--
-- Players' guilds, best source first:
--   your own "hl guild <name> <guild>"
--   Elanthipedia (Category:Player_Prime + Player_<Guild>)
--   LOOK ("You see ..., a Human Barbarian." - may be a pretend guild)
--   their title (a guild title on Elanthipedia, seen in LOOK or
--   the room's "Also here:" list)
-- WHO / WHO FULL, the room and ESP mark names as players.
--
-- Name colors:  Spouse / Enemy  >  guild color  >  other name
-- categories  >  imported Wrayth color. Spouse and Enemy names
-- get their guild added after them, e.g. "PLAYERNAME (Empath)".
--
-- Materials: every metal, wood, fabric, leather, bone, gem
-- and stone on Elanthipedia, one category per type.
--
-- Every color is fitted to the current theme so it stays
-- readable (hue kept, lightness adjusted).
--
-- Commands:  hl help
-- Load order: DuskdreamGUI group, after DRWiki.
-- =========================================================

DRHighlights = DRHighlights or {}

local HL = DRHighlights

HL.version = "0.4.1"

if not DRThemeManager then
    cecho("\n<red>[DuskdreamGUI] Highlights skipped: <white>DRThemeManager must load first.\n")
    return
end

local TM = DRThemeManager

for _, key in ipairs({"themeHandler"}) do
    if HL[key] then killAnonymousEventHandler(HL[key]) HL[key] = nil end
end

HL.file = getMudletHomeDir():gsub("\\", "/") .. "/DuskdreamGUI_data/highlights.lua"
HL.wikiDays = 7

-- =========================================================
-- GUILDS
-- =========================================================

HL.guilds = {
    {"Barbarian", "#CA6534"},
    {"Bard", "#D1A643"},
    {"Cleric", "#DACF90"},
    {"Commoner", "#989898"},
    {"Empath", "#56BC97"},
    {"Moon Mage", "#7E8EE6"},
    {"Necromancer", "#8BAF46"},
    {"Paladin", "#CFD4E6"},
    {"Ranger", "#449E48"},
    {"Thief", "#A18DC5"},
    {"Trader", "#BF9E32"},
    {"Warrior Mage", "#E65151"}
}

HL.guildColor, HL.guildKey = {}, {}
for _, g in ipairs(HL.guilds) do
    HL.guildColor[g[1]] = g[2]
    HL.guildKey[g[1]:lower():gsub("%s", "")] = g[1]
end
HL.guildKey["mm"] = "Moon Mage"
HL.guildKey["wm"] = "Warrior Mage"
HL.guildKey["necro"] = "Necromancer"

function HL.normalizeGuild(text)
    return HL.guildKey[tostring(text or ""):lower():gsub("[%s_]", "")]
end

-- =========================================================
-- SEED (categories and colors; no words or players)
-- =========================================================

HL.seed = {
    categories = {
        Acquaintance = {
            color = "#97A2B4",
            kind = "name"
        },
        Alerts = {
            color = "#E6E682",
            kind = "text"
        },
        Armor = {
            color = "#2585DE",
            kind = "text"
        },
        Combat = {
            color = "#E65C00",
            kind = "text"
        },
        Containers = {
            color = "#B289DE",
            kind = "text"
        },
        Crafting = {
            color = "#2EDB82",
            kind = "text"
        },
        Enemy = {
            appendGuild = true,
            color = "#E63535",
            kind = "name",
            override = true
        },
        Friend = {
            color = "#56C2E6",
            kind = "name"
        },
        Lore = {
            color = "#5BE0D2",
            kind = "text"
        },
        Magic = {
            color = "#9007C1",
            kind = "text"
        },
        Mastery = {
            color = "#E22CE6",
            kind = "text"
        },
        Materials = {
            color = "#25DEB9",
            kind = "text"
        },
        Me = {
            color = "#E6E682",
            kind = "name"
        },
        Mindlock = {
            color = "#E6E600",
            kind = "text"
        },
        Quality = {
            color = "#B0B0B0",
            kind = "text"
        },
        Sounds = {
            color = "#E6E682",
            kind = "text"
        },
        Special = {
            color = "#B289DE",
            kind = "text"
        },
        Spouse = {
            appendGuild = true,
            color = "#E65692",
            kind = "name",
            override = true
        },
        Survival = {
            color = "#33B800",
            kind = "text"
        },
        Thievery = {
            color = "#686860",
            kind = "text"
        },
        Warnings = {
            color = "#E60000",
            kind = "text"
        },
        Weapons = {
            color = "#8C940E",
            kind = "text"
        },
        You = {
            color = "#B289DE",
            kind = "text"
        }
    },
    entries = {},
    players = {}
}

-- =========================================================
-- DATA
-- =========================================================

local function copy(t)
    if type(t) ~= "table" then return t end
    local r = {}
    for k, v in pairs(t) do r[k] = copy(v) end
    return r
end

function HL.load()
    local data = {}
    if io.exists(HL.file) then
        pcall(table.load, HL.file, data)
    end
    if not data.categories then
        data = copy(HL.seed)
        data.wiki = {time = 0, guilds = {}}
        HL.data = data
        HL.save()
    end
    data.categories = data.categories or {}
    data.entries = data.entries or {}
    data.players = data.players or {}
    data.wiki = data.wiki or {time = 0, guilds = {}}
    data.seen = data.seen or {}
    -- Players seen in WHO, the room list or ESP, but with no guild.
    data.categories.Unknown = data.categories.Unknown or
        {kind = "name", color = "#B8A47E", auto = true}
    data.materialOff = data.materialOff or {}
    -- your own guild colors (hl color <guild> #RRGGBB)
    data.guildColors = data.guildColors or {}
    for _, g in ipairs(HL.guilds) do HL.guildColor[g[1]] = data.guildColors[g[1]] or g[2] end

    -- Material categories, and your old Materials words sorted into them.
    if not data.categories.Metal then
        for _, t in ipairs(HL.materialTypes) do
            data.categories[t[1]] = data.categories[t[1]] or {kind = "text", color = t[2], material = true}
        end
        local moves = {titanese = "Fabric", zenganne = "Fabric", ["imperial weave"] = "Fabric",
                       ruazin = "Fabric", demonscale = "Leather"}
        for text, e in pairs(data.entries) do
            local to = moves[text:lower()]
            if to and e.category == "Materials" then e.category = to end
        end
        HL.data = data
        HL.save()
    end

    local saved = {}
    if io.exists(HL.materialFile) and pcall(table.load, HL.materialFile, saved) and saved.Metal then
        HL.materialSource = saved
    end

    HL.data = data
    HL.rebuild()
    HL.rebuildMaterials()
end

function HL.save()
    lfs.mkdir(getMudletHomeDir():gsub("\\", "/") .. "/DuskdreamGUI_data")
    pcall(table.save, HL.file, HL.data)
end

-- Lowercased lookup lists, rebuilt after every change.
function HL.rebuild()
    HL.textList = {}
    for text, e in pairs(HL.data.entries) do
        HL.textList[#HL.textList + 1] = {key = text:lower(), entry = e, len = #text}
    end
    -- longer phrases first so "Large Blunt" wins over "Blunt"
    table.sort(HL.textList, function(a, b) return a.len > b.len end)
    HL.fitCache = {}
end

HL.categoryAlias = {skin = "leather", skins = "leather", hide = "leather", gems = "gem",
                    metals = "metal", woods = "wood", fabrics = "fabric", cloth = "fabric"}

function HL.findCategory(name)
    name = tostring(name or ""):lower()
    name = HL.categoryAlias[name] or name
    for cname, cat in pairs(HL.data.categories) do
        if cname:lower() == name or cname:lower() == name .. "s" or cname:lower() .. "s" == name then
            return cname, cat
        end
    end
end

-- =========================================================
-- COLOR FITTING
-- =========================================================

local function lum(r, g, b)
    local function ch(c)
        c = c / 255
        return c <= 0.03928 and c / 12.92 or ((c + 0.055) / 1.055) ^ 2.4
    end
    return 0.2126 * ch(r) + 0.7152 * ch(g) + 0.0722 * ch(b)
end

local function contrast(a, b)
    local l1, l2 = lum(a[1], a[2], a[3]), lum(b[1], b[2], b[3])
    if l1 < l2 then l1, l2 = l2, l1 end
    return (l1 + 0.05) / (l2 + 0.05)
end

local function hex(r, g, b)
    return string.format("#%02X%02X%02X", math.floor(r + 0.5), math.floor(g + 0.5), math.floor(b + 0.5))
end

-- Keeps the hue; moves toward white (dark themes) or black
-- (light themes) until the color is readable on the background.
function HL.fit(color, background)
    if not color or not color:match("^#%x%x%x%x%x%x$") then return color end
    background = background or TM.get().background
    local key = color .. background
    if HL.fitCache and HL.fitCache[key] then return HL.fitCache[key] end

    local c = {TM.rgb(color)}
    local bg = {TM.rgb(background)}
    local dark = lum(bg[1], bg[2], bg[3]) < 0.4
    local target = dark and 255 or 0
    local r, g, b = c[1], c[2], c[3]
    local step = 0
    while contrast({r, g, b}, bg) < 3.5 and step < 25 do
        r = r + (target - r) * 0.12
        g = g + (target - g) * 0.12
        b = b + (target - b) * 0.12
        step = step + 1
    end
    local out = hex(r, g, b)
    HL.fitCache = HL.fitCache or {}
    HL.fitCache[key] = out
    return out
end

-- =========================================================
-- PLAYERS
-- =========================================================

function HL.guildOf(name)
    local p = HL.data.players[name]
    if p and p.guild then return p.guild, "manual" end
    local g = HL.data.wiki.guilds[name]
    if g then return g, "wiki" end
    if p and p.lookGuild then return p.lookGuild, "look" end
    if p and p.titleGuild then return p.titleGuild, "title" end
end

-- Color for a player's name (fitted), or nil.
function HL.nameColor(name)
    if not HL.data then return nil end
    name = tostring(name or "")
    local p = HL.data.players[name]
    local cat = p and p.category and HL.data.categories[p.category]

    if cat and cat.override then return HL.fit(cat.color) end

    local guild = HL.guildOf(name)
    if guild and HL.guildColor[guild] then return HL.fit(HL.guildColor[guild]) end

    if cat then return HL.fit(cat.color) end
    if p and p.wrayth then return HL.fit(p.wrayth) end

    if HL.data.seen[name] and HL.data.categories.Unknown then
        return HL.fit(HL.data.categories.Unknown.color)
    end
end

-- Saves a few seconds later, so a WHO list is one write.
function HL.queueSave()
    HL.seenDirty = true
    if not HL.seenTimer then
        HL.seenTimer = tempTimer(10, function()
            HL.seenTimer = nil
            if HL.seenDirty then HL.seenDirty = false HL.save() end
        end)
    end
end

-- Remember that a name belongs to a player (WHO, room list, ESP).
function HL.markSeen(name)
    name = tostring(name or ""):match("^%u%l+$")
    if not name or HL.data.seen[name] then return false end
    HL.data.seen[name] = true
    HL.queueSave()
    return true
end

-- =========================================================
-- PLAYER DETAILS FROM LOOK AND TITLES
-- =========================================================

HL.races = {"S'Kra Mur", "Gor'Tog", "Human", "Elf", "Elven", "Dwarf", "Dwarven", "Elothean",
            "Halfling", "Rakash", "Prydaen", "Kaldar", "Gnome", "Gnomish"}
HL.raceName = {Elven = "Elf", Dwarven = "Dwarf", Gnomish = "Gnome"}

-- Guild for a title, if it is one guild's title on Elanthipedia.
-- "Lord Paragon" tries "lord paragon", then "paragon".
function HL.titleGuild(title)
    local titles = HL.data.wiki.titles
    if not titles or not title or title == "" then return nil end
    local words = {}
    for w in title:lower():gmatch("%S+") do words[#words + 1] = w end
    for i = 1, #words do
        local g = titles[table.concat(words, " ", i)]
        if g then return g end
    end
end

-- Stores what was learned about a player; true if anything changed.
function HL.learn(name, info)
    name = tostring(name or ""):match("^%u%l+$")
    if not name then return false end
    HL.markSeen(name)
    local p = HL.data.players[name] or {}
    local changed = false
    for k, v in pairs(info) do
        if v and p[k] ~= v then p[k] = v changed = true end
    end
    if changed then
        HL.data.players[name] = p
        HL.queueSave()
        if HL.renderTimer then killTimer(HL.renderTimer) end
        HL.renderTimer = tempTimer(1, function()
            HL.renderTimer = nil
            raiseEvent("DRHighlightsChanged")
        end)
    end
    return changed
end

local function roomSet()
    local set = {}
    for _, n in ipairs((DRBridge and DRBridge.room_pcs) or {}) do
        local first = tostring(n):match("(%u%l+)$")
        if first then set[first] = true end
    end
    return set
end

-- Splits "Nimble Minx Katarella Stormrider" into title and name.
function HL.splitName(who)
    local words = {}
    for w in who:gmatch("%S+") do words[#words + 1] = w end
    local room = roomSet()
    for i, w in ipairs(words) do
        if room[w] then
            return w, table.concat(words, " ", 1, i - 1)
        end
    end
    for i, w in ipairs(words) do
        if HL.data.seen[w] or HL.data.players[w] or HL.data.wiki.guilds[w] then
            return w, table.concat(words, " ", 1, i - 1)
        end
    end
    if #words == 1 then return words[1], "" end
    -- "Lukka Vaelthorn of M'Riss": first name, then surname
    local short = {}
    for _, w in ipairs(words) do
        if w == "of" then break end
        short[#short + 1] = w
    end
    if #short >= 2 and short[#short - 1]:find("^%u%l+$") then
        return short[#short - 1], table.concat(short, " ", 1, #short - 2)
    end
end

-- "You see Nimble Minx Katarella Stormrider, Citizen of Elanthia, an Elothean."
-- "You see PLAYERNAME Surname, a Human Empath."
function HL.parseLook(text)
    local who, rest = text:match("^You see (%u[^,]-), (.+)%.%s*$")
    if not who then return end
    local desc = rest:match("an? ([^,]+)$")
    if not desc then return end
    local race, guildText
    for _, r in ipairs(HL.races) do
        if desc == r or desc:sub(1, #r + 1) == r .. " " then
            race = r
            guildText = desc:sub(#r + 2)
            break
        end
    end
    if not race then return end
    race = HL.raceName[race] or race

    -- "Feral (a thief Bluntmaster) Nootie McDoogal": the guild in brackets
    local shown = guildText ~= "" and HL.normalizeGuild(guildText) or nil
    local note = who:match("%((.-)%)")
    if note and not shown then
        local w1, w2 = note:match("^an? (%a+)%s*(%a*)")
        if w1 then shown = HL.normalizeGuild(w1 .. " " .. w2) or HL.normalizeGuild(w1) end
    end
    who = who:gsub("%s*%b()", "")

    local name, title = HL.splitName(who)
    if not name then return end
    HL.learn(name, {
        race = race,
        lookGuild = shown,
        title = title ~= "" and title or nil,
        titleGuild = HL.titleGuild(title)
    })
end

-- "Also here: Nimble Minx Katarella, Weapon Master Timbits who is sitting."
function HL.parseAlsoHere(text)
    local list = text:match("^Also here: (.+)%.%s*$")
    if not list then return end
    list = list:gsub(",? and ", ", ")
    for piece in (list .. ", "):gmatch("(.-), ") do
        piece = piece:gsub("%s*%b()", ""):gsub(" who .*$", ""):gsub("^the body of ", "")
        local title, name = piece:match("^(.-)%s*(%u%l+)$")
        if name and title ~= "" then
            local g = HL.titleGuild(title)
            if g then HL.learn(name, {title = title, titleGuild = g}) end
        end
    end
end

function HL.onBridge()
    local changed = false
    for _, name in ipairs((DRBridge and DRBridge.room_pcs) or {}) do
        if HL.markSeen(tostring(name):match("(%S+)$")) then changed = true end
    end
    if changed and DRUI and DRUI.updatePeople then DRUI.updatePeople(true) end
end

-- "PLAYERNAME (Empath)" for Spouse / Enemy, otherwise the name.
function HL.nameLabel(name)
    local p = HL.data and HL.data.players[name]
    local cat = p and p.category and HL.data.categories[p.category]
    if cat and cat.appendGuild then
        local guild = HL.guildOf(name)
        if guild then return name .. " (" .. guild .. ")" end
    end
    return name
end

-- =========================================================
-- ELANTHIPEDIA GUILD LISTS
-- =========================================================

local function apiList(category, done, acc, cont)
    acc = acc or {}
    local url = "https://elanthipedia.play.net/api.php?action=query&format=json&formatversion=2" ..
        "&list=categorymembers&cmtype=page&cmlimit=500&cmtitle=" ..
        (DRWiki and DRWiki.encode and DRWiki.encode(category) or category) ..
        (cont and ("&cmcontinue=" .. DRWiki.encode(cont)) or "")
    DRWiki.request(url, function(data)
        if not data or not data.query then return done(nil) end
        for _, m in ipairs(data.query.categorymembers or {}) do
            acc[#acc + 1] = m.title
        end
        if data.continue and data.continue.cmcontinue then
            return apiList(category, done, acc, data.continue.cmcontinue)
        end
        done(acc)
    end)
end

-- Guild titles: Category:<Guild> titles. A title listed under
-- two guilds points to neither.
function HL.refreshTitles(quiet)
    if not (DRWiki and DRWiki.request) then return end
    local titles, pending, failed = {}, 0, false
    for _, g in ipairs(HL.guilds) do
        if g[1] ~= "Commoner" then
            pending = pending + 1
            apiList("Category:" .. g[1] .. " titles", function(members)
                if not members then failed = true end
                for _, m in ipairs(members or {}) do
                    local t = m:gsub("^Title:", ""):gsub("%s*%b()", ""):lower()
                    if titles[t] == nil then titles[t] = g[1]
                    elseif titles[t] ~= g[1] then titles[t] = false end
                end
                pending = pending - 1
                if pending == 0 and not failed then
                    HL.data.wiki.titles = titles
                    HL.data.wiki.titlesTime = os.time()
                    HL.save()
                    if not quiet then
                        local n = 0
                        for _, v in pairs(titles) do if v then n = n + 1 end end
                        cecho(string.format("\n<white>[Highlights] %d guild titles.\n", n))
                    end
                end
            end)
        end
    end
end

function HL.refreshWiki(quiet)
    HL.refreshTitles(quiet)

    if not (DRWiki and DRWiki.request) then
        if not quiet then cecho("\n<yellow>[Highlights] <white>Elanthipedia lookups need DRWiki.\n") end
        return
    end

    if not quiet then cecho("\n<white>[Highlights] Reading player guilds from Elanthipedia...\n") end

    apiList("Category:Player_Prime", function(prime)
        if not prime then
            if not quiet then cecho("\n<yellow>[Highlights] <white>Couldn't reach Elanthipedia.\n") end
            return
        end
        local inPrime = {}
        for _, name in ipairs(prime) do inPrime[name] = true end

        local guilds, pending = {}, #HL.guilds
        for _, g in ipairs(HL.guilds) do
            local cat = "Category:Player_" .. g[1]:gsub(" ", "_")
            apiList(cat, function(members)
                for _, name in ipairs(members or {}) do
                    if inPrime[name] and not name:find("[:/]") then guilds[name] = g[1] end
                end
                pending = pending - 1
                if pending == 0 then
                    HL.data.wiki.time = os.time()
                    HL.data.wiki.guilds = guilds
                    HL.save()
                    local count = 0
                    for _ in pairs(guilds) do count = count + 1 end
                    if not quiet then
                        cecho(string.format("\n<white>[Highlights] %d Prime players with a listed guild.\n", count))
                    end
                    raiseEvent("DRHighlightsChanged")
                end
            end)
        end
    end)
end

HL.materialTitles = {
    Metal = {
        "Abyssium", "Acenite", "Adamantia steel", "Agonite", "Aldamdin", "Animite", "Anlora-avtoma",
        "Anthracite", "Araneium", "Asharsh'dai", "Asini", "Atheldalm", "Audrualm", "Black gold",
        "Blighted gold", "Bloodsteel", "Blue gold", "Brass", "Bronze", "Burning goldfyre",
        "Cambrinth", "Coal", "Copper", "Coralite", "Covellite", "Damite", "Darkstone (metal)",
        "Dawnfire steel", "Diacan", "Dwarven iron", "Eidolicite", "Electrified goldfyre",
        "Electrum", "Elven gold", "Elven silver", "Ephemeral goldfyre", "Eventide glaes",
        "Everdusk damite", "Fang-quenched metal", "Fang-tempered metal", "Fang-touched metal",
        "Flooded goldfyre", "Forgeheart iron", "Fracturing goldfyre", "Gais", "Ghost-tin", "Glaes",
        "Gold", "Goldenglow glaes", "Goldfyre", "Green gold", "Gweldgold", "Hafaltu", "Haledroth",
        "Haralun", "Hemozyte", "Hiromin", "Icesteel", "Ichorite", "Ilmenite", "Indium", "Indurium",
        "Iridium", "Iron", "Ithridu", "Ivorene", "Ka'hurst", "Kadepa", "Keismin", "Kelpzyte",
        "Kertig", "Kiralan", "Krakenite", "Kuwinite", "Lead (material)", "Loimic", "Loveglass",
        "Lumium", "Meteoric iron", "Mistglass", "Moen takibena", "Moonsilver", "Muracite",
        "Negnetha", "Nickel", "Niello", "Niniam", "Niveium", "Oceanic orichalcum", "Oravir",
        "Orichalcum", "Palladium", "Pewter", "Platinum (metal)", "Purple gold", "Quelium",
        "Razaksel", "Red gold", "Rencate", "Rose gold", "Selatila", "Silver", "Silversteel",
        "Star-kissed kertig", "Starshine", "Steel (HCS)", "Steel (LCS)", "Steel (MCS)", "Sungold",
        "Tel'athi", "Telothian", "Tin", "Tomiek", "Truegold", "Tursa", "Tyrium", "Uthamar",
        "Vardite", "Velakan starsteel", "Venom-quenched metal", "Verdanite", "Watered steel",
        "White gold", "Widowglass", "Windsteel", "Wrought iron", "Wuthering goldfyre",
        "Yellow gold", "Zinc"
    },
    Wood = {
        "Acacia", "Acanth", "Adderwood", "Aesetani applewood", "Aformosia", "Aganylosh'a", "Albarco",
        "Aldamalm (wood)", "Alder", "Alerce", "Amboyna", "Anli", "Apple (wood)", "Apricot (wood)",
        "Ash (wood)", "Aspen", "Avodire", "Ayabere", "Azurelle", "Balsa", "Bamboo", "Ban-minahle",
        "Basswood", "Beechwood", "Birch", "Blackthorn", "Blackwood", "Bloodwood", "Bocote",
        "Bog oak", "Bogbirch", "Bricklebranch", "Brinewood", "Cedar", "Cherry (wood)", "Chestnut",
        "Cloudbark", "Cobwood", "Cocobolo", "Copperleaf", "Copperwood", "Crabwood", "Cypress",
        "Daaknut", "Darkspine", "Deobar", "Diamondwood", "Dragonwood", "Driftwood", "Durian",
        "E'erdream", "Ebonwood", "Ebony", "Elm", "Elmod", "Felwood", "Finivire", "Fir",
        "Fishtail oak", "Flamethorn", "Flamewood", "Fyearikil agani", "Gethwood", "Ghostspine",
        "Gingerpine", "Glitvire", "Gloomwood", "Goldbark", "Goldenoak", "Goldwood", "Greenheart",
        "Grimwood", "Haizeebo", "Halmik", "Haon", "Hemlock", "Hexwood", "Hhr'lav'geluhh",
        "Hickory", "Huljik", "Icethorn", "Ilithian cedar", "Ilithic applewood", "Ilomba", "Iroko",
        "Ironrot", "Ironwood", "Kapok", "Ke'nag", "Khor'vela", "Lacewood", "Larch", "Lelori",
        "Lirisan", "Lunat", "Macawood", "Mahogany", "Mangrove", "Maple", "Mikkhalbamar",
        "Mistwood", "Moabi", "Modwir", "Oak", "Osage", "Peregan", "Pine", "Plumwood", "Pozumshi",
        "Purpleheart", "Ramin", "Redwood", "Remeka", "Ribbon-stripe", "Rissan oak", "Riverlimb",
        "Rockwood", "Rosewood", "Sana'ati", "Sandalwood", "Sanrisi", "Satinwood", "Shaal",
        "Shadowbark", "Siksrajan applewood", "Silverbirch", "Silverwillow", "Silverwood",
        "Smokewood", "Spiritwood", "Spruce", "Stormwood", "Sycamore", "Taborwood", "Tamarak",
        "Tamboti", "Teak", "Tulvora", "Vedda", "Vreeland pearwood", "Walnut", "Warspine",
        "Whimwood", "Wiirwood", "Willow", "Witchclaw", "Wood", "Wrenwood", "Wyndewood", "Wyndwood",
        "Yew", "Zingana (wood)", "Zulnatha"
    },
    Fabric = {
        "Abysselle armazine", "Abysselle brocatelle", "Abysselle fiber", "Abysselle lawn",
        "Abysselle pongee", "Abysselle voile", "Albarian lace", "Angora", "Armure", "Arzumodine",
        "Attaby", "Aurorablaze chiffon", "Aurorablaze crepe", "Aurorablaze fiber",
        "Aurorablaze organza", "Aurorablaze samite", "Aurorablaze velvet", "Avia", "Barkcloth",
        "Bast", "Batiste", "Baudekin", "Bengaline", "Berrybomb bast", "Bitterweave", "Bloodlace",
        "Bluefire velvet", "Bourde", "Branched velvet", "Broadcloth", "Brocade", "Brocatelle",
        "Burlap", "Byssine", "Cambric", "Camlet", "Cammaka", "Candysatin", "Cashmere", "Cashmire",
        "Chainsil", "Chaosknit", "Chenille", "Chiffon", "Cire", "Clockstitch brocade",
        "Cloth-of-gold", "Cloth-of-silver", "Corduroy", "Cotton", "Damask", "Dawnmist lace",
        "Deathfiber", "Dergatine (fabric)", "Dimity", "Doegan wool", "Dragonar",
        "Dragonfire brocade", "Dreamweave", "Duchess satin", "Duponi silk", "Electroweave",
        "Elothean lace", "Elothean silk", "Elven lace", "Elven silk", "Elven snowlace",
        "Elven wool", "Eolienne", "Fae-spun silk", "Fae-woven silk", "Faesilk", "Faeweave",
        "Faille", "Farandine", "Fatesilk", "Featherlette", "Felt", "Firesilk", "Firestorm chiffon",
        "Firestorm crepe", "Firestorm damask", "Firestorm fiber", "Firestorm samite",
        "Firestorm taffeta", "Firestorm velvet", "Flannel", "Flutterlace", "Fractalline",
        "Frostspun flannel", "Frostveil", "Gabardine", "Gemfire velvet", "Gingham", "Goldweave",
        "Gossamer", "Gravecloth", "Grogram", "Haircloth", "Heartstring lace", "Hemp", "Ialalhe",
        "Icesilk", "Imperial weave", "Inkshade", "Inkshade muslin", "Inkshade oilskin",
        "Inkshade tulle", "Inkshade velvet", "Ivymere", "Jaalmin", "Jacquard", "Jadeleaf cloth",
        "Jaspe", "Jute", "Kelp linen", "Khaddar", "Khiynit", "Kirmiko (fabric)", "Kor'athi",
        "Lace", "Lacebark", "Lava samite", "Linen", "Lipka cotton", "Lotusweave", "Madun",
        "Marblesilk", "Marquisette", "Miniver", "Misiumosette", "Mistsilk", "Moleskin", "Moonsilk",
        "Moonspun silk", "Musparan silk", "Naquet", "Negerith", "Nightfrost linen",
        "Nightreaver silk", "Nightsilk", "Nightstalker silk", "Nightweaver silk",
        "Oceanmist satin", "Oilcloth", "Organza", "Orphrey", "Peri'el plumage", "Petalette",
        "Phantasma brocade", "Phantasma crepe", "Phantasma fiber", "Phantasma gossamer",
        "Phantasma lace", "Plaid", "Plumette damask", "Plumette fiber", "Plumette organza",
        "Plumette samite", "Plumette taffeta", "Plumette velvet", "Polayn", "Raffia", "Raw silk",
        "Rombazine", "Rosecloth", "Roskyn", "Ruazin wool", "Rumweave", "Sackcloth", "Sailcloth",
        "Samite", "Satin", "Satinleaf", "Scalene", "Seasilk", "Shadesatin", "Shadowsilk",
        "Shireli lace", "Silk", "Silkbloom", "Silkcress", "Silveress", "Silverweave", "Sindon",
        "Snowflake tulle", "Songsilk", "Spidersilk", "Spun glitter", "Spun rainbow",
        "Starfire velvet", "Starlight velvet", "Steelsilk", "Stoneskin tweed", "Stormfire velvet",
        "Stormsilk", "Storyplait", "Sunfire brocatelle", "Sunfire faille", "Sunfire fiber",
        "Sunfire georgette", "Sunfire lampas", "Sunfire sateen", "Sunkissed chiffon", "Taffeta",
        "Taisidon silkcress", "Thornweave", "Titanese", "Treasureweave", "Tulle", "Turbaurs",
        "Turtleplait", "Twill", "Uzil", "Velakan linen", "Velakan wool", "Velvet",
        "Voidfrost brocade", "Voidfrost damask", "Voidfrost fiber", "Voidfrost jacquard",
        "Voidfrost lampas", "Voidfrost velveteen", "Voile", "Watered silk", "Watersilk",
        "Westan wool", "Whirlpool crepe", "Whisperlayne", "Wildlace", "Windstorm gossamer",
        "Winterweave", "Witchweft", "Wolven wordweft", "Wool", "Zenganne", "Zerarin lace",
        "Zerarin wool", "Zibeline", "Zillinen"
    },
    Leather = {
        "Amber-scale leather", "Antelope-skin leather", "Azure-scale leather (Merrows)",
        "Azure-scale leather (Poloh'izh)", "Badger-pelt leather", "Bark-hide leather",
        "Bear-pelt leather", "Bison-hide leather", "Black ape pelt", "Black goblin skin",
        "Black leucro pelt", "Black-hide leather", "Blood wolf pelt", "Blue-scale leather",
        "Boar hide", "Bobcat pelt", "Bronze leucro-hide", "Brown poloh'izh hide", "Caracal pelt",
        "Cave troll hide", "Cloud-white leather", "Clouded arzumos pelt", "Cloudlake leather",
        "Cobra-skin leather", "Corrugated-hide leather", "Cougar pelt", "Cougar-pelt leather",
        "Cougar-skin leather", "Crimson-scale leather", "Crocodile-skin leather",
        "Crusty bark-hide leather", "Damaska boar hide", "Dark dragon-scale hide",
        "Dark-scale leather", "Deer-skin leather", "Demonsbane leather", "Demonscale",
        "Desumos-pelt leather", "Diamond-hide", "Droluger-hide leather", "Eel-skin leather",
        "Enaada", "Faelight leather", "Fen-forged", "Firecat-skin leather", "Frog-skin leather",
        "Fur seal pelt", "Gargoyle-hide leather", "Ghoul-skin leather", "Goblin-hide leather",
        "Goblin-skin leather", "Green-scale leather", "Grey-scale leather", "Gryphon-pelt leather",
        "Heartname leather", "Helei leather", "Hiro bear pelt", "Horse-hide leather",
        "Hound-pelt leather (Greater)", "Hound-pelt leather (Lesser)", "Ice-veined leather",
        "Inkhorne-skin leather", "Inkshade leather", "Jackal-pelt leather", "Jaguar pelt",
        "Jaguar-pelt leather", "Kau leather", "Knarn fur", "Kobold-skin leather", "Korograth hide",
        "La'tami-hide leather", "Lava drake-hide leather", "Mammoth-hide leather",
        "Marble-hide leather", "Morgawr leather", "Ogre-skin leather", "Onyx-hide leather",
        "Oxblood leather", "Panther pelt", "Pearlhide", "Pivuh-skin leather",
        "Prereni-skin leather", "Puffy-white leather", "Punka", "Quartz-hide leather",
        "Rat-pelt leather", "Raven pelt", "Reaver-pelt leather", "Red-leucro leather",
        "Red-scale leather", "Salt-encrusted leather", "Sandskin", "Sanguinai",
        "Seal-pelt leather", "Serpent-skin leather", "Serpentine-hide leather", "Shadowleaf",
        "Shagreen", "Shalswar-hide leather", "Sharkskin", "Sheepskin leather", "Sianedra",
        "Silver-leucro leather", "Sluagh-hide leather", "Smoi leather", "Smokewhorl", "Snakeskin",
        "Snarlvine fox fur", "Stalker-pelt leather", "Storm-bull leather", "Storm-scale leather",
        "Sunken leather", "Sunscale", "Tideskin", "Troll-skin leather", "Trollkin-hide leather",
        "Viper-skin leather", "Walrus hide", "Warcat-pelt leather", "White fox pelt leather",
        "White-pelt leather", "Whitleather", "Wolf-pelt leather", "Wolfwind leather",
        "Wyvern-hide leather", "Zombie-skin leather", "Adan'f scale", "Leucro pelt", "Ogre skin",
        "Pard pelt", "Pivuh skin", "Sluagh hide", "Snowbeast pelt", "Storm bull hide",
        "Troll hide"
    },
    Bone = {
        "Badger bone", "Barghest bone", "Bear bone", "Bison bone", "Blackened bone", "Blade-bone",
        "Bloodmarrow", "Bobcat bone", "Bone", "Brinefang", "Bulbous bone", "Caracal bone",
        "Celestial shell", "Charred bone", "Cougar bone", "Crocodile bone", "Crystal-bone",
        "Deer bone", "Demonbone", "Desumos bone", "Dragon bone", "Fae bone", "Frog bone",
        "Frozen-bone", "Ghoul bone", "Goblin bone", "Horse bone", "Jackal bone", "Jaguar bone",
        "Kobold bone", "Lava drake bone", "Leucro bone", "Leviathan horn", "Mammoth bone",
        "Moradu-bone", "Morgawr bone", "Mossbone", "Nacre-bone", "Prereni bone", "Rat bone",
        "Reaver bone", "Rotting bone", "Serpent bone", "Sickle bone", "Sluagh bone",
        "Snow goblin bone", "Sprite-bone", "Stalker bone", "Troll bone", "Umbral-bone",
        "Unicorn horn", "Wolf bone", "Wood drake bone", "Wraith bone", "Wyvern bone",
        "Zeltfish-bone", "Zombie bone"
    },
    Gem = {
        "Absinthe emerald", "Abyssal quartz", "Adderstone", "Aeschelich", "Alavern", "Aldamalm (gem)",
        "Alexandrite", "Alshabi stone", "Amber", "Ambergris", "Amethyst", "Ametrine", "Amlothite",
        "Andalusite", "Andradite", "Anloral", "Anthill garnet", "Aoustone", "Aquamarine",
        "Asarenjan", "Atulave", "Aurora opal", "Aurora tourmaline", "Autumn jasper", "Avene",
        "Baroque pearl", "Bearclaw emerald", "Beryl", "Black assassin's diamond", "Black diamond",
        "Black opal", "Black ruby", "Blackberry miajho", "Bleeding heart jade", "Blood ruby",
        "Bloodgem", "Bloodmist garnet", "Blue diamond", "Blue hawkseye", "Broodstone",
        "Bumblebee jasper", "Calamity pearl", "Canary diamond", "Carnelian", "Celeste",
        "Cerith shell", "Chakrel", "Chalcedony", "Champagne diamond", "Chaos chalcedony",
        "Cherry opal", "Chocolate opal", "Chrysoberyl", "Chrysoprase", "Cinacs", "Cinderstone",
        "Cloud ruby", "Cloud turquoise", "Cloud-white spinel", "Cloudstone", "Cobalt spinel",
        "Coisyn jade", "Conquerer's ruby", "Cosmic zircon", "Crimson emerald", "Crimson sapphire",
        "Crystal", "Crystalline dragon tear", "Dafora pearl", "Dalaeji black sapphire",
        "Dalterein diamond", "Damaryn pearl", "Damilyo pearl", "Dawgolite", "Dawnbreak diamond",
        "Demantoid garnet", "Demon gaze agate", "Dendritic opal", "Dewdrop diopside", "Diopside",
        "Doomfire malachite", "Draconic opal", "Dragon Fire opal", "Dragon's blood crystal",
        "Dragon's blood ruby", "Dragon's Eye ruby", "Dragon's Heart ruby",
        "Dragon's scale sapphire", "Dragonfire amber", "Dragonvein agate", "Drake's heart amber",
        "Drogor's Wrath sapphire", "Durgauldite", "Dusk spinel", "Duskbloom sapphire", "Dwalgim",
        "Ebon Jackal's Heart pearl", "Eclipsed iolite", "Elamiri pearl", "Elamiri sapphire",
        "Elanthite", "Eldring", "Eluned's tear sapphire", "Emberlight obsidian", "Empyrean opal",
        "Enelne's eye", "Er'qutrite", "Erythraean", "Estrildite", "Eu's promise crystal",
        "Eventide moonstone", "Fang pearl", "Fathomstone", "Fire agate", "Fire Maiden topaz",
        "Fire opal", "Fire whirl ruby", "Firesilk opal", "Firulfian crystal", "Flame opal",
        "Flame spinel", "Forest fire jasper", "Forest's Heart garnet", "Fortune's Star diamond",
        "Frost opal", "Frostflare opal", "Gargoyle's eye", "Gemfire ruby", "Geobloom",
        "Geshi pearl", "Glacier emerald", "Glass", "Glisior", "Glitterstar", "Gloomglass",
        "Gocen tuilis", "Godsmarked turquoise", "Golden beryl", "Golden topaz", "Goldstone",
        "Grapefruit ruby", "Grazhite", "Green diamond", "Hav'roth's ambrosia", "Haze sapphire",
        "Heartstone", "Hekemhhg lazuli", "Heliotrope", "Hematite", "Hibiscus tourmaline",
        "Honeycomb opal", "Honeydew diamond", "Howlite", "Huntress diamond", "Iahja",
        "Ice sapphire", "Iceblink peridot", "Idon's sapphire", "Idopun pearl", "Ilithi emerald",
        "Imperial coral", "Imperial quartz", "Imperial ruby", "Imperial sapphire",
        "Imperial topaz", "Inferno's heart", "Iniskim", "Inkdrop agate", "Iolite", "Irinai",
        "Ismenite", "Ivory", "Jelly opal", "Jet", "Juicy loot (gem)", "Jungle turquoise",
        "Katamba jasper", "Katamba spinel", "Katamba's Spire", "Katambite", "Kazene",
        "Kiwi jasper", "Kuldaez crystal", "Kunzite", "Laakvor white amber", "Lace agate",
        "Lagoon's mist garnet", "Lapis lazuli", "Larimar", "Lava sphalerite", "Lava topaz",
        "Lazurite", "Lemon quartz", "Lightning amethyst", "Lilac diamond", "Lion's Heart topaz",
        "Lotus flower sapphire", "Lotus jade", "Malachite", "Mango fluorite", "Merewaldite",
        "Merlot ruby", "Mermaid's chalcedony", "Mermaid's Tear sapphire", "Midnight diamond",
        "Midnight onyx", "Midnight ruby", "Mistfall diamond", "Molten-core diamond", "Moon coral",
        "Moon pearl", "Moonspun ruby", "Morganite", "Morleenite", "Moss agate", "Mountain agate",
        "Musparan gold sapphire", "Mystic topaz", "Naphthacite", "Nature's Canopy emerald",
        "Negerat", "Night diamond", "Night sky citrine", "Nightfire opal", "Nimbus garnet",
        "Oasis opal", "Ocean jasper", "Ocean's Deep emerald", "Ocean's Heart diamond", "Opal",
        "Orchid alexandrite", "Orchid diamond", "Ox-blood coral", "Passionfruit beryl",
        "Peacock jasper", "Penhetite", "Persimmon peridot", "Phantom sapphire", "Picture jasper",
        "Pineapple topaz", "Pink diamond", "Pink pearl", "Pink sapphire", "Pink tourmaline",
        "Pitch pearl", "Plum garnet", "Plumed agate", "Pyrope", "Queenstone", "Ragespike spinel",
        "Rainbow hematite", "Rainbow sapphire", "Raspberry alexandrite", "Red diamond",
        "Red emerald", "Reshalian tourmaline", "Riftstone", "Rikar crystal", "Rimestone",
        "Riverhaven jet", "Rivertear", "Royal Zoluren topaz", "Sable's moonstone", "Saedesh",
        "Saendalan emerald", "Saendalen emerald", "Saffron topaz", "Sana'ati heart",
        "Sand golem eye", "Sandstrike crystal", "Sardonyx", "Scarlet emerald", "Scarlet ruby",
        "Scarlet spinel", "Scorpion diamond", "Scoundrel's diamond", "Sea diamond",
        "Sea-green sapphire", "Seaglass", "Seahorse sapphire", "Seaspark sapphire",
        "Seastar tourmaline", "Seordstone", "Serpent's head sapphire", "Serpent's Heart ruby",
        "Shadow emerald", "Shadowbloom amethyst", "Shadowstar", "Shrike's Eye sapphire",
        "Siato star emerald", "Sirenstone", "Sky opal", "Smoke ruby", "Smokestone",
        "Smoky diamond", "Smoky topaz", "Snow opal", "Snowveil crystal", "Soulstone",
        "Spectrolite", "Spiderweb jasper", "Spiderweb turquoise", "Spiritgem", "Spiritjet",
        "Spring emerald", "Sraxaec's blood onyx", "Star ruby", "Star sapphire", "Star-stone",
        "Starfire topaz", "Starlight ruby", "Stormfire topaz", "Stormheart topaz", "Strifestone",
        "Summer's Heart sapphire", "Sun coral", "Sunderstone (gem)", "Sundream citrine",
        "Sunset opal", "Sunstar jasper", "Sunstone", "Svelae", "Swirling charoite",
        "Syrin's heart", "Szeldite", "Tablature turquoise", "Taffelberry sapphire", "Taigo",
        "Taisidon emerald", "Taisidon sunset garnet", "Taisidonian pearl", "Talan pearl",
        "Tanzanite", "Tarina", "Tasialm", "Teiro's Hate ruby", "Tempest sapphire",
        "Temptress beryl", "Thealstone", "Tidal bloodstone", "Tiger lily carnelian", "Tiger's eye",
        "Tsavorite", "Turquoise", "Twilight sapphire", "Ulhari prism", "Unicorn spinel",
        "Vela'tohr tourmaline", "Velakan pearl", "Venacryst", "Vengeance ruby", "Verdant heart",
        "Verenite", "Violet's heart amethyst", "Viper's eye sapphire", "Viperscale alexandrite",
        "Voilyne", "Volcano's heart citrine", "Water opal", "Watermelon tourmaline",
        "Whiskey quartz", "White diamond", "Wild Horse jasper", "Windswept sapphire",
        "Wine jasper", "Winter emerald", "Winter opal", "Wolfsoul amber", "Wraithheart",
        "Wrathspire ruby", "Wulfenite", "Xibar topaz", "Xibarite", "Yavasite", "Yellow diamond",
        "Yellow heliodor", "Yoakenite", "Zengstone", "Zenith spinel", "Zephyr heart", "Zoetia",
        "Zoluren white sapphire", "Zuzaret", "Jadeite"
    },
    Stone = {
        "Aevanstone", "Alabaster", "Albredine", "Alestone", "Almhara", "Almiris", "Andesite",
        "Anjisis", "Asketine", "Avaes", "Avtalia crystal", "Axinite", "Azurite", "Bargate",
        "Basalt", "Belzune", "Blackwater jet", "Breccia", "Calavarite", "Celestite", "Cinnabar",
        "Dhhresh", "Diamondique", "Diorite", "Dolomite", "Dreamstone", "Druzy quartz", "Elbaite",
        "Erythrite", "Feldspar", "Felstone", "Firecloud clay", "Fluorite", "Fulginode", "Gabbro",
        "Gloamstone", "Glowstone", "Godfist granite", "Granite", "Ignimbrite", "Iheaneu'a",
        "Imnera", "Ixaemite", "Jade", "Jadeite", "Kyanite", "Lantholite", "Lasmodi", "Lemicule",
        "Limestone", "Maelstone", "Maiden's marble", "Marble", "Mica", "Nightstone", "Obsidian",
        "Onyx", "Porphyry", "Pumice", "Pyrite", "Quartzite", "Rhodonite", "Sandstone", "Scheelite",
        "Schist", "Selenite", "Senci", "Serpentine", "Shale", "Sharkstone", "Sigilstone",
        "Sjatmal", "Soapstone", "Sraeth", "Starstone", "Suirite", "Surlaenis gold marble",
        "Travertine", "Volcanode", "Waermodi", "Xenomite", "Xibaryl", "Zengalmi"
    }
}

-- =========================================================
-- MATERIALS
-- Every metal, wood, fabric, leather, bone, gem and stone
-- Elanthipedia lists, each type in its own category. The
-- lists below are a snapshot; "hl materials refresh" reads
-- them again and keeps the result in DuskdreamGUI_data/materials.lua.
-- "hl remove <word>" turns one off.
-- =========================================================

HL.materialFile = getMudletHomeDir():gsub("\\", "/") .. "/DuskdreamGUI_data/materials.lua"

-- Order matters: a word listed in two places goes to the first.
HL.materialTypes = {
    {"Metal",   "#8FA8C0", "Category:Metals"},
    {"Wood",    "#9C7444", "Category:Woods"},
    {"Fabric",  "#B48CB8", "Category:Fabric"},
    {"Leather", "#C08850", "Category:Leather"},
    {"Bone",    "#CFC6A8", "Category:Bone"},
    {"Gem",     "#4FB0B0", "Category:Gems"},
    {"Stone",   "#9A8C7E", "Category:Stone"}
}

-- Too common in ordinary text to color.
HL.materialSkip = {
    wood = true, apple = true, apricot = true, cherry = true, durian = true,
    felt = true, lace = true, lead = true, serpentine = true,
    crystal = true, glass = true, jet = true, ivory = true, ["juicy loot"] = true
}

-- Gem kinds, so "a ruby" or "three sapphires" color too.
HL.gemKinds = {
    "agate", "alexandrite", "amethyst", "bloodstone", "carnelian", "chalcedony",
    "citrine", "coral", "diamond", "jade", "emerald", "garnet", "jasper", "lazuli",
    "moonstone", "opal", "pearl", "peridot", "quartz", "ruby", "sapphire",
    "sphalerite", "spinel", "topaz", "tourmaline", "turquoise", "zircon"
}

-- Turns wiki page titles into words to look for.
function HL.materialTerms(kind, titles)
    local out, seen = {}, {}
    local function add(term)
        term = term:gsub("%s+", " "):gsub("^ ", ""):gsub(" $", "")
        if term ~= "" and not seen[term] and not HL.materialSkip[term] then
            seen[term] = true
            out[#out + 1] = term
        end
    end
    for _, title in ipairs(titles) do
        local term = title:lower():gsub("%s*%b()%s*", " "):gsub("^%s+", ""):gsub("%s+$", "")
        add(term)
        if kind == "Leather" then
            -- "troll-skin leather" -> also "troll-skin"; never a bare animal name
            local base = term:match("^(.-)%s+leather$")
            if base and (base:find("skin$") or base:find("scale$") or base:find("hide$") or base:find("pelt$")) then
                add(base)
            end
        elseif kind == "Fabric" then
            local base = term:match("^(.-)%s+cloth$")
            if base then add(base) end
        end
    end
    if kind == "Gem" then
        for _, g in ipairs(HL.gemKinds) do add(g) end
    end
    table.sort(out)
    return out
end

local function splitTerm(term)
    local toks, seps = {}, {}
    for word, sep in term:gmatch("([%w']+)([^%w']*)") do
        toks[#toks + 1] = word
        seps[#seps + 1] = sep
    end
    return toks, seps
end

-- Builds the word index: first word -> phrases starting with it.
function HL.rebuildMaterials()
    local titles = HL.materialSource or HL.materialTitles
    local off = HL.data.materialOff or {}
    HL.matIndex, HL.matTerm, HL.matCount = {}, {}, {}
    for _, t in ipairs(HL.materialTypes) do
        local kind = t[1]
        local n = 0
        for _, term in ipairs(HL.materialTerms(kind, titles[kind] or {})) do
            if not HL.matTerm[term] then
                HL.matTerm[term] = kind
                if not off[term] then
                    local toks, seps = splitTerm(term)
                    if #toks > 0 then
                        local list = HL.matIndex[toks[1]] or {}
                        list[#list + 1] = {toks = toks, seps = seps, kind = kind}
                        HL.matIndex[toks[1]] = list
                        n = n + 1
                    end
                end
            end
        end
        HL.matCount[kind] = n
    end
    -- longest phrase first: "star sapphire" before "star"
    for _, list in pairs(HL.matIndex) do
        table.sort(list, function(a, b) return #a.toks > #b.toks end)
    end
end

local function singulars(w)
    local out = {}
    if w:find("ies$") then out[#out + 1] = w:sub(1, -4) .. "y" end
    if w:find("[sxz]es$") or w:find("[cs]hes$") then out[#out + 1] = w:sub(1, -3) end
    if w:find("[^s]s$") then out[#out + 1] = w:sub(1, -2) end
    return out
end

local function wordIs(term, word, last)
    if term == word then return true end
    if last then
        for _, s in ipairs(singulars(word)) do
            if s == term then return true end
        end
    end
    return false
end

-- Finds material words in a line. Calls found(start, finish, kind)
-- with character positions, longest phrase first.
function HL.findMaterials(text, lower, found)
    if not HL.matIndex then return end
    local words = {}
    for s, w, e in lower:gmatch("()([%w']+)()") do
        words[#words + 1] = {s = s, e = e, w = w}
    end
    local i = 1
    while i <= #words do
        local w = words[i].w
        local list = HL.matIndex[w]
        if not list then
            -- a plural single word: "sapphires", "rubies"
            for _, s in ipairs(singulars(w)) do
                if HL.matIndex[s] then list = HL.matIndex[s] break end
            end
        end
        local hit
        for _, m in ipairs(list or {}) do
            local n = #m.toks
            if i + n - 1 <= #words then
                local ok = true
                for k = 1, n do
                    local word = words[i + k - 1]
                    if not wordIs(m.toks[k], word.w, k == n) then ok = false break end
                    if k < n and lower:sub(word.e, words[i + k].s - 1) ~= m.seps[k] then
                        ok = false break
                    end
                end
                if ok then hit = m break end
            end
        end
        if hit then
            local first, last = words[i], words[i + #hit.toks - 1]
            -- a capitalized word that is a known player stays a name
            local cap = text:sub(first.s, first.s):find("%u")
            if not (cap and #hit.toks == 1 and HL.nameColor(text:sub(first.s, last.e - 1))) then
                found(first.s, last.e - 1, hit.kind)
            end
            i = i + #hit.toks
        else
            i = i + 1
        end
    end
end

-- Reads the lists again from Elanthipedia (one level of
-- subcategories, e.g. Gems -> Sapphires).
function HL.refreshMaterials()

    if not (DRWiki and DRWiki.request) then
        return cecho("\n<yellow>[Highlights] <white>Elanthipedia lookups need DRWiki.\n")
    end
    cecho("\n<white>[Highlights] Reading material lists from Elanthipedia...\n")

    local result, pending, failed = {}, 0, false

    local function finish()
        if failed then
            return cecho("\n<yellow>[Highlights] <white>Couldn't read every list; kept the old ones.\n")
        end
        result.time = os.time()
        lfs.mkdir(getMudletHomeDir():gsub("\\", "/") .. "/DuskdreamGUI_data")
        pcall(table.save, HL.materialFile, result)
        HL.materialSource = result
        HL.rebuildMaterials()
        local total = 0
        for _, n in pairs(HL.matCount) do total = total + n end
        cecho(string.format("\n<white>[Highlights] %d material words.\n", total))
        raiseEvent("DRHighlightsChanged")
    end

    local function list(category, cmtype, done, acc, cont)
        acc = acc or {}
        local url = "https://elanthipedia.play.net/api.php?action=query&format=json&formatversion=2" ..
            "&list=categorymembers&cmlimit=500&cmtype=" .. cmtype .. "&cmtitle=" .. DRWiki.encode(category) ..
            (cont and ("&cmcontinue=" .. DRWiki.encode(cont)) or "")
        DRWiki.request(url, function(data)
            if not data or not data.query then return done(nil) end
            for _, m in ipairs(data.query.categorymembers or {}) do acc[#acc + 1] = m.title end
            if data.continue and data.continue.cmcontinue then
                return list(category, cmtype, done, acc, data.continue.cmcontinue)
            end
            done(acc)
        end)
    end

    local function addPages(kind, pages)
        result[kind] = result[kind] or {}
        for _, p in ipairs(pages or {}) do
            if not p:find("[:/]") then table.insert(result[kind], p) end
        end
    end

    for _, t in ipairs(HL.materialTypes) do
        local kind, category = t[1], t[3]
        pending = pending + 2
        list(category, "page", function(pages)
            if not pages then failed = true end
            addPages(kind, pages)
            pending = pending - 1
            if pending == 0 then finish() end
        end)
        list(category, "subcat", function(subs)
            if not subs then failed = true end
            for _, sub in ipairs(subs or {}) do
                pending = pending + 1
                list(sub, "page", function(pages)
                    if not pages then failed = true end
                    addPages(kind, pages)
                    pending = pending - 1
                    if pending == 0 then finish() end
                end)
            end
            pending = pending - 1
            if pending == 0 then finish() end
        end)
    end
end

-- =========================================================
-- LINE HIGHLIGHTING (runs last, from the DR Highlights trigger)
-- =========================================================

local function escapePattern(s)
    return (s:gsub("[%(%)%.%%%+%-%*%?%[%]%^%$]", "%%%0"))
end

local function paint(from, len, fg, bg)
    if selectSection(from, len) then
        if fg then setFgColor(TM.rgb(fg)) end
        if bg then setBgColor(TM.rgb(bg)) end
    end
end

HL.soundAt = HL.soundAt or {}

function HL.apply()

    if not HL.data then return end
    local text = getCurrentLine()
    if not text or text == "" or text:find(": DRBRIDGE:", 1, true) then return end

    -- WHO lists: every name between the header and the count is a player.
    local whoLine = false
    if text:find("^Brave Adventurers Questing:") then
        HL.inWho = true
    elseif HL.inWho and text:find("^Online Players:") then
        HL.inWho = false
    elseif HL.inWho then
        whoLine = true
        for word in text:gmatch("%u%l+") do HL.markSeen(word) end
    elseif text:find("^You see %u") then
        HL.parseLook(text)
    elseif text:find("^Also here: ") then
        HL.parseAlsoHere(text)
    end

    local lower = text:lower()
    local painted = {}

    local function free(s, e)
        for i = s, e do if painted[i] then return false end end
        for i = s, e do painted[i] = true end
        return true
    end

    -- Words and phrases
    for _, item in ipairs(HL.textList) do
        local start = 1
        -- whole words: only check a word edge where the phrase has one
        local pattern = (item.key:find("^%w") and "%f[%w]" or "") .. escapePattern(item.key) ..
            (item.key:find("%w$") and "%f[%W]" or "")
        while true do
            local s, e = lower:find(pattern, start)
            if not s then break end
            if free(s, e) then
                local entry = item.entry
                local cat = HL.data.categories[entry.category] or {}
                local bg = entry.bg or cat.bg
                -- with its own background the pair is kept as set
                local fg = bg and (entry.color or cat.color) or HL.fit(entry.color or cat.color)
                if entry.line or cat.line then
                    paint(0, #text, fg, bg)
                else
                    paint(s - 1, e - s + 1, fg, bg)
                end
                local sound = entry.sound or cat.sound
                if sound and os.time() - (HL.soundAt[sound] or 0) >= 2 then
                    HL.soundAt[sound] = os.time()
                    if io.exists(sound) then playSoundFile(sound) end
                end
            end
            start = e + 1
        end
    end

    -- Materials
    HL.findMaterials(text, lower, function(s, e, kind)
        if free(s, e) then
            local cat = HL.data.categories[kind]
            if cat then paint(s - 1, e - s + 1, HL.fit(cat.color), cat.bg) end
        end
    end)

    -- Player names (capitalized words)
    local inserts = {}
    for s, word, e in text:gmatch("()(%u%l+)()") do
        local color = HL.nameColor(word)
        if color and free(s, e - 1) then
            paint(s - 1, e - s, color, nil)
            local label = HL.nameLabel(word)
            -- not in WHO's columns, where it would push the row out of line
            if label ~= word and not whoLine and text:sub(e, e + 1) ~= " (" then
                inserts[#inserts + 1] = {pos = e - 1, text = label:sub(#word + 1)}
            end
        end
    end

    -- Add "(Guild)" after Spouse / Enemy names, right to left.
    local muted = TM.get().muted
    for i = #inserts, 1, -1 do
        local ins = inserts[i]
        moveCursor(ins.pos, getLineNumber())
        insertText(ins.text)
        if selectSection(ins.pos, #ins.text) then setFgColor(TM.rgb(muted)) end
    end

    deselect()
    resetFormat()
end

-- =========================================================
-- COMMANDS   (hl ...)
-- =========================================================

local function say(msg) cecho("\n<white>[Highlights] " .. msg .. "\n") end

local function titleCase(s)
    return (s:gsub("^%l", string.upper))
end

HL.help = [[
  hl add <text> <category>     e.g.  hl add PLAYERNAME spouse   hl add titanese fabric
  hl remove <text>             remove a word/phrase or a player's category; turns off a material word
  hl on <word>                 turn a material word back on
  hl materials [refresh]       material word counts, or re-read them from Elanthipedia
  hl guild <name> <guild>      set a player's guild (yours always wins)
  hl color <category> <#hex>   change a category's color (or a guild's: hl color paladin #9FB4E6)
  hl new <category> [name]     make a category (add "name" for a player category)
  hl list [category]           show categories, or one category's entries
  hl refresh                   re-read player guilds from Elanthipedia
  hl window                    open the Highlights window]]

function HL.command(args)

    args = tostring(args or ""):gsub("^%s+", ""):gsub("%s+$", "")
    local verb, rest = args:match("^(%S+)%s*(.*)$")
    verb = (verb or ""):lower()

    if verb == "add" then
        local text, catName = rest:match("^(.-)%s+(%S+)$")
        local cname, cat = HL.findCategory(catName)
        if not text or text == "" or not cname then
            return say("Usage: hl add <text> <category>. Categories: " .. HL.categoryNames())
        end
        if cat.kind == "name" then
            local name = titleCase(text:match("^(%S+)"))
            HL.data.players[name] = HL.data.players[name] or {}
            HL.data.players[name].category = cname
            say(name .. " -> " .. cname)
        else
            HL.data.entries[text] = {category = cname}
            if HL.data.materialOff[text:lower()] then
                HL.data.materialOff[text:lower()] = nil
                HL.rebuildMaterials()
            end
            say("'" .. text .. "' -> " .. cname)
        end

    elseif verb == "remove" or verb == "rm" then
        if rest == "" then return say("Usage: hl remove <text>") end
        local done = false
        for text in pairs(HL.data.entries) do
            if text:lower() == rest:lower() then HL.data.entries[text] = nil done = true end
        end
        local p = HL.data.players[titleCase(rest)]
        if p and p.category then p.category = nil done = true end
        if HL.matTerm[rest:lower()] and not HL.data.materialOff[rest:lower()] then
            HL.data.materialOff[rest:lower()] = true
            HL.rebuildMaterials()
            done = true
        end
        say(done and ("Removed '" .. rest .. "'.") or ("Nothing called '" .. rest .. "'."))

    elseif verb == "guild" then
        local name, guild = rest:match("^(%S+)%s+(.+)$")
        local g = HL.normalizeGuild(guild)
        if not name or not g then
            return say("Usage: hl guild <name> <guild>. Guilds: Barbarian, Bard, Cleric, Commoner, " ..
                "Empath, Moon Mage, Necromancer, Paladin, Ranger, Thief, Trader, Warrior Mage")
        end
        name = titleCase(name)
        HL.data.players[name] = HL.data.players[name] or {}
        HL.data.players[name].guild = g
        say(name .. " is a " .. g .. ".")

    elseif verb == "color" or verb == "colour" then
        local catName, color = rest:match("^(.-)%s+(#%x%x%x%x%x%x)$")
        local guild = HL.normalizeGuild(catName)
        if guild then
            HL.data.guildColors[guild] = color:upper()
            HL.guildColor[guild] = color:upper()
            HL.fitCache = {}
            say(guild .. " is now " .. color:upper() .. ".")
            HL.save()
            raiseEvent("DRHighlightsChanged")
            return
        end
        local cname = HL.findCategory(catName)
        if not cname then return say("Usage: hl color <category or guild> <#RRGGBB>") end
        HL.data.categories[cname].color = color:upper()
        say(cname .. " is now " .. color:upper() .. ".")

    elseif verb == "new" then
        local cname, kind = rest:match("^(%S+)%s*(%a*)$")
        if not cname then return say("Usage: hl new <category> [name]") end
        cname = titleCase(cname)
        HL.data.categories[cname] = HL.data.categories[cname] or
            {kind = kind:lower() == "name" and "name" or "text", color = "#C0C0C0"}
        say("Category " .. cname .. " ready. Set its color with  hl color " .. cname .. " #RRGGBB")

    elseif verb == "list" then
        if rest == "" then
            return say("Categories: " .. HL.categoryNames())
        end
        local cname = HL.findCategory(rest)
        if not cname then return say("No category '" .. rest .. "'.") end
        local items = {}
        for text, e in pairs(HL.data.entries) do
            if e.category == cname then items[#items + 1] = text end
        end
        for name, p in pairs(HL.data.players) do
            if p.category == cname then items[#items + 1] = name end
        end
        table.sort(items)
        say(cname .. ": " .. (#items > 0 and table.concat(items, ", ") or "(empty)"))
        if HL.data.categories[cname].material then
            local words, off = {}, {}
            for term, kind in pairs(HL.matTerm) do
                if kind == cname then
                    if HL.data.materialOff[term] then off[#off + 1] = term else words[#words + 1] = term end
                end
            end
            table.sort(words) table.sort(off)
            say("From Elanthipedia (" .. #words .. "): " .. table.concat(words, ", "))
            if #off > 0 then say("Turned off (hl on <word>): " .. table.concat(off, ", ")) end
        end
        return

    elseif verb == "refresh" then
        return HL.refreshWiki(false)

    elseif verb == "materials" or verb == "material" then
        if rest:lower() == "refresh" then return HL.refreshMaterials() end
        local parts = {}
        for _, t in ipairs(HL.materialTypes) do
            parts[#parts + 1] = t[1] .. " " .. (HL.matCount[t[1]] or 0)
        end
        return say("Material words: " .. table.concat(parts, ", ") ..
            ".  hl list <type> shows them;  hl materials refresh re-reads Elanthipedia.")

    elseif verb == "on" then
        if not HL.data.materialOff[rest:lower()] then return say("'" .. rest .. "' isn't turned off.") end
        HL.data.materialOff[rest:lower()] = nil
        HL.rebuildMaterials()
        say("'" .. rest .. "' is back on.")

    elseif verb == "window" then
        return HL.toggle()

    else
        cecho("\n<white>[Highlights] Commands:\n" .. HL.help .. "\n")
        return
    end

    HL.save()
    HL.rebuild()
    raiseEvent("DRHighlightsChanged")
end

function HL.categoryNames()
    local names = {}
    for cname in pairs(HL.data.categories) do names[#names + 1] = cname end
    table.sort(names)
    return table.concat(names, ", ")
end

-- =========================================================
-- HIGHLIGHTS WINDOW
-- =========================================================

HL.expanded = HL.expanded or {}

local function c(hex) return TM.dechoColor(hex) end

function HL.ensure()
    local WM = DRWindowManager
    if not WM then return end
    local entry = WM.get("highlights")
    if entry and HL.console then return entry end

    local sw = getMainWindowSize()
    entry = WM.create("highlights", {
        title = "Highlights", x = math.max(300, sw - 860), y = 80,
        width = 420, height = 520, visible = false
    })

    HL.input = Geyser.CommandLine:new({
        name = "DRHighlightsInput", x = 6, y = 26, width = "-6px", height = 24
    }, entry.content)
    HL.input:setAction(function(text)
        if text:find("%S") then HL.command("add " .. text) end
        HL.input:clear()
    end)

    HL.hint = Geyser.Label:new({
        name = "DRHighlightsHint", x = 6, y = 52, width = "-6px", height = 16
    }, entry.content)

    HL.console = Geyser.MiniConsole:new({
        name = "DRHighlightsConsole", x = 6, y = 72, width = "-6px", height = "-6px",
        autoWrap = true, scrollBar = true
    }, entry.content)

    HL.style()
    return entry
end

function HL.style()
    if not HL.console then return end
    local t = TM.get()
    local f = TM.getFonts()
    HL.console:setColor(TM.rgb(t.panel))
    if HL.console.setFont then HL.console:setFont(f.data) end
    HL.console:setFontSize(math.max(8, f.dataSize - 1))
    if HL.input.setStyleSheet then
        HL.input:setStyleSheet(string.format(
            "QPlainTextEdit { background-color: %s; color: %s; border: 1px solid %s; }",
            t.input or t.background, t.foreground, t.border))
    end
    HL.hint:setStyleSheet(string.format(
        "background-color: transparent; color: %s; font-size: 8pt;", t.muted))
    HL.hint:echo("Type a name or word and a category, then Enter:  PLAYERNAME spouse   titanese fabric")
end

function HL.isOpen()
    local WM = DRWindowManager
    local entry = WM and WM.get("highlights")
    return entry ~= nil and not entry.container.hidden
end

local SWATCHES = {"#FF5FA2", "#FF3B3B", "#FF8C42", "#FFD23F", "#C5E063", "#4CAF50",
                  "#3DD6C6", "#5FD7FF", "#3B82F6", "#8C9EFF", "#B39DDB", "#E67BF7",
                  "#F2E6A0", "#E6ECFF", "#A9A9A9", "#D4AF37"}

function HL.render()

    if not HL.console or not HL.isOpen() then return end
    local t = TM.get()
    local con = HL.console
    con:clear()

    local names = {}
    for cname in pairs(HL.data.categories) do names[#names + 1] = cname end
    table.sort(names, function(a, b)
        local ka = HL.data.categories[a].kind == "name" and 0 or 1
        local kb = HL.data.categories[b].kind == "name" and 0 or 1
        if ka ~= kb then return ka < kb end
        return a < b
    end)

    local lastKind
    for _, cname in ipairs(names) do
      local cat = HL.data.categories[cname]
      if cname == "Unknown" then
        local n = 0
        for name in pairs(HL.data.seen) do if not HL.guildOf(name) then n = n + 1 end end
        con:decho("  " .. c(HL.fit(cat.color)) .. "■ " .. c(t.foreground) .. cname ..
            c(t.muted) .. "  " .. n .. " seen with no guild yet  (hl color Unknown #RRGGBB)\n")
      else
        if cat.kind ~= lastKind then
            lastKind = cat.kind
            con:decho(c(t.accent) .. (cat.kind == "name" and "PLAYERS\n" or "\nWORDS AND PHRASES\n"))
        end

        local items = {}
        if cat.kind == "name" then
            for name, p in pairs(HL.data.players) do
                if p.category == cname then items[#items + 1] = name end
            end
        else
            for text, e in pairs(HL.data.entries) do
                if e.category == cname then items[#items + 1] = text end
            end
        end
        table.sort(items)

        local wikiCount = cat.material and (HL.matCount[cname] or 0) or 0
        local open = HL.expanded[cname]
        con:dechoLink(c(t.accent) .. (open and "- " or "+ ") .. c(HL.fit(cat.color)) .. "■ " ..
            c(t.foreground) .. cname, function() HL.expanded[cname] = not open or nil HL.render() end,
            open and "Collapse" or "Expand", true)
        local flags = (cat.override and "  overrides guild" or "") ..
            (cat.appendGuild and ", adds guild" or "") .. (cat.sound and "  sound" or "")
        con:decho(c(t.muted) .. "  " .. #items .. flags ..
            (cat.material and ("  + " .. wikiCount .. " from Elanthipedia") or "") .. "\n")

        if open then
            con:decho("     ")
            for _, sw in ipairs(SWATCHES) do
                con:dechoLink(c(HL.fit(sw)) .. "■", function()
                    HL.command("color " .. cname .. " " .. sw)
                end, "Set " .. cname .. " to " .. sw, true)
            end
            con:decho("\n")
            for _, item in ipairs(items) do
                local shown = item
                if cat.kind == "name" then
                    local g, src = HL.guildOf(item)
                    if g then shown = item .. c(t.muted) .. " (" .. g .. (src ~= "manual" and (", " .. src) or "") .. ")" end
                end
                con:decho("     " .. c(t.foreground) .. shown .. "  ")
                con:dechoLink(c(t.muted) .. "remove", function() HL.command("remove " .. item) end,
                    "Remove " .. item, true)
                con:decho("\n")
            end
            if cat.material then
                con:decho("     " .. c(t.muted) .. wikiCount .. " Elanthipedia words  ")
                con:dechoLink(c(t.accent) .. "show", function() HL.command("list " .. cname) end,
                    "List them in the main window", true)
                con:decho("\n")
                local off = {}
                for term in pairs(HL.data.materialOff) do
                    if HL.matTerm[term] == cname then off[#off + 1] = term end
                end
                table.sort(off)
                for _, term in ipairs(off) do
                    con:decho("     " .. c(t.muted) .. term .. " (off)  ")
                    con:dechoLink(c(t.accent) .. "turn on", function() HL.command("on " .. term) end,
                        "Color " .. term .. " again", true)
                    con:decho("\n")
                end
            end
        end
      end
    end

    -- Imported Wrayth names that have no category yet
    local unsorted = {}
    for name, p in pairs(HL.data.players) do
        if p.wrayth and not p.category then unsorted[#unsorted + 1] = name end
    end
    table.sort(unsorted)
    if #unsorted > 0 then
        con:decho("\n" .. c(t.accent) .. "FROM WRAYTH, NOT SORTED YET\n")
        for _, name in ipairs(unsorted) do
            con:decho("  " .. c(HL.fit(HL.data.players[name].wrayth)) .. name .. "  ")
            for _, cname in ipairs({"Spouse", "Enemy", "Friend", "Acquaintance"}) do
                if HL.data.categories[cname] then
                    con:dechoLink(c(t.muted) .. cname:sub(1, 3):lower() .. " ",
                        function() HL.command("add " .. name .. " " .. cname) end,
                        "Put " .. name .. " in " .. cname, true)
                end
            end
            con:decho("\n")
        end
    end

    local w = HL.data.wiki or {}
    local count = 0
    for _ in pairs(w.guilds or {}) do count = count + 1 end
    con:decho("\n" .. c(t.muted) .. string.format("Elanthipedia guilds: %d players%s  ", count,
        (w.time or 0) > 0 and (", " .. os.date("%b %d", w.time)) or ""))
    con:dechoLink(c(t.accent) .. "refresh", function() HL.refreshWiki(false) end,
        "Re-read player guilds", true)
    local mt = HL.materialSource and HL.materialSource.time
    con:decho("\n" .. c(t.muted) .. "Material lists: " ..
        (mt and os.date("%b %d", mt) or "built in (Dec 2026)") .. "  ")
    con:dechoLink(c(t.accent) .. "refresh", function() HL.refreshMaterials() end,
        "Re-read material lists", true)
    con:decho("\n")
end

function HL.toggle()
    HL.ensure()
    DRWindowManager.toggle("highlights")
    HL.render()
    if DRWindows and DRWindows.refreshMenu then DRWindows.refreshMenu() end
end

-- =========================================================
-- EVENTS / INIT
-- =========================================================

function HL.onTheme()
    HL.fitCache = {}
    HL.style()
    HL.render()
end

HL.themeHandler = registerAnonymousEventHandler("DRThemeChanged", "DRHighlights.onTheme")
if HL.bridgeHandler then killAnonymousEventHandler(HL.bridgeHandler) end
HL.bridgeHandler = registerAnonymousEventHandler("DRBridgeUpdated", "DRHighlights.onBridge")
if HL.changedHandler then killAnonymousEventHandler(HL.changedHandler) end
HL.changedHandler = registerAnonymousEventHandler("DRHighlightsChanged", function()
    HL.render()
    if DRUI and DRUI.updatePeople then DRUI.updatePeople(true) end
end)

HL.load()

if os.time() - ((HL.data.wiki or {}).time or 0) > HL.wikiDays * 86400 then
    tempTimer(15, function() HL.refreshWiki(true) end)
elseif not HL.data.wiki.titles then
    tempTimer(20, function() HL.refreshTitles(true) end)
end

if DRWindowManager and DRWindowManager.get("highlights") then HL.ensure() HL.style() end

cecho("\n<green>[DuskdreamGUI] <white>Highlights v" .. HL.version .. " loaded.\n")
