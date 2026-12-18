# 이펙트 그림 고해상도판 (12-18 오후, 사용자 「무조건 스킬 이펙트는 뭉개지거나 흐려지는 거 없게」)
#   로블록스 그림 한 장 최대 1024px → 4×4 플립북이면 칸당 256px 라 화면에 크게(10칸 넘게) 펴면 뭉개짐
#   → 같은 그림을 칸당 512px 로 다시 그려 2×2 네 장(<이름>_hd_0~3)으로 나눔. 엔진(Kit.plane·Kit.emit)이 칸 번호에 따라 장을 바꿔 낌
#   한 장짜리(spark 128 · windline 256)는 크기만 키워 한 장으로
#   python3 tools/vfx_hd.py [이름 ...] → assets/vfx_hd/*.png
import glob
import importlib.util
import math
import os
import random
import re
import sys

import cv2
import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "assets", "vfx_hd")
os.makedirs(OUT, exist_ok=True)
CELL = 512


def load(name):
    spec = importlib.util.spec_from_file_location(name, os.path.join(HERE, name + ".py"))
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m


def rgba_from_alpha(a, v=None):
    a = np.clip(a, 0, 1)
    v = np.ones_like(a) if v is None else np.clip(v, 0, 1)
    g = (v * 255 + 0.5).astype(np.uint8)
    return np.dstack([g, g, g, (a * 255 + 0.5).astype(np.uint8)])


def split(name, frames):
    """16칸(각 CELL×CELL RGBA) → 2×2 네 장"""
    assert len(frames) == 16
    for k in range(4):
        out = np.zeros((CELL * 2, CELL * 2, 4), np.uint8)
        for i in range(4):
            f = frames[k * 4 + i]
            if f.shape[0] != CELL:
                f = cv2.resize(f, (CELL, CELL), interpolation=cv2.INTER_AREA)
            r, c = divmod(i, 2)
            out[r * CELL:(r + 1) * CELL, c * CELL:(c + 1) * CELL] = f
        Image.fromarray(out, "RGBA").save(os.path.join(OUT, "%s_hd_%d.png" % (name, k)))
    print("saved", name)


def hitglow():
    hg = load("vfx_hitglow")
    hs = hg.hs
    hg.C = CELL
    specs = {"s": (hs.spikes_spec(), False), "x": (hs.spec_cross(), False), "b": (hs.spec_burst(), True)}
    for k, (sp, ring) in specs.items():
        for core in (True, False):
            frames = [rgba_from_alpha(np.array(hg.shape(f, sp, ring, core), np.float32) / 255) for f in range(16)]
            split("ig_glow%s_%s" % (k, "core" if core else "glow"), frames)


def burstlines_soft():
    hs = load("vfx_hitstar")
    hs.C = CELL
    rnd = random.Random(3)
    lines = [(rnd.uniform(0, 2 * math.pi), rnd.uniform(0.18, 0.32), rnd.uniform(0.15, 0.32), rnd.uniform(0.006, 0.016)) for _ in range(34)]
    frames = []
    for f in range(16):
        h = np.array(hs.lines_frame(f, lines), np.float32)
        # 예전 soft 판 = 날카로운 선(칸 256)에 흐림 2px · 1.5배 를 맞춰 본 값 → 칸 512 에서 흐림 4px
        s = np.clip(cv2.GaussianBlur(h, (0, 0), 2 * CELL / 256) * 1.5, 0, 255) / 255
        frames.append(rgba_from_alpha(s))
    split("ig_burstlines_soft", frames)


def cut():
    vc = load("vfx_cut")
    vc.C = CELL
    vc.x = np.linspace(0, 1, CELL)[None, :].repeat(CELL, 0)
    vc.y = np.linspace(0, 1, CELL)[:, None].repeat(CELL, 1)
    for glow in (False, True):
        split("ig_cut_glow" if glow else "ig_cut", [rgba_from_alpha(vc.frame(f, glow)) for f in range(16)])


def crack_grow():
    ig = load("vfx_illugen")
    fs = sorted(glob.glob("/tmp/ig/cracks/*.png"), key=ig.num)
    frames = [np.array(Image.open(f).convert("L")) for f in fs]
    seq = frames[20:] + frames[:12]
    n = len(seq)
    cells = []
    for i in range(16):
        t = i / 15
        e = 1 - (1 - t) ** 2.2
        f = seq[min(n - 1, int(round(e * (n - 1))))]
        f = cv2.resize(f, (CELL, CELL), interpolation=cv2.INTER_AREA)
        cells.append(ig.glow_rgba(f / 255.0))
    split("ig_crack_grow", cells)


def spark():
    vt = load("vfx_textures")
    n = 1536
    X, Y = vt.grid(n)
    s = (Y + 0.92) / 1.84
    w = np.clip(np.where(s < 0.12, s / 0.12, (1 - s) / 0.88), 0, 1) ** 0.9 * 0.13
    m = (s > 0) & (s < 1) & (np.abs(X) < w)
    c = m.astype(np.float32)
    halo = np.clip(cv2.GaussianBlur(c, (0, 0), 9 * n / 384) * 1.8, 0, 1) * 0.45
    l, a = vt.finish(np.where(c > 0.5, 1.0, 0.85), np.maximum(c, halo), 512)
    Image.fromarray(vt.to_rgba(l, a), "RGBA").save(os.path.join(OUT, "spark_hd.png"))
    print("saved spark")


def windline():
    vt = load("vfx_textures")
    n = 3072
    X, Y = vt.grid(n)
    cy = 0.55
    dx, dy = X, Y - cy
    r = np.sqrt(dx * dx + dy * dy)
    ph = np.arctan2(dx, -dy)
    al = np.zeros((n, n), np.float32)
    for R, PH, W in ((0.95, 62, 0.03), (0.8, 44, 0.018), (1.08, 34, 0.014)):
        PHr = math.radians(PH)
        prof = np.clip(np.cos(np.clip(ph / PHr, -1, 1) * math.pi / 2), 0, 1) ** 1.2
        wv = W * prof
        al = np.maximum(al, ((np.abs(r - R) < wv) & (np.abs(ph) < PHr)).astype(np.float32))
    l, a = vt.finish(np.ones((n, n), np.float32), al, 1024)
    Image.fromarray(vt.to_rgba(l, a), "RGBA").save(os.path.join(OUT, "windline_hd.png"))
    print("saved windline")


if __name__ == "__main__":
    names = sys.argv[1:] or ["hitglow", "burstlines_soft", "cut", "crack_grow", "spark", "windline"]
    for nm in names:
        globals()[nm]()
