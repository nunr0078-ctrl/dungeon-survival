# 마법사 평타 v1 (12-16) — 지팡이 「마력탄 3연발」
#   사용자: 「다음거 넘어가 계속 진행해 쭉 진행하고 한번에 컨펌」 · 「지금까지 진행사항 꼼꼼하게 문서로 … 다음걸로 넘어가」(12-16)
#   원칙(전사·도적·궁수에서 배운 것): 핵심 자세 + 가속 곡선 · 감고 멈칫(예비 동작이 보이게) · 쏘는 순간 반동 · 끝 자세 버팀 · 드는 자세로 회수
#   지팡이는 오른손, 「손 +Y = 지팡이 머리 쪽」(GearVisual: 지팡이는 회전 없이 붙음) → rig 의 sup 채널로 지팡이 방향을 직접 정한다
#   마력탄은 지팡이 머리(Muzzle, 쥔 점에서 4.3 위)에서 나간다. Hit = 쏘는 순간
#   1타 한 손으로 앞으로 내밀며 쏨 · 2타 오른쪽에서 왼쪽으로 휘두르며 쏨 · 3타 두 손으로 머리 위로 들었다가 앞으로 내리 겨눠 큰 탄
#   python3 tools/anim/mage.py [check|preview|save]
import os, sys
sys.path.insert(0, os.path.dirname(__file__))
import numpy as np
from rig import Body, _rx, fk, ORDER, PARENT, OFFSET, BONES, REST_ANKLE_Y, SOLE

OUT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "anim")
FPS = 60
LAG = {"look": 0.03, "sup": 0.012, "blade": 0.012, "lhand": 0.015}
# 드는 자세(loco_v2 hold_staff 와 같은 손 자리 · 지팡이 방향은 그 자세에서 잰 손 +Y)
S0 = dict(rhand=(0.34, -0.62, -0.42), relbow=(0.6, -0.6, 0.4), blade=(0.06, 0.96, -0.27), sup=(0.18, 0.26, 0.95),
          lhand=(-0.32, -1.15, -0.25), lelbow=(-0.5, -0.8, 0.45), ut=(0, 0, 0), look=(0, 0), lgrip=(0,))
STANCE = dict(pelvis=(0, -0.05, 0, 0, 0, 0), lfoot=(-0.04, 0, -0.3, -12, 0), rfoot=(0.08, 0, 0.28, -30, 0))
STAFF = (-1.3, 3.7, 4.3)  # 쥔 점 기준 자루 아래 끝 · 머리 끝 · Muzzle


def hand_rot(poses):
    rot = {}
    for p in ORDER:
        par = PARENT[p]
        tr = poses.get(p, (np.zeros(3), np.eye(3)))[1]
        rot[p] = tr if par is None else rot[par] @ tr
    return rot


def staff_pts(b, t):
    P = b.pose_at(t)
    p = fk(P)
    R = hand_rot(P)["RightHand"]
    tilt = float(b._sample("stilt", t)[0]) if "stilt" in b.ch else getattr(b, "staff_tilt", 0.0)
    y = (R @ _rx(-tilt))[:, 1] if tilt else R[:, 1]  # 12-18 저녁: 진짜 지팡이는 손에 −60° 기울어 붙음
    g = p["RightGrip"]
    return p, P, g + y * STAFF[0], g + y * STAFF[1], g + y * STAFF[2], y


def check(b, step=1 / 120):
    """지팡이가 몸통·머리를 뚫는 프레임 · 쏘는 순간 Muzzle 자리(앞이 −Z)"""
    t, bad = 0.0, 0
    while t <= b.end:
        p, P, lo, hi, mz, y = staff_pts(b, t)
        Rw = P["LowerTorso"][1] @ P["UpperTorso"][1]
        for k in np.linspace(0, 1, 24):
            q = lo + (hi - lo) * k
            loc = Rw.T @ (q - p["UpperTorso"])
            if abs(loc[0]) < 0.9 and -0.9 < loc[1] < 0.95 and abs(loc[2]) < 0.45:
                bad += 1
                break
            if np.linalg.norm(q - (p["Head"] + p["HeadTop"]) / 2) < 0.55:
                bad += 1
                break
        t += step
    hits = [m[0] for m in b.markers if m[1] == "Hit"]
    mz = [np.round(staff_pts(b, h)[4], 2) for h in hits]
    return bad, mz


def hold(b, t, **over):
    for ch in list(b.ch):
        if ch not in over:
            b.key(t, "lin", **{ch: tuple(float(x) for x in b._sample(ch, t))})
    if over:
        b.key(t, "lin", **over)


def start(b):
    b.lag.update(LAG)
    b.key(0.0, "lin", **S0, **(STANCE if b.legs or b.full else {}))


def m1():
    """1타(0.62): 지팡이를 뒤로 살짝 감고(0.08) → 오른팔을 앞으로 곧게 내밀며 머리가 과녁을 향함(0.16 쏨) → 밀어낸 채 버팀 → 드는 자세"""
    b = Body("m_basic1", fps=FPS)
    start(b)
    b.key(0.08, "in", ut=(4, -14, 0), rhand=(0.5, -0.32, -0.08), relbow=(0.75, -0.45, 0.5), sup=(0.12, 0.88, 0.45), blade=(0.1, 0.4, -0.9),
          lhand=(-0.42, -0.75, -0.5), lelbow=(-0.7, -0.6, 0.2), pelvis=(0, -0.08, 0.04, 0, 0, 0))
    b.key(0.16, "out", ut=(-6, 18, 0), look=(-6, -2), rhand=(0.3, -0.12, -1.15), relbow=(0.75, -0.6, 0.3), sup=(-0.08, 0.5, -0.86), blade=(0, -0.9, -0.4),
          lhand=(-0.5, -0.85, -0.15), lelbow=(-0.7, -0.6, 0.4), pelvis=(0, -0.12, -0.06, -3, 0, 0), lfoot=(-0.04, 0, -0.42, -12, 0))
    b.key(0.24, "out", ut=(-8, 20, 0), rhand=(0.3, -0.08, -1.2), sup=(-0.08, 0.44, -0.89))
    b.key(0.42, "inout", ut=(-2, 6, 0), look=(0, 0), rhand=(0.3, -0.45, -0.6), relbow=(0.6, -0.6, 0.4), sup=(0.12, 0.5, 0.3), blade=(0.06, 0.96, -0.27),
          lhand=(-0.34, -1.1, -0.25), lelbow=(-0.5, -0.8, 0.45), **STANCE)
    b.key(0.56, "inout", **S0)
    b.key(0.66, "lin", **S0)
    b.mark(0.16, "Hit")
    return b


def m2():
    """2타(0.62): 지팡이를 오른쪽으로 크게 감음(0.07) → 오른쪽에서 왼쪽으로 휘두르며 앞을 지나는 순간 쏨(0.15) → 왼쪽까지 흘러감 → 드는 자세"""
    b = Body("m_basic2", fps=FPS)
    start(b)
    b.key(0.07, "in", ut=(0, -28, -4), look=(-4, 4), rhand=(0.88, -0.25, -0.3), relbow=(1.0, -0.3, 0.4), sup=(0.8, 0.45, -0.38), blade=(0.3, -0.5, -0.8),
          lhand=(-0.2, -0.7, -0.6), lelbow=(-0.7, -0.5, 0.2), pelvis=(0, -0.1, 0, 0, -8, 0))
    b.key(0.15, "out", ut=(-4, 8, 0), look=(-6, -2), rhand=(0.3, -0.1, -1.12), relbow=(0.8, -0.5, 0.3), sup=(-0.08, 0.46, -0.88), blade=(0, -0.9, -0.4),
          lhand=(-0.6, -0.85, 0.05), lelbow=(-0.7, -0.6, 0.4), pelvis=(0, -0.12, -0.04, -2, 6, 0))
    b.key(0.25, "out", ut=(-2, 32, 4), rhand=(-0.42, -0.22, -0.95), relbow=(0.3, -0.7, 0.1), sup=(-0.66, 0.38, -0.64), blade=(-0.3, -0.8, -0.5),
          pelvis=(0, -0.1, -0.02, -1, 10, 0))
    b.key(0.44, "inout", ut=(-2, 8, 0), look=(0, 0), rhand=(0.3, -0.45, -0.6), relbow=(0.6, -0.6, 0.4), sup=(0.12, 0.5, 0.3), blade=(0.06, 0.96, -0.27),
          lhand=(-0.34, -1.1, -0.25), lelbow=(-0.5, -0.8, 0.45), **STANCE)
    b.key(0.56, "inout", **S0)
    b.key(0.66, "lin", **S0)
    b.mark(0.15, "Hit")
    return b


def m3():
    """3타(0.86, 큰 탄): 두 손으로 지팡이를 머리 위로 들어 젖힘(0.12) → 멈칫(0.22, 머리에 빛이 모임) →
    앞으로 내리 겨누며 크게 쏨(0.30) — 윗몸이 숙여지고 앞발이 밀림 → 반동 → 왼손을 떼며 드는 자세"""
    b = Body("m_basic3", fps=FPS)
    start(b)
    b.key(0.12, "in", ut=(12, -4, 0), look=(8, 0), rhand=(0.16, 0.9, -0.5), relbow=(0.85, 0.3, 0.2), sup=(0.02, 0.86, 0.5), blade=(0, 0.3, -0.95),
          lgrip=(1,), lhand=(0.1, 0.4, -0.7), lelbow=(-0.85, 0.1, 0.2), pelvis=(0, 0.02, 0.06, 3, 0, 0))
    b.key(0.22, "out", ut=(16, -4, 0), rhand=(0.15, 0.95, -0.45), sup=(0.02, 0.8, 0.6), pelvis=(0, 0.04, 0.08, 4, 0, 0))
    b.key(0.30, "in", ut=(-16, 4, 0), look=(-10, 0), rhand=(0.3, -0.33, -1.05), relbow=(0.85, -0.4, 0.2), sup=(-0.1, 0.42, -0.9), blade=(0, -0.95, -0.25),
          lgrip=(1,), lhand=(0.2, -0.6, -0.9), lelbow=(-0.8, -0.5, 0.1),
          pelvis=(0, -0.28, -0.12, -6, 0, 0), lfoot=(-0.06, 0, -0.6, -12, 0), rfoot=(0.1, 0, 0.36, -30, 0))
    b.key(0.38, "out", ut=(-8, 4, 0), rhand=(0.3, -0.2, -1.0), sup=(-0.1, 0.52, -0.85), pelvis=(0, -0.24, -0.04, -4, 0, 0))
    hold(b, 0.46)
    b.key(0.62, "inout", ut=(-2, 4, 0), look=(0, 0), rhand=(0.3, -0.45, -0.6), relbow=(0.6, -0.6, 0.4), sup=(0.12, 0.5, 0.3), blade=(0.06, 0.96, -0.27),
          lgrip=(0,), lhand=(-0.34, -1.1, -0.25), lelbow=(-0.5, -0.8, 0.45), pelvis=(0, -0.1, 0, 0, 0, 0), lfoot=(-0.04, 0, -0.42, -12, 0))
    b.key(0.76, "inout", **S0, **STANCE)
    b.key(0.86, "lin", **S0)
    b.mark(0.30, "Hit", "heavy")
    return b


ALL = {"m_basic1": m1, "m_basic2": m2, "m_basic3": m3}


def draw(bodies_times, path, title=""):
    """막대 인형 + 지팡이(파랑, 머리 = 점)"""
    import matplotlib
    matplotlib.use("Agg")
    import matplotlib.pyplot as plt
    views = [("뒤", lambda q: (q[0], q[1])), ("옆(앞이 오른쪽)", lambda q: (-q[2], q[1])), ("위(앞이 위)", lambda q: (q[0], -q[2]))]
    n = len(bodies_times)
    fig, axes = plt.subplots(3, n, figsize=(2.2 * n, 7.4), squeeze=False)
    for ci, (b, t) in enumerate(bodies_times):
        p, P, lo, hi, mz, y = staff_pts(b, t)
        for ri, (vn, pr) in enumerate(views):
            ax = axes[ri][ci]
            for a, c in BONES:
                right = a.startswith("Right") and c.startswith("Right")
                pa, pb = pr(p[a]), pr(p[c])
                ax.plot([pa[0], pb[0]], [pa[1], pb[1]], color="#c0392b" if right else "#2c3e50", lw=2.0, solid_capstyle="round")
            a1, a2 = pr(lo), pr(hi)
            ax.plot([a1[0], a2[0]], [a1[1], a2[1]], color="#2471a3", lw=2.6)
            m = pr(mz)
            ax.plot([m[0]], [m[1]], "o", color="#5dade2", ms=6)
            hx, hy = pr((p["Head"] + p["HeadTop"]) / 2)
            ax.add_patch(plt.Circle((hx, hy), 0.5, fill=False, color="#2c3e50", lw=1.4))
            if ri < 2:
                ax.axhline(REST_ANKLE_Y - SOLE, color="#999", lw=0.8)
            ax.set_xlim(-4.5, 4.5)
            ax.set_ylim(-3.2, 6.2)
            ax.set_aspect("equal")
            ax.set_xticks([]); ax.set_yticks([])
            if ri == 0:
                ax.set_title("%s %.2f" % (b.name[-8:], t), fontsize=8)
    fig.suptitle(title, fontsize=10)
    fig.tight_layout()
    fig.savefig(path, dpi=64)
    plt.close(fig)


def run(ALLD, out=OUT):
    import json, kfs
    mode = sys.argv[1] if len(sys.argv) > 1 else "check"
    names = sys.argv[2:] or list(ALLD)
    for nm in names:
        b = ALLD[nm]()
        bad, mz = check(b)
        print(nm, "%.2fs" % b.end, "· 지팡이가 몸·머리를 뚫는 프레임 %d · 쏘는 순간 머리(Muzzle) %s" % (bad, mz))
        if mode == "preview":
            os.makedirs("/tmp/animprev", exist_ok=True)
            ts = sorted(set([0.0] + [round(k[0], 3) for k in b.ch["ut"]]))
            if len(ts) > 9:
                ts = ts[:: max(1, len(ts) // 9)]
            draw([(b, t) for t in ts], "/tmp/animprev/%s.png" % nm, nm)
        elif mode == "save":
            for a in b.tracks():
                json.dump(a, open(os.path.join(out, a["name"] + ".json"), "w"))
                open(os.path.join(out, a["name"] + ".rbxmx"), "w").write(kfs.to_rbxmx(a))
                print("  saved", a["name"])


if __name__ == "__main__":
    run(ALL)
