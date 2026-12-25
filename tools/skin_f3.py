# 2층 트리포 모형을 3층에서 다시 쓸 때 갈아 끼우는 그림(12-25): 모형은 그대로, 구운 그림만 다시 칠함 → 올린 뒤 번호를 server/Floor2Props 의 SKIN 에 적음
#   python3 tools/skin_f3.py <원래 그림 폴더(SkullPost.png · StoneFace.png: 2층 fbx 에서 꺼낸 것)> <출력 폴더>
#   SkullPost  이끼 낀 풀빛 통나무 → 오크 군락지의 마른 갈색 통나무(뼈는 누르스름하게)
#   StoneFace  붉은 사막 바위 얼굴 → 조각 사원의 흰 돌(색기를 거의 빼고 밝게)
import sys, cv2, numpy as np
SRC, OUT = sys.argv[1:3]
a = cv2.imread(f"{SRC}/SkullPost.png"); h = cv2.cvtColor(a, cv2.COLOR_BGR2HSV).astype(np.float32); v = h[..., 2]
g = cv2.GaussianBlur(np.clip((h[..., 0] - 22) / 6, 0, 1) * np.clip((h[..., 1] - 6) / 14, 0, 1), (0, 0), 1.0); bone = np.clip((v - 92) / 40, 0, 1)
q = np.stack([13 + 5 * bone, np.clip((h[..., 1] + 46) * (1 - bone) + (26 + h[..., 1] * .5) * bone, 0, 255), np.clip(v * (1.42 - .27 * bone) + 4, 0, 250)], -1)
b = cv2.cvtColor(q.astype(np.uint8), cv2.COLOR_HSV2BGR).astype(np.float32); o = np.clip(a.astype(np.float32) * 1.15, 0, 250) * (1 - g[..., None]) + b * g[..., None]; cv2.imwrite(f"{OUT}/f3_skullpost.png", np.clip(o, 0, 255).astype(np.uint8))
l = cv2.cvtColor(cv2.imread(f"{SRC}/StoneFace.png"), cv2.COLOR_BGR2LAB).astype(np.float32); L = l[..., 0]; l[..., 0] = np.clip((L - np.median(L)) * 1.05 + 186, 0, 255)
l[..., 1] = 128 + (l[..., 1] - l[..., 1].mean()) * .12; l[..., 2] = 129 + (l[..., 2] - l[..., 2].mean()) * .15; cv2.imwrite(f"{OUT}/f3_stoneface.png", cv2.cvtColor(np.clip(l, 0, 255).astype(np.uint8), cv2.COLOR_LAB2BGR))
