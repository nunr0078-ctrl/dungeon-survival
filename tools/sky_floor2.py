# 2층 네 구역과 3층 하늘(스카이박스) 그리기: 안개 색으로 시작하는 지평선 + 멀리 희미한 실루엣 + 구역마다 다른 천장(별가루 · 먹구름 · 잿빛 안개 · 사막 밤)
#   python3 tools/sky_floor2.py <출력 폴더> [N,E,S,W,WS,L3,G3]     → sky_<구역>_<Ft|Bk|Lf|Rt|Up|Dn>.png + 미리보기 sky_<구역>.jpg
#   E(짐승의 소굴)는 한 장에 두 하늘: 서쪽(들어온 쪽) 흙빛 · 동쪽(깊은 쪽) 검푸름 → 걸어가다 하늘이 뚝 바뀌지 않는다 · WS = 바위사막 모래폭풍(지평선부터 천장까지 모래)
#   L3 = 3층 전체(12-25): 별 뜬 밤, 검은 산줄기, 서쪽 지평선에만 노을(황혼의 비탈길). 지평선 가까이는 client/Floor3Fx 가 구역 안개 색으로 덮음 · G3 = 마녀의 오두막 꽃밭의 따뜻한 낮
# 로블록스 방향(12-25 시험판으로 확인): Bk=+Z(왼쪽이 +X) · Ft=-Z(왼쪽이 -X) · Lf=+X(왼쪽이 -Z) · Rt=-X(왼쪽이 +Z) · Up: 왼쪽이 +Z, 위가 +X
# 밤 시각(ClockTime 0)이면 스카이박스가 새까맣게 꺼진다 → 이 하늘을 쓰는 구역은 ClockTime 14 + Brightness 를 낮춰 밤처럼(Config/Floor2.LIGHTING)
import sys, os, math, random
import numpy as np, cv2, cairocffi as cairo

OUT = sys.argv[1]; WHICH = sys.argv[2].split(",") if len(sys.argv) > 2 else ["N", "E", "S", "W", "WS"]; os.makedirs(OUT, exist_ok=True)
SW, SH, E0, E1 = 8192, 1024, -4.0, 40.0  # 실루엣 띠: 방위 0~360 × 높이 -4~40도


def dirs(face, n):
    t = (np.arange(n, dtype=np.float32) + .5) / n * 2 - 1; u, v = np.meshgrid(t, t); o = np.ones_like(u)
    x, y, z = {"Bk": (-u, -v, o), "Ft": (u, -v, -o), "Lf": (o, -v, u), "Rt": (-o, -v, -u), "Up": (-v, o, -u), "Dn": (v, -o, -u)}[face]
    l = np.sqrt(x * x + y * y + z * z); return x / l, y / l, z / l


_G = np.random.RandomState(5).rand(64, 64, 64).astype(np.float32)
def vnoise(x, y, z):
    xi, yi, zi = np.floor(x).astype(np.int32), np.floor(y).astype(np.int32), np.floor(z).astype(np.int32); fx, fy, fz = x - xi, y - yi, z - zi; fx, fy, fz = [f * f * (3 - 2 * f) for f in (fx, fy, fz)]; r = 0
    for a in (0, 1):
        for b in (0, 1):
            for c in (0, 1): r = r + _G[(xi + a) & 63, (yi + b) & 63, (zi + c) & 63] * (fx if a else 1 - fx) * (fy if b else 1 - fy) * (fz if c else 1 - fz)
    return r
def fbm(x, y, z, o=5): r, a, s = 0, .5, 0; return sum((vnoise(x * 2 ** i, y * 2 ** i, z * 2 ** i) * .5 ** (i + 1) for i in range(o)), 0) / (1 - .5 ** o)
def smooth(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)


# ── 실루엣 띠(여러 겹). 겹마다 덮인 정도(0~1) 그림 한 장
def layer(draw, seed):
    s = cairo.ImageSurface(cairo.FORMAT_A8, SW, SH); c = cairo.Context(s); c.set_source_rgba(1, 1, 1, 1); R = random.Random(seed)
    Y = lambda e: (E1 - e) / (E1 - E0) * SH; X = lambda a: a / 360 * SW
    draw(c, R, X, Y); s.flush(); return np.frombuffer(s.get_data(), np.uint8).reshape(SH, s.get_stride())[:, :SW].astype(np.float32) / 255
def rep(f):  # 이음매: 좌우로 한 번씩 더 그림
    def g(c, R, X, Y):
        st = R.getstate()
        for k in (-360, 0, 360): R.setstate(st); f(c, R, lambda a: X(a + k), Y)
    return g
def poly(c, pts): c.move_to(*pts[0]); [c.line_to(*p) for p in pts[1:]]; c.close_path(); c.fill()


def trees(n, h0, h1, w):  # 우산처럼 퍼진 고목 줄
    def f(c, R, X, Y):
        poly(c, [(X(0), Y(-5))] + [(X(a), Y(1.2 + 1.0 * math.sin(math.radians(a * 7)) + .6 * math.sin(math.radians(a * 17)))) for a in range(0, 361, 2)] + [(X(360), Y(-5))])
        for i in range(n):
            a = 360 * (i + R.uniform(-.3, .3)) / n; h = R.uniform(h0, h1); ww = w * R.uniform(.7, 1.3); c.set_line_cap(cairo.LINE_CAP_ROUND)
            for k in range(R.randint(2, 4)):
                e = a + R.uniform(-.5, .5) * ww; c.set_line_width(abs(X(.55 * ww / 6) - X(0)) * R.uniform(.7, 1.2)); c.move_to(X(a + R.uniform(-.3, .3)), Y(-2)); c.curve_to(X(a + R.uniform(-.6, .6)), Y(h * .35), X(lerp(a, e, .4)), Y(h * .55), X(e), Y(h * .86)); c.stroke()
            for k in range(9):
                t = R.uniform(-1, 1); cx, cy = X(a + t * ww * .62), Y(h * (1 - .13 * t * t) + R.uniform(-.7, .5)); rx, ry = abs(X(ww * R.uniform(.22, .42)) - X(0)), abs(Y(h * .11 * R.uniform(.7, 1.3)) - Y(0)); m = 26; poly(c, [(cx + math.cos(q * math.tau / m) * rx * (1 + .10 * math.sin(q * 5 + k)), cy + math.sin(q * math.tau / m) * ry * (1 + .22 * math.sin(q * 7 + k * 2))) for q in range(m)])
    return rep(f)
def lerp(a, b, t): return a + (b - a) * t
def ruins(n, h0, h1):  # 부서진 벽·탑·아치
    def f(c, R, X, Y):
        poly(c, [(X(0), Y(-5))] + [(X(a), Y(1.4 + .8 * math.sin(math.radians(a * 5)) + .5 * math.sin(math.radians(a * 13)))) for a in range(0, 361, 2)] + [(X(360), Y(-5))])
        for i in range(n):
            a = 360 * (i + R.uniform(-.35, .35)) / n; h = R.uniform(h0, h1); k = R.random()
            if k < .42:  # 벽
                w = R.uniform(4, 9); m = 9; top = [(X(a + w * j / m), Y(h * (1 - .75 * (j / m) ** 1.6) * R.uniform(.86, 1.08))) for j in range(m + 1)]; pts = [(X(a), Y(-3))]
                for p, q in zip(top, top[1:]): pts += [p, (q[0], p[1])]
                poly(c, pts + [(X(a + w), Y(-3))])
            elif k < .72:  # 탑
                w = R.uniform(1.8, 3.4); H = h * R.uniform(1.1, 1.7); poly(c, [(X(a - w * .55), Y(-3)), (X(a - w * .5), Y(H * .8)), (X(a - w * .2), Y(H * R.uniform(.85, .95))), (X(a - w * .1), Y(H)), (X(a + w * .15), Y(H * .97)), (X(a + w * .25), Y(H * R.uniform(.7, .84))), (X(a + w * .5), Y(H * .74)), (X(a + w * .55), Y(-3))])
            else:  # 아치
                w = R.uniform(3.5, 6); H = h * 1.05; c.set_line_width(abs(X(.75) - X(0))); c.move_to(X(a - w / 2), Y(-3)); c.line_to(X(a - w / 2), Y(H * .55)); c.curve_to(X(a - w / 2), Y(H * 1.05), X(a + w / 2), Y(H * 1.05), X(a + w / 2), Y(H * .55)); c.line_to(X(a + w / 2), Y(-3 if R.random() < .7 else H * .3)); c.stroke()
    return rep(f)
def rocks(n, h0, h1, mesa=.3):  # 선바위·바위산
    def f(c, R, X, Y):
        poly(c, [(X(0), Y(-5))] + [(X(a), Y(1.6 + 1.1 * math.sin(math.radians(a * 4)) + .5 * math.sin(math.radians(a * 11)))) for a in range(0, 361, 2)] + [(X(360), Y(-5))])
        for i in range(n):
            a = 360 * (i + R.uniform(-.35, .35)) / n; h = R.uniform(h0, h1)
            if R.random() < mesa: w = R.uniform(9, 18); m = 14; poly(c, [(X(a - w * .62), Y(-3))] + [(X(a + w * (j / m - .5)), Y(h * .72 * min(1, 2.6 * min(j / m, 1 - j / m) + .3) * R.uniform(.9, 1.06))) for j in range(m + 1)] + [(X(a + w * .62), Y(-3))])
            else: w = R.uniform(2.2, 4.6); t = R.uniform(-.25, .25) * w; poly(c, [(X(a - w * .62), Y(-3)), (X(a - w * .5), Y(h * .35)), (X(a - w * .36 + t * .5), Y(h * .8)), (X(a - w * .12 + t), Y(h)), (X(a + w * .16 + t), Y(h * .95)), (X(a + w * .36 + t * .5), Y(h * .62)), (X(a + w * .52), Y(h * .22)), (X(a + w * .66), Y(-3))])
    return rep(f)


def grove(n, h0, h1):  # 둥근 나무 머리가 겹친 숲
    def f(c, R, X, Y):
        for i in range(n):
            a = 360 * (i + R.uniform(-.4, .4)) / n; h = R.uniform(h0, h1)
            for k in range(7): t = R.uniform(-1, 1); r = h * R.uniform(.20, .34); cx, cy = a + t * h * .42, h * (1 - .30 * t * t) - r + R.uniform(-.1, .05) * h; m = 22; poly(c, [(X(cx + math.cos(q * math.tau / m) * r * 1.15 * (1 + .07 * math.sin(q * 5 + k * 2))), Y(cy + math.sin(q * math.tau / m) * r * (1 + .09 * math.sin(q * 4 + k)))) for q in range(m)])
            poly(c, [(X(a - h * .6), Y(-5)), (X(a - h * .55), Y(h * .5)), (X(a + h * .55), Y(h * .5)), (X(a + h * .6), Y(-5))])
    return rep(f)
def peaks(n, h0, h1, rough=.55, seed=1):  # 뾰족한 산줄기: 큰 봉우리 사이를 잘게 꺾음
    def f(c, R, X, Y):
        T = [(360 * (i + R.uniform(-.3, .3)) / n, R.uniform(h0, h1)) for i in range(n)]; T.append((T[0][0] + 360, T[0][1])); P = [T[0]]
        for a, b in zip(T, T[1:]): P += [(a[0] + (b[0] - a[0]) * R.uniform(.36, .64), R.uniform(h0 * .15, h0 * .8)), b]  # 골짜기는 두 봉우리 사이(예전에는 자리가 겹쳐 깎아지른 벽이 섰음)
        for k in range(5):
            Q = [P[0]]
            for a, b in zip(P, P[1:]): d = b[0] - a[0]; Q += [((a[0] + b[0]) / 2 + R.uniform(-.12, .12) * d, max(.2, (a[1] + b[1]) / 2 + R.uniform(-.5, .5) * d * rough)), b]
            P = Q
        poly(c, [(X(P[0][0]), Y(-5))] + [(X(a), Y(h)) for a, h in P] + [(X(P[-1][0]), Y(-5))])
    return rep(f)


def stars(img, face, n, seed, size, col, bright, emin=14, clump=None, fine=False):  # fine = 하늘에서 둥근 작은 점(면 귀퉁이에서도 안 늘어남) + 밝은 별에만 옅은 빛무리
    H = img.shape[0]; R = np.random.RandomState(seed); d = R.normal(size=(n, 3)).astype(np.float32); d /= np.linalg.norm(d, axis=1, keepdims=True); d[:, 1] = np.abs(d[:, 1]); e = np.degrees(np.arcsin(d[:, 1])); keep = (e > emin) & (R.rand(n) < smooth(emin, emin + 26, e) * .85 + .15)
    if clump: q = fbm(d[:, 0] * 2.1 + 7, d[:, 1] * 2.1, d[:, 2] * 2.1 + 3, 3); keep &= R.rand(n) < smooth(*clump, q) * .84 + .16
    d = d[keep]; b = R.rand(len(d)) ** 5; sz = size * (.55 + 1.5 * b); br = bright * (.28 + .9 * b); tw = R.rand(len(d))
    ax = {"Bk": (0, -1, 2, 1), "Ft": (0, 1, 2, -1), "Lf": (2, 1, 0, 1), "Rt": (2, -1, 0, -1)}.get(face)
    if face == "Up": w = d[:, 1]; u, v = -d[:, 2] / w, -d[:, 0] / w
    elif face == "Dn": return
    else: w = d[:, ax[2]] * ax[3]; ok = w > 1e-3; d, w, sz, br, tw = d[ok], w[ok], sz[ok], br[ok], tw[ok]; u, v = d[:, ax[0]] * ax[1] / w, -d[:, 1] / w
    ok = (np.abs(u) < 1.02) & (np.abs(v) < 1.02)
    if fine:
        for uu, vv, b_, a, t in zip(u[ok].astype(float), v[ok].astype(float), ((sz[ok] / size - .55) / 1.5).astype(float), br[ok], tw[ok]):
            s = size * (.55 + .62 * b_); g = 1 + uu * uu + vv * vv; a = min(a, .86); x, y = (uu + 1) / 2 * H - .5, (vv + 1) / 2 * H - .5; halo = b_ > .5; r = int((s * 9 if halo else s * 3.2) * g + 2); x0, x1, y0, y1 = max(0, int(x) - r), min(H, int(x) + r + 2), max(0, int(y) - r), min(H, int(y) + r + 2)
            if x1 <= x0 or y1 <= y0: continue
            U, V = np.meshgrid((np.arange(x0, x1) + .5) / H * 2 - 1, (np.arange(y0, y1) + .5) / H * 2 - 1); q = 2 * (1 - (U * uu + V * vv + 1) / np.sqrt((1 + U * U + V * V) * g)) / (s * 2 / H) ** 2; k = np.exp(-q / 2)
            if halo: k = k + .07 * (b_ - .5) * 2 * np.exp(-q / 18)
            img[y0:y1, x0:x1] += (k[..., None] * a * (np.array(col) * (1 - .35 * t) + 255 * .35 * t)).astype(np.float32)
        return
    for uu, vv, s, a, t in zip(u[ok], v[ok], sz[ok], br[ok], tw[ok]):
        x, y = (uu + 1) / 2 * H - .5, (vv + 1) / 2 * H - .5; r = int(s * 3 + 2); x0, x1, y0, y1 = max(0, int(x) - r), min(H, int(x) + r + 2), max(0, int(y) - r), min(H, int(y) + r + 2)
        if x1 <= x0 or y1 <= y0: continue
        gx, gy = np.exp(-((np.arange(x0, x1) - x) ** 2) / (2 * s * s)), np.exp(-((np.arange(y0, y1) - y) ** 2) / (2 * s * s)); img[y0:y1, x0:x1] += (gy[:, None] * gx[None, :])[..., None] * a * (np.array(col, np.float32) * (1 - .35 * t) + np.array((255, 255, 255), np.float32) * .35 * t)


C = lambda *c: np.array(c, np.float32)
def grad(e, stops):  # 높이(도)마다 색
    r = np.zeros(e.shape + (3,), np.float32); k = [s[0] for s in stops]
    for i in range(3): r[..., i] = np.interp(e, k, [s[1][i] for s in stops])
    return r
# 구역: 크기 · 안개 색 · 높이별 바탕색 · 실루엣 겹(뒤 → 앞, 색)
Z = {
    "N": dict(n=1024, fog=(20, 42, 46), stops=((-90, (20, 42, 46)), (0, (20, 42, 46)), (5, (34, 76, 78)), (16, (30, 72, 76)), (34, (17, 46, 54)), (60, (10, 27, 38)), (90, (8, 21, 32))), sil=((trees(30, 13, 19, 9), (28, 62, 64)), (trees(22, 9, 15, 11), (24, 52, 55)), (trees(16, 6, 10, 13), (21, 45, 48)))),
    "E": dict(n=768, fog=(56, 38, 30), stops=((-90, (56, 38, 30)), (0, (56, 38, 30)), (12, (62, 44, 37)), (30, (42, 33, 34)), (60, (24, 21, 27)), (90, (18, 16, 23))), sil=((rocks(16, 10, 17, .7), (58, 40, 32)),), cloud=((92, 64, 50), .44, .80, .9)),
    "E2": dict(n=768, fog=(32, 38, 49), stops=((-90, (32, 38, 49)), (0, (32, 38, 49)), (12, (50, 60, 78)), (30, (34, 42, 57)), (60, (18, 23, 33)), (90, (13, 17, 26))), sil=((rocks(16, 10, 17, .7), (36, 43, 56)),), cloud=((72, 86, 112), .42, .80, .9)),
    "S": dict(n=768, fog=(46, 50, 55), stops=((-90, (46, 50, 55)), (0, (46, 50, 55)), (6, (82, 88, 95)), (18, (72, 78, 85)), (38, (40, 44, 50)), (70, (17, 19, 23)), (90, (13, 15, 18))), sil=((ruins(34, 7, 13), (68, 73, 80)), (ruins(26, 5, 10), (57, 62, 68)), (ruins(20, 3, 6.5), (49, 53, 58))), cloud=((84, 90, 98), .46, .82, .55)),
    "WS": dict(n=512, fog=(84, 62, 42), stops=((-90, (84, 62, 42)), (0, (84, 62, 42)), (14, (92, 69, 47)), (42, (76, 56, 39)), (90, (56, 42, 30))), sil=(), cloud=((132, 100, 68), .30, .74, .8)),
    "L3": dict(n=1024, fog=(24, 29, 46), stops=((-90, (24, 29, 46)), (0, (24, 29, 46)), (5, (38, 44, 74)), (14, (33, 38, 72)), (30, (21, 25, 53)), (58, (11, 14, 34)), (90, (8, 10, 26))), sil=((peaks(26, 6.5, 13.5), (25, 28, 48)), (peaks(19, 3.5, 9.5), (13, 14, 25))), cloud=((52, 50, 92), .47, .84, .42)),
    "G3": dict(n=768, fog=(186, 196, 160), stops=((-90, (186, 196, 160)), (0, (186, 196, 160)), (8, (206, 212, 184)), (24, (170, 200, 210)), (55, (112, 164, 204)), (90, (84, 140, 192))), sil=((grove(46, 11, 19), (132, 152, 108)), (grove(40, 8, 14), (100, 124, 78)), (grove(36, 5, 9.5), (76, 98, 58))), cloud=((250, 244, 226), .50, .74, .75)),
    "W": dict(n=1024, fog=(50, 34, 26), stops=((-90, (50, 34, 26)), (0, (50, 34, 26)), (4, (92, 60, 38)), (11, (64, 47, 42)), (24, (32, 31, 46)), (45, (17, 20, 40)), (90, (10, 13, 29))), sil=((rocks(26, 8, 15, .35), (62, 42, 31)), (rocks(18, 5, 10, .4), (49, 33, 25)))),
}


def bands_of(key): return [(layer(f, 31 + i * 7 + ord(key[0])), C(*c)) for i, (f, c) in enumerate(Z[key]["sil"])]
def paint(key, face, bands):  # 하늘 한 면(실수 그림)
    z = Z[key]; m = z["n"]; x, y, zz = dirs(face, m); e = np.degrees(np.arcsin(np.clip(y, -1, 1))); az = (np.degrees(np.arctan2(x, -zz)) % 360).astype(np.float32); img = grad(e, z["stops"])
    if key == "N":  # 별가루 띠: 천장을 가로지르는 은하수 같은 빛
        q = fbm(x * 2.1 + 7, y * 2.1, zz * 2.1 + 3, 5); g = smooth(.44, .74, q) * smooth(16, 46, e); img += g[..., None] * C(26, 74, 76); img += (smooth(.52, .8, fbm(x * 5 + 1, y * 5, zz * 5, 5)) * smooth(20, 50, e))[..., None] * C(10, 34, 36)
    if key == "L3":  # 서쪽(-X)에만 지는 빛, 하늘 한가운데는 성운 같은 옅은 빛
        d = np.abs((az - 270 + 180) % 360 - 180); img += (np.exp(-(d / 27) ** 2) * np.exp(-np.maximum(e - 5.5, 0) / 3.6))[..., None] * C(214, 136, 84) + (np.exp(-(d / 50) ** 2) * np.exp(-((e - 13) / 11) ** 2))[..., None] * C(46, 26, 30)  # 비탈 등성이가 아래 5도쯤을 가리므로 그 위에서 빛나게
        q = fbm(x * 1.9 + 4, y * 1.9, zz * 1.9 + 9, 5); img += (smooth(.46, .76, q) * smooth(18, 50, e))[..., None] * C(9, 22, 37)
    if "cloud" in z:
        col, a, b, k = z["cloud"]; s = 1 / (np.maximum(y, .02) + .22); q = fbm(x * s * 1.5 + 11, zz * s * 1.5 + 5, y * 1.2 + 2, 6); q2 = fbm(x * s * 1.5 + 11.25, zz * s * 1.5 + 5.2, y * 1.2 + 2, 6); m_ = smooth(a, b, q) * smooth(3, 22, e) * k; lit = np.clip((q - q2) * 5 + .45, 0, 1); img = img * (1 - m_[..., None] * .75) + m_[..., None] * (C(*col) * lit[..., None] + np.array(z["stops"][-1][1], np.float32) * (1 - lit[..., None])) * .95
    if key == "W": img += (smooth(.48, .8, fbm(x * 1.8 + 2, y * 1.8, zz * 1.8 + 8, 5)) * smooth(18, 50, e))[..., None] * C(12, 13, 26)
    if key == "N": stars(img, face, 15000, 3, .78, (120, 236, 228), 1.0, 14, (.40, .66)); stars(img, face, 160, 9, 1.7, (150, 255, 244), 1.05, 20)
    if key == "L3": stars(img, face, 9000, 5, .74, (170, 214, 255), 1.05, 13, (.38, .66), True); stars(img, face, 130, 12, .78, (190, 228, 255), 1.1, 20, None, True)  # 눈 내리는 밤에 큰 별이 뭉툭한 눈송이로 보여 잘게(12-25)
    if key == "W": stars(img, face, 5200, 4, .7, (214, 206, 236), .75, 18, (.40, .72)); stars(img, face, 60, 8, 1.4, (255, 226, 190), .85, 24)
    if key == "E": stars(img, face, 900, 6, .7, (236, 206, 170), .5, 30, (.5, .7))
    for a, col in bands:
        e_ = e / (1 - .52 * np.exp(-(((az - 270 + 180) % 360 - 180) / 34) ** 2)) if key == "L3" else e  # 노을 지는 쪽은 산을 낮게
        mx, my = az / 360 * SW - .5, (E1 - e_) / (E1 - E0) * SH - .5; c = cv2.GaussianBlur(cv2.remap(a, mx.astype(np.float32), my.astype(np.float32), cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE), (0, 0), .9)
        c = np.where(e < E1 - .5, c, 0)[..., None]; base = C(*z["fog"]); t = smooth(-1, 7, e)[..., None]; img = img * (1 - c) + c * (base * (1 - t) + col * t)
    low = smooth(1.6, -.6, e)[..., None]; return img * (1 - low) + C(*z["fog"]) * low, x


for key in WHICH:
    bands = bands_of(key); two = bands_of("E2") if key == "E" else None; prev = {}
    for face in ("Ft", "Bk", "Lf", "Rt", "Up", "Dn"):
        if face == "Dn": img = np.ones((64, 64, 3), np.float32) * C(*Z[key]["fog"])
        else:
            img, x = paint(key, face, bands)
            if two is not None: w = smooth(-.8, .8, x)[..., None]; img = img * (1 - w) + paint("E2", face, two)[0] * w  # 동쪽(+X)으로 갈수록 깊은 곳 하늘
        img += (np.random.RandomState(1).rand(img.shape[0], img.shape[1], 1).astype(np.float32) - .5) * 1.4  # 띠 지지 않게
        out = np.clip(img, 0, 255).astype(np.uint8); cv2.imwrite(os.path.join(OUT, f"sky_{key}_{face}.png"), out[..., ::-1]); prev[face] = cv2.resize(out, (384, 384), interpolation=cv2.INTER_AREA)
    row = np.concatenate([prev[k] for k in ("Rt", "Ft", "Lf", "Bk")], 1); up = np.zeros_like(row); up[:, 384:768] = cv2.rotate(prev["Up"], cv2.ROTATE_90_CLOCKWISE); cv2.imwrite(os.path.join(OUT, f"sky_{key}.jpg"), np.concatenate([up, row], 0)[..., ::-1], [cv2.IMWRITE_JPEG_QUALITY, 92]); print(key, "ok", flush=True)
