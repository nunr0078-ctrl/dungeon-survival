# 소품 장(3 x 2칸)에서 물건마다 평균 색과 대비(Lab)를 재어 assets/<층>/시안색.json 으로: 구울 때 이 색에 맞춘다(paintbake 의 ref)
#   python3 tools/concept/refcolor.py <그림 폴더> <저장 json> <소품 장 이름,…(번호 차례)> [시작 번호] [덧붙일 json]
import sys, json, cv2, numpy as np, os
SRC, OUT, NAMES = sys.argv[1:4]; n = int(sys.argv[4]) if len(sys.argv) > 4 else 1; R = json.load(open(sys.argv[5])) if len(sys.argv) > 5 and os.path.exists(sys.argv[5]) else {}
for k in NAMES.split(","):
    a = cv2.imread(f"{SRC}/{k}.png"); h, w = a.shape[:2]; e = np.concatenate([a[3:12].reshape(-1, 3), a[-12:-3].reshape(-1, 3), a[:, 3:12].reshape(-1, 3), a[:, -12:-3].reshape(-1, 3)]); bg = np.median(e, 0); m = (np.abs(a.astype(np.float32) - bg).max(2) > 16).astype(np.uint8); m = cv2.morphologyEx(m, cv2.MORPH_CLOSE, np.ones((9, 9), np.uint8))
    c, l, st, cc = cv2.connectedComponentsWithStats(m); own = {}
    for q in range(1, c):
        if st[q, 4] > 200: j = min(2, int(cc[q][0] / (w / 3))) + (3 if cc[q][1] > h / 2 else 0); own.setdefault(j, []).append(q)
    lab = cv2.cvtColor(a.astype(np.float32) / 255, cv2.COLOR_BGR2LAB)
    for j in range(6):
        mm = cv2.erode(np.isin(l, own.get(j, [])).astype(np.uint8), np.ones((3, 3), np.uint8)) > 0; mm &= np.abs(a.astype(np.float32) - bg).max(2) > 9; v = lab[mm]; R[str(n)] = dict(m=[round(float(x), 2) for x in v.mean(0)], s=[round(float(x), 2) for x in v.std(0)]); n += 1
json.dump(R, open(OUT, "w")); print(len(R), {k: R[k]["m"] for k in list(R)[:4]})
