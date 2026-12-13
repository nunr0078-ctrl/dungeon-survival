# 공통 이동 동작 v2 — 직접 짠 로블록스식(12-14 새벽, 사용자: 「믹사모 빼」「이런 방식으로 걷는 거 뛰는 거도 다 만들어봐」)
#   모든 직업이 같이 쓰는 몸 전체 동작: 대기 · 걷기/달리기 4방향 · 질주 · 점프·낙하·착지 · 앞구르기 · 뒤로 물러나기 · 맞음
#   무기마다 다른 「드는 자세」는 팔만 덮는 hold_* (오른팔 = 한손 무기·지팡이·창, 왼팔 = 방패) — Locomotion 이 무기 종류를 보고 겹쳐 튼다
#   걷기·달리기는 발 고정 주기로 만든다: 땅을 딛은 발이 몸 아래에서 일정한 속도로 뒤로 밀림 → 그 속도 = Anims.ref(발이 안 미끄러지는 이동 속도)
#   로블록스식: 사람보다 보폭·팔 흔들기·몸 기울기를 크게, 주기는 짧게(게임 이동 속도 15~20 에 1.0배 근처로 돌게)
#   python3 tools/anim/loco_v2.py [preview|check] [이름…]
import math, os, sys, json
import numpy as np
sys.path.insert(0, os.path.dirname(__file__))
import kfs
from rig import Body, preview, fk, REST_ANKLE_Y, SOLE, UPPER_PARTS, LOWER_PARTS

OUT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "anim")
FPS = 60
GROUND = REST_ANKLE_Y - SOLE
DIRS = {"f": (0, -1), "b": (0, 1), "l": (-1, 0), "r": (1, 0)}


def _smooth(q):
    return q * q * (3 - 2 * q)


def cycle(name, d, T, stance, A, lift, drop, bob, lean, swing, sway, yaw, arms="walk", heel=18):
    """발 고정 주기 하나. d = 이동 방향(x, z) · T 주기(초) · stance 한 발이 땅에 있는 비율 · A 보폭의 반(칸)
    lift 발 드는 높이 · drop 골반 낮춤 · bob 위아래 흔들림 · lean 앞으로 숙임(도) · swing 팔 흔들기 크기 · sway 좌우 흔들림 · yaw 골반 비틀기(도)"""
    b = Body(name, fps=FPS, loop=True, priority="Movement", full=True)
    b.lag.update({"look": 0.0, "lhand": 0.03, "rhand": 0.03})
    dx, dz = d
    side_move = abs(dx) > 0.5
    n = int(round(T * FPS))
    run = stance < 0.5
    for i in range(n + 1):
        t = i / FPS
        p = (t / T) % 1.0 if i < n else 0.0
        feet = {}
        u_of = {}
        for side, ph in (("l", p), ("r", (p + 0.5) % 1.0)):
            if ph < stance:  # 딛고 뒤로 밀림
                q = ph / stance
                u = A * (1 - 2 * q)
                h = 0.0
                pitch = -heel * max(0.0, (q - 0.6) / 0.4)  # 떼기 직전 뒤꿈치 듦
            else:  # 들어서 앞으로
                q = (ph - stance) / (1 - stance)
                u = -A + 2 * A * _smooth(q)
                h = lift * math.sin(math.pi * q) ** 0.8
                pitch = -heel * 1.4 * (1 - q) + (8 if not run else 4) * max(0.0, (q - 0.75) / 0.25)
            # 뒤꿈치를 들면(pitch−) 발끝이, 발끝을 들면(pitch+) 뒤꿈치가 땅을 파고든다 → 그만큼 발목을 올림
            pr = math.radians(pitch if not side_move else pitch * 0.4)
            h += max(0.45 * math.sin(-pr), 0.2 * math.sin(pr), 0.0)
            u_of[side] = u
            sx = -1 if side == "l" else 1
            off_z = 0.0
            if side_move:  # 옆걸음은 두 발이 엇갈리지 않게 앞뒤로 살짝 벌림
                off_z = -0.15 if side == "l" else 0.15
            feet[side] = (u * dx, h, u * dz + off_z, 0.0, pitch if not side_move else pitch * 0.4)
        # 골반: 딛는 순간 낮고(달리기) / 높고(걷기), 앞으로 숙임, 좌우 흔들림, 비틀림
        mid = stance / 2
        c = math.cos(4 * math.pi * (p - mid))
        py = -drop + (-bob * c if run else bob * c)
        px = sway * math.cos(2 * math.pi * (p - mid))  # 딛은 발 쪽으로
        ul = u_of["l"] / max(A, 1e-6)  # 왼발이 앞일수록 +1
        pyaw = 0.0 if side_move else -yaw * ul * (1 if dz <= 0 else -1)
        lean_x = -lean if dz <= 0 else lean * 0.6  # 뒤로 갈 땐 살짝 젖힘
        pel = (px, py, 0.0, lean_x, pyaw, -sway * 20 * math.cos(2 * math.pi * (p - mid)))
        # 윗몸: 골반과 반대로 비틀어 어깨가 팔과 같이 돎, 머리는 앞을 봄
        ut = (lean_x * 0.4, -pyaw * 1.8, 0.0)
        look = (-pyaw - ut[1], -lean_x * 0.6)
        # 팔: 반대쪽 다리와 같이 앞뒤로
        if side_move:
            sw = 0.25 * math.sin(2 * math.pi * p)
            rh = (0.38 + 0.1 * sw, -1.05 if arms == "walk" else -0.85, -0.15 + sw)
            lh = (-0.38 + 0.1 * sw, -1.05 if arms == "walk" else -0.85, -0.15 - sw)
        elif arms == "walk":
            rh = (0.3, -1.12 + 0.12 * abs(ul), -0.15 - swing * ul)
            lh = (-0.3, -1.12 + 0.12 * abs(ul), -0.15 + swing * ul)
        else:  # 달리기: 팔꿈치 굽혀 크게 흔듦
            rh = (0.28, -0.72 + 0.22 * max(0, ul), -0.1 - swing * ul)
            lh = (-0.28, -0.72 + 0.22 * max(0, -ul), -0.1 + swing * ul)
        kw = dict(pelvis=pel, lfoot=feet["l"], rfoot=feet["r"], ut=ut, look=look, rhand=rh, lhand=lh,
                  relbow=(0.6, -0.5, 0.6), lelbow=(-0.6, -0.5, 0.6))
        b.key(t, "lin", **kw)
    b.meta = dict(speed=2 * A / (stance * T))
    return b


def idle():
    """대기 2.4초: 숨쉬기(어깨 오르내림) + 무게를 오른발에 살짝 실은 짝다리, 머리 조금 두리번"""
    b = Body("n2_idle", fps=FPS, loop=True, priority="Idle", full=True)
    n = int(2.4 * FPS)
    for i in range(n + 1):
        t = i / FPS
        p = (t / 2.4) % 1.0 if i < n else 0.0
        br = math.sin(2 * math.pi * p)
        b.key(t, "lin", pelvis=(0.06, -0.05 - 0.02 * br, 0, 0, -6, -3), lfoot=(-0.05, 0, -0.18, -8, 0), rfoot=(0.04, 0, 0.12, 10, 0),
              ut=(-2 + 1.6 * br, 4, 2), look=(3 * math.sin(2 * math.pi * p + 1), -2 + br),
              rhand=(0.36, -1.18 + 0.03 * br, -0.12), lhand=(-0.36, -1.18 + 0.03 * br, -0.1), relbow=(0.6, -0.6, 0.5), lelbow=(-0.6, -0.6, 0.5))
    return b


def jump():
    """점프 0.3초(한 번): 무릎을 굽혔다 뻗으며 팔을 위로 → 공중 자세"""
    b = Body("n2_jump", fps=FPS, priority="Movement", full=True)
    b.key(0.0, "lin", pelvis=(0, -0.25, 0, -8, 0, 0), ut=(-8, 0, 0), rhand=(0.35, -1.0, 0.25), lhand=(-0.35, -1.0, 0.25), lair=(0, -0.05, -1.25, 0), rair=(0, 0.05, -1.25, 0), lfoot=(0, 0, 0, 0, 0), rfoot=(0, 0, 0, 0, 0))
    b.key(0.08, "out", pelvis=(0, 0.1, 0, 2, 0, 0), ut=(4, 0, 0), rhand=(0.45, 0.2, -0.5), lhand=(-0.45, 0.2, -0.5),
          lair=(1, -0.05, -1.2, -0.2), rair=(1, 0.05, -1.4, 0.1))
    b.key(0.30, "out", pelvis=(0, 0.1, 0, 4, 0, 0), ut=(6, 0, 0), look=(0, 6), rhand=(0.6, 0.0, -0.3), lhand=(-0.6, 0.0, -0.3),
          lair=(1, -0.05, -0.85, -0.45), rair=(1, 0.05, -1.25, 0.15))
    return b


def fall():
    """낙하 0.6초(반복): 팔을 벌려 균형, 다리 하나 살짝 굽힘"""
    b = Body("n2_fall", fps=FPS, loop=True, priority="Movement", full=True)
    n = int(0.6 * FPS)
    for i in range(n + 1):
        t = i / FPS
        p = (t / 0.6) % 1.0 if i < n else 0.0
        w = math.sin(2 * math.pi * p)
        b.key(t, "lin", pelvis=(0, 0.1, 0, 6, 0, 0), ut=(8, 0, 0), look=(0, -8),
              rhand=(0.75, -0.2 + 0.08 * w, -0.2), lhand=(-0.75, -0.2 - 0.08 * w, -0.2),
              lair=(1, -0.05, -1.15, -0.35 + 0.05 * w), rair=(1, 0.05, -1.3, 0.1 - 0.05 * w))
    return b


def land():
    """착지 0.25초: 쿵 하고 무릎이 깊게 굽었다 펴짐"""
    b = Body("n2_land", fps=FPS, priority="Movement", full=True)
    b.key(0.0, "lin", pelvis=(0, 0.05, 0, 4, 0, 0), ut=(6, 0, 0), rhand=(0.7, -0.3, -0.2), lhand=(-0.7, -0.3, -0.2),
          lair=(0.6, -0.05, -1.2, -0.3), rair=(0.6, 0.05, -1.3, 0.1))
    b.key(0.06, "in", pelvis=(0, -0.55, 0.05, -14, 0, 0), ut=(-14, 0, 0), look=(0, -8), rhand=(0.55, -0.85, -0.45), lhand=(-0.55, -0.85, -0.45),
          lair=(0, -0.05, -1.2, -0.3), rair=(0, 0.05, -1.3, 0.1), lfoot=(-0.05, 0, -0.15, -8, 0), rfoot=(0.05, 0, 0.15, 8, 0))
    b.key(0.25, "out", pelvis=(0, -0.05, 0, 0, 0, 0), ut=(0, 0, 0), look=(0, 0), rhand=(0.36, -1.18, -0.12), lhand=(-0.36, -1.18, -0.1),
          lfoot=(-0.05, 0, -0.15, -8, 0), rfoot=(0.05, 0, 0.15, 8, 0))
    return b


def roll_f():
    """앞구르기 0.6초: 웅크림 → 몸을 공처럼 말아 앞으로 한 바퀴 → 일어남(제자리 동작, 이동은 게임이 함)
    프레임마다 몸에서 가장 낮은 점이 바닥에 닿게 골반 높이를 계산한다(머리·어깨가 바닥을 뚫지 않게)"""
    b = Body("n2_roll_f", fps=FPS, priority="Action2", full=True)
    b.local = True
    n = int(0.6 * FPS)

    def ang(t):  # 몸이 앞으로 도는 각(0 → −360): 0.08 까지 숙임, 0.42 까지 한 바퀴, 0.6 까지 일어남
        if t < 0.08:
            return -30 * _smooth(t / 0.08)
        if t < 0.42:
            return -30 - 315 * _smooth((t - 0.08) / 0.34)
        return -345 - 21 * _smooth((t - 0.42) / 0.18)

    def tuckw(t):  # 웅크림 정도(0 → 1 → 0)
        if t < 0.08:
            return t / 0.08
        if t < 0.40:
            return 1.0
        return max(0.0, 1 - (t - 0.40) / 0.16)

    for i in range(n + 1):
        t = i / FPS
        a, w = ang(t), tuckw(t)
        air = w if 0.1 < t < 0.44 else 0.0
        kw = dict(ut=(-10 - 62 * w, 0, 0), look=(0, -38 * w),
                  rhand=(0.36 - 0.11 * w, -1.1 + 0.55 * w, -0.2 - 0.55 * w), lhand=(-0.36 + 0.11 * w, -1.1 + 0.55 * w, -0.2 - 0.55 * w),
                  relbow=(0.5, -0.8 + 0.6 * w, 0.45 - 0.65 * w), lelbow=(-0.5, -0.8 + 0.6 * w, 0.45 - 0.65 * w),
                  lair=(air, -0.12, -0.38, -0.08), rair=(air, 0.12, -0.38, -0.08),
                  lfoot=(0, 0, -0.3 * w, 0, 0), rfoot=(0, 0, 0.2 * w, 0, 0))
        y = -0.5 * w if air <= 0.5 else 0.0  # 구르기 전후엔 무릎을 굽혀 낮춤
        for _ in range(3):  # 가장 낮은 점이 바닥 + 0.12 에 오게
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


def roll_b():
    """뒤로 물러나기 0.5초: 뒤로 깡충 뛰어 물러나며 몸을 낮춰 착지"""
    b = Body("n2_roll_b", fps=FPS, priority="Action2", full=True)
    b.key(0.0, "lin", pelvis=(0, -0.1, 0, 0, 0, 0), ut=(0, 0, 0), rhand=(0.36, -1.1, -0.2), lhand=(-0.36, -1.1, -0.2), lair=(0, -0.05, -1.25, 0), rair=(0, 0.05, -1.25, 0), lfoot=(0, 0, 0, 0, 0), rfoot=(0, 0, 0, 0, 0))
    b.key(0.07, "out", pelvis=(0, -0.4, -0.15, -10, 0, 0), ut=(-10, 0, 0), rhand=(0.5, -0.8, -0.6), lhand=(-0.5, -0.8, -0.6),
          lair=(0, -0.05, -1.1, -0.5), rair=(0, 0.05, -1.25, -0.2))
    b.key(0.20, "out", pelvis=(0, 0.25, 0.2, 12, 0, 0), ut=(10, 0, 0), look=(0, -8), rhand=(0.6, -0.3, -0.7), lhand=(-0.6, -0.3, -0.7),
          lair=(1, -0.05, -1.1, -0.5), rair=(1, 0.05, -1.25, -0.2))
    b.key(0.30, "in", pelvis=(0, -0.55, 0.15, -12, 0, 0), ut=(-16, 0, 0), rhand=(0.6, -0.8, -0.6), lhand=(-0.6, -0.8, -0.6),
          lair=(0, -0.05, -1.1, -0.5), rair=(0, 0.05, -1.25, -0.2), lfoot=(-0.05, 0, -0.3, 0, 0), rfoot=(0.05, 0.19, 0.3, 0, -25))
    b.key(0.50, "inout", pelvis=(0, -0.1, 0, 0, 0, 0), ut=(0, 0, 0), look=(0, 0), rhand=(0.36, -1.1, -0.2), lhand=(-0.36, -1.1, -0.2),
          lfoot=(0, 0, -0.1, 0, 0), rfoot=(0, 0, 0.1, 0, 0))
    return b


def flinch():
    """맞음 0.4초(윗몸만): 뒤로 휘청 → 돌아옴"""
    b = Body("n2_flinch", fps=FPS, priority="Action2", legs=False)
    b.key(0.0, "lin", ut=(0, 0, 0), look=(0, 0), rhand=(0.36, -1.1, -0.2), lhand=(-0.36, -1.1, -0.2))
    b.key(0.06, "out", ut=(18, 10, -8), look=(8, 14), rhand=(0.6, -0.6, 0.2), lhand=(-0.65, -0.5, 0.3))
    b.key(0.40, "inout", ut=(0, 0, 0), look=(0, 0), rhand=(0.36, -1.1, -0.2), lhand=(-0.36, -1.1, -0.2))
    return b


# 무기별 드는 자세(팔만) — 0.0초와 1.0초 같은 자세(반복)
HOLDS = {
    "hold_1h": dict(side="R", rhand=(0.32, -0.82, -0.6), blade=(0.2, 0.55, -0.81), relbow=(0.6, -0.6, 0.4)),       # 검·둔기·단검: 칼끝을 앞 위로
    "hold_staff": dict(side="R", rhand=(0.34, -0.62, -0.42), blade=(0.06, 0.96, -0.27), relbow=(0.6, -0.6, 0.4)),   # 지팡이: 세워 듦(12-14 새벽 검수: 앞으로 누워 창처럼 보였음 → 위로)
    "hold_spear": dict(side="R", rhand=(0.3, -0.85, -0.25), blade=(0.1, 0.35, -0.93), relbow=(0.6, -0.6, 0.4)),    # 창: 허리에서 앞 위로 겨눔
    "hold_shield": dict(side="L", lhand=(-0.3, -0.65, -0.65), lelbow=(-0.6, -0.4, 0.3)),                           # 방패: 왼팔을 앞으로
}
ARM_PARTS = {"R": ["RightUpperArm", "RightLowerArm", "RightHand"], "L": ["LeftUpperArm", "LeftLowerArm", "LeftHand"]}


def hold(name):
    h = dict(HOLDS[name])
    side = h.pop("side")
    b = Body(name, fps=FPS, loop=True, priority="Action", legs=False)
    if side == "L":
        b.ch["lblade"] = [(0, np.array([0, 0, -1.0]), "lin")]
    b.key(0.0, "lin", **h)
    b.key(1.0, "lin", **h)
    return b, ARM_PARTS[side]


def save_parts(b, parts, outdir):
    """팔만 넣은 동작으로 저장(겹쳐 트는 드는 자세)"""
    a = b.tracks()[0]
    for f in a["frames"]:
        f["poses"] = {p: v for p, v in f["poses"].items() if p in parts}
    a["frames"] = [a["frames"][0], a["frames"][-1]]
    json.dump(a, open(os.path.join(outdir, a["name"] + ".json"), "w"))
    open(os.path.join(outdir, a["name"] + ".rbxmx"), "w").write(kfs.to_rbxmx(a))
    print("saved", a["name"], "(팔만:", ",".join(parts) + ")")


# 걷기·달리기·질주 설정. 걷기는 천천히 움직일 때만(게임 속도 7 아래), 달리기가 보통 이동(15~20), 질주는 Ctrl
GAITS = {
    "walk": dict(T=0.7, stance=0.62, A=0.8, lift=0.22, drop=0.06, bob=0.05, lean=3, swing=0.35, sway=0.05, yaw=8, arms="walk"),
    "run": dict(T=0.4, stance=0.33, A=0.95, lift=0.55, drop=0.22, bob=0.1, lean=10, swing=0.55, sway=0.03, yaw=14, arms="run", heel=26),
    "sprint": dict(T=0.35, stance=0.3, A=1.05, lift=0.7, drop=0.28, bob=0.12, lean=22, swing=0.7, sway=0.02, yaw=16, arms="run", heel=30),
}
SIDE = dict(A_mul=0.7, lift_mul=0.8)


def all_loco():
    out = [idle()]
    for gait in ("walk", "run"):
        g = dict(GAITS[gait])
        for k, d in DIRS.items():
            gg = dict(g)
            if k in ("l", "r"):
                gg["A"] *= SIDE["A_mul"]
                gg["lift"] *= SIDE["lift_mul"]
            if k == "b":
                gg["A"] *= 0.75
                gg["lean"] = g["lean"] * 0.3
            out.append(cycle("n2_%s_%s" % (gait, k), d, **gg))
    out.append(cycle("n2_sprint_f", DIRS["f"], **GAITS["sprint"]))
    out += [jump(), fall(), land(), roll_f(), roll_b(), flinch()]
    return out


def foot_check(b):
    """발 미끄러짐·땅 뚫림: 딛은 발의 실제 뒤로 밀리는 속도(칸/초)와, 발바닥이 바닥 아래로 들어간 깊이"""
    P = [fk(b.pose_at(i / FPS)) for i in range(int(round(b.end * FPS)) + 1)]
    sp, sink = [], 0.0
    for i in range(len(P) - 1):
        for s in ("Left", "Right"):
            a = (P[i][s + "Heel"] + P[i][s + "Toe"]) / 2
            c = (P[i + 1][s + "Heel"] + P[i + 1][s + "Toe"]) / 2
            sink = max(sink, GROUND - min(P[i][s + "Heel"][1], P[i][s + "Toe"][1]))
            if a[1] - GROUND < 0.06:
                v = (c - a) * FPS
                sp.append(math.hypot(v[0], v[2]))
    body = 0.0  # 몸(머리·어깨·골반·손)이 바닥 아래로
    for Pi in P:
        for k in ("Head", "HeadTop", "UpperTorso", "LowerTorso", "LeftGrip", "RightGrip", "LeftLowerLeg", "RightLowerLeg"):
            body = max(body, GROUND + (0.45 if k in ("Head", "HeadTop") else 0.25) - Pi[k][1])
    return (float(np.median(sp)) if sp else 0.0), max(sink, body)


if __name__ == "__main__":
    mode = sys.argv[1] if len(sys.argv) > 1 else "save"
    names = sys.argv[2:]
    for b in ([] if mode == "holds" else all_loco()):
        if names and b.name not in names:
            continue
        fs, sink = foot_check(b)
        meta = getattr(b, "meta", {})
        print("%-14s %.2fs  설계속도 %.1f  딛은발 %.1f 칸/초  바닥 아래 %.2f" % (b.name, b.end, meta.get("speed", 0), fs, sink))
        if mode == "preview":
            os.makedirs("/tmp/animprev", exist_ok=True)
            ts = [round(b.end * k / 8, 3) for k in range(8)]
            preview([b], ts, "/tmp/animprev/%s.png" % b.name, sword=False)
        elif mode == "save":
            b.save(OUT)
    if mode == "holds":  # python3 loco_v2.py holds [hold_이름 …] — 드는 자세만 다시
        for hn in (names or HOLDS):
            hb, parts = hold(hn)
            save_parts(hb, parts, OUT)
            print("saved", hn)
    if mode == "save" and not names:
        for hn in HOLDS:
            hb, parts = hold(hn)
            save_parts(hb, parts, OUT)
