# 5층 구성 시안: 위에서 본 층 + 옆에서 자른 쟁반 바위 + 불의 거울 지도 + 크기 표. 숫자는 새로 제안하는 크기
import cairocffi as c, math, random, sys
OUT=sys.argv[1] if len(sys.argv)>1 else '/tmp/f5/plan.png'
W,H=2000,2010
s=c.ImageSurface(c.FORMAT_RGB24,W,H); x=c.Context(s)
def v3(h): return [int(h[i:i+2],16)/255 for i in (0,2,4)]
def rgb(h,a=1): x.set_source_rgba(*v3(h),a)
def text(t,a,b,z,col='e9e4d8',bold=False,al='l',halo=False):
    x.select_font_face('Noto Sans CJK KR',c.FONT_SLANT_NORMAL,c.FONT_WEIGHT_BOLD if bold else c.FONT_WEIGHT_NORMAL); x.set_font_size(z); w=x.text_extents(t)[4]
    if al=='c': a-=w/2
    if al=='r': a-=w
    if halo: x.new_path(); x.move_to(a,b); x.text_path(t); rgb('0c0b0e',.86); x.set_line_width(z*.32); x.set_line_join(c.LINE_JOIN_ROUND); x.stroke()
    rgb(col); x.move_to(a,b); x.show_text(t); return w
def rect(a,b,w,h,col,al=1): rgb(col,al); x.rectangle(a,b,w,h); x.fill()
def poly(p,col,al=1): x.new_path(); x.move_to(*p[0]); [x.line_to(*q) for q in p[1:]]; x.close_path(); rgb(col,al); x.fill()
def line(p,col,w=3,al=1,dash=None): x.new_path(); x.set_line_width(w); x.set_dash(dash or []); x.set_line_join(c.LINE_JOIN_ROUND); x.set_line_cap(c.LINE_CAP_BUTT if dash else c.LINE_CAP_ROUND); x.move_to(*p[0]); [x.line_to(*q) for q in p[1:]]; rgb(col,al); x.stroke(); x.set_dash([])
def glow(a,b,r,col,al=.6):
    g=c.RadialGradient(a,b,0,a,b,r); v=v3(col); g.add_color_stop_rgba(0,*v,al); g.add_color_stop_rgba(1,*v,0); x.set_source(g); x.new_path(); x.arc(a,b,r,0,7); x.fill()
def dot(a,b,r,col,al=1): x.new_path(); x.arc(a,b,r,0,7); rgb(col,al); x.fill()
def ring(a,b,r,col,w=3,al=1): x.new_path(); x.arc(a,b,r,0,7); rgb(col,al); x.set_line_width(w); x.stroke()
def man(a,b,z=1,col='efe7d6'): dot(a,b-15*z,3.6*z,col); poly([(a-4*z,b),(a-3.4*z,b-11*z),(a+3.4*z,b-11*z),(a+4*z,b)],col)
def tent(a,b,z,col='8d7a5c'): poly([(a-z,b+z*.7),(a,b-z*.8),(a+z,b+z*.7)],col); poly([(a-z*.28,b+z*.7),(a,b-z*.2),(a+z*.28,b+z*.7)],'1c1512')
def mirror(a,b,z,col): rect(a-z*.62,b-z,z*1.24,z*2,'0c0b0d'); rect(a-z*.42,b-z*.8,z*.84,z*1.6,col); glow(a,b,z*2.4,col,.4)
rgb('17151a'); x.paint()
text('5층 대마경 — 구성 시안',60,82,48,bold=True)
text('쟁반처럼 넓적한 바위 하나에서 네 방향으로 미끄럼틀이 뻗고, 그 끝이 수십 갈래 협곡으로 나뉨(원작). 갈림길은 들어갈 때마다 바뀜',60,128,26,'a8a296')
# ───────── 위에서 본 층
MX,MY,MS=60,170,1200; N=15; CELL=56; S=MS/(N*CELL+56); U=CELL*S; ox=MX+MS/2; oy=MY+MS/2
def P(cc,rr): return ox+(cc-8)*U,oy+(rr-8)*U
F={'E':dict(rock='1d1512',path='4b3428',edge='0f0b0a'),'N':dict(rock='121826',path='33425a',edge='0a0e18'),'W':dict(rock='6f8aa0',path='cfe0ec',edge='46606f'),'S':dict(rock='77746f',path='aaa69f',edge='54514d')}
def fld(cx,cy):
    a=math.degrees(math.atan2(cy,cx)); return 'E' if -45<=a<45 else 'S' if 45<=a<135 else 'N' if -135<=a<-45 else 'W'
x.save(); x.rectangle(MX,MY,MS,MS); x.clip(); rect(MX,MY,MS,MS,'0d0c10')
for k,(a0,a1) in dict(E=(-45,45),S=(45,135),W=(135,225),N=(225,315)).items():
    x.new_path(); x.move_to(ox,oy); q=MS
    for a in (a0,(a0+a1)/2,a1): x.line_to(ox+math.cos(math.radians(a))*q*1.5,oy+math.sin(math.radians(a))*q*1.5)
    x.close_path(); x.save(); x.clip(); rect(MX+S*20,MY+S*20,MS-S*40,MS-S*40,F[k]['rock']); x.restore()
R=random.Random(21)
for _ in range(1500):  # 바위 결
    a,b=R.uniform(MX+20,MX+MS-20),R.uniform(MY+20,MY+MS-20); k=fld(a-ox,b-oy); r=R.uniform(3,13); poly([(a+math.cos(t)*r*R.uniform(.6,1.2),b+math.sin(t)*r*R.uniform(.6,1.2)) for t in (0,1.2,2.4,3.7,5)],'ffffff' if R.random()<.5 else '000000',.05 if k in 'EN' else .10)
DISC=[('E',11,8,2,2,'mirror','검은 이끼 마당'),('E',12,5,2,2,'mirror','불씨 터'),('E',12,11,2,2,'mirror','용암 어귀'),('E',14,7,2,3,'boss','이프리트의 잠자리'),
 ('N',8,4,2,2,'mirror','우는 바위'),('N',5,3,2,2,'mirror','수의가 걸린 터'),('N',10,2,2,2,'mirror','낙석 터'),('N',7,1,3,2,'gate','기병의 무덤'),
 ('W',3,7,2,2,'ice','고드름 터'),('W',2,10,2,2,'camp','눈 덮인 야영지'),('W',2,4,2,2,'frozen','얼어붙은 호수'),
 ('S',9,11,3,3,'peak','하늘 찌르는 봉우리'),('S',5,12,2,2,'ash','굳은 행렬'),('S',4,14,2,2,'ash','재 무덤')]
ST=(7,7,3,3); blk={}
for i,d in enumerate(DISC):
    for a in range(d[1],d[1]+d[3]):
        for b in range(d[2],d[2]+d[4]): blk[(a,b)]=i
for a in range(7,10):
    for b in range(7,10): blk[(a,b)]='st'
rep=lambda q: blk.get(q,q); par={}
def find(q):
    while par.setdefault(q,q)!=q: q=par[q]
    return q
E=[]
for a in range(1,N+1):
    for b in range(1,N+1):
        for d in ((1,0),(0,1)):
            q=(a+d[0],b+d[1])
            if q[0]<=N and q[1]<=N and rep((a,b))!=rep(q): E.append(((a,b),q))
gate={((9,8),(10,8)),((6,8),(7,8)),((8,6),(8,7)),((8,9),(8,10))}  # 미끄럼틀 넷만 쟁반 바위와 이어짐
E=[e for e in E if ('st' not in (rep(e[0]),rep(e[1]))) or e in gate]; R.shuffle(E); links=[]
for e in sorted(E,key=lambda e:(e not in gate)):
    p,q=find(rep(e[0])),find(rep(e[1]))
    if p!=q or (R.random()<.13 and e not in gate): par[p]=q; links.append(e)
def seg(e,w,key):
    (a,b),(a2,b2)=e; p,q=P(a,b),P(a2,b2); m=((p[0]+q[0])/2,(p[1]+q[1])/2)
    for u,v in ((p,m),(m,q)): line([u,v],F[fld((u[0]+v[0])/2-ox,(u[1]+v[1])/2-oy)][key],w)
nogate=[e for e in links if e not in gate]
for e in nogate: seg(e,30*S+9,'edge')
for k,a,b,w,h,ro,nm in DISC: p=P(a+(w-1)/2,b+(h-1)/2); x.save(); x.translate(*p); x.scale(w*U/2+3,h*U/2+3); dot(0,0,1,F[k]['edge']); x.restore()
for e in nogate: seg(e,28*S,'path')
for k,a,b,w,h,ro,nm in DISC:
    p=P(a+(w-1)/2,b+(h-1)/2); x.save(); x.translate(*p); x.scale(w*U/2-3,h*U/2-3); dot(0,0,1,F[k]['path']); x.restore()
# 용암 낭떠러지 · 로프
hot=[e for e in nogate if fld((P(*e[0])[0]+P(*e[1])[0])/2-ox,(P(*e[0])[1]+P(*e[1])[1])/2-oy)=='E' and not isinstance(rep(e[0]),int) and not isinstance(rep(e[1]),int)]
used=set(); pick=[]
for e in hot:
    if e[0] in used or e[1] in used or len(pick)>=11: continue
    used|=set(e); pick.append(e)
for e in pick:
    (a,b),(a2,b2)=e; p,q=P(a,b),P(a2,b2); n=((q[1]-p[1])/U*13*S,-(q[0]-p[0])/U*13*S); g=[(p[0]+n[0],p[1]+n[1]),(q[0]+n[0],q[1]+n[1])]; line(g,'ff6a1c',15,.35); line(g,'ff8a2e',7); line(g,'ffd27a',2.5)
cold=[e for e in nogate if all(isinstance(rep(q),tuple) and q not in used for q in e) and max(abs(e[0][0]-8),abs(e[0][1]-8))>3]; R.shuffle(cold)
for e in cold[:6]:
    p,q=P(*e[0]),P(*e[1]); m=((p[0]+q[0])/2,(p[1]+q[1])/2); h=e[0][1]==e[1][1]; k=fld(m[0]-ox,m[1]-oy); w=17*S
    rect(m[0]-(w/2 if h else 15*S),m[1]-(15*S if h else w/2),w if h else 30*S,30*S if h else w,'ff7a26' if k=='E' else '07080c'); line([(m[0]-(w*.72 if h else 0),m[1]-(0 if h else w*.72)),(m[0]+(w*.72 if h else 0),m[1]+(0 if h else w*.72))],'e8c78a',4)
# 원반마다 있는 것
for k,a,b,w,h,ro,nm in DISC:
    X,Y=P(a+(w-1)/2,b+(h-1)/2); top=Y-h*U/2
    if ro=='mirror': mirror(X,Y-14,15,'d8483a' if k=='E' else 'bcd6ea')
    if ro=='boss': glow(X,Y,70,'ff7a2a',.55); ring(X,Y,34,'2a1a14',12); dot(X,Y,20,'7a6a5a'); [line([(X+z*30,Y+16),(X+z*40,Y-10),(X+z*28,Y-34)],'e9dcc4',7) for z in (-1,1)]
    if ro=='gate':
        for t in range(14): u=t/14*6.28; line([(X+math.cos(u)*74,Y+math.sin(u)*46+9),(X+math.cos(u)*74+3,Y+math.sin(u)*46-10)],'c9b9a0',2.5)
        ring(X,Y,24,'5f6b80',7); rect(X-9,Y-22,18,40,'171b26'); line([(X,Y-18),(X-2,Y),(X+1,Y+12)],'7fd8ff',2.5); glow(X,Y,46,'7fd8ff',.5)
    if ro=='ice': [poly([(X+u-5,Y+v+13),(X+u,Y+v-17),(X+u+5,Y+v+13)],'7fa9c4') for u,v in ((-26,-8),(22,-16),(-6,16),(30,18),(-34,22))]
    if ro=='camp': tent(X-20,Y+4,13,'e9f2f8'); tent(X+20,Y-8,11,'e9f2f8'); dot(X+3,Y+22,5,'5b6c79')
    if ro=='frozen': dot(X,Y+6,38,'39566b'); dot(X-6,Y+10,17,'22384a',.8); mirror(X,Y-31,13,'5f7f95')
    if ro=='peak': [poly([(X+u-r,Y+v+r*.9),(X+u-r*.1,Y+v-r*2.1),(X+u+r,Y+v+r*.9)],cc) for u,v,r,cc in ((-38,20,22,'8d8a85'),(40,16,24,'8d8a85'),(0,14,38,'c9c6c0'))]
    if ro=='ash': [dot(X+u,Y+v,6,'5d5a56') or poly([(X+u-7,Y+v+17),(X+u,Y+v+2),(X+u+7,Y+v+17)],'5d5a56') for u,v in ((-26,-4),(-8,-10),(10,-4),(27,-9))]
# 쟁반 바위와 미끄럼틀 넷
for an,k in ((0,'E'),(90,'S'),(180,'W'),(270,'N')):
    x.save(); x.translate(ox,oy); x.rotate(math.radians(an)); a0,a1=1.32*U,2.62*U; poly([(a0,-23*S),(a1,-15*S),(a1,15*S),(a0,23*S)],'0c0a0b'); g=c.LinearGradient(a0,0,a1,0); g.add_color_stop_rgba(0,*v3('8a4a40'),1); g.add_color_stop_rgba(1,*v3(F[k]['path']),1); x.set_source(g); x.new_path(); x.move_to(a0,-19*S); x.line_to(a1,-12*S); x.line_to(a1,12*S); x.line_to(a0,19*S); x.close_path(); x.fill()
    for t in (.24,.46,.68,.88): u=a0+(a1-a0)*t; line([(u-8,-10),(u+3,0),(u-8,10)],'ffffff',3.5,.75)
    x.restore()
glow(ox,oy,2.5*U,'ff3a30',.42); dot(ox,oy,1.46*U,'0c0a0b'); dot(ox,oy,1.42*U,'6b3a34'); dot(ox,oy,1.3*U,'8a4a40'); glow(ox,oy,1.3*U,'ff5a48',.5)
for t in range(8): u=math.radians(22.5+t*45); tent(ox+math.cos(u)*.92*U,oy+math.sin(u)*.92*U,12,'c9a988')
dot(ox,oy,7,'ffb04a'); glow(ox,oy,34,'ffb04a',.8)
for k,a,b,w,h,ro,nm in DISC: X,Y=P(a+(w-1)/2,b+(h-1)/2); text(nm,X,Y+h*U/2-3,17,'fff3dc',True,'c',True)
text('스타트 포인트',ox,oy-.36*U,21,'ffe6de',True,'c',True)
x.restore()
def big(t,sub,a,b,col,al='c'): text(t,a,b,33,col,True,al,True); text(sub,a,b+30,20,'e4dccd',False,al,True)
big('망령의 협곡','6층에 가장 가까움',MX+MS*.79,MY+66,'b9d2ff'); big('지옥불 협곡','용암 낭떠러지',MX+MS*.885,MY+MS*.885,'ffb27a'); big('서리협곡','얼어붙은 거울, 몬스터 없음',MX+MS*.165,MY+MS*.79,'e6f5ff'); big('잿빛산맥','재가 눈처럼 내림',MX+MS*.475,MY+MS-62,'f2efe8')
# ───────── 옆에서 자른 모습
SX,SY,SW,SH=1290,170,650,560; rect(SX,SY,SW,SH,'201e26'); text('옆에서 자르면',SX+28,SY+46,30,bold=True); text('지금은 협곡과 같은 높이 → 새로 56칸 위로',SX+28,SY+80,22,'a8a296')
x.save(); x.rectangle(SX+14,SY+100,SW-28,SH-114); x.clip(); rect(SX+14,SY+100,SW-28,SH-114,'0c0b10'); mx=SX+SW/2; gy=SY+SH-70; z=2.35; T=gy-56*z
g=c.LinearGradient(0,SY+100,0,T); g.add_color_stop_rgba(0,1,.24,.2,.75); g.add_color_stop_rgba(1,1,.24,.2,.16); x.set_source(g); x.new_path(); x.move_to(mx-46,SY+100); x.line_to(mx+46,SY+100); x.line_to(mx+150,T); x.line_to(mx-150,T); x.close_path(); x.fill()
poly([(SX+14,SY+100),(mx-52,SY+100),(mx-44,SY+128),(mx-90,SY+142),(SX+120,SY+132),(SX+14,SY+150)],'1c191e'); poly([(SX+SW-14,SY+100),(mx+52,SY+100),(mx+44,SY+128),(mx+90,SY+142),(SX+SW-120,SY+132),(SX+SW-14,SY+150)],'1c191e')
r=66*z; q=(84+66)*z
poly([(mx-r,T),(mx+r,T),(mx+r+84*z*.98,gy),(mx-r-84*z*.98,gy)],'2c2426'); [line([(mx-r+6-k*16,T+16+k*22),(mx+r-6+k*16,T+16+k*22)],'211a1c',4) for k in range(5)]
line([(mx-r,T),(mx-r-84*z,gy)],'b9d3e4',9); line([(mx+r,T),(mx+r+84*z,gy)],'ff9a4a',9); rect(mx-r-6,T-7,r*2+12,10,'8a4a40')
rect(SX+14,gy,SW-28,80,'161318'); poly([(SX+14,gy),(SX+14,gy-46*z),(SX+34,gy-50*z),(SX+44,gy)],'7f9db2'); poly([(SX+SW-14,gy),(SX+SW-14,gy-46*z),(SX+SW-34,gy-50*z),(SX+SW-44,gy)],'2a1c16'); line([(SX+SW-36,gy-44*z),(SX+SW-44,gy-10),(SX+SW-58,gy)],'ff7a26',6)
for a in (-118,-70,72,122): tent(mx+a,T-14,17,'b3946e')
dot(mx,T-12,6,'ffb04a'); glow(mx,T-12,34,'ffb04a',.8); man(mx+30,T-7,1.0); man(mx-30,T-7,1.0,'d8c7a6'); man(mx+r+34*z,gy-46*z*.9+2,1.0); man(SX+76,gy,1.0); man(SX+SW-86,gy,1.0,'d8c7a6')
line([(mx+r+26,T),(mx+r+26,gy)],'ffe2a8',2,.9,[7,6]); text('56',mx+r+34,(T+gy)/2+34,24,'ffe2a8',True,halo=True)
text('안전지대, 야영지',mx,T+44,22,'ffd9d0',True,'c',True); text('서리협곡',SX+92,gy+36,21,'cfe6f5',True,'c'); text('지옥불 협곡',SX+SW-96,gy+36,21,'ffb27a',True,'c'); text('미끄럼틀',mx-r-46*z,T+58,20,'e4dccd',True,'c',True); text('타고 내려가고, 걸어서 올라옴',mx,gy+36,20,'a8a296',False,'c')
x.restore()
# ───────── 불의 거울
FX,FY,FW,FH=1290,760,650,610; rect(FX,FY,FW,FH,'2a1618'); text('불의 거울(숨은 곳)을 위에서 보면',FX+28,FY+46,28,'ffb79a',True); text('밀라로든의 거울 너머. 지금 600칸 → 새 800칸 네모',FX+28,FY+78,21,'a8a296')
x.save(); x.rectangle(FX+14,FY+96,FW-28,FH-110); x.clip(); rect(FX+14,FY+96,FW-28,FH-110,'3b1d18'); R=random.Random(5)
for _ in range(46): a,b=R.uniform(FX,FX+FW),R.uniform(FY+96,FY+FH); line([(a,b),(a+R.uniform(-30,30),b+R.uniform(-14,14)),(a+R.uniform(-46,46),b+R.uniform(-26,26))],'22100e',2,.8)
HX,HY=FX+210,FY+300; TX,TY=FX+345,FY+235; LX,LY=FX+520,FY+190
dot(LX,LY,84,'1a1210'); dot(LX,LY,78,'ff6a1c'); [dot(LX+R.uniform(-58,58),LY+R.uniform(-58,58),R.uniform(5,12),'5a1c0c',.9) for _ in range(9)]; line([(LX-96,LY+62),(LX,LY)],'0f0c0e',26); line([(LX-96,LY+62),(LX,LY)],'3a363c',18); dot(LX,LY,30,'3a363c'); ring(LX,LY,15,'9a9286',6); poly([(LX-10,LY-12),(LX-10,LY-32),(LX,LY-42),(LX+10,LY-32),(LX+10,LY-12)],'0c0a0c'); poly([(LX-6,LY-12),(LX-6,LY-30),(LX,LY-37),(LX+6,LY-30),(LX+6,LY-12)],'b05ad0'); glow(LX,LY-22,34,'c86ae8',.6)
pts=[]
while len(pts)<74:
    a,b=R.uniform(FX+26,FX+FW-26),R.uniform(FY+112,FY+452)
    if math.hypot(a-HX,b-HY)<58 or math.hypot(a-TX,b-TY)<50 or math.hypot(a-LX,b-LY)<112 or any(math.hypot(a-u,b-v)<25 for u,v in pts) or abs(b-(FY+452-(a-FX)*.05))<0: continue
    pts.append((a,b))
for a,b in pts: glow(a,b-6,19,'ff5a2a',.5); poly([(a-8,b+3),(a-9,b-8),(a-3,b-15),(a-1,b-25),(a+5,b-13),(a+9,b-7),(a+8,b+3)],'20102c'); line([(a,b+9),(a,b-3)],'0b0709',4)
poly([(HX-24,HY+16),(HX-24,HY-8),(HX,HY-26),(HX+24,HY-8),(HX+24,HY+16)],'70483a'); rect(HX-6,HY+1,12,15,'120c0b'); rect(HX+10,HY-3,7,7,'ff9a4a'); rect(HX-18,HY-3,7,7,'ff9a4a'); glow(HX,HY,44,'ff8a4a',.35)
poly([(TX-11,TY+24),(TX-7,TY-34),(TX+9,TY-30),(TX+13,TY+24)],'9a8472'); [line([(TX-3,TY-18+k*11),(TX+6,TY-17+k*11)],'5a4a40',2) for k in range(4)]
mirror(FX+FW/2,FY+FH-70,17,'ff9a4a'); man(FX+FW/2+34,FY+FH-54,1.3)
for t,a,b in (('불타는 숲(검은 불꽃)',FX+150,FY+130),('거대한 비석',TX,TY+46),('벽돌집, 지하실에 불의 보주',HX,HY+42),('용암호수',LX,LY+104),('망자의 제단',LX,LY-54)): text(t,a,b,19,'ffe6cf',True,'c',True)
text('도착하는 황야',FX+FW/2-34,FY+FH-54,22,'ffe6cf',True,'r',True); text('돌아가는 거울',FX+FW/2+58,FY+FH-54,20,'ffd0a4',False,'l',True)
x.restore()
# ───────── 표시 설명 · 크기 표
yy=MY+MS+44; it=[('mirror','d8483a','거울: 몬스터가 풀려나는 곳(원작)'),('rope','','끊긴 길: 로프로 건넘(원작)'),('lava','','용암 낭떠러지'),('gate','','6층 비석: 소울이터를 잡으면 열림')]; a=60
for k,cc,t in it:
    if k=='mirror': mirror(a+12,yy-9,10,cc)
    if k=='rope': rect(a+2,yy-18,22,18,'07080c'); line([(a-4,yy-9),(a+30,yy-9)],'e8c78a',4)
    if k=='lava': line([(a,yy-9),(a+26,yy-9)],'ff8a2e',8); line([(a,yy-9),(a+26,yy-9)],'ffd27a',3)
    if k=='gate': rect(a+6,yy-22,12,24,'10131b'); line([(a+12,yy-18),(a+11,yy-2)],'7fd8ff',2.5)
    a+=40+text(t,a+38,yy,22,'c9c2b4')+34
TY2=yy+46; rect(60,TY2,1880,H-TY2-50,'201e26'); text('크기 (칸 = 로블록스 스터드, 사람 키 약 5칸)',90,TY2+50,30,bold=True)
rows=[('무엇','지금','새로','비고'),('스타트 포인트','지름 92, 협곡과 같은 높이','지름 132, 56칸 위','가장자리에서 네 협곡이 내려다보임'),('미끄럼틀','없음','너비 34, 길이 약 100','미끄러져 내려가고 걸어서 올라옴'),('협곡 길','너비 20','너비 28','원작 10m. 몬스터 수와 자리는 그대로'),('협곡 벽','높이 46','46~70, 잿빛산맥은 150까지','벽 꼭대기가 판판해 멀리서 층이 보임'),('몬스터 거울','높이 14','높이 26','시안처럼 집보다 큼. 서리협곡 것은 얼어붙음'),('원반 땅','지름 112~168','그대로','곳마다 이름을 붙임(원작에도 이름이 있음)'),('불의 거울','600 × 600, 숲과 벽돌집','800 × 800, 용암호수와 제단까지','검은 불꽃 숲 · 2층 벽돌집 · 3평 지하실')]
cxs=(90,360,760,1230)
for i,rw in enumerate(rows):
    y=TY2+104+i*52
    if i: line([(90,y-36),(1910,y-36)],'35323c',2)
    for j,t in enumerate(rw): text(t,cxs[j],y,25 if i else 22,'a8a296' if not i or j in(1,3) else ('ffe2a8' if j==2 else 'f2ede0'),bool(i) and j in (0,2))
s.write_to_png(OUT); print(OUT,TY2+104+len(rows)*52,H)
