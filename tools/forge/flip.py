import numpy as np
from PIL import Image
G=4; C=256
def flip(name, kind):
    src=Image.open('out/%s.png'%name).convert('RGBA').resize((C,C),Image.LANCZOS)
    a=np.asarray(src).astype(np.float32)/255
    H,W=a.shape[:2]; xs=np.linspace(0,1,W)[None,:]; ys=np.linspace(-1,1,H)[:,None]
    sheet=np.zeros((C*G,C*G,4),np.float32)
    for f in range(G*G):
        t=f/(G*G-1)
        out=a.copy()
        if kind in('cut','thrust','arc'):
            rv=min(1,t/0.3)               # reveal 0~30%
            edge=rv*1.15
            m=np.clip((edge-xs)/0.15,0,1)  # soft head
            if t>0.3:
                k=(t-0.3)/0.7
                # tail fades first, whole thins
                tail=np.clip((xs-(k*1.1-0.1))/0.25,0,1)
                m=m*tail*(1-k**2)
                if kind!='arc':
                    # vertical thin: sample squeezed rows
                    s=1+3*k
                    yy=np.clip((ys*s+1)/2*(H-1),0,H-1).astype(int)[:,0]
                    out=a[yy,:,:]
            out=out.copy(); out[...,3]*=np.broadcast_to(m,(H,W))
        r,c=divmod(f,G)
        sheet[r*C:(r+1)*C,c*C:(c+1)*C]=out
    sheet[...,:3]=np.where(sheet[...,3:4]>0,sheet[...,:3],1)
    Image.fromarray((np.clip(sheet,0,1)*255).astype(np.uint8),'RGBA').save('out/%s_fb.png'%name)
for i in range(3):
    flip('fg_cut%d'%i,'cut'); flip('fg_thrust%d'%i,'thrust'); flip('fg_arc%d'%i,'arc')
