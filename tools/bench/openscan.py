# 왼쪽 · 앞 · 밑 끝(칸의 첫 줄)에서 잘린 면이 빠진 모형 찾기: 옆으로 쏜 빛의 부호 합(닫혀 있으면 0)
import numpy as np, os, json
seen={}
for D in ('/tmp/f5/fin','/tmp/f5/fin4','/tmp/f5/fin5','/tmp/f5/fin6','/tmp/f5/ceil','/tmp/f5/new'):
    if not os.path.isdir(D+'/mesh'): continue
    for x in sorted(os.listdir(D+'/mesh')):
        if x.endswith('__Body.npz'): seen[x[:-10]]=D
out=[]
for n,D in seen.items():
    d=np.load(f'{D}/mesh/{n}__Body.npz'); co,f=d['co'],d['f'].reshape(-1,3); v=co[f]; c=np.cross(v[:,1]-v[:,0],v[:,2]-v[:,0])/2; ar=np.linalg.norm(c,axis=1); nx=c[:,0]/(ar+1e-9); m=v.mean(1)
    x0,x1=co[:,0].min(),co[:,0].max(); w=x1-x0
    R=(nx>.9)&(m[:,0]>x1-1.0); L=(nx<-.9)&(m[:,0]<x0+1.0)
    if ar[R].sum()>25 and ar[L].sum()<ar[R].sum()*.35: out.append((ar[R].sum()-ar[L].sum(),n,ar[L].sum(),ar[R].sum(),w,os.path.basename(D)))
for q in sorted(out,reverse=True): print('%-16s 왼 %.0f 오 %.0f 폭 %.1f %s'%(q[1],q[2],q[3],q[4],q[5]))
print(len(seen),'가지 가운데',len(out))
