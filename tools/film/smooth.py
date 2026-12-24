# 보이는 구간과 멈춘 장(끊김)이 있는지: python3 smooth.py 영상이름…  (까만 화면으로 나눈 자리마다 한 구간)
import subprocess,sys,numpy as np
for n in sys.argv[1:]:
    p=subprocess.run(['ffmpeg','-v','error','-i',f'/mnt/user-data/uploads/DungeonAssets/vids/{n}.mp4','-vf','scale=96:96,format=gray','-f','rawvideo','-'],capture_output=True).stdout
    a=np.frombuffer(p,np.uint8).reshape(-1,96,96).astype(np.int16)
    m=a.mean((1,2)); d=np.abs(np.diff(a,axis=0)).mean((1,2))
    # 보이는 구간
    lo=m.min(); vis=(m>lo+0.6); segs=[]; s=None
    for i,v in enumerate(vis):
        if v and s is None: s=i
        if (not v or i==len(vis)-1) and s is not None:
            if i-s>12: segs.append((s,i))
            s=None
    out=[]
    for s,e in segs:
        dd=d[s:e-1]; still=(dd<0.02).mean(); run=0; best=0
        for x in dd:
            run=run+1 if x<0.02 else 0; best=max(best,run)
        out.append(f'{s/30:.1f}~{e/30:.1f}s 멈춘장 {still*100:.0f}% 최장 {best}')
    print(n,len(a),' | '.join(out))
