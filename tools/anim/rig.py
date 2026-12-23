# 코드로 짜는 애니메이션 도구 (12-11 · 12-11 밤 2판: 채널별 키 · 다리 IK · 막대 인형 미리보기)
#   관절 키: 각도 (X, Y, Z) 도. 합성 순서 Ry·Rx·Rz (기울이기 Z → 숙이기 X → 돌리기 Y).
#   R15 부품 기준(캐릭터는 −Z 를 봄, +X 오른쪽, +Y 위):
#     몸통: X+ 뒤로 젖힘 / X− 숙임 · Y+ 왼쪽으로 틂 · Z+ 왼쪽으로 기울임
#     팔(내린 자세 기준): X+ 앞으로 듦 · Z+ 오른팔을 옆으로 벌림(왼팔은 Z−) · 벌린 뒤 Y+ 는 앞으로 쓸어 옴
#     팔꿈치: X+ 굽힘 · 손목: X− 무기 끝을 팔 방향으로 뻗음(X+ 뒤로 젖힘)
#   하체는 「조종점」으로 적는다(프레임마다 IK 로 풀어 발이 땅에 붙는다):
#     pelvis=(px,py,pz, rx,ry,rz)  골반 위치(서 있는 자리 기준)·각도
#     lfoot / rfoot=(dx,dy,dz, yaw,pitch)  발목 위치(서 있는 자리 기준)·발 방향(pitch− = 뒤꿈치 듦)
#     lair / rair=(w, x,y,z)  공중 비율 w(1 = 발이 골반을 따라다님)와 그때 엉덩이 기준 발목 위치
#   ease = 이 키로 「어떻게 도착하나」: lin · in(가속) · out(감속) · inout · back(지나쳤다 돌아옴) · hold(뚝)
import json, math, os, sys
import numpy as np

sys.path.insert(0, os.path.dirname(__file__))
import kfs

JOINT = {
    "root": "LowerTorso", "ut": "UpperTorso", "head": "Head",
    "ls": "LeftUpperArm", "le": "LeftLowerArm", "lw": "LeftHand",
    "rs": "RightUpperArm", "re": "RightLowerArm", "rw": "RightHand",
    "lh": "LeftUpperLeg", "lk": "LeftLowerLeg", "lf": "LeftFoot",
    "rh": "RightUpperLeg", "rk": "RightLowerLeg", "rf": "RightFoot",
}
CONTROLS = {"pelvis": 6, "lfoot": 5, "rfoot": 5, "lair": 4, "rair": 4}
CONTROL_DEFAULT = {"pelvis": (0, 0, 0, 0, 0, 0), "lfoot": (0, 0, 0, 0, 0), "rfoot": (0, 0, 0, 0, 0), "lair": (0, 0, -1.25, 0), "rair": (0, 0, -1.25, 0)}

# 뼈대 치수(12-11 스튜디오에서 잰 값을 좌우 같게 다듬음). 부모 관절 → 자식 관절(부모 기준)
PARENT = {
    "LowerTorso": None, "UpperTorso": "LowerTorso", "Head": "UpperTorso",
    "RightUpperArm": "UpperTorso", "RightLowerArm": "RightUpperArm", "RightHand": "RightLowerArm",
    "LeftUpperArm": "UpperTorso", "LeftLowerArm": "LeftUpperArm", "LeftHand": "LeftLowerArm",
    "RightUpperLeg": "LowerTorso", "RightLowerLeg": "RightUpperLeg", "RightFoot": "RightLowerLeg",
    "LeftUpperLeg": "LowerTorso", "LeftLowerLeg": "LeftUpperLeg", "LeftFoot": "LeftLowerLeg",
}
L1, L2, SOLE = 0.74, 0.833, 0.227
HIP_X = 0.35
OFFSET = {
    "LowerTorso": (0, -0.97, 0), "UpperTorso": (0, 0.36, 0), "Head": (0, 1.44, 0),
    "RightUpperArm": (0.72, 1.22, 0), "RightLowerArm": (0.34, -0.65, 0), "RightHand": (0, -0.68, 0),
    "LeftUpperArm": (-0.72, 1.22, 0), "LeftLowerArm": (-0.34, -0.65, 0), "LeftHand": (0, -0.68, 0),
    "RightUpperLeg": (HIP_X, 0, 0), "RightLowerLeg": (0, -L1, 0), "RightFoot": (0, -L2, 0),
    "LeftUpperLeg": (-HIP_X, 0, 0), "LeftLowerLeg": (0, -L1, 0), "LeftFoot": (0, -L2, 0),
}
ORDER = ["LowerTorso", "UpperTorso", "Head", "RightUpperArm", "RightLowerArm", "RightHand", "LeftUpperArm", "LeftLowerArm", "LeftHand",
         "RightUpperLeg", "RightLowerLeg", "RightFoot", "LeftUpperLeg", "LeftLowerLeg", "LeftFoot"]
REST_ANKLE_Y = OFFSET["LowerTorso"][1] - (L1 + L2 - 0.012)  # 살짝 굽힌 채 서 있음

def _rx(d):
    c, s = math.cos(math.radians(d)), math.sin(math.radians(d))
    return np.array([[1, 0, 0], [0, c, -s], [0, s, c]])
def _ry(d):
    c, s = math.cos(math.radians(d)), math.sin(math.radians(d))
    return np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]])
def _rz(d):
    c, s = math.cos(math.radians(d)), math.sin(math.radians(d))
    return np.array([[c, -s, 0], [s, c, 0], [0, 0, 1]])
def euler(x, y, z):
    return _ry(y) @ _rx(x) @ _rz(z)

def m2q(m):
    t = m[0, 0] + m[1, 1] + m[2, 2]
    if t > 0:
        s = math.sqrt(t + 1) * 2
        q = [0.25 * s, (m[2, 1] - m[1, 2]) / s, (m[0, 2] - m[2, 0]) / s, (m[1, 0] - m[0, 1]) / s]
    elif m[0, 0] > m[1, 1] and m[0, 0] > m[2, 2]:
        s = math.sqrt(1 + m[0, 0] - m[1, 1] - m[2, 2]) * 2
        q = [(m[2, 1] - m[1, 2]) / s, 0.25 * s, (m[0, 1] + m[1, 0]) / s, (m[0, 2] + m[2, 0]) / s]
    elif m[1, 1] > m[2, 2]:
        s = math.sqrt(1 + m[1, 1] - m[0, 0] - m[2, 2]) * 2
        q = [(m[0, 2] - m[2, 0]) / s, (m[0, 1] + m[1, 0]) / s, 0.25 * s, (m[1, 2] + m[2, 1]) / s]
    else:
        s = math.sqrt(1 + m[2, 2] - m[0, 0] - m[1, 1]) * 2
        q = [(m[1, 0] - m[0, 1]) / s, (m[0, 2] + m[2, 0]) / s, (m[1, 2] + m[2, 1]) / s, 0.25 * s]
    return np.array(q)

def q2m(q):
    w, x, y, z = q / np.linalg.norm(q)
    return np.array([
        [1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
        [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
        [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]])

def slerp(a, b, t):
    d = float(np.dot(a, b))
    if d < 0:
        b, d = -b, -d
    if d > 0.9995:
        return a + (b - a) * t
    th = math.acos(min(1, d))
    return (math.sin((1 - t) * th) * a + math.sin(t * th) * b) / math.sin(th)

def ease_fn(kind, p=2.2):
    if kind == "lin":
        return lambda t: t
    if kind == "in":
        return lambda t: t ** p
    if kind == "out":
        return lambda t: 1 - (1 - t) ** p
    if kind == "inout":
        return lambda t: 0.5 * (2 * t) ** p if t < 0.5 else 1 - 0.5 * (2 * (1 - t)) ** p
    if kind == "back":
        return lambda t: 1 + 2.2 * (t - 1) ** 3 + 1.2 * (t - 1) ** 2
    if kind == "hold":
        return lambda t: 0.0 if t < 1 else 1.0
    raise ValueError(kind)

def _norm(v):
    n = np.linalg.norm(v)
    return v / n if n > 1e-9 else v

def solve_legs(pel, feet, airs):
    """조종점 → LowerTorso·다리 관절 회전. pel 6, feet {-1: 5, 1: 5}, airs {-1: 4, 1: 4}"""
    J = np.array(OFFSET["LowerTorso"], float)
    P = J + np.array(pel[:3], float)
    Rp = euler(pel[3], pel[4], pel[5])
    out = {"LowerTorso": (np.array(pel[:3], float), Rp)}
    for side, name in ((-1, "Left"), (1, "Right")):
        foot, air = feet[side], airs[side]
        H = P + Rp @ np.array([side * HIP_X, 0, 0])
        Ag = np.array([side * HIP_X + foot[0], REST_ANKLE_Y + foot[1], foot[2]])
        Rg = _ry(foot[3]) @ _rx(foot[4])
        w = min(1.0, max(0.0, air[0]))
        Aa = H + Rp @ np.array(air[1:4], float)
        Ra = Rp @ _rx(-28)  # 공중에서는 발끝이 살짝 처짐
        A = Ag * (1 - w) + Aa * w
        Rfoot = q2m(slerp(m2q(Rg), m2q(Ra), w))
        d = Rp.T @ (A - H)
        dist = float(np.linalg.norm(d))
        dh = _norm(d) if dist > 1e-6 else np.array([0, -1.0, 0])
        dist = min(max(dist, 0.3), L1 + L2 - 0.004)
        yaw_mid = (foot[3] * 0.6 + pel[4] * 0.4) * (1 - w) + pel[4] * w
        pole = Rp.T @ (_ry(yaw_mid) @ np.array([side * 0.12, 0, -1.0]))
        X = np.cross(dh, pole)
        X = _norm(X) if np.linalg.norm(X) > 1e-6 else np.array([1.0, 0, 0])
        K = math.acos(max(-1, min(1, (L1 * L1 + L2 * L2 - dist * dist) / (2 * L1 * L2))))
        a = math.acos(max(-1, min(1, (L1 * L1 + dist * dist - L2 * L2) / (2 * L1 * dist))))
        t = dh * math.cos(a) + np.cross(X, dh) * math.sin(a)
        Yp = -t
        Zp = np.cross(X, Yp)
        Rt = np.column_stack([X, Yp, Zp])
        Rk = _rx(-math.degrees(math.pi - K))
        Rf = (Rp @ Rt @ Rk).T @ Rfoot
        out[name + "UpperLeg"] = (np.zeros(3), Rt)
        out[name + "LowerLeg"] = (np.zeros(3), Rk)
        out[name + "Foot"] = (np.zeros(3), Rf)
    return out

class Anim:
    def __init__(self, name, fps=30, loop=False, priority="Action"):
        self.name, self.fps, self.loop, self.priority = name, fps, loop, priority
        self.ch = {}        # 채널 → [(t, 값, ease)]  (값: 관절은 (pos, quat), 조종점은 숫자 배열)
        self.lag = {}       # 관절 → 늦게 따라오는 시간(초)
        self.markers = []
        self.end = 0.0

    def key(self, t, ease="inout", **j):
        """적은 채널만 그 시각에 키가 생긴다(안 적은 채널은 자기 앞뒤 키 사이를 그대로 이어 감)."""
        for k, v in j.items():
            if k in CONTROLS:
                assert len(v) == CONTROLS[k], (k, v)
                val = np.array(v, float)
            elif len(v) == 6:
                val = (np.array(v[:3], float), m2q(euler(*v[3:])))
            else:
                val = (np.zeros(3), m2q(euler(*v)))
            self.ch.setdefault(k, []).append((t, val, ease))
        self.end = max(self.end, t)
        return self

    def mark(self, t, name, value=""):
        self.markers.append((t, name, value))
        return self

    def _sample(self, name, t):
        ks = self.ch.get(name)
        if not ks:
            return None
        ctrl = name in CONTROLS
        if t <= ks[0][0]:
            return ks[0][1]
        for a, b in zip(ks, ks[1:]):
            if t <= b[0]:
                u = (t - a[0]) / max(b[0] - a[0], 1e-6)
                e = ease_fn(b[2])(u)
                if ctrl:
                    return a[1] + (b[1] - a[1]) * e
                return (a[1][0] + (b[1][0] - a[1][0]) * e, slerp(a[1][1], b[1][1], e))
        return ks[-1][1]

    def pose_at(self, t):
        """부품 이름 → (위치, 회전행렬)"""
        out = {}
        for j in self.ch:
            if j in CONTROLS:
                continue
            pos, q = self._sample(j, max(0.0, t - self.lag.get(j, 0)))
            out[JOINT[j]] = (pos, q2m(q))
        if any(c in self.ch for c in CONTROLS):
            c = {k: (self._sample(k, t) if k in self.ch else np.array(CONTROL_DEFAULT[k], float)) for k in CONTROLS}
            out.update(solve_legs(c["pelvis"], {-1: c["lfoot"], 1: c["rfoot"]}, {-1: c["lair"], 1: c["rair"]}))
        return out

    def bake(self):
        n = int(round(self.end * self.fps))
        frames = []
        for i in range(n + 1):
            t = i / self.fps
            poses = {p: [round(float(x), 5) for x in list(pos) + list(m.flatten())] for p, (pos, m) in self.pose_at(t).items()}
            frames.append({"t": round(t, 5), "poses": poses, "markers": []})
        for t, name, value in self.markers:
            frames[min(n, int(round(t * self.fps)))]["markers"].append([name, value])
        return {"name": self.name, "loop": self.loop, "priority": self.priority, "fps": self.fps, "frames": frames}

    def save(self, outdir):
        os.makedirs(outdir, exist_ok=True)
        a = self.bake()
        json.dump(a, open(os.path.join(outdir, self.name + ".json"), "w"))
        open(os.path.join(outdir, self.name + ".rbxmx"), "w").write(kfs.to_rbxmx(a))
        print("saved", self.name, len(a["frames"]), "frames", "%.2fs" % a["frames"][-1]["t"])
        return a

# ---------------------------------------------------------------- 온몸 조종(손·칼끝을 「어디에」로 적는다)
#   Body 는 조종점만 적는다. 좌표는 「몸 기준」: 골반이 도는 만큼만 같이 도는 틀(+X 오른쪽 · +Y 위 · −Z 앞). 기울어도 아래는 늘 땅.
#     pelvis · lfoot · rfoot · lair · rair   (위와 같음)
#     ut=(x,y,z)        윗몸 비틀기(골반 기준 각도)
#     look=(yaw,pitch)  머리가 보는 쪽(몸 기준, yaw+ 왼쪽 · pitch+ 위)
#     rhand=(x,y,z)     오른 손목 자리(오른 어깨 기준) · blade=(x,y,z) 칼날이 가리키는 쪽 · relbow=(x,y,z) 팔꿈치가 향하는 쪽
#     lhand · lelbow    왼손도 같음 · lgrip=(w,) 1 이면 왼손이 칼자루를 같이 쥔다
#   손은 어깨를 중심으로 호를 그리며 이어진다(방향은 구면 보간, 길이는 선형) → 휘두르는 궤적이 자연스럽다
ARM = {"R": dict(side=1, u0=np.array([0.34, -0.65, 0.0])), "L": dict(side=-1, u0=np.array([-0.34, -0.65, 0.0]))}
F0 = np.array([0, -0.68, 0.0])
REACH = 1.36
BODY_CH = {"pelvis": 6, "lfoot": 5, "rfoot": 5, "lair": 4, "rair": 4, "ut": 3, "look": 2,
           "rhand": 3, "blade": 3, "relbow": 3, "lhand": 3, "lelbow": 3, "lgrip": 1, "lblade": 3, "lup": 3, "rfree": 1, "sup": 3, "stilt": 1}
BODY_DEFAULT = dict(CONTROL_DEFAULT, ut=(0, 0, 0), look=(0, 0), rhand=(0.3, -1.25, -0.2), blade=(0, -0.15, -1),
                    relbow=(0.5, -0.8, 0.45), lhand=(-0.3, -1.25, -0.2), lelbow=(-0.5, -0.8, 0.45), lgrip=(0,), lblade=(0, -0.15, -1), lup=(0, 1, 0), rfree=(0,), sup=(0, 1, 0), stilt=(0,))
ARC = {"rhand", "lhand"}
UNIT = {"blade", "lblade", "lup", "sup"}
UPPER_PARTS = ["UpperTorso", "Head", "RightUpperArm", "RightLowerArm", "RightHand", "LeftUpperArm", "LeftLowerArm", "LeftHand"]
LOWER_PARTS = ["LowerTorso", "RightUpperLeg", "RightLowerLeg", "RightFoot", "LeftUpperLeg", "LeftLowerLeg", "LeftFoot"]

def _vslerp(a, b, e):
    la, lb = np.linalg.norm(a), np.linalg.norm(b)
    if la < 1e-6 or lb < 1e-6:
        return a + (b - a) * e
    ua, ub = a / la, b / lb
    d = float(np.clip(np.dot(ua, ub), -1, 1))
    th = math.acos(d)
    if th < 1e-4 or th > math.pi - 1e-3:
        u = _norm(ua + (ub - ua) * e)
    else:
        u = (math.sin((1 - e) * th) * ua + math.sin(e * th) * ub) / math.sin(th)
    return u * (la + (lb - la) * e)

def solve_arm(side, v, pole):
    """어깨 기준(윗몸 좌표) 손목 자리 v → 어깨 회전, 팔꿈치 각(도)"""
    u0 = ARM[side]["u0"]
    D = min(max(float(np.linalg.norm(v)), 0.42), REACH)
    c = (D * D - (u0 @ u0 + F0 @ F0)) / (2 * 0.65 * 0.68)
    th = math.acos(max(-1, min(1, c)))
    wl = u0 + _rx(math.degrees(th)) @ F0
    a1 = _norm(wl)
    a2 = _norm(u0 - (u0 @ a1) * a1)
    A = np.column_stack([a1, a2, np.cross(a1, a2)])
    b1 = _norm(v)
    pp = pole - (pole @ b1) * b1
    if np.linalg.norm(pp) < 1e-5:
        pp = np.array([0, -1.0, 0]) - b1[1] * -1 * b1
    b2 = _norm(pp)
    B = np.column_stack([b1, b2, np.cross(b1, b2)])
    return B @ A.T, math.degrees(th)

def hand_rot(R_fore, blade):
    """손의 앞(−Z)이 blade 를 가리키게. 손목 꺾임이 가장 자연스러운 쪽(아래팔의 X 축을 되도록 유지)."""
    Z = -_norm(blade)
    X = R_fore[:, 0] - (R_fore[:, 0] @ Z) * Z
    if np.linalg.norm(X) < 1e-4:
        X = R_fore[:, 1] - (R_fore[:, 1] @ Z) * Z
    X = _norm(X)
    return np.column_stack([X, np.cross(Z, X), Z])

class Body:
    def __init__(self, name, fps=30, loop=False, priority="Action", legs=True, full=False):
        """full=True: 상체·하체를 한 벌로(걷기·구르기처럼 온몸이 한 동작인 것). loop=True: 끝 = 처음으로 이어지는 반복 동작."""
        self.name, self.fps, self.loop, self.priority, self.legs, self.full = name, fps, loop, priority, legs, full
        self.ch = {}
        self.lag = {"blade": 0.012, "look": 0.02, "lblade": 0.012}
        self.staff_tilt = 0.0  # 12-18 저녁: GearVisual 지팡이 쥠(GripWeld C0)이 손 X 축으로 −60° 기울어 붙음(12-17) — 이 값을 주면 sup 가 「손 +Y」가 아니라 「진짜 지팡이 방향」이 되게 손을 돌림
        self.staff_hand = None  # 12-23: 지팡이 두 손일 때 왼손이 잡는 자리(쥔 점에서 진짜 지팡이 방향으로 몇 칸, + 머리 쪽 / − 자루 끝). None = 예전 방식(손 +Y 로 0.85 아래)
        self.auto_blade = False
        self.local = False  # True: 손·팔꿈치·칼날·머리 목표를 「윗몸 기준」으로 본다(구르기처럼 몸이 뒤집히는 동작)
        self.markers = []
        self.end = 0.0

    def key(self, t, ease="inout", **j):
        for k, v in j.items():
            assert k in BODY_CH and len(v) == BODY_CH[k], (k, v)
            self.ch.setdefault(k, []).append((t, np.array(v, float), ease))
        self.end = max(self.end, t)
        return self

    def mark(self, t, name, value=""):
        self.markers.append((t, name, value))
        return self

    def _sample(self, name, t):
        ks = self.ch.get(name)
        if not ks:
            return np.array(BODY_DEFAULT[name], float)
        lag = self.lag.get(name, 0)
        t = (t - lag) % self.end if (self.loop and self.end > 0 and lag) else max(0.0, t - lag)
        if t <= ks[0][0]:
            return ks[0][1]
        for a, b in zip(ks, ks[1:]):
            if t <= b[0]:
                e = ease_fn(b[2])((t - a[0]) / max(b[0] - a[0], 1e-6))
                if name in ARC or name in UNIT:
                    return _vslerp(a[1], b[1], e)
                return a[1] + (b[1] - a[1]) * e
        return ks[-1][1]

    def pose_at(self, t):
        c = {k: self._sample(k, t) for k in BODY_CH}
        out = solve_legs(c["pelvis"], {-1: c["lfoot"], 1: c["rfoot"]}, {-1: c["lair"], 1: c["rair"]})
        Rp = out["LowerTorso"][1]
        F = _ry(c["pelvis"][4])
        Rut = euler(*c["ut"])
        out["UpperTorso"] = (np.zeros(3), Rut)
        Rw = Rp @ Rut  # 윗몸의 실제 방향
        if self.local:
            F = Rw
        Rhead = F @ _ry(c["look"][0]) @ _rx(c["look"][1])
        out["Head"] = (np.zeros(3), Rw.T @ Rhead)
        grip = None
        tl = 0.0
        sh = {}
        for side, hand, elbow, bl in (("R", "rhand", "relbow", "blade"), ("L", "lhand", "lelbow", "lblade")):
            name = "Right" if side == "R" else "Left"
            v = F @ c[hand]
            S = Rw @ np.array(OFFSET[name + "UpperArm"], float)  # 어깨(허리 관절 기준, 몸 좌표)
            sh[side] = S
            if side == "L" and c["lgrip"][0] > 0 and grip is not None and "sup" in self.ch:  # 12-16 지팡이 두 손: 왼손은 자루를 따라 오른손 아래
                w = min(1.0, float(c["lgrip"][0]))
                target = sgrip - S
                v = _vslerp(v, target, w) if np.linalg.norm(target) > 1e-6 else v
            elif side == "L" and c["lgrip"][0] > 0 and grip is not None:
                w = min(1.0, float(c["lgrip"][0]))
                target = grip - S  # 오른손 바로 아래(자루 끝)
                v = _vslerp(v, target, w) if np.linalg.norm(target) > 1e-6 else v
            Rs, th = solve_arm(side, Rw.T @ v, Rw.T @ (F @ c[elbow]))
            Rfore = Rw @ Rs @ _rx(th)
            if side == "R" and "sup" in self.ch:  # 12-16 마법사 지팡이: 손 +Y(= 지팡이 머리 쪽, GearVisual 지팡이는 회전 없이 붙음)를 직접 정한다
                Yh = _norm(F @ c["sup"])
                Zh = -_norm(F @ c[bl])
                if self.auto_blade:  # 12-23 밤: 손목이 가장 덜 꺾이게 손바닥 쪽을 팔뚝에서 구한다(blade 는 팔뚝과 지팡이가 나란할 때만 거드는 값)
                    fd = -Rfore[:, 1]
                    Zh = -(fd - (fd @ Yh) * Yh) + 0.22 * (Zh - (Zh @ Yh) * Yh)
                Zh = Zh - (Zh @ Yh) * Yh
                Zh = _norm(Zh) if np.linalg.norm(Zh) > 1e-4 else _norm(np.cross(Yh, Rfore[:, 0]))
                Rh = np.column_stack([np.cross(Yh, Zh), Yh, Zh])
                tl = float(c["stilt"][0]) if "stilt" in self.ch else self.staff_tilt
                if tl:
                    Rh = Rh @ _rx(tl)  # 지팡이 틀(= 손 @ Rx(−tilt))이 위 Rh 가 되게
            elif side == "L" and "lup" in self.ch:  # 12-13 밤 궁수: 왼손 「위」를 직접 정한다(활이 늘 세로로 서게 — 팔 비틀림에 안 휘둘림)
                Zh = -_norm(F @ c[bl])
                Yh = F @ c["lup"]
                Yh = _norm(Yh - (Yh @ Zh) * Zh)
                Rh = np.column_stack([np.cross(Yh, Zh), Yh, Zh])
            else:
                Rh = hand_rot(Rfore, F @ c[bl]) if (side == "R" or "lblade" in self.ch) else Rfore
                # 12-16 rfree: 오른손이 팔뚝을 그대로 따라감(손목 안 꺾음) — 궁수 시위 손(blade 로 방향을 주면 손이 팔뚝 쪽으로 접혔다)
                if side == "R" and c["rfree"][0] > 0:
                    w = min(1.0, float(c["rfree"][0]))
                    Rh = Rfore if w >= 0.999 else Rh

            out[name + "UpperArm"] = (np.zeros(3), Rs)
            out[name + "LowerArm"] = (np.zeros(3), _rx(th))
            out[name + "Hand"] = (np.zeros(3), Rfore.T @ Rh)
            if side == "R":
                wrist = S + Rw @ Rs @ (ARM["R"]["u0"] + _rx(th) @ F0)
                g = wrist + Rh @ np.array([0, -0.285, 0])
                grip = g + (F @ _norm(c["blade"])) * -0.32 - Rh @ np.array([0, -0.285, 0])  # 왼 손목이 갈 자리(자루 끝 쪽)
                if self.staff_hand is not None:
                    sgrip = g + (Rh @ _rx(-tl))[:, 1] * self.staff_hand
                else:
                    sgrip = g - Rh @ np.array([0, 0.85, 0])  # 지팡이 두 손: 오른손 쥔 점에서 자루(손 +Y)를 따라 0.85 아래 = 왼 손목 자리
        return out

    def tracks(self):
        """상체 · 하체 두 벌로 굽는다."""
        n = int(round(self.end * self.fps))
        up = {"name": self.name, "loop": self.loop, "priority": self.priority, "fps": self.fps, "frames": []}
        lo = {"name": self.name + "_legs", "loop": self.loop, "priority": self.priority, "fps": self.fps, "frames": []}
        for i in range(n + 1):
            t = i / self.fps
            poses = self.pose_at(t)
            pack = lambda parts: {p: [round(float(x), 5) for x in list(poses[p][0]) + list(poses[p][1].flatten())] for p in parts}
            up["frames"].append({"t": round(t, 5), "poses": pack(UPPER_PARTS), "markers": []})
            lo["frames"].append({"t": round(t, 5), "poses": pack(LOWER_PARTS), "markers": []})
        for t, name, value in self.markers:
            up["frames"][min(n, int(round(t * self.fps)))]["markers"].append([name, value])
        if self.full:
            for fu, fl in zip(up["frames"], lo["frames"]):
                fu["poses"].update(fl["poses"])
            return [up]
        return [up, lo] if self.legs else [up]

    def save(self, outdir):
        os.makedirs(outdir, exist_ok=True)
        for a in self.tracks():
            json.dump(a, open(os.path.join(outdir, a["name"] + ".json"), "w"))
            open(os.path.join(outdir, a["name"] + ".rbxmx"), "w").write(kfs.to_rbxmx(a))
            print("saved", a["name"], len(a["frames"]), "frames", "%.2fs" % a["frames"][-1]["t"])

    def tip_log(self, times):
        """칼끝·손 자리 숫자(서 있는 자리 기준)"""
        for t in times:
            p = fk(self.pose_at(t))
            print("%.2f grip %s tip %s" % (t, np.round(p["RightGrip"], 2), np.round(p["BladeB"], 2)))

# ---------------------------------------------------------------- 미리보기(막대 인형)
def fk(poses, blade=(0.55, 3.45)):
    """부품 → (위치, 회전) 을 받아 관절 위치(서 있는 자리 기준)를 돌려준다."""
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
    pts = dict(pos)
    pts["HeadTop"] = pos["Head"] + rot["Head"] @ np.array([0, 1.1, 0])
    for s in ("Left", "Right"):
        hand = pos[s + "Hand"] + rot[s + "Hand"] @ np.array([0, -0.285, 0])
        pts[s + "Grip"] = hand
        pts[s + "Toe"] = pos[s + "Foot"] + rot[s + "Foot"] @ np.array([0, -SOLE, -0.45])
        pts[s + "Heel"] = pos[s + "Foot"] + rot[s + "Foot"] @ np.array([0, -SOLE, 0.2])
    fwd = rot["RightHand"] @ np.array([0, 0, -1.0])
    pts["BladeA"] = pts["RightGrip"] + fwd * blade[0]
    pts["BladeB"] = pts["RightGrip"] + fwd * blade[1]
    return pts

BONES = [("LowerTorso", "UpperTorso"), ("UpperTorso", "Head"), ("Head", "HeadTop"),
         ("RightUpperArm", "LeftUpperArm"), ("RightUpperLeg", "LeftUpperLeg"),
         ("RightUpperArm", "RightLowerArm"), ("RightLowerArm", "RightHand"), ("RightHand", "RightGrip"),
         ("LeftUpperArm", "LeftLowerArm"), ("LeftLowerArm", "LeftHand"), ("LeftHand", "LeftGrip"),
         ("RightUpperLeg", "RightLowerLeg"), ("RightLowerLeg", "RightFoot"), ("RightHeel", "RightToe"),
         ("LeftUpperLeg", "LeftLowerLeg"), ("LeftLowerLeg", "LeftFoot"), ("LeftHeel", "LeftToe")]

def preview(anims, times, path, sword=True, title=""):
    """anims: 같이 트는 Anim 들(상체 + 하체). 시점마다 뒤·옆·위에서 본 막대 인형을 그린다."""
    import matplotlib
    matplotlib.use("Agg")
    import matplotlib.pyplot as plt
    views = [("뒤에서", lambda p: (p[0], p[1])), ("옆에서(앞이 오른쪽)", lambda p: (-p[2], p[1])), ("위에서(앞이 위)", lambda p: (p[0], -p[2]))]
    n = len(times)
    fig, axes = plt.subplots(3, n, figsize=(2.3 * n, 7.4), squeeze=False)
    end = max(a.end for a in anims)
    trail = []
    for i in range(int(end * 60) + 1):
        poses = {}
        for a in anims:
            poses.update(a.pose_at(i / 60))
        trail.append(fk(poses)["BladeB"])
    for ci, t in enumerate(times):
        poses = {}
        for a in anims:
            poses.update(a.pose_at(t))
        pts = fk(poses)
        for ri, (vn, proj) in enumerate(views):
            ax = axes[ri][ci]
            if sword:
                tr = [proj(p) for p in trail[: int(t * 60) + 1]]
                if len(tr) > 1:
                    ax.plot([p[0] for p in tr], [p[1] for p in tr], color="#ffb347", lw=0.8, alpha=0.7)
            for a, b in BONES:
                right = a.startswith("Right") and b.startswith("Right")
                pa, pb = proj(pts[a]), proj(pts[b])
                ax.plot([pa[0], pb[0]], [pa[1], pb[1]], color="#c0392b" if right else "#2c3e50", lw=2.2 if right else 1.8, solid_capstyle="round")
            if sword:
                pa, pb = proj(pts["BladeA"]), proj(pts["BladeB"])
                g = proj(pts["RightGrip"])
                ax.plot([g[0], pb[0]], [g[1], pb[1]], color="#2980b9", lw=2.4)
            hx, hy = proj((pts["Head"] + pts["HeadTop"]) / 2)
            ax.add_patch(plt.Circle((hx, hy), 0.5, fill=False, color="#2c3e50", lw=1.4))
            if ri < 2:
                ax.axhline(REST_ANKLE_Y - SOLE, color="#999", lw=0.8)
                ax.set_ylim(-3.1, 5.2)
            else:
                ax.set_ylim(-3.2, 5.0)
            ax.set_xlim(-4.2, 4.2)
            ax.set_aspect("equal")
            ax.set_xticks([]); ax.set_yticks([])
            if ri == 0:
                ax.set_title("%.2fs" % t, fontsize=10)
    fig.suptitle(title or "+".join(a.name for a in anims), fontsize=11)
    fig.tight_layout()
    fig.savefig(path, dpi=70)
    plt.close(fig)
