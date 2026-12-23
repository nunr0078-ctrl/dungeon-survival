# 화면 아래 막대(체력·영혼력·기력) 그림 — 지금 창(UIKit.panel)과 같은 말로: 가는 금줄 1칸 + 검은 틈 + 색. 새 장식을 만들지 않고 창의 모서리 표시만 가져온다
#   12-23 사용자: 1차 미늘·발톱 「치장이 과해, 얇고 퀄리티있게」 → 2차 금속 창날 「얇은 금테처럼 두르라고, 지금 UI들하고 통일해야지」 → 3차 = 이것
#   고른 것(12-23): 「다」 = 금줄 두 겹, 꺾쇠 없음 · 이름 글자 대신 픽셀 그림(pixel_vital.py)
#   막대 하나 = 세 장: back(어두운 홈) · fill(색, 온 길이) · frame(금줄). 게임에서는 fill 바깥 칸(ClipsDescendants)의 폭만 줄여 자름(9-slice 안 씀)
#   python3 tools/ui/hud_bars.py <출력 폴더>  → <안>_<hp|soul|st>_<back|fill|frame>.png  (2배 크기, 둘레 여백 MX·MY)
import math, os, sys
import cairocffi as cairo
import numpy as np
from PIL import Image

OUT = sys.argv[1] if len(sys.argv) > 1 else "/tmp/hud_bars"
os.makedirs(OUT, exist_ok=True)
K, S = 2, 4
MX, MY = 12, 8
GAP = 2.0                                   # 색과 금줄 사이 검은 틈
SIZES = dict(hp=(628, 16), soul=(309, 13), st=(309, 13))  # 바깥 끝에서 끝까지 길이(스킬 줄 폭과 같게) · 색 높이
GOLD, INNER, EDGE = (178, 150, 96), (92, 80, 56), (10, 10, 11)   # UIKit.C 의 BRACKET · INNER · EDGE
COLORS = dict(hp=(168, 50, 44), soul=(118, 92, 196), st=(196, 168, 84))  # UIKit.C 의 HP · SOUL · STAMINA


def col(c, a=1.0): return (c[0] / 255, c[1] / 255, c[2] / 255, a)
def mix(c, to, t): return tuple(x + (y - x) * t for x, y in zip(c, to))


def surf(w, h):
    s = cairo.ImageSurface(cairo.FORMAT_ARGB32, int((w + 2 * MX) * K * S), int((h + 2 * MY) * K * S)); c = cairo.Context(s); c.scale(K * S, K * S); c.translate(MX, MY + h / 2)
    return s, c


def out(s, name):
    s.flush(); a = np.frombuffer(bytes(s.get_data()), np.uint8).reshape(s.get_height(), s.get_stride() // 4, 4)
    im = Image.fromarray(a[..., [2, 1, 0, 3]].copy(), "RGBa"); im = im.resize((im.width // S, im.height // S), Image.BOX).convert("RGBA")
    im.save(os.path.join(OUT, name + ".png"))


class Shape:  # 색 칸 모양과 그 바깥으로 d 만큼 부푼 모양
    def __init__(s, v, W, h):
        s.v, s.k = v, h / 2; e = GAP + 1  # 금줄 바깥 끝까지
        s.t = 0 if v == "ga" else s.k * 1.25
        s.m = {"ga": e, "na": e * math.hypot(s.t, s.k) / s.k, "da": e * math.hypot(s.t, s.k) / s.k}[v]
        s.x0, s.x1 = s.m, W - s.m
    def pts(s, d):
        k = s.k + d
        if s.t == 0: return [(s.x0 - d, -k), (s.x1 + d, -k), (s.x1 + d, k), (s.x0 - d, k)]
        dx = d * math.hypot(s.t, s.k) / s.k; i = -dx + k * s.t / s.k
        return [(s.x0 - dx, 0), (s.x0 + i, -k), (s.x1 - i, -k), (s.x1 + dx, 0), (s.x1 - i, k), (s.x0 + i, k)]
    def path(s, c, d):
        p = s.pts(d); c.new_path(); c.move_to(*p[0]); [c.line_to(*q) for q in p[1:]]; c.close_path()


def ring(c, sh, d0, d1, rgba):  # d0~d1 사이 띠
    sh.path(c, d1); p = sh.pts(d0); c.move_to(*p[0]); [c.line_to(*q) for q in p[1:]]; c.close_path()
    c.set_fill_rule(cairo.FILL_RULE_EVEN_ODD); c.set_source_rgba(*rgba); c.fill(); c.set_fill_rule(cairo.FILL_RULE_WINDING)


def make(v, key):
    W, h = SIZES[key]; sh = Shape(v, W, h); k = h / 2; base = COLORS[key]
    s, c = surf(W, h); sh.path(c, GAP + .5); c.set_source_rgba(*col(EDGE, .92)); c.fill()
    sh.path(c, 0); g = cairo.LinearGradient(0, -k, 0, k); g.add_color_stop_rgba(0, *col((8, 7, 9))); g.add_color_stop_rgba(1, *col((26, 24, 28))); c.set_source(g); c.fill(); out(s, f"{v}_{key}_back")
    s, c = surf(W, h); sh.path(c, 0); g = cairo.LinearGradient(0, -k, 0, k)
    for p, q in ((0, mix(base, (255, 255, 255), .30)), (.16, mix(base, (255, 255, 255), .12)), (.5, base), (1, mix(base, (0, 0, 0), .38))): g.add_color_stop_rgba(p, *col(q))
    c.set_source(g); c.fill()
    c.save(); sh.path(c, 0); c.clip(); c.rectangle(0, -k, W, 1); c.set_source_rgba(1, 1, 1, .22); c.fill(); c.rectangle(0, k - 1, W, 1); c.set_source_rgba(0, 0, 0, .25); c.fill(); c.restore(); out(s, f"{v}_{key}_fill")
    s, c = surf(W, h)
    ring(c, sh, GAP + 1, GAP + 1.8, col(EDGE, .55))            # 바닥이 밝아도 금줄이 보이게 옅은 바깥 그늘
    ring(c, sh, GAP, GAP + 1, col(GOLD, .95 if v != "da" else .8))
    if v in ("ga", "na"):                                      # 창의 모서리 표시(굵은 꺾쇠)를 막대 크기로
        ln, th = (10, 2.0) if key == "hp" else (8, 2.0)
        c.save(); c.new_path()
        for a, b in ((0, ln), (W - ln, ln)): c.rectangle(a, -h, b, 2 * h)
        if v == "ga":
            c.clip(); c.new_path(); c.rectangle(0, -h, W, h - k * .25); c.rectangle(0, k * .25, W, h); c.clip()
        else: c.clip()
        ring(c, sh, GAP + 1 - th, GAP + 1, col(GOLD)); c.restore()
    else:                                                      # 안쪽에 흐린 금줄 하나 더(창의 두 줄)
        ring(c, sh, -1, 0, col(INNER, .9))
        ring(c, sh, GAP, GAP + 1, col(GOLD, .5))
    out(s, f"{v}_{key}_frame")


# 게임에 넣는 한 장(ui_bars.png): 줄마다 왼쪽 끝 CAP · 가운데 MID(늘이는 곳) · 오른쪽 끝 CAP. 폭이 얼마든 끝 모양이 안 늘어남 → UIKit.slimBar
CAP, MID, ROWH = 64, 8, 66
def white(im):  # 잔상·번쩍용 흰 판
    a = np.asarray(im).copy(); a[..., :3] = 255; return Image.fromarray(a, "RGBA")
def sheet():
    rows = []
    for key in SIZES: make("da", key)
    op = lambda n: Image.open(os.path.join(OUT, f"da_{n}.png"))
    rows = [op("hp_back"), op("hp_fill"), white(op("hp_fill")), op("hp_frame"), op("soul_back"), op("soul_fill"), op("st_fill"), white(op("soul_fill")), op("soul_frame")]
    S_ = Image.new("RGBA", (CAP * 2 + MID, ROWH * len(rows)), (0, 0, 0, 0))
    for i, im in enumerate(rows):
        m = im.width // 2
        for x, box in ((0, (0, 0, CAP, im.height)), (CAP, (m, 0, m + MID, im.height)), (CAP + MID, (im.width - CAP, 0, im.width, im.height))): S_.paste(im.crop(box), (x, i * ROWH))
    S_.save(os.path.join(OUT, "ui_bars.png")); print("tip", {k: Shape("da", *SIZES[k]).m for k in SIZES}, S_.size)
if __name__ == "__main__":
    sheet()
