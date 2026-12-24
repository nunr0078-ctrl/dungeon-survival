# 1층 천장 빛 줄기 (12-24 사용자 「천장 빛을 4번처럼」 = 시안 4 「벽 모서리 빛 줄기」) — 모양 계산
#   쓰는 법: python3 tools/crystal_vein.py <나올 json>  → 블렌더에서 tools/crystal_vein_blender.py 로 FBX·미리보기
#   한 벌 = 바위 판(Rock) + 틈 속 빛(Core) + 수정 조각(Shard). z=0 이 천장 면, 아래(-z)로 튀어나옴. 단위 = 스터드
#   정점 색: 로블록스가 부품 색에 곱한다 → 빛·수정은 부품 색만 바꾸면 통째로 붉어짐(계층군주 경보)
#   모양 다섯: Long(곧은 줄기 26) · Fork(갈래 28) · Short(13) · Star(갈림길용 34) · Edge(벽-천장 모서리용 24, 놓을 때 45도 돌림)
import json, math, random, sys

import numpy as np
from scipy.spatial import Voronoi
from shapely.geometry import LineString, MultiPolygon, Point, Polygon
from shapely.ops import unary_union
import mapbox_earcut as earcut


def zigzag(rng, a, b, step=2.3, amp=1.25):
    a, b = np.array(a, float), np.array(b, float)
    L = np.linalg.norm(b - a); n = max(3, int(round(L / step)))
    d = (b - a) / L; p = np.array([-d[1], d[0]])
    off, side = 0.0, rng.choice((-1, 1)); pts = []
    for i in range(n + 1):
        t = i / n
        if 0 < i < n:
            side = -side if rng.random() < 0.72 else side
            off = 0.35 * off + side * rng.uniform(0.35, 1.0) * amp
        else:
            off = 0
        pts.append(a + d * (L * t + (rng.uniform(-0.45, 0.45) if 0 < i < n else 0)) + p * off)
    return np.array(pts)


def resample(pts, s=0.55):
    seg = np.linalg.norm(np.diff(pts, axis=0), axis=1); cum = np.concatenate([[0], np.cumsum(seg)])
    n = max(2, int(cum[-1] / s)); ts = np.linspace(0, cum[-1], n + 1)
    return np.stack([np.interp(ts, cum, pts[:, k]) for k in (0, 1)], 1), ts / cum[-1]


class Mesh:
    def __init__(self): self.v, self.f, self.c = [], [], []

    def tri(self, a, b, c, ca, cb=None, cc=None):
        i = len(self.v); self.v += [a, b, c]; self.f.append((i, i + 1, i + 2)); self.c += [ca, cb or ca, cc or ca]

    def quad(self, a, b, c, d, ca, cb=None, cc=None, cd=None):
        cb, cc, cd = cb or ca, cc or ca, cd or ca
        self.tri(a, b, c, ca, cb, cc); self.tri(a, c, d, ca, cc, cd)


def mul(c, k): return tuple(max(0.0, min(1.0, x * k)) for x in c)
def mix(a, b, t): t = max(0.0, min(1.0, t)); return tuple(x + (y - x) * t for x, y in zip(a, b))


def polys(g):
    if g.is_empty: return []
    if isinstance(g, Polygon): return [g]
    return [p for p in getattr(g, "geoms", []) if isinstance(p, Polygon)]


def offset_ring(r, d):
    # 꼭짓점마다 안쪽으로 d 만큼(꼭짓점 수가 그대로라 옆면을 그대로 이을 수 있음)
    n = len(r); out = []
    for i in range(n):
        p, q, s = r[i - 1], r[i], r[(i + 1) % n]
        e1, e2 = q - p, s - q
        e1 /= np.linalg.norm(e1) + 1e-9; e2 /= np.linalg.norm(e2) + 1e-9
        n1, n2 = np.array([-e1[1], e1[0]]), np.array([-e2[1], e2[0]])
        b = n1 + n2; l = np.linalg.norm(b)
        b = n1 if l < 0.2 else b / l
        k = min(2.0, 1 / max(0.35, float(b @ n1)))
        out.append(q + b * d * k)
    return np.array(out)


# 줄기 하나 = (점들, 굵기 곡선). 굵기 = 틈의 반폭
def vein(name, branches, seed, reach=5.0, plate=2.5, hang=2.0, shard=1.0):
    rng = random.Random(seed); nr = np.random.default_rng(seed)
    lines = []  # (점, 반폭)
    for (a, b, w0, w1, wm) in branches:
        pts, t = resample(zigzag(rng, a, b))
        jit = np.convolve(nr.uniform(0.7, 1.3, len(t) + 4), np.ones(5) / 5, "valid")
        w = (w0 + (w1 - w0) * t + wm * np.sin(np.pi * np.clip(t, 0, 1)) ** 0.8) * jit
        lines.append((pts, np.maximum(w, 0.05)))
    crack = unary_union([Point(*p).buffer(w, 6) for pts, ws in lines for p, w in zip(pts, ws)] +
                        [LineString([pts[i], pts[i + 1]]).buffer(min(ws[i], ws[i + 1]), 4) for pts, ws in lines for i in range(len(pts) - 1)]).simplify(0.12)
    # 바깥 테두리: 줄기에서 reach 만큼, 들쭉날쭉
    halo = unary_union([Point(*p).buffer(reach * (0.62 + 0.5 * nr.random()) * (0.5 + 0.5 * min(1, w / 0.6)), 5) for pts, ws in lines for p, w in list(zip(pts, ws))[::4]]).simplify(0.8)
    x0, y0, x1, y1 = halo.bounds
    # 씨앗: 틈 가까이는 잘게, 멀수록 크게
    seeds = []
    for _ in range(9000):
        p = (rng.uniform(x0 - 3, x1 + 3), rng.uniform(y0 - 3, y1 + 3)); d = crack.distance(Point(*p))
        r = plate * (0.55 + 0.15 * min(d, 5)) * rng.choice((0.72, 1.0, 1.0, 1.45))  # 크고 작은 판이 섞이게(고르면 비늘처럼 보임)
        if all((p[0] - q[0]) ** 2 + (p[1] - q[1]) ** 2 > max(r, q[2]) ** 2 * 0.86 for q in seeds): seeds.append((*p, r))
    vor = Voronoi(np.array(seeds)[:, :2]); rock = Mesh()
    VIO = (0.80, 0.66, 1.0)
    for pi, ri in enumerate(vor.point_region):
        reg = vor.regions[ri]
        if not reg or -1 in reg: continue
        cell = Polygon(vor.vertices[reg]).intersection(halo).difference(crack)
        for pg in polys(cell):
            pg = pg.buffer(-0.13, join_style=2).simplify(0.22)
            for q in polys(pg):
                if q.area < 0.55: continue
                r = np.array(Polygon(q.exterior).exterior.coords)[:-1]
                keep = [r[0]]
                for p in r[1:]:
                    if np.linalg.norm(p - keep[-1]) > 0.45: keep.append(p)
                if len(keep) > 3 and np.linalg.norm(keep[0] - keep[-1]) < 0.45: keep.pop()
                r = np.array(keep)
                if len(r) < 3: continue
                if np.sum(r[:, 0] * np.roll(r[:, 1], -1) - np.roll(r[:, 0], -1) * r[:, 1]) < 0: r = r[::-1]
                c = r.mean(0); d = crack.distance(Point(*c)); edge = halo.exterior.distance(Point(*c)) if isinstance(halo, Polygon) else 1
                near = max(0.0, 1 - d / reach)
                if edge < 2.4 and d > 1.6 and rng.random() < 0.38: continue  # 바깥쪽은 듬성듬성 → 천장 바위로 스며듦
                h = hang * (0.30 + 0.75 * near ** 0.7) * rng.uniform(0.62, 1.3) * min(1, 0.25 + edge / 3.4)
                tilt = np.array([rng.uniform(-0.13, 0.13), rng.uniform(-0.13, 0.13)])
                bev = min(0.34, 0.16 * math.sqrt(q.area))
                top = offset_ring(r, bev)
                if Polygon(top).area < 0.2 or not Polygon(top).is_valid: top = r * 0.75 + c * 0.25
                base = rng.uniform(0.52, 0.74); tone = mix((base, base, base), (base * 1.04, base * 0.97, base * 0.92), rng.random())
                def z(p, dz=0): return -max(0.25, h + float(tilt @ (p - c)) - dz)
                def tint(p, col, k=1.0):
                    dd = crack.distance(Point(*p)); return mix(col, mul(VIO, 0.95), k * max(0, 1 - dd / 1.5) ** 1.6 * 0.85)
                n = len(r)
                for i in range(n):
                    j = (i + 1) % n
                    A, B = (r[i][0], r[i][1], 1.0), (r[j][0], r[j][1], 1.0)
                    C, D = (r[j][0], r[j][1], z(r[j], bev * 0.9)), (r[i][0], r[i][1], z(r[i], bev * 0.9))
                    lo = mul(tone, 0.42)
                    rock.quad(A, B, C, D, tint(r[i], lo), tint(r[j], lo), tint(r[j], mul(tone, 0.72)), tint(r[i], mul(tone, 0.72)))
                    E, F = (top[j][0], top[j][1], z(top[j])), (top[i][0], top[i][1], z(top[i]))
                    hi = mul(tone, 1.32)
                    rock.quad(D, C, E, F, tint(r[i], hi, 0.7), tint(r[j], hi, 0.7), tint(top[j], hi, 0.5), tint(top[i], hi, 0.5))
                tris = earcut.triangulate_float64(top.astype(np.float64), np.array([n], dtype=np.uint32)).reshape(-1, 3)
                for a, b, cc in tris:
                    P = [top[a], top[b], top[cc]]
                    if (P[1][0] - P[0][0]) * (P[2][1] - P[0][1]) - (P[1][1] - P[0][1]) * (P[2][0] - P[0][0]) < 0: P = [P[0], P[2], P[1]]
                    P = P[::-1]  # 아래를 보게
                    rock.tri(*[(p[0], p[1], z(p)) for p in P], *[tint(p, tone, 0.35) for p in P])
    # 틈 속 빛: 가운데가 밝고 가장자리가 짙은 띠
    core = Mesh(); MID, RIM = (0.97, 0.92, 1.0), (0.60, 0.44, 0.98)
    for pts, ws in lines:
        n = len(pts); T = np.gradient(pts, axis=0); T /= np.linalg.norm(T, axis=1)[:, None]; N = np.stack([-T[:, 1], T[:, 0]], 1)
        L = pts + N * (ws[:, None] + 0.22); R = pts - N * (ws[:, None] + 0.22)
        zc = -0.5 - 1.15 * np.clip(ws, 0, 1.3) - nr.uniform(0, 0.35, n)  # 가운데가 아래로 불룩 → 비스듬히 봐도 빛 줄기가 보임
        for i in range(n - 1):
            a, b = [(pts[k][0], pts[k][1], zc[k]) for k in (i, i + 1)]
            k0, k1 = min(1, 0.35 + ws[i]), min(1, 0.35 + ws[i + 1])
            m0, m1 = mix(RIM, MID, k0), mix(RIM, MID, k1)
            la, lb = [(L[k][0], L[k][1], -0.12) for k in (i, i + 1)]; ra, rb = [(R[k][0], R[k][1], -0.12) for k in (i, i + 1)]
            core.quad(la, a, b, lb, RIM, m0, m1, RIM); core.quad(a, ra, rb, b, m0, RIM, RIM, m1)
    # 수정 조각: 틈을 따라, 아래로 늘어지되 바깥으로 벌어짐
    sh = Mesh(); BASE, BODY, TIP = (0.44, 0.29, 0.84), (0.70, 0.58, 1.0), (0.98, 0.94, 1.0)
    def crystal(p, ax, ln, rad, tone):
        ax = ax / np.linalg.norm(ax); u = np.cross(ax, [0.31, 0.77, 0.55]); u /= np.linalg.norm(u); v = np.cross(ax, u)
        k = rng.choice((5, 6, 6)); ph = rng.random() * 6.28; sq = rng.uniform(0.75, 1)
        ring = [(math.cos(ph + 2 * math.pi * i / k) * rad, math.sin(ph + 2 * math.pi * i / k) * rad * sq) for i in range(k)]
        neck = ln * rng.uniform(0.62, 0.78); off = (rng.uniform(-0.35, 0.35) * rad, rng.uniform(-0.35, 0.35) * rad)
        at = lambda q, h, s=1.0: tuple(p + ax * h + u * q[0] * s + v * q[1] * s)
        tip = tuple(p + ax * ln + u * off[0] + v * off[1])
        for i in range(k):
            j = (i + 1) % k; f = tone * rng.uniform(0.68, 1.16)
            sh.quad(at(ring[i], 0, 0.8), at(ring[j], 0, 0.8), at(ring[j], neck), at(ring[i], neck), mul(BASE, f), mul(BASE, f), mul(BODY, f), mul(BODY, f))
            g = tone * rng.uniform(0.8, 1.2); sh.tri(at(ring[i], neck), at(ring[j], neck), tip, mul(BODY, g * 1.05), mul(BODY, g * 1.05), mul(TIP, g))
    for pts, ws in lines:
        seglen = 0.55; n = len(pts); T = np.gradient(pts, axis=0); T /= np.linalg.norm(T, axis=1)[:, None]
        for i in range(1, n - 1):
            w = ws[i]
            for _ in range((1 if rng.random() < 0.8 else 0) + (1 if w > 0.6 and rng.random() < 0.65 else 0) + (1 if w > 1.0 and rng.random() < 0.6 else 0)):
                N = np.array([-T[i][1], T[i][0]]); s = rng.uniform(-0.95, 0.95)
                big = rng.random() ** 2.2; ln = shard * (0.8 + 1.75 * big) * (0.45 + 0.75 * min(1, w)); rad = (0.22 + 0.36 * big) * (0.6 + 0.5 * min(1, w)) * shard ** 0.5
                p = np.array([*(pts[i] + N * s * (w * 0.85 + 0.12)), -0.35 - 0.5 * min(1.2, w) * (1 - abs(s))])
                ax = np.array([*(N * s * rng.uniform(0.2, 0.95) + T[i] * rng.uniform(-0.45, 0.45)), -1.0])
                crystal(p, ax, ln, rad, rng.uniform(0.86, 1.1))
    return {"name": name, "Rock": rock.__dict__, "Core": core.__dict__, "Shard": sh.__dict__}


SETS = [
    vein("Long", [((-13, 0), (13, 0), 0.12, 0.1, 0.95), ((-3, 0.6), (1.5, 6.5), 0.5, 0.05, 0.1), ((5, -0.6), (9, -5.2), 0.4, 0.05, 0.1)], 11),
    vein("Fork", [((-14, -1), (2, 0), 0.1, 1.05, 0.55), ((2, 0), (13, 6.5), 0.95, 0.08, 0.15), ((2, 0), (12.5, -7), 0.9, 0.08, 0.15), ((-6, -0.5), (-9.5, 5.5), 0.45, 0.05, 0.1)], 23),
    vein("Short", [((-6.5, 0), (6.5, 0), 0.08, 0.08, 0.72), ((0.5, 0), (3, 4), 0.35, 0.05, 0.05)], 5, reach=3.8, plate=2.1, hang=1.5, shard=0.8),
    vein("Star", [((0, 0), (17, 2), 1.25, 0.08, 0.35), ((0, 0), (-16, -3), 1.25, 0.08, 0.35), ((0, 0), (3, -15), 1.15, 0.08, 0.3), ((0, 0), (-4, 15.5), 1.15, 0.08, 0.3), ((8, 1), (13, 8), 0.5, 0.05, 0.1), ((-7, -1.5), (-12, 5), 0.5, 0.05, 0.1)], 42, reach=6.0, plate=2.9, hang=2.8, shard=1.45),
    vein("Edge", [((-12, 0), (12, 0), 0.1, 0.12, 0.85), ((4, 0), (7, 3.4), 0.35, 0.05, 0.05), ((-5, 0), (-8.5, -3.2), 0.35, 0.05, 0.05)], 77, reach=3.6, plate=2.2, hang=2.3),
]
if __name__ == "__main__":
    json.dump(SETS, open(sys.argv[1], "w"), default=lambda o: float(o))
    for s in SETS: print(s["name"], {k: len(s[k]["f"]) for k in ("Rock", "Core", "Shard")})
