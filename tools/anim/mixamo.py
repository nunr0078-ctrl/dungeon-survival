# 믹사모 모션 캡처 → 로블록스 R15 동작 (12-11 밤, 사용자 결정: 「공통 동작은 블렌더로 신경 써서」)
#   1) 블렌더(사용자 컴퓨터)가 믹사모 FBX 를 열어 프레임마다 뼈의 「세계 회전」과 골반 위치를 JSON 으로 뽑는다
#      (Documents/DungeonAssets/anim/mixamo_json — 뽑는 스크립트는 tools/anim/blender_dump.py)
#   2) 여기서 그 JSON 을 R15 관절 회전으로 옮긴다: 뼈마다 「T자 자세에서 얼마나 돌았나」(델타)를 구해
#      R15 를 T자 자세로 세운 것에 같은 델타를 입힌다 → 팔 길이·몸 비율이 달라도 자세의 모양이 그대로 옮겨진다
#   3) rig/kfs 로 KeyframeSequence(.rbxmx) 저장
#   python3 tools/anim/mixamo.py [preview]
import json, math, os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(__file__))
import kfs
from rig import OFFSET, PARENT, ORDER, REST_ANKLE_Y, SOLE, UPPER_PARTS, LOWER_PARTS, fk, preview

GROUND = REST_ANKLE_Y - SOLE

SRC = "/mnt/user-data/uploads/DungeonAssets/anim/mixamo_json"
OUT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "anim")

# 블렌더 세계(Z 위, 캐릭터가 −Y 를 봄) → 로블록스(Y 위, −Z 를 봄)
CB = np.array([[-1, 0, 0], [0, 0, 1], [0, 1, 0]], float)

MAP = {  # R15 부품 ← 믹사모 뼈
    "LowerTorso": "Hips", "UpperTorso": "Spine2", "Head": "Head",
    "RightUpperArm": "RightArm", "RightLowerArm": "RightForeArm", "RightHand": "RightHand",
    "LeftUpperArm": "LeftArm", "LeftLowerArm": "LeftForeArm", "LeftHand": "LeftHand",
    "RightUpperLeg": "RightUpLeg", "RightLowerLeg": "RightLeg", "RightFoot": "RightFoot",
    "LeftUpperLeg": "LeftUpLeg", "LeftLowerLeg": "LeftLeg", "LeftFoot": "LeftFoot",
}

def _rz(d):
    c, s = math.cos(math.radians(d)), math.sin(math.radians(d))
    return np.array([[c, -s, 0], [s, c, 0], [0, 0, 1]])

# R15 를 T자로 세웠을 때 부품의 세계 회전(쉬는 자세 = 팔이 아래 → 팔만 옆으로 90° 들어 올림)
TPOSE = {p: np.eye(3) for p in MAP}
for p in ("RightUpperArm", "RightLowerArm", "RightHand"):
    TPOSE[p] = _rz(90)
for p in ("LeftUpperArm", "LeftLowerArm", "LeftHand"):
    TPOSE[p] = _rz(-90)

HIP_H = (OFFSET["LowerTorso"][1]) - (REST_ANKLE_Y - SOLE)  # R15 골반(다리 관절) 높이


def conv(m):
    return CB @ np.array(m, float).reshape(3, 3) @ CB.T


def ortho(R):
    u, _, vt = np.linalg.svd(R)
    return u @ vt


class Clip:
    """믹사모 JSON 하나 → 프레임마다 R15 자세. pose_at(t) 는 rig.Body 와 같은 꼴(미리보기·저장에 그대로 씀)."""

    def __init__(self, name, src, loop=False, keep_root=False, trim=None, speed=1.0, hand_fix=None, fade_in=None, stride=None):
        d = json.load(open(os.path.join(SRC, src + ".json")))
        self.name, self.loop, self.fps = name, loop, d["fps"]
        frames = d["frames"][trim[0]:trim[1]] if trim else d["frames"]
        rest = {b: conv(m) for b, m in d["rest"].items()}
        h0 = CB @ np.array(d["hipsRest"], float)
        k = HIP_H / max(h0[1], 1e-3)  # 몸 크기 비율
        hips = np.array([CB @ np.array(f["_hips"], float) for f in frames])
        n = len(frames)
        # 제자리로: 수평 이동은 처음 → 끝 직선만큼 뺀다(걷기·달리기는 한 주기에 앞으로 나간 만큼, 회피는 미끄러진 만큼)
        drift = np.zeros_like(hips)
        if not keep_root and n > 1:
            for i in range(n):
                drift[i, [0, 2]] = hips[0, [0, 2]] + (hips[-1, [0, 2]] - hips[0, [0, 2]]) * (i / (n - 1))
        self.poses = []
        for i, f in enumerate(frames):
            W = {}
            for p, b in MAP.items():
                D = conv(f[b]) @ rest[b].T  # T자 자세에서 얼마나 돌았나(세계)
                W[p] = ortho(D @ TPOSE[p])
            if stride:  # 보폭 늘리기(12-11 밤 3차): 다리·팔이 「이 클립 평균 자세」에서 벗어난 만큼을 배로 — 로블록스 기사 달리기는 허벅지가 148° 흔들리고 원본은 93°
                pass
            if hand_fix is not None:
                W["RightHand"] = W["RightHand"] @ hand_fix
            out = {}
            for p in ORDER:
                par = PARENT[p]
                R = W[p] if par is None else W[par].T @ W[p]
                out[p] = (np.zeros(3), R)
            off = hips[i] - drift[i] - h0 if not keep_root else hips[i] - h0
            if not keep_root:
                off[[0, 2]] = hips[i, [0, 2]] - drift[i, [0, 2]]
            out["LowerTorso"] = (off * k, out["LowerTorso"][1])
            self.poses.append(out)
        if stride:
            self._stride(stride)
        # 땅 뚫기 막기: 구르기처럼 몸이 눕는 동작은 R15(머리가 크고 팔다리가 짧음)에 옮기면 머리·어깨가 바닥 아래로 내려간다
        #   → 프레임마다 몸에서 가장 낮은 점을 찾아 바닥보다 낮으면 그만큼 골반을 올린다(낮추지는 않음)
        for P in self.poses:
            pts = fk(P)
            low = min(pts["HeadTop"][1] if False else (pts["Head"][1] + pts["HeadTop"][1]) / 2 - 0.55,
                      *(pts[k][1] for k in ("LeftToe", "RightToe", "LeftHeel", "RightHeel", "LeftGrip", "RightGrip", "LeftLowerLeg", "RightLowerLeg", "LeftLowerArm", "RightLowerArm", "UpperTorso", "LowerTorso")),
                      pts["UpperTorso"][1] - 0.5, pts["LowerTorso"][1] - 0.4)
            if low < GROUND:
                t, R = P["LowerTorso"]
                P["LowerTorso"] = (t + np.array([0, GROUND - low, 0]), R)
        self.dt = 1.0 / self.fps / speed
        self.end = (len(self.poses) - 1) * self.dt
        # 원래 이동 속도(칸/초): 게임에서 이동 속도에 맞춰 재생 속도를 정할 때 씀(발이 미끄러지지 않게)
        travel = hips[-1] - hips[0]
        self.travel = float(np.hypot(travel[0], travel[2]) * k / max(self.end, 1e-3))

    def _stride(self, k):
        """k = {부품: 배율}. 부품의 지역 회전을 클립 평균 회전 기준으로 배율만큼 키운다(골반 위아래 흔들림도 k['bob'])."""
        from scipy.spatial.transform import Rotation as Rot
        for part, f in k.items():
            if part == "bob":
                ys = np.array([P["LowerTorso"][0][1] for P in self.poses])
                m = ys.mean()
                for P in self.poses:
                    t, R = P["LowerTorso"]
                    P["LowerTorso"] = (np.array([t[0], m + (t[1] - m) * f, t[2]]), R)
                continue
            rs = Rot.from_matrix(np.array([P[part][1] for P in self.poses]))
            mean = rs.mean()
            for P in self.poses:
                d = (mean.inv() * Rot.from_matrix(P[part][1])).as_rotvec() * f
                P[part] = (P[part][0], (mean * Rot.from_rotvec(d)).as_matrix())

    def pose_at(self, t):
        i = min(len(self.poses) - 1, max(0, int(round(t / self.dt))))
        return self.poses[i]

    def save(self, outdir, priority="Movement", parts=None, markers=()):
        parts = parts or (UPPER_PARTS + LOWER_PARTS)
        a = {"name": self.name, "loop": self.loop, "priority": priority, "fps": 30, "frames": []}
        for i, P in enumerate(self.poses):
            t = round(i * self.dt, 5)
            a["frames"].append({"t": t, "poses": {p: [round(float(x), 5) for x in list(P[p][0]) + list(P[p][1].flatten())] for p in parts}, "markers": []})
        for t, nm, v in markers:
            j = min(len(a["frames"]) - 1, int(round(t / self.dt)))
            a["frames"][j]["markers"].append([nm, v])
        os.makedirs(outdir, exist_ok=True)
        json.dump(a, open(os.path.join(outdir, self.name + ".json"), "w"))
        open(os.path.join(outdir, self.name + ".rbxmx"), "w").write(kfs.to_rbxmx(a))
        print("saved", self.name, len(a["frames"]), "frames %.2fs" % self.end)


# 오른손이 칼을 쥐는 방향 맞춤(믹사모 손 → 우리 무기는 손의 −Z 가 칼날). 게임에서 보고 고침
HAND_FIX = None

CLIPS = [
    # 이름, 원본, 반복, 우선순위, 그 밖
    ("m_idle", "sword_and_shield_idle", True, "Idle", {}),
    ("m_walk_f", "sword_and_shield_walk", True, "Movement", {}),
    ("m_walk_b", "sword_and_shield_walk_2", True, "Movement", {}),
    ("m_walk_l", "sword_and_shield_strafe_2", True, "Movement", {}),
    ("m_walk_r", "sword_and_shield_strafe", True, "Movement", {}),
    ("m_run_f", "sword_and_shield_run", True, "Movement", {}),
    ("m_run_b", "sword_and_shield_run_2", True, "Movement", {}),
    ("m_run_l", "sword_and_shield_strafe_3", True, "Movement", {}),
    ("m_run_r", "sword_and_shield_strafe_4", True, "Movement", {}),
    ("m_dodge_f", "dodge_forward", False, "Action2", {"speed": 1.35}),  # 회피는 조금 빠르게(1초 → 0.7초)
    ("m_dodge_b", "dodge_backward", False, "Action2", {"speed": 1.6}),
    ("m_dodge_l", "dodge_left", False, "Action2", {"speed": 1.35}),
    ("m_dodge_r", "dodge_right", False, "Action2", {"speed": 1.35}),
    ("m_flinch", "sword_and_shield_impact", False, "Action", {"upper": True}),  # 맞음은 상체만(걸으면서도)
    # 12-11 밤 2차(사용자: 「회피 마음에 안 듦」「몸이 이동 방향을 봄」 → 진짜 구르기)
    ("m_sprint", "sprint", True, "Movement", {}),
    # 12-11 밤 3차: 칼방패 달리기(사용자가 더 낫다고 한 것)에 보폭만 키운 판 — 이동 속도 24 에 맞게(로블록스 기사 달리기처럼 크게)
    ("m_run_big", "sword_and_shield_run", True, "Movement", {"stride": {"RightUpperLeg": 1.35, "LeftUpperLeg": 1.35, "RightLowerLeg": 1.2, "LeftLowerLeg": 1.2, "LeftUpperArm": 1.2, "LowerTorso": 1.15, "bob": 1.3}}),  # 달리기(앞) — 칼방패 달리기보다 보폭이 커서 빠른 이동 속도에 덜 미끄러짐
    ("m_roll", "quick_roll", False, "Action2", {"trim": (4, 37), "speed": 1.75}),  # 앞구르기(웅크림 → 구름 → 일어나 달려 나감) 0.6초
    ("m_backstep", "dodge_backward", False, "Action2", {"trim": (2, 44), "speed": 2.4}),  # 제자리 회피(방향키 없음) — 뒤로 짧게 뛰어 물러남
]

if __name__ == "__main__":
    prev = len(sys.argv) > 1 and sys.argv[1] == "preview"
    names = sys.argv[2:] if prev else []
    for nm, src, loop, pri, o in CLIPS:
        if names and nm not in names:
            continue
        upper = o.pop("upper", False) if isinstance(o, dict) else False
        c = Clip(nm, src, loop=loop, hand_fix=HAND_FIX, **o)
        if prev:
            os.makedirs("/tmp/animprev", exist_ok=True)
            preview([c], [round(c.end * k / 8, 3) for k in range(8)], "/tmp/animprev/%s.png" % nm)
            print(nm, "%.2fs" % c.end, len(c.poses))
        else:
            c.save(OUT, priority=pri, parts=UPPER_PARTS if upper else None)
            print("   travel %.1f studs/s" % c.travel)
