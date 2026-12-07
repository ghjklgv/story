#!/usr/bin/env python3
"""武俠遊戲劇本專案：事件網狀結構的依賴檢查。
用法：python3 check_links.py <專案根目錄>
"""
import re, sys, pathlib
from collections import defaultdict

ROOT = pathlib.Path(sys.argv[1] if len(sys.argv) > 1 else '.')
PREFIX = r'(?:flag|mem|aff|res|lov|en|zhai|chou|trait|stat|skill|rep|rel|fac|ws|ach|item|ma|src|exp|look|hide|home|rank|info|time|player|sister|prm)'
VAR = re.compile(r'\b(' + PREFIX + r'_[A-Za-z0-9_]+|dominant_trait|money)\b')
EVID = re.compile(r'\b((?:ev_[a-z]+_\d{3})|(?:rum|ltr|note)_[a-z_]*\d{3})\b')
STR_ID = re.compile(r'"((?:item|ma|ach|info|ev|rum|ltr|note|bt|prm|fac)_[A-Za-z0-9_]+)"')

writes, reads = defaultdict(set), defaultdict(set)   # 變數 -> {事件}
used_ids = set()                                      # 戰鬥、承諾等以字串使用的 ID
links = defaultdict(set)                              # 事件 -> {被引用的事件}
script_events = {}

for f in sorted(ROOT.glob('script/**/*.dialogue')):
    ev = f.stem
    script_events[ev] = f
    for raw in f.read_text(encoding='utf-8').splitlines():
        line = raw.strip()
        if not line or line.startswith('#'):
            continue
        m = re.match(r'set\s+(\S+)\s*(=|\+=|-=)', line)
        if m:
            writes[m.group(1)].add(ev)
            if m.group(2) != '=':
                reads[m.group(1)].add(ev)
            rhs = re.sub(r'"[^"]*"', '""', line[m.end():])
            for v in VAR.findall(rhs):
                reads[v].add(ev)
            continue
        if line.startswith('do '):
            for sid in STR_ID.findall(line):
                if sid.startswith(('ev_', 'rum_', 'ltr_', 'note_')):
                    links[ev].add(sid)
                elif sid.startswith(('bt_', 'prm_')):
                    used_ids.add(sid)
                    continue
                elif line.startswith('do Game.knows'):
                    reads[sid].add(ev)
                else:
                    writes[sid].add(ev)
            continue
        cond = ''
        if re.match(r'(if|elif)\b', line):
            cond = line
        elif '[if ' in line:
            cond = line[line.index('[if '):]
        for v in VAR.findall(re.sub(r'"[^"]*"', '""', cond)):
            reads[v].add(ev)
        for sid in STR_ID.findall(cond):
            if sid.startswith('info_'):
                reads[sid].add(ev)
        for v in re.findall(r'\{\{(\w+)\}\}', line):
            if VAR.fullmatch(v):
                reads[v].add(ev)
        for sid in re.findall(r'=>\s*(ev_[a-z]+_\d{3})', line):
            links[ev].add(sid)

# 事件檔
event_files = {f.stem: f for f in ROOT.glob('events/**/*.md') if not f.name.startswith('_') and f.stem.startswith(('ev_', 'rum_', 'ltr_', 'note_'))}
referenced = defaultdict(set)
for name, f in event_files.items():
    text = f.read_text(encoding='utf-8')
    trig = re.search(r'## 2\. 觸發(.*?)\n## ', text, re.S)
    if trig:
        for v in VAR.findall(re.sub(r'"[^"]*"', '""', trig.group(1))):
            reads[v].add(name + '（事件檔觸發）')
    for sid in EVID.findall(text):
        if sid != name:
            referenced[sid].add(name)
for ev, ts in links.items():
    for t in ts:
        referenced[t].add(ev)

# 旗標登記表
flags_text = (ROOT / 'tracking/flags.md').read_text(encoding='utf-8')
registered, system_vars = set(), set()
reg_writers, reg_readers = {}, {}
section = ''
for line in flags_text.splitlines():
    if line.startswith('## '):
        section = line
    m = re.match(r'\|\s*`([^`]+)`\s*\|', line)
    if m:
        registered.add(m.group(1))
        cols = [c.strip() for c in line.strip().strip('|').split('|')]
        if '登記表' in section and len(cols) >= 5 and cols[3] not in ('', '—', '-'):
            reg_writers[m.group(1)] = cols[3]
        if '登記表' in section and len(cols) >= 5 and cols[4] not in ('', '—', '-'):
            reg_readers[m.group(1)] = cols[4]
        if '登記表' not in section and '系統呼叫' not in section:
            system_vars.add(m.group(1))
SYSTEM_PREFIX = ('stat_', 'skill_', 'trait_', 'rep_', 'rank_', 'time_', 'player_gender', 'player_given', 'player_zi', 'sister_name', 'dominant_trait', 'money')

def is_system(v):
    return v in system_vars or v.startswith(SYSTEM_PREFIX)

def show(title, rows):
    print(f'\n## {title}（{len(rows)}）')
    for r in rows or ['（無）']:
        print(f'- {r}')

all_vars = set(writes) | set(reads)
broken = sorted(v for v in reads if v not in writes and v not in reg_writers and not is_system(v) and not v.startswith(('item_', 'ma_', 'info_')))
broken_items = sorted(v for v in reads if v.startswith(('item_', 'ma_', 'info_')) and v not in writes)
dead = sorted(v for v in writes if v not in reads and v not in reg_readers and not is_system(v)
              and not re.fullmatch(r'flag_ev_\w+_done', v) and not v.startswith(('ach_', 'item_', 'ma_')))
done_flags = sorted(v for v in writes if re.fullmatch(r'flag_ev_\w+_done', v) and v not in reads and v not in reg_readers)
unregistered = sorted(v for v in all_vars if v not in registered and not is_system(v)
                      and not v.startswith(('item_', 'ma_', 'ach_', 'info_')))
unused = sorted(v for v in registered - all_vars - used_ids if not is_system(v) and VAR.fullmatch(v))
missing_events = sorted(f'{e}（被 {", ".join(sorted(src))} 引用）' for e, src in referenced.items()
                        if e not in event_files and e not in script_events)
no_script = sorted(e for e, f in event_files.items() if e not in script_events and 'L1' not in f.read_text(encoding='utf-8')[:300])
orphans = sorted(e for e in event_files if not referenced.get(e))

print(f'# 依賴檢查報告\n\n事件檔 {len(event_files)} 個、劇本 {len(script_events)} 個、變數 {len(all_vars)} 個、已登記 {len(registered)} 個')
show('斷線：有人讀、沒人寫', [f'`{v}`（讀：{", ".join(sorted(reads[v]))}）' for v in broken])
show('物品、武學、消息：有人讀、沒有劇本給予', [f'`{v}`（讀：{", ".join(sorted(reads[v]))}）' for v in broken_items])
show('沒人讀的變數（劇本、事件檔觸發、登記表讀取欄都沒有；不含事件完成旗標）', [f'`{v}`（寫：{", ".join(sorted(writes[v]))}）' for v in dead])
show('沒人讀的事件完成旗標', [f'`{v}`' for v in done_flags])
show('未登記到 tracking/flags.md', [f'`{v}`（{", ".join(sorted(writes.get(v, set()) | reads.get(v, set())))}）' for v in unregistered])
show('已登記但劇本沒用到', [f'`{v}`' for v in unused])
show('引用了不存在的事件', missing_events)
show('L2 以上但沒有劇本的事件', no_script)
show('沒有被任何事件引用的事件（入口或孤立）', orphans)
