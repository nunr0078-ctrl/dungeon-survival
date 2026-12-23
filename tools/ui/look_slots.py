#!/usr/bin/env python3
"""치장 칸 셋(모자 · 옷 · 등)의 빈 칸 실루엣 — 장비 빈 칸(slot_silhouettes.py)과 같은 마감(옅은 속 + 진한 테두리), 한 장에 256칸 셋.
  python3 tools/ui/look_slots.py 출력.png"""
import sys, os, importlib.util, numpy as np, cairocffi as cairo, cv2
HERE = os.path.dirname(os.path.abspath(__file__))
sp = importlib.util.spec_from_file_location("ss", os.path.join(HERE, "slot_silhouettes.py")); ss = importlib.util.module_from_spec(sp); sp.loader.exec_module(ss)

def mask(draw, N=600):
    s = cairo.ImageSurface(cairo.FORMAT_A8, N, N); c = cairo.Context(s); c.scale(N / 100, N / 100); c.set_source_rgba(1, 1, 1, 1); draw(c); s.flush()
    return np.frombuffer(s.get_data(), np.uint8).reshape(N, s.get_stride())[:, :N].copy()

def hat(c):      # 챙 넓은 탐험가 모자
    c.move_to(4, 66); c.curve_to(14, 60, 22, 60, 29, 60)
    c.curve_to(29, 44, 32, 30, 39, 27); c.curve_to(44, 25, 47, 31, 51, 30); c.curve_to(56, 29, 59, 24, 64, 27)
    c.curve_to(71, 31, 72, 46, 72, 60); c.curve_to(80, 60, 88, 60, 96, 65)
    c.curve_to(90, 76, 70, 80, 50, 80); c.curve_to(30, 80, 10, 77, 4, 66); c.fill()

def shirt(c):    # 소매 달린 웃옷 + 허리띠 아래 자락
    c.move_to(36, 14); c.curve_to(42, 22, 58, 22, 64, 14); c.line_to(76, 19); c.line_to(95, 47); c.line_to(82, 57); c.line_to(73, 46)
    c.line_to(74, 64); c.line_to(79, 90); c.curve_to(62, 95, 38, 95, 21, 90); c.line_to(26, 64); c.line_to(27, 46); c.line_to(18, 57); c.line_to(5, 47); c.line_to(24, 19)
    c.close_path(); c.fill()

def cape(c):     # 망토
    c.move_to(35, 8); c.curve_to(42, 16, 58, 16, 65, 8); c.line_to(74, 14); c.curve_to(80, 38, 86, 64, 92, 88)
    c.curve_to(85, 94, 80, 86, 74, 90); c.curve_to(67, 96, 63, 86, 57, 91); c.curve_to(51, 96, 47, 86, 41, 91); c.curve_to(35, 96, 30, 86, 24, 90); c.curve_to(18, 94, 13, 92, 8, 88)
    c.curve_to(14, 64, 20, 38, 26, 14); c.close_path(); c.fill()

def fold(img, lines):   # 안쪽 주름선
    for p in lines:
        pts = np.array([(x * 2.56 * .84 + 20.5, y * 2.56 * .84 + 20.5) for x, y in p], np.int32)
        a = img[..., 3].copy(); cv2.polylines(a, [pts], False, 150, 2, cv2.LINE_AA); img[..., 3] = np.maximum(img[..., 3], a)
    return img

out = np.zeros((256, 768, 4), np.uint8)
cells = [ss.render(mask(hat)), ss.render(mask(shirt)), ss.render(mask(cape))]
fold(cells[0], [[(29, 62), (50, 66), (72, 62)]])
fold(cells[1], [[(26, 62), (50, 65), (74, 62)], [(50, 22), (50, 62)]])
fold(cells[2], [[(40, 20), (36, 50), (33, 82)], [(50, 20), (50, 50), (49, 84)], [(60, 20), (64, 50), (67, 82)]])
for i, a in enumerate(cells): out[:, i * 256:(i + 1) * 256] = a
cv2.imwrite(sys.argv[1], out); print("ok")
