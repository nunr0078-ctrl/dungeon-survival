# 방패 든 판 만들기 + 긴 무기 검사 (12-16, 사용자 「방패 낄 때도 있고 안 낄 때도 있다 — 그것도 생각해서」)
#   평타 동작은 두 벌: 기본(방패 없음 — 왼팔이 균형을 잡거나 자루를 같이 쥠) · 방패 든 판(이름 끝 _s, 윗몸만 — 다리는 같은 것)
#   방패 든 판은 기본 동작에서 왼팔만 바꾼다: 평소엔 방패를 앞에 세운 자세(hold_shield), 무기가 왼쪽을 지나갈 때만 방패를 옆·뒤로 비킨다
#     → 자세 후보(GUARD → SIDE → BACK → HIGH) 가운데 「무기가 방패 판을 뚫지 않는」 가장 앞쪽 것을 시간마다 골라 키를 만든다(자동)
#   방패 판 = GearVisual: 왼손에 CFrame(0,−0.15,0)·CFrame(−0.45,0.3,0), 크기 (0.25, 2.4, 2) → 손 기준 가운데 (−0.45, 0.15, 0), 반 크기 (0.125, 1.2, 1.0)
import numpy as np
from rig import Body, fk, ORDER, PARENT, OFFSET, BODY_CH

CANDS = [
    ("GUARD", dict(lhand=(-0.3, -0.65, -0.65), lelbow=(-0.6, -0.4, 0.3), lblade=(0, 0, -1))),      # loco_v2 hold_shield 와 같음
    ("SIDE", dict(lhand=(-0.78, -0.62, -0.2), lelbow=(-0.8, -0.3, 0.5), lblade=(-0.35, 0, -1))),   # 왼쪽 옆으로 벌림
    ("BACK", dict(lhand=(-0.72, -0.72, 0.42), lelbow=(-0.6, -0.2, 0.9), lblade=(-0.2, -0.2, -1))),  # 왼 허리 뒤로 뺌
    ("HIGH", dict(lhand=(-0.55, 0.15, -0.55), lelbow=(-0.9, -0.2, 0.2), lblade=(0, 0.4, -1))),     # 어깨 높이로 들어 올림
    ("TUCK", dict(lhand=(0.2, -0.45, -0.5), lelbow=(-0.8, -0.5, 0.2), lblade=(0.3, 0, -1))),       # 가슴 앞에 바짝 붙임(칼을 왼쪽으로 감아 돌릴 때 — 도적 장검 2타)
]
SH_C = np.array([-0.45, 0.15, 0.0])
SH_H = np.array([0.125 + 0.14, 1.2, 1.0])
LEFT = ("lhand", "lelbow", "lblade", "lup", "lgrip")


def fk_rot(poses):
    rot, pos = {}, {}
    for p in ORDER:
        par = PARENT[p]
        tp, tr = poses.get(p, (np.zeros(3), np.eye(3)))
        if par is None:
            pos[p] = np.array(OFFSET[p], float) + tp
            rot[p] = tr
        else:
            pos[p] = pos[par] + rot[par] @ (np.array(OFFSET[p], float) + tp)
            rot[p] = rot[par] @ tr
    return pos, rot


def _weapon_pts(pos, rot, fwd, back, n=14):
    g = pos["RightHand"] + rot["RightHand"] @ np.array([0, -0.285, 0])
    d = rot["RightHand"] @ np.array([0, 0, -1.0])
    return [g + d * s for s in np.linspace(-back, fwd, n)]


def _hits_shield(pos, rot, pts):
    Rh, hp = rot["LeftHand"], pos["LeftHand"]
    for q in pts:
        loc = Rh.T @ (q - hp) - SH_C
        if abs(loc[0]) < SH_H[0] and abs(loc[1]) < SH_H[1] and abs(loc[2]) < SH_H[2]:
            return True
    return False


def _clone(b, name, left):
    c = Body(name, fps=b.fps, loop=b.loop, priority=b.priority, legs=b.legs, full=b.full)
    c.lag = dict(b.lag)
    c.lag["lhand"] = 0.0
    c.local = b.local
    c.markers = list(b.markers)
    c.end = b.end
    c.ch = {k: list(v) for k, v in b.ch.items() if k not in LEFT}
    for k, v in left.items():
        c.ch[k] = [(0.0, np.array(v, float), "lin")]
    c.ch["lgrip"] = [(0.0, np.array([0.0]), "lin")]
    return c


def _variant(b, fwd, back=0.0, prev=None, handoff=0.55, last=False, look=0.09, move=0.08):
    """기본 동작 b → 방패 든 판(이름 _s). fwd·back = 무기가 쥔 점에서 앞·뒤로 뻗은 길이.
    prev = 앞 타가 넘겨줄 때의 방패 자세(없으면 첫 타) · handoff = 다음 타가 들어오는 시각(동작 시간: 전사 0.55, 도적 단검 0.31·장검 0.37)
    돌려줌: (새 Body, 넘겨줄 때의 방패 자세 이름, 남은 뚫림 프레임 수, 프레임마다 고른 자세)"""
    step = 1 / 60
    n = int(round(b.end / step))
    ts = [i * step for i in range(n + 1)]
    names = [c[0] for c in CANDS]
    ok = {}
    for nm, left in CANDS:
        c = _clone(b, "t", left)
        ok[nm] = []
        for t in ts:
            pos, rot = fk_rot(c.pose_at(t))
            ok[nm].append(not _hits_shield(pos, rot, _weapon_pts(pos, rot, fwd, back)))
    W = int(round(look / step))

    def clear(nm, i, w):
        return all(ok[nm][j] for j in range(i, min(n, i + w) + 1))

    start = prev if (prev and clear(prev, 0, W)) else next((nm for nm in names if clear(nm, 0, W)), None)
    if start is None:
        start = max(names, key=lambda nm: next((j for j in range(0, n + 1) if not ok[nm][j]), n + 1))
    cur, choice = start, []
    for i in range(n + 1):
        hit_i = int(round(min([m[0] for m in b.markers if m[1] == "Hit"] or [0]) / step))
        locked = (not last) and hit_i <= i <= int(round((handoff + 0.05) / step))  # 다음 타로 넘어가기 전엔 앞으로 되돌리지 않는다(다음 타 첫 자세와 이어지게)
        if cur != "GUARD" and not locked and clear("GUARD", i, int(0.3 / step)):
            cur = "GUARD"  # 한동안 비켜 있을 필요가 없으면 다시 앞으로
        elif not clear(cur, i, W):
            run = {nm: next((j for j in range(i, n + 1) if not ok[nm][j]), n + 1) - i for nm in names}
            best = max(names, key=lambda nm: (run[nm], -names.index(nm)))
            if run[best] > run[cur]:  # 어느 자세로도 못 피하는 순간엔 그대로 둔다(괜히 펄럭이지 않게)
                cur = best
        choice.append(cur)
    out = _clone(b, b.name + "_s", dict(CANDS[names.index(start)][1]))
    for k in ("lhand", "lelbow", "lblade"):
        out.ch[k] = []
    def put(t, nm, ease):
        for k, v in CANDS[names.index(nm)][1].items():
            out.ch[k].append((t, np.array(v, float), ease))
    put(0.0, start, "lin")
    last = start
    for i, nm in enumerate(choice):
        if nm != last:
            t0 = max(0.0, ts[i] - move * 0.25)
            if out.ch["lhand"][-1][0] < t0 - 1e-6:
                put(t0, last, "lin")
            put(min(b.end, t0 + move), nm, "inout")
            last = nm
    if out.ch["lhand"][-1][0] < b.end - 1e-6:
        put(b.end, last, "lin")
    for k in ("lhand", "lelbow", "lblade"):
        out.ch[k].sort(key=lambda x: x[0])
    bad = 0
    for t in ts:
        pos, rot = fk_rot(out.pose_at(t))
        bad += _hits_shield(pos, rot, _weapon_pts(pos, rot, fwd, back))
    at_next = choice[min(n, int(round(handoff / step)))]
    return out, at_next, bad, choice


def shield_variant(b, fwd, back=0.0, prev=None, handoff=0.55, last=False):
    """미리 비키는 시간(look)·옮기는 시간(move)을 몇 가지 해 보고 뚫림이 가장 적은 것"""
    best = None
    for look in (0.09, 0.13, 0.17):
        for move in (0.08, 0.06):
            r = _variant(b, fwd, back, prev, handoff, last, look, move)
            if best is None or r[2] < best[2]:
                best = r
        if best[2] == 0:
            break
    return best


def shaft_clip(b, fwd, back, step=1 / 120):
    """긴 무기(창): 자루 앞·뒤 끝까지가 몸통·머리·다리 부피에 들어간 순간(쥔 손 바로 둘레 0.35 칸은 뺌)"""
    def seg(p, a, c):
        ab = c - a
        t = np.clip(np.dot(p - a, ab) / max(np.dot(ab, ab), 1e-9), 0, 1)
        return np.linalg.norm(p - (a + ab * t))
    bad, t = {}, 0.0
    while t <= b.end + 1e-9:
        P = b.pose_at(t)
        p = fk(P)
        pos, rot = fk_rot(P)
        caps = {
            "몸통": (p["LowerTorso"], p["Head"] - (p["Head"] - p["UpperTorso"]) * 0.15, 0.6),
            "머리": (p["Head"] + (p["HeadTop"] - p["Head"]) * 0.3, p["Head"] + (p["HeadTop"] - p["Head"]) * 0.7, 0.6),
            "왼다리": (p["LeftUpperLeg"], p["LeftFoot"], 0.3),
            "오른다리": (p["RightUpperLeg"], p["RightFoot"], 0.3),
        }
        g = p["RightGrip"]
        for q in _weapon_pts(pos, rot, fwd, back, 24):
            if np.linalg.norm(q - g) < 0.35:
                continue
            for name, (a, c, r) in caps.items():
                if seg(q, a, c) < r:
                    bad.setdefault(name, []).append(round(t, 3))
                    break
            else:
                continue
            break
        t += step
    return {k: (min(v), max(v), len(v)) for k, v in bad.items()}
