#!/usr/bin/env python3
"""게임 화면과 시안을 나란히 놓고 밝기 · 색을 잼.  cmp.py <화면.jpg> <자리 번호> [나갈 그림]"""
import sys, cv2, numpy as np
R='/tmp/f5/ref/%s.jpg'
def lab(im): return cv2.cvtColor((im.astype(np.float32)/255),cv2.COLOR_BGR2LAB)
def st(im):
    l=lab(im); L=l[:,:,0]; h=im.shape[0]; low=l[int(h*.6):]; up=l[:int(h*.45)]
    return 'L %.1f (5%% %.0f · 50%% %.0f · 95%% %.0f) a %.1f b %.1f | 아래 L %.1f a %.1f b %.1f | 위 L %.1f a %.1f b %.1f'%(L.mean(),*np.percentile(L,(5,50,95)),l[:,:,1].mean(),l[:,:,2].mean(),*low.reshape(-1,3).mean(0),*up.reshape(-1,3).mean(0))
def fit(im,w,h):
    H,W=im.shape[:2]; k=max(w/W,h/H); im=cv2.resize(im,(int(W*k+.5),int(H*k+.5)),interpolation=cv2.INTER_AREA); y=(im.shape[0]-h)//2; x=(im.shape[1]-w)//2; return im[y:y+h,x:x+w]
if __name__=='__main__':
    a=cv2.imread(sys.argv[1]); b=cv2.imread(R%sys.argv[2]); print('게임',st(a)); print('시안',st(b))
    if len(sys.argv)>3: cv2.imwrite(sys.argv[3],np.hstack([fit(a,960,536),fit(b,960,536)]),[1,88])
