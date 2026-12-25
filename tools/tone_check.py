# 그림 한 장에서 네모 자리마다 평균 색과 밝기를 잼 — 시안과 게임 화면을 같은 자리끼리 맞대 볼 때(12-25, 4층부터 모든 층)
#   python3 tools/tone_check.py <그림> x0,y0,x1,y1[:이름] …      좌표는 0~1 비율
#   읽는 법: 두 그림에서 벽 · 바닥 앞 · 먼 벽 · 천장을 재서 어긋난 만큼 Config 조명(안개 · 밝기)과 돌빛(Floor4Kit.MAT)을 고침. 평균이 ±15 안이면 맞은 것
import sys
import numpy as np
from PIL import Image
im = Image.open(sys.argv[1]).convert("RGB"); W, H = im.size
for a in sys.argv[2:]:
    b, _, n = a.partition(":"); x0, y0, x1, y1 = [float(v) for v in b.split(",")]
    p = np.asarray(im.crop((int(x0 * W), int(y0 * H), int(x1 * W), int(y1 * H)))).reshape(-1, 3).astype(float); q = np.percentile(p.mean(1), [10, 90])
    print(f"{n:12s} 평균 {tuple(int(v) for v in p.mean(0))}  어두운 {int(q[0])} 밝은 {int(q[1])}")
