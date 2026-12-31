#!/usr/bin/env python3
"""Render the Haft visual design frames in `src/*.txt` to SVG and the Markdown pages that embed them.

    python3 docs/design/render.py          # rewrite curated SVG directories and Markdown pages
    python3 docs/design/render.py --check  # exit 1 if any committed file differs from deterministic output

Standard library only. A frame is rows of `tone text`; colours come from the closed Swiss Grid
semantic palette in `palette.md` (Obsidian Graphite `#131417` dark and Cotton Paper `#FAFAFB` light).
Each monospace `<tspan>` is placed at its exact cell coordinate so columns align in every browser.
"""
from html import escape as e, unescape
from html.parser import HTMLParser
from pathlib import Path
import re
import sys

HERE = Path(__file__).resolve().parent

# The dark palette (see palette.md, Crisp Swiss Grid — Obsidian Graphite).
PAL = {
    'bg': '#131417', 'line': '#2A2D36', 'fg': '#E5E7EC', 'hi': '#F5F6F9',
    'dim': '#858B98', 'f': '#505562', 'ac': '#F05D3B', 'am': '#D4A366',
    'ok': '#4EC07A', 'err': '#F4586A', 'warn': '#EAB642', 'ho': '#7E9EF0',
    'add': '#C3F0D4', 'del': '#FFCFD5',
    'on': '#F5F6F9',
    'code': '#66C5DB', 'h1': '#5A392E', 'h2': '#9C4E38', 'h3': '#D96848',
}
# A light terminal (Cotton Paper canvas): ground and plain text come from the terminal.
LIGHT = {'bg': '#FAFAFB', 'line': '#D8DCE3', 'fg': '#16181D', 'hi': '#16181D'}
# Native Cotton Paper light table: every word tone meets >= 4.5:1 WCAG contrast on white.
PAPER = {
    'dim': '#5C6370', 'f': '#979EAB', 'ac': '#BD3212', 'am': '#925510',
    'ok': '#18713E', 'err': '#CA2036', 'warn': '#865A00', 'ho': '#3557C7',
    'add': '#134B2B', 'del': '#821525', 'on': '#16181D',
    'code': '#1A6D82', 'h1': '#E8C4B8', 'h2': '#DC8A72', 'h3': '#CE5432',
}
FILL = {'u': '#1B1D22', 'sel': '#23262E', 'add': '#163022', 'del': '#3D1C22', 'leaf': '#181A1F', 'leafsel': '#24272F'}
PAPER_FILL = {'u': '#EFF1F5', 'sel': '#E4E8F0', 'add': '#E4F4EB', 'del': '#FCE6E9', 'leaf': '#F3F5F8', 'leafsel': '#E6E9F0'}
DARK = dict(PAL)
TAB = {
    'here': ('#F05D3B', '#131417', True), 'danger': ('#F4586A', '#131417', True),
    'wait': ('#24272F', '#D5D8E0', False),
    'yes': ('#163022', '#C3F0D4', False), 'no': ('#3D1C22', '#FFCFD5', False),
    'leaf': ('#181A1F', '#F5F6F9', True), 'open': ('#EAB642', '#131417', True),
}
PAPER_TAB = {
    'here': ('#BD3212', '#FFFFFF', True), 'danger': ('#CA2036', '#FFFFFF', True),
    'wait': ('#E6E9F0', '#16181D', False),
    'yes': ('#DCF1E5', '#134B2B', False), 'no': ('#FCE6E9', '#821525', False),
    'leaf': ('#E6E9F0', '#16181D', True), 'open': ('#EAB642', '#16181D', True),
}
MODES = {'m1': 'CONFIRM', 'm2': 'AUTO', 'm3': 'FLOW', 'm4': 'OPEN'}
FONT = "ui-monospace, SFMono-Regular, Menlo, Consolas, 'DejaVu Sans Mono', 'Noto Sans Symbols 2', 'Segoe UI Symbol', monospace"
SHEET = '#0C0D10'
CW, LH, PAD, SIZE = 8.4, 22, 18, 14

WIDTH = 100
BASE = {'p': '', 'c': '', 'w': '', 'a': '', 'h': '', 'r': 'err', 'y': 'warn', 'd': 'dim', 'g': 'ok', 'q': 'am', '-': 'del', '+': 'add'}
MARK = {'c': 'ok', 'w': 'am', 'r': 'err', 'h': 'ho'}
ACTS = re.compile(r'\{([/@][^{}\s]+)\}')
GUTTER = re.compile(r'^\s*(?:(?:[⎿●◆✗❯▸·○?+*>x]|\|_|<>) )?')
CHILD = re.compile(r'^\w+ │ ')
HEAD = re.compile(r'^(●|◆|\*|<>) (\w+)(\([^)]*\))(.*)$')
AGENT = re.compile(r'^([▸❯]?)(\s*)([●○✓✗]) (\S+)(\s+)(.*?)(✉ .*)?$')
OPTION = re.compile(r'^([▸❯]| ) (\[?\d[\].](?: \[[x ]\])?) (.*?)(  +.*| · .*)?$')
TO = re.compile(r'❯ (To \S+(?: ✉)?) │ ?(.*)')
LIST = re.compile(r'^([▸❯]|-| ) (.*?)(  +.*)?$')
GLYPH = {'●': 'ok', '○': 'f', '✓': 'ok', '✗': 'err'}


def wrap(text, width):
    if len(text) <= width:
        return [text]
    indent = ' ' * GUTTER.match(text).end()
    rows_, row, first = [], '', True
    for word in text.split(' '):
        if first:
            row, first = word, False
        elif row.strip() and len(row) + 1 + len(word) > width:
            rows_.append(row)
            row = indent + word
        else:
            row += ' ' + word
    return rows_ + [row]


def i(cls, text):
    return f'<i class="{cls}">{e(text)}</i>' if cls else e(text)


def first_row(tone, row):
    pad, body = row[:len(row) - len(row.lstrip(' '))], row.lstrip(' ')
    base = BASE[tone]
    if tone in '-+':
        return base, e(body)
    if tone == 'a' and (m := AGENT.match(row)):
        focus, lead, glyph, name, gap, doing, mail = m.groups()
        who = f'<b>{e(name)}</b>' if glyph == '●' else i('am' if glyph == '○' else 'dim', name)
        head = f'{focus and i("ac", focus)}{lead}{i(GLYPH[glyph], glyph)} {who}{gap}{i("dim", doing)}{i("ac", mail) if mail else ""}'
        return ('sel' if focus else ''), head
    if body[:2] in ('⎿ ', '|_'):
        return base, f'{pad}{i("f", body[:2].strip())}{e(body[len(body[:2].strip()):])}'
    if tone in MARK and (m := HEAD.match(body)):
        glyph, name, args, rest = m.groups()
        return '', f'{pad}{i(MARK[tone], glyph)} <b>{name}</b>{e(args)}{i("dim", rest)}'
    if tone == 'c' and body[:2] in ('❯ ', '> '):
        return 'u', f'{i("dim", body[0])}{e(body[1:])}'
    if tone == 'p' and (m := TO.match(body)):
        return '', f'{i("ac", "❯")} {i("am", m[1])}{i("f", " │ ")}{e(m[2])}'
    if tone == 'p' and body[:2] in ('▸ ', '● ', '* ', '❯ ', '> '):
        words = ACTS.sub(lambda m: i('ac' if m[1].startswith('/') else 'ho', m[1]), e(body[1:]))
        return '', f'{pad}{i("ac", body[0])}{words}'
    return base, e(row)


def paint(tone, text, width):
    child = CHILD.match(text)
    if child:
        out = []
        for cls, row in paint(tone, text[child.end():], width - child.end()):
            out.append(('', i('f', child.group()) + (f'<span class="{cls}">{row}</span>' if cls else row)))
        return out
    lines = wrap(text, width)
    if any(len(row) > width for row in lines):
        raise SystemExit(f'a row that cannot wrap is over {width} cells: {text!r}')
    cls, head = first_row(tone, lines[0])
    return [(cls, head)] + [(cls, e(row)) for row in lines[1:]]


def status(tone, text, width):
    left, _, right = text.partition('{>}')
    fields = left.split(' · ')
    moved = 'policy moved' in left
    if tone == 'o':
        segs = [('', '  ')]
        for n, field in enumerate(f for f in fields if f):
            segs.append(('', '  ' if n else ''))
            warns = field in ('not a repository', 'your home folder, not a project')
            segs.append(('warn' if warns else 'fg' if n == 0 else 'dim', field))
    elif tone == 's':
        segs = [('', '  ')]
        for n, field in enumerate(fields):
            if n:
                segs.append(('', '  '))
            if n == 0:
                segs.append(('hi', field))
            elif field.startswith('ctx ') and field.endswith('%-'):
                segs.append(('', 'CTX ' + field[4:-1]))
            elif field.startswith('ctx ') and field.endswith('%'):
                segs += [('', 'CTX ' + field[4:] + ' '), ('meter:' + field[4:-1], ' ' * 8)]
            elif field.startswith('owes') or 'uncertain' in field or field.endswith('%'):
                segs.append(('warn', field))
            elif field == 'confirm':
                segs.append(('ho', 'CONFIRM'))
            elif field == 'auto':
                segs.append(('ok', 'AUTO'))
            else:
                segs.append(('', field))
    else:
        segs = [('', '  '), ('warn' if 'owed' in fields[0] else 'dim', fields[0])]
        if fields[1:]:
            segs.append(('dim', '   ' + '   '.join(fields[1:])))
    used = sum(len(t) for _, t in segs)
    if right:
        segs += [('', ' ' * max(2, width - used - len(right))), ('dim', right)]
    out, room = '', width
    for cls, t in segs:
        if len(t) > room:
            t = t[:room - 1] + '…'
        room -= len(t)
        out += e(t) if moved and not cls.startswith('meter') else i(cls, t)
        if not room:
            break
    return 'err' if moved else 'dim', out


def box(text, width=WIDTH):
    edge, body = text[:1], text[2:]
    if edge == '├':
        return '', i('f', '├─' + '─' * (width - 2))
    if len(body) + 3 > width:
        raise SystemExit(f'a box row is over {width} cells: {text!r}')
    if edge in ('┌', '╭'):
        title, _, right = body.partition('{>}')
        gap = ' ' * (width - 3 - len(title) - len(right))
        return '', f'{i("f", "┌─ ")}{i("warn" if title[:1] == "!" else "ac", title)}{gap}{i("dim", right)}'
    if edge in ('└', '╰'):
        return '', i('f', '└─ ') + i('dim', body)
    if m := OPTION.match(body):
        focus, number, label, says = m.groups()
        focused = focus in ('▸', '❯')
        row = f'{i("ac", "▸") if focused else " "} {i("dim", number)} {e(label)}{i("dim", says or "")}'
        return ('sel' if focused else ''), i('f', '│  ') + row
    if body[:2] == '$ ':
        return '', f'{i("f", "│  ")}{i("dim", "$")} <b>{e(body[2:])}</b>'
    return '', i('f', '│  ') + (i('dim', body) if body[:2] == '· ' else e(body))


def listrow(text, width):
    if len(text) > width:
        raise SystemExit(f'a list row is over {width} cells: {text!r}')
    mark, label, rest = LIST.match(text).groups()
    rest = rest or ''
    if mark == '-':
        return '', '  ' + i('dim', label + rest)
    focused = mark in ('▸', '❯')
    label = i('ac', label) if label[:1] == '/' else e(label)
    return ('sel' if focused else ''), f'{i("ac", "▸") if focused else " "} {label}{i("dim", rest)}'


CELLS = re.compile(r'([▰▪▁▃▅▇]+)|([▱▫]+)')


def meter(text, width):
    if len(text) > width:
        raise SystemExit(f'a meter row is over {width} cells: {text!r}')
    out, at = '', 0
    for m in CELLS.finditer(text):
        out += e(text[at:m.start()]) + i('am' if m[1] else 'f', m[0])
        at = m.end()
    return 'dim', out + e(text[at:])


MARKS = re.compile(r'\*\*(.+?)\*\*|(`)')


def marked(text, width):
    pad, body = text[:len(text) - len(text.lstrip(' '))], text.lstrip(' ')
    shown = len(text) if body[:2] in ('│ ', '┆ ') else len(text) - 4 * len(re.findall(r'\*\*.+?\*\*', body))
    if shown > width:
        raise SystemExit(f'a markdown row is over {width} cells: {text!r}')
    if body[:2] in ('│ ', '┆ '):
        return '', f'{pad}{i("f", body[0])}{e(body[1:])}'
    if body and not body.strip('─ '):
        return '', pad + i('f', body)
    head = ''
    if body[:2] in ('▸ ', '● '):
        head, body = i('ac', body[0]) + ' ', body[2:]
    out, at = '', 0
    for m in MARKS.finditer(body):
        out += e(body[at:m.start()]) + (f'<b>{e(body_m)}</b>' if (body_m := m[1]) else i('f', '`'))
        at = m.end()
    return '', pad + head + out + e(body[at:])


SPAN = re.compile(r'\{([a-z0-9]+):([^{}]*)\}')
FILLS = {'{band}': 'u', '{focus}': 'sel', '{leaf}': 'leaf', '{leaffocus}': 'leafsel'}


def marked_up(text, width):
    fill = next((cls for mark, cls in FILLS.items() if text.startswith(mark)), '')
    if fill:
        text = text[text.index('}') + 1:]
    left, mid, right = text.partition('{>}')
    shown = lambda part: len(SPAN.sub(lambda m: m[2], part))
    if mid:
        gap = width - shown(left) - shown(right)
        if gap < 1:
            raise SystemExit(f'a row is over {width} cells: {text!r}')
        text = left + ' ' * gap + right
    if shown(text) > width:
        raise SystemExit(f'a row is over {width} cells: {text!r}')

    def run(m):
        cls, body = m[1], m[2]
        if cls == 'b':
            return f'<b>{e(body)}</b>'
        if cls == 'sub':
            return f'<b>{i("dim", body)}</b>'
        if cls == 'em':
            return f'<em>{e(body)}</em>'
        return i(cls, body)
    out, at = '', 0
    for m in SPAN.finditer(text):
        out += e(text[at:m.start()]) + run(m)
        at = m.end()
    return fill, out + e(text[at:])


TONE_MARKS = 'b sub em rev here danger wait yes no leaf open dim f ac am ok err warn ho code h1 h2 h3'.split()
UNREAD = re.compile(r'\{(?:%s):|\{(?:band|focus|leaf|leaffocus)\}' % '|'.join(TONE_MARKS))


def unread(tone, text):
    if tone == 'x':
        text = text[text.index('}') + 1:] if any(text.startswith(m) for m in FILLS) else text
        text = SPAN.sub(lambda m: m[2] if m[1] in TONE_MARKS else m[0], text)
    found = UNREAD.search(text) or (tone == 'x' and SPAN.search(text))
    return found.group() if found else None


def rows(lines, width=WIDTH):
    out = []
    for line in lines:
        tone, text = line[:1], line[2:]
        if not line:
            out.append((None, ''))
            continue
        if mark := unread(tone, text):
            raise SystemExit(f'the mark {mark!r} is not read in the row {line!r}')
        if tone == '=':
            painted = [('hr', '')]
        elif tone == '~':
            painted = [('note', e(text))]
        elif tone in 'ost':
            painted = [status(tone, text, width)]
        elif tone == 'b':
            painted = [box(text, width)]
        elif tone == 'l':
            painted = [listrow(text, width)]
        elif tone == 'm':
            painted = [meter(text, width)]
        elif tone == 'k':
            painted = [marked(text, width)]
        elif tone == 'x':
            painted = [marked_up(text, width)]
        elif tone in BASE:
            painted = paint(tone, text, width)
        else:
            raise SystemExit(f'unknown tone in {line!r}')
        out += painted
    return out


class Runs(HTMLParser):
    def __init__(self, base, tones=None):
        super().__init__(convert_charrefs=True)
        self.tones = tones or PAL
        self.base, self.stack, self.runs = base, [], []
        self.heavy = PAL['on' if base == 'on' else 'hi']

    def handle_starttag(self, tag, attrs):
        self.stack.append((tag, dict(attrs).get('class', '')))

    def handle_endtag(self, tag):
        self.stack.pop()

    def handle_data(self, data):
        cls = next((c for t, c in reversed(self.stack) if t == 'i' and c), '')
        bold = any(t == 'b' for t, _ in self.stack)
        slant = any(t == 'em' for t, _ in self.stack)
        if cls.startswith('meter:'):
            lit = -(-int(cls[6:]) * 8 // 100)
            self.runs += [('▪' * lit, self.tones['am'], False), ('▫' * (8 - lit), self.tones['f'], False)]
            return
        if cls == 'rev':
            self.runs.append((data, PAL['bg'], bold, PAL['fg']))
            return
        if cls in TAB:
            ground, ink, heavy = TAB[cls]
            self.runs.append((data, ink, heavy, ground))
            return
        color = self.tones.get(cls) or (self.heavy if bold else PAL.get(self.base, PAL['fg']))
        self.runs.append((data, color, 'slant' if slant else bold))


def svg(lines, width=WIDTH, title=''):
    painted = rows(lines, width)
    w = round(width * CW + 2 * PAD)
    h = LH * len(painted) + 2 * PAD
    back, text = [], []
    for n, (cls, markup) in enumerate(painted):
        top = PAD + n * LH
        base = (cls or '').split()[0] if cls else ''
        if cls is None:
            continue
        if cls == 'hr':
            back.append(f'<path d="M{PAD} {top + LH / 2:.1f}h{width * CW:.0f}" stroke="{PAL["line"]}"/>')
            continue
        if cls == 'note':
            y = top + LH / 2
            body = unescape(re.sub(r'<[^>]+>', '', markup))
            end = PAD + (2 + len(body) + 1) * CW
            back.append(f'<path d="M{PAD} {y:.1f}h{2 * CW:.0f}M{end:.0f} {y:.1f}H{PAD + width * CW:.0f}" stroke="{PAL["line"]}"/>')
            text.append(f'<text x="{PAD + 3 * CW:.1f}" y="{top + 15}" fill="{PAL["dim"]}" font-style="italic">{e(body)}</text>')
            continue
        if base in FILL:
            if base in ('leaf', 'leafsel'):
                back.append(f'<rect x="{PAD}" y="{top}" width="{width * CW:.1f}" height="{LH}" fill="{FILL[base]}"/>')
        if base in FILL and base not in ('leaf', 'leafsel'):
            inset = 4 * CW if base in ('add', 'del') else 0
            back.append(f'<rect x="{PAD + inset - (0 if inset else 6):.1f}" y="{top}" width="{width * CW - inset + (0 if inset else 12):.1f}" height="{LH}" rx="{0 if inset else 4}" fill="{FILL[base]}"/>')
        parser = Runs('on' if base in ('u', 'sel', 'leafsel') else base if base in PAL else 'fg', DARK if base in FILL else None)
        parser.feed(markup)
        x = PAD + (4 * CW if base in ('add', 'del') else 0)
        spans, col = [], 0
        for data, color, bold, *behind in parser.runs:
            if behind:
                inset = 1 if behind[0] == PAL['fg'] else 0
                back.append(f'<rect x="{x + col * CW:.1f}" y="{top + inset}" width="{len(data) * CW:.1f}" height="{LH - 2 * inset}" fill="{behind[0]}"/>')
            for idx, sign in enumerate(data):
                if sign == '⎿':
                    text.append(f'<path d="M{x + (col + idx + .4) * CW:.1f} {top + 2}v11h{CW * .6:.1f}" fill="none" stroke="{color}" stroke-width="1.3"/>')
            data = data.replace('⎿', ' ')
            if data.strip():
                weight = ' font-style="italic"' if bold == 'slant' else ' font-weight="700"' if bold else ''
                spans.append(f'<tspan x="{x + col * CW:.1f}" fill="{color}"{weight}>{e(data)}</tspan>')
            col += len(data)
        if spans:
            text.append(f'<text y="{top + 15}" xml:space="preserve">{"".join(spans)}</text>')
    label = e(title or 'A frame of the Haft harness')
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {w} {h}" role="img" aria-label="{label}">\n'
            f'<title>{label}</title>\n'
            f'<rect width="{w}" height="{h}" rx="10" fill="{PAL["bg"]}"/>\n'
            f'<g font-family="{FONT}" font-size="{SIZE}" fill="{PAL["fg"]}">\n'
            + '\n'.join(back + text) + '\n</g>\n</svg>\n')


def light(lines, width, title, tones=None):
    dark_pal, dark_fill, dark_tab, dark_on = dict(PAL), dict(FILL), dict(TAB), dict(DARK)
    PAL.update(LIGHT)
    if tones:
        PAL.update(tones)
        FILL.update(PAPER_FILL)
        TAB.update(PAPER_TAB)
        DARK.update(PAL)
    try:
        return svg(lines, width, title)
    finally:
        PAL.update(dark_pal)
        FILL.update(dark_fill)
        TAB.update(dark_tab)
        DARK.update(dark_on)


def overview(source, scenes):
    top, *parts_ = read(source).split('\n## ')
    title, says = [line for line in top.split('\n') if line][:2]
    title, scenes = title.removeprefix('# '), {s['id']: s for s in scenes}
    gap, y, wide, parts = 40, 132, 0, []
    label = lambda x, y, size, tone, text, bold='': f'<text x="{x}" y="{y}" font-family="{FONT}" font-size="{size}"{bold} fill="{PAL[tone]}">{e(text)}</text>'
    heavy = ' font-weight="700"'
    for n, part in enumerate(parts_, 1):
        head, lede, *lines = [line for line in part.split('\n') if line]
        side = gap + 20 + 18 * len(str(n))
        parts += [label(gap, y + 26, 30, 'ac', str(n), heavy), label(side, y + 14, 19, 'hi', head, heavy), label(side, y + 38, 15, 'dim', lede)]
        y += 58
        for line in lines:
            x, tall = gap, 0
            for name in line.removeprefix('@ ').split():
                id_, _, ground = name.partition(':')
                s = scenes[id_]
                draw = {'': svg, 'light': light, 'paper': lambda *a: light(*a, PAPER)}[ground]
                frame = draw(s['rows'], s['width'], s['title']).rstrip('\n')
                w, h = map(int, re.search(r'width="(\d+)" height="(\d+)"', frame).groups())
                parts.append(label(x, y + 14, 13, 'dim', f'{s["title"]} · {s["width"]} columns'))
                parts.append(frame.replace('<svg ', f'<svg x="{x}" y="{y + 24}" ', 1))
                x, tall = x + w + gap, max(tall, h)
            wide, y = max(wide, x), y + 24 + tall + 28
        y += 26
    parts = [label(gap, 62, 28, 'hi', title, heavy), label(gap, 94, 16, 'dim', says)] + parts
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{wide}" height="{y}" viewBox="0 0 {wide} {y}" role="img" aria-label="{e(title)}">\n'
            f'<title>{e(title)}</title>\n<rect width="{wide}" height="{y}" fill="{SHEET}"/>\n' + '\n'.join(parts) + '\n</svg>\n')


def sheet(scenes, title, columns=2):
    gap, head, side = 28, 34, round(WIDTH * CW + 2 * PAD)
    tall, parts = [gap] * columns, []
    for s in scenes:
        n = tall.index(min(tall))
        x, y = gap + n * (side + gap), tall[n]
        frame = svg(s['rows'], s['width'], s['title']).rstrip('\n')
        h = int(re.search(r'height="(\d+)"', frame)[1])
        parts.append(f'<text x="{x}" y="{y + 20}" font-family="{FONT}" font-size="16" font-weight="700" fill="{PAL["hi"]}">{e(s["title"])}</text>')
        parts.append(frame.replace('<svg ', f'<svg x="{x}" y="{y + head}" ', 1))
        tall[n] = y + head + h + gap
    w, h = gap + columns * (side + gap), max(tall)
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {w} {h}" role="img" aria-label="{e(title)}">\n'
            f'<title>{e(title)}</title>\n<rect width="{w}" height="{h}" fill="{SHEET}"/>\n' + '\n'.join(parts) + '\n</svg>\n')


def story(source, columns=2):
    top = [line for line in source.read_text().split('\n## ')[0].split('\n') if line]
    title, says, scenes = top[0].removeprefix('# '), top[1], parse_screens(source)
    side = round(max(s['width'] for s in scenes) * CW + 2 * PAD)
    gap, head, y = 40, 62, 128
    label = lambda x, y, size, tone, text, bold='': f'<text x="{x}" y="{y}" font-family="{FONT}" font-size="{size}"{bold} fill="{PAL[tone]}">{e(text)}</text>'
    heavy = ' font-weight="700"'
    parts = [label(gap, 58, 28, 'hi', title, heavy), label(gap, 88, 16, 'dim', says)]
    for at in range(0, len(scenes), columns):
        tall = 0
        for n, s in enumerate(scenes[at:at + columns]):
            x = gap + n * (side + gap)
            frame = svg(s['rows'], s['width'], s['title']).rstrip('\n')
            tall = max(tall, int(re.search(r'height="(\d+)"', frame)[1]))
            parts.append(label(x, y + 24, 30, 'ac', str(at + n + 1), heavy))
            parts.append(label(x + 34, y + 14, 17, 'hi', s['title'], heavy))
            parts.append(label(x + 34, y + 38, 14, 'dim', s['lede']))
            parts.append(frame.replace('<svg ', f'<svg x="{x}" y="{y + head - 8}" ', 1))
        y += head + tall + gap
    w = gap + columns * (side + gap)
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{y}" viewBox="0 0 {w} {y}" role="img" aria-label="{e(title)}">\n'
            f'<title>{e(title)}</title>\n<rect width="{w}" height="{y}" fill="{SHEET}"/>\n' + '\n'.join(parts) + '\n</svg>\n')


def read(path):
    name = lambda m: (MODES[m[1]].upper() if m[2] else MODES[m[1]]).ljust(int(m[3] or 0))
    return re.sub(r'<<(m\d)(\^?)(?:,(\d+))?>>', name, path.read_text())


def parse_screens(path):
    out = []
    for block in re.split(r'^## ', read(path), flags=re.M)[1:]:
        head, *body = block.split('\n')
        id_, title, state, caption, *flags = [f.strip() for f in head.split('|')]
        rows_ = body[1:]
        while rows_ and not rows_[-1]:
            rows_.pop()
        out.append(dict(id=id_, title=title, state=state, caption=caption, lede=body[0], rows=rows_,
                        width=next((int(f) for f in flags if f.isdigit()), WIDTH), shot='shot' in flags,
                        sheet='sheet' in flags, light='light' in flags, paper='paper' in flags))
    return out


PAGES = [name for name in (
    'agents', 'usage', 'select', 'sticky', 'login', 'approval', 'paths',
    'modes', 'effort', 'statusline', 'pastes', 'waiting', 'picture-input', 'providers',
) if (HERE / f'src/{name}.txt').exists()]
STATE = {'built': 'target (1.0)', 'partial': 'target (1.0)', 'planned': 'target (1.0)'}


def write(files, path, text):
    files[path] = text


def build():
    files = {}
    # Core interactive harness screens
    scenes = parse_screens(HERE / 'src/screens.txt')
    page = ['# Core harness screens', '',
            'Target interactive screens for **`haft`**, governed by [RFC 4 (`2026-12-31-surface-visuals-and-look-plates.md`)](../rfcs/2026-12-31-surface-visuals-and-look-plates.md), '
            '[`language.md`](language.md), and [`palette.md`](palette.md). '
            'Generated deterministically by [`render.py`](render.py) from [`src/screens.txt`](src/screens.txt); do not edit SVGs by hand.', '',
            '| Screen | Spec Status |', '|---|---|']
    for n, s in enumerate(scenes, 1):
        page.append(f'| {n:02d} [{s["title"]}](#{s["id"]}) | {STATE[s["state"]]} |')
    page.append('')
    for n, s in enumerate(scenes, 1):
        write(files, f'screens/{s["id"]}.svg', svg(s['rows'], s['width'], f'{s["title"]}: {s["lede"]}'))
        page += [f'<a id="{s["id"]}"></a>', f'## {n:02d}. {s["title"]}', '',
                 f'**{STATE[s["state"]].capitalize()}.** {s["caption"]}{f" Drawn at {s['width']} columns." if s["width"] != WIDTH else ""}', '', s['lede'], '',
                 f'![{s["title"]}](screens/{s["id"]}.svg)', '']
    write(files, 'screens.md', '\n'.join(page))

    # Daily composer commands & Construct-Close Markdown
    scenes = parse_screens(HERE / 'src/commands.txt')
    page = ['# Composer commands & Construct-Close Markdown', '',
            'Slash menus under the prompt (`/help`, `/status`, `/model`, `/resume`, `/tree`, `/compact`), start-of-session instruction receipts, '
            'and Construct-Close streaming Markdown across widths and `NO_COLOR`/ASCII ([RFC 4](../rfcs/2026-12-31-surface-visuals-and-look-plates.md)). '
            'Generated deterministically by [`render.py`](render.py) from [`src/commands.txt`](src/commands.txt); do not edit SVGs by hand.', '',
            '| Screen | Spec Status |', '|---|---|']
    for s in scenes:
        page.append(f'| [{s["title"]}](#{s["id"]}) | {STATE[s["state"]]} |')
    page.append('')
    for s in scenes:
        write(files, f'commands/{s["id"]}.svg', svg(s['rows'], s['width'], f'{s["title"]}: {s["lede"]}'))
        page += [f'<a id="{s["id"]}"></a>', f'## {s["title"]}', '',
                 f'**{STATE[s["state"]].capitalize()}.** {s["caption"]}{f" Drawn at {s['width']} columns." if s["width"] != WIDTH else ""}', '', s['lede'], '',
                 f'![{s["title"]}](commands/{s["id"]}.svg)', '']
    write(files, 'commands.md', '\n'.join(page))

    # Dedicated component & surface specs
    for name in PAGES:
        source = HERE / f'src/{name}.txt'
        head = read(source).split('\n## ')[0].strip('\n').split('\n')
        page = [head[0], ''] + list(head[2:]) + ['',
                f'Generated deterministically by [`render.py`](render.py) from [`src/{name}.txt`](src/{name}.txt); do not edit SVGs by hand.', '',
                '| Screen | Spec Status |', '|---|---|']
        scenes = parse_screens(source)
        for s in scenes:
            page.append(f'| [{s["title"]}](#{s["id"]}) | {STATE[s["state"]]} |')
        page.append('')
        for s in scenes:
            write(files, f'{name}/{s["id"]}.svg', svg(s['rows'], s['width'], f'{s["title"]}: {s["lede"]}'))
            page += [f'<a id="{s["id"]}"></a>', f'## {s["title"]}', '',
                     f'**{STATE[s["state"]].capitalize()}.** {s["caption"]}{f" Drawn at {s['width']} columns." if s["width"] != WIDTH else ""}', '', s['lede'], '',
                     f'![{s["title"]}]({name}/{s["id"]}.svg)', '']
            if s['light']:
                write(files, f'{name}/{s["id"]}-light.svg', light(s['rows'], s['width'], f'{s["title"]}, on a light terminal'))
                page += ['On a light terminal:', '', f'![{s["title"]}, on a light terminal]({name}/{s["id"]}-light.svg)', '']
            if s['paper']:
                write(files, f'{name}/{s["id"]}-paper.svg', light(s['rows'], s['width'], f'{s["title"]}, on a light terminal with Cotton Paper palette', PAPER))
                page += ['On a light terminal with the Cotton Paper palette:', '', f'![{s["title"]}, on a light terminal with Cotton Paper palette]({name}/{s["id"]}-paper.svg)', '']
        if (whole := HERE / f'src/{name}.overview.txt').exists():
            write(files, f'{name}/overview.svg', overview(whole, scenes))
        if (whole := HERE / f'src/{name}.onepage.txt').exists():
            write(files, f'{name}/onepage.svg', overview(whole, scenes))
        if (moments := HERE / f'src/{name}.story.txt').exists():
            write(files, f'{name}/story.svg', story(moments))
        chosen = [s for s in scenes if s['sheet']]
        if chosen:
            write(files, f'{name}/onepage.svg', sheet(chosen, f'{head[0].removeprefix("# ")}: the main frames'))
        write(files, f'{name}.md', '\n'.join(page))
    return files


def main():
    files = build()
    if '--check' in sys.argv:
        stale = [p for p, t in files.items() if not (HERE / p).exists() or (HERE / p).read_text() != t]
        print('\n'.join(f'differs: {p}' for p in stale) or 'rendered files are current')
        return 1 if stale else 0
    for p, t in files.items():
        (HERE / p).parent.mkdir(exist_ok=True)
        (HERE / p).write_text(t)
    print(f'wrote {len(files)} files')
    return 0


if __name__ == '__main__':
    sys.exit(main())
