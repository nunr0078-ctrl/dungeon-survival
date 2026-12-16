# 궁수 평타 v5 (12-16) — 사용자 「시위 당기는 오른팔이 이상하다」
#   원인(v4 를 숫자로 다시 봄): 윗몸을 60°만 틀고 화살 줄을 몸 가운데 왼쪽(x≈−0.3)에 둬서
#     ① 다 당기면 시위 손이 가슴·목 안에 묻혔고(안 보임) ② 팔꿈치가 머리 위(어깨보다 0.58 위)로 솟고 아래팔이 화살과 51° 어긋났다
#     ③ 0.15초 안에 화살통 → 시위 → 턱 → 뒤로 튐을 다 해서 오른팔이 파닥거렸다
#   v5: 진짜 궁수처럼 **옆으로 선다**(윗몸 −78° → 다 당기면 −86°, 가슴이 오른쪽을 봄, 머리만 과녁)
#     · 화살 줄 = 가슴 앞(x≈+0.62) — 시위 손이 가슴 앞을 따라 곧게 뒤로 미끄러진다(몸에 안 묻힘)
#     · 팔꿈치는 화살 줄 뒤(아래팔이 화살과 나란히, 어긋남 10° 안팎) — 뒤에서 보면 팔꿈치가 카메라 쪽, 옆에서 보면 어깨 높이로 수평
#     · 오른팔 움직임은 한 타에 「당김 → 놓으며 뒤로 흐름 → 아래로 돌아 다시 시위」 고리 하나(화살통으로 손 뻗기는 뺌)
#     · 3타는 제자리 반동(뒤로 폴짝 없음 — 사용자)
#   손목은 꺾지 않는다(rfree). 골반은 돌리지 않는다(v1 원칙). Hit = 시위를 놓는 순간
#   python3 tools/anim/archer_v5.py [preview|check|save]
import os, sys
sys.path.insert(0, os.path.dirname(__file__))
import numpy as np
from rig import Body, preview, fk
from archer import BOWUP, STANCE

OUT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "anim")
LAG = {"look": 0.03, "rhand": 0.0, "lhand": 0.015, "lblade": 0.01}
BOWARM = (0.76, 0.1, -1.07)        # 활 팔(왼 어깨 기준): 과녁 쪽으로 곧게, 가슴 앞쪽으로 살짝
BOWELB = (0.2, -1.0, 0.2)          # 활 팔 팔꿈치는 아래로
RB = (0.0, 1.0, 0.15)


def base(ut, lhand=BOWARM, look=(0, 0), **legs):
    return dict(ut=ut, look=look, lhand=lhand, lblade=BOWUP, lup=(0, 0, 1), lelbow=BOWELB, blade=RB, rfree=(1,), **legs)


def reach(pose, z, dx=0.0, dy=0.0, elbow_up=0.06, elbow_out=0.0, back=0.965):
    """시위 손(쥐는 점)을 화살 줄 위 z 자리에 두는 rhand·relbow 를 푼다. 화살 줄 = 그 자세의 활 손(왼손 쥐는 점)에서 곧게 뒤로
    (몸을 낮추면 줄도 같이 내려간다). dx·dy 로 줄에서 벗어남. 팔꿈치는 줄 뒤(손 뒤 back 칸)를 향한다."""
    rh = np.array([0.3, 0.1, -0.6])
    pole = np.array([0.3, 0.1, 1.0])
    for _ in range(8):
        b = Body("s", fps=60)
        b.key(0, "lin", **pose, rhand=tuple(rh), relbow=tuple(pole))
        b.key(0.1, "lin", ut=pose["ut"])
        p = fk(b.pose_at(0.05))
        grip = np.array([p["LeftGrip"][0] + dx, p["LeftGrip"][1] + dy, z])
        rh = rh + (grip - p["RightGrip"])
        pole = grip + np.array([elbow_out, elbow_up, back]) - p["RightUpperArm"]
    return dict(rhand=tuple(np.round(rh, 3)), relbow=tuple(np.round(pole, 3)))


def quick(name, rel, low=False):
    """빠른 한 발: 시위에 건 손을 가슴 앞을 따라 곧게 당김 → 멈칫 → 놓음(rel) → 손이 뒤로 흐르고 아래로 돌아 다시 시위로"""
    b = Body(name, fps=60)
    b.lag.update(LAG)
    dip = -0.22 if low else -0.08
    st = dict(STANCE)
    P0 = base((0, -78, 0), **st)
    r0 = reach(P0, -0.72)
    b.key(0.00, "lin", **P0, **r0)
    # 당기는 중간(줄을 따라 곧게)
    Pm = base((1, -82, -2), pelvis=(0, dip, 0, 0, 0, 0))
    b.key(rel * 0.45, "in", **Pm, **reach(Pm, -0.3, dy=0.01))
    # 다 당김 — 활 팔은 과녁 쪽으로 밀어냄
    Pd = base((3, -86, -3), lhand=(0.76, 0.12, -1.09), look=(0, -2), pelvis=(0, dip, 0, 0, 0, 0))
    rd = reach(Pd, 0.1, dy=0.02)
    b.key(rel * 0.8, "out", **Pd, **rd)
    b.key(rel - 0.008, "lin", **reach(Pd, 0.13, dy=0.02))
    # 놓기: 손이 줄을 따라 뒤로 흐르고 팔꿈치가 뒤로 열림, 윗몸이 살짝 젖혀지고 활 팔이 앞으로 튐
    Pr = base((7, -82, -2), lhand=(0.8, 0.02, -1.04), look=(0, 2), pelvis=(0, dip + 0.02, 0.2, -3, 0, 0),
              lfoot=(-0.06, 0, -0.38, -18, 0), rfoot=(0.12, 0, 0.5, -44, 0))
    b.key(rel + 0.04, "out", **Pr, **reach(Pr, 0.5, dx=0.12, dy=0.1, elbow_up=-0.05, elbow_out=0.3, back=0.7))
    Pr2 = base((6, -81, -2), lhand=(0.78, 0.05, -1.05), pelvis=(0, dip + 0.02, 0.16, -2, 0, 0))
    b.key(rel + 0.11, "lin", **Pr2, **reach(Pr2, 0.5, dx=0.16, dy=0.02, elbow_up=-0.2, elbow_out=0.35, back=0.6))
    # 손이 아래(허리 앞)로 돌아 다시 시위로
    Pb = base((2, -79, 0), **st)
    b.key(0.31, "inout", **Pb, **reach(Pb, -0.15, dx=0.12, dy=-0.57, elbow_up=-0.3, elbow_out=0.3, back=0.6))
    b.key(0.42, "inout", **P0, **r0)
    b.key(0.72, "lin", **P0, **r0)  # 준비 자세로 버팀 — 다음 발이 들어올 때(동작 시간 0.48~0.52)까지 흐려지지 않게(끝 0.14초 전부터 흐려짐) 넉넉히
    b.mark(rel, "Hit").mark(rel * 0.5, "Sfx", "draw")
    return b


def a1():
    return quick("a5_basic1", rel=0.15)


def a2():
    return quick("a5_basic2", rel=0.14, low=True)


def a3():
    """강한 한 발: 깊게 웅크려 어깨 뒤까지 당기고 버팀(0.20~0.255) → 놓으며 제자리에서 크게 젖혀지는 반동, 뒷발이 반 걸음 밀림"""
    b = Body("a5_basic3", fps=60)
    b.lag.update(LAG)
    P0 = base((0, -78, 0), **STANCE)
    r0 = reach(P0, -0.72)
    b.key(0.00, "lin", **P0, **r0)
    Pm = base((3, -84, -2), pelvis=(0, -0.3, 0.04, -4, 0, 0), lfoot=(-0.08, 0, -0.5, -18, 0), rfoot=(0.14, 0, 0.42, -46, 0))
    b.key(0.10, "in", **Pm, **reach(Pm, -0.25))
    Pd = base((6, -90, -4), lhand=(0.76, 0.14, -1.08), look=(0, -3), pelvis=(0, -0.46, 0.14, -7, 0, 0), lfoot=(-0.1, 0, -0.62, -18, 0), rfoot=(0.16, 0, 0.5, -48, 0))
    b.key(0.20, "out", **Pd, **reach(Pd, 0.13, dy=0.03))
    b.key(0.255, "lin", lhand=(0.76, 0.14, -1.09), **reach(Pd, 0.16, dy=0.03))
    Pr = base((16, -80, -2), lhand=(0.82, 0.06, -1.02), look=(0, 5), pelvis=(0, -0.36, 0.3, -1, 0, 0), lfoot=(-0.1, 0, -0.5, -18, 0), rfoot=(0.16, 0, 0.62, -48, 0))
    b.key(0.30, "out", **Pr, **reach(Pr, 0.85, dx=0.2, dy=0.22, elbow_up=-0.1, elbow_out=0.4, back=0.6))
    Pr2 = base((13, -80, -2), lhand=(0.8, 0.06, -1.03), pelvis=(0, -0.38, 0.34, -2, 0, 0))
    b.key(0.40, "lin", **Pr2, **reach(Pr2, 0.85, dx=0.24, dy=0.1, elbow_up=-0.25, elbow_out=0.4, back=0.55))
    Pb = base((6, -79, -1), pelvis=(0, -0.3, 0.3, -3, 0, 0))
    b.key(0.56, "inout", **Pb, **reach(Pb, 0.1, dx=0.14, dy=-0.57, elbow_up=-0.3, elbow_out=0.3, back=0.6))
    b.key(0.62, "inout", lfoot=(-0.08, 0.12, -0.35, -18, 0))
    b.key(0.74, "inout", **P0, **r0)
    b.key(0.86, "lin", **P0, **r0)
    b.mark(0.27, "Hit", "heavy").mark(0.12, "Sfx", "draw")
    return b


ALL = [a1, a2, a3]


def check(b, step=1 / 120):
    """오른팔 검사: 아래팔과 화살 줄 어긋남 · 팔꿈치 높이(어깨 기준) · 시위 손이 가슴 앞면(윗몸 기준 앞 0.5)보다 안쪽인 순간"""
    from rig import euler
    worst_fa, worst_dy, inside = 0, 0, 0
    t = 0.0
    rel = [m[0] for m in b.markers if m[1] == "Hit"][0]
    while t <= b.end:
        P = b.pose_at(t)
        p = fk(P)
        sh, el, wr, g = p["RightUpperArm"], p["RightLowerArm"], p["RightHand"], p["RightGrip"]
        if t <= rel:
            fore = (wr - el) / np.linalg.norm(wr - el)
            arrow = p["LeftGrip"] - g
            arrow /= np.linalg.norm(arrow)
            worst_fa = max(worst_fa, float(np.degrees(np.arccos(np.clip(fore @ arrow, -1, 1)))))
        worst_dy = max(worst_dy, float(el[1] - sh[1]))
        Rw = P["LowerTorso"][1] @ P["UpperTorso"][1]
        loc = Rw.T @ (g - p["UpperTorso"])
        if abs(loc[0]) < 1.0 and -0.2 < loc[1] < 0.75 and abs(loc[2]) < 0.5:
            inside += 1
        t += step
    return round(worst_fa), round(worst_dy, 2), inside


if __name__ == "__main__":
    mode = sys.argv[1] if len(sys.argv) > 1 else "save"
    for f in ALL:
        b = f()
        fa, dy, ins = check(b)
        print(b.name, "%.2fs" % b.end, "· 당길 때 아래팔-화살 어긋남 최대 %d° · 팔꿈치 높이 최대 %+.2f · 손이 몸통 안 %d 프레임" % (fa, dy, ins))
        if mode == "preview":
            os.makedirs("/tmp/animprev", exist_ok=True)
            ts = sorted(set([0.0] + [k[0] for k in b.ch["ut"]]))
            preview([b], ts, "/tmp/animprev/%s.png" % b.name, sword=False)
        elif mode == "save":
            b.save(OUT)
