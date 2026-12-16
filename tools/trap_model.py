# 사냥꾼 덫(곰덫) 모델(12-16 사용자 「덫이 좀 별로 — 퀄리티 있게」) — 예전엔 서버가 부품 20여 개로 원판·톱니를 짜 맞춤
#   블렌더에서 바닥 판 · 턱 둘(반원 고리 + 안쪽 톱니) · 용수철 둘 · 발판 · 사슬 고리를 메시로 만들어 FBX 로 내보낸다
#   로블록스: 바닥(Base) 은 고정, 턱 둘(JawA·JawB)은 「경첩 축(양쪽 끝을 잇는 선)」을 중심으로 서버가 닫는다(열림 = 바깥으로 눕힘)
#   좌표(블렌더): Z 위 · 덫 가운데 원점 · 경첩 축 = X 축(양 끝 x = ±R). 턱 A 는 +Y 쪽 반원, 턱 B 는 −Y 쪽 반원(열린 채 바닥에 누운 모양)
#   쓰기(블렌더): 이 파일 내용을 실행한 뒤 build(r"C:\Users\a0106\Documents\DungeonAssets\vfx\ds_trap_v1.fbx")
import bpy, bmesh, math, os

R = 1.0       # 턱 반지름(경첩 축 끝까지)
TUBE = 0.06   # 턱 쇠의 굵기(반지름)
TEETH = 9     # 턱 하나의 톱니 수


def _col():
    col = bpy.data.collections.get("DS_Trap")
    if col:
        for o in list(col.objects):
            bpy.data.objects.remove(o, do_unlink=True)
    else:
        col = bpy.data.collections.new("DS_Trap")
        bpy.context.scene.collection.children.link(col)
    return col


def _obj(col, name, bm):
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    o = bpy.data.objects.new(name, me)
    col.objects.link(o)
    return o


def _tube(bm, pts, r, seg=8, closed=False):
    """점 열을 따라 둥근 관(쇠막대)"""
    rings = []
    n = len(pts)
    for i, p in enumerate(pts):
        a = pts[max(i - 1, 0)]
        b = pts[min(i + 1, n - 1)]
        t = [b[k] - a[k] for k in range(3)]
        L = math.sqrt(sum(x * x for x in t)) or 1
        t = [x / L for x in t]
        up = [0, 0, 1] if abs(t[2]) < 0.9 else [1, 0, 0]
        u = [t[1] * up[2] - t[2] * up[1], t[2] * up[0] - t[0] * up[2], t[0] * up[1] - t[1] * up[0]]
        Lu = math.sqrt(sum(x * x for x in u)) or 1
        u = [x / Lu for x in u]
        v = [t[1] * u[2] - t[2] * u[1], t[2] * u[0] - t[0] * u[2], t[0] * u[1] - t[1] * u[0]]
        ring = []
        for k in range(seg):
            ang = 2 * math.pi * k / seg
            ring.append(bm.verts.new([p[j] + r * (math.cos(ang) * u[j] + math.sin(ang) * v[j]) for j in range(3)]))
        rings.append(ring)
    for i in range(n - 1 + (1 if closed else 0)):
        r0, r1 = rings[i], rings[(i + 1) % n]
        for k in range(seg):
            bm.faces.new((r0[k], r0[(k + 1) % seg], r1[(k + 1) % seg], r1[k]))
    if not closed:
        bm.faces.new(rings[0][::-1])
        bm.faces.new(rings[-1])


def _box(bm, c, s, rotz=0.0):
    hx, hy, hz = s[0] / 2, s[1] / 2, s[2] / 2
    cz, sz = math.cos(rotz), math.sin(rotz)
    vs = []
    for (x, y, z) in [(-hx, -hy, -hz), (hx, -hy, -hz), (hx, hy, -hz), (-hx, hy, -hz), (-hx, -hy, hz), (hx, -hy, hz), (hx, hy, hz), (-hx, hy, hz)]:
        vs.append(bm.verts.new((c[0] + x * cz - y * sz, c[1] + x * sz + y * cz, c[2] + z)))
    for f in [(0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)]:
        bm.faces.new([vs[i] for i in f])


def _cyl(bm, c, r, h, seg=16):
    bot = [bm.verts.new((c[0] + r * math.cos(2 * math.pi * k / seg), c[1] + r * math.sin(2 * math.pi * k / seg), c[2])) for k in range(seg)]
    top = [bm.verts.new((v.co.x, v.co.y, c[2] + h)) for v in bot]
    bm.faces.new(bot[::-1])
    bm.faces.new(top)
    for k in range(seg):
        bm.faces.new((bot[k], bot[(k + 1) % seg], top[(k + 1) % seg], top[k]))


def jaw(col, side):
    """반원 턱 + 안쪽으로 선 톱니(열린 채 바닥에 누움, 톱니는 위로). 원점 = 덫 가운데(경첩 축 위)"""
    bm = bmesh.new()
    pts = []
    for i in range(25):
        a = math.pi * i / 24
        pts.append((R * math.cos(a), side * R * math.sin(a), TUBE))
    _tube(bm, pts, TUBE)
    for t in range(TEETH):  # 톱니: 턱 안쪽 가장자리에서 위로 솟은 삼각 쐐기(두께 0.05)
        a = math.pi * (t + 0.5) / TEETH
        cx, cy = (R - TUBE) * math.cos(a), side * (R - TUBE) * math.sin(a)
        inward = (-math.cos(a), -side * math.sin(a))
        tang = (-math.sin(a), side * math.cos(a))
        w, hgt, th = 0.11, 0.28, 0.025
        base = [(cx + tang[0] * w, cy + tang[1] * w), (cx - tang[0] * w, cy - tang[1] * w)]
        tip = (cx + inward[0] * 0.08, cy + inward[1] * 0.08)
        vs = []
        for s in (th, -th):
            ox, oy = inward[0] * s, inward[1] * s
            vs.append(bm.verts.new((base[0][0] + ox, base[0][1] + oy, TUBE)))
            vs.append(bm.verts.new((base[1][0] + ox, base[1][1] + oy, TUBE)))
            vs.append(bm.verts.new((tip[0] + ox, tip[1] + oy, TUBE + hgt)))
        bm.faces.new((vs[0], vs[1], vs[2]))
        bm.faces.new((vs[5], vs[4], vs[3]))
        bm.faces.new((vs[0], vs[3], vs[4], vs[1]))
        bm.faces.new((vs[1], vs[4], vs[5], vs[2]))
        bm.faces.new((vs[2], vs[5], vs[3], vs[0]))
    return _obj(col, "trap_jaw_a" if side > 0 else "trap_jaw_b", bm)


def base(col):
    """바닥 판(납작한 쇠 띠 둘이 십자) · 경첩 받침 둘 · 용수철 둘(양 끝 고리) · 가운데 발판 · 사슬"""
    bm = bmesh.new()
    _box(bm, (0, 0, 0.02), (2.4, 0.22, 0.04))  # 경첩 축 띠
    _box(bm, (0, 0, 0.02), (0.22, 1.1, 0.04))  # 가로 띠
    for sx in (-1, 1):
        _cyl(bm, (sx * R, 0, 0), 0.1, 0.16)  # 경첩 받침
        # 용수철: 경첩 바깥으로 뻗은 납작한 고리 판(길쭉한 고리)
        pts = []
        for i in range(17):
            a = 2 * math.pi * i / 16
            pts.append((sx * (R + 0.45 + 0.4 * math.cos(a)), 0.12 * math.sin(a), 0.06))
        _tube(bm, pts, 0.035, seg=6, closed=True)
    _cyl(bm, (0, 0, 0.04), 0.3, 0.05, seg=20)  # 발판
    _cyl(bm, (0, 0, 0.09), 0.18, 0.025, seg=16)
    for k in range(4):  # 사슬 고리 넷(바닥에 늘어짐)
        cx = -0.3 - 0.28 * k
        pts = []
        for i in range(13):
            a = 2 * math.pi * i / 12
            if k % 2 == 0:
                pts.append((cx + 0.14 * math.cos(a), -0.55 - 0.02 * k + 0.08 * math.sin(a), 0.03))
            else:
                pts.append((cx + 0.14 * math.cos(a), -0.55 - 0.02 * k, 0.03 + 0.08 * math.sin(a)))
        _tube(bm, pts, 0.022, seg=6, closed=True)
    return _obj(col, "trap_base", bm)


def build(fbx_path=None):
    col = _col()
    objs = [base(col), jaw(col, 1), jaw(col, -1)]
    if fbx_path:
        os.makedirs(os.path.dirname(fbx_path), exist_ok=True)
        for x in bpy.context.scene.objects:
            x.select_set(False)
        for o in objs:
            o.select_set(True)
        bpy.context.view_layer.objects.active = objs[0]
        bpy.ops.export_scene.fbx(filepath=fbx_path, use_selection=True, object_types={"MESH"}, mesh_smooth_type="FACE", bake_space_transform=True, axis_forward="-Z", axis_up="Y")
    return objs
