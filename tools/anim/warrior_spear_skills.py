# 전사 스킬 — 창 든 판 (12-16 사용자 「창 들었을 때 회전 베기 모션이 왜 이러지」)
#   원래 회전 베기(warrior_skills.whirl)는 칼을 옆으로 뻗고 도는데, 창은 쥔 점 뒤로 자루가 1.3칸 남아 그 끝이 가슴을 뚫었다
#   → 창 판: 두 손으로 자루를 가슴 앞에 가로로 쥐고(자루 뒤끝은 몸 앞을 지남), 창끝을 오른쪽 바깥으로 길게 뻗은 채 낮게 돈다 — 관우처럼 크게 휘두르는 느낌
#   python3 tools/anim/warrior_spear_skills.py [check|preview|save]
import math, os, sys, json
sys.path.insert(0, os.path.dirname(__file__))
from rig import Body, preview
from shield import shaft_clip
from warrior_skills import REST_UP, REST_LEGS
from warrior_v2 import ground_check
import kfs

OUT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "anim")
Z5 = (0, 0, 0, 0, 0)
FWD, BACK = 4.95, 1.3


def whirl_spear():
    """회전 베기 창 판(반복, 한 바퀴 0.5초): 두 손으로 가슴 앞에 가로로 쥔 창을 오른쪽 바깥으로 뻗고 낮은 자세로 돈다. 창끝이 위아래로 조금 출렁."""
    T, N = 0.5, 15
    b = Body("w_whirl_spear", loop=True, full=True)
    b.lag = {"blade": 0.0, "look": 0.0, "lblade": 0.0}
    for i in range(N + 1):
        ph = i / N
        s1 = math.sin(math.tau * ph * 2)
        s2 = math.sin(math.tau * ph)
        b.key(T * ph, "lin", pelvis=(0, -0.32 + 0.03 * s1, 0, -6, -360 * ph, -6), lfoot=Z5, rfoot=Z5,
              lair=(1, -0.18, -1.28, 0.12), rair=(1, 0.2, -1.26, -0.15),
              ut=(-6, -18, -8), look=(-10, 0),
              rhand=(0.2, -0.3 + 0.04 * s1, -0.9), blade=(0.95, 0.05 + 0.06 * s2, 0.3), relbow=(0.6, -0.7, 0.4),
              lgrip=(1,), lelbow=(-0.6, -0.8, 0.4))
    b.mark(0.0, "Sfx", "swing").mark(0.25, "Sfx", "swing")
    return b


def charge_spear():
    """돌진 베기 창 판(0.55초): 창을 옆구리에 끼고 앞으로 겨눈 채 돌진(0.05~0.20) → 끝에서 한 번 더 깊게 내지르고(타격 0.26) 버틴 뒤 돌아옴.
    칼 판은 끝에서 가로로 베어 넘기는데, 창은 그때 자루 뒤끝이 가슴을 뚫었다(0.28~0.47초)"""
    b = Body("w_charge_spear", full=True)
    b.key(0.00, "lin", pelvis=(0, -0.3, -0.1, -14, 14, 0), lfoot=(-0.1, 0, -0.5, 4, 0), rfoot=(0.18, 0, 0.6, -20, -10),
          ut=(-8, 26, 0), look=(0, -4), rhand=(0.62, -0.5, 0.45), blade=(0.1, 0.05, -1), lhand=(-0.5, -0.7, -0.5), lelbow=(-0.8, -0.3, 0.4))
    b.key(0.05, "out", pelvis=(0, -0.52, -0.5, -27, 6, 0), lfoot=(-0.1, 0, -1.2, 0, 0), rfoot=(0.2, 0, 1.1, -14, -38),
          ut=(-10, -6, 0), look=(0, 14), rhand=(-0.3, -0.4, -0.8), blade=(-0.25, 0.03, -0.97), lgrip=(1,))
    b.key(0.20, "lin", pelvis=(0, -0.5, -0.55, -26, 4, 0), rhand=(-0.3, -0.38, -0.82), blade=(-0.25, 0.03, -0.97))
    b.key(0.23, "in", ut=(-12, 10, 0), rhand=(-0.3, -0.42, -0.6), blade=(-0.25, 0.0, -0.97))
    b.key(0.26, "lin", pelvis=(0, -0.62, -0.75, -30, -6, 0), ut=(-14, -18, 0), look=(0, 16), rhand=(-0.3, -0.35, -1.1), blade=(-0.25, 0.02, -0.97),
          lfoot=(-0.1, 0, -1.4, 0, 0), rfoot=(0.2, 0, 1.2, -14, -30))
    b.key(0.40, "out", rhand=(-0.3, -0.36, -1.08))
    b.key(0.55, "inout", **REST_UP, **REST_LEGS)
    b.mark(0.26, "Hit").mark(0.02, "Sfx", "dash")
    return b


def quake_spear():
    """대지 가르기 창 판(0.9초): 두 손으로 창을 머리 위로 곧추세웠다가(0.14) → 몸을 숙이며 창끝을 앞 땅에 내리꽂는다(타격 0.26).
    자루는 오른쪽 몸 옆을 지나게(칼 판 그대로면 자루 뒤끝이 0.18~0.72초 동안 몸통·머리를 뚫었다)"""
    b = Body("w_quake_spear", full=True)
    b.lag["blade"] = 0.004
    b.key(0.00, "lin", **REST_UP, **REST_LEGS)
    b.key(0.14, "out", pelvis=(0, 0.12, 0.12, 9, 0, 0), lfoot=(-0.1, 0.0, -0.1, 4, -14), rfoot=(0.1, 0.0, 0.15, -6, -14),
          ut=(15, 0, 0), look=(0, 12), rhand=(-0.5, 1.0, -0.4), blade=(0, 0.95, 0.3), lgrip=(1,))
    b.key(0.20, "in", rhand=(-0.1, 0.5, -1.0), blade=(0, 0.2, -0.98))
    b.key(0.26, "lin", pelvis=(0, -0.78, -0.3, -22, 0, 0), lfoot=(-0.32, 0, -0.62, 8, 0), rfoot=(0.3, 0, 0.3, -14, 0),
          ut=(-35, 0, 0), look=(0, -20), rhand=(-0.1, -0.6, -0.9), blade=(0, -0.3, -0.954), lgrip=(1,))
    b.key(0.32, "out", pelvis=(0, -0.86, -0.32, -24, 0, 0), ut=(-38, 0, 0), rhand=(-0.1, -0.64, -0.88))
    b.key(0.58, "lin", pelvis=(0, -0.8, -0.3, -22, 0, 0), ut=(-35, 0, 0), look=(0, -16), rhand=(-0.1, -0.62, -0.9), blade=(0, -0.3, -0.954), lgrip=(1,),
          lfoot=(-0.32, 0, -0.62, 8, 0), rfoot=(0.3, 0, 0.3, -14, 0))
    b.key(0.90, "inout", **REST_UP, **REST_LEGS)
    b.mark(0.26, "Hit", "heavy").mark(0.16, "Sfx", "swing_heavy")
    return b


ALL = [whirl_spear, charge_spear, quake_spear]

if __name__ == "__main__":
    mode = sys.argv[1] if len(sys.argv) > 1 else "check"
    for fn in ALL:
      b = fn()
      g = ground_check(b, tip_len=FWD, clear=-0.6)  # 창끝이 땅에 0.6칸 넘게 박히는 순간
      print(b.name, "%.2fs" % b.end, "자루 닿음:", shaft_clip(b, FWD, BACK) or "없음", "· 땅 깊이 박힘:", (g[0], g[-1], len(g)) if g else "없음")
      if mode == "preview":
        os.makedirs("/tmp/animprev", exist_ok=True)
        ts = sorted(set([0.0] + [k[0] for k in b.ch["ut"]]))[:9]
        preview([b], ts, "/tmp/animprev/%s.png" % b.name)
      elif mode == "save":
        for a in b.tracks():
          json.dump(a, open(os.path.join(OUT, a["name"] + ".json"), "w"))
          open(os.path.join(OUT, a["name"] + ".rbxmx"), "w").write(kfs.to_rbxmx(a))
          print("saved", a["name"])
