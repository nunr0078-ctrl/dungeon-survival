# 장비 아이콘 시안 2 (12-18 밤, 사용자 「3D 모델 그대로 말고 그 모양 바탕으로 2D로, 아니면 3D 모델로 꽉 차게 — 찾아보셈」)
#   업계 흔한 방식(조사): 3D 모델을 찍은 뒤 덧칠(paint-over) — 어두운 외곽선 · 과장된 명암 · 가장자리 하이라이트로 작은 크기에서도 읽히게
#   G1 = 3D 그대로 꽉 차게 + 덧칠 마감(외곽선·윤곽광·대비)   G2 = 같은 모양을 2D 셀 그림으로(색 단계 줄임 · 굵은 외곽선 · 흰 하이라이트 획)
import sys, os, importlib.util
import numpy as np
import cv2
HERE = os.path.dirname(os.path.abspath(__file__))
spec = importlib.util.spec_from_file_location("s", os.path.join(HERE, "skill_icon_shot.py")); s = importlib.util.module_from_spec(spec); spec.loader.exec_module(s)
S = 512
TC = {1: (.6, .6, .6), 2: (.35, .85, .4), 3: (.3, .6, 1), 4: (.7, .4, 1), 5: (1, .6, .2), 6: (1, .25, .25)}


def cut(img):
    m = img.max(-1) > 10
    ys, xs = np.nonzero(m)
    x0, x1, y0, y1 = xs.min(), xs.max(), ys.min(), ys.max()
    side = max(x1 - x0, y1 - y0) + 6
    cx, cy = (x0 + x1) // 2, (y0 + y1) // 2
    pad = cv2.copyMakeBorder(img, side, side, side, side, cv2.BORDER_CONSTANT, value=0)
    c = pad[side + cy - side // 2: side + cy + side // 2, side + cx - side // 2: side + cx + side // 2]
    return c


def alpha_of(c):
    a = (c.max(-1) > 9).astype(np.float32)
    a = cv2.morphologyEx(a, cv2.MORPH_CLOSE, np.ones((5, 5)))
    return cv2.GaussianBlur(a, (0, 0), 0.8)


def g1(c, fill):
    c = cv2.resize(c, (fill, fill), interpolation=cv2.INTER_CUBIC).astype(np.float32) / 255
    a = cv2.resize(alpha_of((c * 255).astype(np.uint8)), (fill, fill))
    # 대비·채도 + 위왼쪽 윤곽광
    hsv = cv2.cvtColor(c, cv2.COLOR_BGR2HSV); hsv[..., 1] = np.clip(hsv[..., 1] * 1.25, 0, 1); hsv[..., 2] = np.clip((hsv[..., 2] - .05) * 1.25, 0, 1)
    c = cv2.cvtColor(hsv, cv2.COLOR_HSV2BGR)
    er = cv2.erode(a, np.ones((7, 7)))
    rim = np.clip(a - er, 0, 1)
    sh = np.roll(np.roll(a, 4, 0), 4, 1)
    rim_lit = np.clip(rim * (a - sh + .3), 0, 1)
    c = c + rim_lit[..., None] * .55
    # 덧칠 느낌: 살짝 뭉갠 뒤 선명하게(붓 결)
    c = cv2.bilateralFilter(c, 7, .12, 5)
    c = cv2.addWeighted(c, 1.6, cv2.GaussianBlur(c, (0, 0), 2), -.6, 0)
    out_a = cv2.dilate(a, np.ones((9, 9)))
    line = np.clip(out_a - a, 0, 1)
    rgb = c * a[..., None] + np.array([.04, .03, .03]) * line[..., None]
    return np.clip(rgb, 0, 1), np.clip(np.maximum(a, line), 0, 1)


def g2(c, fill):
    c = cv2.resize(c, (fill, fill), interpolation=cv2.INTER_CUBIC)
    a = alpha_of(c)
    f = cv2.bilateralFilter(c, 9, 60, 9)
    f = cv2.bilateralFilter(f, 9, 60, 9)
    # 색 단계 줄이기(k-평균 7색) → 셀 그림
    px = f[a > .5].reshape(-1, 3).astype(np.float32)
    k = 7
    _, lab, cen = cv2.kmeans(px, k, None, (cv2.TERM_CRITERIA_EPS + cv2.TERM_CRITERIA_MAX_ITER, 20, 1.0), 3, cv2.KMEANS_PP_CENTERS)
    q = np.zeros_like(f); q[a > .5] = cen[lab.ravel()].astype(np.uint8)
    q = cv2.medianBlur(q, 5).astype(np.float32) / 255
    hsv = cv2.cvtColor(q, cv2.COLOR_BGR2HSV); hsv[..., 1] = np.clip(hsv[..., 1] * 1.4, 0, 1); hsv[..., 2] = np.clip(hsv[..., 2] * 1.25, 0, 1)
    q = cv2.cvtColor(hsv, cv2.COLOR_HSV2BGR)
    # 안쪽 선(색 경계) + 굵은 바깥선
    g = cv2.cvtColor((q * 255).astype(np.uint8), cv2.COLOR_BGR2GRAY)
    edges = cv2.Canny(g, 30, 80).astype(np.float32) / 255
    edges = cv2.GaussianBlur(cv2.dilate(edges, np.ones((2, 2))), (0, 0), .7) * a
    q = q * (1 - edges[..., None] * .75)
    # 밝은 쪽 하이라이트 획
    er = cv2.erode(a, np.ones((9, 9)))
    sh = np.roll(np.roll(er, 6, 0), 6, 1)
    hl = np.clip(er - sh, 0, 1)
    hl = cv2.GaussianBlur(hl, (0, 0), 1.2)
    q = np.clip(q + hl[..., None] * .7, 0, 1)
    out_a = cv2.dilate(a, np.ones((11, 11)))
    line = np.clip(out_a - a, 0, 1)
    rgb = q * a[..., None] + np.array([.05, .04, .04]) * line[..., None]
    return np.clip(rgb, 0, 1), np.clip(np.maximum(a, line), 0, 1)


def compose(rgb, a, tier, fill, neutral=False):
    yy, xx = np.mgrid[0:S, 0:S].astype(np.float32); d = np.sqrt((xx - S / 2) ** 2 + (yy - S / 2) ** 2) / (S / 2)
    col = np.array([.16, .15, .14] if neutral else TC[tier][::-1], np.float32)
    bg = col[None, None, :] * np.clip(.62 - .55 * d, 0, 1)[..., None]
    o = (S - fill) // 2
    bg[o:o + fill, o:o + fill] = bg[o:o + fill, o:o + fill] * (1 - a[..., None]) + rgb * a[..., None]
    return s.frame_A((np.clip(bg, 0, 1) * 255).astype(np.uint8))


if __name__ == "__main__":
    srcd, od = sys.argv[1], sys.argv[2]
    shots = []
    for i in range(1, 5):
        im = cv2.imread(os.path.join(srcd, "gp%d.jpg" % i))
        w = im.shape[1]
        shots += [im[:, :w // 2], im[:, w // 2:]]
    names = ["넘버스 장검(6)", "방패(4)", "지팡이(5)", "메이스(5)", "활(2)", "단검(6)", "창(6)", "강철 장검(3)"]
    tiers = [6, 4, 5, 5, 2, 6, 6, 3]
    T, G = 150, 20
    H = 60 + 2 * (T + 60) + 120
    sheet = np.full((H, 40 + 8 * (T + G) + 20, 3), 22, np.uint8)
    sheet = s.label(sheet, "장비 아이콘 시안 2 — 게임 3D 모델을 바탕으로(위 G1 3D 꽉 차게 + 덧칠 마감 / 아래 G2 같은 모양 2D 셀 그림)", 40, 14, 24)
    smalls = {1: [], 2: []}
    for i, im in enumerate(shots):
        c = cut(im)
        for row, fn, fill in ((0, g1, 430), (1, g2, 430)):
            rgb, a = fn(c, fill)
            ic = compose(rgb, a, tiers[i], fill)
            x0, y0 = 40 + i * (T + G), 60 + row * (T + 60)
            sheet[y0:y0 + T, x0:x0 + T] = cv2.resize(s.on_bg(ic), (T, T), interpolation=cv2.INTER_AREA)
            sheet = s.label(sheet, ("G1 " if row == 0 else "G2 ") + names[i], x0 + 2, y0 + T + 4, 16, (200, 196, 186))
            smalls[row + 1].append(cv2.resize(s.on_bg(ic), (58, 58), interpolation=cv2.INTER_AREA))
            s.to_png(ic, os.path.join(od, "gear_g%d_%d.png" % (row + 1, i)))
    y0 = 60 + 2 * (T + 60)
    sheet = s.label(sheet, "가방 칸 크기(58px) — G1 · G2", 40, y0, 20, (240, 214, 150))
    for j, o in enumerate(smalls[1] + smalls[2]):
        x = 40 + j * 64 + (24 if j >= 8 else 0)
        sheet[y0 + 34:y0 + 92, x:x + 58] = o
    cv2.imwrite(os.path.join(od, "장비아이콘_시안2_G1G2.png"), sheet)
    print("ok")
