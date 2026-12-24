# 정수 작은 그림(가방·거래·목록): 구슬을 앞에서 본 두 장 — 몸(색을 입힘) + 흰 결. 게임 속 EssenceOrb 와 같은 그림(assets/essence)을 구에 씌워 만든다
import sys, numpy as np, cv2
A, OUT = sys.argv[1], sys.argv[2]
rd = lambda n, f=cv2.IMREAD_UNCHANGED: cv2.imread(f'{A}/{n}.png', f).astype(np.float32) / 255
ce, cc = rd('ess_core_e')[..., :3].max(2), rd('ess_core_c')[..., :3].max(2); fl = rd('ess_fil_c')[..., 3]; bd = rd('ess_band_c')[..., 3]
S = 768; R = .80
y, x = np.mgrid[0:S, 0:S].astype(np.float32); x = (x + .5) / S * 2 - 1; y = 1 - (y + .5) / S * 2; r = np.hypot(x, y) / R
def samp(img, ay, az, k=1.0):
    q = r / k; z = np.sqrt(np.clip(1 - q * q, 0, 1)); X, Y, Z = x / R / k, y / R / k, z
    c, s = np.cos(az), np.sin(az); X, Y = X * c - Y * s, X * s + Y * c
    c, s = np.cos(ay), np.sin(ay); X, Z = X * c + Z * s, -X * s + Z * c
    u = (np.arctan2(Z, X) / (2 * np.pi)) % 1; v = np.arccos(np.clip(Y, -1, 1)) / np.pi; h, w = img.shape
    o = cv2.remap(img, (u * (w - 1)).astype(np.float32), (v * (h - 1)).astype(np.float32), cv2.INTER_AREA if False else cv2.INTER_LINEAR); o[q > 1] = 0; return o
core, col, fil = samp(ce, 2.2, .22, .95), samp(cc, 2.2, .22, .95), samp(fl, .6, -.3, .97)
b1, b2 = samp(bd, .5, -.16, .985), samp(bd, 3.4, .45, .995) * .5
aa = lambda k: np.clip((k - r) * S * R / 2 + .5, 0, 1)
z = np.sqrt(np.clip(1 - (r / .95) ** 2, 0, 1))
lum = np.clip(.36 + .55 * col + 1.6 * core, 0, 1) * (.50 + .50 * z ** .7) + .22 * np.exp(-(r / .62) ** 2)
ringm = aa(1.045) * (1 - aa(.955)); lum = np.where(r < .955, lum, .80); inside = aa(.955)
halo = np.exp(-np.clip(r - 1.03, 0, 9) * 9) * .60 * (r >= 1.0)
al = np.clip(np.maximum(inside, ringm * .72) + halo * (1 - np.maximum(inside, ringm * .72)), 0, 1)
body = np.dstack([np.clip(lum, 0, 1) * 255] * 3 + [al * 255]).astype(np.uint8)
hl = np.exp(-(((x + .29) / .085) ** 2 + ((y - .33) / .085) ** 2)) * 1.0 + .30 * np.exp(-(((x + .29) / .2) ** 2 + ((y - .33) / .17) ** 2))
sh = np.clip(b1 * .75 + b2 + fil * .5 + np.clip(core * 1.5 - .8, 0, 1) * .8 + hl, 0, 1) * inside
shine = np.dstack([np.full_like(sh, 255)] * 3 + [sh * 255]).astype(np.uint8)
for n, i in (('orb_body', body), ('orb_shine', shine)): cv2.imwrite(f'{OUT}/{n}.png', cv2.resize(i, (256, 256), interpolation=cv2.INTER_AREA))
if len(sys.argv) > 3:
    B, H = (cv2.imread(f'{OUT}/{n}.png', -1).astype(np.float32) for n in ('orb_body', 'orb_shine')); row = []
    for c in ((80, 150, 255), (230, 60, 60), (80, 220, 90), (170, 100, 230), (225, 230, 240), (125, 107, 153)):
        o = np.full((256, 256, 3), (20, 22, 24), np.float32); a = B[..., 3:] / 255; o = o * (1 - a) + B[..., :3] / 255 * np.array(c[::-1]) * a
        hot = np.array(c[::-1]) * .35 + 255 * .65; a = H[..., 3:] / 255; o = o * (1 - a) + hot * a; row.append(o.astype(np.uint8))
    big = np.hstack(row); sm = np.hstack([cv2.copyMakeBorder(cv2.resize(t, (56, 56), interpolation=cv2.INTER_AREA), 12, 12, 100, 100, cv2.BORDER_CONSTANT, value=(24, 22, 20)) for t in row]); cv2.imwrite(sys.argv[3], np.vstack([big, sm]))
