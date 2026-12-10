# 전사 애니메이션 (코드 방식). python3 tools/anim/warrior.py → assets/anim/*.rbxmx
#   무기는 오른손, 날은 손의 앞(−Z). 동작마다 두 벌:
#     <이름>       상체만(몸통·머리·팔) — 걷거나 달리면서 쳐도 다리는 걷기 동작이 그대로 돈다
#     <이름>_legs  하체(골반 돌림·내려앉기·무릎) — 제자리에 서서 칠 때만 같이 튼다
import math, os, sys
sys.path.insert(0, os.path.dirname(__file__))
from rig import Anim

OUT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "anim")
LAG = {"re": 0.010, "rw": 0.016, "head": 0.02, "le": 0.02, "lw": 0.03}
THIGH, SHIN = 0.73, 0.82  # 12-11 스튜디오에서 잰 다리 길이(엉덩이→무릎→발목)

GUARD = dict(ut=(0, 0, 0), head=(0, 0, 0), rs=(10, 0, 25), re=(35, 0, 0), rw=(0, 0, 0), ls=(5, 0, -12), le=(25, 0, 0))

def stance(drop=0.0, yaw=0.0, lean=0.0, fwd=0.0):
    """골반을 drop 만큼 내리고 yaw 만큼 돌리고 lean 만큼 숙였을 때, 발이 제자리에 붙어 있게 하는 다리 각도."""
    h = THIGH + SHIN - drop
    a = 0.0
    for _ in range(40):  # 무릎이 앞으로 나오는 각 a 를 찾는다
        c = math.asin(min(1, THIGH * math.sin(a) / SHIN))
        if THIGH * math.cos(a) + SHIN * math.cos(c) <= h:
            break
        a += math.radians(1)
    c = math.asin(min(1, THIGH * math.sin(a) / SHIN))
    A, C = math.degrees(a), math.degrees(c)
    leg = dict(h=(A + lean, -yaw, 0), k=(-(A + C), 0, 0), f=(C, 0, 0))
    return dict(root=(0, -drop, -fwd, -lean, yaw, 0),
                lh=leg["h"], lk=leg["k"], lf=leg["f"], rh=leg["h"], rk=leg["k"], rf=leg["f"])

def pair(name, upper_keys, leg_keys, marks):
    up = Anim(name); up.lag = LAG
    for t, ease, pose in upper_keys:
        up.key(t, ease, **pose)
    for m in marks:
        up.mark(*m)
    lg = Anim(name + "_legs")
    for t, ease, st in leg_keys:
        lg.key(t, ease, **stance(**st))
    return [up, lg]

def slash1():
    """1타: 오른쪽 위 → 왼쪽 아래로 비스듬히 베기. 타격 0.12초."""
    return pair("w_basic1", [
        (0.00, "lin", GUARD),
        (0.08, "out", dict(ut=(6, -36, -4), head=(-4, 40, 0), rs=(35, -48, 108), re=(88, 0, 0), rw=(22, 0, 0), ls=(28, 20, -30), le=(55, 0, 0))),
        (0.13, "in", dict(ut=(-10, 14, 5), head=(6, -14, 0), rs=(8, 62, 84), re=(14, 0, 0), rw=(-56, 0, 0), ls=(-18, -10, -38), le=(40, 0, 0))),
        (0.19, "out", dict(ut=(-14, 44, 8), head=(8, -46, 0), rs=(-12, 128, 62), re=(26, 0, 0), rw=(-66, 0, 0), ls=(-34, -24, -46), le=(48, 0, 0))),
        (0.30, "out", dict(ut=(-11, 36, 6), head=(6, -38, 0), rs=(-8, 116, 58), re=(40, 0, 0), rw=(-50, 0, 0), ls=(-26, -18, -40), le=(45, 0, 0))),
        (0.50, "inout", GUARD),
    ], [
        (0.00, "lin", dict()),
        (0.08, "out", dict(drop=0.05, yaw=-14)),
        (0.13, "in", dict(drop=0.16, yaw=6, lean=4)),
        (0.19, "out", dict(drop=0.22, yaw=18, lean=6)),
        (0.30, "out", dict(drop=0.18, yaw=15, lean=5)),
        (0.50, "inout", dict()),
    ], [(0.12, "Hit"), (0.09, "Sfx", "swing")])

def slash2():
    """2타: 왼쪽 → 오른쪽 위로 되받아 올려 베기. 타격 0.12초."""
    return pair("w_basic2", [
        (0.00, "lin", GUARD),
        (0.08, "out", dict(ut=(-12, 40, 8), head=(6, -42, 0), rs=(-16, 132, 50), re=(96, 0, 0), rw=(18, 0, 0), ls=(-20, -16, -34), le=(50, 0, 0))),
        (0.13, "in", dict(ut=(-4, -8, -3), head=(2, 8, 0), rs=(14, 48, 96), re=(16, 0, 0), rw=(-56, 0, 0), ls=(8, 6, -30), le=(40, 0, 0))),
        (0.19, "out", dict(ut=(8, -42, -8), head=(-6, 46, 0), rs=(34, -42, 122), re=(22, 0, 0), rw=(-64, 0, 0), ls=(26, 22, -26), le=(58, 0, 0))),
        (0.30, "out", dict(ut=(6, -35, -6), head=(-5, 38, 0), rs=(30, -34, 114), re=(36, 0, 0), rw=(-48, 0, 0), ls=(22, 18, -26), le=(52, 0, 0))),
        (0.50, "inout", GUARD),
    ], [
        (0.00, "lin", dict()),
        (0.08, "out", dict(drop=0.14, yaw=16, lean=4)),
        (0.13, "in", dict(drop=0.12, yaw=-4, lean=2)),
        (0.19, "out", dict(drop=0.05, yaw=-18)),
        (0.30, "out", dict(drop=0.05, yaw=-15)),
        (0.50, "inout", dict()),
    ], [(0.12, "Hit"), (0.09, "Sfx", "swing")])

def slash3():
    """3타(마무리): 머리 위로 크게 들었다 내려찍기. 타격 0.17초, 찍고 잠깐 멈춤."""
    return pair("w_basic3", [
        (0.00, "lin", GUARD),
        (0.11, "out", dict(ut=(16, -12, 0), head=(-12, 14, 0), rs=(168, 0, 14), re=(98, 0, 0), rw=(26, 0, 0), ls=(52, 0, -34), le=(60, 0, 0))),
        (0.18, "in", dict(ut=(-22, 6, 0), head=(14, -6, 0), rs=(58, 0, 6), re=(10, 0, 0), rw=(-70, 0, 0), ls=(-38, 0, -30), le=(30, 0, 0))),
        (0.23, "out", dict(ut=(-38, 8, 0), head=(26, -8, 0), rs=(34, 0, 4), re=(4, 0, 0), rw=(-76, 0, 0), ls=(-54, 0, -34), le=(26, 0, 0))),
        (0.40, "lin", dict(ut=(-35, 8, 0), head=(24, -8, 0), rs=(36, 0, 4), re=(8, 0, 0), rw=(-70, 0, 0), ls=(-50, 0, -34), le=(28, 0, 0))),
        (0.68, "inout", GUARD),
    ], [
        (0.00, "lin", dict()),
        (0.11, "out", dict(drop=0.02, yaw=-8)),
        (0.18, "in", dict(drop=0.30, yaw=4, lean=8, fwd=0.10)),
        (0.23, "out", dict(drop=0.44, yaw=6, lean=12, fwd=0.16)),
        (0.40, "lin", dict(drop=0.42, yaw=6, lean=11, fwd=0.15)),
        (0.68, "inout", dict()),
    ], [(0.17, "Hit", "heavy"), (0.13, "Sfx", "swing_heavy")])

if __name__ == "__main__":
    for f in (slash1, slash2, slash3):
        for a in f():
            a.save(OUT)
