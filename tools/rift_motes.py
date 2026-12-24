"""균열에서 떠다니는 것들의 그림: 까마귀 날갯짓 · 깃털 · 금화 · 수정 조각 · 눈송이 (4×4 칸, 칸당 128px, 칸 16개 = 한 바퀴)
  python3 tools/rift_motes.py <출력 폴더>   → mote_{crow,feather,coin,gem,snow}.png   (ParticleEmitter 플립북 Grid4x4)
작은 입체를 블렌더로 지어 도는 모습 16장을 찍어 이어 붙임. 수정·깃털은 흰빛 그대로 두고 게임에서 색을 입힘
"""
import sys, os, math, random
import numpy as np, cv2, bpy
from mathutils import Matrix, Vector as V, Euler
OUT = sys.argv[1]; os.makedirs(OUT, exist_ok=True); PX, SS = 128, 3
def fresh():
    bpy.ops.wm.read_factory_settings(use_empty=True); s = bpy.context.scene; s.render.engine = 'CYCLES'; s.cycles.samples = 24; s.cycles.use_denoising = False; s.render.film_transparent = True
    s.render.resolution_x = s.render.resolution_y = PX * SS; s.view_settings.view_transform = 'Standard'
    c = bpy.data.cameras.new('c'); c.type = 'ORTHO'; c.ortho_scale = 2.25; o = bpy.data.objects.new('c', c); o.location = (0, -6, 0); o.rotation_euler = (math.pi / 2, 0, 0); s.collection.objects.link(o); s.camera = o
    w = bpy.data.worlds.new('w'); s.world = w; w.use_nodes = True; w.node_tree.nodes['Background'].inputs[0].default_value = (.5, .55, .65, 1); w.node_tree.nodes['Background'].inputs[1].default_value = .7
    for loc, e, col in (((3, -4, 5), 420, (1, .97, .9)), ((-4, 2, 2), 260, (.75, .85, 1))):
        l = bpy.data.lights.new('l', 'AREA'); l.energy = e; l.size = 2; l.color = col; lo = bpy.data.objects.new('l', l); lo.location = loc; lo.rotation_euler = (-V(loc)).to_track_quat('-Z', 'Y').to_euler(); s.collection.objects.link(lo)
    return s
def mat(col, rough=.5, metal=0, emit=0):
    m = bpy.data.materials.new('m'); m.use_nodes = True; b = m.node_tree.nodes['Principled BSDF']; b.inputs['Base Color'].default_value = (*col, 1); b.inputs['Roughness'].default_value = rough; b.inputs['Metallic'].default_value = metal
    if emit: b.inputs['Emission Color'].default_value = (*col, 1); b.inputs['Emission Strength'].default_value = emit
    return m
def mesh(vs, fs, m, smooth=False):
    me = bpy.data.meshes.new('o'); me.from_pydata([tuple(v) for v in vs], [], fs); me.update(); me.materials.append(m); o = bpy.data.objects.new('o', me); bpy.context.scene.collection.objects.link(o)
    for p in me.polygons: p.use_smooth = smooth
    return o
def shots(name, pose, n=16):
    s = bpy.context.scene; cells = []
    for i in range(n):
        pose(i / n); s.render.filepath = f'{OUT}/_t.png'; bpy.ops.render.render(write_still=True); im = cv2.imread(f'{OUT}/_t.png', cv2.IMREAD_UNCHANGED).astype(np.float32); a = im[..., 3:] / 255; pm = np.dstack([im[..., :3] * a, a * 255]); cells.append(cv2.resize(pm, (PX, PX), interpolation=cv2.INTER_AREA))
    sheet = np.vstack([np.hstack(cells[r * 4:r * 4 + 4]) for r in range(4)]); a = sheet[..., 3:] / 255; rgb = np.where(a > .004, sheet[..., :3] / np.maximum(a, .004), 0)
    blur = cv2.GaussianBlur(sheet[..., :3], (0, 0), 3) / np.maximum(cv2.GaussianBlur(a, (0, 0), 3)[..., None], 1e-3); rgb = np.where(a > .02, rgb, blur)      # 투명한 데에도 가까운 색 → 줄어들 때 테두리가 검어지지 않게
    cv2.imwrite(f'{OUT}/mote_{name}.png', np.dstack([np.clip(rgb, 0, 255), a[..., 0] * 255]).round().astype(np.uint8)); os.remove(f'{OUT}/_t.png'); print(name)
TAU = math.tau
# ── 까마귀: 옆·아래에서 본 날갯짓. 팔꿈치가 반 박자 늦게 따라옴
fresh(); blk = mat((.012, .011, .015), .55)
def tubey(pts, m):
    vs, fs, n = [], [], 8
    for i, (p, r, ry) in enumerate(pts):
        for k in range(n): a = TAU * k / n; vs.append((p[0], p[1] + math.cos(a) * r, p[2] + math.sin(a) * ry))
    for i in range(len(pts) - 1):
        for k in range(n): fs.append((i * n + k, i * n + (k + 1) % n, (i + 1) * n + (k + 1) % n, (i + 1) * n + k))
    fs += [tuple(range(n))[::-1], tuple((len(pts) - 1) * n + k for k in range(n))]; return mesh(vs, fs, m, True)
body = [tubey([((-.58, 0, .02), .10, .02), ((-.36, 0, .01), .08, .05), ((-.12, 0, 0), .13, .12), ((.12, 0, .01), .13, .13), ((.30, 0, .06), .09, .09), ((.42, 0, .09), .085, .08), ((.50, 0, .08), .035, .03), ((.64, 0, .05), .008, .01)], blk)]
wing = {}
for s in (-1, 1): wing[s] = mesh([(0, 0, 0)] * 13, [(0, 1, 6, 5), (1, 2, 7, 6), (2, 3, 8, 7), (3, 4, 9, 8), (8, 9, 10), (7, 8, 11), (6, 7, 12)], blk)
root = bpy.data.objects.new('r', None); bpy.context.scene.collection.objects.link(root)
for o in body + list(wing.values()): o.parent = root
def crow(t):
    a, b = math.sin(TAU * t) * .95 + .12, math.sin(TAU * t - 1.15) * .85
    for s, o in wing.items():
        def at(r, x):                                               # r 날개를 따라 간 거리, x 앞뒤
            q = min(r, .42); e = max(0, r - .42); return V((x, s * (.08 + q * math.cos(a) + e * math.cos(a + b)), .06 + q * math.sin(a) + e * math.sin(a + b)))
        P = [at(0, .20), at(.25, .26), at(.42, .27), at(.70, .16), at(1.02, -.06), at(0, -.16), at(.25, -.20), at(.42, -.18), at(.68, -.20), at(.96, -.18), at(.90, -.34), at(.60, -.36), at(.32, -.34)]
        for v, p in zip(o.data.vertices, P): v.co = p
        o.data.update()
    root.rotation_euler = Euler((math.radians(-24), math.radians(-8), math.radians(-38))); root.location = (0, 0, -.10 * math.sin(TAU * t))
shots('crow', crow)
# ── 깃털: 휜 대 + 갈라진 깃. 천천히 뒤집히며 내려옴
fresh(); fe = mat((.86, .86, .84), .8); q = mat((.62, .60, .56), .6); rnd = random.Random(5); vs, fs, N = [], [], 26
def spine(u): return V((.10 * math.sin(u * 2.6), .10 * math.sin(u * 3.1), -.95 + 1.9 * u))
for i in range(N + 1):
    u = i / N; w = .30 * math.sin(math.pi * min(1, max(0, (u - .12) / .88)) ** .8) ** .75; p = spine(u)
    for s in (-1, 1): k = w * (.55 if i in (9, 10, 17) and s > 0 else .6 if i in (13, 21) and s < 0 else 1); vs += [p, p + V((s * k, .10 * k * (1 + .4 * math.sin(i)), .16 * k + .05))]
for i in range(2, N):
    for s in (0, 1): a = i * 4 + s * 2; b = a + 4; fs.append((a, a + 1, b + 1, b) if s else (a, b, b + 1, a + 1))
fo = mesh(vs, fs, fe); so = mesh([spine(i / 12) + V((math.cos(k * TAU / 5), math.sin(k * TAU / 5), 0)) * .016 * (1.3 - i / 12) for i in range(13) for k in range(5)], [(i * 5 + k, i * 5 + (k + 1) % 5, i * 5 + 5 + (k + 1) % 5, i * 5 + 5 + k) for i in range(12) for k in range(5)], q, True); so.parent = fo
def feather(t): fo.rotation_euler = Euler((.55 * math.sin(TAU * t), .75 + .55 * math.sin(TAU * t + 1.2), TAU * t))
shots('feather', feather)
# ── 금화: 테두리와 가운데 돋을새김이 있는 닳은 동전
fresh(); gd = mat((.86, .56, .16), .34, 1); vs, fs, n = [], [], 40; prof = [(.0, .10), (.30, .10), (.36, .065), (.70, .065), (.76, .12), (.92, .12), (.97, .08), (.97, -.08), (.92, -.12), (.76, -.12), (.70, -.065), (.36, -.065), (.30, -.10), (.0, -.10)]
for r, y in prof:
    for k in range(n): a = TAU * k / n; rr = r * (1 + (.018 * math.sin(a * 3 + 1) if r > .8 else 0)); vs.append((math.cos(a) * rr, y, math.sin(a) * rr))
for i in range(len(prof) - 1):
    for k in range(n): fs.append((i * n + k, i * n + (k + 1) % n, (i + 1) * n + (k + 1) % n, (i + 1) * n + k))
co = mesh(vs, fs, gd); co.data.update(); bpy.context.view_layer.objects.active = co
def coin(t): co.rotation_euler = Euler((.30 * math.sin(TAU * t), .35, TAU * t + .2))
shots('coin', coin)
# ── 수정 조각: 육각 기둥 + 뾰족한 두 끝, 면마다 밝기가 다름
fresh(); g1, g2, g3 = mat((.95, .95, .97), .12, 0, .10), mat((.62, .64, .70), .12, 0, .05), mat((.34, .36, .44), .10); rnd = random.Random(3); n = 6; vs = [(0, 0, 1.02)]
for z, r in ((.58, .34), (-.42, .38)):
    for k in range(n): a = TAU * k / n + .2; j = rnd.uniform(.82, 1.1); vs.append((math.cos(a) * r * j, math.sin(a) * r * j * .8, z + rnd.uniform(-.14, .14)))
vs.append((.10, 0, -.86)); fs = [(0, 1 + k, 1 + (k + 1) % n) for k in range(n)] + [(1 + k, 7 + k, 7 + (k + 1) % n, 1 + (k + 1) % n) for k in range(n)] + [(13, 7 + (k + 1) % n, 7 + k) for k in range(n)]; ge = mesh(vs, fs, g1); ge.data.materials.append(g2); ge.data.materials.append(g3)
for i, p in enumerate(ge.data.polygons): p.material_index = (i * 5 + i // 6) % 3
def gem(t): ge.rotation_euler = Euler((.6 * math.sin(TAU * t), .7 + .4 * math.cos(TAU * t), TAU * t))
shots('gem', gem)
# ── 눈송이: 앞 여덟은 부드러운 알갱이, 뒤 여덟은 여섯 가지 결정(기울기가 제각각)
S = PX * 4; cells = []; rnd = random.Random(8)
for i in range(16):
    c = np.zeros((S, S), np.float32); y, x = np.mgrid[0:S, 0:S].astype(np.float32); x = (x / S - .5) * 2; y = (y / S - .5) * 2
    if i % 2 == 0: r = np.sqrt((x * rnd.uniform(1, 1.25)) ** 2 + (y * rnd.uniform(1, 1.25)) ** 2); c = np.clip(1 - r / rnd.uniform(.42, .62), 0, 1) ** 1.3
    else:
        t0, sq, th = rnd.uniform(0, 1), rnd.uniform(.35, 1), rnd.uniform(0, 3); ink = np.zeros((S, S), np.uint8)
        def P(a, r): u, v = math.cos(a) * r, math.sin(a) * r * sq; return (int((.5 + .5 * (u * math.cos(th) - v * math.sin(th))) * S * 16), int((.5 + .5 * (u * math.sin(th) + v * math.cos(th))) * S * 16))
        for k in range(6):
            a = t0 + k * TAU / 6; cv2.line(ink, P(a, 0), P(a, .84), 255, 14, cv2.LINE_AA, 4)
            for r in (.34, .56): [cv2.line(ink, P(a, r), (lambda q: q)(tuple(int(m) for m in np.array(P(a, r)) + (np.array(P(a + s, .24)) - np.array(P(0, 0))))), 255, 10, cv2.LINE_AA, 4) for s in (-.95, .95)]
        f = ink.astype(np.float32) / 255; c = np.clip(f + cv2.GaussianBlur(f, (0, 0), 14) * .5, 0, 1)
    cells.append(cv2.resize(c, (PX, PX), interpolation=cv2.INTER_AREA))
a = np.vstack([np.hstack(cells[r * 4:r * 4 + 4]) for r in range(4)]); cv2.imwrite(f'{OUT}/mote_snow.png', np.dstack([np.full(a.shape, 255, np.float32)] * 3 + [a * 255]).round().astype(np.uint8)); print('snow')
