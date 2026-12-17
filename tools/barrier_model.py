# 에너지 막 3D 모델(12-18 사용자 「방패 막기처럼 단면적으로 장난감마냥 띡 나오는 효과는 별로」)
#   예전: 육각 무늬 그림 한 장(판) → 스티커처럼 납작. 이번: 앞으로 볼록한 구면 덮개 + 그 위를 덮은 육각 결 선(관) + 테두리 고리
#   부품(로블록스 MeshPart 이름):
#     barrier_cap  매끈한 구면 덮개(안·밖 양면)   → 게임에서 ForceField 재질(일렁이는 결)
#     barrier_hex  덮개 위 육각 칸 선(세모 관)     → 네온(칸마다 빛나는 선), 안쪽 한 벌 더(진하게·조금 작게)
#     barrier_rim  테두리 고리(관)                  → 네온 흰빛
#   좌표(블렌더): 꼭짓점(가장 앞) = 원점, 덮개는 −Y(앞)로 볼록, 가장자리는 +Y(몸 쪽)로 휨
#   → FBX(axis_forward −Z, up Y) 로 내보내면 로블록스에서 앞 = LookVector. 부품 가운데(경계 상자)는 꼭짓점에서 깊이/2 만큼 뒤
#   쓰기(블렌더): 이 파일을 실행한 뒤 build(r"C:\Users\a0106\Documents\DungeonAssets\vfx\ds_barrier_v1.fbx")
import math

import bmesh
import bpy
from mathutils import Vector

R = 4.0  # 구 반지름
TMAX = math.radians(52)  # 덮개 반각
HEX = 0.52  # 육각 칸 크기(꼭짓점 거리)
C = Vector((0, R, 0))


def _col():
    col = bpy.data.collections.get("DS_Barrier")
    if col:
        for o in list(col.objects):
            bpy.data.objects.remove(o, do_unlink=True)
    else:
        col = bpy.data.collections.new("DS_Barrier")
        bpy.context.scene.collection.children.link(col)
    return col


def sph(theta, phi, rr=R):
    d = Vector((math.sin(theta) * math.cos(phi), -math.cos(theta), math.sin(theta) * math.sin(phi)))
    return C + d * rr


def proj(u, v, lift=0.0):
    r2 = math.hypot(u, v)
    return sph(r2 / R, math.atan2(v, u), R + lift)


def mesh(col, name, verts, faces):
    me = bpy.data.meshes.new(name)
    me.from_pydata([tuple(p) for p in verts], [], faces)
    me.validate()
    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-6)
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new(name, me)
    col.objects.link(ob)
    return ob


def tube(verts, faces, pts, rad, sides=3):
    # pts 를 따라 sides 각 관(세모 관이면 앞뒤 어느 쪽에서 봐도 보임)
    n0 = len(verts)
    for i, p in enumerate(pts):
        a = pts[max(i - 1, 0)]
        b = pts[min(i + 1, len(pts) - 1)]
        t = (b - a).normalized()
        nrm = (p - C).normalized()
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


def build_cap(col):
    verts, faces = [], []
    rings, segs = 14, 56
    verts.append(sph(0, 0))
    for i in range(1, rings + 1):
        th = TMAX * i / rings
        for j in range(segs):
            verts.append(sph(th, 2 * math.pi * j / segs))
    for j in range(segs):
        faces.append((0, 1 + j, 1 + (j + 1) % segs))
    for i in range(rings - 1):
        b0 = 1 + i * segs
        b1 = 1 + (i + 1) * segs
        for j in range(segs):
            faces.append((b0 + j, b1 + j, b1 + (j + 1) % segs, b0 + (j + 1) % segs))
    # 뒷면(안쪽에서도 보이게): 같은 점을 살짝 안으로 밀고 면을 뒤집어 한 벌 더
    n = len(verts)
    for p in list(verts):
        verts.append(C + (p - C).normalized() * (R - 0.01))
    for f in list(faces):
        faces.append(tuple(n + i for i in reversed(f)))
    return mesh(col, "barrier_cap", verts, faces)


def build_hex(col):
    verts, faces = [], []
    s = HEX
    w = math.sqrt(3) * s
    lim = R * TMAX * 0.97
    seen = set()
    rng_q = int(lim / (1.5 * s)) + 2
    for q in range(-rng_q, rng_q + 1):
        for r in range(-rng_q * 2, rng_q * 2 + 1):
            cx = 1.5 * s * q
            cz = w * (r + 0.5 * (q & 1))
            corners = [(cx + s * math.cos(math.radians(60 * k)), cz + s * math.sin(math.radians(60 * k))) for k in range(6)]
            for k in range(6):
                a, b = corners[k], corners[(k + 1) % 6]
                key = tuple(sorted([(round(a[0], 3), round(a[1], 3)), (round(b[0], 3), round(b[1], 3))]))
                if key in seen:
                    continue
                seen.add(key)
                if math.hypot(*a) > lim or math.hypot(*b) > lim:
                    continue
                pts = [proj(a[0] + (b[0] - a[0]) * t / 4, a[1] + (b[1] - a[1]) * t / 4, 0.03) for t in range(5)]
                tube(verts, faces, pts, 0.028)
    return mesh(col, "barrier_hex", verts, faces)


def build_rim(col):
    verts, faces = [], []
    pts = [sph(TMAX, 2 * math.pi * j / 72, R + 0.02) for j in range(73)]
    tube(verts, faces, pts, 0.06, sides=6)
    return mesh(col, "barrier_rim", verts, faces)


def build(fbx_path=None):
    col = _col()
    obs = [build_cap(col), build_hex(col), build_rim(col)]
    if fbx_path:
        bpy.ops.object.select_all(action="DESELECT")
        for o in obs:
            o.select_set(True)
        bpy.context.view_layer.objects.active = obs[0]
        bpy.ops.export_scene.fbx(filepath=fbx_path, use_selection=True, object_types={"MESH"}, mesh_smooth_type="FACE", bake_space_transform=True, axis_forward="-Z", axis_up="Y")
    for o in obs:
        print(o.name, len(o.data.vertices), len(o.data.polygons), tuple(round(x, 3) for x in o.dimensions))
    return obs
