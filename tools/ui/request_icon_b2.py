import cairocffi as cairo, math, sys
sys.argv=['x']
exec(open('draw2.py').read().split("# A:")[0])
def B2(ready):
    s,c=new()
    cy=112; r=98
    def p(c, inset=0):
        rr=r-inset
        c.new_path()
        c.move_to(128,cy-rr)
        c.line_to(128+rr,cy)
        # 아래 오른쪽 변을 따라 내려오다 꼭짓점 근처에서 살짝 뾰족하게(말풍선 꼬리)
        k=0.80
        c.line_to(128+rr*(1-k), cy+rr*k)
        c.line_to(124+inset*0.2, cy+rr+30-inset*1.4)   # 꼬리 끝(살짝 왼쪽으로)
        c.line_to(128-rr*(1-k)-4+inset*0.3, cy+rr*k+2)
        c.line_to(128-rr,cy)
        c.close_path()
    if ready: glow(c,p,GOLD_HI,12,2.0,0.06)
    p(c); c.set_source_rgba(0.04,0.04,0.05,0.62); c.fill()
    rg=cairo.RadialGradient(128,cy,10,128,cy,r); rg.add_color_stop_rgba(0,*GOLD,0.22 if ready else 0.08); rg.add_color_stop_rgba(1,*GOLD,0)
    p(c); c.set_source(rg); c.fill()
    c.set_line_join(cairo.LINE_JOIN_MITER)
    p(c,3); c.set_source_rgba(*GOLD,0.95); c.set_line_width(5); c.stroke()
    p(c,16); c.set_source_rgba(*GOLD,0.45); c.set_line_width(1.6); c.stroke()
    quill(c,130,cy+2,132,-45)
    return s
B2(False).write_to_png('req_B2_offer.png'); B2(True).write_to_png('req_B2_ready.png')
