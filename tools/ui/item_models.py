# 소모품 아이콘용 블렌더 모델 (12-23) — 물약 4 · 비약 4 · 스크롤 3 · 횃불. 방어구와 같은 무광·낡은 결(armor_render.matte)
#   python3 item_models.py - <출력 폴더> <이름@안> ...   안: a 소박한 유리병(코르크·끈) · b 철테 두른 병 · c 밀랍 봉인
import bpy, bmesh, sys, os, math, random
from mathutils import Vector, Matrix
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import armor_render as R
P = math.pi

def mat(name, col):
    m = bpy.data.materials.new(name); m.use_nodes = True; nt = m.node_tree
    b = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED"); c = nt.nodes.new("ShaderNodeRGB"); c.outputs[0].default_value = (*[v ** 1.55 for v in col], 1); nt.links.new(c.outputs[0], b.inputs["Base Color"]); return m

def glass(tint):
    m = bpy.data.materials.new("raw_glass"); m.use_nodes = True; N, L = m.node_tree.nodes, m.node_tree.links
    out = next(n for n in N if n.type == "OUTPUT_MATERIAL")
    tr = N.new("ShaderNodeBsdfTransparent"); tr.inputs[0].default_value = (*tint, 1)
    di = N.new("ShaderNodeBsdfDiffuse"); di.inputs[0].default_value = (.17, .20, .17, 1)
    gl = N.new("ShaderNodeBsdfAnisotropic" if hasattr(bpy.types, "ShaderNodeBsdfAnisotropic") else "ShaderNodeBsdfGlossy"); gl.inputs["Roughness"].default_value = .32; gl.inputs[0].default_value = (.5, .52, .5, 1)
    lw = N.new("ShaderNodeLayerWeight"); lw.inputs[0].default_value = .35
    rp = N.new("ShaderNodeValToRGB"); rp.color_ramp.elements[0].position = .42; rp.color_ramp.elements[0].color = (.0, .0, .0, 1); rp.color_ramp.elements[1].position = .93; rp.color_ramp.elements[1].color = (.8, .8, .8, 1)
    L.new(lw.outputs["Facing"], rp.inputs[0])
    no = N.new("ShaderNodeTexNoise"); no.inputs["Scale"].default_value = 5; no.inputs["Detail"].default_value = 7; no.inputs["Roughness"].default_value = .72
    dr = N.new("ShaderNodeValToRGB"); dr.color_ramp.elements[0].position = .56; dr.color_ramp.elements[0].color = (0, 0, 0, 1); dr.color_ramp.elements[1].position = .72; dr.color_ramp.elements[1].color = (.22, .22, .22, 1); L.new(no.outputs[0], dr.inputs[0])
    mx = N.new("ShaderNodeMath"); mx.operation = "MAXIMUM"; L.new(rp.outputs[0], mx.inputs[0]); L.new(dr.outputs[0], mx.inputs[1])
    a = N.new("ShaderNodeMixShader"); L.new(mx.outputs[0], a.inputs[0]); L.new(tr.outputs[0], a.inputs[1]); L.new(di.outputs[0], a.inputs[2])
    ad = N.new("ShaderNodeMixShader"); ad.inputs[0].default_value = .022; L.new(a.outputs[0], ad.inputs[1]); L.new(gl.outputs[0], ad.inputs[2])
    lp = N.new("ShaderNodeLightPath"); t2 = N.new("ShaderNodeBsdfTransparent"); f = N.new("ShaderNodeMixShader"); L.new(lp.outputs["Is Shadow Ray"], f.inputs[0]); L.new(ad.outputs[0], f.inputs[1]); L.new(t2.outputs[0], f.inputs[2])
    L.new(f.outputs[0], out.inputs["Surface"]); return m

def liquid(col, glow=.25):
    m = bpy.data.materials.new("raw_liquid"); m.use_nodes = True; N, L = m.node_tree.nodes, m.node_tree.links
    out = next(n for n in N if n.type == "OUTPUT_MATERIAL")
    no = N.new("ShaderNodeTexNoise"); no.inputs["Scale"].default_value = 3.4; no.inputs["Detail"].default_value = 6; no.inputs["Distortion"].default_value = 1.6
    rp = N.new("ShaderNodeValToRGB"); e = rp.color_ramp.elements; e[0].position = .34; e[0].color = (*[c * .22 for c in col], 1); e[1].position = .68; e[1].color = (*[c * .62 for c in col], 1); L.new(no.outputs[0], rp.inputs[0])
    d = N.new("ShaderNodeBsdfDiffuse"); L.new(rp.outputs[0], d.inputs[0]); em = N.new("ShaderNodeEmission"); em.inputs[1].default_value = glow; L.new(rp.outputs[0], em.inputs[0])
    a = N.new("ShaderNodeAddShader"); L.new(d.outputs[0], a.inputs[0]); L.new(em.outputs[0], a.inputs[1]); L.new(a.outputs[0], out.inputs["Surface"]); return m

def add(me, m, name="o", smooth=True):
    o = bpy.data.objects.new(name, me); bpy.context.collection.objects.link(o); me.materials.append(m)
    if smooth:
        for p in me.polygons: p.use_smooth = True
    return o

def lathe(pts, m, seg=64, sq=0.0, flat=None, raw=False):
    """(반지름, 높이) 목록을 돌려 통으로. sq>0 = 네모에 가깝게, flat = 앞뒤로 눌림 배율"""
    bm = bmesh.new(); rings = []
    pts = pts if raw else smooth_profile(pts)
    for r, z in pts:
        ring = []
        for i in range(seg):
            a = 2 * P * i / seg + P / 4; c, s = math.cos(a), math.sin(a)
            k = 1.0
            if sq:
                n = 2 + sq * 8; k = 1 / (abs(math.cos(a + P / 4)) ** n + abs(math.sin(a + P / 4)) ** n) ** (1 / n)
                k = 1 + (k - 1) * min(1, r / max(q[0] for q in pts) * 1.2)
            ring.append(bm.verts.new((r * k * c, r * k * s * (flat or 1), z)))
        rings.append(ring)
    for A, B in zip(rings, rings[1:]):
        for i in range(seg): bm.faces.new((A[i], A[(i + 1) % seg], B[(i + 1) % seg], B[i]))
    bm.faces.new(rings[0][::-1]); bm.faces.new(rings[-1])
    me = bpy.data.meshes.new("l"); bm.to_mesh(me); bm.free(); return add(me, m)

def smooth_profile(p, n=6):
    if len(p) < 4: return p
    o = []
    for i in range(len(p) - 1):
        a, b, c, d = p[max(i - 1, 0)], p[i], p[i + 1], p[min(i + 2, len(p) - 1)]
        for j in range(n):
            t = j / n
            o.append(tuple(max(0.001, .5 * (2 * b[k] + (c[k] - a[k]) * t + (2 * a[k] - 5 * b[k] + 4 * c[k] - d[k]) * t * t + (-a[k] + 3 * b[k] - 3 * c[k] + d[k]) * t ** 3)) if k == 0 else .5 * (2 * b[k] + (c[k] - a[k]) * t + (2 * a[k] - 5 * b[k] + 4 * c[k] - d[k]) * t * t + (-a[k] + 3 * b[k] - 3 * c[k] + d[k]) * t ** 3) for k in (0, 1)))
    o.append(p[-1]); return o

def torus(r, t, z, m, rot=(0, 0, 0), loc=(0, 0), sy=1.0):
    bpy.ops.mesh.primitive_torus_add(major_radius=r, minor_radius=t, major_segments=64, minor_segments=14, location=(loc[0], loc[1], z), rotation=rot)
    o = bpy.context.object; o.scale.z = sy; o.data.materials.append(m)
    for p in o.data.polygons: p.use_smooth = True
    return o

def rough(o, amt, scale, seed=0):
    """손으로 만든 것처럼 울퉁불퉁"""
    from mathutils import noise
    for v in o.data.vertices:
        v.co += v.normal * noise.noise(v.co * scale + Vector((seed, seed * 2.3, 0))) * amt

BODY = {  # 병 모양 (반지름, 높이)
    "p1": [(.02, 0), (.34, .01), (.46, .16), (.44, .42), (.28, .62), (.15, .72), (.14, .90), (.19, .95), (.18, 1.0)],
    "p2": [(.02, 0), (.36, .01), (.56, .22), (.54, .50), (.30, .74), (.15, .84), (.14, 1.02), (.20, 1.07), (.19, 1.13)],
    "p3": [(.02, 0), (.38, .01), (.64, .28), (.62, .58), (.34, .84), (.16, .94), (.15, 1.14), (.22, 1.19), (.21, 1.26)],
    "p4": [(.02, 0), (.30, .01), (.30, .07), (.66, .40), (.66, .70), (.36, .98), (.16, 1.08), (.15, 1.30), (.24, 1.35), (.23, 1.43)],
    "str": [(.02, 0), (.40, .01), (.46, .06), (.46, .62), (.38, .74), (.15, .82), (.14, .98), (.20, 1.03), (.19, 1.09)],
    "agi": [(.02, 0), (.22, .01), (.28, .10), (.27, .70), (.20, .96), (.11, 1.10), (.10, 1.36), (.16, 1.41), (.15, 1.47)],
    "end": [(.02, 0), (.34, .01), (.44, .16), (.40, .38), (.24, .52), (.32, .68), (.30, .84), (.13, .98), (.12, 1.14), (.18, 1.19), (.17, 1.25)],
    "mind": [(.02, 0), (.44, .01), (.52, .08), (.42, .36), (.26, .70), (.14, .94), (.12, 1.16), (.18, 1.21), (.17, 1.27)],
}
LIQ = {"p1": (.42, .010, .008), "p2": (.50, .008, .010), "p3": (.60, .006, .012), "p4": (.78, .008, .030), "str": (.62, .13, .008), "agi": (.03, .34, .05), "end": (.66, .36, .012), "mind": (.11, .05, .58)}
FILL = {"p1": .52, "p2": .62, "p3": .72, "p4": .88, "str": .66, "agi": .92, "end": .82, "mind": .70}

def bottle(k, style):
    pr = BODY[k]; top = pr[-1][1]; neck = pr[-3][0]; nz = pr[-3][1]
    sq = 1.0 if k == "str" else 0
    lathe(pr, glass((.80, .88, .82)), sq=sq)
    f = FILL[k]; sm = smooth_profile(pr); inner = [(max(.01, r - .035), z + .03) for r, z in sm if (.10 if k == "p4" else -1) < z < f]
    inner.append((inner[-1][0] * .90, f + .032))
    lathe(inner, liquid(LIQ[k], .30), sq=sq, raw=True)
    cork = mat("cork", (.30, .19, .10)); iron = mat("iron", (.23, .23, .25)); rope = mat("rope", (.33, .25, .14)); wax = mat("wax", tuple(c * .8 + .02 for c in LIQ[k])); brass = mat("brass", (.42, .28, .09))
    c = lathe([(.02, top - .16), (neck * .86, top - .15), (neck * .90, top - .02), (neck * 1.0, top + .08), (neck * .94, top + .13), (.02, top + .14)], cork); rough(c, .02, 9, 3)
    def rad(z):
        for (r0, z0), (r1, z1) in zip(sm, sm[1:]):
            if z0 <= z <= z1: return r0 + (r1 - r0) * (z - z0) / max(1e-6, z1 - z0)
        return sm[-1][0]
    if style == "a":
        for i in range(4): torus(rad(nz - .10 + i * .035) + .012, .021, nz - .10 + i * .035, rope, rot=(random.uniform(-.06, .06), random.uniform(-.06, .06), 0))
        for sx in (-.05, .07):  # 늘어진 끈
            bpy.ops.mesh.primitive_cylinder_add(radius=.017, depth=.24, location=(sx, -rad(nz - .2) - .02, nz - .22), rotation=(-.35, sx * 3, 0)); bpy.context.object.data.materials.append(rope)
        if k in ("p3", "p4"): torus(rad(nz + .02) + .02, .026, nz + .02, brass)
    elif style == "b":
        met = brass if k == "p4" else iron
        zs = [.10, FILL[k] * .72] if k != "agi" else [.10, .52, .84]
        if not sq:
            for z in zs: torus(rad(z) + .012, .03, z, met, sy=1.5)
        torus(rad(nz) + .02, .034, nz - .02, met, sy=1.4)
        n = 4
        for i in range(n):  # 세로 띠
            a = 2 * P * i / n + (P / 4 if sq else P / 5); L = []
            for r, z in sm:
                if .06 <= z <= nz: L.append(Vector(((r + .012) * math.cos(a), (r + .012) * math.sin(a), z)))
            cu = bpy.data.curves.new("s", "CURVE"); cu.dimensions = "3D"; sp = cu.splines.new("POLY"); sp.points.add(len(L) - 1)
            for q, v in zip(sp.points, L): q.co = (*v, 1)
            cu.bevel_depth = .024; o = bpy.data.objects.new("s", cu); bpy.context.collection.objects.link(o)
            bpy.context.view_layer.update(); me = bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get())); bpy.data.objects.remove(o); add(me, met)
    else:
        w = lathe([(.02, top + .16), (neck * 1.02, top + .15), (neck * 1.28, top + .04), (neck * 1.38, top - .06), (neck * 1.22, top - .16), (neck * 1.02, top - .2)][::-1], wax); rough(w, .05, 7, 5)
        for a, l in ((-1.9, .22), (-1.2, .34), (-.6, .16), (-2.6, .28)):
            r = rad(nz) + .02; bpy.ops.mesh.primitive_uv_sphere_add(radius=.045, location=(r * math.cos(a), r * math.sin(a), top - .16 - l * .5)); o = bpy.context.object; o.scale = (.8, .8, l * 5); o.data.materials.append(wax)
            for q in o.data.polygons: q.use_smooth = True
        tag = mat("tag", (.50, .40, .25)); bpy.ops.mesh.primitive_plane_add(size=.40, location=(.02, -rad(.36) - .015, .36), rotation=(P / 2, .06, 0)); o = bpy.context.object; o.data.materials.append(tag)
        for v in o.data.vertices: pass
        bm = bmesh.new(); bm.from_mesh(o.data); bmesh.ops.subdivide_edges(bm, edges=bm.edges, cuts=12, use_grid_fill=True); bm.to_mesh(o.data); bm.free()
        tz = .30 if k != "end" else .20
        o.matrix_world = Matrix.Identity(4)
        for v in o.data.vertices:  # 병 곡면에 딱 감기게(높이마다 그 자리 굵기로)
            x, z = v.co.x * .92, tz + v.co.y * .78
            z += .012 * math.sin(x * 60) + x * .08; x += .010 * math.sin(z * 70)
            q = rad(max(.03, z)) * (1.0 if not sq else 1.0) + .014
            if sq:  # 네모 병: 카메라 쪽 옆면(-135도)에 납작하게
                n, t = (-math.sqrt(.5), -math.sqrt(.5)), (math.sqrt(.5), -math.sqrt(.5)); v.co = (n[0] * q + t[0] * x, n[1] * q + t[1] * x, z)
            else: v.co = (x, -math.sqrt(max(1e-4, q * q - x * x)), z)
        o.data.update()

SEAL = {"guard": (.10, .16, .34), "endure": (.42, .26, .04), "regen": (.10, .30, .10)}
def scroll(k, style):
    par = mat("paper", (.56, .43, .25)); wood = mat("wood", (.20, .11, .05)); rib = mat("rib", SEAL[k]); wax = mat("wax", tuple(min(1, c * 1.2 + .03) for c in SEAL[k])); iron = mat("iron", (.40, .27, .09))
    def roll(rad0, L, loc, turns=2.6):  # 말린 종이(끝이 소용돌이로 보임)
        bm = bmesh.new(); n = 150; A = []; B = []
        for i in range(n):
            t = i / (n - 1); a = t * turns * 2 * P; r = rad0 * (.42 + .58 * t); w = .012 * math.sin(a * 3)
            A.append(bm.verts.new((-L / 2 + w, r * math.cos(a), r * math.sin(a)))); B.append(bm.verts.new((L / 2 + w, r * math.cos(a), r * math.sin(a))))
        for i in range(n - 1): bm.faces.new((A[i], A[i + 1], B[i + 1], B[i]))
        me = bpy.data.meshes.new("r"); bm.to_mesh(me); bm.free(); o = add(me, par); s = o.modifiers.new("s", "SOLIDIFY"); s.thickness = .018; o.location = loc
        dg = bpy.context.evaluated_depsgraph_get(); bpy.context.view_layer.update(); me2 = bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get())); o.modifiers.clear(); o.data = me2; return o
    q = .33 if style == "b" else .21; dq = q - .21  # 12-23 나 확정: 작은 칸에서 가늘어 보여 종이를 굵게
    os_ = [roll(q, 1.42 if style == "b" else 1.5, (0, 0, 0))]
    if style == "b":
        for sx in (-1, 1):
            bpy.ops.mesh.primitive_cylinder_add(radius=.085, depth=.24, location=(sx * .82, 0, 0), rotation=(0, P / 2, 0)); bpy.context.object.data.materials.append(wood)
            bpy.ops.mesh.primitive_uv_sphere_add(radius=.135, location=(sx * .96, 0, 0)); bpy.context.object.data.materials.append(iron)
            bpy.ops.mesh.primitive_torus_add(major_radius=.17, minor_radius=.05, location=(sx * .74, 0, 0), rotation=(0, P / 2, 0)); bpy.context.object.data.materials.append(iron)
    for dx in ((0,) if style != "c" else (-.42, .42)):
        bpy.ops.mesh.primitive_cylinder_add(radius=.226 + dq, depth=.17 if style != "c" else .09, location=(dx, 0, 0), rotation=(0, P / 2, 0), vertices=64); o = bpy.context.object; o.data.materials.append(rib)
    if style == "a":  # 묶은 끈 꼬리
        for s_, a in ((-1, .5), (1, -.35)):
            bpy.ops.mesh.primitive_plane_add(size=1, location=(s_ * .10, -.235, -.30), rotation=(P / 2 + .1, 0, a)); o = bpy.context.object; o.scale = (.09, .36, 1); o.data.materials.append(rib); m = o.modifiers.new("s", "SOLIDIFY"); m.thickness = .015
    w = lathe([(.01, 0), (.17, .0), (.19, .02), (.17, .045), (.13, .04), (.02, .04)], wax); rough(w, .03, 6, len(k)); w.rotation_euler = (P / 2, 0, 0); w.location = (0, -.225 - dq, 0); w.scale = (1 + dq * 2.4,) * 3
    # 봉인 무늬: 방패 / 물방울 / 위로 도는 화살
    sh = {"guard": [(-.07, .07), (0, .09), (.07, .07), (.065, -.02), (0, -.095), (-.065, -.02)], "endure": [(0, .10), (.055, .0), (.05, -.06), (0, -.085), (-.05, -.06), (-.055, .0)], "regen": [(0, .10), (.08, .01), (.03, .01), (.03, -.09), (-.03, -.09), (-.03, .01), (-.08, .01)]}[k]
    bm = bmesh.new(); f = bm.faces.new([bm.verts.new((x, y, 0)) for x, y in sh]); e = bmesh.ops.extrude_face_region(bm, geom=[f]); bmesh.ops.translate(bm, verts=[g for g in e["geom"] if isinstance(g, bmesh.types.BMVert)], vec=(0, 0, .03)); bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new("e"); bm.to_mesh(me); bm.free(); o = add(me, mat("emb", tuple(min(1, c * 2.4 + .10) for c in SEAL[k])), smooth=False); o.rotation_euler = (P / 2, 0, 0); o.location = (0, -.262 - dq * 1.1, 0); o.scale = (1 + dq * 2.4,) * 3

def torch(style):
    wood = mat("wood", (.17, .095, .045)); cloth = mat("cloth", (.30, .23, .15)); iron = mat("iron", (.20, .20, .22)); tar = mat("tar", (.05, .035, .03))
    h = lathe([(.02, 0), (.065, .01), (.075, .3), (.07, .8), (.085, 1.2), (.09, 1.42), (.02, 1.43)], wood); rough(h, .035, 5, 2)
    for i in range(7): torus(.155 + .035 * math.sin(i * .9), .055, 1.22 + i * .062, tar if i > 3 else cloth, rot=(random.uniform(-.12, .12), random.uniform(-.12, .12), 0))
    for i in range(4): torus(.082, .020, .34 + i * .036, cloth, rot=(.08, 0, 0))
    if style != "a":
        for z, r in ((1.20, .20), (1.52, .25)): torus(r, .024, z, iron)
        for i in range(5):
            a = 2 * P * i / 5 + .3; bpy.ops.mesh.primitive_cylinder_add(radius=.02, depth=.42, location=(.228 * math.cos(a), .228 * math.sin(a), 1.38)); bpy.context.object.data.materials.append(iron)
    # 불꽃: 겹친 혀(바깥 주황 → 속 노랑)
    # 높이 따라 노랑 → 주황 → 검붉은 끝 + 일렁이는 결
    def fire(stops, st, hh):
        m = bpy.data.materials.new("raw_fire"); m.use_nodes = True; N, L = m.node_tree.nodes, m.node_tree.links; out = next(n for n in N if n.type == "OUTPUT_MATERIAL")
        tc = N.new("ShaderNodeTexCoord"); sx = N.new("ShaderNodeSeparateXYZ"); L.new(tc.outputs["Object"], sx.inputs[0])
        no = N.new("ShaderNodeTexNoise"); no.inputs["Scale"].default_value = 7; no.inputs["Detail"].default_value = 6; no.inputs["Distortion"].default_value = 2.2; mp = N.new("ShaderNodeMapping"); mp.inputs["Scale"].default_value = (1.6, 1.6, .55); L.new(tc.outputs["Object"], mp.inputs[0]); L.new(mp.outputs[0], no.inputs["Vector"])
        z = N.new("ShaderNodeMath"); z.operation = "DIVIDE"; z.inputs[1].default_value = hh; L.new(sx.outputs[2], z.inputs[0])
        q = N.new("ShaderNodeMath"); q.operation = "MULTIPLY_ADD"; q.inputs[1].default_value = .95; q.inputs[2].default_value = -.47; L.new(no.outputs[0], q.inputs[0])
        a = N.new("ShaderNodeMath"); a.operation = "ADD"; L.new(z.outputs[0], a.inputs[0]); L.new(q.outputs[0], a.inputs[1])
        rp = N.new("ShaderNodeValToRGB"); e = rp.color_ramp.elements; e[0].position, e[0].color = 0, (*stops[0], 1); e[1].position, e[1].color = 1, (*stops[-1], 1)
        for k, c in enumerate(stops[1:-1]): x = e.new((k + 1) / (len(stops) - 1)); x.color = (*c, 1)
        L.new(a.outputs[0], rp.inputs[0]); em = N.new("ShaderNodeEmission"); em.inputs[1].default_value = st; L.new(rp.outputs[0], em.inputs[0])
        t = N.new("ShaderNodeBsdfTransparent"); lw = N.new("ShaderNodeLayerWeight"); lw.inputs[0].default_value = .5; f = N.new("ShaderNodeValToRGB"); f.color_ramp.elements[0].position = .35; f.color_ramp.elements[1].position = .95; L.new(lw.outputs["Facing"], f.inputs[0])
        mx = N.new("ShaderNodeMixShader"); L.new(f.outputs[0], mx.inputs[0]); L.new(em.outputs[0], mx.inputs[1]); L.new(t.outputs[0], mx.inputs[2]); L.new(mx.outputs[0], out.inputs["Surface"]); return m
    o1 = fire([(.80, .20, .02), (.55, .07, .008), (.20, .015, .004), (.05, .006, .003)], 1.0, .85); o2 = fire([(1, .50, .10), (.85, .24, .02), (.50, .06, .006)], 1.0, .62); o3 = fire([(1, .85, .45), (1, .55, .12), (.8, .2, .02)], 1.1, .42)
    random.seed(4)
    for m, n, H, W, sp in ((o1, 6, .85, .17, .15), (o2, 5, .62, .13, .10), (o3, 3, .42, .10, .05)):
        for i in range(n):
            a = 2 * P * i / n + random.random(); hh = H * random.uniform(.65, 1.05) * (1.15 if i == 0 else 1)
            o = lathe([(.02, 0), (W * .8, .06 * hh), (W, .25 * hh), (W * .72, .55 * hh), (W * .3, .82 * hh), (.004, hh)], m, seg=24); o.location = (sp * math.cos(a), sp * math.sin(a), 1.46)
            ph = random.random() * 6
            for v in o.data.vertices:
                k = v.co.z / hh; v.co.x += .11 * k * math.sin(k * 4.2 + ph) - .05 * k * math.cos(a); v.co.y += .09 * k * math.cos(k * 3.7 + ph) - .05 * k * math.sin(a)
    return o3

def make(spec, out):
    k, _, style = spec.partition("@"); s = R.reset(); random.seed(1); s.cycles.transparent_max_bounces = 24
    if k in BODY: bottle(k, style)
    elif k in SEAL: scroll(k, style)
    else: torch(style)
    frame(s, out, k + "_" + style, {"torch": 38}.get(k, -24 if k in SEAL else 10), -22, 14)

def frame(s, out, name, lean, yaw, pitch, pitch_up=None):
    """기울이고 · 꽉 차게 카메라 · 무기 촬영과 같은 빛 · 무광 재질 · 저장"""
    if pitch_up: pitch = pitch_up
    bpy.context.view_layer.update()
    ms = [o for o in s.objects if o.type == "MESH"]
    M = Matrix.Rotation(math.radians(lean), 4, "Y")
    for o in ms: o.matrix_world = M @ o.matrix_world
    bpy.context.view_layer.update()
    lo, hi, pts = R.bounds(ms); c = (lo + hi) / 2; r = (hi - lo).length / 2
    y, p = math.radians(yaw), math.radians(pitch); d = Vector((math.sin(y) * math.cos(p), -math.cos(y) * math.cos(p), math.sin(p)))
    cam = bpy.data.objects.new("c", bpy.data.cameras.new("c")); bpy.context.collection.objects.link(cam); s.camera = cam; cam.data.type = "ORTHO"; cam.location = c + d * r * 6; cam.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler(); bpy.context.view_layer.update()
    im = cam.matrix_world.inverted(); q = [im @ v for v in pts]; x0, x1, y0, y1 = min(v.x for v in q), max(v.x for v in q), min(v.y for v in q), max(v.y for v in q)
    cam.data.ortho_scale = max(x1 - x0, y1 - y0) * 1.04; cam.location = cam.matrix_world @ Vector(((x0 + x1) / 2, (y0 + y1) / 2, 0))
    right = cam.matrix_world.to_3x3() @ Vector((1, 0, 0)); up = cam.matrix_world.to_3x3() @ Vector((0, 1, 0))
    R.matte(ms, r)
    R.light("k", c + (d * 1.8 - right * 1.5 + up * 1.8) * r * 1.6, c, 170 * r * r, r * 1.2, (1, .97, .93)); R.light("f", c + (d * 2 + right * 2) * r * 1.6, c, 75 * r * r, r * 3, (.92, .95, 1))
    s.render.filepath = os.path.join(out, name + ".png"); bpy.ops.render.render(write_still=True)

if __name__ == "__main__":
    os.makedirs(sys.argv[2], exist_ok=True)
    for sp in sys.argv[3:]: make(sp, sys.argv[2])
