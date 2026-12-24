# 정수 강화의 후광·바닥 문양 세 겹(흰 빛, 1024): a 바깥 테(눈금·글자무늬) · b 가운데(겹친 원 열둘의 꽃창살) · c 빛살
#   쓰는 곳: client/EssenceHalo. 신전 장미창에서 따온 모양 — 선은 가늘게, 번짐을 같이 구워 부드럽게
import math, sys, numpy as np, cv2, cairocffi as cairo
OUT = sys.argv[1] if len(sys.argv) > 1 else '.'
S = 1024; C = S / 2
def canvas():
    s = cairo.ImageSurface(cairo.FORMAT_ARGB32, S, S); c = cairo.Context(s); c.translate(C, C); c.set_source_rgba(1, 1, 1, 1); c.set_line_cap(cairo.LINE_CAP_ROUND); return s, c
def grab(s): return np.frombuffer(bytes(s.get_data()), np.uint8).reshape(S, S, 4)[..., 3].astype(np.float32) / 255
def bake(name, a, glow=.55, wide=.28):
    q = cv2.resize(a, (256, 256), interpolation=cv2.INTER_AREA)
    g1 = cv2.resize(cv2.GaussianBlur(q, (0, 0), 2.2), (S, S), interpolation=cv2.INTER_CUBIC); g2 = cv2.resize(cv2.GaussianBlur(q, (0, 0), 7), (S, S), interpolation=cv2.INTER_CUBIC)
    y, x = np.mgrid[0:S, 0:S].astype(np.float32); r = np.hypot(x + .5 - C, y + .5 - C) / C
    out = np.clip(1 - (1 - a * .95) * (1 - np.clip(g1 * glow * 1.6, 0, 1)) * (1 - np.clip(g2 * wide * 2.4, 0, 1)), 0, 1) * np.clip((1 - r) / .04, 0, 1)
    cv2.imwrite(f'{OUT}/{name}.png', np.dstack([np.full((S, S), 255, np.uint8)] * 3 + [(out * 255).astype(np.uint8)])); return out
def ring(c, r, w, al=1.0): c.set_line_width(w); c.set_source_rgba(1, 1, 1, al); c.arc(0, 0, r, 0, 7); c.stroke()
# a: 바깥 테
s, c = canvas()
ring(c, 470, 3); ring(c, 456, 1.4, .7); ring(c, 392, 2.4); ring(c, 382, 1.2, .55)
for i in range(96):
    a = i * math.pi / 48; big = i % 8 == 0; c.set_line_width(2.4 if big else 1.3); c.set_source_rgba(1, 1, 1, 1 if big else .6)
    r0 = 456 if big else 456; r1 = 440 if big else 448; c.move_to(r0 * math.cos(a), r0 * math.sin(a)); c.line_to(r1 * math.cos(a), r1 * math.sin(a)); c.stroke()
rng = np.random.default_rng(7)
for i in range(24): # 지어낸 글자무늬(세로줄 + 가지 + 호)
    c.save(); c.rotate(i * math.pi / 12); c.translate(0, -416); c.set_source_rgba(1, 1, 1, .95); c.set_line_width(3)
    k = i % 6
    if k in (0, 2, 3, 5): c.move_to(0, -15); c.line_to(0, 15); c.stroke()
    if k == 0: c.arc(0, -4, 9, math.pi * .1, math.pi * .9); c.stroke()
    if k == 1: c.arc(0, 0, 11, -math.pi * .8, math.pi * .5); c.stroke(); c.arc(0, 0, 2.6, 0, 7); c.fill()
    if k == 2: c.move_to(-10, -8); c.line_to(0, 2); c.line_to(10, -8); c.stroke()
    if k == 3: c.move_to(-9, 9); c.line_to(9, 1); c.stroke(); c.move_to(-9, -3); c.line_to(9, -11); c.stroke()
    if k == 4: c.arc(-5, 0, 10, -1.2, 1.2); c.stroke(); c.arc(5, 0, 10, math.pi - 1.2, math.pi + 1.2); c.stroke()
    if k == 5: c.arc(0, 8, 7, math.pi, 2 * math.pi); c.stroke(); c.arc(0, -15, 2.4, 0, 7); c.fill()
    c.restore()
for i in range(12): # 테 위의 작은 빛 점
    a = i * math.pi / 6 + math.pi / 24; c.arc(431 * 1.09 * math.cos(a), 431 * 1.09 * math.sin(a), 5, 0, 7); c.fill()
A = bake('ess_halo_a', grab(s))
# b: 꽃창살 — 겹친 원 열둘 + 꽃잎 아치
s, c = canvas()
for i in range(12):
    a = i * math.pi / 6; c.set_line_width(2.2); c.set_source_rgba(1, 1, 1, .8); c.arc(205 * math.cos(a), 205 * math.sin(a), 205, 0, 7); c.stroke()
ring(c, 418, 3); ring(c, 408, 1.3, .6); ring(c, 150, 2.2, .9); ring(c, 141, 1.1, .5)
for i in range(12):
    a = i * math.pi / 6 + math.pi / 12; c.save(); c.rotate(a); c.set_line_width(2.6); c.set_source_rgba(1, 1, 1, .95)
    c.move_to(418, 0); c.curve_to(455, 26, 478, 14, 500, 0); c.curve_to(478, -14, 455, -26, 418, 0); c.stroke(); c.arc(300, 0, 6, 0, 7); c.fill(); c.restore()
B = grab(s); y, x = np.mgrid[0:S, 0:S]; r = np.hypot(x + .5 - C, y + .5 - C); B = B * np.clip((r - 128) / 14, 0, 1)
B = bake('ess_halo_b', B)
# c: 빛살 — 굵기·길이·세기가 다 다른 끝이 스러지는 살
th = np.arctan2(y + .5 - C, x + .5 - C); R = r / C; a = np.zeros((S, S), np.float32)
for i in range(56):
    ph = i * 2 * math.pi / 56 + rng.uniform(-.03, .03); main = i % 7 == 0; mid = i % 7 in (3, 4)
    L = (.96 if main else .74 if mid else .5) * rng.uniform(.88, 1.04); w = (.030 if main else .020 if mid else .013) * rng.uniform(.8, 1.2)
    d = np.abs((th - ph + math.pi) % (2 * math.pi) - math.pi); f = np.clip((R - .2) / .08, 0, 1) * np.clip((L - R) / max(L - .3, .05), 0, 1) ** 1.5
    a = np.maximum(a, np.exp(-(d / (w * (1.15 - .75 * np.clip(R / L, 0, 1)))) ** 2) * f * (1 if main else .75 if mid else .5))
a = np.maximum(a, .30 * np.exp(-((R - .27) / .10) ** 2)); Cc = bake('ess_halo_c', a.astype(np.float32), .3, .3)
if len(sys.argv) > 2:
    bg = lambda o, col: (np.dstack([o] * 3) * np.array(col, np.float32)).astype(np.uint8)
    m = np.clip(bg(A, (255, 190, 120)).astype(int) + bg(np.asarray(cv2.warpAffine(B, cv2.getRotationMatrix2D((C, C), 0, .84), (S, S))), (255, 210, 160)) + bg(Cc, (255, 170, 90)), 0, 255).astype(np.uint8)
    cv2.imwrite(sys.argv[2], np.hstack([cv2.resize(q, (512, 512), interpolation=cv2.INTER_AREA) for q in (bg(A, (255,) * 3), bg(B, (255,) * 3), bg(Cc, (255,) * 3), m)]))
