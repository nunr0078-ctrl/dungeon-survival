# 사냥매 모델(12-16) — 궁수 스킬 「사냥매」(A_Hawk). 예전엔 서버의 갈색 판(2.4×0.25×0.9)이 날아다녔다
#   블렌더에서 몸통·왼날개·오른날개 3조각 메시를 만들어 FBX 로 내보낸다. 로블록스에서 날개를 어깨 축으로 돌려 날갯짓(클라이언트)
#   쓰기(블렌더): 이 파일 내용을 실행한 뒤 build(r"C:\Users\a0106\Documents\DungeonAssets\vfx\ds_hawk_v1.fbx")
#   좌표(블렌더): +Y = 앞(머리) · +Z = 위 · +X = 오른쪽. 날개 원점 = 어깨(몸통 옆), 몸통 원점 = 가슴 가운데
import bpy, bmesh, math, os


def _col():
    col = bpy.data.collections.get("DS_Hawk")
    if col:
        for o in list(col.objects):
            bpy.data.objects.remove(o, do_unlink=True)
    else:
        col = bpy.data.collections.new("DS_Hawk")
        bpy.context.scene.collection.children.link(col)
    return col


def _obj(col, name, V, F, loc=(0, 0, 0)):
    me = bpy.data.meshes.new(name)
    me.from_pydata(V, [], F)
    me.update()
    o = bpy.data.objects.new(name, me)
    o.location = loc
    col.objects.link(o)
    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me)
    bm.free()
    return o


def body(col):
    # 단면(앞뒤 y, 가로 반지름 rx, 세로 반지름 rz, 높이 z) — 꼬리 쪽에서 머리 쪽으로
    secs = [(-0.75, 0.07, 0.05, 0.02), (-0.5, 0.17, 0.15, 0.0), (-0.15, 0.25, 0.24, 0.0), (0.2, 0.24, 0.23, 0.03),
            (0.45, 0.16, 0.16, 0.1), (0.58, 0.15, 0.15, 0.16), (0.72, 0.14, 0.13, 0.17), (0.84, 0.09, 0.08, 0.15)]
    N = 10
    V, F = [], []
    for (y, rx, rz, z) in secs:
        for k in range(N):
            a = 2 * math.pi * k / N
            # 아래쪽(가슴)은 둥글게, 위(등)는 조금 납작하게
            zz = math.sin(a) * rz * (0.85 if math.sin(a) > 0 else 1.0)
            V.append((math.cos(a) * rx, y, z + zz))
    for i in range(len(secs) - 1):
        for k in range(N):
            a, b = i * N + k, i * N + (k + 1) % N
            F.append((a, b, b + N, a + N))
    tail0 = len(V)
    V.append((0, -0.82, 0.02))
    for k in range(N):
        F.append((tail0, (k + 1) % N, k))
    # 부리: 머리 끝에서 앞·아래로 휜 뿔
    tip = len(V)
    V.append((0, 1.02, 0.05))
    last = (len(secs) - 1) * N
    for k in range(N):
        F.append((last + k, last + (k + 1) % N, tip))
    # 꼬리 깃(부채꼴 판, 두께 0.03)
    t = len(V)
    fan = [(-0.09, -0.7), (-0.28, -1.25), (-0.12, -1.32), (0.0, -1.3), (0.12, -1.32), (0.28, -1.25), (0.09, -0.7)]
    for s in (0.015, -0.015):
        for (x, y) in fan:
            V.append((x, y, 0.03 + s))
    n = len(fan)
    F.append(tuple(t + i for i in range(n)))
    F.append(tuple(t + n + i for i in reversed(range(n))))
    for i in range(n):
        j = (i + 1) % n
        F.append((t + i, t + n + i, t + n + j, t + j))
    return _obj(col, "hawk_body", V, F)


def wing(col, side):
    # 날개 윤곽(x = 바깥, y = 앞뒤): 앞날개 끝으로 길게, 뒤쪽은 깃 끝 톱니 — 원점 = 어깨
    out = [(0.0, 0.2), (0.45, 0.3), (0.95, 0.26), (1.45, 0.12), (1.75, -0.02), (1.62, -0.12), (1.5, -0.08), (1.38, -0.22),
           (1.24, -0.16), (1.1, -0.3), (0.95, -0.24), (0.8, -0.36), (0.62, -0.3), (0.4, -0.36), (0.0, -0.28)]
    V, F = [], []
    for s in (0.022, -0.022):
        for (x, y) in out:
            z = 0.1 * (x / 1.75) ** 1.5 + s * (1 - 0.6 * x / 1.75)  # 끝으로 살짝 들리고 얇아짐
            V.append((x * side, y, z))
    n = len(out)
    top = tuple(range(n))
    bot = tuple(n + i for i in reversed(range(n)))
    F.append(top if side > 0 else top[::-1])
    F.append(bot if side > 0 else bot[::-1])
    for i in range(n):
        j = (i + 1) % n
        F.append((i, n + i, n + j, j))
    name = "hawk_wing_r" if side > 0 else "hawk_wing_l"
    return _obj(col, name, V, F, loc=(0.2 * side, 0.08, 0.12))


def build(fbx_path=None):
    col = _col()
    objs = [body(col), wing(col, 1), wing(col, -1)]
    if fbx_path:
        os.makedirs(os.path.dirname(fbx_path), exist_ok=True)
        for x in bpy.context.scene.objects:
            x.select_set(False)
        for o in objs:
            o.select_set(True)
        bpy.context.view_layer.objects.active = objs[0]
        bpy.ops.export_scene.fbx(filepath=fbx_path, use_selection=True, object_types={"MESH"}, mesh_smooth_type="FACE", bake_space_transform=True, axis_forward="-Z", axis_up="Y")
    return objs
