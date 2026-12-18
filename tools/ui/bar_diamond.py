# 진행 막대(막대 C) 양 끝 마름모 꼭지(12-19): 9-slice 가 로블록스에서 깨져서 꼭지만 따로 그림으로 쓴다
#   python3 tools/ui/bar_diamond.py <출력.png>
import sys
import cairocffi as cairo
from PIL import Image

S, N = 8, 64  # 64×64 로 저장
s = cairo.ImageSurface(cairo.FORMAT_ARGB32, N * S, N * S)
c = cairo.Context(s)
c.scale(S, S)
cx, cy, r = 32, 32, 26


def dia(rr):
    c.new_path()
    c.move_to(cx, cy - rr)
    c.line_to(cx + rr, cy)
    c.line_to(cx, cy + rr)
    c.line_to(cx - rr, cy)
    c.close_path()


# 바깥 어두운 테
dia(r + 2.5)
c.set_source_rgba(0.12, 0.09, 0.05, 1)
c.fill()
# 금 몸통: 위 밝고 아래 진함
dia(r)
g = cairo.LinearGradient(cx - r, cy - r, cx + r, cy + r)
g.add_color_stop_rgba(0, 1.0, 0.92, 0.66, 1)
g.add_color_stop_rgba(0.45, 0.86, 0.68, 0.36, 1)
g.add_color_stop_rgba(1, 0.50, 0.36, 0.16, 1)
c.set_source(g)
c.fill()
# 윗면(빛 받는 쪽) 삼각
c.new_path()
c.move_to(cx, cy - r + 3)
c.line_to(cx + r - 3, cy)
c.line_to(cx - r + 3, cy)
c.close_path()
c.set_source_rgba(1, 0.96, 0.8, 0.28)
c.fill()
# 안쪽 가는 테
dia(r - 6)
c.set_line_width(1.2)
c.set_source_rgba(0.35, 0.24, 0.1, 0.7)
c.stroke()
# 반짝 점
c.arc(cx - 6, cy - 8, 2.2, 0, 6.3)
c.set_source_rgba(1, 1, 0.92, 0.8)
c.fill()
tmp = sys.argv[1] + ".big.png"
s.write_to_png(tmp)
Image.open(tmp).resize((N, N), Image.LANCZOS).save(sys.argv[1])
import os
os.remove(tmp)
