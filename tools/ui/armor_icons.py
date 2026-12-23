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

def icon(png, fill=472):
    im = cv2.imread(png, -1)
    rgb, a = g1a(im, fill)
    return g.compose(rgb, a, 1, fill, neutral=True)
