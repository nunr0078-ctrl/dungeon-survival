# 두 손으로 쥔 판 만들기 (12-16, 사용자 「전사 같은 애들은 방패 안 들면 자연스럽게 양손으로 잡게」)
#   한 손으로 크게 휘두르는 기본 동작은 오른손이 왼 어깨에서 2.0~2.6칸까지 멀어져 왼손이 자루에 닿지 못한다(팔 길이 ≈ 1.6).
#   → 칼이 그리는 호(blade)와 몸 비틀기·다리는 그대로 두고, **쥔 손만 몸 앞 가운데로 끌어온다**:
#     ① 왼 어깨에서 REACH 안  ② 가슴 앞면보다 앞(손이 가슴에 묻히지 않게, 머리 위로 들 땐 예외)  ③ 오른 어깨에서 너무 가깝지 않게
#     진짜 두 손 베기처럼 손은 몸 앞에서 작게 돌고 칼끝이 크게 돈다. 왼손은 lgrip=1(자루 아래를 같이 쥠)
#   기본(방패 없음) 윗몸 = 이 판(이름 끝 _2h) · 방패 든 판(_s)은 예전 한 손 동작에서 만든다(shield.py). 다리는 같은 것
import numpy as np
from rig import Body, fk, OFFSET, euler, _ry, BODY_CH

REACH = 1.2      # 왼 어깨 → 오른 손목 최대
FRONT = 0.72     # 윗몸 가운데에서 가슴 앞쪽으로 최소(가슴 두께 0.5 + 손)
NEAR_R = 0.55    # 오른 어깨 → 손목 최소


def _frames(b):
    n = int(round(b.end * b.fps))
    return [i / b.fps for i in range(n + 1)]


def _project(c):
    """한 프레임의 채널 값 c → 두 손으로 쥘 수 있는 rhand(F 좌표, 오른 어깨 기준)"""
    F = _ry(c["pelvis"][4])
    Rw = euler(c["pelvis"][3], c["pelvis"][4], c["pelvis"][5]) @ euler(*c["ut"])
    SR = Rw @ np.array(OFFSET["RightUpperArm"], float)
    SL = Rw @ np.array(OFFSET["LeftUpperArm"], float)
    n = Rw @ np.array([0, 0, -1.0])  # 가슴이 보는 쪽
    up = Rw @ np.array([0, 1.0, 0])
    w = SR + F @ c["rhand"]
    mid = (SR + SL) / 2
    for _ in range(12):
        d = w - SL
        L = np.linalg.norm(d)
        if L > REACH:
            w = SL + d * (REACH / L)
        h = (w - mid) @ up  # 어깨 높이 기준 위아래
        if h < 0.45:  # 어깨 위로 충분히 들지 않았으면 가슴 앞으로
            f = (w - mid) @ n
            if f < FRONT:
                w = w + n * (FRONT - f)
        elif (w - mid) @ n < 0.3:  # 머리 위로 들었을 때도 머리보다는 앞에(칼이 머리를 스치지 않게)
            w = w + n * (0.3 - (w - mid) @ n)
        d = w - SR
        L = np.linalg.norm(d)
        if L < NEAR_R:
            w = SR + d * (NEAR_R / max(L, 1e-6))
    return F.T @ (w - SR)


def twohand(b, first, handoff=0.55, name=None):
    """기본 동작 b → 두 손 판. first = 콤보 첫 타(드는 자세에서 왼손이 올라옴) · handoff 뒤에야 한 손 자세로 풀린다"""
    out = Body(name or (b.name + "_2h"), fps=b.fps, loop=b.loop, priority=b.priority, legs=b.legs, full=b.full)
    out.lag = dict(b.lag)
    out.lag["rhand"] = 0.0
    out.lag["lhand"] = 0.0
    out.local = b.local
    out.markers = list(b.markers)
    out.end = b.end
    out.ch = {k: list(v) for k, v in b.ch.items() if k not in ("rhand", "lgrip")}
    t_off0 = max(handoff + 0.03, b.end - 0.2)
    t_off1 = max(t_off0 + 0.08, b.end - 0.04)
    rh, lg = [], []
    for t in _frames(b):
        c = {k: b._sample(k, t) for k in BODY_CH}
        w = 1.0
        if first and t < 0.07:
            w = t / 0.07
        if t > t_off0:
            w = max(0.0, 1.0 - (t - t_off0) / (t_off1 - t_off0))
        w = w * w * (3 - 2 * w)
        p = _project(c)
        v = np.array(c["rhand"], float) * (1 - w) + p * w
        rh.append((t, v, "lin"))
        lg.append((t, np.array([w]), "lin"))
    out.ch["rhand"] = rh
    out.ch["lgrip"] = lg
    # 팔꿈치: 손을 몸 앞으로 당기면 칼이 아래팔 쪽으로 접히는 자세가 생긴다(손목 140°+) → 그럴수록 팔꿈치를 칼 반대쪽으로 돌린다(위 겨눔에서 팔꿈치가 내려가듯)
    out.lag["relbow"] = 0.0
    base_el = {t: np.array(b._sample("relbow", t), float) for t in _frames(b)}
    out.ch["relbow"] = [(t, base_el[t], "lin") for t in _frames(b)]
    el = []
    for t in _frames(b):
        P = out.pose_at(t)
        p = fk(P)
        fore = p["RightHand"] - p["RightLowerArm"]
        fore /= np.linalg.norm(fore)
        d = p["BladeB"] - p["RightGrip"]
        d /= np.linalg.norm(d)
        bendv = np.degrees(np.arccos(np.clip(fore @ d, -1, 1)))
        a = float(np.clip((bendv - 75) / 45, 0, 1))
        F = _ry(out._sample("pelvis", t)[4])
        pole = base_el[t] / np.linalg.norm(base_el[t]) * (1 - a) + (F.T @ (-d)) * a
        el.append((t, pole / max(np.linalg.norm(pole), 1e-6), "lin"))
    # 프레임 사이에 팔꿈치가 튀지 않게 살짝 고르게
    sm = []
    for i, (t, v, e) in enumerate(el):
        lo, hi = max(0, i - 2), min(len(el), i + 3)
        m = sum(x[1] for x in el[lo:hi]) / (hi - lo)
        sm.append((t, m / max(np.linalg.norm(m), 1e-6), e))
    out.ch["relbow"] = sm
    return out


def reach_gap(b):
    """왼손이 자루에 못 닿는 정도(쥔 점 − 왼 어깨 거리 − 팔 길이)의 최댓값 · lgrip 이 0.9 넘는 프레임만"""
    worst = 0.0
    for t in _frames(b):
        if b._sample("lgrip", t)[0] < 0.9:
            continue
        p = fk(b.pose_at(t))
        worst = max(worst, float(np.linalg.norm(p["RightGrip"] - p["LeftUpperArm"]) - 1.62))
    return round(worst, 2)
