# 던전 매칭 발판(12-23 피드백 3차) — 포탈 앞에 까는 둥근 돌 단 + 푸른 룬(포탈 고리의 룬·소용돌이 색과 짝)
#   돌(pad_stone): 바깥 고리 돌 22 · 룬이 새겨진 띠 · 안쪽 큰 판 12 · 가운데 원판. 빛(pad_glow): 룬 16자 · 얇은 고리 · 가운데 여덟 갈래 별(네온으로 켠다)
#   그림: Cycles 로 돌마다 다른 색 + 얼룩 + 틈 그늘 + 모서리 밝은 선을 구워 붓칠한 느낌으로(1024)
#   쓰기: python3 tools/match_pad.py <출력 폴더>   (bpy 5.x)
import bpy, bmesh, math, os, random, sys

OUT = sys.argv[1] if len(sys.argv) > 1 else "/tmp/pad"
random.seed(12)
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene

RUNES = {  # 엘더 푸사르크풍 획(칸 0~1 × 0~1.6)
    "f": [((.2, 0), (.2, 1.6)), ((.2, 1.05), (.8, 1.6)), ((.2, .6), (.8, 1.15))],
    "u": [((.15, 0), (.15, 1.6)), ((.15, 1.6), (.85, 1.0)), ((.85, 1.0), (.85, 0))],
    "a": [((.25, 0), (.25, 1.6)), ((.25, 1.6), (.8, 1.15)), ((.25, 1.05), (.8, .6))],
    "r": [((.2, 0), (.2, 1.6)), ((.2, 1.6), (.8, 1.25)), ((.8, 1.25), (.2, .85)), ((.2, .85), (.85, 0))],
    "k": [((.75, 1.45), (.2, .8)), ((.2, .8), (.75, .15))],
    "h": [((.15, 0), (.15, 1.6)), ((.85, 0), (.85, 1.6)), ((.15, 1.1), (.85, .55))],
    "n": [((.5, 0), (.5, 1.6)), ((.15, 1.05), (.85, .6))],
    "s": [((.75, 1.6), (.25, 1.1)), ((.25, 1.1), (.75, .65)), ((.75, .65), (.25, 0))],
    "t": [((.5, 0), (.5, 1.6)), ((.5, 1.6), (.1, 1.15)), ((.5, 1.6), (.9, 1.15))],
    "m": [((.1, 0), (.1, 1.6)), ((.9, 0), (.9, 1.6)), ((.1, 1.6), (.9, .9)), ((.9, 1.6), (.1, .9))],
    "l": [((.35, 0), (.35, 1.6)), ((.35, 1.6), (.8, 1.1))],
    "o": [((.15, 0), (.75, .75)), ((.85, 0), (.25, .75)), ((.25, .75), (.5, 1.55)), ((.75, .75), (.5, 1.55))],
}


def wedge(bm, r0, r1, a0, a1, z0, z1, bev, n, rnd, layer, tilt=0.0):
    """고리 조각 돌: 위 모서리를 비스듬히 깎고 가장자리를 살짝 울퉁불퉁하게"""
    def ring(z, inset, wob):
        pts = []
        ia0, ia1 = inset / max(r0, .5), inset / r1
        for i in range(n + 1):
            t = i / n
            a = a0 + ia1 + (a1 - a0 - 2 * ia1) * t
            r = r1 - inset + random.uniform(-wob, wob)
            pts.append((r * math.cos(a), r * math.sin(a)))
        for i in range(n + 1):
            t = 1 - i / n
            a = a0 + ia0 + (a1 - a0 - 2 * ia0) * t
            r = r0 + inset + random.uniform(-wob, wob)
            pts.append((r * math.cos(a), r * math.sin(a)))
        am = (a0 + a1) / 2
        cx, cy = math.cos(am) * (r0 + r1) / 2, math.sin(am) * (r0 + r1) / 2
        return [bm.verts.new((x, y, z + ((x - cx) * math.cos(am) + (y - cy) * math.sin(am)) * tilt)) for x, y in pts]
    lo = ring(z0, 0, 0)
    mid = ring(z1 - bev, 0, .012)
    hi = ring(z1, bev * 1.15, .02)
    fs = [bm.faces.new(hi)]
    for A, B in ((lo, mid), (mid, hi)):
        k = len(A)
        for i in range(k):
            fs.append(bm.faces.new((A[i], A[(i + 1) % k], B[(i + 1) % k], B[i])))
    for f in fs:
        for lp in f.loops:
            lp[layer] = (rnd, random.random() * 0 + rnd, 0, 1)


def disc(bm, r, z0, z1, bev, n, rnd, layer):
    def ring(rr, z):
        return [bm.verts.new((rr * math.cos(2 * math.pi * i / n), rr * math.sin(2 * math.pi * i / n), z)) for i in range(n)]
    lo, mid, hi = ring(r, z0), ring(r, z1 - bev), ring(r - bev, z1)
    fs = [bm.faces.new(hi)]
    for A, B in ((lo, mid), (mid, hi)):
        for i in range(n):
            fs.append(bm.faces.new((A[i], A[(i + 1) % n], B[(i + 1) % n], B[i])))
    for f in fs:
        for lp in f.loops:
            lp[layer] = (rnd, rnd, 0, 1)


def finish(bm, name):
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me); bm.free()
    o = bpy.data.objects.new(name, me)
    sc.collection.objects.link(o)
    return o


def stone():
    bm = bmesh.new()
    ly = bm.loops.layers.float_color.new("rnd")
    disc(bm, 9.35, 0, .28, .04, 72, .02, ly)  # 틈 사이로 보이는 바닥(어둡게)
    N = 22
    for i in range(N):  # 바깥 고리
        a = 2 * math.pi * i / N
        g = .013
        wedge(bm, 8.15, 9.5 + random.uniform(-.06, .06), a + g, a + 2 * math.pi / N - g, 0, .56 + random.uniform(-.03, .03), .09, 4, random.uniform(.35, 1), ly, random.uniform(-.012, .012))
    N = 16  # 룬 띠(조금 낮다)
    for i in range(N):
        a = 2 * math.pi * (i - .5) / N
        wedge(bm, 6.62, 8.02, a + .006, a + 2 * math.pi / N - .006, 0, .42 + random.uniform(-.008, .008), .04, 4, random.uniform(.12, .28), ly)
    cuts, a = [], 0  # 안쪽 큰 판(폭이 제각각)
    N = 12
    w = [random.uniform(.75, 1.25) for _ in range(N)]
    s = sum(w)
    for k in w:
        cuts.append((a, a + 2 * math.pi * k / s)); a += 2 * math.pi * k / s
    for i, (p, q) in enumerate(cuts):
        split = random.uniform(4.4, 5.2) if i % 3 != 1 else None
        rr = random.uniform(.4, .95)
        if split:
            wedge(bm, 3.3, split - .06, p + .018, q - .018, 0, .5 + random.uniform(-.03, .03), .07, 5, rr, ly, random.uniform(-.012, .012))
            wedge(bm, split + .06, 6.48, p + .012, q - .012, 0, .5 + random.uniform(-.03, .03), .07, 6, random.uniform(.4, .95), ly, random.uniform(-.012, .012))
        else:
            wedge(bm, 3.3, 6.48, p + .013, q - .013, 0, .5 + random.uniform(-.03, .03), .07, 6, rr, ly, random.uniform(-.01, .01))
    N = 24  # 가운데 원판 테
    for i in range(8):
        a = 2 * math.pi * i / 8
        wedge(bm, 2.55, 3.16, a + .02, a + 2 * math.pi / 8 - .02, 0, .56, .07, 6, random.uniform(.5, 1), ly)
    disc(bm, 2.42, 0, .47, .06, 48, .3, ly)
    return finish(bm, "pad_stone")


def bar(bm, p, q, w, z0, z1):
    dx, dy = q[0] - p[0], q[1] - p[1]
    L = math.hypot(dx, dy)
    ux, uy = dx / L, dy / L
    nx, ny = -uy * w / 2, ux * w / 2
    # 끝을 붓처럼 비스듬히
    pts = [(p[0] + nx - ux * w * .2, p[1] + ny - uy * w * .2), (p[0] - nx, p[1] - ny), (q[0] - nx + ux * w * .2, q[1] - ny + uy * w * .2), (q[0] + nx, q[1] + ny)]
    lo = [bm.verts.new((x, y, z0)) for x, y in pts]
    hi = [bm.verts.new((x, y, z1)) for x, y in pts]
    bm.faces.new(hi)
    for i in range(4):
        bm.faces.new((lo[i], lo[(i + 1) % 4], hi[(i + 1) % 4], hi[i]))


def hoop(bm, r, w, z0, z1, n=72, gaps=0):
    for i in range(n):
        if gaps and i % (n // gaps) == 0:
            continue
        a, b = 2 * math.pi * i / n, 2 * math.pi * (i + 1) / n
        P = [(r - w / 2, a), (r + w / 2, a), (r + w / 2, b), (r - w / 2, b)]
        vs = [bm.verts.new((x * math.cos(t), x * math.sin(t), z1)) for x, t in P]
        bm.faces.new(vs)


def glow():
    bm = bmesh.new()
    keys = list("fuarkhnstmlo") + list("rtsn")
    for i, k in enumerate(keys):
        a = 2 * math.pi * i / 16
        s = .56
        for p, q in RUNES[k]:
            def tr(v):
                # 룬 위쪽이 바깥을 본다
                lx, ly = (v[0] - .5) * s, (v[1] - .8) * s
                r = 7.32 + ly
                return (r * math.cos(a) + lx * math.sin(a), r * math.sin(a) - lx * math.cos(a))
            bar(bm, tr(p), tr(q), .105, .40, .445)
    hoop(bm, 6.55, .055, 0, .455, 96)
    hoop(bm, 8.085, .055, 0, .455, 96)
    # 가운데: 여덟 갈래 별 + 작은 고리
    for i in range(8):
        a = 2 * math.pi * i / 8
        L = 2.15 if i % 2 == 0 else 1.35
        tip = (L * math.cos(a), L * math.sin(a), .482)
        for sgn in (-1, 1):
            b = a + sgn * math.pi / 8
            r = .52
            v = [bm.verts.new((.18 * math.cos(a), .18 * math.sin(a), .482)), bm.verts.new((r * math.cos(b) * .9, r * math.sin(b) * .9, .482)), bm.verts.new(tip)]
            if sgn < 0:
                v.reverse()
            if sgn > 0 or i % 2 == 0:
                bm.faces.new(v)
    hoop(bm, 1.72, .045, 0, .482, 64)
    hoop(bm, 2.28, .04, 0, .482, 72)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-4)
    o = finish(bm, "pad_glow")
    for p in o.data.polygons:  # 윗면은 위를 보게
        if abs(p.normal.z) > .9 and p.normal.z < 0:
            p.flip()
    return o


def paint(o, res):
    m = bpy.data.materials.new("stone"); m.use_nodes = True
    nt = m.node_tree; nt.nodes.clear(); N = nt.nodes.new; lk = nt.links.new
    out = N("ShaderNodeOutputMaterial"); em = N("ShaderNodeEmission"); lk(em.outputs[0], out.inputs[0])
    vc = N("ShaderNodeVertexColor"); vc.layer_name = "rnd"
    sep = N("ShaderNodeSeparateColor"); lk(vc.outputs[0], sep.inputs[0])
    ramp = N("ShaderNodeValToRGB")
    e = ramp.color_ramp.elements
    e[0].position = 0; e[0].color = (.012, .012, .022, 1)
    e[1].position = 1; e[1].color = (.150, .150, .185, 1)
    for pos, c in ((.2, (.040, .040, .064, 1)), (.45, (.078, .080, .112, 1)), (.7, (.108, .110, .145, 1))):
        x = ramp.color_ramp.elements.new(pos); x.color = c
    lk(sep.outputs[0], ramp.inputs[0])
    tc = N("ShaderNodeTexCoord")
    n1 = N("ShaderNodeTexNoise"); n1.inputs["Scale"].default_value = 1.1; n1.inputs["Detail"].default_value = 3; n1.inputs["Distortion"].default_value = .8
    lk(tc.outputs["Object"], n1.inputs["Vector"])
    r1 = N("ShaderNodeValToRGB"); r1.color_ramp.interpolation = "EASE"
    r1.color_ramp.elements[0].position = .36; r1.color_ramp.elements[0].color = (.62, .60, .70, 1)
    r1.color_ramp.elements[1].position = .64; r1.color_ramp.elements[1].color = (1.35, 1.36, 1.38, 1)
    lk(n1.outputs[0], r1.inputs[0])
    n2 = N("ShaderNodeTexNoise"); n2.inputs["Scale"].default_value = 5.5; n2.inputs["Detail"].default_value = 5
    lk(tc.outputs["Object"], n2.inputs["Vector"])
    r2 = N("ShaderNodeValToRGB"); r2.color_ramp.elements[0].position = .38; r2.color_ramp.elements[0].color = (.80, .80, .84, 1)
    r2.color_ramp.elements[1].position = .62; r2.color_ramp.elements[1].color = (1.12, 1.12, 1.1, 1)
    lk(n2.outputs[0], r2.inputs[0])
    # 금: 보로노이 테두리를 가늘게
    vo = N("ShaderNodeTexVoronoi"); vo.feature = "DISTANCE_TO_EDGE"; vo.inputs["Scale"].default_value = .55
    warp = N("ShaderNodeVectorMath"); warp.operation = "ADD"
    n3 = N("ShaderNodeTexNoise"); n3.inputs["Scale"].default_value = 1.6
    lk(tc.outputs["Object"], n3.inputs["Vector"]); sca = N("ShaderNodeVectorMath"); sca.operation = "SCALE"; sca.inputs[3].default_value = .9
    lk(n3.outputs[1], sca.inputs[0]); lk(tc.outputs["Object"], warp.inputs[0]); lk(sca.outputs[0], warp.inputs[1]); lk(warp.outputs[0], vo.inputs["Vector"])
    r3 = N("ShaderNodeValToRGB"); r3.color_ramp.elements[0].position = .004; r3.color_ramp.elements[0].color = (.35, .35, .4, 1)
    r3.color_ramp.elements[1].position = .02; r3.color_ramp.elements[1].color = (1, 1, 1, 1)
    lk(vo.outputs[0], r3.inputs[0])
    ao = N("ShaderNodeAmbientOcclusion"); ao.inputs["Distance"].default_value = .55; ao.samples = 16
    r4 = N("ShaderNodeValToRGB"); r4.color_ramp.elements[0].position = .25; r4.color_ramp.elements[0].color = (.18, .16, .26, 1)
    r4.color_ramp.elements[1].position = .95; r4.color_ramp.elements[1].color = (1, 1, 1, 1)
    lk(ao.outputs[1], r4.inputs[0])
    # 모서리 밝은 선: 둥글린 법선과 원래 법선이 다른 곳
    bv = N("ShaderNodeBevel"); bv.inputs[0].default_value = .11; bv.samples = 12
    geo = N("ShaderNodeNewGeometry"); dot = N("ShaderNodeVectorMath"); dot.operation = "DOT_PRODUCT"
    lk(bv.outputs[0], dot.inputs[0]); lk(geo.outputs["Normal"], dot.inputs[1])
    r5 = N("ShaderNodeValToRGB"); r5.color_ramp.elements[0].position = .86; r5.color_ramp.elements[0].color = (1, 1, 1, 1)
    r5.color_ramp.elements[1].position = .99; r5.color_ramp.elements[1].color = (0, 0, 0, 1)
    lk(dot.outputs["Value"], r5.inputs[0])

    def mul(a, b):
        x = N("ShaderNodeMix"); x.data_type = "RGBA"; x.blend_type = "MULTIPLY"; x.inputs[0].default_value = 1; x.clamp_result = False
        lk(a, x.inputs[6]); lk(b, x.inputs[7]); return x.outputs[2]
    c = ramp.outputs[0]
    for r in (r1, r2, r3, r4):
        c = mul(c, r.outputs[0])
    edge = N("ShaderNodeMix"); edge.data_type = "RGBA"; edge.blend_type = "ADD"
    ec = N("ShaderNodeRGB"); ec.outputs[0].default_value = (.085, .088, .12, 1)
    em2 = mul(ec.outputs[0], r2.outputs[0]); em3 = mul(em2, r4.outputs[0])
    lk(r5.outputs[0], edge.inputs[0]); lk(c, edge.inputs[6]); lk(em3, edge.inputs[7])
    lk(edge.outputs[2], em.inputs[0])
    o.data.materials.append(m)
    # UV
    bpy.context.view_layer.objects.active = o; o.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=1.0, island_margin=.004, scale_to_bounds=False)
    bpy.ops.object.mode_set(mode="OBJECT")
    img = bpy.data.images.new("bake", res, res)
    t = N("ShaderNodeTexImage"); t.image = img; nt.nodes.active = t
    sc.render.engine = "CYCLES"; sc.cycles.samples = 24; sc.cycles.device = "CPU"
    sc.render.bake.margin = 6
    bpy.ops.object.bake(type="EMIT")
    img.filepath_raw = os.path.join(OUT, "pad_stone.png"); img.file_format = "PNG"; img.save()
    return img


def preview(st, gl, img):
    m = bpy.data.materials.new("p"); m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]; t = m.node_tree.nodes.new("ShaderNodeTexImage"); t.image = img
    m.node_tree.links.new(t.outputs[0], b.inputs[0]); b.inputs["Roughness"].default_value = .85
    st.data.materials.clear(); st.data.materials.append(m)
    g = bpy.data.materials.new("g"); g.use_nodes = True
    b = g.node_tree.nodes["Principled BSDF"]; b.inputs["Emission Color"].default_value = (.12, .38, 1, 1); b.inputs["Emission Strength"].default_value = 6
    gl.data.materials.append(g)
    cam = bpy.data.objects.new("c", bpy.data.cameras.new("c")); sc.collection.objects.link(cam); sc.camera = cam
    cam.location = (0, -17, 13)
    cam.rotation_euler = (math.radians(53), 0, 0)
    l = bpy.data.objects.new("s", bpy.data.lights.new("s", "SUN")); l.data.energy = 4; l.rotation_euler = (.6, .5, 0); sc.collection.objects.link(l)
    w = bpy.data.worlds.new("w"); sc.world = w; w.use_nodes = True; w.node_tree.nodes["Background"].inputs[0].default_value = (.1, .1, .16, 1)
    sc.render.resolution_x, sc.render.resolution_y = 1100, 760
    sc.cycles.samples = 24; sc.view_settings.view_transform = "Standard"
    sc.render.filepath = os.path.join(OUT, "preview.png"); bpy.ops.render.render(write_still=True)


def export(objs, path):
    for x in sc.objects:
        x.select_set(False)
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.export_scene.fbx(filepath=path, use_selection=True, object_types={"MESH"}, mesh_smooth_type="FACE", bake_space_transform=True, axis_forward="-Z", axis_up="Y")


st, gl = stone(), glow()
print("삼각형", sum(len(p.vertices) - 2 for p in st.data.polygons), sum(len(p.vertices) - 2 for p in gl.data.polygons))
img = paint(st, 1024)
preview(st, gl, img)
for o in (st, gl):
    o.data.materials.clear()
    for c in list(o.data.color_attributes):  # 남겨 두면 로블록스가 정점 색으로 곱해 돌이 누렇게 된다
        o.data.color_attributes.remove(c)
export([st, gl], os.path.join(OUT, "ds_matchpad_v1.fbx"))
