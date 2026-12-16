# 궁수 평타 v4 (12-16) — 믹사모(v2) 대신 다시 손으로, 전사 v3·도적 v7 과 같은 방식(핵심 자세 + 가속 곡선 + 멈칫)
#   스튜디오 generate_animation 으로 먼저 시험 → 활을 가슴 앞에 비스듬히 든 채 움츠리는 정도라 못 씀(12-16)
#   v1(archer.py) 위에 더한 것:
#     ① 1·2타: 오른손이 어깨 뒤 화살통에서 화살을 뽑아(0.05초) 시위에 걸고 → 턱까지 당겨 아주 짧게 멈칫 → 놓음
#     ② 놓는 순간 반동: 오른손이 뒤·바깥으로 크게 튀고, 윗몸이 뒤로 젖혀지며 골반이 반 걸음 뒤로, 활 팔은 앞으로 밀림
#     ③ 2타는 몸을 반대로 살짝 낮추며(무릎) 빠르게 한 발 — 1타와 리듬이 다르게
#     ④ 3타: 깊게 웅크려 끝까지(귀까지) 당겨 0.06초 버팀 → 놓으며 뒤로 깡충 물러남(공중) → 낮게 착지
#   골반은 돌리지 않는다(v1 원칙 — 걷는 중 조준 방향 어긋남). Hit = 시위를 놓는 순간
#   python3 tools/anim/archer_v4.py [preview|check|save]
import os, sys
sys.path.insert(0, os.path.dirname(__file__))
from rig import Body, preview
from archer import BOW, BOWDIR, BOWUP, BOWELB, NOCK, ANCHOR, ANCHOR_DEEP, RELB, UT, STANCE, LAG

OUT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "anim")
QUIVER = (0.32, 0.5, 0.3)          # 오른 어깨 뒤 화살통(어깨 기준) — 12-16 머리 위로 너무 높던 것 낮춤
FLICK = (-0.12, 0.42, 0.05)        # 놓은 뒤 손이 뒤·바깥·위로 크게 튐(v1 보다 크게)


# 12-14 믹사모 때 활 붙이는 방향이 바뀜(BowCarry HandC0: 활 긴 축 = 손 −Z, 활 앞뒤 = 손 −Y)
#   → 손 −Z(lblade) 가 위(활 끝), 손 +Y(lup) 가 몸 쪽(+Z) 이어야 활이 세로로 서고 시위가 몸 쪽
RB = (0.0, 1.0, 0.15)              # 오른손 손등 쪽(−Z) = 위(시위 당기는 손)
RB_Q = (0.0, 0.35, 1.0)            # 화살통으로 손을 뻗을 때(팔이 위·뒤로)
RB_F = (0.25, 1.0, -0.2)           # 놓은 뒤 튄 손


def ready(**over):
    # 12-16 사용자 「손 모양이 이상함」: 오른손이 팔뚝 쪽으로 140~180° 접혀 있었음 → rfree=1 로 손이 팔뚝을 그대로 따라감(꺾임 0°)
    d = dict(ut=UT, look=(0, 0), lhand=BOW, lblade=BOWUP, lup=(0, 0, 1), lelbow=BOWELB, rhand=NOCK, blade=RB, relbow=RELB, rfree=(1,))
    d.update(over)
    return d


def quick(name, rel, low=False):
    """빠른 한 발: 화살통 → 시위 → 당김 → 멈칫 → 놓음(rel) → 반동 → 준비 자세"""
    b = Body(name, fps=60)
    b.lag.update(LAG)
    dip = -0.22 if low else -0.08
    b.key(0.00, "lin", **ready(), **STANCE)
    # 화살통에서 뽑기(손이 어깨 뒤로)
    b.key(rel * 0.3, "out", rhand=QUIVER, blade=RB_Q, relbow=(0.7, 0.9, 0.6), ut=(2, -56, -2))
    # 시위에 걸고 당기기 시작
    b.key(rel * 0.55, "inout", rhand=NOCK, blade=RB, relbow=RELB, ut=(1, -60, -2),
          pelvis=(0, dip, 0, 0, 0, 0))
    # 다 당김(턱) — 활 팔을 과녁 쪽으로 밀어냄
    b.key(rel * 0.85, "out", ut=(3, -64, -4), look=(0, -2), rhand=ANCHOR, lhand=(0.04, 0.06, -1.36), relbow=(0.55, 0.6, 1.0))
    b.key(rel - 0.008, "lin", rhand=(ANCHOR[0], ANCHOR[1], ANCHOR[2] + 0.03))
    # 놓기 + 반동
    b.key(rel + 0.04, "out", ut=(9, -56, -2), look=(0, 2), rhand=FLICK, blade=RB_F, lhand=(0.08, -0.04, -1.24), relbow=(0.9, 0.5, 0.5),
          pelvis=(0, dip + 0.02, 0.22, -3, 0, 0), lfoot=(-0.06, 0, -0.38, -18, 0), rfoot=(0.12, 0, 0.5, -44, 0))
    b.key(rel + 0.14, "lin", ut=(7, -57, -2), rhand=(FLICK[0] - 0.04, FLICK[1] - 0.1, FLICK[2] + 0.06), lhand=(0.06, 0, -1.25),
          pelvis=(0, dip + 0.02, 0.18, -2, 0, 0))
    b.key(0.42, "inout", **ready(), **STANCE)
    b.key(0.56, "lin", **ready(), **STANCE)  # 준비 자세로 버팀(사이에 대기 동작이 끼어 활이 눕지 않게)
    b.mark(rel, "Hit").mark(rel * 0.6, "Sfx", "draw")
    return b


def a1():
    return quick("a4_basic1", rel=0.15)


def a2():
    return quick("a4_basic2", rel=0.14, low=True)


def a3():
    """강한 한 발: 웅크려 귀까지 당기고 버팀 → 놓으며 뒤로 깡충 물러남 → 낮게 착지"""
    b = Body("a4_basic3", fps=60)
    b.lag.update(LAG)
    b.key(0.00, "lin", **ready(), **STANCE)
    b.key(0.06, "out", rhand=QUIVER, blade=RB_Q, relbow=(0.7, 0.9, 0.6), ut=(4, -56, -2),
          pelvis=(0, -0.2, 0.02, -2, 0, 0), lfoot=(-0.08, 0, -0.5, -18, 0), rfoot=(0.14, 0, 0.42, -46, 0))
    b.key(0.11, "inout", rhand=NOCK, blade=RB, relbow=RELB, ut=(4, -62, -3), pelvis=(0, -0.38, 0.05, -5, 0, 0))
    b.key(0.20, "out", ut=(7, -68, -4), look=(0, -3), rhand=ANCHOR_DEEP, lhand=(0.04, 0.08, -1.4), relbow=(0.5, 0.7, 1.05),
          pelvis=(0, -0.46, 0.08, -7, 0, 0), lfoot=(-0.1, 0, -0.62, -18, 0), rfoot=(0.16, 0, 0.5, -48, 0))
    b.key(0.255, "lin", rhand=(ANCHOR_DEEP[0], ANCHOR_DEEP[1], ANCHOR_DEEP[2] + 0.03), lhand=(0.04, 0.08, -1.42))
    # 놓기(12-16 사용자 「뒤로 폴짝 뛰는 건 없는 게 낫다 — 화면 흔들림·효과로」): 제자리에서 크게 젖혀지는 반동 + 뒷발로 반 걸음 미끄러짐
    b.key(0.30, "out", ut=(18, -52, -2), look=(0, 5), rhand=(-0.05, 0.5, 0.12), blade=RB_F, lhand=(0.12, 0.04, -1.3), relbow=(1.0, 0.6, 0.4),
          pelvis=(0, -0.36, 0.3, -1, 0, 0), lfoot=(-0.1, 0, -0.5, -18, 0), rfoot=(0.16, 0, 0.62, -48, 0))
    b.key(0.40, "lin", ut=(15, -54, -2), rhand=(-0.1, 0.42, 0.16), pelvis=(0, -0.38, 0.34, -2, 0, 0))
    b.key(0.52, "out", ut=(10, -57, -2), pelvis=(0, -0.3, 0.3, -3, 0, 0))
    b.key(0.62, "inout", lfoot=(-0.08, 0.12, -0.35, -18, 0))
    b.key(0.72, "inout", **ready(), **STANCE)
    b.key(0.86, "lin", **ready(), **STANCE)
    b.mark(0.27, "Hit", "heavy").mark(0.15, "Sfx", "draw")
    return b


ALL = [a1, a2, a3]

if __name__ == "__main__":
    mode = sys.argv[1] if len(sys.argv) > 1 else "save"
    for f in ALL:
        b = f()
        print(b.name, "%.2fs" % b.end)
        if mode == "preview":
            os.makedirs("/tmp/animprev", exist_ok=True)
            ts = sorted(set([0.0] + [k[0] for k in b.ch["ut"]]))
            preview([b], ts, "/tmp/animprev/%s.png" % b.name)
        elif mode == "save":
            b.save(OUT)
