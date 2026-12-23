# 퀘스트 창 재료(12-23): 끝낸 일에 긋는 마른 붓 자국(흰색 + 투명, 색은 게임에서) · 낡은 종이
import numpy as np, cv2, sys
OUT = sys.argv[1]

def smooth(n, cell, rng, amp=1.0):
    k = max(3, int(n / cell) + 3)
    p = rng.normal(0, 1, k)
    x = np.linspace(0, k - 1.001, n); i = x.astype(int); t = x - i; t = t * t * (3 - 2 * t)
    return amp * (p[i] * (1 - t) + p[np.minimum(i + 1, k - 1)] * t)

def stroke(w, h, seed, slope=0.0, thick=0.10, S=3):
    """마른 붓 한 번: 털 가닥마다 굵기·머금은 물감이 다르고, 뒤로 갈수록 가닥이 갈라져 속이 비친다"""
    rng = np.random.default_rng(seed); W, H = w * S, h * S
    a = np.zeros((H, W), np.float32); xs = np.arange(W); u = xs / W
    mid = H * 0.5 + (u - 0.5) * slope * H + smooth(W, W * 0.45, rng, H * 0.030) + smooth(W, W * 0.12, rng, H * 0.007)
    press = 0.72 + 0.42 * np.exp(-((u - 0.03) / 0.05) ** 2) + 0.16 * np.exp(-((u - 0.55) / 0.25) ** 2) + smooth(W, W * 0.2, rng, 0.05)
    half = H * thick * press * (1 - 0.35 * np.clip((u - 0.8) / 0.2, 0, 1))
    N = 34; edges = np.sort(np.concatenate([[-1, 1], rng.uniform(-1, 1, N - 1)]))
    yy = np.arange(H)[:, None].astype(np.float32)
    for b in range(N):
        t0, t1 = edges[b], edges[b + 1]; t = (t0 + t1) / 2
        load = rng.uniform(0.55, 1.0) * (1 - 0.25 * abs(t) ** 3)
        end = rng.uniform(0.80, 1.0) if rng.random() < 0.7 else rng.uniform(0.55, 0.85)
        start = 0.004 + rng.uniform(0, 0.022) * (0.3 + abs(t))
        wet = np.clip((end - u) / rng.uniform(0.03, 0.16), 0, 1) * np.clip((u - start) / 0.003, 0, 1)
        skip = smooth(W, W * 0.07, rng, 0.55) + smooth(W, W * 0.018, rng, 0.35)     # 길게 끊기는 마른 자국
        wet = wet * np.clip((load + 0.30 - 0.85 * u ** 1.3 - 0.55 * np.clip(skip, -0.4, 2)) / 0.16, 0, 1)
        y0 = mid + half * t0 + smooth(W, W * 0.3, rng, H * 0.004); y1 = mid + half * t1
        cov = np.clip(yy - y0[None] + 0.5, 0, 1) * np.clip(y1[None] - yy + 0.5, 0, 1)
        a = np.maximum(a, cov * wet[None] * (0.80 + 0.20 * load))
    # 튄 물감 몇 점
    for _ in range(5):
        px, py, r = rng.uniform(0.02, 0.98) * W, 0, rng.uniform(0.5, 1.5) * S
        py = mid[int(px)] + rng.choice([-1, 1]) * half[int(px)] * rng.uniform(1.5, 2.6)
        cv2.circle(a, (int(px), int(py)), int(max(1, r)), float(rng.uniform(0.4, 0.8)), -1, cv2.LINE_AA)
    tooth = cv2.resize(rng.normal(0, 1, (H // 4, W // 4)).astype(np.float32), (W, H), interpolation=cv2.INTER_CUBIC)
    a = np.clip(cv2.GaussianBlur(a, (0, 0), 0.4 * S) * (1.05 + 0.16 * tooth), 0, 1)
    a = cv2.resize(a, (w, h), interpolation=cv2.INTER_AREA)
    img = np.full((h, w, 4), 255, np.uint8); img[..., 3] = (a * 255).astype(np.uint8)
    return img

for i, (sd, sl) in enumerate(((3, -0.10), (17, 0.08), (29, -0.03)), 1):
    cv2.imwrite(f"{OUT}/strike_{i}.png", stroke(512, 48, sd, sl * 0.9, 0.13))
cv2.imwrite(f"{OUT}/slash_1.png", stroke(256, 96, 41, -0.42, 0.055))

def fbm(h, w, rng, base, octs=5, stretch=(1, 1)):
    o = np.zeros((h, w), np.float32); amp = 1.0; tot = 0
    for k in range(octs):
        gh, gw = max(2, int(base * 2 ** k * stretch[0] * h / w)), max(2, int(base * 2 ** k * stretch[1]))
        o += amp * cv2.resize(rng.normal(0, 1, (gh + 1, gw + 1)).astype(np.float32), (w, h), interpolation=cv2.INTER_CUBIC); tot += amp; amp *= 0.55
    return o / tot

def paper(w=1024, h=620, seed=8):
    rng = np.random.default_rng(seed); S = 2; W, H = w * S, h * S
    base = np.array([138, 158, 172], np.float32)              # BGR — 칙칙한 양피지
    n1, n2 = fbm(H, W, rng, 3), fbm(H, W, rng, 24, 4)
    fib = fbm(H, W, rng, 6, 5, (28, 1.5)) * 0.5 + fbm(H, W, rng, 60, 3) * 0.5
    v = 1 + 0.10 * n1 + 0.045 * n2 + 0.05 * fib
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    # 찢긴 가장자리
    ed = np.minimum(np.minimum(xx, W - 1 - xx), np.minimum(yy, H - 1 - yy))
    rough = 15 * S + 7 * S * fbm(H, W, rng, 14, 5) + 2.2 * S * fbm(H, W, rng, 90, 3)
    d = ed - rough
    alpha = np.clip(d / (1.2 * S), 0, 1)
    v *= 0.62 + 0.38 * np.clip(d / (46 * S), 0, 1) ** 0.55     # 가장자리 때
    v *= 1 - 0.20 * np.exp(-np.clip(d, 0, None) / (3.0 * S))
    # 접힌 자국
    for c, ax in ((0.335, 0), (0.668, 0), (0.5, 1)):
        L = (W if ax == 0 else H); p = xx if ax == 0 else yy
        q = p - c * L - 3 * S * fbm(H, W, rng, 3, 3)
        v *= 1 - 0.13 * np.exp(-(q / (1.6 * S)) ** 2) + 0.05 * np.exp(-((q - 4 * S) / (3 * S)) ** 2) - 0.035 * np.exp(-(q / (22 * S)) ** 2)
    st = fbm(H, W, rng, 2.2, 4); v *= 1 - 0.10 * np.clip(st - 0.35, 0, 1)
    img = base[None, None] * v[..., None]
    warm = np.clip(0.5 - d / (90 * S), 0, 0.5)[..., None]
    img = img * (1 - warm * np.array([0.34, 0.20, 0.08]))
    out = np.dstack([np.clip(img, 0, 255), alpha * 255]).astype(np.uint8)
    return cv2.resize(out, (w, h), interpolation=cv2.INTER_AREA)
cv2.imwrite(f"{OUT}/paper.png", paper())
# 미리보기
bg = np.full((980, 1100, 3), (25, 23, 24), np.uint8)
def put(im, x, y, tint=None):
    h, w = im.shape[:2]; a = im[..., 3:4] / 255.0; c = np.array(tint, float)[None, None] if tint else im[..., :3]
    bg[y:y + h, x:x + w] = (bg[y:y + h, x:x + w] * (1 - a) + c * a).astype(np.uint8)
y = 8
for i in (1, 2, 3):
    put(cv2.imread(f"{OUT}/strike_{i}.png", -1), 20, y, (48, 54, 176)); y += 64
for k, i in enumerate((1, 2, 3)):
    im = cv2.resize(cv2.imread(f"{OUT}/strike_{i}.png", -1), (190, 18), interpolation=cv2.INTER_AREA); put(im, 20 + k * 280, y + 10, (48, 54, 176))
y += 40
put(cv2.imread(f"{OUT}/slash_1.png", -1), 20, y, (48, 54, 176)); y += 6; put(cv2.imread(f"{OUT}/paper.png", -1)[:560], 20, y + 10 + 90 - 0)
cv2.imwrite(f"{OUT}/_preview.jpg", bg)
