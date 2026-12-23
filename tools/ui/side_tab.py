#!/usr/bin/env python3
"""창 왼쪽에 튀어나온 책갈피 탭(client/SideTabs) 그림 한 장.
창 돌판(UIKit.panel)의 테두리 세 줄을 그대로 따라 그린다 — 바깥 금줄(4~5칸 밖) · 검은 테(0~3칸 밖) · 안쪽 금선(2~3칸 안).
창 옆선에서 비스듬히 갈라져 나와 탭 끝을 돌아 다시 옆선으로 붙는 길 하나를 두고, 길까지의 거리로 줄을 칠한다.
한 칸 = 모양(mid 가운데 탭 · top 맨 위 탭: 창 윗선이 그대로 이어짐) × 겹(fill 바탕+검은 테+안쪽 선 · rim 바깥 금줄 · mask 속만 흰색)
  python3 tools/ui/side_tab.py 출력.png   → 칸 자리(ImageRect)도 같이 찍는다
"""
import sys, json
import numpy as np
from PIL import Image, ImageDraw
from scipy.spatial import cKDTree

K = 2            # 게임에서 0.5 배로 띄움(또렷하게)
SS = 3           # 덧그림 배율
S = 16           # 비스듬한 부분 높이
MID = 24         # 늘어나는 가운데
H = S * 2 + MID
M = 7            # 바깥 여백
RIGHT = 4        # 창 안쪽으로 덮는 너비(창 옆선 세 줄을 가림)
STYLES = {"A": 58, "B": 72, "C": 96}   # 튀어나오는 길이


def fillet(pts, rs):
    """꺾은선의 모서리를 둥글게 → 촘촘한 점"""
    out = [np.array(pts[0], float)]
    for i in range(1, len(pts) - 1):
        a, b, c = (np.array(p, float) for p in pts[i - 1:i + 2])
        u, v = (a - b) / np.linalg.norm(a - b), (c - b) / np.linalg.norm(c - b)
        ang = np.arccos(np.clip(u @ v, -1, 1))
        r = rs[i - 1]
        t = min(r / np.tan(ang / 2), np.linalg.norm(a - b) * .5, np.linalg.norm(c - b) * .5)
        p, q = b + u * t, b + v * t
        for k in np.linspace(0, 1, 24):
            out.append((1 - k) ** 2 * p + 2 * k * (1 - k) * b + k ** 2 * q)
    out.append(np.array(pts[-1], float))
    dense = []
    for a, b in zip(out[:-1], out[1:]):
        n = max(2, int(np.linalg.norm(b - a) * 12))
        dense += [a + (b - a) * k for k in np.linspace(0, 1, n, endpoint=False)]
    dense.append(out[-1])
    return np.array(dense)


def cell(shape, P):
    if shape == "mid":
        path = fillet([(0, -40), (0, 0), (-P, S), (-P, H - S), (0, H), (0, H + 40)], [16, 9, 9, 16])
    else:
        path = fillet([(60, 0), (-P, 0), (-P, H - S), (0, H), (0, H + 40)], [2, 9, 16])
    w, h = P + M + RIGHT, H + M * 2
    n = K * SS
    xs = (np.arange(w * n) + .5) / n - (P + M)
    ys = (np.arange(h * n) + .5) / n - M
    X, Y = np.meshgrid(xs, ys)
    d = cKDTree(path).query(np.stack([X.ravel(), Y.ravel()], 1), workers=-1)[0].reshape(X.shape)
    poly = Image.new("L", (w * n, h * n), 0)
    pts = [((x + P + M) * n, (y + M) * n) for x, y in path]
    pts += [((80 + P + M) * n, pts[-1][1]), ((80 + P + M) * n, pts[0][1])]
    ImageDraw.Draw(poly).polygon(pts, fill=255)
    sd = np.where(np.array(poly) > 0, d, -d)          # 안쪽이 +
    def down(a):
        return a.reshape(h * K, SS, w * K, SS, *a.shape[2:]).mean((1, 3))
    band = lambda lo, hi: ((sd >= lo) & (sd < hi)).astype(float)
    layers = {}
    inside, edge, inner = band(0, 1e9), band(-3, 0), band(2, 3)
    col = np.zeros(sd.shape + (3,)); col[:] = (24, 23, 25)
    col[edge > 0] = (10, 10, 11); col[inner > 0] = (92, 80, 56)
    a = np.clip(inside + edge, 0, 1)
    pm = down(col * a[..., None]); al = down(a)
    rgb = np.where(al[..., None] > 0, pm / np.maximum(al[..., None], 1e-6), (10, 10, 11))
    layers["fill"] = np.dstack([rgb, al * 255])
    for name, b in (("rim", band(-5, -4)), ("mask", band(3, 1e9))):
        al = down(b)
        layers[name] = np.dstack([np.full(al.shape + (3,), 255.), al * 255])
    return {k: v.round().astype(np.uint8) for k, v in layers.items()}, (w * K, h * K)


sheet = Image.new("RGBA", (1024, 1024), (0, 0, 0, 0)); x = y = 0; rowh = 0; rects = {}
for st, P in STYLES.items():
    for shape in ("mid", "top"):
        ls, (w, h) = cell(shape, P)
        for name in ("fill", "rim", "mask"):
            if x + w + 4 > 1024:
                x, y = 0, y + rowh + 4; rowh = 0
            sheet.paste(Image.fromarray(ls[name], "RGBA"), (x, y))
            rects[f"{st}_{shape}_{name}"] = (x, y, w, h)
            x += w + 4; rowh = max(rowh, h)
out = sys.argv[1]
sheet = sheet.crop((0, 0, 1024, y + rowh)); sheet.save(out)
print(sheet.size); print(json.dumps(rects)); print("S", S, "H", H, "M", M, "RIGHT", RIGHT)
