# 마법사 마법진 세 겹(12-23 피드백 3차 「이펙트도 더 성의없어짐」) — 겹마다 따로 돌게 낱장으로: 바깥 룬 띠 · 가운데 별 · 안쪽 핵
#   흰 선 + 투명 바탕(색은 게임에서 입힘). 선은 굵기를 섞고 가장자리에 옅은 번짐. 룬은 매칭 발판·포탈과 같은 글자
#   python3 tools/vfx_magic_circle.py <출력 폴더>
import math, os, sys
import cairocffi as cairo
import numpy as np
from PIL import Image, ImageFilter

N = 1024
OUT = sys.argv[1] if len(sys.argv) > 1 else "/tmp/mc"
os.makedirs(OUT, exist_ok=True)
RUNES = {
    "f": [((.2, 0), (.2, 1.6)), ((.2, 1.05), (.8, 1.6)), ((.2, .6), (.8, 1.15))], "u": [((.15, 0), (.15, 1.6)), ((.15, 1.6), (.85, 1.0)), ((.85, 1.0), (.85, 0))],
    "a": [((.25, 0), (.25, 1.6)), ((.25, 1.6), (.8, 1.15)), ((.25, 1.05), (.8, .6))], "r": [((.2, 0), (.2, 1.6)), ((.2, 1.6), (.8, 1.25)), ((.8, 1.25), (.2, .85)), ((.2, .85), (.85, 0))],
    "k": [((.75, 1.45), (.2, .8)), ((.2, .8), (.75, .15))], "h": [((.15, 0), (.15, 1.6)), ((.85, 0), (.85, 1.6)), ((.15, 1.1), (.85, .55))],
    "n": [((.5, 0), (.5, 1.6)), ((.15, 1.05), (.85, .6))], "s": [((.75, 1.6), (.25, 1.1)), ((.25, 1.1), (.75, .65)), ((.75, .65), (.25, 0))],
    "t": [((.5, 0), (.5, 1.6)), ((.5, 1.6), (.1, 1.15)), ((.5, 1.6), (.9, 1.15))], "m": [((.1, 0), (.1, 1.6)), ((.9, 0), (.9, 1.6)), ((.1, 1.6), (.9, .9)), ((.9, 1.6), (.1, .9))],
    "l": [((.35, 0), (.35, 1.6)), ((.35, 1.6), (.8, 1.1))], "o": [((.15, 0), (.75, .75)), ((.85, 0), (.25, .75)), ((.25, .75), (.5, 1.55)), ((.75, .75), (.5, 1.55))],
}
C = N / 2


def new():
    s = cairo.ImageSurface(cairo.FORMAT_ARGB32, N, N)
    c = cairo.Context(s)
    c.set_line_cap(cairo.LINE_CAP_ROUND)
    c.translate(C, C)
    return s, c


def ring(c, r, w, a=1.0, gaps=0, gap=0.05, rot=0):
    c.set_source_rgba(1, 1, 1, a)
    c.set_line_width(w)
    if not gaps:
        c.arc(0, 0, r, 0, 2 * math.pi)
        c.stroke()
        return
    for i in range(gaps):
        t = 2 * math.pi * i / gaps + rot
        c.arc(0, 0, r, t + gap, t + 2 * math.pi / gaps - gap)
        c.stroke()


def line(c, p, q, w, a=1.0):
    c.set_source_rgba(1, 1, 1, a)
    c.set_line_width(w)
    c.move_to(*p)
    c.line_to(*q)
    c.stroke()


def pol(r, t):
    return r * math.cos(t), r * math.sin(t)


def rune(c, k, r, t, s, w, a=1.0):
    c.save()
    c.rotate(t + math.pi / 2)
    c.translate(0, -r)
    for p, q in RUNES[k]:
        line(c, ((p[0] - .5) * s, (.8 - p[1]) * s), ((q[0] - .5) * s, (.8 - q[1]) * s), w, a)
    c.restore()


def diamond(c, r, t, s, fill=True, w=4):
    c.save()
    c.rotate(t)
    c.translate(r, 0)
    c.move_to(s * 1.5, 0); c.line_to(0, s); c.line_to(-s * 1.5, 0); c.line_to(0, -s); c.close_path()
    c.set_source_rgba(1, 1, 1, 1)
    if fill:
        c.fill()
    else:
        c.set_line_width(w); c.stroke()
    c.restore()


def save(s, name, glow=(5, .55, 18, .38)):
    a = np.frombuffer(s.get_data(), np.uint8).reshape(N, N, 4)[..., 3]
    im = Image.fromarray(a.copy())
    g1 = np.asarray(im.filter(ImageFilter.GaussianBlur(glow[0])), np.float32) * glow[1] * 1.6
    g2 = np.asarray(im.filter(ImageFilter.GaussianBlur(glow[2])), np.float32) * glow[3] * 2.2
    al = np.clip(np.maximum(np.asarray(im, np.float32), g1 + g2), 0, 255)
    out = np.zeros((N, N, 4), np.uint8)
    out[..., :3] = 255
    out[..., 3] = al.astype(np.uint8)
    Image.fromarray(out).save(os.path.join(OUT, name + ".png"))


# 바깥: 굵은 테 · 가는 테 · 룬 24자 · 눈금 · 마름모 여덟(테 밖으로 살짝 나온다)
s, c = new()
ring(c, 452, 9)
ring(c, 432, 2.5, .8)
ring(c, 342, 5)
ring(c, 326, 2, .7)
keys = "furknhstmaol" * 2
for i, k in enumerate(keys):
    rune(c, k, 387, 2 * math.pi * i / 24, 40, 6.5)
for i in range(96):
    t = 2 * math.pi * i / 96
    if i % 4:
        line(c, pol(440, t), pol(446, t), 2, .7)
    if i % 12 == 6:
        line(c, pol(344, t), pol(430, t), 2, .55)
for i in range(8):
    t = 2 * math.pi * i / 8 + math.pi / 8
    diamond(c, 468, t, 13)
    ring(c, 482, 4, .9, gaps=8, gap=.30, rot=math.pi / 8) if i == 0 else None
save(s, "mc_outer")

# 가운데: 네모 셋을 겹친 열두 꼭짓점 별 + 꼭짓점 고리 + 안쪽 호
s, c = new()
R = 440
for j in range(3):
    pts = [pol(R, math.pi / 2 * i + math.pi / 6 * j) for i in range(4)]
    for i in range(4):
        line(c, pts[i], pts[(i + 1) % 4], 6 if j == 0 else 3.5, 1 if j == 0 else .8)
for i in range(12):
    t = math.pi / 6 * i
    big = i % 3 == 0
    c.set_operator(cairo.OPERATOR_CLEAR); c.arc(*pol(R, t), 34 if big else 16, 0, 2 * math.pi); c.fill(); c.set_operator(cairo.OPERATOR_OVER)
    c.set_source_rgba(1, 1, 1, 1); c.set_line_width(5 if big else 3.5); c.arc(*pol(R, t), 31 if big else 14, 0, 2 * math.pi); c.stroke()
    if big:
        rune(c, "stmo"[i // 3], R, t, 24, 5)
    else:
        c.arc(*pol(R, t), 5, 0, 2 * math.pi); c.fill()
ring(c, 312, 5, 1, gaps=4, gap=.16, rot=math.pi / 4)
ring(c, 226, 7)
ring(c, 210, 2.5, .8)
for i in range(4):
    t = math.pi / 2 * i + math.pi / 4
    diamond(c, 312, t, 17)
    line(c, pol(230, t), pol(286, t), 3, .8)
save(s, "mc_star")

# 핵: 뾰족한 여덟 갈래 별(안이 비침) + 초승달 셋 + 점
s, c = new()
ring(c, 430, 12)
ring(c, 398, 4, .8)
for i in range(8):
    t = math.pi / 4 * i
    L, w = (370, .20) if i % 2 == 0 else (240, .26)
    c.move_to(*pol(L, t)); c.line_to(*pol(110, t + w)); c.line_to(0, 0); c.line_to(*pol(110, t - w)); c.close_path()
    c.set_source_rgba(1, 1, 1, .95 if i % 2 == 0 else .55); c.fill()
for i in range(3):
    t = 2 * math.pi * i / 3 + .3
    ring_r = 300
    c.set_source_rgba(1, 1, 1, .9); c.set_line_width(16); c.arc(0, 0, ring_r, t, t + 1.1); c.stroke()
for i in range(24):
    t = 2 * math.pi * i / 24
    line(c, pol(402, t), pol(424, t), 5, .9)
save(s, "mc_core", (7, .6, 26, .5))
