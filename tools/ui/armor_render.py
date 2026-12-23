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
    light("k", c + (d * 1.6 - right * 1.6 + up * 2.2) * r * 1.6, c, 210 * r * r, r * 1.6, (1, .95, .87))
    light("f", c + (d * 2 + right * 2.4) * r * 1.6, c, 45 * r * r, r * 3, (.75, .85, 1))
    light("r", c + (-d * 2 + right * 1.3 + up * 1.6) * r * 1.6, c, 260 * r * r, r, (.9, .95, 1))
    s.render.filepath = os.path.join(OUT, spec.replace("@", "~").replace(",", "~") + ".png")
    bpy.ops.render.render(write_still=True)

if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    for sp in sys.argv[3:]:
        shoot(sp)
