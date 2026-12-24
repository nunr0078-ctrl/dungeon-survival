# 스킬 영상에서 조용한 데를 잘라 낼 목록 만들기. M = _G.show 가 돌려준 때(초) → /tmp/film/skills.json → join.py
#   아래 숫자는 12-25 촬영분(보기). 새로 찍으면 바꿔 넣는다. 녹화가 시작되고 0.5초 뒤에 _G.show 가 돌기 시작함(OFF)
import json,sys,numpy as np
import os
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from act import act
M={'film_sW1':[.7,4.1,6.9,9.6,12.1,15.3],'film_sW2':[.7,3.6,6.1,9.6,13.3,17.3],'film_sR1':[.7,4.1,6.8,9.1,11.6,15.3,17.5],'film_sR2':[.7,3.2,6.9,10.8,13.8],
'film_sA1':[.7,4.6,7.3,11.4,14.2,16.7],'film_sA2':[.7,3.7,6.6,10.0,15.0,19.2],'film_sM1':[.7,4.6,7.5,10.6,13.2,16.2],'film_sM2':[.7,3.6,7.7,10.4,14.2,19.0],
'film_wM1':[.7,4.6,7.5,10.6,13.2,16.2],'film_wM2':[.7,3.6,7.7,10.4,14.3,19.0],'film_wA1':[.7,4.6,7.4,11.5,14.2,16.8],'film_wA2':[.7,3.7,6.6,9.9,15.0,19.2],
'film_wR1':[.7,4.1,6.8,9.1,11.6,15.2,17.5],'film_wR2':[.7,3.2,6.9,10.7,13.8],'film_wW1':[.7,4.1,6.9,9.6,12.1,15.3],'film_wW2':[.7,3.6,6.1,9.6,13.2,17.3]}
OFF=0.5; out={}
for n,mk in M.items():
    m,_=act(n); dur=len(m)/30; seg=[]
    for i in range(len(mk)-1):
        s=mk[i]+OFF-0.12; lim=min(dur-0.05,mk[i+1]+OFF-0.35-0.07)
        a=int((mk[i]+OFF+0.25)*30); b=int(lim*30)
        q=m[a:b]; thr=0.22 if n[5]=='w' else 0.35
        on=np.where(q>thr)[0]; e=(a+(on[-1] if len(on) else 10))/30
        # 마지막 움직임 뒤 조금 더. 0.7초 이상 조용하다가 다시 살짝 움직이는 건 뺌
        run=0; last=0
        for k,v in enumerate(q):
            if v>thr: last=k; run=0
            else:
                run+=1
                if run>24 and last>18: break
        e=min(lim,(a+last)/30+0.32); e=max(e,s+1.0); e=min(e,lim)
        seg.append([n,round(s,3),round(e,3)])
    out[n]=seg; print(n,round(dur,1),' '.join(f'{a:.1f}~{b:.1f}' for _,a,b in seg),'합',round(sum(b-a for _,a,b in seg),1))
J=[]
for tag,pre in (('던전2층','film_s'),('흰방','film_w')):
    for k,(c,job) in enumerate((('W','전사'),('R','도적'),('A','궁수'),('M','마법사'))):
        J.append({'name':f'스킬_{job}_{tag}','seg':out[f'{pre}{c}1']+out[f'{pre}{c}2'],'audio':True,'br':8.0})
json.dump(J,open('/tmp/film/skills.json','w'),ensure_ascii=False,indent=0)
