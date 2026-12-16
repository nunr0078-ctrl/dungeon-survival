# 전사 두 손 판(_2h) 윗몸 동작을 만든다(12-16). python3 tools/anim/build_twohand.py [check|save]
#   전사 장검·철퇴 1·2타만(3타는 원래 두 손 마무리가 들어 있어 그대로 쓴다 — 장검 3타는 한 손 회전 뒤 두 손 내려찍기)
#   기본 동작(warrior_v3·warrior_mace)을 고치면 다시 돌려 다시 올린다. 다리(_legs)는 기본 동작 것을 같이 쓴다
import os, sys, json
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
import kfs
import warrior_v3, warrior_mace
from twohand import twohand, reach_gap
from warrior_v2 import clip_check, ground_check
from wrist_check import bend

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "anim")
SETS = [(warrior_v3, 3.5), (warrior_mace, 2.8)]

if __name__ == "__main__":
    mode = sys.argv[1] if len(sys.argv) > 1 else "check"
    for mod, tip in SETS:
        for k, f in enumerate([mod.hit1, mod.hit2]):
            b = twohand(f(), first=(k == 0))
            sp = {}
            for t, n in clip_check(b):
                sp.setdefault(n, []).append(t)
            wr = max(x[1] for x in bend(b, list(np.arange(0, b.end, 1 / 60))))
            print(b.name, "· 왼손이 못 닿는 거리", reach_gap(b), "· 뚫림", {n: len(v) for n, v in sp.items()} or "없음",
                  "· 바닥", len(ground_check(b, tip_len=tip)), "· 손목 최대 %d°" % wr)
            if mode == "save":
                a = b.tracks()[0]
                json.dump(a, open(os.path.join(OUT, a["name"] + ".json"), "w"))
                open(os.path.join(OUT, a["name"] + ".rbxmx"), "w").write(kfs.to_rbxmx(a))
