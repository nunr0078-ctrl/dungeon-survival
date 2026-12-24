# 1층 소품 가운데 트리포로 뽑은 것(assets/floor1/tripo_tasks.json) 다듬기: 앞면 맞추기 · 크기 · 면 줄이기 → 그림 붙은 FBX 하나 + 크기표
# python3 tools/cave_tripo.py <glb 폴더(meshopt 푼 것)> <출력 폴더> [미리보기.png]
import json, math, os, sys
import bpy, bmesh
import numpy as np
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

SRC, OUT = sys.argv[1], sys.argv[2]; SHOT = sys.argv[3] if len(sys.argv) > 3 else None
# 이름: (파일, 기준 축, 스터드, 남길 면, 앞면 돌리기(도), 바닥에 묻는 깊이)
T = {
    "Monument": ("memo13", "z", 13.6, 6500, -90, .1), "Loot": ("loot35", "x", 6.2, 7000, -90, 0), "LeanTo": ("lean36", "z", 8.6, 7500, -90, .15), "FurBed": ("bed38", "x", 8.5, 5000, -90, .12), "RustArmor": ("armor40", "x", 6.4, 6500, -90, .05),
    "BonePile": ("bones41", "x", 8.4, 7500, -90, .15), "Gnome": ("gnome43", "z", 6.6, 4200, -90, .1), "GnomeTrio": ("gnomes44", "z", 7.4, 5600, -90, .1), "TornPack": ("pack56", "x", 5.4, 6500, -90, .1), "HelmetGrave": ("grave59", "x", 7.6, 5800, -90, .15),
}
STONE = {"Monument": (1.25, .6), "Gnome": (1.2, .4), "GnomeTrio": (1.25, .05)}  # 그림 대신 꼭짓점 색 + 게임의 현무암 질감(다른 돌과 같은 결): (밝기, 바위색 섞기)
ROCK = np.array((168, 152, 141)) / 255
DROP = {"GiantSoldier": .06}  # 이 비율보다 작은 덩어리를 지울 모형
SAT = {"LeanSkeleton": .5, "HeadlessRider": .3, "HeadlessKnight": .3, "Hearse": .6, "MudBones": .6, "GiantSoldier": .45, "SleepGolem": .55, "HandCart": .7, "TrashHeap": .65}  # 그림이 누렇거나 풀빛으로 떠서 채도를 낮출 것(잿빛 돌 · 낡은 나무)


def paint(o, stone):  # 그늘(가까운 면에 가려진 만큼)·모서리 밝기를 꼭짓점 색으로. 그림이 있으면 그림에 곱해짐
    me = o.data; T = BVHTree.FromPolygons([v.co for v in me.vertices], [p.vertices for p in me.polygons]); size = max(o.dimensions); reach = size * .3; n = len(me.vertices)
    dirs = [Vector((math.cos(i * 2.4) * math.sqrt(1 - z * z), math.sin(i * 2.4) * math.sqrt(1 - z * z), z)) for i, z in ((i, 1 - (i + .5) / 24) for i in range(24))]
    cu = np.zeros(n); ct = np.zeros(n); vn = [v.normal.copy() for v in me.vertices]
    for e in me.edges:
        i, j = e.vertices; q = me.vertices[i].co - me.vertices[j].co; L = q.length or 1; cu[i] += vn[i].dot(q) / L; cu[j] -= vn[j].dot(q) / L; ct[i] += 1; ct[j] += 1
    k = np.zeros(n)
    for v in me.vertices:
        rot = Vector((0, 0, 1)).rotation_difference(v.normal); hit = 0; c = v.co + v.normal * size * .004
        for d in dirs:
            r = rot @ d; h = T.ray_cast(c, r, reach)
            if h[0]: hit += 1 - h[3] / reach
            elif r.z < 0 and c.z / -r.z < reach: hit += (1 - max(0, c.z) / -r.z / reach) * .7
        k[v.index] = (1 - .82 * min(1, hit / 24 * 1.6)) * (1 + max(-.35, min(.3, 1.1 * cu[v.index] / max(1, ct[v.index])))) * (1 + .08 * v.normal.z)
    col = me.color_attributes.new("Col", "BYTE_COLOR", "CORNER"); me.color_attributes.active_color = col
    if stone:
        img = next(nd.image for nd in me.materials[0].node_tree.nodes if nd.type == "TEX_IMAGE"); W, H = img.size; px = np.array(img.pixels[:]).reshape(H, W, 4)[:, :, :3]; uv = me.uv_layers[0].data
    for l in me.loops:
        c = np.ones(3) * k[l.vertex_index]
        if stone:
            u, v = uv[l.index].uv; x, y = int(u * W) % W, int(v * H) % H; t = px[max(0, y - 2):y + 3, max(0, x - 2):x + 3].reshape(-1, 3).mean(0); c = (np.minimum(1, t * stone[0]) * (1 - stone[1]) + ROCK * stone[1]) * k[l.vertex_index]
        col.data[l.index].color_srgb = (*np.clip(c, 0, 1), 1)


def punch(img, sat=1.0):  # 그림 대비·채도 살리기
    a = np.array(img.pixels[:]).reshape(-1, 4); g = a[:, :3].mean(1, keepdims=True); c = g + (a[:, :3] - g) * 1.25 * sat; m = c.mean(); a[:, :3] = np.clip((c - m) * 1.3 + m * 1.02, 0, 1); img.pixels = a.reshape(-1); img.pack()


bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene; res = {}; objs = []
for name, (f, ax, size, faces, turn, sink) in T.items():
    b = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=os.path.join(SRC, f + ".glb")); new = [o for o in bpy.data.objects if o not in b]; o = next(o for o in new if o.type == "MESH")
    me = o.data; me.transform(Matrix.Rotation(math.radians(turn), 4, "Z") @ o.matrix_world); o.parent = None; o.matrix_world = Matrix(); [bpy.data.objects.remove(x) for x in new if x != o]
    bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=2e-4); bm.to_mesh(me); bm.free()  # 그림 이음매에서 갈라진 점을 붙여야 줄일 때 금이 안 벌어짐
    if name in DROP:  # 트리포가 그림 없이 따로 떼어 놓은 덩어리(회색 덩어리) 지우기: 가운데 자리(0~1)로 고른다
        bm = bmesh.new(); bm.from_mesh(me); lo_ = [min(v.co[i] for v in bm.verts) for i in range(3)]; sp_ = [max(v.co[i] for v in bm.verts) - lo_[i] for i in range(3)]; left = set(bm.verts); kill = []
        while left:
            st = [left.pop()]; isl = []
            while st:
                v = st.pop(); isl.append(v)
                for e in v.link_edges:
                    w = e.other_vert(v)
                    if w in left: left.discard(w); st.append(w)
            if len(isl) < DROP[name] * (len(bm.verts)): kill.append(isl)
        kill = [k_ for k_ in kill if len(k_) > 30]; print(name, "떨어진 덩어리", [(len(k_), [round((sum(v.co[i] for v in k_) / len(k_) - lo_[i]) / sp_[i], 2) for i in range(3)]) for k_ in kill]); [bmesh.ops.delete(bm, geom=k_, context="VERTS") for k_ in kill]; bm.to_mesh(me); bm.free()
    if "custom_normal" in me.attributes: me.attributes.remove(me.attributes["custom_normal"])
    bpy.context.view_layer.objects.active = o; m = o.modifiers.new("d", "DECIMATE"); m.ratio = faces / len(me.polygons); o.select_set(True); bpy.ops.object.modifier_apply(modifier="d"); me = o.data
    lo = Vector([min(v.co[i] for v in me.vertices) for i in range(3)]); hi = Vector([max(v.co[i] for v in me.vertices) for i in range(3)]); k = size / (hi - lo)["xyz".index(ax)]; c = (lo + hi) / 2
    me.transform(Matrix.Translation((0, 0, -sink)) @ Matrix.Scale(k, 4) @ Matrix.Translation((-c.x, -c.y, -lo.z)))
    for p in me.polygons: p.use_smooth = True
    me.set_sharp_from_angle(angle=math.radians(50)); me.name = o.name = name + "__Body"
    for i, mt in enumerate(me.materials):
        mt.name = "T_" + name
        for n in mt.node_tree.nodes:
            if n.type == "TEX_IMAGE": n.image.name = "T_" + name
    bpy.context.view_layer.update(); paint(o, STONE.get(name))
    if name in STONE: me.materials.clear()
    else: [punch(n.image, SAT.get(name, 1.0)) for n in me.materials[0].node_tree.nodes if n.type == "TEX_IMAGE"]
    d = (hi - lo) * k; res[name] = [round(x, 4) for x in (d.x, d.z, d.y)] + [0, round(d.z / 2 - sink, 4), 0, len(me.polygons)]; objs.append(o); o.select_set(False)
os.makedirs(OUT, exist_ok=True); json.dump(res, open(os.path.join(OUT, "cave_tripo.json"), "w")); print(json.dumps(res))
for o in objs: o.select_set(True)
bpy.context.view_layer.objects.active = objs[0]
bpy.ops.export_scene.fbx(filepath=os.path.join(OUT, "cave_tripo.fbx"), use_selection=True, object_types={"MESH"}, path_mode="COPY", embed_textures=True, mesh_smooth_type="FACE", bake_space_transform=True, axis_forward="-Z", axis_up="Y", colors_type="SRGB")
if SHOT:
    for o in objs:  # 미리보기용 재질: 꼭짓점 색 × 그림
        me = o.data; m = bpy.data.materials.new("P"); m.use_nodes = True; t = m.node_tree; b = t.nodes["Principled BSDF"]; v = t.nodes.new("ShaderNodeVertexColor"); v.layer_name = "Col"; b.inputs["Roughness"].default_value = .9; tex = next((n.image for n in me.materials[0].node_tree.nodes if n.type == "TEX_IMAGE"), None) if me.materials else None
        if tex: x = t.nodes.new("ShaderNodeTexImage"); x.image = tex; mx = t.nodes.new("ShaderNodeMix"); mx.data_type = "RGBA"; mx.blend_type = "MULTIPLY"; mx.inputs[0].default_value = 1; t.links.new(v.outputs[0], mx.inputs[6]); t.links.new(x.outputs[0], mx.inputs[7]); t.links.new(mx.outputs[2], b.inputs["Base Color"])
        else: t.links.new(v.outputs[0], b.inputs["Base Color"])
        me.materials.clear(); me.materials.append(m)
    for k, o in enumerate(objs): q = 1.75 / max(o.dimensions); o.scale = (q,) * 3; o.location = ((k % 5) * 2, 0, -(k // 5) * 2 - o.dimensions.z * q / o.scale.x * .0 - res[o.name.split("__")[0]][1] * q / 2)
    cam = bpy.data.objects.new("c", bpy.data.cameras.new("c")); sc.collection.objects.link(cam); sc.camera = cam; cam.data.type = "ORTHO"; cam.data.ortho_scale = 10.2; d = Vector((-.25, -1, .3)).normalized(); cam.location = Vector((4, 0, -1)) + d * 30; cam.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler()
    for r, e in (((.7, .3, .3), 4), ((-.9, -.4, -1), 1.2)): l = bpy.data.objects.new("l", bpy.data.lights.new("l", "SUN")); l.data.energy = e; l.rotation_euler = r; sc.collection.objects.link(l)
    w = bpy.data.worlds.new("w"); sc.world = w; w.use_nodes = True; w.node_tree.nodes["Background"].inputs[0].default_value = (.45, .45, .48, 1)
    sc.render.engine = "CYCLES"; sc.cycles.samples = 12; sc.cycles.use_denoising = False; sc.cycles.max_bounces = 2; sc.render.resolution_x = 2000; sc.render.resolution_y = 830; sc.view_settings.view_transform = "Standard"; sc.render.filepath = SHOT; bpy.ops.render.render(write_still=True)
