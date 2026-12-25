# 3층 강철바위 언덕의 눈 그림(12-25 사용자: 「눈결정이나 눈으로 엄청 이뻐야 함」 · 「작고 실제 눈 크기로」). 오로라 그림은 floor3_aurora.py
#   python3 tools/floor3_snow.py <출력 폴더>   → f3_sn1 ~ 8(눈송이 하나씩) · f3_flake(싸락눈 넷 2×2, 입자용) .png · f3_flake.fbx(얇은 판) + 미리보기 f3_ones.jpg
import sys, os, math, random
import numpy as np, cv2, cairocffi as cairo
OUT = sys.argv[1]; os.makedirs(OUT, exist_ok=True)
sm = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))


# ── 눈결정: 여섯 가지가 똑같은 얼음. 넓게 번진 빛 → 몸 → 가는 심지 순서로 세 번 그어 두께와 반짝임을 냄
def crystal(S, kind, seed):
    R = random.Random(seed); s = cairo.ImageSurface(cairo.FORMAT_ARGB32, S, S); c = cairo.Context(s); c.translate(S / 2, S / 2); U = S * .455
    c.set_line_cap(cairo.LINE_CAP_ROUND); c.set_line_join(cairo.LINE_JOIN_ROUND); seg, plate, core = [], [], []
    d60 = math.pi / 3
    def branch(x, y, a, L, w, deep):  # 곁가지(60도로 뻗음), 끝으로 갈수록 가늘게
        ex, ey = x + math.cos(a) * L, y + math.sin(a) * L; seg.append((x, y, ex, ey, w, w * .45))
        if deep and L > .075:
            n = max(1, int(L / .092))
            for i in range(1, n + 1):
                q = i / (n + 1) + .05; l2 = L * .40 * (1 - q) + .020
                for sd in (-1, 1): branch(x + math.cos(a) * L * q, y + math.sin(a) * L * q, a + sd * d60, l2, w * .6, False)
    def hexa(r, cx=0, cy=0, tw=0): return [(cx + math.cos(k * d60 + tw) * r, cy + math.sin(k * d60 + tw) * r) for k in range(6)]
    if kind == 0:  # 별 모양 나뭇가지 결정
        seg.append((0, 0, .985, 0, .024, .007))
        for i, (q, L) in enumerate(((.20, .09), (.31, .21), (.43, .31), (.55, .345), (.67, .27), (.785, .175), (.885, .095))):
            for sd in (-1, 1): branch(q, 0, sd * d60, L, .0155, L > .2)
        core += [(.175, .16), (.115, .20), (.055, .5)]
    elif kind == 1:  # 부채 판 결정
        arm = [(.10, 0), (.30, -.088), (.60, -.15), (.80, -.205), (.93, -.11), (.985, 0), (.93, .11), (.80, .205), (.60, .15), (.30, .088)]; plate.append((arm, .30)); seg.append((0, 0, .97, 0, .017, .008))
        for q, l in ((.40, .125), (.56, .175), (.72, .215)):
            for sd in (-1, 1): seg.append((q, 0, q + math.cos(d60) * l, sd * math.sin(d60) * l, .010, .006))
        inner = [(.46, 0), (.66, -.085), (.84, -.10), (.90, 0), (.84, .10), (.66, .085)]; plate.append((inner, .22)); core += [(.275, .13), (.19, .15), (.09, .4)]
    elif kind == 2:  # 고사리 결정: 곧은 곁가지가 나란히
        seg.append((0, 0, .985, 0, .020, .006))
        for q, L in ((.17, .10), (.27, .17), (.37, .225), (.47, .245), (.57, .225), (.67, .185), (.77, .14), (.87, .09)):
            for sd in (-1, 1): branch(q, 0, sd * d60, L, .0125, False)
        core += [(.10, .22), (.05, .5)]
    else:  # 판과 별이 겹친 결정: 가지 끝마다 작은 육각판
        seg.append((0, 0, .80, 0, .022, .013)); core += [(.365, .12), (.255, .13), (.13, .28)]; plate.append((hexa(.135, .845), .42)); plate.append((hexa(.075, .845), .36))
        for q, l in ((.46, .16), (.60, .11)):
            for sd in (-1, 1): seg.append((q, 0, q + math.cos(d60) * l, sd * math.sin(d60) * l, .013, .009)); plate.append((hexa(.045, q + math.cos(d60) * (l + .035), sd * math.sin(d60) * (l + .035)), .5))
        for sd in (-1, 1): seg.append((0, 0, .36 * math.cos(math.pi / 6), sd * .36 * math.sin(math.pi / 6), .008, .008))
    def six(f): [(c.save(), c.rotate(k * d60 + math.pi / 6), f(), c.restore()) for k in range(6)]
    def path(P): c.move_to(P[0][0] * U, P[0][1] * U); [c.line_to(x * U, y * U) for x, y in P[1:]]; c.close_path()
    def taper(x0, y0, x1, y1, w0, w1):
        a = math.atan2(y1 - y0, x1 - x0); nx, ny = -math.sin(a), math.cos(a); path([(x0 + nx * w0, y0 + ny * w0), (x1 + nx * w1, y1 + ny * w1), (x1 + math.cos(a) * w1 * 2, y1 + math.sin(a) * w1 * 2), (x1 - nx * w1, y1 - ny * w1), (x0 - nx * w0, y0 - ny * w0)]); c.fill()
    def body():
        for P, al in plate:
            g = cairo.LinearGradient(0, -.2 * U, .3 * U, .2 * U); g.add_color_stop_rgba(0, 1, 1, 1, al * 1.25); g.add_color_stop_rgba(1, 1, 1, 1, al * .45); path(P); c.set_source(g); c.fill_preserve(); c.set_source_rgba(1, 1, 1, .92); c.set_line_width(S * .0042); c.stroke()
        for e in seg: c.set_source_rgba(1, 1, 1, .52); taper(*e)
        for x0, y0, x1, y1, w0, w1 in seg: c.set_source_rgba(1, 1, 1, .98); taper(x0, y0 - w0 * .30, x1, y1 - w1 * .30, w0 * .34, w1 * .42)  # 한쪽 모서리가 빛남
    six(body)
    for r, al in core:  # 가운데 육각판: 투명한 얼음 + 또렷한 모서리 + 꼭짓점으로 뻗는 능선
        c.save(); c.rotate(math.pi / 6); g = cairo.LinearGradient(-r * U, -r * U, r * U, r * U); g.add_color_stop_rgba(0, 1, 1, 1, al * 1.7); g.add_color_stop_rgba(.55, 1, 1, 1, al * .5); g.add_color_stop_rgba(1, 1, 1, 1, al * 1.1); path(hexa(r)); c.set_source(g); c.fill_preserve(); c.set_source_rgba(1, 1, 1, .95); c.set_line_width(S * .0052); c.stroke(); c.restore()
    s.flush(); a = np.frombuffer(s.get_data(), np.uint8).reshape(S, S, 4)[..., 3].astype(np.float32) / 255
    yy, xx = np.mgrid[0:S, 0:S].astype(np.float32); r = np.hypot(xx - S / 2, yy - S / 2) / (S / 2); a = a * (1.0 - .22 * sm(.35, 1, r))
    glow = cv2.GaussianBlur(a, (0, 0), S / 90) * .34 + cv2.GaussianBlur(a, (0, 0), S / 22) * .30; halo = .12 * np.clip(1 - r, 0, 1) ** 2.2
    return np.clip(a + (1 - a) * (glow + halo), 0, 1) * (1 - sm(.93, 1.0, r))
def sheet(n, cells, tint):
    k = cells[0].shape[0]; a = np.vstack([np.hstack(cells[:2]), np.hstack(cells[2:])]); o = np.empty((k * 2, k * 2, 4), np.uint8); lo, hi = np.array(tint[0], np.float32), np.array(tint[1], np.float32)
    o[..., :3] = np.clip(lo + (hi - lo) * np.clip(a, 0, 1)[..., None] ** .8, 0, 255)[..., ::-1]; o[..., 3] = np.clip(a * 255 + .5, 0, 255); cv2.imwrite(f"{OUT}/{n}.png", o); return o
big = [crystal(1024, k, 5 + k) for k in range(4)]
def flake(S, seed):  # 보슬눈: 작은 결정 몇이 엉겨 붙은 흐릿한 송이
    R = random.Random(seed); a = np.zeros((S, S), np.float32)
    for _ in range(R.randint(4, 6)):
        k = cv2.resize(big[R.randrange(4)], (int(S * R.uniform(.34, .56)),) * 2, interpolation=cv2.INTER_AREA); m = k.shape[0]; M = cv2.getRotationMatrix2D((m / 2, m / 2), R.uniform(0, 60), 1); k = cv2.warpAffine(k, M, (m, m)); q, r = R.uniform(0, 6.28), S * R.uniform(0, .15); x, y = int(S / 2 + math.cos(q) * r - m / 2), int(S / 2 + math.sin(q) * r - m / 2); a[y:y + m, x:x + m] = np.maximum(a[y:y + m, x:x + m], k * R.uniform(.7, 1))
    a = cv2.GaussianBlur(a, (0, 0), S / 38); yy, xx = np.mgrid[0:S, 0:S].astype(np.float32); r = np.hypot(xx - S / 2, yy - S / 2) / (S / 2); return np.clip(a * .82 + .36 * np.clip(1 - r * 1.15, 0, 1) ** 2, 0, 1) * (1 - sm(.8, 1, r))
sheet("f3_flake", [flake(256, 20 + k) for k in range(4)], ((196, 220, 255), (255, 255, 255)))

# 눈송이 하나씩(256px, 조명을 받는 얇은 판에 입힘 — client/AuroraFx 가 한 송이씩 따로 움직임): 1~4 결정 · 5~8 결정 여럿이 엉긴 함박눈
def lit(n, a, shade):  # 얼음 빛깔: 두꺼운 데는 희고 얇은 데는 푸른 기
    o = np.empty(a.shape + (4,), np.uint8); q = np.clip(shade, 0, 1)[..., None]; o[..., :3] = (np.array((196, 218, 246), np.float32) * (1 - q) + np.array((255, 255, 255), np.float32) * q)[..., ::-1]; o[..., 3] = np.clip(a * 255 + .5, 0, 255); cv2.imwrite(f"{OUT}/{n}.png", o); return o
def clump(S, seed):  # 함박눈: 저마다 기운 결정들이 겹쳐 가장자리가 들쭉날쭉한 송이
    R = random.Random(seed); a = np.zeros((S, S), np.float32); sh = np.zeros((S, S), np.float32)
    for _ in range(R.randint(9, 13)):
        m = int(S * R.uniform(.30, .52)); k = cv2.resize(big[R.randrange(4)], (m, m), interpolation=cv2.INTER_AREA); M = cv2.getRotationMatrix2D((m / 2, m / 2), R.uniform(0, 60), 1); k = cv2.warpAffine(k, M, (m, m)); h = max(8, int(m * R.uniform(.45, 1))); k = cv2.resize(k, (m, h), interpolation=cv2.INTER_AREA); M = cv2.getRotationMatrix2D((m / 2, h / 2), R.uniform(0, 180), 1); M[0, 2] += (m - m) / 2; M[1, 2] += (m - h) / 2; k = cv2.warpAffine(k, M, (m, m))
        q, r = R.uniform(0, 6.283), S * R.uniform(.02, .20) * R.uniform(.6, 1.25); x, y = int(S / 2 + math.cos(q) * r - m / 2), int(S / 2 + math.sin(q) * r * .8 - m / 2); x, y = max(0, min(S - m, x)), max(0, min(S - m, y)); v = R.uniform(.62, 1)
        p = a[y:y + m, x:x + m]; sh[y:y + m, x:x + m] = np.where(k > p * .8, v, sh[y:y + m, x:x + m]); a[y:y + m, x:x + m] = 1 - (1 - p) * (1 - k * .92)
    yy, xx = np.mgrid[0:S, 0:S].astype(np.float32); r = np.hypot(xx - S / 2, yy - S / 2) / (S / 2); a = np.clip(a * 1.15 + .30 * np.clip(1 - r * 1.5, 0, 1), 0, 1) * (1 - sm(.86, 1, r)); return cv2.GaussianBlur(a, (0, 0), .8), cv2.GaussianBlur(sh, (0, 0), 2.2)
ONE = [lit(f"f3_sn{k + 1}", np.clip(cv2.resize(big[k], (256, 256), interpolation=cv2.INTER_AREA) * 1.25, 0, 1), cv2.resize(big[k], (256, 256), interpolation=cv2.INTER_AREA) ** .7) for k in range(4)]
ONE += [lit(f"f3_sn{k + 5}", *clump(256, 60 + k)) for k in range(4)]
def paste(o): bg = np.full((256, 256, 3), (60, 34, 20), np.float32); a = o[..., 3:].astype(np.float32) / 255; return bg * (1 - a) + o[..., :3] * a
row = np.hstack([paste(o) for o in ONE]); tiny = np.full((60, row.shape[1], 3), (60, 34, 20), np.float32); x = 10
for s_ in (40, 28, 20, 14, 9, 6):
    for o in ONE: t_ = cv2.resize(paste(o).astype(np.float32), (s_, s_), interpolation=cv2.INTER_AREA); tiny[8:8 + s_, x:x + s_] = t_; x += s_ + 6
cv2.imwrite(f"{OUT}/f3_ones.jpg", np.vstack([row, tiny]), [1, 94])

# 얇은 판 한 장(앞뒤 두 겹, 1×1): 눈송이마다 하나씩
import bpy
bpy.ops.wm.read_factory_settings(use_empty=True); me = bpy.data.meshes.new("F3Flake"); co = [(-.5, 0, -.5), (.5, 0, -.5), (.5, 0, .5), (-.5, 0, .5)]; me.from_pydata(co + co, [], [(0, 1, 2, 3), (7, 6, 5, 4)]); me.uv_layers.new(name="UV").data.foreach_set("uv", np.array([(0, 0), (1, 0), (1, 1), (0, 1), (0, 1), (1, 1), (1, 0), (0, 0)], np.float32).ravel()); ob = bpy.data.objects.new("F3Flake", me); bpy.context.scene.collection.objects.link(ob)
bpy.ops.export_scene.fbx(filepath=f"{OUT}/f3_flake.fbx", use_selection=False, object_types={"MESH"}, mesh_smooth_type="FACE", add_leaf_bones=False, bake_anim=False, path_mode="STRIP")
print("ok")
