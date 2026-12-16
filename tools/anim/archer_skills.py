# 궁수 스킬 동작 9개 v1 (12-16) — 평타 v5(옆으로 서서 가슴 앞을 따라 당김) 기준
#   사용자: 「다음거 넘어가 계속 진행해 쭉 진행하고 한번에 컨펌」(12-16) — 도적 스킬 v5 다음 차례
#   원칙(전사·도적에서 배운 것): 핵심 자세 + 가속 곡선 · 감고 멈칫(예비 동작이 보이게) · 놓는 순간 반동 · 끝 자세 버팀 · 준비 자세로 회수
#   활은 왼손(lblade = 활 몸 방향, lup = 손 등), 시위 손은 「화살 줄」 위를 따라 곧게 당긴다(aim_reach). 손목은 꺾지 않는다(rfree)
#   온몸: 관통 화살 · 후방 도약 · 덫 설치 · 산탄 사격 / 윗몸만(걸으며 쏨): 화살비 · 빙결 화살 · 표식 사격 · 사냥매 · 폭풍 연사(반복)
#   at(Anims.skill) = Hit/Fx 마커 시각. python3 tools/anim/archer_skills.py [check|preview [이름…]|save]
import os, sys, math
sys.path.insert(0, os.path.dirname(__file__))
import numpy as np
from rig import Body, preview, fk
from archer_v5 import LAG, BOWARM, BOWELB, STANCE

OUT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "anim")
FPS = 60
UT0 = (0, -78, 0)


def rotx(v, deg):
    """몸 틀 X축(오른쪽)으로 deg 만큼 — 앞(−Z)이 위(+Y)로 들린다"""
    a = math.radians(deg)
    x, y, z = v
    return (x, y * math.cos(a) - z * math.sin(a), y * math.sin(a) + z * math.cos(a))


def roty(v, deg):
    a = math.radians(deg)
    x, y, z = v
    return (x * math.cos(a) + z * math.sin(a), y, -x * math.sin(a) + z * math.cos(a))


def bow(ut=UT0, pitch=0.0, cant=0.0, look=(0, 0), arm=BOWARM, **legs):
    """활 든 기본(평타 v5 base) + pitch: 활을 위로 겨눔(도) · cant: 활을 눕힘(도, 산탄)"""
    lb = rotx((0.18, 1, 0), pitch)
    lu = rotx((0, 0, 1), pitch)
    if cant:
        a = math.radians(cant)
        lb = (lb[0] * math.cos(a) + lb[1] * math.sin(a), -lb[0] * math.sin(a) + lb[1] * math.cos(a), lb[2])
    return dict(ut=ut, look=look, lhand=rotx(arm, pitch), lblade=lb, lup=lu, lelbow=BOWELB, blade=(0.0, 1.0, 0.15), rfree=(1,), **legs)


def aim_reach(pose, d, pitch=0.0, dx=0.0, dy=0.0, elbow_up=0.06, elbow_out=0.0, back=0.965):
    """시위 손(쥐는 점)을 화살 줄 위, 활 손에서 뒤로 d 칸 자리에 두는 rhand·relbow 를 푼다.
    화살 줄 = 활 손에서 겨눈 쪽(pitch 만큼 들린 앞)의 반대로. dx·dy 는 줄에서 벗어남(몸 틀). 팔꿈치는 줄 뒤를 향한다."""
    aim = np.array(rotx((0, 0, -1), pitch))
    up = np.array(rotx((0, 1, 0), pitch))
    rh = np.array([0.3, 0.1, -0.6])
    pole = np.array([0.3, 0.1, 1.0])
    for _ in range(10):
        b = Body("s", fps=60)
        b.key(0, "lin", **pose, rhand=tuple(rh), relbow=tuple(pole))
        b.key(0.1, "lin", ut=pose["ut"])
        p = fk(b.pose_at(0.05))
        grip = p["LeftGrip"] - aim * d + np.array([dx, 0, 0]) + up * dy
        rh = rh + (grip - p["RightGrip"])
        pole = grip + np.array([elbow_out, 0, 0]) + up * elbow_up - aim * back - p["RightUpperArm"]
    return dict(rhand=tuple(np.round(rh, 3)), relbow=tuple(np.round(pole, 3)))


def hold(b, t, **over):
    for ch in list(b.ch):
        if ch not in over:
            b.key(t, "lin", **{ch: tuple(float(x) for x in b._sample(ch, t))})
    if over:
        b.key(t, "lin", **over)


NOCKD, FULLD, DEEPD = 1.34, 2.16, 2.32  # 시위에 건 자리 · 턱까지 · 귀 뒤까지(활 손에서 뒤로)


def ready_up(b, t=0.0, mode="lin"):
    P0 = bow(**STANCE) if b.full or b.legs else bow()
    b.key(t, mode, **P0, **aim_reach(P0, NOCKD))
    return P0


def pierce():
    """관통 화살(0.9초): 뒷발을 크게 빼며 깊게 가라앉고 귀 뒤까지 끝까지 당겨 기를 모음(0.16~0.36 멈칫, 화살 끝에 빛이 모임) →
    놓는 순간(0.38) 윗몸이 크게 젖혀지는 반동 + 앞발이 밀리며 반 걸음 미끄러짐 → 버팀"""
    b = Body("a_pierce", full=True, fps=FPS)
    b.lag.update(LAG)
    P0 = bow(**STANCE)
    r0 = aim_reach(P0, NOCKD)
    b.key(0.00, "lin", **P0, **r0)
    legs = dict(pelvis=(0, -0.42, 0.12, -6, 0, 0), lfoot=(-0.1, 0, -0.72, -16, 0), rfoot=(0.18, 0, 0.62, -50, 0))
    Pm = bow((3, -84, -2), **legs)
    b.key(0.10, "in", **Pm, **aim_reach(Pm, 1.75, dy=0.01))
    Pd = bow((6, -92, -4), look=(0, -3), arm=(0.78, 0.14, -1.1), pelvis=(0, -0.5, 0.16, -8, 0, 0),
             lfoot=(-0.1, 0, -0.78, -16, 0), rfoot=(0.18, 0, 0.66, -50, 0))
    b.key(0.16, "out", **Pd, **aim_reach(Pd, DEEPD, dy=0.03))
    hold(b, 0.36, **aim_reach(Pd, DEEPD + 0.04, dy=0.03))
    Pr = bow((18, -80, -2), look=(0, 6), arm=(0.84, 0.04, -1.02), pelvis=(0, -0.4, 0.42, 0, 0, 0),
             lfoot=(-0.1, 0, -0.55, -16, 0), rfoot=(0.18, 0, 0.82, -50, 0))
    b.key(0.42, "out", **Pr, **aim_reach(Pr, 3.0, dx=0.25, dy=0.25, elbow_up=-0.1, elbow_out=0.4, back=0.6))
    Pr2 = bow((14, -80, -2), arm=(0.8, 0.06, -1.03), pelvis=(0, -0.42, 0.44, -2, 0, 0), lfoot=(-0.1, 0, -0.55, -16, 0), rfoot=(0.18, 0, 0.82, -50, 0))
    hold(b, 0.62, **Pr2, **aim_reach(Pr2, 3.0, dx=0.28, dy=0.12, elbow_up=-0.25, elbow_out=0.4, back=0.55))
    b.key(0.76, "inout", lfoot=(-0.08, 0.12, -0.4, -18, 0))
    b.key(0.90, "inout", **P0, **r0)
    b.mark(0.38, "Hit", "heavy").mark(0.12, "Sfx", "draw").mark(0.16, "Fx")
    return b


def rain():
    """화살비(윗몸, 0.72초): 활을 하늘로 55° 들어 올리며 윗몸을 젖히고 당김(0.18) → 잠깐 멈칫 → 하늘로 쏨(0.26) → 활 팔이 위로 튀고 버팀"""
    b = Body("a_rain", legs=False, fps=FPS)
    b.lag.update(LAG)
    P0 = bow()
    r0 = aim_reach(P0, NOCKD)
    b.key(0.00, "lin", **P0, **r0)
    Pm = bow((-8, -80, -2), pitch=35, look=(0, 20))
    b.key(0.10, "in", **Pm, **aim_reach(Pm, 1.6, pitch=35))
    Pd = bow((-14, -84, -3), pitch=55, look=(0, 34))
    b.key(0.18, "out", **Pd, **aim_reach(Pd, FULLD, pitch=55, dy=0.02))
    hold(b, 0.245, **aim_reach(Pd, FULLD + 0.03, pitch=55, dy=0.02))
    Pr = bow((-18, -80, -2), pitch=62, look=(0, 38), arm=(0.8, 0.0, -1.04))
    b.key(0.30, "out", **Pr, **aim_reach(Pr, 2.9, pitch=62, dx=0.2, dy=0.2, elbow_up=-0.1, elbow_out=0.35, back=0.6))
    hold(b, 0.46)
    b.key(0.72, "inout", **P0, **r0)
    b.mark(0.26, "Hit").mark(0.1, "Sfx", "draw")
    return b


def leap():
    """후방 도약(0.78초): 무릎을 굽혀 웅크림(0.06) → 뒤로 몸을 날리며(서버가 0.06~0.36 뒤로 옮김) 공중에서 다리를 접고 윗몸을 앞으로 숙여 겨눔 →
    공중에서 쏨(0.2) → 착지(0.38) 한쪽 무릎을 굽혀 미끄러지며 버팀"""
    b = Body("a_leap", full=True, fps=FPS)
    b.lag.update(LAG)
    P0 = bow(**STANCE)
    r0 = aim_reach(P0, NOCKD)
    b.key(0.00, "lin", **P0, **r0)
    Pc = bow((-4, -80, 0), pelvis=(0, -0.55, -0.1, 10, 0, 0), lfoot=(-0.08, 0, -0.38, -18, 0), rfoot=(0.12, 0, 0.32, -42, 0))
    b.key(0.06, "out", **Pc, **aim_reach(Pc, 1.5))
    Pa = bow((-14, -84, -2), look=(0, -6), pelvis=(0, 0.6, 0.2, -18, 0, 0),
             lfoot=(-0.1, 0.85, 0.1, -60, 0), rfoot=(0.14, 0.55, 0.65, -80, 0))
    b.key(0.15, "out", **Pa, **aim_reach(Pa, FULLD, dy=0.02))
    hold(b, 0.19, **aim_reach(Pa, FULLD + 0.02, dy=0.02))
    Pr = bow((-4, -80, -2), look=(0, 2), arm=(0.8, 0.04, -1.04), pelvis=(0, 0.45, 0.35, -10, 0, 0),
             lfoot=(-0.1, 0.6, -0.1, -40, 0), rfoot=(0.14, 0.35, 0.6, -60, 0))
    b.key(0.24, "out", **Pr, **aim_reach(Pr, 2.9, dx=0.2, dy=0.2, elbow_up=-0.1, elbow_out=0.35, back=0.6))
    Pl = bow((-10, -80, -2), pelvis=(0, -0.6, 0.1, 8, 0, 0), lfoot=(-0.1, 0, -0.55, -14, 0), rfoot=(0.16, 0.05, 0.62, -70, 0))
    b.key(0.38, "in", **Pl, **aim_reach(Pl, 1.6, dx=0.1, dy=-0.3, elbow_up=-0.2, elbow_out=0.3, back=0.6))
    hold(b, 0.56)
    b.key(0.78, "inout", **P0, **r0)
    b.mark(0.2, "Hit").mark(0.06, "Fx").mark(0.38, "Sfx", "land")
    return b


def frost():
    """빙결 화살(윗몸, 0.72초): 당기며 화살촉 앞에 서리를 모음 — 다 당긴 채 멈칫(0.14~0.30, 손끝이 살짝 떨림 대신 정지) → 놓음(0.32) → 반동·버팀"""
    b = Body("a_frost", legs=False, fps=FPS)
    b.lag.update(LAG)
    P0 = bow()
    r0 = aim_reach(P0, NOCKD)
    b.key(0.00, "lin", **P0, **r0)
    Pd = bow((3, -86, -3), look=(0, -2), arm=(0.76, 0.12, -1.09))
    b.key(0.14, "out", **Pd, **aim_reach(Pd, FULLD, dy=0.02))
    hold(b, 0.30, **aim_reach(Pd, FULLD + 0.05, dy=0.02))
    Pr = bow((8, -82, -2), look=(0, 2), arm=(0.8, 0.02, -1.04))
    b.key(0.36, "out", **Pr, **aim_reach(Pr, 2.9, dx=0.14, dy=0.12, elbow_up=-0.05, elbow_out=0.3, back=0.7))
    hold(b, 0.5)
    b.key(0.72, "inout", **P0, **r0)
    b.mark(0.32, "Hit").mark(0.06, "Fx").mark(0.06, "Sfx", "draw")
    return b


def trap():
    """덫 설치(0.78초): 활은 왼손에 든 채 오른 무릎을 꿇으며 내려앉고(0.18) 오른손이 허리춤의 덫을 꺼내 앞 바닥에 탁 내려 놓음(0.30) →
    두 손으로 덫을 벌려 거는 듯 손을 펴고(0.38) 일어남"""
    b = Body("a_trap", full=True, fps=FPS)
    b.lag.update(LAG)
    P0 = bow(**STANCE)
    r0 = aim_reach(P0, NOCKD)
    b.key(0.00, "lin", **P0, **r0)
    b.key(0.10, "out", ut=(-6, -40, 0), look=(10, -10), rhand=(0.55, -0.55, 0.15), relbow=(0.6, -0.6, 0.3), blade=(0, -1, 0.1),
          lhand=(-0.4, -0.6, -0.6), lblade=(0.2, 1, 0.2), lup=(0, 0, 1),
          pelvis=(0, -0.45, 0, 6, -10, 0), lfoot=(-0.1, 0, -0.45, -6, 0), rfoot=(0.14, 0, 0.35, -20, 0))
    b.key(0.22, "out", ut=(-32, -12, 0), look=(0, -30), rhand=(0.1, -0.7, -1.0), relbow=(0.6, -0.2, 0.3),
          lhand=(-0.55, -0.55, -0.55), pelvis=(0, -1.15, -0.1, 14, -6, 0), lfoot=(-0.12, 0, -0.65, 8, 0), rfoot=(0.15, 0.12, 0.45, -72, 0))
    b.key(0.30, "in", ut=(-38, -10, 0), rhand=(0.05, -0.95, -1.05))
    hold(b, 0.38, rhand=(0.25, -0.85, -0.9), ut=(-36, -12, 0))
    hold(b, 0.5)
    b.key(0.64, "inout", pelvis=(0, -0.45, 0, 4, 0, 0), lfoot=(-0.08, 0.1, -0.45, -14, 0))
    b.key(0.78, "inout", **P0, **r0)
    b.mark(0.30, "Hit").mark(0.3, "Sfx", "metal")
    return b


def scatter():
    """산탄 사격(0.62초): 활을 옆으로 눕히고(70°) 한 걸음 내딛으며 빠르게 당겨(0.14) → 놓음(0.18), 반동으로 뒤로 반 걸음 밀리며 버팀"""
    b = Body("a_scatter", full=True, fps=FPS)
    b.lag.update(LAG)
    P0 = bow(**STANCE)
    r0 = aim_reach(P0, NOCKD)
    b.key(0.00, "lin", **P0, **r0)
    Pc = bow((-4, -84, -4), cant=-70, pelvis=(0, -0.3, -0.25, -6, 0, 0), lfoot=(-0.08, 0, -0.75, -16, 0), rfoot=(0.14, 0, 0.3, -46, 0))
    b.key(0.08, "in", **Pc, **aim_reach(Pc, 1.6))
    Pd = bow((-6, -88, -6), cant=-74, look=(0, -2), pelvis=(0, -0.36, -0.3, -8, 0, 0), lfoot=(-0.08, 0, -0.8, -16, 0), rfoot=(0.14, 0, 0.3, -46, 0))
    b.key(0.14, "out", **Pd, **aim_reach(Pd, FULLD, dy=0.02))
    hold(b, 0.17)
    Pr = bow((12, -80, -2), cant=-66, look=(0, 4), arm=(0.82, 0.04, -1.02), pelvis=(0, -0.3, 0.35, -2, 0, 0),
             lfoot=(-0.08, 0, -0.45, -16, 0), rfoot=(0.16, 0, 0.72, -48, 0))
    b.key(0.24, "out", **Pr, **aim_reach(Pr, 2.9, dx=0.25, dy=0.2, elbow_up=-0.1, elbow_out=0.4, back=0.6))
    hold(b, 0.4)
    b.key(0.62, "inout", **P0, **r0)
    b.mark(0.18, "Hit", "heavy").mark(0.06, "Sfx", "draw")
    return b


def mark():
    """표식 사격(윗몸, 0.8초): 천천히 끝까지 당겨 고개를 화살 줄에 붙이고 겨눔(0.22~0.38 멈칫, 눈이 과녁에) → 정확히 놓음(0.40) → 짧은 반동"""
    b = Body("a_mark", legs=False, fps=FPS)
    b.lag.update(LAG)
    P0 = bow()
    r0 = aim_reach(P0, NOCKD)
    b.key(0.00, "lin", **P0, **r0)
    Pm = bow((2, -82, -2))
    b.key(0.12, "inout", **Pm, **aim_reach(Pm, 1.8))
    Pd = bow((5, -88, -6), look=(-4, -4), arm=(0.76, 0.12, -1.1))
    b.key(0.22, "out", **Pd, **aim_reach(Pd, FULLD + 0.05, dy=0.04))
    hold(b, 0.38, **aim_reach(Pd, FULLD + 0.08, dy=0.04))
    Pr = bow((7, -84, -4), look=(-2, -2), arm=(0.78, 0.08, -1.08))
    b.key(0.44, "out", **Pr, **aim_reach(Pr, 2.7, dx=0.1, dy=0.08, elbow_up=-0.02, elbow_out=0.25, back=0.75))
    hold(b, 0.58)
    b.key(0.80, "inout", **P0, **r0)
    b.mark(0.40, "Hit").mark(0.12, "Sfx", "draw").mark(0.22, "Fx")
    return b


def hawk():
    """사냥매(윗몸, 0.72초): 오른팔을 들어 손가락을 입에 대고 휘파람(0.12, 고개 듦) → 오른팔을 하늘로 쭉 뻗어 매를 띄움(0.26) →
    팔을 앞으로 내리며 사냥감을 가리킴(0.4) — 활은 왼손에 낮게"""
    b = Body("a_hawk", legs=False, fps=FPS)
    b.lag.update(LAG)
    P0 = bow()
    r0 = aim_reach(P0, NOCKD)
    b.key(0.00, "lin", **P0, **r0)
    low = dict(lhand=(-0.35, -1.0, -0.4), lblade=(0.2, 1, -0.2), lup=(0, 0, 1), lelbow=(-0.6, -0.6, 0.3))
    b.key(0.12, "out", ut=(-4, -20, 0), look=(0, 20), rhand=(-0.35, 0.55, -0.55), relbow=(0.7, 0.2, -0.2), blade=(0, 1, 0), **low)
    hold(b, 0.18)
    b.key(0.26, "out", ut=(-10, -8, 4), look=(-4, 40), rhand=(-0.1, 1.3, -0.2), relbow=(0.6, 0.2, 0.3), blade=(0, 1, 0))
    b.key(0.40, "inout", ut=(4, -24, 0), look=(4, -2), rhand=(-0.2, 0.15, -1.3), relbow=(0.6, -0.2, 0.3))
    hold(b, 0.52)
    b.key(0.72, "inout", **P0, **r0)
    b.mark(0.26, "Hit").mark(0.12, "Sfx", "whistle")
    return b


STORM_STEP = 0.2


def storm():
    """폭풍 연사(윗몸, 반복 0.4초에 두 발): 시위 손이 화살 줄을 따라 짧게 빠르게 오감 — 한 발 = 당김(0.06) → 놓음(0.1) → 손 돌아옴(0.2).
    윗몸이 쏠 때마다 조금씩 흔들림(같은 자세 반복이 기계 같지 않게). 반복(loop)으로 틀고 AnimPlay.skill(loopFor) 로 끝낸다"""
    b = Body("a_storm", legs=False, fps=FPS, loop=True)
    b.lag.update(LAG)
    P0 = bow((2, -84, -2), arm=(0.78, 0.1, -1.08))
    rn = aim_reach(P0, 1.5)
    b.key(0.00, "lin", **P0, **rn)
    for i in range(2):
        t0 = i * STORM_STEP
        s = 1 if i == 0 else -1
        Pd = bow((3 + s, -86, -3 + s), look=(s, -2), arm=(0.77, 0.12, -1.09))
        b.key(t0 + 0.07, "out", **Pd, **aim_reach(Pd, 2.05, dy=0.02))
        Pr = bow((7, -82, -2 + s), arm=(0.8, 0.05, -1.05))
        b.key(t0 + 0.12, "out", **Pr, **aim_reach(Pr, 2.6, dx=0.12, dy=0.1, elbow_up=-0.05, elbow_out=0.25, back=0.7))
        b.key(t0 + STORM_STEP, "inout", **P0, **rn)
    b.mark(0.1, "Hit")
    return b


ALL = {"a_pierce": pierce, "a_rain": rain, "a_leap": leap, "a_frost": frost, "a_trap": trap, "a_scatter": scatter,
       "a_mark": mark, "a_hawk": hawk, "a_storm": storm}


def arm_check(b, step=1 / 120):
    """시위 손이 몸통 안에 묻힌 프레임 수 · 팔꿈치 높이 최대"""
    t, inside, dy = 0.0, 0, 0
    while t <= b.end:
        P = b.pose_at(t)
        p = fk(P)
        g = p["RightGrip"]
        Rw = P["LowerTorso"][1] @ P["UpperTorso"][1]
        loc = Rw.T @ (g - p["UpperTorso"])
        if abs(loc[0]) < 1.0 and -0.2 < loc[1] < 0.75 and abs(loc[2]) < 0.45:
            inside += 1
        dy = max(dy, float(p["RightLowerArm"][1] - p["RightUpperArm"][1]))
        t += step
    return inside, round(dy, 2)


if __name__ == "__main__":
    import json, kfs
    mode = sys.argv[1] if len(sys.argv) > 1 else "check"
    names = sys.argv[2:] or list(ALL)
    for nm in names:
        b = ALL[nm]()
        ins, dy = arm_check(b)
        print(nm, "%.2fs" % b.end, "· 시위 손이 몸통 안 %d 프레임 · 팔꿈치 높이 최대 %+.2f" % (ins, dy))
        if mode == "preview":
            os.makedirs("/tmp/animprev", exist_ok=True)
            ts = sorted(set([0.0] + [round(k[0], 3) for k in b.ch["ut"]]))
            if len(ts) > 10:
                ts = ts[:: max(1, len(ts) // 10)]
            preview([b], ts, "/tmp/animprev/%s.png" % nm, sword=False)
        elif mode == "save":
            for a in b.tracks():
                json.dump(a, open(os.path.join(OUT, a["name"] + ".json"), "w"))
                open(os.path.join(OUT, a["name"] + ".rbxmx"), "w").write(kfs.to_rbxmx(a))
                print("  saved", a["name"])
