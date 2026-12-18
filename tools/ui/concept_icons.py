# 방어구·반지·소모품·재료 아이콘 (12-18 밤 — 사용자 「나머지 아이콘은 알아서」)
#   게임 안 3D 모델이 없는 것들: 트리포 이미지(무기와 같은 「동일 스타일 파생」 + 그림체 정답 C 시안)로 한 장에 여러 개를 그린 뒤
#   밝은 회색 바탕을 떼어 내고 → 무기 아이콘과 같은 G1 마감(덧칠·외곽선) + 무채색 바탕 + 틀 A
#   python3 tools/ui/concept_icons.py <시트.png> <열> <줄> <출력 폴더> <이름1,이름2,...>
#   또 실루엣(빈 칸용): --sil → 흰 실루엣 PNG(투명 바탕)
import os, sys, importlib.util
import numpy as np, cv2
HERE = os.path.dirname(os.path.abspath(__file__))
def load(n):
    sp = importlib.util.spec_from_file_location(n, os.path.join(HERE, n + ".py")); m = importlib.util.module_from_spec(sp); sp.loader.exec_module(m); return m
g = load("gear_icon_mock"); s = g.s


def matte(img, holes=0):
    """밝은 회색 바탕(가장자리와 이어진 쪽)만 떼어 냄 → 0~1 알파"""
    h, w = img.shape[:2]
    border = np.concatenate([img[:8].reshape(-1, 3), img[-8:].reshape(-1, 3), img[:, :8].reshape(-1, 3), img[:, -8:].reshape(-1, 3)])
    bg = np.median(border, 0)
    d = np.abs(img.astype(np.float32) - bg).max(-1)
    near = (d < 14).astype(np.uint8)
    n, lab = cv2.connectedComponents(near, connectivity=4)
    edge = set(np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))) - {0}
    bgm = np.isin(lab, list(edge))
    if holes:  # 갇힌 바탕(투구 끈 안쪽 등)도 뗌 — 유리병엔 쓰지 않음
        tight = ((d < 6) & ~bgm).astype(np.uint8)  # 바탕과 아주 같은 색만(흰 투구 면은 남김)
        n2, lab2, st2, _ = cv2.connectedComponentsWithStats(tight, connectivity=4)
        bgm |= np.isin(lab2, [i for i in range(1, n2) if st2[i, 4] >= holes])
    a = (~bgm).astype(np.float32)
    a = cv2.morphologyEx(a, cv2.MORPH_OPEN, np.ones((3, 3)))
    # 가장자리 부드럽게: 바탕과의 거리로 반투명
    soft = np.clip((d - 6) / 18, 0, 1)
    edge_band = cv2.dilate(a, np.ones((3, 3))) - cv2.erode(a, np.ones((3, 3)))
    a = np.where(edge_band > 0, soft, a)
    return np.clip(a, 0, 1), bg


def pieces(img, a, cols, rows):
    """칸(열×줄) 안에서 가장 큰 덩어리 묶음의 경계 상자"""
    h, w = a.shape
    out = []
    m = cv2.morphologyEx((a > .5).astype(np.uint8), cv2.MORPH_OPEN, np.ones((7, 7)))  # 칸 나눔 선 같은 가는 줄은 떼고
    n, lab, st, _ = cv2.connectedComponentsWithStats(m, 8)
    for r in range(rows):
        for c in range(cols):
            x0, x1, y0, y1 = w * c // cols, w * (c + 1) // cols, h * r // rows, h * (r + 1) // rows
            ids = [i for i in range(1, n) if st[i, 4] > 150 and x0 <= st[i, 0] + st[i, 2] / 2 < x1 and y0 <= st[i, 1] + st[i, 3] / 2 < y1]
            if not ids:
                out.append(None); continue
            bx0 = min(st[i, 0] for i in ids); by0 = min(st[i, 1] for i in ids)
            bx1 = max(st[i, 0] + st[i, 2] for i in ids); by1 = max(st[i, 1] + st[i, 3] for i in ids)
            keep = np.isin(lab, ids)
            out.append((bx0, by0, bx1, by1, keep))
    return out


def square(img, a, box, keep, pad=0.06):
    x0, y0, x1, y1 = box
    side = int(max(x1 - x0, y1 - y0) * (1 + pad * 2))
    cx, cy = (x0 + x1) // 2, (y0 + y1) // 2
    aa = a * cv2.dilate(keep.astype(np.float32), np.ones((5, 5)))
    P = side
    imp = cv2.copyMakeBorder(img, P, P, P, P, cv2.BORDER_REPLICATE)
    ap = cv2.copyMakeBorder(aa, P, P, P, P, cv2.BORDER_CONSTANT, value=0)
    sl = (slice(P + cy - side // 2, P + cy - side // 2 + side), slice(P + cx - side // 2, P + cx - side // 2 + side))
    return imp[sl], ap[sl]


def g1a(c, a, fill):
    """gear_icon_mock.g1 과 같은 마감, 알파를 따로 받음"""
    c = cv2.resize(c, (fill, fill), interpolation=cv2.INTER_AREA).astype(np.float32) / 255
    a = cv2.resize(a, (fill, fill), interpolation=cv2.INTER_AREA)
    hsv = cv2.cvtColor(c, cv2.COLOR_BGR2HSV); hsv[..., 1] = np.clip(hsv[..., 1] * 1.15, 0, 1); hsv[..., 2] = np.clip((hsv[..., 2] - .04) * 1.12, 0, 1)
    c = cv2.cvtColor(hsv, cv2.COLOR_HSV2BGR)
    ab = (a > .5).astype(np.float32)
    er = cv2.erode(ab, np.ones((7, 7)))
    rim = np.clip(ab - er, 0, 1)
    sh = np.roll(np.roll(ab, 4, 0), 4, 1)
    c = c + np.clip(rim * (ab - sh + .3), 0, 1)[..., None] * .35
    c = cv2.bilateralFilter(c, 7, .12, 5)
    c = cv2.addWeighted(c, 1.5, cv2.GaussianBlur(c, (0, 0), 2), -.5, 0)
    out_a = cv2.dilate(a, np.ones((9, 9)))
    line = np.clip(out_a - a, 0, 1)
    rgb = c * a[..., None] + np.array([.04, .03, .03]) * line[..., None]
    return np.clip(rgb, 0, 1), np.clip(np.maximum(a, line), 0, 1)


def icon(c, a, fill=440):
    rgb, al = g1a(c, a, fill)
    return g.compose(rgb, al, 1, fill, neutral=True)


def silhouette(a, size=256, fill=0.86):
    """빈 칸 실루엣: 흰색 + 알파(게임에서 ImageColor3·투명도로 옅게)"""
    f = int(size * fill)
    aa = cv2.resize(a, (f, f), interpolation=cv2.INTER_AREA)
    out = np.zeros((size, size, 4), np.uint8)
    o = (size - f) // 2
    out[o:o + f, o:o + f, :3] = 255
    out[o:o + f, o:o + f, 3] = (aa * 255).astype(np.uint8)
    return out


if __name__ == "__main__":
    args = [x for x in sys.argv[1:] if not x.startswith("--")]
    sheet, cols, rows, od, names = args[0], int(args[1]), int(args[2]), args[3], args[4].split(",")
    sil = "--sil" in sys.argv
    os.makedirs(od, exist_ok=True)
    img = cv2.imread(sheet)
    hz = [int(x.split("=")[1]) for x in sys.argv if x.startswith("--holes=")]
    a, _ = matte(img, hz[0] if hz else 0)
    ps = pieces(img, a, cols, rows)
    n = 0
    for nm, p in zip(names, ps):
        if p is None or nm in ("", "_"):
            continue
        c, aa = square(img, a, p[:4], p[4])
        s.to_png(icon(c, aa), os.path.join(od, nm + ".png"))
        if sil:
            cv2.imwrite(os.path.join(od, "sil_" + nm + ".png"), silhouette(aa))
        n += 1
    print("ok", n)
