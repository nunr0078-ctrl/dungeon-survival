# 영혼수(늑대·곰·매)와 정령: 트리포 모형 → 면 줄이기 · 그림 다시 굽기(속에서 빛나는 그늘 · 끝은 연기로 풀리게) · 뼈대와 무게 → 뼈가 든 FBX
#   python3 tools/companions_rig.py <glb 폴더(meshopt 푼 것)> <출력 폴더> [미리보기 폴더]     시안: assets/companions/영혼수_정령_시안.jpg · 작업 번호: tripo_tasks.json
#   모형마다 두 조각: Body(안 비치는 몸) · Smoke(갈기 · 꼬리 · 발목 · 날개 끝, 투명해지며 연기로 이어짐). 뼈 이름은 둘이 같음. 동작은 게임에서 client/CompanionFx 가 뼈를 직접 움직임
#   tex_*.png = 겉 그림 · mask_*.png = 스스로 빛나는 곳(나중에 광택 · 겉 효과를 입힐 때 SurfaceAppearance.EmissiveMask 로 씀, 12-25 아직 안 입힘)
#   12-25 몸을 수백 조각으로 쪼개 연기로 잇는 것도 해 봤으나 사용자 「그냥 전에 이렇게 하기 전으로 하자」 → 매끈한 이 모형으로 확정
import json, math, os, sys
import cv2
import bpy, bmesh
import numpy as np
from mathutils import Matrix, Vector
SRC, OUT = sys.argv[1], sys.argv[2]; SHOT = sys.argv[3] if len(sys.argv) > 3 else None
_c = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "cave_tripo.py"), encoding="utf-8").read()
STONE = {}; ROCK = np.zeros(3)
from mathutils.bvhtree import BVHTree
exec(compile(_c[_c.index("def paint(o"):_c.index("def punch(")], "cave_tripo", "exec"))
# 뼈: 이름 = (어미, 시작, 끝). 자리는 「재는 크기」 기준(앞 = +Y, 위 = +Z), 좌우는 L = +x
T = {
    "Wolf": dict(ref=("z", 5.4), size=4.5, faces=5600, yaw=6.4, dx=-.255, bones={
        "Hips": (None, (.15, -.95, 2.75), (.25, .2, 2.75)), "Chest": ("Hips", (.25, .2, 2.75), (.42, 1.45, 3.0)), "Neck": ("Chest", (.42, 1.5, 3.2), (.35, 2.2, 4.0)), "Head": ("Neck", (.35, 2.25, 4.05), (-.15, 3.25, 3.85)),
        "Mane1": ("Neck", (.5, 1.7, 4.7), (.35, .75, 4.35)), "Mane2": ("Mane1", (.35, .75, 4.35), (-.35, .0, 4.3)), "Mane3": ("Mane2", (-.35, .0, 4.3), (-1.2, -.75, 4.6)),
        "Tail1": ("Hips", (.1, -1.25, 2.95), (-.05, -1.85, 2.35)), "Tail2": ("Tail1", (-.05, -1.85, 2.35), (-.45, -2.5, 1.75)), "Tail3": ("Tail2", (-.45, -2.5, 1.75), (-.95, -3.05, 2.3)), "Tail4": ("Tail3", (-.95, -3.05, 2.3), (-1.1, -2.95, 3.75)),
        "FLU": ("Chest", (.95, 1.45, 2.6), (.95, 1.3, 1.5)), "FLL": ("FLU", (.95, 1.3, 1.5), (.98, 1.5, .4)), "FLP": ("FLL", (.98, 1.5, .4), (.98, 2.0, .12)),
        "FRU": ("Chest", (-.02, 1.5, 2.6), (-.03, 1.35, 1.5)), "FRL": ("FRU", (-.03, 1.35, 1.5), (-.06, 1.55, .4)), "FRP": ("FRL", (-.06, 1.55, .4), (-.06, 2.05, .12)),
        "HLU": ("Hips", (.72, -.95, 2.65), (.82, -.6, 1.85)), "HLL": ("HLU", (.82, -.6, 1.85), (.78, -1.2, 1.1)), "HLP": ("HLL", (.78, -1.2, 1.1), (.98, -.85, .15)),
        "HRU": ("Hips", (-.28, -.95, 2.65), (-.42, -.65, 1.85)), "HRL": ("HRU", (-.42, -.65, 1.85), (-.62, -1.25, 1.1)), "HRP": ("HRL", (-.62, -1.25, 1.1), (-.7, -.95, .15))}),
    "Bear": dict(ref=("z", 5.6), size=5.4, faces=5600, yaw=-8.8, dx=-.02, bones={
        "Hips": (None, (.35, -2.1, 3.1), (.0, -.6, 3.1)), "Chest": ("Hips", (.0, -.6, 3.1), (-.35, 1.0, 3.2)), "Neck": ("Chest", (-.35, 1.1, 3.4), (-.3, 2.1, 3.5)), "Head": ("Neck", (-.3, 2.1, 3.5), (-.1, 3.5, 2.95)),
        "Mane1": ("Chest", (-.2, .9, 4.8), (.0, -.75, 5.4)),
        "FLU": ("Chest", (.75, .95, 2.9), (.6, .8, 1.75)), "FLL": ("FLU", (.6, .8, 1.75), (.34, .75, .5)), "FLP": ("FLL", (.34, .75, .5), (.25, 1.55, .12)),
        "FRU": ("Chest", (-1.5, .95, 2.9), (-1.5, .8, 1.75)), "FRL": ("FRU", (-1.5, .8, 1.75), (-1.28, .65, .5)), "FRP": ("FRL", (-1.28, .65, .5), (-1.4, 1.45, .12)),
        "HLU": ("Hips", (1.25, -1.95, 2.75), (1.45, -1.55, 1.75)), "HLL": ("HLU", (1.45, -1.55, 1.75), (1.5, -2.25, .6)), "HLP": ("HLL", (1.5, -2.25, .6), (1.5, -1.4, .12)),
        "HRU": ("Hips", (-.6, -2.2, 2.75), (-.75, -1.8, 1.75)), "HRL": ("HRU", (-.75, -1.8, 1.75), (-.8, -2.55, .6)), "HRP": ("HRL", (-.8, -2.55, .6), (-1.05, -1.7, .12))}),
    "Hawk": dict(ref=("x", 7.5), size=7.0, faces=4600, bones={
        "Body": (None, (.0, -.35, 1.6), (.0, .85, 1.9)), "Head": ("Body", (.0, .95, 1.95), (.0, 1.95, 2.05)), "Tail": ("Body", (.0, -.6, 1.4), (.0, -1.9, .35)),
        "WL1": ("Body", (.42, .35, 2.35), (1.5, .4, 3.2)), "WL2": ("WL1", (1.5, .4, 3.2), (2.55, .3, 3.45)), "WL3": ("WL2", (2.55, .3, 3.45), (3.6, .1, 3.95)),
        "WR1": ("Body", (-.42, .35, 2.35), (-1.5, .4, 3.2)), "WR2": ("WR1", (-1.5, .4, 3.2), (-2.55, .35, 3.6)), "WR3": ("WR2", (-2.55, .35, 3.6), (-3.6, .2, 4.05)),
        "LL": ("Body", (.3, .0, 1.25), (.35, .65, .55)), "LR": ("Body", (-.3, .0, 1.25), (-.35, .65, .55))}),
    "Spirit": dict(ref=("z", 3.2), size=2.7, faces=4200, bones={
        "Chest": (None, (.05, -.2, 1.5), (.02, -.15, 2.1)), "Head": ("Chest", (.0, -.12, 2.2), (-.08, .05, 2.85)), "EL": ("Head", (.22, -.05, 2.62), (.72, .05, 2.88)), "ER": ("Head", (-.36, -.12, 2.68), (-.75, -.25, 3.05)),
        "ALU": ("Chest", (.24, -.1, 1.98), (.44, .0, 1.66)), "ALL": ("ALU", (.44, .0, 1.66), (-.08, .15, 1.76)), "ARU": ("Chest", (-.22, -.1, 1.98), (-.38, -.05, 1.62)), "ARL": ("ARU", (-.38, -.05, 1.62), (-.5, .05, 1.28)),
        "T1": ("Chest", (.06, -.2, 1.5), (-.2, .0, 1.12)), "T2": ("T1", (-.2, .0, 1.12), (-.3, .1, .8)), "T3": ("T2", (-.3, .1, .8), (-.05, -.05, .55)), "T4": ("T3", (-.05, -.05, .55), (.2, -.22, .45)), "T5": ("T4", (.2, -.22, .45), (.0, -.15, .28)), "T6": ("T5", (.0, -.15, .28), (.0, -.1, .02))}),
}
if os.environ.get("ONLY"): T = {k: T[k] for k in os.environ["ONLY"].split(",")}
os.makedirs(OUT, exist_ok=True); info = {}


def align(s):  # 등뼈가 똑바로 앞을 보고 몸이 가운데 오게(트리포 자세가 조금 비스듬함)
    return Matrix.Translation((s.get("dx", 0), 0, 0)) @ Matrix.Rotation(math.radians(s.get("yaw", 0)), 4, "Z")


def segd(P, a, b):  # 점들에서 뼈 선까지 거리
    ab = b - a; t = np.clip(((P - a) @ ab) / (ab @ ab), 0, 1); return np.linalg.norm(P - (a + t[:, None] * ab), axis=1)


COL = {  # (본색, 깊은 그늘, 빛나는 끝)
    "Wolf": ((104, 184, 230), (18, 46, 92), (212, 245, 255)), "Bear": ((166, 146, 214), (46, 32, 84), (238, 228, 255)), "Hawk": ((100, 194, 182), (12, 54, 62), (212, 252, 243)),
}
SPIRIT = {  # 속성마다
    "fire": ((255, 178, 116), (186, 52, 20), (255, 248, 214)), "frost": ((190, 226, 250), (66, 118, 184), (250, 254, 255)), "lightning": ((255, 236, 156), (186, 112, 28), (255, 255, 240)),
    "earth": ((222, 200, 158), (112, 80, 46), (255, 246, 222)), "wind": ((192, 236, 204), (70, 126, 92), (248, 255, 250)), "water": ((142, 196, 255), (30, 74, 178), (238, 249, 255)),
}
EYE = {"Wolf": (.0, 2.9, 4.2, .62, .74), "Bear": (-.25, 3.0, 3.35, .72, .85), "Hawk": (.0, 1.6, 2.2, .60, .72), "Spirit": (-.12, .25, 2.5, .97, .99)}  # 눈 자리(기준 크기) · 흰 정도
EYES = {"Spirit": [[.05, .29, 2.5], [-.33, .27, 2.52]]}
_G = np.random.RandomState(5).rand(64, 64, 64).astype(np.float32)


def noise(P, f, o=4):  # 자리로 정하는 결(이음매가 안 보임)
    r = np.zeros(len(P), np.float32); amp = .5; tot = 0
    for k in range(o):
        q = P * f * 2 ** k + 11.3 * k; i = np.floor(q).astype(int); t = q - i; t = t * t * (3 - 2 * t); g = lambda a, b, c: _G[(i[:, 0] + a) & 63, (i[:, 1] + b) & 63, (i[:, 2] + c) & 63]
        x0 = g(0, 0, 0) * (1 - t[:, 0]) + g(1, 0, 0) * t[:, 0]; x1 = g(0, 1, 0) * (1 - t[:, 0]) + g(1, 1, 0) * t[:, 0]; x2 = g(0, 0, 1) * (1 - t[:, 0]) + g(1, 0, 1) * t[:, 0]; x3 = g(0, 1, 1) * (1 - t[:, 0]) + g(1, 1, 1) * t[:, 0]
        r += amp * ((x0 * (1 - t[:, 1]) + x1 * t[:, 1]) * (1 - t[:, 2]) + (x2 * (1 - t[:, 1]) + x3 * t[:, 1]) * t[:, 2]); tot += amp; amp *= .5
    return r / tot


sm = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))


def smoke_mask(name, me, P, bones):  # 0 = 몸 · 1 = 다 풀린 연기
    n = len(P); M = np.zeros(n)
    def chain(names, t0, t1):  # 뼈 줄을 따라 얼마나 끝 쪽인지(0~1)
        best = np.full(n, 1e9); T_ = np.zeros(n); L = [np.linalg.norm(np.array(bones[b][2]) - np.array(bones[b][1])) for b in names]; tot = sum(L); acc = 0
        for b, l in zip(names, L):
            A, B = np.array(bones[b][1]), np.array(bones[b][2]); t = np.clip(((P - A) @ (B - A)) / l ** 2, 0, 1); d = np.linalg.norm(P - (A + t[:, None] * (B - A)), axis=1); k = d < best; T_[k] = ((acc + t * l) / tot)[k]; best[k] = d[k]; acc += l
        return sm(t0, t1, T_), best
    near = lambda keep: np.min([segd(P, np.array(bones[b][1]), np.array(bones[b][2])) for b in keep], 0)
    if name == "Wolf":
        m, d = chain(["Mane1", "Mane2", "Mane3"], .30, .98); M = np.maximum(M, m * (d < .95) * (P[:, 1] < 1.0) * (P[:, 2] > 3.45)); m, d = chain(["Tail1", "Tail2", "Tail3", "Tail4"], .34, .98); M = np.maximum(M, m * (d < .8) * (P[:, 1] < -1.4))
    elif name == "Hawk": M = np.maximum(sm(2.35, 3.7, np.abs(P[:, 0])), sm(1.05, 2.0, -P[:, 1]))
    elif name == "Spirit": m, d = chain(["T1", "T2", "T3", "T4", "T5", "T6"], .02, 1.0); M = m * (P[:, 2] < 1.45)
    if name in ("Wolf", "Bear"):  # 가는 가닥(발목 · 등에서 피는 것): 두꺼운 데서 얼마나 멀리 나왔는지
        T_ = BVHTree.FromPolygons([v.co for v in me.vertices], [p.vertices for p in me.polygons]); th = np.array([(lambda h: h[3] if h[0] else 9)(T_.ray_cast(v.co - v.normal * .004, -v.normal)) for v in me.vertices]); thick = th > .24
        E = [[] for _ in range(n)]
        for e in me.edges: i, j = e.vertices; l = (me.vertices[i].co - me.vertices[j].co).length; E[i].append((j, l)); E[j].append((i, l))
        import heapq
        D = np.where(thick, 0., 9.); H = [(0., int(i)) for i in np.where(thick)[0]]; heapq.heapify(H)
        while H:
            d, i = heapq.heappop(H)
            if d > D[i]: continue
            for j, l in E[i]:
                if d + l < D[j]: D[j] = d + l; heapq.heappush(H, (d + l, j))
        face = near(["Head"]) < (.95 if name == "Wolf" else 1.25); paw = near(["FLP", "FRP", "HLP", "HRP"]) < .30; ok = ~face & ~paw; M = np.maximum(M, sm(.10, .75, D) * ok)
    A = np.array([e.vertices[:] for e in me.edges])
    for _ in range(2): q = M.copy(); c = np.ones(n); np.add.at(q, A[:, 0], M[A[:, 1]]); np.add.at(q, A[:, 1], M[A[:, 0]]); np.add.at(c, A[:, 0], 1); np.add.at(c, A[:, 1], 1); M = q / c
    return np.where(M < .015, 0, M)


def bake(name, me, P, K, M, cols, S=1024):  # 그림 다시 굽기: 원래 그림의 결은 살리고, 그늘은 깊은 색 · 솟은 데와 끝은 밝은 색 · 투명도 = 연기
    img = next(n.image for n in me.materials[0].node_tree.nodes if n.type == "TEX_IMAGE"); w, h = img.size; src = np.array(img.pixels[:], np.float32).reshape(h, w, 4)[:, :, :3]  # 아래가 0 줄
    Nn = np.array([v.normal[:] for v in me.vertices]); uv = me.uv_layers[0].data; me.calc_loop_triangles(); F = np.zeros((S, S, 8), np.float32); hit = np.zeros((S, S), bool); H = np.ptp(P[:, 2])
    for t in me.loop_triangles:
        q = np.array([uv[l].uv[:] for l in t.loops]) * S - .5; lo = np.floor(q.min(0)).astype(int) - 1; hi = np.ceil(q.max(0)).astype(int) + 2; lo = np.maximum(lo, 0); hi = np.minimum(hi, S); d = (q[1, 0] - q[0, 0]) * (q[2, 1] - q[0, 1]) - (q[2, 0] - q[0, 0]) * (q[1, 1] - q[0, 1])
        if abs(d) < 1e-9 or (hi <= lo).any(): continue
        X, Y = np.meshgrid(np.arange(lo[0], hi[0]), np.arange(lo[1], hi[1])); b = ((X - q[0, 0]) * (q[2, 1] - q[0, 1]) - (q[2, 0] - q[0, 0]) * (Y - q[0, 1])) / d; c = ((q[1, 0] - q[0, 0]) * (Y - q[0, 1]) - (X - q[0, 0]) * (q[1, 1] - q[0, 1])) / d; a = 1 - b - c; e = -.02 - 1.2 / max(4, abs(d)) ** .5; k = (a >= e) & (b >= e) & (c >= e)
        if not k.any(): continue
        i = list(t.vertices); V = np.concatenate([P[i], Nn[i], K[i, None], M[i, None]], 1); val = a[k][:, None] * V[0] + b[k][:, None] * V[1] + c[k][:, None] * V[2]; F[Y[k], X[k]] = val; hit[Y[k], X[k]] = True
    yy, xx = np.nonzero(hit); f = F[yy, xx]; p, nz, kk, m = f[:, :3], f[:, 5], f[:, 6], np.clip(f[:, 7], 0, 1); g = src[np.clip((yy + .5) * h / S, 0, h - 1).astype(int), np.clip((xx + .5) * w / S, 0, w - 1).astype(int)]
    lum = g @ np.array([.3, .59, .11]); med = np.median(lum); rel = np.clip(lum / med, .25, 2.2); strand = noise(p * np.array([2.2, .8, 2.2]), 2.6); eye = sm(*EYE[name][3:], g.min(1)) * (np.linalg.norm(p - np.array(EYE[name][:3]), axis=1) < .75)
    if name not in EYES:  # 눈 두 개의 가운데(게임에서 눈빛 꼬리를 다는 자리)
        q = p[eye > .5]; c = np.median(q[:, 0]) if len(q) else 0; EYES[name] = [[round(float(x), 3) for x in q[k].mean(0)] for k in (q[:, 0] > c, q[:, 0] <= c) if k.any()]; print(name, "눈", EYES[name], len(q))
    L = np.clip(kk, 0, 1.6) * (.86 + .20 * nz) * rel ** 1.35 * (.84 + .32 * strand) * (1 + .10 * (p[:, 2] / H - .5)); out = {}
    for tag, (main, deep, hot) in cols.items():
        main, deep, hot = (np.array(c_, np.float32) / 255 for c_ in (main, deep, hot)); q = np.clip(L, 0, 1.7)[:, None]; c = deep + (main - deep) * sm(.12, 1.0, q); c = c + (hot - c) * sm(.86, 1.42, q) * .92; c = c + (hot - c) * (sm(.1, .9, m) * .40)[:, None]; c = c + (np.array((1, 1, 1)) - c) * eye[:, None]
        al = 1 - .90 * sm(.0, 1.0, np.clip(m ** 1.25 * 1.06 - (noise(p * np.array([1.6, 1, 1]), 3.0) - .5) * 1.15 * sm(0, .30, m), 0, 1)); im = np.zeros((S, S, 4), np.float32); im[yy, xx, :3] = c; im[yy, xx, 3] = al; mk = hit.copy()
        for _ in range(10):  # 둘레로 번지게(이음매)
            w_ = cv2.blur(mk.astype(np.float32), (3, 3)); z = cv2.blur(im * mk[..., None], (3, 3)) / np.maximum(w_, 1e-6)[..., None]; nw = (w_ > 0) & ~mk; im[nw] = z[nw]; mk |= nw
        im[~mk, :3] = main; out[tag] = im
    # 스스로 내는 빛(SurfaceAppearance.EmissiveMask): 솟은 결과 연기 끝이 밝고 그늘은 거의 안 냄 · 눈은 가득
    q = np.clip(L, 0, 1.7); g_ = .06 + .50 * sm(.30, 1.05, q) + .30 * sm(.95, 1.45, q); g_ = np.maximum(g_, (.45 + .4 * m) * sm(.02, .3, m)); g_ = np.maximum(g_, eye)
    e = np.zeros((S, S), np.float32); e[yy, xx] = g_; mk = hit.copy()
    for _ in range(10):
        w_ = cv2.blur(mk.astype(np.float32), (3, 3)); z = cv2.blur(e * mk, (3, 3)) / np.maximum(w_, 1e-6); nw = (w_ > 0) & ~mk; e[nw] = z[nw]; mk |= nw
    out["*"] = np.dstack([e, e, e, np.ones_like(e)]); return out


def save(im, path):
    import cv2; cv2.imwrite(path, cv2.cvtColor(np.clip(im[::-1] * 255 + .5, 0, 255).astype(np.uint8), cv2.COLOR_RGBA2BGRA))


def rig(name, s):
    bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene
    bpy.ops.import_scene.gltf(filepath=os.path.join(SRC, name + ".glb")); o = next(x for x in bpy.data.objects if x.type == "MESH"); me = o.data; me.transform(Matrix.Rotation(math.radians(90), 4, "Z") @ o.matrix_world); o.parent = None; o.matrix_world = Matrix(); [bpy.data.objects.remove(x) for x in list(bpy.data.objects) if x != o]
    bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=2e-4); bm.to_mesh(me); bm.free()
    if "custom_normal" in me.attributes: me.attributes.remove(me.attributes["custom_normal"])
    bpy.context.view_layer.objects.active = o; o.select_set(True); m = o.modifiers.new("d", "DECIMATE"); m.ratio = s["faces"] / len(me.polygons); bpy.ops.object.modifier_apply(modifier="d"); me = o.data
    lo = Vector([min(v.co[i] for v in me.vertices) for i in range(3)]); hi = Vector([max(v.co[i] for v in me.vertices) for i in range(3)]); ax = "xyz".index(s["ref"][0]); k = s["ref"][1] / (hi - lo)[ax]; me.transform(Matrix.Scale(k, 4) @ Matrix.Translation((-(lo.x + hi.x) / 2, -(lo.y + hi.y) / 2, -lo.z)))
    for p in me.polygons: p.use_smooth = True
    me.name = o.name = name; bpy.context.view_layer.update()
    # 그늘 → 점마다 하나씩, 그림에 구움
    paint(o, None); P = np.array([v.co[:] for v in me.vertices]); K = np.zeros(len(P)); C = np.zeros(len(P)); ca = me.color_attributes["Col"]
    for l in me.loops: K[l.vertex_index] += ca.data[l.index].color_srgb[0]; C[l.vertex_index] += 1
    K = K / np.maximum(C, 1); K = K / np.percentile(K, 90); me.color_attributes.remove(ca); M = smoke_mask(name, me, P, s["bones"]); cols = {n: v for n, v in SPIRIT.items()} if name == "Spirit" else {"": COL[name]}; pics = bake(name, me, P, K, M, cols)
    save(pics.pop("*"), os.path.join(OUT, f"mask_{name}.png"))
    for tag, im in pics.items(): save(im, os.path.join(OUT, f"tex_{name}{'_' + tag if tag else ''}.png"))
    gm = np.array([0]); path = os.path.join(OUT, f"tex_{name}{'_wind' if name == 'Spirit' else ''}.png"); mt = bpy.data.materials.new("T_" + name); mt.use_nodes = True; tx = mt.node_tree.nodes.new("ShaderNodeTexImage"); tx.image = bpy.data.images.load(path); tx.image.name = "T_" + name; mt.node_tree.links.new(tx.outputs[0], mt.node_tree.nodes["Principled BSDF"].inputs["Base Color"]); me.materials.clear(); me.materials.append(mt)
    # 뼈대
    arm = bpy.data.armatures.new("Rig"); ao = bpy.data.objects.new("Rig", arm); sc.collection.objects.link(ao); bpy.context.view_layer.objects.active = ao; bpy.ops.object.mode_set(mode="EDIT")
    for bn, (pa, a, b) in s["bones"].items():
        e = arm.edit_bones.new(bn); e.head, e.tail = a, b
        if pa: e.parent = arm.edit_bones[pa]
    bpy.ops.object.mode_set(mode="OBJECT")
    # 무게: 블렌더의 열 퍼뜨리기(가려진 뼈는 안 닿음) → 못 닿은 점은 가까운 뼈
    bpy.ops.object.select_all(action="DESELECT"); o.select_set(True); ao.select_set(True); bpy.context.view_layer.objects.active = ao; bpy.ops.object.parent_set(type="ARMATURE_AUTO")
    names = list(s["bones"]); W = np.zeros((len(P), len(names))); gi = {g.index: names.index(g.name) for g in o.vertex_groups if g.name in names}
    for v in me.vertices:
        for g in v.groups:
            if g.group in gi: W[v.index, gi[g.group]] = g.weight
    D = np.stack([segd(P, np.array(a), np.array(b)) for _, a, b in s["bones"].values()], 1); miss = W.sum(1) < .05; print(name, "점", len(P), "면", len(me.polygons), "열이 못 닿은 점", int(miss.sum()), "연기 점", int((M > 0).sum()))
    for i in np.where(miss)[0]: j = int(D[i].argmin()); W[i, j] = 1
    # 이웃끼리 한 번 고르게 → 넷만 남기기
    E = np.array([e.vertices[:] for e in me.edges]); W /= W.sum(1, keepdims=True)
    for _ in range(3):
        A = W.copy(); n = np.ones(len(P)); np.add.at(A, E[:, 0], W[E[:, 1]]); np.add.at(A, E[:, 1], W[E[:, 0]]); np.add.at(n, E[:, 0], 1); np.add.at(n, E[:, 1], 1); W = W * .5 + A / n[:, None] * .5
    cut = np.sort(W, 1)[:, -4][:, None]; W[(W < cut) | (W < .02)] = 0; W /= W.sum(1, keepdims=True)
    o.vertex_groups.clear(); vg = [o.vertex_groups.new(name=n) for n in names]
    for i, j in zip(*np.nonzero(W)): vg[j].add([int(i)], float(W[i, j]), "REPLACE")
    if SHOT: shots(name, s, o, ao, sc)
    # 게임 크기로 · 앞이 -Y 로(로블록스 -Z) · 뼈대째
    q = s["size"] / s["ref"][1]; X = Matrix.Rotation(math.pi, 4, "Z") @ Matrix.Scale(q, 4) @ align(s); o.parent = None; o.matrix_world = Matrix(); me.transform(X); ao.data.transform(X); bpy.context.view_layer.update()
    # 두 조각으로: 연기가 섞인 면은 Smoke. 가르기 전의 법선을 그대로 써서 이은 데가 안 보이게
    nv = [v.normal.copy() for v in me.vertices]; sm_ = [max(M[i] for i in p.vertices) > .02 for p in me.polygons]; parts = []; lay = me.attributes.new("vn", "FLOAT_VECTOR", "POINT")
    for i, v in enumerate(nv): lay.data[i].vector = v
    P2 = np.array([v.co[:] for v in me.vertices]); info[name] = dict(size=[round(float(x), 4) for x in np.ptp(P2, 0)[[0, 2, 1]]], faces=len(me.polygons), smoke=int(sum(sm_)), bones=len(names))
    for tag, want in (("Body", False), ("Smoke", True)):
        x = o.copy(); x.data = me.copy(); sc.collection.objects.link(x); bm = bmesh.new(); bm.from_mesh(x.data); bm.faces.ensure_lookup_table(); bmesh.ops.delete(bm, geom=[f for f in bm.faces if sm_[f.index] != want], context="FACES"); bm.to_mesh(x.data); bm.free(); x.name = x.data.name = f"{name}__{tag}"
        x.data.normals_split_custom_set_from_vertices([a.vector[:] for a in x.data.attributes["vn"].data]); x.data.attributes.remove(x.data.attributes["vn"]); x.modifiers.clear(); mod = x.modifiers.new("Armature", "ARMATURE"); mod.object = ao; x.parent = ao; parts.append(x)
    bpy.ops.object.select_all(action="DESELECT"); [x.select_set(True) for x in parts + [ao]]; bpy.context.view_layer.objects.active = ao
    bpy.ops.export_scene.fbx(filepath=os.path.join(OUT, f"companion_{name.lower()}.fbx"), use_selection=True, object_types={"MESH", "ARMATURE"}, path_mode="COPY", embed_textures=True, mesh_smooth_type="FACE", axis_forward="-Z", axis_up="Y", add_leaf_bones=False, bake_anim=False, armature_nodetype="NULL")


POSES = {  # 살펴보기용 자세: (뼈, 축, 각) — 모형 기준 축으로 돌림
    "Wolf": [("FLU", "x", 40), ("FLL", "x", -30), ("FRU", "x", -45), ("FRL", "x", -20), ("HLU", "x", -40), ("HLL", "x", 25), ("HRU", "x", 45), ("HRL", "x", -30), ("Neck", "x", 15), ("Tail1", "x", -30), ("Mane2", "z", 20)],
    "Bear": [("FLU", "x", 32), ("FRU", "x", -35), ("HLU", "x", -30), ("HRU", "x", 35), ("HRL", "x", -20), ("Neck", "z", 15)],
    "Hawk": [("WL1", "y", 55), ("WL2", "y", 15), ("WR1", "y", -55), ("WR2", "y", -15), ("Tail", "x", 20), ("Head", "x", 10)],
    "Spirit": [("ARU", "y", 70), ("ALL", "z", 60), ("Head", "z", 25), ("T1", "x", 15), ("T3", "y", 25), ("EL", "y", 25), ("ER", "y", -25)],
}


def shots(name, s, o, ao, sc):  # 처음 자세와 움직인 자세를 옆 · 앞에서
    m = bpy.data.materials.new("P"); m.use_nodes = True; t = m.node_tree; old = o.data.materials[0]; tex = next(n.image for n in old.node_tree.nodes if n.type == "TEX_IMAGE"); x = t.nodes.new("ShaderNodeTexImage"); x.image = tex; e = t.nodes.new("ShaderNodeEmission"); tr = t.nodes.new("ShaderNodeBsdfTransparent"); mx = t.nodes.new("ShaderNodeMixShader"); t.links.new(x.outputs[0], e.inputs[0]); t.links.new(x.outputs[1], mx.inputs[0]); t.links.new(tr.outputs[0], mx.inputs[1]); t.links.new(e.outputs[0], mx.inputs[2]); t.links.new(mx.outputs[0], t.nodes["Material Output"].inputs[0]); o.data.materials[0] = m
    w = bpy.data.worlds.new("w"); sc.world = w; w.use_nodes = True; w.node_tree.nodes["Background"].inputs[0].default_value = (.012, .014, .02, 1); sc.render.engine = "CYCLES"; sc.cycles.samples = 10; sc.cycles.use_denoising = False; sc.cycles.max_bounces = 1; sc.cycles.transparent_max_bounces = 12; sc.view_settings.view_transform = "Standard"; sc.render.resolution_x = sc.render.resolution_y = 620; cam = bpy.data.objects.new("c", bpy.data.cameras.new("c")); sc.collection.objects.link(cam); sc.camera = cam; cam.data.type = "ORTHO"; S = max(o.dimensions) * 1.2; cam.data.ortho_scale = S; C = Vector((0, 0, o.dimensions.z / 2)); from PIL import Image; ims = []
    for pose in (0, 1):
        if pose:
            for bn, ax, deg in POSES[name]: pb = ao.pose.bones[bn]; R = pb.bone.matrix_local.to_3x3(); Q = Matrix.Rotation(math.radians(deg), 3, ax.upper()); pb.rotation_mode = "QUATERNION"; pb.rotation_quaternion = (R.inverted() @ Q @ R).to_quaternion()
        bpy.context.view_layer.update()
        for d in ((1, .0, .1), (.55, 1, .3)):
            D = Vector(d).normalized(); cam.location = C + D * 30; cam.rotation_euler = (-D).to_track_quat("-Z", "Y").to_euler(); sc.render.filepath = os.path.join(SHOT, "_t.png"); bpy.ops.render.render(write_still=True); ims.append(Image.open(sc.render.filepath).convert("RGB"))
    g = Image.new("RGB", (620 * 4, 620)); [g.paste(i, (j * 620, 0)) for j, i in enumerate(ims)]; g.save(os.path.join(SHOT, name + "_rig.png"))
    for pb in ao.pose.bones: pb.rotation_quaternion = (1, 0, 0, 0)
    o.data.materials[0] = old; bpy.context.view_layer.update()


TIPS = {  # 연기 · 빛 꼬리를 다는 자리(기준 크기): 이름 = (뼈, 자리)
    "Wolf": {"Mouth": ("Head", (-.1, 3.2, 3.72)), "ManeA": ("Mane1", (.45, .95, 4.95)), "ManeB": ("Mane2", (-.1, .15, 4.25)), "ManeT": ("Mane3", (-1.15, -.75, 4.6)), "TailM": ("Tail3", (-.75, -2.9, 1.95)), "TailT": ("Tail4", (-1.1, -2.95, 3.7)), "Back": ("Hips", (.15, -.5, 3.35)), "Chest": ("Chest", (.4, 1.9, 2.6)),
             "FL": ("FLP", (.98, 1.75, .1)), "FR": ("FRP", (-.06, 1.8, .1)), "HL": ("HLP", (.98, -.85, .1)), "HR": ("HRP", (-.7, -.95, .1)), "AFL": ("FLL", (.98, .95, 1.1)), "AHL": ("HLL", (.8, -1.7, 1.1)), "AHR": ("HRL", (-.62, -1.7, 1.1))},
    "Bear": {"Mouth": ("Head", (-.1, 3.55, 2.75)), "ManeA": ("Neck", (-.75, 1.9, 5.05)), "ManeT": ("Mane1", (.0, -.72, 5.5)), "Back": ("Hips", (.35, -2.2, 4.75)), "BackB": ("Hips", (.9, -2.5, 4.6)), "Chest": ("Chest", (-.35, 1.4, 2.4)),
             "FL": ("FLP", (.25, 1.35, .1)), "FR": ("FRP", (-1.38, 1.25, .1)), "HL": ("HLP", (1.5, -1.6, .1)), "HR": ("HRP", (-1.0, -1.9, .1))},
    "Hawk": {"Mouth": ("Head", (.0, 1.95, 1.9)), "WL": ("WL3", (3.55, .1, 4.0)), "WLB": ("WL2", (2.4, -.5, 2.9)), "WR": ("WR3", (-3.45, .2, 4.2)), "WRB": ("WR2", (-2.4, -.4, 2.9)), "TailL": ("Tail", (.95, -1.85, .35)), "TailR": ("Tail", (-.95, -1.85, .35)), "Back": ("Body", (.0, -.2, 2.0)), "Feet": ("Body", (.0, .7, .45))},
    "Spirit": {"Chest": ("Chest", (.02, -.02, 1.9)), "TailM": ("T3", (-.2, .0, .66)), "TailT": ("T6", (.0, -.1, .03)), "HandL": ("ALL", (-.06, .16, 1.76)), "HandR": ("ARL", (-.5, .06, 1.27)), "HornL": ("Head", (.3, -.1, 3.13)), "HornR": ("Head", (-.26, -.22, 3.17)), "EarL": ("EL", (.74, .03, 2.88)), "EarR": ("ER", (-.75, -.26, 3.07))},
}


def config(path):
    f = lambda v: "V(%s)" % ", ".join(f"{x:.3f}".rstrip("0").rstrip(".") for x in v); out = ["-- 영혼수·정령 모형의 자리표(tools/companions_rig.py 가 만듦 — 손으로 고치지 말 것). 좌표 = 모형 바닥 가운데 기준, 앞 -Z", "local V = Vector3.new", "return {"]
    for n in T:
        q = T[n]["size"] / T[n]["ref"][1]; A = align(T[n]); g = lambda p: (lambda w: (w.x * q, w.z * q, -w.y * q))(A @ Vector(p))  # (오른쪽, 위, 뒤) — 블렌더 기준 앞 +Y → 게임 -Z
        out.append(f"\t{n} = {{"); out.append("\t\tsize = %s, k = %.4f," % (f(info[n]["size"]), q)); out.append("\t\teyes = { %s }," % ", ".join(f(g(e)) for e in EYES[n]))
        out.append("\t\ttips = {"); out += ["\t\t\t%s = { \"%s\", %s }," % (k, b, f(g(p))) for k, (b, p) in TIPS[n].items()]; out.append("\t\t},"); out.append("\t},")
    open(path, "w", encoding="utf-8").write("\n".join(out + ["}", ""]))


for n, s in T.items(): rig(n, s)
json.dump(info, open(os.path.join(OUT, "companions.json"), "w")); print(json.dumps(info)); config(os.path.join(OUT, "CompanionRigs.luau"))
