# 궁수 동작 — 믹사모 「Pro Longbow Pack」 모션 캡처 (12-14, 사용자 결정: 「믹사모로 바꾸기」)
#   원본: 문서\DungeonAssets\anim\mixamo\longbow\*.fbx → blender_dump.py → mixamo_json\lb_*.json
#   1) 이동(활 든 대기·걷기·달리기 4방향) — 온몸, Locomotion 이 궁수일 때 공통 동작 대신 튼다(Anims.jobLoco.Archer)
#   2) 평타 3발 — 「standing draw arrow」의 당기는 부분 + 「standing aim recoil」의 놓기·따라가기를 이어 붙여 공격 간격 안에 들어가게 압축
#      놓는 순간 = Hit 마커(서버가 그때 화살을 쏨). 상체(up) / 하체(legs) 두 벌 — 걸으면서 쏘면 상체만
#   활 방향: 믹사모 손은 쥔 주먹의 −Z(엄지 쪽)가 활 위 → GearVisual 이 활을 그렇게 붙인다(WEAPON_SPEC 1장)
#   python3 tools/anim/archer_mixamo.py [preview]
import json, os, sys
import numpy as np
from scipy.spatial.transform import Rotation as Rot

sys.path.insert(0, os.path.dirname(__file__))
import kfs
from mixamo import Clip, OUT
from rig import ORDER, PARENT, UPPER_PARTS, LOWER_PARTS, fk, BONES

FPS = 60

# 12-14 v3(사용자 「자세가 어정쩡하게 숙인 자세」「걷기·뛰기 차이」): 믹사모 활 팩은 몸을 25~70° 숙이고 무릎을 굽힌 「살금살금」 자세라
#   윗몸을 세우고(앞·옆 기울기를 목표 각도로 — 프레임마다의 흔들림은 그대로) 골반을 올려 다리를 편다(발은 제자리, 다리 IK).
#   달리기(보통 이동) = 꼿꼿한 달리기 · 전력 질주(Ctrl) = 몸을 앞으로 숙이고 보폭을 크게 → 둘이 확실히 다르게
#   이름, 원본, 우선순위, {fwd 앞 기울기° · side 옆 기울기°(가슴이 옆을 봐서 과녁 쪽) · hip 골반 올림 · stride 보폭}
LOCO = [
    ("a_idle", "lb_standing_idle_01", "Idle", {"fwd": 6, "side": 10, "hip": 0.12}),
    ("a_walk_f", "lb_standing_walk_forward", "Movement", {"fwd": 8, "side": 10, "hip": 0.12}),
    ("a_walk_b", "lb_standing_walk_back", "Movement", {"fwd": 6, "side": 10, "hip": 0.12}),
    ("a_walk_l", "lb_standing_walk_left", "Movement", {"fwd": 8, "side": 10, "hip": 0.12}),
    ("a_walk_r", "lb_standing_walk_right", "Movement", {"fwd": 8, "side": 10, "hip": 0.12}),
    ("a_run_f", "lb_standing_run_forward", "Movement", {"fwd": 16, "side": 8, "hip": 0.1, "stride": {"RightUpperLeg": 1.25, "LeftUpperLeg": 1.25, "RightLowerLeg": 1.15, "LeftLowerLeg": 1.15, "bob": 1.15}}),
    ("a_run_b", "lb_standing_run_back", "Movement", {"fwd": 8, "side": 8, "hip": 0.1}),
    ("a_run_l", "lb_standing_run_left", "Movement", {"fwd": 12, "side": 8, "hip": 0.1}),
    ("a_run_r", "lb_standing_run_right", "Movement", {"fwd": 12, "side": 8, "hip": 0.1}),
    ("a_sprint_f", "lb_standing_run_forward", "Movement", {"fwd": 34, "side": 4, "hip": 0.04, "stride": {"RightUpperLeg": 1.5, "LeftUpperLeg": 1.5, "RightLowerLeg": 1.3, "LeftLowerLeg": 1.3, "RightUpperArm": 1.35, "bob": 1.4}}),
]


def _world(P):
    rot, pos = {}, {}
    for p in ORDER:
        par = PARENT[p]
        R = P[p][1]
        rot[p] = R if par is None else rot[par] @ R
    return rot


def _between(a, b):
    """a → b 로 돌리는 가장 짧은 회전"""
    a, b = a / np.linalg.norm(a), b / np.linalg.norm(b)
    v = np.cross(a, b)
    c = float(np.clip(a @ b, -1, 1))
    if np.linalg.norm(v) < 1e-8:
        return np.eye(3)
    return Rot.from_rotvec(v / np.linalg.norm(v) * np.arccos(c)).as_matrix()


def straighten(c, fwd, side, hip):
    """클립 c 의 윗몸 기울기를 평균이 (fwd, side)° 가 되게 고정 회전 · 골반을 hip 만큼 올리고 다리 IK 로 발목 제자리"""
    from rig import fk, OFFSET, L1, L2
    ups = [_world(P)["UpperTorso"][:, 1] for P in c.poses]
    mf = np.mean([np.degrees(np.arctan2(-u[2], u[1])) for u in ups])
    ms = np.mean([np.degrees(np.arctan2(u[0], u[1])) for u in ups])
    Rc = Rot.from_euler("z", np.radians(ms - side)).as_matrix() @ Rot.from_euler("x", np.radians(mf - fwd)).as_matrix()
    LMAX = L1 + L2 - 0.03
    for i, P in enumerate(c.poses):
        W = _world(P)
        pts0 = fk(P)
        # ① 윗몸: 세계 회전에 고정 보정 → 지역 회전으로. 머리는 원래 보던 쪽 그대로
        Wut = Rc @ W["UpperTorso"]
        P["UpperTorso"] = (P["UpperTorso"][0], W["LowerTorso"].T @ Wut)
        P["Head"] = (P["Head"][0], Wut.T @ W["Head"])
        # ② 골반 올림(다리가 다 펴지지 않는 만큼만)
        t, R = P["LowerTorso"]
        dy = hip
        for s in ("Left", "Right"):
            A = pts0[s + "Foot"]
            H = pts0[s + "UpperLeg"]
            horiz = np.hypot(A[0] - H[0], A[2] - H[2])
            if horiz < LMAX:
                ymax = np.sqrt(LMAX ** 2 - horiz ** 2) - (H[1] - A[1])
                dy = min(dy, max(0.0, ymax))
        P["LowerTorso"] = (t + np.array([0, dy, 0]), R)
        # ③ 다리 IK: 새 엉덩이 → 원래 발목, 무릎은 원래 굽는 쪽
        W1 = _world(P)
        pts1 = fk(P)
        for s in ("Left", "Right"):
            H, A, K0 = pts1[s + "UpperLeg"], pts0[s + "Foot"], pts0[s + "LowerLeg"]
            d = A - H
            dist = min(np.linalg.norm(d), L1 + L2 - 0.005)
            u = d / np.linalg.norm(d)
            pole = (K0 - pts0[s + "UpperLeg"]) - ((K0 - pts0[s + "UpperLeg"]) @ u) * u
            n = pole / np.linalg.norm(pole) if np.linalg.norm(pole) > 1e-5 else np.array([0, 0, -1.0])
            a = (L1 ** 2 - L2 ** 2 + dist ** 2) / (2 * dist)
            h = np.sqrt(max(L1 ** 2 - a ** 2, 0))
            K = H + u * a + n * h
            Wul0, Wll0, Wft0 = W[s + "UpperLeg"], W[s + "LowerLeg"], W[s + "Foot"]
            Wul = _between(Wul0 @ np.array([0, -1.0, 0]), K - H) @ Wul0
            Wll = _between(Wll0 @ np.array([0, -1.0, 0]), H + u * dist - K) @ Wll0
            P[s + "UpperLeg"] = (P[s + "UpperLeg"][0], W1["LowerTorso"].T @ Wul)
            P[s + "LowerLeg"] = (P[s + "LowerLeg"][0], Wul.T @ Wll)
            P[s + "Foot"] = (P[s + "Foot"][0], Wll.T @ Wft0)
    return mf, ms


def lerp_pose(A, B, a):
    out = {}
    for p in A:
        ta, Ra = A[p]
        tb, Rb = B[p]
        d = Rot.from_matrix(Ra.T @ Rb).as_rotvec()
        out[p] = (ta + (tb - ta) * a, Ra @ Rot.from_rotvec(d * a).as_matrix())
    return out


def sample(c, f):
    """원본 프레임 번호(소수) → 사이를 보간한 자세"""
    i = int(np.floor(f))
    i = max(0, min(len(c.poses) - 1, i))
    j = min(len(c.poses) - 1, i + 1)
    return lerp_pose(c.poses[i], c.poses[j], float(f - i)) if j != i else c.poses[i]


class Seq:
    """구간을 이어 붙인 동작. add(clip, f0, f1, dur) = 원본 f0→f1 프레임을 dur 초에. hold(dur) = 마지막 자세 유지. ease = 구간 안 시간 휘기"""

    def __init__(self, name):
        self.name, self.poses, self.markers = name, [], []

    @property
    def t(self):
        return len(self.poses) / FPS

    def add(self, c, f0, f1, dur, ease=None):
        n = max(1, int(round(dur * FPS)))
        for k in range(n):
            u = (k + 1) / n if self.poses else k / max(n - 1, 1)
            if ease == "in":
                u = u * u
            elif ease == "out":
                u = 1 - (1 - u) ** 2
            self.poses.append(sample(c, f0 + (f1 - f0) * u))
        return self

    def hold(self, dur):
        last = self.poses[-1]
        for _ in range(int(round(dur * FPS))):
            self.poses.append(last)
        return self

    def blend_to(self, c, f, dur):
        """지금 자세에서 원본 f 프레임 자세로 dur 초 동안 섞어 넘어감"""
        a, b = self.poses[-1], sample(c, f)
        n = max(1, int(round(dur * FPS)))
        for k in range(n):
            u = (k + 1) / n
            u = u * u * (3 - 2 * u)
            self.poses.append(lerp_pose(a, b, u))
        return self

    def mark(self, name="Hit"):
        self.markers.append((self.t, name))
        return self

    @property
    def end(self):
        return (len(self.poses) - 1) / FPS

    def pose_at(self, t):
        return self.poses[max(0, min(len(self.poses) - 1, int(round(t * FPS))))]

    def save(self, outdir, suffix, parts, priority):
        a = {"name": self.name + suffix, "loop": False, "priority": priority, "fps": FPS, "frames": []}
        for i, P in enumerate(self.poses):
            a["frames"].append({"t": round(i / FPS, 5), "poses": {p: [round(float(x), 5) for x in list(P[p][0]) + list(P[p][1].flatten())] for p in parts}, "markers": []})
        for t, nm in self.markers:
            j = min(len(a["frames"]) - 1, int(round(t * FPS)))
            a["frames"][j]["markers"].append([nm, ""])
        os.makedirs(outdir, exist_ok=True)
        json.dump(a, open(os.path.join(outdir, a["name"] + ".json"), "w"))
        open(os.path.join(outdir, a["name"] + ".rbxmx"), "w").write(kfs.to_rbxmx(a))
        print("saved", a["name"], len(a["frames"]), "frames %.2fs" % self.end, "markers", [(round(t, 3), n) for t, n in self.markers])


def shots():
    draw = Clip("draw", "lb_standing_draw_arrow")  # f17~18 손이 활에 닿음(화살 걸기) → f30 끝까지 당김
    rec = Clip("rec", "lb_standing_aim_recoil")  # f5 → f6 시위 놓음, f6~10 손이 뒤로 따라감, f11~ 활 내림
    over = Clip("over", "lb_standing_aim_overdraw")  # 끝까지 당긴 채 버팀
    out = []
    # 1·2타: 손을 시위로 → 빠르게 당겨 → 놓음 → 따라감 → 활을 든 채 다음 화살 준비(공격 간격 0.42초 × 1.15배 안에 놓는 순간이 들어오게)
    for nm, pull in (("a_shot1", 0.20), ("a_shot2", 0.18)):
        s = Seq(nm)
        s.add(draw, 16, 30, pull, ease="in")  # 손을 시위에 걸고 당김(끝으로 갈수록 빨라짐)
        s.add(rec, 3, 5, 0.03)  # 끝까지 — 아주 잠깐
        s.mark("Hit")
        s.add(rec, 5, 10, 0.16, ease="out")  # 놓고 손이 뒤로 튐
        s.hold(0.22)
        out.append(s)
    # 3타: 깊게 끝까지 당겨 잠깐 버티고(겨눔) 놓음 — 놓은 뒤 몸이 더 크게 따라감
    s = Seq("a_shot3")
    s.add(draw, 14, 30, 0.26, ease="in")
    s.add(over, 0, 12, 0.10)
    s.blend_to(rec, 5, 0.03)
    s.mark("Hit")
    s.add(rec, 5, 11, 0.22, ease="out")
    s.hold(0.25)
    out.append(s)
    return out


def preview_shots(seqs, path):
    import matplotlib
    matplotlib.use("Agg")
    import matplotlib.pyplot as plt

    def world(P):
        rot = {}
        for p in ORDER:
            par = PARENT[p]
            R = P[p][1]
            rot[p] = R if par is None else rot[par] @ R
        return rot

    n = 9
    fig, axes = plt.subplots(len(seqs) * 2, n, figsize=(1.9 * n, 3.7 * len(seqs)), squeeze=False)
    for si, s in enumerate(seqs):
        for k in range(n):
            t = s.end * k / (n - 1)
            P = s.pose_at(t)
            pts, W = fk(P), world(P)
            g, up = pts["LeftGrip"], -W["LeftHand"][:, 2]
            for vi, proj in enumerate([lambda p: (p[0], p[1]), lambda p: (-p[2], p[1])]):
                ax = axes[si * 2 + vi][k]
                for a, b in BONES:
                    pa, pb = proj(pts[a]), proj(pts[b])
                    ax.plot([pa[0], pb[0]], [pa[1], pb[1]], color="#c0392b" if a.startswith("Right") else "#2c3e50", lw=1.6)
                b0, b1 = proj(g - up * 1.85), proj(g + up * 1.85)
                ax.plot([b0[0], b1[0]], [b0[1], b1[1]], color="green", lw=2)
                ax.set_xlim(-4, 4)
                ax.set_ylim(-3.2, 5)
                ax.set_aspect("equal")
                ax.set_xticks([])
                ax.set_yticks([])
                if vi == 0:
                    hit = any(abs(t - mt) < s.end / (n - 1) / 2 for mt, _ in s.markers)
                    ax.set_title("%s %.2f%s" % (s.name, t, " HIT" if hit else ""), fontsize=7, color="red" if hit else "black")
    plt.tight_layout()
    plt.savefig(path, dpi=70)
    plt.close()


if __name__ == "__main__":
    prev = len(sys.argv) > 1 and sys.argv[1] == "preview"
    seqs = shots()
    if prev:
        os.makedirs("/tmp/animprev", exist_ok=True)
        preview_shots(seqs, "/tmp/animprev/archer_shots.png")
        print("preview /tmp/animprev/archer_shots.png")
    else:
        refs = {}
        only = sys.argv[1:]
        for nm, src, pri, o in LOCO:
            if only and nm not in only:
                continue
            c = Clip(nm, src, loop=True, stride=o.get("stride"))
            mf, ms = straighten(c, o["fwd"], o["side"], o["hip"])
            c.save(OUT, priority=pri)
            refs[nm[2:]] = round(c.travel, 1)
            print("   %s 기울기 앞 %.0f→%d 옆 %.0f→%d" % (nm, mf, o["fwd"], ms, o["side"]))
        print("ref", refs)
        if only:
            sys.exit(0)
        for s in seqs:
            s.save(OUT, "", UPPER_PARTS, "Action")
            s.save(OUT, "_legs", LOWER_PARTS, "Action")
