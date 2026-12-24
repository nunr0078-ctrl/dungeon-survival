# 3층 구성 시안(위에서 본 지도). 자리·크기는 Config/Floor3 의 FIELDS·ARRIVALS·MOUNTAINS 를 그대로 옮긴 것, 강·첨탑·빛나는 나무만 새 제안
import cairocffi as c, math, random, sys
OUT=sys.argv[1] if len(sys.argv)>1 else '/tmp/f3/plan.png'
W,H=2000,2340; S=.8; X0,Y0=1000,1070
s=c.ImageSurface(c.FORMAT_RGB24,W,H); x=c.Context(s)
def rgb(h,a=1): x.set_source_rgba(int(h[0:2],16)/255,int(h[2:4],16)/255,int(h[4:6],16)/255,a)
def text(t,a,b,z,col='e9e4d8',bold=False,al='l',halo=False):
    x.select_font_face('Noto Sans CJK KR',c.FONT_SLANT_NORMAL,c.FONT_WEIGHT_BOLD if bold else c.FONT_WEIGHT_NORMAL); x.set_font_size(z); w=x.text_extents(t)[4]
    if al=='c': a-=w/2
    if al=='r': a-=w
    if halo:
        x.move_to(a,b); x.text_path(t); rgb('0c0b0e',.88); x.set_line_width(z*.3); x.set_line_join(c.LINE_JOIN_ROUND); x.stroke()
    rgb(col); x.move_to(a,b); x.show_text(t)
X=lambda u:X0+u*S
Y=lambda v:Y0+v*S
def circ(u,v,r,col,al=1): x.new_path(); rgb(col,al); x.arc(X(u),Y(v),r*S,0,7); x.fill()
def ring(u,v,r,col,w=3,dash=None,al=1): rgb(col,al); x.set_line_width(w); x.set_dash(dash or []); x.new_path(); x.arc(X(u),Y(v),r*S,0,7); x.stroke(); x.set_dash([])
def blob(u,v,r,col,seed,wob=.05,al=1,line=None):
    R=random.Random(seed); ph=[R.uniform(0,6.28) for _ in range(5)]; n=90; pts=[]
    for i in range(n):
        t=i/n*6.2832; k=1+wob*(math.sin(3*t+ph[0])*.5+math.sin(5*t+ph[1])*.35+math.sin(9*t+ph[2])*.25)
        pts.append((X(u+math.cos(t)*r*k),Y(v+math.sin(t)*r*k)))
    x.new_path(); x.move_to(*pts[0]); [x.line_to(*p) for p in pts[1:]]; x.close_path(); rgb(col,al); x.fill_preserve()
    if line: rgb(line[0]); x.set_line_width(line[1]); x.stroke()
    else: x.new_path()
def poly(pts,col,al=1): x.new_path(); x.move_to(*pts[0]); [x.line_to(*p) for p in pts[1:]]; x.close_path(); rgb(col,al); x.fill()
def curve(pts,col,w,al=1,dash=None):
    x.new_path(); x.set_line_width(w); x.set_line_cap(c.LINE_CAP_ROUND if not dash else c.LINE_CAP_BUTT); x.set_line_join(c.LINE_JOIN_ROUND); rgb(col,al); x.set_dash(dash or [])
    P=[(X(a),Y(b)) for a,b in pts]; P=[P[0]]+P+[P[-1]]; x.move_to(*P[1])
    for i in range(1,len(P)-2):
        a,b,d,e=P[i-1],P[i],P[i+1],P[i+2]; x.curve_to(b[0]+(d[0]-a[0])/6,b[1]+(d[1]-a[1])/6,d[0]-(e[0]-b[0])/6,d[1]-(e[1]-b[1])/6,d[0],d[1])
    x.stroke(); x.set_dash([])
rgb('17151a'); x.paint()
text('3층 순례자의 길 — 구성 시안',60,82,48,bold=True)
text('위에서 본 지도. 2층 네 지역이 전부 여기로 모이는 「한 장짜리 큰 층」(원작 그대로). 들어온 문에 따라 시작 자리가 다름',60,128,26,'a8a296')
x.save(); x.rectangle(100,170,1800,1800); x.clip(); rgb('0d0c11'); x.paint()
R=random.Random(4)
# 둘레 바위산
def peak(u,v,r):
    a,b,q=X(u),Y(v),r*S; poly([(a-q,b+q*.55),(a-q*.12,b-q*.8),(a+q*.2,b-q*.62),(a+q,b+q*.55)],'25242c'); poly([(a-q*.12,b-q*.8),(a+q*.2,b-q*.62),(a+q*.32,b+q*.55),(a-q*.02,b+q*.55)],'34323d')
blob(0,0,1062,'2b2a2f',3,.02)
for u,v in ((-760,-700),(-760,700)): blob(u,v,400,'1d1c22',int(abs(v))+5,.08)
P=[]
for k in range(74):
    t=k/74*6.283; P.append((math.cos(t)*(1090+R.uniform(-16,26)),math.sin(t)*(1090+R.uniform(-16,26)),R.uniform(50,84)))
for u,v in ((-760,-700),(-760,700)):
    for _ in range(44):
        t,q=R.uniform(0,6.28),math.sqrt(R.random())*330; P.append((u+math.cos(t)*q,v+math.sin(t)*q,R.uniform(44,86)))
for p in sorted(P,key=lambda p:p[1]): peak(*p)
# 습지
blob(0,-770,330,'2c4632',11,.06)
for _ in range(34):
    t,q=R.uniform(0,6.28),math.sqrt(R.random())*290; u,v=math.cos(t)*q,-770+math.sin(t)*q
    if abs(u)>34: x.save(); x.translate(X(u),Y(v)); x.scale(1,.7); x.new_path(); x.arc(0,0,R.uniform(14,30),0,7); rgb('3f7d66'); x.fill_preserve(); rgb('6fae86',.7); x.set_line_width(2.5); x.stroke(); x.restore()
for _ in range(110):
    t,q=R.uniform(0,6.28),math.sqrt(R.random())*312; u,v=math.cos(t)*q,-770+math.sin(t)*q
    if abs(u)>26: rgb('86b45c',.85); x.set_line_width(2.4); x.move_to(X(u),Y(v)); x.line_to(X(u)-3,Y(v)-10); x.move_to(X(u)+4,Y(v)); x.line_to(X(u)+7,Y(v)-9); x.stroke()
# 비탈길(서쪽으로 갈수록 밝고 높게)
x.save(); x.new_path(); x.arc(X(-800),Y(0),318*S,0,7); x.clip()
cols=['8d7f72','81746a','756961','6a5f58','5e554f','544c47','4a4440']
for i,cc in enumerate(cols): rgb(cc); x.rectangle(X(-1130+i*98),Y(-340),98*S+1,680*S); x.fill()
for i in range(1,7): curve([(-1130+i*98+R.uniform(-10,10),-340+j*68) for j in range(11)],'2f2a28',6)
x.restore()
for u,v in ((-960,-150),(-900,170),(-760,-190),(-700,150),(-1020,60)): circ(u,v,9,'2a2420'); curve([(u,v),(u+16,v-20)],'2a2420',5)
for i in range(9):
    for sgn in (-1,1): circ(-1000+i*50,sgn*24,5,'d8cdbb')
# 갈대밭
blob(-430,0,186,'85785a',21,.04)
for _ in range(330):
    t,q=R.uniform(0,6.28),math.sqrt(R.random())*172; u,v=-430+math.cos(t)*q,math.sin(t)*q; rgb('cdbf96',.8); x.set_line_width(2); x.move_to(X(u),Y(v)+4); x.line_to(X(u)+2,Y(v)-6); x.stroke()
# 사원
blob(560,-580,238,'5d5d63',31,.05)
for i in range(-5,6):
    for j in (-1,1):
        if R.random()<.86: circ(560+i*30,-580+j*34,8.5,'e6e2d8')
for _ in range(26):
    t,q=R.uniform(0,6.28),R.uniform(95,205); u,v=560+math.cos(t)*q,-580+math.sin(t)*q; a,b=X(u),Y(v); rgb('c9c6be'); x.rectangle(a-4,b-4,8,12); x.fill()
for _ in range(12):
    t,q=R.uniform(0,6.28),R.uniform(120,215); u,v=560+math.cos(t)*q,-580+math.sin(t)*q; x.save(); x.translate(X(u),Y(v)); x.rotate(R.uniform(0,3)); rgb('a3a09a'); x.rectangle(-15,-4,30,8); x.fill(); x.restore()
# 군락지
blob(590,590,250,'4a3426',41,.05)
g=[math.atan2(b-590,a-590) for a,b in ((0,0),(790,0),(0,780),(1060,1060))]
for k in range(150):
    t=k/150*6.283
    if min(abs((t-q+math.pi)%(2*math.pi)-math.pi) for q in g)>.1: circ(590+math.cos(t)*205,590+math.sin(t)*205,5.4,'a77c50')
for k in range(16):
    t=k/16*6.283+.2; q=R.uniform(112,172); a,b=X(590+math.cos(t)*q),Y(590+math.sin(t)*q); poly([(a-15,b+10),(a,b-15),(a+15,b+10)],'8a6242'); poly([(a-4,b+10),(a,b-2),(a+4,b+10)],'2a1c12')
for k in range(9):
    t=k/9*6.283; q=R.uniform(70,150); circ(590+math.cos(t)*q,590+math.sin(t)*q,20,'ff8a3c',.25); circ(590+math.cos(t)*q,590+math.sin(t)*q,7,'ffc36a')
circ(590,590,34,'7d7468'); ring(590,590,34,'d9cbb2',3)
for q in (-18,0,18): x.rectangle(X(590+q)-5,Y(590-46)-10,10,20); rgb('e0d3bb'); x.fill()
# 언덕
blob(796,8,316,'15161b',51,.035); blob(790,0,304,'5a6170',51,.035,1,('9aa4b6',4))
for d in ((-1,0),(-.3212,.947),(-.3687,-.9296)):
    u,v=790+d[0]*298,d[1]*298; n=(-d[1],d[0]); pts=[]
    for q,wd in ((0,26),(1,20)): pts.append((X(u+d[0]*150*q+n[0]*wd),Y(v+d[1]*150*q+n[1]*wd)))
    for q,wd in ((1,-20),(0,-26)): pts.append((X(u+d[0]*150*q+n[0]*wd),Y(v+d[1]*150*q+n[1]*wd)))
    poly(pts,'6f7788')
    for q in range(1,8): 
        a,b=u+d[0]*q*19,v+d[1]*q*19; rgb('3f4551'); x.set_line_width(3); x.move_to(X(a+n[0]*20),Y(b+n[1]*20)); x.line_to(X(a-n[0]*20),Y(b-n[1]*20)); x.stroke()
for _ in range(15):
    t,q=R.uniform(0,6.28),R.uniform(90,265); u,v=790+math.cos(t)*q,math.sin(t)*q
    if abs(v)<40: continue
    for _ in range(4):
        a,b,r=X(u)+R.uniform(-13,13),Y(v)+R.uniform(-11,11),R.uniform(6,10); poly([(a+math.cos(k*1.047)*r,b+math.sin(k*1.047)*r) for k in range(6)],R.choice(['aeb8c8','8791a2','767f8f']))
# 강어귀
blob(0,780,330,'1a191b',61,.06,1,('38352f',3))
x.save(); x.new_path(); x.arc(X(0),Y(780),318*S,0,7); x.clip()
for k in range(26):
    a=-280+k*22; curve([(a+R.uniform(-14,14)+math.sin(k+j*.9)*16,470+j*66) for j in range(10)],'4d6468',R.uniform(3,7),.85)
x.save(); x.translate(X(-170),Y(925)); x.scale(1,.72); x.new_path(); x.arc(0,0,97*S,0,7); rgb('0b0d0f'); x.fill_preserve(); rgb('5d777b'); x.set_line_width(4); x.stroke(); x.restore(); x.restore()
for u,v in ((-262,838),(-92,1010),(-60,955)): circ(u,v,15,'5a4a38'); circ(u+4,v+4,5,'0c0b0a')
# 길
for pts in (((0,-990),(0,-300)),((1000,0),(492,0)),((342,0),(276,0)),((150,965),(100,800),(60,640),(0,280)),((-1000,0),(-276,0))): curve(list(pts),'b7a684',13,.55)
# 강
riv=[(95,-470),(100,-370),(150,-285),(225,-215),(288,-108),(308,0),(288,108),(225,215),(150,290),(118,385),(95,480),(15,650),(-60,770),(-125,868)]
curve(riv,'1b3850',36); curve(riv,'3f86b8',27); curve(riv,'8fc7e6',4,.7)
# 숲
blob(0,0,268,'2a1e36',71,.03,1,('6d5590',3))
for i in range(-11,12):
    for j in range(-11,12):
        u,v=i*25+R.uniform(-7,7),j*25+R.uniform(-7,7); q=math.hypot(u,v)
        if 52<q<250 and R.random()<.8 and not (abs(u)<16 or abs(v)<16):
            circ(u,v,R.uniform(9,13),'4b3a63'); circ(u,v,4,'c3a6ff' if R.random()<.28 else '1a1222')
for a in ((0,-262),(0,262),(-262,0),(262,0)):
    curve([a,(a[0]*.2,a[1]*.2)],'9d86c4',5,.55,[10,9])
circ(0,0,44,'4a4152'); x.rectangle(X(0)-23,Y(0)-23,46,46); rgb('0b0a0e'); x.fill_preserve(); rgb('d3c4ff'); x.set_line_width(5); x.stroke()
for a,b in ((-1,-1),(1,-1),(1,1),(-1,1)): x.rectangle(X(0)+a*23-8,Y(0)+b*23-8,16,16); rgb('8f7fc0'); x.fill()
circ(0,40,13,'0c0b0e'); ring(0,40,11,'6db4ff',6)
circ(-128,-118,34,'c3a6ff',.28); circ(-128,-118,17,'efe6ff')
# 다리
for t in (0,-.78,.78):
    u,v=math.cos(t)*308,math.sin(t)*308; x.save(); x.translate(X(u),Y(v)); x.rotate(t); rgb('c9bfae'); x.rectangle(-25,-11,50,22); x.fill(); rgb('5a5248'); x.set_line_width(2.5)
    for q in range(-2,3): x.move_to(q*10,-11); x.line_to(q*10,11)
    x.stroke(); x.restore()
for q in range(-3,4): circ(72+q*13,548+q*4,6.5,'c9bfae')
text('징검돌',X(118),Y(560),22,'efe6d4',True,'l',True)
def portal(u,v,t,dx=0,dy=-30,al='c'): circ(u,v,20,'0c0b0e'); ring(u,v,17,'6db4ff',8); text(t,X(u)+dx,Y(v)+dy,25,'9fd0ff',True,al,True)
portal(0,-990,'도착 · 고블린 숲에서',30,8,'l'); portal(1000,0,'짐승의 소굴에서',-4,48); portal(150,965,'도착 · 망자의 땅에서',30,8,'l'); portal(-1000,0,'바위사막에서',4,48)
def name(t,sub,u,v,col='ffffff'): text(t,X(u),Y(v),34,col,True,'c',True); text(sub,X(u),Y(v)+31,23,'d8d2c4',False,'c',True)
name('녹빛꼬리 습지','리자드맨 · 8등급',0,-700,'b8e89a'); name('조각 사원','머리 부러진 석상 · 지금은 몬스터 없음',560,-690,'f0ece2'); name('강철바위 언덕','높이 44 · 웜스톤 · 아이언팔콘 · 수호병',800,-120,'d3deef')
name('오크 군락지','몬스터가 제일 많은 곳 · 7~8등급',590,455,'ffb98a'); name('칠흑의 강어귀','수십 갈래 도랑 · 프로그맨',-20,725,'b9c9a4'); name('황혼의 비탈길','지는 빛 · 몬스터 없음',-815,-215,'ffcf9a'); name('가시갈대 밭','어깨까지 오는 갈대 · 평평',-445,-95,'fff0c0')
text('마녀의 숲',X(0),Y(134),38,'d9c4ff',True,'c',True); text('짙은 안개 · 카니바로 · 하프 트롤',X(0),Y(134)+31,23,'cdbdf0',False,'c',True)
text('첨탑 + 4층 포탈',X(0),Y(-60),27,'e6dcff',True,'c',True); text('빛나는 나무(오두막 입구)',X(-128),Y(-118)-28,23,'efe6ff',True,'c',True)
text('제단 · 영웅 석상 셋',X(590),Y(590)+58,23,'ffe0b8',True,'c',True); text('강',X(262),Y(-205)-10,27,'a9dcff',True,'l',True); text('돌다리',X(338),Y(0)-22,22,'efe6d4',True,'l',True); text('전망 자리',X(560),Y(92),22,'ffffff',True,'c',True); circ(535,60,8,'ffffff')
text('바위산',X(-770),Y(-700),28,'8d8a99',True,'c',True); text('바위산',X(-770),Y(720),28,'8d8a99',True,'c',True)
x.restore(); rgb('3a3742'); x.set_line_width(2); x.rectangle(100,170,1800,1800); x.stroke()
a,b=172,1910; rgb('e9e4d8'); x.set_line_width(4); x.move_to(a,b); x.line_to(a+200*S,b); x.stroke(); text('200칸(약 67m)',a+200*S+14,b+8,22,'c9c3b5')
a,b=1835,232; poly([(a,b-34),(a-13,b+8),(a+13,b+8)],'e9e4d8'); text('북',a,b+38,24,'e9e4d8',True,'c')
y=2032; text('원작대로 새로 넣을 것',100,y,31,'9fd0ff',True); text('지금과 달라지는 것',1040,y,31,'ffd9a0',True)
L=['1. 첨탑: 지금 높이 34 → 천장까지(약 300). 숲 밖 어디서나 보여서','    「4층은 저기」 길잡이가 됨. 숲에 들어가면 안개에 가려짐','2. 강: 습지 → 숲 동쪽 → 강어귀. 얕아서 걸어 건넘(돌다리 셋·징검돌)','3. 빛나는 나무: 손을 대면 마녀의 오두막이 열림. 자리는 계속 바뀜','4. 은빛 홀씨: 한 판에 한 번, 땅에서 홀씨 같은 빛이 떠올라','    1분쯤 3층 전체가 밝아짐']
Q=['· 마녀의 숲 나무: 간격 12 → 26, 약 1,140그루 → 300그루쯤.','   대신 한 그루를 크게(지금은 빽빽해서 답답함)','· 조각 사원: 흩어진 잔해 → 「무너진 본전 + 석상 마당」으로 모음','· 군락지: 천막·북·대장간이 있는 진짜 병영처럼','· 언덕 끝에 3층이 한눈에 보이는 전망 자리','· 전체 크기 · 도착 자리 · 몬스터 자리 · 포탈 자리는 그대로']
for i,t in enumerate(L): text(t,100,y+48+i*42,25,'d5cfc2')
for i,t in enumerate(Q): text(t,1040,y+48+i*42,25,'d5cfc2')
s.write_to_png(OUT); print(OUT)
