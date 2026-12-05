"""Builds dist/DuskdreamGUI.mpackage.   python build/build.py"""
import sys, os, zipfile, time
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
sys.path.insert(0, HERE)
import mudletxml as mx

import helpdoc
OUT = os.path.join(ROOT, 'src') + '/'

# gui-help data and the README come from build/helpdoc.py
open(OUT + 'DGHelp.lua', 'w', encoding='utf-8').write(
    helpdoc.lua() + open(OUT + 'DGHelpRender.lua', encoding='utf-8').read())
esc = mx.esc


def code(name):
    return open(OUT + name + '.lua', encoding='utf-8').read()


def script(name, body, indent):
    return mx.script_xml(name, body, indent=indent)


def script_group(name, children, indent):
    t = '\t' * indent
    return (f'{t}<ScriptGroup isActive="yes" isFolder="yes">\n'
            f'{t}\t<name>{esc(name)}</name>\n'
            f'{t}\t<packageName></packageName>\n'
            f'{t}\t<script></script>\n'
            f'{t}\t<eventHandlerList />\n'
            f'{children}'
            f'{t}</ScriptGroup>\n')


def alias(name, regex, body, indent=2):
    t = '\t' * indent
    return (f'{t}<Alias isActive="yes" isFolder="no">\n'
            f'{t}\t<name>{esc(name)}</name>\n'
            f'{t}\t<script>{esc(body)}</script>\n'
            f'{t}\t<command></command>\n'
            f'{t}\t<packageName></packageName>\n'
            f'{t}\t<regex>{esc(regex)}</regex>\n'
            f'{t}</Alias>\n')


def alias_group(name, children, indent=1):
    t = '\t' * indent
    return (f'{t}<AliasGroup isActive="yes" isFolder="yes">\n'
            f'{t}\t<name>{esc(name)}</name>\n'
            f'{t}\t<script></script>\n'
            f'{t}\t<command></command>\n'
            f'{t}\t<packageName></packageName>\n'
            f'{t}\t<regex></regex>\n'
            f'{children}'
            f'{t}</AliasGroup>\n')


# ---------------------------------------------------------------- scripts
interface = ''.join(script(n, code(n), 3) for n in [
    'DRThemeManager', 'DRIcons', 'DRWindowManager', 'DRStreams', 'DRWindows', 'DRWiki',
    'DRHighlights', 'DRInvFormat', 'DRThemeSelector', 'DRRoundtime', 'DRLatency'])
panels = ''.join(script(label, code(f), 3) for label, f in [
    ('Vitals Panel', 'Vitals_Panel'), ('Skills Window', 'Skills_Window'), ('DRStatus', 'DRStatus'),
    ('DRInventory', 'DRInventory'), ('DRTitles', 'DRTitles')])
scripts = script_group('DuskdreamGUI',
                       script('DuskdreamGUI Core', code('DGCore'), 2) +
                       script('DuskdreamGUI Help', code('DGHelp'), 2) +
                       script_group('Interface', interface, 2) +
                       script_group('Panels', panels, 2), 1)

# ---------------------------------------------------------------- triggers (order matters)
T = []
T.append(mx.trigger_xml('DG Stream Router',
    '-- Routes stream text to its window (DRStreams). Keep first.\nif DRStreams and DRStreams.onLine then DRStreams.onLine() end\n',
    ['^'], [1], indent=2))
T.append(mx.trigger_xml('DG Inventory Format',
    '-- Sorted inventory and slot learning (DRInvFormat).\nif DRInvFormat and DRInvFormat.onLine then DRInvFormat.onLine() end\n',
    ['^'], [1], indent=2))
T.append(mx.trigger_xml('DG Cleanup',
    '-- Removes game data tags (the bridge supplies that data).\nif DuskdreamGUI and DuskdreamGUI.cleanup then DuskdreamGUI.cleanup() end\n',
    ['^'], [1], indent=2))
T.append(mx.trigger_xml('DG Links and Colors',
    '-- Clickable game links, then speech/whisper/thought colors and bold text.\n'
    'if DuskdreamGUI and DuskdreamGUI.links then DuskdreamGUI.links() end\n'
    'if DRStreams then\n'
    '  if DRStreams.applyPresets then DRStreams.applyPresets() end\n'
    '  if DRStreams.applyBold then DRStreams.applyBold() end\n'
    'end\n',
    ['^'], [1], indent=2))
T.append(mx.trigger_xml('DG Final Cleanup',
    '-- Removes the remaining tags and turns &gt; and friends into symbols.\nif DuskdreamGUI and DuskdreamGUI.final then DuskdreamGUI.final() end\n',
    ['^'], [1], indent=2))
T.append(mx.trigger_xml('DG Bridge',
    '-- Data from ;mudlet-bridge (hidden).\nif DuskdreamGUI and DuskdreamGUI.bridge then DuskdreamGUI.bridge(matches[2]) end\n',
    [r'^\[.*?: DRBRIDGE:(.*)\]$'], [1], indent=2))
T.append(mx.trigger_xml('DG Highlights',
    '-- Highlights, player names and guild colors (DRHighlights). Keep last.\nif DRHighlights and DRHighlights.apply then DRHighlights.apply() end\n',
    ['^'], [1], indent=2))
triggers = mx.trigger_xml('DuskdreamGUI', '', [], [], indent=1, children=''.join(T), group=True)

# ---------------------------------------------------------------- aliases
A = ''.join([
    alias('gui-help', r'^gui-help(?:\s+(.*))?$', 'DuskdreamGUI.help(matches[2])'),
    alias('gui-install-lich', r'^gui-install-lich(?:\s+(.*))?$', 'DuskdreamGUI.installLich(matches[2])'),
    alias('gui-lichconnect', r'^gui-lichconnect(?:\s+(.*))?$', 'DuskdreamGUI.lichConnect(matches[2])'),
    alias('gui-connect', r'^gui-connect(?:\s+(.*))?$', 'DuskdreamGUI.connect(matches[2])'),
    alias('hl', r'^hl(?:\s+(.*))?$', 'DRHighlights.command(matches[2] or "")'),
    alias('inv', r'^(i|inv|inventory)(?:\s+(raw))?$',
          'if DRInvFormat and DRInvFormat.request then\n  DRInvFormat.request(matches[2] == "raw")\nelse\n  send(matches[1])\nend'),
])
aliases = alias_group('DuskdreamGUI', A)

xml = ('<?xml version="1.0" encoding="UTF-8"?>\n<!DOCTYPE MudletPackage>\n<MudletPackage version="1.001">\n'
       f'\t<TriggerPackage>\n{triggers}\t</TriggerPackage>\n'
       '\t<TimerPackage />\n'
       f'\t<AliasPackage>\n{aliases}\t</AliasPackage>\n'
       '\t<ActionPackage />\n'
       f'\t<ScriptPackage>\n{scripts}\t</ScriptPackage>\n'
       '\t<KeyPackage />\n'
       '\t<HelpPackage>\n\t\t<helpURL></helpURL>\n\t</HelpPackage>\n'
       '</MudletPackage>\n')

config = f'''mpackage = [[DuskdreamGUI]]
author = [[Fahrein]]
icon = [[]]
title = [[DuskdreamGUI - a DragonRealms interface for Mudlet + Lich]]
description = [[A Wrayth-style DragonRealms interface for Mudlet, played through Lich: themed sidebar (vitals, hands, compass, stance, injuries, status icons, people, active spells, lag dot), windows (ESP with channel tabs, conversation, whispers, arrivals, deaths, atmospherics, Lich scripts, skills, inventory, titles), highlights with player guild colors and materials, and a sorted inventory.

After installing: type gui-help. Run gui-install-lich once to copy the Lich scripts, then ;mudlet-bridge in the game.]]
version = [[1.0.1]]
created = "{time.strftime('%Y-%m-%dT%H:%M:%S')}"
'''

DIST = os.path.join(ROOT, 'dist') + '/'
os.makedirs(DIST, exist_ok=True)
open(DIST + 'DuskdreamGUI.xml', 'w', encoding='utf-8').write(xml)
import xml.dom.minidom
xml.dom.minidom.parse(DIST + 'DuskdreamGUI.xml')

LICH = os.path.join(ROOT, 'lich') + '/'
target = DIST + 'DuskdreamGUI.mpackage'
with zipfile.ZipFile(target, 'w', zipfile.ZIP_DEFLATED) as z:
    z.writestr('config.lua', config)
    z.write(DIST + 'DuskdreamGUI.xml', 'DuskdreamGUI.xml')
    for f in ['mudlet-bridge.lic', 'mudlet-inv.lic', 'mudlet-titles.lic']:
        z.write(LICH + f, 'lich/' + f)
    z.writestr('README.txt', helpdoc.readme())
    z.writestr('LICENSE.txt', open(os.path.join(ROOT, 'LICENSE'), encoding='utf-8').read())
print('built', target, os.path.getsize(target))
