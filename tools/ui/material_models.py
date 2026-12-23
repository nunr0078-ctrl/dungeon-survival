# 소재 19종 · 마석 9등급 아이콘용 블렌더 모델 (12-23) — B-3 결(무광·낡음). python3 material_models.py - <출력> <열쇠@안> ...
#   안: a 손질한 재료(주괴 더미·말아 묶은 가죽·통나무 단 / 마석 = 결정 무리) · b 날것(원석·펼친 가죽·가지 / 마석 = 갈아 낸 돌) · c 묶음(큰 주괴 하나·접은 가죽·널판 / 마석 = 바위에 박힌 결정)
import bpy, bmesh, sys, os, math, random
from mathutils import Vector, Matrix, noise
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import armor_render as R, item_models as I
P = math.pi
# 열쇠 → (종류, 바탕색 sRGB, 무늬, 둘째 색). 색은 그 소재로 만든 장비 단계 색을 따라감
MATS = {
    "Steel": ("metal", (.50, .50, .53), None), "Laitinum": ("metal", (.80, .80, .83), None), "Idium": ("metal", (.36, .60, .47), None), "Moonstone": ("metal", (.42, .50, .78), None),
    "Mithril": ("metal", (.55, .42, .74), None), "Adamantium": ("metal", (.34, .20, .40), None), "Mystium": ("metal", (.80, .58, .24), None),
    "BladeWolfHide": ("leather", (.42, .40, .40), "fur"), "WyvernHide": ("leather", (.70, .62, .50), "scale"), "SaberHide": ("leather", (.72, .50, .26), "stripe"), "TrollHide": ("leather", (.33, .47, .32), "wart"),
    "GigaWolfHide": ("leather", (.34, .42, .62), "fur"), "OgreHide": ("leather", (.47, .34, .50), "plain"), "DrakeHide": ("leather", (.72, .44, .16), "scale"),
    "Ash": ("wood", (.60, .50, .37), None), "Redwood": ("wood", (.52, .23, .15), None), "TrollBone": ("bone", (.66, .68, .54), None), "Bortal": ("wood", (.35, .42, .55), None), "MithrilRod": ("rod", (.56, .43, .75), None), "WorldTree": ("wood", (.66, .50, .24), "glow"),
}
STONE = {9: (.33, .35, .42), 8: (.24, .38, .50), 7: (.12, .42, .44), 6: (.12, .42, .22), 5: (.13, .27, .66), 4: (.36, .16, .66), 3: (.60, .11, .42), 2: (.70, .13, .08), 1: (.80, .48, .07)}
MATS = {k: (a, tuple(v * .80 for v in c), p) for k, (a, c, p) in MATS.items()}  # 밝은 채로 두면 장난감처럼 뜸

def pat(name, col, kind):
    m = bpy.data.materials.new(name); m.use_nodes = True; N, L = m.node_tree.nodes, m.node_tree.links
    b = next(n for n in N if n.type == "BSDF_PRINCIPLED"); lin = lambda c, k=1: (*[min(1, (v * k)) ** 1.55 for v in c], 1)
    tc = N.new("ShaderNodeTexCoord"); mp = N.new("ShaderNodeMapping"); L.new(tc.outputs["Object"], mp.inputs[0]); rp = N.new("ShaderNodeValToRGB"); e = rp.color_ramp.elements
    if kind == "scale":
        t = N.new("ShaderNodeTexVoronoi"); t.inputs["Scale"].default_value = 11; t.feature = "DISTANCE_TO_EDGE"; o = t.outputs["Distance"]; e[0].position, e[0].color = .0, lin(col, .30); e[1].position, e[1].color = .16, lin(col, 1.1)
    elif kind == "stripe":
        t = N.new("ShaderNodeTexWave"); t.inputs["Scale"].default_value = 1.7; t.inputs["Distortion"].default_value = 7; t.inputs["Detail"].default_value = 3; t.inputs["Detail Scale"].default_value = 1.1; o = t.outputs[1]; e[0].position, e[0].color = .28, lin((.12, .08, .06)); e[1].position, e[1].color = .42, lin(col)
    elif kind == "wart":
        t = N.new("ShaderNodeTexVoronoi"); t.inputs["Scale"].default_value = 6.5; o = t.outputs["Distance"]; e[0].position, e[0].color = .16, lin(col, 1.45); e[1].position, e[1].color = .34, lin(col, .8)
    elif kind == "fur":
        t = N.new("ShaderNodeTexNoise"); t.inputs["Scale"].default_value = 9; t.inputs["Detail"].default_value = 8; t.inputs["Roughness"].default_value = .8; mp.inputs["Scale"].default_value = (3.2, 1, .55); o = t.outputs[0]; e[0].position, e[0].color = .36, lin(col, .38); e[1].position, e[1].color = .66, lin(col, 1.5)
    elif kind == "bark":
        t = N.new("ShaderNodeTexNoise"); t.inputs["Scale"].default_value = 5; t.inputs["Detail"].default_value = 8; t.inputs["Roughness"].default_value = .75; mp.inputs["Scale"].default_value = (.35, 3.2, 3.2); o = t.outputs[0]; e[0].position, e[0].color = .40, lin(col, .30); e[1].position, e[1].color = .60, lin(col, .95)
    elif kind == "brush":
        t = N.new("ShaderNodeTexNoise"); t.inputs["Scale"].default_value = 6; t.inputs["Detail"].default_value = 9; t.inputs["Roughness"].default_value = .8; mp.inputs["Scale"].default_value = (.5, 3.5, 3.5); o = t.outputs[0]; e[0].position, e[0].color = .38, lin(col, .45); e[1].position, e[1].color = .64, lin(col, 1.6)
    elif kind == "ring":
        t = N.new("ShaderNodeTexWave"); t.wave_type = "RINGS"; t.rings_direction = "X"; t.inputs["Scale"].default_value = 7; t.inputs["Distortion"].default_value = 2.2; t.inputs["Detail"].default_value = 2; o = t.outputs[1]; e[0].position, e[0].color = .2, lin(col, .85); e[1].position, e[1].color = .7, lin(col, 1.55)
    else:
        t = N.new("ShaderNodeTexNoise"); t.inputs["Scale"].default_value = 4; o = t.outputs[0]; e[0].position, e[0].color = .3, lin(col, .7); e[1].position, e[1].color = .7, lin(col, 1.15)
    L.new(mp.outputs[0], t.inputs["Vector"]); L.new(o, rp.inputs[0]); L.new(rp.outputs[0], b.inputs["Base Color"]); return m

def crystal(col, glow=.35):
    """밑동은 어둡고 끝으로 갈수록 빛이 차는 돌 — 금간 결·때, 모서리만 조금 밝게(사탕·장난감처럼 매끈하지 않게)"""
    m = bpy.data.materials.new("raw_crystal"); m.use_nodes = True; N, L = m.node_tree.nodes, m.node_tree.links; out = next(n for n in N if n.type == "OUTPUT_MATERIAL"); lin = lambda k, w=0: (*[min(1, v * k + w) ** 1.7 for v in col], 1)
    def ramp(sock, p0, c0, p1, c1):
        q = N.new("ShaderNodeValToRGB"); e = q.color_ramp.elements; e[0].position, e[0].color = p0, c0; e[1].position, e[1].color = p1, c1; L.new(sock, q.inputs[0]); return q.outputs[0]
    def mix(kind, a, b, f):
        x = N.new("ShaderNodeMix"); x.data_type = "RGBA"; x.blend_type = kind; g = lambda n, t: [i for i in x.inputs if i.name == n and i.type == t][0]
        L.new(a, g("A", "RGBA"))
        if isinstance(b, tuple): g("B", "RGBA").default_value = b
        else: L.new(b, g("B", "RGBA"))
        if isinstance(f, float): g("Factor", "VALUE").default_value = f
        else: L.new(f, g("Factor", "VALUE"))
        return [o for o in x.outputs if o.type == "RGBA"][0]
    tc = N.new("ShaderNodeTexCoord"); sx = N.new("ShaderNodeSeparateXYZ"); L.new(tc.outputs["Generated"], sx.inputs[0])
    no = N.new("ShaderNodeTexNoise"); no.inputs["Scale"].default_value = 6; no.inputs["Detail"].default_value = 8; no.inputs["Roughness"].default_value = .75; L.new(tc.outputs["Object"], no.inputs["Vector"])
    ad = N.new("ShaderNodeMath"); ad.operation = "MULTIPLY_ADD"; ad.inputs[1].default_value = .45; L.new(no.outputs[0], ad.inputs[0]); L.new(sx.outputs[2], ad.inputs[2])
    base = ramp(ad.outputs[0], .38, lin(.12), 1.22, lin(1.0, .05))
    vo = N.new("ShaderNodeTexVoronoi"); vo.feature = "DISTANCE_TO_EDGE"; vo.inputs["Scale"].default_value = 4.2; mp = N.new("ShaderNodeMapping"); mp.inputs["Scale"].default_value = (1.5, 1.5, .7); L.new(tc.outputs["Object"], mp.inputs[0]); L.new(mp.outputs[0], vo.inputs["Vector"])
    base = mix("MULTIPLY", base, ramp(vo.outputs["Distance"], .0, (.35, .35, .35, 1), .035, (1, 1, 1, 1)), .75)
    n2 = N.new("ShaderNodeTexNoise"); n2.inputs["Scale"].default_value = 19; n2.inputs["Detail"].default_value = 6; n2.inputs["Roughness"].default_value = .75; L.new(tc.outputs["Object"], n2.inputs["Vector"])
    base = mix("MULTIPLY", base, ramp(n2.outputs[0], .34, (.42, .42, .42, 1), .60, (1, 1, 1, 1)), .7)
    g = N.new("ShaderNodeNewGeometry")
    dt = N.new("ShaderNodeVectorMath"); dt.operation = "DOT_PRODUCT"; dt.inputs[1].default_value = Vector((-.86, -.10, .50)).normalized(); L.new(g.outputs["True Normal"], dt.inputs[0])  # 면마다 명암이 확 갈리게
    base = mix("MULTIPLY", base, ramp(dt.outputs["Value"], -.1, (.10, .10, .14, 1), .85, (1, 1, 1, 1)), .95)
    c = mix("MIX", base, (*[min(1, v * .8 + .10) for v in lin(1.0)[:3]], 1), ramp(g.outputs["Pointiness"], .515, (0, 0, 0, 1), .58, (.55, .55, .55, 1)))
    d = N.new("ShaderNodeBsdfDiffuse"); d.inputs["Roughness"].default_value = 1; L.new(c, d.inputs[0]); em = N.new("ShaderNodeEmission"); em.inputs[1].default_value = glow; L.new(base, em.inputs[0]); s = N.new("ShaderNodeAddShader"); L.new(d.outputs[0], s.inputs[0]); L.new(em.outputs[0], s.inputs[1]); L.new(s.outputs[0], out.inputs["Surface"]); return m

def nz(v, sc, sd=0.0): return noise.noise(Vector(v) * sc + Vector((sd * 3.1, sd * 1.7, sd)))
def put(o, loc=(0, 0, 0), rot=(0, 0, 0), sc=1.0):
    o.matrix_world = Matrix.Translation(loc) @ Matrix.Rotation(rot[2], 4, "Z") @ Matrix.Rotation(rot[1], 4, "Y") @ Matrix.Rotation(rot[0], 4, "X") @ Matrix.Scale(sc, 4); return o
def bake(o):
    dg = bpy.context.evaluated_depsgraph_get(); bpy.context.view_layer.update(); me = bpy.data.meshes.new_from_object(o.evaluated_get(dg)); o.modifiers.clear(); o.data = me; return o

def ingot(m, sd=0, L=1.15):
    bm = bmesh.new(); w0, w1, h = .26, .165, .25
    V = [bm.verts.new((sx * (L / 2 - (.10 if z else 0)), sy * (w1 if z else w0), h if z else 0)) for z in (0, 1) for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    for f in ((0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)): bm.faces.new([V[i] for i in f])
    bmesh.ops.bevel(bm, geom=list(bm.edges), offset=.028, segments=3, profile=.6, affect="EDGES")
    bmesh.ops.subdivide_edges(bm, edges=list(bm.edges), cuts=5, use_grid_fill=True)
    for v in bm.verts:
        n = nz(v.co, 5, sd) * .006 + nz(v.co, 17, sd) * .003
        if v.co.z > h - .01 and abs(v.co.x) < .17 and abs(v.co.y) < .085: n -= .035  # 눌러 찍은 자국
        v.co += Vector((n * .5, n, n))
    me = bpy.data.meshes.new("i"); bm.to_mesh(me); bm.free(); return I.add(me, m, smooth=False)

def rope(points, r, m):
    cu = bpy.data.curves.new("r", "CURVE"); cu.dimensions = "3D"; sp = cu.splines.new("POLY"); sp.points.add(len(points) - 1)
    for q, v in zip(sp.points, points): q.co = (*v, 1)
    cu.bevel_depth = r; cu.bevel_resolution = 3; o = bpy.data.objects.new("r", cu); bpy.context.collection.objects.link(o); bpy.context.view_layer.update()
    me = bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get())); bpy.data.objects.remove(o); return I.add(me, m)
def loop(x, ry, rz, cz, r, m, n=40, sq=2.0, tw=0.0):
    pts = []
    for i in range(n + 1):
        a = 2 * P * i / n; c, s = math.cos(a), math.sin(a); k = 1 / (abs(c) ** sq + abs(s) ** sq) ** (1 / sq); pts.append((x + tw * s, ry * k * c, cz + rz * k * s))
    return rope(pts, r, m)

def rock(m, sd, r=.5, flat=.8, amp=.32):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=4, radius=r); o = bpy.context.object
    for v in o.data.vertices:
        d = v.co.normalized(); k = 1 + nz(d, 1.6, sd) * amp + abs(nz(d, 3.4, sd + 5)) * amp * .5; v.co = Vector((d.x * 1.15, d.y, d.z * flat)) * r * round(k * 9) / 9 if False else Vector((d.x * 1.15, d.y, d.z * flat)) * r * k
    mo = o.modifiers.new("d", "DECIMATE"); mo.ratio = .10; o.data.materials.append(m); return bake(o)

def spike(m, h, r, sd=0, sides=6):
    bm = bmesh.new(); random.seed(sd * 7 + 3); A = [2 * P * i / sides + random.uniform(-.12, .12) for i in range(sides)]; K = [random.uniform(.8, 1.15) for _ in A]
    rings = [[bm.verts.new((r * k * q * math.cos(a), r * k * q * math.sin(a), z)) for a, k in zip(A, K)] for q, z in ((.72, 0), (1, h * .30), (.92, h * .70))]
    tip = bm.verts.new((r * random.uniform(-.25, .25), r * random.uniform(-.25, .25), h))
    for P0, P1 in zip(rings, rings[1:]):
        for i in range(sides): bm.faces.new((P0[i], P0[(i + 1) % sides], P1[(i + 1) % sides], P1[i]))
    for i in range(sides): bm.faces.new((rings[-1][i], rings[-1][(i + 1) % sides], tip))
    bm.faces.new(rings[0][::-1]); bmesh.ops.bevel(bm, geom=list(bm.edges), offset=r * .045, segments=1, affect="EDGES")
    me = bpy.data.meshes.new("s"); bm.to_mesh(me); bm.free(); return I.add(me, m, smooth=False)

def steel(col):
    """갑옷 철과 같은 결: 면마다 명암 · 고운 때 · 옅은 긁힘(닳은 모서리는 armor_render.matte 가 얹음)"""
    m = pat("metal", col, "plain"); N, L = m.node_tree.nodes, m.node_tree.links; b = next(n for n in N if n.type == "BSDF_PRINCIPLED"); src = b.inputs["Base Color"].links[0].from_socket
    g = N.new("ShaderNodeNewGeometry"); dt = N.new("ShaderNodeVectorMath"); dt.operation = "DOT_PRODUCT"; dt.inputs[1].default_value = Vector((-.55, -.30, .78)).normalized(); L.new(g.outputs["Normal"], dt.inputs[0])
    q = N.new("ShaderNodeValToRGB"); e = q.color_ramp.elements; e[0].position, e[0].color = .05, (.20, .20, .23, 1); e[1].position, e[1].color = .95, (1.0, 1.0, 1.0, 1); L.new(dt.outputs["Value"], q.inputs[0])
    x = N.new("ShaderNodeMix"); x.data_type = "RGBA"; x.blend_type = "MULTIPLY"; f = lambda n, t: [i for i in x.inputs if i.name == n and i.type == t][0]
    f("Factor", "VALUE").default_value = .9; L.new(src, f("A", "RGBA")); L.new(q.outputs[0], f("B", "RGBA")); L.new([o for o in x.outputs if o.type == "RGBA"][0], b.inputs["Base Color"]); return m
def metal(col, st):
    m = steel(col); rp = I.mat("rope", (.33, .25, .14))
    if st == "a":
        put(ingot(m, 1), (0, -.29, 0)); put(ingot(m, 2), (.03, .29, 0), (0, 0, .04)); put(ingot(m, 3), (0, 0, .255), (0, 0, 1.30))
    elif st == "b":
        put(rock(I.mat("rock", (.27, .25, .24)), 2, .55), (0, 0, 0)); random.seed(5)
        for i in range(11):
            a = -P / 2 + random.uniform(-1.5, 1.5); z = random.uniform(-.25, .42); q = .52 * math.sqrt(max(.2, 1 - z * z * 2.2)); o = rock(m, 10 + i, random.uniform(.11, .20), .9, .5); put(o, (q * 1.1 * math.cos(a), q * math.sin(a), z), (random.random() * 6, random.random() * 6, 0))
    else:
        put(ingot(m, 4, 1.0), (0, 0, 0), (0, 0, 0), 1.0)
        for dx in (-.30, -.26, .28): loop(dx, .27, .17, .125, .02, rp, sq=5, tw=random.uniform(-.02, .02))
    return (-6, -52) if st == "a" else (8, -38)

def hide_outline(a):  # 네 발 · 목 · 꼬리가 달린 짐승 가죽
    c, z = math.cos(a), math.sin(a); body = 1 / math.sqrt((c / .43) ** 2 + (z / .66) ** 2)
    f = lambda t, w, q: w * math.exp(-abs(math.atan2(math.sin(a - t), math.cos(a - t)) / q) ** 3)
    return body + f(.72, .42, .17) + f(P - .72, .42, .17) + f(-.86, .40, .15) + f(P + .86, .40, .15) + f(P / 2, .14, .24) + f(-P / 2, .42, .055)
def leather(col, kind, st):
    m = pat("hide", col, kind); inner = I.mat("inner", (.52, .40, .27)); strap = I.mat("strap", (.21, .13, .07)); iron = I.mat("iron", (.36, .36, .38)); furry = kind in ("fur", "stripe")
    if st == "a":
        bm = bmesh.new(); n, w = 190, 26; G = []
        for i in range(n):
            t = i / (n - 1); a = t * 2.7 * 2 * P + 1.2; r = .13 + .25 * t; G.append([bm.verts.new((-.62 + 1.24 * j / w + .012 * math.sin(a * 2), r * math.cos(a) * (1 + .03 * nz((t * 9, j * .3, 0), 1)), r * math.sin(a) * (1 + .03 * nz((t * 9, j * .3, 4), 1)))) for j in range(w + 1)])
        for i in range(n - 1):
            for j in range(w): bm.faces.new((G[i][j], G[i][j + 1], G[i + 1][j + 1], G[i + 1][j]))
        me = bpy.data.meshes.new("h"); bm.to_mesh(me); bm.free(); o = I.add(me, m); o.data.materials.append(inner); s = o.modifiers.new("s", "SOLIDIFY"); s.thickness = .045; s.material_offset_rim = 1; bake(o)
        for x in (-.32, .32):
            bpy.ops.mesh.primitive_cylinder_add(radius=.405, depth=.10, rotation=(0, P / 2, 0), location=(x, 0, 0), vertices=64); bpy.context.object.data.materials.append(strap)
            bpy.ops.mesh.primitive_torus_add(major_radius=.075, minor_radius=.018, location=(x, -.42, .06), rotation=(P / 2, 0, 0), major_segments=4); bpy.context.object.data.materials.append(iron)
        return (28, -26)
    if st == "b":
        bm = bmesh.new(); na, nr = 260, 26; c = bm.verts.new((0, 0, 0)); prev = None; rings = []
        for k in range(1, nr + 1):
            ring = []
            for i in range(na):
                a = 2 * P * i / na; r = hide_outline(a) * (1 + .05 * nz((math.cos(a) * 2, math.sin(a) * 2, 0), 2.2) + (.035 * nz((a * 26, 0, 1), 1) if furry else .012 * nz((a * 14, 0, 1), 1))) * k / nr
                x, z = r * math.cos(a), r * math.sin(a); ring.append(bm.verts.new((x, .07 * nz((x, 0, z), 2.1) + .05 * r * math.sin(a * 3), z)))
            rings.append(ring)
        for i in range(na): bm.faces.new((c, rings[0][i], rings[0][(i + 1) % na]))
        for A, B in zip(rings, rings[1:]):
            for i in range(na): bm.faces.new((A[i], B[i], B[(i + 1) % na], A[(i + 1) % na]))
        me = bpy.data.meshes.new("h"); bm.to_mesh(me); bm.free(); o = I.add(me, m); o.data.materials.append(inner); s = o.modifiers.new("s", "SOLIDIFY"); s.thickness = .04; s.offset = 1; s.material_offset_rim = 1; bake(o)
        return (-8, -20)
    for i, (z, sc) in enumerate(((0, 1.0), (.16, .97), (.32, .93))):
        bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1); bmesh.ops.scale(bm, vec=(1.12 * sc, .80 * sc, .15), verts=bm.verts); bmesh.ops.bevel(bm, geom=list(bm.edges), offset=.065, segments=4, affect="EDGES"); bmesh.ops.subdivide_edges(bm, edges=list(bm.edges), cuts=6, use_grid_fill=True)
        for v in bm.verts: v.co += Vector((nz(v.co, 3, i) * .05, nz(v.co, 3, i + 4) * .05, nz(v.co, 2.4, i + 8) * .05)) + (v.normal * nz(v.co, 24, i) * .03 if furry else Vector())
        me = bpy.data.meshes.new("f"); bm.to_mesh(me); bm.free(); put(I.add(me, m), (0, 0, z), (0, 0, .05 * (i - 1)))
    for x in (-.02,): 
        bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1); bmesh.ops.scale(bm, vec=(.13, .90, .56), verts=bm.verts); bmesh.ops.bevel(bm, geom=list(bm.edges), offset=.05, segments=3, affect="EDGES"); me = bpy.data.meshes.new("t"); bm.to_mesh(me); bm.free(); put(I.add(me, strap), (x, 0, .16))
        bpy.ops.mesh.primitive_torus_add(major_radius=.10, minor_radius=.02, location=(x, -.455, .20), rotation=(P / 2, 0, 0), major_segments=4); bpy.context.object.data.materials.append(iron)
    return (0, -30)

def log(bark, ring, L, r, sd, bend=.04):
    n, w = 40, 40; bm = bmesh.new(); G = []
    for i in range(n + 1):
        x = -L / 2 + L * i / n; G.append([])
        for j in range(w):
            a = 2 * P * j / w; q = r * (1 + .10 * nz((x * 1.2, math.cos(a) * 1.5, math.sin(a) * 1.5), 1.6, sd) + .07 * abs(nz((x * .8, math.cos(a) * 7, math.sin(a) * 7), 1, sd))); G[-1].append(bm.verts.new((x, q * math.cos(a) + bend * math.sin(x * 3 + sd), q * math.sin(a))))
    for i in range(n):
        for j in range(w): bm.faces.new((G[i][j], G[i][(j + 1) % w], G[i + 1][(j + 1) % w], G[i + 1][j]))
    for g, s_ in ((G[0], 1), (G[-1], -1)): f = bm.faces.new(g[::s_][::-1]); f.material_index = 1
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces); me = bpy.data.meshes.new("l"); bm.to_mesh(me); bm.free(); o = I.add(me, bark); o.data.materials.append(ring); return o
def wood(col, kind, st):
    bark = pat("bark", col, "bark"); ring = pat("ring", tuple(min(1, c * 1.15 + .04) for c in col), "ring"); rp = I.mat("rope", (.33, .25, .14))
    if st == "a":
        put(log(bark, ring, 1.45, .20, 1), (0, -.21, 0)); put(log(bark, ring, 1.38, .19, 2), (.04, .20, 0)); put(log(bark, ring, 1.42, .19, 3), (-.03, 0, .33))
        for x in (-.34, -.30, .34, .38): loop(x, .44, .37, .13, .02, rp, sq=2.3, tw=.02)
    elif st == "b":
        put(log(bark, ring, 1.7, .17, 4, .09)); put(log(bark, ring, .55, .075, 5, .02), (.28, -.10, .26), (0, -.95, .2)); put(log(bark, ring, .36, .055, 6, .02), (-.34, -.08, .20), (0, -2.2, -.2))
    else:
        for i, (y, z) in enumerate(((-.17, 0), (.17, .01), (0, .13))):
            bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1); bmesh.ops.scale(bm, vec=(1.5 - .06 * i, .30, .11), verts=bm.verts); bmesh.ops.bevel(bm, geom=list(bm.edges), offset=.014, segments=2, affect="EDGES"); bmesh.ops.subdivide_edges(bm, edges=list(bm.edges), cuts=7, use_grid_fill=True)
            for v in bm.verts: v.co += Vector((0, 1, 1)) * nz((v.co.x * .8, v.co.y * 6, v.co.z * 6), 1.5, i) * .018
            me = bpy.data.meshes.new("p"); bm.to_mesh(me); bm.free(); put(I.add(me, pat("plank", tuple(min(1, c * 1.25 + .03) for c in col), "bark"), smooth=False), (0, y, z), (0, 0, .05 * (i - 1)))
        for x in (-.42, -.38, .42): loop(x, .36, .16, .06, .02, rp, sq=4)
    if kind == "glow":  # 세계수: 껍질 틈의 빛 + 잎
        g = crystal((.95, .72, .20), 1.0); leaf = I.mat("leaf", (.42, .55, .16)); random.seed(3)
        for i in range(7):
            x = random.uniform(-.6, .6); a = random.uniform(2.9, 5.2); yy, zz = (-.0, .0) if st == "b" else (-.0, .12); rr = .175 if st == "b" else .42
            o = spike(g, .15, .03, i, 5); put(o, (x, yy + rr * math.cos(a) * .98, zz + rr * math.sin(a) * -.6), (P / 2, P / 2, 0))
        for i, (x, y, z, q) in enumerate(((.52, -.14, .52, .5), (.44, -.16, .46, 2.2), (-.50, -.12, .38, 2.7), (.60, -.12, .44, -.3)) if st == "b" else ((.40, -.45, .34, .6), (.46, -.44, .22, -.5), (-.42, -.44, .30, 2.4))):
            bm = bmesh.new(); pts = [(0, 0), (.05, .06), (.06, .14), (.03, .22), (0, .27), (-.03, .22), (-.06, .14), (-.05, .06)]; bm.faces.new([bm.verts.new((u, .02 * math.sin(v * 12), v)) for u, v in pts]); me = bpy.data.meshes.new("lf"); bm.to_mesh(me); bm.free(); o = I.add(me, leaf, smooth=False); s = o.modifiers.new("s", "SOLIDIFY"); s.thickness = .012; bake(o); put(o, (x, y, z), (0, q, 0))
    return (34, -28)

def bone(col, st):
    m = pat("bone", col, "plain"); rp = I.mat("rope", (.33, .25, .14))
    def one(sd):
        o = I.lathe([(.02, -.74), (.13, -.72), (.17, -.62), (.12, -.48), (.085, -.25), (.075, 0), (.085, .25), (.12, .48), (.17, .62), (.13, .72), (.02, .74)], m, seg=48)
        for v in o.data.vertices:
            k = max(0, (abs(v.co.z) - .46) / .28); s_ = 1 if v.co.x > 0 else -1; v.co.x *= 1 + k * .75; v.co.z -= (1 if v.co.z > 0 else -1) * .15 * math.exp(-(v.co.x / .07) ** 2) * k; v.co += v.normal * nz(v.co, 7, sd) * .02
        return o
    if st == "a": put(one(1), (0, 0, 0), (0, .62, 0)); put(one(2), (0, .16, 0), (0, -.62, 0)); [loop_z(q, rp) for q in (-.03, .03)]
    elif st == "b": put(one(1), (0, 0, 0), (0, P / 2, 0))
    else: put(one(1), (0, -.13, 0), (0, P / 2 - .08, 0)); put(one(2), (0, .16, .06), (0, P / 2 + .10, 0)); [loop(x, .33, .18, .02, .02, rp, sq=3) for x in (-.05, 0, .05)]
    return (0 if st == "a" else 38, -20)
def loop_z(d, m):
    for s_ in (1, -1): rope([(s_ * (t * .17), -.13 - .02 * (1 - t * t), t * .17 + d) for t in [i / 8 - 1 for i in range(17)]], .02, m)
def rod(col, st):
    m = steel(col); rp = I.mat("rope", (.33, .25, .14)); iron = I.mat("dark", (.24, .20, .28))
    def one(L):
        o = I.lathe([(.02, 0), (.05, .01), (.062, .05), (.055, .12), (.052, L / 2), (.055, L - .12), (.062, L - .05), (.05, L - .01), (.02, L)], m, seg=8); I.rough(o, .012, 9, 2); o2 = I.torus(.062, .016, .16, iron); o3 = I.torus(.062, .016, L - .16, iron)
        bpy.ops.object.select_all(action="DESELECT"); [q.select_set(True) for q in (o, o2, o3)]; bpy.context.view_layer.objects.active = o; bpy.ops.object.join(); return o
    n = {"a": ((0, -.09, 0), (0, .09, 0), (0, 0, .15)), "b": ((0, 0, 0),), "c": ((0, -.08, 0), (0, .08, .03))}[st]
    for q in n: put(one(1.6), (q[0] - .8, q[1], q[2]), (0, P / 2, 0))
    if st != "b": [loop(x, .19, .19 if st == "a" else .12, .05 if st == "a" else .01, .022, rp) for x in (-.05, 0, .05)]
    return (38, -22)

def stone(g, st):
    c = STONE[g]; m = crystal(c, .03 + (9 - g) * .02); k = (9 - g) / 8; random.seed(g * 3 + 1); base = I.mat("rock", (.24, .22, .22))
    if st == "b":  # 갈아 낸 돌 하나
        bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2 if g > 3 else 3, radius=.5); o = bpy.context.object
        for v in o.data.vertices: d = v.co.normalized(); v.co = Vector((d.x * .86, d.y * .7, d.z * (1.05 + .25 * k))) * .5 * (1 + nz(d, 1.4, g) * .28)
        o.data.materials.append(m); q = o.modifiers.new("b", "BEVEL"); q.width = .014; q.segments = 1; bake(o); return (12, -20)
    n = 3 + round(k * 6); H = .62 + .45 * k
    if st == "c": put(rock(base, g, .46, .55, .4), (0, 0, -.10))
    put(spike(m, H * 1.12, .17 + .05 * k, g), (0, 0, -.12), (0, .05, 0))
    for i in range(n - 1):
        a = 2 * P * i / (n - 1) + random.uniform(-.25, .25) + .4; t = random.uniform(.38, .72); q = put(spike(m, H * random.uniform(.5, .85), .10 + .04 * k + random.uniform(0, .03), g * 11 + i), (.12 * math.cos(a), .12 * math.sin(a), -.10), (0, t, a))
    if st == "a":
        for i in range(4): a = i * 1.7; put(rock(base, 20 + i, .13, .7, .5), (.17 * math.cos(a), .17 * math.sin(a), -.10))
    return (6, -18)

def make(spec, out):
    k, _, st = spec.partition("@"); s = R.reset(); random.seed(1)
    if k.startswith("stone"): lean, yaw = stone(int(k[5:]), st)
    else:
        kind, col, p = MATS[k]; R.WEAR = .62 if kind in ("metal", "rod") else .9; lean, yaw = {"metal": lambda: metal(col, st), "leather": lambda: leather(col, p, st), "wood": lambda: wood(col, p, st), "bone": lambda: bone(col, st), "rod": lambda: rod(col, st)}[kind]()
    I.frame(s, out, k + "_" + st, lean, yaw, 14 if not k.startswith("stone") else 10, pitch_up={"metal": 26, "leather": 22, "wood": 20}.get(MATS.get(k, ("",))[0]) if not (st == "b" and not k.startswith("stone")) else None)

if __name__ == "__main__":
    os.makedirs(sys.argv[2], exist_ok=True)
    for sp in sys.argv[3:]: make(sp, sys.argv[2])
