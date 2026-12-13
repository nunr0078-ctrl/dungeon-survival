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

LOCO = [  # 이름, 원본, 우선순위
    ("a_idle", "lb_standing_idle_01", "Idle"),
    ("a_walk_f", "lb_standing_walk_forward", "Movement"),
    ("a_walk_b", "lb_standing_walk_back", "Movement"),
    ("a_walk_l", "lb_standing_walk_left", "Movement"),
    ("a_walk_r", "lb_standing_walk_right", "Movement"),
    ("a_run_f", "lb_standing_run_forward", "Movement"),
    ("a_run_b", "lb_standing_run_back", "Movement"),
    ("a_run_l", "lb_standing_run_left", "Movement"),
    ("a_run_r", "lb_standing_run_right", "Movement"),
]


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
        for nm, src, pri in LOCO:
            c = Clip(nm, src, loop=True)
            c.save(OUT, priority=pri)
            refs[nm[2:]] = round(c.travel, 1)
        print("ref", refs)
        for s in seqs:
            s.save(OUT, "", UPPER_PARTS, "Action")
            s.save(OUT, "_legs", LOWER_PARTS, "Action")
