# 5층 대마경 소품을 블렌더로 직접 만드는 도구(시안 assets/floor5/5층_시안_*.jpg 의 번호). 재료 함수는 floor4_props.py 까지의 것을 그대로 씀
#   굽기 python3 tools/floor5_paint.py <폴더> <이름,…> → merge → 올리기 → tools/floor5_kit.luau
# 절벽 판 = 폭 28(칸 사이 길 하나) · 앞 = -Y · 벽 선 = y 0(뒤는 지형 속) · 바닥 = z 0. 꼭대기는 지형(46)보다 높이 솟아 들쭉날쭉
import sys, os, math, random
_h5 = os.path.dirname(os.path.abspath(__file__)); _s4 = open(os.path.join(_h5, "floor4_props.py"), encoding="utf-8").read()
exec(compile(_s4, "floor4_props", "exec"))
PROPS.clear(); LOOK5 = {}
BLK, BLK_L = (62, 58, 58), (92, 86, 84); WAIL, WAIL_D = (74, 98, 124), (46, 62, 82); FICE, FICE_D = (150, 184, 196), (104, 138, 152); SLT, SLT_L = (92, 82, 108), (126, 116, 142); ASHC, ASHC_L = (150, 145, 138), (186, 180, 172); MOSSB = (92, 82, 66)
_w = _pb.worley; _n = _pb.fbm


# ════════ 덩어리를 식으로 빚는 도구 ════════
def vol(p, lo, hi, h, field, tris, col, mat="Rock", drop=None, zcut=None, kind="clay", face_col=None):  # field(X, Y, Z) < 0 = 속. drop(면 가운데, 법선) = 뺄 면(벽 속)
    from skimage.measure import marching_cubes
    lo, hi = np.array(lo, float), np.array(hi, float); n = np.ceil((hi - lo) / h).astype(int) + 1; Zg, Yg, Xg = np.meshgrid(*(lo[a] + np.arange(n[a], dtype=_F) * h for a in (2, 1, 0)), indexing="ij"); D = np.asarray(field(Xg, Yg, Zg), _F)
    for a in range(3): s0, s1 = [slice(None)] * 3, [slice(None)] * 3; s0[a], s1[a] = 0, -1; D[tuple(s0)] = np.maximum(D[tuple(s0)], .3); D[tuple(s1)] = np.maximum(D[tuple(s1)], .3)
    v, f, _, _ = marching_cubes(D, 0.0); X = v[:, ::-1] * h + lo
    if float((X[f[:, 0]] * np.cross(X[f[:, 1]], X[f[:, 2]])).sum()) < 0: f = f[:, ::-1]
    vs, fs = lessen(X.tolist(), f.tolist(), tris); vs = [Vector(q) for q in vs]
    if drop or zcut is not None:
        keep = []
        for g in fs:
            a, b, c = vs[g[0]], vs[g[1]], vs[g[2]]; m = (a + b + c) / 3; nn = (b - a).cross(c - a); nn = nn.normalized() if nn.length > 1e-9 else V(0, 0, 1)
            if (drop and drop(m, nn)) or (zcut is not None and max(a.z, b.z, c.z) < zcut): continue
            keep.append(g)
        fs = keep
    p.raw(mat, vs, fs, [face_col(vs, g) if face_col else col for g in fs], True); "pc" in p.__dict__ and p.pc[-1].update(kind=kind); return vs, fs
def pts3(X, Y, Z, s=(1, 1, 1), o=0.0): return np.stack([X.ravel() * s[0] + o, Y.ravel() * s[1] + o * .7, Z.ravel() * s[2] + o * 1.3], 1).astype(_F)
def facets(X, Y, Z, s, o=0.0, a=1.0, b=1.2, crack=.4, w=.10, wob=.45, seed=5):  # 깨진 면: 칸마다 기운 평면 + 사이 금
    q = pts3(X, Y, Z, s, o); q = q + wob * np.stack([_n(q, .8, 2, seed + 1), _n(q, .8, 2, seed + 2), _n(q, .8, 2, seed + 3)], 1); d1, d2, i, v = _w(q, 1, 1, seed); e = d2 - d1; so = _pb.ss(0, .16, e)
    r = ((i - .5) * a + (v * _pb.dirs(i)).sum(1) * b) * so + crack * (1 - _pb.ss(w * .3, w, e)); return r.reshape(X.shape)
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
        D = np.maximum.reduce([np.abs(X) - W / 2 - .45, -Y - body[0], Y - back, Z - body[1] - 1.6 * np.sin(X * .7)]).astype(_F)
        for c in P:
            x = X - c["lean"] * Z; y = -(Y); a, b, m = c["a"], c["b"], c["m"]; d1, d2, d3 = c["d"]; sb = 0
            for zs, ds in c["step"]: sb = sb + ds * _pb.ss(zs - .8, zs + .8, Z + .35 * (x - m))
            y = y + sb + c["tilt"] * Z
            def pl(xa, ya, xb, yb): nx, ny = -(yb - ya), xb - xa; L_ = math.hypot(nx, ny); return ((x - xa) * nx + (y - ya) * ny) / L_
            g = np.maximum.reduce([a - x, x - b, pl(a, d1, m, d2), pl(m, d2, b, d3), Y - back, (Z - (c["top"] + c["sx"] * (x - m) - c["sy"] * (y + 2))) * .8]); D = smin(D, g, k)
        return D
    return f
BACK = lambda m, n: (n.y > .55 and m.z < 45 and m.y > 1.2) or m.z < -.9 or (m.y > 2.2 and m.z < 44)  # 지형에 파묻히는 뒷면


# ════════ 절벽 네 가지(협곡마다) ════════
def hellwall(p, seed, W=28, D=7.6, top=(49, 60), tris=2900, **k):  # 19 새까만 화산 절벽: 모난 돌기둥이 겹겹이 · 가로 턱 · 깊은 금
    R = random.Random(seed); P = pillars(R, W, D, top, foot=3, ledge=4, **k); F_ = pillar_field(P, W=W); o = seed * 3.7
    vol(p, (-W / 2 - .7, -D - 3.2, -1.4), (W / 2 + .7, 3.4, top[1] + 5), .46, lambda X, Y, Z: F_(X, Y, Z) + facets(X, Y, Z, (.13, .13, .070), o, .8, 1.7, .60, .07) + facets(X, Y, Z, (.34, .34, .20), o + 9, .14, .34, .10, .08, seed=15) + .10 * grain3(X, Y, Z, (.9, .9, .6), o), tris, BLK, drop=BACK)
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
HELLL = dict(BIG, no=20, see=19, gain=1.12)
walls("HellWall", (11, 27, 43), hellwall, HellMoss, far=(16, 52, .5), **HELLL)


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
        D = F_(X, Y, Z) + amp * facets(X, Y, Z, s, o, .7, 1.4, crack, .09, wob) + fine * facets(X, Y, Z, (.45, .45, .28), o + 9, .5, 1.1, .4, .10, seed=15) + (.10 + soft) * grain3(X, Y, Z, (.8, .8, .5), o)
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
def wailwall(p, seed, W=28, D=7.6, top=(48, 58), tris=2500):
    R = random.Random(seed); P = pillars(R, W, D, top, w=(3.6, 7.0), foot=2, ledge=2, lz=(10, 30), lean=.04, step=.3); F0 = pillar_field(P, k=1.5, W=W); o = seed * 3.7; n = R.randint(3, 4); H = []; face = seed % 3 == 1
    if face: cx, cz = R.uniform(-3, 3), R.uniform(20, 26); H += [(cx - 3.6, -5.2, cz + 9.5, (2.0, 4.6, 2.5), 14), (cx + 3.6, -5.2, cz + 9.8, (2.1, 4.6, 2.4), -14), (cx + R.uniform(-.6, .6), -5.4, cz, (2.9, 5.4, 6.2), R.uniform(-5, 5)), (cx, -8.4, cz + 6.4, (.9, 2.4, 1.2), 0)]; H = [(x, y - 2.6, z, r, a) for x, y, z, r, a in H]; n = 0
    F_ = (lambda X, Y, Z: smin(F0(X, Y, Z), (np.sqrt(((X - cx) / 8.2) ** 2 + ((Y + 1.5) / 8.0) ** 2 + ((Z - cz - 3.5) / 14.5) ** 2) - 1) * 8.0, 2.6)) if face else F0
    for i in range(n): r = R.uniform(1.7, 3.3); H.append((lerp(-W / 2 + 4.5, W / 2 - 4.5, (i + R.uniform(.25, .75)) / n), -4.4, R.uniform(9, 42), (r, R.uniform(4.2, 5.2), r * R.uniform(1.25, 2.0)), R.uniform(-22, 22)))
    H += [(x + R.uniform(-1, 1) * 4.4, -4.8, z + R.uniform(-6, 6), (R.uniform(.6, 1.2), 2.8, R.uniform(.7, 1.6)), 0) for x, y, z, r, a in H]
    vol(p, (-W / 2 - .7, -D - 3.0, -1.4), (W / 2 + .7, 3.4, top[1] + 4), .46, lambda X, Y, Z: dents(F_(X, Y, Z) + 2.1 * grain3(X, Y, Z, (.20, .20, .050), o, 3) + .60 * grain3(X, Y, Z, (.65, .65, .10), o + 5, 2) + facets(X, Y, Z, (.12, .12, .05), o, .2, .5, .36, .04), X, Y, Z, H), tris, WAIL, drop=BACK)
WAILL = dict(BIG, wear=.35, wearw=3.4, no=37)
walls("WailWall", (12, 28, 44), wailwall, far=(16, 52, .5), **WAILL)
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
        for _ in range(R.randint(*per)): a = x + R.uniform(-2.6, 2.6); g = t.ray_cast(V(a, ed + .35, h[0].z + 2), down); z = g[0].z if g[0] and abs(g[0].z - h[0].z) < 1.6 else h[0].z; l = lerp(L[0], L[1], R.random() ** 1.7); shard(p, (a, ed + .12, z - .1), (a + R.uniform(-.1, .1), ed - .05, z - .5 - l), .30 + .085 * l, 6, tint(ICE, R.uniform(.92, 1.08)), 0, 4)
        c += 1
def frostwall(p, seed, W=28, D=7.4, top=(49, 60), tris=2500):
    R = random.Random(seed); P = pillars(R, W, D, top, w=(4.4, 8.6), foot=3, ledge=4, lean=.03, step=.5, lz=(12, 40)); F_ = pillar_field(P, k=1.1, W=W); o = seed * 3.7
    vol(p, (-W / 2 - .7, -D - 3.2, -1.4), (W / 2 + .7, 3.4, top[1] + 4), .46, lambda X, Y, Z: F_(X, Y, Z) + facets(X, Y, Z, (.12, .12, .055), o, .7, 1.5, .5, .06) + .45 * grain3(X, Y, Z, (.35, .35, .08), o + 5, 3), tris, FICE, "Ice", drop=BACK); hangice(p, 9, seed + 3)
def oldice(e, c, lo=(.17, .29, .33), hi=(.54, .69, .72), snow=(.78, .86, .89), up=.42):  # 묵은 얼음: 청록빛 잿빛 속살 + 위를 보는 면과 턱 밑으로 흘러내린 흰 눈
    P, N = e["P"], e["N"]; i = np.nonzero(e["m"] == "Ice")[0]
    if len(i): lu = c[i] @ _F([.3, .59, .11]); a, b = np.percentile(lu, (4, 95)); t = np.clip((lu - a) / max(.03, b - a), 0, 1); q = _pb.mx(np.broadcast_to(_F(lo), (len(i), 3)), np.broadcast_to(_F(hi), (len(i), 3)), t.astype(_F)); n = _n(P[i], .35, 3, 41) * .5 + _n(np.stack([P[i][:, 0] * 1.1, P[i][:, 1] * 1.1, P[i][:, 2] * .22], 1), 1, 3, 42) * .7; m = _pb.ss(up - .16, up + .2, N[i][:, 2] + n * .75); c[i] = _pb.mx(q, _F(snow) * (.86 + .2 * t[:, None]), m * .92)
    j = np.nonzero(e["m"] == "Snow")[0]
    if len(j): lu = c[j] @ _F([.3, .59, .11]); a, b = np.percentile(lu, (6, 94)); t = np.clip((lu - a) / max(.03, b - a), 0, 1).astype(_F); c[j] = _pb.mx(np.broadcast_to(_F([.44, .56, .63]), (len(j), 3)), np.broadcast_to(_F([.82, .89, .915]), (len(j), 3)), t)
    return c
ICELOOK = dict(size=1024, wear=.6, wearw=2.4, dirt=0, streak=.15, ao=.9, hook=oldice, fit=0)
walls("FrostWall", (13, 29, 45), frostwall, see=49, far=(16, 52, .5), **ICELOOK)
def frostcorner(p, s):
    R = random.Random(s); crag(p, s, [cg(R, 0, 0, 5.6, 57, .02, .15)] + [cg(R, math.cos(a) * 4.2, math.sin(a) * 4.2, R.uniform(2.6, 3.8), R.uniform(24, 54), .03, .2) for a in [TAU * i / 6 + R.uniform(-.3, .3) for i in range(6)]] + [cg(R, math.cos(a) * 6.0, math.sin(a) * 6.0, R.uniform(1.8, 2.8), R.uniform(4, 13), .07, .5) for a in [TAU * i / 5 + R.uniform(-.4, .4) for i in range(5)]], 1500, .5, FICE, .9, (.13, .13, .06), k=1.1, fine=.15, soft=.2, mat="Ice")
    for a in range(4): q = rz(90 * a + 20); [shard(p, q @ V(x, -5.6 - abs(x) * .05, z), q @ V(x, -5.8, z - l), .3 + .08 * l) for x, z, l in [(R.uniform(-2.5, 2.5), R.uniform(16, 44), R.uniform(1.5, 6)) for _ in range(5)]]
walls("FrostCorner", (7, 14), frostcorner, see=49, far=(16, 52, .5), **ICELOOK)


# ──── 깨진 거울 협곡 벽: 보랏빛 점판암에 거울 조각이 박힘
def mirror5(t):  # 낡은 거울 조각: 뿌연 은빛 · 비스듬한 빛줄기 · 실금 · 가장자리의 녹
    q = t.p; W_ = np.maximum(t.W, .4); d = (t.g[:, 0] * .55 + t.g[:, 1] * .85) / np.maximum(t.dim0, .5); st = _n(np.stack([d * 5.5 + t.r * 9, 0 * d, 0 * d], 1), 1, 2, 3); cl = _n(q, .30, 4, 4); sp = _n(q, 1.4, 3, 6); a, b, i, v = _w(q + .4 * _n(q, .5, 2, 7)[:, None], .16, 1, 8); ck = 1 - _pb.ss(.002, .013, b - a); a2, b2, _, _ = _w(q + 7, .42, 1, 9); c2 = (1 - _pb.ss(.002, .012, b2 - a2)) * _pb.ss(.02, .25, _n(q, .3, 2, 10))
    k = .80 + .34 * _pb.ss(-.05, .35, st) + .30 * cl; c = _F([.62, .67, .70]) * k[:, None]; ru = _pb.ss(.10, .42, cl * .5 + sp * .5 + .55 * _pb.ss(.33, .50, np.abs(t.g[:, 1]) / W_) + .35 * _pb.ss(.38, .5, np.abs(t.g[:, 0]) / np.maximum(t.dim0, .5)) - .18); c = _pb.mx(c, _F([.36, .34, .36]) + 0 * c, ru * .8)
    low = _pb.ss(.15, -.35, t.g[:, 0] / np.maximum(t.dim0, .5) * np.sign(t.ax[:, 2] + 1e-6)); fl = np.clip(low * (.55 + 1.3 * _n(np.stack([q[:, 0], q[:, 1], q[:, 2] * .45], 1), .8, 3, 12)), 0, 1); c = _pb.mx(c, _F([1.0, .50, .16]) + 0 * c, fl * (t.c[:, 2] < .77) * .8); c = _pb.mx(c, _F([.36, .66, .92]) + 0 * c, fl * (t.c[:, 0] < .76) * .65)  # 비친 불빛 · 얼음빛은 바탕색으로 골라 둔 조각만
    c = c * (1 - .62 * np.maximum(ck, .6 * c2))[:, None]; return c, -.02 * ck
_pb.PAINT.update(Mirror=mirror5); MATS.update(Mirror=.25)
MIR, MIR_F, MIR_I = (200, 206, 210), (200, 206, 188), (186, 206, 210)
def plate5(p, M, L, w, th=.34, n=7, seed=0, tip=1.0, col=MIR):  # 거울 조각 한 장: 길쭉한 다각형 판. M = 놓을 자리(밑 가운데 = 원점, 길이 = +Z, 앞 = -Y)
    R = random.Random(seed); L_, R_ = [], []; m = n // 2 + 1
    for i in range(m): t = i / m; q = w / 2 * (1 - .82 * tip * t ** 1.5) * R.uniform(.80, 1.18); L_.append((-q + R.uniform(-.08, .08) * w, L * (t + R.uniform(-.05, .05) if i else 0))); R_.append((q * R.uniform(.8, 1.1), L * (t + R.uniform(-.05, .05) if i else R.uniform(0, .06))))
    P = L_ + [(R.uniform(-.2, .2) * w, L)] + R_[::-1]; k = len(P); cx, cz = sum(a for a, _ in P) / k, sum(b for _, b in P) / k; ins = lambda q, e: (cx + (q[0] - cx) * e, cz + (q[1] - cz) * e)
    f, b = [M @ V(a, -th / 2, z) for a, z in [ins(q, .965) for q in P]], [M @ V(a, th / 2, z) for a, z in [ins(q, .965) for q in P]]; e = [M @ V(a, 0, z) for a, z in P]; vs = f + e + b; fs = [list(range(k))]; a_, b_, c_ = vs[0], vs[k // 3], vs[2 * k // 3]; flip = (b_ - a_).cross(c_ - a_).dot(M.to_3x3() @ V(0, -1, 0)) < 0
    fs += [[2 * k + i for i in range(k)][::-1]] + [[i, k + i, k + (i + 1) % k, (i + 1) % k] for i in range(k)] + [[k + i, 2 * k + i, 2 * k + (i + 1) % k, k + (i + 1) % k] for i in range(k)]; p.raw("Mirror", vs, [g[::-1] for g in fs] if flip else fs, [col] * len(fs)); return P
def shardin(p, n, seed, zr=(4, 44), W=25, size=(3.6, 10.5), mats=("Rock",)):  # 절벽에 박힌 조각들
    R = random.Random(seed); t = p.tree(list(mats)); done = []; tries = 0
    while len(done) < n and tries < 500:
        tries += 1; x, z = R.uniform(-W / 2, W / 2), R.uniform(*zr); h = t.ray_cast(V(x, -30, z), V(0, 1, 0))
        if not h[0] or h[1].y > -.55 or any((h[0] - q).length < 7.5 for q in done): continue
        L = lerp(*size, R.random() ** 1.5); w = L * R.uniform(.34, .6); q = h[1]; f = (-q).to_track_quat("Y", "Z").to_matrix().to_4x4(); done.append(h[0].copy()); plate5(p, Matrix.Translation(h[0] + q * .32) @ f @ ry(R.uniform(-32, 32)) @ rx(R.uniform(-7, 7)) @ at(0, 0, -L * .45), L, w, seed=R.randint(0, 9999), tip=R.uniform(.5, 1.1), col=R.choice((MIR, MIR, MIR, MIR_F, MIR_I)))
def shardwall(p, seed, W=28, D=7.2, top=(49, 60), tris=2500):
    R = random.Random(seed); P = pillars(R, W, D, top, w=(3.0, 6.4), foot=3, ledge=3, lean=.07, step=.45)
    for c in P: c["sx"] *= 1.9
    F_ = pillar_field(P, W=W); o = seed * 3.7
    vol(p, (-W / 2 - .7, -D - 3.2, -1.4), (W / 2 + .7, 3.4, top[1] + 6), .46, lambda X, Y, Z: F_(X + .10 * Z * 0, Y, Z) + facets(X, Y, Z, (.15, .15, .060), o, .7, 1.4, .55, .07) + facets(X, Y, Z, (.36, .36, .16), o + 9, .12, .30, .10, .08, seed=15), tris, SLT, drop=BACK); shardin(p, 6, seed + 2)
def silver(e, c):  # 거울 조각은 은빛으로(시안색 맞추기에 물든 것을 되돌림). 불빛 · 얼음빛이 비친 자리는 남김
    i = np.nonzero(e["m"] == "Mirror")[0]
    if len(i): lu = c[i] @ _F([.3, .59, .11]); a, b = np.percentile(lu, (4, 96)); t = np.clip((lu - a) / max(.03, b - a), 0, 1).astype(_F); d = c[i] - lu[:, None]; d = d - np.median(d, 0); s_ = _pb.ss(.05, .16, np.abs(d).max(1)); c[i] = np.clip((.20 + .52 * t)[:, None] * _F([.94, 1.0, .995]) * (1 - .30 * _pb.ss(.0, .45, _n(e["P"][i], .22, 3, 77)))[:, None] + d * (1.7 * s_)[:, None], 0, 1)
    return c
SLATE5 = dict(BIG, no=86, hook=silver)
walls("ShardWall", (15, 31, 47), shardwall, far=(16, 52, .5), **SLATE5)
def shardcorner(p, s):
    R = random.Random(s); crag(p, s, [cg(R, 0, 0, 5.4, 57, .02, .2)] + [cg(R, math.cos(a) * 4.0, math.sin(a) * 4.0, R.uniform(2.4, 3.6), R.uniform(24, 54), .04, .2, sl=1.0) for a in [TAU * i / 6 + R.uniform(-.3, .3) for i in range(6)]] + [cg(R, math.cos(a) * 6.0, math.sin(a) * 6.0, R.uniform(1.6, 2.6), R.uniform(4, 15), .08, .4, sl=1.0) for a in [TAU * i / 5 + R.uniform(-.4, .4) for i in range(5)]], 1500, .5, SLT, s=(.15, .15, .065))
    t = p.tree(["Rock"])
    for i in range(5):
        a, z = TAU * i / 5 + R.uniform(-.4, .4), R.uniform(6, 42); d = V(math.cos(a), math.sin(a), 0); h = t.ray_cast(d * 30 + V(0, 0, z), -d)
        if h[0]: L = R.uniform(3, 7); plate5(p, Matrix.Translation(h[0] + h[1] * .3) @ (-h[1]).to_track_quat("Y", "Z").to_matrix().to_4x4() @ ry(R.uniform(-30, 30)) @ at(0, 0, -L * .45), L, L * R.uniform(.35, .55), seed=R.randint(0, 999))
walls("ShardCorner", (8, 16), shardcorner, far=(16, 52, .5), **SLATE5)


# ════════ 큰 바위(협곡마다) ════════
def ring(R, n, r0, r1, rad, top, **k): return [cg(R, math.cos(a) * q, math.sin(a) * q, R.uniform(*rad), R.uniform(*top), **k) for a, q in [(TAU * i / n + R.uniform(-.35, .35), R.uniform(r0, r1)) for i in range(n)]]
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
def HellArch(p):  # 24 검은 바위 아치(다리 사이 27, 높이 36): 길을 가로지름
    span(p, 703, [(-18.5, .4, -2), (-18, .2, 12), (-15, 0, 23), (-7, -.4, 30.5), (3, .2, 32), (12, .4, 27), (17.4, .2, 15), (19, 0, -2)], [5.4, 4.6, 4.2, 3.4, 3.2, 3.9, 4.6, 5.6], 2600, .48, amp=2.0); R = random.Random(3); [crag(p, 90 + i, [cg(R, x, y, r, z, .1, .5), cg(R, x + 1.4, y - .8, r * .7, z * .6, .1, .5)], 260, .4, amp=.7) for i, (x, y, r, z) in enumerate(((-15, -4.4, 2.2, 5), (15.4, -4.2, 2.4, 6), (20.8, 3.6, 2.2, 4)))]
@prop(704, False)
def WailSpan(p):  # 42 머리 위로 걸린 끊긴 돌다리(두 벽 사이 40, 높이 30~36). 가운데가 끊김
    R = random.Random(9); cut = lambda D, X, Y, Z: smax(smax(D, Z - (36.2 - .012 * X * X + .5 * np.sin(X * .9)), .3), 3.6 - np.abs(X + 1.5 + .35 * (Z - 34) + .8 * np.sin(Y * .8 + Z * .5)), .4); span(p, 704, [(-21, 0, 26), (-16, .2, 32), (-7, 0, 34.6), (4, -.2, 34.4), (14, 0, 32.4), (21, .2, 27)], [5.2, 3.8, 2.9, 2.7, 3.6, 5.2], 1900, .42, WAIL, 1.0, (.14, .14, .10), soft=.5, zcut=None, crack=.35, extra=cut, sq=.72, fine=.15)
@prop(705)
def LeanRock(p):  # 38 비스듬히 기운 바위(폭 9, 높이 21)
    R = random.Random(705); crag(p, 705, [(0, 0, 4.6, 21, (.30, .0), .42, -3, 5, .5, (-.55, .2)), (2.4, -.8, 3.4, 14, (.30, .02), .4, -3, 5, 1.2, (-.5, .1)), (-3.4, -.4, 2.8, 5, (.12, 0), .4, -3, 5, 2, (.2, .2)), (4.6, -1.8, 2.0, 3.2, (.1, 0), .4, -3, 5, 0, (.3, .2)), (3.4, 2.6, 2.4, 3.8, (0, .1), .4, -3, 5, 0, (.3, .2))], 1300, .34, WAIL, 1.0, (.15, .15, .10), k=.7, fine=.15, soft=.3)
@prop(706)
def RockFall(p):  # 40 떨어진 바위 더미(폭 15, 높이 7.5)
    R = random.Random(706); [crag(p, 710 + i, [(x, y, r, z, (R.uniform(-.2, .2), R.uniform(-.2, .2)), .35, -2, R.randint(4, 6), R.uniform(0, 6), (R.uniform(-.7, .7), R.uniform(-.7, .7)))], t, .3, WAIL, .8, (.2, .2, .18), k=.4, fine=.15, soft=.2) for i, (x, y, r, z, t) in enumerate(((-1.5, 1.0, 3.6, 7.0, 420), (3.8, .4, 3.0, 5.2, 360), (-5.6, -.4, 2.6, 4.0, 300), (1.2, -3.0, 2.6, 3.6, 300), (-2.6, -3.6, 1.9, 2.6, 220), (6.6, -2.2, 1.7, 2.2, 200), (-7.2, -2.8, 1.3, 1.7, 160)))]; p.scatter(12, 5.5, 9, (.3, .9), col=WAIL)
@prop(707)
def MistHole(p):  # 41 안개가 새어 나오는 작은 굴(폭 11, 높이 8.6). 구멍 = 앞(-Y), 가운데 (0, -3, 3)
    R = random.Random(707); crag(p, 707, [(0, .6, 5.0, 8.4, (0, .03), .45, -2, 6, .3, (0, .1)), (-3.6, 0, 2.6, 5.0, (-.05, 0), .4, -2, 5, 1, (.2, 0)), (3.7, .2, 2.7, 5.6, (.06, 0), .4, -2, 5, 2, (-.2, 0))] + ring(R, 5, 4.6, 5.6, (1.0, 1.6), (1.0, 2.2), lean=.1, tap=.4), 1500, .28, WAIL, .7, (.24, .24, .2), k=.8, fine=.12, soft=.25, extra=lambda D, X, Y, Z: dents(D, X, Y, Z, [(0, -3.4, 2.6, (2.5, 5.6, 2.9), 8)], .7))
@prop(708)
def CrackGround(p):  # 39 갈라진 땅(길이 20 = X, 폭 11): 들린 가장자리 · 깊고 검은 틈
    R = random.Random(708); ph = 1.3; cy = lambda x: 1.1 * np.sin(x * .42 + ph) + .45 * np.sin(x * 1.3)
    def f(X, Y, Z):
        d = np.abs(Y - cy(X)); w = 1.15 * (1 - (np.abs(X) / 10.4) ** 3) + .12; e = np.sqrt((X / 10.2) ** 2 + (Y / 5.6) ** 2); up = .15 + 1.25 * np.exp(-((d - w) / 1.9) ** 2) * (1 - e ** 4); top = up * (1 - _pb.ss(.72, 1.0, e)) - .55 * _pb.ss(.80, 1.02, e) + .30 * facets(X, Y, 0 * Z, (.24, .24, 1), 3, .8, 1.4, .8, .05); return np.maximum(np.maximum(Z - top, -(d - w * _pb.ss(-3.2, .6, Z))), -3.0 - Z)
    vol(p, (-10.6, -6.2, -2.6), (10.6, 6.2, 2.4), .20, f, 2200, WAIL, drop=lambda m, n: n.z < -.4)
    p.raw("Dark", [V(-10, -3, -2.3), V(10, -3, -2.3), V(10, 3, -2.3), V(-10, 3, -2.3)], [[0, 1, 2, 3]], [(8, 10, 16)])
WAILS = dict(WAILL, wear=.5, wearw=1.8, dirt=.3)
LOOK5.update(HellNeedle=dict(HELLL, see=20, wearw=1.8, size=512), HellNeedleB=dict(HELLL, see=20, wearw=1.8, size=512), HellArch=dict(HELLL, see=24), WailSpan=dict(WAILL, see=42), LeanRock=dict(WAILS, no=38, size=512), RockFall=dict(WAILS, no=40, size=512), MistHole=dict(WAILS, no=41, size=512), CrackGround=dict(WAILS, no=39, size=512))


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
def FrostFall(p):  # 50 통째로 언 폭포가 걸린 절벽 판(폭 28, 높이 58). 벽 선 = y 0
    R = random.Random(721); P = pillars(R, 28, 6.0, (50, 59), foot=0); F_ = pillar_field(P, k=.6); S = curtain(p, 5, -8.5, 8.5, -.5, 51, -5.6, 0, (.7, 1.7), n=15, low=18) + curtain(p, 6, -7.5, 7.5, -.5, 50, -7.0, 0, (.5, 1.2), n=11, low=26) + [([(a, -7.0, h), (a * 1.18, -8.0, h * .5), (a * 1.5, -8.6, -.5)], [.7, 1.1, 1.7]) for a, h in ((-8.0, 13), (-5.4, 9), (-2.0, 7), (1.6, 10), (4.8, 8), (7.6, 14), (9.0, 7), (-9.4, 6))]
    vol(p, (-14.7, -9.4, -1.4), (14.7, 3.4, 62), .5, lambda X, Y, Z: F_(X, Y, Z) + facets(X, Y, Z, (.15, .15, .07), 4, .8, 1.5, .5, .08), 1500, (64, 74, 82), drop=BACK)
    vol(p, (-14, -11.6, -1.4), (14, -1.5, 53), .46, lambda X, Y, Z: drips(X, Y, Z, S, .28) + .26 * grain3(X, Y, Z, (.8, .8, .16), 3), 3000, FICE, "Ice", drop=lambda m, n: n.y > .6 and m.y > -4.5); snowtop(p, (-13.5, -8, 13.5, 2), 44)
@prop(722)
def IceColumn(p):  # 51 얼음 기둥(둘레 11, 높이 27): 고드름과 얼음 가시가 맞붙어 자란 모양
    S = [([(0, 0, -1), (.2, .1, 9), (-.1, 0, 18), (.4, .2, 28.5)], [4.4, 2.3, 1.7, .3]), ([(2.0, -.8, -1), (2.0, -.6, 7), (1.6, -.3, 15)], [2.4, 1.2, .2]), ([(-2.2, .4, -1), (-1.9, .2, 9), (-1.2, 0, 20)], [2.2, 1.3, .2]), ([(-.6, -2.3, -1), (-.5, -1.9, 5.5), (-.3, -1.2, 11.5)], [2.0, 1.1, .2]), ([(1.0, 2.2, -1), (.8, 1.7, 8), (.5, .9, 14)], [2.1, 1.1, .2]), ([(3.8, 1.2, -1), (3.9, 1.2, 4.6)], [1.4, .15]), ([(-3.9, -1.4, -1), (-4.2, -1.6, 5.4)], [1.4, .15])]
    vol(p, (-7, -6, -1.4), (7, 6, 30), .34, lambda X, Y, Z: drips(X, Y, Z, S, .7) + .35 * grain3(X, Y, Z, (.6, .6, .16), 2) + .25 * facets(X, Y, Z, (.28, .28, .10), 5, .6, 1.2, .5, .07), 1500, FICE, "Ice", zcut=-.4); p.ground_patch(6.4, .8, col=SNOW, n=20, rings=3, mat="Snow")
@prop(723)
def IcicleBoulder(p):  # 52 눈을 이고 고드름이 달린 바위(지름 13, 높이 10)
    R = random.Random(723); L = [(0, 0, 5.6, 8.4, (.02, .02), .12, -3, 7, .3, (.12, .1)), (3.2, -1.4, 3.8, 6.8, (.04, 0), .12, -3, 6, 1.0, (-.2, .1)), (-3.4, .6, 3.8, 6.4, (-.04, 0), .12, -3, 6, 2.0, (.2, .1))]; F_ = crags(L, 1.2); rock = lambda X, Y, Z: F_(X, Y, Z) + .7 * facets(X, Y, Z, (.17, .17, .16), 5, .7, 1.4, .5, .08) + .5 * np.maximum(0, 2.4 - Z)
    vol(p, (-9, -8, -1), (9, 8, 11), .34, rock, 700, (96, 106, 112), zcut=-.4); rim = lambda X, Y: 3.6 + .9 * np.sin(X * .9 + 1) + .7 * np.sin(Y * 1.1 + X * .5)
    vol(p, (-10, -9, 1), (10, 9, 13), .32, lambda X, Y, Z: smax(rock(X * .97, Y * .97, Z - 1.1) - .25 + .22 * grain3(X, Y, Z, (.35, .35, .35), 2), (rim(X, Y) - Z) * .8, .6), 900, SNOW, "Snow"); t = p.tree(["Snow"])
    for i in range(46):
        a = TAU * i / 46 + R.uniform(-.06, .06); d = V(math.cos(a), math.sin(a), 0); z = 4.9; h = t.ray_cast(d * 14 + V(0, 0, z), -d)
        if h[0]: q = h[0] - d * .35; g = t.ray_cast(V(q.x, q.y, -2), V(0, 0, 1)); zz = (g[0].z if g[0] else 4.2) + .2; l = lerp(.7, 4.2, R.random() ** 1.8); l = min(l, zz - .2); shard(p, (q.x, q.y, zz + .3), (q.x, q.y, zz - l), .24 + .085 * l, 6, ICE, 0, 4)
    p.ground_patch(7.4, .7, col=SNOW, n=22, rings=3, mat="Snow")
@prop(724, False)
def IceBridge(p):  # 53 머리 위 얼음 다리(두 벽 사이 40, 가운데 밑 높이 30)
    span(p, 724, [(-21, 0, 28), (-14, .3, 33.4), (-5, 0, 35.2), (5, -.2, 35.0), (14, 0, 32.6), (21, .2, 27)], [6.0, 4.0, 2.8, 2.8, 4.0, 6.0], 1900, .44, FICE, .9, (.14, .14, .10), "Ice", .5, None, .4, lambda D, X, Y, Z: smax(D, Z - (37.6 - .010 * X * X), .5), .8, .15); t = p.tree(["Ice"]); R = random.Random(4)
    for i in range(26):
        x, y = R.uniform(-17, 17), R.uniform(-2.6, 2.2); h = t.ray_cast(V(x, y, 10), V(0, 0, 1))
        if h[0]: l = lerp(1.0, 8.5, R.random() ** 1.7); shard(p, (x, y, h[0].z + .3), (x, y, h[0].z - l), .34 + .085 * l, 6, ICE, 0, 4)
    snowtop(p, (-20, -4, 20, 4), 26, n=22, off=.6)
@prop(725)
def SnowDrift(p):  # 54 눈 더미와 솟은 얼음판(폭 17, 높이 6)
    vol(p, (-9.4, -6.4, -.8), (9.4, 6.4, 4.4), .28, lambda X, Y, Z: Z - (3.6 * np.exp(-((X - 1) / 5.0) ** 2 - ((Y - .8) / 3.0) ** 2) + 2.0 * np.exp(-((X + 5) / 2.8) ** 2 - ((Y + .6) / 2.2) ** 2) + .25 * grain3(X, Y, 0 * Z, (.4, .4, 1), 1) - .75 * _pb.ss(.75, 1.05, np.sqrt((X / 9) ** 2 + (Y / 6) ** 2)) - .15), 700, SNOW, "Snow", zcut=-.3)
    for x, y, z, L_, w, a, b, sd in ((2.2, .4, 1.0, 6.6, 5.0, 34, -18, 1), (-3.4, -.6, .4, 4.6, 3.8, -40, -14, 2), (5.6, -1.6, .1, 3.8, 3.0, 52, -10, 3), (-.6, -2.4, .2, 3.2, 2.8, 12, -30, 4)): p.chunk((w, .8, L_), at(x, y, z + L_ * .3) @ rz(sd * 23) @ ry(a) @ rx(b), cuts=9, depth=(.03, .2), bevel=.10, jit=.05, rough=.15, base=False, col=FICE, mat="Ice")
@prop(726)
def BigShard(p):  # 85 바위에 박혀 솟은 큰 거울 조각(폭 9, 높이 24). 거울면 = 앞(-Y)
    R = random.Random(726); crag(p, 726, [(0, 1.6, 3.6, 17, (.02, .05), .55, -3, 5, .3, (.3, -.2)), (-3.4, .8, 2.4, 8.5, (-.08, .02), .5, -3, 5, 1, (.4, .2)), (3.6, .9, 2.5, 7.0, (.10, .02), .5, -3, 5, 2, (-.4, .2)), (-4.8, -1.4, 1.5, 3.4, (-.1, 0), .5, -3, 5, 3, (.3, 0)), (4.6, -1.6, 1.6, 3.8, (.1, 0), .5, -3, 5, 4, (-.3, 0)), (.4, -2.6, 1.7, 1.9, (0, -.1), .4, -3, 5, 5, (0, .2))], 1000, .32, SLT, .8, (.2, .2, .11)); plate5(p, at(.2, -1.7, .4) @ rx(-7) @ ry(4), 23.5, 8.8, .7, 11, 5, .72)
    plate5(p, at(-4.6, -1.9, .2) @ rz(-18) @ rx(-10) @ ry(-13), 8.6, 3.4, .45, 7, 8); plate5(p, at(5.0, -1.8, .2) @ rz(22) @ rx(-8) @ ry(17), 6.4, 2.8, .4, 7, 9)
def leanshard(p, seed, L_, w, tilt, col=MIR):  # 86 길가에 비스듬히 꽂힌 거울 조각 하나
    R = random.Random(seed); crag(p, seed, [cg(R, math.cos(a) * w * .42, math.sin(a) * 1.6 + .6, R.uniform(1.0, 1.9), R.uniform(1.0, 3.4), .1, .4) for a in [TAU * i / 6 + R.uniform(-.3, .3) for i in range(6)]], 420, .3, SLT, .5, (.24, .24, .2)); plate5(p, at(0, 0, -.6) @ ry(tilt) @ rx(-9), L_, w, .6, 9, seed, .8, col)
@prop(727)
def LeanShardA(p): leanshard(p, 727, 21, 5.6, 30, MIR_F)
@prop(728)
def LeanShardB(p): leanshard(p, 728, 13, 4.6, -24, MIR_I)
@prop(729)
def ShardHeap(p):  # 88 거울 조각 더미(폭 13)
    R = random.Random(729); p.ground_patch(6.0, .8, col=tint(SLT, .8), n=22, rings=4, mat="Rock"); p.scatter(18, 1, 6.4, (.3, 1.0), col=SLT)
    for i in range(30): a, q = R.uniform(0, TAU), 5.8 * R.random() ** .6; L_ = R.uniform(1.2, 3.8); plate5(p, at(math.cos(a) * q, math.sin(a) * q * .85, .55 * (1 - q / 6.5) + .15) @ rz(R.uniform(0, 360)) @ rx(R.choice((-82, -74, -86, -80, -35)) + R.uniform(-8, 8)), L_, L_ * R.uniform(.45, .75), .16, 6, i, 1.0)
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
def ShardPole(p):  # 90 거울 조각을 매단 길 표시 장대(높이 13)
    post(p, V(0, 0, -.6), V(.5, .1, 12.6), .55, .5, (112, 92, 70)); post(p, V(-2.6, -.1, 11.0), V(3.6, -.1, 11.7), .4, .36, (104, 84, 64)); lash(p, (.42, 0, 11.3), .42, V(1, 0, .1), .1, 3); R = random.Random(7)
    for i, (x, l, L_) in enumerate(((-2.3, 3.4, 1.5), (-1.3, 2.0, 1.1), (1.3, 2.6, 1.3), (2.2, 4.4, 1.7), (3.2, 2.2, 1.2))): z = 11.2 + x * .11; p.rope([V(x, -.1, z), V(x + .06, -.12, z - l)], .045); plate5(p, at(x + .06, -.12, z - l + .1) @ rx(180) @ rz(R.uniform(-40, 40)), L_, L_ * .55, .12, 6, i + 50, .9)
FROSTS = dict(size=1024, wear=.6, wearw=1.6, dirt=0, streak=.1, ao=.9, hook=oldice, fit=0)
SHARDS = dict(size=512, wear=.8, wearw=1.6, cont=1.08, dirt=.2, dirtc=(60, 54, 66), streak=.2, hook=silver)
LOOK5.update(FrostFall=dict(FROSTS, see=50, far=(16, 52, .5), hook=lambda e, c: oldice(e, c, (.20, .33, .37), (.70, .81, .84), up=.36)), IceColumn=dict(FROSTS, see=51, size=512), IcicleBoulder=dict(FROSTS, see=52, size=512), IceBridge=dict(FROSTS, see=53), SnowDrift=dict(FROSTS, see=54, size=512), BigShard=dict(SHARDS, no=85, size=1024), LeanShardA=dict(SHARDS, no=85), LeanShardB=dict(SHARDS, no=85), ShardHeap=dict(SHARDS, no=88), MirrorGate=dict(SHARDS, no=89, size=1024, fit=.3), ShardPole=dict(SHARDS, no=90, size=256))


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
def MirrorPiece(p):  # 26 용암 바위에 비스듬히 박힌 거울 조각: 오른쪽과 위는 틀이 남고 왼쪽은 깨짐(폭 14, 높이 13)
    R = random.Random(747); M = at(.4, .2, .2) @ ry(-13) @ rx(-9); G_ = [(-3.6, -.5), (3.4, -.5), (3.6, 11.6), (.4, 12.0), (-.7, 9.2), (-2.6, 7.4), (-2.9, 5.0), (-4.2, 3.6)]; poly5(p, G_, M, .5, "Hot", (255, 255, 255), .05)
    for a, b_, w, d, c, mt, y in (((4.2, -1), (4.4, 13), 1.0, 1.5, DKS, "Rock", 0), ((4.6, 12.6), (.6, 13.0), 1.1, 1.5, DKS, "Rock", 0), ((3.55, -.6), (3.75, 12.2), .7, .5, (66, 58, 56), "Iron", -.8), ((3.9, 11.9), (.6, 12.2), .7, .5, (66, 58, 56), "Iron", -.8), ((-4.5, -1), (-4.7, 4.4), 1.1, 1.5, DKS, "Rock", 0)): bar5(p, a, b_, w, d, M, c, mt, y, 8, R if mt == "Rock" else None, .10)
    p.chunk((2.0, 2.2, 1.8), M @ at(4.3, 0, 13.0), cuts=7, depth=(.03, .14), bevel=.14, rough=.16, base=False, col=DKS); [rivet(p, 0, 0, 0, .17, M @ at(3.66, -1.12, z), (100, 88, 84)) for z in (1.5, 3.8, 6.1, 8.4, 10.7)]
    lavarock(p, 748, 7.4, 2.6, [(0, 0, 3.4), (-3.4, -.6, 2.8), (3.6, .2, 3.0)])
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
def hot5b(t): t = _pb.T(t); t["p"] = (t.p - _F([1.2, 0, 6.0])) * _F([1.5, 1, 1.4]) + _F([0, 0, 12.6]); return hot5(t)
_pb.PAINT.update(Hot=hot5b); MATS.update(Hot=.2)
def hell_ref(num, **k): return dict(dict(HELLL, no=num, see=num, wearw=1.8, size=512), **k)
LOOK5.update(GreatMirror=dict(no=87, see=25, size=1024, wear=1.0, wearw=1.6, rust=.9, dirt=.3, dirtc=(50, 44, 44), gain=1.0, fit=.8), GlassHot=dict(see=25, fit=0, size=512, ao=0, dirt=0, streak=0, wear=0, light=1.0, brush=1, paint=dict(Pane5=hot5)), GlassCold=dict(see=43, fit=0, size=512, ao=0, dirt=0, streak=0, wear=0, brush=1, paint=dict(Pane5=cold5)), FrozenMirror=dict(FROSTS, see=55, rust=.6), BurstMirror=dict(SHARDS, no=87, size=1024, fit=.8, rust=.9), FloatShards=dict(SHARDS, see=87, fit=0, dirt=0, ao=.3), MirrorPiece=hell_ref(26, no=20, fit=.0, glow=((255, 96, 30), .45, .5)))


# ──── 용암
LAVA_C = (255, 150, 60)
def lava5(t):  # 느리게 흐르는 용암: 노랗게 단 속 · 주황 물결 · 식어 엉긴 검붉은 껍질 조각. 흐르는 결 = g0
    q = t.p; w = np.stack([_n(q, .30, 3, 1), _n(q, .30, 3, 2), _n(q, .30, 3, 3)], 1); a = _n(q * _F([1, 1, .35]) + 1.6 * w, .55, 4, 4); b = _n(q * _F([1, 1, .28]) + 1.2 * w + 5, .9, 3, 5, ridged=1); c = _pb.mx(_F([.93, .30, .05]) + 0 * t.c, _F([1.0, .62, .16]) + 0 * t.c, _pb.ss(-.15, .30, a)); c = _pb.mx(c, _F([1.0, .87, .42]) + 0 * c, _pb.ss(.62, .92, b) * .9); d1, d2, i, v = _w(q * _F([1, 1, .5]) + 1.2 * w, .34, 1, 6); cr = (i > .62) * _pb.ss(.62, .30, d1 + .30 * _n(q, 1.2, 3, 7)); return _pb.mx(c, _F([.34, .08, .03]) + 0 * c, cr * .85), 0 * a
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
    def f(X, Y, Z): D = np.minimum(F_(X, Y, np.maximum(Z, 8)), G_(X, Y, Z)); D = np.maximum(D, -30.6 - Z) + facets(X, Y, Z, (.13, .13, .07), o, .8, 1.7, .6, .07) + facets(X, Y, Z, (.34, .34, .20), o + 9, .14, .34, .10, .08, seed=15); w = 4.0 + .5 * np.sin(Z * .3); ch = np.maximum(np.abs(X) - w, Y + 1.8 + 2.2 * _pb.ss(44, 50, Z)); ch = np.maximum(ch, Z - 60); return smax(D, -ch, .8)
    vol(p, (-14.7, -11, -31), (14.7, 3.4, 65), .52, f, 3400, BLK, drop=lambda m, n: (n.y > .55 and m.z < 45 and m.y > 1.2) or (m.y > 2.2 and m.z < 44) or m.z < -30.3)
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
def CrackSlab(p):  # 22 갈라진 바닥(지름 16, 높이 .9): 납작해서 밟고 지나감. 금 사이로 붉은 속
    def f(X, Y, Z): e = np.sqrt((X / 8) ** 2 + (Y / 6.6) ** 2) + .07 * np.sin(np.arctan2(Y, X) * 5 + 1) + .04 * np.sin(np.arctan2(Y, X) * 11); q = pts3(X, Y, 0 * Z, (.24, .26, 1), 3); q = q + .32 * np.stack([_n(q, 1.1, 2, 1), _n(q, 1.1, 2, 2), 0 * q[:, 0]], 1); a, b, i, v = _w(q, 1, 1, 9); d = (b - a).reshape(X.shape); w = .055 + .10 * np.exp(-(X ** 2 + Y ** 2) / 14); return np.maximum(Z - (.86 + .30 * (i.reshape(X.shape) - .5) + .10 * grain3(X, Y, Z, (.7, .7, .7), 1)) + 1.5 * _pb.ss(w * 1.7, w * .5, d), (e - .93) * 5.5)
    vol(p, (-8.8, -7.6, -.8), (8.8, 7.6, 1.6), .19, f, 1700, BLK, zcut=-.3); k = 22; p.raw("Glow", [V(0, 0, .34)] + [V(7.1 * math.cos(TAU * i / k), 5.8 * math.sin(TAU * i / k), .30) for i in range(k)], [[0, 1 + i, 1 + (i + 1) % k] for i in range(k)], [(255, 112, 34)] * k)
@prop(754)
def LavaPool(p):  # 23 용암 웅덩이(지름 13): 솟은 검은 테
    vol(p, (-7.6, -6.6, -.8), (7.6, 6.6, 2.4), .22, lambda X, Y, Z: (lambda e: Z - (1.55 * np.exp(-((e - .80) / .115) ** 2) * (1 + .30 * np.sin(np.arctan2(Y, X) * 5 + 1) + .20 * np.sin(np.arctan2(Y, X) * 11)) - .55 * _pb.ss(.93, 1.03, e) - 1.4 * _pb.ss(.70, .58, e)))(np.sqrt((X / 7) ** 2 + (Y / 5.8) ** 2)) + .28 * facets(X, Y, Z, (.45, .45, .5), 3, .7, 1.4, .6, .08), 1300, BLK, zcut=-.4)
    k = 24; p.raw("Lava", [V(0, 0, .62)] + [V(5.2 * math.cos(TAU * i / k), 4.3 * math.sin(TAU * i / k), .62) for i in range(k)], [[0, 1 + i, 1 + (i + 1) % k] for i in range(k)], [LAVA_C] * k); p.scatter(8, 6.6, 8.2, (.3, .7), col=BLK)
@prop(755)
def FireVent5(p):  # 29 불을 뿜는 바위(지름 12, 높이 10): 골이 진 뾰족산 · 골을 타고 내리는 불 금. 불자리 = (0, 0, 9.2)
    rib = lambda a, z: .55 * np.sin(a * 7 + .5 * np.sin(z * .7) + 1) + .30 * np.sin(a * 13 + z * .4); R0 = lambda z: 1.75 + 4.3 * np.clip(1 - z / 10, 0, 1.2) ** 1.55
    def f(X, Y, Z): a = np.arctan2(Y, X); q = np.sqrt(X * X + Y * Y); D = np.maximum((q - R0(Z) - rib(a, Z) * (.35 + .65 * np.clip(1 - Z / 10, 0, 1))) * .8, Z - 10.0 - .8 * np.sin(a * 3) - .4 * np.sin(a * 7)); return smax(D + .55 * facets(X, Y, Z, (.34, .34, .20), 5, .7, 1.4, .5, .08), -(q - 1.15 - .10 * (Z - 8)), .15) if True else D
    vol(p, (-8, -8, -.9), (8, 8, 12), .27, lambda X, Y, Z: np.where(Z > 7.6, f(X, Y, Z), np.maximum((np.sqrt(X * X + Y * Y) - R0(Z) - rib(np.arctan2(Y, X), Z) * (.35 + .65 * np.clip(1 - Z / 10, 0, 1))) * .8 + .55 * facets(X, Y, Z, (.34, .34, .20), 5, .7, 1.4, .5, .08), -1.2 - Z)), 1700, BLK, zcut=-.4)
    p.raw("Glow", [V(0, 0, 8.7)] + [V(1.5 * math.cos(TAU * i / 10), 1.5 * math.sin(TAU * i / 10), 8.8) for i in range(10)], [[0, 1 + i, 1 + (i + 1) % 10] for i in range(10)], [(255, 160, 66)] * 10); t = p.tree(["Rock"]); R = random.Random(2)
    for k in range(7):
        a = (TAU * k + math.pi * 1.5 - 1) / 7; pts = []; z1 = R.uniform(1.0, 5.4)
        for i in range(10): z = lerp(9.9, z1, i / 9); b = a - .07 * math.sin(z * .7) + R.uniform(-.03, .03); h = t.ray_cast(V(math.cos(b) * 12, math.sin(b) * 12, z), V(-math.cos(b), -math.sin(b), 0)); h[0] and pts.append(h[0] + h[1] * .06)
        if len(pts) > 3: strip5(p, pts, R.uniform(.45, .8), (255, 104, 30), "Glow", V(-math.cos(a), -math.sin(a), 0))
@prop(756)
def RopePost(p):  # 27 로프 말뚝(높이 11.5): 그을린 통나무 · 감긴 밧줄. 밧줄 자리 = (0, 0, 10)
    post(p, V(0, 0, -.8), V(.15, 0, 11.2), 1.45, 1.35, (66, 54, 46)); [post(p, V(x, y, 10.0), V(x * 1.1 + .15, y, z), w, w, (62, 52, 46)) for x, y, z, w in ((-.38, .1, 12.6, .55), (.30, -.2, 12.0, .5), (.12, .35, 12.9, .42))]; post(p, V(-1.9, .2, -.6), V(-1.3, .1, 3.2), .8, .75, (58, 48, 42)); [p.rope([V(math.cos(a) * .92 + .1, math.sin(a) * .88, 9.5 + a * .045 + k * .0) for a in [i * .62 for i in range(int(TAU * 3.2 / .62) + 1)]], .20) for k in (0,)]; p.scatter(9, 1.2, 3.0, (.35, .95), col=BLK); p.stone(1.0, at(1.3, -.8, .3), col=BLK); p.stone(.9, at(-.9, 1.1, .3), col=BLK)
def postburn(e, c): z = e["P"][:, 2]; w_ = e["m"] == "Wood"; n = _n(e["P"] * _F([1, 1, .35]), .9, 3, 3); k = _pb.ss(6.0, 1.0, z + 2.4 * n) * w_; c = _pb.mx(c, c * _F([.36, .33, .33]), k * .9); return _pb.mx(c, _F([1.0, .40, .10]) + 0 * c, _pb.ss(.16, .34, n) * _pb.ss(4.4, .6, z) * w_ * .85)
@prop(757, False)
def RopeLine(p):  # 27 팽팽한 굵은 밧줄 한 토막(길이 10 = X, 이어 붙임)
    p.rope([V(-5 + i, .02 * math.sin(i * 1.7), 0) for i in range(11)], .30)
@prop(758, False)
def RopeHook(p):  # 27 밧줄에 걸린 쇠갈고리와 손잡이 끈(길이 4.6). 밧줄 = z 0
    p.tube([V(-.55, 0, -.45), V(-.55, 0, .30), V(-.25, 0, .62), V(.25, 0, .62), V(.55, 0, .30), V(.55, 0, -.45)], .16, sides=6, col=(96, 92, 92), mat="Iron"); p.tube([V(-.75, 0, -.5), V(.75, 0, -.5)], .18, sides=6, col=(88, 84, 84), mat="Iron"); p.tube([V(0, 0, -.5), V(0, 0, -1.9)], .13, sides=5, col=(96, 92, 92), mat="Iron"); p.tube([V(0, 0, -1.9), V(.55, 0, -2.3), V(.62, 0, -2.9), V(.1, 0, -3.3), V(-.45, 0, -3.0), V(-.42, 0, -2.6)], [.15, .15, .15, .14, .11, .04], sides=6, col=(110, 106, 106), mat="Iron"); p.tube([V(-.12, .1, -1.0), V(-.75, .12, -2.4), V(-.55, .12, -4.2), V(.35, .12, -4.3), V(.62, .1, -2.6), V(.12, .1, -1.0)], .14, sides=4, col=LEA, mat="Cloth")
@prop(759, False)
def BrokenBridge(p):  # 28 끊어져 늘어진 밧줄 다리(폭 9, 매단 자리 = z 0 · y 0, 아래로 18)
    R = random.Random(759); f = lambda x, t: V(x + .3 * math.sin(t * 5 + x), -.5 - 2.6 * math.sin(min(1, t * 1.4) * 1.5) * .6 + 1.4 * t, -18 * t)
    [p.rope([f(x, i / 12) + V(0, dy, 0) for i in range(n + 1)], .17) for x, dy, n in ((-4, 0, 12), (4, 0, 11), (-4.2, -1.6, 9), (4.2, -1.7, 10))]
    for i in range(14):
        t = (i + .6) / 15
        if i in (6, 9, 12): continue
        a, b = f(-4, t), f(4, t); k = R.uniform(-.25, .25); L_ = R.uniform(.55, .9) if i in (4, 8, 11, 13) else 1; plank(p, a + V(-.5, -.2, k), a.lerp(b, L_) + V(.5 * (L_ == 1), -.2, -k), 1.45, .34, (96, 78, 60), roll=R.uniform(-25, 25))
    [post(p, V(x, .6, -1.2), V(x, .4, 5.6), .8, .75, (94, 72, 56)) for x in (-4.6, 4.6)]
# ──── 이프리트의 잠자리(31~36)
@prop(761)
def BeastBed(p):  # 31 불탄 큰 잠자리(지름 54, 높이 9): 녹아 굳은 바위 테 · 재가 쌓인 우묵한 속
    def f(X, Y, Z):
        a = np.arctan2(Y, X); e = np.sqrt((X / 26.5) ** 2 + (Y / 24.0) ** 2); hh = 6.6 * (1 + .30 * np.sin(a * 3 + .6) + .20 * np.sin(a * 7 + 2) + .12 * np.sin(a * 13)); hh = hh * (1 - .80 * np.exp(-((a + 1.57) / .42) ** 2)); top = hh * np.exp(-((e - .80) / .125) ** 2) + 1.0 * _pb.ss(.86, .30, e) - 1.0 * _pb.ss(.97, 1.05, e); return Z - top + 1.15 * facets(X, Y, Z, (.13, .13, .13), 4, .9, 1.7, .7, .07) + .5 * facets(X, Y, Z, (.32, .32, .3), 8, .4, 1.0, .4, .08, seed=15) * _pb.ss(.5, .7, e) - .55 * _pb.ss(.62, .45, e)
    vol(p, (-29, -26.5, -1.2), (29, 26.5, 12), .55, f, 4200, BLK, zcut=-.5); p.ground_patch(19.5, 1.2, col=(168, 160, 148), n=34, rings=5, mat="Dirt", squash=.92, m=at(0, 0, 1.45))
@prop(762)
def GiantHorn(p):  # 32 잿더미에 꽂힌 거대한 뿔(높이 27, 끝이 +X 로 휨): 밑은 닳은 뼛빛, 끝은 새까맘
    P = [V(-3.4, 0, -1), V(-3.6, .1, 5), V(-2.2, .2, 11.5), V(1.2, .1, 17.8), V(5.6, -.1, 23.2), V(8.4, -.2, 27.2)]; Q, rr = resample(P, [4.3, 4.0, 3.2, 2.3, 1.25, .10], .8); n = 16; vs, fs = [], []; A = frames(Q)
    for i, (q, k) in enumerate(zip(Q, rr)): u, w = A[i]; vs += [q + (u * math.cos(TAU * j / n) + w * math.sin(TAU * j / n)) * k * (1 + .035 * (1 if j % 2 else -1) * (1 - i / len(Q)) + .04 * noise.noise(V(j * .9, i * .22, 3))) for j in range(n)]
    for i in range(len(Q) - 1): fs += [[i * n + j, i * n + (j + 1) % n, (i + 1) * n + (j + 1) % n, (i + 1) * n + j] for j in range(n)]
    a, b, c = (vs[fs[0][j]] for j in range(3)); fs = fs if (b - a).cross(c - a).dot(a - Q[0]) > 0 else [t[::-1] for t in fs]; p.raw("Bone", vs, fs, [mix((134, 120, 104), (40, 37, 40), min(1, max(0, (f[0] // n) / len(Q) * 1.7 - .22))) for f in fs], True)
    vol(p, (-14, -11, -.8), (11, 10, 7), .36, lambda X, Y, Z: Z - (5.4 * np.exp(-(((X + 3.2) / 5.6) ** 2 + ((Y + .4) / 4.6) ** 2)) + 1.6 * np.exp(-(((X - 4) / 3.4) ** 2 + ((Y + 2) / 2.6) ** 2)) - 1.0 * _pb.ss(.8, 1.05, np.sqrt(((X + 1.8) / 11) ** 2 + (Y / 9) ** 2)) - .05) + .55 * facets(X, Y, Z, (.42, .42, .5), 2, .9, 1.8, .5, .08), 1500, (38, 36, 38), zcut=-.35); p.scatter(16, 6, 11, (.3, .9), col=BLK)
def hornhook(e, c): i = e["m"] == "Bone"; P = e["P"]; cr = _n(np.stack([P[:, 0] * .9, P[:, 1] * .9, P[:, 2] * .12], 1), .8, 3, 31, ridged=1); c = _pb.mx(c, c * .35, _pb.ss(.72, .9, cr) * i * .8); return _pb.mx(c, _F([1.0, .42, .12]) + 0 * c, _pb.ss(.78, .93, cr) * i * _pb.ss(9, 4.5, P[:, 2] + 3 * _n(P, .2, 2, 5)) * .8)
@prop(763)
def ClawBoulder(p):  # 33 발톱 자국이 벌겋게 남은 바위(폭 11, 높이 12). 자국 = 앞(-Y)
    G_ = [((-1.9 + i * 1.7 + 1.9, 9.6 + (i % 2) * .6), (-1.9 + i * 1.7 - 1.9, 4.2 - i * .5)) for i in range(3)]
    def gash(D, X, Y, Z):
        for (x0, z0), (x1, z1) in G_: e = np.array([x1 - x0, z1 - z0]); t = np.clip(((X - x0) * e[0] + (Z - z0) * e[1]) / (e @ e), 0, 1); bx = x0 + e[0] * t + .5 * np.sin(t * 3.1); d = np.sqrt((X - bx) ** 2 + (Z - z0 - e[1] * t) ** 2) - (.25 + .13 * np.sin(t * 17)) * np.sin(np.clip(t, .04, .96) * math.pi) ** .6; D = smax(D, -np.maximum(d * .85, Y + 2.6), .12)
        return D
    crag(p, 763, [(0, .4, 5.0, 11.6, (.02, .02), .30, -3, 6, .5, (.15, .2)), (-3.6, .6, 3.0, 6.0, (-.04, 0), .3, -3, 5, 1, (.3, 0)), (3.8, 1.0, 3.0, 7.4, (.05, 0), .3, -3, 5, 2, (-.3, 0)), (-1.0, -2.6, 2.6, 2.0, (0, -.05), .3, -3, 5, 3, (0, .2)), (3.6, -2.4, 1.9, 2.6, (.05, -.05), .3, -3, 5, 4, (0, .2))], 1700, .28, BLK, .8, (.17, .17, .13), extra=gash); t = p.tree(["Rock"])
    for (x0, z0), (x1, z1) in G_:
        pts = []
        for i in range(9): k = i / 8; x, z = lerp(x0, x1, k) + .5 * math.sin(k * 3.1), lerp(z0, z1, k); h = t.ray_cast(V(x, -20, z), V(0, 1, 0)); h[0] and pts.append(V(x, h[0].y - .06, z))
        if len(pts) > 3: vs = [q + V(s_ * .42 * math.sin(max(.03, min(.97, i / (len(pts) - 1))) * math.pi) ** .6, 0, -s_ * .15) for i, q in enumerate(pts) for s_ in (-1, 1)]; fs = [[i * 2, i * 2 + 1, i * 2 + 3, i * 2 + 2] for i in range(len(pts) - 1)]; a, b, c = (vs[fs[0][j]] for j in range(3)); fs = fs if (b - a).cross(c - a).y < 0 else [f[::-1] for f in fs]; p.raw("Glow", vs, fs, [(255, 124, 44)] * len(fs))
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
    R = random.Random(765); lavarock(p, 765, 7.0, 3.0, [(0, .3, 3.6), (-3, -.6, 1.8), (2.8, .6, 1.8)], 900, gl=0)
    for x, y, a, b, h in ((-1.6, .6, -13, 6, 12.6), (.6, .9, 4, -5, 14.2), (2.4, .2, 19, 4, 11.6), (-3.6, -.2, -32, 0, 9.6), (4.4, -.6, 36, -6, 8.8), (1.4, -1.0, 12, 14, 7.4)):
        M = at(x, y, .4) @ ry(a) @ rx(b); p.stick(V(0, 0, -1), V(0, 0, h - 2.2), .17, M, col=(86, 70, 58)); k = R.random()
        if k < .75: p.blade(2.6, .62, M @ at(0, 0, h - 2.3), rust=.7); lash(p, M @ V(0, 0, h - 2.4), .2, M.to_3x3() @ V(0, 0, 1), .08, 3)
    for x, y, z, r_, a, b in ((-3.4, -2.6, 1.7, 2.3, 58, -18), (3.4, -2.8, 1.3, 2.0, 66, 26), (.4, 2.4, 2.4, 2.2, 40, 160)):
        M = at(x, y, z) @ rz(b) @ rx(a - 90); [plank(p, M @ V(-math.sqrt(max(.1, r_ * r_ - q * q)), 0, q), M @ V(math.sqrt(max(.1, r_ * r_ - q * q)) * (1 if i % 3 else .55), 0, q), r_ * .44, .26, (92, 72, 58)) for i, q in enumerate([r_ * k_ for k_ in (-.8, -.4, 0, .4, .8)])]; p.tube([M @ V(math.cos(t_) * r_, -.05, math.sin(t_) * r_) for t_ in [TAU * i / 16 for i in range(14)]], .16, sides=5, col=(84, 72, 68), mat="Iron"); p.ball((0, -.25, 0), .5, M, col=(96, 84, 80), mat="Iron", squash=(1, .5, 1))
@prop(766)
def RockBrazier(p):  # 36 저절로 패인 바위 화로(지름 11, 높이 5.4): 반으로 깨진 알처럼 우묵함. 불자리 = (0, 0, 3.2)
    ell = lambda X, Y, Z, a, b, c, z: (np.sqrt((X / a) ** 2 + (Y / b) ** 2 + ((Z - z) / c) ** 2) - 1) * min(a, b, c)
    def f(X, Y, Z): a = np.arctan2(Y, X); D = ell(X, Y, Z, 5.4, 4.6, 5.0, 4.4) + .55 * facets(X, Y, Z, (.24, .24, .24), 5, .7, 1.4, .5, .07); D = np.maximum(D, Z - (4.4 + .75 * np.sin(a + .5) + .35 * np.sin(a * 3 + 1) + .18 * np.sin(a * 8))); return smax(D, -ell(X, Y, Z, 4.35, 3.55, 3.5, 5.4), .25)
    vol(p, (-6.4, -5.6, -1.2), (6.4, 5.6, 7), .25, f, 1500, BLK, zcut=-.4); R = random.Random(5); [p.tube([V(math.cos(a) * 2.6, math.sin(a) * 2.0, 2.5), V(-math.cos(a + .5) * 1.3, -math.sin(a + .5) * 1.0, 3.7 + R.uniform(-.3, .5))], [.36, .28], sides=6, col=(52, 42, 40), mat="Wood") for a in (.2, 1.3, 2.5, 3.6, 4.9)]; embers(p, (0, 0, 2.35), 2.7, 34, (.16, .38), .8); p.scatter(6, 4.6, 6.2, (.3, .8), col=BLK)
def bowlglow(e, c): P = e["P"]; q = np.sqrt((P[:, 0] / 4.6) ** 2 + (P[:, 1] / 3.8) ** 2); m = _pb.ss(1.0, .5, q) * (P[:, 2] > 1.4) * (e["N"][:, 2] > .05); return np.clip(c + _F([.85, .34, .08]) * (m * (.45 + .4 * _n(P, .5, 3, 3)) * np.exp(-np.maximum(P[:, 2] - 2.2, 0) / 1.8))[:, None], 0, 1)
LAVAL = dict(fit=0, ao=0, dirt=0, streak=0, wear=0, brush=2)
DARKR = dict(fit=0, light=.56, tint=(.96, .99, 1.05), dirt=.2, dirtc=(44, 41, 44))  # 불 · 용암이 든 것은 시안 평균색으로 맞추면 바위가 물듦 → 바탕색 그대로
LOOK5.update(LavaFall=dict(HELLL, see=21, hook=ember(.9, 30)), LavaStream=dict(LAVAL, see=21, size=1024), CrackSlab=hell_ref(22, **DARKR, glow=((255, 96, 30), .40, .6)), LavaPool=hell_ref(23, **DARKR, glow=((255, 96, 30), .5, .5)), FireVent5=hell_ref(29, **DARKR, glow=((255, 96, 30), .45, .5)), RopePost=dict(see=27, fit=0, size=256, dirt=.1, hook=postburn), RopeLine=dict(see=27, fit=0, size=256, dirt=0, light=.9), RopeHook=dict(see=27, fit=0, size=128, rust=.6, light=.8), BrokenBridge=dict(no=28, size=512, dirt=.1, fit=.5), BeastBed=hell_ref(31, size=1024, **dict(DARKR, light=.62), hook=ember(1, 6)), GiantHorn=hell_ref(32, fit=0, light=.82, hook=hornhook), ClawBoulder=hell_ref(33, **DARKR, glow=((255, 96, 30), .8, .7), hook=ember(.7, 5)), MeltChain=hell_ref(34, **dict(DARKR, light=.62), rust=.25, hook=ember(.8, 3)), FallenArms=hell_ref(35, **dict(DARKR, light=.74), rust=.4), RockBrazier=hell_ref(36, **DARKR, hook=bowlglow))
LOOK5["MirrorPiece"].update(light=.85)


# ════════ 망령의 협곡 · 서리협곡에 있는 것(44~48, 56~60) ════════
SHR = (132, 134, 130)
def rag5(p, a, b, L_, seed, col=SHR, nu=7, nv=8, sag=.5, tear=.9, sway=.5):  # 두 점 사이에 걸려 늘어진 해진 천(밑이 갈기갈기)
    a, b = Vector(a), Vector(b); o = seed * 1.9; R = random.Random(seed); cut = [R.uniform(.55, 1.0) for _ in range(nu + 1)]
    def f(u, v): q = a.lerp(b, u); k = cut[min(nu, int(u * nu + .5))] if v > .5 else 1; return q + V(sway * math.sin(v * 2.4 + u * 5 + o) * v, -.35 * math.sin(u * 9 + o) * (.3 + v) - .2 * v, -sag * math.sin(u * math.pi) * (1 - v) - L_ * v * lerp(1, k, (v - .4) / .6 if v > .4 else 0) * (1 + .12 * math.sin(u * 13 + o)))
    p.cloth(f, nu, nv, col=col, th=.08, ragged=tear)
@prop(771)
def ShroudPole(p):  # 44 찢긴 수의가 걸린 비뚤어진 장대(높이 14)
    stick5(p, [(0, 0, -.8), (.3, .1, 4), (-.2, .2, 8.5), (.9, 0, 13.6)], [.42, .36, .30, .20], (86, 80, 74)); stick5(p, [(-3.4, -.1, 9.2), (-.2, -.1, 10.2), (3.6, .1, 12.0)], [.16, .24, .14], (92, 86, 80)); stick5(p, [(.1, .1, 7), (1.8, .5, 8.6), (3.0, .7, 9.2)], [.18, .13, .05], (86, 80, 74)); lash(p, (.05, .1, 10.3), .36, V(.2, 0, 1), .10, 4)
    rag5(p, (-3.2, -.15, 9.3), (-.6, -.15, 10.1), 6.4, 1); rag5(p, (.4, -.2, 10.5), (3.4, .05, 11.9), 7.6, 2, tint(SHR, .88)); rag5(p, (-1.4, .1, 9.8), (1.6, .1, 11.0), 4.2, 3, tint(SHR, .72)); [p.stone(q, at(x, y, .2), col=WAIL, flat=.7, cuts=7) for q, x, y in ((1.0, -.9, -.4), (.8, .9, -.6), (.9, .2, .9), (.5, 1.7, .3))]
def stick5(p, pts, rad, col): bark(p, [Vector(q) for q in pts], rad, 7, col=col, knot=.16)
@prop(772)
def SwordCairn(p):  # 45 돌무덤에 꽂힌 녹슨 칼(폭 9, 높이 8.6)
    R = random.Random(772); vol(p, (-5.4, -4.4, -.7), (5.4, 4.4, 4), .24, lambda X, Y, Z: Z - (2.5 * np.exp(-((X / 2.9) ** 2 + (Y / 2.3) ** 2) ** 1.2) - .7 * _pb.ss(.8, 1.05, np.sqrt((X / 4.7) ** 2 + (Y / 3.7) ** 2)) - .1) - .3, 400, tint(WAIL, .7), zcut=-.3)
    for i in range(44): a, q = R.uniform(0, TAU), R.random() ** .6 * 4.3; z = 2.5 * math.exp(-((math.cos(a) * q / 2.9) ** 2 + (math.sin(a) * q * .8 / 2.3) ** 2) ** 1.2); p.stone(R.uniform(.55, 1.15), at(math.cos(a) * q, math.sin(a) * q * .8, z + .1) @ rz(R.uniform(0, 360)) @ rx(R.uniform(-25, 25)), col=tint(WAIL, R.uniform(.8, 1.15)), flat=.62, cuts=7)
    M = at(.3, -.1, 7.4) @ rz(18) @ ry(8) @ rx(180); p.blade(6.2, 1.0, M, t=.16, rust=.8, nick=.2); G_ = at(.3, -.1, 7.4) @ rz(18) @ ry(8); p.chunk((3.0, .4, .42), G_ @ at(0, 0, .1), cuts=4, depth=(.01, .05), bevel=.2, base=False, col=(110, 92, 80), mat="Iron"); p.tube([G_ @ V(0, 0, .2), G_ @ V(0, 0, 1.9)], .19, sides=6, col=(84, 66, 52), mat="Cloth"); p.ball((0, 0, 2.1), .34, G_, col=(116, 96, 82), mat="Iron")
def lance5(p, M, L_, broken=True, rag=True, seed=0):
    p.tube([M @ V(0, 0, -1), M @ V(0, 0, 2.6)], .34, sides=8, col=(96, 88, 84), mat="Wood"); p.lathe([(.36, 2.5), (.95, 3.3), (.80, 3.5), (.36, 3.6)], M, n=10, col=(104, 90, 84), mat="Iron"); p.tube([M @ V(0, 0, 3.5), M @ V(.05, 0, L_ * .7), M @ V(0, 0, L_)], [.32, .26, .20], sides=8, col=(100, 92, 88), mat="Wood")
    if broken: [p.tube([M @ V(math.cos(a) * .1, math.sin(a) * .1, L_ - .1), M @ V(math.cos(a) * .22, math.sin(a) * .22, L_ + h)], [.09, .02], sides=4, col=(148, 128, 108), mat="Wood") for a, h in ((0, 1.0), (1.4, .6), (2.7, 1.3), (4.1, .7), (5.2, .9))]
    else: p.blade(2.8, .72, M @ at(0, 0, L_ - .1), rust=.7); lash(p, M @ V(0, 0, L_ - .2), .28, M.to_3x3() @ V(0, 0, 1), .09, 4)
    if rag: a, b = M @ V(.15, 0, L_ * .92), M @ V(.15, 0, L_ * .92 - 2.0); f = lambda u, v: a.lerp(b, v * (1 - .45 * u)) + V(3.4 * u, -.4 * math.sin(u * 6 + seed) * (.3 + u), -1.5 * u * u + .25 * math.sin(u * 7)); p.cloth(f, 7, 4, col=(120, 122, 122), th=.07, ragged=.7)
@prop(773)
def BrokenLance(p):  # 46 땅에 꽂힌 기병창(높이 15, 찢긴 깃발)과 부러진 자루
    lance5(p, at(-.4, 0, -.6) @ ry(7) @ rx(-4), 13.6, False, True, 1); lance5(p, at(2.6, -.6, -.6) @ ry(26) @ rx(9), 6.0, True, False, 2); [p.stone(q, at(x, y, .15), col=WAIL, flat=.65, cuts=7) for q, x, y in ((.8, -1.0, -.5), (.6, .6, .7), (.7, 2.2, -1.4), (.5, 3.4, .2))]
@prop(774)
def BrokenLanceB(p):  # 46 비스듬히 누운 것
    lance5(p, at(-5.0, 0, .55) @ ry(83), 10.5, True, False, 3); lance5(p, at(1.4, 1.6, -.5) @ ry(-24) @ rx(14), 8.6, True, True, 4)
@prop(775)
def GhostLantern(p):  # 48 굽은 쇠기둥에 걸린 새장 등불(높이 13). 불빛 = (2.9, 0, 7.6)
    P = [(0, 0, -.6), (-.3, 0, 5), (-.1, 0, 9.6), (.8, 0, 12.0), (2.2, 0, 12.6), (3.0, 0, 11.8), (2.9, 0, 11.0)]; p.tube([V(*q) for q in P], [.42, .34, .30, .26, .22, .17, .12], sides=7, col=(98, 84, 78), mat="Iron"); lash(p, (-.3, 0, 5.4), .34, V(0, 0, 1), .10, 3, (110, 84, 72)); link(p, (2.9, 0, 10.7), (0, 0, 1), (0, 1, 0), .9, .55, .10, (96, 82, 76)); c = V(2.9, 0, 0)
    p.lathe([(.12, 10.3), (.55, 10.0), (1.25, 9.4), (1.42, 9.1), (1.30, 8.95), (.1, 8.95)], at(2.9, 0, 0), n=10, col=(102, 84, 76), mat="Iron"); p.lathe([(.1, 5.5), (1.2, 5.5), (1.40, 5.7), (1.35, 5.95), (1.0, 6.1), (.1, 6.1)], at(2.9, 0, 0), n=10, col=(98, 80, 74), mat="Iron"); [p.tube([c + V(math.cos(a) * 1.22, math.sin(a) * 1.22, 5.9), c + V(math.cos(a) * 1.5, math.sin(a) * 1.5, 7.5), c + V(math.cos(a) * 1.25, math.sin(a) * 1.25, 9.05)], .10, sides=4, col=(104, 86, 78), mat="Iron") for a in [TAU * i / 8 for i in range(8)]]
    p.ball((2.9, 0, 7.4), .78, col=(190, 236, 255), mat="Glow", sub=2, squash=(1, 1, 1.35)); [p.stone(q, at(x, y, .2), col=WAIL, flat=.65, cuts=7) for q, x, y in ((1.1, -.6, -.6), (.9, .7, .5), (.7, -1.2, .8), (.6, 1.0, -.9))]
@prop(776)
def BeastInIce(p):  # 56 얼음 덩이에 갇힌 뿔 짐승(폭 17, 높이 15). 짐승 그림자는 그림으로 비침
    vol(p, (-10, -8, -1), (10, 8, 17), .42, lambda X, Y, Z: (lambda r_, bx, by, bz: np.sqrt(np.maximum(np.abs(X * (1 + .012 * Z)) - bx + r_, 0) ** 2 + np.maximum(np.abs(Y) - by + r_, 0) ** 2 + np.maximum(np.abs(Z - 6.6) - bz + r_, 0) ** 2) - r_)(1.3, 8.2, 6.2, 7.9) + .95 * facets(X, Y, Z, (.12, .12, .11), 3, .8, 1.7, .4, .05) + .3 * grain3(X, Y, Z, (.4, .4, .15), 4), 1900, FICE, "Ice", zcut=-.4); p.ground_patch(1, 1.4, col=SNOW, n=24, rings=4, mat="Snow", m=at(0, 0, -.1) @ Matrix.Diagonal((11.2, 9.0, 1, 1))); R = random.Random(2); [p.chunk((U(p, 1.6, 3), U(p, 1.4, 2.4), U(p, 1, 2)), at(x, y, .5) @ rz(U(p, 0, 90)), cuts=8, depth=(.05, .2), bevel=.1, base=False, col=FICE, mat="Ice") for x, y in ((-8.6, -4.8), (7.8, -5.6), (9.0, 3.0))]
BST = [((-2.6, 0, 6.6), (2.4, 0, 7.6), 2.5), ((2.4, 0, 7.8), (4.3, 0, 8.6), 2.0), ((4.3, 0, 8.4), (5.6, 0, 6.6), 1.25), ((5.6, 0, 6.6), (6.0, 0, 5.3), .75), ((4.6, 0, 9.6), (5.9, 0, 10.9), .55), ((5.9, 0, 10.9), (5.6, 0, 12.4), .36), ((3.8, 0, 9.8), (3.4, 0, 11.6), .5), ((3.4, 0, 11.6), (4.2, 0, 12.8), .32), ((2.6, 0, 6), (3.2, 0, 3), .85), ((3.2, 0, 3), (2.9, 0, .8), .6), ((1.0, 0, 5.6), (.8, 0, 2.8), .8), ((.8, 0, 2.8), (1.2, 0, .8), .55), ((-3.0, 0, 5.6), (-2.6, 0, 3), .95), ((-2.6, 0, 3), (-3.3, 0, .8), .6), ((-4.2, 0, 5.8), (-4.6, 0, 3.2), .85), ((-4.6, 0, 3.2), (-4.2, 0, .8), .55), ((-4.6, 0, 7.0), (-6.2, 0, 4.8), .4)]
def beasthook(e, c):  # 얼음 속에 비치는 뿔 짐승의 그림자(앞뒤 면)
    c = oldice(e, c, (.26, .38, .42), (.62, .74, .78)); P, N = e["P"], e["N"]; i = np.nonzero((e["m"] == "Ice") & (np.abs(N[:, 2]) < .6))[0]; B = P[i]; w = .30 * _n(B, .5, 2, 9); d = np.full(len(i), 9, _F)
    for a, b, r_ in BST: ax, az, bx, bz = a[0], a[2], b[0], b[2]; ex, ez = bx - ax, bz - az; t = np.clip(((B[:, 0] - ax) * ex + (B[:, 2] - az) * ez) / (ex * ex + ez * ez), 0, 1); d = np.minimum(d, np.hypot(B[:, 0] - ax - t * ex, B[:, 2] - az - t * ez) - r_)
    dk = _pb.ss(.75, -.55, d + w) * _pb.ss(.35, .8, np.abs(N[i][:, 1])); c[i] = _pb.mx(c[i], c[i] * _F([.22, .30, .35]), np.clip(dk * (.84 + .3 * _n(B, 1.1, 3, 11)), 0, .88)); return c
@prop(777)
def SnowSled(p):  # 57 눈 덮인 나무 썰매와 짐자루(길이 12)
    for y in (-1.9, 1.9): p.tube([V(-5.4, y, .45), V(-2, y, .35), V(2.6, y, .35), V(4.6, y, .8), V(5.6, y, 2.2), V(5.0, y, 3.2)], [.28, .28, .28, .27, .24, .14], sides=6, col=(104, 82, 62), mat="Wood"); [post(p, V(x, y, .4), V(x, y, 2.0), .34, .34, (96, 74, 56)) for x in (-4.6, -1.2, 2.4)]
    [plank(p, V(x, -2.5, 2.1), V(x, 2.5, 2.1), 1.0, .26, (108, 86, 66)) for x in (-4.9, -3.7, -2.5, -1.3, -.1, 1.1, 2.3)]; post(p, V(-5.2, -2.1, 2.2), V(-6.4, -2.1, 5.6), .3, .3, (100, 78, 58)); post(p, V(-5.2, 2.1, 2.2), V(-6.4, 2.1, 5.6), .3, .3, (100, 78, 58)); post(p, V(-6.2, -2.5, 5.2), V(-6.2, 2.5, 5.2), .28, .28, (100, 78, 58))
    for x, y, z, a, b, c, t in ((-3.4, -.5, 3.1, 1.6, 1.3, 1.2, 8), (-1.0, .5, 3.0, 1.5, 1.4, 1.1, -12), (.9, -.7, 2.9, 1.3, 1.1, 1.0, 20), (-2.2, .4, 4.5, 1.5, 1.2, 1.0, -8)): sculpt(p, (), [(0, at(x, y, z) @ rz(t), (a, b, c), 0, 0, .3), (0, at(x + a * .9, y, z + .2) @ rz(t), (.35, .4, .4), 0, 0, .3)], h=.22, k=.35, tris=240, mat="Cloth", col=(138, 118, 92), bump=.08, bf=1.1, zcut=None)
    p.rope([V(-4.6, -1.9, 2.3), V(-3.2, -1.2, 4.4), V(-2.2, .2, 5.7), V(-1.4, 1.4, 4.2), V(-1.0, 2.1, 2.3)], .10); p.rope([V(1.8, -2.0, 2.3), V(.9, -1.0, 4.0), V(.2, .4, 4.1), V(-.2, 2.0, 2.3)], .10); snowcap(p, -4.4, 2.0, -1.4, 1.6, 4.9, .9, 12); snowcap(p, -.4, 2.4, -2, 1, 3.7, .6, 7); p.ground_patch(1, 1.0, col=SNOW, n=22, rings=4, mat="Snow", m=at(-.4, 0, -.1) @ Matrix.Diagonal((7.6, 4.6, 1, 1)))
@prop(778)
def SnowTent(p):  # 58 눈에 무너진 천막(폭 14, 높이 8)
    for a, b in (((-4.6, -3.4, -.3), (-2.0, .2, 7.6)), ((-4.4, 3.6, -.3), (-1.8, .2, 7.8)), ((5.6, -2.4, -.3), (2.6, .1, 4.4)), ((-2.6, .1, 7.0), (5.0, .3, 3.0))): stick5(p, [a, tuple((q + w) / 2 + .1 for q, w in zip(a, b)), b], [.24, .22, .16], (104, 84, 66))
    rz_ = lambda x: 6.7 - .62 * (x + 2.4) + .35 * math.sin(x * 1.4)
    for sd in (-1, 1): p.cloth(lambda u, v, sd=sd: (lambda x: V(x + .3 * math.sin(v * 5), sd * (.15 + 4.2 * v ** .9 * (1 + .1 * math.sin(x * 2))), lerp(rz_(x), .1, v) - 1.5 * math.sin(v * math.pi) * (.55 + .3 * math.sin(x * 1.1 + sd))))(lerp(-3.0, 5.4, u)), 10, 8, col=(120, 106, 86), th=.10, ragged=.3)
    for sd, x0, x1 in ((-1, -2.6, 1.6), (1, -2.8, 4.6), (-1, 2.4, 5.0)): t = p.tree(["Cloth"]); moss_on(p, ["Cloth"], (x0, min(sd * .2, sd * 4.0), x1, max(sd * .2, sd * 4.0)), .6, 12, .5, SNOW, SNOW, .8, .35, .15, "Snow")
    p.ground_patch(1, 1.9, col=SNOW, n=26, rings=5, mat="Snow", m=at(.6, 0, -.1) @ Matrix.Diagonal((8.6, 6.4, 1, 1)))
@prop(779)
def IceBush(p):  # 59 얼음 옷을 입은 가시덤불(지름 8, 높이 6.6)
    R = random.Random(779)
    def br(a, d, l, r, k):
        pts = [Vector(a)]
        for i in range(3): d = (d + V(R.uniform(-.4, .4), R.uniform(-.4, .4), R.uniform(-.1, .35))).normalized(); pts.append(pts[-1] + d * l / 3)
        p.tube(pts, [r, r * .8, r * .6, r * .3], sides=4, col=(74, 66, 60), mat="Wood"); up_ = V(0, 0, r * .55); p.tube([q + up_ for q in pts], [r * 1.05, r * .95, r * .8, r * .5], sides=4, col=ICE, mat="Ice"); R.random() < .8 and shard(p, pts[2] - V(0, 0, r), pts[2] - V(0, 0, R.uniform(.4, 1.0)), .09, 4, ICE, 0, 2)
        if k: [br(pts[i], (d + V(R.uniform(-1.1, 1.1), R.uniform(-1.1, 1.1), R.uniform(-.1, .7))).normalized(), l * R.uniform(.5, .75), r * .66, k - 1) for i in (1, 2, 3)[:R.randint(2, 3)]]
    for i in range(6): a = TAU * i / 6 + R.uniform(-.3, .3); br((math.cos(a) * .5, math.sin(a) * .5, -.2), V(math.cos(a) * .75, math.sin(a) * .75, 1).normalized(), R.uniform(2.8, 3.8), .20, 2)
    p.ground_patch(3.4, .7, col=SNOW, n=18, rings=3, mat="Snow")
@prop(780)
def FrozenHearth(p):  # 60 얼어붙은 화덕과 쇠솥(지름 9.6)
    R = random.Random(780)
    for i in range(12): a = TAU * i / 12; p.stone(R.uniform(1.15, 1.45), at(math.cos(a) * 3.7, math.sin(a) * 3.7, .75) @ rz(math.degrees(a)), col=tint((104, 108, 112), R.uniform(.88, 1.12)), flat=.85, cuts=8); snowcap(p, math.cos(a) * 3.7 - 1.0, math.cos(a) * 3.7 + 1.0, math.sin(a) * 3.7 - .8, math.sin(a) * 3.7 + .8, 1.75, .5, 4)
    p.lathe([(.05, .5), (1.5, .6), (2.15, 1.3), (2.35, 2.2), (2.1, 3.0), (2.3, 3.3), (2.15, 3.4), (1.9, 3.0), (.05, 2.9)], at(.2, 0, .3) @ ry(9), n=16, col=(74, 80, 86), mat="Iron"); p.tube([V(-1.9, 0, 3.4), V(-1.7, 0, 4.7), V(.3, 0, 5.5), V(2.3, 0, 4.4), V(2.6, 0, 3.0)], .12, sides=5, col=(80, 86, 92), mat="Iron"); sculpt(p, (), [(0, at(.2, 0, 3.4), (1.95, 1.9, .75), 0, 0, .3)], h=.2, k=.3, tris=200, mat="Snow", col=SNOW, bump=.08, bf=.8, zcut=None); [shard(p, (.2 + math.cos(a) * 2.25, math.sin(a) * 2.25, 3.5), (.2 + math.cos(a) * 2.3, math.sin(a) * 2.3, 3.5 - l), .2, 5, ICE, 0, 3) for a, l in ((-2.2, 1.5), (-1.4, 2.2), (-.6, 1.2), (.4, 1.8), (2.6, 1.4))]; p.ground_patch(5.4, .5, col=SNOW, n=22, rings=3, mat="Snow")
THING = dict(size=512, dirt=.25, wear=.9, wearw=1.0)
LOOK5.update(ShroudPole=dict(THING, no=44), SwordCairn=dict(THING, no=45, rust=.9), BrokenLance=dict(THING, no=46, rust=.7), BrokenLanceB=dict(THING, no=46, rust=.7), GhostLantern=dict(THING, no=48, rust=1.0, size=512, fit=.6, glow=((150, 214, 246), 2.2, .5)), BeastInIce=dict(FROSTS, see=56, hook=beasthook), SnowSled=dict(FROSTS, see=57, size=512), SnowTent=dict(FROSTS, see=58, size=512), IceBush=dict(FROSTS, see=59, size=512), FrozenHearth=dict(FROSTS, see=60, size=512))
