# 영혼 연기 그림(영혼수·정령, client/CompanionFx): 흐름을 실제로 푼 가는 연기(tools/soul_smoke.c) → 1024 한 장에 4×4 장면(흰색 + 투명)
#   python3 tools/soul_smoke.py <출력 폴더> [종류,…] [씨앗]      0 피어오르는 줄기 · 1 훅 퍼지는 덩이 · 2 옆으로 쓸리는 갈래 · 3 말리는 소용돌이 · 4 길게 흘러가는 띠(1024×256 한 장, 오른쪽이 새것)
#   쓴 씨앗(12-25): wisp 11 · 88(b) · puff 33 · sweep 22 · curl 3 · ribbon 4 · 6(b)
import os, subprocess, sys
import cv2
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__)); OUT = sys.argv[1]; KIND = [int(k) for k in (sys.argv[2] if len(sys.argv) > 2 else "0,1,2,3").split(",")]; SEED = int(sys.argv[3]) if len(sys.argv) > 3 else 3
NAME = ("soul_wisp", "soul_puff", "soul_sweep", "soul_curl", "soul_ribbon"); os.makedirs(OUT, exist_ok=True); exe = os.path.join(OUT, "_soul"); subprocess.check_call(["gcc", "-O3", "-march=native", "-ffast-math", "-fopenmp", "-w", "-o", exe, os.path.join(HERE, "soul_smoke.c"), "-lm"])
S, G, F = 256, 4, 24; PICK = {0: (2, 23), 1: (1, 21), 2: (2, 22), 3: (2, 23)}
sm = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
for k in KIND:
    if k == 4:
        rx = os.path.join(OUT, "_rib"); subprocess.check_call(["gcc", "-O3", "-march=native", "-ffast-math", "-fopenmp", "-w", "-DNX=640", "-DNY=160", "-o", rx, os.path.join(HERE, "soul_smoke.c"), "-lm"]); raw = os.path.join(OUT, "_k.raw"); subprocess.check_call([rx, "4", str(SEED), "14", "256", raw]); a = np.fromfile(raw, np.float32).reshape(512, 2048); os.remove(raw)
        d = (cv2.GaussianBlur(a, (0, 0), 1.6) * .55 + cv2.GaussianBlur(a, (0, 0), 7) * 1.1 + cv2.GaussianBlur(a, (0, 0), 26) * .9) / np.percentile(a[a > 0], 95); d = cv2.resize(d[:, 40:], (1024, 256), interpolation=cv2.INTER_AREA); y = np.abs(np.arange(256) - 127.5)[:, None] / 127.5; x = np.arange(1024)[None] / 1023
        al = (1 - np.exp(-d * 1.4)) * (1 - sm(.62, .98, y)) * (1 - sm(.62, 1, x)) * sm(0, .012, x); im = np.full((256, 1024, 4), 255, np.uint8); im[..., 3] = np.clip(al * 255, 0, 255); cv2.imwrite(os.path.join(OUT, "soul_ribbon.png"), im[:, ::-1]);  # 로블록스 Trail(Stretch)은 그림의 오른쪽이 새것 → 뒤집어 저장
        print("soul_ribbon", round(float(al.mean()), 3)); continue
    raw = os.path.join(OUT, "_k.raw"); subprocess.check_call([exe, str(k), str(SEED), "5", str(S), raw]); D = S * 2; a = np.fromfile(raw, np.float32).reshape(-1, D, D)[:F]; os.remove(raw)
    ref = np.percentile(a[a > 0], 97); out = np.zeros((G * S, G * S), np.uint8); f0, f1 = PICK[k]
    e = np.minimum(np.arange(S), S - 1 - np.arange(S)) / (S * .09); edge = sm(0, 1, np.minimum.outer(e, e) if False else np.minimum(e[None], e[:, None]))
    for j in range(G * G):
        t = j / (G * G - 1); i = f0 + (f1 - f0) * t; i0 = int(i); w = i - i0; im = a[i0] * (1 - w) + a[min(F - 1, i0 + 1)] * w
        s = 1.2 + 5 * t; soft = cv2.GaussianBlur(im, (0, 0), 1.0 + 1.6 * t); mid = cv2.GaussianBlur(im, (0, 0), 3 + s); wide = cv2.GaussianBlur(im, (0, 0), 12 + 10 * t)   # 또렷한 결 + 번진 몸 + 넓은 기운: 시간이 갈수록 풀림
        d = (soft * (.62 - .22 * t) + mid * 1.15 + wide * .9) / ref; d = cv2.resize(d, (S, S), interpolation=cv2.INTER_AREA)
        al = 1 - np.exp(-d * 1.5); al = al ** .92 * sm(0, .10, t + .03) * (1 - sm(.55, 1.0, t)) ** .9 * edge; y, x = j // G * S, j % G * S; out[y:y + S, x:x + S] = np.clip(al * 255, 0, 255)
    im = np.full((G * S, G * S, 4), 255, np.uint8); im[..., 3] = out; cv2.imwrite(os.path.join(OUT, NAME[k] + ".png"), im); print(NAME[k], out.max(), round(float(out.mean()), 1))
