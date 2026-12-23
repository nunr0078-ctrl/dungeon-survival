# 소재 · 마석 · 소모품 아이콘 = 트리포 이미지 생성 시트(assets/ui/item_src) → 하나씩 따기 → 방어구와 같은 마감(armor_icons.icon2) (12-23)
#   python3 tools/ui/item_cut.py <출력 폴더>   (프롬프트·그림 번호: docs/ICON_PLAN.md 4절)
import os, sys, importlib.util
import numpy as np, cv2
HERE = os.path.dirname(os.path.abspath(__file__)); SRC = os.path.join(HERE, "../../assets/ui/item_src2")  # item_src = 12-23 첫 트리포판(회화풍, 안 씀) / item_src2 = 소모품 「나」에 맞춘 판(확정 방향)
sp = importlib.util.spec_from_file_location("ai", os.path.join(HERE, "armor_icons.py")); ai = importlib.util.module_from_spec(sp); sp.loader.exec_module(ai)
METAL = "Steel Laitinum Idium Moonstone Mithril Adamantium Mystium".split(); HIDE = "BladeWolfHide WyvernHide SaberHide TrollHide GigaWolfHide OgreHide DrakeHide".split()
TK = "enhance_up_ticket enhance_guard_ticket ess_enh_up_ticket ess_enh_guard_ticket essence_remove_ticket job_reset_ticket race_ticket".split()
SHEETS = {
    # 이용권·상자 2차(12-23 「별로, 싹 다 다시」 → 물건 하나 · 윤곽 하나 · 색 하나): 물건 A_ · 나무 패 B_ · 두루마리 C_ / 상자 R_ 붉은 궤 · G_ 주머니 · N_ 보자기
    "u_tkthing": ["A_" + n for n in TK], "u_tktag": ["B_" + n for n in TK], "u_tkscroll": ["C_" + n for n in TK],
    # 정수 세 장만 다시(12-23 사용자 「정수는 둥근 구 모양이잖아」): D_ 연한 칠 구슬 · E_ 보랏빛 돌 구슬
    "u_tkess_a": "_a1 _a2 D_essence_remove_ticket _a4 _a5 E_ess_enh_guard_ticket E_essence_remove_ticket _a8".split(),
    "u_tkess_c": "F_ess_enh_up_ticket _c2 _c3 _c4 H_ess_enh_up_ticket _c6 _c7".split(), # 상승권에서 화살표를 뺀 것(「정수 상승권이라고 해서 굳이 저렇게 하지 말고」)
    "u_tkess_b": "D_ess_enh_up_ticket D_ess_enh_guard_ticket _b3 _b4 E_ess_enh_up_ticket _b6 _b7".split(),
    "u_tkbox": "R_closed G_closed N_closed _1 R_open _2 _3 _4 _5 G_open N_open _6".split(),
    "stones_a": ["A_stone_%d" % g for g in range(9, 0, -1)], "stones_b": ["stone_%d" % g for g in (9, 8, 7, 6, 5, 3, 4, 2, 1)],
    "w_metals_a": ["mat_" + n for n in METAL], "w_hides": ["mat_" + n for n in HIDE],
    "u_one": "CrystalShard GobQuartz ManaIce _x1 DesertRose EarthShard SealedMalice".split(), "u_two": "CooledLavaHeart _x2 _x3 _x4 GoldenSand AbyssShard".split(), "u_four": "Mercurial EternalDew DawnDew OriginalSin".split(),  # 보물 13
    "w_woods": ["mat_" + n for n in "Ash Redwood TrollBone Bortal MithrilRod WorldTree RiftStone".split()],
}
LIFT = {"A_essence_remove_ticket": (1.35, .8), "A_enhance_up_ticket": (1.12, .92), "A_job_reset_ticket": (1.1, .92), "stone_9": (.72, 1.1), "stone_8": (.76, 1.1), "stone_7": (.80, 1.1), "stone_6": (.84, 1.1), "stone_5": (.95, 1), "stone_2": (1.12, .85), "stone_1": (1.08, .85),
        "A_stone_9": (.80, 1.1), "A_stone_8": (1.15, .85), "A_stone_7": (.86, 1.1), "A_stone_6": (1.05, .9), "A_stone_5": (.9, 1.05), "A_stone_4": (.92, 1.05),
        "mat_Laitinum": (.76, 1.05), "mat_Mithril": (.80, 1.1), "mat_MithrilRod": (.82, 1), "mat_TrollBone": (.78, 1.05), "mat_WyvernHide": (.80, 1.05), "mat_Adamantium": (1.12, .92), "mat_TrollHide": (1.1, .95), "mat_Idium": (.95, 1), "mat_SaberHide": (.88, 1),
        "CrystalShard": (.80, 1.05), "ManaIce": (.66, 1.05), "DesertRose": (.72, 1.05), "EarthShard": (.80, 1.05), "EternalDew": (.70, 1.05), "Mercurial": (.86, 1), "GobQuartz": (.88, 1), "OriginalSin": (.92, 1), "DawnDew": (.84, 1), "GoldenSand": (.92, 1), "SealedMalice": (1.05, .95), "AbyssShard": (.95, 1)}
# (색상, 채도 더하기, 채도 배율) — 단계 색이 서로 갈리게(라이티늄 = 찬 은색, 미스릴 = 옅은 보라, 오우거 = 바랜 보라)
TINT = {"mat_Laitinum": (105, 4, .25), "mat_Mithril": (128, 26, .5), "mat_MithrilRod": (128, 30, .5), "mat_OgreHide": (138, 42, .5), "mat_Adamantium": (134, 14, 1), "mat_Idium": (66, 14, .8), "mat_GigaWolfHide": (107, 62, .8), "mat_BladeWolfHide": (105, 4, .3)}
_R = (22, 20, 96); RIM = {"stone_4": _R, "stone_3": _R, "stone_2": _R, "stone_1": _R}
TILT = {"mat_MithrilRod": -8, "mat_TrollBone": -16, "mat_Ash": -14, "mat_Redwood": -14, "mat_Bortal": -14}  # 길쭉한 것은 대각선으로 눕혀 칸을 채움
# 보물 고유색(12-23 사용자 「너무 무색이다, 특색이 있어야지」): [(고를 부분, 색상 0~179, 채도 0~1, 밝기 배율)] — 질감(밝기)은 그대로 두고 색만 입힘. COLOR 환경변수 = 세기
#   부분: all 전체 · grey 무채색(채도 낮은 곳) · col 원래 색이 있는 곳 · (h0, h1) 그 색상만 · bright 밝은 곳
HUE = {
    "CrystalShard": [("all", 135, .50, 1.10)], "GobQuartz": [((42, 110), 68, .58, 1.05), ((15, 41), 31, .66, 1.0)], "ManaIce": [("all", 101, .50, 1.18)],
    "Mercurial": [((0, 40), 12, .46, .98), ("grey", 108, .20, 1.18)], "DesertRose": [("all", 7, .46, 1.12)], "EarthShard": [("all", 14, .62, 1.05)],
    "SealedMalice": [("all", 176, .44, 1.0)], "CooledLavaHeart": [("grey", 10, .16, 1.0), ((0, 12), 6, .92, 1.5), ((165, 179), 6, .92, 1.5)], "OriginalSin": [((0, 11), 178, .74, 1.08), ((165, 179), 178, .74, 1.08)],
    "EternalDew": [((80, 130), 97, .56, 1.2), ("warm", 14, .22, .95)], "DawnDew": [((8, 24), 16, .84, 1.2)], "GoldenSand": [((19, 34), 21, .80, 1.35), ((0, 18), 9, .52, 1.0)], "AbyssShard": [("all", 134, .62, 1.0)],
}
def paint(o, rules):
    P = float(os.environ.get("COLOR", "0.6")); h = cv2.cvtColor(o[..., :3].astype(np.float32) / 255, cv2.COLOR_BGR2HSV); H, S0, V0 = h[..., 0] / 2, h[..., 1].copy(), h[..., 2].copy(); N, S, V = h[..., 0].copy(), S0.copy(), V0.copy()
    for part, hue, sat, val in rules:
        w = np.ones_like(H) if part == "all" else np.clip((.16 - S0) / .06, 0, 1) if part == "grey" else np.clip((.10 - S0 + ((H < 60) | (H > 150)) * .2) / .06, 0, 1) * (~((H >= 80) & (H <= 130) & (S0 > .06))) if part == "warm" else ((H >= part[0]) & (H <= part[1])).astype(np.float32) * np.clip((S0 - .07) / .08, 0, 1)
        w = cv2.GaussianBlur(w.astype(np.float32), (0, 0), 2.2); m = np.median(S0[(w > .5) & (o[..., 3] > 200)]) if ((w > .5) & (o[..., 3] > 200)).any() else .2
        tgt = np.clip(sat * P * (.55 + .45 * np.clip(S0 / max(m, .03), 0, 1.8)), 0, .95) * (1 - .35 * np.clip((V0 - .55) / .4, 0, 1))  # 밝은 면은 색을 조금 덜(플라스틱처럼 안 보이게)
        N = np.where(w > .5, hue * 2 + (h[..., 0] - np.median(h[..., 0][(w > .5)]) if (w > .5).any() and part != "all" else 0) * .45 + np.clip(.42 - V0, -.3, .3) * (34 if 20 < hue < 160 else -16), N); S = S * (1 - w) + tgt * w; V = V * (1 - w) + np.clip(V0 * val, 0, 1) * w
    h[..., 0], h[..., 1], h[..., 2] = N % 360, S, V; o[..., :3] = (np.clip(cv2.cvtColor(h.astype(np.float32), cv2.COLOR_HSV2BGR), 0, 1) * 255).astype(np.uint8); return o
def tilt(o, deg):
    P = 200; o = cv2.copyMakeBorder(o, P, P, P, P, cv2.BORDER_CONSTANT); n = o.shape[0]; f = o.astype(np.float32); f[..., :3] *= f[..., 3:] / 255
    f = cv2.warpAffine(f, cv2.getRotationMatrix2D((n / 2, n / 2), deg, 1), (n, n), flags=cv2.INTER_LINEAR); f[..., :3] /= np.maximum(f[..., 3:] / 255, 1e-3); f = np.clip(f, 0, 255)
    ys, xs = np.where(f[..., 3] > 20); c = f[ys.min():ys.max() + 1, xs.min():xs.max() + 1]; k = 512 / max(c.shape[:2]); c = cv2.resize(c, None, fx=k, fy=k, interpolation=cv2.INTER_LINEAR)
    r = np.zeros((540, 540, 4), np.uint8); y, x = (540 - c.shape[0]) // 2, (540 - c.shape[1]) // 2; r[y:y + c.shape[0], x:x + c.shape[1]] = np.clip(c, 0, 255); return r
def cut(name):
    im = cv2.imread(os.path.join(SRC, name + ".webp"))[..., :3].astype(np.float32); H, W = im.shape[:2]
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32); X = np.stack([np.ones_like(xx), xx / W, yy / H, (xx / W) ** 2, (yy / H) ** 2, xx * yy / W / H], -1)
    ok = np.abs(im - np.median(im[:12].reshape(-1, 3), 0)).max(-1) < 14
    bg = np.stack([X @ np.linalg.lstsq(X[ok][::37], im[..., k][ok][::37], rcond=None)[0] for k in range(3)], -1)
    d = np.abs(im - bg).max(-1); d = cv2.GaussianBlur(d, (0, 0), .7)
    m = (d > (7 if "metals" in name else 13)).astype(np.uint8); m = cv2.morphologyEx(m, cv2.MORPH_CLOSE, np.ones((5, 5), np.uint8))
    if "hides" in name: m = cv2.medianBlur(m * 255, 9) // 255  # 털끝 톱니 다듬기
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
        nm = SHEETS[name][len(out)]; sheet_u = name[:2] == "u_"; lim = 42 if "Wolf" in nm else 26 if nm in ("mat_MithrilRod", "mat_Redwood", "mat_Bortal", "mat_Ash", "mat_SaberHide", "mat_DrakeHide", "mat_WorldTree", "EarthShard", "GobQuartz", "GoldenSand", "DawnDew", "SealedMalice", "DesertRose") else 14 if nm == "EternalDew" else 0
        if lim: a[(d < lim) & (cv2.distanceTransform(a, cv2.DIST_L2, 5) < (24 if "Wolf" in nm else 16 if sheet_u else 12))] = 0; a = cv2.medianBlur(a, 5)  # 털·고리 사이로 비친 바탕(흰 점) 빼기
        if nm in ("OriginalSin", "AbyssShard", "CooledLavaHeart", "GoldenSand"):  # 가시·사슬 사이로 비친 바탕 뚫기
            hole = ((d < 24) & (a > 0)).astype(np.uint8); nl, lb, sts, _ = cv2.connectedComponentsWithStats(hole, connectivity=4)
            for q in range(1, nl):
                if sts[q, 4] >= (12 if nm in ("OriginalSin", "AbyssShard", "CooledLavaHeart") else 60): a[lb == q] = 0
            a = cv2.erode(a, np.ones((3, 3), np.uint8)) if nm in ("OriginalSin", "AbyssShard") else a
            nl, lb, sts, _ = cv2.connectedComponentsWithStats((a > 0).astype(np.uint8)); a[np.isin(lb, [q for q in range(1, nl) if sts[q, 4] < 40])] = 0
        if name in ("u_tkthing", "u_tkbox"):  # 고리·창살·눈구멍으로 비친 바탕 뚫기
            hole = ((d < 9) & (a > 0)).astype(np.uint8); nl, lb, sts, _ = cv2.connectedComponentsWithStats(hole, connectivity=4)
            for q in range(1, nl):
                if sts[q, 4] >= 45: a[cv2.dilate((lb == q).astype(np.uint8), np.ones((5, 5), np.uint8)) > 0] = 0
        ys, xs = np.where(a); P = 6
        y0, y1, x0, x1 = max(ys.min() - P, 0), min(ys.max() + P, H), max(xs.min() - P, 0), min(xs.max() + P, W)
        c = im[y0:y1, x0:x1]; a = a[y0:y1, x0:x1]; e = 7 if "hides" in name else 5; core = cv2.erode(a, np.ones((e, e), np.uint8))
        _, lab = cv2.distanceTransformWithLabels((core == 0).astype(np.uint8), cv2.DIST_L2, 5, labelType=cv2.DIST_LABEL_PIXEL)  # 가장자리에 밴 밝은 회색 바탕 → 바로 안쪽 색으로
        c = np.clip(c, 0, 255).astype(np.uint8); pal = np.zeros((lab.max() + 1, 3), np.uint8); pal[lab[core > 0]] = c[core > 0]; c = np.where(core[..., None] > 0, c, pal[lab])
        n = max(c.shape[:2]); k = 512 / n; c = cv2.resize(c, None, fx=k, fy=k, interpolation=cv2.INTER_CUBIC); a = cv2.resize(cv2.GaussianBlur(cv2.erode(a, np.ones((3, 3), np.uint8)), (0, 0), .8), (c.shape[1], c.shape[0]), interpolation=cv2.INTER_CUBIC)
        o = np.zeros((540, 540, 4), np.uint8); oy, ox = (540 - c.shape[0]) // 2, (540 - c.shape[1]) // 2; o[oy:oy + c.shape[0], ox:ox + c.shape[1]] = np.dstack([c, a]); out.append((o, n))
    return out
if __name__ == "__main__":
    out = sys.argv[1]; os.makedirs(os.path.join(out, "cut"), exist_ok=True)
    only = sys.argv[2:]  # 시트 이름을 주면 그것만
    for sh, names in SHEETS.items():
        if only and sh not in only: continue
        cc = cut(sh); print(sh, len(cc), [n for _, n in cc]); assert len(cc) == len(names); mx = max(n for _, n in cc)
        for (o, n), k in zip(cc, names):
            if k[0] == "_": continue
            if sh[:2] == "u_":  # 보물: 밝은 반사를 눌러 완전 무광(12-23 사용자 「너무 빤짝빤짝」)
                h = cv2.cvtColor(o[..., :3].astype(np.float32) / 255, cv2.COLOR_BGR2HSV); v = h[..., 2]; k0 = np.median(v[o[..., 3] > 200]) * 1.15; h[..., 2] = np.where(v > k0, k0 + (v - k0) * .5, v); h[..., 1] *= .85
                o[..., :3] = (np.clip(cv2.cvtColor(h, cv2.COLOR_HSV2BGR), 0, 1) * 255).astype(np.uint8)
            V = LIFT.get(k)
            if V:  # (밝기 배율, 감마) — 낮은 등급 마석은 물약 빨강까지 누르고, 어두운 것은 검은 칸에 안 묻히게 올림
                h = cv2.cvtColor(o[..., :3].astype(np.float32) / 255, cv2.COLOR_BGR2HSV); h[..., 2] = np.clip(h[..., 2] ** V[1] * V[0], 0, 1); o[..., :3] = (np.clip(cv2.cvtColor(h, cv2.COLOR_HSV2BGR), 0, 1) * 255).astype(np.uint8)
            if k in TINT:
                q = o[..., :3].copy(); h = cv2.cvtColor(q, cv2.COLOR_BGR2HSV).astype(np.int32); T = TINT[k]; w = (~((h[..., 0] < 20) & (h[..., 1] > 70)))[..., None] if "Hide" in k else 1  # 가죽끈은 그대로
                h[..., 0] = T[0]; h[..., 1] = np.clip(h[..., 1] * T[2] + T[1], 0, 200); q2 = cv2.cvtColor(h.astype(np.uint8), cv2.COLOR_HSV2BGR); o[..., :3] = np.where(w, q2, q)
            if k in HUE and sh[:2] == "u_": o = paint(o, HUE[k])
            if k in RIM:
                a = o[..., 3].astype(np.float32) / 255; rim = np.clip(a - cv2.GaussianBlur(cv2.erode(a, np.ones((15, 15))), (0, 0), 6), 0, 1)[..., None] * a[..., None]
                o[..., :3] = np.clip(o[..., :3] + rim * np.array(RIM[k], np.float32), 0, 255).astype(np.uint8)
            if k in TILT: o = tilt(o, TILT[k])
            p = os.path.join(out, "cut", k + ".png"); cv2.imwrite(p, o)
            f = 452
            if "stone_" in k: f = int(352 + 110 * (n / mx - .35) / .65)      # 마석: 등급이 높을수록 큼
            ai.s.to_png(ai.icon2(p, f, **(dict(sat=.92) if "stones" in sh else dict(sat=1.1, edge=.12, crisp=.7) if "metals" in sh else dict(sat=1.0, edge=0, crisp=.5) if sh[:2] == "u_" else dict(sat=.9, edge=0, crisp=.6))), os.path.join(out, k + ".png"))
