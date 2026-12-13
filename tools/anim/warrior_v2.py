# 전사 한손검 평타 v2 (12-14, 사용자: 「한번 시작해봐 모션만들어봐」 — 믹사모·현실 동작 말고 로블록스식 핵심 자세 + 가속 곡선)
#   원칙(docs/VFX_GUIDE.md 애니메이션):
#     준비(크게 감고 잠깐 멈춤) → 휘두름(3~4프레임에 통과) → 타격 자세에서 멈춤·반동 → 회복
#     칼날은 늘 몸 바깥을 향한다(반지름 방향) — 몸·머리·다리를 뚫으면 clip_check 가 잡는다
#     1타 오른쪽→왼쪽 가로베기 · 2타 왼쪽 아래→오른쪽 위 되받아 올려베기 · 3타 두 손으로 머리 위에서 내려찍기(묵직하게)
#   python3 tools/anim/warrior_v2.py [preview|check]  → assets/anim/w2_basic*.rbxmx (상체 + _legs)
import os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(__file__))
from rig import Body, preview, fk

OUT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "anim")
FPS = 60
Z5 = (0, 0, 0, 0, 0)
# 전투 대기(평타 끝에 돌아오는 자세): 살짝 낮춘 무게중심, 칼끝은 앞 위
GUARD = dict(ut=(4, -12, 0), look=(0, 0), rhand=(0.3, -0.8, -0.65), blade=(0.15, 0.6, -0.78), lhand=(-0.45, -0.95, -0.25), lgrip=(0,))
GUARD_LEGS = dict(pelvis=(0, -0.12, 0, 0, -8, 0), lfoot=(0, 0, -0.3, 6, 0), rfoot=(0.05, 0, 0.2, -12, 0))
LAG = {"look": 0.04, "lhand": 0.035, "blade": 0.0}


def hit1():
    """1타: 오른쪽 뒤로 크게 감았다(0.16~0.20 멈춤) → 0.04초 만에 가로로 쓸어 왼쪽 앞에서 멈춤. 타격 0.245"""
    b = Body("w2_basic1", fps=FPS)
    b.lag.update(LAG)
    b.key(0.00, "lin", **GUARD, **GUARD_LEGS)
    b.key(0.16, "out", ut=(8, -55, -6), look=(-4, -4), rhand=(0.8, 0.35, 0.5), blade=(0.55, 0.15, 0.82), lhand=(-0.45, 0.0, -1.0),
          pelvis=(0.05, -0.30, 0.15, 4, -25, 0), lfoot=(0, 0, -0.45, 10, 0), rfoot=(0.1, 0, 0.3, -22, 0))
    b.key(0.20, "lin", ut=(9, -60, -7), rhand=(0.82, 0.38, 0.58), blade=(0.5, 0.18, 0.85))
    b.key(0.225, "in", ut=(2, -20, -2), rhand=(0.75, 0.15, -0.85), blade=(0.85, 0.0, -0.5), lhand=(-0.5, -0.4, -0.6))
    b.key(0.245, "lin", ut=(-4, 15, 3), look=(4, 0), rhand=(0.05, 0.05, -1.35), blade=(-0.1, 0.0, -1.0),
          pelvis=(0.0, -0.40, -0.45, -4, 8, 0), lfoot=(-0.03, 0, -0.95, 6, 0))
    b.key(0.27, "lin", ut=(-10, 55, 8), look=(12, 0), rhand=(-0.95, 0.0, -0.75), blade=(-0.9, -0.05, -0.35), lhand=(-0.65, -0.75, 0.35),
          pelvis=(-0.05, -0.46, -0.72, -8, 28, 0), lfoot=(-0.05, 0, -1.2, 8, 0), rfoot=(0.1, 0.05, 0.25, 0, -28))
    b.key(0.30, "out", ut=(-12, 62, 9), rhand=(-1.05, -0.05, -0.45), blade=(-0.98, -0.08, 0.15))
    b.key(0.44, "out", ut=(-9, 56, 7), rhand=(-1.0, -0.1, -0.45), blade=(-0.95, -0.12, 0.2), pelvis=(-0.05, -0.42, -0.7, -7, 26, 0))
    b.key(0.72, "inout", **GUARD, **GUARD_LEGS)
    b.mark(0.245, "Hit").mark(0.20, "Sfx", "swing")
    return b


def hit2():
    """2타: 1타 끝(칼이 왼쪽)에서 더 낮게 감았다가 → 왼쪽 아래에서 오른쪽 위로 올려 베며 오른발이 나감. 타격 0.175"""
    b = Body("w2_basic2", fps=FPS)
    b.lag.update(LAG)
    b.key(0.00, "lin", ut=(-9, 56, 7), look=(12, 0), rhand=(-1.0, -0.1, -0.45), blade=(-0.95, -0.12, 0.2), lhand=(-0.65, -0.75, 0.35),
          pelvis=(-0.05, -0.42, -0.7, -7, 26, 0), lfoot=(-0.05, 0, -1.2, 8, 0), rfoot=(0.1, 0.05, 0.25, 0, -28))
    b.key(0.12, "out", ut=(-16, 70, 12), look=(6, -6), rhand=(-1.0, -0.6, 0.05), blade=(-0.75, -0.45, 0.48), lhand=(-0.2, -0.3, -1.0),
          pelvis=(-0.06, -0.55, -0.6, -12, 36, 0))
    b.key(0.145, "lin", ut=(-17, 72, 12), rhand=(-1.02, -0.62, 0.08), blade=(-0.72, -0.48, 0.5))
    b.key(0.16, "in", ut=(-8, 35, 6), rhand=(-0.75, -0.45, -0.9), blade=(-0.85, -0.3, -0.42))
    b.key(0.175, "lin", ut=(0, 0, 0), look=(0, 4), rhand=(0.15, -0.15, -1.35), blade=(0.0, 0.25, -0.97),
          pelvis=(0.0, -0.3, -0.85, -2, 0, 0), rfoot=(0.15, 0.15, -0.5, -6, -10))
    b.key(0.195, "lin", ut=(10, -45, -9), look=(-10, 10), rhand=(0.95, 0.65, -0.55), blade=(0.8, 0.5, -0.32), lhand=(-0.7, -0.6, 0.45),
          pelvis=(0.05, -0.12, -0.98, 5, -25, 0), rfoot=(0.22, 0, -1.05, -14, 0), lfoot=(-0.05, 0.03, -1.2, 8, -20))
    b.key(0.22, "out", ut=(13, -55, -11), rhand=(1.0, 0.85, -0.2), blade=(0.78, 0.6, 0.15))
    b.key(0.36, "out", ut=(11, -50, -9), rhand=(0.98, 0.8, -0.18), blade=(0.78, 0.58, 0.2))
    b.key(0.50, "inout", lfoot=(-0.02, 0.14, -0.6, 4, 0))
    b.key(0.64, "inout", **GUARD, **GUARD_LEGS)
    b.mark(0.175, "Hit").mark(0.145, "Sfx", "swing")
    return b


def hit3():
    """3타(마무리): 두 손으로 칼을 머리 위 뒤로 들어 올려 몸을 젖히고(0.22~0.30 버팀) → 0.08초 만에 내려찍고 깊게 주저앉아 멈춤. 타격 0.38"""
    b = Body("w2_basic3", fps=FPS)
    b.lag.update(LAG)
    b.key(0.00, "lin", ut=(11, -50, -9), look=(-10, 10), rhand=(0.98, 0.8, -0.18), blade=(0.78, 0.58, 0.2), lhand=(-0.7, -0.6, 0.45), lgrip=(0,),
          pelvis=(0.05, -0.12, -0.98, 5, -25, 0), rfoot=(0.22, 0, -1.05, -14, 0), lfoot=(-0.05, 0.03, -1.2, 8, -20))
    b.key(0.10, "inout", lgrip=(1,))
    b.key(0.22, "out", ut=(20, -8, 0), look=(0, 14), rhand=(0.25, 1.15, 0.55), blade=(-0.15, 0.25, 0.96),
          pelvis=(0, 0.05, -0.55, 10, -8, 0), lfoot=(-0.15, 0, -0.85, 6, 0), rfoot=(0.2, 0.05, 0.1, -16, -10))
    b.key(0.30, "lin", ut=(23, -8, 0), rhand=(0.25, 1.2, 0.62), blade=(-0.15, 0.15, 0.98), pelvis=(0, 0.1, -0.5, 12, -8, 0))
    b.key(0.345, "in", ut=(4, -4, 0), look=(0, 0), rhand=(0.1, 0.9, -0.85), blade=(-0.05, 0.75, -0.66))
    b.key(0.38, "lin", ut=(-28, 0, 0), look=(0, -18), rhand=(-0.05, -0.45, -1.1), blade=(0.0, -0.14, -0.99),
          pelvis=(0, -0.62, -1.0, -17, -4, 0), lfoot=(-0.25, 0, -1.7, 12, 0), rfoot=(0.25, 0, -0.4, -20, -15))
    b.key(0.42, "out", ut=(-31, 0, 0), rhand=(-0.05, -0.55, -1.05), blade=(0.0, -0.1, -0.99), pelvis=(0, -0.7, -1.05, -19, -4, 0))
    b.key(0.66, "lin", ut=(-29, 0, 0), look=(0, -15), rhand=(-0.05, -0.52, -1.06), blade=(0.0, -0.12, -0.99), lgrip=(1,),
          pelvis=(0, -0.66, -1.03, -18, -4, 0))
    b.key(0.82, "inout", lfoot=(-0.1, 0.15, -0.9, 6, 0), lgrip=(0,))
    b.key(1.00, "inout", **GUARD, **GUARD_LEGS)
    b.mark(0.38, "Hit", "heavy").mark(0.32, "Sfx", "swing_heavy")
    return b


ALL = [hit1, hit2, hit3]


# ---------------------------------------------------------------- 칼이 몸을 뚫는지 검사
def _seg_dist(p, a, b):
    ab = b - a
    t = np.clip(np.dot(p - a, ab) / max(np.dot(ab, ab), 1e-9), 0, 1)
    return np.linalg.norm(p - (a + ab * t))


def ground_check(b, tip_len=3.9, clear=0.2, step=1 / 120):
    """칼끝(실제 칼 길이 기준)이 바닥에 박히는 순간(바닥 위 clear 칸 아래)"""
    from rig import REST_ANKLE_Y, SOLE
    g = REST_ANKLE_Y - SOLE
    bad, t = [], 0.0
    while t <= b.end + 1e-9:
        p = fk(b.pose_at(t), blade=(0.55, tip_len))
        if p["BladeB"][1] - g < clear:
            bad.append(round(t, 3))
        t += step
    return bad


def clip_check(b, step=1 / 120):
    """칼날(손잡이 0.5 칸 위부터 끝까지)이 몸통·머리·다리·왼팔 부피 안에 들어간 순간을 찾는다."""
    bad = []
    t = 0.0
    while t <= b.end + 1e-9:
        p = fk(b.pose_at(t))
        up = p["UpperTorso"]
        lo = p["LowerTorso"]
        neck = p["Head"]
        caps = {
            "몸통": (lo, neck - (neck - up) * 0.15, 0.62),
            "머리": (p["Head"] + (p["HeadTop"] - p["Head"]) * 0.3, p["Head"] + (p["HeadTop"] - p["Head"]) * 0.7, 0.62),
            "왼다리": (p["LeftUpperLeg"], p["LeftFoot"], 0.32),
            "오른다리": (p["RightUpperLeg"], p["RightFoot"], 0.32),
            "왼팔": (p["LeftUpperArm"], p["LeftHand"], 0.25),
        }
        g, tip = p["RightGrip"], p["BladeB"]
        for k in range(1, 11):
            q = g + (tip - g) * (0.15 + 0.85 * k / 10)
            for name, (a, c, r) in caps.items():
                if _seg_dist(q, a, c) < r:
                    bad.append((round(t, 3), name))
                    break
            else:
                continue
            break
        t += step
    return bad


if __name__ == "__main__":
    mode = sys.argv[1] if len(sys.argv) > 1 else "save"
    for f in ALL:
        b = f()
        bad = clip_check(b)
        spans = {}
        for t, n in bad:
            spans.setdefault(n, []).append(t)
        gb = ground_check(b)
        print(b.name, "%.2fs" % b.end, "뚫림:", {n: (min(v), max(v), len(v)) for n, v in spans.items()} or "없음",
              "· 바닥:", (min(gb), max(gb), len(gb)) if gb else "없음")
        if mode == "preview":
            os.makedirs("/tmp/animprev", exist_ok=True)
            ts = sorted(set([0.0] + [k[0] for k in b.ch["ut"]]))
            preview([b], ts, "/tmp/animprev/%s.png" % b.name)
        elif mode == "save":
            b.save(OUT)
