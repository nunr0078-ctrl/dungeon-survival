# 4층 천공의 탑 벽·바닥에 바르는 「이어지는 그림」(MaterialVariant 용: 색 + 요철). 시안 assets/floor4/4층_시안_*.jpg 의 자리 1·2·4·5·6·10·12·14·15·17
#   python3 tools/floor4_tiles.py <출력 폴더> [이름,…]   → <이름>.png · <이름>_n.png(1024²) + board.jpg
# 돌 한 장마다 제 좌표로 칠해서(tools/paint/paintbake.stone) 가장자리가 저절로 이어짐. 바탕은 밝은 회색 — 자리마다 Part.Color 로 물들임
import os, sys, math
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE + "/paint")
import cv2, numpy as np, random
from paintbake import stone, fbm, worley, ss, mx, T, F, rgb
OUT = sys.argv[1]; ONLY = sys.argv[2].split(",") if len(sys.argv) > 2 else None; os.makedirs(OUT, exist_ok=True)
N = 2048


def periodic(seed, scale, tile, oct_=3):  # 이어지는 흐린 무늬(주파수로 거름). scale = 무늬 크기(스터드)
    r = np.random.default_rng(seed); w = np.fft.rfft2(r.standard_normal((512, 512))); fy = np.fft.fftfreq(512)[:, None] * 512; fx = np.fft.rfftfreq(512)[None] * 512; f = np.sqrt(fx * fx + fy * fy); k = 0
    for o in range(oct_): c = tile / scale * 2 ** o; k = k + .55 ** o * np.exp(-((f - c) / (c * .45 + .5)) ** 2)
    n = np.fft.irfft2(w * k, s=(512, 512)); n = n / n.std(); return cv2.resize(np.tile(n, (3, 3)).astype(F), (N * 3, N * 3), interpolation=cv2.INTER_CUBIC)[N:2 * N, N:2 * N]


def courses(tile, hs, wr, seed, jog=.0):  # 줄 맞춰 쌓은 돌: hs = 줄마다 높이(합 = tile), wr = 너비 범위 → 네모 목록(이어짐)
    R = random.Random(seed); out = []; y = 0
    for i, h in enumerate(hs):
        best = None
        for _ in range(400):
            ws = []
            while sum(ws) < tile: ws.append(R.uniform(*wr))
            k = tile / sum(ws); ws = [w * k for w in ws]; o = R.uniform(0, tile); js = sorted((o + sum(ws[:j])) % tile for j in range(len(ws)))
            if min(ws) < wr[0] * .92: continue
            pj = out[-1][0] if out else []; d = min((min(abs(a - b), tile - abs(a - b)) for a in js for b in pj), default=9); d = min(d, 1.4) - .02 * _ / 40  # 윗줄 이음매와 어긋나게
            if best is None or d > best[0]: best = (d, ws, o, js)
        out.append((best[3], best[1], best[2], y, h)); y += h
    polys = []
    for js, ws, o, y, h in out:
        x = o
        for w in ws: polys.append([(x, y), (x + w, y), (x + w, y + h), (x, y + h)]); x += w
    return polys


def ashlar(tile, unit, sizes, seed, tries=1500):  # 크기가 섞인 돌벽: 바둑판(한 칸 = unit)에 네모를 빈틈없이 채움. sizes = [(가로 칸, 세로 칸, 무게)]
    n = round(tile / unit); unit = tile / n; best = None  # 딱 나눠 떨어져야 이웃 꼭짓점이 같은 자리로 읽힘
    for t in range(tries):
        R = random.Random(seed * 1000 + t); g = [[-1] * n for _ in range(n)]; rs = []; bad = 0
        for y in range(n):
            x0 = R.randrange(n)
            for x in range(n):
                x = (x + x0) % n  # 줄마다 다른 데서 시작해야 그림 끝 이음매가 한 줄로 안 보임
                if g[y][x] >= 0: continue
                ok = []
                for w, h, k in sizes:
                    cs = [((x + i) % n, (y + j) % n) for i in range(w) for j in range(h)]
                    if all(g[b][a_] < 0 for a_, b in cs):
                        up = g[(y - 1) % n][x]; ab = g[(y - 1) % n][(x - 1) % n]; e = 1 if up >= 0 and up != ab else 0; up2, ab2 = g[(y - 1) % n][(x + w) % n], g[(y - 1) % n][(x + w - 1) % n]; e += 1 if up2 >= 0 and up2 != ab2 else 0  # 위 이음매와 한 줄로 이어지면 덜 고름
                        ok.append((w, h, k * (.12 ** e), cs))
                if not ok: bad += 4; g[y][x] = len(rs); rs.append((x, y, 1, 1)); continue
                q = R.choices(ok, [o[2] for o in ok])[0]
                for a_, b in q[3]: g[b][a_] = len(rs)
                rs.append((x, y, q[0], q[1])); bad += (q[0] == 1) * 1.5 + (q[1] == 1) * .25  # 자잘한 돌은 되풀이가 눈에 띔
        if best is None or bad < best[0]: best = (bad, rs)
    return [[(x * unit, y * unit), ((x + w) * unit, y * unit), ((x + w) * unit, (y + h) * unit), (x * unit, (y + h) * unit)] for x, y, w, h in best[1]]


def crooked(polys, tile, amp, seed):  # 모서리를 조금씩 밀어 삐뚤빼뚤하게(같은 자리 꼭짓점은 같이 움직임)
    def mv(p):
        q = (round(p[0] % tile, 3) % tile, round(p[1] % tile, 3) % tile); r = random.Random(hash((q, seed)) & 0xffffff); return (p[0] + r.uniform(-amp, amp), p[1] + r.uniform(-amp, amp) * .8)
    return [[mv(p) for p in q] for q in polys]


def tjoint(polys, tile, eps=.02):  # 벽돌처럼 어긋난 이음매: 이웃 꼭짓점이 내 변 위에 있으면 끼워 넣음(밀어도 틈이 안 벌어지게)
    P = {(round(p[0] % tile, 3) % tile, round(p[1] % tile, 3) % tile) for q in polys for p in q}; out = []
    for q in polys:
        n = []
        for a, b in zip(q, q[1:] + q[:1]):
            n.append(a); L = math.dist(a, b); on = []
            for p in P:
                for ox in (-tile, 0, tile, 2 * tile):
                    for oy in (-tile, 0, tile):
                        c = (p[0] + ox, p[1] + oy); t = ((c[0] - a[0]) * (b[0] - a[0]) + (c[1] - a[1]) * (b[1] - a[1])) / L / L
                        if eps < t < 1 - eps and abs((c[0] - a[0]) * (b[1] - a[1]) - (c[1] - a[1]) * (b[0] - a[0])) / L < eps: on.append((t, c))
            for t, c in sorted(on):
                if not n or math.dist(n[-1], c) > eps: n.append(c)
        out.append(n)
    return out


def split(polys, chance, seed, minA):  # 큰 판돌을 비스듬히 갈라 놓음
    R = random.Random(seed); out = []
    for q in polys:
        A = abs(sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(q, q[1:] + q[:1]))) / 2
        if A < minA or R.random() > chance: out.append(q); continue
        c = [sum(p[k] for p in q) / len(q) for k in (0, 1)]; a = R.uniform(0, math.pi); n = (math.cos(a), math.sin(a)); d0 = n[0] * c[0] + n[1] * c[1] + R.uniform(-.8, .8); A_, B_ = [], []
        for p, r in zip(q, q[1:] + q[:1]):
            dp, dr = n[0] * p[0] + n[1] * p[1] - d0, n[0] * r[0] + n[1] * r[1] - d0; (A_ if dp >= 0 else B_).append(p)
            if dp * dr < 0: t = dp / (dp - dr); m = (p[0] + (r[0] - p[0]) * t, p[1] + (r[1] - p[1]) * t); A_.append(m); B_.append(m)
        out += [z for z in (A_, B_) if len(z) > 2]
    return out


def paint(name, tile, polys, col, joint=.10, bevel=.22, round_=.25, wob=.10, depth=.30, var=.10, hue=.03, lift=.10, crack=1.0, moss=0.0, dirt=.30, dirtc=(70, 66, 62), jointc=(54, 53, 58), up=.55, wear=.35, tilt=.05, sgain=1.0, seed=1, nk=1.0, soft=0.0, chip=.25, grain=None):
    """tile = 한 변(스터드), polys = 돌 한 장마다 꼭짓점. up = 위에서 비추는 빛을 그림에 얼마나 칠할지(벽 .55, 바닥 .15)"""
    px = N / tile; ID = np.full((N, N), -1, np.int32); D = np.full((N, N), -9.0, F); LX, LY = np.zeros((N, N), F), np.zeros((N, N), F); cen, siz = [], []
    for i, q in enumerate(polys):
        q = np.array(q, float); c = q.mean(0); A = abs(sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(q, np.roll(q, -1, 0)))) / 2; cen.append(c); siz.append(math.sqrt(A)); sgn = np.sign(sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(q, np.roll(q, -1, 0))))
        lo, hi = q.min(0) - .3, q.max(0) + .3
        for ox in (-tile, 0, tile):
            for oy in (-tile, 0, tile):
                x0, x1, y0, y1 = (int(math.floor(v)) for v in ((lo[0] + ox) * px, (hi[0] + ox) * px, (lo[1] + oy) * px, (hi[1] + oy) * px)); x0, x1, y0, y1 = max(0, x0), min(N, x1), max(0, y0), min(N, y1)
                if x0 >= x1 or y0 >= y1: continue
                X, Y = np.meshgrid((np.arange(x0, x1) + .5) / px - ox, (np.arange(y0, y1) + .5) / px - oy); d = np.full(X.shape, 99.0)
                Q = q if sgn > 0 else q[::-1]; ins_ = np.zeros(X.shape, bool); d2 = np.full(X.shape, 1e9)
                for a, b in zip(Q, np.roll(Q, -1, 0)):
                    e = b - a; t = np.clip(((X - a[0]) * e[0] + (Y - a[1]) * e[1]) / max(e @ e, 1e-9), 0, 1); d2 = np.minimum(d2, (X - a[0] - t * e[0]) ** 2 + (Y - a[1] - t * e[1]) ** 2); cr = ((a[1] > Y) != (b[1] > Y)) & (X < (b[0] - a[0]) * (Y - a[1]) / (b[1] - a[1] + 1e-12) + a[0]); ins_ ^= cr
                d = np.sqrt(d2) * np.where(ins_, 1, -1); cr_ = random.Random(i * 77 + seed)
                for j in range(len(Q)):
                    v0, v, v1 = Q[j - 1], Q[j], Q[(j + 1) % len(Q)]; e0, e1 = (v - v0) / math.dist(v, v0), (v1 - v) / math.dist(v1, v); turn = e0[0] * e1[1] - e0[1] * e1[0]; k = round_ * cr_.uniform(.7, 1.5) + (round_ * cr_.uniform(.8, 2.0) if cr_.random() < chip else 0)
                    if turn < .55: continue
                    s0 = e0[0] * (Y - v[1]) - e0[1] * (X - v[0]); s1 = e1[0] * (Y - v[1]) - e1[1] * (X - v[0]); cm = (s0 < k) & (s1 < k) & (s0 > -.3) & (s1 > -.3); d = np.where(cm, np.minimum(d, k - np.sqrt(np.clip(k - s0, 0, None) ** 2 + np.clip(k - s1, 0, None) ** 2)), d)
                sl = (slice(y0, y1), slice(x0, x1)); m = d > D[sl]; ID[sl][m] = i; D[sl][m] = d[m]; LX[sl][m] = (X - c[0])[m]; LY[sl][m] = (Y - c[1])[m]
    n = len(polys); R = np.random.default_rng(seed); rnd = R.random(n).astype(F); siz = np.array(siz, F); I = ID.ravel(); lx, ly = LX.ravel(), LY.ravel(); r = rnd[I]; P = np.stack([lx + r * 91, -ly + r * 53, r * 17], 1).astype(F); S = siz[I]
    base = np.array(col, F) / 255; bv = (1 + var * (R.random(n) * 2 - 1)).astype(F); hv = (R.random((n, 1)) * 2 - 1).astype(F) * np.array([hue, 0, -hue], F); C = (base * bv[:, None] * (1 + hv))[I]
    w = fbm(P, 1.1, 3, 5) + .5 * fbm(P, 3.5, 2, 6); d = D.ravel() - joint / 2 - wob * np.clip(w + .15, -.4, 1.2)
    if grain: c, h = grain(T(p=P, g=P, n=np.tile(F([0, 0, 1]), (len(P), 1)), c=C, S=S, R=S / 2, r=r, W=S, dim0=S, ax=np.tile(F([1, 0, 0]), (len(P), 1))))
    else: c, h = stone(T(p=P, g=P, n=np.tile(F([0, 0, 1]), (len(P), 1)), c=C, S=S, R=S / 2, r=r), crack)
    if soft: c = mx(c, C * (1 + .10 * fbm(P, .6, 3, 7))[:, None], np.full(len(c), soft, F)); h = h * (1 - soft)
    ins = ss(0, bevel, d); prof = np.sqrt(np.clip(1 - (1 - np.clip(d / bevel, 0, 1)) ** 2, 0, 1)); tl = (R.random((n, 2)) * 2 - 1).astype(F) * tilt; hb = lift * (rnd[I] - .5) + tl[I, 0] * lx / S + tl[I, 1] * ly / S
    H = np.where(d > 0, depth * prof + hb + h * sgain * ins, -.04 + .03 * fbm(np.stack([lx * 2 + 7, ly * 2, 0 * lx], 1).astype(F), 2, 2, 8)).reshape(N, N).astype(F); H = cv2.GaussianBlur(np.pad(H, 8, mode="wrap"), (0, 0), .9)[8:-8, 8:-8]
    def blur(a, s): k = int(s * 3) + 2; return cv2.GaussianBlur(np.pad(a, k, mode="wrap"), (0, 0), s)[k:-k, k:-k]
    gx = (np.roll(H, -1, 1) - np.roll(H, 1, 1)) * px / 2; gy = (np.roll(H, -1, 0) - np.roll(H, 1, 0)) * px / 2; on = ss(-.03, .05, d)
    ao = np.clip(1 - 2.0 * np.clip(blur(H, px * .10) - H, 0, .5) - 1.0 * np.clip(blur(H, px * .35) - H, 0, .6), .25, 1).ravel(); jt = np.array(jointc, F) / 255 * (1 + .35 * fbm(P, 2.2, 3, 9))[:, None]; c = mx(jt.astype(F), c, on)
    rel = np.tanh(gy.ravel() * 1.2) * up; c = c * (1 + .42 * rel)[:, None] * (.35 + .65 * ao)[:, None]
    ed = np.exp(-((d - bevel * .62) / (bevel * .42)) ** 2) * ss(-.25, .25, fbm(P, 1.5, 3, 12)) * wear * (.55 + .45 * np.clip(rel / max(up, .1), -1, 1)); c = mx(c, np.minimum(1, c * 1.32 + .025), np.clip(ed, 0, 1))
    lf = periodic(seed + 50, tile / 2.5, tile).ravel(); c = c * (1 + .055 * lf)[:, None]
    if dirt: q = periodic(seed + 60, tile / 4, tile, 4).ravel(); dm = np.clip(ss(-.3, 1.4, q + .9 * (1 - ss(0, .7, d))) * dirt, 0, 1); c = mx(c, c * .55 + np.array(dirtc, F) / 255 * .45 * (1 + .3 * fbm(P, 2.5, 3, 14))[:, None], dm)
    if moss: q = periodic(seed + 70, tile / 4, tile, 4).ravel(); mm = ss(.55, 1.9, q + 1.3 * (1 - ss(-.05, .55, d)) + .6 * fbm(P, 1.6, 3, 15)) * moss; c = mx(c, np.array((84, 92, 62), F) / 255 * (.75 + .6 * fbm(P, 4, 3, 16))[:, None] * (.5 + .5 * ao)[:, None], mm)
    img = np.clip(c, 0, 1).reshape(N, N, 3); img = cv2.resize(img, (1024, 1024), interpolation=cv2.INTER_AREA)
    H2 = cv2.resize(H, (1024, 1024), interpolation=cv2.INTER_AREA); p2 = 1024 / tile; gx = (np.roll(H2, -1, 1) - np.roll(H2, 1, 1)) * p2 / 2 * nk; gy = (np.roll(H2, -1, 0) - np.roll(H2, 1, 0)) * p2 / 2 * nk; nz = 1 / np.sqrt(gx * gx + gy * gy + 1); nm = np.stack([-gx * nz, gy * nz, nz], 2) * .5 + .5  # 오픈지엘 방향(+Y 위)
    cv2.imwrite(f"{OUT}/{name}.png", (img[:, :, ::-1] * 255 + .5).astype(np.uint8)); cv2.imwrite(f"{OUT}/{name}_n.png", (nm[:, :, ::-1] * 255 + .5).astype(np.uint8)); print(name, "%d장" % n, "밝기 %.0f" % (img.mean() * 255), flush=True)


BIG = [(3, 2, 5), (4, 2, 6), (5, 2, 3), (2, 2, 1.6), (3, 1, .8), (2, 1, .5), (3, 3, .7), (4, 3, .6)]
def T_Wall(): paint("f4_wall", 26, ashlar(26, 2, BIG, 5), (158, 156, 163), joint=.12, bevel=.32, round_=.34, wob=.12, depth=.42, var=.10, hue=.014, lift=.22, crack=.62, moss=.30, dirt=.30, tilt=.14, soft=.30, chip=.20, seed=3)
def T_Floor(): paint("f4_floor", 32, split(crooked(tjoint(ashlar(32, 2.6667, [(3, 2, 4), (4, 3, 5), (3, 3, 4), (4, 2, 4), (2, 2, 1), (5, 3, 2), (2, 3, 1)], 9), 32), 32, .55, 5), .30, 8, 38), (160, 159, 163), joint=.10, bevel=.24, round_=.26, wob=.13, depth=.26, var=.085, hue=.012, lift=.18, crack=.7, moss=.14, dirt=.38, up=.18, wear=.42, tilt=.09, soft=.30, seed=7)
def T_Pale(): paint("f4_pale", 24, ashlar(24, 2, [(3, 2, 3), (4, 2, 6), (5, 2, 4), (3, 1, .4), (4, 3, .6)], 21), (206, 205, 202), joint=.05, bevel=.13, round_=.10, wob=.05, depth=.14, var=.045, hue=.008, lift=.05, crack=.5, moss=.05, dirt=.20, dirtc=(124, 122, 116), jointc=(104, 104, 108), wear=.22, tilt=.04, sgain=.6, soft=.55, chip=.12, seed=22)
def T_PaleFloor(): paint("f4_pale_floor", 32, split(crooked(tjoint(ashlar(32, 2.6667, [(3, 3, 4), (4, 3, 5), (3, 2, 2), (4, 2, 3), (5, 3, 2)], 33), 32), 32, .30, 6), .22, 9, 40), (202, 201, 200), joint=.07, bevel=.17, round_=.16, wob=.08, depth=.17, var=.05, hue=.008, lift=.08, crack=.7, moss=.05, dirt=.26, dirtc=(126, 124, 118), jointc=(96, 96, 101), up=.15, wear=.28, tilt=.05, sgain=.8, soft=.5, seed=32)
def T_Maze(): paint("f4_maze", 21, courses(21, [2.7, 2.5, 2.8, 2.5, 2.7, 2.4, 2.8, 2.6], (3.0, 5.6), 41), (156, 156, 162), joint=.12, bevel=.24, round_=.26, wob=.10, depth=.34, var=.11, hue=.014, lift=.20, crack=.6, moss=.14, dirt=.30, tilt=.12, soft=.25, chip=.20, seed=42)
def T_MazeFloor(): paint("f4_maze_floor", 24, crooked(tjoint(courses(24, [3.2, 2.8, 3.1, 2.8, 3.1, 2.9, 3.2, 2.9], (3.6, 6.6), 51), 24), 24, .16, 7), (156, 156, 161), joint=.10, bevel=.20, round_=.22, wob=.10, depth=.24, var=.09, hue=.012, lift=.16, crack=.6, moss=.12, dirt=.36, up=.18, wear=.36, tilt=.08, soft=.25, seed=52)
def T_Brick(): paint("f4_brick", 20, courses(20, [1.72, 1.6, 1.7, 1.62, 1.72, 1.6, 1.7, 1.66, 1.68, 1.64, 1.72, 1.64], (2.5, 4.6), 61), (142, 110, 104), joint=.13, bevel=.20, round_=.22, wob=.11, depth=.30, var=.17, hue=.05, lift=.22, crack=.7, dirt=.34, dirtc=(62, 46, 44), jointc=(54, 42, 40), wear=.40, tilt=.14, soft=.25, chip=.22, seed=62)
def T_BrickFloor(): paint("f4_brick_floor", 24, crooked(tjoint(courses(24, [3.1, 2.7, 3.2, 2.8, 3.0, 3.2, 2.9, 3.1], (3.8, 7.4), 71), 24), 24, .20, 8), (146, 118, 108), joint=.12, bevel=.22, round_=.26, wob=.12, depth=.28, var=.13, hue=.035, lift=.20, crack=.8, dirt=.40, dirtc=(64, 48, 44), jointc=(54, 42, 40), up=.18, wear=.38, tilt=.10, soft=.25, seed=72)
def T_Arena(): paint("f4_arena", 24, ashlar(24, 1.7143, [(2, 2, 3), (3, 2, 6), (4, 2, 3), (2, 1, .7), (3, 1, .7)], 83), (178, 164, 146), joint=.09, bevel=.22, round_=.22, wob=.10, depth=.28, var=.08, hue=.02, lift=.14, crack=.6, moss=0, dirt=.32, dirtc=(108, 92, 74), jointc=(66, 56, 47), wear=.38, tilt=.09, soft=.35, seed=82)


def T_Sand():  # 투기장 모래: 바람결과 발자국에 뭉개진 자리
    t = 32.0; X, Y = np.meshgrid((np.arange(N) + .5) / N * math.tau, (np.arange(N) + .5) / N * math.tau); a = periodic(90, 14, t, 2); b = periodic(91, 7, t, 2); c = periodic(92, 2.2, t, 2); g = periodic(93, .30, t, 1)
    ph = X * 1 + Y * 7 + 1.7 * a + .55 * b; w = np.clip(.45 + .45 * b, 0, 1); rip = 1 - np.abs(np.sin(ph / 2 + .15 * c)) ** .8; H = .10 * a + .07 * b + .16 * rip * w + .012 * c + .004 * g; H = cv2.GaussianBlur(np.pad(H.astype(F), 24, mode="wrap"), (0, 0), 5)[24:-24, 24:-24] + .004 * g.astype(F); px = N / t
    gx, gy = (np.roll(H, -1, 1) - np.roll(H, 1, 1)) * px / 2, (np.roll(H, -1, 0) - np.roll(H, 1, 0)) * px / 2; k = 1 + .030 * a + .012 * c + .030 * g + .13 * np.tanh(gy * 2.0) + .05 * np.tanh(gx * 1.6); col = np.array((206, 182, 146), F) / 255 * k[:, :, None] * (1 + F([.010, 0, -.02]) * b[:, :, None]); pb = periodic(94, .7, t, 1); s = np.clip((pb - 3.3) * 3, 0, 1); col = mx(col.reshape(-1, 3), col.reshape(-1, 3) * .62, s.ravel() * .7).reshape(N, N, 3)
    img = cv2.resize(np.clip(col, 0, 1).astype(F), (1024, 1024), interpolation=cv2.INTER_AREA); H2 = cv2.resize(H, (1024, 1024), interpolation=cv2.INTER_AREA); p2 = 32; gx, gy = (np.roll(H2, -1, 1) - np.roll(H2, 1, 1)) * p2 / 2, (np.roll(H2, -1, 0) - np.roll(H2, 1, 0)) * p2 / 2; gx, gy = gx * .6, gy * .6; nz = 1 / np.sqrt(gx * gx + gy * gy + 1); nm = np.stack([-gx * nz, gy * nz, nz], 2) * .5 + .5  # 12-25 밤: 시안처럼 부드러운 모래(물결 골이 소가죽 무늬로 보였음)
    cv2.imwrite(f"{OUT}/f4_sand.png", (img[:, :, ::-1] * 255 + .5).astype(np.uint8)); cv2.imwrite(f"{OUT}/f4_sand_n.png", (nm[:, :, ::-1] * 255 + .5).astype(np.uint8)); print("f4_sand 밝기 %.0f" % (img.mean() * 255))


def T_Tally():  # 갇힌 방(운명): 넓고 매끈한 돌벽에 날짜를 빗금으로 새김
    t = 24.0; paint("f4_tally", 24, ashlar(24, 4, [(3, 2, 5), (2, 2, 2), (3, 3, 3), (2, 3, 1)], 95), (160, 159, 166), joint=.06, bevel=.16, round_=.14, wob=.06, depth=.12, var=.05, hue=.01, lift=.06, crack=.9, moss=.06, dirt=.34, dirtc=(84, 84, 92), jointc=(72, 71, 78), wear=.2, tilt=.03, sgain=.7, soft=.55, chip=.12, seed=96)
    R = random.Random(4); S = 4; M = np.zeros((1024 * S // 2 * 1, 1024 * S // 2 * 1), np.uint8); k = M.shape[0] / t  # 빗금 깊이 그림(두 배 크기)
    def ln(x0, y0, x1, y1, w):
        for ox in (-t, 0, t):
            for oy in (-t, 0, t):
                n = 5; q = [(x0 + (x1 - x0) * i / n + R.uniform(-.018, .018) * (0 < i < n) + ox, y0 + (y1 - y0) * i / n + oy) for i in range(n + 1)]
                for i, (a, b) in enumerate(zip(q, q[1:])): cv2.line(M, (int(a[0] * k * 16), int(a[1] * k * 16)), (int(b[0] * k * 16), int(b[1] * k * 16)), 255, max(1, int(w * k * (1 - .55 * abs(i / 2 - 1)))), cv2.LINE_AA, 4)
    y = .9
    while y < t - 1.0:
        x = R.uniform(0, 1.2)
        while x < t - 1.6:
            if R.random() < .17: x += R.uniform(1.6, 3.4); continue  # 빈 데
            m = 5 if R.random() < .9 else R.randint(2, 4); h = R.uniform(1.15, 1.45); sk = R.uniform(.05, .30); st = R.uniform(.26, .32); x0 = x
            for i in range(min(4, m)): yy = y + R.uniform(-.10, .10); ln(x0 + i * st + sk * h * .5, yy, x0 + i * st - sk * h * .5 + R.uniform(-.05, .05), yy + h, .085)
            if m == 5: a, b = (x0 - .32, y + h * R.uniform(.62, .9)), (x0 + 3 * st + .40, y + h * R.uniform(.08, .36)); (ln(*a, *b, .085) if R.random() < .8 else ln(a[0], b[1], b[0], a[1], .085))
            x += 3 * st + R.uniform(.95, 1.35)
        y += R.uniform(1.95, 2.15)
    g = cv2.resize(M, (1024, 1024), interpolation=cv2.INTER_AREA).astype(F) / 255; im = cv2.imread(f"{OUT}/f4_tally.png").astype(F); nm = cv2.imread(f"{OUT}/f4_tally_n.png").astype(F)[:, :, ::-1] / 255 * 2 - 1; H = -.055 * cv2.GaussianBlur(np.pad(g, 6, mode="wrap"), (0, 0), .8)[6:-6, 6:-6]; p2 = 1024 / t; gx, gy = (np.roll(H, -1, 1) - np.roll(H, 1, 1)) * p2 / 2, (np.roll(H, -1, 0) - np.roll(H, 1, 0)) * p2 / 2; lit = np.roll(g, (2, 1), (0, 1)) * (1 - g); im = np.clip(im * (1 - .62 * g[:, :, None]) * (1 + .16 * lit[:, :, None]), 0, 255); x_, y_ = nm[:, :, 0] / nm[:, :, 2] - gx, nm[:, :, 1] / nm[:, :, 2] + gy; z = 1 / np.sqrt(x_ * x_ + y_ * y_ + 1); nm = np.stack([x_ * z, y_ * z, z], 2) * .5 + .5; cv2.imwrite(f"{OUT}/f4_tally.png", im.astype(np.uint8)); cv2.imwrite(f"{OUT}/f4_tally_n.png", (nm[:, :, ::-1] * 255 + .5).astype(np.uint8))


ALL = {k[2:]: v for k, v in list(globals().items()) if k.startswith("T_")}
for k, f in ALL.items():
    if not ONLY or k in ONLY: f()
fs = [f for f in ("f4_wall", "f4_floor", "f4_pale", "f4_pale_floor", "f4_maze", "f4_maze_floor", "f4_brick", "f4_brick_floor", "f4_arena", "f4_sand", "f4_tally") if os.path.exists(f"{OUT}/{f}.png")]; cell = 560; rows = []
for f in fs: im = cv2.resize(np.tile(cv2.imread(f"{OUT}/{f}.png"), (2, 2, 1)), (cell, cell), interpolation=cv2.INTER_AREA); cv2.putText(im, f, (8, 24), 0, .7, (255, 255, 255), 2); rows.append(im)
while len(rows) % 4: rows.append(np.zeros((cell, cell, 3), np.uint8))
cv2.imwrite(OUT + "/board.jpg", np.vstack([np.hstack(rows[i:i + 4]) for i in range(0, len(rows), 4)]), [1, 90])
