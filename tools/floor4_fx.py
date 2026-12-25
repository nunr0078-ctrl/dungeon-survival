# 4층 화면 그림: 벽 밑에 번진 달아오른 빛(f4_heat) · 벽 밑에서 타고 오른 서리(f4_frost). 좌우로 이어짐, 아래가 짙음 → client/Floor4Fx 의 벽 띠(Beam)
#   python3 tools/floor4_fx.py <출력 폴더>
import sys, os
import numpy as np, cv2
OUT = sys.argv[1]; os.makedirs(OUT, exist_ok=True); F = np.float32; W, H = 1024, 512
def per(seed, cx, cy, o=4):  # 좌우로 이어지는 무늬(칸 수 cx × cy 에서 시작)
    r = np.random.RandomState(seed); a = np.zeros((H, W), F); n = 0
    for i in range(o): k = 2 ** i; g = r.rand(cy * k + 3, cx * k).astype(F); g = np.hstack([g, g, g]); q = cv2.resize(g, (W * 3, int(H * (cy * k + 3) / (cy * k))), interpolation=cv2.INTER_CUBIC)[:H, W:2 * W]; a += q * .5 ** i; n += .5 ** i
    return a / n
def sm(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
Y = np.linspace(1, 0, H, dtype=F)[:, None] * np.ones((1, W), F)  # 아래 0 → 위 1
def save(name, rgb, a): im = np.dstack([np.clip(rgb, 0, 255)[:, :, ::-1], np.clip(a, 0, 1) * 255]).astype(np.uint8); cv2.imwrite(f"{OUT}/{name}.png", im); bg = np.full((H, W, 3), (74, 74, 80)[::-1], F); cv2.imwrite(f"{OUT}/{name}.jpg", (bg * (1 - im[:, :, 3:] / 255) + im[:, :, :3] * (im[:, :, 3:] / 255)).astype(np.uint8))


n1, n2, n3 = per(1, 6, 2), per(2, 14, 5), per(3, 5, 1, 2); top = .30 + .62 * n1 ** 1.4 + .18 * (n3 - .5); f = np.clip(1 - Y / np.maximum(top, .05), 0, 1); a = sm(0, 1, f) ** 1.15 * (.55 + .7 * n2); core = sm(.55, 1.0, f) * (.5 + .9 * n2)
c = np.stack([255 * np.ones_like(f), 70 + 70 * f + 70 * core, 18 + 20 * f + 46 * core], 2); save("f4_heat", c, a * .92)

# 서리: 결정 가지(워리 이랑) + 밑에서 짙게 올라온 흰 켜
def worley(seed, cx, cy):
    r = np.random.RandomState(seed); gx, gy = np.meshgrid((np.arange(W) + .5) / W * cx, (np.arange(H) + .5) / H * cy); P = r.rand(cy + 2, cx, 2); d1 = np.full((H, W), 9, F); d2 = d1.copy(); ix, iy = np.floor(gx).astype(int), np.floor(gy).astype(int)
    for a in (-1, 0, 1):
        for b in (-1, 0, 1): j = np.clip(iy + b, -1, cy); q = P[j + 1, (ix + a) % cx]; d = np.hypot(ix + a + q[..., 0] - gx, iy + b + q[..., 1] - gy).astype(F); d2 = np.where(d < d1, d1, np.minimum(d2, d)); d1 = np.minimum(d1, d)
    return d1, d2
m1, m2, m3 = per(7, 7, 3), per(8, 26, 12), per(12, 90, 44, 3); top = .24 + .84 * per(9, 5, 1, 3) ** 1.5; f = np.clip(1 - Y / np.maximum(top, .05), 0, 1); rid = 0
for s, cx, cy, w in ((12, 52, 26, 1.0), (13, 100, 50, .6)): d1, d2 = worley(s, cx, cy); rid = np.maximum(rid, w * np.exp(-((d2 - d1) / .16) ** 2))
g = f * 1.05 + .85 * (m1 - .5) + .75 * (m2 - .5) + .42 * (m3 - .5) + .10 * rid; a = .80 * sm(.30, .62, g) + .38 * sm(.05, .45, g) * (.5 + .8 * m3); a = a * sm(0, .22, f); hi = sm(.45, .95, g + .3 * (m3 - .5)); c = np.stack([190 + 60 * hi, 212 + 40 * hi, 236 + 19 * hi], 2); save("f4_frost", c, a * .96)

# 12-25 밤: 벽 띠(Beam)는 그림의 세로가 띠의 길이로 깔림 → 옆으로 눕힌 것을 씀(f4_heat_v · f4_frost_v)
for n in ("f4_heat", "f4_frost"): q = np.rot90(cv2.imread(f"{OUT}/{n}.png", -1), 1).copy(); q[:, :3, 3] = 0; q[:, -3:, 3] = 0; cv2.imwrite(f"{OUT}/{n}_v.png", q)  # 양옆 끝은 비움(이어 붙는 가장자리에서 가는 줄이 비쳤음)

# 바닥에 깔려 흐르는 안개(f4_mist: 덩이진 흰 안개) · 눈보라에 쓸려 가는 눈가루(f4_drift: 옆으로 길게 쓸린 결). 상하좌우로 이어짐 → client/Floor4Fx 의 F4Mist
S = 1024
def tile(seed, cx, cy, o=5, gain=.5):
    r = np.random.RandomState(seed); a = np.zeros((S, S), F); n = 0
    for i in range(o):
        k = 2 ** i; g = r.rand(cy * k, cx * k).astype(F); g = np.tile(g, (3, 3)); q = cv2.resize(g, (S * 3, S * 3), interpolation=cv2.INTER_CUBIC)[S:2 * S, S:2 * S]; a += q * gain ** i; n += gain ** i
    return a / n
def warp(a, dx, dy): yy, xx = np.mgrid[0:S, 0:S].astype(F); return cv2.remap(np.tile(a, (3, 3)), xx + S + dx, yy + S + dy, cv2.INTER_LINEAR)
def save2(name, rgb, a): im = np.dstack([np.clip(rgb, 0, 255)[:, :, ::-1], np.clip(a, 0, 1) * 255]).astype(np.uint8); cv2.imwrite(f"{OUT}/{name}.png", im); bg = np.full((S, S, 3), (90, 84, 74), F); cv2.imwrite(f"{OUT}/{name}.jpg", (bg * (1 - im[:, :, 3:] / 255) + im[:, :, :3] * (im[:, :, 3:] / 255)).astype(np.uint8))
w1, w2 = tile(21, 4, 4, 3) - .5, tile(22, 4, 4, 3) - .5; n = warp(tile(23, 5, 5, 6, .52), w1 * 260, w2 * 260); big = warp(tile(24, 2, 2, 3), w2 * 120, w1 * 120); bil = 1 - np.abs(2 * warp(tile(25, 7, 7, 4), w1 * 160, w2 * 200) - 1)
d = n * .62 + big * .38 + .10 * (bil - .6); lo, hi_ = np.percentile(d, 38), np.percentile(d, 93); a = sm(lo, hi_, d); lit = sm(.35, 1, a) * (.6 + .5 * bil); save2("f4_mist", np.stack([196 + 54 * lit, 210 + 40 * lit, 224 + 28 * lit], 2), a * .92)
n = warp(tile(31, 3, 22, 5, .6), w1 * 200, w2 * 46); big = tile(32, 2, 4, 3); d = n * .7 + big * .3; a = sm(np.percentile(d, 52), np.percentile(d, 97), d); save2("f4_drift", np.stack([226 + 26 * a, 236 + 17 * a, 246 + 9 * a], 2), a * .85)

# 정원의 큰 섬에서 떨어지는 물(f4_fall, 256×1024): 세로로 길게 찢긴 흰 물결, 위아래로 이어짐 · 양옆은 들쭉날쭉 사라짐 → client/Floor4Fx 의 F4Fall(Beam)
s1, s2, s3 = tile(41, 14, 2, 4, .6), tile(42, 34, 3, 4, .62), tile(43, 5, 3, 3); w = warp(s1, (tile(44, 3, 3, 3) - .5) * 60, s3 * 0); v = warp(s2, (tile(45, 4, 4, 3) - .5) * 40, s3 * 0)
x = np.abs(np.linspace(-1, 1, S, dtype=F))[None, :] * np.ones((S, 1), F); edge = 1 - sm(.52, .98, x + .42 * (tile(46, 6, 7, 4) - .5)); d = .55 * w + .45 * v; body = sm(np.percentile(d, 22), np.percentile(d, 80), d); st = sm(np.percentile(v, 72), np.percentile(v, 97), v)
im = np.dstack([np.stack([196 + 54 * st + 16 * body, 222 + 28 * st + 8 * body, 238 + 15 * st + 4 * body], 2).clip(0, 255)[:, :, ::-1], np.clip((.26 + .50 * body + .36 * st) * edge, 0, 1) * 255]).astype(np.uint8); im = cv2.resize(im, (256, 1024), interpolation=cv2.INTER_AREA); cv2.imwrite(f"{OUT}/f4_fall.png", im)

# 탑 속(4~6단계)에 꼭대기에서 쏟아지는 빛(f4_shaft, 256×1024): 가운데가 짙고 양옆은 스르르 사라지는 빛줄기 여러 가닥. 위 = 뚫린 자리, 아래로 갈수록 옅어짐 → client/Floor4Fx 의 빛줄기(Beam)
hw, hh = 256, 1024; x = np.linspace(-1, 1, hw, dtype=F)[None, :]; y = np.linspace(0, 1, hh, dtype=F)[:, None]; r = np.random.RandomState(51); ray = np.zeros((hh, hw), F)
for i in range(17): c = -.74 + 1.48 * (i + .5) / 17 + r.uniform(-.05, .05); w_ = r.uniform(.03, .12); l_ = r.uniform(.62, 1.1); ray += r.uniform(.15, 1) * np.exp(-((x - c * (.80 + .28 * y)) / w_) ** 2) * (1 - sm(l_ * .45, l_, y))  # 아래로 갈수록 살짝 벌어짐
ray /= np.percentile(ray, 97); env = np.exp(-(x / .62) ** 2 * 1.5) * sm(1, .86, np.abs(x)); al = env * (.34 + .66 * np.clip(ray, 0, 1.15)) * (.30 + .70 * (1 - sm(.1, 1, y))) * sm(0, .02, y) * (1 - sm(.93, 1, y))
cv2.imwrite(f"{OUT}/f4_shaft.png", np.dstack([np.full((hh, hw, 3), 255, F), np.clip(al, 0, 1) * 255]).astype(np.uint8))
