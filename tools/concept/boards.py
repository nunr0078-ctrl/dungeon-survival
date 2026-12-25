# 시안 판 만들기(층마다 돌려씀). make(판 목록, 그림 폴더, 저장 폴더, 파일 앞말, 미리보기 앞말)
#   판 = (이름, [구역…]) · 구역 = (제목, 설명, 색, [자리…], [소품 장…][, 'side'(자리 하나 옆에 소품 장 하나)]) · 자리 = (그림 이름, 제목, 설명) 또는 ('note', 제목, [줄…]) · 소품 장 = (그림 이름, 제목, [이름 여섯]) 또는 note
from PIL import Image, ImageDraw, ImageFont
import os, cv2, numpy as np
B='/usr/share/fonts/opentype/noto/NotoSansCJK-Bold.ttc'; Rr='/usr/share/fonts/opentype/noto/NotoSansCJK-Regular.ttc'
F=lambda z,b=True: ImageFont.truetype(B if b else Rr,z,index=1)
BG=(23,21,26); g=26; sw,sh=842,632; cw,ch=842,470; W=sw*2+g*3
def flat(s,t=124):  # 장마다 조금씩 다른 회색 바탕을 하나로
    a=np.asarray(s.convert('RGB')).astype(np.float32); e=np.concatenate([a[4:12].reshape(-1,3),a[-12:-4].reshape(-1,3),a[:,4:12].reshape(-1,3),a[:,-12:-4].reshape(-1,3)]); bg=np.median(e,0)
    k=1-np.clip((np.abs(a-bg).max(2)-6)/22,0,1)[...,None]; return Image.fromarray(np.clip(a+(t-bg)*k,0,255).astype(np.uint8))
def lab(s,names,n):  # 이름표는 물건 바로 밑에(그림을 안 가리게)
    a=np.asarray(s).astype(np.int16); m=(np.abs(a-124).max(2)>26).astype(np.uint8); m=cv2.morphologyEx(m,cv2.MORPH_CLOSE,np.ones((9,9),np.uint8)); k,_,st,cc=cv2.connectedComponentsWithStats(m)
    w,h=s.size[0]/3,s.size[1]/2; bx={}
    for q in range(1,k):
        if st[q,4]<260: continue
        j=min(2,int(cc[q][0]/w))+(3 if cc[q][1]>h else 0); x0,y0,x1,y1=st[q,0],st[q,1],st[q,0]+st[q,2],st[q,1]+st[q,3]; o=bx.get(j,(9999,9999,0,0)); bx[j]=(min(o[0],x0),min(o[1],y0),max(o[2],x1),max(o[3],y1))
    lay=Image.new('RGBA',s.size,(0,0,0,0)); ld=ImageDraw.Draw(lay)
    for j,nm in enumerate(names):
        f=F(21); tx=f'{n+j}  {nm}'; tw=ld.textlength(tx,font=f)
        if tw>w-14: f=F(17); tw=ld.textlength(tx,font=f)
        o=bx.get(j,((j%3)*w,0,(j%3+1)*w,(j//3+1)*h-40)); x=min(max((o[0]+o[2])/2-tw/2,(j%3)*w+10),(j%3+1)*w-tw-10); y=o[3]+5
        if j<3: y=min(y,bx.get(j+3,(0,s.size[1]))[1]-35)
        y=min(y,s.size[1]-36); ld.rounded_rectangle((x-9,y-1,x+tw+9,y+31),7,fill=(16,14,18,225)); ld.text((x,y+(0 if f.size==21 else 3)),tx,font=f,fill=(245,240,230,255))
    return Image.alpha_composite(s.convert('RGBA'),lay).convert('RGB')
def note(d,x,y,w,h,tt,ls,col):
    d.rounded_rectangle((x,y,x+w,y+h),14,fill=(32,29,37),outline=(70,65,78),width=2); d.text((x+34,y+22),tt,font=F(33),fill=col); q=y+80
    for t in ls:
        hd=not t.startswith((' ','·')); d.text((x+34,q+(6 if hd else 0)),t.strip() if hd else t,font=F(25,hd),fill=(240,234,222) if hd else (196,190,178)); q+=46 if hd else 38
def make(BOARDS,SRC,OUT,head,M=None,plan=None,start=(1,1)):  # start = (자리, 소품) 번호를 어디서부터
    os.makedirs(OUT,exist_ok=True); pl,n=start
    for bi,(name,secs) in enumerate(BOARDS):
        im=Image.new('RGB',(W,7000),BG); d=ImageDraw.Draw(im); y=14
        for si,sec in enumerate(secs):
            t,sub,col,sc,shs=sec[:5]; side=len(sec)>5
            if si: d.line((g,y-14,W-g,y-14),fill=(62,58,68),width=2)
            d.text((g,y+4),t,font=F(44),fill=col); f=F(24,False); f=f if d.textlength(sub,font=f)<W-2*g else F(21,False); d.text((g+2,y+66),sub,font=f,fill=(186,180,168)); y+=112
            for i,(k,a,b) in enumerate(sc):
                x=g+(i%2)*(cw+g)
                if k=='note': note(d,x,y,cw,ch,a,b,col)
                else: im.paste(Image.open(SRC+k+'.png').resize((cw,ch),Image.LANCZOS),(x,y)); d.text((x+4,y+ch+4),f'자리 {pl}. {a}',font=F(29),fill=(240,236,226)); d.text((x+4,y+ch+43),b,font=F(23,False),fill=(172,166,154)); pl+=1
                if not side and (i%2 or i==len(sc)-1): y+=ch+90
            for i,(k,tt,names) in enumerate(shs):
                x=g+((i+1 if side else i)%2)*(sw+g)
                if k=='note': note(d,x,y+46,sw,sh,tt,names,col)
                else: d.text((x+2,y+2),tt,font=F(28),fill=col); im.paste(lab(flat(Image.open(SRC+k+'.png').resize((sw,sh),Image.LANCZOS)),names,n),(x,y+46)); n+=6
                if side or i%2 or i==len(shs)-1: y+=sh+66
            y+=40
        im=im.crop((0,0,W,y-8)); im.save(OUT+f'{head}_{name}.jpg',quality=86); print(name,im.size)
        if M: im.save(f'{M}_{bi+1}.jpg',quality=88)
    if plan: p=Image.open(plan).convert('RGB'); p.save(OUT+f'{head}_0_구성.jpg',quality=88); M and p.save(f'{M}_0.jpg',quality=90)
    print('자리',pl-start[0],'소품',n-start[1])
