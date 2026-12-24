# 2층 네 구역 소품을 블렌더로 직접 만드는 도구 (assets/floor2/2층_시안_*.jpg 의 번호를 따라 만듦). 재료 함수는 cave_props.py 의 Prop 을 그대로 씀
#   python3 tools/floor2_props.py <출력 폴더|-> [모아보기.png] [이름,이름,…]      → floor2_props.fbx · floor2_props.json
# 바위·돌은 밝은 바탕색 하나로 만들고 게임에서 구역마다 물들임(붉은 절벽 · 검은 바위 · 잿빛 돌 · 모랫빛 유적) → 한 모형을 여러 구역이 같이 씀
# 재질 「Earth」 = 땅과 이어지는 흙더미(꼭짓점은 흰빛 × 그늘, 게임에서 그 구역 땅과 같은 재질·색) · 「Canopy」 = 나뭇잎 덩이
import sys, os, math
_here = os.path.dirname(os.path.abspath(__file__)); _src = open(os.path.join(_here, "cave_props.py"), encoding="utf-8").read()
_a = sys.argv[1:]; OUT = None if not _a or _a[0] == "-" else _a[0]; SHOT = _a[1] if len(_a) > 1 and _a[1] != "-" else None; ONLY = _a[2].split(",") if len(_a) > 2 else None
exec(compile(_src[:_src.index("# ════ 비석·벽·바닥 뼈대 ════")], "kit", "exec"))
exec(compile(_src[_src.index("def main():"):_src.rindex("main()")].replace("cave_props", "floor2_props").replace("Floor1Props", "Floor2Props").replace("bpy.ops.render.render(write_still=True, scene=sc.name)", "sc.render.engine = 'CYCLES'; sc.cycles.samples = 14; sc.cycles.use_denoising = False; sc.cycles.max_bounces = 2; bpy.ops.render.render(write_still=True, scene=sc.name)"), "kit2", "exec"))
MATS.update(Earth=1, Canopy=1, Wax=.6)
EARTH = (236, 232, 226); BARK, BARK_D, BARK_L = (112, 96, 80), (74, 64, 56), (146, 128, 106); ASH, ASH_D = (148, 144, 136), (104, 100, 95)
LEAF, LEAF_D, LEAF_L = (52, 84, 60), (26, 48, 40), (78, 112, 74); TEAL = (54, 96, 88); DRY, DRY_D = (128, 104, 70), (84, 66, 46); DEADLEAF = ((112, 82, 50), (92, 66, 42), (128, 96, 56), (78, 60, 44), (100, 84, 52)); HIDE, HIDE_D = (104, 80, 60), (70, 54, 44)


RT = [None]  # 큰 돌 하나에 남길 면 수(수백 개씩 서는 절벽은 적게)
_rough = roughen
def roughen(bm, k, R, amp=1.0, target=None): return _rough(bm, k, R, amp, target or RT[0])


def leaf(p, b, d, n, L, w, col, mat="Leaf", curl=.25):  # 마름모 잎 한 장(양면)
    b, d, n = Vector(b), Vector(d).normalized(), Vector(n).normalized(); sd = d.cross(n)
    if sd.length < .05: sd = d.cross(V(1, .3, 0))
    sd.normalize(); m = b + d * L * .45 + n * L * curl * .35; t = b + d * L - n * L * curl * .25; vs = [b, m + sd * w / 2, t, m - sd * w / 2]
    p.raw(mat, vs, [[0, 1, 2], [0, 2, 3], [2, 1, 0], [3, 2, 0]], [tint(col, .92), tint(col, 1.1), tint(col, .8), tint(col, .7)])


def moss_on(p, mats, box, zmin, n=16, off=.12, col=MOSS, col2=MOSS_D, wob=1.0, scale=.35, nz=.25, mat="Moss"):  # 아무 재질 위에나 덮는 이끼·모래
    t = p.tree(list(mats)); x0, y0, x1, y1 = box; o = p.R.uniform(0, 99); g = {}
    for i in range(n + 1):
        for j in range(n + 1):
            x, y = lerp(x0, x1, i / n), lerp(y0, y1, j / n); h = t.ray_cast(V(x, y, 200), V(0, 0, -1))
            if h[0] and h[1].z > nz and h[0].z > zmin + wob * noise.noise(V(x * scale + o, y * scale, 3)): g[i, j] = (h[0], h[1])
    idx, vs, fs, cs = {}, [], [], []
    for (i, j), (q, nn) in g.items():
        rim = sum((i + a, j + b) in g for a in (-1, 0, 1) for b in (-1, 0, 1)) < 9; idx[i, j] = len(vs)
        vs.append(q + nn * (-.06 if rim else off * (1 + .7 * noise.noise(q * 1.9))) + V(p.R.uniform(-.1, .1), p.R.uniform(-.1, .1), -.18 * off if rim else 0))
    for i in range(n):
        for j in range(n):
            q = [(i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)]
            if all(k in idx for k in q) and max(g[k][0].z for k in q) - min(g[k][0].z for k in q) < max(.7, 1.1 * (x1 - x0) / n): fs += [[idx[q[0]], idx[q[1]], idx[q[2]]], [idx[q[0]], idx[q[2]], idx[q[3]]]]; c = tint(mix(col, col2, .5 + .5 * noise.noise(V(i * .4 + o, j * .4, 0))), p.R.uniform(.92, 1.1)); cs += [c, tint(c, 1.05)]
    if fs: p.raw(mat, vs, fs, cs, True)


def bark(p, pts, rad, sides=8, col=BARK, knot=.14, twist=0.0, lobes=0, mat="Wood", caps=True, cap=None):  # 결이 패인 줄기: 단면이 울퉁불퉁하고 마디마다 돎
    P = [Vector(q) for q in pts]; n = len(P); vs, fs, cs = [], [], []; o = p.R.uniform(0, 99); up = V(.13, .31, .94)
    a0 = None
    for i, q in enumerate(P):
        t = (P[min(i + 1, n - 1)] - P[max(i - 1, 0)]).normalized(); a = (a0 - t * a0.dot(t)) if a0 else t.cross(up)
        if a.length < .05: a = t.cross(V(1, 0, 0))
        a.normalize(); a0 = a; b = t.cross(a)
        for j in range(sides):
            w = TAU * j / sides + twist * i; k = 1 + knot * (1 if j % 2 else -1) * (.6 + .4 * p.R.random()) + .12 * noise.noise(V(math.cos(w) * 1.3 + o, math.sin(w) * 1.3, i * .5))
            if lobes and i < 2: k *= 1 + lobes * (1 - i * .55) * max(0, math.cos(w * 2.5 + o)) ** 2
            vs.append(q + (a * math.cos(w) + b * math.sin(w)) * rad[i] * k)
    for i in range(n - 1):
        for j in range(sides): k = (j + 1) % sides; fs.append([i * sides + j, i * sides + k, (i + 1) * sides + k, (i + 1) * sides + j]); cs.append(tint(mix(col, BARK_D if col == BARK else tint(col, .7), .55 if j % 2 else 0), p.R.uniform(.92, 1.08)))
    if caps: fs += [list(range(sides))[::-1], [(n - 1) * sides + j for j in range(sides)]]; cs += [cap or tint(col, 1.15)] * 2
    p.raw(mat, vs, fs, cs, False); return P


def limb(p, a, d, L, r, depth, tips, col=BARK, spread=.75, up=.25, segs=4, kids=(2, 3), wind=V(0, 0, 0), shrink=.62, sides=(8, 6, 5, 4, 3), wob=.22, level=0):  # 갈라지는 가지
    pts, rad = [Vector(a)], [r]; d = Vector(d).normalized()
    for i in range(1, segs + 1):
        d = (d + V(p.R.uniform(-1, 1), p.R.uniform(-1, 1), p.R.uniform(-1, 1)) * wob + V(0, 0, up * .18) + wind * (.12 + .1 * level)).normalized(); pts.append(pts[-1] + d * L / segs); rad.append(r * lerp(1, .5 if depth else .18, i / segs))
    s = sides[min(level, len(sides) - 1)]; bark(p, pts, rad, s, col, knot=.12 if level < 2 else .04, caps=level == 0 or depth == 0)
    if depth == 0: tips.append((pts[-1], d)); return
    for k in range(p.R.randint(*kids)):
        i = segs if k == 0 else p.R.randint(max(1, segs - 2), segs); t = d.cross(V(p.R.uniform(-1, 1), p.R.uniform(-1, 1), p.R.uniform(-1, 1)))
        if t.length < .1: t = V(1, 0, 0)
        q = (d + t.normalized() * spread * p.R.uniform(.6, 1.25) + V(0, 0, up * .4)).normalized(); limb(p, pts[i], q, L * p.R.uniform(shrink * .85, shrink * 1.15), rad[i] * .82, depth - 1, tips, col, spread, up, max(2, segs - 1), kids, wind, shrink, sides, wob, level + 1)


def roots(p, r, n=6, L=4.5, col=BARK, z=.7, thick=.42):  # 땅으로 뻗은 뿌리
    for i in range(n):
        a = TAU * i / n + p.R.uniform(-.25, .25); l = L * p.R.uniform(.75, 1.25); d = V(math.cos(a), math.sin(a), 0); s = V(-d.y, d.x, 0) * p.R.uniform(-.5, .5)
        bark(p, [d * r * .55 + V(0, 0, z * 1.9), d * (r + l * .3) + V(0, 0, z * .75), d * (r + l * .65) + s * l * .3 + V(0, 0, z * .22), d * (r + l) + s * l * .7 + V(0, 0, -.25)], [r * thick * 1.25, r * thick, r * thick * .6, r * .1], 6, col, knot=.1)


def pad(p, c, rx_, ry_, h, sub=2, col=LEAF, fringe=16, seed=None, plates=4):  # 잎이 우거진 한 덩이: 가장자리가 잎끝처럼 갈라진 판을 비스듬히 겹쳐 쌓음(위는 밝고 속과 밑은 어두움)
    n = 11
    for k in range(plates):
        t = k / max(1, plates - 1); s = lerp(1.0, .52, t) * p.R.uniform(.92, 1.08); a0 = p.R.uniform(0, TAU); off = V(math.cos(a0) * rx_, math.sin(a0) * ry_, 0) * (.10 if k == 0 else .22); M = at(*c) @ at(off.x, off.y, h * (.95 * t - .1)) @ rz(p.R.uniform(0, 360)) @ rx(p.R.uniform(-9, 9)) @ ry(p.R.uniform(-9, 9)); hh = h * lerp(.85, .7, t); vs, fs, cs = [V(0, 0, hh * .62)], [], []; top = mix(col, LEAF_L, .15 + .5 * t); o = p.R.uniform(0, 99)
        rad = [1 + .16 * noise.noise(V(math.cos(TAU * i / n) * 1.4 + o, math.sin(TAU * i / n) * 1.4, 0)) for i in range(n)]
        for r, z in ((.46, .44), (.80, .02)): vs += [V(math.cos(TAU * i / n) * rx_ * s * r * rad[i], math.sin(TAU * i / n) * ry_ * s * r * rad[i], hh * (z + p.R.uniform(-.09, .09))) for i in range(n)]
        tips = 2 * n + 1; vs += [V(math.cos(TAU * (i + .5 + p.R.uniform(-.18, .18)) / n) * rx_ * s, math.sin(TAU * (i + .5) / n) * ry_ * s, 0) * p.R.uniform(1.0, 1.34) + V(0, 0, -hh * p.R.uniform(.25, .75)) for i in range(n)]; vs.append(V(0, 0, -hh * .16)); bot = 3 * n + 1
        for i in range(n):
            j = (i + 1) % n; q = p.R.uniform(.88, 1.12); A, B, C, D, E = 1 + i, 1 + j, 1 + n + i, 1 + n + j, tips + i
            fs += [[0, A, B], [A, C, D], [A, D, B], [C, E, D], [D, E, C], [bot, D, C]]; cs += [tint(top, q), tint(mix(top, col, .5), q), tint(mix(top, col, .5), q * .95), tint(mix(top, LEAF_L, .5), q * 1.05), tint(LEAF_D, q), tint(LEAF_D, q * .8)]
        p.raw("Canopy", [M @ v for v in vs], fs, cs)


def blockwall(p, x0, x1, top, y=0, th=1.7, bw=3.0, bh=1.7, z0=0, M=Matrix(), hole=None, col=ROCK, jit=.1, miss=.0):  # 돌을 줄 맞춰 쌓은 벽. top(x) = 그 자리에 남은 높이, hole(x, z) = 뚫린 데
    r, z = 0, z0
    while True:
        h = bh * p.R.uniform(.9, 1.1); x = x0 - (bw * .5 if r % 2 else 0); any_ = False
        while x < x1 - .1:
            w = bw * p.R.uniform(.82, 1.2); a, b = max(x, x0), min(x + w, x1); x += w
            if b - a < .5: continue
            c = (a + b) / 2
            if z + h * .55 > top(c) or (hole and hole(c, z + h / 2)) or p.R.random() < miss: continue
            any_ = True; p.chunk(((b - a) * .985, th * p.R.uniform(.9, 1.08), h * .985), M @ at(c, y + p.R.uniform(-jit, jit), z + h / 2) @ rz(p.R.uniform(-1.6, 1.6)) @ ry(p.R.uniform(-1.2, 1.2)), cuts=2, depth=(.02, .09), bevel=.09, jit=.03, rough=0, base=False, col=tint(col, p.R.uniform(.84, 1.12)))
        z += h; r += 1
        if not any_ and z > z0 + bh * 1.5: break
        if r > 30: break


def drums(p, h, r, M=Matrix(), n=4, col=ROCK, sides=14, cap=False, broken=True, taper=.92):  # 둥근 기둥 토막
    z = 0
    for i in range(n):
        q = h / n * p.R.uniform(.92, 1.08); r0, r1 = r * lerp(1, taper, i / n), r * lerp(1, taper, (i + 1) / n); c = tint(col, p.R.uniform(.88, 1.08)); last = i == n - 1
        prof = [(0.001, z), (r0 * .95, z), (r0, z + .12), (r1, z + q - .12), (r1 * .95, z + q), (0.001, z + q + (.5 if last and broken else 0))]; k = len(p.d.get("Rock", dict(v=[]))["v"]); p.lathe(prof, M @ at(p.R.uniform(-.06, .06), p.R.uniform(-.06, .06), 0) @ rz(p.R.uniform(0, 40)), n=sides, col=c, rough=.05)
        if last and broken:
            for v in p.d["Rock"]["v"][k:]:
                l = M.inverted() @ v
                if l.z > z + q * .55: l.z -= p.R.uniform(0, q * .55) * (.5 + .5 * math.sin(math.atan2(l.y, l.x) + 1)); v.xyz = (M @ l)
        z += q
    if cap: p.lathe([(r * taper, z), (r * 1.22, z + .5), (r * 1.3, z + .9), (r * 1.3, z + 1.35), (0.001, z + 1.4)], M, n=sides, col=tint(col, 1.05), rough=.03)
    return z


def mound(p, r, h, squash=1.0, m=Matrix(), n=20, rings=5, mat="Earth", col=EARTH): p.ground_patch(r, h, col=col, n=n, rings=rings, mat=mat, m=m, squash=squash)


def plank(p, a, b, w, t, col=WOOD, M=Matrix(), roll=0):  # 두 점을 잇는 판자(끝이 뜯김)
    a, b = Vector(a), Vector(b); d = b - a; L = d.length; q = M @ Matrix.Translation((a + b) / 2) @ d.to_track_quat("X", "Z").to_matrix().to_4x4() @ rx(roll); p.chunk((L, w, t), q, cuts=2, depth=(.01, .06), bevel=.1, jit=.12, col=tint(col, p.R.uniform(.82, 1.12)), mat="Wood", base=False)


# ════════ 숲 ════════
@prop(101)
def OldTree(p):  # 1 넓게 퍼진 고목: 꼬인 줄기 넷이 한 밑동에서 벌어지고, 우산 같은 잎이 층층이
    tips = []
    for i in range(4):
        a = TAU * i / 4 + p.R.uniform(-.3, .3); d = V(math.cos(a), math.sin(a), 0); q = [d * .9, d * 1.7 + V(0, 0, 3), d * 1.5 + V(-d.y, d.x, 0) * 1.0 + V(0, 0, 6.4), d * 3.6 + V(-d.y, d.x, 0) * .6 + V(0, 0, 10.4), d * 6.6 + V(0, 0, 13.6)]; bark(p, q, [1.75, 1.35, 1.12, .92, .72], 8, knot=.2, twist=.18, caps=False)
        for k in range(3): b = d * 1.0 + V(-d.y, d.x, 0) * (k - 1) * .9 + V(0, 0, .25 * k); limb(p, q[4], b, p.R.uniform(4.2, 6), .58, 1, tips, spread=.8, up=.16, segs=3, kids=(2, 2), sides=(6, 5, 4))
    roots(p, 2.6, 8, 4.6); p.hang((2.2, -1.2, 9.6), 3, n=3)
    ring = [(0, 0, 17.6, 7.6, 2.5)] + [(math.cos(TAU * i / 7 + .2) * r, math.sin(TAU * i / 7 + .2) * r, z, s, 1.9) for i, (r, z, s) in enumerate(((9.6, 15.4, 5.4), (10.6, 14.4, 5.0), (9.2, 16.2, 5.6), (11, 14.9, 4.8), (9.8, 15.8, 5.4), (10.8, 14.2, 5.0), (9.4, 15.6, 5.2)))]
    for x, y, z, s, h in ring: pad(p, (x, y, z), s, s * p.R.uniform(.8, 1.0), h, sub=2, fringe=13)


@prop(102)
def OldTreeB(p):  # 1 의 다른 모양: 줄기 셋, 한쪽으로 기움
    tips = []
    for i, (a, l) in enumerate(((.4, 1.0), (2.3, .85), (4.2, 1.15))):
        d = V(math.cos(a), math.sin(a), 0); q = [d * .7, d * 1.5 + V(.4, 0, 3.2), d * 1.9 + V(.9, .5, 7.0), d * 4.2 * l + V(1.4, .4, 11), d * 7.4 * l + V(1.8, 0, 14.6)]; bark(p, q, [1.9, 1.5, 1.2, .95, .7], 8, knot=.2, twist=-.2, caps=False)
        for k in range(3): limb(p, q[4], d + V(-d.y, d.x, 0) * (k - 1) * .85 + V(0, 0, .2), p.R.uniform(4, 5.6), .56, 1, tips, spread=.8, up=.15, segs=3, kids=(2, 2), sides=(6, 5, 4))
    roots(p, 2.4, 7, 5.0)
    for x, y, z, s, h in ((1.6, 0, 18.4, 7, 2.4), (9.4, 4.6, 16, 5.8, 2), (-4.6, 8.8, 15.2, 5.4, 1.9), (-5.8, -8.4, 16.4, 6, 2), (5.4, -7.8, 15, 5, 1.8), (11.2, -3.2, 14.4, 4.6, 1.7), (-8.6, .4, 14.6, 4.8, 1.7)): pad(p, (x, y, z), s, s * p.R.uniform(.8, 1), h, fringe=13)


@prop(103)
def BarkTree(p):  # 2 껍질이 갑옷처럼 두꺼운 큰 나무
    pts = [V(0, 0, -.4), V(.1, 0, 2.6), V(0, .1, 7), V(-.2, .1, 14), V(0, 0, 22), V(.3, -.1, 31), V(.1, 0, 40), V(0, 0, 47)]; rad = [3.9, 3.0, 2.55, 2.35, 2.15, 1.9, 1.5, .9]; bark(p, pts, rad, 12, knot=.10, lobes=.35)
    for i in range(30):  # 껍질 조각
        z = p.R.uniform(1.4, 22); a = i * 2.4 + p.R.uniform(-.2, .2); r = 2.95 if z < 3 else lerp(2.62, 2.12, (z - 3) / 21); h = p.R.uniform(1.6, 3.4); p.chunk((p.R.uniform(1.0, 1.7), .55, h), at(math.cos(a) * r, math.sin(a) * r, z) @ rz(math.degrees(a) + 90) @ rx(p.R.uniform(-3, 5)), cuts=3, depth=(.05, .2), bevel=.2, base=False, col=tint(mix(BARK, BARK_L, p.R.random() * .7), p.R.uniform(.85, 1.1)), mat="Wood")
    roots(p, 3.1, 7, 4.4, thick=.36)
    for a, z, l in ((.4, 13.5, 4.6), (3.3, 17, 3.2), (4.9, 26, 5.4), (1.7, 30, 5)): d = V(math.cos(a), math.sin(a), .35); limb(p, d * 1.6 + V(0, 0, z), d, l, .62, 1, [], segs=3, kids=(1, 2), sides=(7, 5))
    for i in range(6): a = TAU * i / 6 + p.R.uniform(-.25, .25); d = V(math.cos(a), math.sin(a), 0); z = p.R.uniform(35, 40); limb(p, V(0, 0, z - 3), d + V(0, 0, .45), p.R.uniform(6.5, 8.5), .6, 0, [], segs=3, sides=(5, 4)); pad(p, d * p.R.uniform(8.6, 10.6) + V(0, 0, z + 1.6), 8.2, 7.4, 2.6)
    for i in range(3): a = TAU * i / 3 + .5; pad(p, (math.cos(a) * 4.6, math.sin(a) * 4.6, 44.5), 7.6, 7, 2.5)
    pad(p, (0, 0, 48.5), 7.4, 7, 2.8)


@prop(104)
def DeadTree(p):  # 3 죽은 나무
    bark(p, [V(0, 0, -.4), V(.2, 0, 2), V(-.2, .2, 5), V(.3, .1, 8.4)], [2.1, 1.5, 1.2, 1.0], 9, ASH_D, knot=.2, lobes=.3, twist=.12, caps=False); roots(p, 1.6, 6, 3.4, ASH_D)
    for a, z, l, r, e in ((.3, 8.0, 7.5, .82, .9), (2.5, 7.8, 6.4, .7, .7), (4.4, 6.6, 5.6, .62, .45), (5.5, 8.3, 8.4, .8, 1.6)): limb(p, V(math.cos(a) * .3, math.sin(a) * .3, z), V(math.cos(a), math.sin(a), e), l, r, 2, [], ASH, spread=.8, up=.3, kids=(2, 2), sides=(7, 5, 4))
    for a, z in ((1.2, 4.2), (3.6, 5.4)): d = V(math.cos(a), math.sin(a), .5); p.stick(d * .9 + V(0, 0, z), d * 2.6 + V(0, 0, z + .4), .32, tip=.3, col=ASH, cap=BARK_L, segs=3)


@prop(105)
def HollowLog(p):  # 4 속 빈 통나무
    n, m, L, r = 16, 7, 13.5, 2.5; vs, fs, cs = [], [], []; o = p.R.uniform(0, 99); jag = [[p.R.uniform(-1.5, .5) for _ in range(n)] for _ in range(2)]
    for lay, k in ((0, 1), (1, .76)):
        for i in range(m + 1):
            for j in range(n): a = TAU * j / n; q = r * k * (1 + .10 * noise.noise(V(math.cos(a) * 1.4 + o, math.sin(a) * 1.4, i * .7)) + (.05 if j % 2 and not lay else 0)) * lerp(1.08, .9, i / m); x = -L / 2 + L * i / m + (jag[0][j] if i == 0 else jag[1][j] if i == m else 0); vs.append(V(x, math.cos(a) * q, r * .86 + math.sin(a) * q))
    N = n * (m + 1)
    for i in range(m):
        for j in range(n): k = (j + 1) % n; a, b, c, d = i * n + j, i * n + k, (i + 1) * n + k, (i + 1) * n + j; fs += [[a, b, c, d], [N + d, N + c, N + b, N + a]]; cs += [tint(BARK if j % 2 else BARK_D, p.R.uniform(.9, 1.1)), tint((58, 48, 42), p.R.uniform(.85, 1.1))]
    for e in (0, m):
        for j in range(n): k = (j + 1) % n; a, b = e * n + j, e * n + k; f = [a, N + a, N + b, b]; fs.append(f if e == 0 else f[::-1]); cs.append(tint(BARK_L, p.R.uniform(.85, 1.1)))
    p.raw("Wood", vs, fs, cs); p.stick((-3.4, .4, 4.2), (-4.0, .8, 6.3), .62, tip=.45, col=BARK, cap=BARK_L, segs=2, sides=7); moss_on(p, ["Wood"], (-6.5, -2.4, 6.5, 2.4), 3.6, n=20, off=.2, wob=1.1, scale=.5, nz=.1)
    for x, a in ((3.2, -1.1), (4.0, -.9), (2.4, -.7), (-1.0, -1.0), (-.2, -1.2)): M = at(x, math.sin(a) * 2.62, 2.2 + math.cos(a) * 2.62) ; p.lathe([(.04, -.12), (.62, -.05), (.7, .06), (.4, .2), (0.001, .24)], M, n=8, col=(176, 150, 112), mat="Wood", smooth=True)
    p.scatter(5, 3, 6.5, (.2, .5))


@prop(106)
def Stump(p):  # 5 껍질이 벗겨지고 망치 자국이 난 그루터기
    n = 16; rr = [(3.9, -.3), (3.0, .9), (2.55, 2.4), (2.5, 4.4)]; vs, fs, cs = [], [], []; o = p.R.uniform(0, 99); top = [p.R.uniform(-.2, .5) + (2.0 if 3 < j < 9 else 0) * p.R.uniform(.5, 1) for j in range(n)]
    for i, (r, z) in enumerate(rr):
        for j in range(n): a = TAU * j / n; k = r * (1 + (.12 if j % 2 else -.04) * (1 - i / 5) + (.28 * max(0, math.cos(a * 3 + 1)) if i == 0 else 0)); vs.append(V(math.cos(a) * k, math.sin(a) * k, z + (top[j] if i == 3 else 0)))
    for i in range(3):
        for j in range(n): k = (j + 1) % n; fs.append([i * n + j, i * n + k, (i + 1) * n + k, (i + 1) * n + j]); cs.append(tint(WOOD_L if (j * 7 + i * 3) % 5 < 2 else BARK if j % 2 else BARK_D, p.R.uniform(.86, 1.08)))
    q = len(vs); vs += [V(math.cos(TAU * j / n) * 2.05, math.sin(TAU * j / n) * 2.05, 4.15 + min(.3, top[j] * .2)) for j in range(n)] + [V(0, 0, 4.1)]
    for j in range(n): k = (j + 1) % n; fs += [[3 * n + j, 3 * n + k, q + k, q + j], [q + j, q + k, q + n]]; cs += [tint(WOOD_L, .9), tint(WOOD_L, p.R.uniform(.9, 1.08))]
    p.raw("Wood", vs, fs, cs); roots(p, 2.7, 6, 3.0, thick=.34)
    for a, z in ((-1.7, 2.6), (-1.25, 3.3), (-1.45, 1.8), (-.8, 2.2), (-2.2, 3.2)): d = V(math.cos(a), math.sin(a), 0); p.ball(d * (2.52 if z > 2.2 else 2.75) + V(0, 0, z), .34, col=tint(WOOD_D, .6), mat="Dark", squash=(1, 1, 1.1))
    p.scatter(5, 3.4, 4.8, (.2, .5)); moss_on(p, ["Wood"], (-3.5, -3.5, 3.5, 3.5), .3, n=14, off=.12, wob=.6, scale=.6, nz=.45)


@prop(107)
def TallGrass(p):  # 7 키 큰 풀
    p.tuft((0, 0, 0), 24, 4.6, col=TEAL, spread=.9, w=.17, lean=.55); p.tuft((.3, .2, 0), 12, 2.8, col=tint(TEAL, .8), spread=1.2, w=.15, lean=.8)
@prop(108)
def GrassLow(p):  # 7 의 낮은 것(땅에 넓게)
    for x, y in ((0, 0), (1.6, .8), (-1.3, 1.0), (.4, -1.5), (-1.7, -.8)): p.tuft((x, y, 0), 7, p.R.uniform(1.2, 2.0), col=mix(TEAL, GRASS, p.R.random() * .5), spread=.5, w=.12, lean=.6)


@prop(109)
def ThornBush(p):  # 8 가시덤불
    for i in range(17):
        a = i * 2.4; e = p.R.uniform(.25, 1.35); d = V(math.cos(a) * math.cos(e), math.sin(a) * math.cos(e), math.sin(e)); R0 = p.R.uniform(2.3, 3.2); pts = [V(d.x * .3, d.y * .3, 0), d * R0 * .5 + V(0, 0, .5), d * R0 * .85 + V(-d.y, d.x, .1) * p.R.uniform(-.5, .5), d * R0 * 1.1 + V(-d.y, d.x, -.3) * p.R.uniform(-.9, .9)]; p.tube(pts, [.13, .10, .07, .02], sides=4, col=tint(BARK_D, 1.1), caps=False)
        for k in range(1, 4):
            q = pts[k]
            for _ in range(2): s = V(p.R.uniform(-1, 1), p.R.uniform(-1, 1), p.R.uniform(-.4, 1)).normalized(); p.raw("Wood", [q - s.cross(d) * .05, q + s.cross(d) * .05, q + s * p.R.uniform(.5, .9)], [[0, 1, 2], [2, 1, 0]], [BARK_D] * 2)
            for _ in range(3): s = V(p.R.uniform(-1, 1), p.R.uniform(-1, 1), p.R.uniform(-.2, 1)); leaf(p, q + s * .25, s, V(0, 0, 1), p.R.uniform(.45, .8), p.R.uniform(.28, .46), tint(mix(LEAF_D, LEAF, p.R.random()), 1.15))


@prop(110)
def Fern(p):  # 9 고사리
    for i in range(10):
        a = TAU * i / 10 + p.R.uniform(-.2, .2); L = p.R.uniform(2.6, 3.8); d = V(math.cos(a), math.sin(a), 0); sd = V(-d.y, d.x, 0); S = lambda u: d * L * u + V(0, 0, .15 + 1.7 * math.sin(u * 2.5) * (.7 if i % 2 else 1) - .5 * u * u); c = mix(LEAF_D, (66, 92, 58), p.R.uniform(.3, 1))
        for k in range(1, 10):
            u = k / 10; w = .85 * math.sin(math.pi * min(1, u * 1.05)) ** .7 + .08
            for s in (-1, 1): leaf(p, S(u), sd * s + d * .35, V(0, 0, 1), w, .24, tint(c, p.R.uniform(.85, 1.15)), curl=.35)
        p.tube([S(k / 5) for k in range(6)], [.07, .06, .05, .04, .03, .01], sides=3, col=BARK_D, caps=False)


@prop(111)
def LeafPile(p):  # 10 낙엽 더미
    p.ground_patch(2.9, .75, col=DRY_D, n=12, rings=3, mat="Leaf")
    for i in range(84):
        a = p.R.uniform(0, TAU); r = 3.7 * math.sqrt(p.R.random()); z = .8 * max(0, 1 - (r / 3.1) ** 1.6); b = V(math.cos(a) * r, math.sin(a) * r, z + .05); d = V(p.R.uniform(-1, 1), p.R.uniform(-1, 1), p.R.uniform(-.1, .55)); leaf(p, b, d, V(p.R.uniform(-.4, .4), p.R.uniform(-.4, .4), 1), p.R.uniform(.6, 1.05), p.R.uniform(.36, .6), tint(p.R.choice(DEADLEAF), p.R.uniform(.8, 1.15)), curl=p.R.uniform(.1, .6))
    for _ in range(4): a = p.R.uniform(0, TAU); d = V(math.cos(a), math.sin(a), 0); p.stick(d * -1.6 + V(0, 0, .5), d * 1.9 + V(.5, .2, .45), .07, col=BARK_D, segs=2)
@prop(112)
def LeafScatter(p):  # 10 바닥에 얇게 흩어진 낙엽(덫을 덮는 것도 이것)
    for i in range(44): a = p.R.uniform(0, TAU); r = 3.4 * math.sqrt(p.R.random()); leaf(p, V(math.cos(a) * r, math.sin(a) * r, p.R.uniform(.05, .28)), V(p.R.uniform(-1, 1), p.R.uniform(-1, 1), p.R.uniform(-.05, .3)), V(p.R.uniform(-.3, .3), p.R.uniform(-.3, .3), 1), p.R.uniform(.55, .95), p.R.uniform(.34, .54), tint(p.R.choice(DEADLEAF), p.R.uniform(.8, 1.15)), curl=p.R.uniform(.1, .5))


@prop(113)
def MossSlab(p):  # 11 이끼 낀 납작돌
    p.chunk((9.5, 6.4, 1.7), at(0, 0, .5) @ rx(3) @ ry(-2), cuts=6, depth=(.02, .10), bevel=.12, jit=.05, rough=.6, col=ROCK_L); p.scatter(4, 5, 6, (.3, .6)); moss_on(p, ["Rock"], (-4.8, -3.2, 4.8, 3.2), 1.25, n=20, off=.1, wob=.55, scale=.6, nz=.5)
@prop(114)
def GrassMound(p):  # 12 풀 둔덕
    mound(p, 6.2, 2.1, .8, n=16, rings=4); moss_on(p, ["Earth"], (-5.4, -4.2, 5.4, 4.2), .55, n=16, off=.1, wob=.6, scale=.45, nz=.2, col=(74, 96, 58), col2=(48, 68, 44)); T = p.tree(["Earth"])
    for i in range(13):
        a = i * 2.4; r = p.R.uniform(1.4, 4.8); h = T.ray_cast(V(math.cos(a) * r, math.sin(a) * r * .8, 9), V(0, 0, -1))[0]
        if h: p.tuft((h.x, h.y, h.z - .05), 6, p.R.uniform(1.0, 1.7), col=mix(TEAL, GRASS, .4 + .4 * p.R.random()), spread=.35, w=.11)
    p.scatter(6, 4.4, 6.6, (.25, .7))


# ════════ 고블린·홉고블린 ════════
@prop(121)
def SpikeLog(p):  # 15 매달린 가시 통나무
    for x in (-6, 6): p.stick((x, 0, -.3), (x * 1.02, .1, 10.2), .52, col=BARK, cap=WOOD_L, sides=8, bend=.02, tip=.85); p.wrap((x * 1.01, .05, 8.8), .56, .11, 4); [p.stone(p.R.uniform(.5, .8), at(x + math.cos(a) * 1.0, math.sin(a) * 1.0, .3)) for a in (.5, 2.1, 3.6, 5.2)]
    p.tube([V(-4.2, 0, 4.6), V(0, .1, 4.4), V(4.2, 0, 4.6)], [1.02, 1.1, .98], sides=10, col=WOOD_D, cap=WOOD_L)
    for s in (-1, 1): p.rope([V(6.05 * s, .05, 9.2), V(4.6 * s, 0, 7.0), V(3.4 * s, 0, 5.4)], .12); p.rope([V(3.4 * s + math.sin(a) * .06, math.cos(a) * 1.13, 4.5 + math.sin(a) * 1.13) for a in [TAU * k / 12 for k in range(13)]], .11)
    for i in range(22): a = i * 2.4; x = lerp(-3.8, 3.8, i / 21); d = V(0, math.cos(a), math.sin(a)); q = V(x, 0, 4.45) + d * 1.0; p.tube([q, q + d * p.R.uniform(.7, 1.0)], [.13, .015], sides=5, col=mix(IRON, RUST, p.R.uniform(.2, .7)), mat="Iron", caps=False)


@prop(122)
def Lookout(p):  # 16 나무 위 망루
    pts = [V(0, 0, -.4), V(0, .1, 5), V(.2, 0, 12), V(0, .1, 20), V(.2, 0, 29), V(0, 0, 36)]; bark(p, pts, [2.5, 1.9, 1.7, 1.6, 1.35, .8], 10, knot=.13, lobes=.3); roots(p, 1.9, 6, 3.2)
    for i in range(9): x = lerp(-5, 5, i / 8); [plank(p, (x, y0, 13.4), (x + p.R.uniform(-.2, .2), y1, 13.4 + p.R.uniform(-.1, .1)), 1.15, .3, mix(WOOD, WOOD_D, p.R.random())) for y0, y1 in (((-4.8 + p.R.uniform(-.4, .4), 4.6 + p.R.uniform(-.4, .4)),) if abs(x) > 1.9 else ((-4.8, -1.7), (1.7, 4.6)))]
    for y in (-3.6, 3.6): p.stick((-5.6, y, 12.9), (5.6, y, 12.9), .28, col=WOOD_D, cap=WOOD_L)
    for sx in (-1, 1):
        for sy in (-1, 1): p.stick((sx * 4.7, sy * 4.4, 12.6), (sx * 4.8, sy * 4.5, 17.4), .24, col=WOOD_D, cap=WOOD_L); p.stick((sx * 4.0, sy * 3.4, 12.9), (sx * .9, sy * .9, 8.2), .26, col=WOOD_D); p.wrap((sx * 4.72, sy * 4.42, 15.2), .28, .07, 3)
    for z in (15.4, 16.9):
        for a, b in (((-5.2, -4.5), (5.2, -4.4)), ((-4.8, -4.8), (-4.7, 4.9)), ((4.8, -4.8), (4.8, 2.2))): p.stick((a[0], a[1], z + p.R.uniform(-.2, .2)), (b[0], b[1], z + p.R.uniform(-.2, .2)), .15, col=mix(WOOD, WOOD_D, p.R.random()))
    for k in range(9): z = 1.6 + k * 1.35; p.stick((-.9, 1.7, z), (.9, 1.75, z + p.R.uniform(-.1, .1)), .12, col=WOOD, cap=WOOD_L, segs=2)
    p.cloth(lambda u, v: (lerp(-4.6, 0, u), -4.65 - .25 * math.sin(v * 3 + u * 5), 17.2 - 3.0 * v), 6, 5, col=HIDE, ragged=.5)
    for i in range(5): a = TAU * i / 5 + .3; d = V(math.cos(a), math.sin(a), 0); z = p.R.uniform(27, 31); limb(p, V(0, 0, z - 3), d + V(0, 0, .45), p.R.uniform(5.5, 7), .5, 0, [], segs=3, sides=(5, 4)); pad(p, d * p.R.uniform(7.6, 9.2) + V(0, 0, z + 1.4), 7.2, 6.6, 2.3)
    for x, y, z, s in ((0, 0, 36.5, 6.6), (3.2, 2, 33.6, 6), (-3.4, -1.6, 34, 6)): pad(p, (x, y, z), s, s * .92, 2.3)


@prop(123)
def StakeFence(p):  # 17 말뚝 울타리
    for i in range(9): x = lerp(-6.4, 6.4, i / 8) + p.R.uniform(-.25, .25); h = p.R.uniform(5.0, 6.6); t = p.R.uniform(-.5, .5); c = mix(WOOD, WOOD_D, p.R.random()); p.tube([V(x, 0, -.3), V(x + t * .5, .1, h * .5), V(x + t, 0, h - 1.0), V(x + t * 1.1, 0, h)], [.34, .32, .28, .03], sides=6, col=c, cap=WOOD_L, rough=.08)
    for z in (1.9, 4.0): p.stick((-7.3, -.36, z + p.R.uniform(-.3, .3)), (7.3, -.36, z + p.R.uniform(-.3, .3)), .19, col=WOOD_D, cap=WOOD_L, bend=.03); [p.wrap((lerp(-6.4, 6.4, i / 8) + .1, -.16, z - .2), .46, .06, 2) for i in range(0, 9, 2)]


@prop(124)
def Spit(p):  # 18 꺼진 모닥불 위 꼬챙이(모닥불 자체는 1층 것)
    for x in (-3, 3): p.stick((x, 0, 0), (x * 1.02, 0, 4.4), .2, col=WOOD_D, bend=.05); [p.stick((x * 1.02, 0, 4.2), (x * 1.02 + s * .6, 0, 5.2), .15, col=WOOD_D, segs=2) for s in (-1, 1)]
    p.stick((-3.9, 0, 4.55), (3.9, .1, 4.65), .12, col=WOOD); c = (74, 60, 52); p.ball((-.1, 0, 4.3), .72, col=c, mat="Cloth", sub=2, squash=(1.6, .8, .75)); p.ball((1.3, -.05, 4.2), .42, col=tint(c, 1.1), mat="Cloth", squash=(1.3, .8, .8)); p.tube([V(-1.1, 0, 4.1), V(-1.7, 0, 3.4), V(-1.6, .1, 2.5)], [.09, .07, .03], sides=4, col=(128, 96, 84), mat="Cloth")
    for x in (-.7, .7): [p.tube([V(x, y, 3.9), V(x + .1, y * 1.3, 3.2)], [.13, .06], sides=4, col=c, mat="Cloth") for y in (-.3, .3)]


@prop(125)
def NailClub(p):  # 23 바위에 기댄 못 박힌 몽둥이
    p.chunk((6.4, 5.4, 5.2), at(1.4, 1.6, 2.0) @ rz(18), cuts=15, depth=(.07, .22), bevel=.05); A, B = V(-1.9, -2.4, .1), V(1.9, .1, 8.0); d = (B - A).normalized(); p.tube([A.lerp(B, k / 6) for k in range(7)], [.82, .95, .86, .66, .5, .42, .46], sides=9, col=WOOD, cap=WOOD_L, rough=.1)
    s = d.cross(V(0, 0, 1)).normalized(); u = d.cross(s)
    for i in range(11): a = i * 2.4; q = A.lerp(B, .04 + .30 * i / 10); n = s * math.cos(a) + u * math.sin(a); p.tube([q + n * .7, q + n * 1.75], [.07, .07], sides=5, col=mix(IRON, RUST, .5), mat="Iron"); p.lathe([(0.001, 0), (.2, 0), (.2, .1), (0.001, .12)], Matrix.Translation(q + n * 1.7) @ n.to_track_quat("Z", "X").to_matrix().to_4x4(), n=6, col=mix(IRON, RUST, .3), mat="Iron")
    p.wrap((B.x - .55, B.y - .35, B.z - 1.3), .5, .08, 4, h=.9); p.scatter(5, 4, 5.4, (.3, .7))


@prop(126)
def StickCage(p):  # 24 부서진 나무 우리
    W, D_, H = 3.7, 3.1, 8.4
    for sx in (-1, 1):
        for sy in (-1, 1): p.stick((sx * W, sy * D_, 0), (sx * W * 1.02, sy * D_, H + p.R.uniform(-.2, .6)), .32, col=BARK, cap=WOOD_L, bend=.02); [p.wrap((sx * W, sy * D_, z), .36, .07, 3) for z in (.7, 4.2, 7.6)]
    for z in (.8, 4.4, 7.8):
        for a, b in (((-W - .5, -D_), (W + .5, -D_)), ((-W - .5, D_), (W + .5, D_)), ((-W, -D_ - .5), (-W, D_ + .5)), ((W, -D_ - .5), (W, D_ + .5))):
            if z == 4.4 and a[1] == b[1] == -D_: continue
            p.stick((a[0], a[1], z + p.R.uniform(-.15, .15)), (b[0], b[1], z + p.R.uniform(-.15, .15)), .22, col=mix(BARK, BARK_D, p.R.random()), cap=WOOD_L)
    for i in range(1, 6): x = lerp(-W, W, i / 6); p.stick((x, D_, .4), (x + p.R.uniform(-.2, .2), D_, 8.1), .15, col=BARK); i in (1, 5) and p.stick((x, -D_, .4), (x, -D_, 8.1), .15, col=BARK)
    for i in range(1, 5): y = lerp(-D_, D_, i / 5); p.stick((-W, y, .4), (-W, y, 8.0), .15, col=BARK_D); p.stick((W, y, .4), (W, y + .2, 8.0 if i != 2 else 4.0), .15, col=BARK_D)
    for i in range(1, 6): p.stick((lerp(-W, W, i / 6), -D_, 8.0), (lerp(-W, W, i / 6), D_, 8.0), .15, col=BARK)
    p.stick((-1.2, -D_ - .2, 0.3), (-3.4, -D_ - 2.8, .5), .16, col=BARK); p.stick((.4, -D_ - .4, .2), (1.6, -D_ - 3.6, .2), .16, col=BARK_D); p.stick((1.1, -D_, 8), (1.6, -D_ - .9, 4.9), .15, col=BARK)


# ════════ 협곡 ════════
def slabwall(p, W, H, seed_cols, d0=9.0, claw=False, foot=True):  # 세로로 쪼개진 절벽 한 폭. 앞면(-Y)이 대략 y=0
    RT[0] = 340; x = -W / 2 - 1.5; k = 0
    while x < W / 2 + 1:
        w = p.R.uniform(6.4, 10.5); h = H * p.R.uniform(.86, 1.06); y = p.R.uniform(-1.4, 1.6); p.chunk((w * 1.22, d0, h), at(x + w / 2, d0 / 2 + y, h / 2 - .5) @ rz(p.R.uniform(-7, 7)) @ ry(p.R.uniform(-1.6, 1.6)), cuts=9, depth=(.02, .10), bevel=.05, taper=.9, jit=.05, front=True, rough=.62, col=tint(ROCK, p.R.uniform(.86, 1.1))); x += w; k += 1
    RT[0] = 190
    for i in range(3 if foot else 0): x = p.R.uniform(-W / 2 + 2, W / 2 - 2); h = p.R.uniform(9, 24); p.chunk((p.R.uniform(4, 7), 5.4, h), at(x, 1.2 + p.R.uniform(-.6, .8), h / 2 - .6) @ rz(p.R.uniform(-14, 14)) @ rx(p.R.uniform(-3, 1)), cuts=10, depth=(.04, .16), bevel=.05, taper=.72, rough=.7, col=tint(ROCK, p.R.uniform(.84, 1.1)))
    RT[0] = 90
    if foot: [p.stone(p.R.uniform(.7, 1.7), at(p.R.uniform(-W / 2, W / 2), p.R.uniform(-2.6, -1.0), .4), flat=.75) for _ in range(4)]
    RT[0] = None


@prop(131)
def CliffA(p): slabwall(p, 32, 64, 0)
@prop(132)
def CliffB(p): slabwall(p, 32, 66, 1)
@prop(134)
def CliffC(p): slabwall(p, 32, 62, 2)
@prop(133)
def CliffClaw(p):  # 31 발톱 자국 절벽
    slabwall(p, 32, 64, 3, foot=False)
    for i in range(4):
        x = -4.6 + i * 2.5; pts = [(x + 4.4, 21 - i * .3), (x + 2.6, 16.6), (x + .5, 11.4), (x - 1.6, 6.4 + i * .5)]; w = (.9, 1.1, 1.0, .8)[i]; p.decal(pts, [.1, w, w * .85, .08], col=ROCK_L, mat="Rock", off=.06, sub=.8); p.decal(pts, [.05, w * .62, w * .5, .04], col=tint(ROCK_D, .3), mat="Dark", off=.12, sub=.8)
@prop(135)
def CliffCorner(p):  # 26 꺾이는 절벽(모서리 기둥)
    RT[0] = 300
    for a, r, w, h in ((.4, 2.6, 9, 65), (2.2, 2.8, 8.4, 61), (3.9, 2.6, 9.2, 67), (5.3, 3.0, 8, 58)): p.chunk((w, w * .95, h), at(math.cos(a) * r, math.sin(a) * r, h / 2 - .5) @ rz(math.degrees(a) + p.R.uniform(-9, 9)), cuts=10, depth=(.03, .12), bevel=.05, taper=.88, jit=.05, rough=.6, col=tint(ROCK, p.R.uniform(.86, 1.1)))
    RT[0] = 180
    for a, h in ((.1, 15), (1.5, 9), (2.9, 20), (4.6, 12)): p.chunk((5, 4.6, h), at(math.cos(a) * 6.4, math.sin(a) * 6.4, h / 2 - .5) @ rz(math.degrees(a)), cuts=10, depth=(.05, .18), bevel=.05, taper=.7, col=tint(ROCK, p.R.uniform(.84, 1.08)))
    RT[0] = None


@prop(136)
def RockArch(p):  # 27 돌다리 아치: 안쪽 폭 29, 안쪽 높이 21
    RT[0] = 260
    for s in (-1, 1):
        z = 0
        for i, (w, h) in enumerate(((10, 7.5), (9, 7), (8.4, 6.5), (8.6, 6))): p.chunk((w, 9.6 - i * .5, h * 1.1), at(s * (19.6 - i * .9), p.R.uniform(-.4, .4), z + h / 2) @ rz(p.R.uniform(-8, 8)), cuts=9, depth=(.04, .14), bevel=.06, rough=.8, col=tint(ROCK, p.R.uniform(.86, 1.1))); z += h
        for x, y, r in ((s * 15, -4.6, 1.8), (s * 17.5, 5, 2.1), (s * 24, -3.4, 1.7)): p.stone(r, at(x, y, r * .5))
    for i in range(6): t = (i + .5) / 6; x = lerp(-17.5, 17.5, t); z = 24.4 + 3.4 * math.sin(math.pi * t); p.chunk((7.6, 8.6, 5.6), at(x, p.R.uniform(-.4, .4), z) @ ry(-math.degrees(math.cos(math.pi * t) * .32)) @ rz(p.R.uniform(-5, 5)), cuts=9, depth=(.04, .14), bevel=.06, base=False, rough=.8, col=tint(ROCK, p.R.uniform(.86, 1.1)))
    for i in range(3): t = (i + 1) / 4; p.chunk((10, 7.4, 2.6), at(lerp(-15, 15, t), 0, 28.6 + 3.2 * math.sin(math.pi * t)) @ ry(-math.degrees(math.cos(math.pi * t) * .3)), cuts=7, depth=(.03, .12), bevel=.08, base=False, rough=.6)
    RT[0] = None


@prop(137)
def CaveMouth(p):  # 28 동굴 입구: 뚫린 데 폭 15 · 높이 14. 앞면(-Y)이 y=0
    RT[0] = 360
    for s in (-1, 1): p.chunk((10.5, 9.5, 62), at(s * 13.2, 4.8, 30.5) @ rz(s * 4), cuts=9, depth=(.02, .10), bevel=.05, front=True, taper=.92, rough=.62, col=tint(ROCK, p.R.uniform(.88, 1.08))); p.chunk((6.4, 7, 15), at(s * 10.0, 1.2, 6.8) @ ry(-s * 9) @ rz(s * 8), cuts=10, depth=(.05, .16), bevel=.05, taper=.8, rough=.8); p.stone(2.2, at(s * 12.5, -3.2, 1.0)); p.stone(1.4, at(s * 8.6, -3.9, .6)); p.stone(1.0, at(s * 15.8, -3.0, .4))
    p.chunk((19.5, 8.4, 6.4), at(0, 1.6, 16.8) @ ry(4), cuts=9, depth=(.04, .14), bevel=.06, base=False, rough=.8, col=tint(ROCK, 1.06)); p.chunk((13, 7.4, 5.2), at(-1.4, .4, 21.2) @ ry(-7), cuts=9, depth=(.04, .16), bevel=.06, base=False, rough=.8)
    for x, w, h, z in ((-4.6, 10, 40, 42), (4.8, 10.4, 42, 42)): p.chunk((w, 9, h), at(x, 5.6, z) @ rz(p.R.uniform(-5, 5)), cuts=8, depth=(.02, .10), bevel=.05, front=True, base=False, rough=.6, col=tint(ROCK, p.R.uniform(.88, 1.06)))
    for x, y, r in ((-5.5, -5.4, .7), (4.6, -5.8, .9), (.6, -6.6, .5)): p.stone(r, at(x, y, r * .4))
    RT[0] = None


@prop(138)
def LeanSlabs(p):  # 29 서로 기댄 바위판
    p.chunk((9.5, 4.2, 22), at(-5.0, 0, 8.4) @ ry(27) @ rz(4), cuts=9, depth=(.03, .12), bevel=.07, rough=.8); p.chunk((8.6, 4.0, 24), at(4.2, .6, 9.2) @ ry(-25) @ rz(-6), cuts=9, depth=(.03, .12), bevel=.07, rough=.8, col=tint(ROCK, .92)); p.chunk((6, 5, 6), at(1.8, 3.4, 2) @ rz(20), cuts=12, bevel=.05); p.scatter(8, 7, 11, (.5, 1.6))
@prop(139)
def RockNeedle(p):  # 30 외바위
    p.chunk((8.4, 7.4, 30), at(0, 0, 14.2) @ ry(2), cuts=12, depth=(.03, .14), bevel=.05, taper=.5, rough=.8); p.chunk((5.4, 5, 15), at(3.4, -1.4, 6.6) @ rz(24) @ ry(-4), cuts=10, bevel=.05, taper=.62, col=tint(ROCK, .92)); p.chunk((4.6, 4.4, 9), at(-3.6, -1.2, 3.8) @ rz(-18), cuts=10, bevel=.05, taper=.66); p.scatter(7, 5.4, 8, (.4, 1.3))


@prop(140)
def RockOverhang(p):  # 32 바위 처마
    p.chunk((8, 7.4, 10.5), at(3.4, 1.2, 4.6), cuts=11, depth=(.05, .18), bevel=.05, taper=1.18, rough=.8); p.chunk((20, 13, 4.8), at(-1.6, 0, 11.4) @ ry(-4), cuts=10, depth=(.04, .16), bevel=.07, base=False, rough=.8); p.chunk((11, 9, 2.6), at(1.4, .6, 14.2) @ rz(14), cuts=8, bevel=.08, base=False, col=tint(ROCK, .94)); p.scatter(8, 4.5, 8.5, (.5, 1.5))
@prop(141)
def BlockHeap(p):  # 33 무너진 네모 바위 더미
    for x, y, z, w, d, h, a, b in ((-4.4, 1.6, 4.4, 5.4, 5, 9, 6, 2), (.6, 2.0, 2.6, 5.6, 5, 5.4, -10, 4), (5.2, 1.4, 2.0, 5, 4.6, 4.4, 16, -6), (-1.6, -1.6, 1.5, 4.4, 4, 3.6, 24, 9), (3.0, -2.2, 1.4, 4, 3.8, 3.2, -20, -12), (1.0, 1.0, 6.4, 4, 3.6, 3.4, 30, 18), (-6.8, -2, 1.2, 3.6, 3.4, 2.8, 40, 0), (7.6, -1.8, 1.0, 3, 3, 2.4, 12, 14), (4.4, 1.6, 5.4, 3.4, 3.4, 2.8, -34, -14)): p.chunk((w, d, h), at(x, y, z) @ rz(a) @ ry(b), cuts=5, depth=(.03, .12), bevel=.07, rough=.55, col=tint(ROCK, p.R.uniform(.84, 1.1)))
    p.scatter(9, 7, 10.5, (.4, 1.2))
@prop(142)
def SplitBoulder(p):  # 34 쪼개진 바위
    for s in (-1, 1):
        q = len(p.d.get("Rock", dict(v=[]))["v"]); p.chunk((15, 12, 12), at(0, 0, 5) @ rz(12), cuts=17, depth=(.05, .18), bevel=.04, rough=.9); d = p.d["Rock"]
        for v in d["v"][q:]:
            c = .8 + .35 * math.sin(v.z * 1.1)
            if v.x * s < c: v.x = s * c
            v.x += s * .4; v.xyz = at(s * 1.0, 0, 0) @ ry(s * 7) @ v
        p.R = random.Random(142)
    p.R = random.Random(77); p.scatter(10, 7, 10, (.4, 1.2)); [p.stone(r, at(x, y, r * .4)) for x, y, r in ((.2, -3, .8), (-.3, 1.6, .6), (.1, -5.6, 1.0))]
@prop(143)
def TeethRocks(p):  # 35 이빨처럼 솟은 바위 줄
    for x, y, r, h in ((-8, .4, 1.7, 6.2), (-5.2, 0, 2.3, 12.4), (-2.2, .5, 1.9, 8.6), (.4, 0, 2.2, 10.2), (3.2, .3, 1.8, 7.0), (5.6, 0, 2.2, 11.4), (8.2, .3, 1.5, 5.4), (-3.6, -1.9, 1.1, 3.6), (1.8, -1.9, 1.2, 4.2), (6.9, -1.7, 1.0, 3.0)): p.chunk((r * 2, r * 1.8, h), at(x, y, h * .46) @ rz(p.R.uniform(0, 90)) @ ry(p.R.uniform(-7, 7)), cuts=9, depth=(.05, .16), bevel=.06, taper=.16, rough=.4, col=tint(ROCK, p.R.uniform(.84, 1.1)))
    p.scatter(8, 3, 10, (.3, .9))
@prop(144)
def StainSlab(p):  # 36 얼룩진 납작바위
    p.chunk((13, 9.6, 3.0), at(0, 0, 1.1), cuts=9, depth=(.03, .12), bevel=.1, jit=.05, rough=.7); p.scatter(6, 7, 9, (.4, 1.0)); moss_on(p, ["Rock"], (-3.6, -2.6, 3.4, 2.4), 2.2, n=22, off=.03, wob=1.1, scale=1.3, nz=.75, col=(112, 62, 40), col2=(82, 42, 30), mat="Stain"); moss_on(p, ["Rock"], (-5.4, -3.8, -2.4, -.6), 2.4, n=9, off=.03, wob=.9, scale=1.6, nz=.75, col=(112, 62, 40), col2=(82, 42, 30), mat="Stain")
MATS["Stain"] = 1


@prop(145)
def RibCage(p):  # 39 큰 갈비뼈
    S = lambda t: V(lerp(-7.5, 7.5, t), .3 * math.sin(t * 5), 8.2 + 1.7 * math.sin(math.pi * t) - 1.6 * t)
    for i in range(12):
        t = i / 11; q = S(t); p.chunk((1.35, 1.5, 1.35), Matrix.Translation(q) @ ry(8 * math.cos(math.pi * t)), cuts=5, bevel=.2, col=tint(BONE, p.R.uniform(.82, 1)), mat="Bone", rough=0); p.tube([q + V(0, 0, .4), q + V(.35, 0, 1.7)], [.3, .1], sides=5, col=BONE, mat="Bone")
        if 1 <= i <= 10:
            k = math.sin(math.pi * (t * .86 + .1)); w, h = 3.6 + 1.6 * k, q.z - .2
            for s in (-1, 1):
                if (i, s) in ((3, 1), (8, -1)): continue
                e = .93 if (i, s) != (6, 1) else .55; pts = [q + V(-.5 * u, s * w * math.sin(u * 2.5) , -h * (1 - math.cos(u * 1.62)) / 1.05) for u in [e * j / 7 for j in range(8)]]; p.tube(pts, [.36, .34, .32, .3, .27, .23, .17, .06], sides=6, col=tint(BONE, p.R.uniform(.8, .98)), mat="Bone", smooth=True, rough=.06)
    p.scatter(6, 3, 8, (.2, .5), col=DIRT); p.bone((-3, -4.6, .3), (.2, -5.4, .3), .3); p.bone((4, 3.8, .3), (6.8, 5, .4), .26)


@prop(146)
def MoleHole(p):  # 40 벽두더지 굴(흙을 파낸 굴 입구). 뒤(+Y)가 벽
    n, m = 20, 7; vs, fs, cs = [], [], []; o = 3.3
    prof = [(3.0, -1.6, 0), (3.2, -2.6, 0), (4.2, -3.0, 0), (6.0, -1.6, 0), (7.6, 1.2, 0), (8.2, 5.0, 0)]
    for i, (r, y, _) in enumerate(prof):
        for j in range(n + 1): a = math.pi * (-.12 + 1.24 * j / n); k = r * (1 + .10 * noise.noise(V(math.cos(a) * 2 + o, math.sin(a) * 2, i * .8)) + p.R.uniform(-.02, .02)); vs.append(V(math.cos(a) * k * 1.12, y + p.R.uniform(-.12, .12), max(-.5, 2.2 + math.sin(a) * k)))
    for i in range(len(prof) - 1):
        for j in range(n): a = i * (n + 1) + j; fs.append([a, a + n + 1, a + n + 2, a + 1]); cs.append(tint(EARTH, p.R.uniform(.88, 1.08)))
    p.raw("Earth", vs, fs, cs, True); p.raw("Dark", [V(math.cos(TAU * i / 16) * 3.5, -1.5, 2.3 + math.sin(TAU * i / 16) * 3.2) for i in range(16)], [list(range(16))], [(16, 12, 11)]); mound(p, 6.4, .9, .6, at(0, -4.0, 0), n=16, rings=3)
    p.scatter(16, 4, 8.5, (.3, .9), arc=(math.pi, TAU), col=DIRT); p.scatter(8, 3, 6, (.7, 1.2), arc=(math.pi * .95, TAU * 1.02), m=at(0, .6, 0))


@prop(147)
def RubRock(p):  # 41 몸 비빈 바위
    p.chunk((8.6, 7, 15), at(0, 0, 6.8), cuts=11, depth=(.04, .15), bevel=.05, taper=.62, front=True, rough=.6); p.chunk((5, 4.4, 4.4), at(-4.6, -1.4, 1.6) @ rz(20), cuts=11, bevel=.06); p.scatter(6, 5, 7, (.4, 1.1))
    for i in range(3): x = -1.0 + i * 1.3; pts = [(x + 1.7, 9.6 - i * .3), (x + .6, 7.6), (x - .5, 5.4)]; p.decal(pts, [.05, .42, .05], col=ROCK_L, mat="Rock", off=.04); p.decal(pts, [.03, .24, .03], col=tint(ROCK_D, .4), mat="Dark", off=.08)
    T = p.tree(["Rock"])
    for x, z in ((2.6, 9.4), (3.0, 7.2), (-2.6, 4.2), (2.4, 5.4), (-2.9, 8.2)):
        h = T.ray_cast(V(x, -40, z), V(0, 1, 0))[0]
        if h: [leaf(p, h + V(p.R.uniform(-.5, .5), 0, p.R.uniform(-.6, .6)), V(p.R.uniform(-.7, .7), -.55, -1), V(0, -1, 0), p.R.uniform(.9, 1.7), .3, tint((118, 108, 98), p.R.uniform(.7, 1.15)), mat="Cloth", curl=.4) for _ in range(11)]


@prop(148)
def TwigNest(p):  # 42 나뭇가지 둥지
    mound(p, 4.4, .5, n=14, rings=2)
    for i in range(120):
        a = p.R.uniform(0, TAU); z = p.R.random(); r = lerp(5.2, 4.2, z) + p.R.uniform(-.9, .7); s = p.R.uniform(.45, 1.0) * p.R.choice((-1, 1)); h = .25 + z * 2.1; pts = [V(math.cos(a + s * k) * (r + .25 * math.sin(k * 9 + i)), math.sin(a + s * k) * (r + .25 * math.sin(k * 9 + i)), h + p.R.uniform(-.25, .25) + (.35 if k in (0, 1) else 0)) for k in (0, .5, 1)]; p.tube(pts, [.05, p.R.uniform(.1, .2), .04], sides=4, col=tint(mix(BARK, BARK_D, p.R.random()), p.R.uniform(.8, 1.15)), caps=False)
    for i in range(26): a = p.R.uniform(0, TAU); r = p.R.uniform(0, 3.2); leaf(p, V(math.cos(a) * r, math.sin(a) * r, .5 + .06 * r), V(p.R.uniform(-1, 1), p.R.uniform(-1, 1), .15), V(0, 0, 1), .9, .45, tint(DRY, p.R.uniform(.7, 1.05)))


@prop(149, False)
def PitRim(p):  # 44 밑이 꺼진 구덩이 둘레(가운데 반지름 6 은 땅을 파냄)
    for i in range(19): a = TAU * i / 19 + p.R.uniform(-.08, .08); r = 6.4 + p.R.uniform(-.3, .5); p.chunk((2.6, p.R.uniform(1.6, 2.4), p.R.uniform(.9, 1.5)), at(math.cos(a) * r, math.sin(a) * r, .12) @ rz(math.degrees(a) + 90) @ rx(p.R.uniform(6, 20)), cuts=6, depth=(.05, .2), bevel=.12, rough=0, col=tint(mix(ROCK, DIRT, .35), p.R.uniform(.85, 1.1)))
    for a, l, t in ((.5, 6.4, 18), (.9, 5.8, 24), (2.4, 6.6, 15), (3.0, 5.6, 27), (4.3, 6.2, 20), (5.4, 5.4, 25), (5.0, 6.8, 12)): d = V(math.cos(a), math.sin(a), 0); plank(p, d * 8.2 + V(0, 0, .8), d * (8.2 - l) + V(d.y, -d.x, 0) * p.R.uniform(-1.6, 1.6) + V(0, 0, .8 - l * math.sin(math.radians(t))), p.R.uniform(1.1, 1.5), .3, mix(WOOD_L, WOOD, p.R.random()))
    for a in (1.7, 3.7): d = V(math.cos(a), math.sin(a), 0); s = V(-d.y, d.x, 0); p.cloth(lambda u, v: d * lerp(8.4, 4.6, v) + s * lerp(-1.9, 1.9, u) + V(0, 0, 1.0 + .16 * math.sin(u * 8) - 3.2 * max(0, v - .5) ** 1.3), 7, 7, col=tint(HIDE, .9), ragged=.95, stain=.07)
    for a in (.1, 2.0, 4.8): q = V(math.cos(a) * 7.8, math.sin(a) * 7.8, .7); p.bone(q, q + V(math.cos(a + 2), math.sin(a + 2), .1) * 2.4, .26)


@prop(150)
def WindBush(p):  # 45 바람에 휜 가시나무
    for i in range(8): a = i * 2.4; limb(p, V(math.cos(a) * .4, math.sin(a) * .4, -.1), V(math.cos(a) * .55 + .35, math.sin(a) * .55, 1.0), p.R.uniform(2.8, 4.0), .26, 2, [], (94, 76, 60), spread=.75, up=.35, segs=4, kids=(2, 3), wind=V(1.5, .2, -.1), shrink=.74, sides=(5, 4, 3), wob=.16)
    p.tuft((-.3, .2, 0), 10, 1.5, col=DRY, lean=1.1); p.scatter(5, .8, 2.4, (.2, .5))
@prop(151)
def DryGrass(p):  # 협곡·사막 마른 풀(바람 쪽으로 누움)
    for x, y in ((0, 0), (1.3, .6), (-1.0, .9), (.3, -1.1)): p.tuft((x, y, 0), 9, p.R.uniform(1.8, 3.0), col=mix(DRY, DRY_D, p.R.random() * .7), spread=.4, w=.09, lean=.9)


@prop(152)
def PathMark(p):  # 46 천 묶은 길 표시
    for i, (n, r0, z) in enumerate(((9, 2.4, .5), (7, 1.7, 1.4), (5, 1.0, 2.3), (3, .5, 3.1))): [p.chunk((1.6, 1.4, 1.15), at(math.cos(TAU * k / n + i) * r0, math.sin(TAU * k / n + i) * r0, z) @ rz(p.R.uniform(0, 180)) @ rx(p.R.uniform(-12, 12)), cuts=7, depth=(.05, .2), bevel=.14, rough=0, col=tint(ROCK, p.R.uniform(.84, 1.12))) for k in range(n)]
    p.stick((0, 0, 2), (.4, 0, 9.4), .17, col=WOOD_D, bend=.04); p.wrap((.36, 0, 8.2), .2, .06, 4)
    p.cloth(lambda u, v: (.45 + v * 4.8, .1 + .45 * math.sin(v * 7), 8.7 - u * 1.3 * (1 - v * .45) - 1.7 * v ** 1.5 + .25 * math.sin(v * 6 + u)), 4, 11, col=(158, 128, 72), th=.05, ragged=.55); p.scatter(6, 2.8, 4.4, (.3, .7))
@prop(153)
def RopeLadder(p):  # 48 줄사다리와 말뚝(땅에 떨어진 것)
    p.chunk((4.6, 4.2, 3.4), at(5.6, 1.2, 1.3) @ rz(12), cuts=12, bevel=.07); p.stick((5.6, 1.0, 1.6), (5.9, 1.2, 6.4), .42, col=WOOD, cap=WOOD_L, tip=1.0); p.wrap((5.75, 1.1, 4.8), .48, .09, 3)
    P = lambda t: V(lerp(-6.4, 2.6, t), lerp(-2.4, .4, t) + math.sin(t * 5) * .3, .22)
    for i in range(6): t = i / 6; q = P(t); s = (P(t + .05) - P(t - .05)).normalized().cross(V(0, 0, 1)) * 1.45; p.stick(q - s, q + s, .15, col=WOOD, cap=WOOD_L, segs=2)
    for k in (-1, 1): p.rope([P(j / 12) + (P(j / 12 + .02) - P(j / 12 - .02)).normalized().cross(V(0, 0, 1)) * 1.2 * k + V(0, 0, .12) for j in range(12)] + [V(3.4, .6 + k * .4, .4), V(4.8, .8, 3.2), V(5.5, 1.0, 5.0)], .1)
    for i in range(3): p.lathe([(.85 - i * .22, -1.25), (.95 - i * .22, -1.25), (.95 - i * .22, 1.25), (.85 - i * .22, 1.25)], at(-7.2, -2.8, .95) @ rz(20) @ ry(90), n=10, col=mix(WOOD, ROPE, .4), mat="Rope")


# ════════ 망자의 땅 ════════
@prop(161)
def WallCorner(p):  # 49 창 뚫린 벽 모서리
    blockwall(p, -11, .9, lambda x: 13.4 - max(0, -x - 1.5) * 1.05 + 1.0 * math.sin(x * 1.7), M=at(0, 0, 0)); win = lambda x, z: 4.2 < x < 7.8 and 4.4 < z < 9.6
    blockwall(p, 1.0, 13, lambda x: 13.6 - max(0, x - 5) * .95 + .9 * math.sin(x * 2.1), M=rz(-90), hole=win); M = rz(-90)
    for z, w in ((4.5, 4.8), (9.9, 5.0)): p.chunk((w, 2.2, .8), M @ at(6, 0, z), cuts=3, depth=(.02, .08), bevel=.12, rough=0, base=False, col=ROCK_L)
    mound(p, 6.0, 1.5, .8, at(-3.2, -3.4, 0), mat="Dirt", col=DIRT); [p.chunk((2.8, 1.7, 1.6), at(x, y, .6) @ rz(a) @ rx(b), cuts=3, bevel=.09, rough=0, col=tint(ROCK, p.R.uniform(.85, 1.1))) for x, y, a, b in ((-8.6, -3.2, 20, 10), (-5.8, -5.4, 70, -8), (3.2, -9.6, 40, 14), (-2.0, -7.8, 110, 6), (-11.8, -1.6, 0, 20))]; moss_on(p, ["Rock"], (-11, -13, 2, 1), .9, n=26, off=.08, wob=.5, scale=.5, nz=.5)
@prop(162)
def WallLong(p):  # 집 벽(문 자리 하나)
    blockwall(p, -11, 11, lambda x: 11.5 + 1.6 * math.sin(x * .55 + 1) - max(0, x - 6) * 1.1, hole=lambda x, z: -2.7 < x < 2.7 and z < 9.4); p.chunk((7.4, 2.3, 1.4), at(0, 0, 9.9), cuts=3, depth=(.02, .08), bevel=.1, rough=0, base=False, col=ROCK_L)
    [p.chunk((2.8, 1.7, 1.6), at(x, y, .6) @ rz(a) @ rx(8), cuts=3, bevel=.09, rough=0, col=tint(ROCK, p.R.uniform(.85, 1.1))) for x, y, a in ((7.6, -3, 30), (9.8, -1.8, 80), (-8, 2.8, 10), (5, 3.2, 130))]; moss_on(p, ["Rock"], (-11, -1.5, 11, 1.5), 7, n=30, off=.08, wob=5, scale=.35, nz=.6)


@prop(163)
def StoneGate(p):  # 50 무너진 돌문(안쪽 폭 9)
    for s in (-1, 1): z = 0; [(p.chunk((3.2, 3.0, 2.1), at(s * 6.1 + p.R.uniform(-.1, .1), p.R.uniform(-.1, .1), 1.0 + i * 2.05) @ rz(p.R.uniform(-3, 3)), cuts=3, depth=(.02, .1), bevel=.08, rough=0, base=False, col=tint(ROCK, p.R.uniform(.86, 1.1)))) for i in range(5)]; p.chunk((4.0, 3.6, 1.1), at(s * 6.1, 0, 10.7), cuts=3, bevel=.12, rough=0, base=False, col=ROCK_L)
    for i in range(9): a = math.pi * (i + .5) / 9; r = 6.1; p.chunk((2.3, 2.8, 2.5), at(math.cos(a) * r, p.R.uniform(-.08, .08), 11.3 + math.sin(a) * r) @ ry(90 - math.degrees(a)), cuts=3, depth=(.02, .1), bevel=.08, rough=0, base=False, col=tint(ROCK, p.R.uniform(.86, 1.1)))
    p.chunk((2.8, 3.4, 3.4), at(0, 0, 18.2), cuts=4, bevel=.09, rough=0, base=False, col=ROCK_L); blockwall(p, 7.7, 14, lambda x: 11 - (x - 7.7) * 1.5 + math.sin(x * 2)); blockwall(p, -13, -7.7, lambda x: 8 + (x + 7.7) * 1.3 + math.sin(x * 2))
    moss_on(p, ["Rock"], (-14, -2, 14, 2), 1.6, n=34, off=.09, wob=2.5, scale=.4, nz=.5); p.scatter(8, 7, 13, (.4, 1.2))


@prop(164)
def LeanPillar(p):  # 51 기운 기둥
    drums(p, 16.5, 1.75, at(-1.2, 0, -.6) @ ry(13), 5, cap=True, broken=False); p.scatter(8, 2.4, 5.4, (.5, 1.3)); mound(p, 4.6, .7, mat="Dirt", col=DIRT, n=14, rings=3)
@prop(165)
def FallenPillar(p):  # 쓰러진 기둥 토막
    x = -8
    for i, (l, a, y) in enumerate(((5.2, 6, 0), (4.4, -9, .5), (4.8, 14, -.6), (3.0, 38, 1.0))): drums(p, l, 1.75, at(x, y, 1.45) @ rz(a) @ ry(90), 1, broken=i == 3); x += l + p.R.uniform(.5, 1.2)
    p.scatter(9, 2.5, 9, (.4, 1.1))
@prop(166)
def StumpPillar(p):  # 부러져 선 기둥
    p.chunk((5, 5, 1.2), at(0, 0, .4), cuts=3, bevel=.12, rough=0, col=ROCK_L); drums(p, 8.6, 1.7, at(0, 0, .9), 3, broken=True); p.scatter(7, 3, 5, (.4, 1.1))


@prop(167)
def StairStub(p):  # 52 끊긴 계단
    mound(p, 8.4, 5.2, .82, at(0, 4.4, -.2), mat="Dirt", col=DIRT, n=18, rings=4)
    for i in range(6): p.chunk((8.6, 2.3, 1.2), at(p.R.uniform(-.1, .1), -4.4 + i * 1.75, .5 + i * .98) @ rz(p.R.uniform(-1.5, 1.5)), cuts=3, depth=(.02, .08), bevel=.12, rough=0, base=False, col=tint(ROCK, p.R.uniform(.9, 1.1))); [p.chunk((1.9, 2.4, 2.6 + i * .98), at(s * 5.2, -4.4 + i * 1.75, (2.0 + i * .98) / 2) @ rz(p.R.uniform(-2, 2)), cuts=3, depth=(.02, .08), bevel=.08, rough=0, col=tint(ROCK, p.R.uniform(.86, 1.05))) for s in (-1, 1)]
    moss_on(p, ["Rock"], (-6.5, -6, 6.5, 6.5), .8, n=24, off=.08, wob=1.6, scale=.6, nz=.6); p.scatter(6, 6, 8.5, (.4, 1.0))
@prop(168)
def RuinHeap(p):  # 53 돌 무더기와 부러진 들보
    for i, (x, y, z, a, b, c) in enumerate(((-3.6, 1.2, 1.2, 4, 0, 0), (-3.5, 1.3, 3.5, -4, 2, 0), (-3.6, 1.2, 5.7, 9, -3, 3), (-.4, .8, 1.2, 22, 12, 0), (2.6, 1.4, 1.1, -14, -8, 6), (.6, -1.8, 1.0, 40, 18, 10), (-2.6, -1.9, 1.0, 66, 9, -8), (3.6, -1.4, .9, 12, -20, 0), (.8, .6, 3.3, 34, 26, 12), (5.6, .6, .9, 74, 0, 14), (-5.8, -1.0, .9, 28, 12, 0), (2.4, 1.4, 3.0, 8, -22, 0))): p.chunk((3.3, 2.5, 2.2), at(x, y, z) @ rz(a) @ ry(b) @ rx(c), cuts=4, depth=(.03, .12), bevel=.08, rough=0, base=False, col=tint(ROCK, p.R.uniform(.84, 1.12)))
    plank(p, (.6, .4, 1.0), (5.0, -.4, 8.6), 1.3, 1.1, WOOD_D); p.scatter(8, 5, 8, (.4, 1.0)); moss_on(p, ["Rock"], (-7, -4, 7, 4), 1.6, n=22, off=.08, wob=1.8, scale=.5, nz=.6)
@prop(169)
def LowWall(p):  # 54 낮은 돌담
    blockwall(p, -11, 11, lambda x: 4.4 + 1.6 * math.sin(x * .5 + 2.2) + (2 if abs(x) > 8.6 else 0), bh=1.45); [p.chunk((3.4, 2.7, 1.0), at(s * 9.7, 0, 6.8), cuts=3, bevel=.14, rough=0, base=False, col=ROCK_L) for s in (-1, 1)]; p.scatter(8, 3, 11, (.4, 1.0)); moss_on(p, ["Rock"], (-11, -1.6, 11, 1.6), 1.6, n=30, off=.08, wob=1.6, scale=.4, nz=.6)


def gravestone(p, w, h, t, lean, col=ROCK, top="round"):
    O = [(-w / 2, 0), (-w / 2, h * .72)] + ([(-w / 2 * math.cos(a), h * .72 + h * .28 * math.sin(a)) for a in (.5, 1.0, 1.57, 2.1, 2.6)] if top == "round" else [(-w * .36, h * .8), (-w * .2, h * .84), (0, h), (w * .2, h * .84), (w * .36, h * .8)]) + [(w / 2, h * .72), (w / 2, 0)]
    p.chunk((w, t, h), at(0, 0, h / 2 - .5) @ rx(lean[0]) @ ry(lean[1]), cuts=2, depth=(.01, .05), bevel=.09, front=True, rough=.35, outline=O, col=col)
@prop(170)
def GraveA(p): gravestone(p, 4.0, 6.4, 1.1, (-9, 4)); [p.decal([(-1.1, z), (1.1 * k, z + .05)], [.16, .1], col=tint(ROCK_D, .5), mat="Dark", off=.03) for z, k in ((4.0, 1), (3.3, .8), (2.6, .4))]; mound(p, 3.4, .55, n=12, rings=3, m=at(0, -1.6, 0)); moss_on(p, ["Rock"], (-2.4, -1.5, 2.4, 1.5), 2, n=12, off=.07, wob=2.5, scale=.6, nz=.3); p.scatter(3, 2, 3.4, (.2, .5))
@prop(171)
def GraveB(p): gravestone(p, 3.6, 5.2, 1.0, (7, -9), top="point"); [p.decal(q, [.18, .14], col=tint(ROCK_D, .5), mat="Dark", off=.03) for q in ([(.5, 3.9), (.2, 2.1)], [(-.5, 3.3), (1.2, 3.4)])]; mound(p, 3.0, .5, n=12, rings=3, m=at(0, -1.2, 0)); p.scatter(4, 1.8, 3.2, (.2, .5))
@prop(172)
def GraveC(p):  # 부러진 묘비
    gravestone(p, 4.2, 3.2, 1.1, (4, 5)); p.chunk((4.0, 3.0, 1.0), at(.8, -3.2, .5) @ rz(17) @ rx(-7), cuts=6, depth=(.03, .14), bevel=.1, rough=0, col=tint(ROCK, .95)); mound(p, 3.6, .5, n=12, rings=3, m=at(0, -1.6, 0)); p.scatter(4, 2, 4, (.25, .6))


@prop(173)
def OpenGrave(p):  # 56 열린 무덤
    p.raw("Dark", [V(-2.6, -5, .16), V(2.6, -5, .16), V(2.6, 5, .16), V(-2.6, 5, .16)], [[0, 1, 2, 3]], [(9, 8, 9)])
    for i in range(22): t = i / 22 * 4; k = int(t); u = t - k; x, y = ((lerp(-3, 3, u), -5.4), (3.0, lerp(-5.4, 5.4, u)), (lerp(3, -3, u), 5.4), (-3.0, lerp(5.4, -5.4, u)))[k]; p.chunk((2.1, 1.5, 1.1), at(x, y, .2) @ rz((0, 90, 0, 90)[k] + p.R.uniform(-9, 9)) @ rx(p.R.uniform(-9, 9)), cuts=4, bevel=.12, rough=0, col=tint(mix(ROCK, DIRT, .4), p.R.uniform(.8, 1.05)))
    mound(p, 4.0, 2.0, .9, at(7.0, 1.4, 0), n=14, rings=4); p.scatter(12, 3.6, 7.5, (.25, .7), col=DIRT); p.stick((5.0, -2.6, .3), (6.4, 3.4, 2.4), .16, col=WOOD); p.chunk((1.3, .12, 1.8), at(4.8, -3.3, .3) @ rz(12) @ rx(70), cuts=3, bevel=.2, col=mix(IRON, RUST, .5), mat="Iron")
@prop(174)
def StoneCoffin(p):  # 57 뚜껑 열린 돌관
    for s in (-1, 1): p.chunk((10, .95, 4.0), at(0, s * 2.35, 2.2), cuts=3, depth=(.02, .07), bevel=.1, rough=0, col=tint(ROCK, p.R.uniform(.92, 1.06))); p.chunk((.95, 4.2, 4.0), at(s * 4.55, 0, 2.2), cuts=3, depth=(.02, .07), bevel=.1, rough=0)
    p.chunk((11, 6.4, .9), at(0, 0, .35), cuts=3, bevel=.14, rough=0, col=ROCK_L); p.raw("Dark", [V(-4.2, -2, 1.5), V(4.2, -2, 1.5), V(4.2, 2, 1.5), V(-4.2, 2, 1.5)], [[0, 1, 2, 3]], [(14, 12, 14)])
    M = at(1.4, -4.6, 2.5) @ rz(9) @ rx(52); p.chunk((10.6, 5.8, .9), M, cuts=4, depth=(.02, .07), bevel=.12, rough=0, base=False); p.chunk((8.6, 3.4, .7), M @ at(0, 0, .75), cuts=3, bevel=.2, rough=0, base=False, col=ROCK_L); p.chunk((2.0, 1.6, .7), M @ at(-3.6, 0, 1.2), cuts=3, bevel=.2, rough=0, base=False)
    p.bone((-2.8, .6, 1.9), (.4, .9, 1.9), .22); p.skull((0, 0, 0), .7, at(2.8, .2, 2.1) @ rz(60)); moss_on(p, ["Rock"], (-6, -8, 6, 3.4), 3.6, n=20, off=.07, wob=2, scale=.5, nz=.6); p.scatter(5, 6, 7.5, (.3, .8))


@prop(175)
def TombHouse(p):  # 58 돌무덤 집
    W, D_, H = 6.4, 7.4, 10.4; door = lambda x, z: abs(x) < 2.3 and z < 7.6
    blockwall(p, -W, W, lambda x: H, y=-D_, bw=3.4, bh=2.0, hole=door, th=1.6); blockwall(p, -W, W, lambda x: H, y=D_, bw=4.2, bh=2.6, th=1.6)
    for s in (-1, 1): blockwall(p, -D_ + .8, D_ - .8, lambda x: H, bw=3.8, bh=2.3, th=1.6, M=at(s * (W - .7), 0, 0) @ rz(90)); p.chunk((2.2, 2.2, 11.4), at(s * (W + .1), -D_ - .3, 5.4), cuts=3, depth=(.01, .06), bevel=.08, rough=0, col=ROCK_L); p.chunk((1.2, 1.6, 8.2), at(s * 2.7, -D_ - .5, 4.0), cuts=3, bevel=.1, rough=0, col=ROCK_L)
    p.chunk((7.2, 1.8, 1.3), at(0, -D_ - .5, 8.6), cuts=3, bevel=.12, rough=0, base=False, col=ROCK_L); p.chunk((15.4, 17.2, 1.1), at(0, 0, H + .7), cuts=3, depth=(.01, .05), bevel=.12, rough=0, base=False, col=ROCK_L)
    p.raw("Dark", [V(-2.3, -D_ + .5, 0), V(2.3, -D_ + .5, 0), V(2.3, -D_ + .5, 7.8), V(-2.3, -D_ + .5, 7.8)], [[0, 1, 2, 3]], [(10, 9, 11)])
    for s in (-1, 1):
        for i in range(5):
            for j in range(3):
                if (s, i, j) in ((1, 1, 2), (1, 1, 1), (1, 2, 2), (-1, 3, 2), (1, 0, 2)): continue
                y = lerp(-7.2, 7.2, i / 4); u = (j + .5) / 3; p.chunk((3.4, 3.9, .7), at(s * lerp(7.6, .8, u), y + p.R.uniform(-.2, .2), H + 1.5 + u * 4.6 + p.R.uniform(-.1, .1)) @ ry(s * 33) @ rz(p.R.uniform(-4, 4)), cuts=3, depth=(.02, .1), bevel=.14, rough=0, base=False, col=tint(ROCK_D, p.R.uniform(.7, .95)))
    p.chunk((12.4, 1.3, 5.2), at(0, -D_ + .2, H + 3.4), cuts=0, bevel=.06, rough=0, front=True, outline=((-6.2, 0), (0, 5.2), (6.2, 0)), col=ROCK); p.raw("Dark", [V(-6.6, -6.6, H + 1.3), V(6.6, -6.6, H + 1.3), V(6.6, 7.2, H + 1.3), V(-6.6, 7.2, H + 1.3)], [[0, 1, 2, 3]], [(16, 14, 16)])
    p.chunk((8, 3.4, .9), at(0, -D_ - 2.4, .3), cuts=3, bevel=.12, rough=0, col=ROCK_L); moss_on(p, ["Rock"], (-8, -10, 8, 9), 9, n=30, off=.1, wob=9, scale=.3, nz=.4); p.scatter(8, 9, 12, (.4, 1.1))


@prop(176)
def SwordGrave(p):  # 59 검 새긴 큰 묘비
    p.chunk((7.2, 2.4, 15), at(0, 0, 7.0) @ ry(-2), cuts=4, depth=(.02, .06), bevel=.09, front=True, rough=.6, outline=((-3.5, 0), (-3.7, 5), (-3.4, 11.4), (-2.2, 14), (.2, 15), (2.4, 14.2), (3.5, 11.8), (3.6, 5), (3.4, 0))); c = tint(ROCK_D, .2)
    p.decal([(0, 11.6), (.05, 9.0), (0, 5.4), (.05, 2.6)], [.95, .9, .8, .06], col=c, mat="Dark", off=.05, sub=.4); p.decal([(-1.7, 9.4), (0, 9.2), (1.7, 9.4)], [.3, .75, .3], col=c, mat="Dark", off=.07, sub=.3); p.decal([(-.45, 11.9), (.45, 11.9)], [.8, .8], col=c, mat="Dark", off=.06, sub=.3)
    p.scatter(8, 3.6, 6, (.5, 1.3)); mound(p, 5.6, .8, .7, n=14, rings=3)
@prop(177)
def IronFence(p):  # 60 휜 쇠 울타리
    c = lambda: mix(IRON, RUST, p.R.uniform(.35, .9)); B = lambda x: .9 * math.exp(-((x - 1) / 2.6) ** 2)
    for z in (1.6, 5.2): p.tube([V(x, -B(x) * (1.4 if z > 2 else .5), z - B(x) * .5) for x in [lerp(-8, 8, k / 14) for k in range(15)]], .16, sides=5, col=c(), mat="Iron")
    for i in range(15):
        x = lerp(-7.6, 7.6, i / 14); h = p.R.uniform(6.6, 7.4); b = B(x)
        if i == 9: continue
        p.tube([V(x, 0, -.3), V(x + b * .5, -b * .5, 1.6), V(x - b * .6, -b * 1.7, 3.6), V(x, -b * 1.5, 5.2), V(x + p.R.uniform(-.1, .1), -b * 1.7, h)], .12, sides=5, col=c(), mat="Iron"); q = V(x, -b * 1.7, h); p.lathe([(.12, 0), (.3, .28), (.02, 1.0)], Matrix.Translation(q), n=5, col=c(), mat="Iron")
    for x in (-8.2, 8.2): p.chunk((2.0, 2.0, 7.2), at(x, 0, 3.2), cuts=4, depth=(.02, .1), bevel=.09, rough=0); p.chunk((2.6, 2.6, .8), at(x, 0, 7.0), cuts=3, bevel=.16, rough=0, base=False, col=ROCK_L)
    p.scatter(5, 2, 8, (.2, .6))


@prop(178)
def MudPool(p):  # 61 검은 진흙 웅덩이
    n = 22; o = 2.2; R0 = lambda a: 7.2 * (1 + .16 * math.sin(a * 2 + 1) + .09 * math.sin(a * 5)); vs, fs, cs = [], [], []
    for k, z in ((.86, .16), (.95, .55), (1.06, .62), (1.24, -.12)): vs += [V(math.cos(TAU * i / n) * R0(TAU * i / n) * k, math.sin(TAU * i / n) * R0(TAU * i / n) * .74 * k, z * p.R.uniform(.8, 1.2)) for i in range(n)]
    for r in range(3):
        for i in range(n): j = (i + 1) % n; fs.append([r * n + i, (r + 1) * n + i, (r + 1) * n + j, r * n + j]); cs.append(tint(EARTH, p.R.uniform(.88, 1.06)))
    p.raw("Earth", vs, fs, cs, True); p.raw("Water", [V(math.cos(TAU * i / n) * R0(TAU * i / n) * .93, math.sin(TAU * i / n) * R0(TAU * i / n) * .69, .3) for i in range(n)], [list(range(n))], [(24, 22, 24)]); p.scatter(6, 6.8, 9, (.3, .8), col=DIRT)
@prop(179)
def DeadTreeRag(p):  # 63 천 조각이 걸린 말라 죽은 나무
    bark(p, [V(0, 0, -.4), V(.5, 0, 2.6), V(-.5, .3, 6), V(.4, -.1, 9.4), V(.9, .2, 12)], [1.9, 1.3, 1.1, .9, .75], 9, ASH_D, knot=.22, lobes=.4, twist=.25, caps=False); roots(p, 1.4, 6, 3.6, ASH_D); tips = []
    for a, z, l, r, e in ((.2, 12, 7.6, .62, 1.1), (2.8, 11.6, 7.8, .6, .7), (4.3, 9.6, 6.8, .5, .35), (1.5, 9.0, 5.6, .46, .3), (5.4, 11.8, 6.4, .56, 1.6)): limb(p, V(.6 + math.cos(a) * .2, .1 + math.sin(a) * .2, z), V(math.cos(a), math.sin(a), e), l, r, 2, tips, ASH, spread=.85, up=.2, kids=(2, 2), sides=(7, 5, 4), wob=.3)
    tips.sort(key=lambda t: t[0].z)
    for i, (q, d) in enumerate(tips[1:20:2]):  # 찢어져 늘어진 천: 가지에 걸친 데는 뭉치고 아래로 갈수록 두세 갈래로 가늘어짐
        s = V(p.R.uniform(-1, 1), p.R.uniform(-1, 1), 0).normalized(); b = q - d * p.R.uniform(.6, 1.6); col = tint(p.R.choice(((104, 98, 84), (92, 92, 80), (112, 102, 86))), p.R.uniform(.85, 1.1)); o = p.R.uniform(0, 9)
        for k in range(p.R.randint(2, 3)): w = p.R.uniform(.24, .5); L = p.R.uniform(2.4, 6.6); x = (k - 1) * .55 + p.R.uniform(-.15, .15); p.cloth(lambda u, v: b + s * (x * (.55 + .7 * v) + lerp(-w, w, u) * (1.15 - .85 * v ** 1.5)) + V(.3 * math.sin(v * 5 + o + k), .28 * math.cos(v * 4 + o * 2 + k), .14 - L * v), 2, 8, col=tint(col, p.R.uniform(.88, 1.08)), th=.05, ragged=.45, stain=.1)
@prop(180)
def CrackedSlabs(p):  # 65 금 간 돌바닥
    for x, y, w, d, a in ((-4.4, 1.6, 7.6, 6.4, 6), (3.2, 2.6, 6.8, 5.2, -8), (4.6, -2.8, 5.6, 5, 11), (-2.4, -4.2, 6.6, 4.8, -5), (.6, -.8, 3.6, 3.4, 30)): p.chunk((w, d, 1.3), at(x, y, .02) @ rz(a) @ rx(p.R.uniform(-2.5, 2.5)) @ ry(p.R.uniform(-2.5, 2.5)), cuts=6, depth=(.03, .14), bevel=.1, rough=0, col=tint(ROCK_L, p.R.uniform(.84, 1.04)))
    p.scatter(9, 5, 9, (.2, .6))
@prop(181)
def BlackMound(p):  # 66 검은 흙 둔덕과 마른 풀
    mound(p, 7.4, 2.0, .8, n=18, rings=5); T = p.tree(["Earth"])
    for i in range(12):
        a = i * 2.4; r = p.R.uniform(2.6, 6.2); h = T.ray_cast(V(math.cos(a) * r, math.sin(a) * r * .8, 9), V(0, 0, -1))[0]
        if h: p.tuft((h.x, h.y, h.z - .05), 7, p.R.uniform(1.5, 2.8), col=mix(DRY_D, (96, 88, 72), p.R.random()), spread=.35, w=.07, lean=.35)
@prop(182)
def StuckWeapons(p):  # 68 꽂힌 녹슨 무기
    mound(p, 5.0, .8, n=14, rings=3)
    for x, y, h, a, b, w in ((-2.8, .6, 5.0, -16, 6, .8), (0, .2, 5.6, 5, -5, .95), (2.9, -.6, 4.6, 20, 7, .75), (1.2, 2.2, 5.2, -8, -11, .8)): M = at(x, y, h - .6) @ ry(a) @ rx(b); p.blade(h, w, M @ rx(180), rust=.75, t=.11, tip=.12, nick=.3); p.chunk((w * 2.9, .36, .34), M @ at(0, 0, .1), cuts=3, bevel=.15, col=mix(IRON, RUST, .7), mat="Iron"); p.tube([M @ V(0, 0, .2), M @ V(0, 0, 1.5)], [.17, .15], sides=6, col=HIDE_D, mat="Cloth"); p.ball(M @ V(0, 0, 1.7), .26, col=mix(IRON, RUST, .5), mat="Iron")
    for a, b, l in ((-13, 9, 9.6), (17, -7, 8.6), (-24, -4, 7.4)): M = at(a * .12, 1.0, -.5) @ ry(a) @ rx(b); p.tube([M @ V(0, 0, 0), M @ V(0, 0, l)], [.16, .13], sides=6, col=WOOD_D); p.blade(1.9, .75, M @ at(0, 0, l - .1), rust=.6, tip=.75, nick=.2)
    for x, y, a in ((-1.2, -2.8, 20), (3.4, -2.6, -34)): M = at(x, y, 1.1) @ rz(a) @ rx(62); p.lathe([(0.001, .62), (.5, .55), (.56, .3), (1.7, .16), (1.85, .1), (1.85, -.08), (0.001, -.06)], M, n=14, mat="Iron", cols=[mix(IRON, RUST, .3)] * 2 + [mix(RUST, WOOD_D, .5)] + [mix(IRON, RUST, .5)] * 3)


@prop(183)
def OldWell(p):  # 71 무너진 우물
    for r in range(4):
        for i in range(11):
            a = TAU * (i + .5 * (r % 2)) / 11
            if r == 3 and i in (2, 3, 4, 8): continue
            p.chunk((2.3, 1.5, 1.35), at(math.cos(a) * 3.5, math.sin(a) * 3.5, .65 + r * 1.32) @ rz(math.degrees(a) + 90 + p.R.uniform(-3, 3)), cuts=3, depth=(.02, .1), bevel=.1, rough=0, base=False, col=tint(ROCK, p.R.uniform(.84, 1.1)))
    p.raw("Dark", [V(math.cos(TAU * i / 14) * 2.9, math.sin(TAU * i / 14) * 2.9, 3.4) for i in range(14)], [list(range(14))], [(9, 9, 11)])
    for s in (-1, 1): p.stick((s * 4.3, 0, 0), (s * 4.4, .1, 11.4), .4, col=WOOD_D, cap=WOOD_L, sides=6)
    p.stick((-5.2, 0, 11.4), (5.2, 0, 11.5), .34, col=WOOD_D, cap=WOOD_L); p.stick((-4.6, 0, 8.2), (5.4, 0, 8.2), .26, col=WOOD); p.rope([V(0, 0, 8.2), V(.1, 0, 5.4), V(.5, .1, 4.2)], .09)
    for s in (-1, 1):
        for i in range(8):
            if (s, i) in ((1, 2), (1, 3), (1, 4), (-1, 5), (1, 6)): continue
            x = lerp(-5.0, 5.0, i / 7); plank(p, (x, 0, 11.9), (x + p.R.uniform(-.2, .2), s * p.R.uniform(3.2, 4.2), 9.2 + p.R.uniform(-.3, .3)), 1.3, .24, mix(WOOD, WOOD_D, p.R.random()))
    plank(p, (1.6, 1.0, 11.6), (2.8, 5.2, .3), 1.2, .24, WOOD_D); p.lathe([(.7, 0), (.85, 1.5), (.95, 1.5), (.78, 0)], at(5.6, -2.4, .2) @ rx(12), n=9, col=WOOD_D, mat="Wood"); p.scatter(7, 4.6, 7, (.4, 1.1)); p.chunk((2.3, 1.5, 1.35), at(-4.8, -3.0, .5) @ rz(30) @ rx(20), cuts=3, bevel=.1, rough=0)
    moss_on(p, ["Rock"], (-4.6, -4.6, 4.6, 4.6), 2.4, n=20, off=.08, wob=1.6, scale=.6, nz=.6)
@prop(184)
def CandleStand(p):  # 72 꺼진 촛대
    c = mix(IRON, RUST, .55); p.tube([V(0, 0, .8), V(0, 0, 7.4)], [.17, .13], sides=7, col=c, mat="Iron"); [p.lathe([(.14, z - .2), (.32, z), (.14, z + .2)], n=8, col=c, mat="Iron") for z in (2.4, 5.2)]
    for i in range(4): a = TAU * i / 4 + .4; d = V(math.cos(a), math.sin(a), 0); p.tube([V(0, 0, 1.2), d * .9 + V(0, 0, 1.0), d * 1.7 + V(0, 0, 0)], [.14, .13, .1], sides=5, col=c, mat="Iron")
    for n, r, z in ((6, 1.75, 7.1), (3, .85, 8.6)):
        for i in range(n): a = TAU * i / n + z; d = V(math.cos(a), math.sin(a), 0); p.tube([V(0, 0, z - .9), d * r * .6 + V(0, 0, z - .8), d * r + V(0, 0, z)], [.09, .08, .07], sides=4, col=c, mat="Iron"); p.lathe([(0.001, z), (.32, z), (.38, z + .12), (0.001, z + .1)], at(d.x * r, d.y * r, 0), n=8, col=c, mat="Iron"); h = p.R.uniform(.5, 1.3); p.tube([d * r + V(0, 0, z + .1), d * r + V(0, 0, z + .1 + h)], [.2, .17], sides=7, col=(206, 192, 158), mat="Wax", smooth=True); p.tube([d * r + V(0, 0, z + h), d * r + V(.03, 0, z + h + .3)], .03, sides=3, col=DARK, mat="Dark")
        p.tube([V(math.cos(a) * r, math.sin(a) * r, z - .12) for a in [TAU * k / 14 for k in range(15)]], .06, sides=4, col=c, mat="Iron", caps=False)


# ════════ 사막 ════════
@prop(191)
def StandA(p):  # 73 선바위
    p.chunk((8.6, 7.2, 27), at(0, 0, 12.6) @ ry(1.5), cuts=11, depth=(.03, .12), bevel=.05, taper=.74, rough=.8); p.chunk((6, 5, 10), at(-3.4, -1.4, 4.4) @ rz(20), cuts=10, bevel=.06, taper=.74, rough=.6, col=tint(ROCK, .92)); p.scatter(6, 5, 7.6, (.5, 1.4))
@prop(192)
def StandB(p):  # 73 의 넓적한 것(둘레돌)
    p.chunk((11, 5.6, 23), at(0, 0, 10.6) @ ry(-2), cuts=9, depth=(.03, .12), bevel=.06, front=True, rough=.9, outline=((-5.2, 0), (-5.6, 7), (-5.0, 15), (-3.2, 20.6), (-.4, 23), (2.8, 21.8), (4.8, 17), (5.4, 8), (5.0, 0))); p.scatter(6, 5, 7.5, (.5, 1.3))
@prop(193)
def LayerHill(p):  # 74 층진 바위산
    RT[0] = 420
    for i, (x, y, z, w, d, h, a) in enumerate(((0, 0, 2.2, 46, 34, 6.4, 0), (2.4, 1.6, 7.2, 37, 27, 6.0, 8), (4.0, 2.4, 12.2, 28, 21, 5.8, -6), (6.0, 3.0, 17.0, 20, 15, 5.6, 14), (7.6, 3.4, 21.6, 12.4, 10, 5.4, -10))): p.chunk((w, d, h), at(x, y, z) @ rz(a), cuts=13, depth=(.04, .15), bevel=.07, base=i == 0, rough=1.0, col=tint(ROCK, p.R.uniform(.88, 1.08)))
    for x, y, w, h, a in ((-15, -11, 9, 8, 20), (13, -12.5, 8, 6.5, -14), (-20, 5, 8, 7, 40)): p.chunk((w, w * .8, h), at(x, y, h * .4) @ rz(a), cuts=12, bevel=.05, rough=.8)
    moss_on(p, ["Rock"], (-24, -18, 24, 18), 3.0, n=40, off=.35, wob=2.4, scale=.18, nz=.72, col=EARTH, col2=tint(EARTH, .9), mat="Earth"); RT[0] = None; p.scatter(10, 21, 27, (.7, 2.2))
@prop(194)
def MushRock(p):  # 75 버섯 바위
    p.chunk((9, 8.4, 5), at(0, 0, 1.6), cuts=11, depth=(.05, .18), bevel=.06, taper=.42, rough=.7); p.chunk((4.6, 4.2, 5.4), at(.2, 0, 5.4), cuts=7, bevel=.06, rough=.5, base=False); p.chunk((15, 13.4, 13), at(0, 0, 13.6) @ rz(12) @ ry(4), cuts=18, depth=(.06, .2), bevel=.04, base=False, rough=.9); mound(p, 8, 1.0, n=16, rings=3); p.scatter(7, 6, 10, (.4, 1.2))
@prop(195)
def WindArch(p):  # 76 바람에 뚫린 바위(안쪽 폭 12)
    for i, (x, z, w, d, h, a) in enumerate(((-11, 3.4, 11, 10, 7.6, 4), (-10, 9.2, 9.6, 9, 6.2, -8), (-7.2, 14.4, 10, 8.4, 5.4, 6), (-1.6, 17.8, 12, 8, 5, -3), (5.6, 16.6, 10.6, 8.6, 5.4, 7), (9.4, 11.6, 9, 9, 6.4, -6), (11, 5, 10.4, 10, 10, 9))): p.chunk((w, d, h), at(x, p.R.uniform(-.5, .5), z) @ rz(a) @ ry(p.R.uniform(-6, 6)), cuts=9, depth=(.04, .15), bevel=.06, base=i in (0, 6), rough=.8, col=tint(ROCK, p.R.uniform(.88, 1.08)))
    moss_on(p, ["Rock"], (-15, -5, 15, 5), 12, n=24, off=.25, wob=2, scale=.3, nz=.75, col=EARTH, col2=tint(EARTH, .9), mat="Earth"); p.scatter(9, 10, 16, (.5, 1.6)); mound(p, 8, .9, .7, n=16, rings=3)
@prop(196)
def SandRocks(p):  # 77 잔바위
    p.chunk((5.4, 4.8, 5.6), at(-1.2, .8, 2.2), cuts=12, bevel=.06); [p.stone(r, at(x, y, r * .5), flat=.72) for x, y, r in ((2.8, .6, 1.5), (4.6, -1.0, 1.1), (1.0, -2.2, 1.0), (-4.4, -.6, 1.3), (-3.0, -2.6, .8), (5.8, 1.6, .8), (.8, 3.2, 1.0), (-5.6, 1.8, .7), (3.0, -3.0, .6))]; mound(p, 7.4, .5, .8, n=16, rings=3); p.scatter(10, 3, 7, (.15, .4))


def sandskirt(p, r, h, x=0, y=0, sq=.85): mound(p, r, h, sq, at(x, y, 0), n=18, rings=4)
@prop(197)
def BuriedColumn(p):  # 79 묻힌 기둥
    drums(p, 13, 2.5, at(-.6, 0, -1.4) @ ry(7), 3, broken=True); sandskirt(p, 7.4, 2.4); drums(p, 3.4, 2.3, at(6.6, -3.2, .6) @ rz(40) @ ry(82), 1, broken=False); p.scatter(4, 5, 8, (.4, 1.0))
@prop(198)
def TallColumn(p):  # 13번 자리 그림 속 높은 기둥
    p.chunk((6.4, 6.4, 1.8), at(0, 0, .4), cuts=3, bevel=.12, rough=0, col=ROCK_L); p.lathe([(2.9, 1.2), (2.9, 1.9), (2.4, 2.4)], n=14, col=ROCK_L); drums(p, 23, 2.0, at(0, 0, 2.2), 6, cap=False, broken=False, taper=.86); p.lathe([(1.7, 25.1), (2.5, 26.4), (2.9, 27.0), (2.9, 27.8), (0.001, 27.9)], n=14, col=ROCK_L); p.chunk((6.2, 6.2, 1.3), at(0, 0, 28.4), cuts=3, bevel=.12, rough=0, base=False, col=ROCK_L); sandskirt(p, 6.6, 1.4)
@prop(199)
def BuriedDoor(p):  # 80 묻힌 문틀(안쪽 폭 8)
    for s in (-1, 1): p.chunk((3.8, 4.4, 15), at(s * 5.9, 0, 6.4) @ ry(s * .8), cuts=5, depth=(.02, .07), bevel=.09, rough=.5, col=tint(ROCK, p.R.uniform(.92, 1.06)))
    p.chunk((18, 5.4, 3.8), at(0, 0, 15.6) @ ry(1.6), cuts=6, depth=(.02, .08), bevel=.1, base=False, rough=.5, col=ROCK_L); p.raw("Dark", [V(-4.4, .9, -.2), V(4.4, .9, -.2), V(4.4, .9, 14), V(-4.4, .9, 14)], [[0, 1, 2, 3]], [(12, 9, 8)]); p.chunk((9.4, 1.4, 14), at(0, 2.0, 6.6), cuts=2, bevel=.05, rough=0, col=tint(ROCK, .4))
    sandskirt(p, 5.6, 2.2, 7.4, -2.0); sandskirt(p, 5.0, 1.7, -7.6, -2.2); moss_on(p, ["Rock"], (-9, -2.6, 9, 2.6), 16.4, n=20, off=.2, wob=.6, scale=.4, nz=.7, col=EARTH, col2=tint(EARTH, .9), mat="Earth"); p.scatter(5, 7, 10, (.4, 1.1))
@prop(200)
def BuriedWall(p):  # 82 묻힌 돌벽
    blockwall(p, -11, 11, lambda x: 10.4 - max(0, x + 3) * .62 + 1.2 * math.sin(x * 1.1) + (3 if x > 8.4 else 0), bw=4.4, bh=2.9, th=3.0, z0=-.8); sandskirt(p, 10.5, 2.3, 2, -2.4, .5); sandskirt(p, 6, 1.6, -8, 2.0, .6); p.scatter(6, 7, 12, (.4, 1.2))
@prop(201)
def BuriedStair(p):  # 83 묻힌 계단
    for i in range(7): p.chunk((8.8, 2.4, 1.3), at(p.R.uniform(-.1, .1), -5 + i * 1.9, .3 + i * 1.15) @ rz(p.R.uniform(-1.5, 1.5)) @ ry(p.R.uniform(-1.5, 1.5)), cuts=3, depth=(.02, .08), bevel=.12, rough=0, base=False, col=tint(ROCK, p.R.uniform(.9, 1.1)))
    for s in (-1, 1): p.chunk((1.8, 16.4, 2.4), at(s * 5.2, .8, 4.4) @ rx(31.5), cuts=4, depth=(.02, .06), bevel=.1, rough=.4, base=False, col=ROCK_L); p.chunk((2.0, 6.6, 8.4), at(s * 5.2, 6.6, 3.6), cuts=4, bevel=.08, rough=.4)
    p.chunk((8.6, 3.2, 8.4), at(0, 8.2, 3.4), cuts=4, bevel=.06, rough=.4); sandskirt(p, 8.6, 1.8, 0, -6.2, .55); sandskirt(p, 7, 2.4, 7, 5, .9); sandskirt(p, 7, 2.2, -7, 5.4, .9)
@prop(202)
def SquarePillar(p):  # 84 부러진 네모 기둥
    p.chunk((4.8, 4.6, 7), at(-3.8, 0, 2.8), cuts=5, bevel=.08, rough=.5); p.chunk((4.6, 4.4, 7.4), at(-4.2, .1, 9.6) @ ry(-6) @ rz(5), cuts=6, bevel=.08, rough=.5, base=False, col=tint(ROCK, .94)); p.chunk((6.4, 6, 1.6), at(-4.7, .1, 13.8) @ ry(-6), cuts=4, bevel=.12, rough=0, base=False, col=ROCK_L)
    p.chunk((4.4, 4.2, 10.5), at(4.8, .4, 4.2) @ ry(13) @ rz(-8), cuts=8, depth=(.04, .2), bevel=.08, rough=.5, col=tint(ROCK, 1.04)); sandskirt(p, 8.6, 1.9); p.scatter(5, 6, 9, (.4, 1.1))


@prop(203)
def Torch(p):  # 85 횃불: 불 자리 (0, 0, 9.3)
    p.tube([V(-.5, 0, -.4), V(-.25, .05, 3), V(-.1, 0, 6), V(0, 0, 8.2)], [.3, .28, .3, .42], sides=7, col=WOOD_D, rough=.12); [p.stick((math.cos(a) * .3, math.sin(a) * .3, 7.4), (math.cos(a) * .55, math.sin(a) * .55, 9.4 + p.R.uniform(-.3, .3)), .13, col=(52, 40, 34), segs=2) for a in (.3, 1.6, 2.9, 4.2, 5.4)]; p.wrap((-.03, 0, 7.2), .42, .08, 4); p.ball((0, 0, 8.7), .42, col=(44, 34, 30), mat="Wood", squash=(1, 1, 1.3), noisy=.3); mound(p, 2.2, .7, n=12, rings=3); p.scatter(4, 1, 2.2, (.15, .35))
@prop(204)
def FireBasket(p):  # 86 쇠 화로: 불 자리 (0, 0, 5.6)
    c = mix(IRON, RUST, .5)
    for z, r in ((3.0, 1.75), (4.2, 2.05), (5.4, 2.3)): p.tube([V(math.cos(a) * r, math.sin(a) * r, z) for a in [TAU * k / 18 for k in range(19)]], .17, sides=5, col=c, mat="Iron", caps=False)
    for i in range(3): a = TAU * i / 3 + .5; d = V(math.cos(a), math.sin(a), 0); p.tube([d * 3.1 + V(0, 0, 0), d * 2.3 + V(0, 0, .5), d * 1.75 + V(0, 0, 2.4), d * 2.15 + V(0, 0, 4.6), d * 2.5 + V(0, 0, 6.2), d * 3.1 + V(0, 0, 6.9), d * 3.4 + V(0, 0, 6.4), d * 3.1 + V(0, 0, 6.1)], [.24, .22, .2, .2, .18, .15, .12, .1], sides=6, col=c, mat="Iron")
    for i in range(12): a = TAU * i / 12; p.tube([V(math.cos(a) * 1.2, math.sin(a) * 1.2, 2.7), V(math.cos(a) * 1.8, math.sin(a) * 1.8, 3.1), V(math.cos(a) * 2.25, math.sin(a) * 2.25, 5.3)], .09, sides=4, col=c, mat="Iron", caps=False)
    p.lathe([(0.001, 2.6), (1.3, 2.7), (1.7, 3.0), (0.001, 3.1)], n=12, col=(40, 34, 32), mat="Dark")
    for i in range(7): a = i * 2.4; d = V(math.cos(a), math.sin(a), 0); p.stick(d * 1.5 + V(0, 0, 3.4), d * -1.0 + V(0, 0, 5.3 + p.R.uniform(-.3, .4)), .28, col=(58, 44, 36), cap=(196, 92, 40), sides=6, segs=2)
@prop(205)
def PostTorch(p):  # 87 돌기둥 횃불: 불 자리 (0, 0, 13.4)
    p.chunk((3.8, 3.6, 5.4), at(0, 0, 2.2), cuts=5, bevel=.09, rough=.5); p.chunk((3.4, 3.2, 5.4), at(.1, 0, 7.2) @ rz(5) @ ry(2), cuts=6, bevel=.09, rough=.5, base=False, col=tint(ROCK, .92)); c = mix(IRON, RUST, .5); p.tube([V(math.cos(a) * 1.5, math.sin(a) * 1.5, 11.2) for a in [TAU * k / 14 for k in range(15)]], .16, sides=5, col=c, mat="Iron", caps=False)
    for i in range(3): a = TAU * i / 3; p.tube([V(math.cos(a) * 1.4, math.sin(a) * 1.4, 9.6), V(math.cos(a) * 1.5, math.sin(a) * 1.5, 11.2)], .12, sides=4, col=c, mat="Iron")
    p.tube([V(0, 0, 9.6), V(0, .1, 12.4)], [.42, .55], sides=7, col=WOOD_D, rough=.14); [p.stick((math.cos(a) * .3, math.sin(a) * .3, 11.8), (math.cos(a) * .6, math.sin(a) * .6, 13.5), .13, col=(52, 40, 34), segs=2) for a in (.3, 1.6, 2.9, 4.2, 5.4)]; p.scatter(14, 2.2, 4.4, (.3, .9)); mound(p, 4.6, .6, n=14, rings=3)
@prop(206)
def DugStones(p):  # 90 캐던 돌과 곡괭이
    for i, (n, r0, z) in enumerate(((10, 3.0, .7), (8, 2.0, 1.8), (5, 1.1, 2.9), (2, .4, 3.8))): [p.chunk((2.0, 1.8, 1.5), at(math.cos(TAU * k / n + i) * r0 + .6, math.sin(TAU * k / n + i) * r0 + .6, z) @ rz(p.R.uniform(0, 180)) @ rx(p.R.uniform(-14, 14)), cuts=8, depth=(.05, .2), bevel=.12, rough=0, col=tint(ROCK, p.R.uniform(.82, 1.14))) for k in range(n)]
    A, B = V(-4.6, -3.4, .2), V(-.6, -.6, 5.6); p.tube([A.lerp(B, k / 4) for k in range(5)], [.27, .24, .23, .24, .28], sides=7, col=WOOD, cap=WOOD_L); d = (B - A).normalized(); s = d.cross(V(.3, -1, 0)).normalized(); p.tube([B + s * 2.7 - d * .9, B + s * 1.5 - d * .15, B - d * .1, B - s * 1.5 - d * .15, B - s * 2.7 - d * .9], [.05, .24, .36, .24, .05], sides=5, col=mix(IRON, RUST, .55), mat="Iron")
    M = at(5.4, -1.6, 0) @ rz(10) @ rx(8); p.lathe([(1.2, .1), (1.5, 1.2), (1.75, 2.6), (1.9, 3.4), (1.7, 3.4), (1.5, 2.4), (1.2, .5), (0.001, .4)], M, n=14, col=ROPE, mat="Rope"); [p.tube([M @ V(math.cos(a) * r, math.sin(a) * r, z) for a in [TAU * k / 14 for k in range(15)]], .11, sides=4, col=tint(ROPE, .72), mat="Rope", caps=False) for r, z in ((1.3, .5), (1.56, 1.3), (1.72, 2.2), (1.88, 3.1), (1.9, 3.45))]; p.scatter(8, 4, 7, (.3, .8))
@prop(207)
def WormHole(p):  # 91 샌드웜 구멍 둘레
    n = 26; vs, fs, cs = [], [], []
    for k, z in ((.50, -2.6), (.66, -.9), (.80, .55), (.92, 1.25), (1.06, 1.05), (1.28, .35), (1.55, -.15)): vs += [V(math.cos(TAU * i / n) * 8 * k * (1 + .05 * math.sin(i * 1.7)), math.sin(TAU * i / n) * 8 * k * (1 + .05 * math.cos(i * 2.3)), z + p.R.uniform(-.12, .12)) for i in range(n)]
    for r in range(6):
        for i in range(n): j = (i + 1) % n; fs.append([r * n + i, (r + 1) * n + i, (r + 1) * n + j, r * n + j]); cs.append(tint(EARTH, p.R.uniform(.9, 1.06) * (.62 if r == 0 else .84 if r == 1 else 1)))
    p.raw("Earth", vs, fs, cs, True); p.raw("Dark", [V(math.cos(TAU * i / n) * 4.4, math.sin(TAU * i / n) * 4.4, .12) for i in range(n)], [list(range(n))], [(14, 10, 8)]); p.scatter(9, 8, 12, (.4, 1.3)); [plank(p, V(math.cos(a) * 9, math.sin(a) * 9, .9), V(math.cos(a + .3) * 11, math.sin(a + .3) * 11, .4), .8, .22, WOOD_D) for a in (1.0, 3.4, 5.2)]
@prop(208)
def WormRibs(p):  # 93 샌드웜 뼈
    mound(p, 10, 2.0, .7, n=18, rings=4)
    for i in range(6):
        x = lerp(-8, 8, i / 5); h = (8, 12, 15, 14, 11, 7)[i]
        for s in (-1, 1):
            if (i, s) == (2, 1): continue
            k = 1 if (i, s) != (4, -1) else .55; A, B, C = V(x, s * 4, -.8), V(x + .5, s * 6.8, h * .74), V(x + 1.6, s * 1.7, h * 1.05); pts = [A * (1 - u) ** 2 + B * 2 * u * (1 - u) + C * u * u for u in [k * j / 7 for j in range(8)]]; p.tube(pts, [.85, .82, .76, .68, .58, .44, .28, .05], sides=7, col=tint(BONE, p.R.uniform(.78, .98)), mat="Bone", smooth=True, rough=.05)
    p.scatter(8, 5, 11, (.4, 1.3))


# ════════ 비석(97~102): 1층 비석과 같은 판에 구역마다 옷만 ════════
def slab(p, col=ROCK, lean=0):
    p.chunk((6.4, 2.1, 10.6), at(0, 0, 4.9) @ ry(1.2 + lean), cuts=3, depth=(.02, .05), bevel=.13, front=True, rough=.75, outline=((-3.0, 0), (-3.2, 3.2), (-3.0, 6.4), (-2.65, 8.8), (-1.7, 10.1), (.1, 10.6), (1.6, 10.0), (2.5, 8.3), (2.95, 5.6), (3.2, 2.6), (3.1, 0)), col=col)
def slabcracks(p):
    for y, d in ((-60, 1), (60, -1)):
        for pts, w in (([(-.5, 10), (-.2, 8.6), (-.9, 7.3), (-.1, 6.0), (-.55, 4.6), (.35, 3.2), (.05, 1.6), (.5, .2)], [.1, .2, .26, .32, .3, .26, .2, .12]), ([(-.1, 6.0), (.9, 6.5), (1.5, 7.6), (2.3, 8.0)], [.24, .2, .13, .04]), ([(-.55, 4.6), (-1.5, 4.1), (-1.9, 3.0), (-2.7, 2.6)], [.22, .18, .12, .04]), ([(.35, 3.2), (1.3, 2.7), (1.7, 1.7)], [.2, .14, .04]), ([(-.9, 7.3), (-1.7, 7.8)], [.16, .04])): p.decal([(q[0] * d, q[1]) for q in pts], w, dirn=V(0, d, 0), src=(0, y, 0), col=(168, 214, 255), mat="Glow")
def ivy(p, starts, mats=("Rock",), n=9):  # 돌을 타고 오르는 덩굴
    T = p.tree(list(mats))
    for (x, z), (dx, dz), L in starts:
        q = []; a = math.atan2(dz, dx)
        for k in range(int(L / .55)):
            h = T.ray_cast(V(x, -40, z), V(0, 1, 0))
            if h[0]: q.append((h[0], h[1]))
            a += p.R.uniform(-.38, .38); x += math.cos(a) * .55; z += math.sin(a) * .55
            if z < .1: break
        if len(q) < 3: continue
        p.tube([c + nn * .06 for c, nn in q], [lerp(.13, .04, k / len(q)) for k in range(len(q))], sides=4, col=(84, 72, 52), mat="Wood", caps=False)
        for c, nn in q:
            for _ in range(3 if p.R.random() < .6 else 4): t = p.R.uniform(0, TAU); d = V(math.cos(t), -.22, math.sin(t) - .45); leaf(p, c + nn * p.R.uniform(.08, .26) + V(p.R.uniform(-.42, .42), 0, p.R.uniform(-.42, .42)), d, nn, p.R.uniform(.42, .74), p.R.uniform(.34, .58), tint(mix(LEAF_D, (86, 104, 62), p.R.random()), p.R.uniform(.8, 1.15)), curl=.4)
@prop(211)
def SteleIvy(p):  # 97 숲: 덩굴
    slab(p); slabcracks(p); [p.stone(r, at(x, y, r * .35), flat=.7) for x, y, r in ((-3.1, -.7, 1.1), (3.0, .5, 1.25), (1.7, -1.4, .7), (-1.4, 1.3, .8))]; ivy(p, (((-2.9, .3), (.1, 1), 10.5), ((-2.4, .2), (.35, 1), 6.5), ((2.9, .2), (-.05, 1), 6.5), ((-1.9, 9.6), (.7, .5), 3.0), ((-2.7, 3.0), (.5, 1), 5), ((2.4, .2), (-.5, .7), 3), ((-.8, .2), (.3, .9), 2.6)))
@prop(212)
def SteleClaw(p):  # 98 소굴: 발톱 자국
    slab(p); slabcracks(p); [p.stone(r, at(x, y, r * .35), flat=.7) for x, y, r in ((-3.1, -.7, 1.2), (3.0, .5, 1.3), (1.7, -1.5, .8), (-1.6, 1.4, .9), (3.9, -1.0, .6))]
    for i in range(3): x = -.9 + i * 1.15; pts = [(x + 1.5, 7.6 - i * .25), (x + .6, 5.8), (x - .3, 4.0), (x - .9, 2.8)]; p.decal(pts, [.06, .5, .42, .05], col=ROCK_L, mat="Rock", off=.05); p.decal(pts, [.03, .3, .24, .03], col=tint(ROCK_D, .35), mat="Dark", off=.09)
@prop(213)
def SteleMud(p):  # 99 망자: 검은 흙에 기울어 잠김
    slab(p, lean=-9); slabcracks(p); mound(p, 5.6, 1.7, .72, n=18, rings=4); p.scatter(8, 4, 6.4, (.3, .8), col=DIRT)
@prop(214)
def SteleSand(p):  # 100 사막: 모래에 닳음
    slab(p); slabcracks(p); mound(p, 6.4, 1.9, .7, at(.8, -.6, 0), n=18, rings=5); p.scatter(4, 4, 6, (.3, .7))
@prop(215)
def SteleDead(p):  # 102 굳어 버린 것
    p.chunk((7.4, 5.6, 8.8), at(0, 0, 3.6), cuts=15, depth=(.06, .2), bevel=.05, taper=.8, rough=1.0); p.chunk((4.4, 4, 4), at(-3.2, -1.2, 1.4) @ rz(20), cuts=11, bevel=.06); p.scatter(8, 4, 6.4, (.4, 1.1))


def puddle(p, sq, h):  # 젖은 진흙 위에 얇게 고인 물: 젖은 테두리(Stain) + 검은 물(Water). h = 테두리 굴곡(배수, 크기, 어긋남)
    n = 44; R0 = lambda a: 7 * (1 + sum(k * math.sin(a * m + o) for m, k, o in h)); q = [TAU * i / n for i in range(n)]
    p.raw("Stain", [V(math.cos(a) * (R0(a) + .55 + .3 * math.sin(a * 9)), math.sin(a) * (R0(a) + .55 + .3 * math.sin(a * 9)) * sq, .02) for a in q], [list(range(n))], [(255, 255, 255)]); p.raw("Water", [V(math.cos(a) * R0(a), math.sin(a) * R0(a) * sq, .06) for a in q], [list(range(n))], [(24, 22, 24)])
@prop(216)
def PuddleA(p): puddle(p, .62, ((2, .20, .4), (3, .14, 2.1), (5, .07, 1.0)))
@prop(217)
def PuddleB(p): puddle(p, .82, ((2, .12, 1.7), (3, .22, .3), (4, .10, 2.9), (7, .04, .5)))
@prop(218)
def PuddleC(p): puddle(p, .42, ((1, .16, .8), (2, .10, 2.6), (3, .16, 1.2), (6, .06, .2)))


main()
