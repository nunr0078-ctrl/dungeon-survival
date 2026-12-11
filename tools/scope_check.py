#!/usr/bin/env python3
"""최상위 local(함수·변수)을 정의보다 앞줄에서 쓰는 곳을 찾는다(전방 참조 → 실행 때 nil 호출)."""
import re, sys
for path in sys.argv[1:]:
    lines = open(path, encoding='utf-8').read().split('\n')
    defs = {}
    for i, ln in enumerate(lines):
        m = re.match(r'local function ([A-Za-z_]\w*)', ln) or re.match(r'local ([A-Za-z_]\w*)\s*(?::[^=]*)?=', ln)
        if m and m.group(1) not in defs:
            defs[m.group(1)] = i
    for name, at in defs.items():
        pat = re.compile(r'(?<![\w.:"])' + re.escape(name) + r'\b(?!\s*=[^=])')
        for i in range(at):
            ln = lines[i].split('--')[0]
            if pat.search(ln) and not re.search(r'\blocal\b[^=]*\b' + re.escape(name) + r'\b', ln) and not re.search(r'[\(,]\s*' + re.escape(name) + r'\s*[:,\)]', ln):
                print(f"{path}:{i+1}: '{name}' 을 정의({at+1}줄)보다 먼저 씀: {ln.strip()[:90]}")
