# 육각 격자 구(12-18 — 마법 보호막·중력장 돔 등 「막」이 판 그림·민 공 하나로 장난감처럼 보이던 것)
#   orb_hex: 반지름 1 구 위의 육각(+오각 12) 칸 선(세모 관) — 지오데식 구(세분 2)의 쌍대(골드버그 다면체)
#   쓰기(블렌더): 이 파일 내용을 실행 → build(r"C:\Users\a0106\Documents\DungeonAssets\vfx\ds_orb_v1.fbx")
import math

import bmesh
import bpy
from mathutils import Vector


def _col():
    col = bpy.data.collections.get("DS_Orb")
    if col:
        for o in list(col.objects):
            bpy.data.objects.remove(o, do_unlink=True)
    else:
        col = bpy.data.collections.new("DS_Orb")
        bpy.context.scene.collection.children.link(col)
    return col


def tube(verts, faces, pts, rad, sides=3):
    n0 = len(verts)
    for i, p in enumerate(pts):
        a = pts[max(i - 1, 0)]
        b = pts[min(i + 1, len(pts) - 1)]
        t = (b - a).normalized()
        nrm = p.normalized()
        side = t.cross(nrm).normalized()
        up = side.cross(t).normalized()
        for k in range(sides):
            ang = 2 * math.pi * k / sides
            verts.append(p + (side * math.cos(ang) + up * math.sin(ang)) * rad)
    for i in range(len(pts) - 1):
        for k in range(sides):
            a = n0 + i * sides + k
            b = n0 + i * sides + (k + 1) % sides
            c = n0 + (i + 1) * sides + (k + 1) % sides
            d = n0 + (i + 1) * sides + k
            faces.append((a, b, c, d))


def build(fbx_path=None, subdiv=2, rad=0.012):
    col = _col()
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=subdiv, radius=1.0)
    bm.faces.ensure_lookup_table()
    cen = {f.index: f.calc_center_median().normalized() for f in bm.faces}
    verts, faces = [], []
    for e in bm.edges:
        lf = e.link_faces
        if len(lf) != 2:
            continue
        a, b = cen[lf[0].index], cen[lf[1].index]
        pts = [(a.lerp(b, t / 3)).normalized() * 1.005 for t in range(4)]
        tube(verts, faces, pts, rad)
    bm.free()
    me = bpy.data.meshes.new("orb_hex")
    me.from_pydata([tuple(p) for p in verts], [], faces)
    me.validate()
    ob = bpy.data.objects.new("orb_hex", me)
    col.objects.link(ob)
    if fbx_path:
        bpy.ops.object.select_all(action="DESELECT")
        ob.select_set(True)
        bpy.context.view_layer.objects.active = ob
        bpy.ops.export_scene.fbx(filepath=fbx_path, use_selection=True, object_types={"MESH"}, mesh_smooth_type="FACE", bake_space_transform=True, axis_forward="-Z", axis_up="Y")
    print(ob.name, len(me.vertices), len(me.polygons), tuple(round(x, 3) for x in ob.dimensions))
    return ob
