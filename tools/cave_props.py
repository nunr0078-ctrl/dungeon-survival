# 1층 수정동굴 소품을 블렌더로 직접 만드는 도구 (assets/floor1/1층_시안_소품*.jpg 의 번호를 따라 만듦)
# 블렌더 안에서: exec(compile(open(이 파일).read(), "cave_props", "exec"), {"OUT": 폴더 또는 None, "SHOT": 그림 경로 또는 None, "ONLY": 이름 목록 또는 None})
# 크기 1 = 로블록스 1스터드, 바닥 가운데가 기준점(천장에 다는 것은 위쪽 가운데). 앞면은 -Y(로블록스 +Z).
# 재질별로 메시를 나눠 이름을 「소품__재질」로 내보내고, 색은 꼭짓점 색(바탕색 × 그늘 × 모서리 밝기)으로 칠한다.
import json, math, os, random
import bpy, bmesh
from mathutils import Matrix, Vector, noise
from mathutils.bvhtree import BVHTree

TAU = math.tau
G = globals()
OUT, SHOT, ONLY = G.get("OUT"), G.get("SHOT"), G.get("ONLY")

ROCK, ROCK_D, ROCK_L = (168, 152, 141), (138, 124, 116), (190, 174, 161)  # 게임 재질(현무암)이 어두워 벽(지형 130,116,106)과 맞도록 밝게
DIRT, SOIL = (98, 81, 67), (74, 61, 52)
WOOD, WOOD_D, WOOD_L = (118, 87, 58), (84, 62, 44), (150, 112, 74)
ROPE, IRON, RUST, STEEL = (166, 140, 98), (106, 101, 100), (116, 78, 56), (150, 150, 152)
BONE, LEATHER, CLOTH = (208, 192, 160), (116, 82, 56), (122, 112, 94)
MOSS, MOSS_D, GRASS, CAP = (88, 106, 52), (62, 80, 40), (128, 142, 78), (216, 198, 164)
DARK = (26, 23, 26)


def V(*a): return Vector(a)
def rz(d): return Matrix.Rotation(math.radians(d), 4, "Z")
def rx(d): return Matrix.Rotation(math.radians(d), 4, "X")
def ry(d): return Matrix.Rotation(math.radians(d), 4, "Y")
def at(x=0, y=0, z=0): return Matrix.Translation((x, y, z))
def lerp(a, b, t): return a + (b - a) * t
def mix(a, b, t): return tuple(lerp(x, y, t) for x, y in zip(a, b))
def tint(c, k): return tuple(x * k for x in c)


_tmp = {}
def roughen(bm, k, R, amp=1.0, target=None):
    """큰 돌: 잘게 나눠 조각마다 조금씩 들어가고 나오게 하고 틈을 판 뒤, 면 수를 다시 줄인다."""
    s = max(1.5, k * .62); L = s * .2; o = V(R.uniform(0, 90), R.uniform(0, 90), R.uniform(0, 90)); a = min(.34, .034 * k) * amp
    bmesh.ops.triangulate(bm, faces=bm.faces[:])
    for _ in range(6):
        es = [e for e in bm.edges if e.calc_length() > L]
        if not es or len(bm.faces) > 7000: break
        bmesh.ops.subdivide_edges(bm, edges=es, cuts=1, use_grid_fill=False); bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 3])
    bm.normal_update(); mv = []
    for v in bm.verts:
        p = v.co / s + o; d, q = noise.voronoi(p); c = q[0]; h = noise.cell(c * 7.3 + o); t = noise.cell_vector(c * 5.1 + o) - V(.5, .5, .5); gap = max(0, 1 - (d[1] - d[0]) / .16)
        mv.append(v.normal * a * (1.5 * (h - .5) + 3.0 * (p - c).dot(t) + 1.0 * noise.noise(p * .5) - 1.3 * gap * gap * (noise.cell(c * 3.7 + q[1] * 3.7) > .5)))
    for v, d in zip(bm.verts, mv): v.co += d
    n = len(bm.faces); target = target or int(min(820, 70 + 90 * k ** .95))
    if n > target:
        me = bpy.data.meshes.new("t"); bm.to_mesh(me); ob = bpy.data.objects.new("t", me); sc = bpy.context.scene; sc.collection.objects.link(ob); md = ob.modifiers.new("d", "DECIMATE"); md.ratio = target / n
        dg = bpy.context.evaluated_depsgraph_get(); dg.update(); ev = ob.evaluated_get(dg); m2 = ev.to_mesh(); bm.clear(); bm.from_mesh(m2); ev.to_mesh_clear(); bpy.data.objects.remove(ob, do_unlink=True); bpy.data.meshes.remove(me)
    if not bm.faces.layers.int.get("edge"): bm.faces.layers.int.new("edge")
    for f in bm.faces: f[bm.faces.layers.int["edge"]] = 0


class Prop:
    """재질별로 꼭짓점·면·면 색을 모아 두었다가 마지막에 메시로 만든다."""
    def __init__(s, name, seed, ground=True):
        s.name, s.R, s.ground, s.d = name, random.Random(seed), ground, {}

    def raw(s, mat, vs, fs, cs, smooth=False):
        if mat == "Rock":  # 뒤틀린 네모는 그늘 계산이 틀려 까맣게 타므로 세모로
            q = [(f, c) for f, c in zip(fs, cs)]; fs, cs = [], []
            for f, c in q:
                for i in range(1, len(f) - 1): fs.append([f[0], f[i], f[i + 1]]); cs.append(c)
        d = s.d.setdefault(mat, dict(v=[], f=[], c=[], s=[])); n = len(d["v"])
        d["v"] += [Vector(v) for v in vs]; d["f"] += [[i + n for i in f] for f in fs]; d["c"] += list(cs); d["s"] += [smooth] * len(fs)

    def bm(s, mat, bm, m, col, edge=1.16, var=0.05, smooth=False, face_col=None):
        bm.normal_update(); bm.verts.index_update(); tag = bm.faces.layers.int.get("edge"); cs = []
        for f in bm.faces:
            c = face_col(f, m) if face_col else col; c = c or col
            cs.append(tint(c, (edge if tag and f[tag] else 1) * (1 + s.R.uniform(-var, var))))
        s.raw(mat, [m @ v.co for v in bm.verts], [[v.index for v in f.verts] for f in bm.faces], cs, smooth); bm.free()

    def tree(s, mats=None):
        vs, fs = [], []
        for k, d in s.d.items():
            if mats and k not in mats: continue
            n = len(vs); vs += d["v"]; fs += [[i + n for i in f] for f in d["f"]]
        return BVHTree.FromPolygons(vs, fs)

    # ── 돌: 상자를 평면으로 여러 번 깎아 큰 면이 살아 있는 덩어리 ──
    def chunk(s, dims, m=Matrix(), cuts=8, depth=(0.05, 0.2), bevel=0.05, taper=1.0, jit=0.06, col=ROCK, mat="Rock", front=False, base=True, var=0.06, face_col=None, rough=None, outline=None):
        R, bm = s.R, bmesh.new(); bmesh.ops.create_cube(bm, size=1); w, d, h = dims; k = min(dims)
        for v in bm.verts:
            t = taper if v.co.z > 0 else 1
            v.co = V(v.co.x * w * t, v.co.y * d * (t if not front else lerp(1, t, 0.6)), v.co.z * h) + V(*(R.uniform(-1, 1) * k * jit for _ in range(3)))
        if outline:  # 앞에서 본 윤곽을 직접 정한 판
            bm.clear(); vs = [bm.verts.new((x, y, z - h / 2)) for y in (-d / 2, d / 2) for x, z in outline]; q = len(outline)
            bm.faces.new(vs[:q]); bm.faces.new(vs[q:][::-1]); [bm.faces.new((vs[i], vs[i + q], vs[(i + 1) % q + q], vs[(i + 1) % q])) for i in range(q)]
        for _ in range(cuts):
            n = V(R.uniform(-1, 1) * (1 / max(w, .1)) ** .3, R.uniform(-1, 1) * (0.18 if front else 1), R.uniform(-0.25 if base else -1, 1)).normalized()
            if abs(n.x) > 0.93 or abs(n.z) > 0.93: n = (n + V(R.choice((-.5, .5)), 0, R.uniform(.2, .6))).normalized()
            lo, hi = min(v.co.dot(n) for v in bm.verts), max(v.co.dot(n) for v in bm.verts)
            r = bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=n * (hi - (hi - lo) * R.uniform(*depth)), plane_no=n, clear_outer=True, dist=1e-4)
            es = [e for e in r["geom_cut"] if isinstance(e, bmesh.types.BMEdge)]
            if es:
                try: bmesh.ops.edgeloop_fill(bm, edges=es)
                except Exception: bmesh.ops.holes_fill(bm, edges=es)
        bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=k * 0.03); bmesh.ops.dissolve_degenerate(bm, dist=1e-3, edges=bm.edges[:])
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:]); lay = bm.faces.layers.int.new("edge")
        if bevel:
            es = [e for e in bm.edges if len(e.link_faces) == 2 and e.calc_face_angle(0) > 0.3]
            r = bmesh.ops.bevel(bm, geom=es, offset=bevel * k, offset_type="OFFSET", segments=1, affect="EDGES", clamp_overlap=True)
            for f in r["faces"]: f[lay] = 1
        bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 4])
        ro = rough if rough is not None else (1 if mat == "Rock" and k > 1.05 else 0)
        if ro: roughen(bm, k, R, ro)
        s.bm(mat, bm, m, col, var=.025 if ro else var, face_col=face_col, smooth=bool(ro))

    def stone(s, r, m=Matrix(), flat=0.7, col=ROCK, mat="Rock", bevel=0.07, cuts=9, **k):
        s.chunk((r * 2 * s.R.uniform(.9, 1.15), r * 2 * s.R.uniform(.85, 1.1), r * 2 * flat), m @ rz(s.R.uniform(0, 360)), cuts=cuts, depth=(0.08, 0.27), bevel=bevel, col=tint(col, s.R.uniform(.9, 1.1)), mat=mat, base=False, **k)

    # ── 길쭉한 것: 막대·밧줄·뼈·뿌리 ──
    def tube(s, pts, rad, m=Matrix(), sides=6, col=WOOD, mat="Wood", cap=None, smooth=False, braid=None, rough=0.0, var=0.05, caps=True):
        P = [Vector(p) for p in pts]; n = len(P); rad = rad if isinstance(rad, (list, tuple)) else [rad] * n
        vs, fs, cs = [], [], []; up = V(0.13, 0.31, 0.94)
        for i, p in enumerate(P):
            t = (P[min(i + 1, n - 1)] - P[max(i - 1, 0)]).normalized(); a = t.cross(up)
            if a.length < 0.05: a = t.cross(V(1, 0, 0))
            a.normalize(); b = t.cross(a)
            for j in range(sides):
                w = TAU * j / sides; q = rad[i] * (1 + s.R.uniform(-rough, rough)); vs.append(m @ (p + (a * math.cos(w) + b * math.sin(w)) * q))
        for i in range(n - 1):
            for j in range(sides):
                k = (j + 1) % sides; fs.append([i * sides + j, i * sides + k, (i + 1) * sides + k, (i + 1) * sides + j])
                c = col if not braid else (col if (i + j) % 2 else braid); cs.append(tint(c, 1 + s.R.uniform(-var, var)))
        if caps:
            fs += [list(range(sides))[::-1], [(n - 1) * sides + j for j in range(sides)]]; cs += [cap or tint(col, 1.2)] * 2
        s.raw(mat, vs, fs, cs, smooth); return P

    def stick(s, a, b, r, m=Matrix(), bend=0.04, segs=4, **k):
        a, b = Vector(a), Vector(b); L = (b - a).length; o = V(*(s.R.uniform(-1, 1) for _ in range(3))) * L * bend
        r2 = k.pop("tip", 0.75) * r
        return s.tube([a.lerp(b, i / segs) + o * math.sin(math.pi * i / segs) + V(*(s.R.uniform(-1, 1) for _ in range(3))) * r * .25 for i in range(segs + 1)], [lerp(r, r2, i / segs) for i in range(segs + 1)], m, rough=0.1, **k)

    def rope(s, pts, r=0.09, m=Matrix(), sides=5, **k): s.tube(pts, r, m, sides=sides, col=ROPE, braid=tint(ROPE, .72), mat="Rope", **k)

    def coil(s, c, R0, r, turns=2.6, m=Matrix(), n=14):
        s.rope([V(c[0] + math.cos(t) * (R0 + s.R.uniform(-.08, .08) * R0), c[1] + math.sin(t) * (R0 + s.R.uniform(-.08, .08) * R0), c[2] + r + (t / TAU) * r * 1.1) for t in [TAU * turns * i / (turns * n) for i in range(int(turns * n) + 1)]], r, m)

    def wrap(s, p, R0, r, turns=3, m=Matrix(), h=None):  # 막대에 감은 밧줄
        n = 7; h = h or r * 2 * turns
        s.rope([V(p[0] + math.cos(TAU * i / n) * R0, p[1] + math.sin(TAU * i / n) * R0, p[2] + h * i / (n * turns)) for i in range(int(n * turns) + 1)], r, m, sides=4)

    def bone(s, a, b, r, m=Matrix(), col=BONE):
        a, b = Vector(a), Vector(b); d = (b - a).normalized(); side = d.cross(V(.2, .3, .9)).normalized()
        col = tint(col, s.R.uniform(.86, 1.05)); s.tube([a, a.lerp(b, .18), a.lerp(b, .5), a.lerp(b, .82), b], [r * 1.25, r * .8, r * .68, r * .8, r * 1.25], m, sides=6, col=col, mat="Bone", smooth=True, cap=col)
        for p in (a, b):
            for q in (-1, 1): s.ball(p + side * q * r * .8 + d * (r * .3 if p == b else -r * .3), r * 1.05, m, col=col, mat="Bone")

    def ball(s, p, r, m=Matrix(), col=BONE, mat="Bone", sub=1, squash=(1, 1, 1), smooth=True, var=.03, noisy=0):
        bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=1)
        for v in bm.verts:
            v.co *= 1 + noisy * noise.noise(v.co * 1.7 + V(*p)); v.co = V(v.co.x * r * squash[0], v.co.y * r * squash[1], v.co.z * r * squash[2])
        s.bm(mat, bm, m @ at(*p), col, var=var, smooth=smooth)

    def skull(s, p, r, m=Matrix()):
        q = m @ at(*p); s.ball((0, 0.1 * r, 0), r, q, sub=2, squash=(.86, 1.05, .9)); s.chunk((r * 1.0, r * .7, r * .55), q @ at(0, -r * .62, -r * .55), cuts=2, bevel=.12, col=BONE, mat="Bone", jit=.03)
        for x in (-1, 1): s.ball((x * r * .36, -r * .8, -r * .08), r * .25, q, col=DARK, mat="Dark", sub=1, squash=(1, .6, 1.05))
        s.ball((0, -r * .93, -r * .38), r * .12, q, col=DARK, mat="Dark", sub=1)

    # ── 칼날: 마름모 단면, 이 빠진 날 ──
    def blade(s, L, w, m=Matrix(), t=0.09, col=STEEL, rust=0.5, nick=0.18, tip=0.22, mat="Iron"):
        n = 9; vs, fs, cs = [], [], []; o = s.R.uniform(0, 99)
        for i in range(n + 1):
            u = i / n; ww = w * (1 if u < 1 - tip else max(0.05, (1 - u) / tip)) * .5
            l, r = ww * (1 - s.R.uniform(0, nick)), ww * (1 - s.R.uniform(0, nick)); z = L * u
            vs += [m @ V(-l, 0, z), m @ V(0, -t, z), m @ V(r, 0, z), m @ V(0, t, z)]
        for i in range(n):
            for j in range(4):
                k = (j + 1) % 4; fs.append([i * 4 + j, i * 4 + k, (i + 1) * 4 + k, (i + 1) * 4 + j]); c = mix(col, RUST, min(1, max(0, rust * (1.35 - .8 * i / n) + .3 * noise.noise(V(i * .4 + o, j * .5, 0)))))
                cs.append(tint(c, 1.12 if j in (0, 3) else .94))
        fs += [[3, 2, 1, 0], [n * 4 + j for j in range(4)]]; cs += [tint(col, .8)] * 2; s.raw(mat, vs, fs, cs)

    # ── 천·가죽: 두께 있는 물결 판, 가장자리는 해짐 ──
    def cloth(s, fn, nu=8, nv=8, m=Matrix(), col=LEATHER, th=0.07, ragged=0.35, mat="Cloth", stain=0.25):
        g = [[Vector(fn(i / nu, j / nv)) for j in range(nv + 1)] for i in range(nu + 1)]
        if ragged:
            for i in range(nu + 1): g[i][nv] = g[i][nv].lerp(g[i][nv - 1], s.R.uniform(0, ragged) * 1.4); g[i][0] = g[i][0].lerp(g[i][1], s.R.uniform(0, ragged) * .5)
            for j in range(nv + 1): g[0][j] = g[0][j].lerp(g[1][j], s.R.uniform(0, ragged)); g[nu][j] = g[nu][j].lerp(g[nu - 1][j], s.R.uniform(0, ragged))
        nrm = [[None] * (nv + 1) for _ in range(nu + 1)]
        for i in range(nu + 1):
            for j in range(nv + 1):
                a = g[min(i + 1, nu)][j] - g[max(i - 1, 0)][j]; b = g[i][min(j + 1, nv)] - g[i][max(j - 1, 0)]; nrm[i][j] = a.cross(b).normalized() if a.cross(b).length > 1e-6 else V(0, 0, 1)
        W = nv + 1; N = (nu + 1) * W; vs = [m @ (g[i][j] + nrm[i][j] * th / 2) for i in range(nu + 1) for j in range(W)] + [m @ (g[i][j] - nrm[i][j] * th / 2) for i in range(nu + 1) for j in range(W)]
        fs, cs = [], []; ix = lambda i, j, k=0: i * W + j + N * k; o = s.R.uniform(0, 50)
        for i in range(nu):
            for j in range(nv):
                c = tint(col, 1 + stain * noise.noise(g[i][j] * 1.3 + V(o, o, 0)))
                fs += [[ix(i, j), ix(i + 1, j), ix(i + 1, j + 1), ix(i, j + 1)], [ix(i, j, 1), ix(i, j + 1, 1), ix(i + 1, j + 1, 1), ix(i + 1, j, 1)]]; cs += [c, tint(c, .85)]
        for i in range(nu): fs += [[ix(i, 0, 1), ix(i + 1, 0, 1), ix(i + 1, 0), ix(i, 0)], [ix(i, nv), ix(i + 1, nv), ix(i + 1, nv, 1), ix(i, nv, 1)]]; cs += [tint(col, 1.18)] * 2
        for j in range(nv): fs += [[ix(0, j), ix(0, j + 1), ix(0, j + 1, 1), ix(0, j, 1)], [ix(nu, j, 1), ix(nu, j + 1, 1), ix(nu, j + 1), ix(nu, j)]]; cs += [tint(col, 1.18)] * 2
        s.raw(mat, vs, fs, cs, True)

    # ── 풀잎·이끼 술 ──
    def tuft(s, p, n=9, h=1.4, m=Matrix(), col=GRASS, spread=0.35, w=0.09, lean=0.45, mat="Leaf"):
        for _ in range(n):
            a = s.R.uniform(0, TAU); d = V(math.cos(a), math.sin(a), 0); hh = h * s.R.uniform(.55, 1.1); b = Vector(p) + d * s.R.uniform(0, spread); sd = V(-d.y, d.x, 0) * w; le = s.R.uniform(.2, 1) * lean * hh
            pts = [b, b + V(0, 0, hh * .55) + d * le * .3, b + V(0, 0, hh) + d * le]; vs = [m @ (pts[0] - sd), m @ (pts[0] + sd), m @ (pts[1] + sd * .7), m @ (pts[1] - sd * .7), m @ pts[2]]; c = tint(col, s.R.uniform(.75, 1.15))
            s.raw(mat, vs, [[0, 1, 2, 3], [3, 2, 1, 0], [3, 2, 4], [4, 2, 3]], [tint(c, .78), tint(c, .78), tint(c, 1.12), tint(c, 1.12)])

    def hang(s, p, L, n=5, m=Matrix(), col=MOSS_D, w=0.28):  # 늘어진 이끼
        for _ in range(n):
            a = s.R.uniform(0, TAU); d = V(math.cos(a), math.sin(a), 0) * w; b = Vector(p) + V(s.R.uniform(-.5, .5), s.R.uniform(-.5, .5), 0) * w * 3; LL = L * s.R.uniform(.45, 1); k = 5; vs, fs, cs = [], [], []
            for i in range(k + 1):
                u = i / k; q = b + V(s.R.uniform(-.1, .1), s.R.uniform(-.1, .1), -LL * u); ww = (1 - u * .85) * s.R.uniform(.6, 1.2); vs += [m @ (q - d * ww), m @ (q + d * ww)]
            for i in range(k):
                f = [i * 2, i * 2 + 1, i * 2 + 3, i * 2 + 2]; fs += [f, f[::-1]]; cs += [tint(col, s.R.uniform(.8, 1.2))] * 2
            s.raw("Leaf", vs, fs, cs)

    # ── 이미 만든 돌 위에 덮는 것 ──
    def moss_cap(s, box, zmin, n=16, off=0.12, col=MOSS, wob=1.0, scale=.35, nz=0.25):
        t = s.tree(["Rock"]); x0, y0, x1, y1 = box; o = s.R.uniform(0, 99); g = {}
        for i in range(n + 1):
            for j in range(n + 1):
                x, y = lerp(x0, x1, i / n), lerp(y0, y1, j / n); h = t.ray_cast(V(x, y, 200), V(0, 0, -1))
                if h[0] and h[1].z > nz and h[0].z > zmin + wob * noise.noise(V(x * scale + o, y * scale, 3)): g[i, j] = (h[0], h[1])
        idx, vs = {}, []
        for (i, j), (p, nn) in g.items():
            rim = sum((i + a, j + b) in g for a in (-1, 0, 1) for b in (-1, 0, 1)) < 9; idx[i, j] = len(vs)
            vs.append(p + nn * (-.06 if rim else off * (1 + .7 * noise.noise(p * 1.9))) + V(s.R.uniform(-.1, .1), s.R.uniform(-.1, .1), -.18 * off if rim else 0))
        fs, cs = [], []
        for i in range(n):
            for j in range(n):
                q = [(i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)]
                if all(k in idx for k in q): fs += [[idx[q[0]], idx[q[1]], idx[q[2]]], [idx[q[0]], idx[q[2]], idx[q[3]]]]; c = tint(mix(col, MOSS_D, .5 + .5 * noise.noise(V(i * .4 + o, j * .4, 0))), s.R.uniform(.92, 1.1)); cs += [c, tint(c, 1.05)]
        if fs: s.raw("Moss", vs, fs, cs, True)

    def decal(s, pts, widths, dirn=V(0, 1, 0), src=(0, -60, 0), col=DARK, mat="Dark", off=0.03, mats=("Rock",), sub=0.35):  # 표면을 따라 붙는 띠(금·발톱 자국·분필)
        t = s.tree(mats); P = [Vector((p[0], 0, p[1])) for p in pts]; L = []; W = []
        for i in range(len(P) - 1):
            k = max(1, int((P[i + 1] - P[i]).length / sub))
            for a in range(k): L.append(P[i].lerp(P[i + 1], a / k)); W.append(lerp(widths[i], widths[i + 1], a / k))
        L.append(P[-1]); W.append(widths[-1]); vs, ok = [], []
        for i, p in enumerate(L):
            d = (L[min(i + 1, len(L) - 1)] - L[max(i - 1, 0)]).normalized(); sd = V(-d.z, 0, d.x) * W[i] / 2
            for q in (p + sd, p - sd):
                h = t.ray_cast(q + Vector(src), dirn); ok.append(h[0] is not None); vs.append(h[0] + (h[1] * off if h[1].dot(dirn) < 0 else -h[1] * off) if h[0] else q)
        fs = [[i * 2, i * 2 + 1, i * 2 + 3, i * 2 + 2] for i in range(len(L) - 1) if all(ok[i * 2 + k] for k in range(4))]
        if not fs: return
        a, b, c = (vs[fs[0][k]] for k in range(3))
        if (b - a).cross(c - a).dot(dirn) > 0: fs = [f[::-1] for f in fs]
        s.raw(mat, vs, fs, [col] * len(fs))

    def scatter(s, n, r0, r1, size, m=Matrix(), col=ROCK, flat=.65, sink=.25, arc=(0, TAU), bevel=.07, cuts=7):
        for _ in range(n):
            a = s.R.uniform(*arc); r = math.sqrt(lerp(r0 * r0, r1 * r1, s.R.random())); q = s.R.uniform(*size)
            s.stone(q, m @ at(math.cos(a) * r, math.sin(a) * r, q * (flat - sink)) @ rx(s.R.uniform(-18, 18)), flat=flat, col=col, bevel=bevel if q > .35 else 0, cuts=cuts)

    def ground_patch(s, r, h, col=DIRT, n=18, rings=4, mat="Dirt", hole=0.0, m=Matrix(), squash=1.0):  # 낮은 흙더미·발자국 흙
        o = s.R.uniform(0, 99); vs = [V(0, 0, h)]; fs, cs = [], []
        for k in range(1, rings + 1):
            u = k / rings
            for i in range(n):
                a = TAU * i / n; rr = r * u * (1 + (.16 * noise.noise(V(math.cos(a) * 1.6 + o, math.sin(a) * 1.6, 1)) + s.R.uniform(-.04, .04)) * u)
                vs.append(V(math.cos(a) * rr, math.sin(a) * rr * squash, h * (1 - u ** 1.6) + (0 if k == rings else s.R.uniform(-.06, .06) * h) - (.08 if k == rings else 0)))
        for i in range(n): fs.append([0, 1 + i, 1 + (i + 1) % n]); cs.append(tint(col, s.R.uniform(.9, 1.1)))
        for k in range(rings - 1):
            for i in range(n):
                a, b = 1 + k * n + i, 1 + k * n + (i + 1) % n; fs.append([a, a + n, b + n, b]); cs.append(tint(col, s.R.uniform(.9, 1.1)))
        s.raw(mat, [m @ v for v in vs], fs, cs)

    def lathe(s, prof, m=Matrix(), n=14, col=ROCK, mat="Rock", smooth=False, rough=0.0, cols=None):
        vs, fs, cs = [], [], []; o = s.R.uniform(0, 99)
        for i, (r, z) in enumerate(prof):
            for j in range(n):
                a = TAU * j / n; q = r * (1 + rough * noise.noise(V(math.cos(a) * 1.5 + o, math.sin(a) * 1.5, z * .5))); vs.append(m @ V(math.cos(a) * q, math.sin(a) * q, z))
        for i in range(len(prof) - 1):
            for j in range(n):
                k = (j + 1) % n; fs.append([i * n + j, i * n + k, (i + 1) * n + k, (i + 1) * n + j]); cs.append(tint(cols[i] if cols else col, s.R.uniform(.94, 1.06)))
        s.raw(mat, vs, fs, cs, smooth)

    def spike(s, p, r, h, m=Matrix(), up=1, segs=5, col=ROCK, sides=8, lean=(0, 0), bulge=.22):  # 석순·종유석: 마디가 진 뾰족 돌
        vs, fs, cs = [], [], []; p = Vector(p)
        for i in range(segs + 1):
            u = i / segs; rr = r * (1 - u) ** .8 * (1 + (bulge * s.R.uniform(-1, 1) if 0 < i < segs else 0)) + r * .08; tw = i * .35 + s.R.uniform(-.1, .1)
            for j in range(sides): a = TAU * j / sides + tw; q = rr * (1 + s.R.uniform(-.13, .13)); vs.append(m @ (p + V(math.cos(a) * q + lean[0] * u * h, math.sin(a) * q + lean[1] * u * h, up * (u * h + (s.R.uniform(-.06, .06) * h if 0 < i < segs else 0)))))
        for i in range(segs):
            for j in range(sides): k = (j + 1) % sides; f = [i * sides + j, i * sides + k, (i + 1) * sides + k, (i + 1) * sides + j]; fs.append(f if up > 0 else f[::-1]); cs.append(tint(mix(col, ROCK_L, .5 * i / segs), s.R.uniform(.9, 1.1)))
        f = [segs * sides + j for j in range(sides)]; fs.append(f if up > 0 else f[::-1]); cs.append(ROCK_L); s.raw("Rock", vs, fs, cs, True)

    # ── 마무리: 그늘·얼룩을 칠해 메시로 ──
    def build(s, coll):
        allv = [v for d in s.d.values() for v in d["v"]]; lo, hi = [min(v[i] for v in allv) for i in range(3)], [max(v[i] for v in allv) for i in range(3)]
        H = max(hi[2] - lo[2], .1); size = max(hi[i] - lo[i] for i in range(3)); T = s.tree(); reach = min(6, max(.8, size * .35)); out = []
        dirs = [Vector((math.cos(i * 2.4) * math.sqrt(1 - z * z), math.sin(i * 2.4) * math.sqrt(1 - z * z), z)) for i, z in ((i, 1 - (i + .5) / 16) for i in range(16))]
        for mat, d in s.d.items():
            me = bpy.data.meshes.new(f"{s.name}__{mat}"); me.from_pydata(d["v"], [], d["f"]); me.update(); col = me.color_attributes.new("Col", "BYTE_COLOR", "CORNER"); cache = {}
            cu = [0.0] * len(me.vertices); ct = [0] * len(me.vertices); vn = [v.normal.copy() for v in me.vertices]
            for e in me.edges:
                i, j = e.vertices; q = me.vertices[i].co - me.vertices[j].co; L = q.length or 1; cu[i] += vn[i].dot(q) / L; cu[j] -= vn[j].dot(q) / L; ct[i] += 1; ct[j] += 1
            for p in me.polygons:
                p.use_smooth = d["s"][p.index]; base = d["c"][p.index]; n = p.normal; c = p.center; rot = V(0, 0, 1).rotation_difference(n)
                for li in p.loop_indices:
                    vi = me.loops[li].vertex_index; co = me.vertices[vi].co; q = co.lerp(c, .12) + n * .02; key = (vi, p.index if not p.use_smooth else -1); a = cache.get(key)
                    if a is None:
                        hit = 0
                        for w in dirs:
                            r = rot @ w; h = T.ray_cast(q, r, reach)
                            if h[0]: hit += 1 - h[3] / reach
                            elif s.ground and r.z < 0 and q.z / -r.z < reach: hit += (1 - q.z / -r.z / reach) * .8
                        a = cache[key] = 1 - .72 * min(1, hit / 16 * 1.5)
                    k = 1 if mat in ("Glow", "Chalk", "Leaf") else a * (.88 + .12 * (co.z - lo[2]) / H) * (1 + .09 * n.z) * (1 + .09 * noise.noise(co * .55 + V(7, 3, 1)) + .05 * noise.noise(co * 2.1))
                    if mat == "Rock":
                        if p.use_smooth: k *= 1 + max(-.3, min(.34, 1.25 * cu[vi] / max(1, ct[vi]) - .05))
                        if s.ground and co.z < 1.3: base = mix(d["c"][p.index], DIRT, .5 * (1 - max(0, co.z) / 1.3))
                    col.data[li].color_srgb = (*(min(1, max(0, x / 255 * k)) for x in base), 1)
            if hasattr(me, "set_sharp_from_angle"): me.set_sharp_from_angle(angle=math.radians(24))
            o = bpy.data.objects.new(me.name, me); coll.objects.link(o); me.materials.append(material(mat)); o["b"] = [hi[0] - lo[0], hi[1] - lo[1], hi[2] - lo[2]]; out.append(o)
        return out


MATS = {"Rock": .92, "Wood": .85, "Rope": .95, "Iron": .45, "Bone": .7, "Cloth": .95, "Moss": 1, "Leaf": 1, "Dirt": 1, "Dark": 1, "Glow": 1, "Chalk": 1, "Water": .1, "Cube": .25}


def material(k):
    m = bpy.data.materials.get("F1_" + k)
    if m: return m
    m = bpy.data.materials.new("F1_" + k); m.use_nodes = True; t = m.node_tree; t.nodes.clear(); out = t.nodes.new("ShaderNodeOutputMaterial"); b = t.nodes.new("ShaderNodeBsdfPrincipled"); v = t.nodes.new("ShaderNodeVertexColor"); v.layer_name = "Col"
    t.links.new(v.outputs[0], b.inputs["Base Color"]); b.inputs["Roughness"].default_value = MATS[k]; b.inputs["Metallic"].default_value = .6 if k == "Iron" else 0
    if k in ("Glow", "Cube"): t.links.new(v.outputs[0], b.inputs["Emission Color"]); b.inputs["Emission Strength"].default_value = 1.2 if k == "Glow" else .35
    t.links.new(b.outputs[0], out.inputs[0]); return m


PROPS = {}
def prop(seed, ground=True):
    def deco(fn):
        def run(): p = Prop(fn.__name__, seed, ground); fn(p); return p
        PROPS[fn.__name__] = run; return fn
    return deco


# ════ 비석·벽·바닥 뼈대 ════
@prop(11)
def Stele(p):  # 포탈 비석: 무늬 없는 닳은 돌판. 금은 평소엔 어둡고 열리면 빛남(Glow)
    p.chunk((6.4, 2.1, 10.6), at(0, 0, 4.9) @ ry(1.2), cuts=3, depth=(.02, .05), bevel=.13, front=True, rough=.75, outline=((-3.0, 0), (-3.2, 3.2), (-3.0, 6.4), (-2.65, 8.8), (-1.7, 10.1), (.1, 10.6), (1.6, 10.0), (2.5, 8.3), (2.95, 5.6), (3.2, 2.6), (3.1, 0)))
    for x, y, r in ((-3.1, -.7, 1.1), (3.0, .5, 1.25), (1.7, -1.4, .7), (-1.4, 1.3, .8), (3.9, -1.0, .5)): p.stone(r, at(x, y, r * .35), flat=.7)
    for y, d in ((-60, 1), (60, -1)):
        for pts, w in (([(-.5, 10), (-.2, 8.6), (-.9, 7.3), (-.1, 6.0), (-.55, 4.6), (.35, 3.2), (.05, 1.6), (.5, .2)], [.1, .2, .26, .32, .3, .26, .2, .12]), ([(-.1, 6.0), (.9, 6.5), (1.5, 7.6), (2.3, 8.0)], [.24, .2, .13, .04]), ([(-.55, 4.6), (-1.5, 4.1), (-1.9, 3.0), (-2.7, 2.6)], [.22, .18, .12, .04]), ([(.35, 3.2), (1.3, 2.7), (1.7, 1.7)], [.2, .14, .04]), ([(-.9, 7.3), (-1.7, 7.8)], [.16, .04])):
            p.decal([(q[0] * d, q[1]) for q in pts], w, dirn=V(0, d, 0), src=(0, y, 0), col=(168, 214, 255), mat="Glow")


@prop(12)
def MonumentPlate(p):  # 대현자의 기념비(13번): 액자처럼 파인 넓은 판, 세로로 새긴 글, 아래에 마석 홈 넷
    p.chunk((11.4, 1.5, 12.6), at(0, .75, 6.2), cuts=3, depth=(.01, .03), bevel=.1, jit=.01, rough=.12, front=True)  # 뒤판(글을 새길 면이라 고르게)
    for x, z, w, h in ((-5.9, 6.3, 1.7, 13), (5.9, 6.3, 1.7, 13), (0, 12.7, 13.2, 1.7), (0, .75, 12.8, 1.9)): p.chunk((w, 2.8, h), at(x, 0, z), cuts=5, depth=(.03, .1), bevel=.12, jit=.05, rough=.5)
    p.chunk((10.6, 1.5, 1.1), at(0, -1.1, 1.95), cuts=4, depth=(.03, .1), bevel=.14, jit=.05, rough=.4)
    for i in range(4):
        x = -3.6 + i * 2.4; p.chunk((1.15, .3, 1.15), at(x, -.12, 3.05), cuts=2, depth=(.05, .1), bevel=.14, jit=.04, col=(30, 27, 28), mat="Dark"); p.chunk((1.6, .5, .3), at(x, -.3, 3.78), cuts=2, bevel=.18, jit=.05)
    for c in range(4):  # 새긴 글 (획을 어두운 홈으로)
        x0 = -3.3 + c * 2.2; z = 11.2
        while z > 4.6:
            n = p.R.randint(2, 4); h = p.R.uniform(.55, .85)
            for _ in range(n):
                a = p.R.choice((0, 1, 1, 2)); cx, cz = x0 + p.R.uniform(-.28, .28), z - p.R.uniform(0, h * .8)
                if a == 0: pts = [(cx - .34, cz + .04), (cx, cz), (cx + .34, cz + .07)]
                elif a == 1: pts = [(cx, cz + h * .4), (cx + .06, cz), (cx - .1, cz - h * .35)]
                else: pts = [(cx - .25, cz + .2), (cx + .16, cz + .12), (cx + .24, cz - .12), (cx, cz - .27)]
                p.decal(pts, [.05, .13, .06] if len(pts) == 3 else [.05, .13, .11, .05], col=(58, 50, 48), mat="Dark", off=.025, sub=.2)
            z -= h + .32
    p.scatter(7, 6.6, 8.2, (.3, .8), arc=(math.pi, TAU))


@prop(21)
def Pillar(p):
    p.chunk((7.4, 6.8, 15), at(0, 0, 7.2) @ rz(4), cuts=10, depth=(.04, .13), bevel=.05, taper=.92, jit=.05); p.scatter(6, 4.2, 5.6, (.5, 1.2))


@prop(22)
def PillarBroken(p):
    p.chunk((7.2, 6.8, 8), at(0, 0, 3.6) @ rz(-5), cuts=4, depth=(.03, .1), bevel=.05, outline=((-3.6, 0), (-3.6, 7.8), (-1.9, 8.3), (-.6, 6.9), (1.2, 6.2), (2.1, 4.7), (3.6, 4.2), (3.6, 0)))
    p.chunk((6.6, 5.6, 5), at(8.2, -1.5, 2.1) @ rz(24) @ ry(64), cuts=9, bevel=.05); p.scatter(9, 4.4, 8, (.4, 1.2))


@prop(23)
def Dais(p):
    p.chunk((17, 13, 3), at(0, 2, .5), cuts=7, depth=(.02, .07), bevel=.1, jit=.03, rough=.5)
    for i, (w, y, h) in enumerate(((13, -5.4, 1.3), (12, -7.7, .65))): p.chunk((w, 4.2, 1.5), at(1 - i * .7, y, h - .75), cuts=4, depth=(.02, .08), bevel=.12, jit=.04, rough=.4)
    p.scatter(8, 8.5, 11, (.35, .9))


@prop(24)
def RubbleWall(p):  # 돌을 쌓아 만든 벽이 비스듬히 무너진 것
    for r in range(4):
        x = -8 + p.R.uniform(-.5, .5); end = 8.5 - r * 3.6 + p.R.uniform(-.8, .8)
        while x < end:
            w = p.R.uniform(3, 4.8); p.chunk((w * .98, 3.4 * p.R.uniform(.85, 1.1), 2.5), at(x + w / 2, p.R.uniform(-.25, .25), 1.15 + r * 2.3) @ rz(p.R.uniform(-6, 6)) @ ry(p.R.uniform(-4, 4)), cuts=6, depth=(.05, .18), bevel=.07, col=tint(ROCK, p.R.uniform(.88, 1.12))); x += w
    for x, y, r in ((9.6, -1, 1.5), (7.5, -3.2, 1.2), (3.5, -3.6, .9), (11, 1.2, .9), (-3, -3.2, .7), (5.5, 3.1, 1.1), (12.6, -.8, .6)): p.stone(r, at(x, y, r * .55))


@prop(25)
def CaveIn(p):  # 벽에 기대는 큰 무너짐 (뒤쪽 +Y 가 벽)
    for x, y, z, w, d, h, a in ((-7, 3, 3.6, 9, 7, 9, 12), (3, 4, 4.8, 10, 7, 12, -14), (10, 3.4, 2.8, 7, 6, 7, 28), (-1.5, 4.5, 10.4, 7, 5, 6, 30), (-12, 3.6, 2, 5, 5, 5, -20)): p.chunk((w, d, h), at(x, y, z) @ rz(a) @ ry(p.R.uniform(-16, 16)), cuts=10, depth=(.06, .22), bevel=.05, col=tint(ROCK, p.R.uniform(.88, 1.08)))
    for x, y, r in ((-4, -2, 2.3), (3, -2.6, 2.7), (8, -1.7, 2.0), (-9.4, -1.6, 1.8), (0, -4.6, 1.5), (5.6, -5.3, 1.1), (-6.4, -4.5, 1.0), (12.5, -1.4, 1.2), (-2.6, -6.4, .7), (9, -4.6, .8), (2.6, -7, .6)): p.stone(r, at(x, y, r * .55) @ rx(p.R.uniform(-15, 15)), bevel=.06)


@prop(26)
def FlatRock(p):
    p.chunk((13, 8.5, 2.8), at(0, 0, .4), cuts=9, depth=(.03, .12), bevel=.1, jit=.05, rough=.7); p.chunk((5, 3.4, 1.6), at(-5.5, -4, .3) @ rz(20), cuts=6, bevel=.1); p.chunk((3.6, 3, 1.4), at(6.2, 3.3, .3) @ rz(50), cuts=6, bevel=.1); p.scatter(6, 6.5, 8.5, (.3, .7))


@prop(27)
def PebblesA(p): p.scatter(20, 0, 5.6, (.18, .62), cuts=5); p.scatter(3, 1, 4.5, (.7, 1.0))
@prop(28)
def PebblesB(p): p.scatter(15, 0, 4.4, (.16, .5), cuts=5); p.scatter(2, 0, 3, (.8, 1.3))


@prop(31)
def BoulderA(p): p.chunk((5, 4.4, 4.2), at(0, 0, 1.7), cuts=14, depth=(.07, .22), bevel=.05); p.stone(1.1, at(2.9, -1.2, .5)); p.scatter(4, 3, 4.4, (.25, .6))
@prop(32)
def BoulderB(p): p.chunk((9, 7, 7.6), at(0, 0, 3), cuts=15, depth=(.07, .22), bevel=.045); p.chunk((5, 4.6, 4.2), at(5, -2.2, 1.6) @ rz(30), cuts=12, bevel=.05); p.stone(1.4, at(-4.6, -2.8, .7)); p.scatter(6, 5.5, 7.5, (.3, .8))
@prop(33)
def BoulderC(p): p.chunk((13, 10, 12), at(0, 0, 4.9) @ ry(6), cuts=17, depth=(.06, .2), bevel=.04); p.chunk((7, 6, 6), at(-7, -2, 2.4) @ rz(-20), cuts=13, bevel=.05); p.chunk((5, 5, 3.6), at(6.4, -3.6, 1.3) @ rz(15), cuts=11, bevel=.06); p.scatter(8, 8, 10.5, (.4, 1.1))


@prop(34)
def StalagmiteA(p):
    p.ground_patch(5.6, 1.1, col=ROCK_D, mat="Rock", n=14)
    for x, y, r, h in ((0, .4, 2.1, 10.5), (-3.1, -.4, 1.4, 6.2), (2.9, -.9, 1.2, 5.2), (1.2, -2.7, .8, 2.7), (-1.4, 2.7, .9, 3.6)): p.spike((x, y, .2), r, h, lean=(p.R.uniform(-.06, .06), p.R.uniform(-.06, .06)))
    p.scatter(6, 4, 6, (.3, .7))
@prop(35)
def StalagmiteB(p):
    for x, y, r, h in ((0, 0, 1.5, 5.4), (1.9, -.5, .95, 3.1), (-1.5, .9, .8, 2.4), (.4, -1.7, .6, 1.6)): p.spike((x, y, -.1), r, h, segs=4, lean=(p.R.uniform(-.08, .08), 0))
    p.scatter(5, 1.8, 3.4, (.25, .55))


@prop(36, False)
def StalactiteA(p):
    for x, y, w, d, h in ((-3.4, 0, 6, 5, 2.6), (2.6, .6, 7, 5.6, 3), (.2, -2.2, 5, 4, 2.2)): p.chunk((w, d, h), at(x, y, -h * .2) @ rz(p.R.uniform(-20, 20)), cuts=7, bevel=.06, base=False)
    for x, y, r, h in ((-3.6, 0, 1.4, 9.5), (3.2, .6, 1.5, 7.6), (0, -1.6, 1.1, 5.4), (-1.6, 1.4, .8, 4), (5.0, -.4, .8, 4.6), (-5.4, .7, .7, 3.4), (1.4, 1.8, .6, 3)): p.spike((x, y, -1.2), r, h, up=-1, segs=5)
@prop(37, False)
def StalactiteB(p):
    p.chunk((5, 4.4, 2), at(0, 0, -.4), cuts=7, bevel=.07, base=False)
    for x, y, r, h in ((-.8, 0, 1.1, 5.6), (1.2, .4, .85, 3.7), (.2, -1.2, .6, 2.6), (-1.7, .9, .5, 2)): p.spike((x, y, -.9), r, h, up=-1, segs=4)


@prop(38, False)
def Column(p):  # 천장까지 붙은 돌기둥. 높이 40 기준으로 만들고 게임에서 세로만 맞춤
    prof = [(8.2, -1), (6.6, 1.5), (5.0, 4.5), (3.9, 9), (3.3, 15), (3.0, 21), (3.4, 27), (4.4, 32), (6.0, 36), (8.4, 39.5), (9.4, 41)]
    vs, fs, cs = [], [], []; n = 12
    for i, (r, z) in enumerate(prof):
        for j in range(n): a = TAU * j / n + i * .12; q = r * (1 + p.R.uniform(-.11, .11)); vs.append(V(math.cos(a) * q, math.sin(a) * q, z + p.R.uniform(-.7, .7)))
    for i in range(len(prof) - 1):
        for j in range(n): k = (j + 1) % n; fs.append([i * n + j, i * n + k, (i + 1) * n + k, (i + 1) * n + j]); cs.append(tint(ROCK, p.R.uniform(.88, 1.12)))
    bm = bmesh.new(); bv = [bm.verts.new(v) for v in vs]; [bm.faces.new([bv[i] for i in f]) for f in fs]
    roughen(bm, 7, p.R, 1.25, 1100); p.bm("Rock", bm, Matrix(), ROCK, var=.03, smooth=True)
    for k in range(7): a = TAU * k / 7 + .3; r = p.R.uniform(6, 8.6); p.spike((math.cos(a) * r, math.sin(a) * r, -.2), p.R.uniform(.9, 1.6), p.R.uniform(2.5, 6.5), segs=4)
    for k in range(8): a = TAU * k / 8; r = p.R.uniform(5.4, 8.2); p.spike((math.cos(a) * r, math.sin(a) * r, 39.5), p.R.uniform(.8, 1.5), p.R.uniform(4, 9.5), up=-1, segs=4)


# ════ 북 · 고블린 ════
@prop(41)
def JawTrap(p):
    R0 = 1.62
    for sgn in (-1, 1):
        pts = [V(math.cos(a) * R0, sgn * (.1 + math.sin(a) * R0 * .92), .16 + math.sin(a) * .2) for a in [math.pi * i / 12 for i in range(13)]]; p.tube(pts, .1, sides=5, col=mix(IRON, RUST, .35), mat="Iron")
        for i in range(1, 12):
            q = pts[i]; o = V(q.x, q.y, 0).normalized(); t = V(-o.y, o.x, 0); h = p.R.uniform(.42, .56); vs = [q + t * .14 - o * .04, q - t * .14 - o * .04, q + o * .09, q + V(0, 0, h) + o * .1]; p.raw("Iron", vs, [[0, 1, 3], [1, 2, 3], [2, 0, 3], [2, 1, 0]], [tint(mix(STEEL, RUST, p.R.uniform(.2, .8)), 1.05)] * 4)
    p.chunk((3.5, .34, .13), at(0, 0, .1), cuts=2, bevel=.2, col=mix(IRON, RUST, .5), mat="Iron"); p.chunk((.34, 2.6, .12), at(0, 0, .13), cuts=2, bevel=.2, col=mix(IRON, RUST, .5), mat="Iron")
    p.lathe([(0, .3), (.4, .3), (.52, .24), (.52, .14)][::-1], n=10, col=mix(IRON, RUST, .3), mat="Iron")
    for x in (-1, 1): p.chunk((.36, .5, .34), at(x * R0, 0, .2), cuts=3, bevel=.15, col=IRON, mat="Iron")
    for i in range(6): p.tube([V(R0 + .28 + i * .26 + math.cos(a) * .15, math.cos(a) * .0 + (math.sin(a) * .1 if i % 2 else 0), .1 + (math.sin(a) * .1 if not i % 2 else 0)) for a in [TAU * k / 6 for k in range(7)]], .035, sides=4, col=RUST, mat="Iron", caps=False)
    p.scatter(5, 1.9, 2.5, (.12, .26), bevel=0, col=DIRT)


@prop(42)
def PitTrap(p):  # 가지로 덮어 둔 함정(장식)
    R0 = 3.3
    p.raw("Dark", [V(math.cos(TAU * i / 16) * R0 * .92, math.sin(TAU * i / 16) * R0 * .92, .07) for i in range(16)], [list(range(16))], [DARK])
    for i in range(15): a = TAU * i / 15; r = p.R.uniform(.55, .95); p.stone(r, at(math.cos(a) * (R0 + .15), math.sin(a) * (R0 + .15), r * .12) @ rx(p.R.uniform(-15, 15)), flat=.5, col=mix(ROCK, DIRT, .5))
    for i in range(6): a = TAU * i / 6 + .3; q = p.R.uniform(.6, 2.2); p.stick((math.cos(a) * q, math.sin(a) * q, 0), (math.cos(a) * q * 1.05, math.sin(a) * q * 1.05, p.R.uniform(.9, 1.4)), .13, tip=.15, segs=2)
    for i in range(13): x = lerp(-3.6, 1.2, i / 12); p.stick((x + p.R.uniform(-.5, .5), -p.R.uniform(2.4, 4), p.R.uniform(.4, .6)), (x + p.R.uniform(-.9, .9), p.R.uniform(2.4, 4), p.R.uniform(.4, .8)), p.R.uniform(.05, .1), bend=.06, col=mix(WOOD, WOOD_D, p.R.random()))
    for i in range(5): y = lerp(-2.6, 2.6, i / 4); p.stick((-4, y + p.R.uniform(-.5, .5), .65), (1.6, y + p.R.uniform(-.8, .8), .75), p.R.uniform(.05, .09), bend=.05)
    p.cloth(lambda u, v: (lerp(-3.2, .6, u), lerp(-1.9, 1.5, v), .95 + .16 * math.sin(u * 9 + v * 3) * math.cos(v * 7)), 9, 8, col=LEATHER)
    for a in (-.5, .1, .75): p.stick((math.cos(a) * 3.9, math.sin(a) * 3.9, -.1), (math.cos(a) * 3.3, math.sin(a) * 3.3, 2.4 + p.R.uniform(-.3, .4)), .15, tip=.1, col=WOOD_D)


@prop(43)
def NetTripod(p):  # 그물과 칼 묶음
    top = V(1.4, 1.6, 7.9)
    for x, y in ((-1.2, 2.6), (3.6, 3.2), (1.8, -1.2)): b = V(x, y, 0); d = (top - b).normalized(); p.stick(b, top + d * 1.1, .19, bend=.015, col=mix(WOOD, WOOD_D, p.R.random() * .6))
    p.wrap((top.x, top.y, top.z - .4), .42, .075, 4); p.rope([top - V(0, 0, .3), top - V(.05, 0, 1.8), top - V(0, .05, 3.0)], .07)
    for i in range(5): a = TAU * i / 5; p.blade(p.R.uniform(1.7, 2.5), p.R.uniform(.3, .46), at(top.x + math.cos(a) * .2, top.y + math.sin(a) * .2, top.z - 2.7) @ rz(math.degrees(a) + 90) @ rx(180 + p.R.uniform(-9, 9)), rust=.55); p.stick((top.x + math.cos(a) * .2, top.y + math.sin(a) * .2, top.z - 2.8), (top.x + math.cos(a) * .14, top.y + math.sin(a) * .14, top.z - 2.1), .08, segs=1, col=WOOD_D)
    p.wrap((top.x, top.y, top.z - 2.75), .32, .06, 3)
    o = 5.3
    def net(u, v): x, y = lerp(-6.2, 1.2, u) + v * .8, lerp(-5.8, -.6, v) + math.sin(u * 5) * .3; return V(x, y, .12 + .22 * max(0, noise.noise(V(x * .5 + o, y * .5, 0)))) + V(0, 0, .75 * (max(0, abs(u - .5) * 2 - .82) / .18) * (1 if v < .1 or v > .9 else .2))
    for k in range(10):
        u = k / 9; p.tube([net(u, j / 8) + V(math.sin(j * 1.7 + k) * .06, 0, .02) for j in range(9)], .035, sides=3, col=ROPE, mat="Rope", caps=False)
        if k < 8: v = k / 7; p.tube([net(i / 10, v) + V(0, math.sin(i * 2.1 + k) * .06, .03) for i in range(11)], .035, sides=3, col=tint(ROPE, .85), mat="Rope", caps=False)
    for u, v in ((0, 0), (1, 0), (0, 1), (1, 1)): q = net(u, v); p.stone(.62, at(q.x, q.y, .35))


@prop(44)
def CanLine(p):  # 깡통 경보 줄
    a, b = V(-5, 0, 0), V(5, .4, 0); ta, tb = V(-4.7, 0, 5.2), V(5.4, .4, 5.7)
    p.stick(a, ta + V(0, 0, .5), .3, bend=.02, col=WOOD, cap=WOOD_L, sides=7); p.stick(b, tb + V(.1, 0, .5), .24, bend=.05, col=WOOD_D); p.wrap((ta.x, ta.y, 4.7), .34, .08, 3); p.wrap((tb.x - .05, tb.y, 5.2), .3, .08, 3)
    L = lambda t: ta.lerp(tb, t) - V(0, 0, 1.25 * 4 * t * (1 - t)) + V(0, -.3, -.2); p.rope([L(i / 16) for i in range(17)], .07)
    for x, y in ((-5, 0), (5, .4)):
        for _ in range(5): r = p.R.uniform(.4, .75); an = p.R.uniform(0, TAU); p.stone(r, at(x + math.cos(an) * .75, y + math.sin(an) * .75, r * .35))
    for i, t in enumerate((.14, .25, .36, .47, .57, .67, .77, .87)):
        q = L(t); d = p.R.uniform(.35, .75); e = q - V(0, 0, d); p.rope([q, e], .035, sides=3); k = i % 4
        if k in (0, 2): M = at(e.x, e.y, e.z) @ rz(p.R.uniform(0, 90)) @ rx(p.R.uniform(100, 150) if k == 0 else 170); p.lathe([(.27, -.35), (.3, -.35), (.3, .3), (.33, .34), (.29, .34), (.26, .3), (.26, -.28), (0, -.28)], M, n=9, col=mix(IRON, RUST, .2 if k else .7), mat="Iron"); p.tube([M @ V(.3, 0, .18), M @ V(.52, 0, .1), M @ V(.52, 0, -.16), M @ V(.3, 0, -.22)], .04, sides=4, col=RUST, mat="Iron")
        elif k == 1: p.bone(e, e - V(p.R.uniform(-.1, .1), 0, 1.15), .12)
        else: p.blade(.95, .4, at(e.x, e.y, e.z) @ rx(180) @ rz(p.R.uniform(0, 60)), rust=.6, tip=.1, nick=.35)


# ════ 동 · 칼날늑대 / 남 · 구울 ════
@prop(51)
def ClawRock(p):
    p.chunk((9.4, 6.4, 10), at(0, 0, 4.3), cuts=6, depth=(.04, .12), bevel=.05, front=True, rough=.55, outline=((-4.4, 0), (-4.9, 3.0), (-3.9, 6.4), (-1.6, 8.8), (1.4, 9.9), (3.7, 8.3), (4.6, 5.0), (4.8, 0))); p.chunk((5, 4.6, 5), at(-5.4, -.8, 1.9) @ rz(24), cuts=12, bevel=.05); p.chunk((4.2, 4, 3.2), at(4.9, -2.4, 1.2) @ rz(-18), cuts=11, bevel=.06); p.scatter(6, 6.5, 8.5, (.3, .8))
    for i in range(4):
        x = -1.9 + i * 1.3; z = 6.6 - i * .2; L = (3.6, 4.4, 4.1, 3.1)[i]; pts = [(x + 1.5, z + 1.1), (x + .8, z - L * .2 + .6), (x, z - L * .55 + .4), (x - .7, z - L + .3)]
        p.decal(pts, [.06, .5, .44, .05], col=ROCK_L, mat="Rock", off=.03); p.decal(pts, [.03, .32, .28, .03], col=tint(ROCK_D, .38), mat="Dark", off=.06)


@prop(52)
def BladeRock(p):
    p.chunk((6, 5, 10.4), at(0, 0, 4.7) @ ry(3), cuts=13, depth=(.06, .2), bevel=.05, taper=.62); p.chunk((4, 3.6, 4.6), at(-2.6, -1.6, 1.7) @ rz(20), cuts=10, bevel=.06); p.chunk((3.6, 3, 3.4), at(2.8, -1, 1.2) @ rz(-15), cuts=10, bevel=.06); p.scatter(6, 4, 5.6, (.3, .75))
    for x, y, z, ax, L in ((-1.7, -.6, 7.2, -52, 3.5), (1.4, -.8, 6.2, 58, 3.2), (-2.2, -.9, 4.4, -98, 3.0), (2.1, -.6, 4.0, 104, 2.9), (.3, -1.7, 8.2, 24, 2.8), (.2, 1.8, 5.6, -30, 2.6)): p.blade(L, .62, at(x, y, z) @ rz(p.R.uniform(-20, 20)) @ ry(ax) @ at(0, 0, .2), rust=.3, t=.11)


@prop(53)
def GhoulPit(p):
    R0 = 5.6
    p.ground_patch(5.2, .35, col=DIRT, rings=4, n=18)
    for i in range(13):
        a = TAU * i / 13; h = 3.2 + 1.3 * math.sin(a) + p.R.uniform(-.5, .5)
        if abs(a - 4.71) < .4: h = 1.0
        p.chunk((3.4, 2.7, h), at(math.cos(a) * R0, math.sin(a) * R0, h * .36) @ rz(math.degrees(a) + 90) @ rx(p.R.uniform(-8, 12)), cuts=7, bevel=.07, col=tint(ROCK, p.R.uniform(.86, 1.08)))
    p.scatter(9, 6.4, 8, (.35, .9)); p.scatter(12, .5, 3.6, (.14, .4), col=DIRT, bevel=0)
    p.cloth(lambda u, v: (lerp(-4.2, -1.4, u), lerp(.6, 3.6, v), .5 + 1.9 * max(0, v - .45) + .12 * math.sin(u * 8 + v * 4)), 7, 7, col=CLOTH); p.cloth(lambda u, v: (lerp(.2, 2.8, u), lerp(-2.8, -.9, v), .42 + .12 * math.sin(u * 7) * math.cos(v * 6)), 6, 5, col=tint(LEATHER, .8))
    for _ in range(9): a = p.R.uniform(0, TAU); r = p.R.uniform(.6, 3.4); q = V(math.cos(a) * r, math.sin(a) * r, .5); d = p.R.uniform(0, TAU); p.bone(q, q + V(math.cos(d), math.sin(d), p.R.uniform(-.1, .15)) * p.R.uniform(.9, 1.7), .13)
    p.skull((1.5, 1.6, .85), .52, rz(0)); p.skull((-1.2, -2.2, .8), .48)


@prop(54)
def BoneScatter(p):  # 구울·늑대 자리 바닥에 흩어진 뼈
    for _ in range(8): a = p.R.uniform(0, TAU); r = p.R.uniform(.2, 3.4); q = V(math.cos(a) * r, math.sin(a) * r, .13); d = p.R.uniform(0, TAU); p.bone(q, q + V(math.cos(d), math.sin(d), p.R.uniform(-.02, .05)) * p.R.uniform(.9, 2.0), p.R.uniform(.1, .15))
    p.skull((.7, -.9, .4), .5, rz(25)); p.scatter(7, .5, 3.8, (.12, .3), bevel=0, col=DIRT)
    for i in range(5): x = -1.9 + i * .38; p.tube([V(x, .9 + math.cos(t) * .8, .05 + math.sin(t) * .95) for t in [math.pi * (.05 + .7 * k / 6) for k in range(7)]], [.09, .09, .08, .08, .07, .06, .03], sides=5, col=BONE, mat="Bone", smooth=True)


# ════ 서 · 노움 ════
@prop(61)
def Cairn(p):
    z = 0
    for i, (r, h) in enumerate(((2.1, .85), (1.75, .7), (1.45, .62), (1.5, .5), (1.1, .5), (.85, .42), (.55, .4))): p.chunk((r * 2, r * 1.65, h * 1.12), at(p.R.uniform(-.22, .22), p.R.uniform(-.18, .18), z + h * .5) @ rz(p.R.uniform(0, 180)) @ rx(p.R.uniform(-4, 4)), cuts=8, depth=(.04, .2), bevel=.16, col=tint(ROCK, p.R.uniform(.84, 1.14)), base=False); z += h * .97
    p.scatter(6, 2.2, 3.4, (.2, .5))


@prop(62)
def Burrow(p):  # 돌 두른 굴 입구 (뒤가 벽)
    for x, y, z, w, d, h, a in ((0, 3.4, 3.2, 11, 7, 9.4, 6), (-5, 1.6, 2.0, 6, 6, 6, 24), (5.2, 1.8, 1.7, 5.6, 5.6, 5.2, -22)): p.chunk((w, d, h), at(x, y, z) @ rz(a), cuts=16, depth=(.07, .24), bevel=.04, col=mix(ROCK, DIRT, .35))
    C, r0 = V(0, -.55, 3.0), 2.3
    p.tube([C + V(0, .35, 0), C + V(0, -.1, 0)], [r0, r0], sides=16, col=tint(ROCK_D, .5), mat="Dark", caps=False); p.raw("Dark", [C + V(math.cos(TAU * i / 16) * r0, -.16, math.sin(TAU * i / 16) * r0) for i in range(16)], [list(range(16))], [(14, 11, 14)])
    for i in range(17): a = TAU * i / 17 + p.R.uniform(-.05, .05); r = p.R.uniform(.42, .62); p.stone(r, at(math.cos(a) * (r0 + .22), -1.0 + p.R.uniform(-.1, .1), max(.3, 3.0 + math.sin(a) * (r0 + .22))), flat=.85, col=mix(ROCK_L, ROCK_D, p.R.random()), bevel=.14)
    p.scatter(8, 3, 6.5, (.3, .8), arc=(math.pi, TAU))


@prop(63)
def StoneSort(p):  # 돌을 색깔·크기대로 늘어놓은 판
    p.chunk((7, 3.4, 1.5), at(0, 0, .5) @ rz(3), cuts=8, depth=(.03, .14), bevel=.1)
    for r, row in enumerate((((120, 108, 98), 6, .3), ((150, 116, 84), 5, .34), ((94, 104, 100), 4, .4))):
        for i in range(row[1]): p.ball((-2.7 + i * .95 + r * .2, -.85 + r * .8, 1.42), row[2], col=tint(row[0], p.R.uniform(.85, 1.15)), mat="Rock", sub=2, squash=(1.1, .9, .68), noisy=.12)
    p.scatter(5, 3.6, 4.8, (.25, .5))


@prop(64)
def StoneShell(p):  # 노움이 깨어나고 남은 빈 돌껍데기
    bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=3, radius=2.6); o = V(5, 2, 8)
    lim = lambda c: .0 + .9 * noise.noise(V(math.atan2(c.y, c.x) * 1.3, 0, 4)) + .55 * abs(math.sin(math.atan2(c.y, c.x) * 5)) + (1.7 * max(0, c.y / 2.6 + .25) - .35)
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.calc_center_median().z > lim(f.calc_center_median())], context="FACES")
    for v in bm.verts: v.co *= 1 + .1 * noise.noise(v.co * .8 + o)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:]); bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=.36); bmesh.ops.triangulate(bm, faces=bm.faces[:])
    p.bm("Rock", bm, at(0, 0, 2.0), ROCK, var=.09, face_col=lambda f, m: tint(ROCK, .72) if f.normal.dot(f.calc_center_median()) < 0 else None)
    for a, r in ((.4, .8), (2.2, .6), (3.9, .9), (5.2, .5), (4.6, .65)): q = 3.4 + r; p.chunk((r * 2, r * 1.7, .42), at(math.cos(a) * q, math.sin(a) * q, .2) @ rz(a * 60) @ rx(8), cuts=5, bevel=.12)


# ════ 물가·이끼 ════
@prop(71)
def MossRock(p):
    p.chunk((15, 12, 12.5), at(0, 0, 4.8), cuts=17, depth=(.05, .15), bevel=.035); p.chunk((8, 7.4, 6.4), at(6.8, -2.8, 2.4) @ rz(20), cuts=13, bevel=.05); p.chunk((6, 6, 4.6), at(-7, -3, 1.7) @ rz(-25), cuts=12, bevel=.05); p.scatter(8, 8.5, 11, (.4, 1.1))
    p.moss_cap((-11, -8, 12, 8), 5.4, n=26, off=.34, wob=3.0, scale=.3, nz=.32)
@prop(72)
def WaterStones(p):
    for x, y, r in ((-4.2, .2, 1.15), (-2.3, -.3, 1.4), (-.2, .3, 1.25), (1.8, -.2, 1.55), (3.9, .1, 1.2), (-1.2, -1.6, .7), (2.7, -1.7, .8), (5.4, -.6, .7), (-5.6, -.5, .6)): p.stone(r, at(x, y, r * .45), col=tint(ROCK, .82))
    p.moss_cap((-6.5, -2.5, 6.5, 2), .85, n=26, off=.12, wob=.6, scale=.8, nz=.35)
    for x, y in ((-3.3, .6), (-1.3, .9), (.8, .9), (3, .8), (4.8, .7), (-4.8, -.7), (1.2, -1.4), (-5.2, .8)): p.tuft((x, y, .2), 9, p.R.uniform(1.6, 2.6))
    for x in (-3.4, .9, 4.7): p.tube([V(x, 1.0, .2), V(x + .1, 1.05, 1.8), V(x + .3, 1.1, 3.3)], [.05, .045, .03], sides=4, col=GRASS, mat="Moss"); p.tube([V(x + .28, 1.1, 3.1), V(x + .36, 1.1, 3.9)], [.1, .05], sides=5, col=(150, 124, 82), mat="Moss")
@prop(73)
def GrassTuft(p):
    for x, y in ((0, 0), (.9, .4), (-.7, .6), (.2, -.8)): p.tuft((x, y, 0), 9, p.R.uniform(1.0, 1.8))
    p.scatter(4, .6, 1.6, (.18, .4), col=tint(ROCK, .85), bevel=0)
@prop(74)
def Mushrooms(p):
    p.chunk((3.6, 3, 2.2), at(0, 0, .7), cuts=11, depth=(.07, .24), bevel=.08); p.stone(.8, at(1.9, -.9, .35)); T = p.tree(["Rock"])
    for x, y, h, r in ((-.5, .1, 1.6, .85), (.7, .5, 1.1, .55), (-1.3, -.7, .8, .5), (.4, -.9, .7, .46), (1.5, -.1, .95, .5), (-1.2, .8, .95, .42), (1.9, -1.1, .5, .32)):
        g = T.ray_cast(V(x, y, 9), V(0, 0, -1))[0]; z = g.z if g else 0; le = V(x, y, 0) * .16; t = V(x, y, z) + le + V(0, 0, h); p.tube([V(x, y, z - .15), V(x, y, z + h * .5) + le * .3, t], [r * .26, r * .17, r * .2], sides=7, col=(222, 210, 184), mat="Cap", smooth=True)
        M = at(*t) @ rx(-le.y * 60) @ ry(le.x * 60); p.lathe([(r * .18, -.02), (r * .92, -r * .06), (r, .05 * r), (r * .9, r * .32), (r * .62, r * .58), (r * .28, r * .72), (0.001, r * .76)], M, n=11, mat="Cap", smooth=True, cols=[(150, 124, 98), tint(CAP, .82), CAP, CAP, tint(CAP, 1.06), tint(CAP, 1.1)])
    p.moss_cap((-2, -1.7, 2, 1.7), 1.15, n=12, off=.07, wob=.7, scale=.9)
@prop(75)
def StepStones(p):
    for x, y, r, a in ((-3.4, -1.6, 1.9, 10), (.6, .5, 2.1, 50), (4.4, -1.2, 1.7, 100)): p.chunk((r * 2, r * 1.6, 1.0), at(x, y, .12) @ rz(a), cuts=9, depth=(.03, .16), bevel=.16, col=tint(ROCK, .85))
    p.moss_cap((-6, -4, 7, 3), .5, n=30, off=.05, wob=.55, scale=1.1)
@prop(76)
def StoneBowl(p):
    p.lathe([(.7, 0), (1.5, .35), (1.95, 1.0), (2.05, 1.5), (1.75, 1.52), (1.55, 1.05), (.9, .75), (0.001, .7)], n=13, col=ROCK_L, rough=.12)
    p.raw("Water", [V(math.cos(TAU * i / 13) * 1.62, math.sin(TAU * i / 13) * 1.62, 1.28) for i in range(13)], [list(range(13))], [(76, 104, 112)]); p.scatter(7, 1.7, 2.8, (.3, .75))
@prop(77, False)
def RootCeiling(p):
    for x, y, w, d, h in ((-2.6, .4, 5.6, 5, 3), (2.8, 0, 6, 5.4, 3.4), (0, -1.8, 4.6, 4, 2.6)): p.chunk((w, d, h), at(x, y, -h * .2) @ rz(p.R.uniform(-15, 15)), cuts=8, bevel=.06, base=False)
    for i in range(8):
        a = TAU * i / 8; x, y = math.cos(a) * 3, math.sin(a) * 2.0; pts = [V(x * .4, y * .4, -1)]; L = p.R.uniform(5, 9.5)
        for k in range(1, 8): pts.append(V(x * (.5 + .5 * min(1, k / 3)) + p.R.uniform(-.4, .4), y * (.5 + .5 * min(1, k / 3)) + p.R.uniform(-.4, .4), -1.2 - L * (k / 7) ** 1.25))
        p.tube(pts, [lerp(.32, .05, k / 7) for k in range(8)], sides=5, col=(112, 90, 66), mat="Wood", rough=.15)
    for i in range(11): a = TAU * i / 11 + .2; p.hang((math.cos(a) * p.R.uniform(3, 4.8), math.sin(a) * p.R.uniform(1.8, 2.8), -1.3), p.R.uniform(3.5, 7), n=4)


# ════ 먼저 온 탐험가의 흔적 ════
@prop(81)
def Campfire(p):
    p.ground_patch(2.5, .16, col=(70, 66, 64), n=16, rings=3)
    for i in range(12): a = TAU * i / 12; p.chunk((1.35, .95, p.R.uniform(.8, 1.15)), at(math.cos(a) * 2.6, math.sin(a) * 2.6, .32) @ rz(math.degrees(a) + 90 + p.R.uniform(-9, 9)) @ rx(p.R.uniform(-7, 7)), cuts=6, depth=(.05, .2), bevel=.12, col=tint(ROCK, p.R.uniform(.82, 1.1)))
    for a, l in ((.3, 1.7), (1.5, 1.5), (2.5, 1.7), (.9, 1.3)): d = V(math.cos(a), math.sin(a), 0); p.stick(d * -l + V(0, 0, .28), d * l + V(0, 0, .55), .23, col=(46, 40, 38), cap=WOOD, sides=6)
    p.scatter(10, .2, 1.9, (.08, .2), col=(40, 36, 36), bevel=0)
@prop(82)
def RustSword(p):  # 바닥에 꽂힌 녹슨 검
    p.scatter(6, .7, 2.2, (.4, .85), flat=.45, col=tint(ROCK, .95)); p.chunk((1.5, 1.2, 2.0), at(-1.7, .8, .7) @ rz(20), cuts=9, bevel=.08); M = at(0, 0, 5.0) @ ry(-13) @ rx(4)
    p.blade(5.4, .8, M @ rx(180) @ at(0, 0, 0), rust=.6, t=.11, tip=.12); p.chunk((2.3, .36, .32), M @ at(0, 0, .1), cuts=3, bevel=.15, col=mix(IRON, RUST, .45), mat="Iron"); p.tube([M @ V(0, 0, .2 + i * .21) for i in range(8)], [.17, .2, .165, .2, .165, .2, .165, .18], sides=7, col=LEATHER, braid=tint(LEATHER, .72), mat="Cloth"); p.chunk((.5, .42, .44), M @ at(0, 0, 1.85), cuts=6, bevel=.14, col=mix(IRON, RUST, .3), mat="Iron", base=False)
    p.cloth(lambda u, v: M @ V(.12 + v * .55 + .1 * math.sin(v * 7), -.24 + (u - .5) * (.3 + v * .7) + .1 * math.sin(v * 5 + u * 4), 1.45 - v * 2.7), 4, 9, col=(190, 164, 118), th=.05, ragged=.45)
@prop(83)
def ChalkRock(p):  # 분필 화살표(앞면). 게임에서 가장 가까운 비석 쪽 벽을 가리키게 놓을 수 있음
    p.chunk((7.8, 5.6, 7), at(0, 0, 2.9), cuts=7, depth=(.04, .13), bevel=.06, front=True, rough=.6, outline=((-3.9, 0), (-3.7, 3.4), (-2.4, 6.1), (-.3, 7.0), (2.2, 6.4), (3.6, 4.3), (3.9, 0))); p.stone(1.3, at(-4.4, -1.4, .7)); p.scatter(5, 4.8, 6.2, (.3, .8)); c = (226, 222, 210)
    for pts, w in (([(-1.7, 3.6), (-.4, 3.85), (.9, 4.15)], [.3, .4, .36]), ([(.35, 4.95), (1.0, 4.55), (1.75, 4.3)], [.22, .36, .3]), ([(1.75, 4.3), (1.2, 3.85), (.75, 3.4)], [.3, .34, .18])): p.decal(pts, w, col=c, mat="Chalk", off=.035, sub=.2)
    for g in range(2):
        for i in range(4): x = -1.8 + g * 1.7 + i * .28; p.decal([(x, 1.5), (x + .06, 2.4)], [.09, .12], col=c, mat="Chalk", off=.035)
        x = -1.95 + g * 1.7; p.decal([(x, 1.65), (x + 1.2, 2.25)], [.1, .1], col=c, mat="Chalk", off=.045)
    for i in range(3): x = 1.6 + i * .28; p.decal([(x, 1.55), (x + .05, 2.35)], [.09, .11], col=c, mat="Chalk", off=.035)
@prop(84)
def PlankRope(p):
    for i, (y, z, a, L) in enumerate(((0, .28, 8, 7.6), (.9, .3, 14, 7), (-.9, .26, 4, 6.4), (.1, .82, -24, 7.2), (.9, .84, -19, 6))):
        c = mix(WOOD, WOOD_D, p.R.random() * .7); p.chunk((L, .85, .42), at(p.R.uniform(-.3, .3), y, z) @ rz(a) @ ry(p.R.uniform(-1.5, 1.5)), cuts=5, depth=(.01, .05), bevel=.12, jit=.25, col=c, mat="Wood")
        M = at(0, y, z) @ rz(a); [p.chunk((p.R.uniform(.5, 1.1), .16, .3), M @ at(e * (L / 2 + .1), p.R.uniform(-.3, .3), 0) @ rz(p.R.uniform(-12, 12)), cuts=2, bevel=0, col=tint(c, 1.15), mat="Wood") for e in (-1, 1) for _ in range(2)]
    p.coil((3.4, -2.4, 0), 1.15, .13, 3.2); M = at(3.2, -2.3, .1) @ ry(14) @ rx(-8); p.tube([M @ V(0, 0, 0), M @ V(0, 0, 1.9), M @ V(0, 0, 2.05)], [.04, .2, .24], sides=4, col=mix(IRON, RUST, .5), mat="Iron"); p.lathe([(.5, 2.02), (.54, 2.14), (.42, 2.28), (0.001, 2.32)], M, n=9, col=mix(IRON, RUST, .4), mat="Iron")


# ════ 표지: 네모 수정 무더기 ════
@prop(91)
def CubeCrystal(p):
    for x, y, w, h in ((0, 1.2, 9, 4), (-4.6, -1, 5.6, 3), (4.4, -1.2, 6, 2.8), (0, -3.4, 5, 2)): p.chunk((w, w * .8, h), at(x, y, h * .3) @ rz(p.R.uniform(-20, 20)), cuts=10, bevel=.06)
    p.scatter(8, 6, 8.5, (.4, 1)); c0, c1 = (120, 110, 176), (176, 168, 226)
    for x, y, z, e in ((0, .8, 4.6, 5), (-3.4, -.4, 3.0, 3.6), (3.4, 0, 3.2, 3.8), (.6, -2.8, 2.2, 3), (-1.6, 2.6, 6.8, 3.0), (2.4, 2.4, 6.2, 2.7), (-.4, -.9, 7.6, 2.5), (-5.2, -2.4, 1.6, 2), (5.4, -2.2, 1.7, 2.1), (-2.2, -3.6, 1.5, 1.8), (3.0, -3.8, 1.3, 1.5)):
        bm = bmesh.new(); bmesh.ops.create_cube(bm, size=e); lay = bm.faces.layers.int.new("edge"); r = bmesh.ops.bevel(bm, geom=bm.edges[:], offset=e * .035, segments=1, affect="EDGES")
        for f in r["faces"]: f[lay] = 1
        M = at(x, y, z) @ rz(p.R.uniform(0, 90)) @ rx(p.R.uniform(-32, 32)) @ ry(p.R.uniform(-32, 32)); k = p.R.uniform(0, .5); p.bm("Cube", bm, M, mix(c0, c1, k), edge=1.35, var=.12)


MATS["Cap"] = .6


def main():
    sc = bpy.data.scenes.get("Floor1Props") or bpy.data.scenes.new("Floor1Props")
    for o in list(sc.objects): bpy.data.objects.remove(o, do_unlink=True)
    bpy.context.window.scene = sc; res, objs = {}, {}
    for n, fn in PROPS.items():
        if ONLY and n not in ONLY: continue
        try: os_ = fn().build(sc.collection)
        except Exception as e:
            import traceback; print("ERR", n, traceback.format_exc()[-600:]); continue
        objs[n] = os_; res[n] = {}
        for o in os_:
            vs = [v.co for v in o.data.vertices]; lo = [min(v[i] for v in vs) for i in range(3)]; hi = [max(v[i] for v in vs) for i in range(3)]
            res[n][o.name.split("__")[1]] = dict(size=[round(hi[i] - lo[i], 4) for i in range(3)], c=[round((hi[i] + lo[i]) / 2, 4) for i in range(3)], tris=sum(len(f.vertices) - 2 for f in o.data.polygons))
    if OUT:
        json.dump(res, open(os.path.join(OUT, "cave_props.json"), "w")); bpy.ops.object.select_all(action="DESELECT")
        for o in sc.objects: o.select_set(True)
        bpy.context.view_layer.objects.active = sc.objects[0]; bpy.ops.export_scene.fbx(filepath=os.path.join(OUT, "cave_props.fbx"), use_selection=True, object_types={"MESH"}, mesh_smooth_type="FACE", bake_space_transform=True, axis_forward="-Z", axis_up="Y", colors_type="SRGB")
    if SHOT: sheet(sc, objs)
    print({n: sum(m["tris"] for m in r.values()) for n, r in res.items()})


def sheet(sc, objs, cols=8, cell=10.0):  # 한눈에 보기: 물건마다 크기를 맞춰 줄 세움
    names = list(objs); rows = math.ceil(len(names) / cols)
    for k, n in enumerate(names):
        os_ = objs[n]; vs = [v.co for o in os_ for v in o.data.vertices]; lo = [min(v[i] for v in vs) for i in range(3)]; hi = [max(v[i] for v in vs) for i in range(3)]; w = max(hi[0] - lo[0], (hi[1] - lo[1]) * .9, hi[2] - lo[2]) ; q = cell * .84 / w; c = [(lo[i] + hi[i]) / 2 for i in range(3)]
        for o in os_: o.scale = (q,) * 3; o.rotation_euler = (0, 0, math.radians(-24)); a = Matrix.Rotation(math.radians(-24), 3, "Z") @ Vector(c); o.location = V((k % cols) * cell, 0, -(k // cols) * cell) - a * q
    cx, cz = (cols - 1) * cell / 2, -(rows - 1) * cell / 2; cam = bpy.data.objects.new("c", bpy.data.cameras.new("c")); sc.collection.objects.link(cam); sc.camera = cam; cam.data.type = "ORTHO"; cam.data.ortho_scale = max(cols, rows) * cell
    d = V(0, -math.cos(math.radians(22)), math.sin(math.radians(22)))
    # 비스듬히 내려다보되 줄이 겹치지 않게 물건을 화면 평면에 다시 놓음
    up = V(0, math.sin(math.radians(22)), math.cos(math.radians(22)))
    for k, n in enumerate(names):
        for o in objs[n]: base = V((k % cols) * cell, 0, -(k // cols) * cell); o.location += up * base.z - V(0, 0, base.z)
    cam.location = V(cx, 0, 0) + up * cz + d * 300; cam.data.clip_end = 900; cam.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler()
    for loc, e, c in (((-60, -80, 120), 3.0, (1, .97, .95)), ((90, -40, 30), .9, (.75, .7, 1))): l = bpy.data.objects.new("l", bpy.data.lights.new("l", "SUN")); l.data.energy = e; l.data.color = c; l.data.angle = .2; l.rotation_euler = (-Vector(loc)).to_track_quat("-Z", "Y").to_euler(); sc.collection.objects.link(l)
    w = sc.world or bpy.data.worlds.new("w1"); sc.world = w; w.use_nodes = True
    for nd in w.node_tree.nodes:
        if nd.type == "BACKGROUND": nd.inputs[0].default_value = (.24, .24, .26, 1); nd.inputs[1].default_value = .9
    ids = [e.identifier for e in bpy.types.RenderSettings.bl_rna.properties["engine"].enum_items]; sc.render.engine = "BLENDER_EEVEE" if "BLENDER_EEVEE" in ids else "BLENDER_EEVEE_NEXT"
    sc.render.resolution_x, sc.render.resolution_y = 300 * cols, 300 * rows; cam.data.sensor_fit = "HORIZONTAL"; cam.data.ortho_scale = cols * cell; sc.render.filepath = SHOT; sc.render.image_settings.file_format = "PNG"; sc.view_settings.view_transform = "Standard"
    bpy.ops.render.render(write_still=True, scene=sc.name)


main()
