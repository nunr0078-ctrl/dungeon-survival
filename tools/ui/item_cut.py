# 소재 · 마석 · 소모품 아이콘 = 트리포 이미지 생성 시트(assets/ui/item_src) → 하나씩 따기 → 방어구와 같은 마감(armor_icons.icon2) (12-23)
#   python3 tools/ui/item_cut.py <출력 폴더>   (프롬프트·그림 번호: docs/ICON_PLAN.md 4절)
import os, sys, importlib.util
import numpy as np, cv2
HERE = os.path.dirname(os.path.abspath(__file__)); SRC = os.path.join(HERE, "../../assets/ui/item_src")
sp = importlib.util.spec_from_file_location("ai", os.path.join(HERE, "armor_icons.py")); ai = importlib.util.module_from_spec(sp); sp.loader.exec_module(ai)
SHEETS = {
    "stones_a": ["A_stone_%d" % g for g in range(9, 0, -1)], "stones_b": ["stone_%d" % g for g in range(9, 0, -1)],
    "metals": ["mat_" + n for n in "Steel Laitinum Idium Moonstone Mithril Adamantium Mystium".split()],
    "hides": ["mat_" + n for n in "BladeWolfHide WyvernHide SaberHide TrollHide GigaWolfHide OgreHide DrakeHide".split()],
    "woods": ["mat_" + n for n in "Ash Redwood TrollBone Bortal MithrilRod WorldTree".split()],
    "potions": ["hp_potion", "hp_potion2", "hp_potion3", "hp_potion4"], "elixirs": ["elixir_str", "elixir_agi", "elixir_end", "elixir_mind"],
    "scrolls": ["scroll_guard", "scroll_endure", "scroll_regen"], "torch_rift": ["torch", "mat_RiftStone"],
}
TILT = {"torch": -12, "scroll_guard": -12, "scroll_endure": -12, "scroll_regen": -12, "mat_RiftStone": 8}  # 길쭉한 것은 대각선으로 눕혀 칸을 채움
def tilt(o, deg):
    P = 200; o = cv2.copyMakeBorder(o, P, P, P, P, cv2.BORDER_CONSTANT); n = o.shape[0]; f = o.astype(np.float32); f[..., :3] *= f[..., 3:] / 255
    f = cv2.warpAffine(f, cv2.getRotationMatrix2D((n / 2, n / 2), deg, 1), (n, n), flags=cv2.INTER_CUBIC); f[..., :3] /= np.maximum(f[..., 3:] / 255, 1e-3); f = np.clip(f, 0, 255)
    ys, xs = np.where(f[..., 3] > 20); c = f[ys.min():ys.max() + 1, xs.min():xs.max() + 1]; k = 512 / max(c.shape[:2]); c = cv2.resize(c, None, fx=k, fy=k, interpolation=cv2.INTER_CUBIC)
    r = np.zeros((540, 540, 4), np.uint8); y, x = (540 - c.shape[0]) // 2, (540 - c.shape[1]) // 2; r[y:y + c.shape[0], x:x + c.shape[1]] = np.clip(c, 0, 255); return r
def tame(o):
    """방어구만큼 차분하게: 밝은 것은 누르고(흰 금속·흰 가죽), 불꽃처럼 옅은 주황은 진하게"""
    f = o[..., :3].astype(np.float32) / 255; h = cv2.cvtColor(f, cv2.COLOR_BGR2HSV); q = o[..., 3] > 200; m = np.median(h[..., 2][q])
    if m > .5: h[..., 2] *= 1 - (m - .5) * .55
    o[..., :3] = np.clip(cv2.cvtColor(h, cv2.COLOR_HSV2BGR) * 255, 0, 255).astype(np.uint8); return o
def cut(name):
    im = cv2.imread(os.path.join(SRC, name + ".webp"))[..., :3].astype(np.float32); H, W = im.shape[:2]
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32); X = np.stack([np.ones_like(xx), xx / W, yy / H, (xx / W) ** 2, (yy / H) ** 2, xx * yy / W / H], -1)
    ok = np.abs(im - np.median(im[:12].reshape(-1, 3), 0)).max(-1) < 14
    bg = np.stack([X @ np.linalg.lstsq(X[ok][::37], im[..., k][ok][::37], rcond=None)[0] for k in range(3)], -1)
    d = np.abs(im - bg).max(-1); d = cv2.GaussianBlur(d, (0, 0), .7)
    m = (d > 13).astype(np.uint8); m = cv2.morphologyEx(m, cv2.MORPH_CLOSE, np.ones((5, 5), np.uint8))
    if name == "hides": m = cv2.medianBlur(m * 255, 9) // 255  # 털끝 톱니 다듬기
    cs, _ = cv2.findContours(m, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE); cs = [c for c in cs if cv2.contourArea(c) > 250]
    big = sorted(cs, key=cv2.contourArea, reverse=True)[:len(SHEETS[name])]; box = [cv2.boundingRect(c) for c in big]
    groups = [[c] for c in big]
    for c in cs:  # 불꽃 조각처럼 떨어진 것은 가장 가까운 물건에
        if any(c is b for b in big): continue
        x, y, w, h = cv2.boundingRect(c); q = [max(bx - x - w, x - bx - bw, 0) + max(by - y - h, y - by - bh, 0) for bx, by, bw, bh in box]; i = int(np.argmin(q))
        if q[i] < 14: groups[i].append(c)
    rows = sorted(range(len(big)), key=lambda i: box[i][1] + box[i][3] / 2); R = [[rows[0]]]
    for i in rows[1:]:
        p = R[-1][-1]
        (R[-1] if abs(box[i][1] + box[i][3] / 2 - box[p][1] - box[p][3] / 2) < H * .17 else R.append([]) or R[-1]).append(i)
    order = [i for r in R for i in sorted(r, key=lambda i: box[i][0])]; out = []
    for i in order:
        a = np.zeros((H, W), np.uint8); cv2.drawContours(a, groups[i], -1, 255, -1)
        if name in ("hides", "woods"): a[(d < 20) & (cv2.distanceTransform(a, cv2.DIST_L2, 5) < 22)] = 0; a = cv2.medianBlur(a, 5)  # 털 사이로 비친 바탕(흰 점) 빼기
        ys, xs = np.where(a); P = 6
        y0, y1, x0, x1 = max(ys.min() - P, 0), min(ys.max() + P, H), max(xs.min() - P, 0), min(xs.max() + P, W)
        c = im[y0:y1, x0:x1]; a = a[y0:y1, x0:x1]; e = 7 if name == "hides" else 5; core = cv2.erode(a, np.ones((e, e), np.uint8))
        _, lab = cv2.distanceTransformWithLabels((core == 0).astype(np.uint8), cv2.DIST_L2, 5, labelType=cv2.DIST_LABEL_PIXEL)  # 가장자리에 밴 밝은 회색 바탕 → 바로 안쪽 색으로
        c = np.clip(c, 0, 255).astype(np.uint8); pal = np.zeros((lab.max() + 1, 3), np.uint8); pal[lab[core > 0]] = c[core > 0]; c = np.where(core[..., None] > 0, c, pal[lab])
        n = max(c.shape[:2]); k = 512 / n; c = cv2.resize(c, None, fx=k, fy=k, interpolation=cv2.INTER_CUBIC); a = cv2.resize(cv2.GaussianBlur(cv2.erode(a, np.ones((3, 3), np.uint8)), (0, 0), .8), (c.shape[1], c.shape[0]), interpolation=cv2.INTER_CUBIC)
        o = np.zeros((540, 540, 4), np.uint8); oy, ox = (540 - c.shape[0]) // 2, (540 - c.shape[1]) // 2; o[oy:oy + c.shape[0], ox:ox + c.shape[1]] = np.dstack([c, a]); out.append((o, n))
    return out
if __name__ == "__main__":
    out = sys.argv[1]; os.makedirs(os.path.join(out, "cut"), exist_ok=True)
    for sh, names in SHEETS.items():
        cc = cut(sh); print(sh, len(cc), [n for _, n in cc]); assert len(cc) == len(names); mx = max(n for _, n in cc)
        for (o, n), k in zip(cc, names):
            if k == "mat_Mithril": # 심(미스릴)과 같은 옅은 보라 은색으로 — 월광석의 하늘색과도 갈림
                h = cv2.cvtColor(o[..., :3], cv2.COLOR_BGR2HSV); h[..., 0] = 128; h[..., 1] = (h[..., 1] * .8).astype(np.uint8); o[..., :3] = cv2.cvtColor(h, cv2.COLOR_HSV2BGR)
            if "stone_" in k:  # 낮은 등급이 분홍빛 흰색으로 떠서 전부 붉은 계열로(원작: 마석은 붉은색, 등급이 높을수록 진함)
                g = int(k[-1]); t = (g - 1) / 8 * .9; f3 = o[..., :3].astype(np.float32) / 255; red = f3 ** 1.5 * np.array([.40, .38, .80], np.float32)
                o[..., :3] = (np.clip(f3 * (1 - t) + red * t, 0, 1) * 255).astype(np.uint8)
                if g <= 3:  # 짙은 등급은 가장자리가 검은 칸에 묻혀 옅은 붉은 윤곽
                    a = o[..., 3].astype(np.float32) / 255; rim = np.clip(a - cv2.GaussianBlur(cv2.erode(a, np.ones((13, 13))), (0, 0), 4), 0, 1)[..., None] * a[..., None]
                    o[..., :3] = np.clip(o[..., :3] + rim * np.array([14, 13, 52], np.float32), 0, 255).astype(np.uint8)
            elif k == "torch":  # 불꽃이 살구색으로 떠서 주황으로
                h = cv2.cvtColor(o[..., :3].astype(np.float32) / 255, cv2.COLOR_BGR2HSV); yy = np.linspace(0, 1, 540)[:, None]; w = np.clip((.30 - yy) / .06, 0, 1) * np.clip((h[..., 2] - .5) / .2, 0, 1); h[..., 1] = np.clip(h[..., 1] * (1 + .9 * w), 0, 1)
                o[..., :3] = (np.clip(cv2.cvtColor(h, cv2.COLOR_HSV2BGR), 0, 1) * 255).astype(np.uint8)
            if k in TILT: o = tilt(o, TILT[k])
            if "stone_" not in k: o = tame(o)
            p = os.path.join(out, "cut", k + ".png"); cv2.imwrite(p, o)
            f = 452
            if "stone_" in k: f = int(352 + 110 * (n / mx - .35) / .65)      # 마석: 등급이 높을수록 큼
            elif k.startswith("hp_potion"): f = (372, 398, 426, 452)[names.index(k)]
            ai.s.to_png(ai.icon2(p, f, sat=.92), os.path.join(out, k + ".png"))
