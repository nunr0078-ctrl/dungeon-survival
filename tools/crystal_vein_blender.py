# tools/crystal_vein.py 가 낸 json 을 블렌더에서 물건으로 만들고 미리보기·FBX 를 냄 (전역 J=json 경로, OUT=폴더, 있으면 SHOT=그림 경로)
import json, math, os
import bpy

NAME = "CrystalVeins"
sc = bpy.data.scenes.get(NAME) or bpy.data.scenes.new(NAME)
for o in list(sc.objects): bpy.data.objects.remove(o, do_unlink=True)
bpy.context.window.scene = sc


def mat(name, emit, rough, base=1.0):
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name); m.use_nodes = True; t = m.node_tree; t.nodes.clear()
    out = t.nodes.new("ShaderNodeOutputMaterial"); b = t.nodes.new("ShaderNodeBsdfPrincipled"); v = t.nodes.new("ShaderNodeVertexColor"); v.layer_name = "Col"
    mx = t.nodes.new("ShaderNodeMix"); mx.data_type = "RGBA"; mx.blend_type = "MULTIPLY"; mx.inputs[0].default_value = 1; mx.inputs[7].default_value = base if isinstance(base, tuple) else (base, base, base, 1)
    t.links.new(v.outputs[0], mx.inputs[6]); t.links.new(mx.outputs[2], b.inputs["Base Color"]); b.inputs["Roughness"].default_value = rough
    if emit: t.links.new(mx.outputs[2], b.inputs["Emission Color"]); b.inputs["Emission Strength"].default_value = emit
    t.links.new(b.outputs[0], out.inputs[0]); return m


MATS = {"Rock": mat("VeinRock", 0, 0.9, (0.30, 0.25, 0.27, 1)), "Core": mat("VeinCore", 1.6, 0.4), "Shard": mat("VeinShard", 0.9, 0.25)}
objs = {}
for k, s in enumerate(json.load(open(J))):
    for part in ("Rock", "Core", "Shard"):
        d = s[part]; me = bpy.data.meshes.new(f"{s['name']}_{part}"); me.from_pydata(d["v"], [], d["f"])
        col = me.color_attributes.new("Col", "BYTE_COLOR", "CORNER")
        for p in me.polygons:
            for li in p.loop_indices:
                r, g, b = d["c"][me.loops[li].vertex_index]; col.data[li].color_srgb = (r, g, b, 1)
        o = bpy.data.objects.new(me.name, me); sc.collection.objects.link(o); me.materials.append(MATS[part])
        o.location = (0, 0, 0); objs.setdefault(s["name"], []).append(o)
bpy.context.view_layer.update()
for k, (n, os_) in enumerate(objs.items()):
    for o in os_: o.location = ((k % 2) * 44 - 22, -(k // 2) * 34, 0)
if OUT:
    bpy.ops.object.select_all(action="DESELECT")
    for o in sc.objects: o.select_set(o.type == "MESH")
    bpy.context.view_layer.objects.active = next(iter(sc.objects))
    bpy.ops.export_scene.fbx(filepath=os.path.join(OUT, "crystal_veins.fbx"), use_selection=True, object_types={"MESH"}, mesh_smooth_type="FACE", bake_space_transform=True, axis_forward="-Z", axis_up="Y", colors_type="SRGB")
if SHOT:
    cam = bpy.data.objects.new("c", bpy.data.cameras.new("c")); sc.collection.objects.link(cam); sc.camera = cam
    cam.data.type = "ORTHO"; cam.data.ortho_scale = 100; cam.location = (0, -34 + 30, -60); 
    from mathutils import Vector
    cam.rotation_euler = (Vector((0, -34, 0)) - cam.location).to_track_quat("-Z", "Y").to_euler()
    for loc, e in (((-60, 40, -50), 4), ((50, -90, -30), 1.6)):
        l = bpy.data.objects.new("l", bpy.data.lights.new("l", "SUN")); l.data.energy = e * 0.55; l.location = loc; l.rotation_euler = (Vector((0, -34, 0)) - Vector(loc)).to_track_quat("-Z", "Y").to_euler(); sc.collection.objects.link(l)
    w = sc.world or bpy.data.worlds.new("w"); sc.world = w; w.use_nodes = True
    for n in w.node_tree.nodes:
        if n.type == "BACKGROUND": n.inputs[0].default_value = (0.10, 0.10, 0.12, 1); n.inputs[1].default_value = 0.8
    sc.render.engine = "BLENDER_EEVEE" if "BLENDER_EEVEE" in [e.identifier for e in bpy.types.RenderSettings.bl_rna.properties["engine"].enum_items] else "BLENDER_EEVEE_NEXT"
    sc.render.resolution_x, sc.render.resolution_y = 1500, 1500; sc.render.filepath = SHOT; sc.render.image_settings.file_format = "PNG"; sc.view_settings.view_transform = "Standard"
    bpy.ops.render.render(write_still=True, scene=sc.name)
print({n: [len(o.data.polygons) for o in v] for n, v in objs.items()})
