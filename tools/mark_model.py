# 궁수 「표식 사격」 과녁 표식 모델(12-16 사용자 「표식 별로 — 차라리 블렌더에서 깔끔하게 뽑고 색칠해라」)
#   예전: 코드로 그린 고리·십자(밤티) → Higgsfield 그림(별로) → 이번: 블렌더 메시 과녁, 부품마다 색을 따로 칠함
#   부품(로블록스 MeshPart 이름 = 오브젝트 이름 뒤쪽):
#     mark_ring   바깥 굵은 고리(납작한 관)            → 진홍
#     mark_inner  안쪽 가는 고리                       → 밝은 분홍빛 빨강
#     mark_arrows 안쪽을 겨누는 화살촉 넷(상하좌우)     → 금빛
#     mark_core   가운데 둥근 점(납작한 공)              → 밝은 빨강
#   v2(12-16 사용자 「좀 더 쨍하게 — 너무 연함 · 바깥 대각선 눈금 넷 없애고 · 가운데 마름모는 동그라미로」)
#   좌표(블렌더): 과녁 면 = XZ 평면(정면 = −Y 쪽에서 봄), 가운데 원점, 바깥 고리 반지름 ≈ 0.9
#   → FBX(axis_forward −Z, up Y) 로 내보내면 로블록스에서 XY 평면(면이 ±Z 를 봄) — 그대로 CFrame.lookAt(머리 위, 카메라) 하면 카메라를 봄
#   v4(12-16 사용자 「검정 테두리 말고 은은하게 그라데이션으로 검정이 묻게」): build 뒤 블렌더에서 UV 를 넣어 ds_mark_v4.fbx 로 내보냄
#     띠(v): 고리 0.875 · 안쪽 고리 0.625 · 화살촉 0.375 · 점 0.125 / u: 고리 = |y|/(r·flat) (관 앞면 가운데 1, 안팎 가장자리 0)
#     화살촉 = 1 − (반지름 − 0.6)/0.42 × 0.8 (촉 끝 1 → 뒤 V 0.2) · 점 = (|y|/(0.17·0.45))^0.5 · 텍스처 assets/hunt_mark_grad.png
#   쓰기(블렌더): 이 파일 내용을 실행한 뒤 build(r"C:\Users\a0106\Documents\DungeonAssets\vfx\ds_mark_v1.fbx")
import bpy, bmesh, math, os

COLORS = {  # 블렌더 미리보기용(로블록스에서도 같은 값으로 칠함)
    # v3(12-16 사용자 「너무 진함(분홍빛) — 그냥 빨간 바탕에 화살표는 검정이나 초록(궁수 색)」) → 빨강 + 궁수 연두(VfxLayers.PAL.wind.main)
    "mark_ring": (205, 32, 32),
    "mark_inner": (225, 64, 56),
    "mark_arrows": (56, 214, 120),
    "mark_core": (215, 36, 36),
}


def _col():
    col = bpy.data.collections.get("DS_Mark")
    if col:
        for o in list(col.objects):
            bpy.data.objects.remove(o, do_unlink=True)
    else:
        col = bpy.data.collections.new("DS_Mark")
        bpy.context.scene.collection.children.link(col)
    return col


def _mat(name, rgb):
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    m.use_nodes = True
    c = (rgb[0] / 255, rgb[1] / 255, rgb[2] / 255, 1)
    bsdf = m.node_tree.nodes.get("Principled BSDF")
    if bsdf:
        bsdf.inputs["Base Color"].default_value = c
        for k in ("Emission Color", "Emission"):
            if k in bsdf.inputs:
                bsdf.inputs[k].default_value = c
        if "Emission Strength" in bsdf.inputs:
            bsdf.inputs["Emission Strength"].default_value = 0.0
    m.diffuse_color = c
    return m


def _obj(col, name, bm):
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    for p in me.polygons:
        p.use_smooth = True
    me.materials.append(_mat("M_" + name, COLORS[name]))
    o = bpy.data.objects.new(name, me)
    col.objects.link(o)
    return o


def _ring(bm, R, r, seg=64, tseg=10, flat=0.55):
    """XZ 평면의 둥근 고리(관 단면을 Y 로 납작하게)"""
    rings = []
    for i in range(seg):
        a = 2 * math.pi * i / seg
        cx, cz = R * math.cos(a), R * math.sin(a)
        ring = []
        for k in range(tseg):
            b = 2 * math.pi * k / tseg
            rr = R + r * math.cos(b)
            ring.append(bm.verts.new((rr * math.cos(a), r * math.sin(b) * flat, rr * math.sin(a))))
        rings.append(ring)
    for i in range(seg):
        r0, r1 = rings[i], rings[(i + 1) % seg]
        for k in range(tseg):
            bm.faces.new((r0[k], r0[(k + 1) % tseg], r1[(k + 1) % tseg], r1[k]))


def _prism(bm, outline, depth, bevel=0.02):
    """XZ 평면의 다각형 윤곽(시계 반대)을 Y 로 두께 depth 만큼 — 앞뒤 면 가장자리를 bevel 만큼 안으로 깎아 모서리가 부드럽게"""
    n = len(outline)
    cx = sum(p[0] for p in outline) / n
    cz = sum(p[1] for p in outline) / n

    def inset(p, d):
        dx, dz = p[0] - cx, p[1] - cz
        L = math.hypot(dx, dz) or 1
        return (p[0] - dx / L * d, p[1] - dz / L * d)

    h = depth / 2
    layers = [
        [inset(p, bevel) for p in outline], outline, outline, [inset(p, bevel) for p in outline],
    ]
    ys = [-h, -h + bevel, h - bevel, h]
    vs = [[bm.verts.new((p[0], y, p[1])) for p in L] for L, y in zip(layers, ys)]
    for j in range(3):
        for i in range(n):
            bm.faces.new((vs[j][i], vs[j][(i + 1) % n], vs[j + 1][(i + 1) % n], vs[j + 1][i]))
    bm.faces.new(vs[0][::-1])
    bm.faces.new(vs[3])


def _rot(pts, ang):
    c, s = math.cos(ang), math.sin(ang)
    return [(x * c - z * s, x * s + z * c) for x, z in pts]


def build(fbx_path=None):
    col = _col()
    objs = []
    bm = bmesh.new()
    _ring(bm, 0.9, 0.075)
    objs.append(_obj(col, "mark_ring", bm))
    bm = bmesh.new()
    _ring(bm, 0.56, 0.024, tseg=6, flat=0.8)
    objs.append(_obj(col, "mark_inner", bm))
    # 화살촉 넷: 바깥 고리에서 안쪽을 겨눔(뒤가 V 자로 파인 화살촉)
    bm = bmesh.new()
    chev = [(0, 0.6), (0.19, 1.02), (0, 0.88), (-0.19, 1.02)]
    for q in range(4):
        _prism(bm, _rot(chev, q * math.pi / 2)[::-1], 0.13, 0.018)
    objs.append(_obj(col, "mark_arrows", bm))
    # 가운데 둥근 점: 앞뒤(Y)로 납작한 공
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=32, v_segments=16, radius=0.17)
    for v in bm.verts:
        v.co.y *= 0.45
    objs.append(_obj(col, "mark_core", bm))
    if fbx_path:
        os.makedirs(os.path.dirname(fbx_path), exist_ok=True)
        for x in bpy.context.scene.objects:
            x.select_set(False)
        for o in objs:
            o.select_set(True)
        bpy.context.view_layer.objects.active = objs[0]
        bpy.ops.export_scene.fbx(filepath=fbx_path, use_selection=True, object_types={"MESH"}, mesh_smooth_type="FACE", bake_space_transform=True, axis_forward="-Z", axis_up="Y")
    return objs
