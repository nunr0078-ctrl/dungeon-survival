# 진행 막대 그림 조각(12-19, 사용자 「게이지바도 너무 별로 — 다른 게임은 어떻게 하나」): 9-slice 로 늘려 쓰는 조각들
#   track   : 어두운 홈(위쪽 안쪽 그림자 + 아래 가는 금빛 반사선) — 둥근 알약
#   fill_*  : 채움(위 밝고 아래 진한 세로 그라데이션 + 위쪽 광택 줄) — gold · green(완료) · violet(영혼석·특별)
#   tip     : 채움 끝에 붙는 부드러운 빛
#   frame   : 장식 테(양 끝 마름모 꼭지 + 가는 금테) — 시안 C
#   python3 tools/ui/bar_parts.py <출력 폴더>
import math, os, sys
import cairocffi as cairo

S = 4  # 4배로 그린 뒤 줄임
OUT = sys.argv[1] if len(sys.argv) > 1 else "/tmp/bar_parts"
os.makedirs(OUT, exist_ok=True)


def pill(ctx, x, y, w, h):
    r = h / 2
    ctx.new_path()
    ctx.arc(x + r, y + r, r, math.pi / 2, 3 * math.pi / 2)
    ctx.arc(x + w - r, y + r, r, -math.pi / 2, math.pi / 2)
    ctx.close_path()


def surface(w, h):
    s = cairo.ImageSurface(cairo.FORMAT_ARGB32, w * S, h * S)
    c = cairo.Context(s)
    c.scale(S, S)
    return s, c


def save(s, name, w, h):
    from PIL import Image
    p = os.path.join(OUT, name + "_big.png")
    s.write_to_png(p)
    Image.open(p).resize((w * 2, h * 2), Image.LANCZOS).save(os.path.join(OUT, name + ".png"))
    os.remove(p)


def hexc(h, a=1.0):
    h = h.lstrip("#")
    return (int(h[0:2], 16) / 255, int(h[2:4], 16) / 255, int(h[4:6], 16) / 255, a)


W, H = 128, 16
# 홈
s, c = surface(W, H)
pill(c, 0.5, 0.5, W - 1, H - 1)
g = cairo.LinearGradient(0, 0, 0, H)
g.add_color_stop_rgba(0, *hexc("05050a"))
g.add_color_stop_rgba(0.45, *hexc("121016"))
g.add_color_stop_rgba(1, *hexc("1c1820"))
c.set_source(g)
c.fill_preserve()
c.set_line_width(1)
c.set_source_rgba(*hexc("6b5a3a", 0.9))
c.stroke()
pill(c, 2, H - 4.2, W - 4, 2.2)  # 아래 반사
c.set_source_rgba(*hexc("d6b46c", 0.10))
c.fill()
save(s, "bar_track", W, H)

for name, top, mid, bot in (("gold", "ffe7a3", "e0a63d", "8a5a12"), ("green", "c9f2a0", "7cc24e", "3a6e1d"), ("violet", "e2ccff", "9a6cf0", "4b2a9a")):
    s, c = surface(W, H)
    pill(c, 1.5, 1.5, W - 3, H - 3)
    g = cairo.LinearGradient(0, 0, 0, H)
    g.add_color_stop_rgba(0, *hexc(top))
    g.add_color_stop_rgba(0.5, *hexc(mid))
    g.add_color_stop_rgba(1, *hexc(bot))
    c.set_source(g)
    c.fill()
    pill(c, 4, 3, W - 8, 3)  # 광택 줄
    c.set_source_rgba(1, 1, 1, 0.38)
    c.fill()
    save(s, "bar_fill_" + name, W, H)

# 끝 빛
s, c = surface(32, 32)
g = cairo.RadialGradient(16, 16, 0, 16, 16, 16)
g.add_color_stop_rgba(0, 1, 0.95, 0.8, 0.95)
g.add_color_stop_rgba(0.3, 1, 0.8, 0.4, 0.5)
g.add_color_stop_rgba(1, 1, 0.7, 0.2, 0)
c.set_source(g)
c.paint()
save(s, "bar_tip", 32, 32)

# 장식 테(양 끝 마름모)
FW, FH = 160, 24
s, c = surface(FW, FH)
y0, y1 = 6, FH - 6
c.rectangle(14, y0, FW - 28, y1 - y0)
c.set_source_rgba(*hexc("05050a"))
c.fill_preserve()
c.set_line_width(1.2)
c.set_source_rgba(*hexc("b2965f"))
c.stroke()
for cx in (10, FW - 10):
    c.new_path()
    c.move_to(cx, 2); c.line_to(cx + 8, FH / 2); c.line_to(cx, FH - 2); c.line_to(cx - 8, FH / 2); c.close_path()
    g = cairo.LinearGradient(0, 0, 0, FH)
    g.add_color_stop_rgba(0, *hexc("ffe7a3")); g.add_color_stop_rgba(1, *hexc("8a5a12"))
    c.set_source(g)
    c.fill_preserve()
    c.set_source_rgba(*hexc("3a2a10"))
    c.set_line_width(1)
    c.stroke()
save(s, "bar_frame", FW, FH)
print("ok", OUT)
