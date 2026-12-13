import numpy as np, sys, math
from PIL import Image
SRC='/mnt/user-data/uploads/DungeonAssets/forge/'
def load(n):
    a=np.asarray(Image.open(SRC+n).convert('RGBA')).astype(np.float32)/255
    return a
def degreen(a):
    r,g,b,al=a[...,0],a[...,1],a[...,2],a[...,3]
    # green spill: luminance from max(r,b) for greenish pixels
    lum=np.maximum(np.maximum(r,b), 0.0)
    spill=np.clip(g-np.maximum(r,b),0,1)
    L=0.3*r+0.59*np.minimum(g,np.maximum(r,b))+0.11*b
    L=np.maximum(L,lum)
    al2=al*(1-spill*0.55)
    return L,al2
def rot_horizontal(img):
    al=np.asarray(img)[...,3].astype(np.float32)
    ys,xs=np.nonzero(al>40); w=al[ys,xs]
    cx,cy=np.average(xs,weights=w),np.average(ys,weights=w)
    cov=np.cov(np.vstack([xs-cx,ys-cy]),aweights=w)
    ev,evec=np.linalg.eigh(cov); v=evec[:,1]
    ang=math.degrees(math.atan2(v[1],v[0]))
    return img.rotate(ang,resample=Image.BICUBIC,expand=True)
def save(L,al,name,rot=False,square=False,size=1024,core=False):
    if core:
        al=al*np.clip((L-0.82)/0.15,0,1)
    rgb=np.dstack([L,L,L,al])
    img=Image.fromarray((np.clip(rgb,0,1)*255).astype(np.uint8),'RGBA')
    if rot: img=rot_horizontal(img)
    bb=img.getchannel('A').point(lambda v:255 if v>8 else 0).getbbox(); img=img.crop(bb)
    w,h=img.size
    if square:
        s=max(w,h); c=Image.new('RGBA',(int(s*1.08),int(s*1.08)),(0,0,0,0)); c.paste(img,((c.width-w)//2,(c.height-h)//2)); img=c
    else: # long cut: line fills 92% width, cell square
        s=int(w/0.92); c=Image.new('RGBA',(s,s),(0,0,0,0)); c.paste(img,((s-w)//2,(s-h)//2)); img=c
    img=img.resize((size,size),Image.LANCZOS)
    # premult-safe: set rgb white where alpha 0
    img.save('out/'+name+'.png')
for i in range(3):
    for core in (False,True):
        sfx='_core' if core else ''
        L,al=degreen(load('cut01_%d.png'%i)); save(L,al,'fg_cut%d%s'%(i,sfx),rot=True,core=core)
        L,al=degreen(load('thrust01_%d.png'%i)); save(L,al,'fg_thrust%d%s'%(i,sfx),rot=True,core=core)
        L,al=degreen(load('arc01_%d.png'%i)); save(L,al,'fg_arc%d%s'%(i,sfx),square=True,core=core)
        L,al=degreen(load('hit01_%d.png'%i)); save(L,al,'fg_hit%d%s'%(i,sfx),square=True,core=core,size=512)
    L,al=degreen(load('smoke01_%d.png'%i)); save(L,al,'fg_smoke%d'%i,square=True,size=512)
