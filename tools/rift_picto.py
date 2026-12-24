"""강철의 묘 금속 벽에 새길 벽화 문양(흰 선 = 파인 곳). python3 tools/rift_picto.py <나갈 그림.png>"""
import sys, math, numpy as np, cairocffi as cairo, cv2
S = 1024; TAU = math.tau; r = np.random.default_rng(6); sf = cairo.ImageSurface(cairo.FORMAT_A8, S, S); c = cairo.Context(sf); c.set_source_rgba(1, 1, 1, 1); c.set_line_cap(cairo.LINE_CAP_ROUND); c.set_line_join(cairo.LINE_JOIN_ROUND)
def cell(x0, y0, w, h, k):
    P = lambda x, y: (x0 + x * w, y0 + (1 - y) * h)
    def ln(p, cl=False, fill=False): c.move_to(*P(*p[0])); [c.line_to(*P(*q)) for q in p[1:]]; c.close_path() if cl else 0; c.fill() if fill else c.stroke()
    def ring(cx, cy, a, b, fill=False, n=24): ln([(cx + a * math.cos(t / n * TAU), cy + b * math.sin(t / n * TAU)) for t in range(n)], True, fill)
    if k == 0: ln([(.0, .5), (.2, .74), (.5, .84), (.8, .74), (1, .5), (.78, .32), (.5, .26), (.2, .32)], True); ring(.5, .54, .15, .17, True); ln([(.5, .26), (.42, .02), (.64, .0)]); ln([(.2, .32), (.1, .08)]); ln([(-.02, .94), (.5, 1.02), (1.02, .92)])
    elif k == 1: [ln([(t / 8, y + (.14 if t % 2 else 0)) for t in range(9)]) for y in (.08, .42, .76)]
    elif k == 2: ring(.5, .5, .24, .24, True); [ln([(.5 + .33 * math.cos(t / 12 * TAU), .5 + .33 * math.sin(t / 12 * TAU)), (.5 + .5 * math.cos(t / 12 * TAU), .5 + .5 * math.sin(t / 12 * TAU))]) for t in range(12)]
    elif k == 3: ring(.45, .88, .10, .10, True); ln([(.32, .76), (.60, .76), (.54, .40), (.38, .40)], True, True); ln([(.40, .40), (.26, .02), (.14, .02)]); ln([(.52, .40), (.70, .02), (.58, .02)]); ln([(.32, .74), (.10, .60), (.12, .90)]); ln([(.60, .74), (.82, .66), (.92, .98)]); ln([(.92, 1.02), (.92, .02)])
    elif k == 4: ln([(.05, .10), (.16, .55), (.36, .86), (.56, .96), (.74, .90), (.90, .78), (.70, .76), (.66, .52), (.96, .06), (.60, .20), (.52, .02), (.38, .02), (.44, .22)], True, True)
    elif k == 5: ln([(.34, 1), (.66, 1), (.60, .82), (.84, .52), (.70, .02), (.30, .02), (.16, .52), (.40, .82)], True); ln([(.20, .44), (.80, .44)]); ln([(.18, .58), (.82, .58)]); ln([(.40, .82), (.60, .82)])
    elif k == 6: ring(.5, .76, .16, .20); ln([(.5, .56), (.5, .0)]); ln([(.18, .46), (.82, .46)])
    elif k == 7: ring(.5, .40, .30, .34, True); ring(.5, .84, .13, .11, True); [(ln([(.5 + s * .28, .36 + y), (.5 + s * .5, .48 + y), (.5 + s * .52, .30 + y)])) for s in (-1, 1) for y in (-.2, 0, .2)]
    else: [ln([(x, .0), (x, .72), (x - .10, .82), (x, 1.0), (x + .10, .82), (x, .72)]) for x in (.2, .5, .8)]
cols, rows = 4, 6; mx, my = 70, 46; gw, gh = (S - 2 * mx) / cols, (S - 2 * my) / rows; last = -1
c.set_line_width(9); c.rectangle(28, 16, S - 56, S - 32); c.stroke(); c.set_line_width(5)
for j in range(rows + 1): y = my + j * gh - 6; c.move_to(44, y); c.line_to(S - 44, y); c.stroke()
for i in range(1, cols): x = mx + i * gw - 8; c.move_to(x, my); c.line_to(x, S - my - 12); c.stroke()
c.set_line_width(9)
for j in range(rows):
    for i in range(cols):
        k = last
        while k == last: k = int(r.integers(0, 9))
        last = k; cell(mx + i * gw + gw * .16, my + j * gh + gh * .16, gw * .60, gh * .62, k)
sf.flush(); a = np.frombuffer(sf.get_data(), np.uint8).reshape(S, sf.get_stride())[:, :S].copy(); cv2.imwrite(sys.argv[1], cv2.GaussianBlur(a, (0, 0), 1.2))
