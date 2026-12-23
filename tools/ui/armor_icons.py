# 방어구·반지 아이콘 = armor_render.py 로 찍은 투명 PNG + 무기와 같은 G1 마감(덧칠 · 무채색 바탕 · 틀 A) (12-23)
import os, importlib.util
import numpy as np, cv2
HERE = os.path.dirname(os.path.abspath(__file__))
def load(n):
    sp = importlib.util.spec_from_file_location(n, os.path.join(HERE, n + ".py")); m = importlib.util.module_from_spec(sp); sp.loader.exec_module(m); return m
g = load("gear_icon_mock"); s = g.s; S = 512

def g1a(im, fill):
    """gear_icon_mock.g1 과 같은 마감인데 렌더의 진짜 투명도를 씀(어두운 부분이 안 뚫림)"""
    im = cv2.resize(im, (fill, fill), interpolation=cv2.INTER_AREA).astype(np.float32) / 255
    a = im[..., 3]; c = im[..., :3]
    hsv = cv2.cvtColor(c, cv2.COLOR_BGR2HSV); hsv[..., 1] = np.clip(hsv[..., 1] * 1.2, 0, 1); hsv[..., 2] = np.clip((hsv[..., 2] - .04) * 1.12, 0, 1)
    hsv[..., 2] = hsv[..., 2] ** .8  # 5·6단계 보라·짙은 초록이 58px 칸에서 묻히지 않게
    c = cv2.cvtColor(hsv, cv2.COLOR_HSV2BGR)
    er = cv2.erode(a, np.ones((7, 7))); rim = np.clip(a - er, 0, 1); sh = np.roll(np.roll(a, 4, 0), 4, 1)
    c = c + np.clip(rim * (a - sh + .25), 0, 1)[..., None] * .5
    c = cv2.bilateralFilter(c.astype(np.float32), 7, .10, 5); c = cv2.addWeighted(c, 1.5, cv2.GaussianBlur(c, (0, 0), 2), -.5, 0)
    oa = cv2.dilate(a, np.ones((9, 9))); line = np.clip(oa - a, 0, 1)
    rgb = c * a[..., None] + np.array([.04, .03, .03]) * line[..., None]
    return np.clip(rgb, 0, 1).astype(np.float32), np.clip(np.maximum(a, line), 0, 1).astype(np.float32)

def kuwahara(c, r=4):
    """붓 자국: 결은 뭉치고 경계는 또렷하게(손그림 느낌)"""
    k = r + 1; lum = c.mean(-1); best = None; bv = None
    for ax in (0, r):
        for ay in (0, r):
            m = cv2.blur(c, (k, k), anchor=(ax, ay)); l = cv2.blur(lum, (k, k), anchor=(ax, ay)); v = cv2.blur(lum * lum, (k, k), anchor=(ax, ay)) - l * l
            if best is None: best, bv = m.copy(), v
            else:
                q = v < bv; best[q] = m[q]; bv = np.minimum(v, bv)
    return best

def g1b(im, fill, sat=.72, brush=0, deep=1.0, edge=.35, crisp=.7):
    """무기와 같은 결(12-23 다시): 무광 렌더 + 채도 낮춤 + 거친 결을 살려 또렷하게 + 옅은 왼쪽 위 윤곽"""
    im = cv2.resize(im, (fill, fill), interpolation=cv2.INTER_AREA).astype(np.float32) / 255
    a = im[..., 3]; c = im[..., :3]
    if brush: c = kuwahara(c, brush)
    if deep != 1: c = np.clip(c, 0, 1) ** deep  # 마석: 색을 깊게(어두운 면은 더 어둡게)
    hsv = cv2.cvtColor(c, cv2.COLOR_BGR2HSV); hsv[..., 1] = np.clip(hsv[..., 1] * sat, 0, 1)
    v = hsv[..., 2]; m = np.median(v[a > .9]); hsv[..., 2] = np.clip((v - m) * 1.25 + m * 1.12, 0, 1)
    if m < .34: hsv[..., 2] = hsv[..., 2] ** (1 - (.34 - m) * 1.1)  # 어두운 장비(5·6단계 등)가 58px 칸에서 묻히지 않게 그것만 살짝 올림
    c = cv2.cvtColor(hsv, cv2.COLOR_HSV2BGR)
    er = cv2.erode(a, np.ones((5, 5))); rim = np.clip(a - er, 0, 1); sh = np.roll(np.roll(a, 4, 0), 4, 1)
    c = c + np.clip(rim * (a - sh), 0, 1)[..., None] * edge
    c = cv2.addWeighted(c, 1 + crisp, cv2.GaussianBlur(c, (0, 0), 1.6), -crisp, 0)
    oa = cv2.dilate(a, np.ones((9, 9))); line = np.clip(oa - a, 0, 1)
    rgb = c * a[..., None] + np.array([.04, .03, .03]) * line[..., None]
    return np.clip(rgb, 0, 1).astype(np.float32), np.clip(np.maximum(a, line), 0, 1).astype(np.float32)

def icon2(png, fill=452, **o):
    rgb, a = g1b(cv2.imread(png, -1), fill, **o)
    return g.compose(rgb, a, 1, fill, neutral=True)

def icon(png, fill=472):
    im = cv2.imread(png, -1)
    rgb, a = g1a(im, fill)
    return g.compose(rgb, a, 1, fill, neutral=True)

if __name__ == "__main__":  # python3 armor_icons.py <렌더 폴더> <출력 폴더> → <부위>_<h|l>_<단계>.png · ring_<단계>.png (256)
    import sys, glob
    for f in sorted(glob.glob(os.path.join(sys.argv[1], "*.png"))):
        s.to_png(icon2(f), os.path.join(sys.argv[2], os.path.basename(f).split("~")[0] + ".png"))
