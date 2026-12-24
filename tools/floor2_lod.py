# 멀리 있는 나무용 가벼운 모형(12-25, 폰 성능): 큰 나무는 한 그루에 삼각형 3천~6천이라 숲 전체를 그대로 그리면 백만이 넘음
#   python3 tools/floor2_lod.py <소품 FBX 가 있는 폴더> <출력 폴더>      → floor2_lod.fbx (이름 = 모형__부품)
#   스튜디오: 모델로 올려 ReplicatedStorage.DungeonLod 에 「모형.부품」 이름의 MeshPart 로 넣음 → client/FarCull 이 멀리서 ApplyMesh 로 바꿔 끼움(크기·재질·색은 원래 부품 것 그대로)
import bpy, sys, os
from mathutils import Vector
SRC, OUT = sys.argv[1], sys.argv[2]
PICK = [ # 파일, 부품, 줄이는 비율
    ("floor2_trees", "OldTree__Wood", .2), ("floor2_trees", "OldTree__Canopy", .42), ("floor2_trees", "BarkTree__Wood", .15), ("floor2_trees", "BarkTree__Canopy", .4),
    ("floor2_props", "OldTreeB__Wood", .24), ("floor2_props", "OldTreeB__Canopy", .42), ("floor2_props", "DeadTree__Wood", .3), ("floor2_tripo_b", "OldTreeT__Body", .2)]
bpy.ops.wm.read_factory_settings(use_empty=True); keep = []
for f in dict.fromkeys(p[0] for p in PICK):
    had = set(bpy.data.objects); bpy.ops.import_scene.fbx(filepath=os.path.join(SRC, f + ".fbx")); want = {p[1]: p[2] for p in PICK if p[0] == f}
    for o in set(bpy.data.objects) - had:
        if o.name not in want: bpy.data.objects.remove(o); continue
        bpy.ops.object.select_all(action="DESELECT"); o.select_set(True); bpy.context.view_layer.objects.active = o; bpy.ops.object.transform_apply(location=True, rotation=True, scale=True) # 원래 뽑을 때와 같은 축이 되게(안 하면 누워서 들어감)
        bb = lambda: [(min(v.co[i] for v in o.data.vertices), max(v.co[i] for v in o.data.vertices)) for i in range(3)]
        a = bb(); m = o.modifiers.new("d", "DECIMATE"); m.ratio = want[o.name]; bpy.context.view_layer.objects.active = o; n0 = len(o.data.polygons); bpy.ops.object.modifier_apply(modifier="d"); b = bb()
        for v in o.data.vertices: # 둘레 상자를 원래와 똑같이(같은 크기로 끼웠을 때 자리가 안 밀리게)
            for i in range(3): v.co[i] = a[i][0] + (v.co[i] - b[i][0]) / max(1e-6, b[i][1] - b[i][0]) * (a[i][1] - a[i][0])
        o.data.materials.clear(); print(o.name, n0, "->", len(o.data.polygons)); keep.append(o)
bpy.ops.object.select_all(action="DESELECT")
for o in keep: o.select_set(True)
bpy.ops.export_scene.fbx(filepath=os.path.join(OUT, "floor2_lod.fbx"), use_selection=True, object_types={"MESH"}, mesh_smooth_type="FACE", bake_space_transform=True, axis_forward="-Z", axis_up="Y", colors_type="SRGB")
if len(sys.argv) > 3: # 모아보기: 위 원래(없음) · 아래 가벼운 것
    import math
    sc = bpy.context.scene; x = 0
    for o in keep: o.location = Vector((x, 0, 0)); x += 40
    cam = bpy.data.objects.new("c", bpy.data.cameras.new("c")); sc.collection.objects.link(cam); cam.data.type = "ORTHO"; cam.data.ortho_scale = x; cam.location = (x / 2 - 20, -200, 12); cam.rotation_euler = (math.radians(90), 0, 0); sc.camera = cam
    s = bpy.data.objects.new("s", bpy.data.lights.new("s", "SUN")); s.data.energy = 3; s.rotation_euler = (.8, .3, .4); sc.collection.objects.link(s); w = bpy.data.worlds.new("w"); sc.world = w; w.color = (.4, .4, .4)
    sc.render.engine = "BLENDER_WORKBENCH"; sc.display.shading.color_type = "VERTEX"; sc.render.resolution_x, sc.render.resolution_y = 1800, 420; sc.render.filepath = sys.argv[3]; bpy.ops.render.render(write_still=True)
