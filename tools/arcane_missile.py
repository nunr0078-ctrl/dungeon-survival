# 마법사 마력탄 모양(12-16 사용자 「기본공격 그냥 동그라미 딸랑 하나는 뭐야 — 퀄리티 높여, 정성을 들이라고」)
#   예전: 둥근 공 두 겹 + 꼬리 한 줄 → 이번: 블렌더 메시 「비전 수정 창」
#     crystal  깎인 수정 창(앞이 길고 뾰족, 뒤가 짧은 육각 쌍뿔) — 겉(유리처럼 비침)
#     core     같은 모양을 0.55배로 줄인 속 심지(빛남) — 겉 수정 안에서 비쳐 보임
#     helix    수정 뒤로 감겨 흐르는 리본 두 가닥(뒤로 갈수록 넓게 풀리고 가늘어짐) — 날아가며 돌아서 나선
#     rune     수정 허리를 두르는 얇은 고리(룬 띠 자리, 큰 탄에서만 켬)
#   좌표(블렌더): 앞(코끝) = −Y, 위 = +Z → FBX(axis_forward −Z, up Y) 로 내보내면 로블록스 −Z(= CFrame.lookAt 의 앞)
#   쓰기(블렌더): 이 파일 내용을 실행한 뒤 build(r"C:\Users\a0106\Documents\DungeonAssets\vfx\ds_missile_v1.fbx")
import bpy, bmesh, math, os

SIDES = 6


def _col():
    col = bpy.data.collections.get("DS_Missile")
    if col:
        for o in list(col.objects):
            bpy.data.objects.remove(o, do_unlink=True)
    else:
        col = bpy.data.collections.new("DS_Missile")
        bpy.context.scene.collection.children.link(col)
    return col


def _obj(col, name, bm, smooth=False):
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    for p in me.polygons:
        p.use_smooth = smooth
    o = bpy.data.objects.new(name, me)
    col.objects.link(o)
    return o


def _lance(bm, k=1.0, twist=0.0):
    """육각 쌍뿔 수정: 코끝(−Y 1.15) · 앞 허리(−Y 0.12, 반지름 0.21) · 뒤 허리(+Y 0.22, 0.17) · 꼬리 끝(+Y 0.62)"""
    tip = bm.verts.new((0, -1.15 * k, 0))
    tail = bm.verts.new((0, 0.62 * k, 0))
    r1, r2 = [], []
    for i in range(SIDES):
        a = 2 * math.pi * i / SIDES + twist
        r1.append(bm.verts.new((0.21 * k * math.cos(a), -0.12 * k, 0.21 * k * math.sin(a))))
        a2 = a + math.pi / SIDES * 0.35  # 뒤 허리는 살짝 비틀어 면이 엇갈리게(깎인 보석 느낌)
        r2.append(bm.verts.new((0.17 * k * math.cos(a2), 0.22 * k, 0.17 * k * math.sin(a2))))
    for i in range(SIDES):
        j = (i + 1) % SIDES
        bm.faces.new((tip, r1[j], r1[i]))
        bm.faces.new((r1[i], r1[j], r2[j], r2[i]))
        bm.faces.new((tail, r2[i], r2[j]))


def _helix(bm, phase):
    """뒤로 감겨 흐르는 리본 한 가닥: y −0.35 → 1.6, 1.3 바퀴, 반지름 0.3 → 0.46, 너비 0.09 → 0.01"""
    n = 48
    prev = None
    for i in range(n + 1):
        t = i / n
        y = -0.35 + 1.95 * t
        a = phase + t * 2 * math.pi * 1.3
        r = 0.3 + 0.16 * t
        w = 0.09 * (1 - t) + 0.01
        th = 0.012
        c = (r * math.cos(a), y, r * math.sin(a))
        # 리본 넓은 면이 축을 향함(옆에서 보면 띠, 앞에서 보면 선) — 반지름 방향으로 두께, 진행(Y) 방향으로 너비
        rd = (math.cos(a), 0, math.sin(a))
        quad = [
            bm.verts.new((c[0] - rd[0] * th, y - w, c[2] - rd[2] * th)),
            bm.verts.new((c[0] + rd[0] * th, y - w, c[2] + rd[2] * th)),
            bm.verts.new((c[0] + rd[0] * th, y + w, c[2] + rd[2] * th)),
            bm.verts.new((c[0] - rd[0] * th, y + w, c[2] - rd[2] * th)),
        ]
        if prev:
            for k in range(4):
                bm.faces.new((prev[k], prev[(k + 1) % 4], quad[(k + 1) % 4], quad[k]))
        else:
            bm.faces.new(quad[::-1])
        prev = quad
    bm.faces.new(prev)


def _ring(bm, R=0.36, r=0.022, seg=40, tseg=6):
    rings = []
    for i in range(seg):
        a = 2 * math.pi * i / seg
        ring = []
        for k in range(tseg):
            b = 2 * math.pi * k / tseg
            rr = R + r * math.cos(b)
            ring.append(bm.verts.new((rr * math.cos(a), r * math.sin(b) - 0.05, rr * math.sin(a))))
        rings.append(ring)
    for i in range(seg):
        r0, r1 = rings[i], rings[(i + 1) % seg]
        for k in range(tseg):
            bm.faces.new((r0[k], r0[(k + 1) % tseg], r1[(k + 1) % tseg], r1[k]))


def build(fbx_path=None):
    col = _col()
    objs = []
    bm = bmesh.new()
    _lance(bm, 1.0)
    objs.append(_obj(col, "missile_crystal", bm))
    bm = bmesh.new()
    _lance(bm, 0.55, twist=math.pi / SIDES)
    objs.append(_obj(col, "missile_core", bm))
    bm = bmesh.new()
    _helix(bm, 0.0)
    _helix(bm, math.pi)
    objs.append(_obj(col, "missile_helix", bm, smooth=True))
    bm = bmesh.new()
    _ring(bm)
    objs.append(_obj(col, "missile_rune", bm, smooth=True))
    if fbx_path:
        os.makedirs(os.path.dirname(fbx_path), exist_ok=True)
        for x in bpy.context.scene.objects:
            x.select_set(False)
        for o in objs:
            o.select_set(True)
        bpy.context.view_layer.objects.active = objs[0]
        bpy.ops.export_scene.fbx(filepath=fbx_path, use_selection=True, object_types={"MESH"}, mesh_smooth_type="FACE", bake_space_transform=True, axis_forward="-Z", axis_up="Y")
    return objs
