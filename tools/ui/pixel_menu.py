# 오른쪽 메뉴 열 칸의 그림(12-23 사용자 「정수 2배·경험치 2배·골드·영혼석 그림마냥 싹, 지금 너무 칙칙해 보임」)
#   금화·영혼석(pixel_coins.py)과 같은 32픽셀 · 어두운 테 · 왼쪽 위에서 오는 빛
#   python3 tools/ui/pixel_menu.py <출력 폴더>  → a_<이름>(색 동전 + 물건) · b_<이름>(물건 그대로) · c_<이름>(어두운 금테 동전 + 물건)
import math, os, sys
import cairocffi as cairo
from PIL import Image
OUT = sys.argv[1] if len(sys.argv) > 1 else "/tmp/pixel_menu"
os.makedirs(OUT, exist_ok=True)
HERE = os.path.dirname(os.path.abspath(__file__))
sys.argv = [sys.argv[0], OUT]
exec(open(os.path.join(HERE, "pixel_coins.py")).read().split("GOLD = dict(")[0])


def rgb(h): return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


# 24×24 자리에 도형으로 적고, 원하는 크기로 계단지게(안티앨리어싱 없이) 찍는다 → 큰 그림·작은 문양이 같은 모양
class Pen:
    def __init__(self, n):
        self.n = n
        self.s = cairo.ImageSurface(cairo.FORMAT_ARGB32, n, n)
        self.c = cairo.Context(self.s); self.c.set_antialias(cairo.ANTIALIAS_NONE); self.c.scale(n / 24, n / 24)

    def col(self, h):
        self.c.set_source_rgb(*[v / 255 for v in rgb(h)])

    def poly(self, h, *p):
        self.col(h); self.c.new_path(); self.c.move_to(*p[0]); [self.c.line_to(*q) for q in p[1:]]; self.c.close_path(); self.c.fill()

    def rect(self, h, x, y, w, k): self.poly(h, (x, y), (x + w, y), (x + w, y + k), (x, y + k))

    def disc(self, h, x, y, r, ry=None):
        self.col(h); self.c.save(); self.c.translate(x, y); self.c.scale(1, (ry or r) / r); self.c.arc(0, 0, r, 0, 7); self.c.restore(); self.c.fill()

    def ring(self, h, x, y, r, w): self.col(h); self.c.set_line_width(w); self.c.new_path(); self.c.arc(x, y, r, 0, 7); self.c.stroke()

    def arc(self, h, x, y, r, a, b, w): self.col(h); self.c.set_line_width(w); self.c.new_path(); self.c.arc(x, y, r, a, b); self.c.stroke()

    def img(self, outline=None):
        self.s.flush(); d = bytes(self.s.get_data()); st = self.s.get_stride(); im = Image.new("RGBA", (self.n, self.n)); px = im.load()
        for y in range(self.n):
            for x in range(self.n):
                b, g, r, a = d[y * st + x * 4:y * st + x * 4 + 4]
                if a > 127: px[x, y] = (r, g, b, 255)
        if outline:
            o = Image.new("RGBA", (self.n + 2, self.n + 2)); o.alpha_composite(im, (1, 1)); q = o.load(); src = o.copy().load()
            for y in range(self.n + 2):
                for x in range(self.n + 2):
                    if src[x, y][3] == 0 and any(0 <= x + a < self.n + 2 and 0 <= y + b < self.n + 2 and src[x + a, y + b][3] for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                        q[x, y] = (*rgb(outline), 255)
            return o
        return im


def bag(p):  # 가죽 배낭
    p.arc("7a4a22", 12, 5.6, 3.4, math.pi, 2 * math.pi, 1.8)
    p.poly("a5662e", (5, 6), (19, 6), (21, 9), (21, 22), (19, 23.5), (5, 23.5), (3, 22), (3, 9))
    p.poly("7f4a1f", (15, 6), (19, 6), (21, 9), (21, 22), (19, 23.5), (15, 23.5))
    p.poly("cf8a45", (4.4, 6), (19.6, 6), (21, 9), (21, 13), (18, 15.5), (6, 15.5), (3, 13), (3, 9))
    p.poly("e8ab68", (4.4, 6), (12, 6), (10, 9), (3, 11), (3, 9))
    p.rect("5e3412", 5.6, 17.4, 12.8, 4.2); p.rect("b97439", 6.6, 18.2, 10.8, 2.6)
    p.rect("ffd45e", 10.2, 12.4, 3.6, 4.8); p.rect("9c6516", 11.2, 14, 1.6, 1.8)


def shield(p):  # 푸른 강철 방패 + 금테
    P = [(12, .8), (21.4, 3.6), (21.4, 11.6), (18, 18.6), (12, 23.4), (6, 18.6), (2.6, 11.6), (2.6, 3.6)]
    p.poly("d79a2b", *P); p.poly("ffd76a", (12, .8), (2.6, 3.6), (2.6, 11.6), (4.4, 15.4), (5, 5.2), (12, 3.2))
    p.poly("4f86c6", (12, 3.6), (18.8, 5.6), (18.8, 11.4), (16, 17), (12, 20.4), (8, 17), (5.2, 11.4), (5.2, 5.6))
    p.poly("8fc0ee", (12, 3.6), (12, 20.4), (8, 17), (5.2, 11.4), (5.2, 5.6))
    p.poly("ffe08a", (12, 7), (14.4, 11), (12, 15), (9.6, 11))


def stats(p):  # 오르는 막대 셋 + 화살표
    for x, h, a, b in ((2, 8, "e2574a", "a3312b"), (8.6, 13, "f2b83c", "b97a1c"), (15.2, 18.4, "5cc86a", "2b8a42")):
        p.rect(a, x, 23 - h, 6, h); p.rect(b, x + 4, 23 - h, 2, h)
    p.rect("ffb0a4", 2, 15, 4, 1.4); p.rect("ffe7a0", 8.6, 10, 4, 1.4); p.rect("b8f2b4", 15.2, 4.6, 4, 1.4)
    p.poly("fff3c4", (1.6, 10.6), (8, 4.4), (6, 2.4), (12.4, 1.4), (11.4, 7.6), (9.6, 5.9), (3.2, 12.2))


def skill(p):  # 번개
    p.poly("f2a81e", (13.6, .6), (4, 13.4), (10.4, 13.4), (7.6, 23.4), (20, 9.4), (13.4, 9.4), (17.6, .6))
    p.poly("ffd84a", (13.6, .6), (4, 13.4), (10.4, 13.4), (9, 18), (15.8, 9.6), (10.6, 10.6), (16.2, .6))
    p.poly("fff6c0", (13.6, .6), (8.4, 7.6), (6.6, 11.6), (8.4, 11.4), (14.8, .6))


def quest(p):  # 두루마리 + 붉은 봉랍
    p.rect("e9d3a0", 5, 3, 14, 18); p.rect("cbb077", 15.6, 3, 3.4, 18); p.rect("fbeecb", 5, 3, 3, 18)
    for y in (4.4,): p.rect("c89a55", 2.6, 1, 18.8, 4.2); p.rect("f3d99c", 3.6, 1, 14, 1.5); p.rect("8d6430", 2.6, 1, 2, 4.2); p.rect("8d6430", 19.4, 1, 2, 4.2)
    p.rect("c89a55", 2.6, 18.8, 18.8, 4.2); p.rect("f3d99c", 3.6, 18.8, 14, 1.5); p.rect("8d6430", 2.6, 18.8, 2, 4.2); p.rect("8d6430", 19.4, 18.8, 2, 4.2)
    for y, w in ((7.4, 8.6), (10, 7), (12.6, 4)): p.rect("8a6a3c", 7, y, w, 1.2)
    p.disc("c22d2a", 15.4, 14.6, 3); p.disc("f0675a", 14.7, 13.9, 1.3)


def essence(p):  # 정수: 둥근 구
    p.disc("5b1c9c", 12, 12, 11); p.disc("8a35d6", 11.4, 11.4, 9.8); p.disc("b765f5", 10.2, 10, 7.4); p.disc("dca6ff", 8.8, 8.2, 4.4)
    p.rect("ffffff", 6.4, 5.6, 3.4, 1.6); p.rect("ffffff", 5.6, 7, 1.6, 2)
    p.poly("ffe9ff", (16.6, 13), (17.6, 16), (20.4, 17), (17.6, 18), (16.6, 21), (15.6, 18), (12.8, 17), (15.6, 16))


def party(p):  # 두 사람
    p.poly("2f8a4c", (13, 22.6), (13, 16), (15, 13.4), (20.6, 13.4), (22.8, 16), (22.8, 22.6)); p.disc("e9b98c", 17.6, 8.4, 3.9); p.poly("6b3f1e", (13.6, 8), (14, 4.6), (17.6, 3.4), (21.4, 4.8), (21.6, 8), (19, 6.6))
    p.poly("2a5fae", (1.2, 23.6), (1.2, 16.8), (3.6, 13.4), (11.6, 13.4), (14, 16.8), (14, 23.6)); p.poly("5b98e6", (1.2, 23.6), (1.2, 16.8), (3.6, 13.4), (7.6, 13.4), (6, 23.6))
    p.disc("f3c99e", 7.6, 7.8, 4.7); p.poly("d9992e", (2.8, 7.6), (3, 3.6), (7.6, 1.8), (12.2, 3.8), (12.4, 7.8), (9.4, 5.6)); p.rect("3a2412", 6, 8.2, 1.3, 1.6); p.rect("3a2412", 9.2, 8.2, 1.3, 1.6)


def race(p):  # 뿔 달린 투구(바바리안)
    p.poly("f1e3bf", (5, 10.6), (1.6, 8.6), (.4, 4.8), (1.2, .8), (3, 4.2), (6.8, 6.6)); p.poly("d6bf8a", (19, 10.6), (22.4, 8.6), (23.6, 4.8), (22.8, .8), (21, 4.2), (17.2, 6.6))
    p.poly("8d97a6", (4.4, 13), (5.4, 7), (9, 3.6), (15, 3.6), (18.6, 7), (19.6, 13), (19.6, 20), (16.4, 23.4), (7.6, 23.4), (4.4, 20))
    p.poly("c9d2de", (4.4, 13), (5.4, 7), (9, 3.6), (12, 3.6), (9.4, 11), (7.6, 23.4), (4.4, 20)); p.poly("5d6675", (16.6, 5), (18.6, 7), (19.6, 13), (19.6, 20), (16.4, 23.4))
    p.rect("d79a2b", 10.8, 3.6, 2.4, 10); p.rect("ffd76a", 10.8, 3.6, 1.1, 9); p.rect("1c1a20", 6.4, 13, 11.2, 3.2); p.rect("1c1a20", 10.9, 15, 2.2, 7)
    p.rect("ff6a4a", 7.8, 13.8, 2, 1.6); p.rect("ff6a4a", 14.2, 13.8, 2, 1.6)


def shop(p):  # 붉은 차양 가게
    p.rect("8a5426", 3.4, 11, 17.2, 12); p.rect("b0743a", 3.4, 11, 4, 12); p.rect("4a2a10", 6, 13, 7, 6); p.rect("ffd45e", 6.8, 13.8, 5.4, 4.4); p.rect("5e3412", 15, 13.4, 4.2, 9.6)
    p.poly("d8403a", (4, 1.6), (20, 1.6), (23, 9), (1, 9))
    for i in (1, 3): p.poly("fff0dc", (4 + 3.2 * i, 1.6), (4 + 3.2 * (i + 1), 1.6), (1 + 4.4 * (i + 1), 9), (1 + 4.4 * i, 9))
    for i in range(5): p.disc("d8403a" if i % 2 == 0 else "fff0dc", 3.2 + 4.4 * i, 9, 2.2)
    p.rect("ff8478", 4.2, 1.6, 2.8, 1.4)


def gear(p):  # 톱니
    for i in range(8):
        a = i * math.pi / 4 + .0; c, s = math.cos(a), math.sin(a); f = lambda r, w: (12 + c * r - s * w, 12 + s * r + c * w)
        p.poly("8a94a4" if i in (0, 1, 2, 7) else "bcc6d4", f(6, 2.9), f(11.6, 2.1), f(11.6, -2.1), f(6, -2.9))
    p.disc("9aa5b5", 12, 12, 8.4); p.disc("d3dbe6", 10.6, 10.6, 5.8); p.disc("9aa5b5", 12, 12, 5); p.poly("23262e", (10, 8.6), (14, 8.6), (15.4, 10), (15.4, 14), (14, 15.4), (10, 15.4), (8.6, 14), (8.6, 10))


ITEMS = [("bag", bag), ("equip", shield), ("stats", stats), ("skill", skill), ("quest", quest), ("essence", essence), ("party", party), ("race", race), ("shop", shop), ("settings", gear)]


def pal(face, hi, lo, rim, rhi, rlo, groove, out): return dict(outline=out, rim=rim, rim_hi=rhi, rim_lo=rlo, groove=groove, face=face, face_hi=hi, face_lo=lo, mark="ffffff", mark_hi="ffffff", mark_lo=groove, spark="ffffff")


GREEN = pal("3a8f5a", "6cc487", "236541", "4bb072", "9be8b0", "236541", "113a24", "071c11")
CRIM = pal("a3282c", "d2524e", "741619", "d0484a", "ff9a90", "741619", "4a0d10", "240507")
NAVY = pal("2f4a86", "5677bd", "1f3260", "4c70bb", "a3c2ff", "1f3260", "111d3c", "080e1e")
BLUE = pal("2f78cf", "68acf2", "1d5299", "4a97ea", "a9d6ff", "1d5299", "0e3164", "071832")
WINE = pal("7c3f4c", "ab6673", "562833", "a45a68", "e2a3ae", "562833", "35161d", "1a0a0e")
TEAL = pal("2aa5b8", "69d8dc", "16748c", "2391a6", "7fe6ea", "125c72", "0b3f52", "06222c")
SAND = pal("d8b06a", "f4d79c", "a9803e", "e8c582", "fff0c4", "a9803e", "6b4d1f", "33240d")
RUST = pal("b4562a", "e08a56", "83391a", "d67442", "ffbb8e", "83391a", "52200c", "290f05")
MINT = pal("45a894", "83d9c6", "2c7566", "62c4b0", "b4f5e8", "2c7566", "164238", "0a201b")
PLUM = pal("5b4a90", "8b79c4", "3e3168", "7b68b8", "c4b6f2", "3e3168", "241b42", "110c21")
COIN = dict(bag=GREEN, equip=CRIM, stats=NAVY, skill=BLUE, quest=WINE, essence=TEAL, party=SAND, race=RUST, shop=MINT, settings=PLUM)
DARK = pal("26232c", "3a3542", "17151b", "d79a2b", "ffd76a", "9c6516", "0e0c10", "1c1206")


def save(im, n): im.resize((im.width * 8, im.height * 8), Image.NEAREST).save(os.path.join(OUT, n + ".png"))


for n, f in ITEMS:
    p = Pen(30); f(p); save(p.img("1a1210"), "b_" + n)
    base = coin(COIN[n], lambda px, q: None, "tmp").resize((32, 32), Image.NEAREST)
    e = Pen(18); f(e); base.alpha_composite(e.img(COIN[n]["outline"]), (6, 6)); save(base, "a_" + n)
    base = coin(DARK, lambda px, q: None, "tmp").resize((32, 32), Image.NEAREST)
    e = Pen(17); f(e); base.alpha_composite(e.img("0a080a"), (6, 6)); save(base, "c_" + n)
