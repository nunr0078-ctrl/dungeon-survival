# 3층 순례자의 길 소품을 블렌더로 직접 만드는 도구(시안 assets/floor3/3층_시안_*.jpg 의 번호). 재료 함수는 cave_props.py 의 Prop + floor2_props.py 앞부분(나무껍질·가지·돌벽·흙더미)을 그대로 씀
#   python3 tools/floor3_props.py <출력 폴더|-> [모아보기.png|-] [이름,이름,…]      → floor3_props.fbx · floor3_props.json
# 돌은 밝은 바탕색 하나로 만들고 게임에서 지역마다 물들임(검보라 첨탑 · 강철빛 언덕 · 빛바랜 신전 · 흙빛 비탈). 1·2층에 이미 있는 것(통나무 · 그루터기 · 절벽 · 마른 풀 · 손수레 …)은 새로 안 만들고 돌려씀
# 재질 「Glow」 = 스스로 빛나는 곳(나무껍질 틈 · 등불) · 「Canopy」 = 잎 덩이 · 「Plast」 = 회벽
import sys, os, math
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "paint")); import paintbake
_here = os.path.dirname(os.path.abspath(__file__)); _s2 = open(os.path.join(_here, "floor2_props.py"), encoding="utf-8").read()
exec(compile(_s2[:_s2.index("# ════════ 숲 ════════")].replace("floor2_props", "floor3_props").replace("Floor2Props", "Floor3Props").replace('"kit", "exec"))', '"kit", "exec"))', 1).replace('exec(compile(_src[:_src.index("# ════ 비석·벽·바닥 뼈대 ════")]', 'exec(compile(_src[:_src.index("# ════ 비석·벽·바닥 뼈대 ════")].replace("(\\"Glow\\", \\"Chalk\\", \\"Leaf\\")", "(\\"Glow\\", \\"Chalk\\", \\"Leaf\\", \\"Petal\\", \\"Pane\\", \\"Wax\\")")').replace('.replace("cave_props", "floor3_props")', '.replace("cols=8", "cols=int(os.environ.get(\\"COLS\\", 8))").replace("300 * cols, 300 * rows", "int(os.environ.get(\\"RES\\", 300)) * cols, int(os.environ.get(\\"RES\\", 300)) * rows").replace("cave_props", "floor3_props")'), "kit3", "exec"))
MATS.update(Plast=.95, Petal=1, Shine=.3)
WB, WB_D, WB_L = (108, 94, 92), (62, 52, 57), (142, 126, 120); VIO = (212, 178, 255); PALE = (206, 200, 188)


_lathe = Prop.lathe
def lathe_(s, prof, m=Matrix(), n=14, col=ROCK, mat="Rock", smooth=False, rough=0.0, cols=None):  # 옆모습을 어느 쪽부터 적어도 겉이 밖을 보게(거꾸로면 게임에서 안 보임)
    A = sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(prof, prof[1:])) + prof[-1][0] * prof[-1][1] - prof[0][0] * prof[0][1]
    if A < -1e-6 or (abs(A) <= 1e-6 and prof[-1][0] > prof[0][0]): prof = prof[::-1]; cols = (list(cols)[:len(prof) - 1][::-1] if cols else None)
    _lathe(s, prof, m, n, col, mat, smooth, rough, cols)
Prop.lathe = lathe_


def resample(pts, rad, step):  # 꺾은선을 부드럽게(캣멀롬) 다시 나눔
    P = [Vector(q) for q in pts]; Q = [P[0] * 2 - P[1]] + P + [P[-1] * 2 - P[-2]]; out, rr = [], []
    for i in range(len(P) - 1):
        a, b, c, d = Q[i], Q[i + 1], Q[i + 2], Q[i + 3]; k = max(1, round((c - b).length / step))
        for s in range(k): t = s / k; out.append(.5 * ((2 * b) + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3)); rr.append(lerp(rad[i], rad[i + 1], t))
    return out + [P[-1]], rr + [rad[-1]]


def frames(P, up=V(.13, .31, .94)):  # 길을 따라 비틀리지 않는 축 두 개
    out, a0, n = [], None, len(P)
    for i in range(n):
        t = (P[min(i + 1, n - 1)] - P[max(i - 1, 0)]).normalized(); a = (a0 - t * a0.dot(t)) if a0 else t.cross(up)
        if a.length < .05: a = t.cross(V(1, 0, 0))
        a.normalize(); a0 = a; out.append((a, t.cross(a)))
    return out


def gnarl(p, pts, rad, sides=12, col=WB, twist=.2, knot=.13, slits=(), lobes=.3, step=1.35, core=.7, caps=False):  # 비틀린 줄기. slits = (둘레 칸, 시작 마디, 길이, 벌어짐): 껍질이 갈라져 속의 빛이 보이는 틈
    P, R_ = resample(pts, rad, step); n = len(P); A = frames(P); o = p.R.uniform(0, 99); ang = [[0] * sides for _ in range(n)]; rr = [[0] * sides for _ in range(n)]
    for i in range(n):
        for j in range(sides):
            w = TAU * j / sides + twist * i; k = 1 + knot * (1 if j % 2 else -1) * (.55 + .45 * p.R.random()) + .13 * noise.noise(V(math.cos(w) * 1.3 + o, math.sin(w) * 1.3, i * .45))
            if lobes and i < 3: k *= 1 + lobes * (1 - i / 3) * max(0, math.cos(w * 2.5 + o)) ** 2
            ang[i][j], rr[i][j] = w, R_[i] * k
    hole = {}
    for j0, i0, L, open_ in slits:
        for i in range(i0, min(n - 1, i0 + L) + 1):
            u = (i - i0) / L; f = 1 - open_ * math.sin(math.pi * min(1, max(0, u))) ** .7; j1 = (j0 + 1) % sides; a, b = ang[i][j0], ang[i][j0] + TAU / sides; m = (a + b) / 2 + p.R.uniform(-.09, .09); ang[i][j0], ang[i][j1] = lerp(a, m, f), lerp(b, m, f)
            q = 1.05 + .05 * math.sin(math.pi * u); rr[i][j0] *= q; rr[i][j1] *= q
            if i < min(n - 1, i0 + L): hole[i, j0] = open_
    X = lambda i, j, k=1.0: P[i] + (A[i][0] * math.cos(ang[i][j]) + A[i][1] * math.sin(ang[i][j])) * rr[i][j] * k
    vs = [X(i, j) for i in range(n) for j in range(sides)]; fs, cs = [], []
    for i in range(n - 1):
        for j in range(sides):
            k = (j + 1) % sides
            if (i, j) in hole:
                q = [X(i, j), X(i, k), X(i + 1, k), X(i + 1, j)]; ins = [P[i].lerp(q[0], core), P[i].lerp(q[1], core), P[i + 1].lerp(q[2], core), P[i + 1].lerp(q[3], core)]; lip = mix(tint(col, .6), VIO, .30)
                p.raw("Wood", [q[0], q[3], ins[3], ins[0]], [[0, 1, 2, 3], [3, 2, 1, 0]], [lip] * 2); p.raw("Wood", [q[1], ins[1], ins[2], q[2]], [[0, 1, 2, 3], [3, 2, 1, 0]], [lip] * 2)
                g = [P[i].lerp(q[0], core * 1.02) + (q[0] - q[1]) * .5, P[i].lerp(q[1], core * 1.02) + (q[1] - q[0]) * .5, P[i + 1].lerp(q[2], core * 1.02) + (q[2] - q[3]) * .5, P[i + 1].lerp(q[3], core * 1.02) + (q[3] - q[2]) * .5]; p.raw("Glow", g, [[0, 1, 2, 3]], [VIO]); continue
            fs.append([i * sides + j, i * sides + k, (i + 1) * sides + k, (i + 1) * sides + j]); cs.append(tint(mix(col, tint(col, .6), .6 if j % 2 else 0), p.R.uniform(.9, 1.1)))
    if caps: fs += [[(n - 1) * sides + j for j in range(sides)]]; cs += [tint(col, 1.15)]
    p.raw("Wood", vs, fs, cs, False); return P, R_


def vein(p, pts, rad, phase=0.0, turns=.4, w=.1, step=1.2, col=VIO, a=0, b=1):  # 껍질 위를 타고 흐르는 가는 빛줄기
    P, R_ = resample(pts, rad, step); A = frames(P); n = len(P); i0, i1 = int(a * (n - 1)), int(b * (n - 1)); q, r = [], []
    for i in range(i0, i1 + 1): t = i / max(1, n - 1); g = phase + turns * TAU * t + p.R.uniform(-.22, .22); q.append(P[i] + (A[i][0] * math.cos(g) + A[i][1] * math.sin(g)) * R_[i] * 1.02); r.append(w * (1 - abs(2 * (i - i0) / max(1, i1 - i0) - 1) ** 2.2) + .015)
    if len(q) > 1: p.tube(q, r, sides=4, col=col, mat="Glow", caps=False)


def thorns(p, P, R_, n, L=(.5, 1.1), col=WB_D, a=0.0, b=1.0):  # 줄기에 돋은 가시
    for _ in range(n):
        t = p.R.uniform(a, b) * (len(P) - 1); i = min(int(t), len(P) - 2); c = P[i].lerp(P[i + 1], t - i); r = lerp(R_[i], R_[i + 1], t - i); ax = (P[i + 1] - P[i]).normalized(); d = ax.cross(V(p.R.uniform(-1, 1), p.R.uniform(-1, 1), p.R.uniform(-1, 1)))
        if d.length < .1: continue
        d.normalize(); s = d.cross(ax); l = p.R.uniform(*L); w = min(.2, r * .45) * (.6 + .5 * l); q = c + d * r * .8; tip = q + d * l + ax * l * p.R.uniform(-.1, .5); p.raw("Wood", [q + s * w, q - s * w * .5 + ax * w * .9, q - s * w * .5 - ax * w * .9, tip], [[0, 1, 3], [1, 2, 3], [2, 0, 3]], [tint(col, p.R.uniform(.8, 1.15))] * 3)


def wrapvine(p, pts, rad, turns=2.4, r=.24, phase=0.0, a=0.0, b=1.0, col=(92, 82, 56), n=26, spikes=10):  # 줄기를 뱀처럼 감은 마른 덩굴
    P, R_ = resample(pts, rad, 1.0); A = frames(P); m = len(P) - 1; q = []
    for k in range(n + 1):
        t = lerp(a, b, k / n) * m; i = min(int(t), m - 1); f = t - i; c = P[i].lerp(P[i + 1], f); g = phase + turns * TAU * k / n; q.append(c + (A[i][0] * math.cos(g) + A[i][1] * math.sin(g)) * (lerp(R_[i], R_[i + 1], f) + r * .55))
    rs = [r * (1 - .6 * k / n) for k in range(n + 1)]; p.tube(q, rs, sides=5, col=col, rough=.12); thorns(p, q, rs, spikes, (.35, .7), tint(col, .7)); return q


sculpt = lambda p, *a, **k: paintbake.sculpt(p, *a, **k)


def twig(p, a, d, L, r, col=WB, curl=.8, n=4, up=.25, sides=4, kids=0):  # 끝이 뾰족하게 휘는 잔가지
    a, d = Vector(a), Vector(d).normalized(); ax = d.cross(V(p.R.uniform(-1, 1), p.R.uniform(-1, 1), p.R.uniform(-.4, 1)))
    if ax.length < .1: ax = V(1, 0, 0)
    ax.normalize(); pts, rad = [a], [r]; g = curl * p.R.uniform(.6, 1.3) * p.R.choice((-1, 1))
    for i in range(1, n + 1): d = (Matrix.Rotation(g * 1.5 / n * (1 if i > 1 else -.5), 3, ax) @ d + V(p.R.uniform(-1, 1), p.R.uniform(-1, 1), p.R.uniform(-1, 1)) * .10 + V(0, 0, up / n)).normalized(); pts.append(pts[-1] + d * L / n); rad.append(r * (1 - i / n) ** .75 + .02)
    bark(p, pts, rad, sides, tint(col, p.R.uniform(.9, 1.08)), knot=0, caps=False)
    for k in range(kids): i = 1 + k % (n - 1); e = (pts[i + 1] - pts[i]).normalized(); s = e.cross(V(p.R.uniform(-1, 1), p.R.uniform(-1, 1), p.R.uniform(-1, 1))).normalized(); twig(p, pts[i], e * .7 + s * .9 + V(0, 0, up), L * p.R.uniform(.45, .7), rad[i] * .8, col, curl, 3, up, 3)
    return pts


ss_ = lambda t: (lambda x: x * x * (3 - 2 * x))(min(1, max(0, t)))
DIR = lambda a: V(math.cos(a), math.sin(a), 0)
def strandtree(p, H=34, R=4.2, n=7, turn=.9, flare=1.9, split=(.40, .60), reach=11, rise=.95, col=WB, slit=(), core=.34, spike=.8, lean=(0, 0), twigs=3, h=.32, tris=3200, k=.5, thorn=12, kids=1):  # 땅의 뿌리에서 올라와 서로 꼬이다 가지로 벌어지는 굵은 가닥들
    S, ends = [], []; sh = lambda v: v + V(lean[0], lean[1], 0) * (max(0, v.z) / H) ** 1.4 * H; U = p.R.uniform
    for i in range(n):
        a0 = TAU * i / n + U(-.16, .16); r0 = R * U(.38, .50); zs = H * U(*split); L = R * flare * U(.75, 1.3); w = U(-.45, .45); q = [DIR(a0 - .34 + w * 1.5) * (R + L) + V(0, 0, -.55), DIR(a0 - .24 + w * .9) * (R + L * .66) + V(0, 0, r0 * .16), DIR(a0 - .12 + w * .25) * (R + L * .26) + V(0, 0, r0 * .62)]; r = [r0 * .14, r0 * .46, r0 * .80]
        for j in range(5):
            u = j / 4; z = lerp(r0 * 1.7, zs, u); a = a0 + turn * u
            for si, zc, dl in slit: a += (-dl if i == si else dl if i == (si + 1) % n else 0) * math.exp(-((z - zc) / (H * .085)) ** 2)
            th = max([math.exp(-((z - zc) / (H * .085)) ** 2) for si, zc, dl in slit if i in (si, (si + 1) % n)] + [0]); q.append(DIR(a) * R * lerp(.76, .34 + .10 * bool(slit), u ** .8) + V(0, 0, z)); r.append(r0 * lerp(1.0, .74, u) * (1 - .36 * th))
        d = DIR(a0 + turn + U(-.3, .3)); s = V(-d.y, d.x, 0) * U(-.35, .35); LL = reach * U(.7, 1.25); ri = rise * U(.6, 1.3); c = q[-1]; q += [c + d * LL * .30 + V(0, 0, LL * .30 * ri), c + d * LL * .64 + s * LL * .5 + V(0, 0, LL * .46 * ri), c + d * LL * .86 + s * LL * .9 + V(0, 0, LL * .95 * ri)]; r += [r0 * .60, r0 * .42, r0 * .19]
        P, Q = resample([sh(v) for v in q], r, 1.3); S.append((P, Q, tint(col, U(.9, 1.1)))); ends.append((P, Q))
    if spike: o = U(0, 6); q = [V(0, 0, H * .12), DIR(o) * R * .12 + V(0, 0, H * .40), DIR(o + 1) * R * .22 + V(0, 0, H * .62), DIR(o + 2) * R * .30 + V(0, 0, H * spike)]; P, Q = resample([sh(v) for v in q], [R * .40, R * .42, R * .27, R * .04], 1.4); S.append((P, Q, col)); ends.append((P, Q))
    sculpt(p, S, h=h, k=k, tris=tris, col=col)
    for P, Q in ends:
        twig(p, P[-1], P[-1] - P[-3], reach * U(.34, .5), Q[-1] * .95, col, kids=2)
        for t in range(twigs): i = int(len(P) * U(.60, .95)); i = min(i, len(P) - 2); e = (P[i + 1] - P[i]).normalized(); s = e.cross(V(U(-1, 1), U(-1, 1), U(-.3, 1))).normalized(); twig(p, P[i], e * .55 + s * .9 + V(0, 0, .25), reach * U(.26, .48), max(.16, Q[i] * .42), col, kids=kids)
        if thorn: thorns(p, P, Q, thorn // len(ends) + 1, (.5, 1.2), a=.35, b=.95)
    for si, zc, dl in slit: u = min(1, zc / (H * .45)); a = TAU * (si + .5) / n + turn * u; rr = R * lerp(.76, .44, u ** .8) * .86; M = at(*sh(DIR(a) * rr + V(0, 0, zc))) @ rz(math.degrees(a)); p.ball((0, 0, 0), R * .40, M, col=(178, 122, 255), mat="Glow", sub=2, squash=(.40, .95, 2.0))
    if slit: P, _ = resample([sh(v) for v in (V(0, 0, .6), V(0, 0, H * .16), V(0, 0, H * .30), V(0, 0, H * .44))], [1] * 4, 2); p.tube(P, [R * core * (1 - .35 * i / len(P)) for i in range(len(P))], sides=7, col=(178, 122, 255), mat="Glow")
    return S


def knot(p, c, r, col=ROPE):  # 밧줄 매듭
    c = Vector(c); a = p.R.uniform(0, 6); [p.rope([c + (Matrix.Rotation(a + k * 1.05, 3, V(.3, 1, .5).normalized()) @ V(math.cos(t) * r, math.sin(t) * r * .8, math.sin(t * 2) * r * .3)) for t in [TAU * i / 9 for i in range(10)]], r * .52, sides=5) for k in range(3)]


def stump(p, x, y, r, h, col=WB, jag=1.1, tris=800, n=6, hh=.16, L=1.5):  # 위가 들쭉날쭉 부러진 그루터기
    import numpy as np
    U = p.R.uniform; c = V(x, y, 0); S = [([c + V(0, 0, -.4), c + V(U(-.1, .1), 0, h * .45), c + V(U(-.15, .15), U(-.1, .1), h + jag)], [r * 1.15, r * .96, r * .9], col)]; o = U(0, 6)
    for i in range(n): a = o + TAU * i / n + U(-.2, .2); d = DIR(a); w = V(-d.y, d.x, 0) * U(-.4, .4) * r; l = r * L * U(.7, 1.3); S.append((*resample([c + d * (r + l) + w - V(0, 0, .4), c + d * (r + l * .5) + w * .4 + V(0, 0, .22 * r), c + d * r * .95 + V(0, 0, r * .75), c + d * r * .62 + V(0, 0, h * .62)], [r * .10, r * .32, r * .44, r * .34], .8), tint(col, U(.88, 1.1))))
    J = np.array([U(0, 1) ** 1.6 for _ in range(14)]) * jag * 1.0 + h - .1
    def mod(D, X, Y, Z): a = (np.arctan2(Y - y, X - x) / TAU) % 1 * 14; i = a.astype(int) % 14; f = a - np.floor(a); q = np.sqrt((X - x) ** 2 + (Y - y) ** 2) / r; t = J[i] * (1 - f) + J[(i + 1) % 14] * f; t = t * np.minimum(1, q * 1.5) + (h - .5) * (1 - np.minimum(1, q * 1.5)); return np.maximum(D, (Z - t) * .7)
    sculpt(p, S, h=hh, k=.3, tris=tris, col=col, mod=mod)


def prism(p, poly, z0, z1, bev=.12, col=ROCK, mat="Rock", tilt=0.0, M=Matrix()):  # 위가 살짝 깎인 판돌(poly = 위에서 본 꼭짓점들)
    n = len(poly); c = sum((V(*q, 0) for q in poly), V(0, 0, 0)) / n; tx, ty = p.R.uniform(-tilt, tilt), p.R.uniform(-tilt, tilt); Z = lambda q, z: z + (q.x - c.x) * tx + (q.y - c.y) * ty; B = [V(*q, 0) for q in poly]; I = [b + (c - b).normalized() * bev * 1.2 for b in B]
    vs = [M @ V(b.x, b.y, z0) for b in B] + [M @ V(b.x, b.y, Z(b, z1 - bev)) for b in B] + [M @ V(b.x, b.y, Z(b, z1)) for b in I] + [M @ V(c.x, c.y, Z(c, z1) + p.R.uniform(-.03, .03))]; f = []
    for i in range(n): j = (i + 1) % n; f += [[i, j, n + j, n + i], [n + i, n + j, 2 * n + j, 2 * n + i], [2 * n + i, 2 * n + j, 3 * n]]
    p.raw(mat, vs, f, [col] * len(f))


def flags(p, R, n, z0, z1, gap=.10, col=ROCK, inner=0.0, keep=None, sq=None, tilt=.02, bev=.12):  # 둥근(또는 네모 sq=(폭,깊이)) 자리를 크기가 제각각인 판돌로 메움
    U = p.R.uniform; pts = []; 
    for _ in range(4000):
        if len(pts) >= n: break
        q = V(U(-R, R), U(-R, R), 0) if not sq else V(U(-sq[0] / 2, sq[0] / 2), U(-sq[1] / 2, sq[1] / 2), 0)
        if (sq or q.length < R) and all((q - k).length > (1.15 * R / math.sqrt(n) if not sq else .72 * math.sqrt(sq[0] * sq[1] / n)) for k in pts): pts.append(q)
    for i, a in enumerate(pts):
        poly = [DIR(TAU * k / 30) * R for k in range(30)] if not sq else [V(x, y, 0) for x, y in ((-sq[0] / 2, -sq[1] / 2), (sq[0] / 2, -sq[1] / 2), (sq[0] / 2, sq[1] / 2), (-sq[0] / 2, sq[1] / 2))]
        for j, b in enumerate(pts):
            if i == j: continue
            m = (a + b) / 2; d = (b - a).normalized(); m = m - d * gap / 2; out = []
            for k in range(len(poly)):
                u, v = poly[k], poly[(k + 1) % len(poly)]; du, dv = (u - m).dot(d), (v - m).dot(d)
                if du <= 0: out.append(u)
                if (du < 0) != (dv < 0) and abs(du - dv) > 1e-9: out.append(u.lerp(v, du / (du - dv)))
            poly = out
            if len(poly) < 3: break
        if len(poly) < 3 or (keep and not keep(a)): continue
        q = [poly[0]]; [q.append(x) for x in poly[1:] if (x - q[-1]).length > .35]
        if len(q) > 3 and (q[0] - q[-1]).length < .35: q.pop()
        if len(q) >= 3: prism(p, [(v.x, v.y) for v in q], z0, z1 + U(-.07, .07), bev, tint(col, U(.88, 1.1)), tilt=tilt)


def cells(p, poly, n, gap=.12, near=.80):  # 볼록한 자리(poly)를 크기가 제각각인 칸으로 나눔(보로노이)
    U = p.R.uniform; P = [V(*q, 0) for q in poly]; x0, x1, y0, y1 = min(q.x for q in P), max(q.x for q in P), min(q.y for q in P), max(q.y for q in P); area = abs(sum(P[i].x * P[(i + 1) % len(P)].y - P[(i + 1) % len(P)].x * P[i].y for i in range(len(P)))) / 2; sg = 1 if sum(P[i].x * P[(i + 1) % len(P)].y - P[(i + 1) % len(P)].x * P[i].y for i in range(len(P))) > 0 else -1; ins = lambda q: all(((P[(i + 1) % len(P)] - P[i]).cross(q - P[i]).z) * sg > 0 for i in range(len(P))); pts, d0 = [], near * math.sqrt(area / n)
    for _ in range(n * 90):
        if len(pts) >= n: break
        q = V(U(x0, x1), U(y0, y1), 0)
        if ins(q) and all((q - k).length > d0 for k in pts): pts.append(q)
    out = []
    for i, a in enumerate(pts):
        pl = P[:] if sg > 0 else P[::-1]
        for j, b in enumerate(pts):
            if i == j or (a - b).length > d0 * 5: continue
            m = (a + b) / 2; d = (b - a).normalized(); m = m - d * gap / 2; o = []
            for k in range(len(pl)):
                u, v = pl[k], pl[(k + 1) % len(pl)]; du, dv = (u - m).dot(d), (v - m).dot(d)
                if du <= 0: o.append(u)
                if (du < 0) != (dv < 0) and abs(du - dv) > 1e-9: o.append(u.lerp(v, du / (du - dv)))
            pl = o
            if len(pl) < 3: break
        if len(pl) < 3: continue
        q = [pl[0]]; [q.append(x) for x in pl[1:] if (x - q[-1]).length > d0 * .16]
        if len(q) > 3 and (q[0] - q[-1]).length < d0 * .16: q.pop()
        if len(q) >= 3: out.append((a, q))
    return out


def cobbles(p, poly, n, M=Matrix(), rel=.42, gap=.07, col=ROCK, hole=None, wrap=None, back=True, var=.16, asp=1.4):  # 둥글둥글한 막돌 벽. poly = 벽면에서 본 (가로, 높이), 앞 = -Y. wrap(x, z, 나온 만큼) → 자리
    W = wrap or (lambda x, z, d: M @ V(x, -d, z)); fl = None
    for a, q in cells(p, [(x / asp, z) for x, z in poly], n, gap):
        a = V(a.x * asp, a.y, 0); q = [V(b.x * asp, b.y, 0) for b in q]
        if hole and hole(a.x, a.y): continue
        c = tint(col, p.R.uniform(1 - var, 1 + var)); m = len(q); r = rel * p.R.uniform(.75, 1.25); I = [b.lerp(a, min(.42, .30 / max(.3, (a - b).length) + .10)) for b in q]; e = [p.R.uniform(-.06, .06) for _ in q]; vs = [W(b.x, b.y, -.10) for b in q] + [W(b.lerp(a, .05).x, b.lerp(a, .05).y, r * .55) for b in q] + [W(b.x, b.y, r * (.95 + x)) for b, x in zip(I, e)] + [W(a.x, a.y, r * 1.1)]; f = []
        for i in range(m): j = (i + 1) % m; f += [[i, j, m + j, m + i], [m + i, m + j, 2 * m + j, 2 * m + i], [2 * m + i, 2 * m + j, 3 * m]]
        if fl is None: A, B_, C_ = (vs[f[2][k]] for k in range(3)); fl = (B_ - A).cross(C_ - A).dot(W(a.x, a.y, 1) - W(a.x, a.y, 0)) < 0
        p.raw("Rock", vs, [g[::-1] for g in f] if fl else f, [c] * len(f), True)
        if "pc" in p.__dict__: p.pc[-1]["kind"] = "cob"
    if back:
        q = [W(x, z, 0) for x, z in poly]; g = list(range(len(q))); nn = (q[1] - q[0]).cross(q[2] - q[0]).dot(W(poly[0][0], poly[0][1], 1) - W(poly[0][0], poly[0][1], 0)); p.raw("Dirt", q, [g if nn > 0 else g[::-1]], [(96, 90, 84)])


def post(p, a, b, w, d=None, col=(96, 74, 54), M=Matrix(), bow=0.0, roll=0):  # 손으로 깎은 각목(살짝 휨, 모서리 뜯김)
    a, b = Vector(a), Vector(b); d = d or w; t = (b - a).normalized(); L = (b - a).length; s_ = t.cross(V(0, 1, 0) if abs(t.y) < .8 else V(1, 0, 0)).normalized(); s_ = Matrix.Rotation(math.radians(roll), 3, t) @ s_; u = s_.cross(t); n = max(2, int(L / 2.6)); vs, fs = [], []; J = lambda: p.R.uniform(-.05, .05) * w
    for i in range(n + 1):
        c = a.lerp(b, i / n) + s_ * bow * math.sin(math.pi * i / n); e = p.R.uniform(.93, 1.05)
        for x, y in ((-.5, -.36), (-.36, -.5), (.36, -.5), (.5, -.36), (.5, .36), (.36, .5), (-.36, .5), (-.5, .36)): vs.append(M @ (c + s_ * (x * w * e + J()) + u * (y * d * e + J())))
    for i in range(n): fs += [[i * 8 + k, i * 8 + (k + 1) % 8, (i + 1) * 8 + (k + 1) % 8, (i + 1) * 8 + k] for k in range(8)]
    fs += [list(range(8))[::-1], [n * 8 + k for k in range(8)]]; c0 = M @ a.lerp(b, .5); vol = sum((vs[f[0]] - c0).dot((vs[f[k]] - c0).cross(vs[f[k + 1]] - c0)) for f in fs for k in range(1, len(f) - 1))
    if vol < 0: fs = [f[::-1] for f in fs]
    c = tint(col, p.R.uniform(.88, 1.1)); p.raw("Wood", vs, fs, [c] * len(fs))


def jar(p, x, y, z, r, h, col, M=Matrix(), neck=.5, cork=False):  # 항아리·병
    p.lathe([(0.001, z), (r * .72, z + .02), (r * .98, z + h * .26), (r, z + h * .46), (r * .72, z + h * .74), (r * neck, z + h * .82), (r * neck, z + h * .94), (r * (neck + .16), z + h), (r * neck * .7, z + h), (r * neck * .7, z + h * .9)], M @ at(x, y, 0), n=12, col=col, mat="Glaze", smooth=True); cork and p.lathe([(r * neck * .72, z + h * .95), (r * neck * .8, z + h * 1.16), (0.001, z + h * 1.18)], M @ at(x, y, 0), n=8, col=(156, 122, 84), mat="Cap")


def wedge(p, r0, r1, a0, a1, z0, z1, col=ROCK, M=Matrix(), jit=.06, bev=.14, mat="Rock"):  # 부채꼴 돌 한 장(둥근 단 · 우물 테)
    J = lambda: p.R.uniform(-jit, jit); k = max(1, round((a1 - a0) * r1 / 3)); q = [lerp(a0, a1, i / k) for i in range(k + 1)]; g = .05 / max(.4, r1 * (a1 - a0)); q[0] += (a1 - a0) * g; q[-1] -= (a1 - a0) * g
    zt = z1 + J(); out = [(r1, x) for x in q]; inn = [(r0, x) for x in q[::-1]] if r0 > .05 else [(0, 0)]; ring = out + inn; n = len(ring); c = V(sum(r * math.cos(x) for r, x in ring) / n, sum(r * math.sin(x) for r, x in ring) / n, 0)
    pt = lambda r, x, z, s=1.0: M @ (c + (V(r * math.cos(x), r * math.sin(x), 0) - c) * s + V(0, 0, z)); d = max(.01, min(.12, bev / max(1, (r1 - r0)))); vs = [pt(r, x, z0) for r, x in ring] + [pt(r, x, zt - bev) for r, x in ring] + [pt(r, x, zt, 1 - d) for r, x in ring]; t = tint(col, p.R.uniform(.88, 1.1)); fs, cs = [], []
    for i in range(n): j = (i + 1) % n; fs += [[i, j, n + j, n + i], [n + i, n + j, 2 * n + j, 2 * n + i]]; cs += [tint(t, .94), tint(t, 1.16)]
    fs.append([2 * n + i for i in range(n)]); cs.append(tint(t, 1.03)); p.raw(mat, vs, fs, cs)
def tier(p, r0, r1, z0, z1, n, col=ROCK, M=Matrix(), off=0.0, miss=(), **k): [wedge(p, r0, r1, TAU * i / n + off, TAU * (i + 1) / n + off, z0, z1, col, M, **k) for i in range(n) if i not in miss]


def box(p, x, y, z, w, d, h, col=ROCK, mat="Rock", M=Matrix(), cuts=2, bevel=.08, jit=.02, depth=(.01, .05), **k): p.chunk((w, d, h), M @ at(x, y, z + h / 2), cuts=cuts, depth=depth, bevel=bevel, jit=jit, rough=k.pop("rough", 0), col=tint(col, p.R.uniform(.92, 1.07)), mat=mat, base=False, **k)
def slabbox(p, x, y, z, w, d, h, col, mat): p.raw(mat, [V(x + a * w / 2, y + b * d / 2, z + c * h) for c in (0, 1) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))], [[3, 2, 1, 0], [4, 5, 6, 7], [0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]], [col] * 6)
def candle(p, x, y, z, h, r=.2, M=Matrix(), lit=False):
    p.tube([M @ V(x, y, z), M @ V(x + p.R.uniform(-.04, .04), y, z + h)], [r * 1.08, r * .92], sides=7, col=(222, 206, 172), mat="Wax", smooth=True); p.tube([M @ V(x, y, z + h - .05), M @ V(x + .03, y, z + h + .24)], .035, sides=3, col=DARK, mat="Dark"); p.lathe([(0.001, z + .1), (r * 1.7, z), (r * 1.9, z - .05)], M @ at(x, y, 0), n=7, col=(214, 196, 160), mat="Wax")
    if lit: p.ball((x, y, z + h + .42), .17, M, col=(255, 196, 110), mat="Glow", squash=(.7, .7, 1.5))


# ════════ 첨탑 ════════
def strip(p, pts, w, th, y=0.0, M=Matrix(), col=ROCK, mat="Rock", close=False):  # 벽·문에 도드라진 띠(앞 = -Y). pts = (x, z)
    P = [V(a, 0, b) for a, b in pts]; n = len(P); vs, fs = [], []
    for i in range(n):
        a = P[i] - P[(i - 1) % n] if (i or close) else P[1] - P[0]; b = P[(i + 1) % n] - P[i] if (i < n - 1 or close) else a; a, b = a.normalized(), b.normalized(); t = (a + b).normalized() if (a + b).length > .05 else a; nn = V(-t.z, 0, t.x); k = 1 / max(.45, nn.dot(V(-a.z, 0, a.x))); nn *= w / 2 * k
        vs += [M @ (P[i] + nn + V(0, y, 0)), M @ (P[i] + nn * .62 + V(0, y - th, 0)), M @ (P[i] - nn * .62 + V(0, y - th, 0)), M @ (P[i] - nn + V(0, y, 0))]
    for i in range(n if close else n - 1):
        j = (i + 1) % n
        for k in range(3): fs.append([i * 4 + k, i * 4 + k + 1, j * 4 + k + 1, j * 4 + k])
    if not close: fs += [[0, 3, 2, 1], [(n - 1) * 4 + k for k in range(4)]]
    a, b, c = (vs[fs[1][k]] for k in range(3))
    if (b - a).cross(c - a).dot(M.to_3x3() @ V(0, -1, 0)) < 0: fs = [f[::-1] for f in fs]
    p.raw(mat, vs, fs, [col] * len(fs))


def buttress(p, x, w, H, steps=((1.42, 2.6), (1.24, 2.2), (1.1, 1.8)), cap=1.0, up=0.0):  # 모서리 기둥(층층 밑단 + 매끈한 몸)
    c = w * .5 - .75; z = -.6
    for k, h in steps: p.chunk((w * k, w * k, h), at(x, c, z + h / 2), cuts=6, depth=(.02, .07), bevel=.12, rough=.35, base=False); z += h
    h = H + up - z; n = 2
    for i in range(n): q = h * (.56, .44)[i]; p.chunk((w * (1 - .03 * i), w * (1 - .03 * i), q * .995), at(x, c, z + q / 2), cuts=7, depth=(.01, .06), bevel=.06, rough=.4, jit=.015, base=False); z += q
    if cap: p.chunk((w * 1.12, w * 1.12, cap), at(x, c, z + cap * .4), cuts=4, depth=(.02, .06), bevel=.2, rough=.3, base=False)


def panels(p, x0, x1, z0, z1, nx, nz, d=3.0, y=0):  # 매끈한 큰 벽판(이음매는 가늘게)
    w, h = (x1 - x0) / nx, (z1 - z0) / nz
    for i in range(nx):
        for k in range(nz): p.chunk((w * .997, d, h * .997), at(x0 + w * (i + .5), y + d / 2 + p.R.uniform(-.08, .08), z0 + h * (k + .5)), cuts=5, depth=(.003, .02), bevel=.035, rough=.3, jit=.006, front=True, base=False, col=tint(ROCK, p.R.uniform(.95, 1.04)))


def slitwin(p, x, z, w=1.3, h=4.6, y=-.05):  # 좁고 긴 창 · 창살 · 돌 테
    p.raw("Dark", [V(x + a * w / 2, y - .12, z + c) for a, c in ((-1, 0), (1, 0), (1, h), (-1, h))], [[0, 1, 2, 3]], [(16, 14, 20)]); strip(p, [(x - w / 2 - .3, z - .3), (x + w / 2 + .3, z - .3), (x + w / 2 + .3, z + h + .3), (x - w / 2 - .3, z + h + .3)], .62, .5, y, close=True, col=ROCK_L); p.chunk((w + 1.9, .9, .7), at(x, y - .25, z - .75), cuts=3, bevel=.2, rough=0, base=False); [p.tube([V(x + a * w * .24, y - .3, z), V(x + a * w * .24, y - .3, z + h)], .07, sides=4, col=(60, 56, 60), mat="Iron", caps=False) for a in (-1, 1)]


def crest(p, x0, x1, z, h, d=3.6, n=3): w = (x1 - x0) / n; [p.chunk((w * .995, d, h), at(x0 + w * (i + .5), d / 2 - .7, z + h / 2), cuts=5, depth=(.02, .08), bevel=.16, rough=.35, front=True, base=False, col=ROCK_L) for i in range(n)]
@prop(301)
def SpireWallA(p):  # 1 첨탑 맨 아래 한 면(폭 36, 높이 27). 앞 = -Y. 네 번 돌려 세움
    buttress(p, -15.4, 6.0, 26.4); panels(p, -12.6, 12.6, -.5, 25.6, 3, 1); crest(p, -12.6, 12.6, 24.9, 1.7)
    for x in (-5.4, 4.6): p.chunk((3.0, 2.0, 25), at(x, -.35, 12.0) @ rx(-1.5), cuts=6, depth=(.01, .07), bevel=.10, rough=.4, jit=.03, front=True, base=False); p.chunk((3.6, 2.8, 2.2), at(x, -.5, .6), cuts=5, bevel=.12, rough=.4, base=False)
@prop(302)
def SpireWallDoor(p):  # 1 문이 있는 면(뚫린 데 폭 18, 높이 24)
    buttress(p, -15.4, 6.0, 26.4); panels(p, -12.6, -9.0, -.5, 25.6, 1, 1); panels(p, 9.0, 12.6, -.5, 25.6, 1, 1); panels(p, -9.0, 9.0, 21.2, 25.6, 1, 1); crest(p, -12.6, 12.6, 24.9, 1.7)
@prop(303, False)
def SpireWallB(p):  # 1 위쪽 한 면(폭 30, 높이 25, 창 셋). 네 번 돌려 세우고, 위로 갈수록 작게 되풀이
    buttress(p, -13.0, 4.8, 24.2, steps=((1.26, 1.7), (1.1, 1.3)), cap=.9, up=2.2); panels(p, -10.8, 10.8, -.5, 23.6, 1, 1); [slitwin(p, x, 11.0) for x in (-6.2, 0, 6.2)]; crest(p, -10.8, 10.8, 22.9, 1.5)


@prop(304)
def SpireDoor(p):  # 2 닫힌 돌문과 계단 두 단(폭 18, 높이 23)
    for s in (-1, 1):
        z = -.4
        for h in ((5.4, 8.2, 6.7) if s < 0 else (7.0, 5.6, 7.7)): p.chunk((3.1, 3.6, h * .99), at(s * 7.3 + p.R.uniform(-.1, .1), .1, z + h / 2), cuts=6, depth=(.02, .08), bevel=.08, rough=.5, jit=.03, base=False); z += h
        p.chunk((5.75, 1.2, 19.6), at(s * 2.92, .9, 9.6), cuts=2, depth=(.003, .012), bevel=.05, rough=0, jit=.006, front=True, base=False, col=tint(ROCK, .92)); y = .32; X = lambda q: [(s * a, b) for a, b in (q if s > 0 else q[::-1])]
        strip(p, X([(.35, .3), (5.55, .3), (5.55, 18.9), (.35, 18.9)]), .5, .26, y, close=True)
        lo = [(1.0, 1.3), (4.9, 1.3), (4.9, 10.6), (4.4, 10.7), (4.1, 11.5), (3.5, 12.0), (2.3, 12.0), (1.7, 11.5), (1.4, 10.7), (1.0, 10.6)]; up_ = [(1.0, 18.1), (1.0, 13.2), (1.5, 13.3), (1.9, 14.0), (2.5, 14.4), (3.4, 14.4), (4.0, 14.0), (4.4, 13.3), (4.9, 13.2), (4.9, 18.1)]
        for q in (lo, up_):
            c = (sum(a for a, _ in q) / len(q), sum(b for _, b in q) / len(q)); strip(p, X(q), .46, .30, y, close=True, col=ROCK_L); strip(p, X([(c[0] + (a - c[0]) * .74, c[1] + (b - c[1]) * (.88 if q is lo else .74)) for a, b in q]), .30, .20, y, close=True)
        strip(p, X([(.25, 10.0), (.85, 9.9), (1.35, 9.3), (1.55, 8.4), (1.35, 7.5), (.85, 6.9), (.25, 6.8)]), .55, .42, y - .1, col=ROCK_L)
    p.chunk((18.6, 4.4, 3.0), at(0, 0, 21.0), cuts=9, depth=(.01, .07), bevel=.10, rough=.8, jit=.05, base=False); p.raw("Dark", [V(-.07, .28, .3), V(.07, .28, .3), V(.07, .28, 19.2), V(-.07, .28, 19.2)], [[0, 1, 2, 3]], [DARK])
    p.chunk((14.6, 4.6, 1.9), at(-.4, -2.9, .75), cuts=7, depth=(.02, .09), bevel=.14, rough=.9, base=False); p.chunk((17.0, 4.6, 1.5), at(-1.0, -5.6, -.05), cuts=7, depth=(.02, .09), bevel=.16, rough=.9, base=False)
@prop(305)
def PortalDais(p):  # 4 포탈 돌단: 둥근 돌 테 두 단 · 안쪽 판돌 바닥(높이 2.2) · 앞(-Y) 계단
    G_ = lambda a: abs((math.degrees(a) - 270 + 180) % 360 - 180) > 21; n = 20
    for r0, r1, z0, z1, m, o in ((7.9, 10.4, -.6, 1.35, n, 0), (8.05, 10.1, 1.3, 2.75, n - 1, .11)):
        for i in range(m): a0, a1 = TAU * i / m + o, TAU * (i + 1) / m + o; G_((a0 + a1) / 2) and wedge(p, r0, r1 + p.R.uniform(-.08, .1), a0, a1, z0, z1, tint(ROCK, p.R.uniform(.88, 1.08)))
    flags(p, 8.0, 21, 1.0, 2.2, tilt=.012); p.lathe([(8.1, -.4), (8.1, 1.75), (0.001, 1.75)], n=20, col=(70, 62, 52), mat="Dirt")
    for i in range(3): p.chunk((6.6, 1.75, .74), at(p.R.uniform(-.05, .05), -8.7 - i * 1.5, 1.85 - i * .73), cuts=4, depth=(.02, .08), bevel=.16, rough=.4, base=False); p.chunk((6.6, 1.7, 1.3), at(0, -8.7 - i * 1.5, .85 - i * .73), cuts=1, bevel=.08, rough=0, base=False, col=ROCK_D)
    for s in (-1, 1): p.chunk((1.35, 3.6, 2.9), at(s * 3.95, -9.4, 1.35), cuts=5, depth=(.02, .1), bevel=.1, rough=.5, base=False); p.chunk((1.3, 2.7, 1.7), at(s * 3.95, -11.9, .55), cuts=5, depth=(.02, .1), bevel=.12, rough=.5, base=False)
@prop(306)
def FirePost(p):  # 5 꺼진 화로 기둥
    p.chunk((3.0, 3.0, 9.4), at(0, 0, 4.1), cuts=7, depth=(.01, .06), bevel=.06, rough=.5, jit=.02, base=False); p.chunk((4.2, 4.2, 1.5), at(0, 0, 9.3), cuts=5, depth=(.02, .08), bevel=.12, rough=.4, base=False); p.chunk((3.7, 3.7, .6), at(0, 0, 10.3), cuts=3, bevel=.2, rough=0, base=False); c = (108, 114, 126)
    p.lathe([(0.001, 11.3), (1.2, 11.4), (2.2, 11.9), (2.75, 12.7), (3.0, 12.8), (3.0, 13.1), (2.65, 13.05), (2.1, 12.45), (0.001, 12.1)], n=16, col=c, mat="Iron", smooth=False); [p.tube([V(math.cos(a) * 1.9, math.sin(a) * 1.9, 11.9), V(math.cos(a) * 1.75, math.sin(a) * 1.75, 11.1), V(math.cos(a) * 1.5, math.sin(a) * 1.5, 10.5)], [.16, .26, .20], sides=5, col=c, mat="Iron") for a in [TAU * (k + .5) / 4 for k in range(4)]]; p.ground_patch(2.2, .35, col=(60, 54, 52), n=12, rings=2, m=at(0, 0, 12.3))
    [bark(p, [V(math.cos(a) * 1.9, math.sin(a) * 1.9, 12.7 + z), V(-math.cos(a + .4) * 1.6, -math.sin(a + .4) * 1.6, 13.3 + z)], [.34, .30], 7, WB, knot=.12, cap=(150, 128, 104)) for a, z in ((0, 0), (1.2, .15), (2.5, .3), (4.0, .45))]
@prop(307)
def SpireChunk(p):  # 6 떨어진 벽 조각(끝이 뾰족한 창과 깨진 유리)
    import numpy as np
    M = at(.4, .8, 4.0) @ ry(-10) @ rx(-13)
    def mod(D, X, Y, Z): u = X * .985 + Z * .17; t = 9.4 - np.maximum(0, u - 1.6) * .40 - .55 * np.tanh(3 * np.sin(u * 1.35 + .6)); r = 6.2 - .5 * np.tanh(3 * np.sin(Z * .95 + .5)); return np.maximum(np.maximum(D, (Z - t) * .8), (X - r) * .8)
    win = [(-.95, -2.2), (1.95, -2.2), (1.95, 1.5), (.5, 3.3), (-.95, 1.5)]
    sculpt(p, (), [(1, M, (6.4, 1.9, 6.2), .2, 0, .1), (1, M @ at(.5, 0, -.35), (1.45, 4, 1.85), .05, 1, .03), (1, M @ at(.5, 0, 1.5) @ Matrix.Diagonal((1, 1, 1.24, 1)) @ ry(45), (1.02, 4, 1.02), .03, 1, .03)], h=.22, k=.08, tris=1400, mat="Rock", col=ROCK, bump=.18, bf=.45, mod=mod, zcut=-.4)
    p.chunk((3.4, 5.0, 7.4), M @ at(-5.3, -.35, 2.0), cuts=9, depth=(.02, .1), bevel=.08, rough=.3, jit=.04, base=False); p.chunk((3.6, 5.2, 6.8), M @ at(-5.2, -.3, -4.9), cuts=9, depth=(.02, .1), bevel=.08, rough=.3, jit=.04, base=False); p.chunk((1.5, 4.4, 12.6), M @ at(-3.0, .1, -1.4), cuts=7, depth=(.02, .1), bevel=.12, rough=.3, base=False)
    q = [(a + (.34 if a > .5 else -.34 if a < .5 else 0), b + (.42 if b > 3 else 0)) for a, b in win]; seg = [(q[1], q[2], 3), (q[2], q[3], 2), (q[3], q[4], 2), (q[4], q[0], 3)]
    for a, b, m in seg:
        for i in range(m): u, v = (lerp(a[0], b[0], (i + .03) / m), lerp(a[1], b[1], (i + .03) / m)), (lerp(a[0], b[0], (i + .97) / m), lerp(a[1], b[1], (i + .97) / m)); strip(p, [u, v], .82, .55, -1.86, M, col=tint(ROCK_L, p.R.uniform(.92, 1.08)))
    p.chunk((4.4, 1.7, .95), M @ at(.5, -2.1, -2.65), cuts=4, bevel=.14, rough=.3, base=False, col=ROCK_L); p.raw("Dark", [M @ V(a, -.4, b) for a, b in win], [[0, 1, 2, 3, 4]], [(15, 13, 19)]); g = (128, 124, 128)
    for t in ([(-.95, -2.2), (-.2, -2.2), (-.8, -.9)], [(-.1, -2.2), (.7, -2.2), (.35, -1.2)], [(.8, -2.2), (1.95, -2.2), (1.6, -1.3)], [(1.95, -1.6), (1.95, .1), (1.35, -.5)], [(-.95, 1.5), (-.95, .3), (-.35, 1.0)], [(.5, 3.3), (-.3, 2.3), (.1, 1.7)], [(.6, 3.2), (1.9, 1.6), (1.1, 1.5)]): p.raw("Iron", [M @ V(a, -.9, b) for a, b in t], [[0, 1, 2], [2, 1, 0]], [g] * 2)
    p.chunk((4.2, 3.0, 2.2), at(8.0, -.8, .8) @ rz(20) @ rx(6), cuts=6, bevel=.08, rough=.7, base=False); [p.stone(r, at(x, y, .2), flat=.8) for r, x, y in ((.75, -4.4, -3.4), (.8, .8, -4.0), (.4, 1.9, -3.4), (.35, 4.2, -2.8), (.9, -7.2, .6))]


# ════════ 마녀의 숲 나무 ════════
def claw(p, a, d, L, r, depth, col=WB, sides=6, curl=1.0, kids=(2, 3), up=.25, level=0):  # 발톱처럼 휘며 갈라지는 앙상한 가지: 마디마다 꺾이고 안쪽으로 말림
    a, d = Vector(a), Vector(d).normalized(); ax = d.cross(V(p.R.uniform(-1, 1), p.R.uniform(-1, 1), p.R.uniform(-.3, 1)))
    if ax.length < .1: ax = V(1, 0, 0)
    ax.normalize(); n = 5 if level == 0 else 4; pts, rad = [a], [r]; g = curl * p.R.uniform(.5, 1.0) * p.R.choice((-1, 1)); q = d.copy()
    for i in range(1, n + 1):
        t = i / n; q = (Matrix.Rotation(g * .42 * (1 if i % 3 else -1.1), 3, ax) @ q + V(p.R.uniform(-1, 1), p.R.uniform(-1, 1), p.R.uniform(-1, 1)) * .2 + V(0, 0, up * .16)).normalized(); pts.append(pts[-1] + q * L / n * (1.12 - .2 * t)); rad.append(r * lerp(1, .5 if depth else .06, t ** .8))
    bark(p, pts, rad, max(3, sides), tint(col, p.R.uniform(.9, 1.08)), knot=.14 if level < 1 else .05, caps=False)
    if depth:
        for k in range(p.R.randint(*kids)): i = n if k == 0 else p.R.randint(2, n - 1); e = (pts[i] - pts[i - 1]).normalized(); s = e.cross(V(p.R.uniform(-1, 1), p.R.uniform(-1, 1), p.R.uniform(-1, 1))).normalized(); claw(p, pts[i], e + s * p.R.uniform(.55, 1.15) + V(0, 0, up * .5), L * p.R.uniform(.5, .74), rad[i] * .84, depth - 1, col, sides - 1, curl, kids, up, level + 1)
    if level < 2 and r > .3: [p.raw("Wood", [pts[i] + V(.1, 0, 0) * r, pts[i] - V(.1, 0, 0) * r, pts[i] + V(p.R.uniform(-1, 1), p.R.uniform(-1, 1), p.R.uniform(-.2, 1)).normalized() * (rad[i] + p.R.uniform(.5, 1.0))], [[0, 1, 2], [2, 1, 0]], [WB_D] * 2) for i in range(1, n)]
    return pts
def bare(p, pts, rad, n, L, R0, spread=.8, up=.3, depth=2, col=WB, kids=(2, 3), curl=1.0):  # 줄기 끝에서 갈라지는 가지들
    top = Vector(pts[-1]); d0 = (Vector(pts[-1]) - Vector(pts[-2])).normalized(); o = p.R.uniform(0, 6)
    for i in range(n): a = o + TAU * i / n + p.R.uniform(-.3, .3); claw(p, top - d0 * p.R.uniform(0, 1.4), d0 * .5 + V(math.cos(a), math.sin(a), up) * spread, L * p.R.uniform(.82, 1.2), R0 * p.R.uniform(.88, 1.12), depth, col, 6, curl, kids, up)


@prop(311)
def GlowTree(p):  # 7 빛 새는 큰 가시나무: 굵은 줄기 여럿이 한 밑동으로 붙고, 갈라진 틈에서 보랏빛이 샘
    S, E = [], []; U = p.R.uniform; mid = [V(0, 0, -.5), V(-.4, -.3, 5), V(.2, -.2, 10.5), V(1.4, 0, 16.5), V(2.6, .2, 23), V(3.6, .2, 31.5)]; R0 = [3.7, 3.0, 2.7, 2.35, 1.85, .75]
    for k in range(4): S.append((*resample([c + DIR(TAU * k / 4 + .5 + i * .34) * r * .40 for i, (c, r) in enumerate(zip(mid, R0))], [r * .72 for r in R0], 1.3), tint(WB, U(.92, 1.1))))
    T_ = (((-4.9, -2.0, -.4), (-4.3, -1.6, 4.5), (-4.7, -1.3, 8.4), (-6.8, -1.3, 10.6), (-9.0, -1.2, 11.6), (-10.6, -1.0, 14.4)), ((-4.0, 2.2, -.4), (-3.4, 1.8, 7), (-3.9, 1.6, 13.0), (-6.0, 1.4, 17.4), (-8.0, 1.0, 20.0), (-9.4, .8, 25.4)), ((4.9, -2.2, -.4), (4.4, -1.8, 4.6), (4.9, -1.5, 8.4), (7.2, -1.6, 10.4), (9.2, -1.5, 11.0), (10.8, -1.2, 14.0)), ((4.4, 2.0, -.4), (4.0, 1.6, 6.8), (4.4, 1.2, 12.0), (7.2, .8, 14.8), (10.0, .4, 17.0), (12.4, .2, 21.6)), ((1.9, -4.4, -.4), (1.6, -3.6, 3.6), (1.0, -2.8, 7.6), (.8, -2.0, 11), (1.2, -1.2, 14)), ((.2, 4.6, -.4), (0, 3.6, 7), (-1.4, 3.4, 13.4), (-3.4, 3.4, 18.6), (-3.6, 3.6, 24.6)), ((-1.9, -4.0, -.4), (-1.9, -3.3, 3.4), (-2.6, -2.6, 6.6), (-3.6, -2.2, 9.4)))
    for i, t in enumerate(T_): n = len(t); X = resample([V(*q) for q in t], [lerp(2.15, .42, (j / (n - 1)) ** 1.25) * (1 if i != 4 else .85) for j in range(n)], 1.2); S.append((*X, tint(WB, U(.9, 1.1)))); i not in (4, 6) and E.append(X)
    for a, r in (((1.0, -.2, 13), (-1.8, -.6, 16.6), (-4.6, -.4, 19.4), (-5.4, 0, 23.6), (-4.4, .2, 27.8)), 1.5), (((2.0, 0, 16), (4.8, -.6, 17.6), (7.0, -.6, 21.0), (9.4, -.4, 22.6), (11.0, -.2, 26.4)), 1.35), (((2.4, .2, 20), (4.6, 1.2, 23.4), (6.6, 1.6, 26.0), (7.2, 1.8, 29.4)), .9): X = resample([V(*q) for q in a], [r * (1 - .82 * j / (len(a) - 1)) for j in range(len(a))], 1.2); S.append((*X, WB)); E.append(X)
    for i, t in enumerate(T_):
        b = V(t[0][0], t[0][1], 0); a0 = math.atan2(b.y, b.x)
        for k in range(3): a = a0 + (k - 1) * .75 + U(-.15, .15); d = DIR(a); w = V(-d.y, d.x, 0) * U(-1, 1); L = U(2.6, 4.6); S.append((*resample([b + d * (1.2 + L) + w - V(0, 0, .6), b + d * (1.2 + L * .7) + w * 1.1 + V(0, 0, .15), b + d * (1.0 + L * .35) + V(0, 0, .85), b + d * .9 + V(0, 0, 2.1), b + d * .3 + V(0, 0, 4.2)], [.18, .52, .85, 1.0, .7], 1.0), WB))
    import numpy as np; J = 31.0
    def mod(D, X, Y, Z): return np.maximum(D, np.where(np.abs(X - 3.4) + np.abs(Y) < 3.4, (Z - (29.6 + 1.6 * np.sin(np.arctan2(Y - .2, X - 3.4) * 2 + 1))) * .6, -9))
    slits = ((V(-1.75, -2.75, 9.2), 16, (.95, 1.7, 2.5)), (V(2.55, -2.0, 11.2), -10, (.70, 1.5, 1.9)), (V(-3.0, .1, 14.6), 24, (.9, 1.6, 1.9)), (V(3.2, 0, 16.4), -20, (.9, 1.6, 1.6)))
    sculpt(p, S, [(0, at(*c) @ ry(a), r, 0, 1, .25) for c, a, r in slits], h=.30, k=.42, tris=4400, col=WB, mod=mod)
    for c, a, r in slits: p.ball((0, 0, 0), 1.0, at(c.x * .80, c.y * .62 + .1, c.z) @ ry(a), col=(188, 140, 255), mat="Glow", sub=2, squash=(r[0] * 1.35, .85, r[2] * 1.12))
    for P, Q in E:
        twig(p, P[-1], P[-1] - P[-3], U(3.4, 5.4), Q[-1] * .95, kids=2, curl=1.1); [twig(p, P[i], (P[i + 1] - P[i]).normalized() * .5 + DIR(U(0, TAU)) * .7 + V(0, 0, .5), U(2.4, 4.6), max(.2, Q[i] * .42), kids=1, curl=1.1) for i in {int(len(P) * f) for f in (.66, .80, .90)} if i < len(P) - 1]; thorns(p, P, Q, 6, (.7, 1.5), a=.3)
@prop(312)
def TwinTree(p):  # 9 서로 감긴 나무 둘
    S, E = [], []; U = p.R.uniform
    for s in (0, 1):
        q, r = [], []
        for i in range(8): t = i / 7; a = s * math.pi + .3 + t * 3.5; R0 = lerp(5.0, 1.75, ss_(t / .45)) if t < .45 else lerp(1.75, 6.4, ss_((t - .45) / .55)); q.append(DIR(a) * R0 + V(0, 0, .6 + 15 * t)); r.append(lerp(2.35, 1.05, t ** .8))
        P, Q = resample(q, r, 1.3); S.append((P, Q, tint(WB, (.95, 1.08)[s]))); E.append((P, Q)); m = len(P)
        for k in range(6): a = s * math.pi + .3 + lerp(-1.9, 1.9, k / 5) + U(-.2, .2); d = DIR(a); w = V(-d.y, d.x, 0) * U(-1.6, 1.6); L = U(4.2, 7.4); S.append((*resample([q[0] + d * L + w - V(0, 0, 1.1), q[0] + d * L * .80 + w * 1.4 - V(0, 0, .35), q[0] + d * L * .5 + w * .2 + V(0, 0, .1), q[0] + d * 1.4 + V(0, 0, .9), q[1] + d * .7, q[2] + d * .3], [.16, .42, .78, 1.2, 1.1, .7], 1.1), WB))
        for k, i in enumerate((m - 1, m - 2, m - 4, m - 6, m - 8, int(m * .42))): a = math.atan2(P[-1].y, P[-1].x) + (-1, 1, -.4, 1.5, -1.6, .8)[k] * U(.6, 1.1); d = DIR(a); L = U(7.5, 11) * (1 if k < 4 else .75); w = V(-d.y, d.x, 0) * U(-2, 2); X = resample([P[i], P[i] + d * L * .32 + V(0, 0, L * .22), P[i] + d * L * .62 + w + V(0, 0, L * .30), P[i] + d * L * .80 + w * 1.6 + V(0, 0, L * .62)], [Q[i] * .72, .68, .46, .2], 1.3); S.append((*X, WB)); E.append(X)
    sculpt(p, S, h=.32, k=.45, tris=3800, col=WB)
    for P, Q in E[:]:
        twig(p, P[-1], P[-1] - P[-3], U(3.6, 5.4), Q[-1] * .95, kids=2); [twig(p, P[i], (P[i + 1] - P[i]).normalized() * .6 + DIR(U(0, TAU)) * .8 + V(0, 0, .35), U(3.0, 5.0), max(.18, Q[i] * .40), kids=1) for i in (len(P) - 5, len(P) - 3, len(P) - 2)]; thorns(p, P, Q, 5, (.5, 1.1), a=.2)
@prop(313)
def ThornTreeA(p): strandtree(p, H=27, R=2.9, n=6, turn=1.1, flare=1.7, split=(.32, .62), reach=10.5, rise=.95, spike=.9, twigs=3, tris=2500, thorn=16, h=.27, k=.36, lean=(.04, .02))  # 숲을 채우는 가시나무
@prop(314)
def ThornTreeB(p): strandtree(p, H=23, R=2.7, n=5, turn=-.9, flare=1.9, split=(.34, .60), reach=11, rise=.75, spike=0, twigs=3, tris=2300, thorn=14, h=.27, k=.36, lean=(.24, -.05))  # 기울어 꺾인 것
@prop(315)
def ThornTreeC(p): strandtree(p, H=16, R=1.75, n=5, turn=1.3, flare=1.8, split=(.32, .58), reach=6.8, rise=.9, spike=.85, twigs=2, tris=1400, thorn=8, h=.2, k=.35, lean=(-.08, .06))  # 작고 앙상한 것
@prop(316)
def LightTree(p):  # 12 온 껍질에 빛금이 간 나무(오두막으로 들어가는 문)
    S = strandtree(p, H=27, R=3.3, n=7, turn=.8, flare=1.5, split=(.32, .56), reach=10, rise=1.05, col=mix(WB, VIO, .10), slit=((0, 5.5, .5), (3, 7.0, .55)), core=.38, spike=.88, twigs=3, tris=3000, thorn=0, h=.28, k=.36)
    for k, (P, Q, _) in enumerate(S):
        for f, w in ((.2, .07), (2.3, .05), (4.4, .06)): vein(p, P[2:-1], [x * 1.04 for x in Q[2:-1]], f + k, .22, w, step=.7, a=p.R.uniform(0, .2), b=p.R.uniform(.75, 1))


# ════════ 가시와 바닥 ════════
@prop(321)
def SnakeBush(p):  # 13 덩굴이 뱀처럼 감긴 가시덤불
    G1 = (100, 90, 58); U = p.R.uniform
    for i in range(46):
        a = i * 2.4; d = DIR(a); s = V(-d.y, d.x, 0) * (1 if i % 2 else -1); R0 = U(1.8, 4.6); H0 = U(2.4, 6.2) * (1.2 - .13 * R0); q = [d * U(0, 1.3) - V(0, 0, .3), d * R0 * .30 + s * U(.3, 1.0) + V(0, 0, H0 * .40), d * R0 * .62 - s * U(.3, 1.1) + V(0, 0, H0 * .74), d * R0 * .90 + s * U(.3, 1.4) + V(0, 0, H0 * U(.80, 1.05)), d * R0 * 1.02 + s * U(.6, 2.0) + V(0, 0, H0 * U(.70, 1.2))]; P, Q = resample(q, [.23, .19, .15, .10, .02], .8); bark(p, P, Q, 4, mix(G1, WB, U(0, .6)), knot=0, caps=False); thorns(p, P, Q, 5, (.3, .7), (74, 64, 44))
    q = [V(x, y, z) for x, y, z in ((4.4, -1.6, -.3), (3.6, -2.6, .9), (2.0, -3.3, 1.5), (0, -3.5, 1.7), (-1.9, -3.1, 2.2), (-2.6, -2.4, 3.0), (-1.9, -2.3, 3.7), (-.3, -2.6, 3.9), (1.3, -2.5, 4.2), (2.2, -1.9, 5.0), (1.8, -1.3, 5.9), (.6, -1.3, 6.2), (-.3, -1.6, 5.6), (-.1, -1.9, 5.0))]; P, Q = resample(q, [x * .66 for x in (.44, .50, .50, .50, .48, .46, .44, .43, .41, .37, .32, .25, .16, .03)], .55); sculpt(p, [(P, Q, (108, 96, 62))], h=.11, k=.05, tris=1000, col=(108, 96, 62), ridge=.05); thorns(p, P, Q, 34, (.35, .75), (74, 64, 44))
@prop(322)
def ThornArch(p):  # 14 가시나무 아치(안쪽 폭 11, 높이 11): 굵은 가닥이 꼬이며 넘어감
    S = []; U = p.R.uniform
    for k in range(6):
        q, r = [], []; f = TAU * k / 6 + U(-.2, .2); tw = 1.5 if k % 2 else 1.15
        for i in range(15): t = i / 14; a = math.pi * t; m = 1.12 + .42 * abs(2 * t - 1); g = f + tw * TAU * t; q.append(V(math.cos(a) * (7.2 + m * .8 * math.cos(g)), m * .95 * math.sin(g), -.3 + math.sin(a) ** .72 * (11.9 + m * .8 * math.cos(g)))); r.append(lerp(.76, .46, 1 - abs(2 * t - 1)) * U(.8, 1.15) * (.62 if k > 3 else 1))
        S.append((*resample(q, r, 1.0), mix(WB, (96, 92, 62), .35 + .3 * (k % 2))))
    for s in (-1, 1):
        for k in range(7): a = TAU * k / 7 + U(-.25, .25); d = DIR(a); w = V(-d.y, d.x, 0) * U(-1.2, 1.2); L = U(2.2, 4.2) * (.55 if d.x * s < -.3 else 1); S.append((*resample([V(s * 7.2, 0, 0) + d * (1 + L) + w - V(0, 0, .5), V(s * 7.2, 0, 0) + d * (1 + L * .72) + w * 1.3 + V(0, 0, .1), V(s * 7.2, 0, 0) + d * (1 + L * .4) + V(0, 0, .5), V(s * 7.2, 0, 0) + d * 1.0 + V(0, 0, 1.6), V(s * 7.1, 0, 0) + d * .7 + V(0, 0, 3.6)], [.1, .28, .46, .56, .34], .8), WB))
    sculpt(p, S, h=.2, k=.2, tris=3600, col=WB)
    for P, Q, _ in S[:6]: thorns(p, P, Q, 8, (.45, 1.0), a=.08, b=.92); [twig(p, P[i], V(P[i].x, 0, P[i].z - 5).normalized() + V(0, U(-.7, .7), .35), U(2.4, 4.6), max(.2, Q[i] * .45), kids=2, curl=1.3) for i in p.R.sample(range(4, len(P) - 4), 2)]
    for s in (-1, 1): p.tube([V(s * 7.3, 0, .8), V(s * 7.2, 0, 3), V(s * 6.7, 0, 6.0), V(s * 5.3, 0, 9.0), V(s * 2.4, 0, 11.4)], [.62, .62, .56, .46, .3], sides=6, col=VIO, mat="Glow")
@prop(323)
def CrawlRoots(p):  # 15 땅 위를 기어가는 굵은 뿌리: 부러진 밑동에서 갈라진 땅으로 뻗음
    S = []; U = p.R.uniform; C1 = mix(WB, (100, 96, 62), .45); S.append((*resample([V(2.2, 1.6, -.4), V(2.3, 1.7, 1.4), V(2.7, 1.8, 3.0), V(3.4, 1.9, 4.6), V(4.0, 1.9, 5.6)], [1.35, .95, .74, .62, .40], .8), C1))
    for i, a in enumerate((2.5, 3.0, 3.45, 3.9, 4.4, 5.0, 5.7, .4)):
        d = DIR(a); s = V(-d.y, d.x, 0); b = V(2.3, 1.7, 0); L = (9.4, 7.6, 10.2, 6.6, 7.8, 5.2, 4.4, 3.4)[i]; q = [b + V(0, 0, 1.7), b + d * 1.2 + V(0, 0, 1.15)] + [b + d * L * t + s * ((-1) ** (int(t * 6) + i) * U(.5, 1.3)) + V(0, 0, z) for t, z in ((.30, U(.5, 1.1)), (.48, U(.05, .4)), (.64, U(.35, 1.1)), (.82, U(0, .3)))] + [b + d * L + s * U(-1, 1) - V(0, 0, .45)]; S.append((*resample(q, [.55, .48, .38, .33, .28, .20, .06], .75), tint(C1, U(.88, 1.1))))
    p.ground_patch(6.6, .5, col=(104, 94, 66), n=20, rings=4, squash=.78); p.scatter(10, 1, 5.5, (.25, .7), col=tint(ROCK, .8)); sculpt(p, S, h=.17, k=.3, tris=2000, col=C1); [thorns(p, P, Q, 7, (.3, .8), a=.12, b=.9) for P, Q, _ in S]; [twig(p, V(3.9, 1.9, 5.4), V(a, b, .9), 1.2, .17, C1, kids=0, sides=3) for a, b in ((.7, .2), (-.3, .5), (.2, -.7))]
@prop(324)
def VineCurtain(p):  # 16 마른 덩굴이 발처럼 늘어진 굽은 가지
    U = p.R.uniform; G2 = (126, 112, 68); q = [V(-5.4, 0, -.4), V(-4.9, .1, 1.8), V(-4.0, 0, 4.4), V(-2.6, .1, 7.0), V(0, -.1, 9.0), V(3.0, 0, 10.2), V(5.8, .1, 11.2)]; P, Q = resample(q, [1.15, .92, .76, .66, .52, .38, .10], .9); S = [(P, Q, WB)]
    for k, a in enumerate((2.6, 3.4, 4.3, 5.3, .5, 1.5)): d = DIR(a); L = U(1.5, 2.8); S.append((*resample([V(-5.4, 0, 0) + d * (.8 + L) - V(0, 0, .45), V(-5.4, 0, 0) + d * (.8 + L * .5) + V(0, 0, .15), V(-5.3, 0, 1.0) + d * .55, V(-5.0, 0, 2.6) + d * .3], [.09, .32, .46, .3], .7), WB))
    B = [resample([P[int(len(P) * t)], P[int(len(P) * t)] + V(x * .4, y, z * .45), P[int(len(P) * t)] + V(x, y * 1.4, z)], [r, r * .7, .1], .8) for t, x, y, z, r in ((.40, -.5, .3, 3.0, .42), (.72, 2.2, .4, 3.6, .30), (.55, 2.6, -.5, -1.4, .34))]; S += [(*b, WB) for b in B]; sculpt(p, S, h=.17, k=.3, tris=1500, col=WB); thorns(p, P, Q, 9, (.35, .7))
    [twig(p, b[0][-1], b[0][-1] - b[0][-3], U(1.0, 1.8), .11, kids=1, sides=3) for b in B]; [twig(p, P[i], V(U(-1, 1), U(-1, 1), 1), U(1, 1.8), .14, sides=3) for i in (len(P) - 1, len(P) - 4)]
    def vine(c, L, sag=0, e=None):
        m = max(4, int(L / 1.0)); w = U(0, 6); s_ = [c + V(.22 * math.sin(w + j * .9), .16 * math.cos(w + j), -L * j / m) for j in range(m + 1)] if e is None else [c.lerp(e, j / m) + V(0, .15 * math.sin(j + w), -sag * math.sin(math.pi * j / m)) for j in range(m + 1)]; p.tube(s_, [.10] * m + [.04 if e is None else .10], sides=3, col=G2, caps=False)
        for j in range(1, m + 1):
            for k in range(2): c_ = s_[j].lerp(s_[j - 1], U(0, 1)); leaf(p, c_, V(U(-1, 1), U(-1, 1), -1.1), V(U(-1, 1), U(-1, 1), .1), U(.55, .95), U(.24, .36), tint(G2, U(.8, 1.25)))
    for i in range(17): t = .46 + .50 * i / 16; k = t * (len(P) - 1); c = P[int(k)].lerp(P[min(len(P) - 1, int(k) + 1)], k % 1); vine(c + V(0, U(-.25, .25), -.2), U(2.6, 7.2) * (1 - .3 * abs(t - .75)))
    for a, b, g in ((.45, .66, 2.6), (.55, .80, 3.4), (.62, .74, 1.8)): vine(P[int(a * (len(P) - 1))], 6, g, P[int(b * (len(P) - 1))])
def shroom(p, x, y, h, r, lx=0, ly=0, c=(150, 128, 166)):  # 종 모양 갓이 갈라진 버섯
    import numpy as np
    U = p.R.uniform; q = [V(x - lx * .5, y - ly * .5, -.15), V(x + lx * .15, y + ly * .15, h * .35), V(x + lx * .7, y + ly * .7, h * .72), V(x + lx, y + ly, h)]; P, Q = resample(q, [r * .30, r * .21, r * .17, r * .20], max(.35, h / 5)); sk = tint(mix(c, (190, 180, 190), .4), .95); p.tube(P, Q, sides=9, col=sk, mat="Wood", smooth=True, rough=.05); n = 16; o = U(0, 9); M = at(*P[-1]) @ rx(-ly * 9 / max(.6, h * .3) + U(-7, 7)) @ ry(lx * 9 / max(.6, h * .3) + U(-7, 7)); vs, g = [], []; prof = ((.0, .84), (.26, .79), (.52, .62), (.78, .32), (.97, -.02), (1.02, -.18), (.90, -.12), (.55, .10), (.18, .16))
    for k, (rr, z) in enumerate(prof):
        for j in range(n): a = TAU * j / n; w = noise.noise(V(math.cos(a) * 1.7 + o, math.sin(a) * 1.7, 2)); e = max(0, rr - .3); f = rr * (1 + .30 * w * e); zz = z - .34 * e * max(0, noise.noise(V(math.cos(a) * 2.6 + o, math.sin(a) * 2.6, 5))) + .10 * w * e; vs.append(M @ V(math.cos(a) * f * r, math.sin(a) * f * r, zz * r)); g.append((rr if k < 6 else 1.3, math.cos(a), math.sin(a)))
    f = [[k * n + j, k * n + (j + 1) % n, (k + 1) * n + (j + 1) % n, (k + 1) * n + j][::-1] for k in range(len(prof) - 1) for j in range(n)]; cs = [tint(c, 1.0) if k < 5 else tint(c, .52) for k in range(len(prof) - 1) for j in range(n)]; p.raw("Shroom", vs, f, cs, True); p.pc[-1]["g"] = np.array(g, np.float32) if "pc" in p.__dict__ else None; p.tube([P[-1] - V(0, 0, h * .20), P[-1] - V(0, 0, h * .27)], [r * .34, r * .20], sides=9, col=tint(sk, .85), mat="Wood", smooth=True, caps=False)
@prop(325)
def VioletCaps(p):  # 17 보랏빛 버섯
    for x, y, h, r, lx, ly in ((0, .3, 5.0, 2.15, .15, 0), (-1.5, .2, 3.1, 1.25, -1.3, -.1), (1.6, .5, 2.9, 1.25, 1.2, .1), (1.0, 1.6, 3.0, 1.0, .5, .7), (-1.0, -1.2, 1.5, .78, -1.2, -.3), (.2, -1.5, 1.2, .82, .1, -.3), (1.9, -.9, 1.5, .55, .9, -.2), (-.8, 1.6, 2.4, .9, -.6, .5)): shroom(p, x, y, h, r, lx, ly)
@prop(326)
def FingerStump(p):  # 11 손가락 같은 뿌리로 땅을 짚은 그루터기(속이 비고 위가 들쭉날쭉)
    S = []; U = p.R.uniform; n = 9
    for i in range(12): d = DIR(TAU * i / 12); S.append((*resample([d * 2.5 + V(0, 0, 1.6), d * 2.05 + V(0, 0, 3.4), d * 1.95 + V(0, 0, 5.4), d * 2.15 + V(0, 0, 8.6)], [.72, .66, .60, .60], .8), tint(WB_L if i % 3 == 0 else WB, U(.9, 1.1))))
    for i in range(n):
        a = TAU * i / n + U(-.12, .12); d = DIR(a); s = V(-d.y, d.x, 0) * U(-1, 1); L = U(4.2, 6.6); q = [d * 2.0 + V(0, 0, 3.4), d * 2.7 + V(0, 0, 2.5), d * (2.7 + L * .22) + s * .2 + V(0, 0, 2.15), d * (2.7 + L * .45) + s * .9 + V(0, 0, 1.35), d * (2.7 + L * .62) + s * .5 + V(0, 0, .55), d * (2.7 + L * .82) + s * 1.3 + V(0, 0, .15), d * (2.7 + L) + s * 1.9 - V(0, 0, .5)]; S.append((*resample(q, [.7, .72, .60, .50, .38, .30, .08], .7), tint(WB, U(.9, 1.1))))
        for g in (-1, 1): e = d * .8 + V(-d.y, d.x, 0) * g * .7; c = q[4]; S.append((*resample([q[3], c + e * .7 + V(0, 0, -.05), c + e * 1.6 - V(0, 0, .15), c + e * 2.5 - V(0, 0, .6)], [.40, .30, .22, .06], .6), WB))
    J = [5.9, 5.0, 4.6, 6.8, 7.4, 5.6, 4.5, 5.2, 4.3, 4.9, 6.3, 7.0, 5.2, 4.7, 5.5, 4.4]; import numpy as np
    def mod(D, X, Y, Z): a = (np.arctan2(Y, X) / TAU) % 1 * 16; i = a.astype(int) % 16; f = a - np.floor(a); J_ = np.array(J); t = J_[i] * (1 - f) + J_[(i + 1) % 16] * f + .5 * np.sin(a * 9.1); return np.maximum(D, (Z - t) * .75)
    sculpt(p, S, [(2, at(0, 0, 7.0), (1.52, 1.52, 4.4), .5, 1, .2)], h=.17, k=.30, tris=3000, col=WB, mod=mod)


# ════════ 숲의 흔적 ════════
@prop(331)
def WitchLantern(p):  # 19 굽은 가지에 걸린 보랏빛 등불
    U = p.R.uniform; C1 = mix(WB, (104, 96, 66), .3); q = [V(-1.4, .1, -.4), V(-1.8, 0, 1.6), V(-2.5, .1, 3.6), V(-2.4, 0, 5.8), V(-1.6, .1, 7.6), V(-.2, 0, 8.7), V(1.6, .1, 9.2), V(3.0, 0, 10.6)]; P, Q = resample(q, [.80, .60, .52, .50, .46, .40, .30, .06], .7); S = [(P, Q, C1)]
    for a in (.4, 1.6, 2.8, 4.0, 5.2): d = DIR(a); L = U(.9, 1.7); S.append((*resample([V(-1.4, .1, 0) + d * (.6 + L) - V(0, 0, .4), V(-1.4, .1, 0) + d * (.6 + L * .45) + V(0, 0, .15), V(-1.5, .1, .9) + d * .35], [.08, .26, .36], .6), C1))
    B = [resample([P[int(len(P) * t)], P[int(len(P) * t)] + V(x * .5, y, z * .4), P[int(len(P) * t)] + V(x, y, z)], [r, r * .7, .1], .6) for t, x, y, z, r in ((.52, -.9, .2, 2.2, .30), (.30, -1.5, .1, 1.0, .26), (.80, 1.6, .3, -.5, .22))]; S += [(*b, C1) for b in B]; sculpt(p, S, h=.13, k=.22, tris=1300, col=C1); [twig(p, b[0][-1], b[0][-1] - b[0][-2], .8, .1, C1, sides=3) for b in B]; thorns(p, P, Q, 6, (.25, .5))
    c = (92, 78, 74); x, z, k = 1.15, 2.5, 1.42; R4 = at(x, 0, z) @ Matrix.Scale(k, 4) @ rz(14)
    for i, (rr, zz) in enumerate(((.42, 4.35), (.30, 3.72))): p.tube([V(x + rr * k * math.cos(t) * (1 if i == 0 else .12), rr * k * math.cos(t) * (.12 if i == 0 else 1), z + zz * k + rr * k * math.sin(t)) for t in [TAU * j / 12 for j in range(13)]], .085, sides=5, col=c, mat="Iron", caps=False)
    F4 = R4 @ rz(45); p.lathe([(.16, 3.42), (.34, 3.40), (.40, 3.12), (.78, 2.92), (1.36, 2.42), (1.36, 2.24), (.95, 2.20)], F4, n=4, col=c, mat="Iron"); p.lathe([(.95, .10), (1.34, .06), (1.42, -.16), (1.24, -.32), (.4, -.34)], F4, n=4, col=c, mat="Iron")
    for a in (-1, 1):
        for b in (-1, 1): p.tube([R4 @ V(a * .84, b * .84, 0), R4 @ V(a * .80, b * .80, 2.3)], .13, sides=4, col=c, mat="Iron")
    for a in range(4): M4 = R4 @ rz(90 * a); p.raw("Pane", [M4 @ V(-.74, -.80, .06), M4 @ V(.74, -.80, .06), M4 @ V(.70, -.76, 2.24), M4 @ V(-.70, -.76, 2.24)], [[0, 1, 2, 3]], [(190, 160, 240)]); None
    p.lathe([(.34, 0), (.32, .8), (.10, .86), (0.001, .84)], R4, n=8, col=(204, 190, 204), mat="Wax", smooth=True); p.lathe([(0.001, .86), (.17, 1.04), (.20, 1.28), (.10, 1.62), (0.001, 1.95)], R4, n=8, col=(186, 130, 255), mat="Glow", smooth=True)
@prop(332)
def CrossbowTrap(p):  # 20 나무 밑동에 묶어 둔 석궁 덫(카니바로)
    stump(p, 2.4, 1.2, 1.35, 5.2, mix(WB, WOOD, .35), tris=900); A, B = V(2.6, .9, 4.5), V(-3.0, -2.2, .75); d = (B - A).normalized(); sd = d.cross(V(0, 0, 1)).normalized(); up = sd.cross(d).normalized(); M = Matrix((sd, d, up)).transposed().to_4x4(); M.translation = A; L = (B - A).length; w = (120, 92, 62)
    p.chunk((.95, L, .95), M @ at(0, L / 2, 0), cuts=5, depth=(.01, .05), bevel=.12, jit=.05, col=w, mat="Wood", base=False); p.chunk((1.25, 1.7, 1.25), M @ at(0, L - 1.3, .05), cuts=4, bevel=.12, col=tint(w, .9), mat="Wood", base=False); p.chunk((.34, L * .55, .2), M @ at(0, L * .42, .56), cuts=2, bevel=.1, col=tint(w, .65), mat="Wood", base=False); c = (118, 116, 118)
    q = [M @ V(x, L - .55 - .16 * x * x * .55, .15 + .04 * abs(x)) for x in (-3.3, -2.8, -1.9, -1.0, 0, 1.0, 1.9, 2.8, 3.3)]; p.tube(q, [.10, .19, .25, .30, .34, .30, .25, .19, .10], sides=6, col=c, mat="Iron", smooth=True); [p.ball(q[i], .22, col=c, mat="Iron") for i in (0, -1)]; nk = M @ V(0, L * .44, .72); p.tube([q[0], nk, q[-1]], .07, sides=4, col=ROPE, mat="Rope", caps=False)
    for x in (-.62, .62): p.tube([M @ V(x * .8, L - 1.1 + e, .1 + .62 * z) for e, z in ((-.35, -1), (-.35, 1), (.35, 1), (.35, -1), (-.35, -1))], .1, sides=4, col=ROPE, mat="Rope", caps=False)
    p.tube([M @ V(x, L + y, z) for x, y, z in ((-.5, -.1, 0), (-.62, .8, -.1), (0, 1.35, -.15), (.62, .8, -.1), (.5, -.1, 0))], .12, sides=5, col=c, mat="Iron"); p.tube([M @ V(0, L * .5, .72), M @ V(0, L + .8, .72)], [.09, .09], sides=5, col=WOOD_L); p.raw("Iron", [M @ V(0, L + 1.5, .72), M @ V(-.24, L + .7, .72), M @ V(.24, L + .7, .72), M @ V(0, L + .75, .95), M @ V(0, L + .75, .5)], [[0, 1, 3], [0, 3, 2], [0, 2, 4], [0, 4, 1], [1, 4, 2], [1, 2, 3]], [STEEL] * 6)
    for z in (3.1, 3.55, 4.0): p.rope([V(2.4 + math.cos(t) * 1.52, 1.2 + math.sin(t) * 1.52, z + .12 * math.sin(t * 2)) for t in [TAU * i / 14 for i in range(15)]], .19, sides=6)
    for q in ([V(1.1, .9, 3.6), V(.4, -.2, 3.9), M @ V(.7, L * .38, .1), M @ V(0, L * .42, -.6), M @ V(-.7, L * .40, .1), V(1.6, -.2, 4.1), V(2.6, -.3, 3.6)], [V(3.6, .3, 3.3), V(3.9, -1.2, 1.7), V(4.3, -2.6, .3), V(3.4, -4.0, .2), V(.6, -4.6, .2), V(-1.6, -4.3, .2), V(-1.4, -3.5, .2), V(1.2, -3.5, .2), V(3.0, -3.2, .2), V(4.9, -3.4, .2)]): P, _ = resample(q, [1] * len(q), .45); p.rope(P, .17, sides=6)
@prop(333)
def GuideRope(p):  # 21 길잡이 밧줄(매듭 지은 줄이 그루터기 둘을 잇는다)
    C1 = mix(WB, WOOD, .3); stump(p, -6.0, 0, 1.15, 4.2, C1, tris=700); stump(p, 6.0, .6, 1.0, 4.8, C1, tris=700)
    for x, y, r, z in ((-6.0, 0, 1.28, 3.0), (6.0, .6, 1.13, 3.6)): [p.rope([V(x + math.cos(t) * r, y + math.sin(t) * r, z + dz + .1 * math.sin(t * 2 + dz * 9)) for t in [TAU * i / 13 for i in range(14)]], .2, sides=6) for dz in (0, .4, .8)]; knot(p, V(x + (r + .1) * (1 if x < 0 else -1) * .8, y - r * .6, z + .3), .34)
    q = [V(-4.9, -.4, 3.4), V(-3, -.3, 2.55), V(0, 0, 2.15), V(2.6, .2, 2.7), V(5.0, .3, 4.0)]; P, _ = resample(q, [1] * 5, .45); p.rope(P, .19, sides=6); [knot(p, P[int(len(P) * t)], .36) for t in (.32, .66)]
    for t, c in ((.32, (128, 116, 96)), (.66, (120, 62, 54))): b = P[int(len(P) * t)]; [p.cloth(lambda u, v, b=b, e=e: b + V((u - .5) * .55 + e * v * .5, .14 * math.sin(v * 5 + e), -.2 - v * 1.6), 2, 5, col=c, th=.05) for e in (-1, .6)]
    P, _ = resample([V(-5.0, -.7, 3.0), V(-4.4, -1.6, 1.4), V(-3.6, -2.4, .25), V(-1.0, -2.0, .2), V(1.6, -1.5, .2), V(2.6, -2.2, .2), V(1.2, -3.2, .2), V(-1.4, -3.6, .2), V(-3.6, -3.4, .2)], [1] * 9, .45); p.rope(P, .19, sides=6); knot(p, P[-1], .36); [p.tube([P[-1], P[-1] + V(-.5, a * .3, -.05), P[-1] + V(-1.0, a * .5, -.12)], [.08, .06, .02], sides=3, col=ROPE, mat="Rope") for a in (-1, 0, 1)]
@prop(334)
def HoundBones(p):  # 22 사냥개 뼈: 굵은 머리뼈 · 갈비 · 어깨뼈 · 쇠 목줄과 사슬
    U = p.R.uniform; B = (196, 172, 126); T_ = lambda q, r, k=6, c=B, st=.7: p.tube(*resample(q, r, st), sides=k, col=tint(c, U(.92, 1.06)), mat="Bone", smooth=True)
    sp, _ = resample([V(-4.3, 0, 7.0), V(-3.2, 0, 6.6), V(-1.8, 0, 6.9), V(0, 0, 7.1), V(1.8, 0, 6.9), V(3.4, 0, 6.8), V(4.6, 0, 6.3)], [1] * 7, .56)
    for i, q in enumerate(sp): p.ball(q, .30, col=tint(B, U(.88, 1.04)), mat="Bone", squash=(.82, 1.05, .9)); h = .95 if 3 <= i <= 7 else .62 if i < 13 else .4; T_([q + V(0, 0, .15), q + V(.10, 0, h * .7), q + V(.24, 0, h)], [.16, .12, .08], 4)
    T_([V(4.6, 0, 6.3), V(5.6, 0, 5.6), V(6.2, 0, 4.4), V(6.5, 0, 3.0), V(7.2, 0, 2.0)], [.26, .22, .17, .12, .05], 5)
    for i in range(9):
        x = -1.6 + i * .52; w = 1.35 + .35 * math.sin(math.pi * min(1, i / 7)); z = 6.85; low = 3.5 + .10 * max(0, i - 4) ** 1.6
        for s_ in (-1, 1): T_([V(x, s_ * .2, z), V(x + .12, s_ * w * .82, z - .35), V(x + .22, s_ * w * 1.08, z - 1.35), V(x + .16, s_ * w * .92, z - 2.5), V(x - .15, s_ * w * .45, low), V(x - .35, s_ * .10, low - .15)] if i < 8 else [V(x, s_ * .2, z), V(x + .12, s_ * w * .8, z - .4), V(x + .3, s_ * w, z - 1.3), V(x + .4, s_ * w * .9, z - 2.0)], [.14, .19, .19, .17, .14, .12][:6 if i < 8 else 4], 5)
    T_([V(-2.4, 0, 4.0), V(-1.4, 0, 3.4), V(.4, 0, 3.35), V(2.2, 0, 3.75)], [.26, .28, .24, .14], 6)
    for s_ in (-1, 1):
        sculpt(p, (), [(0, at(-1.9, s_ * 1.52, 5.7) @ ry(-24) @ rx(s_ * -10), (.72, .19, 1.35), 0, 0, .1), (0, at(-2.35, s_ * 1.55, 4.6), (.32, .26, .36), 0, 0, .3), (1, at(-1.95, s_ * 1.72, 5.8) @ ry(-24), (.09, .14, 1.15), .05, 0, .12)], h=.12, k=.2, tris=260, mat="Bone", col=B, zcut=None)
        sculpt(p, (), [(0, at(4.0, s_ * .75, 6.5) @ ry(58), (.55, .16, .95), 0, 0, .1), (0, at(4.4, s_ * .85, 5.75), (.36, .28, .36), 0, 0, .3), (0, at(5.0, s_ * .5, 5.6) @ ry(35), (.22, .16, .7), 0, 0, .25)], h=.12, k=.2, tris=240, mat="Bone", col=B, zcut=None)
        for a, b, c, d, e in (((-2.35, 1.55, 4.6), (-1.75, 1.6, 3.0), (-2.1, 1.6, 1.15), (-2.25, 1.6, .5), -1), ((4.4, .95, 5.7), (3.5, 1.35, 3.6), (4.6, 1.35, 2.0), (4.2, 1.35, .55), -1)):
            f = lambda q: V(q[0], s_ * q[1], q[2]); T_([f(a), f(a).lerp(f(b), .5) + V(.1, 0, 0), f(b)], [.34, .22, .34], 7); p.ball(f(b), .37, col=B, mat="Bone"); [T_([f(b) + V(0, g, 0), f(b).lerp(f(c), .5) + V(-.08, g * 1.1, 0), f(c) + V(0, g, 0)], [.25, .15, .22], 6) for g in (-.12, .14)]; p.ball(f(c), .29, col=tint(B, .92), mat="Bone")
            for g in (-.27, -.09, .09, .27): T_([f(c) + V(0, g * .5, -.05), f(d) + V(0, g, 0), f(d) + V(-.38, g * 1.5, -.12), f(d) + V(-.72, g * 1.8, -.36)], [.13, .10, .12, .07], 5); T_([f(d) + V(-.68, g * 1.8, -.28), f(d) + V(-.95, g * 1.9, -.56)], [.08, .015], 4, tint(B, .6))
    M = at(-5.3, 0, 7.3) @ ry(-20)  # 머리뼈: 주둥이는 -X
    sculpt(p, (), [(0, M @ at(.35, 0, .35), (1.15, .92, .90), 0, 0, .2), (0, M @ at(.75, 0, .75), (.75, .62, .55), 0, 0, .4), (1, M @ at(-1.35, 0, -.12), (1.05, .50, .46), .26, 0, .55), (0, M @ at(-2.05, 0, -.02), (.50, .50, .42), 0, 0, .3), *[(0, M @ at(-.25, e * .72, -.12) @ rz(e * 14), (.95, .22, .24), 0, 0, .15) for e in (-1, 1)], *[(0, M @ at(-.42, e * .66, .42), (.40, .40, .36), 0, 1, .10) for e in (-1, 1)], (0, M @ at(-2.45, 0, .22), (.30, .26, .20), 0, 1, .08), *[(0, M @ at(.35, e * .95, .05), (.42, .25, .28), 0, 1, .10) for e in (-1, 1)]], h=.095, k=.2, tris=1100, mat="Bone", col=B, zcut=None)
    for e in (-1, 1): p.ball((-.42, e * .52, .42), .30, M, col=(34, 28, 26), mat="Dark"); T_([M @ V(.55, e * .72, -.55), M @ V(-.1, e * .70, -1.05), M @ V(-1.1, e * .48, -1.02), M @ V(-2.05, e * .28, -.86)], [.30, .27, .21, .18], 6)
    T_([M @ V(-2.05, -.28, -.86), M @ V(-2.35, 0, -.84), M @ V(-2.05, .28, -.86)], [.18, .20, .18], 6)
    for e in (-1, 1):
        for x, h, up in ((-2.15, .60, -1), (-1.65, .26, -1), (-1.3, .28, -1), (-.95, .30, -1), (-.6, .28, -1), (-2.05, .46, 1), (-1.5, .22, 1), (-1.15, .24, 1), (-.8, .24, 1)): y = e * (.36 if x < -1.8 else .46); z = -.50 if up < 0 else -.80; p.tube([M @ V(x, y, z - up * .08), M @ V(x - .05, y, z + up * h)], [.11 if h > .4 else .10, .02], sides=5, col=(214, 200, 164), mat="Bone", smooth=True)
    c = (112, 96, 88); N = at(-3.5, 0, 6.35) @ ry(62); n = 16; vs = [N @ V(math.cos(TAU * i / n) * r, math.sin(TAU * i / n) * r, z) for r, z in ((1.42, -.36), (1.42, .36), (1.24, .36), (1.24, -.36)) for i in range(n)]; p.raw("Iron", vs, [[k * n + i, k * n + (i + 1) % n, ((k + 1) % 4) * n + (i + 1) % n, ((k + 1) % 4) * n + i] for k in range(4) for i in range(n)], [c] * (4 * n), False)
    for i in range(7): a = TAU * i / 7 + .2; p.lathe([(.18, 0), (.10, .22), (0.001, .52)], N @ at(math.cos(a) * 1.4, math.sin(a) * 1.4, 0) @ rz(math.degrees(a)) @ ry(90), n=6, col=(140, 134, 130), mat="Iron")
    for i in range(6): q = V(-4.2 + .02 * i, -.55, 5.05 - i * .42); p.tube([q + (V(.15 * math.cos(t), 0, .26 * math.sin(t)) if i % 2 else V(0, .15 * math.cos(t), .26 * math.sin(t))) for t in [TAU * k / 8 for k in range(9)]], .065, sides=4, col=c, mat="Iron", caps=False)
@prop(335)
def FairyNest(p):  # 24 속 빈 통나무 굽이에 튼 요정 둥지(보랏빛 잎)
    import numpy as np
    U = p.R.uniform; C1 = mix(WB, (112, 98, 66), .5); q = [V(-5.6, -1.9, 1.35), V(-2.8, -1.0, 1.35), V(.2, -.1, 1.6), V(2.6, .5, 3.0), V(4.4, .9, 5.0), V(6.0, 1.1, 7.6)]; r = [1.85, 1.9, 1.95, 1.95, 1.85, 1.6]; P, Q = resample(q, r, .8)
    S = [(P, Q, C1), (*resample([V(3.6, .7, 5.0), V(2.8, .4, 6.6), V(3.0, .3, 7.8), V(2.5, .2, 8.8)], [.36, .26, .18, .04], .7), C1), (*resample([V(4.6, 1.4, 5.0), V(6.0, 1.8, 5.2), V(6.8, 2.0, 5.9)], [.42, .30, .12], .7), C1), (*resample([V(-3.4, -1.0, .8), V(-2.4, -2.6, .2), V(-1.4, -3.6, -.3)], [.5, .3, .08], .7), C1)]
    def mod(D, X, Y, Z): a = np.arctan2(Z - 1.35, Y + 1.9); e = -5.3 - .55 * np.tanh(3 * np.sin(a * 5 + .6)); t = 7.0 + .6 * np.tanh(3 * np.sin(np.arctan2(Y - 1.1, X - 5.4) * 4)); return np.maximum(np.maximum(D, (e - X) * .8), (Z - t) * .8 * (X > 3) - 9 * (X <= 3))
    sculpt(p, S, [(0, at(-.4, -.9, 3.7), (3.0, 2.9, 1.75), 0, 1, .12), (0, at(3.0, -.6, 5.2) @ ry(30), (1.7, 2.0, 2.3), 0, 1, .12)], h=.17, k=.22, tris=3000, col=C1, holes=[([V(-7.5, -2.5, 1.35), *q[1:5], V(7.0, 1.2, 9.4)], [1.45, 1.42, 1.42, 1.46, 1.38, 1.3])], mod=mod)
    N = at(-.4, -.85, 2.85) @ rx(7) @ ry(-4) @ Matrix.Scale(1.14, 4)
    for i in range(58):
        a0 = U(0, TAU); ln = U(1.2, 2.6); k = U(0, 1); R0 = lerp(1.55, 2.35, k ** .8) + U(-.12, .12); z = lerp(-.55, 1.0, k) + U(-.15, .15); w = U(-.35, .35); m = 7; pts = [N @ V(math.cos(a0 + ln * t) * (R0 + .16 * math.sin(t * 5 + i)), math.sin(a0 + ln * t) * (R0 + .16 * math.sin(t * 5 + i)) * .92, z + w * (t - .5) + .12 * math.sin(t * 6 + i)) for t in [j / (m - 1) for j in range(m)]]; p.tube(pts, [.03, .075, .09, .095, .09, .07, .02], sides=4, col=mix((118, 92, 112), (124, 102, 74), U(0, 1)), smooth=True, caps=False)
    p.ground_patch(1.9, -.55, col=(86, 62, 96), n=14, rings=3, mat="Cloth", m=N @ at(0, 0, .25))
    for a, z, l in ((.2, .7, 1.1), (1.1, .9, 1.0), (2.0, .85, 1.25), (2.9, .5, .95), (3.7, .1, 1.0), (4.5, -.2, 1.1), (5.2, 0, 1.0), (5.9, .3, 1.2), (4.1, .75, .9), (.7, -.1, .9)): d = DIR(a); leaf(p, N @ (d * 2.1 + V(0, 0, z)), N.to_3x3() @ (d * U(.4, 1.0) + V(U(-.4, .4), U(-.4, .4), U(-.2, .9))), N.to_3x3() @ V(U(-.3, .3), U(-.3, .3), 1), l, l * .52, (172, 96, 226), mat="Petal")
    for x, y in ((-2.6, -2.4), (-1.2, -2.7), (.6, -2.3), (1.9, -1.7), (-3.4, -1.7)): p.hang((x, y, 2.0), 1.7, n=5, col=(96, 98, 56), w=.26)


# ════════ 마녀의 오두막과 꽃밭 ════════
PLASTER, SHING, SHING_M = (196, 184, 158), (116, 98, 78), (92, 104, 62)
def shingles(p, L, W_, M, rows=11, w=2.0, moss=.3, col=SHING):  # 지붕널: x = 처마 방향, y = 물매(0 처마 → W_ 용마루). M = 물매 판의 자리
    h = W_ / rows
    for r in range(rows):
        x = -L / 2 - (w / 2 if r % 2 else 0)
        while x < L / 2 - .1:
            q = w * p.R.uniform(.72, 1.2); a, b = max(x, -L / 2), min(x + q, L / 2); x += q
            if b - a < .35: continue
            y0, y1 = h * r - .45 + p.R.uniform(-.16, .12), h * (r + 1) + .25; t = .2 * p.R.uniform(.8, 1.4); z0, z1 = .32 + p.R.uniform(0, .1), .06; g = .03
            v = [M @ V(*c) for c in ((a + g, y0, z0 - t), (b - g, y0 + p.R.uniform(-.06, .06), z0 - t), (b - g, y0, z0), (a + g, y0, z0), (b - g, y1, z1), (a + g, y1, z1), (b - g, y1, z1 - t), (a + g, y1, z1 - t))]; c = tint(mix(col, SHING_M, (p.R.random() < moss) * p.R.uniform(.4, .95)), p.R.uniform(.74, 1.14))
            p.raw("Shingle", v, [[0, 1, 2, 3], [3, 2, 4, 5], [1, 6, 4, 2], [0, 3, 5, 7]], [tint(c, .72), c, tint(c, .85), tint(c, .85)])
def beam(p, a, b, w, d=None, col=WOOD_D, M=Matrix(), mat="Wood", cuts=1, up="Z"):  # 두 점을 잇는 네모 들보
    a, b = Vector(a), Vector(b); v = b - a; q = M @ Matrix.Translation((a + b) / 2) @ v.to_track_quat("X", up).to_matrix().to_4x4(); p.chunk((v.length, w, d or w), q, cuts=cuts, depth=(.005, .03), bevel=.1, jit=.03, rough=0, col=tint(col, p.R.uniform(.88, 1.12)), mat=mat, base=False)
MATS.update(Shingle=.95, Pane=.2)


# 마녀의 오두막(시안 25 + 자리 6): 용마루는 X 방향, 문은 앞(-Y) 처마 밑 오른쪽(x=4.4), 왼쪽(-X)이 박공. 겉벽 두 장 · 지붕 · 안 · 문짝을 따로 만들어 한자리에 겹쳐 놓음. 안쪽 폭 24 · 깊이 17 · 벽 높이 10
HW, HD, HZ, HR, DX, DW, DH = 11.8, 10.2, 11.0, 24.0, 3.6, 5.6, 8.6; TIM = (92, 72, 54)
sag = lambda x: -1.7 * (1 - (x / 13.6) ** 2)
def roofz(x, y): t = min(1.0, max(0.0, (abs(y) + 0.0) / (HD + 2.4))); return lerp(HR + sag(x), HZ - 1.0 + sag(x) * .15, t) + .9 * math.sin(math.pi * t) * -.6
def brace(p, a, b, w=.75, M=Matrix(), y=-.35): post(p, V(a[0], y, a[1]), V(b[0], y, b[1]), w, .55, TIM, M)
def gable(p, s):  # 박공 쪽 벽(s=-1 왼쪽, +1 오른쪽)
    M = at(s * HW, 0, 0) @ rz(90 * s); cobbles(p, [(-HD, -.4), (HD, -.4), (HD, HZ - .5), (-HD, HZ - .5)], 62, M); g = [(-HD, HZ), (HD, HZ), (0, HR - .8 + sag(HW))]; p.raw("Plast", [M @ V(x, -.05, z) for x, z in g], [[0, 1, 2]], [(196, 186, 166)])
    post(p, V(-HD - .5, -.3, HZ), V(HD + .5, -.3, HZ), 1.15, 1.2, TIM, M); post(p, V(0, -.3, HZ + 7.2), V(0, -.3, HR - 1.8), .9, .7, TIM, M); [brace(p, (e * (HD - .4), HZ + .7), (e * .7, HR - 2.4), .95, M) for e in (-1, 1)]; [brace(p, (e * 4.9, HZ + .6), (e * 1.7, HZ + 4.4), .75, M) for e in (-1, 1)]; [brace(p, (e * (HD - .3), HZ - 4.6), (e * (HD - 3.9), HZ - .4), .85, M, -.5) for e in (-1, 1)]
    p.raw("Dark", [M @ V(x, -.12, z) for x, z in ((-1.05, HZ + 3.6), (1.05, HZ + 3.6), (1.05, HZ + 6.8), (-1.05, HZ + 6.8))], [[0, 1, 2, 3]], [(24, 20, 20)]); [post(p, V(*a, -.45) if False else V(a[0], -.45, a[1]), V(b[0], -.45, b[1]), .55, .6, TIM, M) for a, b in (((-1.6, HZ + 3.3), (1.6, HZ + 3.3)), ((-1.7, HZ + 7.1), (1.7, HZ + 7.1)), ((-1.3, HZ + 3.4), (-1.3, HZ + 7.0)), ((1.3, HZ + 3.4), (1.3, HZ + 7.0)), ((-.9, HZ + .6), (-.9, HZ + 3.2)), ((.9, HZ + .6), (.9, HZ + 3.2)))]
@prop(341)
def HouseFront(p):  # 앞벽(문 자리)과 왼쪽 박공
    gable(p, -1); M = at(0, -HD, 0); c0 = lambda x, z: abs(x - DX) < DW / 2 + .9 and z < DH + 1.2; cobbles(p, [(-HW, -.4), (DX - DW / 2 - .5, -.4), (DX - DW / 2 - .5, HZ - .5), (-HW, HZ - .5)], 58, M); cobbles(p, [(DX + DW / 2 + .5, -.4), (HW, -.4), (HW, HZ - .5), (DX + DW / 2 + .5, HZ - .5)], 22, M); cobbles(p, [(DX - DW / 2 - .5, DH + .9), (DX + DW / 2 + .5, DH + .9), (DX + DW / 2 + .5, HZ - .4), (DX - DW / 2 - .5, HZ - .4)], 5, M)
    for x in (-HW, HW): post(p, V(x, -HD, -.4), V(x, -HD, HZ + .5), 1.7, 1.7, TIM, bow=.16 * (1 if x > 0 else -1))
    post(p, V(-HW - .6, -HD - .3, HZ), V(HW + .6, -HD - .3, HZ), 1.1, 1.1, TIM); [brace(p, (e * (HW - .6), HZ - 4.4), (e * (HW - 4.0), HZ - .4), .85, M, -.5) for e in (-1, 1)]; [post(p, V(DX + e * (DW / 2 + .35), -.42, -.3), V(DX + e * (DW / 2 + .35), -.42, DH + .6), .95, 1.5, TIM, M) for e in (-1, 1)]; post(p, V(DX - DW / 2 - 1.2, -.55, DH + .7), V(DX + DW / 2 + 1.2, -.55, DH + .7), 1.15, 1.6, TIM, M); post(p, V(-HW + .6, -.42, 4.2), V(DX - DW / 2 - .8, -.42, 4.2), .7, .6, TIM, M)
    prism(p, [(DX - 2.6, -HD - 3.2), (DX + 1.4, -HD - 3.6), (DX + 3.1, -HD - 2.6), (DX + 2.6, -HD - .7), (DX - 2.8, -HD - .8)], -.4, .42, .14); prism(p, [(DX + .6, -HD - 5.0), (DX + 3.0, -HD - 5.4), (DX + 4.0, -HD - 4.0), (DX + 1.8, -HD - 3.7)], -.4, .28, .12)
@prop(342)
def HouseBack(p):  # 뒷벽(창 하나)과 오른쪽 박공
    gable(p, 1); M = at(0, HD, 0) @ rz(180); W_ = -6.0  # 뒤에서 본 가로(창 가운데) = 안에서 볼 때 오른쪽
    for a, b, z0, z1, n in ((-HW, W_ - 2.0, -.4, HZ - .5, 24), (W_ + 2.0, HW, -.4, HZ - .5, 66), (W_ - 2.0, W_ + 2.0, -.4, 3.6, 8), (W_ - 2.0, W_ + 2.0, 8.2, HZ - .5, 4)): cobbles(p, [(a, z0), (b, z0), (b, z1), (a, z1)], n, M)
    for x in (-HW, HW): post(p, V(x, HD, -.4), V(x, HD, HZ + .5), 1.7, 1.7, TIM, bow=.16 * (1 if x > 0 else -1))
    post(p, V(-HW - .6, HD + .3, HZ), V(HW + .6, HD + .3, HZ), 1.1, 1.1, TIM); [brace(p, (e * (HW - .6), HZ - 4.4), (e * (HW - 4.0), HZ - .4), .85, M, -.5) for e in (-1, 1)]; [post(p, V(a[0], -.3, a[1]), V(b[0], -.3, b[1]), .75, 1.6, TIM, M) for a, b in (((W_ - 2.5, 3.5), (W_ + 2.5, 3.5)), ((W_ - 2.5, 8.3), (W_ + 2.5, 8.3)), ((W_ - 1.9, 3.6), (W_ - 1.9, 8.2)), ((W_ + 1.9, 3.6), (W_ + 1.9, 8.2)))]; [post(p, V(a[0], 0, a[1]), V(b[0], 0, b[1]), .28, .3, TIM, M) for a, b in (((W_, 3.8), (W_, 8.1)), ((W_ - 1.6, 5.9), (W_ + 1.6, 5.9)))]
def shingle(p, x, y0, y1, w, s, f, c, lift=0.0):  # 지붕널 한 장. f(x, y) = 지붕 높이
    a, b, e = x - w / 2, x + w / 2, p.R.uniform(-.28, .28); tl = p.R.uniform(-.10, .10); T_ = lambda q, y, h: V(q, s * y, f(q, y) + h); vs = [T_(a, y0, .06 + lift), T_(b, y0, .06 + lift), T_(b, y1 + e + tl, .52 + lift), T_(a, y1 + e - tl, .46 + lift), T_(a, y1 + e - tl, .16 + lift), T_(b, y1 + e + tl, .18 + lift)]; fs = [[0, 1, 2, 3], [3, 2, 5, 4], [0, 3, 4], [1, 5, 2]]
    if (vs[1] - vs[0]).cross(vs[2] - vs[0]).z < 0: fs = [q[::-1] for q in fs]  # 겉이 위를 보게(한 번만: 예전에는 뒤쪽 지붕이 두 번 뒤집혀 게임에서 뚫려 보였음)
    p.raw("Shingle", vs, fs, [c, tint(c, .8), tint(c, .7), tint(c, .7)])
@prop(343, False)
def HouseRoof(p):  # 지붕널 · 휜 용마루 · 지붕창 · 굴뚝
    U = p.R.uniform; C1 = (92, 90, 84); RX, RY = HW + 1.9, HD + 2.4; rows = 8; dm = lambda x, y, s: False
    for s in (-1, 1):
        for r in range(rows):
            y0, y1 = RY * r / rows - .25, RY * (r + 1) / rows + .55; x = -RX - (.9 if r % 2 else 0)
            while x < RX - .3:
                w = U(1.7, 2.9); a, b = max(-RX + U(-.25, .25), x), min(RX + U(-.25, .25), x + w); x += w
                if b - a > .5 and not dm((a + b) / 2, (y0 + y1) / 2, s): shingle(p, (a + b) / 2, max(0, y0), y1, (b - a) * 1.01, s, roofz, mix(C1, (98, 104, 62), U(0, .55) if U(0, 1) < .45 else 0) if U(0, 1) > .12 else tint(C1, .72), U(-.03, .05))
        for e in (-1, 1): q = [V(e * (RX - .1), s * RY * t, roofz(e * RX, RY * t) - .55) for t in (0, .25, .5, .75, 1.03)]; [post(p, q[i], q[i + 1], .95, .8, TIM) for i in range(4)]
    q = [V(x, 0, HR + sag(x) + .55) for x in (-RX - 1.3, -8, -2.7, 2.7, 8, RX + 1.0)]; [post(p, q[i], q[i + 1], 1.25, 1.15, TIM) for i in range(5)]
    for s in (-1, 1):  # 지붕 밑면
        g = [(x, y) for x in (-RX, -5, 5, RX) for y in (0, RY * .5, RY)]; vs = [V(x, s * y, roofz(x, y) - .12) for x, y in g]; f = [[i * 3 + j, i * 3 + j + 1, i * 3 + j + 4, i * 3 + j + 3] for i in range(3) for j in range(2)]; f = f if (vs[1] - vs[0]).cross(vs[4] - vs[0]).z < 0 else [k[::-1] for k in f]; p.raw("Wood", vs, f, [(86, 66, 50)] * 6)
    dx, yf = DX + 1.0, 9.3; zb = roofz(dx, yf) + .5; wz, top = zb + 3.9, zb + 7.6; sl = (top - wz) / 2.7; p.raw("Plast", [V(dx + x, -yf, z) for x, z in ((-2.7, zb - .6), (2.7, zb - .6), (2.7, wz), (0, top), (-2.7, wz))], [[0, 1, 2, 3, 4]], [(196, 186, 166)]); [p.raw("Plast", [V(dx + e * 2.7, -yf, zb - .9), V(dx + e * 2.7, -yf, wz), V(dx + e * 2.7, -yf + 5, wz), V(dx + e * 2.7, -yf + 5, zb)], [[0, 1, 2, 3] if e < 0 else [3, 2, 1, 0]], [(180, 170, 150)]) for e in (-1, 1)]
    [post(p, V(dx + e * 2.6, -yf - .15, zb - .8), V(dx + e * 2.6, -yf - .15, wz + .2), .65, .65, TIM) for e in (-1, 1)]; [post(p, V(dx + e * 3.6, -yf - .7, wz - .95 * sl + .1), V(dx, -yf - .7, top + .25), .6, .6, TIM) for e in (-1, 1)]; post(p, V(dx - 2.7, -yf - .12, wz), V(dx + 2.7, -yf - .12, wz), .5, .5, TIM); p.raw("Dark", [V(dx + x, -yf - .06, zb + z) for x, z in ((-.95, .5), (.95, .5), (.95, 2.9), (-.95, 2.9))], [[0, 1, 2, 3]], [(22, 19, 20)]); [post(p, V(dx + a, -yf - .25, zb + b), V(dx + c, -yf - .25, zb + d), .4, .42, TIM) for a, b, c, d in ((-1.3, .4, 1.3, .4), (-1.3, 3.0, 1.3, 3.0), (-1.1, .4, -1.1, 3.0), (1.1, .4, 1.1, 3.0), (0, .5, 0, 2.9))]
    for e in (-1, 1):
        for r in range(4):
            y = -yf - 1.1
            while y < -1.0:
                w = U(1.3, 2.0); d0, d1 = 3.8 * r / 4, 3.8 * (r + 1) / 4 + .35; h = lambda q: top + .1 - sl * q; ya, yb = y, y + w * .97; y += w
                if h((d0 + d1) / 2) < roofz(dx + e * d0, (ya + yb) / 2) - .3: continue
                ve = [V(dx + e * a_, b_, h(a_) + c_) for a_, b_, c_ in ((d0, ya, .1), (d0, yb, .1), (d1, yb, .48), (d1 + U(-.12, .15), ya, .45), (d1, ya, .16), (d1, yb, .16))]; c = mix(C1, (98, 104, 62), U(0, .5)); f = [[0, 1, 2, 3], [3, 2, 5, 4], [0, 3, 4], [1, 5, 2]]; f = f if (ve[1] - ve[0]).cross(ve[2] - ve[0]).z > 0 else [q_[::-1] for q_ in f]; p.raw("Shingle", ve, f, [c, tint(c, .8), tint(c, .7), tint(c, .7)])
    post(p, V(dx, -yf - 1.5, top + .45), V(dx, -1.6, top + .55), .75, .65, TIM); X0, Y0 = 1.6, 3.4; z = roofz(X0, Y0) - 2.8; n0 = len(p.d["Rock"]["v"]) if "Rock" in p.d else 0
    for k in range(6):
        for a in range(4): M = at(X0, Y0, z) @ rz(90 * a); [p.chunk((w, 1.0, 1.62), M @ at(x, -1.35, .8), cuts=5, depth=(.03, .12), bevel=.14, rough=.3, base=False, col=tint(ROCK, U(.82, 1.08))) for x, w in ((-.75 + .3 * (k % 2), 1.75 - .5 * (k % 2)), (1.0 + .1 * (k % 2), 1.6))]
        z += 1.6
    [p.chunk((4.5, 1.3, .8), at(X0, Y0, z + .3) @ rz(90 * a) @ at(0, -1.6, 0), cuts=4, bevel=.18, rough=.3, base=False, col=ROCK_L) for a in range(4)]; p.raw("Dark", [V(X0 + a, Y0 + b, z - .2) for a, b in ((-1.1, -1.1), (1.1, -1.1), (1.1, 1.1), (-1.1, 1.1))], [[0, 1, 2, 3]], [DARK])
    for i, v in enumerate(p.d["Rock"]["v"][n0:]): v.z = max(v.z, roofz(v.x, v.y) + .03 + .01 * (i * 7 % 5))  # 지붕 밑으로 내려온 굴뚝 밑동은 지붕면까지 눌러 집 안에서 안 보이게
@prop(344)
def HouseInside(p):  # 회벽 · 흙바닥 · 서까래와 들보 · 벽 선반
    U = p.R.uniform; w, d = HW - .7, HD - .7; W2 = 6.0; PL = (176, 156, 124); lo = lambda x, z: V(x, z)
    def wall(M, x0, x1, z1, hole=None, top=None):
        xs = [x0, x1] if not hole else [x0, hole[0], hole[1], x1]
        for i in range(len(xs) - 1):
            zs = [(0, z1)] if not hole or i != 1 else [(0, hole[2]), (hole[3], z1)]
            for a, b in zs:
                if b - a > .05: n = max(1, int((xs[i + 1] - xs[i]) / 5)); [p.raw("Plast", [M @ V(lerp(xs[i], xs[i + 1], k / n), 0, a), M @ V(lerp(xs[i], xs[i + 1], (k + 1) / n), 0, a), M @ V(lerp(xs[i], xs[i + 1], (k + 1) / n), 0, b), M @ V(lerp(xs[i], xs[i + 1], k / n), 0, b)], [[0, 1, 2, 3]], [PL]) for k in range(n)]
    wall(at(0, d, 0), -w, w, HZ, (W2 - 1.85, W2 + 1.85, 3.7, 8.1)); wall(at(0, -d, 0) @ rz(180), -w, w, HZ, (-DX - DW / 2, -DX + DW / 2, 0, DH + .2)); wall(at(-w, 0, 0) @ rz(90), -d, d, HZ); wall(at(w, 0, 0) @ rz(-90), -d, d, HZ)
    for s in (-1, 1): p.raw("Plast", [V(s * w, -d, HZ), V(s * w, d, HZ), V(s * w, 0, HR + sag(w) - 1.0)], [[2, 1, 0] if s > 0 else [0, 1, 2]], [PL]); [post(p, V(s * (w - .1), e, 0), V(s * (w - .1), e, HZ), .9, .5, TIM) for e in (-d + .4, 0, d - .4)]; post(p, V(s * (w - .15), -d, HZ - .2), V(s * (w - .15), d, HZ - .2), .9, .6, TIM)
    [post(p, V(x, e * (d - .1), 0), V(x, e * (d - .1), HZ), .9, .5, TIM) for x in (-w + .5, w - .5) for e in (-1, 1)]; [post(p, V(-w, e * (d - .15), HZ - .1), V(w, e * (d - .15), HZ - .1), 1.0, .7, TIM) for e in (-1, 1)]; [post(p, V(a, d - .15, 0), V(a, d - .15, HZ), .8, .5, TIM) for a in (3.2, 8.8)]; post(p, V(3.2, d - .2, 3.2), V(8.8, d - .2, 3.2), .6, .9, TIM); post(p, V(3.2, d - .2, 8.5), V(8.8, d - .2, 8.5), .6, .7, TIM)
    for x in (-6.8, 0, 6.8): post(p, V(x, -d, HZ + .2), V(x, d, HZ + .2), 1.15, 1.25, TIM, bow=.2)
    for s in (-1, 1):
        for x in (-10, -6, -2, 2, 6, 10): post(p, V(x, s * .3, roofz(x, .3) - .8), V(x, s * (d + .5), roofz(x, d + .5) - .7), .55, .6, TIM)
    for x0, x1, y, z, M in ((-10.2, -7.0, d - .75, 5.6, Matrix()), (-10.2, -7.0, d - .75, 7.6, Matrix())): post(p, V(x0, y, z), V(x1, y, z), 1.3, .22, TIM); [jar(p, x, y, z + .11, r, h, c, cork=True) for x, r, h, c in ((x0 + .6, .30, .85, (120, 88, 62)), (x0 + 1.4, .26, 1.05, (88, 104, 92)), (x0 + 2.3, .34, .75, (132, 70, 52)))]
@prop(346)
def HouseFloor(p):  # 다진 흙바닥과 박힌 돌
    U = p.R.uniform; w, d = HW - .7, HD - .7
    n = 12; g = [[V(lerp(-w, w, i / n), lerp(-d, d, j / 8), .10 * noise.noise(V(i * .9, j * .9, 1)) * (0 < i < n and 0 < j < 8)) for j in range(9)] for i in range(n + 1)]; p.raw("Dirt", [q for r in g for q in r], [[i * 9 + j, (i + 1) * 9 + j, (i + 1) * 9 + j + 1, i * 9 + j + 1] for i in range(n) for j in range(8)], [(122, 98, 72)] * (n * 8), True)
    for q, r in (((DX, -6.4), 1.9), ((DX - 2.8, -3.6), 1.5), ((DX - 5.8, -5.6), 1.3), ((-1.6, 2.4), 1.7), ((-8.6, -5.8), 1.4), ((9.0, 1.4), 1.3), ((1.4, .2), 1.2)): prism(p, [(q[0] + math.cos(t) * r * U(.8, 1.1), q[1] + math.sin(t) * r * U(.65, .9)) for t in [TAU * k / 7 for k in range(7)]], -.2, .14, .10, tint(ROCK, .9))
@prop(345)
def WitchDoor(p):  # 널빤지 문짝(폭 5.5, 높이 8.3). 돌쩌귀 = 왼쪽 끝(x=0), 앞 = -Y
    for i in range(5): p.chunk((1.08, .42, 8.3 + p.R.uniform(-.08, .02)), at(.55 + i * 1.09, 0, 4.15), cuts=3, depth=(.005, .02), bevel=.12, rough=0, jit=.01, front=True, base=False, col=tint((104, 82, 60), p.R.uniform(.85, 1.1)), mat="Wood")
    for z in (1.5, 6.7): p.chunk((5.2, .22, .85), at(2.75, -.28, z), cuts=2, bevel=.14, rough=0, base=False, col=(84, 66, 50), mat="Wood"); strip(p, [(.1, z), (3.9, z), (4.4, z)], .42, .10, -.40, col=(72, 66, 66), mat="Iron"); [p.ball((x, -.52, z), .11, col=(96, 90, 90), mat="Iron") for x in (.6, 1.7, 2.8, 3.9)]
    p.ball((4.6, -.3, 4.3), .24, col=(72, 66, 66), mat="Iron"); p.tube([V(4.6 + .42 * math.cos(t), -.42, 3.95 + .42 * math.sin(t)) for t in [TAU * i / 10 for i in range(11)]], .08, sides=5, col=(84, 78, 78), mat="Iron", caps=False)


def head(p, c, n, r, k, col, cen, cup=.15):  # 꽃송이: 꽃잎 k 장
    c, n = Vector(c), Vector(n).normalized(); a = n.cross(V(.3, .5, .1)).normalized(); b = n.cross(a); o = p.R.uniform(0, 6); vs = [c + n * .03]; f = []
    for i in range(k):
        for da, rr, h in ((-.36, .72, cup * .6), (0, 1.0, cup), (.36, .72, cup * .6)): t = o + TAU * i / k + da * TAU / k; vs.append(c + (a * math.cos(t) + b * math.sin(t)) * r * rr + n * r * h)
    for i in range(k): j = 1 + i * 3; f += [[0, j, j + 1], [0, j + 1, j + 2], [0, j + 1, j], [0, j + 2, j + 1]]
    p.raw("Petal", vs, f, [tint(col, p.R.uniform(.9, 1.08))] * 2 * k + [tint(col, .8)] * 0 if False else [col, col, tint(col, .72), tint(col, .72)] * k); q = [c + (a * math.cos(t) + b * math.sin(t)) * r * .24 + n * .02 for t in [TAU * i / 5 for i in range(5)]]; p.raw("Petal", q + [c + n * r * .22], [[i, (i + 1) % 5, 5] for i in range(5)] if (q[1] - q[0]).cross(q[2] - q[0]).dot(n) > 0 else [[(i + 1) % 5, i, 5] for i in range(5)], [cen] * 5)
def blade(p, b, d, h, w, col, bend=.6):  # 넓은 풀잎 한 장(양면)
    b, d = Vector(b), Vector(d); s_ = V(-d.y, d.x, 0).normalized() * w / 2; q = [b, b + V(0, 0, h * .5) + d * h * bend * .25, b + V(0, 0, h * .85) + d * h * bend * .62, b + V(0, 0, h * .92) + d * h * bend]; vs = [q[0] - s_ * .5, q[0] + s_ * .5, q[1] + s_, q[1] - s_, q[2] + s_ * .7, q[2] - s_ * .7, q[3]]; f = [[0, 1, 2, 3], [3, 2, 4, 5], [5, 4, 6]]; p.raw("Leaf", vs, f + [g[::-1] for g in f], [col] * 6)
    if "pc" in p.__dict__: L = h * (1 + bend * .3); import numpy as np; p.pc[-1].update(g=np.array([(-L / 2, -w / 4, 0), (-L / 2, w / 4, 0), (0, w / 2, 0), (0, -w / 2, 0), (L * .35, w * .35, 0), (L * .35, -w * .35, 0), (L / 2, 0, 0)], np.float32), dim=(L, w, .01), R=w / 2)
def meadow(p, R, nf, nl, cols, h=(1.0, 2.1), soil=True):  # 꽃이 빽빽한 한 무더기
    U = p.R.uniform; G = ((86, 118, 54), (102, 134, 62), (74, 104, 52)); soil and (p.ground_patch(R * 1.10, .22, col=(66, 56, 42), n=17, rings=2, squash=.85), p.ground_patch(R * .98, .44, col=(66, 88, 42), n=17, rings=3, squash=.85, mat="Moss"))
    for i in range(nl): a = i * 2.4; r = R * .92 * math.sqrt((i + .5) / nl); c = V(math.cos(a) * r, math.sin(a) * r * .85, .16); g = p.R.choice(G); [blade(p, c, DIR(a + U(-1, 1) + TAU * k / 5), U(.8, 1.5), U(.34, .54), tint(g, U(.85, 1.2)), U(.45, 1.05)) for k in range(5)]
    for i in range(nf):
        a = i * 2.4 + U(-.3, .3); r = R * .88 * math.sqrt((i + .5) / nf); b = V(math.cos(a) * r, math.sin(a) * r * .85, .2); H = lerp(h[1], h[0], r / R) * U(.72, 1.2); t = b + DIR(a) * U(0, .35) + V(U(-.12, .12), U(-.12, .12), H); p.tube([b, b.lerp(t, .5) + V(U(-.06, .06), U(-.06, .06), 0), t], [.045, .04, .03], sides=3, col=(84, 110, 52), mat="Leaf", caps=False); kind = p.R.choice(cols); n = (DIR(a) * U(.2, .75) + V(U(-.3, .3), U(-.45, .1), 1)).normalized()
        if kind == "d": head(p, t, n, U(.25, .33), 7, (238, 236, 228), (232, 178, 52), .08)
        elif kind == "y": head(p, t, n, U(.22, .31), 5, (238, 192, 56), (206, 140, 34), .30)
        elif kind == "v": head(p, t, n, U(.23, .32), 5, (140, 108, 212), (226, 198, 110), .18)
        elif kind == "r": head(p, t, n, U(.22, .30), 5, (212, 92, 86), (240, 206, 120), .2)
        else: [head(p, t - V(0, 0, k * .24) + DIR(k * 2.1) * .12, DIR(k * 2.1) + V(0, 0, .4), .17, 4, (150, 122, 220), (200, 180, 230)) for k in range(5)]
@prop(342)
def FlowerA(p): meadow(p, 3.4, 48, 34, "ddyyvvs")  # 26 들꽃 무더기(흰 · 노랑 · 보라)
@prop(343)
def FlowerB(p): meadow(p, 2.6, 28, 21, "ddyvr", (.8, 1.7))  # 작은 것(붉은 꽃 섞임)
@prop(344)
def FlowerC(p): meadow(p, 1.9, 14, 12, "dyv", (.7, 1.4), False)  # 풀 위에 흩어 놓는 것


@prop(345)
def GardenFence(p):  # 28 나무 울타리 한 칸(길이 9)
    for x, l in ((-4.4, 3), (4.4, -3)): p.chunk((.85, .8, 4.6), at(x, 0, 2.0) @ ry(l), cuts=3, depth=(.02, .1), bevel=.12, jit=.05, rough=0, col=tint(WOOD, p.R.uniform(.85, 1)), mat="Wood", base=False)
    for z, w in ((1.5, .25), (3.1, -.2)): q = [V(-5.0, -.32, z + w * .4), V(-1.6, -.4, z - w), V(1.7, -.36, z + w * .8), V(5.0, -.3, z - w * .3)]; P, R_ = resample(q, [.26, .24, .25, .2], 1.7); p.tube(P, R_, sides=5, col=tint(WOOD, p.R.uniform(.8, 1.05)), rough=.14)
    p.tuft((-4.2, -.4, 0), 7, 1.3, col=(98, 122, 58)); p.tuft((4.0, .3, 0), 6, 1.1, col=(98, 122, 58))
@prop(346)
def GardenGate(p):  # 28 낮은 문짝(폭 5)
    for x in (-3, 3): p.chunk((.95, .9, 5.4), at(x, 0, 2.4), cuts=3, depth=(.02, .1), bevel=.12, jit=.05, rough=0, col=WOOD, mat="Wood", base=False); p.chunk((1.2, 1.15, .4), at(x, 0, 5.2), cuts=2, bevel=.14, rough=0, col=WOOD_L, mat="Wood", base=False)
    M = at(-2.5, -.1, 0) @ rz(-62); [p.chunk((.62, .3, 3.2 + .4 * math.sin(i)), M @ at(.4 + i * .82, 0, 2.2), cuts=2, depth=(.02, .1), bevel=.12, rough=0, jit=.05, col=tint(WOOD, p.R.uniform(.82, 1.1)), mat="Wood", base=False) for i in range(6)]; [beam(p, V(.1, .3, z), V(4.8, .3, z), .5, .28, WOOD_D, M) for z in (1.3, 3.0)]; beam(p, V(.3, .32, 1.3), V(4.6, .32, 3.0), .42, .24, WOOD_D, M)
@prop(347)
def GardenWell(p):  # 29 지붕 있는 우물: 막돌 통 · 기둥 둘 · 도르래 축과 손잡이 · 테 위의 두레박 · 널지붕
    U = p.R.uniform; R0 = 3.15; cir = TAU * R0; wr = lambda x, z, d: DIR(x / R0) * (R0 + d) + V(0, 0, z); cobbles(p, [(0, -.4), (cir, -.4), (cir, 3.3), (0, 3.3)], 46, wrap=wr, back=False, rel=.40, gap=.07); p.lathe([(R0, -.5), (R0, 3.4)], n=24, col=(96, 90, 84), mat="Dirt"); p.lathe([(2.3, 3.6), (2.3, .3)][::-1], n=20, col=(58, 54, 54), mat="Dirt") if False else None
    for i in range(11): a0, a1 = TAU * i / 11, TAU * (i + 1) / 11; wedge(p, 2.25, 3.75 + U(-.12, .1), a0, a1, 3.2, 4.35 + U(-.1, .1), tint(ROCK, U(.84, 1.08)), bev=.24)
    n = 20; vs = [V(math.cos(TAU * i / n) * 2.3, math.sin(TAU * i / n) * 2.3, z) for z in (4.1, .6) for i in range(n)]; p.raw("Rock", vs, [[i, n + i, n + (i + 1) % n, (i + 1) % n] for i in range(n)], [tint(ROCK_D, .8)] * n); p.raw("Water", [V(math.cos(TAU * i / n) * 2.3, math.sin(TAU * i / n) * 2.3, 1.7) for i in range(n)], [list(range(n))], [(34, 52, 58)])
    T1 = (98, 78, 58)
    for e in (-1, 1): post(p, V(e * 3.55, 0, -.4), V(e * 3.45, 0, 11.6), 1.05, 1.05, T1, bow=e * .12); [post(p, V(e * 3.4, g * .3, 9.6), V(e * 3.4, g * 2.3, 11.1), .5, .45, T1) for g in (-1, 1)]; post(p, V(e * 3.3, -.1, 9.8), V(e * 2.0, -.1, 11.4), .5, .45, T1); post(p, V(e * 4.0, -3.5, 10.7), V(e * 4.0, 0, 14.4), .55, .5, T1); post(p, V(e * 4.0, 3.5, 10.7), V(e * 4.0, 0, 14.4), .55, .5, T1); post(p, V(e * 3.9, -2.9, 11.3), V(e * 3.9, 2.9, 11.3), .7, .6, T1)
    post(p, V(-5.2, 0, 14.9), V(5.2, 0, 14.8), .85, .8, T1)
    for s_ in (-1, 1):
        x = -5.0
        while x < 4.7: w = U(1.0, 1.55); a, b = x, min(5.0, x + w); x += w; e = U(-.35, .3); c = (a + b) / 2; q0, q1 = V(c, s_ * .15, 14.75 + U(-.05, .05)), V(c + U(-.06, .06), s_ * (4.5 + e * .7), 10.0 - e * .7); post(p, q0, q1, (b - a) * .97, .32, tint((112, 90, 66), U(.8, 1.12)), roll=0)
    p.tube([V(-3.9, 0, 8.4), V(4.9, 0, 8.4)], .30, sides=8, col=T1, cap=(150, 122, 90)); p.lathe([(.30, -1.4), (.66, -1.3), (.72, -.5), (.70, .5), (.66, 1.3), (.30, 1.4)], at(-.2, 0, 8.4) @ ry(90), n=10, col=tint(T1, 1.05), mat="Wood"); p.rope([V(-1.1 + t / TAU * .33, .84 * math.cos(t), 8.4 + .84 * math.sin(t)) for t in [TAU * 5.4 * i / 54 for i in range(55)]], .13, sides=5); p.rope([V(.65, -.8, 8.3), V(.6, -.6, 5.6), V(.55, -.4, 2.0)], .11, sides=5)
    p.tube([V(4.9, 0, 8.4), V(5.35, 0, 8.4), V(5.4, -.1, 6.7), V(5.9, -.1, 6.7), V(6.9, -.1, 6.7)], [.17, .17, .16, .15, .2], sides=6, col=(96, 92, 94), mat="Iron"); p.tube([V(5.95, -.1, 6.7), V(7.1, -.1, 6.7)], .24, sides=7, col=tint(T1, 1.2), cap=(150, 122, 90))
    M = at(2.0, -2.35, 4.35) @ rx(-6); p.lathe([(0.001, .1), (.72, .06), (.80, .1), (.98, 1.75), (.86, 1.75), (.74, .5), (0.001, .5)], M, n=12, col=(124, 78, 52), mat="Wood"); [p.lathe([(r, z), (r + .05, z + .02), (r + .06, z + .2), (r + .02, z + .22)], M, n=12, col=(110, 108, 110), mat="Iron") for r, z in ((.82, .35), (.93, 1.2))]; p.tube([M @ V(.98 * math.cos(t), -.35 * math.sin(t) - .2, 1.6 - .75 * math.sin(t)) for t in [math.pi * i / 9 for i in range(10)]], .07, sides=5, col=(110, 108, 110), mat="Iron"); [p.tuft((math.cos(a) * 3.8, math.sin(a) * 3.8, 0), 8, 1.1, col=(78, 96, 50)) for a in (.8, 2.4, 3.6, 5.0, 5.7)]
@prop(348)
def BenchApples(p):  # 30 사과 바구니가 놓인 긴 의자
    [plank(p, V(-3.6, y, 2.3), V(3.6, y, 2.3), .95, .32) for y in (-.95, .05, 1.0)]; [plank(p, V(-3.6, 1.62 + .1 * k, 3.3 + k * .95), V(3.6, 1.62 + .1 * k, 3.3 + k * .95), .24, .8) for k in range(2)]; [(p.stick(V(x, -1.0, -.1), V(x, -.95, 2.2), .3, col=WOOD_D), beam(p, V(x, 1.4, -.1), V(x, 1.85, 4.8), .5, .5, WOOD_D)) for x in (-3.0, 3.0)]
    M = at(-1.7, -.1, 2.5); prof = [(.7, 0), (1.0, .35), (1.15, .8), (1.2, 1.1), (1.1, 1.1), (1.0, .7), (0.001, .6)]; p.lathe(prof, M, n=14, col=(150, 116, 70), mat="Rope", rough=.08); [p.tube([M @ V(math.cos(t) * r, math.sin(t) * r, z) for t in [TAU * i / 14 for i in range(15)]], .07, sides=4, col=(122, 92, 54), mat="Rope", caps=False) for r, z in ((.95, .3), (1.12, .7), (1.22, 1.1))]; p.tube([M @ V(1.15 * math.cos(t), 0, 1.0 + 1.25 * math.sin(t)) for t in [math.pi * i / 8 for i in range(9)]], .1, sides=5, col=(122, 92, 54), mat="Rope")
    [p.ball((-1.7 + x, -.1 + y, 2.5 + z), .36, col=c, mat="Petal", sub=2, squash=(1, 1, .9)) for x, y, z, c in ((-.45, -.35, 1.05, (176, 52, 44)), (.35, -.45, 1.05, (150, 160, 60)), (.5, .35, 1.05, (182, 60, 46)), (-.35, .4, 1.05, (168, 48, 42)), (0, 0, 1.35, (190, 74, 48)))]


# ════════ 오두막 살림 ════════
@prop(351)
def Hearth(p):  # 31 막돌 벽난로(폭 11, 높이 17). 뒤(+Y)가 벽. 불자리 = (0, -0.6, 1.3)
    U = p.R.uniform; C0 = ROCK
    for e in (-1, 1): x0, x1 = sorted((e * 3.0, e * 5.5)); cobbles(p, [(x0, 0), (x1, 0), (x1, 6.9), (x0, 6.9)], 10, at(0, -2.0, 0), rel=.5, gap=.06); cobbles(p, [(-2.1, 0), (2.4, 0), (2.4, 6.9), (-2.1, 6.9)], 15, at(e * 5.4, 0, 0) @ rz(90 * e), rel=.45, gap=.06) if e > 0 else cobbles(p, [(-2.4, 0), (2.1, 0), (2.1, 6.9), (-2.4, 6.9)], 15, at(e * 5.4, 0, 0) @ rz(90 * e), rel=.45, gap=.06); cobbles(p, [(-2.0, .6), (2.0, .6), (2.0, 6.9), (-2.0, 6.9)], 12, at(e * 3.0, 0, 0) @ rz(-90 * e), rel=.35, gap=.06)
    cobbles(p, [(-3, .6), (3, .6), (3, 6.9), (-3, 6.9)], 20, at(0, 1.9, 0), rel=.25, gap=.06); post(p, V(-6.0, -1.5, 7.55), V(6.0, -1.5, 7.55), 1.5, 2.0, (112, 88, 64)); k = lambda z: min(1, max(0, (z - 8.3) / 4.4))
    cobbles(p, [(-5.2, 8.3), (5.2, 8.3), (3.2, 12.7), (3.2, 17), (-3.2, 17), (-3.2, 12.7)][:0] or [(-5.2, 8.3), (5.2, 8.3), (3.2, 12.7), (-3.2, 12.7)], 18, wrap=lambda x, z, d: V(x, lerp(-2.0, -1.0, k(z)) - d, z + d * .2), rel=.5, gap=.06); cobbles(p, [(-3.2, 12.8), (3.2, 12.8), (3.2, 17), (-3.2, 17)], 11, wrap=lambda x, z, d: V(x, -1.0 - d, z), rel=.5, gap=.06)
    for e in (-1, 1): f = lambda x, z, d, e=e: V(e * (lerp(5.2, 3.2, k(z)) + d), x, z + d * .3 * (z < 12.7)); cobbles(p, [(-2.0, 8.3), (2.4, 8.3), (2.4, 12.7), (-1.0, 12.7)], 10, wrap=f, rel=.45, gap=.06); cobbles(p, [(-1.0, 12.8), (2.4, 12.8), (2.4, 17), (-1.0, 17)], 8, wrap=f, rel=.45, gap=.06)
    n = 7
    for i in range(n): a0, a1 = math.pi + math.pi * i / n, math.pi + math.pi * (i + 1) / n; wedge(p, 3.3, 5.3 + U(-.25, .25), a0, a1, -.3, 1.05 + U(-.08, .08), tint(ROCK, U(.84, 1.08)), at(0, -1.2, 0) @ Matrix.Diagonal((1.06, .98, 1, 1)), bev=.26)
    p.ground_patch(4.0, .25, col=(74, 62, 54), n=16, rings=3, m=at(0, -.6, .68), squash=.9)
    for a, l in ((.2, 2.0), (1.0, 1.8), (1.8, 2.1), (2.6, 1.9), (3.6, 1.7), (4.6, 1.6), (5.4, 1.8)): d = DIR(a); bark(p, [V(0, -.5, 1.55) + d * .15, V(0, -.5, 1.05) + d * l], [.24, .28], 6, (70, 54, 44), knot=.1, cap=(150, 120, 88))
    for a, r, h in ((.1, .5, 1.3), (1.2, .7, 1.0), (2.3, .5, 1.5), (3.3, .75, 1.1), (4.2, .5, 1.4), (5.2, .7, 1.05), (0, 0, 1.7)): c = V(0, -.5, 1.0) + DIR(a) * r; q = [(0.001, 0), (.24, .12), (.26, .32), (.12, .68), (0.001, 1.0)]; p.lathe([(x, z * h) for x, z in q], at(*c) @ ry(U(-14, 14)), n=6, col=(255, 150, 62), mat="Glow", smooth=True)
    c = (62, 60, 68); p.lathe([(0.001, 2.4), (.8, 2.46), (1.42, 2.95), (1.62, 3.7), (1.44, 4.35), (1.22, 4.6), (1.42, 4.8), (1.46, 4.95), (1.2, 4.95), (1.04, 4.6), (0.001, 4.4)], at(0, -.5, 0), n=16, col=c, mat="Iron", smooth=True); p.tube([V(1.3 * math.cos(t), -.5, 4.75 + 1.55 * math.sin(t)) for t in [math.pi * i / 10 for i in range(11)]], .09, sides=5, col=c, mat="Iron", caps=False); p.tube([V(0, -.5, 7.2), V(0, -.5, 6.75), V(.22, -.5, 6.5), V(.12, -.5, 6.28), V(-.12, -.5, 6.32)], .09, sides=5, col=c, mat="Iron"); [p.tube([V(e * 1.4 + .2 * math.cos(t), -.5, 4.7 + .2 * math.sin(t)) for t in [TAU * i / 7 for i in range(8)]], .07, sides=4, col=c, mat="Iron", caps=False) for e in (-1, 1)]
@prop(352)
def BookShelf(p):  # 32 통판으로 짠 책장(폭 8, 높이 12): 책 · 병 · 항아리. 뒤(+Y)가 벽
    U = p.R.uniform; W1 = (94, 70, 52); B = Matrix.Identity(4)
    for x, t in ((-3.75, -1.2), (3.75, 1.0)): p.chunk((.85, 2.7, 12.4), at(x, 0, 6.0) @ ry(t), cuts=7, depth=(.03, .16), bevel=.12, rough=0, jit=.05, col=tint(W1, U(.92, 1.06)), mat="Wood", base=False); p.chunk((.55, 1.5, 12.0), at(x * 1.13, .55, 5.8) @ ry(t), cuts=5, depth=(.03, .14), bevel=.12, rough=0, jit=.05, col=tint(W1, .86), mat="Wood", base=False)
    [p.chunk((1.25, .3, 11.2), at(-2.55 + i * 1.28, 1.15, 5.7), cuts=1, bevel=.08, rough=0, jit=.01, col=tint(W1, U(.62, .8)), mat="Wood", base=False) for i in range(5)]; Z_ = (.55, 3.05, 5.5, 7.95, 10.6); [post(p, V(-3.6, -.1, z), V(3.6, -.1, z), .42, 2.5, tint(W1, 1.06), bow=U(-.12, .05)) for z in Z_]; C_ = ((142, 74, 58), (104, 112, 82), (92, 104, 122), (164, 134, 88), (126, 94, 110), (176, 156, 118), (116, 84, 60))
    def book(M, w, h, d, c): v = [M @ V(a * w / 2, b, z) for z in (0, h) for a, b in ((-.7, -d / 2 - .06), (.7, -d / 2 - .06), (1, -d / 2 + .06), (1, d / 2), (-1, d / 2), (-1, -d / 2 + .06))]; p.raw("Cloth", v, [[i, (i + 1) % 6, 6 + (i + 1) % 6, 6 + i] for i in range(6)], [c, tint(c, .9), tint(c, .85), (208, 196, 164), tint(c, .85), tint(c, .9)]); p.raw("Bone", [v[6 + i] for i in range(6)] + [v[i] for i in range(6)], [[0, 1, 2, 3, 4, 5], [11, 10, 9, 8, 7, 6]], [(210, 198, 168)] * 2); [p.raw("Cloth", [M @ V(a * w / 2 * 1.02, -d / 2 - .075, h * f + e) for e in (0, .07) for a in (-.7, .7)], [[0, 1, 3, 2]], [(196, 160, 92)]) for f in (.2, .72)]
    def up(x, z, n):  # 세운 책 n 권
        for i in range(n):
            if x > 2.75: break
            w, h, d = U(.38, .62), U(1.55, 2.05), U(1.3, 1.7); le = U(-3, 3) if i < n - 1 or n < 3 else U(-14, -9); book(at(x + w / 2, -.25, z + .2) @ ry(le), w, h, d, tint(p.R.choice(C_), U(.85, 1.12))); x += w + .05 + (.25 if abs(le) > 6 else 0)
        return x
    def stack_(x, z, n):  # 눕혀 쌓은 책
        h = z + .2
        for i in range(n): t = U(.26, .42); book(at(x + .9, -.2 + 0, h + t / 2) @ rz(U(-12, 12)) @ ry(90) @ at(0, 0, -.95), t, 1.9 - i * .15, 1.4, tint(p.R.choice(C_), U(.85, 1.1))); h += t
        return x + 2.1
    bt = lambda x, z, r, h, c, ck=True: jar(p, x + r, -.3, z + .2, r, h, c, cork=ck) or x + r * 2 + .12
    x = up(-3.2, Z_[3], 4); x = stack_(x + .1, Z_[3], 4); x = bt(x + .05, Z_[3], .34, 1.35, (118, 146, 140)); up(x, Z_[3], 2); x = up(-3.2, Z_[2], 5); x = bt(x + .1, Z_[2], .30, 1.4, (150, 104, 176)); x = bt(x, Z_[2], .42, 1.05, (176, 110, 120)); bt(x, Z_[2], .55, 1.7, (150, 140, 112)); x = up(-3.2, Z_[1], 5); x = stack_(x + .15, Z_[1], 4); bt(x, Z_[1], .55, 1.55, (168, 120, 104)); x = up(-3.2, Z_[0], 5); x = stack_(x + .1, Z_[0], 2); up(x + .1, Z_[0], 4)
    bt(-2.7, Z_[4], .66, 1.75, (164, 94, 66)); bt(-1.1, Z_[4], .46, 1.15, (128, 144, 150)); stack_(.7, Z_[4], 3)
def disc(p, c, r, z0, z1, n, col, M=Matrix(), gap=.06):  # 널빤지를 이어 붙인 둥근 판
    w = 2 * r / n
    for i in range(n):
        y0, y1 = -r + w * i + gap / 2, -r + w * (i + 1) - gap / 2; f = lambda y: math.sqrt(max(0, r * r - y * y)); m = 4; q = [(-f(lerp(y0, y1, k / m)), lerp(y0, y1, k / m)) for k in range(m + 1)] + [(f(lerp(y1, y0, k / m)), lerp(y1, y0, k / m)) for k in range(m + 1)]; o = []; [o.append(a) for a in q if not o or math.dist(a, o[-1]) > .12]; o = o[:-1] if math.dist(o[0], o[-1]) < .12 else o; len(o) > 2 and prism(p, [(a + c[0], b + c[1]) for a, b in o][::-1], z0, z1 + p.R.uniform(-.02, .02), .05, tint(col, p.R.uniform(.84, 1.1)), "Wood", M=M)
@prop(353)
def RoundTable(p):  # 33 둥근 식탁 · 걸상 둘 · 찻주전자
    T1 = (112, 86, 62); disc(p, (0, 0), 3.6, 3.75, 4.2, 6, T1); p.lathe([(3.2, 3.3), (3.3, 3.32), (3.3, 3.78), (3.2, 3.78)], n=20, col=tint(T1, .85), mat="Wood"); [post(p, V(math.cos(a) * 2.55, math.sin(a) * 2.55, -.05), V(math.cos(a) * 2.35, math.sin(a) * 2.35, 3.6), .66, .66, tint(T1, .92), roll=math.degrees(a)) for a in (.78, 2.36, 3.93, 5.5)]
    for x, y, a in ((-3.9, -2.9, .3), (3.7, -2.7, 1.0)): disc(p, (x, y), 1.32, 2.25, 2.62, 4, tint(T1, 1.04)); L_ = [(V(x + math.cos(a + TAU * k / 4) * 1.15, y + math.sin(a + TAU * k / 4) * 1.15, -.05), V(x + math.cos(a + TAU * k / 4) * .85, y + math.sin(a + TAU * k / 4) * .85, 2.3)) for k in range(4)]; [post(p, u, v, .36, .36, tint(T1, .9)) for u, v in L_]; [post(p, L_[k][0].lerp(L_[k][1], .4), L_[(k + 1) % 4][0].lerp(L_[(k + 1) % 4][1], .4), .2, .2, tint(T1, .85)) for k in range(4)]
    c = (164, 104, 70); M = at(-.2, .3, 4.2) @ rz(200) @ Matrix.Scale(1.25, 4); p.lathe([(0.001, 0), (.5, .02), (.80, .32), (.86, .7), (.62, 1.08), (.34, 1.18), (.38, 1.25), (.30, 1.36), (.12, 1.44), (.10, 1.54), (.17, 1.62), (.10, 1.72), (0.001, 1.73)], M, n=14, col=c, mat="Glaze", smooth=True); p.tube([V(.7, 0, .42), V(1.12, 0, .62), V(1.32, 0, 1.0), V(1.52, 0, 1.18)], [.24, .17, .12, .11], M, sides=7, col=c, mat="Glaze", smooth=True); p.tube([V(-.66, 0, .98), V(-1.12, 0, 1.08), V(-1.28, 0, .74), V(-1.08, 0, .42), V(-.74, 0, .36)], .10, M, sides=6, col=c, mat="Glaze", smooth=True)
@prop(354)
def PatchBed(p):  # 34 조각 이불 침대(길이 10, 폭 6). 머리 = +Y
    U = p.R.uniform; T1 = (108, 84, 60)
    for x in (-3.0, 3.0): post(p, V(x, 5.0, -.05), V(x, 5.0, 6.4), .95, .95, T1); post(p, V(x, -5.0, -.05), V(x, -5.0, 4.0), .9, .9, T1); post(p, V(x, -4.7, 1.35), V(x, 4.7, 1.35), 1.0, .5, T1); post(p, V(x * .98, -4.7, 2.2), V(x * .98, 4.7, 2.2), .5, .4, tint(T1, .9))
    [p.chunk((.86, .36, h), at(-2.15 + i * .86, 5.0 + U(-.04, .04), 1.2 + h / 2), cuts=4, depth=(.02, .10), bevel=.14, rough=0, jit=.04, col=tint(T1, U(.86, 1.14)), mat="Wood", base=False) for i, h in enumerate((3.6, 4.3, 4.65, 4.6, 4.2, 3.5))]; post(p, V(-3, -5.0, 1.4), V(3, -5.0, 1.4), 1.0, .45, T1); post(p, V(-3, -5.0, 2.45), V(3, -5.0, 2.45), .55, .4, tint(T1, .92)); L_ = (176, 160, 136)
    sculpt(p, (), [(1, at(0, 0, 2.15), (2.72, 4.72, .78), .42, 0, .1)], h=.24, k=.1, tris=500, mat="Cloth", col=L_, bump=.10, bf=.6, zcut=None); sculpt(p, (), [(1, at(.05, 3.65, 3.2) @ rx(9) @ rz(3), (1.75, 1.0, .50), .46, 0, .1)], h=.14, k=.1, tris=420, mat="Cloth", col=tint(L_, 1.10), bump=.12, bf=.9, zcut=None)
    def dr(x0, x1, y0, y1, h, low, seed): return lambda u, v: (lambda x, y: (lambda e: V(math.copysign(3.42 + .10 * math.sin(y * 1.9 + seed) * min(1, e) + .05 * e, x) if e > 0 else x, y + .12 * math.sin(x * 1.3 + seed), h - max(0, e) * 1.0 + .16 * noise.noise(V(x * .8 + seed, y * .8, 0)) - (.22 * max(0, abs(x) - 2.2) if e <= 0 else .16)))(abs(x) - 3.36))(lerp(x0, x1, u), lerp(y0, y1, v))
    p.cloth(dr(-5.6, 4.6, 2.7, -4.6, 3.06, 0, 1.0), 16, 13, col=(140, 120, 92), th=.12, ragged=.42, mat="Quilt"); p.cloth(dr(-5.2, 4.4, 3.0, 1.35, 3.22, 0, 1.2), 14, 4, col=tint(L_, .98), th=.12, ragged=.1)
@prop(355)
def RoundRug(p):  # 35 둥글게 엮은 깔개(지름 13)
    n, R0 = 40, 6.4; vs = [V(0, 0, .16)] + [V(math.cos(TAU * i / n) * r, math.sin(TAU * i / n) * r, z) for r, z in ((R0 * .5, .16), (R0 * .97, .15), (R0, .02)) for i in range(n)]; p.raw("Rug", vs, [[0, 1 + i, 1 + (i + 1) % n] for i in range(n)] + [[1 + k * n + i, 1 + (k + 1) * n + i, 1 + (k + 1) * n + (i + 1) % n, 1 + k * n + (i + 1) % n] for k in range(2) for i in range(n)], [(140, 112, 80)] * (3 * n), True)
    for i in range(90): a = TAU * i / 90 + p.R.uniform(-.02, .02); d = DIR(a); s_ = V(-d.y, d.x, 0) * .13; q = d * R0 * .985 + V(0, 0, .06); e = d * p.R.uniform(.22, .42) + s_ * p.R.uniform(-1, 1); p.raw("Rope", [q - s_, q + s_, q + e + s_ * .5 + V(0, 0, -.04), q + e - s_ * .5 + V(0, 0, -.04)], [[0, 1, 2, 3]], [tint((140, 108, 76), p.R.uniform(.75, 1.1))])
@prop(356, False)
def HerbBeam(p):  # 36 말린 약초를 매단 들보(길이 11). 기준점 = 들보 아래
    U = p.R.uniform; post(p, V(-5.5, 0, .7), V(5.5, 0, .75), 1.35, 1.25, (104, 80, 60)); K = (((112, 118, 66), None), ((118, 108, 76), None), ((104, 118, 66), None), ((104, 96, 88), (140, 116, 186)), ((124, 110, 62), (206, 166, 76)), ((96, 118, 62), None))
    for i, (c, f) in enumerate(K):
        x = -4.3 + i * 1.72; [p.rope([V(x + dx + .05 * math.sin(t), .80 * math.cos(t), .72 + .84 * math.sin(t)) for t in [TAU * j / 12 for j in range(13)]], .10, sides=5) for dx in (0, .22)]; L = U(.7, 1.5); b = V(x + .1, 0, -L); p.rope([V(x + .1, 0, .0), b], .08, sides=5); [p.rope([b + V(math.cos(t) * .22, math.sin(t) * .22, -.12 - g * .16) for t in [TAU * j / 8 for j in range(9)]], .08, sides=4) for g in (0, 1)]; hh = U(2.4, 3.1)
        for j in range(9):
            a = j * 2.4; r = .46 * math.sqrt((j + .5) / 9); d = V(math.cos(a) * r, math.sin(a) * r, -1); t = b + d * hh * U(.62, 1.02); p.tube([b + V(d.x * .2, d.y * .2, .35), b + V(d.x * .22, d.y * .22, -.2), b.lerp(t, .5), t], [.06, .055, .05, .02], sides=3, col=tint(c, .85), mat="Leaf", caps=False)
            for q in (.42, .58, .72, .86, .97): leaf(p, b.lerp(t, q), d * .6 + V(U(-1, 1), U(-1, 1), -.2), V(U(-.5, .5), U(-.5, .5), 1), U(.6, .95), U(.28, .42), tint(c, U(.85, 1.3)))
            if f: [p.ball(b.lerp(t, U(.62, 1.0)) + V(U(-.1, .1), U(-.1, .1), 0), U(.10, .16), col=tint(f, U(.85, 1.15)), mat="Petal", sub=1) for _ in range(3)]


# ════════ 강철바위 언덕 ════════
def hexes(p, items):  # 육각 바위기둥 묶음. items = (x, y, 반지름, 높이)
    for x, y, r, h in items:
        a0 = p.R.uniform(-.12, .12); lx, ly = p.R.uniform(-.03, .03), p.R.uniform(-.03, .03); k = [r * p.R.uniform(.93, 1.07) for _ in range(6)]; t = [p.R.uniform(-.35, .25) for _ in range(6)]; vs = []; zs = [-1.2] + [h * f for f in (.34, .69)] + [h - .3 * r]
        for z in zs: vs += [V(x + lx * z + math.cos(a0 + TAU * i / 6) * k[i] * p.R.uniform(.985, 1.015), y + ly * z + math.sin(a0 + TAU * i / 6) * k[i], z + (t[i] if z == zs[-1] else 0)) for i in range(6)]
        vs += [V(x + lx * h + math.cos(a0 + TAU * i / 6) * k[i] * .84, y + ly * h + math.sin(a0 + TAU * i / 6) * k[i] * .84, h + t[i]) for i in range(6)]; c = tint(ROCK, p.R.uniform(.88, 1.06)); fs, cs = [], []
        for q in range(4):
            for i in range(6): j = (i + 1) % 6; fs.append([q * 6 + i, q * 6 + j, q * 6 + 6 + j, q * 6 + 6 + i]); cs.append(tint(c, 1.18) if q == 3 else tint(c, p.R.uniform(.94, 1.05)))
        fs.append([24 + i for i in range(6)]); cs.append(tint(c, 1.08)); p.raw("Rock", vs, fs, cs)
def hexfield(p, n, R0, r, hs, seed_off=0):  # 벌집처럼 붙은 기둥: 가운데가 높고 바깥이 낮음
    out = []; s = r * 1.78
    for q in range(-4, 5):
        for w in range(-4, 5): x, y = s * (q + w / 2), s * w * .866; d = math.hypot(x, y); d < R0 and out.append((d + p.R.uniform(-1, 1) * r, x, y))
    out.sort(); hexes(p, [(x, y, r * p.R.uniform(.97, 1.04), max(1.0, lerp(hs[1], hs[0], min(1, d / R0)) * p.R.uniform(.72, 1.22))) for d, x, y in out[:n]])
@prop(361)
def HexColumnsA(p): hexfield(p, 13, 9, 2.15, (3.5, 23)); p.scatter(6, 7, 10.5, (.5, 1.4))
@prop(362)
def HexColumnsB(p): hexfield(p, 8, 7, 1.9, (2.4, 14)); p.scatter(5, 5, 8, (.4, 1.2))
@prop(363)
def HexColumnsC(p):  # 쓰러진 기둥이 섞인 것
    hexfield(p, 7, 6, 2.0, (1.6, 9)); [p.tube([V(x, y, .9), V(x + dx, y + dy, 1.1)], 1.55, sides=6, col=tint(ROCK, p.R.uniform(.88, 1.02)), mat="Rock", cap=ROCK_L) for x, y, dx, dy in ((5.4, -3, 5.4, -1.2), (6.2, 1.6, 4.6, 3.0))]; p.scatter(8, 5, 11, (.4, 1.3))
@prop(364)
def LeanSlab(p):  # 45 비스듬히 솟은 큰 바위판(높이 17)
    p.chunk((11.5, 3.6, 22), at(1.0, 0, 6.4) @ ry(26) @ rz(4), cuts=6, depth=(.03, .13), bevel=.08, rough=.8, base=False); p.stone(2.6, at(-4.6, -1.4, .7)); p.stone(1.9, at(-6.2, 1.8, .5)); p.stone(2.1, at(6.4, -1.8, .6)); p.scatter(6, 6, 9.5, (.4, 1.1))
@prop(360)
def SteelLedge(p):  # 44 낮은 바위 단(폭 24, 윗면 높이 4)
    p.chunk((22, 14, 4.6), at(-1, 0, 1.7), cuts=13, depth=(.03, .16), bevel=.06, rough=.55, base=False); p.chunk((10.5, 6.5, 3.4), at(5.6, 2.6, 4.6) @ rz(-6), cuts=9, depth=(.03, .16), bevel=.07, rough=.5, base=False); p.chunk((6.4, 4.2, 3.4), at(6.0, -5.6, 1.0) @ rz(10), cuts=8, bevel=.08, rough=.5, base=False); p.chunk((5.2, 4.6, 3.4), at(-10.8, -3.0, .9) @ rz(24), cuts=8, bevel=.09, rough=.5, base=False); p.chunk((4.6, 5.0, 4.4), at(11.0, .4, 1.4) @ rz(-14), cuts=8, bevel=.09, rough=.5, base=False)


def needlepad(p, c, L, W, H, col=(70, 94, 72)):  # 바람에 빗긴 솔잎 덩이: 납작한 속 + 왼쪽으로 뻗친 바늘 다발
    U = p.R.uniform; c = Vector(c); vs, fs, cs = [], [], []; n = 9; o = U(0, 9)
    for k in range(3):
        t = k / 2; z = H * (.62 * t - .1); r = (1.0, .84, .50)[k]; b = len(vs); sh = -L * .10 * t; top = tint(col, lerp(.86, 1.28, t)); vs.append(c + V(sh, 0, z + H * .42))
        for i in range(n): a = TAU * i / n; q = r * (1 + .22 * noise.noise(V(math.cos(a) * 1.5 + o, math.sin(a) * 1.5, k))); vs.append(c + V(math.cos(a) * L * .5 * q + sh, math.sin(a) * W * .5 * q, z))
        vs.append(c + V(sh, 0, z - H * .22)); m = len(vs) - 1
        for i in range(n): j = (i + 1) % n; fs += [[b, b + 1 + i, b + 1 + j], [m, b + 1 + j, b + 1 + i]]; cs += [top, tint(col, .5)]
    p.raw("Needle", vs, fs, cs, True)
    for k in range(3):
        r = (1.0, .84, .50)[k]; z = H * (.62 * k / 2 - .1); m = (15, 12, 7)[k]
        for i in range(m): a = TAU * (i + U(-.3, .3)) / m; q = c + V(math.cos(a) * L * .47 * r - L * .05 * k, math.sin(a) * W * .47 * r, z + U(-.05, .12) * H); d = (V(-.95, 0, .16) + V(math.cos(a) * .55, math.sin(a) * .8, U(-.15, .35))).normalized(); l = U(.9, 1.7) * (1.15 if math.cos(a) < 0 else .8); s_ = V(-d.y, d.x, 0).normalized() * U(.22, .34); u = V(0, 0, .13); g = [[0, 1, 2], [1, 3, 2], [3, 0, 2], [0, 3, 1]]; p.raw("Needle", [q - d * .5 - s_, q - d * .5 + s_, q + d * l, q - d * .5 + u], g, [tint(col, U(.7, .9)), tint(col, U(1.0, 1.35)), tint(col, U(1.0, 1.35)), tint(col, .6)])
@prop(365)
def WindPine(p):  # 48 바위에서 자라 바람에 휜 소나무
    U = p.R.uniform; p.chunk((12.5, 9, 8.6), at(2.4, 0, 3.0) @ ry(-9), cuts=13, depth=(.05, .22), bevel=.05, rough=.8, base=False); p.chunk((4, 3.6, 3.2), at(-4.6, -1.8, .7), cuts=8, bevel=.09, rough=.6, base=False); p.chunk((4.2, 3.4, 2.8), at(6.4, -3.6, .5), cuts=8, bevel=.09, rough=.6, base=False); C1 = (104, 88, 68)
    q = [V(4.4, -.2, 6.4), V(3.9, -.2, 8.2), V(2.2, 0, 10.0), V(.2, .1, 11.0), V(-1.8, 0, 12.4), V(-3.0, .1, 14.6), V(-4.0, 0, 16.6)]; r = [1.25, 1.02, .86, .72, .56, .42, .16]; P, Q = resample(q, r, .8); S = [(P, Q, C1)]; B = []
    for a, b, rr in (((3.0, .1, 9.4), ((4.6, .4, 11.6), (5.4, .5, 13.4), (5.0, .4, 15.0)), .40), ((.8, 0, 10.8), ((-1.4, -1.0, 10.6), (-3.8, -1.6, 9.9), (-5.8, -1.8, 9.2)), .42), ((-.4, .1, 11.4), ((-2.8, 1.2, 12.2), (-5.2, 1.4, 12.6), (-7.4, 1.2, 12.4)), .40), ((-2.0, 0, 12.8), ((-4.2, -.9, 14.0), (-6.6, -1.0, 14.8), (-8.6, -.8, 15.0)), .34), ((-2.4, 0, 13.4), ((-1.0, .8, 15.4), (.4, 1.0, 16.8), (1.0, .9, 18.0)), .32)): X = resample([V(*a)] + [V(*e) for e in b], [rr, rr * .8, rr * .5, .08], .8); S.append((*X, C1)); B.append(X)
    for a, L in ((.3, 3.4), (1.5, 2.6), (2.9, 4.6), (3.7, 5.6), (4.6, 4.4), (5.6, 3.6)): d = DIR(a); f = lambda t: V(4.4, -.2, 0) + d * L * t; S.append((*resample([V(4.3, -.2, 7.6), f(.22) + V(0, 0, 6.9), f(.5) + V(0, 0, 6.3 - .5 * abs(d.y)), f(.78) + V(0, 0, 4.9 - 1.3 * abs(d.y)), f(1.0) + V(0, 0, 3.0 - 1.2 * abs(d.y))], [.62, .46, .34, .22, .07], .7), C1))
    sculpt(p, S, h=.17, k=.28, tris=2000, col=C1, zcut=None)
    for x, y, z, L, W, H in ((-3.6, 0, 17.2, 5.4, 3.6, 1.5), (-1.0, .5, 18.6, 4.6, 3.2, 1.4), (1.2, .9, 17.4, 3.8, 2.8, 1.2), (-7.2, -.8, 15.4, 5.2, 3.4, 1.3), (-4.8, .3, 15.4, 4.4, 3.2, 1.2), (-6.8, 1.2, 12.9, 5.0, 3.2, 1.2), (-9.2, .9, 13.0, 3.4, 2.4, .9), (-5.6, -1.8, 9.8, 4.6, 3.0, 1.2), (-2.6, -1.0, 11.4, 3.2, 2.4, .9), (5.0, .5, 15.4, 3.4, 2.6, 1.1)): needlepad(p, (x, y, z), L, W, H)
    [twig(p, X[0][-3], V(U(-1, .4), U(-1, 1), .5), U(1.4, 2.6), .12, C1, kids=1, sides=3) for X in B]
def twigring(p, c, R0, R1, z0, z1, n, r=.11, cols=((112, 96, 66), (92, 78, 56), (128, 110, 74)), spikes=0, sides=4, M=Matrix(), sq=1.0):  # 잔가지로 엮은 둥지 테
    U = p.R.uniform; c = Vector(c)
    for i in range(n): a0 = U(0, TAU); ln = U(.9, 2.3); k = U(0, 1); R_ = lerp(R0, R1, k ** .7) + U(-.15, .15); z = lerp(z0, z1, k) + U(-.18, .18); w = U(-.5, .5); m = 6; pts = [M @ (c + V(math.cos(a0 + ln * t) * (R_ + .2 * math.sin(t * 5 + i)), math.sin(a0 + ln * t) * (R_ + .2 * math.sin(t * 5 + i)) * sq, z + w * (t - .5) + .16 * math.sin(t * 6 + i))) for t in [j / (m - 1) for j in range(m)]]; p.tube(pts, [r * .4, r, r * 1.1, r * 1.1, r, r * .35], sides=sides, col=tint(p.R.choice(cols), U(.8, 1.15)), smooth=True, caps=False)
    for i in range(spikes): a = TAU * i / spikes + U(-.2, .2); d = DIR(a); q = M @ (c + d * R1 * .86 + V(0, 0, U(z0, z1))); twig(p, q, d + V(U(-.6, .6), U(-.6, .6), U(-.3, .9)), U(1.2, 2.3), r * 1.1, p.R.choice(cols), kids=1, sides=3)
@prop(366)
def FalconNest(p):  # 49 바위기둥 위 매 둥지(휜 쇠붙이가 섞임, 높이 15)
    U = p.R.uniform; p.chunk((6.0, 5.2, 11.4), at(0, 0, 4.6), cuts=11, depth=(.03, .16), bevel=.05, rough=.5, base=False)
    for x, y, h, w, a in ((-2.7, -1.2, 6.8, 2.6, 6), (2.8, -1.0, 7.4, 2.8, -8), (.6, -2.6, 8.8, 2.6, 3), (-1.0, 2.4, 8.0, 3.0, 10)): p.chunk((w, w * .9, h), at(x, y, h / 2 - 1) @ rz(a), cuts=9, depth=(.04, .2), bevel=.07, rough=.4, base=False)
    twigring(p, (0, 0, 0), 2.5, 4.3, 10.4, 13.3, 86, .15, spikes=22); p.ground_patch(3.4, .5, col=(78, 64, 46), n=14, rings=3, mat="Straw", m=at(0, 0, 10.6)); c = (128, 74, 54)
    for a, z, l, t, u in ((.3, 13.0, 2.4, 40, 30), (1.4, 13.4, 2.0, -30, 60), (2.2, 13.0, 2.6, 55, 10), (3.4, 12.4, 2.2, -50, 40), (4.3, 11.8, 2.4, 35, 80), (4.9, 11.2, 2.0, -60, 20), (5.6, 12.6, 2.2, 50, 70), (4.0, 13.2, 1.8, 20, 10)): d = DIR(a); M = at(*(d * 3.9 + V(0, 0, z))) @ rz(math.degrees(a) + 90 + u * .3) @ ry(t); strip(p, [(-l / 2, 0), (0, .06), (l * .38, .18), (l / 2, .5)], .46, .10, 0, M, col=c, mat="Iron"); strip(p, [(l / 2, .5), (l * .38, .18), (0, .06), (-l / 2, 0)], .46, .10, 0, M @ rz(180) @ Matrix.Diagonal((-1, 1, 1, 1)), col=c, mat="Iron")
def bored(p, dims, M, r, axis, off, cuts=10, **kw):  # 바위에 둥근 구멍을 뚫음(겉은 돌, 구멍 속은 매끈하고 어둡게)
    t = Prop("t", p.R.randint(1, 9999)); t.chunk(dims, cuts=cuts, **dict(dict(depth=(.05, .2), bevel=.05, rough=1, base=False), **kw)); d = t.d["Rock"]; sc = bpy.context.scene
    def ob(v, f): me = bpy.data.meshes.new("b"); me.from_pydata(v, [], f); me.update(); o = bpy.data.objects.new("b", me); sc.collection.objects.link(o); return o
    A = ob(d["v"], d["f"]); bm = bmesh.new(); bm.from_mesh(A.data); bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=.02); bmesh.ops.holes_fill(bm, edges=bm.edges[:]); bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:]); bm.to_mesh(A.data); bm.free(); n = 20; ax = Vector(axis).normalized(); q = ax.to_track_quat("Z", "Y").to_matrix(); L = max(dims) * 1.4
    c = [Vector(off) + q @ V(math.cos(TAU * i / n) * r, math.sin(TAU * i / n) * r, z) for z in (-L, L) for i in range(n)]; B = ob(c, [list(range(n))[::-1], [n + i for i in range(n)]] + [[i, (i + 1) % n, n + (i + 1) % n, n + i] for i in range(n)]); m = A.modifiers.new("x", "BOOLEAN"); m.object = B; m.operation = "DIFFERENCE"; m.solver = "EXACT"; dg = bpy.context.evaluated_depsgraph_get(); dg.update(); e = A.evaluated_get(dg); me = e.to_mesh(); vs = [M @ v.co for v in me.vertices]; fs = [list(f.vertices) for f in me.polygons]; cs = []
    for f in me.polygons: u = f.center - Vector(off); w = (u - ax * u.dot(ax)); cs.append(tint(ROCK_D if w.length < r * 1.03 else ROCK, p.R.uniform(.96, 1.04) * (.86 if w.length < r * 1.03 else 1)))
    e.to_mesh_clear(); [bpy.data.objects.remove(o, do_unlink=True) for o in (A, B)]; p.raw("Rock", vs, fs, cs, True)
@prop(367)
def WormBoulder(p):  # 50 웜스톤이 뚫고 지나간 바위(구멍 지름 4.4)
    U = p.R.uniform; bored(p, (13, 5.4, 15), at(-.6, 0, 6.6), 2.5, (.10, 1, .04), (.5, 0, .9), cuts=9, outline=((-5.4, .4), (-6.3, 4.6), (-5.6, 9.0), (-3.6, 13.0), (-.8, 15.0), (2.2, 14.6), (4.6, 11.8), (6.2, 7.4), (5.8, 3.0), (4.2, .2)), front=True, depth=(.02, .10), rough=.7)
    for i in range(64): a = U(0, TAU); t = U(0, 1) ** .7; c = V(4.8, -2.8, 0) + V(math.cos(a) * 5.2 * t, math.sin(a) * 2.7 * t, 0); r = lerp(.95, .28, t) * U(.55, 1.15); p.stone(r, at(c.x, c.y, 2.7 * (1 - t) ** 1.2 + r * .2) @ rx(U(-25, 25)), flat=U(.55, .85), cuts=6, bevel=.08)
    [p.stone(r, at(x, y, r * .4), flat=.75) for r, x, y in ((1.7, -5.6, -3.0), (1.0, -7.4, -2.8), (.8, -4.2, -4.6), (.55, -1.0, -5.0), (.5, 9.6, -4.0), (1.4, 8.2, 1.2))]
@prop(368)
def ChainRail(p):  # 52 쇠말뚝과 늘어진 쇠사슬(길이 13)
    c = mix(IRON, RUST, .55)
    for x in (-6.5, 6.5): p.tube([V(x, 0, -.8), V(x + .1, 0, 4.0)], [.34, .28], sides=7, col=c, mat="Iron"); p.lathe([(.3, 3.7), (.62, 3.95), (.66, 4.3), (.4, 4.6), (0.001, 4.65)], at(x + .1, 0, 0), n=8, col=c, mat="Iron"); p.scatter(4, .5, 1.5, (.3, .7), at(x, 0, 0))
    n = 21
    for i in range(n): t = (i + .5) / n; x = lerp(-6.4, 6.6, t); z = 3.6 - 2.1 * math.sin(math.pi * t); sl = -2.1 * math.pi / 13 * math.cos(math.pi * t); M = at(x, 0, z) @ ry(-math.degrees(math.atan(sl))) @ rx(90 * (i % 2) + 20); q = [M @ V(math.cos(u) * .48, math.sin(u) * .24, 0) for u in [TAU * k / 6 for k in range(7)]]; p.tube(q, .09, sides=3, col=tint(c, p.R.uniform(.85, 1.15)), mat="Iron", caps=False)
@prop(369)
def SteelShield(p):  # 53 수호병이 남긴 방패와 부러진 창
    U = p.R.uniform; M = at(-2.0, 0, 3.55) @ rz(12) @ rx(-20) @ ry(9); c = (112, 96, 90); nu, nv = 10, 12; HW_ = lambda v: 2.55 * (1.0 if v < .30 else max(0.0, 1 - ((v - .30) / .70) ** 2.1) ** .62); tp = lambda u: .45 * (1 - (2 * u - 1) ** 2) - .25 * abs(2 * u - 1); g = lambda u, v, k: M @ V((2 * u - 1) * HW_(v), -(.95 * (1 - abs(2 * u - 1) ** 1.35) * (1 - .55 * v) + k), 3.4 - 7.1 * v + tp(u) * (1 - v))
    vs = [g(i / nu, j / nv, 0) for i in range(nu + 1) for j in range(nv + 1)] + [g(i / nu, j / nv, -.16) for i in range(nu + 1) for j in range(nv + 1)]; N_ = (nu + 1) * (nv + 1); ix = lambda i, j: i * (nv + 1) + j; f = []
    for i in range(nu):
        for j in range(nv): q = [ix(i, j), ix(i, j + 1), ix(i + 1, j + 1), ix(i + 1, j)]; f += [q, [x + N_ for x in q[::-1]]]
    p.raw("Iron", vs, f, [c, tint((96, 74, 56), .9)] * (nu * nv), True); rim = [g(0, j / 10, .03) for j in range(11)] + [g(1, j / 10, .03) for j in range(9, -1, -1)] + [g(i / 8, 0, .03) for i in range(7, 0, -1)]; p.tube(rim + rim[:1], .19, sides=5, col=tint(c, 1.12), mat="Iron", caps=False); [p.ball(rim[k] + (M.to_3x3() @ V(0, -.16, 0)), .13, col=tint(c, 1.25), mat="Iron") for k in range(1, len(rim), 3)]
    p.stick(V(-3.4, 2.6, -.2), V(-2.6, .6, 4.4), .24, col=(92, 70, 52), cap=(150, 120, 88)); w = (108, 80, 58)
    A, B = V(2.6, -.4, -.4), V(3.5, -.4, 3.9); post(p, A, B, .34, .34, w); [p.tube([B + V(x * .12, y * .12, -.3), B + V(x * .16 + .04, y * .16, h)], [.09, .015], sides=4, col=(160, 128, 94)) for x, y, h in ((-1, 0, .9), (.6, .8, .6), (.4, -.9, 1.1))]; C, D = V(3.75, -.4, 4.6), V(4.75, -.4, 7.2); post(p, C, D, .34, .34, w); [p.tube([C + V(x * .12, y * .12, .3), C + V(x * .18 - .05, y * .16, -h)], [.09, .015], sides=4, col=(160, 128, 94)) for x, y, h in ((1, 0, .8), (-.6, .7, .5), (-.3, -.9, .9))]
    d = (D - C).normalized(); M2 = at(*D) @ d.to_track_quat("Z", "Y").to_matrix().to_4x4() @ rz(90); p.lathe([(.27, -.5), (.31, .5), (.20, .8)], M2, n=8, col=c, mat="Iron"); q = [(0, .5), (-.42, .9), (-.66, 1.5), (-.40, 1.75), (-.50, 2.6), (0, 4.3), (.50, 2.6), (.40, 1.75), (.66, 1.5), (.42, .9)]; m = len(q); vs = [M2 @ V(a, 0, b) for a, b in q] + [M2 @ V(0, e * .17, 1.9) for e in (-1, 1)]; p.raw("Iron", vs, [[i, (i + 1) % m, m] for i in range(m)] + [[(i + 1) % m, i, m + 1] for i in range(m)] if (vs[1] - vs[0]).cross(vs[m] - vs[0]).dot(M2.to_3x3() @ V(0, -1, 0)) > 0 else [[(i + 1) % m, i, m] for i in range(m)] + [[i, (i + 1) % m, m + 1] for i in range(m)], [tint(c, 1.1)] * (2 * m)); p.scatter(5, 2.4, 4.6, (.2, .5))
@prop(370)
def SlateCairn(p):  # 54 길표시 돌무더기와 막대
    z = 0
    for i in range(9): r = lerp(3.0, 1.0, i / 8); [p.chunk((r * p.R.uniform(1.0, 1.5), r * p.R.uniform(.8, 1.2), .55), at(math.cos(a) * r * .45, math.sin(a) * r * .45, z + .2) @ rz(p.R.uniform(0, 360)) @ rx(p.R.uniform(-7, 7)), cuts=3, depth=(.03, .16), bevel=.12, rough=0, col=tint(ROCK, p.R.uniform(.8, 1.08)), base=False) for a in [p.R.uniform(0, 1) + TAU * k / (3 if i < 5 else 2) for k in range(3 if i < 5 else 2)]]; z += .47
    p.stick(V(.1, .1, 1), V(.5, 0, 8.4), .24, col=WOOD_L, cap=WOOD_L); p.scatter(6, 2.8, 4.4, (.3, .7), flat=.4)


# ════════ 녹빛꼬리 습지 ════════
REED_G, REED_D, TAIL = (94, 116, 62), (62, 84, 48), (116, 130, 66)
def reeds(p, n, R0, h, stalks, tail=True, seedless=.0):  # 잎과 줄기, 끝에 꼬리처럼 늘어진 초록 이삭
    for _ in range(n): a = p.R.uniform(0, TAU); r = R0 * math.sqrt(p.R.random()); p.tuft((math.cos(a) * r, math.sin(a) * r, -.1), 1, h * p.R.uniform(.55, 1.0), col=mix(REED_G, REED_D, p.R.random()), spread=.1, w=.15, lean=.5)
    for i in range(stalks):
        a = p.R.uniform(0, TAU); r = R0 * .7 * math.sqrt(p.R.random()); b = V(math.cos(a) * r, math.sin(a) * r, 0); d = V(math.cos(a + p.R.uniform(-.8, .8)), math.sin(a + p.R.uniform(-.8, .8)), 0); H = h * p.R.uniform(.95, 1.3); q = [b, b + d * .25 + V(0, 0, H * .6), b + d * .8 + V(0, 0, H)]; p.tube(q, [.075, .06, .045], sides=3, col=REED_D, mat="Leaf", caps=False)
        if tail: t = q[-1]; L = p.R.uniform(1.6, 2.4); k = 5; pts = [t + d * L * .55 * math.sin(u * 1.9) + V(0, 0, L * (.42 * math.sin(u * 2.6) - .85 * u * u)) for u in [j / k for j in range(k + 1)]]; c = mix(TAIL, REED_G, p.R.random() * .5); p.tube(pts, [.07, .25, .32, .3, .22, .05], sides=5, col=c, mat="Leaf", smooth=True, caps=False)
def reedclump(p, nb, R, h, tails, col=(104, 148, 84), tc=(156, 178, 88), w=.30, tk=1.0):  # 갈대 한 무더기: 넓은 잎 + 꼬리 이삭(곧은 것 · 늘어진 것)
    U = p.R.uniform
    for i in range(nb): a = i * 2.4; r = R * .55 * math.sqrt((i + .5) / nb); out = i / nb; blade(p, V(math.cos(a) * r, math.sin(a) * r, -.15), DIR(a + U(-.5, .5)), h * lerp(1.0, .45, out) * U(.8, 1.12), w * U(.8, 1.2), tint(col, U(.78, 1.22)), lerp(.16, .85, out) * U(.7, 1.2))
    for a, H, L, dr in tails:
        d = DIR(a); b = d * R * .22 - V(0, 0, .1)
        if dr: q = [b, b + d * H * .12 + V(0, 0, H * .55), b + d * H * .30 + V(0, 0, H * .92)]; t = [q[-1], q[-1] + d * L * .28 + V(0, 0, L * .20), q[-1] + d * L * .55 + V(0, 0, L * .05), q[-1] + d * L * .68 - V(0, 0, L * .32), q[-1] + d * L * .70 - V(0, 0, L * .72)]; rr = [.10, .30, .36, .32, .06]
        else: q = [b, b + d * H * .10 + V(0, 0, H * .5), b + d * H * .24 + V(0, 0, H)]; e = (q[2] - q[1]).normalized(); t = [q[-1] - e * .05, q[-1] + e * L * .14, q[-1] + e * L * .5, q[-1] + e * L * .86, q[-1] + e * L]; rr = [.06, .25 * tk, .29 * tk, .24 * tk, .04]
        p.tube(q, [.08, .06, .05], sides=3, col=tint(col, 1.05), mat="Leaf", caps=False); p.tube(t, rr, sides=6, col=tint(tc, U(.88, 1.12)), mat="Moss", smooth=True); None if dr else p.tube([t[-1], t[-1] + (t[-1] - t[-2]) * 1.6], [.03, .01], sides=3, col=(110, 96, 60), mat="Leaf", caps=False)
@prop(371, False)
def TailReeds(p): reedclump(p, 26, 2.3, 4.6, ((.6, 5.4, 1.9, 0), (2.4, 5.0, 1.8, 0), (1.5, 4.4, 1.4, 0), (4.2, 4.0, 1.5, 0), (5.5, 5.2, 3.0, 1), (3.3, 4.0, 2.6, 1), (0.1, 3.8, 2.4, 1)))  # 55 꼬리 갈대
@prop(372, False)
def TailReedsB(p): reedclump(p, 18, 1.8, 3.6, ((1.0, 4.4, 1.6, 0), (3.6, 4.0, 1.5, 0), (5.4, 4.0, 2.4, 1)))
@prop(373, False)
def PlainReeds(p): reedclump(p, 24, 2.1, 4.0, ())


@prop(374, False)
def LilyPads(p):  # 물 위 연잎과 꽃 두 송이
    import numpy as np
    U = p.R.uniform; n = 15
    for x, y, r in ((0, 0, 1.45), (2.5, 1.0, 1.05), (-1.9, 1.6, 1.2), (1.1, -2.3, .95), (-2.6, -1.3, .85), (3.0, -1.5, .7), (.4, 2.7, .75)):
        o = U(0, 6); A = [o + .16 + (TAU - .32) * i / (n - 1) for i in range(n)]; vs = [V(x, y, .07)]; g = [(0, 1, 0)]
        for k, z in ((.55, .06), (.92, .08), (1.0, .17)): vs += [V(x + math.cos(t) * r * k * (1 + .03 * math.sin(t * 5)), y + math.sin(t) * r * k, z + .02 * math.sin(t * 7)) for t in A]; g += [(k, math.cos(t), math.sin(t)) for t in A]
        f = [[0, i, i + 1] for i in range(1, n)] + [[1 + k * n + i, 1 + (k + 1) * n + i, 1 + (k + 1) * n + i + 1, 1 + k * n + i + 1] for k in range(2) for i in range(n - 1)]; p.raw("Lily", vs, f, [tint((100, 134, 66), U(.82, 1.15))] * len(f), True)
        if "pc" in p.__dict__: p.pc[-1]["g"] = np.array(g, np.float32)
    for x, y in ((.5, .3), (-1.5, 1.9)): [head(p, (x, y, .22 + .10 * k), (.1, -.15, 1), .52 - .11 * k, 7, tint((232, 214, 226), 1 - .04 * k), (238, 206, 120), .55 + .5 * k) for k in range(3)]
def stilttree(p, H, R, legs, br, tris, moss_=1.0, e=.09, more=0):  # 57 뿌리로 선 늪나무: 꼬인 몸통 · 땅 위로 뜬 뿌리 · 늘어진 이끼
    U = p.R.uniform; C1 = (106, 98, 72); S, E = [], []; z0 = H * .30; mid = [V(0, 0, z0 * .8), V(.4, .1, H * .42), V(-.3, 0, H * .55), V(.2, -.1, H * .70)]
    for k in range(4): S.append((*resample([c + DIR(TAU * k / 4 + i * .6) * R * f for i, (c, f) in enumerate(zip(mid, (.62, .42, .40, .46)))], [R * .62, R * .58, R * .52, R * .40], 1.0), tint(C1, U(.9, 1.1))))
    for i in range(legs):
        a = TAU * i / legs + U(-.2, .2); d = DIR(a); w = V(-d.y, d.x, 0); L = R * U(1.9, 3.0); q = [d * R * .35 + V(0, 0, z0 * 1.35), d * R * .9 + V(0, 0, z0 * .95), d * (R + L * .45) + w * U(-.6, .6) + V(0, 0, z0 * .72), d * (R + L * .8) + w * U(-1, 1) + V(0, 0, z0 * .34), d * (R + L * .92) + w * U(-1, 1) - V(0, 0, .6)]; X = resample(q, [R * .42, R * .40, R * .26, R * .20, R * .12], .9); S.append((*X, tint(C1, U(.88, 1.08))))
        if i % 2: j = len(X[0]) // 2; S.append((*resample([X[0][j], X[0][j] + w * 1.3 + d * .5 - V(0, 0, z0 * .22), X[0][j] + w * 1.8 + d * .7 - V(0, 0, X[0][j].z + .6)], [R * .20, R * .15, R * .09], .9), C1))
    for i in range(br):
        a = TAU * i / br + U(-.3, .3); d = DIR(a); w = V(-d.y, d.x, 0); L = H * U(.26, .40); b = V(.1, 0, H * lerp(.50, .70, (i % 3) / 2)); up = U(.35, 1.0); q = [b + d * R * .2, b + d * L * .34 + V(0, 0, L * .22 * up), b + d * L * .62 + w * U(-1.4, 1.4) + V(0, 0, L * .50 * up), b + d * L * .84 + w * U(-1.6, 1.6) + V(0, 0, L * .95 * up)]; X = resample(q, [R * .34, R * .25, R * .17, e], .9); S.append((*X, C1)); E.append(X)
    sculpt(p, S, h=R * .10, k=R * .16, tris=tris, col=C1)
    for P, Q in E:
        twig(p, P[-1], P[-1] - P[-3], U(1.8, 3.2), Q[-1] * .95, C1, kids=2, sides=3); [twig(p, P[i], (P[i + 1] - P[i]).normalized() * .4 + DIR(U(0, TAU)) * .7 + V(0, 0, .5), U(1.4, 2.6), max(.10, Q[i] * .4), C1, kids=1 + more, sides=3) for i in ((len(P) - 3, len(P) - 5) if not more else range(3, len(P) - 1, 2)) if i > 1]
        for i in range(2, len(P), 2 if moss_ >= 1 else 3): moss_ and p.hang(P[i] - V(0, 0, Q[i] * .6), U(1.6, 3.8) * moss_, n=3, col=(94, 110, 56), w=.30)
    for a, z, r in ((4.2, H * .40, .62), (4.9, H * .36, .80), (4.5, H * .33, .5), (5.6, H * .43, .5)): d = DIR(a); p.lathe([(0.001, .10), (r * .7, .12), (r, 0), (r * .8, -.10), (0.001, -.12)], at(*(d * R * .92 + V(0, 0, z))), n=9, col=(176, 132, 84), mat="Shroom", smooth=True)
@prop(375)
def StiltTree(p): stilttree(p, 24, 2.3, 9, 8, 3000)
@prop(376)
def StiltTreeB(p): stilttree(p, 17, 1.5, 7, 6, 1700, .7)  # 작은 것(뻘에서는 검게 물들여 씀)
@prop(377)
def PlankWalk(p):  # 60 널빤지 길 한 칸(길이 12, 폭 6, 윗면 높이 2)
    for x in (-5.2, 0, 5.2): [p.stick(V(x, s * 2.7, -3.2), V(x + p.R.uniform(-.1, .1), s * 2.75, 3.0 + p.R.uniform(-.3, .5)), .42, col=(104, 96, 74), cap=(140, 130, 100), tip=.92) for s in (-1, 1)]; beam(p, V(x, -3, 1.25), V(x, 3, 1.25), .5, .5, (96, 86, 66))
    for i in range(11): x = -5.5 + i * 1.1; p.R.random() < .06 or p.chunk((1.0, 5.6 * p.R.uniform(.94, 1.06), .34), at(x, p.R.uniform(-.15, .15), 1.7) @ rz(p.R.uniform(-3, 3)) @ rx(p.R.uniform(-1.6, 1.6)), cuts=2, depth=(.01, .06), bevel=.1, jit=.05, rough=0, col=tint((122, 112, 86), p.R.uniform(.76, 1.1)), mat="Wood", base=False)
    moss_on(p, ["Wood"], (-6, -3, 6, 3), 1.6, n=24, off=.05, wob=1.1, scale=.5, nz=.6)
@prop(378)
def EggNest(p):  # 62 진흙과 갈대로 튼 알 둥지
    U = p.R.uniform; n, o = 26, U(0, 9); vs, fs = [], []; prof = ((5.0, -.2), (4.9, .5), (4.5, 1.3), (4.1, 2.0), (3.6, 2.35), (3.0, 1.9), (2.4, 1.2), (.01, .9))
    for k, (r, z) in enumerate(prof):
        for j in range(n): a = TAU * j / n; f = 1 + (.10 * noise.noise(V(math.cos(a) * 2 + o, math.sin(a) * 2, k * .7)) + U(-.035, .035)) * (k < 5); vs.append(V(math.cos(a) * r * f, math.sin(a) * r * f, z + (.22 * noise.noise(V(math.cos(a) * 3 + o, math.sin(a) * 3, k)) if 0 < k < 5 else 0)))
    fs = [[k * n + j, k * n + (j + 1) % n, (k + 1) * n + (j + 1) % n, (k + 1) * n + j] for k in range(len(prof) - 1) for j in range(n)]; p.raw("Dirt", vs, fs, [(118, 98, 72)] * len(fs), True)
    twigring(p, (0, 0, 0), 2.7, 4.25, 1.7, 2.75, 78, .085, ((156, 138, 84), (138, 120, 72), (172, 152, 96)), sides=3)
    for i in range(26): a = TAU * i / 26 + U(-.1, .1); d = DIR(a); q = d * U(3.4, 4.2) + V(0, 0, U(1.5, 2.6)); e = (d * U(.3, 1) + V(U(-.7, .7), U(-.7, .7), U(-.5, .9))).normalized(); p.tube([q - e * .5, q + e * U(.7, 1.5)], [.075, .02], sides=3, col=tint((160, 142, 88), U(.8, 1.15)), caps=False)
    for x, y, z, a, b in ((-1.45, -.1, 2.35, -8, 14), (0.05, .95, 2.75, 10, 0), (1.55, .1, 2.45, 6, -20), (.15, -1.35, 2.15, 62, -30)): M = at(x, y, z) @ rz(b) @ rx(a); bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=3, radius=1); [setattr(v, "co", V(v.co.x * 1.12 * (1 - .13 * v.co.z), v.co.y * 1.12 * (1 - .13 * v.co.z), v.co.z * 1.48)) for v in bm.verts]; p.bm("Egg", bm, M, (152, 170, 142), var=0, smooth=True)
    [p.stone(r, at(x, y, .1), flat=.6, col=(112, 94, 70), mat="Dirt") for r, x, y in ((.4, -5.6, -1.6), (.5, 5.4, -2.4), (.3, 4.4, -3.6))]
def fish(p, c, L, col, dead=0):  # 거꾸로 매단 물고기(꼬리가 위). c = 꼬리 끝
    c = Vector(c); a = p.R.uniform(-.5, .5); u, v = V(math.cos(a), math.sin(a), 0), V(-math.sin(a), math.cos(a), 0); prof = ((.0, .05, .03), (.16, .055, .035), (.34, .13, .075), (.55, .185, .105), (.74, .175, .10), (.90, .11, .075), (1.0, .02, .02)); n = 8; vs = [c - V(0, 0, L * t) + (u * math.cos(TAU * j / n) * r1 + v * math.sin(TAU * j / n) * r2) * L for t, r1, r2 in prof for j in range(n)]; f = [[k * n + (j + 1) % n, k * n + j, (k + 1) * n + j, (k + 1) * n + (j + 1) % n] for k in range(len(prof) - 1) for j in range(n)]; f = f if (vs[f[8][1]] - vs[f[8][0]]).cross(vs[f[8][2]] - vs[f[8][0]]).dot(vs[f[8][0]] - (c - V(0, 0, L * .25))) > 0 else [q[::-1] for q in f]
    p.raw("Scale", vs, f, [tint(col, 1.15 if (j in (3, 4)) else .9) for k in range(len(prof) - 1) for j in range(n)], True); fn = lambda pts: p.raw("Scale", [c + u * x * L + V(0, 0, z * L) for x, z in pts], [list(range(len(pts))), list(range(len(pts)))[::-1]], [tint(col, .8)] * 2); fn([(0, -.10), (-.17, .10), (-.05, .02), (0, .04), (.05, .02), (.17, .10)]); fn([(-.10, -.38), (-.27, -.46), (-.24, -.60), (-.16, -.64)]); fn([(.12, -.56), (.24, -.50), (.20, -.64)]); [p.ball(c - V(0, 0, L * .88) + v * e * L * .075 - u * L * .02, L * .024, col=(24, 22, 24), mat="Dark") for e in (-1, 1)]
@prop(379)
def FishRack(p):  # 63 물고기·뱀 말리는 대
    U = p.R.uniform; C1 = (110, 92, 70)
    for x in (-5.0, 5.0):
        for g, l in ((-1, -1.5), (1, 1.5)): a, b = V(x + (.3 if x < 0 else -.3) * -1 * g, l * 1.5, -.4), V(x + g * .55, -l * .35, 10.4); P, Q = resample([a, a.lerp(b, .35) + V(U(-.2, .2), 0, 0), a.lerp(b, .7) + V(U(-.2, .2), 0, 0), b], [.34, .30, .27, .22], 1.6); bark(p, P, Q, 7, C1, knot=.12, cap=(158, 134, 102)); twig(p, P[len(P) // 2], V(g, 0, .6), .8, .13, C1, sides=4)
        p.wrap((x, 0, 8.4), .62, .12, turns=3)
    q = [V(-6.4, 0, 9.0), V(-2.5, 0, 8.75), V(1.5, 0, 8.8), V(6.4, 0, 9.15)]; bark(p, *resample(q, [.24, .26, .25, .21], 1.6), 7, C1, knot=.1, cap=(158, 134, 102)); bar = lambda x: 8.8
    for x, L, c in ((-3.7, 2.6, (112, 136, 146)), (-2.5, 3.3, (150, 118, 96)), (-1.3, 2.4, (140, 122, 104)), (1.9, 2.0, (98, 118, 136))): t = V(x, 0, bar(x) - (.9 if x < 1 else 2.0)); p.rope([V(x, 0, bar(x) + .2), t + V(0, 0, .0)], .05, sides=3); fish(p, t, L, c)
    for x, L, c, w in ((0, 4.6, (124, 112, 72), 0), (1.1, 3.4, (150, 104, 88), 1), (3.1, 4.6, (92, 112, 82), 2), (3.9, 2.6, (128, 118, 104), 3)): pts = [V(x + .5, .32, bar(x) - 1.2 - w * .2), V(x + .42, .28, bar(x) - .1), V(x + .15, 0, bar(x) + .34), V(x - .15, -.30, bar(x) - .2)] + [V(x - .1 + .34 * math.sin(k * 1.5 + w), -.34 + .1 * math.cos(k), bar(x) - .2 - L * k / 6) for k in range(1, 7)]; P, Q = resample(pts, [.05, .11, .16, .20, .22, .23, .22, .20, .17, .20], .42); Q[-1] = .10; p.tube(P, Q, sides=7, col=c, mat="Scale", smooth=True)
@prop(380)
def ReedBoat(p):  # 65 갈대 묶음으로 엮은 배와 노(길이 17)
    U = p.R.uniform; RD = (164, 146, 86); w = lambda t: 2.55 * max(0, 1 - abs(t) ** 2.3) ** .75 + .30; ri = lambda t: .55 + 2.7 * abs(t) ** 2.6; K = 9; hull = lambda t, a, k=0: V(t * 8.0 * (1 + .0 * a), (w(t) + k) * math.sin(a), ri(t) + (1 - math.cos(a)) * (1.75 - .5 * abs(t)) - k * .8 * math.cos(a))
    for i in range(K):
        a = lerp(-1.42, 1.42, i / (K - 1)); m = 13; pts = [hull(lerp(-1, 1, j / (m - 1)), a) for j in range(m)]; e0, e1 = pts[0], pts[-1]; pts = [e0 + V(-1.6, math.sin(a) * .5, .9 + .3 * math.cos(a * 2))] + pts + [e1 + V(1.6, math.sin(a) * .5, .9 + .3 * math.cos(a * 2))]; r = [.13] + [lerp(.20, .46, max(0, 1 - abs(lerp(-1, 1, j / (m - 1))) ** 3)) for j in range(m)] + [.13]; p.tube(pts, r, sides=6, col=tint(RD, U(.86, 1.12)), mat="Straw", smooth=True, rough=.05, cap=tint(RD, 1.1))
    for t in (-.86, -.55, -.2, .2, .55, .86): p.rope([hull(t, a, .42) for a in [lerp(-1.62, 1.62, j / 12) for j in range(13)]], .10, sides=5); p.rope([hull(t, a, -.42) for a in [lerp(-1.5, 1.5, j / 8) for j in range(9)]], .08, sides=4)
    for e in (-1, 1):
        for g in (0, 1): c = hull(e * (.97 + .07 * g), 0) + V(e * .3 * g, 0, .25 + .25 * g); p.rope([c + V(-.12 * math.sin(t) * e, math.cos(t) * .62, math.sin(t) * .55) for t in [TAU * j / 10 for j in range(11)]], .10, sides=5)
        for k in range(16): q = hull(e, 0) + V(e * U(.5, 1.2), U(-.45, .45), U(.4, 1.2)); p.tube([q, q + V(e * U(.8, 1.5), U(-.3, .3), U(.5, 1.0))], [.07, .025], sides=3, col=tint(RD, U(.8, 1.2)), mat="Straw", caps=False)
    A, B = V(-.6, .4, 5.6), V(2.6, -3.4, -.3); P, Q = resample([A, A.lerp(B, .5), B], [.17, .16, .16], 1.4); bark(p, P, Q, 7, (124, 98, 70), knot=.05, cap=(160, 130, 96)); d = (B - A).normalized(); s_ = d.cross(V(.7, .7, 0)).normalized(); post(p, B - d * 1.2, B + d * .9, .85, .18, (124, 98, 70))
@prop(381)
def ShellShields(p):  # 66 창 넷과 등딱지 방패 셋
    U = p.R.uniform; C1 = (96, 80, 62)
    def shell_(M, r, h, inside=False):
        n, m = 18, 6; vs, g = [V(0, 0, h)], []; o = U(0, 9)
        for k in range(1, m + 1): t = k / m; vs += [V(math.cos(TAU * j / n) * r * .82 * math.sin(t * math.pi / 2) * (1 + .04 * noise.noise(V(math.cos(TAU * j / n) + o, math.sin(TAU * j / n), 1))), math.sin(TAU * j / n) * r * math.sin(t * math.pi / 2), h * math.cos(t * math.pi / 2)) for j in range(n)]
        rm = len(vs); vs += [V(math.cos(TAU * j / n) * r * .82 * (1.09 + .02 * (j % 2)), math.sin(TAU * j / n) * r * (1.09 + .02 * (j % 2)), -.12) for j in range(n)]; f = [[0, 1 + j, 1 + (j + 1) % n] for j in range(n)] + [[1 + k * n + j, 1 + (k + 1) * n + j, 1 + (k + 1) * n + (j + 1) % n, 1 + k * n + (j + 1) % n] for k in range(m) for j in range(n)]; p.raw("Shell", [M @ v for v in vs], f, [(128, 120, 74)] * len(f), True)
        b = [V(math.cos(TAU * j / n) * r * .82 * 1.09, math.sin(TAU * j / n) * r * 1.09, -.14) for j in range(n)] + [V(math.cos(TAU * j / n) * r * .70, math.sin(TAU * j / n) * r * .86, h * .25) for j in range(n)] + [V(0, 0, h * .55)]; p.raw("Wood", [M @ v for v in b], [[(j + 1) % n, j, n + j, n + (j + 1) % n] for j in range(n)] + [[n + (j + 1) % n, n + j, 2 * n] for j in range(n)], [(92, 78, 58)] * (2 * n), True)
        su = lambda x, y: h * math.sqrt(max(0, 1 - min(1, (x / (r * .82)) ** 2 + (y / r) ** 2)) ) + .06
        if not inside:
            for (x0, y0), (x1, y1) in (((-1, .55), (1, -.35)), ((-1, -.45), (1, .4)), ((.15, 1), (-.2, -1))): L_ = [(lerp(x0, x1, k / 12) * r * .84, lerp(y0, y1, k / 12) * r * 1.02) for k in range(13)]; p.rope([M @ V(x, y, su(x, y)) for x, y in L_], .10, sides=5)
        else: [p.rope([M @ V(x, y * r, .05) for x, y in ((-r * .84, k), (0, k + .06), (r * .84, k))], .10, sides=5) for k in (-.35, .3)]; [p.stick(M @ V(x, -r * 1.0, .1), M @ V(x, r * 1.0, .1), .13, col=C1) for x in (-.5, .5)]
    shell_(at(1.5, -1.9, 2.7) @ rz(14) @ rx(66), 2.75, 1.25); shell_(at(-2.3, .2, 2.7) @ rz(200) @ rx(70), 2.5, 1.1, True); shell_(at(3.6, .9, 2.6) @ rz(64) @ rx(72), 2.4, 1.05)
    for a, b, k in (((-.5, -.9, -.3), (-2.4, .1, 9.0), 0), ((-.2, -.6, -.3), (-.4, .2, 8.0), 1), ((-.6, -.2, -.3), (1.7, .5, 10.0), 2), ((.1, .2, -.3), (3.0, .9, 8.6), 3)):
        A, B = V(*a), V(*b); P, Q = resample([A, A.lerp(B, .33) + V(U(-.12, .12), 0, 0), A.lerp(B, .66) + V(U(-.12, .12), 0, 0), B], [.19, .18, .17, .15], 1.6); bark(p, P, Q, 6, C1, knot=.10, cap=(156, 130, 98)); d = (B - A).normalized(); M = at(*B) @ d.to_track_quat("Z", "Y").to_matrix().to_4x4()
        if k < 3: p.chunk((.95, .34, 2.6), M @ at(0, 0, .9), outline=((-.18, 0), (-.50, .75), (-.36, 1.5), (0, 2.75), (.30, 1.7), (.48, .8), (.16, 0)), cuts=5, depth=(.02, .10), bevel=.12, rough=0, base=False, front=True, col=(150, 150, 146)); [p.wrap((0, 0, z), .24, .08, turns=2.4, m=M) for z in (-.9, -.25, .15)]
    p.wrap((0, 0, 0), .62, .11, turns=3, m=at(-.45, -.45, 3.1))
    for a, b in (((-3.9, -2.6, .3), (-.6, -.8, 2.6)), ((3.0, -3.0, .5), (.6, -4.4, .4) if False else (-1.0, -3.6, .3)), ((4.9, -1.2, .4), (3.0, -.6, 1.6))): A, B = V(*a), V(*b); p.tube([A, A.lerp(B, .5), B], [.17, .13, .14], sides=6, col=(150, 134, 104), mat="Bone", smooth=True); [p.ball(A + V(x, y, z), .22, col=(158, 142, 110), mat="Bone") for x, y, z in ((-.12, 0, .14), (.08, .1, -.12))]


@prop(382)
def LizardHut(p):  # 61 물 위 기둥 움막(마루 높이 5, 문 = 앞 -Y). 폭 15 · 깊이 15 · 높이 17
    U = p.R.uniform; W1, RD = (84, 74, 62), (146, 134, 100); Z0 = 5.0
    for x, y, h in ((-6.6, -6.6, 8.2), (6.6, -6.6, 7.6), (-6.8, 6.4, 7.0), (6.8, 6.4, 8.8), (-6.8, 0, 5.2), (6.8, 0, 5.2), (0, 6.6, 5.2), (2.6, -6.8, 5.2), (0, 0, 5.0)): P, Q = resample([V(x + U(-.2, .2), y, -1.2), V(x, y, 2.4), V(x + U(-.2, .2), y, h)], [.52, .46, .40], 1.6); bark(p, P, Q, 8, W1, knot=.1, cap=(146, 124, 96))
    for a, b in (((-6.6, -6.6, .6), (-6.8, 0, 4.4)), ((6.6, -6.6, 4.4), (6.8, 0, .6)), ((-6.6, -6.7, 4.2), (-2.6, -6.7, .8)), ((6.8, 0, 4.2), (6.8, 6.4, .9)), ((2.6, -6.8, .8), (6.4, -6.8, 4.0))): post(p, V(*a), V(*b), .5, .45, W1)
    for y in (-6.6, 0, 6.4): post(p, V(-8.2, y, 4.55), V(8.2, y, 4.55), .7, .7, W1)
    for i in range(15): x = -7.2 + i * 1.03; post(p, V(x, -7.9 + U(-.35, .35), Z0), V(x + U(-.08, .08), 7.7 + U(-.35, .35), Z0), .98, .34, tint((104, 92, 74), U(.8, 1.12)))
    prof = lambda t: (math.copysign(5.4 * (1 - abs(t) ** 2.4) ** .62 if abs(t) < 1 else 0, -1 if t < 0 else 1), 0)
    def ar(u): e = abs(u); x = 5.2 * math.sin(min(1, e) * math.pi / 2) ** .86; z = 9.6 * math.cos(min(1, e) * math.pi / 2) ** 1.0; return V(math.copysign(x, u), 0, Z0 + z)  # u: -1 왼쪽 밑 · 0 용마루 · 1 오른쪽 밑
    Y0, Y1 = -4.6, 6.6
    for s_ in (-1, 1):  # 짚 지붕: 층층이 겹친 결
        for r in range(6):
            u0, u1 = r / 6 * .98, min(1.0, (r + 1) / 6 * .98 + .07); n = 11; vs, fs = [], []
            for i in range(n + 1): y = lerp(Y0 - .8, Y1 + .5, i / n); a, b = ar(s_ * u0), ar(s_ * u1); nn = V((b - a).z * -s_, 0, (b - a).x * s_).normalized(); nn = nn if nn.x * s_ > 0 or nn.z > 0 else -nn; e = U(-.5, .35); vs += [a + V(0, y, 0) + nn * .12, a.lerp(b, .55) + V(0, y + U(-.1, .1), 0) + nn * (.42 + .06 * r), b + V(0, y + U(-.25, .25), 0) + (b - a).normalized() * e + nn * .50, b + V(0, y, 0) - nn * .05]
            for i in range(n): fs += [[i * 4 + k, i * 4 + k + 1, i * 4 + k + 5, i * 4 + k + 4] for k in range(3)]
            A, B, C = (vs[fs[0][k]] for k in range(3)); fs = fs if (B - A).cross(C - A).dot(V(s_, 0, .4)) > 0 else [q[::-1] for q in fs]; p.raw("Straw", vs, fs, [tint(RD, U(.84, 1.1)) for _ in fs], True)
            for i, e in ((0, -1), (n, 1)): q = vs[i * 4:i * 4 + 4]; q = q if (q[1] - q[0]).cross(q[2] - q[0]).y * e > 0 else q[::-1]; p.raw("Straw", q, [[0, 1, 2, 3]], [tint(RD, .8)])  # 짚 두께의 끝막이
        for ya, yb in ((Y0 - 1.0, Y0 + .15), (Y1 - .15, Y1 + .7)):  # 앞뒤로 내민 지붕의 안쪽(없으면 밑에서 볼 때 뚫려 보임)
            for r in range(6): a, b = ar(s_ * r / 6 * .98), ar(s_ * (r + 1) / 6 * .98); q = [a + V(0, ya, 0), b + V(0, ya, 0), b + V(0, yb, 0), a + V(0, yb, 0)]; q = q if (q[1] - q[0]).cross(q[2] - q[0]).dot(V(-s_, 0, -.6)) > 0 else q[::-1]; p.raw("Straw", q, [[0, 1, 2, 3]], [tint(RD, .62)])
        for y in (-3.4, .6, 4.6): p.rope([ar(s_ * t) + V(s_ * .55 * math.sin(min(1, t) * 1.5), y, .55 * math.cos(t * 1.5)) for t in [k / 10 for k in range(11)]], .11, sides=4)
    for y, s_ in ((Y0, -1), (Y1, 1)):  # 앞뒤 짚벽
        us = [k / 10 for k in range(-10, 11)]; door = lambda x: y < 0 and abs(x) < 1.55
        for k in range(len(us) - 1):
            a, b = ar(us[k] * .97), ar(us[k + 1] * .97); m = (a.x + b.x) / 2; lo = Z0 + (4.7 if door(m) else 0)
            if min(a.z, b.z) > lo - 1e-3 or True: q = [V(a.x, y, min(lo, a.z)), V(b.x, y, min(lo, b.z)), V(b.x, y + .12 * (k % 2), b.z), V(a.x, y + .12 * (k % 2), a.z)]; q = q if s_ < 0 else q[::-1]; p.raw("Straw", q, [[0, 1, 2, 3]], [tint(RD, U(.72, 1.0))]); "pc" in p.__dict__ and p.pc[-1].update(g=__import__("numpy").array([(v.z, v.x, 0) for v in q], "f"), R=.6)
        for z in (Z0 + 2.4, Z0 + 5.0, Z0 + 7.2): xx = 5.5 * math.cos(math.asin(min(1, (z - Z0) / 11.4))) ** .8 if False else next(abs(ar(t / 60).x) for t in range(60, -1, -1) if ar(t / 60).z >= z); [post(p, V(x0, y + s_ * .22, z), V(x1, y + s_ * .22, z), .34, .34, W1) for x0, x1 in (((-xx, -1.7), (1.7, xx)) if y < 0 and z < Z0 + 4.6 else ((-xx, xx),))]
    post(p, V(-1.75, Y0 - .3, Z0), V(-1.7, Y0 - .3, Z0 + 5.2), .5, .5, W1); post(p, V(1.75, Y0 - .3, Z0), V(1.7, Y0 - .3, Z0 + 5.2), .5, .5, W1); post(p, V(-2.3, Y0 - .3, Z0 + 5.0), V(2.3, Y0 - .3, Z0 + 5.0), .5, .5, W1); p.raw("Dark", [V(x, Y0 + .4, z) for x, z in ((-1.7, Z0), (1.7, Z0), (1.7, Z0 + 4.8), (-1.7, Z0 + 4.8))], [[0, 1, 2, 3]], [(22, 20, 18)])
    p.cloth(lambda u, v: V(lerp(-1.6, 1.6, u), Y0 - .32 + .10 * math.sin(u * 9), Z0 + 4.9 - v * (2.7 + .9 * abs(math.sin(u * 7)))), 9, 5, col=(128, 88, 74), ragged=.7)
    for y in (Y0 - .6, Y1 + .4): [post(p, V(e * 3.7, y, Z0 + 4.4), V(-e * 1.1, y, Z0 + 11.2), .52, .5, W1) for e in (-1, 1)]; p.wrap((0, y, Z0 + 9.8), .7, .14, turns=3)
    [bark(p, *resample([ar(e * .97) + V(e * .35, Y0 - .55, 0), ar(e * .7) + V(e * .5, Y0 - .55, .2), ar(e * .4) + V(e * .45, Y0 - .55, .4), ar(e * .06) + V(0, Y0 - .55, .5)], [.30, .28, .26, .22], 1.4), 6, W1, knot=.08) for e in (-1, 1)]
    hd = lambda u, v: (lambda t, y: ar(t) + V(.66 * math.sin(min(1, t) * 1.5), y, .62 * math.cos(t * 1.5)) + V(0, 0, .05 * math.sin(y * 2)))(lerp(.14, .74, v), lerp(-1.6, 4.6, u)); p.cloth(hd, 10, 8, col=(122, 90, 74), ragged=.55, th=.10)
    for x in (-3.9, -1.9): post(p, V(x, -8.6, -.6), V(x, -7.6, 5.6), .38, .38, W1)
    for i in range(6): z = .5 + i * .85; post(p, V(-4.4, -8.5 + z * .16, z), V(-1.4, -8.5 + z * .16, z + U(-.06, .06)), .30, .30, W1); [p.wrap((x, -8.5 + z * .16, z - .12), .27, .06, turns=1.3) for x in (-3.9, -1.9)]
    for i in range(15): a = U(0, 4); k = int(a); f = a - k; q = [V(-7.8, -7.8, 0), V(7.8, -7.8, 0), V(7.8, 7.8, 0), V(-7.8, 7.8, 0), V(-7.8, -7.8, 0)]; c = q[k].lerp(q[k + 1], f); p.hang(c + V(0, 0, Z0 + .05), U(1.4, 3.0), n=5, col=(96, 116, 52), w=.45)


@prop(383)
def LizardPost(p):  # 64 도마뱀 머리를 새긴 기둥(높이 15). 얼굴 = +X, 앞(-Y)에서 옆얼굴이 보임
    C1 = (128, 124, 98); n = 8; import numpy as np
    S = [([V(math.cos(TAU * i / n) * 1.45, math.sin(TAU * i / n) * 1.35, z) for z in (-.5, 3, 6, 7.7 + .5 * math.sin(i * 2.4))], [.86, .80, .78, .52], C1) for i in range(n)] + [([V(0, 0, -.5), V(0, 0, 5), V(-.25, 0, 9.4), V(-.45, 0, 12.2)], [1.95, 1.85, 1.62, 1.75], C1)]
    P_ = [(0, at(-.1, 0, 12.7), (2.15, 1.65, 1.75), 0, 0, .8), (0, at(1.9, 0, 12.75) @ ry(4), (2.5, 1.34, 1.18), 0, 0, .7), (0, at(3.7, 0, 12.55), (1.15, 1.02, .92), 0, 0, .5), (0, at(1.6, 0, 11.65) @ ry(-6), (2.3, 1.15, .72), 0, 0, .35), (0, at(.9, 0, 10.4), (1.35, 1.2, 1.7), 0, 0, .8)] + [(1, at(2.9, e * 1.05, 12.12) @ ry(3) @ rz(e * -9), (2.15, .55, .085), .04, 1, .07) for e in (-1, 1)] + [(0, at(1.05, e * 1.30, 13.35) @ ry(-12), (.86, .46, .62), 0, 0, .16) for e in (-1, 1)] + [(0, at(1.12, e * 1.64, 13.25), (.56, .26, .40), 0, 1, .06) for e in (-1, 1)] + [(0, at(1.14, e * 1.54, 13.25), (.46, .24, .33), 0, 0, .02) for e in (-1, 1)] + [(0, at(4.5, e * .52, 12.95), (.20, .20, .15), 0, 1, .05) for e in (-1, 1)]
    sculpt(p, S, P_, h=.14, k=.30, tris=3000, col=C1, ridge=0, bump=.05, bf=1.2, zcut=-.4, kind="clay"); [p.ball((1.16, e * 1.78, 13.25), .13, col=(26, 26, 22), mat="Dark", squash=(.6, .4, 1.5)) for e in (-1, 1)]
@prop(317)
def BentTree(p):  # 8 사람처럼 굽은 나무: 숙인 머리(눈구멍 · 벌린 입) · 늘어뜨린 팔
    S, E = [], []; U = p.R.uniform; C1 = mix(WB, (112, 98, 76), .4); q = [V(0, 0, -.4), V(-.3, 0, 4.4), V(-1.3, .1, 9.4), V(-1.7, .1, 13.6), V(-.2, 0, 17.6), V(3.0, 0, 20.4), V(5.0, 0, 21.6)]; r = [4.0, 3.0, 2.55, 2.6, 2.5, 2.2, 1.4]
    for k in range(4): S.append((*resample([c + DIR(TAU * k / 4 + i * .45) * rr * .40 for i, (c, rr) in enumerate(zip(q, r))], [x * .72 for x in r], 1.2), tint(C1, U(.9, 1.1))))
    for i in range(9): a = TAU * i / 9 + U(-.2, .2); d = DIR(a); w = V(-d.y, d.x, 0) * U(-1.2, 1.2); L = U(2.8, 5.6); S.append((*resample([d * (2.0 + L) + w - V(0, 0, .5), d * (2.0 + L * .66) + w + V(0, 0, .2), d * (1.9 + L * .28) + V(0, 0, .95), d * 1.5 + V(0, 0, 2.6)], [.14, .48, .85, .95], 1.0), C1))
    arms = (([(-2.0, -1.2, 15.2), (-3.4, -2.0, 13.2), (-4.0, -2.4, 11.0), (-2.6, -2.9, 9.4), (-1.3, -2.8, 8.0)], [.85, .72, .62, .52, .42]), ([(.4, -1.3, 16.6), (1.8, -2.4, 14.8), (3.4, -2.8, 12.4), (4.6, -2.8, 10.4), (6.6, -2.6, 10.6)], [.82, .70, .56, .46, .34]))
    for a, rr in arms: X = resample([V(*k) for k in a], rr, .9); S.append((*X, C1)); E.append((X, 4))
    for b, c, rr in (((-1.6, .2, 15.4), ((-4.4, .6, 18.0), (-4.6, .8, 21.0), (-6.4, 1.0, 23.4)), .72), ((.8, .3, 19.0), ((-.8, .8, 22.4), (-3.2, 1.0, 24.4), (-3.6, 1.0, 27.0)), .74), ((3.0, .3, 21.4), ((3.0, .9, 24.0), (4.4, 1.0, 26.2), (4.0, 1.1, 28.2)), .5), ((4.6, 0, 21.8), ((7.0, .6, 22.4), (9.0, .8, 23.8), (10.6, .8, 23.6)), .55)): X = resample([V(*b)] + [V(*k) for k in c], [rr, rr * .7, rr * .45, .12], 1.0); S.append((*X, C1)); E.append((X, 0))
    F_ = [(0, at(3.6, -1.95, 21.2), (.66, .75, .46), 0, 1, .10), (0, at(5.2, -1.45, 21.0), (.56, .70, .42), 0, 1, .10), (0, at(4.3, -1.95, 18.9) @ ry(-24), (1.05, .95, .60), 0, 1, .12), (0, at(4.6, -2.0, 20.1) @ ry(-24), (.30, .52, .74), 0, 0, .25), (1, at(4.2, -2.0, 21.95) @ ry(16), (1.6, .42, .28), .15, 0, .22)]
    sculpt(p, S, F_, h=.24, k=.40, tris=3600, col=C1)
    for (P, Q), fg in E:
        if fg: e = (P[-1] - P[-2]).normalized(); [twig(p, P[-1] - e * .1, e * .9 + V(U(-.5, .5), U(-.5, .5), U(-.6, .5)), U(1.4, 2.6), .17, C1, kids=0 if P[-1].x < 0 else 1, curl=1.0) for _ in range(fg)]
        else: twig(p, P[-1], P[-1] - P[-3], U(2.4, 3.8), Q[-1] * .95, C1, kids=2, curl=1.1); [twig(p, P[i], DIR(U(0, TAU)) * .8 + V(0, 0, .6), U(2.0, 3.6), max(.14, Q[i] * .45), C1, kids=2, curl=1.1) for i in (len(P) // 2, len(P) - 3)]


# ════════ 칠흑의 강어귀 ════════
BLACK, BLACK_D, SLIME = (74, 66, 60), (48, 42, 40), (112, 116, 62)
def mudbase(p, R, h=.7, sq=.8, col=(58, 50, 48), n=22, at_=(0, 0)):  # 질척한 검은 뻘 바닥(가장자리가 갈라져 흩어짐)
    U = p.R.uniform; o = U(0, 9); M = at(at_[0], at_[1], 0); vs = [M @ V(0, 0, h)]; m = 3
    for k in range(1, m + 1): t = k / m; vs += [M @ V(math.cos(TAU * i / n) * R * t * (1 + .30 * t * noise.noise(V(math.cos(TAU * i / n) * 2.2 + o, math.sin(TAU * i / n) * 2.2, 0)) + U(-.05, .05)), math.sin(TAU * i / n) * R * sq * t * (1 + .30 * t * noise.noise(V(math.cos(TAU * i / n) * 2.2 + o, math.sin(TAU * i / n) * 2.2, 0)) + U(-.05, .05)), (h * (1 - t ** 2) + .16 * h * U(-1, 1)) if k < m else -.10) for i in range(n)]
    p.raw("Mud", vs, [[0, 1 + i, 1 + (i + 1) % n] for i in range(n)] + [[1 + k * n + i, 1 + (k + 1) * n + i, 1 + (k + 1) * n + (i + 1) % n, 1 + k * n + (i + 1) % n] for k in range(m - 1) for i in range(n)], [col] * (n * m), True)
    for _ in range(5): a = U(0, TAU); q = M @ V(math.cos(a) * R * U(1.02, 1.2), math.sin(a) * R * sq * U(1.02, 1.2), 0); r = U(.25, .7); p.raw("Mud", [q + V(math.cos(TAU * i / 7) * r * U(.8, 1.3), math.sin(TAU * i / 7) * r * U(.5, .8), .0) for i in range(7)] + [q + V(0, 0, .14)], [[i, (i + 1) % 7, 7] for i in range(7)], [col] * 7, True)
@prop(391)
def DriftPile(p):  # 70 떠내려온 검은 나무 더미와 낡은 밧줄
    U = p.R.uniform; K = (86, 78, 74); S = []; mudbase(p, 7.2, .9, .72)
    L_ = (([(4.6, -1.6, -.3), (2.2, -.6, 1.7), (-.8, .3, 4.2), (-3.4, 1.0, 7.0), (-4.9, 1.4, 9.0)], [1.25, 1.15, 1.02, .82, .55]), ([(-3.2, -1.6, .2), (-.4, -1.2, 1.7), (2.8, -.7, 3.4), (5.8, -.2, 5.0), (7.2, 0, 5.8)], [.95, 1.0, .85, .62, .34]), ([(-3.6, -2.4, -.3), (-4.6, -1.9, 1.6), (-5.9, -1.3, 3.0)], [.78, .70, .42]), ([(.8, 1.6, -.2), (.9, 1.8, 3.2), (.4, 1.9, 6.0)], [.72, .56, .34]), ([(-5.4, 1.2, .1), (-1.6, 1.8, .9), (3.4, 1.4, 1.2), (6.0, .6, .5)], [.6, .72, .62, .3]))
    for q, r in L_: S.append((*resample([V(*a) for a in q], r, 1.1), tint(K, U(.85, 1.15))))
    import numpy as np
    def mod(D, X, Y, Z): return np.maximum(D, np.where(X < -3.4, ((Z - X * .9) - (12.6 + .5 * np.sin(Y * 6))) * .6, -9))
    sculpt(p, S, h=.18, k=.22, tris=2300, col=K, mod=mod)
    for (P, Q, _), ks in zip(S, ((.35, .55, .72, .88), (.5, .66, .8, .92), (.6, .9), (.4, .6, .8, .98), (.3, .7))):
        for t in ks: i = min(len(P) - 2, int(len(P) * t)); e = (P[i + 1] - P[i]).normalized(); twig(p, P[i], e * .3 + V(U(-.8, .8), U(-.6, .6), 1.0), U(2.0, 3.8), max(.14, Q[i] * .28), K, kids=2, curl=1.2)
    for i in range(16): a = U(0, TAU); q = V(math.cos(a) * U(3.5, 6.4), math.sin(a) * U(2.4, 4.4), .1); d = DIR(a + U(-1.2, 1.2)); p.tube([q - V(0, 0, .2), q + d * .8 + V(0, 0, U(.3, .8)), q + d * 1.8 + V(0, 0, U(-.1, .5))], [.13, .10, .03], sides=4, col=K, caps=False)
    R1 = (118, 108, 84)
    def rp(pts): q, _ = resample([V(*a) for a in pts], [1] * len(pts), .42); p.tube(q, .15, sides=6, col=R1, mat="Rope", smooth=True)
    P = S[0][0]; [p.tube([P[i] + (Matrix.Rotation(t, 3, (P[i + 1] - P[i]).normalized()) @ (P[i + 1] - P[i]).cross(V(0, 1, 0)).normalized()) * (S[0][1][i] + .16) for t in [TAU * k / 12 for k in range(13)]], .15, sides=6, col=R1, mat="Rope", smooth=True, caps=False) for i in (3, 4)]
    rp([(-4.4, .2, 7.6), (-3.8, -.6, 5.0), (-3.0, -1.4, 3.0), (-1.6, -1.8, 2.7), (-.4, -.9, 4.4)]); rp([(-5.4, .4, 7.4), (-6.0, -.2, 5.4), (-5.4, -1.0, 4.6), (-4.6, -1.4, 5.4)]); rp([(2.0, -1.8, 3.2), (2.4, -2.6, 1.4), (3.4, -3.2, .5), (5.0, -3.6, .3), (5.6, -2.8, .25)]); rp([(5.2, -.9, 4.8), (5.6, -1.2, 3.0), (5.2, -1.3, 1.6)]); rp([(1.8, -1.9, 3.0), (1.4, -2.7, 1.6), (.6, -3.2, .8)])
    for x, y, z in ((6.4, -.3, 5.2), (5.4, -.4, 4.6), (-5.2, 1.2, 8.6), (-4.4, .8, 7.6)): p.hang((x, y, z), 2.2, n=3, col=(82, 78, 62), w=.18)
@prop(392)
def MudDome(p):  # 73 갈라진 진흙 움집(지름 14, 문 = 앞 -Y)
    mudbase(p, 9.6, 1.1, .92); arch = [V(math.cos(t) * 2.0, -6.5 + .75 * math.sin(t), max(-.3, math.sin(t) * 3.4 + 1.3)) for t in [math.pi * i / 10 for i in range(11)]]; ar = [V(arch[0].x + .1, -6.3, -.4)] + arch + [V(arch[-1].x - .1, -6.3, -.4)]; import numpy as np
    sculpt(p, [([q for q in ar], [.62] * len(ar))], [(0, at(0, 0, .6), (6.9, 6.7, 8.2), 0, 0, .5), (0, at(0, 0, 2.4), (7.1, 6.9, 4.4), 0, 0, .8), (2, at(0, -5.4, 2.9) @ rx(90), (1.45, 1.45, 3.2), .2, 1, .15), (1, at(0, -5.4, .9), (1.45, 3.2, 2.2), .1, 1, .15)], h=.30, k=.3, tris=1900, mat="Mud", col=(126, 104, 86), bump=.32, bf=.42, ridge=0, kind="clay"); p.raw("Dark", [V(x, -3.4, z) for x, z in ((-1.7, 0), (1.7, 0), (1.7, 4.6), (-1.7, 4.6))], [[0, 1, 2, 3]], [(16, 13, 13)])
@prop(393)
def HarpoonNet(p):  # 74 작살 셋과 걸어 둔 그물(폭 14)
    U = p.R.uniform; C1 = (112, 96, 72); mudbase(p, 7.4, .8, .42); pl = lambda a, b, r, c=C1: bark(p, *resample([V(*a), V(*a).lerp(V(*b), .35) + V(U(-.14, .14), 0, 0), V(*a).lerp(V(*b), .7) + V(U(-.14, .14), 0, 0), V(*b)], [r, r * .95, r * .88, r * .75], 1.5), 7, c, knot=.10, cap=(160, 140, 108))
    pl((-6.4, .6, -.3), (-6.0, -.2, 7.8), .28); pl((-5.0, -.5, -.3), (-6.4, .3, 7.4), .26); pl((5.2, .5, -.3), (5.6, -.2, 9.4), .28); pl((6.6, -.5, -.3), (5.0, .3, 8.8), .26); pl((-7.0, 0, 6.6), (6.6, .1, 8.4), .25); [p.wrap((x, 0, z), .50, .10, turns=2.6) for x, z in ((-6.1, 6.4), (5.4, 7.7))]
    hz = lambda x: 6.6 + (x + 7) * .132
    for x0, x1, h, k in ((-3.9, -4.9, 10.2, 0), (-1.7, -3.1, 11.0, 1), (.4, -.7, 9.2, 2)):
        A, B = V(x0, -.75, -.3), V(x1, -.45, h); pl(A, B, .21, (128, 104, 76)); d = (B - A).normalized(); M = at(*B) @ d.to_track_quat("Z", "Y").to_matrix().to_4x4() @ rz(-90 if False else 0); X = Matrix((V(1, 0, 0), V(0, 1, 0), d)).transposed().to_4x4(); X.translation = B; p.wrap((0, 0, -.5), .25, .08, turns=3.2, m=X)
        if k == 0: p.chunk((.7, .2, 2.4), X @ at(0, 0, 1.0), outline=((-.12, 0), (-.16, .8), (-.48, .6), (-.16, 1.3), (-.40, 1.2), (0, 2.5), (.16, 1.4), (.14, 0)), cuts=0, bevel=0, rough=0, front=True, base=False, col=(196, 184, 156), mat="Bone")
        elif k == 1: p.chunk((1.2, .24, 2.2), X @ at(0, 0, .9), outline=((-.14, 0), (-.14, .9), (-.62, .5), (0, 2.3), (.62, .5), (.14, .9), (.14, 0)), cuts=0, bevel=0, rough=0, front=True, base=False, col=(120, 116, 116), mat="Iron")
        else: p.tube([X @ V(0, 0, -.2), X @ V(0, 0, .7), X @ V(.05, 0, 1.3)], [.20, .17, .20], sides=6, col=(188, 174, 142), mat="Bone", smooth=True); [p.ball(X @ V(e * .18, 0, 1.45), .24, col=(196, 182, 150), mat="Bone") for e in (-1, 1)]
    n, m = 11, 13; f = lambda u, v: V(lerp(.7, 5.4, u) + v * v * 1.9 * u + .5 * v * (u - .4), -.25 - .95 * v * math.sin(1.2 + u * 2.2), lerp(hz(lerp(.7, 5.4, u)) - 1.0 * math.sin(math.pi * u), .35 + 1.9 * (1 - u) ** 1.5, v)); c = (134, 122, 94); hole = lambda a, b: a + b > 16 and a < 7 and b > 7
    for i in range(-m, n + 1): q = [f((i + j) / n, j / m) for j in range(m + 1) if 0 <= i + j <= n and not hole(i + j, j)]; len(q) > 1 and p.tube(q, .045, sides=3, col=c, mat="Rope", caps=False)
    for i in range(0, n + m + 1): q = [f((i - j) / n, j / m) for j in range(m + 1) if 0 <= i - j <= n and not hole(i - j, j)]; len(q) > 1 and p.tube(q, .045, sides=3, col=c, mat="Rope", caps=False)
    [p.tube([f(u, k / 13) for k in range(14)], .08, sides=4, col=c, mat="Rope", caps=False) for u in (0, 1)]; p.tube([f(k / 11, 0) + V(0, 0, .02) for k in range(12)], .08, sides=4, col=c, mat="Rope", caps=False); [p.tube([f(u, .99 - .3 * g), f(u, .99 - .3 * g) + V(U(-.2, .2), 0, -U(.5, 1.1))], .04, sides=3, col=c, mat="Rope", caps=False) for u, g in ((.05, 1), (.2, .6), (.35, .4), (.12, 1.4))]
@prop(394)
def FrogEggs(p):  # 75 웅덩이에 낳은 알 무더기
    U = p.R.uniform; K = (62, 56, 54); n = 24; o = U(0, 9); vs, fs = [], []; prof = ((5.4, -.1), (4.9, .34), (4.2, .50), (3.7, .22), (3.4, .10))
    for k, (r, z) in enumerate(prof): vs += [V(math.cos(TAU * i / n) * r * (1 + (.20 if k == 0 else .10) * noise.noise(V(math.cos(TAU * i / n) * 2.4 + o, math.sin(TAU * i / n) * 2.4, 1)) + U(-.03, .03)), math.sin(TAU * i / n) * r * .72 * (1 + (.20 if k == 0 else .10) * noise.noise(V(math.cos(TAU * i / n) * 2.4 + o, math.sin(TAU * i / n) * 2.4, 1)) + U(-.03, .03)), z + (U(-.10, .14) if 0 < k < 3 else 0)) for i in range(n)]
    p.raw("Mud", vs, [[k * n + i, k * n + (i + 1) % n, (k + 1) * n + (i + 1) % n, (k + 1) * n + i] for k in range(len(prof) - 1) for i in range(n)], [K] * (n * (len(prof) - 1)), True); p.raw("Water", [V(math.cos(TAU * i / n) * 3.9, math.sin(TAU * i / n) * 3.9 * .72, .20) for i in range(n)], [list(range(n))], [(40, 48, 50)]); [p.stone(r, at(x, y, .1), flat=.5, col=K, mat="Dirt", cuts=5) for r, x, y in ((.55, -5.6, -1.6), (.45, 5.7, -1.2), (.6, 2.8, -4.4))]
    for z, R1, k, r in ((.62, 2.55, 14, .60), (.70, 1.5, 9, .62), (1.38, 1.85, 10, .60), (1.5, .75, 4, .62), (2.1, 1.0, 5, .58), (2.35, 0, 1, .6)):
        for i in range(k): a = TAU * i / k + z * 1.7 + U(-.1, .1); p.ball((math.cos(a) * R1 * U(.92, 1.06), math.sin(a) * R1 * .8 * U(.92, 1.06), z + U(-.08, .08)), r * U(.9, 1.08), col=(136, 152, 142), mat="FrogEgg", sub=2)
@prop(395)
def WreckBoat(p):  # 76 뻘에 반쯤 묻힌 부서진 나룻배(길이 17)
    M = at(0, 0, -.7) @ rx(13) @ ry(-5); n = 11; W0 = tint((112, 96, 78), .92); sec = lambda t: 3.0 * (1 - abs(t) ** 2.4) + .06; rise = lambda t: .4 + 1.9 * abs(t) ** 2.6
    for s in (-1, 1):
        for k in range(4):
            u0, u1 = k / 4, (k + 1) / 4
            for i in range(n):
                t0, t1 = i / n * 2 - 1, (i + 1) / n * 2 - 1
                if (s, k) in ((1, 3), (1, 2)) and 4 < i < 8 - (k == 2): continue
                if s < 0 and k == 3 and i in (2, 3): continue
                f = lambda t, u, e=0: M @ V(t * 8.4, s * (sec(t) * math.sin(u * 1.45) + .02 + e * math.sin(u * 1.45)), rise(t) + (1 - math.cos(u * 1.45)) * (2.9 + .7 * abs(t) ** 2) - e * math.cos(u * 1.45) * .9); q = [f(t0, u0, .16), f(t1, u0, .16), f(t1, u1), f(t0, u1), f(t0, u0, 0), f(t1, u0, 0), f(t1, u1, -.16), f(t0, u1, -.16)]; c = tint(W0, p.R.uniform(.72, 1.1)); fc = [[0, 1, 2, 3], [7, 6, 5, 4], [3, 2, 6, 7], [0, 4, 5, 1]]; p.raw("Wood", q, fc if s < 0 else [g[::-1] for g in fc], [c, tint(c, .7), tint(c, 1.15), tint(c, .7)])
    for i in range(6): t = -0.75 + i * .3; w = sec(t); p.tube([M @ V(t * 8.4, w * math.sin(a) * .93, rise(t) + (1 - math.cos(a)) * (2.8 + .7 * t * t) + .1) for a in [1.45 * (j / 4 - 1) for j in range(9)]], .2, sides=4, col=tint(W0, .8))
    for t in (-.42, .3): plank(p, V(t * 8.4, -sec(t) * .92, 2.5 + rise(t) - .4), V(t * 8.4, sec(t) * .92, 2.4 + rise(t) - .4), 1.3, .24, tint(W0, 1.05), M)
    p.tube([M @ V(t * 8.8, 0, rise(t) + .1 + (3.2 * max(0, abs(t) - .86) / .14)) for t in [-1 + i * .2 for i in range(11)]], .26, sides=5, col=tint(W0, .75)); p.ground_patch(9.2, 1.1, col=BLACK_D, n=20, rings=4, squash=.5); p.stick(V(3, -3.6, .3), V(8.6, -5.4, .3), .16, col=W0, tip=1)
@prop(396)
def FishLamp(p):  # 77 물고기 부레로 만든 등불(높이 11). 불빛 = (-3.4, 0, 6.6)
    U = p.R.uniform; C1 = (112, 98, 72); mudbase(p, 2.6, .5, .7, n=16); pl = lambda q, r, k=8: bark(p, *resample([V(*a) for a in q], r, 1.3), k, C1, knot=.12, cap=(160, 140, 104)); pl([(.7, 0, -.4), (.5, .05, 2.6), (.1, 0, 5.6), (-.1, .05, 8.4), (-.3, 0, 10.4)], [.42, .36, .32, .29, .24]); pl([(.9, -.15, 8.9), (-1.6, -.2, 10.0), (-4.2, -.2, 11.0)], [.24, .25, .20], 7); pl([(.1, .1, 6.6), (-.9, .05, 8.0), (-1.7, 0, 9.6)], [.17, .17, .15], 6); p.wrap((-.2, 0, 9.0), .42, .09, turns=3); [p.rope([V(-3.5 + .30 * math.cos(t) * .5, -.2 + .30 * math.cos(t), 10.7 + .30 * math.sin(t)) for t in [TAU * i / 8 for i in range(9)]], .08, sides=5) for _ in (0,)]; p.rope([V(-3.45, -.2, 10.5), V(-3.4, -.1, 9.4)], .08, sides=5)
    X = at(-3.4, 0, 9.3); prof = ((0, .10, .10), (.5, .46, .30), (1.0, .72, .46), (1.7, .92, .58), (2.6, .90, .56), (3.4, .62, .40), (4.1, .26, .18), (4.4, .16, .10)); n = 10; vs = [X @ V(math.cos(TAU * j / n) * a, math.sin(TAU * j / n) * b, -z) for z, a, b in prof for j in range(n)]; f = [[k * n + (j + 1) % n, k * n + j, (k + 1) * n + j, (k + 1) * n + (j + 1) % n] for k in range(len(prof) - 1) for j in range(n)]; f = f if (vs[f[20][1]] - vs[f[20][0]]).cross(vs[f[20][2]] - vs[f[20][0]]).dot(vs[f[20][0]] - (X @ V(0, 0, -1.6))) > 0 else [q[::-1] for q in f]; mid = lambda i: 2 <= i // n <= 4; p.raw("Glow", vs, [q for i, q in enumerate(f) if mid(i)], [(214, 232, 96)] * sum(mid(i) for i in range(len(f))), True); p.raw("Scale", vs, [q for i, q in enumerate(f) if not mid(i)], [(150, 152, 84)] * sum(not mid(i) for i in range(len(f))), True)
    fn = lambda pts: p.raw("Scale", [X @ V(a, 0, -b) for a, b in pts], [list(range(len(pts))), list(range(len(pts)))[::-1]], [(128, 130, 72)] * 2); fn([(-.14, 4.2), (-.62, 5.5), (0, 5.0), (.62, 5.5), (.14, 4.2)]); fn([(.86, 1.4), (1.36, 1.7), (1.30, 2.8), (.84, 2.7)]); fn([(-.86, 2.0), (-1.2, 2.5), (-.84, 2.9)]); [p.tube([X @ V(math.cos(a) * r1 * 1.04, math.sin(a) * r2 * 1.04, -z) for z, r1, r2 in prof[1:7]], .045, sides=3, col=(74, 72, 46), mat="Rope", caps=False) for a in [TAU * i / 5 + .3 for i in range(5)]]; [p.ball(X @ V(-.30, e * .32, -.62), .13, col=(30, 30, 26), mat="Dark") for e in (-1, 1)]; p.wrap((-3.4, 0, 8.7), .52, .07, turns=2)
@prop(397)
def FishTrap(p):  # 78 나뭇가지로 엮은 통발(길이 9)
    M = at(0, 0, 2.2) @ ry(82) @ rz(20); n = 13; rr = lambda t: 2.5 * (1 - .82 * t ** 1.6)
    for i in range(n): a = TAU * i / n; p.tube([M @ V(math.cos(a) * rr(t), math.sin(a) * rr(t), -4.2 + 8.6 * t) for t in (0, .2, .45, .7, .9, 1.0)], [.12, .12, .11, .1, .08, .05], sides=3, col=tint((112, 92, 66), p.R.uniform(.75, 1.1)), caps=False)
    for t in (0, .14, .3, .48, .66, .84): p.tube([M @ V(math.cos(a) * (rr(t) + .1), math.sin(a) * (rr(t) + .1), -4.2 + 8.6 * t) for a in [TAU * i / 14 for i in range(15)]], .13, sides=4, col=tint((104, 84, 58), p.R.uniform(.8, 1.1)), caps=False)
    [p.tube([M @ V(math.cos(a) * 2.4, math.sin(a) * 2.4, -4.2), M @ V(math.cos(a) * .7, math.sin(a) * .7, -1.6)], [.1, .04], sides=3, col=(120, 100, 72), caps=False) for a in [TAU * i / 9 for i in range(9)]]; p.ground_patch(5, .6, col=BLACK_D, n=14, rings=2, squash=.6)


@prop(398)
def BigFishBones(p):  # 71 뻘에 묻힌 큰 물고기 뼈(길이 20). 머리 = -X
    U = p.R.uniform; B = (156, 150, 124); mudbase(p, 10.4, 1.5, .46, n=26, at_=(.8, .4)); T_ = lambda q, r, k=5, st=.8, c=B: p.tube(*resample([V(*a) for a in q], r, st), sides=k, col=tint(c, U(.9, 1.08)), mat="Bone", smooth=True); M = at(-6.6, -.2, 2.9) @ ry(2)
    sculpt(p, (), [(0, M @ at(.6, 0, .4), (3.0, 1.45, 2.5), 0, 0, .3), (0, M @ at(-1.8, 0, -.1), (1.9, 1.05, 1.45), 0, 0, .7), (0, M @ at(-.6, 0, 1.7), (1.7, .5, .9), 0, 0, .4), (1, M @ at(-2.8, 0, -1.2) @ ry(14), (2.8, 2.2, .55), .1, 1, .2), *[(0, M @ at(-.75, e * 1.25, .85), (.85, .75, .85), 0, 1, .15) for e in (-1, 1)], *[(0, M @ at(2.6, e * 1.35, .1), (1.1, .55, 1.7), 0, 1, .25) for e in (-1, 1)], (0, M @ at(-1.9, 0, -2.1) @ ry(10), (2.0, .95, .62), 0, 0, .15)], h=.17, k=.25, tris=1500, mat="Bone", col=B, bump=.10, bf=.8, zcut=-.2)
    for e in (-1, 1):
        p.ball(M @ V(-.75, e * .74, .85), .62, col=(22, 20, 20), mat="Dark"); T_([M @ V(2.0, e * 1.4, 2.0), M @ V(3.0, e * 1.65, .5), M @ V(2.8, e * 1.5, -1.2), M @ V(1.5, e * 1.2, -2.2)], [.22, .34, .34, .18], 6)
        for i in range(7): x = -3.4 + i * .42; y = e * (.45 + .07 * i); h = U(.55, .95) * (1.35 if i in (0, 2) else 1); p.tube([M @ V(x, y, -.95 + .05 * i), M @ V(x - .05, y, -.95 - h)], [.13, .015], sides=4, col=(196, 188, 160), mat="Bone"); p.tube([M @ V(x + .15, y * .9, -1.75), M @ V(x + .1, y * .9, -1.75 + h * .8)], [.12, .015], sides=4, col=(196, 188, 160), mat="Bone")
        T_([(-3.0, e * 1.3, 1.6), (-1.6, e * 2.2, 1.0), (-.4, e * 3.0, .9)], [.16, .12, .05]); [T_([(-3.0 + .1 * k, e * 1.3, 1.5 - .1 * k), (-1.7 + .25 * k, e * (2.3 + .1 * k), .9), (-.6 + .5 * k, e * (2.9 + .15 * k), .7)], [.10, .08, .02], 4) for k in range(1, 5)]
    sp, _ = resample([V(-3.6, 0, 3.4), V(-1, 0, 3.7), V(3, .1, 3.5), V(7, .3, 3.3), V(10.4, .5, 4.0)], [1] * 5, .74)
    for i, q in enumerate(sp):
        t = i / (len(sp) - 1); p.ball(q, lerp(.34, .20, t), col=tint(B, U(.88, 1.06)), mat="Bone", squash=(.85, 1, 1)); h = 2.9 * math.sin(math.pi * min(1, .28 + t * .80)) * (1 if t < .62 else .55) + .4; T_([q, q + V(.35, 0, h * .55), q + V(.95, 0, h)], [.13, .10, .02], 4)
        if t < .82: w = 1.75 * (1 - t) ** .55; [T_([q + V(0, e * .2, 0), q + V(.12, e * w * .85, -.45), q + V(.35, e * w, -1.4 * (1 - .4 * t)), q + V(.75, e * w * .72, -2.9 * (1 - .45 * t))], [.13, .15, .13, .05], 5) for e in (-1, 1)]
    for k in range(7): a = lerp(-.55, 1.15, k / 6); L = 3.0 - 1.0 * math.sin(math.pi * k / 6); T_([sp[-1], sp[-1] + V(math.cos(a) * L * .5, .1, math.sin(a) * L * .55 + .1), sp[-1] + V(math.cos(a) * L * .9, .15, math.sin(a) * L)], [.17, .12, .02], 4)


# ════════ 황혼의 비탈길 ════════
@prop(401)
def LedgeRock(p):  # 79 켜켜이 갈라진 바위턱(폭 24, 윗면 높이 8.6)
    U = p.R.uniform
    for x, y, w, d, z0, z1 in ((-8.4, -.6, 7.4, 8.6, -1, 3.6), (-8.0, -.2, 7.0, 8.4, 3.4, 6.4), (-8.2, .2, 7.6, 8.6, 6.2, 8.6), (-2.0, -1.4, 6.6, 9.0, -1, 4.6), (-1.6, -1.0, 6.4, 9.0, 4.4, 8.4), (4.2, -.6, 6.6, 8.6, -.6, 2.8), (4.0, -1.0, 6.4, 8.8, 2.6, 4.7), (4.3, -.7, 6.8, 8.6, 4.5, 6.5), (4.6, -.2, 7.2, 8.8, 6.3, 8.4), (9.4, .2, 6.0, 7.4, 1.6, 4.4), (10.0, .4, 6.6, 7.8, 4.2, 6.4), (10.6, .8, 7.6, 7.8, 6.2, 8.3), (-9.6, 2.0, 5.2, 5.0, 8.4, 9.9), (-9.0, 2.2, 4.0, 4.0, 9.7, 11.0), (-10.6, -4.2, 3.0, 2.6, -.8, 1.4), (-6.4, -5.4, 3.2, 2.4, -.8, 1.0)): p.chunk((w * U(.99, 1.03), d, z1 - z0), at(x + U(-.15, .15), y + U(-.25, .25), (z0 + z1) / 2) @ rz(U(-2.5, 2.5)), cuts=7, depth=(.02, .10), bevel=.13, rough=.22, jit=.05, base=False, col=tint(ROCK, U(.9, 1.07)))
    [p.tuft((x, y, z), 9, 1.9, col=(150, 126, 76), lean=.8) for x, y, z in ((-6.0, -.4, 8.5), (-4.6, 1.0, 8.5), (-8.2, -2.0, 8.4), (6.8, -4.6, 4.6), (7.6, -4.2, 6.3), (1.0, 2.0, 8.3))]
@prop(402)
def DryWall(p):  # 80 납작돌로 쌓은 낮은 돌담(길이 18, 왼쪽이 높고 가운데가 낮음)
    U = p.R.uniform; top = lambda x: 5.6 - 3.3 * ss_((x + 6.4) / 6.0) + 1.9 * ss_((x - 3.4) / 1.8) - .8 * ss_((x - 8.0) / 1.4); z, r = -.2, 0
    while z < 5.6:
        h = U(.72, 1.02) * (1.15 if r == 0 else 1); x = -9.2 + (.7 if r % 2 else 0) * U(.4, 1)
        while x < 9.0:
            w = U(1.5, 3.1); c = x + w / 2; x += w
            if z + h * .5 < top(c): p.chunk((w * .985, U(1.9, 2.5), h * .985), at(c, U(-.16, .16) - .10 * (c * .18) ** 2 * .3, z + h / 2) @ rz(U(-4, 4)) @ ry(U(-2.5, 2.5)), cuts=2, depth=(.03, .14), bevel=.14, rough=0, jit=.06, col=tint(ROCK, U(.82, 1.10)), base=False)
        z += h * .97; r += 1
    [p.stone(q, at(a, b, q * .3), flat=.6, cuts=6) for q, a, b in ((.75, -8.0, -2.4), (.4, -5.8, -2.6), (.8, 2.6, -2.6), (.95, 9.6, -1.0))]; [p.tuft((x, -1.4, 0), 6, 1.3, col=(150, 126, 76), lean=.8) for x in (-7.0, .8)]
@prop(403)
def WindTree(p):  # 81 바람에 휜 나무(어두운 잎이 몇 장 남음)
    U = p.R.uniform; C1 = (112, 98, 80); q = [V(3.4, 0, -.4), V(2.6, .1, 2.6), V(.6, .2, 5.0), V(-1.6, .1, 7.4), V(-2.6, 0, 10.4), V(-2.0, 0, 13.4)]; r = [2.0, 1.55, 1.30, 1.15, .95, .70]; S, E = [], []
    for k in range(3): S.append((*resample([c + DIR(TAU * k / 3 + i * .5) * rr * .42 for i, (c, rr) in enumerate(zip(q, r))], [x * .74 for x in r], 1.0), tint(C1, U(.92, 1.08))))
    for a in (-.2, .7, 1.7, 2.6, 3.5, 4.4, 5.3): d = DIR(a); w = V(-d.y, d.x, 0) * U(-1, 1); L = U(2.6, 5.0) * (1.2 if abs(a) < 1 else 1); S.append((*resample([V(3.3, 0, 0) + d * (1.4 + L) + w - V(0, 0, .5), V(3.3, 0, 0) + d * (1.4 + L * .7) + w * .8 + V(0, 0, .12), V(3.3, 0, 0) + d * (1.3 + L * .32) + V(0, 0, .65), V(3.2, 0, 1.6) + d * .8], [.10, .34, .56, .7], .9), C1))
    for b, c in (((-2.2, 0, 11.8), ((-.4, -.8, 15.2), (3.0, -1.2, 17.2), (6.4, -1.2, 17.0), (8.8, -1.0, 15.8))), ((-2.0, 0, 13.0), ((-1.6, .8, 16.4), (.8, 1.2, 19.0), (4.0, 1.4, 20.0), (7.0, 1.2, 19.4))), ((-2.4, .1, 10.0), ((.2, .9, 12.2), (3.2, 1.3, 13.4), (6.2, 1.4, 13.0), (8.2, 1.2, 12.0))), ((-1.4, 0, 7.4), ((.8, -.9, 8.6), (3.4, -1.3, 9.0), (5.6, -1.3, 8.4))), ((-2.2, .1, 8.6), ((-4.8, .3, 9.4), (-6.6, .4, 11.6), (-6.2, .4, 14.0))), ((-2.0, 0, 13.2), ((-3.6, -.4, 16.2), (-3.2, -.5, 18.8), (-1.2, -.6, 20.6))), ((-.6, .2, 5.8), ((-3.8, -.6, 6.0), (-6.2, -.8, 7.0), (-7.0, -.8, 8.8)))): X = resample([V(*b)] + [V(*k) for k in c], [.62, .48, .34, .22, .08][:len(c) + 1], 1.0); S.append((*X, C1)); E.append(X)
    sculpt(p, S, h=.18, k=.28, tris=2600, col=C1)
    for P, Q in E:
        for t in (.35, .5, .64, .78, .9, 1.0): i = min(len(P) - 2, int((len(P) - 1) * t)); e = (P[i + 1] - P[i]).normalized(); T_ = twig(p, P[i], e * .8 + V(.35, U(-.5, .5), U(-.1, .8)), U(1.6, 3.2), max(.10, Q[i] * .5), C1, kids=1, sides=3, curl=1.1); U(0, 1) < .55 and [leaf(p, T_[-1] + V(U(-.2, .2), U(-.2, .2), 0), V(U(.2, 1), U(-.5, .5), U(-1, -.1)), V(U(-.4, .4), U(-1, 1), .4), U(.6, .95), U(.32, .46), tint((74, 74, 50), U(.8, 1.2))) for _ in range(2)]
@prop(404)
def EarthSteps(p):  # 84 통나무 옆대와 흙 계단(폭 11, 다섯 단, 뒤로 올라가며 높이 8)
    U = p.R.uniform; W1 = (92, 74, 60); E1 = (124, 108, 88); n = 5; dy, dz = 2.7, 1.55; Y = lambda i: -5.4 + i * dy
    for i in range(n): p.raw("Dirt", [V(x + U(-.1, .1), y, z) for x, y, z in ((-4.6, Y(i) - .1, i * dz + .95), (4.6, Y(i) - .1, i * dz + .95), (4.6, Y(i) + dy, i * dz + 1.15), (-4.6, Y(i) + dy, i * dz + 1.15), (0, Y(i) + dy * .5, i * dz + 1.12))], [[0, 1, 4], [1, 2, 4], [2, 3, 4], [3, 0, 4]], [tint(E1, U(.95, 1.08))] * 4, True); P, Q = resample([V(-4.9, Y(i) - .25, i * dz + .55), V(0, Y(i) - .3 + U(-.1, .1), i * dz + .60), V(4.9, Y(i) - .25, i * dz + .55)], [.62, .58, .6], 1.8); bark(p, P, Q, 8, tint(W1, U(.88, 1.1)), knot=.10, cap=(148, 126, 98)); p.raw("Dirt", [V(-4.8, Y(i) - .2, i * dz - .8), V(4.8, Y(i) - .2, i * dz - .8), V(4.8, Y(i) - .2, i * dz + .5), V(-4.8, Y(i) - .2, i * dz + .5)], [[0, 1, 2, 3]], [tint(E1, .75)]); [bark(p, [V(s_ * 3.9, Y(i) - 1.05, i * dz - .8), V(s_ * 3.9, Y(i) - 1.0, i * dz + 1.35)], [.36, .33], 7, W1, knot=.08, cap=(152, 130, 102)) for s_ in (-1, 1)]
    for s_ in (-1, 1): P, Q = resample([V(s_ * 5.2, Y(0) - 1.6, .2), V(s_ * 5.25, Y(2), 2 * dz + 1.3), V(s_ * 5.2, Y(n) - .2, n * dz + .9)], [.62, .58, .52], 2.0); bark(p, P, Q, 8, W1, knot=.12, cap=(150, 128, 100))
    m = 7
    for s_ in (-1, 1):  # 옆 흙비탈
        g = [[V(s_ * lerp(5.0, 8.4 + .5 * noise.noise(V(j * .8, s_, 3)), i / 3), lerp(Y(0) - 2.4, Y(n) + .2, j / m), max(-.1, lerp(lerp(-.1, n * dz + .9, j / m), -.1, (i / 3) ** 1.3)) + (.22 * noise.noise(V(i * .9, j * .9, s_)) if 0 < i < 3 else 0)) for j in range(m + 1)] for i in range(4)]; f = [[i * (m + 1) + j, (i + 1) * (m + 1) + j, (i + 1) * (m + 1) + j + 1, i * (m + 1) + j + 1] for i in range(3) for j in range(m)]; p.raw("Dirt", [q for r in g for q in r], f if s_ > 0 else [q[::-1] for q in f], [E1] * len(f), True)
    p.raw("Dirt", [V(x, y, z) for x, y, z in ((-7.6, Y(0) - 3.6, -.05), (7.0, Y(0) - 3.9, -.05), (6.2, Y(0) - .9, .35), (-6.2, Y(0) - .9, .35))], [[0, 1, 2, 3]], [E1], True); [p.tuft((s_ * U(5.7, 6.6), y, z), 7, 1.3, col=(156, 130, 82), lean=.8) for s_, y, z in ((1, 1.0, 4.4), (1, -3.0, 1.8), (-1, 3.4, 5.4), (1, 5.4, 7.0))]; [p.stone(r, at(x, y, z), flat=.6, cuts=5) for r, x, y, z in ((.3, 1.6, -7.8, .1), (.24, -2.8, -8.2, .1), (.3, 6.4, -1.0, 2.2))]
def flatstack(p, x, y, h, r0, r1, t0=.62):  # 납작한 돌을 겹겹이 쌓은 탑
    U = p.R.uniform; z = -.15
    while z < h: t = max(0, z / h); r = lerp(r0, r1, t ** .85) * U(.80, 1.16); q = lerp(t0, t0 * .72, t) * U(.8, 1.25); p.chunk((r * 2.25, r * U(1.5, 1.95), q), at(x + U(-.16, .16) * r, y + U(-.12, .12) * r, z + q / 2) @ rz(U(-38, 38)) @ rx(U(-4, 4)) @ ry(U(-5, 5)), cuts=7, depth=(.05, .26), bevel=.18, rough=0, jit=.12, col=tint(ROCK, U(.80, 1.10)), base=False); z += q * .92
@prop(405)
def StoneStackA(p): flatstack(p, 0, 0, 10.6, 2.9, .75); p.chunk((1.9, .8, 3.6), at(2.9, -1.0, 1.3) @ ry(-16), cuts=6, bevel=.14, rough=.2, base=False, col=tint(ROCK, .92)); [p.stone(r, at(a, b, r * .3), flat=.6, cuts=6) for r, a, b in ((.8, -3.0, -1.4), (.5, .6, -2.9), (.42, 4.6, -.6))]
@prop(406)
def StoneStackB(p): flatstack(p, 0, 0, 5.6, 2.0, .6, .5); flatstack(p, 3.0, -1.0, 2.4, 1.3, .5, .42); [p.stone(r, at(a, b, r * .3), flat=.6, cuts=6) for r, a, b in ((.5, -2.4, -1.0), (.4, 1.2, -2.4))]
def waxcandle(p, x, y, z, h, r=.26):  # 촛농이 흘러내린 초
    U = p.R.uniform; c = (216, 196, 150); n = 9; prof = ((r * 1.55, 0), (r * 1.18, .10), (r, h * .35), (r * .96, h * .82), (r * 1.10, h), (r * .7, h * .95), (.001, h * .92)); vs = [V(x + math.cos(TAU * i / n) * a * U(.93, 1.08), y + math.sin(TAU * i / n) * a * U(.93, 1.08), z + b + (U(-.10, .06) * h if k == 4 else 0)) for k, (a, b) in enumerate(prof) for i in range(n)]; p.raw("Wax", vs, [[k * n + i, k * n + (i + 1) % n, (k + 1) * n + (i + 1) % n, (k + 1) * n + i] for k in range(len(prof) - 1) for i in range(n)], [c] * (n * (len(prof) - 1)), True); [p.tube([V(x + math.cos(a) * r * 1.06, y + math.sin(a) * r * 1.06, z + h * .96), V(x + math.cos(a) * r * 1.16, y + math.sin(a) * r * 1.16, z + h * U(.35, .6)), V(x + math.cos(a) * r * 1.2, y + math.sin(a) * r * 1.2, z + h * U(.1, .3))], [r * .16, r * .24, r * .20], sides=5, col=tint(c, 1.05), mat="Wax", smooth=True) for a in (U(0, 2), U(2.2, 4), U(4.2, 6))]; p.tube([V(x, y, z + h * .9), V(x + .03, y, z + h + r * .9)], .035, sides=3, col=(44, 38, 34), mat="Dark")
@prop(407)
def Shrine(p):  # 86 빈 기도집(높이 13)과 다 탄 초
    U = p.R.uniform; p.chunk((9.4, 5.2, 3.2), at(0, 0, 1.1), cuts=9, depth=(.02, .08), bevel=.08, rough=.45, base=False); p.chunk((10.8, 6.2, 1.15), at(0, -.2, 3.2), cuts=9, depth=(.01, .06), bevel=.20, rough=.5, base=False)
    for s_ in (-1, 1): z = 3.75; [(p.chunk((2.25, 3.9, h * .985), at(s_ * 3.2 + U(-.06, .06), .5, z0 + h / 2), cuts=5, depth=(.02, .08), bevel=.10, rough=.35, base=False)) for z0, h in ((3.75, 2.2), (5.9, 2.3), (8.15, 1.7))]
    n = 5
    for i in range(n): a0, a1 = math.pi * i / n, math.pi * (i + 1) / n; m = 3; ri, ro = 2.15, 4.3 + (.42 if i == 2 else 0); pts = [(math.cos(lerp(a0, a1, (k + .02) / m)) * ro, math.sin(lerp(a0, a1, (k + .02) / m)) * ro) for k in range(m + 1)] + [(math.cos(lerp(a1, a0, (k + .02) / m)) * ri, math.sin(lerp(a1, a0, (k + .02) / m)) * ri) for k in range(m + 1)]; p.chunk((4, 3.9, 4), at(0, .5, 9.75 + 0) @ at(0, 0, 2.0), outline=[(x, z) for x, z in pts], cuts=0, bevel=.05, rough=0, jit=0, front=True, base=False, col=tint(ROCK, U(.9, 1.08)))
    p.chunk((4.8, 1.0, 9.2), at(0, 2.0, 7.4), cuts=2, depth=(.01, .03), bevel=.05, rough=.3, front=True, base=False, col=ROCK_D); [waxcandle(p, *q) for q in ((-4.5, -2.6, 3.75, 1.5), (-2.6, -2.4, 3.75, 1.7), (-1.6, -1.0, 3.75, 2.2), (-.8, -1.6, 3.75, 1.0), (1.9, -2.6, 3.75, 1.7), (3.0, -2.4, 3.75, 1.4), (-4.4, -4.2, 0, 1.8), (-3.6, -4.0, 0, 1.0), (1.8, -4.4, 0, 1.3))]; p.ground_patch(7.6, .3, col=(112, 98, 78), n=18, rings=2, squash=.7, m=at(0, -.6, -.05))
@prop(408)
def StaffRow(p):  # 87 꽂아 둔 순례자 지팡이들
    for i, (x, y, h, l) in enumerate(((-3.6, .3, 6.6, 9), (-1.9, -.4, 7.4, -4), (0, .2, 8.0, 3), (1.7, -.2, 7.0, -7), (3.4, .4, 6.4, 6))):
        M = at(x, y, 0) @ ry(l) @ rx(p.R.uniform(-5, 5)); q, r = resample([M @ V(0, 0, -.6), M @ V(.12, .05, h * .4), M @ V(-.1, 0, h * .75), M @ V(.1, 0, h)], [.2, .19, .17, .15], 1.6); bark(p, q, r, 6, tint((122, 98, 74), p.R.uniform(.85, 1.1)), knot=.12)
        if i % 2 == 0: p.stick(M @ V(0, 0, h - .7), M @ V(.7, 0, h + .5), .13, col=(122, 98, 74))
        else: p.ball(M @ V(.05, 0, h + .12), .34, col=(128, 102, 76), mat="Wood", squash=(1.25, .9, .85), noisy=.35); p.ball(M @ V(.42, .05, h + .25), .22, col=(122, 98, 74), mat="Wood", noisy=.3)
        c = ((134, 78, 66), (92, 104, 92), (150, 130, 96), (100, 92, 116), (140, 104, 66))[i]; o = p.R.uniform(0, 6); z0 = h - 1.0; p.wrap((0, 0, z0 - .2), .24, .08, 2, M); [p.cloth(lambda u, v, e=e, o=o, M=M: M @ V((u - .5) * .42 + e * (.25 + .5 * v), .2 * math.sin(v * 5 + o + e), z0 - v * p_L), 2, 5, col=tint(c, .95), th=.04) for e, p_L in ((-1, 2.4), (.7, 1.7))]
    p.ground_patch(5.4, .35, col=DIRT, n=16, rings=2, squash=.45)
@prop(409)
def CandlePost(p):  # 88 초를 넣는 돌기둥(높이 10.4). 촛불 = (0, -1.2, 8.7)
    U = p.R.uniform; import numpy as np
    sculpt(p, (), [(1, at(0, 0, 4.8), (1.75, 1.75, 5.5), .16, 0, .05), (1, at(0, -1.6, 7.7), (.82, 1.25, .95), .05, 1, .05), (2, at(0, -1.6, 8.6) @ rx(90), (.82, .82, 1.25), .05, 1, .05), *[(0, at(x, y, z), (r, r, r * 1.4), 0, 1, .10) for x, y, z, r in ((1.95, -1.9, 9.9, .42), (-1.95, -1.8, 6.0, .34), (1.95, -1.8, 4.2, .36), (-1.9, -1.9, 1.6, .32), (1.9, -1.9, 7.6, .28), (-1.9, -1.9, 10.2, .5), (1.95, -1.85, 1.0, .4))]], h=.15, k=.06, tris=1300, mat="Rock", col=ROCK, bump=.09, bf=.8); waxcandle(p, -.05, -1.05, 6.78, 1.5, .30); p.ground_patch(3.6, .35, col=(112, 98, 78), n=14, rings=2, squash=.8, m=at(0, 0, -.05))
@prop(410)
def RestBench(p):  # 89 쉬어 가는 돌의자(낡은 신과 말아 둔 담요)
    U = p.R.uniform; p.chunk((11.4, 4.4, 1.35), at(0, 0, 3.9) @ ry(1.2), cuts=11, depth=(.02, .10), bevel=.22, rough=.7, base=False); [p.chunk((2.4, 3.4, 3.8), at(x, .1, 1.5), cuts=7, depth=(.03, .12), bevel=.09, rough=.5, base=False) for x in (-3.9, 3.9)]; p.ground_patch(7.4, .3, col=(112, 100, 80), n=18, rings=2, squash=.62, m=at(0, -.4, -.05)); c = (150, 122, 84); M = at(1.7, .1, 5.55) @ rz(-10)
    n, m = 14, 13; rr = lambda t: 1.04 - .17 * max(math.exp(-((t - .30) / .05) ** 2), math.exp(-((t - .68) / .05) ** 2)); vs = [M @ V(lerp(-2.7, 2.7, k / m), math.cos(TAU * j / n) * rr(k / m) * 1.06, math.sin(TAU * j / n) * rr(k / m) * (1 + .03 * math.sin(j * 3 + k))) for k in range(m + 1) for j in range(n)]; f = [[k * n + j, k * n + (j + 1) % n, (k + 1) * n + (j + 1) % n, (k + 1) * n + j] for k in range(m) for j in range(n)]; f = f if (vs[f[0][1]] - vs[f[0][0]]).cross(vs[f[0][2]] - vs[f[0][0]]).dot(vs[0] - M @ V(-2.7, 0, 0)) > 0 else [q[::-1] for q in f]; p.raw("Cloth", vs, f, [c] * len(f), True)
    for e in (-1, 1): p.raw("Cloth", [M @ V(e * 2.62, math.cos(TAU * j / n) * 1.0, math.sin(TAU * j / n) * 1.0) for j in range(n)], [list(range(n)) if e > 0 else list(range(n))[::-1]], [tint(c, .7)]); q = [M @ V(e * (2.72 + .02 * math.cos(t)), math.cos(t * e) * (1.02 - .046 * t), math.sin(t * e) * (1.02 - .046 * t)) for t in [TAU * 2.9 * i / 40 for i in range(41)]]; p.tube(q, .105, sides=5, col=tint(c, 1.08), mat="Cloth", smooth=True)
    [p.tube([M @ V(lerp(-2.7, 2.7, t), math.cos(TAU * j / 14) * .97, math.sin(TAU * j / 14) * .94) for j in range(15)], .13, sides=5, col=(92, 68, 50), mat="Cloth", caps=False) for t in (.30, .68)]
    for x, y, a in ((-3.0, -3.4, 62), (-.5, -4.2, 18)):
        N = at(x, y, .1) @ rz(a); L_ = (104, 74, 56); sculpt(p, (), [(0, N @ at(0, -.85, .42), (.58, .80, .40), 0, 0, .3), (0, N @ at(0, .35, .48), (.50, .95, .46), 0, 0, .35), (1, N @ at(0, .75, .78), (.46, .55, .48), .2, 0, .25), (0, N @ at(0, .72, 1.25), (.30, .40, .55), 0, 1, .08)], h=.085, k=.2, tris=420, mat="Cloth", col=L_, zcut=0.0); p.chunk((1.16, 3.1, .18), N @ at(0, -.18, .05), cuts=4, depth=(.1, .3), bevel=.2, rough=0, base=False, col=(66, 50, 42), mat="Cloth"); [p.tube([N @ V(-.34, -.30 + k * .24, .80 + k * .10), N @ V(0, -.33 + k * .24, .93 + k * .10), N @ V(.34, -.30 + k * .24, .80 + k * .10)], .035, sides=3, col=(170, 150, 116), mat="Rope", caps=False) for k in range(4)]
@prop(411)
def BellPost(p):  # 90 쇠종이 달린 기둥(높이 13)
    p.chunk((2.1, 1.9, 13.6), at(.9, 0, 6.2), cuts=6, depth=(.01, .08), bevel=.10, rough=0, jit=.05, base=False, col=(112, 90, 66), mat="Wood"); c = (84, 82, 90); p.chunk((.28, .5, 2.4), at(-.25, -.1, 10.7), cuts=1, bevel=.12, rough=0, base=False, col=c, mat="Iron"); p.tube([V(-.2, -.1, 11.4), V(-1.6, -.1, 11.45), V(-2.3, -.1, 11.3), V(-2.55, -.1, 10.9), V(-2.4, -.1, 10.6)], [.17, .17, .15, .13, .11], sides=6, col=c, mat="Iron"); p.tube([V(-.25, -.1, 10.0), V(-.8, -.1, 10.5), V(-1.3, -.1, 11.35)], .13, sides=5, col=c, mat="Iron"); [p.ball((-.45, -.1, z), .11, col=tint(c, 1.2), mat="Iron") for z in (9.9, 11.7)]
    M = at(-2.4, -.1, 0); p.tube([M @ V(.22 * math.cos(t), 0, 10.35 + .24 * math.sin(t)) for t in [TAU * i / 9 for i in range(10)]], .08, sides=5, col=c, mat="Iron", caps=False); p.lathe([(1.32, 7.0), (1.40, 7.15), (1.16, 7.5), (.92, 8.2), (.86, 9.0), (.70, 9.6), (.36, 9.95), (.30, 10.15), (0.001, 10.2)], M, n=16, col=c, mat="Iron", smooth=True); p.lathe([(1.30, 7.02), (.8, 8.4), (0.001, 9.2)][::-1], M, n=16, col=tint(c, .35), mat="Dark"); [p.lathe([(r, z), (r + .06, z + .06), (r, z + .12)], M, n=16, col=tint(c, 1.15), mat="Iron") for r, z in ((1.02, 7.75), (.76, 9.35))]; p.tube([M @ V(0, 0, 8.4), M @ V(0, 0, 6.9)], [.07, .09], sides=5, col=c, mat="Iron"); p.ball(M @ V(0, 0, 6.75), .28, col=c, mat="Iron"); p.ground_patch(3.4, .3, col=(112, 98, 78), n=14, rings=2, squash=.7, m=at(.9, 0, -.05))


# ════════ 조각 사원 ════════ 빛바랜 흰 돌
PALE_ = (188, 182, 166)
def flute(p, M, r0, r1, L, n=20, col=PALE_, top=None, bot=True, seg=6):  # 세로 홈이 팬 기둥 몸. top(각) = 깨진 윗면 높이
    U = p.R.uniform; k = n * 2; vs, fs = [], []; o = U(0, 9)
    for i in range(seg + 1):
        t = i / seg; r = lerp(r0, r1, t) * (1 + .02 * math.sin(math.pi * t))
        for j in range(k): a = TAU * j / k; q = r * (1.0 if j % 2 else .915) * (1 + .018 * noise.noise(V(math.cos(a) * 2 + o, math.sin(a) * 2, t * 5))); z = L * t; z = min(z, top(a) if top else z); vs.append(M @ V(math.cos(a) * q, math.sin(a) * q, z))
    fs = [[i * k + j, i * k + (j + 1) % k, (i + 1) * k + (j + 1) % k, (i + 1) * k + j] for i in range(seg) for j in range(k)]; vs += [M @ V(0, 0, (sum(top(TAU * j / 8) for j in range(8)) / 8 - .2) if top else L), M @ V(0, 0, 0)]; c = len(vs) - 2; fs += [[c, seg * k + j, seg * k + (j + 1) % k] for j in range(k)] + ([[c + 1, (j + 1) % k, j] for j in range(k)] if bot else []); p.raw("Rock", vs, fs, [col] * len(fs), True)
def capital(p, M, r, col=PALE_):  # 잎과 소용돌이가 달린 기둥머리(높이 r*1.9)
    U = p.R.uniform; p.lathe([(r * .92, 0), (r * 1.12, r * .06), (r * 1.12, r * .20), (r * .94, r * .28), (r * .90, r * .5), (r * .96, r * 1.0), (r * 1.18, r * 1.42), (0.001, r * 1.42)], M, n=24, col=col, smooth=True)
    for k in range(8):  # 잎
        a = TAU * k / 8 + .39; N = M @ rz(math.degrees(a)); w = r * .36; q = [(.93, .26, .9), (1.02, .62, 1.0), (1.16, .96, .85), (1.38, 1.12, .5), (1.44, .98, .12)]; vs = []; [vs.extend([N @ V(r * x, -w * f, r * z), N @ V(r * (x + .07), 0, r * z), N @ V(r * x, w * f, r * z)]) for x, z, f in q]; f_ = []; [f_.extend([[i * 3 + j, i * 3 + j + 1, i * 3 + j + 4, i * 3 + j + 3]]) for i in range(4) for j in range(2)]; g = f_ if (vs[1] - vs[0]).cross(vs[3] - vs[0]).dot(vs[1] - M @ V(0, 0, r * .3)) > 0 else [x[::-1] for x in f_]; p.raw("Rock", vs, g, [col] * 8, True); bk = [v.lerp(M @ V(0, 0, r * .8), .07) for v in vs]; p.raw("Rock", bk, [x[::-1] for x in g], [tint(col, .8)] * 8, True)
    for k in range(4):  # 모서리 소용돌이
        N = M @ rz(90 * k + 45); q = [N @ V(r * (1.42 + (.34 - .075 * t) * math.cos(t)), 0, r * (1.26 + (.34 - .075 * t) * math.sin(t))) for t in [-1.2 + TAU * 1.35 * i / 18 for i in range(19)]]; p.tube([N @ V(r * 1.0, 0, r * .72), N @ V(r * 1.22, 0, r * .92)] + q, [r * .13] * 2 + [r * lerp(.15, .09, i / 18) for i in range(19)], sides=6, col=col, mat="Rock", smooth=True)
    p.chunk((r * 2.9, r * 2.9, r * .36), M @ at(0, 0, r * 1.62), cuts=5, depth=(.02, .09), bevel=.10, rough=.3, base=False, col=col); p.chunk((r * 2.62, r * 2.62, r * .18), M @ at(0, 0, r * 1.86), cuts=2, bevel=.1, rough=0, base=False, col=col)
def base_(p, r, col=PALE_): p.chunk((r * 2.9, r * 2.9, r * .55), at(0, 0, r * .16), cuts=5, depth=(.02, .08), bevel=.08, rough=.3, base=False, col=col); p.lathe([(r * 1.30, r * .42), (r * 1.38, r * .56), (r * 1.30, r * .72), (r * 1.10, r * .80), (r * 1.18, r * .94), (r * 1.10, r * 1.06), (r * .98, r * 1.10)], n=24, col=col, smooth=True)
@prop(421)
def GiantColumn(p):  # 91 본전의 거대 기둥(높이 46, 지름 7)
    base_(p, 3.5); z = 3.8; L = 34.6; [flute(p, at(p.R.uniform(-.1, .1), p.R.uniform(-.1, .1), z + L * k / 4) @ rz(18 * k * 0), 3.5 * lerp(1, .88, k / 4), 3.5 * lerp(1, .88, (k + 1) / 4), L / 4 * .994, seg=3, bot=False) for k in range(4)]; capital(p, at(0, 0, z + L), 3.1)
@prop(422)
def GiantColumnBroken(p):  # 91 부러져 밑동만 남은 기둥(높이 19)
    base_(p, 3.5); flute(p, at(0, 0, 3.8), 3.5, 3.4, 8.6, seg=2, bot=False); flute(p, at(.12, -.08, 12.4), 3.4, 3.3, 9.0, seg=6, bot=False, top=lambda a: 4.4 + 2.2 * math.sin(a + .7) + .9 * math.sin(a * 3) + .5 * math.sin(a * 7)); [p.stone(r, at(x, y, r * .4), flat=.7, col=PALE_) for r, x, y in ((1.5, 5.8, -3.0), (.9, 4.4, -5.0), (.7, -5.6, -2.6), (1.1, -4.6, 4.0))]
@prop(423)
def ColumnFallen(p):  # 91 쓰러진 기둥과 떨어진 기둥머리
    M = at(-7.6, -3.4, 3.1) @ rz(24) @ ry(82); flute(p, M, 3.3, 3.1, 17.6, seg=5, top=None); capital(p, M @ at(0, 0, 17.6), 2.75); capital(p, at(6.6, -6.4, 0) @ rz(20) @ at(0, 0, 0), 2.7); p.lathe([(2.4, 5.1), (2.46, 5.3), (2.4, 5.9), (0.001, 5.95)], at(6.6, -6.4, 0), n=20, col=PALE_); [p.stone(r, at(x, y, r * .4), flat=.7, col=PALE_) for r, x, y in ((.9, -9.6, -6.0), (.6, 1.0, -8.0), (.7, 10.8, -4.4))]
@prop(424)
def ArchWall(p):  # 92 아치문이 뚫린 벽(폭 22, 높이 26, 문 폭 9.6 · 높이 17)
    import numpy as np
    def mod(D, X, Y, Z): return np.maximum(D, (X - (10.6 + .7 * np.tanh(3 * np.sin(Z * 1.1 + .4)) * (Z > 4) + .25 * np.sin(Z * 4.3))) * .8)
    sculpt(p, (), [(1, at(0, 0, 11.6), (11.6, 2.6, 12.2), .12, 0, .05), (1, at(-.4, 0, 4.0), (4.8, 4, 8.3), .05, 1, .05), (2, at(-.4, 0, 12.2) @ rx(90), (4.8, 4.8, 4), .05, 1, .05)], h=.30, k=.05, tris=1100, mat="Rock", col=PALE_, bump=.14, bf=.4, mod=mod); arc = lambda r: [(-.4 - r, -.4)] + [(-.4 - r, 12.2 * .5)] + [(-.4 + math.cos(t) * r, 12.2 + math.sin(t) * r) for t in [math.pi - math.pi * i / 14 for i in range(15)]] + [(-.4 + r, 12.2 * .5), (-.4 + r, -.4)]
    for s_, M in ((-1, at(0, 0, 0)), (1, rz(180) @ at(.8, 0, 0))): strip(p, arc(5.35), 1.0, .55, -2.62, M, col=PALE_); strip(p, arc(6.45), .85, .30, -2.62, M, col=PALE_); strip(p, [(-10.9, -.4), (-10.9, 23.0)] if s_ < 0 else [(10.1, -.4), (10.1, 23.0)], .7, .22, -2.62, M, col=PALE_)
    for w, d, z, h in ((23.0, 6.0, 23.4, .9), (24.0, 6.8, 24.3, 1.0), (24.9, 7.6, 25.3, 1.5)): n = 4; [p.chunk((w / n * .995, d, h), at(-w / 2 + w / n * (i + .5) - .2 + (-.5 if i == 3 else 0), 0, z + h / 2), cuts=6, depth=(.01, .07), bevel=.14, rough=.3, base=False, col=tint(PALE_, p.R.uniform(.94, 1.05))) for i in range(n)]
    p.scatter(9, 9, 13, (.35, 1.0), col=PALE_, arc=(math.pi * 1.1, TAU * .98))
@prop(425)
def GrandStair(p):  # 93 끊긴 계단(폭 11, 오르는 길이 27, 높이 17). 앞(-Y)에서 뒤로 올라감
    U = p.R.uniform; n = 13; dy, dz = 2.05, 1.32
    for i in range(n):
        y, z = -13 + dy * i, dz * (i + 1); lo = -.6 if i < 7 else z - lerp(3.4, 2.6, (i - 7) / 6); w = 11.0 + U(-.3, .3) - (.8 if i == n - 1 else 0); m = 2
        for k in range(m): p.chunk((w / m * .994, dy + .7, 1.36), at(-w / 2 + w / m * (k + .5) + U(-.05, .05), y + .28, z - .68), cuts=5, depth=(.01, .07), bevel=.10, rough=.25, base=False, col=tint(PALE_, U(.93, 1.06)))
        if z - 1.3 > lo: p.chunk((w * .95, dy * 1.02, z - 1.3 - lo), at(0, y + .55, (z - 1.3 + lo) / 2), cuts=5, depth=(.01, .05), bevel=.05, rough=.4, base=False, col=tint(PALE_, U(.82, .92)))
    [p.stone(r, at(x, y, r * .4), flat=.75, col=PALE_) for r, x, y in ((1.8, 2.4, 9.6), (1.2, -2.8, 11.4), (.9, 5.0, 12.0), (.8, -7.4, -9.0), (.6, 6.6, -14.0))]
@prop(426)
def DomeShard(p):  # 94 내려앉은 돔(지름 40, 높이 18): 돌 갈빗대 여덟과 부서진 벽. 앞(-Y)이 트임
    U = p.R.uniform; R, H = 19.0, 16.4; S_ = lambda a, t, k=0: V(math.cos(a) * (R + k) * math.cos(t), math.sin(a) * (R + k) * math.cos(t), -.4 + (H + k) * math.sin(t)); K = 10; T1 = 1.22
    for i in range(K):
        a = TAU * i / K + .16; m = 9; t1 = T1 if i not in (8,) else .55; q = [S_(a, t1 * j / m, .1) for j in range(m + 1)]
        for j in range(m): post(p, q[j], q[j + 1].lerp(q[j], -.02), 1.7 * (1 - .035 * j), 1.5, PALE_, roll=0); p.pc[-1].update(mat="Wood") if "pc" in p.__dict__ else None
    rows = 9
    for i in range(K):
        a0, a1 = TAU * i / K + .16, TAU * (i + 1) / K + .16; am = math.degrees((a0 + a1) / 2) % 360; fill = 1.0 if 95 < am < 238 else .62 if 238 <= am < 262 else .16 if 262 <= am < 342 else .55
        for r in range(rows):
            t0, t1 = T1 * r / rows, T1 * (r + 1) / rows; n = 4 if r < 5 else 3 if r < 7 else 2; sh = .5 if r % 2 else 0
            for c in range(n):
                b0, b1 = lerp(a0, a1, max(0, (c - sh * .5) / n)), lerp(a0, a1, min(1, (c + 1 - sh * .5) / n)) if c < n - 1 else a1; nz = .5 + .8 * noise.noise(V(math.cos(a0) * 3 + c * .7, math.sin(a0) * 3, r * .45))
                if (r / rows) * .55 + nz * .55 > fill * 1.02 + .02: continue
                e = .012; q = [S_(x, y, k) for k in (0, -1.1) for x, y in ((b0 + e, t0 + e), (b1 - e, t0 + e), (b1 - e, t1 - e), (b0 + e, t1 - e))]; q = [v + V(U(-.06, .06), U(-.06, .06), U(-.06, .06)) for v in q]; f = [[0, 1, 2, 3], [7, 6, 5, 4], [0, 4, 5, 1], [2, 6, 7, 3], [1, 5, 6, 2], [3, 7, 4, 0]]; f = f if (q[1] - q[0]).cross(q[2] - q[0]).dot(q[0] - V(0, 0, 2)) > 0 else [g[::-1] for g in f]; p.raw("Rock", q, f, [tint(PALE_, U(.86, 1.06))] * 6)
    [wedge(p, R - 1.9, R + 1.5, TAU * i / 24 + .16, TAU * (i + 1) / 24 + .16, -.8, 1.5 + U(-.1, .1), tint(PALE_, U(.9, 1.05)), bev=.2) for i in range(24) if not 284 < math.degrees(TAU * (i + .5) / 24 + .16) % 360 < 322]; z = H * math.sin(T1); r = R * math.cos(T1); p.lathe([(r - .6, z - 1.6), (r + 1.3, z - 1.4), (r + 1.5, z - .2), (r + 1.0, z + .6), (r * .4, z + .7), (0.001, z + .5)], n=20, col=PALE_); [p.stone(q, at(x, y, q * .4), flat=.75, col=PALE_) for q, x, y in ((2.2, 5.6, -15.0), (1.5, 9.4, -17.6), (1.1, 1.0, -17.6), (.9, 12.4, -14.4), (1.6, 7.0, -10.4), (1.0, 2.8, -11.6))]
def pedestal(p, w=8.6, h=8.4, col=PALE_):  # 네모 받침대
    p.chunk((w * 1.18, w * 1.18, 1.3), at(0, 0, .25), cuts=7, depth=(.01, .06), bevel=.14, rough=.4, base=False, col=col); p.chunk((w * 1.06, w * 1.06, .7), at(0, 0, 1.2), cuts=5, depth=(.01, .05), bevel=.2, rough=.25, base=False, col=col); p.chunk((w * .94, w * .94, h - 2.8), at(0, 0, h / 2), cuts=5, depth=(.005, .03), bevel=.03, rough=.3, jit=.01, base=False, col=col); p.chunk((w * 1.04, w * 1.04, .6), at(0, 0, h - 1.35), cuts=5, depth=(.01, .05), bevel=.2, rough=.25, base=False, col=col); p.chunk((w * 1.18, w * 1.18, 1.1), at(0, 0, h - .55), cuts=9, depth=(.01, .08), bevel=.16, rough=.5, base=False, col=col)
    for k in range(4): M = rz(90 * k); a, z0, z1 = w * .33, 2.5, h - 2.4; strip(p, [(-a, z0), (a, z0), (a, z1), (-a, z1)], .55, .28, -w * .47, M, col=col, close=True); p.raw("Rock", [M @ V(x, -w * .47 - .02, z) for x, z in ((-a, z0), (a, z0), (a, z1), (-a, z1))], [[0, 1, 2, 3]], [tint(col, .82)])
@prop(427)
def Pedestal(p): pedestal(p)  # 석상 받침대(폭 10, 높이 8.4)
@prop(428)
def FeetPedestal(p):  # 102 발만 남은 받침대
    pedestal(p); import numpy as np
    for x, y, a in ((-2.0, .5, 158), (1.7, -.9, 168)):
        M = at(x, y, 8.4) @ rz(a) @ Matrix.Diagonal((1.35, 1.35, 1.2, 1)); T5 = [(-.62, 1.72, .20), (-.32, 1.96, .22), (-.02, 2.04, .24), (.30, 2.02, .27), (.66, 1.90, .36)]
        S = [([M @ V(tx * .8, .9, .55), M @ V(tx, ty - .3, .38), M @ V(tx * 1.04, ty, .26)], [r * 1.7, r * 1.45, r * 1.25], None) for tx, ty, r in T5] + [([M @ V(0, -1.0, .6), M @ V(0, -.9, 1.4), M @ V(.02, -.85, 2.6), M @ V(.02, -.82, 3.6)], [1.0, .98, .86, .98], None)]
        def mod(D, X, Y, Z, x=x, y=y): return np.maximum(D, (Z - (8.4 + 3.6 + .45 * np.sin(np.arctan2(Y - y, X - x) * 2 + x) + .16 * np.sin(X * 9))) * .7)
        sculpt(p, S, [(0, M @ at(0, -.9, .55), (.78, .85, .62), 0, 0, .4), (0, M @ at(.05, .35, .62), (.86, 1.25, .60), 0, 0, .5), (0, M @ at(0, 0, 1.0) @ rx(-24), (.66, 1.15, .70), 0, 0, .5)], h=.11, k=.10, tris=1000, mat="Rock", col=PALE_, ridge=0, zcut=8.38, kind="clay", mod=mod)


# ════════ 오크 군락지 ════════
TB, TB_D = (132, 92, 60), (98, 72, 52)
def pale(p, a, b, r, col=TB, k=8, tip=1.6, both=False):  # 끝을 깎은 통나무 말뚝
    a, b = Vector(a), Vector(b); d = (b - a).normalized(); L = (b - a).length; m = max(2, int(L / 4)); o = V(p.R.uniform(-.1, .1), p.R.uniform(-.1, .1), 0); q = [a + d * (L - tip) * i / m + o * math.sin(math.pi * i / m) for i in range(m + 1)] + [b]; rr = [r * lerp(1.05, .92, i / m) for i in range(m + 1)] + [.05]
    if both: q = [a - d * tip] + q; rr = [.05] + rr
    bark(p, q[:-1], rr[:-1], k, tint(col, p.R.uniform(.84, 1.12)), knot=.06, caps=not both); e = 1.0; n = k; fr = d.cross(V(.1, .3, .9)).normalized(); g = d.cross(fr); c = q[-2]; vs = [c + (fr * math.cos(TAU * j / n) + g * math.sin(TAU * j / n)) * rr[-2] for j in range(n)] + [b]; f = [[j, (j + 1) % n, n] for j in range(n)]; f = f if (vs[1] - vs[0]).cross(vs[n] - vs[0]).dot(vs[0] - c) > 0 else [x[::-1] for x in f]; p.raw("Wood", vs, f, [tint((176, 134, 92), p.R.uniform(.9, 1.08))] * n)
def lash(p, c, r, ax=V(0, 0, 1), t=.12, turns=3, col=(142, 118, 82)): X = V(*c) if not isinstance(c, Vector) else c; M = at(*X) @ Vector(ax).normalized().to_track_quat("Z", "Y").to_matrix().to_4x4(); n = 10; p.tube([M @ V(math.cos(TAU * i / n) * r, math.sin(TAU * i / n) * r, (i / (n * turns) - .5) * t * 2.1 * turns) for i in range(int(n * turns) + 1)], t, sides=5, col=col, mat="Rope", caps=False)
@prop(431)
def LogWall(p):  # 103 통나무 울타리 한 칸(폭 12, 높이 13)
    U = p.R.uniform; n = 11; H = (13.0, 11.6, 11.2, 12.4, 10.4, 11.0, 12.6, 10.8, 11.4, 12.0, 13.2); w = 12.0 / n; X = [-6 + w * (i + .5) for i in range(n)]; [pale(p, (x, U(-.10, .10), -.8), (x + U(-.12, .12), U(-.10, .10), H[i]), w * .53, TB, 7, U(1.4, 2.0)) for i, x in enumerate(X)]
    for z, dz in ((8.9, .0), (3.4, .1)):
        for s_ in (-1, 1): q = [V(-6 + 12 * j / 44, s_ * (.50 + .16 * abs(math.sin(math.pi * 11 * j / 44))), z + dz + .12 * math.sin(j * .9)) for j in range(45)]; p.tube(q, .15, sides=4, col=(142, 118, 82), mat="Rope", caps=False)
        [p.tube([V(x + .5 * w, -.62, z - .35), V(x + .5 * w + .1, -.72, z), V(x + .5 * w, -.62, z + .40)], .13, sides=4, col=(132, 108, 74), mat="Rope", caps=False) for x in X[:-1:2]]
@prop(432)
def TuskGate(p):  # 104 가죽을 감은 엄니 기둥(높이 19). 끝은 -X 로 굽음
    U = p.R.uniform; q = [V(1.2, 0, -.6), V(1.5, 0, 3.0), V(1.7, 0, 7.0), V(1.2, 0, 11.0), V(-.4, 0, 14.8), V(-3.2, 0, 17.6), V(-5.8, 0, 19.0)]; r = [2.35, 2.25, 2.05, 1.75, 1.35, .82, .08]; P, Q = resample(q, r, 1.3); p.tube(P, Q, sides=14, col=(202, 176, 128), mat="Bone", smooth=True); A = frames(P); S = [([P[i] + (A[i][0] * math.cos(a) + A[i][1] * math.sin(a)) * Q[i] * .92 for i in range(5)], [.46, .42, .34, .22, .06], (128, 104, 74)) for a in [TAU * k / 11 for k in range(11)]]; [bark(p, a, b, 5, c, knot=.1, caps=False) for a, b, c in S]
    L_ = len(P) - 1; pt = lambda t, a, k: (lambda i, f: P[i].lerp(P[i + 1], f) + (A[i][0] * math.cos(a) + A[i][1] * math.sin(a)) * (lerp(Q[i], Q[i + 1], f) + k))(min(int(t * L_), L_ - 1), t * L_ - min(int(t * L_), L_ - 1))
    p.cloth(lambda u, v: pt(lerp(.47, .15, v) + .02 * math.sin(u * 19), TAU * u * 1.04, .20 + .10 * math.sin(u * 23 + v * 3)), 20, 7, col=(128, 80, 54), ragged=.55, th=.14); [p.tube([pt(t + .035 * math.sin(a * .5 + s_), a, .42) for a in [TAU * 1.0 * i / 18 for i in range(19)]], .15, sides=5, col=(142, 118, 82), mat="Rope", caps=False) for t, s_ in ((.215, 0), (.25, 2), (.43, 1), (.50, 0), (.53, 1), (.565, 3))]; p.tube([pt(.55, 3.6, .4), pt(.50, 3.7, .6), pt(.44, 3.8, .7)], .12, sides=4, col=(142, 118, 82), mat="Rope"); [p.tube([pt(.30 + .02 * k, 4.4 + .05 * k, .36), pt(.31 + .02 * k, 4.75 + .05 * k, .40)], .06, sides=3, col=(170, 146, 104), mat="Rope", caps=False) for k in range(8)]
@prop(433, False)
def GateBeam(p):  # 엄니 문기둥 사이에 걸치는 들보(길이 22)와 해진 가죽 깃발
    U = p.R.uniform; bark(p, *resample([V(-11, 0, 0), V(-4, 0, .3), V(4, 0, .2), V(11, 0, 0)], [.85, .80, .78, .74], 3), 9, TB, knot=.1, cap=(176, 134, 92)); [lash(p, (x, 0, .1), .95, (1, 0, 0), .15, 3) for x in (-9.6, 9.6, -4.6, 0, 4.6)]; [p.cloth(lambda u, v, x=x, w=w, L=L: V(x + (u - .5) * w * (1 - .3 * v), -.35 + .22 * math.sin(v * 5 + u * 4), -.4 - L * v), 6, 9, col=c, ragged=.6) for x, w, L, c in ((-4.6, 4.4, 5.6, (112, 72, 52)), (0, 3.6, 4.4, (92, 70, 56)), (4.6, 4.6, 6.0, (122, 78, 54)))]; p.skull((0, -1.2, .4), 1.3)
@prop(434)
def HideTent(p):  # 105 뼈대에 가죽을 씌운 둥근 천막(지름 22, 높이 14). 문 = 앞(-Y)
    U = p.R.uniform; n = 8; A_ = [TAU * i / n + TAU / 16 for i in range(n)]; rw, zw, rt, zt = 9.0, 5.6, 1.5, 12.2; at_ = lambda a, r, z: V(math.cos(a) * r, math.sin(a) * r, z)
    def pan(a, b, c, d, nu, nv, sag, cut=None, rag=0.0):
        g = [[a.lerp(b, i / nu).lerp(d.lerp(c, i / nu), j / nv) for j in range(nv + 1)] for i in range(nu + 1)]; ctr = (a + b + c + d) / 4; nn = (b - a).cross(d - a).normalized(); nn = nn if nn.dot(V(ctr.x, ctr.y, 2)) > 0 else -nn
        for i in range(nu + 1):
            for j in range(nv + 1): e = math.sin(math.pi * i / nu) * math.sin(math.pi * (.15 + .85 * j / nv)); g[i][j] += nn * (-sag * e + .16 * noise.noise(g[i][j] * .8)); j == 0 and rag and setattr(g[i][j], "z", g[i][j].z + U(0, rag))
        vs = [q for r in g for q in r]; f = [[i * (nv + 1) + j, (i + 1) * (nv + 1) + j, (i + 1) * (nv + 1) + j + 1, i * (nv + 1) + j + 1] for i in range(nu) for j in range(nv) if not (cut and cut(i, j))]; f = f if (vs[nv + 1] - vs[0]).cross(vs[1] - vs[0]).dot(nn) > 0 else [x[::-1] for x in f]; vs2 = [q - nn * .12 for q in vs]; N_ = len(vs); p.raw("Hide", vs + vs2, f + [[x + N_ for x in q[::-1]] for q in f], [(92, 72, 58)] * (2 * len(f)), True)
    for i in range(n):
        a, b = A_[i], A_[(i + 1) % n]; b = b if b > a else b + TAU; door = abs((math.degrees((a + b) / 2) % 360) - 270) < 5; pan(at_(a, rw + .7, -.1), at_(b, rw + .7, -.1), at_(b, rw - .1, zw), at_(a, rw - .1, zw), 6, 4, .3, (lambda i, j: 2 <= i <= 3 and j < 3) if door else None, .7); pan(at_(a, rw + .9, zw - .7), at_(b, rw + .9, zw - .7), at_(b, rt, zt), at_(a, rt, zt), 5, 6, .75, None, .9)
        A, B = at_(a, rw + 2.0, -.3), at_(a, rw + .1, zw + 1.0); P, Q = resample([A, A.lerp(B, .5) + at_(a, .12, 0), B], [.34, .28, .32], 1.6); p.tube(P, Q, sides=7, col=(196, 176, 134), mat="Bone", smooth=True); [p.ball(q + V(x, y, 0), .40, col=(204, 184, 142), mat="Bone") for q in (A + V(0, 0, .35), B) for x, y in ((-.2, .1), (.2, -.1))]; lash(p, A.lerp(B, .82), .42, B - A, .11, 2.6); lash(p, A.lerp(B, .30), .42, B - A, .11, 2)
        if 200 < math.degrees((a + b) / 2) % 360 < 340: C, D = at_(a, rw + .25, zw + .7), at_(b, rw + .25, zw + .7); p.tube([C, C.lerp(D, .5) + V(0, 0, .15), D], [.27, .22, .27], sides=6, col=(196, 176, 134), mat="Bone", smooth=True)
        p.stick(at_(a, rw + 3.6, -.3), at_(a, rw + 2.9, 1.2), .22, col=TB_D, cap=(160, 130, 96)); p.rope([at_(a, rw + 3.1, .9), at_(a, rw + .4, zw + .6)], .08, sides=4)
    for i in range(5): a = TAU * i / 5 + .3; A, B = at_(a, 2.6, zt - 2.6), at_(a + 2.6, 1.5, zt + 2.2); p.tube([A, A.lerp(B, .5), B], [.24, .20, .24], sides=6, col=(196, 176, 134), mat="Bone", smooth=True); [p.ball(B + V(x, y, .1), .30, col=(204, 184, 142), mat="Bone") for x, y in ((-.15, .1), (.15, -.1))]
    lash(p, (0, 0, zt + .1), 1.55, (0, 0, 1), .16, 2.4); y = -(rw * math.cos(TAU / 16)) - .55; p.raw("Dark", [V(-1.8, y + 1.0, 0), V(1.8, y + 1.0, 0), V(1.8, y + 1.2, 4.6), V(-1.8, y + 1.2, 4.6)], [[0, 1, 2, 3]], [(18, 15, 14)]); [p.cloth(lambda u, v, e=e: V(e * lerp(1.95, .35 + .5 * v, u), y - .25 - .5 * math.sin(u * 3) * v, 4.7 - 4.3 * v + .5 * u * v), 5, 7, col=(120, 78, 56), ragged=.6) for e in (-1, 1)]
@prop(435)
def WatchTower(p):  # 106 군락지 망루(높이 23, 마루 높이 16)
    U = p.R.uniform; w = 4.4; C_ = [(-1, -1), (1, -1), (1, 1), (-1, 1)]; [post(p, V(x * (w + .7), y * (w + .7), -.6), V(x * w, y * w, h), 1.0, 1.0, TB, bow=U(-.15, .15)) for (x, y), h in zip(C_, (22.0, 23.2, 22.4, 21.6))]
    for k in range(4):
        (a, b), (c, d) = C_[k], C_[(k + 1) % 4]; e = lambda z: w + .7 * (1 - z / 22); q = lambda i, z: V(C_[(k + i) % 4][0] * e(z), C_[(k + i) % 4][1] * e(z), z); o = V((a + c) / 2, (b + d) / 2, 0) * .55; post(p, q(0, 1.2) + o, q(1, 7.4) + o, .62, .5, TB_D); post(p, q(1, 1.2) + o * 1.5, q(0, 7.4) + o * 1.5, .62, .5, TB_D) if k != 0 else None; post(p, q(0, 8.0) + o, q(1, 8.0) + o, .75, .6, TB); post(p, q(0, 8.6) + o, q(1, 14.8) + o, .62, .5, TB_D); post(p, q(0, 15.4) + o, q(1, 15.4) + o, .95, .8, TB); [post(p, q(0, z) + o * .9 - (q(1, z) - q(0, z)).normalized() * .5, q(1, z) + o * .9 + (q(1, z) - q(0, z)).normalized() * .5, 1.05, .32, tint(TB, U(.8, 1.08))) for z in ((17.6, 18.9, 20.2) if k != 0 else (17.6,))]; [lash(p, q(0, z), .78, (0, 0, 1), .11, 2.6) for z in (8.0, 15.4)]
    [post(p, V(-w - .7, -w + .5 + i * 1.02, 16.2), V(w + .7, -w + .5 + i * 1.02 + U(-.05, .05), 16.2), .98, .34, tint(TB, U(.8, 1.08))) for i in range(9)]
    for s_ in (-1, 1): post(p, V(-2.0 + s_ * 1.25, -8.6, -.4), V(-2.0 + s_ * 1.15, -5.3, 18.2), .46, .46, TB)
    for i in range(11): t = (i + .7) / 11.6; post(p, V(-3.6, lerp(-8.6, -5.3, t) - .1, lerp(-.4, 18.2, t)), V(-.4, lerp(-8.6, -5.3, t) - .1, lerp(-.4, 18.2, t) + U(-.08, .08)), .42, .42, TB)
def embers(p, c, R, n, s=(.12, .30), sq=1.0):  # 이글거리는 숯불 부스러기
    U = p.R.uniform; c = Vector(c)
    for _ in range(n): a, r = U(0, TAU), R * math.sqrt(U(0, 1)); q = U(*s); p.stone(q, at(c.x + math.cos(a) * r, c.y + math.sin(a) * r * sq, c.z + .35 * (1 - r / R)) @ rx(U(-40, 40)), flat=.7, col=(255, U(96, 160), 44), mat="Glow", bevel=0, cuts=3)
@prop(436)
def BigFire(p):  # 107 큰 모닥불 자리(지름 15). 불꽃은 게임에서
    U = p.R.uniform; n = 13
    for i in range(n): a = TAU * i / n + U(-.05, .05); w = 3.15 * U(.92, 1.12); p.chunk((w, 2.9 * U(.9, 1.1), 3.1 * U(.9, 1.15)), at(math.cos(a) * 5.9, math.sin(a) * 5.9, .85) @ rz(math.degrees(a) + 90 + U(-9, 9)) @ rx(U(-6, 6)), cuts=11, depth=(.05, .20), bevel=.16, rough=.5, base=False, col=tint((112, 116, 126), U(.84, 1.1)))
    p.ground_patch(5.3, .9, col=(48, 38, 35), n=18, rings=3)
    for a, L, z, r in ((.35, 9.2, 3.4, 1.0), (2.45, 7.8, 2.0, .92), (4.3, 7.6, 1.8, .95), (1.5, 6.6, 1.2, .85)): d = DIR(a); bark(p, *resample([-d * L * .44 + V(0, 0, 1.0), d * L * .05 + V(0, 0, z * .55 + 1.0), d * L * .46 + V(0, 0, z + 1.2)], [r, r * .97, r * .92], 1.6), 9, (104, 72, 50), knot=.12, cap=(178, 128, 82))
    embers(p, (0, 0, .95), 4.4, 46)
@prop(437)
def Barricade(p):  # 108 엇갈린 말뚝 바리케이드(폭 17, 높이 9)
    U = p.R.uniform; RP = (142, 118, 82)
    for x, h in ((-4.6, 8.6), (.5, 8.2), (5.4, 9.4)): pale(p, (x - 2.5, -1.3, -.7), (x + 2.6, .9, h), .60, TB, 8, 2.0); pale(p, (x + 2.5, 1.3, -.7), (x - 2.6, -.8, h + U(-.5, .5)), .60, TB, 8, 2.0); [lash(p, (x, U(-.1, .1), 4.1 + dz), 1.05, d, .15, 2.6) for dz, d in ((0, (1, .1, .25)), (.1, (-1, .1, .3)))]
    pale(p, (-7.2, .1, 4.9), (8.8, -.1, 4.1), .58, TB, 8, 2.0); [p.tube(resample([V(*q) for q in pts], [1] * len(pts), .6)[0], .14, sides=5, col=RP, mat="Rope") for pts in (((-6.0, -1.3, 2.0), (-4.0, -1.7, 1.2), (-1.6, -1.6, 1.9), (.4, -1.7, 1.0), (2.8, -1.6, 1.9), (4.8, -1.7, 1.1), (6.8, -1.2, 1.8)), ((-4.6, -1.2, 3.8), (-4.4, -1.7, 2.4), (-4.9, -1.8, 1.4)), ((.5, -1.2, 3.6), (.9, -1.7, 2.4), (.4, -1.8, 1.6)))]; p.stick(V(9.4, 1.6, -.3), V(9.7, 1.5, 1.7), .5, col=TB_D, cap=(170, 134, 96))
@prop(438)
def WarDrum(p):  # 109 큰 전쟁북(지름 11). 북면 = 앞(-Y) 오른쪽
    U = p.R.uniform; M = at(0, .4, 6.6) @ rz(46) @ rx(90) @ at(0, 0, -.6); L, R = 4.2, 5.2; p.lathe([(R * .90, -L), (R * 1.0, -L * .5), (R * 1.03, 0), (R * 1.0, L * .5), (R * .93, L)], M, n=24, col=(96, 82, 68), mat="Hide", smooth=True)
    for s_ in (-1, 1): n = 28; vs = [M @ V(0, 0, s_ * (L + .28))] + [M @ V(math.cos(TAU * i / n) * r, math.sin(TAU * i / n) * r, s_ * z) for r, z in ((R * .6, L + .26), (R * .95, L + .12), (R * 1.03, L - .3)) for i in range(n)] + [M @ V(math.cos(TAU * i / n) * R * 1.05, math.sin(TAU * i / n) * R * 1.05, s_ * (L - .9 + (.35 if i % 2 else -.25) + U(-.12, .12))) for i in range(n)]; f = [[0, 1 + i, 1 + (i + 1) % n] for i in range(n)] + [[1 + k * n + i, 1 + (k + 1) * n + i, 1 + (k + 1) * n + (i + 1) % n, 1 + k * n + (i + 1) % n] for k in range(3) for i in range(n)]; vs += [M @ V(math.cos(TAU * i / n) * R * .93, math.sin(TAU * i / n) * R * .93, s_ * (L - 1.0)) for i in range(n)]; f += [[1 + 3 * n + i, 1 + 4 * n + i, 1 + 4 * n + (i + 1) % n, 1 + 3 * n + (i + 1) % n] for i in range(n)]; f = f if s_ > 0 else [q[::-1] for q in f]; p.raw("Cloth", vs, f, [(158, 138, 110)] * len(f), True)
    m = 11; q = []; [q.extend([M @ V(math.cos(a) * R * 1.05, math.sin(a) * R * 1.05, -L + .9), M @ V(math.cos(a + math.pi / m) * R * 1.09, math.sin(a + math.pi / m) * R * 1.09, 0), M @ V(math.cos(a + math.pi / m) * R * 1.05, math.sin(a + math.pi / m) * R * 1.05, L - .9)]) for a in [TAU * i / m for i in range(m)]]; p.tube(q + q[:1], .12, sides=4, col=(142, 118, 82), mat="Rope", caps=False)
    X = at(0, .4, 0) @ rz(46)
    for y in (-3.9, 3.9): [post(p, X @ V(e * 6.4, y, -.3), X @ V(-e * .6 + e * 3.9, y, 7.6), .95, .85, TB_D) for e in (-1, 1)]; post(p, X @ V(-6.9, y, .3), X @ V(6.9, y, .3), .9, .8, TB_D); [post(p, X @ V(e * 2.6, y, .6), X @ V(e * 5.4, y, 3.4), .7, .6, TB_D) for e in (-1, 1)]; [lash(p, X @ V(e * 6.0, y, .5), .8, (0, 0, 1), .12, 2.4) for e in (-1, 1)]
    [post(p, X @ V(e * 5.9, -5.2, .5), X @ V(e * 5.9, 5.2, .5), .85, .75, TB_D) for e in (-1, 1)]
def hook(p, x, z, c=(96, 92, 92)): p.tube([V(x, 0, z + .5), V(x, 0, z), V(x + .22, 0, z - .35), V(x + .05, 0, z - .62), V(x - .2, 0, z - .45)], .075, sides=5, col=c, mat="Iron")
@prop(439)
def MeatRack(p):  # 110 고기 걸이(폭 13, 높이 11)
    U = p.R.uniform; bark(p, *resample([V(-7.2, 0, 9.9), V(0, 0, 9.7), V(7.2, 0, 9.9)], [.45, .42, .42], 2.4), 8, TB_D, knot=.1, cap=(170, 134, 96))
    for x in (-5.6, 5.6): [post(p, V(x + g * .25, g * 2.4, -.3), V(x - g * .2, -g * .7, 11.2), .75, .7, TB_D) for g in (-1, 1)]; post(p, V(x, -1.5, 4.0), V(x, 1.5, 4.0), .6, .55, TB_D); lash(p, (x, 0, 9.5), .85, (0, 0, 1), .13, 3); [p.stick(V(x + g * .2, g * 2.8, -.3), V(x + g * .5, g * 3.3, .8), .3, col=TB_D, cap=(170, 134, 96)) for g in (-1, 1)]
    def ham(x, z, s_, c, a=0): M = at(x, 0, z) @ rz(a) @ ry(6); sculpt(p, (), [(0, M @ at(0, 0, -1.9 * s_), (1.05 * s_, .72 * s_, 1.35 * s_), 0, 0, .3), (0, M @ at(.05, 0, -.7 * s_), (.42 * s_, .36 * s_, .9 * s_), 0, 0, .5 * s_)], h=.12, k=.3, tris=360, mat="Meat", col=c, bump=.06, bf=1.4, zcut=None); p.tube([M @ V(0, 0, .3 * s_), M @ V(.03, 0, -.5 * s_)], [.16 * s_, .14 * s_], sides=6, col=(214, 196, 160), mat="Bone", smooth=True); hook(p, x, z + .45)
    ham(-3.9, 8.5, 1.15, (142, 58, 44), 20); ham(-2.0, 8.4, .62, (150, 66, 50), 60); ham(-.1, 8.2, 1.35, (128, 50, 38), -10); ham(1.7, 8.5, .55, (158, 72, 54), 30); hook(p, 3.7, 8.9)
    for i in range(6): z = 8.1 - i * .72; p.tube([V(2.7 + .02 * i, -.1, z + .05), V(3.2, -.42, z), V(3.9, -.45, z - .02), V(4.7, -.05, z - .1)], [.17, .20, .20, .17], sides=6, col=(210, 190, 152), mat="Bone", smooth=True)
    p.cloth(lambda u, v: V(lerp(2.9, 4.5, u), -.12 + .18 * math.sin(math.pi * u) * -1, lerp(8.4, 4.1, v)), 5, 8, col=(140, 60, 46), ragged=.15, th=.34, mat="Meat")
@prop(440)
def WeaponRack(p):  # 111 무기 걸이(폭 13, 높이 12)
    U = p.R.uniform; ST = (136, 136, 138); [post(p, V(x, 0, -.3), V(x, 0, 11.0), 1.15, .95, TB) for x in (-5.4, 5.4)]; [post(p, V(x, g * 2.8, -.1), V(x, g * .3, 3.0), .8, .7, TB) for x in (-5.4, 5.4) for g in (-1, 1)]; [post(p, V(x, -3.0, .3), V(x, 3.0, .3), .8, .8, TB) for x in (-5.4, 5.4)]
    for z in (9.4, 4.7): post(p, V(-6.6, -.65, z), V(6.6, -.65, z + U(-.1, .1)), 1.0, .5, TB); [p.ball((x, -.98, z), .2, col=(96, 92, 92), mat="Iron") for x in (-5.4, 5.4, -1.6, 2.4)]
    def ax(M, L, w, h, two=False):
        p.tube(*resample([M @ V(0, 0, 0), M @ V(.12, 0, -L * .5), M @ V(0, 0, -L)], [.24, .20, .26], 1.0), sides=7, col=(124, 82, 56), mat="Wood", cap=(170, 134, 96)); q = [(.25, .30), (-.30, .36), (-w * .92, h * .56), (-w * 1.08, h * .28), (-w * 1.14, 0), (-w * 1.08, -h * .28), (-w * .90, -h * .54), (-.30, -.36), (.25, -.30)]; m = len(q); th = lambda x: .06 if x < -w * .85 else .26; vs = [M @ V(a, e * th(a), b - .5) for e in (-1, 1) for a, b in q]; cn = [M @ V(-w * .45, e * .22, -.5) for e in (-1, 1)]; vs += cn; f = [[(i + 1) % m, i, 2 * m] for i in range(m)] + [[m + i, m + (i + 1) % m, 2 * m + 1] for i in range(m)] + [[i, (i + 1) % m, m + (i + 1) % m, m + i] for i in range(m)]; ctr = sum(vs, V(0, 0, 0)) / len(vs); f = [g if ((vs[g[1]] - vs[g[0]]).cross(vs[g[2]] - vs[g[0]])).dot((vs[g[0]] + vs[g[1]] + vs[g[2]]) / 3 - ctr) > 0 else g[::-1] for g in f]; p.raw("Iron", vs, f, [ST] * len(f)); lash(p, M @ V(0, 0, -.5), .34, M.to_3x3() @ V(0, 0, 1), .10, 3, (112, 88, 62))
    def ham(M, L, sx, sz, c): p.tube(*resample([M @ V(0, 0, 0), M @ V(.08, 0, -L * .5), M @ V(0, 0, -L)], [.26, .24, .28], 1.0), sides=7, col=(124, 82, 56), mat="Wood", cap=(170, 134, 96)); p.chunk((sx, 1.3, sz), M @ at(0, 0, -.4), cuts=8, depth=(.03, .14), bevel=.12, rough=0, base=False, col=c, mat="Iron"); [p.tube([M @ V(a * .5, b * .72, -.4 + e * sz * .5) for a, b, e in ((-1, -1, 1), (-1, -1, -1), (1, 1, -1), (1, 1, 1), (-1, -1, 1))], .11, sides=4, col=(142, 118, 82), mat="Rope", caps=False)]
    ax(at(-3.4, -1.2, 10.9) @ ry(-4), 5.4, 1.9, 3.0); ax(at(-.7, -1.2, 10.7) @ ry(3), 5.0, 1.5, 2.3); ham(at(3.3, -1.3, 10.6) @ ry(-2), 5.6, 3.0, 1.5, (122, 124, 122)); ham(at(.5, -1.3, 5.9), 5.2, 2.7, 1.5, (116, 116, 118)); ax(at(-2.0, -1.2, 5.6) @ ry(180) @ at(0, 0, 4.6), 5.2, 1.5, 2.0); ham(at(-4.0, -1.3, 1.0) @ ry(176), 5.0, 1.9, 1.2, (120, 120, 120))
@prop(441)
def OrcForge(p):  # 112 대장간 화덕 · 풀무 · 모루
    U = p.R.uniform; C1 = (86, 88, 100)
    for r in range(6):
        z = -.3 + r * 1.45; a0, a1 = (-.35, math.pi + .35) if r < 3 else (.05 + .12 * r, math.pi - .05 - .12 * r); n = 8 if r < 3 else 7 - (r - 3); of = .06 * (r % 2)
        for i in range(n): b0, b1 = lerp(a0, a1, i / n) + of, lerp(a0, a1, (i + 1) / n) + of; wedge(p, 3.2, 5.0 + U(-.2, .25), b0, b1, z, z + 1.42 + U(-.06, .06), tint(C1, U(.82, 1.12)), at(1.2, 1.6, 0) @ Matrix.Diagonal((1.05, .92, 1, 1)), bev=.28)
    for i in range(6): a0, a1 = math.pi + math.pi * i / 6, math.pi + math.pi * (i + 1) / 6; [wedge(p, 2.4, 4.9 + U(-.2, .2), a0, a1, -.3 + 1.35 * r, 1.05 + 1.35 * r, tint(C1, U(.82, 1.12)), at(1.2, 1.4, 0), bev=.26) for r in range(2)]
    p.ground_patch(3.7, .5, col=(52, 42, 40), n=14, rings=3, m=at(1.2, 1.5, 2.2)); embers(p, (1.2, 1.4, 2.6), 2.9, 40)
    M = at(6.9, -3.4, 0) @ rz(-14); [p.chunk((4.3 * k, 3.6 * k, 1.75), M @ at(U(-.15, .15), U(-.1, .1), .45 + i * 1.5) @ rz(U(-16, 16)), cuts=10, depth=(.05, .20), bevel=.13, rough=.5, base=False, col=tint(C1, U(.85, 1.05))) for i, k in enumerate((1.08, .95, .84))]; import numpy as np
    sculpt(p, (), [(1, M @ at(.5, 0, 6.15), (2.5, 1.25, .62), .12, 0, .05), (1, M @ at(.4, 0, 5.2), (1.25, .85, .8), .15, 0, .25), (1, M @ at(.4, 0, 4.45), (2.1, 1.4, .42), .12, 0, .2), (0, M @ at(-2.4, 0, 6.35), (2.5, .85, .50), 0, 0, .25), (1, M @ at(-1.6, 0, 6.95), (4.4, 2, .22), .02, 1, .05)], h=.13, k=.1, tris=800, mat="Iron", col=(112, 116, 128), bump=.05, bf=1.4, zcut=None)
    B = at(-5.8, -2.6, 2.1) @ rz(-24) @ rx(34) @ ry(10); q = [(-3.2, .7), (-3.0, 1.5), (-2.2, 2.0), (-.9, 2.0), (.8, 1.45), (2.2, .75), (3.0, .42)]; poly = [(x, -w) for x, w in q] + [(x, w) for x, w in q[::-1]]
    for z0, t, k in ((-1.15, 0, 1), (.95, -9, 1)): N = B @ at(0, 0, z0) @ ry(t); prism(p, poly, 0, .34, .10, (128, 90, 60), "Wood", M=N); prism(p, [(a_, -b_) for a_, b_ in poly], 0, .10, .03, (92, 66, 48), "Wood", M=N @ rx(180)); p.pc[-1] if "pc" in p.__dict__ else None
    ed = [(x * .97, -w * .93) for x, w in q] + [(x * .97, w * .93) for x, w in q[::-1]]; m = len(ed); lv = 6; vs = [B @ V(a_, b_ * (1 - (.13 if k % 2 else 0)), lerp(-.85, 1.0 + max(-3, -a_) * .158, k / lv)) for k in range(lv + 1) for a_, b_ in ed]; f = [[k * m + i, k * m + (i + 1) % m, (k + 1) * m + (i + 1) % m, (k + 1) * m + i] for k in range(lv) for i in range(m)]; p.raw("Cloth", vs, f, [(104, 68, 48)] * len(f)); p.lathe([(.52, 0), (.46, .9), (.24, 2.6), (.18, 2.6), (0.001, 2.5)], B @ at(2.8, 0, -.05) @ ry(90), n=9, col=(104, 100, 102), mat="Iron"); post(p, B @ V(-2.9, 0, 1.75), B @ V(-5.0, 0, 2.6), .5, .5, (128, 90, 60)); post(p, B @ V(-2.9, 0, -1.0), B @ V(-5.0, 0, -1.3), .5, .5, (128, 90, 60)); p.rope([B @ V(-4.8, 0, 2.6), B @ V(-5.2, .1, 1.3), B @ V(-4.9, .1, .2)], .10, sides=4)
@prop(442)
def OrcAltar(p):  # 115 마석 일곱 자리 제단(지름 34, 윗면 높이 4). 계단 = 앞(-Y)
    U = p.R.uniform; C1 = (150, 138, 120); n = 20; G_ = lambda a: abs((math.degrees(a) - 270 + 180) % 360 - 180) > 15
    for i in range(n): a0, a1 = TAU * i / n, TAU * (i + 1) / n; G_((a0 + a1) / 2) and wedge(p, 14.4, 17.0 + U(-.2, .2), a0, a1, -.8, 3.5 + U(-.05, .05), tint(C1, U(.86, 1.06)), bev=.35)
    for i in range(16): a0, a1 = TAU * i / 16 + .1, TAU * (i + 1) / 16 + .1; wedge(p, 13.5, 16.6 + U(-.15, .15), a0, a1, 3.4, 4.4 + U(-.06, .06), tint(C1, U(.9, 1.08)), bev=.30)
    k = 44; prof = ((13.7, 4.05), (7.4, 4.0), (6.6, 4.25), (6.1, 4.25), (5.9, 4.02)); vs = [V(math.cos(TAU * j / k) * r, math.sin(TAU * j / k) * r, z) for r, z in prof for j in range(k)] + [V(0, 0, 4.0)]; f = [[a * k + j, a * k + (j + 1) % k, (a + 1) * k + (j + 1) % k, (a + 1) * k + j] for a in range(len(prof) - 1) for j in range(k)] + [[(len(prof) - 1) * k + j, (len(prof) - 1) * k + (j + 1) % k, len(vs) - 1] for j in range(k)]; p.raw("Rock", vs, f, [C1] * len(f), True)
    for i in range(7): a = math.pi / 2 + TAU * i / 7; c = DIR(a) * 10.2; m = 18; prof = ((2.75, 3.9), (2.62, 4.7), (2.2, 4.78), (1.95, 4.5), (1.6, 4.12), (.8, 4.06)); vs = [c + V(math.cos(TAU * j / m) * r * U(.98, 1.02), math.sin(TAU * j / m) * r * U(.98, 1.02), z) for r, z in prof for j in range(m)] + [c + V(0, 0, 4.06)]; f = [[q * m + j, q * m + (j + 1) % m, (q + 1) * m + (j + 1) % m, (q + 1) * m + j] for q in range(len(prof) - 1) for j in range(m)] + [[(len(prof) - 1) * m + j, (len(prof) - 1) * m + (j + 1) % m, len(vs) - 1] for j in range(m)]; p.raw("Rock", vs, f, [tint(C1, 1.06 if q < 2 * m else .78) for q in range(len(f))], True)
    for i in range(4): [p.chunk((5.9, 2.7, 1.35), at(s_ * 2.95 + U(-.05, .05), -16.0 - i * 2.0, 3.6 - i * 1.05), cuts=5, depth=(.01, .07), bevel=.14, rough=.35, base=False, col=tint(C1, U(.9, 1.06))) for s_ in (-1, 1)]; i < 3 and p.chunk((11.6, 2.4, 3.0 - i * 1.0), at(0, -16.0 - i * 2.0, 1.3 - i * .5), cuts=0, bevel=.03, rough=0, base=False, col=tint(C1, .8))
    for s_ in (-1, 1): p.chunk((2.0, 5.2, 4.6), at(s_ * 6.9, -17.0, 1.9), cuts=7, depth=(.02, .10), bevel=.10, rough=.5, base=False, col=C1); p.chunk((1.9, 4.0, 2.8), at(s_ * 6.9, -21.2, .9), cuts=7, depth=(.02, .10), bevel=.12, rough=.5, base=False, col=C1)
@prop(443)
def OfferTable(p):  # 116 핏자국이 밴 제물 돌상(폭 14)
    U = p.R.uniform; C1 = (146, 136, 118); p.chunk((14.0, 7.4, 2.2), at(0, 0, 5.0), cuts=13, depth=(.02, .10), bevel=.12, rough=.8, base=False, col=C1); [p.chunk((2.6, 2.4, 4.8), at(x, y, 1.8) @ ry(U(-5, 5)), cuts=8, depth=(.04, .16), bevel=.12, rough=.5, base=False, col=tint(C1, U(.88, 1.04))) for x, y in ((-5.0, -2.2), (5.0, -2.4), (-4.8, 2.2), (4.9, 2.2))]
@prop(444)
def StoneBrazier(p):  # 119 돌 화로(높이 11). 불자리 = (0, 0, 9.6)
    U = p.R.uniform; C1 = (128, 122, 110); [p.chunk((w, w * .95, h), at(x, y, z) @ rz(t), cuts=10, depth=(.04, .18), bevel=.08, rough=.5, base=False, col=tint(C1, U(.92, 1.05))) for w, h, x, y, z, t in ((6.4, 3.6, 0, 0, 1.2, 10), (5.5, 4.4, .1, 0, 3.6, 40), (3.4, 4.4, -1.7, -1.4, 2.2, 20), (3.2, 5.0, 1.8, -.9, 2.6, -15))]; p.chunk((4.2, 4.0, 1.5), at(0, 0, 6.2), cuts=9, depth=(.03, .14), bevel=.14, rough=.3, base=False, col=C1); n = 22; prof = ((1.5, 6.4), (2.5, 6.9), (3.4, 8.0), (3.75, 9.3), (3.7, 9.9), (3.2, 9.95), (2.9, 9.3), (2.2, 8.7), (.01, 8.6)); vs = [V(math.cos(TAU * j / n) * r * (1 + .035 * noise.noise(V(math.cos(TAU * j / n) * 2, math.sin(TAU * j / n) * 2, z))), math.sin(TAU * j / n) * r, z + .12 * noise.noise(V(math.cos(TAU * j / n) * 3, math.sin(TAU * j / n) * 3, r))) for r, z in prof for j in range(n)]; f = [[a * n + j, a * n + (j + 1) % n, (a + 1) * n + (j + 1) % n, (a + 1) * n + j] for a in range(len(prof) - 1) for j in range(n)]; p.raw("Rock", vs, f, [C1] * len(f), True)
    for a, L, z in ((.4, 4.6, 11.3), (1.9, 4.2, 10.7), (3.2, 4.4, 11.0), (4.6, 4.0, 10.6), (5.5, 3.8, 10.3)): d = DIR(a); bark(p, [-d * L * .34 + V(0, 0, 9.0), d * L * .30 + V(0, 0, z)], [.46, .42], 7, (92, 64, 46), knot=.1, cap=(180, 128, 80))
    embers(p, (0, 0, 8.95), 2.4, 26, (.10, .24))
@prop(445)
def PebbleBasin(p):  # 120 마석 그릇(지름 13): 매끈한 돌이 가득
    U = p.R.uniform; C1 = (146, 134, 116); n = 7; [wedge(p, 5.0, 6.6 + U(-.12, .12), TAU * i / n + .2, TAU * (i + 1) / n + .2, -.5, 2.9 + U(-.08, .08), tint(C1, U(.88, 1.06)), bev=.30) for i in range(n)]; p.ground_patch(5.2, .3, col=(70, 66, 62), n=16, rings=2, m=at(0, 0, 1.2)); PC = ((104, 118, 118), (124, 134, 130), (112, 106, 98), (92, 100, 108), (130, 124, 110), (88, 110, 108))
    for i in range(52): a = i * 2.4; r = 4.6 * math.sqrt((i + .5) / 52); q = U(.62, 1.12) * (1.25 if i % 9 == 0 else 1); p.ball((math.cos(a) * r, math.sin(a) * r, 2.15 + .9 * (1 - (r / 5) ** 2) + U(-.15, .2)), q, rz(0), col=p.R.choice(PC), mat="Glaze", sub=1 if q < .8 else 2, squash=(1.0, U(.7, .95), U(.55, .75)))


# ════════ 가시갈대 밭 ════════
RC = ((188, 174, 142), (166, 150, 120), (204, 190, 158), (148, 132, 104))
def cane(p, q, r, n=3, sides=3, th=4, col=None):  # 가시 돋은 갈대 한 줄기
    U = p.R.uniform; c = tint(col or p.R.choice(RC), U(.86, 1.12)); P = [V(*a) if not isinstance(a, Vector) else a for a in q]; m = len(P); R_ = [r * lerp(1, .12, i / (m - 1)) for i in range(m)]; p.tube(P, R_, sides=sides, col=c, caps=False)
    for _ in range(th): t = U(.25, .95) * (m - 1); i = min(int(t), m - 2); b = P[i].lerp(P[i + 1], t - i); e = (P[i + 1] - P[i]).normalized(); d = e.cross(V(U(-1, 1), U(-1, 1), U(-1, 1))).normalized(); w = r * lerp(1, .3, t / (m - 1)) * 1.3; p.raw("Wood", [b - e * w * 1.1, b + e * w * 1.1, b + d * w * 4.4 + e * w * 1.6], [[0, 1, 2], [2, 1, 0]], [tint(c, .8)] * 2)
def thornreed(p, nc, nb, R, h, th=3):
    U = p.R.uniform
    for i in range(nc): a = i * 2.4; d = DIR(a); r = R * .5 * math.sqrt((i + .5) / nc); o = i / nc; H = h * lerp(1.05, .62, o) * U(.82, 1.14); b = d * r - V(0, 0, .2); l = lerp(.05, .42, o) * U(.6, 1.2); cane(p, [b, b + d * H * l * .30 + V(0, 0, H * .5), b + d * H * l + V(0, 0, H)], .105, sides=3, th=th)
    for i in range(nb): a = i * 2.4 + 1; d = DIR(a); r = R * .55 * math.sqrt((i + .5) / nb); blade(p, d * r - V(0, 0, .15), DIR(a + U(-.6, .6)), h * U(.40, .74), U(.17, .28), tint(p.R.choice(RC), U(.9, 1.12)), U(.35, 1.0))
@prop(451, False)
def ThornReedA(p): thornreed(p, 26, 12, 2.4, 7.4)  # 37 가시갈대
@prop(452, False)
def ThornReedB(p): thornreed(p, 18, 10, 2.0, 6.0)
@prop(453, False)
def BentReeds(p):  # 38 꺾인 가시갈대
    U = p.R.uniform
    for i in range(26):
        a = U(-.8, .9); d = DIR(a); b = V(U(-2.0, 1.2), U(-1.4, 1.4), -.2); H = U(3.2, 5.6)
        if i % 3: cane(p, [b, b + d * H * .2 + V(0, 0, H * .55), b + d * H * .6 + V(0, 0, H * .98), b + d * H * 1.0 + V(0, 0, H * 1.15)], .12, th=4)
        else: k = b + d * H * .16 + V(0, 0, H * .72); e = DIR(a + U(-.6, .6)); cane(p, [b, b.lerp(k, .5), k], .13, th=2); cane(p, [k, k + e * H * .55 - V(0, 0, H * .22), k + e * H * 1.05 - V(0, 0, H * .62)], .11, th=4)
    [blade(p, V(U(-2, 1.4), U(-1.4, 1.4), -.1), DIR(U(-.8, .8)), U(1.6, 3.0), .32, tint(p.R.choice(RC), U(.8, 1.05)), 1.0) for _ in range(9)]
@prop(454, False)
def ReedNest(p):  # 39 눌린 잠자리(지름 13)
    U = p.R.uniform; p.ground_patch(5.2, .35, col=(150, 134, 100), n=20, rings=3, mat="Straw"); twigring(p, (0, 0, 0), .8, 4.6, .3, .7, 34, .10, RC, sides=3); twigring(p, (0, 0, 0), 4.2, 6.2, .2, 2.3, 96, .10, RC, spikes=26, sides=3)
@prop(455, False)
def ReedStubble(p):  # 40 베인 자국(폭 14)
    U = p.R.uniform; p.ground_patch(7.0, .3, col=(96, 82, 66), n=20, rings=2, squash=.34)
    for i in range(34): x, y = U(-6.4, 6.4), U(-1.9, 1.9); h = U(1.4, 4.4); b = V(x, y, -.1); t = b + V(U(-.5, .5), U(-.3, .3), h); c = p.R.choice(RC); p.tube([b, b.lerp(t, .5) + V(U(-.08, .08), 0, 0), t], [.17, .16, .15], sides=4, col=tint(c, U(.85, 1.1)), cap=(214, 200, 168)); [cane(p, [b.lerp(t, k), b.lerp(t, k) + V(U(-.5, .5), U(-.4, .4), .5)], .06, th=0) for k in (U(.4, .9),)]
@prop(456, False)
def ReedBundle(p):  # 42 묶은 갈대단(길이 12)
    U = p.R.uniform; M = at(0, 0, 1.5) @ rz(20) @ ry(-10)
    for i in range(44): a = i * 2.4; r = 1.05 * math.sqrt((i + .5) / 44); y, z = math.cos(a) * r, math.sin(a) * r; f0, f1 = U(1.35, 2.0), U(1.35, 2.1); L0, L1 = U(4.4, 5.8), U(4.6, 6.6); q = [M @ V(-L0, y * f0 + U(-.1, .1), z * f0), M @ V(-1.6, y * 1.1, z * 1.1), M @ V(.2, y * .86, z * .86), M @ V(1.8, y * 1.1, z * 1.1), M @ V(L1, y * f1 + U(-.2, .2), z * f1 + U(-.2, .2))]; c = p.R.choice(RC); p.tube(q, [.15, .14, .13, .11, .03], sides=4, col=tint(c, U(.8, 1.12)), cap=(206, 190, 156)); [cane(p, [q[3].lerp(q[4], k), q[3].lerp(q[4], k) + V(U(-.3, .6), U(-.5, .5), U(-.4, .5))], .05, th=0) for k in (U(.2, .9),)]
    for x in (-.6, -.25, .1, .45, .8): p.rope([M @ V(x + .1 * math.sin(t * 2), math.cos(t) * 1.13, math.sin(t) * 1.13) for t in [TAU * j / 12 for j in range(13)]], .17, sides=5)
    knot(p, M @ V(.1, -.9, .8), .36)


# ════════ 시안 지도 · 자리 그림에만 있는 것(소품 판에는 없어 같은 돌로 새로 지음) ════════
def deckz(y, L=24.0): return .35 + 3.0 * (1 - min(1, abs(y) / L) ** 2)
@prop(461)
def StoneBridge(p):  # 강을 건너는 낡은 돌다리(길이 48, 폭 15). 건너는 쪽 = Y, 한가운데 윗면 3.35 · 양 끝 .35
    U = p.R.uniform; n = 14; d = 48 / n
    for i in range(n):
        y = -24 + d * (i + .5); a = math.degrees(math.atan2(deckz(y + .5) - deckz(y - .5), 1)); xs = [-6.6, U(-3.2, -1.4), U(1.2, 3.2), 6.6] if i % 2 else [-6.6, U(-.8, .8), 6.6]
        for x0, x1 in zip(xs, xs[1:]): p.chunk((x1 - x0 - .12, d - .12, 1.3), at((x0 + x1) / 2, y, deckz(y) - .65 + U(-.05, .05)) @ rx(a), cuts=2, depth=(.01, .05), bevel=.12, rough=0, jit=.02, base=False, col=tint(ROCK, U(.88, 1.08)))
    for s in (-1, 1):
        for c in (-8.6, 8.6):  # 아치 둘: 쐐기돌
            for k in range(9): a0, a1 = math.pi * k / 9, math.pi * (k + 1) / 9; am = (a0 + a1) / 2; p.chunk((1.7, 5.4 * math.pi / 9 - .06, 1.5), at(s * 6.35, c + math.cos(am) * 5.0, -3.5 + math.sin(am) * 5.0) @ rx(math.degrees(am) - 90), cuts=1, depth=(.01, .06), bevel=.12, rough=0, base=False, col=tint(ROCK, U(.86, 1.06)))
        p.chunk((1.9, 4.4, 5.4), at(s * 6.3, 0, -1.1), cuts=2, depth=(.02, .08), bevel=.14, rough=0, base=False); p.chunk((2.6, 5.0, 2.4), at(s * 6.9, 0, -2.7), cuts=2, depth=(.02, .1), bevel=.18, rough=0, base=False)
        for y0, y1 in ((-23.6, -19), (-19, -14.6), (14.6, 19), (19, 23.6)): m = (y0 + y1) / 2; h = deckz(m) + 2.6; p.chunk((1.8, y1 - y0 - .08, h), at(s * 6.3, m, deckz(m) - .8 - h / 2), cuts=2, depth=(.02, .08), bevel=.12, rough=0, base=False, col=tint(ROCK, U(.86, 1.04)))
        for i in range(12):  # 난간돌: 몇 장은 빠지거나 기움
            y = -20.4 + 3.4 * (i + .5); miss = (s > 0 and i in (4, 9)) or (s < 0 and i in (7,)); lean = U(-3, 3) if not (s < 0 and i == 3) else 13
            if miss: p.stone(U(.5, .8), at(s * U(4.6, 5.6), y, deckz(y) + .3)); continue
            a = math.degrees(math.atan2(deckz(y + .5) - deckz(y - .5), 1)); p.chunk((1.35, 3.25, U(1.7, 2.3)), at(s * 6.75, y, deckz(y) + .85) @ rx(a) @ ry(lean), cuts=2, depth=(.02, .1), bevel=.16, rough=0, jit=.04, base=False, col=tint(ROCK, U(.9, 1.1)))
        for e in (-1, 1): h = 5.4 if (s, e) != (1, 1) else 3.6; p.chunk((2.1, 2.1, h), at(s * 6.75, e * 21.9, h / 2 - .4), cuts=4, depth=(.02, .09), bevel=.12, rough=0, base=False); None if h < 5 else p.chunk((2.7, 2.7, .8), at(s * 6.75, e * 21.9, h - .2), cuts=2, depth=(.02, .08), bevel=.18, rough=0, base=False, col=ROCK_L)


def hexpave(p, R0, r, keep=1.0):  # 언덕 위를 덮은 육각 바위판(시안 자리 9): 윗면이 땅에서 살짝 뜸
    U = p.R.uniform; w = r * math.sqrt(3) + .34; ph = [U(0, 6) for _ in range(3)]; tilt0 = U(0, 60)
    for i in range(-9, 10):
        for j in range(-9, 10):
            c = V((i + (j % 2) * .5) * w, j * w * .866, 0); a = math.atan2(c.y, c.x); lim = R0 * (.80 + .12 * math.sin(a * 2 + ph[0]) + .10 * math.sin(a * 5 + ph[1]))
            if c.length > lim or p.R.random() > keep: continue
            q = [c + DIR(TAU * (k + .5) / 6) * r * U(.93, 1.02) for k in range(6)]; M = rz(tilt0); prism(p, [((M @ v).x, (M @ v).y) for v in q], -.7, U(.10, .30) + (.35 if p.R.random() < .12 else 0), .20, tint(ROCK, U(.88, 1.10)), tilt=.012)
@prop(462, False)
def HexPaveA(p): hexpave(p, 20, 4.5)
@prop(463, False)
def HexPaveB(p): hexpave(p, 13, 3.9, .92)
@prop(464, False)
def RotReeds(p):  # 68 썩은 검은 갈대: 길게 휘어 꺾인 잎 · 가는 검은 이삭
    reedclump(p, 34, 2.7, 5.2, ((.5, 6.3, 1.25, 0), (2.0, 5.6, 1.1, 0), (3.6, 6.6, 1.3, 0), (5.0, 5.0, 1.0, 0), (4.3, 4.4, 1.0, 0)), col=(62, 60, 50), tc=(66, 52, 42), w=.25, tk=.55); U = p.R.uniform
    for a in (.9, 2.7, 4.2, 5.6): d = DIR(a); b = d * 1.0; blade(p, b + V(0, 0, .9), DIR(a + U(-.6, .6)), U(2.6, 3.4), .24, tint((70, 68, 54), U(.8, 1.2)), 1.7)
@prop(466)
def MudTree(p):  # 69 뻘에 선 죽은 나무: 땅을 움켜쥔 뿌리 · 옆으로 뻗어 꺾인 가지마다 늘어진 이끼
    U = p.R.uniform; S = strandtree(p, H=25, R=2.6, n=8, turn=.9, flare=2.3, split=(.36, .70), reach=9.5, rise=.95, col=(98, 92, 70), spike=0, twigs=3, tris=2300, thorn=0, h=.25, k=.34, kids=1, lean=(-.10, .02))
    for P, Q, _ in S:
        for i in range(int(len(P) * .50), len(P), 2): p.hang(P[i] - V(0, 0, Q[i] * .5), U(1.8, 4.4), n=3, col=(106, 112, 56), w=.40)


@prop(467, False)
def SpireShaft(p):  # 1 첨탑 위쪽 몸통 한 토막(폭 21, 높이 63): 모서리 큰 돌기둥 · 매끈한 벽에 세로 골 셋 · 창 셋 · 맨 위 돌띠. 위로 되풀이해 천장까지
    U = p.R.uniform; w = 9.7
    for k in range(4):
        M = rz(90 * k); C = -w + .75; z = 0
        for j, h in enumerate((11.2, 9.4, 12.0, 8.8, 10.6, 8.4)): a = 4.5 if j % 2 else 3.95; p.chunk((a, a, h * .995), M @ at(C + U(-.06, .06), C + U(-.06, .06), z + h / 2), cuts=2, depth=(.02, .10), bevel=.13, rough=0, jit=.02, base=False, col=tint(ROCK, U(.92, 1.07))); z += h
        for i, x in enumerate((-5.15, 0, 5.15)):
            z = 0
            for h in ((23, 38), (34, 27), (18, 43))[(i + k) % 3]: p.chunk((5.2, 2.2, h * .998), M @ at(x, -w + 1.1 + U(-.07, .07), z + h / 2), cuts=3, depth=(.006, .03), bevel=.05, rough=0, jit=.008, front=True, base=False, col=tint(ROCK, U(.93, 1.04))); z += h
            o = -w - .02; q = lambda a, b, c: M @ V(x + a, o - b, 41 + c)
            p.raw("Dark", [q(-.65, .08, 0), q(.65, .08, 0), q(.65, .08, 5.2), q(-.65, .08, 5.2)], [[0, 1, 2, 3]], [(16, 14, 20)]); [p.tube([q(e, .16, 0), q(e, .16, 5.2)], .07, sides=3, col=(60, 56, 60), mat="Iron", caps=False) for e in (-.2, .2)]
            for d, e, c in (((.6, .7, 6.0), -.95, 2.7), ((.6, .7, 6.0), .95, 2.7), ((2.6, .8, .7), 0, 5.75), ((3.1, 1.1, .8), 0, -.55)): p.chunk(d, M @ at(x + e, o - .15, 41 + c), cuts=0, bevel=.10, rough=0, jit=.02, base=False, col=ROCK_L)
        for x in (-2.58, 2.58):
            z = 0
            for h in (17.5, 14.6, 15.8, 12.6): p.chunk((1.75, 1.7, h * .995), M @ at(x + U(-.04, .04), -w - .10, z + h / 2), cuts=2, depth=(.01, .06), bevel=.12, rough=0, jit=.015, front=True, base=False, col=tint(ROCK, U(.95, 1.06))); z += h
        for x in (-4.6, .2, 4.9): p.chunk((4.9, 2.7, 1.9), M @ at(x, -w + .25, 61.3 + U(-.05, .05)), cuts=2, depth=(.02, .08), bevel=.18, rough=0, base=False, col=ROCK_L)
        p.chunk((14.2, 2.2, .9), M @ at(0, -w + .3, 59.8), cuts=2, depth=(.01, .05), bevel=.16, rough=0, base=False); p.chunk((5.5, 5.5, 2.6), M @ at(C, C, 61.7), cuts=3, depth=(.03, .1), bevel=.18, rough=0, base=False, col=ROCK_L)
@prop(469, False)
def SpireWallC(p):  # 1 첨탑 셋째 단 한 면(폭 24, 높이 30, 창 셋): 모서리 기둥이 벽 위로 솟음. 네 번 돌려 세움
    buttress(p, -10.6, 4.1, 29.2, steps=((1.24, 1.5), (1.1, 1.1)), cap=.8, up=4.4); panels(p, -8.9, 8.9, -.5, 28.6, 1, 1); [slitwin(p, x, 15.6, h=5.2) for x in (-5.3, 0, 5.3)]; crest(p, -8.9, 8.9, 27.9, 1.5)
@prop(468, False)
def ManaGem(p):  # 제단 홈에 놓이는 마석: 거친 돌 받침 위 육각 결정
    [p.stone(p.R.uniform(.34, .5), at(math.cos(a) * .62, math.sin(a) * .62, .08), flat=.6, cuts=4) for a in (.3, 1.6, 2.7, 3.9, 5.2)]; p.lathe([(0.001, .1), (.62, .55), (.80, 1.05), (.46, 2.0), (0.001, 2.75)], rz(12) @ rx(7), n=6, col=(214, 90, 74), mat="Glow", smooth=False)


# ════════ 표면 그림 굽기 ════════  no = 시안 번호(색을 그 그림에 맞춤) · moss = 이끼 · wear = 닳은 모서리 · glow = (색, 번지는 거리, 세기)
LOOK3 = {
    "SpireWallA": dict(no=1, size=1024, far=(40, 60, 1), moss=.16, stain=.95, streak=.16, light=1.32, sat=.8, cont=.9, post=(.98, .97, 1.06)), "SpireWallDoor": dict(no=1, size=1024, far=(40, 60, 1), moss=.16, stain=.95, streak=.16, light=1.32, sat=.8, cont=.9, post=(.98, .97, 1.06)), "SpireWallB": dict(no=1, size=1024, far=(40, 60, 1), moss=.12, stain=.85, streak=.16, light=1.32, sat=.8, cont=.9, post=(.98, .97, 1.06)), "SpireWallC": dict(no=1, size=1024, far=(40, 60, 1), moss=.10, stain=.75, streak=.16, light=1.32, sat=.8, cont=.9, post=(.98, .97, 1.06)), "SpireDoor": dict(no=2, moss=.2, light=1.12), "PortalDais": dict(no=4, moss=.25, mossc=(96, 74, 44)), "FirePost": dict(no=5, rust=.25), "SpireChunk": dict(no=6, moss=.3),
    "GlowTree": dict(no=7, glow=((186, 140, 255), 1.9, .75)), "TwinTree": dict(no=9), "FingerStump": dict(no=11), "LightTree": dict(no=12, glow=((186, 150, 255), .55, .55)), "ThornTreeA": dict(no=7), "ThornTreeB": dict(no=7), "ThornTreeC": dict(no=7),
    "SnakeBush": dict(no=13), "ThornArch": dict(no=14, glow=((186, 140, 255), .9, .6)), "CrawlRoots": dict(no=15, paint={"Dirt": paintbake.mud}), "VineCurtain": dict(no=16), "VioletCaps": dict(no=17), "WitchLantern": dict(no=19, rust=.4), "CrossbowTrap": dict(no=20, rust=.3), "GuideRope": dict(no=21), "HoundBones": dict(no=22, rust=.7), "FairyNest": dict(no=24, moss=.12),
    "HouseFront": dict(no=25, size=1024, moss=.22, far=(40, 60, 1)), "HouseBack": dict(no=25, size=1024, moss=.22, far=(40, 60, 1)), "HouseRoof": dict(no=25, size=1024, moss=.45, far=(60, 90, 1)), "HouseInside": dict(size=1024, far=(60, 90, 1), dirt=.35, light=.8), "HouseFloor": dict(size=1024, light=.8), "WitchDoor": dict(no=25, fit=.6), "FlowerA": dict(no=26, fit=0, ao=.45, dirt=.2, light=.86), "FlowerB": dict(no=26, fit=0, ao=.45, dirt=.2, light=.86), "FlowerC": dict(no=26, fit=0, ao=.45, dirt=.2, light=.86), "GardenFence": dict(no=28), "GardenGate": dict(no=28), "GardenWell": dict(no=29, moss=.12), "BenchApples": dict(no=30), "Hearth": dict(no=31, fit=.7, rust=.2, glow=((255, 140, 58), 4.4, .85), far=(40, 60, 1)), "BookShelf": dict(no=32, ao=.7, far=(40, 60, 1)), "RoundTable": dict(no=33), "PatchBed": dict(no=34), "RoundRug": dict(no=35), "HerbBeam": dict(no=36, ao=.55),
    "HexColumnsA": dict(rock=(.86, .94, 1.03), no=43), "HexColumnsB": dict(rock=(.86, .94, 1.03), no=43), "HexColumnsC": dict(rock=(.86, .94, 1.03), no=43), "SteelLedge": dict(rock=(.86, .94, 1.03), no=44), "LeanSlab": dict(rock=(.86, .94, 1.03), no=45), "WindPine": dict(rock=(.76, .86, .98), no=48, ao=.7), "FalconNest": dict(rock=(.86, .94, 1.03), no=49, ao=.65, rust=.5), "WormBoulder": dict(rock=(.86, .94, 1.03), no=50, ao=.75), "ChainRail": dict(no=52), "SteelShield": dict(no=53, rust=.8), "SlateCairn": dict(rock=(.86, .94, 1.03), no=54),
    "TailReeds": dict(no=55, ao=.5), "TailReedsB": dict(no=55, ao=.5), "PlainReeds": dict(no=55, ao=.5), "LilyPads": dict(no=56), "StiltTree": dict(no=57, moss=.45), "StiltTreeB": dict(no=57, moss=.4), "PlankWalk": dict(no=60), "EggNest": dict(no=62), "FishRack": dict(no=63), "ReedBoat": dict(no=65), "ShellShields": dict(no=66), "LizardHut": dict(no=61, moss=.22, size=1024, far=(40, 60, 1)),
    "LizardPost": dict(no=64, moss=.34, paint={"Wood": paintbake.carved}, far=(40, 60, 1)), "BentTree": dict(no=8, far=(26, 34, .6)), "BigFishBones": dict(no=71), "DriftPile": dict(no=70), "MudDome": dict(no=73, moss=0), "HarpoonNet": dict(no=74, ao=.8, rust=.3), "FrogEggs": dict(no=75), "WreckBoat": dict(no=76), "FishLamp": dict(no=77, glow=((214, 232, 96), 2.2, .5), fit=.75), "FishTrap": dict(no=78),
    "LedgeRock": dict(no=79), "DryWall": dict(no=80), "WindTree": dict(no=81), "EarthSteps": dict(no=84), "StoneStackA": dict(no=85), "StoneStackB": dict(no=85), "Shrine": dict(no=86), "StaffRow": dict(no=87), "CandlePost": dict(no=88), "RestBench": dict(no=89), "BellPost": dict(no=90, rust=.12),
    "GiantColumn": dict(no=91, far=(16, 34, .5)), "GiantColumnBroken": dict(no=91), "ColumnFallen": dict(no=91), "ArchWall": dict(no=92, moss=.08), "GrandStair": dict(no=93), "DomeShard": dict(no=94, far=(40, 60, 1), size=1024), "Pedestal": dict(no=102), "FeetPedestal": dict(no=102),
    "LogWall": dict(no=103), "TuskGate": dict(no=104), "GateBeam": dict(no=103), "HideTent": dict(no=105, fit=.85), "WatchTower": dict(no=106, far=(40, 60, 1)), "BigFire": dict(no=107, fit=.5, glow=((255, 130, 50), 3.4, .7)), "Barricade": dict(no=108), "WarDrum": dict(no=109), "MeatRack": dict(no=110, rust=.3), "WeaponRack": dict(no=111, rust=.3), "OrcForge": dict(no=112, rust=.2, glow=((255, 110, 44), 3.2, .6)), "OrcAltar": dict(no=115, size=1024, moss=.1, far=(40, 60, 1)), "OfferTable": dict(no=116, blood=.5), "StoneBrazier": dict(no=119, fit=.6, glow=((255, 130, 50), 2.6, .7)), "PebbleBasin": dict(no=120),
    "StoneBridge": dict(no=1, moss=.13, far=(40, 60, 1), size=1024), "HexPaveA": dict(rock=(.86, .94, 1.03), no=44, moss=0), "HexPaveB": dict(rock=(.86, .94, 1.03), no=44, moss=0), "RotReeds": dict(no=68, ao=.5), "MudTree": dict(no=69, moss=.34), "SpireShaft": dict(no=1, size=1024, far=(40, 60, 1), moss=.06, stain=.6, streak=.16, light=1.32, sat=.8, cont=.9, post=(.98, .97, 1.06)), "ManaGem": dict(size=256),
    "ThornReedA": dict(no=37, ao=.4), "ThornReedB": dict(no=37, ao=.4), "BentReeds": dict(no=38, ao=.4), "ReedNest": dict(no=39, ao=.55), "ReedStubble": dict(no=40), "ReedBundle": dict(no=42),
}


paintbake.install(globals())
# ── 이 아래는 다음 묶음 ──
main()
