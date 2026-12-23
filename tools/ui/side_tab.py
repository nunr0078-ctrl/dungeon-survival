#!/usr/bin/env python3
"""창 왼쪽에 튀어나온 책갈피 탭(client/SideTabs) 그림 한 장 — 12-23 사용자 「가」 확정 + 「살짝만 더 이쁘게」로 다듬은 판.
창 돌판(UIKit.panel)의 테두리 세 줄을 그대로 따라 그린다 — 바깥 금줄(4~5칸 밖) · 검은 테(0~4칸 밖) · 안쪽 금선(2~3칸 안).
창 옆선에서 S자로 부드럽게 갈라져 나와 탭 끝을 돌아 다시 옆선으로 붙는 길 하나를 두고, 길까지의 거리로 줄을 칠한다.
창 옆선과 겹치는 자리에는 금줄을 안 그린다(두 번 겹치면 그 자리만 밝아 보임).
한 칸 = 모양(mid 가운데 탭 · top 맨 위 탭: 창 윗선이 그대로 이어짐) × 겹(fill 바탕+검은 테+안쪽 선 · rim 바깥 금줄 · mask 속만 흰색)
  python3 tools/ui/side_tab.py 출력.png   → 칸 자리(ImageRect)도 같이 찍는다
"""
import sys, json
import numpy as np
from PIL import Image, ImageDraw
from scipy.spatial import cKDTree

K, SS = 2, 4       # 게임에서 0.5 배로 띄움 · 덧그림 배율
P = 58             # 튀어나오는 길이
S = 22             # 비스듬한 부분 높이
MID = 36           # 늘어나는 가운데(실제로 늘어나는 건 그 안의 8칸)
H = S * 2 + MID
MX, MY = 7, 28     # 바깥 여백(옆 · 위아래 — S자가 창 옆선에 스며드는 길이)
RIGHT = 4          # 창 안쪽으로 덮는 너비
R_BODY, R_TIP = 40, 20


def fillet(pts, rs):
    out = [np.array(pts[0], float)]
    for i in range(1, len(pts) - 1):
        a, b, c = (np.array(p, float) for p in pts[i - 1:i + 2])
        u, v = (a - b) / np.linalg.norm(a - b), (c - b) / np.linalg.norm(c - b)
        ang = np.arccos(np.clip(u @ v, -1, 1))
        t = rs[i - 1] / np.tan(ang / 2)
        p, q = b + u * t, b + v * t
        for k in np.linspace(0, 1, 40):   # 3차 곡선(꺾임 없이 더 둥글게)
            w = .62
            c1, c2 = p + (b - p) * w, q + (b - q) * w
            out.append((1-k)**3*p + 3*k*(1-k)**2*c1 + 3*k*k*(1-k)*c2 + k**3*q)
    out.append(np.array(pts[-1], float))
    dense = []
    for a, b in zip(out[:-1], out[1:]):
        n = max(2, int(np.linalg.norm(b - a) * 16))
        dense += [a + (b - a) * k for k in np.linspace(0, 1, n, endpoint=False)]
    dense.append(out[-1])
    return np.array(dense)


def cell(shape):
    if shape == "mid":
        path = fillet([(0, -60), (0, 0), (-P, S), (-P, H - S), (0, H), (0, H + 60)], [R_BODY, R_TIP, R_TIP, R_BODY])
    else:
        path = fillet([(60, 0), (-P, 0), (-P, H - S), (0, H), (0, H + 60)], [2, R_TIP, R_BODY])
    w, h = P + MX + RIGHT, H + MY * 2
    n = K * SS
    X, Y = np.meshgrid((np.arange(w * n) + .5) / n - (P + MX), (np.arange(h * n) + .5) / n - MY)
    d, idx = cKDTree(path).query(np.stack([X.ravel(), Y.ravel()], 1), workers=-1)
    d, near = d.reshape(X.shape), path[idx].reshape(X.shape + (2,))
    poly = Image.new("L", (w * n, h * n), 0)
    pts = [((x + P + MX) * n, (y + MY) * n) for x, y in path]
    pts += [((80 + P + MX) * n, pts[-1][1]), ((80 + P + MX) * n, pts[0][1])]
    ImageDraw.Draw(poly).polygon(pts, fill=255)
    sd = np.where(np.array(poly) > 0, d, -d)
    down = lambda a: a.reshape(h * K, SS, w * K, SS, *a.shape[2:]).mean((1, 3))
    band = lambda lo, hi: ((sd >= lo) & (sd < hi)).astype(float)
    on_body = near[..., 0] > -.35                       # 창 옆선 그대로인 구간
    if shape == "top":
        on_body |= (near[..., 1] < .01) & (X > -5)      # 창 윗선 그대로인 구간
    inside, edge, inner = band(0, 1e9), band(-4, 0), band(2, 3)
    edge = np.where(on_body, band(-3, 0), edge)
    col = np.zeros(sd.shape + (3,)); col[:] = (24, 23, 25)
    col[edge > 0] = (10, 10, 11); col[inner > 0] = (92, 80, 56)
    al = down(np.clip(inside + edge, 0, 1)); pm = down(col * np.clip(inside + edge, 0, 1)[..., None])
    rgb = np.where(al[..., None] > 0, pm / np.maximum(al[..., None], 1e-6), (10, 10, 11))
    layers = {"fill": np.dstack([rgb, al * 255])}
    for name, b in (("rim", np.where(on_body, 0, band(-5, -4))), ("mask", band(3, 1e9))):
        al = down(b); layers[name] = np.dstack([np.full(al.shape + (3,), 255.), al * 255])
    return {k: v.round().astype(np.uint8) for k, v in layers.items()}, (w * K, h * K)


sheet = Image.new("RGBA", (1024, 512), (0, 0, 0, 0)); x = 0; rects = {}
for shape in ("mid", "top"):
    ls, (w, h) = cell(shape)
    for name in ("fill", "rim", "mask"):
        sheet.paste(Image.fromarray(ls[name], "RGBA"), (x, 0)); rects[f"{shape}_{name}"] = x; x += w + 4
sheet = sheet.crop((0, 0, 1024, h)); sheet.save(sys.argv[1])
print(sheet.size, "칸", (w, h), json.dumps(rects)); print(f"P={P} S={S} MID={MID} MX={MX} MY={MY} RIGHT={RIGHT}")
