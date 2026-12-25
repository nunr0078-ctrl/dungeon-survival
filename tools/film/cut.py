# 정사각(2160×2160) 녹화에서 장면 잘라 세로·가로로: python3 cut.py 목록.json  (이미 있는 것은 건너뜀, "force": true 면 다시)
#   {"name": 파일 이름, "src": 녹화 이름($FILM_SRC/이름.mp4), "a": 시작초, "b": 끝초, "win": 창 너비(px, 있으면 가로본은 창이 꽉 차게 당겨 자름), "y": 창 가운데 높이(기본 1080), "speed": 빠르기, "vol": 소리 크기}
#   여러 조각 잇기는 "seg": [[src, a, b], …]
import subprocess, sys, os, json
SRC = os.environ.get('FILM_SRC', '/tmp/film/src') + '/'; OUT = '/mnt/user-data/outputs/film/'
def crop(kind, x):
    S = x.get('size', 2160)
    if kind == '세로': return f'crop={int(S*0.5625)//2*2}:{S}:{(S-int(S*0.5625)//2*2)//2}:0,scale=1080:1920:flags=lanczos'
    if x.get('win'):
        h = x.get('winh', 0); w = max(x['win'] * 1.05, h * 1.06 * 16 / 9); w = min(S, int(w) // 16 * 16); hh = w * 9 // 16
        y = min(max(0, int(x.get('y', S / 2) - hh / 2)), S - hh); return f'crop={w}:{hh}:{(S-w)//2}:{y},scale=1920:1080:flags=lanczos'
    hh = S * 9 // 16 // 2 * 2; y = int(min(max(0, x.get('yw', S / 2) - hh / 2), S - hh)); return f'crop={S}:{hh}:0:{y},scale=1920:1080:flags=lanczos'
def go(x, kind):
    seg = x.get('seg') or [[x['src'], x['a'], x['b']]]; o = f"{OUT}{kind}/{x['name']}.mp4"; os.makedirs(os.path.dirname(o), exist_ok=True)
    if os.path.exists(o) and not x.get('force'): return
    sp = x.get('speed', 1.0); d = sum(b - a for _, a, b in seg) / sp; inp = []; f = []
    for i, (s, a, b) in enumerate(seg):
        inp += ['-ss', f'{a:.3f}', '-t', f'{b-a:.3f}', '-i', SRC + s + '.mp4']; L = b - a
        f.append(f"[{i}:v]{crop(kind, x)},setpts=(PTS-STARTPTS)/{sp},fps=30,setsar=1[v{i}]")
        f.append(f"[{i}:a]aresample=48000,asetpts=PTS-STARTPTS,atempo={sp},volume={x.get('vol', 1.0)},apad,atrim=0:{L/sp:.3f},afade=t=in:d=0.04,afade=t=out:st={max(0, L/sp-0.12):.3f}:d=0.12[a{i}]")
    n = len(seg); f.append(''.join(f'[v{i}][a{i}]' for i in range(n)) + f'concat=n={n}:v=1:a=1[v][a]')
    br = min(x.get('br', 12.0), 22.0 * 8 / d)
    r = subprocess.run(['ffmpeg', '-y', '-v', 'error', *inp, '-filter_complex', ';'.join(f), '-map', '[v]', '-map', '[a]', '-c:a', 'aac', '-b:a', '160k', '-c:v', 'libx264', '-preset', 'veryfast', '-b:v', f'{br}M', '-maxrate', f'{br*1.4}M', '-bufsize', f'{br*2}M', '-profile:v', 'high', '-pix_fmt', 'yuv420p', '-movflags', '+faststart', o], capture_output=True, text=True)
    print(x['name'], kind, f'{d:.1f}s', round(os.path.getsize(o) / 1e6, 1) if os.path.exists(o) else 'X', r.stderr[:300], flush=True)
if __name__ == '__main__':
    for x in json.load(open(sys.argv[1])):
        for k in x.get('kinds', ['세로', '가로']): go(x, k)
