# 직접 만든 소품에 트리포 모형처럼 「그림 한 장」을 구워 입히는 도구: 돌 금 · 나뭇결 · 껍질 골 · 녹 · 천 얼룩 · 이끼 · 흙때 · 닳은 모서리 · 구석 그늘까지 그려 넣는다
#   install(globals()) → 이후 만드는 소품이 조각마다 결 방향을 기억 / bake(p, 컬렉션) → [몸통(그림 붙음), 빛나는 부분 …]
import ctypes, math, os, subprocess
import bpy, bmesh, cv2
import numpy as np
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__)); SO = "/tmp/libpaint.so"
if not os.path.exists(SO) or os.path.getmtime(SO) < os.path.getmtime(HERE + "/paint.c"): subprocess.check_call(["gcc", "-O3", "-march=native", "-ffast-math", "-fopenmp", "-shared", "-fPIC", "-o", SO, HERE + "/paint.c", "-lm"])
L = ctypes.CDLL(SO); F = np.float32; TAU = math.tau
ptr = lambda a: a.ctypes.data_as(ctypes.c_void_p)
def sc3(s): return np.array([s] * 3 if np.isscalar(s) else s, F)
def fbm(p, s=1, o=4, seed=0, gain=.5, ridged=0): p = np.ascontiguousarray(p, F); r = np.empty(len(p), F); s = sc3(s); L.fbm(len(p), ptr(p), ptr(s), o, ctypes.c_float(gain), seed, ridged, ptr(r)); return r
def worley(p, s=1, jit=1.0, seed=0): p = np.ascontiguousarray(p, F); n = len(p); a, b, i, v = np.empty(n, F), np.empty(n, F), np.empty(n, F), np.empty((n, 3), F); s = sc3(s); L.worley(n, ptr(p), ptr(s), ctypes.c_float(jit), seed, ptr(a), ptr(b), ptr(i), ptr(v)); return a, b, i, v
def ss(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def mx(a, b, t): return a + (b - a) * (t[:, None] if a.ndim == 2 and np.ndim(t) == 1 else t)
def dirs(i, k=0): a = i * 97.3 + k; z = np.cos(i * 53.7 + k); r = np.sqrt(np.maximum(0, 1 - z * z)); return np.stack([np.cos(a) * r, np.sin(a) * r, z], 1).astype(F)
def rgb(*c): return np.array(c, F) / 255


# ── 조각마다 결 방향 기억하기 ──
def _frames(P):
    out, a0, n = [], None, len(P)
    for i in range(n):
        t = (P[min(i + 1, n - 1)] - P[max(i - 1, 0)]).normalized(); a = (a0 - t * a0.dot(t)) if a0 else t.cross(Vector((.13, .31, .94)))
        if a.length < .05: a = t.cross(Vector((1, 0, 0)))
        a.normalize(); a0 = a; out.append((t, a, t.cross(a)))
    return out


def _grain(s, vs):
    n = len(vs); X = np.array([v[:] for v in vs], F).reshape(-1, 3); path, loc, kind = s.__dict__.get("_path"), s.__dict__.get("_loc"), s.__dict__.get("_kind")
    if path and len(path) > 1 and n >= 3 * len(path) and n % len(path) == 0:
        P = path; k = n // len(P); fr = _frames(P); A = [0.0]
        for a, b in zip(P, P[1:]): A.append(A[-1] + (b - a).length)
        q = np.repeat(np.array([p[:] for p in P], F), k, 0); d = X - q; a = np.repeat(np.array([f[1][:] for f in fr], F), k, 0); b = np.repeat(np.array([f[2][:] for f in fr], F), k, 0); g = np.stack([np.repeat(np.array(A, F), k), (d * a).sum(1), (d * b).sum(1)], 1); R = float(np.sqrt((g[:, 1:] ** 2).sum(1)).mean())
        return dict(g=g, kind=kind or "tube", R=max(R, .02), dim=(A[-1], 2 * R, 2 * R), ax=tuple((P[-1] - P[0]).normalized()))
    if loc is not None and len(loc[0]) == n:
        Y, m = loc; e = Y.max(0) - Y.min(0); o = np.argsort(-e); g = Y[:, o] - (Y.max(0) + Y.min(0))[o] / 2; ax = [0, 0, 0]; ax[o[0]] = 1; sc = m.to_scale(); ax = (m.to_3x3() @ Vector(ax)).normalized(); return dict(g=g * sc[0], kind="box", R=float(e[o[1]]) / 2, dim=tuple(float(x) for x in e[o]), ax=tuple(ax))
    c = X.mean(0); w, v = np.linalg.eigh(np.cov((X - c).T) + np.eye(3) * 1e-9) if n > 2 else (None, np.eye(3)); v = v[:, ::-1]; g = (X - c) @ v; e = np.ptp(g, axis=0) if n else np.zeros(3); g = g - (g.max(0) + g.min(0)) / 2
    return dict(g=g.astype(F), kind=kind or "free", R=float(e[1]) / 2 + .01, dim=tuple(float(x) for x in e), ax=tuple(float(x) for x in v[:, 0]))


def install(G):
    Prop = G["Prop"]; raw0, bm0, tube0 = Prop.raw, Prop.bm, Prop.tube
    def raw(s, mat, vs, fs, cs, smooth=False):
        d = s.d.get(mat); v0, f0 = (len(d["v"]), len(d["f"])) if d else (0, 0); vs = [Vector(v) for v in vs]; g = _grain(s, vs); raw0(s, mat, vs, fs, cs, smooth); d = s.d[mat]; s.__dict__.setdefault("pc", []).append(dict(g, mat=mat, v=(v0, len(d["v"])), f=(f0, len(d["f"])), rnd=(len(s.pc) * .61803 + .137) % 1))
    def bm(s, mat, b, m, *a, **k):
        b.verts.index_update(); s._loc = (np.array([v.co[:] for v in b.verts], F).reshape(-1, 3), m)
        try: bm0(s, mat, b, m, *a, **k)
        finally: s._loc = None
    def path(fn, get, kind):
        def f(p, *a, **k):
            o = (p.__dict__.get("_path"), p.__dict__.get("_kind")); p._path, p._kind = get(*a, **k), kind
            try: return fn(p, *a, **k)
            finally: p._path, p._kind = o
        return f
    def kinded(fn, kind):
        def f(p, *a, **k):
            o = p.__dict__.get("_kind"); p._kind = kind
            try: return fn(p, *a, **k)
            finally: p._kind = o
        return f
    Prop.raw, Prop.bm = raw, bm; from mathutils import Matrix; I = Matrix()
    Prop.tube = path(tube0, lambda pts, rad, m=I, *a, **k: [m @ Vector(q) for q in pts], "tube"); Prop.cloth = kinded(Prop.cloth, "sheet"); Prop.lathe = kinded(Prop.lathe, "lathe")
    if "bark" in G: G["bark"] = path(G["bark"], lambda pts, *a, **k: [Vector(q) for q in pts], "bark")
    if "gnarl" in G: rs = G["resample"]; G["gnarl"] = path(G["gnarl"], lambda pts, rad, sides=12, col=None, twist=.2, knot=.13, slits=(), lobes=.3, step=1.35, *a, **k: rs(pts, rad, step)[0], "bark")
    for n in ("leaf", "pad", "moss_on"): n in G and G.__setitem__(n, kinded(G[n], n))


def pack_strands(strands):  # [(점들, 굵기들, 색), …] → 계산용 배열
    seg, s0, fa, sid = [], [], [], []
    for k, st in enumerate(strands):
        P = [Vector(q) for q in st[0]]; fr = _frames(P); a = 0.0
        for i in range(len(P) - 1): seg.append([*P[i], *P[i + 1], st[1][i], st[1][i + 1]]); s0.append(a); fa.append([*fr[i][1], *fr[i + 1][1]]); sid.append(k); a += (P[i + 1] - P[i]).length
    return dict(seg=np.array(seg, F), s0=np.array(s0, F), fa=np.array(fa, F), sid=np.array(sid, np.int32), raw=strands)


def grain_of(P, st): P = np.ascontiguousarray(P, F); n = len(P); g, R, i, gp = np.empty((n, 3), F), np.empty(n, F), np.empty(n, np.int32), np.empty(n, F); L.strandG(n, ptr(P), len(st["seg"]), ptr(st["seg"]), ptr(st["s0"]), ptr(st["fa"]), ptr(st["sid"]), ptr(g), ptr(R), ptr(i), ptr(gp)); return g, R, i, gp


def sculpt(p, strands=(), prims=(), h=.3, k=.45, tris=3000, mat="Wood", col=(108, 94, 92), ridge=.10, bump=0.0, bf=.5, zcut=-.5, kind=None, mod=None, holes=()):
    """가닥(길·굵기)과 덩이(타원구·둥근 상자·원통)를 녹여 붙여 한 겉면으로 빚고 면 수를 줄임. prims = (모양 0~3, 놓을 행렬, 반지름들, 둥글림, 더하기0·파내기1·겹침2, 녹는 폭)"""
    from skimage.measure import marching_cubes
    st = pack_strands(strands) if strands else None; lo, hi = np.full(3, 1e9), np.full(3, -1e9)
    if st: e = st["seg"]; r = e[:, 6:].max(1)[:, None]; lo = np.minimum(lo, np.minimum(e[:, :3], e[:, 3:6]) - r).min(0) if len(e) else lo; hi = np.maximum(np.maximum(e[:, :3], e[:, 3:6]) + r, -1e9).max(0)
    for q in prims:
        if q[4] == 0: M = np.array(q[1]); c = M[:3, 3]; ex = np.abs(M[:3, :3]) @ np.array(q[2], float); lo = np.minimum(lo, c - ex); hi = np.maximum(hi, c + ex)
    lo[2] = lo[2] if zcut is None else max(lo[2], zcut - h); pad = k + h * 3; lo = lo - pad; hi = hi + pad; n = np.ceil((hi - lo) / h).astype(int) + 1; D = np.full(n[::-1], 1e3, F); g = np.array(lo, F); a3 = (int(n[0]), int(n[1]), int(n[2]), ptr(g), ctypes.c_float(h)); band = max(k * 1.2, h * 3)
    if st:
        for i in range(len(strands)): s = np.ascontiguousarray(st["seg"][st["sid"] == i]); L.strand(*a3, len(s), ptr(s), ctypes.c_float(band), ctypes.c_float(k), ptr(D))
    for q in prims: M = np.array(Matrix_inv(q[1]), F)[:3].copy(); r = np.array(q[2], F); L.prim(*a3, q[0], ptr(M), ptr(r), ctypes.c_float(q[3]), q[4], ctypes.c_float(q[5] if len(q) > 5 else k), ptr(D))
    for hp, hr in holes: D2 = np.full(n[::-1], 1e3, F); e = pack_strands([(hp, hr)])["seg"]; e = np.ascontiguousarray(e); L.strand(*a3, len(e), ptr(e), ctypes.c_float(band * 3), ctypes.c_float(0), ptr(D2)); D = np.maximum(D, -D2)
    if mod: Zg, Yg, Xg = np.meshgrid(*(g[a] + np.arange(n[a], dtype=F) * h for a in (2, 1, 0)), indexing="ij"); D = mod(D, Xg, Yg, Zg).astype(F)
    v, f, _, _ = marching_cubes(np.minimum(D, 50), 0.0); X = (v[:, ::-1] * h + lo).astype(F); f = f[:, ::-1] if False else f
    if ridge and st:
        gr, R, idn, gp = grain_of(X, st); rho = np.sqrt((gr[:, 1:] ** 2).sum(1)) + 1e-5; sp = np.clip(.62 * R ** .62, .12, 1.4); u = gr[:, 1:] / rho[:, None] * R[:, None] / sp[:, None]; q = np.stack([gr[:, 0] / (8 * sp) + idn * 7.7, u[:, 0], u[:, 1]], 1); rd = fbm(q, (1, .8, .8), 2, 74, .45, 1); amp = ridge * R * (1.0 - 1.9 * ss(.45, .95, rd)) + .10 * R * fbm(q, (.7, .35, .35), 2, 12)
    else: amp = np.zeros(len(X), F)
    if bump: amp = amp + bump * fbm(X, bf, 3, 15)
    fn = np.cross(X[f[:, 1]] - X[f[:, 0]], X[f[:, 2]] - X[f[:, 0]]); vn = np.zeros_like(X); [np.add.at(vn, f[:, i], fn) for i in range(3)]; vn /= np.linalg.norm(vn, axis=1, keepdims=True) + 1e-9
    vol = float((X[f[:, 0]] * np.cross(X[f[:, 1]], X[f[:, 2]])).sum())
    if vol < 0: f = f[:, ::-1]; vn = -vn
    X = X + vn * amp[:, None]; me = bpy.data.meshes.new("s"); me.from_pydata(X.tolist(), [], f.tolist()); ob = bpy.data.objects.new("s", me); sc = bpy.context.scene; sc.collection.objects.link(ob)
    if zcut is not None: bm = bmesh.new(); bm.from_mesh(me); r = bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=(0, 0, zcut), plane_no=(0, 0, -1), clear_outer=True); bm.to_mesh(me); bm.free()
    md = ob.modifiers.new("d", "DECIMATE"); md.ratio = min(1, tris / max(1, len(me.polygons))); dg = bpy.context.evaluated_depsgraph_get(); dg.update(); ev = ob.evaluated_get(dg); m2 = ev.to_mesh(); vs = [v.co.copy() for v in m2.vertices]; fs = [list(q.vertices) for q in m2.polygons]; ev.to_mesh_clear(); bpy.data.objects.remove(ob, do_unlink=True); bpy.data.meshes.remove(me)
    p.raw(mat, vs, fs, [col] * len(fs), True)
    if "pc" in p.__dict__:
        p.pc[-1].update(kind=kind or ("strand" if st else "clay"))
        if st and not kind: p.pc[-1]["st"] = st
    return vs


def Matrix_inv(m): return np.linalg.inv(np.array([list(r) for r in m], float))


# ── 재질마다 그림 그리기: t = 칸마다의 자리 p · 결 g · 법선 n · 바탕색 c · 조각 크기 … → (색, 높이[스터드]) ──
class T(dict): __getattr__ = dict.__getitem__


def stone(t, crack=1.0):  # 넓고 부드러운 면 얼룩 + 드문드문한 금 + 이 빠진 자국
    S = np.clip(t.S * .46, .55, 4.6)[:, None]; q = t.p / S + t.r[:, None] * 37; w = np.stack([fbm(q, .8, 2, 11), fbm(q, .8, 2, 12), fbm(q, .8, 2, 13)], 1); qw = q + .5 * w
    a1, a2, i1, v1 = worley(qw, .80, 1, 21); so = ss(0, .22, a2 - a1); f1 = ((i1 - .5) * .13 + (v1 * dirs(i1)).sum(1) * .20) * so; b1, b2, i2, v2 = worley(qw * (1, 1, 1.2), 2.0, 1, 22); f2 = ((i2 - .5) * .07 + (v2 * dirs(i2, 2)).sum(1) * .11) * ss(0, .2, b2 - b1); cl = fbm(q, .5, 3, 31); c3 = fbm(q, 1.7, 3, 32)
    m = ss(.06, .24, fbm(q, .42, 2, 41)); wd = .018 + .026 * ss(-.2, .5, fbm(q, 2, 2, 43)); ck = (1 - ss(wd * .4, wd, a2 - a1)) * m * crack; c1, c2, _, _ = worley(qw + 9, 1.5, 1, 23); hr = (1 - ss(.008, .035, c2 - c1)) * ss(.20, .36, fbm(q, .7, 2, 42)) * crack; n1, n2, ni, _ = worley(t.p / np.sqrt(S) + 5, 1.15, 1, 24); chp = (1 - ss(.10, .17, n1)) * (ni > .80)
    h = S[:, 0] * (.085 * f1 + .05 * f2 + .02 * c3 - .055 * ck - .02 * hr) - .035 * chp + .008 * fbm(t.p, 5, 2, 52); k = (1 + .8 * f1 + .8 * f2 + .20 * cl + .12 * c3) * (1 - .50 * ck) * (1 - .28 * hr) * (1 - .14 * chp); hu = fbm(q, .35, 2, 61)[:, None]; return t.c * k[:, None] * (1 + hu * F([.05, .01, -.06])), h


def _endgrain(t, col, h, axis):  # 자른 면: 나이테
    e = ss(.72, .86, np.abs((t.n * t.ax).sum(1))); r = np.sqrt((t.g[:, 1:] ** 2).sum(1)) / np.maximum(t.R, .05); w = fbm(t.g / np.maximum(t.R, .05)[:, None] + t.r[:, None] * 9, 1.6, 2, 5); rg = .5 + .5 * np.sin(TAU * (r * 4.2 + w * .8)); an = np.arctan2(t.g[:, 2], t.g[:, 1]); cr = ss(.90, .99, np.cos(an * 3 + t.r * 9 + w * 2)) * ss(.1, .5, r); ce = t.c * (.82 + .26 * rg)[:, None] * (1 - .5 * cr)[:, None] * F([1.05, 1.0, .92]); return mx(col, ce, e), h * (1 - e) + e * (rg * .012 - cr * .05)


def wood(t):  # 판자·각목
    k = np.clip(t.W, .16, 2.4); o = t.r * 53; A, W, D = t.g[:, 0], t.g[:, 1] / k, t.g[:, 2] / k; q = np.stack([A * .30 / k ** .4 + o, W + o * 1.3, D + o * .7], 1)
    kn1, kn2, ki, kv = worley(np.stack([A * .30 / k + o, W * .8 + o, D * .5], 1), 1, .9, 3); has = (ki > .55); kd = np.where(has, kn1, 9); bend = fbm(q, (1, 1.3, 1.3), 3, 1) + .30 * np.exp(-(kd * 4.2) ** 2)
    ln = .5 + .5 * np.sin(TAU * (W * 3.1 + D * 1.7 + bend * 2.6)); fi = fbm(np.stack([A * .8 + o, W * 11, D * 11], 1), 1, 3, 2); sp = fbm(np.stack([A * .22 / k ** .3 + o, W * 2.6 + bend * .5, D * 2.6], 1), 1, 2, 4, ridged=1); sp = ss(.84, .95, sp) * ss(-.02, .22, fbm(q, .9, 2, 6)); kt = 1 - ss(.09, .15, kd); kr = ss(.1, .16, kd) * (1 - ss(.18, .30, kd))
    we = ss(-.25, .35, fbm(q, (.8, 1.2, 1.2), 3, 7)); lu = t.c.mean(1, keepdims=True); c = mx(t.c, lu * F([1.10, 1.03, .95]), we * .42); v = (.84 + .20 * ln + .22 * fi + .16 * fbm(q, (.7, .9, .9), 2, 9)) * (1 - .66 * sp) * (1 - .52 * kt) * (1 - .22 * kr) * (1 + .20 * (t.r - .5)); h = k * (.030 * ln + .030 * fi - .10 * sp - .05 * kt); return _endgrain(t, c * v[:, None], h, 0)


def _round(t, sp):  # 둥근 것: 둘레를 고르게 편 좌표
    rho = np.sqrt((t.g[:, 1:] ** 2).sum(1)) + 1e-5; u = t.g[:, 1:] / rho[:, None] * np.maximum(t.R, .03)[:, None]; return u / sp[:, None]


def pole(t):  # 껍질 벗긴 막대·가지
    sp = np.clip(.42 * t.R ** .7, .05, .5); u = _round(t, sp); o = t.r * 53; A = t.g[:, 0]; q = np.stack([A * .30 / sp ** .5 + o, u[:, 0], u[:, 1]], 1); fi = fbm(np.stack([A * .55 + o, u[:, 0] * 2.6, u[:, 1] * 2.6], 1), 1, 3, 2); ln = fbm(q, (1, .8, .8), 3, 3); cr = ss(.82, .95, fbm(np.stack([A * .22 + o, u[:, 0] * .55, u[:, 1] * .55], 1), 1, 2, 4, ridged=1)) * ss(-.05, .2, fbm(q, .7, 2, 6)); k1, _, ki, _ = worley(np.stack([A * .42 + o, u[:, 0] * .22, u[:, 1] * .22], 1), 1, .9, 8); kt = (1 - ss(.08, .17, k1)) * (ki > .6)
    v = (1 + .34 * ln + .18 * fi) * (1 - .62 * cr) * (1 - .45 * kt); we = ss(-.2, .4, fbm(q, .6, 2, 7)); lu = t.c.mean(1, keepdims=True); c = mx(t.c, lu * F([1.08, 1.02, .94]), we * .35); return _endgrain(t, c * v[:, None], sp * (.12 * fi + .10 * ln - .28 * cr - .1 * kt), 0)


def bark(t):  # 길게 이어지는 골과 등: 결이 줄기를 타고 흐름
    sp = np.clip(.46 * t.R ** .62, .08, 1.0); u = _round(t, sp); o = t.r * 53; A = t.g[:, 0]; th = A * .06; ct, st = np.cos(th), np.sin(th); u = np.stack([u[:, 0] * ct - u[:, 1] * st, u[:, 0] * st + u[:, 1] * ct], 1); q = np.stack([A / (11 * sp) + o, u[:, 0], u[:, 1]], 1); w = np.stack([fbm(q, (2.2, .5, .5), 2, 71), fbm(q, (2.2, .5, .5), 2, 72)], 1); qw = q.copy(); qw[:, 1:] += w * .9
    r1 = fbm(qw, (1, .80, .80), 2, 74, .42, 1); fu = ss(.50, .95, r1); r2 = fbm(qw, (1.7, 1.9, 1.9), 2, 75, .5, 1); f2 = ss(.60, .95, r2); fi = fbm(np.stack([A / (3.4 * sp) + o, u[:, 0] * 3.4, u[:, 1] * 3.4], 1), 1, 2, 79); cl = fbm(t.p, .22, 3, 76); tr = ss(.86, .97, fbm(np.stack([A / (1.5 * sp) + o, u[:, 0] * .5, u[:, 1] * .5], 1), 1, 2, 77, ridged=1)) * ss(-.1, .2, cl) * .6
    k = (1.17 - .60 * fu) * (1 - .26 * f2) * (1 + .13 * fi + .20 * cl) * (1 - .30 * tr); c = t.c * k[:, None]; c = mx(c, c * F([1.07, 1.0, .90]), ss(0, .4, cl)); return _endgrain(t, c, sp * (-.40 * fu - .15 * f2 + .03 * fi - .08 * tr), 0)


def rope(t): an = np.arctan2(t.g[:, 2], t.g[:, 1]); R = np.maximum(t.R, .03); s = np.abs(np.sin(an * 1.0 + t.g[:, 0] / R * .85)) ** .6; fi = fbm(np.stack([t.g[:, 0] / R * .6 + t.r * 9, t.g[:, 1] / R * 3, t.g[:, 2] / R * 3], 1), 1, 3, 2); k = (.50 + .62 * s) * (1 + .3 * fi) * (1 + .16 * fbm(t.p, .6, 2, 3)); return t.c * k[:, None], R * (.22 * s + .05 * fi)


RUSTK = [1.0]
def iron(t):
    S = np.clip(t.S * .5, .3, 2.2)[:, None]; q = t.p / S + t.r[:, None] * 31; r = fbm(q, 1.3, 4, 1); fine = fbm(t.p, 6, 3, 2); a, b, i, v = worley(q, 2.2, 1, 3); dn = (v * dirs(i)).sum(1); rs = ss(-.06, .22, r + .25 * fine) * RUSTK[0]; r2 = ss(.12, .34, r + .3 * fine) * RUSTK[0] * .8; lu = t.c.mean(1, keepdims=True); c = t.c * (1 + .18 * dn + .20 * fine + .15 * (i - .5))[:, None]; c = mx(c, F(rgb(112, 66, 42)) * (.75 + .55 * lu / .4) * (1 + .5 * fine)[:, None], rs * .62); c = mx(c, F(rgb(158, 92, 48)) * (.8 + .5 * lu / .4) * (1 + .5 * fine)[:, None], r2 * .55); pt = ss(.28, .5, fbm(t.p, 5, 2, 4)); return c * (1 - .30 * pt)[:, None], .03 * dn * S[:, 0] - .02 * pt + .012 * fine


def bone(t): S = np.clip(t.S * .5, .25, 2)[:, None]; q = t.g / S + t.r[:, None] * 31; cr = ss(.86, .96, fbm(q, (.5, 2.2, 2.2), 2, 1, ridged=1)) * ss(-.05, .2, fbm(q, .8, 2, 2)); cl = fbm(q, .9, 3, 3); po = ss(.3, .5, fbm(t.p, 6, 2, 4)); c = mx(t.c, t.c * F([.80, .66, .46]), ss(-.05, .45, cl) * .7); return c * ((1 + .16 * fbm(q, (1, 4, 4), 2, 5)) * (1 - .55 * cr) * (1 - .22 * po))[:, None], -.05 * cr - .02 * po


def cloth(t, lea=0):
    q = t.p + t.r[:, None] * 31; st = fbm(q, .45, 4, 1); s2 = fbm(q, 1.5, 3, 2); wr = fbm(np.stack([q[:, 0] * 1.5, q[:, 1] * 1.5, q[:, 2] * .35], 1), 1, 3, 3, ridged=1); wv = (np.sin(t.g[:, 0] * 46) * np.sin(t.g[:, 1] * 46)) * .06; a, b, i, v = worley(q + .3 * s2[:, None], 1.5, 1, 4); ck = (1 - ss(.0, .07, b - a)) * ss(0, .25, st) * .5; dk = ss(.05, .4, st); c = mx(t.c, t.c * F([.62, .55, .50]), dk * .75); c = mx(c, c * F([1.16, 1.12, 1.02]), ss(.1, .5, -st) * .8)
    return c * ((.88 + .24 * wr + .16 * s2 + wv * .4) * (1 - .35 * ck))[:, None], .06 * wr + .02 * s2 - .03 * ck


def dirt(t): q = t.p + t.r[:, None] * 31; cl = fbm(q, .45, 4, 1); f = fbm(q, 2.6, 4, 2); a, b, i, v = worley(q, 1.7, 1, 3); pb = (i > .72) * (1 - ss(.20, .30, a)); sh = np.clip((v * F([.3, .3, -1])).sum(1) * 2.2, -1, 1); c = t.c * (1 + .38 * cl + .13 * f)[:, None]; c = mx(c, F(rgb(150, 138, 126)) * (t.c.mean(1, keepdims=True) * 1.9 + .1) * (.85 + .4 * sh)[:, None], pb * .75); cr = (1 - ss(.0, .05, np.abs(fbm(q, .9, 3, 5)))) * ss(-.1, .2, cl) * .4; return c * (1 - .5 * cr)[:, None], .12 * f + .08 * pb - .05 * cr


def mud(t):  # 발라 말린 진흙 벽: 손자국 결 · 갈라짐 · 짚
    q = t.p + t.r[:, None] * 31; w = fbm(q, .7, 3, 1); a, b, i, v = worley(q + .35 * w[:, None], .75, 1, 2); ck = (1 - ss(.02, .10, b - a)) * ss(-.12, .12, fbm(q, .3, 2, 3)); sm = fbm(np.stack([q[:, 0] * .9, q[:, 1] * .9, q[:, 2] * 3.4 + w * 2], 1), 1, 3, 4); sw = ss(.62, .74, fbm(np.stack([q[:, 0] * 5 + q[:, 2] * 3, q[:, 1] * 5, q[:, 2] * 1.3], 1), 1, 2, 5)); f = fbm(q, 4, 3, 6); c = t.c * ((1 + .30 * w + .30 * sm + .10 * f + .10 * (i - .5)) * (1 - .55 * ck))[:, None]; wet = ss(.10, .20, fbm(q, .34, 3, 8)); c = mx(c, c * F([.42, .40, .44]), wet * .85); return mx(c, F(rgb(168, 140, 92)) * (t.c.mean(1, keepdims=True) * 2.0), sw * .4 * (1 - wet)), .10 * sm - .10 * ck + .04 * f + .03 * sw


def moss(t):  # 폭신한 덩이
    q = t.p; w = np.stack([fbm(q, 1.2, 2, 5), fbm(q, 1.2, 2, 6), fbm(q, 1.2, 2, 7)], 1) * .5; a, b, i, v = worley(q + w, 1.7, 1, 2); a2, _, i2, _ = worley(q + w, 4.2, 1, 3); cl = fbm(q, .45, 3, 3); d1, d2 = 1 - ss(0, .8, a), 1 - ss(0, .8, a2); g = np.clip(.30 + .55 * d1 * (.6 + .6 * i) + .28 * (d2 - .4) + .5 * cl, 0, 1); lu = t.c.mean(1, keepdims=True); b_ = lu + (t.c - lu) * .78; return mx(b_ * F([.60, .66, .60]), b_ * F([1.26, 1.20, .96]), g), .16 * d1 + .05 * d2


def leaf(t):  # 잎 한 장: 잎맥
    LL, W = np.maximum(t.dim0, .05), np.maximum(t.W, .03); u, v = t.g[:, 0] / LL + .5, t.g[:, 1] / W; md = 1 - ss(.02, .09, np.abs(v)); vn = ss(.80, .97, np.cos(TAU * (u * 5 - np.abs(v) * 2.4))); f = fbm(t.p, 3, 3, 2); c = t.c * (.84 + .22 * u + .26 * f + .14 * vn)[:, None]; c = mx(c, c * F([1.32, 1.28, 1.02]), md * .8); return mx(c, c * F([1.12, .84, .60]), ss(.10, .42, fbm(t.p, 1.1, 3, 4)) * .5), .02 * vn


def canopy(t):  # 잎이 겹겹이 우거진 덩이
    c = t.c * .50; h = np.zeros(len(t.p), F)
    for k, (s, lo, hi) in enumerate(((1.5, .55, .85), (1.9, .72, 1.05), (2.3, .90, 1.32))):
        a, b, i, v = worley(t.p + k * 7.7, (s, s, s * 1.15), 1, 10 + k); d = dirs(i, k); d[:, 2] = d[:, 2] * .5 - .45; d /= np.linalg.norm(d, axis=1, keepdims=True); al = (v * d).sum(1); pr = np.linalg.norm(v - al[:, None] * d, axis=1); w = .27 * np.sqrt(np.clip(1 - (al / .56) ** 2, 0, 1)); m = 1 - ss(w * .78, w + .015, pr); gr = np.clip(.5 - al * .9, 0, 1); vein = 1 - ss(.012, .035, pr); q = t.c * (lo + (hi - lo) * gr)[:, None] * (1 + .22 * (i - .5))[:, None] * (1 + .22 * vein)[:, None]; q = mx(q, q * F([1.12, 1.03, .80]), (i > .8).astype(F) * .7); c = mx(c, q, m); h = h * (1 - m) + m * (.06 * k + .05 * gr + .03)
    return c * (1 + .24 * fbm(t.p, .35, 3, 9))[:, None], h


def plaster(t): q = t.p; cl = fbm(q, .35, 4, 1); f = fbm(q, 3.2, 4, 2); a, b, i, v = worley(q + .5 * fbm(q, .8, 3, 3)[:, None], .42, 1, 4); ck = (1 - ss(.008, .035, b - a)) * ss(-.02, .2, fbm(q, .3, 2, 5)); tr = fbm(np.stack([q[:, 0] * 1.4, q[:, 1] * 1.4, q[:, 2] * 2.6], 1), 1, 3, 6); pt = ss(.17, .24, fbm(q, .55, 4, 7)); c = t.c * ((1 + .20 * cl + .12 * f + .12 * tr) * (1 - .55 * ck))[:, None]; c = mx(c, c * F([.80, .72, .60]), ss(.0, .5, cl) * .5); return mx(c, F(rgb(134, 108, 84)) * (.9 + .5 * f)[:, None], pt * .8), .03 * tr - .05 * ck - .06 * pt + .02 * f


def wax(t): d = fbm(np.stack([t.p[:, 0] * 5, t.p[:, 1] * 5, t.p[:, 2] * .9], 1), 1, 3, 1); return t.c * (1 + .28 * d)[:, None], .06 * d
def flat(t): f = fbm(t.p, 1.6, 3, 1); return t.c * (1 + .14 * f)[:, None], .02 * f
def petal(t): u = t.g[:, 0] / np.maximum(t.dim0, .05) + .5; vn = fbm(np.stack([t.g[:, 0] * 1.2, t.g[:, 1] * 14, t.g[:, 2] * 14], 1), 1, 2, 1); return t.c * (.82 + .30 * u + .24 * vn)[:, None], .02 * vn


def shroom(t):  # 버섯 갓: 꼭대기에서 퍼지는 결 · 가장자리 갈라짐. g = (가운데서 거리, 둘레 각, 높이)/반지름
    r, a = t.g[:, 0], np.arctan2(t.g[:, 2], t.g[:, 1]); c_, s_ = np.cos(a), np.sin(a); st = fbm(np.stack([c_ * 2.6, s_ * 2.6, r * .9 + t.r * 9], 1), 1, 2, 1); wd = np.stack([c_ * 1.25, s_ * 1.25, r * .45 + t.r * 9], 1); a1, b1, i, _ = worley(wd + .16 * st[:, None], 1.0, 1, 2); ck = (1 - ss(.008, .045, b1 - a1)) * ss(.42, .80, r); cl = fbm(t.p, .9, 3, 3); k = (1 + .22 * st + .20 * cl + .08 * (i - .5)) * (.80 + .34 * ss(.1, .95, r)) * (1 - .60 * ck); return t.c * k[:, None], .05 * st - .10 * ck


PAL = [rgb(150, 128, 98), rgb(96, 100, 66), rgb(74, 92, 66), rgb(112, 74, 62), rgb(122, 104, 76), rgb(92, 72, 58), rgb(134, 116, 84)]
def quilt(t):  # 조각 이불: 크기가 제각각인 헝겊 + 실땀
    g = t.g[:, :2] + .35 * np.stack([fbm(t.p, .5, 2, 1), fbm(t.p, .5, 2, 2)], 1); a, b, i, v = worley(np.stack([g[:, 0], g[:, 1], np.zeros(len(g), F)], 1), .62, .55, 3); e = b - a; k = (i * 97).astype(int) % len(PAL); c = np.array(PAL, F)[k]; c, h = cloth(T(t, c=c)); st = (1 - ss(.02, .05, np.abs(e - .10))) * (np.sin((g[:, 0] + g[:, 1]) * 21) > .1); ln = 1 - ss(.0, .035, e); return mx(c * (1 - .5 * ln)[:, None], F(rgb(176, 160, 128)), st * .75), h - .05 * ln + .02 * st


def rug(t):  # 둥글게 돌려 엮은 깔개
    r = np.sqrt(t.p[:, 0] ** 2 + t.p[:, 1] ** 2); a = np.arctan2(t.p[:, 1], t.p[:, 0]); q = r / .46; i = np.floor(q); f = q - i; pal = np.array([rgb(140, 100, 76), rgb(126, 82, 64), rgb(120, 112, 80), rgb(134, 90, 70), rgb(104, 106, 78), rgb(142, 112, 82), rgb(118, 70, 58), rgb(110, 108, 80)], F); c = pal[(i // 2).astype(int) % 8] if False else pal[i.astype(int) % 8]; br = np.abs(np.sin(a * np.maximum(i, 1) * 3.0 + f * 2.2)) ** .6; ed = np.minimum(f, 1 - f); fi = fbm(t.p, 5, 2, 1); return c * ((.62 + .42 * br) * (.62 + .5 * ss(0, .22, ed)) * (1 + .25 * fi))[:, None], .06 * br + .05 * ss(0, .3, ed)


def glaze(t):  # 오지그릇·유리병: 세로로 흐르는 밝은 줄
    a = np.arctan2(t.n[:, 1], t.n[:, 0]); hl = np.exp(-((np.cos(a - 4.1) - 1) / .05) ** 2); f = fbm(t.p, 2.2, 3, 1); dr = fbm(np.stack([t.p[:, 0] * 4, t.p[:, 1] * 4, t.p[:, 2] * .8], 1), 1, 2, 2); c = t.c * (.86 + .22 * f + .2 * dr)[:, None]; return mx(c, np.minimum(1, c * 1.5 + .16), hl * .75), .01 * f


def needles(t):  # 솔잎: 바람 결로 빗긴 뾰족한 붓자국
    q = t.p; a = fbm(np.stack([q[:, 0] * .8 + q[:, 2] * .25, q[:, 1] * 3.6, q[:, 2] * 3.6 - q[:, 0] * .8], 1), 1, 3, 1); b = fbm(np.stack([q[:, 0] * 1.6, q[:, 1] * 7, q[:, 2] * 7 - q[:, 0] * 1.6], 1), 1, 2, 2); cl = fbm(q, .7, 3, 3); g = np.clip(.45 + .9 * a + .5 * b + .3 * cl, 0, 1); return mx(t.c * F([.52, .56, .58]), t.c * F([1.32, 1.28, 1.05]), g), .12 * g


def egg(t):  # 얼룩진 알
    a, b, i, v = worley(t.p + .3 * fbm(t.p, 1.2, 2, 1)[:, None], 1.55, 1, 2); sp = (1 - ss(.16, .26, a)) * (i > .38); a2, _, i2, _ = worley(t.p, 4.2, 1, 3); s2 = (1 - ss(.16, .26, a2)) * (i2 > .55); f = fbm(t.p, 1.4, 3, 4); c = t.c * (1 + .22 * f)[:, None]; hl = ss(.55, .95, t.n[:, 2] * .8 - t.n[:, 0] * .4 - t.n[:, 1] * .3); c = mx(c, c * F([.44, .48, .42]), np.clip(sp * .85 + s2 * .5, 0, .9)); return mx(c, np.minimum(1, c * 1.35 + .10), hl * .55), .01 * f


def scale(t):  # 물고기·뱀 비늘
    k = np.clip(3.2 / np.maximum(t.W, .2), 1.6, 9); q = t.g * k[:, None]; r = np.floor(q[:, 0]); f = q[:, 0] - r; g = q[:, 1] + .5 * (r % 2); u = g - np.floor(g) - .5; d = np.sqrt((f - .1) ** 2 + (u * 1.1) ** 2); ed = ss(.42, .60, d); cl = fbm(t.p, 1.6, 3, 1); st = ss(-.05, .25, fbm(np.stack([t.g[:, 0] * 1.4, t.g[:, 1] * .5, t.g[:, 2] * .5], 1), 1, 2, 2)); c = t.c * (.92 + .30 * (1 - d) + .24 * cl)[:, None] * (1 - .36 * ed)[:, None]; return mx(c, c * F([1.22, .92, .74]), st * .55), .02 * (1 - d)


def thatch(t):  # 짚·갈대 묶음: 가닥이 결을 타고 흐름
    k = 1 / np.clip(t.R, .15, 1.2) if False else 1.0; o = t.r * 53; u = t.g[:, 1:] * 3.4; q = np.stack([t.g[:, 0] * .16 + o, u[:, 0], u[:, 1]], 1); w = fbm(q, (1.5, .3, .3), 2, 1); a, b, i, v = worley(q + np.stack([0 * w, w * .8, w * .8], 1), (1, 1.1, 1.1), 1, 2); fi = fbm(np.stack([t.g[:, 0] * .5 + o, u[:, 0] * 2.6, u[:, 1] * 2.6], 1), 1, 3, 3); e = ss(.0, .22, b - a); cl = fbm(t.p, .45, 3, 4); kk = (.42 + .62 * e) * (.82 + .42 * i) * (1 + .26 * fi + .22 * cl); c = t.c * kk[:, None]; return mx(c, c * F([.80, .92, .72]), ss(.0, .4, cl) * .6), .10 * e + .03 * fi


def shell(t):  # 거북 등딱지: 판마다 나이테
    q = np.stack([t.g[:, 0], t.g[:, 1], 0 * t.g[:, 0]], 1); a, b, i, v = worley(q + .16 * fbm(q, .8, 2, 1)[:, None], .92, .42, 3); e = b - a; ln = 1 - ss(.02, .13, e); rg = .5 + .5 * np.sin(e * 34); f = fbm(t.p, 2.2, 3, 2); c = t.c * ((.82 + .26 * ss(.05, .5, e) + .10 * rg + .22 * f) * (1 - .55 * ln) * (.9 + .24 * i))[:, None]; return mx(c, c * F([1.18, 1.02, .66]), ss(.2, .6, e) * .5), .10 * ss(0, .3, e) + .01 * rg


def frogegg(t):  # 속이 비치는 알: 바깥을 보는 쪽에 검은 눈
    d = t.p - F([0, 0, -1.2]); d /= np.linalg.norm(d, axis=1, keepdims=True); c_ = (t.n * d).sum(1); dot = ss(.86, .93, c_); ring = ss(.70, .78, c_) * (1 - ss(.80, .87, c_)); hl = ss(.90, .97, t.n @ F([-.35, -.45, .82])); rim = 1 - ss(-.1, .5, c_); c = t.c * (.9 + .25 * c_)[:, None]; c = mx(c, c * F([.50, .56, .52]), rim * .8); c = mx(c, F(rgb(38, 44, 40)) + 0 * c, dot * .85); c = mx(c, c * 1.25, ring); return mx(c, F(rgb(226, 236, 228)) + 0 * c, hl * .9), 0 * c_


HID = [rgb(84, 68, 56), rgb(70, 60, 54), rgb(108, 76, 58), rgb(78, 67, 58), rgb(62, 55, 52), rgb(94, 76, 61)]
def hide(t):  # 가죽 천막: 크기가 다른 가죽을 실로 꿰맴
    g = t.p + .5 * np.stack([fbm(t.p, .35, 2, 1), fbm(t.p, .35, 2, 2), fbm(t.p, .35, 2, 3)], 1); a, b, i, v = worley(g, .30, .8, 5); e = (b - a) / .30; k = (i * 97).astype(int) % len(HID); c = np.array(HID, F)[k]; c, h = cloth(T(t, c=c)); ln = 1 - ss(.0, .16, e); s1 = np.sin((t.p[:, 0] + t.p[:, 1] * .7 + t.p[:, 2]) * 8.5); st = (1 - ss(.30, .48, e)) * ss(.55, .85, s1); return mx(c * (1 - .45 * ln)[:, None], F(rgb(150, 128, 98)) + 0 * c, st * .7), h - .05 * ln + .03 * st


def carved(t):  # 매끈하게 깎은 나무: 옅은 세로 결과 드문 금
    q = t.p; g = fbm(np.stack([q[:, 0] * 2.4, q[:, 1] * 2.4, q[:, 2] * .28], 1), 1, 3, 1); cl = fbm(q, .45, 3, 2); cr = ss(.90, .97, fbm(np.stack([q[:, 0] * 1.1, q[:, 1] * 1.1, q[:, 2] * .10], 1), 1, 2, 3, ridged=1)) * ss(-.05, .2, fbm(q, .3, 2, 4)) * (q[:, 2] < 9.5); c = t.c * ((1 + .20 * g + .20 * cl) * (1 - .5 * cr))[:, None]; return c, .03 * g - .07 * cr


def lily(t):  # 연잎: 가운데서 퍼지는 잎맥. g = (가운데서 거리, 둘레 각의 cos, sin)
    r, a = t.g[:, 0], np.arctan2(t.g[:, 2], t.g[:, 1]); v = ss(.86, .98, np.cos(a * 9 + .3 * np.sin(r * 5))) * ss(.05, .3, r); f = fbm(t.p, 1.8, 3, 1); c = t.c * (.84 + .24 * r + .26 * f)[:, None]; c = mx(c, c * F([1.30, 1.26, 1.05]), v * .7); return mx(c, c * F([1.15, .82, .60]), ss(.86, 1.0, r) * .7), .02 * v


def meat(t): f = fbm(t.g, (1.2, 3.4, 3.4), 3, 1); st = ss(.12, .30, fbm(t.g, (.8, 2.6, 2.6), 3, 2)); hl = ss(.6, .95, t.n[:, 2] * .7 - t.n[:, 1] * .5); c = t.c * (1 + .34 * f)[:, None]; c = mx(c, F(rgb(186, 134, 112)) + 0 * c, st * .5); return mx(c, np.minimum(1, c * 1.5 + .08), hl * .5), .04 * f


PAINT = dict(Lily=lily, Hide=hide, Meat=meat, FrogEgg=frogegg, Needle=needles, Egg=egg, Scale=scale, Straw=thatch, Shell=shell, Shroom=shroom, Quilt=quilt, Rug=rug, Glaze=glaze, Rock=stone, Wood=wood, Rope=rope, Iron=iron, Bone=bone, Cloth=cloth, Moss=moss, Leaf=leaf, Dirt=dirt, Earth=dirt, Canopy=canopy, Plast=plaster, Wax=wax, Petal=petal, Shingle=wood, Cap=flat, Chalk=flat, Dark=flat, Mud=mud)
APART = {"Glow", "Pane", "Water", "Shine"}  # 그림에 안 넣고 따로 두는 재질(빛남·유리·물)
DENS = float(os.environ.get("DENS", 40))  # 1스터드에 찍을 점 수


def near_scale(me, far):  # 높은 데(멀리서만 보는 곳)는 그림을 작게 잡아 눈높이 쪽을 또렷하게
    z0, z1, k = far; n = len(me.loops); uv = np.empty(n * 2, F); d = me.uv_layers.active.data; d.foreach_get("uv", uv); uv = uv.reshape(-1, 2); vi = np.empty(n, np.int32); me.loops.foreach_get("vertex_index", vi); co = np.empty(len(me.vertices) * 3, F); me.vertices.foreach_get("co", co); z = co.reshape(-1, 3)[vi, 2]
    if z.max() < z0 * 1.2: return
    key = {}; pa = list(range(n // 3)); 
    def fd(x):
        while pa[x] != x: pa[x] = pa[pa[x]]; x = pa[x]
        return x
    kk = np.round(uv * 8192).astype(np.int64)
    for l in range(n):
        t = (int(vi[l]), int(kk[l, 0]), int(kk[l, 1])); q = key.setdefault(t, l // 3)
        if q != l // 3: a, b = fd(q), fd(l // 3); pa[a] = b
    r = np.array([fd(x) for x in range(n // 3)]); _, ids = np.unique(r, return_inverse=True); ids = np.repeat(ids, 3); m = ids.max() + 1; cnt = np.bincount(ids, minlength=m); zm = np.bincount(ids, z, m) / cnt; c = np.stack([np.bincount(ids, uv[:, i], m) / cnt for i in (0, 1)], 1); w = 1 - (1 - k) * np.clip((zm - z0) / (z1 - z0), 0, 1); uv = c[ids] + (uv - c[ids]) * w[ids][:, None]; d.foreach_set("uv", uv.astype(F).ravel())


FAST = os.environ.get("FAST")
def bake(p, coll, opt=None, dens=None, size=None, ss_=1 if FAST else 2, shot=False):
    """소품 하나 → 그림 한 장 붙은 메시 + 따로 두는 재질 메시"""
    o = dict(moss=0.0, dirt=.55, dirtc=(74, 62, 52), shadow=(34, 30, 46), wear=1.0, light=1.0, sat=1.0, cont=1.0, streak=.5, cull=True, angle=48, glow=None, tint=(1, 1, 1), ref=None, fit=.85, size=None, gain=.95, ao=1.0, rock=None, blood=0, far=(11, 24, .5), pack="AABB" if FAST else "CONCAVE"); o.update(opt or {})
    RUSTK[0] = o.get("rust", 1.0); V_, F_, C_, G_, M_, P_, B_ = [], [], [], [], [], [], []; seen = {}; mats = [m for m in p.d if m not in APART]; pcs = [q for q in p.pc if q["mat"] in mats]; nv = 0
    for k, q in enumerate(pcs):
        d = p.d[q["mat"]]; a, b = q["v"]; vs = np.array([v[:] for v in d["v"][a:b]], F).reshape(-1, 3); V_.append(vs); G_.append(q["g"])
        for f, c in zip(d["f"][q["f"][0]:q["f"][1]], d["c"][q["f"][0]:q["f"][1]]):
            i = [x - a for x in f]; js = [(i[0], i[j], i[j + 1]) for j in range(1, len(i) - 1)]
            if len(i) == 4 and np.linalg.norm(vs[i[0]] - vs[i[2]]) > np.linalg.norm(vs[i[1]] - vs[i[3]]) * 1.02: js = [(i[1], i[2], i[3]), (i[1], i[3], i[0])]
            sk_ = (k, tuple(sorted(i))); sn = seen.get(sk_)
            if sn: js = [t[::-1] for t in sn]
            else: seen[sk_] = js
            for j in js: F_.append([x + nv for x in j]); C_.append(c); M_.append(mats.index(q["mat"])); P_.append(k)
        nv += len(vs)
    X, Gc = np.concatenate(V_), np.concatenate(G_).astype(F); Fc = np.array(F_, np.int32); Cc = np.array([c[:3] for c in C_], F) / 255; Mi, Pi = np.array(M_), np.array(P_)
    sk = np.sort(Fc, axis=1); _, ix, iv = np.unique(sk, axis=0, return_index=True, return_inverse=True); dup = np.nonzero(ix[iv.ravel()] != np.arange(len(Fc)))[0]
    if len(dup): q = X[Fc[dup]]; nd = np.cross(q[:, 1] - q[:, 0], q[:, 2] - q[:, 0]); nd /= np.linalg.norm(nd, axis=1, keepdims=True) + 1e-9; vd = {}; add = []; ga = []
    for j, t in zip(dup, nd) if len(dup) else ():
        for k in range(3):
            key = (int(Fc[j, k]), int(Pi[j]))
            if key not in vd: vd[key] = len(X) + len(add); add.append(X[key[0]] + t * .014); ga.append(Gc[key[0]])
            Fc[j, k] = vd[key]
    if len(dup): X, Gc = np.concatenate([X, np.array(add, F)]), np.concatenate([Gc, np.array(ga, F)])
    if o["rock"] and "Rock" in mats: Cc[Mi == mats.index("Rock")] *= F(o["rock"])
    e1, e2 = X[Fc[:, 1]] - X[Fc[:, 0]], X[Fc[:, 2]] - X[Fc[:, 0]]; nn = np.cross(e1, e2); ar = np.linalg.norm(nn, axis=1); keep = (ar > 1e-6) & ((X[Fc][:, :, 2].max(1) > -.12) | (not p.ground)); fn = nn / np.maximum(ar, 1e-9)[:, None]
    allt = np.ascontiguousarray(X[Fc].reshape(-1, 9), F); size_ = float(np.ptp(X, axis=0).max())
    L.bvh(len(allt), ptr(allt))
    def cvx(P, N, rays, near): out = np.empty(len(P), F); P, N = np.ascontiguousarray(P, F), np.ascontiguousarray(N, F); L.convex(len(P), ptr(P), ptr(N), rays, ctypes.c_float(near), 11, ptr(out)); return out
    def ao(P, N, rays, near, far, ground=0.0): out = np.empty((len(P), 4), F); P, N = np.ascontiguousarray(P, F), np.ascontiguousarray(N, F); L.ao(len(P), ptr(P), ptr(N), rays, ctypes.c_float(near), ctypes.c_float(far), ctypes.c_float(ground), 7, ptr(out)); return out
    if o["cull"]:  # 다른 덩어리 속에 파묻혀 안 보이는 면은 버림
        op = np.zeros(len(Fc), F)
        for w in ((1 / 3, 1 / 3, 1 / 3), (.8, .1, .1), (.1, .8, .1), (.1, .1, .8), (.95, .025, .025), (.025, .95, .025), (.025, .025, .95), (.48, .48, .04), (.04, .48, .48), (.48, .04, .48)): op = np.maximum(op, ao((X[Fc] * np.array(w, F)[None, :, None]).sum(1), fn, 48, .5, size_ * 1.5, -1e9)[:, 3])
        keep &= op > 0
    Fc, Cc, Mi, Pi, fn, ar = (x[keep] for x in (Fc, Cc, Mi, Pi, fn, ar))
    used = np.unique(Fc); rem = np.full(len(X), -1); rem[used] = np.arange(len(used)); X, Gc, Fc = X[used], Gc[used], rem[Fc]
    me = bpy.data.meshes.new(p.name + "__Body"); me.from_pydata(X.tolist(), [], Fc.tolist()); ob = bpy.data.objects.new(p.name + "__Body", me); coll.objects.link(ob)
    for q in me.polygons: q.use_smooth = True
    rnd_ = {k for k, q in enumerate(pcs) if q["kind"] in ("tube", "bark", "sheet", "moss_on", "pad", "strand") or p.d[q["mat"]]["s"][q["f"][0]] and q["kind"] != "box"}; bm = bmesh.new(); bm.from_mesh(me); bm.faces.ensure_lookup_table(); lim, lim2 = math.radians(o["angle"]), math.radians(78); s2_ = o.get("style", 1) == 2; clay_ = {k for k, q in enumerate(pcs) if q["kind"] == "clay" and q["mat"] in ("Rock", "Ice")} if s2_ else set(); lim3 = math.radians(o.get("clay", 24)); lim = min(lim, math.radians(30)) if s2_ else lim
    for e in bm.edges: e.smooth = not (len(e.link_faces) == 2 and e.calc_face_angle(0) > (lim3 if Pi[e.link_faces[0].index] in clay_ else lim2 if Pi[e.link_faces[0].index] in rnd_ else lim))
    bm.to_mesh(me); bm.free(); vl = bpy.context.view_layer
    vl.update()
    for x in list(vl.objects.selected): x and x.select_set(False)
    vl.objects.active = ob; ob.select_set(True); D = dens or DENS; A = ar.sum() / 2; need = math.sqrt(A * D * D / .60); W = size or o["size"] or next((s for s in (256, 512, 1024) if s >= need * .86), 1024)
    bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT"); bpy.ops.uv.smart_project(angle_limit=math.radians(62), island_margin=0, area_weight=0, correct_aspect=True, scale_to_bounds=False); bpy.ops.object.mode_set(mode="OBJECT"); near_scale(me, o["far"]); bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT"); bpy.ops.uv.select_all(action="SELECT"); bpy.ops.uv.pack_islands(rotate=True, rotate_method="ANY", scale=True, margin_method="FRACTION", margin=2.0 / W, shape_method=o["pack"]); bpy.ops.object.mode_set(mode="OBJECT")
    uv = np.empty(len(me.loops) * 2, F); me.uv_layers.active.data.foreach_get("uv", uv); nl = np.empty(len(me.loops) * 3, F); me.corner_normals.foreach_get("vector", nl); uv, nl = uv.reshape(-1, 6), nl.reshape(-1, 3, 3); Q = W * ss_
    def rast(Q): t_, b0, b1 = np.empty(Q * Q, np.int32), np.zeros(Q * Q, F), np.zeros(Q * Q, F); u = np.ascontiguousarray(uv, F); L.raster(Q, Q, len(uv), ptr(u), ptr(t_), ptr(b0), ptr(b1)); w = np.nonzero(t_ >= 0)[0]; tr = t_[w]; b = np.clip(np.stack([b0[w], b1[w], 1 - b0[w] - b1[w]], 1), 0, 1); return t_, w, tr, b / b.sum(1, keepdims=True)
    lerp3 = lambda C, tr, b: (C[tr] * b[:, :, None]).sum(1)
    def spread(img, mask, Q):  # 빈칸을 가장 가까운 색으로 채움
        _, lb = cv2.distanceTransformWithLabels((~mask).astype(np.uint8), cv2.DIST_L2, 3, labelType=cv2.DIST_LABEL_PIXEL); idx = np.zeros(lb.max() + 1, np.int64); idx[lb[mask]] = np.nonzero(mask.ravel())[0]; return img.reshape(Q * Q, -1)[idx[lb]].reshape(Q, Q, -1)
    # 그늘은 낮은 해상도로
    q_ = max(128, W // 2); t0, w0, tr0, b_0 = rast(q_); n0 = lerp3(nl, tr0, b_0); n0 /= np.linalg.norm(n0, axis=1, keepdims=True) + 1e-9; p0 = lerp3(X[Fc], tr0, b_0); st2 = o.get("style", 1) == 2; a0 = ao(p0, n0, 40, min(1.1, size_ * .10), size_ * .40, 0.0 if p.ground else -1e9); im = np.zeros((q_ * q_, 4), F); im[w0] = a0; im = spread(im, t0.reshape(q_, q_) >= 0, q_); im = cv2.GaussianBlur(im, (0, 0), .8); im = cv2.resize(im, (Q, Q), interpolation=cv2.INTER_LINEAR).reshape(-1, 4)
    if st2: rE = float(np.clip(o.get("edge", .034) * size_, .07, 1.5)); thk = np.array([min(q["dim"]) for q in pcs], F)[Pi[tr0]]; rp = np.minimum(rE, np.maximum(.20 * thk, .02)); a1 = np.ones(len(p0), F); lv = np.round(np.log2(rp) * 2) / 2
    if st2:
        for v_ in np.unique(lv): s_ = np.nonzero(lv == v_)[0]; rr_ = float(2 ** v_); a1[s_] = 1 - cvx(p0[s_], n0[s_], 40, rr_)
        iv_ = np.zeros((q_ * q_, 1), F); iv_[w0, 0] = 1 - a1; iv_ = spread(iv_, t0.reshape(q_, q_) >= 0, q_)[:, :, 0]; iv_ = cv2.resize(cv2.GaussianBlur(iv_, (0, 0), .7), (Q, Q), interpolation=cv2.INTER_CUBIC).ravel()
    t_, w, tr, b = rast(Q); P = lerp3(X[Fc], tr, b); N = lerp3(nl, tr, b); N /= np.linalg.norm(N, axis=1, keepdims=True) + 1e-9; G = lerp3(Gc[Fc], tr, b); aoT = im[w]; col = np.empty((len(w), 3), F); h = np.empty(len(w), F); mt, pi = Mi[tr], Pi[tr]
    dm = np.array([q["dim"] for q in pcs], F); R = np.array([q["R"] for q in pcs], F); rn = np.array([q["rnd"] for q in pcs], F); ax = np.array([q["ax"] for q in pcs], F); kd = np.array([q["kind"] for q in pcs]); tn = F(o["tint"])
    RR, RN, WW = R[pi].copy(), rn[pi].copy(), None; CC = Cc[tr]
    for k_, q in enumerate(pcs):
        if q["kind"] != "strand": continue
        s = np.nonzero(pi == k_)[0]
        if not len(s): continue
        g3, r3, id3, gp = grain_of(P[s], q["st"]); G[s] = g3; RR[s] = r3; RN[s] = (q["rnd"] + id3 * .377) % 1; cc = np.array([c[2] if len(c) > 2 and c[2] is not None else (-1, -1, -1) for c in q["st"]["raw"]], F) / 255; ov = cc[id3]; h_ = ov[:, 0] >= 0; CC[s[h_]] = ov[h_]
    for k, m in enumerate(mats):
        for kk in np.unique(kd[[q["mat"] == m for q in pcs]]):
            s = np.nonzero((mt == k) & (kd[pi] == kk))[0]
            if not len(s): continue
            i = pi[s]; t = T(p=P[s], g=G[s], n=N[s], c=CC[s], S=np.cbrt(np.maximum(dm[i, 0], .1) * np.maximum(dm[i, 1], .1) * np.maximum(dm[i, 2], .1)), R=RR[s], r=RN[s], W=dm[i, 1], dim0=dm[i, 0], ax=ax[i]); fnn = o["paint"].get(m) if o.get("paint") and m in o["paint"] else PAINT.get(m, flat)
            if fnn is wood and kk in ("bark", "strand"): fnn = bark
            elif fnn is wood and kk == "tube": fnn = pole
            elif fnn is stone and kk == "tube": fnn = flat
            col[s], h[s] = fnn(t)
    # 붓으로 칠한 요철: 높이의 기울기를 위에서 비추는 빛으로 밝고 어둡게
    hi = np.zeros(Q * Q, F); hi[w] = h; msk = t_.reshape(Q, Q) >= 0; hi = spread(hi, msk, Q)[:, :, 0]; hi = cv2.GaussianBlur(hi, (0, 0), .7); gx, gy = cv2.Sobel(hi, cv2.CV_32F, 1, 0, ksize=3, scale=1 / 8).ravel()[w], cv2.Sobel(hi, cv2.CV_32F, 0, 1, ksize=3, scale=1 / 8).ravel()[w]
    E1, E2 = X[Fc[:, 1]] - X[Fc[:, 0]], X[Fc[:, 2]] - X[Fc[:, 0]]; U = uv.reshape(-1, 3, 2) * Q; U1, U2 = U[:, 1] - U[:, 0], U[:, 2] - U[:, 0]; up = F([-.28, -.22, 1]); Tn = up[None] - fn * (fn @ up)[:, None]; Tn /= np.linalg.norm(Tn, axis=1, keepdims=True) + 1e-6; a11, a12, a22 = (E1 * E1).sum(1), (E1 * E2).sum(1), (E2 * E2).sum(1); d1, d2 = (Tn * E1).sum(1), (Tn * E2).sum(1); dt = a11 * a22 - a12 ** 2 + 1e-12; s1, s2 = (a22 * d1 - a12 * d2) / dt, (a11 * d2 - a12 * d1) / dt; TU = U1 * s1[:, None] + U2 * s2[:, None]; rel = -(gx * TU[tr, 0] + gy * TU[tr, 1]); rel = np.tanh(rel * 1.5)
    # 닳은 모서리: 볼록하게 꺾인 변 가까이
    ed = {}; soft = {k for k, q in enumerate(pcs) if q["kind"] in ("tube", "bark", "leaf", "pad", "moss_on", "sheet", "strand") or q["mat"] in ("Leaf", "Petal", "Moss", "Canopy", "Rope", "Wax")}
    for i, f in enumerate(Fc.tolist()):
        if Pi[i] in soft: continue
        for a, c in ((f[0], f[1]), (f[1], f[2]), (f[2], f[0])): ed.setdefault((a, c) if a < c else (c, a), []).append(i)
    pts, wts = [], []; cen = X[Fc].mean(1)
    for (a, c), fs in ed.items():
        if len(fs) != 2: continue
        i, j = fs; an = math.acos(max(-1, min(1, float(fn[i] @ fn[j]))))
        if an < .42 or float((cen[j] - cen[i]) @ fn[i]) > 0: continue
        A_, B__ = X[a], X[c]; Ln = float(np.linalg.norm(B__ - A_)); n_ = max(2, int(Ln / .09) + 1); pts.append(A_[None] + (B__ - A_)[None] * np.linspace(0, 1, n_, dtype=F)[:, None]); wts.append(np.full(n_, min(1, an / 1.0), F))
    wear = np.zeros(len(w), F)
    if pts and o["wear"]:
        pp, ww = np.ascontiguousarray(np.concatenate(pts), F), np.ascontiguousarray(np.concatenate(wts), F); rw = (np.clip(.020 * dm[pi, 1] + .025, .03, .11) * o.get("wearw", 1)).astype(F); Rm = float(rw.max()) * 2.2; dist, wt = np.empty(len(w), F), np.empty(len(w), F); PP = np.ascontiguousarray(P, F); L.nearest(len(w), ptr(PP), len(pp), ptr(pp), ptr(ww), ctypes.c_float(Rm), ptr(dist), ptr(wt)); nz = fbm(P, 2.2, 3, 81); rr = rw * (1 + 1.1 * nz); wear = (1 - ss(rr * .45, rr * 1.15, dist)) * wt * ss(-.42, .06, nz + .4 * fbm(P, .7, 2, 82)) * o["wear"]
    near, wide, sky = aoT[:, 0], aoT[:, 1], aoT[:, 2]; lum = lambda c: c @ F([.3, .59, .11])
    if st2:
        FL = dict(dict(Rock=.42, Ice=.6, Bone=.6, Dirt=.55, Earth=.55, Wood=.85, Brick=.8), **o.get("flat", {})); fk = F([FL.get(m, 1.0) for m in mats])[mt][:, None]; lc, l0 = lum(col)[:, None], lum(CC)[:, None]; col = np.where(fk < 1, CC * (np.maximum(lc, 1e-4) / np.maximum(l0, 1e-3)) ** fk * .7 + (CC + (col - CC) * fk) * .3, col); sz = np.clip(size_ * .11, .5, 6.5); selflit = np.isin(mt, [k for k, m in enumerate(mats) if m in ("Lava", "Hot", "Pane5", "Glow")]); soft_ = np.isin(mt, [k for k, m in enumerate(mats) if m in ("Snow", "Mirror", "Ash")])
        br = fbm(np.stack([P[:, 0] / sz + .5 * P[:, 2] / sz, P[:, 1] / sz - .4 * P[:, 2] / sz, P[:, 2] / sz * 1.9], 1), 1, 4, 71); b2 = fbm(P / sz * 3.1, 1, 3, 72); nz_ = N[:, 2] + o.get("ltilt", .18) * (-N[:, 1] * .8 - N[:, 0] * .6); lt = ss(-.70, .85, nz_ + o.get("brushy", .26) * br + .14 * b2); lt = lt * .8 + .2 * ss(.38, .60, lt); a_, b__ = o.get("lamp", (.62, 1.34)); cool = o.get("cool", .10); aL, bL = np.where(selflit, 1, np.where(soft_, .84, a_)), np.where(selflit, 1, np.where(soft_, 1.05, b__)); cL = np.where(selflit, 0, cool)[:, None].astype(F)
        col = col * (aL + (bL - aL) * lt)[:, None].astype(F) * ((1 - lt[:, None]) * np.concatenate([1 - cL, 1 - cL * .3, 1 + cL], 1) + lt[:, None] * np.concatenate([1 + cL * .55, 1 + cL * .15, 1 - cL * .5], 1))
    col = col * tn; col = col * (1 + .42 * rel)[:, None]
    z = P[:, 2]; g_ = (1.0 if p.ground else 0.0) * np.exp(-np.maximum(z, 0) / (.055 * size_ + .25)) * ss(-.45, .25, fbm(P, .9, 3, 91)) * o["dirt"]; corner = (1 - near) * ss(-.3, .3, fbm(P, 1.3, 3, 92)) * o["dirt"] * .9; org = np.isin(mt, [k for k, m in enumerate(mats) if m in ("Leaf", "Petal", "Canopy", "Moss", "Wax", "Dark", "Ice", "Snow", "Pic")]); dk = np.clip(g_ + corner, 0, .8) * (~org); col = mx(col, F(o["dirtc"]) / 255 * (.8 + .5 * fbm(P, 2.5, 3, 93))[:, None], dk)
    if o["streak"]: st = fbm(np.stack([P[:, 0] * 1.7, P[:, 1] * 1.7, P[:, 2] * .16], 1), 1, 3, 95); sv = (1 - ss(.35, .75, np.abs(N[:, 2]))) * (~org); col *= (1 - o["streak"] * .34 * ss(.02, .38, st) * sv)[:, None]
    if o["blood"]: bl = fbm(P, .55, 3, 88) + .25 * fbm(P, 3, 3, 89) + .35 * (N[:, 2] - .7); dr = fbm(np.stack([P[:, 0] * 1.6, P[:, 1] * 1.6, P[:, 2] * .2], 1), 1, 2, 87); bm_ = np.maximum(ss(.24, .30, bl), ss(.34, .42, dr) * (np.abs(N[:, 2]) < .5)) * (P[:, 2] > size_ * .22); col = mx(col, F(rgb(84, 34, 26)) * (.8 + .5 * fbm(P, 2, 2, 86))[:, None], bm_ * o["blood"])
    if o.get("stain"):  # 벽을 타고 번진 넓고 부드러운 물때(풀빛)
        q = fbm(np.stack([P[:, 0] * .20, P[:, 1] * .20, P[:, 2] * .075], 1), 1, 4, 98) + .10 * fbm(np.stack([P[:, 0] * 1.1, P[:, 1] * 1.1, P[:, 2] * .12], 1), 1, 3, 99) + .16 * (.5 - z / size_); stw = ss(.02, .36, q) * (1 - ss(.35, .8, N[:, 2])) * (~org) * o["stain"]; col = mx(col, lum(col)[:, None] * F([.80, .86, .58]) * .96, stw)
    if o["moss"]: mo = fbm(P, .55, 4, 96) + .30 * fbm(P, 2.6, 3, 97) + .42 * (N[:, 2] - .35) + .25 * (1 - near) - .02 * np.maximum(z - size_ * .5, 0); mm = ss(.42 - .55 * o["moss"], .56 - .55 * o["moss"], mo) * (~org); mc, mh = moss(T(p=P, c=np.broadcast_to(F(o.get("mossc", (66, 78, 42))) / 255, P.shape))); col = mx(col, mc, mm * .92); wear *= 1 - mm
    if st2:
        hard = np.isin(mt, [k for k, m in enumerate(mats) if m in o.get("hard", ("Rock", "Wood", "Iron", "Ice", "Bone", "Brick", "Mirror"))]); cv_ = iv_[w]; cb = cv_ + .16 * fbm(P / max(.35, size_ * .035), 1, 3, 73) * (cv_ > .05); base_ = o.get("sharp", .26); e1_ = ss(base_ - .02, base_ + .10, cb) * hard; e0_ = ss(base_ - .22, base_ + .02, cb) * hard; up_ = .45 + .55 * ss(-.5, .5, N[:, 2]); ek = o.get("edgek", 1.0) * np.where(np.isin(mt, [k for k, m in enumerate(mats) if m == "Iron"]), .55, 1.0); col = mx(col, np.minimum(1, col * 1.30 + .025), e0_ * .8 * up_ * ek); col = mx(col, np.minimum(1, col * 1.55 + .055), e1_ * .85 * up_ * ek)
        cr_ = ss(.60, .30, near) * o.get("crease", 1.0); col = col * (1 - .45 * cr_ * hard)[:, None]
    else: col = mx(col, np.minimum(1, col * 1.26 + .04), wear * .75)
    kA = o["ao"]; sh = (1 - .70 * kA + .70 * kA * near ** 1.15) * (1 - .64 * kA + .64 * kA * wide) * (.88 + .15 * N[:, 2] + .13 * (sky - .5)); sh = np.clip(sh * 1.12, 0, 1.25)[:, None]; col = col * sh + F(o["shadow"]) / 255 * np.clip(1 - sh, 0, 1) * .42
    if o["glow"] and any(m in p.d for m in ("Glow",)):  # 빛나는 데 둘레로 빛이 번짐
        d = p.d["Glow"]; gp = np.array([sum((d["v"][i] for i in f), Vector()) / len(f) for f in d["f"]], F); gw = np.ones(len(gp), F); Rg = o["glow"][1]; dist, wt = np.empty(len(w), F), np.empty(len(w), F); PP = np.ascontiguousarray(P, F); L.nearest(len(w), ptr(PP), len(gp), ptr(gp), ptr(gw), ctypes.c_float(Rg), ptr(dist), ptr(wt)); col = col + F(o["glow"][0]) / 255 * (ss(0, 1, 1 - dist / Rg) ** 1.6 * wt * o["glow"][2])[:, None] * (.35 + lum(col))[:, None]
    if o["ref"]:  # 시안 그림의 평균색·대비로 옮김
        ft = o["fit"]; lb = cv2.cvtColor(np.clip(col, 0, 1).astype(F)[None], cv2.COLOR_RGB2LAB)[0]; vis = aoT[:, 3] > .06; mu, sd = lb[vis].mean(0), lb[vis].std(0) + 1e-3; rm, rs = F(o["ref"]["m"]) * F([o["gain"], 1, 1]), F(o["ref"]["s"]); k = np.clip(rs / sd, F([.80, .7, .7]), F([1.35, 1.35, 1.35]) if st2 else F([1.15, 1.25, 1.25])); lb = (lb - mu) * (1 + (k - 1) * ft) + mu + (rm - mu) * (1 if ft >= .8 else ft); lb[:, 0] = np.clip(lb[:, 0], 0, 97); keep_ = np.isin(mt, [k for k, m in enumerate(mats) if m in ("Wax", "Petal", "Egg", "FrogEgg", "Quilt", "Ice", "Snow", "Pic")])[:, None] * .75; col = cv2.cvtColor(lb.astype(F)[None], cv2.COLOR_LAB2RGB)[0] * (1 - keep_) + np.clip(col, 0, 1) * .62 * keep_
    pre_l = np.where(selflit, 1.0, o["light"])[:, None].astype(F) * F(o.get("post", (1, 1, 1))) if st2 else None
    if st2: lu = lum(col)[:, None]; c0 = col; col = lu + (col - lu) * (1.0 if o["ref"] else 1.10) * o["sat"]; md = float(np.median(lu)); col = (col - md) * 1.10 * o["cont"] + md; col = np.where(selflit[:, None], c0, col); col = np.clip(col * pre_l, 0, 1)  # def _tone: 불빛(hook)을 칠하기 전에 색조를 끝냄
    if o.get("hook"): col = np.asarray(o["hook"](dict(P=P, N=N, edge=iv_[w] if st2 else None, near=near, wide=wide, sky=sky, m=np.array(mats)[mt], G=G, pc=pi), np.clip(col, 0, 1).astype(F)), F)  # 다 칠한 뒤 덧칠(서리 · 달아오름 · 얼음 속 그림자 …)
    if not st2: lu = lum(col)[:, None]; col = lu + (col - lu) * (1.0 if o["ref"] else 1.10) * o["sat"]; md = float(np.median(lu)); col = (col - md) * 1.10 * o["cont"] + md; col = np.clip(col * o["light"] * F(o.get("post", (1, 1, 1))), 0, 1)
    col = np.clip(col, 0, 1)
    img = np.zeros((Q * Q, 3), F); img[w] = col; img = spread(img, msk, Q); r_ = o.get("brush", max(2, round(.045 * float(np.sqrt(msk.sum() / max(A, 1e-6))))) ); r_ = min(r_, 7); img = img * .35 + kuwa(img, r_) * .65 if r_ > 1 else img; img = cv2.resize(img, (W, W), interpolation=cv2.INTER_AREA) if Q != W else img; bl = cv2.GaussianBlur(img, (0, 0), 1.0); img = np.clip(img + (img - bl) * .35, 0, 1)
    bi = bpy.data.images.new("T_" + p.name, W, W); bi.pixels.foreach_set(np.concatenate([img, np.ones((W, W, 1), F)], 2).astype(F).ravel()); m = bpy.data.materials.new("T_" + p.name); m.use_nodes = True; nt = m.node_tree; tx = nt.nodes.new("ShaderNodeTexImage"); tx.image = bi; bs = nt.nodes["Principled BSDF"]; bs.inputs["Roughness"].default_value = .92; bs.inputs["Specular IOR Level"].default_value = .15; nt.links.new(tx.outputs[0], bs.inputs["Base Color"]); me.materials.append(m)
    ob["img"] = W; ob["fill"] = round(float(msk.mean()), 2); ob["dens"] = round(math.sqrt(msk.sum() / ss_ ** 2 / max(A, 1e-6)), 1); res = [ob]; p._img = img
    for m_ in [m for m in p.d if m in APART]:
        d = p.d[m_]; me2 = bpy.data.meshes.new(f"{p.name}__{m_}"); me2.from_pydata([v[:] for v in d["v"]], [], d["f"]); o2 = bpy.data.objects.new(me2.name, me2); coll.objects.link(o2); mm = bpy.data.materials.new(m_); mm.use_nodes = True; b2 = mm.node_tree.nodes["Principled BSDF"]; c = np.mean([c[:3] for c in d["c"]], 0) / 255; b2.inputs["Base Color"].default_value = (*(c ** 2.2), 1); b2.inputs["Alpha"].default_value = .28 if m_ == "Pane" else 1; o2["col"] = [round(float(x) * 255) for x in c]
        if m_ == "Glow": b2.inputs["Emission Color"].default_value = (*(c ** 2.2), 1); b2.inputs["Emission Strength"].default_value = 1.0
        me2.materials.append(mm); res.append(o2)
    return res


def kuwa(img, r):  # 가장자리는 살리고 잔점은 색면으로 뭉갬
    k = r + 1; H, W = img.shape[:2]; g = img @ F([.3, .59, .11]); best = np.full((H, W), 9, F); out = img.copy(); m = cv2.boxFilter(img, -1, (k, k), borderType=cv2.BORDER_REPLICATE); m1 = cv2.boxFilter(g, -1, (k, k), borderType=cv2.BORDER_REPLICATE); v = cv2.boxFilter(g * g, -1, (k, k), borderType=cv2.BORDER_REPLICATE) - m1 * m1; d = r // 2 + r % 2; tot = np.zeros((H, W), F); acc = np.zeros_like(img)
    for dx, dy in ((-d, -d), (d, -d), (-d, d), (d, d), (0, -d), (0, d), (-d, 0), (d, 0)): M_ = F([[1, 0, -dx], [0, 1, -dy]]); mm = cv2.warpAffine(m, M_, (W, H), borderMode=cv2.BORDER_REPLICATE); vv = np.maximum(cv2.warpAffine(v, M_, (W, H), borderMode=cv2.BORDER_REPLICATE), 0); w = 1 / (1e-5 + vv) ** 3; tot += w; acc += mm * w[:, :, None]
    return acc / tot[:, :, None]


def board(groups, path, cols=5, cell=460, cam=None, spp=14):
    cam = cam or tuple(float(x) for x in os.environ.get("CAM", "-.42,-1,.42").split(","))
    """이미 만든 물건 묶음(이름 → 오브젝트들)을 한 장에 줄 세워 그림"""
    for m in bpy.data.materials:  # 게임처럼 면의 뒤쪽은 안 보이게
        if not m.use_nodes or m.get("cull"): continue
        t = m.node_tree; o_ = next((x for x in t.nodes if x.type == "OUTPUT_MATERIAL"), None)
        if not o_ or not o_.inputs[0].is_linked: continue
        g, tr, mx_ = t.nodes.new("ShaderNodeNewGeometry"), t.nodes.new("ShaderNodeBsdfTransparent"), t.nodes.new("ShaderNodeMixShader"); src = o_.inputs[0].links[0].from_socket; t.links.new(g.outputs["Backfacing"], mx_.inputs[0]); t.links.new(src, mx_.inputs[1]); t.links.new(tr.outputs[0], mx_.inputs[2]); t.links.new(mx_.outputs[0], o_.inputs[0]); m["cull"] = 1
    sc = bpy.context.scene; names = list(groups); rows = math.ceil(len(names) / cols); d = Vector(cam).normalized(); rot = (-d).to_track_quat("-Z", "Y").to_matrix(); rt, up = rot @ Vector((1, 0, 0)), rot @ Vector((0, 1, 0))
    for k, n in enumerate(names):
        vs = np.concatenate([np.array([v.co[:] for v in o.data.vertices]) for o in groups[n]]); X = vs @ np.array(rt); Y = vs @ np.array(up); e = max(np.ptp(X), np.ptp(Y)); q = .90 / e; c = np.array(rt) * (X.max() + X.min()) / 2 + np.array(up) * (Y.max() + Y.min()) / 2 + np.array(d) * (vs @ np.array(d)).mean()
        for o in groups[n]: o.scale = (q,) * 3; o.location = rt * (k % cols) - up * (k // cols) - Vector(c * q)
    ca = bpy.data.objects.new("c", bpy.data.cameras.new("c")); sc.collection.objects.link(ca); sc.camera = ca; ca.data.type = "ORTHO"; ca.data.sensor_fit = "HORIZONTAL"; ca.data.ortho_scale = cols; ca.location = rt * (cols - 1) / 2 - up * (rows - 1) / 2 + d * 60; ca.data.clip_end = 200; ca.rotation_euler = rot.to_euler(); R3 = rot.to_4x4()
    for loc, e in (((-.6, .9, .75), 2.5), ((.9, .15, .5), .7)): l = bpy.data.objects.new("l", bpy.data.lights.new("l", "SUN")); l.data.energy = e; l.data.angle = .15; l.rotation_euler = (-(rot @ Vector(loc))).to_track_quat("-Z", "Y").to_euler(); sc.collection.objects.link(l)
    w = bpy.data.worlds.new("w"); sc.world = w; w.use_nodes = True; w.node_tree.nodes["Background"].inputs[0].default_value = (.30, .30, .33, 1); w.node_tree.nodes["Background"].inputs[1].default_value = 1.0
    sc.render.film_transparent = True; sc.render.engine = "CYCLES"; sc.cycles.samples = spp; sc.cycles.use_denoising = False; sc.cycles.max_bounces = 1; sc.cycles.transparent_max_bounces = 12; sc.render.resolution_x, sc.render.resolution_y = cols * cell, rows * cell; sc.view_settings.view_transform = "Standard"; sc.render.filepath = path; sc.render.image_settings.file_format = "JPEG" if path.endswith("jpg") else "PNG"; sc.render.image_settings.quality = 93; bpy.ops.render.render(write_still=True)
