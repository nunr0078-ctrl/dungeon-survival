# 궁수 애니메이션 (코드 방식). python3 tools/anim/archer.py [preview] → assets/anim/a_basic*.rbxmx
#   12-13 밤 v1 — 활은 왼손(GearVisual: 가운데를 쥐고 위아래로 뻗음). 오른손이 시위를 턱까지 당겼다 놓는다.
#   도적에서 배운 것: 공격 간격(0.42초)에 맞춰 「제 속도」로 짜고 AnimPlay 에서 더 빨리 틀지 않는다(Anims.RATE_MAX.Archer).
#   자세: 윗몸을 오른쪽으로 틀어(ut Y−) 왼어깨가 과녁 쪽 — 활 팔이 앞으로 곧게, 머리는 정면(look 0).
#   골반은 돌리지 않는다(걷는 중엔 다리 동작이 안 돌아서, 골반을 돌리면 서서 쏠 때와 조준 방향이 달라진다).
#   Hit 마커 = 시위를 놓는 순간(서버가 그때 화살을 쏜다 · 클라 이펙트도 그때).
#   1타 빠르게 당겨 쏘기 → 2타 이어서 한 번 더 → 3타 깊게 웅크려 끝까지 당긴 강한 한 발(뒤로 밀리며 버팀).
import os, sys
sys.path.insert(0, os.path.dirname(__file__))
from rig import Body, preview

OUT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "anim")
Z5, Z6 = (0, 0, 0, 0, 0), (0, 0, 0, 0, 0, 0)
LAG = {"look": 0.03, "rhand": 0.0, "lhand": 0.015, "lblade": 0.01}

# 손 자리는 어깨 기준(몸 틀, −Z 앞). 윗몸을 −60° 틀면 왼어깨는 (−0.36, 1.22, −0.62), 오른어깨는 (0.36, 1.22, 0.62)
BOW = (0.04, 0.06, -1.28)          # 활 팔: 과녁 쪽으로 곧게
BOWDIR = (0, 0, 1)                 # 손 앞(−Z)은 몸 쪽 = 손 뒤(+Z)가 과녁(GearVisual 활: 손잡이가 과녁 쪽, 시위가 몸 쪽 −Z)
BOWUP = (0.18, 1, 0)               # 활 위쪽 끝이 살짝 오른쪽(화살 쪽)으로 기운다 — 궁수 자세의 「캔트」
BOWELB = (-1.0, 0.1, 0.25)         # 팔꿈치는 바깥으로(안으로 꺾이면 시위에 팔을 맞는다)
NOCK = (-0.58, 0.12, -1.2)         # 오른손이 활 바로 뒤 시위에(당기기 전)
ANCHOR = (-0.6, 0.14, -0.66)       # 턱 밑까지 당김
ANCHOR_DEEP = (-0.56, 0.18, -0.5)  # 귀까지(3타)
FLICK = (-0.28, 0.3, -0.18)        # 놓은 뒤 손이 뒤·바깥으로 튐
RELB = (0.6, 0.45, 1.0)            # 당길 때 오른 팔꿈치는 뒤로 높게
UT = (0, -60, 0)
STANCE = dict(pelvis=(0, -0.08, 0, 0, 0, 0), lfoot=(-0.06, 0, -0.38, -18, 0), rfoot=(0.1, 0, 0.32, -42, 0))

def ready(**over):
    d = dict(ut=UT, look=(0, 0), lhand=BOW, lblade=BOWDIR, lup=BOWUP, lelbow=BOWELB, rhand=NOCK, blade=(0.2, -0.3, -0.9), relbow=RELB)
    d.update(over)
    return d

def shot(name, draw, rel, hold, back, deep=False):
    """draw = 다 당긴 시각 · rel = 놓는 시각 · hold = 놓은 자세 버티는 끝 · back = 원래 자세"""
    b = Body(name, fps=60)
    b.lag.update(LAG)
    anc = ANCHOR_DEEP if deep else ANCHOR
    lean = 6 if deep else 3
    b.key(0.00, "lin", **ready(), **STANCE)
    # 당기기: 몸을 살짝 젖히며 오른손을 턱(귀)까지. 활 팔은 과녁 쪽으로 더 밀어낸다
    if deep:
        b.key(draw * 0.45, "out", ut=(4, -66, -3), rhand=(-0.6, 0.1, -0.95), relbow=(0.5, 0.3, 1.0),
              pelvis=(0, -0.3, 0.05, -4, 0, 0), lfoot=(-0.08, 0, -0.55, -18, 0), rfoot=(0.14, 0, 0.42, -46, 0))
    b.key(draw, "out", ut=(lean, -64, -4), look=(0, -2), rhand=anc, lhand=(0.04, 0.06, -1.34), relbow=(0.55, 0.55, 1.0),
          **({"pelvis": (0, -0.34, 0.08, -5, 0, 0)} if deep else {}))
    # 조준(아주 짧게 멈춤 — 손끝 떨림 대신 정지)
    b.key(rel - 0.012, "lin", rhand=(anc[0], anc[1], anc[2] + 0.02))
    # 놓기: 오른손이 뒤로 튀고, 활 팔은 살짝 앞·아래로 처지며 몸이 반동으로 뒤로
    b.key(rel + (0.05 if deep else 0.035), "out", ut=(lean + 4, -58, -2), look=(0, 0), rhand=FLICK, blade=(0.6, 0.3, 0.7),
          lhand=(0.06, -0.02, -1.22), relbow=(0.9, 0.2, 0.6),
          **({"pelvis": (0, -0.3, 0.22, -2, 0, 0), "lfoot": (-0.08, 0, -0.55, -18, 0), "rfoot": (0.16, 0, 0.5, -46, 0)} if deep else {}))
    b.key(hold, "lin", ut=(lean + 2, -59, -2), rhand=(FLICK[0] - 0.02, FLICK[1] - 0.06, FLICK[2] + 0.04), lhand=(0.05, 0, -1.24))
    b.key(back, "inout", **ready(), **STANCE)
    # v2: 쏠 준비 자세로 조금 더 버틴다 — 동작이 공격 간격(0.44초)보다 일찍 끝나면 그 사이 대기 동작이 끼어 활이 눕는다
    b.key(back + 0.2, "lin", **ready(), **STANCE)
    b.mark(rel, "Hit", "heavy" if deep else "").mark(draw * 0.6, "Sfx", "draw")
    return b

def a1():
    return shot("a_basic1", draw=0.09, rel=0.12, hold=0.24, back=0.42)

def a2():
    return shot("a_basic2", draw=0.08, rel=0.11, hold=0.22, back=0.40)

def a3():
    return shot("a_basic3", draw=0.17, rel=0.21, hold=0.40, back=0.62, deep=True)

ALL = [a1, a2, a3]
PREVIEW_T = {"a_basic1": [0, 0.05, 0.09, 0.12, 0.16, 0.24, 0.42], "a_basic2": [0, 0.05, 0.08, 0.11, 0.15, 0.22, 0.4],
             "a_basic3": [0, 0.08, 0.17, 0.21, 0.27, 0.4, 0.62]}

if __name__ == "__main__":
    if len(sys.argv) > 1 and sys.argv[1] == "preview":
        os.makedirs("/tmp/animprev", exist_ok=True)
        for f in ALL:
            b = f()
            preview([b], PREVIEW_T[b.name], "/tmp/animprev/%s.png" % b.name)
    else:
        for f in ALL:
            f().save(OUT)
