# 표창 모델(12-16 사용자 「표창 지금 이 모양이다? 블렌더로 화살 만든 것처럼 만들어」) — 블렌더에서 메시를 만들어 FBX 로 내보낸다
#   쓰기(블렌더): 이 파일 내용을 실행한 뒤 build(r"C:\Users\a0106\Documents\DungeonAssets\vfx\ds_shuriken_v1.fbx")
#   모양: 네 갈래 표창(사방 표창). 날은 안으로 휜 곡선(가운데가 잘록), 단면은 마름모(가운데 등줄기 → 날 끝으로 얇아짐), 가운데 구멍
#   치수(블렌더 단위): 끝까지 반지름 0.5 · 골 반지름 0.2 · 구멍 반지름 0.07 · 두께 0.1(가운데) — XY 평면, Z = 두께
import bpy, bmesh, math, os

R_TIP, R_VAL, R_HOLE, T = 0.5, 0.2, 0.07, 0.05
N = 7  # 날 한쪽 곡선 점 수


def _col():
    col = bpy.data.collections.get("DS_Shuriken")
    if col:
        for o in list(col.objects):
            bpy.data.objects.remove(o, do_unlink=True)
    else:
        col = bpy.data.collections.new("DS_Shuriken")
        bpy.context.scene.collection.children.link(col)
    return col


def _pol(r, a, z=0.0):
    return (r * math.cos(a), r * math.sin(a), z)


def star(col):
    V, F = [], []

    def add(p):
        V.append(p)
        return len(V) - 1

    # 구멍 고리(위·아래): 날 축 방향(4) + 골 방향(4) = 8 각
    ring = {}
    for s in (1, -1):
        for k in range(8):
            ring[(s, k)] = add(_pol(R_HOLE, math.radians(45 * k), s * T))
    # 골(가장자리, z=0)
    valley = [add(_pol(R_VAL, math.radians(45 + 90 * b))) for b in range(4)]
    for b in range(4):
        th = math.radians(90 * b)
        # 날 가장자리 곡선: 왼쪽(th-45 쪽 골 → 끝) · 오른쪽(th+45 골 → 끝). 끝점은 공유
        tip = add(_pol(R_TIP, th))
        left, right, ridge = [], {}, {}
        lv, rv = valley[(b - 1) % 4], valley[b]
        Ls, Rs = [lv], [rv]
        for k in range(1, N):
            t = k / N
            r0 = R_VAL * math.cos(math.radians(45))
            r = r0 + (R_TIP - r0) * t
            # 날 폭은 축에서 떨어진 거리로: 골에서 R_VAL*sin45 → 끝 0, 살짝 안으로 휨(1.25제곱)
            wd = R_VAL * math.sin(math.radians(45)) * (1 - t) ** 1.25
            c, s_ = math.cos(th), math.sin(th)
            Ls.append(add((r * c + wd * s_, r * s_ - wd * c, 0)))
            Rs.append(add((r * c - wd * s_, r * s_ + wd * c, 0)))
        Ls.append(tip)
        Rs.append(tip)
        # 등줄기(위·아래): 골 반지름에서 끝까지, 끝으로 갈수록 얇아짐
        Q = {}
        for s in (1, -1):
            q = []
            for k in range(N):
                t = k / N
                r0 = R_VAL * math.cos(math.radians(45))
                r = r0 + (R_TIP - r0) * t
                q.append(add(_pol(r, th, s * T * (1 - t) ** 0.8)))
            q.append(tip)
            Q[s] = q
        ra = 2 * b  # 축 방향 고리
        rl, rr = (2 * b - 1) % 8, (2 * b + 1) % 8  # 골 방향 고리
        for s in (1, -1):
            q = Q[s]
            for edge, rv_k in ((Ls, rl), (Rs, rr)):
                # 고리 → 골/등줄기 시작
                quad = [ring[(s, rv_k)], ring[(s, ra)], q[0], edge[0]]
                F.append(quad)
                for k in range(N):
                    if k == N - 1:
                        F.append([edge[k], q[k], edge[k + 1]])
                    else:
                        F.append([edge[k], q[k], q[k + 1], edge[k + 1]])
    # 구멍 벽
    for k in range(8):
        F.append([ring[(1, k)], ring[(1, (k + 1) % 8)], ring[(-1, (k + 1) % 8)], ring[(-1, k)]])
    me = bpy.data.meshes.new("shuriken")
    me.from_pydata(V, [], F)
    me.update()
    o = bpy.data.objects.new("shuriken", me)
    col.objects.link(o)
    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-6)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me)
    bm.free()
    return o


def build(fbx_path=None):
    col = _col()
    o = star(col)
    if fbx_path:
        os.makedirs(os.path.dirname(fbx_path), exist_ok=True)
        for x in bpy.context.scene.objects:
            x.select_set(False)
        o.select_set(True)
        bpy.context.view_layer.objects.active = o
        bpy.ops.export_scene.fbx(filepath=fbx_path, use_selection=True, object_types={"MESH"}, mesh_smooth_type="FACE", bake_space_transform=True, axis_forward="-Z", axis_up="Y")
    return o
