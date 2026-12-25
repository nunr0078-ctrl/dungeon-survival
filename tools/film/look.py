# 녹화·잘라 낸 것 훑어보기. 녹화는 $FILM_SRC(기본 /tmp/film/src)/이름.mp4, 잘라 낸 것은 /mnt/user-data/outputs/film/{세로,가로}
#   python3 look.py segs 이름 [구간마다 장수] [칸너비]      까만 화면으로 나눈 구간(초)과 그림 → /tmp/film/이름_s.jpg (노란 칸 = 세로로 잘리는 자리)
#   python3 look.py win 이름 시작 끝(0=끝까지) 장수 가로칸 [자를너비 자를높이 칸너비 가운데y]   고르게 뽑은 그림 → /tmp/film/이름_w.jpg
#   python3 look.py done 이름앞글자…   잘라 낸 클립마다 처음·가운데·끝 석 장 → /tmp/film/fin_*.jpg + 까만 장면이 섞인 클립 찾기(꼭 할 것: 12-25 에 다섯 개나 나왔다)
#   python3 look.py reel 나올.mp4 이름앞글자…   클립마다 0.9초씩 이름을 적어 이은 훑어보기 영상(폰에서 보기)
import sys, os, re, json, glob, subprocess, unicodedata, numpy as np, cv2
from concurrent.futures import ThreadPoolExecutor
from PIL import Image, ImageDraw, ImageFont
SRC = os.environ.get('FILM_SRC', '/tmp/film/src'); T = '/tmp/film'; OUT = '/mnt/user-data/outputs/film'; FONT = '/usr/share/fonts/opentype/noto/NotoSerifCJK-Bold.ttc'
stamp = lambda f, t: cv2.putText(f, f'{t:.1f}', (4, 15), 0, 0.5, (255, 255, 255), 1, 16)
def segs(n, K=4, W=400):
    v = cv2.VideoCapture(f'{SRC}/{n}.mp4'); fps = v.get(5); m = []; F = []
    while True:
        ok, f = v.read()
        if not ok: break
        m.append(int(cv2.resize(f, (54, 54), interpolation=cv2.INTER_AREA).max())); F.append(cv2.resize(f, (W, W), interpolation=cv2.INTER_AREA))
    seg = []; s = None
    for i, x in enumerate(m):
        if x > 14 and s is None: s = i
        if (x <= 14 or i == len(m) - 1) and s is not None:
            if i - s > 12: seg.append((s, i))
            s = None
    print(n, len(m), round(fps, 2), [(round(a / fps, 2), round(b / fps, 2)) for a, b in seg]); rows = []; a0 = int(W * 0.21875)
    for a, b in seg:
        r = []
        for j in range(K):
            k = int(a + (b - a) * (0.03 + 0.94 * j / max(1, K - 1))); f = F[min(b - 1, k)].copy(); cv2.rectangle(f, (a0, 0), (W - a0, W - 1), (0, 255, 255), 1); stamp(f, k / fps); r.append(f)
        rows.append(np.hstack(r))
    if rows: cv2.imwrite(f'{T}/{n}_s.jpg', np.vstack(rows), [1, 86])
def win(n, a, b, c, g, cw=1240, ch=860, w=480, cy=1080):
    v = cv2.VideoCapture(f'{SRC}/{n}.mp4'); D = v.get(7) / v.get(5); b = min(b, D - 0.07) if b > 0 else D - 0.07; I = []
    for i in range(c):
        t = a + (b - a) * i / max(1, c - 1); v.set(0, t * 1000); ok, f = v.read()
        if ok: y0 = max(0, cy - ch // 2); f = cv2.resize(f[y0:y0 + ch, 1080 - cw // 2:1080 + cw // 2], (w, int(w * ch / cw)), interpolation=cv2.INTER_AREA); stamp(f, t); I.append(f)
    while len(I) % g: I.append(np.zeros_like(I[0]))
    cv2.imwrite(f'{T}/{n}_w.jpg', np.vstack([np.hstack(I[i:i + g]) for i in range(0, len(I), g)]), [1, 86]); print(f'{D:.2f}s')
def names(kind, pre): return [x for x in sorted(unicodedata.normalize('NFC', os.path.basename(p)[:-4]) for p in glob.glob(f'{OUT}/{kind}/*.mp4')) if not pre or x.startswith(tuple(pre))]
def dur(p): return float(subprocess.run(['ffprobe', '-v', 'error', '-show_entries', 'format=duration', '-of', 'csv=p=0', p], capture_output=True, text=True).stdout)
def done(pre):
    for kind, W, H, per, cols in (('세로', 90, 160, 28, 7), ('가로', 192, 108, 24, 4)):
        def one(x):
            p = f'{OUT}/{kind}/{x}.mp4'; d = dur(p); I = []
            for k in (0.02, 0.5, 0.96):
                r = subprocess.run(['ffmpeg', '-v', 'error', '-ss', f'{d*k:.2f}', '-i', p, '-frames:v', '1', '-s', f'{W}x{H}', '-f', 'rawvideo', '-pix_fmt', 'rgb24', '-'], capture_output=True).stdout
                I.append(np.frombuffer(r, np.uint8).reshape(H, W, 3) if len(r) == W * H * 3 else np.zeros((H, W, 3), np.uint8))
            c = np.zeros((H + 16, W * 3 + 6, 3), np.uint8); c[16:, :W * 3] = np.hstack(I); q = Image.fromarray(c); ImageDraw.Draw(q).text((2, 0), f'{x} {d:.1f}s', font=ImageFont.truetype(FONT, 11), fill=(255, 230, 120))
            r = subprocess.run(['ffmpeg', '-hide_banner', '-i', p, '-vf', 'scale=108:-2,blackdetect=d=0.03:pix_th=0.06:pic_th=0.995', '-an', '-f', 'null', '-'], capture_output=True, text=True).stderr if kind == '세로' else ''
            b = re.findall(r'black_start:([\d.]+) black_end:([\d.]+)', r)
            if b: print('까만 장면', x, b, flush=True)
            return np.array(q)[:, :, ::-1]
        with ThreadPoolExecutor(2) as ex: C = list(ex.map(one, names(kind, pre)))
        for s in range(0, len(C), per):
            g = C[s:s + per]
            while len(g) % cols: g.append(np.zeros_like(g[0]))
            cv2.imwrite(f'{T}/fin_{kind}_{s//per}.jpg', np.vstack([np.hstack(g[i:i + cols]) for i in range(0, len(g), cols)]), [1, 85])
        print(kind, len(C), flush=True)
def reel(out, pre):
    R = f'{T}/reel'; os.makedirs(R, exist_ok=True); L = names('세로', pre)
    def one(a):
        i, x = a; p = f'{OUT}/세로/{x}.mp4'; d = dur(p); open(f'{R}/{i:02d}.txt', 'w').write(x.replace('_', ' '))
        subprocess.run(['ffmpeg', '-y', '-v', 'error', '-ss', f'{max(0, min(d - 0.95, d * 0.5)):.2f}', '-t', '0.9', '-i', p, '-vf', f'scale=720:1280,drawtext=fontfile={FONT}:textfile={R}/{i:02d}.txt:fontsize=30:fontcolor=white:borderw=3:bordercolor=black:x=(w-tw)/2:y=h-90', '-an', '-r', '30', '-c:v', 'libx264', '-preset', 'veryfast', '-crf', '25', '-pix_fmt', 'yuv420p', f'{R}/{i:02d}.mp4'])
    with ThreadPoolExecutor(2) as ex: list(ex.map(one, enumerate(L)))
    open(f'{R}/list.txt', 'w').write(''.join(f"file '{R}/{i:02d}.mp4'\n" for i in range(len(L))))
    subprocess.run(['ffmpeg', '-y', '-v', 'error', '-f', 'concat', '-safe', '0', '-i', f'{R}/list.txt', '-c', 'copy', '-movflags', '+faststart', out]); print(len(L), round(os.path.getsize(out) / 1e6, 1), 'MB')
c, a = sys.argv[1], sys.argv[2:]
if c == 'segs': segs(a[0], *map(int, a[1:]))
elif c == 'win': win(a[0], float(a[1]), float(a[2]), int(a[3]), int(a[4]), *map(int, a[5:]))
elif c == 'done': done(a)
elif c == 'reel': reel(a[0], a[1:])
