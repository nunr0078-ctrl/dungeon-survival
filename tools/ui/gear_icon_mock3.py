# 장비 아이콘 시안 3 (12-18 밤, 사용자 「G1 이 낫긴 한데 배경 색이 짜쳐 — 색으로 말고 한쪽 위에 강수 +1 +2」)
#   G1(3D 꽉 차게 + 덧칠) · 바탕은 무채색 · 강화 수치를 모서리에: 3안(A 오른쪽 위 금빛 숫자 / B 왼쪽 위 작은 판 / C 오른쪽 아래 숫자)
import os, sys, importlib.util
import numpy as np, cv2
from PIL import Image, ImageDraw, ImageFont
HERE = os.path.dirname(os.path.abspath(__file__))
def load(n):
    sp = importlib.util.spec_from_file_location(n, os.path.join(HERE, n + ".py")); m = importlib.util.module_from_spec(sp); sp.loader.exec_module(m); return m
g = load("gear_icon_mock"); s = g.s
S = 512
FONT = "/usr/share/fonts/opentype/noto/NotoSerifCJK-Black.ttc"
if not os.path.exists(FONT):
    FONT = "/usr/share/fonts/opentype/noto/NotoSerifCJK-Bold.ttc"


def badge(icon_bgr, text, mode):
    """icon_bgr: 256 BGR. 강수 표시를 그려 넣음"""
    pil = Image.fromarray(cv2.cvtColor(icon_bgr, cv2.COLOR_BGR2RGB)).convert("RGBA")
    W = pil.size[0]
    lay = Image.new("RGBA", pil.size, (0, 0, 0, 0)); d = ImageDraw.Draw(lay)
    if mode == "A":  # 오른쪽 위 금빛 숫자(검은 테)
        f = ImageFont.truetype(FONT, int(W * .2))
        bb = d.textbbox((0, 0), text, font=f); tw = bb[2] - bb[0]
        x, y = W - tw - int(W * .11), int(W * .06)
        d.text((x, y), text, font=f, fill=(255, 222, 140, 255), stroke_width=max(3, W // 60), stroke_fill=(20, 12, 6, 255))
    elif mode == "B":  # 왼쪽 위 작은 판(검정 + 금테)
        f = ImageFont.truetype(FONT, int(W * .15))
        bb = d.textbbox((0, 0), text, font=f); tw, th = bb[2] - bb[0], bb[3] - bb[1]
        x0, y0 = int(W * .09), int(W * .09); pw, ph = tw + int(W * .08), th + int(W * .07)
        d.rounded_rectangle((x0, y0, x0 + pw, y0 + ph), radius=int(W * .04), fill=(10, 9, 12, 225), outline=(214, 170, 90, 255), width=max(2, W // 110))
        d.text((x0 + (pw - tw) / 2 - bb[0], y0 + (ph - th) / 2 - bb[1]), text, font=f, fill=(255, 226, 150, 255))
    else:  # C 오른쪽 아래
        f = ImageFont.truetype(FONT, int(W * .18))
        bb = d.textbbox((0, 0), text, font=f); tw, th = bb[2] - bb[0], bb[3] - bb[1]
        x, y = W - tw - int(W * .12), W - th - int(W * .16)
        d.text((x, y), text, font=f, fill=(255, 236, 190, 255), stroke_width=max(3, W // 60), stroke_fill=(20, 12, 6, 255))
    out = Image.alpha_composite(pil, lay).convert("RGB")
    return cv2.cvtColor(np.array(out), cv2.COLOR_RGB2BGR)


if __name__ == "__main__":
    srcd, od = sys.argv[1], sys.argv[2]
    shots = []
    for i in range(1, 5):
        im = cv2.imread(os.path.join(srcd, "gp%d.jpg" % i)); w = im.shape[1]
        shots += [im[:, :w // 2], im[:, w // 2:]]
    names = ["넘버스 장검", "방패", "지팡이", "메이스", "활", "단검", "창", "강철 장검"]
    plus = ["+12", "+7", "+3", "+9", "", "+15", "+5", "+1"]
    T, G = 150, 20
    H = 60 + 3 * (T + 56) + 120
    sheet = np.full((H, 40 + 8 * (T + G) + 20, 3), 22, np.uint8)
    sheet = s.label(sheet, "장비 아이콘 시안 3 — 3D 꽉 차게 + 덧칠 · 무채색 바탕 · 강화 수치 표시 3안 (활 = 0강, 표시 없음)", 40, 14, 24)
    base = []
    for i, im in enumerate(shots):
        rgb, a = g.g1(g.cut(im), 440)
        ic = g.compose(rgb, a, 1, 440, neutral=True)
        base.append(cv2.resize(s.on_bg(ic), (256, 256), interpolation=cv2.INTER_AREA))
    small = []
    for r, mode in enumerate(("A", "B", "C")):
        y0 = 60 + r * (T + 56)
        for i, b in enumerate(base):
            ic = badge(b, plus[i], mode) if plus[i] else b
            x0 = 40 + i * (T + G)
            sheet[y0:y0 + T, x0:x0 + T] = cv2.resize(ic, (T, T), interpolation=cv2.INTER_AREA)
            sheet = s.label(sheet, "%s %s %s" % (mode, names[i], plus[i]), x0 + 2, y0 + T + 4, 16, (200, 196, 186))
            if mode == "A":
                cv2.imwrite(os.path.join(od, "gear3_%d.png" % i), ic)
            small.append(cv2.resize(ic, (58, 58), interpolation=cv2.INTER_AREA))
    y0 = 60 + 3 * (T + 56)
    sheet = s.label(sheet, "가방 칸 크기(58px) — A · B · C", 40, y0, 20, (240, 214, 150))
    for j, o in enumerate(small):
        x = 40 + (j % 8) * 64 + (j // 8) * 540
        if x + 58 > sheet.shape[1]:
            continue
        sheet[y0 + 34:y0 + 92, x:x + 58] = o
    cv2.imwrite(os.path.join(od, "장비아이콘_시안3_강수표시.png"), sheet)
    print("ok")
