"""기본 탐험가 옷(12-23 피드백 3차) — 클래식 셔츠·바지 틀(585x559)에 직접 그림. 갑옷 아래에 늘 입는다.
몸통 네 면(오른쪽·앞·왼쪽·뒤)과 팔다리 네 면을 한 줄로 이어 그린 뒤 잘라 넣는다 → 허리띠·솔기가 모서리에서 안 끊김.
천 색(C)과 두께(H)를 따로 쌓고, 두께에서 빛·그늘을 뽑아 접힘·가죽 두께가 보이게 한다.
실행: python3 tools/explorer_clothes.py <출력 폴더>  → <벌>_shirt.png · <벌>_pants.png (1170x1118)
"""
import sys, os, math
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

K = 4  # 그리는 배율
OUT_K = 2
rng = np.random.default_rng(7)


def blur(a, r):
    if r <= 0:
        return a
    mn, mx = float(a.min()), float(a.max())
    if mx - mn < 1e-6:
        return a
    # 16비트 정밀도로 흐리기(PIL 의 F 모드는 GaussianBlur 를 못 함 → 상자 흐림 세 번)
    out = a.astype(np.float32)
    k = max(1, int(round(r)))
    for _ in range(3):
        for ax in (0, 1):
            pad = [(k, k) if i == ax else (0, 0) for i in range(2)]
            p = np.pad(out, pad, mode="wrap" if ax == 1 else "edge")
            c = np.cumsum(p, axis=ax)
            z = np.zeros_like(np.take(c, [0], axis=ax))
            c = np.concatenate([z, c], axis=ax)
            n = 2 * k + 1
            hi = np.take(c, range(n, c.shape[ax]), axis=ax)
            lo = np.take(c, range(0, c.shape[ax] - n), axis=ax)
            out = (hi - lo) / n
    return out


def noise(h, w, sx, sy, seed):
    r = np.random.default_rng(seed)
    gh, gw = max(2, int(h / sy)), max(2, int(w / sx))
    g = r.random((gh, gw)).astype(np.float32)
    im = Image.fromarray((g * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC)
    a = np.asarray(im, np.float32) / 255
    # 가로로 이어지게
    m = max(8, w // 12)
    t = np.linspace(0, 1, m)[None, :]
    a = a.copy()
    a[:, -m:] = a[:, -m:] * (1 - t) + a[:, :m][:, ::-1] * t
    return a - a.mean()


class Strip:
    """옆으로 이어진 한 줄(몸통이나 팔다리)"""

    def __init__(s, w, h, seed):
        s.w, s.h, s.seed = w * K, h * K, seed
        s.C = np.zeros((s.h, s.w, 3), np.float32)
        s.H = np.zeros((s.h, s.w), np.float32)
        s.A = np.ones((s.h, s.w), np.float32)
        s.n = 0

    def mask(s, draw, soft=.8):
        im = Image.new("L", (s.w, s.h), 0)
        d = ImageDraw.Draw(im)
        draw(d)
        return blur(np.asarray(im, np.float32) / 255, soft) if soft else np.asarray(im, np.float32) / 255

    def lay(s, m, color, thick=0., grain=.06, folds=0., fold_dir="v", cover=1., flat=0.):
        """한 겹: m 자리에 color 천을 thick 두께로"""
        s.n += 1
        sd = s.seed * 100 + s.n
        c = np.array(color, np.float32) / 255
        t = 1 + grain * 1.6 * noise(s.h, s.w, 26, 18, sd) + grain * 1.3 * noise(s.h, s.w, 7, 5, sd + 1)
        s.C = s.C * (1 - m[..., None] * cover) + (c[None, None, :] * t[..., None]) * m[..., None] * cover
        s.H = s.H * (1 - flat * m) + thick * m  # flat = 밑에 있던 골을 덮어 버림
        if folds:
            if fold_dir == "v":
                f = noise(s.h, s.w, 46, 260, sd + 2) * .8 + noise(s.h, s.w, 90, 120, sd + 3)
            elif fold_dir == "h":
                f = noise(s.h, s.w, 210, 34, sd + 2) * .9 + noise(s.h, s.w, 90, 60, sd + 3) * .7
            else:
                f = noise(s.h, s.w, 90, 70, sd + 2) + noise(s.h, s.w, 40, 60, sd + 3) * .6
            s.H = s.H + blur(f, 3) * folds * m
        return m

    def groove(s, draw, depth=1.2, soft=1.0, dark=.25):
        m = s.mask(draw, soft)
        s.H = s.H - depth * m
        s.C = s.C * (1 - dark * m[..., None])

    def stitch(s, pts, color, closed=False, step=9, on=5, w=2):
        """점선 바늘땀"""
        P = pts + ([pts[0]] if closed else [])

        def dr(d):
            carry = 0
            for (x0, y0), (x1, y1) in zip(P, P[1:]):
                L = math.hypot(x1 - x0, y1 - y0)
                if L < 1e-3:
                    continue
                t = -carry
                while t < L:
                    a, b = max(t, 0), min(t + on, L)
                    if b > a:
                        d.line([(x0 + (x1 - x0) * a / L, y0 + (y1 - y0) * a / L), (x0 + (x1 - x0) * b / L, y0 + (y1 - y0) * b / L)], fill=255, width=w)
                    t += step
                carry = (L + carry) % step
        m = s.mask(dr, .6)
        c = np.array(color, np.float32) / 255
        s.C = s.C * (1 - .8 * m[..., None]) + c * .8 * m[..., None]
        s.H = s.H + .8 * m

    def finish(s, faces, light=1.0):
        """faces = 면 경계 x(배율 전). 두께 → 빛·그늘"""
        H = s.H
        gx = np.roll(H, -1, 1) - np.roll(H, 1, 1)
        gy = np.zeros_like(H)
        gy[1:-1] = H[2:] - H[:-2]
        gx, gy = blur(gx, 1.2), blur(gy, 1.2)
        sh = 1 + (-.10 * gx + .17 * gy) * light  # 위·왼쪽에서 오는 빛
        sh = np.clip(sh, .52, 1.42)
        ao = np.clip(blur(H, 9) - H, 0, 6)
        ao2 = np.clip(blur(H, 26) - H, 0, 8)
        sh *= 1 - np.clip(.075 * ao + .035 * ao2, 0, .5)
        ramp = np.linspace(1.08, .86, s.h)[:, None]  # 위는 밝고 아래는 어둡게
        sh = sh * ramp
        for x in faces:  # 면 모서리를 살짝 어둡게 — 네모 몸이 둥글어 보인다
            d = np.abs(np.arange(s.w) - x * K).astype(np.float32)
            d = np.minimum(d, s.w - d)
            sh = sh * (1 - .20 * np.exp(-(d / (9 * K)) ** 2))[None, :]
        C = np.clip(s.C * sh[..., None], 0, 1)
        # 그늘은 살짝 차갑게, 밝은 곳은 따뜻하게
        k = np.clip(sh - .95, -.4, .4)[..., None]
        C = np.clip(C * (1 + k * np.array([.10, .02, -.12], np.float32)), 0, 1)
        rgba = np.concatenate([C, s.A[..., None]], 2)
        im = Image.fromarray((rgba * 255).astype(np.uint8), "RGBA")
        return im.resize((s.w * OUT_K // K, s.h * OUT_K // K), Image.LANCZOS)


def rr(d, x0, y0, x1, y1, r, f=255):
    d.rounded_rectangle([x0, y0, x1, y1], r, fill=f)


# 12-23 마을 등불이 붉어서 붉은 기를 뺌: 소매(누런 삼베)는 맨살처럼, 가죽은 새빨갛게 보였다 → 소매는 푸른 잿빛, 가죽은 덜 붉게
LEATHER, LEATHER_D, STRAP = (104, 82, 60), (72, 57, 43), (58, 45, 35)
METAL = (168, 152, 118)


def buckle(s, cx, cy, w, h, metal=METAL):
    m = s.mask(lambda d: (rr(d, cx - w / 2, cy - h / 2, cx + w / 2, cy + h / 2, 7), rr(d, cx - w / 2 + 9, cy - h / 2 + 9, cx + w / 2 - 9, cy + h / 2 - 9, 3, 0)), .7)
    s.lay(m, metal, 4, .03)
    s.lay(s.mask(lambda d: rr(d, cx - 3, cy - h / 2 + 4, cx + 3 + 18, cy - h / 2 + 4 + h - 8, 2) if False else rr(d, cx - 4, cy - 4, cx + w / 2 - 2, cy + 4, 3), .6), metal, 2.5, .03)


def belt(s, y0, y1, color=STRAP, cx=None):
    s.lay(s.mask(lambda d: d.rectangle([0, y0, s.w, y1], fill=255), .8), color, 8, .07, flat=.7)
    for y in (y0 + 7, y1 - 7):
        s.stitch([(0, y), (s.w, y)], (138, 104, 70), step=12, on=7, w=2)
    if cx is not None:
        buckle(s, cx, (y0 + y1) / 2, 62, (y1 - y0) + 18)


def pouch(s, x, y, w, h, color=LEATHER):
    s.lay(s.mask(lambda d: rr(d, x, y, x + w, y + h, 14), .9), color, 7, .08)
    s.lay(s.mask(lambda d: (rr(d, x - 3, y - 4, x + w + 3, y + h * .52, 12)), .9), tuple(int(v * .86) for v in color), 4, .08)
    s.stitch([(x + 6, y + h * .52 - 8), (x + w - 6, y + h * .52 - 8)], (150, 112, 76), step=10, on=6)
    s.lay(s.mask(lambda d: d.ellipse([x + w / 2 - 7, y + h * .52 - 12, x + w / 2 + 7, y + h * .52 + 2], fill=255), .6), METAL, 3, .03)


# 몸통 한 줄: 오른쪽 64 · 앞 128 · 왼쪽 64 · 뒤 128 (배율 K)
TW, TH = 384, 128
F0, F1, L1, B1 = 64 * K, 192 * K, 256 * K, 384 * K
FC, BC = 128 * K, 320 * K


def armholes(d, f=0, ry=150, rx=104):
    for cx in (32 * K, 224 * K):
        d.ellipse([cx - rx, -ry * .55, cx + rx, ry], fill=f)


def torso_vest():
    """가 — 삼베 셔츠 + 가죽 조끼(앞 끈) + 허리띠 · 주머니"""
    s = Strip(TW, TH, 11)
    full = np.ones((s.h, s.w), np.float32)
    s.lay(full, (134, 150, 152), 0, .05, folds=9)
    # 목: 셔츠 트임
    s.lay(s.mask(lambda d: d.polygon([(FC - 62, 0), (FC + 62, 0), (FC, 118)], fill=255), 1), (70, 66, 64), -5, .05)
    for sg in (-1, 1):
        s.lay(s.mask(lambda d: d.polygon([(FC + sg * 62, 0), (FC + sg * 108, 0), (FC + sg * 60, 92), (FC + sg * 6, 126), (FC, 116)], fill=255), 1), (150, 166, 167), 4, .05, folds=2)

    def vest(d):
        d.rectangle([0, 0, s.w, s.h * .80], fill=255)
        d.polygon([(FC - 150, s.h * .80), (FC - 4, s.h * .80), (FC - 26, s.h * .90)], fill=255)
        d.polygon([(FC + 150, s.h * .80), (FC + 4, s.h * .80), (FC + 26, s.h * .90)], fill=255)
        d.polygon([(FC - 128, 0), (FC + 128, 0), (FC + 26, 190), (FC + 15, s.h), (FC - 15, s.h), (FC - 26, 190)], fill=0)
        armholes(d)
    m = s.mask(vest, 1.2)
    s.lay(m, LEATHER, 8, .10, folds=6, fold_dir="x")
    # 조끼 가장자리 감침
    edgeL = [(FC - 134, 2), (FC - 34, 190), (FC - 22, s.h * .78)]
    edgeR = [(FC + 134, 2), (FC + 34, 190), (FC + 22, s.h * .78)]
    for e in (edgeL, edgeR):
        s.stitch(e, (176, 132, 88), step=13, on=8, w=3)
    # 등: 가운데 솔기 · 어깨 덧댐
    s.groove(lambda d: d.line([(BC, 0), (BC, s.h * .8)], fill=255, width=4), 3)
    s.stitch([(BC - 12, 0), (BC - 12, s.h * .78)], (160, 118, 78), step=13, on=8, w=2)
    s.stitch([(BC + 12, 0), (BC + 12, s.h * .78)], (160, 118, 78), step=13, on=8, w=2)
    yoke = s.mask(lambda d: d.polygon([(BC - 170, 0), (BC + 170, 0), (BC + 150, 96), (BC, 128), (BC - 150, 96)], fill=255), 1)
    s.lay(yoke, LEATHER_D, 5, .09, folds=3)
    s.stitch([(BC - 150, 84), (BC, 116), (BC + 150, 84)], (160, 118, 78), step=13, on=8, w=2)
    # 앞 끈
    for i in range(5):
        y = 208 + i * 34
        for a, b in (((FC - 32, y), (FC + 32, y + 26)), ((FC + 32, y), (FC - 32, y + 26))):
            s.lay(s.mask(lambda d: d.line([a, b], fill=255, width=8), .7), (196, 168, 120), 4, .04)
        for sg in (-1, 1):
            s.lay(s.mask(lambda d: d.ellipse([FC + sg * 36 - 7, y - 7, FC + sg * 36 + 7, y + 7], fill=255), .5), (52, 34, 24), 2, .02)
    # 가슴 주머니(왼쪽)
    s.lay(s.mask(lambda d: rr(d, FC + 92, 208, FC + 186, 296, 8), .8), tuple(int(v * 1.08) for v in LEATHER), 4, .08)
    s.lay(s.mask(lambda d: rr(d, FC + 88, 200, FC + 190, 236, 8), .8), LEATHER_D, 4, .08)
    s.stitch([(FC + 98, 230), (FC + 182, 230)], (176, 132, 88), step=11, on=7)
    belt(s, 388, 434, cx=FC)
    pouch(s, F1 + 40, 396, 118, 100)
    pouch(s, F0 - 150, 402, 84, 82, LEATHER_D)
    return s


def torso_ranger():
    """나 — 이끼색 긴 웃옷 + 두른 목도리 + 어깨에서 허리로 멘 가죽끈"""
    s = Strip(TW, TH, 23)
    full = np.ones((s.h, s.w), np.float32)
    G = (84, 92, 62)
    s.lay(full, G, 0, .07, folds=11)
    s.groove(lambda d: d.line([(FC, 90), (FC, 392)], fill=255, width=5), 3)
    for i in range(4):  # 나무 단추
        y = 176 + i * 58
        s.lay(s.mask(lambda d: rr(d, FC - 16, y - 6, FC + 16, y + 6, 6), .6), (150, 112, 70), 4, .06)
        s.stitch([(FC - 34, y), (FC - 16, y)], (52, 50, 36), step=40, on=30, w=4)
    for x in (F0 + 40, F1 - 40, L1 + 40, B1 - 40):  # 앞판·등판 이음
        s.groove(lambda d: d.line([(x, 60), (x + (10 if x < FC else -10), s.h)], fill=255, width=3), 2, dark=.15)
    # 밑단 트임
    s.lay(s.mask(lambda d: d.rectangle([0, s.h - 26, s.w, s.h], fill=255), 1), (66, 72, 48), 3, .06)
    s.stitch([(0, s.h - 32), (s.w, s.h - 32)], (146, 146, 104), step=14, on=8)
    # 어깨끈: 앞은 왼쪽 어깨 → 오른쪽 허리, 뒤도 이어지게
    st = lambda d: (d.line([(F1 - 60, -10), (F0 + 20, 410)], fill=255, width=46), d.line([(L1 + 60, -10), (B1 - 20, 410)], fill=255, width=46))
    s.lay(s.mask(st, .9), LEATHER, 7, .09)
    for o in (-15, 15):
        s.stitch([(F1 - 60 + o, -10), (F0 + 20 + o, 410)], (170, 128, 86), step=13, on=8)
        s.stitch([(L1 + 60 + o, -10), (B1 - 20 + o, 410)], (170, 128, 86), step=13, on=8)
    buckle(s, FC + 24, 176, 58, 58)
    # 목도리
    sc = (134, 62, 44)
    s.lay(s.mask(lambda d: (d.rectangle([0, 0, s.w, 44], fill=255), d.polygon([(FC - 210, 0), (FC + 210, 0), (FC + 120, 92), (FC - 10, 140), (FC - 140, 84)], fill=255), d.polygon([(BC - 200, 0), (BC + 200, 0), (BC + 90, 74), (BC - 90, 74)], fill=255)), 1.4), sc, 9, .07, folds=9, fold_dir="h")
    s.lay(s.mask(lambda d: d.polygon([(FC - 96, 84), (FC - 40, 74), (FC - 52, 236), (FC - 118, 226)], fill=255), 1.2), tuple(int(v * .92) for v in sc), 7, .07, folds=7)
    for i in range(6):
        x = FC - 116 + i * 12
        s.groove(lambda d: d.line([(x, 212), (x - 2, 238)], fill=255, width=3), 2)
    belt(s, 384, 430, cx=FC + 70)
    pouch(s, F1 + 60, 392, 120, 96)
    pouch(s, BC - 60, 392, 120, 92, LEATHER_D)
    return s


def torso_gambeson():
    """다 — 누빈 겉옷(쥐색 남빛) + 가죽 어깨 덧댐 + 넓은 허리띠 둘"""
    s = Strip(TW, TH, 37)
    full = np.ones((s.h, s.w), np.float32)
    N = (74, 80, 98)
    s.lay(full, N, 0, .06, folds=5)
    # 세로 누빔: 볼록한 골
    x = np.arange(s.w)[None, :]
    P = 32
    rib = np.abs(np.sin(math.pi * x / P)) ** .6
    s.H += rib * 7
    s.C *= (.86 + .14 * rib)[..., None]
    for y in (150, 300):
        s.groove(lambda d: d.line([(0, y), (s.w, y)], fill=255, width=4), 4)
    # 앞 여밈: 비스듬한 덮개
    fl = s.mask(lambda d: d.polygon([(FC + 60, 0), (F1 + 0, 0), (F1, 392), (FC + 26, 392)], fill=255) if False else d.polygon([(FC + 34, 40), (FC + 74, 40), (FC + 54, 396), (FC + 14, 396)], fill=255), 1)
    s.lay(fl, (58, 62, 78), 6, .06)
    for i in range(5):
        y = 92 + i * 62
        s.lay(s.mask(lambda d: rr(d, FC - 14, y - 8, FC + 76, y + 8, 6), .7), LEATHER_D, 5, .07)
        s.lay(s.mask(lambda d: d.ellipse([FC - 12, y - 7, FC + 2, y + 7], fill=255), .5), METAL, 3, .02)
    # 가죽 어깨·깃
    sh = lambda d: (d.rectangle([0, 0, s.w, 34], fill=255), d.polygon([(F0 - 20, 0), (F0 + 170, 0), (F0 + 120, 104), (F0 - 20, 124)], fill=255), d.polygon([(F1 + 20, 0), (F1 - 170, 0), (F1 - 120, 104), (F1 + 20, 124)], fill=255),
                    d.polygon([(L1 - 20, 0), (L1 + 170, 0), (L1 + 120, 104), (L1 - 20, 124)], fill=255), d.polygon([(B1, 0), (B1 - 170, 0), (B1 - 120, 104), (B1, 124)], fill=255), d.rectangle([0, 0, F0, 112], fill=255), d.rectangle([F1, 0, L1, 112], fill=255))
    s.lay(s.mask(sh, 1.2), LEATHER, 14, .09, folds=4, fold_dir="x", flat=.92)
    for a, b in ((F0, 1), (F1, -1), (L1, 1), (B1, -1)):
        s.stitch([(a + b * 108, 92), (a, 110)], (176, 132, 88), step=13, on=8)
        s.lay(s.mask(lambda d: d.ellipse([a + b * 100 - 8, 70, a + b * 100 + 8, 86], fill=255), .5), METAL, 4, .02)
    # 깃 안쪽 붉은 천
    s.lay(s.mask(lambda d: d.polygon([(FC - 70, 0), (FC + 70, 0), (FC + 20, 56), (FC - 20, 56)], fill=255), 1), (120, 48, 40), 3, .06, folds=5, fold_dir="h")
    belt(s, 352, 388, LEATHER_D)
    belt(s, 396, 444, cx=FC)
    pouch(s, F0 - 150, 402, 108, 96)
    pouch(s, F1 + 70, 404, 96, 90, LEATHER_D)
    return s


# 팔 한 줄(오른팔 순서 L B R F, 왼팔 순서 F L B R — 옆면 넷 각 64)
AW, AH = 256, 128


def arm(kind, front):
    """front = 앞면이 시작하는 칸(0~3)"""
    s = Strip(AW, AH, {"vest": 51, "ranger": 61, "gambeson": 71}[kind] + front)
    fx = front * 64 * K
    full = np.ones((s.h, s.w), np.float32)
    yb = lambda a, b: (lambda d: d.rectangle([0, a, s.w, b], fill=255))
    if kind == "vest":  # 걷어 올린 소매 · 맨팔 · 손목 가죽
        s.lay(full, (134, 150, 152), 0, .05, folds=12, fold_dir="x")
        s.lay(s.mask(yb(196, 246), 1.5), (150, 166, 167), 8, .05, folds=7, fold_dir="h")
        s.lay(s.mask(yb(222, 250), 1.2), (126, 142, 144), 4, .05, folds=5, fold_dir="h")
        s.lay(s.mask(yb(318, 392), 1), LEATHER, 0, .09, folds=4)
        s.H[318:392] += 5
        s.stitch([(0, 328), (s.w, 328)], (176, 132, 88), step=12, on=7)
        s.stitch([(0, 382), (s.w, 382)], (176, 132, 88), step=12, on=7)
        for i in range(3):
            y = 338 + i * 15
            s.lay(s.mask(lambda d: d.line([(fx + 96, y), (fx + 160, y + 10)], fill=255, width=6), .6), (196, 168, 120), 3, .03)
        s.A[252:318] = 0
        s.A[392:] = 0
    elif kind == "ranger":  # 긴 소매 · 팔뚝 가죽
        s.lay(full, (84, 92, 62), 0, .07, folds=12, fold_dir="x")
        s.lay(s.mask(yb(222, 396), 1), LEATHER, 7, .09, folds=4, fold_dir="x")
        for y in (232, 386):
            s.stitch([(0, y), (s.w, y)], (170, 128, 86), step=12, on=7)
        for y in (262, 306, 350):
            s.lay(s.mask(yb(y, y + 16), .8), STRAP, 5, .06)
            buckle(s, fx + 128, y + 8, 30, 28)
        s.A[400:] = 0
    else:  # 누빈 소매 · 손등 천
        s.lay(full, (74, 80, 98), 0, .06, folds=5)
        yy = np.arange(s.h)[:, None]
        rib = np.abs(np.sin(math.pi * yy / 40)) ** .6
        s.H += rib * 7
        s.C *= (.86 + .14 * rib)[..., None]
        s.lay(s.mask(yb(0, 74), 1.2), LEATHER, 14, .09, folds=4, flat=.92)
        s.stitch([(0, 64), (s.w, 64)], (176, 132, 88), step=12, on=7)
        s.lay(s.mask(yb(300, 408), 1), (146, 132, 108), 10, .06, folds=6, fold_dir="h", flat=.9)
        for i in range(5):
            y = 306 + i * 20
            s.groove(lambda d: d.line([(0, y), (s.w, y + 12)], fill=255, width=4), 3, dark=.2)
        s.A[412:] = 0
    return s


def leg(kind, front):
    s = Strip(AW, AH, {"vest": 81, "ranger": 91, "gambeson": 101}[kind] + front)
    fx = front * 64 * K
    full = np.ones((s.h, s.w), np.float32)
    col = {"vest": (80, 80, 76), "ranger": (74, 66, 58), "gambeson": (56, 52, 54)}[kind]
    s.lay(full, col, 0, .07, folds=11)
    s.H += blur(noise(s.h, s.w, 200, 30, s.seed), 4) * 9 * np.exp(-((np.arange(s.h) - 236) / 46.) ** 2)[:, None]  # 무릎 주름
    for i in range(4):
        x = i * 64 * K
        if (i - front) % 2 == 1:  # 옆 솔기
            s.groove(lambda d: d.line([(x + 128, 0), (x + 128, s.h)], fill=255, width=4), 3)
            s.stitch([(x + 138, 0), (x + 138, s.h)], tuple(min(255, int(v * 1.6)) for v in col), step=13, on=7)
    if kind != "ranger":  # 무릎 덧댐
        s.lay(s.mask(lambda d: rr(d, fx + 44, 176, fx + 212, 276, 16), 1), LEATHER_D if kind == "vest" else (74, 70, 72), 5, .08, folds=3)
        s.stitch([(fx + 56, 188), (fx + 200, 188), (fx + 200, 264), (fx + 56, 264)], (160, 122, 84) if kind == "vest" else (130, 124, 122), closed=True, step=12, on=7)
    top = {"vest": 316, "ranger": 268, "gambeson": 330}[kind]
    boot = {"vest": (86, 68, 52), "ranger": (80, 63, 49), "gambeson": (58, 44, 38)}[kind]
    s.lay(s.mask(lambda d: d.rectangle([0, top, s.w, s.h], fill=255), 1), boot, 9, .10, folds=6, fold_dir="h")
    cuff = tuple(int(v * 1.18) for v in boot)
    s.lay(s.mask(lambda d: d.rectangle([0, top - 6, s.w, top + 40], fill=255), 1.4), cuff, 8, .09, folds=4, fold_dir="h")
    s.stitch([(0, top + 32), (s.w, top + 32)], (170, 128, 86), step=12, on=7)
    s.lay(s.mask(lambda d: rr(d, fx + 92, top + 44, fx + 164, 470, 8), 1), tuple(int(v * .8) for v in boot), -3, .06)  # 혀
    n = int((456 - top - 50) / 24)
    for i in range(max(2, n)):
        y = top + 56 + i * 24
        for a, b in (((fx + 92, y), (fx + 164, y + 15)), ((fx + 164, y), (fx + 92, y + 15))):
            s.lay(s.mask(lambda d: d.line([a, b], fill=255, width=6), .6), (186, 158, 112), 3, .03)
    if kind == "ranger":
        for y in (top + 70, top + 150):
            s.lay(s.mask(lambda d: d.rectangle([0, y, s.w, y + 18], fill=255), .8), STRAP, 5, .06)
            buckle(s, (fx + 64 * K + 128) % s.w, y + 9, 34, 32)
    s.lay(s.mask(lambda d: d.rectangle([0, s.h - 26, s.w, s.h], fill=255), .8), (38, 29, 24), 5, .05)  # 밑창
    s.groove(lambda d: d.line([(0, s.h - 27), (s.w, s.h - 27)], fill=255, width=3), 2)
    return s


def put(img, im, x, y):
    img.paste(im, (int(x * OUT_K), int(y * OUT_K)))


def cap(img, src, box, col=None, clear=False):
    """위·아래 뚜껑 면: 이웃 면 끝 색으로"""
    x, y, w, h = [int(v * OUT_K) for v in box]
    if clear:
        return
    a = np.asarray(img.crop([int(v * OUT_K) for v in src]).convert("RGB"), np.float32)
    c = a.reshape(-1, 3).mean(0) * .92 if col is None else np.array(col, np.float32)
    n = noise(h, w, 18, 14, x + y)
    out = np.clip(c[None, None, :] * (1 + .16 * n[..., None]), 0, 255).astype(np.uint8)
    img.paste(Image.fromarray(out), (x, y))


def shirt(torso, kind):
    img = Image.new("RGBA", (585 * OUT_K, 559 * OUT_K), (0, 0, 0, 0))
    t = torso().finish([0, 64, 192, 256])
    cut = lambda im, x, w: im.crop((int(x * OUT_K), 0, int((x + w) * OUT_K), im.height))
    for x, sx, w in ((165, 0, 64), (231, 64, 128), (361, 192, 64), (427, 256, 128)):
        put(img, cut(t, sx, w), x, 74)
    cap(img, (231, 74, 359, 82), (231, 8, 128, 64))
    cap(img, (231, 194, 359, 202), (231, 204, 128, 64))
    for xs, front, up in (((19, 85, 151, 217), 3, 217), ((308, 374, 440, 506), 0, 308)):
        a = arm(kind, front).finish([0, 64, 128, 192])
        for i, x in enumerate(xs):
            put(img, cut(a, i * 64, 64), x, 355)
        cap(img, (xs[0], 355, xs[0] + 64, 363), (up, 289, 64, 64))
    return img


def pants(torso, kind):
    img = Image.new("RGBA", (585 * OUT_K, 559 * OUT_K), (0, 0, 0, 0))
    cut = lambda im, x, w: im.crop((int(x * OUT_K), 0, int((x + w) * OUT_K), im.height))
    for xs, front, up in (((19, 85, 151, 217), 3, 217), ((308, 374, 440, 506), 0, 308)):
        a = leg(kind, front).finish([0, 64, 128, 192])
        for i, x in enumerate(xs):
            put(img, cut(a, i * 64, 64), x, 355)
        cap(img, (xs[0], 355, xs[0] + 64, 363), (up, 289, 64, 64))
        cap(img, (xs[0], 470, xs[0] + 64, 482), (up, 485, 64, 64), col=(40, 31, 26))
    # 셔츠가 덮지만, 셔츠 밑으로 비칠 일이 없게 골반도 바지 색
    c = np.asarray(img.crop((19 * OUT_K, 355 * OUT_K, 83 * OUT_K, 375 * OUT_K)).convert("RGB"), np.float32).reshape(-1, 3).mean(0)
    ImageDraw.Draw(img).rectangle([165 * OUT_K, 74 * OUT_K, 555 * OUT_K, 202 * OUT_K], fill=tuple(int(v) for v in c) + (255,))
    return img


SETS = {"vest": torso_vest, "ranger": torso_ranger, "gambeson": torso_gambeson}

if __name__ == "__main__":
    out = sys.argv[1] if len(sys.argv) > 1 else "/tmp/cloth"
    os.makedirs(out, exist_ok=True)
    only = sys.argv[2:] or list(SETS)
    for k in only:
        shirt(SETS[k], k).save(os.path.join(out, k + "_shirt.png"))
        pants(SETS[k], k).save(os.path.join(out, k + "_pants.png"))
        print(k)
