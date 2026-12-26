# 5층 대마경 바닥에 바르는 「이어지는 그림」(MaterialVariant 용: 색 + 요철). 시안 assets/floor5 자리 1·4·5·8·9·12·13·22·23 의 바닥
#   python3 tools/floor5_tiles.py <출력 폴더> [이름,…]   → <이름>.png · <이름>_n.png(1024²) + board.jpg
# 갈라진 판바위 = 되풀이되는 점무늬(보로노이)로 나누고, 판마다 기울기 · 밝기를 달리 줌. 자리마다 Part.Color 로 살짝 물들임
import os, sys, math
import cv2, numpy as np
from scipy.spatial import cKDTree
OUT = sys.argv[1]; ONLY = sys.argv[2].split(",") if len(sys.argv) > 2 else None; os.makedirs(OUT, exist_ok=True); F = np.float32; N = 1536
ss = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1)).astype(F)
mx = lambda a, b, t: a + (b - a) * (t[..., None] if np.ndim(t) == 2 else t)
rgb = lambda *c: np.array(c, F) / 255


def per(seed, scale, tile, oct_=4, sx=1.0, sy=1.0):  # 이어지는 흐린 무늬. scale = 무늬 크기(스터드), sx · sy = 결 늘이기
    r = np.random.default_rng(seed); w = np.fft.rfft2(r.standard_normal((512, 512))); fy = np.fft.fftfreq(512)[:, None] * 512 * sy; fx = np.fft.rfftfreq(512)[None] * 512 * sx; f = np.sqrt(fx * fx + fy * fy); k = 0
    for o in range(oct_): c = tile / scale * 2 ** o; k = k + .55 ** o * np.exp(-((f - c) / (c * .45 + .5)) ** 2)
    n = np.fft.irfft2(w * k, s=(512, 512)); n = (n / n.std()).astype(F); q = 8; return cv2.resize(np.pad(n, q, mode="wrap"), None, fx=N / 512, fy=N / 512, interpolation=cv2.INTER_CUBIC)[q * N // 512:q * N // 512 + N, q * N // 512:q * N // 512 + N]


def cells(tile, size, seed, warp=.35, ws=1.6, jit=.85):  # 되풀이되는 판 나누기 → 번호, 틈까지 거리(스터드), 판 가운데에서 본 자리
    n = max(2, round(tile / size)); R = np.random.default_rng(seed); g = (np.stack(np.meshgrid(np.arange(n), np.arange(n)), -1).reshape(-1, 2) + .5 + (R.random((n * n, 2)) - .5) * jit) / n * tile; c = (np.arange(N) + .5) / N * tile; X, Y = np.meshgrid(c, c); X = X + warp * per(seed + 1, ws * 2.6, tile, 1) + .055 * per(seed + 7, .9, tile, 2); Y = Y + warp * per(seed + 2, ws * 2.6, tile, 1) + .055 * per(seed + 8, .9, tile, 2); q = np.stack([X, Y], -1).reshape(-1, 2) % tile; t = cKDTree(g, boxsize=tile); d, i = t.query(q, k=2)
    a, b = g[i[:, 0]], g[i[:, 1]]; wr = lambda v: (v + tile / 2) % tile - tile / 2; va, vb = wr(a - q), wr(b - q); e = vb - va; dist = ((va + vb) / 2 * e).sum(1) / (np.linalg.norm(e, axis=1) + 1e-6); return i[:, 0].reshape(N, N), dist.reshape(N, N).astype(F), (-va).reshape(N, N, 2).astype(F), len(g)


def kuwa(img, r):  # 잔점은 색면으로 뭉개고 가장자리는 살림(붓으로 칠한 느낌)
    k = r + 1; q = 3 * r + 2; img = np.pad(img, ((q, q), (q, q), (0, 0)), mode="wrap"); g = img @ np.array([.3, .59, .11], F); m = cv2.boxFilter(img, -1, (k, k)); m1 = cv2.boxFilter(g, -1, (k, k)); v = cv2.boxFilter(g * g, -1, (k, k)) - m1 * m1; d = r // 2 + r % 2; tot = 0; acc = 0
    for dx, dy in ((-d, -d), (d, -d), (-d, d), (d, d), (0, -d), (0, d), (-d, 0), (d, 0)): w = 1 / (1e-5 + np.maximum(np.roll(v, (dy, dx), (0, 1)), 0)) ** 3; tot = tot + w; acc = acc + np.roll(m, (dy, dx), (0, 1)) * w[..., None]
    return (acc / tot[..., None])[q:-q, q:-q].astype(F)


def finish(name, tile, c, H, nk=1.0, up=.16, em=None):  # em = 스스로 빛나는 데(0~1) → <이름>_e.png
    c = np.clip(c, 0, 1).astype(F); c = c * .3 + kuwa(c, 7) * .7; px = N / tile; bl = lambda a, s: (lambda k: cv2.GaussianBlur(np.pad(a, k, mode="wrap"), (0, 0), s)[k:-k, k:-k])(int(s * 3) + 2); H = bl(H.astype(F), .8); gy = (np.roll(H, -1, 0) - np.roll(H, 1, 0)) * px / 2; gx = (np.roll(H, -1, 1) - np.roll(H, 1, 1)) * px / 2; ao = np.clip(1 - 2.0 * np.clip(bl(H, px * .12) - H, 0, .5) - 1.1 * np.clip(bl(H, px * .5) - H, 0, .6), .28, 1); c = c * (1 + up * np.tanh((gy + gx * .6) * 1.3))[..., None] * (.30 + .70 * ao)[..., None]; img = cv2.resize(np.clip(c, 0, 1).astype(F), (1024, 1024), interpolation=cv2.INTER_AREA)
    H2 = cv2.resize(H, (1024, 1024), interpolation=cv2.INTER_AREA); p2 = 1024 / tile; gx = (np.roll(H2, -1, 1) - np.roll(H2, 1, 1)) * p2 / 2 * nk; gy = (np.roll(H2, -1, 0) - np.roll(H2, 1, 0)) * p2 / 2 * nk; nz = 1 / np.sqrt(gx * gx + gy * gy + 1); nm = np.stack([-gx * nz, gy * nz, nz], 2) * .5 + .5
    if em is not None: cv2.imwrite(f"{OUT}/{name}_e.png", (np.clip(cv2.resize(em.astype(F), (1024, 1024), interpolation=cv2.INTER_AREA), 0, 1) * 255 + .5).astype(np.uint8))
    cv2.imwrite(f"{OUT}/{name}.png", (img[:, :, ::-1] * 255 + .5).astype(np.uint8)); cv2.imwrite(f"{OUT}/{name}_n.png", (nm[:, :, ::-1] * 255 + .5).astype(np.uint8)); print(name, "밝기 %.0f" % (img.mean() * 255), flush=True)


def slabs(tile, size, seed, col, var=.12, tilt=.10, gap=.10, bevel=.42, depth=.40, wear=.40, hue=.022, fine=1.0, warp=.35, ws=1.6, jit=.85, sub=.5):  # 갈라진 판바위 → 색, 높이, 틈까지 거리, 번호
    I, D, L, n = cells(tile, size, seed, warp, ws, jit); R = np.random.default_rng(seed + 9); br = (1 + var * (R.random(n) * 2 - 1)).astype(F)[I]; hv = (R.random((n, 1)) * 2 - 1).astype(F) * np.array([hue, 0, -hue], F); tl = ((R.random((n, 2)) * 2 - 1) * tilt).astype(F)[I]; lf, md, fi = per(seed + 3, tile / 3, tile, 4), per(seed + 4, 2.4, tile, 3), per(seed + 5, .55, tile, 3); w = D - gap / 2 - .035 * np.clip(md, -1, 1.6) * fine
    H = depth * np.sqrt(np.clip(1 - (1 - np.clip(w / bevel, 0, 1)) ** 2, 0, 1)) + tl[..., 0] * L[..., 0] / size + tl[..., 1] * L[..., 1] / size + .018 * md + .008 * fi; c = rgb(*col) * (br * (1 + .055 * lf + .05 * md + .02 * fi))[..., None] * (1 + hv[I])
    if sub: I2, D2, _, n2 = cells(tile, size * .52, seed + 40, warp * .9, ws * .7); m = (np.random.default_rng(seed + 41).random(n2) < sub)[I2]; k = (1 - ss(.0, .075, D2)) * m * ss(.25, .6, w); H -= .12 * k; c = c * (1 - .50 * k)[..., None]; c = c * (1 + .06 * (np.random.default_rng(seed + 42).random(n2)[I2] - .5))[..., None]
    ed = np.exp(-((w - bevel * .5) / (bevel * .40)) ** 2) * ss(-.6, .7, md + lf * .5) * wear; c = mx(c, np.minimum(1, c * 1.42 + .03), ed); return c, H, w, I, lf, md, fi


def T_hell():  # 검은 화산 바닥: 갈라진 판, 깊은 틈 몇 곳이 벌겋게 달아 있음
    c, H, w, I, lf, md, fi = slabs(32, 5.4, 11, (108, 102, 103), var=.16, tilt=.20, gap=.20, bevel=.55, depth=.55, wear=.42, warp=.30, ws=2.0); hot = ss(.35, 1.25, per(71, 9, 32, 3)); q = (1 - ss(-.05, .16, w)) * hot; gl = np.exp(-np.maximum(w, 0) / .55) * hot; c = mx(c * .98, rgb(40, 32, 32) + 0 * c, 1 - ss(-.05, .05, w)); c = np.clip(c + rgb(190, 58, 14) * (gl * .55)[..., None], 0, 1); c = mx(c, rgb(255, 150, 52) + 0 * c, q * .95); finish("f5_hell", 32, c, H, em=np.clip(q + gl * .16, 0, 1))
def T_wail():  # 푸른 잿빛 바위: 넓은 판과 길게 갈라진 금
    c, H, w, I, lf, md, fi = slabs(36, 7.2, 23, (134, 150, 170), var=.10, tilt=.12, gap=.12, bevel=.55, depth=.46, wear=.34, warp=.34, ws=2.4, sub=.5); c = mx(c, rgb(52, 60, 74) + 0 * c, 1 - ss(-.04, .06, w)); st = ss(.3, 1.6, per(81, 6, 36, 4)); c = mx(c, c * rgb(190, 200, 214), st * .6); finish("f5_wail", 36, c, H)
def T_frost():  # 다져진 눈: 바람결과 드문드문 드러난 푸른 얼음
    t = 40; lf, md, fi = per(31, 20, t, 2), per(32, 9, t, 2, .7, 1.9), per(33, 2.2, t, 2, .8, 1.6); dr = per(34, 13, t, 2, .55, 2.0); H = .34 * lf + .26 * np.tanh(dr * 1.2) + .05 * md + .010 * fi; c = rgb(196, 210, 220) * (1 + .045 * lf + .02 * md + .008 * fi)[..., None]; c = mx(c, rgb(158, 182, 200) + 0 * c, ss(.1, 1.5, -dr) * .60); ice = ss(1.62, 2.05, per(35, 17, t, 3) + .22 * per(38, 4, t, 2)) * .85; I, D, L, n = cells(t, 4.2, 36, .5, 2.0); ck = 1 - ss(.0, .10, D); ic = rgb(118, 158, 178) * (1 + .10 * md + .06 * fi)[..., None]; ic = mx(ic, rgb(206, 226, 234) + 0 * ic, ck * .7); c = mx(c, ic, ice); H = H * (1 - ice) + ice * (-.24 - .02 * ck); finish("f5_frost", t, c, H, up=.22)
def T_ice():  # 얼어붙은 호수: 검푸른 얼음, 하얀 금과 갇힌 공기 방울
    t = 40; I, D, L, n = cells(t, 9.5, 41, 1.1, 4.0); I2, D2, _, n2 = cells(t, 3.6, 42, .6, 2.0); lf, md, fi = per(43, 14, t, 3), per(44, 5, t, 2), per(45, .7, t, 2); c = rgb(64, 98, 116) * (1 + .13 * lf + .06 * md + .012 * fi)[..., None]; k1 = np.exp(-np.maximum(D, 0) / .10) + .32 * np.exp(-np.maximum(D, 0) / .7) * ss(-.4, .8, md); m2 = (np.random.default_rng(46).random(n2) < .35)[I2]; k2 = (1 - ss(0, .06, D2)) * m2 * .6; c = mx(c, rgb(200, 224, 234) + 0 * c, np.clip(k1 * .75 + k2, 0, .9)); fr = ss(.8, 1.8, per(47, 13, t, 3)); c = mx(c, rgb(170, 194, 208) + 0 * c, fr * .55); R = np.random.default_rng(48); H = -.05 * k1 - .03 * k2 + .02 * fr
    b = np.zeros((N, N), F); [cv2.circle(b, (int(x), int(y)), int(r), float(v), -1, cv2.LINE_AA) for x, y, r, v in zip(R.integers(0, N, 260), R.integers(0, N, 260), R.integers(2, 8, 260), R.uniform(.2, .8, 260))]; c = mx(c, rgb(176, 208, 222) + 0 * c, b * .6); finish("f5_ice", t, c, H, up=.10)
def T_shard():  # 보랏빛 점판암: 판 사이로 거울 부스러기가 박히고 흩어짐
    t = 34; c, H, w, I, lf, md, fi = slabs(t, 5.8, 53, (130, 122, 146), var=.13, tilt=.16, gap=.13, bevel=.46, depth=.46, wear=.34, warp=.28, ws=2.0, hue=.012); c = mx(c, rgb(50, 44, 62) + 0 * c, 1 - ss(-.04, .06, w)); R = np.random.default_rng(54); px = N / t; m = np.zeros((N, N), F); sh = np.zeros((N, N), F); ed = np.zeros((N, N), F)
    for _ in range(170):
        x, y, s, a = R.random() * N, R.random() * N, R.choice([.18, .28, .42, .7], p=[.4, .3, .2, .1]) * px, R.random() * 6.28; k = R.integers(3, 6); q = np.array([[x + math.cos(a + i * 6.283 / k + R.uniform(-.4, .4)) * s * R.uniform(.55, 1.2), y + math.sin(a + i * 6.283 / k + R.uniform(-.4, .4)) * s * R.uniform(.45, 1.0)] for i in range(k)])
        for ox in (-N, 0, N):
            for oy in (-N, 0, N):
                z = (q + [ox, oy]).astype(np.int32)
                if z.max() < 0 or z.min() > N: continue
                cv2.fillPoly(m, [z], 1.0, cv2.LINE_AA); cv2.fillPoly(sh, [z], float(R.uniform(.55, 1.0)), cv2.LINE_AA); cv2.polylines(ed, [z], True, 1.0, 2, cv2.LINE_AA)
    g = np.clip(sh * (1 + .22 * per(55, 1.4, t, 3)), 0, 1.15); c = mx(c, rgb(196, 214, 218) * g[..., None], m * .95); c = mx(c, rgb(238, 248, 250) + 0 * c, ed * .7); H = H + .07 * m; finish("f5_shard", t, c, H)
def T_tray():  # 쟁반 바위 윗면: 넓게 갈라진 매끈한 너럭바위
    c, H, w, I, lf, md, fi = slabs(44, 11, 61, (158, 144, 138), var=.08, tilt=.10, gap=.16, bevel=.6, depth=.42, wear=.30, warp=.50, ws=3.2, sub=.45); c = mx(c, rgb(64, 54, 52) + 0 * c, 1 - ss(-.05, .07, w)); st = ss(.2, 1.5, per(62, 8, 44, 4)); c = mx(c, c * rgb(196, 188, 184), st * .7); finish("f5_tray", 44, c, H)


def T_waste():  # 불의 거울 황야: 검붉게 마른 땅, 거미줄처럼 갈라지고 틈 깊은 데 불씨가 남음
    t = 36; c, H, w, I, lf, md, fi = slabs(t, 6.6, 71, (142, 88, 72), var=.13, tilt=.12, gap=.13, bevel=.6, depth=.40, wear=.30, warp=.5, ws=2.6, sub=.65); c = mx(c, rgb(44, 24, 22) + 0 * c, 1 - ss(-.05, .07, w)); st = ss(.2, 1.5, per(72, 9, t, 4)); c = mx(c, c * rgb(176, 160, 160), st * .7); hot = ss(.75, 1.5, per(73, 8, t, 3)); q = (1 - ss(-.06, .10, w)) * hot; gl = np.exp(-np.maximum(w, 0) / .5) * hot; c = np.clip(c + rgb(170, 44, 12) * (gl * .5)[..., None], 0, 1); c = mx(c, rgb(255, 128, 44) + 0 * c, q * .95); finish("f5_waste", t, c, H, em=np.clip(q + gl * .14, 0, 1))
def T_ash():  # 눈처럼 쌓인 고운 재(자리 14): 넓고 부드러운 결, 옅은 푸른 그늘, 드문드문 부스러기. 12-26 밤 다시(처음 것은 모래 물결이 짙어 사막처럼 보였음)
    t = 44; lf, md, fi = per(91, 22, t, 2), per(92, 10, t, 2, .9, 1.25), per(93, 1.6, t, 2); dr = per(94, 15, t, 2, .85, 1.25); H = .24 * lf + .12 * np.tanh(dr * 1.0) + .03 * md + .006 * fi; c = rgb(192, 200, 207) * (1 + .018 * lf + .018 * md + .010 * fi)[..., None]; c = mx(c, rgb(166, 176, 187) + 0 * c, ss(.0, 1.9, -dr) * .40); c = mx(c, rgb(206, 212, 218) + 0 * c, ss(.3, 2.2, dr) * .30); R = np.random.default_rng(95); m = np.zeros((N, N), F); px = N / t
    for _ in range(190):
        x, y, s = R.integers(0, N), R.integers(0, N), R.choice([.05, .09, .17], p=[.6, .3, .1]) * px
        for ox in (-N, 0, N):
            for oy in (-N, 0, N): cv2.ellipse(m, (int(x + ox), int(y + oy)), (max(1, int(s)), max(1, int(s * .6))), float(R.uniform(0, 180)), 0, 360, float(R.uniform(.4, 1)), -1, cv2.LINE_AA)
    c = mx(c, rgb(112, 114, 120) + 0 * c, m * .6); H = H + .03 * m; finish("f5_ash", t, c, H, up=.12)
def T_lava():  # 용암: 노랗게 단 줄기가 넓게 엉켜 흐르고, 식어 가는 데는 검붉은 껍질이 갈라져 떠 있음. 그림 전체가 빛남
    t = 64; c0 = (np.arange(N) + .5) / N * t; X, Y = np.meshgrid(c0, c0); px = N / t
    def warp(q, A, a, b): mx_, my_ = ((X + A * a) * px).astype(F) % N, ((Y + A * b) * px).astype(F) % N; return cv2.remap(np.pad(q, 4, mode="wrap"), mx_ + 4, my_ + 4, cv2.INTER_LINEAR)
    a, b = per(101, 30, t, 2), per(102, 30, t, 2); a2, b2 = per(111, 11, t, 2), per(112, 11, t, 2); wp = lambda q: warp(warp(q, 1.5, a2, b2), 5.0, a, b); n1, n2, n3 = wp(per(103, 24, t, 2, .8, 1.7)), wp(per(104, 11, t, 2, .7, 1.8)), wp(per(105, 3.6, t, 2, .7, 1.8)); v = np.exp(-np.abs(n1) / .55); v2 = np.exp(-np.abs(n2) / .30)
    k = .44 + .15 * n1 + .22 * v + .16 * v2 + .05 * n2 + .025 * n3; stops = [0, .18, .36, .56, .76, 1.0]; cols = np.array([(120, 26, 8), (184, 46, 12), (232, 86, 18), (255, 134, 36), (255, 182, 74), (255, 226, 146)], F) / 255; c = np.stack([np.interp(k, stops, cols[:, i]) for i in range(3)], -1).astype(F)
    cr = ss(1.25, 1.55, wp(per(106, 21, t, 2)) + .16 * n2 + .05 * n3); I, D, L, n = cells(t, 3.4, 107, .35, 1.8); ck = 1 - ss(.02, .16, D); crust = rgb(54, 38, 37) * (1 + .12 * n3)[..., None] * (1 + .2 * (np.random.default_rng(5).random(n)[I] - .5))[..., None]; crust = mx(crust, rgb(255, 118, 34) + 0 * crust, ck * .9); rim = np.exp(-((cr - .30) / .20) ** 2) * (cr > .02); c = mx(c, crust, cr); c = np.clip(c + rgb(80, 18, 4) * rim[..., None], 0, 1)
    H = .14 * v + .10 * v2 + .20 * cr; em = np.clip((1 - cr) * (.45 + .55 * ss(.1, .75, k)) + cr * ck * .7, 0, 1); finish("f5_lava", t, c, H, up=.05, em=em)


def tall(tile, nx, ny, k, seed, warp, ws):  # 위아래로 긴 판 나누기(가로를 k 배 늘린 자리에서 보로노이) → 번호, 틈까지 거리, 판 가운데에서 본 자리
    R = np.random.default_rng(seed); g = (np.stack(np.meshgrid(np.arange(nx), np.arange(ny)), -1).reshape(-1, 2) + .5 + (R.random((nx * ny, 2)) - .5) * .9) / [nx, ny] * [tile * k, tile]; c = (np.arange(N) + .5) / N * tile; X, Y = np.meshgrid(c, c); X = (X + warp * per(seed + 1, ws, tile, 2, 1, .6)) * k; Y = Y + warp * 1.6 * per(seed + 2, ws, tile, 2); q = np.stack([X, Y], -1).reshape(-1, 2) % [tile * k, tile]; t = cKDTree(g, boxsize=[tile * k, tile]); d, i = t.query(q, k=2); bx = np.array([tile * k, tile]); wr = lambda v: (v + bx / 2) % bx - bx / 2; va, vb = wr(g[i[:, 0]] - q), wr(g[i[:, 1]] - q); e = vb - va; dist = ((va + vb) / 2 * e).sum(1) / (np.linalg.norm(e, axis=1) + 1e-6); return i[:, 0].reshape(N, N), dist.reshape(N, N).astype(F), (-va).reshape(N, N, 2).astype(F), len(g)
def cliff(name, cols, tile=34, seed=121, hw=1.0):  # 지형의 세로 면(절벽 판 사이로 보이는 바위 · 언덕 비탈): 위아래로 길게 쪼개진 돌면이 저마다 다른 쪽으로 기울고, 판마다 밝기가 다름. 그림의 위 = 위쪽
    base, dark, lite = (rgb(*c) for c in cols); I, D, L, n = tall(tile, 6, 2, 1.9, seed, .13, 9.0); I2, D2, L2, n2 = tall(tile, 12, 6, 1.5, seed + 20, .07, 5.0); R = np.random.default_rng(seed + 3); tl, t2 = (R.random((n, 2)) * 2 - 1).astype(F)[I], (R.random((n2, 2)) * 2 - 1).astype(F)[I2]; b1, b2 = (R.random(n) - .5).astype(F)[I], (R.random(n2) - .5).astype(F)[I2]; lf, md = per(seed + 5, 14, tile, 3), per(seed + 6, 3.2, tile, 2)
    big, sm = 1 - ss(-.02, .24, D + .05 * md), (1 - ss(.0, .11, D2 + .03 * md)) * ss(.2, .7, D); H = hw * (1.1 * b1 + (tl[..., 0] * L[..., 0] + tl[..., 1] * L[..., 1] * .6) * .16 + .34 * b2 + (t2[..., 0] * L2[..., 0] + t2[..., 1] * L2[..., 1]) * .10 + .05 * lf + .03 * md); H = H - .5 * hw * big - .16 * sm
    face = tl[..., 0] * -.13 + tl[..., 1] * -.16 + t2[..., 1] * -.07 + t2[..., 0] * -.05; c = base * (1 + .30 * b1 + .16 * b2 + face + .05 * lf + .03 * md)[..., None]; ed = np.exp(-((D - .42) / .20) ** 2) * ss(-.2, .8, md + tl[..., 1] * -1.4) * .6 + np.exp(-((D2 - .22) / .10) ** 2) * ss(.1, .9, md + t2[..., 1] * -1.2) * .28; c = mx(c, lite + 0 * c, np.clip(ed, 0, .7)); c = mx(c, dark + 0 * c, np.clip(big + sm * .55, 0, 1) * .92); st = ss(.45, 1.7, per(seed + 8, 6, tile, 3, .32, 2.0)); c = mx(c, c * .66, st * .6); finish(name, tile, c, H, nk=.8, up=.22)
def T_rockh(): cliff("f5_rockh", ((84, 78, 80), (26, 21, 22), (118, 108, 106)))
def T_rockw(): cliff("f5_rockw", ((104, 124, 152), (34, 42, 58), (140, 162, 190)), seed=131)
def T_rockf(): cliff("f5_rockf", ((132, 168, 190), (62, 94, 118), (198, 220, 232)), seed=141, hw=.8)
def T_rocks(): cliff("f5_rocks", ((98, 90, 116), (34, 29, 44), (134, 126, 156)), seed=151)
def T_rockr(): cliff("f5_rockr", ((112, 70, 60), (36, 19, 18), (146, 96, 82)), seed=161)
def T_rocka(): cliff("f5_rocka", ((150, 146, 143), (78, 74, 74), (184, 180, 176)), seed=171, hw=.7)


def T_disc():  # 원반 땅의 다듬은 돌 포장(시안 자리 5 · 9 · 23): 한가운데 둥근 돌에서 고리로 퍼져 나감. 부품 Color 로 물들이는 잿빛. 이어지는 그림이 아니라 원 하나를 다 덮는 한 장
    t = 61.2; c0 = ((np.arange(N) + .5) / N - .5) * t; X, Y = np.meshgrid(c0, c0); wx, wy = per(181, 9, t, 2), per(182, 9, t, 2); Xw, Yw = X + .30 * wx + .05 * per(183, 1.4, t, 2), Y + .30 * wy + .05 * per(184, 1.4, t, 2); r = np.hypot(Xw, Yw); th = np.arctan2(Yw, Xw); R = np.random.default_rng(185); ed = np.array([0, 3.4, 8.2, 13.2, 18.4, 23.4, 27.6, 33]); ns = [1, 7, 12, 17, 22, 27, 44]; ri = np.clip(np.searchsorted(ed, r) - 1, 0, len(ns) - 1); w = np.full((N, N), 9, F); I = np.zeros((N, N), int); L = np.zeros((N, N, 2), F); base = 0
    for q, n in enumerate(ns):
        m = ri == q; w[m] = np.minimum(r[m] - ed[q] if q else 9, ed[q + 1] - r[m])
        if n > 1:
            cut = np.sort((np.arange(n) + R.uniform(-.24, .24, n)) / n * 2 * math.pi) - math.pi + R.uniform(0, .3); g = np.concatenate([[cut[-1] - 2 * math.pi], cut, [cut[0] + 2 * math.pi]]); a = th[m]; j = np.clip(np.searchsorted(g, a) - 1, 0, n); lo, hi = g[j], g[j + 1]; w[m] = np.minimum(w[m], np.minimum(a - lo, hi - a) * r[m]); I[m] = base + j % n; L[m, 0] = (a - (lo + hi) / 2) * r[m]; L[m, 1] = r[m] - (ed[q] + ed[q + 1]) / 2
        else: I[m] = base
        base += n
    lf, md, fi = per(186, 20, t, 3), per(187, 2.6, t, 3), per(188, .6, t, 3); br = (1 + .22 * (R.random(base) - .5))[I]; hv = ((R.random((base, 1)) - .5) * np.array([[.05, 0, -.05]]))[I]; tl = ((R.random((base, 2)) - .5) * .05)[I]; w = w - .07 - .05 * np.clip(md, -1, 1.5); H = .34 * np.sqrt(np.clip(1 - (1 - np.clip(w / .45, 0, 1)) ** 2, 0, 1)) + tl[..., 0] * L[..., 0] + tl[..., 1] * L[..., 1] + .022 * md + .010 * fi
    c = rgb(158, 154, 152) * (br * (1 + .05 * lf + .05 * md + .022 * fi))[..., None] * (1 + hv); I2, D2, _, n2 = cells(t, 4.6, 189, .5, 2.0); m2 = (np.random.default_rng(190).random(n2) < .30)[I2]; k = (1 - ss(.0, .09, D2)) * m2 * ss(.2, .6, w); H -= .10 * k; c = c * (1 - .48 * k)[..., None]; edl = np.exp(-((w - .22) / .17) ** 2) * ss(-.7, .6, md) * .4; c = mx(c, np.minimum(1, c * 1.35 + .03), edl); c = mx(c, rgb(46, 42, 44) + 0 * c, 1 - ss(-.05, .07, w)); st = ss(.2, 1.6, per(191, 11, t, 4)); c = mx(c, c * .74, st * .7); finish("f5_disc", t, c, H, up=.14)


T = {k[2:]: v for k, v in list(globals().items()) if k.startswith("T_")}
for k, f in T.items():
    if not ONLY or k in ONLY: f()
fs = [f for f in sorted(os.listdir(OUT)) if f.startswith("f5_") and f.endswith(".png") and not f.endswith(("_n.png", "_e.png"))]; cv2.imwrite(OUT + "/board.jpg", np.vstack([np.hstack([cv2.resize(np.tile(cv2.imread(f"{OUT}/{f}"), (2, 2, 1)), (640, 640), interpolation=cv2.INTER_AREA) for f in (fs + fs)[i:i + 3]]) for i in range(0, len(fs), 3)]), [1, 88])
