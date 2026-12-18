import cairocffi as cairo, math
GOLD=(214/255,180/255,108/255); GOLD_HI=(1.0,0.90,0.62); GOLD_DK=(0.55,0.42,0.18)
S=256
def new():
    s=cairo.ImageSurface(cairo.FORMAT_ARGB32,S,S); return s,cairo.Context(s)
def glow(c, path_fn, col, n=10, spread=1.8, a=0.05):
    for i in range(n,0,-1):
        c.save(); path_fn(c, -i*spread); c.set_source_rgba(*col, a*(n+1-i)/n); c.fill(); c.restore()
def quill(c, cx, cy, L, rot, col_f=(0.95,0.82,0.52), col_s=(1,0.95,0.8)):
    c.save(); c.translate(cx,cy); c.rotate(math.radians(rot))
    c.new_path(); c.move_to(-L*0.10,0)
    c.curve_to(0,-L*0.17, L*0.32,-L*0.19, L*0.50,-L*0.02)
    c.curve_to(L*0.34,L*0.05, L*0.06,L*0.09, -L*0.10,0); c.close_path()
    g=cairo.LinearGradient(0,-L*0.2,0,L*0.1); g.add_color_stop_rgb(0,*col_f); g.add_color_stop_rgb(1,GOLD_DK[0],GOLD_DK[1],GOLD_DK[2])
    c.set_source(g); c.fill_preserve(); c.set_source_rgba(0.08,0.06,0.04,0.9); c.set_line_width(2); c.stroke()
    c.set_source_rgba(0.2,0.14,0.06,0.6); c.set_line_width(1.3)
    for i in range(8):
        t=i/8; x=-L*0.05+t*L*0.48
        c.move_to(x,-0.5); c.line_to(x+L*0.06,-L*0.10+abs(t-0.5)*L*0.06); c.stroke()
    c.set_source_rgb(*col_s); c.set_line_width(L*0.028)
    c.move_to(-L*0.42,L*0.01); c.line_to(L*0.50,-L*0.02); c.stroke()
    c.new_path(); c.move_to(-L*0.42,0); c.line_to(-L*0.52,L*0.018); c.line_to(-L*0.42,L*0.04); c.close_path(); c.set_source_rgb(*col_s); c.fill()
    c.restore()

def ring_path(r):
    def f(c, inset=0):
        c.new_path(); c.arc(128,128,r-inset,0,2*math.pi)
    return f

# A: 원형 검정 반투명 유리 + 금테 두 줄 + 금 깃펜
def A(ready):
    s,c=new()
    p=ring_path(104)
    if ready: glow(c,p,GOLD_HI,12,2.0,0.06)
    p(c); c.set_source_rgba(0.04,0.04,0.05,0.62); c.fill()
    # 안쪽 은은한 금빛 바닥
    rg=cairo.RadialGradient(128,150,10,128,128,104); rg.add_color_stop_rgba(0,*GOLD,0.22 if ready else 0.10); rg.add_color_stop_rgba(1,*GOLD,0)
    p(c); c.set_source(rg); c.fill()
    c.arc(128,128,100,0,2*math.pi); c.set_source_rgba(*GOLD,0.95); c.set_line_width(5); c.stroke()
    c.arc(128,128,88,0,2*math.pi); c.set_source_rgba(*GOLD,0.45); c.set_line_width(1.6); c.stroke()
    for a in range(0,360,90):
        x=128+100*math.cos(math.radians(a)); y=128+100*math.sin(math.radians(a))
        c.save(); c.translate(x,y); c.rotate(math.radians(45)); c.rectangle(-6,-6,12,12); c.set_source_rgb(*GOLD_HI); c.fill(); c.restore()
    quill(c,132,128,150,-40)
    return s
# B: 마름모 (퀘스트 목록 마름모와 같은 결)
def B(ready):
    s,c=new()
    def p(c, inset=0):
        r=110-inset; c.new_path(); c.move_to(128,128-r); c.line_to(128+r,128); c.line_to(128,128+r); c.line_to(128-r,128); c.close_path()
    if ready: glow(c,p,GOLD_HI,12,2.0,0.06)
    p(c); c.set_source_rgba(0.04,0.04,0.05,0.62); c.fill()
    rg=cairo.RadialGradient(128,128,10,128,128,110); rg.add_color_stop_rgba(0,*GOLD,0.22 if ready else 0.08); rg.add_color_stop_rgba(1,*GOLD,0)
    p(c); c.set_source(rg); c.fill()
    p(c,3); c.set_source_rgba(*GOLD,0.95); c.set_line_width(5); c.stroke()
    p(c,16); c.set_source_rgba(*GOLD,0.45); c.set_line_width(1.6); c.stroke()
    quill(c,130,130,140,-45)
    return s
# C: 말풍선 그대로, 검정 반투명 + 얇은 금테 (기존 시안 2 모양 유지)
def C(ready):
    s,c=new()
    def p(c, inset=0):
        x0,y0,x1,y1=26+inset,30+inset,230-inset,180-inset; r=40-inset*0.5
        c.new_path(); c.move_to(x0+r,y0); c.line_to(x1-r,y0); c.arc(x1-r,y0+r,r,-math.pi/2,0)
        c.line_to(x1,y1-r); c.arc(x1-r,y1-r,r,0,math.pi/2)
        c.line_to(122-inset*0.6,y1); c.line_to(82+inset*0.9,226-inset*2.2); c.line_to(86+inset*0.5,y1)
        c.line_to(x0+r,y1); c.arc(x0+r,y1-r,r,math.pi/2,math.pi); c.line_to(x0,y0+r); c.arc(x0+r,y0+r,r,math.pi,1.5*math.pi); c.close_path()
    if ready: glow(c,p,GOLD_HI,12,2.0,0.06)
    p(c); c.set_source_rgba(0.04,0.04,0.05,0.62); c.fill()
    rg=cairo.RadialGradient(128,110,10,128,110,110); rg.add_color_stop_rgba(0,*GOLD,0.22 if ready else 0.08); rg.add_color_stop_rgba(1,*GOLD,0)
    p(c); c.set_source(rg); c.fill()
    p(c,3); c.set_source_rgba(*GOLD,0.95); c.set_line_width(5); c.stroke()
    p(c,13); c.set_source_rgba(*GOLD,0.4); c.set_line_width(1.6); c.stroke()
    quill(c,130,104,140,-38)
    return s
# D: 문장(紋章) — 위가 뾰족한 방패꼴 + 위 장식 + 두루마리 대신 깃펜
def D(ready):
    s,c=new()
    def p(c, inset=0):
        c.new_path()
        c.move_to(128,18+inset)
        c.curve_to(170,40+inset*0.5, 214-inset,44, 214-inset,60)
        c.line_to(214-inset,130)
        c.curve_to(214-inset,190, 160,222-inset, 128,240-inset*1.6)
        c.curve_to(96,222-inset, 42+inset,190, 42+inset,130)
        c.line_to(42+inset,60); c.curve_to(42+inset,44, 86,40+inset*0.5, 128,18+inset); c.close_path()
    if ready: glow(c,p,GOLD_HI,12,2.0,0.06)
    p(c); c.set_source_rgba(0.04,0.04,0.05,0.62); c.fill()
    rg=cairo.RadialGradient(128,120,10,128,120,120); rg.add_color_stop_rgba(0,*GOLD,0.22 if ready else 0.08); rg.add_color_stop_rgba(1,*GOLD,0)
    p(c); c.set_source(rg); c.fill()
    p(c,3); c.set_source_rgba(*GOLD,0.95); c.set_line_width(5); c.stroke()
    p(c,15); c.set_source_rgba(*GOLD,0.4); c.set_line_width(1.6); c.stroke()
    quill(c,132,128,140,-50)
    return s
for name,fn in [("A",A),("B",B),("C",C),("D",D)]:
    fn(False).write_to_png(f"req_{name}_offer.png"); fn(True).write_to_png(f"req_{name}_ready.png")
