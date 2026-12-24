import cairocffi as c, math, random
W,H=2000,2240
s=c.ImageSurface(c.FORMAT_RGB24,W,H); x=c.Context(s)
def rgb(h,a=1): x.set_source_rgba(int(h[0:2],16)/255,int(h[2:4],16)/255,int(h[4:6],16)/255,a)
def text(t,a,b,z,col='e9e4d8',bold=False,al='l',halo=False):
    x.select_font_face('Noto Sans CJK KR',c.FONT_SLANT_NORMAL,c.FONT_WEIGHT_BOLD if bold else c.FONT_WEIGHT_NORMAL); x.set_font_size(z); w=x.text_extents(t)[4]
    if al=='c': a-=w/2
    if al=='r': a-=w
    if halo:
        x.move_to(a,b); x.text_path(t); rgb('0c0b0e',.9); x.set_line_width(z*.28); x.set_line_join(c.LINE_JOIN_ROUND); x.stroke()
    rgb(col); x.move_to(a,b); x.show_text(t)
def circ(a,b,r,col,al=1): x.new_path(); rgb(col,al); x.arc(a,b,r,0,7); x.fill()
def box(a,b,w,h,col,al=1): rgb(col,al); x.rectangle(a,b,w,h); x.fill()
def ring(a,b,r,col,w=3,dash=None):
    rgb(col); x.set_line_width(w); x.set_dash(dash or []); x.new_path(); x.arc(a,b,r,0,7); x.stroke(); x.set_dash([])
def portal(a,b,col,t,dy=-26): circ(a,b,15,'0c0b0e'); ring(a,b,13,col,6); text(t,a,b+dy,24,col,True,'c',True)
rgb('17151a'); x.paint()
text('2층 네 지역 — 구성 시안',50,78,46,bold=True)
text('위에서 본 그림(한 판의 예). 자리는 들어갈 때마다 바뀝니다. 네 지역은 서로 이어지지 않고, 1층 포탈 방향마다 하나씩.',50,122,25,'a8a296')
PW,PH=930,830
def panel(i): return 50+(i%2)*(PW+40),165+(i//2)*(PH+230)
def head(px,py,t,sub,l1,l2):
    text(t,px,py+PH+48,34,'f0ece2',True); text(sub,px+0,py+PH+88,24,'b9b3a6'); text(l1,px,py+PH+124,24,'9fd0ff'); text(l2,px,py+PH+158,24,'9fd0ff')
R=random.Random(7)
# ---------- 고블린 숲
px,py=panel(0); box(px,py,PW,PH,'0c0f0e'); S=PH/680; cx,cy=px+PW/2,py+PH/2
box(cx-300*S,cy-300*S,600*S,600*S,'1f2a24'); box(cx-210*S,cy-210*S,420*S,420*S,'2c3b31')
holes=[(-120,-150),(150,-120),(-190,60),(180,90),(60,190),(-90,200),(-40,-240),(230,-20)]
st=[(-260,-170),(-60,-272),(170,-265),(268,-90),(262,170),(90,268),(-130,270),(-268,90)]
hob=[(-235,-250),(255,-215),(230,240)]
def free(u,v): return math.hypot(u,v)>52 and all(math.hypot(u-a,v-b)>26 for a,b in holes+st+hob)
g=25
for i in range(-12,13):
    for j in range(-12,13):
        u,v=i*g+R.uniform(-8,8),j*g+R.uniform(-8,8)
        if abs(u)<296 and abs(v)<296 and free(u,v) and R.random()<.62:
            r=R.uniform(8,13)*S; circ(cx+u*S,cy+v*S,r,'3f5a45' if max(abs(u),abs(v))<210 else '2f4536'); circ(cx+u*S,cy+v*S,r*.28,'221c16')
for _ in range(120):
    u,v=R.uniform(-290,290),R.uniform(-290,290)
    if math.hypot(u,v)>60: rgb('c98a5a',.9); a,b=cx+u*S,cy+v*S; x.set_line_width(2.4); x.move_to(a-5,b-5); x.line_to(a+5,b+5); x.move_to(a+5,b-5); x.line_to(a-5,b+5); x.stroke()
circ(cx,cy,42*S,'5b5a44'); portal(cx,cy+6,'6db4ff','도착 빈터',-30)
for u,v in holes: circ(cx+u*S,cy+v*S,13,'0a0a0a'); ring(cx+u*S,cy+v*S,13,'9bd05a',4)
for k,(u,v) in enumerate(st):
    box(cx+u*S-8,cy+v*S-13,16,26,'8fa0ad'); 
    if k==4: ring(cx+u*S,cy+v*S,22,'6db4ff',5); text('진짜 비석 하나',cx+u*S-28,cy+v*S+8,23,'6db4ff',True,'r',True)
for u,v in hob: circ(cx+u*S,cy+v*S,15,'c7503c'); 
text('홉고블린',cx+hob[0][0]*S+24,cy+hob[0][1]*S+8,23,'ff9a86',True,'l',True); text('바깥쪽은 더 어두움',cx,py+PH-22,23,'8d978f',False,'c',True)
head(px,py,'북 · 고블린 숲','× 쇠 덫   ○ 고블린 굴 8   ■ 비석 8(하나만 진짜)','크기 600 그대로. 나무 간격 12 → 25로 듬성하게,','대신 나무 하나를 크게(지금은 빽빽해서 답답함)')
# ---------- 짐승의 소굴
px,py=panel(1); box(px,py,PW,PH,'0f0c0b'); C,RW=11,10; cell=PW/C*0.92; ox=px+(PW-cell*C)/2; oy=py+(PH-cell*RW)/2+16
R=random.Random(11); links={(i,j):set() for i in range(C) for j in range(RW)}; seen={(0,5)}; stk=[(0,5)]
while stk:
    i,j=stk[-1]; n=[(i+a,j+b) for a,b in ((1,0),(-1,0),(0,1),(0,-1)) if (i+a,j+b) in links and (i+a,j+b) not in seen]
    if not n: stk.pop(); continue
    q=R.choice(n); links[(i,j)].add(q); links[q].add((i,j)); seen.add(q); stk.append(q)
for _ in range(16):
    i,j=R.randrange(C-1),R.randrange(RW); links[(i,j)].add((i+1,j)); links[(i+1,j)].add((i,j))
P=lambda i,j:(ox+(i+.5)*cell,oy+(j+.5)*cell)
box(ox,oy,cell*C*.6,cell*RW,'4a2a20'); box(ox+cell*C*.6,oy,cell*C*.4,cell*RW,'1a1719')
x.set_line_cap(c.LINE_CAP_ROUND); x.set_line_width(cell*.47)
for a in links:
    for b in links[a]:
        if a<b: rgb('9a6a4e' if (a[0]+b[0])/2<C*.6 else '5c5257'); x.move_to(*P(*a)); x.line_to(*P(*b)); x.stroke()
dead=[a for a in links if len(links[a])==1 and a not in ((0,5),(10,4))]
for k,a in enumerate(dead[:10]):
    X,Y=P(*a); circ(X,Y,17,'0a0a0a'); ring(X,Y,17,'e8b45a',4)
cells=[a for a in links if len(links[a])>1 and a not in ((0,5),(10,4),(1,5))]; R.shuffle(cells)
for a in cells[:16]: X,Y=P(*a); circ(X+R.uniform(-8,8),Y+R.uniform(-8,8),9,'6e5b3c')
for a in cells[16:24]: X,Y=P(*a); circ(X,Y,11,'140e0a'); ring(X,Y,11,'c98a5a',3)
portal(*P(0,5),'6db4ff','도착'); portal(*P(10,4),'6db4ff','3층')
text('붉은 절벽 · 9등급',ox+cell*3.2,oy-14,24,'ffb59a',True,'c',True); text('검은 절벽 · 8등급',ox+cell*8.8,oy-14,24,'c9c2d6',True,'c',True)
head(px,py,'동 · 짐승의 소굴','● 짐승 굴(막다른 길)   • 쓰레기 더미   ◦ 밑에 구덩이','길 폭 14 → 28, 칸 40 → 60, 전체 640×560 → 660×600','(지금은 카메라가 벽에 끼는 폭) · 절벽 높이는 그대로 64')
# ---------- 망자의 땅
px,py=panel(2); box(px,py,PW,PH,'0b0b0d'); S=PH/840; cx=px+PW/2; R=random.Random(5)
X=lambda u:cx+u*S
Y=lambda v:py+PH/2+v*S
box(X(-260),Y(-400),520*S,800*S,'1d1a1f'); box(X(-260),Y(-400),520*S,440*S*.98,'35353b')
for _ in range(60): u,v=R.uniform(-250,250),R.uniform(60,390); rgb('0c0b0f',.8); x.new_path(); x.save(); x.translate(X(u),Y(v)); x.scale(1,.55); x.arc(0,0,R.uniform(8,22),0,7); x.restore(); x.fill()
for _ in range(34): u,v=R.uniform(-250,250),R.uniform(-390,20); circ(X(u),Y(v),R.uniform(6,13),'47474f')
def ruin(u,v,w,h,a):
    x.save(); x.translate(X(u),Y(v)); x.rotate(a); rgb('8b8a90'); x.set_line_width(7); x.set_line_cap(c.LINE_CAP_BUTT); w*=S; h*=S
    x.move_to(-w/2,h/2); x.line_to(-w/2,-h/2); x.line_to(w/2,-h/2); x.stroke(); x.move_to(w/2,-h/6); x.line_to(w/2,h/2); x.stroke(); x.restore()
for u,v,w,h,a in ((-150,250,60,46,.2),(-70,215,46,40,-.3),(-165,180,50,40,.1),(-95,290,42,36,.5),(120,120,54,42,-.2),(170,330,44,36,.3),(-180,-40,56,44,.4),(150,-180,60,46,-.4),(-120,-250,50,40,.2),(40,-60,46,36,.1)): ruin(u,v,w,h,a)
for i in range(6):
    for j in range(4):
        if R.random()<.85: box(X(95+i*22)+R.uniform(-3,3),Y(215+j*20)+R.uniform(-3,3),8,13,'b9b6c0')
text('묘지',X(150),Y(205),25,'d9d2ea',True,'c',True); text('무너진 마을',X(-120),Y(148),25,'d9d2ea',True,'c',True)
box(X(-10),Y(-215),20,26,'c9c6d2'); text('목 없는 기마상',X(0),Y(-232),25,'d9d2ea',True,'c',True)
for u,v in ((60,90),(170,-20),(-210,330),(60,-310)): circ(X(u),Y(v),10,'b7a4ff'); ring(X(u),Y(v),17,'b7a4ff',2)
text('밴시',X(170)+24,Y(-20)+8,22,'c9bcff',False,'l',True)
rgb('6b6672'); x.set_line_width(3); x.set_dash([12,10]); x.move_to(X(-260),Y(38)); x.line_to(X(260),Y(38)); x.stroke(); x.set_dash([])
text('▲ 단단한 돌바닥 · 8등급',X(-250),Y(26),22,'a9a5b2',False,'l',True); text('▼ 질척한 검은 흙 · 9등급',X(-250),Y(66),22,'a9a5b2',False,'l',True)
portal(X(0),Y(360),'6db4ff','도착'); portal(X(0),Y(-372),'6db4ff','3층',46)
head(px,py,'남 · 망자의 땅','북쪽으로만 가면 3층. 덫 없음, 2층에서 제일 어두움','크기 520×800 그대로. 잔해 26개를 흩뿌리지 않고','「무너진 마을 · 묘지 · 기마상」 장면으로 모음')
# ---------- 바위사막
px,py=panel(3); box(px,py,PW,PH,'0d0b09'); S=PW/740; cy=py+PH/2; cx=px+PW/2; R=random.Random(9)
X=lambda u:cx+u*S
Y=lambda v:cy+v*S
box(X(-340),Y(-280),680*S,560*S,'6a5136')
for k in range(26):
    v=-270+k*21.5; rgb('7b6042',.8); x.set_line_width(2.5); x.move_to(X(-335),Y(v)); 
    for u in range(-335,336,40): x.curve_to(X(u+13),Y(v-5),X(u+27),Y(v+5),X(min(335,u+40)),Y(v))
    x.stroke()
circ(X(0),Y(60),90*S,'8f7146'); ring(X(0),Y(60),90*S,'c9a56a',3,[10,8])
for a in range(4): t=a*1.7; circ(X(math.cos(t)*48),Y(60+math.sin(t)*48),17,'2a1f12'); ring(X(math.cos(t)*48),Y(60+math.sin(t)*48),17,'e8b45a',3)
text('모래 바다 · 샌드웜',X(0),Y(60)+90*S+30,25,'ffe0a8',True,'c',True)
def rock(u,v,r):
    n=9; pts=[(X(u)+math.cos(i/n*6.283)*r*S*R.uniform(.75,1.1),Y(v)+math.sin(i/n*6.283)*r*S*R.uniform(.75,1.1)) for i in range(n)]
    rgb('17141a'); x.move_to(*pts[0]); [x.line_to(*p) for p in pts[1:]]; x.close_path(); x.fill()
for u,v,r in ((-300,-220,34),(-230,-250,24),(-160,-190,30),(-60,-230,26),(60,-215,34),(170,-240,28),(290,-190,30),(300,200,32),(215,240,26),(130,205,22),(-130,235,32),(-250,215,28),(-320,120,24),(110,-110,18),(-110,-70,20),(250,-60,18)): rock(u,v,r)
def wall(u,v,a,w=34):
    x.save(); x.translate(X(u),Y(v)); x.rotate(a); rgb('c7a878'); x.set_line_width(8); x.move_to(-w,0); x.line_to(w*.4,0); x.stroke(); circ(w*.75,0,6,'c7a878'); x.restore()
for u,v,a in ((280,60,.3),(230,20,1.2),(255,110,-.4),(190,70,.1),(180,-150,.6),(-30,-140,.2)): wall(u,v,a)
text('묻힌 유적',X(240),Y(158),25,'ffe0a8',True,'c',True)
for i in range(10): t=i/10*6.283; box(X(-215+math.cos(t)*52)-7,Y(20+math.sin(t)*52)-11,14,22,'17141a')
circ(X(-215),Y(20),13,'8d8790'); text('거석 둘레돌',X(-215),Y(98),25,'ffe0a8',True,'c',True)
path=[(320,0),(270,-20),(210,-50),(150,-60),(95,-50),(40,-65),(-20,-70),(-80,-20),(-140,-50),(-200,-60),(-260,-30),(-318,0)]
for u,v in path[1:-1]: circ(X(u),Y(v),17,'ff9a3c',.28); circ(X(u),Y(v),6,'ffc36a')
portal(X(322),Y(0),'6db4ff','도착'); portal(X(-322),Y(0),'6db4ff','3층')
text('횃불 줄이 길을 알려 줌',X(40),Y(-88),24,'ffc36a',True,'c',True)
head(px,py,'서 · 바위사막(검은 바위 사막)','● 횃불   ◯ 샌드웜 구멍   검은 덩어리 = 바위산','크기 680×560 그대로. 빛은 횃불뿐이라 횃불 줄로','길을 안내하고, 바위산은 지금보다 크게 덩어리로')
s.write_to_png('plan.png')
