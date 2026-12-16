# 방향별 회피 동작(12-16, 사용자 「앞구르기 · 왼쪽·오른쪽으로 피하는 모션 · 뒤쪽 구르기 다 있으면 좋겠다. 캐릭터가 돌아버리지 말고」)
#   앞구르기는 loco_v2.roll_f 그대로(n2_roll_f). 여기서는 뒤구르기(d3_roll_b)와 옆 회피(d3_dodge_l · d3_dodge_r)를 만든다
#   모두 제자리 동작(실제 이동은 게임이 함) · 몸은 보던 쪽을 그대로 본다
#   python3 tools/anim/dodge_v3.py [preview|save]
import math, os, sys
sys.path.insert(0, os.path.dirname(__file__))
from rig import Body, preview, fk
from loco_v2 import FPS, GROUND, OUT, _smooth, foot_check


def roll_b():
    """뒤구르기 0.6초: 주저앉으며 뒤로 넘어가 한 바퀴 → 일어남. 프레임마다 가장 낮은 점이 바닥에 닿게 골반 높이를 푼다"""
    b = Body("d3_roll_b", fps=FPS, priority="Action2", full=True)
    b.local = True
    n = int(0.6 * FPS)

    def ang(t):  # 몸이 뒤로 도는 각(0 → +360)
        if t < 0.08:
            return 25 * _smooth(t / 0.08)
        if t < 0.42:
            return 25 + 320 * _smooth((t - 0.08) / 0.34)
        return 345 + 15 * _smooth((t - 0.42) / 0.18)

    def tuckw(t):
        if t < 0.08:
            return t / 0.08
        if t < 0.40:
            return 1.0
        return max(0.0, 1 - (t - 0.40) / 0.16)

    for i in range(n + 1):
        t = i / FPS
        a, w = ang(t), tuckw(t)
        air = w if 0.1 < t < 0.44 else 0.0
        kw = dict(ut=(-10 - 58 * w, 0, 0), look=(0, -34 * w),
                  rhand=(0.36 - 0.11 * w, -1.1 + 0.55 * w, -0.2 - 0.55 * w), lhand=(-0.36 + 0.11 * w, -1.1 + 0.55 * w, -0.2 - 0.55 * w),
                  relbow=(0.5, -0.8 + 0.6 * w, 0.45 - 0.65 * w), lelbow=(-0.5, -0.8 + 0.6 * w, 0.45 - 0.65 * w),
                  lair=(air, -0.12, -0.38, -0.08), rair=(air, 0.12, -0.38, -0.08),
                  lfoot=(0, 0, 0.2 * w, 0, 0), rfoot=(0, 0, -0.15 * w, 0, 0))
        y = -0.5 * w if air <= 0.5 else 0.0
        for _ in range(3):
            b2 = Body("tmp", fps=FPS, full=True)
            b2.local = True
            b2.key(0, "lin", pelvis=(0, y, 0, a, 0, 0), **kw)
            P = fk(b2.pose_at(0))
            low = min(P[k][1] - (0.55 if k in ("Head", "HeadTop") else 0.3 if k in ("UpperTorso", "LowerTorso") else 0.0)
                      for k in ("Head", "HeadTop", "UpperTorso", "LowerTorso", "LeftGrip", "RightGrip", "LeftLowerLeg", "RightLowerLeg",
                                "LeftToe", "RightToe", "LeftHeel", "RightHeel"))
            y += (GROUND + 0.12) - low if air > 0.5 or low < GROUND + 0.12 else 0.0
            if air <= 0.5 and low >= GROUND + 0.12:
                break
        b.key(t, "lin", pelvis=(0, y, 0, a, 0, 0), **kw)
    return b


def dodge_side(s):
    """옆 회피 0.5초. s = −1 왼쪽 / +1 오른쪽. 반대 발로 차고 낮게 옆으로 몸을 던져 가는 쪽 발로 받고 미끄러지듯 낮게 섬
    몸은 가는 쪽으로 기울고(어깨가 먼저 감), 팔은 균형을 잡으며 벌어짐"""
    name = "d3_dodge_" + ("l" if s < 0 else "r")
    b = Body(name, fps=FPS, priority="Action2", full=True)
    R = -s  # 골반 기울기: Z+ = 왼쪽으로 기움 → 왼쪽(s=−1)으로 갈 때 +

    def feet(lead, trail):
        # lead = 가는 쪽 발, trail = 차는 발 → 왼·오른 채널로
        return (dict(lfoot=lead, rfoot=trail) if s < 0 else dict(rfoot=lead, lfoot=trail))

    def airs(lead, trail):
        return (dict(lair=lead, rair=trail) if s < 0 else dict(rair=lead, lair=trail))

    def hands(lead, trail):
        return (dict(lhand=lead, rhand=trail) if s < 0 else dict(rhand=lead, lhand=trail))

    # 0.00 서 있음
    b.key(0.0, "lin", pelvis=(0, -0.1, 0, 0, 0, 0), ut=(0, 0, 0), look=(0, 0),
          **feet((0, 0, 0, 0, 0), (0, 0, 0, 0, 0)), **airs((0, s * 0.05, -1.25, 0), (0, -s * 0.05, -1.25, 0)),
          **hands((s * 0.36, -1.1, -0.2), (-s * 0.36, -1.1, -0.2)))
    # 0.07 차는 발에 무게를 싣고 웅크림(가는 반대쪽으로 살짝 — 예비 동작)
    b.key(0.07, "out", pelvis=(-s * 0.14, -0.42, 0, -10, 0, -R * 7), ut=(-8, 0, -R * 4), look=(s * -12, -4),
          **feet((s * 0.1, 0.12, 0, 0, -12), (0, 0, 0, 0, 0)), **airs((0, s * 0.05, -1.25, 0), (0, -s * 0.05, -1.25, 0)),
          **hands((s * 0.5, -0.85, -0.3), (-s * 0.45, -0.9, -0.35)))
    # 0.17 몸을 던짐: 가는 쪽으로 크게 기울고 가는 발을 뻗음, 차는 발은 뒤따라 접힘
    b.key(0.17, "out", pelvis=(s * 0.1, -0.12, 0, -8, 0, R * 22), ut=(-6, 0, R * 10), look=(s * -6, -2),
          **airs((1, s * 0.42, -1.12, -0.05), (1, -s * 0.05, -0.8, 0.12)),
          **hands((s * 0.85, -0.35, -0.2), (-s * 0.7, -0.2, -0.1)))
    # 0.29 가장 낮게 날아감
    b.key(0.29, "lin", pelvis=(s * 0.06, -0.3, 0, -12, 0, R * 14), ut=(-10, 0, R * 6),
          **airs((1, s * 0.38, -0.95, -0.05), (1, -s * 0.12, -0.78, 0.1)),
          **hands((s * 0.8, -0.5, -0.3), (-s * 0.75, -0.35, -0.2)))
    # 0.36 가는 발로 받음(무릎 깊게), 차던 발이 따라 붙음
    b.key(0.36, "in", pelvis=(s * 0.1, -0.52, 0, -16, 0, R * 6), ut=(-14, 0, -R * 4), look=(0, 4),
          **feet((s * 0.32, 0, -0.08, s * -8, 0), (-s * 0.22, 0.1, 0.18, 0, -22)), **airs((0, s * 0.38, -0.95, -0.05), (0, -s * 0.12, -0.78, 0.1)),
          **hands((s * 0.6, -0.8, -0.5), (-s * 0.6, -0.75, -0.45)))
    # 0.55 일어섬
    b.key(0.55, "inout", pelvis=(0, -0.1, 0, 0, 0, 0), ut=(0, 0, 0), look=(0, 0),
          **feet((0, 0, 0, 0, 0), (0, 0, 0, 0, 0)), **hands((s * 0.36, -1.1, -0.2), (-s * 0.36, -1.1, -0.2)))
    return b


def all_dodge():
    return [roll_b(), dodge_side(-1), dodge_side(1)]


if __name__ == "__main__":
    mode = sys.argv[1] if len(sys.argv) > 1 else "preview"
    for b in all_dodge():
        r = foot_check(b)
        print(b.name, "%.2fs" % b.end, r)
        if mode == "preview":
            os.makedirs("/tmp/animprev", exist_ok=True)
            n = 8
            preview([b], [b.end * i / (n - 1) for i in range(n)], "/tmp/animprev/%s.png" % b.name, sword=True, title=b.name)
        elif mode == "save":
            b.save(OUT)
