# 비교판: 여섯 곳 한눈에 · 1층 땅 그림 시험 · 2층 붉은 협곡 시험
from PIL import Image, ImageDraw, ImageFont
F='/usr/share/fonts/opentype/noto/NotoSansCJK-Bold.ttc'; R='/usr/share/fonts/opentype/noto/NotoSansCJK-Regular.ttc'; Q='/tmp/f5/q/'; O='/home/claude/dungeon-survival/assets/quality/'
ft=lambda s,b=True: ImageFont.truetype(F if b else R,s,index=1)
BG,INK,SUB,GOLD=(17,17,21),(236,232,224),(170,170,180),(238,214,170)
def fit(p,w,h,cy=.5):
    im=Image.open(p).convert('RGB'); W,H=im.size; k=w/h
    if W/H>k: nw=int(H*k); im=im.crop(((W-nw)//2,0,(W-nw)//2+nw,H))
    else: nh=int(W/k); y=int((H-nh)*cy); im=im.crop((0,y,W,y+nh))
    return im.resize((w,h),Image.LANCZOS)
def grid(name,title,cells,cols,w,h,note=None):
    g=10; rows=(len(cells)+cols-1)//cols; top=66 if title else g; H=top+rows*(h+64+g)+(40 if note else 0); W=g+cols*(w+g); o=Image.new('RGB',(W,H),BG); d=ImageDraw.Draw(o)
    if title: d.text((g+2,16),title,font=ft(27),fill=GOLD)
    for i,(p,t,s) in enumerate(cells):
        x,y=g+(i%cols)*(w+g),top+(i//cols)*(h+64+g); o.paste(fit(p,w,h),(x,y)); d.text((x+2,y+h+5),t,font=ft(20),fill=INK); d.text((x+2,y+h+33),s,font=ft(17,False),fill=SUB)
    if note: d.text((g+2,H-36),note,font=ft(17,False),fill=SUB)
    o.save(O+name,quality=88); print(name,o.size)
grid('1_여섯곳_지금모습.jpg','같은 눈높이에서 찍은 지금 모습',[
 (Q+'t3.jpg','마을','제 그림 100% · 낡은 맛이 없고 무거움(삼각형 220만)'),(Q+'f1_before.jpg','1층','제 그림 0% · 전부 로블록스 기본 돌'),
 (Q+'f2_before.jpg','2층','제 그림 10%쯤 · 벽과 땅이 기본 돌'),(Q+'f3t.jpg','3층','제 그림 70%쯤 · 땅이 기본 재질'),
 (Q+'f4b.jpg','4층','제 그림 100% · 온통 한 가지 푸른빛'),(Q+'f5den.jpg','5층','제 그림 100% · 스스로 빛나는 것, 안개, 불티')],2,760,340)
grid('2_1층_땅그림만_바꿔본것.jpg',None,[(Q+'f1_before.jpg','1층 지금','로블록스 기본 돌'),(Q+'f1_after.jpg','시험','지형 재질 하나에 5층 바위 그림을 덮어씀')],2,760,340)
grid('3_2층_벽을_새로빚어본것.jpg',None,[(Q+'f2_before.jpg','2층 붉은 협곡 지금','기본 돌을 입힌 벽'),(Q+'f2_after.jpg','시험','5층 방식으로 벽을 빚고 칠함 · 땅 그림도 바꿈')],2,760,340)
