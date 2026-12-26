# 5층 대마경 소품을 블렌더로 직접 만드는 도구(시안 assets/floor5/5층_시안_*.jpg 의 번호). 재료 함수는 floor4_props.py 까지의 것을 그대로 씀
#   굽기 python3 tools/floor5_paint.py <폴더> <이름,…> → merge → 올리기 → tools/floor5_kit.luau
# 절벽 판 = 폭 28(칸 사이 길 하나) · 앞 = -Y · 벽 선 = y 0(뒤는 지형 속) · 바닥 = z 0. 꼭대기는 지형(46)보다 높이 솟아 들쭉날쭉
import sys, os, math, random
_h5 = os.path.dirname(os.path.abspath(__file__)); _s4 = open(os.path.join(_h5, "floor4_props.py"), encoding="utf-8").read()
exec(compile(_s4, "floor4_props", "exec"))
PROPS.clear(); LOOK5 = {}; LOW = float(os.environ.get("F5_LOW", 0))  # F5_LOW=.2 = 먼 자리용 모형: 같은 모양을 면 2할로 다시 빚고 256 그림으로 따로 구움(12-26: 다 구운 모형의 면을 줄이면 그림이 찢어져 가까이서 흉했음)
BLK, BLK_L = (62, 58, 58), (92, 86, 84); WAIL, WAIL_D = (74, 98, 124), (46, 62, 82); FICE, FICE_D = (150, 184, 196), (104, 138, 152); SLT, SLT_L = (92, 82, 108), (126, 116, 142); ASHC, ASHC_L = (150, 145, 138), (186, 180, 172); MOSSB = (92, 82, 66)
_w = _pb.worley; _n = _pb.fbm


# ════════ 덩어리를 식으로 빚는 도구 ════════
def contour5(D, field, lo, h):
    S = D < 0; nz, ny, nx = D.shape; P, N, C, Q = [], [], [], []; eps = h * .12; ev = lambda A: np.asarray(field(A[:, 0], A[:, 1], A[:, 2]), _F)
    for ax, (dz, dy, dx) in enumerate(((0, 0, 1), (0, 1, 0), (1, 0, 0))):
        a, b = D[:nz - dz, :ny - dy, :nx - dx], D[dz:, dy:, dx:]; k, j, i = np.nonzero((a < 0) != (b < 0)); d0, d1 = a[k, j, i], b[k, j, i]; t = d0 / (d0 - d1 + 1e-12); p = np.stack([i + t * dx, j + t * dy, k + t * dz], 1).astype(_F) * h + lo.astype(_F); P.append(p); C.append(np.stack([k, j, i], 1)); Q.append((np.full(len(k), ax), d0 < 0))
    p = np.concatenate(P); f0 = ev(p); g = np.stack([ev(p + np.eye(3, dtype=_F)[a] * eps) - f0 for a in range(3)], 1); g /= np.linalg.norm(g, axis=1, keepdims=True) + 1e-9; c = np.concatenate(C); ax = np.concatenate([q[0] for q in Q]); ins = np.concatenate([q[1] for q in Q])
    off = {0: ((-1, -1, 0), (-1, 0, 0), (0, 0, 0), (0, -1, 0)), 1: ((-1, 0, -1), (0, 0, -1), (0, 0, 0), (-1, 0, 0)), 2: ((0, -1, -1), (0, -1, 0), (0, 0, 0), (0, 0, -1))}; quad = np.empty((len(p), 4), np.int64)
    for a in range(3): m = ax == a; quad[m] = np.stack([((c[m, 0] + o[0]) * ny + c[m, 1] + o[1]) * nx + c[m, 2] + o[2] for o in off[a]], 1)
    ok = np.where(ax[:, None] == np.array([2, 1, 0]), True, c > 0).all(1); quad[~ins] = quad[~ins][:, ::-1]; ids, inv = np.unique(quad.ravel(), return_inverse=True); inv = inv.reshape(-1, 4); n = len(ids); w = np.bincount(inv.ravel(), minlength=n).astype(float); p4, g4 = np.repeat(p, 4, 0).astype(float), np.repeat(g, 4, 0).astype(float); ii = inv.ravel(); mp = np.stack([np.bincount(ii, p4[:, a], n) for a in range(3)], 1) / w[:, None]
    A = np.zeros((n, 3, 3)); B = np.zeros((n, 3)); dd = (g4 * (p4 - mp[ii])).sum(1)
    for a in range(3):
        B[:, a] = np.bincount(ii, g4[:, a] * dd, n)
        for b in range(3): A[:, a, b] = np.bincount(ii, g4[:, a] * g4[:, b], n)
    A += np.eye(3) * (.05 * w)[:, None, None]; x = np.linalg.solve(A, B[:, :, None])[:, :, 0]; ck, cj, ci = ids // (nx * ny), (ids // nx) % ny, ids % nx; cc = np.stack([ci + .5, cj + .5, ck + .5], 1) * h + lo; x = np.clip(mp + x, cc - h * .55, cc + h * .55); return x, inv[ok]
def reduce5(X, f, tris):  # 면 줄이기(12-26 2차): 블렌더의 줄이기는 면이 겹쳐 만나는 데서 멈춰 목표의 두세 배가 남고 모양이 구겨짐 → meshoptimizer 로 목표 수까지 고르게(pip install meshoptimizer)
    import ctypes as ct
    from meshoptimizer._loader import lib
    F = lib.meshopt_simplify; F.restype = ct.c_size_t; z = ct.c_size_t; fp, ip = ct.POINTER(ct.c_float), ct.POINTER(ct.c_uint); F.argtypes = [ip, ip, z, fp, z, z, z, ct.c_float, ct.c_uint, fp]
    P = np.ascontiguousarray(np.asarray(X, np.float32)); q = np.asarray(f, np.uint32); a, c = np.linalg.norm(P[q[:, 0]] - P[q[:, 2]], axis=1), np.linalg.norm(P[q[:, 1]] - P[q[:, 3]], axis=1); I = np.ascontiguousarray(np.where((a <= c)[:, None], q[:, [0, 1, 2, 0, 2, 3]], q[:, [0, 1, 3, 1, 2, 3]]).ravel()); out = np.zeros_like(I); e = ct.c_float(0)
    k = F(out.ctypes.data_as(ip), I.ctypes.data_as(ip), len(I), P.ctypes.data_as(fp), len(P), 12, int(tris) * 3, .25, 0, ct.byref(e)); T = out[:k].reshape(-1, 3); u, inv = np.unique(T, return_inverse=True); return P[u].astype(float).tolist(), inv.reshape(-1, 3).tolist()
def solid5(X, f, size):  # 덩이마다 부피를 재어, 속에 갇힌 빈 데(뒤집힌 것)와 떨어져 나온 부스러기를 뺌: 안 보이는 데에 면을 쓰지 않게(면을 줄이기 전에)
    from scipy.sparse import coo_matrix
    from scipy.sparse.csgraph import connected_components
    f = np.asarray(f, np.int64); n = len(X); m = f.shape[1]; e = np.concatenate([f[:, [k, (k + 1) % m]] for k in range(m)]); c, lab = connected_components(coo_matrix((np.ones(len(e), np.int8), (e[:, 0], e[:, 1])), (n, n)), directed=False)
    if c < 2: return f
    lf = lab[f[:, 0]]; P = np.asarray(X, float); v = sum((np.cross(P[f[:, 0]], P[f[:, k]]) * P[f[:, k + 1]]).sum(1) for k in range(1, m - 1)); vol_ = np.bincount(lf, v, minlength=c) / 6; lo = np.full((c, 3), 1e9); hi = np.full((c, 3), -1e9); np.minimum.at(lo, lab, P); np.maximum.at(hi, lab, P); ok = (np.linalg.norm(hi - lo, axis=1) > size) & (vol_ > 0)
    return f[ok[lf]] if ok.any() else f
def vol(p, lo, hi, h, field, tris, col, mat="Rock", drop=None, zcut=None, kind="clay", face_col=None):  # field(X, Y, Z) < 0 = 속. drop(면 가운데, 법선) = 뺄 면(벽 속)
    if LOW: tris = max(150, int(tris * LOW))
    lo, hi = np.array(lo, float), np.array(hi, float); n = np.ceil((hi - lo) / h).astype(int) + 1; Zg, Yg, Xg = np.meshgrid(*(lo[a] + np.arange(n[a], dtype=_F) * h for a in (2, 1, 0)), indexing="ij"); D = np.asarray(field(Xg, Yg, Zg), _F)
    for a in range(3): s0, s1 = [slice(None)] * 3, [slice(None)] * 3; s0[a], s1[a] = 0, -1; D[tuple(s0)] = np.maximum(D[tuple(s0)], .3); D[tuple(s1)] = np.maximum(D[tuple(s1)], .3)
    X, f = contour5(D, field, lo, h)
    f = solid5(X, f, max(6.5 * h, .10 * float(np.max(hi - lo))) if LOW else 6.5 * h); vs, fs = reduce5(X, f, tris); vs = [Vector(q) for q in vs]
    if drop or zcut is not None:
        keep = []
        for g in fs:
            a, b, c = vs[g[0]], vs[g[1]], vs[g[2]]; m = (a + b + c) / 3; nn = (b - a).cross(c - a); nn = nn.normalized() if nn.length > 1e-9 else V(0, 0, 1)
            if (drop and drop(m, nn)) or (zcut is not None and max(a.z, b.z, c.z) < zcut): continue
            keep.append(g)
        fs = keep
    p.raw(mat, vs, fs, [face_col(vs, g) if face_col else col for g in fs], True); "pc" in p.__dict__ and p.pc[-1].update(kind=kind); return vs, fs
def side5(X, Y, Z, w, o):  # 벽 판의 양옆(12-26 밤): 칼로 자른 면이면 이웃과 단이 질 때 곧은 세로줄이 보임 → 부서진 바위 옆면처럼 이웃 판 속으로 0~1.5 파고들게
    X, Y, Z = np.broadcast_arrays(X, Y, Z); D = np.abs(X) - _F(w + .45); i = np.abs(X) > w - 1.2
    if i.any(): D = D.astype(_F); D[i] -= np.clip(.7 + facets(np.sign(X[i]) * _F(9.3), Y[i], Z[i], (.21, .21, .14), o + 31, .9, 2.0, 0, seed=27), 0, 1.5).astype(_F)
    return D
def sided(h=None, k=.5):  # 판의 옆구리는 그늘지게: 모서리 닳은 자국이 이음매를 따라 밝은 줄로 남지 않도록 다 칠한 뒤에 누름
    def f(e, c):
        c = h(e, c) if h else c; m = _pb.ss(13.4, 15.2, np.abs(e["P"][:, 0])) * (.45 + .55 * _pb.ss(.35, .85, np.abs(e["N"][:, 0]))); return c * (1 - k * m)[:, None]
    return f
def inner5(h, a=9.5, b=12.0): return lambda e, c: _pb.mx(c, h(e, c), _pb.ss(b, a, np.abs(e["P"][:, 0])))  # 판 가운데에만: 옆구리의 달아오른 금이 이음매에서 붉은 줄로 새던 것
def pts3(X, Y, Z, s=(1, 1, 1), o=0.0): return np.stack([X.ravel() * s[0] + o, Y.ravel() * s[1] + o * .7, Z.ravel() * s[2] + o * 1.3], 1).astype(_F)
def knap(q, jit=.95, tilt=.55, hg=.35, seed=0): q = np.ascontiguousarray(q, _F); n = len(q); a, b, e = (np.empty(n, _F) for _ in range(3)); _pb.L.knap(n, _pb.ptr(q), _pb.ctypes.c_float(jit), _pb.ctypes.c_float(tilt), _pb.ctypes.c_float(hg), seed, _pb.ptr(a), _pb.ptr(b), _pb.ptr(e)); return a, b, e
def facets(X, Y, Z, s, o=0.0, a=1.0, b=1.2, crack=.4, w=.10, wob=.45, seed=5):  # 깨진 면: 우묵하게 떨어져 나간 면들이 날카로운 능선에서 만남 + 드문 깊은 금
    q = pts3(X, Y, Z, s, o); q = q + wob * .35 * np.stack([_n(q, .8, 2, seed + 1), _n(q, .8, 2, seed + 2), _n(q, .8, 2, seed + 3)], 1); v, i, e = knap(q, tilt=.30, hg=.30, seed=seed); r = (.33 - v) * b * 1.15 + (i - .5) * a * .20
    if crack: d1, d2, _, _ = _w(q * .62 + 3.1, 1, 1, seed + 7); r = r + crack * 1.1 * (1 - _pb.ss(w * .25, w * .8, d2 - d1)) * _pb.ss(-.05, .12, _n(q, .45, 2, seed + 9))
    return r.reshape(X.shape)
def grain3(X, Y, Z, s, o=0.0, oc=3, seed=9): return _n(pts3(X, Y, Z, s, o), 1, oc, seed).reshape(X.shape)
def smin(a, b, k): h = np.clip(.5 + .5 * (b - a) / k, 0, 1); return b * (1 - h) + a * h - k * h * (1 - h)


def pillars(R, W, D, top, w=(3.4, 7.4), step=.55, lean=.05, foot=0, dmin=.18, ledge=0, lz=(13, 38)):  # 절벽을 이루는 돌기둥들(위에서 본 앞면 = 세모지게)
    P, x = [], -W / 2 - 1.5; k = 0
    while x < W / 2 + 1.5:
        q = R.uniform(*w); a, b = x, x + q; e = min(1, (W / 2 + 2.5 - abs((a + b) / 2)) / 4.5); dd = D * (dmin + (1 - dmin) * R.random() ** .8) * (.45 + .55 * max(0, e)); m = lerp(a, b, R.uniform(.25, .75))
        P.append(dict(a=a - .5, b=b + .5, m=m, d=(dd * R.uniform(.55, .9), dd, dd * R.uniform(.55, .9)), top=R.uniform(*top) - (3 if k % 3 == 1 else 0), sx=R.uniform(-.9, .9), sy=R.uniform(.1, .8), lean=R.uniform(-lean, lean), step=[(R.uniform(8, top[0] - 6), R.uniform(.25, .55) * dd)] if R.random() < step else [], tilt=R.uniform(.0, .055))); x = b; k += 1
    for q in range(ledge): c = lerp(-W / 2 + 4, W / 2 - 4, (q + R.uniform(.2, .8)) / ledge); r = R.uniform(3.2, 5.4); d = D * R.uniform(.92, 1.2); P.append(dict(a=c - r, b=c + r, m=c + R.uniform(-2, 2), d=(d * R.uniform(.7, .95), d, d * R.uniform(.7, .95)), top=R.uniform(*lz), sx=R.uniform(-.25, .25), sy=R.uniform(-.05, .25), lean=R.uniform(-.03, .03), step=[(R.uniform(5, lz[0] - 2), d * .28)] if R.random() < .5 else [], tilt=R.uniform(.0, .03)))
    for _ in range(foot): c = R.uniform(-W / 2 + 3, W / 2 - 3); q = R.uniform(2, 4); d = D * R.uniform(.9, 1.15); P.append(dict(a=c - q, b=c + q, m=c + R.uniform(-1, 1), d=(d * .6, d, d * .6), top=R.uniform(3, 13), sx=R.uniform(-.8, .8), sy=R.uniform(.5, 1.6), lean=R.uniform(-.1, .1), step=[], tilt=R.uniform(.05, .16)))
    return P
def pillar_field(P, back=3.0, k=.25, W=28, body=(1.4, 47.5)):  # body = 뒤판(두께, 높이): 기둥 사이로 하늘이 비치지 않게
    def f(X, Y, Z):
        D = np.maximum.reduce([np.abs(X) - W / 2 - .45, -Y - body[0], Y - back, Z - body[1] - (body[2] if len(body) > 2 else 1.6) * np.sin(X * .7)]).astype(_F)
        for c in P:
            x = X - c["lean"] * Z; y = -(Y); a, b, m = c["a"], c["b"], c["m"]; d1, d2, d3 = c["d"]; sb = 0
            for zs, ds in c["step"]: sb = sb + ds * _pb.ss(zs - .8, zs + .8, Z + .35 * (x - m))
            y = y + sb + c["tilt"] * Z
            def pl(xa, ya, xb, yb): nx, ny = -(yb - ya), xb - xa; L_ = math.hypot(nx, ny); return ((x - xa) * nx + (y - ya) * ny) / L_
            g = np.maximum.reduce([a - x, x - b, pl(a, d1, m, d2), pl(m, d2, b, d3), Y - back, (Z - (c["top"] + c["sx"] * (x - m) - c["sy"] * (y + 2))) * .8]); D = smin(D, g, k)
        return D
    return f
def prism5(p, R, x, y, r_, top, lean=(0, 0), tap=.25, zb=-3, n=5, ro=0.0, sl=(0, 0), cuts=5, depth=(.03, .14), bevel=.06, col=BLK, mat="Rock", sq=1.0, jit=.14, mid=1, var=.05, flat=.0):  # 밑이 n각형인 기둥을 평면으로 깎고 모서리를 다듬음
    import bmesh
    h = top - zb; bm = bmesh.new(); pts = []
    for lv in [0] + [R.uniform(.25, .75) for _ in range(mid)] + [1]:
        q = r_ * (1 - tap * lv ** (1.0 if tap < .6 else 1.15)) * (1.06 if lv in (0, 1) else 1.12); tw = R.uniform(-.12, .12)
        for i in range(n): a = ro + TAU * i / n + tw + R.uniform(-.5, .5) * jit * 2; k = 1 + R.uniform(-jit, jit); X_, Y_ = math.cos(a) * q * k, math.sin(a) * q * k * sq; pts.append(V(X_ + lean[0] * h * lv, Y_ + lean[1] * h * lv, h * lv + ((sl[0] * X_ + sl[1] * Y_) if lv == 1 else 0)))
    vs = [bm.verts.new(q) for q in pts]; g = bmesh.ops.convex_hull(bm, input=vs); [bm.verts.remove(v) for v in list(bm.verts) if not v.link_faces]
    for _ in range(cuts):
        a = R.uniform(0, TAU); nz = R.uniform(-.12, .75) * (1 - flat); nn = V(math.cos(a), math.sin(a), nz).normalized(); d_ = [v.co.dot(nn) for v in bm.verts]; lo, hi = min(d_), max(d_); rr = min(hi - lo, r_ * 2.2)
        g = bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=nn * (hi - rr * R.uniform(*depth)), plane_no=nn, clear_outer=True, dist=1e-4); es = [e for e in g["geom_cut"] if isinstance(e, bmesh.types.BMEdge)]
        if es:
            try: bmesh.ops.edgeloop_fill(bm, edges=es)
            except Exception: bmesh.ops.holes_fill(bm, edges=es)
    bmesh.ops.dissolve_limit(bm, angle_limit=.14, verts=bm.verts[:], edges=bm.edges[:]); bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=r_ * .05); bmesh.ops.dissolve_degenerate(bm, dist=1e-3, edges=bm.edges[:]); bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:]); lay = bm.faces.layers.int.new("edge")
    if bevel:
        es = [e for e in bm.edges if len(e.link_faces) == 2 and e.calc_face_angle(0) > .34]; g = bmesh.ops.bevel(bm, geom=es, offset=bevel * r_, offset_type="OFFSET", segments=1, affect="EDGES", clamp_overlap=True)
        for f in g["faces"]: f[lay] = 1
    bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 4]); p.bm(mat, bm, at(x, y, zb), col, var=var)
def col5(p, R, x, y, r_, top, lean=(0, 0), tap=.12, zb=-3, sq=.85, seg=2.3, jog=.16, tip=0.0, bevel=0.0, col=BLK, mat="Rock", cuts=4, n=(5, 7), sl=.45, k0=1.0):  # 토막토막 어긋나게 쌓인 돌기둥: 마디마다 굵기 · 자리 · 돌림이 달라 울퉁불퉁함
    z, h = zb, top - zb; ro = R.uniform(0, 6)
    while z < top - .02:
        t = (z - zb) / h; w = r_ * (1 - tap * t); L_ = w * seg * R.uniform(.55, 1.5); L_ = top - z if top - z - L_ < w * .9 else L_; last = z + L_ >= top - .02; q = w * (R.uniform(.88, 1.12) if t else k0); ro += R.uniform(-.35, .35)
        prism5(p, R, x + lean[0] * (z - zb) + R.uniform(-jog, jog) * w, y + lean[1] * (z - zb) + R.uniform(-jog, jog) * w * .8, q, z + L_, (lean[0] + R.uniform(-.05, .05), lean[1] + R.uniform(-.03, .05)), (R.uniform(.05, .22) if not last or not tip else tip), z - w * .30, R.randint(*n), ro, (R.uniform(-sl, sl), R.uniform(-sl * .2, sl)), cuts=cuts, depth=(.04, .20), bevel=bevel, col=tint(col, R.uniform(.88, 1.14)), mat=mat, sq=sq, jit=.13, mid=1); z += L_
def boulder5(p, R, c, d, n=30, cuts=6, col=BLK, mat="Rock", bevel=.03, m=None, bumps=0, flat=.25):  # 여러 면으로 깎인 바윗덩이: 타원체 위 점들의 볼록껍질을 깎음
    import bmesh
    bm = bmesh.new(); pts = []; tr = 0
    while len(pts) < n and tr < 4000:
        tr += 1; q = V(R.gauss(0, 1), R.gauss(0, 1), R.gauss(0, 1)).normalized()
        if all((q - w).length > 1.9 / math.sqrt(n) for w in pts): pts.append(q)
    [bm.verts.new((q.x * d[0] * (1 + .12 * noise.noise(q * 1.3 + V(n, 3, 1))), q.y * d[1], max(-flat * d[2] * 2, q.z * d[2]))) for q in pts]; bmesh.ops.convex_hull(bm, input=bm.verts[:]); [bm.verts.remove(v) for v in list(bm.verts) if not v.link_faces]; k = min(d)
    for _ in range(cuts):
        nn = V(R.gauss(0, 1), R.gauss(0, 1), R.gauss(.1, .7)).normalized(); d_ = [v.co.dot(nn) for v in bm.verts]; hi = max(d_); g = bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=nn * (hi - k * R.uniform(.06, .26)), plane_no=nn, clear_outer=True, dist=1e-4); es = [e for e in g["geom_cut"] if isinstance(e, bmesh.types.BMEdge)]
        if es:
            try: bmesh.ops.edgeloop_fill(bm, edges=es)
            except Exception: bmesh.ops.holes_fill(bm, edges=es)
    bmesh.ops.dissolve_limit(bm, angle_limit=.22, verts=bm.verts[:], edges=bm.edges[:]); bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=k * .05); bmesh.ops.dissolve_degenerate(bm, dist=1e-3, edges=bm.edges[:]); bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:]); lay = bm.faces.layers.int.new("edge")
    if bevel:
        g = bmesh.ops.bevel(bm, geom=[e for e in bm.edges if len(e.link_faces) == 2 and e.calc_face_angle(0) > .40], offset=bevel * k, offset_type="OFFSET", segments=1, affect="EDGES", clamp_overlap=True)
        for f in g["faces"]: f[lay] = 1
    bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 4]); M = m or Matrix(); p.bm(mat, bm, at(*c) @ M, col, var=.05)
    for _ in range(bumps):
        q = R.choice(pts); s_ = R.uniform(.28, .5); boulder5(p, R, (c[0] + q.x * d[0] * .78, c[1] + q.y * d[1] * .78, c[2] + max(-.5, q.z) * d[2] * .78), (d[0] * s_, d[1] * s_, d[2] * s_ * R.uniform(.7, 1.1)), max(12, n // 2), 3, tint(col, R.uniform(.88, 1.12)), mat, bevel, None, 0, .4)
BACK = lambda m, n: (n.y > .55 and m.z < 45 and m.y > 1.2) or m.z < -.9 or (m.y > 2.2 and m.z < 44)  # 지형에 파묻히는 뒷면


# ════════ 절벽 네 가지(협곡마다) ════════
def rows5(p, R, W, rows, col=BLK, mat="Rock", back=(1.6, 47), **k):  # 기둥을 줄줄이 세워 만든 절벽. rows = [(y 가운데, 폭 범위, 꼭대기 범위, 앞뒤 납작함, 기울기, 빠질 확률)]
    p.chunk((W + 1.0, 4.6, back[1] + 3), at(0, 1.0, (back[1] - 3) / 2), cuts=0, bevel=0, jit=0, base=False, rough=0, col=tint(col, .8), mat=mat)
    for y, ws, tops, sq, ln, skip in rows:
        x = -W / 2 - .4
        while x < W / 2 - .8:
            w = R.uniform(*ws); w = min(w, W / 2 + .4 - x) if W / 2 - x < ws[0] * 1.6 else w; c = x + w / 2; x += w * .84
            if R.random() < skip: continue
            t = R.uniform(*tops); col5(p, R, c, y + R.uniform(-.7, .7), w * .60, t, (R.uniform(-ln, ln), R.uniform(0, ln * 1.4)), R.uniform(.04, .16), -3, sq, col=col, mat=mat, **k)
def hellwall(p, seed, W=28, D=7.6, top=(47, 61), tris=3150):  # 19 새까만 화산 절벽: 각진 큰 바윗덩이가 층층이 어긋나 턱을 이룸 · 깊은 금(12-26 2차: 서리 벽과 같은 방법)
    R = random.Random(seed); F_ = blocks5(wallrows(R, W, (((5.6, 9.6), -.7, top, (3.3, 4.5), 0), ((5.0, 9.0), -3.8, (20, 46), (2.6, 3.5), .15), ((4.6, 8.4), -5.7, (9, 24), (2.1, 2.8), .20), ((3.2, 6.4), -7.1, (2.6, 8.5), (1.7, 2.3), .26)), yaw=13, tilt=2.2, seg=(7, 16), rd=(.25, .5), ch=(1.36, 1.62), tp=.07), .12); o = seed * 3.7
    vol(p, (-W / 2 - 2.3, -D - 3.2, -1.4), (W / 2 + 2.3, 3.4, top[1] + 5), .46, lambda X, Y, Z: np.maximum(F_(X, Y, Z) + 1.25 * facets(X, Y, Z, (.125, .125, .090), o, .9, 2.0, .55, .06) + .34 * facets(X, Y, Z, (.34, .34, .24), o + 9, .4, 1.0, 0, seed=15), np.maximum(side5(X, Y, Z, W / 2, o), Y - 3)), tris, BLK, drop=BACK)
def strip5(p, pts, w, col, mat="Moss", up=(0, -1, 0)):  # 가는 띠 한 가닥(양면, 끝이 뾰족)
    vs, fs = [], []; n = len(pts)
    for i, q in enumerate(pts): d = (Vector(pts[min(i + 1, n - 1)]) - Vector(pts[max(i - 1, 0)])).normalized(); sd = d.cross(Vector(up)); sd = sd.normalized() if sd.length > .05 else V(1, 0, 0); k = w * (1 - .85 * i / (n - 1)) / 2; vs += [Vector(q) + sd * k, Vector(q) - sd * k]
    for i in range(n - 1): f = [i * 2, i * 2 + 1, i * 2 + 3, i * 2 + 2]; fs += [f, f[::-1]]
    p.raw(mat, vs, fs, [tint(col, U(p, .85, 1.15))] * len(fs))
def mossy(p, n, seed, zr=(3, 41), col=MOSSB, W=26, D=10.5, L=(.8, 3.4), k=1.0, dens=1.0):  # 턱에 덮여 늘어진 마른 이끼: 위에서 내려다본 턱을 찾아 가닥을 얹고 가장자리로 흘림
    R = random.Random(seed); t = p.tree(["Rock"]); down = V(0, 0, -1); spots, tries = [], 0
    while len(spots) < n and tries < 900:
        tries += 1; x, y = R.uniform(-W / 2, W / 2), R.uniform(-D, -1.5); h = t.ray_cast(V(x, y, zr[1] + 1), down)
        if h[0] and h[1].z > .5 and h[0].z > zr[0] and all((h[0] - q).length > 3.4 for q in spots): spots.append(h[0].copy())
    for c in spots:
        r = R.uniform(1.4, 2.8) * k; ed = c.y
        while ed > c.y - 5:
            g = t.ray_cast(V(c.x, ed - .25, c.z + 1.2), down)
            if not g[0] or g[0].z < c.z - 1.0: break
            ed -= .25
        for _ in range(int(R.randint(20, 30) * dens)):  # 얹힌 가닥
            a = R.uniform(0, TAU); q = V(c.x + R.uniform(-r, r) * 1.2, lerp(ed, c.y + .8, R.random()), c.z + 2); g = t.ray_cast(q, down)
            if not g[0] or abs(g[0].z - c.z) > 1.4: continue
            l = R.uniform(.7, 1.7) * k; d = V(math.cos(a), math.sin(a), 0); e = g[0] + V(0, 0, .10); strip5(p, [e - d * l * .5, e + V(0, 0, R.uniform(.12, .5)), e + d * l * .5 + V(0, 0, R.uniform(-.1, .2))], R.uniform(.22, .42) * k, tint(col, R.uniform(.7, 1.35)), up=(0, 0, 1))
        for _ in range(int(R.randint(13, 22) * dens)):  # 늘어진 가닥
            x = c.x + R.uniform(-r, r) * 1.25; g = t.ray_cast(V(x, ed + .5, c.z + 2), down); z0 = g[0].z if g[0] and abs(g[0].z - c.z) < 1.4 else c.z; l = lerp(L[0], L[1], R.random() ** 1.6) * k; f = t.ray_cast(V(x, -30, z0 - l * .6), V(0, 1, 0)); y1 = min(ed, f[0].y if f[0] else ed) - R.uniform(.08, .3); dx = R.uniform(-.35, .35)
            strip5(p, [V(x, ed + .6, z0 + .16), V(x + dx * .4, y1 + .05, z0 + .05), V(x + dx, y1, z0 - l * .55), V(x + dx * 1.7, y1 - .03, z0 - l)], R.uniform(.24, .44) * k, tint(col, R.uniform(.65, 1.3)))
def twig(p, x, y, z, h, seed, col=(40, 36, 34), n=5, w=.10):  # 턱에 붙은 마른 가지
    R = random.Random(seed)
    def br(a, d, l, r, k):
        pts = [Vector(a)]
        for i in range(3): d = (d + V(R.uniform(-.35, .35), R.uniform(-.35, .35), R.uniform(-.1, .3))).normalized(); pts.append(pts[-1] + d * l / 3)
        p.tube(pts, [r, r * .75, r * .5, r * .22], sides=4, col=col, mat="Wood")
        if k: [br(pts[i], (d + V(R.uniform(-1, 1), R.uniform(-1, 1), R.uniform(-.1, .6))).normalized(), l * R.uniform(.45, .7), r * .6, k - 1) for i in (1, 2, 3)[:R.randint(2, 3)]]
    [br((x, y, z - .3), V(R.uniform(-.8, .8), R.uniform(-.6, .4), 1).normalized(), h * R.uniform(.7, 1), w * h * .32, 2) for _ in range(n)]
def only(p, mats):  # 한 모형에서 몇 가지 재질만 남김(이끼만 · 조각만 따로 구울 때: 자리는 절벽 판과 같음)
    pc = []
    for q in p.pc:
        if q["mat"] in mats: pc.append(q)
    p.pc = pc; [p.d.pop(m) for m in list(p.d) if m not in mats]
def walls(name, seeds, make, moss=None, **look):  # 같은 식으로 여러 장(A, B, C …)
    for i, s in enumerate(seeds):
        k = "ABCDE"[i]
        def f(p, s=s): make(p, s)
        f.__name__ = name + k; prop(600 + s, False)(f); LOOK5[f.__name__] = dict(look)
        if moss:
            def g(p, s=s): make(p, s); moss(p, s); only(p, ("Moss",))
            g.__name__ = moss.__name__ + k; prop(600 + s, False)(g); LOOK5[g.__name__] = dict(see=look.get("no"), fit=0, size=512, dirt=0, streak=0, ao=.5, sat=.8, wear=0)
def HellMoss(p, s): mossy(p, 9, s + 5, k=1.7, dens=.5)
BIG = dict(size=1024, wear=.75, wearw=2.6, cont=1.10, dirt=.22, dirtc=(44, 41, 44), streak=.3)  # 큰 절벽: 모서리 빛을 넓게
HELLL = dict(BIG, no=20, see=19, gain=1.0, sat=.55)
walls("HellWall", (11, 27, 43), hellwall, HellMoss, far=(16, 52, .5), hook=sided(), **HELLL)


def blocks5(L, k=.3):  # 모서리를 둥글린 덩이들을 붙인 모양(12-26 2차: 시안처럼 덩이가 하나하나 보이게). L = [(가운데, 반크기, 돌림, 둥글림, 네 모서리 깎음 1.2~2, 위로 좁아짐)]
    Q = [(c, d, np.array(M.to_3x3().inverted(), _F), r, ch, tp, math.sqrt(d[0] ** 2 + d[1] ** 2 + d[2] ** 2) * (1 + abs(tp)) + 2.5) for c, d, M, r, ch, tp in L]
    def f(X, Y, Z):
        X, Y, Z = np.broadcast_arrays(X, Y, Z); D = np.full(X.shape, 40, _F)
        for c, d, m, r, ch, tp, rr in Q:
            x, y, z = X - c[0], Y - c[1], Z - c[2]; i = x * x + y * y + z * z < rr * rr
            if not i.any(): continue
            x, y, z = x[i], y[i], z[i]; u, v, w = (m[j, 0] * x + m[j, 1] * y + m[j, 2] * z for j in range(3)); s_ = 1 - tp * np.clip(w / d[2], -1, 1); u, v = np.abs(u), np.abs(v); qx, qy, qz = u - d[0] * s_ + r, v - d[1] * s_ + r, np.abs(w) - d[2] + r
            g = np.sqrt(np.maximum(qx, 0) ** 2 + np.maximum(qy, 0) ** 2 + np.maximum(qz, 0) ** 2) + np.minimum(np.maximum.reduce([qx, qy, qz]), 0) - r
            D[i] = smin(D[i], np.maximum(g, (u / d[0] + v / d[1] - ch * s_) * min(d[0], d[1]) * .75) if ch else g, k)
        return D
    return f
def wallrows(R, W, rows, yaw=10, tilt=1.6, seg=(9, 20), rd=(.7, 1.2), ch=(1.42, 1.7), tp=.05):  # 절벽 = 앞뒤로 겹쳐 선 돌기둥 줄. 기둥은 토막마다 조금씩 어긋남. rows = [(폭, y, 꼭대기, 앞뒤 반두께, 빠질 확률)]
    L = [((0, .9, 23), (W / 2 + 1, 2.4, 25), Matrix(), .2, 0, 0)]
    for ws, y, tops, dy, gap in rows:
        x = -W / 2 - R.uniform(0, 2)
        while x < W / 2:
            w = R.uniform(*ws); h, d, z = R.uniform(*tops), R.uniform(*dy), -3
            if R.random() >= gap:
                ln = R.uniform(-tilt, tilt) * 1.2
                while z < h - .5: l = R.uniform(*seg); l = h - z if h - z - l < 6 else l; L.append(((x + w / 2 + R.uniform(-.3, .3) + math.tan(math.radians(ln)) * (z + l / 2 - h / 2), y + R.uniform(-.4, .4), z + l / 2), (w / 2 * R.uniform(.95, 1.05), d * R.uniform(.92, 1.06), l / 2 + .4), rz(R.uniform(-yaw, yaw)) @ rx(R.uniform(-1.6, 1.6)) @ ry(ln + R.uniform(-.8, .8)), R.uniform(*rd), R.uniform(*ch), R.uniform(0, tp))); z += l
            x += w * R.uniform(.88, .98)
    return L
def front5(F, x, z, y0=-11.5, n=80): ys = np.linspace(y0, 2, n, dtype=_F); D = F(np.full(n, x, _F), ys, np.full(n, z, _F)); i = np.nonzero(D < 0)[0]; return float(ys[i[0]]) if len(i) else 3.0  # 앞(-Y)에서 보아 처음 닿는 자리
def polysd(u, v, P):  # 여러모꼴까지의 거리(속 = 음수)
    d = np.full(u.shape, 99, _F); ins = np.zeros(u.shape, bool); k = len(P)
    for i in range(k):
        (ax, ay), (bx, by) = P[i], P[(i + 1) % k]; ex, ey = bx - ax, by - ay; t = np.clip(((u - ax) * ex + (v - ay) * ey) / max(1e-6, ex * ex + ey * ey), 0, 1); d = np.minimum(d, np.hypot(u - ax - t * ex, v - ay - t * ey)); c = (ay > v) != (by > v); ins ^= c & (u < ex * (v - ay) / (ey if abs(ey) > 1e-9 else 1e-9) + ax)
    return np.where(ins, -d, d)
def chunky(p, seed, L, tris, h, col, mat="Rock", lo=None, hi=None, k=.12, a=.75, s=(.21, .21, .16), b=1.9, crack=.4, fine=.28, soft=0.0, extra=None, zcut=-.35, drop=None):  # 덩이들 + 깨진 면
    F_ = blocks5(L, k); o = seed * 1.7; pd = 1.6 + a; q = [(c, math.sqrt(d[0] ** 2 + d[1] ** 2 + d[2] ** 2)) for c, d, *_ in L]; lo = lo or tuple(min(c[j] - r for c, r in q) - pd for j in range(3)); hi = hi or tuple(max(c[j] + r for c, r in q) + pd for j in range(3)); lo = (lo[0], lo[1], max(lo[2], (zcut if zcut is not None else -99) - 2 * h))
    def f(X, Y, Z):
        D = F_(X, Y, Z) + a * facets(X, Y, Z, s, o, .9, b, crack, .05) + fine * facets(X, Y, Z, tuple(q * 2.4 for q in s), o + 2, .4, 1.0, 0, seed=15); D = D + soft * grain3(X, Y, Z, (.5, .5, .2), o) if soft else D
        return extra(D, X, Y, Z) if extra else D
    return vol(p, lo, hi, h, f, tris, col, mat, zcut=zcut, drop=drop)
def flow5(e, i, L0, L1, up=.62, cell=.55, s=1.0, seed=0, ins=(.2, .6, 1.1, 1.7)):  # 위쪽 턱에서 흘러내린 눈 · 서리 자국: 위를 보는 면 바로 밑 옆면에 길이가 들쭉날쭉한 혀 모양(0..1)
    P, N = e["P"][i], e["N"][i]; t = N[:, 2] > up; out = np.zeros(len(P), _F)
    if not t.any(): return out
    ky = lambda x, y: (np.floor(x / cell).astype(np.int64) + 4000) * 8000 + np.floor(y / cell).astype(np.int64) + 4000; T_ = np.unique(np.stack([ky(P[t, 0], P[t, 1]), np.round((P[t, 2] + 50) * 4).astype(np.int64)], 1), axis=0); K = np.sort(T_[:, 0] * 4096 + T_[:, 1]); best = np.full(len(P), 1e3, _F); z = np.round((P[:, 2] + 50) * 4).astype(np.int64)
    jx, jy = (.55 * cell * _n(P * (1.1 / cell ** .5), 1, 2, 90 + k_ + seed) for k_ in (0, 1)); tx, ty = -N[:, 1], N[:, 0]
    for g, h_ in [(g, h_) for g in ins for h_ in (-.6, 0, .6)]: c = ky(P[:, 0] - N[:, 0] * g + tx * h_ * cell + jx, P[:, 1] - N[:, 1] * g + ty * h_ * cell + jy); q = np.searchsorted(K, c * 4096 + z); q = np.minimum(q, len(K) - 1); ok = (K[q] // 4096) == c; best = np.minimum(best, np.where(ok, (K[q] % 4096 - z) / 4, 1e3))
    n = _n(np.stack([P[:, 0] * s, P[:, 1] * s, P[:, 2] * .05 * s], 1), 1, 3, 71 + seed); n2 = _n(np.stack([P[:, 0] * s * 2.6, P[:, 1] * s * 2.6, P[:, 2] * .05 * s], 1), 1, 2, 72 + seed); L_ = L0 + (L1 - L0) * np.clip(.30 + 1.3 * n + .55 * n2, 0, 1) ** 1.5; return _pb.ss(0, .22, 1 - best / np.maximum(L_, .05)) * (best < 900)
def crags(L, k=.3):  # 모난 기둥 여럿을 붙인 덩어리: L = [(x, y, 반지름, 꼭대기, 기울기(x, y), 뾰족함, 밑, 옆면 수, 돌림)]
    def f(X, Y, Z):
        D = np.full(X.shape, 50, _F)
        for x, y, r, top, lean, tap, zb, n, ro, sl in L:
            t = np.clip((Z - zb) / max(1, top - zb), 0, 1.2); u, v = X - x - lean[0] * (Z - zb), Y - y - lean[1] * (Z - zb); R_ = r * (1 - tap * t); g = np.full(X.shape, -50, _F)
            for i in range(n): a = ro + TAU * i / n; g = np.maximum(g, u * math.cos(a) + v * math.sin(a) - R_ * (1 + .22 * math.sin(i * 2.4 + ro * 5)))
            D = smin(D, np.maximum.reduce([g, (Z - top - sl[0] * u - sl[1] * v) * .8, zb - Z]), k)
        return D
    return f
def crag(p, seed, L, tris, h=.42, col=BLK, amp=1.0, s=(.17, .17, .09), wob=.45, fine=.35, mat="Rock", box=None, zcut=-.6, k=.3, crack=.5, extra=None, soft=0.0):  # crags 를 깨진 면으로 다듬어 빚음
    F_ = crags(L, k); o = seed * 2.9; xs = [q[0] + e * (q[2] * 1.35 + abs(q[4][0]) * (q[3] - q[6])) for q in L for e in (-1, 1)]; ys = [q[1] + e * (q[2] * 1.35 + abs(q[4][1]) * (q[3] - q[6])) for q in L for e in (-1, 1)]; pad_ = 1.2 + amp
    lo, hi = box or ((min(xs) - pad_, min(ys) - pad_, min(q[6] for q in L) - pad_), (max(xs) + pad_, max(ys) + pad_, max(q[3] + q[2] * (abs(q[9][0]) + abs(q[9][1])) for q in L) + pad_)); lo = (lo[0], lo[1], max(lo[2], zcut - 2 * h) if zcut is not None else lo[2])
    def f(X, Y, Z):
        D = F_(X, Y, Z) + amp * facets(X, Y, Z, s, o, .8, 2.3, crack, .09, wob) + fine * facets(X, Y, Z, (.45, .45, .28), o + 9, .5, 1.1, 0, seed=15) + soft * grain3(X, Y, Z, (.8, .8, .5), o)
        return extra(D, X, Y, Z) if extra else D
    return vol(p, lo, hi, h, f, tris, col, mat, zcut=zcut)
def cg(R, x, y, r, top, lean=.05, tap=.25, zb=-3, n=None, sl=.5): return (x, y, r, top, (R.uniform(-lean, lean), R.uniform(-lean, lean)), tap * R.uniform(.7, 1.3), zb, n or R.randint(4, 6), R.uniform(0, 6), (R.uniform(-sl, sl), R.uniform(-sl, sl)))
def hellcorner(p, s):  # 길이 꺾이는 모서리에 서는 검은 돌기둥(둘레 13, 높이 60)
    R = random.Random(s); crag(p, s, [cg(R, 0, 0, 5.4, 58, .02, .2)] + [cg(R, math.cos(a) * 4.0, math.sin(a) * 4.0, R.uniform(2.4, 3.6), R.uniform(26, 55), .03, .2) for a in [TAU * i / 6 + R.uniform(-.3, .3) for i in range(6)]] + [cg(R, math.cos(a) * 6.0, math.sin(a) * 6.0, R.uniform(1.6, 2.6), R.uniform(4, 15), .07, .4) for a in [TAU * i / 5 + R.uniform(-.4, .4) for i in range(5)]], 1700, .5, s=(.17, .17, .075))
walls("HellCorner", (5, 9), hellcorner, far=(16, 52, .5), **HELLL)


# ──── 망령의 협곡 벽: 바람에 깎여 매끈하고, 울부짖는 입처럼 구멍이 뚫림
def smax(a, b, k): return -smin(-a, -b, k)
def dents(D, X, Y, Z, H, k=.9):  # 움푹 파인 구멍 [(x, y, z, 반지름 셋, 기울기 도)]
    for x, y, z, (a, b, c), ro in H: ca, sa = math.cos(math.radians(ro)), math.sin(math.radians(ro)); u, w = (X - x) * ca + (Z - z) * sa, -(X - x) * sa + (Z - z) * ca; D = smax(D, -(np.sqrt((u / a) ** 2 + ((Y - y) / b) ** 2 + (w / c) ** 2) - 1) * min(a, b, c), k)
    return D
def wailwall(p, seed, W=28, D=7.4, top=(48, 58), tris=2500):  # 37 바람에 깎인 푸른 절벽: 넓은 돌기둥과 턱, 휑하게 뚫린 구멍. B 는 울부짖는 얼굴
    R = random.Random(seed); F1 = blocks5(wallrows(R, W, (((5.6, 9.4), -.8, top, (3.4, 4.6), 0), ((5.0, 8.6), -3.8, (18, 46), (2.6, 3.4), .22), ((4.4, 7.6), -5.4, (7, 20), (2.0, 2.6), .34)), yaw=9, tilt=2.4, seg=(10, 24), rd=(1.5, 2.4), ch=(1.5, 1.78), tp=.08), .9); fl = lambda X, Y, Z: .75 * (np.abs(np.sin(X * .62 + Y * .5 + 4.0 * _n(pts3(X, Y, Z, (.05, .05, .030), seed), 1, 2, 5).reshape(np.shape(X)))) - .5); F0 = lambda X, Y, Z: np.maximum(F1(X, Y, Z) - fl(X, Y, Z), np.maximum(side5(X, Y, Z, W / 2, o), Y - 3)); o = seed * 3.7; H = []; face = seed % 3 == 1
    if face: cx, cz = R.uniform(-2, 2), R.uniform(19, 23); H += [(cx - 3.7, -7.8, cz + 10.0, (2.1, 4.6, 2.3), 16), (cx + 3.7, -7.8, cz + 10.2, (2.2, 4.6, 2.2), -16), (cx + R.uniform(-.4, .4), -8.2, cz, (3.1, 5.4, 5.8), R.uniform(-4, 4)), (cx - .55, -10.4, cz + 6.9, (.55, 2.6, 1.0), 12), (cx + .55, -10.4, cz + 6.9, (.55, 2.6, 1.0), -12)]
    sk = lambda X, Y, Z: smin(smin((np.sqrt(((X - cx) / 7.6) ** 2 + ((Y + 1.2) / 8.6) ** 2 + ((Z - cz - 6.5) / 11.0) ** 2) - 1) * 7.6, (np.sqrt(((X - cx) / 5.4) ** 2 + ((Y + 1.4) / 7.8) ** 2 + ((Z - cz + 2.5) / 9.5) ** 2) - 1) * 5.4, 1.6), (np.sqrt(((X - cx) / 6.8) ** 2 + ((Y + 6.2) / 2.9) ** 2 + ((Z - cz - 13.0 + .10 * np.abs(X - cx) ** 1.3) / 2.0) ** 2) - 1) * 2.0, 1.6)
    F_ = (lambda X, Y, Z: smin(F0(X, Y, Z), sk(X, Y, Z), 1.2)) if face else F0
    for i in range(0 if face else R.randint(3, 4)): r = R.uniform(1.6, 3.4); H.append((lerp(-W / 2 + 4.5, W / 2 - 4.5, R.random()), -5.6, R.uniform(9, 44), (r, R.uniform(4.2, 5.2), r * R.uniform(1.1, 1.7)), R.uniform(-22, 22)))
    def teeth(D, X, Y, Z):  # 벌린 입 위아래의 들쭉날쭉한 이
        for i in range(5): x = cx - 2.0 + i * 1.0; mo = (np.sqrt(((X - cx) / 3.15) ** 2 + ((Z - cz) / 5.9) ** 2) - 1) * 3; D = np.minimum(D, np.maximum.reduce([np.abs(X - x) - .46 * np.clip((Z - (cz + 2.4 - .6 * (i % 2))) / 2.4, 0, 1), np.abs(Y + 7.4) - .55, mo])); D = np.minimum(D, np.maximum.reduce([np.abs(X - x + .3) - .44 * np.clip(((cz - 2.8 + .6 * (i % 2)) - Z) / 2.2, 0, 1), np.abs(Y + 7.2) - .55, mo]))
        return D
    def f(X, Y, Z): D = F_(X, Y, Z) + .75 * facets(X, Y, Z, (.115, .115, .052), o, .7, 1.8, .7, .07); D = dents(D, X, Y, Z, H, .45) + .22 * facets(X, Y, Z, (.34, .34, .17), o + 5, .4, 1.1, 0, seed=15); return teeth(D, X, Y, Z) if face else D
    vol(p, (-W / 2 - 2.3, -D - 4.6, -1.4), (W / 2 + 2.3, 3.4, top[1] + 5), .46, f, tris, WAIL, drop=BACK)
WAILL = dict(BIG, wear=.35, wearw=3.4, no=37, clay=30, brushy=.14, ao=.72, streak=.08, dirt=.08, gain=1.10, crease=.6)
walls("WailWall", (12, 28, 44), wailwall, far=(16, 52, .5), hook=sided(), **WAILL)
def howlcliff(p, sx=1):  # 37 울부짖는 해골 절벽(폭 48, 높이 62, 앞면 = y 0): 모양은 트리포로 뽑은 것(assets/floor5/wailcliff_mesh.npz), 그림은 절벽 판과 같은 붓으로 새로 칠함 — 트리포 그림은 밋밋하고 어두워 벽과 따로 놀았음(12-26 저녁)
    d = np.load(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "floor5", "wailcliff_mesh.npz")); k = "_low" if LOW else ""; P, T = d["co" + k] * _F([sx, 1, 1]), d["f" + k][:, ::sx]
    p.raw("Rock", [Vector(q) for q in P.tolist()], T.tolist(), [WAIL] * len(T), True); "pc" in p.__dict__ and p.pc[-1].update(kind="clay")
@prop(637, False)
def WailCliff(p): howlcliff(p)  # 해골이 보는 사람 오른쪽(가운데에서 11)
@prop(638, False)
def WailCliffB(p): howlcliff(p, -1)  # 뒤집은 것: 해골이 왼쪽
LOOK5.update(WailCliff=dict(WAILL, see=37, far=(16, 52, .5)), WailCliffB=dict(WAILL, see=37, far=(16, 52, .5)))
def wailcorner(p, s):
    R = random.Random(s); crag(p, s, [cg(R, 0, 0, 5.6, 56, .02, .15)] + [cg(R, math.cos(a) * 4.2, math.sin(a) * 4.2, R.uniform(2.6, 3.8), R.uniform(24, 53), .03, .2) for a in [TAU * i / 6 + R.uniform(-.3, .3) for i in range(6)]] + [cg(R, math.cos(a) * 6.0, math.sin(a) * 6.0, R.uniform(1.6, 2.6), R.uniform(4, 13), .07, .4) for a in [TAU * i / 4 + R.uniform(-.4, .4) for i in range(4)]], 1500, .5, WAIL, .55, (.13, .13, .06), k=1.4, fine=.12, soft=.45, extra=lambda D, X, Y, Z: dents(D, X, Y, Z, [(math.cos(a) * 6.4, math.sin(a) * 6.4, z, (1.6, 1.6, 2.6), 0) for a, z in ((-1.6, 21), (.4, 33), (2.5, 14), (4.1, 40))]))
walls("WailCorner", (6, 10), wailcorner, far=(16, 52, .5), **WAILL)


# ──── 서리협곡 벽: 바위를 통째로 덮은 두꺼운 묵은 얼음, 턱마다 고드름
def hangice(p, n, seed, zr=(6, 52), W=26, D=10.5, L=(1.2, 6.5), mats=("Ice",), per=(4, 8)):  # 턱 밑에 고드름
    R = random.Random(seed); t = p.tree(list(mats)); down = V(0, 0, -1); c = 0; tries = 0
    while c < n and tries < 600:
        tries += 1; x, y = R.uniform(-W / 2, W / 2), R.uniform(-D, -1); h = t.ray_cast(V(x, y, R.uniform(*zr) + 1), down)
        if not h[0] or h[1].z < .45: continue
        ed = h[0].y
        while ed > h[0].y - 5:
            g = t.ray_cast(V(x, ed - .25, h[0].z + 1.2), down)
            if not g[0] or g[0].z < h[0].z - 1.0: break
            ed -= .25
        for _ in range(R.randint(*per)): a = x + R.uniform(-2.6, 2.6); g = t.ray_cast(V(a, ed + .35, h[0].z + 2), down); z = g[0].z if g[0] and abs(g[0].z - h[0].z) < 1.6 else h[0].z; l = lerp(L[0], L[1], R.random() ** 1.7); shard(p, (a, ed + .12, z - .1), (a + R.uniform(-.1, .1), ed - .05, z - .5 - l), .30 + .085 * l, 5, tint(ICE, R.uniform(.92, 1.08)), 0, 2)
        c += 1
def frostwall(p, seed, W=28, D=7.4, top=(49, 60), tris=2950):  # 49 묵은 얼음이 덮은 절벽: 모서리가 닳은 굵은 얼음 기둥이 앞뒤로 서고, 토막마다 어긋남 · 발치에 둥근 덩이 · 턱마다 고드름(12-26 2차: 처음 것은 판판한 벽에 금만 그은 것 같았음)
    R = random.Random(seed); F_ = blocks5(wallrows(R, W, (((5.4, 8.6), -.8, top, (3.4, 4.6), 0), ((4.4, 7.4), -4.0, (22, 45), (2.6, 3.4), .20), ((4.0, 6.6), -5.8, (9, 21), (2.1, 2.7), .28), ((3.0, 5.4), -7.2, (2.6, 7.0), (1.7, 2.2), .30))), .35); o = seed * 3.7
    vol(p, (-W / 2 - 2.3, -D - 3.2, -1.4), (W / 2 + 2.3, 3.4, top[1] + 4), .46, lambda X, Y, Z: np.maximum(F_(X, Y, Z) + .80 * facets(X, Y, Z, (.12, .12, .070), o, .7, 1.7, .20, .045) + .16 * grain3(X, Y, Z, (.35, .35, .12), o + 5, 3), np.maximum(side5(X, Y, Z, W / 2, o), Y - 3)), tris, FICE, "Ice", drop=BACK); hangice(p, 16, seed + 3, W=24)
def oldice(e, c, lo=(.20, .32, .36), hi=(.50, .66, .69), snow=(.80, .88, .91), up=.42, fr=1.0, ck=1.0):  # 묵은 얼음: 청록빛 속살 · 속에 비치는 금 · 모서리마다 하얗게 낀 서리 · 턱 밑으로 흘러내린 흰 눈
    P, N = e["P"], e["N"]; i = np.nonzero(e["m"] == "Ice")[0]; ed = e.get("edge"); ed = np.zeros(len(P), _F) if ed is None else ed
    if len(i):
        Q = P[i]; lu = c[i] @ _F([.3, .59, .11]); a, b = np.percentile(lu, (4, 95)); t = np.clip((lu - a) / max(.03, b - a), 0, 1).astype(_F); hgt = float(np.ptp(P[:, 2])); sz = max(1.0, hgt / 24); q = _pb.mx(np.broadcast_to(_F(lo), (len(i), 3)), np.broadcast_to(_F(hi), (len(i), 3)), t)
        d1, d2, _, _ = _w(Q / sz * _F([.22, .22, .13]) + .22 * np.stack([_n(Q / sz, .5, 2, k) for k in (1, 2, 3)], 1), 1, 1, 51); m = _pb.ss(-.10, .10, _n(Q / sz, .16, 2, 52)); g = (d2 - d1) * sz ** .8; q = q * (1 - .24 * ck * (1 - _pb.ss(.004, .018, g)) * m)[:, None]; q = _pb.mx(q, _F(snow) + 0 * q, (1 - _pb.ss(.018, .055, g)) * _pb.ss(.010, .024, g) * m * .24 * ck)
        fl = flow5(e, i, .03 * hgt, .17 * hgt, s=1.0 / sz ** .6, cell=.35 + .012 * hgt); n = _n(Q / sz, .35, 3, 41) * .5 + _n(np.stack([Q[:, 0] / sz * 1.1, Q[:, 1] / sz * 1.1, Q[:, 2] / sz * .22], 1), 1, 3, 42) * .7; tp = _pb.ss(up - .16, up + .2, N[i][:, 2] + n * .75); er = _pb.ss(.03, .26, ed[i] + .10 * _n(Q / sz, .8, 3, 43)); f = np.maximum.reduce([tp * .95, er * .82 * fr, fl * .88]); c[i] = _pb.mx(q, _F(snow) * (.84 + .22 * t[:, None]), f)
    j = np.nonzero(e["m"] == "Snow")[0]
    if len(j): lu = c[j] @ _F([.3, .59, .11]); a, b = np.percentile(lu, (6, 94)); t = np.clip((lu - a) / max(.03, b - a), 0, 1).astype(_F); c[j] = _pb.mx(np.broadcast_to(_F([.48, .60, .67]), (len(j), 3)), np.broadcast_to(_F([.82, .89, .915]), (len(j), 3)), t)
    return c
ICELOOK = dict(size=1024, wear=.6, wearw=2.4, dirt=0, streak=.10, ao=.8, hook=oldice, fit=0, edge=.050, clay=34, brushy=.18)
walls("FrostWall", (13, 29, 45), frostwall, see=49, far=(16, 52, .5), **dict(ICELOOK, hook=sided(oldice)))
def frostcorner(p, s):
    R = random.Random(s); crag(p, s, [cg(R, 0, 0, 5.6, 57, .02, .15)] + [cg(R, math.cos(a) * 4.2, math.sin(a) * 4.2, R.uniform(2.6, 3.8), R.uniform(24, 54), .03, .2) for a in [TAU * i / 6 + R.uniform(-.3, .3) for i in range(6)]] + [cg(R, math.cos(a) * 6.0, math.sin(a) * 6.0, R.uniform(1.8, 2.8), R.uniform(4, 13), .07, .5) for a in [TAU * i / 5 + R.uniform(-.4, .4) for i in range(5)]], 1500, .5, FICE, .9, (.13, .13, .06), k=1.1, fine=.15, soft=.2, mat="Ice")
    for a in range(4): q = rz(90 * a + 20); [shard(p, q @ V(x, -5.6 - abs(x) * .05, z), q @ V(x, -5.8, z - l), .3 + .08 * l) for x, z, l in [(R.uniform(-2.5, 2.5), R.uniform(16, 44), R.uniform(1.5, 6)) for _ in range(5)]]
walls("FrostCorner", (7, 14), frostcorner, see=49, far=(16, 52, .5), **ICELOOK)


# ──── 깨진 거울 협곡 벽: 보랏빛 점판암에 거울 조각이 박힘
def mirror5(t):  # 거울 조각(시안 85~90): 매끈한 은빛 유리. 비스듬히 지나가는 또렷한 빛 띠 · 밝게 갈린 가장자리 · 머리카락 같은 실금 · 밑동에만 낀 때
    q = t.p; W_ = np.maximum(t.W, .4); L_ = np.maximum(t.dim0, .5); u, v = t.g[:, 0] / L_, t.g[:, 1] / W_; up = u * np.sign(t.ax[:, 2] + 1e-6); d = (t.g[:, 0] * .50 + t.g[:, 1] * .87) / (W_ * .95) + t.r * 7.3 + .02 * _n(q, .7, 2, 5); x = d - np.floor(d); band = _pb.ss(.06, .15, x) * _pb.ss(.42, .33, x) + .6 * _pb.ss(.47, .50, x) * _pb.ss(.60, .56, x); cl = _n(q, .24, 4, 4)
    k = .60 + .26 * band + .16 * up + .30 * cl; c = _F([.68, .74, .765]) * k[:, None]; ed = _pb.ss(.405, .475, np.maximum(np.abs(u), np.abs(v))); c = _pb.mx(c, _F([.93, .97, .98]) + 0 * c, ed * .55)
    ru = _pb.ss(.05, .55, -up * 1.5 - .15 + .9 * _n(q, .8, 4, 6) + .35 * _pb.ss(.34, .5, np.abs(v))); c = _pb.mx(c, _F([.37, .37, .34]) + 0 * c, ru * .62)
    hf = .40 + .26 * _n(q * _F([1, 1, .34]), .55, 2, 12) + .12 * _n(q * _F([1, 1, .40]), 1.5, 2, 13) - (up + .5) - .22 * np.abs(v); fl, co = _pb.ss(-.06, .20, hf)[:, None], _pb.ss(.10, .42, hf)[:, None]; fire, icy = (t.c[:, 2] < .77)[:, None], (t.c[:, 0] < .76)[:, None]  # 비친 불빛 · 얼음빛은 바탕색으로 골라 둔 조각만: 밑에서 혀처럼 솟음
    c = c + (_F([1.0, .44, .12]) * (1 - co) + _F([1.0, .80, .42]) * co - c) * fl * fire * .88; c = c + (_F([.30, .60, .92]) * (1 - co) + _F([.74, .92, 1.0]) * co - c) * fl * icy * .80
    a, b, i, v_ = _w(q + .5 * _n(q, .5, 2, 7)[:, None], .13, 1, 8); ck = 1 - _pb.ss(.0015, .008, b - a); sh = _pb.ss(.030, .008, b - a) * (1 - ck); on = _pb.ss(-.10, .12, _n(q, .16, 2, 10)); c = _pb.mx(c, _F([.97, .99, 1.0]) + 0 * c, sh * on * .42); c = c * (1 - .62 * ck * on)[:, None]; return c, -.02 * ck * on
_pb.PAINT.update(Mirror=mirror5); MATS.update(Mirror=.25)
MIR, MIR_F, MIR_I = (200, 206, 210), (200, 206, 188), (186, 206, 210)
def platepoly(L, w, n=7, seed=0, tip=1.0):
    R = random.Random(seed); L_, R_ = [], []; m = n // 2 + 1
    for i in range(m): t = i / m; q = w / 2 * (1 - .82 * tip * t ** 1.5) * R.uniform(.80, 1.18); L_.append((-q + R.uniform(-.08, .08) * w, L * (t + R.uniform(-.05, .05) if i else 0))); R_.append((q * R.uniform(.8, 1.1), L * (t + R.uniform(-.05, .05) if i else R.uniform(0, .06))))
    P = L_ + [(R.uniform(-.2, .2) * w, L)] + R_[::-1]; return P
def plate5(p, M, L, w, th=.34, n=7, seed=0, tip=1.0, col=MIR):  # 거울 조각 한 장: 길쭉한 다각형 판. M = 놓을 자리(밑 가운데 = 원점, 길이 = +Z, 앞 = -Y)
    P = platepoly(L, w, n, seed, tip); k = len(P); cx, cz = sum(a for a, _ in P) / k, sum(b for _, b in P) / k; ins = lambda q, e: (cx + (q[0] - cx) * e, cz + (q[1] - cz) * e)
    f, b = [M @ V(a, -th / 2, z) for a, z in [ins(q, .965) for q in P]], [M @ V(a, th / 2, z) for a, z in [ins(q, .965) for q in P]]; e = [M @ V(a, 0, z) for a, z in P]; vs = f + e + b; fs = [list(range(k))]; a_, b_, c_ = vs[0], vs[k // 3], vs[2 * k // 3]; flip = (b_ - a_).cross(c_ - a_).dot(M.to_3x3() @ V(0, -1, 0)) < 0
    fs += [[2 * k + i for i in range(k)][::-1]] + [[i, k + i, k + (i + 1) % k, (i + 1) % k] for i in range(k)] + [[k + i, 2 * k + i, 2 * k + (i + 1) % k, k + (i + 1) % k] for i in range(k)]; p.raw("Mirror", vs, [g[::-1] for g in fs] if flip else fs, [col] * len(fs)); return P
def shardbeds(R, F, n, W=23, zr=(8, 45), size=(8.0, 17.0)):  # 거울 조각이 박힐 자리: 벽이 고른 데를 골라 둘레에 바위 테를 두르고 그 속을 판다. → [(놓을 자리, 여러모꼴, 길이, 폭, 씨앗)]
    B, tries = [], 0
    while len(B) < n and tries < 900:
        tries += 1; L = lerp(*size, R.random() ** 1.2) * (1 if tries < 500 else .72); w = L * R.uniform(.46, .68); x, z = R.uniform(-W / 2, W / 2), R.uniform(*zr); a = R.uniform(-24, 24); ca, sa = math.cos(math.radians(a)), math.sin(math.radians(a))
        if abs(x) + w * .5 > W / 2 + 1.6 or z - L / 2 < 3.5 or z + L / 2 > 52 or any(math.hypot(x - q[0], (z - q[2]) * .8) < (L + q[4]) * .5 + 1.4 for q in B): continue
        ys = [front5(F, x + u * w * ca + v * L * sa, z - u * w * sa + v * L * ca, n=54) for u, v in ((0, 0), (-.42, -.42), (.42, -.42), (-.40, .40), (.40, .40), (0, .25), (0, -.25))]
        if max(ys) - min(ys) > 3.4: continue
        B.append((x, min(ys) - .15, z, a, L, w, R.randint(0, 9999)))
    return B
def shardfield(F, B, k=.25):  # 벽 + 조각마다 바위 테 - 조각 자리
    Q = blocks5([((x, y + 2.0, z), (w / 2 + 1.25, 2.15, L / 2 + 1.25), ry(a), .55, 1.62, 0) for x, y, z, a, L, w, sd in B], .1); PL = [platepoly(L, w, 7, sd, .55) for x, y, z, a, L, w, sd in B]
    def f(X, Y, Z):
        D = smin(F(X, Y, Z), Q(X, Y, Z), k)
        for (x, y, z, a, L, w, sd), P in zip(B, PL):
            i = (np.abs(X - x) < L) & (np.abs(Z - z) < L) & (np.abs(Y - y) < 3)
            if not i.any(): continue
            ca, sa = math.cos(math.radians(a)), math.sin(math.radians(a)); dx, dz = X[i] - x, Z[i] - z; u, v = dx * ca - dz * sa, dx * sa + dz * ca + L * .5; D[i] = np.maximum(D[i], -np.maximum(polysd(u, v, P) - .22, np.maximum(Y[i] - (y + .75), (y - 3) - Y[i])))
        return D
    return f
def shardwall(p, seed, W=28, D=7.2, top=(47, 61), tris=3150):  # 86 보랏빛 점판암 절벽에 박힌 커다란 거울 조각: 비스듬한 돌기둥, 조각마다 바위 테가 둘러 물고 있음(12-26 2차: 조각을 시안만큼 키움)
    R = random.Random(seed); F_ = blocks5(wallrows(R, W, (((5.4, 9.4), -.8, top, (3.4, 4.6), 0), ((4.8, 8.4), -3.8, (18, 46), (2.6, 3.4), .24), ((3.8, 7.0), -5.6, (6, 19), (2.0, 2.7), .30), ((2.8, 5.4), -7.0, (2.4, 7), (1.6, 2.2), .30)), yaw=12, tilt=3.4, seg=(9, 20), rd=(.3, .6), ch=(1.36, 1.64), tp=.09), .14); B = shardbeds(R, F_, 7); G_ = shardfield(F_, B); o = seed * 3.7
    vol(p, (-W / 2 - 2.3, -D - 3.6, -1.4), (W / 2 + 2.3, 3.4, top[1] + 5), .46, lambda X, Y, Z: np.maximum(G_(X, Y, Z) + .62 * facets(X, Y, Z, (.14, .14, .070), o, .8, 1.7, .45, .06) + .20 * facets(X, Y, Z, (.36, .36, .18), o + 9, .3, .8, 0, seed=15), np.maximum(side5(X, Y, Z, W / 2, o), Y - 3)), tris, SLT, drop=BACK)
    for x, y, z, a, L, w, sd in B: plate5(p, at(x, y + .22, z) @ ry(a) @ at(0, 0, -L * .5), L, w, seed=sd, tip=.55, col=R.choice((MIR, MIR, MIR, MIR_F, MIR_I)))
def silver(e, c):  # 거울 조각은 은빛으로(시안색 맞추기에 물든 것을 되돌림). 불빛 · 얼음빛이 비친 자리는 남김
    i = np.nonzero(e["m"] == "Mirror")[0]
    if len(i): lu = c[i] @ _F([.3, .59, .11]); a, b = np.percentile(lu, (3, 97)); t = np.clip((lu - a) / max(.03, b - a), 0, 1).astype(_F); d = c[i] - lu[:, None]; d = d - np.median(d, 0); s_ = _pb.ss(.05, .16, np.abs(d).max(1)); c[i] = np.clip((.27 + .62 * t)[:, None] * _F([.94, .995, 1.0]) + d * (1.7 * s_)[:, None], 0, 1)
    return c
SLATE5 = dict(BIG, no=86, hook=silver, lamp=(.68, 1.24), sat=.72, cool=.02, gain=.92)
walls("ShardWall", (15, 31, 47), shardwall, far=(16, 52, .5), **dict(SLATE5, hook=sided(silver)))
def shardcorner(p, s):
    R = random.Random(s); crag(p, s, [cg(R, 0, 0, 5.4, 57, .02, .2)] + [cg(R, math.cos(a) * 4.0, math.sin(a) * 4.0, R.uniform(2.4, 3.6), R.uniform(24, 54), .04, .2, sl=1.0) for a in [TAU * i / 6 + R.uniform(-.3, .3) for i in range(6)]] + [cg(R, math.cos(a) * 6.0, math.sin(a) * 6.0, R.uniform(1.6, 2.6), R.uniform(4, 15), .08, .4, sl=1.0) for a in [TAU * i / 5 + R.uniform(-.4, .4) for i in range(5)]], 1500, .5, SLT, s=(.15, .15, .065))
    t = p.tree(["Rock"])
    for i in range(5):
        a, z = TAU * i / 5 + R.uniform(-.4, .4), R.uniform(6, 42); d = V(math.cos(a), math.sin(a), 0); h = t.ray_cast(d * 30 + V(0, 0, z), -d)
        if h[0]: L = R.uniform(3, 7); plate5(p, Matrix.Translation(h[0] + h[1] * .3) @ (-h[1]).to_track_quat("Y", "Z").to_matrix().to_4x4() @ ry(R.uniform(-30, 30)) @ at(0, 0, -L * .45), L, L * R.uniform(.35, .55), seed=R.randint(0, 999))
walls("ShardCorner", (8, 16), shardcorner, far=(16, 52, .5), **SLATE5)


# ════════ 큰 바위(협곡마다) ════════
def ring(R, n, r0, r1, rad, top, **k): return [cg(R, math.cos(a) * q, math.sin(a) * q, R.uniform(*rad), R.uniform(*top), **k) for a, q in [(TAU * i / n + R.uniform(-.35, .35), R.uniform(r0, r1)) for i in range(n)]]
def rubble5(p, R, n, rx_, ry_, hz, size, col=BLK, mat="Rock", nb=13):  # 봉긋한 돌무더기: 가운데일수록 높고 돌이 작아지며 흩어짐
    for i in range(n): a, q = R.uniform(0, TAU), R.random() ** .55; z = hz * max(0, 1 - q ** 1.7); s_ = R.uniform(*size) * (1.15 - .45 * q); boulder5(p, R, (math.cos(a) * q * rx_, math.sin(a) * q * ry_, z * .82), (s_ * R.uniform(.9, 1.35), s_ * R.uniform(.8, 1.15), s_ * R.uniform(.65, 1.0)), nb, 2, tint(col, R.uniform(.82, 1.16)), mat, 0)
@prop(701)
def HellNeedle(p):  # 20 뾰족한 검은 바위(둘레 11, 높이 25)
    R = random.Random(701); crag(p, 701, [(0, 0, 4.1, 28.5, (.03, .01), 1.0, -3, 5, .4, (0, 0)), cg(R, 1.6, -.6, 3.0, 16, .05, .85, n=5, sl=0), cg(R, -2.0, .4, 2.6, 13, .05, .85, sl=0)] + ring(R, 6, 3.0, 4.4, (1.2, 2.2), (2.5, 8), lean=.1, tap=.8, sl=0), 1500, .3, amp=.8, s=(.24, .24, .11))
@prop(702)
def HellNeedleB(p):  # 20 낮고 넓은 것(둘레 14, 높이 11)
    R = random.Random(32); crag(p, 702, [cg(R, -.8, 0, 3.8, 11, .06, .8, sl=0), cg(R, 2.6, -.8, 2.8, 8, .1, .8, sl=0), cg(R, -4.0, -.6, 2.2, 5.4, .1, .7, sl=.2)] + ring(R, 6, 4.0, 6.0, (1.2, 2.2), (1.4, 3.6), lean=.12, tap=.6), 1200, .3, amp=.8, s=(.24, .24, .13))
def pathsdf(X, Y, Z, pts, rad):  # 굵기가 달라지는 길까지의 거리
    D = np.full(X.shape, 99, _F)
    for a, b, ra, rb in zip(pts, pts[1:], rad, rad[1:]): a, b = _F(a), _F(b); e = b - a; t = np.clip(((X - a[0]) * e[0] + (Y - a[1]) * e[1] + (Z - a[2]) * e[2]) / float(e @ e), 0, 1); D = np.minimum(D, np.sqrt((X - a[0] - t * e[0]) ** 2 + (Y - a[1] - t * e[1]) ** 2 + (Z - a[2] - t * e[2]) ** 2) - (ra + (rb - ra) * t))
    return D
def span(p, seed, pts, rad, tris, h=.42, col=BLK, amp=1.6, s=(.15, .15, .11), mat="Rock", soft=.2, zcut=-.6, crack=.5, extra=None, sq=1.0, fine=.3):  # 길을 따라 이어진 바위(아치 · 다리)
    P = np.array(pts, float); r = max(rad) + amp + 1.2; o = seed * 2.3
    def f(X, Y, Z): D = pathsdf(X, Y * sq, Z, [(a, b * sq, c) for a, b, c in pts], rad) + amp * facets(X, Y, Z, s, o, .7, 1.4, crack, .08) + fine * facets(X, Y, Z, (.4, .4, .3), o + 9, .5, 1.1, .4, .10, seed=15) + soft * grain3(X, Y, Z, (.5, .5, .4), o); return extra(D, X, Y, Z) if extra else D
    return vol(p, P.min(0) - r, P.max(0) + r, h, f, tris, col, mat, zcut=zcut)
@prop(703)
def HellArch(p):  # 24 검은 바위 아치(다리 사이 26, 높이 38): 길을 가로지름. 모난 바윗덩이가 겹겹이 물려 이어짐
    P = [(-19.8, .4, -2), (-19.0, .2, 10), (-16.6, 0, 21), (-8.4, -.4, 30.4), (2.4, .2, 32.8), (12.8, .4, 28), (18.8, .2, 15.5), (20.6, 0, -2)]; rr = [6.2, 5.2, 4.7, 4.1, 3.8, 4.5, 5.2, 6.6]; Q, q = resample([V(*a) for a in P], rr, 2.5); R = random.Random(703); L = []
    for a, r in zip(Q, q):
        for j in range(2): o_ = V(R.uniform(-.34, .34), R.uniform(-.38, .38), R.uniform(-.3, .3)) * r * (j * 1.5); k = R.uniform(.60, .86) * (1 if not j else .78); L.append((tuple(a + o_), (r * k, r * k * R.uniform(.8, 1.1), r * k * R.uniform(.75, 1.15)), rz(R.uniform(0, 90)) @ rx(R.uniform(-32, 32)) @ ry(R.uniform(-32, 32)), .35, R.uniform(1.4, 1.7), R.uniform(0, .14)))
    for x, y, r, h in ((-15.4, -5.6, 2.2, 5), (-22.6, -4.2, 2.4, 6.5), (16.4, -5.4, 2.5, 6), (24.0, 3.8, 2.3, 5), (-15.6, 5.0, 2.2, 4)): L.append(((x, y, h * .4), (r, r * .9, h * .62), rz(R.uniform(0, 90)) @ rx(R.uniform(-12, 12)) @ ry(R.uniform(-12, 12)), .3, 1.5, .24))
    chunky(p, 703, L, 3600, .46, BLK, k=.10, a=.95, s=(.19, .19, .17), b=1.8, crack=.35, fine=.34)
@prop(704, False)
def WailSpan(p):  # 42 머리 위로 걸린 끊긴 돌다리(두 벽 사이 42, 높이 24~37): 벽에서 두툼하게 뻗어 나온 바위 선반 둘이 가운데에서 부러짐. 층층이 갈라진 켜(12-26 다시: 뿌리를 두껍게)
    def f(X, Y, Z):
        a = np.abs(X + 1.2); hw = 5.8 + .9 * np.sin(X * .33) + 1.2 * _pb.ss(12, 21, a); bot = 33.4 - 19.0 * _pb.ss(7.5, 22.5, a) ** 1.35 - 1.0 * np.sin(X * .55 + Y * .4); D = np.maximum.reduce([np.abs(Y) - hw, Z - 36.6 - .5 * np.sin(X * .4), bot - Z, 4.0 + .55 * (Z - 34) * np.sign(X + 1.2) + 1.5 * np.sin(Y * .9 + np.sign(X)) - a])
        lay = .45 * np.abs(((Z + .8 * grain3(X, Y, 0 * Z, (.10, .10, 1), 6) * 3) * .34) % 1 - .5); D = D + lay * _pb.ss(36.2, 34.8, Z) + 1.25 * facets(X, Y, Z, (.13, .13, .17), 4, .9, 2.1, .5, .06) * _pb.ss(36.9, 35.6, Z) + .35 * facets(X, Y, Z, (.12, .12, .12), 9, .5, 1.0, .6, .05) + .3 * facets(X, Y, Z, (.4, .4, .4), 2, .4, 1.1, 0, seed=15); D = smin(D, np.maximum.reduce([21.2 - np.abs(X), np.abs(Y) - 6.2, Z - 36, 15.5 - Z]), .6); return np.maximum(D, np.abs(X) - 22.6)
    vol(p, (-23.6, -9.4, 10), (23.6, 9.4, 39), .46, f, 2600, WAIL)
@prop(705)
def LeanRock(p):  # 38 비스듬히 기운 판바위(폭 9, 높이 21)
    ca, sa = math.cos(math.radians(24)), math.sin(math.radians(24)); R = random.Random(705)
    def f(X, Y, Z): u, w = X * ca - Z * sa, X * sa + Z * ca; k = np.clip(w / 23, 0, 1); D = np.maximum.reduce([np.abs(u - .3) - (4.3 - 1.0 * k), np.abs(Y - .2) - (2.7 - .7 * k), w - 21.6 + .55 * (u + 2) - .2 * Y, -2 - Z, (np.abs(u - 1.8) + np.abs(Y + 1.6)) * .72 - (3.9 - .8 * k)]); return D + 1.05 * facets(X, Y, Z, (.15, .15, .10), 3, .8, 1.9, .30, .05) + .3 * facets(X, Y, Z, (.42, .42, .30), 6, .4, 1.1, 0, seed=15)
    vol(p, (-6.5, -4.6, -1.2), (15, 4.8, 23.5), .32, f, 1300, WAIL, zcut=-.4); [boulder5(p, R, c, d, 16, 4, tint(WAIL, R.uniform(.88, 1.1)), bevel=.04) for c, d in (((-3.6, -1.6, .9), (2.6, 1.9, 1.9)), ((-1.0, -3.0, .7), (1.9, 1.5, 1.5)), ((5.6, -1.4, 1.2), (2.2, 2.0, 2.5)), ((4.0, 2.8, 1.0), (2.2, 1.7, 2.0)), ((7.6, -2.6, .4), (1.1, .9, .8)), ((-5.6, -2.8, .3), (.8, .7, .6)))]
@prop(706)
def RockFall(p):  # 40 떨어진 바위 더미(폭 16, 높이 9): 각진 토막들이 서로 기대어 쌓임 · 틈마다 부스러기(12-26 다시: 처음 것은 둥근 자갈 같았음)
    R = random.Random(706); L = [((-1.8, 1.6, 3.9), (2.1, 1.8, 5.4), 18, -7, 20), ((2.6, 1.4, 3.0), (1.9, 1.7, 4.4), -26, 6, -24), ((-5.2, .8, 1.9), (2.0, 1.8, 3.4), 40, 3, 12), ((5.9, .2, 1.8), (2.1, 1.9, 3.0), 22, 10, 16), ((.4, -1.6, 1.7), (2.0, 1.7, 2.3), 55, -6, 10), ((-3.4, -2.4, 1.0), (2.3, 1.6, 1.5), 8, 10, 8), ((3.5, -2.9, 1.0), (2.0, 1.5, 1.4), 74, 4, 12), ((-6.8, -2.2, .6), (1.5, 1.2, 1.1), 30, 0, 14), ((.2, -4.2, .5), (1.4, 1.0, .9), 12, 8, 0), ((7.9, -2.2, .5), (1.3, 1.1, 1.0), 48, 0, 8)]
    Q = [(rz(-t), np.array((rz(t) @ rx(u) @ ry(w)).inverted().to_3x3(), _F), c, d) for c, d, t, u, w in L]
    def f(X, Y, Z):
        D = np.full(X.shape, 50, _F)
        for _, m, c, d in Q: x, y, z = X - c[0], Y - c[1], Z - c[2]; u, v, w = (m[k, 0] * x + m[k, 1] * y + m[k, 2] * z for k in range(3)); D = np.minimum(D, np.maximum.reduce([np.abs(u) - d[0] * (1 - .10 * w / d[2]), np.abs(v) - d[1], np.abs(w) - d[2] + .22 * u, (np.abs(u) / d[0] + np.abs(v) / d[1] - 1.62) * min(d[0], d[1])]))
        return D + .75 * facets(X, Y, Z, (.21, .21, .16), 5, .9, 1.9, .4, .05) + .28 * facets(X, Y, Z, (.5, .5, .4), 2, .4, 1.0, 0, seed=15)
    vol(p, (-9.6, -6.4, -1), (10, 5.6, 11.4), .26, f, 1900, WAIL, zcut=-.35); [boulder5(p, R, (R.uniform(-8.6, 9.4), R.uniform(-6.2, -4.0), .15), (R.uniform(.35, .75), R.uniform(.3, .6), R.uniform(.3, .5)), 11, 2, tint(WAIL, R.uniform(.85, 1.1))) for _ in range(9)]
@prop(707)
def MistHole(p):  # 41 안개가 새어 나오는 작은 굴(폭 11, 높이 8.6). 구멍 = 앞(-Y), 가운데 (0, -3, 3)
    R = random.Random(707); crag(p, 707, [(0, .6, 5.0, 8.4, (0, .03), .45, -2, 6, .3, (0, .1)), (-3.6, 0, 2.6, 5.0, (-.05, 0), .4, -2, 5, 1, (.2, 0)), (3.7, .2, 2.7, 5.6, (.06, 0), .4, -2, 5, 2, (-.2, 0))] + ring(R, 5, 4.6, 5.6, (1.0, 1.6), (1.0, 2.2), lean=.1, tap=.4), 1500, .28, WAIL, .7, (.24, .24, .2), k=.8, fine=.12, soft=.25, extra=lambda D, X, Y, Z: dents(D, X, Y, Z, [(0, -3.4, 2.6, (2.5, 5.6, 2.9), 8)], .7))
@prop(708, False)
def CrackGround(p):  # 39 갈라진 땅(폭 19 × 14): 밟고 지나가는 납작한 판돌 · 검은 틈 · 가장자리에 들린 모난 돌
    R = random.Random(708)
    def f(X, Y, Z): e_ = np.maximum(np.abs(X) / 9.2, np.abs(Y) / 6.8) + .05 * np.sin(np.arctan2(Y, X) * 7 + 1); q = pts3(X, Y, 0 * Z, (.17, .19, 1), 5); q = q + .30 * np.stack([_n(q, 1.2, 3, 1), _n(q, 1.2, 3, 2), 0 * q[:, 0]], 1); a, b, i, v = _w(q, 1, 1, 9); d = (b - a).reshape(X.shape); return np.maximum(Z - (.62 + .34 * (i.reshape(X.shape) - .5)) + 1.5 * _pb.ss(.075, .030, d) + .10 * facets(X, Y, Z, (.3, .3, .3), 3, .5, 1.0, 0), (e_ - .95) * 6)
    vol(p, (-9.9, -7.4, -.8), (9.9, 7.4, 1.4), .22, f, 1500, WAIL, zcut=-.25); [boulder5(p, R, (x + R.uniform(-.4, .4), y + R.uniform(-.4, .4), .7), (R.uniform(.9, 1.7), R.uniform(.8, 1.3), R.uniform(.7, 1.6)), 15, 3, tint(WAIL, R.uniform(.88, 1.1))) for x, y in ((-8.6, 6.0), (-6.4, 6.6), (-8.8, 3.8), (8.4, 6.2), (8.8, 3.6), (6.2, 6.6), (-8.8, -5.6), (8.6, -6.0), (6.6, -6.4))]; p.raw("Dark", [V(-8.6, -6.3, .02), V(8.6, -6.3, .02), V(8.6, 6.3, .02), V(-8.6, 6.3, .02)], [[0, 1, 2, 3]], [(9, 11, 17)])
WAILS = dict(WAILL, wear=.5, wearw=1.8, dirt=.2, clay=24, gain=1.0, ao=.85)
LOOK5.update(HellNeedle=dict(HELLL, see=20, wearw=1.8, size=512), HellNeedleB=dict(HELLL, see=20, wearw=1.8, size=512), HellArch=dict(HELLL, see=24, light=.80), WailSpan=dict(WAILL, see=42), LeanRock=dict(WAILS, no=38, size=512), RockFall=dict(WAILS, no=40, size=512), MistHole=dict(WAILS, no=41, size=512), CrackGround=dict(WAILS, no=39, size=512, fit=.5, gain=.72))


# ──── 서리협곡 · 깨진 거울 협곡의 큰 것
def snowtop(p, box, zmin, seed=0, n=16, off=.45, mats=("Ice", "Rock"), nz=.45): moss_on(p, list(mats), box, zmin, n, off, SNOW, SNOW, .3, .3, nz, "Snow")  # 위를 보는 면에 소복이 쌓인 눈
def curtain(p, seed, x0, x1, z0, z1, y, tris, r=(.9, 2.0), n=16, h=.42, back=1.5, low=None):  # 폭포가 통째로 언 얼음 발: 굵기가 다른 물줄기가 겹겹이 흘러내린 모양
    R = random.Random(seed); S = []
    for i in range(n): x = lerp(x0, x1, (i + R.uniform(.2, .8)) / n); q = R.uniform(*r); zt = z1 - R.uniform(0, 3); zb = z0 if low is None or R.random() < .45 else R.uniform(z0, low); d = R.uniform(-1.4, .6); S.append(([(x, y + 1.6, zt), (x + R.uniform(-.4, .4), y + d, zt - 3), (x + R.uniform(-.8, .8), y + d - .5, lerp(zt, zb, .5)), (x + R.uniform(-1, 1), y + d - .9, zb)], [q * .7, q, q * R.uniform(.8, 1.15), q * (1.25 if zb <= z0 + .5 else .12)]))
    return S
def drips(X, Y, Z, S, k=.8):
    D = np.full(X.shape, 99, _F)
    for pts, rad in S: D = smin(D, pathsdf(X, Y, Z, pts, rad), k)
    return D
@prop(721, False)
def FrostFall(p):  # 50 통째로 언 폭포가 걸린 절벽 판(폭 28, 높이 58): 물줄기가 서로 엉겨 붙고 밑은 뿌리처럼 퍼짐. 벽 선 = y 0
    R = random.Random(721); P = pillars(R, 28, 6.0, (50, 59), foot=0); F_ = pillar_field(P, k=.5); S = []
    for i, (x, r_, z0) in enumerate(((-7.6, 1.5, -.5), (-5.4, 2.0, -.5), (-3.0, 1.3, 12), (-1.6, 2.1, -.5), (.9, 1.5, -.5), (2.6, 1.2, 20), (4.0, 2.0, -.5), (6.2, 1.7, -.5), (7.9, 1.2, 9), (-6.6, 1.0, 24), (-.2, 1.1, 30), (5.2, 1.0, 26))):
        a, o_ = R.uniform(.3, .9), R.uniform(0, 6); d = -5.4 - .35 * (i % 3); pts = [(x + a * math.sin(z * .16 + o_), d - .9 * math.sin(z * .10 + o_) - (3.4 * max(0, 1 - z / 13) ** 1.6), z) for z in [lerp(52, z0, k / 9) for k in range(10)]]; pts[0] = (x * .97, -2.6, 52.6); S.append((pts, [r_ * (.75 + .35 * abs(math.sin(k * 1.3 + o_))) * (1.35 if z0 < 0 and k > 7 else 1) if z0 < 0 or k < 7 else r_ * (.6 - .22 * (k - 7)) for k in range(10)]))
        if z0 < 0: [S.append(([(pts[7][0], pts[7][1], pts[7][2]), (x + sd * 1.8, d - 3.2, 5.2), (x + sd * 3.0 + R.uniform(-.5, .5), d - 4.4 - R.uniform(0, 1.2), -.5)], [r_ * .7, r_ * .55, r_ * .75])) for sd in (-1, 1)]
    vol(p, (-16.3, -9.4, -1.4), (16.3, 3.4, 62), .5, lambda X, Y, Z: np.maximum(F_(X, Y, Z) + facets(X, Y, Z, (.14, .14, .065), 4, .9, 2.6, .8, .08), side5(X, Y, Z, 14, 4)), 1600, (60, 68, 74), drop=BACK)
    vol(p, (-14, -13.4, -1.4), (14, -1.5, 55), .46, lambda X, Y, Z: drips(X, Y, Z, S, .40) + .30 * grain3(X, Y, Z, (.6, .6, .10), 3), 3000, FICE, "Ice", drop=lambda m, n: n.y > .6 and m.y > -4.2); snowtop(p, (-13.5, -8, 13.5, 2), 46, n=20)
@prop(722)
def IceColumn(p):  # 51 묵은 얼음을 깎아 세운 기둥(지름 11, 높이 24): 밑단 · 몸통 · 머리단. 금이 가고 군데군데 떨어져 나감
    R = random.Random(722); zz, rr = zip(*[(-2, 5.4), (1.9, 5.4), (2.5, 4.7), (3.3, 4.2), (18.4, 4.0), (19.3, 4.5), (20.0, 5.3), (22.8, 5.35), (23.7, 4.8)])
    def f(X, Y, Z): q = np.sqrt(X * X + Y * Y); th = np.arctan2(Y, X); D = np.maximum(q - np.interp(Z, zz, rr) - .10 * np.sin(th * 3 + Z * .3), Z - 23.6 - .25 * np.sin(th * 2)); return D + .55 * facets(X, Y, Z, (.17, .17, .13), 3, .7, 1.7, .9, .06) + .10 * grain3(X, Y, Z, (.7, .7, .2), 2)
    vol(p, (-6.4, -6.4, -1.2), (6.4, 6.4, 24.6), .28, f, 1500, FICE, "Ice", zcut=-.4); [shard(p, (math.cos(a) * 5.0, math.sin(a) * 5.0, 20.5), (math.cos(a) * 5.05, math.sin(a) * 5.05, 20.1 - R.uniform(.7, 1) * R.choice((1.0, 1.8, 3.4))), R.uniform(.22, .42), 5, ICE, 0, 3) for a in [TAU * i / 20 + R.uniform(-.12, .12) for i in range(20)]]; p.ground_patch(6.6, .8, col=SNOW, n=20, rings=3, mat="Snow")
@prop(723)
def IcicleBoulder(p):  # 52 고드름이 줄줄이 달린 바위(지름 14, 높이 11): 밑이 좁고 위가 부푼 회색 바위에 모난 얼음 · 눈이 두껍게 얹히고, 처마처럼 나온 가장자리마다 긴 고드름
    R = random.Random(723); L = [((0, .1, 3.0), (3.9, 3.5, 3.9), rz(20), 1.4, 1.7, -.20), ((-3.0, -.6, 3.0), (2.2, 2.4, 3.0), rz(-15) @ ry(-10), .8, 1.6, -.12), ((3.2, -.6, 2.8), (2.3, 2.4, 2.9), rz(35) @ ry(12), .8, 1.6, -.12), ((.4, -2.4, 2.4), (2.6, 1.7, 2.5), rz(8) @ rx(10), .7, 1.6, -.1)]
    chunky(p, 723, L, 900, .28, (84, 92, 99), k=.25, a=.80, s=(.20, .20, .20), b=1.8, crack=.4, fine=.26); C = [((0, .2, 6.9), (5.9, 5.2, 3.0), rz(12), 2.4, 1.72, .10), ((-2.6, -.6, 7.2), (3.6, 3.4, 2.5), rz(48), 1.5, 1.65, .10), ((2.8, .6, 7.6), (3.4, 3.4, 2.7), rz(-20), 1.5, 1.65, .10), ((.5, .3, 9.1), (3.4, 3.0, 1.9), rz(30), 1.2, 1.65, .14)]; F_ = blocks5(C, .7)
    brow = lambda X, Y: (lambda x, y: 5.1 + .55 * np.sin(x * .8 + 1) + .45 * np.sin(y * 1.0 + x * .4) + 1.1 * _n(pts3(x, y, 0 * x, (.42, .42, 1), 3), 1, 2, 8).reshape(x.shape))(np.atleast_1d(np.asarray(X, _F)), np.atleast_1d(np.asarray(Y, _F)))
    vol(p, (-8.4, -7.8, 2.4), (8.4, 7.8, 12.8), .26, lambda X, Y, Z: np.maximum(F_(X, Y, Z) + .95 * facets(X, Y, Z, (.215, .215, .23), 9, .9, 1.9, 0) + .24 * facets(X, Y, Z, (.55, .55, .55), 4, .4, 1.0, 0, seed=15), (brow(X, Y).reshape(np.shape(X)) - Z) * .75), 1500, FICE, "Ice"); t = p.tree(["Ice"])
    for i in range(112):
        a = TAU * i / 112 + R.uniform(-.05, .05); d = V(math.cos(a), math.sin(a), 0); lo = None
        for k in range(26):
            h = t.ray_cast(d * 14 + V(0, 0, 3.0 + k * .18), -d)
            if h[0] and math.hypot(h[0].x, h[0].y) > 4.4: lo = h[0]; break
        if lo and R.random() < .88: q = lo - d * .26; l = lerp(.9, 4.8, R.random() ** 1.15); shard(p, (q.x, q.y, q.z + .45), (q.x + d.x * .06, q.y + d.y * .06, max(.1, q.z - l)), .20 + .085 * l, 5, ICE, 0, 2)
def snowrock(e, c):  # 위를 보는 면에만 눈이 얹히고 옆은 서리 낀 바위
    P, N = e["P"], e["N"]; i = e["m"] == "Rock"; n = _n(P, .55, 3, 5); m = _pb.ss(.38, .72, N[:, 2] + .55 * n) * _pb.ss(.6, 2.2, P[:, 2]) * i; lu = np.clip((c @ _F([.3, .59, .11])) * 1.9, 0, 1); c = _pb.mx(c, _pb.mx(np.broadcast_to(_F([.46, .57, .64]), c.shape), np.broadcast_to(_F([.84, .90, .925]), c.shape), lu.astype(_F)), m); fr = _pb.ss(.10, .34, _n(P, .30, 3, 9) + .25 * N[:, 2]) * i * (1 - m) * .30; return oldice(e, _pb.mx(c, _F([.66, .75, .79]) + 0 * c, fr))
@prop(724, False)
def IceBridge(p):  # 53 길을 가로지른 얼음 아치(두 벽 사이 42, 트인 데 폭 28 · 높이 30): 양끝은 땅까지 겹겹이 흘러내린 굵은 얼음 덩이, 오른쪽이 한 단 높음. 밑에 고드름
    R = random.Random(4); L = []
    for sd, H in ((-1, 34.5), (1, 37.0)):
        for x, y, w, d, h in ((18.6, 0, 4.4, 5.6, H), (16.4, -3.4, 2.7, 2.6, H - 9), (20.4, -4.4, 2.8, 2.4, H - 17), (16.6, 3.6, 2.6, 2.4, H - 7), (20.2, 4.4, 2.8, 2.4, H - 14), (15.6, -5.0, 2.3, 2.0, 9.5), (19.0, -6.0, 2.5, 2.0, 7.0), (15.4, .2, 2.0, 3.4, 14), (15.8, 5.2, 2.2, 1.9, 8.0), (13.9, -3.0, 1.7, 1.9, 3.4), (14.0, 2.4, 1.8, 2.0, 4.6)):
            z = -2
            while z < h - .4: l = R.uniform(8, 15); l = h - z if h - z - l < 5 else l; L.append(((sd * x + R.uniform(-.35, .35), y + R.uniform(-.4, .4), z + l / 2), (w * R.uniform(.94, 1.06), d * R.uniform(.94, 1.06), l / 2 + .45), rz(R.uniform(-14, 14)) @ rx(R.uniform(-2, 2)), R.uniform(.7, 1.1), R.uniform(1.4, 1.7), R.uniform(0, .07))); z += l
        L += [((sd * 13.6, 0, H - 4.6), (3.6, 4.7, 3.4), ry(sd * 24), 1.2, 1.7, 0), ((sd * 11.0, -.3, H - 3.0), (3.6, 4.4, 2.4), ry(sd * 15), 1.0, 1.7, 0)]
    for x, z, w, d in ((-13, 34.4, 4.6, 5.0), (-7.2, 33.9, 4.4, 4.5), (-1.6, 34.6, 4.2, 4.7), (3.8, 34.4, 4.0, 4.3), (9.2, 36.2, 4.4, 4.9), (14.8, 36.6, 4.2, 5.2)): L.append(((x, R.uniform(-.4, .4), z), (w, d, 2.15), rz(R.uniform(-9, 9)) @ ry(R.uniform(-4, 4)), .8, 1.6, 0))
    chunky(p, 4, L, 3200, .48, FICE, "Ice", (-23, -9.4, -1.5), (23, 9.4, 41), k=.45, a=.80, s=(.14, .14, .075), b=1.7, crack=.3, fine=0, soft=.22, extra=lambda D, X, Y, Z: np.maximum(D, np.abs(X) - 22.2), zcut=-.5); t = p.tree(["Ice"])
    for i in range(44):
        x, y = R.uniform(-13, 13), R.uniform(-4.4, 4.2); h = t.ray_cast(V(x, y, 14), V(0, 0, 1))
        if h[0] and h[0].z > 20: l = lerp(.8, 6.0, R.random() ** 1.6); shard(p, (x, y, h[0].z + .35), (x + R.uniform(-.1, .1), y, h[0].z - l), .30 + .085 * l, 6, ICE, 0, 4)
@prop(725)
def SnowDrift(p):  # 54 켜켜이 솟은 얼음 판돌(폭 19, 높이 8.5)과 그 위로 쓸려 쌓인 눈: 등마루는 칼날처럼 서고 앞은 오목하게 흘러내림
    R = random.Random(725); cr = lambda x: 1.2 + 1.3 * np.sin(x * .36 + .2); hr = lambda x: .5 + 7.0 * _pb.ss(-9.5, 4.4, x) ** 1.25 * _pb.ss(10.4, 4.8, x)
    hz = lambda X, Y: (lambda t, h: h * np.where(t < 0, np.exp(-np.abs(t) / (2.0 + .32 * h)), np.exp(-(t / 1.9) ** 2)))(Y - cr(X), hr(X)) + 1.5 * np.exp(-((X + 6.2) / 3.4) ** 2 - ((Y + 2.4) / 2.4) ** 2) + 1.0 * np.exp(-((X - 6.4) / 3.0) ** 2 - ((Y + 3.4) / 2.0) ** 2)
    vol(p, (-10.4, -7.6, -.8), (10.4, 6.6, 9.2), .26, lambda X, Y, Z: Z - (hz(X, Y) + .20 * grain3(X, Y, 0 * Z, (.20, .60, 1), 1) - 1.05 * _pb.ss(.70, 1.04, np.sqrt((X / 9.8) ** 2 + (Y / 6.8) ** 2)) - .10), 1300, SNOW, "Snow", zcut=-.3); L = []
    for c, d, tz, tx, ty in (((-6.2, -3.8, .7), (3.5, 2.3, .72), 8, 5, 4), ((-5.0, -2.9, 1.95), (3.0, 2.0, .66), -8, 7, 6), ((4.8, -3.0, .9), (3.6, 2.3, .80), -10, 8, -10), ((5.6, -2.2, 2.35), (3.4, 2.2, .76), -2, 9, -17), ((5.4, -1.4, 3.9), (3.3, 2.1, .76), -14, 10, -25), ((4.8, -.5, 5.5), (3.2, 2.0, .74), -8, 10, -33), ((3.8, .3, 7.1), (3.1, 1.8, .70), -14, 10, -40), ((9.0, -4.2, .3), (1.5, 1.2, .5), 24, 6, -8), ((-1.4, -5.6, .2), (1.6, 1.2, .5), -14, 8, 6)): L.append((c, d, rz(tz) @ rx(tx) @ ry(ty), .16, 1.5, 0))
    chunky(p, 725, L, 1100, .24, FICE, "Ice", k=.05, a=.34, s=(.26, .26, .30), b=1.5, crack=.25, fine=.10, zcut=-.3)
@prop(726)
def BigShard(p):  # 85 보랏빛 바위 첨탑에 통째로 박힌 거울(폭 13, 높이 25). 거울면 = 앞(-Y)
    R = random.Random(726); L = [(-.4, 1.2, 4.8, 25.5, (-.02, .01), .86, -3, 6, .4, (.2, 0)), (2.6, 1.0, 3.6, 15.5, (.02, 0), .72, -3, 5, 1.2, (-.4, 0)), (-3.6, .8, 2.6, 11.0, (-.03, 0), .70, -3, 5, 2, (.4, 0)), (-5.0, -.6, 1.7, 7.6, (-.05, 0), .85, -3, 5, .3, (.3, 0)), (5.6, -.4, 1.9, 5.6, (.06, 0), .85, -3, 5, 1.4, (-.3, 0))]; F_ = crags(L, .3)
    vol(p, (-8, -5, -1.2), (8.5, 6.5, 27), .32, lambda X, Y, Z: smax(F_(X, Y, Z) + 1.0 * facets(X, Y, Z, (.17, .17, .085), 4, .8, 2.1, .8, .07) + .3 * facets(X, Y, Z, (.42, .42, .24), 8, .4, 1.1, 0, seed=15), -np.maximum.reduce([Y + 2.35 - .10 * Z, np.abs(X - .5) - 3.5, Z - 17.5]), .15), 1500, SLT, zcut=-.4)
    poly5(p, [(-3.1, .3), (3.7, .3), (3.9, 4.0), (3.4, 9.6), (3.6, 12.4), (1.6, 14.6), (.9, 17.6), (-.2, 15.8), (-1.6, 15.2), (-2.6, 11.0), (-2.4, 7.0), (-3.3, 4.2)], at(.2, -3.05, .2) @ rx(-5.5), .55); [boulder5(p, R, c, d, 15, 3, tint(SLT, R.uniform(.88, 1.12)), bevel=.04) for c, d in (((-3.6, -3.4, .8), (1.7, 1.2, 1.3)), ((-.6, -4.2, .5), (1.4, 1.0, .9)), ((3.0, -4.0, .6), (1.6, 1.1, 1.1)), ((6.4, -2.4, .7), (1.5, 1.2, 1.2)), ((-6.6, -2.2, .5), (1.2, .9, .9)))]
def leanshard(p, seed, L_, w, tilt, col=MIR):  # 86 길가에 비스듬히 꽂힌 거울 조각 하나
    R = random.Random(seed); crag(p, seed, [cg(R, math.cos(a) * w * .42, math.sin(a) * 1.6 + .6, R.uniform(1.0, 1.9), R.uniform(1.0, 3.4), .1, .4) for a in [TAU * i / 6 + R.uniform(-.3, .3) for i in range(6)]], 420, .3, SLT, .5, (.24, .24, .2)); plate5(p, at(0, 0, -.6) @ ry(tilt) @ rx(-9), L_, w, .6, 9, seed, .8, col)
@prop(727)
def LeanShardA(p): leanshard(p, 727, 21, 5.6, 30, MIR_F)
@prop(728)
def LeanShardB(p): leanshard(p, 728, 13, 4.6, -24, MIR_I)
@prop(729)
def ShardHeap(p):  # 88 흩어진 거울 조각 더미(폭 14): 자갈 위에 납작하게 깔리고 한두 장만 꽂힘
    R = random.Random(729); p.ground_patch(5.2, .7, col=tint(SLT, .72), n=22, rings=4, mat="Rock"); rubble5(p, R, 34, 5.6, 4.6, .8, (.25, .85), SLT)
    for i in range(17): a, q = R.uniform(0, TAU), R.random() ** .5; L_ = R.uniform(1.4, 2.9); plate5(p, at(math.cos(a) * q * 5.8, math.sin(a) * q * 4.8, .95 * (1 - q * .85) + .12) @ rz(R.uniform(0, 360)) @ rx(-84 + R.uniform(-14, 22)) @ at(0, 0, -L_ / 2), L_, L_ * R.uniform(.65, .95), .16, 6, i, 1.0)
    plate5(p, at(-3.0, .6, .5) @ rz(-20) @ rx(-24) @ ry(-14), 3.6, 2.2, .2, 7, 61, .9); plate5(p, at(2.4, 1.2, .4) @ rz(24) @ rx(-32) @ ry(20), 2.8, 1.8, .2, 7, 62, .9)
def poly5(p, pts, M=Matrix(), th=.5, mat="Mirror", col=None, ins=.12):  # 꼭짓점을 그대로 준 판((x, z) 차례로, 오목해도 됨). 앞 = -Y
    from mathutils.geometry import tessellate_polygon
    k = len(pts); c = V(sum(a for a, _ in pts) / k, 0, sum(b for _, b in pts) / k); q = [V(a, 0, b) for a, b in pts]; e = [v + (c - v).normalized() * ins for v in q]; vs = [M @ V(v.x, -th / 2, v.z) for v in e] + [M @ v for v in q] + [M @ V(v.x, th / 2, v.z) for v in e]; T_ = tessellate_polygon([[v.copy() for v in e]]); f = [list(t) for t in T_]; A_, B_, C_ = (vs[f[0][j]] for j in range(3)); ok = (B_ - A_).cross(C_ - A_).dot(M.to_3x3() @ V(0, -1, 0)) > 0; f = f if ok else [t[::-1] for t in f]
    area = sum(pts[i][0] * pts[(i + 1) % k][1] - pts[(i + 1) % k][0] * pts[i][1] for i in range(k)); sd = [[i, k + i, k + (i + 1) % k, (i + 1) % k] for i in range(k)] + [[k + i, 2 * k + i, 2 * k + (i + 1) % k, k + (i + 1) % k] for i in range(k)]; sd = sd if area > 0 else [t[::-1] for t in sd]
    fs = f + [[2 * k + i for i in t][::-1] for t in f] + sd; p.raw(mat, vs, fs, [col or MIR] * len(fs))
def bar5(p, a, b, w, d, M=Matrix(), col=None, mat="Rock", y=0.0, seg=6.0, R=None, bev=.12, dep=(.02, .10), ro=.12):  # 두 점((x, z))을 잇는 네모 테(길면 토막냄)
    e = V(b[0] - a[0], 0, b[1] - a[1]); n = max(1, round(e.length / seg)); ang = math.atan2(e.x, e.z)
    for j in range(n): t = (j + .5) / n; p.chunk((w * (R.uniform(.92, 1.08) if R else 1), d, e.length / n * 1.02), M @ at(a[0] + e.x * t, y, a[1] + e.z * t) @ Matrix.Rotation(ang, 4, "Y"), cuts=7, depth=dep, bevel=bev, jit=.03, rough=ro, base=False, col=tint(col or DKS, R.uniform(.92, 1.1) if R else 1), mat=mat)
@prop(730)
def MirrorGate(p):  # 89 두 장이 기대어 선 거울 문(폭 34, 높이 40). 지나는 틈 = 밑 폭 13
    R = random.Random(730)
    for s_ in (-1, 1):
        f = lambda L: [(s_ * a, b) for a, b in L]; poly5(p, f([(6.4, -.8), (5.9, 7.0), (6.5, 8.6), (5.0, 15.0), (4.1, 16.2), (3.9, 23.0), (2.0, 30.2), (4.1, 33.2), (8.4, 28.8), (10.6, 18.0), (13.4, -.8)]), th=.8); [bar5(p, (s_ * a[0], a[1]), (s_ * b[0], b[1]), w, 2.4, col=tint(SLT, .82), R=R, seg=9) for a, b, w in (((14.3, -1), (9.4, 29.2), 1.7), ((9.5, 29.0), (3.9, 34.4), 1.6), ((4.2, 34.2), (.2, 40.4), 1.3))]
        crag(p, 740 + s_, [cg(R, s_ * 11 + x, y, r, z, .08, .4) for x, y, r, z in ((1.4, 2.0, 3.0, 4.2), (-3.4, .8, 2.0, 2.4), (4.6, -.2, 2.6, 3.8), (.8, -2.4, 2.2, 2.2), (6.8, 1.6, 1.8, 2.0), (-3.6, -1.9, 1.5, 1.3), (4.4, -3.2, 1.4, 1.2))], 700, .32, SLT, .7, (.2, .2, .16))
    p.chunk((4.2, 2.0, 8.4), at(0, 0, 35.4), cuts=0, bevel=.02, base=False, col=SLT) if False else poly5(p, [(0, 29.6), (2.9, 34.4), (0, 39.4), (-2.9, 34.4)], th=1.5, mat="Rock", col=tint(SLT, 1.08), ins=.5); p.scatter(12, 4, 15, (.3, .8), col=SLT)
@prop(731)
def ShardPole(p):  # 90 거울 조각을 매단 길 표시 장대(높이 14): 휘어진 통나무에 가로대를 묶고 노끈으로 조각을 늘어뜨림
    stick5(p, [(-1.0, 0, -.8), (-.6, .1, 4.5), (-.1, .1, 9), (.5, 0, 14.0)], [.46, .40, .36, .30], (106, 88, 66)); stick5(p, [(-3.8, -.2, 13.0), (0, -.25, 12.4), (4.2, -.2, 11.4)], [.26, .30, .22], (112, 92, 68)); lash(p, (.3, -.05, 12.4), .48, V(0, 0, 1), .11, 4); lash(p, (.3, -.15, 12.3), .44, V(1, 0, -.2), .10, 3); R = random.Random(7); p.rope([V(-.4, -.3, 12.4), V(1.0, -.5, 11.5), V(2.2, -.4, 11.75)], .07)
    for i, (x, l, L_) in enumerate(((-3.3, 3.0, 2.1), (-2.5, 5.2, 1.9), (-1.6, 2.0, 1.4), (-.9, 3.8, 1.2), (1.4, 3.2, 2.0), (2.1, 5.4, 1.5), (2.9, 1.7, 1.3), (3.7, 3.6, 1.7))): z = 12.45 - x * .20 + (.1 if x < 0 else 0); p.rope([V(x, -.25, z + .25), V(x + .05, -.32, z - l * .5), V(x + .02, -.3, z - l)], .05); plate5(p, at(x + .02, -.3, z - l + .15) @ rx(180) @ rz(R.uniform(-40, 40)), L_, L_ * .62, .13, 6, i + 50, .85); lash(p, (x, -.22, z + .02), .26, V(1, 0, -.2), .035, 2)
FROSTS = dict(size=1024, wear=.6, wearw=1.6, dirt=0, streak=.08, ao=.85, hook=oldice, fit=0, edge=.045, clay=34, brushy=.18)
SHARDS = dict(size=512, lamp=(.68, 1.22), sat=.66, cool=.02, gain=.86, wear=.8, wearw=1.6, cont=1.05, dirt=.2, dirtc=(60, 54, 66), streak=.2, hook=silver)
LOOK5.update(FrostFall=dict(FROSTS, see=50, far=(16, 52, .5), hook=sided(lambda e, c: oldice(e, c, (.18, .30, .34), (.62, .76, .79), up=.50, fr=.30, ck=0))), IceColumn=dict(FROSTS, see=51, size=512), IcicleBoulder=dict(FROSTS, see=52, size=512, clay=24), IceBridge=dict(FROSTS, see=53), SnowDrift=dict(FROSTS, see=54, size=512), BigShard=dict(SHARDS, no=85, size=1024), LeanShardA=dict(SHARDS, no=85), LeanShardB=dict(SHARDS, no=85), ShardHeap=dict(SHARDS, no=88), MirrorGate=dict(SHARDS, no=89, size=1024, fit=.3), ShardPole=dict(SHARDS, no=90, size=256))


# ════════ 거울 · 용암 · 이프리트의 잠자리 ════════
DKS, DKS_L, RUSTY = (74, 72, 76), (104, 100, 102), (112, 66, 44)
def frame5(p, seed, col=DKS, ped=False, iron=(66, 58, 56), glow=False, step=False):  # 25 · 43 · 87 집보다 큰 거울의 틀. 유리 자리 = 폭 11, 높이 17.6(z 4.4~22), y 0
    R = random.Random(seed)
    for s_ in (-1, 1):
        bar5(p, (s_ * 7.7, 2.2), (s_ * 7.7, 23.4), 2.2, 2.7, col=col, R=R, seg=11, ro=.14, dep=(.03, .14)); blk(p, s_ * 7.9, 0, 22.2, 3.7, 3.7, 3.7, at(0, 0, 0), tint(col, 1.05), 8, (.02, .12), .13, .14); rivet(p, s_ * 7.9, -2.0, 24.2, .5, col=iron)
        z = 1.8
        for k, (w, d, h) in enumerate(((3.6, 5.2, 4.2), (3.0, 4.3, 3.9), (2.5, 3.6, 3.4))): blk(p, s_ * (9.9 - k * .24), .1, z, w, d, h * .97, at(0, 0, 0) @ rz(R.uniform(-2, 2)), tint(col, R.uniform(.9, 1.06)), 8, (.03, .15), .13, .18); glow and k < 2 and p.raw("Glow", [V(s_ * (9.9 - k * .24) + a * w * .47, .1 + b_ * d * .47, z + h - .10) for a, b_ in ((-1, -1), (1, -1), (1, 1), (-1, 1))] + [V(s_ * (9.9 - k * .24) + a * w * .47, .1 + b_ * d * .47, z + h + .05) for a, b_ in ((-1, -1), (1, -1), (1, 1), (-1, 1))], [[0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]], [(255, 120, 40)] * 4); z += h
        if step: continue
        blk(p, s_ * 10.0, -.1, -.7, 4.4, 8.0, 2.6, col=tint(col, .92), cuts=9, dep=(.03, .15), bev=.14, ro=.2); [p.chunk((3.0, 4.0, 2.0), at(s_ * 10.2, q * 5.2, .3) @ rx(-q * 14), cuts=8, depth=(.03, .16), bevel=.16, rough=.2, base=False, col=tint(col, .88)) for q in (-1, 1)]
    bar5(p, (-6.4, 23.5), (6.4, 23.5), 2.4, 2.8, col=col, R=R, seg=13, ro=.16, dep=(.03, .15)); blk(p, 0, 0, 1.0, 17.0, 3.4, 2.4, col=tint(col, .96), cuts=9, dep=(.02, .12), bev=.12, ro=.16)
    if ped:
        poly5(p, [(-5.6, 24.4), (5.6, 24.4), (.0, 28.8)], th=2.2, mat="Rock", col=tint(col, .9), ins=.3); [bar5(p, (s_ * 6.4, 24.7), (0, 29.6), 1.5, 3.0, col=tint(col, 1.06), R=R, seg=9) for s_ in (-1, 1)]; [bar5(p, (s_ * 2.4, 23.2), (s_ * 2.0, 28.6), 1.0, 3.5, col=iron, mat="Iron", seg=9, bev=.08) for s_ in (-1, 1)]
    else: [blk(p, x, 0, 24.4, w, 2.6, h, at(0, 0, 0) @ ry(R.uniform(-3, 3)), tint(col, R.uniform(.95, 1.1)), 7, (.03, .14), .16, .2) for x, w, h in ((-1.6, 3.6, 1.5), (1.8, 3.0, 2.1), (4.0, 1.8, 1.0))]
    if step: blk(p, 0, -.2, -.7, 26, 9.6, 1.8, col=tint(col, .9), cuts=10, dep=(.02, .12), bev=.12, ro=.2); blk(p, 0, -.1, 1.0, 22, 6.6, 1.3, col=tint(col, 1.0), cuts=10, dep=(.02, .12), bev=.12, ro=.2)
    for a, b_ in (((-6.05, 3.8), (-6.05, 22.6)), ((6.05, 3.8), (6.05, 22.6)), ((-6.6, 4.0), (6.6, 4.0)), ((-6.6, 22.4), (6.6, 22.4))):  # 못 박은 쇠테
        bar5(p, a, b_, 1.15, .75, col=iron, mat="Iron", y=-1.35, seg=30, bev=.06, dep=(.005, .03), ro=.03); n = 9 if a[0] == b_[0] else 5; [rivet(p, lerp(a[0], b_[0], (i + .5) / n), -1.78, lerp(a[1], b_[1], (i + .5) / n), .24, col=tint(iron, 1.35)) for i in range(n)]
    [p.stone(R.uniform(.4, .9), at(R.uniform(-9, 9), R.uniform(-5.8, -4.2), .2), col=tint(col, R.uniform(.85, 1.1)), flat=.65, cuts=7) for _ in range(5)]
@prop(741)
def GreatMirror(p): frame5(p, 741, glow=True)  # 25 · 43 거울 틀(유리는 GlassHot · GlassCold)
def glass5(kind):  # 뿌연 거울면 그림: 피어오르는 구름무늬 · 가장자리는 어둡게
    def f(t):
        q = t.p; w = np.stack([_n(q, .16, 3, 1), _n(q, .16, 3, 2), _n(q, .16, 3, 3)], 1); a = _n(q + 2.6 * w, .13, 4, 4); b = _n(q + 3.6 * w + 9, (.22, .22, .15), 3, 5); e = np.maximum(np.abs(q[:, 0]) / 5.6, np.abs(q[:, 2] - 13.2) / 8.9); ed = _pb.ss(.62, 1.0, e + .16 * a); v = np.clip(.44 + 1.15 * a + .35 * b, 0, 1)
        if kind == "hot": c = _pb.mx(_F([.125, .125, .125]) + 0 * t.c, _F([.47, .47, .45]) + 0 * t.c, v ** 1.35); low = _pb.ss(15.5, 4.5, q[:, 2] + 7 * a); c = _pb.mx(c, _F([.60, .17, .13]) * (.55 + .75 * v)[:, None], np.clip(low * .80 + .55 * _pb.ss(.76, 1.0, e + .12 * a), 0, .92)); c = _pb.mx(c, _F([.96, .33, .22]) + 0 * c, _pb.ss(.90, 1.02, e + .06 * a) * .75)
        else: c = _pb.mx(_F([.30, .42, .47]) + 0 * t.c, _F([.78, .88, .89]) + 0 * t.c, v ** 1.1); c = _pb.mx(c, _F([.70, .88, .90]) + 0 * c, _pb.ss(.86, 1.0, e + .10 * a) * .7)
        return c, 0 * a
    return f
def pane5(p, mat="Pane5"): p.raw(mat, [V(-5.7, 0, 4.1), V(5.7, 0, 4.1), V(5.7, 0, 22.3), V(-5.7, 0, 22.3)], [[0, 1, 2, 3]], [(255, 255, 255)])
MATS.update(Pane5=.2)
@prop(742, False)
def GlassHot(p): pane5(p)
@prop(743, False)
def GlassCold(p): pane5(p)
@prop(744)
def FrozenMirror(p):  # 55 두꺼운 얼음 덩어리에 통째로 갇힌 거울: 쇠테와 뿌연 거울면만 비침
    frame5(p, 744, col=(82, 92, 96)); R = random.Random(4); p.raw("Frz", [V(-5.7, -.9, 4.1), V(5.7, -.9, 4.1), V(5.7, -.9, 22.3), V(-5.7, -.9, 22.3)], [[0, 1, 2, 3]], [(255, 255, 255)])
    def f(X, Y, Z): b = lambda x0, x1, y0, y1, z0, z1, r: np.sqrt(np.maximum(np.maximum(x0 + r - X, X - x1 + r), 0) ** 2 + np.maximum(np.maximum(y0 + r - Y, Y - y1 + r), 0) ** 2 + np.maximum(np.maximum(z0 + r - Z, Z - z1 + r), 0) ** 2) - r; D = b(-11.0, 11.0, -2.5, 3.2, 8.4, 28.6, 1.6); D = smax(D, -b(-6.6, 6.6, -9, -.5, 3.6, 22.9, .5), .5); return D + .35 * grain3(X, Y, Z, (.35, .35, .10), 2) + .45 * facets(X, Y, Z, (.13, .13, .07), 6, .5, 1.2, .4, .05)
    vol(p, (-13, -4.4, 6.6), (13, 5, 31), .36, f, 1700, FICE, "Ice"); [shard(p, (s_ * (9.6 + a), y, 9.2), (s_ * (9.6 + a), y, 9.2 - l), .5 + .07 * l, 6, ICE, 0, 4) for s_ in (-1, 1) for a, y, l in ((-1.2, -2.0, 3.2), (0, -2.1, 5.4), (1.0, -1.6, 2.6), (.4, 1.8, 4.4))]
    icicles(p, -10.4, 10.4, -2.2, 27.6, 9, (.6, 1.8), .30, .1); snowcap(p, -10.4, 10.4, -2.2, 3.0, 28.0, 1.2, 14); p.ground_patch(1, 1.5, col=SNOW, n=24, rings=4, mat="Snow", m=at(0, -.4, -.1) @ Matrix.Diagonal((13.5, 7.4, 1, 1))); [snowcap(p, s_ * 10 - 2, s_ * 10 + 2, -3.6, 3.6, 1.7, .8, 7) for s_ in (-1, 1)]
def frz5(t):  # 얼음 너머 거울면: 뿌연 청회색 + 비스듬한 빛줄기 + 가장자리 성에
    q = t.p; a = _n(q, .14, 4, 4); d = (q[:, 0] * .72 + q[:, 2] * .62); st = _pb.ss(.05, .42, _n(np.stack([d * .55, 0 * d, 0 * d], 1), 1, 2, 3)); e = np.maximum(np.abs(q[:, 0]) / 5.6, np.abs(q[:, 2] - 13.2) / 8.9); c = _pb.mx(_F([.30, .39, .42]) + 0 * t.c, _F([.55, .66, .69]) + 0 * t.c, np.clip(.45 + .9 * a, 0, 1)); c = _pb.mx(c, _F([.70, .80, .82]) + 0 * c, st * .42); return _pb.mx(c, _F([.78, .87, .89]) + 0 * c, _pb.ss(.80, 1.0, e + .30 * _n(q, .7, 4, 8)) * .8), 0 * a
_pb.PAINT.update(Frz=frz5); MATS.update(Frz=.2)
@prop(745)
def BurstMirror(p):  # 87 유리가 터져 나간 거울 틀(지붕 모양 머리). 남은 조각이 테에 박힘
    frame5(p, 745, col=(76, 76, 80), ped=True, step=True); R = random.Random(9)
    for i in range(17):
        a = TAU * i / 17 + R.uniform(-.12, .12); x, z = math.cos(a), math.sin(a); k = min(5.9 / max(1e-3, abs(x)), 9.3 / max(1e-3, abs(z))); q = V(x * k, 0, 13.2 + z * k); d = V(-x + R.uniform(-.35, .35), 0, -z * 1.2 + R.uniform(-.35, .35)).normalized(); L_ = R.uniform(1.6, 5.2) * (1.35 if z < -.6 or i % 5 == 0 else 1); plate5(p, Matrix.Translation(q - d * .5) @ Matrix.Rotation(math.atan2(d.x, d.z), 4, "Y"), L_, L_ * R.uniform(.45, .75), .22, 6, i + 70, 1.15)
@prop(746, False)
def FloatShards(p):  # 87 허공에 멈춘 조각들(반원으로 흩어짐, 폭 44 · 높이 26). 틀 앞에 놓음
    R = random.Random(746)
    for i in range(26): a = lerp(-.25, math.pi + .25, (i + R.random()) / 26); q = R.uniform(8.5, 20); L_ = lerp(1.4, 5.0, R.random() ** 1.4); plate5(p, at(math.cos(a) * q, -R.uniform(1, 11), 12 + math.sin(a) * q * .62 + R.uniform(-3, 2)) @ rz(R.uniform(-50, 50)) @ ry(R.uniform(0, 360)) @ rx(R.uniform(-30, 30)) @ at(0, 0, -L_ / 2), L_, L_ * R.uniform(.4, .7), .24, 6, i + 90, 1.1)
@prop(747)
def MirrorPiece(p):  # 26 용암 바위 더미에 비스듬히 박힌 거울 조각: 오른쪽과 위는 틀이 남고 왼쪽 위는 깨짐(폭 14, 높이 13)
    R = random.Random(747); M = at(.4, .2, .2) @ ry(-13) @ rx(-9); G_ = [(-4.4, -.5), (3.6, -.5), (3.9, 11.9), (.2, 12.3), (-1.0, 11.0), (-1.7, 8.6), (-3.2, 8.2), (-3.7, 6.2), (-4.4, 5.2)]; poly5(p, G_, M, .32, "Hot", (255, 255, 255), .03)
    for a, b_, w, d, c, mt, y in (((4.4, -1), (4.7, 13), 1.05, 1.5, DKS, "Rock", 0), ((4.9, 12.7), (.4, 13.1), 1.1, 1.5, DKS, "Rock", 0), ((3.72, -.6), (3.95, 12.2), .66, .5, (66, 58, 56), "Iron", -.8), ((4.1, 12.0), (.4, 12.35), .66, .5, (66, 58, 56), "Iron", -.8), ((-4.9, -1), (-5.1, 5.0), 1.1, 1.5, DKS, "Rock", 0), ((-4.35, -.6), (-4.5, 4.6), .5, .5, (66, 58, 56), "Iron", -.8)): bar5(p, a, b_, w, d, M, c, mt, y, 8, R if mt == "Rock" else None, .10)
    p.chunk((2.0, 2.2, 1.8), M @ at(4.6, 0, 13.1), cuts=7, depth=(.03, .14), bevel=.14, rough=.16, base=False, col=DKS); [rivet(p, 0, 0, 0, .17, M @ at(3.86, -1.12, z), (100, 88, 84)) for z in (1.5, 3.8, 6.1, 8.4, 10.7)]
    hz = lambda x, y: 3.6 * np.exp(-((x / 4.6) ** 2 + (y / 3.4) ** 2)); ed = lambda x, y: np.sqrt((x / 8.2) ** 2 + (y / 6.2) ** 2)
    vol(p, (-9, -7, -.8), (9, 7, 6.4), .26, lambda X, Y, Z: (Z - (hz(X, Y) + .8 - 1.5 * _pb.ss(.60, 1.05, ed(X, Y)))) * .85 + 1.0 * facets(X, Y, Z, (.40, .40, .40), 2, 1.0, 2.0, 1.1, .16) + .24 * facets(X, Y, Z, (.95, .95, .95), 6, .5, 1.0, 0, seed=15), 2000, (38, 35, 36), zcut=-.3); n = 24; ring = lambda k: [V(math.cos(TAU * i / n) * 8.0 * k, math.sin(TAU * i / n) * 6.0 * k, float(hz(math.cos(TAU * i / n) * 8.0 * k, math.sin(TAU * i / n) * 6.0 * k)) + .18 - .9 * float(_pb.ss(.55, 1.0, np.array(k)))) for i in range(n)]; vs = [V(0, 0, 3.8)] + [q for k in (.2, .4, .6, .8) for q in ring(k)]; p.raw("Glow", vs, [[0, 1 + i, 1 + (i + 1) % n] for i in range(n)] + [[1 + j * n + i, 1 + (j + 1) * n + i, 1 + (j + 1) * n + (i + 1) % n, 1 + j * n + (i + 1) % n] for j in range(3) for i in range(n)], [(255, 116, 36)] * (4 * n))
def lavarock(p, seed, R0, H, bumps=(), tris=1100, h=.26, sq=.8, col=BLK, gl=1.0):  # 식다 만 용암 바위 더미: 금 사이로 붉은 속(Glow)
    o = seed * 1.7
    def hgt(X, Y): e = np.sqrt((X / R0) ** 2 + (Y / (R0 * sq)) ** 2); z = H * .42 * (1 - e ** 2.2); z = z + sum(q * np.exp(-(((X - a) / 2.3) ** 2 + ((Y - b) / 1.9) ** 2)) * .55 for a, b, q in bumps); return z - 1.6 * _pb.ss(.86, 1.06, e)
    def f(X, Y, Z): q = pts3(X, Y, 0 * Z, (.34, .34, 1), o); q = q + .35 * np.stack([_n(q, .9, 2, 1), _n(q, .9, 2, 2), 0 * q[:, 0]], 1); a, b, i, v = _w(q, 1, 1, 7); e = (b - a).reshape(X.shape); return Z - hgt(X, Y) - .75 * _pb.ss(.0, .15, e) + .55 - .32 * (i.reshape(X.shape) - .5) + .14 * grain3(X, Y, Z, (.8, .8, .8), o)
    vol(p, (-R0 - .8, -R0 * sq - .8, -.8), (R0 + .8, R0 * sq + .8, H + 2.6), h, f, tris, col, zcut=-.3)
    if gl:
        n = 26; vs, fs = [], []; X, Y = np.meshgrid(np.linspace(-R0 * .9, R0 * .9, n), np.linspace(-R0 * sq * .9, R0 * sq * .9, n)); Z = hgt(X.astype(_F), Y.astype(_F)) - .34; vs = [V(a, b, c) for a, b, c in zip(X.ravel(), Y.ravel(), Z.ravel())]
        for j in range(n - 1):
            for i in range(n - 1):
                q = [j * n + i, j * n + i + 1, (j + 1) * n + i + 1, (j + 1) * n + i]
                if max(math.hypot(vs[k].x / R0, vs[k].y / (R0 * sq)) for k in q) < .84: fs.append(q)
        p.raw("Glow", vs, fs, [(255, 116, 36)] * len(fs))
hot5, cold5 = glass5("hot"), glass5("cold")
def hot5c(t): t = _pb.T(t); q = t.p; w = _n(q, .30, 3, 2); e = np.maximum(np.abs(q[:, 0] + 1.1 + (q[:, 2] - 6) * .23) / 4.7, np.abs(q[:, 2] - 6.0) / 6.8); a = _n(q + 1.6 * np.stack([w, w, w], 1), .24, 4, 4); v = np.clip(.44 + 1.2 * a, 0, 1); c = _pb.mx(_F([.13, .13, .13]) + 0 * t.c, _F([.46, .46, .44]) + 0 * t.c, v ** 1.3); low = np.maximum(_pb.ss(8.5, 1.5, q[:, 2] + 4 * a), _pb.ss(.66, 1.02, e + .14 * a)); c = _pb.mx(c, _F([.62, .16, .12]) * (.55 + .75 * v)[:, None], np.clip(low * .92, 0, .94)); return _pb.mx(c, _F([1.0, .36, .22]) + 0 * c, _pb.ss(.90, 1.04, e + .08 * a) * .85), 0 * a
def hot5b(t): t = _pb.T(t); t["p"] = (t.p - _F([1.2, 0, 6.0])) * _F([1.5, 1, 1.4]) + _F([0, 0, 12.6]); return hot5(t)
_pb.PAINT.update(Hot=hot5b); MATS.update(Hot=.2)
def hell_ref(num, **k): return dict(dict(HELLL, no=num, see=num, wearw=1.8, size=512), **k)
LOOK5.update(GreatMirror=dict(no=87, see=25, size=1024, wear=1.0, wearw=1.6, rust=.9, dirt=.3, dirtc=(50, 44, 44), gain=1.0, fit=.8), GlassHot=dict(see=25, fit=0, size=512, ao=0, dirt=0, streak=0, wear=0, light=1.0, brush=1, paint=dict(Pane5=hot5)), GlassCold=dict(see=43, fit=0, size=512, ao=0, dirt=0, streak=0, wear=0, brush=1, paint=dict(Pane5=cold5)), FrozenMirror=dict(FROSTS, see=55, rust=.6), BurstMirror=dict(SHARDS, no=87, size=1024, fit=.8, rust=.9), FloatShards=dict(SHARDS, see=87, fit=0, dirt=0, ao=.3), MirrorPiece=hell_ref(26, no=20, fit=.0, glow=((255, 96, 30), .45, .5), size=512, light=.80, paint=dict(Hot=hot5c)))


# ──── 용암
LAVA_C = (255, 150, 60)
def lava5(t):  # 천천히 흘러내리는 용암: 결을 따라 노랗게 단 줄기, 가장자리로 갈수록 검붉음, 드문 검은 껍질
    q = t.p; w = np.stack([_n(q, .22, 2, k) for k in (1, 2, 3)], 1); st = _n(q * _F([1, 1, .10]) + .9 * w, .75, 3, 4); s2 = _n(q * _F([1, 1, .16]) + 1.0 * w + 7, 1.7, 2, 5); k = np.clip(.52 + .95 * st + .42 * s2, 0, 1); c = _pb.mx(_F([.74, .15, .03]) + 0 * t.c, _F([1.0, .44, .09]) + 0 * t.c, _pb.ss(.10, .55, k)); c = _pb.mx(c, _F([1.0, .70, .22]) + 0 * c, _pb.ss(.60, .98, k) * .85); d1, d2, i, v = _w(q * _F([1, 1, .42]) + 1.0 * w, .30, 1, 6); return _pb.mx(c, _F([.26, .06, .03]) + 0 * c, (i > .80) * _pb.ss(.50, .20, d1 + .30 * _n(q, 1.2, 3, 7)) * .85), 0 * k
_pb.PAINT.update(Lava=lava5); MATS.update(Lava=1)
def river5(p, pts, w, M=Matrix(), n=7, mat="Lava", bulge=.35, y=0):  # 길을 따라 흐르는 넓은 띠(가운데가 볼록). pts = (x, y, z), w = 폭들, 앞 = -Y
    P = [Vector(q) for q in pts]; vs, fs = [], []
    for i, q in enumerate(P):
        d = (P[min(i + 1, len(P) - 1)] - P[max(i - 1, 0)]).normalized(); sd = V(1, 0, 0); nn = sd.cross(d).normalized(); nn = nn if nn.y < .2 or nn.z > .2 else -nn
        for j in range(n): t = j / (n - 1) * 2 - 1; vs.append(M @ (q + sd * t * w[i] / 2 * (1 + .06 * math.sin(i * 2.1 + j)) + nn * bulge * (1 - t * t)))
    for i in range(len(P) - 1): fs += [[i * n + j, i * n + j + 1, (i + 1) * n + j + 1, (i + 1) * n + j] for j in range(n - 1)]
    A_, B_, C_ = (vs[fs[len(fs) // 2][k]] for k in range(3)); o = M.inverted().to_3x3() @ (B_ - A_).cross(C_ - A_); fs = fs if (o.y < 0 if abs(o.y) > abs(o.z) else o.z > 0) else [f[::-1] for f in fs]; p.raw(mat, vs, fs, [LAVA_C] * len(fs), True)
def fallrock(p, s=61):  # 21 용암이 쏟아지는 절벽(폭 28, 밑 -30 ~ 꼭대기 58). 물길 = x 0, 폭 8
    R = random.Random(s); P = pillars(R, 28, 7.4, (50, 60), foot=0, ledge=0); F_ = pillar_field(P); L = pillars(R, 28, 7.8, (20, 34), foot=0, ledge=0)
    for c in L: c["top"] -= 26
    G_ = pillar_field(L, W=28, body=(1.6, 2)); o = 6.1
    def f(X, Y, Z): D = np.minimum(F_(X, Y, np.maximum(Z, 8)), G_(X, Y, Z)); D = np.maximum(D, -30.6 - Z) + facets(X, Y, Z, (.13, .13, .07), o, .8, 1.7, .6, .07) + facets(X, Y, Z, (.34, .34, .20), o + 9, .14, .34, .10, .08, seed=15); w = 4.0 + .5 * np.sin(Z * .3); ch = np.maximum(np.abs(X) - w, Y + 1.8 + 2.2 * _pb.ss(44, 50, Z)); ch = np.maximum(ch, Z - 60); return np.maximum(smax(D, -ch, .8), side5(X, Y, Z, 14, 6.1))
    vol(p, (-16.3, -11, -31), (16.3, 3.4, 65), .52, f, 3600, BLK, drop=lambda m, n: (n.y > .55 and m.z < 45 and m.y > 1.2) or (m.y > 2.2 and m.z < 44) or m.z < -30.3)
def ember(k=1.0, zmax=9.0, lo=.88, c1=(1.0, .42, .10)):  # 깊은 틈 속이 벌겋게 달아 있음(그림으로)
    def f(e, c): P = e["P"]; m = _pb.ss(lo, lo - .34, e["near"]) * _pb.ss(-.02, .20, _n(P, .20, 3, 61)) * _pb.ss(zmax, zmax * .35, P[:, 2]) * (e["m"] == "Rock"); return _pb.mx(c, _F(c1) * (.45 + .75 * m[:, None]), np.clip(m * k, 0, .95))
    return f
@prop(751, False)
def LavaFall(p): fallrock(p)
@prop(752, False)
def LavaStream(p):  # 21 쏟아지는 용암 줄기(폭 7.4, z -30 ~ 49). LavaFall 앞에 겹쳐 놓음
    Z = [(1.2, 49.6), (-1.6, 49.4), (-3.6, 47.4), (-4.4, 43), (-4.7, 36), (-4.6, 28), (-5.0, 20), (-4.8, 12), (-5.2, 4), (-5.0, -4), (-5.4, -12), (-5.2, -20), (-6.0, -27), (-8.6, -29.6)]; river5(p, [(.3 * math.sin(z * .2), y, z) for y, z in Z], [6.4, 6.6, 6.8, 7.0, 7.2, 6.9, 7.3, 7.0, 7.4, 7.2, 7.6, 7.6, 8.8, 12.0], n=9, bulge=.7)
def slabs5(p, seed, R0, n, sq=1.0, z=.9, gap=.5, col=BLK, gl=True, tilt=.05):  # 갈라진 검은 판: 틈으로 붉은 속이 보임
    q = [(R0 * math.cos(TAU * i / 9) * (1 + .10 * math.sin(i * 2.7 + seed)), R0 * sq * math.sin(TAU * i / 9) * (1 + .10 * math.sin(i * 3.1 + seed))) for i in range(9)]
    for a, c in cells(p, q, n, gap): prism(p, [(v.x, v.y) for v in c], -.6, z + U(p, -.22, .22), .2, tint(col, U(p, .85, 1.15)), tilt=tilt)
    if gl: k = 20; p.raw("Glow", [V(0, 0, z * .42)] + [V(R0 * .90 * math.cos(TAU * i / k), R0 * sq * .90 * math.sin(TAU * i / k), z * .42) for i in range(k)], [[0, 1 + i, 1 + (i + 1) % k] for i in range(k)], [(255, 120, 40)] * k)
@prop(753)
def CrackSlab(p):  # 22 갈라진 바닥(지름 17, 높이 .9): 납작해서 밟고 지나감. 판돌이 빈틈없이 맞물리고 가는 금 사이로만 붉은 속(12-26 다시: 금을 시안처럼 가늘게, 가운데가 가장 넓게)
    R = random.Random(22); W2 = lambda x, y: (x + .34 * (float(_n(np.array([[x * .55, y * .55, 1.3]], _F), 1, 3, 4)[0])) * 2, y + .34 * float(_n(np.array([[x * .55, y * .55, 7.7]], _F), 1, 3, 9)[0]) * 2)
    out = [((8.5 + .55 * math.sin(a * 5 + 1) + .3 * math.sin(a * 11)) * math.cos(a), (6.9 + .45 * math.sin(a * 5 + 1) + .3 * math.sin(a * 9 + 2)) * math.sin(a)) for a in (TAU * i / 40 for i in range(40))]
    S = [(R.uniform(2.6, 3.4) * math.cos(TAU * (i + R.uniform(-.13, .13)) / 5 + .4), R.uniform(2.1, 2.8) * math.sin(TAU * (i + R.uniform(-.13, .13)) / 5 + .4)) for i in range(5)] + [(R.uniform(6.1, 7.0) * math.cos(TAU * (i + R.uniform(-.2, .2)) / 10), R.uniform(4.9, 5.7) * math.sin(TAU * (i + R.uniform(-.2, .2)) / 10)) for i in range(10)]
    for i, (sx, sy) in enumerate(S):
        P = out[:]
        for j, (tx, ty) in enumerate(S):
            if i == j: continue
            nx, ny = tx - sx, ty - sy; L = math.hypot(nx, ny); nx, ny = nx / L, ny / L; mx, my = (sx + tx) / 2, (sy + ty) / 2; g = .075 + .13 * math.exp(-(mx * mx + my * my) / 9); d = nx * mx + ny * my - g; Q = []
            for (ax, ay), (bx, by) in zip(P, P[1:] + P[:1]):
                da, db = nx * ax + ny * ay - d, nx * bx + ny * by - d
                if da <= 0: Q.append((ax, ay))
                if (da < 0) != (db < 0) and abs(da - db) > 1e-9: t = da / (da - db); Q.append((ax + (bx - ax) * t, ay + (by - ay) * t))
            P = Q
            if len(P) < 3: break
        if len(P) < 3: continue
        E = []
        for (ax, ay), (bx, by) in zip(P, P[1:] + P[:1]): k = max(1, int(math.hypot(bx - ax, by - ay) / .62)); E += [(ax + (bx - ax) * q / k, ay + (by - ay) * q / k) for q in range(k)]
        E = [W2(x, y) for x, y in E]; n = len(E); cx, cy = sum(x for x, _ in E) / n, sum(y for _, y in E) / n; tx, ty, zt = R.uniform(-.016, .016), R.uniform(-.016, .016), .86 + R.uniform(-.09, .09)
        def ring(k, z, tilt=0): return [V(x - (x - cx) / (math.hypot(x - cx, y - cy) + 1e-6) * k, y - (y - cy) / (math.hypot(x - cx, y - cy) + 1e-6) * k, z + tilt * ((x - cx) * tx + (y - cy) * ty)) for x, y in E]
        vs = ring(-.05, -.62) + ring(0, .58, 1) + ring(.10, .78, 1) + ring(.34, zt, 1) + [V(cx, cy, zt + .02)]; fs = [[r * n + q, r * n + (q + 1) % n, (r + 1) * n + (q + 1) % n, (r + 1) * n + q] for r in range(3) for q in range(n)] + [[3 * n + q, 3 * n + (q + 1) % n, 4 * n] for q in range(n)]
        p.raw("Rock", vs, fs, [tint(BLK, R.uniform(.86, 1.16))] * len(fs), True); p.pc[-1].update(kind="clay")
    k = 28; p.raw("Glow", [V(0, 0, .70)] + [V(*W2(7.7 * math.cos(TAU * i / k), 6.15 * math.sin(TAU * i / k)), .64) for i in range(k)], [[0, 1 + i, 1 + (i + 1) % k] for i in range(k)], [(255, 112, 34)] * k)
@prop(754)
def LavaPool(p):  # 23 용암 웅덩이(지름 13): 솟은 검은 테
    vol(p, (-7.6, -6.6, -.8), (7.6, 6.6, 2.4), .22, lambda X, Y, Z: (lambda e: Z - (1.55 * np.exp(-((e - .80) / .115) ** 2) * (1 + .30 * np.sin(np.arctan2(Y, X) * 5 + 1) + .20 * np.sin(np.arctan2(Y, X) * 11)) - .55 * _pb.ss(.93, 1.03, e) - 1.4 * _pb.ss(.70, .58, e)))(np.sqrt((X / 7) ** 2 + (Y / 5.8) ** 2)) + .28 * facets(X, Y, Z, (.45, .45, .5), 3, .7, 1.4, .6, .08), 1300, BLK, zcut=-.4)
    k = 24; p.raw("Lava", [V(0, 0, .62)] + [V(5.2 * math.cos(TAU * i / k), 4.3 * math.sin(TAU * i / k), .62) for i in range(k)], [[0, 1 + i, 1 + (i + 1) % k] for i in range(k)], [LAVA_C] * k); p.scatter(8, 6.6, 8.2, (.3, .7), col=BLK)
@prop(755)
def FireVent5(p):  # 29 불을 뿜는 바위(지름 12, 높이 11): 골이 깊게 진 뾰족산, 골마다 벌겋게 단 금. 불자리 = (0, 0, 9.2)
    rib = lambda a, z: .95 * np.abs(np.sin(a * 3.5 + .35 * np.sin(z * .6) + .7)) ** .8 - .5; R0 = lambda z: 1.7 + 4.0 * np.clip(1 - z / 10, 0, 1.2) ** 1.5
    def f(X, Y, Z): a = np.arctan2(Y, X); q = np.sqrt(X * X + Y * Y); D = np.maximum((q - R0(Z) - rib(a, Z) * (.5 + 1.0 * np.clip(1 - Z / 10, 0, 1))) * .8, Z - 10.2 - .5 * np.sin(a * 3 + 1) - .3 * np.sin(a * 7)) + .85 * facets(X, Y, Z, (.24, .24, .13), 5, .8, 1.9, .5, .07) + .25 * facets(X, Y, Z, (.6, .6, .4), 2, .4, 1.1, 0, seed=15); return smax(D, -np.maximum(q - 1.05 - .14 * (Z - 8), 7.4 - Z), .12)
    vol(p, (-8, -8, -.9), (8, 8, 12.5), .26, f, 1700, BLK, zcut=-.4); p.raw("Glow", [V(0, 0, 8.5)] + [V(1.3 * math.cos(TAU * i / 10), 1.3 * math.sin(TAU * i / 10), 8.6) for i in range(10)], [[0, 1 + i, 1 + (i + 1) % 10] for i in range(10)], [(255, 160, 66)] * 10); R = random.Random(3); [boulder5(p, R, (math.cos(a) * 6.6, math.sin(a) * 6.4, .4), (R.uniform(.7, 1.3), R.uniform(.6, 1.0), R.uniform(.5, .9)), 13, 2, BLK) for a in (.4, 1.9, 2.7, 4.1, 5.3)]
def ventglow(e, c):  # 골 속이 달아 있음: 꼭대기일수록 밝고 밑으로 가며 꺼짐
    P = e["P"]; q = np.hypot(P[:, 0], P[:, 1]); a = np.arctan2(P[:, 1], P[:, 0]); g = np.abs(np.sin(a * 3.5 + .35 * np.sin(P[:, 2] * .6) + .7)); n = _n(P, .8, 3, 5); hot = _pb.ss(.46 + .14 * n, .08, g) * _pb.ss(.2, 6.5, P[:, 2] + 2.5 * n) * (e["m"] == "Rock"); hot = np.maximum(hot, _pb.ss(8.2, 9.4, P[:, 2]) * _pb.ss(1.9, 1.2, q)); c = _pb.mx(c, _F([.62, .13, .04]) + 0 * c, np.clip(hot * 1.6, 0, 1) * .85); return _pb.mx(c, _F([1.0, .56, .15]) + 0 * c, _pb.ss(.50, .95, hot))
@prop(756)
def RopePost(p):  # 27 로프 말뚝(높이 11.5): 그을린 통나무 · 감긴 밧줄. 밧줄 자리 = (0, 0, 10)
    post(p, V(0, 0, -.8), V(.15, 0, 11.2), 1.45, 1.35, (66, 54, 46)); [post(p, V(x, y, 10.0), V(x * 1.1 + .15, y, z), w, w, (62, 52, 46)) for x, y, z, w in ((-.38, .1, 12.6, .55), (.30, -.2, 12.0, .5), (.12, .35, 12.9, .42))]; post(p, V(-1.9, .2, -.6), V(-1.3, .1, 3.2), .8, .75, (58, 48, 42)); [p.rope([V(math.cos(a) * .92 + .1, math.sin(a) * .88, 9.5 + a * .045 + k * .0) for a in [i * .62 for i in range(int(TAU * 3.2 / .62) + 1)]], .20) for k in (0,)]; p.scatter(9, 1.2, 3.0, (.35, .95), col=BLK); p.stone(1.0, at(1.3, -.8, .3), col=BLK); p.stone(.9, at(-.9, 1.1, .3), col=BLK)
def postburn(e, c): z = e["P"][:, 2]; w_ = e["m"] == "Wood"; n = _n(e["P"] * _F([1, 1, .35]), .9, 3, 3); k = _pb.ss(6.0, 1.0, z + 2.4 * n) * w_; c = _pb.mx(c, c * _F([.36, .33, .33]), k * .9); return _pb.mx(c, _F([1.0, .40, .10]) + 0 * c, _pb.ss(.16, .34, n) * _pb.ss(4.4, .6, z) * w_ * .85)
@prop(757, False)
def RopeLine(p):  # 27 팽팽한 굵은 밧줄 한 토막(길이 10 = X, 이어 붙임)
    p.rope([V(-5 + i, .02 * math.sin(i * 1.7), 0) for i in range(11)], .30)
@prop(758, False)
def RopeHook(p):  # 27 밧줄에 가죽띠로 매단 쇠갈고리(길이 4.4). 밧줄 = z 0
    vs, fs = [], []; L = [(-.30, -1.55), (-.34, -.6), (-.30, .10), (-.14, .34), (.14, .34), (.30, .10), (.34, -.6), (.30, -1.55)]  # 밧줄을 감아 내려온 넓은 가죽띠
    for k, (y, z) in enumerate(L):
        for x, o in ((-.25, 0), (.25, 0), (.25, .09), (-.25, .09)): d = math.hypot(y, z + .1) or 1; vs.append(V(x, y * (1 + o / max(.2, abs(y)) * .8), z + (o if z > .05 else 0)))
    for k in range(len(L) - 1):
        for j in range(4): fs.append([k * 4 + j, k * 4 + (j + 1) % 4, (k + 1) * 4 + (j + 1) % 4, (k + 1) * 4 + j]); fs.append(fs[-1][::-1])
    p.raw("Cloth", vs, fs, [(72, 50, 36)] * len(fs)); [rivet(p, 0, 0, 0, .10, at(0, -.42, z), (120, 100, 74)) for z in (-1.3, -.8, -.3)]
    ring = [V(.34 * math.cos(a), 0, -1.78 + .34 * math.sin(a)) for a in [TAU * i / 12 for i in range(13)]]; p.tube(ring, .11, sides=6, col=(92, 88, 88), mat="Iron"); hk = [V(0, 0, -2.02), V(0, 0, -2.45)] + [V(.02 + .62 * math.cos(a) + .10, 0, -3.35 + .74 * math.sin(a)) for a in [math.radians(q) for q in (112, 80, 45, 10, -25, -60, -95, -130, -165, -195)]]; p.tube(hk, [.15, .17, .19, .20, .21, .21, .21, .20, .18, .15, .11, .04], sides=7, col=(104, 100, 100), mat="Iron")
@prop(759, False)
def BrokenBridge(p):  # 28 끊어진 밧줄 다리(폭 9): 말뚝에서 나와 처지다가 끊겨 아래로 늘어짐. 널빤지는 군데군데 빠지고 난간 밧줄도 끊김. 매단 자리 = z 0 · y 0, 앞(-Y)으로 8, 아래로 14
    R = random.Random(759); path = lambda t: V(0, -.4 - 8.0 * math.sin(min(1.0, t * 1.25) * 1.45), -14.5 * max(0.0, t - .10) ** 1.7 - 1.1 * t); f = lambda x, t: path(t) + V(x + .25 * math.sin(t * 6 + x), 0, 0)
    [p.rope([f(x, i / 14) for i in range(n + 1)], .18) for x, n in ((-4, 14), (4, 13))]
    for sd, n in ((-1, 9), (1, 7)):  # 난간 밧줄과 이어 맨 세로줄
        H = lambda t: f(sd * 4.3, t) + V(0, -.2, 3.6 * (1 - t * .75)); p.rope([V(sd * 4.6, .4, 4.6)] + [H(i / 14) for i in range(1, n + 1)] + [H(n / 14) + V(sd * .3, -.4, -2.2)], .14); [p.rope([H(i / 14), f(sd * 4, i / 14)], .09) for i in range(2, n + 1, 2)]
    for i in range(17):
        t = (i + .5) / 17.5
        if i in (4, 7, 8, 12, 15): continue
        a, b = f(-4.1, t), f(4.1, t); k = R.uniform(-.18, .18); L_ = R.uniform(.45, .8) if i in (5, 10, 13) else 1; d = (path(min(1, t + .02)) - path(t - .02)).normalized(); plank(p, a + V(-.5, 0, k + .12), a.lerp(b, L_) + V(.5 * (L_ == 1), 0, -k + .12), 1.25, .30, tint((92, 74, 56), R.uniform(.8, 1.15)), roll=math.degrees(math.atan2(-d.z, -d.y)) + R.uniform(-14, 14))
    [post(p, V(x, .6, -1.4), V(x * 1.03, .3, 5.6), .85, .72, (88, 67, 52)) for x in (-4.6, 4.6)]; [p.rope([V(x + .5 * math.cos(a), .45 + .5 * math.sin(a), 4.4 + .05 * i) for i, a in enumerate([TAU * j / 8 for j in range(17)])], .10) for x in (-4.7, 4.7)]
# ──── 이프리트의 잠자리(31~36)
@prop(761, False)
def BeastBed(p):  # 31 헬베르드가 웅크려 자는 잠자리(지름 62): 두툼하게 둘러선 검은 바위 둔덕. 바깥은 비스듬히 기대 선 큰 바윗덩이, 틈마다 벌겋게 달아 있음. 속은 매끈하게 패인 재. 앞은 낮음
    R = random.Random(761); L = []; gate = lambda a: math.exp(-(((a + math.pi / 2 + math.pi) % TAU - math.pi) / .36) ** 2)
    for i in range(20): a = TAU * i / 20 + R.uniform(-.06, .06); g = 1 - .58 * gate(a); h = R.uniform(8.0, 10.4) * g; L.append(((math.cos(a) * 24.2, math.sin(a) * 24.2, h * .36), (R.uniform(3.6, 4.6), R.uniform(3.0, 4.0), h * .62), rz(math.degrees(a) + R.uniform(-10, 10)) @ ry(R.uniform(-26, -14)) @ rx(R.uniform(-7, 7)), .9, R.uniform(1.5, 1.7), .16))
    for i in range(24): a = TAU * i / 24 + R.uniform(-.08, .08); g = 1 - .5 * gate(a); h = R.uniform(3.2, 6.0) * g; q = 27.8 + R.uniform(-.6, .8); L.append(((math.cos(a) * q, math.sin(a) * q, h * .26), (R.uniform(2.6, 3.6), R.uniform(2.4, 3.4), h * .64), rz(math.degrees(a) + R.uniform(-20, 20)) @ ry(R.uniform(-30, -14)) @ rx(R.uniform(-10, 10)), .7, R.uniform(1.45, 1.65), .14))
    F_ = blocks5(L, .22)
    def f(X, Y, Z):
        q = np.sqrt(X * X + Y * Y); a = np.arctan2(Y, X); gt = np.exp(-(np.angle(np.exp(1j * (a + 1.571))) / .36) ** 2); top = (8.6 + .9 * np.sin(a * 5 + .6)) * (1 - .60 * gt); d = q - 22.4; prof = np.where(d < 0, top * np.clip(1 + d / 6.0, 0, 1) ** .8, top * np.clip(1 - d / 8.4, 0, 1) ** .9) - 2.2 * _pb.ss(6.6, 8.6, d); return smin(F_(X, Y, Z), np.maximum((Z - prof + .3) * .70, -1.4 - Z), .9) + .95 * facets(X, Y, Z, (.145, .145, .145), 5, .9, 1.9, .5, .06) + .22 * facets(X, Y, Z, (.42, .42, .42), 3, .4, 1.0, 0, seed=15)
    vol(p, (-33, -33, -1.6), (33, 33, 14.5), .54, f, 6200, BLK, zcut=-.6, drop=lambda m, n: math.hypot(m.x, m.y) < 18.2 and m.z < 3.2)
    n, m = 44, 11; hz = lambda x, y: (lambda q, a: 1.0 + 5.8 * (q / 22) ** 2.6 * (1 - .60 * gate(a)) + .4 * noise.noise(V(x * .10, y * .10, 3)) + .26 * math.sin(x * .32 + 2.2 * noise.noise(V(x * .05, y * .05, 1))) * (1 - q / 24))(math.hypot(x, y), math.atan2(y, x)); vs = [V(0, 0, hz(0, 0))] + [V(x, y, hz(x, y)) for j in range(1, m + 1) for x, y in [(math.cos(TAU * i / n) * 21.6 * j / m, math.sin(TAU * i / n) * 21.6 * j / m) for i in range(n)]]; p.raw("Ash", vs, [[0, 1 + i, 1 + (i + 1) % n] for i in range(n)] + [[1 + j * n + i, 1 + (j + 1) * n + i, 1 + (j + 1) * n + (i + 1) % n, 1 + j * n + (i + 1) % n] for j in range(m - 1) for i in range(n)], [(124, 114, 99)] * (n * m), True); [boulder5(p, R, (math.cos(a) * q, math.sin(a) * q, .3), (R.uniform(.7, 1.6), R.uniform(.6, 1.4), R.uniform(.5, 1.1)), 11, 1, BLK, bevel=0) for a, q in [(R.uniform(0, TAU), R.uniform(30.4, 32.4)) for _ in range(16)]]
def bedhook(e, c):  # 바깥 바위 틈이 벌겋게 달아 있고, 안쪽 테에는 재가 얹힘
    P, N = e["P"], e["N"]; q = np.hypot(P[:, 0], P[:, 1]); n = _n(P, .20, 3, 61); r_ = (e["m"] == "Rock"); ash = _pb.ss(24.2, 21.6, q + 1.5 * n) * _pb.ss(-.1, .45, N[:, 2] + .5 * n) * r_; c = _pb.mx(c, _F([.42, .385, .335]) + 0 * c, ash * .80); m = _pb.ss(.93, .62, e["near"]) * _pb.ss(-.12, .14, n) * _pb.ss(7.0, 1.2, P[:, 2]) * r_ * (q > 22.5); c = _pb.mx(c, _F([.80, .20, .05]) + 0 * c, np.clip(m * 1.3, 0, .94)); return _pb.mx(c, _F([1.0, .56, .16]) + 0 * c, _pb.ss(.55, .92, m))
@prop(762)
def GiantHorn(p):  # 32 숯더미에 꽂힌 거대한 뿔(높이 27): 굵은 밑동은 그을린 뼛빛, 위로 갈수록 새까맣고 크게 휘어 돌아옴. 세로 골과 가로 금. 수북한 숯 · 돌더미
    P = [V(-4.6, 0, -1), V(-2.0, .1, 4.5), V(1.2, .2, 10.5), V(3.0, .1, 16.8), V(2.6, -.1, 22.4), V(-.4, -.2, 27.4)]; Q, rr = resample(P, [5.0, 4.7, 3.9, 2.9, 1.7, .10], .7); n = 18; vs, fs = [], []; A = frames(Q)
    for i, (q, k) in enumerate(zip(Q, rr)): u, w = A[i]; g = 1 + .05 * math.sin(i * 1.15) * (1 - i / len(Q)); vs += [q + (u * math.cos(TAU * j / n) + w * math.sin(TAU * j / n)) * k * g * (1 + .05 * (1 if j % 2 else -1) * (1 - i / len(Q)) + .06 * noise.noise(V(j * .9, i * .22, 3))) for j in range(n)]
    for i in range(len(Q) - 1): fs += [[i * n + j, i * n + (j + 1) % n, (i + 1) * n + (j + 1) % n, (i + 1) * n + j] for j in range(n)]
    a, b, c = (vs[fs[0][j]] for j in range(3)); fs = fs if (b - a).cross(c - a).dot(a - Q[0]) > 0 else [t[::-1] for t in fs]; p.raw("Bone", vs, fs, [mix((112, 100, 86), (30, 29, 32), min(1, max(0, (f[0] // n) / len(Q) * 2.0 - .22))) for f in fs], True)
    hz = lambda x, y: 6.6 * np.exp(-(((x + 5.2) / 6.6) ** 2 + ((y + .2) / 5.4) ** 2)); ed = lambda x, y: np.sqrt(((x + 3.0) / 11.8) ** 2 + (y / 9.6) ** 2)
    vol(p, (-16.5, -11.4, -.8), (10.5, 11.4, 9.4), .40, lambda X, Y, Z: (Z - (hz(X, Y) + .9 - 1.7 * _pb.ss(.62, 1.05, ed(X, Y)))) * .85 + 1.35 * facets(X, Y, Z, (.42, .42, .42), 2, 1.0, 2.2, .7, .10) + .35 * facets(X, Y, Z, (.95, .95, .95), 6, .5, 1.0, 0, seed=15), 2300, (36, 34, 36), zcut=-.35); R = random.Random(762)
    for i in range(46): a, q = R.uniform(0, TAU), .35 + .72 * R.random() ** .7; x, y = -3.0 + math.cos(a) * q * 11.4, math.sin(a) * q * 9.2; z = float(hz(x, y)) * .9 + .9 * max(0, 1 - q); k = R.uniform(.5, 1.5) * (1.1 - .4 * q); math.hypot(x + 2.6, y) > 4.9 and boulder5(p, R, (x, y, z + .1), (k * R.uniform(.9, 1.4), k, k * R.uniform(.6, 1.0)), 10, 1, tint(BLK, R.uniform(.6, 1.0)), bevel=0)
def hornhook(e, c): i = e["m"] == "Bone"; P = e["P"]; cr = _n(np.stack([P[:, 0] * .9, P[:, 1] * .9, P[:, 2] * .12], 1), .8, 3, 31, ridged=1); c = _pb.mx(c, c * .35, _pb.ss(.72, .9, cr) * i * .8); return _pb.mx(c, _F([1.0, .42, .12]) + 0 * c, _pb.ss(.78, .93, cr) * i * _pb.ss(9, 4.5, P[:, 2] + 3 * _n(P, .2, 2, 5)) * .8)
CLAW = [((.4, 9.6), (-3.2, 5.0)), ((2.6, 9.8), (-1.9, 3.4)), ((3.6, 7.8), (.6, 3.2))]  # 발톱 자국 세 줄(앞에서 본 x, z)
def clawd(x, z):  # 자국까지의 거리 ÷ 그 자리 폭(1 = 가장자리)
    D = np.full(x.shape, 99, _F)
    for k, ((x0, z0), (x1, z1)) in enumerate(CLAW): ex, ez = x1 - x0, z1 - z0; t = np.clip(((x - x0) * ex + (z - z0) * ez) / (ex * ex + ez * ez), 0, 1); w = (.10 + .52 * np.sin(np.clip(t * .92 + .04, 0, 1) * math.pi) ** .8) * (1 + .35 * np.sin(t * 19 + k * 2) * np.sin(t * 7)); bx, bz = x0 + ex * t + .45 * np.sin(t * 3.1), z0 + ez * t + .16 * np.sin(t * 13 + k); jag = 1 + .30 * np.abs(((t * 9 + k * .37) % 1) - .5) * 2 - .15; D = np.minimum(D, np.hypot(x - bx, z - bz) / (w * jag))
    return D
@prop(763)
def ClawBoulder(p):  # 33 발톱 자국이 벌겋게 남은 바위(폭 13, 높이 13). 자국 = 앞(-Y)
    egg = lambda X, Y, Z, x, y, z, a, b, c: (np.sqrt(((X - x) / a) ** 2 + ((Y - y) / b) ** 2 + ((Z - z) / c) ** 2) - 1) * min(a, b, c)
    def f(X, Y, Z):
        D = smin(egg(X, Y, Z, 0, .4, 5.0, 6.3, 5.0, 7.8), egg(X, Y, Z, 4.4, 1.2, 3.8, 3.6, 3.4, 5.0), .4); D = D + 1.5 * facets(X, Y, Z, (.145, .145, .115), 4, .9, 2.0, .9, .09) + .5 * facets(X, Y, Z, (.42, .42, .34), 9, .5, 1.2, 0, seed=15); d = clawd(X.ravel(), Z.ravel()).reshape(X.shape); return smax(D, -np.maximum((d - 1) * .42, np.maximum(Y + 1.5, -(D + .55))), .05)
    vol(p, (-8.4, -7, -1.2), (9.4, 7, 14), .26, f, 1700, BLK, zcut=-.4); R = random.Random(12); [boulder5(p, R, c, d, n, 4, tint(BLK, R.uniform(.88, 1.1)), bevel=.04) for c, d, n in (((-5.8, -3.0, .7), (1.9, 1.5, 1.3), 16), ((5.6, -3.8, .8), (1.8, 1.6, 1.4), 16), ((8.4, -2.8, .3), (.8, .7, .6), 12))]
    t = p.tree(["Rock"])
    for k, ((x0, z0), (x1, z1)) in enumerate(CLAW):  # 가운데 가는 불줄기(Glow)
        pts = []
        for i in range(15): q = i / 14; x, z = lerp(x0, x1, q) + .45 * math.sin(q * 3.1), lerp(z0, z1, q) + .16 * math.sin(q * 13 + k); h = t.ray_cast(V(x, -30, z), V(0, 1, 0)); h[0] and pts.append((V(x, h[0].y - .05, z), q))
        d = V(x1 - x0, 0, z1 - z0).normalized(); n_ = V(-d.z, 0, d.x); wd = lambda q: .13 * math.sin(max(.04, min(.96, q)) * math.pi) ** .9 * (1 + .4 * math.sin(q * 19 + k * 2) * math.sin(q * 7)); vs = [c + n_ * s_ * wd(q) for c, q in pts for s_ in (-1, 1)]; fs = [[i * 2, i * 2 + 1, i * 2 + 3, i * 2 + 2] for i in range(len(pts) - 1)]; A_, B_, C_ = (vs[fs[3][j]] for j in range(3)); fs = fs if (B_ - A_).cross(C_ - A_).y < 0 else [f[::-1] for f in fs]; p.raw("Glow", vs, fs, [(255, 150, 48)] * len(fs))
def clawhook(e, c):
    P = e["P"]; f = (e["N"][:, 1] < -.1) * (P[:, 1] < 1); d = clawd(P[:, 0], P[:, 2]); d = np.where(f, d, 99); n = _n(P, 1.1, 3, 5); g = np.exp(-np.maximum(d - 1, 0) * .55) * (.75 + .6 * n); c = np.clip(c + _F([.95, .30, .05]) * (np.clip(g, 0, 1) * .42)[:, None], 0, 1); c = c * (1 - .66 * _pb.ss(1.7, 1.15, d) * _pb.ss(.9, 1.1, d))[:, None]; hot = _pb.ss(1.12, .92, d); c = _pb.mx(c, _pb.mx(_F([[.78, .16, .04]]), _F([[1.0, .66, .20]]), _pb.ss(1.0, .25, d)) , hot)
    return ember(.85, 5, .74)(e, c)
@prop(764)
def MeltChain(p):  # 34 반쯤 녹은 쇠사슬이 감긴 바위 고리(지름 15, 높이 5)
    vol(p, (-8.6, -8.2, -.9), (8.6, 8.2, 7), .32, lambda X, Y, Z: np.maximum((np.maximum(np.abs(np.sqrt((X / 1.06) ** 2 + Y ** 2) - 5.6) - 1.8, np.abs(Z - 1.4) - 2.2 - .35 * np.sin(np.arctan2(Y, X) * 2)) * .9), -1.2 - Z) + .85 * facets(X, Y, Z, (.17, .17, .16), 5, .8, 1.6, .6, .07) + .15 * grain3(X, Y, Z, (.8, .8, .8), 2), 1500, BLK, zcut=-.4); t = p.tree(["Rock"])
    def over(a0, a1):  # 고리 바깥 땅 → 옆을 타고 올라 위를 지나 안쪽으로
        out = []
        for i in range(12):
            k = i / 11; a = lerp(a0, a1, k); q = lerp(9.6, 9.6, k) - 5.0 * math.sin(k * math.pi); h = t.ray_cast(V(math.cos(a) * q, math.sin(a) * q, 9), V(0, 0, -1)); out.append(V(math.cos(a) * q, math.sin(a) * q, (h[0].z if h[0] else 0) + .42))
        return out
    [chain(p, over(a, b), 2.3, 1.55, .34, (84, 74, 72)) for a, b in ((-2.6, -1.1), (-.7, .9), (1.6, 2.9))]; sculpt(p, (), [(0, at(x, y, z), (a, b, c), 0, 0, .3) for x, y, z, a, b, c in ((7.6, -5.6, .15, 1.6, 1.1, .35), (8.6, -4.6, .1, 1.0, .8, .25), (-6.6, -6.4, .15, 1.3, 1.0, .3))], h=.16, k=.3, tris=260, mat="Iron", col=(80, 70, 68), zcut=-.05); p.scatter(8, 8, 10, (.3, .8), col=BLK)
@prop(765)
def FallenArms(p):  # 35 쓰러진 원정대의 무기(지름 14): 잿더미에 꽂힌 창과 부서진 방패
    R = random.Random(765); vol(p, (-8, -6.6, -.8), (8, 6.6, 4.4), .42, lambda X, Y, Z: Z - (3.0 * np.exp(-((X / 3.9) ** 2 + (Y / 3.1) ** 2)) - .9 * _pb.ss(.75, 1.05, np.sqrt((X / 7) ** 2 + (Y / 5.6) ** 2)) - .1) + .4 * facets(X, Y, Z, (.34, .34, .34), 2, .8, 1.8, 0), 600, (46, 42, 42), zcut=-.3); rubble5(p, R, 46, 6.8, 5.4, 2.9, (.35, .95), BLK, nb=11)
    for x, y, a, b, h in ((-1.6, .6, -13, 6, 12.6), (.6, .9, 4, -5, 14.2), (2.4, .2, 19, 4, 11.6), (-3.6, -.2, -32, 0, 9.6), (4.4, -.6, 36, -6, 8.8), (1.4, -1.0, 12, 14, 7.4)):
        M = at(x, y, .4) @ ry(a) @ rx(b); p.stick(V(0, 0, -1), V(0, 0, h - 2.2), .17, M, col=(86, 70, 58)); k = R.random()
        if k < .75: p.blade(2.6, .62, M @ at(0, 0, h - 2.3), rust=.7); lash(p, M @ V(0, 0, h - 2.4), .2, M.to_3x3() @ V(0, 0, 1), .08, 3)
    for x, y, z, r_, a, b in ((-3.4, -2.6, 1.7, 2.3, 58, -18), (3.4, -2.8, 1.3, 2.0, 66, 26), (.4, 2.4, 2.4, 2.2, 40, 160)):
        M = at(x, y, z) @ rz(b) @ rx(a - 90); [board(p, M @ V(-math.sqrt(max(.1, r_ * r_ - q * q)), 0, q), M @ V(math.sqrt(max(.1, r_ * r_ - q * q)) * (1 if i % 3 else .55), 0, q), r_ * .42, .28, (92, 72, 58)) for i, q in enumerate([r_ * k_ for k_ in (-.8, -.4, 0, .4, .8)])]; p.tube([M @ V(math.cos(t_) * r_, -.05, math.sin(t_) * r_) for t_ in [TAU * i / 16 for i in range(14)]], .16, sides=5, col=(84, 72, 68), mat="Iron"); p.ball((0, -.25, 0), .5, M, col=(96, 84, 80), mat="Iron", squash=(1, .5, 1))
@prop(766)
def RockBrazier(p):  # 36 저절로 패인 바위 화로(지름 12, 높이 6.4): 알이 깨진 듯한 두꺼운 바위 그릇. 테는 들쭉날쭉(뒤 · 오른쪽이 높음), 속엔 숯과 불붙은 장작. 불자리 = (0, 0, 3.2)
    R = random.Random(5); ell = lambda X, Y, Z, a, b, c, z: (np.sqrt((X / a) ** 2 + (Y / b) ** 2 + ((Z - z) / c) ** 2) - 1) * min(a, b, c)
    def f(X, Y, Z):
        a = np.arctan2(Y, X); D = ell(X, Y, Z, 5.9, 5.0, 4.9, 4.2) + 1.25 * facets(X, Y, Z, (.19, .19, .20), 5, .95, 2.1, .5, .06) + .30 * facets(X, Y, Z, (.45, .45, .45), 2, .4, 1.0, 0, seed=15)
        rim = 4.55 + 1.15 * np.sin(a * .98 - .25) + 1.5 * facets(X, Y, 0 * Z, (.26, .26, 1), 11, 1.0, 1.9, 0, seed=31); D = np.maximum(D, (Z - rim) * .8); return smax(D, -ell(X, Y, Z, 4.2, 3.4, 3.3, 5.3) - .30 * facets(X, Y, Z, (.33, .33, .33), 8, .6, 1.2, 0), .16)
    vol(p, (-7.2, -6.4, -1.2), (7.2, 6.4, 8), .24, f, 2000, BLK, zcut=-.4)
    p.raw("Glow", [V(0, 0, 2.95)] + [V(math.cos(TAU * i / 16) * 3.0, math.sin(TAU * i / 16) * 2.4, 2.85) for i in range(16)], [[0, 1 + i, 1 + (i + 1) % 16] for i in range(16)], [(255, 120, 36)] * 16); [boulder5(p, R, (math.cos(a) * q * 2.9, math.sin(a) * q * 2.3, 2.95 + .22 * (1 - q)), (R.uniform(.36, .62), R.uniform(.32, .52), R.uniform(.24, .36)), 9, 1, tint((40, 33, 32), R.uniform(.7, 1.2)), bevel=0) for a, q in [(i * 2.4, math.sqrt((i + .5) / 24)) for i in range(24)]]
    [bark(p, [V(math.cos(a) * 2.8, math.sin(a) * 2.2, 3.0), V(math.cos(a) * .8, math.sin(a) * .7, 3.6 + .2 * i), V(-math.cos(a) * 1.4, -math.sin(a) * 1.1, 3.9 + .3 * i)], [.42, .38, .33], 7, (46, 36, 34), knot=.1) for i, a in enumerate((.3, 2.3, 4.2))]; embers(p, (0, 0, 3.05), 2.6, 16, (.14, .30), .8); p.scatter(7, 5.2, 7.0, (.3, .9), col=BLK)
def bowlglow(e, c): P = e["P"]; q = np.sqrt((P[:, 0] / 4.6) ** 2 + (P[:, 1] / 3.8) ** 2); m = _pb.ss(1.0, .5, q) * (P[:, 2] > 1.4) * (e["N"][:, 2] > .05); return np.clip(c + _F([.85, .34, .08]) * (m * (.45 + .4 * _n(P, .5, 3, 3)) * np.exp(-np.maximum(P[:, 2] - 2.2, 0) / 1.8))[:, None], 0, 1)
LAVAL = dict(fit=0, ao=0, dirt=0, streak=0, wear=0, brush=2)
DARKR = dict(fit=0, light=.56, tint=(.96, .99, 1.05), dirt=.2, dirtc=(44, 41, 44))  # 불 · 용암이 든 것은 시안 평균색으로 맞추면 바위가 물듦 → 바탕색 그대로
LOOK5.update(LavaFall=dict(HELLL, see=21, hook=sided(inner5(ember(.9, 30)))), LavaStream=dict(LAVAL, see=21, size=1024), CrackSlab=hell_ref(22, **DARKR, glow=((255, 96, 30), .40, .6)), LavaPool=hell_ref(23, **DARKR, glow=((255, 96, 30), .5, .5)), FireVent5=hell_ref(29, **DARKR, hook=ventglow), RopePost=dict(see=27, fit=0, size=256, dirt=.1, hook=postburn), RopeLine=dict(see=27, fit=0, size=256, dirt=0, light=.9), RopeHook=dict(see=27, fit=0, size=128, rust=.6, light=.8), BrokenBridge=dict(no=28, size=512, dirt=.1, fit=.5), BeastBed=hell_ref(31, size=1024, **dict(DARKR, light=.66), hook=bedhook), GiantHorn=hell_ref(32, fit=0, light=.86, dirt=.1, tint=(.95, .99, 1.05), hook=hornhook), ClawBoulder=hell_ref(33, **DARKR, hook=clawhook), MeltChain=hell_ref(34, **dict(DARKR, light=.62), rust=.25, hook=ember(.8, 3)), FallenArms=hell_ref(35, **dict(DARKR, light=.80), rust=.35), RockBrazier=hell_ref(36, **DARKR, hook=bowlglow))
LOOK5["MirrorPiece"].update(light=.85)


# ════════ 망령의 협곡 · 서리협곡에 있는 것(44~48, 56~60) ════════
SHR = (132, 134, 130)
def rag5(p, a, b, L_, seed, col=SHR, nu=16, nv=12, sag=.8, tear=0, sway=.5):  # 두 점 사이에 걸려 늘어진 해진 천: 걸린 데서 주름이 퍼지고 밑은 가닥가닥 찢김
    a, b = Vector(a), Vector(b); o = seed * 1.9; R = random.Random(seed); cut = []; k = 0
    while len(cut) < nu + 1: w = R.randint(1, 3); q = R.uniform(.45, 1.0); cut += [q * (1 - .22 * abs(i - (w - 1) / 2)) for i in range(w)] + [q * R.uniform(.35, .6)]
    def f(u, v): i = min(nu, int(round(u * nu))); m = lerp(1, cut[i], max(0, v - .35) / .65); return a.lerp(b, u) + V(sway * math.sin(v * 2.4 + u * 5 + o) * v * .7, -.30 * math.sin(u * 15 + o + v * 1.5) * (.25 + .8 * v) - .25 * v, -sag * math.sin(u * math.pi) * (1 - .35 * v) - L_ * v * m)
    cl(p, f, nu, nv, col=col, th=.08, ragged=.08, mat="Canv")
@prop(771)
def ShroudPole(p):  # 44 찢긴 수의가 걸린 비뚤어진 고목 장대(높이 15)
    stick5(p, [(1.6, 0, -.8), (1.2, .1, 2.8), (-.2, .15, 6.2), (.6, .1, 9.4), (1.5, 0, 12.0), (2.4, 0, 14.6)], [.62, .52, .50, .42, .38, .28], (84, 78, 66)); stick5(p, [(-4.6, -.1, 14.0), (-1.6, -.15, 12.6), (1.6, -.15, 11.2), (4.6, -.1, 9.6)], [.20, .28, .30, .16], (90, 84, 72)); stick5(p, [(1.4, .1, 11.6), (.4, .3, 13.2), (.1, .4, 14.4)], [.24, .18, .08], (84, 78, 66)); lash(p, (1.6, -.02, 11.3), .52, V(.3, 0, 1), .12, 4)
    rag5(p, (-4.3, -.2, 13.8), (-1.5, -.2, 12.6), 6.8, 1); rag5(p, (-1.2, -.25, 12.4), (.6, -.25, 11.7), 3.2, 5, tint(SHR, .84), nu=9); rag5(p, (2.1, -.3, 11.0), (4.5, -.2, 9.7), 6.4, 2, tint(SHR, .92)); rag5(p, (-3.4, .15, 13.2), (-1.0, .15, 12.2), 4.6, 3, tint(SHR, .70)); [boulder5(p, random.Random(q), c, d, 12, 2, WAIL) for q, c, d in ((1, (.6, -.7, .2), (1.0, .8, .6)), (2, (2.5, -.3, .2), (.9, .8, .7)), (3, (1.6, .9, .2), (.9, .7, .5)))]
def stick5(p, pts, rad, col): bark(p, [Vector(q) for q in pts], rad, 7, col=col, knot=.16)
@prop(772)
def SwordCairn(p):  # 45 돌무덤에 꽂힌 녹슨 칼(폭 9, 높이 8.6)
    R = random.Random(772); vol(p, (-5.4, -4.4, -.7), (5.4, 4.4, 4), .24, lambda X, Y, Z: Z - (2.5 * np.exp(-((X / 2.9) ** 2 + (Y / 2.3) ** 2) ** 1.2) - .7 * _pb.ss(.8, 1.05, np.sqrt((X / 4.7) ** 2 + (Y / 3.7) ** 2)) - .1) - .3, 400, tint(WAIL, .7), zcut=-.3)
    for i in range(44): a, q = R.uniform(0, TAU), R.random() ** .6 * 4.3; z = 2.5 * math.exp(-((math.cos(a) * q / 2.9) ** 2 + (math.sin(a) * q * .8 / 2.3) ** 2) ** 1.2); p.stone(R.uniform(.55, 1.15), at(math.cos(a) * q, math.sin(a) * q * .8, z + .1) @ rz(R.uniform(0, 360)) @ rx(R.uniform(-25, 25)), col=tint(WAIL, R.uniform(.8, 1.15)), flat=.62, cuts=7)
    M = at(.3, -.1, 7.4) @ rz(18) @ ry(8) @ rx(180); p.blade(6.2, 1.0, M, t=.16, rust=.8, nick=.2); G_ = at(.3, -.1, 7.4) @ rz(18) @ ry(8); p.chunk((3.0, .4, .42), G_ @ at(0, 0, .1), cuts=4, depth=(.01, .05), bevel=.2, base=False, col=(110, 92, 80), mat="Iron"); p.tube([G_ @ V(0, 0, .2), G_ @ V(0, 0, 1.9)], .19, sides=6, col=(84, 66, 52), mat="Cloth"); p.ball((0, 0, 2.1), .34, G_, col=(116, 96, 82), mat="Iron")
def lance5(p, M, L_, broken=True, rag=True, seed=0):
    p.tube([M @ V(0, 0, -1), M @ V(0, 0, 2.6)], .34, sides=8, col=(96, 88, 84), mat="Wood"); p.lathe([(1.05, .9), (1.12, 1.15), (.72, 2.4), (.46, 4.0), (.36, 4.3)], M, n=10, col=(104, 90, 84), mat="Iron"); p.tube([M @ V(0, 0, 3.5), M @ V(.05, 0, L_ * .7), M @ V(0, 0, L_)], [.32, .26, .20], sides=8, col=(100, 92, 88), mat="Wood")
    if broken: [p.tube([M @ V(math.cos(a) * .1, math.sin(a) * .1, L_ - .1), M @ V(math.cos(a) * .22, math.sin(a) * .22, L_ + h)], [.09, .02], sides=4, col=(148, 128, 108), mat="Wood") for a, h in ((0, 1.0), (1.4, .6), (2.7, 1.3), (4.1, .7), (5.2, .9))]
    else: p.blade(3.6, 1.15, M @ at(0, 0, L_ - .2), rust=.35); lash(p, M @ V(0, 0, L_ - .2), .28, M.to_3x3() @ V(0, 0, 1), .09, 4)
    if rag: a, b = M @ V(.15, 0, L_ * .92), M @ V(.15, 0, L_ * .92 - 2.0); b = M @ V(.15, 0, L_ * .92 - 4.0); f = lambda u, v: a.lerp(b, v * (1 - .30 * u)) + V(8.4 * u * (1 - .42 * math.exp(-((v - .55) / .15) ** 2) * u), -.7 * math.sin(u * 6 + seed) * (.3 + u), -2.2 * u * u + .5 * math.sin(u * 7 + v)); p.cloth(f, 14, 8, col=(120, 122, 122), th=.07, ragged=.7)
@prop(773)
def BrokenLance(p):  # 46 비스듬히 꽂힌 기병창(높이 14, 찢긴 깃발)과 부러진 자루
    lance5(p, at(1.6, 0, -.6) @ ry(-17) @ rx(-3), 14.4, False, True, 1); lance5(p, at(3.0, -.5, -1.6) @ ry(15) @ rx(6), 6.4, True, False, 2); p.ground_patch(3.0, .8, col=(72, 74, 78), n=16, rings=3, m=at(2.2, -.2, -.1))
@prop(774)
def BrokenLanceB(p):  # 46 비스듬히 누운 것
    lance5(p, at(-5.0, 0, .55) @ ry(83), 10.5, True, False, 3); lance5(p, at(1.4, 1.6, -.5) @ ry(-24) @ rx(14), 8.6, True, True, 4)
@prop(775)
def GhostLantern(p):  # 48 굽은 쇠기둥에 걸린 새장 등불(높이 13). 불빛 = (2.9, 0, 7.6)
    P = [(0, 0, -.6), (-.3, 0, 5), (-.1, 0, 9.6), (.8, 0, 12.0), (2.2, 0, 12.6), (3.0, 0, 11.8), (2.9, 0, 11.0)]; p.tube([V(*q) for q in P], [.42, .34, .30, .26, .22, .17, .12], sides=7, col=(98, 84, 78), mat="Iron"); lash(p, (-.3, 0, 5.4), .34, V(0, 0, 1), .10, 3, (110, 84, 72)); link(p, (2.9, 0, 10.7), (0, 0, 1), (0, 1, 0), .9, .55, .10, (96, 82, 76)); c = V(2.9, 0, 0); K = at(2.9, 0, 10.6) @ Matrix.Diagonal((1.42, 1.42, 1.42, 1)) @ at(-2.9, 0, -10.6)
    p.lathe([(.12, 10.3), (.55, 10.0), (1.25, 9.4), (1.42, 9.1), (1.30, 8.95), (.1, 8.95)], K @ at(2.9, 0, 0), n=10, col=(102, 84, 76), mat="Iron"); p.lathe([(.1, 5.5), (1.2, 5.5), (1.40, 5.7), (1.35, 5.95), (1.0, 6.1), (.1, 6.1)], K @ at(2.9, 0, 0), n=10, col=(98, 80, 74), mat="Iron"); [p.tube([K @ q for q in [c + V(math.cos(a) * 1.22, math.sin(a) * 1.22, 5.9), c + V(math.cos(a) * 1.5, math.sin(a) * 1.5, 7.5), c + V(math.cos(a) * 1.25, math.sin(a) * 1.25, 9.05)]], .13, sides=4, col=(104, 86, 78), mat="Iron") for a in [TAU * i / 8 for i in range(8)]]
    [p.tube([K @ (c + V(math.cos(TAU * i / 12) * 1.5, math.sin(TAU * i / 12) * 1.5, 7.5)) for i in range(13)], .12, sides=4, col=(104, 86, 78), mat="Iron")]; p.ball((2.9, 0, 7.3), .80, K, col=(120, 204, 236), mat="Glow", sub=2, squash=(1, 1, 1.55)); [p.ball((2.9 + x, -.70, z), q, K, col=(28, 52, 66), mat="Dark", sub=1, squash=(1, .5, 1.5)) for x, z, q in ((-.26, 7.75, .13), (.26, 7.75, .13), (0, 7.2, .17))]; p.lathe([(1.12, 5.95), (1.22, 7.5), (1.10, 9.0)], K @ at(2.9, 0, 0), n=12, col=(150, 208, 224), mat="Pane"); [p.stone(q, at(x, y, .2), col=WAIL, flat=.65, cuts=7) for q, x, y in ((1.1, -.6, -.6), (.9, .7, .5), (.7, -1.2, .8), (.6, 1.0, -.9))]
@prop(776)
def BeastInIce(p):  # 56 얼음 덩이에 통째로 갇힌 뿔 짐승(폭 17, 높이 15). 짐승은 그림으로 비침
    box = lambda X, Y, Z: (lambda r_, bx, by, bz: np.sqrt(np.maximum(np.abs(X * (1 + .010 * Z)) - bx + r_, 0) ** 2 + np.maximum(np.abs(Y) - by + r_, 0) ** 2 + np.maximum(np.abs(Z - 6.6) - bz + r_, 0) ** 2) - r_)(.5, 8.2, 6.0, 8.0)
    vol(p, (-10, -8, -1), (10, 8, 17), .38, lambda X, Y, Z: box(X, Y, Z) + 1.2 * facets(X, Y, Z, (.085, .085, .085), 6, .8, 1.5, 0) + .3 * facets(X, Y, Z, (.24, .24, .2), 4, .4, 1.1, 0, seed=15), 1300, FICE, "Ice", zcut=-.4); R = random.Random(2); p.ground_patch(1, 1.1, col=SNOW, n=24, rings=4, mat="Snow", m=at(0, 0, -.1) @ Matrix.Diagonal((10.6, 8.4, 1, 1))); [p.chunk((U(p, 1.6, 3), U(p, 1.4, 2.4), U(p, 1, 2)), at(x, y, .5) @ rz(U(p, 0, 90)), cuts=8, depth=(.05, .2), bevel=.1, base=False, col=FICE, mat="Ice") for x, y in ((-8.6, -4.8), (7.8, -5.6), (9.0, 3.0))]
BST = [(-6.6, 5.6), (-6.3, 7.6), (-5.2, 9.0), (-3.2, 9.6), (-1.0, 10.0), (.8, 10.9), (2.2, 11.4), (3.4, 11.0), (4.2, 10.4), (5.0, 9.9), (5.9, 8.9), (6.5, 7.4), (6.7, 6.1), (6.1, 5.3), (5.2, 5.5), (4.6, 4.9), (4.3, 3.6), (3.6, 3.9), (3.3, 2.6), (3.4, .9), (2.3, .9), (2.0, 2.8), (1.4, 3.7), (.9, 2.4), (1.0, .9), (-.1, .9), (-.4, 3.2), (-1.8, 3.7), (-3.2, 3.6), (-3.5, 2.2), (-3.2, .9), (-4.3, .9), (-4.8, 2.6), (-5.0, .9), (-6.0, .9), (-5.8, 3.4), (-6.3, 4.6)]  # 들소 옆모습(x, z)
BSH = [[(4.6, 9.9), (5.6, 10.5), (6.7, 10.9), (7.3, 11.9), (7.0, 13.2), (6.7, 12.2), (6.0, 11.7), (4.9, 11.3), (4.0, 10.8)], [(3.2, 11.0), (2.8, 11.9), (3.0, 13.1), (3.8, 13.9), (3.5, 12.9), (3.7, 12.0), (4.0, 11.0)], [(-6.4, 7.4), (-7.3, 6.4), (-7.5, 4.6), (-7.0, 3.4), (-7.0, 5.0), (-6.3, 6.2)]]
_BM = None
def beastmap():  # 옆모습을 부드러운 그림으로(한 번만)
    global _BM
    if _BM is None: im = np.zeros((640, 720), np.uint8); q = lambda L_: np.array([[(x + 9) * 40, (15 - z) * 40] for x, z in L_], np.int32); [_pb.cv2.fillPoly(im, [q(L_)], 255) for L_ in [BST] + BSH]; _BM = _pb.cv2.GaussianBlur(im.astype(_F) / 255, (0, 0), 9)
    return _BM
def beasthook(e, c):  # 얼음 속에 비치는 뿔 짐승의 그림자(앞뒤 면) + 하얗게 낀 서리
    P, N = e["P"], e["N"]; i = np.nonzero((e["m"] == "Ice") & (np.abs(N[:, 1]) > .45))[0]; B = P[i]; w = .16 * _n(B, .9, 3, 9); m = beastmap(); u = np.clip(((B[:, 0] + w + 9) * 40), 0, 719).astype(int); v = np.clip(((15 - B[:, 2] - .8 + w) * 40), 0, 639).astype(int); k = m[v, u] * _pb.ss(.45, .8, np.abs(N[i][:, 1])); c = oldice(e, c, (.30, .43, .47), (.60, .73, .77), fr=1.1); ed = _pb.ss(.10, .0, e["edge"][i]); c[i] = _pb.mx(c[i], _F([.13, .20, .24]) * (.85 + .5 * _n(B, 1.3, 3, 11))[:, None], np.clip(k * (.80 + .25 * _n(B, .5, 2, 12)) * (.35 + .65 * ed), 0, .88)); return c
@prop(777)
def SnowSled(p):  # 57 눈 덮인 나무 썰매와 짐자루(길이 13). 앞(휘어 오른 날) = +X
    for y in (-1.9, 1.9): p.tube([V(-5.6, y, .45), V(-2, y, .35), V(2.6, y, .35), V(4.8, y, .7), V(6.2, y, 1.7), V(6.6, y, 2.9), V(6.0, y, 3.7), V(5.4, y, 3.4)], [.30, .30, .30, .29, .27, .24, .20, .14], sides=7, col=(112, 90, 68), mat="Wood"); [post(p, V(x, y, .4), V(x, y, 2.0), .36, .34, (96, 74, 56)) for x in (-4.6, -1.2, 2.6)]
    [plank(p, V(x, -2.5, 2.1), V(x, 2.5, 2.1), 1.0, .26, (108, 86, 66)) for x in (-4.9, -3.75, -2.6, -1.45, -.3, .85, 2.0, 3.15)]; [board(p, V(-5.4, y, 3.0), V(1.4, y, 2.9), 1.15, .26, (112, 90, 68)) for y in (-2.5, 2.5)]; [post(p, V(x, y * 1.03, 2.0), V(x, y * 1.03, 3.9), .34, .32, (96, 74, 56)) for x in (-4.8, -1.6, 1.2) for y in (-2.6, 2.6)]
    [post(p, V(-5.3, y, 2.1), V(-6.3, y, 7.0), .36, .34, (100, 78, 58)) for y in (-2.1, 2.1)]; [board(p, V(-5.75 - .2 * i, -2.5, 4.3 + 1.0 * i), V(-5.75 - .2 * i, 2.5, 4.3 + 1.0 * i), .72, .24, (104, 82, 62)) if False else post(p, V(-5.8 - .2 * i, -2.5, 4.4 + 1.1 * i), V(-5.8 - .2 * i, 2.5, 4.4 + 1.1 * i), .5, .26, (104, 82, 62)) for i in range(3)]
    for x, y, z, a, b, c, t in ((-3.9, -.9, 3.5, 1.45, 1.25, 1.45, 8), (-3.7, 1.1, 3.6, 1.4, 1.15, 1.5, -10), (-1.5, -1.0, 3.3, 1.35, 1.2, 1.25, -14), (-1.2, .9, 3.3, 1.3, 1.2, 1.25, 20), (-2.8, .1, 5.1, 1.35, 1.1, 1.05, 4)): sack5(p, x, y, z, a, b, c, t, (142, 122, 96)); snowcap(p, x - a * .62, x + a * .62, y - b * .62, y + b * .62, z + c * 1.02, .42, 7)
    p.rope([V(-4.6, -2.3, 3.2), V(-3.6, -1.5, 5.0), V(-2.8, .1, 6.25), V(-2.0, 1.4, 4.9), V(-1.6, 2.3, 3.2)], .11); snowcap(p, .4, 3.6, -2.3, 2.3, 2.25, .50, 10); [snowcap(p, x, x + 2.0, y - .24, y + .24, 3.56, .30, 5) for x in (-5.2, -2.2) for y in (-2.5, 2.5)]; snowcap(p, -6.5, -5.9, -2.4, 2.4, 6.85, .36, 6); [snowcap(p, 5.5, 6.7, y - .26, y + .26, 3.72, .26, 4) for y in (-1.9, 1.9)]
    p.ground_patch(1, .8, col=SNOW, n=22, rings=4, mat="Snow", m=at(-.4, 0, -.15) @ Matrix.Diagonal((6.8, 3.9, 1, 1)))
@prop(778)
def SnowTent(p):  # 58 눈에 눌려 주저앉은 천막(폭 15, 높이 8.6). 트인 앞 = -Y
    rg = lambda y: 7.6 - .20 * (y + 5) - 1.5 * math.exp(-((y - 1.6) / 2.2) ** 2) + .15 * math.sin(y * 1.4); hx = lambda y: 6.2 + .3 * math.sin(y * 1.3)
    for a, b in (((-6.0, -5.2, -.3), (.6, -5.0, 8.6)), ((6.0, -5.2, -.3), (-.6, -5.0, 8.5)), ((-5.6, 5.4, -.3), (.4, 5.0, 7.0)), ((5.6, 5.4, -.3), (-.4, 5.0, 7.0)), ((0, -5.6, 7.7), (0, 5.6, 6.0))): stick5(p, [a, tuple((q + w) / 2 + .1 for q, w in zip(a, b)), b], [.27, .25, .18], (96, 78, 62))
    side = lambda s_, u, v: (lambda y: V(s_ * (.08 + hx(y) * v ** .95 + .32 * math.sin(u * 15 + v * 2) * v), y + .25 * math.sin(v * 6), lerp(rg(y), -.05, v) - 1.35 * math.sin(v * math.pi) * (.55 + .45 * math.sin(u * 8.5 + s_)) - .4 * abs(math.sin(u * 12)) * (v > .93)))(lerp(-5.6, 5.6, u))
    for s_ in (-1, 1): cl(p, lambda u, v, s_=s_: side(s_, u, v), 18, 11, col=(126, 110, 88), th=.12, ragged=.45, mat="Canv"); cl(p, lambda u, v, s_=s_: V(s_ * lerp(.12 + 5.6 * v, .06 + 1.7 * v, u), -5.35 - .36 * math.sin(u * 14 + v) * (.4 + .6 * v) - .4 * v, lerp(rg(-5.3) - .1, .02, v)), 10, 9, col=(118, 102, 82), th=.10, ragged=.4, mat="Canv")
    cl(p, lambda u, v: V(lerp(-5.8, 5.8, u) * v, 5.2 + .15 * math.sin(u * 12), lerp(rg(5.2), .02, v)), 9, 6, col=(98, 84, 68), th=.1, ragged=.1, mat="Canv")
    def blob(s_, u0, v0, ru, rv, h, n=12):  # 천 위에 얹힌 눈: 가장자리가 녹아 구불구불
        f = lambda u, v: (lambda a, q: (lambda e: side(s_, min(1, max(0, u0 + math.cos(a) * q * ru * e)), min(1, max(0, v0 + math.sin(a) * q * rv * e))) + V(s_ * .10, 0, .10 + h * (1 - q * q) ** .5 if q < 1 else 0))(1 + .30 * noise.noise(V(math.cos(a) * 1.6 + u0 * 9, math.sin(a) * 1.6 + v0 * 5, s_))))(TAU * u, v)
        vs = [f(i / 22, j / 5) for j in range(6) for i in range(22)]; fs = [[j * 22 + i, j * 22 + (i + 1) % 22, (j + 1) * 22 + (i + 1) % 22, (j + 1) * 22 + i] for j in range(5) for i in range(22)]; A, B, C = vs[23], vs[24], vs[45]; o = (B - A).cross(C - A); fs = fs if o.z > 0 else [g[::-1] for g in fs]; p.raw("Snow", vs, fs, [SNOW] * len(fs), True)
    [blob(*q) for q in ((-1, .24, .10, .26, .13, .55), (-1, .74, .16, .28, .20, .6), (-1, .50, .40, .10, .30, .35), (-1, .86, .62, .12, .22, .4), (-1, .30, .93, .30, .12, .5), (-1, .80, .95, .22, .10, .5), (1, .30, .12, .32, .14, .55), (1, .78, .20, .24, .24, .55), (1, .52, .92, .46, .14, .5))]
    [p.ground_patch(1, h, col=SNOW, n=20, rings=4, mat="Snow", m=at(x, y, -.1) @ Matrix.Diagonal((a, b, 1, 1))) for x, y, a, b, h in ((-6.6, -1.6, 2.6, 5.2, 1.3), (6.4, .8, 2.8, 5.6, 1.5), (1.8, -6.6, 5.2, 2.2, .7), (0, 6.0, 5.6, 2.0, 1.4))]
@prop(779)
def IceBush(p):  # 59 얼음 옷을 입은 가시덤불(지름 9, 높이 7): 가는 가지가 사방으로 갈라지고 위쪽에 눈, 끝에 고드름
    R = random.Random(779)
    def br(a, d, l, r_, k):
        pts = [Vector(a)]
        for i in range(3): d = (d + V(R.uniform(-.42, .42), R.uniform(-.42, .42), R.uniform(-.05, .34))).normalized(); pts.append(pts[-1] + d * l / 3)
        p.tube(pts, [r_, r_ * .80, r_ * .62, r_ * .34], sides=4 if k > 1 else 3, col=(84, 74, 66), mat="Wood"); up_ = V(0, 0, r_ * .55)
        if k < 3: p.tube([q + up_ for q in pts], [r_ * .5, r_ * .95, r_ * .85, r_ * .5], sides=3, col=SNOW, mat="Snow", caps=False)
        if k < 2 and R.random() < .30: shard(p, pts[-1], pts[-1] - V(0, 0, R.uniform(.35, .8)), .06, 3, ICE, 0, 2)
        if k: [br(pts[i], (d + V(R.uniform(-1.2, 1.2), R.uniform(-1.2, 1.2), R.uniform(-.2, .7))).normalized(), l * R.uniform(.52, .74), r_ * .66, k - 1) for i in ((1, 2, 3) if k > 1 else (2, 3))[:3 if k == 2 else 2]]
    for i in range(8): a = TAU * i / 8 + R.uniform(-.3, .3); k = .35 if i % 3 == 0 else 1.1; br((math.cos(a) * .5, math.sin(a) * .5, -.2), V(math.cos(a) * k, math.sin(a) * k, 1).normalized(), R.uniform(2.5, 3.3), .135, 3)
    p.ground_patch(3.0, .55, col=SNOW, n=18, rings=3, mat="Snow")
@prop(780)
def FrozenHearth(p):  # 60 얼어붙은 화덕과 쇠솥(지름 10): 다듬은 돌이 가지런히 둘러서고 돌마다 눈이 소복함
    R = random.Random(780); n = 12
    for i in range(n): a = TAU * (i + .5) / n; M = at(math.cos(a) * 3.9, math.sin(a) * 3.9, .85) @ rz(math.degrees(a) + R.uniform(-4, 4)); p.chunk((1.55, 1.98, 1.75), M @ rx(R.uniform(-3, 3)), cuts=9, depth=(.03, .12), bevel=.20, jit=.05, rough=0, base=False, col=tint((98, 102, 112), R.uniform(.88, 1.12))); sculpt(p, (), [(1, M @ at(R.uniform(-.1, .1), R.uniform(-.12, .12), .92), (.74, .92, .30), .3, 0, .3), (0, M @ at(R.uniform(-.5, .5), R.uniform(-.7, .7), .72), (.45, .4, .35), 0, 0, .3)], h=.17, k=.3, tris=110, mat="Snow", col=SNOW, bump=.06, bf=1.0, zcut=None)
    p.lathe([(.05, .5), (1.5, .6), (2.15, 1.3), (2.35, 2.2), (2.1, 3.0), (2.3, 3.3), (2.15, 3.4), (1.9, 3.0), (.05, 2.9)], at(.1, 0, .3) @ ry(7), n=18, col=(70, 78, 86), mat="Iron"); p.tube([V(-2.0, 0, 3.5), V(-2.1, 1.0, 3.9), V(-1.3, 2.0, 3.6), V(.2, 2.4, 3.3), V(1.6, 1.9, 3.2), V(2.4, .9, 3.2), V(2.5, 0, 3.2)], .11, sides=5, col=(80, 88, 96), mat="Iron"); sculpt(p, (), [(0, at(.15, 0, 3.4), (1.9, 1.85, .62), 0, 0, .3)], h=.2, k=.3, tris=200, mat="Snow", col=SNOW, bump=.08, bf=.8, zcut=None); [shard(p, (.15 + math.cos(a) * 2.25, math.sin(a) * 2.25, 3.55), (.15 + math.cos(a) * 2.32, math.sin(a) * 2.32, 3.5 - l), .22, 5, ICE, 0, 3) for a, l in ((-2.6, .9), (-2.2, 1.6), (-1.8, .8), (-1.4, 2.2), (-1.0, 1.0), (-.6, 1.4), (.4, 1.8), (2.6, 1.4))]
    [p.tube([V(math.cos(a) * 2.4, math.sin(a) * 2.4, .5), V(-math.cos(a) * .4, -math.sin(a) * .4, .9)], [.22, .16], sides=5, col=(86, 82, 80), mat="Wood") for a in (.4, 1.6, 2.9, 4.1, 5.3)]; p.ground_patch(5.6, .45, col=SNOW, n=22, rings=3, mat="Snow")
THING = dict(size=512, dirt=.25, wear=.9, wearw=1.0)
LOOK5.update(ShroudPole=dict(THING, no=44), SwordCairn=dict(THING, no=45, rust=.9), BrokenLance=dict(THING, no=46, rust=.7), BrokenLanceB=dict(THING, no=46, rust=.7), GhostLantern=dict(THING, no=48, rust=.8, size=512, fit=.6, glow=((110, 190, 226), 1.8, .35)), BeastInIce=dict(FROSTS, see=56, hook=beasthook), SnowSled=dict(FROSTS, see=57, size=512), SnowTent=dict(FROSTS, see=58, size=512), IceBush=dict(FROSTS, see=59, size=512, hook=lambda e, c: oldice(e, c)), FrozenHearth=dict(FROSTS, see=60, size=512))


# ════════ 스타트 포인트 야영지(1~12) ════════
CANV, CANV_D, TWOOD = (146, 132, 108), (112, 100, 82), (104, 82, 62)
def board(p, a, b, h, t, col, M=Matrix()): plank(p, a, b, h, t, col, M, roll=90)  # 세운 널(넓은 쪽이 앞)
def cl(p, f, nu, nv, **k): k.setdefault("stain", .04); p.cloth(f, nu, nv, **k)
def canvas5(t):  # 빛바랜 천막 천: 부드러운 주름 그늘 · 얼룩
    q = t.p + t.r[:, None] * 31; lo, md, fi, st = _n(q, .28, 3, 1), _n(q, .9, 3, 2), _n(q, 3.2, 2, 3), _pb.ss(.08, .40, _n(q, .5, 3, 4)); wv = np.sin(t.g[:, 0] * 40) * np.sin(t.g[:, 1] * 40) * .03; c = t.c * (.98 + .30 * lo + .14 * md + .07 * fi + wv)[:, None]; return _pb.mx(c, c * _F([.58, .52, .46]), st * .55), .03 * md + .01 * fi
def skin5(t):  # 이어 꿰맨 가죽: 조각마다 빛깔이 다르고 검은 솔기와 실땀
    q = t.p + .6 * np.stack([_n(t.p, .4, 2, k) for k in (1, 2, 3)], 1); a, b, i, v = _w(q, .36, .9, 5); e = (b - a) / .36; bl = _n(t.p, .8, 3, 7); c = t.c * (.78 + .36 * i + .34 * bl)[:, None]; c = _pb.mx(c, c * _F([1.08, .94, .86]), _pb.ss(.4, .8, (i * 7) % 1)); ln = 1 - _pb.ss(.02, .13, e); st = (1 - _pb.ss(.22, .36, e)) * _pb.ss(.55, .85, np.sin((t.p[:, 0] + t.p[:, 1] * .7 + t.p[:, 2]) * 7.5)); c = c * (1 - .55 * ln)[:, None]; return _pb.mx(c, _F([.52, .44, .34]) + 0 * c, st * .55), .05 * bl - .06 * ln
def pelt5(t):  # 벗겨 널은 짐승 가죽 한 장: 가운데는 옅고 가장자리는 짙음, 핏줄 같은 결
    q = t.p + t.r[:, None] * 31; f = _n(q, .7, 4, 1); g = _n(np.stack([q[:, 0] * 2.4, q[:, 1] * 2.4, q[:, 2] * .8], 1), 1, 3, 2, ridged=1); c = t.c * (.90 + .42 * f)[:, None]; return _pb.mx(c, c * _F([.55, .46, .42]), _pb.ss(.62, .86, g) * .5), .04 * f - .03 * _pb.ss(.62, .86, g)
def fur5(t):  # 결대로 누운 털
    q = t.p; b_ = _n(q, .5, 3, 1); f = _n(np.stack([q[:, 0] * 4.2 + b_ * 2.5, q[:, 1] * 1.1, q[:, 2] * .9], 1), 1, 3, 2); g = _n(np.stack([q[:, 0] * 9 + b_ * 4, q[:, 1] * 2, q[:, 2] * 1.6], 1), 1, 2, 3); h_ = _n(np.stack([q[:, 0] * 17 + b_ * 6, q[:, 1] * 3.2, q[:, 2] * 2.8], 1), 1, 2, 4); cl = _pb.ss(-.25, .35, _n(np.stack([q[:, 0] * 1.5 + b_, q[:, 1] * 1.3, q[:, 2] * 1.1], 1), 1, 3, 6)); k = np.clip(.30 + .30 * cl + .45 * f + .55 * g + .60 * h_, 0, 1); return _pb.mx(t.c * _F([.50, .44, .40]), t.c * _F([1.22, 1.14, 1.02]), k) * (.88 + .24 * cl)[:, None], .10 * k
def ash5(t):  # 고운 재: 바람에 쓸려 넓고 부드러운 결
    q = t.p; w = _n(q, .07, 3, 1); r_ = np.sin(q[:, 0] * .42 + q[:, 1] * .24 + 6 * w); f = _n(q, .35, 4, 2); g = _n(q * _F([1, 2.2, 1]), .9, 2, 3); return t.c * (.96 + .10 * w + .045 * r_ + .09 * f + .05 * g)[:, None], .02 * r_
_pb.PAINT.update(Ash=ash5, Canv=canvas5, Skin=skin5, Pelt=pelt5, Fur=fur5); MATS.update(Flame=1, Ash=1, Canv=1, Skin=1, Pelt=1, Fur=1)
@prop(801)
def BigTent(p):  # 1 앞이 트인 큰 천막(폭 17, 깊이 16, 높이 12.8): 가로보 위 세모 막 · 양옆으로 걷은 문자락 · 기운 자국 · 당김줄. 앞 = -Y
    hw, hd, wz, rzz = 6.8, 7.4, 7.7, 13.4
    for y in (-hd - .35, hd + .2):
        [post(p, V(s_ * hw, y, -.4), V(s_ * hw, y, wz + .1), .5, .46, TWOOD) for s_ in (-1, 1)]; post(p, V(-hw - 1.3, y - .1, wz), V(hw + 1.3, y - .1, wz + .1), .55, .5, TWOOD); [post(p, V(s_ * (hw + .7), y, wz - .5), V(-s_ * .7, y, rzz + 1.0), .42, .40, TWOOD) for s_ in (-1, 1)]
    post(p, V(0, -hd - 1.3, rzz + .25), V(0, hd + 1.1, rzz + .15), .5, .48, TWOOD); post(p, V(0, hd - .4, -.4), V(0, hd - .4, rzz), .5, .5, TWOOD)
    rf = lambda s_, u, v: V(s_ * lerp(-.1, hw + 1.2, v), lerp(-hd - .8, hd + .8, u) + .2 * math.sin(v * 7 + u * 3), lerp(rzz + .7, wz - .7, v) - .75 * math.sin(v * math.pi) * (.5 + .5 * math.sin(u * 9.4) ** 2) - (.45 * abs(math.sin(u * 15.7)) if v > .93 else 0))
    for s_ in (-1, 1):
        cl(p, lambda u, v, s_=s_: rf(s_, u, v), 16, 10, col=CANV, th=.12, ragged=.30, mat="Canv")
        cl(p, lambda u, v, s_=s_: V(s_ * (hw + .1 + 1.2 * v + .24 * math.sin(u * 24) * (.4 + v)), lerp(-hd, hd, u), lerp(wz - .1, .02, v)), 18, 6, col=tint(CANV, .86), th=.10, ragged=.25, mat="Canv")
        cl(p, lambda u, v, s_=s_: V(s_ * lerp(hw + .9 * v, 2.3 + 1.5 * v, u), -hd - .45 - .34 * math.sin(u * 17) * (.5 + .6 * v) - .5 * v, lerp(wz - .1, .05, v) - .25 * abs(math.sin(u * 9)) * (v > .95)), 14, 9, col=tint(CANV, .94), th=.10, ragged=.35, mat="Canv")
        cl(p, lambda u, v, s_=s_: V(s_ * lerp(hw, .06, u), -hd - .15 - .15 * math.sin(u * 7 + v * 3), lerp(lerp(wz + .1, rzz + .3, u), wz - .05, v)), 8, 5, col=tint(CANV, .80), th=.08, ragged=0, mat="Canv")
        cl(p, lambda u, v, s_=s_: V(s_ * lerp(hw + .9 * v, 0, u), hd + .12 * math.sin(u * 15), lerp(lerp(wz, rzz, u), .05, v)), 7, 6, col=CANV_D, th=.10, ragged=.1, mat="Canv")
    [p.tube([V(-.42, -hd - .42, z), V(.42, -hd - .46, z - .28)], .07, sides=4, col=(74, 58, 46), mat="Cloth") for z in (8.7, 9.6, 10.5, 11.4)]; R = random.Random(801)
    for s_, u, v, w, h in ((-1, .30, .34, 2.6, .20), (-1, .66, .66, 2.4, .24), (1, .42, .40, 2.8, .20), (1, .74, .70, 2.2, .18), (-1, .16, .72, 2.0, .16), (1, .16, .22, 2.0, .18)): cl(p, lambda a, b, s_=s_, u=u, v=v, w=w, h=h: rf(s_, u + (a - .5) * w / 16.7, v + (b - .5) * h) + V(s_ * .10, 0, .13), 5, 4, col=mix(CANV, (112, 92, 74), R.uniform(.3, .9)), th=.05, ragged=.15, mat="Canv")
    for s_ in (-1, 1): [(p.rope([V(s_ * (hw + 1.5), y, wz - .85), V(s_ * (hw + 4.4), y * 1.12, .3)], .07), post(p, V(s_ * (hw + 4.2), y * 1.12, -.5), V(s_ * (hw + 4.7), y * 1.13, 1.0), .3, .3, TWOOD)) for y in (-hd - .5, 0, hd + .4)]
@prop(802)
def HideTentS(p):  # 2 가죽을 기워 덮은 작은 천막(폭 11, 깊이 10, 높이 9): 기둥 끝에 뼈를 엇걸어 묶음. 앞 = -Y
    for y, h in ((-4.6, 7.0), (4.2, 6.2)):
        for s_ in (-1, 1): stick5(p, [(s_ * 4.6, y, -.4), (s_ * 2.0, y + .05, h * .54), (-s_ * .8, y, h + .7)], [.28, .25, .18], TWOOD); p.bone(V(-s_ * .5, y - .1, h + .2), V(-s_ * 1.5, y - .2, h + 2.0), .22)
        lash(p, (0, y, h - .1), .42, V(0, 1, 0), .11, 3)
    stick5(p, [(0, -5.6, 6.9), (0, 0, 6.3), (0, 5.2, 6.0)], [.24, .24, .2], TWOOD)
    for s_ in (-1, 1):
        cl(p, lambda u, v, s_=s_: V(s_ * (.05 + 4.9 * v + .3 * math.sin(u * 9 + v * 4) * v), lerp(-5.3, 4.9, u) + .3 * math.sin(v * 5), lerp(lerp(7.05, 6.1, u), .02, v) - .85 * math.sin(v * math.pi) * (.6 + .5 * math.sin(u * 6.5 + s_) ** 2) - .5 * abs(math.sin(u * 10)) * (v > .93)), 14, 10, col=(112, 86, 68), th=.13, ragged=.6, mat="Skin")
        cl(p, lambda u, v, s_=s_: V(s_ * lerp(.10 + 4.4 * v, .05 + 1.15 * v, u), -5.0 - .35 * math.sin(u * 7 + v * 2) - .3 * v, lerp(6.75, .05, v) - .3 * math.sin(u * 9) * (v > .9)), 7, 9, col=(104, 76, 58), th=.11, ragged=.5, mat="Skin")
    cl(p, lambda u, v: V(lerp(-4.3, 4.3, u) * v, 4.3 + .12 * math.sin(u * 9), lerp(6.1, .02, v)), 8, 6, col=(84, 64, 52), th=.1, ragged=.1, mat="Skin"); [p.stone(q, at(x, y, .2), col=(112, 104, 100), flat=.7, cuts=7) for q, x, y in ((.7, 5.0, -3.6), (.6, -5.1, -2.4), (.6, 5.2, 2.2), (.7, -5.0, 3.4))]
@prop(803)
def CampCauldron(p):  # 3 삼발이에 건 솥과 모닥불(지름 8, 높이 10.6). 불자리 = (0, 0, 1.1)
    R = random.Random(803); top = V(.1, 0, 10.0); [stick5(p, [tuple(V(math.cos(a) * 4.0, math.sin(a) * 4.0, -.3)), tuple(V(math.cos(a) * 1.7, math.sin(a) * 1.7, 5.8)), tuple(top + V(-math.cos(a) * .3, -math.sin(a) * .3, .6))], [.24, .21, .15], TWOOD) for a in (-2.4, -.3, 1.75)]; lash(p, tuple(top - V(0, 0, .3)), .36, V(0, 0, 1), .11, 4)
    chain(p, [top - V(0, 0, .5), V(.05, 0, 6.6)], .8, .5, .085, (84, 80, 80)); p.tube([V(-1.75, 0, 4.9), V(-1.4, 0, 6.0), V(0, 0, 6.6), V(1.5, 0, 6.0), V(1.85, 0, 4.9)], .10, sides=5, col=(84, 80, 80), mat="Iron"); p.lathe([(.05, 2.5), (1.2, 2.6), (1.95, 3.3), (2.1, 4.1), (1.75, 4.8), (1.95, 5.05), (1.85, 5.2), (1.6, 4.9), (.05, 4.7)], at(.05, 0, 0), n=16, col=(62, 60, 62), mat="Iron")
    for i in range(13): a = TAU * i / 13 + R.uniform(-.1, .1); p.stone(R.uniform(.62, .9), at(math.cos(a) * 2.75, math.sin(a) * 2.75, .35), col=tint((118, 108, 104), R.uniform(.8, 1.15)), flat=.75, cuts=7)
    [p.tube([V(math.cos(a) * 2.0, math.sin(a) * 2.0, .45), V(-math.cos(a) * .5, -math.sin(a) * .5, 1.35)], [.30, .24], sides=6, col=(66, 50, 42), mat="Wood") for a in (.3, 1.4, 2.5, 3.6, 4.7, 5.7)]; embers(p, (0, 0, .55), 1.9, 26, (.12, .30)); p.ground_patch(3.3, .35, col=(70, 62, 60), n=18, rings=3)
@prop(804)
def RedLampPost(p):  # 4 붉은 유리등을 건 기둥(높이 15). 불빛 = (3.5, 0, 9.6)
    post(p, V(0, 0, -.8), V(.1, 0, 14.6), .95, .9, TWOOD); post(p, V(-.6, 0, 12.6), V(4.6, 0, 13.2), .55, .5, TWOOD); post(p, V(.3, 0, 10.4), V(2.6, 0, 12.7), .42, .4, TWOOD); lash(p, (.08, 0, 12.7), .62, V(.1, 0, 1), .1, 3); p.tube([V(3.5, 0, 13.0), V(3.5, 0, 12.2)], .10, sides=5, col=(92, 74, 66), mat="Iron"); p.tube([V(3.05, 0, 11.5), V(3.2, 0, 12.1), V(3.8, 0, 12.1), V(3.95, 0, 11.5)], .10, sides=5, col=(92, 74, 66), mat="Iron")
    lantern5(p, V(3.5, 0, 9.6), 1.18); [p.stone(q, at(x, y, .2), col=(112, 100, 98), flat=.7, cuts=7) for q, x, y in ((.8, -.9, -.4), (.7, .8, -.6), (.8, .3, .8))]
def lantern5(p, c, k=1.0, col=(78, 66, 62), glow=(255, 64, 44)):  # 네모 쇠등: 지붕 · 네 기둥 · 바닥, 속에 작은 붉은 불씨(Glow)와 붉은 유리(Pane)
    M = Matrix.Translation(c) @ Matrix.Diagonal((k, k, k, 1)); p.lathe([(.15, 2.15), (.5, 1.95), (1.42, 1.30), (1.5, 1.10), (.1, 1.10)][::-1], M @ rz(45), n=4, col=col, mat="Iron"); p.lathe([(.1, -1.80), (1.45, -1.80), (1.45, -1.42), (.1, -1.38)], M @ rz(45), n=4, col=col, mat="Iron")
    for a in (-1, 1):
        for b in (-1, 1): p.tube([M @ V(a * .92, b * .92, -1.5), M @ V(a * .92, b * .92, 1.2)], .13 * k, sides=4, col=col, mat="Iron")
        p.tube([M @ V(a * .92, -.92, 0), M @ V(a * .92, .92, 0)], .07 * k, sides=4, col=col, mat="Iron"); p.tube([M @ V(-.92, a * .92, 0), M @ V(.92, a * .92, 0)], .07 * k, sides=4, col=col, mat="Iron")
    p.ball((0, 0, -.35), .52, M, col=glow, mat="Glow", sub=2, squash=(1, 1, 1.45)); p.raw("Pane", [M @ V(a * .84, b * .84, z) for z in (-1.42, 1.14) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))], [[0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]], [(168, 40, 34)] * 4)
@prop(805)
def WeaponStand(p):  # 5 창 · 도끼 · 방패가 걸린 거치대(폭 10, 높이 11)
    for x in (-4.2, 4.2): post(p, V(x, 0, .3), V(x, 0, 6.6), .7, .65, TWOOD); post(p, V(x, -2.4, .3), V(x, 2.4, .3), .6, .6, TWOOD); [post(p, V(x, s_ * 1.9, .5), V(x, s_ * .2, 2.8), .4, .4, TWOOD) for s_ in (-1, 1)]
    post(p, V(-4.9, 0, 5.6), V(4.9, 0, 5.6), .6, .55, TWOOD); post(p, V(-4.6, 0, 1.6), V(4.6, 0, 1.6), .5, .5, TWOOD); M = at(-2.4, -.75, .2) @ ry(-7) @ rx(-6); p.stick(V(0, 0, 0), V(0, 0, 9.6), .17, M, col=(96, 74, 56)); p.blade(3.0, .95, M @ at(0, 0, 9.5), rust=.15); lash(p, M @ V(0, 0, 9.4), .2, M.to_3x3() @ V(0, 0, 1), .07, 4)
    M = at(.4, -.75, .4) @ ry(-4) @ rx(-7); p.stick(V(0, 0, 0), V(0, 0, 7.4), .19, M, col=(92, 70, 52)); p.raw("Iron", [M @ V(a, b, c_) for b in (-.10, .10) for a, c_ in ((.15, 7.2), (1.0, 7.5), (1.9, 8.2), (2.2, 6.9), (1.7, 5.7), (.9, 6.2), (.15, 6.3))], [list(range(7))[::-1], [7 + i for i in range(7)]] + [[i, (i + 1) % 7, 7 + (i + 1) % 7, 7 + i] for i in range(7)], [(150, 146, 144)] * 9)
    M = at(3.0, -.85, 4.4) @ rx(-8); [board(p, M @ V(-math.sqrt(max(.1, 4.7 - q * q)), 0, q), M @ V(math.sqrt(max(.1, 4.7 - q * q)), 0, q), .92, .30, (116, 84, 58)) for q in (-1.75, -.88, 0, .88, 1.75)]; p.tube([M @ V(math.cos(TAU * i / 20) * 2.2, -.08, math.sin(TAU * i / 20) * 2.2) for i in range(21)], .20, sides=6, col=(134, 130, 128), mat="Iron"); p.ball((0, -.25, 0), .62, M, col=(144, 140, 138), mat="Iron", squash=(1, .55, 1)); [rivet(p, math.cos(TAU * i / 8) * 1.5, -.22, math.sin(TAU * i / 8) * 1.5, .12, M) for i in range(8)]
def crate5(p, x, y, z, w, h, a, col=(116, 92, 66)):  # 널을 댄 나무 궤짝
    M = at(x, y, z) @ rz(a); p.chunk((w * .94, w * .94, h * .96), M @ at(0, 0, h / 2), cuts=0, bevel=.03, base=False, col=tint(col, .8), mat="Wood")
    for k in range(4):
        N_ = M @ rz(90 * k); [p.chunk((w * .98, .16, h / 4 * .93), N_ @ at(0, -w * .48, h * (i + .5) / 4), cuts=2, depth=(.01, .05), bevel=.12, jit=.03, base=False, col=tint(col, U(p, .86, 1.12)), mat="Wood") for i in range(4)]; [p.chunk((.42, .24, h), N_ @ at(s_ * w * .43, -w * .52, h / 2), cuts=2, depth=(.01, .05), bevel=.14, base=False, col=tint(col, U(p, .95, 1.15)), mat="Wood") for s_ in (-1, 1)]
    [p.chunk((w * .245, w, .18), M @ at(-w * .375 + w * .25 * i, 0, h), cuts=2, depth=(.01, .05), bevel=.12, jit=.03, base=False, col=tint(col, U(p, .9, 1.14)), mat="Wood") for i in range(4)]
def barrel5(p, x, y, z, r_, h, M0=None, col=(112, 86, 62)):
    M = (M0 or Matrix()) @ at(x, y, z); n = 12
    for i in range(n): a0, a1 = TAU * i / n, TAU * (i + 1) / n - .035; vs = [M @ V(math.cos(a) * r_ * k, math.sin(a) * r_ * k, h * t) for t, k in ((0, .84), (.25, .97), (.5, 1.0), (.75, .97), (1, .84)) for a in (a0, a1)]; p.raw("Wood", vs, [[j * 2, j * 2 + 1, j * 2 + 3, j * 2 + 2] for j in range(4)], [tint(col, U(p, .84, 1.14))] * 4)
    [p.tube([M @ V(math.cos(TAU * i / 16) * r_ * k, math.sin(TAU * i / 16) * r_ * k, h * t) for i in range(17)], .11, sides=4, col=(98, 88, 84), mat="Iron") for t, k in ((.10, .92), (.34, 1.0), (.66, 1.0), (.90, .92))]; [p.chunk((2 * math.sqrt(max(.05, (r_ * .82) ** 2 - q * q)), r_ * .40, .22), M @ at(0, q, h * .95), cuts=1, depth=(.01, .04), bevel=.10, jit=.02, base=False, col=tint(col, U(p, .92, 1.12)), mat="Wood") for q in (-r_ * .62, -r_ * .21, r_ * .21, r_ * .62)]
@prop(806)
def CargoPile(p):  # 6 천을 덮어 묶은 짐 더미(폭 14, 높이 7): 뒤에 큰 궤짝, 앞에 작은 것, 양옆에 통
    crate5(p, -2.4, 1.0, 0, 3.9, 3.5, 3); crate5(p, 2.0, 1.4, 0, 4.0, 3.6, -4); crate5(p, 2.2, 1.6, 3.65, 3.6, 3.2, 7); crate5(p, -2.5, 1.2, 3.55, 3.4, 2.2, -6); crate5(p, 1.6, -2.6, 0, 3.2, 3.0, 24); crate5(p, -3.4, -2.5, 0, 2.6, 2.4, -14); barrel5(p, 5.8, .2, 0, 1.6, 4.0); barrel5(p, -6.2, .4, 0, 1.6, 4.0)
    t = p.tree(["Wood"]); f = lambda x, y: (lambda h: (h[0].z if h[0] else 0))(t.ray_cast(V(x, y, 20), V(0, 0, -1)))
    def g(u, v):
        x, y = lerp(-5.0, 1.6, u), lerp(-1.9, 3.6, v); z = max(f(x + a, y + b) for a, b in ((0, 0), (.6, 0), (-.6, 0), (0, .6), (0, -.6))); lo = 3.0 - 1.1 * math.sin(u * 8) ** 2; return V(x + .12 * math.sin(v * 9), y + .12 * math.sin(u * 11) - (.35 if v < .1 else 0), max(lo, z + .24 + .10 * math.sin(u * 17) * math.sin(v * 13)))
    cl(p, g, 20, 16, col=(140, 126, 98), th=.12, ragged=.35, mat="Canv")
    for x in (-3.9, -.6): p.rope([V(x, lerp(-2.4, 3.8, i / 14), max(.4, f(x, lerp(-2.4, 3.8, i / 14)) + .50)) for i in range(15)], .11)
@prop(807)
def FurBench(p):  # 7 털가죽을 걸친 통나무 의자(폭 11, 높이 6)
    bark(p, [V(-5.2, -.4, 2.0), V(0, -.5, 2.1), V(5.2, -.4, 1.95)], [1.15, 1.2, 1.1], 10, col=(96, 82, 70), knot=.10, cap=(140, 118, 94)); [bark(p, [V(x, -1.9, .75), V(x + .1, 1.6, .75)], [.85, .8], 9, col=(88, 74, 64), knot=.1, cap=(134, 112, 90)) for x in (-3.8, 3.8)]; [post(p, V(x, 1.1, .3), V(x * 1.02, 2.0, 5.8), .7, .65, (92, 78, 68)) for x in (-3.9, 3.9)]; [board(p, V(-5.2, 1.5 + z * .1, z), V(5.2, 1.55 + z * .1, z + .1), 1.05, .5, (100, 86, 74)) for z in (3.4, 4.7)]
    P = [V(0, 2.9, 2.6), V(0, 2.75, 4.0), V(0, 2.55, 5.35), V(0, 1.9, 5.7), V(0, 1.15, 5.2), V(0, .95, 4.2), V(0, .75, 3.5), V(0, -.2, 3.42), V(0, -1.2, 3.25), V(0, -1.8, 2.5), V(0, -2.0, 1.5), V(0, -2.05, .7)]
    def f(u, v): t = v * (len(P) - 1); i = min(len(P) - 2, int(t)); q = P[i].lerp(P[i + 1], t - i); w = 2.2 + .5 * math.sin(v * 9) + .25 * math.sin(v * 23); return V(-.2 + (u - .5) * 2 * w, q.y - .10 * math.sin(u * 17 + v * 3), q.z + .12 * math.sin(u * 11 + v * 7) - (.5 * abs(math.sin(u * 7.5)) if v > .97 else 0))
    cl(p, f, 14, 22, col=(116, 84, 58), th=.34, ragged=.75, mat="Fur")
    R = random.Random(7); vs, fs, cs = [], [], []
    for side in (0, 1, 2):  # 가장자리로 삐져나온 털 뭉치
        for i in range(46 if side < 2 else 34):
            v_ = (i + R.random()) / (46 if side < 2 else 34); u_ = side if side < 2 else v_; v_ = v_ if side < 2 else 1.0; a = Vector(f(min(.98, max(.02, u_)), min(.985, v_))); d = V(-1 if u_ == 0 else 1 if u_ == 1 else 0, 0, 0) if side < 2 else V(0, 0, -1); dn = (Vector(f(u_, min(1, v_ + .03))) - Vector(f(u_, max(0, v_ - .03)))).normalized(); t_ = (d * .8 + dn * .7).normalized(); w = dn.cross(d).normalized() if side == 2 else dn; L_ = R.uniform(.28, .62); b = len(vs); vs += [a - w * .16 - d * .12, a + w * .16 - d * .12, a + t_ * L_]; fs += [[b, b + 1, b + 2], [b + 2, b + 1, b]]; cs += [tint((116, 84, 58), R.uniform(.7, 1.15))] * 2
    p.raw("Fur", vs, fs, cs)
@prop(808)
def ClanBanner(p):  # 8 무늬 없는 클랜 깃발(높이 15)
    stick5(p, [(0, .1, -.8), (.05, .1, 7), (-.05, .1, 15)], [.30, .26, .22], TWOOD); stick5(p, [(-3.1, 0, 13.4), (0, -.05, 13.6), (3.1, 0, 13.4)], [.18, .22, .18], TWOOD); lash(p, (0, 0, 13.55), .34, V(0, 0, 1), .09, 4)
    hem = [.92, .99, .90, 1.0, .94, .98, .88, .97, 1.0, .91, .99, .93, 1.0]; cl(p, lambda u, v: V(lerp(-2.75, 2.75, u) * (1 - .05 * v), -.62 - .24 * math.sin(u * 9 + v * 1.6) * (.35 + v) - .25 * v, 13.0 - 9.6 * v * (lerp(1, hem[min(12, round(u * 12))], max(0, v - .7) / .3)) - .35 * math.sin(u * math.pi) * (1 - v)), 12, 16, col=(104, 106, 106), th=.09, ragged=.12, mat="Canv")
    [cl(p, lambda u, v, x=x: V(x + (u - .5) * .55, -.02 - .42 * math.cos(v * 5.6), 13.45 + .38 * math.sin(v * 5.6) - .35 * (v > .8)), 2, 8, col=(98, 100, 100), th=.07, ragged=0, mat="Canv") for x in (-2.4, -1.2, 1.2, 2.4)]
@prop(809)
def MapBoard(p):  # 9 낡은 지도를 못 박은 판(폭 10, 높이 10.6). 그림은 우리가 그린 협곡 갈래
    [post(p, V(s_ * 3.8, .2, -.8), V(s_ * 3.8, .2, 10.4), .75, .7, TWOOD) for s_ in (-1, 1)]; [board(p, V(-4.8, -.1, z), V(4.8, -.1, z + .08 * (i % 2)), 1.3, .4, (108, 84, 62)) for i, z in enumerate((3.9, 5.25, 6.6, 7.95, 9.25))]; [rivet(p, s_ * 3.8, -.42, z, .16) for s_ in (-1, 1) for z in (4.0, 6.6, 9.2)]
    cl(p, lambda u, v: V(lerp(-3.9, 3.9, u), -.46 - .10 * math.sin(u * 5 + v * 4) - (.25 if u > .93 and v > .85 else 0), lerp(9.3, 3.9, v) + .10 * math.sin(u * 12)), 10, 8, col=(176, 142, 100), th=.05, ragged=.3, mat="Map"); [rivet(p, x, -.56, z, .15, col=(60, 52, 50)) for x, z in ((-3.6, 9.0), (3.6, 9.0), (-3.6, 4.2), (3.4, 4.3))]
def map5(t):  # 가죽 지도: 가운데 둥근 바위에서 네 갈래, 갈라진 길들
    q = t.p; x, z = q[:, 0] / 3.9, (q[:, 2] - 6.6) / 2.7; f = _n(q, .8, 4, 1); c = t.c * (1 + .26 * f)[:, None]; c = _pb.mx(c, c * _F([.62, .52, .42]), _pb.ss(.62, 1.05, np.maximum(np.abs(x), np.abs(z)) + .2 * f)); ink = np.zeros(len(q), _F); r_ = np.hypot(x * 1.3, z); a = np.arctan2(z, x * 1.3); L_ = lambda d, w: 1 - _pb.ss(w * .5, w, np.abs(d)); ink = np.maximum(ink, L_(r_ - .17, .035)); w = .06 * _n(q, .9, 2, 5)
    for k in range(4): d = np.abs(np.angle(np.exp(1j * (a - k * math.pi / 2)))); ink = np.maximum(ink, L_(d * r_ + w, .030) * (r_ > .18) * (r_ < .48)); [ink := np.maximum(ink, L_(np.angle(np.exp(1j * (a - k * math.pi / 2 - o * _pb.ss(.40, .95, r_)))) * r_ + w, .028) * (r_ > .44) * (r_ < .86)) for o in (-.62, -.15, .36, .70)]
    b1, b2, i, v = _w(np.stack([x * 6, 0 * x, z * 6], 1).astype(_F), 1, .8, 4); ink = np.maximum(ink, L_(b1 - .22, .07) * (i > .80) * (r_ > .5) * .8); return _pb.mx(c, _F([.20, .12, .08]) + 0 * c, ink * .78), 0 * f
_pb.PAINT.update(Map=map5); MATS.update(Map=1)
SACK = [(.0, .0), (.62, .0), (.96, .05), (1.08, .18), (1.05, .34), (.95, .50), (.76, .66), (.50, .79), (.27, .87), (.17, .915), (.30, .975), (.42, 1.05), (.36, 1.06), (.0, 1.00)]
def sack5(p, x, y, z, a, b, c, t, col=(150, 128, 96), lean=0.0):  # 목을 묶은 자루(가운데 높이 z, 반지름 a·b, 반높이 c): 처진 밑 · 목에서 퍼지는 주름
    R = random.Random(int(x * 97 + y * 31 + z * 13)); M = at(x, y, z - c) @ rz(t) @ ry(lean); n = 18; H = c * 2.25; k = R.choice((6, 7, 8)); o = R.uniform(0, 6); vs = []; bx, by = R.uniform(-.12, .12), R.uniform(-.12, .12)
    for i, (r_, h) in enumerate(SACK):
        fo = .17 * _pb.ss(.42, .86, h) if h < .93 else .34
        for j in range(n): th = TAU * j / n; q = r_ * (1 + fo * math.sin(k * th + o) * (1 if h < .93 else 1.0) + .07 * noise.noise(V(math.cos(th) * 1.4 + o, math.sin(th) * 1.4, h * 2.4)) * (h < .8)); sg = .06 * math.sin(th * 2 + o) * (h < .5); vs.append(M @ V(math.cos(th) * a * q + bx * h * a, math.sin(th) * b * q + by * h * b, H * (h + sg * h + (.05 * math.sin(k * th + o) if h > .96 else 0))))
    m = len(SACK); fs = [[i * n + j, i * n + (j + 1) % n, (i + 1) * n + (j + 1) % n, (i + 1) * n + j] for i in range(m - 1) for j in range(n)]; p.raw("Canv", vs, fs, [tint(col, U(p, .94, 1.06))] * len(fs), True); lash(p, M @ V(bx * .915 * a, by * .915 * b, H * .915), max(a, b) * .20, M.to_3x3() @ V(0, 0, 1), .075, 2)
@prop(810)
def SackCart(p):  # 10 자루를 실은 두 바퀴 손수레(길이 13, 높이 6.6). 손잡이 = -X
    for y in (-2.5, 2.5): post(p, V(-7.4, y * .82, 1.3), V(4.6, y, 3.0), .5, .45, TWOOD)
    [plank(p, V(x, -2.5, 3.0 + x * .14), V(x, 2.5, 3.0 + x * .14), 1.05, .28, (110, 86, 64)) for x in (-3.6, -2.5, -1.4, -.3, .8, 1.9, 3.0, 4.0)]; [board(p, V(-3.9, y, z + .1 - .5), V(4.4, y, z + 1.2 - .5), .95, .28, (106, 82, 60)) for y in (-2.75, 2.75) for z in (3.4, 4.5)]; [post(p, V(x, y * 1.08, 2.6 + x * .14), V(x, y * 1.12, 5.5 + x * .14), .36, .36, TWOOD) for x in (-3.6, 0, 4.0) for y in (-2.7, 2.7)]; board(p, V(4.5, -2.6, 4.6), V(4.5, 2.6, 4.6), 1.6, .3, (106, 82, 60))
    for y in (-3.6, 3.6): M = at(1.2, y, 2.55) @ rx(90); p.tube([M @ V(math.cos(TAU * i / 20) * 2.4, math.sin(TAU * i / 20) * 2.4, 0) for i in range(21)], .30, sides=6, col=(98, 78, 60), mat="Wood"); p.tube([M @ V(math.cos(TAU * i / 20) * 2.68, math.sin(TAU * i / 20) * 2.68, 0) for i in range(21)], .13, sides=4, col=(106, 90, 84), mat="Iron"); [post(p, M @ V(math.cos(TAU * i / 8) * .4, math.sin(TAU * i / 8) * .4, 0), M @ V(math.cos(TAU * i / 8) * 2.25, math.sin(TAU * i / 8) * 2.25, 0), .28, .26, (102, 80, 60)) for i in range(8)]; p.lathe([(.05, -.5), (.6, -.45), (.62, .45), (.05, .5)], M, n=10, col=(96, 74, 56), mat="Wood")
    p.tube([V(1.2, -3.6, 2.55), V(1.2, 3.6, 2.55)], .2, sides=6, col=(98, 86, 82), mat="Iron")
    [sack5(p, *q) for q in ((-2.4, -1.2, 4.0, 1.25, 1.15, 1.35, 10), (-2.4, 1.2, 4.0, 1.25, 1.1, 1.3, -14), (-.2, -1.1, 4.4, 1.3, 1.2, 1.4, -8), (.0, 1.2, 4.4, 1.25, 1.15, 1.4, 16), (2.2, -1.2, 4.8, 1.3, 1.15, 1.4, 4), (2.4, 1.1, 4.8, 1.25, 1.2, 1.4, 30), (-1.2, 0, 6.0, 1.25, 1.1, 1.2, 12), (1.1, .1, 6.5, 1.3, 1.15, 1.2, -20), (3.6, 0, 6.2, 1.1, 1.1, 1.1, 8))]
@prop(811)
def BedRoll(p):  # 11 깔아 둔 침낭과 배낭(길이 11, 높이 4.4)
    p.cloth(lambda u, v: V(lerp(-5.4, 5.2, u) + .15 * math.sin(v * 9), lerp(-2.6, 2.6, v) + .2 * math.sin(u * 7), .30 + .12 * math.sin(u * 13) * math.sin(v * 9) + (.35 if u < .06 else 0)), 14, 8, col=(104, 92, 78), th=.22, ragged=.3); M = at(4.0, .2, 1.05) @ rx(90); p.tube([V(4.0, -2.3, 1.15), V(4.05, 0, 1.18), V(4.0, 2.3, 1.15)], [1.0, 1.05, 1.0], sides=12, col=(140, 124, 98), mat="Cloth"); [p.tube([V(4.0 + math.cos(a) * 1.08, y, 1.15 + math.sin(a) * 1.08) for a in [TAU * i / 12 for i in range(13)]], .11, sides=4, col=LEA, mat="Cloth") for y in (-1.3, 1.3)]
    sculpt(p, (), [(1, at(.3, 1.0, 2.0) @ rz(12) @ rx(-10), (1.65, 1.05, 1.75), .55, 0, .3), (0, at(.3, .1, 1.3) @ rz(12), (1.1, .6, .9), 0, 0, .3), (0, at(-1.3, .9, 1.3) @ rz(12), (.55, .8, .9), 0, 0, .3), (0, at(1.9, 1.2, 1.4) @ rz(12), (.55, .8, .9), 0, 0, .3)], h=.17, k=.3, tris=800, mat="Cloth", col=(112, 84, 60), bump=.05, bf=1.2, zcut=None); p.cloth(lambda u, v: V(.3, 1.0, 2.0) + (at(0, 0, 0) @ rz(12) @ rx(-10)).to_3x3() @ V(lerp(-1.55, 1.55, u), lerp(.9, -1.35, v), 1.8 - 1.5 * max(0, v - .55) / .45 + .12 * math.sin(u * 7)), 7, 7, col=(98, 72, 52), th=.12, ragged=.15); [p.tube([V(.3 + x, -.35, 2.9), V(.3 + x, -.62, 1.9), V(.3 + x, -.55, 1.0)], .10, sides=4, col=(80, 58, 44), mat="Cloth") for x in (-.7, .7)]
@prop(812)
def HideRack(p):  # 12 짐승 가죽을 널어 말리는 틀(폭 12, 높이 11.4)
    for x in (-5.2, 5.2): [stick5(p, [(x + s_ * .2, s_ * 2.6, -.4), (x, s_ * 1.2, 5.4), (x - s_ * .1, -s_ * .4, 11.2)], [.30, .26, .2], TWOOD) for s_ in (-1, 1)]; stick5(p, [(x, -1.9, 3.0), (x, 0, 3.1), (x, 1.9, 3.0)], [.2, .2, .2], TWOOD); lash(p, (x, 0, 10.2), .36, V(0, 1, 0), .1, 3)
    stick5(p, [(-6.2, 0, 10.4), (0, 0, 10.2), (6.2, 0, 10.5)], [.26, .28, .24], TWOOD); stick5(p, [(-5.6, .2, 3.3), (0, .2, 3.2), (5.6, .2, 3.3)], [.2, .22, .2], TWOOD); G5 = lambda v, c, s_: math.exp(-((v - c) / s_) ** 2)
    for x, w, L_, col, sg in ((-3.3, 1.35, 5.4, (134, 88, 64), 1), (-.1, 1.45, 6.0, (120, 104, 90), -1), (3.2, 1.30, 5.2, (112, 94, 80), 1)):
        half = lambda v, s_, w=w, sg=sg: w * (.52 + .50 * math.sin(min(1, max(0, v)) * math.pi) + .85 * G5(v, .13 + .02 * s_ * sg, .055) + .95 * G5(v, .80 - .03 * s_ * sg, .06) - .16 * G5(v, .45, .12)) * (1 if v < .90 else max(.12, 1 - (v - .90) * 9.5))
        cl(p, lambda u, v, x=x, L_=L_, half=half: V(x + (u - .5) * 2 * half(v, 1 if u > .5 else -1), -.32 - .20 * math.sin(u * 6 + x) * (.3 + v), 9.8 - L_ * v - .55 * (abs(u - .5) * 2) ** 2 * (G5(v, .13, .1) + G5(v, .80, .1))), 8, 26, col=col, th=.10, ragged=.10, mat="Pelt"); [p.rope([V(x + a, 0, 10.45), V(x + a * 1.02, -.2, 9.5)], .06) for a in (-1.2, -.4, .4, 1.2)]
CAMP = dict(size=512, dirt=.35, wear=.8, wearw=1.0, dirtc=(70, 56, 50), gain=.80, sat=.82, cool=.05, lamp=(.64, 1.26))
LOOK5.update(BigTent=dict(CAMP, no=1, size=1024, fit=.6, light=.74, sat=1.0), HideTentS=dict(CAMP, no=2, size=1024), CampCauldron=dict(CAMP, no=3, fit=.6, rust=.12), RedLampPost=dict(CAMP, no=4, fit=.6, rust=.35, glow=((255, 60, 40), 1.4, .35)), WeaponStand=dict(CAMP, no=5, rust=.2), CargoPile=dict(CAMP, no=6, size=1024), FurBench=dict(CAMP, no=7), ClanBanner=dict(CAMP, no=8, fit=.6), MapBoard=dict(CAMP, no=9, fit=.7), SackCart=dict(CAMP, no=10, size=1024), BedRoll=dict(CAMP, no=11), HideRack=dict(CAMP, no=12))


# ════════ 스타트 포인트의 바위(13~18) ════════
SLB, SLB_D, CHUTE = (74, 80, 94), (56, 60, 72), (104, 104, 102)
TL = [(56.0, 1.9, .6), (54.1, 1.5, -1.3), (52.6, 2.4, 1.7), (50.2, 1.7, -.6), (48.5, 2.8, 2.2), (45.7, 1.8, -.4), (43.9, 2.6, 1.2), (41.3, 2.2, -1.6), (39.1, 3.2, .8)]  # 켜켜이 쌓인 판돌: (윗면 높이, 두께, 튀어나온 만큼). 이웃 조각과 이어지게 가장자리에서는 모두 같음
def trayrim(p, s):  # 쟁반 바위 둘레의 1/16(반지름 66, 폭 26, 높이 62 = -6…56). 가운데 = +Y 66, 앞(바깥) = -Y
    H_ = math.pi / 16; o = s * 3.3
    def f(X, Y, Z):
        rr = np.sqrt(X * X + (Y - 66) ** 2); th = np.arctan2(X, 66 - Y); w = np.clip(1 - (np.abs(th) / H_) ** 4, 0, 1); T_ = pts3(th * 14, 0 * Y, 0 * Z); D = np.full(X.shape, 50, _F)
        for i, (zt, tk, dl) in enumerate(TL): n = _n(T_ + _F([i * 7.3 + o, 0, 0]), .55, 3, i + 1).reshape(X.shape); e = np.abs(Z - (zt - tk / 2)) - tk / 2 + .04; q = rr - (66 + dl + w * 3.0 * n + .25 * np.sin(th * 60 + i)); D = np.minimum(D, np.maximum(e, q) + .10 * w * grain3(X, Y, Z, (.9, .9, 2.0), o + i))
        lo = np.maximum(rr - (62.6 + 5.5 * _pb.ss(12, -6, Z) + 1.6 * np.sin(Z * .22)), Z - 38.5) + w * (3.0 * facets(X, Y, Z, (.105, .105, .055), o, .8, 1.9, .5, .07) + .4 * facets(X, Y, Z, (.32, .32, .2), o + 5, .5, 1.1, 0, seed=15)); D = smin(D, lo, .5); return np.maximum.reduce([D, np.abs(th) * 66 - 13.15, 55 - rr])
    vol(p, (-13.9, -8.5, -7.4), (13.9, 14, 57), .5, f, 2600, SLB_D, drop=lambda m, n: abs(m.x) > 12.6 and abs(n.x) > .7 or m.z < -6 or (m.y > 6 and n.y > .4 and m.z < 55), face_col=lambda vs, g: SLB if min(vs[k].z for k in g) > 37 else SLB_D)
walls("TrayRim", (1, 2), trayrim, no=13, size=1024, dirt=.2, streak=.1, far=(30, 58, 1), brushy=.18)
def chute_z(t): return 56 * (t - .035 * np.sin(TAU * t) / 1.0)  # 미끄럼틀 바닥 높이(t = 0 밑 … 1 위)
def slide5(p, y0, y1, seed):  # 14 돌 미끄럼틀 반쪽(온 폭 42, 안폭 22, 길이 74 → 높이 56). 밑 끝 가운데 = 원점, +Y 로 올라감
    o = seed * 2.7
    def f(X, Y, Z):
        s_ = chute_z(np.clip(Y / 74, 0, 1)); a = np.abs(X); wob = .35 * np.sin(Y * .31 + np.sign(X) * 1.7) + .2 * np.sin(Y * .83 + X * .1); top = s_ + 1.5 * _pb.ss(5, 11, a) + 3.4 * _pb.ss(10.7, 12.0, a + wob * .5) + .07 * grain3(X, Y, 0 * Z, (.35, .18, 1), o); D = np.maximum((Z - top) * .78, a - 15.0 - wob); D = np.maximum(D, s_ - 5 - Z)
        rk = np.maximum((Z - (s_ + 2.2 - 1.15 * np.maximum(a - 14.0, 0) ** 1.15 + 4.2 * _n(pts3(X, Y, 0 * Z, (.11, .11, 1), o), 1, 2, 5).reshape(X.shape) * _pb.ss(13.5, 16, a) - 7 * _pb.ss(14.6, 12.6, a))) * .6, a - 21 - 1.6 * np.sin(Y * .23 + o)) + (1.5 * facets(X, Y, Z, (.12, .12, .10), o, .8, 1.6, .5, .08) + .3 * facets(X, Y, Z, (.36, .36, .3), o + 7, .5, 1.1, .4, .1, seed=15)) * _pb.ss(12.8, 14.6, a); return np.maximum.reduce([smin(D, rk, .15), y0 - .25 - Y, Y - y1 - .25])
    vol(p, (-24, y0 - 1.2, -7.4), (24, y1 + 1.2, float(chute_z(y1 / 74)) + 6.5), .56, f, 3400, SLB_D, drop=lambda m, n: abs(n.y) > .8 and (m.y > y1 - .5 or (m.y < y0 + .5 and y0 > 1)) or m.z < -6, face_col=lambda vs, g: CHUTE if all(abs(vs[k].x) < 15.9 and vs[k].z > float(chute_z(min(1, max(0, vs[k].y / 74)))) - 2.2 for k in g) else SLB_D)
def chutepaint(e, c):  # 미끄러져 닳은 자국: 길을 따라 밝은 결, 옆턱 밑은 어두움
    P = e["P"]; s_ = chute_z(np.clip(P[:, 1] / 74, 0, 1)); a = np.abs(P[:, 0]); i = (a < 12) * (P[:, 2] < s_ + 4) * (P[:, 2] > s_ - 1.5); st = _n(np.stack([P[:, 0] * .8, P[:, 1] * .09, 0 * a], 1), 1, 3, 3); d1, d2, _, _ = _w(np.stack([P[:, 0] * .10, P[:, 1] * .085, 0 * a], 1).astype(_F) + .25 * np.stack([_n(P, .22, 3, 11), _n(P, .22, 3, 12), 0 * a], 1), 1, 1, 13); ck = (1 - _pb.ss(.008, .030, d2 - d1)) * _pb.ss(-.05, .15, _n(P, .10, 2, 14)); c = c * (1 + .13 * st * i)[:, None] * (1 - .55 * ck * i)[:, None]; ch = (a < 16) * (P[:, 2] > s_ - 2.4) * .85; lu = (c @ _F([.3, .59, .11]))[:, None]; c = _pb.mx(c, lu * _F([[.86, .885, .90]]), ch); return c * (1 - .38 * _pb.ss(8.6, 11.4, a) * i)[:, None]
@prop(822, False)
def StoneSlideA(p): slide5(p, 0, 37, 1)  # 아랫반
@prop(823, False)
def StoneSlideB(p): slide5(p, 37, 74, 1)  # 윗반
@prop(824)
def RagCairn(p):  # 15 붉은 천을 두른 돌무더기(높이 10): 납작한 돌이 위로 갈수록 작아짐
    R = random.Random(824); z = 0; x = y = 0; C = []
    for i in range(18):
        k = i / 17; q = lerp(3.2, .55, k ** .85) * R.uniform(.84, 1.14); h = lerp(.86, .34, k) * R.uniform(.85, 1.15); C.append((x, y, q)); p.chunk((q * 2, q * R.uniform(1.4, 1.75), h), at(x + R.uniform(-.2, .2), y + R.uniform(-.15, .15), z + h / 2) @ rz(R.uniform(-40, 40) + 180 * (i % 2)) @ rx(R.uniform(-5, 5)) @ ry(R.uniform(-6, 6)), cuts=12, depth=(.03, .16), bevel=.12, jit=.08, base=False, col=tint((86, 84, 80), R.uniform(.78, 1.15))); z += h * .92; x += R.uniform(-.08, .08); y += R.uniform(-.06, .06)
    p.stone(1.1, at(2.9, -1.3, .6) @ ry(30), col=(88, 86, 82), cuts=9); p.stone(.5, at(-3.6, -1.6, .2), col=(80, 78, 76)); p.stone(.55, at(1.2, -2.9, .2), col=(80, 78, 76)); t = p.tree(["Rock"])
    def hug(a, z, off=.13): h = t.ray_cast(V(math.cos(a) * 9, math.sin(a) * 9, z), V(-math.cos(a), -math.sin(a), 0)); return (h[0] if h[0] else V(math.cos(a), math.sin(a), z)) + V(math.cos(a), math.sin(a), 0) * off
    n = 24; pr = [max(hug(TAU * i / n, 6.4 + dz).xy.length for dz in (-.25, 0, .25)) for i in range(n)]; pr = [max(pr[i], .5 * (pr[i - 1] + pr[(i + 1) % n])) for i in range(n)]; p.rope([V(math.cos(TAU * i / n) * pr[i % n], math.sin(TAU * i / n) * pr[i % n], 6.4 + .10 * math.sin(i * 1.7)) for i in range(n + 1)], .13)
    a0, a1 = math.pi * 1.40, math.pi * 1.74; rr = lambda a: pr[int(round(a / TAU * n)) % n]; cl(p, lambda u, v: (lambda a: V(math.cos(a), math.sin(a), 0) * (rr(a) + .22 + .55 * v + .16 * math.sin(u * 8 + v * 3)) + V(0, 0, 6.55 - lerp(2.7, 3.5, abs(math.sin(u * 5.5))) * v))(lerp(a0, a1, u)), 9, 10, col=(136, 34, 30), th=.08, ragged=.35, mat="Canv")
def gatef():  # 굴 어귀의 바위(구멍을 뚫기 전)와 구멍까지의 거리(음수 = 구멍 속)
    R = random.Random(825); P = pillars(R, 36, 8, (50, 60), w=(3.6, 7), foot=0, ledge=0); F_ = pillar_field(P, W=36, back=4.0, k=.4)
    def rock(X, Y, Z): D = F_(X, Y, Z) + facets(X, Y, Z, (.13, .13, .062), 3, .8, 1.8, .6, .07); arch = np.sqrt((X / 11.8) ** 2 + ((Z - 12) / 11.5) ** 2) - 1; lip = (np.maximum.reduce([np.where(Z > 12, arch * 11.5, np.abs(X) - 11.8 - .10 * (12 - Z)), -Y - 9.6 + .05 * (Z - 10) ** 2 * (Z > 14), Y + 1])); return smin(D, lip + 1.3 * facets(X, Y, Z, (.17, .17, .12), 8, .7, 1.5, .5, .08), .5)
    def hole(X, Y, Z): q = X * (1 + .012 * Y); return np.where(Z > 8.6, (np.sqrt((q / 8.7) ** 2 + ((Z - 8.6) / 8.8) ** 2) - 1) * 8.7, np.abs(q) - 8.7 - .06 * (8.6 - Z))
    return rock, hole
@prop(825, False)
def CaveGate(p):  # 16 바위 절벽에 난 동굴 어귀(폭 36, 높이 60, 두께 12). 뚫린 데 = 폭 17, 높이 17. 앞 = -Y, 뒤판끼리 맞대면 굴이 됨
    rock, hole = gatef(); vol(p, (-18.9, -13, -1.4), (18.9, 4.6, 64), .5, lambda X, Y, Z: smax(rock(X, Y, Z), -(hole(X, Y, Z) + .75 * facets(X, Y, Z, (.2, .2, .16), 12, .7, 1.4, .4, .08)), .25), 3600, (66, 68, 74), drop=lambda m, n: m.z < -.9 or (m.y > 2.2 and n.y > .5 and not (abs(m.x) < 10 and m.z < 18.5)))
SWIRL = lambda X, Y, Z: np.arctan2(Z - 7.0, X) * 3.0 + Y * .30  # 굴 속 얼음의 휘감는 결
@prop(834, False)
def CaveIce(p):  # 자리 11 굴 어귀를 뒤덮은 얼음(12-26 밤, CaveGate 와 같은 자리에 겹쳐 놓음): 굴 속을 감싼 푸른 얼음 목 · 어귀를 두른 두툼한 얼음 테와 고드름 · 벼랑을 타고 얼어붙은 물줄기 · 발치의 눈. 「검은 바위가 여기서부터 얼음으로 바뀜」
    R = random.Random(834); rock, hole = gatef(); yf = lambda x, z: front5(rock, x, z, -13.5, 90); S = []; crown = lambda x: 8.6 + 12.6 * math.sqrt(max(0, 1 - (x / 12.9) ** 2))
    for i, x in enumerate((-17.0, -14.9, -12.7, -10.2, -7.6, -5.0, -2.2, .4, 3.2, 5.8, 8.4, 11.0, 13.4, 15.6, 17.2)):
        z1 = R.uniform(33, 57); z0 = -1.0 if abs(x) > 12 else crown(x) - 1.2; r_ = R.uniform(1.0, 1.9) * (1.25 if abs(x) > 12 else 1); n = max(4, int((z1 - z0) / 3.4)); o_ = R.uniform(0, 6); pts, rad = [], []
        for k in range(n + 1): t = k / n; z = lerp(z1, z0, t); q = x + .7 * math.sin(z * .16 + o_); pts.append((q, yf(max(-17.4, min(17.4, q)), max(1, z)) - .30 * r_, z)); rad.append(r_ * (.35 + .65 * min(1, t * 3.2)) * (.80 + .30 * abs(math.sin(k * 1.4 + o_))) * (1.45 if z0 < 0 and t > .86 else 1))
        S.append((pts, rad))
    for _ in range(16):  # 가다가 끊긴 가는 줄기
        x, z1 = R.uniform(-17, 17), R.uniform(30, 58); l = R.uniform(5, 13); r_ = R.uniform(.55, 1.0); S.append(([(x + .3 * math.sin(k + x), yf(x, z1 - l * k / 4) - .2, z1 - l * k / 4) for k in range(5)], [r_ * q for q in (.6, 1, .9, .6, .10)]))
    def f(X, Y, Z):
        h_ = hole(X, Y, Z); w = SWIRL(X, Y, Z) + .5 * np.sin(Y * .33); t = 1.25 + .42 * np.sin(w * 2.0) + .24 * np.sin(w * 4.7 + 1.3) + .75 * grain3(X, Y, Z, (.17, .17, .17), 3) + 1.5 * np.exp(-np.maximum(Z, 0) / 2.0); D = np.maximum.reduce([-(h_ + t), h_ - 1.3, -Y - 11.6, Y - 5.0])
        rim = np.sqrt(np.maximum(np.abs(h_ - .9) - 1.0, 0) ** 2 + ((Y + 11.0) / 1.35) ** 2) - 2.0 - 1.1 * grain3(X, Y, Z, (.24, .24, .20), 11); D = smin(D, rim, 1.1); D = smin(D, drips(X, Y, Z, S, .7), .9); D = D + .42 * facets(X, Y, Z, (.22, .22, .15), 6, .5, 1.3, .2, .05) + .16 * grain3(X, Y, Z, (.7, .7, .18), 4); return np.maximum(D, -(h_ + 2.7))
    vol(p, (-19.6, -17.4, -1.2), (19.6, 5.6, 60), .50, f, 4600, FICE, "Ice", drop=lambda m, n: m.z < -.6 or (m.y > 4.3 and n.y > .7)); t = p.tree(["Ice"]); up = V(0, 0, 1)
    for i in range(74):
        x, y = R.uniform(-10.4, 10.4), R.uniform(-14.4, -8.8) if i < 56 else R.uniform(-8, 4); h = t.ray_cast(V(x, y, 5.5), up)
        if h[0] and 9.5 < h[0].z < 24 and h[1].z < -.15: l = min(lerp(.7, 6.4, R.random() ** 1.35) * (1 if i < 56 else .45), h[0].z - 9.0); l > .4 and shard(p, (x, y, h[0].z + .45), (x + R.uniform(-.08, .08), y, h[0].z - l), .22 + .085 * l, 5, ICE, 0, 2)
    hangice(p, 13, 837, zr=(20, 58), W=33, D=13.5, L=(1.2, 6.0), per=(3, 6))
    for x, y, r_, h in ((-14.6, -14.2, 7.0, 3.6), (14.4, -14.0, 7.2, 3.9), (-9.6, -13.4, 4.2, 1.9), (9.9, -13.6, 4.4, 2.1), (-17.0, -10.5, 5.0, 4.6), (17.0, -10.5, 5.0, 4.4), (-8.3, -5, 3.4, 1.2), (8.4, -6.5, 3.5, 1.3), (-8.4, 2, 3.2, 1.0), (8.3, 1.5, 3.2, 1.1)): p.ground_patch(r_, h, col=SNOW, n=16, rings=4, mat="Snow", m=at(x, y, -.25))
def throat(e, c):  # 굴 속은 안에서 비치는 옥빛(E_ 그림에서 이 빛깔만 골라 빛냄), 바깥은 묵은 얼음
    c = oldice(e, c, (.15, .25, .29), (.52, .68, .72), up=.46, fr=.75, ck=.45); P, N = e["P"], e["N"]; X, Y, Z = P[:, 0], P[:, 1], P[:, 2]; q = np.where(Z > 8.6, np.sqrt((X / 8.7) ** 2 + ((Z - 8.6) / 8.8) ** 2), np.abs(X) / (8.7 + .06 * np.maximum(8.6 - Z, 0))); ax = np.where(Z > 8.6, Z - 8.6, 0); inn = -(X * N[:, 0] + ax * N[:, 2]) / (np.hypot(X, ax) + 1e-3)
    k = _pb.ss(1.10, .97, q) * _pb.ss(-.15, .30, inn) * _pb.ss(-13.4, -8.0, Y) * (e["m"] == "Ice"); w = SWIRL(X, Y, Z) + .5 * np.sin(Y * .33); r_ = np.clip(.5 + .34 * np.sin(w * 2.0 + 2.6) + .20 * np.sin(w * 4.7 + 3.9) + .5 * _n(P, .22, 3, 21), 0, 1); d = _pb.ss(-13, 3, Y); t = np.clip(.18 + .50 * d + .46 * (r_ - .35), 0, 1); return _pb.mx(c, _pb.mx(np.broadcast_to(_F([.16, .46, .53]), c.shape), np.broadcast_to(_F([.60, .95, .97]), c.shape), t), k)
def darkin(e, c): P = e["P"]; k = _pb.ss(-8.5, 1.5, P[:, 1]) * (np.abs(P[:, 0]) < 9.8) * (P[:, 2] < 18.8); return c * (1 - .80 * k)[:, None]  # 굴 안쪽은 어두움
HOLE = (0.0, -14.0, 35.0, 27.0)  # 천장 구멍(위에서 본 타원: 가운데 x, y, 반지름 둘). 시안 자리 1: 들쭉날쭉 부서진 두꺼운 바위 테 너머로 분홍빛 하늘(12-26 2차. 처음 것은 갈라진 금이라 시안과 달랐음)
SKYZ = 117.5
def holed(X, Y):  # 구멍 테두리까지의 거리(음수 = 구멍 속). 둘레가 들쭉날쭉
    cx, cy, a, b = HOLE; x, y = X - cx, Y - cy; r = np.sqrt((x / a) ** 2 + (y / b) ** 2) + 1e-4; t = np.arctan2(y / b, x / a); g = np.sqrt((x / a / a) ** 2 + (y / b / b) ** 2) + 1e-5
    return (r - 1) * r / g * (r > .2) - 20 * (r <= .2) + 2.6 * np.sin(t * 5 + .8) * np.sin(t * 2 + 2.2) + 1.5 * np.sin(t * 9 + 4.0)
def vault_z(X, Y): d = (np.abs(X / 150) ** 4 + np.abs(Y / 150) ** 4) ** .25; return 46 + 74 * np.clip(1 - d ** 2.6, 0, 1) ** .62
def vault_under(X, Y):  # 천장 밑면의 높이: 둥근 천장에서 거꾸로 매달린 바윗덩이와 금
    X, Y = np.asarray(X, _F), np.asarray(Y, _F); u = vault_z(X, Y); q = pts3(X, Y, 0 * X, (.030, .030, 1)); q = q + .35 * np.stack([_n(q, 1, 2, 1), _n(q, 1, 2, 2), 0 * q[:, 0]], 1); a, b, i, v = _w(q, 1, 1, 7); e, i = (b - a).reshape(X.shape), i.reshape(X.shape)
    hang = 5.5 * (i - .5) + 4.0 * _pb.ss(0, .10, e) + 11 * _pb.ss(.80, .95, i) * _pb.ss(.10, .5, e) + 2.0 * grain3(X, Y, 0 * X, (.09, .09, 1), 3); return u - hang * _pb.ss(150, 120, np.maximum(np.abs(X), np.abs(Y))) * _pb.ss(16, 44, holed(X, Y))
def vault(p, sg):  # 17 스타트 포인트를 덮는 바위 천장 반쪽(300 × 150, 가운데 높이 120, 둘레 46). 가운데 구멍 둘레는 CeilRim 이 가림. 좌표 = 게임 바닥에서 잰 그대로
    def f(X, Y, Z): under = vault_under(X, Y); return np.maximum.reduce([under - Z, Z - under - 16, 13 - holed(X, Y), -sg * Y - 1.2])
    top = lambda m: m.z > float(vault_under([[m.x]], [[m.y]])[0, 0]) + 9  # 위 껍질만 뺌(12-26: 위를 보는 면을 모두 뺐더니 밑면 군데군데에 구멍이 나 붉은 하늘이 비쳤음)
    vol(p, (-152, -152 if sg < 0 else -4, 30), (152, 4 if sg < 0 else 152, 142), 2.6, f, 3400, (70, 64, 66), drop=lambda m, n: abs(n.y) > .85 and abs(m.y) < 2.2 or abs(m.x) > 149.5 or abs(m.y) > 149.5 or top(m))
def dimrock(c, m=.135): return c * np.minimum(1, m / (c.mean(1) + 1e-3))[:, None]  # 천장은 아래를 보는 면이라 다 어두움: 옆으로 선 조각이 위에서 빛을 받은 것처럼 허옇게 떠 보이지 않게 누름
def redfall(e, c): c = dimrock(c); P = e["P"]; d = holed(P[:, 0], P[:, 1]) - 26; k = np.exp(-np.maximum(d, 0) / 11) * (.55 + .8 * _n(P, .06, 3, 4)); return np.clip(c * (1 - .25 * k)[:, None] + _F([.17, .034, .030]) * np.clip(k, 0, 1)[:, None], 0, 1)
@prop(826, False)
def CeilVaultA(p): vault(p, -1)
@prop(827, False)
def CeilVaultB(p): vault(p, 1)
def rimblocks():  # 구멍을 두른 바위: 안쪽은 넓적한 벼랑이 이어 붙은 벽(세로로 갈라진 결), 윗단은 하늘을 등지고 들쭉날쭉, 밑단은 자잘하게 부서짐. 바깥 겹은 천장에 묻힘
    R = random.Random(826); cx, cy, a, b = HOLE; L = []
    for off, n, w, dep, bot, top, lean, gap, jt, yj in ((3.8, 20, (4.0, 8.0), (2.8, 3.8), (102.5, 106.5), (132, 133), 9, 0, 1.7, 13), (2.6, 26, (1.4, 3.0), (1.6, 2.6), (101.5, 108), (110, 133), 9, .34, 1.2, 20), (10.8, 18, (6, 9), (4.2, 5.2), (105.5, 109.5), (132, 133), 11, 0, 1, 7), (19.5, 17, (6.5, 10), (4.8, 6.0), (109, 113), (132, 133), 14, .04, 1, 7), (28.5, 17, (7, 11), (5, 6.6), (112, 116), (132, 133), 16, .1, 1, 7)):
        t = R.uniform(0, 1)
        for i in range(n):
            f = TAU * (i + t + R.uniform(-.25, .25)) / n; x, y = math.cos(f), math.sin(f); nx, ny = x / a, y / b; k = math.hypot(nx, ny); nx, ny = nx / k, ny / k; o = off + R.uniform(-jt, jt)
            if R.random() < gap: continue
            px, py = cx + a * x + nx * o, cy + b * y + ny * o; z0, z1 = R.uniform(*bot), R.uniform(*top); hw, hd = R.uniform(*w), R.uniform(*dep); yaw = math.degrees(math.atan2(ny, nx)) - 90 + R.uniform(-yj, yj); zc = (z0 + z1) / 2; k = (129 - zc) * math.tan(math.radians(lean)) * .55
            L.append(((px + nx * k, py + ny * k, zc), (hw, hd, (z1 - z0) / 2), rz(yaw) @ rx(-lean * R.uniform(.35, 1.4)) @ ry(R.uniform(-6, 6)), R.uniform(.3, .6), R.uniform(1.62, 1.86), -R.uniform(.0, .10)))
    return L + [((.6, 18.2, 119), (3.6, 3.4, 14.2), rz(6) @ rx(7), .5, 1.7, 0)]  # 가까운 쪽 테의 빈틈 하나를 메움(네모난 홈으로 보였음)
def ceilrim(p, sg):  # 1 천장 구멍의 테(지름 128 × 112, 밑 102 ~ 위 130). 왼쪽 · 오른쪽 반쪽(가운데 1.2 씩 겹침)
    F_ = blocks5(rimblocks(), .25)
    def f(X, Y, Z):
        hd = holed(X, Y); core = np.maximum.reduce([4.9 - hd - .10 * (129 - Z), hd - 36, 105.4 + .33 * hd - Z, Z - 132]); D = np.minimum(F_(X, Y, Z), core)
        D = D + 1.25 * facets(X, Y, Z, (.150, .150, .024), 8, .9, 1.9, .7, .05) + .40 * facets(X, Y, Z, (.36, .36, .10), 3, .4, 1.1, .4, .05, seed=15) + .6 * grain3(X, Y, Z, (.42, .42, .05), 5); return np.maximum(D, -sg * X - 1.2)
    vol(p, (-3.0 if sg > 0 else -72, -80, 95), (72 if sg > 0 else 3.0, 52, 124), .62, f, 4800, (118, 92, 90), drop=lambda m, n: m.z > 119 or n.z > .5 and m.z > 110 or sg * m.x < -.9)
def skyrays(P, N, k=12):  # 하늘판에서 받는 빛(0~1): 판 위의 점 열둘에서 오는 빛을 더함
    cx, cy, a, b = HOLE; E = np.zeros(len(P), _F)
    for i in range(k):
        r, t = math.sqrt((i + .5) / k), i * 2.39996; S = _F([cx + a * r * math.cos(t), cy + b * r * math.sin(t), SKYZ + 1.5]); d = S - P; r2 = (d * d).sum(1) + 4; l = d / np.sqrt(r2)[:, None]; E += np.maximum((N * l).sum(1) * .86 + .14, 0) * np.maximum(l[:, 2], 0) / r2
    return E * a * b / k
def rimlight(e, c):  # 구멍으로 쏟아지는 빛이 테의 안쪽 벽을 타고 내려옴: 위는 붉게 밝고 밑으로 갈수록 검붉음(시안 색 180·56·48 → 207·65·57). 빛이 안 닿는 밑면은 천장과 같은 바위색
    P, N = e["P"], e["N"]; E = skyrays(P, N); hd = holed(P[:, 0], P[:, 1]); g = c.mean(1, keepdims=True); q = np.clip(c / .42, .35, 1.7); st = 1 + .34 * _n(P * _F([.55, .55, .05]), 1, 3, 12); q_ = _F([HOLE[0], HOLE[1], 0]) - P * _F([1, 1, 0]); inw = np.clip((N * q_).sum(1) / (np.linalg.norm(q_, axis=1) + 1e-3), 0, 1); li = np.clip(1.30 * E ** .8 + .62 * np.exp(-np.maximum(SKYZ - P[:, 2], 0) / 5.5) * _pb.ss(9, 2, hd) * inw ** .5, 0, 1.0) * st; col = _pb.mx(_F([.50, .125, .105]) + 0 * c, _F([.80, .245, .215]) + 0 * c, _pb.ss(.20, 1.0, li)); under = np.exp(-np.maximum(hd - 3, 0) / 8) * _pb.ss(.2, -.7, N[:, 2]); return np.clip((q ** .8) * col * li[:, None] + _F([.085, .020, .018]) * under[:, None] + dimrock(c * .62) * _F([1.0, .90, .90]), 0, 1)
@prop(831, False)
def CeilRimA(p): ceilrim(p, -1)
@prop(832, False)
def CeilRimB(p): ceilrim(p, 1)
def sky5(e, c):  # 구멍 너머 하늘: 분홍빛 구름이 엷게 흐름(시안 색 247·117·108)
    q = e["P"]; w = np.stack([_n(q, .05, 3, 1), _n(q, .05, 3, 2), 0 * q[:, 0]], 1); a = _n(q + 9 * w, .045, 4, 4); b = _n(q + 16 * w, .12, 3, 6); cx, cy, ra, rb = HOLE; r = np.sqrt(((q[:, 0] - cx) / ra) ** 2 + ((q[:, 1] - cy) / rb) ** 2); v = np.clip(.62 + .75 * a + .30 * b - .22 * r, 0, 1); return _pb.mx(_F([.86, .30, .27]) + 0 * c, _F([1.0, .53, .49]) + 0 * c, v ** 1.1)
MATS.update(Sky5=.2)
@prop(833, False)
def CeilSky(p):  # 1 구멍 너머로 비치는 하늘(판 한 장, 아래를 봄)
    cx, cy, a, b = HOLE; vs = [V(cx, cy, SKYZ)] + [V(cx + (a + 12) * k * math.cos(TAU * i / 32), cy + (b + 12) * k * math.sin(TAU * i / 32), SKYZ) for k in (.5, 1) for i in range(32)]; fs = [[0, 1 + (i + 1) % 32, 1 + i] for i in range(32)] + [[1 + i, 1 + (i + 1) % 32, 33 + (i + 1) % 32, 33 + i] for i in range(32)]; p.raw("Sky5", vs, fs, [(255, 255, 255)] * len(fs))
@prop(829)
def RopeRail(p):  # 18 벼랑 끝 밧줄 난간(반지름 63.5 둘레의 1/16). 기둥 셋 · 다음 조각의 첫 기둥까지 밧줄. 가운데 = +Y 쪽
    A_ = lambda k: (lambda a: V(63.5 * math.sin(a), 63.5 - 63.5 * math.cos(a), 0))(math.pi / 16 * (2 * k - 1)); R = random.Random(9)
    for i in range(3): c = A_(i / 3 + .001); post(p, c + V(0, 0, -.8), c + V(R.uniform(-.12, .12), R.uniform(-.1, .1), 4.6 + R.uniform(-.25, .25)), .72, .68, (110, 92, 66)); lash(p, c + V(0, 0, 3.7), .52, V(0, 0, 1), .13, 3); p.rope([(c + V(0, 0, 3.7)).lerp(A_((i + 1) / 3 + .001) + V(0, 0, 3.7), t / 10) - V(0, 0, 1.0 * math.sin(math.pi * t / 10)) for t in range(11)], .16)
BASE = dict(size=1024, dirt=.25, wear=1.0, wearw=1.6)
LOOK5.update(CaveIce=dict(FROSTS, see=0, hook=throat))
LOOK5.update(StoneSlideA=dict(BASE, no=14, fit=.6, gain=.90, streak=0, hook=chutepaint), StoneSlideB=dict(BASE, no=14, fit=.6, gain=.90, streak=0, hook=chutepaint), RagCairn=dict(CAMP, no=15, fit=.6), CaveGate=dict(BASE, no=16, far=(22, 52, .5), hook=darkin), CeilVaultA=dict(BASE, see=17, fit=0, light=.72, wear=.6, wearw=4, dirt=0, streak=0, ao=.6, cull=False, hook=redfall), CeilVaultB=dict(BASE, see=17, fit=0, light=.72, wear=.6, wearw=4, dirt=0, streak=0, ao=.6, cull=False, hook=redfall), CeilRimA=dict(BASE, see=17, fit=0, light=1.0, wear=.7, wearw=2.6, dirt=0, streak=.12, ao=.9, clay=28, hook=rimlight), CeilRimB=dict(BASE, see=17, fit=0, light=1.0, wear=.7, wearw=2.6, dirt=0, streak=.12, ao=.9, clay=28, hook=rimlight), CeilSky=dict(see=17, fit=0, size=512, ao=0, dirt=0, streak=0, wear=0, light=1.0, brush=1, cull=False, hook=sky5), RopeRail=dict(CAMP, no=18, fit=0))

# ════════ 불의 거울 너머: 잿빛산맥(61~66) ════════
def ashneedle(p, seed, PK, H, h=.95, tris=3500):  # 61 하늘로 솟은 재빛 첨봉: 각진 바윗덩이가 어긋나며 켜켜이 쌓이다가 끝은 비스듬히 갈라진 칼날 몇 장으로 뾰족해짐, 밑으로 갈수록 버팀돌이 덧붙음. PK = [(x, y, 높이, 밑 반지름)] (12-26 2차: 처음 것은 세로 골이 진 고깔 같았음 · 12-26 밤 3차: 꼭대기가 굴뚝처럼 판판하게 잘려 보여 끝을 다시 빚음)
    R = random.Random(seed); o = seed * 1.9; R0 = max(math.hypot(x, y) + r_ for x, y, _, r_ in PK) + 6; L = []
    for i, (x, y, tp, r_) in enumerate(PK):
        z = -4.0; bod = tp * .66; rr = lambda t: r_ * (.05 + .95 * max(0, 1 - t) ** 1.10); w_ = lambda z: 1.4 * math.sin(z * .05 + i)
        while z < bod - 1:
            t = max(0, z / tp); r = rr(t); l = min(tp * R.uniform(.20, .30), bod - z + tp * .10); w = w_(z); sl = math.degrees(math.atan2(r_, tp)); k0 = (rr(min(1, (z + l) / tp)) / r) ** .5; tap = min(.5, (1 - k0) / (1 + k0) + .10); end = z + l * .8 >= bod - 1; tap = .80 if end else tap; l_ = l * 1.7 if end else l; kk = (1.02 if end else 1.14) / (1 + tap)  # 밑변이 아래 덩이 밖으로 치마처럼 퍼지지 않게
            L.append(((x + w + R.uniform(-.10, .10) * r, y + R.uniform(-.10, .10) * r, z + l_ * .52), (r * R.uniform(.62, .74) * kk, r * R.uniform(.62, .74) * kk, l_ * .62), rz(R.uniform(0, 90)) @ rx(R.uniform(-3, 3)) @ ry(R.uniform(-3, 3)), .10 * r + .2, R.uniform(1.42, 1.62), tap))
            for _ in range(4 if t < .5 else 3): a = R.uniform(0, TAU); k = R.uniform(.30, .44) * r; L.append(((x + w + math.cos(a) * r * .62, y + math.sin(a) * r * .62, z + l * R.uniform(.1, .5)), (k, k * R.uniform(.8, 1.1), l * R.uniform(.70, 1.15)), rz(math.degrees(a)) @ ry(-sl * R.uniform(.9, 1.4)), .10 * r + .1, R.uniform(1.4, 1.6), R.uniform(.45, .78)))
            z += l * .8
        for j, (k1, k0, wd, off) in enumerate(((1.0, .58, .36, .08), (.92, .52, .27, .32), (.84, .48, .23, .44), (.74, .42, .21, .50), (.97, .74, .24, .22))):  # 끝을 이루는 칼날 다섯 장: 저마다 높이와 기울기가 달라 끌로 쪼갠 듯 갈라짐
            hi, lo = tp * k1 * R.uniform(.98, 1.0), tp * k0; r = rr(lo / tp); a = j * 2.4 + i + R.uniform(-.3, .3); q = r * off; l = (hi - lo) / 2
            L.append(((x + w_(hi) + math.cos(a) * q * .7, y + math.sin(a) * q * .7, (hi + lo) / 2), (r * wd, r * wd * R.uniform(.62, .8), l), rz(math.degrees(a) + 90 * (j % 2)) @ ry(-math.degrees(math.atan2(q * .6, l * 2))) @ rx(R.uniform(-3, 3)), .12, 1.55, R.uniform(.70, .82)))
    F_ = blocks5(L, .35); vol(p, (-R0, -R0, -3), (R0, R0, H + 5), h, lambda X, Y, Z: F_(X, Y, Z) + 2.5 * facets(X, Y, Z, (.075, .075, .024), o, .9, 1.9, .5, .05, .6) * (.18 + .82 * _pb.ss(H * .98, H * .55, Z)) + .75 * facets(X, Y, Z, (.18, .18, .065), o + 4, .4, 1.3, .2, .05, seed=15) * (.5 + .5 * _pb.ss(H * 1.02, H * .8, Z)), tris, ASHC_L, zcut=-1.2)
@prop(861, False)
def AshNeedleA(p): ashneedle(p, 861, [(0, 0, 102, 20), (-13, -4, 52, 11), (12, 5, 45, 11), (4, -13, 33, 9), (-6, 12, 38, 10)], 102)  # 61 잿빛산맥의 첨봉(둘레 50, 높이 100)
@prop(862, False)
def AshNeedleB(p): ashneedle(p, 862, [(-7, 0, 76, 16), (11, 2, 60, 14), (-20, -3, 32, 9), (3, -13, 28, 10), (21, -5, 24, 8), (2, 13, 34, 11)], 76)  # 61 봉우리가 둘인 낮은 것(둘레 56, 높이 76)
def dune5(p, z, rx_, ry_, n=40, m=11, col=(168, 162, 153), sink=1.1):  # 둥근 재 언덕: z(x, y) = 높이, 가장자리는 땅속으로
    q = [V(0, 0, z(0, 0))] + [V(x, y, z(x, y) * (1 - .0 * k) - sink * float(_pb.ss(.72, 1.0, np.array(k))) - .02) for k in [((j + 1) / m) ** .9 for j in range(m)] for x, y in [(math.cos(TAU * i / n) * rx_ * k * (1 + .06 * math.sin(i * 1.3) * k), math.sin(TAU * i / n) * ry_ * k * (1 + .06 * math.cos(i * 1.7) * k)) for i in range(n)]]; p.raw("Ash", q, [[0, 1 + i, 1 + (i + 1) % n] for i in range(n)] + [[1 + j * n + i, 1 + (j + 1) * n + i, 1 + (j + 1) * n + (i + 1) % n, 1 + j * n + (i + 1) % n] for j in range(m - 1) for i in range(n)], [col] * (n * m), True)
@prop(863, False)
def AshDrift(p):  # 62 바람에 쌓인 재 언덕(폭 48, 깊이 34, 높이 9): 에스 자로 굽은 칼날 등마루, 앞은 우묵하게 그늘지고 뒤는 길게 흐름. 앞자락에 낮은 초승달 하나 더
    cr = lambda x: 3.4 * math.sin(x * .13 + .4) + .5; hr = lambda x, c, w, h: h * math.exp(-abs((x - c) / w) ** 2.4); sd = lambda t, a, b: math.exp(-(-t / a) ** 1.6) if t < 0 else math.exp(-(t / b) ** 1.3)
    dune5(p, lambda x, y: max(hr(x, -1, 17, 9.4) * sd(y - cr(x), 4.4, 10.5), hr(x, 5, 11, 4.8) * sd(y - cr(x * .9 + 9) + 9.0, 2.6, 6.5)) + .06 * math.sin(y * 1.5 + 1.6 * math.sin(x * .2)), 24, 17, 72, 28, col=(172, 181, 188))  # 바닥의 재와 같은 빛깔로(12-26 밤: 혼자 모래빛이라 떠 보였음)
def gnarl5(p, seed, H, r0, col, lean=(0, 0), nl=7, nroot=8, sp=1.0, twigs=2, z0=.40):  # 비틀린 죽은 나무: 굵은 줄기가 꼬여 오르고, 가지는 옆으로 뻗다 위로 휘며 마디마다 꺾임
    R = random.Random(seed); T_ = [V(lean[0] * H * t + .55 * r0 * math.sin(t * 5 + seed), lean[1] * H * t + .45 * r0 * math.sin(t * 4 + seed * 2), lerp(-.5, H * .56, t)) for t in [i / 7 for i in range(8)]]; rt = [r0 * q for q in (1.45, 1.08, .92, .86, .84, .80, .72, .52)]
    for k in range(3): o = TAU * k / 3; bark(p, [q + V(math.cos(o + i * .42), math.sin(o + i * .42), 0) * rt[i] * .44 for i, q in enumerate(T_)], [w * .74 for w in rt], 8, tint(col, R.uniform(.92, 1.08)), knot=.17, twist=.24, caps=False)
    def arm(a, d, L_, r_, k):
        pts, rad = [Vector(a)], [r_]; n = 6 if k else 4; d = Vector(d).normalized()
        for i in range(1, n + 1): t = i / n; d = (d + V(R.uniform(-.46, .46), R.uniform(-.46, .46), R.uniform(-.10, .20) + .34 * t)).normalized(); pts.append(pts[-1] + d * L_ / n * R.uniform(.8, 1.2)); rad.append(r_ * lerp(1, .13 if not k else .20, t ** .8))
        bark(p, pts, rad, 7 if k > 1 else 5 if k else 4, tint(col, R.uniform(.9, 1.1)), knot=.15 if k else .05, caps=not k)
        if k:
            for i in ((2, 3, 4, 5) if k > 1 else (2, 4))[:4 if k > 1 else 2]:
                b = (pts[min(n, i + 1)] - pts[i - 1]).normalized(); q = b.cross(V(R.uniform(-1, 1), R.uniform(-1, 1), R.uniform(-1, 1))).normalized(); arm(pts[i] - b * rad[i] * .2, (b * .55 + q * .9 + V(0, 0, .25)).normalized(), L_ * R.uniform(.34, .52), rad[i] * R.uniform(.58, .76), k - 1)
    for i in range(nl):
        t = lerp(z0, .98, i / (nl - 1)); j = t * 7; q = T_[int(j)].lerp(T_[min(7, int(j) + 1)], j % 1); a = i * 2.399 + R.uniform(-.3, .3) + seed; d = V(math.cos(a) * sp, math.sin(a) * sp, lerp(.15, 1.3, (i / (nl - 1)) ** 1.4)); arm(q, d, H * lerp(.40, .46, R.random()) * lerp(1.0, .92, t), r0 * lerp(.44, .50, t), twigs)
    for i in range(nroot):
        a = TAU * i / nroot + R.uniform(-.25, .25); d = V(math.cos(a), math.sin(a), 0); s_ = V(-d.y, d.x, 0); L_ = r0 * R.uniform(2.6, 4.2); w = [R.uniform(-.5, .5) for _ in range(3)]; bark(p, [T_[0] + d * r0 * .5 + V(0, 0, r0 * 1.7), d * r0 * 1.25 + V(0, 0, r0 * .75), d * (r0 * 1.3 + L_ * .35) + s_ * w[0] * r0 + V(0, 0, r0 * .30), d * (r0 * 1.3 + L_ * .7) + s_ * (w[0] + w[1]) * r0 + V(0, 0, r0 * .16), d * (r0 * 1.3 + L_) + s_ * (w[0] + w[1] + w[2]) * r0 * 1.2 + V(0, 0, -.35)], [r0 * .62, r0 * .50, r0 * .36, r0 * .23, r0 * .05], 6, tint(col, R.uniform(.9, 1.08)), knot=.14)
VEIN = {}  # 이름 → 꼬인 가닥 사이 골을 따라간 길(불씨가 비치는 자리)
def oak5(p, seed, H, r0, col, n=7, twist=1.5, lean=(0, 0), fork=.36, spread=1.0, tris=2600, root=1.0, up=1.0, twigs=3, h=.42, fat=1.0, reach=1.0, tip=.085, thick=1.0, vein=None):  # 뒤틀린 고목: 뿌리 → 줄기 → 굵은 가지가 한 가닥으로 이어져 서로 꼬이며 오르고, 가지는 밖으로 처졌다 위로 휘어 갈고리처럼 끝남
    R = random.Random(seed); sw = R.uniform(0, 6); axis = lambda z: V(lean[0] * z + .50 * r0 * math.sin(z / H * 7 + sw), lean[1] * z + .42 * r0 * math.sin(z / H * 6 + sw * 2), z); S = []; dr = lambda a: V(math.cos(a), math.sin(a), 0)
    for i in range(n):
        a = TAU * i / n + R.uniform(-.22, .22); L_ = r0 * R.uniform(2.4, 4.0) * root; w = R.uniform(-.55, .55); zf = H * fork * R.uniform(.72, 1.30); pts, rad = [], []
        for t, z, q in ((1.0, -.7, .05), (.84, (.30 if i % 2 else .06) * r0, .15), (.64, (.42 if i % 2 else .20) * r0, .25), (.42, .34 * r0, .33), (.20, .74 * r0, .41)): pts.append(dr(a + w * t + .20 * math.sin(t * 7 + i)) * (r0 * .92 + L_ * t) + V(0, 0, z)); rad.append(r0 * q * fat)
        for u in (0, .2, .4, .6, .8, 1): z = lerp(r0 * 1.35, zf, u); pts.append(axis(z) + dr(a + twist * u) * r0 * lerp(.80, .60, u) * (1 + .12 * math.sin(u * 5 + i * 2.1))); rad.append(r0 * lerp(.40, .36, u) * fat * (1 + .14 * math.sin(u * 7 + i * 1.7)))
        b = a + twist + R.uniform(-.25, .25); d = (dr(b) * 1.0 * spread + V(0, 0, .55)).normalized(); Lb = (H - zf) * R.uniform(1.02, 1.36) * reach; q = pts[-1]; sd = R.choice((-1, 1)); m = 9; B = []
        for k in range(1, m + 1): t = k / m; d = (d + V(0, 0, (-.16 if t < .30 else .34 * up)) + V(-d.y, d.x, 0) * sd * .42 * math.sin(t * 6.4 + i) + V(R.uniform(-.13, .13), R.uniform(-.13, .13), R.uniform(-.08, .08))).normalized(); q = q + d * Lb / m; pts.append(q); rad.append(r0 * fat * lerp(.37, tip, t ** .72)); B.append((q, Vector(d), rad[-1]))
        S.append((pts, rad, B, Lb))
    if vein: VEIN[vein] = [([tuple((S[i][0][j] + S[(i + 1) % n][0][j]) / 2) for j in range(3, 11)], r0) for i in range(n)] + [([tuple(q) for q in S[i][0][10:17]], -r0) for i in range(n)]
    lo = [min(q[k] for s_ in S for q in s_[0]) - 1.2 for k in range(3)]; hi = [max(q[k] for s_ in S for q in s_[0]) + 1.2 for k in range(3)]; o = seed * 2.3; lo[2] = -1.2; cut = 11  # 굵은 데까지만 덩이로, 가는 가지는 관으로
    def f(X, Y, Z):
        D = None
        for pts, rad, B, L_ in S: q = pathsdf(X, Y, Z, [tuple(v) for v in pts[:cut + 7]], rad[:cut + 7]); D = q if D is None else smin(D, q, .05 * r0)
        ax = pathsdf(X, Y, Z, [tuple(axis(z)) for z in (0, H * fork * .5, H * fork * .98)], [r0 * .56, r0 * .46, r0 * .26]); D = smin(D, ax, .10 * r0); return D + .36 * min(1, r0 / 2.6) * facets(X, Y, Z, (.62, .62, .12), o, .7, 1.9, .5, .07) + .05 * grain3(X, Y, Z, (1.5, 1.5, .30), o)
    vol(p, lo, hi, h, f, tris, col, "Wood", zcut=-.9)
    def arm(a, d, L_, r_, k):
        pts, rad = [Vector(a)], [r_]; m = 6 if k else 4; d = Vector(d).normalized(); sd = R.choice((-1, 1)); c = R.uniform(0, 6)
        for i in range(1, m + 1): t = i / m; d = (d + V(-d.y, d.x, 0) * sd * .55 * math.sin(t * 5 + c) + V(R.uniform(-.2, .2), R.uniform(-.2, .2), .30 * up)).normalized(); pts.append(pts[-1] + d * L_ / m * R.uniform(.85, 1.15)); rad.append(max(.06, r_ * lerp(1, .16, t ** .80)))
        bark(p, pts, rad, 6 if k > 1 else 5 if k else 4, tint(col, R.uniform(.9, 1.1)), knot=.12 if k else .04, caps=not k)
        if k:
            for i in ((2, 3, 4) if k > 1 else (1, 3)): b = (pts[i + 1] - pts[i - 1]).normalized(); q = b.cross(V(R.uniform(-1, 1), R.uniform(-1, 1), R.uniform(-.4, 1))).normalized(); arm(pts[i] - b * rad[i] * .2, (b * .7 + q * .85 + V(0, 0, .25)).normalized(), L_ * R.uniform(.38, .56), rad[i] * R.uniform(.62, .8), k - 1)
    for pts, rad, B, L_ in S:
        e_ = pts[-1] + (pts[-1] - pts[-2]) * .9 + V(0, 0, .2); bark(p, pts[cut + 4:] + [e_], [q * 1.02 for q in rad[cut + 4:]] + [.02 * r0], 6, col, knot=.12, caps=False)
        for j, k in ((2, 1), (4, 1), (6, 1), (7, 0))[:twigs + 1]: q, d, r_ = B[j]; t = d.cross(V(R.uniform(-1, 1), R.uniform(-1, 1), R.uniform(-.2, 1))).normalized(); arm(q - d * r_ * .3, (d * .55 + t * .9 + V(0, 0, .22 * up)).normalized(), L_ * R.uniform(.26, .40), min(r_ * .97, r_ * R.uniform(.62, .82) * thick), min(k, twigs - 1))
@prop(864)
def AshTree(p): oak5(p, 13, 27, 2.0, (78, 74, 73), n=6, twist=1.9, fork=.42, spread=.86, tris=2500, root=1.05, h=.30, fat=1.05, reach=.80, tip=.12, thick=1.2)  # 63 잿더미에 선 죽은 나무(높이 27)
def leehook(e, c):  # 등마루가 또렷하게: 바람 받는 쪽은 밝고 너머는 그늘
    N = e["N"]; q = N[:, 0] * -.42 + N[:, 1] * .52 + N[:, 2] * .74; return c * (.52 + .52 * _pb.ss(.18, .90, q))[:, None]
def ashtop(e, c):  # 위를 보는 데마다 재가 얹힘
    P, N = e["P"], e["N"]; n = _n(P, .9, 3, 5); m = _pb.ss(.10, .50, N[:, 2] + .45 * n) * (e["m"] != "Ash"); return _pb.mx(c, _F([.68, .66, .63]) * (.86 + .20 * n)[:, None], m * .92)
@prop(865)
def AshArch(p):  # 65 켜켜이 쌓인 판돌 아치(폭 42, 높이 37, 지나는 틈 = 폭 15 높이 25)
    R = random.Random(865)
    for s_ in (-1, 1):
        z = -1.0; i = 0
        while z < 25.5: h = R.uniform(1.9, 3.1); t = z / 26; w = lerp(13.5, 9.6, t) * R.uniform(.86, 1.12); x = s_ * (lerp(15.2, 12.4, t) + R.uniform(-.7, .7)); p.chunk((w, lerp(10, 7.6, t) * R.uniform(.86, 1.1), h * 1.04), at(x, R.uniform(-.5, .5), z + h / 2) @ rz(R.uniform(-9, 9)) @ ry(R.uniform(-3, 3)), cuts=11, depth=(.03, .15), bevel=.10, jit=.06, rough=0, base=False, col=tint(ASHC, R.uniform(.9, 1.12))); z += h; i += 1
    for w, d, h, x, z_, t in ((31, 8.6, 3.0, -.6, 27.0, 1.5), (34, 9.2, 2.6, .6, 29.7, -2), (30, 8.4, 2.8, -1.0, 32.2, 2.5), (21, 7.6, 2.4, 2.0, 34.6, -1), (13, 6.6, 1.8, -2.2, 36.6, 3)): p.chunk((w, d, h * 1.05), at(x, 0, z_) @ rz(t) @ ry(t * .5), cuts=12, depth=(.02, .10), bevel=.12, jit=.07, rough=0, base=False, col=tint(ASHC, R.uniform(.94, 1.12)))
    [boulder5(p, R, (x, y, .5), (R.uniform(1.2, 2.4), R.uniform(1.0, 2.0), R.uniform(.7, 1.4)), 13, 3, tint(ASHC, R.uniform(.9, 1.08)), bevel=.05) for x, y in ((-20.6, -4.6), (-9.0, -5.6), (9.4, -5.4), (20.4, -4.0), (-21, 4), (21, 4.4), (15, -6.6))]
def cart5(p, M, col=(104, 84, 64), wheel=(1, 1), sack=0):  # 두 바퀴 손수레 하나(손잡이 = -X)를 M 자리에
    for y in (-2.5, 2.5): post(p, M @ V(-7.4, y * .82, 1.3), M @ V(4.6, y, 3.0), .5, .45, col)
    [plank(p, V(x, -2.5, 3.0 + x * .14), V(x, 2.5, 3.0 + x * .14), 1.05, .28, tint(col, 1.05), M) for x in (-3.6, -2.5, -1.4, .8, 1.9, 4.0)]; [board(p, V(-3.9, y, z + .1 - .5), V(lerp(2.2, 4.4, i % 2), y, z + 1.0 - .5), .95, .28, tint(col, 1.0), M) for i, (y, z) in enumerate(((-2.75, 3.4), (-2.75, 4.5), (2.75, 3.4), (2.75, 4.5)))]; [post(p, M @ V(x, y * 1.08, 2.6 + x * .14), M @ V(x, y * 1.12, 5.7 + x * .14), .36, .36, tint(col, .9)) for x in (-3.6, 0, 4.0) for y in (-2.7, 2.7)]
    for y, on in ((-3.6, wheel[0]), (3.6, wheel[1])):
        if not on: continue
        W_ = M @ at(1.2, y, 2.55) @ rx(90); p.tube([W_ @ V(math.cos(TAU * i / 20) * 2.4, math.sin(TAU * i / 20) * 2.4, 0) for i in range(21)], .30, sides=6, col=tint(col, .92), mat="Wood"); p.tube([W_ @ V(math.cos(TAU * i / 20) * 2.68, math.sin(TAU * i / 20) * 2.68, 0) for i in range(21)], .13, sides=4, col=(98, 84, 78), mat="Iron"); [post(p, W_ @ V(math.cos(TAU * i / 8) * .4, math.sin(TAU * i / 8) * .4, 0), W_ @ V(math.cos(TAU * i / 8) * 2.25, math.sin(TAU * i / 8) * 2.25, 0), .28, .26, tint(col, .95)) for i in range(8) if i != 3]; p.lathe([(.05, -.5), (.6, -.45), (.62, .45), (.05, .5)], W_, n=10, col=tint(col, .9), mat="Wood")
@prop(866)
def AshCart(p):  # 66 재에 반쯤 묻힌 부서진 수레(폭 20)
    cart5(p, at(.6, .6, -.5) @ rz(18) @ ry(-13) @ rx(9), (128, 106, 84), (1, 0)); g = lambda x, y, a, b, c, d: math.exp(-((x - a) / c) ** 2 - ((y - b) / d) ** 2); dune5(p, lambda x, y: 2.6 * g(x, y, 3.4, 1.0, 4.4, 3.4) + 1.7 * g(x, y, -5.0, -1.6, 3.6, 2.6) + 1.0 * g(x, y, -1, -4.6, 5, 2.0) + .14 * noise.noise(V(x * .5, y * .8, 2)), 10.6, 8.2, 34, 10)
ASHL = dict(BIG, no=61, see=61, sat=.75, cool=.04, lamp=(.66, 1.20), streak=.12, dirt=.12, dirtc=(120, 114, 108), gain=1.0)
def ashpath(p, seed, L_=30.0, W=17.0):  # 자리 14 재에 묻힌 돌길 한 토막(폭 17, 길이 30 = Y): 네모난 큰 판돌이 바투 놓이고 군데군데 갈라짐, 바깥 돌은 재에 묻혀 들쭉날쭉. 밟는 면 = z .25 안팎
    R = random.Random(seed); y = -L_ / 2
    while y < L_ / 2 - .4:
        d = R.uniform(4.0, 6.2); d = L_ / 2 - y if L_ / 2 - y - d < 2.6 else d; w = W / 2 + R.uniform(-1.8, 1.0); x = -w + R.uniform(-.9, .9); first = True
        while x < w - 1.4:
            q = R.uniform(4.0, 7.8); q = w - x if w - x - q < 2.4 else q; last = x + q > w - .1
            if not ((first or last) and R.random() < .16):
                lay = [(x + q / 2, q)] if R.random() < .74 or q < 5 else [(x + q * .27, q * .54), (x + q * .77, q * .46)]
                for cx, ww in lay: p.chunk((ww - R.uniform(.08, .20), d - R.uniform(.08, .20), 1.0), at(cx, y + d / 2, -.26 + R.uniform(-.07, .09) - (.16 if first or last else 0)) @ rz(R.uniform(-1.6, 1.6)) @ rx(R.uniform(-1.2, 1.2)) @ ry(R.uniform(-1.2, 1.2)), cuts=5, depth=(.0, .055), bevel=.055, jit=.03, base=False, col=tint((98, 101, 106), R.uniform(.82, 1.16)))
            x += q; first = False
        y += d
    for _ in range(9): p.stone(R.uniform(.22, .5), at(R.choice((-1, 1)) * R.uniform(7.6, 10.4), R.uniform(-L_ / 2, L_ / 2), .05), col=(98, 100, 104), cuts=6)
def pathhook(e, c):  # 판돌 둘레와 틈에 재가 엷게 내려앉음
    P, N = e["P"], e["N"]; n = _n(P, .22, 4, 3) + .4 * _n(P, 1.1, 2, 5); k = np.clip(_pb.ss(.05, .55, n) * .55 + _pb.ss(6.4, 9.4, np.abs(P[:, 0])) * .6, 0, .85) * _pb.ss(.4, .8, N[:, 2]); d1, d2, _, _ = _w(P * _F([.16, .16, .02]) + .22 * np.stack([_n(P, .5, 2, q) for q in (1, 2, 3)], 1), 1, 1, 12); c = c * (1 - .45 * _pb.ss(.030, .008, d2 - d1) * _pb.ss(-.1, .15, _n(P, .12, 2, 9)))[:, None]; return _pb.mx(c, _F([.62, .64, .665]) + 0 * c, k * .8)
@prop(871 - 1, False)
def AshPathA(p): ashpath(p, 870)
@prop(869, False)
def AshPathB(p): ashpath(p, 869)
LOOK5.update(AshPathA=dict(size=1024, fit=0, dirt=0, streak=0, ao=.8, wear=.9, wearw=1.2, hook=pathhook), AshPathB=dict(size=1024, fit=0, dirt=0, streak=0, ao=.8, wear=.9, wearw=1.2, hook=pathhook))
LOOK5.update(AshNeedleA=dict(ASHL, far=(24, 80, .4)), AshNeedleB=dict(ASHL, far=(24, 64, .4)), AshDrift=dict(ASHL, no=0, see=62, size=512, fit=0, sat=1.0, cool=0, lamp=(.70, 1.12), ltilt=1.1, brushy=.05, gain=1.0, dirt=0, streak=0, wear=0, hook=leehook), AshTree=dict(ASHL, no=0, see=63, fit=0, light=.92, hook=ashtop), AshArch=dict(ASHL, no=65, see=65), AshCart=dict(ASHL, no=66, see=66, size=512, fit=.35, gain=.86, ltilt=.5, hook=ashtop, dirtc=(150, 144, 138), dirt=.3))

# ════════ 불의 거울 너머: 검은 불꽃 숲과 황야(67~72) ════════
CIND = (46, 42, 43)
def cinder(k=1.0, lo=.78, vein=None):  # 새까맣게 탄 나무: 갈라진 결과 옹이 틈 · 꼬인 가닥 사이 골로 주황 불씨 줄
    def f(e, c):
        P = e["P"]; w_ = np.isin(e["m"], ("Wood", "Rock")); n = _n(P, .45, 3, 3); ln = _n(np.stack([P[:, 0] * 1.5, P[:, 1] * 1.5, P[:, 2] * .30], 1), 1, 3, 7, ridged=1); cr = _pb.ss(lo, lo - .36, e["near"]) * _pb.ss(-.10, .22, n); v = _pb.ss(.86, .95, ln) * _pb.ss(.02, .28, n); m = np.maximum(cr * .9, v)
        if vein: c = c * .80; m = m * .75
        for pts, r0 in VEIN.get(vein, ()):
            d = np.full(len(P), 99, _F); q = P + .16 * abs(r0) * np.stack([_n(P, .55, 2, 5), _n(P, .55, 2, 6), _n(P, .55, 2, 7)], 1)
            for a, b in zip(pts, pts[1:]): a, b = _F(a), _F(b); g = b - a; t = np.clip(((q - a) @ g) / float(g @ g), 0, 1); d = np.minimum(d, np.linalg.norm(q - a - t[:, None] * g, axis=1))
            m = np.maximum(m, _pb.ss(.27 * r0, .07 * r0, d) * _pb.ss(-.28, .06, n) if r0 > 0 else 0)
        m = np.clip(m * k, 0, 1) * w_; c = _pb.mx(c, _F([.72, .20, .06]) + 0 * c, np.clip(m * 1.4, 0, .92)); return _pb.mx(c, _F([1.0, .56, .20]) + 0 * c, _pb.ss(.55, .95, m))
    return f
@prop(867)
def BlackFireTree(p): oak5(p, 23, 32, 3.3, CIND, n=6, twist=2.3, fork=.38, spread=1.0, tris=3300, root=1.1, h=.38, fat=1.16, reach=.80, tip=.15, thick=1.3, vein="BlackFireTree")  # 67 검은 불꽃 숲의 고목(높이 33). 검은 불꽃은 게임에서 움직이는 그림으로
@prop(868)
def BlackFireTreeB(p): oak5(p, 34, 28, 2.4, CIND, n=5, twist=2.0, lean=(.52, .04), fork=.42, spread=.80, tris=2400, h=.34, root=1.2, fat=1.2, reach=.80, tip=.14, thick=1.3, vein="BlackFireTreeB")  # 68 기울어 자란 것
@prop(871)
def BurnStump(p):  # 69 타다 만 그루터기(폭 13, 높이 7.5). 검은 불꽃은 게임에서
    R = random.Random(871)
    def f(X, Y, Z): a = np.arctan2(Y, X); q = np.sqrt(X * X + Y * Y); rib = .42 * np.abs(np.sin(a * 6.5 + .3 * np.sin(Z))) + .25 * np.sin(a * 3 + 1); D = np.maximum(q - (3.5 + 1.9 * np.clip(1 - Z / 4.2, 0, 1.2) ** 2 + rib), Z - 6.6 - 1.1 * np.sin(a * 3 + 2) * (np.cos(a - 2.2) > .1) - .5 * np.sin(a * 11)); return smax(D, -np.maximum(q - 2.6 - .2 * np.sin(a * 5), 4.9 - Z), .1) + .35 * facets(X, Y, Z, (.42, .42, .16), 3, .5, 1.6, 0)
    vol(p, (-7.4, -7.4, -1), (7.4, 7.4, 9), .28, f, 1300, CIND, "Rock", zcut=-.3); roots(p, 3.6, 8, 4.4, CIND, z=1.5, thick=.30); embers(p, (0, 0, 4.9), 2.1, 22, (.14, .34), .8)
def runes5(P, w, h, z0, seed=3):  # 읽을 수 없는 획들: 칸마다 짧은 쐐기 획 두셋이 비스듬히 어긋나 놓임(엇갈려 + 모양이 되지 않게 획끼리 띄움). 돌려주는 값 = 패인 정도, 줄
    cw, ch = 1.9, 3.1; ix, iz = np.floor((P[:, 0] + w / 2) / cw), np.floor((P[:, 2] - z0) / ch); u, v = ((P[:, 0] + w / 2) / cw - ix), ((P[:, 2] - z0) / ch - iz); H_ = lambda k: np.modf(np.abs(np.sin(ix * 127.1 + iz * 311.7 + k * 74.7 + seed) * 43758.5453))[0]; D = np.full(len(P), 9, _F)
    lay = H_(50) < .5
    for k in range(3):  # 세로 획 셋을 나란히(길이 · 기울기 제각각) 또는 가로 획 셋을 층층이
        on = H_(k * 5 + 1) < (.92 if k != 1 else .72); c_ = .20 + .30 * k + .07 * (H_(k * 5 + 2) - .5); t0, t1, sl = .16 + .22 * H_(k * 5 + 3), .60 + .26 * H_(k * 5 + 4), .20 * (H_(k * 5 + 5) - .5); x0, z0_, x1, z1_ = np.where(lay, c_ - sl, t0), np.where(lay, t0, c_ - sl), np.where(lay, c_ + sl, t1), np.where(lay, t1, c_ + sl); ex, ez = (x1 - x0) * cw, (z1_ - z0_) * ch; px, pz = (u - x0) * cw, (v - z0_) * ch; t = np.clip((px * ex + pz * ez) / (ex * ex + ez * ez + 1e-6), 0, 1); d = np.hypot(px - t * ex, pz - t * ez) + .055 * t; D = np.where(on, np.minimum(D, d), D)
    ok = (np.abs(P[:, 0]) < w / 2) * (P[:, 2] > z0) * (P[:, 2] < z0 + h) * (H_(99) > .14); return _pb.ss(.17, .08, D) * ok, (np.abs(v - .03) < .014) * (np.abs(P[:, 0]) < w / 2 * .96) * (P[:, 2] > z0) * (P[:, 2] < z0 + h) * (iz % 3 == 0)
@prop(872, False)
def ColossalStele(p):  # 70 황야 어디서나 보이는 거대한 비석(폭 30, 높이 78, 두께 12). 글 = 앞(-Y)
    def f(X, Y, Z): x = X - .035 * Z; hw = 14.0 - .045 * Z - 1.2 * _pb.ss(50, 74, Z); D = np.maximum.reduce([np.abs(x) - hw, np.abs(Y) - 5.6 + .02 * Z, Z - 75 - .42 * x + .02 * x * x, -3 - Z, (np.abs(x) + np.abs(Y) * 1.0) * .72 - hw * .72 - 2.4]); front = _pb.ss(-3.0, -4.6, Y); return D + 2.2 * facets(X, Y, Z, (.075, .075, .036), 3, .9, 2.0, .9, .06) * (1 - .82 * front * _pb.ss(12.4, 10.6, np.abs(x)) * _pb.ss(5, 9, Z) * _pb.ss(70, 66, Z)) + .35 * facets(X, Y, Z, (.22, .22, .14), 7, .4, 1.3, 0, seed=15)
    vol(p, (-18, -9, -2.4), (21, 9, 82), .72, f, 2600, (70, 58, 56), zcut=-.8); R = random.Random(872); [boulder5(p, R, (x, y, 1.0), (R.uniform(2.0, 4.2), R.uniform(1.8, 3.2), R.uniform(1.4, 3.2)), 15, 4, tint((78, 58, 52), R.uniform(.86, 1.1)), bevel=.03) for x, y in ((-14, -5), (-7, -7.4), (2, -8), (9.6, -7), (16, -4), (17, 4), (-16, 3), (-8, 7), (6, 7.6))]
def stelehook(e, c):
    P, N = e["P"], e["N"]; Q = P.copy(); Q[:, 0] -= .035 * P[:, 2] + .3; g, ln = runes5(Q, 20.5, 56, 9.5); f = _pb.ss(-.55, -.8, N[:, 1]) * (P[:, 1] < -2); n = _n(P, .09, 3, 5); red = _pb.ss(.0, .30, e["edge"]) + _pb.ss(.05, .45, n) * .55; c = _pb.mx(c, c * _F([1.55, .80, .66]) + _F([.05, .008, .0]), np.clip(red, 0, 1) * .75); k = np.clip((g + ln * .5) * f * _pb.ss(-.34, .06, _n(P, .13, 3, 8)), 0, 1); return _pb.mx(c, c * _F([.36, .30, .30]), k * .9)
@prop(873)
def StandMirror(p):  # 71 황야에 덩그러니 선 전신 거울(폭 7.6, 높이 12): 들어온 데이자 나가는 데. 유리 = 앞(-Y)
    I_ = (52, 50, 52); G_ = [(-2.35, 1.7), (2.35, 1.7), (2.35, 11.3), (-2.35, 11.3)]; poly5(p, G_, Matrix(), .30, "Pane5", (255, 255, 255), .05); [bar5(p, a, b, .52, .80, col=I_, mat="Iron", seg=20, bev=.16, dep=(.0, .03), ro=0) for a, b in (((-2.6, 1.2), (-2.6, 11.8)), ((2.6, 1.2), (2.6, 11.8)), ((-2.9, 11.6), (2.9, 11.6)), ((-2.9, 1.45), (2.9, 1.45)))]; [bar5(p, a, b, .20, .95, col=tint(I_, 1.2), mat="Iron", seg=20, bev=.16, dep=(.0, .03), ro=0) for a, b in (((-2.28, 1.7), (-2.28, 11.3)), ((2.28, 1.7), (2.28, 11.3)), ((-2.3, 11.25), (2.3, 11.25)), ((-2.3, 1.78), (2.3, 1.78)))]
    for s_ in (-1, 1): p.tube([V(s_ * 3.35, 0, 1.0), V(s_ * 3.45, 0, 4.0), V(s_ * 3.40, 0, 7.4), V(s_ * 3.55, 0, 8.2)], [.24, .22, .20, .12], sides=6, col=I_, mat="Iron"); p.ball((s_ * 3.05, 0, 6.7), .34, col=I_, mat="Iron"); [p.tube([V(s_ * 3.35, 0, 1.4), V(s_ * 3.4, y * .9, 1.0), V(s_ * 3.5, y * 1.9, .35), V(s_ * 3.6, y * 2.4, .12), V(s_ * 3.6, y * 2.7, .35)], [.24, .22, .20, .20, .12], sides=6, col=I_, mat="Iron") for y in (-1, 1)]; p.ball((s_ * 2.6, -.05, 11.95), .36, col=I_, mat="Iron")
    p.tube([V(-3.3, 0, 1.0), V(3.3, 0, 1.0)], .17, sides=5, col=I_, mat="Iron")
def warm5(t): q = t.p; n = _n(q, .34, 4, 1); k = np.clip((q[:, 2] - 1.7) / 9.6, 0, 1); st = _pb.ss(.05, .30, _n(np.stack([q[:, 0] * .6 + q[:, 2] * .32, 0 * k, q[:, 2] * .10], 1), 1, 2, 4)); ed = _pb.ss(1.2, 2.3, np.abs(q[:, 0])); c = _pb.mx(_F([.86, .40, .16]) + 0 * t.c, _F([.99, .70, .42]) + 0 * t.c, np.clip(.35 + .9 * n + .35 * k, 0, 1)); c = _pb.mx(c, _F([1.0, .86, .62]) + 0 * c, st * .35); return c * (1 - .32 * ed)[:, None], 0 * n
def bush5(p, x, y, h, seed, col, n=8, r_=.24):  # 메마른 가시덤불: 굵은 밑가지에서 산호처럼 거듭 갈라짐
    R = random.Random(seed)
    def br(a, d, l, q, k):
        pts = [Vector(a)]
        for i in range(3): d = (d + V(R.uniform(-.40, .40), R.uniform(-.40, .40), R.uniform(-.14, .30))).normalized(); pts.append(pts[-1] + d * l / 3)
        p.tube(pts, [q, q * .86, q * .74, q * .42], sides=3, col=tint(col, R.uniform(.85, 1.2)), mat="Wood", caps=False)
        if k: [br(pts[i], (d + V(R.uniform(-1.2, 1.2), R.uniform(-1.2, 1.2), R.uniform(-.35, .75))).normalized(), l * R.uniform(.54, .74), q * .72, k - 1) for i in ((1, 2, 3) if k > 1 else (1, 3))]
    for i in range(n): a = TAU * i / n + R.uniform(-.3, .3); k = .5 if i % 3 == 0 else 1.15; br((x + math.cos(a) * .4, y + math.sin(a) * .4, -.2), V(math.cos(a) * k, math.sin(a) * k, 1).normalized(), h * R.uniform(.44, .56), r_, 2)
@prop(874)
def WasteRock(p):  # 72 황야의 검붉은 바위(폭 17, 높이 9)와 새까만 가시덤불 둘: 각진 덩이가 겹치고 금이 깊음
    C_ = (62, 35, 31); R = random.Random(874); L = [((1.4, .6, 3.4), (4.4, 3.8, 4.6), rz(18) @ rx(-6) @ ry(16), .7, 1.6, .10), ((-3.6, -.2, 2.0), (3.6, 3.2, 3.0), rz(-14) @ rx(6) @ ry(6), .6, 1.6, .08), ((4.8, -1.2, 1.4), (2.8, 2.5, 2.4), rz(38) @ ry(-10), .5, 1.55, .1), ((-1.0, -2.8, 1.2), (3.0, 1.9, 1.9), rz(6) @ rx(12), .5, 1.6, .1), ((1.0, 2.2, 5.2), (2.8, 2.2, 3.4), rz(50) @ ry(12), .6, 1.6, .16), ((-7.6, -3.0, .5), (1.4, 1.1, 1.0), rz(20), .3, 1.5, 0), ((7.8, 1.6, .6), (1.5, 1.2, 1.2), rz(60), .3, 1.5, 0)]
    chunky(p, 874, L, 1500, .28, C_, k=.10, a=.85, s=(.17, .17, .17), b=1.9, crack=.9, fine=.26); bush5(p, 5.6, -3.8, 8.4, 5, (34, 29, 31)); bush5(p, -5.4, 3.6, 10.0, 6, (34, 29, 31)); bush5(p, -6.4, -3.6, 5.0, 8, (34, 29, 31), 5, .18)
WILD = dict(size=1024, fit=0, dirt=.1, streak=.1)
LOOK5.update(BlackFireTree=dict(WILD, see=67, hook=cinder(1.5, .88, "BlackFireTree")), BlackFireTreeB=dict(WILD, see=68, hook=cinder(1.5, .88, "BlackFireTreeB")), BurnStump=dict(WILD, see=69, size=512, hook=cinder(1.2, .86)), ColossalStele=dict(BIG, see=70, no=0, fit=0, cont=1.0, edge=.02, hook=stelehook, far=(26, 72, .6)), StandMirror=dict(size=512, see=71, no=0, fit=0, rust=.15, dirt=.1, paint=dict(Pane5=warm5)), WasteRock=dict(size=512, see=72, no=0, fit=0, dirt=.2, dirtc=(60, 38, 34), cool=.05, lamp=(.60, 1.24)))

# ════════ 불의 거울 너머: 숲 한복판의 벽돌집(73~78) ════════
BRK, CHAR = (118, 84, 74), (60, 54, 50)
def brick5(t):  # 벽돌: 어긋쌓기 · 장마다 다른 빛깔 · 윗모서리는 밝고 아래는 그늘 · 떨어져 나간 데 · 그을음
    q, n = t.p, t.n; flat_ = np.abs(n[:, 2]) > .7; u = np.where(np.abs(n[:, 0]) > .6, q[:, 1], q[:, 0]) + .06 * _n(q, .8, 2, 1); v = np.where(flat_, q[:, 1], q[:, 2]) + .05 * _n(q, .9, 2, 2); bh, bw = 1.02, 2.35; r_ = np.floor(v / bh); fu = u / bw + .5 * (r_ % 2); c_ = np.floor(fu); x, y = (fu - c_) * bw, v - r_ * bh; H_ = lambda k: np.modf(np.abs(np.sin(c_ * 12.9898 + r_ * 78.233 + k * 37.7) * 43758.5453))[0].astype(_F); m = np.minimum(np.minimum(x, bw - x), np.minimum(y, bh - y)) + .03 * _n(q, 2.2, 2, 3); br_ = _pb.ss(.045, .105, m); h1, h2 = H_(1), H_(2); c = t.c * (.80 + .42 * h1)[:, None]; c = _pb.mx(c, c * _F([1.16, .92, .84]), _pb.ss(.55, .9, h2)); c = _pb.mx(c, c * _F([.62, .64, .70]), _pb.ss(.80, .92, H_(3))); hi = _pb.ss(.26, .10, bh - y) * br_; lo = _pb.ss(.28, .08, y) * br_; f = _n(q, 2.4, 3, 4); c = c * (1 + .28 * hi - .30 * lo + .16 * f)[:, None]; gap = _pb.ss(.965, .985, H_(4)); c = _pb.mx(c, t.c * _F([.30, .29, .30]), gap * .9); c = _pb.mx(c, t.c * _F([1.02, 1.10, 1.14]) * (.82 + .25 * _n(q, .5, 3, 8))[:, None], 1 - br_); soot = _pb.ss(-.16, .22, _n(q, .10, 4, 6) + .010 * (q[:, 2] - 12)); return c * (1 - .74 * soot)[:, None], .05 * br_ * (1 - gap)
def shingle5(t): g = t.g; k = _n(np.stack([g[:, 0] * .8 + t.r * 31, g[:, 1] * 3.2, g[:, 2] * 3.2], 1), 1, 3, 2); ed = _pb.ss(.10, .0, np.abs(g[:, 0]).max() - np.abs(g[:, 0])) if len(g) else 0; st = _pb.ss(.02, .35, _n(t.p, .22, 3, 6)); return t.c * (1 + .34 * k)[:, None] * (1 - .35 * st)[:, None], .04 * k
_pb.PAINT.update(Brick=brick5, Shingle5=shingle5); MATS.update(Brick=1, Shingle5=1)
def box5(p, lo, hi, col, mat="Brick"): p.chunk(tuple(b - a for a, b in zip(lo, hi)), at(*[(a + b) / 2 for a, b in zip(lo, hi)]), cuts=0, bevel=0, jit=0, rough=0, base=False, col=col, mat=mat, var=0)
HX, HY, HT, F1, F2 = 13.0, 17.0, 1.5, 13.0, 25.0  # 벽돌집: 폭 26(x) × 깊이 34(y), 벽 두께 1.5, 1층 천장 13, 처마 25, 용마루 44. 앞 = -Y
OPEN = dict(front=[(-7.6, -1.0, 0, 10.6), (3.4, 7.6, 4.2, 9.0), (-2.4, 2.4, 16.2, 22.4)], back=[(-5.0, -1.0, 4.4, 9.2), (3.2, 7.2, 16.6, 21.4)], left=[(-9.6, -5.4, 4.2, 9.2), (-1.8, 2.4, 16.4, 21.4), (7.6, 11.6, 16.4, 21.4)], right=[(-9.0, -4.8, 16.4, 21.4), (4.6, 8.8, 4.2, 9.2), (5.4, 9.8, 16.4, 21.4)])  # 뚫린 데(벽을 따라 a, b, 밑, 위)
def wallcells(side):  # 벽 한 면을 뚫린 데를 빼고 네모로 나눔(게임의 부딪힘 판도 같은 값을 씀)
    W = HX if side in ("front", "back") else HY; us = sorted({-W, W} | {v for o in OPEN[side] for v in o[:2]}); out = []
    for a, b in zip(us, us[1:]):
        z = 0.0
        for o in sorted([o for o in OPEN[side] if o[0] <= a + .01 and b <= o[1] + .01], key=lambda o: o[2]): (o[2] > z + .01) and out.append((a, b, z, o[2])); z = o[3]
        out.append((a, b, z, F2))
    return out
def ridge_z(x): return 44.0 - 1.30 * abs(x)
@prop(881, False)
def HouseWalls(p):  # 73 벽: 바깥 · 안쪽 벽돌, 뚫린 창과 문, 박공, 나무 창틀, 층 사이 들보
    R = random.Random(881); T_ = HT
    for side in OPEN:
        sg = -1 if side in ("front", "left") else 1
        for a, b, z0, z1 in wallcells(side):
            if side in ("front", "back"): y = sorted((sg * HY, sg * (HY - T_))); box5(p, (a, y[0], z0 - (1.2 if z0 == 0 else 0)), (b, y[1], z1), BRK)
            else: x = sorted((sg * HX, sg * (HX - T_))); box5(p, (x[0], max(a, -HY + .001), z0 - (1.2 if z0 == 0 else 0)), (x[1], min(b, HY - .001), z1), BRK)
        for a, b, z0, z1 in OPEN[side]:  # 그을린 창틀
            if z0 == 0: continue
            c, w = (a + b) / 2, b - a; at_ = (lambda u, o, z: V(u, sg * (HY - .4 + o), z)) if side in ("front", "back") else (lambda u, o, z: V(sg * (HX - .4 + o), u, z)); [post(p, at_(u, 0, z0 - .1), at_(u, 0, z1 + .1), .5, .6, CHAR) for u in (a + .2, b - .2)]; [post(p, at_(a - .3, 0, z), at_(b + .3, 0, z), .55, .7, CHAR) for z in (z0 + .1, z1 - .1)]; R.random() < .75 and post(p, at_(c, 0, z0), at_(c + R.uniform(-.1, .1), 0, z1 if R.random() < .6 else lerp(z0, z1, .6)), .28, .3, CHAR); R.random() < .6 and post(p, at_(a, 0, (z0 + z1) / 2), at_(b, 0, (z0 + z1) / 2 + R.uniform(-.2, .2)), .26, .28, CHAR)
    for sg in (-1, 1):  # 박공
        y0, y1 = sorted((sg * HY, sg * (HY - T_))); jag = [(x, min(ridge_z(x) - .9, 44)) for x in (-13, -8.6, -4.2, 0, 4.2, 8.6, 13)]; jag = [(x, max(F2, z - (R.uniform(3, 6) if sg > 0 and x > 3 else 0))) for x, z in jag]; pts = [(-13, F2 - .01)] + [(x, z) for x, z in jag if z > F2] + [(13, F2 - .01)]; pts = pts[::-1]; k = len(pts); vs = [V(x, y, z) for y in (y0, y1) for x, z in pts]; f = list(range(k)); p.raw("Brick", vs, [f, [i + k for i in f][::-1]] + [[(i + 1) % k, i, i + k, (i + 1) % k + k] for i in range(k)], [BRK] * (k + 2))
    for z, o in ((0, .45), (F1 - .4, .22), (F2 - .9, .5)):  # 밑단 · 층 띠 · 처마 널
        for sx in (-1, 1): post(p, V(sx * (HX + o / 2), -HY - o, z + .5), V(sx * (HX + o / 2), HY + o, z + .5), o + .3, 1.2 if z == 0 else .9, CHAR if z else (92, 74, 68)) if z else box5(p, (min(sx * HX, sx * (HX + o)), -HY - o, -1.2), (max(sx * HX, sx * (HX + o)), HY + o, 1.5), tint(BRK, .9))
        for sy in (-1, 1):
            if z: post(p, V(-HX - o, sy * (HY + o / 2), z + .5), V(HX + o, sy * (HY + o / 2), z + .5), o + .3, .9, CHAR)
            else: [box5(p, (a, min(sy * HY, sy * (HY + o)), -1.2), (b, max(sy * HY, sy * (HY + o)), 1.5), tint(BRK, .9)) for a, b in (((-HX - o, -7.8), (-.8, HX + o)) if sy < 0 else ((-HX - o, HX + o),))]
    [post(p, V(a, -HY - .2, -.2), V(b, -HY - .2, c), .8, 1.7, CHAR) for a, b, c in ((-7.9, -7.9, 11.0), (-.7, -.7, 11.0))]; post(p, V(-8.6, -HY - .2, 11.0), V(0, -HY - .2, 11.0), .9, 1.8, CHAR)
@prop(882, False)
def HouseRoof(p):  # 73 지붕: 타다 남은 널지붕, 가운데가 내려앉아 서까래만 앙상함
    R = random.Random(882); sl = math.atan(1.30); L_ = 15.6 / math.cos(sl); hole = lambda s_, y, t: ((y - (3 if s_ > 0 else 5)) / (9.5 if s_ > 0 else 5.5)) ** 2 + ((t - (.88 if s_ > 0 else .95)) / (.42 if s_ > 0 else .24)) ** 2 < R.uniform(.72, 1.25)
    for s_ in (-1, 1):
        for i in range(12):
            t = (i + .5) / 12; y = -19.0 + (i % 2) * -.9
            while y < 19.0:
                w = R.uniform(2.6, 3.9); c = y + w / 2; y += w
                if hole(s_, c, t) or R.random() < .035: continue
                x = 15.6 * (1 - t); z = ridge_z(x) + .35; p.chunk((L_ / 12 * 1.34, w * .96, .34), at(s_ * x, c, z) @ ry(s_ * math.degrees(sl)) @ ry(s_ * -4) @ rz(R.uniform(-2.5, 2.5)), cuts=1, depth=(.02, .10), bevel=0, jit=.03, rough=0, base=False, col=tint((52, 49, 50), R.uniform(.74, 1.2)), mat="Shingle5", var=0)
        for j in range(9): y = -16.4 + j * 4.1; br_ = s_ > 0 and 3 <= j <= 6; e_ = R.uniform(.35, .75) if br_ else 1.0; post(p, V(s_ * 15.0, y, ridge_z(15.0) - .5), V(s_ * 15.0 * (1 - e_), y + R.uniform(-.2, .2), ridge_z(15.0 * (1 - e_)) - .5), .62, .85, CHAR)
        [post(p, V(s_ * x, -16.6, ridge_z(x) - .9), V(s_ * x, 16.6 if s_ < 0 or x > 9 else 1.0, ridge_z(x) - .9), .55, .6, CHAR) for x in (10.0, 5.0)]
    [post(p, V(s_ * 16.0, y, ridge_z(16.0) + .2), V(0, y, 44.2 - .3), .5, 1.3, CHAR) for s_ in (-1, 1) for y in (-19.1, 18.9) if not (s_ > 0 and y > 0)]
    post(p, V(0, -18.2, 43.6), V(.2, -4.2, 43.4), .85, .95, CHAR); post(p, V(.2, 11.6, 43.0), V(0, 18.0, 43.6), .85, .95, CHAR); post(p, V(-6, -2, 25.8), V(7.6, 1.6, 31.0), .7, .8, CHAR); [post(p, V(-12.6, y, F2 + .2), V(12.6, y, F2 + .2 + R.uniform(-.3, .3)), .8, .9, CHAR) for y in (-11.0, -3.6, 11.4)]; [post(p, V(0, y, F2 + .2), V(0, y, 43.0), .7, .7, CHAR) for y in (-11.0, 11.4)]
STAIR = (4.6, 11.4, 9.6, 15.2)  # 2층 바닥의 층계 구멍(x0, x1, y0, y1): 층계는 뒷벽을 따라 왼쪽 → 오른쪽으로 오름
@prop(883, False)
def HouseFloor(p):  # 73 안: 그을린 마루(1층 · 2층)와 층계
    R = random.Random(883); wd = lambda: tint((74, 62, 54), R.uniform(.72, 1.16)); x0, x1, y0, y1 = -9.4, STAIR[1], STAIR[2], STAIR[3]
    for lv, z in ((1, .30), (2, F1 + .30)):
        x = -11.4
        while x < 11.4:
            w = R.uniform(1.5, 2.1); w = min(w, 11.5 - x); c = x + w / 2; x += w; cuts = [(-15.4, 15.4)]
            if lv == 2 and x0 - .5 < c < x1 + .5: cuts = [(-15.4, y0)]
            if lv == 2 and 2.0 < c < 6.8: cuts = [(-15.4, -7.4 + 1.6 * abs(c - 4.4) + R.uniform(-.8, .8)), (-1.2 - 1.2 * abs(c - 4.4) + R.uniform(-.8, .8), cuts[0][1])]  # 불에 타 꺼진 데
            for a, b in cuts:
                if b - a > 1: k = R.uniform(a + (b - a) * .3, a + (b - a) * .7) if b - a > 14 else None; [p.chunk((w * .96, d - c_ - .08, .5), at(c, (c_ + d) / 2, z + R.uniform(-.05, .05)), cuts=1, depth=(.01, .05), bevel=0, jit=.02, rough=0, base=False, col=wd(), mat="Wood", var=0) for c_, d in (((a, k), (k, b)) if k else ((a, b),))]
    [post(p, V(-11.5, y, F1 - .5), V(11.5, y, F1 - .5), .9, 1.1, CHAR) for y in (-12, -8.2, .6, 8.8)]; n = 13; run = (x1 - x0 - 4.6) / n
    for i in range(n): x = x0 + run * (i + .5); z = (i + 1) * F1 / n; p.chunk((run * 1.25, y1 - y0 - .3, .42), at(x, (y0 + y1) / 2, z + .1), cuts=1, depth=(.01, .06), bevel=.12, jit=.03, rough=0, base=False, col=wd(), mat="Wood")
    [post(p, V(x0 - .4, y, -.1), V(x0 + run * n + .3, y, F1 - .1), .55, 1.3, CHAR) for y in (y0 + .2, y1 - .2)]; [post(p, V(x0 + run * i, y0 + .1, i * F1 / n + .2), V(x0 + run * i, y0 + .1, i * F1 / n + 4.0), .32, .32, CHAR) for i in (0, 4, 8, 12)]; post(p, V(x0 - .2, y0 + .1, 4.0), V(x0 + run * 12, y0 + .1, 12 * F1 / n + 4.0), .36, .36, CHAR)
@prop(884)
def BurntDoor(p):  # 74 벽돌 아치 속의 검게 그을린 문(폭 13, 높이 16): 지하실로 내려가는 문. 앞 = -Y
    R = random.Random(884); br_ = lambda: tint(BRK, R.uniform(.72, 1.18)); z = 0
    while z < 10.6:
        for s_ in (-1, 1): x = 3.6; k = int(z / 1.05); [p.chunk((w, 2.0 * R.uniform(.92, 1.06), .98), at(s_ * (x + w / 2 + o), 0, z + .5), cuts=5, depth=(.02, .10), bevel=.10, jit=.05, rough=0, base=False, col=br_(), mat="Rock") for w, o in ([(2.2, 0), (1.3 * R.uniform(.5, 1.2), 2.25)] if k % 2 else [(1.2, 0), (2.1 * R.uniform(.7, 1.05), 1.25)])]
        z += 1.05
    for i in range(13): a = math.pi * (i + .5) / 13; [p.chunk((w, 2.05 * R.uniform(.94, 1.05), .98), at(math.cos(a) * q, 0, 10.6 + math.sin(a) * q) @ ry(-math.degrees(a)), cuts=5, depth=(.02, .10), bevel=.10, jit=.05, rough=0, base=False, col=br_(), mat="Rock") for w, q in (((1.9, 4.6),) if i % 2 else ((1.2, 4.3), (.8 if R.random() < .8 else .4, 5.4)))]
    [p.chunk((1.38, .55, 9.9), at(-2.8 + 1.4 * i, .1, 5.1), cuts=3, depth=(.004, .02), bevel=.14, jit=.02, rough=0, base=False, col=tint((64, 56, 50), R.uniform(.82, 1.16)), mat="Wood") for i in range(5)]; [bar5(p, (-3.4, z), (3.2, z), .62, .30, y=-.32, col=(62, 58, 58), mat="Iron", seg=20, bev=.2, dep=(0, .04), ro=0) for z in (2.0, 5.2, 8.4)]; [rivet(p, x, -.52, z, .13) for z in (2.0, 5.2, 8.4) for x in (-2.8, -1.4, 0, 1.4, 2.8)]; post(p, V(-3.9, 0, 10.3), V(3.9, 0, 10.3), .8, 1.2, CHAR); post(p, V(-3.8, 0, -.2), V(-3.8, 0, 10.3), .6, 1.0, CHAR); post(p, V(3.8, 0, -.2), V(3.8, 0, 10.3), .6, 1.0, CHAR); p.tube([V(2.3 + math.cos(t) * .42, -.62, 4.4 + math.sin(t) * .5) for t in [TAU * i / 12 for i in range(13)]], .085, sides=5, col=(92, 86, 84), mat="Iron"); p.chunk((8.4, 2.6, .7), at(0, -.3, .1), cuts=7, depth=(.02, .1), bevel=.14, rough=0, base=False, col=(96, 88, 84)); [boulder5(p, R, (x, -1.4, .3), (.8, .6, .5), 12, 2, br_()) for x in (-6.6, 6.4, 7.6)]
def chair5(p, M, R, brk=0):
    c = lambda: tint(CHAR, R.uniform(.85, 1.2)); [post(p, M @ V(x, y, 0), M @ V(x, y * (1.10 if y > 0 else 1), (7.6 - (brk if x > 0 else 0)) if y > 0 else 3.4), .42, .42, c()) for x in (-1.3, 1.3) for y in (-1.2, 1.2)]; [plank(p, V(x, -1.5, 3.5), V(x, 1.4, 3.5), .9, .28, c(), M) for x in (-1.0, 0, 1.0)]; [post(p, M @ V(-1.3, 1.28 + .02 * z, z), M @ V(1.3 - (.9 if z > 6.5 and brk else 0), 1.28 + .02 * z, z + (.1 if brk else 0)), .55, .26, c()) for z in (5.0, 6.8)]; [post(p, M @ V(x, -1.2, 1.4), M @ V(x, 1.2, 1.4), .28, .28, c()) for x in (-1.3, 1.3)]
@prop(885)
def BurntTable(p):  # 75 뼈대만 남은 식탁과 의자 둘(폭 17)
    R = random.Random(885); c = lambda: tint(CHAR, R.uniform(.82, 1.2)); [post(p, V(x, y, 0), V(x * .98, y * .98, 4.6), .6, .6, c()) for x in (-3.6, 3.6) for y in (-1.9, 1.9)]; [board(p, V(-3.7, y, 4.2), V(3.7, y, 4.2), .8, .3, c()) for y in (-1.9, 1.9)]; [plank(p, V(-4.4 + R.uniform(0, .3), y, 4.85), V(4.4 - (R.uniform(1.6, 3.4) if i == 2 else R.uniform(0, .3)), y, 4.85), 1.05, .32, c()) for i, y in enumerate((-2.1, -1.05, 0, 1.05, 2.1))]; chair5(p, at(-6.4, .4, 0) @ rz(82), R); chair5(p, at(6.6, -.2, 0) @ rz(-98), R, 2.0)
@prop(886)
def BurntBed(p):  # 76 뼈대만 남은 침대(길이 12, 폭 7). 머리 = +Y
    R = random.Random(886); c = lambda: tint(CHAR, R.uniform(.82, 1.2)); [post(p, V(x, y, 0), V(x, y, h), .7, .7, c()) for x, y, h in ((-3.2, 5.6, 7.4), (3.2, 5.6, 6.6), (-3.2, -5.6, 3.6), (3.2, -5.6, 4.2))]; [board(p, V(x, -5.4, 2.3), V(x, 5.4, 2.3), 1.0, .4, c()) for x in (-3.2, 3.2)]; [board(p, V(-3.0, 5.6, z), V(3.0, 5.6, z), 1.0, .35, c()) for z in (2.4, 6.2)]; [board(p, V(-3.0, -5.6, z), V(3.0, -5.6, z), .9, .35, c()) for z in (2.2, 3.4)]; [post(p, V(x, 5.6, 2.6), V(x, 5.6, 6.0), .4, .3, c()) for x in (-1.9, -.9, 1.1, 2.0)]; [plank(p, V(-3.1, y, 2.6), V(3.1 - (R.uniform(2, 4) if i in (2, 5) else 0), y + R.uniform(-.2, .2), 2.6 - (.9 if i in (2, 5) else 0) * .5), .8, .24, c()) for i, y in enumerate((-4.4, -2.9, -1.4, .2, 1.8, 3.2, 4.5))]
@prop(887)
def DiaryDesk(p):  # 77 일기가 펼쳐진 책상(폭 8.4, 높이 6.4). 일기 = (-.4, -.6, 4.95), 앞 = -Y
    R = random.Random(887); c = lambda: tint(CHAR, R.uniform(.86, 1.22)); [post(p, V(x, y, 0), V(x, y, 4.4), .62, .62, c()) for x in (-3.5, 3.5) for y in (-1.9, 1.9)]; [plank(p, V(-4.1, y, 4.62), V(4.1, y, 4.62), 1.12, .36, c()) for y in (-2.0, -.9, .2, 1.3, 2.2)]; board(p, V(-3.5, -1.95, 3.8), V(3.5, -1.95, 3.8), 1.1, .3, c()); [board(p, V(x, -1.8, 3.8), V(x, 1.8, 3.8), 1.1, .3, c()) for x in (-3.5, 3.5)]; board(p, V(-4.0, 2.3, 5.6), V(4.0, 2.3, 5.6), 1.6, .3, c()); [board(p, V(x, .2, 5.3), V(x, 2.3, 5.5), 1.1, .3, c()) for x in (-4.0, 4.0)]; p.ball((-1.4, -2.2, 3.8), .16, col=(120, 104, 84), mat="Iron"); p.ball((1.4, -2.2, 3.8), .16, col=(120, 104, 84), mat="Iron")
    M = at(-.4, -.5, 4.84) @ rz(9); p.chunk((3.5, 2.4, .12), M, cuts=2, depth=(.01, .04), bevel=0, base=False, col=(92, 62, 44), mat="Cloth"); [cl(p, lambda u, v, s_=s_: M @ V(s_ * lerp(.03, 1.62, u), lerp(1.08, -1.08, v), .10 + .26 * math.sin(min(1, u * 1.25) * math.pi) ** .8 * (1 - .3 * u)), 7, 4, col=(206, 184, 146), th=.10, ragged=.03, mat="Page") for s_ in (-1, 1)]; p.tube([V(1.9, -.9, 4.86), V(2.5, .1, 4.95), V(3.0, 1.0, 5.3)], [.05, .07, .03], sides=4, col=(196, 190, 180), mat="Cloth"); p.lathe([(.05, 0), (.34, .02), (.38, .3), (.22, .46), (.26, .56), (.05, .5)], at(3.1, -.9, 4.78), n=9, col=(58, 54, 58), mat="Iron")
def page5(t): q = t.p; u, v = q[:, 0] + .4 + .15 * q[:, 1], q[:, 1] + .5 - .15 * q[:, 0]; r_ = np.floor(v / .20); f = v / .20 - r_; ln = _pb.ss(.34, .22, np.abs(f - .5)) * (np.abs(v) < .84) * (np.abs(np.abs(u) - .84) < .62) * (_n(np.stack([u * 5.5, r_ * 3.1, 0 * u], 1), 1, 2, 3) > -.12) * (np.modf(np.abs(np.sin(r_ * 91.7 + np.sign(u) * 3)) * 57)[0] > .12); c = t.c * (1 + .10 * _n(q, 1.1, 3, 1))[:, None]; c = _pb.mx(c, c * _F([.55, .42, .32]), _pb.ss(.86, 1.12, np.maximum(np.abs(v), np.abs(np.abs(u) - .82) * 1.25) + .22 * _n(q, 1.6, 3, 5))); return _pb.mx(c, _F([.26, .19, .15]) + 0 * c, ln * .62), 0 * u
_pb.PAINT.update(Page=page5); MATS.update(Page=1)
@prop(888)
def OrbBox(p):  # 78 흰 천에 싸인 불의 보주가 든 나무 상자(폭 5.4, 높이 5.6, 뚜껑 열림). 보주(Glow) = (0, -.2, 2.85), 앞 = -Y
    R = random.Random(888); w = lambda: tint((122, 92, 66), R.uniform(.82, 1.16)); [board(p, V(-2.6, sy * 1.75, z), V(2.6, sy * 1.75, z), .82, .26, w()) for sy in (-1, 1) for z in (.45, 1.25, 2.05)]; [board(p, V(sx * 2.5, -1.7, z), V(sx * 2.5, 1.7, z), .82, .26, w()) for sx in (-1, 1) for z in (.45, 1.25, 2.05)]; plank(p, V(-2.5, 0, .2), V(2.5, 0, .2), 3.5, .2, w()); [post(p, V(x, y, 0), V(x, y, 2.55), .34, .34, tint((110, 82, 58), 1.0)) for x in (-2.6, 2.6) for y in (-1.85, 1.85)]
    L_ = at(0, 1.9, 2.5) @ rx(-24); [p.chunk((5.5, .24, .60), L_ @ at(0, .95 - .98 * math.cos(a) , .1 + 2.9 * (i / 6) + 0) @ rx(0), cuts=2, depth=(.01, .04), bevel=.10, jit=.03, rough=0, base=False, col=w(), mat="Wood") for i, a in enumerate([math.pi * (.18 + .64 * k / 6) for k in range(7)])] if False else [board(p, V(-2.7, 1.9 + .30 * z, 2.6 + z), V(2.7, 1.9 + .30 * z, 2.6 + z), .80, .30, w()) for z in (.3, 1.1, 1.9, 2.7)]; [post(p, V(sx * 2.45, 1.62, 2.7), V(sx * 2.45, 2.42, 5.6), .30, .30, tint((110, 82, 58), 1.0)) for sx in (-1, 1)]
    def cloth_(u, v):
        x, y = lerp(-3.1, 3.1, u), lerp(-2.5, 1.9, v); ex, ey = max(0, abs(x) - 2.35), max(0, -y - 1.55); inn = max(0, 1 - (x / 2.1) ** 2) * max(0, 1 - ((y + .1) / 1.45) ** 2); z = 2.62 - 1.05 * inn ** .7 - 1.5 * ex - 1.35 * ey + .13 * math.sin(x * 4.1 + y * 2) * (1 - inn) + .10 * math.sin(y * 5.3 - x); return V(max(-2.95, min(2.95, x)) + .1 * math.sin(y * 4), max(-2.2, y) - .10 * math.sin(x * 3.6) * (ey > 0), z)
    cl(p, cloth_, 16, 13, col=(176, 170, 162), th=.10, ragged=.35, mat="Canv"); p.ball((0, -.15, 2.55), .74, col=(222, 30, 44), mat="Glow", sub=3)
HOUSEL = dict(size=1024, dirt=.3, dirtc=(40, 36, 36), fit=.45, cool=.04)
LOOK5.update(HouseWalls=dict(HOUSEL, no=73, see=73, streak=.4, edgek=.4, gain=.98, far=(22, 44, .6)), HouseRoof=dict(HOUSEL, see=73, fit=0, light=.92, streak=0, ao=.8, sat=.8), HouseFloor=dict(HOUSEL, see=73, fit=0, light=.95), BurntDoor=dict(HOUSEL, no=74, see=74, fit=.85, gain=.95, rust=.2), BurntTable=dict(HOUSEL, no=75, see=75, size=512, gain=1.1), BurntBed=dict(HOUSEL, no=76, see=76, size=512, gain=1.1), DiaryDesk=dict(HOUSEL, no=77, see=77, size=512), OrbBox=dict(HOUSEL, no=78, see=78, size=512, fit=.8, gain=.95, glow=((255, 60, 60), 2.2, .45)))

# ════════ 불의 거울 너머: 용암호수와 망자의 제단(79~84) ════════
HEXC, SAND = (60, 60, 66), (150, 136, 112)
def hexcol(p, R, x, y, r_, top, bot, col, ang=0.0, bev=.10, tilt=.0):  # 여섯모 돌기둥 하나: 윗면은 살짝 우묵, 모서리는 닳음
    n = 6; q = [(math.cos(ang + TAU * i / n) * r_ * R.uniform(.97, 1.03), math.sin(ang + TAU * i / n) * r_ * R.uniform(.97, 1.03)) for i in range(n)]; tl = [R.uniform(-tilt, tilt) * r_ for _ in range(n)]; b = bev * r_; vs = [V(x + a, y + c, bot) for a, c in q] + [V(x + a, y + c, top - b + t) for (a, c), t in zip(q, tl)] + [V(x + a * (1 - bev), y + c * (1 - bev), top + t) for (a, c), t in zip(q, tl)]; p.raw("Rock", vs, [[i, (i + 1) % n, n + (i + 1) % n, n + i] for i in range(n)] + [[n + i, n + (i + 1) % n, 2 * n + (i + 1) % n, 2 * n + i] for i in range(n)] + [[2 * n + i for i in range(n)]], [tint(col, R.uniform(.92, 1.08))] * n + [tint(col, 1.12)] * n + [tint(col, R.uniform(.94, 1.12))])
def hexgrid(r_, W, L_): dx, dy = r_ * math.sqrt(3), r_ * 1.5; return [((i + .5 * (j % 2)) * dx, j * dy) for j in range(-int(L_ / dy) - 1, int(L_ / dy) + 2) for i in range(-int(W / dx) - 1, int(W / dx) + 2)]
@prop(891, False)
def HexCauseway(p):  # 79 용암호수를 건너는 육각 돌기둥 길 한 토막(폭 28, 길이 57 = Y). 윗면 = z 0, 가장자리는 들쭉날쭉하고 용암 속으로 내려감
    R = random.Random(891); r_ = 2.72
    for x, y in hexgrid(r_, 17, 32):
        if abs(y) > 28.6: continue
        w = 14.0 + 1.6 * math.sin(y * .22 + 1) + (1.2 if x > 0 else 0); e_ = abs(x) - w
        if e_ > 3.4: continue
        top = R.uniform(-.16, .14) if e_ < -2.4 else R.uniform(-1.6, .9) if e_ < .6 else R.uniform(-5.5, -1.6); hexcol(p, R, x, y, r_ * .985, top, -14, HEXC, math.pi / 6, .09, .015)
@prop(892)
def HexCluster(p):  # 80 솟아오른 육각 기둥 무리(폭 24, 높이 26)
    R = random.Random(892); r_ = 2.35
    for x, y in hexgrid(r_, 12, 10):
        q = math.hypot(x * .92, y * 1.15)
        if q > 11.4: continue
        h = 25 * max(.05, 1 - q / 11.8) ** .95 * R.uniform(.60, 1.10); hexcol(p, R, x, y, r_ * .985, max(1.0, h), -2, tint((74, 74, 72), R.uniform(.9, 1.1)), math.pi / 6, .10, .05)
    for a, q in ((-2.2, 12.6), (-1.2, 12.2), (.2, 13.0), (2.6, 12.8), (-.6, 13.6)): M = at(math.cos(a) * q, math.sin(a) * q * .85, 1.3) @ rz(R.uniform(0, 360)) @ rx(84); b = len(p.pc); hexcol(p, R, 0, 0, 1.7, 2.4, -2.6, (74, 74, 72), 0, .1); d = p.d["Rock"]; v0, v1 = p.pc[-1]["v"]; d["v"][v0:v1] = [M @ v for v in d["v"][v0:v1]]
@prop(893)
def LavaCrust(p):  # 81 용암 위에 뜬 굳은 껍질(폭 22, 두께 7): 윗면은 밟고 서고, 옆구리는 벌겋게 달아 있음. 윗면 = z 0
    def f(X, Y, Z): a = np.arctan2(Y, X); R_ = 10.6 + 1.0 * np.sin(a * 3 + .5) + .6 * np.sin(a * 7 + 1) + .35 * np.sin(a * 13); q = np.sqrt(X * X + (Y * 1.16) ** 2); d = np.clip(-Z / 7.0, 0, 1.2); return np.maximum((q - R_ * np.sqrt(np.clip(1 - d ** 1.35, 0, 1)) - .01) * .8, Z - .12 * np.sin(X * .7) * np.sin(Y * .8)) + .95 * facets(X, Y, Z, (.2, .2, .22), 4, .8, 1.9, .5, .06) * _pb.ss(-.1, -1.4, Z) + .22 * facets(X, Y, Z, (.24, .24, .3), 8, .4, 1.0, 1.2, .05)
    vol(p, (-13, -11.5, -8.6), (13, 11.5, 1.4), .32, f, 1900, BLK)
def crusthook(e, c): P, N = e["P"], e["N"]; n = _n(P, .28, 3, 3); d1, d2, _, _ = _w(P * _F([.16, .16, .20]) + .3 * np.stack([_n(P, .3, 2, k) for k in (1, 2, 3)], 1), 1, 1, 9); ck = _pb.ss(.055, .010, d2 - d1) * _pb.ss(-.18, .05, n) * _pb.ss(12.5, 8.5, np.hypot(P[:, 0], P[:, 1] * 1.16) * (N[:, 2] > .5)); band = _pb.ss(1.15, .30, np.abs(P[:, 2] + 1.9 + 1.0 * n)) * (N[:, 2] < .6); bot = _pb.ss(-3.6, -6.4, P[:, 2]) * .55; m = np.clip(np.maximum(np.maximum(ck, band), bot), 0, 1); c = np.clip(c + _F([.42, .10, .02]) * _pb.ss(.9, -2.6, P[:, 2])[:, None] * .35, 0, 1); c = _pb.mx(c, _F([.86, .24, .05]) + 0 * c, _pb.ss(.08, .5, m)); return _pb.mx(c, _F([1.0, .62, .18]) + 0 * c, _pb.ss(.6, 1.0, m))
def ringblocks(p, R, r0, r1, z0, z1, n, col, off=0.0, mat="Rock", j=.06, b=.16):  # 둥글게 돌려 쌓은 석재 한 단
    for i in range(n):
        g = .012; a0, a1 = TAU * (i + off) / n + g, TAU * (i + 1 + off) / n - g; o, t = R.uniform(-j, j) * 2, R.uniform(-j, j); k = 3; b = .16; vs = []; fs = []
        for (ri, ro, z) in ((r0, r1 + o, z0), (r0, r1 + o, z1 + t - b), (r0, r1 + o - b, z1 + t)): vs += [V(math.cos(lerp(a0, a1, u / k)) * r_, math.sin(lerp(a0, a1, u / k)) * r_, z) for r_ in (ri, ro) for u in range(k + 1)]
        m = k + 1; I = lambda l, s_, u: l * 2 * m + s_ * m + u
        for l in (0, 1): fs += [[I(l, 1, u), I(l, 1, u + 1), I(l + 1, 1, u + 1), I(l + 1, 1, u)] for u in range(k)]; fs += [[I(l, 0, 0), I(l, 1, 0), I(l + 1, 1, 0), I(l + 1, 0, 0)], [I(l, 1, k), I(l, 0, k), I(l + 1, 0, k), I(l + 1, 1, k)]]
        fs += [[I(2, 0, u), I(2, 1, u), I(2, 1, u + 1), I(2, 0, u + 1)] for u in range(k)]; p.raw(mat, vs, fs, [tint(col, R.uniform(.86, 1.12))] * len(fs))
@prop(894, False)
def DeadAltar(p):  # 82 망자의 제단(지름 38, 높이 10): 닳은 큰 돌로 쌓은 둥근 계단 넷 위의 둥근 단, 단 둘레 띠에 해골, 맨 위는 통짜 돌판. 윗면 = z 10
    R = random.Random(894)
    for i, (r_, z0, z1, n) in enumerate(((19.0, -1, 1.5, 15), (16.2, 1.2, 3.0, 13), (13.4, 2.7, 4.5, 12), (11.2, 4.2, 5.8, 11))): ringblocks(p, R, r_ - 3.4, r_, z0, z1, n, SAND, i * .37, j=.09, b=.30)
    ringblocks(p, R, 6.5, 9.2, 5.5, 8.5, 12, tint(SAND, .62), .2, j=.03, b=.10); n = 48; vs, fs = [], []
    for r_, z in ((9.6, 8.3), (10.2, 8.55), (10.25, 9.45), (9.85, 9.98), (8.55, 10.0), (8.4, 9.90), (8.1, 9.90), (7.95, 10.0), (4.0, 10.0)): vs += [V(math.cos(TAU * j / n) * r_ * (1 + .010 * math.sin(j * 1.9) * (z < 9.9)), math.sin(TAU * j / n) * r_ * (1 + .010 * math.cos(j * 2.3) * (z < 9.9)), z + .05 * noise.noise(V(math.cos(TAU * j / n) * 3, math.sin(TAU * j / n) * 3, z)) * (z < 9.9)) for j in range(n)]
    vs.append(V(0, 0, 10.0)); fs = [[k * n + j, k * n + (j + 1) % n, (k + 1) * n + (j + 1) % n, (k + 1) * n + j] for k in range(8) for j in range(n)] + [[8 * n + j, 8 * n + (j + 1) % n, 9 * n] for j in range(n)]; p.raw("Rock", vs, fs, [SAND] * len(fs), True)
    for i in range(16): a = TAU * i / 16; skull4(p, at(math.cos(a) * 9.5, math.sin(a) * 9.5, 7.0) @ rz(math.degrees(a) + 90) @ rx(R.uniform(-6, 4)) @ rz(R.uniform(-8, 8)), 1.28, False)
def hexcliff(p, seed, W=44, top=(33, 47)):  # 자리 20 용암호수를 빙 두른 여섯모 돌기둥 벼랑(폭 44, 깊이 22, 높이 30~48): 뒤가 높고 호수 쪽으로 층층이 낮아짐. 기둥은 토막마다 조금씩 어긋나고 머리는 비스듬히 부러짐. 앞 = -Y(호수)
    R = random.Random(seed); r_ = 2.85
    for x, y in hexgrid(r_, W / 2, 12):
        if abs(x) > W / 2 + .4 or not -10.8 < y < 10.8: continue
        n = noise.noise(V(x * .085, y * .10, seed * .37)); f = (y - 3.0) / (13.8 if y < 3 else 9.0); hi = R.uniform(*top) + 11 * n; h = lerp(hi, R.uniform(2, 11), min(1, abs(f)) ** 1.25) * (1 - .16 * _pb.ss(W / 2 - 7, W / 2, np.float32(abs(x))))
        h = max(1.6, float(h) * R.uniform(.86, 1.10)); col = tint((64, 62, 64), R.uniform(.80, 1.16)); z = -3.0; ox = oy = 0; ang = math.pi / 6 + R.uniform(-.05, .05); q = r_ * .985
        while z < h - .1:
            l = R.uniform(8, 17); l = h - z if h - z - l < 5 else l; lastq = z + l > h - .1; hexcol(p, R, x + ox, y + oy, q, z + l, z - .3, col, ang, .075, .30 if lastq else .02); z += l; ox += R.uniform(-.22, .22); oy += R.uniform(-.22, .22); q *= R.uniform(.95, 1.0); ang += R.uniform(-.05, .05); col = tint(col, R.uniform(.94, 1.06))
    for i in range(9): x, y = R.uniform(-W / 2 + 2, W / 2 - 2), -R.uniform(10.6, 13.6); M = at(x, y, R.uniform(.4, 1.4)) @ rz(R.uniform(0, 360)) @ rx(R.uniform(70, 88)); b = len(p.pc); hexcol(p, R, 0, 0, 1.9, R.uniform(2, 4), -R.uniform(2, 4), (62, 60, 62), 0, .1, .2); d = p.d["Rock"]; v0, v1 = p.pc[-1]["v"]; d["v"][v0:v1] = [M @ v for v in d["v"][v0:v1]]
def lakeglow(e, c):  # 호수 쪽 옆면은 밑에서 올라온 용암 빛에 붉게 물들고, 돌기둥엔 가로로 간 가는 금
    P, N = e["P"], e["N"]; z = P[:, 2]; n = _n(P, .16, 3, 4); d1, d2, _, _ = _w(P * _F([.07, .07, .24]) + .10 * np.stack([_n(P, .3, 2, k) for k in (1, 2, 3)], 1), 1, 1, 8); c = c * (1 - .34 * _pb.ss(.022, .006, d2 - d1) * (N[:, 2] < .5) * _pb.ss(-.1, .12, _n(P, .10, 2, 6)))[:, None]; top = _pb.ss(.55, .85, N[:, 2]); c = c * (1 + .22 * top)[:, None]; k = np.exp(-np.maximum(z - 1.0 + 6 * n, 0) / 8.0) * _pb.ss(.35, -.75, N[:, 1]) * (N[:, 2] < .6) * _pb.ss(9, 0, P[:, 1]); return np.clip(c * (1 + .25 * k)[:, None] + _F([.235, .070, .012]) * k[:, None], 0, 1)
@prop(897)
def HexCliffA(p): hexcliff(p, 897)
@prop(898)
def HexCliffB(p): hexcliff(p, 898, top=(27, 43))
@prop(899)
def AltarCandles(p):  # 82 제단 위에 촛농을 흘리며 선 초(지름 20): 둘레를 따라 서너 자루씩 모여 섬. 놓는 면 = z 0. 심지 불 = Glow
    R = random.Random(899); W_ = (204, 190, 160)
    for g in range(9):
        a0 = TAU * g / 9 + R.uniform(-.18, .18)
        for i in range(R.choice((2, 3, 3, 4))):
            a, q = a0 + R.uniform(-.17, .17), R.uniform(6.9, 9.0); x, y = math.cos(a) * q, math.sin(a) * q; h = R.uniform(.7, 2.7); r_ = R.uniform(.26, .42); c = tint(W_, R.uniform(.88, 1.08)); p.lathe([(r_ * 2.0, 0), (r_ * 1.2, .20), (r_, .5), (r_ * .95, h - .06), (r_ * .72, h), (.02, h - .10)], at(x, y, 0), n=7, col=c, mat="Rock", smooth=True)
            for _ in range(R.randint(1, 2)): b, l = R.uniform(0, TAU), R.uniform(.3, .75) * h; p.tube([V(x + math.cos(b) * r_ * .98, y + math.sin(b) * r_ * .98, h - .04), V(x + math.cos(b) * r_ * 1.06, y + math.sin(b) * r_ * 1.06, h - l * .6), V(x + math.cos(b) * r_ * 1.02, y + math.sin(b) * r_ * 1.02, h - l)], [.07, .09, .05], sides=3, col=tint(c, 1.05), mat="Rock", smooth=True)
            p.tube([V(x, y, h - .15), V(x + .03, y, h + .20)], [.035, .03], sides=3, col=(40, 34, 32), mat="Rock"); p.lathe([(.02, h + .14), (.12, h + .38), (.075, h + .68), (.01, h + .98)], at(x, y, 0), n=4, col=(255, 196, 110), mat="Glow", smooth=True)
def altarhook(e, c): P, N = e["P"], e["N"]; q = np.hypot(P[:, 0], P[:, 1]); t = (N[:, 2] > .6) * (P[:, 2] > 9); g = (_pb.ss(.20, .08, np.abs(q - 8.3)) + _pb.ss(.12, .04, np.abs(q - 7.75))) * t; n = _n(P, .16, 4, 5); st = _pb.ss(-.05, .35, n) * (q < 7.2) * t; c = c * (1 - .52 * np.clip(g, 0, 1))[:, None]; return _pb.mx(c, c * _F([.66, .56, .50]), st * .75)
@prop(895, False)
def AltarGate(p):  # 83 제단 앞에 선 검은 돌문(폭 18, 높이 27, 지나는 틈 = 폭 11 높이 21)
    R = random.Random(895)
    for s_ in (-1, 1):
        z = -.6
        for i in range(6): h = R.uniform(2.6, 3.4) if i < 5 else 16.0 - z; p.chunk((R.uniform(3.2, 3.8), R.uniform(3.4, 4.0), h * 1.0), at(s_ * (7.3 + R.uniform(-.12, .12)), R.uniform(-.1, .1), z + h / 2), cuts=5, depth=(.01, .06), bevel=.08, jit=.025, rough=0, base=False, col=tint((66, 66, 72), R.uniform(.84, 1.14))); z += h
    for i in range(9): a = math.pi * (i + .5) / 9; p.chunk((3.7 * R.uniform(.94, 1.08), 3.7 * R.uniform(.94, 1.06), 7.3 * math.pi / 9 * 1.10), at(math.cos(a) * 7.3, 0, 16.0 + math.sin(a) * 7.3) @ ry(-math.degrees(a)), cuts=5, depth=(.01, .06), bevel=.08, taper=1.0, jit=.02, rough=0, base=False, col=tint((66, 66, 72), R.uniform(.84, 1.14)))
@prop(896)
def IronFireBowl(p):  # 84 세 발 달린 무쇠 화로(지름 9, 높이 6.4). 불자리 = (0, 0, 5.4)
    I_ = (64, 62, 66); p.lathe([(.05, 2.2), (1.8, 2.3), (3.1, 3.0), (3.7, 4.1), (3.8, 4.6), (4.15, 4.75), (4.15, 5.35), (3.6, 5.4), (3.45, 4.8), (2.6, 4.2), (.05, 4.1)], Matrix(), n=20, col=I_, mat="Iron"); p.lathe([(3.55, 3.55), (3.86, 3.6), (3.90, 3.9), (3.60, 3.95)], Matrix(), n=20, col=tint(I_, 1.1), mat="Iron")
    for i in range(4): a = TAU * (i + .5) / 4; d = V(math.cos(a), math.sin(a), 0); post(p, d * 2.7 + V(0, 0, 3.4), d * 3.7 + V(0, 0, .35), .75, .65, I_); p.chunk((1.2, .95, .45), Matrix.Translation(d * 3.95 + V(0, 0, .22)) @ rz(math.degrees(a)), cuts=4, depth=(.02, .08), bevel=.2, base=False, col=I_, mat="Iron")
    for a, t in ((.3, 30), (1.5, 42), (2.7, 28), (3.9, 38), (5.1, 34)): p.tube([V(math.cos(a) * 2.7, math.sin(a) * 2.7, 4.5), V(-math.cos(a) * .5, -math.sin(a) * .5, 6.0 + t * .012)], [.42, .34], sides=7, col=(56, 44, 40), mat="Wood", cap=(150, 84, 40)); embers(p, (0, 0, 4.4), 2.9, 36, (.16, .42), .9)
LAKE = dict(size=512, fit=.75, cool=.03, dirt=.12, streak=.1)
LOOK5.update(HexCauseway=dict(LAKE, no=79, see=79, size=1024, gain=.84), HexCluster=dict(LAKE, no=80, see=80, size=1024), HexCliffA=dict(LAKE, no=80, see=80, size=1024, fit=.7, gain=.70, hook=lakeglow), HexCliffB=dict(LAKE, no=80, see=80, size=1024, fit=.7, gain=.70, hook=lakeglow), AltarCandles=dict(LAKE, no=0, see=82, fit=0, dirt=0, glow=((255, 190, 100), .5, .5)), LavaCrust=dict(LAKE, see=81, no=0, fit=0, light=.62, hook=crusthook), DeadAltar=dict(LAKE, no=82, see=82, size=1024, hook=altarhook, fit=.6, light=.66, wear=1.2, wearw=2.0), AltarGate=dict(LAKE, no=83, see=83, gain=1.05), IronFireBowl=dict(LAKE, no=0, see=84, fit=0, light=.86, rust=.25, glow=((255, 120, 40), 1.4, .5)))

# ════════ 땅에 놓을 때 이어 주는 것: 낭떠러지 가장자리 · 원반 땅 테 · 6층 비석 · 지하실 살림 ════════
def brink(p, s, col, top_col, D=5.4, tris=1500, mat="Rock", amp=1.0, soft=0.0, k=.25, wd=(3.6, 7.6)):  # 끊긴 길 · 낭떠러지의 가장자리(폭 28, 윗면 = z 0~.5, 아래로 31). 낭떠러지 쪽 = 앞(-Y), 땅 쪽으로 6칸까지 덮음
    R = random.Random(s); P = pillars(R, 28, D, (30.0, 30.5), w=wd, step=.35, lean=.03, foot=0, ledge=3, lz=(9, 24)); o = s * 3.7
    for c in P: c["sx"] *= .05; c["sy"] *= .05; c["top"] = R.uniform(30.0, 30.45) if c["top"] > 26 else c["top"]; c["tilt"] *= .5
    F_ = pillar_field(P, back=6.2, k=k, body=(1.0, 30.12, .06))
    def f(X, Y, Z): lo = _pb.ss(-.5, -3.4, Z); return F_(X, Y, Z + 30) + lo * (facets(X, Y, Z, (.135, .135, .075), o, 1.0 * amp, 2.6 * amp, .8, .08) + .3 * facets(X, Y, Z, (.36, .36, .2), o + 9, .5, 1.1, 0, seed=15)) + (1 - lo) * (.22 * facets(X, Y, 0 * Z, (.20, .20, 1), o + 4, .8, 1.4, .8, .05) + .05 * grain3(X, Y, Z, (.9, .9, .9), o)) + soft * grain3(X, Y, Z, (.4, .4, .3), o)
    vol(p, (-14.7, -D - 3.6, -31.4), (14.7, 6.6, 1.6), .46, f, tris, col, mat, drop=lambda m, n: (m.y > 5.6 and n.y > .6) or m.z < -30.6 or (abs(m.x) > 14.2 and abs(n.x) > .8 and m.y > 1), face_col=lambda vs, g: top_col if min(vs[q].z for q in g) > -.75 else col)
@prop(901, False)
def HellBrinkA(p): brink(p, 901, BLK, (100, 94, 94))  # 지옥불 협곡의 끊긴 길 · 용암 낭떠러지
@prop(902, False)
def HellBrinkB(p): brink(p, 902, BLK, (100, 94, 94))
@prop(903, False)
def WailBrink(p): brink(p, 903, WAIL, (112, 126, 146), k=.5, amp=.8, wd=(4.6, 8.6))
@prop(904, False)
def FrostBrink(p): brink(p, 904, FICE, SNOW, k=.45, amp=.75, mat="Ice", wd=(4.4, 8.4)); snowtop(p, (-14.4, 14.4, -9, 6.2), -1.2, 904, 20, .22); hangice(p, 9, 904, zr=(-22, -2), W=26, D=8.6, L=(1.2, 4.2))
@prop(905, False)
def ShardBrink(p): brink(p, 905, SLT, (112, 104, 128))
def discring(p, s, col, n=30, r0=30.2, r1=34.4, h=1.15, two=True):  # 원반 땅을 두른 다듬은 돌 한 바퀴(바깥 반지름 34.4, 윗면 = h). 안은 돌판(게임에서 바닥 그림)
    R = random.Random(s)
    def blocks(a0, a1, n_, z0, z1, off, j, c):
        for i in range(n_):
            g = .10 / a1; t0, t1 = TAU * (i + off) / n_ + g, TAU * (i + 1 + off) / n_ - g; m_ = (t0 + t1) / 2; w_ = (a0 + a1) / 2 * (t1 - t0) * 1.035; dz = R.uniform(-j, j); mt = at(math.cos(m_) * (a0 + a1) / 2, math.sin(m_) * (a0 + a1) / 2, (z0 + z1) / 2 + dz) @ rz(math.degrees(m_) + 90 + R.uniform(-.7, .7)) @ rx(R.uniform(-1.2, 1.2)); p.chunk((w_, a1 - a0 + R.uniform(-.12, .25), z1 - z0), mt, cuts=6, depth=(.02, .14), bevel=.10, jit=.03, rough=0, base=False, col=tint(c, R.uniform(.86, 1.14)))
    blocks(r0 + 1.3, r1, n, -1.2, h * .56, 0, .05, tint(col, .9)); blocks(r0, r1 - 1.25, n - 6, -1.2, h, .4, .03, col)
@prop(906, False)
def DiscRingH(p): discring(p, 906, (92, 84, 82))
@prop(907, False)
def DiscRingW(p): discring(p, 907, (104, 118, 138))
@prop(908, False)
def DiscRingS(p): discring(p, 908, (106, 98, 122))
STL = (112, 116, 124)
@prop(909, False)
def SoulStele(p):  # 자리 10 의 비석(폭 5.6, 높이 10, 두께 1.8): 모서리가 닳은 두꺼운 돌판. 꼭대기에서 내려오는 금(Glow)은 열리면 빛남
    vol(p, (-3.4, -1.6, -.7), (3.4, 1.6, 10.6), .17, lambda X, Y, Z: np.maximum.reduce([np.abs(X) - (2.72 - .02 * Z + .05 * np.sin(Z * 1.7)), np.abs(Y) - (.86 - .008 * Z), Z - (9.85 - .10 * np.abs(X) - .12 * np.sin(X * 1.3 + .6)), (np.abs(X) + np.abs(Y)) * .72 - 2.38, -.6 - Z]) + .11 * facets(X, Y, Z, (.55, .55, .36), 7, .8, 2.0, .5, .05) + .05 * facets(X, Y, Z, (1.5, 1.5, 1.0), 3, .5, 1.1, 0, seed=15), 1100, STL)
    t = p.tree(["Rock"]); R = random.Random(909)
    def crack(pts, w):
        q = []
        for (x0, z0), (x1, z1) in zip(pts, pts[1:]): q += [(lerp(x0, x1, i / 5) + (R.uniform(-.05, .05) if i else 0), lerp(z0, z1, i / 5)) for i in range(5)]
        q.append(pts[-1])
        for sd in (-1, 1):
            vs, fs = [], []
            for i, (x, z) in enumerate(q): h = t.ray_cast(V(x, 3 * sd, z), V(0, -sd, 0)); y = (h[0].y if h[0] else .85 * sd) + .035 * sd; ww = w * (1 - .78 * i / (len(q) - 1)) * R.uniform(.75, 1.25); vs += [V(x - ww, y, z), V(x + ww, y, z)]
            for i in range(len(q) - 1): f = [2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2]; fs.append(f if sd < 0 else f[::-1])
            p.raw("Glow", vs, fs, [(120, 190, 255)] * len(fs))
    crack([(.10, 9.75), (.32, 8.3), (-.10, 7.1), (.22, 5.7), (.02, 4.4), (.30, 3.3)], .105); crack([(-.06, 7.2), (-.62, 6.5), (-.78, 5.6)], .055); crack([(.20, 5.8), (.80, 5.0), (.92, 4.2)], .05); crack([(.30, 8.4), (.86, 7.9)], .045)
@prop(910, False)
def SoulChains(p):  # 비석을 옭아맨 쇠사슬(비석과 같은 자리): 앞뒤에서 엇갈리고 가운데 둥근 자물쇠. 소울이터를 잡으면 끊어져 내림
    IR = (74, 70, 72); b = 1.12; e = 3.02
    for a, c in ((7.0, 2.0), (2.2, 7.2)):
        path = [V(-e, -b, a), V(0, -b - .16, (a + c) / 2), V(e, -b, c), V(e + .12, 0, c - .10), V(e, b, c), V(0, b + .12, (a + c) / 2 + .2), V(-e, b, a), V(-e - .12, 0, a + .10), V(-e, -b, a)]; pts = []
        for q0, q1 in zip(path, path[1:]): n = max(2, int((q1 - q0).length / .5)); pts += [q0.lerp(q1, i / n) + V(0, 0, -.16 * math.sin(math.pi * i / n) * (1 if (q1 - q0).length > 2 else 0)) for i in range(n)]
        chain(p, pts, .95, .62, .125, IR)
    chain(p, [V(-e, -b, 7.0), V(-e - .5, -b - .5, 4.6), V(-e - .9, -b - 1.3, 2.0), V(-e - 1.7, -b - 2.0, .25), V(-e - 3.0, -b - 2.4, .16)], .95, .62, .125, IR); chain(p, [V(e, -b, 7.2), V(e + .6, -b - .6, 4.4), V(e + 1.0, -b - 1.2, 1.8), V(e + 2.0, -b - 1.8, .22), V(e + 3.2, -b - 1.7, .16)], .95, .62, .125, IR)
    p.lathe([(.05, -.30), (.62, -.30), (.80, -.18), (.80, .18), (.62, .30), (.05, .30)], at(0, -b - .38, 4.55) @ rx(90), n=14, col=tint(IR, 1.1), mat="Iron"); p.lathe([(.05, .30), (.30, .30), (.26, .42), (.05, .44)], at(0, -b - .38, 4.55) @ rx(90), n=10, col=tint(IR, .7), mat="Iron")
@prop(911, False)
def SoulDais(p):  # 비석을 받친 둥근 단 셋(지름 26, 높이 3.0)과 앞 계단
    R = random.Random(911); [ringblocks(p, R, a, b, z0, z1, n, tint((98, 106, 120), k), o) for a, b, z0, z1, n, k, o in ((8.6, 13.0, -1.2, 1.05, 22, .90, 0), (5.2, 10.4, -.4, 2.05, 18, 1.0, .37), (2.6, 8.0, .4, 3.0, 13, 1.08, .2), (.1, 2.7, .4, 2.98, 6, 1.02, .4))]
    for i in range(3): p.chunk((7.4 - i * .5, 2.2, .98 * (i + 1) + .6), at(0, -13.6 + i * 1.9, (.98 * (i + 1) - .6) / 2), cuts=6, depth=(.02, .10), bevel=.09, jit=.02, rough=0, base=False, col=tint((98, 106, 120), .96 + .05 * i))
JARS = ((150, 84, 52), (122, 66, 44), (168, 110, 70), (98, 62, 50), (134, 96, 66))
@prop(912)
def JarShelf(p):  # 자리 18 지하실의 선반(폭 11, 깊이 2.6, 높이 9): 두꺼운 널 세 칸에 그을린 항아리. 뒤 = +Y 벽
    R = random.Random(912); W_ = (92, 66, 46)
    for x in (-5.2, 0, 5.2): post(p, V(x, -.9, -.2), V(x, -.9, 9.0), .62, .55, W_); post(p, V(x, .95, -.2), V(x, .95, 9.0), .62, .55, tint(W_, .85))
    for z in (1.1, 4.1, 7.0): [plank(p, V(-5.7, y, z), V(5.7, y, z), .92, .30, tint(W_, R.uniform(.86, 1.12))) for y in (-.82, .02, .86)]
    for z, hi in ((1.28, 2.4), (4.28, 2.3), (7.18, 1.9)):
        x = -4.9
        while x < 4.9:
            r_ = R.uniform(.42, .86); x += r_
            if x > 4.9: break
            if abs(abs(x) - 0) > .5 and R.random() < .88: jar(p, x, R.uniform(-.25, .25), z, r_ * .92, min(hi, r_ * R.uniform(1.8, 2.7)), R.choice(JARS), neck=R.uniform(.42, .62), cork=R.random() < .4)
            x += r_ + R.uniform(.05, .5)
@prop(913)
def CellarLadder(p):  # 자리 18 지하실 사다리(폭 3.4, 높이 13): 위로 기댐. 밑 = 앞(-Y) 2.2, 꼭대기 = 뒤 벽(+Y)
    W_ = (96, 72, 50); [post(p, V(sd * 1.5, -2.0, -.2), V(sd * 1.38, .9, 13.0), .52, .46, W_, bow=.10 * sd) for sd in (-1, 1)]
    for i in range(9): k = (i + .7) / 9.4; q = V(0, lerp(-2.0, .9, k) - .12, 13 * k); post(p, q + V(-1.95, 0, .06 * math.sin(i * 3)), q + V(1.95, 0, -.05 * math.sin(i * 2)), .36, .34, tint(W_, .9 + .05 * (i % 4)))
LOOK5.update(HellBrinkA=dict(HELLL, see=22, clay=30), HellBrinkB=dict(HELLL, see=22, clay=30), WailBrink=dict(WAILL, see=42), FrostBrink=dict(LOOK5["FrostWallA"], see=54), ShardBrink=dict(LOOK5["ShardWallA"], see=86, hook=None),
    DiscRingH=dict(size=1024, no=0, see=36, fit=0, dirt=.12, streak=.05, light=.92), DiscRingW=dict(size=1024, no=0, see=39, fit=0, dirt=.10, streak=.05, cool=.03), DiscRingS=dict(size=1024, no=0, see=88, fit=0, dirt=.10, streak=.05),
    SoulStele=dict(size=1024, no=0, see=43, fit=0, dirt=.12, streak=.18, cool=.04, glow=((120, 190, 255), .8, .3)), SoulChains=dict(size=512, no=0, see=34, fit=0, rust=.45, dirt=.05), SoulDais=dict(size=1024, no=0, see=39, fit=0, dirt=.12, streak=.10, cool=.03), JarShelf=dict(size=512, no=0, see=78, fit=0, light=.96), CellarLadder=dict(size=512, no=0, see=78, fit=0))

# ════════ 칠하는 법(5층부터): 시안 · 트리포 그림처럼 면은 매끈하게, 빛과 모서리는 또렷하게 ════════
S2 = dict(style=2)
for _k, _v in LOOK5.items(): _v.setdefault("style", 2)

# ════════ 먼 자리용(F5_LOW) ════════
if LOW:
    _shard, _boulder5, _tube = shard, boulder5, None
    def shard(p, b, t, r, n=6, col=ICE, bulge=.28, seg=4):
        if (Vector(t) - Vector(b)).length > 2.6: _shard(p, b, t, r * 1.3, 3, col, bulge, 1)
    def boulder5(p, R, c, d, n=30, cuts=6, col=BLK, mat="Rock", bevel=.03, m=None, bumps=0, flat=.25):
        if max(d) > 1.25: _boulder5(p, R, c, d, min(n, 9), min(cuts, 1), col, mat, 0, m, 0, flat)
    def embers(*a, **k): pass
    def bush5(p, x, y, h, seed, col, n=8, r_=.24):  # 굵은 가지 몇 가닥만
        R = random.Random(seed)
        for i in range(n):
            a = TAU * i / n + R.uniform(-.3, .3); k = .5 if i % 3 == 0 else 1.15; d = V(math.cos(a) * k, math.sin(a) * k, 1).normalized(); q = V(x, y, -.2) + d * h * .34; p.tube([V(x, y, -.2), q, q + (d + V(R.uniform(-.5, .5), R.uniform(-.5, .5), .2)).normalized() * h * .34], [r_ * 1.4, r_ * 1.2, r_ * .5], sides=3, col=col, mat="Wood", caps=False)
            for _ in range(2): p.tube([q, q + (d + V(R.uniform(-1.2, 1.2), R.uniform(-1.2, 1.2), R.uniform(-.3, .6))).normalized() * h * .30], [r_ * 1.0, r_ * .4], sides=3, col=col, mat="Wood", caps=False)
    for _v in LOOK5.values(): _v["size"] = 256
