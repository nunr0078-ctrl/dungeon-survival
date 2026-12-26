# 그림 여러 장을 한 번에 올리는 꾀: 네모 판마다 그림 한 장을 붙여 FBX 하나로 묶음 → 모델로 올려 꽂으면 부품마다 TextureID 가 그 그림의 번호(12-26). 투명한 그림은 따로 올릴 것
#   python3 tools/pics_fbx.py <출력.fbx> <그림.png …>      꽂은 뒤: 부품 이름 = 그림 파일 이름. disc:<그림> 이면 네모 대신 둥근 판(지름 2)에 그림을 통째로 펴 바름
import sys, os, math
import bpy
bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene; OUT, FS = sys.argv[1], sys.argv[2:]
for i, f in enumerate(FS):
    disc = f.startswith("disc:"); f = f[5:] if disc else f
    n = os.path.splitext(os.path.basename(f))[0]; x, y = i % 8 * 3, i // 8 * 3; me = bpy.data.meshes.new(n); ring = [(math.cos(k / 64 * 2 * math.pi), math.sin(k / 64 * 2 * math.pi)) for k in range(64)]; me.from_pydata([(x + 1 + a, y + 1 + b, 0) for a, b in ring] + [(x + 1, y + 1, .002)] if disc else [(x, y, 0), (x + 2, y, 0), (x + 2, y + 2, .01 * (i + 1)), (x, y + 2, 0)], [], [(k, (k + 1) % 64, 64) for k in range(64)] if disc else [(0, 1, 2), (0, 2, 3)]); me.uv_layers.new(name="UV").data.foreach_set("uv", [c for k in range(64) for q in (ring[k], ring[(k + 1) % 64], (0, 0)) for c in (.5 + q[0] / 2, .5 + q[1] / 2)] if disc else [0, 0, 1, 0, 1, 1, 0, 0, 1, 1, 0, 1]); m = bpy.data.materials.new(n); m.use_nodes = True; nt = m.node_tree; t = nt.nodes.new("ShaderNodeTexImage"); t.image = bpy.data.images.load(f); nt.links.new(t.outputs[0], nt.nodes["Principled BSDF"].inputs["Base Color"]); me.materials.append(m); o = bpy.data.objects.new(n, me); sc.collection.objects.link(o)
[o.select_set(True) for o in sc.objects]; bpy.ops.export_scene.fbx(filepath=OUT, use_selection=True, object_types={"MESH"}, path_mode="COPY", embed_textures=True, bake_space_transform=True, axis_forward="-Z", axis_up="Y"); print(OUT, len(FS), "%.1fMB" % (os.path.getsize(OUT) / 1e6))
