"""포탈 에너지 그림 + 모형 (12-24 사용자 「공 말고 포탈로, 파란 에너지가 도는 포탈」 「마을 포탈 가운데도 더 좋게」)
  python3 tools/portal_energy.py <출력 폴더>
그림(1024, 색 구움): abyss 깊은 속(불투명) · arms 굵은 소용돌이 · fil 가는 빛 결 · rim_a/rim_b 둘레 불길 · 각각 *_e = 빛나는 정도(EmissiveMask)
모형(portal.fbx): bowl 안으로 파인 그릇 · mid 얕은 그릇 · veil 거의 납작한 막 · rim 둘레 판(반지름 1.45) — 반지름 1, 앞 = -Z(로블록스 LookVector)
결은 로그 나선 좌표(각도 + k·ln r)에서 뽑는다 → 돌리기만 해도 안으로 빨려 드는 것처럼 보임. 겹마다 나선 세기가 달라 납작한 바람개비로 안 보인다
"""
import sys, os, math
import numpy as np, cv2
OUT = sys.argv[1]; os.makedirs(OUT, exist_ok=True)
N = 2048; T = 1024
def tile(seed, cells, octs=5, gain=0.5):
    """가로세로 이어지는 잡음 0~1"""
    r = np.random.default_rng(seed); out = np.zeros((T, T), np.float32); a = 1.0
    for o in range(octs):
        c = cells * 2 ** o
        if c > T // 2: break
        g = r.random((c, c)).astype(np.float32)
        g = np.pad(g, 2, mode='wrap')
        k = T // c
        b = cv2.resize(g, None, fx=k, fy=k, interpolation=cv2.INTER_CUBIC)
        s = 2 * k; out += a * b[s:s + T, s:s + T]; a *= gain
    out -= out.min(); return out / out.max()
def samp(t, u, v):
    return cv2.remap(np.pad(t, ((0, 1), (0, 1)), mode='wrap'), (np.mod(u, 1) * T).astype(np.float32), (np.mod(v, 1) * T).astype(np.float32), cv2.INTER_LINEAR)
def ss(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def ridge(n, p):
    return (1 - np.abs(2 * n - 1)) ** p
def grad(x, stops):
    x = np.clip(x, 0, 1); xs = [s[0] for s in stops]
    return np.stack([np.interp(x, xs, [s[1][i] for s in stops]) for i in range(3)], -1).astype(np.float32)
def coords(R):
    y, x = np.mgrid[0:N, 0:N].astype(np.float32); c = (N - 1) / 2
    x = (x - c) / (N / 2) * R; y = (y - c) / (N / 2) * R
    return np.sqrt(x * x + y * y) + 1e-5, np.arctan2(y, x)
def save(name, rgb, a, e):
    im = np.dstack([np.clip(rgb, 0, 255), np.clip(a, 0, 1) * 255])
    im = cv2.resize(im.astype(np.float32), (1024, 1024), interpolation=cv2.INTER_AREA)
    cv2.imwrite(f'{OUT}/{name}.png', cv2.cvtColor(im.round().astype(np.uint8), cv2.COLOR_RGBA2BGRA))
    ee = cv2.resize((np.clip(e, 0, 1) * 255).astype(np.float32), (1024, 1024), interpolation=cv2.INTER_AREA).round().astype(np.uint8)
    cv2.imwrite(f'{OUT}/{name}_e.png', ee)
TAU = 2 * math.pi
n_lo, n_mid, n_hi, n_w = tile(3, 4, 5), tile(8, 8, 6, 0.55), tile(21, 32, 4, 0.6), tile(55, 3, 4)
r, th = coords(1.0); lr = np.log(r + 0.03)
def spiral(k, warp, seed):
    w = samp(n_w, th / TAU + seed * .37, lr * 0.22 + seed * .11) - 0.5
    w2 = samp(n_mid, th / TAU + seed * .71, lr * 0.35 + seed * .53) - 0.5
    return th + k * lr + warp * (w * 2.4 + w2 * 0.16), lr + 0.35 * warp * w
# ── 깊은 속: 가운데는 밤처럼 어둡고 둘레로 갈수록 파랗다. 넓은 구름 결
s, l = spiral(2.4, 1.0, 1)
cloud = samp(n_lo, s / TAU * 2, l * 0.35); streak = samp(n_mid, s / TAU * 3, l * 0.22); fine = samp(n_hi, s / TAU * 4, l * 0.10)
v = 0.55 * cloud + 0.3 * streak + 0.15 * fine; v = (v - 0.3) / 0.45
depth = ss(0.0, 1.0, r) ** 0.9
lum = np.clip(depth * (0.25 + 0.75 * v), 0, 1)
col = grad(lum, [(0, (2, 3, 14)), (0.18, (5, 12, 44)), (0.42, (10, 42, 128)), (0.68, (24, 96, 214)), (0.86, (74, 164, 250)), (1, (160, 220, 255))])
star = (samp(n_hi, s / TAU * 9, l * 1.6) > 0.86) * samp(n_mid, s / TAU * 5, l * 0.9) ** 2 * ss(0.12, 0.4, r)
col += star[..., None] * np.array([90, 150, 200], np.float32)
save('abyss', col, np.ones_like(r), 0.35 + 0.65 * lum)
# ── 굵은 소용돌이 팔 셋(결이 살아 있는 붓질)
s, l = spiral(3.1, 0.9, 2)
arm = 0.5 + 0.5 * np.cos(3 * s + 2.6 * (samp(n_lo, s / TAU * 2, l * 0.3) - 0.5))
hair = ridge(samp(n_mid, s / TAU * 5, l * 0.16), 1.6); hair2 = ridge(samp(n_hi, s / TAU * 5, l * 0.07), 1.3)
soft = samp(n_lo, s / TAU * 4, l * 0.12)
body = ss(0.25, 1.0, arm) * (0.30 + 0.45 * soft + 0.28 * hair + 0.14 * hair2)
fade = ss(0.10, 0.42, r) * (1 - ss(0.93, 1.0, r))
a = np.clip(body * fade * 1.15, 0, 1)
t = np.clip(body * (0.55 + 0.6 * r), 0, 1)
col = grad(t, [(0, (14, 60, 190)), (0.35, (32, 118, 240)), (0.65, (92, 190, 255)), (0.9, (190, 236, 255)), (1, (236, 250, 255))])
save('arms', col, a, 0.4 + 0.6 * t)
# ── 가는 빛 결: 성기고 또렷하게, 끝이 가늘어지는 실
s, l = spiral(4.4, 0.7, 5)
m1 = samp(n_mid, s / TAU * 4, l * 0.10); gate = ss(0.52, 0.74, samp(n_lo, s / TAU * 3, l * 0.55))
line = ridge(m1, 9) + 0.8 * ridge(samp(n_hi, s / TAU * 2, l * 0.055), 12)
f = np.clip(line * gate, 0, 1)
fade = ss(0.12, 0.35, r) * (1 - ss(0.94, 1.0, r))
a = np.clip(f * fade * 1.3, 0, 1)
col = grad(f, [(0, (60, 150, 255)), (0.4, (140, 214, 255)), (1, (240, 252, 255))])
save('fil', col, a, 0.5 + 0.5 * f)
# ── 둘레: 도는 쪽으로 누운 불길 + 가는 심지. 판 반지름 1.45
R = 1.45
for name, seed, k, reach in (('rim_a', 3, 1.0, 0.36), ('rim_b', 9, 0.7, 0.24)):
    rr, tt = coords(R); d = rr - 1.0
    lean = tt + (3.0 if seed == 3 else 4.2) * np.abs(d) * np.sign(d + 1e-9) * k
    w = samp(n_w, lean / TAU + seed * .3, d * 0.5) - 0.5
    u = lean + 0.35 * w
    big = samp(n_lo, u / TAU * 2 + seed * .17, d * 0.35 + seed * .4); mid = samp(n_mid, u / TAU * 4 + seed * .29, d * 0.55 + seed * .2); hi = samp(n_hi, u / TAU * 4, d * 0.5 + seed * .6)
    h = np.clip((0.55 * big + 0.45 * mid - 0.28) / 0.44, 0, 1)          # 그 각도의 불길 높이
    out = 1 - ss(0.0, 1.0, np.clip(d, 0, None) / (0.035 + reach * h ** 1.7))
    inn = 1 - ss(0.0, 1.0, np.clip(-d, 0, None) / (0.05 + 0.16 * mid))
    shape = np.where(d >= 0, out, inn)
    grain = 0.45 + 0.75 * ridge(hi, 1.2) * 0.6 + 0.35 * ridge(mid, 2)
    live = 0.25 + 0.75 * ss(0.36, 0.66, samp(n_lo, u / TAU * 3 + seed * .53, d * 0.2 + .3))   # 심지가 어떤 데는 뜨겁고 어떤 데는 식음
    core = np.exp(-((d - 0.03 * (big - 0.5)) / (0.005 + 0.011 * mid * live)) ** 2) * live
    v = np.clip(shape ** 1.3 * grain * 0.72 + core * 0.8, 0, 1)
    a = np.clip(shape ** 1.15 * grain + core, 0, 1) * (1 - ss(1.38, 1.45, rr))
    col = grad(v, [(0, (8, 40, 168)), (0.3, (24, 98, 236)), (0.58, (76, 180, 255)), (0.82, (178, 232, 255)), (1, (244, 252, 255))])
    save(name, col, a, 0.35 + 0.65 * v)
# 미리 보기(겹쳐서)
def rd(n): return cv2.imread(f'{OUT}/{n}.png', cv2.IMREAD_UNCHANGED).astype(np.float32)
S = 1024; cv = np.zeros((S, S, 3), np.float32) + (22, 16, 18); inner = int(S / 1.45)
def put(img, size):
    global cv
    im = cv2.resize(img, (size, size), interpolation=cv2.INTER_AREA); o = (S - size) // 2; al = im[..., 3:] / 255
    cv[o:o + size, o:o + size] = cv[o:o + size, o:o + size] * (1 - al) + im[..., :3] * al
ab = rd('abyss'); yy, xx = np.mgrid[0:1024, 0:1024]; ab[..., 3] *= (np.hypot(xx - 511.5, yy - 511.5) < 511)
put(ab, inner); put(rd('arms'), inner); put(rd('fil'), inner); put(rd('rim_b'), S); put(rd('rim_a'), S)
cv2.imwrite(f'{OUT}/_preview.jpg', np.clip(cv, 0, 255).astype(np.uint8))
cv2.imwrite(f'{OUT}/_layers.jpg', np.hstack([cv2.resize((rd(n)[..., :3] * rd(n)[..., 3:] / 255).astype(np.uint8), (512, 512), interpolation=cv2.INTER_AREA) for n in ('abyss', 'arms', 'fil', 'rim_a', 'rim_b')]))

# ── 모형
import bpy
bpy.ops.wm.read_factory_settings(use_empty=True)
def disc(name, rad, depth, pw, rings=14, seg=64):
    """평면 원판(위치 그대로 UV). depth>0 이면 가운데가 뒤(+Z, 로블록스 뒤쪽)로 파임"""
    vs, fs, uv = [(0, -depth, 0)], [], [(0.5, 0.5)]   # 블렌더 (-x, -깊이, 위) → 로블록스에서 앞(-Z)을 보고 그림이 뒤집히지 않음
    for i in range(1, rings + 1):
        q = i / rings
        for j in range(seg):
            t = j / seg * TAU; x, y = math.cos(t) * q, math.sin(t) * q
            vs.append((-x * rad, -depth * (1 - q) ** pw if depth else 0, y * rad)); uv.append((0.5 + x / 2, 0.5 + y / 2))
    for j in range(seg): fs.append((0, 1 + (j + 1) % seg, 1 + j))
    for i in range(rings - 1):
        for j in range(seg):
            a = 1 + i * seg + j; b = 1 + i * seg + (j + 1) % seg; fs.append((a, b, b + seg, a + seg))
    m = bpy.data.meshes.new(name); m.from_pydata(vs, [], [f[::-1] for f in fs]); l = m.uv_layers.new(name='UVMap')
    for lo in m.loops: l.data[lo.index].uv = uv[lo.vertex_index]
    for p in m.polygons: p.use_smooth = True
    m.update(); print(name, 'normal', m.polygons[0].normal[:]); m.materials.append(bpy.data.materials.new(name)); o = bpy.data.objects.new(name, m); bpy.context.scene.collection.objects.link(o)
disc('bowl', 1.0, 0.62, 1.35); disc('mid', 1.0, 0.34, 1.2); disc('veil', 1.0, 0.12, 1.0, 10); disc('rim', 1.45, 0.0, 1, 6)
bpy.ops.export_scene.fbx(filepath=f'{OUT}/portal.fbx', axis_forward='-Z', axis_up='Y', bake_space_transform=True, mesh_smooth_type='FACE', path_mode='STRIP')
