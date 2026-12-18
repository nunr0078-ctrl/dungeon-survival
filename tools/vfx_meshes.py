# 이펙트용 3D 조각 만들기 (12-11, 6.5-B 이펙트 2차) — 블렌더 안에서 실행
#   규칙(docs/VFX_GUIDE.md): 단순한 조각 · 같은 조각을 모양만 다르게 2~3벌(로블록스에서 몇 프레임마다 바꿔 끼워 번쩍이게)
#   블렌더 Z 가 위, −Y 가 앞. FBX 로 내보내면 로블록스에서 Y 가 위, −Z(LookVector)가 앞.
#   쓰기(블렌더): exec(open(r"...\tools\vfx_meshes.py", encoding="utf-8").read()); build_all(r"...\vfx\ds_vfx_v1.fbx")
import math
import random

import bmesh
import bpy
from mathutils import Matrix, Vector, noise

COL = "DS_VFX"
_col = None


def collection():
    global _col
    c = bpy.data.collections.get(COL)
    if c:
        for o in list(c.objects):
            bpy.data.objects.remove(o, do_unlink=True)
    else:
        c = bpy.data.collections.new(COL)
        bpy.context.scene.collection.children.link(c)
    _col = c
    return c


def make(name, verts, faces):
    me = bpy.data.meshes.new(name)
    me.from_pydata([tuple(v) for v in verts], [], faces)
    me.validate()
    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    bmesh.ops.dissolve_degenerate(bm, edges=bm.edges, dist=1e-5)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me)
    bm.free()
    me.update()
    ob = bpy.data.objects.new(name, me)
    _col.objects.link(ob)
    return ob


class Geo:
    def __init__(self):
        self.v = []
        self.f = []

    def add(self, verts, faces, mat=None):
        n = len(self.v)
        for p in verts:
            p = Vector(p)
            self.v.append(mat @ p if mat else p)
        for f in faces:
            self.f.append(tuple(i + n for i in f))

    def build(self, name):
        return make(name, self.v, self.f)


def frame(t):
    """접선 t 에 수직인 두 축."""
    t = t.normalized()
    ref = Vector((1, 0, 0)) if abs(t.x) < 0.9 else Vector((0, 1, 0))
    n = (ref - t * ref.dot(t)).normalized()
    return n, t.cross(n)


def tube(spine, radii, sides, rng, jitter=0.0, flat=1.0, cap=True, rot=0.0):
    """spine 을 따라 고리를 세워 잇는다. 마지막은 한 점으로 모은다. flat<1 이면 한쪽으로 납작."""
    verts, faces = [], []
    m = len(spine)
    jit = [1 + rng.uniform(-jitter, jitter) for _ in range(sides)]
    for i in range(m - 1):
        t = spine[min(i + 1, m - 1)] - spine[max(i - 1, 0)]
        n, b = frame(t)
        for k in range(sides):
            a = rot + k / sides * math.tau
            verts.append(spine[i] + (n * math.cos(a) + b * math.sin(a) * flat) * radii[i] * jit[k])
    verts.append(spine[-1])
    tip = len(verts) - 1
    for i in range(m - 2):
        for k in range(sides):
            a, b_ = i * sides + k, i * sides + (k + 1) % sides
            faces.append((a, b_, b_ + sides, a + sides))
    last = (m - 2) * sides
    for k in range(sides):
        faces.append((last + k, last + (k + 1) % sides, tip))
    if cap:
        faces.append(tuple(reversed(range(sides))))
    return verts, faces


def cone(base_c, apex, rb, sides, rng):
    t = apex - base_c
    n, b = frame(t)
    a0 = rng.uniform(0, math.tau)
    verts = [base_c + (n * math.cos(a0 + k / sides * math.tau) + b * math.sin(a0 + k / sides * math.tau)) * rb for k in range(sides)]
    verts.append(apex)
    faces = [(k, (k + 1) % sides, sides) for k in range(sides)]
    faces.append(tuple(reversed(range(sides))))
    return verts, faces


def ico(radius, sub):
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=radius)
    verts = [v.co.copy() for v in bm.verts]
    faces = [tuple(v.index for v in f.verts) for f in bm.faces]
    bm.free()
    return verts, faces


# ---------------------------------------------------------------- 가시 폭발(속 덩이 + 길고 짧은 가시)
def spike_burst(name, seed):
    rng = random.Random(seed)
    g = Geo()
    cv, cf = ico(0.4, 1)
    cv = [v * rng.uniform(0.85, 1.15) for v in cv]
    g.add(cv, cf)
    dirs, _ = ico(1.0, 1)  # 고르게 퍼진 12방향(정이십면체) — 이 중 6개는 길게
    rng.shuffle(dirs)
    extra, _ = ico(1.0, 2)
    rng.shuffle(extra)
    for i, d in enumerate(dirs + extra[:6]):
        d = (d + Vector((rng.uniform(-0.25, 0.25), rng.uniform(-0.25, 0.25), rng.uniform(-0.25, 0.25)))).normalized()
        L = rng.uniform(1.25, 1.75) if i < 6 else rng.uniform(0.7, 1.1)
        rb = rng.uniform(0.15, 0.23) if i < 6 else rng.uniform(0.1, 0.16)
        g.add(*cone(d * 0.22, d * L, rb, 4, rng))
    return g.build(name)


# ---------------------------------------------------------------- 불꽃 혀
def tongue(rng, H, R, sway=0.3, m=9, sides=6):
    fx, fy = rng.uniform(0.8, 1.6), rng.uniform(0.8, 1.6)
    px, py = rng.uniform(0, math.tau), rng.uniform(0, math.tau)
    ax, ay = rng.uniform(0.5, 1.0) * sway, rng.uniform(0.5, 1.0) * sway
    spine, radii = [], []
    for i in range(m):
        s = i / (m - 1)
        spine.append(Vector((ax * math.sin(s * math.pi * fx + px) * s * H * 0.5, ay * math.sin(s * math.pi * fy + py) * s * H * 0.5, s * H)))
        belly = math.sin(min(1.0, s / 0.28) * math.pi / 2) * 0.4 + 0.6
        radii.append(R * belly * (1 - s) ** 0.8 * (1 + 0.18 * math.sin(s * 8 + px)))
    return tube(spine, radii, sides, rng, jitter=0.14, flat=rng.uniform(0.7, 1.0), rot=rng.uniform(0, 1))


def flame(name, seed):
    rng = random.Random(seed)
    g = Geo()
    g.add(*tongue(rng, 2.2, 0.42))
    # 곁가지 하나
    v, f = tongue(rng, 1.2, 0.24, 0.4, 7, 5)
    g.add(v, f, Matrix.Translation((rng.uniform(-0.25, 0.25), rng.uniform(-0.25, 0.25), 0)) @ Matrix.Rotation(rng.uniform(0.25, 0.5), 4, "X"))
    return g.build(name)


def flame_crown(name, seed):
    rng = random.Random(seed)
    g = Geo()
    n = 6
    g.add(*tongue(rng, 2.3, 0.4, 0.22))
    for k in range(n):
        a = k / n * math.tau + rng.uniform(-0.3, 0.3)
        H = rng.uniform(1.0, 1.8)
        v, f = tongue(rng, H, rng.uniform(0.26, 0.36), 0.3, 8, 5)
        lean = Matrix.Rotation(rng.uniform(0.3, 0.6), 4, "X")
        spin = Matrix.Rotation(a, 4, "Z")
        g.add(v, f, spin @ Matrix.Translation((0, -0.3, 0)) @ lean)
    return g.build(name)


# ---------------------------------------------------------------- 수정·얼음 가시(여섯 모, 모서리는 곧게)
def crystal(rng, H=2.1, R=0.33, sides=6):
    ang = [k / sides * math.tau + rng.uniform(-0.2, 0.2) for k in range(sides)]
    rad = [rng.uniform(0.8, 1.15) for _ in range(sides)]
    tipo = Vector((rng.uniform(-0.12, 0.12), rng.uniform(-0.12, 0.12), H))
    levels = [(0.0, 0.78), (H * 0.22, 1.08), (H * 0.74, 0.86)]
    verts, faces = [], []
    for z, k in levels:
        dx, dy = tipo.x * z / H, tipo.y * z / H
        for i in range(sides):
            verts.append(Vector((math.cos(ang[i]) * R * rad[i] * k + dx, math.sin(ang[i]) * R * rad[i] * k + dy, z)))
    verts.append(tipo)
    tip = len(verts) - 1
    for l in range(len(levels) - 1):
        for i in range(sides):
            a, b = l * sides + i, l * sides + (i + 1) % sides
            faces.append((a, b, b + sides, a + sides))
    last = (len(levels) - 1) * sides
    for i in range(sides):
        faces.append((last + i, last + (i + 1) % sides, tip))
    faces.append(tuple(reversed(range(sides))))
    return verts, faces


def shard(name, seed, cluster=False):
    rng = random.Random(seed)
    g = Geo()
    g.add(*crystal(rng))
    if cluster:
        for k in range(3):
            a = k / 3 * math.tau + rng.uniform(-0.4, 0.4)
            s = rng.uniform(0.42, 0.62)
            m = Matrix.Rotation(a, 4, "Z") @ Matrix.Translation((0, -0.22, 0)) @ Matrix.Rotation(rng.uniform(0.35, 0.6), 4, "X") @ Matrix.Scale(s, 4)
            g.add(*crystal(rng), mat=m)
    return g.build(name)


# ---------------------------------------------------------------- 돌 조각 · 돌 가시
def rock(name, seed):
    rng = random.Random(seed)
    v, f = ico(0.5, 2)
    sc = Vector((rng.uniform(0.85, 1.15), rng.uniform(0.7, 1.0), rng.uniform(0.6, 0.85)))
    v = [Vector((p.x * sc.x, p.y * sc.y, p.z * sc.z)) * rng.uniform(0.74, 1.22) for p in v]
    return make(name, v, f)


def rock_spike(name, seed):
    rng = random.Random(seed)
    sides = 5
    ang = [k / sides * math.tau + rng.uniform(-0.3, 0.3) for k in range(sides)]
    verts, faces = [], []
    tip = Vector((rng.uniform(-0.25, 0.25), rng.uniform(-0.25, 0.25), 2.0))
    levels = [(0.0, 0.5), (0.65, 0.36), (1.35, 0.19)]
    for z, r in levels:
        for i in range(sides):
            rr = r * rng.uniform(0.78, 1.2)
            verts.append(Vector((math.cos(ang[i]) * rr + tip.x * (z / 2) ** 1.5, math.sin(ang[i]) * rr + tip.y * (z / 2) ** 1.5, z)))
    verts.append(tip)
    for l in range(2):
        for i in range(sides):
            a, b = l * sides + i, l * sides + (i + 1) % sides
            faces.append((a, b, b + sides, a + sides))
    for i in range(sides):
        faces.append((2 * sides + i, 2 * sides + (i + 1) % sides, 3 * sides))
    faces.append(tuple(reversed(range(sides))))
    return make(name, verts, faces)


# ---------------------------------------------------------------- 충격 고리(바깥이 솟은 쐐기 단면) · 끊어진 고리
def ring_wave(name, seed, arcs=0):
    rng = random.Random(seed)
    g = Geo()
    spans = [(0.0, math.tau)] if arcs == 0 else []
    if arcs:
        a = rng.uniform(0, 1)
        for k in range(arcs):
            w = math.tau / arcs
            spans.append((a + k * w + rng.uniform(0.05, 0.2), a + (k + 1) * w - rng.uniform(0.05, 0.2)))
    for a0, a1 in spans:
        seg = max(6, int((a1 - a0) / math.tau * 44))
        verts, faces = [], []
        for i in range(seg + 1):
            u = i / seg
            a = a0 + (a1 - a0) * u
            k = 1.0 if arcs == 0 else max(0.03, math.sin(math.pi * u) ** 0.6)
            h = rng.uniform(0.15, 0.27) * k
            ro = 1.0 + rng.uniform(-0.02, 0.02)
            rp = ro - 0.075 * k
            ri = ro - (0.3 + rng.uniform(-0.03, 0.03)) * k
            c, s = math.cos(a), math.sin(a)
            verts += [Vector((c * ro, s * ro, 0)), Vector((c * rp, s * rp, h)), Vector((c * ri, s * ri, 0))]
        n = seg if arcs else seg
        for i in range(n):
            a, b = i * 3, (i + 1) * 3
            faces += [(a, b, b + 1, a + 1), (a + 1, b + 1, b + 2, a + 2), (a + 2, b + 2, b, a)]
        g.add(verts, faces)
    return g.build(name)


# ---------------------------------------------------------------- 찢어진 구 껍질
def shell_torn(name, seed):
    rng = random.Random(seed)
    off = Vector((rng.uniform(0, 50), rng.uniform(0, 50), rng.uniform(0, 50)))
    v, f = ico(1.0, 4)
    keep = []
    for face in f:
        c = (v[face[0]] + v[face[1]] + v[face[2]]) / 3
        nz = noise.noise(c * 1.7 + off) + 0.45 * noise.noise(c * 4.3 + off)
        if nz < 0.08:
            keep.append(face)
    return make(name, v, keep)


# ---------------------------------------------------------------- 검기 초승달(눕힌 날, 가운데가 앞)
def crescent(name, swoosh=False):
    N = 30
    R, W = 1.0, 0.3
    span = math.radians(78)
    verts, faces = [], []
    for i in range(N + 1):
        u = i / N * 2 - 1
        th = u * span
        if swoosh:
            q = (u + 1) / 2
            w = W * 2.9 * q**0.55 * (1 - q) ** 1.5 + 0.004
        else:
            w = W * max(0.0, math.cos(u * math.pi / 2)) ** 0.8 + 0.004
        h = 0.2 * w
        sx, sy = math.sin(th), -math.cos(th)
        verts += [Vector((sx * R, sy * R, 0)), Vector((sx * (R - w * 0.4), sy * (R - w * 0.4), h)), Vector((sx * (R - w), sy * (R - w), 0)), Vector((sx * (R - w * 0.4), sy * (R - w * 0.4), -h))]
    for i in range(N):
        a, b = i * 4, (i + 1) * 4
        for k in range(4):
            faces.append((a + k, b + k, b + (k + 1) % 4, a + (k + 1) % 4))
    return make(name, verts, faces)


# ---------------------------------------------------------------- 회오리 띠(원뿔을 감아 오르는 리본)
def tornado(name, turns, ribbons, hw0):
    g = Geo()
    M = 56
    for r in range(ribbons):
        ph = r / ribbons * math.tau
        verts, faces = [], []
        for i in range(M + 1):
            s = i / M
            a = ph + s * turns * math.tau
            rad = 0.22 + 0.78 * s**0.9
            z = 2.0 * s
            hw = hw0 * math.sin(math.pi * s) ** 0.55 + 0.006
            verts += [Vector((math.cos(a) * rad, math.sin(a) * rad, z - hw)), Vector((math.cos(a) * (rad + 0.07), math.sin(a) * (rad + 0.07), z + hw))]
        for i in range(M):
            a = i * 2
            faces.append((a, a + 2, a + 3, a + 1))
        g.add(verts, faces)
    return g.build(name)


# ---------------------------------------------------------------- 번개 줄기(위 z=4 에서 아래 z=0 으로)
def zig(rng, p0, p1, rough, levels):
    pts = [p0, p1]
    for _ in range(levels):
        out = [pts[0]]
        for a, b in zip(pts[:-1], pts[1:]):
            mid = (a + b) / 2 + Vector((rng.uniform(-rough, rough), rng.uniform(-rough, rough), rng.uniform(-rough, rough) * 0.3))
            out += [mid, b]
        pts = out
        rough *= 0.58
    return pts


def bolt(name, seed):
    rng = random.Random(seed)
    g = Geo()
    main = zig(rng, Vector((rng.uniform(-0.3, 0.3), rng.uniform(-0.3, 0.3), 4.0)), Vector((0, 0, 0)), 0.55, 4)
    n = len(main)
    g.add(*tube(main, [0.1 - 0.065 * i / n for i in range(n)], 4, rng, cap=True))
    for _ in range(rng.randint(2, 3)):
        k = rng.randint(3, n - 5)
        a = main[k]
        d = Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), -rng.uniform(0.4, 1.0))).normalized() * rng.uniform(0.9, 1.6)
        br = zig(rng, a, a + d, 0.25, 3)
        g.add(*tube(br, [0.05 - 0.035 * i / len(br) for i in range(len(br))], 4, rng, cap=False))
    return g.build(name)


# ---------------------------------------------------------------- 원뿔 껍질(돌진·파동 머리, 끝이 앞 −Y) · 가는 빛살
def cone_shell(name, seed=5):
    rng = random.Random(seed)
    seg, rings = 14, 6
    verts, faces = [Vector((0, -0.85, 0))], []
    for r in range(1, rings + 1):
        s = r / rings
        for k in range(seg):
            a = k / seg * math.tau
            rad = 0.62 * math.sqrt(s)
            y = -0.85 + 1.7 * s + (rng.uniform(-0.16, 0.16) if r == rings else 0)
            verts.append(Vector((math.cos(a) * rad, y, math.sin(a) * rad)))
    for k in range(seg):
        faces.append((0, 1 + k, 1 + (k + 1) % seg))
    for r in range(rings - 1):
        for k in range(seg):
            a, b = 1 + r * seg + k, 1 + r * seg + (k + 1) % seg
            faces.append((a, a + seg, b + seg, b))
    return make(name, verts, faces)


def spindle(name):
    sides = 4
    verts = [Vector((0, 0, 0))]
    for k in range(sides):
        a = k / sides * math.tau + math.pi / 4
        verts.append(Vector((math.cos(a) * 0.13, math.sin(a) * 0.13, 1.3)))
    verts.append(Vector((0, 0, 4.0)))
    faces = []
    for k in range(sides):
        a, b = 1 + k, 1 + (k + 1) % sides
        faces += [(0, b, a), (a, b, sides + 1)]
    return make(name, verts, faces)


def build_all(fbx_path=None):
    collection()
    obs = []
    for i, n in enumerate("abc"):
        obs.append(spike_burst("spike_burst_" + n, 100 + i))
        obs.append(flame("flame_" + n, 200 + i))
        obs.append(shard("shard_" + n, 300 + i, cluster=(n == "c")))
        obs.append(rock("rock_" + n, 400 + i))
        obs.append(bolt("bolt_" + n, 500 + i))
    for i, n in enumerate("ab"):
        obs.append(flame_crown("flame_crown_" + n, 600 + i))
        obs.append(rock_spike("rock_spike_" + n, 700 + i))
        obs.append(shell_torn("shell_torn_" + n, 800 + i))
    obs.append(ring_wave("ring_wave_a", 900, 0))
    obs.append(ring_wave("ring_wave_b", 901, 5))
    obs.append(crescent("crescent_a", False))
    obs.append(crescent("crescent_b", True))
    obs.append(tornado("tornado_a", 2.0, 2, 0.17))
    obs.append(tornado("tornado_b", 3.0, 3, 0.09))
    obs.append(cone_shell("cone_shell"))
    obs.append(spindle("spindle"))
    # 한 줄로 늘어놓기(보기 편하게) — 내보낼 때는 각자 원점 그대로
    info = []
    for k, o in enumerate(obs):
        me = o.data
        xs = [v.co.x for v in me.vertices]
        ys = [v.co.y for v in me.vertices]
        zs = [v.co.z for v in me.vertices]
        info.append("%s tris=%d size=(%.2f,%.2f,%.2f) min=(%.2f,%.2f,%.2f)" % (o.name, sum(len(p.vertices) - 2 for p in me.polygons), max(xs) - min(xs), max(ys) - min(ys), max(zs) - min(zs), min(xs), min(ys), min(zs)))
        o.location = ((k % 8) * 3.2, -(k // 8) * 4.5, 0)
    if fbx_path:
        for o in bpy.data.objects:
            o.select_set(o.name in _col.objects)
        bpy.context.view_layer.objects.active = obs[0]
        bpy.ops.export_scene.fbx(filepath=fbx_path, use_selection=True, object_types={"MESH"}, mesh_smooth_type="FACE", bake_space_transform=True, axis_forward="-Z", axis_up="Y")
    return info


# ---------------------------------------------------------------- 12-12 대지 가르기 v3: 틈이 벌어진 바위 가시(껍질 조각) + 속 심지
#   껍질 = 높이 3토막(맨 아래 토막은 세로로 3쪽) 사이에 틈을 두고 살짝 비튼 것 → 속 심지(Neon 주황)가 틈으로 새어 나와 빛나는 금처럼 보인다
#   원점: 밑동 가운데(z=0), 높이 2.0
def _qprofile(z, rng_r):
    return 0.58 * max(0.0, 1 - z / 2.05) ** 0.85 * rng_r


def _frustum(g, z0, z1, a0, a1, sides, rad, jag, rng, tilt, shrink=0.0):
    """z0~z1, 각 a0~a1(라디안) 부채꼴 기둥(닫힌 덩어리). a1-a0 == tau 이면 통짜."""
    full = abs((a1 - a0) - math.tau) < 1e-6
    n = sides if full else max(2, sides)
    angs = [a0 + (a1 - a0) * k / (n if full else n - 1) for k in range(n)]
    ring = []
    for z in (z0, z1):
        row = []
        for a in angs:
            r = rad(z) * rng.uniform(1 - jag, 1 + jag) - shrink
            row.append(Vector((math.cos(a) * r, math.sin(a) * r, z)))
        ring.append(row)
    verts = ring[0] + ring[1]
    faces = []
    m = len(angs)
    if full:
        for i in range(m):
            a, b = i, (i + 1) % m
            faces.append((a, b, b + m, a + m))
        faces.append(tuple(reversed(range(m))))
        faces.append(tuple(range(m, 2 * m)))
    else:
        c0 = Vector((0, 0, z0))
        c1 = Vector((0, 0, z1))
        verts += [c0, c1]
        ci0, ci1 = 2 * m, 2 * m + 1
        for i in range(m - 1):
            faces.append((i, i + 1, i + 1 + m, i + m))
            faces.append((ci0, i + 1, i))
            faces.append((ci1, i + m, i + 1 + m))
        faces.append((ci0, 0, m, ci1))
        faces.append((ci0, ci1, 2 * m - 1, m - 1))
    rot = Matrix.Rotation(tilt[0], 4, "X") @ Matrix.Rotation(tilt[1], 4, "Y")
    pivot = Vector((0, 0, z0))
    verts = [pivot + (rot @ (v - pivot)) for v in verts]
    g.add(verts, faces)


def quake_rock(name, seed):
    rng = random.Random(seed)
    g = Geo()
    sides = 7
    rr = rng.uniform(0.92, 1.08)
    bend = Vector((rng.uniform(-0.18, 0.18), rng.uniform(-0.18, 0.18)))

    def rad(z):
        return _qprofile(z, rr)

    gap = 0.07
    # 맨 아래 토막: 세로로 3쪽(각 사이 틈)
    off = rng.uniform(0, math.tau)
    for k in range(3):
        a0 = off + k * math.tau / 3 + 0.09
        a1 = off + (k + 1) * math.tau / 3 - 0.09
        sub = Geo()
        _frustum(sub, 0.0, 0.72, a0, a1, 4, rad, 0.12, rng, (rng.uniform(-0.05, 0.05), rng.uniform(-0.05, 0.05)))
        mid = (a0 + a1) / 2
        push = Vector((math.cos(mid) * 0.05, math.sin(mid) * 0.05, 0))
        g.add([v + push for v in sub.v], sub.f)
    # 가운데 토막
    z1 = 0.72 + gap
    sub = Geo()
    _frustum(sub, z1, 1.38, 0, math.tau, sides, rad, 0.14, rng, (rng.uniform(-0.08, 0.08), rng.uniform(-0.08, 0.08)))
    g.add([v + Vector((bend.x * 0.4, bend.y * 0.4, 0)) for v in sub.v], sub.f)
    # 꼭대기(뾰족)
    z2 = 1.38 + gap
    n = 5
    base = []
    for i in range(n):
        a = i / n * math.tau + rng.uniform(-0.25, 0.25)
        r = rad(z2) * rng.uniform(0.85, 1.15)
        base.append(Vector((math.cos(a) * r + bend.x, math.sin(a) * r + bend.y, z2)))
    tip = Vector((bend.x * 1.6 + rng.uniform(-0.06, 0.06), bend.y * 1.6 + rng.uniform(-0.06, 0.06), 2.0))
    faces = [(i, (i + 1) % n, n) for i in range(n)] + [tuple(reversed(range(n)))]
    g.add(base + [tip], faces)
    return g.build(name)


def quake_core(name, seed):
    """속 심지: 껍질보다 조금 가는 매끈한 뿔(틈으로 보이는 빛)."""
    rng = random.Random(seed)
    sides = 6
    verts, faces = [], []
    lv = [(0.0, 0.43), (0.7, 0.34), (1.4, 0.18)]
    for z, r in lv:
        for i in range(sides):
            a = i / sides * math.tau
            verts.append(Vector((math.cos(a) * r, math.sin(a) * r, z)))
    verts.append(Vector((0, 0, 1.92)))
    for l in range(2):
        for i in range(sides):
            a, b = l * sides + i, l * sides + (i + 1) % sides
            faces.append((a, b, b + sides, a + sides))
    for i in range(sides):
        faces.append((2 * sides + i, 2 * sides + (i + 1) % sides, 3 * sides))
    faces.append(tuple(reversed(range(sides))))
    return make(name, verts, faces)


def build_quake(fbx_path=None):
    collection()
    obs = [quake_rock("quake_rock_a", 1101), quake_rock("quake_rock_b", 1102), quake_rock("quake_rock_c", 1103), quake_core("quake_core", 1200)]
    info = []
    for k, o in enumerate(obs):
        me = o.data
        xs = [v.co.x for v in me.vertices]; ys = [v.co.y for v in me.vertices]; zs = [v.co.z for v in me.vertices]
        info.append("%s tris=%d size=(%.2f,%.2f,%.2f) min=(%.2f,%.2f,%.2f)" % (o.name, sum(len(p.vertices) - 2 for p in me.polygons), max(xs) - min(xs), max(ys) - min(ys), max(zs) - min(zs), min(xs), min(ys), min(zs)))
        o.location = (k * 2.0, 0, 0)
    if fbx_path:
        for o in bpy.data.objects:
            o.select_set(o.name in _col.objects)
        bpy.context.view_layer.objects.active = obs[0]
        bpy.ops.export_scene.fbx(filepath=fbx_path, use_selection=True, object_types={"MESH"}, mesh_smooth_type="FACE", bake_space_transform=True, axis_forward="-Z", axis_up="Y")
    return info


# ---------------------------------------------------------------- 12-18 밤 상태 이상 조각(사용자 「기절 별·독 방울을 그림 한 장으로 쓰지 말라」)
#   star_puff: 다섯 갈래 깎은 별(테두리 날 + 앞뒤 가운데가 솟은 결정 면 20장 + 두께 띠) — 앞 = −Y(로블록스 −Z)
#   bubble_a/b: 살짝 일렁이는 방울(정이십면체 3단 + 잡음) — 유리 + 막 + 속 심지로 겹쳐 씀
def star_puff(name, arms=5, R=1.0, r=0.43, d=0.36, rim=0.07):
    verts, faces = [], []
    ring = []
    for i in range(arms * 2):
        a = math.pi / 2 + i / (arms * 2) * math.tau
        rr = R if i % 2 == 0 else r
        ring.append((math.cos(a) * rr, math.sin(a) * rr))
    n = len(ring)
    for x, z in ring:  # 앞 테두리
        verts.append(Vector((x, -rim, z)))
    for x, z in ring:  # 뒤 테두리
        verts.append(Vector((x, rim, z)))
    cf = len(verts); verts.append(Vector((0, -d, 0)))
    cb = len(verts); verts.append(Vector((0, d, 0)))
    for i in range(n):
        j = (i + 1) % n
        faces.append((cf, j, i))
        faces.append((cb, n + i, n + j))
        faces.append((i, j, n + j, n + i))
    return make(name, verts, faces)


def bubble(name, seed, R=0.5, wob=0.035, squash=1.0):
    rng = random.Random(seed)
    off = Vector((rng.uniform(0, 50), rng.uniform(0, 50), rng.uniform(0, 50)))
    vs, fs = ico(R, 3)
    out = []
    for v in vs:
        k = 1 + wob * noise.noise(v * 2.6 + off) * 2
        out.append(Vector((v.x * k, v.y * k, v.z * k * squash)))
    ob = make(name, out, fs)
    for p in ob.data.polygons:
        p.use_smooth = True
    return ob


def build_status(fbx_path=None):
    collection()
    obs = [star_puff("star_puff"), bubble("bubble_a", 31), bubble("bubble_b", 32, wob=0.05, squash=0.92)]
    info = []
    for k, o in enumerate(obs):
        me = o.data
        xs = [v.co.x for v in me.vertices]; ys = [v.co.y for v in me.vertices]; zs = [v.co.z for v in me.vertices]
        info.append("%s tris=%d size=(%.2f,%.2f,%.2f)" % (o.name, sum(len(p.vertices) - 2 for p in me.polygons), max(xs) - min(xs), max(ys) - min(ys), max(zs) - min(zs)))
        o.location = (k * 2.5, 0, 0)
    if fbx_path:
        for o in bpy.data.objects:
            o.select_set(o.name in _col.objects)
        bpy.context.view_layer.objects.active = obs[0]
        bpy.ops.export_scene.fbx(filepath=fbx_path, use_selection=True, object_types={"MESH"}, mesh_smooth_type="FACE", bake_space_transform=True, axis_forward="-Z", axis_up="Y")
    return info
