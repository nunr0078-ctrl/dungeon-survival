# 방패로 치는 평타 (12-16 양손 자유 장착 — 사용자 「방패도 모션을 넣자」 · 방패 하나만 들어도, 방패 둘도 허용)
#   1타 밀어 치기: 방패를 가슴으로 당겨 웅크렸다(멈칫) 왼 어깨를 밀어 넣으며 방패 면으로 들이받음   2타 모서리 후려치기: 오른쪽으로 감았다 왼쪽으로 크게 후려침
#   3타 내려찍기: 두 팔로 머리 위까지 들어 올렸다 한 발 내딛으며 방패 아래 모서리로 땅을 찍음(두 팔 대칭 — 방패 둘이면 둘 다 찍는다)
#   방패 둘(s2)은 1타(왼 방패) → 1타를 좌우로 뒤집은 것(오른 방패, mirror.py) → 3타. 오른팔은 1·2타 동안 가드 자세(방패 든 자세를 뒤집은 것)
#   방패 판은 왼손에 붙어 있고 판의 바깥면 = 손 −X. 손 방향은 lblade(손 −Z)·lup(손 +Y = 팔꿈치 쪽)로 직접 정한다:
#     앞을 보는 면 = lblade (0,1,0) · lup (−1,0,0)(아래팔이 몸 앞을 가로지름)   왼쪽을 보는 면 = lblade (0,1,0) · lup (0,0,1)(아래팔이 앞으로)
#   python3 tools/anim/shield_attack.py [preview|save]
import os, sys, json
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from rig import Body, preview
import kfs
from warrior_v3 import GUARD_LEGS
from mirror import mirror_track

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "anim")
FPS = 60
RGUARD = dict(rhand=(0.3, -0.65, -0.65), relbow=(0.6, -0.4, 0.3), blade=(0, 0, -1))  # 오른팔 가드(방패 든 자세를 뒤집은 것)
GUARD = dict(ut=(4, 0, 0), look=(0, 0), lhand=(-0.3, -0.65, -0.65), lelbow=(-0.6, -0.4, 0.3), lblade=(0, 0.8, -0.6), lup=(0, 0.6, 0.8), lgrip=(0,), **RGUARD)

END1 = dict(ut=(-8, -34, 0), look=(8, -2), lhand=(0.5, -0.15, -1.15), lelbow=(-1, -0.3, 0.1), lblade=(0, 1, 0), lup=(-1, 0, 0.15),
            pelvis=(0, -0.42, -0.9, -8, -10, 0), lfoot=(-0.06, 0, -1.4, 8, 0), rfoot=(0.12, 0.05, 0.3, -6, -16))
END2 = dict(ut=(-6, 56, 5), look=(-10, -2), lhand=(-1.0, -0.2, -0.65), lelbow=(-0.6, -0.7, 0.3), lblade=(0, 1, 0), lup=(0.35, 0, 1),
            pelvis=(-0.04, -0.4, -1.0, -6, 24, 0), lfoot=(-0.08, 0, -1.2, 10, 14), rfoot=(0.2, 0, -1.3, -12, 0))


def shove():
    """1타 밀어 치기. 타격 0.16"""
    b = Body("sh_basic1", fps=FPS)
    b.key(0.00, "lin", **GUARD, **GUARD_LEGS)
    b.key(0.10, "out", ut=(8, 26, 3), look=(-6, 0), lhand=(0.2, -0.3, -0.45), lelbow=(-1, -0.3, 0.2), lblade=(0, 1, 0), lup=(-1, 0, 0),
          pelvis=(0, -0.3, 0.15, 4, 12, 0), lfoot=(-0.02, 0, -0.3, 6, 0), rfoot=(0.12, 0, 0.4, -18, 0))
    b.key(0.13, "lin", ut=(9, 29, 3), lhand=(0.2, -0.3, -0.42))
    b.key(0.16, "in", **END1)
    b.key(0.20, "out", ut=(-10, -38, 0), lhand=(0.5, -0.13, -1.24), pelvis=(0, -0.44, -0.98, -9, -11, 0))
    b.key(0.56, "lin", **END1)
    b.key(0.68, "inout", lfoot=(-0.02, 0.12, -0.7, 4, 0))
    b.key(0.82, "inout", **GUARD, **GUARD_LEGS)
    b.mark(0.16, "Hit").mark(0.12, "Sfx", "swing_heavy")
    return b


def edge():
    """2타 모서리 후려치기: 방패를 오른쪽으로 감았다(0.12~0.17 멈칫) 왼쪽 바깥으로 크게 후려침, 오른발이 나감. 타격 0.21"""
    b = Body("sh_basic2", fps=FPS)
    b.key(0.00, "lin", **END1, **RGUARD, lgrip=(0,))
    b.key(0.12, "out", ut=(4, -58, -5), look=(10, -2), lhand=(0.95, -0.25, -0.55), lelbow=(-0.5, -0.7, 0.3), lblade=(0, 1, 0), lup=(-1, 0, 0.3),
          pelvis=(0.04, -0.46, -0.8, -4, -22, 0))
    b.key(0.17, "lin", ut=(4, -62, -5), lhand=(0.97, -0.25, -0.5))
    b.key(0.21, "in", ut=(-5, 14, 2), look=(0, 0), lhand=(-0.2, -0.15, -1.28), lelbow=(-0.9, -0.5, 0.2), lup=(-0.3, 0, 1),
          pelvis=(0, -0.44, -0.95, -6, 6, 0), rfoot=(0.18, 0.18, -0.6, -6, -8))
    b.key(0.26, "out", **END2)
    b.key(0.56, "lin", **END2)
    b.key(0.68, "inout", lfoot=(-0.04, 0.12, -0.9, 6, 0))
    b.key(0.82, "inout", **GUARD, **GUARD_LEGS)
    b.mark(0.21, "Hit").mark(0.17, "Sfx", "swing_heavy")
    return b


def slam():
    """3타 내려찍기: 두 팔로 머리 위까지 들어 몸을 젖히고(0.20~0.27 멈칫) 한 발 깊게 내딛으며 방패 아래 모서리로 앞 땅을 찍고 낮게 버팀. 타격 0.33"""
    b = Body("sh_basic3", fps=FPS)
    b.key(0.00, "lin", **END2, **RGUARD, lgrip=(0,))
    b.key(0.10, "inout", ut=(6, 10, 0), look=(0, 4), lhand=(0.25, -0.1, -0.7), lelbow=(-1, -0.2, 0.2), lblade=(0, 0.9, 0.4), lup=(-0.6, -0.6, 0.5),
          pelvis=(0, -0.3, -0.6, 2, 4, 0), lfoot=(-0.06, 0, -0.9, 8, 0), rfoot=(0.16, 0, -0.5, -12, 0))
    b.key(0.20, "out", ut=(24, 0, 0), look=(0, 14), lhand=(0.55, 1.05, 0.05), lelbow=(-1, 0.4, -0.2), lblade=(0, 0.2, 1), lup=(0, -1, 0.2),
          pelvis=(0, -0.06, -0.55, 10, 0, 0))
    b.key(0.27, "lin", ut=(26, 0, 0), lhand=(0.55, 1.08, 0.1))
    b.key(0.30, "in", ut=(4, 0, 0), lhand=(0.5, 0.5, -1.0), lblade=(0, 0.9, 0.3), lup=(0, -0.3, 1),
          pelvis=(0, -0.35, -1.15, -4, 0, 0), lfoot=(-0.08, 0, -1.75, 10, 0))
    b.key(0.33, "lin", ut=(-30, 0, 0), look=(0, -18), lhand=(0.45, -0.75, -1.05), lelbow=(-1, -0.2, 0.3), lblade=(0, 0.7, -0.7), lup=(0, 0.7, 0.7),
          pelvis=(0, -0.8, -1.3, -20, 0, 0), lfoot=(-0.1, 0, -1.9, 12, 0), rfoot=(0.2, 0, -0.1, -24, 0))
    b.key(0.37, "out", ut=(-33, 0, 0), lhand=(0.45, -0.82, -1.0), pelvis=(0, -0.85, -1.33, -22, 0, 0))
    b.key(0.62, "lin", ut=(-30, 0, 0), look=(0, -16), lhand=(0.45, -0.78, -1.02), lblade=(0, 0.7, -0.7), lup=(0, 0.7, 0.7),
          pelvis=(0, -0.8, -1.3, -20, 0, 0), lfoot=(-0.1, 0, -1.9, 12, 0), rfoot=(0.2, 0, -0.1, -24, 0))
    b.key(0.80, "inout", lfoot=(-0.06, 0.15, -1.0, 6, 0), pelvis=(0, -0.45, -0.7, -8, 0, 0))
    b.key(0.98, "inout", **GUARD, **GUARD_LEGS)
    b.mark(0.33, "Hit", "heavy").mark(0.27, "Sfx", "swing_heavy")
    return b


def symmetric_arms(a, t0, t1, fade=0.08):
    """윗몸 동작 a 의 오른팔을 [t0, t1] 동안 왼팔의 거울상으로(두 팔 대칭). 앞뒤 fade 초는 원래 오른팔과 섞는다(위치·회전 성분을 그대로 섞음 — 짧은 구간이라 충분)"""
    m = mirror_track(a)
    for f, fm in zip(a["frames"], m["frames"]):
        t = f["t"]
        w = max(0.0, min(1.0, (t - t0) / fade, (t1 - t) / fade)) if t0 <= t <= t1 else 0.0
        if w <= 0:
            continue
        for part in ("RightUpperArm", "RightLowerArm", "RightHand"):
            src, cur = fm["poses"][part], f["poses"][part]
            f["poses"][part] = [c * (1 - w) + s * w for c, s in zip(cur, src)]
    return a


ALL = [shove, edge, slam]

if __name__ == "__main__":
    mode = sys.argv[1] if len(sys.argv) > 1 else "save"
    for fn in ALL:
        b = fn()
        print(b.name, "%.2fs" % b.end)
        if mode == "preview":
            os.makedirs("/tmp/animprev", exist_ok=True)
            ts = sorted(set([0.0] + [k[0] for k in b.ch["ut"]]))
            preview([b], ts, "/tmp/animprev/%s.png" % b.name, sword=False)
        else:
            tr = b.tracks()
            if b.name == "sh_basic3":
                symmetric_arms(tr[0], 0.06, 0.86)
            for a in tr:
                json.dump(a, open(os.path.join(OUT, a["name"] + ".json"), "w"))
                open(os.path.join(OUT, a["name"] + ".rbxmx"), "w").write(kfs.to_rbxmx(a))
                print("saved", a["name"])
            if b.name == "sh_basic1":  # 방패 둘: 오른 방패로 치는 타
                for a in tr:
                    m = mirror_track(a)
                    json.dump(m, open(os.path.join(OUT, m["name"] + ".json"), "w"))
                    open(os.path.join(OUT, m["name"] + ".rbxmx"), "w").write(kfs.to_rbxmx(m))
                    print("saved", m["name"])
