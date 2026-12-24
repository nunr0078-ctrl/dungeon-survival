"""찍은 풍경(rift_dioramas.py) → 유리 그림 + 균열 19종 색 + 한눈에 보기
  python3 tools/rift_glass.py <풍경 폴더> <rift_tear 출력 폴더> <나갈 폴더>
유리 그림: 밝기를 고르게 맞추고 비스듬한 광을 얹음. 오른쪽 아래 구석(3%) = 유리 모서리가 쓰는 밝은 칸. glass_e = 모두 같이 쓰는 빛나는 정도
LOOK 의 색은 src/shared/Config/RiftLooks.luau 와 같은 값
"""
import sys, os, re, math, numpy as np, cv2
SRC, TEAR, OUT = sys.argv[1:4]; os.makedirs(OUT, exist_ok=True); S = 1024
txt = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), '../src/shared/Config/RiftLooks.luau')).read()
LOOK = {m[0]: {k: tuple(int(x) for x in v.split(',')) for k, v in re.findall(r'(\w+) = c\(([\d, ]+)\)', m[1])} for m in re.findall(r'\n\t(\w+) = \{(.*?)\n\t\}', txt, re.S)}
yy, xx = np.mgrid[0:S, 0:S].astype(np.float32) / S; q = np.mod(xx * .8 + yy, .5); shine = np.exp(-((q - .25) / .030) ** 2) * .07 + np.exp(-((q - .33) / .008) ** 2) * .12; cell = (xx > .97) & (yy > .97)
def finish(k):
    im = cv2.imread(f'{SRC}/{k}.png', cv2.IMREAD_UNCHANGED); im = cv2.resize(im[..., :3], (S, S), interpolation=cv2.INTER_AREA)[..., ::-1].astype(np.float32); im /= 65535 if im.max() > 256 else 255
    w = im[int(S * .3):int(S * .85), int(S * .1):int(S * .9)]; lum = w @ np.array([.3, .59, .11], np.float32); g = np.clip(math.log(.36) / math.log(max(.02, float(lum.mean()))), .55, 1.35); im = im ** g        # 어두운 굴도 유리 속에서 보이게
    g = im.mean(-1, keepdims=True); im = np.clip(g + (im - g) * 1.18, 0, 1); im = np.clip(im * im * (3 - 2 * im) * .55 + im * .45, 0, 1) * .86      # 게임 빛을 받으면 뿌예지므로 미리 진하고 또렷하게
    hot = np.array(LOOK[k]['hot'], np.float32) / 255; im = im + hot * shine[..., None]; im = np.clip(im, 0, 1); im[cell] = hot * .34 + .06; a = np.clip(.90 + shine * .5, 0, 1); a[cell] = .95
    o = np.dstack([im, a]); cv2.imwrite(f'{OUT}/rift_glass_{k}.png', cv2.cvtColor((o * 255).round().astype(np.uint8), cv2.COLOR_RGBA2BGRA)); return o
e = np.full((S, S), 150, np.uint8); e[cell] = 70; cv2.imwrite(f'{OUT}/rift_glass_e.png', cv2.resize(e, (256, 256), interpolation=cv2.INTER_AREA))
# ── 한눈에 보기: 틈 + 유리 조각을 겹쳐 19종
rd = lambda n: cv2.imread(f'{TEAR}/{n}.png', cv2.IMREAD_UNCHANGED).astype(np.float32) / 255; L = {n: rd(n) for n in ('maw', 'veil', 'rim_a', 'rim_b', 'rim_c', 'crack')}; mask = cv2.resize(np.load(f'{TEAR}/_mask.npy') * 255, (S, S), interpolation=cv2.INTER_AREA) / 255.
src = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'rift_tear.py')).read(); ns = {}; exec(src[src.index('G = {'):src.index('def inset')], ns); G = ns['G']
SH = [tuple(float(x) if i else x for i, x in enumerate(m)) for m in re.findall(r'\{ "(g\d)", ([-\d.]+), ([-\d.]+), [-\d.]+, ([-\d.]+), [-\d.]+, [-\d.]+, ([-\d.]+)', txt)]
P = 250; W, H = int(3.4 * P), int(2.8 * P)
def comp(k, g):
    c = LOOK[k]; col = lambda n: np.array(c[n], np.float32) / 255; cv = np.zeros((H, W, 3), np.float32) + col('mist') * .30 + .035; gy, gx = np.mgrid[0:H, 0:W].astype(np.float32); cv += col('main') * np.exp(-(((gx - W / 2) / (P * .55)) ** 2 + ((gy - H / 2) / (P * 1.0)) ** 2))[..., None] * .22
    def put(im, hw, hh, tint, k_=1.0, m=None):
        nonlocal cv
        w, h = int(2 * hw * P), int(2 * hh * P); i = cv2.resize(im, (w, h), interpolation=cv2.INTER_AREA); a = i[..., 3:] if m is None else cv2.resize(m.astype(np.float32), (w, h), interpolation=cv2.INTER_AREA)[..., None]; y, x = (H - h) // 2, (W - w) // 2; cv[y:y + h, x:x + w] = cv[y:y + h, x:x + w] * (1 - a * k_) + i[..., :3] * tint * a * k_
    put(L['crack'], 1.7, 1.4, col('main')); put(L['maw'], .625, 1.25, col('main'), 1, mask); put(L['veil'], .625, 1.25, col('deep') * .6 + col('main') * .4, .8); put(L['rim_b'], .625, 1.25, col('deep') * .5 + col('main') * .5, .8); put(L['rim_a'], .625, 1.25, col('main')); put(L['rim_c'], .625, 1.25, col('hot'))
    for n, x, y, sc, rot in SH:
        pts, th, bev, (cu, cv_, kk) = G[n]; hull = cv2.convexHull(np.array(pts, np.float32))[:, 0]; ca, sa = math.cos(rot), math.sin(rot); T = lambda p: ((x + (p[0] * ca - p[1] * sa) * sc) * P + W / 2, H / 2 - (y + (p[0] * sa + p[1] * ca) * sc) * P); d = np.array([T(p) for p in hull], np.float32); inner = np.array([T((p[0] * (1 - bev * 2.4), p[1] * (1 - bev * 2.4))) for p in hull], np.float32)
        a3 = [(-.3, -.3), (.3, -.3), (0, .3)]; M = cv2.getAffineTransform(np.array([((cu + p[0] * kk) * S, (1 - cv_ - p[1] * kk) * S) for p in a3], np.float32), np.array([T(p) for p in a3], np.float32)); wrp = cv2.warpAffine(g, M, (W, H), flags=cv2.INTER_AREA)
        m0 = np.zeros((H, W), np.uint8); cv2.fillConvexPoly(m0, (d * 16).astype(np.int32), 255, cv2.LINE_AA, 4); m1 = np.zeros((H, W), np.uint8); cv2.fillConvexPoly(m1, (inner * 16).astype(np.int32), 255, cv2.LINE_AA, 4); m0 = m0[..., None] / 255.; m1 = m1[..., None] / 255.; cv[:] = cv * (1 - m0 * .85) + (col('hot') * .5 + .45) * m0 * .85; cv[:] = cv * (1 - m1) + (cv * .08 + wrp[..., :3] * .92) * m1
    im = (np.clip(cv, 0, 1) * 255).astype(np.uint8)[..., ::-1].copy(); cv2.putText(im, k, (12, 30), 0, .8, (240, 240, 240), 2, cv2.LINE_AA); return im
ims = [comp(k, finish(k)) for k in LOOK]
while len(ims) % 4: ims.append(np.zeros_like(ims[0]))
cv2.imwrite(f'{OUT}/_all.jpg', np.vstack([np.hstack(ims[i:i + 4]) for i in range(0, len(ims), 4)]), [1, 90]); print(len(LOOK), 'ok')
