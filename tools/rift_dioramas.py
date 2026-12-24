"""균열 유리에 비치는 풍경 — 블렌더로 실제 공간을 지어서 찍는다
  12-24 사용자 「유리에 비친 성이 아니라 그 층 균열 안에 맞게 각각 … 균열 모양새만 똑같이 하고 색깔이나 분위기는 걸맞게」
              「비칠 풍경도 우리 던전 그림체하고 맞게 해야」 → 납작한 그림(버림) 대신 던전 소품과 같은 규칙: 낡고 무광 · 가라앉은 색 · 큼직한 덩어리 · 빛나는 것은 한 군데
  블렌더 -b --factory-startup -P tools/rift_dioramas.py -- out=폴더 res=1024 spp=256 only=이름,이름 pic=벽화그림.png     (작업 공간에서는 python3 tools/rift_dioramas.py -- …)
풍경 내용은 원작 묘사(나무위키 설정/미궁 「균열」), 글이 없는 것은 이름·몬스터에 맞춤. 단위 1 = 1미터, 카메라는 -Y 에서 +Y 를 봄
큰 유리 조각이 보는 자리가 그림의 (.52, .60) 둘레라 주인공을 그 자리에 둔다
"""
import bpy, bmesh, math, random, os, sys, time
from mathutils import Vector as V, Matrix, noise
A = dict(a.split('=', 1) for a in (sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else [])); OUT = A.get('out', '/tmp/dio'); RES = int(A.get('res', 384)); SPP = int(A.get('spp', 24)); ONLY = [x for x in A.get('only', '').split(',') if x]; PIC = A.get('pic', '')
os.makedirs(OUT, exist_ok=True); TAU = math.tau; R = random.Random(1)
def rgb(*c): return tuple((x / 255) ** 2.2 for x in c) + (1,)
# ───────────────────────── 재질
class Mat:
    def __init__(s, name, tree=None):
        if tree is None: s.m = bpy.data.materials.new(name); s.m.use_nodes = True; tree = s.m.node_tree
        s.t = tree; s.t.nodes.clear()
    def n(s, kind, ins=None, **pr):
        x = s.t.nodes.new('ShaderNode' + kind); [setattr(x, k, v) for k, v in pr.items()]
        for k, v in (ins or {}).items(): s.set(x.inputs[k], v)
        return x
    def set(s, sock, v):
        if hasattr(v, 'outputs'): v = v.outputs[0]
        if hasattr(v, 'is_output'): s.t.links.new(v, sock)
        else: sock.default_value = v
    def math(s, op, a, b=0, c=0, clamp=False): return s.n('Math', {0: a, 1: b, 2: c}, operation=op, use_clamp=clamp)
    def mix(s, f, a, b, mode='MIX'): x = s.n('Mix', None, data_type='RGBA', blend_type=mode, clamp_factor=True); s.set(x.inputs[0], f); s.set(x.inputs[6], a); s.set(x.inputs[7], b); return x.outputs[2]
    def ramp(s, f, stops, interp='LINEAR'):
        x = s.n('ValToRGB', {0: f}); e = x.color_ramp; e.interpolation = interp
        while len(e.elements) < len(stops): e.elements.new(.5)
        for el, (p, c) in zip(e.elements, stops): el.position = p; el.color = c if hasattr(c, '__len__') else (c, c, c, 1)
        return x.outputs[0]
    def noise(s, scale, det=5, vec=None, rough=.55, dist=0): x = s.n('TexNoise', {'Scale': scale, 'Detail': det, 'Roughness': rough, 'Distortion': dist}); s.set(x.inputs['Vector'], vec or s.pos()); return x.outputs[0]
    def pos(s): return s.n('NewGeometry').outputs['Position']
    def out(s, sh, vol=None):
        o = s.n('OutputMaterial'); 
        if sh: s.set(o.inputs[0], sh)
        if vol: s.set(o.inputs[1], vol)
        return s.m
def stone(name, c1, c2, brick=0, bw=1.3, bh=.6, scale=.35, crack=1, wear=.5, snow=0, rough=.92, bump=.5, dirt=.75, gloss=0, mortar=.35, moss=None, metal=0, wearc=None, pic=None, picc=None, emis=None):
    s = Mat(name); big = s.noise(scale, 6); small = s.noise(scale * 9, 8, rough=.65); col = s.mix(s.ramp(big, [(.32, 0), (.68, 1)]), rgb(*c1), rgb(*c2)); col = s.mix(1, col, s.ramp(small, [(.25, .52), (.75, 1.28)]), 'MULTIPLY'); h = s.math('ADD', s.math('MULTIPLY', big, .5), s.math('MULTIPLY', small, .35))
    if crack:
        wv = s.n('VectorMath', {0: s.pos(), 1: s.n('TexNoise', {'Scale': scale * 3, 'Detail': 4}).outputs[1]}, operation='ADD'); vo = s.n('TexVoronoi', {'Vector': wv, 'Scale': scale * 1.25}, feature='DISTANCE_TO_EDGE'); ck = s.ramp(vo.outputs[0], [(0, 0), (.028, 1)]); col = s.mix(.62 * crack, col, s.mix(1, col, ck, 'MULTIPLY')); h = s.math('ADD', h, s.math('MULTIPLY', ck, .30 * crack))
    if brick:
        uv = s.n('UVMap'); wob = s.n('VectorMath', {0: uv, 1: s.n('VectorMath', {0: s.n('TexNoise', {'Scale': 1.1, 'Detail': 2}).outputs[1], 1: (.10, .07, 0)}, operation='MULTIPLY')}, operation='ADD')
        b = s.n('TexBrick', {'Vector': wob, 'Color1': (.62, .62, .62, 1), 'Color2': (1.12, 1.12, 1.12, 1), 'Mortar': (mortar * .5,) * 3 + (1,), 'Scale': 1, 'Mortar Size': .040, 'Mortar Smooth': .5, 'Brick Width': bw, 'Row Height': bh}, offset=.5); col = s.mix(brick, col, s.mix(1, col, b.outputs[0], 'MULTIPLY')); h = s.math('SUBTRACT', h, s.math('MULTIPLY', b.outputs[1], .75 * brick))
    if pic:
        im = s.n('TexImage', {'Vector': s.n('UVMap')}, image=bpy.data.images.load(pic, check_existing=True)); f = im.outputs[0]; col = s.mix(f, col, rgb(*picc)); h = s.math('SUBTRACT', h, s.math('MULTIPLY', f, 1.2))
    if moss: col = s.mix(s.ramp(s.math('ADD', s.math('MULTIPLY', s.n('SeparateXYZ', {0: s.n('NewGeometry').outputs['Normal']}).outputs[2], .55), s.math('MULTIPLY', s.noise(scale * 4, 5), .75)), [(.62, 0), (.78, 1)]), col, rgb(*moss))
    if wear:
        bv = s.n('Bevel', {'Radius': .10}, samples=4); d = s.n('VectorMath', {0: bv, 1: s.n('NewGeometry').outputs['Normal']}, operation='DOT_PRODUCT').outputs[1]; e = s.ramp(s.math('ADD', d, s.math('MULTIPLY', s.math('SUBTRACT', small, .5), .16)), [(.80, 1), (.965, 0)]); col = s.mix(s.math('MULTIPLY', e, wear), col, rgb(*wearc) if wearc else s.mix(1, col, (2.1, 2.05, 2.0, 1), 'MULTIPLY'))
    ao = s.n('AmbientOcclusion', {'Distance': 1.4}, samples=6); col = s.mix(dirt, col, s.mix(1, col, s.ramp(ao.outputs[1], [(.15, .10), (.85, 1)]), 'MULTIPLY')); ro = s.math('SUBTRACT', rough, s.math('MULTIPLY', small, gloss))
    if snow:
        nz = s.n('SeparateXYZ', {0: s.n('NewGeometry').outputs['Normal']}).outputs[2]; f = s.ramp(s.math('ADD', nz, s.math('MULTIPLY', s.math('SUBTRACT', s.noise(1.6, 5), .5), .55)), [(.62 - .25 * snow, 0), (.72 - .25 * snow, 1)]); col = s.mix(f, col, rgb(214, 224, 236)); h = s.math('ADD', h, s.math('MULTIPLY', f, .8))
    bp = s.n('Bump', {'Strength': bump, 'Distance': .16, 'Height': h}); p = s.n('BsdfPrincipled', {'Base Color': col, 'Roughness': ro, 'Metallic': metal, 'Normal': bp, 'Specular IOR Level': .35})
    if emis: s.set(p.inputs['Emission Color'], rgb(*emis[0])); s.set(p.inputs['Emission Strength'], emis[1])
    return s.out(p)
def ice(name, c1=(70, 116, 156), c2=(150, 196, 222), snow=.8, glow=None, scale=.35):
    s = Mat(name); big = s.noise(scale, 6); fine = s.noise(scale * 8, 7); wv = s.n('VectorMath', {0: s.pos(), 1: s.n('VectorMath', {0: s.n('TexNoise', {'Scale': scale * 1.8, 'Detail': 6}).outputs[1], 1: (3.2, 3.2, 3.2)}, operation='MULTIPLY')}, operation='ADD'); vo = s.n('TexVoronoi', {'Vector': wv, 'Scale': scale * 1.3}, feature='DISTANCE_TO_EDGE'); ck = s.math('MULTIPLY', s.ramp(vo.outputs[0], [(0, 1), (.018, 0)]), s.ramp(s.noise(scale * 2.2, 3), [(.45, 0), (.62, 1)])); fr = s.n('LayerWeight', {'Blend': .35}).outputs[1]
    col = s.mix(s.ramp(big, [(.3, 0), (.7, 1)]), rgb(*c1), rgb(*c2)); col = s.mix(s.math('MULTIPLY', ck, .55), col, rgb(214, 234, 246)); col = s.mix(s.math('MULTIPLY', fr, .5), col, rgb(206, 230, 244)); nz = s.n('SeparateXYZ', {0: s.n('NewGeometry').outputs['Normal']}).outputs[2]; f = s.ramp(s.math('ADD', nz, s.math('MULTIPLY', s.math('SUBTRACT', s.noise(1.6, 5), .5), .5)), [(.75 - .3 * snow, 0), (.86 - .3 * snow, 1)]) if snow else 0; col = s.mix(f, col, rgb(218, 228, 238)) if snow else col
    ao = s.n('AmbientOcclusion', {'Distance': 1.6}, samples=6); col = s.mix(.8, col, s.mix(1, col, s.ramp(ao.outputs[1], [(.1, (.10, .20, .34, 1)), (.85, 1)]), 'MULTIPLY')); bp = s.n('Bump', {'Strength': .35, 'Distance': .15, 'Height': s.math('ADD', fine, big)})
    p = s.n('BsdfPrincipled', {'Base Color': col, 'Roughness': s.mix(f, (.30, .30, .30, 1), (.85, .85, .85, 1)) if snow else .28, 'Normal': bp, 'Subsurface Weight': .25, 'Subsurface Scale': .6})
    if glow: s.set(p.inputs['Emission Color'], rgb(*glow[0])); s.set(p.inputs['Emission Strength'], glow[1])
    return s.out(p)
def wood(name, c1=(92, 66, 44), c2=(54, 38, 27)):
    s = Mat(name); uv = s.n('Mapping', {'Vector': s.n('UVMap'), 'Scale': (1.2, 9, 9)}); g = s.noise(2.2, 8, uv, .6, .8); big = s.noise(.8, 4); col = s.mix(s.ramp(g, [(.3, 0), (.7, 1)]), rgb(*c2), rgb(*c1)); col = s.mix(1, col, s.ramp(big, [(.2, .55), (.8, 1.2)]), 'MULTIPLY'); bv = s.n('Bevel', {'Radius': .05}, samples=4); d = s.n('VectorMath', {0: bv, 1: s.n('NewGeometry').outputs['Normal']}, operation='DOT_PRODUCT').outputs[1]; col = s.mix(s.math('MULTIPLY', s.ramp(d, [(.82, 1), (.97, 0)]), .45), col, rgb(150, 122, 92)); ao = s.n('AmbientOcclusion', {'Distance': .8}, samples=6); col = s.mix(.8, col, s.mix(1, col, s.ramp(ao.outputs[1], [(.1, .12), (.8, 1)]), 'MULTIPLY'))
    return s.out(s.n('BsdfPrincipled', {'Base Color': col, 'Roughness': .88, 'Normal': s.n('Bump', {'Strength': .6, 'Distance': .05, 'Height': g}), 'Specular IOR Level': .3}))
def glowm(name, col, k, core=None, trans=0):                               # 스스로 빛남. core = 정면에서 보이는 색(가장자리는 col)
    s = Mat(name); c = rgb(*col)
    if core: c = s.mix(s.n('LayerWeight', {'Blend': .45}).outputs[1], rgb(*core), rgb(*col))
    e = s.n('Emission', {'Color': c, 'Strength': k})
    return s.out(s.n('MixShader', {0: trans, 1: e, 2: s.n('BsdfTransparent')}) if trans else e)
def gem(name, col, k, core=(255, 255, 255)):                                # 빛나는 수정: 안쪽이 밝고 면마다 다르게
    s = Mat(name); g = s.noise(1.6, 3); c = s.mix(s.n('LayerWeight', {'Blend': .30}).outputs[1], rgb(*core), rgb(*col)); c = s.mix(1, c, s.ramp(g, [(.25, .35), (.75, 1.3)]), 'MULTIPLY')
    return s.out(s.n('BsdfPrincipled', {'Base Color': rgb(*col), 'Roughness': .22, 'Emission Color': c, 'Emission Strength': k, 'Specular IOR Level': .6}))
def liquid(name, col, rough=.12, sc=.6, bump=.12, emis=None, strength=0):
    s = Mat(name); m = s.n('Mapping', {'Vector': s.pos(), 'Scale': (1, .45, 1)}); h = s.noise(sc, 5, m); p = s.n('BsdfPrincipled', {'Base Color': rgb(*col), 'Roughness': rough, 'Normal': s.n('Bump', {'Strength': bump, 'Distance': .5, 'Height': h}), 'Specular IOR Level': .7})
    if emis:                                                                # 용암: 굳은 껍질 사이로 빛
        vo = s.n('TexVoronoi', {'Vector': s.n('VectorMath', {0: s.pos(), 1: s.n('TexNoise', {'Scale': .5, 'Detail': 4}).outputs[1]}, operation='ADD'), 'Scale': .42}, feature='DISTANCE_TO_EDGE'); f = s.ramp(s.math('ADD', vo.outputs[0], s.math('MULTIPLY', s.noise(1.8, 6), .22)), [(.10, 1), (.30, 0)]); s.set(p.inputs['Emission Color'], s.mix(f, rgb(*emis[0]), rgb(*emis[1]))); s.set(p.inputs['Emission Strength'], s.math('MULTIPLY', f, strength)); s.set(p.inputs['Base Color'], rgb(20, 12, 10)); s.set(p.inputs['Roughness'], .9)
    return s.out(p)
# ───────────────────────── 모양
def link(ob): bpy.context.scene.collection.objects.link(ob); return ob
def uvbox(bm):
    l = bm.loops.layers.uv.verify(); bm.normal_update()
    for f in bm.faces:
        n = f.normal; a = max(range(3), key=lambda i: abs(n[i]))
        for lo in f.loops: c = lo.vert.co; lo[l].uv = (c.x, c.y) if a == 2 else (c.y, c.z) if a == 0 else (c.x, c.z)
def put(bm, mat, name='o', smooth=None, uv=True):
    if uv: uvbox(bm)
    bm.normal_update()
    if smooth is not None:
        for f in bm.faces: f.smooth = True
        for e in bm.edges: e.smooth = not (len(e.link_faces) == 2 and e.calc_face_angle(0) > math.radians(smooth))
    me = bpy.data.meshes.new(name); bm.to_mesh(me); bm.free(); [me.materials.append(m) for m in (mat if isinstance(mat, (list, tuple)) else [mat])]; return link(bpy.data.objects.new(name, me))
def TM(c, rz=0, rx=0, ry=0): return Matrix.Translation(c) @ Matrix.Rotation(rz, 4, 'Z') @ Matrix.Rotation(rx, 4, 'X') @ Matrix.Rotation(ry, 4, 'Y')
def box(c, s, mat, rz=0, rx=0, ry=0, jit=.03, bev=.08, taper=1, grain=False):       # 가운데 바닥 기준이 아니라 한가운데 기준
    bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1)
    for v in bm.verts: k = taper if v.co.z > 0 else 1; v.co = V((v.co.x * s[0] * k, v.co.y * s[1] * k, v.co.z * s[2]))
    if bev: bmesh.ops.bevel(bm, geom=bm.edges[:], offset=min(bev, min(s) * .22), segments=1, affect='EDGES')
    for v in bm.verts: v.co += V((R.uniform(-jit, jit), R.uniform(-jit, jit), R.uniform(-jit, jit)))
    if grain:                                                              # 나뭇결은 긴 쪽을 따라
        l = bm.loops.layers.uv.verify(); ax = max(range(3), key=lambda i: s[i]); o = R.uniform(0, 50); bm.normal_update()
        for f in bm.faces:
            for lo in f.loops: q = lo.vert.co; oth = [q[i] for i in range(3) if i != ax]; lo[l].uv = (q[ax] + o, oth[0] + oth[1] * 1.7 + o)
    bmesh.ops.transform(bm, matrix=TM(c, rz, rx, ry), verts=bm.verts); return put(bm, mat, 'box', uv=not grain)
def lathe(c, prof, sides, mat, jit=.02, rot=0, tilt=(0, 0), sq=(1, 1), smooth=None, flute=0, bend=None):     # 돌려 깎은 몸 [(반지름, 높이) …]
    bm = bmesh.new(); l = bm.loops.layers.uv.verify(); rings = []; rm = max(p[0] for p in prof)
    for r, z in prof:
        ring = []
        for i in range(sides): a = i / sides * TAU + rot; q = r * (1 - flute * (i % 2)); x, y = math.cos(a) * q * sq[0] + R.uniform(-jit, jit), math.sin(a) * q * sq[1] + R.uniform(-jit, jit); o = bend(z) if bend else (0, 0); ring.append(bm.verts.new((x + o[0], y + o[1], z + R.uniform(-jit, jit) * .5)))
        rings.append(ring)
    for k in range(len(prof) - 1):
        for i in range(sides):
            j = (i + 1) % sides; f = bm.faces.new((rings[k][i], rings[k][j], rings[k + 1][j], rings[k + 1][i]))
            for lo, (u, w) in zip(f.loops, ((i, k), (i + 1, k), (i + 1, k + 1), (i, k + 1))): lo[l].uv = (u / sides * TAU * rm, prof[w][1])
    for ring, fl in ((rings[0], True), (rings[-1], False)):
        if len(set((round(v.co.x, 4), round(v.co.y, 4)) for v in ring)) > 2: f = bm.faces.new(ring[::-1] if fl else ring); [setattr(lo[l], 'uv', (lo.vert.co.x, lo.vert.co.y)) for lo in f.loops]
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=.002); bmesh.ops.transform(bm, matrix=TM(c, 0, *tilt), verts=bm.verts); return put(bm, mat, 'lathe', smooth, uv=False)
def rock(c, s, mat, seed, cuts=15, sub=4, rough=.05, rz=None, tilt=(0, 0), lo=.52, hi=.92):      # 정으로 쳐 낸 듯한 큰 돌: 공을 여러 평면으로 깎음
    r = random.Random(seed); bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=1); P = []; off = V((r.uniform(0, 99), r.uniform(0, 99), r.uniform(0, 99)))
    for _ in range(cuts): d = V((r.gauss(0, 1), r.gauss(0, 1), r.gauss(0, 1) * .7)).normalized(); P.append((d, r.uniform(lo, hi)))
    for v in bm.verts:
        p = v.co.copy()
        for d, o in P:
            k = p.dot(d) - o
            if k > 0: p -= d * k
        p += p.normalized() * (noise.noise(p * 2.2 + off) * rough + noise.noise(p * 6 + off) * rough * .4); v.co = V((p.x * s[0], p.y * s[1], p.z * s[2]))
    bmesh.ops.transform(bm, matrix=TM(c, r.uniform(0, TAU) if rz is None else rz, *tilt), verts=bm.verts); return put(bm, mat, 'rock', 24, uv=False)
def ground(mat, fn, x=(-60, 60), y=(-40, 160), nx=150, ny=180, pw=1.8):              # 앞쪽이 촘촘한 땅
    bm = bmesh.new(); g = []
    for j in range(ny + 1):
        yy = y[0] + (y[1] - y[0]) * (j / ny) ** pw; g.append([bm.verts.new((x[0] + (x[1] - x[0]) * i / nx, yy, fn(x[0] + (x[1] - x[0]) * i / nx, yy))) for i in range(nx + 1)])
    for j in range(ny):
        for i in range(nx): bm.faces.new((g[j][i], g[j][i + 1], g[j + 1][i + 1], g[j + 1][i]))
    return put(bm, mat, 'ground', 60)
def nz(x, y, s, seed=0): return noise.noise(V((x * s + seed * 7.1, y * s + 3.3 * seed, seed * 1.7)))
def tubes(paths, mat, res=2, smooth=True):                                  # 굵기가 변하는 관 여러 가닥 [[(점, 반지름) …] …]
    cu = bpy.data.curves.new('tube', 'CURVE'); cu.dimensions = '3D'; cu.bevel_depth = 1; cu.bevel_resolution = res; cu.use_fill_caps = True
    for pa in paths:
        sp = cu.splines.new('POLY'); sp.points.add(len(pa) - 1); sp.use_smooth = smooth
        for q, (p, r) in zip(sp.points, pa): q.co = (*p, 1); q.radius = r
    cu.materials.append(mat); return link(bpy.data.objects.new('tube', cu))
def tree(c, h, r0, mat, seed, dep=4, lean=(0, 0), spread=.75, twig=.012, res=1):     # 말라 비틀어진 큰 나무
    r = random.Random(seed); out = []; c = V(c)
    def br(p, d, L, w, k):
        n = 5; pa = [(p.copy(), w)]; q = p.copy(); dd = d.copy()
        for i in range(n): dd = (dd + V((r.gauss(0, .17), r.gauss(0, .17), r.gauss(.03, .10)))).normalized(); q = q + dd * L / n; pa.append((q.copy(), w * (1 - .45 * (i + 1) / n)))
        out.append(pa)
        if k <= 0 or w < twig: return
        for j in range(r.choice((2, 2, 3))): a = r.uniform(0, TAU); s = V((math.cos(a), math.sin(a), r.uniform(-.1, .6))); br(q, (dd * (1 - spread * .45) + s * spread * r.uniform(.6, 1.1)).normalized(), L * r.uniform(.60, .84), w * .55 * r.uniform(.75, 1.05), k - 1)
        for i in (2, 3, 4):
            if r.random() < .45: a = r.uniform(0, TAU); br(pa[i][0], (dd * .4 + V((math.cos(a), math.sin(a), .25))).normalized(), L * r.uniform(.35, .6), pa[i][1] * .42, k - 2)
    br(c, V((lean[0], lean[1], 1)).normalized(), h * .42, r0, dep)
    for j in range(6): a = j / 6 * TAU + r.uniform(-.4, .4); d = V((math.cos(a), math.sin(a), 0)); out.append([(c + V((0, 0, r0 * 2.0)), r0 * .75), (c + d * r0 * 1.3 + V((0, 0, r0 * .8)), r0 * .5), (c + d * r0 * r.uniform(2.6, 4) + V((0, 0, -.12)), r0 * .15)])     # 뿌리
    BR[:] = [q for pa in out if .05 < pa[0][1] < r0 * .62 for q in pa[1:]]; return tubes(out, mat, res)
BR = []                                                                       # 방금 만든 나무의 가지 점(위치, 굵기) — 불꽃을 가지에 붙일 때 씀
def shard(c, h, w, mat, seed, tilt=(0, 0), rz=0, sides=6, jit=.10):          # 육각 수정 하나
    r = random.Random(seed); bm = bmesh.new(); ang = [i / sides * TAU + r.uniform(-.2, .2) for i in range(sides)]; k = [r.uniform(.8, 1.15) for _ in range(sides)]; a = [bm.verts.new((math.cos(t) * w * q * .82, math.sin(t) * w * q * .82, 0)) for t, q in zip(ang, k)]; b = [bm.verts.new((math.cos(t) * w * q, math.sin(t) * w * q, h * r.uniform(.60, .76))) for t, q in zip(ang, k)]; tip = bm.verts.new((r.uniform(-jit, jit) * w * 2, r.uniform(-jit, jit) * w * 2, h))
    for i in range(sides): j = (i + 1) % sides; bm.faces.new((a[i], a[j], b[j], b[i])); bm.faces.new((b[i], b[j], tip))
    bm.faces.new(a[::-1]); bmesh.ops.transform(bm, matrix=TM(c, rz, *tilt), verts=bm.verts); return put(bm, mat, 'shard', uv=False)
def cluster(c, h, mat, seed, n=9, w=.16, spread=.75):
    r = random.Random(seed); shard(c, h, h * w, mat, seed)
    for i in range(n): a = i / n * TAU + r.uniform(-.3, .3); t = r.uniform(.25, 1) * spread; shard(V(c) + V((math.cos(a), math.sin(a), 0)) * h * .14, h * (1 - .55 * t) * r.uniform(.7, 1), h * w * r.uniform(.5, .85), mat, seed * 31 + i, (0, t), a)
def icicles(pts, mat, lo, hi, seed, w=.09):
    r = random.Random(seed)
    for p in pts: h = r.uniform(lo, hi); lathe(p, [(h * w * 1.2, .15), (h * w, 0), (h * w * .62, -h * .4), (h * w * .25, -h * .8), (0, -h)], 7, mat, h * .008, smooth=50)
def tower(c, r, h, mat, roofm, roof='cone', rh=2.6, sides=10, win=None, winm=None, corb=1.22, base=1.18):
    x, y, z = c; lathe(c, [(r * base, -1), (r * base, h * .03), (r * 1.02, h * .10), (r, h * .88), (r * corb, h * .93), (r * corb, h)], sides, mat, r * .018, R.uniform(0, 1))
    if roof == 'cone': lathe((x, y, z + h), [(r * 1.42, -.05 * r), (r * 1.36, .08 * r), (r * .78, r * rh * .36), (r * .34, r * rh * .70), (.02, r * rh)], sides, roofm, r * .02, R.uniform(0, 1)); lathe((x, y, z + h + r * rh * .97), [(.07 * r, 0), (.03 * r, .5 * r), (0, .8 * r)], 5, roofm, 0)
    elif roof == 'bat':
        for i in range(sides): a = (i + .5) / sides * TAU; box((x + math.cos(a) * r * corb * .92, y + math.sin(a) * r * corb * .92, z + h + r * .16), (r * .24, r * .42, r * .46), mat, a, jit=r * .02, bev=r * .04) if i % 1 == 0 else 0
    elif roof == 'spike': lathe((x, y, z + h), [(r * 1.5, -r * .2), (r * .9, r * .5), (r * .45, r * rh * .45), (.02, r * rh)], sides, roofm, r * .03); [lathe((x + math.cos(a) * r * 1.15, y + math.sin(a) * r * 1.15, z + h - r * .1), [(r * .2, 0), (r * .12, r * .6), (0, r * 1.5)], 5, roofm, .01, tilt=(-math.sin(a) * -.35, math.cos(a) * .35)) for a in [i / 5 * TAU + .3 for i in range(5)]]
    for hz, ax in (win or ()): a = -math.pi / 2 + ax; q = r * 1.0; box((x + math.cos(a) * q, y + math.sin(a) * q, z + h * hz), (r * .20, r * .30, r * .70), winm, a, jit=0, bev=0); box((x + math.cos(a) * q * 1.02, y + math.sin(a) * q * 1.02, z + h * hz - r * .42), (r * .30, r * .52, r * .14), mat, a)
def wall(a, b, h, t, mat, z=0, bat=True, bh=None):
    a, b = V((*a, 0)), V((*b, 0)); d = b - a; L = d.length; rz = math.atan2(d.y, d.x); m = (a + b) / 2; box((m.x, m.y, z + h / 2 - .5), (L, t, h + 1), mat, rz, jit=.05); bh = bh or h * .11
    if bat:
        box((m.x, m.y, z + h - bh * .2), (L, t * 1.28, bh * .4), mat, rz); n = max(3, int(L / (bh * 1.9)))
        for i in range(n): p = a + d * (i + .5) / n; box((p.x, p.y, z + h + bh * .45), (L / n * .58, t * 1.15, bh), mat, rz, jit=.04)
def arch(c, w, h, mat, rz=0, dep=.6, inner=None, bars=None, trim=.5):        # 아치문: 어두운 속 + 둘레 돌
    x, y, z = c; M = TM(c, rz); pts = [(-w / 2, 0), (-w / 2, h - w / 2)] + [(math.cos(math.pi - i / 10 * math.pi) * w / 2, h - w / 2 + math.sin(i / 10 * math.pi) * w / 2 * 1.25) for i in range(1, 10)] + [(w / 2, h - w / 2), (w / 2, 0)]
    bm = bmesh.new(); bm.faces.new([bm.verts.new((p[0], -.04, p[1])) for p in pts]); bmesh.ops.transform(bm, matrix=M, verts=bm.verts); put(bm, inner, 'arch')
    for (x0, z0), (x1, z1) in zip(pts, pts[1:]): L = math.hypot(x1 - x0, z1 - z0); a = math.atan2(z1 - z0, x1 - x0); q = M @ V(((x0 + x1) / 2 * (1 + trim * .5 / (w / 2) * .5), -dep * .3, (z0 + z1) / 2 + (trim * .25 if z0 >= h - w / 2 - .01 else 0))); box(q, (L * 1.02, dep, trim), mat, rz, ry=-a, jit=.03)
    if bars:
        for i in range(5): u = (i + .5) / 5 * w - w / 2; hh = h - w / 2 + math.sqrt(max(0, 1 - (u / (w / 2)) ** 2)) * w / 2 * 1.2; box(M @ V((u, -.18, hh / 2 + .3)), (.13, .13, hh - .3), bars, rz, jit=0, bev=.02)
        for k in range(1, 5): box(M @ V((0, -.18, h * k / 5.4)), (w * .96, .10, .12), bars, rz, jit=0, bev=.02)
def column(c, h, r, mat, broken=0, seed=0, flutes=11, cap=1.45):
    x, y, z = c; q = random.Random(seed); box((x, y, z + r * .25), (r * 3, r * 3, r * .5), mat, jit=.03); lathe((x, y, z + r * .5), [(r * 1.35, 0), (r * 1.35, r * .3), (r * 1.05, r * .55)], 16, mat, .01)
    if not broken: lathe((x, y, z + r), [(r, 0), (r * .95, h * .4), (r * .86, h - r * 2.4)], flutes * 2, mat, r * .008, flute=.07); lathe((x, y, z + h - r * 1.4), [(r * .88, 0), (r * 1.25, r * .7), (r * 1.3, r * .8)], 16, mat, .01); box((x, y, z + h - r * .35), (r * 2 * cap, r * 2 * cap, r * .5), mat, jit=.03)
    else:
        hh = h * broken; lathe((x, y, z + r), [(r, 0), (r * .96, hh * .5), (r * .94, hh * .90)], flutes * 2, mat, r * .01, flute=.07); lathe((x, y, z + r + hh * .895), [(r * .95, 0), (r * .92, r * .35), (r * .60, r * .55), (r * .05, r * .42)], 9, mat, r * .20, q.uniform(0, 1), flute=.12); lathe((x, y, z + r + hh * .46), [(r * .99, -.03), (r * 1.0, 0), (r * .99, .03)], flutes * 2, mat, 0)
        for i in range(4): a = q.uniform(0, TAU); d = r * q.uniform(2, 4); rock((x + math.cos(a) * d, y + math.sin(a) * d, z + r * .25), (r * .6, r * .5, r * .4), mat, seed * 7 + i, sub=3)
def _dark(): return bpy.data.materials.get('face') or stone('face', (22, 20, 22), (14, 13, 15), crack=0, wear=0)
def figure(c, h, mat, rz=0, seed=0, hood=True, arms='down', gemm=None, glow=None):       # 망토 두른 사람 덩어리(석상·그림자)
    M = TM(c, rz) @ Matrix.Scale(h, 4); f = lambda p: M @ V(p); b4 = lambda ob: (ob.data.transform(M), ob)[1]; q = random.Random(seed)
    b4(lathe((0, 0, 0), [(.185, 0), (.17, .10), (.125, .34), (.115, .52), (.150, .66), (.155, .74), (.085, .81), (.05, .84)], 11, mat, .008, sq=(1.15, .82), smooth=50))
    b4(lathe((0, -.005, .80), [(.055, 0), (.078, .045), (.080, .10), (.062, .155), (.02, .19)], 10, mat, .004, sq=(1, 1.1), smooth=60)); b4(rock((0, -.070, .872), (.044, .020, .054), _dark(), seed, 8, 3, rz=0)) if hood else 0; [b4(box((s_ * .019, -.092, .884), (.019, .008, .0075), glow, ry=s_ * -.25, jit=0, bev=0)) for s_ in (-1, 1)] if glow else 0
    for s in (-1, 1): b4(rock((s * .145, 0, .735), (.062, .058, .050), mat, seed + 5 + s, sub=3))
    J = {'down': [((s * .150, 0, .72), (s * .185, -.02, .55), (s * .165, -.05, .42)) for s in (-1, 1)], 'hold': [((s * .150, 0, .72), (s * .165, -.09, .58), (s * .045, -.20, .60)) for s in (-1, 1)], 'sword': [((s * .150, 0, .72), (s * .170, -.09, .56), (s * .02, -.17, .47)) for s in (-1, 1)]}[arms]
    for a, b, d in J: b4(tubes([[(V(a), .046), (V(b), .040), (V(d), .030)]], mat, 2))
    if arms == 'sword': b4(box((0, -.18, .26), (.035, .014, .52), mat, bev=.004, jit=0)); b4(box((0, -.18, .50), (.13, .025, .028), mat, bev=.004, jit=0))
    if gemm: b4(shard((0, -.215, .585), .10, .034, gemm, seed))
def bird(c, s, mat, rz=0, f=.5):
    bm = bmesh.new(); P = [(-1, .1, f * .75), (-.52, .22, f * .42), (-.12, .20, .02), (0, .52, .02), (.12, .20, .02), (.52, .22, f * .42), (1, .1, f * .75), (.50, -.12, f * .34), (.13, -.20, 0), (0, -.55, -.03), (-.13, -.20, 0), (-.50, -.12, f * .34)]; vs = [bm.verts.new(V(p) * s) for p in P]
    for i in ((0, 11, 1), (1, 11, 10, 2), (2, 10, 9, 8, 4, 3), (4, 8, 7, 5), (5, 7, 6)): bm.faces.new([vs[k] for k in i])
    bmesh.ops.transform(bm, matrix=TM(c, rz, R.uniform(-.3, .3), R.uniform(-.4, .4)), verts=bm.verts); return put(bm, mat, 'bird')
def flame(c, h, w, mat, seed):                                               # 불꽃 혀: 아래가 둥글고 끝이 휘어 뾰족
    q = random.Random(seed); lx, ly = q.uniform(-.30, .30) * h, q.uniform(-.1, .1) * h; ph = q.uniform(0, 6)
    pr = [(w * a, h * t) for t, a in ((0, .70), (.08, .95), (.18, 1), (.30, .86), (.44, .64), (.58, .44), (.72, .27), (.85, .13), (.94, .05), (1, .0))]; return lathe(c, pr, 10, mat, w * .05, q.uniform(0, 6), sq=(1, .7), smooth=80, bend=lambda z: (lx * (z / h) ** 1.8 + math.sin(z / h * 5 + ph) * w * .30 * (z / h), ly * (z / h) ** 2))
def firem(name, hot=(255, 176, 70), mid=(255, 74, 14), dark=(6, 2, 3), k=6, lo=.30, hi=.62):    # 밑은 달아오르고 위로 갈수록 새까매지는 불꽃(원작의 「흑색 불꽃」)
    s = Mat(name); z = s.n('SeparateXYZ', {0: s.n('TexCoord').outputs['Generated']}).outputs[2]; f = s.math('ADD', z, s.math('MULTIPLY', s.math('SUBTRACT', s.noise(1.7, 4), .5), .34)); fc = s.n('LayerWeight', {'Blend': .5}).outputs[1]; g = s.math('ADD', f, s.math('MULTIPLY', s.math('SUBTRACT', .55, fc), .22))
    return s.out(s.n('Emission', {'Color': s.ramp(g, [(0, rgb(*hot)), (lo, rgb(*mid)), (hi, rgb(70, 8, 5)), (min(1, hi + .16), rgb(*dark))]), 'Strength': s.ramp(g, [(0, 1), (lo, .55), (hi, .12), (1, .02)])}) if False else s.n('Emission', {'Color': s.ramp(g, [(0, rgb(*hot)), (lo, rgb(*mid)), (hi, rgb(70, 8, 5)), (min(1, hi + .16), rgb(*dark))]), 'Strength': s.math('ADD', .05, s.math('MULTIPLY', k, s.math('POWER', s.math('SUBTRACT', 1, g, clamp=True), 2.2)))}))
def flames(c, h, w, mat, seed, n=5, spread=.7):
    q = random.Random(seed)
    for i in range(n): a = q.uniform(0, TAU); d = 0 if i == 0 else w * spread * q.uniform(.7, 1.6); flame((c[0] + math.cos(a) * d, c[1] + math.sin(a) * d * .6, c[2]), h * (1 if i == 0 else q.uniform(.40, .80)), w * (1 if i == 0 else q.uniform(.5, .8)), mat, seed * 13 + i)
def gable(c, w, d, h, mat, over=.0):                                       # 삼각 지붕 덩어리(c = 처마 가운데)
    bm = bmesh.new(); P = [(-w / 2, 0), (w / 2, 0), (0, h)]; f = [bm.verts.new((x, -d / 2, z)) for x, z in P]; b = [bm.verts.new((x, d / 2, z)) for x, z in P]; bm.faces.new(f); bm.faces.new(b[::-1]); [bm.faces.new((f[j], f[i], b[i], b[j])) for i, j in ((0, 1), (1, 2), (2, 0))]; bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bmesh.ops.bevel(bm, geom=bm.edges[:], offset=min(.08, h * .1), segments=1, affect='EDGES'); bmesh.ops.translate(bm, vec=c, verts=bm.verts); return put(bm, mat, 'gable')
def tomb(c, w, h, d, mat, roofm, dark, door=None, rz=0): group(lambda: _tomb(w, h, d, mat, roofm, dark, door), TM(c, rz))
def _tomb(w, h, d, mat, roofm, dark, door):                                 # 돌무덤 집
    box((0, 0, .18), (w * 1.25, d * 1.18, .36), mat, bev=.06); box((0, 0, h / 2 + .3), (w, d, h), mat, bev=.06); box((0, 0, h + .38), (w * 1.16, d * 1.10, .26), mat, bev=.05); gable((0, 0, h + .50), w * 1.20, d * 1.14, w * .42, roofm)
    for s_ in (-1, 1): box((s_ * w * .43, -d / 2 - .06, h / 2 + .3), (w * .13, .24, h), mat, bev=.04)
    arch((0, -d / 2 - .02, .34), w * .40, h * .72, mat, 0, .30, door or dark, None, w * .09); lathe((0, -d * .5, h + .5 + w * .42), [(.10, 0), (.06, .2), (.14, .34), (0, .62)], 6, mat, .01)
def group(fn, M):                                                            # 원점에 지은 것을 통째로 옮김
    a = set(bpy.data.objects); fn(); [o.data.transform(M) for o in bpy.data.objects if o not in a and o.type in ('MESH', 'CURVE')]
def chain(a, b, sag, k, mat):
    a, b = V(a), V(b); L = (b - a).length + sag * 1.6; n = int(L / (k * 1.45)); bm = bmesh.new(); N, Q = 12, 5
    vs = [[bm.verts.new(((math.cos(i / N * TAU) * (.62 + .20 * math.cos(j / Q * TAU))) * k * 1.35, (math.sin(i / N * TAU) * (.62 + .20 * math.cos(j / Q * TAU))) * k * .85, math.sin(j / Q * TAU) * .20 * k)) for j in range(Q)] for i in range(N)]
    [bm.faces.new((vs[i][j], vs[(i + 1) % N][j], vs[(i + 1) % N][(j + 1) % Q], vs[i][(j + 1) % Q])) for i in range(N) for j in range(Q)]; me = bpy.data.meshes.new('link'); [setattr(f, 'smooth', True) for f in bm.faces]; bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(me); bm.free(); me.materials.append(mat)
    for i in range(n): t = (i + .5) / n; p = a.lerp(b, t) - V((0, 0, sag * 4 * t * (1 - t))); d = (b - a) / 1 - V((0, 0, sag * 4 * (1 - 2 * t))); o = link(bpy.data.objects.new('link', me)); o.rotation_mode = 'QUATERNION'; o.rotation_quaternion = d.to_track_quat('X', 'Z') @ Matrix.Rotation(math.pi / 2 * (i % 2), 4, 'X').to_quaternion(); o.location = p
def wing(S, E, W, tips, mem, bone, r=.16):                                  # 박쥐 날개: 어깨 S, 팔꿈치 E, 손목 W, 손가락 끝들
    S, E, W = V(S), V(E), V(W); tips = [V(t) for t in tips]; tubes([[(S, r * 1.6), (E, r * 1.25), (W, r)]] + [[(W, r * .85), (W.lerp(t, .5) + V((0, 0, (t - W).length * .05)), r * .55), (t, r * .12)] for t in tips], bone, 2)
    F = [lambda u, t=t: W.lerp(t, u) + V((0, 0, (t - W).length * .05 * 4 * u * (1 - u))) for t in tips] + [lambda u: W.lerp(S, u)]; bm = bmesh.new(); n, m = 10, 8
    for k in range(len(F) - 1):
        last = k == len(F) - 2; g = [[bm.verts.new((F[k](u) * (1 - v) + F[k + 1](u) * v) if not (last) else (F[k](u) * (1 - v) + (E if False else F[k + 1](u)) * v)) for v in [j / m for j in range(m + 1)]] for u in [i / n for i in range(n + 1)]]
        for i, row in enumerate(g):
            for j, x in enumerate(row): sg = math.sin(j / m * math.pi); x.co = W.lerp(x.co, 1 - .20 * sg * (i / n)) + V((0, .12 * sg * (i / n) * (x.co - W).length, 0))
        [bm.faces.new((g[i][j], g[i + 1][j], g[i + 1][j + 1], g[i][j + 1])) for i in range(n) for j in range(m)]
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=.002); return put(bm, mem, 'membrane', 60)
def dhead(M, k, skin, horn, eye, mouth=None, jaw=.45):                       # 용 머리: +Y 가 뒤, -Y 가 앞(주둥이)
    def go():
        rock((0, .15, 0), (.50, .62, .42), skin, 5, 12, 3, rz=0); box((0, -.72, -.02), (.58, 1.05, .34), skin, rx=.10, bev=.10, taper=.72); box((0, -.60, -.30), (.46, 1.05, .15), skin, rx=jaw, bev=.05); box((0, -1.16, .10), (.36, .22, .20), skin, bev=.06)
        for s_ in (-1, 1):
            box((s_ * .27, -.22, .22), (.22, .55, .16), skin, rz=s_ * .15, rx=.2, bev=.05); tubes([[((s_ * .28, .30, .22), .13), ((s_ * .42, .85, .52), .10), ((s_ * .46, 1.40, .62), .055), ((s_ * .38, 1.85, .95), .01)], [((s_ * .40, .25, -.02), .08), ((s_ * .66, .65, .05), .05), ((s_ * .76, .98, .22), .01)], [((s_ * .34, .10, -.22), .06), ((s_ * .52, .45, -.34), .035), ((s_ * .60, .72, -.30), .01)]], horn, 2); box((s_ * .335, -.24, .10), (.045, .20, .075), eye, rz=s_ * .15, rx=.25, jit=0, bev=0)
            for i in range(5): lathe((s_ * (.20 - i * .012), -.34 - i * .19, -.16), [(.035, 0), (0, -.15)], 5, horn, 0); lathe((s_ * .17, -.32 - i * .19, -.24 - jaw * i * .19), [(.03, 0), (0, .13)], 5, horn, 0)
        if mouth: rock((0, -.35, -.18), (.17, .42, .07), mouth, 3, 6, 3, rz=0)
    group(go, M @ Matrix.Scale(k, 4))
def scales(name, c1, c2, sc=3.2, wearc=None):
    s = Mat(name); big = s.noise(.5, 5); vo = s.n('TexVoronoi', {'Vector': s.pos(), 'Scale': sc}, feature='F1'); ed = s.n('TexVoronoi', {'Vector': s.pos(), 'Scale': sc}, feature='DISTANCE_TO_EDGE'); col = s.mix(s.ramp(big, [(.3, 0), (.7, 1)]), rgb(*c1), rgb(*c2)); col = s.mix(1, col, s.ramp(vo.outputs[1], [(0, .65), (1, 1.35)]), 'MULTIPLY'); col = s.mix(1, col, s.ramp(ed.outputs[0], [(0, .25), (.10, 1)]), 'MULTIPLY'); bv = s.n('Bevel', {'Radius': .08}, samples=4); d = s.n('VectorMath', {0: bv, 1: s.n('NewGeometry').outputs['Normal']}, operation='DOT_PRODUCT').outputs[1]; col = s.mix(s.math('MULTIPLY', s.ramp(d, [(.80, 1), (.97, 0)]), .5), col, rgb(*(wearc or (150, 96, 76)))); ao = s.n('AmbientOcclusion', {'Distance': 1.0}, samples=6); col = s.mix(.8, col, s.mix(1, col, s.ramp(ao.outputs[1], [(.1, .1), (.85, 1)]), 'MULTIPLY'))
    return s.out(s.n('BsdfPrincipled', {'Base Color': col, 'Roughness': .62, 'Normal': s.n('Bump', {'Strength': .8, 'Distance': .08, 'Height': s.ramp(ed.outputs[0], [(0, 0), (.22, 1)])}), 'Specular IOR Level': .45}))
def dragon(M, skin, mem, horn, eye, mouth=None, spread=1.0):                  # 웅크리고 앉아 날개를 편 큰 용(높이 7쯤)
    def go():
        Sx = [((-6.3, -1.9, .55), .05), ((-5.9, -.4, .42), .20), ((-4.7, .9, .60), .40), ((-3.0, 1.5, 1.4), .70), ((-1.3, 1.1, 2.5), 1.12), ((-.1, .5, 3.2), 1.22), ((.75, -.05, 3.9), 1.22), ((1.25, -.5, 4.85), .86), ((1.35, -.95, 5.9), .62), ((1.0, -1.5, 6.75), .54), ((.45, -2.05, 7.15), .50)]
        pts = [V(p) for p, _ in Sx]; rs = [q for _, q in Sx]; fine = []
        for i in range(len(pts) - 1):
            p0, p1, p2, p3 = pts[max(0, i - 1)], pts[i], pts[i + 1], pts[min(len(pts) - 1, i + 2)]
            for t in (0, .25, .5, .75): fine.append((((p1 * 2) + (p2 - p0) * t + (p0 * 2 - p1 * 5 + p2 * 4 - p3) * t * t + (p1 * 3 - p0 - p2 * 3 + p3) * t ** 3) * .5, rs[i] + (rs[i + 1] - rs[i]) * t))
        fine.append((pts[-1], rs[-1])); tubes([fine], skin, 5)
        for i in range(3, len(fine) - 1, 1):                                # 등 가시
            p, q = fine[i]; d = (fine[i + 1][0] - fine[i - 1][0]).normalized(); up = (V((0, 0, 1)) - d * d.z).normalized() if abs(d.z) < .95 else V((.2, 1, 0)).normalized(); up = (up + V((.12, .30, 0)) * (1 if i > 26 else 0)).normalized(); h_ = .28 + q * .42; ob = lathe((0, 0, 0), [(q * .22, -.1), (q * .13, h_ * .5), (0, h_)], 5, horn, .01); ob.data.transform(Matrix.Translation(p + up * q * .90) @ (up * .8 - d * .5).to_track_quat('Z', 'Y').to_matrix().to_4x4())
        for sx in (-1, 1):
            tubes([[((.65 + sx * .85, -.1, 3.7), .62), ((.75 + sx * 1.35, -.9, 2.3), .46), ((.65 + sx * 1.30, -1.35, .95), .33), ((.65 + sx * 1.35, -1.75, .28), .30)]], skin, 4); tubes([[((-1.1 + sx * .7, .8, 2.3), .95), ((-.7 + sx * 1.55, -.3, 1.9), .62), ((-1.1 + sx * 1.7, .5, .75), .34), ((-1.0 + sx * 1.8, -.5, .25), .28)]], skin, 4)
            for bx, by in ((.65 + sx * 1.35, -1.75), (-1.0 + sx * 1.8, -.5)): [tubes([[((bx + j * .20, by - .10, .26), .13), ((bx + j * .28, by - .50, .22), .10), ((bx + j * .32, by - .82, .02), .01)]], horn, 2) for j in (-1, 0, 1)]
            k = spread; wing((.55 + sx * .7, .35, 4.7), (.55 + sx * 2.7 * k, 1.1, 6.7), (.55 + sx * 3.9 * k, .8, 9.0), [(.55 + sx * 7.6 * k, 1.6, 10.6), (.55 + sx * 8.6 * k, 1.9, 7.6), (.55 + sx * 7.6 * k, 1.9, 5.0), (.55 + sx * 5.2 * k, 1.6, 3.5)], mem, skin, .20)
        dhead(Matrix.Translation((.10, -2.45, 7.20)) @ Matrix.Rotation(-.42, 4, 'Z') @ Matrix.Rotation(.20, 4, 'X'), 1.12, skin, horn, eye, mouth)
    group(go, M)
def wyvern(M, skin, mem, horn, eye, flap=.6):                                # 나는 와이번: -Y 로 날아감
    def go():
        Sx = [((.3, 4.6, .3), .03), ((.1, 3.4, .0), .12), ((0, 2.1, .05), .24), ((0, .9, .1), .46), ((0, 0, .15), .58), ((0, -.8, .30), .46), ((0, -1.6, .62), .27), ((0, -2.2, .72), .24)]; tubes([[(V(p), q) for p, q in Sx]], skin, 4); dhead(Matrix.Translation((0, -2.45, .72)) @ Matrix.Rotation(.15, 4, 'X'), .50, skin, horn, eye, None, .3)
        for sx in (-1, 1): z = flap; wing((sx * .4, -.35, .35), (sx * 1.7, -.75, .35 + z * 1.2), (sx * 2.7, -.95, .4 + z * 2.2), [(sx * 5.6, .1, .3 + z * 2.9), (sx * 5.2, 1.5, .2 + z * 1.9), (sx * 3.9, 2.3, .1 + z * 1.0), (sx * 2.0, 2.0, .1 + z * .3)], mem, skin, .10); tubes([[((sx * .3, .7, -.2), .20), ((sx * .42, 1.2, -.55), .11), ((sx * .42, 1.6, -.62), .02)]], skin, 2)
        bm = bmesh.new(); bm.faces.new([bm.verts.new(p) for p in ((.3, 4.4, .3), (.65, 4.9, .32), (.32, 5.6, .35), (0, 4.95, .32))]); put(bm, mem, 'spade')
    group(go, M)
def giant(c, h, mat, eye, rz=0, seed=0):                                     # 외눈 거인: 바위 덩이 몸
    def go():
        rock((0, 0, .63), (.205, .135, .165), mat, seed + 1, 14, rz=0); rock((0, .01, .47), (.150, .115, .110), mat, seed + 2, 12, rz=0); rock((0, -.055, .815), (.068, .074, .078), mat, seed + 3, 12, rz=0); box((0, -.128, .822), (.050, .012, .018), eye, jit=0, bev=0)
        for s_ in (-1, 1): rock((s_ * .205, 0, .715), (.088, .088, .080), mat, seed + 5 + s_, 10, 3); tubes([[((s_ * .215, 0, .70), .062), ((s_ * .275, -.02, .53), .052), ((s_ * .280, -.07, .36), .058)]], mat, 3); rock((s_ * .285, -.085, .30), (.060, .055, .062), mat, seed + 8 + s_, 10, 3); tubes([[((s_ * .085, 0, .42), .080), ((s_ * .115, -.03, .24), .066), ((s_ * .115, .0, .06), .058)]], mat, 3); rock((s_ * .118, -.04, .03), (.066, .100, .036), mat, seed + 12 + s_, 10, 3); tubes([[((s_ * .040, -.01, .885), .020), ((s_ * .095, .0, .94), .013), ((s_ * .100, -.02, 1.0), .002)]], mat, 2)
        tubes([[((.300, -.10, .40), .018), ((.330, -.16, .22), .026), ((.365, -.23, .0), .060)]], mat, 3)
    group(go, TM(c, rz) @ Matrix.Scale(h, 4))
def palm(c, h, lean, mat, leaf, seed):
    q = random.Random(seed); x, y, z = c; top = V((x + lean[0] * h, y + lean[1] * h, z + h)); tubes([[(V(c).lerp(top, t) + V((-lean[0] * h * .35 * math.sin(t * math.pi), 0, 0)), h * (.040 - .018 * t) * (1.10 if i % 2 else .92)) for i, t in enumerate([i / 13 for i in range(14)])]], mat, 2, False)
    for i in range(10):
        a = i / 10 * TAU + q.uniform(-.2, .2); L = h * q.uniform(.40, .56); d = V((math.cos(a), math.sin(a), 0)); sd = V((-d.y, d.x, 0)); bm = bmesh.new(); n = 12; rows = []; up = q.uniform(.15, .45)
        for k in range(n + 1): t = k / n; p = top + d * L * t + V((0, 0, L * (up * t * 1.6 - (.55 + up) * t * t * 1.25))); w = L * .13 * math.sin(math.pi * min(1, .10 + t * .92)) * (1 if k % 2 else .62) + .004; rows.append([bm.verts.new(p - sd * w - V((0, 0, w * .55))), bm.verts.new(p), bm.verts.new(p + sd * w - V((0, 0, w * .55)))])
        [bm.faces.new((rows[k][j], rows[k + 1][j], rows[k + 1][j + 1], rows[k][j + 1])) for k in range(n) for j in (0, 1)]; put(bm, leaf, 'leaf')
    [rock(top + V((math.cos(j * 2.1) * h * .03, math.sin(j * 2.1) * h * .03, -h * .02)), (h * .020,) * 3, mat, seed + j, 8, 2) for j in range(3)]
def coins(fn, n, mats, rad=.13, seed=1, area_=((-6, 6), (-6, 6)), keep=None):  # 언덕 fn(x, y) 위에 동전을 흩음
    q = random.Random(seed); ms = []
    for m in mats: ob = lathe((0, 0, 0), [(rad * .90, -rad * .11), (rad, -rad * .07), (rad, rad * .07), (rad * .90, rad * .11), (rad * .72, rad * .07), (rad * .68, rad * .10)], 12, m, 0); ms.append(ob.data); bpy.data.objects.remove(ob)
    for _ in range(n):
        x, y = q.uniform(*area_[0]), q.uniform(*area_[1])
        if keep and not keep(x, y): continue
        e = .15; nn = V((fn(x - e, y) - fn(x + e, y), fn(x, y - e) - fn(x, y + e), 2 * e)).normalized(); nn = (nn + V((q.gauss(0, .32), q.gauss(0, .32), 0))).normalized(); o = link(bpy.data.objects.new('coin', q.choice(ms))); o.location = (x, y, fn(x, y) + q.uniform(0, rad * .5)); o.rotation_mode = 'QUATERNION'; o.rotation_quaternion = nn.to_track_quat('Z', 'Y')
def chest(c, k, wd, irn, rz=0, open_=1.0):
    def go():
        box((0, 0, .42), (1.9, 1.15, .84), wd, bev=.05, grain=True); [box((s_ * .62, 0, .43), (.16, 1.22, .90), irn, bev=.03) for s_ in (-1, 0, 1)]; box((0, -.62, .72), (.36, .10, .34), irn, bev=.03); [box((0, s_ * .56, .82), (1.96, .10, .12), irn, bev=.02) for s_ in (-1, 1)]
        def lid(): lathe((0, 0, 0), [(.60, -.95), (.60, .95)], 12, wd, 0); [lathe((0, 0, 0), [(.635, s_ * .62 - .08), (.635, s_ * .62 + .08)], 12, irn, 0) for s_ in (-1, 0, 1)]
        group(lid, Matrix.Translation((0, .58, .95)) @ Matrix.Rotation(open_, 4, 'X') @ Matrix.Translation((0, -.42, .10)) @ Matrix.Rotation(math.pi / 2, 4, 'Y'))
    group(go, TM(c, rz) @ Matrix.Scale(k, 4))
def dots(n, mat, box_, lo, hi, seed=1, streak=None):                          # 눈·불티·티끌
    q = random.Random(seed)
    for _ in range(n):
        bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=2, radius=q.uniform(lo, hi))
        if streak: d = V(streak); [setattr(v, 'co', v.co * .6 + d * d.normalized().dot(v.co) / hi) for v in bm.verts]
        bmesh.ops.translate(bm, vec=V([q.uniform(*b) for b in box_]), verts=bm.verts); put(bm, mat, 'dot', uv=False)
def ring(c, R0, r, mat, tilt=0, n=64): tubes([[(V((math.cos(i / n * TAU) * R0, math.sin(i / n * TAU) * R0 * math.cos(tilt), math.sin(i / n * TAU) * R0 * math.sin(tilt))) + V(c), r) for i in range(n + 1)]], mat, 2)
# ───────────────────────── 하늘·빛·찍기
def world(stops, amb=.35, cloud=None, glow=None, stars=0, amb_col=None):         # stops: (높이 0~1, 색). cloud: (색, 낮은 문턱, 높은 문턱, 세기, 크기) 목록. glow: (방향, 색, 날카로움, 세기)
    w = bpy.data.worlds.new('w'); bpy.context.scene.world = w; w.use_nodes = True; s = Mat('w', w.node_tree); d = s.n('NewGeometry').outputs['Incoming']; d = s.n('VectorMath', {0: d, 1: (-1, -1, -1)}, operation='MULTIPLY').outputs[0]; z = s.n('SeparateXYZ', {0: d}).outputs[2]; col = s.ramp(z, [(p, rgb(*c)) for p, c in stops])
    for c, lo, hi, k, sc in cloud or ():
        m = s.n('Mapping', {'Vector': d, 'Scale': (sc, sc, sc * 3.2)}); f = s.ramp(s.noise(1.9, 8, m, .60, .9), [(lo, 0), (hi, 1)]); col = s.mix(s.math('MULTIPLY', f, k), col, rgb(*c))
    if glow:
        for g in glow if isinstance(glow, list) else [glow]: q = s.n('VectorMath', {0: d, 1: V(g[0]).normalized()}, operation='DOT_PRODUCT').outputs[1]; f = s.math('POWER', s.math('MAXIMUM', q, 0), g[2]); col = s.mix(s.math('MULTIPLY', f, g[3]), col, rgb(*g[1]), 'ADD')
    if stars: vo = s.n('TexVoronoi', {'Vector': d, 'Scale': 95}); f = s.ramp(vo.outputs[0], [(0, 1), (.055, 0)]); tw = s.ramp(s.n('TexNoise', {'Vector': d, 'Scale': 40}).outputs[0], [(.45, 0), (.62, 1)]); col = s.mix(1, col, s.mix(1, s.mix(1, f, tw, 'MULTIPLY'), (stars, stars, stars * 1.1, 1), 'MULTIPLY'), 'ADD')
    cam = s.n('LightPath').outputs[0]; bg1 = s.n('Background', {'Color': col, 'Strength': 1}); bg2 = s.n('Background', {'Color': rgb(*amb_col) if amb_col else col, 'Strength': amb}); s.set(s.n('OutputWorld').inputs[0], s.n('MixShader', {0: cam, 1: bg2, 2: bg1}))
def fog(den, col, box_=((-90, 90), (-60, 170), (-4, 60)), an=.35, name='fog'):
    s = Mat(name); m = s.out(None, s.n('VolumeScatter', {'Color': rgb(*col), 'Density': den, 'Anisotropy': an})); (x0, x1), (y0, y1), (z0, z1) = box_; bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1); [setattr(v, 'co', V((x0 + (x1 - x0) * (v.co.x + .5), y0 + (y1 - y0) * (v.co.y + .5), z0 + (z1 - z0) * (v.co.z + .5)))) for v in bm.verts]; return put(bm, m, name)
def sun(d, col, k, size=.02): l = bpy.data.lights.new('sun', 'SUN'); l.color = rgb(*col)[:3]; l.energy = k; l.angle = size; o = link(bpy.data.objects.new('sun', l)); o.rotation_mode = 'QUATERNION'; o.rotation_quaternion = V(d).normalized().to_track_quat('-Z', 'Y'); return o
def lamp(c, col, k, r=.3): l = bpy.data.lights.new('pt', 'POINT'); l.color = rgb(*col)[:3]; l.energy = k; l.shadow_soft_size = r; o = link(bpy.data.objects.new('pt', l)); o.location = c; return o
def spot(c, to, col, k, ang=.6, blend=.6, r=.4): l = bpy.data.lights.new('sp', 'SPOT'); l.color = rgb(*col)[:3]; l.energy = k; l.spot_size = ang; l.spot_blend = blend; l.shadow_soft_size = r; o = link(bpy.data.objects.new('sp', l)); o.location = c; o.rotation_mode = 'QUATERNION'; o.rotation_quaternion = (V(to) - V(c)).to_track_quat('-Z', 'Y'); return o
def area(c, to, col, k, s=6): l = bpy.data.lights.new('ar', 'AREA'); l.color = rgb(*col)[:3]; l.energy = k; l.size = s; o = link(bpy.data.objects.new('ar', l)); o.location = c; o.rotation_mode = 'QUATERNION'; o.rotation_quaternion = (V(to) - V(c)).to_track_quat('-Z', 'Y'); o.visible_camera = False; return o
def camera(c, to, fov=50): k = bpy.data.cameras.new('cam'); k.angle = math.radians(fov); k.clip_end = 900; o = link(bpy.data.objects.new('cam', k)); o.location = c; o.rotation_mode = 'QUATERNION'; o.rotation_quaternion = (V(to) - V(c)).to_track_quat('-Z', 'Y'); bpy.context.scene.camera = o
def coffin(c, k, mat, trim, rz=0):                                           # 각진 관(세워 둠)
    P = [(-.52, 0), (.52, 0), (.98, 2.55), (.60, 3.80), (-.60, 3.80), (-.98, 2.55)]; M = TM(c, rz) @ Matrix.Scale(k, 4)
    for sc, y0, y1, m in ((1.0, .0, .62, mat), (1.10, .10, .30, trim), (.84, -.10, .05, mat)):
        bm = bmesh.new(); q = [((x * sc), 1.9 + (z - 1.9) * (sc * .5 + .5)) for x, z in P]; f = [bm.verts.new((x, y0, z)) for x, z in q]; b = [bm.verts.new((x, y1, z)) for x, z in q]; bm.faces.new(f); bm.faces.new(b[::-1]); [bm.faces.new((f[j], f[i], b[i], b[j])) for i, j in ((i, (i + 1) % 6) for i in range(6))]
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bmesh.ops.bevel(bm, geom=bm.edges[:], offset=.05, segments=1, affect='EDGES'); bmesh.ops.transform(bm, matrix=M, verts=bm.verts); put(bm, mat if m is None else m, 'coffin')
SCENES = {}
def scene(f): SCENES[f.__name__] = f; return f
def setup():
    global R
    R = random.Random(7); bpy.ops.wm.read_factory_settings(use_empty=True); s = bpy.context.scene; s.render.engine = 'CYCLES'; c = s.cycles; c.samples = SPP; c.use_denoising = True; c.denoiser = 'OPENIMAGEDENOISE'; c.volume_bounces = 1; c.max_bounces = 6; c.diffuse_bounces = 3; c.glossy_bounces = 3; c.sample_clamp_indirect = 6; c.use_adaptive_sampling = True; c.adaptive_threshold = .02
    s.render.resolution_x = s.render.resolution_y = RES; s.render.image_settings.file_format = 'PNG'; s.render.image_settings.color_depth = '16'; s.view_settings.view_transform = 'AgX'
    for lk in ('AgX - Medium High Contrast', 'Medium High Contrast'):
        try: s.view_settings.look = lk; break
        except Exception: pass
    try:
        p = bpy.context.preferences.addons['cycles'].preferences; p.compute_device_type = 'OPTIX'; p.refresh_devices(); ok = False
        for d in p.devices: d.use = d.type == 'OPTIX'; ok = ok or d.use
        if ok: c.device = 'GPU'
    except Exception as e: print('gpu', e)
def shoot(name, ex=0): s = bpy.context.scene; s.view_settings.exposure = ex; s.render.filepath = f'{OUT}/{name}.png'; t = time.time(); bpy.ops.render.render(write_still=True); print('SHOT', name, s.cycles.device, round(time.time() - t, 1), 's', flush=True)
# ───────────────────────── 1층
@scene
def BLOODCASTLE():                                                      # 원작: 붉은 하늘, 그 위를 나는 까마귀 떼, 저 멀리 흑빛의 성채. 해자엔 시뻘건 핏물, 도개교
    st = stone('st', (62, 52, 52), (40, 34, 37), 1, 1.5, .72, wear=.55); rf = stone('rf', (46, 30, 34), (30, 21, 26), .8, .9, .5, wear=.4); rk = stone('rk', (70, 56, 54), (44, 36, 37)); so = stone('so', (66, 46, 42), (42, 30, 30), crack=.4); blk = stone('blk', (10, 6, 8), (6, 4, 5), crack=0, wear=0); irn = stone('irn', (44, 38, 38), (28, 24, 25), crack=0, metal=.6, rough=.6); lit = glowm('lit', (226, 60, 34), 1.6); wd = wood('wd', (84, 58, 44), (46, 31, 25)); crow = stone('crow', (14, 10, 12), (10, 7, 9), crack=0, wear=0)
    ground(so, lambda x, y: (-2.6 if 1.5 < y + nz(x, 0, .12) * 2 < 10 else 0) + nz(x, y, .09) * .9 + max(0, abs(x) - 26) * .16 + (y > 40) * (y - 40) * .06, y=(-44, 160)); box((0, 5, -1.5), (150, 16, .1), liquid('blood', (112, 8, 12), .10, .5, .10), jit=0, bev=0)
    for s in (-1, 1): tower((s * 5.0, 12, 0), 3.0, 15.5, st, rf, 'cone', 2.7, win=[(.52, 0), (.74, s * -.3)], winm=blk); tower((s * 17.5, 13, 0), 2.7, 13, st, rf, 'bat', win=[(.62, 0)], winm=blk); tower((s * 29, 16, 0), 3.2, 12, st, rf, 'cone', 2.5, win=[(.6, 0)], winm=blk); wall((s * 7, 12.4), (s * 16, 13), 9, 2, st); wall((s * 19, 13), (s * 28, 16), 8.6, 2, st)
    wall((-3.4, 11.6), (3.4, 11.6), 11.5, 2.6, st); arch((0, 10.2, 0), 4.2, 6.8, st, 0, .9, blk, irn, .75); [box((x, 9.95, 9.3), (.42, .3, 1.5), lit, jit=0, bev=0) for x in (-.9, 0, .9)]; box((0, 9.8, 8.35), (3.0, .5, .3), st)
    box((0, 30, 10), (13, 13, 22), st, jit=.1, bev=.3); wall((-7, 23.4), (7, 23.4), 21.5, 1.2, st, bh=1.6)
    for x, y, r, h, k in ((-7, 24, 1.8, 27, 3.4), (7, 24, 1.8, 25, 3.4), (0, 31, 3.7, 33, 2.9), (-14, 29, 2.3, 24, 3.2), (14.5, 31, 2.4, 26, 3.2), (-22, 34, 2.0, 19, 3.2), (23, 35, 2.1, 20, 3.0)): tower((x, y, 0), r, h, st, rf, 'cone', k, win=[(.80, 0), (.62, .2)], winm=blk)
    for x, z in ((-2.8, 14.5), (2.8, 14.5), (0, 17.6)): box((x, 23.35, z), (1.0, .3, 2.6), lit if x == 0 else blk, jit=0, bev=0)
    box((0, 2.5, -.15), (4.4, 15, .5), wd, jit=.03); [box((0, -4.5 + i * .95, .14), (4.7, .80, .16), wd, R.uniform(-.02, .02), jit=.03) for i in range(16)]
    for s in (-1, 1): tubes([[((s * 2.1, 9.6, 6.6), .11), ((s * 2.1, 3, 3.0), .11), ((s * 2.1, -3, .3), .11)]], irn)
    for i in range(34): x = R.choice((-1, 1)) * R.uniform(3.6, 30); y = R.uniform(-24, 0) if i % 3 else R.uniform(9.5, 11); k = R.uniform(.4, 1.6) * (1 if abs(x) > 7 else .5); rock((x, y, k * .15), (k * 1.2, k, k * .85), rk, 100 + i, sub=3)
    for x, y, h in ((-11, -10, 9), (13, -6, 10), (-22, 0, 9)): tree((x, y, 0), h, .34, stone('bk', (48, 38, 38), (30, 24, 26), scale=1), int(abs(x) * 7), lean=(-.15 if x > 0 else .15, 0))
    for i in range(46): bird((R.uniform(-34, 34), R.uniform(0, 50), R.uniform(17, 42)), R.uniform(.45, .85), crow, R.uniform(0, 6), R.uniform(.1, .9))
    for x, y, z, k in ((-8.5, -14, 9.4, .75), (7.5, -12, 10.5, .7), (-3, -10, 13.6, .55), (11.5, -6, 15, .7)): bird((x, y, z), k, crow, R.uniform(0, 6), R.uniform(.3, .9))
    world([(0, (112, 44, 40)), (.05, (150, 62, 52)), (.18, (112, 40, 40)), (.45, (56, 22, 26)), (1, (26, 12, 16))], 1.0, [((30, 10, 14), .44, .62, .95, 1.5), ((176, 66, 52), .60, .80, .40, 2.4)], ((.12, 1, .16), (230, 96, 64), 30, .55)); sun((-.55, -1, -.34), (232, 128, 100), 2.4); sun((.62, 1, -.70), (214, 190, 190), 3.6, .25); lamp((0, 8.3, 9.3), (255, 90, 56), 120); area((0, -26, 9), (0, 6, 2), (220, 186, 180), 5200, 16)
    fog(.0040, (156, 118, 112)); camera((1.6, -36, 6.4), (0, 10, 11.6), 53); shoot('BLOODCASTLE', .55)
@scene
def GLACIERCAVE():                                                      # 원작: 얼어붙은 설산 위에 눈송이, 얼음에 반사된 햇빛, 호수 지대가 끝나고 땅속으로 난 수상한 굴
    ic = ice('ic'); dk = ice('dk', (34, 66, 104), (76, 122, 160), .5); mt = stone('mt', (96, 108, 126), (66, 78, 98), snow=1.0, scale=.12); sn = stone('sn', (206, 216, 228), (180, 194, 212), crack=0, wear=0, dirt=.5, bump=.35); lk = ice('lk', (92, 140, 172), (150, 190, 212), 0, scale=.22); bl = glowm('bl', (70, 170, 255), 3)
    ground(sn, lambda x, y: nz(x, y, .10) * .8 + nz(x, y, .35) * .16 + max(0, abs(x) - 8) * .12 - .9 * math.exp(-(x / 8.5) ** 2 - ((y + 8) / 7.5) ** 2), y=(-27, 150)); box((0, -8, -.42), (22, 18, .1), lk, jit=0, bev=0)
    for i, (x, y, sx, sy, sz) in enumerate(((-8.5, 9, 6.4, 5, 9.5), (8.8, 9.5, 6.2, 5, 9), (-15.5, 8, 5.5, 5, 7), (16, 9, 5.8, 5, 7.5), (0, 17, 10, 4, 15.5), (-6.6, 9.6, 3.0, 3.4, 8.6), (7.0, 10, 3.0, 3.4, 8.2), (-23, 12, 7, 6, 9), (24, 13, 7, 6, 9.5))): rock((x, y, sz * .42), (sx, sy, sz * .72), ic if i % 3 else dk, 40 + i, 18)
    rock((0, 9.4, 8.1), (7.4, 3.6, 2.5), ic, 77, 16, rz=0); hole = stone('hole', (16, 30, 50), (9, 18, 34), crack=0, wear=0); [rock((s_ * (4.6 - i * .55), 11 + i * 2.6, 2.4), (1.5, 2.0, 4.4), dk, 90 + i * 2 + (s_ > 0), 14, rz=0) for s_ in (-1, 1) for i in range(3)]; rock((0, 13.5, 6.6), (5, 5, 1.6), dk, 98, 14, rz=0); box((0, 19, 3), (12, .4, 9), hole, jit=0, bev=0); lamp((0, 15.5, 2.2), (70, 165, 255), 1500, 1.0); lamp((0, 9.0, .9), (110, 190, 255), 120, .6)
    icicles([(x, 6.5 + abs(x) * .10, 6.35 - abs(x) * .10) for x in [-3.9 + i * .43 for i in range(19)]], ic, .7, 2.9, 5, .10)
    for x, y, h, w, tx, a in ((-6.4, -6, 6.2, .75, .30, 3.0), (-7.8, -7.5, 4.6, .62, .42, 2.6), (-5.4, -4, 3.2, .45, .35, 3.6), (7.0, -5, 6.8, .8, .26, .2), (8.4, -7, 4.8, .62, .44, -.2), (5.8, -3, 3.0, .42, .35, .5), (-10.5, -3, 5.2, .8, .2, 2.8), (10.8, -2, 5.6, .8, .22, .1)): shard((x, y, -.5), h, w, ic, int(h * 10), (0, tx), a)
    for i in range(12): a = i / 12 * 5 - 2.5; rock((a * 26 + R.uniform(-6, 6), 92 + R.uniform(-10, 24), 6), (17, 14, R.uniform(24, 42)), mt, 200 + i, 20, rz=R.uniform(0, 6))
    for i in range(30): x = R.uniform(-16, 16); y = R.uniform(-22, 4); k = R.uniform(.2, .75); rock((x, y, .0), (k * 1.3, k, k * .7), ic if i % 2 else sn, 300 + i, sub=3) if abs(x) > 3.2 else 0
    dots(190, glowm('fl', (235, 244, 255), 1.3), ((-15, 15), (-16, 8), (0, 17)), .018, .045, 3)
    world([(0, (166, 190, 210)), (.08, (142, 172, 198)), (.30, (78, 112, 150)), (1, (32, 56, 92))], .8, [((226, 234, 242), .46, .72, .85, 1.3)], ((.35, 1, .42), (255, 246, 226), 90, 1.4)); sun((-.62, .55, -.50), (255, 236, 206), 3.4, .03); fog(.0045, (196, 216, 236)); camera((.8, -21.5, 3.2), (.1, 8, 5.0), 50); shoot('GLACIERCAVE', -.05)
@scene
def GREENMINE():                                                        # 원작: 바닥에 철로, 주변에 나무 폐자재, 음산한 갱도, 초록색 보석
    rk = stone('rk', (74, 74, 64), (46, 48, 43), scale=.55, bump=.8); wd = wood('wd', (104, 78, 52), (58, 42, 30)); st = stone('st', (88, 82, 78), (62, 52, 46), crack=0, metal=.7, rough=.5, scale=1.5); gm = gem('gm', (22, 132, 58), .62, (96, 206, 112)); gd = gem('gd', (20, 96, 48), .22, (70, 164, 90)); so = stone('so', (62, 56, 46), (40, 37, 32), scale=.8, crack=.3); ln = glowm('ln', (255, 176, 80), 14)
    ground(so, lambda x, y: nz(x, y, .7) * .10 + nz(x, y, .22) * .16 + max(0, abs(x) - 1.9) ** 1.5 * .28, x=(-6, 6), y=(-9, 60), nx=70, ny=170)
    for j in range(17):                                                 # 굴 벽: 쳐 낸 바위를 아치로 둘러 쌓음
        y = -8 + j * 2.6 + max(0, j - 10) * 1.2
        for i in range(9): a = (i - 4) / 4 * 1.62; q = R.uniform(4.55, 5.1); rock((math.sin(a) * q, y + R.uniform(-.8, .8), 1.9 + math.cos(a) * q * .82), (1.75, 1.95, 1.65), rk, j * 20 + i, 13, 3, .06)
    for j, y in enumerate((-4.6, .2, 5.0, 9.8, 14.6, 19.4, 24.2)):
        w = 2.65; hh = 4.0 + R.uniform(-.1, .1)
        for s in (-1, 1): box((s * w, y, hh / 2 - .1), (.46, .46, hh + .3), wd, rx=R.uniform(-.03, .03), ry=s * -.055, grain=True); box((s * (w - .62), y, hh - .62), (.24, .26, 1.75), wd, ry=s * .80, grain=True); box((s * w, y, .15), (.8, .8, .35), rk)
        box((0, y, hh + .16), (6.7, .52, .50), wd, ry=R.uniform(-.03, .03), grain=True); [box((R.uniform(-2.6, 2.6), y + 2.4, hh + .5), (.32, 4.9, .10), wd, R.uniform(-.05, .05), grain=True) for _ in range(5)]
    for s in (-1, 1): box((s * .74, 24, .33), (.10, 66, .16), st, jit=0, bev=.03); box((s * .74, 24, .24), (.20, 66, .05), st, jit=0, bev=.01)
    for i in range(46): box((R.uniform(-.05, .05), -8.4 + i * .98, .13), (2.25, .30, .17), wd, R.uniform(-.05, .05), R.uniform(-.02, .02), grain=True)
    cy = 5.6; box((0, cy, 1.0), (1.75, 2.3, .95), st, taper=1.18, bev=.06); box((0, cy, 1.52), (2.2, 2.85, .13), st, bev=.04); [box((s * 1.02, cy + t, 1.0), (.10, .14, 1.05), st, ry=s * .15) for s in (-1, 1) for t in (-.7, 0, .7)]      # 수정을 가득 실은 광차
    for s in (-1, 1):
        for t in (-.75, .75): ob = lathe((0, 0, 0), [(.31, -.08), (.38, -.08), (.38, -.03), (.31, -.03), (.31, .08)], 14, st, 0); ob.data.transform(TM((s * .74, cy + t, .66), 0, 0, math.pi / 2))
    for i in range(16): shard((R.uniform(-.62, .62), cy + R.uniform(-.9, .9), 1.35), R.uniform(.5, 1.35), R.uniform(.12, .24), gm, 60 + i, (R.uniform(-.6, .6), R.uniform(-.6, .6)))
    lamp((0, cy - .3, 2.9), (126, 232, 146), 190, .6); lamp((0, cy + 7, 2.4), (120, 214, 140), 170, .8); lamp((0, 24, 2.4), (120, 214, 140), 420, 1); area((0, -9.5, 4.2), (0, 6, 1), (188, 196, 178), 150, 3)
    for x, y, h, a in ((-3.3, 1.7, 1.5, .5), (3.4, 3.4, 1.7, -.5), (-3.5, 8.6, 1.4, .5), (3.2, -2.2, 1.0, -.5), (3.4, 12, 1.5, -.5), (-3.2, 15, 1.4, .4)): cluster((x, y, .35), h, gd, int(h * 10 + y), 7)
    for i in range(12): s = R.choice((-1, 1)); box((s * R.uniform(1.75, 2.35), R.uniform(-6.5, 12), R.uniform(.28, .5)), (.24, R.uniform(1.3, 2.6), .09), wd, R.uniform(-.7, .7), R.uniform(-.12, .12), grain=True)
    for i in range(30): s = R.choice((-1, 1)); k = R.uniform(.12, .40); rock((s * R.uniform(1.4, 3), R.uniform(-7, 16), .25), (k * 1.2, k, k * .8), rk, 500 + i, sub=3)
    box((-2.32, .0, 2.65), (.26, .26, .38), ln, jit=0, bev=.04); box((-2.32, .0, 2.90), (.36, .36, .08), st, bev=.02); tubes([[((-2.32, 0, 2.95), .02), ((-2.32, .1, 3.35), .02)]], st); lamp((-2.05, -.45, 2.6), (255, 160, 70), 42, .12); lamp((.5, -8, 3.4), (150, 190, 160), 60, 1.5)
    world([(0, (10, 16, 12)), (1, (6, 9, 8))], .3); fog(.015, (150, 190, 156), ((-7, 7), (-10, 62), (-1, 9)), .2); camera((.35, -7.8, 2.35), (0, 6, 2.0), 58); shoot('GREENMINE', 1.0)
@scene
def STEELTOMB():                                                        # 원작: 사방이 어둡고 좁은 복도, 피라미드 안에 들어온 듯, 벽화 같은 문양이 새겨진 금속 벽. 끝 방은 강철의 분묘(철인 일디움)
    sw = stone('sw', (92, 98, 106), (62, 68, 78), scale=.5, crack=.25, metal=.75, rough=.62, gloss=.2, wearc=(176, 184, 192), pic=PIC, picc=(26, 24, 26)) if PIC else stone('sw', (92, 98, 106), (62, 68, 78), metal=.75, rough=.6); pl = stone('pl', (82, 88, 98), (54, 60, 70), 1, 2.4, 2.4, scale=.5, crack=.2, metal=.7, rough=.6, wearc=(170, 178, 188)); br = stone('br', (150, 112, 62), (98, 72, 40), scale=1.2, crack=0, metal=.85, rough=.5, wearc=(226, 190, 120)); dk = stone('dk', (40, 42, 48), (28, 30, 35), metal=.5, rough=.7); am = glowm('am', (255, 170, 60), 9)
    def slab(p, uv, mat):
        bm = bmesh.new(); f = bm.faces.new([bm.verts.new(q) for q in p]); l = bm.loops.layers.uv.verify(); [setattr(lo[l], 'uv', t) for lo, t in zip(f.loops, uv)]; put(bm, mat, 'slab', uv=False)
    wb, wt, H = 2.75, 1.75, 7.2
    for s in (-1, 1):
        for k in range(8):
            y0, y1 = -12 + k * 4.0, -12 + k * 4.0 + 3.72; X = lambda z: s * (wb + (wt - wb) * z / H); q = [(X(.5), y0, .5), (X(.5), y1, .5), (X(H - .5), y1, H - .5), (X(H - .5), y0, H - .5)]; o = k * .37 % 1; uv = [(o, .02), (o + .62, .02), (o + .62, .98), (o, .98)]; slab(q if s < 0 else q[::-1], uv if s < 0 else uv[::-1], sw)
            box((s * ((wb + wt) / 2 + .02), y1 + .14, H / 2), (.62, .46, H + .3), pl, ry=-s * math.atan((wb - wt) / H), bev=.08); box((s * (wb + .06), (y0 + y1) / 2, .25), (.50, 4.0, .55), br, bev=.07); box((s * (wt + .06), (y0 + y1) / 2, H - .28), (.42, 4.0, .42), br, bev=.06)
    box((0, 4, -.25), (8, 34, .5), pl, jit=0); box((0, 4, H + .2), (6, 34, .4), dk, jit=0)
    for i in range(22): box((0 if i % 2 else R.uniform(-.1, .1), -11.4 + i * 1.18, .03), (3.7, 1.08, .10), pl, jit=.012, bev=.05)
    E = 21.0; box((0, E + 7, H * .9), (22, .5, H * 2.6), sw if PIC else pl, jit=0); box((0, E + 3, -.05), (22, 9, .5), pl, jit=0); [box((s * 8.2, E + 3, H * .9), (.5, 9, H * 2.6), pl, jit=0) for s in (-1, 1)]; [box((s * 6.1, E + .1, H), (8.2, .6, H * 2.6), pl, jit=0) for s in (-1, 1)]
    y = 9.6; cf = stone('cof', (112, 118, 128), (76, 82, 94), scale=.8, crack=.25, metal=.7, rough=.5, wearc=(200, 206, 212)); fg = stone('fg', (134, 138, 144), (92, 98, 108), scale=1.4, crack=0, metal=.75, rough=.45, wearc=(214, 216, 216))
    [box((0, y + .2 * i, .14 + .30 * i), (4.4 - .8 * i, 3.4 - .7 * i, .32), dk if i % 2 else pl, bev=.07) for i in range(3)]; coffin((0, y + .55, .92), 1.12, cf, br)                      # 세워 둔 강철 관
    figure((0, y + .30, 1.05), 3.75, fg, 0, 3, True, 'sword', glow=am); [box((s * .92, y + .35, 1.7 + i * 1.05), (.26, .5, .16), br, ry=s * .1, bev=.03) for s in (-1, 1) for i in range(3)]
    for s in (-1, 1): tubes([[((s * 1.05, y + .5, 2.2 + i * 1.0), .06), ((s * 1.75, y + 1.0, 2.9 + i * 1.3), .06), ((s * (2.35 - i * .16), y + 1.6, 3.6 + i * 1.6), .06)] for i in range(3)], dk); lathe((s * 1.95, y - .7, .0), [(.34, 0), (.30, .2), (.16, .45), (.14, 1.1), (.40, 1.35), (.42, 1.5), (.30, 1.5)], 10, br, .01); lamp((s * 1.95, y - .7, 1.95), (255, 170, 84), 46, .16); box((s * 1.95, y - .7, 1.52), (.36, .36, .10), am, jit=.04)
    spot((0, y - 2.2, 13.5), (0, y + .3, 1.5), (255, 232, 196), 6200, .40, .7, .25); lamp((0, 19, 5), (255, 200, 130), 300, 1.2)
    for k in range(4): lamp((0, -9.5 + k * 4.6, 6.4), (206, 214, 226), 95, .3); lamp((0, -11 + k * 5.0, .9), (214, 196, 170), 34, .3)
    world([(0, (10, 12, 16)), (1, (8, 9, 12))], .35); fog(.014, (190, 184, 174), ((-9, 9), (-14, 30), (-.5, 16)), .25); camera((.0, -6.6, 2.5), (0, 10, 3.0), 50); shoot('STEELTOMB', .7)
# ───────────────────────── 2·3·4층
def sand(name, c1, c2, sc=2.4, k=.55):
    s = Mat(name); big = s.noise(.12, 6); col = s.mix(s.ramp(big, [(.3, 0), (.7, 1)]), rgb(*c1), rgb(*c2)); col = s.mix(1, col, s.ramp(s.noise(14, 4), [(.2, .82), (.8, 1.15)]), 'MULTIPLY'); w = s.n('TexWave', {'Vector': s.n('Mapping', {'Vector': s.pos(), 'Rotation': (0, 0, .35)}), 'Scale': sc * .18, 'Distortion': 5.5, 'Detail': 3, 'Detail Scale': .55}, bands_direction='Y'); ao = s.n('AmbientOcclusion', {'Distance': 1.2}, samples=6); col = s.mix(.6, col, s.mix(1, col, s.ramp(ao.outputs[1], [(.2, .2), (.85, 1)]), 'MULTIPLY'))
    return s.out(s.n('BsdfPrincipled', {'Base Color': col, 'Roughness': .95, 'Normal': s.n('Bump', {'Strength': k, 'Distance': .12, 'Height': s.math('ADD', w.outputs[1], s.math('MULTIPLY', s.noise(9, 4), .3))}), 'Specular IOR Level': .2}))
@scene
def GUNDESERT():                                                        # 원작: 끝이 보이지 않는 드넓은 사막, 조잡한 권총을 든 코볼트, 캐논 골렘(7등급)
    sd = sand('sd', (168, 138, 104), (132, 104, 78)); st = stone('st', (152, 124, 92), (112, 88, 64), scale=.5, bump=.8); gl = stone('gl', (118, 100, 82), (82, 68, 56), scale=.7, bump=.9); irn = stone('irn', (82, 74, 70), (50, 44, 42), scale=1.4, crack=0, metal=.7, rough=.55, wearc=(176, 150, 118)); cl = stone('cl', (92, 58, 42), (62, 40, 32), scale=2, crack=0); ey = glowm('ey', (255, 150, 50), 7)
    dn = lambda x, y: 2.5 * (1 - abs(nz(x * .6 + y * .25, y * .55, .055, 1)) * 2.6) * min(1, max(0, (abs(x) - 5) / 18 + max(0, y - 8) / 34)) + nz(x, y, .12) * .5 - .5
    ground(sd, dn, y=(-22, 230), x=(-90, 90), nx=190, ny=200)
    M = TM((0, 3.2, dn(0, 3.2) - .15), .28)                              # 캐논 골렘: 바위 몸 + 등에 멘 대포
    def golem():
        rock((0, 0, 3.0), (1.75, 1.25, 1.45), gl, 3, 16, rz=0); rock((0, .1, 1.75), (1.15, .95, .80), gl, 4, 13, rz=0); rock((0, -.95, 3.95), (.52, .52, .50), gl, 5, 12, rz=0); [box((s * .17, -1.44, 3.98), (.17, .06, .07), ey, jit=0, bev=0) for s in (-1, 1)]
        for s in (-1, 1):
            rock((s * 1.85, -.05, 3.55), (.78, .74, .72), gl, 10 + s, 13, rz=0); rock((s * 2.25, -.35, 2.35), (.50, .52, .78), gl, 12 + s, 12, rz=0); rock((s * 2.30, -.75, 1.10), (.66, .68, .82), gl, 14 + s, 13, rz=0); rock((s * .72, 0, .75), (.62, .66, .92), gl, 16 + s, 12, rz=0)
        barrel = lambda: (lathe((0, 0, 0), [(.0, -1.75), (.22, -1.70), (.20, -1.52), (.52, -1.42), (.64, -1.10), (.60, .2), (.50, 1.9), (.48, 2.25), (.62, 2.34), (.62, 2.62), (.40, 2.62), (.38, 1.8)], 16, irn, .008, smooth=35), [lathe((0, 0, z), [(q, -.10), (q + .06, -.06), (q + .06, .06), (q, .10)], 16, irn, 0) for z, q in ((-.75, .63), (.45, .59), (1.35, .54))]); group(barrel, TM((.25, .1, 4.95), 0, 1.18, .10)); [tubes([[((s * .9, -.75, 3.1), .10), ((s * .75, -.1, 4.3), .10), ((s * .55, .5, 5.0), .10)]], irn) for s in (-1, 1)]
    group(golem, M)
    for x, y, h, a in ((-4.3, -1.2, 1.35, .5), (-6.0, 1.8, 1.25, .3), (4.9, .2, 1.35, -.4)):                                                                                       # 권총 든 코볼트
        z = dn(x, y); figure((x, y, z - .05), h, cl, a, int(h * 100 + x), True, 'hold'); group(lambda: (box((0, -.42, .80), (.07, .42, .09), irn, bev=.015), box((0, -.24, .72), (.06, .09, .20), wood('gr'), bev=.015)), TM((x, y, z), a) @ Matrix.Scale(h / 1.3, 4)); [lathe((x + math.cos(a) * s * .09 * h, y + math.sin(a) * s * .09 * h, z + h * .93), [(h * .035, 0), (h * .018, h * .10), (0, h * .19)], 5, cl, 0, tilt=(0, s * .5)) for s in (-1, 1)]
    for x, y, h, k, t in ((-9.5, 9, 7.5, .55, .12), (-13, 13, 8, .9, -.06), (9.5, 11, 8, .70, -.12), (14.5, 8, 7, .45, .08), (7.4, 19, 9, .95, .05), (-6, 22, 9, .6, -.05)): group(lambda: column((0, 0, 0), h, .78, st, k, int(x)), TM((x, y, dn(x, y) - 1.1), R.uniform(0, 1), 0, t))
    for x, y, a, l in ((-8.2, 3.6, .5, 4.2), (8.8, 3.8, -.4, 4.8)): box((x, y, dn(x, y) + .15), (l, .9, .9), st, a, .06, .16, bev=.12)
    for i in range(30): x = R.uniform(-15, 15); y = R.uniform(-12, 16); k = R.uniform(.12, .5); rock((x, y, dn(x, y)), (k * 1.3, k, k * .7), st, 700 + i, sub=3) if abs(x) > 2.4 else 0
    for i in range(13): a = i / 12 * 2 - 1; [rock((a * 96 + j * R.uniform(-8, 8), 160 + R.uniform(-15, 30), 0), (R.uniform(8, 15), 9, R.uniform(9, 26) * (1 - j * .3)), st, 800 + i * 3 + j, 20, lo=.40, hi=.80, rz=R.uniform(0, 6)) for j in range(2)]
    world([(0, (206, 164, 116)), (.06, (198, 150, 100)), (.25, (148, 108, 76)), (.6, (92, 72, 60)), (1, (58, 50, 48))], .8, [((214, 178, 132), .46, .75, .6, 1.4)], ((.38, 1, .20), (255, 216, 150), 60, 1.2)); sun((-.50, -.62, -.36), (255, 218, 172), 4.8, .02); sun((.4, 1, -.6), (150, 150, 166), .7, .4); fog(.0062, (214, 188, 154)); camera((-.6, -13.5, 3.2), (.1, 4, 3.6), 50); shoot('GUNDESERT', -.05)
@scene
def WHITETEMPLE():                                                      # 원작: 높은 천장에 새하얀 대리석 기둥, 벽을 따라 석상 백 개, 석상 손의 푸른 보석에서 빛이 안개처럼. 끝 방은 수풀과 과실나무가 있는 둥근 정원
    mb = stone('mb', (190, 190, 188), (150, 154, 160), scale=.42, crack=.55, wear=.25, rough=.62, gloss=.25, bump=.3, dirt=.85); fl = stone('fl', (176, 178, 180), (138, 142, 150), 1, 2.4, 2.4, scale=.4, crack=.4, wear=.2, rough=.42, gloss=.25, bump=.3); tr = stone('tr', (158, 142, 106), (116, 102, 78), crack=0, metal=.5, rough=.55); gb = gem('gb', (40, 104, 220), 3.2, (150, 200, 255)); lf = stone('lf', (92, 116, 66), (56, 78, 46), scale=2.4, crack=0, bump=1); bk = stone('bk', (96, 78, 62), (62, 50, 42), scale=1.5); fr = stone('fr', (176, 72, 48), (140, 48, 36), crack=0)
    box((0, 14, -.25), (26, 60, .5), fl, jit=0, bev=0); box((0, 3, .02), (3.0, 40, .06), stone('cp', (74, 88, 120), (52, 62, 90), crack=0, wear=0, scale=1.2), bev=.02, jit=.0)
    for s in (-1, 1):
        box((s * 8.6, 12, 6.5), (.8, 56, 14), mb, jit=0)
        for k in range(8):
            y = -5.5 + k * 5.0; column((s * 6.5, y, 0), 12.4, .82, mb, 0, k * 3 + s); box((s * 8.05, y, 6.5), (.5, 1.5, 13.6), mb, bev=.1); y2 = y + 2.5 - (k == 0) * 0
            box((s * 4.75, y2, .55), (1.7, 1.7, 1.1), mb, bev=.10); box((s * 4.75, y2, 1.16), (1.95, 1.95, .16), tr, bev=.04); figure((s * 4.75, y2, 1.22), 3.9, mb, -s * .85, k * 5 + s, True, 'hold', gb); d = V((-s * math.sin(.85), -math.cos(.85), 0)); lamp(V((s * 4.75, y2, 1.22 + 2.45)) + d * 1.15, (90, 150, 255), 34 if k < 5 else 16, .12); box((s * 8.3, y2, 9.4), (.3, 2.0, 3.4), glowm('win' + str(k) + str(s), (214, 226, 246), 1.6), jit=0, bev=0)
    for k in range(8): box((0, -5.5 + k * 5.0, 12.9), (15, 1.3, 1.1), mb, bev=.1)
    box((0, 12, 13.8), (18, 56, .6), mb, jit=0); [box((s * 6.5, 12, 12.8), (1.7, 56, 1.0), mb, jit=0) for s in (-1, 1)]
    E = 36.5; [box((s * 7.6, E, 6.5), (7.6, 1.2, 14), mb, jit=0) for s in (-1, 1)]; box((0, E, 11.6), (9, 1.2, 4.6), mb, jit=0); ring((0, E - .5, 5.6), 3.9, .34, tr, math.pi / 2)
    ground(lf, lambda x, y: nz(x, y, .5) * .3 + .15, x=(-14, 14), y=(37, 66), nx=50, ny=50, pw=1); 
    for x, y, h in ((-3.0, 46, 4.2), (2.9, 47, 4.6), (.0, 53, 5.6), (-6, 54, 5), (6, 54, 5)): tree((x, y, 0), h * 1.2, .24, bk, int(x * 7 + 50), 3); [rock((x + R.uniform(-1.5, 1.5), y + R.uniform(-1, 1), h * R.uniform(.72, 1.15)), (R.uniform(.7, 1.2),) * 3, lf, 60 + i + int(x * 9), 9, 3, .22) for i in range(8)]; [rock((x + R.uniform(-1.8, 1.8), y - 1.3 + R.uniform(-.5, .4), h * R.uniform(.6, 1.1)), (.15,) * 3, fr, i, 4, 2) for i in range(9)]
    area((0, 49, 17), (0, 48, 0), (255, 246, 222), 5200, 12); area((0, 36, 9), (0, 0, 2), (244, 244, 240), 2600, 7); lamp((0, -7, 8), (190, 200, 220), 260, 2); area((0, 6, 12), (0, 6, 0), (236, 238, 240), 2000, 11)
    world([(0, (206, 220, 236)), (.3, (190, 208, 232)), (1, (150, 176, 214))], .16); fog(.0060, (206, 214, 228), ((-9, 9), (-10, 62), (-.2, 14)), .3); fog(.022, (166, 192, 240), ((-9, 9), (-10, 37), (-.2, 1.5)), .3, 'low'); camera((.0, -9.6, 2.6), (0, 14, 4.0), 56); shoot('WHITETEMPLE', .35)
@scene
def GOLDRUIN():                                                         # 원작: 돈이 쏟아져 나온다
    st = stone('st', (134, 108, 72), (94, 74, 50), 1, 2.0, 1.0, scale=.45, bump=.7); gc = stone('gc', (168, 126, 56), (112, 80, 36), scale=.8, crack=.5, metal=.65, rough=.55, gloss=.2, wearc=(232, 196, 112)); g1 = stone('g1', (206, 152, 56), (156, 106, 34), scale=3, crack=0, wear=0, metal=.85, rough=.38, dirt=.6, bump=.2); g2 = stone('g2', (226, 178, 84), (178, 128, 50), scale=3, crack=0, wear=0, metal=.85, rough=.34, dirt=.6, bump=.2); g3 = stone('g3', (164, 108, 44), (118, 74, 30), scale=3, crack=0, wear=0, metal=.8, rough=.45, dirt=.6, bump=.2); wd = wood('wd', (98, 58, 38), (54, 32, 24)); fr = stone('fr', (74, 62, 50), (48, 40, 34), 1, 2.4, 1.2, scale=.5); rd = gem('rd', (170, 26, 32), .5, (255, 120, 110)); bg = gem('bg', (24, 70, 160), .5, (120, 180, 255))
    hp = lambda x, y: max(0, 2.9 * math.exp(-((x + 7.4) / 3.3) ** 2 - ((y - 5.5) / 4.6) ** 2) + 3.2 * math.exp(-((x - 7.8) / 3.4) ** 2 - ((y - 6.5) / 4.8) ** 2) + 1.45 * math.exp(-((x - .4) / 5.2) ** 2 - ((y - 1.2) / 2.1) ** 2) + .55 * math.exp(-((x + 3.8) / 2) ** 2 - ((y + 3) / 1.6) ** 2) + .6 * math.exp(-((x - 4.4) / 2) ** 2 - ((y + 3.4) / 1.5) ** 2) - .10) + nz(x, y, 1.1) * .10
    box((0, 8, -.5), (44, 50, .9), fr, jit=0); ground(g3, lambda x, y: hp(x, y) - .06, x=(-14, 14), y=(-7, 14), nx=130, ny=110, pw=1)
    coins(hp, 5200, (g1, g1, g2, g3), .17, 3, ((-13, 13), (-6.5, 12)), lambda x, y: hp(x, y) > .10 or R.random() < .10)
    for i in range(3): box((0, 9.4 + i * .8, .25 + i * .5), (11 - i * 1.3, 7 - i * .8, .56), st, bev=.08)
    chest((0, 10.6, 1.78), 2.35, wd, gc, 0, 1.25); cp = lambda x, y: 3.75 + 1.05 * math.exp(-(x / 1.5) ** 2 - ((y - 10.3) / .9) ** 2); coins(cp, 900, (g1, g2), .17, 9, ((-2.0, 2.0), (9.3, 11.6))); [shard((x, y, z), h, w, m, i, (t, u)) for i, (x, y, z, h, w, t, u, m) in enumerate(((-.9, 9.7, 4.35, .8, .2, .5, -.5, rd), (1.1, 9.8, 4.2, .7, .19, .3, .7, bg), (.1, 9.5, 4.55, .6, .17, .9, .1, rd)))]
    for s in (-1, 1):
        for k, (x, y, h, b) in enumerate(((5.6, 13, 14, 0), (6.6, 20, 14, 0), (10.8, 9, 14, .62), (12.4, 16, 14, 0), (9.8, 1, 14, .33))): group(lambda: column((0, 0, 0), h, .95, gc, b, k * 5 + s), TM((s * x, y, -.05), R.uniform(0, 1), 0, R.uniform(-.02, .02)))
        tomb_ = [box((s * 4.0, 12.6, 1.0), (1.6, 1.6, 2), st, bev=.1), box((s * 4.0, 12.6, 2.1), (1.9, 1.9, .24), gc, bev=.05)]; figure((s * 4.0, 12.6, 2.2), 4.2, gc, 0, 4 + s, True, 'sword')
    box((0, 26, 8), (40, 1, 18), st, jit=0); arch((0, 25.4, 2.4), 6, 10, gc, 0, .8, fr, None, .8); [box((s * 19, 10, 8), (1, 34, 18), st, jit=0) for s in (-1, 1)]; [box((x, 11, 15.4), (1.5, 34, 1.3), st, R.uniform(-.04, .04)) for x in (-13, -6.4, 6.4, 13)]; box((-9, 11, 16.4), (13, 34, .6), st); box((9, 11, 16.4), (13, 34, .6), st)
    spot((-3.0, 4, 26), (0, 10.0, 3), (255, 226, 168), 60000, .42, .5, .5); lamp((0, 7.6, 6.8), (255, 220, 160), 520, .6); area((0, -9, 7), (0, 5, 1), (236, 214, 184), 1700, 7); lamp((0, 21, 8), (255, 206, 140), 1500, 2)
    dots(60, g2, ((-5, 5), (-2, 10), (1, 11)), .03, .07, 5)
    world([(0, (60, 44, 28)), (.5, (150, 120, 80)), (1, (190, 160, 110))], .20); fog(.0115, (214, 180, 126), ((-19, 19), (-12, 26), (-.2, 17)), .3); camera((0, -8.6, 5.4), (0, 9, 3.7), 54); shoot('GOLDRUIN', .5)
@scene
def DOPPELFOREST():                                                     # 원작: 숲을 돌아 그림자 제단에 들면 검은 그림자가 둘러싸고, 원정대원 한 명의 모습을 그대로 베낀 도플갱어가 숨어든다
    bk = stone('bk', (72, 64, 74), (44, 38, 50), scale=1.1, bump=1.2); so = stone('so', (58, 54, 56), (36, 34, 40), scale=.9, crack=.2, moss=(58, 66, 56)); st = stone('st', (108, 102, 112), (72, 68, 80), scale=.8, moss=(60, 70, 58)); cl = stone('cl', (118, 92, 70), (80, 62, 50), scale=2.2, crack=0); sh = stone('sh', (13, 9, 18), (6, 4, 10), scale=2.2, crack=0, wear=.12, wearc=(120, 84, 170), rough=.45); ey = glowm('ey', (206, 150, 255), 9); vg = glowm('vg', (150, 90, 235), 5); lf = stone('lf', (64, 50, 66), (42, 34, 48), crack=0)
    gd = lambda x, y: nz(x, y, .35) * .35 + nz(x, y, .1) * .7 + max(0, abs(x) - 4) * .06; ground(so, gd, y=(-13, 70), x=(-34, 34))
    for i, (x, y, h, q, l) in enumerate(((-5.6, -1.5, 15, .72, .10), (6.4, -.5, 16, .80, -.10), (-8.6, 6, 16, .8, .05), (8.8, 7, 16, .74, -.04), (-4.6, 13, 17, .7, -.03), (5.4, 14, 17, .66, .04), (-12, 12, 17, .85, 0), (13, 13, 17, .85, 0), (-8, 20, 18, .7, 0), (9, 21, 18, .7, 0), (-2.6, 25, 18, .6, 0), (3.2, 27, 18, .6, 0), (-16, 22, 18, .8, 0), (17, 23, 18, .8, 0))): tree((x, y, gd(x, y) - .1), h, q, bk, 20 + i, 4, (l, 0), .85)
    z = gd(0, 5.6); [box((0, 5.6, z + .16 + .36 * i), (4.4 - i * 1.0, 3.2 - i * .7, .38), st, bev=.10, jit=.05) for i in range(2)]; box((0, 5.6, z + 1.35), (1.7, .95, 1.3), st, bev=.10, jit=.05); box((0, 5.6, z + 2.05), (2.3, 1.3, .24), st, bev=.07, jit=.04); [box((x, 5.10, z + 1.35 + dz), (.045, .06, l), vg, ry=a, jit=0, bev=0) for x, dz, l, a in ((.12, .36, .46, .35), (-.05, .02, .42, -.42), (.10, -.34, .44, .28), (-.34, .22, .40, 1.15), (.46, -.12, .36, -1.0))]; lamp((0, 4.4, z + 1.5), (160, 110, 240), 60, .3); shard((0, 5.6, z + 2.3), .95, .20, gem('vm', (110, 50, 200), 2.6, (220, 190, 255)), 4); lamp((0, 5.2, z + 3.0), (170, 120, 250), 170, .3)
    figure((-1.75, 2.2, gd(-1.75, 2.2)), 2.35, cl, -1.05, 6, True, 'sword'); figure((1.75, 2.2, gd(1.75, 2.2)), 2.35, sh, 1.05, 6, True, 'sword', None, ey)                                    # 똑같은 자세로 마주 선 둘
    for i in range(16): a = R.uniform(0, TAU); d = R.uniform(.2, 1.1); x, y = 1.75 + math.cos(a) * d, 2.2 + math.sin(a) * d * .7; lathe((x, y, gd(x, y) - .05), [(R.uniform(.06, .14), 0), (.03, R.uniform(.1, .3)), (0, R.uniform(.3, .8))], 6, sh, .01, tilt=(R.uniform(-.4, .4), R.uniform(-.4, .4)))
    for i in range(16): x, y = R.uniform(-11, 11), R.uniform(-8, 12); k = R.uniform(.15, .6); rock((x, y, gd(x, y)), (k * 1.3, k, k * .8), st, 900 + i, sub=3) if abs(x) > 2.6 else 0
    for i in range(150): x, y = R.uniform(-9, 9), R.uniform(-9, 9); box((x, y, gd(x, y) + .04), (.16, .10, .012), lf, R.uniform(0, 6), R.uniform(-.4, .4), jit=.02, bev=0)
    spot((5, 26, 26), (0, 3, 1), (206, 190, 236), 42000, .55, .7, 1.2); lamp((0, 18, 7), (150, 120, 220), 1500, 3); area((-2, -11, 6), (0, 3, 1), (178, 168, 190), 240, 5)
    world([(0, (74, 60, 104)), (.25, (44, 36, 70)), (1, (18, 15, 32))], .55, [((26, 20, 44), .45, .7, .7, 1.6)]); fog(.018, (150, 128, 200), ((-34, 34), (-14, 60), (-1, 26)), .35); fog(.05, (150, 130, 200), ((-34, 34), (-14, 60), (-1, 1.1)), .3, 'low'); camera((0, -8.4, 2.5), (0, 4, 3.0), 54); shoot('DOPPELFOREST', .75)
# ───────────────────────── 5·7층
@scene
def BURNINGFOREST():                                                    # 원작: 거대한 불타는 숲, 나무들이 흑색 불꽃에 휩싸여 내내 타오른다
    bk = stone('bk', (46, 36, 32), (24, 19, 18), scale=1.3, bump=1.4, wearc=(150, 110, 84)); so = stone('so', (56, 44, 38), (30, 25, 24), scale=1, crack=.2); emb = liquid('emb', (24, 16, 14), .9, .6, .3, ((255, 60, 10), (255, 170, 60)), 5); bf = firem('bf'); of = firem('of', (255, 206, 110), (255, 104, 24), (90, 14, 6), 7, .42, .80); st = stone('st', (84, 70, 62), (52, 44, 42), scale=.9)
    gd = lambda x, y: nz(x, y, .3) * .4 + nz(x, y, .1) * .7 + max(0, abs(x) - 4) * .07; ground(so, gd, y=(-13, 80), x=(-38, 38)); ground(emb, lambda x, y: gd(x, y) - .16 + nz(x, y, .8, 4) * .32, y=(-12, 30), x=(-18, 18), nx=110, ny=100, pw=1)
    T = ((-5.4, -1, 15, .74, .10), (6.2, .5, 16, .82, -.08), (-8.8, 7, 16, .8, .05), (9.2, 8, 16, .74, -.05), (-3.6, 13, 16, .66, -.04), (4.4, 15, 17, .66, .05), (0, 7.5, 13, .88, .04), (-13, 13, 17, .8, 0), (14, 14, 17, .8, 0), (-7.5, 21, 17, .7, 0), (8.6, 22, 17, .7, 0), (.6, 27, 17, .7, 0), (-17, 24, 18, .8, 0), (18, 25, 18, .8, 0))
    for i, (x, y, h, q, l) in enumerate(T):
        tree((x, y, gd(x, y) - .1), h, q, bk, 40 + i, 4, (l, 0), .80)
        gz = gd(x, y) - .15; brs = [q_ for q_ in BR if q_[0].z < 11]
        for k in range(8): a = k / 8 * TAU + R.uniform(-.3, .3); flame((x + math.cos(a) * q * 1.15, y + math.sin(a) * q * .9 - .15, gz), R.uniform(2.2, 4.6), R.uniform(.42, .78), bf if k % 4 else of, i * 50 + k)       # 밑동을 휘감은 불
        for k in range(8 if y < 16 else 4): t = R.uniform(.10, .60); a = R.uniform(math.pi, TAU) if k % 2 else R.uniform(0, TAU); flame((x + l * h * t * .55 + math.cos(a) * q * (.85 - t * .5), y + math.sin(a) * q * (.8 - t * .5), gz + h * t * .60), R.uniform(1.6, 3.0) * (1.2 - t * .6), R.uniform(.34, .58) * (1.1 - t * .5), bf, i * 60 + k)
        for k in range(26 if y < 16 else 12): b, w_ = brs[R.randrange(len(brs))]; flame((b.x, b.y, b.z - w_ * .5), R.uniform(.8, 1.9) * (.6 + w_ * 1.4), max(.13, w_ * R.uniform(1.0, 1.5)), bf, i * 70 + k)
    for i in range(34): x, y = R.uniform(-13, 13), R.uniform(-4, 15); flames((x, y, gd(x, y) - .12), R.uniform(.7, 2.0), R.uniform(.22, .42), bf if i % 3 else of, 300 + i, 4) if abs(x) > 1.8 else 0
    for i in range(12): x, y = R.uniform(-9, 9), R.uniform(-9, 8); k = R.uniform(.15, .6); rock((x, y, gd(x, y)), (k * 1.3, k, k * .8), st, 900 + i, sub=3) if abs(x) > 1.8 else 0
    for x, y, a, l in ((-3.4, -4.2, .5, 4.4), (4.0, -3.0, -.7, 3.8)): tubes([[((x - math.cos(a) * l / 2, y - math.sin(a) * l / 2, gd(x, y) + .22), .26), ((x, y, gd(x, y) + .30), .30), ((x + math.cos(a) * l / 2, y + math.sin(a) * l / 2, gd(x, y) + .25), .16)]], bk)
    dots(230, glowm('sp', (255, 150, 50), 12), ((-12, 12), (-8, 16), (0, 14)), .016, .045, 4)
    lamp((0, 4.4, 2.0), (255, 120, 40), 420, .8); [lamp((x, y - 1.5, 2.6), (255, 110, 36), 260, .7) for x, y in ((-5, 1), (6, 2), (-3.6, 12), (4.4, 14))]; area((0, 40, 14), (0, 6, 4), (255, 140, 74), 11000, 24); area((0, -12, 7), (0, 3, 1), (214, 190, 174), 1500, 7)
    world([(0, (150, 74, 40)), (.10, (104, 48, 30)), (.35, (44, 24, 20)), (1, (16, 11, 12))], .5, [((16, 10, 11), .42, .66, .9, 1.6)]); fog(.0080, (196, 150, 122), ((-38, 38), (-14, 70), (-1, 30)), .4); camera((0, -9.6, 2.5), (0, 5, 4.0), 54); shoot('BURNINGFOREST', .1)
@scene
def LIGHTRIFT():                                                        # 원작엔 수호자(지옥거인 헤르쟈, 키클롭스)만 → 이름대로: 갈라진 절벽 틈으로 쏟아지는 빛, 그 앞에 선 외눈 거인
    rk = stone('rk', (104, 98, 122), (66, 62, 84), scale=.32, bump=.9); fl = stone('fl', (120, 114, 134), (78, 74, 96), 1, 3.2, 2.2, scale=.4, crack=.8); gm = stone('gm', (92, 84, 92), (56, 52, 62), scale=1.4, bump=.9, wearc=(196, 186, 206)); lg = glowm('lg', (238, 232, 255), 7); ey = glowm('ey', (255, 196, 90), 14); pr = gem('pr', (170, 160, 230), 1.0)
    ground(rk, lambda x, y: nz(x, y, .22) * .5 + max(0, abs(x) - 4.5) ** 1.3 * .22, x=(-24, 24), y=(-14, 40), nx=110, ny=110, pw=1); [box((R.uniform(-.2, .2), -10 + i * 2.5, .12), (6.4 + R.uniform(-.8, .8), 2.3, .5), fl, R.uniform(-.03, .03), R.uniform(-.02, .02), bev=.10, jit=.06) for i in range(12)]
    for s in (-1, 1):
        for i, (x, y, sx, sy, sz) in enumerate(((7.0, 24, 6.2, 6, 17), (12, 18, 6, 6, 15), (14, 10, 5.5, 6, 14), (13.5, 2, 5, 6, 13), (13, -6, 5, 5, 12), (17, 24, 7, 7, 19))): rock((s * x, y, sz * .42), (sx, sy, sz * .75), rk, 30 + i * 2 + (s > 0), 18, lo=.45, hi=.85, rz=R.uniform(-.4, .4))
    bm = bmesh.new(); q = random.Random(9); L, Q = [], []                  # 갈라진 틈(뾰족뾰족한 빛의 면)
    for i in range(15): t = i / 14; w = 2.1 * math.sin(math.pi * (.015 + .97 * t)) ** .8 * (1 + (.25 if i % 2 else -.18)); cx = .5 * math.sin(t * 5 + 1); L.append(bm.verts.new((cx - w, 27, t * 25 - .5))); Q.append(bm.verts.new((cx + w * q.uniform(.7, 1.1), 27, t * 25 - .5)))
    [bm.faces.new((L[i], Q[i], Q[i + 1], L[i + 1])) for i in range(14)]; put(bm, lg, 'rift')
    giant((0, 10.6, .3), 8.6, gm, ey, 0, 3)
    for i, (x, y, z, k) in enumerate(((-5.2, 12, 9.5, 1.1), (5.4, 13, 11.0, 1.3), (-3.6, 17, 14, 1.0), (3.4, 18, 15.5, .9), (-7.4, 8, 6.4, .8), (7.4, 7, 7.0, .8), (-6.2, 3, 10.4, .7), (6.6, 2, 11.6, .7), (0, 20, 19, 1.0), (-4.6, -1, 5.0, .35), (5.0, -2, 4.4, .32))): rock((x, y, z), (k * 1.5, k * 1.1, k * .75), rk, 500 + i, 13, 3, lo=.42, hi=.8, tilt=(R.uniform(-.5, .5), R.uniform(-.5, .5)))
    [cluster((x, y, .3), h, pr, i, 6, .15) for i, (x, y, h) in enumerate(((-5.6, 1, 1.6), (6.0, 3, 1.9), (-6.6, 7, 2.0), (5.2, -4, 1.1)))]
    area((0, 26.4, 12), (0, 8, 3), (238, 230, 255), 17000, 6); area((0, 26, 5), (0, 0, 1), (232, 226, 255), 7000, 4); area((-3, -13, 8), (0, 6, 3), (166, 160, 190), 1500, 8); world([(0, (120, 112, 160)), (.3, (76, 70, 112)), (1, (30, 28, 52))], .5)
    dots(90, glowm('d', (240, 234, 255), 5), ((-7, 7), (-6, 18), (0, 13)), .015, .04, 6); fog(.0062, (190, 182, 226), ((-26, 26), (-15, 40), (-1, 28)), .6); camera((0, -11, 2.7), (0, 10, 5.3), 52); shoot('LIGHTRIFT', .15)
@scene
def SOULFORT():                                                         # 원작 마지막 방: 우주를 연상하게 하는 공간, 유리처럼 투명한 계단이 피라미드로 서 있고 꼭대기에 눈깔 모양의 거대한 마석(영혼지기 하우시엘)
    s = Mat('gl'); lw = s.n('LayerWeight', {'Blend': .30}).outputs[1]; nn = s.noise(.8, 5); ed = s.n('Bevel', {'Radius': .07}, samples=4); d = s.n('VectorMath', {0: ed, 1: s.n('NewGeometry').outputs['Normal']}, operation='DOT_PRODUCT').outputs[1]; e = s.ramp(d, [(.86, 1), (.98, 0)]); em = s.n('Emission', {'Color': rgb(176, 200, 255), 'Strength': s.math('ADD', s.math('MULTIPLY', e, 1.6), s.math('MULTIPLY', lw, .22))}); gs = s.n('BsdfPrincipled', {'Base Color': rgb(150, 164, 214), 'Roughness': .16, 'Normal': s.n('Bump', {'Strength': .25, 'Height': nn}), 'Specular IOR Level': .8}); gl = s.out(s.n('AddShader', {0: s.n('MixShader', {0: s.math('ADD', .50, s.math('MULTIPLY', lw, -.3)), 1: gs, 2: s.n('BsdfTransparent', {'Color': rgb(206, 214, 246)})}), 1: em}))
    s = Mat('eye'); p = s.n('TexCoord').outputs['Object']; sx = s.n('SeparateXYZ', {0: p}); x, y, z = sx.outputs; r2 = s.math('POWER', s.math('ADD', s.math('MULTIPLY', x, x), s.math('MULTIPLY', z, z)), .5); an = s.math('ARCTAN2', z, x); fib = s.n('TexNoise', {'Vector': s.n('CombineXYZ', {0: s.math('MULTIPLY', an, 4.2), 1: s.math('MULTIPLY', r2, 1.0), 2: 0}), 'Scale': 2.2, 'Detail': 6}).outputs[0]
    ir = s.ramp(s.math('ADD', r2, s.math('MULTIPLY', s.math('SUBTRACT', fib, .5), .16)), [(.0, rgb(255, 226, 150)), (.26, rgb(120, 214, 255)), (.52, rgb(70, 84, 230)), (.70, rgb(26, 20, 90)), (.78, rgb(150, 140, 176)), (1, rgb(116, 108, 140))]); ir = s.mix(1, ir, s.ramp(fib, [(.30, .35), (.70, 1.35)]), 'MULTIPLY'); sl = s.math('SUBTRACT', s.math('ABSOLUTE', x), s.math('MULTIPLY', .135, s.math('SUBTRACT', 1, s.math('POWER', s.math('MULTIPLY', s.math('ABSOLUTE', z), 1.75), 2)))); pu = s.ramp(s.math('ADD', sl, .5), [(.490, 1), (.515, 0)]); ir = s.mix(pu, ir, rgb(3, 2, 8)); em = s.ramp(r2, [(.66, 1), (.76, .05)])
    eyem = s.out(s.n('BsdfPrincipled', {'Base Color': ir, 'Roughness': .16, 'Emission Color': ir, 'Emission Strength': s.math('MULTIPLY', em, 2.6), 'Coat Weight': .6, 'Normal': s.n('Bump', {'Strength': .3, 'Height': fib})}))
    n = 13
    for i in range(n): k = 13.4 - i * .98; box((0, 8, .32 + i * .56), (k, k, .50), gl, jit=0, bev=.05)
    bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=5, radius=1); me = bpy.data.meshes.new('eye'); [setattr(f, 'smooth', True) for f in bm.faces]; bm.to_mesh(me); bm.free(); me.materials.append(eyem); o = link(bpy.data.objects.new('eye', me)); o.location = (0, 8, 9.95); o.scale = (1.62, 1.62, 1.62); o.rotation_euler = (.10, 0, 0)
    cr = gem('cr', (74, 66, 168), .35, (170, 180, 255)); [shard((math.cos(a) * 2.35, 8 + math.sin(a) * .8, 9.95 + math.sin(a) * 2.2), h, .20, cr, int(a * 9), (0, 1.57 - 0), -a if False else 0) if False else tubes([[(V((math.cos(a) * 1.75, 8.2, 9.95 + math.sin(a) * 1.70)), .20), (V((math.cos(a) * (1.75 + h * .6), 8.2, 9.95 + math.sin(a) * (1.70 + h * .6))), .15), (V((math.cos(a) * (1.75 + h), 8.2, 9.95 + math.sin(a) * (1.70 + h))), .0)]], cr, 1, False) for a, h in ((.0, 1.5), (.52, .8), (1.05, 1.0), (1.57, 1.7), (2.09, 1.0), (2.62, .8), (3.14, 1.5), (3.67, .8), (4.19, .9), (5.24, .9), (5.76, .8))]
    for i, (x, y, z, k) in enumerate(((-7.6, 5, 4.4, 1.5), (7.8, 6, 5.0, 1.7), (-9.6, 12, 9.4, 1.6), (9.8, 13, 10.2, 1.5), (-5.6, 1, 8.6, .8), (6.0, 1, 9.2, .8), (-5.0, 16, 14, 1.2), (6.4, 17, 14.6, 1.2), (-3.4, -4, 1.6, .5), (3.8, -4, 2.2, .5))): shard((x, y, z), k * 1.5, k * .24, cr, 80 + i, (R.uniform(-.5, .5), R.uniform(-.5, .5))); shard((x, y, z), k * .9, k * .24, cr, 80 + i, (math.pi + R.uniform(-.2, .2), R.uniform(-.3, .3)))
    rk = stone('rk', (74, 70, 96), (44, 42, 66), scale=.5); [rock((x, y, z), (k * 1.5, k, k * .8), rk, 400 + i, 13, 3, tilt=(R.uniform(-1, 1), R.uniform(-1, 1))) for i, (x, y, z, k) in enumerate(((-13, 22, 3, 2.4), (14, 24, 5, 2.6), (-16, 30, 14, 2.8), (17, 32, 16, 2.6), (-10, 9, 1.0, .8), (10.5, 9, 1.6, .9), (-8, -1, .4, .4), (8.4, 0, .8, .45)))]
    lamp((0, 4.6, 10.2), (150, 170, 255), 900, 1.0); area((-10, -8, 14), (0, 8, 4), (196, 200, 236), 2400, 8); area((9, 16, 16), (0, 8, 5), (150, 110, 220), 2600, 6); lamp((0, 8, 3), (96, 110, 230), 700, 2)
    world([(0, (12, 11, 30)), (.4, (12, 11, 32)), (1, (8, 7, 22))], .5, [((74, 52, 150), .50, .82, .55, 1.1), ((30, 92, 128), .58, .86, .45, 1.6), ((126, 60, 134), .62, .88, .40, .9)], None, .9); fog(.0022, (150, 150, 220)); camera((0, -13.5, 5.0), (0, 8, 6.6), 50); shoot('SOULFORT', .25)
@scene
def PARADISE():                                                         # 원작: 바다의 짠내가 나는 섬, 한밤중처럼 어두워진 뒤 섬 한가운데 수정에서 형형색색의 광채가 흘러나온다
    sd = sand('sd', (150, 128, 116), (112, 96, 96), 2, .3); rk = stone('rk', (92, 84, 92), (58, 54, 64), scale=.7, moss=(58, 72, 52)); tk = stone('tk', (116, 94, 76), (78, 62, 52), scale=2, crack=0); lf = stone('lf', (64, 86, 62), (38, 56, 48), scale=1.6, crack=0, wear=.2); wt = liquid('wt', (18, 34, 58), .10, .55, .22)
    isl = lambda x, y: 3.3 * math.exp(-(x / 8.6) ** 2 - ((y - 25) / 6.5) ** 2) - .7 + nz(x, y, .4) * .25; ground(sd, lambda x, y: max(isl(x, y), -.75 + 2.1 * math.exp(-((y + 14) / 5.6) ** 2) + max(0, abs(x) - 4.5) * .10 * math.exp(-((y + 11) / 6) ** 2) + nz(x, y, .5) * .12), y=(-15, 46), x=(-30, 30), nx=150, ny=150, pw=1); box((0, 120, -.12), (600, 300, .1), wt, jit=0, bev=0)
    H = ((255, 92, 92), (255, 176, 74), (120, 226, 118), (84, 206, 246), (120, 118, 255), (240, 112, 220))
    for i, c in enumerate(H): a = (i - 2.5) / 2.5; x, y = a * 1.35, 24.4 - .5 * (1 - abs(a)); shard((x, y, isl(x, y) - .2), 4.4 - abs(a) * 1.7, .50 - abs(a) * .10, gem('g%d' % i, c, .75, tuple(int(q * .55 + 115) for q in c)), 10 + i, (0, a * .42)); lamp((a * 4.0, 21.8, 3.6), c, 520, .4); spot((a * .5, 24.4, 4.6), (a * 20, 27, 26), c, 9000, .26, .8, .2)
    for x, y, h, l, i in ((-4.6, 24, 5.4, (-.22, 0), 1), (-6.6, 26, 4.6, (-.34, 0), 2), (4.8, 24.4, 5.8, (.24, 0), 3), (6.8, 26, 4.8, (.36, 0), 4), (-2.9, 28, 6.4, (-.10, 0), 5), (3.2, 28.5, 6.2, (.12, 0), 6)): palm((x, y, isl(x, y) - .1), h, l, tk, lf, i)
    palm((-5.6, -5.2, .3), 8.6, (.18, .06), tk, lf, 11); palm((6.4, -4.4, .3), 8.0, (-.12, .05), tk, lf, 12)
    for i in range(26): x = R.choice((-1, 1)) * R.uniform(3.0, 9); y = R.uniform(-10, -2); k = R.uniform(.2, 1.0); rock((x, y, .2), (k * 1.3, k, k * .8), rk, 600 + i, sub=3)
    for i in range(14): a = R.uniform(0, TAU); x, y = math.cos(a) * 8.8, 25 + math.sin(a) * 6.2; k = R.uniform(.4, 1.2); rock((x, y, -.2), (k * 1.3, k, k), rk, 640 + i, sub=3)
    dots(110, glowm('d', (236, 214, 255), 5), ((-7, 7), (10, 26), (1, 10)), .02, .05, 8); sun((.4, .7, -.5), (120, 126, 190), 1.1, .3); area((0, -14, 6), (0, 0, 1), (170, 150, 176), 420, 8)
    world([(0, (132, 76, 112)), (.05, (112, 64, 112)), (.18, (62, 42, 92)), (.45, (26, 22, 58)), (1, (10, 11, 32))], .75, [((150, 88, 126), .50, .78, .5, 1.5), ((22, 18, 44), .52, .80, .6, 1.1)], None, .8); fog(.0042, (176, 150, 196), ((-60, 60), (-16, 90), (-1, 40)), .4); camera((0, -11.5, 2.3), (0, 24, 4.0), 46); shoot('PARADISE', .75)
@scene
def BALANTIS():                                                         # 원작: 정예 떼가 지키는 묘궁, 빙괴·프로즌 미믹, 수호자 「몰락의 별」 발란티스 → 얼어붙은 왕의 무덤 위로 떨어지는 별
    st = stone('st', (104, 114, 128), (68, 78, 94), 1, 1.9, .9, scale=.4, snow=.55); pl = stone('pl', (118, 128, 142), (78, 88, 104), scale=.5, snow=.5); ic = ice('ic', (56, 98, 136), (132, 176, 206), .4); sn = stone('sn', (164, 176, 194), (128, 142, 166), crack=0, wear=0, dirt=.5, bump=.4); dk = stone('dk', (12, 18, 30), (7, 11, 20), crack=0, wear=0); lit = glowm('lit', (84, 160, 240), .9); stq = glowm('star', (214, 236, 255), 60); irn = stone('irn', (60, 70, 84), (38, 46, 58), crack=0, metal=.6, rough=.6)
    ground(sn, lambda x, y: nz(x, y, .2) * .5 + max(0, abs(x) - 9) * .10, y=(-20, 160)); 
    for i in range(5): box((0, 14 - i * 0 + i * .55, .3 + i * .55), (26 - i * 1.6, 15 - i * 1.1, .6), st, bev=.08)
    box((0, 19, 7.6), (17.5, 9, 9.6), st, jit=0); box((0, 14.42, 6.3), (15.6, .1, 7.2), dk, jit=0, bev=0)
    for i in range(6): column(((i - 2.5) * 3.1, 11.9, 2.8), 8.6, .74, pl, 0, i)
    box((0, 13.2, 11.9), (19.6, 5.4, 1.1), st, bev=.1); gable((0, 13.2, 12.4), 20.4, 6.0, 3.8, st); box((0, 10.6, 13.1), (1.0, .5, 1.0), lit, ry=math.pi / 4, jit=0, bev=.05); [box((s * 3.2, 10.4, 13.0), (3.4, .35, .30), pl, ry=0) for s in (-1, 1)]
    lathe((0, 21, 12.4), [(6.2, 0), (6.4, .6), (5.9, 1.0), (5.7, 2.6), (6.1, 2.9), (5.6, 4.4), (4.3, 6.2), (2.4, 7.5), (.7, 8.1), (.5, 9.0), (.0, 11.2)], 18, st, .04)
    arch((0, 14.3, 2.8), 3.0, 6.2, pl, 0, .7, lit, irn, .5); lamp((0, 12.4, 5), (110, 180, 255), 420, .8)
    icicles([(-9.4 + i * .40, 10.5 + (i % 3) * .1, 11.4) for i in range(48)], ic, .4, 2.3, 4, .10); icicles([(-7.6 + i * .9, 11.2, 11.3) for i in range(18)], ic, 1.0, 3.2, 8, .10)
    for s in (-1, 1): tower((s * 15.5, 17, 0), 2.2, 15, st, st, 'cone', 3.0, win=[(.72, -s * .5)], winm=dk); box((s * 8.6, 4.6, 1.0), (2.6, 2.6, 2.0), st, bev=.1); figure((s * 8.6, 4.6, 2.0), 5.4, pl, -s * .35, 6 + s, True, 'sword'); cluster((s * 11.6, 2, -.2), 3.4, ic, 5 + s, 7, .16); cluster((s * 6.6, -5, -.2), 2.0, ic, 9 + s, 6, .16); [column((s * (12 + k * 1.2), 8 - k * 6, -.2), 8, .7, pl, .4 + k * .2, k + 5) for k in range(2)]
    for i in range(10): rock(((i / 9 * 2 - 1) * 84, 120 + R.uniform(-10, 20), 3), (18, 14, R.uniform(20, 40)), stone('mt%d' % i, (64, 80, 104), (44, 58, 82), snow=.8, scale=.12), 200 + i, 20, lo=.42, hi=.82, rz=R.uniform(0, 6)) if i in (0, 1, 2, 7, 8, 9) else 0
    A, B = V((9.5, 60, 44)), V((-24, 74, 80)); lathe(A, [(.0, -1.0), (.85, -.4), (.95, .1), (.6, .7), (0, 1.1)], 12, stq, .02, smooth=80); s = Mat('tail'); z = s.n('SeparateXYZ', {0: s.n('TexCoord').outputs['Generated']}).outputs[2]; f = s.math('POWER', s.math('SUBTRACT', 1, z), 2.2); fr = s.math('SUBTRACT', 1, s.n('LayerWeight', {'Blend': .5}).outputs[1]); tl = s.out(s.n('MixShader', {0: s.math('MULTIPLY', f, s.math('POWER', fr, 1.6)), 1: s.n('BsdfTransparent'), 2: s.n('Emission', {'Color': rgb(150, 206, 255), 'Strength': 9})}))
    L = (B - A).length; ob = lathe((0, 0, 0), [(.75, 0), (.95, L * .06), (.70, L * .4), (.0, L)], 12, tl, 0, smooth=80); ob.data.transform(Matrix.Translation(A) @ (B - A).to_track_quat('Z', 'Y').to_matrix().to_4x4()); lamp(A - V((0, 4, 1)), (170, 212, 255), 60000, 1.5); sun((-.30, -.75, -.62), (170, 206, 255), 1.7, .03); area((0, -18, 9), (0, 10, 4), (156, 176, 206), 3400, 12)
    dots(150, glowm('fl', (214, 232, 255), 1.6), ((-13, 13), (-12, 10), (0, 15)), .018, .045, 3); world([(0, (66, 98, 124)), (.10, (44, 72, 102)), (.35, (18, 34, 60)), (1, (6, 12, 28))], .7, [((26, 44, 68), .46, .75, .7, 1.4)], None, .8); fog(.0048, (140, 170, 204), ((-90, 90), (-22, 60), (-2, 40)), .35); camera((0, -17, 3.0), (0, 14, 8.6), 54); shoot('BALANTIS', .55)
# ───────────────────────── 8·9층
def wings(c, h, mat, rz=0):                                                 # 석상 날개
    def go():
        for s in (-1, 1):
            tubes([[(V((s * .06, .08, .70)), .035), (V((s * .24, .14, .92)), .032), (V((s * .40, .15, .90)), .018)]], mat, 2)
            for k in range(9): t = k / 8; a = 1.15 - t * 1.05; L = .52 - abs(t - .30) * .30; box((s * (.10 + t * .33) + s * math.cos(a) * L * .10, .13 + k * .004, .88 - (1 - t) * .10 - L * .46), (.075, .022, L), mat, ry=-s * (.95 - a) * .75, jit=.002, bev=.008)
    group(go, TM(c, rz) @ Matrix.Scale(h, 4))
def dome(c, r0, mat, trim): x, y, z = c; lathe(c, [(r0 * 1.12, 0), (r0 * 1.14, r0 * .10), (r0 * 1.0, r0 * .16), (r0 * .98, r0 * .50), (r0 * 1.08, r0 * .56), (r0 * .98, r0 * .80), (r0 * .76, r0 * 1.16), (r0 * .44, r0 * 1.42), (r0 * .12, r0 * 1.54)], 16, mat, r0 * .008, smooth=40); lathe((x, y, z + r0 * 1.52), [(r0 * .14, 0), (r0 * .09, r0 * .18), (r0 * .15, r0 * .28), (r0 * .03, r0 * .44), (0, r0 * .95)], 8, trim, 0)
@scene
def KALHEUM():                                                          # 원작: 빛의 도시. 천계의 창지기 밀라옐, 하늘에 떠 있는 천공 마법진과 비처럼 쏟아지는 창
    st = stone('st', (198, 186, 162), (164, 150, 126), 1, 1.8, .9, scale=.4, crack=.5, wear=.3, dirt=.85); pl = stone('pl', (206, 196, 176), (172, 160, 138), scale=.5, crack=.5, wear=.3); rf = stone('rf', (120, 128, 136), (86, 94, 106), .7, .8, .5, scale=.5, wear=.35); tr = stone('tr', (176, 136, 68), (124, 92, 44), scale=1.3, crack=0, metal=.7, rough=.45, wearc=(236, 206, 130)); fl = stone('fl', (172, 162, 144), (136, 126, 110), 1, 2.2, 1.6, scale=.4, crack=.5, gloss=.1); dk = stone('dk', (58, 52, 46), (40, 36, 34), crack=0, wear=0); hg = glowm('hg', (255, 224, 150), 5); wl = glowm('wl', (255, 214, 140), 1.05); sp = glowm('sp', (255, 240, 200), 7)
    box((0, 40, -.3), (90, 140, .6), fl, jit=0); [box((0, 14 + i * 1.0, .15 + i * .34), (13 - i * .5, 3, .40), st, bev=.06) for i in range(8)]
    for s in (-1, 1):                                                   # 길 양쪽 집과 탑
        for k, (x, y, w, h, t) in enumerate(((10.5, -4, 6, 9, 'g'), (9.8, 4, 5.4, 12, 'd'), (11, 12, 6.4, 10, 't'), (10.4, 21, 6, 15, 'd'), (13, 31, 7, 13, 't'), (17, 42, 9, 19, 'd'), (19, 12, 7, 19, 't'), (21, 26, 7, 24, 't'), (26, 44, 9, 27, 'd'))):
            x += (.8 if s > 0 else 0); h *= (1.0 if s < 0 else [1.12, .86, 1.2, .9, 1.1, .95, .85, 1.08, .92][k]); box((s * x, y, h / 2), (w, w * 1.05, h), st, jit=.03, bev=.12); box((s * x, y, h + .2), (w * 1.12, w * 1.16, .5), pl, bev=.08); box((s * x, y, h * .56), (w * 1.05, w * 1.09, .32), pl, bev=.05)
            if t == 'd': dome((s * x, y, h + .4), w * .42, rf, tr)
            elif t == 'g': gable((s * x, y, h + .4), w * 1.14, w * 1.2, w * .55, rf)
            else: tower((s * x, y, h - 1), w * .33, h * .55, pl, rf, 'cone', 3.0, 12); lathe((s * x, y, h * 1.55 - 1 + w * .33 * 2.9), [(.10, 0), (.2, .4), (.05, .7), (0, 1.8)], 6, tr, 0)
            for fz in (.24, .40, .74):
                for q in (-.25, .25): box((s * (x - w / 2 - .02), y + q * w, h * fz), (.16, w * .15, h * .10 + .5), wl if R.random() < .30 else dk, jit=0, bev=.02); box((s * (x - w / 2 - .08), y + q * w, h * fz - h * .05 - .32), (.34, w * .24, .16), pl, bev=.03)
        for k, y in enumerate((-1.5, 8.0)): box((s * 4.6, y, 1.1), (1.9, 1.9, 2.2), pl, bev=.10); box((s * 4.6, y, 2.28), (2.2, 2.2, .22), tr, bev=.04); figure((s * 4.6, y, 2.38), 4.0, pl, -s * .5, k + 7, True, 'sword'); wings((s * 4.6, y, 2.38), 4.0, pl, -s * .5)
    Y = 26; box((0, Y, 8), (10, 10, 16), st, bev=.2); box((0, Y, 16.2), (11, 11, .7), pl, bev=.1); arch((0, Y - 5.05, 2.7), 4.2, 8.2, pl, 0, .9, wl, tr, .7); [tower((s * 5.2, Y - 4.6, 0), 1.5, 19, pl, rf, 'cone', 3.6, 12, [(.60, 0), (.80, 0)], wl) for s in (-1, 1)]; lathe((0, Y, 16.4), [(4.6, 0), (4.5, 5.0), (4.9, 5.4), (4.9, 6.0)], 12, st, .04); [box((math.cos(a) * 4.5, Y + math.sin(a) * 4.5, 19.0), (.2, 1.0, 2.6), wl, a, jit=0) for a in [-math.pi / 2 + (i - 2) * .52 for i in range(5)]]; dome((0, Y, 22.2), 4.4, rf, tr); ring((0, Y - 5.2, 13.4), 1.5, .20, tr, math.pi / 2); box((0, Y - 5.05, 13.4), (1.9, .12, 1.9), wl, ry=math.pi / 4, jit=0, bev=.05)
    C = V((0, 34, 40)); T_ = .42                                         # 하늘의 천공 마법진
    for q, w in ((13.5, .30), (12.0, .12), (8.6, .18), (4.6, .13)): ring(C, q, w, hg, T_, 72)
    f = lambda a, q: C + V((math.cos(a) * q, math.sin(a) * q * math.cos(T_), math.sin(a) * q * math.sin(T_)))
    for k in (0, .5): P = [f((t + k) / 3 * TAU, 12.0) for t in range(4)]; tubes([[(p, .12) for p in P]], hg, 1, False)
    [tubes([[(f(t / 36 * TAU, 12.4), .09), (f(t / 36 * TAU, 13.2), .09)]], hg, 1) for t in range(36)]
    for i in range(16): a = i / 16 * TAU; p = f(a, 10.4) - V((0, 0, R.uniform(1.0, 9))); L = 3.4; lathe(p - V((0, 0, L)), [(0, 0), (.20, .70), (.05, .80), (.05, L), (0, L + .1)], 6, sp, 0)                 # 떨어지는 빛의 창
    spot(C - V((0, 0, 1)), (0, 24, 0), (255, 232, 180), 90000, .75, .8, 3); sun((.52, .62, -.62), (255, 236, 200), 3.6, .03); area((0, -14, 12), (0, 10, 4), (240, 232, 220), 2600, 12)
    world([(0, (226, 212, 184)), (.10, (212, 200, 178)), (.35, (164, 164, 164)), (1, (104, 118, 138))], .75, [((240, 232, 216), .44, .70, .85, 1.3)], ((0, 1, .55), (255, 236, 190), 14, .5)); fog(.0052, (232, 216, 186), ((-70, 70), (-18, 100), (-1, 70)), .4); camera((0, -15.5, 3.0), (0, 20, 11.6), 60); shoot('KALHEUM', -.15)
@scene
def REDDRAGON():                                                        # 원작: 사방이 불에 타오르는 균열. 흑색 대리석 통로 끝에 수호자 레드 드래곤
    rk = stone('rk', (82, 62, 56), (48, 37, 36), scale=.38, bump=.9); bm_ = stone('bm', (38, 34, 38), (20, 18, 22), 1, 2.6, 2.6, scale=.35, crack=.6, wear=.4, rough=.42, gloss=.3, wearc=(120, 108, 106)); lv = liquid('lv', (20, 12, 10), .9, .6, .3, ((255, 50, 6), (255, 190, 80)), 9); sk = scales('sk', (124, 34, 26), (66, 18, 18), 3.4, (190, 104, 70)); mem = scales('mem', (110, 34, 24), (62, 18, 16), .9, (150, 70, 44)); hn = stone('hn', (120, 104, 88), (70, 58, 52), scale=2, crack=0, bump=.8); ey = glowm('ey', (255, 190, 50), 9); mo = glowm('mo', (255, 100, 20), 4); fi = firem('fi', k=7)
    lvh = lambda x, y: 1.4 * math.exp(-((abs(x) - 0) / 6.2) ** 4) - .7; box((0, 14, -.75), (90, 90, .3), lv, jit=0, bev=0); [box((R.uniform(-.1, .1), -9 + i * 2.7, -.12), (7.4 + R.uniform(-.7, .7), 2.62, .9), bm_, R.uniform(-.02, .02), R.uniform(-.012, .012), bev=.10, jit=.05) for i in range(7)]
    lathe((0, 13.5, -.9), [(12.4, 0), (12.0, .7), (11.0, 1.1), (10.0, 1.2)], 14, bm_, .28); lathe((0, 14.5, .2), [(8.0, 0), (7.6, .6), (6.6, .9)], 12, bm_, .22)
    for s in (-1, 1):
        for i, (x, y, sx, sy, sz) in enumerate(((13.5, 0, 5, 5, 16), (15.5, 8, 5, 6, 19), (18, 18, 6, 7, 21), (16, 30, 7, 7, 22), (12, -8, 5, 5, 14))): rock((s * x, y, sz * .42), (sx, sy, sz * .72), rk, 30 + i * 2 + (s > 0), 18, lo=.45, hi=.85)
        for k, (x, y, h) in enumerate(((6.2, -2.6, 13), (6.8, 5.4, 14))): group(lambda: column((0, 0, 0), h, .95, bm_, 0 if (k + (s > 0)) % 2 else .46, k + s), TM((s * x, y, -.6), .3, 0, 0))
        for i in range(12): x, y = s * R.uniform(5.5, 11.5), R.uniform(-7, 24); flames((x, y, -.7), R.uniform(1.2, 3.6), R.uniform(.35, .75), fi, i * 7 + (s > 0) * 90, 4)
    for i in range(7): rock(((i - 3) * 8, 40, 9), (8, 5, 20), rk, 90 + i, 18, lo=.45, hi=.85)
    for i in range(26): x, y = R.uniform(-15, 15), R.uniform(-4, 32); h = R.uniform(2, 7); lathe((x, y, 25 - abs(x) * .35), [(h * .26, .5), (h * .20, 0), (h * .10, -h * .5), (0, -h)], 7, rk, h * .03)
    dragon(TM((-.35, 13.4, 1.15), .16) @ Matrix.Scale(1.18, 4), sk, mem, hn, ey, mo, .98)
    lamp((-.2, 9.4, 9.2), (255, 120, 40), 380, .4); [lamp((s * 8, y, 1.4), (255, 116, 48), 700, 1.6) for s in (-1, 1) for y in (0, 12)]; area((0, 33, 12), (0, 10, 7), (255, 124, 62), 8000, 16); area((-6, -12, 12), (0, 13, 6), (232, 212, 200), 9000, 8); spot((8, -4, 22), (0, 13, 7), (255, 232, 212), 26000, .7, .7, 1)
    dots(240, glowm('sp', (255, 150, 50), 14), ((-11, 11), (-8, 24), (0, 18)), .02, .055, 4); world([(0, (96, 46, 32)), (.4, (50, 26, 22)), (1, (22, 13, 13))], .6); fog(.0040, (190, 136, 112), ((-24, 24), (-14, 44), (-1, 30)), .4); camera((1.4, -11.5, 2.9), (0, 13, 7.4), 58); shoot('REDDRAGON', .1)
@scene
def NECROPOLIS():                                                       # 원작: 99% 불사종이 나오는 곳 → 죽은 자의 도시. 돌무덤 집이 줄지은 거리, 기운 묘비, 푸르스름한 도깨비불
    st = stone('st', (104, 108, 102), (66, 72, 68), 1, 1.6, .8, scale=.45, moss=(62, 78, 56), bump=.7); rf = stone('rf', (72, 78, 78), (46, 52, 54), .8, .8, .5, scale=.6, moss=(56, 72, 52)); so = stone('so', (62, 60, 50), (40, 40, 35), scale=.9, crack=.2, moss=(58, 72, 48)); gv = stone('gv', (118, 122, 116), (78, 84, 80), scale=.9, moss=(62, 80, 56)); dk = stone('dk', (12, 18, 16), (7, 11, 10), crack=0, wear=0); irn = stone('irn', (58, 56, 54), (36, 34, 34), crack=0, metal=.6, rough=.6); bk = stone('bk', (70, 66, 60), (42, 40, 38), scale=1.3, bump=1.2); gg = glowm('gg', (70, 200, 130), .75); wsp = glowm('wsp', (110, 240, 170), 3.5); pv = stone('pv', (92, 94, 88), (60, 64, 60), 1, 1.5, 1.1, scale=.6, moss=(56, 70, 48))
    gd = lambda x, y: nz(x, y, .3) * .30 + max(0, abs(x) - 5) * .06; ground(so, lambda x, y: gd(x, y) - .10 * (abs(x) < 1.9), y=(-14, 110)); [box((R.uniform(-.15, .15) + (j - .5) * 1.7, -10 + i * 1.6, .02), (1.62, 1.5, .3), pv, R.uniform(-.06, .06), R.uniform(-.03, .03), R.uniform(-.03, .03), bev=.07, jit=.04) for i in range(20) for j in range(2)]
    tomb((0, 14.0, .2), 7.2, 8.0, 6.4, st, rf, dk, gg); arch((0, 10.55, .6), 2.9, 5.8, gv, 0, .7, gg, irn, .5); [box((0, 9.6 - i * .5, .55 - i * .18), (5.2 + i * .6, 1.1, .24), gv, bev=.05) for i in range(3)]; lamp((0, 9.4, 2.6), (90, 236, 150), 260, .7); lathe((0, 10.8, 12.3), [(.5, 0), (.42, .3), (.7, .8), (.4, 1.3), (.0, 2.6)], 8, gv, .03)
    for s in (-1, 1):
        for k, (x, y, w, h, a) in enumerate(((6.6, 1.5, 3.8, 4.2, .9), (7.4, 8.2, 4.2, 5.0, .75), (8.6, 16.5, 4.6, 6.4, .5), (9.4, 26, 5.0, 7.2, .4), (15, 5, 4.6, 6, .8), (16, 16, 5, 8, .6), (17, 30, 6, 10, .3), (6, 34, 5, 8, .1))): tomb((s * x, y, gd(x, y) - .1), w, h * (1 if s < 0 else [1.1, .85, 1.15, .9, 1.2, .9, 1, 1][k]), w * 1.05, st, rf, dk, None, -s * a)
        lathe((s * 3.6, 9.2, .2), [(.55, 0), (.45, .3), (.30, 1.0), (.28, 3.0), (.50, 3.3), (.55, 3.6)], 8, gv, .02); figure((s * 3.6, 9.2, 3.8), 2.5, gv, 0, 4 + s, True, 'hold')
    q = random.Random(5)
    for i in range(34):
        s = q.choice((-1, 1)); x, y = s * q.uniform(2.6, 7.4), q.uniform(-7.5, 6); w, h = q.uniform(.55, .85), q.uniform(1.0, 1.9)
        if 5.0 < abs(x) and y > .2: continue
        def g(): box((0, 0, h * .36), (w, .24, h * .8), gv, bev=.05); lathe((0, .12, h * .74), [(w * .5, -.0), (w * .5, .24)], 14, gv, 0).data.transform(Matrix.Translation((0, .12, h * .74)) @ Matrix.Rotation(math.pi / 2, 4, 'X') @ Matrix.Translation((0, -.12, -h * .74))); box((0, 0, .08), (w * 1.35, .5, .2), gv, bev=.04)
        group(g, TM((x, y, gd(x, y) - .05), q.uniform(-.3, .3), q.uniform(-.22, .22), q.uniform(-.16, .16)))
    tree((-7.6, -3.4, 0), 11, .46, bk, 3, 4, (.14, 0), .85); tree((8.2, -1.8, 0), 12, .50, bk, 8, 4, (-.12, 0), .85); tree((-12.5, 11, 0), 13, .5, bk, 13, 4, (.05, 0), .85); tree((13, 13, 0), 13, .5, bk, 17, 4, (0, 0), .85)
    for x, y, z, k in ((-3.0, 1.0, 1.9, 1), (3.3, 3.4, 2.5, 1), (-4.6, 7.0, 3.2, .9), (2.2, -3.6, 1.5, .8), (5.0, 11.5, 4.4, 1), (-6.0, 14, 5, 1)): flame((x, y, z), .52 * k, .115 * k, wsp, int(x * 9 + 40)); lamp((x, y - .1, z + .15), (110, 245, 170), 34 * k, .12)
    bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=4, radius=13); bmesh.ops.translate(bm, vec=(34, 210, 92), verts=bm.verts); put(bm, glowm('moon', (206, 224, 206), 1.7), 'moon', 90); sun((-.42, -.86, -.42), (176, 206, 192), 2.0, .03); area((0, -13, 7), (0, 6, 2), (176, 188, 180), 900, 8)
    world([(0, (92, 120, 106)), (.10, (62, 88, 80)), (.35, (28, 44, 44)), (1, (12, 20, 24))], .7, [((22, 34, 34), .44, .68, .75, 1.4), ((96, 122, 110), .60, .84, .4, 2)], ((.16, 1, .46), (150, 186, 160), 60, .35)); fog(.0085, (150, 186, 168), ((-60, 60), (-14, 70), (-1, 40)), .35); fog(.035, (140, 186, 160), ((-60, 60), (-14, 70), (-1, .9)), .3, 'low'); camera((0, -10.5, 2.5), (0, 12, 5.0), 54); shoot('NECROPOLIS', .55)
@scene
def KINGSNEST():                                                        # 원작: 와이번이나 새대가리처럼 나는 몬스터가 많다 → 구름 위로 솟은 바위기둥 꼭대기의 둥지
    rk = stone('rk', (124, 112, 96), (84, 76, 68), scale=.30, bump=1.0, moss=(92, 98, 66)); far = stone('far', (116, 112, 106), (84, 84, 84), scale=.16, bump=1.0); tw = wood('tw', (112, 86, 60), (64, 48, 36)); eg = stone('eg', (206, 194, 168), (162, 146, 120), scale=2.2, crack=.4, wear=.1, rough=.6); bn = stone('bn', (190, 176, 150), (140, 124, 102), scale=2, crack=0); sk = scales('sk', (88, 92, 84), (54, 58, 56), 3.2, (150, 146, 124)); mem = scales('mem', (112, 88, 66), (74, 56, 46), .9, (150, 120, 90)); hn = stone('hn', (150, 134, 110), (90, 78, 66), scale=2, crack=0); ey = glowm('ey', (255, 200, 70), 10); fe = stone('fe', (60, 60, 64), (36, 36, 42), scale=3, crack=0)
    def pillar(x, y, top, w, m, sd): q = random.Random(sd); z = top; k = 0; [rock((x + q.uniform(-.15, .15) * w, y + q.uniform(-.15, .15) * w, top - w * .55 - j * w * 1.25), (w * (1.0 + j * .10) * q.uniform(.92, 1.12), w * (1.0 + j * .10), w * 1.05), m, sd * 11 + j, 15, 4, .07, lo=.50, hi=.86) for j in range(7)]
    pillar(0, 5, .9, 5.0, rk, 3); [pillar(x, y, t, w, far, i + 5) for i, (x, y, t, w) in enumerate(((-15, 22, 6, 4.0), (15, 24, 8.5, 4.4), (-27, 44, 13, 6), (26, 48, 10, 6), (-7, 58, 10, 5.4), (9, 70, 15, 6), (-44, 74, 18, 8), (44, 78, 20, 8), (-10, 14, -4, 2.4), (11.5, 11, -2.5, 2.4)))]
    q = random.Random(4); R0 = 3.1                                       # 나뭇가지와 뼈로 엮은 둥지
    lathe((0, 5, .55), [(R0 * .55, 0), (R0 * .95, .18), (R0 * 1.0, .7), (R0 * .84, .86), (R0 * .55, .42), (.0, .30)], 22, stone('nb', (66, 50, 38), (44, 34, 28), crack=0, scale=2), .10)
    P = []
    for i in range(300): a = q.uniform(0, TAU); rr = R0 * q.uniform(.80, 1.14); z = .62 + q.uniform(0, 1.0) * (1 - abs(rr / R0 - .97) * 2.2); d = a + math.pi / 2 + q.gauss(0, .34); L = q.uniform(.7, 1.7); c_ = V((math.cos(a) * rr, 5 + math.sin(a) * rr, z)); v = V((math.cos(d), math.sin(d), q.gauss(0, .24))) * L; w = q.uniform(.030, .075); P.append([(c_ - v, w * .8), (c_ + V((math.cos(a), math.sin(a), .2)) * .10, w), (c_ + v, w * .45)])
    tubes(P, tw, 1); tubes([[(V((math.cos(a) * R0 * 1.0, 5 + math.sin(a) * R0, .7)), .13), (V((math.cos(a) * R0 * 1.18, 5 + math.sin(a) * R0 * 1.18, 1.5)), .10), (V((math.cos(a) * R0 * 1.05, 5 + math.sin(a) * R0 * 1.05, 2.4)), .02)] for a in (-2.6, -2.0, -1.1, -.5, .2, 2.9)], bn, 2)
    for x, y, k, a, b in ((-.95, 4.3, 1.0, .14, .22), (.55, 4.0, 1.12, -.10, -.18), (.0, 5.6, 1.05, .05, .1), (1.6, 5.0, .92, .1, -.3)): ob = lathe((0, 0, 0), [(.0, -.95), (.34, -.85), (.60, -.52), (.70, -.10), (.64, .34), (.44, .72), (.20, .92), (0, .98)], 18, eg, .012, smooth=80); ob.data.transform(Matrix.Translation((x, y, 1.72)) @ Matrix.Rotation(a, 4, 'X') @ Matrix.Rotation(b, 4, 'Y') @ Matrix.Scale(k, 4))
    for i in range(16): a = q.uniform(math.pi, TAU); d = q.uniform(3.4, 4.6); rock((math.cos(a) * d, 5 + math.sin(a) * d, .7), (q.uniform(.12, .34),) * 3, rk, 700 + i, sub=3)
    wyvern(TM((4.6, 13, 8.6), 2.5, .10, .28) @ Matrix.Scale(1.25, 4), sk, mem, hn, ey, .55)
    for x, y, z, k, a, f in ((-9.0, 26, 10.5, 1.1, 1.2, .30), (-4.5, 44, 17, 1.2, 2.2, .7), (15, 52, 20, 1.3, -1.6, .5), (-20, 60, 22, 1.4, 1.9, .4), (7.5, 80, 22, 1.4, 2.6, .6), (24, 36, 13, 1.0, -2.2, .2)): wyvern(TM((x, y, z), a, .05, R.uniform(-.3, .3)) @ Matrix.Scale(k, 4), sk, mem, hn, ey, f)
    fog(.030, (232, 232, 226), ((-260, 260), (-20, 320), (-60, -6.5)), .4, 'sea'); fog(.0036, (214, 218, 214), ((-260, 260), (-20, 320), (-7, 80)), .4); q = random.Random(8)
    cm = Mat('cloud'); cm.out(None, cm.n('VolumeScatter', {'Color': rgb(242, 240, 234), 'Density': .22, 'Anisotropy': .3})); [rock((q.uniform(-60, 60), q.uniform(16, 120), q.uniform(-10, -5)), (q.uniform(6, 15), q.uniform(5, 9), q.uniform(1.6, 3.4)), cm.m, 820 + i, 0, 3, .55) for i in range(26)]
    sun((.62, .35, -.55), (255, 234, 200), 4.6, .03); area((-4, -10, 9), (0, 5, 1), (214, 220, 226), 900, 8); world([(0, (206, 208, 200)), (.08, (184, 196, 198)), (.35, (112, 138, 156)), (1, (58, 82, 108))], .85, [((236, 234, 226), .46, .72, .8, 1.2)], ((-.5, 1, .35), (255, 238, 204), 30, .4)); camera((0, -8.4, 4.9), (.2, 6, 4.0), 56); shoot('KINGSNEST', -.05)
@scene
def FROSTLORD():                                                        # 원작: 서리군주의 궁전(바바리안 족장도 젊을 때 죽을 뻔한 곳) → 눈보라 치는 밤의 얼음 첨탑 궁전
    ic = ice('ic', (58, 98, 156), (136, 182, 222), .35); dp = ice('dp', (32, 58, 112), (84, 128, 186), .3); sn = stone('sn', (170, 184, 208), (134, 150, 184), crack=0, wear=0, dirt=.5, bump=.4); dk = stone('dk', (12, 20, 40), (7, 12, 26), crack=0, wear=0); lit = glowm('lit', (90, 164, 246), .95); st = stone('st', (96, 112, 142), (64, 78, 108), 1, 1.8, .9, scale=.4, snow=.6)
    ground(sn, lambda x, y: nz(x, y, .16) * .9 + max(0, abs(x) - 7) * .12 + nz(x, y, .5) * .12, y=(-22, 160)); [box((0, 6 + i * .9, .1 + i * .42), (9.4 - i * .35, 2.4, .46), st, bev=.07) for i in range(9)]
    q = random.Random(12)
    for x, y, h, w in ((0, 25, 34, 3.3), (-4.6, 23, 26, 2.3), (4.9, 23.6, 24, 2.3), (-8.6, 25, 20, 2.1), (9.0, 25.4, 21, 2.1), (-12.8, 27, 15, 2.0), (13.4, 27.6, 14.5, 2.0), (-2.6, 20.2, 17, 1.4), (2.8, 20.4, 18, 1.4), (-6.8, 20.4, 13, 1.3), (7.1, 20.6, 12.4, 1.3), (-17, 30, 12, 2.2), (17.6, 31, 11.5, 2.2)):
        shard((x, y, -.5), h, w, ic if q.random() < .7 else dp, int(h * 7 + x), (q.uniform(-.03, .03), q.uniform(-.05, .05) + x * .006)); [shard((x + math.cos(a) * w * .95, y + math.sin(a) * w * .95, h * z), w * q.uniform(1.6, 2.8), w * .26, ic, int(h * 3 + k), (0, q.uniform(.12, .34)), a) for k, (a, z) in enumerate([(q.uniform(math.pi, TAU), q.uniform(.18, .5)) for _ in range(5)])]
    for s in (-1, 1): [shard((s * (7.6 + i * 2.5), 17.6 + i * .7, -.4), 7.6 - i * .5 + (i % 2) * 1.6, 1.45, dp if i % 2 else ic, 60 + i + (s > 0) * 9, (0, 0)) for i in range(6)]
    shard((-3.3, 16.6, .0), 13, 1.35, ic, 5); shard((3.3, 16.6, .0), 13, 1.35, ic, 6); rock((0, 17.2, 12.0), (4.2, 1.8, 1.7), ic, 9, 14, rz=0); arch((0, 16.9, 3.6), 4.2, 7.6, ic, 0, .8, lit, dp, .7); lamp((0, 14.6, 6), (120, 190, 255), 900, .8); lamp((0, 20, 20), (120, 180, 255), 2600, 1.5); [box((x, y, z), (.42, .3, 1.5), lit, ry=0, jit=0) for x, y, z in ((0, 21.6, 20), (-4.4, 20.6, 15.5), (4.7, 21.2, 14.5), (0, 21.9, 25), (-8.4, 22.8, 12), (8.8, 23.2, 12.4))]
    icicles([(-3.4 + i * .42, 15.6, 11.2) for i in range(17)], ic, .6, 2.8, 5, .10)
    for s in (-1, 1): box((s * 6.4, 5.4, 1.2), (2.2, 2.2, 2.4), st, bev=.1); figure((s * 6.4, 5.4, 2.4), 5.0, ic, -s * .4, 9 + s, True, 'sword'); cluster((s * 9.6, 1.0, -.2), 4.6, ic, 30 + s, 8, .15); cluster((s * 5.8, -6.5, -.2), 2.2, dp, 34 + s, 7, .15); cluster((s * 13, 8, -.2), 6, dp, 38 + s, 8, .15)
    for i in range(12): a = i / 11 * 2 - 1; rock((a * 105, 130 + R.uniform(-10, 24), 4), (20, 15, R.uniform(26, 50)), stone('mt%d' % i, (58, 78, 122), (38, 54, 94), snow=.9, scale=.12), 200 + i, 20, lo=.42, hi=.82) if abs(a) > .22 else 0
    for k, (y0, col, st_) in enumerate(((150, (60, 210, 190), 2.0), (165, (96, 110, 240), 1.8))):                    # 오로라 커튼
        s = Mat('au%d' % k); z = s.n('SeparateXYZ', {0: s.n('TexCoord').outputs['Generated']}).outputs[2]; m = s.n('Mapping', {'Vector': s.pos(), 'Scale': (.10, .10, .006)}); am = s.math('MULTIPLY', s.math('MULTIPLY', s.ramp(z, [(0, 0), (.10, 1), (1, 0)]), s.ramp(s.noise(1.6, 5, m), [(.35, .05), (.7, 1)])), .62); mt = s.out(s.n('MixShader', {0: am, 1: s.n('BsdfTransparent'), 2: s.n('Emission', {'Color': rgb(*col), 'Strength': st_})})); bm = bmesh.new(); n = 70; a_ = [bm.verts.new((-130 + 260 * i / n, y0 + math.sin(i * .22 + k) * 9 + math.sin(i * .07) * 14, 58 + k * 14 + math.sin(i * .13 + k * 2) * 7)) for i in range(n + 1)]; b_ = [bm.verts.new((v.co.x * 1.04, v.co.y, v.co.z + 56)) for v in a_]; [bm.faces.new((a_[i], a_[i + 1], b_[i + 1], b_[i])) for i in range(n)]; put(bm, mt, 'aurora', 80)
    sun((.42, -.35, -.62), (176, 204, 255), 2.3, .03); sun((-.3, 1, -.5), (150, 176, 230), 1.0, .3); area((0, -18, 10), (0, 12, 6), (170, 188, 224), 3000, 12)
    fl = glowm('fl', (222, 234, 255), 1.7); dots(420, fl, ((-15, 15), (-15, 12), (0, 17)), .016, .040, 3, (.20, 0, -.11)); world([(0, (56, 82, 132)), (.10, (34, 54, 104)), (.4, (14, 24, 58)), (1, (6, 10, 30))], .8, [((20, 32, 66), .48, .76, .55, 1.3)], None, .7); fog(.0056, (140, 164, 214), ((-120, 120), (-22, 60), (-2, 50)), .35); camera((0, -17.5, 3.0), (0, 16, 9.6), 54); shoot('FROSTLORD', .55)
@scene
def HELLCASTLE():                                                       # 원작: 지옥성, 수호자 타우르부르드. 온몸이 검은 불꽃인 헬 하운드 → 검은 가시 성채, 용암 해자, 쇠사슬, 검은 불꽃
    st = stone('st', (62, 54, 54), (34, 30, 32), 1, 1.5, .75, scale=.45, wearc=(150, 104, 84), bump=.7); sp = stone('sp', (54, 48, 50), (28, 25, 28), scale=.8, crack=.4, metal=.55, rough=.55, wearc=(158, 112, 90)); rk = stone('rk', (66, 52, 48), (36, 29, 29), scale=.4, bump=1); lv = liquid('lv', (20, 12, 10), .9, .6, .3, ((255, 44, 6), (255, 180, 70)), 8); hot = glowm('hot', (255, 92, 22), 1.15); dk = stone('dk', (14, 8, 8), (8, 5, 5), crack=0, wear=0); fi = firem('fi', (255, 150, 50), (255, 54, 10), (5, 2, 3), 7, .24, .50); bnn = stone('bnn', (150, 128, 108), (98, 80, 68), scale=1.6, crack=.3); irn = stone('irn', (74, 66, 66), (42, 37, 38), scale=1.6, crack=0, metal=.7, rough=.5, wearc=(176, 128, 100))
    box((0, 40, -1.7), (260, 200, .3), lv, jit=0, bev=0); ground(rk, lambda x, y: (-3.2 if 2 < y + nz(x, 1, .15) * 2.4 < 11.5 else 0) + nz(x, y, .22) * .8 + max(0, abs(x) - 9) * .10 - .15 + (y > 11.5) * .4, y=(-15, 46), x=(-34, 34), nx=130, ny=130, pw=1)
    box((0, 6.6, -.05), (4.8, 13, .7), st, bev=.1); [(box((s * 2.25, 6.6, .55), (.5, 13, .7), st, bev=.06), [lathe((s * 2.25, .8 + i * 1.95, .85), [(.18, 0), (.10, .5), (0, 1.3)], 5, sp, .02) for i in range(7)]) for s in (-1, 1)]
    for s in (-1, 1): tower((s * 5.0, 14.5, 0), 2.7, 15, st, sp, 'spike', 4.4, 10, [(.56, -s * .2), (.76, 0)], hot); wall((s * 7, 15), (s * 16, 16), 9, 2.2, st, bh=1.7); tower((s * 17.8, 17, 0), 2.7, 12.6, st, sp, 'spike', 4.6, 10, [(.62, -s * .3)], hot); wall((s * 20, 17.4), (s * 30, 21), 8.4, 2.2, st, bh=1.7); [lathe((s * (7.8 + i * 1.7), 15.0 + i * .16, 10.6), [(.32, 0), (.18, 1.0), (0, 2.6)], 5, sp, .03, tilt=(-.25, 0)) for i in range(5)]
    wall((-3, 14), (3, 14), 11.6, 2.8, st, bh=1.7); arch((0, 12.5, .2), 4.4, 7.6, sp, 0, 1.0, hot, irn, .85); lamp((0, 11.0, 4), (255, 110, 34), 1100, .9)
    def skull(): rock((0, 0, 0), (1.35, 1.05, 1.15), bnn, 4, 10, rz=0); box((0, -.75, -.95), (1.35, .9, .9), bnn, taper=1.25, bev=.12); [(rock((s * .50, -.92, .02), (.34, .22, .30), dk, 3, 6, 3, rz=0), box((s * .50, -1.06, .02), (.24, .10, .12), hot, jit=0, bev=.02), tubes([[((s * 1.05, .1, .55), .34), ((s * 2.0, -.1, .95), .28), ((s * 2.7, -.5, 1.9), .16), ((s * 2.55, -.9, 3.0), .02)]], bnn, 3)) for s in (-1, 1)]; [box((x, -1.22, -1.28), (.17, .14, .36), bnn, bev=.03) for x in (-.45, -.22, 0, .22, .45)]
    group(skull, TM((0, 12.3, 10.6), 0, .10) @ Matrix.Scale(1.0, 4))                                             # 성문 위 뿔 달린 해골(황소 타우르부르드)
    for x, y, r_, h, k in ((0, 31, 4.0, 31, 4.2), (-7, 28, 2.4, 24, 4.6), (7.4, 28.6, 2.4, 22.5, 4.6), (-13, 32, 2.5, 19, 4.6), (13.8, 33, 2.5, 20, 4.6), (-21, 37, 2.4, 16, 4.6), (22, 38, 2.4, 15, 4.6)): tower((x, y, 0), r_, h, st, sp, 'spike', k, 10, [(.84, 0), (.66, .2), (.66, -.2)], hot)
    box((0, 30, 8), (17, 9, 16), st, bev=.2)
    for s in (-1, 1): rock((s * 9.4, -3.6, 1.2), (2.2, 2.0, 3.4), rk, 70 + s, 16, lo=.42, hi=.82); chain((s * 9.0, -3.4, 4.0), (s * 5.0, 12.4, 12.4), 2.0, .42, irn); chain((s * 12.6, 1.0, 4.2), (s * 17.4, 15, 10.6), 1.4, .36, irn); rock((s * 13.2, .6, 1.4), (2, 2, 3.6), rk, 75 + s, 16, lo=.42, hi=.82)
    for i in range(30): x, y = R.choice((-1, 1)) * R.uniform(3.4, 16), R.uniform(2.5, 11.5) if i % 3 else R.uniform(-9, 1); flames((x, y, -1.6 if y > 2 else -.1), R.uniform(1.3, 4.0), R.uniform(.32, .72), fi, 400 + i, 4)
    for i in range(20): x, y = R.choice((-1, 1)) * R.uniform(3.4, 13), R.uniform(-11, 1); k = R.uniform(.25, 1.1); rock((x, y, .1), (k * 1.2, k, k * .85), rk, 500 + i, sub=3)
    for x, y, h, t in ((-6.0, -6.5, 4.2, .3), (6.6, -5.6, 4.8, -.3), (-8.2, -8.4, 3.4, .5)): lathe((x, y, -.2), [(.55, 0), (.36, h * .4), (.16, h * .8), (0, h)], 6, sp, .05, tilt=(0, t)); lathe((x + .8, y + .4, -.2), [(.36, 0), (.24, h * .3), (0, h * .6)], 6, sp, .04, tilt=(.2, t * 1.4))
    [lamp((s * 9, y, .2), (255, 110, 44), 900, 2.2) for s in (-1, 1) for y in (6.5,)]; area((0, 60, 10), (0, 10, 8), (255, 96, 48), 9000, 40); area((0, -13, 10), (0, 12, 6), (222, 206, 202), 6400, 10); sun((.5, 1, -.75), (206, 192, 194), 1.9, .2)
    dots(260, glowm('d', (255, 130, 40), 14), ((-13, 13), (-10, 20), (0, 20)), .02, .055, 4); world([(0, (108, 42, 28)), (.07, (78, 30, 24)), (.25, (38, 18, 19)), (1, (13, 9, 11))], .7, [((12, 8, 10), .38, .58, .95, 1.4), ((116, 44, 28), .62, .84, .5, 2.2)]); fog(.0034, (170, 122, 106), ((-60, 60), (-16, 70), (-3, 46)), .4); camera((0, -14, 3.8), (0, 14, 9.4), 56); shoot('HELLCASTLE', .35)

if __name__ == '__main__':
    for k, f in SCENES.items():
        if ONLY and k not in ONLY: continue
        setup()
        try: f()
        except Exception: import traceback; print('FAIL', k); traceback.print_exc()
    print('ALLDONE', flush=True)
