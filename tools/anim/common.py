# 플레이어 공통 동작 (코드 방식, 12-11 3단계). python3 tools/anim/common.py [preview [이름…]] → assets/anim/*.rbxmx
#   전부 온몸 한 벌(full) — 재생은 src/client/Locomotion.luau
#   반복: c_idle · c_run_f/b/l/r · c_walk_f/b/l/r · c_fall · c_sit · c_downed
#   한 번: c_jump · c_land · c_roll_f/b/l/r · c_flinch(상체) · c_potion(상체) · c_down(쓰러짐)
#   이 게임은 캐릭터가 늘 카메라 쪽을 보므로(어깨 너머 시점) 옆걸음·뒷걸음이 흔하다 → 달리기·걷기·구르기를 네 방향으로 만들고 재생할 때 섞는다.
#   좌표: +X 오른쪽 · +Y 위 · −Z 앞. 골반 (dx,dy,dz, 숙임(−=앞으로), 돌림(−=오른쪽으로), 기울임) · 발 (dx,dy,dz, 돌림, 발끝(−=아래))
import math, os, sys
sys.path.insert(0, os.path.dirname(__file__))
from rig import Body, preview, fk, REST_ANKLE_Y, SOLE

OUT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "anim")
TAU = math.tau
Z5 = (0, 0, 0, 0, 0)

def sm(u):
    return u * u * (3 - 2 * u)

def foot_cycle(ph, stance, A, H, toe=(12, -30, -55)):
    """한 발의 한 주기: 디딤(앞 → 뒤로 밀림) → 들어 올려 앞으로. 돌려주는 값 (진행 방향 위치, 높이, 발끝 각)"""
    ph %= 1.0
    if ph < stance:
        u = ph / stance
        return A * (1 - 2 * u), 0.0, toe[0] + (toe[1] - toe[0]) * u ** 1.4
    u = (ph - stance) / (1 - stance)
    along = -A + 2 * A * sm(u)
    h = H * math.sin(math.pi * u) ** 0.9 + H * 0.35 * math.sin(math.pi * min(1, u * 1.6)) * (1 - u)  # 초반에 뒤꿈치가 높이 들림
    pitch = toe[1] + (toe[2] - toe[1]) * math.sin(math.pi * min(1, u * 1.4)) if u < 0.72 else toe[2] * 0 + toe[0] + (toe[2] * 0.2 - toe[0]) * (1 - (u - 0.72) / 0.28)
    return along, h, pitch

def loco(name, T, d, run=True):
    """d = (dx, dz) 나아가는 쪽(몸 기준, 앞 = (0,−1)). 왼발이 ph 0 에서 디딤 시작, 오른발은 반 주기 뒤."""
    N = int(round(T * 30))
    T = N / 30
    b = Body(name, loop=True, priority="Movement", full=True)
    # 12-11 밤 사용자 「너무 딱딱함」 → 골반이 먼저 움직이고 윗몸·팔·머리·칼이 차례로 늦게 따라오게(채찍처럼)
    b.lag = {"ut": 0.035, "rhand": 0.06, "lhand": 0.06, "look": 0.08, "blade": 0.1, "lblade": 0.0}
    dx, dz = d
    fwd, side = -dz, dx  # 앞으로 가는 정도(+앞 −뒤) · 옆으로 가는 정도(+오른쪽)
    stance = 0.36 if run else 0.58
    A = (0.80 if run else 0.48) * (1.0 if fwd > 0.5 else 0.62 if fwd < -0.5 else 0.52)
    H = (0.62 if run else 0.26) * (1.0 if fwd > 0.5 else 0.7)
    base_y = -0.26 if run else -0.10
    bob = 0.12 if run else 0.05
    lean = (-11 if run else -4) * fwd  # 골반 숙임
    ulean = (-9 if run else -3) * fwd + (2 if fwd < -0.5 else 0)
    roll = (-10 if run else -4) * side  # 옆으로 갈 때 가는 쪽으로 기울임
    tw = (13 if run else 7) * (1 if abs(fwd) > 0.5 else 0.45)  # 골반 비틀림(윗몸이 반대로 받아 줌)
    widen = 0.22 * abs(side)  # 옆걸음: 두 발이 엇갈리지 않게 벌림
    for i in range(N + 1):
        ph = i / N
        t = i / 30
        c, s_ = math.cos(TAU * ph), math.sin(TAU * ph)
        feet = {}
        for sgn, key, off in ((-1, "lfoot", 0.0), (1, "rfoot", 0.5)):
            al, h, pitch = foot_cycle(ph + off, stance, A, H)
            if fwd < -0.5:  # 뒷걸음: 발끝이 먼저 닿고 뒤꿈치로 민다
                pitch = -pitch * 0.5 - 8
            if abs(side) > 0.5:
                pitch *= 0.35
            feet[key] = (dx * al + sgn * widen, h, dz * al, -sgn * (4 + 10 * abs(side) * (1 if sgn * side > 0 else 0)), pitch)
        yaw = -tw * c * (1 if fwd >= 0 else -1)
        b.key(t, "lin",
              pelvis=(-0.09 * math.cos(TAU * (ph - stance / 2)) + 0.04 * side, base_y - bob * math.cos(2 * TAU * (ph - stance / 2) + 0.5), 0.05 * fwd,
                      lean + 2.5 * math.cos(2 * TAU * ph), yaw, roll + 4.5 * math.cos(TAU * (ph - stance / 2))),
              lfoot=feet["lfoot"], rfoot=feet["rfoot"],
              ut=(ulean + 3 * math.cos(2 * TAU * ph + 0.6), -yaw * 1.6, -roll * 0.5 - 3 * math.cos(TAU * (ph - stance / 2))),
              look=(yaw * 0.5, (-3 if run else -1) + 2 * math.cos(2 * TAU * ph + 1.2)),
              # 무기 든 팔: 뒤로 낮게 끌고 달린다(걸을 땐 옆에 늘어뜨림). 반대 팔은 크게 젓는다
              rhand=((0.55 + 0.04 * s_, -0.84 + 0.07 * c, 0.4 - 0.26 * c * fwd) if run else (0.37, -1.1 + 0.03 * c, 0.0 - 0.24 * c * fwd)),
              blade=((0.22, -0.34 + 0.1 * s_, 0.9) if run else (0.05, -0.5 + 0.06 * s_, -0.86)),
              relbow=(0.7, -0.5, 0.6),
              lhand=((-0.38 - 0.05 * s_, -0.7 - 0.26 * c * abs(fwd) - 0.05 * abs(side), -0.02 + 0.62 * c * fwd + 0.12 * c * side) if run else (-0.35, -1.1 + 0.04 * c, 0.0 + 0.4 * c * fwd)),
              lelbow=(-0.6, -0.6, 0.6))
    b.mark((stance * 0.02) * T, "Step").mark((0.5 + stance * 0.02) * T, "Step")
    return b

def idle():
    """대기: 오른발을 반 걸음 빼고 선 준비 자세(칼은 오른쪽 아래 앞으로) + 숨쉬기. 3.2초 반복."""
    T = 3.2
    N = int(T * 30)
    b = Body("c_idle", loop=True, priority="Idle", full=True)
    b.lag = {"blade": 0.12, "look": 0.2, "lblade": 0.0}
    for i in range(0, N + 1, 2):
        ph = i / N
        t = i / 30
        s1 = math.sin(TAU * ph)
        s2 = math.sin(TAU * (ph - 0.08))
        s3 = math.sin(TAU * ph * 0.5 + 0.4)  # 느린 무게 옮김(반 박자)
        b.key(t, "lin",
              pelvis=(0.03 + 0.05 * s3, -0.13 - 0.03 * s1, 0.04, -3, -14 + 2 * s3, 2.2 * s3),
              lfoot=(-0.08, 0, -0.30, 6, 0), rfoot=(0.16, 0, 0.32, -30, 0),
              ut=(-3 + 2.2 * s1, 5 - 2 * s3, -1.8 * s3), look=(6 * math.sin(TAU * ph * 0.5 + 2.0), -2 + 1.5 * s2),
              rhand=(0.42, -1.02 + 0.03 * s2, -0.22), blade=(-0.2, -0.34 + 0.02 * s2, -0.92), relbow=(0.7, -0.5, 0.6),
              lhand=(-0.36, -0.88 + 0.035 * s2, -0.42), lelbow=(-0.7, -0.6, 0.4))
    return b

def jump():
    """뛰어오름: 살짝 웅크렸다 펴며 한쪽 무릎을 올린다(뒤는 c_fall 이 잇는다)."""
    b = Body("c_jump", priority="Movement", full=True)
    b.key(0.00, "lin", pelvis=(0, -0.22, 0, -8, 0, 0), lfoot=Z5, rfoot=Z5, lair=(0, -0.05, -1.3, 0.15), rair=(0, 0.05, -1.05, -0.4),
          ut=(-6, 0, 0), look=(0, 4), rhand=(0.5, -0.95, 0.3), blade=(0.2, -0.4, 0.88), lhand=(-0.4, -1.0, 0.2))
    b.key(0.10, "out", pelvis=(0, 0.12, 0, -3, 0, 0), lair=(1, -0.05, -1.3, 0.15), rair=(1, 0.05, -1.05, -0.4),
          ut=(4, 0, 0), look=(0, 8), rhand=(0.62, -0.8, 0.35), blade=(0.3, -0.5, 0.8), lhand=(-0.55, -0.2, -0.55))
    b.key(0.30, "inout", pelvis=(0, 0.05, 0, -5, 0, 0), lair=(1, -0.05, -1.25, 0.2), rair=(1, 0.05, -1.1, -0.35),
          ut=(0, 0, 0), look=(0, 2), rhand=(0.66, -0.78, 0.3), blade=(0.3, -0.5, 0.8), lhand=(-0.8, -0.4, -0.25))
    return b

def fall():
    """떨어지는 중(반복): 다리는 앞뒤로 벌려 살짝 굽히고 팔은 벌려 균형."""
    T = 0.8
    N = int(T * 30)
    b = Body("c_fall", loop=True, priority="Movement", full=True)
    b.lag = {"blade": 0.0, "look": 0.0, "lblade": 0.0}
    for i in range(0, N + 1, 2):
        s1 = math.sin(TAU * i / N)
        b.key(i / 30, "lin", pelvis=(0, 0.04, 0, -6 + 2 * s1, 0, 0), lfoot=Z5, rfoot=Z5,
              lair=(1, -0.05, -1.25 + 0.05 * s1, 0.22), rair=(1, 0.05, -1.08 - 0.05 * s1, -0.36),
              ut=(-2, 0, 0), look=(0, -6), rhand=(0.7, -0.75 + 0.05 * s1, 0.28), blade=(0.3, -0.5, 0.8),
              lhand=(-0.85, -0.38 - 0.06 * s1, -0.22), lelbow=(-0.7, -0.5, 0.5))
    return b

def land():
    """내려섬: 무릎으로 받아 주저앉았다 일어난다."""
    b = Body("c_land", priority="Movement", full=True)
    b.key(0.00, "lin", pelvis=(0, -0.2, 0, -8, 0, 0), lfoot=(-0.06, 0, -0.12, 5, 0), rfoot=(0.06, 0, 0.1, -8, 0),
          ut=(-8, 0, 0), look=(0, -4), rhand=(0.6, -0.9, 0.2), blade=(0.25, -0.5, 0.8), lhand=(-0.7, -0.7, -0.2))
    b.key(0.07, "out", pelvis=(0, -0.52, 0.05, -14, 0, 0), ut=(-14, 0, 0), look=(0, -6), rhand=(0.5, -1.0, 0.1), lhand=(-0.6, -0.95, -0.3))
    b.key(0.24, "inout", pelvis=(0, -0.13, 0, -3, 0, 0), lfoot=(-0.06, 0, -0.12, 5, 0), rfoot=(0.06, 0, 0.1, -8, 0),
          ut=(-3, 0, 0), look=(0, -2), rhand=(0.42, -1.02, -0.2), blade=(-0.2, -0.34, -0.92), lhand=(-0.36, -0.88, -0.4))
    return b

def roll(name, ang):
    """구르기(0.5초): 가는 쪽으로 몸을 돌려 웅크린 채 앞으로 한 바퀴(낮은 공중제비) → 다시 정면. R15 몸통은 둥글게 말리지 않아 땅에 붙은 앞구르기는 머리가 땅에 박힌다. ang = 가는 쪽(도, −가 오른쪽)."""
    b = Body(name, priority="Action", full=True)
    b.local = True
    b.lag = {"blade": 0.0, "look": 0.0, "lblade": 0.0}
    # 12-11 밤 사용자 「구르기 딱딱함」 → 0.6초로 늘리고 3박자로: 몸을 낮추며 팔을 앞으로 뻗음(준비) → 웅크려 한 바퀴 → 낮게 받아 일어나며 앞으로 쏠림(마무리)
    T, N = 0.6, 18
    def k(x, a, b_):  # a~b_ 사이를 0~1 로
        return min(1.0, max(0.0, (x - a) / (b_ - a)))
    def ss(u):  # 더 부드러운 가감속(smootherstep)
        return u * u * u * (u * (u * 6 - 15) + 10)
    for i in range(N + 1):
        t = T * i / N
        th = -360 * ss(k(t, 0.05, 0.4))  # 숙임(앞으로 한 바퀴)
        yaw = ang * (ss(k(t, 0.0, 0.08)) - ss(k(t, 0.42, 0.6))) if abs(ang) < 179 else 180 * ss(k(t, 0.0, 0.09)) + 180 * ss(k(t, 0.42, 0.6))
        reach = ss(k(t, 0.0, 0.06)) * (1 - ss(k(t, 0.06, 0.14)))  # 준비: 팔을 앞으로
        tuck = ss(k(t, 0.06, 0.15)) * (1 - ss(k(t, 0.3, 0.42)))  # 웅크림
        land = ss(k(t, 0.36, 0.44)) * (1 - ss(k(t, 0.44, 0.6)))  # 받아 앉음
        cy = -0.27 + (-0.66 + 0.27) * ss(k(t, 0.0, 0.15)) * (1 - ss(k(t, 0.34, 0.5))) - 0.3 * land
        c, s_ = math.cos(math.radians(th)), math.sin(math.radians(th))
        py, pz = cy - 0.7 * c + 0.97, -0.7 * s_ - 0.35 * tuck
        ya = math.radians(yaw)
        px, pz2 = pz * math.sin(ya), pz * math.cos(ya)
        lean = -14 * reach - 16 * land
        b.key(t, "lin", pelvis=(px, py, pz2, th + lean, yaw, 0),
              lfoot=(-0.05, 0, -0.25 - 0.15 * land, 4, 0), rfoot=(0.08, 0, 0.2 + 0.1 * land, -10, -20 * land),
              lair=(tuck, -0.02, -0.62, -0.62), rair=(tuck, 0.02, -0.7, -0.5),
              ut=(-52 * tuck - 18 * reach - 14 * land, 0, 0), look=(0, -46 * tuck + 10 * reach - 6 * land),
              rhand=(0.3 + 0.12 * (1 - tuck) + 0.2 * land, -1.2 + 0.62 * tuck + 0.55 * reach + 0.3 * land, -0.2 - 0.3 * tuck - 0.75 * reach),
              blade=(0.75, 0.15, 0.64), relbow=(0.8, -0.3, 0.5),
              lhand=(-0.3 - 0.35 * land, -1.2 + 0.65 * tuck + 0.6 * reach + 0.35 * land, -0.2 - 0.35 * tuck - 0.8 * reach), lelbow=(-0.8, -0.3, 0.5))
    # 땅 밑으로 꺼지지 않게: 프레임마다 가장 낮은 곳(머리·몸통·팔·무릎)을 재서 모자란 만큼 골반을 올린다
    ground = REST_ANKLE_Y - SOLE
    names = ["HeadTop", "Head", "UpperTorso", "LowerTorso", "LeftLowerArm", "RightLowerArm", "LeftHand", "RightHand", "LeftLowerLeg", "RightLowerLeg"]
    lifts = []
    for (t, v, e) in b.ch["pelvis"]:
        pts = fk(b.pose_at(t))
        low = min(pts[n][1] for n in names)
        air = b._sample("lair", t)[0]
        lifts.append(max(0.0, ground + 0.55 - low) * min(1.0, air * 2.5))
    for _ in range(2):  # 이웃과 섞어 덜컥거리지 않게(모자란 쪽으로는 안 깎는다)
        sm_l = [max(lifts[i], 0.5 * lifts[i] + 0.25 * (lifts[max(0, i - 1)] + lifts[min(len(lifts) - 1, i + 1)])) for i in range(len(lifts))]
        lifts = sm_l
    for i, (t, v, e) in enumerate(b.ch["pelvis"]):
        nb = lifts[i]
        v = v.copy()
        v[1] += nb
        b.ch["pelvis"][i] = (t, v, e)
    b.mark(0.02, "Sfx", "roll")
    return b

def flinch():
    """맞음(상체만, 0.3초): 몸통이 뒤로 젖혀지고 머리가 꺾였다 돌아온다."""
    b = Body("c_flinch", priority="Action", legs=False)
    b.key(0.00, "lin", ut=(0, 0, 0), look=(0, 0), rhand=(0.45, -1.0, -0.1), blade=(0.1, -0.4, -0.9), lhand=(-0.4, -0.95, -0.2))
    b.key(0.05, "out", ut=(15, 9, -7), look=(-12, 10), rhand=(0.75, -0.8, 0.1), blade=(0.5, -0.3, -0.8), lhand=(-0.78, -0.62, -0.05))
    b.key(0.14, "inout", ut=(7, 4, -3), look=(-5, -4), rhand=(0.6, -0.9, 0.0), lhand=(-0.6, -0.8, -0.15))
    b.key(0.30, "inout", ut=(0, 0, 0), look=(0, 0), rhand=(0.45, -1.0, -0.1), blade=(0.1, -0.4, -0.9), lhand=(-0.4, -0.95, -0.2))
    return b

def potion():
    """물약(상체만, 0.85초): 왼손을 입으로 올려 들이켜고 내린다."""
    b = Body("c_potion", priority="Action", legs=False)
    b.lag = {"blade": 0.02, "look": 0.04, "lblade": 0.0}
    b.key(0.00, "lin", ut=(0, 0, 0), look=(0, 0), rhand=(0.42, -1.02, -0.15), blade=(0.0, -0.4, -0.9), lhand=(-0.35, -0.95, -0.3), lelbow=(-0.7, -0.6, 0.3))
    b.key(0.10, "in", lhand=(-0.2, -0.5, -0.75))
    b.key(0.22, "out", ut=(7, -4, 0), look=(4, 26), lhand=(0.5, 0.62, -0.5), lelbow=(-0.9, 0.1, 0.1), rhand=(0.48, -1.0, 0.05))
    b.key(0.55, "lin", ut=(9, -4, 0), look=(4, 34), lhand=(0.52, 0.7, -0.46), lelbow=(-0.9, 0.15, 0.1))
    b.key(0.68, "in", ut=(2, 0, 0), look=(0, 4), lhand=(-0.1, -0.2, -0.75))
    b.key(0.85, "inout", ut=(0, 0, 0), look=(0, 0), rhand=(0.42, -1.02, -0.15), lhand=(-0.35, -0.95, -0.3), lelbow=(-0.7, -0.6, 0.3))
    b.mark(0.22, "Sfx", "drink")
    return b

DOWN_POSE = dict(pelvis=(0, -0.86, 0.1, -10, 0, 0), lfoot=(-0.1, -0.08, 0.72, 4, -78), rfoot=(0.1, -0.08, 0.8, -4, -78),
                 ut=(-34, 0, 0), look=(0, -30), rhand=(0.42, -1.2, -0.4), blade=(0.3, -0.07, -0.95),
                 lhand=(-0.18, -1.18, -0.55), lelbow=(-0.8, -0.2, 0.5), relbow=(0.8, -0.3, 0.5))

def down():
    """쓰러짐(0.7초): 무릎이 꺾이며 주저앉아 한 손으로 땅을 짚는다 → 뒤는 c_downed."""
    b = Body("c_down", priority="Action", full=True)
    b.key(0.00, "lin", pelvis=(0, -0.1, 0, 0, 0, 0), lfoot=(-0.06, 0, -0.1, 4, 0), rfoot=(0.08, 0, 0.12, -8, 0),
          ut=(0, 0, 0), look=(0, 0), rhand=(0.42, -1.05, -0.1), blade=(0.0, -0.3, -0.95), lhand=(-0.4, -1.0, -0.15), lelbow=(-0.8, -0.2, 0.5), relbow=(0.8, -0.3, 0.5))
    b.key(0.16, "out", pelvis=(0.04, -0.34, 0.1, 6, 0, -3), ut=(12, 4, -4), look=(-6, 16), rhand=(0.6, -1.05, 0.1), blade=(0.3, -0.1, -0.95), lhand=(-0.65, -0.95, 0.05))
    b.key(0.40, "in", pelvis=(0, -0.8, 0.12, -4, 0, 0), lfoot=(-0.1, -0.08, 0.72, 4, -78), rfoot=(0.1, -0.08, 0.8, -4, -78),
          ut=(-10, 0, 0), look=(0, -10), rhand=(0.5, -1.05, -0.25), blade=(0.3, 0.0, -0.95), lhand=(-0.4, -1.0, -0.4))
    b.key(0.70, "out", **DOWN_POSE)
    b.mark(0.40, "Sfx", "knee")
    return b

def downed():
    """쓰러져 있음(반복 2.6초): 무릎 꿇고 웅크려 한 손으로 땅을 짚은 채 거칠게 숨쉰다."""
    T = 2.6
    N = int(T * 30)
    b = Body("c_downed", loop=True, priority="Action", full=True)
    b.lag = {"blade": 0.0, "look": 0.15, "lblade": 0.0}
    for i in range(0, N + 1, 2):
        s1 = math.sin(TAU * i / N)
        p = dict(DOWN_POSE)
        p["pelvis"] = (0, -0.86 - 0.02 * s1, 0.1, -10, 0, 0)
        p["ut"] = (-34 + 3 * s1, 0, 0)
        p["look"] = (0, -30 + 3 * s1)
        b.key(i / 30, "lin", **p)
    return b

def sit():
    """앉기(반복 3.6초, 감정 표현): 땅에 앉아 무릎을 세우고 한 손은 뒤로 짚는다."""
    T = 3.6
    N = int(T * 30)
    b = Body("c_sit", loop=True, priority="Action", full=True)
    b.lag = {"blade": 0.0, "look": 0.2, "lblade": 0.0}
    for i in range(0, N + 1, 3):
        s1 = math.sin(TAU * i / N)
        b.key(i / 30, "lin", pelvis=(0, -1.42, 0.25, 12, 0, 0), lfoot=(-0.12, 0, -0.95, 10, 0), rfoot=(0.2, 0, -1.15, -14, 10),
              ut=(-10 + 1.2 * s1, 0, 0), look=(3 * s1, -4),
              rhand=(0.25, -0.62, -0.72), blade=(-0.75, -0.05, -0.66), relbow=(0.9, -0.3, 0.2),
              lhand=(-0.5, -1.02 + 0.01 * s1, 0.5), lelbow=(-0.7, -0.2, 0.7))
    return b

ALL = {
    "c_idle": idle,
    "c_run_f": lambda: loco("c_run_f", 0.6, (0, -1)), "c_run_b": lambda: loco("c_run_b", 0.6, (0, 1)),
    "c_run_l": lambda: loco("c_run_l", 0.6, (-1, 0)), "c_run_r": lambda: loco("c_run_r", 0.6, (1, 0)),
    "c_walk_f": lambda: loco("c_walk_f", 0.9, (0, -1), False), "c_walk_b": lambda: loco("c_walk_b", 0.9, (0, 1), False),
    "c_walk_l": lambda: loco("c_walk_l", 0.9, (-1, 0), False), "c_walk_r": lambda: loco("c_walk_r", 0.9, (1, 0), False),
    "c_jump": jump, "c_fall": fall, "c_land": land,
    "c_roll_f": lambda: roll("c_roll_f", 0), "c_roll_b": lambda: roll("c_roll_b", 180),
    "c_roll_l": lambda: roll("c_roll_l", 90), "c_roll_r": lambda: roll("c_roll_r", -90),
    "c_flinch": flinch, "c_potion": potion, "c_down": down, "c_downed": downed, "c_sit": sit,
}

def times_for(b, n=8):
    return [round(b.end * k / n, 3) for k in range(n)]

if __name__ == "__main__":
    if len(sys.argv) > 1 and sys.argv[1] == "preview":
        names = sys.argv[2:] or list(ALL)
        for nm in names:
            b = ALL[nm]()
            preview([b], times_for(b), "/tmp/animprev/%s.png" % nm)
            print(nm, "%.2fs" % b.end)
    else:
        for nm, f in ALL.items():
            f().save(OUT)
