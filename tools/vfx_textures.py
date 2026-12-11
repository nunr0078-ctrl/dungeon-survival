# 이펙트용 그림 만들기 (12-11, 6.5-B 이펙트 2차) — numpy 로 전부 그린다(다시 만들 수 있게 씨앗 고정)
#   규칙(docs/VFX_GUIDE.md): 3단 평면색 · 그림 속에 조명·광택 없음 · 가장자리는 또렷하게(흐리지 않게)
#   색은 넣지 않는다 — 밝기 띠(속 1.0 / 가운데 0.62 / 끝 0.3)만 굽고, 로블록스에서 색(Color)·밝기(Brightness)로 물들인다
#   플립북: 4×4 16칸, 칸 256 → 1024. 칸 가장자리는 투명(옆 칸이 번지지 않게)
#   쓰기: python3 tools/vfx_textures.py [이름 ...]   → assets/vfx/<이름>.png + assets/vfx/_preview/<이름>.png
import math
import os
import sys

import cv2
import numpy as np

S = 256  # 플립북 한 칸
SS = 3  # 계단 없애려고 3배로 그린 뒤 줄임
OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "vfx")
CORE, MID, EDGE = 1.0, 0.62, 0.3


def smoothstep(a, b, x):
    t = np.clip((np.asarray(x, np.float32) - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def ease_out(x, p=3.0):
    x = float(np.clip(x, 0, 1))
    return 1 - (1 - x) ** p


def grid(size):
    a = ((np.arange(size) + 0.5) / size * 2 - 1).astype(np.float32)
    X, Y = np.meshgrid(a, a)
    return X, Y  # Y 는 아래가 +


def circles(X, Y, cs):
    m = np.zeros(X.shape, bool)
    for cx, cy, r in cs:
        if r > 0.004:
            m |= (X - cx) ** 2 + (Y - cy) ** 2 < r * r
    return m


def depth(mask):
    if not mask.any():
        return np.zeros(mask.shape, np.float32)
    return cv2.distanceTransform(mask.astype(np.uint8), cv2.DIST_L2, 3) / (mask.shape[0] / 2)


def noise1(n, cells, rng, periodic=True):
    """1차원 부드러운 노이즈(0~1). periodic 이면 끝과 처음이 이어진다."""
    g = rng.random(cells).astype(np.float32)
    x = np.arange(n) / n * cells
    i = np.floor(x).astype(int)
    f = x - i
    f = f * f * (3 - 2 * f)
    a = g[i % cells]
    b = g[(i + 1) % cells] if periodic else g[np.minimum(i + 1, cells - 1)]
    return a * (1 - f) + b * f


def noise2(h, w, cells, rng):
    g = rng.random((cells + 1, cells + 1)).astype(np.float32)
    return cv2.resize(g, (w, h), interpolation=cv2.INTER_CUBIC)


def fbm2(h, w, cells, rng, octaves=4):
    out = np.zeros((h, w), np.float32)
    amp, tot = 1.0, 0.0
    for o in range(octaves):
        out += noise2(h, w, cells * 2**o, rng) * amp
        tot += amp
        amp *= 0.5
    return out / tot


def finish(lum, alpha, size=S):
    """크게 그린 밝기·투명도를 칸 크기로 줄이고, 투명한 곳의 색을 가장자리 색으로 채운다(테두리 어두운 띠 방지)."""
    lum = lum.astype(np.float32)
    alpha = np.clip(alpha.astype(np.float32), 0, 1)
    pm = cv2.resize(lum * alpha, (size, size), interpolation=cv2.INTER_AREA)
    al = cv2.resize(alpha, (size, size), interpolation=cv2.INTER_AREA)
    l = np.where(al > 1e-3, pm / np.maximum(al, 1e-3), 0)
    m = (al > 0.02).astype(np.float32)
    bl = cv2.GaussianBlur(l * m, (0, 0), 3)
    bm = cv2.GaussianBlur(m, (0, 0), 3)
    fill = np.where(bm > 1e-3, bl / np.maximum(bm, 1e-3), 1.0)
    l = np.where(m > 0, l, fill)
    # 칸 가장자리 3픽셀은 투명
    edge = np.ones((size, size), np.float32)
    k = max(2, size // 85)
    edge[:k, :] = edge[-k:, :] = 0
    edge[:, :k] = edge[:, -k:] = 0
    return np.clip(l, 0, 1), np.clip(al * edge, 0, 1)


def to_rgba(l, a):
    g = (l * 255 + 0.5).astype(np.uint8)
    return np.dstack([g, g, g, (a * 255 + 0.5).astype(np.uint8)])


def sheet(frames, cols=4):
    rows = len(frames) // cols
    s = frames[0].shape[0]
    out = np.zeros((rows * s, cols * s, 4), np.uint8)
    for i, f in enumerate(frames):
        r, c = divmod(i, cols)
        out[r * s : (r + 1) * s, c * s : (c + 1) * s] = f
    return out


def save(name, img, tint=(255, 150, 60), bright=2.2, bg=28):
    os.makedirs(os.path.join(OUT, "_preview"), exist_ok=True)
    cv2.imwrite(os.path.join(OUT, name + ".png"), cv2.cvtColor(img, cv2.COLOR_RGBA2BGRA))
    # 미리보기: 어두운 바탕 위에 색·밝기를 입혀 로블록스에서 보일 모습을 흉내
    l = img[..., 0].astype(np.float32) / 255
    a = img[..., 3:4].astype(np.float32) / 255
    col = np.clip(l[..., None] * (np.array(tint, np.float32) / 255) * bright, 0, 1)
    pv = (bg / 255) * (1 - a) + col * a
    pv = (pv * 255).astype(np.uint8)
    h, w = pv.shape[:2]
    if max(h, w) > 1024:
        pv = cv2.resize(pv, (w // 2, h // 2), interpolation=cv2.INTER_AREA)
    cv2.imwrite(os.path.join(OUT, "_preview", name + ".png"), cv2.cvtColor(pv, cv2.COLOR_RGB2BGR))
    print("saved", name, img.shape)


def bands(mask, d, core_t, mid_t):
    lum = np.full(mask.shape, EDGE, np.float32)
    lum[d > mid_t] = MID
    lum[d > core_t] = CORE
    return lum, mask.astype(np.float32)


# ---------------------------------------------------------------- 가시 별(타격·에너지 폭발)
def spikes_mask(X, Y, sp, a_in, b_out, wk):
    """sp: (각도, 길이, 폭). 가시는 안쪽 a_in*길이 에서 바깥 b_out*길이 까지, 폭은 wk 배."""
    m = np.zeros(X.shape, bool)
    for ang, L, w in sp:
        dx, dy = math.cos(ang), math.sin(ang)
        u = X * dx + Y * dy
        v = np.abs(-X * dy + Y * dx)
        u0, u1 = a_in * L, b_out * L
        if u1 - u0 < 0.02:
            continue
        s = (u - u0) / (u1 - u0)
        prof = np.where(s < 0.28, s / 0.28, (1 - s) / 0.72) * w * wk
        m |= (s > 0) & (s < 1) & (v < prof)
    return m


def gen_burst_star(seed=7):
    rng = np.random.default_rng(seed)
    X, Y = grid(S * SS)
    K = 11
    base = np.arange(K) / K * math.tau + rng.uniform(-0.2, 0.2, K)
    sp = [(base[i], rng.uniform(0.55, 0.93), rng.uniform(0.07, 0.13)) for i in range(K)]
    small = [(rng.uniform(0, math.tau), rng.uniform(0.3, 0.55), rng.uniform(0.04, 0.07)) for _ in range(7)]
    frames = []
    for i in range(16):
        t = i / 15
        grow = min(1.0, 0.55 + t / 0.12 * 0.45)
        a_in = 0.92 * float(smoothstep(0.1, 1.0, t))
        wk = (1 - t) ** 1.15
        m = spikes_mask(X, Y, sp, a_in, grow + 0.06 * t, wk)
        m |= spikes_mask(X, Y, small, 0.95 * float(smoothstep(0.05, 0.7, t)), grow, (1 - min(1, t / 0.75)) ** 1.2)
        cr = 0.3 * (1 - float(smoothstep(0.0, 0.4, t)))
        m |= X * X + Y * Y < cr * cr
        d = depth(m)
        lum, al = bands(m, d, 0.012, 0.004)
        frames.append(to_rgba(*finish(lum, al)))
    save("burst_star", sheet(frames), tint=(255, 235, 200), bright=1.6)


# ---------------------------------------------------------------- 폭발(뭉게 덩이 + 속에서부터 구멍)
def gen_boom(name="boom", seed=3, n=24, ragged=0.0):
    rng = np.random.default_rng(seed)
    X, Y = grid(S * SS)
    ang = np.arange(n) / n * math.tau + rng.uniform(-0.25, 0.25, n)
    dist = rng.uniform(0.22, 0.6, n)
    rad = rng.uniform(0.16, 0.29, n)
    fade0 = rng.uniform(0.42, 0.82, n)
    # 가운데 큰 덩이
    cn = 6
    cang = rng.uniform(0, math.tau, cn)
    cdist = rng.uniform(0.0, 0.16, cn)
    crad = rng.uniform(0.28, 0.4, cn)
    cfade = rng.uniform(0.3, 0.6, cn)
    hn = 13
    hang = rng.uniform(0, math.tau, hn)
    hdist = rng.uniform(0.0, 0.5, hn) ** 0.8 * 0.62
    hstart = np.sort(rng.uniform(0.22, 0.7, hn))
    hgrow = rng.uniform(0.2, 0.42, hn)
    sp = [(a, rng.uniform(0.6, 0.95), rng.uniform(0.09, 0.16)) for a in np.arange(9) / 9 * math.tau + rng.uniform(-0.3, 0.3, 9)]
    wob = fbm2(S * SS, S * SS, 5, rng, 3) - 0.5
    frames = []
    for i in range(16):
        t = i / 15
        e = ease_out(t / 0.36, 3)
        drift = 1 + 0.13 * t
        cs = []
        for k in range(n):
            sh = 1 - float(smoothstep(fade0[k], 1.0, t))
            r = rad[k] * (0.3 + 0.7 * e) * sh
            dd = dist[k] * e * drift
            cs.append((math.cos(ang[k]) * dd, math.sin(ang[k]) * dd, r))
        for k in range(cn):
            sh = 1 - float(smoothstep(cfade[k], 0.95, t))
            cs.append((math.cos(cang[k]) * cdist[k], math.sin(cang[k]) * cdist[k], crad[k] * (0.35 + 0.65 * e) * sh))
        Xw, Yw = X + wob * ragged, Y + wob.T * ragged
        m = circles(Xw, Yw, cs)
        if t < 0.2:  # 첫 순간: 가시 별이 먼저 번쩍
            m |= spikes_mask(X, Y, sp, 0.0, 0.55 + t / 0.2 * 0.45, 1 - t / 0.2 * 0.55)
        hs = []
        for k in range(hn):
            g = float(smoothstep(hstart[k], 1.0, t))
            hs.append((math.cos(hang[k]) * hdist[k] * drift, math.sin(hang[k]) * hdist[k] * drift, hgrow[k] * g * 1.15))
        m &= ~circles(Xw, Yw, hs)
        d = depth(m)
        # 속(뜨거운 곳): 흐리게 만든 모양을 끊어서 둥글게 줄어들게 · 바깥 어두운 테두리는 두께가 고른 선
        soft = cv2.GaussianBlur(m.astype(np.float32), (0, 0), S * SS * 0.05)
        core_t = 0.5 + 0.52 * float(smoothstep(0.06, 0.6, t))
        mid_t = 0.012 + 0.2 * float(smoothstep(0.25, 0.95, t))
        lum = np.full(m.shape, EDGE, np.float32)
        lum[d > mid_t] = MID
        lum[(soft > core_t) & (d > mid_t)] = CORE
        al = m.astype(np.float32)
        if i == 15:
            al *= 0
        frames.append(to_rgba(*finish(lum, al)))
    save(name, sheet(frames))


# ---------------------------------------------------------------- 연기·먼지(둥근 덩이, 위 왼쪽이 밝은 2단)
def gen_smoke(name="smoke_a", seed=11, n=15, wide=1.0, rise=0.14):
    rng = np.random.default_rng(seed)
    X, Y = grid(S * SS)
    px = rng.uniform(-0.36, 0.36, n) * wide
    py = rng.uniform(-0.3, 0.3, n) / max(wide, 1.0) + 0.06
    pr = rng.uniform(0.17, 0.33, n) / (wide**0.35)
    wx = px * rng.uniform(0.25, 0.7, n)
    wy = rng.uniform(-0.16, 0.04, n)
    fade0 = rng.uniform(0.32, 0.86, n)
    hn = 4
    hx = rng.uniform(-0.45, 0.45, hn) * wide
    hy = rng.uniform(-0.35, 0.4, hn)
    hstart = np.sort(rng.uniform(0.3, 0.75, hn))
    hgrow = rng.uniform(0.16, 0.34, hn)
    frames = []
    for i in range(16):
        t = i / 15
        e = 0.42 + 0.58 * ease_out(t / 0.55, 2.5)
        cs, lit = [], []
        for k in range(n):
            sh = 1 - float(smoothstep(fade0[k], 1.0, t))
            x = (px[k] + wx[k] * t) * e
            y = (py[k] + wy[k] * t) * e - rise * t
            r = pr[k] * e * sh
            cs.append((x, y, r))
            lit.append((x - r * 0.2, y - r * 0.24, r * 0.74))
        m = circles(X, Y, cs)
        hs = [(hx[k] * e, hy[k] * e - rise * t, hgrow[k] * float(smoothstep(hstart[k], 1.0, t))) for k in range(hn)]
        m &= ~circles(X, Y, hs)
        lm = circles(X, Y, lit) & m
        lum = np.where(lm, 1.0, 0.66).astype(np.float32)
        al = m.astype(np.float32)
        if i == 15:
            al *= 0
        frames.append(to_rgba(*finish(lum, al)))
    save(name, sheet(frames), tint=(150, 140, 128), bright=1.0)


# ---------------------------------------------------------------- 충격 고리(바깥은 또렷, 안쪽은 옅게, 끝에 끊어짐)
def gen_shock(seed=5):
    rng = np.random.default_rng(seed)
    n = S * SS
    X, Y = grid(n)
    r = np.sqrt(X * X + Y * Y)
    th = np.arctan2(Y, X)
    ti = ((th + math.pi) / math.tau * 2048).astype(int) % 2048
    wob = (noise1(2048, 14, rng) - 0.5)[ti]
    wob2 = (noise1(2048, 31, rng) - 0.5)[ti]
    gap = noise1(2048, 11, rng)[ti] * 0.7 + noise1(2048, 27, rng)[ti] * 0.3
    frames = []
    for i in range(16):
        t = i / 15
        Ro = (0.5 + 0.4 * ease_out(t, 2.2)) * (1 + 0.05 * wob + 0.025 * wob2)
        w = 0.3 * (1 - t) ** 1.25 + 0.012
        inner = Ro - w * (1 + 0.18 * wob2)
        m = (r < Ro) & (r > inner)
        m &= gap > (-0.2 + 1.0 * float(smoothstep(0.35, 1.0, t)))
        s = np.clip((r - inner) / np.maximum(Ro - inner, 1e-4), 0, 1)
        al = m * (0.18 + 0.82 * s**1.6)
        lum = np.where(s > 0.72, CORE, MID + 0.1).astype(np.float32)
        if i == 15:
            al = al * 0
        frames.append(to_rgba(*finish(lum, al)))
    save("shock", sheet(frames), tint=(235, 225, 205), bright=1.4)


# ---------------------------------------------------------------- 베기 호(쓸고 지나간 뒤 꼬리부터 결 따라 흩어짐)
def gen_slash(name="slash_arc", seed=9, arcs=1):
    rng = np.random.default_rng(seed)
    n = S * SS
    X, Y = grid(n)
    frames = []
    PH = math.radians(84)
    streak = noise1(4096, 90, rng, False)
    for i in range(16):
        t = (i + 0.9) / 16.5
        lum = np.zeros((n, n), np.float32)
        al = np.zeros((n, n), np.float32)
        for a_i in range(arcs):
            cy = 0.62 + 0.0 * a_i
            R = 0.92 - 0.2 * a_i if arcs > 1 else 0.92
            Wm = (0.3 if arcs == 1 else 0.11) * (1 - 0.55 * t)
            dx, dy = X, Y - cy
            r = np.sqrt(dx * dx + dy * dy)
            ph = np.arctan2(dx, -dy)  # 위가 0, 오른쪽 +
            lead = -PH + 2 * PH * ease_out((t - 0.02 * a_i) / 0.2, 2)
            tail = -PH + 2 * PH * float(smoothstep(0.22, 1.0, t))
            prof = np.clip(np.cos(np.clip(ph / PH, -1, 1) * math.pi / 2), 0, 1) ** 0.75
            # 앞머리는 뾰족하게: 선두 쪽 16도 구간은 폭이 줄어든다
            head = np.clip((lead - ph) / math.radians(16), 0, 1) ** 0.7
            w = Wm * prof * head
            m = (r < R) & (r > R - w) & (ph < lead) & (ph > -PH)
            # 꼬리: 끊지 않고 결(가는 줄)만 남기며 사라진다
            tz = np.clip((ph - tail) / math.radians(34), 0, 1)
            si = np.clip(((R - r) / max(Wm, 1e-3) * 900 + a_i * 700).astype(int), 0, 4095)
            keep = streak[si] < tz**0.8 * 1.15
            m &= (ph > tail - math.radians(30)) & (keep | (tz >= 1))
            m &= tz > 0.0
            s = np.clip((R - r) / np.maximum(w, 1e-4), 0, 1)  # 0 = 바깥 날
            l = np.where(s < 0.34, CORE, MID)
            a = m * (1.0 - 0.55 * s**1.4)
            lum = np.where(a > al, l, lum)
            al = np.maximum(al, a)
        frames.append(to_rgba(*finish(lum, al)))
    save(name, sheet(frames), tint=(235, 235, 255), bright=1.5)


# ---------------------------------------------------------------- 불꽃(이어지는 16칸)
def gen_flame(seed=21, n=30):
    rng = np.random.default_rng(seed)
    X, Y = grid(S * SS)
    ph = rng.uniform(0, 1, n)
    x0 = rng.uniform(-0.3, 0.3, n)
    r0 = rng.uniform(0.16, 0.3, n)
    sw = rng.uniform(0, math.tau, n)
    sa = rng.uniform(0.05, 0.16, n)
    frames = []
    for i in range(16):
        t = i / 16
        cs = []
        for k in range(n):
            u = (t + ph[k]) % 1.0
            y = 0.74 - 1.5 * u**0.85
            x = x0[k] * (1 - u) ** 1.3 + sa[k] * math.sin(math.tau * (u * 1.3) + sw[k]) * u
            r = r0[k] * (1 - u) ** 0.85 * (0.55 + 0.45 * min(1, u / 0.12))
            cs.append((x, y, r))
        cs.append((0.0, 0.66, 0.3))
        m = circles(X, Y, cs) & (Y < 0.9)
        d = depth(m)
        lum, al = bands(m, d, 0.2, 0.085)
        frames.append(to_rgba(*finish(lum, al)))
    save("flame", sheet(frames))


# ---------------------------------------------------------------- 번개 줄기 16가지
def bolt_path(rng, p0, p1, rough, depth_n=6):
    pts = [np.array(p0, np.float32), np.array(p1, np.float32)]
    for _ in range(depth_n):
        out = [pts[0]]
        for a, b in zip(pts[:-1], pts[1:]):
            mid = (a + b) / 2
            d = b - a
            nrm = np.array([-d[1], d[0]], np.float32)
            mid = mid + nrm * rng.uniform(-rough, rough)
            out += [mid, b]
        pts = out
        rough *= 0.62
    return np.array(pts, np.float32)


def gen_bolt(seed=31):
    rng = np.random.default_rng(seed)
    n = S * SS
    frames = []
    for i in range(16):
        core = np.zeros((n, n), np.uint8)
        x1 = rng.uniform(-0.25, 0.25)
        main = bolt_path(rng, (rng.uniform(-0.12, 0.12), -0.93), (x1, 0.93), 0.24)
        px = ((main + 1) / 2 * n).astype(np.int32)
        # 굵기: 위가 굵고 아래로 가늘게
        for k in range(len(px) - 1):
            th = int(round(SS * (5.2 - 2.6 * k / len(px))))
            cv2.line(core, tuple(px[k]), tuple(px[k + 1]), 255, th, cv2.LINE_AA)
        for _ in range(rng.integers(1, 4)):
            k = rng.integers(len(main) // 6, len(main) * 3 // 4)
            a = main[k]
            ang = rng.uniform(0.35, 1.1) * rng.choice([-1, 1])
            ln = rng.uniform(0.25, 0.55)
            b = a + np.array([math.sin(ang) * ln, math.cos(ang) * ln], np.float32)
            br = ((bolt_path(rng, a, b, 0.2, 4) + 1) / 2 * n).astype(np.int32)
            for q in range(len(br) - 1):
                th = max(SS, int(round(SS * (2.6 - 1.8 * q / len(br)))))
                cv2.line(core, tuple(br[q]), tuple(br[q + 1]), 255, th, cv2.LINE_AA)
        c = core.astype(np.float32) / 255
        halo = cv2.GaussianBlur(c, (0, 0), SS * 5.0)
        halo = np.clip(halo * 2.6, 0, 1) ** 0.9
        al = np.maximum(c, halo * 0.5)
        lum = np.where(c > 0.5, 1.0, 0.8)
        frames.append(to_rgba(*finish(lum, al)))
    save("bolt", sheet(frames), tint=(205, 185, 255), bright=1.8)


# ---------------------------------------------------------------- 얼음 조각 터짐(각진 결정, 반은 밝고 반은 어둡게)
def gen_ice(seed=41):
    rng = np.random.default_rng(seed)
    n = S * SS
    X, Y = grid(n)
    K = 9
    base = np.arange(K) / K * math.tau + rng.uniform(-0.22, 0.22, K)
    L = rng.uniform(0.55, 0.92, K)
    Wd = rng.uniform(0.1, 0.17, K)
    chips = [(rng.uniform(0, math.tau), rng.uniform(0.35, 0.8), rng.uniform(0.04, 0.075), rng.uniform(0, math.tau)) for _ in range(9)]
    frames = []
    for i in range(16):
        t = i / 15
        pop = min(1.0, 0.35 + t / 0.1 * 0.75)
        pop = pop if t > 0.1 else pop
        pop = 1.0 + 0.1 * math.sin(min(1, t / 0.22) * math.pi) if t >= 0.1 else pop
        shrink = 1 - float(smoothstep(0.45, 1.0, t))
        lum = np.zeros((n, n), np.float32)
        al = np.zeros((n, n), np.float32)
        for k in range(K):
            dx, dy = math.cos(base[k]), math.sin(base[k])
            u = X * dx + Y * dy
            v = -X * dx * 0 + (-X * dy + Y * dx)
            u0 = L[k] * 0.06 + L[k] * 0.35 * float(smoothstep(0.4, 1.0, t))
            u1 = L[k] * pop
            s = (u - u0) / max(u1 - u0, 1e-3)
            prof = np.where(s < 0.3, s / 0.3, (1 - s) / 0.7) * Wd[k] * (0.25 + 0.75 * shrink)
            m = (s > 0) & (s < 1) & (np.abs(v) < prof)
            l = np.where(v > 0, CORE, 0.7)
            l = np.where(np.abs(v) > prof * 0.72, 0.5, l)  # 가장자리 한 줄 어둡게(결정 모서리)
            lum = np.where(m, l, lum)
            al = np.maximum(al, m.astype(np.float32))
        for ang, dist, sz, rot in chips:  # 튀는 작은 마름모
            dd = dist * (0.35 + 0.75 * ease_out(t / 0.6, 2))
            cx, cy = math.cos(ang) * dd, math.sin(ang) * dd
            ca, sa_ = math.cos(rot + t * 2), math.sin(rot + t * 2)
            ux = (X - cx) * ca + (Y - cy) * sa_
            vy = -(X - cx) * sa_ + (Y - cy) * ca
            k2 = sz * (1 - float(smoothstep(0.5, 1.0, t)))
            m = (np.abs(ux) / max(k2 * 1.7, 1e-4) + np.abs(vy) / max(k2, 1e-4)) < 1
            lum = np.where(m, np.where(vy > 0, CORE, 0.7), lum)
            al = np.maximum(al, m.astype(np.float32))
        cr = 0.2 * (1 - float(smoothstep(0.0, 0.3, t)))
        m = X * X + Y * Y < cr * cr
        lum = np.where(m, CORE, lum)
        al = np.maximum(al, m.astype(np.float32))
        if i == 15:
            al *= 0
        frames.append(to_rgba(*finish(lum, al)))
    save("ice_burst", sheet(frames), tint=(170, 225, 255), bright=1.5)


# ---------------------------------------------------------------- 룬 글자(4×3 격자 위 획) — 마법진·떠오르는 문양
def glyph(img, cx, cy, sz, rng, th):
    gx = [cx - sz * 0.32, cx, cx + sz * 0.32]
    gy = [cy - sz * 0.5, cy - sz * 0.17, cy + sz * 0.17, cy + sz * 0.5]
    pts = [(x, y) for y in gy for x in gx]
    used = 0
    cur = pts[rng.integers(0, 3)]
    for _ in range(rng.integers(3, 6)):
        nxt = pts[rng.integers(0, len(pts))]
        if nxt == cur:
            continue
        cv2.line(img, (int(cur[0]), int(cur[1])), (int(nxt[0]), int(nxt[1])), 255, th, cv2.LINE_AA)
        cur = nxt if rng.random() < 0.7 else pts[rng.integers(0, len(pts))]
        used += 1
    if rng.random() < 0.45:
        p = pts[rng.integers(0, len(pts))]
        cv2.circle(img, (int(p[0]), int(p[1])), max(2, int(sz * 0.1)), 255, max(1, th // 2), cv2.LINE_AA)
    if rng.random() < 0.3:
        cv2.circle(img, (int(cx), int(cy - sz * 0.62)), max(1, th // 2 + 1), 255, -1, cv2.LINE_AA)


def glow_alpha(lines, sigma, k=0.42):
    c = lines.astype(np.float32) / 255
    halo = np.clip(cv2.GaussianBlur(c, (0, 0), sigma) * 2.2, 0, 1)
    return np.maximum(c, halo * k), np.where(c > 0.5, 1.0, 0.85).astype(np.float32)


def gen_circle_rune(seed=51):
    rng = np.random.default_rng(seed)
    n = 2048
    c = n // 2
    img = np.zeros((n, n), np.uint8)
    R = lambda f: int(f * c)
    cv2.circle(img, (c, c), R(0.955), 255, 9, cv2.LINE_AA)
    cv2.circle(img, (c, c), R(0.915), 255, 4, cv2.LINE_AA)
    cv2.circle(img, (c, c), R(0.72), 255, 6, cv2.LINE_AA)
    cv2.circle(img, (c, c), R(0.685), 255, 3, cv2.LINE_AA)
    for k in range(72):  # 눈금
        a = k / 72 * math.tau
        r0, r1 = (0.915, 0.955) if k % 6 else (0.895, 0.955)
        cv2.line(img, (int(c + math.cos(a) * R(r0)), int(c + math.sin(a) * R(r0))), (int(c + math.cos(a) * R(r1)), int(c + math.sin(a) * R(r1))), 255, 3 if k % 6 else 6, cv2.LINE_AA)
    for k in range(18):  # 룬 띠
        a = (k + 0.5) / 18 * math.tau
        g = np.zeros((220, 220), np.uint8)
        glyph(g, 110, 110, 118, rng, 8)
        M = cv2.getRotationMatrix2D((110, 110), -math.degrees(a) - 90, 1.0)
        g = cv2.warpAffine(g, M, (220, 220), flags=cv2.INTER_LINEAR)
        x, y = int(c + math.cos(a) * R(0.815)) - 110, int(c + math.sin(a) * R(0.815)) - 110
        img[y : y + 220, x : x + 220] = np.maximum(img[y : y + 220, x : x + 220], g)
    for off in (0, math.pi):  # 육각 별
        pts = np.array([[c + math.cos(off + math.pi / 2 + k * math.tau / 3) * R(0.685), c + math.sin(off + math.pi / 2 + k * math.tau / 3) * R(0.685)] for k in range(3)], np.int32)
        cv2.polylines(img, [pts], True, 255, 6, cv2.LINE_AA)
    cv2.circle(img, (c, c), R(0.395), 255, 6, cv2.LINE_AA)
    cv2.circle(img, (c, c), R(0.36), 255, 3, cv2.LINE_AA)
    pts = np.array([[c + math.cos(k * math.tau / 6) * R(0.36), c + math.sin(k * math.tau / 6) * R(0.36)] for k in range(6)], np.int32)
    cv2.polylines(img, [pts], True, 255, 4, cv2.LINE_AA)
    for k in range(6):
        a = k * math.tau / 6 + math.pi / 6
        cv2.circle(img, (int(c + math.cos(a) * R(0.52)), int(c + math.sin(a) * R(0.52))), R(0.045), 255, 4, cv2.LINE_AA)
    cv2.circle(img, (c, c), R(0.12), 255, 5, cv2.LINE_AA)
    cv2.circle(img, (c, c), R(0.04), 255, -1, cv2.LINE_AA)
    al, lum = glow_alpha(img, 11)
    l, a = finish(lum, al, 1024)
    save("circle_rune", to_rgba(l, a), tint=(190, 150, 255), bright=1.5)


def gen_circle_warn():
    n = 2048
    c = n // 2
    img = np.zeros((n, n), np.uint8)
    R = lambda f: int(f * c)
    cv2.circle(img, (c, c), R(0.955), 255, 14, cv2.LINE_AA)
    for k in range(48):  # 끊어진 안쪽 고리
        a0, a1 = (k + 0.18) / 48 * 360, (k + 0.82) / 48 * 360
        cv2.ellipse(img, (c, c), (R(0.86), R(0.86)), 0, a0, a1, 255, 5, cv2.LINE_AA)
    for k in range(12):  # 안쪽을 가리키는 쐐기
        a = k / 12 * math.tau
        p0 = (c + math.cos(a) * R(0.8), c + math.sin(a) * R(0.8))
        p1 = (c + math.cos(a - 0.05) * R(0.93), c + math.sin(a - 0.05) * R(0.93))
        p2 = (c + math.cos(a + 0.05) * R(0.93), c + math.sin(a + 0.05) * R(0.93))
        cv2.fillPoly(img, [np.array([p0, p1, p2], np.int32)], 255, cv2.LINE_AA)
    al, lum = glow_alpha(img, 9, 0.35)
    X, Y = grid(n)
    r = np.sqrt(X * X + Y * Y)
    fill = np.where(r < 0.95, 0.07 + 0.3 * np.clip(r / 0.95, 0, 1) ** 2.6, 0)
    al = np.maximum(al, fill)
    l, a = finish(lum, al, 1024)
    save("circle_warn", to_rgba(l, a), tint=(255, 90, 70), bright=1.4)


def gen_sector(deg):
    """부채꼴 예고(보스 범위 공격): 꼭짓점이 그림 한가운데, 그림 위쪽(−Y)을 향해 벌어진다. 반지름 0.955."""
    n = 2048
    c = n // 2
    img = np.zeros((n, n), np.uint8)
    R = lambda f: f * c
    half = math.radians(deg / 2)
    up = -math.pi / 2

    def pt(a, f):
        return (int(c + math.cos(a) * R(f)), int(c + math.sin(a) * R(f)))

    a0, a1 = up - half, up + half
    cv2.ellipse(img, (c, c), (int(R(0.955)), int(R(0.955))), 0, math.degrees(a0), math.degrees(a1), 255, 14, cv2.LINE_AA)
    cv2.line(img, pt(a0, 0.03), pt(a0, 0.955), 255, 14, cv2.LINE_AA)
    cv2.line(img, pt(a1, 0.03), pt(a1, 0.955), 255, 14, cv2.LINE_AA)
    seg = max(4, int(deg / 7.5))
    for k in range(seg):  # 끊어진 안쪽 호
        b0 = a0 + (a1 - a0) * (k + 0.2) / seg
        b1 = a0 + (a1 - a0) * (k + 0.8) / seg
        cv2.ellipse(img, (c, c), (int(R(0.86)), int(R(0.86))), 0, math.degrees(b0), math.degrees(b1), 255, 5, cv2.LINE_AA)
    for f in (0.34, 0.52, 0.70):  # 바깥을 가리키는 꺾쇠(가운데 줄)
        w = 0.085 * (0.7 + f)
        tip = pt(up, f + 0.07)
        l0 = (int(c - R(w)), int(c - R(f - 0.03)))
        r0 = (int(c + R(w)), int(c - R(f - 0.03)))
        cv2.polylines(img, [np.array([l0, tip, r0], np.int32)], False, 255, 10, cv2.LINE_AA)
    al, lum = glow_alpha(img, 9, 0.35)
    X, Y = grid(n)
    r = np.sqrt(X * X + Y * Y)
    ang = np.arctan2(Y, X)
    d = np.abs(np.angle(np.exp(1j * (ang - up))))
    inside = (d < half) & (r < 0.95)
    fill = np.where(inside, 0.08 + 0.3 * np.clip(r / 0.95, 0, 1) ** 2.2, 0)
    al = np.maximum(al, fill)
    l, a = finish(lum, al, 512)
    save("sector_%d" % deg, to_rgba(l, a), tint=(255, 90, 70), bright=1.4)


def gen_runes(seed=57):
    rng = np.random.default_rng(seed)
    frames = []
    for _ in range(16):
        g = np.zeros((384, 384), np.uint8)
        glyph(g, 192, 196, 190, rng, 15)
        al, lum = glow_alpha(g, 9, 0.5)
        frames.append(to_rgba(*finish(lum, al, 128)))
    save("runes", sheet(frames), tint=(200, 160, 255), bright=1.5)


# ---------------------------------------------------------------- 금 간 바닥(곧게 꺾이는 금 + 사이를 잇는 짧은 금)
def gen_crack(seed=61):
    rng = np.random.default_rng(seed)
    n = 1536
    c = n // 2
    img = np.zeros((n, n), np.uint8)
    joints = []

    def walk(p, ang0, length, th, depth_n, ring):
        steps = max(2, int(length / 58))
        for s in range(steps):
            ang = ang0 + rng.uniform(-0.5, 0.5)
            seg = rng.uniform(38, 78)
            q = (p[0] + math.cos(ang) * seg, p[1] + math.sin(ang) * seg)
            w0 = th * (1 - s / steps) ** 0.9
            w1 = th * (1 - (s + 1) / steps) ** 0.9
            nx, ny = -math.sin(ang), math.cos(ang)
            poly = np.array([[p[0] + nx * w0 / 2, p[1] + ny * w0 / 2], [q[0] + nx * w1 / 2, q[1] + ny * w1 / 2], [q[0] - nx * w1 / 2, q[1] - ny * w1 / 2], [p[0] - nx * w0 / 2, p[1] - ny * w0 / 2]], np.int32)
            cv2.fillPoly(img, [poly], 255, cv2.LINE_AA)
            cv2.circle(img, (int(p[0]), int(p[1])), max(1, int(w0 / 2)), 255, -1, cv2.LINE_AA)
            p = q
            if ring is not None:
                joints.append((ring, s, q, w1))
            if depth_n > 0 and s >= 1 and rng.random() < 0.3:
                walk(p, ang0 + rng.choice([-1, 1]) * rng.uniform(0.55, 1.0), length * (1 - s / steps) * 0.55, max(3, w1 * 0.7), depth_n - 1, None)

    K = 9
    for k in range(K):
        a = k / K * math.tau + rng.uniform(-0.22, 0.22)
        walk((c + math.cos(a) * 40, c + math.sin(a) * 40), a, rng.uniform(0.6, 0.95) * c, rng.uniform(20, 30), 2, k)
    for k in range(K):  # 이웃한 금끼리 잇는 짧은 금(거미줄처럼)
        for s in (1, 3):
            a_ = [j for j in joints if j[0] == k and j[1] == s]
            b_ = [j for j in joints if j[0] == (k + 1) % K and j[1] == s]
            if a_ and b_ and rng.random() < 0.75:
                p, q = a_[0][2], b_[0][2]
                mid = ((p[0] + q[0]) / 2 + rng.uniform(-25, 25), (p[1] + q[1]) / 2 + rng.uniform(-25, 25))
                th = int(max(3, min(a_[0][3], b_[0][3]) * 0.55))
                cv2.line(img, (int(p[0]), int(p[1])), (int(mid[0]), int(mid[1])), 255, th, cv2.LINE_AA)
                cv2.line(img, (int(mid[0]), int(mid[1])), (int(q[0]), int(q[1])), 255, max(2, th - 2), cv2.LINE_AA)
    pts = np.array([[c + math.cos(a) * rng.uniform(45, 90), c + math.sin(a) * rng.uniform(45, 90)] for a in np.sort(rng.uniform(0, math.tau, 8))], np.int32)
    cv2.fillPoly(img, [pts], 255, cv2.LINE_AA)
    a = img.astype(np.float32) / 255
    l, al = finish(np.full((n, n), 1.0, np.float32), a, 512)
    save("crack", to_rgba(l, al), tint=(250, 240, 220), bright=1.0)


# ---------------------------------------------------------------- 서리 결정(여섯 갈래 눈꽃 무늬 — 얼음 장판 바닥)
def gen_frost(seed=63):
    rng = np.random.default_rng(seed)
    n = 2048
    c = n // 2
    img = np.zeros((n, n), np.uint8)

    def arm(p, ang, length, th, depth_n):
        q = (p[0] + math.cos(ang) * length, p[1] + math.sin(ang) * length)
        cv2.line(img, (int(p[0]), int(p[1])), (int(q[0]), int(q[1])), 255, max(2, int(th)), cv2.LINE_AA)
        if depth_n <= 0:
            return
        for f in (0.32, 0.52, 0.72, 0.88):
            b = (p[0] + (q[0] - p[0]) * f, p[1] + (q[1] - p[1]) * f)
            ln = length * (1 - f) * 0.62 + length * 0.06
            for sgn in (-1, 1):
                arm(b, ang + sgn * math.pi / 3, ln, th * 0.62, depth_n - 1)

    for k in range(6):
        arm((c, c), k * math.tau / 6, 0.93 * c, 13, 2)
        a = k * math.tau / 6 + math.pi / 6
        arm((c, c), a, 0.5 * c, 8, 1)
    pts = np.array([[c + math.cos(k * math.tau / 6) * 0.2 * c, c + math.sin(k * math.tau / 6) * 0.2 * c] for k in range(6)], np.int32)
    cv2.polylines(img, [pts], True, 255, 9, cv2.LINE_AA)
    al, lum = glow_alpha(img, 12, 0.4)
    X, Y = grid(n)
    r = np.sqrt(X * X + Y * Y)
    al = np.maximum(al, np.where(r < 0.9, 0.16 * np.clip(1 - r / 0.9, 0, 1) ** 0.5 + 0.05, 0))
    l, a = finish(lum, al, 512)
    save("frost", to_rgba(l, a), tint=(170, 225, 255), bright=1.4)


# ---------------------------------------------------------------- 얼룩(그을음·독 웅덩이·서리) — 가장자리 띠가 있는 평면 얼룩
def gen_blot(seed=67):
    rng = np.random.default_rng(seed)
    n = 1536
    X, Y = grid(n)
    r = np.sqrt(X * X + Y * Y)
    th = np.arctan2(Y, X)
    ti = ((th + math.pi) / math.tau * 4096).astype(int) % 4096
    edge = 0.74 * (1 + 0.2 * (noise1(4096, 7, rng)[ti] - 0.5) + 0.12 * (noise1(4096, 19, rng)[ti] - 0.5) + 0.05 * (noise1(4096, 47, rng)[ti] - 0.5))
    m = r < edge
    # 둘레에 떨어진 작은 방울
    for _ in range(16):
        a, d, s = rng.uniform(0, math.tau), rng.uniform(0.78, 0.93), rng.uniform(0.015, 0.05)
        m |= (X - math.cos(a) * d) ** 2 + (Y - math.sin(a) * d) ** 2 < s * s
    d = depth(m)
    lum = np.where(d > 0.07, 1.0, 0.7).astype(np.float32)
    l, al = finish(lum, m.astype(np.float32), 512)
    save("blot", to_rgba(l, al), tint=(110, 190, 90), bright=1.0)


# ---------------------------------------------------------------- 한 장짜리 작은 그림들
def gen_ring():
    n = 1536
    X, Y = grid(n)
    r = np.sqrt(X * X + Y * Y)
    core = np.clip(1 - np.abs(r - 0.86) / 0.028, 0, 1)
    core = np.clip(core * 3, 0, 1)
    halo = np.exp(-(((r - 0.86) / 0.07) ** 2)) * 0.45
    al = np.maximum(core, halo)
    l, a = finish(np.where(core > 0.5, 1.0, 0.85), al, 512)
    save("ring", to_rgba(l, a), tint=(255, 220, 150), bright=1.4)


def gen_glow():
    n = 768
    X, Y = grid(n)
    r = np.sqrt(X * X + Y * Y)
    al = np.clip(1 - r / 0.96, 0, 1) ** 2.3
    l, a = finish(np.ones((n, n), np.float32), al, 256)
    save("glow", to_rgba(l, a), tint=(255, 200, 120), bright=1.5)


def gen_spark():
    n = 384
    X, Y = grid(n)
    # 위가 머리(진행 방향), 아래로 꼬리
    s = (Y + 0.92) / 1.84
    w = np.clip(np.where(s < 0.12, s / 0.12, (1 - s) / 0.88), 0, 1) ** 0.9 * 0.13
    m = (s > 0) & (s < 1) & (np.abs(X) < w)
    c = m.astype(np.float32)
    halo = np.clip(cv2.GaussianBlur(c, (0, 0), 9) * 1.8, 0, 1) * 0.45
    l, a = finish(np.where(c > 0.5, 1.0, 0.85), np.maximum(c, halo), 128)
    save("spark", to_rgba(l, a), tint=(255, 200, 120), bright=1.6)


def gen_twinkle():
    n = 384
    X, Y = grid(n)
    p = 0.5
    v = np.abs(X) ** p + np.abs(Y) ** p
    m = (v < 0.92).astype(np.float32)
    r = np.sqrt(X * X + Y * Y)
    halo = np.clip(1 - r / 0.55, 0, 1) ** 2 * 0.55
    l, a = finish(np.ones((n, n), np.float32), np.maximum(m, halo), 128)
    save("twinkle", to_rgba(l, a), tint=(255, 235, 170), bright=1.5)


def gen_windline(seed=71):
    n = 768
    X, Y = grid(n)
    cy = 0.55
    dx, dy = X, Y - cy
    r = np.sqrt(dx * dx + dy * dy)
    ph = np.arctan2(dx, -dy)
    al = np.zeros((n, n), np.float32)
    for R, PH, W in ((0.95, 62, 0.03), (0.8, 44, 0.018), (1.08, 34, 0.014)):
        PHr = math.radians(PH)
        prof = np.clip(np.cos(np.clip(ph / PHr, -1, 1) * math.pi / 2), 0, 1) ** 1.2
        w = W * prof
        al = np.maximum(al, ((np.abs(r - R) < w) & (np.abs(ph) < PHr)).astype(np.float32))
    l, a = finish(np.ones((n, n), np.float32), al, 256)
    save("windline", to_rgba(l, a), tint=(230, 240, 255), bright=1.3)


def gen_rays(seed=77):
    rng = np.random.default_rng(seed)
    n = 1536
    X, Y = grid(n)
    r = np.sqrt(X * X + Y * Y)
    th = np.arctan2(Y, X)
    ti = ((th + math.pi) / math.tau * 4096).astype(int) % 4096
    a1 = noise1(4096, 40, rng)[ti]
    a2 = noise1(4096, 90, rng)[ti]
    ln = 0.45 + 0.5 * noise1(4096, 23, rng)[ti]
    ray = np.clip((a1 * 0.65 + a2 * 0.35 - 0.52) * 9, 0, 1)
    al = ray * np.clip(1 - r / ln, 0, 1) ** 1.2 * np.clip(r / 0.1, 0, 1)
    l, a = finish(np.ones((n, n), np.float32), al, 512)
    save("rays", to_rgba(l, a), tint=(255, 235, 170), bright=1.5)


def gen_swirl(seed=81):
    n = 1536
    X, Y = grid(n)
    r = np.sqrt(X * X + Y * Y)
    th = np.arctan2(Y, X)
    al = np.zeros((n, n), np.float32)
    lum = np.ones((n, n), np.float32)
    for arms, tw, wid, r0, r1 in ((3, 5.2, 0.5, 0.16, 0.95), (3, 5.2, 0.16, 0.3, 0.8)):
        off = 0.0 if wid > 0.3 else 1.05
        v = np.cos(arms * (th + off) - tw * np.log(np.maximum(r, 1e-3)) * 1.0)
        taper = np.clip((r - r0) / 0.14, 0, 1) * np.clip((r1 - r) / (r1 - r0), 0, 1) ** 0.8
        thr = 1 - wid * taper
        m = (v > thr) & (taper > 0)
        s = np.clip((v - thr) / np.maximum(1 - thr, 1e-4), 0, 1)
        lum = np.where(m & (s > 0.45), CORE, np.where(m, 0.7, lum))
        al = np.maximum(al, m.astype(np.float32))
    l, a = finish(lum, al, 512)
    save("swirl", to_rgba(l, a), tint=(150, 110, 230), bright=1.4)


def gen_beam(seed=87):
    rng = np.random.default_rng(seed)
    h, w = 384, 1536
    y = ((np.arange(h) + 0.5) / h * 2 - 1).astype(np.float32)[:, None]
    al = np.zeros((h, w), np.float32)
    lum = np.full((h, w), 0.8, np.float32)
    for k in range(9):  # 굵기가 다른 물결 줄 여러 가닥(가로로 이어짐)
        yc = rng.uniform(-0.55, 0.55) * (0.3 if k < 2 else 1)
        amp = rng.uniform(0.03, 0.12)
        f = rng.integers(1, 4)
        phs = rng.uniform(0, math.tau)
        x = np.arange(w) / w * math.tau
        line = yc + amp * np.sin(f * x + phs) + amp * 0.4 * np.sin((f + 2) * x + phs * 2)
        th = (0.11 if k < 2 else rng.uniform(0.015, 0.05)) * (0.6 + 0.4 * (noise1(w, 6, rng) + 0.3))
        m = np.abs(y - line[None, :]) < th[None, :]
        al = np.maximum(al, m.astype(np.float32))
        if k < 2:
            lum = np.where(m, 1.0, lum)
    env = np.clip(1 - np.abs(y) / 0.95, 0, 1) ** 0.6
    soft = np.clip(1 - np.abs(y) / 0.8, 0, 1) ** 1.6 * 0.35
    al = np.maximum(al * env, soft)
    pm = cv2.resize(lum * al, (512, 128), interpolation=cv2.INTER_AREA)
    a = cv2.resize(al, (512, 128), interpolation=cv2.INTER_AREA)
    l = np.where(a > 1e-3, pm / np.maximum(a, 1e-3), 1.0)
    # 로블록스 Beam 은 그림의 「세로」가 광선 길이 방향이다(12-11 확인) → 90도 돌려 세로로 이어지게 저장
    img = to_rgba(np.clip(l, 0, 1), np.clip(a, 0, 1))
    save("beam_energy", np.ascontiguousarray(np.rot90(img)), tint=(150, 200, 255), bright=1.5)


def gen_beam_soft(seed=77):
    """굵은 빛기둥·레이저용 3톤 띠(세로로 이어짐): 가운데 밝은 심 → 중간 → 가장자리, 가장자리는 살짝 물결."""
    rng = np.random.default_rng(seed)
    h, w = 1024, 256
    x = ((np.arange(w) + 0.5) / w * 2 - 1).astype(np.float32)[None, :]
    yy = (np.arange(h) / h * math.tau).astype(np.float32)[:, None]

    def wave(amp):
        out = np.zeros((h, 1), np.float32)
        for f in (1, 2, 3, 5):
            out += amp / f * np.sin(f * yy + rng.uniform(0, math.tau))
        return out

    ax = np.abs(x)
    edge = ax < (0.86 + wave(0.05))
    mid = ax < (0.58 + wave(0.05))
    core = ax < (0.30 + wave(0.035))
    lum = np.full((h, w), EDGE, np.float32)
    lum[np.broadcast_to(mid, (h, w))] = MID
    lum[np.broadcast_to(core, (h, w))] = CORE
    al = np.broadcast_to(edge, (h, w)).astype(np.float32)
    pm = cv2.resize(lum * al, (128, 512), interpolation=cv2.INTER_AREA)
    a = cv2.resize(al, (128, 512), interpolation=cv2.INTER_AREA)
    l = np.where(a > 1e-3, pm / np.maximum(a, 1e-3), 1.0)
    save("beam_soft", to_rgba(np.clip(l, 0, 1), np.clip(a, 0, 1)), tint=(255, 225, 150), bright=1.6)


def gen_beam_glow():
    """광선 바깥 빛 번짐(세로 = 길이): 가운데가 진하고 가장자리로 부드럽게 사라지는 띠. 양 끝도 둥글게 사라진다(늘여서 한 장으로 씀)."""
    h, w = 512, 128
    x = ((np.arange(w) + 0.5) / w * 2 - 1).astype(np.float32)[None, :]
    v = ((np.arange(h) + 0.5) / h).astype(np.float32)[:, None]
    cap = np.clip(np.minimum(v / 0.10, (1 - v) / 0.10), 0, 1) ** 0.8
    a = np.clip(1 - np.abs(x), 0, 1) ** 1.5 * cap
    save("beam_glow", to_rgba(np.ones((h, w), np.float32), a.astype(np.float32)), tint=(150, 200, 255), bright=1.2)


def gen_beam_cap(seed=79):
    """광선 몸통 한 장(세로 = 길이, 늘여서 씀): 양 끝이 뾰족하게 모이는 3톤 띠. 아래(시작)는 짧게, 위(끝)는 길게 모인다."""
    rng = np.random.default_rng(seed)
    h, w = 2048, 256
    x = ((np.arange(w) + 0.5) / w * 2 - 1).astype(np.float32)[None, :]
    v = ((np.arange(h) + 0.5) / h).astype(np.float32)[:, None]  # 0 = 그림 위(끝) … 1 = 아래(시작)
    yy = (v * math.tau * 6).astype(np.float32)

    def wave(amp):
        out = np.zeros((h, 1), np.float32)
        for f in (1, 2, 3):
            out += amp / f * np.sin(f * yy + rng.uniform(0, math.tau))
        return out

    prof = np.clip(np.minimum(v / 0.14, (1 - v) / 0.05), 0, 1) ** 0.55
    ax = np.abs(x)
    edge = ax < (0.90 + wave(0.04)) * prof
    mid = ax < (0.62 + wave(0.04)) * prof
    core = ax < (0.34 + wave(0.03)) * prof
    lum = np.full((h, w), EDGE, np.float32)
    lum[mid] = MID
    lum[core] = CORE
    al = edge.astype(np.float32)
    pm = cv2.resize(lum * al, (128, 1024), interpolation=cv2.INTER_AREA)
    a = cv2.resize(al, (128, 1024), interpolation=cv2.INTER_AREA)
    l = np.where(a > 1e-3, pm / np.maximum(a, 1e-3), 1.0)
    save("beam_cap", to_rgba(np.clip(l, 0, 1), np.clip(a, 0, 1)), tint=(255, 170, 90), bright=1.6)


def gen_trail(seed=83):
    """무기 잔상 띠(Trail): 가로 = 띠의 폭(왼쪽이 칼끝), 세로 = 길이 방향. 칼끝 쪽이 하얗고 안쪽으로 갈수록 어둡고 옅다."""
    rng = np.random.default_rng(seed)
    h, w = 1024, 512
    u = ((np.arange(w) + 0.5) / w).astype(np.float32)[None, :]
    yy = (np.arange(h) / h * math.tau).astype(np.float32)[:, None]

    def wave(amp):
        out = np.zeros((h, 1), np.float32)
        for f in (1, 2, 4):
            out += amp / f * np.sin(f * yy + rng.uniform(0, math.tau))
        return out

    lum = np.full((h, w), EDGE, np.float32)
    lum[np.broadcast_to(u < 0.36 + wave(0.03), (h, w))] = MID
    lum[np.broadcast_to(u < 0.12 + wave(0.015), (h, w))] = CORE
    al = np.zeros((h, w), np.float32)
    al[np.broadcast_to(u < 0.86 + wave(0.04), (h, w))] = 0.3
    al[np.broadcast_to(u < 0.66 + wave(0.04), (h, w))] = 0.62
    al[np.broadcast_to(u < 0.40 + wave(0.03), (h, w))] = 1.0
    for _ in range(5):  # 길이 방향으로 달리는 가는 빛줄
        c = rng.uniform(0.2, 0.75)
        wd = rng.uniform(0.006, 0.014)
        m = np.broadcast_to(np.abs(u - c - wave(0.01)) < wd, (h, w))
        lum[m] = CORE
        al[m] = np.maximum(al[m], 0.85)
    pm = cv2.resize(lum * al, (256, 512), interpolation=cv2.INTER_AREA)
    a = cv2.resize(al, (256, 512), interpolation=cv2.INTER_AREA)
    l = np.where(a > 1e-3, pm / np.maximum(a, 1e-3), 1.0)
    save("trail", to_rgba(np.clip(l, 0, 1), np.clip(a, 0, 1)), tint=(255, 120, 90), bright=1.6)


def gen_chips(seed=91):
    rng = np.random.default_rng(seed)
    frames = []
    for _ in range(16):
        n = 384
        k = rng.integers(4, 7)
        angs = np.sort(rng.uniform(0, math.tau, k))
        pts = np.array([[n / 2 + math.cos(a) * rng.uniform(0.45, 0.9) * n / 2, n / 2 + math.sin(a) * rng.uniform(0.45, 0.9) * n / 2] for a in angs], np.int32)
        m = np.zeros((n, n), np.uint8)
        cv2.fillPoly(m, [pts], 255, cv2.LINE_AA)
        lit = np.zeros((n, n), np.uint8)
        split = rng.integers(1, k - 1)
        cv2.fillPoly(lit, [np.array([pts[0], pts[split], pts[(split + 1) % k], [n // 2, n // 2]], np.int32)], 255, cv2.LINE_AA)
        lum = np.where(lit > 127, 1.0, 0.66).astype(np.float32)
        frames.append(to_rgba(*finish(lum, m.astype(np.float32) / 255, 128)))
    save("chips", sheet(frames), tint=(150, 140, 130), bright=1.0)


def gen_bubble():
    n = 384
    X, Y = grid(n)
    r = np.sqrt(X * X + Y * Y)
    ringm = (np.abs(r - 0.78) < 0.075).astype(np.float32)
    fill = (r < 0.78) * 0.16
    hl = (((X + 0.3) / 0.2) ** 2 + ((Y + 0.34) / 0.12) ** 2 < 1).astype(np.float32)
    al = np.maximum(np.maximum(ringm, fill), hl)
    l, a = finish(np.ones((n, n), np.float32), al, 128)
    save("bubble", to_rgba(l, a), tint=(130, 220, 110), bright=1.2)


def gen_plus():
    n = 384
    X, Y = grid(n)
    bar = lambda x, y: (np.abs(x) < 0.2) & (np.abs(y) < 0.72)
    m = (bar(X, Y) | bar(Y, X)).astype(np.float32)
    halo = np.clip(cv2.GaussianBlur(m, (0, 0), 14) * 1.5, 0, 1) * 0.4
    l, a = finish(np.ones((n, n), np.float32), np.maximum(m, halo), 128)
    save("plus", to_rgba(l, a), tint=(130, 230, 140), bright=1.3)


def gen_flare():
    n = 768
    X, Y = grid(n)
    line = np.exp(-((Y / 0.022) ** 2)) * np.clip(1 - np.abs(X) / 0.97, 0, 1) ** 1.6
    line2 = np.exp(-((X / 0.03) ** 2)) * np.clip(1 - np.abs(Y) / 0.4, 0, 1) ** 2 * 0.8
    r = np.sqrt(X * X + (Y * 1.6) ** 2)
    glow = np.clip(1 - r / 0.42, 0, 1) ** 2
    al = np.clip(np.maximum(np.maximum(line, line2), glow), 0, 1)
    l, a = finish(np.ones((n, n), np.float32), al, 256)
    save("flare", to_rgba(l, a), tint=(255, 235, 190), bright=1.5)


def gen_hex():
    n = 2048
    c = n // 2
    img = np.zeros((n, n), np.uint8)
    R = 118
    dx, dy = R * math.sqrt(3), R * 1.5
    for row in range(-8, 9):
        for col in range(-8, 9):
            cx = c + col * dx + (dx / 2 if row % 2 else 0)
            cy = c + row * dy
            pts = np.array([[cx + math.cos(math.pi / 6 + k * math.tau / 6) * R, cy + math.sin(math.pi / 6 + k * math.tau / 6) * R] for k in range(6)], np.int32)
            cv2.polylines(img, [pts], True, 255, 9, cv2.LINE_AA)
    X, Y = grid(n)
    r = np.sqrt(X * X + Y * Y)
    al, lum = glow_alpha(img, 9, 0.4)
    al = al * (0.12 + 0.88 * np.clip(r / 0.93, 0, 1) ** 2.2) * (r < 0.93)
    rim = np.clip(1 - np.abs(r - 0.92) / 0.022, 0, 1)
    al = np.maximum(al, np.clip(rim * 3, 0, 1))
    al = np.maximum(al, (r < 0.92) * (0.05 + 0.2 * np.clip(r / 0.92, 0, 1) ** 3))
    l, a = finish(lum, al, 512)
    save("hex", to_rgba(l, a), tint=(150, 200, 255), bright=1.4)


def gen_chevron():
    n = 384
    X, Y = grid(n)
    al = np.zeros((n, n), np.float32)
    for yo in (-0.62, -0.1):
        v = (Y - yo) - np.abs(X) * 0.75  # 위로 향한 꺾쇠(^) 두 줄
        m = (np.abs(v) < 0.13) & (np.abs(X) < 0.72)
        al = np.maximum(al, m.astype(np.float32))
    halo = np.clip(cv2.GaussianBlur(al, (0, 0), 12) * 1.5, 0, 1) * 0.35
    l, a = finish(np.ones((n, n), np.float32), np.maximum(al, halo), 128)
    save("chevron", to_rgba(l, a), tint=(255, 215, 130), bright=1.3)


def gen_star5():
    n = 384
    img = np.zeros((n, n), np.uint8)
    pts = []
    for k in range(10):
        a = -math.pi / 2 + k * math.tau / 10
        rr = (0.86 if k % 2 == 0 else 0.4) * n / 2
        pts.append([n / 2 + math.cos(a) * rr, n / 2 + math.sin(a) * rr])
    cv2.fillPoly(img, [np.array(pts, np.int32)], 255, cv2.LINE_AA)
    m = img.astype(np.float32) / 255
    d = depth(m > 0.5)
    lum = np.where(d > 0.07, 1.0, 0.7).astype(np.float32)
    l, a = finish(lum, m, 128)
    save("star5", to_rgba(l, a), tint=(255, 225, 120), bright=1.3)


def gen_splat(seed=97):
    rng = np.random.default_rng(seed)
    X, Y = grid(S * SS)
    n = 22
    ang = np.arange(n) / n * math.tau + rng.uniform(-0.25, 0.25, n)
    dist = rng.uniform(0.42, 0.88, n)
    rad = rng.uniform(0.04, 0.095, n)
    late = rng.uniform(0.0, 0.12, n)
    cn = 9
    cang = rng.uniform(0, math.tau, cn)
    frames = []
    for i in range(16):
        t = i / 15
        cs = []
        for k in range(n):
            e = ease_out((t - late[k]) / 0.55, 2.4)
            sh = 1 - float(smoothstep(0.4, 1.0, t))
            dd = dist[k] * e
            for j, (f, rs) in enumerate(((1.0, 1.0), (0.86, 0.78), (0.72, 0.55), (0.58, 0.36))):  # 머리 + 줄어드는 꼬리
                tail = 1 - float(smoothstep(0.25, 0.7, t)) if j else 1
                cs.append((math.cos(ang[k]) * dd * f, math.sin(ang[k]) * dd * f, rad[k] * rs * sh * tail))
        cr = 1 - float(smoothstep(0.02, 0.5, t))
        for k in range(cn):
            cs.append((math.cos(cang[k]) * 0.16 * cr, math.sin(cang[k]) * 0.16 * cr, 0.2 * cr))
        m = circles(X, Y, cs)
        d = depth(m)
        lum, al = bands(m, d, 0.03, 0.03)
        if i == 15:
            al *= 0
        frames.append(to_rgba(*finish(lum, al)))
    save("splat", sheet(frames), tint=(120, 200, 90), bright=1.2)


GEN = {
    "burst_star": gen_burst_star,
    "boom": lambda: gen_boom("boom", 3, 24, 0.0),
    "boom_b": lambda: gen_boom("boom_b", 17, 30, 0.1),
    "smoke_a": lambda: gen_smoke("smoke_a", 11, 15, 1.0, 0.14),
    "smoke_b": lambda: gen_smoke("smoke_b", 29, 19, 1.5, 0.05),
    "shock": gen_shock,
    "slash_arc": lambda: gen_slash("slash_arc", 9, 1),
    "claw": lambda: gen_slash("claw", 13, 3),
    "flame": gen_flame,
    "bolt": gen_bolt,
    "ice_burst": gen_ice,
    "circle_rune": gen_circle_rune,
    "circle_warn": gen_circle_warn,
    "runes": gen_runes,
    "crack": gen_crack,
    "frost": gen_frost,
    "flare": gen_flare,
    "hex": gen_hex,
    "chevron": gen_chevron,
    "star5": gen_star5,
    "splat": gen_splat,
    "blot": gen_blot,
    "ring": gen_ring,
    "glow": gen_glow,
    "spark": gen_spark,
    "twinkle": gen_twinkle,
    "windline": gen_windline,
    "rays": gen_rays,
    "swirl": gen_swirl,
    "beam_energy": gen_beam,
    "beam_soft": gen_beam_soft,
    "trail": gen_trail,
    "beam_glow": gen_beam_glow,
    "beam_cap": gen_beam_cap,
    "sector_60": lambda: gen_sector(60),
    "sector_90": lambda: gen_sector(90),
    "sector_120": lambda: gen_sector(120),
    "chips": gen_chips,
    "bubble": gen_bubble,
    "plus": gen_plus,
}

if __name__ == "__main__":
    names = sys.argv[1:] or list(GEN)
    for nm in names:
        GEN[nm]()
