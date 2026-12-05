# One source for gui-help (DGHelp.lua) and README.txt.
# Each section: (key, title, subtitle, items); item = ('t', text) or ('r', command, description)

VERSION = "1.0.1"

SECTIONS = [
 ('install', 'Installing', None, [
  ('t', '1. In Mudlet, make a new profile named exactly after your character (YOURCHARNAME)'),
  ('t', '   (Lich opens Mudlet in the profile with the character\'s name).'),
  ('t', '2. In that profile, open the  Package Manager  (the Packages button),'),
  ('t', '   choose  Install from file,  and select  DuskdreamGUI.mpackage.'),
  ('t', '3. Copy the Lich scripts the interface uses into Lich (once):'),
  ('r', 'gui-install-lich', 'copies mudlet-bridge, mudlet-inv and mudlet-titles'),
  ('r', 'gui-install-lich <folder>', 'the same, if Lich isn\'t in a usual place, e.g.'),
  ('r', '', 'gui-install-lich C:\\Ruby4Lich5\\Lich5'),
 ]),
 ('lich', 'Setting up Lich for Mudlet', 'once, in the Lich login window', [
  ('t', 'Mudlet isn\'t one of Lich\'s built-in front ends, so it is added as a custom one:'),
  ('t', '1. Open Lich, go to  Manual Entry,  enter your account and password,'),
  ('t', '   click  Connect,  and pick your character.'),
  ('t', '2. Choose  Custom  and tick  Custom launch command.'),
  ('t', '3. Launch command (the path to your Mudlet.exe, then the profile name):'),
  ('t', '     "C:\\Users\\<you>\\AppData\\Local\\Mudlet\\Mudlet.exe" --profile YOURCHARNAME'),
  ('t', '   Working directory (the folder Mudlet.exe is in):'),
  ('t', '     C:\\Users\\<you>\\AppData\\Local\\Mudlet'),
  ('t', '   (Find Mudlet.exe by right-clicking your Mudlet shortcut > Open file location.)'),
  ('t', '4. Tick  Save this info for quick game entry  (and Mark as favorite), then Play.'),
  ('t', 'From then on, in  Saved Entry  click your Custom entry (YOURCHARNAME, DR Prime,'),
  ('t', 'Custom). Lich logs in and opens Mudlet in the YOURCHARNAME profile, attached.'),
 ]),
 ('start', 'Every login', None, [
  ('t', '1. In Lich,  Saved Entry,  click your Custom entry. Mudlet opens and attaches.'),
  ('t', '2. In the game, start the bridge (it feeds the sidebar and the windows):'),
  ('r', ';mudlet-bridge', 'start it'),
  ('t', '   Add mudlet-bridge to your Lich autostart list to skip this step.'),
  ('t', 'If Mudlet opened but didn\'t attach (the profile isn\'t named after the character,'),
  ('t', 'or you opened Mudlet yourself before Lich logged in):'),
  ('r', 'gui-connect [name]', 'fallback: attach to Lich by hand, e.g.  gui-connect YOURCHARNAME'),
  ('t', 'Also using the LichConnect package? It attaches instead, and its GemStone windows'),
  ('t', 'overlap this interface:'),
  ('r', 'gui-lichconnect off', 'turn those off (its connection keeps working), then'),
  ('r', '', 'reopen the profile.   gui-lichconnect on  undoes it'),
 ]),
 ('sidebar', 'The left sidebar', 'fed by ;mudlet-bridge', [
  ('t', 'Portrait, with name, race, guild and circle (see  gui-help portrait).'),
  ('t', 'Vitals: health, mana, concentration, stamina, spirit.'),
  ('t', 'Hands and the prepared spell; compass with the open exits; stance figure.'),
  ('t', 'Status icons: bleeding, stunned, webbed, dead and more.'),
  ('t', 'Injuries: the body doll. EW / IW / ES / IS switch between external and internal'),
  ('t', 'wounds and scars.'),
  ('t', 'Current location: room, room id, players (in their highlight colors) and creatures.'),
  ('t', 'Active spells with their time left.'),
  ('t', 'The lag dot (top right): green / amber / red reply time; counts up while a command'),
  ('t', 'waits for a reply. Hover for the average, click for the last ten.'),
  ('t', 'Buttons: Inventory, Windows, Themes.'),
 ]),
 ('windows', 'Windows', 'the Windows button, bottom of the sidebar', [
  ('t', 'Windows can be moved, resized and docked; Mudlet remembers where.'),
  ('r', 'ESP', 'thoughts, with channel tabs and colors; opens by itself'),
  ('r', 'Conversation / Whispers', 'copies of speech and whispers (main keeps the originals)'),
  ('r', 'Arrivals / Deaths', 'logons and deaths'),
  ('r', 'Atmospherics', 'ambient room messages'),
  ('r', 'Lich Scripts', 'the Lich scripts that are running'),
  ('r', 'Skills', 'skill ranks and learning'),
  ('r', 'Inventory', 'worn items; click a container to see inside (needs mudlet-inv)'),
  ('r', 'Titles', 'your titles, with Elanthipedia lookups (needs mudlet-titles)'),
  ('r', 'Highlights', 'highlight categories and colors (also: hl window)'),
 ]),
 ('themes', 'Themes', None, [
  ('t', 'The  Themes  button (bottom left) picks a theme. Every panel, window, icon and'),
  ('t', 'highlight color follows it; highlight colors are adjusted to stay readable.'),
 ]),
 ('highlights', 'Highlights', 'hl ...', [
  ('r', 'hl add <text> <category>', 'hl add YOURCHARNAME me    hl add titanese fabric'),
  ('r', 'hl remove <text>', 'remove a word or a player\'s category; turns off a material word'),
  ('r', 'hl on <word>', 'turn a material word back on'),
  ('r', 'hl guild <name> <guild>', 'set a player\'s guild (yours always wins)'),
  ('r', 'hl color <category> <#hex>', 'change a category\'s color'),
  ('r', 'hl color <guild> <#hex>', 'change a guild\'s color:  hl color paladin #9FB4E6'),
  ('r', 'hl new <category> [name]', 'a new category ("name" makes it a player category)'),
  ('r', 'hl list [category]', 'categories, or one category\'s entries'),
  ('r', 'hl materials [refresh]', 'material word counts, or re-read them from Elanthipedia'),
  ('r', 'hl refresh', 're-read player guilds from Elanthipedia'),
  ('r', 'hl window', 'the Highlights window'),
  ('t', 'Player colors: Spouse/Enemy > guild > your categories > Unknown.'),
  ('t', 'Guilds come from Elanthipedia, then LOOK ("a Human Barbarian"), then titles.'),
  ('t', 'Names seen in WHO, the room or ESP get the Unknown color until a guild is known.'),
  ('t', 'Every metal, wood, fabric, leather, bone, gem and stone is colored by type.'),
 ]),
 ('inventory', 'Inventory', None, [
  ('r', 'i / inv / inventory', 'your gear head to toe, by slot (hover for full names)'),
  ('r', 'inv raw', 'the game\'s own paragraph'),
  ('r', 'inv slots full', 'teaches the slots (costs roundtime); run once, and after gear changes'),
  ('t', 'The  Inventory  button opens the inventory window: worn items as a tree,'),
  ('t', 'containers open with a click (needs mudlet-inv).'),
 ]),
 ('portrait', 'Your portrait', None, [
  ('t', 'Put a picture named after the character in the profile\'s folder:'),
  ('t', '  <Mudlet profiles>/YOURCHARNAME/DuskdreamGUI_data/portraits/YOURCHARNAME.png'),
  ('t', '(PNG, first name with a capital first letter.)'),
  ('t', 'Shape: portrait, about 112 x 140 pixels (4:5). Bigger pictures are scaled down;'),
  ('t', 'other shapes are stretched, so crop to 4:5 first.'),
  ('t', 'It shows the next time the sidebar refreshes; to show it right away:'),
  ('r', 'lua DRUI.updatePortrait()', ''),
 ]),
 ('problems', 'Fixing problems', None, [
  ('r', 'Sidebar frozen', 'is the bridge running?  ;list   then  ;mudlet-bridge'),
  ('r', '', 'another script may have paused it:  ;unpause mudlet-bridge'),
  ('r', 'Mudlet didn\'t attach', 'is the profile named after the character? then  gui-connect YOURCHARNAME'),
  ('r', 'Lich scripts missing', 'gui-install-lich   (or  gui-install-lich <Lich folder>)'),
  ('r', 'GemStone windows showing', 'LichConnect is installed:  gui-lichconnect off'),
  ('r', 'Inventory window empty', 'needs mudlet-inv (gui-install-lich) and the bridge'),
  ('r', 'Highlights odd', 'hl list  /  hl remove <word>  /  hl color ...'),
  ('t', 'Settings live in the profile\'s DuskdreamGUI_data folder (kept if the package'),
  ('t', 'is removed).'),
 ]),
 ('credits', 'Credits', None, [
  ('t', 'If you need help, contact Fahrein.'),
  ('t', 'DuskdreamGUI builds on the work of others:'),
  ('r', 'Lich (Elanthia Online)', 'the scripting engine the Lich scripts run on; mudlet-inv uses'),
  ('r', '', 'Lich\'s DragonRealms helpers. https://github.com/elanthia-online'),
  ('r', 'LichConnect', 'showed how Mudlet attaches to a Lich session (Lich\'s session'),
  ('r', '', 'file); DuskdreamGUI attaches the same way'),
  ('r', 'Mudlet', 'the client, and its Geyser interface toolkit. https://www.mudlet.org'),
  ('r', 'Elanthipedia', 'player guilds, guild titles and material lists, read through its'),
  ('r', '', 'public API. https://elanthipedia.play.net'),
  ('r', 'Wrayth', 'the layout and features it is modeled on; the starting highlight'),
  ('r', '', 'colors are adapted from Wrayth settings'),
  ('t', 'DragonRealms, Wrayth and Elanthipedia belong to Simutronics; DuskdreamGUI is a'),
  ('t', 'fan-made project, not affiliated with or endorsed by Simutronics.'),
 ]),
]

COMMANDS = [
 ('gui-help [section]', 'this help; gui-help all for everything'),
 ('gui-install-lich [folder]', 'copy the Lich scripts into Lich'),
 ('gui-connect [name]', 'fallback: attach to Lich by hand'),
 ('gui-lichconnect on|off', 'LichConnect\'s GemStone windows (if it is installed)'),
 ('hl ...', 'highlights  (gui-help highlights)'),
 ('inv / inv raw', 'sorted inventory  (gui-help inventory)'),
]


def lua_str(s):
    return '"' + s.replace('\\', '\\\\').replace('"', '\\"') + '"'


def lua():
    out = ['-- Generated from helpdoc.py (the README has the same text).',
           'DuskdreamGUI = DuskdreamGUI or {}', 'local DG = DuskdreamGUI',
           'DG.helpVersion = ' + lua_str(VERSION), 'DG.helpData = {']
    for key, title, sub, items in SECTIONS:
        parts = []
        for it in items:
            if it[0] == 't':
                parts.append('{"t", %s}' % lua_str(it[1]))
            else:
                parts.append('{"r", %s, %s}' % (lua_str(it[1]), lua_str(it[2])))
        out.append('  {key = %s, title = %s, sub = %s, items = {\n    %s\n  }},' % (
            lua_str(key), lua_str(title), lua_str(sub) if sub else 'nil', ',\n    '.join(parts)))
    out.append('}')
    out.append('DG.helpCommands = {')
    for c, d in COMMANDS:
        out.append('  {%s, %s},' % (lua_str(c), lua_str(d)))
    out.append('}')
    return '\n'.join(out) + '\n'


def readme():
    lines = ['DuskdreamGUI %s - a DragonRealms interface for Mudlet, played through Lich' % VERSION,
             'by Fahrein',
             '=' * 74, '',
             'The same text is in Mudlet: type  gui-help  (or  gui-help <section>).', '']
    for key, title, sub, items in SECTIONS:
        lines.append(title.upper() + (('   (' + sub + ')') if sub else ''))
        lines.append('-' * len(title))
        for it in items:
            if it[0] == 't':
                lines.append('  ' + it[1])
            else:
                lines.append('  %-30s %s' % (it[1], it[2]))
        lines.append('')
    lines.append('COMMANDS')
    lines.append('--------')
    for c, d in COMMANDS:
        lines.append('  %-30s %s' % (c, d))
    lines.append('')
    lines.append('The lich/ folder in this package holds the scripts gui-install-lich copies.')
    return '\r\n'.join(lines) + '\r\n'


if __name__ == '__main__':
    import sys
    d = sys.argv[1]
    open(d + '/DGHelpData.lua', 'w').write(lua())
    open(d + '/README.txt', 'w', newline='').write(readme())



def _md_inline(text):
    """Two spaces around a part mark something to type or click: make it **bold**."""
    import re
    parts = re.split(r'\s{2,}', text)
    out = []
    for n, part in enumerate(parts):
        part = part.replace('<', '&lt;').replace('>', '&gt;') if not part.startswith('`') else part
        out.append(('**%s**' % part) if n % 2 == 1 and part else part)
    return ' '.join(x for x in out if x)


def _md_cell(text):
    import re
    text = text.replace('|', '\\|')
    # commands and paths inside descriptions become code
    text = re.sub(r'(?<!\S)((?:gui-|;|hl |lua )[^\s,)]*(?: [^\s,)]+)*)', lambda m: '`%s`' % m.group(1), text) if False else text
    return _md_inline(text)


def markdown():
    md = ['# DuskdreamGUI', '',
          'A Wrayth-style DragonRealms interface for [Mudlet](https://www.mudlet.org), played through Lich.', '',
          '**Download:** get `DuskdreamGUI.mpackage` from the [latest release](../../releases/latest). '
          'It includes the Lich scripts it needs (also in the [`lich/`](lich) folder).', '',
          'The same text is in Mudlet: type `gui-help` (or `gui-help <section>`).', '']
    for key, title, sub, items in SECTIONS:
        md.append('## ' + title + ((' — ' + sub) if sub else ''))
        md.append('')
        paras = []
        table = []

        def flush_table():
            if table:
                paras.append('| | |\n|---|---|\n' + '\n'.join(table))
                table.clear()

        for it in items:
            if it[0] == 'r':
                desc = it[2]
                if desc.startswith(('gui-', ';', 'lua ')) and '  ' not in desc:
                    desc = '`%s`' % desc
                desc = _md_inline(desc.replace('|', '\\|'))
                if not it[1] and table:
                    # a continuation row: add to the row above
                    table[-1] = table[-1][:-2] + ' ' + desc + ' |'
                    continue
                cmd = it[1] if key == 'credits' else ('`%s`' % it[1])
                table.append('| %s | %s |' % (cmd.replace('|', '\\|'), desc))
                continue
            flush_table()
            raw = it[1]
            indent = len(raw) - len(raw.lstrip())
            text = raw.strip()
            if indent >= 4 and (text.startswith('"') or text.startswith('C:\\') or text.startswith('<')):
                paras.append('`%s`' % text)
            elif paras and not paras[-1].startswith(('| ', '`')) and (
                    indent > 0 or (text[:1].islower() and not paras[-1].rstrip().endswith(('.', ':')))):
                paras[-1] += ' ' + _md_inline(text)
            else:
                paras.append(_md_inline(text))
        flush_table()
        md.append('\n\n'.join(paras))
        md.append('')
    md.append('## Commands')
    md.append('')
    md.append('| | |\n|---|---|')
    for c, d in COMMANDS:
        md.append('| `%s` | %s |' % (c.replace('|', '\\|'), d))
    md += ['', '## License', '', 'MIT — see [LICENSE](LICENSE).', '']
    return '\n'.join(md)
