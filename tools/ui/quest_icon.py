# 오른쪽 메뉴 「퀘스트」 아이콘(12-19) — 기존 메뉴 아이콘(assets/ui/icons, 흰 굵은 선·둥근 끝)과 같은 그림체: 두루마리 + 글줄 두 개
import cairocffi as cairo, math, sys
S = 4; W = 128
s = cairo.ImageSurface(cairo.FORMAT_ARGB32, W * S, W * S); c = cairo.Context(s); c.scale(S, S)
c.set_source_rgba(1, 1, 1, 1); c.set_line_width(11); c.set_line_cap(cairo.LINE_CAP_ROUND); c.set_line_join(cairo.LINE_JOIN_ROUND)
# 종이 몸통
c.move_to(38, 30); c.line_to(38, 96); c.stroke()
c.move_to(92, 30); c.line_to(92, 88); c.stroke()
# 위 말림(가로 원통)
c.move_to(26, 24); c.line_to(98, 24); c.stroke()
c.arc(26, 31, 7, math.pi / 2, 3 * math.pi / 2); c.stroke()
# 아래 말림
c.move_to(38, 102); c.line_to(104, 102); c.stroke()
c.arc(104, 95, 7, -math.pi / 2, math.pi / 2); c.stroke()
# 글줄
c.set_line_width(9)
c.move_to(52, 50); c.line_to(78, 50); c.stroke()
c.move_to(52, 70); c.line_to(72, 70); c.stroke()
out = sys.argv[1]
s.write_to_png(out + "_big.png")
from PIL import Image
Image.open(out + "_big.png").resize((W, W), Image.LANCZOS).save(out)
import os; os.remove(out + "_big.png")
print("ok")
