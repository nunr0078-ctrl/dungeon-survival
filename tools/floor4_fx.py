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
