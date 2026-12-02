import math
from PIL import Image, ImageDraw
S=512; W=44; OUT=128
def canvas():
    im=Image.new('RGBA',(S,S),(0,0,0,0)); return im, ImageDraw.Draw(im)
def line(d,pts,closed=False):
    if closed: pts=pts+[pts[0],pts[1]]
    d.line(pts,fill='white',width=W,joint='curve')
    if not closed:
        for p in (pts[0],pts[-1]):
            d.ellipse((p[0]-W/2,p[1]-W/2,p[0]+W/2,p[1]+W/2),fill='white')
def rrect(d,box,r): d.rounded_rectangle(box,radius=r,outline='white',width=W)
def arcpts(cx,cy,rx,ry,a0,a1,n=40):
    return [(cx+rx*math.cos(math.radians(a0+(a1-a0)*i/n)),cy+ry*math.sin(math.radians(a0+(a1-a0)*i/n))) for i in range(n+1)]
def save(im,name):
    im.resize((OUT,OUT),Image.LANCZOS).save(f'/home/claude/dungeon-survival/assets/ui/icons/{name}.png')

# 가방
im,d=canvas()
rrect(d,(110,190,402,430),60)
line(d,arcpts(256,200,72,80,180,360))
line(d,[(150,295),(362,295)])
rrect(d,(226,270,286,340),12)
save(im,'bag')
# 장비(방패)
im,d=canvas()
pts=[(256,84),(404,132)]+arcpts(256,236,148,200,-15,90)[::1]
shield=[(256,84),(404,132),(398,250)]
shield+= [ (256+ (398-256)*math.cos(math.radians(t)), 250+170*math.sin(math.radians(t))) for t in range(0,91,6)]
shield+= [ (256-(398-256)*math.cos(math.radians(t)), 250+170*math.sin(math.radians(t))) for t in range(90,-1,-6)]
shield+=[(114,250),(108,132)]
line(d,shield,closed=True)
line(d,[(256,150),(256,350)])
save(im,'equip')
# 스탯(막대)
im,d=canvas()
rrect(d,(112,300,182,410),10); rrect(d,(221,220,291,410),10); rrect(d,(330,130,400,410),10)
line(d,[(84,440),(428,440)])
save(im,'stats')
# 스킬(번개)
im,d=canvas()
line(d,[(292,72),(146,290),(250,290),(218,440),(366,214),(262,214)],closed=True)
save(im,'skill')
# 정수(보석)
im,d=canvas()
line(d,[(176,136),(336,136),(420,228),(256,428),(92,228)],closed=True)
line(d,[(92,228),(420,228)])
line(d,[(176,136),(214,228),(256,428)])
line(d,[(336,136),(298,228),(256,428)])
save(im,'essence')
# 종족(사람)
im,d=canvas()
d.ellipse((256-74,178-74,256+74,178+74),outline='white',width=W)
line(d,arcpts(256,430,138,140,180,360)+[(118,430)])
save(im,'race')
# 상점(가판대)
im,d=canvas()
line(d,[(96,150),(416,150),(440,232),(72,232)],closed=True)
for i in range(4):
    x0=72+i*92
    line(d,arcpts(x0+46,232,46,40,0,180))
line(d,[(112,272),(112,428)]); line(d,[(400,272),(400,428)]); line(d,[(92,428),(420,428)])
rrect(d,(214,326,298,428),8)
save(im,'shop')
# 설정(톱니)
im,d=canvas()
teeth=8; pts=[]
for i in range(teeth*4):
    a=2*math.pi*i/(teeth*4)
    r=176 if (i%4) in (1,2) else 136
    pts.append((256+r*math.cos(a+0.2),256+r*math.sin(a+0.2)))
line(d,pts,closed=True)
d.ellipse((256-54,256-54,256+54,256+54),outline='white',width=W)
save(im,'settings')

# 미리보기: 메뉴 칸에 금빛으로
names=[('bag','가방'),('equip','장비'),('stats','스탯'),('skill','스킬'),('essence','정수'),('race','종족'),('shop','상점'),('settings','설정')]
pv=Image.new('RGB',(8*72,72),(24,23,25))
for i,(n,_) in enumerate(names):
    ic=Image.open(f'/home/claude/dungeon-survival/assets/ui/icons/{n}.png').resize((48,48),Image.LANCZOS)
    gold=Image.new('RGBA',ic.size,(214,180,108,255)); gold.putalpha(ic.split()[3])
    pv.paste(gold,(i*72+12,12),gold)
pv=pv.resize((pv.width*2,pv.height*2),Image.NEAREST)
pv.save('/tmp/icons/preview.png')
print('ok')
