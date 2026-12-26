# 뚫린 가장자리(한 면에만 속한 변)를 끝 가까이서 찾기: 앞(y 최소) · 왼 · 오른 · 위
import numpy as np, os, sys
Ds=sys.argv[1:] or ['/tmp/f5/fin','/tmp/f5/fin4','/tmp/f5/fin5','/tmp/f5/fin6','/tmp/f5/ceil','/tmp/f5/new']
seen={}
for D in Ds:
    if not os.path.isdir(D+'/mesh'): continue
    for x in sorted(os.listdir(D+'/mesh')):
        if x.endswith('__Body.npz'): seen[x[:-10]]=D
for n,D in seen.items():
    d=np.load(f'{D}/mesh/{n}__Body.npz'); co=d['co']; k=d['n'] if 'n' in d and d['n'].ndim==1 and d['n'].dtype.kind in 'iu' and d['n'].sum()==len(d['f']) else np.full(len(d['f'])//3,3); f=d['f']
    st=np.concatenate([[0],np.cumsum(k)[:-1]]); key=np.round(co*100).astype(np.int64); _,idx=np.unique(key,axis=0,return_inverse=True); idx=idx.ravel(); g=idx[f]
    E=[]
    for m in np.unique(k):
        q=g[st[k==m][:,None]+np.arange(m)]; E.append(np.concatenate([q[:,[i,(i+1)%m]] for i in range(m)]))
    E=np.concatenate(E); E=E[E[:,0]!=E[:,1]]; e=np.sort(E,axis=1); u,c=np.unique(e,axis=0,return_counts=True); o=u[c==1]
    if not len(o): continue
    rep=np.zeros((idx.max()+1,3)); rep[idx]=co; a,b=rep[o[:,0]],rep[o[:,1]]; L=np.linalg.norm(a-b,axis=1); mid=(a+b)/2; lo,hi=co.min(0),co.max(0)
    t=dict(앞=(mid[:,1]<lo[1]+.7),왼=(mid[:,0]<lo[0]+.8),오=(mid[:,0]>hi[0]-.8),위=(mid[:,2]>hi[2]-.7)); z=mid[:,2]>.4
    r={q:L[w&z].sum() for q,w in t.items()}
    if max(r.values())>4: print('%-16s'%n,' '.join('%s %.0f'%(q,v) for q,v in r.items()),os.path.basename(D))
