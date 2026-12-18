# 갑옷·반지 짝수 단계(2·4·6) 텍스처 = 같은 모양(t1·t2·t3) 텍스처 색만 바꾸기 (12-18)
#   t1 → 단계2 라이티늄(흰 금속 / 옅은 와이번 가죽)
#   t2 → 단계4 월광석(옥빛 → 푸른빛)
#   t3 → 단계6 미스티움(보라 → 호박빛 청동)
# 사용: python3 tier_recolor.py <원본 폴더> <출력 폴더>  (폴더에 있는 것만)
import sys, os, cv2, numpy as np

def hue_mask(h, s, center, width, smin=30):
    d = np.abs(((h.astype(np.int16) - center + 90) % 180) - 90)
    return (d <= width) & (s >= smin), d

def recolor(img, shape, kind):
    hsv = cv2.cvtColor(img, cv2.COLOR_BGR2HSV)
    h, s, v = [c.astype(np.float32) for c in cv2.split(hsv)]
    hi = hsv[..., 0]
    if shape == 1:
        if kind == "h" or kind == "r":  # 회색 강철 → 흰 라이티늄 (갈색 끈은 그대로)
            m = s < 60
            v2 = 255 - (255 - v) * 0.62
            s2 = s * 0.35
            h2 = np.full_like(h, 110.0)  # 아주 옅은 푸른 기
            v = np.where(m, v2, v); s = np.where(m, s2 + 6, s); h = np.where(m, h2, h)
        else:  # 갈색 가죽 → 옅은 와이번 가죽(크림빛), 회색 쇠장식은 밝게
            mb, _ = hue_mask(hi, hsv[..., 1], 12, 14, 35)
            v = np.where(mb, np.minimum(255, v * 1.55 + 18), v)
            s = np.where(mb, s * 0.5, s)
            h = np.where(mb, 17.0, h)
            mg = hsv[..., 1] < 35
            v = np.where(mg, 255 - (255 - v) * 0.5, v)
    elif shape == 2:  # 옥빛 → 월광석 푸른빛
        m, _ = hue_mask(hi, hsv[..., 1], 66, 36, 18)
        h = np.where(m, np.clip(h + (113 - 72), 100, 122), h)
        s = np.where(m, np.minimum(255, s * 1.4 + 10), s)
        v = np.where(m, np.minimum(255, v * 1.08), v)
    else:  # 보라 → 미스티움 호박빛
        m, _ = hue_mask(hi, hsv[..., 1], 132, 28, 18)
        h = np.where(m, 18.0, h)
        s = np.where(m, np.clip(s * 1.25 + 40, 0, 235), s)
        v = np.where(m, np.minimum(255, v * 1.28 + 10), v)
    out = cv2.merge([np.clip(h, 0, 179).astype(np.uint8), np.clip(s, 0, 255).astype(np.uint8), np.clip(v, 0, 255).astype(np.uint8)])
    return cv2.cvtColor(out, cv2.COLOR_HSV2BGR)

src, dst = sys.argv[1], sys.argv[2]
os.makedirs(dst, exist_ok=True)
names = [f"{s}_{v}_t{t}" for s in ("helm", "armor", "gloves", "legs", "boots") for v in ("h", "l") for t in (1, 2, 3)] + [f"ring_t{t}" for t in (1, 2, 3)]
names = [n for n in names if os.path.exists(os.path.join(src, n + ".png"))]  # 12-19: 일부만 있어도(네모로 다시 구운 장갑·각반·장화) 됨
for n in names:
    img = cv2.imread(os.path.join(src, n + ".png"))
    parts = n.split("_")
    t = int(parts[-1][1]); kind = parts[1] if len(parts) == 3 else "r"
    tier = t * 2
    base = n.rsplit("_t", 1)[0]
    cv2.imwrite(os.path.join(dst, f"{base}_tier{tier}.png"), recolor(img, t, kind))
print("ok", len(names))
