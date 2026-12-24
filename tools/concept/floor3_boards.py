# 3층 시안 판 여섯 장 만들기: 자리 20곳 + 소품 120가지. 그림은 /tmp/f3/p/<이름>.png (floor3_prompts 의 이름), 지도는 floor3_plan.py
from PIL import Image, ImageDraw, ImageFont
import os, cv2, numpy as np
B='/usr/share/fonts/opentype/noto/NotoSansCJK-Bold.ttc'; Rr='/usr/share/fonts/opentype/noto/NotoSansCJK-Regular.ttc'
F=lambda z,b=True: ImageFont.truetype(B if b else Rr,z,index=1)
SRC='/tmp/f3/p/'; OUT='/home/claude/dungeon-survival/assets/floor3/'; M='/mnt/user-data/outputs/mock/'; BG=(23,21,26); g=26; sw,sh=842,632; cw,ch=842,470; W=sw*2+g*3
os.makedirs(OUT,exist_ok=True); os.makedirs(M,exist_ok=True)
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
V,O_,E,N,S,Wc,T,C,Rd,H=(205,176,255),(170,205,255),(190,206,230),(160,220,150),(200,214,150),(250,196,140),(235,230,220),(255,172,120),(240,222,170),(190,235,150)
BOARDS=[
('1_전체와_마녀의숲',[
 ('전체 풍경과 첨탑','어디서든 가운데 첨탑이 보임. 4층은 그 밑. 원작 「천장까지 이어진 첨탑, 흐르는 강, 울창한 숲」',O_,
  [('o1','언덕에서 본 3층','강이 감싼 숲 한가운데 첨탑'),('o2','은빛 홀씨','땅에서 떠올라 1분쯤 온 층이 밝아짐(원작)')],
  [('p_tower','첨탑',['첨탑(실제론 천장까지)','첨탑 돌문','모서리 버팀돌','포탈 돌단','꺼진 화로 기둥','떨어진 벽 조각']),('x_tree','숲의 나무(뼈대)',['빛 새는 큰 가시나무','사람처럼 굽은 나무','서로 감긴 나무','빛 든 통나무','손가락 뿌리 그루터기','빛나는 나무(입구)'])]),
 ('마녀의 숲','가운데 · 마른 가시나무와 덩굴이 살아 움직이는 숲. 감각을 흐리는 안개, 나무껍질 틈의 보랏빛',V,
  [('x1','숲길','안개 때문에 몇 걸음 앞만 보임'),('x2','숲 한가운데','첨탑 밑 돌단이 4층 포탈 자리')],
  [('x_thorn','가시와 바닥',['덩굴 감긴 덤불','가시나무 아치','기어가는 뿌리','마른 덩굴 발','보랏빛 버섯','검은 낙엽 더미']),('x_thing','숲의 흔적',['보랏빛 등불','석궁 덫(카니바로)','길잡이 밧줄','사냥개 뼈','뿌리에 감긴 해골','요정 둥지'])])]),
('2_오두막과_갈대밭',[
 ('마녀의 오두막','숲에서 하나뿐인 안전한 곳. 빛나는 나무에 손을 대면 안개가 걷히고 꽃밭이 나옴(원작)',H,
  [('x3','빛나는 나무','숲에 한 그루, 자리는 계속 바뀜'),('h1','오두막 꽃밭','밖과 정반대로 따뜻한 낮'),('h2','오두막 안','장작불이 꺼져 가면 닫힐 때(원작)'),
   ('note','오두막은 이런 곳',['원작','· 다섯 명까지, 8시간 머물 수 있음','· 제물을 바치면 8시간 더','· 안에서는 숲의 안개·환청이 안 통함','지금 우리 게임','· 5분 열렸다가 2분 뒤 다른 자리에 다시 생김','· 안에서는 숲 효과가 꺼지고 몬스터가 안 옴','· 집이 숲속에 그냥 서 있음(꽃밭·나무 문 없음)'])],
  [('h_garden','꽃밭',['마녀의 오두막','들꽃밭','잎 무성한 가시나무','나무 울타리','우물','긴 의자']),('h_room','오두막 살림',['벽난로','책장','식탁과 의자','침대','둥근 깔개','말린 약초'])]),
 ('가시갈대 밭','숲 서쪽 · 어깨까지 오는 가시갈대뿐. 평평하고 바위도 나무도 없음(원작)',Rd,
  [('r1','가시갈대 밭','밟힌 길 하나만 숲으로 이어짐')],
  [('r_reed','가시갈대',['가시갈대','꺾인 가시갈대','눌린 잠자리','베인 자국','걸린 배낭과 천','묶은 갈대단'])],'side')]),
('3_강철바위언덕과_습지',[
 ('강철바위 언덕','동쪽 · 짐승의 소굴에서 도착. 3층이 한눈에 보이는 높은 바위 언덕',E,
  [('e1','언덕 위','쇠사슬 난간을 따라 전망 자리로'),('e2','오르는 비탈','넓은 비탈, 바위기둥 위 새 둥지')],
  [('e_rock','바위(뼈대)',['육각 바위기둥','낮은 바위 단','기댄 바위판','강철빛 절벽','뾰족 돌','바람에 휜 소나무']),('e_life','언덕의 흔적',['아이언팔콘 둥지','웜스톤이 뚫은 바위','무너진 망루','쇠사슬 난간','수호병 방패와 창','길표시 돌무더기'])]),
 ('녹빛꼬리 습지','북쪽 · 고블린 숲에서 도착. 꼬리처럼 늘어진 초록 갈대와 웅덩이, 리자드맨이 사는 곳',N,
  [('n1','습지 가운뎃길','물에 안 빠지는 단단한 흙길'),('n2','리자드맨 마을','물 위에 기둥을 세운 움막')],
  [('n_plant','땅과 식물(뼈대)',['꼬리 갈대','초록 웅덩이','뿌리로 선 늪나무','이끼 통나무','이끼 둔덕','널빤지 길']),('n_liz','리자드맨',['리자드맨 움막','알 둥지','물고기 말리는 대','도마뱀 머리 기둥','갈대배','창과 등딱지 방패'])])]),
('4_강어귀와_비탈길',[
 ('칠흑의 강어귀','남쪽 · 망자의 땅에서 도착. 수십 갈래 얕은 도랑, 거무죽죽한 뻘과 고약한 안개',S,
  [('s1','검은 뻘','징검돌이 길을 알려 줌'),('s2','프로그맨 집터','진흙 움집과 부서진 배')],
  [('s_mud','뻘(뼈대)',['검은 도랑','썩은 검은 갈대','뻘에 선 죽은 나무','떠내려온 나무','큰 물고기 뼈','뻘 징검돌']),('s_frog','프로그맨',['진흙 움집','작살과 그물','프로그맨 알','부서진 배','부레 등불','통발'])]),
 ('황혼의 비탈길','서쪽 · 바위사막에서 도착. 3층에서 유일하게 지는 빛이 있는 길고 완만한 비탈(원작엔 이름만 있어 새로 지음)',Wc,
  [('w1','비탈','낮은 돌담이 층층이, 휜 나무'),('w2','순례자의 옛길','돌탑과 촛불 기둥이 숲까지 이어짐')],
  [('w_land','비탈(뼈대)',['층진 바위턱','낮은 돌담','바람에 휜 나무','마른 풀','둥근 바위','흙 계단']),('w_pil','순례자가 남긴 것',['돌탑','빈 기도집','꽂아 둔 지팡이','촛불 돌기둥','쉬어 가는 돌의자','종 달린 기둥'])])]),
('5_조각사원과_군락지',[
 ('조각 사원','북동쪽 · 무너진 거대한 석조 신전. 석상은 전부 목이 부러져 있음(원작)',T,
  [('t1','무너진 본전','거대한 기둥 두 줄과 떨어진 돔'),('t2','석상 마당','머리 없는 석상들이 늘어선 곳')],
  [('t_ruin','신전 잔해(뼈대)',['쓰러진 거대 기둥','아치문 벽','끊긴 계단','무너진 돔','금 간 돌바닥','돌덩이 더미']),('t_statue','목 부러진 석상',['기도하는 석상','기사 석상','무릎 꿇은 석상','쓰러진 석상','부러진 머리들','발만 남은 받침대'])]),
 ('오크 군락지','남동쪽 · 3층에서 몬스터가 제일 많은 곳. 가운데 제단에 마석 일곱을 바치면 석상이 깨어남',C,
  [('c1','군락지 문','엄니 문기둥과 큰 모닥불'),('c2','제단','껍질에 싸인 영웅 석상 셋')],
  [('c_camp','병영(뼈대)',['통나무 울타리','엄니 문기둥','가죽 천막','망루','큰 모닥불','말뚝 바리케이드']),('c_life','오크 살림',['큰 전쟁북','고기 걸이','무기 걸이','대장간 화덕','머리뼈 기둥','돌덩이 수레']),
   ('c_altar','제단',['마석 일곱 자리 제단','제물 돌상','껍질 덮인 영웅 셋','깨어나는 오크 영웅','돌 화로','마석 그릇']),
   ('note','정해 주세요',['① 은빛 홀씨(자리 2)','   한 판에 한 번 1분쯤 3층이 밝아지는 장면을 넣을지','② 마녀의 오두막 들어가는 법(자리 5·6)','   가. 빛나는 나무에 손을 대면 따로 있는 꽃밭으로(원작)','   나. 지금처럼 숲속에 오두막이 그냥 서 있기','③ 조각 사원 몬스터(자리 18)','   원작 7등급 「무명 조각상」을 넣을지, 비워 둘지'])])]),
]
def note(im,d,x,y,w,h,tt,ls,col):
    d.rounded_rectangle((x,y,x+w,y+h),14,fill=(32,29,37),outline=(70,65,78),width=2); d.text((x+34,y+26),tt,font=F(34),fill=col); q=y+92
    for t in ls:
        hd=not t.startswith((' ','·')); d.text((x+34,q+(8 if hd else 0)),t.strip() if hd else t,font=F(25,hd),fill=(240,234,222) if hd else (196,190,178)); q+=50 if hd else 42
n=1; pl=1
for bi,(name,secs) in enumerate(BOARDS):
    im=Image.new('RGB',(W,6000),BG); d=ImageDraw.Draw(im); y=14
    for si,sec in enumerate(secs):
        t,sub,col,sc,shs=sec[:5]; side=len(sec)>5
        if si: d.line((g,y-14,W-g,y-14),fill=(62,58,68),width=2)
        d.text((g,y+4),t,font=F(44),fill=col); f=F(24,False); f=f if d.textlength(sub,font=f)<W-2*g else F(21,False); d.text((g+2,y+66),sub,font=f,fill=(186,180,168)); y+=112
        for i,(k,a,b) in enumerate(sc):
            x=g+(i%2)*(cw+g)
            if k=='note': note(im,d,x,y,cw,ch,a,b,col)
            else:
                im.paste(Image.open(SRC+k+'.png').resize((cw,ch),Image.LANCZOS),(x,y)); d.text((x+4,y+ch+4),f'자리 {pl}. {a}',font=F(29),fill=(240,236,226)); d.text((x+4,y+ch+43),b,font=F(23,False),fill=(172,166,154)); pl+=1
            if not side and (i%2 or i==len(sc)-1): y+=ch+90
        for i,(k,tt,names) in enumerate(shs):
            c=(i+1 if side else i)%2; x=g+c*(sw+g)
            if k=='note': note(im,d,x,y+46,sw,sh,tt,names,col)
            else: d.text((x+2,y+2-(0 if not side else 6)),tt,font=F(28),fill=col); im.paste(lab(flat(Image.open(SRC+k+'.png')),names,n),(x,y+46-(0 if not side else 6))); n+=6
            if c or i==len(shs)-1: y+=sh+66
        y+=40
    im=im.crop((0,0,W,y-8)); im.save(OUT+f'3층_시안_{name}.jpg',quality=86); im.save(M+f'floor3_{bi+1}.jpg',quality=88); print(name,im.size)
p=Image.open('/tmp/f3/plan.png').convert('RGB'); p.save(OUT+'3층_시안_0_구성.jpg',quality=88); p.save(M+'floor3_0.jpg',quality=90); print('자리',pl-1,'소품',n-1)
