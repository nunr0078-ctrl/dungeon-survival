# join.py list.json : 여러 조각을 이어 한 편으로(세로·가로). {"name":..,"seg":[[src,ss,to],..],"audio":bool,"kinds":[..]}
import subprocess,sys,os,json
SRC='/mnt/user-data/uploads/DungeonAssets/vids/'; OUT='/mnt/user-data/outputs/film/'
def go(x,kind):
    name=x['name']; seg=x['seg']; au=x.get('audio',False); d=sum(b-a for _,a,b in seg)
    o=f'{OUT}{kind}/{name}.mp4'
    if os.path.exists(o) and not x.get('force'): return
    crop='crop=1080:1920:420:0' if kind=='세로' else 'crop=1920:1080:0:420'
    inp=[]; f=[]
    for i,(s,a,b) in enumerate(seg):
        inp+=['-ss',f'{a:.3f}','-t',f'{b-a:.3f}','-i',SRC+s+'.mp4']
        f.append(f'[{i}:v]{crop},fps=30,setpts=PTS-STARTPTS,setsar=1[v{i}]')
        if au: f.append(f'[{i}:a]aresample=48000,asetpts=PTS-STARTPTS,afade=t=in:d=0.03,afade=t=out:st={b-a-0.06:.3f}:d=0.06[a{i}]')
    f.append(''.join(f'[v{i}]'+(f'[a{i}]' if au else '') for i in range(len(seg)))+f'concat=n={len(seg)}:v=1:a={1 if au else 0}[v]'+('[a]' if au else ''))
    br=min(x.get('br',7.0),22.0*8/d)
    m=['-map','[v]']+(['-map','[a]','-c:a','aac','-b:a','160k'] if au else ['-an'])
    r=subprocess.run(['ffmpeg','-y','-v','error',*inp,'-filter_complex',';'.join(f),*m,'-c:v','libx264','-preset','veryfast','-b:v',f'{br}M','-maxrate',f'{br*1.35}M','-bufsize',f'{br*2}M','-profile:v','high','-pix_fmt','yuv420p','-movflags','+faststart',o],capture_output=True,text=True)
    print(name,kind,f'{d:.1f}s',round(os.path.getsize(o)/1e6,1) if os.path.exists(o) else 'X',r.stderr[:300],flush=True)
if __name__=='__main__':
    L=json.load(open(sys.argv[1]))
    for k in ('세로','가로'):
        for x in L:
            if k in x.get('kinds',['세로','가로']): go(x,k)
