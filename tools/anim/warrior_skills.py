# 전사 스킬 동작 9개 (코드 방식, 12-11 4단계). python3 tools/anim/warrior_skills.py [preview [이름…]]
#   온몸 한 벌(full): 돌진 베기 · 방패 강타 · 회전 베기(반복) · 대지 가르기  — 그 자리에서/정해진 움직임으로 하는 것
#   상체만:          도발의 함성 · 사슬 갈고리 · 방패 막기 · 전열 정비 · 불굴의 의지 — 걸으면서도 쓰게(다리는 걷기 동작이 그대로)
#   마커: Hit(타격) · Fx(이펙트를 낼 순간)
import math, os, sys
sys.path.insert(0, os.path.dirname(__file__))
from rig import Body, preview

OUT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "anim")
Z5, Z6 = (0, 0, 0, 0, 0), (0, 0, 0, 0, 0, 0)
REST_UP = dict(ut=(0, 0, 0), look=(0, 0), rhand=(0.42, -1.02, -0.2), blade=(-0.2, -0.34, -0.92), lhand=(-0.36, -0.9, -0.4), lgrip=(0,))
REST_LEGS = dict(pelvis=(0, -0.1, 0, 0, 0, 0), lfoot=(-0.06, 0, -0.1, 4, 0), rfoot=(0.08, 0, 0.12, -8, 0))

def charge():
    """돌진 베기(0.55초): 몸을 낮게 뻗어 칼을 앞으로 겨눈 채 돌진(0.25초) → 끝에서 가로로 베어 넘김."""
    b = Body("w_charge", full=True)
    b.key(0.00, "lin", pelvis=(0, -0.3, -0.1, -14, 14, 0), lfoot=(-0.1, 0, -0.5, 4, 0), rfoot=(0.18, 0, 0.6, -20, -10),
          ut=(-8, 26, 0), look=(0, -4), rhand=(0.62, -0.5, 0.45), blade=(0.1, 0.05, -1), lhand=(-0.5, -0.7, -0.5), lelbow=(-0.8, -0.3, 0.4))
    b.key(0.05, "out", pelvis=(0, -0.52, -0.5, -27, 6, 0), lfoot=(-0.1, 0, -1.2, 0, 0), rfoot=(0.2, 0, 1.1, -14, -38),
          ut=(-10, -6, 0), look=(0, 14), rhand=(0.15, 0.12, -1.28), blade=(-0.06, 0.04, -1), lhand=(-0.75, -0.45, 0.8))
    b.key(0.20, "lin", pelvis=(0, -0.5, -0.55, -26, 4, 0), rhand=(0.18, 0.1, -1.28), blade=(-0.04, 0.04, -1), lhand=(-0.78, -0.42, 0.85))
    b.key(0.24, "in", ut=(-10, 8, 0), rhand=(-0.45, 0.2, -1.05), blade=(-0.7, 0.1, -0.7))
    b.key(0.30, "out", pelvis=(0, -0.42, -0.4, -16, -18, 0), ut=(-6, -46, 4), look=(-18, 4), rhand=(1.1, -0.1, -0.35), blade=(0.92, -0.05, 0.36),
          lhand=(-0.6, -0.6, -0.3))
    b.key(0.38, "out", ut=(-5, -40, 3), rhand=(1.05, -0.15, -0.3), blade=(0.9, -0.1, 0.4), lfoot=(-0.1, 0, -1.0, 0, 0), rfoot=(0.2, 0, 0.9, -14, -20))
    b.key(0.55, "inout", **REST_UP, **REST_LEGS)
    b.mark(0.26, "Hit").mark(0.02, "Sfx", "dash")
    return b

def taunt():
    """도발의 함성(상체, 0.75초): 숨을 들이켰다가 가슴을 펴고 두 팔을 벌려 포효."""
    b = Body("w_taunt", legs=False)
    b.key(0.00, "lin", **REST_UP)
    b.key(0.12, "out", ut=(-14, 0, 0), look=(0, -12), rhand=(0.3, -0.62, -0.5), blade=(-0.3, 0.3, -0.9), lhand=(-0.3, -0.62, -0.5))
    b.key(0.22, "out", ut=(17, 0, 0), look=(0, 24), rhand=(1.08, -0.5, 0.18), blade=(0.75, -0.55, -0.36), lhand=(-1.08, -0.5, 0.18), lelbow=(-0.8, -0.2, 0.6))
    for i, t in enumerate((0.30, 0.38, 0.46, 0.54)):
        s = 1 if i % 2 == 0 else -1
        b.key(t, "lin", ut=(16 + 1.5 * s, 2 * s, 0), look=(2 * s, 23 + 2 * s), rhand=(1.08, -0.5 + 0.03 * s, 0.18), lhand=(-1.08, -0.5 - 0.03 * s, 0.18))
    b.key(0.75, "inout", **REST_UP, lelbow=(-0.5, -0.8, 0.45))
    b.mark(0.2, "Fx")
    return b

def bash():
    """방패 강타(0.5초): 방패를 당겼다가 한 발 내딛으며 앞으로 후려친다. 타격 0.12초."""
    b = Body("w_bash", full=True)
    b.key(0.00, "lin", pelvis=(0, -0.15, 0.1, -2, 26, 0), lfoot=(-0.08, 0, -0.1, 6, 0), rfoot=(0.15, 0, 0.25, -24, 0),
          ut=(0, 22, 0), look=(0, 0), rhand=(0.5, -0.95, 0.0), blade=(0.1, -0.4, -0.9), lhand=(-0.62, -0.25, 0.3), lelbow=(-0.9, -0.3, 0.3))
    b.key(0.06, "out", pelvis=(0, -0.2, 0.15, 0, 32, 0), ut=(2, 28, 0), lhand=(-0.7, -0.2, 0.42))
    b.key(0.12, "in", pelvis=(0, -0.34, -0.5, -13, -22, 0), lfoot=(-0.12, 0, -0.95, 0, 0), rfoot=(0.18, 0, 0.5, -24, -18),
          ut=(-8, -30, 0), look=(8, -2), lhand=(0.22, 0.05, -1.26), lelbow=(-0.9, -0.2, -0.1), rhand=(0.72, -0.8, 0.5), blade=(0.3, -0.2, 0.93))
    b.key(0.24, "out", pelvis=(0, -0.3, -0.45, -11, -18, 0), ut=(-7, -26, 0), lhand=(0.2, 0.02, -1.2))
    b.key(0.50, "inout", **REST_UP, **REST_LEGS, lelbow=(-0.5, -0.8, 0.45))
    b.mark(0.12, "Hit").mark(0.06, "Sfx", "swing_heavy")
    return b

def whirl():
    """회전 베기(반복, 한 바퀴 0.5초): 칼을 옆으로 뻗고 낮은 자세로 돈다."""
    T, N = 0.5, 15
    b = Body("w_whirl", loop=True, full=True)
    b.lag = {"blade": 0.0, "look": 0.0, "lblade": 0.0}
    for i in range(N + 1):
        ph = i / N
        s1 = math.sin(math.tau * ph * 2)
        b.key(T * ph, "lin", pelvis=(0, -0.28 + 0.03 * s1, 0, -5, -360 * ph, -6), lfoot=Z5, rfoot=Z5,
              lair=(1, -0.18, -1.28, 0.12), rair=(1, 0.2, -1.26, -0.15),
              ut=(-4, -12, -6), look=(-10, 0),
              rhand=(1.26, 0.02 + 0.04 * s1, -0.12), blade=(1, -0.04, -0.08), relbow=(0.3, -0.9, 0.3),
              lhand=(-1.05, -0.2, 0.3), lelbow=(-0.5, -0.8, 0.4))
    b.mark(0.0, "Sfx", "swing").mark(0.25, "Sfx", "swing")
    return b

def chain():
    """사슬 갈고리(상체, 0.6초): 왼손을 뒤로 뺐다가 앞으로 던지고 잡아당긴다."""
    b = Body("w_chain", legs=False)
    b.key(0.00, "lin", **REST_UP)
    b.key(0.10, "out", ut=(2, 26, 0), look=(-6, 0), lhand=(-0.65, 0.25, 0.5), lelbow=(-0.9, -0.2, 0.4), rhand=(0.5, -0.95, -0.05), blade=(0.0, -0.4, -0.9))
    b.key(0.18, "in", ut=(-9, -22, 0), look=(6, -2), lhand=(0.2, 0.12, -1.28), lelbow=(-0.9, -0.3, 0.0))
    b.key(0.28, "lin", ut=(-8, -20, 0), lhand=(0.18, 0.1, -1.25))
    b.key(0.40, "out", ut=(7, 12, 0), look=(0, 2), lhand=(-0.35, -0.3, -0.35), lelbow=(-0.9, -0.5, 0.3))
    b.key(0.60, "inout", **REST_UP, lelbow=(-0.5, -0.8, 0.45))
    b.mark(0.18, "Fx").mark(0.1, "Sfx", "throw")
    return b

def block():
    """방패 막기(상체, 1.6초): 방패를 몸 앞으로 들어 올려 버틴다."""
    b = Body("w_block", legs=False)
    b.key(0.00, "lin", **REST_UP)
    b.key(0.08, "out", ut=(-9, -24, 0), look=(10, -4), lhand=(0.26, -0.08, -0.98), lelbow=(-0.95, -0.35, 0.0), rhand=(0.62, -0.82, 0.3), blade=(0.25, 0.25, -0.93))
    for i, t in enumerate((0.5, 0.95, 1.4)):
        s = 1 if i % 2 == 0 else -1
        b.key(t, "inout", ut=(-9 + s, -24, 0), lhand=(0.26, -0.08 + 0.02 * s, -0.98))
    b.key(1.60, "inout", **REST_UP, lelbow=(-0.5, -0.8, 0.45))
    b.mark(0.08, "Fx")
    return b

def quake():
    """대지 가르기(0.9초): 발끝으로 서며 두 손으로 칼을 머리 위로 → 땅에 내리꽂는다. 타격 0.26초."""
    b = Body("w_quake", full=True)
    b.lag["blade"] = 0.004
    b.key(0.00, "lin", **REST_UP, **REST_LEGS)
    b.key(0.14, "out", pelvis=(0, 0.12, 0.12, 9, 0, 0), lfoot=(-0.1, 0.0, -0.1, 4, -14), rfoot=(0.1, 0.0, 0.15, -6, -14),
          ut=(15, 0, 0), look=(0, 12), rhand=(-0.38, 1.26, 0.25), blade=(0, 0.82, 0.57), lgrip=(1,))
    b.key(0.20, "in", rhand=(-0.45, 0.95, -0.7), blade=(0, 0.6, -0.8))
    b.key(0.26, "lin", pelvis=(0, -0.78, -0.3, -22, 0, 0), lfoot=(-0.32, 0, -0.62, 8, 0), rfoot=(0.3, 0, 0.3, -14, 0),
          ut=(-35, 0, 0), look=(0, -20), rhand=(-0.56, -0.62, -1.02), blade=(0, -0.5, -0.87), lgrip=(1,))
    b.key(0.32, "out", pelvis=(0, -0.86, -0.32, -24, 0, 0), ut=(-38, 0, 0), rhand=(-0.56, -0.7, -1.0), blade=(0, -0.45, -0.89))
    b.key(0.58, "lin", pelvis=(0, -0.8, -0.3, -22, 0, 0), ut=(-35, 0, 0), look=(0, -16), rhand=(-0.56, -0.66, -1.0), blade=(0, -0.46, -0.89), lgrip=(1,),
          lfoot=(-0.32, 0, -0.62, 8, 0), rfoot=(0.3, 0, 0.3, -14, 0))
    b.key(0.90, "inout", **REST_UP, **REST_LEGS)
    b.mark(0.26, "Hit", "heavy").mark(0.16, "Sfx", "swing_heavy")
    return b

def rally():
    """전열 정비(상체, 0.9초): 칼을 높이 치켜들고 왼 주먹을 가슴에."""
    b = Body("w_rally", legs=False)
    b.key(0.00, "lin", **REST_UP)
    b.key(0.15, "out", ut=(9, 0, 0), look=(0, 15), rhand=(0.25, 1.3, -0.1), blade=(0.04, 1, -0.12), lhand=(0.38, -0.28, -0.55), lelbow=(-0.9, -0.4, 0.2))
    b.key(0.38, "inout", ut=(10, 0, 0), rhand=(0.25, 1.33, -0.1))
    b.key(0.62, "inout", ut=(9, 0, 0), look=(0, 14), rhand=(0.25, 1.3, -0.1), blade=(0.04, 1, -0.12), lhand=(0.38, -0.28, -0.55))
    b.key(0.90, "inout", **REST_UP, lelbow=(-0.5, -0.8, 0.45))
    b.mark(0.15, "Fx")
    return b

def unyield():
    """불굴의 의지(상체, 0.8초): 몸을 웅크려 힘을 모았다가 가슴을 펴며 두 팔을 아래로 뿌린다."""
    b = Body("w_unyield", legs=False)
    b.key(0.00, "lin", **REST_UP)
    b.key(0.12, "out", ut=(-19, 0, 0), look=(0, -18), rhand=(-0.15, -0.3, -0.62), blade=(-0.6, 0.6, -0.52), lhand=(0.15, -0.32, -0.62), lelbow=(-0.9, -0.4, 0.2))
    b.key(0.22, "out", ut=(15, 0, 0), look=(0, 17), rhand=(1.0, -0.76, 0.2), blade=(0.6, -0.72, -0.34), lhand=(-1.0, -0.76, 0.2), lelbow=(-0.8, -0.3, 0.6))
    b.key(0.50, "inout", ut=(13, 0, 0), look=(0, 14), rhand=(0.98, -0.78, 0.2), lhand=(-0.98, -0.78, 0.2))
    b.key(0.80, "inout", **REST_UP, lelbow=(-0.5, -0.8, 0.45))
    b.mark(0.2, "Fx")
    return b

ALL = {"w_charge": charge, "w_taunt": taunt, "w_bash": bash, "w_whirl": whirl, "w_chain": chain, "w_block": block,
       "w_quake": quake, "w_rally": rally, "w_unyield": unyield}

if __name__ == "__main__":
    if len(sys.argv) > 1 and sys.argv[1] == "preview":
        for nm in sys.argv[2:] or list(ALL):
            b = ALL[nm]()
            preview([b], [round(b.end * k / 8, 3) for k in range(8)], "/tmp/animprev/%s.png" % nm)
            print(nm, "%.2fs" % b.end)
    else:
        for nm, f in ALL.items():
            f().save(OUT)
