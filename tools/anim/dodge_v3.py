# 방향별 회피 동작(12-16, 사용자 「앞구르기 · 왼쪽·오른쪽으로 피하는 모션 · 뒤쪽 구르기 다 있으면 좋겠다. 캐릭터가 돌아버리지 말고」)
#   앞구르기는 loco_v2.roll_f 그대로(n2_roll_f). 여기서는 뒤구르기(d3_roll_b)와 옆 회피(d3_dodge_l · d3_dodge_r)를 만든다
#   모두 제자리 동작(실제 이동은 게임이 함) · 몸은 보던 쪽을 그대로 본다
#   python3 tools/anim/dodge_v3.py [preview|save]
import math, os, sys
sys.path.insert(0, os.path.dirname(__file__))
from rig import Body, preview, fk
from loco_v2 import FPS, GROUND, OUT, _smooth, foot_check


def _ease(q, p=2.6):  # 가운데가 빠른 가감속
    q = min(1.0, max(0.0, q))
    return 0.5 * (2 * q) ** p if q < 0.5 else 1 - 0.5 * (2 * (1 - q)) ** p


def roll(name, sgn):
    """구르기 0.62초(12-16 2판, 사용자 「너무 정직해 보인다 · 더 역동적으로」). sgn = −1 앞구르기 / +1 뒤구르기
    · 몸을 던지듯 빠르게 들어가 가운데에서 가장 빨리 돈다(고른 속도 X)
    · 어깨로 비스듬히 구른다(몸이 옆으로 기울었다 돌아옴) · 다리는 한쪽만 접고 한쪽은 길게 차 넘김 · 팔도 좌우 다르게
    · 다 돌면 깊은 런지로 낮게 미끄러지듯 받았다가 튕기듯 일어남"""
    b = Body(name, fps=FPS, priority="Action2", full=True)
    b.local = True
    # 3판(12-16 사용자 「앞·뒤 구르기를 좀 부드럽게」): 이미 초당 60장으로 굽지만, 가운데에서 한 장에 45°씩 돌아 뚝뚝 끊겨 보였다
    #   → 도는 구간을 0.31 → 0.40초로 늘리고 가감속을 완만하게(한 장에 최대 22°), 들어가고 나오는 자세도 길게 이어지게
    T = 0.70
    n = int(round(T * FPS))

    def ang(t):
        if t < 0.06:
            return sgn * 30 * _smooth(t / 0.06) * 0.5
        if t < 0.46:
            q = (t - 0.06) / 0.40
            return sgn * (15 + 345 * (0.35 * q + 0.65 * _smooth(q)))
        return sgn * 360

    def tuckw(t):
        if t < 0.08:
            return _smooth(t / 0.08)
        if t < 0.40:
            return 1.0
        return max(0.0, 1 - _smooth(min(1.0, (t - 0.40) / 0.10)))

    def crouch(t):  # 받은 뒤 낮은 런지 → 일어남
        if t < 0.40:
            return 0.0
        if t < 0.50:
            return _smooth((t - 0.40) / 0.10)
        if t < 0.54:
            return 1.0
        return 1 - _smooth((t - 0.54) / (T - 0.54))

    for i in range(n + 1):
        t = i / FPS
        a, w, c = ang(t), tuckw(t), crouch(t)
        air = w if 0.07 < t < 0.47 else 0.0
        tilt = 24 * math.sin(math.pi * min(1.0, t / 0.46)) ** 2 if t < 0.46 else 0.0  # 어깨로 비스듬히(들어가고 나올 때 완만하게)
        fz = -sgn  # 런지에서 앞에 놓이는 발 방향(앞구르기면 +Z 가 뒤)
        kw = dict(ut=(-8 - 60 * w - 26 * c, 10 * w, 0), look=(0, -34 * w + 10 * c),
                  rhand=(0.34 - 0.2 * w + 0.25 * c, -1.1 + 0.6 * w + 0.15 * c, -0.2 - 0.5 * w - 0.35 * c),
                  lhand=(-0.36 - 0.25 * w - 0.3 * c, -1.1 + 0.25 * w + 0.35 * c, -0.2 + 0.1 * w + 0.45 * c),
                  relbow=(0.5, -0.8 + 0.6 * w, 0.45 - 0.65 * w), lelbow=(-0.6, -0.8 + 0.3 * w, 0.45 - 0.3 * w),
                  lair=(air, -0.12, -0.34, -0.1), rair=(air, 0.14, -0.72, 0.28 * sgn),  # 왼다리는 접고 오른다리는 길게 차 넘김
                  lfoot=(-0.05, 0, (0.55 * c) * fz * -1, 0, 0), rfoot=(0.08, 0.16 * c, (0.6 * c) * fz, 0, -30 * c))
        y = -0.45 * w - 0.5 * c if air <= 0.5 else 0.0
        for _ in range(3):
            if air <= 0.5:  # 발로 서 있는 동안엔 높이를 건드리지 않는다(런지 깊이 그대로)
                break
            b2 = Body("tmp", fps=FPS, full=True)
            b2.local = True
            b2.key(0, "lin", pelvis=(0, y, 0, a, 0, tilt), **kw)
            P = fk(b2.pose_at(0))
            low = min(P[k][1] - (0.55 if k in ("Head", "HeadTop") else 0.3 if k in ("UpperTorso", "LowerTorso") else 0.0)
                      for k in ("Head", "HeadTop", "UpperTorso", "LowerTorso", "LeftGrip", "RightGrip", "LeftLowerLeg", "RightLowerLeg",
                                "LeftToe", "RightToe", "LeftHeel", "RightHeel"))
            y += (GROUND + 0.12) - low if air > 0.5 or low < GROUND + 0.12 else 0.0
            if air <= 0.5 and low >= GROUND + 0.12:
                break
        b.key(t, "lin", pelvis=(0, y, 0, a, 0, tilt), **kw)
    return b


def dodge_side(s):
    """옆 회피 0.55초(2판 · 더 역동적으로). s = −1 왼쪽 / +1 오른쪽
    반대 발로 세게 차며 몸을 거의 눕히듯(40°) 낮게 던지고, 가는 쪽 손이 바닥을 스치며 깊게 미끄러져 받은 뒤 튕겨 일어남. 차던 다리는 길게 뻗어 따라옴"""
    name = "d3_dodge_" + ("l" if s < 0 else "r")
    b = Body(name, fps=FPS, priority="Action2", full=True)
    R = -s

    def feet(lead, trail):
        return (dict(lfoot=lead, rfoot=trail) if s < 0 else dict(rfoot=lead, lfoot=trail))

    def airs(lead, trail):
        return (dict(lair=lead, rair=trail) if s < 0 else dict(rair=lead, lair=trail))

    def hands(lead, trail):
        return (dict(lhand=lead, rhand=trail) if s < 0 else dict(rhand=lead, lhand=trail))

    b.key(0.0, "lin", pelvis=(0, -0.1, 0, 0, 0, 0), ut=(0, 0, 0), look=(0, 0),
          **feet((0, 0, 0, 0, 0), (0, 0, 0, 0, 0)), **airs((0, s * 0.05, -1.25, 0), (0, -s * 0.05, -1.25, 0)),
          **hands((s * 0.36, -1.1, -0.2), (-s * 0.36, -1.1, -0.2)))
    # 0.06 예비: 반대쪽으로 깊게 웅크리며 몸을 감음
    b.key(0.06, "out", pelvis=(-s * 0.22, -0.55, 0, -14, s * -14, -R * 12), ut=(-12, s * -16, -R * 8), look=(s * 20, -6),
          **feet((s * 0.12, 0.18, 0, 0, -15), (0, 0, 0, 0, 0)), **airs((0, s * 0.05, -1.25, 0), (0, -s * 0.05, -1.25, 0)),
          **hands((s * 0.2, -0.7, -0.55), (-s * 0.7, -0.5, 0.2)))
    # 0.15 폭발: 몸을 눕히듯 던짐. 가는 다리는 무릎을 당기고 차는 다리는 길게 뻗음, 팔이 크게 벌어짐
    b.key(0.15, "out", pelvis=(s * 0.18, -0.2, 0, -10, s * 12, R * 40), ut=(-8, s * 14, R * 12), look=(s * -18, -4),
          **airs((1, s * 0.3, -0.7, -0.15), (1, -s * 0.45, -1.2, 0.1)),
          **hands((s * 0.95, -0.2, -0.25), (-s * 0.85, 0.35, 0.05)))
    # 0.27 가장 낮게 날아감(몸 34° 기움), 가는 손이 바닥 쪽으로
    b.key(0.27, "lin", pelvis=(s * 0.12, -0.22, 0, -14, s * 6, R * 34), ut=(-12, s * 6, R * 8),
          **airs((1, s * 0.45, -0.62, -0.1), (1, -s * 0.35, -1.05, 0.15)),
          **hands((s * 0.75, -0.95, -0.2), (-s * 0.9, 0.15, 0.1)))
    # 0.34 받음: 가는 발로 깊게, 차던 다리는 옆으로 길게 뻗어 미끄러짐, 가는 손이 바닥을 짚음
    b.key(0.34, "in", pelvis=(s * 0.2, -0.78, 0, -20, s * -6, R * 10), ut=(-20, s * -8, -R * 6), look=(s * 10, 8),
          **feet((s * 0.3, 0, -0.1, s * -14, 0), (-s * 0.75, 0.05, 0.1, 0, -10)), **airs((0, s * 0.45, -0.62, -0.1), (0, -s * 0.35, -1.05, 0.15)),
          **hands((s * 0.55, -1.25, -0.35), (-s * 0.75, -0.3, -0.2)))
    # 0.42 미끄러지며 버팀(짧게 멈춤)
    b.key(0.42, "out", pelvis=(s * 0.14, -0.7, 0, -18, s * -4, R * 6), ut=(-16, s * -6, -R * 4), look=(s * 6, 6),
          **feet((s * 0.3, 0, -0.1, s * -14, 0), (-s * 0.6, 0, 0.1, 0, 0)),
          **hands((s * 0.5, -1.15, -0.4), (-s * 0.65, -0.55, -0.3)))
    # 0.55 튕겨 일어섬
    b.key(0.55, "back", pelvis=(0, -0.1, 0, 0, 0, 0), ut=(0, 0, 0), look=(0, 0),
          **feet((0, 0, 0, 0, 0), (0, 0, 0, 0, 0)), **hands((s * 0.36, -1.1, -0.2), (-s * 0.36, -1.1, -0.2)))
    return b


def all_dodge():
    return [roll("d3_roll_f", -1), roll("d3_roll_b", 1), dodge_side(-1), dodge_side(1)]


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
