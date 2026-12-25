# 정령 둘레에 떠다니는 것(흰~회색 + 투명, 색은 게임에서): 잎 넷 · 물방울 넷 (2×2, 1024)
#   python3 tools/soul_bits.py <출력 폴더>        client/CompanionFx 의 soul_leaf · soul_drop
import os, sys
import cv2
import numpy as np
OUT = sys.argv[1]; os.makedirs(OUT, exist_ok=True); S = 512; SS = 2; D = S * SS
sm = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
Y, X = np.mgrid[0:D, 0:D].astype(np.float32); X = X / D * 2 - 1; Y = 1 - Y / D * 2; R = np.random.RandomState(7)
G = R.rand(64, 64).astype(np.float32); fb = lambda x, y, f: sum(cv2.remap(G, ((x * f * 2 ** k + 9) % 63).astype(np.float32), ((y * f * 2 ** k + 5) % 63).astype(np.float32), cv2.INTER_LINEAR) * .5 ** (k + 1) for k in range(4)) / .9375


def pack(cells, name):
    im = np.zeros((S * 2, S * 2, 4), np.uint8)
    for i, (c, a) in enumerate(cells):
        rgba = np.dstack([np.repeat(np.clip(c, 0, 1)[..., None], 3, 2), np.clip(a, 0, 1)]); rgba[..., :3] *= rgba[..., 3:]; q = cv2.resize(rgba, (S, S), interpolation=cv2.INTER_AREA); al = q[..., 3:]; q[..., :3] = np.where(al > 1e-3, q[..., :3] / np.maximum(al, 1e-3), .8); im[i // 2 * S:i // 2 * S + S, i % 2 * S:i % 2 * S + S] = (q * 255).astype(np.uint8)
    cv2.imwrite(os.path.join(OUT, name + ".png"), im)


def leaf(bend, wide, fold, seed):  # 끝이 뾰족한 잎: 가운데 줄 · 잎맥 · 한쪽이 접혀 어두움
    t = (Y + .82) / 1.64; ax = bend * np.sin(t * 2.2) - bend * .55; x = X - ax; tt = np.clip(t, 1e-4, 1); w = wide * np.maximum(np.sin(np.pi * tt ** .78), 0) ** .85 * (1 - .28 * tt); w = w * (1 + .035 * np.sin(tt * 46 + seed) + .03 * np.sin(tt * 23 + 2 * seed)); side = np.where(x > 0, 1 - fold, 1.); w2 = np.maximum(w * side, 1e-4); d = np.abs(x) / w2
    a = (1 - sm(.93, 1.0, d)) * ((t > 0) & (t < 1)); stem = (np.abs(x) < .018 * (1.3 - t)) & (t > -.10) & (t < .1); u = np.abs(x) / np.maximum(w, 1e-3)
    c = np.where(x > 0, .60, .84) + .10 * (fb(X, Y, 3.1) - .5) * 2 - .16 * sm(.6, 1, d); vein = np.abs(((tt - u * .20) * 8.2 + .5) % 1 - .5); c += .13 * (1 - sm(.0, .085, vein)) * (1 - u) * (u < .92); c += .26 * (1 - sm(.0, .022, np.abs(x) / 1)); c = np.where(stem & (a < .5), .62, c); return c, np.maximum(a, stem * 1.)


def drop(sq, tail, seed):  # 물방울: 둥근 몸 · 테두리는 진하게 · 위쪽 흰 빛 · 아래 되비친 빛
    r0 = .56; y = Y + .10; k = np.clip((y - 0) / (r0 + tail), 0, 1); w = np.where(y < 0, np.sqrt(np.clip(r0 ** 2 - y ** 2, 0, None)), r0 * np.sqrt(np.clip(1 - k ** 2, 0, None)) * (1 - min(.92, tail * 1.7) * sm(0, 1, k))) * sq; d = np.abs(X + .05 * tail * k * np.sin(seed)) / np.maximum(w, 1e-4); a = (1 - sm(.95, 1.0, d)) * (y > -r0) * (y < r0 + tail)
    rr = np.sqrt((X / sq) ** 2 + (y * (1 - .35 * (y > 0))) ** 2) / r0; c = .70 + .14 * np.clip(-y / r0, -.5, 1) - .22 * sm(.62, 1.0, np.maximum(rr, d)); hl = np.exp(-(((X + .17 * sq) / .10) ** 2 + ((y - .17) / .17) ** 2)); rim = np.exp(-(((rr - .80) / .07) ** 2)) * (1 - sm(-.42, -.02, y)) * .6; c = c + hl * .9 + rim * .6; al = a * np.clip(.62 + .30 * sm(.55, 1, rr) + hl * .5, 0, 1); return c, al


pack([leaf(.22, .30, .10, 1), leaf(-.30, .25, .45, 2), leaf(.10, .36, .0, 3), leaf(.36, .22, .65, 4)], "soul_leaf")
pack([drop(1, .30, 0), drop(1, 0, 1), drop(.86, .55, 2), drop(1.1, .08, 3)], "soul_drop")
