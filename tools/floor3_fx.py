# 3층 화면 효과 그림과 하늘 둘레 모형(12-25)
#   python3 tools/floor3_fx.py <출력 폴더> [floor3_paint 출력 폴더]   → f3_band · f3_haze(하늘 아래쪽을 안개 색으로 덮는 띠: 옅은 것 · 숲의 짙은 것) · f3_fade(첨탑 위쪽이 어둠 속으로 사라지는 그림: 둘째 인자의 SpireShaft 를 정면에서 찍음) · f3_ripple(물결) · f3_seed(은빛 홀씨) · f3_petal(꽃잎) .png + f3_dome.fbx(하늘 45도 한 쪽 · 첨탑 둘레 상자)
#   띠·그러데이션은 흰색 + 투명도만 → 안개 끝 너머에 두면 로블록스가 안개 색으로 칠해 줌(client/Floor3Fx)
import sys, os, math, random
import numpy as np, cv2, cairocffi as cairo
OUT = sys.argv[1]; os.makedirs(OUT, exist_ok=True)
E0, E1 = -25., 90.  # 띠 그림의 아래·위 높이(도)
smooth = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
def tnoise(w, h, nx, ny, seed, octs=4, tiley=False):  # 가로(와 세로)로 이어지는 얼룩
    r = np.zeros((h, w), np.float32); R = np.random.RandomState(seed); a, s = .5, 0
    for o in range(octs):
        gx, gy = nx * 2 ** o, ny * 2 ** o; g = R.rand(gy + (0 if tiley else 1), gx).astype(np.float32); g = np.concatenate([g, g[:, :1]], 1)
        if tiley: g = np.concatenate([g, g[:1]], 0)
        x = np.arange(w) / w * gx; y = np.arange(h) / h * gy; xi, yi = x.astype(int), y.astype(int); fx, fy = x - xi, y - yi; fx, fy = fx * fx * (3 - 2 * fx), (fy * fy * (3 - 2 * fy))[:, None]
        t = g[yi][:, xi] * (1 - fx) + g[yi][:, xi + 1] * fx; b = g[yi + 1][:, xi] * (1 - fx) + g[yi + 1][:, xi + 1] * fx; r += a * (t * (1 - fy) + b * fy); s += a; a *= .5
    return r / s
def save(n, alpha, rgb=None):
    h, w = alpha.shape; o = np.full((h, w, 4), 255, np.uint8); d = (np.random.RandomState(1).rand(h, w) - .5) / 255
    if rgb is not None: o[..., :3] = np.clip(rgb, 0, 255).astype(np.uint8)[..., ::-1]
    o[..., 3] = np.clip((alpha + d * (alpha > .003)) * 255 + .5, 0, 255).astype(np.uint8); cv2.imwrite(f"{OUT}/{n}.png", o)

W, H = 512, 1024; e = (E1 - (np.arange(H) + .5) / H * (E1 - E0))[:, None].astype(np.float32); n = tnoise(W, H, 3, 14, 3) - .5; n2 = tnoise(W, H, 2, 7, 8) - .5
save("f3_band", 1 - smooth(1.2, 12.5, e + n * 7 * smooth(0, 6, e)))
save("f3_haze", np.interp(e + n2 * 26 * smooth(8, 30, e), [0, 12, 26, 42, 60, 80, 90], [1, .96, .82, .52, .24, .07, .04]).astype(np.float32))

# 물결: 흐르는 쪽(세로)에 비스듬히 누운 가는 빛줄
S = 512; a = tnoise(S, S, 5, 9, 21, 3, True); b = tnoise(S, S, 7, 13, 22, 3, True); m = tnoise(S, S, 3, 4, 23, 3, True)
ridge = lambda q, w: np.clip(1 - np.abs(q - .5) / w, 0, 1) ** 2
save("f3_ripple", np.clip(ridge(a, .055) * .8 + ridge(b, .04) * .55, 0, 1) * smooth(.38, .66, m))

# 은빛 홀씨: 가운데 씨, 가는 솜털 가닥, 끝마다 작은 갓
def seed(S, sd):
    s = cairo.ImageSurface(cairo.FORMAT_ARGB32, S, S); c = cairo.Context(s); R = random.Random(sd); cx = S / 2
    g = cairo.RadialGradient(cx, cx, 0, cx, cx, cx * .98); [g.add_color_stop_rgba(p, 1, 1, 1, q) for p, q in ((0, .62), (.16, .36), (.45, .15), (.8, .04), (1, 0))]; c.set_source(g); c.paint()
    c.set_line_cap(cairo.LINE_CAP_ROUND)
    for i in range(74):
        an = i * 2.39996 + R.uniform(-.1, .1); r = cx * math.sqrt((i + 9) / 84) * R.uniform(.70, .80); x, y = cx + math.cos(an) * r, cx + math.sin(an) * r
        c.set_source_rgba(1, 1, 1, .34); c.set_line_width(S / 300); c.move_to(cx, cx); c.line_to(x, y); c.stroke()
        for k in range(5):
            q = an + (k - 2) * .42; c.set_source_rgba(1, 1, 1, .62); c.set_line_width(S / 330); c.move_to(x, y); c.line_to(x + math.cos(q) * S * .034, y + math.sin(q) * S * .034); c.stroke()
        c.set_source_rgba(1, 1, 1, .9); c.arc(x, y, S / 170, 0, math.tau); c.fill()
    c.set_source_rgba(1, 1, 1, 1); c.arc(cx, cx, S * .034, 0, math.tau); c.fill(); s.flush(); return np.frombuffer(s.get_data(), np.uint8).reshape(S, S, 4)[..., 3].astype(np.float32) / 255
save("f3_seed", seed(512, 4))

# 꽃잎 네 가지(2×2)
S = 256; s = cairo.ImageSurface(cairo.FORMAT_ARGB32, S * 2, S * 2); c = cairo.Context(s)
for k in range(4):
    c.save(); c.translate(S * (k % 2) + S / 2, S * (k // 2) + S / 2); c.rotate([.3, 1.2, -.5, 2.2][k]); w = [.26, .34, .2, .3][k] * S; h = [.38, .33, .40, .36][k] * S
    c.move_to(0, h); c.curve_to(-w * 1.5, h * .2, -w * .9, -h * 1.1, -w * .12, -h * .86); c.line_to(0, -h * .68); c.line_to(w * .16, -h * .9); c.curve_to(w * 1.0, -h * 1.0, w * 1.4, h * .3, 0, h); c.close_path(); g = cairo.LinearGradient(0, h, 0, -h); g.add_color_stop_rgba(0, .72, .72, .74, 1); g.add_color_stop_rgba(.5, .95, .95, .96, 1); g.add_color_stop_rgba(1, 1, 1, 1, 1); c.set_source(g); c.fill()
    c.set_source_rgba(.6, .6, .64, .5); c.set_line_width(S / 70); c.move_to(0, h * .9); c.curve_to(w * .1, 0, -w * .1, -h * .3, 0, -h * .5); c.stroke(); c.restore()
s.write_to_png(f"{OUT}/f3_petal.png")

# 모형: 하늘 45도 한 쪽(안에서 보임, 반지름 1) · 첨탑 둘레 상자(1×1×1, 뚜껑 없음)
import bpy
bpy.ops.wm.read_factory_settings(use_empty=True)
def mesh(n, co, F, uv):
    me = bpy.data.meshes.new(n); me.from_pydata(co, [], F); me.uv_layers.new(name="UV").data.foreach_set("uv", np.asarray(uv, np.float32).ravel()); o = bpy.data.objects.new(n, me); bpy.context.scene.collection.objects.link(o); [setattr(p, "use_smooth", True) for p in me.polygons]
A, EL = 6, 24; co, F, uv = [], [], []
for j in range(EL + 1):
    for i in range(A + 1): el = math.radians(E0 + (E1 - E0) * j / EL); az = math.radians(-22.5 + 45 * i / A); co.append((math.sin(az) * math.cos(el), -math.cos(az) * math.cos(el), math.sin(el)))
at = lambda i, j: j * (A + 1) + i
for j in range(EL):
    for i in range(A):
        q = [(i, j), (i, j + 1), (i + 1, j + 1), (i + 1, j)]
        for tri in ((0, 1, 2), (0, 2, 3)) if j < EL - 1 else ((0, 1, 3),): F.append([at(*q[k]) for k in tri]); uv += [(q[k][0] / A, q[k][1] / EL) for k in tri]
mesh("F3Dome", co, F, uv); co, F, uv = [], [], []
for k in range(4):
    a = k * math.pi / 2; c, s = round(math.cos(a)), round(math.sin(a)); b = len(co)
    for x, z in ((-.5, -.5), (.5, -.5), (.5, .5), (-.5, .5)): co.append((x * c + .5 * s, x * s - .5 * c, z))
    F.append([b, b + 1, b + 2, b + 3]); uv += [(0, 0), (1, 0), (1, 1), (0, 1)]
mesh("F3Fade", co, F, uv)
bpy.ops.export_scene.fbx(filepath=f"{OUT}/f3_dome.fbx", use_selection=False, object_types={"MESH"}, mesh_smooth_type="FACE", add_leaf_bones=False, bake_anim=False, path_mode="STRIP")
d = next(o for o in bpy.data.objects if o.name == "F3Dome"); v = np.array([x.co for x in d.data.vertices]); print("둘레 상자", v.min(0), v.max(0)); p = d.data.polygons[40]; print("면이 안쪽을 보나", p.normal.dot(p.center) < 0)

# 첨탑 끝: 몸통 두 토막을 정면에서 그림색 그대로 찍고 위로 갈수록 투명하게
if len(sys.argv) > 2:
    D = sys.argv[2]; bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene; d = np.load(f"{D}/mesh/SpireShaft__Body.npz"); st = np.concatenate([[0], np.cumsum(d["n"])[:-1]]); me = bpy.data.meshes.new("s"); me.from_pydata(d["co"].tolist(), [], [d["f"][a:a + c].tolist() for a, c in zip(st, d["n"])]); me.uv_layers.new(name="UV").data.foreach_set("uv", d["uv"])
    m = bpy.data.materials.new("m"); m.use_nodes = True; nt = m.node_tree; tx = nt.nodes.new("ShaderNodeTexImage"); tx.image = bpy.data.images.load(f"{D}/tex/T_SpireShaft.jpg"); em = nt.nodes.new("ShaderNodeEmission"); nt.links.new(tx.outputs[0], em.inputs[0]); nt.links.new(em.outputs[0], nt.nodes["Material Output"].inputs[0]); me.materials.append(m)
    for k in range(2): o = bpy.data.objects.new(f"s{k}", me); o.location = (0, 0, 63 * k); o.rotation_euler = (0, 0, math.pi / 2 * k); sc.collection.objects.link(o)
    w = float(d["co"][:, 0].max() - d["co"][:, 0].min()); cam = bpy.data.cameras.new("c"); cam.type = "ORTHO"; cam.ortho_scale = 126; co = bpy.data.objects.new("c", cam); co.location = (0, -100, 63); co.rotation_euler = (math.pi / 2, 0, 0); sc.collection.objects.link(co); sc.camera = co
    sc.render.engine = "CYCLES"; sc.cycles.samples = 16; sc.view_settings.view_transform = "Standard"; sc.render.resolution_x, sc.render.resolution_y = round(1024 * w / 126), 1024; sc.render.film_transparent = True; sc.render.image_settings.color_mode = "RGBA"; sc.render.filepath = f"{OUT}/_s.png"; bpy.ops.render.render(write_still=True)
    im = cv2.resize(cv2.imread(f"{OUT}/_s.png", -1), (256, 1024), interpolation=cv2.INTER_AREA).astype(np.float32); t = (1 - (np.arange(1024) + .5) / 1024)[:, None] * np.ones((1, 256)); al = im[..., 3].astype(np.uint8); full = cv2.morphologyEx(cv2.copyMakeBorder(al, 40, 40, 0, 0, cv2.BORDER_REPLICATE), cv2.MORPH_CLOSE, np.ones((45, 45), np.uint8))[40:-40]
    rgb_ = cv2.inpaint(im[..., :3].astype(np.uint8), ((al < 200) & (full >= 200)).astype(np.uint8) * 255, 5, cv2.INPAINT_TELEA)  # 토막 사이 · 돌 틈으로 뚫린 곳을 메움(안 메우면 안개 속 탑에 검은 줄이 보임)
    save("f3_fade", (1 - smooth(.10, .97, t)) * full.astype(np.float32) / 255, rgb_[..., ::-1]); os.remove(f"{OUT}/_s.png"); print("첨탑 폭", w)
