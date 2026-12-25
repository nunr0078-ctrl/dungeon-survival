# 4층 구성 시안: 옆에서 자른 탑 + 위에서 본 석실 + 라르카즈의 미로 지도 + 크기 표. 숫자는 새로 제안하는 크기
import cairocffi as c, math, random, sys
OUT=sys.argv[1] if len(sys.argv)>1 else '/tmp/f4/plan.png'
W,H=2000,2560
s=c.ImageSurface(c.FORMAT_RGB24,W,H); x=c.Context(s)
def rgb(h,a=1): x.set_source_rgba(int(h[0:2],16)/255,int(h[2:4],16)/255,int(h[4:6],16)/255,a)
def text(t,a,b,z,col='e9e4d8',bold=False,al='l',halo=False):
    x.select_font_face('Noto Sans CJK KR',c.FONT_SLANT_NORMAL,c.FONT_WEIGHT_BOLD if bold else c.FONT_WEIGHT_NORMAL); x.set_font_size(z); w=x.text_extents(t)[4]
    if al=='c': a-=w/2
    if al=='r': a-=w
    if halo: x.move_to(a,b); x.text_path(t); rgb('0c0b0e',.88); x.set_line_width(z*.3); x.set_line_join(c.LINE_JOIN_ROUND); x.stroke()
    rgb(col); x.move_to(a,b); x.show_text(t); return w
def rect(a,b,w,h,col,al=1): rgb(col,al); x.rectangle(a,b,w,h); x.fill()
def poly(p,col,al=1): x.new_path(); x.move_to(*p[0]); [x.line_to(*q) for q in p[1:]]; x.close_path(); rgb(col,al); x.fill()
def line(p,col,w=3,al=1,dash=None): x.new_path(); x.set_line_width(w); x.set_dash(dash or []); x.set_line_join(c.LINE_JOIN_ROUND); x.set_line_cap(c.LINE_CAP_BUTT if dash else c.LINE_CAP_ROUND); x.move_to(*p[0]); [x.line_to(*q) for q in p[1:]]; rgb(col,al); x.stroke(); x.set_dash([])
def glow(a,b,r,col,al=.6):
    g=c.RadialGradient(a,b,0,a,b,r); v=[int(col[i:i+2],16)/255 for i in (0,2,4)]; g.add_color_stop_rgba(0,*v,al); g.add_color_stop_rgba(1,*v,0); x.set_source(g); x.arc(a,b,r,0,7); x.fill()
def dot(a,b,r,col,al=1): x.new_path(); x.arc(a,b,r,0,7); rgb(col,al); x.fill()
def man(a,b,z=1,col='efe7d6'): dot(a,b-15*z,3.6*z,col); poly([(a-4*z,b),(a-3.4*z,b-11*z),(a+3.4*z,b-11*z),(a+4*z,b)],col)
def flame(a,b,z=1,col='7fd8ff'): glow(a,b-6*z,30*z,col,.55); poly([(a-4*z,b),(a-5*z,b-6*z),(a,b-17*z),(a+5*z,b-6*z),(a+4*z,b)],'cdf2ff')
def sym(k,a,b,z,col):
    rgb(col); x.set_line_width(max(2,z*.16)); x.set_line_cap(c.LINE_CAP_ROUND); x.set_line_join(c.LINE_JOIN_ROUND); x.new_path()
    if k=='sword':  # 끝이 뾰족한 칼날 · 손막이 · 자루 · 자루 끝(십자가로 안 보이게)
        x.move_to(a,b-z*1.15); x.line_to(a+z*.2,b-z*.8); x.line_to(a+z*.2,b+z*.34); x.line_to(a-z*.2,b+z*.34); x.line_to(a-z*.2,b-z*.8); x.close_path(); x.fill()
        x.move_to(a-z*.55,b+z*.42); x.line_to(a+z*.55,b+z*.42); x.move_to(a,b+z*.45); x.line_to(a,b+z*.9); x.stroke(); x.arc(a,b+z*1.02,z*.17,0,7); x.fill(); return
    if k=='eye': x.move_to(a-z,b); x.curve_to(a-z*.4,b-z*.75,a+z*.4,b-z*.75,a+z,b); x.curve_to(a+z*.4,b+z*.75,a-z*.4,b+z*.75,a-z,b); x.stroke(); x.arc(a,b,z*.27,0,7)
    if k=='glass': x.move_to(a-z*.6,b-z); x.line_to(a+z*.6,b-z); x.line_to(a-z*.6,b+z); x.line_to(a+z*.6,b+z); x.close_path()
    if k=='wheel':
        x.arc(a,b,z*.9,0,7); x.stroke()
        for i in range(3): t=i*math.pi/3; x.move_to(a-math.cos(t)*z*.9,b-math.sin(t)*z*.9); x.line_to(a+math.cos(t)*z*.9,b+math.sin(t)*z*.9)
    x.stroke()
KC={'sword':'f08a58','eye':'8fc4ff','glass':'f0cf7c','wheel':'c39bff'}
rgb('17151a'); x.paint()
text('4층 천공의 탑 — 구성 시안',60,82,48,bold=True)
text('옆에서 자른 탑. 단계 하나가 방 하나. 시련을 넘기면 닫힌 문 셋이 열리고, 고른 문의 계단으로 위 단계에 올라감(원작 그대로)',60,128,26,'a8a296')
R=random.Random(7)
# ───────── 탑 단면
TX0,TX1=300,900; WALL=46; BOT=1880
x.save(); x.rectangle(60,170,1130,1810); x.clip(); rgb('0f0e13'); x.paint()
for _ in range(240): dot(R.uniform(60,1190),R.uniform(170,520)**1,R.uniform(.6,1.8),'cfd6ea',R.uniform(.15,.7))
g=c.LinearGradient(0,1150,0,1950); g.add_color_stop_rgba(0,.35,.22,.5,0); g.add_color_stop_rgba(1,.35,.22,.5,.55); x.set_source(g); x.rectangle(60,1150,1130,820); x.fill()
for k in range(34):
    a=60+k*34+R.uniform(-8,8); b=1944+R.uniform(-8,10); h=R.uniform(26,64); line([(a,b),(a+R.uniform(-5,5),b-h*.55)],'1b1622',7); [line([(a,b-h*.5),(a+math.cos(t)*h*.5,b-h*.5+math.sin(t)*h*.5)],'1b1622',3) for t in (-2.5,-2,-1.4,-.9,-.5)]
rect(60,1932,1130,60,'14111a')
LV=[('low',128)]*3+[('mid',158)]*3+[('high',146)]*3+[('top',250)]
y=BOT; levels=[]
for k,h in LV: levels.append((k,y,h)); y-=h
TOP=y
# 바깥 벽(큰 돌)
rect(TX0-WALL,TOP-34,TX1-TX0+WALL*2,BOT-TOP+34+52,'33343c')
for r in range(int((BOT-TOP+86)/26)):
    b=TOP-34+r*26; line([(TX0-WALL,b),(TX1+WALL,b)],'26272e',2)
    for k in range(18):
        a=TX0-WALL+k*46+(23 if r%2 else 0)
        if a<TX1+WALL: line([(a,b),(a,b+26)],'26272e',2)
for a in (TX0-WALL-22,TX1+WALL): rect(a,TOP-70,22,BOT-TOP+122,'2a2b32'); rect(a-6,TOP-84,34,18,'3b3c45')
poly([(560,BOT+52),(560,BOT+6),(640,BOT+6),(640,BOT+52)],'0b0a0e'); text('3층 첨탑 돌문',600,BOT+84,22,'cbb7ff',True,'c',True)
for i,(k,yb,h) in enumerate(levels):
    yt=yb-h+16; stage=i+1; X0,X1=TX0,TX1
    base={'low':'20232b','mid':'1c2028','high':'343a45','top':'1a1f2c'}[k]
    if k=='top':
        x.new_path(); x.move_to(X0,yb); x.line_to(X0,yt+90); x.curve_to(X0+30,yt+10,X0+170,yt-2,X0+230,yt); x.line_to(X1-230,yt); x.curve_to(X1-170,yt-2,X1-30,yt+10,X1,yt+90); x.line_to(X1,yb); x.close_path(); rgb(base); x.fill()
        rect(X0+230,yt-60,X1-X0-460,64,'0d1226'); [dot(R.uniform(X0+234,X1-234),R.uniform(yt-54,yt+30),R.uniform(1,2.2),'e6ecff') for _ in range(24)]
        poly([(X0+240,yt),(X1-240,yt),(X1-190,yb),(X0+190,yb)],'9fb4e8',.10)
    else: rect(X0,yt,X1-X0,h-16,base)
    if k=='mid': rect(X0+40,yt-16,X1-X0-80,18,base); poly([(560,yt-16),(640,yt-16),(690,yb),(510,yb)],'c9dcf0',.09); line([(X0+14,yb-24),(X0+120,yb-74),(X0+14,yb-118)],'464954',7); line([(X1-14,yb-60),(X1-130,yb-108)],'464954',7)
    if k=='low': [rect(X0+a,yt,20,12,'393b44') for a in range(30,590,92)]
    if k=='high':
        for a in range(70,600,92): rect(X0+a-8,yt+8,16,h-26,'70757f'); rect(X0+a-14,yt+2,28,9,'858a94'); rect(X0+a-13,yb-10,26,9,'858a94')
        for a in range(0,600,24): dot(X0+a+R.uniform(-4,4),yb-7,R.uniform(10,17),'cfd6e2',.13)
    rect(X0,yb-3,X1-X0,6,'5b5e69')
    # 문 셋
    if k!='top':
        ks=[['sword','eye','glass'],['glass','sword','eye'],['eye','glass','sword'],['sword','wheel','glass'],['eye','sword','glass'],['glass','eye','sword'],['sword','glass','eye'],['eye','sword','wheel'],['glass','eye','sword']][i]
        for a,q in zip((X0+34,600,X1-34),ks): rect(a-16,yb-50,32,48,'0f1015'); rect(a-20,yb-56,40,7,'5a5d68'); sym(q,a,yb-72,9,KC[q])
        flame(X0+190,yb-56,.9); flame(X1-190,yb-56,.9)
    else:
        poly([(530,yb-3),(545,yb-14),(655,yb-14),(670,yb-3)],'5a5d68'); rect(580,yb-84,40,71,'23242c'); line([(597,yb-70),(604,yb-46),(598,yb-20)],'63c4ff',3); glow(600,yb-46,60,'63c4ff',.4)
        rect(X1-150,yb-96,92,93,'0a0a0d'); [line([(X1-144+q*16,yb-96),(X1-144+q*16+(6 if q in(2,3) else 0),yb-3)],'6d6a66',4) for q in range(6)]; text('트롤',X1-104,yb-108,18,'e6b89a',True,'c',True)
    # 오르는 계단(번갈아)
    if i<9:
        sgn=1 if i%2==0 else -1; a0=(X1+6) if sgn>0 else (X0-6); n=9
        for q in range(n): rect(a0+(0 if sgn>0 else -34)+0,yb-14-q*(h-20)/n,34,(h-20)/n-3,'777b87' if q%2 else '6b6f7a')
    man(420 if i%2 else 470,yb-3,1.15); man(446 if i%2 else 496,yb-3,1.15,'d8c7a6')
    text(f'{stage}단계',X0+110,yt+34,22,'f2ede0',True,'c',True)
def tag(yc,t,sub,col): 
    x.set_line_width(3); line([(224,yc-2),(248,yc-2)],col,3); text(t,216,yc-6,24,col,True,'r'); [text(q,216,yc+22+j*24,19,'a8a296',al='r') for j,q in enumerate(sub)]
def span(i0,i1,t,sub,col):
    yb=levels[i0][1]; yt=levels[i1][1]-levels[i1][2]+16; line([(236,yb-6),(228,yb-6),(228,yt+6),(236,yt+6)],col,3); yc=(yb+yt)/2; text(t,214,yc-14,24,col,True,'r'); [text(q,214,yc+16+j*25,19,'a8a296',al='r') for j,q in enumerate(sub)]
span(0,2,'1~3단계',['닫힌 석실','(자리 1)'],'b9c8dc'); span(3,5,'4~6단계',['위로 뚫린','탑 속 (자리 2)'],'9fd0f0'); span(6,8,'7~9단계',['높은 석실','구름이 깔림','(자리 5)'],'e4e8f2'); span(9,9,'10단계',['5층 비석','(자리 6)'],'8fc4ff')
# 지혜·운명 샛길
yb2,yb5=levels[1][1],levels[4][1]
line([(952,yb2-30),(1030,yb2-30),(1030,yb5-30),(952,yb5-30)],'8fc4ff',26,.22); line([(952,yb2-30),(1030,yb2-30),(1030,yb5-30),(962,yb5-30)],'8fc4ff',4); poly([(950,yb5-30),(970,yb5-41),(970,yb5-19)],'8fc4ff')
sym('eye',1030,(yb2+yb5)/2-40,17,'bfe0ff'); text('지혜의 미로',1050,(yb2+yb5)/2+4,24,'bfe0ff',True,halo=True); text('함정 길, 3단계씩',1050,(yb2+yb5)/2+34,19,'a8a296',halo=True)
yb8=levels[7][1]; line([(952,yb8-30),(1100,yb8-30),(1100,yb8-150)],'c39bff',4); sym('wheel',1100,yb8-176,17,'d7bcff'); text('운명 셋이 한꺼번에',1100,yb8-262,21,'d7bcff',True,'c',True); text('→ 히든 세 곳 중 하나',1100,yb8-234,20,'d7bcff',False,'c',True)
yb3=levels[2][1]; yb1=levels[0][1]; line([(952,yb1-60),(988,yb1-60)],'c39bff',4,1,[9,7])
text('운명 하나는 뽑기',1002,yb1-66,21,'d7bcff',True,halo=True); [text(q,1002,yb1-40+j*25,18,'a8a296',halo=True) for j,q in enumerate(['대부분 다른 시련','가끔 밀실, 트롤,','1단계로 되돌아가기'])]
x.restore()
# ───────── 위에서 본 석실
PX,PY=1240,170; rect(PX,PY,700,760,'201e26'); text('석실을 위에서 보면',PX+30,PY+48,30,bold=True); text('지금 64칸 → 새 112칸. 원작은 40평 남짓',PX+30,PY+82,22,'a8a296')
S=4.5; cx,cy=PX+350,PY+400; r=56*S
rect(cx-r-20,cy-r-20,r*2+40,r*2+40,'3a3c46'); rect(cx-r,cy-r,r*2,r*2,'2a2d36')
for k in range(1,8): line([(cx-r+k*r/4,cy-r),(cx-r+k*r/4,cy+r)],'353945',2); line([(cx-r,cy-r+k*r/4),(cx+r,cy-r+k*r/4)],'353945',2)
for q in (62,82): x.new_path(); x.arc(cx,cy,q,0,7); rgb('4a4f5e'); x.set_line_width(4); x.stroke()
for a,b in ((-1,-1),(1,-1),(-1,1),(1,1)): rect(cx+a*(r-16)-16,cy+b*(r-16)-16,32,32,'4a4d59')
q=32*S; x.set_dash([10,8]); rgb('ffb27a'); x.set_line_width(3); x.rectangle(cx-q,cy-q,q*2,q*2); x.stroke(); x.set_dash([]); text('지금 크기',cx-q+8,cy-q+26,20,'ffb27a',True)
for (a,b,w,h,kk,lx,ly) in ((cx-36,cy-r-20,72,20,'eye',cx,cy-r+30),(cx-r-20,cy-36,20,72,'sword',cx-r+28,cy),(cx+r,cy-36,20,72,'glass',cx+r-28,cy)): rect(a,b,w,h,'0c0c10'); glow(lx,ly,60,KC[kk],.35); sym(kk,lx,ly,15,KC[kk])
rect(cx-36,cy+r,72,20,'56524e'); text('올라온 문(닫힘)',cx,cy+r+48,20,'a8a296',al='c')
for a,b in ((-1,-1),(1,-1),(-1,1),(1,1),(0,-1),(-1,0),(1,0)):
    fx,fy=cx+a*(r-58),cy+b*(r-58)
    if a and b: glow(fx,fy,46,'7fd8ff',.6); dot(fx,fy,7,'cdf2ff')
for k in range(11): t=math.radians(-150+k*30); dot(cx+math.sin(t)*(r-46)*.82,cy-math.cos(t)*(r-46)*.82,8,'c8574f',.95)
for a,b in ((-22,30),(6,44),(30,26),(-4,14)): dot(cx+a,cy+b+40,6.5,'f0dfae')
rect(PX+36,PY+716,14,14,'c8574f'); text('몬스터 최대 14',PX+58,PY+730,20,'c9c2b4'); rect(PX+236,PY+716,14,14,'f0dfae'); text('우리 파티',PX+258,PY+730,20,'c9c2b4'); rect(PX+390,PY+716,14,14,'7fd8ff'); text('떠 있는 푸른 불꽃',PX+412,PY+730,20,'c9c2b4')
# ───────── 라르카즈의 미로
LX,LY=1240,960; rect(LX,LY,700,1010,'241a1a'); text('라르카즈의 미로를 위에서 보면',LX+30,LY+48,30,'ffb79a',True); text('원작 지도처럼 가운데가 육각형. 길은 들어갈 때마다 바뀜',LX+30,LY+82,22,'a8a296')
ox,oy=LX+350,LY+455; U=52
def cell(i,j): return ox+i*U,oy+j*U
def corr(p): line([cell(*q) for q in p],'5a3a30',37); 
def corr2(p): line([cell(*q) for q in p],'8a5a45',29)
paths=[[(0,5.2),(0,0)],[(-4.6,3),(4.6,3)],[(-4.6,-3.2),(4.6,-3.2)],[(-4.6,-3.2),(-4.6,3)],[(4.6,-3.2),(4.6,3)],[(-4.6,0),(4.6,0)],[(-2.4,-3.2),(-2.4,3)],[(2.4,-3.2),(2.4,3)],[(0,0),(0,-3.2)],[(-2.4,1.5),(0,1.5)],[(2.4,-1.6),(4.6,-1.6)]]
for f in (corr,corr2): [f(p) for p in paths]
def room(i,j,w,h,col,edge): a,b=cell(i,j); rect(a-w/2-5,b-h/2-5,w+10,h+10,edge); rect(a-w/2,b-h/2,w,h,col)
a,b=cell(0,0); poly([(a+math.cos(t*math.pi/3)*92,b+math.sin(t*math.pi/3)*92) for t in range(6)],'c98a5c'); poly([(a+math.cos(t*math.pi/3)*82,b+math.sin(t*math.pi/3)*82) for t in range(6)],'6a3a28'); glow(a,b,90,'ff9a4a',.35)
for t in (0,1,2): pass
for (u,v) in ((-82,0),(82,0),(0,74)): [line([(a+u+(0 if u else q*9-27),b+v+(q*9-27 if u else 0)-(8 if v else 0)),(a+u+(0 if u else q*9-27)+(10 if u else 0),b+v+(q*9-27 if u else 0)+(8 if v else 0))],'d9d2c8',3) for q in range(7)]
rect(a-32,b-89,64,13,'ffb04a'); text('보스방',a,b+2,26,'ffe6cf',True,'c',True); text('라르카즈',a,b+30,20,'ffcaa4',False,'c',True)
dot(a,b-118,20,'5a1c22'); poly([(a,b-132),(a+10,b-120),(a,b-104),(a-10,b-120)],'ff4a5a'); glow(a,b-118,44,'ff4a5a',.5); text('토굴: 붉은 보석',a+28,b-126,20,'ff9aa2',True,halo=True)
room(-4.6,-3.2,84,84,'4a2024','8a4a4a'); room(4.6,3,84,84,'4a2024','8a4a4a'); u,v=cell(-4.6,-3.2); x.new_path(); x.arc(u,v,28,0,7); rgb('d05a5a'); x.set_line_width(3); x.stroke(); text('염소 머리 석실',u+4,v-62,21,'ffb0a8',True,'c',True); text('바포메트',u+4,v+66,19,'d8a49c',False,'c',True)
u,v=cell(4.6,3); [dot(u+R.uniform(-30,30),v-14+R.uniform(-18,14),5,'d9c9a4') for _ in range(26)]; text('해골 석실',u-4,v-58,21,'ffb0a8',True,'c',True); text('아르고스',u-4,v+66,19,'d8a49c',False,'c',True)
for i,j in ((-2.4,-3.2),(4.6,-1.6),(-4.6,1.5)):
    u,v=cell(i,j); w=54; rect(u-w/2,v-w/2-44,w,w-4,'0d0b0d') if j==-3.2 else rect(u+(20 if i>0 else -20-w),v-w/2,w,w,'0d0b0d')
text('숨은 방',cell(-2.4,-3.2)[0],cell(-2.4,-3.2)[1]-38,16,'b0a69a',False,'c'); text('숨은 방',cell(4.6,-1.6)[0]+47,cell(4.6,-1.6)[1]+6,16,'b0a69a',False,'c'); text('숨은 방',cell(-4.6,1.5)[0]-47,cell(-4.6,1.5)[1]+6,16,'b0a69a',False,'c')
u,v=cell(0,5.2); room(0,5.2,170,74,'6a4636','a8765c'); text('들어온 석실',u,v+8,22,'ffe6cf',True,'c')
for (i,j) in ((-3.5,3),(-1.2,3),(1.2,3),(3.4,3),(-3.5,-3.2),(1.2,-3.2),(3.4,-3.2),(-3.4,0),(3.4,0),(0,3.9),(-2.4,-1.6),(2.4,1.5)): u,v=cell(i,j); glow(u,v-12,24,'ffb04a',.8); dot(u,v-13,3.5,'ffe0a0')
yy=LY+838
for t in ['① 숨은 석실 둘에서 마법진에 손대면 중간 보스가 나옴','② 염소 머리 석실을 깨면 미로 지도(길이 바닥에 빛남)','③ 보스방에 들어서면 세 입구에 쇠창살, 돌문이 열리고 라르카즈','④ 이기면 돌문 안쪽 토굴에서 붉은 보석(절제된 소망)']: text(t,LX+30,yy,22,'e4dccd'); yy+=38
# ───────── 아래 표
TY=2030; rect(60,TY,1880,470,'201e26'); text('크기 (칸 = 로블록스 스터드, 사람 키 약 5칸)',90,TY+50,30,bold=True)
rows=[('무엇','지금','새로','비고'),('석실','64 × 64, 천장 26','112 × 112, 천장 48','4~6단계는 위로 160까지 뚫림'),('문','너비 12, 높이 16','너비 16, 높이 24','문양은 문 위 돌에 깊게 새김'),('10단계 비석 방','석실과 같음','지름 150 둥근 방','천장이 트여 별이 보임'),('지혜의 미로','길 폭 18, 높이 16','길 폭 28, 높이 30','카메라가 벽에 안 끼게'),('라르카즈의 미로','길 폭 22, 높이 18','길 폭 30, 높이 30','보스방은 지름 110 육각형'),('투기장 / 정원 섬','지름 112 / 20~30','지름 150 / 34~48','섬 사이는 지금처럼 뛰어 건넘')]
cxs=(90,420,760,1130)
for i,rw in enumerate(rows):
    yy=TY+104+i*52
    if i: line([(90,yy-36),(1910,yy-36)],'35323c',2)
    for j,t in enumerate(rw): text(t,cxs[j],yy,25 if i else 22,'a8a296' if not i or j in(1,3) else ('ffe2a8' if j==2 else 'f2ede0'),bool(i) and j in (0,2))
s.write_to_png(OUT); print(OUT)
