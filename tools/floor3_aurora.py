# 3층 강철바위 언덕의 오로라 그림(12-25 사용자 확정 — 바꾸기 전에 먼저 묻기)
#   python3 tools/floor3_aurora.py <출력 폴더> [fold,glow,crown,floor]
#     f3_fold_0 ~ 9   접히며 흐르는 커튼 열 장. 차례로 겹쳐 넘기면(0→1→…→9→0) 커튼이 춤춘다. 옆으로도 이어짐
#     f3_glow 뒤에 번지는 빛 · f3_crown 머리 위 한 점으로 모이는 빛살 · f3_floor 눈밭에 비친 빛
#     솟는 빛기둥(ray)은 여기서 다시 못 그림: 그린 값이 안 남아 그림 자체를 둠 → assets/floor3/f3_ray.png
#   커튼은 얇은 빛의 막을 위에서 본 구불구불한 선으로 놓고, 막의 점 수만 개를 눈에 보이는 자리에 빛으로 쌓아 그린다
#     → 막이 접히는 데는 빛이 몰려 밝은 세로줄이 서고, 아랫자락은 앞뒤로 휘어 고리를 그린다(실제 오로라가 그렇게 보이는 까닭과 같음)
#   빔에 입힘: 그림의 위→아래 = 커튼의 길이, 왼쪽→오른쪽 = 커튼의 높이. 더하기 섞기라 색은 그대로 두고 세기만 투명도에 담음
import sys, os
import numpy as np, cv2
W, H, K, TAU = 1024, 512, 10, 2 * np.pi
sm = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))


def pn(ks, kt, seed, s, tau):  # 얼룩 0~1. 옆(s)으로도 때(tau 0~1)로도 이어짐
    g = np.random.RandomState(seed).rand(ks, kt).astype(np.float32); x = (s % 1) * ks; y = (tau % 1) * kt; i = np.floor(x).astype(int); j = int(np.floor(y)); u = x - i; v = y - j; u = u * u * (3 - 2 * u); v = v * v * (3 - 2 * v)
    return (g[i % ks, j % kt] * (1 - u) + g[(i + 1) % ks, j % kt] * u) * (1 - v) + (g[i % ks, (j + 1) % kt] * (1 - u) + g[(i + 1) % ks, (j + 1) % kt] * u) * v
def fbm(ks, kt, seed, s, tau, o=2): return sum(pn(ks * 2 ** k, kt, seed + k * 17, s, tau) * .5 ** k for k in range(o)) / sum(.5 ** k for k in range(o))
def st(x, lo=3, hi=97): a, b = np.percentile(x, (lo, hi)); return np.clip((x - a) / (b - a), 0, 1)
def lut(stops, n=2048): t = np.linspace(0, 1, n); return np.stack([np.interp(t, [q[0] for q in stops], [q[1][i] for q in stops]) for i in range(3)], -1).astype(np.float32) / 255
# 아래 → 위 빛깔. 풀빛 막은 에메랄드 → 청록 → 파랑 → 보라 → 자홍, 분홍 막은 분홍 → 보라 → 파랑 → 청록
GREEN = lut(((0, (222, 255, 212)), (.05, (108, 255, 138)), (.18, (18, 252, 116)), (.36, (0, 240, 156)), (.50, (0, 200, 230)), (.64, (46, 112, 255)), (.80, (150, 64, 255)), (1, (240, 40, 190))))
PINK = lut(((0, (255, 226, 240)), (.04, (255, 150, 214)), (.14, (250, 84, 206)), (.30, (190, 76, 255)), (.48, (92, 98, 255)), (.66, (20, 170, 255)), (.84, (0, 226, 200)), (1, (40, 250, 150))))


def sheet(seed, tau, fold=1., tall=.62, rays=1., base=.10, pink=.30, thick=.0022, line=1., N=W * 28):  # 빛의 막 하나
    R = np.random.RandomState(seed); s = (np.arange(N) + .5) / N; D = np.zeros(N); Z = np.zeros(N)
    for n, a, b, c in ((2, .030, .60, 1), (3, .026, .55, -1), (5, .024, .50, 1), (8, .017, .36, -1), (13, .010, .22, 1), (21, .005, .10, -1)):
        p = R.rand() * TAU; m = .35 + st(pn(max(3, n), 2, seed * 7 + n, s, tau)); th = TAU * (n * s) + p + c * TAU * tau; D += fold * a * m * np.sin(th); Z += b * m * np.cos(th + .5)
    Z /= 1.6; patch = st(fbm(4, 2, seed + 100, s, tau)); mid = st(fbm(22, 3, seed + 200, s, tau)); fine = st(fbm(90, 4, seed + 300, s, tau, 3)); hair = st(pn(420, 5, seed + 400, s, tau))
    b = (.30 + .85 * patch ** 1.4) * (.38 + .80 * mid ** 1.5) * (1 - rays * .62 * (1 - fine ** 1.4)) * (1 - rays * .30 * (1 - hair))
    hs = tall * (.34 + .80 * st(fbm(10, 2, seed + 500, s, tau, 3)) ** 1.1) * (.72 + .42 * fine) * (1 + .16 * Z)
    y0 = base + .066 * Z + .030 * (fbm(3, 2, seed + 600, s, tau) - .5) * 2 + .012 * (mid - .5); lean = .05 * (fbm(5, 2, seed + 700, s, tau) - .5)
    pk = np.clip(np.clip(st(fbm(5, 2, seed + 800, s, tau)) - (1 - pink * 1.5), 0, 1) / (pink * 1.5 + 1e-6) * 1.7, 0, 1); pk = sm(.25, .75, pk); ln = line * (.18 + 1.05 * mid * (.4 + .6 * patch)); lw = .008 + .006 * patch
    img = np.zeros((H, W, 3)); x0 = s + D + R.normal(size=N) * thick; w = b * W / N; yy = (np.arange(H) + .5) / H
    for r in range(H):
        dy = yy[r] - y0; ok = (dy > -.06) & (dy < hs * 2.1)
        if not ok.any(): continue
        d = dy[ok]; h = hs[ok]; v = np.clip(d / h, 0, None); body = np.exp(-v / .30) * .95 + .34 * np.exp(-((v - .55) / .34) ** 2) + .10 * np.exp(-v); body *= sm(-.004, .016, d) * (1 - sm(1.4, 2.05, v))
        body = body + (1.65 * ln[ok] * np.exp(-((d - .011) / lw[ok]) ** 2) if line else 0)  # 아랫단의 밝은 선
        k = np.clip(v / 1.55 * 2047, 0, 2047).astype(int); q = pk[ok][:, None]; c = body[:, None] * (GREEN[k] * (1 - q) + PINK[k] * q)
        if line: c = c + (.36 * (.25 + .75 * ln[ok]) * np.exp(-((d + .009) / .0135) ** 2))[:, None] * np.array((1., .26, .66))  # 그 아래 분홍 테
        c = c * w[ok][:, None]; x = ((x0[ok] + lean[ok] * np.clip(d, 0, 1)) % 1) * W - .5; i = np.floor(x).astype(int); u = x - i
        for ch in range(3): img[r, :, ch] = np.bincount(i % W, c[:, ch] * (1 - u), W) + np.bincount((i + 1) % W, c[:, ch] * u, W)
    T = np.concatenate([img[:, -64:], img, img[:, :64]], 1).astype(np.float32); a = cv2.GaussianBlur(T, (0, 0), .7); b2 = cv2.GaussianBlur(T, (0, 0), sigmaX=2.6, sigmaY=1.5); k = sm(.18, .75, yy)[:, None, None].astype(np.float32)  # 위로 갈수록 흐릿하게
    return (a * (1 - k) + b2 * k)[:, 64:-64][::-1]
def comp(I, p=.72): m = I.max(-1, keepdims=True); return I * np.maximum(m, 1e-6) ** (p - 1)  # 밝은 줄과 옅은 막의 차이를 줄임
def wrap_blur(I, sx, sy): p = int(sx * 3) + 1; T = np.tile(I, (1, 3, 1)); return cv2.GaussianBlur(T, (0, 0), sigmaX=sx, sigmaY=sy, borderType=cv2.BORDER_CONSTANT)[:, I.shape[1]:2 * I.shape[1]]
def rgba(I, gain, top=.93):  # 색과 세기로 나눔. 맨 위 · 맨 아래는 0 으로
    I = I.astype(np.float32); m = I.max(-1, keepdims=True); a = 1 - np.exp(-gain * m); h = I.shape[0]; t = 1 - (np.arange(h) + .5) / h; a = a * ((1 - sm(top, .995, t)) * sm(0, .012, t))[:, None, None]
    d = (np.random.RandomState(3).rand(*a.shape) - .5) / 255; o = np.empty(I.shape[:2] + (4,), np.uint8); o[..., :3] = np.clip(I / np.maximum(m, 1e-6) * 255 + .5, 0, 255)[..., ::-1]; o[..., 3:] = np.clip((a + d * (a > .002)) * 255 + .5, 0, 255); return o
def save(n, o, turn=True): cv2.imwrite(f"{OUT}/{n}.png", cv2.rotate(o, cv2.ROTATE_90_CLOCKWISE) if turn else o)  # 길이 = 아래로, 커튼 아랫단 = 왼쪽
def vivid(I, k=1.35): g = I.mean(-1, keepdims=True); return np.clip(g + (I - g) * k, 0, None)
def frame(k): return vivid(comp(sheet(11, k / K, 1., .60, 1., .125, .30)) + comp(sheet(16, k / K, .8, .70, 1., .235, .55, .004, .5)) * .46)


def crown(n=1024):  # 머리 위: 빛기둥들이 한 점으로 모이는 왕관. 가운데 자홍 → 보라 → 파랑 → 청록 → 풀빛, 바깥은 풀어짐
    y, x = np.mgrid[0:n, 0:n].astype(np.float32); x = (x + .5) / n * 2 - 1; y = (y + .5) / n * 2 - 1; r = np.hypot(x, y); q = (np.arctan2(y, x) / TAU) % 1; o = np.zeros((n, n, 3), np.float32)
    for seed, amp, tw in ((3, 1., .035), (8, .75, -.06), (21, .55, .10)):
        A = ((q + tw * (1 - r)) % 1).ravel(); f = st(fbm(34, 1, seed, A, 0, 3)).reshape(n, n); g = st(fbm(8, 1, seed + 40, A, 0)).reshape(n, n); L = .62 + .40 * st(fbm(15, 1, seed + 80, A, 0)).reshape(n, n); v = r / L
        body = (f ** 2.2 + .10) * (.30 + 1.0 * g ** 1.2) * (1 - sm(.35, 1.02, v)) * sm(.0, .16, r) * (.55 + .9 * sm(.10, .55, r)); k = np.clip((1 - np.clip(v / .92, 0, 1)) * 2047, 0, 2047).astype(int); o += amp * body[..., None] * GREEN[k]
    core = np.exp(-(r / .11) ** 2)[..., None] * np.array((.95, .55, 1.), np.float32) * .38; return vivid(cv2.GaussianBlur(o, (0, 0), 1.3) + core, 1.25) * (1 - sm(.80, .99, r))[..., None]
def floor(n=1024):  # 눈밭에 비친 오로라: 하늘의 커튼이 땅에 누운 듯한 휘어진 빛띠. 한쪽은 또렷하고 다른 쪽으로 풀빛 → 청록 → 보라로 길게 풀어짐. 가장자리는 0
    y, x = np.mgrid[0:n, 0:n].astype(np.float32); x = (x + .5) / n * 2 - 1; y = (y + .5) / n * 2 - 1; r = np.hypot(x, y); o = np.zeros((n, n, 3), np.float32); R = np.random.RandomState(7)
    for i in range(7):
        a = i * 2.399 + R.uniform(-.3, .3); t = x * np.cos(a) + y * np.sin(a); u = -x * np.sin(a) + y * np.cos(a); c = R.uniform(-.55, .30); p1, p2 = R.uniform(0, TAU, 2); t = t - c - .13 * np.sin(u * 3.1 + p1) - .055 * np.sin(u * 7.3 + p2); w = R.uniform(.20, .36)
        s_ = (u * .5 + .5); m = (.12 + .95 * st(fbm(5, 1, 50 + i, s_.ravel(), 0)).reshape(n, n) ** 1.5) * (.55 + .55 * st(fbm(44, 1, 70 + i, (s_ + .05 * np.sin(t * 4)).ravel(), 0)).reshape(n, n)); body = sm(-.035, .03, t) * np.exp(-np.clip(t, 0, None) / w * 1.7); k = np.clip(np.clip(t / w, 0, None) * .30 * 2047 + 230, 0, 2047).astype(int); o += (body * m)[..., None] * (PINK if i % 3 == 2 else GREEN)[k]
    return vivid(cv2.GaussianBlur(o, (0, 0), 5), 1.3) * (1 - sm(.50, .985, r))[..., None]
def over(o, bg=(38, 16, 22)): a = o[..., 3:].astype(np.float32) / 255; return np.clip(np.array(bg, np.float32) + o[..., :3] * a, 0, 255).astype(np.uint8)  # 미리보기: 밤하늘에 더함


if __name__ == "__main__":
    OUT = sys.argv[1]; os.makedirs(OUT, exist_ok=True); WHICH = sys.argv[2].split(",") if len(sys.argv) > 2 else ["fold", "glow", "crown", "floor"]
    if "fold" in WHICH:
        from multiprocessing import Pool
        with Pool(2) as p: F = p.map(frame, range(K))
        for k, I in enumerate(F): save(f"f3_fold_{k}", rgba(I, 2.4))
        cv2.imwrite(f"{OUT}/fold.jpg", np.vstack([over(rgba(F[k], 2.4)) for k in (0, 3, 6)]), [1, 93])
    if "glow" in WHICH:
        I = frame(0); I = np.concatenate([I, np.zeros((150, W, 3), np.float32)], 0); g = wrap_blur(I, 46, 40) * 1.2 + wrap_blur(I, 90, 80); o = rgba(cv2.resize(g, (512, 256), interpolation=cv2.INTER_AREA), 1.5, .60); save("f3_glow", o); cv2.imwrite(f"{OUT}/glow.jpg", over(o), [1, 93])
    if "crown" in WHICH: I = crown(); m = I.max(-1, keepdims=True); o = np.dstack([np.clip(I / np.maximum(m, 1e-6) * 255, 0, 255)[..., ::-1], np.clip((1 - np.exp(-1.7 * m)) * 255 + .5, 0, 255)]).astype(np.uint8); save("f3_crown", o, False); cv2.imwrite(f"{OUT}/crown.jpg", over(o), [1, 93])
    if "floor" in WHICH: I = floor(); m = I.max(-1, keepdims=True); o = np.dstack([np.clip(I / np.maximum(m, 1e-6) * 255, 0, 255)[..., ::-1], np.clip((1 - np.exp(-.9 * m)) * 255 + .5, 0, 255)]).astype(np.uint8); save("f3_floor", o, False); cv2.imwrite(f"{OUT}/floor.jpg", over(o, (120, 100, 90)), [1, 93])
    print("ok")
