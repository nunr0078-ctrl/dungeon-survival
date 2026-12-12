# 도적 「칼금」 텍스처 (12-12 밤, 사용자: 도적 베기가 전사와 겹침 → 넓은 초승달 대신 가늘고 날카로운 칼금)
#   ig_cut      : 가는 흰 심지(끝이 뾰족, 머리가 밝음) — P.hot 로 칠함
#   ig_cut_glow : 넓고 부드러운 번짐 — P.main 으로 칠함
#   4x4 플립북(칸 256px): 0~4 칸 = 왼쪽에서 오른쪽으로 그어짐(머리가 밝게) → 5~15 칸 = 가늘어지며 사라짐
#   흑백으로 굽고 색은 엔진에서(§11.3). python3 tools/vfx_cut.py → assets/vfx_ig/ig_cut*.png
import os, numpy as np
from PIL import Image
OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "vfx_ig")
C, G = 256, 4
x = np.linspace(0, 1, C)[None, :].repeat(C, 0)
y = np.linspace(0, 1, C)[:, None].repeat(C, 1)
X0, X1 = 0.04, 0.96

def frame(f, glow):
    u = np.clip((x - X0) / (X1 - X0), 0, 1)
    inside = (x >= X0) & (x <= X1)
    yc = 0.5 + 0.035 * (1 - (2 * u - 1) ** 2)  # 아주 살짝 휜 칼금
    prof = np.sin(np.pi * np.clip(u, 0, 1)) ** 0.7 * (0.55 + 0.45 * u)  # 끝이 뾰족, 뒤로 갈수록 굵게(머리 쪽)
    if f <= 4:  # 그어지는 중
        head = (f + 1) / 5.0
        vis = (u <= head).astype(float)
        headglow = np.exp(-((u - head) / 0.05) ** 2)  # 머리 끝 밝게
        thick, bright = 1.0, 1.0
    else:
        k = (f - 5) / 10.0
        vis = np.ones_like(u)
        headglow = np.zeros_like(u)
        thick = 1.0 - 0.8 * k
        bright = (1.0 - k) ** 1.4
    d = np.abs(y - yc)
    if glow:
        w = 0.075 * prof * (0.6 + 0.4 * thick) + 1e-4
        a = np.exp(-(d / w) ** 2) * 0.75 * bright
        a += headglow * np.exp(-(d / 0.08) ** 2) * 0.6
    else:
        w = 0.019 * prof * thick + 1e-4
        a = np.clip(1.4 - d / w, 0, 1) * bright
        a = np.maximum(a, np.exp(-(d / (w * 2.2)) ** 2) * 0.55 * bright)
        a += headglow * np.exp(-(d / 0.02) ** 2) * 0.9
    a = a * vis * inside
    return np.clip(a, 0, 1)

def sheet(glow):
    img = np.zeros((C * G, C * G), float)
    for f in range(16):
        r, c = divmod(f, G)
        img[r * C:(r + 1) * C, c * C:(c + 1) * C] = frame(f, glow)
    a = (img * 255).astype(np.uint8)
    rgba = np.dstack([np.full_like(a, 255)] * 3 + [a])
    return Image.fromarray(rgba, "RGBA")

if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    sheet(False).save(os.path.join(OUT, "ig_cut.png"))
    sheet(True).save(os.path.join(OUT, "ig_cut_glow.png"))
    print("ok")
