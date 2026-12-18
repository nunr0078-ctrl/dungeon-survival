import cairocffi as cairo, math, sys
def draw(path, ready=False):
    S=256
    surf=cairo.ImageSurface(cairo.FORMAT_ARGB32,S,S); c=cairo.Context(surf)
    def bubble(c, inset=0):
        x0,y0,x1,y1=24+inset,22+inset,232-inset,176-inset; r=44-inset*0.6
        c.new_path()
        c.move_to(x0+r,y0)
        c.line_to(x1-r,y0); c.arc(x1-r,y0+r,r,-math.pi/2,0)
        c.line_to(x1,y1-r); c.arc(x1-r,y1-r,r,0,math.pi/2)
        c.line_to(124-inset*0.6,y1)
        c.line_to(74+inset*0.9,228-inset*2.2)   # tail
        c.line_to(80+inset*0.5,y1)
        c.line_to(x0+r,y1); c.arc(x0+r,y1-r,r,math.pi/2,math.pi)
        c.line_to(x0,y0+r); c.arc(x0+r,y0+r,r,math.pi,1.5*math.pi)
        c.close_path()
    # shadow
    c.save(); c.translate(0,6); bubble(c); c.set_source_rgba(0,0,0,0.45); c.fill(); c.restore()
    # glow for ready
    if ready:
        for i in range(10,0,-1):
            c.save(); bubble(c,-i*1.6); c.set_source_rgba(1,0.82,0.35,0.035*(11-i)/2); c.fill(); c.restore()
    # outer dark rim
    bubble(c); c.set_source_rgb(0.10,0.07,0.05); c.fill()
    # gold rim
    bubble(c,5)
    g=cairo.LinearGradient(0,22,0,190)
    g.add_color_stop_rgb(0,0.98,0.86,0.52); g.add_color_stop_rgb(1,0.62,0.42,0.16)
    c.set_source(g); c.fill()
    # parchment fill
    bubble(c,11)
    p=cairo.LinearGradient(0,30,0,180)
    if ready:
        p.add_color_stop_rgb(0,1.0,0.93,0.66); p.add_color_stop_rgb(1,0.93,0.74,0.36)
    else:
        p.add_color_stop_rgb(0,0.97,0.92,0.80); p.add_color_stop_rgb(1,0.84,0.75,0.58)
    c.set_source(p); c.fill()
    # subtle paper grain lines
    c.save(); bubble(c,11); c.clip()
    c.set_source_rgba(0.45,0.32,0.18,0.10); c.set_line_width(2)
    for y in range(52,170,22):
        c.move_to(52,y); c.line_to(204,y); c.stroke()
    c.restore()
    # quill: diagonal from lower-left nib to upper-right feather
    c.save()
    c.translate(128,100); c.rotate(math.radians(-38))
    L=150
    # feather vane
    c.new_path()
    c.move_to(-L*0.18,0)
    c.curve_to(-L*0.05,-26, L*0.30,-30, L*0.52,-4)
    c.curve_to(L*0.36,6, L*0.05,16, -L*0.18,0)
    c.close_path()
    fg=cairo.LinearGradient(0,-30,0,16)
    fg.add_color_stop_rgb(0,0.26,0.16,0.42); fg.add_color_stop_rgb(1,0.10,0.06,0.18)
    c.set_source(fg); c.fill_preserve()
    c.set_source_rgb(0.06,0.04,0.06); c.set_line_width(3); c.stroke()
    # barbs
    c.set_source_rgba(0.75,0.62,0.95,0.55); c.set_line_width(1.6)
    for i in range(9):
        t=i/9.0; x=-L*0.12+t*L*0.58
        c.move_to(x,-1); c.line_to(x+10,-16+abs(t-0.5)*10); c.stroke()
    # shaft
    c.set_source_rgb(0.95,0.90,0.78); c.set_line_width(4.5)
    c.move_to(-L*0.50,2); c.line_to(L*0.52,-4); c.stroke()
    # nib
    c.new_path(); c.move_to(-L*0.50,2); c.line_to(-L*0.62,4.5); c.line_to(-L*0.50,7.5); c.close_path()
    c.set_source_rgb(0.12,0.09,0.07); c.fill()
    c.restore()
    # ink dot near nib
    c.arc(60,150,7,0,2*math.pi); c.set_source_rgb(0.12,0.08,0.06); c.fill()
    if ready:
        # small gold exclamation? keep a sparkle
        for (x,y,s) in [(206,40,12),(220,70,7)]:
            c.save(); c.translate(x,y); c.set_source_rgba(1,0.97,0.8,0.95)
            c.move_to(0,-s); c.line_to(s*0.25,-s*0.25); c.line_to(s,0); c.line_to(s*0.25,s*0.25); c.line_to(0,s); c.line_to(-s*0.25,s*0.25); c.line_to(-s,0); c.line_to(-s*0.25,-s*0.25); c.close_path(); c.fill(); c.restore()
    surf.write_to_png(path)
draw('request_offer.png', False)
draw('request_ready.png', True)
