from PIL import Image, ImageDraw, ImageFont
import os
B='/usr/share/fonts/opentype/noto/NotoSansCJK-Bold.ttc'; Rr='/usr/share/fonts/opentype/noto/NotoSansCJK-Regular.ttc'
if not os.path.exists(Rr): Rr=B
F=lambda z,b=True: ImageFont.truetype(B if b else Rr,z,index=1)
OUT='/home/claude/dungeon-survival/assets/floor2/'; M='/mnt/user-data/outputs/mock/'; BG=(23,21,26); g=26; sw,sh=842,629; cw,ch=842,470
os.makedirs(M,exist_ok=True)
def save(im,name,mock):
    im.save(OUT+name,quality=86); im.save(M+mock,quality=88); print(name,im.size)
def lab(s,names,n):
    lay=Image.new('RGBA',s.size,(0,0,0,0)); ld=ImageDraw.Draw(lay); w,h=s.size[0]/3,s.size[1]/2
    for j,nm in enumerate(names):
        f=F(21); tx=f'{n+j}  {nm}'; tw=ld.textlength(tx,font=f)
        if tw>w-12: f=F(18); tw=ld.textlength(tx,font=f)
        a=(j%3)*w+(w-tw)/2; b=(j//3+1)*h-36; ld.rounded_rectangle((a-9,b-1,a+tw+9,b+31),7,fill=(16,14,18,215)); ld.text((a,b+(0 if f.size==21 else 2)),tx,font=f,fill=(245,240,230,255))
    return Image.alpha_composite(s.convert('RGBA'),lay).convert('RGB')
REG=[('n','고블린 숲','북쪽 · 별처럼 흩뿌려진 천장 빛, 어디에나 깔린 쇠 덫, 포탈 비석 여덟 중 하나만 진짜',(150,214,170),
 [('도착 빈터','둥근 맨땅, 둘레는 잎이 넓게 퍼진 고목'),('덫 깔린 숲길','나무는 듬성하게, 낙엽 사이에 쇠 덫'),('고블린 굴','큰 나무 뿌리 밑 토끼굴 같은 구멍들'),('바깥쪽 포탈 비석','덩굴 덮인 비석, 열리면 금에서 파란 빛')],
 [('n_tree','나무(숲의 뼈대)',['넓게 퍼진 고목','껍질 두꺼운 큰 나무','죽은 나무','속 빈 통나무','망치 자국 그루터기','뿌리 아치']),('n_ground','바닥 풀과 돌',['키 큰 풀','가시덤불','고사리','낙엽 더미','이끼 낀 납작돌','풀 둔덕']),
  ('n_gob','고블린',['고블린 굴','쇠 덫과 낙엽','매달린 가시 통나무','나무 위 망루','말뚝 울타리','꺼진 모닥불']),('n_hob','바깥쪽 · 홉고블린',['홉고블린 움막','머리뼈 기둥','털가죽 의자','훔친 물건 더미','못 박힌 몽둥이','부서진 나무 우리'])]),
('e','짐승의 소굴','동쪽 · 높은 절벽 사이 미로. 바람이 세고, 깊이 들어가면 절벽이 붉은색에서 검은색으로',(240,170,130),
 [('붉은 절벽 갈림길','입구 쪽. 흙먼지와 바람에 휜 덤불'),('깊은 곳 · 검은 절벽','발톱 자국, 뼈. 8등급이 사는 곳'),('짐승 굴','절벽 밑 동굴 안에 뼈와 잠자리'),('쓰레기 더미와 구덩이','더미 밑에 숨은 함정')],
 [('e_cliff','붉은 절벽(뼈대)',['곧은 절벽','꺾이는 절벽','돌다리 아치','동굴 입구','기댄 바위판','외바위']),('e_black','깊은 곳 검은 절벽',['발톱 자국 절벽','바위 처마','무너진 바위','쪼개진 바위','이빨 바위','얼룩진 납작바위']),
  ('e_den','짐승 굴 안',['털·마른풀 잠자리','씹은 뼈 더미','큰 갈비뼈','벽두더지 굴','몸 비빈 바위','나뭇가지 둥지']),('e_path','길 위',['쓰레기 더미','밑이 꺼진 더미','바람에 휜 가시나무','천 묶은 길 표시','부서진 손수레','줄사다리와 말뚝'])]),
('s','망자의 땅','남쪽 · 질척한 검은 흙과 석조 잔해. 2층에서 제일 어둡고 덫은 없음, 멀리서 밴시 울음',(196,180,236),
 [('검은 진흙 벌판','랜턴이 닿는 몇 걸음만 보임'),('무너진 집','벽 두 면만 남은 곳, 쉬어 가는 자리'),('묘지','기운 묘비와 천 조각 걸린 죽은 나무'),('북쪽 돌바닥','땅이 단단해지는 곳, 목 없는 기마상')],
 [('s_ruin','석조 건물 잔해(뼈대)',['창 뚫린 벽 모서리','무너진 돌문','기운 기둥','끊긴 계단','돌 무더기','낮은 돌담']),('s_grave','묘지',['기운 묘비 셋','열린 무덤','뚜껑 열린 돌관','돌무덤 집','검 새긴 큰 묘비','휜 쇠 울타리']),
  ('s_mud','땅과 식물',['검은 진흙 웅덩이','시체꽃','말라 죽은 나무','진흙 속 뼈','금 간 돌바닥','검은 흙 둔덕']),('s_dead','죽은 자가 남긴 것',['기대앉은 해골','꽂힌 녹슨 무기','장례 수레','목 없는 기사상','무너진 우물','꺼진 촛대'])]),
('w','바위사막','서쪽 · 발밑은 모래, 뜨거운 공기. 어둠 속 횃불이 비추는 석조 잔해와 검은 바위산',(250,200,120),
 [('횃불과 묻힌 유적','횃불만 빛남, 긴 그림자'),('검은 바위 벌','선바위 사이로 횃불 줄이 길 안내'),('샌드웜 모래 바다','둥근 구멍과 거대한 뼈'),('거석 둘레돌','돌무더기인 줄 알았는데 잠든 골렘')],
 [('w_rock','검은 바위(뼈대)',['선바위','층진 바위산','버섯 바위','바람에 뚫린 바위','잔바위','모래 언덕']),('w_ruin','묻힌 유적',['묻힌 기둥','묻힌 문틀','쓰러진 석상 얼굴','묻힌 돌벽','묻힌 계단','부러진 네모 기둥']),
  ('w_kob','빛과 코볼트',['횃불','쇠 화로','돌기둥 횃불','코볼트 움막','방패와 창','캐던 돌과 곡괭이']),('w_worm','몬스터 흔적',['샌드웜 구멍','샌드웜 허물','샌드웜 뼈','잠든 스톤골렘','거석병 석상','부서진 골렘 가슴'])])]
n=1; pl=1; W=sw*2+g*3
for idx,(r,t,sub,col,sc,shs) in enumerate(REG):
    H=150+2*(ch+88)+56+2*(sh+72); im=Image.new('RGB',(W,H),BG); d=ImageDraw.Draw(im)
    d.text((g,22),f'2층 {t}',font=F(46),fill=col); d.text((g,88),sub,font=F(25,False),fill=(178,172,160))
    for i,(a,b) in enumerate(sc):
        x=g+(i%2)*(cw+g); y=140+(i//2)*(ch+88); im.paste(Image.open(f'p/{r}{i+1}.png').resize((cw,ch),Image.LANCZOS),(x,y))
        d.text((x+4,y+ch+4),f'자리 {pl}. {a}',font=F(30),fill=(240,236,226)); d.text((x+4,y+ch+43),b,font=F(23,False),fill=(172,166,154)); pl+=1
    y0=140+2*(ch+88)+22; d.line((g,y0-10,W-g,y0-10),fill=(62,58,68),width=2)
    for i,(k,tt,names) in enumerate(shs):
        x=g+(i%2)*(sw+g); y=y0+(i//2)*(sh+72); d.text((x+2,y+6),tt,font=F(30),fill=col); im.paste(lab(Image.open(f'p/{k}_c.png'),names,n),(x,y+54)); n+=6
    save(im,f'2층_시안_{idx+1}_{t.replace(" ","")}.jpg',f'floor2_{r}.jpg')
im=Image.new('RGB',(W,150+sh+20),BG); d=ImageDraw.Draw(im); d.text((g,22),'포탈 비석 — 같은 비석에 지역마다 옷만 다르게',font=F(40),fill=(170,205,255)); d.text((g,84),'1층에서 정한 「심플하게, 손자국 없이」 그대로. 97~100은 지역별, 101은 열렸을 때, 102는 다른 비석이 열려 굳은 것',font=F(24,False),fill=(178,172,160))
s=lab(Image.open('p/stele_c.png'),['고블린 숲','짐승의 소굴','망자의 땅','바위사막','열렸을 때','굳어 버린 것'],n); im.paste(s,((W-sw)//2,134)); save(im,'2층_시안_5_비석.jpg','floor2_stele.jpg'); print('n',n)
RF=[('검은 블랙홀','둥근 새까만 구멍, 검은 빛이 살아 있듯 꿈틀대며 주변을 빨아들임. 원작 글에 제일 가까움'),('찢어진 틈','허공이 천처럼 세로로 찢어짐. 멀리서도 「균열」로 읽힘'),('깨진 유리','공기가 거울처럼 깨지고 조각마다 붉은 하늘이 비침'),('솟아오른 땅','지진으로 바닥이 갈라져 돌판이 떠오르고 그 사이로 틈이 열림'),('붉은 폭발','흰 속에 네모 조각으로 흩어지는 붉은 빛. 웹툰 그림에 가까움'),('떠도는 바위 고리','부서진 바위가 틈 둘레를 천천히 돎')]
H=150+3*(ch+92); im=Image.new('RGB',(W,H),BG); d=ImageDraw.Draw(im); d.text((g,22),'균열 입구 시안',font=F(46),fill=(255,120,120)); d.text((g,88),'층 이동 포탈(둥근 파란 소용돌이)과 한눈에 구별되게. 섞어도 됩니다: 「2번에 4번 땅 갈라지는 것」',font=F(25,False),fill=(178,172,160))
for i,(a,b) in enumerate(RF):
    x=g+(i%2)*(cw+g); y=140+(i//2)*(ch+92); im.paste(Image.open(f'p/r{i+1}.png').resize((cw,ch),Image.LANCZOS),(x,y)); d.text((x+4,y+ch+4),f'{i+1}. {a}',font=F(30),fill=(240,236,226)); f=F(21,False); 
    d.text((x+4,y+ch+44),b,font=f if d.textlength(b,font=f)<cw else F(19,False),fill=(172,166,154))
save(im,'균열_시안.jpg','rift.jpg')
p=Image.open('plan.png').convert('RGB'); save(p,'2층_시안_0_구성.jpg','floor2_plan.jpg')
