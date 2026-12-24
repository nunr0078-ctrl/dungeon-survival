"""균열 입구 그림 + 모형 (12-24 사용자 「3번 2번 같이해서」 = 찢어진 틈 + 깨진 유리 · 「균열 모양새만 똑같이 하고 색깔이나 분위기는 걸맞게」)
  python3 tools/rift_tear.py <출력 폴더>
윤곽 하나를 먼저 그리고 구멍·테·금이 모두 그 윤곽을 따른다. 길이 1 = 틈 높이의 절반
그림(1024, **회색조** — 색은 게임에서 균열마다 입힘, Config/RiftLooks): maw 구멍 속(불투명) · veil 속에서 흔들리는 결 · rim_a/rim_b 탄 가장자리 · rim_c 가장 뜨거운 심지 · crack 허공의 검은 금 · hot 금을 따라 도는 빛 · 각각 *_e = 빛나는 정도
모형(rift.fbx): maw 안으로 파인 구멍(윤곽대로 자른 면) · veil 얕은 것 · sheet_t(테 판 1.25×2.5) · sheet_c(금 판 3.4×2.8) · g1~g9 유리 조각
유리에 비치는 풍경은 tools/rift_dioramas.py(균열 19종) → tools/rift_glass.py
"""
import sys, os, math
import numpy as np, cv2
OUT = sys.argv[1]; os.makedirs(OUT, exist_ok=True)
T = 1024; TAU = 2 * math.pi
def tile(seed, cx, cy, octs=5, gain=0.5):
    r = np.random.default_rng(seed); out = np.zeros((T, T), np.float32); a = 1.0
    for o in range(octs):
        x, y = cx * 2 ** o, cy * 2 ** o
        if max(x, y) > T // 2: break
        g = np.pad(r.random((y, x)).astype(np.float32), 2, mode='wrap'); kx, ky = T // x, T // y
        b = cv2.resize(g, None, fx=kx, fy=ky, interpolation=cv2.INTER_CUBIC)
        out += a * b[2 * ky:2 * ky + T, 2 * kx:2 * kx + T]; a *= gain
    out -= out.min(); return out / out.max()
def samp(t, u, v):
    return cv2.remap(np.pad(t, ((0, 1), (0, 1)), mode='wrap'), (np.mod(u, 1) * T).astype(np.float32), (np.mod(v, 1) * T).astype(np.float32), cv2.INTER_LINEAR)
def ss(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def ridge(n, p): return (1 - np.abs(2 * n - 1)) ** p
def grad(x, stops):
    x = np.clip(x, 0, 1); xs = [s[0] for s in stops]
    return np.stack([np.interp(x, xs, [s[1][i] for s in stops]) for i in range(3)], -1).astype(np.float32)
def save(name, rgb, a, e, w=1024, h=1024):
    im = np.dstack([np.clip(rgb, 0, 255), np.clip(a, 0, 1) * 255]).astype(np.float32)
    im = cv2.resize(im, (w, h), interpolation=cv2.INTER_AREA)
    cv2.imwrite(f'{OUT}/{name}.png', cv2.cvtColor(im.round().astype(np.uint8), cv2.COLOR_RGBA2BGRA))
    cv2.imwrite(f'{OUT}/{name}_e.png', cv2.resize((np.clip(e, 0, 1) * 255).astype(np.float32), (w, h), interpolation=cv2.INTER_AREA).round().astype(np.uint8))
n_lo, n_mid, n_hi, n_v = tile(3, 4, 4), tile(8, 8, 8, 6, .55), tile(21, 32, 32, 4, .6), tile(31, 32, 4, 4, .55)

# ── 윤곽: 세로로 찢어진 틈 + 천이 뜯긴 것처럼 위아래로 선 가시
PPU = 1024; HW, HH = 0.625, 1.25                      # 판 반너비·반높이
W, H = int(2 * HW * PPU), int(2 * HH * PPU)
R = np.random.default_rng(16)
def px(p): return [int(round((p[0] + HW) * PPU * 8)), int(round((HH - p[1]) * PPU * 8))]
def width(y, s):
    return max(0.0, 1 - abs(y - 0.05) ** 1.35) ** 1.02 * (0.262 if s < 0 else 0.246)
def mid_x(y): return 0.030 * math.sin(2.9 * y + .6)                 # 축이 살짝 휘어 좌우가 똑같지 않게
ys = np.linspace(0.93, -0.93, 30); left, right = [], []
for s, arr in ((-1, left), (1, right)):
    for i, y in enumerate(ys):
        j = (0.040 if i % 2 else -0.030) * R.uniform(.25, 1.25)      # 들쭉날쭉
        arr.append((mid_x(y) + s * max(0.012, width(y, s) + j * (1 - abs(y)) ** .4), y + R.uniform(-.018, .018)))
poly = [(mid_x(1) + .004, 1.13)] + right + [(mid_x(-1) - .006, -1.15)] + left[::-1]
mask = np.zeros((H, W), np.uint8)
cv2.fillPoly(mask, [np.array([px(p) for p in poly])], 255, cv2.LINE_AA, 3)
spk = []
for s in (-1, 1):                                       # 위쪽은 위로, 아래쪽은 아래로 뻗은 뜯긴 자락
    for y0, ln, bw, tilt in ((.60, .34, .052, .02), (.30, .36, .050, .035), (.02, .20, .040, .05), (-.22, .26, .046, .045), (-.50, .36, .054, .02), (-.70, .24, .040, .0)):
        y0 += R.uniform(-.06, .06); ln *= R.uniform(.75, 1.2); d = 1 if y0 > -0.05 else -1
        x0 = mid_x(y0) + s * width(y0, s) * R.uniform(.80, .98)
        spk.append([(x0 - s * bw, y0 - d * .05), (x0 + s * bw * .55, y0 - d * .02), (x0 + s * (tilt + bw * .3), y0 + d * ln), (x0 - s * bw * .4, y0 + d * ln * .35)])
for y, a, ln in ((.44, 24, .10), (.10, 6, .13), (-.12, -8, .11), (-.40, -30, .10), (.62, 48, .09), (-.62, -52, .09)):   # 금이 시작되는 옆 가시
    for s in (-1, 1):
        yy = y + R.uniform(-.05, .05); x0 = mid_x(yy) + s * width(yy, s) * .9; ln *= .55; an = math.radians(a + R.uniform(-10, 10))
        spk.append([(x0, yy + .028), (x0 + s * math.cos(an) * ln, yy + math.sin(an) * ln), (x0, yy - .028)])
for t in spk: cv2.fillPoly(mask, [np.array([px(p) for p in t])], 255, cv2.LINE_AA, 3)
m1 = (mask > 127).astype(np.uint8)
n, lab, st, _ = cv2.connectedComponentsWithStats(m1); m1 = (lab == 1 + np.argmax(st[1:, 4])).astype(np.uint8)
n, lab, st, _ = cv2.connectedComponentsWithStats(1 - m1, connectivity=4); m1 = (lab != 1 + np.argmax(st[1:, 4])).astype(np.uint8)      # 자락 사이에 갇힌 작은 구멍은 메움
din = cv2.distanceTransform(m1, cv2.DIST_L2, 5) / PPU; dout = cv2.distanceTransform(1 - m1, cv2.DIST_L2, 5) / PPU
sd = dout - din                                         # + 바깥, - 안
Y, X = np.mgrid[0:H, 0:W].astype(np.float32); X = X / PPU - HW; Y = HH - Y / PPU

# ── 구멍 속: 한가운데는 새까맣고 가장자리로 갈수록 검붉은 결(천이 뜯긴 단면)
st1 = samp(n_v, X * 1.6 + (samp(n_lo, X, Y * .5) - .5) * .10, Y * .42); st2 = samp(n_v, X * 3.3 + .3, Y * .8 + .2)
band = 0.020 + 0.115 * st1 ** 1.5 + 0.045 * st2                      # 붉은 단면의 두께가 자리마다 다름
edge = 1 - ss(0, 1, np.clip(-sd, 0, None) / band)
grain = .35 + .65 * ridge(st2, 1.3) * (.5 + .5 * st1)
cloud = samp(n_mid, X * .9, Y * .55) ; deep = ss(.52, .85, cloud) * .10
v = np.clip(edge ** 1.25 * grain + deep, 0, 1)
col = grad(v, [(0, (3,) * 3), (.10, (14,) * 3), (.30, (58,) * 3), (.55, (128,) * 3), (.80, (208,) * 3), (1, (255,) * 3)])
save('maw', col, np.ones_like(v), .30 + .70 * v)
# 속에서 따로 흔들리는 결
w = samp(n_lo, X * .8 + .2, Y * .4) - .5
fib = samp(n_v, X * 2.6 + w * .16, Y * .30 + .5); fib2 = samp(n_v, X * 4.2 + w * .1 + .4, Y * .46 + .1)
f = (ridge(fib, 4) * .8 + ridge(fib2, 5) * .55) * ss(.38, .70, samp(n_lo, X * 1.6, Y * .7 + .3))
v = np.clip(f * ss(.008, .04, -sd) * (1 - ss(.055, .150, -sd)), 0, 1)
save('veil', grad(v, [(0, (60,) * 3), (.5, (150,) * 3), (1, (250,) * 3)]), v * .9, .35 + .6 * v)
# ── 탄 가장자리: 뜨거운 심지 + 바깥으로 번지는 붉은빛 + 뜯겨 날리는 실
col3 = (H, W, 3)
for name, sdx, seed in (('rim_a', 0.0, 1), ('rim_b', .37, 2)):
    nz = samp(n_mid, X * 1.4 + sdx, Y * .9 + sdx); nh = samp(n_hi, X * 1.5 + sdx, Y * 1.2); big = samp(n_lo, X * 1.2 + sdx * 2, Y * .8 + sdx)
    d = sd + (nz - .5) * .020 + (nh - .5) * .006
    mid = 1 - ss(.45, 1.0, np.abs(Y - .02))                                 # 가운데 허리가 가장 뜨겁고 위아래 자락은 검붉게 식음
    live = (.10 + .90 * ss(.40, .70, big)) * (.35 + .65 * mid)
    core = np.exp(-(d / (.0030 + .0075 * live * nz)) ** 2) * (.16 + .84 * live)
    near = np.exp(-np.abs(d) / (.008 + .026 * live)) * (.22 + .5 * nz) * (.45 + .55 * live)
    lean = samp(n_v, X * 1.8 + Y * .12 * np.sign(X) + sdx, Y * .55 + sdx)      # 위로 쓸린 실
    lick = ridge(lean, 3) * np.exp(-np.clip(d, 0, None) / (.024 + .10 * big ** 2)) * (d > 0) * (.15 + live) * .8
    glow = np.exp(-np.clip(sd, 0, None) / .10) * (.10 + .16 * big) * (sd > 0) * (.4 + .6 * mid) * ss(1.24, 1.02, np.abs(Y)) * ss(.62, .46, np.abs(X))
    v = np.clip(core * .60 + near * .55 + lick * .45, 0, 1); a = np.clip(core * .9 + near * .85 + lick * .75 + glow, 0, 1)
    save(name, grad(v, [(0, (96,) * 3), (.28, (150,) * 3), (.6, (215,) * 3), (1, (255,) * 3)]), a, .30 + .70 * v)
    if name == 'rim_a':                                                    # 가장 뜨거운 심지만 따로(희게 달아오른 색을 입힘)
        c1 = np.clip(core * live * 1.25 - .10, 0, 1); a = np.clip(c1 * 1.2 + np.exp(-np.abs(d) / .010) * live ** 2 * .35, 0, 1); save('rim_c', np.full(col3, 255, np.float32) * np.clip(.72 + .28 * c1, 0, 1)[..., None], a, np.clip(.4 + .6 * c1, 0, 1))
# ── 허공의 금: 틈에서 사방으로 뻗는 갈라짐. 검은 속 + 가장자리에 붉은빛
CW, CH = 1.7, 1.4; CP = 720; cw, chh = int(2 * CW * CP), int(2 * CH * CP)
ink = np.zeros((chh, cw), np.uint8); hotline = np.zeros((chh, cw), np.float32); prog = np.zeros((chh, cw), np.float32)
def cpx(p): return (int(round((p[0] + CW) * CP * 8)), int(round((CH - p[1]) * CP * 8)))
def walk(p, a, ln, w0, depth):
    pts = [p]; cur = a; left = ln
    while left > .02:                                     # 마디 길이가 제각각인 곧은 선분, 꺾일 땐 또렷하게
        seg = min(left, R.uniform(.10, .30) * (1 if depth == 0 else .7)); left -= seg
        pts.append((pts[-1][0] + math.cos(cur) * seg, pts[-1][1] + math.sin(cur) * seg)); cur = a + R.choice([-1, 1]) * R.uniform(.06, .38)
    tot = ln; run = 0
    for i in range(len(pts) - 1):
        A, B = pts[i], pts[i + 1]; L = math.dist(A, B); q0 = w0 * (1 - run / tot) ** 1.35 + .0008; run += L; q1 = w0 * max(0, 1 - run / tot) ** 1.35 + .0006
        nx, ny = -(B[1] - A[1]) / L, (B[0] - A[0]) / L
        cv2.fillPoly(ink, [np.array([cpx((A[0] + nx * q0, A[1] + ny * q0)), cpx((B[0] + nx * q1, B[1] + ny * q1)), cpx((B[0] - nx * q1, B[1] - ny * q1)), cpx((A[0] - nx * q0, A[1] - ny * q0))])], 255, cv2.LINE_AA, 3)
        if depth < 2 and i > 0 and R.random() < (.55 if depth == 0 else .25):
            walk(A, math.atan2(B[1] - A[1], B[0] - A[0]) + R.choice([-1, 1]) * R.uniform(.35, .75), (tot - run + L) * R.uniform(.35, .7), q0 * .55, depth + 1)
R = np.random.default_rng(11)
for s in (-1, 1):
    for y, a, ln, w0 in ((.72, 66, .50, .013), (.48, 36, 1.0, .021), (.24, 17, .58, .013), (.06, 3, 1.22, .022), (-.16, -11, .62, .014), (-.36, -27, 1.05, .020), (-.60, -52, .66, .015)):
        yy = y + R.uniform(-.05, .05); an = math.radians(a + R.uniform(-9, 9)); an = an if s > 0 else math.pi - an
        walk((mid_x(yy) + s * width(yy, s) * .80, yy), an, ln * R.uniform(.85, 1.12), w0, 0)
walk((mid_x(1), 1.05), math.pi / 2 + .12, .30, .013, 0); walk((mid_x(-1), -1.06), -math.pi / 2 - .14, .24, .013, 0)
i1 = ink.astype(np.float32) / 255; do = cv2.distanceTransform(255 - ink, cv2.DIST_L2, 5) / CP
Yc, Xc = np.mgrid[0:chh, 0:cw].astype(np.float32); Xc = Xc / CP - CW; Yc = CH - Yc / CP
rad = np.sqrt((Xc / 1.35) ** 2 + (Yc / 1.15) ** 2)
fade = 1 - ss(.30, .95, rad); nz = samp(n_mid, Xc * .5, Yc * .5)
lit = np.exp(-do / .0045) * (1 - i1) * (.10 + 1.0 * ss(.35, .65, nz)); halo = np.exp(-do / .026) * .14 * (1 - i1)
a = np.clip(i1 * .95 + lit * fade * .95 + halo * fade, 0, 1)
v = np.clip(lit * (.35 + .75 * fade), 0, 1)
col = grad(v, [(0, (120,) * 3), (.35, (190,) * 3), (.7, (240,) * 3), (1, (255,) * 3)]) * (1 - i1[..., None]) + 5 * i1[..., None]
save('crack', col, a, (.25 + .75 * v) * (1 - i1))
# 금을 따라 번쩍일 때(번개처럼 속까지 하얗게)
thin = np.exp(-do / .0035); v = np.clip(i1 * .85 + thin * .6, 0, 1) * (.25 + .75 * fade)
save('hot', grad(v, [(0, (130,) * 3), (.4, (200,) * 3), (.75, (240,) * 3), (1, (255,) * 3)]), np.clip(i1 + thin * .8 + np.exp(-do / .035) * .30, 0, 1) * (.15 + .85 * fade), .3 + .7 * v)
cv2.imwrite(f'{OUT}/smooth.png', np.full((64, 64, 3), 40, np.uint8))        # 유리 거칠기(매끈)
np.save(f'{OUT}/_mask.npy', m1); print('textures ok')
# ── 모형 (블렌더 (-x, -깊이, 위) → 로블록스에서 앞(+Z)을 보고 그림이 뒤집히지 않음 — tools/portal_energy.py 와 같은 규칙)
import bpy
from mathutils import Vector
from mathutils.geometry import delaunay_2d_cdt
bpy.ops.wm.read_factory_settings(use_empty=True)
def obj(name, vs, fs, uv, smooth=True):
    m = bpy.data.meshes.new(name); m.from_pydata([(-x, z, y) for x, y, z in vs], [], fs); l = m.uv_layers.new(name='UVMap'); k = 0
    for f in m.polygons:
        f.use_smooth = smooth
        for li, vi in zip(f.loop_indices, f.vertices): l.data[li].uv = uv(vi, f.index) if callable(uv) else uv[vi]
    m.update(); m.materials.append(bpy.data.materials.new(name)); o = bpy.data.objects.new(name, m); bpy.context.scene.collection.objects.link(o)
    print(name, 'v', len(vs), 'f', len(fs), 'n', [round(c, 2) for c in m.polygons[0].normal]); return o
def front(vs, fs):                                                       # 앞(+z)을 보게 감는 방향을 맞춤(x 를 뒤집어 쓰므로 반대로)
    out = []
    for f in fs:
        a, b, c = (vs[i] for i in f[:3]); z = (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0]); out.append(tuple(f) if z > 0 else tuple(f[::-1]))
    return out
cs, _ = cv2.findContours(m1, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE); c = max(cs, key=cv2.contourArea); c = cv2.approxPolyDP(c, 3.0, True)[:, 0, :].astype(float)
rim = [(x / PPU - HW, HH - y / PPU) for x, y in c]; pts = [Vector(p) for p in rim]; ne = len(pts)
for iy in range(-22, 23):
    for ix in range(-6, 7):
        x, y = ix * .045 + (.022 if iy % 2 else 0), iy * .05; px_, py_ = int((x + HW) * PPU), int((HH - y) * PPU)
        if 0 <= px_ < W and 0 <= py_ < H and din[py_, px_] > .018: pts.append(Vector((x, y)))
v2, _, f2, *_ = delaunay_2d_cdt(pts, [(i, (i + 1) % ne) for i in range(ne)], [], 1, 1e-5)
def depth_of(x, y, D):
    px_, py_ = min(max(int((x + HW) * PPU), 0), W - 1), min(max(int((HH - y) * PPU), 0), H - 1); q = min(1, din[py_, px_] / .17); return -D * (1 - (1 - q) ** 1.7)
for name, D in (('maw', .30), ('veil', .13)):
    vs = [(p.x, p.y, depth_of(p.x, p.y, D)) for p in v2]
    obj(name, vs, front(vs, f2), [(.5 + p.x / (2 * HW), .5 + p.y / (2 * HH)) for p in v2])
def sheet(name, hw, hh, nx, ny, bend):
    vs = [(-hw + 2 * hw * i / nx, -hh + 2 * hh * j / ny) for j in range(ny + 1) for i in range(nx + 1)]; fs = [(j * (nx + 1) + i, j * (nx + 1) + i + 1, (j + 1) * (nx + 1) + i + 1, (j + 1) * (nx + 1) + i) for j in range(ny) for i in range(nx)]
    obj(name, [(x, y, bend * (x * x + .35 * y * y)) for x, y in vs], front(vs, fs), [(.5 + x / (2 * hw), .5 + y / (2 * hh)) for x, y in vs])
sheet('sheet_t', HW, HH, 2, 4, 0); sheet('sheet_c', CW, CH, 12, 8, .075)   # 금은 바깥으로 갈수록 앞으로 휘어 허공을 감쌈
# 유리 조각: 앞뒤 면 = 비친 하늘, 비스듬히 깎인 모서리 = 흰 칸. (꼭짓점들, 두께, 모서리 폭, 그림에서 볼 자리(가운데 u, v 아래에서부터, 배율))
G = {
 'g1': ([(-.48, .23), (.01, .26), (.30, -.05), (.48, -.27), (-.04, -.17), (-.26, .02)], .040, .024, (.38, .52, .72)),
 'g2': ([(-.20, .21), (.45, .44), (.35, -.03), (-.03, -.42), (-.47, -.41), (-.34, -.09)], .044, .026, (.52, .54, .84)),
 'g3': ([(.08, .22), (.09, .02), (-.05, -.22), (-.11, -.05)], .026, .016, (.52, .66, .62)),
 'g4': ([(-.25, -.14), (-.08, .11), (.24, .14), (.12, -.08)], .030, .018, (.70, .44, .66)),
 'g5': ([(-.20, .26), (.08, .14), (.20, -.29), (-.09, -.04)], .032, .019, (.50, .54, .74)),
 'g6': ([(-.11, .02), (.03, .05), (.12, -.02), (-.01, -.06)], .018, .012, (.40, .56, 1.2)),
 'g7': ([(-.06, .09), (.06, .03), (.02, -.09)], .016, .010, (.62, .62, 1.5)),
 'g8': ([(-.02, .15), (.03, -.01), (.0, -.16), (-.035, .01)], .016, .010, (.34, .56, .90)),
 'g9': ([(-.17, .05), (.02, .09), (.20, .0), (-.03, -.07)], .024, .014, (.60, .50, .90)),
}
def inset(P, k):
    n = len(P); out = []
    for i in range(n):
        a, b, c = P[i - 1], P[i], P[(i + 1) % n]
        def off(p, q):
            dx, dy = q[0] - p[0], q[1] - p[1]; L = math.hypot(dx, dy); return (p[0] - dy / L * k, p[1] + dx / L * k), (dx, dy)
        (p1, d1), (p2, d2) = off(a, b), off(b, c); den = d1[0] * d2[1] - d1[1] * d2[0]
        t = ((p2[0] - p1[0]) * d2[1] - (p2[1] - p1[1]) * d2[0]) / den; out.append((p1[0] + d1[0] * t, p1[1] + d1[1] * t))
    return out
for name, (P, th, bev, (cu, cvv, k)) in G.items():
    hull = cv2.convexHull(np.array(P, np.float32), clockwise=False)[:, 0, :].tolist(); area = sum(hull[i - 1][0] * hull[i][1] - hull[i][0] * hull[i - 1][1] for i in range(len(hull)))
    if area < 0: hull = hull[::-1]
    n = len(hull); q = inset(hull, bev)
    vs = [(x, y, th / 2) for x, y in q] + [(x, y, 0) for x, y in hull] + [(x, y, -th / 2) for x, y in q]
    F = [tuple(range(n))] + [tuple(2 * n + i for i in range(n))[::-1]]
    for i in range(n): j = (i + 1) % n; F += [(i, n + i, n + j, j), (n + i, 2 * n + i, 2 * n + j, n + j)]
    fv = []                                                              # 면마다 꼭짓점을 따로 두어 각이 서게
    ff = []; uvs = []
    for fi, f in enumerate(F):
        base_i = len(fv)
        for vi in f:
            x, y, z = vs[vi]; fv.append((x, y, z)); uvs.append((cu + x * k, cvv + y * k) if fi < 2 else (.985, .015))
        ff.append(tuple(base_i + t for t in range(len(f))))
    obj(name, fv, ff, uvs, False)
bpy.ops.object.select_all(action='SELECT')
bpy.ops.export_scene.fbx(filepath=f'{OUT}/rift.fbx', axis_forward='-Z', axis_up='Y', bake_space_transform=True, mesh_smooth_type='FACE', path_mode='STRIP')
bpy.ops.wm.save_as_mainfile(filepath=f'{OUT}/rift.blend')
