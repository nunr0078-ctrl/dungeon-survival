"""IlluGen 출력(12-12) → 로블록스 플립북 텍스처.

입력(사용자 PC 문서\\DungeonAssets\\vfx_illugen 에서 받아 둔 것):
  /tmp/ig/cracks/floodfill_animated_cracks_Color_<n>.png   (64장, 흰 균열 / 검은 바탕, 20번부터 자라기 시작)
  /tmp/ig/cartoonhit/cartoonhit_01_<nnn>.png               (85장, 회색 만화풍 연기 덩어리 + 노란 별)
  /mnt/user-data/uploads/DungeonAssets/vfx_illugen/sword_slash_3D_pack_1.png  (B 채널 = 세로 빛줄기)

출력: assets/vfx_ig/*.png (모두 1024², 투명 배경, 흰색/회색 바탕 → 로블록스에서 색을 입힘)
  ig_crack_grow_4x4   균열이 가운데서 뻗어 나가는 16칸(흰 심지 + 부드러운 빛 번짐)
  ig_crack_scar       다 자란 균열 한 장(어두운 흉터용, 가장자리 거친 알파)
  ig_dust_4x4         만화풍 흙먼지 덩어리가 부풀었다 흩어지는 16칸(별 지움, 명암 유지)
  ig_streak_wide      위로 갈수록 사라지는 세로 빛줄기 묶음(바닥에서 솟는 기운·베기 잔상)
"""
import glob
import os
import re

import cv2
import numpy as np
from PIL import Image

OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "vfx_ig")
os.makedirs(OUT, exist_ok=True)


def num(f):
    return int(re.findall(r"(\d+)\.png$", f)[0])


def sheet(cells, grid):
    c = 1024 // grid
    out = np.zeros((1024, 1024, 4), np.uint8)
    for i, im in enumerate(cells[: grid * grid]):
        im = cv2.resize(im, (c, c), interpolation=cv2.INTER_AREA)
        y, x = divmod(i, grid)
        out[y * c:(y + 1) * c, x * c:(x + 1) * c] = im
    return out


def save(name, rgba):
    Image.fromarray(rgba, "RGBA").save(os.path.join(OUT, name + ".png"))
    print("saved", name)


def glow_rgba(mask):
    """흰 균열 마스크(0~1) → 흰 심지 + 바깥 빛 번짐. 색은 로블록스에서 입힌다."""
    m = mask.astype(np.float32)
    h = m.shape[0]
    g1 = cv2.GaussianBlur(m, (0, 0), h / 220)
    g2 = cv2.GaussianBlur(m, (0, 0), h / 70)
    a = np.clip(m * 1.0 + g1 * 1.3 + g2 * 1.1, 0, 1)
    # 심지는 하얗게, 번짐은 회색(색을 입히면 진한 색으로 보이게)
    core = np.clip(m + g1 * 0.5, 0, 1)
    v = np.clip(0.55 + 0.45 * core, 0, 1)
    rgb = (np.dstack([v, v, v]) * 255).astype(np.uint8)
    return np.dstack([rgb, (a * 255).astype(np.uint8)])


def cracks():
    fs = sorted(glob.glob("/tmp/ig/cracks/*.png"), key=num)
    frames = [np.array(Image.open(f).convert("L")) for f in fs]
    seq = frames[20:] + frames[:12]  # 자라는 순서(56장)
    n = len(seq)
    pick = []
    for i in range(16):  # 빨리 뻗고 끝에서 천천히(ease-out)
        t = i / 15
        e = 1 - (1 - t) ** 2.2
        pick.append(seq[min(n - 1, int(round(e * (n - 1))))])
    cells = []
    for f in pick:
        f = cv2.resize(f, (256, 256), interpolation=cv2.INTER_AREA)
        cells.append(glow_rgba(f / 255.0))
    save("ig_crack_grow_4x4", sheet(cells, 4))
    # 흉터: 다 자란 균열을 조금 굵게, 가장자리만 살짝 부드럽게(어두운 색으로 칠함)
    full = frames[11].astype(np.float32) / 255
    full = cv2.dilate(full, np.ones((5, 5), np.uint8))
    a = np.clip(cv2.GaussianBlur(full, (0, 0), 2.0) * 1.3, 0, 1)
    rgb = np.full(full.shape + (3,), 255, np.uint8)
    save("ig_crack_scar", np.dstack([rgb, (a * 255).astype(np.uint8)]))


def dust():
    fs = sorted(glob.glob("/tmp/ig/cartoonhit/*.png"), key=num)
    # 4번(처음 부풂)부터 70번(거의 사라짐)까지 16칸
    idx = np.linspace(9, 72, 16).round().astype(int)
    cells = []
    for i in idx:
        im = cv2.cvtColor(np.array(Image.open(fs[i]).convert("RGB")), cv2.COLOR_RGB2HSV).astype(np.float32)
        h, s, v = im[..., 0], im[..., 1] / 255, im[..., 2] / 255
        star = np.clip((s - 0.25) * 4, 0, 1)  # 노란 별·주황 번쩍 = 채도 높은 곳
        star = cv2.dilate(star, np.ones((9, 9), np.uint8))
        # 별 자리는 주변 연기 밝기로 메움
        vv = (v * 255).astype(np.uint8)
        fill = cv2.inpaint(vv, (star > 0.3).astype(np.uint8) * 255, 9, cv2.INPAINT_TELEA).astype(np.float32) / 255
        v2 = v * (1 - star) + fill * star
        a = np.clip((v2 - 0.03) * 2.2, 0, 1)
        # 명암: 밝은 쪽(위) 흰색, 어두운 쪽 회색 — 색을 입히면 만화풍 2단 음영
        # 만화식 2단 음영: 덩어리 윗면(빛 받는 쪽)은 밝게, 나머지는 회색
        H = a.shape[0]
        sh = int(H * 0.035)
        below = np.zeros_like(a)
        below[sh:] = cv2.GaussianBlur(a, (0, 0), H / 90)[:-sh]  # 아래로 민 그림자 덮개
        lit = np.clip((a - below * 0.92) * 3.0, 0, 1)
        tex = np.clip((v2 - 0.3) * 1.4, 0, 1)  # 원본 연기 결
        shade = 0.5 + 0.18 * tex + 0.32 * lit
        shade = cv2.GaussianBlur(shade.astype(np.float32), (0, 0), 1.2)
        rgb = (np.dstack([shade] * 3) * 255).astype(np.uint8)
        rgba = np.dstack([rgb, (a * 255).astype(np.uint8)])
        cells.append(cv2.resize(rgba, (256, 256), interpolation=cv2.INTER_AREA))
    save("ig_dust_4x4", sheet(cells, 4))


def streak():
    im = np.array(Image.open("/mnt/user-data/uploads/DungeonAssets/vfx_illugen/sword_slash_3D_pack_1.png"))
    b = im[..., 2].astype(np.float32) / 255
    h, w = b.shape
    y = np.linspace(0, 1, h)[:, None]  # 아래(1)에서 진하고 위(0)로 사라짐
    fade = np.clip(y * 1.4, 0, 1) ** 1.6
    x = np.linspace(-1, 1, w)[None, :]
    side = np.clip(1 - np.abs(x) ** 3, 0, 1)
    a = np.clip(b * 1.6, 0, 1) * fade * side
    glow = cv2.GaussianBlur(a, (0, 0), 6)
    a = np.clip(a + glow * 0.6, 0, 1)
    rgb = np.full((h, w, 3), 255, np.uint8)
    save("ig_streak_wide", np.dstack([rgb, (a * 255).astype(np.uint8)]))


def soft_ring():
    """얇고 부드러운 충격파 고리(안쪽 흐림 + 밝은 바깥 테)."""
    n = 1024
    yy, xx = np.mgrid[0:n, 0:n].astype(np.float32)
    r = np.hypot(xx - n / 2, yy - n / 2) / (n / 2)
    edge = np.exp(-((r - 0.9) / 0.035) ** 2)
    inner = np.clip((r - 0.45) / 0.45, 0, 1) ** 2.5 * (r < 0.93) * 0.45
    a = np.clip(edge + inner, 0, 1) * (r < 1)
    v = 0.6 + 0.4 * edge
    rgb = (np.dstack([v] * 3) * 255).astype(np.uint8)
    save("ig_ring_soft", np.dstack([rgb, (a * 255).astype(np.uint8)]))


# ---------------------------------------------------------------- 12-12 밤: 평타 베기 잔상 (IlluGen 결 마스크를 호를 따라 휘어 씀)
#   칸 배치는 예전 slash_arc 와 같다: 호의 중심이 칸 (0.5, 0.62), 반지름 0.45, 위로 볼록, 왼쪽 → 오른쪽으로 쓸림
#   두 장: ig_slash_body_4x4(본색 몸통: 바깥 테가 밝고 안쪽으로 결 따라 흩어짐) · ig_slash_core_4x4(흰 심지: 바깥 테 가는 선 + 머리 빛)
#   16칸: 머리는 0~5칸에 끝까지(빨리), 꼬리는 2~15칸에 따라감(늦게) → 쓸고 지나간 자리가 결 따라 사라짐
def _smooth(e0, e1, x):
    t = np.clip((x - e0) / (e1 - e0), 0, 1)
    return t * t * (3 - 2 * t)


def slash(hires=False):
    # hd(12-18 오후, 사용자 「평타 칠 때 화질이 뭉개져 보인다 — 1080 이 아니라 480·360 같다」):
    #   예전엔 4×4 한 장(칸당 256px)이라 화면에서 크게 펼치면 뭉개짐 → 1024 로 그려 칸당 512px, 2×2 네 장(_hd_0~3)으로 나눔
    pack = np.array(Image.open("/mnt/user-data/uploads/DungeonAssets/vfx_illugen/sword_slash_3D_pack_1.png")).astype(np.float32) / 255
    streak_src = cv2.GaussianBlur(pack[..., 2], (0, 0), 0.8 if hires else 1.2)
    noise_src = pack[..., 1]
    n = 1024 if hires else 512
    cell = 512 if hires else 256
    yy, xx = np.mgrid[0:n, 0:n].astype(np.float32) / n
    cx, cy, R = 0.5, 0.62, 0.45
    dx, dy = xx - cx, cy - yy
    r = np.hypot(dx, dy) / R
    ang = np.degrees(np.arctan2(dy, dx))
    aL, aR = 172.0, 8.0
    s = (aL - ang) / (aL - aR)  # 0 왼쪽 끝 → 1 오른쪽 끝
    rin, rout = 0.55, 1.0
    q = (r - rin) / (rout - rin)  # 0 안쪽 → 1 바깥 테
    inside = (ang > -5) & (s > -0.05) & (s < 1.05)
    H, W = streak_src.shape
    sx = np.clip(q, 0, 1) * (W - 1)
    sy = np.clip(s, 0, 1) * (H - 1)
    streak = cv2.remap(streak_src, sx.astype(np.float32), sy.astype(np.float32), cv2.INTER_LINEAR)
    noise = cv2.remap(noise_src, (np.clip(s, 0, 1) * (W - 1)).astype(np.float32), (np.clip(q, 0, 1) * (H - 1) * 0.5).astype(np.float32), cv2.INTER_LINEAR)
    noise = (noise - noise.min()) / (noise.max() - noise.min() + 1e-6)
    bodies, cores = [], []
    for f in range(16):
        u = f / 15
        head = 1 - (1 - min(1.0, f / 5)) ** 2.2  # 빨리 끝까지
        tail = max(0.0, (f - 2) / 13) ** 1.6  # 늦게 따라감
        span = max(head - tail, 1e-3)
        p = (s - tail) / span  # 0 꼬리 → 1 머리
        vis = (p >= 0) & (p <= 1.02) & inside
        pc = np.clip(p, 0, 1)
        th = (pc ** 0.6) * (1 - 0.55 * _smooth(0.9, 1.02, p))  # 머리 바로 뒤가 가장 두껍고 꼬리로 가늘게
        th *= 0.95 - 0.35 * u  # 시간이 갈수록 얇아짐
        thn = th * (0.65 + 0.7 * noise)  # 안쪽 가장자리를 결 따라 들쭉날쭉하게
        band = _smooth(1 - thn - 0.02, 1 - thn + 0.12, q) * _smooth(1.0, 0.955, q)
        grain = 0.28 + 0.72 * np.clip(streak * 1.8, 0, 1)
        diss = 0.15 + 0.85 * u  # 흩어짐: 시간과 꼬리 쪽일수록
        keep = _smooth(diss - 0.25, diss + 0.05, noise * 0.7 + pc * 0.6)
        a_body = band * grain * keep * vis * (0.55 + 0.45 * np.clip(q, 0, 1)) * (1 - _smooth(0.82, 1.0, u))
        v_body = 0.55 + 0.45 * np.clip(q, 0, 1) ** 2
        # 흰 심지: 바깥 테 가는 선(머리 쪽 진함) + 머리 빛
        line = _smooth(0.86, 0.95, q) * _smooth(1.0, 0.965, q) * (pc ** 1.4) * vis
        ha = np.radians(aL - head * (aL - aR))
        hx, hy = cx + np.cos(ha) * R * 0.96, cy - np.sin(ha) * R * 0.96
        hd = np.hypot(xx - hx, yy - hy) / 0.06
        glow = np.exp(-hd ** 2) * (1 - _smooth(0.25, 0.5, u))
        a_core = np.clip(line * (1 - _smooth(0.45, 0.85, u)) * 1.2 + glow * 0.9, 0, 1)
        for arr, v, lst in ((a_body, v_body, bodies), (a_core, np.ones_like(a_core), cores)):
            a = np.clip(arr, 0, 1)
            rgb = (np.dstack([v, v, v]) * 255).astype(np.uint8)
            rgba = np.dstack([rgb, (a * 255).astype(np.uint8)])
            lst.append(cv2.resize(rgba, (cell, cell), interpolation=cv2.INTER_AREA))
    if hires:
        for k in range(4):
            save("ig_slash_body_hd_%d" % k, sheet(bodies[k * 4:(k + 1) * 4], 2))
            save("ig_slash_core_hd_%d" % k, sheet(cores[k * 4:(k + 1) * 4], 2))
        return
    save("ig_slash_body_4x4", sheet(bodies, 4))
    save("ig_slash_core_4x4", sheet(cores, 4))


def slash_hd():
    slash(True)


if __name__ == "__main__":
    import sys
    names = sys.argv[1:] or ["cracks", "dust", "streak", "soft_ring", "slash"]
    for nm in names:
        globals()[nm]()
