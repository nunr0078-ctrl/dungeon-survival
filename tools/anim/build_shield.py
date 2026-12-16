# 방패 든 판(_s) 윗몸 동작을 한꺼번에 만든다(12-16). python3 tools/anim/build_shield.py [check|save]
#   기본 동작 파일이 바뀌면 다시 돌려 다시 올린다. 다리(_legs)는 기본 동작 것을 같이 쓴다
import os, sys, json, importlib
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import kfs
from shield import shield_variant

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "anim")
# (파일, 무기 앞 길이, 뒤 길이, 다음 타가 들어오는 동작 시간)
SETS = [("warrior_v3", 3.5, 0.0, 0.55), ("warrior_mace", 2.8, 0.0, 0.55), ("warrior_spear2", 4.95, 1.3, 0.55), ("rogue_v7", 1.6, 0.0, 0.31), ("rogue_sword", 3.5, 0.0, 0.37)]

if __name__ == "__main__":
    mode = sys.argv[1] if len(sys.argv) > 1 else "check"
    for name, fwd, back, ho in SETS:
        mod = importlib.import_module(name)
        fns = mod.ALL if hasattr(mod, "ALL") else [mod.hit1, mod.hit2, mod.hit3]
        prev = None
        for k, f in enumerate(fns):
            b = f()
            s, nxt, bad, choice = shield_variant(b, fwd, back, prev, ho, last=(k == len(fns) - 1))
            seq = []
            for c in choice:
                if not seq or seq[-1] != c:
                    seq.append(c)
            print(s.name, "방패:", " > ".join(seq), "| 넘길 때", nxt, "| 무기가 방패를 뚫는 프레임", bad, "/", len(choice))
            prev = nxt
            if mode == "save":
                a = s.tracks()[0]
                json.dump(a, open(os.path.join(OUT, a["name"] + ".json"), "w"))
                open(os.path.join(OUT, a["name"] + ".rbxmx"), "w").write(kfs.to_rbxmx(a))
