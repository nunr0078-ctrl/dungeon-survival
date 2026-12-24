# 공기에 흐르는 옅은 먼지·안개 장막(2×2 네 가지, 흰색 + 투명). 2층 바람 먼지 · 모래폭풍 · 낮은 안개가 씀(client/Floor2Fx)
#   python3 tools/vfx_dust_veil.py <출력.png>      둥근 연기 그림(smoke_b)은 크게 쓰면 동그란 판으로 보여서 새로 그림(12-25)
import sys, numpy as np, cv2
G = np.random.RandomState(11).rand(128, 128).astype(np.float32)
def vn(x, y):
    xi, yi = np.floor(x).astype(np.int32), np.floor(y).astype(np.int32); fx, fy = x - xi, y - yi; fx, fy = fx * fx * (3 - 2 * fx), fy * fy * (3 - 2 * fy); a = lambda i, j: G[(yi + j) & 127, (xi + i) & 127]
    return (a(0, 0) * (1 - fx) + a(1, 0) * fx) * (1 - fy) + (a(0, 1) * (1 - fx) + a(1, 1) * fx) * fy
def fbm(x, y, o=6): return sum(vn(x * 2 ** i + 17 * i, y * 2 ** i + 9 * i) * .5 ** (i + 1) for i in range(o)) / (1 - .5 ** o)
def sm(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
N = 512; out = np.full((N * 2, N * 2, 4), 255, np.uint8)
for k in range(4):
    t = (np.arange(N, dtype=np.float32) + .5) / N * 2 - 1; x, y = np.meshgrid(t, t); o = 13.7 * k
    wx, wy = fbm(x * 1.4 + o, y * 1.4 + 3, 4) - .5, fbm(x * 1.4 + 7 + o, y * 1.4 + 11, 4) - .5          # 물결처럼 휘게
    n = fbm((x + wx * .9) * 1.7 + o, (y + wy * .55) * 5.2 + o * .7); fine = fbm((x + wx) * 5 + o, (y + wy * .6) * 17 + o)  # 가로로 길게 쓸린 결
    r = np.sqrt((x / .97) ** 2 + ((y - .1 * np.sin(x * 2 + k)) / .62) ** 2); mask = np.clip(1 - r, 0, 1) ** 1.15                       # 가장자리는 스르르
    a = sm(.30, .80, n) * (.55 + .75 * sm(.3, .8, fine)) * mask * 1.55; a = cv2.GaussianBlur(np.clip(a, 0, 1), (0, 0), 1.1)
    out[(k // 2) * N:(k // 2 + 1) * N, (k % 2) * N:(k % 2 + 1) * N, 3] = (np.clip(a, 0, 1) * 255).astype(np.uint8)
cv2.imwrite(sys.argv[1], out)
