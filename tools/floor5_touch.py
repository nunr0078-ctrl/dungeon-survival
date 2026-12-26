# 구운 그림 손질(5층): ① 벼랑 끝 다섯 가지의 윗면에 그 협곡의 바닥 그림을 땅에서 본 그대로(같은 크기로) 옮겨 그림 — 땅과 이어져 보이게 ② 너무 밝거나 파란 것을 시안 색으로 누름
#   python3 tools/floor5_touch.py <굽기 폴더> <바닥 그림 폴더 둘(뒤의 것이 먼저)> <출력 폴더>   → 출력 폴더의 T_*.png 를 tools/pics_fbx.py 로 묶어 올리고 번호를 floor5_kit.luau REPAINT 에
import sys, os
import cv2, numpy as np
FIN, T0, T1, OUT = sys.argv[1:5]; F = np.float32; os.makedirs(OUT, exist_ok=True)
TOP = { # 이름: 바닥 그림, 한 장 크기(스터드, floor5_mats.luau), 지형 색(client/Floor5Fx GROUND)
    "HellBrinkA": ("hell", 32, (186, 180, 178)), "HellBrinkB": ("hell", 32, (186, 180, 178)), "WailBrink": ("wail", 36, (196, 202, 208)), "FrostBrink": ("frost", 40, (210, 218, 226)), "ShardBrink": ("shard", 34, (190, 190, 194)),
    "TrayRimA": ("tray", 44, (214, 190, 184)), "TrayRimB": ("tray", 44, (214, 190, 184))}  # 쟁반 바위 둘레의 윗면도 쟁반 그림으로
TINT = {"SoulStele": (.56, .56, .60), "DiscRingH": (.70, .62, .58), "DiscRingW": (.62, .60, .58), "DiscRingS": (.50, .52, .49), "CrackGround": (.62, .58, .54)}  # 테두리는 돌 포장(Floor5Scene PAVE)과 윗면 밝기가 같게
HAS = lambda n: os.path.exists(f"{FIN}/tex/T_{n}.jpg")
for n, (tile, st, col) in [q for q in TOP.items() if HAS(q[0])]:
    a = cv2.imread(f"{FIN}/tex/T_{n}.jpg").astype(F); H, W = a.shape[:2]; p = f"{T1}/f5_{tile}.png"; t = cv2.imread(p if os.path.exists(p) else f"{T0}/f5_{tile}.png").astype(F); th = t.shape[0]
    d = np.load(f"{FIN}/mesh/{n}__Body.npz"); co, f, uv = d["co"], d["f"].reshape(-1, 3), d["uv"].reshape(-1, 3, 2); v = co[f]; nn = np.cross(v[:, 1] - v[:, 0], v[:, 2] - v[:, 0]); nn /= np.linalg.norm(nn, axis=1, keepdims=True) + 1e-9
    X, Y, M = np.zeros((H, W), F), np.zeros((H, W), F), np.zeros((H, W), np.uint8)
    for k in np.nonzero((nn[:, 2] > .55) & (v[:, :, 2].min(1) > co[:, 2].max() - 3.0))[0]:
        q = np.stack([uv[k, :, 0] * W, (1 - uv[k, :, 1]) * H], 1); lo, hi = np.floor(q.min(0) - 3).astype(int), np.ceil(q.max(0) + 3).astype(int); lo = np.maximum(lo, 0); hi = np.minimum(hi, (W - 1, H - 1))
        if (hi <= lo).any(): continue
        xs, ys = np.meshgrid(np.arange(lo[0], hi[0] + 1) + .5, np.arange(lo[1], hi[1] + 1) + .5); e1, e2 = q[1] - q[0], q[2] - q[0]; det = e1[0] * e2[1] - e1[1] * e2[0]
        if abs(det) < 1e-6: continue
        dx, dy = xs - q[0, 0], ys - q[0, 1]; b = (dx * e2[1] - dy * e2[0]) / det; c = (dy * e1[0] - dx * e1[1]) / det; pad = 2.2 * max(np.linalg.norm(e1), np.linalg.norm(e2)) / abs(det); ins = (b >= -pad) & (c >= -pad) & (b + c <= 1 + pad); core = (b >= 0) & (c >= 0) & (b + c <= 1)
        s = (slice(lo[1], hi[1] + 1), slice(lo[0], hi[0] + 1)); put = ins & ((M[s] < 2) | core); put &= ~((M[s] == 2) & ~core); w = v[k, 0] + b[..., None] * (v[k, 1] - v[k, 0]) + c[..., None] * (v[k, 2] - v[k, 0]); X[s][put] = w[..., 0][put]; Y[s][put] = w[..., 1][put]; M[s][put] = np.where(core, 2, 1)[put]
    g = cv2.remap(t, (X / st % 1 * th).astype(F), (Y / st % 1 * th).astype(F), cv2.INTER_AREA if False else cv2.INTER_LINEAR, borderMode=cv2.BORDER_WRAP) * (np.array(col[::-1], F) / 255)
    base = cv2.GaussianBlur(a, (0, 0), 14); det_ = np.clip((a.mean(2) + 6) / (base.mean(2) + 6), .78, 1.35)[..., None]; m = cv2.GaussianBlur((M > 0).astype(F), (0, 0), .8)[..., None]; out = a * (1 - m) + g * det_ * m
    print(n, "윗면 %.0f%%" % ((M == 2).mean() * 100), "전", a[M == 2].mean(0).round(), "뒤", out[M == 2].mean(0).round()); cv2.imwrite(f"{OUT}/T_{n}.png", np.clip(out, 0, 255).astype(np.uint8))
# 망령의 협곡 바위: 게임 화면에서 재니 시안보다 푸른 기가 배쯤 셌음(12-26) → 채도만 덜어냄
CALM = {"WailCliff": .42, "WailCliffB": .42, "WailWallA": .42, "WailWallB": .42, "WailWallC": .42, "WailCornerA": .60, "WailCornerB": .60, "WailBrink": .66, "WailSpan": .42, "LeanRock": .60, "RockFall": .50, "MistHole": .60, "SwordCairn": .66}
for n, k in [q for q in CALM.items() if HAS(q[0])]:
    p = f"{OUT}/T_{n}.png" if n in TOP else f"{FIN}/tex/T_{n}.jpg"; l = cv2.cvtColor(cv2.imread(p).astype(F) / 255, cv2.COLOR_BGR2LAB); m0 = l.reshape(-1, 3).mean(0); l[..., 1:] *= k; l[..., 1] += .6 * (l[..., 0] > 4); print(n, "a b", m0[1:].round(1), "→", l.reshape(-1, 3).mean(0)[1:].round(1)); cv2.imwrite(f"{OUT}/T_{n}.png", (np.clip(cv2.cvtColor(l, cv2.COLOR_LAB2BGR), 0, 1) * 255 + .5).astype(np.uint8))
for n, c in [q for q in TINT.items() if HAS(q[0])]:
    a = cv2.imread(f"{FIN}/tex/T_{n}.jpg").astype(F); o = a * np.array(c[::-1], F); print(n, a.mean((0, 1)).round(), "→", o.mean((0, 1)).round()); cv2.imwrite(f"{OUT}/T_{n}.png", np.clip(o, 0, 255).astype(np.uint8))
