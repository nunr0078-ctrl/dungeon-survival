# 지옥불 협곡의 검은 이끼(시안 19): 절벽 판의 턱마다 얹혀 늘어진 마른 이끼 = 가닥을 그린 투명 그림 + 얇은 판들(12-26, 굵은 띠로 빚은 처음 것은 가까이서 금빛 가시처럼 보였음)
#   python3 tools/floor5_moss.py <출력 폴더>   → f5_moss.png(투명, Image 로 올림) + floor5_moss.fbx(HellMossA~C__Body) → floor5_kit.luau 가 SurfaceAppearance(투명)로 입힘
#   자리는 절벽 판(HellWallA~C, 같은 씨앗 11 · 27 · 43)과 같은 좌표
import sys, os, math, random
H = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, H + "/paint"); import bpy, numpy as np, cairocffi as cairo, cv2
from mathutils import Vector
OUT = sys.argv[1]; os.makedirs(OUT, exist_ok=True); TAU = math.tau
# ── 그림 1024: 위 절반 = 늘어진 가닥 네 장(256×512), 아래 왼쪽 절반의 넷 = 얹힌 뭉치(256×256), 아래 오른쪽의 넷 = 돋은 풀 둘 · 마른 가지 둘
S = 1024; sf = cairo.ImageSurface(cairo.FORMAT_ARGB32, S, S); cx = cairo.Context(sf); cx.set_line_cap(cairo.LINE_CAP_ROUND)
def shade(R, k): b = (46, 40, 30); t = (104, 90, 62); v, w = R.uniform(.76, 1.14), R.uniform(-.05, .05); return [((b[i] * (1 - k) + t[i] * k) * (v + w * (1 - i))) / 255 for i in range(3)]
def strand(pts, w0, w1, c, a=1.0):  # 끝으로 갈수록 가는 한 가닥
    n = len(pts)
    for i in range(n - 1): t = i / (n - 1); cx.set_line_width(w0 * (1 - t) + w1 * t); cx.set_source_rgba(*c, a); cx.move_to(*pts[i]); cx.line_to(*pts[i + 1]); cx.stroke()
def clip(x, y, w, h): cx.save(); cx.rectangle(x + 3, y + 3, w - 6, h - 6); cx.clip()
def hang(x0, y0, R, dens, long):
    clip(x0, y0, 256, 512)
    for layer in range(3):  # 뒤 = 어둡고 길게, 앞 = 밝고 짧게
        for _ in range(int(dens * (1.2 - layer * .25))):
            u = min(1, max(0, R.gauss(.5, .22))); x, y = x0 + 14 + u * 228, y0 + R.uniform(8, 46) + abs(u - .5) * 26; env = (1 - abs(u - .5) * 1.25) * long; l = (40 + (R.random() ** 2.1) * 430 * env) * (1 - layer * .2); sw = R.uniform(-.10, .10); ph = R.uniform(0, TAU); am = R.uniform(2, 9); pts = []
            for i in range(11): t = i / 10; pts.append((x + sw * l * t + am * math.sin(ph + t * 4.2) * t, y + l * t))
            strand(pts, R.uniform(2.6, 5.2), .7, shade(R, .12 + layer * .30 + R.uniform(0, .25)))
            for _ in range(R.randint(1, 4)):  # 옆으로 뻗은 잔가닥
                i = R.randint(1, 8); q = pts[i]; a = R.uniform(-.9, .9); m = R.uniform(8, 26); strand([q, (q[0] + math.sin(a) * m * .6, q[1] + m * .5), (q[0] + math.sin(a) * m, q[1] + m)], 1.8, .5, shade(R, .1 + layer * .3))
    for _ in range(260): x, y = x0 + 128 + R.gauss(0, 62), y0 + R.uniform(6, 60); a = R.uniform(0, TAU); m = R.uniform(8, 24); strand([(x, y), (x + math.cos(a) * m, y + math.sin(a) * m * .7)], R.uniform(1.5, 3.4), .8, shade(R, R.uniform(0, .7)))
    cx.restore()
def mat(x0, y0, R):  # 위에서 본 엉킨 뭉치
    clip(x0, y0, 256, 256)
    for k in range(560): r = 108 * math.sqrt(R.random()); a = R.uniform(0, TAU); q = (x0 + 128 + math.cos(a) * r, y0 + 128 + math.sin(a) * r * .86); b = a + R.uniform(-1.5, 1.5); m = R.uniform(14, 44) * (1.1 - r / 190); c = R.uniform(-.8, .8); strand([q, (q[0] + math.cos(b) * m * .5, q[1] + math.sin(b) * m * .5), (q[0] + math.cos(b + c) * m, q[1] + math.sin(b + c) * m)], R.uniform(1.8, 4.4), .7, shade(R, min(1, k / 560 * .75 + R.uniform(0, .25))))
    cx.restore()
def tuft(x0, y0, R):  # 돋은 마른 풀
    clip(x0, y0, 256, 256)
    for k in range(120): x = x0 + 128 + R.gauss(0, 30); a = (x - x0 - 128) / 60 + R.uniform(-.35, .35); l = R.uniform(60, 214) * (1 - abs(x - x0 - 128) / 150); strand([(x + math.sin(a) * l * t + math.sin(a) * 34 * t * t, y0 + 250 - math.cos(a) * l * t * (1 - .12 * t)) for t in (0, .25, .5, .75, 1)], R.uniform(2.4, 4.6), .6, shade(R, k / 120 * .8))
    cx.restore()
def twig(x0, y0, R):  # 새까만 마른 가지
    clip(x0, y0, 256, 256)
    def br(x, y, a, l, w, k):
        pts = [(x, y)]
        for i in range(5): a += R.uniform(-.28, .28); x, y = x + math.sin(a) * l / 5, y - math.cos(a) * l / 5; pts.append((x, y))
        strand(pts, w, w * .5, [v / 255 * R.uniform(.8, 1.2) for v in (34, 30, 30)])
        if k: [br(*pts[i], a + R.choice((-1, 1)) * R.uniform(.4, .95), l * R.uniform(.45, .72), w * .55, k - 1) for i in (2, 3, 4, 5)[-R.randint(2, 4):]]
    [br(x0 + 128 + R.uniform(-14, 14), y0 + 252, R.uniform(-.7, .7), R.uniform(80, 130), R.uniform(5, 7.5), 3) for _ in range(4)]; cx.restore()
for i in range(4): hang(i * 256, 0, random.Random(20 + i), 74, (.62, 1.0, .8, .48)[i])
for i in range(4): mat(i % 2 * 256, 512 + i // 2 * 256, random.Random(40 + i))
for i in range(2): tuft(512, 512 + i * 256, random.Random(60 + i)); twig(768, 512 + i * 256, random.Random(80 + i))
b = np.frombuffer(sf.get_data(), np.uint8).reshape(S, S, 4).astype(np.float32); al = b[..., 3:] / 255; rgb = np.where(al > .02, b[..., :3] / np.maximum(al, .02), 0); m = (al > .3).astype(np.float32)
pad = cv2.GaussianBlur(rgb * m, (0, 0), 6) / (cv2.GaussianBlur(m, (0, 0), 6)[..., None] + 1e-4) if m.ndim == 2 else cv2.GaussianBlur(rgb * m, (0, 0), 6) / np.maximum(cv2.GaussianBlur(np.repeat(m, 3, 2), (0, 0), 6), 1e-3)
rgb = np.where(al > .3, rgb, np.where(pad > 1, pad, np.array((30, 40, 46), np.float32))); cv2.imwrite(f"{OUT}/f5_moss.png", np.concatenate([np.clip(rgb, 0, 255), al * 255], 2).astype(np.uint8))
# ── 판
HANG = [(i / 4, .5, (i + 1) / 4, 1.0) for i in range(4)]; MAT = [(i % 2 * .25, .25 - i // 2 * .25, i % 2 * .25 + .25, .5 - i // 2 * .25) for i in range(4)]; TUFT = [(.5, .25, .75, .5), (.5, 0, .75, .25)]; TWIG = [(.75, .25, 1, .5), (.75, 0, 1, .25)]
sys.argv = ["x", "-", "-", ""]; G = {"__file__": H + "/floor5_props.py", "__name__": "kit"}; exec(compile(open(H + "/floor5_props.py", encoding="utf-8").read(), "floor5_props", "exec"), G)
bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene; mt = bpy.data.materials.new("moss"); V = lambda x, y, z: Vector((x, y, z))
for name, seed in (("A", 11), ("B", 27), ("C", 43)):
    p = G["PROPS"]["HellWall" + name](); t = p.tree(["Rock"]); R = random.Random(seed + 5); down = V(0, 0, -1); vs, fs, uv, ns = [], [], [], []
    def strip(rows, q, nrm):  # rows = [(왼쪽, 오른쪽), …] 위 → 아래, q = 그림 칸
        rows = [tuple(V(max(-13.9, min(13.9, e.x)), e.y, e.z) for e in q_) for q_ in rows]; b = len(vs); n = len(rows)
        for l, r in rows: vs.extend((l, r))
        L = [0]
        for i in range(1, n): L.append(L[-1] + ((rows[i][0] + rows[i][1]) / 2 - (rows[i - 1][0] + rows[i - 1][1]) / 2).length)
        for i in range(n - 1): v0, v1 = q[3] - (q[3] - q[1]) * L[i] / L[-1], q[3] - (q[3] - q[1]) * L[i + 1] / L[-1]; fs.append((b + i * 2, b + i * 2 + 2, b + i * 2 + 3, b + i * 2 + 1)); uv.extend(((q[0], v0), (q[0], v1), (q[2], v1), (q[2], v0))); ns.extend([nrm] * 4)
    spots, tries = [], 0
    while len(spots) < 13 and tries < 1600:
        tries += 1; x, y = R.uniform(-11.6, 11.6), R.uniform(-10.5, -1.5); h = t.ray_cast(V(x, y, 43), down)
        if h[0] and h[1].z > .45 and h[0].z > 2.5 and all((h[0] - q).length > 3.6 for q in spots): spots.append(h[0].copy())
    for c in spots:
        r = R.uniform(1.5, 3.0); ed = c.y
        while ed > c.y - 6:
            g = t.ray_cast(V(c.x, ed - .25, c.z + 1.2), down)
            if not g[0] or g[0].z < c.z - 1.0: break
            ed -= .25
        def top(x, y): g = t.ray_cast(V(x, y, c.z + 2.2), down); return g[0].z if g[0] and abs(g[0].z - c.z) < 1.7 else c.z
        def front(x, z): g = t.ray_cast(V(x, -30, z), V(0, 1, 0)); return g[0].y if g[0] else ed
        for _ in range(R.randint(3, 5)):  # 턱 위에 얹힌 뭉치
            m = R.uniform(1.3, 2.3) * r * .75; q = V(c.x + R.uniform(-r, r) * .8, (ed + c.y) / 2 + R.uniform(-.4, .8), 0); a = R.uniform(0, TAU); ax, ay = V(math.cos(a), math.sin(a), 0) * m, V(-math.sin(a), math.cos(a), 0) * m; P = [q + ax + ay, q - ax + ay, q + ax - ay, q - ax - ay]
            hit = [t.ray_cast(V(e.x, max(e.y, ed + .1), c.z + 2.2), down) for e in P]
            if sum(not g[0] or abs(g[0].z - c.z) > 1.7 for g in hit) > 1: continue
            for e in P: e.z = top(e.x, max(e.y, ed + .1)) + R.uniform(.14, .42)
            strip([(P[1], P[0]), (P[3], P[2])], R.choice(MAT), V(0, -.35, .94))
        for k in range(R.randint(6, 9)):  # 앞으로 늘어진 가닥: 턱 위에서 시작해 모서리를 넘어 벽을 타고
            w = R.uniform(1.5, 2.6); x = c.x + R.uniform(-r, r) * 1.05; ok = [t.ray_cast(V(x + o_, ed + .5, c.z + 2.2), down) for o_ in (-w * .4, 0, w * .4)]
            if any(not g[0] or abs(g[0].z - c.z) > 1.3 for g in ok) or abs(front(x, c.z - .8) - ed) > 1.6: continue  # 턱이 끝난 데서 허공에 걸리지 않게
            l = R.choice((R.uniform(1.8, 3.2), R.uniform(2.6, 5.4))); z0 = top(x, ed + .5) + .16; rows = []; tilt = R.uniform(-.12, .12)
            for y, z in ((ed + .95, z0 + .05), (ed + .15, z0 + .02), (None, z0 - .5), (None, z0 - l * .5), (None, z0 - l)):
                yy = y if y is not None else min(front(x - w * .3, z), front(x + w * .3, z), ed + .1) - R.uniform(.10, .30); dx = tilt * (z0 - z); rows.append((V(x - w / 2 + dx, yy, z), V(x + w / 2 + dx, yy, z)))
            strip(rows, HANG[k % 4], V(0, -.86, .5))
        if R.random() < .8:  # 돋은 풀
            for _ in range(2): m = R.uniform(1.0, 1.9); q = V(c.x + R.uniform(-r, r) * .8, (ed + c.y) / 2 + R.uniform(-.2, .8), 0); q.z = top(q.x, q.y) - .12; a = R.uniform(-.7, .7); d = V(math.cos(a), math.sin(a), 0) * m / 2; strip([(q - d + V(0, 0, m), q + d + V(0, 0, m)), (q - d, q + d)], R.choice(TUFT), V(0, -.8, .6))
        if R.random() < .45:  # 마른 가지
            m = R.uniform(2.6, 4.4); q = V(c.x + R.uniform(-r, r) * .6, (ed + c.y) / 2 + .4, 0); q.z = top(q.x, q.y) - .2; a = R.uniform(-.5, .5)
            for b_ in (0, 1.5): d = V(math.cos(a + b_), math.sin(a + b_), 0) * m / 2; strip([(q - d + V(0, 0, m), q + d + V(0, 0, m)), (q - d, q + d)], TWIG[0 if b_ else 1], V(0, -.8, .6))
    me = bpy.data.meshes.new(f"HellMoss{name}__Body"); me.from_pydata([tuple(v) for v in vs], [], fs); me.uv_layers.new(name="UV").data.foreach_set("uv", [c for q in uv for c in q]); me.materials.append(mt); me.polygons.foreach_set("use_smooth", [True] * len(fs)); me.normals_split_custom_set([n.normalized()[:] for n in ns]); sc.collection.objects.link(bpy.data.objects.new(me.name, me)); lo = [min(v[a] for v in vs) for a in range(3)]; hi = [max(v[a] for v in vs) for a in range(3)]; print(f"HellMoss{name} 턱 {len(spots)} 판 {len(fs)} 크기 {[round(b - a, 4) for a, b in zip(lo, hi)]} 가운데 {[round((a + b) / 2, 4) for a, b in zip(lo, hi)]}")
[o.select_set(True) for o in sc.objects]; bpy.ops.export_scene.fbx(filepath=f"{OUT}/floor5_moss.fbx", use_selection=True, object_types={"MESH"}, path_mode="COPY", embed_textures=False, bake_space_transform=True, axis_forward="-Z", axis_up="Y", mesh_smooth_type="OFF"); print(os.path.getsize(f"{OUT}/floor5_moss.fbx"))
bpy.ops.wm.save_as_mainfile(filepath=f"{OUT}/moss.blend")
