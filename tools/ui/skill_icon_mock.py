# 스킬 아이콘 시안 (12-18 밤, 사용자 「5번 — 아이콘·미리보기」 · UI 는 시안 여러 개 → 컨펌)
#   상징(벡터, cairo) 8개 × 틀 3가지(A 검정 반투명 + 금테 / B 둥근 메달 / C 속성색 바탕 + 각진 금테) → 시안 한 장
#   python3 tools/ui/skill_icon_mock.py → /mnt/user-data/outputs/스킬아이콘_시안_ABC.png
import math, os
import numpy as np
import cv2
import cairocffi as cairo

S = 512
OUTP = "/mnt/user-data/outputs/스킬아이콘_시안_ABC.png"

EL = {  # 속성 색(심지·본색·진한)
    "fire": ((1, .93, .7), (1, .5, .12), (.55, .12, .03)),
    "frost": ((.9, 1, 1), (.35, .8, 1), (.06, .25, .5)),
    "steel": ((1, .96, .8), (.95, .72, .3), (.45, .28, .08)),
    "wind": ((.92, 1, .85), (.45, .9, .45), (.08, .35, .12)),
    "shadow": ((.95, .85, 1), (.68, .4, 1), (.22, .08, .42)),
    "storm": ((.95, .9, 1), (.62, .5, 1), (.2, .12, .5)),
}
GOLD = ((1, .93, .66), (.86, .66, .3), (.5, .34, .12))


def grad_fill(ctx, x0, y0, x1, y1, cols):
    g = cairo.LinearGradient(x0, y0, x1, y1)
    for i, c in enumerate(cols):
        g.add_color_stop_rgb(i / (len(cols) - 1), *c)
    ctx.set_source(g)


# ---------------------------------------------------------------- 상징(가운데 256,256 · 반지름 ~170)
def sym_fireball(ctx, P):
    hot, main, deep = P
    ctx.save(); ctx.translate(256, 256); ctx.rotate(math.radians(-35))
    # 꼬리(뒤로 길게, 세 갈래)
    for off, w, ln in ((0, 70, 230), (-38, 34, 170), (38, 34, 160)):
        ctx.move_to(-20, off - w); ctx.curve_to(-120, off - w * .8, -200, off - w * .2, -20 - ln, off)
        ctx.curve_to(-200, off + w * .2, -120, off + w * .8, -20, off + w); ctx.close_path()
        grad_fill(ctx, -20 - ln, 0, 0, 0, [deep, main, hot]); ctx.fill()
    g = cairo.RadialGradient(30, -10, 10, 40, 0, 95)
    g.add_color_stop_rgb(0, 1, 1, 1); g.add_color_stop_rgb(.35, *hot); g.add_color_stop_rgb(.8, *main); g.add_color_stop_rgb(1, *deep)
    ctx.set_source(g); ctx.arc(40, 0, 92, 0, math.tau); ctx.fill()
    ctx.restore()


def sym_frostring(ctx, P):
    hot, main, deep = P
    ctx.set_line_width(26); ctx.set_source_rgb(*main); ctx.arc(256, 256, 150, 0, math.tau); ctx.stroke()
    ctx.set_line_width(10); ctx.set_source_rgb(*hot); ctx.arc(256, 256, 150, 0, math.tau); ctx.stroke()
    for i in range(6):
        a = i / 6 * math.tau - math.pi / 2
        ctx.save(); ctx.translate(256, 256); ctx.rotate(a)
        ctx.move_to(0, 0); ctx.line_to(14, 0); ctx.line_to(0, -118); ctx.line_to(-14, 0); ctx.close_path()
        grad_fill(ctx, 0, 0, 0, -118, [deep, main, hot]); ctx.fill()
        for d in (55, 85):
            ctx.set_line_width(9); ctx.set_source_rgb(*hot)
            ctx.move_to(0, -d); ctx.line_to(22, -d - 22); ctx.move_to(0, -d); ctx.line_to(-22, -d - 22); ctx.stroke()
        ctx.restore()
    g = cairo.RadialGradient(256, 256, 0, 256, 256, 40)
    g.add_color_stop_rgba(0, 1, 1, 1, 1); g.add_color_stop_rgba(1, *hot, 0)
    ctx.set_source(g); ctx.arc(256, 256, 40, 0, math.tau); ctx.fill()


def sword(ctx, P, L=300):
    hot, main, deep = P
    ctx.move_to(0, -L * .62); ctx.line_to(22, -L * .5); ctx.line_to(22, 60); ctx.line_to(-22, 60); ctx.line_to(-22, -L * .5); ctx.close_path()
    grad_fill(ctx, -22, 0, 22, 0, [deep, hot, main]); ctx.fill()
    ctx.set_source_rgb(*GOLD[1]); ctx.rectangle(-62, 60, 124, 22); ctx.fill()
    ctx.set_source_rgb(*GOLD[2]); ctx.rectangle(-12, 82, 24, 70); ctx.fill()
    ctx.set_source_rgb(*GOLD[0]); ctx.arc(0, 160, 16, 0, math.tau); ctx.fill()


def sym_charge(ctx, P):
    hot, main, deep = P
    for i, (y, ln) in enumerate(((-78, 230), (-50, 150), (78, 210), (50, 140))):
        ctx.save(); ctx.translate(256, 256); ctx.rotate(math.radians(-45))
        ctx.move_to(90, y - 7); ctx.line_to(90 - ln, y); ctx.line_to(90, y + 7); ctx.close_path()
        g = cairo.LinearGradient(90 - ln, 0, 90, 0)
        g.add_color_stop_rgba(0, *main, 0); g.add_color_stop_rgba(.6, *main, .8); g.add_color_stop_rgba(1, *hot, 1)
        ctx.set_source(g); ctx.fill(); ctx.restore()
    ctx.save(); ctx.translate(300, 212); ctx.rotate(math.radians(45)); sword(ctx, EL["steel"], 340); ctx.restore()


def sym_pierce(ctx, P):
    hot, main, deep = P
    ctx.set_line_width(18); ctx.set_source_rgb(*deep); ctx.arc(300, 212, 92, 0, math.tau); ctx.stroke()
    ctx.set_line_width(14); ctx.set_source_rgb(*main); ctx.arc(300, 212, 48, 0, math.tau); ctx.stroke()
    ctx.save(); ctx.translate(256, 256); ctx.rotate(math.radians(-45))
    ctx.set_source_rgb(*GOLD[1]); ctx.rectangle(-170, -9, 290, 18); ctx.fill()
    ctx.move_to(170, 0); ctx.line_to(110, -42); ctx.line_to(122, 0); ctx.line_to(110, 42); ctx.close_path()
    grad_fill(ctx, 110, 0, 170, 0, [main, hot]); ctx.fill()
    for s in (-1, 1):
        ctx.move_to(-170, 0); ctx.line_to(-210, s * 40); ctx.line_to(-150, s * 40); ctx.line_to(-118, 0); ctx.close_path()
        ctx.set_source_rgb(*main); ctx.fill()
    ctx.restore()


def sym_stealth(ctx, P):
    hot, main, deep = P
    ctx.save(); ctx.translate(256, 250)
    ctx.move_to(-170, 0); ctx.curve_to(-90, -110, 90, -110, 170, 0); ctx.curve_to(90, 110, -90, 110, -170, 0); ctx.close_path()
    grad_fill(ctx, 0, -100, 0, 100, [deep, main, deep]); ctx.fill()
    g = cairo.RadialGradient(0, 0, 0, 0, 0, 62)
    g.add_color_stop_rgb(0, 1, 1, 1); g.add_color_stop_rgb(.5, *hot); g.add_color_stop_rgb(1, *main)
    ctx.set_source(g); ctx.arc(0, 0, 58, 0, math.tau); ctx.fill()
    ctx.set_source_rgb(.05, .02, .1); ctx.save(); ctx.scale(.35, 1); ctx.arc(0, 0, 50, 0, math.tau); ctx.restore(); ctx.fill()
    ctx.restore()
    ctx.set_line_width(26); ctx.set_source_rgba(.05, .02, .1, 1); ctx.move_to(110, 90); ctx.line_to(400, 400 - 100); ctx.stroke()
    ctx.save(); ctx.translate(256, 256); ctx.rotate(math.radians(-55))
    ctx.move_to(-190, 0); ctx.line_to(190, -10); ctx.line_to(200, 0); ctx.line_to(190, 10); ctx.close_path()
    grad_fill(ctx, -190, 0, 200, 0, [deep, hot]); ctx.fill(); ctx.restore()


def sym_shieldbash(ctx, P):
    hot, main, deep = P
    for i in range(12):
        a = i / 12 * math.tau
        ctx.save(); ctx.translate(256, 256); ctx.rotate(a)
        ctx.move_to(0, -150); ctx.line_to(12, -215); ctx.line_to(-12, -215); ctx.close_path()
        ctx.set_source_rgb(*hot); ctx.fill(); ctx.restore()
    ctx.save(); ctx.translate(256, 256)
    ctx.move_to(0, -150); ctx.line_to(120, -110); ctx.curve_to(120, 30, 80, 110, 0, 160); ctx.curve_to(-80, 110, -120, 30, -120, -110); ctx.close_path()
    grad_fill(ctx, -120, 0, 120, 0, [deep, main, deep]); ctx.fill_preserve()
    ctx.set_line_width(16); ctx.set_source_rgb(*GOLD[0]); ctx.stroke()
    ctx.set_source_rgb(*GOLD[1]); ctx.arc(0, -10, 42, 0, math.tau); ctx.fill()
    ctx.restore()


def sym_meteor(ctx, P):
    hot, main, deep = P
    ctx.save(); ctx.translate(290, 300); ctx.rotate(math.radians(-50))
    for off, w, ln in ((0, 80, 260), (-50, 30, 190), (50, 30, 180)):
        ctx.move_to(0, off - w); ctx.curve_to(-120, off - w * .7, -230, off - w * .2, -ln, off); ctx.curve_to(-230, off + w * .2, -120, off + w * .7, 0, off + w); ctx.close_path()
        grad_fill(ctx, -ln, 0, 0, 0, [deep, main, hot]); ctx.fill()
    pts = [(math.cos(a) * r, math.sin(a) * r) for a, r in zip(np.linspace(0, math.tau, 9)[:-1], (82, 70, 88, 74, 86, 68, 80, 76))]
    ctx.move_to(*pts[0])
    for p in pts[1:]:
        ctx.line_to(*p)
    ctx.close_path()
    g = cairo.RadialGradient(-20, -20, 5, 0, 0, 90)
    g.add_color_stop_rgb(0, .55, .3, .2); g.add_color_stop_rgb(1, .18, .08, .05)
    ctx.set_source(g); ctx.fill_preserve(); ctx.set_line_width(10); ctx.set_source_rgb(*hot); ctx.stroke()
    ctx.restore()


def sym_chain(ctx, P):
    hot, main, deep = P
    def bolt(pts, w):
        ctx.set_line_join(cairo.LINE_JOIN_MITER)
        ctx.move_to(*pts[0])
        for p in pts[1:]:
            ctx.line_to(*p)
        ctx.set_line_width(w + 16); ctx.set_source_rgba(*main, .6); ctx.stroke_preserve()
        ctx.set_line_width(w); ctx.set_source_rgb(*hot); ctx.stroke()
    bolt([(150, 70), (240, 190), (190, 220), (300, 330), (250, 350), (360, 450)], 16)
    bolt([(240, 190), (350, 150), (420, 200)], 9)
    bolt([(300, 330), (400, 300)], 8)
    for (x, y) in ((420, 200), (400, 300), (360, 450)):
        g = cairo.RadialGradient(x, y, 0, x, y, 34)
        g.add_color_stop_rgba(0, 1, 1, 1, 1); g.add_color_stop_rgba(1, *main, 0)
        ctx.set_source(g); ctx.arc(x, y, 34, 0, math.tau); ctx.fill()


SKILLS = [("화염구", sym_fireball, "fire"), ("서리 고리", sym_frostring, "frost"), ("돌진 베기", sym_charge, "steel"), ("관통 화살", sym_pierce, "wind"),
          ("은신", sym_stealth, "shadow"), ("방패 강타", sym_shieldbash, "steel"), ("운석 낙하", sym_meteor, "fire"), ("연쇄 번개", sym_chain, "storm")]


def symbol_layer(fn, P):
    surf = cairo.ImageSurface(cairo.FORMAT_ARGB32, S, S)
    ctx = cairo.Context(surf)
    ctx.set_antialias(cairo.ANTIALIAS_BEST)
    fn(ctx, P)
    a = np.frombuffer(surf.get_data(), np.uint8).reshape(S, S, 4).astype(np.float32) / 255
    return a  # BGRA 미리곱


def glow(sym, P, k=0.9, sig=18):
    al = sym[..., 3]
    g = cv2.GaussianBlur(al, (0, 0), sig) * k
    col = np.array([P[1][2], P[1][1], P[1][0]], np.float32)
    out = np.zeros_like(sym)
    out[..., :3] = col * g[..., None]
    out[..., 3] = g
    return out


def over(dst, src):  # 둘 다 미리곱 BGRA
    return src + dst * (1 - src[..., 3:4])


def frame_A(sym, P):
    surf = cairo.ImageSurface(cairo.FORMAT_ARGB32, S, S); c = cairo.Context(surf)
    r = 46
    def rr(x, y, w, h, r):
        c.new_path(); c.arc(x + w - r, y + r, r, -math.pi / 2, 0); c.arc(x + w - r, y + h - r, r, 0, math.pi / 2); c.arc(x + r, y + h - r, r, math.pi / 2, math.pi); c.arc(x + r, y + r, r, math.pi, 1.5 * math.pi); c.close_path()
    rr(16, 16, S - 32, S - 32, r); c.set_source_rgba(.04, .035, .05, .78); c.fill()
    g = cairo.RadialGradient(256, 230, 10, 256, 256, 300)
    g.add_color_stop_rgba(0, *P[2], .55); g.add_color_stop_rgba(1, *P[2], 0)
    rr(16, 16, S - 32, S - 32, r); c.set_source(g); c.fill()
    base = np.frombuffer(surf.get_data(), np.uint8).reshape(S, S, 4).astype(np.float32) / 255
    out = over(over(base, glow(sym, P, .7, 22)), sym)
    surf2 = cairo.ImageSurface(cairo.FORMAT_ARGB32, S, S); c = cairo.Context(surf2)
    rr(16, 16, S - 32, S - 32, r)
    grad_fill(c, 0, 0, S, S, [GOLD[0], GOLD[1], GOLD[2], GOLD[1]]); c.set_line_width(12); c.stroke()
    rr(34, 34, S - 68, S - 68, r - 16); c.set_source_rgba(*GOLD[1], .45); c.set_line_width(3); c.stroke()
    fr = np.frombuffer(surf2.get_data(), np.uint8).reshape(S, S, 4).astype(np.float32) / 255
    return over(out, fr)


def frame_B(sym, P):
    surf = cairo.ImageSurface(cairo.FORMAT_ARGB32, S, S); c = cairo.Context(surf)
    g = cairo.RadialGradient(256, 220, 20, 256, 256, 240)
    g.add_color_stop_rgb(0, *[x * .55 for x in P[1]]); g.add_color_stop_rgb(1, *[x * .35 for x in P[2]])
    c.arc(256, 256, 228, 0, math.tau); c.set_source(g); c.fill()
    base = np.frombuffer(surf.get_data(), np.uint8).reshape(S, S, 4).astype(np.float32) / 255
    # 상징을 조금 줄여 원 안에
    m = cv2.getRotationMatrix2D((256, 256), 0, .82)
    sym2 = cv2.warpAffine(sym, m, (S, S))
    out = over(over(base, glow(sym2, P, .8, 18)), sym2)
    surf2 = cairo.ImageSurface(cairo.FORMAT_ARGB32, S, S); c = cairo.Context(surf2)
    c.arc(256, 256, 228, 0, math.tau); grad_fill(c, 0, 0, S, S, [GOLD[0], GOLD[2], GOLD[1], GOLD[2]]); c.set_line_width(24); c.stroke()
    c.arc(256, 256, 210, 0, math.tau); c.set_source_rgba(.1, .06, .02, .8); c.set_line_width(5); c.stroke()
    for i in range(4):  # 네 방향 작은 보석
        a = i / 4 * math.tau - math.pi / 2
        x, y = 256 + math.cos(a) * 228, 256 + math.sin(a) * 228
        c.save(); c.translate(x, y); c.rotate(math.pi / 4); c.rectangle(-14, -14, 28, 28); c.restore()
        c.set_source_rgb(*P[1]); c.fill_preserve(); c.set_source_rgb(*GOLD[0]); c.set_line_width(4); c.stroke()
    # 위쪽 빛 반사
    c.save(); c.arc(256, 256, 205, math.radians(200), math.radians(340)); c.set_source_rgba(1, 1, 1, .18); c.set_line_width(14); c.stroke(); c.restore()
    fr = np.frombuffer(surf2.get_data(), np.uint8).reshape(S, S, 4).astype(np.float32) / 255
    return over(out, fr)


def frame_C(sym, P):
    surf = cairo.ImageSurface(cairo.FORMAT_ARGB32, S, S); c = cairo.Context(surf)
    cut = 60
    def oct_(x0, y0, x1, y1, k):
        c.new_path(); c.move_to(x0 + k, y0); c.line_to(x1 - k, y0); c.line_to(x1, y0 + k); c.line_to(x1, y1 - k); c.line_to(x1 - k, y1); c.line_to(x0 + k, y1); c.line_to(x0, y1 - k); c.line_to(x0, y0 + k); c.close_path()
    oct_(14, 14, S - 14, S - 14, cut)
    g = cairo.LinearGradient(0, 0, 0, S)
    g.add_color_stop_rgb(0, *[x * .75 for x in P[1]]); g.add_color_stop_rgb(1, *[x * .45 for x in P[2]])
    c.set_source(g); c.fill()
    base = np.frombuffer(surf.get_data(), np.uint8).reshape(S, S, 4).astype(np.float32) / 255
    # 상징은 흰빛으로(속성 색 바탕 위)
    w = sym.copy(); lum = np.clip(sym[..., :3].mean(-1, keepdims=True) * 1.6, 0, 1)
    w[..., :3] = np.clip(lum * sym[..., 3:4] * .35 + sym[..., 3:4] * .7, 0, 1) * np.array([1, 1, 1], np.float32)
    sh = np.zeros_like(sym); sh[..., 3] = cv2.GaussianBlur(sym[..., 3], (0, 0), 6) * .7
    sh = np.roll(sh, (8, 8), (0, 1))
    out = over(over(base, sh), w)
    surf2 = cairo.ImageSurface(cairo.FORMAT_ARGB32, S, S); c = cairo.Context(surf2)
    oct_(14, 14, S - 14, S - 14, cut); grad_fill(c, 0, 0, S, S, [GOLD[0], GOLD[1], GOLD[2]]); c.set_line_width(16); c.stroke()
    oct_(36, 36, S - 36, S - 36, cut - 14); c.set_source_rgba(0, 0, 0, .35); c.set_line_width(6); c.stroke()
    fr = np.frombuffer(surf2.get_data(), np.uint8).reshape(S, S, 4).astype(np.float32) / 255
    return over(out, fr)


def to_bgr(img, bg):
    a = img[..., 3:4]
    return (img[..., :3] * 255 + bg * (1 - a)).astype(np.uint8)


def label(img, text, x, y, size=26, col=(230, 220, 200)):
    from PIL import Image, ImageDraw, ImageFont
    pil = Image.fromarray(cv2.cvtColor(img, cv2.COLOR_BGR2RGB))
    d = ImageDraw.Draw(pil)
    font = None
    for f in ("/usr/share/fonts/truetype/noto/NotoSansCJK-Bold.ttc", "/usr/share/fonts/opentype/noto/NotoSansCJK-Bold.ttc", "/usr/share/fonts/truetype/nanum/NanumGothicBold.ttf"):
        if os.path.exists(f):
            font = ImageFont.truetype(f, size); break
    d.text((x, y), text, fill=col, font=font)
    return cv2.cvtColor(np.array(pil), cv2.COLOR_RGB2BGR)


if __name__ == "__main__":
    T = 150
    rows = []
    bg = np.array([22, 20, 24], np.float32)
    canvas = np.full((60 + 3 * (T + 60) + 20, 40 + 8 * (T + 20) + 20, 3), 22, np.uint8)
    canvas = label(canvas, "스킬 아이콘 시안 — 실제 크기(가방·스킬바)는 이보다 작음", 40, 14, 26)
    names = [("A  검정 반투명 + 금테 (의뢰 표시 B2 와 같은 결)", frame_A), ("B  둥근 메달 + 금 고리·보석", frame_B), ("C  속성 색 바탕 + 각진 금테 + 흰 상징", frame_C)]
    for r, (title, fr) in enumerate(names):
        y0 = 60 + r * (T + 60)
        canvas = label(canvas, title, 40, y0, 24, (240, 214, 150))
        for i, (nm, fn, el) in enumerate(SKILLS):
            P = EL[el]
            sym = symbol_layer(fn, P)
            ic = fr(sym, P)
            small = cv2.resize(to_bgr(ic, bg), (T, T), interpolation=cv2.INTER_AREA)
            x0 = 40 + i * (T + 20)
            canvas[y0 + 34:y0 + 34 + T, x0:x0 + T] = small
            canvas = label(canvas, nm, x0 + 4, y0 + 36 + T, 18, (200, 196, 186))
    cv2.imwrite(OUTP, canvas)
    print(OUTP, canvas.shape)
