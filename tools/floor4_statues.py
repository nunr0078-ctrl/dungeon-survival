# 4층 석상 덤: 트리포로 뽑은 석상(floor4_tripo.fbx)을 잘라 「무너진 석상」, 면을 줄여 관중석에 백 개 넘게 앉힐 「가벼운 관중」을 만듦(크레딧 0)
#   python3 tools/floor4_statues.py <floor4_tripo.fbx> <출력.fbx> [미리보기.png]
import sys, os, math, json
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)) + "/paint"); import bpy, bmesh, numpy as np
from mathutils import Matrix, Vector
SRC, OUT = sys.argv[1], sys.argv[2]; bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.fbx(filepath=SRC); sc = bpy.context.scene; O = {}
for o in list(sc.objects):
    if o.type != "MESH": bpy.data.objects.remove(o, do_unlink=True); continue
    o.data.transform(o.matrix_world); o.matrix_world = Matrix(); o.parent = None; O[o.name.split("__")[0].split(".")[0]] = o
print({k: [round(x, 2) for x in o.dimensions] for k, o in O.items()})


def copy(n, name): c = O[n].copy(); c.data = c.data.copy(); c.name = c.data.name = name + "__Body"; sc.collection.objects.link(c); O[name] = c; return c
def cut(bm, co, no, keep=1):  # 평면으로 자르고 단면을 막음(단면은 돌빛 한 점의 그림을 씀)
    g = bm.verts[:] + bm.edges[:] + bm.faces[:]; r = bmesh.ops.bisect_plane(bm, geom=g, plane_co=co, plane_no=no, clear_inner=keep > 0, clear_outer=keep < 0); ed = [e for e in r["geom_cut"] if isinstance(e, bmesh.types.BMEdge)]; uv = bm.loops.layers.uv.active
    f = bmesh.ops.holes_fill(bm, edges=ed, sides=0)["faces"]
    for q in f:
        k = q.edges[0].link_faces; s = next((l[uv].uv.copy() for x in k if x not in f for l in x.loops), Vector((.5, .5)))
        for l in q.loops: l[uv].uv = s + Vector((l.vert.co.x % 1 * .004, l.vert.co.y % 1 * .004))
    bmesh.ops.recalc_face_normals(bm, faces=f)


# 무너진 석상: 두 동강이 나 한쪽 다리를 잃고 드러누움. 서 있는 석상 = 앞 -Y, 키 20
g = O["StatueGuard"]; v = np.array([x.co[:] for x in g.data.vertices]); print("lo", v.min(0), "hi", v.max(0)); up = copy("StatueGuard", "StatueFallen"); bm = bmesh.new(); bm.from_mesh(up.data); cut(bm, Vector((0, 0, 5.3)), Vector((.12, .1, 1)).normalized(), 1); bm.to_mesh(up.data); bm.free()
lo = copy("StatueGuard", "legs"); bm = bmesh.new(); bm.from_mesh(lo.data); cut(bm, Vector((0, 0, 4.7)), Vector((-.2, .15, 1)).normalized(), -1); bm.to_mesh(lo.data); bm.free()
up.data.transform(Matrix.Translation((0, 0, -5.3))); up.data.transform(Matrix.Rotation(math.radians(-83), 4, "X")); up.data.transform(Matrix.Rotation(math.radians(9), 4, "Y")); w = np.array([x.co[:] for x in up.data.vertices]); up.data.transform(Matrix.Translation((0, 0, -w[:, 2].min() - .7)))
bpy.ops.object.select_all(action="DESELECT"); lo.data.transform(Matrix.Translation((.6, -3.4, -.15))); [x.select_set(True) for x in (up, lo)]; bpy.context.view_layer.objects.active = up; bpy.ops.object.join(); O.pop("legs"); w = np.array([x.co[:] for x in up.data.vertices]); c = (w.min(0) + w.max(0)) / 2; up.data.transform(Matrix.Translation((-c[0], -c[1], 0)))
for n, t in (("StatueSit", 760), ("StatueStand", 760)):  # 멀리서 보는 관중
    o = copy(n, n + "L"); md = o.modifiers.new("d", "DECIMATE"); md.ratio = t / len(o.data.polygons); bpy.context.view_layer.objects.active = o; bpy.ops.object.select_all(action="DESELECT"); o.select_set(True); bpy.ops.object.modifier_apply(modifier="d")
info = {k: dict(size=[round(x, 3) for x in o.dimensions], tris=sum(len(p.vertices) - 2 for p in o.data.polygons), c=[round(float(x), 3) for x in (np.array([q.co[:] for q in o.data.vertices]).min(0) + np.array([q.co[:] for q in o.data.vertices]).max(0)) / 2]) for k, o in O.items()}; json.dump(info, open(OUT.replace(".fbx", ".json"), "w")); print(info)
for k, o in O.items(): o.name = o.data.name = k + "__Body"; [setattr(p, "use_smooth", True) for p in o.data.polygons]
bpy.ops.object.select_all(action="SELECT"); bpy.ops.export_scene.fbx(filepath=OUT, use_selection=True, object_types={"MESH"}, path_mode="COPY", embed_textures=True, mesh_smooth_type="EDGE", bake_space_transform=True, axis_forward="-Z", axis_up="Y"); print(OUT, "%.1fMB" % (os.path.getsize(OUT) / 1e6))
if len(sys.argv) > 3:
    import paintbake; paintbake.board({k: [o] for k, o in O.items()}, sys.argv[3], 5, 380)
