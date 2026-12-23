# 방어구·반지 아이콘용 렌더 (12-23) — 몸에 맞추기 전 트리포 원본 glb(DungeonAssets/armor/raw)를 블렌더(bpy)로 찍는다
#   지금 게임 속 장갑·각반·장화는 몸 상자에 맞춘 네모 통이라 그대로 찍으면 전부 상자로 보임 → 원본 모양을 씀
#   짝수 단계 = 같은 모양 + tiers/<부위>_<h|l>_tier<n>.png
#   python3 armor_render.py <armor 폴더> <출력 폴더> <부위_h|l_단계 | ring_단계>[@yaw,pitch[,pair]] ...
import bpy, sys, os, math
from mathutils import Vector, Matrix
SRC, OUT = sys.argv[1], sys.argv[2]
FIX = {"helm_l_t1": 90, "boots_h_t2": 90, "legs_l_t1": -90, "legs_l_t2": -90, "legs_l_t3": -90, "boots_l_t1": -90, "boots_l_t2": -90, "ring_t1": 90, "ring_t3": 90}  # ARMOR_SPEC 의 「따로 돌린 것」
PAIRED = {"legs_h_t1", "legs_h_t2", "legs_h_t3", "boots_h_t1", "boots_h_t2", "boots_h_t3"}  # 원본이 이미 두 짝
ROLL = {"ring_t1": 42, "ring_t2": 22, "ring_t3": 62}  # 보석이 위로 오게
RES = int(os.environ.get("RES", "512"))

def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    s = bpy.context.scene
    s.render.engine = "CYCLES"; s.cycles.device = "CPU"; s.cycles.samples = int(os.environ.get("SPP", "24")); s.cycles.use_denoising = True
    s.render.resolution_x = s.render.resolution_y = RES; s.render.film_transparent = True
    s.render.image_settings.file_format = "PNG"; s.render.image_settings.color_mode = "RGBA"
    s.view_settings.view_transform = "Standard"
    w = bpy.data.worlds.new("w"); s.world = w; w.use_nodes = True
    bg = w.node_tree.nodes.get("Background") or w.node_tree.nodes.new("ShaderNodeBackground")
    bg.inputs[0].default_value = (.55, .6, .7, 1); bg.inputs[1].default_value = .55
    return s

def load(name, tier):
    bpy.ops.import_scene.gltf(filepath=os.path.join(SRC, "raw", name + ".glb"))
    ms = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    R = Matrix.Rotation(math.radians(-90 + FIX.get(name, 0)), 4, "Z")
    for o in ms:
        mw = R @ o.matrix_world
        o.parent = None; o.matrix_world = mw
        for sl in o.material_slots:
            m = sl.material
            if not m or not m.use_nodes: continue
            nt = m.node_tree
            for n in nt.nodes:
                if n.type == "BSDF_PRINCIPLED":
                    for k, v in (("Metallic", 0.0), ("Roughness", .55)):
                        for l in list(n.inputs[k].links): nt.links.remove(l)
                        n.inputs[k].default_value = v
                    if tier % 2 == 0:
                        ln = n.inputs["Base Color"].links
                        if ln and ln[0].from_node.type == "TEX_IMAGE":
                            base = name.rsplit("_t", 1)[0]
                            ln[0].from_node.image = bpy.data.images.load(os.path.join(SRC, "tiers", "%s_tier%d.png" % (base, tier)))
    bpy.context.view_layer.update()
    return ms

WEAR = float(os.environ.get("WEAR", "-1"))  # -1 = 옛 번들거리는 재질(12-23 사용자 「AI 티」로 버림) · 0 = 무광만 · 1 = 때·긁힘·모서리 닳음

def matte(ms, r):
    """무기 아이콘과 같은 결: 반사 없음 · 틈은 어둡게(AO) · 모서리 닳음 · 굵은 얼룩과 잔 결 · 긁힘"""
    seen = set()
    for o in ms:
        for sl in o.material_slots:
            m = sl.material
            if not m or m.name in seen or m.name.startswith("raw_"): continue  # raw_ = 유리·액체·불처럼 따로 짠 재질
            seen.add(m.name); nt = m.node_tree; N, L = nt.nodes, nt.links
            bs = next(n for n in N if n.type == "BSDF_PRINCIPLED"); src = bs.inputs["Base Color"].links[0].from_socket
            out = next(n for n in N if n.type == "OUTPUT_MATERIAL")
            geo = N.new("ShaderNodeNewGeometry"); mp = N.new("ShaderNodeVectorMath"); mp.operation = "SCALE"; mp.inputs["Scale"].default_value = 1 / r; L.new(geo.outputs["Position"], mp.inputs[0])
            def ramp(sock, stops):
                n = N.new("ShaderNodeValToRGB"); e = n.color_ramp.elements
                e[0].position, e[0].color = stops[0][0], (*[stops[0][1]] * 3, 1); e[1].position, e[1].color = stops[1][0], (*[stops[1][1]] * 3, 1)
                L.new(sock, n.inputs[0]); return n.outputs[0]
            def noise(sc, det, rough, stretch=None):
                n = N.new("ShaderNodeTexNoise"); n.inputs["Scale"].default_value = sc; n.inputs["Detail"].default_value = det; n.inputs["Roughness"].default_value = rough
                v = mp.outputs[0]
                if stretch:
                    q = N.new("ShaderNodeMapping"); q.inputs["Rotation"].default_value = (.5, .7, .4); q.inputs["Scale"].default_value = stretch; L.new(v, q.inputs[0]); v = q.outputs[0]
                L.new(v, n.inputs["Vector"]); return n.outputs[0]
            def mix(kind, a, b, f):
                n = N.new("ShaderNodeMix"); n.data_type = "RGBA"; n.blend_type = kind
                fi = [i for i in n.inputs if i.name == "Factor" and i.type == "VALUE"][0]; ai = [i for i in n.inputs if i.name == "A" and i.type == "RGBA"][0]; bi = [i for i in n.inputs if i.name == "B" and i.type == "RGBA"][0]
                if isinstance(f, (int, float)): fi.default_value = f
                else: L.new(f, fi)
                L.new(a, ai)
                if isinstance(b, tuple): bi.default_value = b
                else: L.new(b, bi)
                return [x for x in n.outputs if x.type == "RGBA"][0]
            c = src
            ao = N.new("ShaderNodeAmbientOcclusion"); ao.inputs["Distance"].default_value = r * .16; ao.samples = 5
            c = mix("MULTIPLY", c, ramp(ao.outputs["AO"], ((.2, .35), (.9, 1))), .7)
            if WEAR > 0:
                c = mix("MULTIPLY", c, ramp(noise(3.2, 6, .7), ((.36, .42), (.62, 1.0))), .75 * WEAR)      # 굵은 얼룩
                c = mix("OVERLAY", c, ramp(noise(26, 5, .75), ((.32, .18), (.68, .82))), .6 * WEAR)          # 잔 결
                c = mix("MULTIPLY", c, ramp(noise(7, 3, .6, (1, 14, 14)), ((.60, 1), (.66, .30))), .6 * WEAR)  # 어두운 긁힘
                pt = ramp(geo.outputs["Pointiness"], ((.515, 0), (.56, 1)))
                worn = N.new("ShaderNodeMath"); worn.operation = "MULTIPLY"; L.new(pt, worn.inputs[0]); L.new(ramp(noise(11, 4, .7), ((.42, .1), (.58, .75))), worn.inputs[1])
                hs = N.new("ShaderNodeHueSaturation"); hs.inputs["Saturation"].default_value = .55; hs.inputs["Value"].default_value = 1.9; L.new(src, hs.inputs["Color"])
                c = mix("MIX", c, hs.outputs[0], worn.outputs[0])                                             # 모서리 닳음
            df = N.new("ShaderNodeBsdfDiffuse"); df.inputs["Roughness"].default_value = 1; L.new(c, df.inputs["Color"])
            if WEAR > 0:
                b = N.new("ShaderNodeBump"); b.inputs["Strength"].default_value = .35 * WEAR; b.inputs["Distance"].default_value = r * .02
                L.new(noise(22, 6, .7), b.inputs["Height"]); L.new(b.outputs[0], df.inputs["Normal"])
            for l in list(out.inputs["Surface"].links): L.remove(l)
            L.new(df.outputs[0], out.inputs["Surface"])

def bounds(ms):
    p = [o.matrix_world @ v.co for o in ms for v in o.data.vertices]
    return Vector(map(min, zip(*p))), Vector(map(max, zip(*p))), p

def light(kind, loc, tgt, e, size, col):
    d = bpy.data.lights.new("l", "AREA"); d.energy = e; d.size = size; d.color = col
    o = bpy.data.objects.new("l", d); bpy.context.collection.objects.link(o); o.location = loc
    o.rotation_euler = (tgt - loc).to_track_quat("-Z", "Y").to_euler()

def shoot(spec):
    nm, _, op = spec.partition("@")
    op = op.split(",") if op else ["-35", "12"]
    yaw, pitch, pair = float(op[0]), float(op[1]), op[2] if len(op) > 2 else ""
    base, tier = nm.rsplit("_", 1); tier = int(tier)
    s = reset(); name = "%s_t%d" % (base, (tier + 1) // 2)
    ms = load(name, tier)
    lo, hi, _ = bounds(ms); w = hi - lo
    if name in ROLL:
        c0 = (lo + hi) / 2
        M = Matrix.Translation(c0) @ Matrix.Rotation(math.radians(ROLL[name]), 4, "Y") @ Matrix.Translation(-c0)
        for o in ms: o.matrix_world = M @ o.matrix_world
        bpy.context.view_layer.update(); lo, hi, _ = bounds(ms); w = hi - lo
    if pair == "one" and name in PAIRED:  # 한 짝만: 화면 왼쪽 것
        import bmesh
        mx = (lo.x + hi.x) / 2
        for o in ms:
            b = bmesh.new(); b.from_mesh(o.data)
            bmesh.ops.delete(b, geom=[v for v in b.verts if (o.matrix_world @ v.co).x > mx], context="VERTS")
            b.to_mesh(o.data); b.free()
    if pair == "pair" and name not in PAIRED:  # 두 짝: 거울로 하나 더, 조금 뒤·옆에
        for o in list(ms):
            c = o.copy(); c.data = o.data.copy(); bpy.context.collection.objects.link(c)
            c.matrix_world = Matrix.Translation(Vector((w.x * .98 + lo.x + hi.x, w.y * .30, 0))) @ Matrix.Scale(-1, 4, (1, 0, 0)) @ o.matrix_world
            ms.append(c)
        bpy.context.view_layer.update()
    lo, hi, pts = bounds(ms); c = (lo + hi) / 2; r = (hi - lo).length / 2
    y, p = math.radians(yaw), math.radians(pitch)
    d = Vector((math.sin(y) * math.cos(p), -math.cos(y) * math.cos(p), math.sin(p)))  # 앞 = -Y
    cam = bpy.data.objects.new("c", bpy.data.cameras.new("c")); bpy.context.collection.objects.link(cam); s.camera = cam
    cam.data.type = "ORTHO"; cam.location = c + d * r * 6; cam.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler()
    bpy.context.view_layer.update()
    im = cam.matrix_world.inverted(); q = [im @ v for v in pts]
    x0, x1, y0, y1 = min(v.x for v in q), max(v.x for v in q), min(v.y for v in q), max(v.y for v in q)
    cam.data.ortho_scale = max(x1 - x0, y1 - y0) * 1.04
    cam.location = cam.matrix_world @ Vector(((x0 + x1) / 2, (y0 + y1) / 2, 0))
    right = cam.matrix_world.to_3x3() @ Vector((1, 0, 0)); up = cam.matrix_world.to_3x3() @ Vector((0, 1, 0))
    if WEAR < 0:
        light("k", c + (d * 1.6 - right * 1.6 + up * 2.2) * r * 1.6, c, 210 * r * r, r * 1.6, (1, .95, .87))
        light("f", c + (d * 2 + right * 2.4) * r * 1.6, c, 45 * r * r, r * 3, (.75, .85, 1))
        light("r", c + (-d * 2 + right * 1.3 + up * 1.6) * r * 1.6, c, 260 * r * r, r, (.9, .95, 1))
    else:  # 무기 촬영(ViewportFrame)과 같은 고른 빛 + 왼쪽 위에서 하나. 뒤에서 비추는 테두리 빛 없음
        matte(ms, r)
        light("k", c + (d * 1.8 - right * 1.5 + up * 1.8) * r * 1.6, c, 170 * r * r, r * 1.2, (1, .97, .93))
        light("f", c + (d * 2 + right * 2) * r * 1.6, c, 75 * r * r, r * 3, (.92, .95, 1))
    s.render.filepath = os.path.join(OUT, spec.replace("@", "~").replace(",", "~") + ".png")
    bpy.ops.render.render(write_still=True)

if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    for sp in sys.argv[3:]:
        shoot(sp)
