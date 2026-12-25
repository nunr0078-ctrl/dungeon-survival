# 4층 하늘 두 벌: G4 = 뒤집힌 정원(발밑까지 환한 구름바다) · T4 = 탑 꼭대기(별 뜬 밤, 천장 구멍으로 보임)
#   python3 tools/sky_floor4.py <출력 폴더> [G4,T4]     → sky_<이름>_<Ft|Bk|Lf|Rt|Up|Dn>.png + sky_<이름>.jpg(미리보기)
# 면 방향은 tools/sky_floor2.py 와 같음(12-25 시험판으로 확인)
import sys, os, math
import numpy as np, cv2
OUT = sys.argv[1]; WHICH = sys.argv[2].split(",") if len(sys.argv) > 2 else ["G4", "T4"]; os.makedirs(OUT, exist_ok=True); F = np.float32; N = int(os.environ.get("N", 1024))


def dirs(face, n):
    t = (np.arange(n, dtype=F) + .5) / n * 2 - 1; u, v = np.meshgrid(t, t); o = np.ones_like(u)
    x, y, z = {"Bk": (-u, -v, o), "Ft": (u, -v, -o), "Lf": (o, -v, u), "Rt": (-o, -v, -u), "Up": (-v, o, -u), "Dn": (v, -o, -u)}[face]
    l = np.sqrt(x * x + y * y + z * z); return x / l, y / l, z / l


_G = np.random.RandomState(9).rand(64, 64, 64).astype(F)
def vn(x, y, z):
    xi, yi, zi = (np.floor(a).astype(np.int32) for a in (x, y, z)); fx, fy, fz = [f * f * (3 - 2 * f) for f in (x - xi, y - yi, z - zi)]; r = 0
    for a in (0, 1):
        for b in (0, 1):
            for c in (0, 1): r = r + _G[(xi + a) & 63, (yi + b) & 63, (zi + c) & 63] * (fx if a else 1 - fx) * (fy if b else 1 - fy) * (fz if c else 1 - fz)
    return r
def fbm(x, y, z, o=5): return sum((vn(x * 2.03 ** i + i * 7, y * 2.03 ** i + i * 3, z * 2.03 ** i) * .5 ** (i + 1) for i in range(o)), 0) / (1 - .5 ** o)
def puff(x, y, z, o=5): return sum(((1 - np.abs(vn(x * 2.05 ** i + i * 5, y * 2.05 ** i, z * 2.05 ** i + i * 9) * 2 - 1)) * .52 ** i for i in range(o)), 0) / sum(.52 ** i for i in range(o))  # 뭉게뭉게(볼록한 결)
_C = np.random.RandomState(3).rand(32, 32, 32, 3).astype(F)
def _cell(x, y, z):  # 둥근 덩이가 다닥다닥(가운데 1 → 둘레 0)
    xi, yi, zi = (np.floor(a).astype(np.int32) for a in (x, y, z)); best = np.full(x.shape, 9, F)
    for a in (-1, 0, 1):
        for b in (-1, 0, 1):
            for c in (-1, 0, 1): q = _C[(xi + a) & 31, (yi + b) & 31, (zi + c) & 31]; d = (xi + a + q[..., 0] - x) ** 2 + (yi + b + q[..., 1] - y) ** 2 + (zi + c + q[..., 2] - z) ** 2; best = np.minimum(best, d)
    return np.sqrt(np.clip(1 - best * 1.15, 0, 1))
def sm(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def mix(a, b, t): t = np.asarray(t, F)[..., None]; return np.asarray(a, F) * (1 - t) + np.asarray(b, F) * t


def G4(x, y, z):
    el = np.degrees(np.arcsin(np.clip(y, -1, 1))); az = np.arctan2(x, -z); sun = np.array([-.62, .18, -.76]); sun = sun / np.linalg.norm(sun); sd = np.clip(x * sun[0] + y * sun[1] + z * sun[2], 0, 1)
    c = mix((255, 247, 230), (196, 218, 244), sm(4, 34, el)); c = mix(c, (132, 172, 222), sm(30, 85, el)); c = mix(c, (236, 238, 246), sm(-2, -14, el)); c = mix(c, (176, 196, 232), sm(-18, -80, el)); c = mix(c, (255, 236, 196), sd ** 6 * .75 * sm(-24, 4, el) * sm(50, 16, el))
    # 층층이 겹친 뭉게구름: 먼 것(지평선에 납작) → 가까운 것(발밑에 크게). 둥근 덩이 여러 크기를 부풀려 겹침
    for k, (sc, sq, a0, a1, th, op) in enumerate(((7.0, 2.3, -8, 13, .50, .80), (4.2, 1.9, -26, 6, .47, .95), (2.6, 1.45, -90, -8, .50, .97))):
        def den(ex=0, ey=0, ez=0):
            X, Y, Z = (x + ex) * sc + k * 11, (y + ey) * sc * sq + k * 5, (z + ez) * sc; w = fbm(X * .5 + 3, Y * .5, Z * .5, 2) - .5; X, Z = X + w * .8, Z - w * .8; h = 0; n = 0
            for i, am in enumerate((1.0, .55, .30, .16)): f = 2.0 ** i; h = h + am * _cell(X * f + i * 3.7, Y * f, Z * f + i * 1.9); n += am
            return .74 * h / n + .26 * fbm(X * .8, Y * .8, Z * .8, 3)
        d = den(); L = den(sun[0] * .045, .06, sun[2] * .045); band = sm(a0 - 12, a0 + 2, el) * sm(a1 + 7, a1 - 5, el); m = sm(th - .03, th + .05, d - .30 * (1 - band)) * sm(0, .25, band); li = sm(-.10, .13, d - L); li = .55 * li + .45 * sm(th - .05, th + .24, d); hi, lo = np.array((255, 252, 245), F), np.array(((218, 216, 232), (202, 206, 230), (184, 194, 226))[k], F); q = lo + (hi - lo) * li[..., None]; q = mix(q, (255, 232, 196), sd ** 3 * .5 * li); c = mix(c, q, m * op)
    return c


def T4(x, y, z):
    el = np.degrees(np.arcsin(np.clip(y, -1, 1))); c = mix((22, 30, 58), (9, 14, 34), sm(-5, 60, el)); q = np.abs(x * .52 + y * .30 + z * .80); b = np.exp(-(q / .22) ** 2) * (.35 + .9 * sm(.38, .68, fbm(x * 4 + 3, y * 4, z * 4, 5))); c = c + np.array((58, 70, 118), F) * b[..., None] * .75 + np.array((70, 48, 92), F) * (b * sm(.5, .75, fbm(x * 7, y * 7 + 5, z * 7, 4)))[..., None] * .6
    return c
def stars(img, face, seed=4):
    R = np.random.RandomState(seed); n = 5200; v = R.normal(size=(n, 3)); v /= np.linalg.norm(v, axis=1, keepdims=True); mg = R.random(n) ** 7; tint = R.random(n); x, y, z = v.T; A = {"Bk": (z, -x, -y), "Ft": (-z, x, -y), "Lf": (x, z, -y), "Rt": (-x, -z, -y), "Up": (y, -z, -x), "Dn": (-y, -z, x)}[face]; w, u, t = A; S = 4; big = np.zeros((N, N), F)
    out = np.zeros_like(img)
    for i in np.nonzero(w > .5)[0]:
        a, b = u[i] / w[i], t[i] / w[i]
        if abs(a) > 1.01 or abs(b) > 1.01: continue
        px, py = (a + 1) / 2 * N, (b + 1) / 2 * N; r = .55 + 2.0 * mg[i]; br = .28 + .95 * mg[i] ** .5; col = np.array((190, 208, 255) if tint[i] < .6 else (255, 240, 214) if tint[i] < .85 else (255, 214, 190), F); k = int(r * 4) + 2; x0, y0 = int(px) - k, int(py) - k; X, Y = np.meshgrid(np.arange(x0, x0 + 2 * k + 1), np.arange(y0, y0 + 2 * k + 1)); g = np.exp(-((X + .5 - px) ** 2 + (Y + .5 - py) ** 2) / (r * r)) * br + (.16 * mg[i] * np.exp(-((X + .5 - px) ** 2 + (Y + .5 - py) ** 2) / (r * r * 9))); ok = (X >= 0) & (X < N) & (Y >= 0) & (Y < N); out[Y[ok], X[ok]] += col * g[ok][:, None]
    return img + out


for name in WHICH:
    fs = {}
    for f in ("Ft", "Bk", "Lf", "Rt", "Up", "Dn"):
        im = globals()[name](*dirs(f, N)); im = stars(im, f) if name == "T4" else im; im = im + np.random.RandomState(1).normal(0, .7, im.shape); im = np.clip(im, 0, 255).astype(np.uint8); fs[f] = im; cv2.imwrite(f"{OUT}/sky_{name}_{f}.png", im[:, :, ::-1])
    s = 360; r = lambda f: cv2.resize(fs[f], (s, s), interpolation=cv2.INTER_AREA); z = np.zeros((s, s, 3), np.uint8); cv2.imwrite(f"{OUT}/sky_{name}.jpg", np.vstack([np.hstack([z, r("Up"), z, z]), np.hstack([r("Rt"), r("Ft"), r("Lf"), r("Bk")]), np.hstack([z, r("Dn"), z, z])])[:, :, ::-1], [1, 90]); print(name)
