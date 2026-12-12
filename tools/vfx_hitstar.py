# 애니풍 「타격 별」 + 「집중선」 텍스처 (12-12 밤, 사용자 참고 릴스: 손으로 그린 4겹 타격 별 · 아케인 아틀리에 타격 고리·방사선)
#   ig_hit_<색> : 4겹(먹선 → 본색 → 밝은 결 → 흰 심지)으로 그린 뾰족한 타격 별. 색을 구워 넣음(엔진에서 흰색으로 칠함)
#                 0~5칸 튀어나옴 → 6~11칸 가시가 가늘어지며 파편이 날아감 → 12~15칸 사라짐
#   ig_hitx_<색> : 십자 번쩍(가벼운 타격) · ig_hitb_<색> : 둥근 터짐 + 깨진 고리(무거운 타격·절정)
#   ig_burstlines : 흰 집중선(가운데서 바깥으로 쭉 뻗는 선들) — 엔진에서 색을 칠함
#   python3 tools/vfx_hitstar.py → assets/vfx_ig/
import os, math, random, numpy as np
from PIL import Image, ImageDraw
OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "vfx_ig")
C, G, SS = 256, 4, 4  # 칸 크기, 4x4, 4배로 그려 줄임(계단 없애기)

PAL = {  # VfxLayers.PAL 과 같은 값(hot, main, deep, dark)
    "shadow": ((245, 225, 255), (160, 70, 240), (90, 30, 170), (14, 8, 24)),
    "ember": ((255, 240, 210), (255, 120, 34), (240, 88, 24), (30, 21, 16)),
    "steel": ((255, 250, 240), (255, 170, 90), (230, 100, 50), (40, 30, 26)),
    "blood": ((255, 230, 225), (235, 40, 50), (150, 15, 25), (30, 6, 8)),
    "holy": ((255, 252, 235), (255, 215, 110), (235, 160, 60), (60, 46, 24)),
    "venom": ((240, 255, 220), (120, 220, 70), (60, 150, 40), (20, 34, 16)),
    "frost": ((240, 252, 255), (110, 200, 255), (60, 120, 230), (22, 34, 52)),
    "storm": ((250, 245, 255), (180, 140, 255), (110, 70, 240), (26, 20, 44)),
    "wind": ((245, 255, 240), (140, 235, 160), (50, 170, 140), (16, 36, 32)),
    "arcane": ((240, 246, 255), (100, 150, 255), (60, 70, 225), (14, 18, 48)),
}

def lerp(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))

def spikes_spec(seed=7):
    rnd = random.Random(seed)
    n = 11
    out = []
    for k in range(n):
        a = 2 * math.pi * k / n + rnd.uniform(-0.18, 0.18)
        L = rnd.uniform(0.5, 0.78)
        if k in (1, 5, 8):
            L = rnd.uniform(0.9, 1.0)  # 긴 가시 셋(방향감)
        w = rnd.uniform(0.11, 0.18) * (1.3 if L > 0.85 else 1)
        out.append((a, L, w))
    chips = [(rnd.uniform(0, 2 * math.pi), rnd.uniform(0.5, 1.0), rnd.uniform(0.02, 0.04)) for _ in range(10)]
    return out, chips

def spec_cross(seed=11):
    # B 「십자 번쩍」: 길고 가는 가시 넷 + 짧은 가시 넷 — 가벼운 타격용(평타 1·2·3)
    rnd = random.Random(seed)
    base = math.radians(18)
    out = []
    for k in range(4):
        a = base + k * math.pi / 2 + rnd.uniform(-0.08, 0.08)
        out.append((a, rnd.uniform(0.92, 1.0) if k % 2 == 0 else rnd.uniform(0.7, 0.8), 0.075))
        out.append((a + math.pi / 4, rnd.uniform(0.32, 0.42), 0.06))
    chips = [(rnd.uniform(0, 2 * math.pi), rnd.uniform(0.6, 1.0), rnd.uniform(0.015, 0.03)) for _ in range(6)]
    return out, chips

def spec_burst(seed=5):
    # C 「둥근 터짐」: 짧고 굵은 가시 열여덟 + 깨진 고리 — 무거운 타격·스킬 절정용
    rnd = random.Random(seed)
    n = 18
    out = []
    for k in range(n):
        a = 2 * math.pi * k / n + rnd.uniform(-0.1, 0.1)
        L = rnd.uniform(0.42, 0.62) if k % 3 else rnd.uniform(0.7, 0.82)
        out.append((a, L, rnd.uniform(0.1, 0.15)))
    chips = [(rnd.uniform(0, 2 * math.pi), rnd.uniform(0.5, 1.0), rnd.uniform(0.025, 0.045)) for _ in range(14)]
    return out, chips

def poly_spike(cx, cy, a, r0, L, w, R):
    ca, sa = math.cos(a), math.sin(a)
    px, py = -sa, ca
    b1 = (cx + ca * r0 * R + px * w * R / 2, cy + sa * r0 * R + py * w * R / 2)
    b2 = (cx + ca * r0 * R - px * w * R / 2, cy + sa * r0 * R - py * w * R / 2)
    mid = (cx + ca * (r0 + (L - r0) * 0.45) * R + px * w * 0.32 * R, cy + sa * (r0 + (L - r0) * 0.45) * R + py * w * 0.32 * R)
    tip = (cx + ca * L * R, cy + sa * L * R)
    return [b1, mid, tip, b2]

def star_frame(f, pal, spec, ring=False):
    hot, main, deep, dark = pal
    S = C * SS
    im = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    cx = cy = S / 2
    R = S * 0.48
    spikes, chips = spec
    if f <= 5:
        g = 1 - (1 - (f + 1) / 6) ** 2.2
        thin = 1.0
    else:
        g = 1.0 + (f - 5) * 0.012
        thin = max(0.0, 1 - (f - 5) / 10) ** 1.3
    core = 0.24 * (0.6 + 0.4 * g) * (0.35 + 0.65 * thin)
    alpha = 1.0 if f < 11 else max(0.0, 1 - (f - 10) / 5)
    A = int(255 * alpha)
    layers = [  # (가시 폭 배수, 길이 배수, 심지 배수, 색)
        (1.55, 1.07, 1.25, dark + (int(A * 0.92),)),
        (1.0, 1.0, 1.0, main + (A,)),
        (0.55, 0.82, 0.72, lerp(main, hot, 0.55) + (A,)),
        (0.24, 0.55, 0.5, hot + (A,)),
    ]
    for wm, lm, cm, col in layers:
        for a, L, w in spikes:
            ww = w * wm * (0.25 + 0.75 * thin)
            if ww <= 0.004:
                continue
            d.polygon(poly_spike(cx, cy, a, core * 0.4, max(core, L * g * lm), ww, R), fill=col)
        rr = core * cm * R
        d.ellipse([cx - rr, cy - rr, cx + rr, cy + rr], fill=col)
    if ring and f >= 1:  # 깨진 고리(C): 바깥으로 커지며 가늘어짐
        rk = min(1.0, (f - 1) / 9)
        rr = (0.45 + 0.5 * rk ** 0.6) * R
        wdt = max(1, int(R * 0.06 * (1 - rk) + 1))
        for i in range(7):
            a0 = i * 360 / 7 + 8
            for col, ww in ((dark + (int(A * 0.85),), wdt + int(R * 0.02)), (main + (A,), wdt), (hot + (A,), max(1, wdt // 2))):
                d.arc([cx - rr, cy - rr, cx + rr, cy + rr], a0, a0 + 360 / 7 * 0.62, fill=col, width=ww)
    if f >= 4:  # 파편
        k = (f - 4) / 11
        for a, sp, sz in chips:
            r = (0.35 + sp * 0.7 * k ** 0.7) * R
            x, y = cx + math.cos(a) * r, cy + math.sin(a) * r
            s = sz * R * (1 - k * 0.7)
            for scale, col in ((1.6, dark + (int(A * 0.9),)), (1.0, main + (A,)), (0.45, hot + (A,))):
                q = s * scale
                d.polygon([(x + math.cos(a) * q * 1.8, y + math.sin(a) * q * 1.8), (x - math.sin(a) * q, y + math.cos(a) * q),
                           (x - math.cos(a) * q, y - math.sin(a) * q), (x + math.sin(a) * q, y - math.cos(a) * q)], fill=col)
    return im.resize((C, C), Image.LANCZOS)

def lines_frame(f, rnd_lines):
    S = C * SS
    im = Image.new("L", (S, S), 0)
    d = ImageDraw.Draw(im)
    cx = cy = S / 2
    R = S * 0.5
    k = (f + 1) / 16
    for a, r0, ln, w in rnd_lines:
        s = r0 + k * 0.45
        e = s + ln * (1 - k * 0.5)
        if s > 0.98:
            continue
        e = min(e, 0.99)
        ca, sa = math.cos(a), math.sin(a)
        px, py = -sa, ca
        ww = w * R * (1 - k * 0.6)
        val = int(255 * (1 - k) ** 0.8)
        d.polygon([(cx + ca * s * R + px * ww, cy + sa * s * R + py * ww), (cx + ca * e * R, cy + sa * e * R),
                   (cx + ca * s * R - px * ww, cy + sa * s * R - py * ww)], fill=val)
    return im.resize((C, C), Image.LANCZOS)

def sheet(frames, mode):
    W = C * G
    out = Image.new(mode, (W, W), (0, 0, 0, 0) if mode == "RGBA" else 0)
    for i, fr in enumerate(frames):
        r, c = divmod(i, G)
        out.paste(fr, (c * C, r * C))
    return out

if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    spec = spikes_spec()
    sb, sc = spec_cross(), spec_burst()
    for name, pal in PAL.items():
        sheet([star_frame(f, pal, spec) for f in range(16)], "RGBA").save(os.path.join(OUT, "ig_hit_%s.png" % name))
        sheet([star_frame(f, pal, sb) for f in range(16)], "RGBA").save(os.path.join(OUT, "ig_hitx_%s.png" % name))
        sheet([star_frame(f, pal, sc, ring=True) for f in range(16)], "RGBA").save(os.path.join(OUT, "ig_hitb_%s.png" % name))
    rnd = random.Random(3)
    lines = [(rnd.uniform(0, 2 * math.pi), rnd.uniform(0.18, 0.32), rnd.uniform(0.15, 0.32), rnd.uniform(0.006, 0.016)) for _ in range(34)]
    L = sheet([lines_frame(f, lines) for f in range(16)], "L")
    rgba = Image.merge("RGBA", (Image.new("L", L.size, 255),) * 3 + (L,))
    rgba.save(os.path.join(OUT, "ig_burstlines.png"))
    print("ok")
