# 장비 모형을 진짜 조각으로 쪼개기 (12-24 강화 파괴·보호권 연출) — 블렌더에서 실행
#   재료: DungeonAssets\weapons\final\weapons_all.fbx · armor\final\{fit6_gloves,fit6_boots,fit5_legs,fit5_armor,fit4_helm,armor_ring}.fbx 를 장면 하나에 불러온 뒤
#         fracture(물건, "sword_t2", 조각 수, 씨앗) → 세트마다 8칸씩 띄워 놓고 FBX 로 내보냄(결과: DungeonAssets\props\gearbits_{a,b,c,d}.fbx · gear_bits.blend)
#   방법: 겉면에서 씨앗 점을 뽑아 보로노이로 자름. 잘린 면이 자로 자른 듯 곧지 않게 조각 하나를 잔 칸 네 개로 만들어 붙임(가장자리가 들쭉날쭉).
#         잘린 면은 메우고, 그 UV 는 붙어 있던 겉면 값 → 장비 그림을 그대로 씌워도 속이 자연스러움
#   로블록스: 모델 에셋 73607562971602 · 139904118561096 · 116236204184877 · 104558161282807 → ReplicatedStorage.GearBits.<세트>.<번호>
#         세트 속성 Full = 원래 크기, 조각 속성 Off = 가운데에서의 자리(회전은 원래 모형과 같음). 글러브·장화·각반은 상자 모양이 같아 한 벌을 같이 씀(gloves_a·gloves_H·boots_a·boots_S·legs_a)
#   조각 수: 검 10 단검 8 철퇴 9 창 11 활 10 지팡이 11 방패 11 투구 9 흉갑 12 반지 8 장갑 6+4 장화 4+5 각반 7
import random

import bmesh
import bpy
from mathutils import Vector


def _best(pts, k, rng, cand=24):
    out = [rng.choice(pts)]
    while len(out) < k:
        b, bd = None, -1
        for _ in range(cand):
            p = rng.choice(pts)
            d = min((p - q).length for q in out)
            if d > bd:
                b, bd = p, d
        out.append(b)
    return out


def fracture(src, key, K, seed, out, micro=4):
    rng = random.Random(seed)
    base = bmesh.new()
    base.from_mesh(src.data)
    base.transform(src.matrix_world)
    bmesh.ops.remove_doubles(base, verts=base.verts, dist=1e-5)
    lo = Vector([min(v.co[i] for v in base.verts) for i in range(3)])
    hi = Vector([max(v.co[i] for v in base.verts) for i in range(3)])
    bmesh.ops.translate(base, verts=base.verts, vec=-(lo + hi) / 2)
    base.faces.layers.int.new("cap")
    pts = [f.calc_center_median() for f in base.faces]
    if len(pts) < 200:  # 상자(면이 적음): 면 위 임의 점
        pts = []
        for f in base.faces:
            vs = [v.co for v in f.verts]
            for _ in range(20):
                a, b = rng.random(), rng.random()
                if a + b > 1:
                    a, b = 1 - a, 1 - b
                pts.append(vs[0] + (vs[1] - vs[0]) * a + (vs[2] - vs[0]) * b)
    J = max(hi - lo) * 0.02
    main = _best(pts, K, rng)
    mic = [p + Vector([rng.uniform(-J, J) for _ in range(3)]) for p in _best(pts, K * micro, rng, 10)]
    own = [min(range(K), key=lambda m: (main[m] - p).length * rng.uniform(0.93, 1.07)) for p in mic]
    groups = {}
    for i, si in enumerate(mic):
        bm = base.copy()
        cl, uvl = bm.faces.layers.int["cap"], bm.loops.layers.uv.active
        for j in sorted((j for j in range(len(mic)) if j != i), key=lambda j: (mic[j] - si).length):
            if not bm.verts or (mic[j] - si).length / 2 > max((v.co - si).length for v in bm.verts):
                break
            r = bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=(mic[j] + si) / 2, plane_no=mic[j] - si, clear_outer=True, dist=1e-6)
            ce = [e for e in r["geom_cut"] if isinstance(e, bmesh.types.BMEdge) and e.is_valid and len(e.link_faces) == 1]
            for q in bmesh.ops.holes_fill(bm, edges=ce, sides=0)["faces"] if ce else []:
                q[cl] = j + 1
        if not bm.faces:
            bm.free()
            continue
        for q in bm.faces:
            if q[cl]:
                for l in q.loops:
                    for o in l.vert.link_loops:
                        if not o.face[cl]:
                            l[uvl].uv = o[uvl].uv
                            break
        bmesh.ops.delete(bm, geom=[q for q in bm.faces if q[cl] and own[q[cl] - 1] == own[i]], context="FACES")
        groups.setdefault(own[i], []).append(bm)
    made = []
    for g, (_, lst) in enumerate(sorted(groups.items())):
        acc = bmesh.new()
        for bm in lst:
            tmp = bpy.data.meshes.new("t")
            bm.to_mesh(tmp)
            acc.from_mesh(tmp)
            bpy.data.meshes.remove(tmp)
            bm.free()
        bmesh.ops.remove_doubles(acc, verts=acc.verts, dist=2e-5)
        bmesh.ops.triangulate(acc, faces=acc.faces)
        cl = acc.faces.layers.int["cap"]
        for f in acc.faces:
            f.smooth = not f[cl]
        for e in acc.edges:
            if len(e.link_faces) == 2 and (e.calc_face_angle(0) > 0.7 or bool(e.link_faces[0][cl]) != bool(e.link_faces[1][cl])):
                e.smooth = False
        me = bpy.data.meshes.new(f"{key}__{g + 1}")
        acc.to_mesh(me)
        acc.free()
        o = bpy.data.objects.new(me.name, me)
        out.objects.link(o)
        made.append(o)
    base.free()
    return made


# 12-24 오후: 모루에는 몸에 맞춘 네모 통 대신 「맞추기 전 원본」(armor\final\armor_{gloves,legs,boots}.fbx)을 올림 → 그 조각도 따로
#   raw(src, i): 원본과 같은 축으로 쪼개 세트마다 3칸씩 띄움. 이름 = gloves_h_t1_R__1 …  (모델 에셋 번호는 VFX_GUIDE 코드 지도)
def raw(src, i, out, K=7):
    import math

    from mathutils import Euler, Matrix

    keep = src.matrix_world.copy()
    src.matrix_world = Matrix.Scale(0.01, 4)  # 돌림은 빼고 크기만 → 조각의 축이 원본과 같아짐
    made = fracture(src, src.name, K, 100 + i, out)
    src.matrix_world = keep
    for o in made:
        o.rotation_euler = Euler((math.pi / 2, 0, 0))
        o.location = ((i % 6) * 3, (i // 6) * 3, 0)
        o.data.materials.clear()
        for f in o.data.polygons:
            f.material_index = 0
    return made
