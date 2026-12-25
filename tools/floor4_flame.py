#!/usr/bin/env python3
"""4층 떠 있는 불꽃 그림(4×4 열여섯 칸, 끊김 없이 도는 한 바퀴) — 시안 자리 1 의 물방울 모양 푸른 불꽃, 자리 10 의 보라 불꽃, 자리 6 의 창살 불
   python3 tools/floor4_flame.py <나갈 폴더>
   f4_soul · f4_soulv : 둥근 몸통 + 위로 꼬리 + 떨어져 나가는 방울, 아래에 흰 심지
   f4_fire            : 혀 셋짜리 큰 불(창살·벽 구멍)
"""
import sys, math
import numpy as np, cv2

N, PX, SS = 16, 256, 2


def smin(a, b, k):
    h = np.clip(0.5 + 0.5 * (b - a) / k, 0, 1)
    return b * (1 - h) + a * h - k * h * (1 - h)


def spine(X, Y, t, base, tip, r0, amp, ph, k=0.035, x0=0.0, lean=0.0, wave=1.15, pw=1.25):
    """밑이 둥글고 위가 가는 물방울. 물결이 아래에서 위로 올라감"""
    d = None
    for i in range(26):
        u = i / 25
        y = base + (tip - base) * u
        r = r0 * (1 - u) ** pw * (1 + 0.10 * math.sin(2 * math.pi * (u * 1.6 - t + ph)))
        x = x0 + lean * u + amp * (u ** 1.1) * math.sin(2 * math.pi * (u * wave - t + ph))
        c = np.hypot(X - x, (Y - y) * 0.94) - r
        d = c if d is None else smin(d, c, k)
    return d


def drops(X, Y, t, d, y0, y1, r, amp, ph, n=2, x0=0.0):
    for j in range(n):
        p = (t + j / n + ph) % 1
        y = y0 + (y1 - y0) * p ** 0.9
        rr = r * (1 - p) ** 0.8 * min(1, p * 6)
        x = x0 + amp * math.sin(2 * math.pi * (p * 0.9 + ph + j * 0.37))
        if rr > 0.004:
            c = np.hypot(X - x, (Y - y) * 0.62) - rr
            d = smin(d, c, 0.03)
    return d


def shade(d, core, pal, glow, gw):
    """겉 띠(밝음) → 속(조금 깊음) → 심지(흰)"""
    aa = 1.4 / (PX * SS)
    rim, body, deep, white, halo = [np.array(c, np.float32) / 255 for c in pal]
    a = np.clip(0.5 - d / (2 * aa), 0, 1)[..., None]
    s = lambda e0, e1, v: (lambda q: q * q * (3 - 2 * q))(np.clip((v - e0) / (e1 - e0), 0, 1))[..., None]
    col = rim + (body - rim) * s(0.008, 0.022, -d)
    col = col + (deep - col) * s(0.035, 0.075, -d) * 0.55
    col = col + (white - col) * s(-0.03, 0.028, -core)
    ga = glow * np.exp(-np.clip(d, 0, None) / gw)[..., None]
    alpha = a + (1 - a) * ga
    rgb = (col * a + halo * (1 - a) * ga) / np.clip(alpha, 1e-4, None)
    return np.concatenate([rgb, alpha], -1)


def sheet(fn, path):
    S = PX * SS
    ys, xs = np.mgrid[0:S, 0:S].astype(np.float32)
    X, Y = (xs + 0.5) / S - 0.5, 1 - (ys + 0.5) / S
    edge = np.clip(np.minimum(np.minimum(xs, S - 1 - xs), np.minimum(ys, S - 1 - ys)) / (S * 0.06), 0, 1)[..., None]  # 칸 가장자리는 0
    out = np.zeros((PX * 4, PX * 4, 4), np.float32)
    for f in range(N):
        im = fn(X, Y, f / N)
        im[..., 3:] *= edge
        pm = np.concatenate([im[..., :3] * im[..., 3:], im[..., 3:]], -1)
        pm = cv2.resize(pm, (PX, PX), interpolation=cv2.INTER_AREA)
        rgb = pm[..., :3] / np.clip(pm[..., 3:], 1e-4, None)
        r, c = divmod(f, 4)
        out[r * PX:(r + 1) * PX, c * PX:(c + 1) * PX] = np.concatenate([rgb, pm[..., 3:]], -1)
    u8 = (np.clip(out, 0, 1) * 255 + 0.5).astype(np.uint8)
    cv2.imwrite(path, cv2.cvtColor(u8, cv2.COLOR_RGBA2BGRA))
    print(path)


def soul(pal):
    def fn(X, Y, t):
        w = math.sin(2 * math.pi * t)
        d = spine(X, Y, t, 0.285, 0.70 + 0.035 * w, 0.165, 0.052, 0.0, pw=1.35)
        side = 0.05 * math.sin(2 * math.pi * (t + 0.3))
        d = smin(d, spine(X, Y, t, 0.36, 0.57 + 0.03 * math.sin(2 * math.pi * (t + 0.55)), 0.085, 0.03, 0.4, x0=0.055, lean=0.05 + side), 0.03)
        d = drops(X, Y, t, d, 0.66, 0.93, 0.046, 0.045, 0.1)
        # 몸통 아래 가장자리를 살짝 우글쭈글하게
        ang = np.arctan2(Y - 0.29, X)
        low = np.clip((0.42 - Y) / 0.1, 0, 1)
        d = d + low * 0.007 * np.sin(ang * 5 + 2 * math.pi * t) + low * 0.004 * np.sin(ang * 8 - 4 * math.pi * t)
        core = spine(X, Y, t, 0.255, 0.42 + 0.03 * math.sin(2 * math.pi * (t + 0.2)), 0.083, 0.022, 0.15, pw=1.1)
        return shade(d, core, pal, 0.34, 0.045)
    return fn


def fire(pal):
    def fn(X, Y, t):
        d = None
        # 흐트러지는 가장자리(위로 흘러감, 한 바퀴에 딱 맞게)
        n = 0.012 * np.sin(Y * 30 - 2 * math.pi * t * 2 + X * 11) + 0.008 * np.sin(Y * 52 - 2 * math.pi * t * 3 - X * 17)
        for x0, tip, r, ph, lean in ((0.0, 0.84, 0.155, 0.0, 0.0), (-0.135, 0.56, 0.105, 0.37, -0.03), (0.14, 0.62, 0.11, 0.68, 0.03), (0.07, 0.72, 0.07, 0.2, 0.03)):
            tp = tip + 0.05 * math.sin(2 * math.pi * (t + ph))
            c = spine(X, Y, t, 0.17, tp, r, 0.05, ph, x0=x0, lean=lean, pw=0.95)
            d = c if d is None else smin(d, c, 0.03)
        d = drops(X, Y, t, d, 0.72, 0.95, 0.036, 0.06, 0.05)
        d = drops(X, Y, t, d, 0.5, 0.8, 0.028, 0.04, 0.45, x0=-0.14)
        d = drops(X, Y, t, d, 0.55, 0.86, 0.028, 0.04, 0.75, x0=0.15)
        d = d + n * np.clip((Y - 0.2) / 0.3, 0, 1)
        core = None
        for x0, tip, r, ph in ((0.0, 0.55, 0.10, 0.1), (-0.10, 0.35, 0.06, 0.5), (0.11, 0.38, 0.06, 0.8)):
            c = spine(X, Y, t, 0.15, tip + 0.04 * math.sin(2 * math.pi * (t + ph)), r, 0.03, ph, x0=x0, pw=1.0)
            core = c if core is None else smin(core, c, 0.03)
        im = shade(d, core + 0.012, pal, 0.30, 0.05)
        # 밑은 창살로 스며듦
        im[..., 3:] *= np.clip((Y - 0.05) / 0.12, 0, 1)[..., None]
        return im
    return fn


if __name__ == "__main__":
    o = sys.argv[1]
    # 겉 띠 · 몸 · 깊은 데 · 심지 · 번짐
    sheet(soul([(150, 236, 255), (116, 220, 250), (72, 186, 240), (252, 255, 255), (70, 176, 255)]), o + "/f4_soul.png")
    sheet(soul([(196, 146, 255), (170, 110, 244), (136, 74, 224), (255, 244, 255), (150, 84, 255)]), o + "/f4_soulv.png")
    sheet(fire([(250, 122, 30), (255, 162, 44), (255, 190, 70), (255, 244, 190), (255, 96, 24)]), o + "/f4_fire.png")
