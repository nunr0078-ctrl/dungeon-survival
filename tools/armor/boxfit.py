# 방어구를 로블록스 블록 R15 몸에 맞추기 — 12-19 새벽 최종판 (블렌더에서 실행, conform.py 는 그 전 판)
#   사용자 「팔 다리 몸통 머리 로블록스 캐릭터에 제대로 맞춘다 · 몸통은 비어있고」 「관절 부분을 반으로 똑 떼서 여러 부품으로」
#   데브포럼 요령: 몸 부위마다 따로 조각을 만들어 그 부위에 하나씩 용접 · 조각은 몸 부위보다 아주 조금만 크게(겹침·뚫림 방지)
#
#   1) 몸을 숨기지 않는다 — 숨기면 조끼 팔 구멍·목으로 속이 텅 비어 보였음(사용자 「몸통이 비어 있다」)
#   2) 흉갑: boxfit_g — 조각 가운데 높이(20~75%)의 굵기로 한 번만 재서(전역) 각진 껍데기(초타원 p 40)로 폄.
#      바깥 면은 몸 + 여유(옆 0.035 · 앞뒤 0.06) 위 얇은 껍데기(안쪽 0.6 넘는 점은 0.94~1 사이로) → 몸 모서리가 안 뚫음.
#      조끼 모양(팔 구멍·목선·어깨끈)은 그대로. 접혀서 뒤집힌 바깥 면은 fix_outer 로 바로 세움(로블록스는 한쪽 면만 그림)
#   3) 장갑·각반·장화: boxfit(띠마다 굵기) 로 먼저 폈다가 → 깨끗한 네모 상자(모서리 0.025 둥글게)에 트리포 텍스처를 구움(bake,
#      Cycles DIFFUSE 색만, cage 0.12 · 거리 0.35~0.4). 구멍·접힘이 하나도 없음
#      · 장갑 = 아래팔 조각(_R/_L, 1.07×1.072) + 손 조각(_RH/_LH, 1.07×0.34) — 손목이 꺾여도 따로 따라감
#      · 장화 = 발 조각(_R/_L, 1.18×0.34) + 정강이 조각(_RS/_LS, 1.18×0.656, 아래다리 아래끝부터)
#      · 각반 = 아래다리 한 조각(1.10×1.233)
#      두 조각은 한 물체로 만들어 UV 한 장에 같이 구운 뒤 섬(island)으로 갈라 텍스처 한 장을 같이 씀
#   4) 구운 텍스처의 빈 곳(검정 = 구울 때 못 맞힌 끝면)은 나머지 색 중간값으로 채움 → 1~6단계 텍스처를 다 이미지 에셋으로(ArmorVisual.TIER_TEX)
#   5) 투구: conform_helm2(이전) + 얼굴창 · 코 아래 볼가리개 제거 · 뒷목만 조금(12-19, ARMOR_SPEC 4장)
import bpy, bmesh, math, mathutils, os
from mathutils.bvhtree import BVHTree

LA, HA, LL, FT = 1.0519, 0.3001, 1.1931, 0.3001  # 블록 R15 높이: 아래팔·손·아래다리·발 (가로·앞뒤 1)
G = 0.02


def pct(a, p):
    a = sorted(a)
    return a[min(len(a) - 1, max(0, int(p * (len(a) - 1))))]


def _map(me, bands_at, W, D, H, mx, my, P, K, T0, SH):
    hx, hy = W / 2 + mx, D / 2 + my
    lowv = 1 - (1 - T0) * SH
    vs = me.vertices
    zs = [v.co.z for v in vs]
    z0, z1 = min(zs), max(zs)
    hz = z1 - z0
    for v in vs:
        t = (v.co.z - z0) / hz
        cx, cy, rx, ry = bands_at(t)
        u, w = (v.co.x - cx) / rx, (v.co.y - cy) / ry
        r = math.hypot(u, w)
        if r > 1e-6:
            dx, dy = u / r, w / r
            R = (abs(dx) ** P + abs(dy) ** P) ** (-1.0 / P)
            if r >= 1:
                rr = 1 + K * math.tanh((r - 1) / K)
            elif r >= T0:
                rr = 1 - (1 - r) * SH
            else:
                rr = r * lowv / T0
            u2, w2 = dx * R * rr, dy * R * rr
        else:
            u2 = w2 = 0
        v.co = mathutils.Vector((u2 * hx, w2 * hy, t * H))
    me.update()


def boxfit(src, name, coll, W, D, H, mx, my, P=40.0, K=0.03, lo=0.05, hi=0.95, NB=28, T0=0.6, SH=0.15):
    me = src.data.copy()
    me.name = "fit_" + name
    vs = me.vertices
    zs = [v.co.z for v in vs]
    z0, z1 = min(zs), max(zs)
    hz = z1 - z0
    bands = []
    for k in range(NB):
        a, b = z0 + hz * k / NB, z0 + hz * (k + 1) / NB
        sel = [v.co for v in vs if a <= v.co.z <= b]
        if len(sel) < 15:
            bands.append(None)
            continue
        xs, ys = [c.x for c in sel], [c.y for c in sel]
        x0, x1, y0, y1 = pct(xs, lo), pct(xs, hi), pct(ys, lo), pct(ys, hi)
        bands.append(((x0 + x1) / 2, (y0 + y1) / 2, max(0.02, (x1 - x0) / 2), max(0.02, (y1 - y0) / 2)))
    for k in range(NB):
        if bands[k] is None:
            for d in range(1, NB):
                for j in (k - d, k + d):
                    if 0 <= j < NB and bands[j] is not None:
                        bands[k] = bands[j]
                        break
                if bands[k] is not None:
                    break
    sm = []
    for k in range(NB):
        win = [bands[j] for j in range(k - 2, k + 3) if 0 <= j < NB]
        sm.append(tuple(sorted(w[i] for w in win)[len(win) // 2] for i in range(4)))

    def at(t):
        f = t * NB - 0.5
        i = max(0, min(NB - 1, int(math.floor(f))))
        j = min(NB - 1, i + 1)
        w = max(0.0, min(1.0, f - i))
        return tuple(sm[i][q] * (1 - w) + sm[j][q] * w for q in range(4))

    _map(me, at, W, D, H, mx, my, P, K, T0, SH)
    o = bpy.data.objects.new(name, me)
    coll.objects.link(o)
    return o


def boxfit_g(src, name, coll, W, D, H, mx, my, P=40.0, K=0.03, lo=0.05, hi=0.95, T0=0.6, SH=0.15, mid=(0.2, 0.75)):
    me = src.data.copy()
    me.name = "fit_" + name
    vs = me.vertices
    zs = [v.co.z for v in vs]
    z0, z1 = min(zs), max(zs)
    hz = z1 - z0
    sel = [v.co for v in vs if z0 + hz * mid[0] <= v.co.z <= z0 + hz * mid[1]]
    xs, ys = [c.x for c in sel], [c.y for c in sel]
    x0, x1, y0, y1 = pct(xs, lo), pct(xs, hi), pct(ys, lo), pct(ys, hi)
    core = ((x0 + x1) / 2, (y0 + y1) / 2, (x1 - x0) / 2, (y1 - y0) / 2)
    _map(me, lambda t: core, W, D, H, mx, my, P, K, T0, SH)
    o = bpy.data.objects.new(name, me)
    coll.objects.link(o)
    return o


def fix_outer(o, dirs_h=(-40, 0, 40), dirs_v=(-15, 0, 15)):
    """바깥에서 보이는 면 중 안쪽을 향한 면(접혀서 뒤집힌 것)을 바로 세운다"""
    bm = bmesh.new()
    bm.from_mesh(o.data)
    bm.faces.ensure_lookup_table()
    bm.normal_update()
    tree = BVHTree.FromBMesh(bm)
    flip = []
    for f in bm.faces:
        c = f.calc_center_median()
        if math.hypot(c.x, c.y) < 1e-4:
            continue
        a0 = math.atan2(c.y, c.x)
        seen = None
        for a in dirs_h:
            for e in dirs_v:
                d = mathutils.Vector((math.cos(a0 + math.radians(a)) * math.cos(math.radians(e)),
                                      math.sin(a0 + math.radians(a)) * math.cos(math.radians(e)), math.sin(math.radians(e))))
                if tree.ray_cast(c + d * 3, -d, 3.5)[2] == f.index:
                    seen = d
                    break
            if seen is not None:
                break
        if seen is not None and f.normal.dot(seen) < 0:
            flip.append(f)
    for f in flip:
        f.normal_flip()
    bm.to_mesh(o.data)
    bm.free()
    o.data.update()
    return len(flip)


def _box(bm, hx, hy, z0, z1, bev=0.025):
    vs = bmesh.ops.create_cube(bm, size=1.0)["verts"]
    for v in vs:
        v.co = mathutils.Vector((v.co.x * 2 * hx, v.co.y * 2 * hy, z0 + (v.co.z + 0.5) * (z1 - z0)))
    bmesh.ops.bevel(bm, geom=list({e for v in vs for e in v.link_edges}), offset=bev, segments=2, affect='EDGES')


def bake_pieces(src, name, pieces, tex_dir, res=1024):
    """pieces = [(hx, hy, z0, z1), ...] (src 좌표). 한 물체·한 UV 에 구운 뒤 섬별로 갈라 [아래→위] 물체 목록을 돌려줌"""
    sc = bpy.context.scene
    bm = bmesh.new()
    for p in pieces:
        _box(bm, *p)
    me = bpy.data.meshes.new(name + "_pair")
    bm.to_mesh(me)
    bm.free()
    o = bpy.data.objects.new(name + "_pair", me)
    sc.collection.objects.link(o)
    bpy.ops.object.select_all(action='DESELECT')
    o.select_set(True)
    bpy.context.view_layer.objects.active = o
    bpy.ops.object.mode_set(mode='EDIT')
    bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.uv.smart_project(angle_limit=math.radians(50), island_margin=0.02)
    bpy.ops.object.mode_set(mode='OBJECT')
    img = bpy.data.images.new("P_" + name, res, res, alpha=False)
    mat = bpy.data.materials.new("MP_" + name)
    mat.use_nodes = True
    nt = mat.node_tree
    tex = nt.nodes.new("ShaderNodeTexImage")
    tex.image = img
    nt.links.new(tex.outputs[0], nt.nodes["Principled BSDF"].inputs[0])
    nt.nodes.active = tex
    o.data.materials.append(mat)
    src.hide_render = False
    src.hide_set(False)
    bpy.ops.object.select_all(action='DESELECT')
    src.select_set(True)
    o.select_set(True)
    bpy.context.view_layer.objects.active = o
    sc.render.engine = 'CYCLES'
    sc.cycles.samples = 1
    bpy.ops.object.bake(type='DIFFUSE', pass_filter={'COLOR'}, use_selected_to_active=True, cage_extrusion=0.12, max_ray_distance=0.4, margin=8)
    img.filepath_raw = os.path.join(tex_dir, "p_" + name + ".png")
    img.file_format = 'PNG'
    img.save()
    # 섬으로 가르기
    bm = bmesh.new()
    bm.from_mesh(o.data)
    bm.verts.ensure_lookup_table()
    seen, isl = set(), []
    for v in bm.verts:
        if v.index in seen:
            continue
        st, comp = [v], {v.index}
        seen.add(v.index)
        while st:
            x = st.pop()
            for e in x.link_edges:
                y = e.other_vert(x)
                if y.index not in seen:
                    seen.add(y.index)
                    comp.add(y.index)
                    st.append(y)
        isl.append(comp)
    bm.free()
    isl.sort(key=lambda c: sum(o.data.vertices[i].co.z for i in c) / len(c))
    out = []
    for comp in isl:
        c = o.copy()
        c.data = o.data.copy()
        sc.collection.objects.link(c)
        b2 = bmesh.new()
        b2.from_mesh(c.data)
        b2.verts.ensure_lookup_table()
        bmesh.ops.delete(b2, geom=[v for v in b2.verts if v.index not in comp], context='VERTS')
        zmin = min(v.co.z for v in b2.verts)
        for v in b2.verts:
            v.co.z -= zmin
        b2.to_mesh(c.data)
        b2.free()
        out.append(c)
    bpy.data.objects.remove(o, do_unlink=True)
    return out


# 쓰는 값(12-19): 흉갑 boxfit_g(W2 D1 H2.04, 옆 0.035 앞뒤 0.06) + fix_outer
#   장갑 원본(새 네모 장갑) boxfit(1,1,LA+HA+0.04, 0.035, K 0.02) → bake_pieces(hx 0.535: 손 (0, HA+2G) · 아래팔 (HA+G, HA+G+LA+G))
#   각반 boxfit(1,1,LL+0.04, 0.05) → 상자 하나(hx 0.55) · 장화 boxfit(1,1,FT+0.55LL+0.02, 0.09) → bake_pieces(hx 0.59: 발 (0,FT+2G) · 정강이 (FT+G, 끝))
