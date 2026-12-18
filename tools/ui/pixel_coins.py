# 금화·영혼석 아이콘(12-19, 사용자 「약간 픽셀 느낌에 땡그란 동전 — 평면으로 앞에서, 영혼석도 마찬가지」)
#   32×32 픽셀로 찍고(테두리 · 밝은 쪽 왼쪽 위 · 어두운 쪽 오른쪽 아래 · 안쪽 테 · 가운데 무늬 · 반짝 점) 8배 늘림(가장자리 그대로)
#   python3 tools/ui/pixel_coins.py <출력 폴더>
import math, os, sys
from PIL import Image

OUT = sys.argv[1] if len(sys.argv) > 1 else "/tmp/pixel_coins"
os.makedirs(OUT, exist_ok=True)
N = 32
C = 15.5  # 가운데


def hexc(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4)) + (255,)


def coin(pal, emblem, name):
    im = Image.new("RGBA", (N, N), (0, 0, 0, 0))
    px = im.load()
    R = 14.6
    for y in range(N):
        for x in range(N):
            dx, dy = x - C, y - C
            d = math.hypot(dx, dy)
            if d > R:
                continue
            # 빛: 왼쪽 위가 밝음
            lit = -(dx + dy) / (R * 1.414)
            if d > R - 1.3:
                col = pal["outline"]
            elif d > R - 3.0:  # 바깥 테(두께 2)
                col = pal["rim_hi"] if lit > 0.15 else (pal["rim_lo"] if lit < -0.25 else pal["rim"])
            elif d > R - 4.1:  # 안쪽 홈선
                col = pal["groove"]
            else:  # 면
                col = pal["face_hi"] if lit > 0.35 else (pal["face_lo"] if lit < -0.3 else pal["face"])
            px[x, y] = hexc(col)
    emblem(px, pal)
    # 반짝(왼쪽 위 테)
    for (x, y) in ((8, 6), (7, 7), (6, 8)):
        px[x, y] = hexc(pal["spark"])
    px[9, 5] = hexc(pal["spark"])
    big = im.resize((N * 8, N * 8), Image.NEAREST)
    big.save(os.path.join(OUT, name + ".png"))
    return big


def star(px, pal):  # 네 갈래 별(금화)
    pts = [(15, 9), (16, 9), (15, 10), (16, 10), (15, 11), (16, 11), (14, 12), (15, 12), (16, 12), (17, 12),
           (11, 14), (12, 14), (13, 14), (14, 14), (15, 14), (16, 14), (17, 14), (18, 14), (19, 14), (20, 14),
           (11, 15), (12, 15), (13, 15), (14, 15), (15, 15), (16, 15), (17, 15), (18, 15), (19, 15), (20, 15),
           (14, 16), (15, 16), (16, 16), (17, 16), (14, 13), (15, 13), (16, 13), (17, 13), (13, 15), (13, 14),
           (15, 17), (16, 17), (15, 18), (16, 18), (15, 19), (16, 19), (15, 20), (16, 20)]
    for (x, y) in pts:
        px[x, y] = hexc(pal["mark"])
    for (x, y) in ((15, 9), (15, 10), (11, 14), (12, 14), (14, 12), (13, 14)):
        px[x, y] = hexc(pal["mark_hi"])
    for (x, y) in ((16, 20), (16, 19), (20, 15), (19, 15), (17, 16)):
        px[x, y] = hexc(pal["mark_lo"])


def soul_flame(px, pal):  # 영혼 불꽃(물방울 — 아래 둥글고 위로 뾰족, 끝이 살짝 휨)
    shape = set()
    for y in range(N):
        for x in range(N):
            cx = C + (0.9 if y < 12 else 0)  # 끝이 오른쪽으로 살짝
            if math.hypot(x - C, y - 17.6) <= 4.9 or (7.5 <= y <= 17.6 and abs(x - cx) <= (y - 7.5) / 10.1 * 4.9):
                shape.add((x, y))
    for (x, y) in shape:
        inner = math.hypot(x - C, y - 18.2) <= 2.6 or (12 <= y <= 18 and abs(x - C) <= (y - 12) / 6 * 2.2)
        px[x, y] = hexc(pal["mark_hi"] if inner else pal["mark"])
    for (x, y) in shape:  # 테두리
        if any((nx, ny) not in shape for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1))):
            px[x, y] = hexc(pal["mark_lo"])
    px[14, 16] = hexc(pal["spark"])


def gem(px, pal):  # 둥근 보석(가운데 커다란 원석)
    for y in range(N):
        for x in range(N):
            d = math.hypot(x - C, y - C)
            if d <= 6.2:
                lit = -((x - C) + (y - C))
                px[x, y] = hexc(pal["mark_hi"] if lit > 3 else (pal["mark_lo"] if lit < -4 else pal["mark"]))
            elif d <= 7.2:
                px[x, y] = hexc(pal["groove"])
    for (x, y) in ((13, 12), (12, 13), (13, 13)):
        px[x, y] = hexc(pal["spark"])


GOLD = dict(outline="3a2408", rim="d79a2b", rim_hi="ffd76a", rim_lo="9c6516", groove="8a5a12", face="f2b83c", face_hi="ffe08a", face_lo="c88a24",
            mark="b8761a", mark_hi="ffe9a8", mark_lo="7a4a0c", spark="fffbe6")
SOUL = dict(outline="1c0b38", rim="6d3fd6", rim_hi="b48cff", rim_lo="43229a", groove="2e1670", face="8a5cf0", face_hi="b996ff", face_lo="5a33bf",
            mark="e0c8ff", mark_hi="ffffff", mark_lo="6a40cf", spark="ffffff")
SOUL2 = dict(SOUL, mark="c46bff", mark_hi="f0c8ff", mark_lo="7a2fd0", groove="d6b46c")

coin(GOLD, star, "pix_coin")
coin(SOUL, soul_flame, "pix_soul_flame")
coin(SOUL2, gem, "pix_soul_gem")
print("ok", OUT)
