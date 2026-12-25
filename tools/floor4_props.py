# 4층 천공의 탑 소품을 블렌더로 직접 만드는 도구(시안 assets/floor4/4층_시안_*.jpg 의 번호). 재료 함수는 floor3_props.py 까지의 것을 그대로 씀
#   굽기 python3 tools/floor4_paint.py <폴더> all → merge → 올리기 → tools/floor4_kit.luau
# 돌벽·바닥은 그림(tools/floor4_tiles.py)을 바른 네모 부품이고, 여기는 그 앞에 서는 것들: 문·기둥·들보·계단·물건
# 앞 = -Y, 바닥 가운데가 기준점(문짝·뚜껑은 돌쩌귀). 재질 「Glow」 = 게임에서 따로 켜고 끄는 빛
import sys, os, math
_h4 = os.path.dirname(os.path.abspath(__file__)); _s3 = open(os.path.join(_h4, "floor3_props.py"), encoding="utf-8").read()
exec(compile(_s3[:_s3.index("# ── 이 아래는 다음 묶음 ──")], "floor3_props", "exec"))
import numpy as np
PROPS.clear(); LOOK4 = {}
STONE, STONE_D, STONE_L = (150, 148, 152), (112, 110, 116), (182, 180, 182); FE, FE_L = (92, 86, 84), (132, 128, 126); OAK, OAK_D = (112, 82, 56), (76, 56, 42); LEA, LEA_D = (128, 82, 52), (86, 56, 40); ICE, SNOW = (190, 226, 240), (240, 246, 252); PALE4 = (214, 208, 190)
U = lambda p, a, b: p.R.uniform(a, b)


_pb = paintbake; _F = np.float32
def stone4(t, crack=.55):  # 탑의 돌: 넓고 매끈한 면 · 부드러운 붓결 · 드문 금 · 이 빠진 점
    S = np.clip(t.S * .5, .7, 5.0)[:, None]; q = t.p / S + t.r[:, None] * 37; w = np.stack([_pb.fbm(q, .8, 2, 11), _pb.fbm(q, .8, 2, 12), _pb.fbm(q, .8, 2, 13)], 1); qw = q + .55 * w; a1, a2, i1, v1 = _pb.worley(qw, .72, 1, 21); so = _pb.ss(0, .3, a2 - a1); f1 = ((i1 - .5) * .11 + (v1 * _pb.dirs(i1)).sum(1) * .15) * so
    cl = _pb.fbm(q, .45, 3, 31); br = _pb.fbm(np.stack([q[:, 0] * .7, q[:, 1] * .7, q[:, 2] * 2.2], 1), 1.3, 3, 32); m = _pb.ss(.12, .30, _pb.fbm(q, .36, 2, 41)); wd = .012 + .020 * _pb.ss(-.2, .5, _pb.fbm(q, 2, 2, 43)); ck = (1 - _pb.ss(wd * .4, wd, a2 - a1)) * m * crack; n1, _, ni, nv = _pb.worley(t.p / np.sqrt(S) + 5, .95, 1, 24); chp = (1 - _pb.ss(.08, .17, n1)) * (ni > .78); hl = chp * np.clip(nv[:, 2] * 5, -1, 1)
    h = S[:, 0] * (.075 * f1 + .012 * br - .045 * ck) - .05 * chp; k = (1 + .75 * f1 + .17 * cl + .13 * br) * (1 - .52 * ck) * (1 - .16 * chp + .14 * hl); hu = _pb.fbm(q, .35, 2, 61)[:, None]; return t.c * k[:, None] * (1 + hu * _F([.04, .01, -.05])), h
def stone4s(t): return stone4(t, .12)
STAMP_SOFT = dict(paint={"Rock": stone4}, wear=1.3, cont=.92, streak=.16, gain=1.06)


def blk(p, x, y, z, w, d, h, M=Matrix(), col=STONE, cuts=6, dep=(.01, .07), bev=.10, ro=.22, jit=.03, **k):  # 돌덩이 하나: (x, y) = 가운데, z = 밑
    p.chunk((w, d, h), M @ at(x, y, z + h / 2), cuts=cuts, depth=dep, bevel=bev, rough=ro, jit=jit, base=False, col=tint(col, U(p, .92, 1.08)), **k)


def lessen(vs, fs, tris):  # 면 줄이기
    me = bpy.data.meshes.new("l"); me.from_pydata([tuple(v) for v in vs], [], fs); ob = bpy.data.objects.new("l", me); sc = bpy.context.scene; sc.collection.objects.link(ob); md = ob.modifiers.new("d", "DECIMATE"); md.ratio = min(1, tris / max(1, sum(len(f) - 2 for f in fs))); dg = bpy.context.evaluated_depsgraph_get(); dg.update(); ev = ob.evaluated_get(dg); m2 = ev.to_mesh(); V_, F_ = [v.co.copy() for v in m2.vertices], [list(q.vertices) for q in m2.polygons]; ev.to_mesh_clear(); bpy.data.objects.remove(ob, do_unlink=True); bpy.data.meshes.remove(me); return V_, F_


def relief(p, W, H, f, step=.16, tris=3000, col=STONE, mat="Rock", M=Matrix(), cut=None, back=0.0):  # 돋을새김: f(X, Z) = 벽에서 나온 높이(앞 = -Y). cut 보다 낮은 데는 면을 안 만듦(모양대로 오려짐)
    nx, nz = int(W / step) + 1, int(H / step) + 1; X, Z = np.meshgrid(np.linspace(-W / 2, W / 2, nx), np.linspace(0, H, nz)); Y = np.asarray(f(X, Z), float); on = np.ones_like(Y, bool) if cut is None else Y > cut; idx = np.full(Y.shape, -1); vs = []; fs = []
    use = np.zeros_like(on); q = on[:-1, :-1] | on[1:, :-1] | on[:-1, 1:] | on[1:, 1:]
    for a, b in ((0, 0), (1, 0), (0, 1), (1, 1)): use[a:nz - 1 + a, b:nx - 1 + b] |= q
    Y2 = np.where(on, Y, back) if cut is not None else Y
    for j, i in zip(*np.nonzero(use)): idx[j, i] = len(vs); vs.append((X[j, i], -Y2[j, i], Z[j, i]))
    for j, i in zip(*np.nonzero(q)): fs.append([idx[j, i], idx[j, i + 1], idx[j + 1, i + 1], idx[j + 1, i]])
    vs, fs = lessen(vs, fs, tris); p.raw(mat, [M @ v for v in vs], fs, [col] * len(fs), True); "pc" in p.__dict__ and p.pc[-1].update(kind="clay")


def seg2(X, Z, pts, r, close=False):  # 꺾은선까지의 거리 - 굵기(평면)
    P = [np.array(q, float) for q in pts]; P = P + [P[0]] if close else P; r = r if isinstance(r, (list, tuple)) else [r] * len(P); r = list(r) + [r[0]] if close and len(r) < len(P) else r; D = np.full(X.shape, 1e9)
    for a, b, ra, rb in zip(P, P[1:], r, r[1:]): e = b - a; t = np.clip(((X - a[0]) * e[0] + (Z - a[1]) * e[1]) / max(e @ e, 1e-9), 0, 1); D = np.minimum(D, np.hypot(X - a[0] - t * e[0], Z - a[1] - t * e[1]) - (ra + (rb - ra) * t))
    return D
def sst(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def arc(cx, cz, r, a0, a1, n=14, sz=1.0): return [(cx + math.cos(math.radians(lerp(a0, a1, i / n))) * r, cz + math.sin(math.radians(lerp(a0, a1, i / n))) * r * sz) for i in range(n + 1)]
def bez(*c, n=10):  # 부드러운 곡선(베지에)
    out = []
    for i in range(n + 1):
        q = [np.array(k, float) for k in c]; t = i / n
        while len(q) > 1: q = [a * (1 - t) + b * t for a, b in zip(q, q[1:])]
        out.append(tuple(float(v) for v in q[0]))
    return out


STAMPS = {}
def stamp(p, key, make, M, var=.08, col=None):  # 한 번 빚은 모양을 여러 번 찍어 씀(해골 · 뼈 …)
    if key not in STAMPS: q = Prop("s", 77, False); make(q); STAMPS[key] = {m: ([v.copy() for v in d["v"]], [list(f) for f in d["f"]], list(d["c"]), any(d["s"])) for m, d in q.d.items()}
    k = U(p, 1 - var, 1 + var); flip = M.to_3x3().determinant() < 0
    for m, (vs, fs, cs, sm) in STAMPS[key].items(): p.raw(m, [M @ v for v in vs], [f[::-1] for f in fs] if flip else fs, [tint(col if col and m != "Dark" else c, k) for c in cs], sm); "pc" in p.__dict__ and p.pc[-1].update(kind="clay" if m != "Dark" else "free")


def link(p, c, d, n, L=1.0, w=.62, r=.12, col=FE, seg=10, sides=5):  # 쇠사슬 고리 하나: c = 가운데, d = 길이 방향, n = 고리 면의 법선
    c, d, n = Vector(c), Vector(d).normalized(), Vector(n).normalized(); s = d.cross(n).normalized(); n = s.cross(d); h = L / 2 - w / 2; P = []
    for i in range(seg): a = TAU * i / seg; P.append(c + d * (math.sin(a) * w / 2 + (h if math.sin(a) > 0 else -h)) + s * math.cos(a) * w / 2)
    vs, fs = [], []; m = len(P)
    for i in range(m):
        t = (P[(i + 1) % m] - P[i - 1]).normalized(); u = t.cross(n).normalized()
        for k in range(sides): a = TAU * k / sides; vs.append(P[i] + (u * math.cos(a) + n * math.sin(a)) * r * U(p, .92, 1.1))
    for i in range(m):
        for k in range(sides): j, l = (i + 1) % m, (k + 1) % sides; fs.append([i * sides + k, i * sides + l, j * sides + l, j * sides + k])
    a, b, e = (vs[fs[0][k]] for k in range(3)); o = P[0]
    if (b - a).cross(e - a).dot(a - o) < 0: fs = [f[::-1] for f in fs]
    p.raw("Iron", vs, fs, [tint(col, U(p, .9, 1.1))] * len(fs), True); "pc" in p.__dict__ and p.pc[-1].update(kind="clay")
def chain(p, pts, L=1.0, w=.62, r=.12, col=FE, step=.74, end=True, **k):  # 길(pts)을 따라 이어진 쇠사슬
    P = [Vector(q) for q in pts]; S = [0.0]
    for a, b in zip(P, P[1:]): S.append(S[-1] + (b - a).length)
    n = max(1, int(S[-1] / (L * step))); up = V(.31, .17, .93); a0 = None
    for i in range(n):
        s = (i + .5) * S[-1] / n; j = max(k_ for k_ in range(len(S) - 1) if S[k_] <= s + 1e-6); t = (s - S[j]) / max(1e-6, S[j + 1] - S[j]); c = P[j].lerp(P[j + 1], t); d = (P[j + 1] - P[j]).normalized(); a = (a0 - d * a0.dot(d)) if a0 else d.cross(up)
        if a.length < .05: a = d.cross(V(1, 0, 0))
        a.normalize(); a0 = a; q = Matrix.Rotation(math.radians(45 + 90 * (i % 2) + U(p, -9, 9)), 3, d) @ a; link(p, c, d + V(U(p, -.07, .07), U(p, -.07, .07), U(p, -.07, .07)), q, L, w, r, col, **k)
def rivet(p, x, y, z, r, M=Matrix(), col=FE_L, d=(0, -1, 0)): p.ball((x, y, z), r, M, col=col, mat="Iron", squash=tuple(.6 if abs(c) > .5 else 1 for c in d))


# ════════ 1~6 문 ════════  뚫린 데 폭 16 · 높이 24, 벽 안쪽 면 = y 0 쯤
EMB = {  # 문양: 홈의 길 [(점들, 굵기들)], 가운데 = (0, 0), 폭 6 · 높이 5.6 안
    "Courage": [([(0, -.9), (0, 1.5), (0, 2.3), (0, 2.85)], [.40, .40, .30, .05]), ([(-1.15, -1.05), (-.5, -1.2), (.5, -1.2), (1.15, -1.05)], [.16, .24, .24, .16]), ([(0, -1.2), (0, -2.2)], [.17, .17]), ([(0, -2.45), (0, -2.5)], [.32, .32])],
    "Wisdom": [(bez((-2.9, -.1), (-1.5, 2.1), (1.5, 2.1), (2.9, -.1), n=12), [.10] + [.20] * 11 + [.10]), (bez((-2.9, -.1), (-1.5, -1.9), (1.5, -1.9), (2.9, -.1), n=12), [.10] + [.20] * 11 + [.10]), (arc(0, .08, 1.0, 0, 360, 16), [.17] * 17), ([(0, .05), (0, .12)], [.42, .42]), (bez((-2.5, 1.0), (-1.2, 2.7), (1.2, 2.7), (2.5, 1.0), n=10), [.07] + [.15] * 9 + [.07])],
    "Endurance": [([(-1.75, 2.45), (1.75, 2.45)], [.26, .26]), ([(-1.75, -2.45), (1.75, -2.45)], [.26, .26]), (bez((-1.35, 2.3), (-1.4, .9), (-.5, .5), (-.14, 0), n=8), [.18] * 9), (bez((1.35, 2.3), (1.4, .9), (.5, .5), (.14, 0), n=8), [.18] * 9), (bez((-1.35, -2.3), (-1.4, -.9), (-.5, -.5), (-.14, 0), n=8), [.18] * 9), (bez((1.35, -2.3), (1.4, -.9), (.5, -.5), (.14, 0), n=8), [.18] * 9), ([(-.75, -1.75), (0, -1.05), (.75, -1.75)], [.12, .16, .12])],
    "Fate": [(arc(0, 0, 2.35, 0, 360, 24), [.22] * 25), (arc(0, 0, .55, 0, 360, 10), [.17] * 11)] + [([(math.cos(a) * .75, math.sin(a) * .75), (math.cos(a) * 2.2, math.sin(a) * 2.2)], [.15, .15]) for a in [TAU * k / 8 for k in range(8)]],
}
def ribbon(p, pts, rad, y, k=.86, M=Matrix(), mat="Glow", col=(255, 255, 255), dy=0.0):  # 홈 속에 까는 납작한 띠(빛). dy = 굵을수록 더 깊이
    P = [V(a, dy * r, b) for (a, b), r in zip(pts, rad)]; n = len(P); vs = []; cl = (P[0] - P[-1]).length < 1e-4
    for i in range(n):
        t = ((P[(i + 1) % (n - 1)] if cl else P[min(i + 1, n - 1)]) - (P[i - 1 if i else n - 2] if cl else P[max(i - 1, 0)])).normalized(); s = V(-t.z, 0, t.x) * rad[i] * k; vs += [M @ (P[i] + s + V(0, y, 0)), M @ (P[i] - s + V(0, y, 0))]
    if n == 2 or (P[-1] - P[0]).length > .2: e0, e1 = (P[1] - P[0]).normalized() * rad[0] * k * .7, (P[-1] - P[-2]).normalized() * rad[-1] * k * .7; vs[0] -= M.to_3x3() @ e0; vs[1] -= M.to_3x3() @ e0; vs[-1] += M.to_3x3() @ e1; vs[-2] += M.to_3x3() @ e1
    fs = [[i * 2, i * 2 + 1, i * 2 + 3, i * 2 + 2] for i in range(n - 1)]; a, b, c = (vs[fs[0][q]] for q in range(3)); fs = fs if (b - a).cross(c - a).dot(M.to_3x3() @ V(0, -1, 0)) > 0 else [f[::-1] for f in fs]; p.raw(mat, vs, fs, [col] * len(fs))


def keystone(p, kind):  # 문 위 가운데 돌: 문양을 깊게 파고, 홈 바닥에 빛 띠
    z0, fr, k = 27.35, -3.45, 1.12; E_ = EMB[kind]; o = U(p, 0, 90)
    def mod(D, X, Y, Z): n = lambda s, f: np.sin(X * f + o) * np.sin(Z * f * 1.3 + o * 2 + s) * np.sin(Y * f * .7 + s); return np.maximum(D, (np.abs(X) - (3.95 + (Z - 23.4) * .115) + .10 * n(1, .9)) * .99)
    sculpt(p, (), [(1, at(0, -.25, z0) @ ry(1.0), (4.9, 3.2, 3.95), .32, 0, .1)] + [(0, at(x, y, z) , (r, r * .8, r), 0, 1, .12) for x, y, z, r in ((-4.2, -3.4, 23.5, .75), (4.7, -3.3, 31.2, .85), (4.3, -3.4, 24.6, .5), (-4.9, -3.2, 30.0, .55))], h=.125, k=.1, tris=2300, mat="Rock", col=STONE, bump=.10, bf=.5, mod=mod, zcut=None, holes=[([V(a * k, fr + .06, z0 + b * k) for a, b in q], [r * k * 1.12 for r in rr]) for q, rr in E_])
    [ribbon(p, [(a * k, z0 + b * k) for a, b in q], [r * k for r in rr], fr + .06, .95, dy=.58) for q, rr in E_]
for _i, _k in enumerate(("Courage", "Wisdom", "Endurance", "Fate")):
    def _mk(kind=_k):
        def f(p): keystone(p, kind)
        f.__name__ = "Key" + kind; return f
    prop(401 + _i, False)(_mk()); LOOK4["Key" + _k] = dict(no=1 + _i, moss=.10, size=512, groove=1)


@prop(405)
def DoorFrame(p):  # 1~4 문틀: 큰 돌 셋씩 쌓은 기둥 · 양쪽 인방돌(가운데는 문양 돌이 덮음)
    for s in (-1, 1):
        blk(p, s * 11.15, 0, -.5, 6.2, 6.0, 7.4, cuts=7, ro=.22); blk(p, s * (10.7 + U(p, -.1, .1)), 0, 6.9, 5.4, 5.3, 8.6, cuts=7, ro=.22); blk(p, s * (10.7 + U(p, -.1, .1)), 0, 15.5, 5.5, 5.4, 8.7, cuts=7, ro=.22)
        blk(p, s * 9.1, -.1, 24.1, 10.8, 6.1, 6.5, at(0, 0, 0) @ ry(s * .8), cuts=8, ro=.22, dep=(.02, .09))
    blk(p, 0, .6, 24.2, 8, 4.4, 6.0, cuts=2, ro=0)


def leaf4(p, s):  # 문짝: 테두리 · 오목한 판 · 실금. 돌쩌귀 = x 0(바깥쪽), s = 문이 뻗는 방향
    q = dict(cuts=4, dep=(.003, .02), bev=.10, ro=0, jit=.012); blk(p, s * 3.93, 0, .1, 7.7, .92, 23.7, cuts=1, dep=(.001, .004), bev=.02, ro=0, jit=.002, col=tint(STONE, .97))
    for x, w in ((.68, 1.36), (7.16, 1.36)): blk(p, s * x, 0, 0, w, 1.62, 23.9, **q)
    for z, h in ((.02, 1.75), (22.3, 1.55)): blk(p, s * 3.92, 0, z, 5.2, 1.58, h, **q)
    for c in ([[(2.2, 18.8), (2.9, 16.6), (2.5, 14.6), (3.9, 11.6), (3.6, 9.4)], [(5.9, 9.6), (4.9, 7.0), (5.5, 5.4), (4.2, 2.4)]] if s > 0 else [[(5.7, 21.3), (4.7, 18.2), (5.2, 16.0), (3.4, 12.8)], [(1.9, 9.4), (3.2, 6.8), (2.8, 5.0), (4.6, 2.2)]]): p.decal([(s * a, b) for a, b in c], [.04] + [.09] * (len(c) - 2) + [.03], col=tint(STONE_D, .5), mat="Dark", off=.012)
@prop(406)
def DoorLeafL(p): leaf4(p, 1)
@prop(407)
def DoorLeafR(p): leaf4(p, -1)


@prop(408)
def BackDoor(p):  # 5 올라온 문(닫힌 채): 한 덩이 문기둥과 인방 · 녹슨 쇠띠 둘
    for s in (-1, 1): blk(p, s * 10.5, 0, -.5, 5.0, 5.6, 24.9, cuts=11, ro=.28, dep=(.01, .09), bev=.12)
    blk(p, 0, 0, 24.2, 27.4, 6.4, 6.2, cuts=11, ro=.28, dep=(.01, .08), bev=.12); blk(p, 0, .5, -.3, 16.4, 1.7, 24.6, cuts=2, ro=0, dep=(.002, .01), bev=.04, jit=.004)
    [p.decal(q, [.16, .12, .1], col=tint(STONE_D, .5), mat="Dark", off=.02) for q in ([(-8, 19.0), (-2, 19.3), (3, 18.9)], [(3.4, 23.8), (2.6, 21.4), (3.0, 19.6)], [(-6, 3.6), (-4.6, 1.8), (-5.0, 0)], [(6.6, 12.4), (5.6, 10.0), (6.2, 8.2)])]
    for z in (6.4, 17.6):
        p.chunk((15.6, .42, 1.6), at(.1, -.56, z), cuts=4, depth=(.01, .05), bevel=.12, jit=.05, base=False, col=RUST, mat="Iron"); [rivet(p, x, -.80, z + .05, .30) for x in (-5.6, 0, 5.6)]; p.tube([V(-7.7, -.75, z - 1.15), V(-7.7, -.75, z + 1.15)], .36, sides=8, col=RUST, mat="Iron")


@prop(409)
def StairFlight(p):  # 6 열린 문 안쪽 계단(폭 16, 스물두 단, 높이 24.2). 앞(-Y)에서 뒤로 올라감, 첫 단 앞면 = y 1.6
    for i in range(22): p.chunk((16.6, 2.75, 1.16), at(U(p, -.12, .12), 2.9 + i * 2.0, i * 1.1 + .55) @ rz(U(p, -.7, .7)), cuts=5 if i < 12 else 3, depth=(.01, .10), bevel=.13, rough=.15 if i < 9 else 0, jit=.03, base=False, col=tint(STONE, U(p, .90, 1.1)))
    p.raw("Dark", [V(-8, 2.6, -.4), V(8, 2.6, -.4), V(8, 46, 23.4), V(-8, 46, 23.4)], [[0, 1, 2, 3]], [(40, 38, 42)])


# ════════ 7~12 석실 뼈대 ════════
@prop(411)
def Plinth(p):  # 7 벽 밑 큰 돌 한 줄(길이 14, 높이 5.2, 앞으로 1.8). 벽 면 = y 0
    x = -7.0
    for w in (5.1, 4.2, 4.7): blk(p, x + w / 2, -.4, -.4, w * .985, 2.8, U(p, 5.3, 5.7), cuts=6, ro=.2, bev=.13, dep=(.02, .1)); x += w
@prop(412)
def PlinthB(p):  # 7 의 다른 짜임
    x = -7.0
    for w in (3.9, 5.9, 4.2): blk(p, x + w / 2, -.4, -.4, w * .985, 2.8, U(p, 5.3, 5.7), cuts=6, ro=.2, bev=.13, dep=(.02, .1)); x += w
@prop(413, False)
def Cornice(p):  # 벽 가운데 돌띠(길이 14, 높이 2.6)
    x = -7.0
    for w in (4.9, 4.4, 4.7): blk(p, x + w / 2, -.2, 0, w * .99, 2.4, 2.6, cuts=5, ro=.18, bev=.14, dep=(.02, .09)); x += w
@prop(414)
def CornerPillar(p):  # 8 모서리 기둥(높이 48)
    blk(p, 0, 0, -.4, 12.4, 12.4, 4.0, cuts=7, ro=.22, bev=.10, dep=(.01, .06)); blk(p, 0, 0, 3.5, 10.6, 10.6, 2.0, cuts=5, ro=.2, bev=.16, dep=(.01, .05)); z = 5.4
    for h in (13.2, 12.4, 12.6): blk(p, U(p, -.06, .06), U(p, -.06, .06), z, 8.7, 8.7, h * .997, cuts=9, ro=.22, bev=.06, dep=(.01, .06), jit=.015); z += h
    blk(p, 0, 0, 43.4, 10.6, 10.6, 1.7, cuts=5, ro=.2, bev=.18, dep=(.01, .05)); blk(p, 0, 0, 45.0, 12.6, 12.6, 3.2, cuts=8, ro=.22, bev=.12, dep=(.01, .07))
@prop(415, False)
def CeilBeam(p):  # 천장 돌들보 한 토막(길이 28, 굵기 5.4). 윗면 = z 0
    for x, w in ((-9.4, 9.2), (0, 9.4), (9.4, 9.2)): p.chunk((w * .995, 5.4, 5.4), at(x, 0, -2.7), cuts=8, depth=(.01, .08), bevel=.10, rough=.24, jit=.03, base=False, col=tint(STONE, U(p, .92, 1.08)))
@prop(416, False)
def FloorSeal(p):  # 9 바닥 둥근 문양(지름 46): 바깥 판돌 · 도드라진 고리 둘 · 가운데 판
    a = 0; n = 14
    for i in range(n): w = TAU / n * U(p, .78, 1.22); b = a + w if i < n - 1 else TAU; wedge(p, 14.7, 23 + U(p, -.35, .25), a, min(b, TAU), -.5, .26, tint(STONE, U(p, .86, 1.1)), jit=.05, bev=.12); a = b
    for r0, r1, m in ((12.1, 14.5, 9), (9.3, 11.8, 7)): [wedge(p, r0, r1, TAU * i / m + r0, TAU * (i + 1) / m + r0, -.5, .40, tint(STONE, U(p, .97, 1.05)), jit=.02, bev=.16) for i in range(m)]
    q = cells(p, [(math.cos(TAU * i / 26) * 9.1, math.sin(TAU * i / 26) * 9.1) for i in range(26)], 7, .10)
    [prism(p, [(v.x, v.y) for v in pl], -.5, .24 + U(p, -.04, .04), .10, tint(STONE, U(p, .92, 1.08))) for _, pl in q]
@prop(417, False)
def WallStair(p):  # 10 벽을 타고 오르는 계단 한 토막(+X 로 오름: 열네 단, 길이 30.8 · 높이 18.2). 벽 = +Y(y 0), 앞으로 6.4
    for i in range(14):
        x, z = -14.3 + i * 2.2, i * 1.3; p.chunk((2.75, 6.5 + U(p, -.25, .2), 1.34), at(x, -3.15, z + .67) @ rz(U(p, -1.2, 1.2)), cuts=5, depth=(.02, .10), bevel=.13, rough=.16, jit=.04, base=False, col=tint(STONE, U(p, .92, 1.12)))
        p.chunk((2.3, 5.5, 2.3), at(x + .25, -2.65, z - 1.1), cuts=4, depth=(.03, .13), bevel=.12, rough=.12, jit=.05, base=False, col=tint(STONE_D, U(p, .9, 1.1))); i % 2 or p.chunk((3.6, 4.0, 2.4), at(x + 1.2, -1.9, z - 2.7), cuts=5, depth=(.04, .16), bevel=.12, rough=.14, jit=.06, base=False, col=tint(STONE_D, U(p, .85, 1.02)))
@prop(418, False)
def WallStairEnd(p):  # 10 끊긴 끝(일곱 단이 점점 부서짐)
    for i in range(7):
        x, z, k = -6.6 + i * 2.2, i * 1.3, 1 - max(0, i - 2) * .17; p.chunk((2.7, 6.4 * k + U(p, -.5, .3), 1.34), at(x, -3.2 * k, z + .67) @ rz(U(p, -2, 2)) @ rx(-i * .8), cuts=6 + i, depth=(.02, .12 + .02 * i), bevel=.13, rough=.18, jit=.05, base=False, col=tint(STONE, U(p, .92, 1.12)))
        if i < 5: p.chunk((2.4, 5.4 * k, 2.5), at(x + .25, -2.6 * k, z - 1.1), cuts=6, depth=(.03, .16), bevel=.12, rough=.14, jit=.06, base=False, col=tint(STONE_D, U(p, .9, 1.1)))
        if i < 3: p.chunk((3.4, 3.6 * k, 2.4), at(x + 1.0, -1.8 * k, z - 2.8), cuts=6, depth=(.05, .2), bevel=.12, rough=.14, jit=.06, base=False, col=tint(STONE_D, U(p, .85, 1)))
@prop(419, False)
def RuinBridge(p):  # 11 낡은 돌다리(길이 46 = X, 폭 11). 걷는 면 = z 0
    Tz = lambda x: 3.6 * max(.12, .5 + .5 * noise.noise(V(x * .21, 3.1, 0)) + .35 * noise.noise(V(x * .6, 7.7, 0)) - (.5 if 4 < x < 13 else 0)); Ty = lambda x: 3.6 * max(.10, .55 + .5 * noise.noise(V(x * .24, 13.1, 0)) + .35 * noise.noise(V(x * .55, 1.7, 0)) - (.55 if -15 < x < -5 else 0))
    for s, T_ in ((-1, Tz), (1, Ty)): blockwall(p, -22.5, 22.5, lambda x, T_=T_: T_(x) + 1.2, s * 4.7, 1.8, 4.6, 1.75, -.2, jit=.06, col=STONE); [p.chunk((5.5 * .99, 2.2, 1.5), at(-20 + i * 5.7, s * 4.7, -.9), cuts=4, depth=(.01, .08), bevel=.12, rough=.14, base=False, col=tint(STONE_D, U(p, .95, 1.1))) for i in range(8)]
    for a, q in cells(p, [(-22.6, -4.0), (22.6, -4.0), (22.6, 4.0), (-22.6, 4.0)], 20, .14): prism(p, [(v.x, v.y) for v in q], -1.7, U(p, -.12, .10), .12, tint(STONE, U(p, .88, 1.1)), tilt=.02)
    for s in (-1, 1):  # 양 끝 아래에 남은 아치 밑동
        for i in range(5): a = math.radians(8 + i * 13); R0 = 15.0; p.chunk((3.0, 8.6 - i * .5, 3.4), at(s * (22.4 - R0 * (1 - math.cos(a)) * 1.0 - .6), U(p, -.2, .2), -12.8 + R0 * math.sin(a) * .74) @ ry(s * (90 - math.degrees(a)) * -1 * .55), cuts=6, depth=(.02, .12), bevel=.10, rough=.2, jit=.05, base=False, col=tint(STONE_D, U(p, .9, 1.1)))
        p.chunk((7.5, 8.8, 3.0), at(s * 18.6, 0, -3.2), cuts=7, depth=(.02, .12), bevel=.1, rough=.22, base=False, col=STONE_D)
@prop(420)
def Niche(p):  # 12 빈 벽감(폭 15, 높이 27, 앞으로 5.4). 뒤 = y 0
    hole = lambda x, z: abs(x) < 4.9 and z < 14.6 or math.hypot(x, z - 14.6) < 4.9
    [blockwall(p, a, b, lambda x: t, -2.5, 4.8, w, 3.7, z, jit=.08, col=STONE) for a, b, t, z, w in ((-7.6, -4.7, 27.2, -.3, 3.0), (4.7, 7.6, 27.2, -.3, 3.0), (-4.7, 4.7, 27.0, 19.7, 4.4))]
    for s in (-1, 1): z = -.3; [(blk(p, s * 4.85, -3.1, z_, 2.1, 5.0, h, cuts=5, ro=.15, bev=.14)) for z_, h in ((-.3, 5.2), (4.9, 5.0), (9.9, 4.9))]
    for i in range(9): a = math.radians(10 + i * 20); M = at(math.cos(a) * 4.85, -3.1, 14.6 + math.sin(a) * 4.85) @ ry(90 - math.degrees(a)); p.chunk((1.72, 5.0, 2.15), M, cuts=4, depth=(.01, .07), bevel=.14, rough=.14, jit=.03, base=False, col=tint(STONE, U(p, .95, 1.1)))
    p.raw("Rock", [V(-4.2, -.7, -.3), V(4.2, -.7, -.3), V(4.2, -.7, 19.2), V(-4.2, -.7, 19.2)], [[0, 1, 2, 3]], [tint(STONE_D, .8)])
    blk(p, 0, -2.2, -.3, 6.6, 3.6, 1.5, cuts=4, bev=.16); blk(p, 0, -2.1, 1.2, 5.2, 2.9, 3.5, cuts=5, bev=.1); blk(p, 0, -2.2, 4.6, 7.0, 3.8, 1.4, cuts=5, bev=.2)


# ════════ 13~18 석실에 있는 것 ════════
@prop(421, False)
def FlameRing(p):  # 13 떠 있는 푸른 불꽃을 두른 돌조각 고리(지름 7). 가운데 = z 0
    for a, w, dz, h in ((-118, 1.9, -.5, 1.35), (-84, 1.7, -.55, 1.5), (-46, 2.1, -.3, 1.3), (-8, 1.5, .1, 1.35), (24, 1.3, .55, 1.1), (54, 1.8, .75, 1.0), (100, 1.0, .85, .9), (142, 1.9, .6, 1.15), (178, 1.5, .1, 1.5)): r = 3.05 + U(p, -.15, .15); p.chunk((w * .84, .78, h * .86), at(math.cos(math.radians(a)) * r, math.sin(math.radians(a)) * r, dz) @ rz(a + 90 + U(p, -10, 10)) @ rx(U(p, -14, 14)) @ ry(U(p, -16, 16)), cuts=6, depth=(.03, .16), bevel=.12, jit=.08, rough=0, base=False, col=tint((112, 108, 120), U(p, .9, 1.1)))
    [p.stone(r, at(x, y, z), flat=.75, col=(104, 100, 112), cuts=7) for r, x, y, z in ((.36, -3.5, -2.2, -1.3), (.44, -.4, -3.7, -1.6), (.34, 1.9, -3.4, -1.2), (.22, -3.3, .6, 1.5), (.26, 2.9, 1.6, 1.7), (.13, -1.6, 1.3, .8))]
    p.ball((0, 0, .1), 1.2, col=(150, 232, 255), mat="Glow", sub=1)
@prop(422)
def FireBowl(p):  # 14 푸른 불꽃 돌그릇(지름 11, 높이 5.6). 불자리 = (0, 0, 3.9)
    prof = [(0.001, -.2), (3.0, -.2), (3.15, .2), (3.1, 1.0), (2.7, 1.25), (2.2, 1.45), (2.25, 1.8), (3.3, 2.3), (4.4, 3.2), (5.1, 4.3), (5.4, 5.3), (5.25, 5.55), (4.75, 5.5), (4.35, 4.7), (3.2, 3.8), (0.001, 3.5)]
    def rr(X, Y, Z): return np.hypot(X, Y)
    seg = [(np.array(a), np.array(b)) for a, b in zip(prof, prof[1:])]
    def mod(D, X, Y, Z):
        R = np.hypot(X, Y); d2 = np.full(X.shape, 1e9); inside = np.zeros(X.shape, bool); pts = prof + [(0.0, 3.5), (0.0, -.2)]
        for a, b in zip(pts, pts[1:]): ex, ez = b[0] - a[0], b[1] - a[1]; t = np.clip(((R - a[0]) * ex + (Z - a[1]) * ez) / max(ex * ex + ez * ez, 1e-9), 0, 1); d2 = np.minimum(d2, (R - a[0] - t * ex) ** 2 + (Z - a[1] - t * ez) ** 2); inside ^= ((a[1] > Z) != (b[1] > Z)) & (R < ex * (Z - a[1]) / (ez + 1e-12) + a[0])
        return np.sqrt(d2) * np.where(inside, -1, 1) + .05 * np.sin(X * 1.3 + 1) * np.sin(Y * 1.6) * np.sin(Z * 1.1)
    sculpt(p, (), [(1, at(0, 0, 2.7), (5.6, 5.6, 3.1), .1, 0, .1)], h=.17, k=.05, tris=1500, mat="Rock", col=STONE, bump=.05, mod=mod, zcut=-.15, holes=[([V(-1.6, -5.4, 5.4), V(-1.2, -5.2, 4.4), V(-1.7, -4.6, 3.5)], [.16, .10, .04]), ([V(4.4, -3.4, 5.5), V(4.0, -3.0, 4.6), V(4.2, -2.4, 3.7)], [.18, .10, .04]), ([V(2.6, 4.6, 5.5), V(2.6, 4.1, 4.7)], [.2, .06])])
    p.ball((0, 0, 4.4), 1.5, col=(150, 232, 255), mat="Glow", sub=1)
@prop(423)
def RubbleHeap(p):  # 17 돌덩이 더미
    for x, y, z, w, d, h, a, b, c in ((-1.9, 1.5, 0, 4.4, 3.2, 7.6, 4, 0, 0), (3.2, 1.3, .2, 2.0, 3.6, 6.4, -12, 17, 0), (.8, -.3, 1.9, 5.2, 3.2, 2.6, -8, 0, 0), (.2, -1.6, 0, 7.0, 3.6, 2.0, 5, 0, 0), (-4.9, -1.2, 0, 3.4, 3.4, 3.6, 18, 0, 0), (4.6, -3.0, 0, 4.6, 3.2, 1.7, -14, 4, 0), (-5.4, 1.6, 0, 2.8, 2.6, 3.8, -8, 0, 0), (5.6, 1.4, 0, 2.6, 2.6, 3.2, 20, 0, 0)): p.chunk((w, d, h), at(x, y, z + h / 2 - .2) @ rz(a) @ ry(b), cuts=8, depth=(.02, .12), bevel=.09, rough=.26, jit=.05, base=False, col=tint(STONE, U(p, .9, 1.1)))
    [p.stone(r, at(x, y, r * .35), flat=.8, col=STONE, cuts=7) for r, x, y in ((.62, -2.6, -4.0), (.9, 1.2, -5.0), (.5, 2.3, -1.9), (.35, -4.6, -4.2), (.3, 6.6, -5.0))]
@prop(424)
def RubbleLow(p):  # 17 의 낮은 것(끊긴 계단 밑)
    for x, y, w, d, h, a, b in ((-2.6, .3, 4.0, 3.0, 2.2, 12, 6), (1.6, .8, 3.4, 2.8, 2.6, -20, -8), (4.4, -.6, 2.6, 2.2, 1.6, 34, 5), (-.4, -1.9, 3.0, 2.0, 1.3, -6, 9), (-5.2, -.9, 2.0, 2.2, 1.5, 40, 0)): p.chunk((w, d, h), at(x, y, h / 2 - .25) @ rz(a) @ ry(b), cuts=8, depth=(.03, .14), bevel=.09, rough=.24, jit=.05, base=False, col=tint(STONE, U(p, .9, 1.1)))
    p.scatter(9, 1.5, 7.2, (.25, .7), col=STONE)
def shackleplate(p, x, y, z, M=Matrix()): p.tube([M @ V(x - .55, y, z + .55), M @ V(x - .5, y - .75, z + .3), M @ V(x, y - 1.05, z - .1), M @ V(x + .5, y - .75, z + .3), M @ V(x + .55, y, z + .55)], .24, sides=6, col=FE_L, mat="Iron", smooth=True)
@prop(425, False)
def ChainBlock(p):  # 18 돌에 박힌 쇠고리와 늘어진 쇠사슬(길이 17). 돌 윗면 = z 0
    p.chunk((9.6, 3.6, 3.2), at(0, 0, -1.6), cuts=9, depth=(.02, .1), bevel=.1, rough=.26, base=False, col=STONE); shackleplate(p, -.6, -1.75, -2.2); link(p, (-.6, -2.65, -3.35), (0, 0, 1), (0, 1, 0), 2.5, 2.3, .24, (104, 82, 70), 14, 6)
    P = [V(-.6, -2.65, -4.2), V(-.5, -2.65, -8), V(-.35, -2.65, -12), V(-.55, -2.65, -15), V(-1.6, -2.75, -16.6), V(-3.2, -2.9, -17.2)]; chain(p, P, 1.85, 1.25, .27, (100, 86, 80))
@prop(426, False)
def ChainLong(p): chain(p, [V(0, 0, 0), V(.15, .1, -9), V(-.1, 0, -18), V(.2, 0, -26)], 2.1, 1.35, .28, (98, 86, 80)); link(p, (0, 0, .5), (0, 0, 1), (0, 1, 0), 1.9, 1.5, .22, (98, 84, 78), 12, 5)  # 18 긴 것


LOOK4.update({
    "DoorFrame": dict(no=1, moss=.24), "DoorLeafL": dict(no=2, paint={"Rock": stone4s}, streak=.5, moss=.05, stain=.7, far=(60, 90, 1)), "DoorLeafR": dict(no=2, paint={"Rock": stone4s}, streak=.5, moss=.05, stain=.7, far=(60, 90, 1)), "BackDoor": dict(no=5, paint={"Rock": stone4s}, streak=.5, moss=.05, rust=1.2, far=(60, 90, 1)), "StairFlight": dict(no=6, far=(14, 26, .45)),
    "Plinth": dict(no=7, moss=.26), "PlinthB": dict(no=7, moss=.26), "Cornice": dict(no=7, moss=.05), "CornerPillar": dict(no=8, moss=.12, far=(18, 40, .6)), "CeilBeam": dict(no=8, moss=0), "FloorSeal": dict(no=9, size=1024, dirt=.4), "WallStair": dict(no=10), "WallStairEnd": dict(no=10), "RuinBridge": dict(no=11), "Niche": dict(no=12, moss=.14),
    "FlameRing": dict(no=17, see=13, glow=((140, 232, 255), 3.4, 1.1), drop=("Glow",)), "FireBowl": dict(no=17, see=14, glow=((140, 232, 255), 4.2, .8), drop=("Glow",)), "RubbleHeap": dict(no=17), "RubbleLow": dict(no=17), "ChainBlock": dict(no=18, moss=.18, rust=.55), "ChainLong": dict(no=27, rust=1.0),
})
# ── 여기까지 1 ──


# ════════ 뼈와 해골(여러 군데서 찍어 씀) ════════
BN = (204, 190, 158)
def _skull(tris=900):  # 앞 = -Y, 반지름 1, 턱까지
    def f(q):
        sculpt(q, (), [(0, at(0, .18, .22), (.80, .98, .80), 0, 0, .1), (0, at(0, -.52, -.12), (.62, .46, .56), 0, 0, .25), (1, at(0, -.62, -.62), (.40, .30, .30), .12, 0, .22), (0, at(-.52, -.56, -.24), (.22, .24, .16), 0, 0, .14), (0, at(.52, -.56, -.24), (.22, .24, .16), 0, 0, .14), (0, at(0, -.86, .08), (.52, .12, .10), 0, 0, .1), (1, at(0, -.60, -.98), (.38, .30, .14), .08, 0, .08),
            (0, at(-.31, -.98, -.10) @ ry(10), (.215, .34, .195), 0, 1, .05), (0, at(.31, -.98, -.10) @ ry(-10), (.215, .34, .195), 0, 1, .05), (0, at(-.055, -1.02, -.41) @ ry(14), (.06, .24, .13), 0, 1, .03), (0, at(.055, -1.02, -.41) @ ry(-14), (.06, .24, .13), 0, 1, .03), (1, at(0, -.92, -.835), (.33, .12, .022), .01, 1, .02)] + [(1, at(x, -.95, -.77), (.012, .06, .10), 0, 1, .012) for x in (-.22, -.13, -.045, .045, .13, .22)], h=.052, k=.1, tris=tris, mat="Bone", col=BN, bump=.02, bf=1.2, zcut=None)
        for x in (-1, 1): q.ball((x * .31, -.80, -.10), .165, col=(34, 28, 26), mat="Dark", sub=1, squash=(1, .55, .95))
        q.ball((0, -.86, -.42), .10, col=(38, 31, 28), mat="Dark", sub=1, squash=(1, .5, 1.1))
    return f
def _bone(tris=300):  # 길이 10(z 0~10), 굵기 1
    def f(q): sculpt(q, [([V(0, 0, .3), V(.12, 0, 3), V(.1, .05, 6.5), V(0, 0, 9.7)], [.88, .52, .50, .85], None)], [(0, at(-.62, 0, -.05), (.62, .62, .72), 0, 0, .3), (0, at(.62, 0, .1), (.60, .62, .70), 0, 0, .3), (0, at(-.58, .05, 9.95), (.60, .60, .66), 0, 0, .3), (0, at(.62, 0, 9.9), (.62, .58, .70), 0, 0, .3)], h=.17, k=.3, tris=tris, mat="Bone", col=BN, ridge=0, bump=.05, bf=.5, zcut=None, kind="clay")
    return f
def _snapbone(tris=280):  # 부러져 끝이 뾰족한 것
    def mod(D, X, Y, Z): return np.maximum(D, (Z - (6.6 + 1.6 * np.sin(X * 5 + 1) * np.cos(Y * 4) - X * 2.2)) * .5)
    def f(q): sculpt(q, [([V(0, 0, .3), V(.12, 0, 3), V(.1, .05, 6.5), V(0, 0, 9.4)], [.88, .52, .50, .5], None)], [(0, at(-.62, 0, -.05), (.62, .62, .72), 0, 0, .3), (0, at(.62, 0, .1), (.60, .62, .70), 0, 0, .3)], h=.15, k=.3, tris=tris, mat="Bone", col=BN, ridge=0, bump=.05, bf=.5, zcut=None, kind="clay", mod=mod)
    return f
def _beast(tris=1500):  # 짐승 머리뼈: 긴 주둥이 = -Y, 길이 약 3.2
    def f(q):
        sculpt(q, (), [(0, at(0, .62, .30), (.78, .92, .70), 0, 0, .1), (0, at(0, -.10, .30), (.62, .62, .42), 0, 0, .25), (1, at(0, -.95, .06) @ rx(8), (.36, .86, .26), .2, 0, .25), (1, at(0, -1.62, -.02), (.33, .26, .24), .16, 0, .15), (0, at(-.72, .02, .02) @ rz(14), (.20, .66, .16), 0, 0, .12), (0, at(.72, .02, .02) @ rz(-14), (.20, .66, .16), 0, 0, .12), (0, at(0, 1.30, .55), (.16, .40, .34), 0, 0, .2),
            (0, at(-.46, -.30, .34) @ rz(18), (.25, .33, .27), 0, 1, .05), (0, at(.46, -.30, .34) @ rz(-18), (.25, .33, .27), 0, 1, .05), (0, at(0, -1.74, .20) @ rx(-20), (.19, .34, .16), 0, 1, .05), (0, at(-.60, .42, .12), (.22, .36, .22), 0, 1, .06), (0, at(.60, .42, .12), (.22, .36, .22), 0, 1, .06)], h=.07, k=.1, tris=tris, mat="Bone", col=BN, bump=.03, bf=.9, zcut=None)
        sculpt(q, (), [(1, at(-.38, -.62, -.72) @ rz(-10) @ rx(-9), (.11, 1.15, .20), .08, 0, .1), (1, at(.38, -.62, -.72) @ rz(10) @ rx(-9), (.11, 1.15, .20), .08, 0, .1), (1, at(0, -1.62, -.92), (.26, .22, .15), .1, 0, .15), (0, at(-.56, .42, -.36), (.12, .24, .34), 0, 0, .15), (0, at(.56, .42, -.36), (.12, .24, .34), 0, 0, .15)], h=.07, k=.1, tris=520, mat="Bone", col=BN, bump=.02, zcut=None)
        T_ = lambda a, b, c, r: q.tube([V(*a), V(*b), V(*c)], [r, r * .72, .012], sides=6, col=(226, 214, 184), mat="Bone", smooth=True)
        for x in (-1, 1):
            q.ball((x * .42, -.28, .32), .19, col=(34, 28, 26), mat="Dark", sub=1); T_((x * .27, -1.70, -.14), (x * .31, -1.80, -.50), (x * .27, -1.70, -.80), .115); T_((x * .20, -1.72, -.82), (x * .22, -1.84, -.55), (x * .19, -1.80, -.30), .10)
            for k in range(5): T_((x * .33, -1.36 + k * .25, -.12), (x * .345, -1.38 + k * .25, -.26), (x * .33, -1.36 + k * .25, -.42), .085); T_((x * (.27 + k * .035), -1.42 + k * .27, -.60), (x * (.28 + k * .035), -1.44 + k * .27, -.48), (x * (.27 + k * .035), -1.42 + k * .27, -.36), .07)
        q.ball((0, -1.86, .20), .13, col=(38, 31, 28), mat="Dark", sub=1)
    return f
def skull4(p, M, k=1.0, fine=True): stamp(p, "skull" if fine is True else "skullM" if fine else "skullL", _skull(900 if fine is True else 420 if fine else 130), M @ Matrix.Scale(k, 4))
def bone4(p, a, b, r, snap=False):  # a → b
    a, b = Vector(a), Vector(b); d = b - a; L = d.length; stamp(p, "snap" if snap else "bone", _snapbone() if snap else _bone(), Matrix.Translation(a) @ d.to_track_quat("Z", "Y").to_matrix().to_4x4() @ rz(U(p, 0, 360)) @ Matrix.Diagonal((r, r, L / 10, 1)))


def _hand(q):  # 뼈손: 손목 = 원점, 손가락은 -Z 로
    for i, (x, l) in enumerate(((-.42, .72), (-.15, .95), (.12, .98), (.38, .86))): q.tube([V(x * .45, 0, 0), V(x * .8, -.05, -.42), V(x, -.10, -.62)], [.075, .055, .07], sides=5, col=BN, mat="Bone", smooth=True); q.tube([V(x, -.10, -.60), V(x * 1.12, -.16, -.62 - l * .5), V(x * 1.15, -.02, -.62 - l)], [.07, .055, .02], sides=5, col=BN, mat="Bone", smooth=True)
    q.tube([V(-.2, 0, -.05), V(-.62, -.12, -.35), V(-.78, -.14, -.75)], [.08, .06, .02], sides=5, col=BN, mat="Bone", smooth=True); q.ball((0, 0, -.05), .2, mat="Bone", col=BN, squash=(1.2, .7, .8))
def _foot(q):  # 뼈발: 발목 = 원점, 발가락은 -Y 로
    q.ball((0, .28, -.18), .24, mat="Bone", col=BN, squash=(.8, 1.2, .8))
    for i, (x, l) in enumerate(((-.30, .95), (-.14, 1.08), (.02, 1.08), (.17, 1.0), (.31, .85))): q.tube([V(x * .4, -.05, -.10), V(x * .85, -.55, -.26), V(x * 1.05, -.62 - l * .55, -.34), V(x * 1.1, -.55 - l, -.40)], [.10, .065, .06, .025], sides=5, col=BN, mat="Bone", smooth=True)
def skeleton4(p, J, k=1.0, ribs=9):  # 관절 자리(J)대로 앉힌 해골
    P = {a: Vector(b) for a, b in J.items() if a not in ("headM",)}; sp = [P["hip"], P["hip"].lerp(P["neck"], .35) + P.get("bend", V(0, 0, 0)), P["hip"].lerp(P["neck"], .7) + P.get("bend", V(0, 0, 0)), P["neck"], P["neck"] + (P["neck"] - P["hip"]).normalized() * .55]; Q, _ = resample(sp, [1] * len(sp), .30)
    for i, q in enumerate(Q[1:-1]): p.ball(q, .20 * k * lerp(1.15, .75, i / len(Q)), col=BN, mat="Bone", squash=(1.25, 1.0, .72))
    up = (P["neck"] - P["hip"]).normalized(); sd = (P["shR"] - P["shL"]).normalized(); fw = sd.cross(up).normalized(); fw = fw if fw.dot(P.get("front", V(0, -1, 0))) > 0 else -fw; top = P["neck"]; H = (P["neck"] - P["hip"]).length
    for i in range(ribs):
        t = i / (ribs - 1); c = top - up * (H * (.07 + .43 * t)); w = k * (.52 + .42 * math.sin(math.pi * min(1, .20 + .62 * t))); dp = k * (.55 + .32 * math.sin(math.pi * min(1, .25 + .55 * t)))
        for s in (-1, 1):
            e = 1.0 if t < .72 else .62; pts = [c + sd * s * w * math.sin(a) + fw * dp * (.5 - .5 * math.cos(a) * 1.0 - .22) - up * (.34 * k * (a / math.pi) ** .8) for a in [math.pi * e * j / 7 for j in range(8)]]; p.tube(pts, [.075 * k] * 6 + [.065 * k, .05 * k], sides=5, col=tint(BN, U(p, .92, 1.05)), mat="Bone", smooth=True)
    st = top - up * H * .10 + fw * k * .78; p.tube([st, st - up * H * .16, st - up * H * .30 + fw * .06], [.12 * k, .11 * k, .05 * k], sides=6, col=BN, mat="Bone", smooth=True)
    for s, a in (("L", "shL"), ("R", "shR")): p.tube([top - up * .05 + fw * .55 * k, top.lerp(P[a], .5) + fw * .42 * k + up * .1, P[a]], .075 * k, sides=5, col=BN, mat="Bone", smooth=True); p.ball(P[a], .20 * k, col=BN, mat="Bone")
    hp = P["hip"]; hs = (P["legR"] - P["legL"]).normalized(); hf = hs.cross(up).normalized(); hf = hf if hf.dot(P.get("front", V(0, -1, 0))) > 0 else -hf
    for s in (-1, 1): stamp(p, "pelvis", lambda q: sculpt(q, (), [(0, at(.42, .05, .22) @ ry(24), (.44, .16, .52), 0, 0, .1), (0, at(.36, -.10, -.32), (.22, .2, .26), 0, 0, .2), (0, at(.62, .02, .52) , (.30, .13, .16), 0, 0, .15), (0, at(.40, -.10, .34), (.22, .2, .24), 0, 1, .1), (0, at(.10, -.18, -.40), (.18, .12, .12), 0, 0, .12)], h=.055, k=.1, tris=260, mat="Bone", col=BN, zcut=None), Matrix.Translation(hp) @ Matrix((hs, -hf, up)).transposed().to_4x4() @ Matrix.Diagonal((s * k * 1.15, k * 1.15, k * 1.15, 1)))
    for s in "LR":
        for a, b, r in (("sh", "el", .15), ("leg", "kn", .19)): bone4(p, P[a + s], P[b + s], r * k)
        for a, b, r in (("el", "wr", .10), ("kn", "an", .13)): e = P[a + s]; g = P[b + s]; w = (g - e).cross(V(.3, .2, .9)).normalized() * .10 * k; bone4(p, e + w * .4, g + w, r * k); bone4(p, e - w, g - w * .9, r * .8 * k)
        w = P["wr" + s]; d = P.get("hd" + s, (w - P["el" + s])).normalized(); stamp(p, "hand", _hand, Matrix.Translation(w) @ (-d).to_track_quat("Z", "Y").to_matrix().to_4x4() @ rz(U(p, -30, 30)) @ Matrix.Diagonal((k * (1 if s == "L" else -1), k, k, 1)))
        f = P.get("ft" + s, V(0, -1, 0)).normalized(); stamp(p, "foot", _foot, Matrix.Translation(P["an" + s]) @ rz(math.degrees(math.atan2(f.y, f.x)) + 90) @ rx(math.degrees(math.asin(max(-1, min(1, f.z)))) * -1) @ Matrix.Diagonal((k * (1 if s == "L" else -1), k, k, 1)))
    M = J.get("headM") or Matrix.Translation(P["neck"] + up * .95 * k); skull4(p, M, .78 * k)


# ════════ 19~24 먼저 오른 탐험가의 흔적 ════════
def tally(p, x, z, s=1.0, n=5, y0=-60, mats=("Rock",), M=None, dark=(38, 36, 42), lite=(150, 148, 160)):  # 날짜 세는 금: 세로 넷에 빗금 하나
    L = [([(x + i * .30 * s + U(p, -.03, .03), z + .62 * s + U(p, -.08, .05)), (x + i * .30 * s + U(p, -.05, .05), z - .62 * s + U(p, -.06, .08))]) for i in range(min(n, 4))] + ([[(x - .28 * s, z - .30 * s), (x + 1.18 * s, z + .36 * s)]] if n > 4 else [])
    for q in L: p.decal([(a + .035 * s, b - .03 * s) for a, b in q], [.06 * s, .10 * s], col=lite, mat="Chalk", off=.012, mats=mats, sub=.5); p.decal(q, [.09 * s, .06 * s], col=dark, mat="Dark", off=.022, mats=mats, sub=.5)
@prop(431)
def ShieldSpear(p):  # 19 바닥에 박힌 창에 꿰인 둥근 방패(지름 8.4)
    M = at(0, 0, 4.15) @ rz(12) @ rx(-14) @ rx(90)  # 방패 면(+Z → -Y)
    disc(p, (0, 0, 0), 3.85, -.22, .22, 9, (124, 88, 58), M @ rz(82)); [p.tube([M @ V(math.cos(TAU * i / 28) * 3.95, math.sin(TAU * i / 28) * 3.95, 0) for i in range(29)], .33, sides=7, col=FE_L, mat="Iron", caps=False, smooth=False, rough=.05)]
    p.lathe([(1.35, .18), (1.35, .38), (1.12, .44), (.98, .82), (.62, 1.12), (0.001, 1.24)], M, n=16, col=FE_L, mat="Iron", smooth=True); [p.ball((math.cos(TAU * i / 7) * 1.23, math.sin(TAU * i / 7) * 1.23, .44), .11, M, col=(170, 166, 162), mat="Iron") for i in range(7)]
    for q, w in (([(-1.9, 2.7), (-1.2, 1.7), (.1, 1.0)], .30), ([(.7, 2.9), (1.4, 1.9), (2.4, 1.3)], .26), ([(-2.6, -.2), (-1.9, -1.4), (-1.2, -2.0)], .30), ([(.5, -1.0), (1.2, -2.0), (2.1, -2.7)], .28), ([(-1.0, -1.3), (-.4, -2.3), (.3, -3.0)], .22)): p.decal([(x, 4.15 + z) for x, z in q], [.05, w, .04], col=(44, 28, 20), mat="Dark", off=.05, mats=("Wood",), sub=.4); p.decal([(x + .12, 4.05 + z) for x, z in q], [.03, w * .5, .03], col=(176, 134, 92), mat="Chalk", off=.03, mats=("Wood",), sub=.4)
    a, b = V(-4.4, 1.6, .1), V(5.0, -2.8, 8.4); d = (b - a).normalized(); p.stick(a, b, .22, bend=.01, segs=6, col=(112, 72, 50), tip=.95, cap=OAK_D, mat="Wood"); q = Matrix.Translation(b) @ d.to_track_quat("Z", "Y").to_matrix().to_4x4(); p.lathe([(.27, -.9), (.33, -.3), (.24, .2)], q, n=8, col=FE_L, mat="Iron"); p.blade(2.6, 1.25, q, t=.17, col=FE_L, rust=.4, tip=.75, nick=.12); p.scatter(4, 1.2, 4.0, (.18, .4), col=STONE)
@prop(432)
def Backpack(p):  # 20 버려진 배낭(폭 6.4, 높이 6.6): 열린 덮개 · 두루마리 · 옆주머니의 병
    C = LEA; N_ = lambda X, Y, Z, f, a: a * np.sin(X * f + 1.3) * np.sin(Y * f * 1.2 + .4) * np.sin(Z * f * .9 + 2.0)
    def mod(D, X, Y, Z): return np.maximum(D, (Z - (4.75 + .35 * np.sin(X * 1.7 + .5) + .20 * np.sin(X * 4.1 + Y * 2))) * .8) + N_(X, Y, Z, 1.6, .16) + .05 * np.sin(Z * 4 + X * 1.5)
    sculpt(p, (), [(1, at(0, 0, 2.4) @ rx(-3), (2.35, 1.65, 2.75), .8, 0, .2), (0, at(0, 0, .9), (2.75, 2.0, 1.3), 0, 0, .6), (1, at(0, .1, 4.4), (1.95, 1.28, 2.2), .4, 1, .12)], h=.13, k=.2, tris=2200, mat="Cloth", col=C, mod=mod, zcut=-.05)
    sculpt(p, (), [(1, at(-.45, -1.85, 1.55) @ rx(-4), (1.6, .75, 1.25), .45, 0, .2)], h=.12, k=.2, tris=700, mat="Cloth", col=tint(C, 1.05), mod=lambda D, X, Y, Z: D + N_(X, Y, Z, 2.2, .10), zcut=-.05)
    p.cloth(lambda u, v: V(-2.15 + 3.4 * u, -2.0 - .75 * math.sin(v * 1.75) - .06 * math.sin(u * 9), 2.95 - 1.35 * v ** 1.3 - .12 * math.sin(u * 7 + 1)), 9, 6, col=tint(C, 1.12), th=.14, ragged=.12)
    p.cloth(lambda u, v: V(-2.3 + 4.7 * u + .3 * v, 1.35 - .35 * math.sin(v * 3.1) + v * .9, 4.35 + 1.75 * math.sin(v * 1.9) - .7 * v * v + .22 * math.sin(u * 6 + v * 2)), 11, 8, col=tint(C, 1.04), th=.15, ragged=.28)  # 뒤로 젖힌 덮개
    for x in (-1.35, .55): p.cloth(lambda u, v, x=x: V(x + .42 * u - .1, -2.72 - .20 * math.sin(v * 3) - (.4 * max(0, v - .75) / .25), 2.75 - 2.5 * min(v, .9)), 2, 8, col=LEA_D, th=.12, ragged=.05); strip(p, [(x - .12, 1.02), (x + .56, 1.02), (x + .56, 1.62), (x - .12, 1.62)], .14, .12, -2.98, close=True, col=FE_L, mat="Iron")
    for x, y, r, a in ((-.75, -.15, .62, 6), (1.0, .2, .52, -10)):
        M = at(x, y, 3.2) @ ry(a) @ rx(-5); p.lathe([(0.001, 0), (r, 0), (r * 1.02, 1.2), (r, 2.45), (r * .80, 2.45), (r * .80, 2.30), (r * .62, 2.30), (r * .62, 2.48), (r * .42, 2.48), (r * .42, 2.28), (0.001, 2.28)], M, n=14, col=(196, 176, 144), mat="Cloth")
    sculpt(p, (), [(1, at(2.85, -.4, 1.05), (.75, 1.0, 1.05), .45, 0, .1), (1, at(2.85, -.4, 1.8), (.55, .75, .9), .35, 1, .08)], h=.12, k=.1, tris=500, mat="Cloth", col=tint(C, .92), mod=lambda D, X, Y, Z: D + N_(X, Y, Z, 2.4, .10), zcut=-.05)
    p.lathe([(0.001, .5), (.62, .5), (.70, .8), (.70, 2.4), (.52, 2.9), (.26, 3.25), (.24, 4.0), (.33, 4.05), (.33, 4.25), (.18, 4.25), (.18, 3.9)], at(2.85, -.4, 0) @ ry(4), n=14, col=(120, 148, 140), mat="Glaze", smooth=True); p.lathe([(.17, 4.1), (.19, 4.5), (0.001, 4.52)], at(2.85, -.4, 0) @ ry(4), n=8, col=(150, 118, 82), mat="Cap")
    for s in (-1, 1): p.cloth(lambda u, v, s=s: V(s * (1.35 + .4 * u) + (1.5 if s > 0 else -.5) * math.sin(v * 3.1), 1.75 + 1.35 * math.sin(v * 2.9) + .1, 4.3 - 4.1 * v), 2, 10, col=LEA_D, th=.13, ragged=.05)
@prop(433)
def CampPot(p):  # 21 꺼진 모닥불과 무쇠 솥(지름 9)
    p.ground_patch(3.5, .35, col=(58, 55, 58), n=18, rings=3, mat="Dirt"); n = 11
    for i in range(n): a = TAU * i / n + U(p, -.12, .12); r = U(p, .62, .98); p.stone(r, at(math.cos(a) * 3.65, math.sin(a) * 3.65, r * .42), flat=.82, col=tint(STONE, .74), cuts=8)
    for i in range(7): a = TAU * i / 7 + .3; b = i in (1, 3, 6); d = DIR(a); bark(p, [d * 3.0 + V(0, 0, .55), d * 1.6 + V(0, 0, .65), d * .25 + V(0, 0, 1.0)], [.36, .34, .30], 7, OAK if b else (54, 48, 46), knot=.1, cap=(168, 128, 88) if b else (70, 64, 62))
    p.lathe([(0.001, 1.75), (1.1, 1.85), (1.85, 2.45), (2.12, 3.3), (1.92, 4.15), (1.62, 4.55), (1.72, 4.75), (2.05, 4.95), (2.05, 5.25), (1.72, 5.22), (1.45, 4.8), (1.65, 3.6), (1.3, 2.4), (0.001, 2.2)], n=20, col=(112, 112, 124), mat="Iron", smooth=True)
    for a in (-90, 30, 150): d = DIR(math.radians(a)); p.tube([d * 1.55 + V(0, 0, 2.5), d * 1.9 + V(0, 0, 1.4), d * 2.05 + V(0, 0, .45)], [.22, .17, .13], sides=6, col=(96, 96, 106), mat="Iron")
    p.tube(resample([V(2.05, -.2, 4.7), V(2.35, -1.2, 4.0), V(1.7, -2.3, 3.3), V(0, -2.75, 2.95), V(-1.7, -2.3, 3.5), V(-2.3, -1.2, 4.1), V(-2.05, -.2, 4.7)], [1] * 7, .5)[0], .10, sides=6, col=(120, 120, 130), mat="Iron", smooth=True)
@prop(434)
def TallyStone(p):  # 23 날짜를 센 돌(폭 12, 높이 6.6)
    p.chunk((12, 5.6, 7.0), at(0, 0, 3.2), cuts=10, depth=(.02, .08), bevel=.09, rough=.2, jit=.03, base=False, col=(132, 134, 150)); R_ = [(-4.6, 5.0, 5), (-2.6, 4.75, 5), (-.55, 4.6, 5), (1.9, 4.35, 5), (-4.6, 3.3, 5), (-2.7, 3.0, 5), (-.4, 2.85, 5), (2.0, 2.75, 4), (-4.5, 1.6, 5), (-2.3, 1.35, 5), (.0, 1.15, 5), (2.4, 1.0, 2)]
    [tally(p, x, z, 1.0, n) for x, z, n in R_]
@prop(435)
def TornBanner(p):  # 24 돌에 끼워 세운 찢긴 깃발(높이 13)
    M = ry(5); bark(p, [M @ V(0, 0, -.3), M @ V(.12, 0, 4), M @ V(-.05, 0, 9), M @ V(.05, 0, 13.0)], [.34, .30, .27, .22], 8, (100, 82, 64), knot=.10, cap=(150, 124, 92)); bark(p, [M @ V(-3.1, -.25, 11.6), M @ V(0, -.32, 11.4), M @ V(3.0, -.2, 10.9)], [.17, .22, .17], 7, (108, 88, 68), knot=.1, cap=(150, 124, 92)); knot(p, M @ V(0, -.2, 11.35), .42)
    def f(u, v): w = 2.35 - .75 * v; x = lerp(-w, w, u); sag_ = .9 * math.sin(math.pi * u) * (1 - v) ** 2; return M @ V(x + .10 * math.sin(v * 5), -.55 - .28 * math.sin(u * 8 + v * 3) * (.3 + v) - .15 * v, 11.75 - .42 * u - sag_ - 7.0 * v * (1 + .10 * math.sin(u * 13) * v))
    p.cloth(f, 12, 16, col=(172, 152, 122), th=.09, ragged=.55, stain=.3)
    g = [[(0, .7), (.45, .7), (0, 0), (.5, 0)], [(0, 0), (.25, .7), (.25, 0)], [(0, .6), (.5, .6), (.25, .3), (.5, 0), (0, 0)], [(.25, .7), (.25, 0), (0, .35), (.5, .5)], [(0, .7), (0, .1), (.45, 0), (.45, .6)], [(.0, .0), (.0, .7), (.4, .5)], [(.05, .7), (.45, .35), (.05, 0)], [(0, .35), (.5, .35), (.25, .7), (.25, 0)]]
    for r, n in enumerate((5, 5, 5, 2)):
        for i in range(n): q = g[(r * 3 + i * 5) % 8]; x0, z0 = -1.45 + i * .60 + r * .05 + (.9 if n == 2 else 0), 8.9 - r * 1.12 - i * .05; p.decal([(x0 + a * .85, z0 + b * .95) for a, b in q], [.10] * len(q), col=(66, 54, 46), mat="Chalk", off=.05, mats=("Cloth",), sub=.4)
    p.chunk((3.4, 3.0, 5.2), at(2.2, 1.3, 2.3) @ rz(12), cuts=9, depth=(.03, .13), bevel=.09, rough=.2, base=False, col=STONE); p.chunk((3.8, 2.6, 2.6), at(-2.0, .9, .9) @ rz(-14) @ ry(-8), cuts=9, depth=(.03, .13), bevel=.09, rough=.2, base=False, col=STONE); [p.stone(r, at(x, y, r * .35), flat=.7, col=STONE) for r, x, y in ((.7, 1.6, -1.2), (.4, -.8, -1.5))]


# ════════ 25~30 꼭대기와 높은 석실 ════════
@prop(441)
def SteleDais(p):  # 25 둥근 돌단 세 층(지름 30, 높이 4.8). 비석은 따로
    for r, z0, z1, n, o in ((15.0, -.5, 1.6, 22, 0), (11.8, 1.2, 3.2, 18, .1), (8.6, 2.8, 4.8, 14, .2)): tier(p, r - 3.6, r, z0, z1, n, STONE, off=o, jit=.05, bev=.16)
    [prism(p, [(v.x, v.y) for v in q], 3.0, 4.72 + U(p, -.05, .05), .12, tint(STONE, U(p, .9, 1.08))) for _, q in cells(p, [(math.cos(TAU * i / 22) * 5.15, math.sin(TAU * i / 22) * 5.15) for i in range(22)], 9, .12)]
@prop(442)
def FifthStele(p):  # 25 5층 비석(폭 8, 높이 18, 두께 2.8). 금 = Glow
    def mod(D, X, Y, Z): t = 17.6 - .16 * X - np.maximum(0, X - 1.4) * .55 - .12 * np.sin(X * 1.5 + .7); r = 3.95 - .32 * np.tanh(3 * np.sin(Z * .75 + .5)) * (np.sin(Z * .41) > -.3); l = 3.95 - .22 * np.tanh(3 * np.sin(Z * .62 + 2.5)); return np.maximum(np.maximum(np.maximum(D, (Z - t) * .85), (X - r) * .9), (-X - l) * .9)
    C_ = [([(3.6, 6.6), (2.2, 5.9), (1.5, 4.5), (.3, 3.6), (-.2, 1.9), (-.9, .3)], [.05, .12, .16, .16, .14, .10]), ([(1.5, 4.5), (2.1, 3.0), (3.4, 2.2)], [.12, .09, .03]), ([(.3, 3.6), (-1.0, 4.4), (-1.6, 5.8)], [.12, .08, .02]), ([(2.2, 5.9), (2.0, 7.6), (2.6, 8.8)], [.10, .07, .02])]
    sculpt(p, (), [(1, at(0, 0, 8.6), (4.1, 1.45, 9.6), .25, 0, .1), (0, at(-4.2, -1.3, 12.5), (.5, .6, .9), 0, 1, .1), (0, at(4.0, -1.2, 9.6), (.6, .7, 1.1), 0, 1, .1)], h=.19, k=.08, tris=1700, mat="Rock", col=(134, 130, 140), bump=.07, bf=.5, mod=mod, zcut=-.4, holes=[([V(a, -1.42, b) for a, b in q], [r * 1.35 for r in rr]) for q, rr in C_])
    [ribbon(p, q, rr, -1.42, 1.0, dy=.75, col=(130, 210, 255)) for q, rr in C_]
def arch4(p, W, H, th=5.6, w=4.6, n=9, col=STONE, rr=None, imp=True):  # 돌 아치: 뚫린 데 폭 W, 꼭대기 높이 H. 가운데 y 0
    r = W / 2; zs = H - r
    for s in (-1, 1):
        z = -.4; hs = (zs * .34, zs * .32, zs * .34 + .4)
        for k, h in enumerate(hs): blk(p, s * (r + w / 2 + (.25 if k == 0 else 0)), U(p, -.1, .1), z, w + (.7 if k == 0 else 0), th + (.7 if k == 0 else 0), h * .99, col=col, cuts=8, bev=.10, ro=.24, dep=(.02, .1)); z += h
        imp and blk(p, s * (r + w / 2), 0, zs - 1.2, w + .9, th + .8, 2.2, col=col, cuts=6, bev=.16)
    for i in range(n): a0 = math.pi * (i + .5) / n; M = at(math.cos(a0) * (r + w * .52), U(p, -.1, .1), zs + 1.0 * (1 if imp else 0) + math.sin(a0) * (r + w * .52)) @ ry(90 - math.degrees(a0)); L_ = math.pi * (r + w * .52) / n; p.chunk((L_ * 1.06, th * U(p, .97, 1.05), w * U(p, .94, 1.06)), M, cuts=7, depth=(.02, .1), bevel=.12, rough=.2, jit=.04, base=False, col=tint(col, U(p, .9, 1.1)))
@prop(443)
def GateArch(p): arch4(p, 17.4, 25.0, 6.0, 4.9, 9, (128, 138, 152))  # 26 쇠창살 문의 돌 아치
def bars4(p, W, H, n, bend=None, col=(98, 78, 68), r=.36, cross=(4.0, 15.5), top=True, sides=7):  # 쇠창살(반원 꼭대기). bend(x, z) → (dx, dy)
    R_ = W / 2; zs = H - R_; bend = bend or (lambda x, z: (0, 0))
    for i in range(n):
        x = -R_ + W * (i + 1) / (n + 1); zt = zs + math.sqrt(max(0, R_ * R_ - x * x)) if top else H; m = 11; pts = []
        for k in range(m + 1): z = lerp(-.3, zt + .5, k / m); dx, dy = bend(x, z); pts.append(V(x + dx, dy, z))
        p.tube(pts, [r * U(p, .92, 1.06) for _ in pts], sides=sides, col=tint(col, U(p, .85, 1.1)), mat="Iron")
    for z in cross:
        pts = [V(lerp(-R_ - .4, R_ + .4, k / 14), -.05, z) for k in range(15)]; pts = [q + V(bend(q.x, z)[0] * .5, bend(q.x, z)[1], bend(q.x, z)[0] * .16) for q in pts]; vs = []; fs = []
        for q in pts: vs += [q + V(0, -.30, -.62), q + V(0, -.30, .62), q + V(0, .34, .62), q + V(0, .34, -.62)]
        for k in range(len(pts) - 1): fs += [[k * 4 + a, (k + 1) * 4 + a, (k + 1) * 4 + (a + 1) % 4, k * 4 + (a + 1) % 4][::-1] for a in range(4)]
        A, B, C = (vs[fs[0][j]] for j in range(3)); fs = fs if (B - A).cross(C - A).dot(V(0, -1, 0)) > 0 else [f[::-1] for f in fs]; p.raw("Iron", vs, fs, [tint(col, U(p, .9, 1.1))] * len(fs))
@prop(444)
def GateBars(p): bars4(p, 17.4, 25.0, 6)  # 26 곧은 쇠창살(트롤이 나오기 전)
@prop(445)
def GateBent(p):  # 26 트롤이 벌리고 나온 쇠창살
    def bend(x, z): k = math.exp(-((z - 9.5) / 6.2) ** 2); s = (1 if x > 0 else -1); return s * 3.4 * k * math.exp(-((abs(x) - 1.6) / 4.2) ** 2) , -2.4 * k * math.exp(-(x / 5.5) ** 2) - .3 * math.sin(x * 2 + z * .5) * k
    bars4(p, 17.4, 25.0, 6, bend)
@prop(446)
def BrokenShackle(p):  # 27 끊어진 큰 족쇄(지름 7)와 쇠사슬
    n = 26; c = (96, 82, 76); R0, R1, h = 2.75, 3.35, 1.9; vs, fs = [], []
    for i in range(n + 1):
        a = math.radians(lerp(62, 410, i / n)); q = [(R0, 0), (R1, .1), (R1 + .06, h - .1), (R0, h)]; vs += [V(math.cos(a) * r + U(p, -.03, .03), math.sin(a) * r + U(p, -.03, .03), 1.6 + z + .16 * math.sin(a * 2) + (U(p, -.18, .1) if z > 1 else 0)) for r, z in q]
    for i in range(n): fs += [[i * 4 + k, (i + 1) * 4 + k, (i + 1) * 4 + (k + 1) % 4, i * 4 + (k + 1) % 4] for k in range(4)]
    fs += [[0, 1, 2, 3], [n * 4 + 3, n * 4 + 2, n * 4 + 1, n * 4]]; A, B, C = (vs[fs[1][j]] for j in range(3)); o = V(0, 0, 2.4); fs = fs if (B - A).cross(C - A).dot(A - o) > 0 else [f[::-1] for f in fs]; p.raw("Iron", vs, fs, [c] * len(fs))
    for a, w in ((56, 1.0), (72, 1.0)): M = rz(a) @ at(3.35, 0, 2.55); p.chunk((1.7, .62, 2.5), M, cuts=4, depth=(.02, .1), bevel=.12, jit=.04, base=False, col=FE_L, mat="Iron")
    for a in (200, 330): M = rz(a) @ at(3.55, 0, 2.5); p.chunk((.9, 1.3, 2.3), M, cuts=4, depth=(.02, .1), bevel=.14, jit=.04, base=False, col=FE_L, mat="Iron")
    chain(p, [V(-3.7, -1.35, 2.3), V(-4.6, -2.0, 1.2), V(-4.9, -3.0, .4), V(-4.4, -4.2, .3)], 1.7, 1.1, .25, c); chain(p, [V(3.4, -2.0, 2.4), V(4.6, -2.6, 1.6), V(5.2, -3.6, .7), V(4.4, -5.0, .3), V(2.4, -5.7, .28), V(.6, -5.4, .28)], 1.7, 1.1, .25, c)
    p.tube([V(-.6, -5.9, .3), V(-.2, -5.4, .3), V(-.5, -4.8, .32), V(-1.2, -4.8, .3), V(-1.6, -5.2, .28)], .25, sides=6, col=c, mat="Iron", smooth=True)
@prop(447)
def BigBones(p):  # 28 큰 뼈 더미(폭 15)
    B_ = [((-3.4, -.6, 7.6), (1.0, -2.2, .4), .95), ((2.6, -.4, 8.6), (-.6, -2.0, .5), .98), ((6.4, -2.4, .7), (2.0, .6, 5.0), .82), ((-5.8, 1.0, 1.0), (.6, 1.6, 2.4), .85), ((5.4, 1.8, 2.8), (-2.6, .8, 1.4), .8), ((-2.6, -.4, 1.4), (3.4, 1.6, 3.2), .8), ((-1.6, -3.6, .6), (3.8, -4.4, .6), .72), ((-6.4, -.6, .8), (-1.6, 1.8, 2.6), .7), ((0, 2.4, .8), (6.6, .4, 1.0), .75)]
    for i, (a, b, r) in enumerate(B_): bone4(p, a, b, r, snap=i == 2)
    for q, r in (([V(-2.2, 1.0, 1.2), V(-2.9, .6, 3.4), V(-2.0, .5, 5.0), V(-.6, .7, 5.6)], .42), ([V(5.6, .8, 1.2), V(6.6, .6, 3.2), V(6.3, .5, 5.2), V(5.6, .5, 6.4)], .40), ([V(1.0, .2, 1.6), V(1.9, -.4, 3.0), V(3.2, -.6, 3.6)], .36)): Q, R_ = resample(q, [r, r * .95, r * .8, r * .2][:len(q)] if len(q) == 4 else [r, r * .9, r * .3], .7); p.tube(Q, R_, sides=7, col=BN, mat="Bone", smooth=True)
    stamp(p, "beast", _beast(), at(-4.9, -2.6, 1.35) @ rz(-28) @ rx(10) @ Matrix.Scale(1.62, 4)); stamp(p, "beast", _beast(), at(3.3, -1.5, 4.1) @ rz(24) @ rx(4) @ ry(-10) @ Matrix.Scale(1.62, 4)); [p.stone(r, at(x, y, .1), flat=.35, col=BN, mat="Bone", cuts=6) for r, x, y in ((.5, -2.6, -4.4), (.35, .4, -3.6), (.3, 3.6, -5.6))]


def flutes(p, r0, r1, z0, z1, n=20, col=PALE4, seg=8, dep=.085):  # 세로 홈이 팬 기둥 몸
    m = n * 4; vs, fs = [], []; o = U(p, 0, 9)
    for i in range(seg + 1):
        t = i / seg; r = lerp(r0, r1, t ** 1.25)
        for j in range(m): a = TAU * j / m; k = (1, 1 - dep * .8, 1 - dep * 1.05, 1 - dep * .8)[j % 4]; vs.append(V(math.cos(a) * r * k, math.sin(a) * r * k, lerp(z0, z1, t)))
    for i in range(seg): fs += [[i * m + j, i * m + (j + 1) % m, (i + 1) * m + (j + 1) % m, (i + 1) * m + j] for j in range(m)]
    p.raw("Rock", vs, fs, [col] * len(fs), True); "pc" in p.__dict__ and p.pc[-1].update(kind="clay")
@prop(448)
def PaleColumn(p):  # 29 하얀 돌기둥(지름 5.4, 높이 48)
    blk(p, 0, 0, -.4, 8.6, 8.6, 2.3, col=PALE4, cuts=6, bev=.10); p.lathe([(4.1, 1.8), (4.25, 2.3), (4.1, 2.9), (3.45, 3.1), (3.35, 3.5), (3.7, 3.9), (3.6, 4.3), (3.1, 4.5)], n=28, col=PALE4, smooth=True); flutes(p, 3.05, 2.55, 4.4, 43.2)
    p.lathe([(2.6, 43.0), (2.85, 43.3), (2.85, 43.8), (2.6, 44.0), (2.65, 44.5), (3.3, 45.3), (3.75, 45.9), (3.8, 46.2)], n=28, col=PALE4, smooth=True); blk(p, 0, 0, 46.1, 8.2, 8.2, 2.0, col=PALE4, cuts=7, bev=.12)


def wing4(X, Z, cx, cz, s, k):  # 펼친 날개 하나(왼쪽 = s -1). 어깨 = (cx, cz), 크기 k → 높이
    x, z = (X - cx) * s / k, (Z - cz) / k; H = np.zeros(X.shape); bone_ = bez((0, 0), (.9, 2.4), (3.2, 3.5), (6.4, 4.4), n=14)
    for lay, (n, L0, L1, w, a0, a1, h) in enumerate(((10, 3.6, 5.4, .50, -58, 14, .34), (9, 2.4, 3.6, .46, -56, 8, .52), (8, 1.3, 2.2, .42, -52, 2, .70))):
        for i in range(n):
            t = i / (n - 1); q = bone_[min(14, int(1 + t * 13))]; L = L0 + (L1 - L0) * math.sin(math.pi * (.18 + .62 * t)); a = math.radians(a0 + (a1 - a0) * t ** .9); d = (math.cos(a), math.sin(a)); m = (q[0] + d[0] * L * .55 - d[1] * .10 * L, q[1] + d[1] * L * .55 + d[0] * .05 * L); e = (q[0] + d[0] * L, q[1] + d[1] * L + .10 * L * t); dd = -seg2(x, z, [q, m, e], [w * .75, w, w * .30]); ridge = np.exp(-(np.abs(seg2(x, z, [q, m, e], 0)) / .07) ** 2) * .05; f = sst(0, .20, dd) * (h - .045 * (n - i) / n * 2) + ridge * (dd > 0); H = np.where(dd > 0, np.maximum(H * (1 if lay == 0 else .999), f), H)
    dd = -seg2(x, z, bone_, [.55] + [.48] * 9 + [.40, .34, .28, .22, .14]); return np.maximum(H, sst(0, .34, dd) * .86) * 1.0
def cloud4(X, Z, cx, cz, s, k, flip=1):  # 소용돌이 구름
    x, z = (X - cx) * flip / k, (Z - cz) / k; H = np.zeros(X.shape)
    for a, b, r in ((-2.6, .1, .75), (-1.5, .55, 1.0), (0, .9, 1.25), (1.5, .55, .95), (2.7, .1, .7), (-.8, -.1, .9), (.9, -.1, .9)): d = r - np.hypot(x - a, (z - b) * 1.05); H = np.maximum(H, sst(0, .45, d) * .52 * (.7 + .3 * r))
    H = np.where(z < -.55, 0, H) * sst(-.62, -.40, z)
    for a, b, r, t0 in ((0.05, .85, .85, 200), (-1.65, .5, .62, 20), (1.7, .5, .60, 160)):
        sp = [(a + math.cos(math.radians(t0 + q)) * r * (1 - q / 640), b + math.sin(math.radians(t0 + q)) * r * (1 - q / 640)) for q in range(0, 560, 28)]; g = -seg2(x, z, sp, .075); H = H - sst(-.05, .06, g) * .26 * (H > .05)
    for w in ((-3.6, -.35, -1.0, -.30), (.6, -.42, 3.8, -.36)): d = -seg2(x, z, [(w[0], w[1]), ((w[0] + w[2]) / 2, w[1] - .10), (w[2], w[3])], [.05, .22, .05]); H = np.maximum(H, sst(0, .16, d) * .24)
    return np.maximum(H, 0)
@prop(449, False)
def WingPanel(p):  # 30 구름과 날개를 새긴 돌판(폭 28, 높이 13, 두께 2.4). 뒤 = y 0
    def f(X, Z):
        z = Z; H = 1.35 + np.where((z < 1.5) | (z > 11.3), .85, 0) - .85 * (sst(1.5, 1.9, z) * 0) ; e = np.minimum.reduce([X + 14, 14 - X, z, 13 - z]); g = np.maximum(np.maximum(wing4(X, z, -1.9, 4.9, -1, 1.28), wing4(X, z, 1.9, 4.9, 1, 1.28)), np.maximum.reduce([cloud4(X, z, -9.6, 3.1, 1, 1.05), cloud4(X, z, 9.4, 3.0, 1, 1.15, -1), cloud4(X, z, .4, 9.2, 1, .95)])); H = H + g * .95 * ((z > 1.7) & (z < 11.1))
        chip = .5 + .5 * np.sin(X * 1.9 + 1) * np.sin(X * .7 + z); H = H - np.where((z < 1.5) | (z > 11.3), .5 * sst(.75, .95, chip), 0); return H * sst(0, .30, e)
    relief(p, 28, 13, f, .13, 6200, PALE4); [p.decal(q, [.05, .14, .04], col=(120, 114, 98), mat="Dark", off=.03) for q in ([(-10.6, 13), (-10.2, 11.0), (-11.0, 9.0)], [(3.2, 1.6), (2.2, 3.4), (2.9, 5.2)], [(11.6, 1.2), (10.9, 0)], [(-4.6, 0), (-4.1, 1.5)])]
@prop(450, False)
def WingWall(p):  # 자리 5 벽에 바로 새긴 큰 날개와 구름(폭 46, 높이 22). 벽 = y 0
    def f(X, Z): return 1.5 * np.maximum(np.maximum(wing4(X, Z, -2.6, 7.6, -1, 2.35), wing4(X, Z, 2.6, 7.6, 1, 2.35)) * 1.15, np.maximum.reduce([cloud4(X, Z, -14.5, 3.0, 1, 2.0), cloud4(X, Z, 14.5, 3.0, 1, 2.0, -1), cloud4(X, Z, .5, 18.2, 1, 1.7)]))
    relief(p, 46, 23, f, .22, 6800, PALE4, cut=.05)


LOOK4.update({
    "ShieldSpear": dict(no=19, rust=.15), "Backpack": dict(no=20), "CampPot": dict(no=21, rust=.05), "TallyStone": dict(no=23), "TornBanner": dict(no=24, moss=.04),
    "SteleDais": dict(no=25, moss=.09), "FifthStele": dict(no=25, moss=.05, drop=("Glow",) if os.environ.get("CMP") else ()), "GateArch": dict(no=26, moss=.12), "GateBars": dict(no=27, see=26, rust=1.1, far=(60, 90, 1)), "GateBent": dict(no=27, see=26, rust=1.1, far=(60, 90, 1)), "BrokenShackle": dict(no=27, rust=.55), "BigBones": dict(no=28), "PaleColumn": dict(no=29, moss=.04, far=(18, 40, .55), stain=.25), "WingPanel": dict(no=30, moss=.05, stain=.25), "WingWall": dict(no=30, size=1024, stain=.2),
})
# ── 여기까지 2 ──


# ════════ 31~36 더위 ════════
FIRE4 = (255, 132, 40)
def heat_hook(z1, k=1.0, cool=(.92, .98, 1.10)):  # 밑이 벌겋게 달아오름
    def f(e, c): z = e["P"][:, 2]; n = _pb.fbm(e["P"], .35, 3, 5); t = np.clip(1 - z / z1 + .35 * n, 0, 1) ** 1.5 * k; lu = (c @ _F([.3, .59, .11]))[:, None]; hot = np.stack([.13 + lu[:, 0] * 1.75, .015 + lu[:, 0] * .56, .02 + lu[:, 0] * .42], 1); hot = hot + (_pb.ss(.55, 1.25, t) * _pb.ss(-.05, .35, n))[:, None] * _F([.34, .10, .02]); return _pb.mx(c * _F(cool), hot, np.clip(t * .95, 0, .9))
    return f
@prop(461)
def FireGrate(p):  # 31 불 뿜는 바닥 창살(10 x 10, 높이 .6). 불자리 = 가운데
    c = (96, 80, 74)
    for a in range(4): M = rz(90 * a); p.chunk((10.4, .95, .62), M @ at(0, -4.75, .28), cuts=3, depth=(.01, .05), bevel=.14, jit=.03, base=False, col=c, mat="Iron"); [rivet(p, x, -4.75, .60, .17, M, d=(0, 0, 1)) for x in (-4.6, 0)]
    for i in range(5): x = -3.2 + i * 1.6 + U(p, -.12, .12); p.chunk((.55, 8.8, .26), at(x, 0, .42) @ rz(U(p, -2, 2)), cuts=2, depth=(.01, .05), bevel=.14, jit=.05, base=False, col=c, mat="Iron"); p.chunk((8.8, .55, .24), at(0, x, .24) @ rz(U(p, -2, 2)), cuts=2, depth=(.01, .05), bevel=.14, jit=.05, base=False, col=tint(c, .9), mat="Iron")
    p.raw("Glow", [V(-4.4, -4.4, .06), V(4.4, -4.4, .06), V(4.4, 4.4, .06), V(-4.4, 4.4, .06)], [[0, 1, 2, 3]], [FIRE4])
@prop(462)
def HotPillar(p):  # 32 달아오른 기둥(높이 15)
    blk(p, 0, 0, -.4, 7.4, 7.4, 3.6, cuts=9, bev=.12, dep=(.02, .1)); blk(p, 0, 0, 3.0, 5.9, 5.9, 8.8, cuts=9, bev=.08, dep=(.01, .07)); blk(p, 0, 0, 11.6, 7.4, 7.4, 3.4, cuts=9, bev=.14, dep=(.02, .1))
    for a in (0, 90, 180, 270):
        for q in ([(-2.4, 6.4), (-1.2, 5.6), (0, 6.2), (1.1, 5.4), (2.5, 6.0)], [(.1, 6.1), (-.3, 4.6), (.5, 3.3)], [(-2.6, 2.4), (-1.6, 1.3), (-2.0, .1)], [(1.8, 2.7), (2.4, 1.2)]): R_ = rz(a).to_3x3(); d0 = len(p.d.get("Dark", dict(v=[]))["v"]); p.decal([(x * (1 if a % 180 else -1), z) for x, z in q], [.05] + [.16] * (len(q) - 2) + [.05], dirn=R_ @ V(0, 1, 0), src=tuple(R_ @ V(0, -30, 0)), col=(255, 120, 50), mat="Chalk", off=.03) if a in (0, 180) else None
@prop(463)
def LavaSlab(p):  # 33 금 간 바닥(14 x 12, 높이 .9): 판돌 사이로 불빛
    for a, q in cells(p, [(-7, -6), (7, -6), (7, 6), (-7, 6)], 9, .62, .72): prism(p, [(v.x, v.y) for v in q], -.4, .72 + U(p, -.12, .12), .16, tint(STONE, U(p, .86, 1.08)), tilt=.03)
    p.raw("Glow", [V(-6.4, -5.4, .22), V(6.4, -5.4, .22), V(6.4, 5.4, .22), V(-6.4, 5.4, .22)], [[0, 1, 2, 3]], [FIRE4])
@prop(464)
def LavaCrack(p):  # 자리 7 바닥을 가르는 불의 금(길이 36 = X)
    P = [(-18, .4), (-14.5, -1.0), (-11, .9), (-7.4, -.2), (-4.4, 1.7), (-.6, .3), (2.6, -1.4), (6.4, .2), (9.2, -.9), (13, 1.1), (18, .1)]; W_ = [.03, .32, .50, .42, .62, .70, .55, .62, .40, .34, .03]; B_ = [([(-4.4, 1.7), (-5.2, 4.4), (-3.4, 6.6), (-4.2, 9)], [.4, .3, .2, .03]), ([(2.6, -1.4), (3.8, -4.2), (2.4, -6.4)], [.4, .24, .03]), ([(9.2, -.9), (11.2, -3.6), (14, -4.4)], [.3, .2, .03]), ([(-11, .9), (-12.2, 3.6)], [.3, .03])]
    for q, w in [(P, W_)] + B_: T3 = Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1))); ribbon(p, q, [a * .9 for a in w], 0, 1.0, M=at(0, 0, .10) @ rx(-90), col=FIRE4)
    for q, w in [(P, W_)] + B_:
        for (a, b), (c, d), wa, wb in zip(q, q[1:], w, w[1:]):
            L_ = math.hypot(c - a, d - b); m = max(1, int(L_ / 1.9)); dx, dy = (c - a) / L_, (d - b) / L_
            for k in range(m):
                t = (k + .5) / m; x, y, hw = a + (c - a) * t, b + (d - b) * t, wa + (wb - wa) * t
                for sd in (-1, 1):
                    if p.R.random() < .22: continue
                    l, g = L_ / m * U(p, .7, 1.05), U(p, .55, 1.25); p.chunk((l, g, .34), at(x - dy * sd * (hw + g / 2), y + dx * sd * (hw + g / 2), .10) @ rz(math.degrees(math.atan2(dy, dx)) + U(p, -9, 9)) @ rx(-sd * U(p, 4, 15)), cuts=5, depth=(.04, .2), bevel=.16, jit=.12, rough=0, base=False, col=tint(STONE, U(p, .8, 1.05)))
@prop(465)
def FireVent(p):  # 34 불 뿜는 벽 구멍(폭 11, 높이 11). 뒤 = y 0, 불자리 = (0, -4.0, 5.4)
    hole = lambda x, z: abs(x) < 2.0 and abs(z - 5.4) < 1.6
    for x, z, w, h in ((-3.3, -.2, 4.6, 3.9), (1.9, -.2, 5.6, 3.7), (-3.9, 3.8, 3.2, 3.6), (3.9, 3.6, 3.2, 3.8), (-2.7, 7.4, 5.4, 3.7), (2.8, 7.3, 5.2, 3.8)): blk(p, x, -1.6, z, w, 3.4, h * .98, cuts=7, bev=.14, dep=(.02, .1))
    blk(p, 0, -.6, 3.4, 4.8, 1.0, 4.4, cuts=1, ro=0); c = (86, 80, 82)
    for a in range(4): p.chunk((5.6, 1.1, 1.05), at(0, -3.35, 5.4) @ ry(90 * a) @ at(0, 0, -2.25), cuts=4, depth=(.01, .07), bevel=.14, jit=.04, base=False, col=c, mat="Iron")
    [rivet(p, x, -3.95, z, .2) for x, z in ((-2.3, 3.15), (2.3, 3.15), (-2.3, 7.65), (2.3, 7.65))]; p.raw("Glow", [V(-1.8, -1.5, 3.6), V(1.8, -1.5, 3.6), V(1.8, -1.5, 7.2), V(-1.8, -1.5, 7.2)], [[0, 1, 2, 3]], [FIRE4])
@prop(466)
def EmberHeap(p):  # 35 잿더미(지름 11)
    p.ground_patch(5.4, 2.1, col=(74, 72, 74), n=22, rings=5, mat="Rock"); hz = lambda r: 2.25 * (1 - min(1, r / 5.2) ** 1.6)
    for i in range(128):
        a, r = U(p, 0, TAU), 5.1 * p.R.random() ** .58; s_ = U(p, .32, .72) * (1.15 - r / 10); hot = p.R.random() < .36 and r < 4.3; M = at(math.cos(a) * r, math.sin(a) * r, hz(r) + .05) @ rz(U(p, 0, 360)) @ rx(U(p, -35, 35)) @ ry(U(p, -35, 35)); p.chunk((s_ * 2.0, s_ * 1.2, s_ * (.62 if hot else .95)), M, cuts=2, depth=(.05, .2), bevel=0, jit=.12, rough=0, base=False, col=(255, 92, 30) if hot else tint((62, 60, 62), U(p, .6, 1.7)), mat="Glow" if hot else "Rock")
    [p.stone(r, at(math.cos(a) * d, math.sin(a) * d, r * .3), flat=.6, col=(76, 74, 76), cuts=5, bevel=0) for r, a, d in [(U(p, .12, .3), U(p, 0, TAU), U(p, 4.8, 6.6)) for _ in range(16)]]
@prop(467)
def MeltedCandle(p):  # 36 녹아 휜 촛대(높이 11)
    c = (92, 72, 62); pts = [V(0, 0, 1.6), V(.05, 0, 3.0), V(-.18, .05, 4.6), V(.15, 0, 5.8), V(.55, 0, 7.4), V(.85, .02, 8.9)]; Q, R_ = resample(pts, [.36, .33, .30, .36, .32, .30], .5); p.tube(Q, [r * (1 + .10 * math.sin(i * 1.7)) for i, r in enumerate(R_)], sides=9, col=c, mat="Iron", smooth=True)
    for z in (5.4, 5.75, 6.05): p.lathe([(.36, z - .10), (.47, z), (.36, z + .10)], at((z - 5.8) * .22 + .15, 0, 0), n=10, col=c, mat="Iron", smooth=True)
    for a in (-80, 40, 165): d = DIR(math.radians(a)); q, r = resample([d * .15 + V(0, 0, 1.9), d * .9 + V(0, 0, 1.55), d * 1.7 + V(0, 0, .75), d * 2.2 + V(0, 0, .16), d * 2.75 + V(0, 0, .22)], [.32, .30, .26, .26, .20], .4); p.tube(q, r, sides=7, col=c, mat="Iron", smooth=True)
    p.lathe([(.3, 8.7), (.95, 8.95), (1.25, 9.05), (1.28, 9.25), (.9, 9.2), (0.001, 9.15)], at(.87, 0, 0) @ ry(5), n=16, col=c, mat="Iron", smooth=True); wx = (214, 188, 146)
    sculpt(p, [([V(.9, 0, 9.2), V(.88, 0, 10.1), V(.95, 0, 10.75)], [.62, .55, .42], wx), ([V(1.35, -.2, 10.3), V(1.75, -.25, 9.35), V(1.85, -.25, 8.7), V(1.82, -.25, 8.2)], [.18, .20, .16, .13], wx), ([V(.5, -.4, 10.2), V(.15, -.75, 9.4), V(.05, -.85, 8.8)], [.18, .18, .11], wx), ([V(1.1, -.45, 10.2), V(1.2, -.85, 9.3), V(1.2, -1.0, 8.5)], [.16, .17, .10], wx)], h=.09, k=.16, tris=800, mat="Wax", col=wx, ridge=0, zcut=None, kind="clay"); p.tube([V(.95, 0, 10.7), V(.98, 0, 11.1), V(.80, 0, 11.35)], .05, sides=4, col=DARK, mat="Dark")


# ════════ 37~42 추위 ════════
def ice4(t):  # 얼음: 속으로 스미는 푸른 그늘 · 세로 결 · 가장자리와 위쪽의 하얀 서리
    q = t.p + t.r[:, None] * 23; st = _pb.fbm(np.stack([q[:, 0] * 1.1, q[:, 1] * 1.1, q[:, 2] * .20], 1), 1, 3, 1); cl = _pb.fbm(q, .28, 2, 2); a, b, i, v = _pb.worley(q + .5 * cl[:, None], .40, 1, 3); cr = (1 - _pb.ss(.0, .035, b - a)) * _pb.ss(.05, .30, _pb.fbm(q, .25, 2, 4)); fr = _pb.ss(.16, .50, _pb.fbm(q, .8, 4, 5) + .30 * t.n[:, 2]); c = t.c * (1 + .20 * st + .16 * cl)[:, None]; c = _pb.mx(c, c * _F([.74, .91, 1.0]), _pb.ss(-.05, .5, -cl - .4 * st)); return _pb.mx(c, _F([.95, .985, 1.0]) + 0 * c, np.clip(fr * .55 + cr * .30, 0, .85)), .04 * st + .03 * fr - .02 * cr
def snow4(t): q = t.p; f = _pb.fbm(q, 1.0, 3, 1); g = _pb.fbm(q, 5, 2, 2); s_ = _pb.ss(-.2, .7, t.n[:, 2]); return _pb.mx(t.c * _F([.66, .76, .92]), t.c, np.clip(s_ + .25 * f, 0, 1)) * (1 + .05 * g)[:, None], .06 * f + .012 * g
_pb.PAINT.update(Ice=ice4, Snow=snow4); MATS.update(Ice=.2, Snow=1, Pic=1)
def icefix(e, c):  # 얼음과 눈: 그늘진 정도만 남기고 색을 다시 입힘(가는 고드름이 까맣게 죽지 않게)
    for m_, a, b in (("Ice", (.40, .62, .72), (.90, .985, 1.0)), ("Snow", (.62, .74, .88), (1.0, 1.0, 1.0))):
        i = np.nonzero(e["m"] == m_)[0]
        if len(i): lu = c[i] @ _F([.3, .59, .11]); lo, hi = np.percentile(lu, (6, 92)); t = np.clip((lu - lo) / max(.03, hi - lo), 0, 1) ** .8; c[i] = _pb.mx(np.broadcast_to(_F(a), (len(i), 3)), np.broadcast_to(_F(b), (len(i), 3)), t.astype(np.float32)) * .97
    return c
def frost_hook(k=1.0, ztop=None, low=None):  # 돌·쇠에 서리가 낌: 위를 보는 면 · 가장자리 · 밑동
    def f(e, c): P, N = e["P"], e["N"]; n = _pb.fbm(P, .6, 4, 7) + .4 * _pb.fbm(P, 2.6, 3, 8); u = .55 * N[:, 2] + n + (0 if low is None else 1.1 * np.clip(1 - P[:, 2] / low, 0, 1)) - .30; m = _pb.ss(.0, .5, u) * k * ~np.isin(e["m"], ("Ice", "Snow")); lu = (c @ _F([.3, .59, .11]))[:, None]; return icefix(e, _pb.mx(c * _F([.88, .98, 1.08]), _F([.62, .74, .82]) * (.75 + .9 * lu), np.clip(m, 0, .85)))
    return f
def shard(p, b, t, r, n=6, col=ICE, bulge=.28, seg=4):  # 뾰족한 얼음 기둥 b → t
    b, t = Vector(b), Vector(t); d = t - b; A = frames([b, b + d * .5, t]); u, w = A[0]; vs, fs = [], []; o = U(p, 0, 6); ks = [U(p, .78, 1.18) for _ in range(n)]; bn = (u * U(p, -1, 1) + w * U(p, -1, 1)) * d.length * .035
    for i in range(seg): s_ = i / seg; rr = r * (1 - s_) ** .85 * (1 + bulge * math.sin(math.pi * min(1, s_ * 1.6)) * .6); vs += [b + d * s_ + bn * math.sin(math.pi * s_) + (u * math.cos(o + TAU * j / n) + w * math.sin(o + TAU * j / n)) * rr * ks[j] for j in range(n)]
    vs.append(t)
    for i in range(seg - 1): fs += [[i * n + j, i * n + (j + 1) % n, (i + 1) * n + (j + 1) % n, (i + 1) * n + j] for j in range(n)]
    fs += [[(seg - 1) * n + j, (seg - 1) * n + (j + 1) % n, seg * n] for j in range(n)]; A_, B_, C_ = (vs[fs[0][j]] for j in range(3)); fs = fs if (B_ - A_).cross(C_ - A_).dot(A_ - b) > 0 else [f[::-1] for f in fs]; p.raw("Ice", vs, fs, [tint(col, U(p, .86, 1.08))] * len(fs)); "pc" in p.__dict__ and p.pc[-1].update(kind="clay")
def spikes4(p, n, R0, H, x=0, y=0): [shard(p, (x + math.cos(a) * r, y + math.sin(a) * r, -.3), (x + math.cos(a) * (r + h * U(p, .15, .55)), y + math.sin(a) * (r + h * U(p, .15, .55)), h), h * U(p, .10, .15) + .16) for a, r, h in [(TAU * i / n + U(p, -.3, .3), R0 * U(p, .25, 1), H * U(p, .30, .72)) for i in range(n)]]
@prop(471)
def IceSpikes(p):  # 37 바닥돌을 뚫고 솟은 얼음 가시(11 x 11, 높이 10)
    for a, q in cells(p, [(-5.6, -5.6), (5.6, -5.6), (5.6, 5.6), (-5.6, 5.6)], 6, .14): prism(p, [(v.x, v.y) for v in q], -.5, .62 + U(p, -.1, .1), .16, tint(STONE, U(p, .88, 1.08)), tilt=.03)
    shard(p, (.4, .3, .2), (1.5, .4, 10.2), 1.05); shard(p, (-1.3, .5, .2), (-4.6, .9, 7.4), .85); shard(p, (1.9, -.2, .2), (4.7, -.5, 6.2), .78); shard(p, (-.5, -.4, .2), (-1.1, -.5, 7.6), .74); spikes4(p, 13, 3.2, 5.6); p.ground_patch(4.2, .9, col=(222, 234, 242), n=18, rings=3, mat="Snow", m=at(0, 0, .2))
@prop(472)
def IceSpikesB(p):  # 37 바닥 없는 것(솟아오르는 공격 · 벽 밑)
    shard(p, (.1, .1, -.4), (.7, .3, 8.6), .95); shard(p, (-.9, .1, -.4), (-3.4, .2, 5.8), .72); shard(p, (.9, -.3, -.4), (3.4, -.9, 4.9), .68); spikes4(p, 9, 2.4, 4.8)
FIG = [((0, 0, 7.55), (0, 0, 7.75), .78), ((0, 0, 6.4), (0, .05, 4.6), 1.05), ((0, .75, 6.2), (0, .8, 4.9), .75), ((-1.05, 0, 6.35), (-1.72, -.05, 4.95), .54), ((-1.72, -.05, 4.95), (-1.95, -.1, 3.45), .50), ((1.05, 0, 6.35), (1.70, 0, 4.9), .54), ((1.70, 0, 4.9), (1.85, -.05, 3.4), .50), ((-.45, 0, 4.4), (-.95, -.25, 2.6), .56), ((-.95, -.25, 2.6), (-1.15, .1, .95), .46), ((.45, 0, 4.4), (.85, .1, 2.6), .56), ((.85, .1, 2.6), (.95, .35, .95), .46), ((-1.15, -.1, .75), (-1.25, -.75, .65), .36), ((.95, .1, .75), (1.0, -.45, .65), .36), ((0, 0, 5.2), (0, 0, 4.2), .98)]
def figure_hook(e, c):  # 얼음 속에 비치는 사람 그림자
    c = icefix(e, c)
    P, N = e["P"], e["N"]; dk = np.zeros(len(P), np.float32); ic = np.nonzero((e["m"] == "Ice") & (np.abs(N[:, 2]) < .6))[0]; B = P[ic]; w = _F([.10, 0, .07]) * _pb.fbm(B, .9, 2, 9)[:, None]
    for i, s_ in enumerate((.8, 1.4, 2.0, 2.7, 3.4)):
        q = B - N[ic] * s_ + w; d = np.full(len(q), 9, np.float32)
        for a, b, r in FIG: a, b = _F(a), _F(b); ab = b - a; t = np.clip(((q - a) @ ab) / max(1e-6, ab @ ab), 0, 1); d = np.minimum(d, np.linalg.norm(q - a - t[:, None] * ab, axis=1) - r)
        dk[ic] = np.maximum(dk[ic], _pb.ss(.20, -.22, d) * (1 - s_ * .09))
    n = _pb.fbm(P, 1.4, 3, 11); return _pb.mx(c, c * _F([.20, .28, .33]) + _F([.02, .035, .045]), np.clip(dk * (.95 + .30 * n), 0, .90))
@prop(473)
def FrozenMan(p):  # 38 얼음에 갇힌 탐험가(폭 8, 높이 11.6)
    p.chunk((8.0, 6.6, 11.8), at(0, 0, 5.6), cuts=13, depth=(.01, .06), bevel=.09, rough=.14, jit=.03, taper=.97, base=False, col=(158, 200, 216), mat="Ice"); [p.chunk((U(p, 1.2, 2.4), U(p, 1, 1.8), U(p, .7, 1.5)), at(x, y, .3) @ rz(U(p, 0, 90)), cuts=8, depth=(.05, .2), bevel=.1, base=False, col=ICE, mat="Ice") for x, y in ((-4.2, -2.6), (3.9, -3.0), (4.4, 1.6))]; p.ground_patch(5.6, .5, col=(224, 236, 244), n=20, rings=3, mat="Snow")
def icicles(p, x0, x1, y, z, n, L=(1.2, 4.6), r=.30, dy=.3): [shard(p, (x, y + U(p, -dy, dy), z + .3), (x + U(p, -.1, .1), y + U(p, -dy, dy), z - l), r * (.55 + .6 * l / L[1]), 6, tint(ICE, U(p, .95, 1.08)), 0, 4) for x, l in [(lerp(x0, x1, (i + U(p, .15, .85)) / n), lerp(L[0], L[1], p.R.random() ** 1.9)) for i in range(n)]]
def snowcap(p, x0, x1, y0, y1, z, h=.7, n=9):  # 위에 소복이 얹혀 가장자리로 흘러내린 눈
    w, d, cx, cy = (x1 - x0) / 2, (y1 - y0) / 2, (x0 + x1) / 2, (y0 + y1) / 2; S = [(0, at(cx + U(p, -.72, .72) * w, cy + U(p, -.62, .62) * d, z + U(p, -.05, .15) * h) @ rz(U(p, -20, 20)), (w * U(p, .30, .48), d * U(p, .42, .72), h * U(p, .45, .95)), 0, 0, min(w, d) * .22) for _ in range(n)]
    S += [(0, at(cx + U(p, -.85, .85) * w, y0 + U(p, -.02, .10) * d, z - U(p, .1, .8) * h), (U(p, .10, .2) * w, d * .16, h * U(p, .5, 1.2)), 0, 0, .15) for _ in range(4)]; sculpt(p, (), S, h=max(.11, min(w, d) * .15), k=.3, tris=300, mat="Snow", col=SNOW, bump=.05, bf=.9, zcut=None)
@prop(474, False)
def IcicleBeam(p):  # 39 고드름이 달린 들보(길이 14). 윗면 = z 0
    p.chunk((14, 5.0, 3.6), at(0, 0, -1.8), cuts=8, depth=(.01, .07), bevel=.08, rough=.2, jit=.02, base=False, col=STONE); [p.chunk((14.3, 5.9, h), at(0, 0, z), cuts=6, depth=(.01, .06), bevel=.16, rough=.14, jit=.03, base=False, col=tint(STONE, 1.04)) for h, z in ((1.1, -.55), (1.0, -4.0))]; icicles(p, -6.6, 6.6, -2.5, -4.4, 20, (.8, 5.6), .34); icicles(p, -6.6, 6.6, 2.4, -4.4, 12, (.8, 4.0), .32); icicles(p, -6.5, 6.5, 0, -4.4, 9, (.6, 2.6), .30, 1.2)
    [snowcap(p, x, x + w, -2.7, 1.6, -.1, .5) for x, w in ((-6.6, 4.4), (.6, 3.4))]
@prop(475, False)
def Icicles(p): icicles(p, -7, 7, 0, 0, 26, (1.0, 7.0), .40, 1.3)  # 천장 들보 밑에 다는 고드름 한 줄(길이 14). 매다는 데 = z 0
def _pillar(p): p.R.seed(414); CornerPillar(p)
@prop(476)
def PillarFrost(p):  # 40 얼어붙은 기둥(모서리 기둥과 같은 크기, 높이 48)
    _pillar(p); p.R.seed(5)
    for a in range(4):
        M = rz(90 * a); [shard(p, M @ V(x, -6.2 + U(p, -.2, .4), 45.2), M @ V(x, -6.2 + U(p, -.2, .4), 44.6 - l), .40 + l * .05) for x, l in [(lerp(-6, 6, (i + .5) / 8) + U(p, -.3, .3), lerp(1.0, 7.5, p.R.random() ** 1.6)) for i in range(8)]]
        for x, w, z, h in ((U(p, -3, -1.6), 3.0, 5.4, U(p, 7, 11)), (U(p, 1.4, 3), 2.6, U(p, 8, 14), U(p, 8, 12)), (U(p, -2, 2), 2.4, U(p, 24, 30), U(p, 6, 10))): sculpt(p, [([M @ V(x + dx, -4.25, z + h * U(p, .75, 1.05)), M @ V(x + dx + U(p, -.3, .3), -4.42, z + h * .5), M @ V(x + dx + U(p, -.3, .3), -4.5, z + h * .15), M @ V(x + dx + U(p, -.2, .2), -4.55, z - U(p, .4, 2.6))], [U(p, .5, .8), U(p, .7, 1.1), U(p, .5, .7), .10], ICE) for dx in (-w * .42, 0, w * .42)], h=.26, k=.45, tris=330, mat="Ice", col=ICE, ridge=0, kind="clay", zcut=None)
        [shard(p, M @ V(x, -6.4, -.3), M @ V(x * 1.12, -7.8 - U(p, 0, 1), h), .5 + h * .06) for x, h in ((-4.6, U(p, 2.4, 5)), (-1.4, U(p, 1.6, 3.0)), (3.8, U(p, 2.4, 5.4)))]; p.ground_patch(1, .9, col=SNOW, n=16, rings=3, mat="Snow", m=M @ at(0, -6.9, -.1) @ Matrix.Diagonal((7.2, 2.6, 1, 1)))
        p.ground_patch(1, .7, col=SNOW, n=12, rings=2, mat="Snow", m=M @ at(0, -5.75, 3.5) @ Matrix.Diagonal((5.6, .5, 1, 1)))
@prop(477)
def PillarHot(p): _pillar(p)  # 자리 7 밑동이 달아오른 모서리 기둥
@prop(478)
def SnowHeap(p):  # 41 눈 더미(폭 14)와 이끼 낀 돌
    blk(p, 3.0, 1.0, -.3, 4.6, 3.0, 7.0, M=at(0, 0, 0) @ rz(6), cuts=8, bev=.09, dep=(.02, .12)); blk(p, 5.0, .4, -.3, 2.2, 2.6, 4.6, cuts=7, bev=.1, dep=(.03, .14)); p.chunk((7.6, 2.6, 2.4), at(-2.6, -.8, 1.5) @ rz(-12) @ ry(-14), cuts=7, depth=(.02, .1), bevel=.09, rough=.2, base=False, col=STONE)
    sculpt(p, (), [(0, at(0, 0, -.7), (7.4, 4.0, 1.9), 0, 0, .3), (0, at(-1.4, .4, 1.5) @ ry(-14), (4.2, 1.5, 1.6), 0, 0, 1.0), (0, at(1.0, .9, 2.4), (1.3, 1.5, 2.3), 0, 0, .9), (0, at(5.6, -2.4, -.5), (3.0, 1.6, 1.0), 0, 0, .6), (0, at(-6.4, -1.6, -.4), (2.4, 1.6, .9), 0, 0, .6)], h=.24, k=.6, tris=1500, mat="Snow", col=SNOW, bump=.22, bf=.5, zcut=-.1); snowcap(p, .7, 5.0, -.4, 2.4, 6.6, .9); snowcap(p, 4.0, 6.2, -.8, 1.5, 4.2, .6); snowcap(p, 2.0, 3.4, -4.8, -3.8, -.05, .45)
def icedoor_hook(e, c):  # 얼음 너머로 비치는 문: 두 문짝의 틈과 테두리
    c = icefix(e, c)
    P, N = e["P"], e["N"]; x, z = P[:, 0], P[:, 2]; n = .18 * _pb.fbm(P, .5, 3, 21); L_ = lambda d, w: 1 - _pb.ss(w * .5, w, np.abs(d + n)); ln = np.maximum.reduce([L_(x, .20), L_(np.abs(x) - 1.55, .16) * (z < 21.6) * (z > 2), L_(np.abs(x) - 6.5, .16) * (z < 21.6) * (z > 2), L_(z - 21.8, .18) * (np.abs(x) < 6.6), L_(z - 2.0, .18) * (np.abs(x) < 6.6)]); in_ = _pb.ss(8.0, 6.4, np.abs(x)) * _pb.ss(23.6, 21.5, z) * (N[:, 1] < -.3) * (e["m"] == "Ice"); c = _pb.mx(c, c * _F([.50, .62, .66]), np.clip(in_ * (.62 + .5 * _pb.fbm(P, .3, 3, 22)), 0, .8)); c = _pb.mx(c, c * _F([.45, .55, .6]), ln * in_ * .7)
    a, b, i, v = _pb.worley(np.stack([x * 1.0, 0 * x, z * .7], 1).astype(np.float32) + .5 * n[:, None], .17, 1, 23); cr = (1 - _pb.ss(.004, .016, b - a)) * in_ * _pb.ss(-.1, .2, _pb.fbm(P, .22, 2, 24)); return _pb.mx(c, _F([.88, .96, 1.0]) + 0 * c, np.clip(cr * .6, 0, 1))
@prop(479)
def IceDoor(p):  # 42 문을 덮은 얼음(폭 17, 높이 25). 문 앞면 = y 0
    p.chunk((16.6, 1.5, 24.4), at(0, -.55, 12.0), cuts=8, depth=(.005, .04), bevel=.10, rough=.22, jit=.03, front=True, base=False, col=(160, 204, 218), mat="Ice")
    for s in (-1, 1): [p.chunk((U(p, 2.2, 3.6), 2.0, h), at(s * (7.9 + U(p, -.3, .5)), -1.0, z + h / 2) @ ry(U(p, -4, 4)), cuts=9, depth=(.03, .16), bevel=.1, rough=.15, base=False, col=ICE, mat="Ice") for z, h in ((-.3, 6.5), (6.0, 5.0), (12.6, 7.0), (19.2, 5.2))]
    p.chunk((18, 2.2, 2.6), at(0, -1.0, 24.4), cuts=9, depth=(.03, .14), bevel=.12, rough=.15, base=False, col=ICE, mat="Ice"); icicles(p, -8, 8, -1.6, 23.4, 15, (.8, 5.0), .36, .3); [shard(p, (x, -1.0, -.3), (x * 1.08, -2.6, h), .45 + h * .07) for x, h in ((-7.4, 4.4), (-5.2, 2.2), (4.8, 2.6), (7.2, 5.0), (6.2, 1.8))]
    p.ground_patch(1, 1.1, col=SNOW, n=18, rings=3, mat="Snow", m=at(0, -1.6, -.1) @ Matrix.Diagonal((9.4, 2.6, 1, 1)))


# ════════ 43~48 슬픔(옛집의 물건) ════════
OLD = (112, 98, 84)
def pic(img, x0, x1, z0, z1, axis=0):  # 그림판: 앞에서 본 자리 → 그림의 점
    I = np.asarray(img, np.float32) / 255; h_, w_ = I.shape[:2]
    def f(t): u = (t.p[:, axis] - x0) / (x1 - x0) * w_ - .5; v = (z1 - t.p[:, 2]) / (z1 - z0) * h_ - .5; c = cv2_.remap(I, u.astype(np.float32).reshape(-1, 1), v.astype(np.float32).reshape(-1, 1), 1, borderMode=1).reshape(-1, 3) if len(u) < 32000 else np.concatenate([cv2_.remap(I, a.reshape(-1, 1), b.reshape(-1, 1), 1, borderMode=1).reshape(-1, 3) for a, b in zip(np.array_split(u.astype(np.float32), len(u) // 30000 + 1), np.array_split(v.astype(np.float32), len(v) // 30000 + 1))]); return c * (1 + .06 * _pb.fbm(t.p, 2.2, 3, 3))[:, None], .01 * _pb.fbm(t.p, 3, 2, 4)
    return f
import cv2 as cv2_
def leg4(p, x, y, z0, z1, w, col=OLD): post(p, V(x, y, z0), V(x * .985, y * .985, z1), w, w, col); p.chunk((w * 1.12, w * 1.12, w * .9), at(x, y, z0 + w * .4), cuts=3, depth=(.02, .1), bevel=.14, base=False, col=tint(col, .9), mat="Wood")
@prop(481)
def OldTable(p):  # 43 식탁(폭 11.6, 깊이 6.8, 높이 6)
    for i in range(5): post(p, V(-5.8 + U(p, -.2, .2), -2.72 + i * 1.36, 5.7), V(5.8 + U(p, -.2, .2), -2.72 + i * 1.36, 5.7), .62, 1.33, OLD)
    for y in (-2.6, 2.6): post(p, V(-4.9, y, 4.75), V(4.9, y, 4.75), 1.05, .5, tint(OLD, .82))
    for x in (-4.9, 4.9): post(p, V(x, -2.5, 4.75), V(x, 2.5, 4.75), 1.05, .5, tint(OLD, .82)); [leg4(p, x, y, -.1, 5.4, .95) for y in (-2.6, 2.6)]
@prop(482)
def OldChair(p):  # 43 빈 의자(높이 8). 등받이 = +Y
    for x in (-1.5, 1.5): leg4(p, x, -1.5, -.1, 3.5, .58); post(p, V(x, 1.5, -.1), V(x * 1.04, 1.95, 8.0), .60, .55, OLD)
    for i in range(3): post(p, V(-1.9, -1.35 + i * 1.18, 3.65), V(1.9, -1.35 + i * 1.18, 3.65), .42, 1.15, OLD)
    for z, w in ((5.4, .9), (7.2, 1.15)): post(p, V(-1.5, 1.62 + (z - 3) * .06, z), V(1.5, 1.62 + (z - 3) * .06, z), w, .32, OLD)
    for y in (-1.5, 1.5): post(p, V(-1.4, y, 1.7), V(1.4, y, 1.7), .3, .3, tint(OLD, .85))
@prop(483)
def CrackMirror(p):  # 44 금 간 거울(폭 7.6, 높이 13)
    W_ = (120, 88, 64); H_ = at(0, 0, 0) @ rx(-3)
    for s in (-1, 1):
        post(p, V(s * 2.75, -.1, 2.0), V(s * 2.75, .35, 11.2), .85, .62, W_, H_); post(p, V(s * 3.55, 0, .7), V(s * 3.55, 0, 7.0), .52, .52, W_); p.ball((s * 3.55, 0, 7.25), .36, col=W_, mat="Wood"); p.tube([V(s * 3.0, .1, 6.2), V(s * 3.95, 0, 6.2)], .16, sides=6, col=FE_L, mat="Iron"); p.ball((s * 4.0, 0, 6.2), .26, col=FE_L, mat="Iron")
        q, r = resample([V(s * 3.55, -2.5, .22), V(s * 3.55, -1.6, .35), V(s * 3.55, -.6, 1.05), V(s * 3.55, 0, 1.25), V(s * 3.55, .6, 1.05), V(s * 3.55, 1.6, .35), V(s * 3.55, 2.5, .22)], [.34, .30, .36, .42, .36, .30, .34], .5); p.tube(q, r, sides=7, col=W_, mat="Wood", smooth=True)
    post(p, V(-3.4, 0, 1.2), V(3.4, 0, 1.2), .55, .42, W_, bow=.15); post(p, V(-3.0, -.1, 2.2), V(3.0, -.1, 2.2), .8, .66, W_, H_); post(p, V(-3.1, .3, 11.0), V(3.1, .3, 11.0), .95, .7, W_, H_)
    def cr(X, Z): d = np.maximum(-seg2(X, Z, bez((-3.0, .1), (-1.9, .3), (-1.4, 1.6), (0, 1.75), (1.4, 1.6), (1.9, .3), (3.0, .1), n=16), .42), .62 - np.hypot(X, Z - 1.05)); fill = (Z < 1.5 - .16 * X * X) * (Z > 0) * .28; r_ = np.abs(np.hypot(X, Z - 1.05) - .42) < .09; return np.maximum(sst(0, .25, d) * .55, fill) - r_ * .2 - .16 * (np.abs(np.hypot(np.abs(X) - 1.45, Z - .55) - .30) < .08)
    relief(p, 6.8, 2.2, cr, .09, 700, W_, "Wood", H_ @ at(0, -.12, 11.3), cut=.02); p.raw("Pic", [H_ @ V(a, -.20, b) for a, b in ((-2.35, 2.55), (2.35, 2.55), (2.35, 10.6), (-2.35, 10.6))], [[0, 1, 2, 3]], [(140, 152, 150)]); p.raw("Wood", [H_ @ V(a, .30, b) for a, b in ((2.7, 2.3), (-2.7, 2.3), (-2.7, 11), (2.7, 11))], [[0, 1, 2, 3]], [tint(W_, .7)])
def mirrorpic():
    h, w = 860, 500; Y, X = np.mgrid[0:h, 0:w].astype(np.float32); u, v = X / w, Y / h; g = 118 + 46 * np.exp(-((u - .30 + v * .25) / .16) ** 2) + 30 * np.exp(-((u - .75 + v * .2) / .10) ** 2) - 34 * v; I = np.stack([g * .96, g * 1.04, g * 1.03], 2)
    for q, t in (([(330, 0), (300, 170), (345, 300), (290, 420), (150, 620), (0, 690)], 4), ([(345, 300), (420, 470), (380, 640), (430, 860)], 3), ([(300, 170), (400, 230), (500, 180)], 3), ([(290, 420), (360, 520)], 2), ([(345, 300), (250, 330)], 2)): q = np.array(q, np.int32); cv2_.polylines(I, [q + (3, 2)], False, (206, 216, 214), t, cv2_.LINE_AA); cv2_.polylines(I, [q], False, (34, 40, 42), t, cv2_.LINE_AA)
    cv2_.fillPoly(I, [np.array([(330, 262), (352, 300), (326, 338), (306, 306)], np.int32)], (30, 34, 36), cv2_.LINE_AA); return I
@prop(484)
def OldClock(p):  # 45 멈춘 괘종시계(폭 6, 높이 17)
    C = (98, 86, 72); q = dict(mat="Wood", col=C, cuts=3, depth=(.005, .04), bevel=.09, jit=.02, base=False); B = lambda x, y, z, w, d, h, k=1.0: p.chunk((w, d, h), at(x, y, z + h / 2), **dict(q, col=tint(C, k * U(p, .94, 1.06))))
    B(0, 0, .5, 5.0, 3.7, 3.4); B(0, 0, 3.7, 5.6, 4.1, .55); B(0, 0, 4.2, 4.2, 3.0, 7.2, .92); B(0, 0, 11.2, 5.4, 3.9, .5); B(0, 0, 11.6, 4.9, 3.5, 3.6); B(0, 0, 15.0, 5.8, 4.1, .5)
    for s in (-1, 1): B(s * 2.2, -1.3, -.1, 1.0, 1.1, .8); B(s * 2.2, 1.3, -.1, 1.0, 1.1, .8); B(s * 1.85, -1.55, 4.4, .55, .35, 6.8); B(s * 2.25, -1.95, .9, .3, .25, 2.7)
    B(0, -1.55, 10.75, 4.0, .4, .55); B(0, -1.55, 4.3, 4.0, .4, .5); strip(p, [(-1.7, 1.2), (1.7, 1.2), (1.7, 3.2), (-1.7, 3.2)], .3, .16, -1.86, close=True, col=C, mat="Wood")
    pr = [(math.cos(math.radians(a)) * 2.9, 15.2 + math.sin(math.radians(a)) * 1.75) for a in range(0, 181, 12)]; p.chunk((1, 3.9, 1), at(0, 0, 0), cuts=0, bevel=0, jit=0, base=False, mat="Wood", col=C, outline=[(x, z + .5) for x, z in pr]); strip(p, pr, .55, .34, -1.98, col=tint(C, 1.1), mat="Wood")
    p.lathe([(1.72, 0), (1.78, .16), (1.55, .2), (1.5, .08)], at(0, -1.78, 13.4) @ rx(90), n=26, col=(150, 138, 112), mat="Iron", smooth=True); p.raw("Pic", [V(math.cos(TAU * i / 26) * 1.55, -1.84, 13.4 + math.sin(TAU * i / 26) * 1.55) for i in range(26)], [list(range(26))], [(180, 170, 146)]); p.raw("Dark", [V(-1.55, -1.52, 4.8), V(1.55, -1.52, 4.8), V(1.55, -1.52, 10.8), V(-1.55, -1.52, 10.8)], [[0, 1, 2, 3]], [(40, 38, 36)])
    for x, z, h in ((-.7, 7.4, 1.5), (.55, 6.6, 1.6)): p.tube([V(x, -1.62, z), V(x, -1.62, z + h)], .22, sides=8, col=(134, 118, 84), mat="Iron"); p.tube([V(x, -1.62, z + h), V(x, -1.62, 10.7)], .035, sides=4, col=(120, 108, 84), mat="Iron")
    p.tube([V(.1, -1.66, 5.9), V(-.05, -1.66, 10.7)], .06, sides=5, col=(134, 118, 84), mat="Iron"); p.lathe([(0.001, 0), (.52, .02), (.55, .12), (0.001, .2)], at(.1, -1.60, 5.8) @ rx(90), n=14, col=(150, 132, 92), mat="Iron", smooth=True)
def clockpic():
    n = 512; I = np.full((n, n, 3), (188, 178, 152), np.float32); Y, X = np.mgrid[0:n, 0:n]; r = np.hypot(X - 256, Y - 256) / 256; I *= (1.04 - .20 * r)[:, :, None]; cv2_.circle(I, (256, 256), 246, (96, 84, 66), 5, cv2_.LINE_AA); cv2_.circle(I, (256, 256), 158, (112, 98, 78), 4, cv2_.LINE_AA); I[r < .60] = I[r < .60] * .80; I = I.clip(0, 255).astype(np.uint8).copy()
    for k in range(60): a = math.radians(k * 6); r0, r1, t = (212, 240, 7) if k % 5 == 0 else (226, 238, 3); cv2_.line(I, (int(256 + math.sin(a) * r0), int(256 - math.cos(a) * r0)), (int(256 + math.sin(a) * r1), int(256 - math.cos(a) * r1)), (58, 48, 40), t, cv2_.LINE_AA)
    for k, s_ in ((0, "12"), (3, "3"), (6, "6"), (9, "9")): a = math.radians(k * 30); w_ = cv2_.getTextSize(s_, 2, 1.25, 3)[0]; cv2_.putText(I, s_, (int(256 + math.sin(a) * 186 - w_[0] / 2), int(256 - math.cos(a) * 186 + w_[1] / 2)), 2, 1.25, (52, 42, 36), 3, cv2_.LINE_AA)
    cv2_.circle(I, (256, 256), 13, (60, 50, 42), -1, cv2_.LINE_AA); return cv2_.convertScaleAbs(I, alpha=1.36)  # 바늘이 없음(멈춘 시계)
@prop(485)
def Portrait(p):  # 46 얼굴 없는 초상화(폭 9, 높이 11.4). 밑 = z 0, 뒤 = +Y
    G_ = (128, 108, 78); w, h = 9.0, 11.4
    R_ = lambda e: [(-w / 2 + e, e), (w / 2 - e, e), (w / 2 - e, h - e), (-w / 2 + e, h - e)]
    for e, wd, t_, y, k in ((.34, .70, .62, .30, .92), (.78, .56, .95, .30, 1.12), (1.14, .42, .55, .30, .80)): strip(p, R_(e), wd, t_, y, col=tint(G_, k), mat="Wood", close=True)
    for x, z in ((-w / 2, 0), (w / 2, 0), (w / 2, h), (-w / 2, h)): p.chunk((.62, .5, .62), at(x * .93, -.18, h / 2 + (z - h / 2) * .945) @ ry(45), cuts=3, bevel=.16, base=False, col=tint(G_, 1.05), mat="Wood")
    p.raw("Pic", [V(-3.6, -.18, 1.2), V(3.6, -.18, 1.2), V(3.6, -.18, h - 1.2), V(-3.6, -.18, h - 1.2)], [[0, 1, 2, 3]], [(70, 66, 52)]); p.raw("Wood", [V(3.9, .3, .6), V(-3.9, .3, .6), V(-3.9, .3, h - .6), V(3.9, .3, h - .6)], [[0, 1, 2, 3]], [OAK_D])
def portraitpic():
    w, h = 576, 720; Y, X = np.mgrid[0:h, 0:w].astype(np.float32); d = np.hypot((X - 288) / 300, (Y - 270) / 330); I = np.stack([74 - 46 * d, 72 - 44 * d, 52 - 32 * d], 2).clip(12, 255); I += (cv2_.GaussianBlur(np.random.default_rng(4).standard_normal((h, w)).astype(np.float32), (0, 0), 9) * 60)[:, :, None]
    def poly(q, c, b=0): M_ = np.zeros((h, w), np.float32); cv2_.fillPoly(M_, [np.array(q, np.int32)], 1.0, cv2_.LINE_AA); M_ = cv2_.GaussianBlur(M_, (0, 0), b) if b else M_; I[:] = I * (1 - M_[:, :, None]) + np.array(c, np.float32) * M_[:, :, None]
    poly([(60, 720), (78, 560), (130, 490), (226, 440), (288, 470), (352, 440), (448, 490), (500, 560), (518, 720)], (36, 38, 30), 3); poly([(236, 440), (288, 560), (340, 440), (318, 400), (258, 400)], (150, 142, 122), 2); poly([(262, 452), (288, 470), (314, 452), (302, 540), (288, 572), (274, 540)], (120, 112, 96), 2); poly([(228, 440), (180, 500), (236, 560), (286, 660), (288, 580)], (52, 54, 42), 2); poly([(348, 440), (396, 500), (340, 560), (290, 660), (288, 580)], (46, 48, 38), 2)
    poly([(246, 360), (330, 360), (322, 440), (254, 440)], (150, 112, 88), 4); M_ = np.zeros((h, w), np.float32); cv2_.ellipse(M_, (288, 268), (84, 124), 0, 0, 360, 1.0, -1, cv2_.LINE_AA); M_ = cv2_.GaussianBlur(M_, (0, 0), 2.5); L_ = 1.0 - .34 * np.clip((X - 250) / 110, -.3, 1) - .16 * np.clip((Y - 300) / 110, 0, 1) + .10 * np.exp(-(((X - 262) / 34) ** 2 + ((Y - 200) / 44) ** 2)); I[:] = I * (1 - M_[:, :, None]) + np.stack([214 * L_, 168 * L_, 138 * L_], 2) * M_[:, :, None]
    [cv2_.circle(I, (300, y), 7, (92, 84, 60), -1, cv2_.LINE_AA) for y in (610, 670)]; [cv2_.line(I, a, b, (24, 26, 20), 4, cv2_.LINE_AA) for a, b in (((130, 490), (170, 620)), ((448, 490), (410, 620)), ((288, 660), (288, 720)))]; return (I * 1.5 + 4).clip(0, 255)
@prop(486)
def LoneDoor(p):  # 47 홀로 선 문(폭 9.4, 높이 14.4): 반쯤 열린 널문
    C = (112, 116, 124); [post(p, V(s * 4.0, 0, -.1), V(s * 4.0, 0, 13.0), 1.15, 1.5, C) for s in (-1, 1)]; post(p, V(-4.8, 0, 13.6), V(4.8, 0, 13.6), 1.5, 1.8, C); M = at(-3.4, -.35, 0) @ rz(-38)
    for i in range(4): post(p, V(.85 + i * 1.62, 0, .3), V(.85 + i * 1.62, 0, 12.7), 1.58, .34, C, M)
    for z in (2.2, 6.6, 11.0): post(p, V(.2, -.34, z), V(6.4, -.34, z), .95, .34, tint(C, .92), M)
    for x in (.45, 6.15): post(p, V(x, -.34, .4), V(x, -.34, 12.6), .8, .34, tint(C, .92), M)
    for z in (3.0, 10.4): p.chunk((1.5, .22, 1.7), M @ at(.35, -.58, z), cuts=2, bevel=.12, jit=.03, base=False, col=FE_L, mat="Iron"); p.tube([M @ V(-.25, -.4, z - .9), M @ V(-.25, -.4, z + .9)], .2, sides=7, col=FE_L, mat="Iron")
    p.ball((5.9, -.85, 6.0), .34, M, col=FE_L, mat="Iron", sub=2); p.tube([M @ V(5.9, -.4, 6.0), M @ V(5.9, -.8, 6.0)], .14, sides=6, col=FE_L, mat="Iron")


LOOK4.update({
    "FireGrate": dict(no=27, see=31, rust=.7, glow=((255, 120, 40), 2.4, 1.1), light=1.1), "HotPillar": dict(no=8, see=32, hook=heat_hook(12), wear=1.4), "LavaSlab": dict(no=9, see=33, glow=((255, 120, 40), 1.3, 1.6)), "LavaCrack": dict(no=9, see=33, glow=((255, 110, 36), 1.6, 1.7), size=1024), "FireVent": dict(no=8, see=34, glow=((255, 130, 44), 4.6, 1.2), rust=.5), "EmberHeap": dict(see=35, glow=((255, 104, 36), 1.0, .9), light=.62, sat=.8, dirt=.1), "MeltedCandle": dict(no=36, rust=.8, hook=None),
    "IceSpikes": dict(no=39, see=37, dirt=.15, streak=0, hook=frost_hook(.7)), "IceSpikesB": dict(see=37, dirt=0, streak=0, hook=icefix), "FrozenMan": dict(see=38, dirt=0, streak=0, hook=figure_hook, light=.92), "IcicleBeam": dict(no=39, hook=frost_hook(.9), dirt=.2), "Icicles": dict(see=39, dirt=0, streak=0, hook=icefix), "PillarFrost": dict(no=39, see=40, dirt=.2, hook=frost_hook(1.0, low=14), far=(18, 40, .6)), "PillarHot": dict(no=8, see=32, hook=heat_hook(24), far=(18, 40, .6)), "SnowHeap": dict(no=39, see=41, moss=.62, dirt=0, streak=0, gain=1.35, hook=frost_hook(.18)), "IceDoor": dict(see=42, dirt=0, streak=0, hook=icedoor_hook, light=.92),
    "OldTable": dict(no=43), "OldChair": dict(no=43), "CrackMirror": dict(no=44, paint={"Pic": pic(mirrorpic(), -2.35, 2.35, 2.5, 10.65)}), "OldClock": dict(no=45, paint={"Pic": pic(clockpic(), -1.55, 1.55, 11.85, 14.95)}, rust=.2), "Portrait": dict(no=46, paint={"Pic": pic(portraitpic(), -3.6, 3.6, 1.2, 10.2)}, fit=.5), "LoneDoor": dict(no=47, rust=.3),
})
for _k in ("CrackMirror", "OldClock", "Portrait"): LOOK4[_k]["paint"]["Rock"] = stone4
# ── 여기까지 3 ──


# ════════ 49~54 지혜의 미로 ════════
def eyef(X, Z, w, up, dn, iris):  # 새긴 눈: 눈꺼풀 두 겹 · 볼록한 눈알 · 눈동자. 가운데 (0, 0), w = 반폭. 가장자리는 벽으로 스며듦
    a = np.clip(1 - (X / w) ** 2, 0, 1); zu, zl = up * a ** .72, -dn * a ** .80; sl = np.sqrt(1 + (X / w) ** 2 * .9); d = np.minimum(zu - Z, Z - zl) / sl; a2 = np.clip(1 - (X / (w * 1.22)) ** 2, 0, 1); d2 = np.minimum(up * 1.62 * a2 ** .7 - Z, Z + dn * 1.66 * a2 ** .75) / sl; u = up / 2.6
    lid = .55 + .62 * np.sin(np.clip((d + .70 * u) / (.86 * u), 0, 1) * np.pi) ** .8; brow = .30 + .22 * np.sin(np.clip(d2 / (.8 * u), 0, 1) * np.pi); H = np.where(d > -.70 * u, np.maximum(lid, brow), brow) * sst(0, .55 * u, d2)
    r = np.hypot(X, Z - .10 * up); ball = .28 + .82 * np.sqrt(np.clip(1 - (X / (w * .92)) ** 2 - ((Z - .1) / (up * 1.25)) ** 2, 0, 1)); ir = ball + .20 * sst(iris * 1.02, iris * .95, r) - .20 * np.exp(-((r - iris * .82) / (iris * .06)) ** 2) - .10 * np.exp(-((r - iris * .60) / (iris * .05)) ** 2); ir = ir - .95 * sst(iris * .46, iris * .38, r); t = sst(.06, .22, d); return H * (1 - t) + ir * t
@prop(501, False)
def EyeWall(p):  # 49 벽에 새긴 큰 눈(폭 15.4, 높이 10). 벽 = y 0
    relief(p, 15.8, 10.6, lambda X, Z: 1.2 * eyef(X, Z - 4.8, 6.3, 3.0, 2.5, 2.35), .10, 4200, STONE, cut=.012)
def eyeglyph(X, Z):  # 갈림길 기둥의 눈 무늬: 눈 + 위아래 가시
    a = np.clip(1 - (X / 2.75) ** 2, 0, 1); ln = lambda d, w: sst(w, w * .45, np.abs(d)); zu, zl = 1.25 * a ** .75, -1.05 * a ** .8; H = np.maximum(ln(Z - zu, .26) * (np.abs(X) < 2.75), ln(Z - zl, .26) * (np.abs(X) < 2.75)); H = np.maximum(H, ln(np.hypot(X, Z) - .62, .17)); H = np.maximum(H, sst(.30, .16, np.hypot(X * 1.6, Z)))
    for q, w in (([(0, 1.75), (0, 3.5)], [.36, .02]), ([(0, -1.6), (0, -3.9)], [.44, .02]), ([(-2.4, 1.25), (-2.75, 2.35)], [.24, .02]), ([(2.4, 1.25), (2.75, 2.35)], [.24, .02]), ([(-1.55, -1.45), (-1.9, -2.5)], [.24, .02]), ([(1.55, -1.45), (1.9, -2.5)], [.24, .02]), ([(-2.6, 1.25), (-.55, 1.85), (0, 1.75), (.55, 1.85), (2.6, 1.25)], [.10, .13, .15, .13, .10]), ([(-2.2, -1.25), (0, -1.85), (2.2, -1.25)], [.09, .15, .09])): H = np.maximum(H, sst(0, .12, -seg2(X, Z, q, w)))
    return H * .48
@prop(502)
def EyePillar(p):  # 50 갈림길 기둥(높이 30): 네 면에 눈
    blk(p, 0, 0, -.4, 10.6, 10.6, 3.2, cuts=8, bev=.10, dep=(.01, .07)); blk(p, 0, 0, 2.7, 9.0, 9.0, 1.8, cuts=6, bev=.16, dep=(.01, .05)); blk(p, 0, 0, 4.4, 7.4, 7.4, 21.0, cuts=8, bev=.06, dep=(.006, .035), jit=.01); blk(p, 0, 0, 25.2, 9.0, 9.0, 1.6, cuts=5, bev=.18, dep=(.01, .05)); blk(p, 0, 0, 26.7, 10.8, 10.8, 3.6, cuts=9, bev=.12, dep=(.01, .07))
    for a in range(4): relief(p, 7.0, 10.6, lambda X, Z: eyeglyph(X * .98, (Z - 5.3) * .86), .10, 1150, STONE_L, M=rz(90 * a) @ at(0, -3.60, 9.2), cut=.02)
@prop(503, False)
def SpikePlate(p):  # 51 바닥 가시판(9.4 x 9.4, 높이 .5). 가시는 SpikeSet
    c = (120, 84, 66); p.raw("Iron", [V(-4.3, -4.3, .16), V(4.3, -4.3, .16), V(4.3, 4.3, .16), V(-4.3, 4.3, .16)], [[0, 1, 2, 3]], [c])
    for a in range(4): p.chunk((9.6, .85, .55), rz(90 * a) @ at(0, -4.35, .22), cuts=5, depth=(.02, .1), bevel=.14, jit=.05, base=False, col=(112, 88, 76), mat="Iron")
    for i in range(5):
        for k in range(5): p.ball((-3.2 + i * 1.6, -3.2 + k * 1.6, .16), .30, col=(40, 30, 28), mat="Dark", sub=1, squash=(1, 1, .12))
@prop(504, False)
def SpikeSet(p):  # 51 솟아오르는 쇠가시 스물다섯(높이 4.4). 밑 = z 0
    for i in range(5):
        for k in range(5): h = U(p, 2.6, 4.4) if (i + k) % 2 else U(p, 1.7, 2.6); x, y = -3.2 + i * 1.6 + U(p, -.1, .1), -3.2 + k * 1.6 + U(p, -.1, .1); r = .20 + h * .045; o = U(p, 0, 6); vs = [V(x + math.cos(o + TAU * j / 4) * r * q, y + math.sin(o + TAU * j / 4) * r * q, z) for q, z in ((1.0, -.2), (.72, h * .45)) for j in range(4)] + [V(x + U(p, -.12, .12), y + U(p, -.12, .12), h)]; p.raw("Iron", vs, [[j, (j + 1) % 4, 4 + (j + 1) % 4, 4 + j] for j in range(4)] + [[4 + j, 4 + (j + 1) % 4, 8] for j in range(4)], [tint((132, 118, 112), U(p, .85, 1.15))] * 8)
@prop(505, False)
def ArrowHoles(p):  # 52 화살 구멍 다섯(길이 15.6, 높이 2.8). 벽 = y 0, 구멍 = x -6.2, -3.1, 0, 3.1, 6.2 · z 1.4
    for i in range(5): x = -6.2 + i * 3.1; sculpt(p, (), [(1, at(x, .1, 1.4) @ ry(U(p, -1.5, 1.5)), (1.48, 1.0, 1.36 + U(p, -.08, .05)), .20, 0, .05), (2, at(x, -.6, 1.4) @ rx(90), (.60, .60, 1.3), .05, 1, .06), (0, at(x + U(p, -1.3, 1.3), -.95, 1.4 + p.R.choice((-1.3, 1.3))), (.35, .3, .3), 0, 1, .08)], h=.12, k=.05, tris=330, mat="Rock", col=tint(STONE, U(p, .92, 1.08)), bump=.05, zcut=None); p.raw("Dark", [V(x + math.cos(TAU * k / 14) * .62, -.10, 1.4 + math.sin(TAU * k / 14) * .62) for k in range(14)], [list(range(14))], [(12, 11, 14)])
def arrow4(p, M, L=5.0):  # 화살 한 대: 촉 = +X 끝
    p.tube([M @ V(-L / 2, 0, 0), M @ V(0, .02, .02), M @ V(L / 2, 0, 0)], .085, sides=6, col=(120, 88, 62), mat="Wood"); p.lathe([(.12, 0), (.15, .35), (.10, .5), (.19, .62), (0.002, 1.35)], M @ at(L / 2 - .1, 0, 0) @ ry(90), n=5, col=(112, 100, 96), mat="Iron"); [p.raw("Cloth", [M @ (rx(a) @ V(*q)) for q in ((-L / 2 + .15, 0, .05), (-L / 2 + 1.35, 0, .05), (-L / 2 + .95, 0, .42), (-L / 2 - .15, 0, .48))], [[0, 1, 2, 3], [3, 2, 1, 0]], [(104, 92, 82)] * 2) for a in (0, 120, 240)]
@prop(506)
def ArrowBits(p):  # 52 바닥에 떨어진 화살들(폭 9)
    for x, y, a, t, z in ((-2.4, .4, 12, 0, .14), (1.6, -1.2, -24, 0, .14), (.8, 1.6, 38, 2, .2)): arrow4(p, at(x, y, z) @ rz(a) @ ry(t))
    arrow4(p, at(-1.2, 2.4, 1.9) @ rz(100) @ ry(52)); arrow4(p, at(3.6, 2.2, 1.8) @ rz(60) @ ry(47)); [p.tube([V(x, y, .1), V(x + dx, y + dy, .12)], .08, sides=5, col=(120, 88, 62), mat="Wood") for x, y, dx, dy in ((-3.6, -1.8, 1.4, .5), (3.2, .3, 1.0, -.8))]
@prop(507, False)
def ArrowOne(p): arrow4(p, Matrix(), 5.0)  # 날아가는 화살(촉 = +X)
@prop(508, False)
def AxeBeam(p):  # 53 도끼 추를 단 들보(길이 28 = X, 두 벽 사이). 매다는 고리 = (0, 0, -3.6), 윗면 = z 0
    for x, w in ((-9.3, 9.4), (0, 9.2), (9.3, 9.4)): p.chunk((w * .995, 2.9, 2.6), at(x, 0, -1.3), cuts=9, depth=(.02, .1), bevel=.10, rough=.24, jit=.04, base=False, col=tint(STONE, U(p, .92, 1.08)))
    c = (118, 86, 70)
    for x in (-.9, .9): [p.chunk(q, at(x, y, z), cuts=3, depth=(.01, .06), bevel=.12, jit=.03, base=False, col=c, mat="Iron") for q, y, z in (((.85, .3, 3.0), -1.62, -1.3), ((.85, .3, 3.0), 1.62, -1.3), ((.85, 3.5, .3), 0, -2.75))]; rivet(p, x, -1.8, -.7, .2); rivet(p, x, -1.8, -1.9, .2)
    p.tube([V(-.9, 0, -2.8), V(-.75, 0, -3.3), V(0, 0, -3.65), V(.75, 0, -3.3), V(.9, 0, -2.8)], .26, sides=7, col=FE_L, mat="Iron", smooth=True)
    for s in (-1, 1):  # 양쪽 벽 버팀쇠
        p.chunk((.4, 1.5, 9.0), at(s * 13.75, 0, -6.6), cuts=3, depth=(.01, .05), bevel=.14, jit=.03, base=False, col=c, mat="Iron"); [p.chunk((.45, 3.0, 1.5), at(s * 13.72, 0, z), cuts=3, depth=(.01, .08), bevel=.14, jit=.04, base=False, col=c, mat="Iron") for z in (-2.9, -10.4)]; a, b = V(s * 13.3, 0, -9.4), V(s * 7.8, 0, -2.8); d = b - a; q = Matrix.Translation((a + b) / 2) @ d.to_track_quat("X", "Z").to_matrix().to_4x4(); p.chunk((d.length, .85, .75), q, cuts=3, depth=(.01, .05), bevel=.12, jit=.03, base=False, col=c, mat="Iron"); p.chunk((1.0, 1.3, 1.2), q, cuts=2, bevel=.14, jit=.03, base=False, col=FE_L, mat="Iron")
@prop(509, False)
def AxeSwing(p):  # 53 도끼 추(길이 22). 돌쩌귀 = z 0
    c = (122, 98, 86); chain(p, [V(0, 0, .3), V(0, 0, -7.0)], 1.7, 1.0, .20, (108, 90, 82)); link(p, (0, 0, -7.6), (0, 0, 1), (1, 0, 0), 1.7, 1.5, .22, FE_L, 12, 6); p.lathe([(.30, -8.3), (.46, -8.5), (.46, -9.0), (.28, -9.2), (.28, -13.2), (.52, -13.4), (.56, -13.7), (.56, -20.4), (.42, -20.7), (.42, -21.4), (0.001, -21.5)][::-1], n=12, col=c, mat="Iron")
    for s, k in ((1, 1.0), (-1, .80)):  # 초승달 날 두 장
        n = 12; vs = []; fs = []
        for i in range(n + 1): t = i / n * 2 - 1; ex, ez = s * k * (5.9 - 1.15 * t * t), -17.0 + t * 5.5 * k; ix, iz = s * .5, -17.0 + t * 2.1; m = .74; mx_, mz_ = ix + (ex - ix) * m, iz + (ez - iz) * m ** 2.2; nk = U(p, -.16, .05) if 0 < i < n else 0; vs += [V(ix, -.36, iz), V(mx_, -.22, mz_), V(ex + s * nk, 0, ez), V(mx_, .22, mz_), V(ix, .36, iz)]
        for i in range(n): fs += [[i * 5 + a, i * 5 + a + 1, (i + 1) * 5 + a + 1, (i + 1) * 5 + a] for a in range(4)]
        A, B, C = (vs[fs[0][j]] for j in range(3)); fs = fs if (B - A).cross(C - A).dot(V(0, -1, 0)) > 0 else [f[::-1] for f in fs]; p.raw("Iron", vs, fs, [(c if i % 4 in (0, 3) else (176, 172, 170)) for i in range(len(fs))])
@prop(533)
def AxeSlot(p):  # 53 도끼날이 드나드는 벽 홈(폭 6.4, 높이 18.4, 벽에서 2.1 나옴). 뒤 = 벽 겉면(y 0). 홈 = 폭 1.9, 높이 4.4~16.6, 속은 새까만 어둠: 날 끝이 벽 두께 안에서 멈춤
    B = lambda x, z, w, d, h, **k: blk(p, x, -d / 2 + .12, z, w, d, h, **dict(dict(cuts=5, bev=.12, dep=(.01, .06), ro=.18), **k)); c = (118, 88, 74)
    B(0, -.4, 6.9, 2.9, 2.0); B(-1.55, 1.55, 3.05, 2.3, 2.75); B(1.6, 1.55, 2.95, 2.36, 2.75)
    for s_ in (-1, 1):
        z = 4.25
        for i, h in enumerate((2.5, 2.35, 2.55, 2.4, 2.6)): w = 2.35 if (i + (s_ > 0)) % 2 else 1.95; B(s_ * (.97 + w / 2), z, w, 2.12, h * .985); z += h
        p.chunk((.30, .34, 12.3), at(s_ * 1.06, -2.06, 10.45), cuts=3, depth=(.01, .06), bevel=.14, jit=.03, base=False, col=c, mat="Iron")  # 날에 쓸려 닳은 쇠테
        p.chunk((.16, 1.9, 12.2), at(s_ * .98, -1.02, 10.45), cuts=2, depth=(.01, .04), bevel=.1, jit=.02, base=False, col=tint(c, .8), mat="Iron")
        for z in (4.95, 7.7, 10.45, 13.2, 15.95): p.chunk((1.25, .24, .62), at(s_ * 1.62, -2.12, z), cuts=2, depth=(.01, .05), bevel=.14, jit=.03, base=False, col=tint(c, U(p, .9, 1.1)), mat="Iron"); rivet(p, s_ * 1.95, -2.28, z, .13)
    B(0, 16.65, 6.6, 2.6, 1.8, cuts=7)
    p.raw("Dark", [V(-1.05, -.08, 4.2), V(1.05, -.08, 4.2), V(1.05, -.08, 16.8), V(-1.05, -.08, 16.8)], [[0, 1, 2, 3]], [(8, 9, 12)])
@prop(510)
def ExitArch(p):  # 54 출구 계단문(뚫린 데 폭 15, 높이 21): 가운데 돌에 빛나는 눈
    c = (132, 138, 150); arch4(p, 15.0, 20.4, 5.6, 4.6, 9, c, imp=False); k, z0, fr = .92, 23.4, -3.75
    sculpt(p, (), [(1, at(0, -.25, z0), (3.7, 3.5, 2.9), .3, 0, .1)], h=.13, k=.1, tris=1700, mat="Rock", col=c, bump=.08, bf=.5, mod=lambda D, X, Y, Z: np.maximum(D, np.abs(X) - (2.9 + (Z - 20.5) * .16)), zcut=None, holes=[([V(a * k, fr + .06, z0 + b * k) for a, b in q], [r * k * 1.1 for r in rr]) for q, rr in EMB["Wisdom"][:4]]); [ribbon(p, [(a * k, z0 + b * k) for a, b in q], [r * k for r in rr], fr + .06, .95, dy=.55, col=(130, 214, 255)) for q, rr in EMB["Wisdom"][:4]]


# ════════ 55~60 인내와 운명 ════════
@prop(521)
def Hourglass(p):  # 55 인내의 모래시계(지름 9, 높이 16.6). 모래는 HourTop · HourBottom
    for z, a in ((0, 0), (14.6, .3)): p.lathe([(0.001, z - .1), (4.2, z - .1), (4.55, z + .25), (4.6, z + 1.6), (4.3, z + 2.0), (0.001, z + 2.05)], n=22, col=STONE, rough=.035)
    for z in (1.95, 13.6): p.lathe([(2.9, z), (3.3, z + .05), (3.35, z + .95), (2.9, z + 1.0)], n=22, col=(122, 88, 70), mat="Iron")
    for a in (45, 135, 225, 315):
        d = DIR(math.radians(a)) * 3.65; p.lathe([(.42, 1.9), (.62, 2.2), (.62, 2.7), (.36, 3.1), (.44, 5.4), (.40, 6.6), (.62, 6.9), (.68, 7.35), (.62, 7.8), (.40, 8.1), (.46, 9.6), (.36, 11.9), (.62, 12.4), (.62, 13.2), (.42, 13.6), (.42, 14.7)], at(d.x, d.y, 0) @ Matrix.Diagonal((1, 1, 1.0, 1)), n=9, col=(118, 88, 72), mat="Iron", smooth=False)
    pr = [(2.35, 2.9), (2.75, 3.6), (2.85, 4.6), (2.5, 6.0), (1.5, 7.3), (.55, 8.05), (.34, 8.35), (.55, 8.65), (1.5, 9.4), (2.5, 10.7), (2.85, 12.0), (2.75, 13.0), (2.35, 13.7)]; p.lathe(pr, n=22, col=(206, 224, 226), mat="Pane", smooth=True)
@prop(522, False)
def HourBottom(p):  # 55 아래 모래(다 찼을 때, 밑 = z 0)
    p.lathe([(2.3, 0), (2.62, .7), (2.55, 1.5), (1.7, 2.3), (.8, 3.05), (0.001, 3.6)], n=20, col=(206, 182, 136), mat="Snow", smooth=True, rough=.05)
@prop(523, False)
def HourTop(p):  # 55 위 모래(가득 찼을 때, 뾰족한 밑 = z 0)
    p.lathe([(0.001, 0), (.45, .25), (1.35, 1.0), (2.3, 2.2), (2.6, 3.3), (2.2, 3.35), (1.0, 3.1), (0.001, 2.9)], n=20, col=(206, 182, 136), mat="Snow", smooth=True, rough=.05)
CH = (142, 146, 142); BD = (122, 84, 66)
def band(p, a, b, w, t, M=Matrix()): p.chunk((abs(b[0] - a[0]) + .001 if a[0] != b[0] else w, t, abs(b[1] - a[1]) if a[1] != b[1] else w), M @ at((a[0] + b[0]) / 2, 0, (a[1] + b[1]) / 2), cuts=3, depth=(.01, .05), bevel=.12, jit=.03, base=False, col=tint(BD, U(p, .92, 1.08)), mat="Iron")
@prop(524)
def TrialChest(p):  # 56 인내의 상자 몸통(폭 9.4, 깊이 6, 높이 4.6). 뚜껑 = TrialLid, 돌쩌귀 = (0, 3, 4.6)
    W_, D_, H = 4.7, 3.0, 4.6
    p.chunk((9.2, 5.8, .8), at(0, 0, .3), cuts=4, depth=(.01, .06), bevel=.12, rough=.15, base=False, col=CH); [p.chunk((9.4, .85, 4.7), at(0, s * 2.55, 2.3), cuts=6, depth=(.01, .06), bevel=.12, rough=.2, jit=.03, base=False, col=tint(CH, U(p, .95, 1.05))) for s in (-1, 1)]; [p.chunk((.9, 5.9, 4.7), at(s * 4.25, 0, 2.3), cuts=6, depth=(.01, .06), bevel=.12, rough=.2, jit=.03, base=False, col=tint(CH, U(p, .95, 1.05))) for s in (-1, 1)]; p.raw("Dark", [V(-3.9, -2.2, 3.6), V(3.9, -2.2, 3.6), V(3.9, 2.2, 3.6), V(-3.9, 2.2, 3.6)], [[0, 1, 2, 3]], [(60, 50, 40)])
    for s in (-1, 1): p.chunk((9.8, .34, .95), at(0, s * 3.02, 4.1), cuts=3, depth=(.01, .05), bevel=.12, jit=.03, base=False, col=BD, mat="Iron"); p.chunk((.34, 6.2, .95), at(s * 4.75, 0, 4.1), cuts=3, depth=(.01, .05), bevel=.12, jit=.03, base=False, col=BD, mat="Iron")
    for x in (-3.1, 0, 3.1): p.chunk((.95, .38, 4.6), at(x, -3.06, 2.2), cuts=3, depth=(.01, .05), bevel=.12, jit=.03, base=False, col=tint(BD, 1.05), mat="Iron"); [rivet(p, x, -3.30, z, .17) for z in (.7, 1.8, 2.9)]; p.chunk((1.3, .5, 1.25), at(x, -3.10, 4.1), cuts=3, bevel=.14, jit=.04, base=False, col=FE_L, mat="Iron"); p.chunk((.95, .34, 4.6), at(x, 3.02, 2.2), cuts=2, bevel=.12, jit=.03, base=False, col=BD, mat="Iron")
    sculpt(p, (), [(1, at(0, -3.62, 2.35), (.92, .36, .75), .16, 0, .05), (0, at(0, -3.62, 1.75), (.92, .36, .62), 0, 0, .1), (0, at(0, -4.0, 2.30), (.19, .3, .19), 0, 1, .02), (1, at(0, -4.0, 1.98) , (.09, .3, .28), .02, 1, .02)], h=.07, k=.04, tris=420, mat="Iron", col=(150, 128, 112), zcut=None); p.raw("Dark", [V(-.2, -3.72, 1.6), V(.2, -3.72, 1.6), V(.2, -3.72, 2.5), V(-.2, -3.72, 2.5)], [[0, 1, 2, 3]], [(20, 16, 14)]); p.tube([V(-.55, -3.62, 3.0), V(-.55, -3.62, 3.6), V(-.3, -3.62, 4.0), V(.3, -3.62, 4.0), V(.55, -3.62, 3.6), V(.55, -3.62, 3.0)], .17, sides=7, col=FE_L, mat="Iron", smooth=True)
@prop(525, False)
def TrialLid(p):  # 56 뚜껑(돌쩌귀 = 뒤 아래 모서리 = 원점, 앞 = -Y 로 6.2)
    c = V(0, -3.05, 0); R_ = 3.05; hz = 2.75
    for i in range(3):
        w = 3.12; x = -3.1 + i * 3.1; pr = [(math.cos(math.radians(a)) * R_, math.sin(math.radians(a)) * hz) for a in range(0, 181, 15)]; q = Matrix.Translation(c + V(x, 0, 0)) @ rz(90); vs = [q @ V(yy, s * w / 2, z) for s in (-1, 1) for yy, z in pr]; n = len(pr); fs = [[k, k + 1, n + k + 1, n + k] for k in range(n - 1)] + [list(range(n))[::-1], [n + k for k in range(n)], [0, n, 2 * n - 1, n - 1]]; o = q @ V(0, 0, .8); fs = [f if (vs[f[1]] - vs[f[0]]).cross(vs[f[2]] - vs[f[0]]).dot(vs[f[0]] - o) > 0 else f[::-1] for f in fs]; p.raw("Rock", vs, fs, [tint(CH, U(p, .95, 1.06))] * len(fs), True)
    for x in (-3.1, 0, 3.1): Q = [V(x, c.y + math.cos(math.radians(a)) * (R_ + .16), math.sin(math.radians(a)) * (hz + .16)) for a in range(0, 181, 12)]; vs = []; [vs.extend([q_ + V(-.48, 0, 0), q_ + V(.48, 0, 0)]) for q_ in Q]; m = len(Q); fs = [[k * 2, k * 2 + 1, k * 2 + 3, k * 2 + 2] for k in range(m - 1)]; fs = fs if (vs[1] - vs[0]).cross(vs[3] - vs[0]).dot(vs[0] - V(x, c.y, 0)) > 0 else [f[::-1] for f in fs]; p.raw("Iron", vs, fs, [tint(BD, 1.05)] * len(fs), True); [p.raw("Iron", [Q[k] + V(s * .48, 0, 0), Q[k + 1] + V(s * .48, 0, 0), Q[k + 1] + V(s * .48, 0, 0) + (V(x, c.y, 0) - Q[k + 1]).normalized() * .22, Q[k] + V(s * .48, 0, 0) + (V(x, c.y, 0) - Q[k]).normalized() * .22], [[0, 1, 2, 3], [3, 2, 1, 0]], [BD] * 2) for k in range(m - 1) for s in (-1, 1)]; [p.ball(V(x, c.y + math.cos(math.radians(a)) * (R_ + .22), math.sin(math.radians(a)) * (hz + .22)), .18, col=FE_L, mat="Iron") for a in (28, 60, 95, 130, 158)]
    for s in (-1, 1): p.chunk((9.8, .36, .95), at(0, c.y + s * 3.05, .46), cuts=3, depth=(.01, .05), bevel=.12, jit=.03, base=False, col=BD, mat="Iron"); p.chunk((.36, 6.3, .95), at(s * 4.75, c.y, .46), cuts=3, depth=(.01, .05), bevel=.12, jit=.03, base=False, col=BD, mat="Iron")
@prop(526, False)
def FateRing(p):  # 57 운명의 바퀴 테(지름 24, 높이 1). 바퀴살 = FateSpokes(도는 것)
    tier(p, 9.6, 12.0, -.5, 1.0, 13, STONE, jit=.05, bev=.2); tier(p, 12.1, 14.6, -.5, .22, 15, tint(STONE, .9), off=.2, jit=.05, bev=.14); [p.raw("Rock", [V(0, 0, z)] + [V(math.cos(TAU * i / 32) * 9.75, math.sin(TAU * i / 32) * 9.75, z) for i in range(32)], [[0, 1 + i, 1 + (i + 1) % 32] for i in range(32)], [(196, 194, 202)] * 32, True) for z in (.02,)]
@prop(527, False)
def FateSpokes(p):  # 57 도는 바퀴살 여덟과 가운데 통(반지름 9.5, 높이 .8)
    for i in range(8): a = 45 * i; p.chunk((7.0, 1.5, .8), rz(a) @ at(5.9, 0, .28), cuts=6, depth=(.01, .08), bevel=.14, rough=.15, jit=.04, base=False, col=tint(STONE, U(p, .92, 1.08)))
    tier(p, 1.2, 3.1, -.3, 1.0, 7, STONE, jit=.03, bev=.18); p.lathe([(0.001, .55), (1.25, .55)], n=14, col=(48, 46, 52), mat="Dark")
@prop(528)
def RustShackles(p):  # 59 돌에 묶인 녹슨 족쇄 한 쌍(폭 8)
    c = (118, 84, 68); p.chunk((7.6, 3.2, 3.0), at(0, 1.6, 1.4) @ rz(-6), cuts=9, depth=(.02, .1), bevel=.10, rough=.2, base=False, col=STONE)
    for x in (-1.9, 1.7):
        [p.chunk(q, at(x, y, z) @ rz(-6), cuts=3, depth=(.01, .05), bevel=.12, jit=.03, base=False, col=c, mat="Iron") for q, y, z in (((1.05, 3.6, .28), 1.6, 3.0), ((1.05, .28, 2.6), -.12, 1.9))]; rivet(p, x, .6, 3.2, .2, d=(0, 0, 1)); rivet(p, x, 2.5, 3.2, .2, d=(0, 0, 1)); chain(p, [V(x, -.35, 1.5), V(x - .1, -.9, .7), V(x - .3, -1.7, .35)], 1.0, .66, .13, c)
        cx, cy, n = x - .5, -3.3, 18; R0, R1, h = 1.05, 1.36, 1.0; vs, fs = [], []
        for i in range(n + 1): a = math.radians(lerp(-88, 262, i / n)); vs += [V(cx + math.cos(a) * r, cy + math.sin(a) * r, .12 + z) for r, z in ((R0, 0), (R1, 0), (R1, h), (R0, h))]
        for i in range(n): fs += [[i * 4 + k, (i + 1) * 4 + k, (i + 1) * 4 + (k + 1) % 4, i * 4 + (k + 1) % 4] for k in range(4)]
        A, B, C = (vs[fs[1][j]] for j in range(3)); fs = fs if (B - A).cross(C - A).dot(A - V(cx, cy, .6)) > 0 else [f[::-1] for f in fs]; p.raw("Iron", vs, fs, [c] * len(fs)); [p.chunk((.32, .8, 1.15), at(cx + s * .24, cy - 1.55, .62), cuts=2, bevel=.12, jit=.03, base=False, col=FE_L, mat="Iron") for s in (-1, 1)]
@prop(530, False)
def MazePost(p):  # 58 지혜의 미로 벽 모서리에 서는 돌기둥(폭 4.2, 높이 30.4). 벽돌 줄보다 조금 튀어나온 긴 돌 · 짧은 돌이 번갈아
    z = -.4; hs = (2.7, 2.5, 2.8, 2.5, 2.7, 2.4, 2.8, 2.6, 2.7, 2.5, 2.8, 2.4)
    for i, h in enumerate(hs): w = 4.5 if i == 0 else (4.25 if i % 2 else 4.02); p.chunk((w, w, h * .985), at(U(p, -.04, .04), U(p, -.04, .04), z + h / 2), cuts=2, depth=(.02, .07), bevel=.12, rough=0, jit=.03, base=False, col=tint(STONE, U(p, .9, 1.07))); z += h
@prop(531, False)
def StatueStandEyes(p): p.raw("Rock", [V(0, .1, 6.8), V(.06, .1, 6.8), V(0, .1, 6.86)], [[0, 1, 2]], [STONE]); [p.ball(V(x, -.56, 6.97), .115, mat="Glow", col=(170, 236, 255)) for x in (-.105, .25)]  # 망각의 투기장: 석상 관중의 눈(StatueStandL 에 겹쳐 놓음)
@prop(532, False)
def StatueSitEyes(p): p.raw("Rock", [V(0, .3, 5.2), V(.06, .3, 5.2), V(0, .3, 5.26)], [[0, 1, 2]], [STONE]); [p.ball(V(x, -.18, 5.27), .115, mat="Glow", col=(170, 236, 255)) for x in (-.21, .136)]
@prop(529)
def CellSkeleton(p):  # 60 갇힌 해골과 다 탄 초(앉은 키 7)
    J = dict(hip=(0, 0, .85), neck=(.15, .55, 4.1), bend=V(-.05, .12, 0), shL=(1.12, .55, 3.85), shR=(-.85, .60, 3.80), elL=(1.75, .95, 2.15), wrL=(2.3, .65, .42), hdL=V(.35, -.75, -.25), elR=(-1.15, 1.0, 2.1), wrR=(-1.7, .35, .42), hdR=V(-.45, -.7, -.25), legL=(.48, -.1, .75), knL=(1.35, -2.4, 1.25), anL=(2.0, -4.9, .45), ftL=V(.35, -.8, .35), legR=(-.48, -.1, .75), knR=(-1.5, -1.6, 3.0), anR=(-2.0, -3.1, .45), ftR=V(-.25, -1, 0), front=V(0, -1, 0)); J["headM"] = at(.12, .32, 5.12) @ rz(-10) @ rx(2); skeleton4(p, J)
    wx = (226, 204, 164); C = at(-4.4, -1.3, 0) @ Matrix.Diagonal((.6, .6, .84, 1)); p.lathe([(1.36, .02), (1.30, .14), (1.02, .22), (.74, .30), (.62, .50), (.585, 1.0), (.56, 1.7), (.55, 2.35), (.61, 2.48), (.55, 2.58), (.40, 2.50), (.05, 2.44)], C, n=16, col=wx, mat="Wax", smooth=True, rough=.07)  # 굵은 초: 밑에 고인 촛농 · 녹아 말린 테
    for a, l in ((.3, 1.5), (1.4, .8), (2.3, 1.95), (3.5, 1.1), (4.4, 1.75), (5.5, .9)): q, r = resample([V(math.cos(a) * .50, math.sin(a) * .50, 2.52), V(math.cos(a) * .64, math.sin(a) * .64, 2.36), V(math.cos(a + .05) * .63, math.sin(a + .05) * .63, 2.4 - l * .6), V(math.cos(a + .08) * .655, math.sin(a + .08) * .655, 2.44 - l), V(math.cos(a + .08) * .64, math.sin(a + .08) * .64, 2.28 - l)], [.12, .13, .10, .165, .05], .16); p.tube([C @ v for v in q], r, sides=7, col=tint(wx, U(p, .96, 1.06)), mat="Wax", smooth=True)
    q, r = resample([V(0, 0, 2.4), V(.03, 0, 2.75), V(-.10, 0, 3.0)], [.05, .05, .035], .12); p.tube([C @ v for v in q], r, sides=5, col=DARK, mat="Dark")


# ════════ 61~72 라르카즈의 미로 ════════
BRK, BRS = (128, 98, 92), (140, 118, 104)  # 붉은 벽돌 · 누르스름한 기둥돌
@prop(541)
def BrickPlinth(p):  # 61 벽 밑 큰 벽돌돌 한 줄(길이 15, 높이 3.4)
    x = -7.5
    for w in (3.6, 4.0, 3.5, 3.9): blk(p, x + w / 2, -.3, -.4, w * .985, 2.4, U(p, 3.6, 3.9), col=BRK, cuts=6, ro=.2, bev=.14, dep=(.02, .1)); x += w
@prop(542)
def TorchPier(p):  # 62 횃불 벽기둥(폭 6, 앞으로 3.6, 높이 19). 뒤 = y 0
    B = lambda z, w, d, h, **k: blk(p, 0, -d / 2 + .3, z, w, d, h, col=BRS, **dict(dict(cuts=6, bev=.10, dep=(.01, .07)), **k)); B(-.4, 7.0, 4.6, 2.2); z = 1.7
    for h in (3.5, 3.4, 3.5, 3.3): B(z, 5.2, 3.6, h * .99); z += h
    B(z, 6.0, 4.1, .9, bev=.2); B(z + .8, 5.4, 3.7, .7, bev=.2); B(z + 1.4, 6.6, 4.5, 1.0, bev=.24); B(z + 2.3, 7.8, 5.2, 1.7, bev=.16)
@prop(543, False)
def TorchIron(p):  # 62 벽 횃불(받침쇠와 홰, 높이 6). 벽 = y 0, 불자리 = (0, -2.0, 4.7)
    c = (86, 80, 80); p.chunk((1.1, .24, 3.4), at(0, -.12, 1.4), cuts=3, depth=(.01, .06), bevel=.12, jit=.03, base=False, col=c, mat="Iron"); q, r = resample([V(0, -.2, 2.5), V(0, -1.1, 2.7), V(0, -1.75, 2.45)], [.16, .15, .15], .3); p.tube(q, r, sides=6, col=c, mat="Iron")
    for a in ([V(0, -.2, .4), V(0, -.9, .6), V(0, -1.25, 1.2), V(0, -.95, 1.75), V(0, -.55, 1.55), V(0, -.65, 1.2)], [V(0, -1.25, 1.2), V(0, -1.55, 1.8), V(0, -1.7, 2.4)]): q, r = resample(a, [.14] * len(a), .22); p.tube(q, r, sides=6, col=c, mat="Iron", smooth=True)
    M = at(0, -1.95, 2.4) @ rx(11); p.lathe([(.42, -.35), (.46, -.1), (.46, .25), (.42, .4)], M, n=10, col=c, mat="Iron"); bark(p, [M @ V(0, 0, -2.6), M @ V(.03, 0, -.6), M @ V(0, 0, 1.6)], [.24, .30, .36], 8, (104, 76, 54), knot=.08); p.lathe([(.40, 1.5), (.62, 1.75), (.66, 2.0)], M, n=8, col=c, mat="Iron"); [p.tube([M @ (DIR(a) * .60 + V(0, 0, 1.8)), M @ (DIR(a) * .74 + V(0, 0, 2.5)), M @ (DIR(a) * .62 + V(0, 0, 3.0))], [.10, .09, .04], sides=5, col=c, mat="Iron") for a in [TAU * k / 6 for k in range(6)]]; p.lathe([(.70, 2.28), (.80, 2.35), (.70, 2.45)], M, n=12, col=c, mat="Iron"); p.lathe([(0.001, 2.4), (.5, 2.2), (.45, 1.7)], M, n=8, col=(46, 38, 36), mat="Cloth")
@prop(544, False)
def BrickRib(p):  # 자리 12 통로를 가로지르는 돌 아치(폭 30, 두께 4, 밑 = z 0 에서 꼭대기 10.6)
    n = 13; a_, b_ = 13.0, 9.2
    for i in range(n): t = math.pi * (i + .5) / n; x, z = math.cos(t) * a_, math.sin(t) * b_; nx, nz = math.cos(t) / a_, math.sin(t) / b_; k = math.degrees(math.atan2(nx, nz)); L_ = math.pi * math.sqrt((a_ * a_ + b_ * b_) / 2) / n * (1.14 if .25 < i / n < .75 else .98); p.chunk((L_, 4.2, 3.0), at(x, 0, z) @ ry(k), cuts=3, depth=(.02, .09), bevel=.12, rough=0, jit=.05, base=False, col=tint(BRS, U(p, .84, 1.02)))
@prop(545, False)
def Portcullis(p):  # 63 쇠창살 문(폭 16.4, 높이 23). 밑 끝 = z 0
    c = (112, 82, 72)
    for i in range(7): x = -7.2 + i * 2.4; p.chunk((.72, .55, 21.4), at(x, 0, 12.2), cuts=2, depth=(.005, .03), bevel=.14, jit=.03, base=False, col=tint(c, U(p, .88, 1.1)), mat="Iron"); p.lathe([(0.002, 0), (.50, 1.15), (.36, 1.7), (.30, 1.9)], at(x, 0, 0) @ rz(45), n=4, col=tint(c, 1.1), mat="Iron")
    for k in range(7): z = 3.2 + k * 3.1; p.chunk((16.4, .5, .70), at(0, -.34, z), cuts=2, depth=(.005, .03), bevel=.14, jit=.03, base=False, col=tint(c, U(p, .88, 1.1)), mat="Iron"); [rivet(p, -7.2 + i * 2.4, -.62, z, .16) for i in range(7)]
@prop(560)
def HallArch(p): arch4(p, 16.0, 23.4, 4.6, 4.8, 9, (124, 108, 98), imp=True)  # 자리 15 쇠창살이 내려오는 누런 돌 아치(뚫린 데 폭 16, 높이 23.4)
@prop(546)
def HiddenFrame(p):  # 64 숨은 문틀(뚫린 데 폭 10, 높이 15)
    for s in (-1, 1): z = -.4; [blk(p, s * 6.35, 0, a, 2.9 + U(p, -.1, .2), 4.6, h * .99, col=(122, 106, 96), cuts=8, bev=.10, dep=(.02, .1), ro=.24) for a, h in ((-.4, 5.6), (5.1, 4.8), (9.8, 5.4))]
    blk(p, 0, 0, 15.1, 16.6, 5.0, 2.8, col=(122, 106, 96), cuts=9, bev=.12, dep=(.02, .09), ro=.24)
@prop(547)
def BossFrame(p):  # 65 보스방 돌문 틀(뚫린 데 폭 22, 높이 27)
    c = (116, 108, 112)
    for s in (-1, 1): [blk(p, s * (13.4 + (.35 if k == 0 else 0)), 0, a, 4.8 + (.8 if k == 0 else 0), 6.0 + (.7 if k == 0 else 0), h * .99, col=c, cuts=8, bev=.10, dep=(.01, .08), ro=.24) for k, (a, h) in enumerate(((-.4, 6.8), (6.3, 5.4), (11.6, 5.3), (16.8, 5.3), (22.0, 5.2)))]
    for x, w in ((-10.9, 10.6), (0, 11.2), (10.9, 10.6)): blk(p, x, 0, 27.0, w * .99, 6.8, 4.6, col=c, cuts=8, bev=.11, dep=(.01, .08), ro=.24)
BP = [[(.45, 1), (.45, .90), (.185, .80), (0, .80)], [(.765, 1), (.765, .86), (.215, .653), (0, .653)], [(.54, .76), (.82, .647)], [(.38, .70), (.65, .585)], [(1, .713), (.385, .474), (0, .474)], [(.385, .474), (.385, .266), (0, .266)], [(.385, .266), (.56, .194)], [(1, .481), (.735, .377), (.735, .27)], [(1, .358), (.56, .194), (.115, 0)], [(1, .294), (.25, 0)], [(1, .232), (.40, 0)], [(1, .128), (.665, 0)]]
def bossleaf(p, s):  # 문짝(폭 11, 높이 27). 돌쩌귀 = x 0, s = 뻗는 방향. 홈 속 빛 = Glow
    W_, H = 11.0, 26.9; x0, x1, z0, z1 = 1.35, 9.9, 1.4, 25.6; L_ = [[(x0 + u * (x1 - x0), z0 + v * (z1 - z0)) for u, v in q] for q in BP] + [[(x0, z0), (x1, z0), (x1, z1), (x0, z1), (x0, z0)]]
    def f(X, Z): u = X * s + W_ / 2 if s > 0 else -X + W_ / 2; D = np.min([seg2(u, Z, q, .19) for q in L_], axis=0); e = np.minimum.reduce([u, W_ - u, Z, H - Z]); ch = np.sin(Z * 1.7 + 1) * np.sin(Z * .63 + u); return (.95 - .42 * sst(.10, -.10, D)) * sst(-.02, .22, e - .10 * (ch > .8))
    M = at(s * W_ / 2, .15, 0); relief(p, W_, H, f, .13, 3000, (126, 116, 114), M=M); p.raw("Rock", [M @ V(a * W_ / 2, .9, b) for a, b in ((1, 0), (-1, 0), (-1, H), (1, H))], [[0, 1, 2, 3]], [(96, 90, 92)]); [p.raw("Rock", [M @ V(*q) for q in Q], [[0, 1, 2, 3]], [(110, 102, 102)]) for Q in ([(-W_ / 2, 0, 0), (-W_ / 2, 0, H), (-W_ / 2, .9, H), (-W_ / 2, .9, 0)], [(W_ / 2, .9, 0), (W_ / 2, .9, H), (W_ / 2, 0, H), (W_ / 2, 0, 0)])]
    for q in L_: ribbon(p, [(s * a, b) for a, b in q], [.10] * len(q), -.42, 1.0, col=(255, 116, 44))
@prop(548)
def BossLeafL(p): bossleaf(p, 1)
@prop(549)
def BossLeafR(p): bossleaf(p, -1)
@prop(550)
def IronBrazier(p):  # 66 쇠 화로(지름 9, 높이 9.6). 불자리 = (0, 0, 6.0)
    c = (84, 78, 80); rg = lambda r, z, h, t: p.lathe([(r - t, z), (r, z), (r + .06, z + h), (r - t, z + h), (r - t, z)], n=24, col=c, mat="Iron")
    for r, z, h in ((3.55, 6.3, .8), (3.1, 4.0, .8), (2.75, 2.9, .5)): rg(r, z, h, .26)
    p.lathe([(0.001, 2.5), (1.6, 2.6), (2.6, 3.0)], n=20, col=tint(c, .8), mat="Iron")
    for a in (-90, 30, 150): d = DIR(math.radians(a)); q, r = resample([d * 4.6 + V(0, 0, .16), d * 3.7 + V(0, 0, .22), d * 3.05 + V(0, 0, 1.4), d * 3.15 + V(0, 0, 3.4), d * 3.75 + V(0, 0, 6.6), d * 4.35 + V(0, 0, 8.6), d * 4.95 + V(0, 0, 9.3), d * 5.45 + V(0, 0, 8.9), d * 5.3 + V(0, 0, 8.2)], [.34, .38, .40, .38, .36, .34, .32, .30, .26], .45); p.tube(q, r, sides=6, col=c, mat="Iron")
    for i in range(34): a, r = U(p, 0, TAU), 2.5 * math.sqrt(p.R.random()); hot = p.R.random() < .3; p.chunk((U(p, .6, 1.1), U(p, .5, .8), U(p, .4, .7)), at(math.cos(a) * r, math.sin(a) * r, 4.2 - r * .15 + U(p, -.1, .3)) @ rz(U(p, 0, 360)) @ rx(U(p, -30, 30)), cuts=4, depth=(.05, .2), bevel=.1, jit=.08, rough=0, base=False, col=(255, 120, 44) if hot else (62, 56, 56), mat="Glow" if hot else "Rock")
    for a in (20, 95, 160, 250, 310): d = DIR(math.radians(a)); bark(p, [d * 2.3 + V(0, 0, 4.3), d * .9 + V(0, 0, 5.5), -d * .25 + V(0, 0, 6.6)], [.44, .42, .34], 7, (96, 62, 42), knot=.08, cap=(170, 110, 64))
def heap4(p, W_, D_, H_, n, k=1.0, wall=False, bones=30, fine=.35):  # 해골 산: 뒤로 갈수록 높음
    hz = lambda x, y: H_ * max(0, 1 - abs(x / (W_ / 2)) ** 2.0) * (max(0, min(1, (y + D_ / 2) / D_)) ** .8 if wall else max(0, 1 - (y / (D_ / 2)) ** 2)); m = 14; g = [[V(lerp(-W_ / 2, W_ / 2, i / m), lerp(-D_ / 2, D_ / 2, j / m), 0) for j in range(m + 1)] for i in range(m + 1)]
    for i in range(m + 1):
        for j in range(m + 1): g[i][j].z = max(-.3, hz(g[i][j].x, g[i][j].y) - .95 * k)
    BF = [[i * (m + 1) + j, (i + 1) * (m + 1) + j, (i + 1) * (m + 1) + j + 1, i * (m + 1) + j + 1] for i in range(m) for j in range(m) if max(g[i][j].z, g[i + 1][j].z, g[i + 1][j + 1].z, g[i][j + 1].z) > .55 * k]
    p.raw("Bone", [q for r in g for q in r], BF, [(96, 84, 66)] * len(BF), True); done = []
    for _ in range(n * 90):
        if len(done) >= n: break
        x, y = U(p, -W_ / 2, W_ / 2), U(p, -D_ / 2, D_ / 2 * (.96 if wall else 1)); z = hz(x, y)
        if z < .3 * k: continue
        q = V(x, y, z)
        if any((q - o).length < 1.10 * k for o in done): continue
        done.append(q); gx = (hz(x + .3, y) - hz(x - .3, y)) / .6; gy = (hz(x, y + .3) - hz(x, y - .3)) / .6; yaw = math.degrees(math.atan2(-gx, gy if gy else .01)) * .45 + U(p, -34, 34); skull4(p, Matrix.Translation(q + V(0, 0, .22 * k)) @ rz(-yaw) @ rx(U(p, -46, -8)) @ ry(U(p, -26, 26)), k * U(p, .80, .98), .5 if y < -D_ / 2 + D_ * fine else 0)
    for _ in range(bones):
        x, y = U(p, -W_ * .52, W_ * .52), U(p, -D_ * .56, D_ * .4); z = max(.25 * k, hz(x, y) + .25 * k); a, t = U(p, 0, TAU), U(p, -.5, .6); d = V(math.cos(a) * math.cos(t), math.sin(a) * math.cos(t), abs(math.sin(t))) * U(p, 1.5, 2.6) * k; stamp(p, "boneL", _bone(70), Matrix.Translation(V(x, y, z) - d * .5) @ d.to_track_quat("Z", "Y").to_matrix().to_4x4() @ Matrix.Diagonal((.30 * k, .30 * k, d.length / 10, 1)))
@prop(551)
def SkullHeap(p): heap4(p, 11, 9, 5.6, 58, 1.0, bones=26, fine=.22)  # 68 해골 더미(폭 12, 높이 7)
@prop(552)
def SkullMount(p): heap4(p, 25, 19, 14.0, 88, 1.62, True, 34, .16)  # 자리 14 벽을 덮은 해골 산 한 덩이(폭 25, 높이 15). 뒤 = +Y. 둘셋을 겹쳐 세움
def circle4(X, Z):  # 소환진: 겹친 고리 · 여덟 둥근 표 · 사이를 잇는 활 모양(별 모양은 안 씀)
    r, a = np.hypot(X, Z), np.arctan2(Z, X); ln = lambda d, w: sst(w, w * .4, np.abs(d)); H = np.maximum.reduce([ln(r - 12.1, .20), ln(r - 11.3, .13), ln(r - 7.6, .17), ln(r - 3.1, .17), ln(r - 2.5, .10)])
    for k in range(8): t = TAU * k / 8; cx, cz = math.cos(t) * 9.45, math.sin(t) * 9.45; d = np.hypot(X - cx, Z - cz); H = np.maximum(np.where(d < 1.62, 0, H) if False else H, ln(d - 1.45, .15)); H = np.maximum(H, sst(.42, .22, d)); u, v = math.cos(t + TAU / 16), math.sin(t + TAU / 16); H = np.maximum(H, ln(np.hypot(X - u * 7.4, Z - v * 7.4) - 2.95, .11) * (r < 7.6) * (r > 3.1)); H = np.maximum(H, ln(-seg2(X, Z, [(u * 7.9, v * 7.9), (u * 11.1, v * 11.1)], 0) * -1, .10))
    for k in range(24): t = TAU * (k + .5) / 24; H = np.maximum(H, sst(.15, .06, np.abs((r - 11.7) * 1.0)) * (np.abs(np.angle(np.exp(1j * (a - t)))) < .035))
    return H
@prop(553, False)
def CircleStone(p):  # 69 중간 보스 마법진(지름 28, 높이 .5). 새긴 줄 = Glow
    tier(p, 12.6, 14.2, -.5, .50, 17, STONE, jit=.05, bev=.16); n = 64; vs = [V(0, 0, .30)] + [V(math.cos(TAU * i / n) * 12.7, math.sin(TAU * i / n) * 12.7, .30) for i in range(n)]; p.raw("Rock", vs, [[0, 1 + i, 1 + (i + 1) % n] for i in range(n)], [STONE] * n)
    L_ = [(arc(0, 0, r, 0, 360, m), w) for r, w, m in ((12.1, .17, 56), (11.3, .10, 56), (7.6, .14, 40), (3.1, .14, 24), (2.5, .08, 24))] + [(arc(math.cos(TAU * k / 8) * 9.45, math.sin(TAU * k / 8) * 9.45, 1.45, 0, 360, 16), .12) for k in range(8)] + [([(math.cos(TAU * (k + .5) / 8) * q, math.sin(TAU * (k + .5) / 8) * q) for q in (7.9, 11.1)], .08) for k in range(8)]
    for k in range(8): t = TAU * (k + .5) / 8; q = [(math.cos(t) * 7.4 + math.cos(t + math.pi + g) * 2.95, math.sin(t) * 7.4 + math.sin(t + math.pi + g) * 2.95) for g in np.linspace(-1.28, 1.28, 13)]; L_.append((q, .09))
    M = at(0, 0, .355) @ rx(-90); [ribbon(p, q, [w] * len(q), 0, 1.0, M=M, col=(210, 44, 40)) for q, w in L_]; [ribbon(p, arc(math.cos(TAU * k / 8) * 9.45, math.sin(TAU * k / 8) * 9.45, .18, 0, 360, 8), [.16] * 9, 0, 1.0, M=M, col=(210, 44, 40)) for k in range(8)]
@prop(554)
def GemAltar(p):  # 70 붉은 보석 제단(지름 13.4, 높이 4.6). 보석 자리 = (0, 0, 8.4)
    tier(p, 5.4, 6.7, -.4, 1.15, 9, STONE, jit=.05, bev=.2); p.lathe([(5.9, 1.0), (5.75, 1.25), (5.55, 1.5), (5.5, 3.1), (5.7, 3.3)], n=36, col=STONE); tier(p, 4.1, 6.0, 3.0, 4.55, 8, STONE, off=.2, jit=.04, bev=.22); q = cells(p, [(math.cos(TAU * i / 24) * 4.05, math.sin(TAU * i / 24) * 4.05) for i in range(24)], 4, .08, .9); [prism(p, [(v.x, v.y) for v in pl], 3.0, 4.36 + U(p, -.03, .03), .10, tint(STONE, U(p, .95, 1.06))) for _, pl in q]
    for i in range(6):
        a = 60 * i - 90; M = rz(a + 90) @ at(0, -5.72, 0); p.chunk((2.6, .7, 2.5), M @ at(0, 0, 2.05), cuts=3, depth=(.01, .05), bevel=.14, jit=.02, taper=.84, base=False, col=tint(STONE, 1.05)); strip(p, [(-.72, 2.72), (.72, 2.72), (0, 1.42)], .20, .12, -.36, M, tint(STONE_L, 1.0), close=True)
        M2 = rz(a + 120); q = [(math.sin(t) * 5.52, -math.cos(t) * 5.52) for t in np.linspace(-.24, .24, 9)]
        for sg in (-1, 1): sp = [(sg * (.35 + .55 * math.cos(math.radians(g)) * (1 - g / 620) + .55), 2.25 + .55 * math.sin(math.radians(g)) * (1 - g / 620)) for g in range(-90, 330, 35)]; vs = [M2 @ V(x, -math.sqrt(max(0, 5.60 ** 2 - x * x)), z) for x, z in sp]; p.tube(vs, .11, sides=5, col=tint(STONE_L, .95), mat="Rock", smooth=True)
@prop(555, False)
def RedGem(p):  # 70 붉은 보석 「절제된 소망」(높이 4.4). 가운데 = 원점
    n = 6; R_ = [(0.001, 2.15), (.52, 2.12), (1.22, 1.22), (1.34, -.55), (.72, -1.62), (0.001, -2.2)]; W6 = [U(p, .86, 1.12) for _ in range(n)]; vs = [V(math.cos(TAU * (j + .25) / n) * r * W6[j], math.sin(TAU * (j + .25) / n) * r * W6[j] * .84, z + (U(p, -.14, .14) if 0 < i < 5 else 0)) for i, (r, z) in enumerate(R_) for j in range(n)]; fs, cs = [], []
    for i in range(5):
        for j in range(n): k = (j + 1) % n; a, b, c, d = i * n + j, i * n + k, (i + 1) * n + k, (i + 1) * n + j; T_ = [[a, d, c], [a, c, b]] if 0 < i < 4 else ([[a, d, c]] if i == 0 else [[a, d, b]]); T_ = [t if (vs[t[1]] - vs[t[0]]).cross(vs[t[2]] - vs[t[0]]).dot(vs[t[0]] + vs[t[1]] + vs[t[2]]) > 0 else t[::-1] for t in T_]; fs += T_; cs += [mix((150, 8, 24), (255, 116, 126), p.R.random() ** 1.6)] * len(T_)
    p.raw("Gem", vs, fs, cs)
def gem4(t): f = _pb.fbm(t.p, 1.1, 2, 1); g = _pb.ss(-1.6, 1.8, t.p[:, 2]); return t.c * (.72 + .45 * g + .25 * f)[:, None], 0 * f
_pb.PAINT.update(Gem=gem4); MATS.update(Gem=.1)
@prop(556)
def MazeMap(p):  # 71 널판에 못 박은 미로 지도(폭 12.6, 높이 9.4). 뒤 = +Y
    for i in range(5): plank(p, V(-6.2 + U(p, -.3, .3), .15, 1.0 + i * 1.85), V(6.2 + U(p, -.3, .3), .15, 1.0 + i * 1.85 + U(p, -.08, .08)), .55, 1.82, (126, 92, 60), roll=90) if False else p.chunk((12.4 + U(p, -.6, .6), .6, 1.82), at(U(p, -.15, .15), .2, 1.0 + i * 1.85) @ ry(U(p, -1, 1)), cuts=5, depth=(.005, .04), bevel=.10, jit=.05, base=False, col=tint((126, 92, 60), U(p, .85, 1.12)), mat="Wood")
    p.cloth(lambda u, v: V(lerp(-4.9, 4.9, u) + .15 * math.sin(v * 7), -.24 - .10 * math.sin(u * 7) * math.sin(v * 6) - (.45 * max(0, .12 - v) * 6 if u > .7 else 0), lerp(9.0, .75, v) + .12 * math.sin(u * 8)), 12, 11, col=(236, 190, 156), th=.05, ragged=.22, mat="Pic"); [p.tube([V(x, -.2, z), V(x + .1, -.95, z + .12)], .15, sides=6, col=FE_L, mat="Iron") or p.lathe([(0.001, 0), (.42, .02), (.36, .2), (0.001, .26)], at(x + .1, -.92, z + .12) @ rx(90), n=9, col=(120, 124, 134), mat="Iron") for x, z in ((-4.4, 8.4), (4.3, 8.5), (-4.3, 1.4), (4.4, 1.3))]
def mappic():
    w, h = 660, 560; rg = np.random.default_rng(6); I = np.full((h, w, 3), (206, 168, 116), np.float32); n = cv2_.GaussianBlur(rg.standard_normal((h, w)).astype(np.float32), (0, 0), 22); n2 = cv2_.GaussianBlur(rg.standard_normal((h, w)).astype(np.float32), (0, 0), 5); I *= (1 + n * 3.2 + n2 * .7)[:, :, None]; Y, X = np.mgrid[0:h, 0:w]; e = np.minimum.reduce([X, w - X, Y, h - Y]); I *= (.62 + .38 * np.clip(e / 90, 0, 1))[:, :, None]; I = I.clip(0, 255).astype(np.uint8).copy(); c = (92, 62, 38); R = random.Random(8); G9 = 11; s_ = 36; ox, oz = (w - G9 * s_) // 2, (h - G9 * s_) // 2; vis = {(5, 10)}; st = [(5, 10)]; op = set()
    while st:
        a, b = st[-1]; o = [(a + i, b + j) for i, j in ((1, 0), (-1, 0), (0, 1), (0, -1)) if 0 <= a + i < G9 and 0 <= b + j < G9 and (a + i, b + j) not in vis and not (4 <= a + i <= 6 and 4 <= b + j <= 6)]
        if not o: st.pop(); continue
        q = R.choice(o); op.add(frozenset(((a, b), q))); vis.add(q); st.append(q)
    for a in range(G9):
        for b in range(G9):
            if 4 <= a <= 6 and 4 <= b <= 6: continue
            for i, j in ((1, 0), (0, 1), (-1, 0), (0, -1)):
                q = (a + i, b + j)
                if frozenset(((a, b), q)) in op: continue
                x0, y0 = ox + a * s_, oz + b * s_; A, B = {(1, 0): ((x0 + s_, y0), (x0 + s_, y0 + s_)), (-1, 0): ((x0, y0), (x0, y0 + s_)), (0, 1): ((x0, y0 + s_), (x0 + s_, y0 + s_)), (0, -1): ((x0, y0), (x0 + s_, y0))}[i, j]; cv2_.line(I, A, B, c, 5, cv2_.LINE_AA)
    cx, cy = ox + int(5.5 * s_), oz + int(5.5 * s_); cv2_.polylines(I, [np.array([(cx + math.cos(TAU * k / 6) * 48, cy + math.sin(TAU * k / 6) * 48) for k in range(6)], np.int32)], True, (150, 40, 30), 6, cv2_.LINE_AA); return cv2_.convertScaleAbs(I, alpha=1.3)
@prop(557, False)
def BullSkull(p):  # 자리 16 벽에 건 황소 머리뼈(뿔 폭 13). 벽 = +Y(y 0), 가운데 = z 0
    sculpt(p, (), [(0, at(0, -1.2, .9), (1.55, 1.25, 1.30), 0, 0, .1), (1, at(0, -1.9, -1.2) @ rx(-14), (.86, .72, 2.1), .4, 0, .6), (1, at(0, -2.3, -3.1) @ rx(-14), (.78, .55, .62), .3, 0, .3), (0, at(-1.35, -1.2, .35), (.5, .8, .42), 0, 0, .3), (0, at(1.35, -1.2, .35), (.5, .8, .42), 0, 0, .3), (0, at(-1.12, -2.05, .15) @ ry(18), (.44, .62, .50), 0, 1, .1), (0, at(1.12, -2.05, .15) @ ry(-18), (.44, .62, .50), 0, 1, .1), (0, at(-.32, -2.9, -3.0) @ ry(12), (.22, .5, .62), 0, 1, .06), (0, at(.32, -2.9, -3.0) @ ry(-12), (.22, .5, .62), 0, 1, .06)], h=.14, k=.15, tris=1100, mat="Bone", col=(190, 170, 138), bump=.05, bf=.6, zcut=None); [p.ball((s * 1.02, -1.85, .15), .36, col=(30, 24, 22), mat="Dark", sub=1) for s in (-1, 1)]
    for s in (-1, 1): q, r = resample([V(s * 1.1, -1.0, 1.6), V(s * 2.7, -1.3, 2.1), V(s * 4.7, -1.9, 1.9), V(s * 6.1, -2.4, 3.0), V(s * 6.5, -2.6, 4.7)], [.78, .70, .56, .36, .05], .6); p.tube(q, [a * (1 + .05 * math.sin(i * 2.2)) for i, a in enumerate(r)], sides=9, col=(120, 98, 74), mat="Bone", smooth=True)
@prop(558)
def GoatPoleFoot(p): bark(p, [V(0, 0, -.4), V(.08, 0, 1.6), V(-.03, 0, 3.4), V(0, 0, 5.2)], [.42, .36, .34, .33], 9, (112, 88, 62), knot=.08); [p.stone(r, at(x, y, r * .3), flat=.7, col=BRS) for r, x, y in ((.8, .8, -.4), (.65, -.7, .5), (.6, -.3, -.9), (.45, .5, .9))]  # 67 염소 머리 장대의 아래 막대(높이 5)
def cavef(X, Z): pass
@prop(559, False)
def CaveShell(p):  # 자리 16 돌문 안쪽 토굴 껍질(안쪽 폭 58, 깊이 52, 높이 34). 앞(-Y)이 트임, 안쪽을 봄
    nu, nv = 56, 26; vs, fs = [], []; o = 7.3
    for i in range(nu + 1):
        a = math.radians(lerp(-62, 242, i / nu))
        for j in range(nv + 1):
            t = j / nv; e = t * math.pi / 2; w = 29 * (math.cos(e) ** .55); d = 26 * (math.cos(e) ** .55); x, y, z = math.cos(a) * w, math.sin(a) * d, 34 * math.sin(e) ** .85; q = V(x, y, z); n = V(x / 29, y / 26, z / 34).normalized(); k = 3.4 * noise.noise(q * .085 + V(o, 0, 0)) + 2.0 * noise.noise(q * .19 + V(0, o, 0)) + .9 * noise.noise(q * .45); f = noise.noise(V(math.cos(a) * 3, math.sin(a) * 3, 0) * 2.1 + V(0, 0, z * .03)); k -= 1.8 * max(0, f) * (1 - t); vs.append(q + n * k)
    for i in range(nu):
        for j in range(nv): a, b = i * (nv + 1) + j, (i + 1) * (nv + 1) + j; fs.append([a, a + 1, b + 1, b])
    A, B, C = (vs[fs[len(fs) // 2][k]] for k in range(3)); fs = fs if (B - A).cross(C - A).dot(V(0, 0, 10) - A) > 0 else [f[::-1] for f in fs]; p.raw("Rock", vs, fs, [(134, 104, 88)] * len(fs), True); "pc" in p.__dict__ and p.pc[-1].update(kind="clay")


LOOK4.update({
    "EyeWall": dict(no=49), "EyePillar": dict(no=50, moss=.12, far=(18, 34, .7)), "SpikePlate": dict(no=51, rust=.7), "SpikeSet": dict(no=51, rust=.8, light=1.15), "ArrowHoles": dict(no=52), "ArrowBits": dict(no=51, see=52, rust=.5), "ArrowOne": dict(no=51, see=52, rust=.4, size=256), "AxeBeam": dict(no=53, rust=.8), "AxeSwing": dict(no=53, rust=.6, fit=.45), "ExitArch": dict(no=54, moss=.12, glow=((130, 214, 255), 3.6, .9)),
    "Hourglass": dict(no=25, see=55, rust=.7, moss=.08), "HourBottom": dict(see=55, fit=0, light=.8, dirt=0, streak=0, size=256), "HourTop": dict(see=55, fit=0, light=.8, dirt=0, streak=0, size=256), "TrialChest": dict(no=56, rust=.9, moss=.12), "TrialLid": dict(no=56, rust=.9, moss=.06), "FateRing": dict(no=57, size=1024), "FateSpokes": dict(no=57), "RustShackles": dict(no=59, rust=.9, moss=.12), "CellSkeleton": dict(no=60), "MazePost": dict(no=58, size=512, moss=.10), "AxeSlot": dict(no=58, size=1024, moss=.10, rust=.8), "StatueStandEyes": dict(fit=0, size=64), "StatueSitEyes": dict(fit=0, size=64),  # 눈은 Glow 만 씀(몸 = 굽는 도구가 요구하는 빈 조각 → floor4_kit 에서 버림)
   
    "BrickPlinth": dict(no=61), "TorchPier": dict(no=62), "TorchIron": dict(see=62, rust=.18, fit=0, light=.62), "BrickRib": dict(no=62), "Portcullis": dict(no=27, see=63, rust=.8), "HallArch": dict(no=62, light=.9), "HiddenFrame": dict(no=62, see=64, light=.85), "BossFrame": dict(no=65, glow=None), "BossLeafL": dict(no=65, glow=((255, 120, 50), .9, .7)), "BossLeafR": dict(no=65, glow=((255, 120, 50), .9, .7)), "IronBrazier": dict(see=66, rust=.25, fit=0, light=.66, glow=((255, 130, 50), 2.6, .7)),
    "SkullHeap": dict(no=68), "SkullMount": dict(no=68, size=1024), "CircleStone": dict(no=69, size=1024, glow=((220, 40, 36), .5, .7)), "GemAltar": dict(no=57, see=70, glow=None), "RedGem": dict(see=70, fit=0, ao=.2, dirt=0, streak=0, wear=.8, size=512, paint={}), "MazeMap": dict(see=71, fit=0, light=.80, paint={"Pic": pic(mappic(), -4.9, 4.9, .75, 9.0), "Rock": stone4}, rust=.1), "BullSkull": dict(no=68, see=72), "GoatPoleFoot": dict(no=67), "CaveShell": dict(no=61, size=1024, light=1.25, dirt=.2),
})
# ── 여기까지 4 ──


# ════════ 73~78 투기장 ════════  관중석은 가운데(원점)에서 본 한 조각 15도, 앞(+Y 쪽으로 멀어짐)
SAN = (176, 160, 138)
@prop(571)
def Stand(p):  # 73 관중석 한 조각(각 15도, 반지름 78~106, 단 넷 · 단마다 4.6 높이)
    c = (138, 132, 144)
    for t in range(4):
        r0, r1, z1 = 78 + t * 7, 85.4 + t * 7, 4.6 + t * 4.6; a = -7.5; ws = [U(p, .8, 1.2) for _ in range(3)]; q = 15 / sum(ws)
        for w in ws: b = a + w * q; wedge(p, r0, r1 + .4, math.radians(90 + a), math.radians(90 + b), z1 - 5.4, z1 + U(p, -.06, .06), tint(c, U(p, .88, 1.1)), jit=.08, bev=.26); a = b
@prop(572)
def StandStep(p):  # 73 관중석 사이 계단(폭 6.4, 단 여덟). 앞 = -Y, 자리 = 반지름 78 에서 시작
    for i in range(8): p.chunk((6.4, 3.9, 2.5), at(0, 79.6 + i * 3.5, 1.25 + i * 2.3), cuts=5, depth=(.01, .08), bevel=.14, rough=.18, jit=.03, base=False, col=tint((146, 140, 150), U(p, .9, 1.1)))
@prop(573, False)
def ArenaCap(p):  # 자리 17 벽 위 갓돌 한 조각(각 15도, 반지름 74.6~78.6, 높이 2.6)
    a = -7.5
    for w in (5.2, 4.7, 5.1): wedge(p, 74.2, 78.8, math.radians(90 + a), math.radians(90 + a + w), 0, 2.7, tint(SAN, U(p, .9, 1.08)), jit=.06, bev=.34); a += w
@prop(574)
def ArenaPost(p):  # 자리 17 벽기둥(폭 5, 앞으로 2.2, 높이 21.6)
    z = -.4
    for h, w in ((3.4, 6.2), (4.4, 5.0), (4.6, 5.1), (4.5, 4.9), (4.9, 5.1)): blk(p, U(p, -.06, .06), -.7, z, w, 3.6 + (w - 5) * .5, h * .99, col=SAN, cuts=7, bev=.11, dep=(.01, .08)); z += h
@prop(575)
def ArenaGate(p):  # 76 투기장 쇠문(뚫린 데 폭 14, 높이 19): 두꺼운 돌 아치 + 안쪽 아치. 창살은 따로
    c = (168, 160, 144); r, zs = 7.0, 12.0
    def mod(D, X, Y, Z): n = .30 * np.sin(X * .55 + 1) * np.sin(Z * .42 + 2) + .16 * np.sin(X * 1.3 + Z * .9); R2 = np.hypot(X, Z - 9.0); return np.maximum(D, np.where(Z > 9.0, R2 - 14.2, np.abs(X) - 14.2) + n)
    sculpt(p, (), [(1, at(0, 1.2, 11.6), (15.0, 3.4, 12.6), .6, 0, .1), (1, at(0, 0, 5.6), (r + 1.4, 8, 6.6), .1, 1, .1), (2, at(0, 0, zs) @ rx(90), (r + 1.4, r + 1.4, 8), .1, 1, .1)], h=.42, k=.1, tris=1500, mat="Rock", col=c, bump=.16, bf=.25, mod=mod, zcut=-.4, holes=[([V(-13.4, -2.2, 17.5), V(-11.2, -2.3, 14.6), V(-11.8, -2.3, 11.4), V(-9.9, -2.3, 8.4)], [.10, .34, .30, .08]), ([V(12.6, -2.2, 19.0), V(11.2, -2.3, 16.2), V(12.0, -2.3, 13.4)], [.08, .32, .08]), ([V(10.0, -2.3, 6.2), V(11.4, -2.3, 3.6), V(10.8, -2.3, .2)], [.08, .30, .22])])
    for s in (-1, 1): z = -.4; [blk(p, s * (r + .95), -.6, a, 2.0, 5.4, h * .98, col=tint(c, .96), cuts=5, bev=.14) for a, h in ((-.4, 4.4), (3.9, 4.0), (7.8, 4.4))]
    for i in range(9): a = math.radians(10 + i * 20); p.chunk((2.9, 5.4, 2.1), at(math.cos(a) * (r + .95), -.6, zs + math.sin(a) * (r + .95)) @ ry(90 - math.degrees(a)), cuts=5, depth=(.01, .08), bevel=.14, rough=.14, jit=.03, base=False, col=tint(c, U(p, .9, 1.05)))
@prop(576, False)
def ArenaBars(p):  # 76 투기장 창살(폭 15, 높이 20). 밑 = z 0
    c = (120, 84, 70)
    for i in range(5): x = -5.6 + i * 2.8; zt = 12.6 + math.sqrt(max(0, 7.6 ** 2 - x * x)); p.chunk((.95, .55, zt), at(x, 0, zt / 2), cuts=3, depth=(.005, .04), bevel=.14, jit=.04, base=False, col=tint(c, U(p, .88, 1.1)), mat="Iron")
    for z in (3.4, 9.0, 14.6): w = 15.2 if z < 12.6 else 2 * math.sqrt(7.6 ** 2 - (z - 12.6) ** 2); p.chunk((w, .5, 1.15), at(0, -.45, z), cuts=3, depth=(.005, .04), bevel=.14, jit=.04, base=False, col=tint(c, U(p, .9, 1.1)), mat="Iron"); [rivet(p, -5.6 + i * 2.8, -.75, z, .26) for i in range(5) if abs(-5.6 + i * 2.8) < w / 2 - .4]
def sword4(p, M, L=6.0, rust=.12): p.blade(L, .95, M, t=.13, col=(150, 148, 146), rust=rust, tip=.16, nick=.14); p.chunk((2.5, .42, .40), M @ at(0, 0, -.18), cuts=3, bevel=.14, jit=.04, base=False, col=(120, 92, 74), mat="Iron"); [p.ball((s * 1.25, 0, -.18), .26, M, col=(120, 92, 74), mat="Iron") for s in (-1, 1)]; p.tube([M @ V(0, 0, -.35), M @ V(0, 0, -1.75)], [.20, .17], sides=7, col=(92, 62, 46), mat="Rope"); p.ball((0, 0, -1.95), .32, M, col=(120, 92, 74), mat="Iron")
def spear4(p, M, L=9.5): p.stick(M @ V(0, 0, 0), M @ V(0, 0, L), .16, bend=.006, segs=5, col=(104, 72, 52), tip=.95, cap=OAK_D, mat="Wood"); q = M @ at(0, 0, L); p.lathe([(.20, -.8), (.26, -.2), (.18, .2)], q, n=7, col=FE_L, mat="Iron"); p.blade(2.1, .82, q, t=.13, col=(146, 142, 140), rust=.4, tip=.7, nick=.12)
def shield4(p, M, R_=2.5): disc(p, (0, 0, 0), R_ * .93, -.13, .13, 6, OAK, M); p.tube([M @ V(math.cos(TAU * i / 20) * R_, math.sin(TAU * i / 20) * R_, 0) for i in range(21)], .20, sides=6, col=(124, 106, 98), mat="Iron", caps=False); p.lathe([(.85, .12), (.82, .3), (.5, .62), (0.001, .75)], M, n=12, col=(150, 142, 136), mat="Iron", smooth=True)
@prop(577)
def SandWeapons(p):  # 77 모래에 박힌 무기(폭 16)
    p.ground_patch(7.8, 1.7, col=(196, 168, 128), n=30, rings=6, mat="Snow", squash=.72); D_ = lambda x, y, z, a, b, k: at(x, y, z) @ rz(a) @ ry(b) @ rx(180)
    sword4(p, at(-5.6, -.6, 5.6) @ ry(-28) @ rx(180), 6.0); sword4(p, at(-2.8, .8, 8.0) @ ry(-13) @ rx(180), 6.6); sword4(p, at(2.6, .2, 9.0) @ ry(16) @ rx(180), 7.4); sword4(p, at(6.6, 1.0, 5.8) @ ry(38) @ rx(180), 5.8); spear4(p, at(.2, .8, .6) @ ry(-11), 9.4); p.stick(V(2.8, 1.8, .6), V(6.6, 2.2, 10.2), .17, bend=.01, segs=4, col=(104, 72, 52), cap=(160, 122, 84)); shield4(p, at(4.8, -2.4, 1.9) @ rz(14) @ rx(62), 2.4); shield4(p, at(.6, 2.6, 2.6) @ rz(-18) @ rx(70), 2.5); shield4(p, at(-2.6, -3.4, 1.0) @ rz(20) @ rx(34) @ ry(-12), 1.9); p.blade(3.8, .85, at(.8, -4.0, .75) @ rz(64) @ rx(88), t=.12, col=(150, 148, 146), rust=.3, tip=.4)
    [p.stone(r, at(x, y, r * .3 + .3), flat=.7, col=(150, 128, 104)) for r, x, y in ((.3, -1.0, -3.6), (.22, 3.2, -3.8), (.35, -6.0, -2.2))]
@prop(578)
def LooseSword(p): sword4(p, at(-3.0, 0, .30) @ rz(90) @ rx(-90) @ rz(90), 6.4)  # 자리 17 바닥에 누운 칼(길이 9)
@prop(579)
def LooseSpear(p): spear4(p, at(-6, 0, .3) @ ry(90), 10.0)  # 바닥에 누운 창(길이 12.5)
@prop(580)
def LooseShield(p): shield4(p, at(0, 0, .75) @ rx(9) @ ry(7), 2.7); p.stone(.5, at(.4, 1.9, .2), flat=.7, col=(140, 122, 102))
@prop(581)
def BronzeGong(p):  # 78 청동 징(폭 13, 높이 14)
    C = (126, 96, 66)
    for s in (-1, 1): post(p, V(s * 5.2, 0, .4), V(s * 5.0, 0, 13.6), 1.15, 1.15, C); post(p, V(s * 5.2, -2.7, .55), V(s * 5.2, 2.7, .55), 1.1, 1.0, C); [post(p, V(s * 5.2, y * 2.2, 1.0), V(s * 5.15, y * .5, 3.8), .6, .55, tint(C, .9)) for y in (-1, 1)]
    post(p, V(-6.6, 0, 12.2), V(6.6, 0, 12.2), 1.15, 1.0, C, bow=.12); post(p, V(-5.2, 0, 1.5), V(5.2, 0, 1.5), .8, .8, tint(C, .9))
    M = at(0, -.1, 6.7) @ rx(90) @ rx(0); p.lathe([(4.05, -.55), (4.15, .15), (3.75, .42), (3.55, .30), (2.6, .34), (2.45, .48), (2.25, .34), (1.1, .42), (.95, .95), (.55, 1.25), (0.001, 1.32)], M, n=30, col=(84, 124, 98), mat="Bronze", smooth=True); p.lathe([(0.001, -.5), (4.05, -.55)][::-1], M, n=30, col=(66, 92, 76), mat="Bronze")
    for s in (-1, 1): p.rope([V(s * 1.9, 0, 11.6), V(s * 2.05, -.62, 12.3), V(s * 1.95, 0, 12.95), V(s * 1.85, .55, 12.2), V(s * 1.9, .05, 11.5), V(s * 2.15, -.05, 10.0)], .17)
def bronze4(t): q = t.p + 7; f = _pb.fbm(q, .55, 4, 1); g = _pb.fbm(q, 2.6, 3, 2); r = _pb.ss(.02, .30, f + .3 * g); c = _pb.mx(t.c * (1 + .3 * g)[:, None], _F([.60, .40, .24]) * (.75 + .5 * g)[:, None], r * .85); c = _pb.mx(c, _F([.36, .62, .50]) + 0 * c, _pb.ss(.18, .42, -f + .25 * g) * .6); return c, .03 * f + .02 * g
_pb.PAINT.update(Bronze=bronze4); MATS.update(Bronze=.5)
@prop(582, False)
def StandArch(p):  # 자리 17 관중석 뒷벽의 검은 문(폭 9, 높이 13)
    arch4(p, 8.4, 12.6, 3.0, 2.2, 9, (138, 132, 144), imp=False); p.raw("Dark", [V(-4.4, .9, -.2), V(4.4, .9, -.2), V(4.4, .9, 13), V(-4.4, .9, 13)], [[0, 1, 2, 3]], [(8, 7, 10)])


# ════════ 79~90 뒤집힌 정원 ════════
GR_, GR_D, GR_L = (100, 122, 74), (70, 90, 58), (138, 150, 94); CLIF, CLIF_D = (156, 142, 114), (116, 98, 82); VIO4, VIO4_L = (124, 116, 186), (160, 152, 214); GAR = (156, 142, 162); VINE = (134, 146, 84)
def turf4(t):  # 잔디: 부드러운 풀빛 · 짧은 붓결 · 가장자리로 갈수록 어두운 술
    q = t.p; f = _pb.fbm(q, .22, 3, 1); g = _pb.fbm(q, .9, 3, 2); s_ = _pb.fbm(np.stack([q[:, 0] * 4.2 + q[:, 1] * 1.4, q[:, 1] * 1.6, q[:, 2] * .9], 1), 1, 2, 3); b = _pb.ss(.18, .42, s_); d = _pb.ss(-1.2, .1, q[:, 2] - t.p[:, 2].max() + .9) if False else 1; c = t.c * (.92 + .20 * f + .16 * g)[:, None]; c = _pb.mx(c, c * _F([1.26, 1.20, 1.02]), b * .55); so = _pb.ss(.10, .24, _pb.fbm(q, .105, 3, 8) + .25 * _pb.fbm(q, .6, 2, 9)); c = _pb.mx(c, _F([.46, .37, .27]) * (1 + .3 * g + .25 * s_)[:, None], so * .85); return _pb.mx(c, c * _F([.70, .80, .82]), _pb.ss(.12, .40, -g) * .5), .03 * b
_pb.PAINT.update(Turf=turf4); MATS.update(Turf=1)
def pond4(t): f = _pb.fbm(t.p, .16, 3, 5); g = _pb.fbm(np.stack([t.p[:, 0] * 1.6, t.p[:, 1] * .35, t.p[:, 2]], 1), 1, 3, 6); return t.c * (.86 + .22 * f + .20 * _pb.ss(.1, .5, g))[:, None], 0 * f  # 연못 · 물길(그림으로)
_pb.PAINT.update(Pond=pond4); MATS.update(Pond=1)
def turf(p, R_, z=0.0, h=.5, rag=.10, seed=1.0, tuftn=60, m=Matrix()):  # 풀 덮인 윗면: 가장자리가 들쭉날쭉하고 아래로 살짝 늘어짐
    n = 34; rg = 5; vs = [m @ V(0, 0, z + h)]; fs = []; rr = [R_ * (1 + rag * noise.noise(V(math.cos(TAU * i / n) * 1.7 + seed, math.sin(TAU * i / n) * 1.7, 0)) + U(p, -.02, .02)) for i in range(n)]
    for k in range(1, rg + 1): u = (.35, .65, .88, 1.0, 1.02)[k - 1]; zz = (h * .9, h * .7, h * .35, -.10, -min(2.4, .55 + R_ * .09))[k - 1]; vs += [m @ V(math.cos(TAU * i / n) * rr[i] * u, math.sin(TAU * i / n) * rr[i] * u, z + zz + (.22 * noise.noise(V(math.cos(TAU * i / n) * u * R_ * .2, math.sin(TAU * i / n) * u * R_ * .2, seed)) if k < 4 else (U(p, -.7, .25) if k == 5 else 0))) for i in range(n)]
    fs = [[0, 1 + i, 1 + (i + 1) % n] for i in range(n)]
    for k in range(rg - 1): fs += [[1 + k * n + i, 1 + (k + 1) * n + i, 1 + (k + 1) * n + (i + 1) % n, 1 + k * n + (i + 1) % n] for i in range(n)]
    p.raw("Turf", vs, fs, [tint(GR_, U(p, .96, 1.04)) for _ in fs], True); return rr
def fringe(p, R_, z, n, h=(.5, 1.0), out=.7, m=Matrix()):  # 가장자리로 삐져나온 풀
    for i in range(n): a = TAU * i / n + U(p, -.05, .05); d = DIR(a); q = d * R_ * U(p, .93, 1.0) + V(0, 0, z); [leaf(p, m @ (q + V(U(p, -.3, .3), U(p, -.3, .3), 0)), d * out + V(0, 0, U(p, .2, .9)) + V(-d.y, d.x, 0) * U(p, -.6, .6), V(0, 0, 1) - d * .3, U(p, *h), .13, tint(mix(GR_, GR_L, p.R.random()), 1.45)) for _ in range(3)]
def blades4(p, R_, n, z=0.0, h=(.5, 1.4), col=GR_, r0=0.0, w=.13, m=Matrix()):  # 풀포기
    for _ in range(n): a, r = U(p, 0, TAU), math.sqrt(U(p, (r0 / R_) ** 2, 1)) * R_; p.tuft((math.cos(a) * r, math.sin(a) * r, z), n=p.R.randint(4, 7), h=U(p, *h), m=m, col=tint(mix(col, GR_L, p.R.random() * .7), 1.6), spread=.32, w=w)
def rockcone(p, R_, H, z=-.6, rings=((1.0, 0, .46, 11), (.74, .30, .40, 8), (.42, .56, .44, 5)), col=CLIF, col2=CLIF_D):  # 섬 아래: 큰 바위가 켜켜이 좁아지며 매달림
    for k, (r, dz, h, n) in enumerate(rings):
        o = U(p, 0, 6)
        for i in range(n): a = o + TAU * i / n + U(p, -.12, .12); w = TAU * R_ * r / n * 1.22; hh = H * h * U(p, .8, 1.25); d = R_ * .62; p.chunk((w, d, hh), at(math.cos(a) * (R_ * r - d * .46), math.sin(a) * (R_ * r - d * .46), z - H * dz - hh * .46) @ rz(math.degrees(a) + 90) @ rx(U(p, 9, 20)) @ ry(U(p, -6, 6)), cuts=9, depth=(.03, .16), bevel=.08, rough=.22, jit=.06, taper=1.28, base=False, col=tint(mix(col, col2, k * .42), U(p, .86, 1.12)))
    p.chunk((R_ * .8, R_ * .8, H * .5), at(0, 0, z - H * .82), cuts=12, depth=(.05, .2), bevel=.08, rough=.24, taper=1.6, base=False, col=col2); p.chunk((R_ * 1.5, R_ * 1.5, H * .3), at(0, 0, z - H * .12), cuts=6, bevel=.05, rough=0, base=False, col=col2)
def roots4(p, n, R_, z, L, r=.42, col=(118, 92, 64), spread=.8, kids=2, a0=0, a1=TAU, sw=1.0, fine=9, top=1.0):  # 아래로 늘어지는 뿌리. top = 위로 더 뻗어 흙에 박히는 길이. fine = 한 줄기의 마디 수(크면 매끈하게 휨)
    for i in range(n):
        a = lerp(a0, a1, (i + U(p, .2, .8)) / n); d = DIR(a); q = d * R_ * U(p, .45, 1) + V(0, 0, z); l = L * U(p, .6, 1.15); s_ = V(-d.y, d.x, 0) * p.R.choice((-1, 1)) * U(p, .35, 1) * spread * sw; pts = [q + V(0, 0, top), q, q + d * l * .10 * spread + V(0, 0, -l * .25), q + d * l * .16 * spread + s_ * l * .12 + V(0, 0, -l * .52), q + d * l * .10 * spread - s_ * l * .08 + V(0, 0, -l * .78), q + d * l * .18 * spread + s_ * l * .05 + V(0, 0, -l)]; Q, Rr = resample(pts, [r, r, r * .8, r * .58, r * .36, r * .07], l / fine if fine > 9 else max(.7, l / 9)); bark(p, Q, Rr, 7 if fine > 9 else 6, tint(col, U(p, .86, 1.12)), knot=.04 if fine > 9 else .12, twist=.07 if fine > 9 else .15, caps=False)
        for _ in range(kids):
            j = p.R.randint(2, len(Q) - 3); e = V(U(p, -1, 1), U(p, -1, 1), U(p, -1.3, -.3)).normalized(); l2 = l * U(p, .18, .36)
            if fine > 9: e2 = V(-e.y, e.x, 0) * U(p, -.5, .5); Q2, R2 = resample([Q[j], Q[j] + e * l2 * .45 + V(0, 0, -.12 * l2), Q[j] + (e + e2) * l2 * .7 + V(0, 0, -.55 * l2), Q[j] + (e + e2 * .4) * l2 * .82 + V(0, 0, -1.0 * l2)], [Rr[j] * .55, Rr[j] * .42, Rr[j] * .26, .03], l2 * 1.3 / 9); bark(p, Q2, R2, 5, tint(col, U(p, .86, 1.1)), knot=.03, twist=.06, caps=False); continue
            bark(p, [Q[j], Q[j] + e * l2 * .5 + V(0, 0, -.1 * l2), Q[j] + e * l2 * .8 + V(0, 0, -.5 * l2)], [Rr[j] * .6, Rr[j] * .4, .03], 5, tint(col, U(p, .86, 1.1)), knot=.1, caps=False)
def violet(p, c, R_, n=5):  # 보랏빛 잎 덩이(거꾸로: 밑이 볼록). 덩이 목록을 돌려줌
    out = []
    for i in range(n): a = TAU * i / n + U(p, -.4, .4); r = R_ * (.0 if i == 0 else .62); q = V(*c) + V(math.cos(a) * r, math.sin(a) * r, U(p, -.25, .15) * R_); s_ = R_ * (.78 if i == 0 else U(p, .5, .66)); sculpt(p, (), [(0, at(*q), (s_, s_, s_ * .80), 0, 0, .1)] + [(0, at(*(q + V(math.cos(b) * math.cos(e), math.sin(b) * math.cos(e), math.sin(e) * .8) * s_ * .72)), (s_ * .42,) * 3, 0, 0, s_ * .1) for b, e in [(U(p, 0, TAU), U(p, -1.2, 1.0)) for _ in range(9)]], h=max(.25, s_ * .13), k=.3, tris=300 if i else 420, mat="Violet", col=tint(mix(VIO4, VIO4_L, U(p, 0, .5)), U(p, .95, 1.05)), bump=s_ * .10, bf=1.6 / s_, zcut=None); out.append((q, s_ * 1.06))
    return out
def violet4(t):  # 잎이 다닥다닥 겹친 덩이(색은 물건이 정함): 위는 밝고 아래는 짙게
    c = t.c * .74; h = np.zeros(len(t.p), np.float32); big = _pb.fbm(t.p, .34, 3, 9)
    for k, (s_, lo, hi) in enumerate(((1.0, .78, .96), (1.35, .88, 1.10), (1.75, 1.00, 1.26))): a, b, i, v = _pb.worley(t.p + k * 7.7, s_, 1, 10 + k); d = _pb.dirs(i, k); al = (v * d).sum(1); pr = np.linalg.norm(v - al[:, None] * d, axis=1); w = .30 * np.sqrt(np.clip(1 - (al / .58) ** 2, 0, 1)); m = 1 - _pb.ss(w * .82, w + .02, pr); g = np.clip(.5 + al * .9, 0, 1); q = t.c * (lo + (hi - lo) * g)[:, None] * (1 + .12 * (i - .5))[:, None]; c = _pb.mx(c, q, m * (.75 if k < 2 else _pb.ss(-.25, .15, big))); h = h * (1 - m) + m * (.05 * k + .04 * g + .03)
    lt = _pb.ss(-.9, .9, t.n[:, 2]); return c * (.78 + .40 * lt)[:, None] * (1 + .22 * big)[:, None], h
_pb.PAINT.update(Violet=violet4); MATS.update(Violet=1)
def scaleball(p, c, R_, L, sq=.86, over=1.75, cols=((128, 98, 172), (164, 136, 206)), mat="Violet"):  # 비늘처럼 겹친 잎 덩이(자리 18): 속은 짙은 공, 겉은 끝이 아래로 눕는 잎 한 장 한 장
    p.ball(V(*c), R_ * .95, col=tint(cols[0], .62), mat=mat, sub=2, squash=(1, 1, sq)); n = int(4 * math.pi * R_ * R_ * over / (L * L * .33)); vs, fs, cs = [], [], []
    for i in range(n):
        z = 1 - 2 * (i + .5) / n; a = i * 2.399963 + U(p, -.12, .12); h = math.sqrt(max(0, 1 - z * z)); d = V(math.cos(a) * h, math.sin(a) * h, z); q = V(*c) + V(d.x, d.y, d.z * sq) * R_ * .955; dn = V(0, 0, -1) - d * (-d.z)
        t = dn.normalized() if dn.length > .22 else V(math.cos(a * 3), math.sin(a * 3), 0); t = (t + d * U(p, .26, .52) + d.cross(t) * U(p, -.35, .35)).normalized(); sd = t.cross(d).normalized(); l = L * U(p, .82, 1.22); w = l * U(p, .56, .70); o = len(vs)
        vs += [q - t * l * .16 + d * .03, q + t * l * .40 + sd * w / 2 - d * l * .05, q + t * l - d * l * .02, q + t * l * .40 - sd * w / 2 - d * l * .05]; fs += [[o, o + 1, o + 2], [o, o + 2, o + 3]]; k = .5 + .5 * noise.noise(q * .35); c_ = tint(mix(cols[0], cols[1], min(1, max(0, k * .8 + U(p, -.1, .3)))), U(p, .90, 1.10)); cs += [tint(c_, 1.06), tint(c_, .92)]
    p.raw("Petal", vs, fs, cs, False)
def leafrim(p, blobs, n, L, col, col2):  # 잎 덩이 윤곽에 삐죽 나온 잎: blobs = [(가운데, 반지름)]
    for _ in range(n):
        c, r = p.R.choice(blobs); d = V(p.R.gauss(0, 1), p.R.gauss(0, 1), p.R.gauss(0, 1) * .8).normalized(); q = c + V(d.x * r, d.y * r, d.z * r * .85)
        if any((q - c2).length < r2 * .86 for c2, r2 in blobs if (c2 - c).length > .01): continue
        t = d.cross(V(U(p, -1, 1), U(p, -1, 1), U(p, -1, 1))).normalized(); leaf(p, q - d * L * .12, d * .55 + t * .8, d, L * U(p, .75, 1.2), L * .30, tint(mix(col, col2, p.R.random()), U(p, 1.15, 1.45)), "Petal")
def vine4(t): q = t.p; f = _pb.fbm(q, 1.2, 3, 1); g = _pb.fbm(np.stack([q[:, 0] * 5, q[:, 1] * 5, q[:, 2] * 1.6], 1), 1, 3, 2); up = _pb.ss(-.6, .9, t.n[:, 2] - t.n[:, 1] * .7); return t.c * (.62 + .62 * up + .22 * f + .22 * g)[:, None], .03 * g  # 풀빛 덩굴 줄기
_pb.PAINT.update(Vine=vine4); MATS.update(Vine=1)
def invtree(p, x, y, z, H, r, R_, n=6, roots_=True):  # 거꾸로 자란 나무: 뿌리가 위(섬 밑)에, 잎이 아래에
    c = V(x, y, z); lean = V(U(p, -.12, .12), U(p, -.12, .12), 0) * H; tr = [c + V(0, 0, -H * .10), c + V(0, 0, -H * .18), c + lean * .5 + V(0, 0, -H * .34), c + lean + V(0, 0, -H * .56)]; S = [(*resample(tr, [r * 1.5, r * 1.05, r * .85, r * .8], 1.2), (112, 104, 94))]
    if roots_:
        for a in [TAU * i / 8 + U(p, -.2, .2) for i in range(8)]:
            d = DIR(a); sd = V(-d.y, d.x, 0); w_ = U(p, -1, 1); q = [c + lean * .45 + V(0, 0, -H * .36), c + lean * .15 + d * r * .75 + V(0, 0, -H * .20), c + d * r * 1.9 + sd * w_ * r * .5 + V(0, 0, -H * .07), c + d * r * 3.4 + sd * w_ * r * 1.1 + V(0, 0, U(p, -.2, 1.0)), c + d * r * 4.4 + sd * w_ * r * .8 + V(0, 0, 2.4)]; S.append((*resample(q, [r * .55, r * .52, r * .40, r * .24, r * .08], 1.0), (112, 104, 94)))
            for sg in (-1, 1): S.append((*resample([q[2], q[2] + d * r * .9 + sd * sg * r * .8 + V(0, 0, H * .045), q[2] + d * r * 1.5 + sd * sg * r * 1.9 + V(0, 0, H * .11)], [r * .27, r * .18, r * .06], .9), (112, 104, 94)))
    e = tr[-1]; tips = []
    for i in range(n): a = TAU * i / n + U(p, -.3, .3); d = DIR(a); q = e + d * R_ * U(p, .55, .85) + V(0, 0, -H * U(p, .10, .30)); S.append((*resample([e + V(0, 0, H * .10), e + d * R_ * .28 + V(0, 0, -H * .05), q], [r * .55, r * .38, r * .14], 1.0), (110, 102, 92))); tips.append(q)
    sculpt(p, S, h=max(.17, r * .16), k=r * .22, tris=1900, col=(112, 104, 94), zcut=None)
    scaleball(p, e + V(0, 0, -H * .30), R_ * .50, R_ * .165); m = n - 1  # 가운데 큰 덩이 + 둘레 덩이(시안: 다섯~여섯 개가 송이처럼)
    for i in range(m): a = TAU * i / m + U(p, -.25, .25); up = i % 2; scaleball(p, e + DIR(a) * R_ * (.62 if up else .50) + V(0, 0, -H * (.17 if up else .40) + U(p, -.6, .6)), R_ * U(p, .34, .41) * (1 if up else .92), R_ * .15)
@prop(601, False)
def IsleA(p):  # 79 떠 있는 섬 큰 것(반지름 21, 아래로 22). 윗면 = z 0
    rockcone(p, 20.0, 20, -2.6); turf(p, 21, 0, .35, .09, 1.0); fringe(p, 20.6, .1, 64, (.8, 1.5)); blades4(p, 19.5, 70, .2, (.6, 1.4)); [p.stone(r, at(math.cos(a) * d, math.sin(a) * d, r * .4), flat=.75, col=CLIF, cuts=8) for r, a, d in ((2.2, .7, 18.0), (1.5, 1.0, 16.0), (1.2, 3.6, 18.6), (.8, 5.2, 15))]; roots4(p, 9, 17, -7, 9, .42)
@prop(602, False)
def IsleB(p):  # 79 작은 것(반지름 17, 아래로 18)
    rockcone(p, 16.1, 16, -2.4, rings=((1.0, 0, .48, 10), (.72, .30, .42, 7), (.40, .56, .46, 4))); turf(p, 17, 0, .35, .11, 6.0); fringe(p, 16.7, .1, 52, (.8, 1.5)); blades4(p, 15.6, 50, .2, (.6, 1.4)); [p.stone(r, at(math.cos(a) * d, math.sin(a) * d, r * .4), flat=.75, col=CLIF, cuts=8) for r, a, d in ((1.8, 2.7, 14.6), (1.1, 3.1, 13.4), (.9, 5.8, 14.8))]; roots4(p, 7, 13.5, -6, 8, .38)
@prop(603, False)
def StepIsle(p):  # 80 떠 있는 징검돌(반지름 6, 아래로 6)
    rockcone(p, 5.8, 5.4, -.5, ((1.0, 0, .62, 8), (.58, .34, .60, 5)), (126, 124, 124), (92, 90, 94)); [prism(p, [(v.x, v.y) for v in q], -1.2, U(p, -.12, .10), .22, tint((142, 140, 140), U(p, .9, 1.08)), tilt=.02) for _, q in cells(p, [(math.cos(TAU * i / 18) * 6.0 * (1 + .06 * math.sin(i * 2.3)), math.sin(TAU * i / 18) * 6.0 * (1 + .06 * math.sin(i * 1.7))) for i in range(18)], 4, .07)]; roots4(p, 7, 4.8, -2.4, 6.5, .30, (142, 108, 68), sw=1.6)
@prop(604, False)
def InvTree(p): invtree(p, 0, 0, 0, 26, 2.1, 11.5)  # 81 거꾸로 자란 나무(높이 26). 뿌리 = z 0 위(섬 밑에 붙임)
@prop(605, False)
def HangRoots(p):  # 82 늘어진 뿌리(반지름 6, 길이 19). 윗면 = z 0
    roots4(p, 11, 4.9, -.6, 18, .84, (140, 108, 74), 1.0, 2, sw=2.3, fine=20, top=10); roots4(p, 5, 2.6, -.8, 14, .62, (120, 92, 64), .9, 2, sw=2.0, fine=18, top=10)
FL4 = ((226, 150, 178), (156, 134, 206), (214, 128, 132), (188, 160, 222))
def flower5(p, c, k=1.0, col=None, n=5, up=V(0, 0, 1), stem=0.0):  # 다섯 잎 꽃
    c = V(*c) if not isinstance(c, Vector) else c; col = col or p.R.choice(FL4); up = Vector(up).normalized(); a0 = up.cross(V(.3, .9, .2)).normalized(); b0 = up.cross(a0); o = U(p, 0, 6)
    if stem: p.tube([c - up * stem, c], .045 * k, sides=4, col=GR_D, mat="Leaf"); [leaf(p, c - up * stem * .8, a0 * s + up * .5, up, .55 * k, .22 * k, GR_) for s in (-1, 1)]
    for i in range(n): d = a0 * math.cos(o + TAU * i / n) + b0 * math.sin(o + TAU * i / n); leaf(p, c + d * .06 * k, d + up * .28, up, .52 * k, .36 * k, tint(col, U(p, .92, 1.08)), "Petal", .3)
    p.ball(c + up * .06 * k, .10 * k, col=(232, 204, 120), mat="Petal", sub=1)
@prop(606)
def FlowerMat(p):  # 83 꽃밭(지름 14)
    turf(p, 6.6, -.12, .32, .12, 3.0); fringe(p, 6.5, .05, 54, (.5, .9)); blades4(p, 6.2, 40, .1, (.35, .8)); [flower5(p, (math.cos(a) * r, math.sin(a) * r, .95 + h), U(p, .85, 1.25), stem=.85 + h) for a, r, h in [(U(p, 0, TAU), 5.9 * math.sqrt(p.R.random()), U(p, -.3, .4)) for _ in range(19)]]
@prop(607, False)
def FloatRock(p):  # 84 떠 있는 바위(지름 11, 높이 11.6): 위에 풀. 가운데 = z 0
    c = (150, 140, 118); S = []
    for ring, (z, r, n, q) in enumerate(((2.3, 3.5, 7, 2.5), (-.6, 3.7, 7, 2.6), (-3.2, 2.5, 5, 2.4))):
        for i in range(n): a = TAU * (i + .5 * (ring % 2)) / n + U(p, -.12, .12); k = U(p, .92, 1.10); S.append((0, at(math.cos(a) * r, math.sin(a) * r, z + U(p, -.3, .3)) @ rz(math.degrees(a)) @ ry(U(p, -14, 14)), (q * .86 * k, q * .98 * k, q * 1.02 * k), 0, 0, .10))
    sculpt(p, (), S + [(0, at(0, 0, -5.0), (2.4, 2.3, 1.7), 0, 0, .1), (0, at(0, 0, .4), (4.6, 4.6, 4.6), 0, 0, .1)], h=.30, k=.10, tris=1500, mat="Rock", col=c, bump=.12, bf=.4, zcut=None); turf(p, 5.2, 4.1, 1.0, .10, 2.0); fringe(p, 5.1, 4.2, 40, (.5, .9)); fringe(p, 3.4, 4.7, 22, (.5, .9)); blades4(p, 4.2, 20, 4.8, (.4, .8))
def vines4(p, paths, r=.20, leaves=1.0, fl=0.0, col=VINE, lf=.62):  # 돌을 감은 덩굴
    for q in paths:
        Q, Rr = resample(q, [r * (1 - .72 * i / (len(q) - 1)) for i in range(len(q))], .55); p.tube(Q, [a * (1 + .10 * math.sin(i * 1.9)) for i, a in enumerate(Rr)], sides=6, col=tint(col, U(p, .92, 1.1)), mat="Vine", smooth=True)
        for i in range(1, len(Q) - 1):
            if p.R.random() < .62 * leaves: d = V(U(p, -1, 1), U(p, -1.4, .1), U(p, -.5, .9)); leaf(p, Q[i] + V(0, -r * .5, 0), d, V(U(p, -.4, .4), -1, U(p, .2, .9)), U(p, .95, 1.5) * lf, U(p, .55, .80) * lf, tint(mix((112, 140, 78), (156, 174, 100), p.R.random()), U(p, 1.0, 1.25)))
            if p.R.random() < fl: flower5(p, Q[i] + V(U(p, -.2, .2), -.62, U(p, -.1, .3)), U(p, 1.5, 1.9), (232, 150, 184), up=V(U(p, -.3, .3), -1, .35))
@prop(608)
def FlowerArch(p):  # 85 꽃 덮인 돌 아치(뚫린 데 폭 11, 높이 17)
    arch4(p, 11.0, 17.0, 4.2, 3.4, 9, GAR, imp=False); f = -2.62
    vines4(p, [[(8.6, f, .2), (6.4, f - .2, 2.6), (8.8, f - .1, 5.2), (6.2, f - .2, 7.8), (8.6, f, 10.2), (6.8, f - .2, 12.8), (5.2, f, 15.4), (3.4, f, 17.6)], [(6.2, f, 0), (8.4, f - .2, 2.2), (6.4, f, 4.8), (8.6, f - .2, 7.4), (6.6, f, 10.2), (8.2, f - .2, 13.2), (6.6, f, 16.2)], [(-8.6, f, .2), (-6.4, f - .2, 2.8), (-8.4, f, 5.6), (-6.4, f - .1, 8.4), (-7.4, f, 10.6)], [(-7.6, f, 12.6), (-6.2, f - .2, 14.8), (-4.6, f, 16.6), (-3.0, f - .1, 17.8)], [(5.0, f, 16.6), (4.6, f - .1, 14.8), (4.8, f - .2, 13.2)], [(-3.8, f, 16.4), (-3.9, f - .1, 14.2)]], .52, 1.0, .055, (134, 146, 84), lf=.72); [p.tuft((x, y, 0), n=9, h=2.0, col=GR_, spread=.7, w=.16) for x, y in ((9.6, -1.6), (5.4, -2.2), (-9.2, -1.8), (-5.6, -2.0), (9.0, 2.0))]
@prop(609)
def InvFountain(p):  # 86 거꾸로 솟는 분수(지름 17, 높이 4.4). 물줄기 자리 = (0, 0, 3.9)
    tier(p, 6.6, 8.6, -.4, 1.2, 12, GAR, jit=.05, bev=.2); tier(p, 6.5, 7.9, 1.0, 2.9, 11, tint(GAR, .92), off=.2, jit=.04, bev=.12); tier(p, 6.0, 8.6, 2.7, 4.3, 12, GAR, off=.1, jit=.05, bev=.26); p.lathe([(0.001, .3), (6.6, .3)][::-1], n=22, col=(70, 78, 92)); tier(p, .55, 1.6, .2, 3.6, 5, GAR, jit=.08, bev=.2)
    n = 40; p.raw("Water", [V(0, 0, 3.05)] + [V(math.cos(TAU * i / n) * 6.3, math.sin(TAU * i / n) * 6.3, 3.05) for i in range(n)], [[0, 1 + i, 1 + (i + 1) % n] for i in range(n)], [(96, 168, 196)] * n)
def hedge4(t): c, h = violet4(t); return c, h
@prop(610)
def Hedge(p):  # 87 산울타리 한 칸(길이 16, 두께 4.4, 높이 5.4): 왼쪽 끝에 돌기둥
    blk(p, -7.2, 0, -.3, 3.6, 3.6, 1.2, col=GAR, bev=.16); blk(p, -7.2, 0, .8, 2.8, 2.8, 4.2, col=GAR, bev=.08); blk(p, -7.2, 0, 4.9, 3.7, 3.7, 1.3, col=GAR, bev=.18)
    for x, w in ((-2.0, 7.6), (4.6, 6.8)): sculpt(p, (), [(1, at(x, 0, 2.6), (w / 2, 2.1, 2.85), .55, 0, .1)] + [(0, at(x + U(p, -w / 2, w / 2) * .92, p.R.choice((-1, 1)) * 1.95, U(p, .6, 5.0)), (U(p, .7, 1.2),) * 3, 0, 0, .4) for _ in range(16)] + [(0, at(x + U(p, -w / 2, w / 2) * .92, U(p, -1.6, 1.6), 5.2), (U(p, .7, 1.1), U(p, .7, 1.1), .6), 0, 0, .4) for _ in range(9)], h=.30, k=.3, tris=900, mat="Hedge", col=(88, 120, 64), bump=.26, bf=1.1, zcut=-.2)
    for _ in range(170): x, sd = U(p, -5.6, 7.8), p.R.random(); q, d = (V(x, p.R.choice((-1, 1)) * U(p, 2.2, 2.6), U(p, .4, 5.2)), None) if sd < .5 else (V(x, U(p, -2.2, 2.2), U(p, 5.35, 5.75)), None); d = V(0, 1 if q.y > 0 else -1, .3) if sd < .5 else V(0, 0, 1); t = V(U(p, -1, 1), U(p, -1, 1), U(p, -1, 1)); leaf(p, q - d.normalized() * .25, d * .5 + t * .8, d, U(p, .5, .8), .20, tint((104, 148, 66), U(p, .95, 1.45)), "Petal")
_pb.PAINT.update(Hedge=hedge4); MATS.update(Hedge=1)
@prop(611)
def GardenLamp(p):  # 88 정원 등불(높이 15). 불빛 = (0, 0, 12.2)
    c = (98, 86, 84); p.lathe([(0.001, -.1), (1.15, -.1), (1.2, .5), (.98, .7), (.92, 2.4), (.70, 2.7), (.78, 3.0), (.55, 3.2), (.46, 3.7), (.55, 3.9), (.36, 4.1), (.30, 9.3), (.46, 9.5), (.36, 9.8), (.55, 10.0), (.62, 10.25), (0.001, 10.3)], n=10, col=c, mat="Iron"); p.tube([V(-1.5, 0, 9.0), V(1.5, 0, 9.0)], .13, sides=6, col=c, mat="Iron"); [p.ball((s * 1.55, 0, 9.0), .22, col=c, mat="Iron") for s in (-1, 1)]; o = math.pi / 4
    p.lathe([(.75, 10.2), (.95, 10.45), (.95, 10.6), (.7, 10.6)], rz(45), n=4, col=c, mat="Iron"); p.raw("Glow", [rz(45) @ V(math.cos(TAU * i / 4) * r, math.sin(TAU * i / 4) * r, z) for r, z in ((.78, 10.6), (1.32, 13.2)) for i in range(4)], [[i, (i + 1) % 4, 4 + (i + 1) % 4, 4 + i] for i in range(4)], [(255, 206, 130)] * 4)
    for i in range(4): a = TAU * i / 4 + o * 2 * 0 + math.pi / 4; p.tube([V(math.cos(a) * .86, math.sin(a) * .86, 10.5), V(math.cos(a) * 1.42, math.sin(a) * 1.42, 13.3)], .11, sides=5, col=c, mat="Iron")
    p.lathe([(1.35, 13.1), (1.95, 13.3), (1.98, 13.55), (1.25, 14.05), (.75, 14.35), (.42, 14.7), (0.001, 14.75)], rz(45), n=4, col=c, mat="Iron"); [p.tube([V(math.cos(a) * 1.9, math.sin(a) * 1.9, 13.4), V(math.cos(a) * 2.15, math.sin(a) * 2.15, 13.95)], [.13, .03], sides=5, col=c, mat="Iron") for a in [TAU * i / 4 + math.pi / 4 for i in range(4)]]; p.lathe([(.28, 14.6), (.36, 14.85), (.18, 15.0), (.26, 15.25), (0.001, 15.8)], n=8, col=c, mat="Iron")
@prop(612)
def VineBench(p):  # 89 덩굴이 감은 돌의자(폭 13, 높이 8.4). 등받이 = +Y
    B = lambda x, y, z, w, d, h, **k: blk(p, x, y, z, w, d, h, col=GAR, **dict(dict(cuts=6, bev=.10, dep=(.01, .07)), **k)); B(0, -.3, 2.6, 12.6, 4.6, 1.15); [B(s * 4.7, -.2, -.3, 1.7, 3.6, 3.0) for s in (-1, 1)]; [B(s * 4.7, -.2, -.3, 2.3, 4.2, .8) for s in (-1, 1)]; p.chunk((11.4, .95, 4.4), at(0, 1.75, 5.4) @ rx(-5), cuts=5, depth=(.01, .05), bevel=.08, rough=.18, jit=.02, base=False, col=GAR)
    pr = [(math.cos(math.radians(a)) * 3.4, math.sin(math.radians(a)) * 2.6) for a in range(0, 181, 15)]; p.chunk((1, .95, 1), at(0, 1.60, 6.6) @ rx(-5), cuts=0, bevel=.06, jit=0, base=False, col=GAR, outline=[(x, z + .5) for x, z in pr]); strip(p, [(x * .88, z * .86) for x, z in pr], .30, .16, 0, at(0, 1.08, 6.6) @ rx(-5), GAR); strip(p, [(-5.2, 3.9), (-5.2, 7.0), (-3.6, 7.0)], .28, .16, 1.18, col=GAR); strip(p, [(3.6, 7.0), (5.2, 7.0), (5.2, 3.9)], .28, .16, 1.18, col=GAR)
    for s in (-1, 1): B(s * 5.7, 1.5, 3.6, 1.7, 1.5, 4.8, bev=.14); p.lathe([(.80, -.85), (.88, -.6), (.88, .6), (.80, .85)], at(s * 5.7, 1.5, 8.3) @ ry(90), n=14, col=GAR); B(s * 5.7, -.6, 3.6, 1.6, 3.4, 1.3); p.lathe([(.86, -.9), (.95, -.7), (.95, .7), (.86, .9)], at(s * 5.7, -2.2, 4.7) @ ry(90), n=16, col=GAR); sp = [(math.cos(math.radians(g)) * .72 * (1 - g / 620), math.sin(math.radians(g)) * .72 * (1 - g / 620)) for g in range(0, 560, 35)]; p.tube([V(s * 5.7 + s * .92, -2.2 + a, 4.7 + b) for a, b in sp], .08, sides=4, col=tint(GAR, 1.1), mat="Rock"); p.tube([V(s * 5.7 - s * .92, -2.2 + a, 4.7 + b) for a, b in sp], .08, sides=4, col=tint(GAR, 1.1), mat="Rock")
    vines4(p, [[(-6.4, -.6, .1), (-5.2, -2.6, 1.6), (-6.2, -2.7, 3.4), (-4.9, -2.7, 4.6), (-5.6, .4, 5.4), (-4.4, 1.0, 6.6), (-5.4, .8, 8.6), (-4.6, .9, 9.6)], [(-3.6, -2.8, 2.2), (-3.0, -2.6, 3.7), (-3.9, -.6, 3.95), (-2.6, .95, 5.0), (-3.4, .8, 6.6), (-1.6, .8, 7.6), (-2.2, .8, 9.0)], [(4.8, -.4, .1), (5.6, -2.7, 1.4), (4.4, -2.8, 3.2), (3.2, -.8, 3.95), (3.6, .95, 5.2), (2.2, .85, 6.2), (3.4, .8, 7.8), (2.6, .8, 9.0)], [(6.6, -.6, .2), (6.7, -1.6, 2.6), (5.8, -.4, 5.1), (5.0, .6, 6.2), (5.9, .5, 8.4), (5.3, .5, 9.8)], [(.6, .95, 4.2), (1.4, .85, 5.6), (.4, .8, 6.6)]], .27, 1.2, 0, lf=.58); [p.tuft((x, y, 0), n=9, h=1.7, col=GR_, spread=.6, w=.14) for x, y in ((-6.4, -1.8), (6.4, -1.6), (-4.0, .8), (4.6, 1.6))]
@prop(613)
def GardenShears(p):  # 90 땅에 꽂힌 정원지기의 가위(높이 14)
    c = (128, 98, 82); p.ground_patch(4.6, .75, col=(108, 82, 58), n=20, rings=4); p.scatter(11, 2.0, 4.4, (.25, .55), col=(140, 130, 122))
    for s in (-1, 1):
        def bl(q, z): return V(q * s + s * .18 * 0 + (z - 7.2) * -.17 * s, -.22 * s, z)
        O_ = [(-.35, 7.6), (.75, 7.2), (1.15, 5.6), (1.0, 3.2), (.45, .6), (.0, -.2), (-.30, .8), (-.42, 4.0)]; vs = [bl(a, z) + V(0, y, 0) for y in (-.17, .17) for a, z in O_]; n = len(O_); fs = [list(range(n)), [n + i for i in range(n)][::-1]] + [[i, n + i, n + (i + 1) % n, (i + 1) % n] for i in range(n)]; A, B, C = vs[0], vs[1], vs[2]; fs = fs if (B - A).cross(C - A).dot(V(0, -1, 0)) > 0 else [f[::-1] for f in fs]; p.raw("Iron", vs, fs, [c] * len(fs)); q, r = resample([V(-.1 * s, -.22 * s, 7.4), V(.9 * s, -.18 * s, 8.4), V(1.0 * s, -.1 * s, 9.4), V(1.75 * s, 0, 10.4)], [.46, .40, .36, .38], .4); p.tube(q, r, sides=7, col=c, mat="Iron"); d = (V(.34 * s, 0, 1)).normalized(); b0 = V(1.75 * s, 0, 10.2); p.lathe([(.46, 0), (.50, .3), (.48, 1.1), (.40, 1.2)], Matrix.Translation(b0) @ d.to_track_quat("Z", "Y").to_matrix().to_4x4(), n=9, col=(116, 92, 80), mat="Iron"); p.lathe([(.36, 1.0), (.46, 1.6), (.42, 3.0), (.50, 4.2), (.42, 4.7), (0.001, 4.85)], Matrix.Translation(b0) @ d.to_track_quat("Z", "Y").to_matrix().to_4x4(), n=9, col=(142, 104, 66), mat="Wood", smooth=True)
    p.lathe([(0.001, .3), (.42, .26), (.46, 0)], at(0, -.42, 7.5) @ rx(90), n=10, col=FE_L, mat="Iron")
@prop(614, False)
def TerraceRim(p):  # 자리 19 정원지기 섬의 돌 테두리 한 조각(각 30도, 반지름 41~46)
    a = -15
    for w in (7.8, 7.0, 7.9, 7.3): wedge(p, 41.0, 46.2, math.radians(90 + a), math.radians(90 + a + w), -.4, 2.4 + U(p, -.1, .1), tint(GAR, U(p, .9, 1.08)), jit=.08, bev=.3); wedge(p, 41.6, 45.4, math.radians(90 + a + .5), math.radians(90 + a + w + .3), -4.6, -.3, tint(GAR, U(p, .8, .95)), jit=.08, bev=.2); a += w
@prop(615, False)
def TerraceUnder(p):  # 자리 19 섬 아래 둥근 돌 그릇 한 조각(각 30도)
    for k in range(5):
        t0, t1 = k / 5, (k + 1) / 5; R0, R1 = 45.0 * math.cos(t0 * 1.35), 45.0 * math.cos(t1 * 1.35); z0, z1 = -4.4 - 26 * math.sin(t0 * 1.35), -4.4 - 26 * math.sin(t1 * 1.35); m = 3 if k < 3 else 2
        for i in range(m): a0, a1 = math.radians(75 + 30 * i / m + .25), math.radians(75 + 30 * (i + 1) / m - .25); q = [(R0, a0, z0), (R0, a1, z0), (R1, a1, z1), (R1, a0, z1)]; o = [V(math.cos(a) * r, math.sin(a) * r, z) for r, a, z in q]; nn = V(math.cos((a0 + a1) / 2), math.sin((a0 + a1) / 2), -.55 - k * .2).normalized() * U(p, .3, .9); c_ = sum(o, V(0, 0, 0)) / 4; vs = o + [v.lerp(c_, .05) + nn for v in o]; fs = [[4, 5, 6, 7], [0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]]; fs = fs if (vs[5] - vs[4]).cross(vs[6] - vs[4]).dot(nn) > 0 else [f[::-1] for f in fs]; p.raw("Rock", vs, fs, [tint(GAR, U(p, .72, .92))] * 5)
    roots4(p, 2, 40, -12, 14, .5, (112, 88, 64), .5, 2, math.radians(78), math.radians(102))
@prop(618, False)
def GardenSlab(p):  # 자리 19 섬으로 건너가는 떠 있는 판돌(폭 17, 깊이 7.4). 윗면 = z 0
    p.chunk((17, 7.4, 1.7), at(0, 0, -.85), cuts=9, depth=(.02, .12), bevel=.10, rough=.14, jit=.04, base=False, col=tint(GAR, 1.06)); [p.chunk((U(p, 1.2, 2.2), U(p, 1.0, 1.8), U(p, .7, 1.2)), at(U(p, -6, 6), U(p, -2.4, 2.4), -1.9) @ rz(U(p, 0, 90)), cuts=5, bevel=.12, rough=.2, base=False, col=tint(GAR, .85)) for _ in range(3)]
@prop(619, False)
def FountainJet(p):  # 86 거꾸로 솟는 물줄기(밑 = z 0, 높이 15): 가운데 굵은 물기둥과 위로 말려 올라가는 가닥들
    p.stone(.7, at(0, 0, -1.5), flat=.6, col=GAR)
    for i in range(3): r = .42 - i * .06; pts = [V(math.cos(z * .55 + i * 2.1) * .28, math.sin(z * .55 + i * 2.1) * .28, z) for z in np.linspace(-1.2, 14.6, 13)]; p.tube(pts, [r * (1.25 - .06 * k + .16 * math.sin(k * 1.9 + i)) for k in range(12)] + [.05], sides=7, col=(150, 214, 236), mat="Water", smooth=True)
    for i in range(9): a = TAU * i / 9; d = DIR(a); h = U(p, 7.0, 12.5); o = U(p, 3.2, 4.6); pts = [d * o + V(0, 0, -.9), d * o * .92 + V(0, 0, h * .12), d * o * .62 + V(0, 0, h * .34), d * o * .30 + V(0, 0, h * .62), d * o * .16 + V(0, 0, h * .85), d * o * .20 + V(0, 0, h)]; Q, R_ = resample(pts, [.20, .24, .22, .17, .11, .02], 1.0); p.tube(Q, R_, sides=6, col=(150, 214, 236), mat="Water", smooth=True)
@prop(616)
def Arcade(p):  # 자리 19 무너진 돌 회랑(아치 셋, 길이 38, 높이 30)
    c = (168, 156, 158); X_ = (-18, -6, 6, 18)
    for i, x in enumerate(X_):
        h = (18, 18, 18, 11.5)[i]; blk(p, x, 0, -.4, 4.8, 4.8, 1.8, col=c, bev=.14); p.lathe([(1.95, 1.3), (2.05, 1.7), (1.7, 2.2), (1.55, 2.6), (1.45, h - 1.0)] + ([(1.7, h - .6), (2.1, h)] if i < 3 else [(.9, h - .3), (0.001, h + .2)]), at(x, 0, 0), n=14, col=c, rough=.02)
        i < 3 and blk(p, x, 0, h - .1, 4.6, 4.6, 1.5, col=c, bev=.18)
    for i in range(2):
        cx = (X_[i] + X_[i + 1]) / 2
        for k in range(9): a = math.radians(10 + k * 20); p.chunk((2.35, 3.8, 2.4), at(cx + math.cos(a) * 5.6, 0, 19.4 + math.sin(a) * 5.6) @ ry(90 - math.degrees(a)), cuts=6, depth=(.02, .1), bevel=.12, rough=.18, jit=.04, base=False, col=tint(c, U(p, .88, 1.08)))
    for k in range(3): a = math.radians(170 - k * 20); p.chunk((2.35, 3.8, 2.4), at(12 + math.cos(a) * 5.6, 0, 19.4 + math.sin(a) * 5.6) @ ry(90 - math.degrees(a)), cuts=7, depth=(.03, .14), bevel=.12, rough=.2, jit=.05, base=False, col=tint(c, U(p, .88, 1.08)))
    top = lambda x: 29.0 if x < -8 else 28.0 - max(0, (x + 8)) * .28 + 1.2 * math.sin(x * 1.4); blockwall(p, -20.4, 9.5, top, 0, 3.6, 4.4, 2.3, 24.8, jit=.06, col=c); [blockwall(p, x - 2.1, x + 2.1, lambda q: 24.8, 0, 3.4, 4.2, 1.9, 19.2, jit=.05, col=c) for x in (-18, -6)]; blockwall(p, 4.2, 8.0, lambda q: 24.6, 0, 3.4, 3.8, 1.9, 19.2, jit=.05, col=c)
    [p.chunk((w, d, h), at(x, y, h / 2 - .2) @ rz(a), cuts=8, depth=(.03, .14), bevel=.1, rough=.2, base=False, col=c) for x, y, w, d, h, a in ((13, -3.4, 3.4, 2.4, 2.0, 24), (16.4, -4.6, 2.4, 2.0, 1.5, -20), (20.6, -1.8, 2.8, 2.2, 1.9, 40))]; vines4(p, [[(-20.2, -2.0, 27), (-19.4, -2.2, 23), (-20.0, -2.0, 19), (-19.3, -2.0, 14)], [(-3.0, -2.0, 28), (-4.6, -2.1, 24.6), (-3.8, -2.1, 21)], [(5.0, -2.0, 25), (5.8, -2.1, 20), (4.8, -2.0, 15)]], .26, 1.5, .10)
@prop(617, False)
def EarthCeil(p):  # 자리 18·19 머리 위를 덮은 땅 한 장(120 x 120, 아래를 봄): 굵은 뿌리가 늘어짐. 가장자리는 옆 장과 이어짐
    n = 20; W_ = 120; vs, fs = [], []; T_ = lambda x, y: (math.cos(x * TAU / W_) * 2.4, math.sin(x * TAU / W_) * 2.4, y); fz = lambda x, y, s_, o: noise.noise(V(math.cos(x * TAU / W_) * s_ + o, math.sin(x * TAU / W_) * s_, math.cos(y * TAU / W_) * s_ + math.sin(y * TAU / W_) * s_ * 1.7))
    for i in range(n + 1):
        for j in range(n + 1): x, y = -60 + 120 * i / n, -60 + 120 * j / n; vs.append(V(x, y, 5.6 * fz(x, y, 1.6, 3) + 3.4 * fz(x, y, 3.4, 9) + 1.8 * fz(x, y, 7.0, 21)))
    for i in range(n):
        for j in range(n): a, b = i * (n + 1) + j, (i + 1) * (n + 1) + j; fs.append([a, a + 1, b + 1, b])
    p.raw("Dirt", vs, fs, [(84, 62, 50)] * len(fs), True); "pc" in p.__dict__ and p.pc[-1].update(kind="clay")
    for _ in range(3): x, y = U(p, -48, 48), U(p, -48, 48); z = 5.6 * fz(x, y, 1.6, 3) + 3.4 * fz(x, y, 3.4, 9); q = len(p.d["Wood"]["v"]) if "Wood" in p.d else 0; a = U(p, 0, TAU); d = DIR(a); L_ = U(p, 12, 24); Q, Rr = resample([V(x, y, z + 5), V(x, y, z - 1) + d * 1.6, V(x, y, z - L_ * .4) + d * L_ * .30, V(x, y, z - L_ * .7) + d * L_ * .22, V(x, y, z - L_) + d * L_ * .42], [1.3, 1.15, .8, .46, .06], L_ / 13); bark(p, Q, Rr, 6, (96, 74, 56), knot=.05, twist=.06, caps=False); [bark(p, *resample([Q[k], Q[k] + e * 3.4, Q[k] + e * 5.2 + V(0, 0, -2.4), Q[k] + e * 5.6 + V(0, 0, -5.6)], [Rr[k] * .6, Rr[k] * .46, Rr[k] * .3, .04], 1.3), 5, (96, 74, 56), knot=.04, twist=.06, caps=False) for k, e in [(p.R.randint(2, len(Q) - 3), V(U(p, -1, 1), U(p, -1, 1), U(p, -.9, 0)).normalized()) for _ in range(3)]]


# ════════ 정원 둘레를 채우는 것(12-25 사용자 「너무 옹졸해 · 관상용 땅이라도 더 화려하게」). 자리 18 · 19 그림의 매단 나무 · 꽃밭 · 흰 돌을 그대로 씀 ════════
PINK4, ROSE4 = ((206, 128, 164), (238, 178, 202)), ((196, 160, 206), (232, 208, 236)); LEAF4 = ((88, 116, 64), (128, 152, 86))
@prop(620, False)
def HangGarden(p):  # 하늘의 땅에서 불룩 내려온 흙언덕(반지름 25 → 13, 아래로 19). 밑면은 거꾸로 자라는 풀밭 · 꽃. 위 22 는 땅속
    n = 26; pr = [(27, 22), (26, 6), (24.4, -1), (21.4, -6), (18.2, -10.5), (15.6, -14.5), (13.9, -17.6), (12.6, -18.9)]; vs, fs, cs = [], [], []
    for k, (r, z) in enumerate(pr):
        for i in range(n): a = TAU * i / n; q = V(math.cos(a), math.sin(a), 0); w = 1 + .13 * noise.noise(V(q.x * 1.5, q.y * 1.5, z * .07 + 4)) + .06 * noise.noise(V(q.x * 4, q.y * 4, z * .22)); vs.append(V(q.x * r * w, q.y * r * w, z + 1.2 * noise.noise(V(q.x * 2.2, q.y * 2.2, k + .5))))
    for k in range(len(pr) - 1):
        for i in range(n): j = (i + 1) % n; fs.append([k * n + i, (k + 1) * n + i, (k + 1) * n + j, k * n + j]); cs.append(tint(mix((66, 48, 40), (58, 42, 35), k / 7), U(p, .94, 1.07)))
    p.raw("Dirt", vs, fs, cs, True); "pc" in p.__dict__ and p.pc[-1].update(kind="clay"); M = at(0, 0, -18.4) @ rx(180)
    gv, gf = [], []  # 풀이 옆면을 타고 올라간 자락(윗선이 들쭉날쭉)
    for i in range(n * 2):
        a = TAU * i / (n * 2); q = V(math.cos(a), math.sin(a), 0); tz = -13.2 + 3.4 * noise.noise(V(q.x * 2.1, q.y * 2.1, 9)) + U(p, -.9, .9)
        for t in (0, .5, 1): z = lerp(tz, -18.7, t); r = 13.2 + (z + 18.9) * -.0 + max(0, z + 18.9) * .62; w = 1 + .13 * noise.noise(V(q.x * 1.5, q.y * 1.5, z * .07 + 4)) + .06 * noise.noise(V(q.x * 4, q.y * 4, z * .22)); gv.append(V(q.x * (r * w + .45), q.y * (r * w + .45), z))
    for i in range(n * 2):
        j = (i + 1) % (n * 2)
        for t in (0, 1): gf.append([i * 3 + t, i * 3 + t + 1, j * 3 + t + 1, j * 3 + t])
    p.raw("Turf", gv, gf, [tint(GR_, U(p, .94, 1.05)) for _ in gf], True)
    turf(p, 14.2, 0, 1.3, .12, 3.0, m=M); fringe(p, 13.9, .1, 50, (1.0, 2.1), m=M); blades4(p, 12.8, 44, .5, (.9, 2.0), m=M)
    for _ in range(20): a, r = U(p, 0, TAU), 12.4 * math.sqrt(p.R.random()); h = U(p, .9, 1.7); flower5(p, M @ V(math.cos(a) * r, math.sin(a) * r, .7 + h), U(p, 1.3, 2.0), up=V(0, 0, -1), stem=h)
    [p.stone(r, at(math.cos(a) * d, math.sin(a) * d, z), flat=.8, col=CLIF_D, cuts=8) for r, a, d, z in ((2.6, .6, 20.0, -8), (1.9, 2.3, 17.0, -12), (2.3, 3.9, 21.5, -5), (1.6, 5.1, 16.4, -13))]; roots4(p, 8, 19, -6, 20, .72, (118, 90, 64), .8, 2, sw=1.8, fine=18, top=5)
def bush4(p, balls, L, cols, mat="Violet"): [scaleball(p, c, r, L, .82, 1.6, cols, mat) for c, r in balls]
def bloom(p, balls, n, cols, k=(.8, 1.2)):  # 덤불 겉에 핀 꽃
    for _ in range(n):
        c, r = p.R.choice(balls); a = U(p, 0, TAU); e = U(p, .05, 1.35); d = V(math.cos(a) * math.cos(e), math.sin(a) * math.cos(e), math.sin(e)); q = V(*c) + V(d.x, d.y, d.z * .82) * r * 1.05
        if any((q - V(*c2)).length < r2 * .94 for c2, r2 in balls if c2 != c): continue
        flower5(p, q, U(p, *k), p.R.choice(cols), up=d)
@prop(621)
def BushRose(p):  # 분홍 꽃덤불(폭 8, 높이 4.6)
    B = [((0, .2, 2.2), 2.5), ((2.4, -.4, 1.5), 1.75), ((-2.2, -.5, 1.4), 1.8), ((.4, -2.0, 1.1), 1.4)]; bush4(p, B, .82, PINK4[0:2]); blades4(p, 4.2, 14, 0, (.7, 1.5), r0=3.0)
@prop(622)
def BushViolet(p):  # 보라 꽃덤불(폭 7.4, 높이 4)
    B = [((-.6, .3, 1.9), 2.1), ((1.7, 0, 1.5), 1.75), ((-2.3, -.7, 1.1), 1.35)]; bush4(p, B, .80, ((126, 98, 174), (168, 142, 212))); blades4(p, 3.8, 12, 0, (.7, 1.5), r0=2.6)
@prop(623)
def BushGreen(p):  # 푸른 잎에 흰 · 분홍 꽃이 핀 덤불(폭 8.4, 높이 4.4)
    B = [((.2, .3, 2.0), 2.35), ((-2.4, 0, 1.5), 1.8), ((2.4, -.2, 1.4), 1.7), ((-.6, -2.0, 1.1), 1.35)]; bush4(p, B, .92, LEAF4, "Canopy"); bloom(p, B, 46, ((244, 232, 236), (238, 178, 202), (206, 184, 232)), (.75, 1.15)); blades4(p, 4.3, 14, 0, (.7, 1.5), r0=3.0)
@prop(624, False)
def Wisteria(p):  # 늘어진 꽃덩굴(폭 11, 길이 17). 윗줄 = z 0. 회랑 · 섬 가장자리 · 하늘의 땅에 매닮
    for i in range(8):
        x = -5.2 + i * 1.5 + U(p, -.35, .35); y = U(p, -.35, .35); l = U(p, 8, 17) * (1 if i % 2 else .74); s_ = U(p, -.8, .8); Q, Rr = resample([V(x, y, 1.0), V(x, y, 0), V(x + s_ * .5, y - .3, -l * .3), V(x - s_ * .4, y + .1, -l * .62), V(x + s_ * .3, y, -l)], [.16, .16, .12, .09, .04], 1.2); p.tube(Q, Rr, sides=5, col=(98, 104, 66), mat="Leaf", smooth=True, caps=False); m = len(Q)
        for k in range(1, m):
            for _ in range(2): a = U(p, 0, TAU); d = DIR(a); leaf(p, Q[k], d + V(0, 0, -.9), d, U(p, .7, 1.15), .42, tint(mix(*LEAF4, p.R.random()), 1.2))
        n0 = Q[int(m * .52)]; e = Q[-1]; L_ = (n0 - e).length; col = PINK4 if i % 3 == 1 else ((128, 108, 190), (176, 156, 226)); vs, fs, cs = [], [], []
        for k in range(46): u = (k + .5) / 46; a = k * 2.4 + U(p, -.2, .2); d = DIR(a); c = n0.lerp(e, u) + V(0, 0, -L_ * .10 * u); r = lerp(.62, .10, u ** 1.1); q = c + d * r; t = (d * .75 + V(0, 0, -.75)).normalized(); sd = V(-d.y, d.x, 0); l2 = lerp(.62, .34, u); o = len(vs); vs += [q - t * l2 * .3, q + t * l2 * .3 + sd * l2 * .36, q + t * l2 * .8, q + t * l2 * .3 - sd * l2 * .36]; fs += [[o, o + 1, o + 2], [o, o + 2, o + 3], [o + 2, o + 1, o], [o + 3, o + 2, o]]; c_ = tint(mix(col[0], col[1], min(1, u * .7 + p.R.random() * .4)), U(p, .94, 1.08)); cs += [c_, tint(c_, .9)] * 2
        p.raw("Petal", vs, fs, cs, False)
@prop(625, False)
def GrandIsle(p):  # 멀리 뜬 큰 섬(반지름 40, 아래로 46). 윗면 = z 0, 뒤쪽은 7 높은 언덕, 앞(-Y) 가장자리로 물이 흘러 떨어짐: 물길 끝 = (0, -39.5, .2)
    rockcone(p, 38, 42, -3.2, rings=((1.0, 0, .40, 14), (.78, .24, .36, 11), (.54, .46, .36, 8), (.30, .68, .34, 5))); turf(p, 40.5, 0, .6, .10, 2.0); fringe(p, 39.6, .1, 70, (1.4, 2.6))
    for i in range(11): a = math.radians(18 + 150 * i / 10) + U(p, -.05, .05); w = U(p, 8, 10.5); p.chunk((w, 7.5, U(p, 7.5, 9.5)), at(math.cos(a) * 19 + 4, math.sin(a) * 15 + 13, 3.0) @ rz(math.degrees(a) + 90) @ rx(U(p, -4, 8)), cuts=7, depth=(.03, .14), bevel=.10, rough=.18, jit=.05, base=False, col=tint(CLIF, U(p, .9, 1.1)))
    for i in range(7): a = math.radians(196 + 148 * i / 6); p.chunk((U(p, 7, 9), 6.5, U(p, 6.5, 8.5)), at(math.cos(a) * 19 + 4, math.sin(a) * 15 + 13, 2.6) @ rz(math.degrees(a) + 90) @ rx(U(p, 4, 12)), cuts=7, depth=(.03, .14), bevel=.10, rough=.18, jit=.05, base=False, col=tint(CLIF, U(p, .9, 1.1)))
    turf(p, 19.5, 7.2, .7, .14, 5.0, m=at(4, 13, 0) @ Matrix.Diagonal((1, .84, 1, 1))); fringe(p, 18.6, 7.2, 40, (1.2, 2.2), m=at(4, 13, 0) @ Matrix.Diagonal((1, .84, 1, 1)))
    c = V(-3, -15, 0); k = 22; pv = [c + V(0, 0, .72)] + [c + V(math.cos(TAU * i / k) * 9.4 * (1 + .12 * noise.noise(V(math.cos(TAU * i / k) * 1.4, math.sin(TAU * i / k) * 1.4, 7))), math.sin(TAU * i / k) * 7.6, .72) for i in range(k)]; p.raw("Pond", pv, [[0, 1 + i, 1 + (i + 1) % k] for i in range(k)], [(112, 176, 204)] * k, True)
    sx = [(-3, -21), (-2.2, -27), (-.8, -33), (0, -38), (0, -41.5)]; q = []
    for i, (x, y) in enumerate(sx): w = (3.0, 2.3, 2.1, 2.5, 2.9)[i]; q += [V(x - w, y, .74 if i < 4 else .2), V(x + w, y, .74 if i < 4 else .2)]
    p.raw("Pond", q, [[2 * i, 2 * i + 2, 2 * i + 3, 2 * i + 1] for i in range(4)], [(140, 198, 220)] * 4, True)
    for i in range(20):
        a = TAU * i / 20 + U(p, -.08, .08)
        if math.sin(a) > -.86: p.stone(U(p, .9, 1.7), at(c.x + math.cos(a) * 9.9, c.y + math.sin(a) * 8.1, .5), flat=.7, col=tint((172, 160, 142), U(p, .92, 1.08)), cuts=6)
    for x, y, r in ((-5.6, -27, 1.3), (1.4, -28.5, 1.1), (-4.0, -34, 1.5), (2.6, -35, 1.6), (-3.8, -38.6, 2.1), (3.9, -38.8, 2.3)): p.stone(r, at(x, y, .5), flat=.75, col=tint((172, 160, 142), U(p, .92, 1.08)), cuts=7)
    blades4(p, 38, 60, .4, (1.2, 2.4), w=.2); roots4(p, 9, 32, -14, 20, .9, (118, 92, 64), .8, 2, sw=1.6, fine=14)


LOOK4.update({
    "Stand": dict(no=73, size=1024), "StandStep": dict(no=73), "ArenaCap": dict(no=76), "ArenaPost": dict(no=76), "ArenaGate": dict(no=76, moss=.05), "ArenaBars": dict(no=27, see=76, rust=.9), "SandWeapons": dict(no=77, dirtc=(150, 124, 92), rust=.10), "LooseSword": dict(no=77, fit=.4, rust=.4), "LooseSpear": dict(no=77, fit=.4, rust=.4), "LooseShield": dict(no=77, fit=.4, rust=.4), "BronzeGong": dict(no=78, rust=.2), "StandArch": dict(no=73),
    "IsleA": dict(see=79, fit=0, light=.80, size=1024, streak=.3, dirt=.2), "IsleB": dict(see=79, fit=0, light=.80, size=1024, streak=.3, dirt=.2), "StepIsle": dict(no=80), "InvTree": dict(see=81, fit=0, light=.98, dirt=0, size=1024, ao=.62), "HangRoots": dict(no=82), "FlowerMat": dict(no=83, ao=.45, dirt=.1, fit=.6), "FloatRock": dict(see=84, fit=0, light=.80, dirt=.2), "FlowerArch": dict(no=85, moss=.10, ao=.62, gain=1.26), "InvFountain": dict(no=85, see=86, moss=.14), "Hedge": dict(see=87, fit=0, light=.80, moss=.06, ao=.75), "GardenLamp": dict(no=27, see=88, rust=.5, glow=((255, 196, 116), 2.4, .8), fit=.5), "VineBench": dict(no=89, moss=.12, ao=.7, gain=1.16), "GardenShears": dict(no=90, rust=.8), "TerraceRim": dict(no=85, moss=.10), "TerraceUnder": dict(no=85, moss=.05), "Arcade": dict(no=85, moss=.08, size=1024, light=1.12), "GardenSlab": dict(no=85, moss=.08, gain=1.2), "FountainJet": dict(see=86, fit=0), "EarthCeil": dict(see=82, fit=0, size=1024, light=1.35, dirt=0, ao=.45),
    "HangGarden": dict(see=82, fit=0, size=1024, light=1.2, dirt=0, ao=.5), "BushRose": dict(see=83, fit=0, light=1.0, size=1024, dirt=0, ao=.6), "BushViolet": dict(see=81, fit=0, light=1.0, size=1024, dirt=0, ao=.6), "BushGreen": dict(see=87, fit=0, light=1.0, size=1024, dirt=0, ao=.6),
    "Wisteria": dict(see=81, fit=0, light=1.05, size=512, dirt=0, ao=.45), "GrandIsle": dict(see=79, fit=0, light=.92, size=1024, streak=.3, dirt=.1),
})
# ── 여기까지 5 ──
