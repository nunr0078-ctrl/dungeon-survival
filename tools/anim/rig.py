# 코드로 짜는 애니메이션 도구 (12-11) — 키 포즈(각도)를 적으면 부드럽게 이어 30fps 로 굽는다
#   각도 = (X, Y, Z) 도. 합성 순서 Ry·Rx·Rz (기울이기 Z → 숙이기 X → 돌리기 Y).
#   R15 부품 기준(캐릭터는 −Z 를 봄, +X 오른쪽, +Y 위):
#     몸통: X+ 뒤로 젖힘 / X− 숙임 · Y+ 왼쪽으로 틂 · Z+ 왼쪽으로 기울임
#     팔(내린 자세 기준): X+ 앞으로 듦 · Z+ 오른팔을 옆으로 벌림(왼팔은 Z−) · 벌린 뒤 Y+ 는 앞으로 쓸어 옴
#     팔꿈치: X+ 굽힘 · 손목: X− 무기 끝을 팔 방향으로 뻗음(X+ 뒤로 젖힘)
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

class Anim:
    def __init__(self, name, fps=30, loop=False, priority="Action"):
        self.name, self.fps, self.loop, self.priority = name, fps, loop, priority
        self.keys = []      # (t, {joint: (pos3, quat)}, ease)
        self.lag = {}       # 관절 → 늦게 따라오는 시간(초)
        self.markers = []   # (t, 이름, 값)
        self._cur = {}

    def key(self, t, ease="inout", **j):
        """j: 관절=(x,y,z) 또는 root=(px,py,pz, x,y,z). 안 적은 관절은 앞 키 값을 유지."""
        for k, v in j.items():
            if len(v) == 6:
                pos, ang = np.array(v[:3], float), v[3:]
            else:
                pos, ang = np.zeros(3), v
            self._cur[k] = (pos, m2q(euler(*ang)))
        self.keys.append((t, dict(self._cur), ease))
        return self

    def mark(self, t, name, value=""):
        self.markers.append((t, name, value))
        return self

    def _sample(self, joint, t):
        ks = [k for k in self.keys if joint in k[1]]
        if not ks:
            return None
        if t <= ks[0][0]:
            return ks[0][1][joint]
        for a, b in zip(ks, ks[1:]):
            if t <= b[0]:
                u = (t - a[0]) / max(b[0] - a[0], 1e-6)
                e = ease_fn(b[2])(u)
                pa, qa = a[1][joint]
                pb, qb = b[1][joint]
                return (pa + (pb - pa) * e, slerp(qa, qb, e))
        return ks[-1][1][joint]

    def bake(self):
        end = self.keys[-1][0]
        n = int(round(end * self.fps))
        joints = sorted({j for k in self.keys for j in k[1]})
        frames = []
        for i in range(n + 1):
            t = i / self.fps
            poses = {}
            for j in joints:
                pos, q = self._sample(j, max(0.0, t - self.lag.get(j, 0)))
                m = q2m(q)
                poses[JOINT[j]] = [round(float(x), 5) for x in list(pos) + list(m.flatten())]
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
