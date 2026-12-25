# 트리포 화면에서 돌려받은 시안(webp base64 묶음, 도구 결과 파일)을 그림으로 풀기: python3 tools/concept/unpack.py <문구 json> <저장 폴더>
#   화면 쪽: __out(['s1','h1']) 가 {"이름": base64} 를 돌려줌(한 번에 두 장). 결과가 크면 작업 공간의 도구 결과 파일로 저장됨 → 문구 json 보다 나중에 생긴 것만 읽음
import json, glob, base64, re, io, sys, os
from PIL import Image
T0, OUT = os.path.getmtime(sys.argv[1]), sys.argv[2]; os.makedirs(OUT, exist_ok=True); n = 0
for f in sorted(glob.glob('/tmp/claude-tool-results/*/*javascript_tool-*.txt') + glob.glob('/tmp/claude-tool-results/*/toolu_*.json'), key=os.path.getmtime):
    if os.path.getmtime(f) < T0: continue
    try: t = json.loads(open(f, encoding='utf-8').read())[0]['text']
    except Exception: continue
    m = re.search(r'\{(\\?")[a-z]\w*\1:', t)
    if not m: continue
    t = t[t.index('{', m.start()):]
    if m.group(1) == '\\"': t = t.replace('\\"', '"')
    try: o, _ = json.JSONDecoder().raw_decode(t)
    except Exception as e: print('못 풂', f[-24:], e); continue
    for k, v in o.items():
        if not isinstance(v, str) or len(v) < 5000: continue
        try: im = Image.open(io.BytesIO(base64.b64decode(v))).convert('RGB')
        except Exception: continue
        im.save(f'{OUT}/{k}.png'); n += 1; print(k, im.size, end=' · ')
print('\n', n, '장')
