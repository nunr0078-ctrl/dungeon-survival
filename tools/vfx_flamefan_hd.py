# LX Faultline 「땅에서 솟는 불꽃 부채」(FL.B1·B2) · 불 다발(FL.Jet) 우리 고해상도판 (12-18 밤)
#   원본: 2×2(칸당 512) · 4×4(칸당 256) → 운석·화염구에서 크게 펴지면 뭉개짐 → 한 프레임 = 한 장 1024px 로 새로 그림
#   모양은 원본 흐름을 따름: 흰 짧은 가시 → 주황 부채가 커짐 → 끝이 붉게 → 검붉은 불씨 줄로 끊겨 흩어짐
#   밑동 = 그림 가운데(입자·판 중심이 땅에 오게). python3 tools/vfx_flamefan_hd.py → assets/vfx_hd/flamefan_hd_0..7.png · flamejet_hd_0..7.png
import os, math, random
import numpy as np
import cv2
import cairocffi as cairo

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "assets", "vfx_hd")
os.makedirs(OUT, exist_ok=True)
S = 1024

RAMP = [(0.0, (1.0, 0.99, 0.94)), (0.25, (1.0, 0.86, 0.45)), (0.5, (1.0, 0.55, 0.13)), (0.75, (0.86, 0.22, 0.04)), (1.0, (0.35, 0.06, 0.02))]


def col(h):
    h = min(max(h, 0), 1)
    for (a, ca), (b, cb) in zip(RAMP, RAMP[1:]):
        if h <= b:
            k = (h - a) / (b - a)
            return tuple(ca[i] + (cb[i] - ca[i]) * k for i in range(3))
    return RAMP[-1][1]


def spikes(seed, n, spread, wide):
    rnd = random.Random(seed)
    out = []
    for i in range(n):
        u = rnd.uniform(-1, 1)
        ang = math.copysign(abs(u) ** 1.35, u) * math.radians(spread)  # 가운데(위)로 몰림
        out.append(dict(ang=ang, L=rnd.uniform(0.45, 1.0) * (1 - 0.35 * abs(u)), w=rnd.uniform(0.6, 1.4) * wide,
                        bend=rnd.uniform(-0.18, 0.18), off=rnd.uniform(-0.05, 0.05), ph=rnd.uniform(0, 1), dash=rnd.uniform(0.6, 1.4)))
    return out


def stroke(ctx, cx, cy, sp, R, heat0, heat1, alpha, segs=None):
    """밑동(cx,cy)에서 ang 방향으로 길이 R·L 가늘어지는 불 혀 — 곡선 + 그라데이션"""
    L = R * sp["L"]
    a = sp["ang"]
    dx, dy = math.sin(a), -math.cos(a)
    nx, ny = -dy, dx
    bx, by = cx + sp["off"] * R * nx, cy + sp["off"] * R * ny
    tipx, tipy = bx + dx * L + nx * sp["bend"] * L, by + dy * L + ny * sp["bend"] * L
    w = sp["w"] * R * 0.085
    pieces = segs or [(0.0, 1.0)]
    for s0, s1 in pieces:
        def P(t, side):
            # 2차 곡선 위의 점 + 두께(밑동 굵고 끝 0)
            mx, my = bx + dx * L * 0.5 + nx * sp["bend"] * L * 0.9, by + dy * L * 0.5 + ny * sp["bend"] * L * 0.9
            x = (1 - t) ** 2 * bx + 2 * (1 - t) * t * mx + t * t * tipx
            y = (1 - t) ** 2 * by + 2 * (1 - t) * t * my + t * t * tipy
            ww = w * (1 - t) ** 0.9 * (0.4 + 0.6 * math.sin(math.pi * min(1, t * 3 + 0.2)))
            if segs:  # 끊긴 불씨 줄: 조각마다 양끝이 뾰족(네모 끝 없게)
                ww *= math.sin(math.pi * min(1, max(0, (t - s0) / max(s1 - s0, 1e-4)))) ** 0.7
            return x + nx * ww * side, y + ny * ww * side
        steps = 18
        ctx.move_to(*P(s0, 1))
        for k in range(1, steps + 1):
            ctx.line_to(*P(s0 + (s1 - s0) * k / steps, 1))
        for k in range(steps, -1, -1):
            ctx.line_to(*P(s0 + (s1 - s0) * k / steps, -1))
        ctx.close_path()
        x0, y0 = P(s0, 0); x1, y1 = P(s1, 0)
        g = cairo.LinearGradient(x0, y0, x1, y1)
        for k in range(5):
            t = s0 + (s1 - s0) * k / 4
            c = col(heat0 + (heat1 - heat0) * t)
            g.add_color_stop_rgba(k / 4, c[0], c[1], c[2], alpha * (1 - 0.5 * t))
        ctx.set_source(g)
        ctx.fill()


def render(draw):
    surf = cairo.ImageSurface(cairo.FORMAT_ARGB32, S, S)
    ctx = cairo.Context(surf)
    ctx.set_antialias(cairo.ANTIALIAS_BEST)
    draw(ctx)
    buf = np.frombuffer(surf.get_data(), np.uint8).reshape(S, S, 4).astype(np.float32)  # BGRA 미리곱
    a = buf[..., 3:4] / 255
    rgb = np.where(a > 0, buf[..., :3] / np.maximum(a, 1e-4), 0)
    return rgb, a[..., 0]


def glowify(rgb, a, k=0.55, sig=14):
    """뒤 번짐 한 겹(같은 색이 흐리게 퍼짐)"""
    pre = rgb * a[..., None]
    gp = cv2.GaussianBlur(pre, (0, 0), sig)
    ga = cv2.GaussianBlur(a, (0, 0), sig) * k
    out_a = a + ga * (1 - a)
    out = (pre + gp * k * (1 - a[..., None])) / np.maximum(out_a[..., None], 1e-4)
    return np.clip(out, 0, 255), np.clip(out_a, 0, 1)


def save(name, rgb, a):
    img = np.dstack([rgb, a * 255]).astype(np.uint8)
    img[:3, :, 3] = 0; img[-3:, :, 3] = 0; img[:, :3, 3] = 0; img[:, -3:, 3] = 0
    cv2.imwrite(os.path.join(OUT, name + ".png"), img)
    return img


# 프레임 표: 반지름(칸 반 기준) · 밑동 열 · 끝 열 · 투명 · 끊김(불씨 줄) · 굵기
FAN = [
    (0.36, 0.00, 0.20, 1.0, 0, 1.15),
    (0.52, 0.12, 0.55, 1.0, 0, 1.1),
    (0.68, 0.25, 0.75, 0.98, 0, 1.0),
    (0.80, 0.40, 0.90, 0.92, 0, 0.85),
    (0.88, 0.62, 0.98, 0.85, 1, 0.55),
    (0.93, 0.72, 1.0, 0.7, 2, 0.45),
    (0.96, 0.80, 1.0, 0.5, 3, 0.38),
    (0.98, 0.86, 1.0, 0.28, 4, 0.32),
]


def dashes(sp, level):
    if level == 0:
        return None
    rnd = random.Random(int(sp["ph"] * 1e6) + level)
    out, t = [], rnd.uniform(0.05, 0.25) * level / 2
    while t < 1:
        ln = rnd.uniform(0.06, 0.18) * sp["dash"] * (1.2 - 0.15 * level)
        out.append((t, min(1, t + ln)))
        t += ln + rnd.uniform(0.05, 0.14) * level
    return out


def fan():
    sps = spikes(7, 60, 80, 1.0)
    thin = spikes(8, 50, 88, 0.4)
    imgs = []
    for f, (rad, h0, h1, al, brk, wk) in enumerate(FAN):
        R = rad * S * 0.5 * 1.05
        def draw(ctx):
            cx, cy = S / 2, S / 2 + S * 0.02
            for sp in thin:
                s2 = dict(sp, L=sp["L"] * 1.08, w=sp["w"] * wk)
                stroke(ctx, cx, cy, s2, R, min(1, h0 + 0.1), 1.0, al * 0.8, dashes(sp, brk + (1 if f >= 3 else 0)))
            for sp in sps:
                s2 = dict(sp, w=sp["w"] * wk)
                stroke(ctx, cx, cy, s2, R, h0, h1, al, dashes(sp, brk))
            if f < 4:  # 밑동 번쩍
                ctx.save(); ctx.translate(cx, cy); ctx.scale(1, 0.45)
                g = cairo.RadialGradient(0, 0, 0, 0, 0, R * 0.5)
                c = col(h0)
                g.add_color_stop_rgba(0, c[0], c[1], c[2], 0.9 * (1 - f / 4))
                g.add_color_stop_rgba(1, c[0], c[1], c[2], 0)
                ctx.set_source(g); ctx.arc(0, 0, R * 0.5, 0, math.tau); ctx.fill(); ctx.restore()
        rgb, a = render(draw)
        rgb, a = glowify(rgb * 1.0, a, 0.5 if f < 4 else 0.3)
        imgs.append(save("flamefan_hd_%d" % f, rgb, a))
    return imgs


JET = [(0.30, 0.0, 0.3, 1, 0), (0.50, 0.1, 0.6, 1, 0), (0.68, 0.25, 0.8, 1, 0), (0.80, 0.4, 0.92, 0.95, 0),
       (0.88, 0.6, 1.0, 0.85, 1), (0.93, 0.72, 1.0, 0.7, 2), (0.96, 0.8, 1.0, 0.5, 3), (0.98, 0.86, 1.0, 0.3, 4)]


def jet():
    sps = spikes(21, 34, 28, 1.25)
    imgs = []
    for f, (rad, h0, h1, al, brk) in enumerate(JET):
        R = rad * S * 0.5 * 1.1
        def draw(ctx):
            cx, cy = S / 2, S / 2 + S * 0.02
            for sp in sps:
                stroke(ctx, cx, cy, sp, R, h0, h1, al, dashes(sp, brk))
        rgb, a = render(draw)
        rgb, a = glowify(rgb, a, 0.5 if f < 4 else 0.3)
        imgs.append(save("flamejet_hd_%d" % f, rgb, a))
    return imgs


def preview(imgs, path):
    cells = []
    for im in imgs:
        al = im[..., 3:4].astype(np.float32) / 255
        c = 28 * (1 - al) + im[..., :3].astype(np.float32) * al
        cells.append(cv2.resize(c.astype(np.uint8), (256, 256), interpolation=cv2.INTER_AREA))
    cv2.imwrite(path, np.hstack(cells))


if __name__ == "__main__":
    a = fan(); b = jet()
    preview(a, "/tmp/fan_prev.jpg"); preview(b, "/tmp/jet2_prev.jpg")
    print("ok")
