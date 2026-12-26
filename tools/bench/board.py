# 시안과 게임 화면을 나란히: board.py <묶음 번호>
import sys
from PIL import Image, ImageDraw, ImageFont
F='/usr/share/fonts/opentype/noto/NotoSansCJK-Bold.ttc'
def font(s): return ImageFont.truetype(F,s,index=1)
SETS={
 1:('5층 대마경 (1) 스타트 포인트 · 지옥불 협곡 · 망령의 협곡','5층_완성_1_스타트와_지옥불_망령',[(1,'스타트 포인트'),(3,'쟁반 바위에서 내려다본 협곡'),(4,'용암 낭떠러지 길'),(5,'지옥불 · 거울이 선 원반 땅'),(6,'끊긴 길'),(7,'이프리트의 잠자리'),(8,'망령의 협곡 어귀'),(9,'망령 · 거울이 선 원반 땅'),(10,'소울이터의 무덤')]),
 2:('5층 대마경 (2) 서리협곡 · 깨진 거울 협곡','5층_완성_2_서리와_깨진거울',[(11,'얼음으로 바뀌는 굴 어귀'),(12,'서리협곡 길'),(13,'얼어붙은 호수'),(22,'깨진 거울 협곡 길'),(23,'터져 나간 거울'),(24,'기대어 선 거울 문')]),
 3:('5층 대마경 (3) 히든필드 「불의 거울」','5층_완성_3_불의거울',[(15,'도착하는 황야'),(16,'검은 불꽃의 숲'),(17,'벽돌집'),(18,'지하실과 불의 보주'),(19,'거대한 비석'),(14,'잿빛산맥'),(20,'용암호수'),(21,'망자의 제단')]),
}
W,G,PW,PH=1264,8,620,322
def fit(im):
    k=PW/PH; w,h=im.size
    if w/h>k: nw=int(h*k); im=im.crop(((w-nw)//2,0,(w-nw)//2+nw,h))
    else: nh=int(w/k); im=im.crop((0,(h-nh)//2,w,(h-nh)//2+nh))
    return im.resize((PW,PH),Image.LANCZOS)
def make(k):
    title,name,rows=SETS[k]
    H=64+len(rows)*(PH+38)+8
    o=Image.new('RGB',(W,H),(17,17,21)); d=ImageDraw.Draw(o)
    d.text((12,16),title,font=font(26),fill=(238,220,190))
    y=64
    for n,t in rows:
        d.text((12,y),t+' — 왼쪽 시안 · 오른쪽 게임',font=font(19),fill=(214,214,222)); y+=30
        o.paste(fit(Image.open(f'/tmp/f5/ref/{n}.jpg').convert('RGB')),(G,y)); o.paste(fit(Image.open(f'/tmp/f5/shot/z{n}.jpg').convert('RGB')),(G+PW+8,y)); y+=PH+8
    p=f'/home/claude/dungeon-survival/assets/floor5/{name}.jpg'; o.save(p,quality=88); print(p,o.size)
for k in (map(int,sys.argv[1:]) if len(sys.argv)>1 else SETS): make(k)
