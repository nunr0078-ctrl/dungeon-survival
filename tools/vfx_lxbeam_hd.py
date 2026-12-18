# 비전 광선(LX NovaLance_arcane) 그림 우리 고해상도판 (12-18 밤, 사용자 「산 팩 그림 해상도 한계인 것 고해상도로 새로 그려」)
#   원본: 빔 띠 Sheath·Rags·Trench = 폭 256px(길이 1024) · 터짐 입자 F·B·MF·MB = 4×4(칸당 256)
#   → 빔 띠는 폭 1024 로(길이 방향 이음매 없이 감김), 터짐은 2×2(칸당 512) 플립북으로 새로 그림. 색은 원본(비전 파랑) 흐름 그대로
#   python3 tools/vfx_lxbeam_hd.py → assets/vfx_hd/nova_*.png
import os, math, random, importlib.util
import numpy as np
import cv2

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "assets", "vfx_hd")
spec = importlib.util.spec_from_file_location("ff", os.path.join(HERE, "vfx_flamefan_hd.py"))
ff = importlib.util.module_from_spec(spec); spec.loader.exec_module(ff)
S = 1024
rng = np.random.default_rng(1219)


def seamless(n, cells, w, aniso=(1, 1)):
    acc = np.zeros((n, n), np.float32)
    for c, ww in zip(cells, w):
        cx, cy = max(1, int(c * aniso[0])), max(1, int(c * aniso[1]))
        g = rng.random((cy, cx)).astype(np.float32)
        big = cv2.resize(np.tile(g, (3, 3)), (3 * n, 3 * n), interpolation=cv2.INTER_CUBIC)
        acc += big[n:2 * n, n:2 * n] * ww
    acc -= acc.min(); acc /= acc.max()
    return acc


BLUE = np.array([[0.0, 8, 14, 40], [0.25, 20, 50, 150], [0.5, 50, 110, 255], [0.75, 140, 190, 255], [1.0, 245, 250, 255]], np.float32)


def ramp(h, R=BLUE):
    h = np.clip(h, 0, 1)
    return np.dstack([np.interp(h, R[:, 0], R[:, i]) for i in (3, 2, 1)])  # BGR


def ss(e0, e1, x):
    t = np.clip((x - e0) / (e1 - e0), 0, 1)
    return t * t * (3 - 2 * t)


def save(name, bgr, a):
    img = np.dstack([bgr, np.clip(a, 0, 1) * 255]).astype(np.uint8)
    cv2.imwrite(os.path.join(OUT, name + ".png"), img)
    return img


yy, xx = np.mgrid[0:S, 0:S].astype(np.float32)
U = (xx - S / 2) / (S / 2)  # 폭 방향 −1..1 (빔 가운데 0)


def sheath():
    # 길이(세로)로 길게 늘어진 가는 결 여러 겹 + 가로 일렁임, 가운데 흰 띠 · 양옆 파랑 · 검은 구멍 · 들쭉날쭉한 가장자리
    n1 = seamless(S, (6, 12, 24, 48, 96), (1, .55, .3, .16, .08), aniso=(1.0, 0.25))
    n2 = seamless(S, (4, 8, 16), (1, .5, .25), aniso=(1, 0.5))
    n3 = seamless(S, (16, 32, 64), (1, .5, .25), aniso=(1, 0.2))
    fine = seamless(S, (64, 128, 256), (1, .6, .35), aniso=(1, 0.03))  # 세로로 가는 결(머리카락 같은 줄)
    fine2 = seamless(S, (32, 96), (1, .5), aniso=(1, 0.05))
    sway = (n2 - 0.5) * 0.35
    u = U + sway
    edge = 0.8 + 0.28 * (n1 - 0.5)
    body = ss(edge, edge - 0.14, np.abs(u))
    holes = ss(0.64, 0.74, n3) * ss(0.12, 0.42, np.abs(u))
    d = body * (1 - 0.95 * holes)
    lines = 0.55 + 0.9 * (fine - 0.5) + 0.5 * (fine2 - 0.5)
    heat = (0.38 + 0.58 * ss(0.42, 0.0, np.abs(u + 0.12 * (n3 - 0.5))) + 0.18 * (n1 - 0.5)) * d * np.clip(lines, 0.35, 1.3)
    a = np.clip(d * 1.3, 0, 1) * np.clip(0.55 + 0.6 * lines, 0, 1)
    return save("nova_sheath_hd", ramp(np.clip(heat, 0, 1)), a)


def rags():
    n1 = seamless(S, (8, 16, 32, 64), (1, .5, .28, .14), aniso=(1, 0.22))
    n2 = seamless(S, (4, 8), (1, .5), aniso=(1, 0.4))
    fine = seamless(S, (64, 128), (1, .5), aniso=(1, 0.05))
    m = ss(0.68, 0.76, n1) * ss(0.95, 0.55, np.abs(U + (n2 - 0.5) * 0.4)) * (0.6 + 0.6 * fine)
    bgr = ramp(np.full((S, S), 0.08, np.float32) + 0.12 * fine)
    return save("nova_rags_hd", bgr, np.clip(m, 0, 1) * 0.95)


def trench():
    n1 = seamless(S, (8, 16, 32, 128, 256), (1, .5, .3, .2, .15), aniso=(1, 0.15))
    w = 0.10 + 0.04 * (n1 - 0.5)
    core = ss(w, w * 0.3, np.abs(U + 0.04 * (n1 - 0.5)))
    fur = ss(0.55, 0.0, np.abs(U)) * ss(0.45, 0.75, n1) * 0.6
    d = np.maximum(core, fur)
    heat = 0.35 + 0.6 * core
    return save("nova_trench_hd", ramp(heat * d + 0.0), np.clip(d, 0, 1))


def sheet2(frames):
    out = np.zeros((S, S, 4), np.uint8)
    for i, f in enumerate(frames):
        f = cv2.resize(f, (S // 2, S // 2), interpolation=cv2.INTER_AREA)
        y, x = divmod(i, 2)
        out[y * 512:(y + 1) * 512, x * 512:(x + 1) * 512] = f
    return out


def blue_fan(name, squash, spread, n_spk, table, full=False):
    """원본 B·F(바닥에 납작한 부채) · MB·MF(사방 별) — 4 프레임을 2×2 한 장(칸당 512)"""
    ff.RAMP[:] = [(0.0, (1.0, 1.0, 1.0)), (0.3, (0.75, 0.86, 1.0)), (0.55, (0.35, 0.55, 1.0)), (0.8, (0.12, 0.25, 0.85)), (1.0, (0.04, 0.08, 0.35))]
    sps = ff.spikes(31 + n_spk, n_spk, spread, 0.8)
    frames = []
    for f, (rad, h0, h1, al, brk) in enumerate(table):
        R = rad * S * 0.5 * (1.45 if squash < 1 else 1.0)
        def draw(ctx):
            cx, cy = S / 2, S / 2
            ctx.translate(cx, cy); ctx.scale(1, squash)
            for sp in sps:
                ff.stroke(ctx, 0, 0, sp, R, h0, h1, al, ff.dashes(sp, brk))
                if full:
                    ff.stroke(ctx, 0, 0, dict(sp, ang=sp["ang"] + math.pi), R, h0, h1, al, ff.dashes(sp, brk))
        rgb, a = ff.render(draw)
        rgb, a = ff.glowify(rgb, a, 0.5, 10)
        frames.append(np.dstack([rgb, a * 255]).astype(np.uint8))
    img = sheet2(frames)
    cv2.imwrite(os.path.join(OUT, name + ".png"), img)
    return img


T_B = [(0.55, 0.0, 0.45, 1, 0), (0.8, 0.1, 0.7, 1, 0), (0.92, 0.3, 0.9, 0.85, 1), (0.98, 0.5, 1.0, 0.5, 3)]
T_F = [(0.5, 0.25, 0.75, 0.7, 0), (0.75, 0.4, 0.9, 0.65, 0), (0.9, 0.55, 1.0, 0.5, 2), (0.97, 0.7, 1.0, 0.3, 4)]
T_M = [(0.35, 0.0, 0.4, 1, 0), (0.6, 0.05, 0.6, 1, 0), (0.8, 0.25, 0.85, 0.85, 1), (0.95, 0.45, 1.0, 0.5, 3)]


def prev(imgs, path):
    cells = []
    for im in imgs:
        al = im[..., 3:4].astype(np.float32) / 255
        c = 28 * (1 - al) + im[..., :3].astype(np.float32) * al
        cells.append(cv2.resize(c.astype(np.uint8), (300, 300), interpolation=cv2.INTER_AREA))
    cv2.imwrite(path, np.hstack(cells))


if __name__ == "__main__":
    a = sheath(); b = rags(); c = trench()
    d = blue_fan("nova_b_hd", 0.32, 84, 44, T_B)
    e = blue_fan("nova_f_hd", 0.32, 84, 30, T_F)
    f = blue_fan("nova_mb_hd", 1.0, 180, 26, T_M, full=False)
    g = blue_fan("nova_mf_hd", 1.0, 180, 18, T_F)
    prev([a, b, c, d, e, f, g], "/tmp/nova_prev.jpg")
    print("ok")
