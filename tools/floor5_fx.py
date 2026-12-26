#!/usr/bin/env python3
"""5층 화면 그림: 검은 불꽃(f5_black, 4×4 열여섯 칸 도는 한 바퀴) · 떨어지는 용암의 단 줄기(f5_fall, 위아래로 이어짐) · 얼음 밑을 지나는 큰 그림자(f5_shadow) · 천장 구멍의 빛줄기(f5_ray1 · f5_ray2, 위 = 구멍) · 망령의 협곡에 떠도는 안개 띠(f5_wisp, 위아래로 이어짐)
   python3 tools/floor5_fx.py <나갈 폴더>
"""
import sys, os, math
import numpy as np, cv2
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import floor4_flame as f4
from floor4_flame import smin, spine, drops, sheet
F = np.float32; OUT = sys.argv[1]; os.makedirs(OUT, exist_ok=True); TAU = 2 * math.pi
ss = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
_g = np.random.RandomState(5).rand(64, 64, 64).astype(F)
def vn(x, y, z, pz):  # 값 잡음. z 는 pz 칸마다 되풀이(한 바퀴 돌면 이어짐)
    xi, yi, zi = (np.floor(a).astype(int) for a in (x, y, z)); fx, fy, fz = [f * f * (3 - 2 * f) for f in (x - xi, y - yi, z - zi)]; r = 0
    for a in (0, 1):
        for b in (0, 1):
            for c in (0, 1): r = r + _g[(xi + a) & 63, (yi + b) & 63, (zi + c) % pz] * (fx if a else 1 - fx) * (fy if b else 1 - fy) * (fz if c else 1 - fz)
    return r


def black(X, Y, t):  # 시안 자리 16 · 17: 가는 주황 테, 짙은 보라 몸통 속에 밝은 보랏빛 결, 깊은 데는 새까맘. 혀마다 끝이 말려 휨
    z = np.full_like(X, t * 6); up = Y * 5.0 - t * 6 * .0
    flow = lambda sx, sy, k, o: vn(X * sx + o, Y * sy + o * 1.7 - t * k, z * 0 + o, 6)  # 위로 흘러감: k 칸 = 한 바퀴
    def per(sx, sy, k, o):  # 되풀이되는 상승 잡음(두 겹을 엇갈려 섞어 한 바퀴에 맞춤)
        a = vn(X * sx + o, Y * sy - t * k, np.full_like(X, o), 64); b = vn(X * sx + o, Y * sy - (t - 1) * k, np.full_like(X, o), 64); return a * (1 - t) + b * t
    w1, w2 = per(5, 4.5, 4, 3.3) - .5, per(11, 9, 8, 9.1) - .5; Xw = X + (.115 * w1 + .040 * w2) * ss(.10, .50, Y); Yw = Y + .05 * w2 * ss(.1, .4, Y); d = None
    for x0, tip, r, ph, lean, am in ((0.0, .93, .150, 0.0, .03, .060), (-.13, .70, .105, .37, -.09, .050), (.13, .78, .105, .68, .08, .055), (-.05, .82, .080, .52, -.10, .060), (.07, .62, .085, .2, .13, .045), (-.20, .47, .060, .8, -.07, .035), (.21, .50, .060, .1, .07, .035)):
        tp = tip + .035 * math.sin(TAU * (t + ph)); c = spine(Xw, Yw, t, .13, tp, r, am, ph, x0=x0, lean=lean, wave=1.5, pw=.92, k=.02); d = c if d is None else smin(d, c, .016)
    d = drops(Xw, Yw, t, d, .74, .97, .026, .07, .05, n=3); d = drops(Xw, Yw, t, d, .52, .86, .020, .05, .45, x0=-.17); d = drops(Xw, Yw, t, d, .56, .90, .020, .05, .75, x0=.18)
    aa = 1.4 / X.shape[0]; a = np.clip(.5 - d / (2 * aa), 0, 1); q = -d; st = per(7, 3.6, 4, 21.0); st2 = per(16, 7, 8, 33.0); band = np.exp(-((st - .5 + .22 * (st2 - .5)) / .055) ** 2)
    rim, dark, body, lite, core = (np.array(c, F) / 255 for c in ((255, 124, 44), (40, 15, 40), (74, 42, 142), (142, 98, 226), (15, 8, 24))); mx = lambda u, v, k: u + (v - u) * k[..., None]
    c = mx(np.broadcast_to(rim, X.shape + (3,)), dark, ss(.004, .012, q)); c = mx(c, body, ss(.012, .040, q) * (.55 + .45 * st2)); c = mx(c, core, ss(.045, .115, q) * (.55 + .7 * ss(.62, .30, st))); c = mx(c, lite, np.clip(band * ss(.014, .05, q) * (.35 + .65 * ss(.85, .25, Y)), 0, 1) * .75)
    ember = ss(.36, .12, Y) * ss(.55, .75, st2) * ss(.02, .06, q); c = mx(c, np.array((255, 110, 36), F) / 255, ember * .38)  # 뿌리에 남은 불씨
    gl = .30 * np.exp(-np.clip(d, 0, None) / .040); hal = np.array((150, 62, 120), F) / 255; al = a + (1 - a) * gl; col = (c * a[..., None] + hal * ((1 - a) * gl)[..., None]) / np.clip(al, 1e-4, None)[..., None]; al = al * ss(.05, .26, Y); return np.concatenate([col, al[..., None]], -1).astype(F)


def tile(seed, cx, cy, W, H, o=4, g=.55):  # 상하좌우로 이어지는 무늬
    r = np.random.RandomState(seed); a = np.zeros((H, W), F); n = 0
    for i in range(o): k = 2 ** i; q = np.tile(r.rand(cy * k, cx * k).astype(F), (3, 3)); a += cv2.resize(q, (W * 3, H * 3), interpolation=cv2.INTER_CUBIC)[H:2 * H, W:2 * W] * g ** i; n += g ** i
    return a / n


def fall():  # 폭포 앞에 겹쳐 흐르는 밝은 줄기(그림의 세로 = 띠의 길이). 몸통은 모형 그림이 맡음
    W, H = 256, 1024; a, b = tile(3, 7, 2, W, H, 4), tile(4, 16, 3, W, H, 4); yy, xx = np.mgrid[0:H, 0:W].astype(F); w = (tile(5, 3, 3, W, H, 2) - .5) * 26; warp = lambda q: cv2.remap(np.tile(q, (1, 3)), xx + W + w, yy, cv2.INTER_LINEAR); a, b = warp(a), warp(b); x = np.abs((xx + .5) / W * 2 - 1); d = .55 * a + .45 * b; hot = ss(np.percentile(d, 62), np.percentile(d, 96), d); dk = ss(np.percentile(d, 24), np.percentile(d, 5), d); edge = 1 - ss(.55, .98, x + .3 * (b - .5)); al = np.clip(hot * .92 + dk * .55, 0, 1) * edge; col = np.stack([255 - 95 * dk, 196 + 46 * hot - 150 * dk, 88 + 92 * hot - 76 * dk], 2)
    cv2.imwrite(OUT + "/f5_fall.png", np.dstack([np.clip(col, 0, 255)[:, :, ::-1], al * 255]).astype(np.uint8))


def shadow():  # 얼음 밑의 큰 그림자: 지느러미가 달린 긴 몸. 가장자리가 물에 풀린 듯 흐림(그림의 오른쪽 = 머리)
    W, H = 1024, 512; im = np.zeros((H, W), np.uint8); n = 90; up, dn = [], []
    for i in range(n):
        u = i / (n - 1); x = 90 + u * 820; y = 256 + 46 * math.sin(u * 5.2 + .6); r = 86 * (math.sin(math.pi * min(1, u * .94 + .04)) ** .8) * (.32 + .68 * ss(.0, .62, u)) * (1 if u < .90 else 1 - (u - .90) * 3.4); up.append((x, y - r)); dn.append((x, y + r))
    cv2.fillPoly(im, [np.array(up + dn[::-1], np.int32)], 255, cv2.LINE_AA)
    for pts in ([(600, 190), (500, 60), (452, 40), (520, 210)], [(610, 330), (520, 470), (470, 492), (520, 316)], [(330, 215), (262, 128), (240, 132), (285, 236)], [(110, 262), (18, 160), (6, 178), (60, 262), (10, 356), (26, 366), (112, 284)]): cv2.fillPoly(im, [np.array(pts, np.int32)], 235, cv2.LINE_AA)
    a = cv2.GaussianBlur(im, (0, 0), 13).astype(F) / 255 * .6 + cv2.GaussianBlur(im, (0, 0), 30).astype(F) / 255 * .5; e = np.minimum(np.minimum(*np.mgrid[0:H, 0:W][::-1]), np.minimum(*np.mgrid[0:H, 0:W][::-1][:, ::-1, ::-1])).astype(F); a = np.clip(a, 0, 1) * ss(0, 40, e); cv2.imwrite(OUT + "/f5_shadow.png", np.dstack([np.full((H, W), 40), np.full((H, W), 26), np.full((H, W), 12), a * 255]).astype(np.uint8))


def ray(name, seed, n):  # 넓고 부드러운 빛 자락 속에 결이 몇 가닥. 옆도 위아래도 스르르 사라져 잘린 데가 안 보임(시안 자리 1)
    W, H = 512, 1024; r = np.random.RandomState(seed); yy, xx = np.mgrid[0:H, 0:W].astype(F); u, v = xx / (W - 1) * 2 - 1, yy / (H - 1); body = np.clip(1 - np.abs(u) ** 2.0, 0, 1) ** 1.7; st = np.zeros_like(u)
    for i in range(n): x0 = -.68 + 1.36 * (i + r.uniform(.15, .85)) / n; w = r.uniform(.045, .15); st += r.uniform(.45, 1.0) * np.exp(-((u - x0 - .03 * np.sin(v * 2.1 + i)) / w) ** 2) * (.65 + .35 * np.sin(v * r.uniform(2, 5) + r.uniform(0, 6)))
    a = body * (.40 + .60 * np.clip(st, 0, 1.25)); a = a * ss(0, .085, v) * (1 - ss(.30, 1.0, v)) ** .85; a = cv2.GaussianBlur(a, (0, 0), 2.2) + (r.rand(H, W).astype(F) - .5) / 255 * 1.6
    cv2.imwrite(f"{OUT}/{name}.png", np.dstack([np.full((H, W, 3), 255, np.uint8), (np.clip(a, 0, 1) * 255 + .5).astype(np.uint8)])); print(name, "가장 진한 데 %.2f · 평균 %.2f" % (a.max(), a.mean()))


def wisp():  # 실처럼 풀리는 안개 띠(시안 자리 8): 굵기가 다른 가닥 몇이 꼬이며 흐름. 그림의 세로 = 띠의 길이(이어짐)
    W, H = 512, 1024; r = np.random.RandomState(8); yy, xx = np.mgrid[0:H, 0:W].astype(F); u, y = xx / W, yy / H * TAU; w = tile(41, 3, 3, W, H, 3) - .5; mid = .5 + .11 * np.sin(y + .5) + .035 * np.sin(2 * y + 2.0) + .10 * w; a = np.zeros_like(u)
    for i in range(8):
        o = (i - 3.5) / 3.5 * .20; c = mid + o * (.62 + .38 * np.sin(y + 1.1 * i)); t = r.uniform(.018, .060); a += r.uniform(.25, .60) * np.exp(-((u - c) / t) ** 2) * (.50 + .50 * np.sin(y * (1 + i % 2) + r.uniform(0, 6)))
    n, st = tile(42, 4, 4, W, H, 4), tile(43, 14, 2, W, H, 3); q = np.exp(-((u - mid) / .24) ** 2); a = (a * .75 + .42 * q * ss(.30, .70, n)) * (.40 + 1.15 * st); a = cv2.GaussianBlur(np.tile(a, (3, 1)), (0, 0), 3.2)[H:2 * H] * np.clip(1 - np.abs(u * 2 - 1) ** 3, 0, 1)
    cv2.imwrite(OUT + "/f5_wisp.png", np.dstack([np.full((H, W, 3), 255, np.uint8), (np.clip(a * 1.0, 0, 1) * 255 + .5).astype(np.uint8)])); print("f5_wisp 평균 %.2f 최대 %.2f" % (a.mean(), a.max()))


ray("f5_ray1", 11, 5); ray("f5_ray2", 23, 7); wisp()
if len(sys.argv) > 2 and sys.argv[2] == "ray": sys.exit()
fall(); shadow(); sheet(black, OUT + "/f5_black.png")
bg = np.full((1024, 1024, 3), (30, 24, 96), F); q = cv2.imread(OUT + "/f5_black.png", -1).astype(F); al = q[:, :, 3:] / 255; o1 = bg * (1 - al) + q[:, :, :3] * al; q = cv2.imread(OUT + "/f5_fall.png", -1).astype(F); al = q[:, :, 3:] / 255; o2 = np.full((1024, 256, 3), (22, 92, 236), F) * (1 - al) + q[:, :, :3] * al; q = cv2.resize(cv2.imread(OUT + "/f5_shadow.png", -1), (512, 256)).astype(F); al = q[:, :, 3:] / 255; o3 = np.zeros((1024, 512, 3), F); o3[:256] = np.full((256, 512, 3), (128, 108, 70), F) * (1 - al) + q[:, :, :3] * al
cv2.imwrite(OUT + "/fx5.jpg", np.hstack([o1, o2, o3]).astype(np.uint8), [1, 90])
