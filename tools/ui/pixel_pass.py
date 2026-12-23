# 상점 게임패스 그림(12-23, 사용자 「VIP·경험치 2배·정수 드롭률 2배도 영혼석이나 돈처럼 비스무리한 이미지로」)
#   금화·영혼석(pixel_coins.py)과 같은 32픽셀 · 같은 테·빛 방향. 8배로 늘려 올림
#   python3 tools/ui/pixel_pass.py <출력 폴더>   → <안>_vip · <안>_exp · <안>_ess  (a 동전 하나 · b 동전 두 개 겹침 · c 동전 + ×2 글자 · d 물건 그대로)
import math, os, sys
from PIL import Image
OUT = sys.argv[1] if len(sys.argv) > 1 else "/tmp/pixel_pass"
sys.argv = [sys.argv[0], OUT]
os.makedirs(OUT, exist_ok=True)
HERE = os.path.dirname(os.path.abspath(__file__))
import subprocess
subprocess.run([sys.executable, os.path.join(HERE, "pixel_coins.py"), OUT], check=True, stdout=subprocess.DEVNULL)  # b_vip 뒤에 겹칠 금화
exec(open(os.path.join(HERE, "pixel_coins.py")).read().split("GOLD = dict(")[0])

VIP = dict(outline="2a0a08", rim="d79a2b", rim_hi="ffd76a", rim_lo="9c6516", groove="5c1410", face="a3231f", face_hi="cf3d33", face_lo="771513",
           mark="f2b83c", mark_hi="ffe08a", mark_lo="8a4a0c", spark="fffbe6", dot="7fe3ff")
EXP = dict(outline="082410", rim="35a34c", rim_hi="8be682", rim_lo="1c6a34", groove="0f4a24", face="3fb858", face_hi="7ede7c", face_lo="258a41",
           mark="f3ffe2", mark_hi="ffffff", mark_lo="14602c", spark="ffffff")
ESS = dict(outline="06222c", rim="2391a6", rim_hi="7fe6ea", rim_lo="125c72", groove="0b3f52", face="2aa5b8", face_hi="69d8dc", face_lo="16748c",
           mark="d9fff6", mark_hi="ffffff", mark_lo="0a4658", spark="ffffff")


def stamp(px, rows, x0, y0, m):
    for j, r in enumerate(rows):
        for i, ch in enumerate(r):
            if ch in m and 0 <= x0 + i < 32 and 0 <= y0 + j < 32:
                px[x0 + i, y0 + j] = hexc(m[ch])


CROWN = ["........o........",
         ".......oHo.......",
         "..o....oHo....o..",
         ".oHo..oHHMo..oHo.",
         ".oHHo.oHHMo.oHMo.",
         ".oHHHoHHHMMoHMMo.",
         ".oHHHHHHHMMMMMMo.",
         ".oHHHHHHMMMMMMMo.",
         "..oHHHHHMMMMMMo..",
         "..oooooooooooooo.",
         "..oHdHHHdMMMdMo..",
         "..oooooooooooo..."]
CROWN[9] = "..ooooooooooooo.."; CROWN[11] = "..ooooooooooooo.."
CHEV = [".......o.......",
        "......oHo......",
        ".....oHHHo.....",
        "....oHHHHHo....",
        "...oHHHMHHHo...",
        "..oHHHMoMHHHo..",
        ".oHHHMo.oMHHHo.",
        ".oHMoo...ooMHo.",
        "..oo...o...oo..",
        "......oHo......",
        ".....oHHHo.....",
        "....oHHHHHo....",
        "...oHHHMHHHo...",
        "..oHHHMoMHHHo..",
        ".oHHHMo.oMHHHo.",
        ".oHMoo...ooMHo.",
        "..oo.......oo.."]


def crown(px, p): stamp(px, CROWN, 7, 10, dict(o=p["mark_lo"], H=p["mark_hi"], M=p["mark"], d=p["dot"]))
def chev(px, p): stamp(px, CHEV, 8, 7, dict(o=p["mark_lo"], H=p["mark_hi"], M="bff0b0"))


def ball(px, cx, cy, r, c):  # 정수 구슬: 테 · 어두운 아래 · 본색 · 밝은 위 · 반짝
    for y in range(32):
        for x in range(32):
            d = math.hypot(x - cx, y - cy)
            if d > r: continue
            lit = -((x - cx) * .7 + (y - cy)) / r
            px[x, y] = hexc(c[0] if d > r - 1.05 else (c[1] if lit < -.42 else (c[3] if lit > .38 else c[2])))
    k = max(1, round(r * .28))
    for i in range(k):
        px[int(cx - r * .38) + i, int(cy - r * .42)] = hexc("ffffff")
    px[int(cx - r * .38), int(cy - r * .42) + 1] = hexc("ffffff")


ORB = ("3a1060", "8a35d6", "b765f5", "e2b0ff")
ORB2 = ("5a2a06", "d06a1c", "f59a3c", "ffd38a")
def orbs(px, p):
    ball(px, 19.5, 12, 4.6, ORB2); ball(px, 13.5, 17.5, 6.3, ORB)


def x2(px, x0=15, y0=22):  # 오른쪽 아래 「×2」 글자(금빛 + 어두운 테)
    g = {}
    for bx, rows in ((0, ["X...X", ".X.X.", "..X..", ".X.X.", "X...X"]), (7, [".XXXX.", "XX..XX", "....XX", "...XX.", ".XXX..", "XX....", "XXXXXX"])):
        dy = 7 - len(rows)
        for j, r in enumerate(rows):
            for i, ch in enumerate(r):
                if ch == "X": g[(x0 + 1 + bx + i, y0 + 1 + dy + j)] = j / len(rows)
    for (x, y) in list(g):
        for a in (-1, 0, 1):
            for b in (-1, 0, 1):
                q = (x + a, y + b)
                if q not in g and 0 <= q[0] < 32 and 0 <= q[1] < 32: px[q] = hexc("1a0f06")
    for (x, y), t in g.items():
        if 0 <= x < 32 and 0 <= y < 32: px[x, y] = hexc("fff0b4" if t < .3 else ("ffd45e" if t < .7 else "e9a52e"))


def save(im, n): im.resize((256, 256), Image.NEAREST).save(os.path.join(OUT, n + ".png"))


for n, pal, em in (("vip", VIP, crown), ("exp", EXP, chev), ("ess", ESS, orbs)):
    small = coin(pal, em, "a_" + n).resize((32, 32), Image.NEAREST)
    # b: 같은 동전 두 개를 겹침(2배) — 뒤 것은 어둡게. VIP 는 금화 위에 겹침
    W = Image.new("RGBA", (40, 40))
    back = small if n != "vip" else Image.open(os.path.join(OUT, "pix_coin.png")).resize((32, 32), Image.NEAREST)
    dark = back.copy(); q = dark.load()
    for y in range(32):
        for x in range(32):
            r, g, b_, al = q[x, y]; q[x, y] = (int(r * .72), int(g * .72), int(b_ * .72), al)
    W.alpha_composite(dark, (8, 0)); W.alpha_composite(small, (0, 8))
    W.resize((320, 320), Image.NEAREST).save(os.path.join(OUT, "b_" + n + ".png"))
    c = small.copy()
    if n == "vip":  # VIP 는 ×2 대신 금빛 별 셋
        for cx in (10, 15, 20): stamp(c.load(), [".s.", "sSs", ".s."], cx, 24, dict(s="f2b83c", S="fff3c4"))
    else:
        x2(c.load())
    save(c, "c_" + n)

# d: 물건 그대로(동전 없이 크게)
im = Image.new("RGBA", (32, 32)); px = im.load()
BIGC = ["..............oo..............",
        ".............oHMo.............",
        ".............oHMo.............",
        "..oo........oHHMMo........oo..",
        ".oHMo.......oHHMMo.......oHMo.",
        ".oHMo......oHHHMMMo......oHMo.",
        ".oHHMo.....oHHHMMMo.....oHMLo.",
        ".oHHHMo...oHHHHMMMMo...oHMMLo.",
        ".oHHHHMo..oHHHHMMMMo..oHMMMLo.",
        ".oHHHHHMooHHHHHMMMMMooHMMMMLo.",
        ".oHHHHHHHHHHHHHMMMMMMMMMMMMLo.",
        ".oHHHHHHHHHHHHHMMMMMMMMMMMLLo.",
        "..oHHHHHHHHHHrrrrMMMMMMMMMLo..",
        "..oHHHHHHHHHrRRRRrMMMMMMMLLo..",
        "..oHHHHHHHHHrRRRRrMMMMMMMLLo..",
        "..oHHHHHHHHHHrrrrMMMMMMMLLLo..",
        "..oooooooooooooooooooooooooo..",
        "..oHHHHHHHHHHHHMMMMMMMMMLLLo..",
        "..oHbbHHHbbHHHbbMMMbbMMMbbLo..",
        "..oMbbMMMbbMMMbbMMMbbLLLbbLo..",
        "..oMMMMMMMMMMMMMLLLLLLLLLLLo..",
        "..oooooooooooooooooooooooooo.."]
stamp(px, BIGC, 1, 5, dict(o="3a2408", H="ffd76a", M="f2b83c", L="c88a24", r="7a1512", R="ff6a5a", b="7fe3ff")); save(im, "d_vip")
im = Image.new("RGBA", (32, 32)); px = im.load()
def arrow(cx, top, half, stem, h, c):
    pts = set()
    for y in range(half + 1):
        for x in range(-y, y + 1): pts.add((cx + x, top + y)); pts.add((cx + 1 + x, top + y))
    for y in range(half + 1, h):
        for x in range(-stem, stem + 2): pts.add((cx + x, top + y))
    for (x, y) in pts:
        if not (0 <= x < 32 and 0 <= y < 32): continue
        e = any((x + a, y + b) not in pts for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)))
        px[x, y] = hexc(c[0] if e else (c[3] if x < cx - 1 else (c[2] if x <= cx + 2 else c[1])))
arrow(21, 2, 8, 4, 21, ("0c3a1c", "1c6a34", "2f9a48", "55c465")); arrow(10, 8, 9, 4, 23, ("0c3a1c", "258a41", "3fb858", "9af08e")); save(im, "d_exp")
im = Image.new("RGBA", (32, 32)); px = im.load()
ball(px, 22.5, 9, 7.6, ORB2); ball(px, 12, 19, 11.2, ORB)
for (x, y) in ((27, 20), (27, 21), (27, 22), (26, 21), (28, 21), (4, 4), (4, 5), (4, 6), (3, 5), (5, 5)): px[x, y] = hexc("fff3c4")
save(im, "d_ess")
