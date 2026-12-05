"""Minimal span-based editor for Mudlet profile XML.

Keeps the file's own formatting: edits are text splices located by
walking the tag structure. Script/trigger bodies are entity-escaped
in Mudlet saves, so only real tags appear as '<...>'.
"""
import re

TAG = re.compile(r'<(/?)([A-Za-z_][\w\-.]*)((?:\s+[^\s=/>]+\s*=\s*(?:"[^"]*"|\'[^\']*\'))*)\s*(/?)>')


def esc(text):
    return text.replace('&', '&amp;').replace('<', '&lt;').replace('>', '&gt;')


def unesc(text):
    return (text.replace('&lt;', '<').replace('&gt;', '>')
                .replace('&quot;', '"').replace('&apos;', "'").replace('&amp;', '&'))


class Node:
    __slots__ = ('tag', 'start', 'end', 'open_end', 'close_start', 'children', 'parent', 'name')

    def __init__(self, tag, start, open_end, parent):
        self.tag, self.start, self.open_end, self.parent = tag, start, open_end, parent
        self.end = self.close_start = None
        self.children = []
        self.name = None


def parse(s):
    root = Node('#root', 0, 0, None)
    stack = [root]
    for m in TAG.finditer(s):
        if s.startswith('<?', m.start()) or s.startswith('<!', m.start()):
            continue
        closing, tag, _, selfclose = m.group(1), m.group(2), m.group(3), m.group(4)
        if closing:
            node = stack.pop()
            assert node.tag == tag, (node.tag, tag, m.start())
            node.close_start, node.end = m.start(), m.end()
        else:
            node = Node(tag, m.start(), m.end(), stack[-1])
            stack[-1].children.append(node)
            if selfclose:
                node.close_start = node.end = m.end()
            else:
                stack.append(node)
    root.end = len(s)
    # names
    def walk(n):
        for c in n.children:
            if c.tag == 'name' and n.name is None and c.close_start is not None:
                n.name = unesc(s[c.open_end:c.close_start])
            walk(c)
    walk(root)
    return root


ITEM_TAGS = {'Script', 'ScriptGroup', 'Trigger', 'TriggerGroup', 'Alias', 'AliasGroup',
             'Key', 'KeyGroup', 'Timer', 'TimerGroup', 'Action', 'ActionGroup'}


def find(root, package, *names):
    """Find an item by its name path inside a package, e.g.
    find(root, 'TriggerPackage', 'LichConnect', 'GemStoneIV', 'Links')."""
    pkg = None
    for c in root.children:
        if c.tag == 'MudletPackage':
            for p in c.children:
                if p.tag == package:
                    pkg = p
    assert pkg is not None, package
    node = pkg
    for name in names:
        matches = [c for c in node.children if c.tag in ITEM_TAGS and c.name == name]
        assert len(matches) == 1, (package, names, name, len(matches))
        node = matches[0]
    return node


def child(node, tag):
    for c in node.children:
        if c.tag == tag:
            return c
    return None


def line_start(s, pos):
    return s.rfind('\n', 0, pos) + 1


def line_end(s, pos):
    e = s.find('\n', pos)
    return len(s) if e < 0 else e + 1


class Doc:
    def __init__(self, text):
        self.s = text

    @property
    def root(self):
        return parse(self.s)

    def node(self, package, *names):
        return find(self.root, package, *names)

    def set_script(self, package, names, code):
        n = self.node(package, *names)
        sc = child(n, 'script')
        assert sc is not None
        self.s = self.s[:sc.open_end] + esc(code) + self.s[sc.close_start:]

    def get_script(self, package, names):
        n = self.node(package, *names)
        sc = child(n, 'script')
        return unesc(self.s[sc.open_end:sc.close_start])

    def set_name(self, package, names, new):
        n = self.node(package, *names)
        nm = child(n, 'name')
        self.s = self.s[:nm.open_end] + esc(new) + self.s[nm.close_start:]

    def set_patterns(self, package, names, patterns, kinds):
        n = self.node(package, *names)
        rl = child(n, 'regexCodeList')
        pl = child(n, 'regexCodePropertyList')
        indent = self.s[line_start(self.s, rl.start):rl.start]
        body_rl = ''.join(f'\n{indent}\t<string>{esc(p)}</string>' for p in patterns) + f'\n{indent}'
        body_pl = ''.join(f'\n{indent}\t<integer>{k}</integer>' for k in kinds) + f'\n{indent}'
        # property list comes after code list: edit it first
        self.s = (self.s[:pl.start] + f'<regexCodePropertyList>{body_pl}</regexCodePropertyList>'
                  + self.s[pl.end:])
        n = self.node(package, *names)
        rl = child(n, 'regexCodeList')
        self.s = self.s[:rl.start] + f'<regexCodeList>{body_rl}</regexCodeList>' + self.s[rl.end:]

    def delete(self, package, *names):
        n = self.node(package, *names)
        a, b = line_start(self.s, n.start), line_end(self.s, n.end - 1)
        self.s = self.s[:a] + self.s[b:]

    def extract(self, package, *names):
        """Text of an item (whole lines), without removing it."""
        n = self.node(package, *names)
        a, b = line_start(self.s, n.start), line_end(self.s, n.end - 1)
        return self.s[a:b]

    def insert_after(self, package, names, text):
        n = self.node(package, *names)
        b = line_end(self.s, n.end - 1)
        self.s = self.s[:b] + text + self.s[b:]

    def insert_before(self, package, names, text):
        n = self.node(package, *names)
        a = line_start(self.s, n.start)
        self.s = self.s[:a] + text + self.s[a:]

    def first_item(self, package):
        root = self.root
        for c in root.children:
            if c.tag == 'MudletPackage':
                for p in c.children:
                    if p.tag == package:
                        items = [x for x in p.children if x.tag in ITEM_TAGS]
                        return items[0] if items else None


def reindent(block, levels):
    """Shift a whole-lines block left (negative) or right by tab levels."""
    out = []
    for ln in block.splitlines(keepends=True):
        if levels < 0:
            k = 0
            while k < -levels and ln.startswith('\t'):
                ln = ln[1:]
                k += 1
        elif ln.strip():
            ln = '\t' * levels + ln
        out.append(ln)
    return ''.join(out)


def script_xml(name, code, indent=3, active=True):
    t = '\t' * indent
    return (f'{t}<Script isActive="{"yes" if active else "no"}" isFolder="no">\n'
            f'{t}\t<name>{esc(name)}</name>\n'
            f'{t}\t<packageName></packageName>\n'
            f'{t}\t<script>{esc(code)}</script>\n'
            f'{t}\t<eventHandlerList />\n'
            f'{t}</Script>\n')


TRIGGER_ATTRS = ('isTempTrigger="no" isMultiline="no" isPerlSlashGOption="no" '
                 'isColorizerTrigger="no" isFilterTrigger="no" isSoundTrigger="no" '
                 'isColorTrigger="no" isColorTriggerFg="no" isColorTriggerBg="no"')


def trigger_xml(name, code, patterns, kinds, indent=2, children='', group=False):
    t = '\t' * indent
    tag = 'TriggerGroup' if group else 'Trigger'
    pats = ''.join(f'\n{t}\t\t<string>{esc(p)}</string>' for p in patterns)
    props = ''.join(f'\n{t}\t\t<integer>{k}</integer>' for k in kinds)
    rl = f'<regexCodeList>{pats}\n{t}\t</regexCodeList>' if patterns else '<regexCodeList />'
    pl = f'<regexCodePropertyList>{props}\n{t}\t</regexCodePropertyList>' if kinds else '<regexCodePropertyList />'
    return (f'{t}<{tag} isActive="yes" isFolder="{"yes" if group else "no"}" {TRIGGER_ATTRS}>\n'
            f'{t}\t<name>{esc(name)}</name>\n'
            f'{t}\t<script>{esc(code)}</script>\n'
            f'{t}\t<triggerType>0</triggerType>\n'
            f'{t}\t<conditonLineDelta>0</conditonLineDelta>\n'
            f'{t}\t<mStayOpen>0</mStayOpen>\n'
            f'{t}\t<mCommand></mCommand>\n'
            f'{t}\t<packageName></packageName>\n'
            f'{t}\t<mFgColor>#ff0000</mFgColor>\n'
            f'{t}\t<mBgColor>#ffff00</mBgColor>\n'
            f'{t}\t<mSoundFile></mSoundFile>\n'
            f'{t}\t<colorTriggerFgColor>#000000</colorTriggerFgColor>\n'
            f'{t}\t<colorTriggerBgColor>#000000</colorTriggerBgColor>\n'
            f'{t}\t{rl}\n'
            f'{t}\t{pl}\n'
            f'{children}'
            f'{t}</{tag}>\n')
