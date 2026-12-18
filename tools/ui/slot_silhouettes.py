# 장비창 빈 칸 실루엣(12-18 밤 사용자 시안 C 「옅은 실루엣 + 테두리」) — 흰색 그림 한 장(안쪽 옅게 + 테두리 진하게),
#   게임에서 ImageTransparency 로 전체를 옅게. python3 tools/ui/slot_silhouettes.py <armor_crops 폴더> <출력 폴더>
import os, sys, importlib.util, numpy as np, cv2
HERE = os.path.dirname(os.path.abspath(__file__))
sp = importlib.util.spec_from_file_location("ci", os.path.join(HERE, "concept_icons.py")); ci = importlib.util.module_from_spec(sp); sp.loader.exec_module(ci)
REPO = os.path.dirname(os.path.dirname(HERE))

def fill_holes(m):
    p = cv2.copyMakeBorder(m, 1, 1, 1, 1, cv2.BORDER_CONSTANT, value=0)
    h, w = p.shape
    ff = p.copy(); mask = np.zeros((h + 2, w + 2), np.uint8)
    cv2.floodFill(ff, mask, (0, 0), 255)
    return (p | cv2.bitwise_not(ff))[1:-1, 1:-1]

def from_crop(p):
    img = cv2.imread(p); a, _ = ci.matte(img, 200)
    return (a > .5).astype(np.uint8) * 255

def from_icon(p):
    im = cv2.imread(p, cv2.IMREAD_UNCHANGED).astype(np.float32); h = im.shape[0]; i0 = int(h * .12)
    inner = im[i0:h - i0, i0:h - i0]
    m = (inner[..., :3].max(-1) > 48).astype(np.uint8)
    n, lab, st, _ = cv2.connectedComponentsWithStats(m, 8)
    m = np.isin(lab, [i for i in range(1, n) if st[i, 4] > 200]).astype(np.uint8) * 255
    m = cv2.morphologyEx(m, cv2.MORPH_CLOSE, np.ones((5, 5), np.uint8))
    return fill_holes(m)

def render(m, size=256, fill=.84):
    ys, xs = np.nonzero(m); x0, x1, y0, y1 = xs.min(), xs.max(), ys.min(), ys.max()
    c = m[y0:y1 + 1, x0:x1 + 1]; s = max(c.shape)
    sq = np.zeros((s, s), np.uint8); sq[(s - c.shape[0]) // 2:(s - c.shape[0]) // 2 + c.shape[0], (s - c.shape[1]) // 2:(s - c.shape[1]) // 2 + c.shape[1]] = c
    f = int(size * fill); a = cv2.resize(sq, (f, f), interpolation=cv2.INTER_AREA).astype(np.float32) / 255
    k = max(2, size // 90)
    edge = np.clip(cv2.dilate(a, np.ones((k, k))) - cv2.erode(a, np.ones((k, k))), 0, 1)
    alpha = np.clip(a * .3 + edge, 0, 1)
    out = np.zeros((size, size, 4), np.uint8); o = (size - f) // 2
    out[o:o + f, o:o + f, :3] = 255; out[o:o + f, o:o + f, 3] = (alpha * 255).astype(np.uint8)
    return out

if __name__ == "__main__":
    src, od = sys.argv[1], sys.argv[2]; os.makedirs(od, exist_ok=True)
    S = {k: from_crop(os.path.join(src, v + ".png")) for k, v in
         {"helm": "helm_h_t1", "armor": "armor_h_t1", "gloves": "gloves_h_t1", "legs": "legs_h_t1", "boots": "boots_h_t1", "ring": "ring_t1"}.items()}
    S["weapon"] = from_icon(os.path.join(REPO, "assets/ui/gear/sword_1.png"))
    S["shield"] = from_icon(os.path.join(REPO, "assets/ui/gear/shield_1.png"))
    for k, m in S.items():
        cv2.imwrite(os.path.join(od, "slot_" + k + ".png"), render(m))
    print("ok", len(S))
