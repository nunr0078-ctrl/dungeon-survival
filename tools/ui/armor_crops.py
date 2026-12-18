# 방어구 컨셉 v2 → 하나씩 잘라 정사각 1024(트리포 멀티뷰 입력) — 12-18 밤
#   python3 tools/ui/armor_crops.py <concepts 폴더> <출력 폴더>
import sys, os, json, importlib.util, numpy as np, cv2
HERE = os.path.dirname(os.path.abspath(__file__))
sp = importlib.util.spec_from_file_location("ci", os.path.join(HERE, "concept_icons.py")); ci = importlib.util.module_from_spec(sp); sp.loader.exec_module(ci)
# 시트 → (고를 덩어리 번호 3개: 1~2·3~4·5~6단계). 짝(장갑·장화·각반)은 한 짝만, 붙어 있는 짝은 통째(블렌더에서 반으로)
PICK = {
    "w_helm_h": ("helm_h", [0, 1, 2]), "w_armor_h": ("armor_h", [0, 1, 2]), "w_gloves_h": ("gloves_h", [1, 3, 5]),
    "w_legs_h": ("legs_h", [0, 1, 2]), "w_boots_h": ("boots_h", [0, 1, 2]),
    "w_helm_l": ("helm_l", [0, 1, 2]), "w_armor_l": ("armor_l", [0, 1, 2]), "w_gloves_l": ("gloves_l", [5, 7, 9]),
    "w_legs_l": ("legs_l", [1, 3, 5]), "w_boots_l": ("boots_l", [1, 3, 7]), "w_ring2": ("ring", [0, 1, 2]),
}
src, od = sys.argv[1], sys.argv[2]
os.makedirs(od, exist_ok=True)
for k, (nm, picks) in PICK.items():
    img = cv2.imread(os.path.join(src, k + ".png"))
    a, bg = ci.matte(img, 200)
    m = cv2.morphologyEx((a > .5).astype(np.uint8), cv2.MORPH_OPEN, np.ones((7, 7)))
    m = cv2.dilate(m, np.ones((9, 9)))
    n, lab, st, _ = cv2.connectedComponentsWithStats(m, 8)
    ids = [i for i in range(1, n) if st[i, 4] > 3000]
    ids.sort(key=lambda i: (round((st[i, 1] + st[i, 3] / 2) / 250), st[i, 0]))
    for t, j in enumerate(picks):
        i = ids[j]; x, y, w, h = st[i, :4]
        keep = (lab == i)
        aa = a * keep
        side = int(max(w, h) * 1.16)
        cx, cy = x + w // 2, y + h // 2
        out = np.full((side, side, 3), bg, np.float32)
        x0, y0 = cx - side // 2, cy - side // 2
        sx0, sy0 = max(0, x0), max(0, y0); sx1, sy1 = min(img.shape[1], x0 + side), min(img.shape[0], y0 + side)
        crop = img[sy0:sy1, sx0:sx1].astype(np.float32); ca = aa[sy0:sy1, sx0:sx1, None]
        out[sy0 - y0:sy1 - y0, sx0 - x0:sx1 - x0] = crop * ca + np.array(bg, np.float32) * (1 - ca)
        out = cv2.resize(out, (1024, 1024), interpolation=cv2.INTER_AREA if side > 1024 else cv2.INTER_CUBIC)
        cv2.imwrite(os.path.join(od, f"{nm}_t{t + 1}.png"), np.clip(out, 0, 255).astype(np.uint8))
print("ok")
