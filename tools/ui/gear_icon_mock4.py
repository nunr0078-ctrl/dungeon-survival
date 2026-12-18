# 장비 아이콘 시안 4 (12-18 밤, 사용자 「강화 수치는 C(오른쪽 아래)로 — 대신 강화 수치마다 숫자 색만 다르게」)
#   G1 · 무채색 바탕 · 오른쪽 아래 +N · 숫자 색 3안
#     안1 한 줄기(흰 → 금 → 주황 → 빨강, 한 강마다 조금씩, +10 부터 빛)  ← 장비 단계 이름 색(회·흰·초록·파랑·보라·주황)과 안 겹침
#     안2 세 강씩 묶음(흰·초록·파랑·보라·주황·빨강) — 흔한 방식이지만 단계 이름 색과 겹침
#     안3 강마다 전부 다른 색(무지개)
import os, sys, importlib.util
import numpy as np, cv2
from PIL import Image, ImageDraw, ImageFont, ImageFilter
HERE = os.path.dirname(os.path.abspath(__file__))
def load(n):
    sp = importlib.util.spec_from_file_location(n, os.path.join(HERE, n + ".py")); m = importlib.util.module_from_spec(sp); sp.loader.exec_module(m); return m
g = load("gear_icon_mock"); s = g.s
FONT = "/usr/share/fonts/opentype/noto/NotoSerifCJK-Black.ttc"
if not os.path.exists(FONT):
    FONT = "/usr/share/fonts/opentype/noto/NotoSerifCJK-Bold.ttc"

# (r,g,b), 빛(0=없음)
LADDER = [
    (236, 236, 236), (242, 236, 214), (246, 230, 188), (250, 222, 160), (255, 212, 128),
    (255, 198, 100), (255, 182, 82), (255, 162, 70), (255, 140, 62), (255, 118, 58),
    (255, 96, 62), (250, 76, 74), (242, 58, 92), (232, 50, 122), (255, 70, 56),
]
LADDER_GLOW = [0] * 9 + [.5, .6, .7, .85, 1.0, 1.4]
BANDS = [(236, 236, 236)] * 3 + [(140, 226, 140)] * 3 + [(120, 172, 255)] * 3 + [(200, 130, 255)] * 3 + [(255, 172, 70)] * 2 + [(255, 78, 66)]
BANDS_GLOW = [0] * 12 + [0, 0, 1.2]
RAINBOW = [
    (236, 236, 236), (200, 236, 200), (140, 222, 140), (120, 212, 228), (110, 162, 250),
    (160, 130, 250), (200, 120, 250), (250, 120, 220), (255, 120, 150), (255, 92, 92),
    (255, 142, 70), (255, 190, 60), (255, 226, 80), (255, 246, 170), (255, 255, 255),
]
RAINBOW_GLOW = [0] * 13 + [.8, 1.4]
SCHEMES = [("안1 한 줄기 (흰→금→주황→빨강, +10부터 빛)", LADDER, LADDER_GLOW),
           ("안2 세 강씩 묶음 (흰·초록·파랑·보라·주황·빨강)", BANDS, BANDS_GLOW),
           ("안3 강마다 다른 색 (무지개)", RAINBOW, RAINBOW_GLOW)]


def badge(icon_bgr, n, col, glow, scale=.18):
    pil = Image.fromarray(cv2.cvtColor(icon_bgr, cv2.COLOR_BGR2RGB)).convert("RGBA")
    W = pil.size[0]
    text = "+%d" % n
    f = ImageFont.truetype(FONT, int(W * scale))
    d0 = ImageDraw.Draw(pil)
    bb = d0.textbbox((0, 0), text, font=f); tw, th = bb[2] - bb[0], bb[3] - bb[1]
    x, y = W - tw - int(W * .1) - bb[0], W - th - int(W * .12) - bb[1]
    if glow > 0:
        gl = Image.new("RGBA", pil.size, (0, 0, 0, 0))
        ImageDraw.Draw(gl).text((x, y), text, font=f, fill=col + (int(150 * min(1, glow)),), stroke_width=W // 30, stroke_fill=col + (int(150 * min(1, glow)),))
        gl = gl.filter(ImageFilter.GaussianBlur(W * .022 * (1 + .4 * glow)))
        pil = Image.alpha_composite(pil, gl)
    lay = Image.new("RGBA", pil.size, (0, 0, 0, 0))
    ImageDraw.Draw(lay).text((x, y), text, font=f, fill=col + (255,), stroke_width=max(2, W // 50), stroke_fill=(12, 8, 6, 255))
    out = Image.alpha_composite(pil, lay).convert("RGB")
    return cv2.cvtColor(np.array(out), cv2.COLOR_RGB2BGR)


if __name__ == "__main__":
    srcd, od = sys.argv[1], sys.argv[2]
    im = cv2.imread(os.path.join(srcd, "gp1.jpg")); w = im.shape[1]
    rgb, a = g.g1(g.cut(im[:, :w // 2]), 440)
    base = cv2.resize(s.on_bg(g.compose(rgb, a, 1, 440, neutral=True)), (256, 256), interpolation=cv2.INTER_AREA)
    T, G = 96, 10
    rowH = T + 70 + 58 + 24
    W = 40 + 15 * (T + G) + 20
    sheet = np.full((70 + 3 * rowH + 10, W, 3), 22, np.uint8)
    sheet = s.label(sheet, "장비 아이콘 시안 4 — 강화 수치는 오른쪽 아래(C), 숫자 색만 강마다 다르게 · +1 ~ +15", 40, 16, 24)
    for r, (nm, cols, glows) in enumerate(SCHEMES):
        y0 = 70 + r * rowH
        sheet = s.label(sheet, nm, 40, y0, 19, (240, 214, 150))
        for i in range(15):
            ic = badge(base, i + 1, cols[i], glows[i])
            x0 = 40 + i * (T + G)
            sheet[y0 + 34:y0 + 34 + T, x0:x0 + T] = cv2.resize(ic, (T, T), interpolation=cv2.INTER_AREA)
            sm = badge(cv2.resize(base, (174, 174), interpolation=cv2.INTER_AREA), i + 1, cols[i], glows[i], .27)
            sm = cv2.resize(sm, (58, 58), interpolation=cv2.INTER_AREA)
            sheet[y0 + 40 + T:y0 + 40 + T + 58, x0 + (T - 58) // 2:x0 + (T - 58) // 2 + 58] = sm
        sheet = s.label(sheet, "위: 크게 · 아래: 가방 칸 크기(58px, 게임에선 숫자를 글자로 따로 올려 작은 칸에서도 크게)", 40, y0 + 44 + T + 58, 14, (150, 146, 140))
    cv2.imwrite(os.path.join(od, "장비아이콘_시안4_강수색.png"), sheet)
    print("ok")
