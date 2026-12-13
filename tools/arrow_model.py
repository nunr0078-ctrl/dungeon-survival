# 진짜 화살 모델(12-14) — 블렌더에서 촉·깃 메시를 만들어 FBX 로 내보낸다. 화살대·오늬는 로블록스 Part(원기둥)
#   쓰기(블렌더): exec(open(r"...\tools\arrow_model.py", encoding="utf-8").read()); build(r"C:\Users\a0106\Documents\DungeonAssets\vfx\ds_arrow_v1.fbx")
#   올린 것: 모델 에셋 111950704284682 (arrow_head · arrow_fletch, FBX 단위 cm → 로블록스에서 MeshSize/100)
#   로블록스 조립(ReplicatedStorage.VFX.Arrow): 원점 Root = 가운데, −Z = 촉, 길이 2.4
#     Shaft 원기둥 1.94×0.085 (꼬리에서 0~1.94) · Nock 0.07×0.11 (꼬리 끝) · Head(쇠, 목이 1.94, 메시 가운데 = 목 + 0.17)
#     Fletch(꼬리에서 0.08~0.58, 메시 가운데 = 시작 + 0.25, 깃 하나가 +X 로 길어서 X 를 +0.0423 옮겨야 축에 맞음) · 표시점 Head(0,0,−1.2) · Tail(0,0,1.2)
#     메시는 로블록스에서 +Y 가 앞 → CFrame.Angles(−90°,0,0) 으로 −Z 를 보게
import bpy, bmesh, math, os


def _col():
    col = bpy.data.collections.get("DS_Arrow")
    if col:
        for o in list(col.objects):
            bpy.data.objects.remove(o, do_unlink=True)
    else:
        col = bpy.data.collections.new("DS_Arrow")
        bpy.context.scene.collection.children.link(col)
    return col


def _mk(col, name, verts, faces):
    me = bpy.data.meshes.new(name)
    me.from_pydata(verts, [], faces)
    me.update()
    o = bpy.data.objects.new(name, me)
    col.objects.link(o)
    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me)
    bm.free()
    return o


def head(col):
    # 촉: 길쭉한 마름모 단면(날 두 장 + 등줄기) + 미늘 + 소켓 — 원점 = 목(z=0), +Z = 끝
    L, W, T, NECK, BARB = 0.46, 0.13, 0.055, 0.035, 0.13
    v = [(0, 0, L)]
    v += [(W, 0, BARB), (0, T, BARB + 0.02), (-W, 0, BARB), (0, -T, BARB + 0.02)]
    v += [(W * 0.55, 0, 0.02), (0, T * 0.8, 0.06), (-W * 0.55, 0, 0.02), (0, -T * 0.8, 0.06)]
    v += [(NECK, 0, -0.02), (0, NECK, -0.02), (-NECK, 0, -0.02), (0, -NECK, -0.02)]
    v += [(NECK, 0, -0.12), (0, NECK, -0.12), (-NECK, 0, -0.12), (0, -NECK, -0.12)]
    f = []
    for i in range(4):
        a, b = 1 + i, 1 + (i + 1) % 4
        f.append((0, a, b))
        f.append((a, 5 + i, 5 + (i + 1) % 4, b))
        f.append((5 + i, 9 + i, 9 + (i + 1) % 4, 5 + (i + 1) % 4))
        f.append((9 + i, 13 + i, 13 + (i + 1) % 4, 9 + (i + 1) % 4))
    f.append((16, 15, 14, 13))
    return _mk(col, "arrow_head", v, f)


def fletch(col):
    # 깃 3장: 축(+Z) 0~0.5, 뒤가 높고(0.16) 앞으로 낮아지는(0.03) 곡선, 두께 0.012
    def vane(angle):
        N, th = 6, 0.012
        pts = [(0.5 * k / N, 0.03 + 0.13 * (1 - k / N) ** 0.7) for k in range(N + 1)]
        verts, faces = [], []
        for side in (-th, th):
            for (z, h) in pts:
                verts.append((side, 0.03, z))
                verts.append((side, 0.03 + h, z))
        n = len(pts)

        def idx(s, k, outer):
            return s * 2 * n + k * 2 + (1 if outer else 0)

        for k in range(n - 1):
            for s in (0, 1):
                q = (idx(s, k, 0), idx(s, k + 1, 0), idx(s, k + 1, 1), idx(s, k, 1))
                faces.append(q if s == 1 else q[::-1])
            faces.append((idx(0, k, 1), idx(0, k + 1, 1), idx(1, k + 1, 1), idx(1, k, 1)))
            faces.append((idx(1, k, 0), idx(1, k + 1, 0), idx(0, k + 1, 0), idx(0, k, 0)))
        faces.append((idx(0, 0, 0), idx(0, 0, 1), idx(1, 0, 1), idx(1, 0, 0)))
        faces.append((idx(1, n - 1, 0), idx(1, n - 1, 1), idx(0, n - 1, 1), idx(0, n - 1, 0)))
        c, s_ = math.cos(angle), math.sin(angle)
        return [(x * c - y * s_, x * s_ + y * c, z) for (x, y, z) in verts], faces

    V, F = [], []
    for i in range(3):
        vv, ff = vane(math.radians(90 + 120 * i))
        off = len(V)
        V += vv
        F += [tuple(off + j for j in q) for q in ff]
    return _mk(col, "arrow_fletch", V, F)


def build(fbx_path=None):
    col = _col()
    h, f = head(col), fletch(col)
    if fbx_path:
        os.makedirs(os.path.dirname(fbx_path), exist_ok=True)
        for o in bpy.context.scene.objects:
            o.select_set(False)
        for o in (h, f):
            o.select_set(True)
        bpy.context.view_layer.objects.active = h
        bpy.ops.export_scene.fbx(filepath=fbx_path, use_selection=True, object_types={"MESH"}, mesh_smooth_type="FACE", bake_space_transform=True, axis_forward="-Z", axis_up="Y")
    return h, f
