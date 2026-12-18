# 「빛 타격 별」 (12-13 새벽, 사용자 B안: 「만화풍이 들어가는 순간 이펙트가 튄다」 → 먹선 없이 휘두르기와 같은 결)
#   휘두르기(ig_slash_* · ig_cut*)와 똑같이 흑백으로 굽고 색은 엔진에서 칠한다(§11.3):
#     ig_glow<모양>_core : 가는 흰 가시 + 흰 점 심지 — P.hot 로 칠함
#     ig_glow<모양>_glow : 같은 모양의 넓은 번짐            — P.main 으로 칠함
#   모양: s(큰 별) · x(십자 번쩍) · b(둥근 터짐 + 빛 고리)  — 가시 배치는 vfx_hitstar.py 의 spec 과 같다
#   4x4 플립북(칸 256px): 0~5 칸 튀어나옴 → 6~11 칸 가시가 가늘어지며 파편이 흩어짐 → 12~15 칸 사라짐
#   python3 tools/vfx_hitglow.py → assets/vfx_ig/
import os, math, random, numpy as np
from PIL import Image, ImageDraw, ImageFilter
import importlib.util
spec_mod = importlib.util.spec_from_file_location("hs", os.path.join(os.path.dirname(__file__), "vfx_hitstar.py"))
hs = importlib.util.module_from_spec(spec_mod); spec_mod.loader.exec_module(hs)
OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "vfx_ig")
C, G, SS = 256, 4, 3

def shape(f, spec, ring, core):
    S = C * SS
    im = Image.new("L", (S, S), 0)
    d = ImageDraw.Draw(im)
    cx = cy = S / 2
    R = S * 0.46
    spikes, chips = spec
    if f <= 5:
        g = 1 - (1 - (f + 1) / 6) ** 2.2
        thin = 1.0
    else:
        g = 1.0 + (f - 5) * 0.012
        thin = max(0.0, 1 - (f - 5) / 10) ** 1.3
    alpha = 1.0 if f < 11 else max(0.0, 1 - (f - 10) / 5)
    A = int(255 * alpha)
    wm = 0.42 if core else 1.0   # 심지는 가늘게
    lm = 0.92 if core else 1.0
    corer = (0.07 if core else 0.15) * (0.6 + 0.4 * g) * (0.4 + 0.6 * thin)
    for a, L, w in spikes:
        ww = w * wm * (0.25 + 0.75 * thin)
        if ww <= 0.003:
            continue
        d.polygon(hs.poly_spike(cx, cy, a, 0.0, max(corer, L * g * lm), ww, R), fill=A)
    rr = corer * R
    d.ellipse([cx - rr, cy - rr, cx + rr, cy + rr], fill=A)
    if ring and f >= 1:
        rk = min(1.0, (f - 1) / 9)
        rr = (0.45 + 0.5 * rk ** 0.6) * R
        wdt = max(1, int(R * (0.022 if core else 0.06) * (1 - rk * 0.8) + 1))
        for i in range(7):
            a0 = i * 360 / 7 + 8
            d.arc([cx - rr, cy - rr, cx + rr, cy + rr], a0, a0 + 360 / 7 * 0.62, fill=int(A * (1 - rk * 0.5)), width=wdt)
    if f >= 4:
        k = (f - 4) / 11
        for a, sp, sz in chips:
            r = (0.35 + sp * 0.7 * k ** 0.7) * R
            x, y = cx + math.cos(a) * r, cy + math.sin(a) * r
            s = sz * R * (1 - k * 0.7) * (0.55 if core else 1.0)
            d.ellipse([x - s, y - s, x + s, y + s], fill=A)
    im = im.resize((C, C), Image.LANCZOS)
    if core:
        # 심지: 아주 살짝만 번져 가장자리가 부드럽게(만화 선처럼 딱 끊기지 않게)
        im = Image.fromarray(np.maximum(np.array(im), np.array(im.filter(ImageFilter.GaussianBlur(1.2 * C / 256)))))
    else:
        a1 = np.array(im.filter(ImageFilter.GaussianBlur(5 * C / 256)), np.float32)
        a2 = np.array(im.filter(ImageFilter.GaussianBlur(14 * C / 256)), np.float32)
        im = Image.fromarray(np.clip(a1 * 0.75 + a2 * 1.1, 0, 255).astype(np.uint8))
    return im

def sheet(spec, ring, core):
    W = C * G
    out = Image.new("L", (W, W), 0)
    for f in range(16):
        r, c = divmod(f, G)
        out.paste(shape(f, spec, ring, core), (c * C, r * C))
    return Image.merge("RGBA", (Image.new("L", out.size, 255),) * 3 + (out,))

if __name__ == "__main__":
    specs = {"s": (hs.spikes_spec(), False), "x": (hs.spec_cross(), False), "b": (hs.spec_burst(), True)}
    for k, (sp, ring) in specs.items():
        sheet(sp, ring, True).save(os.path.join(OUT, "ig_glow%s_core.png" % k))
        sheet(sp, ring, False).save(os.path.join(OUT, "ig_glow%s_glow.png" % k))
    print("ok")
