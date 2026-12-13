# 검수 방 녹화 → 동작마다 영상 파일 하나(검은 화면 0.4초 = 경계)
#   python3 tools/animlab/split.py 녹화.mp4 출력폴더 "이름1" "이름2" …
import os, re, subprocess, sys

src, out, names = sys.argv[1], sys.argv[2], sys.argv[3:]
os.makedirs(out, exist_ok=True)
r = subprocess.run(["ffmpeg", "-hide_banner", "-i", src, "-vf", "blackdetect=d=0.2:pix_th=0.06", "-an", "-f", "null", "-"],
                   capture_output=True, text=True)
blacks = [(float(a), float(b)) for a, b in re.findall(r"black_start:([\d.]+) black_end:([\d.]+)", r.stderr)]
segs = [(blacks[i][1], blacks[i + 1][0]) for i in range(len(blacks) - 1)]
if len(segs) != len(names):
    print("경계 수가 안 맞음:", len(segs), "구간 /", len(names), "이름", blacks)
for (a, b), n in zip(segs, names):
    dst = os.path.join(out, n + ".mp4")
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-ss", "%.3f" % a, "-to", "%.3f" % b, "-i", src,
                    "-c:v", "libx264", "-preset", "veryfast", "-crf", "22", "-an", dst], check=True)
    print("%-28s %.1f-%.1f" % (n, a, b))
