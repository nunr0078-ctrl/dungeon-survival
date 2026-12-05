import numpy as np
N=512
rng=np.random.default_rng(7)
def fbm(seed,octs=5,base=4):
    r=np.random.default_rng(seed); out=np.zeros((N,N))
    amp=1.0; tot=0
    for o in range(octs):
        f=base*2**o
        g=r.standard_normal((f+1,f+1))
        # bilinear upsample (tileable not needed)
        xs=np.linspace(0,f,N); i0=np.floor(xs).astype(int).clip(0,f-1); t=xs-i0
        t=t*t*(3-2*t)
        a=g[i0][:,i0]; b=g[i0][:,i0+1]; c=g[i0+1][:,i0]; d=g[i0+1][:,i0+1]
        T=t[None,:]; S=t[:,None]
        out+=amp*((a*(1-T)+b*T)*(1-S)+(c*(1-T)+d*T)*S); tot+=amp; amp*=0.5
    out/=tot; return (out-out.min())/(out.max()-out.min())
y,x=np.mgrid[0:N,0:N]; c=(N-1)/2
dx=(x-c)/(N/2); dy=(y-c)/(N/2)
r=np.sqrt(dx*dx+dy*dy); th=np.arctan2(dy,dx)
n1=fbm(11); n2=fbm(23,base=6); n3=fbm(37,base=3)
def ss(e0,e1,v): t=np.clip((v-e0)/(e1-e0),0,1); return t*t*(3-2*t)
# wispy swirl: 3 arms, warped by noise
ph=3*th + 7.5*np.log(r+0.04) + (n1-0.5)*2.2
arm=0.5+0.5*np.cos(ph)
arm=arm**3.0
wisp=arm*(0.45+0.75*n2)
# edge dissolve: radius threshold perturbed by noise
edge=1-ss(0.62+0.22*(n3-0.5)*2*0.5, 0.98+0.0*n3, r+ (n2-0.5)*0.18)
core=ss(0.03,0.22,r)
a1=np.clip(wisp*edge*core*1.25,0,1)*0.95
# mist: soft cloudy disk dissolving at edge
mist=(0.55+0.45*n1)*(1-ss(0.35,1.0,r+(n3-0.5)*0.35))
a2=np.clip(mist*0.9,0,1)
# center glow
g=np.clip(1-r/0.55,0,1)**2.2
a3=np.clip(g,0,1)
from PIL import Image
def save(n,a):
    im=np.zeros((N,N,4),np.uint8); im[...,:3]=255; im[...,3]=(a*255).astype(np.uint8)
    Image.fromarray(im).save(n+'.png')
    bg=Image.new('RGBA',(N,N),(12,18,34,255)); bg.alpha_composite(Image.fromarray(im)); bg.save(n+'_prev.png')
save('ds_swirl2',a1); save('ds_mist',a2); save('ds_coreglow',a3)
# combined preview with tints
def tint(a,col,op): 
    return a[...,None]*np.array(col)[None,None,:]/255*op, a*op
base=np.zeros((N,N,3)); base[:]=np.array([12,18,34])/255
for a,col,op in [(a2,(120,170,230),0.35),(a1,(190,225,255),0.6),(a3,(210,235,255),0.35)]:
    base=base*(1-a[...,None]*op)+a[...,None]*op*np.array(col)/255
Image.fromarray((base*255).astype(np.uint8)).save('combo.png')
