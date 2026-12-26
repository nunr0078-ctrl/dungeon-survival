import cv2,os,sys,numpy as np
def fl(D,n):
    d=np.load(f'{D}/mesh/{n}__Body.npz'); co,f,k=d['co'],d['f'],d['n']; uv=d['uv'].reshape(-1,2); a=cv2.imread(f'{D}/tex/T_{n}.jpg').astype(np.float32)/255; H,W=a.shape[:2]; lab=cv2.cvtColor(a,cv2.COLOR_BGR2LAB)
    st=np.concatenate([[0],np.cumsum(k)[:-1]]); T=np.array([(s,s+j,s+j+1) for s,m in zip(st,k) for j in range(1,m-1)]); v=co[f[T]]; u=uv[T]; c=np.cross(v[:,1]-v[:,0],v[:,2]-v[:,0]); ar=np.linalg.norm(c,axis=1); nn=c/(ar[:,None]+1e-9); m=v.mean(1); g=(nn[:,1]<-.5)&(np.abs(m[:,0])<12)&(ar>.02); w=ar[g]; o=0; tot=0
    R=np.random.default_rng(1)
    for _ in range(12):
        b=R.random((g.sum(),2)); b[b.sum(1)>1]=1-b[b.sum(1)>1]; q=u[g,0]+b[:,:1]*(u[g,1]-u[g,0])+b[:,1:]*(u[g,2]-u[g,0]); x=np.clip((q[:,0]*W).astype(int),0,W-1); y=np.clip(((1-q[:,1])*H).astype(int),0,H-1); o=o+(lab[y,x]*w[:,None]).sum(0); tot+=w.sum()
    return (o/tot).round(1)
for n in sys.argv[1:]:
    old='/tmp/f5/fin6' if os.path.exists(f'/tmp/f5/fin6/mesh/{n}__Body.npz') else '/tmp/f5/fin'
    print(n,'앞면 옛',fl(old,n),'새',fl('/tmp/f5/w1',n))
