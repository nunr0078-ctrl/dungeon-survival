# 7~9단계 하얀 석실에서 쓸 문·계단 그림(12-25): 구워 둔 푸른 돌 그림을 하얀 돌빛으로 다시 칠함 → Floor2Props.SKIN 의 「F4P.모형」
#   python3 tools/skin_f4.py <floor4_paint 출력 폴더> <출력 폴더>
import sys, os
import cv2, numpy as np
SRC, OUT = sys.argv[1:3]; os.makedirs(OUT, exist_ok=True); F = np.float32
for n in ("DoorFrame", "KeyCourage", "KeyWisdom", "KeyEndurance", "KeyFate", "DoorLeafL", "DoorLeafR", "BackDoor", "StairFlight"):
    im = cv2.imread(f"{SRC}/tex/T_{n}.jpg"); lb = cv2.cvtColor(im.astype(F) / 255, cv2.COLOR_BGR2LAB); L, a, b = lb[:, :, 0], lb[:, :, 1], lb[:, :, 2]; m = float(np.median(L[L > 10])); rust = np.clip((a * .5 + b - 10) / 14, 0, 1)  # 녹슨 쇠는 그대로
    k = (64 if not n.startswith("DoorLeaf") else 57); L2 = np.clip(k + (L - m) * 1.45, 6, 94); out = np.dstack([L2 * (1 - rust) + L * 1.15 * rust, a * .35 * (1 - rust) + a * rust, (b * .3 + 5.5) * (1 - rust) + b * rust]); out = np.clip(cv2.cvtColor(out.astype(F), cv2.COLOR_LAB2BGR), 0, 1); cv2.imwrite(f"{OUT}/f4p_{n}.png", (out * 255 + .5).astype(np.uint8)); print(n, "%.0f → %.0f" % (m, float(np.median(L2))))
