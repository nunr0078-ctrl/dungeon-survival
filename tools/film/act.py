# 화면이 얼마나 바뀌는지 0.1초마다 막대로(기술이 나간 때 찾기): python3 act.py 영상이름…
import subprocess,sys,numpy as np,json
def act(n):
    p=subprocess.run(['ffmpeg','-v','error','-i',f'/mnt/user-data/uploads/DungeonAssets/vids/{n}.mp4','-vf','crop=1500:1300:210:420,scale=150:130,format=rgb24','-f','rawvideo','-'],capture_output=True).stdout
    a=np.frombuffer(p,np.uint8).reshape(-1,130,150,3).astype(np.int16)
    d=np.abs(np.diff(a,axis=0)).max(3)
    return (d>14).mean((1,2))*100, a   # 바뀐 화면 비율 %
if __name__=='__main__':
    for n in sys.argv[1:]:
        m,_=act(n); t=np.arange(len(m))/30
        # 0.1초 단위 막대
        k=len(m)//3; b=m[:k*3].reshape(k,3).max(1)
        s=''.join(' .:-=+*#%@'[min(9,int(np.log2(1+v*4)*1.2))] for v in b)
        print(n,round(len(m)/30,1)); 
        for i in range(0,len(s),50): print(f'{i/10:5.1f} |{s[i:i+50]}|')
