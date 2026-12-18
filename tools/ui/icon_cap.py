# 스킬 아이콘 촬영 영상 나누기 (12-18 밤)
#   게임 속 _G.IC.shoot 가 스킬마다 흰 화면을 2~3 프레임 띄우고 쏨 → 그 흰 프레임으로 스킬별 구간을 자름
#   python3 icon_cap.py sheet <영상> <출력.jpg> [칸 간격 초]   — 구간마다 한 줄씩 미리보기(초는 흰 화면 기준)
#   python3 icon_cap.py grab <영상> <구간번호(0부터)> <초> <출력.png>  — 그 순간 원본 프레임
import sys
import numpy as np, cv2


def read_all(v, scale=4):
    cap = cv2.VideoCapture(v); fps = cap.get(5) or 30
    small, i = [], 0
    while True:
        ok, f = cap.read()
        if not ok:
            break
        small.append(cv2.resize(f, (f.shape[1] // scale, f.shape[0] // scale), interpolation=cv2.INTER_AREA))
        i += 1
    return fps, small


def flashes(small):
    starts, prev = [], False
    for i, f in enumerate(small):
        w = f.min(axis=2).mean() > 228  # 하얀 화면만(노란 폭발 빛은 제외)
        if w and not prev:
            starts.append(i)
        prev = w
    # 흰 화면 끝난 프레임
    out = []
    for s in starts:
        e = s
        while e < len(small) and small[e].min(axis=2).mean() > 228:
            e += 1
        out.append(e)
    return out


def frame_at(v, idx):
    cap = cv2.VideoCapture(v); cap.set(cv2.CAP_PROP_POS_FRAMES, idx); ok, f = cap.read(); return f


if __name__ == "__main__":
    cmd, v = sys.argv[1], sys.argv[2]
    fps, small = read_all(v)
    seg = flashes(small)
    if cmd == "sheet":
        out = sys.argv[3]; st = float(sys.argv[4]) if len(sys.argv) > 4 else 0.12
        rows = []
        for k, s in enumerate(seg):
            e = seg[k + 1] - 4 if k + 1 < len(seg) else len(small)
            cells = []
            t = 0.0
            while s + int(t * fps) < e and len(cells) < 22:
                c = cv2.resize(small[s + int(t * fps)], (160, 75))
                cv2.putText(c, "%d %.2f" % (k, t), (3, 12), cv2.FONT_HERSHEY_SIMPLEX, 0.38, (255, 255, 255), 1)
                cells.append(c); t += st
            while len(cells) < 22:
                cells.append(np.zeros((75, 160, 3), np.uint8))
            rows.append(np.hstack(cells[:11])); rows.append(np.hstack(cells[11:]))
        cv2.imwrite(out, np.vstack(rows))
        print("segments", len(seg), "fps", fps)
    else:
        k, t, out = int(sys.argv[3]), float(sys.argv[4]), sys.argv[5]
        cv2.imwrite(out, frame_at(v, seg[k] + int(round(t * fps))))
