"""마을 NPC 평면 옷(클래식 셔츠·바지 585x559 틀)·얼굴(256x256) 그리기.
더 포지처럼 블록 몸 + 손으로 칠한 듯한 옷 그림. 실행: python3 tools/npc_clothes.py <출력폴더>
"""
import sys, os, random, math
from PIL import Image, ImageDraw, ImageFilter

W, H = 585, 559
# 틀 좌표 (x, y, w, h)
TORSO = {"U": (231, 8, 128, 64), "F": (231, 74, 128, 128), "D": (231, 204, 128, 64),
         "R": (165, 74, 64, 128), "L": (361, 74, 64, 128), "B": (427, 74, 128, 128)}
# 셔츠=팔, 바지=다리 (틀 왼쪽 = 오른팔/오른다리, 오른쪽 = 왼팔/왼다리)
LIMB_R = {"L": (19, 355, 64, 128), "B": (85, 355, 64, 128), "R": (151, 355, 64, 128), "F": (217, 355, 64, 128),
          "U": (217, 289, 64, 64), "D": (217, 485, 64, 64)}
LIMB_L = {"F": (308, 355, 64, 128), "L": (374, 355, 64, 128), "B": (440, 355, 64, 128), "R": (506, 355, 64, 128),
          "U": (308, 289, 64, 64), "D": (308, 485, 64, 64)}


def shade(c, k):
    return tuple(max(0, min(255, int(v * k))) for v in c)


def paint(img, box, col, seed, strength=0.10):
    """붓질 느낌: 바탕색 + 낮은 주파수 얼룩 + 가로 붓결"""
    x, y, w, h = box
    rnd = random.Random(seed)
    d = ImageDraw.Draw(img)
    d.rectangle([x, y, x + w - 1, y + h - 1], fill=col)
    for _ in range(int(w * h / 90)):
        cx, cy = x + rnd.randrange(w), y + rnd.randrange(h)
        k = 1 + rnd.uniform(-strength, strength)
        rw, rh = rnd.randint(4, 14), rnd.randint(2, 5)
        d.ellipse([cx - rw, cy - rh, cx + rw, cy + rh], fill=shade(col, k))
    # 가장자리 어둡게(입체감)
    for i in range(5):
        d.rectangle([x + i, y + i, x + w - 1 - i, y + h - 1 - i], outline=shade(col, 0.80 + i * 0.04))


def rect(img, box, col, seed, strength=0.10):
    paint(img, box, col, seed, strength)


def sub(box, fx0, fy0, fx1, fy1):
    x, y, w, h = box
    return (int(x + w * fx0), int(y + h * fy0), max(1, int(w * (fx1 - fx0))), max(1, int(h * (fy1 - fy0))))


def line(img, box, fy, col, t=4):
    x, y, w, h = box
    d = ImageDraw.Draw(img)
    yy = int(y + h * fy)
    d.rectangle([x, yy, x + w - 1, yy + t - 1], fill=col)


def vline(img, box, fx, col, t=3):
    x, y, w, h = box
    d = ImageDraw.Draw(img)
    xx = int(x + w * fx)
    d.rectangle([xx, y, xx + t - 1, y + h - 1], fill=col)


def buttons(img, box, fx, col, n=5, r=3):
    x, y, w, h = box
    d = ImageDraw.Draw(img)
    for i in range(n):
        cy = y + h * (0.12 + 0.76 * i / max(1, n - 1))
        cx = x + w * fx
        d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=col, outline=shade(col, 0.6))


def studs(img, box, col, seed):
    x, y, w, h = box
    d = ImageDraw.Draw(img)
    for yy in range(y + 10, y + h - 6, 14):
        for xx in range(x + 10, x + w - 6, 14):
            d.ellipse([xx - 2, yy - 2, xx + 2, yy + 2], fill=col)


def chain(img, box, base, seed):
    x, y, w, h = box
    rect(img, box, base, seed, 0.05)
    d = ImageDraw.Draw(img)
    for yy in range(y, y + h, 6):
        off = 3 if (yy // 6) % 2 else 0
        for xx in range(x + off, x + w, 6):
            d.arc([xx, yy, xx + 6, yy + 6], 200, 340, fill=shade(base, 0.6), width=1)
            d.point((xx + 3, yy + 1), fill=shade(base, 1.35))


def emblem_sun(img, box, col):
    x, y, w, h = box
    d = ImageDraw.Draw(img)
    cx, cy, r = x + w / 2, y + h * 0.33, w * 0.12
    for k in range(12):
        a = k * math.pi / 6
        d.line([cx + math.cos(a) * r, cy + math.sin(a) * r, cx + math.cos(a) * r * 1.8, cy + math.sin(a) * r * 1.8], fill=col, width=3)
    d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=col, outline=shade(col, 0.6))


def tattoo(img, box, col, seed):
    """바바리안 혼령 문신: 굵은 갈고리 선(맨살 위)"""
    x, y, w, h = box
    d = ImageDraw.Draw(img)
    rnd = random.Random(seed)
    for i in range(3):
        yy = y + h * (0.18 + i * 0.27)
        d.line([x + w * 0.15, yy, x + w * 0.5, yy + h * 0.08, x + w * 0.85, yy], fill=col, width=5)
        d.line([x + w * 0.5, yy + h * 0.08, x + w * 0.5 + rnd.uniform(-4, 4), yy + h * 0.17], fill=col, width=4)


def make_shirt(spec, seed):
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    body = spec["body"]
    for k, b in TORSO.items():
        rect(img, b, body, seed + hash(k) % 97)
    sleeve = spec.get("sleeve", body)
    cuff = spec.get("cuff")  # 아래쪽 맨살 비율(걷은 소매)
    for limb in (LIMB_R, LIMB_L):
        for k, b in limb.items():
            if k == "D":
                rect(img, b, spec.get("hand", (226, 190, 160)), seed + 5, 0.03)
                continue
            if cuff and k != "U":
                rect(img, sub(b, 0, 0, 1, 1 - cuff), sleeve, seed + 7)
                rect(img, sub(b, 0, 1 - cuff, 1, 1), spec.get("hand", (226, 190, 160)), seed + 9, 0.03)
                line(img, sub(b, 0, 1 - cuff - 0.05, 1, 1 - cuff + 0.05), 0, shade(sleeve, 0.7), 6)
            else:
                rect(img, b, sleeve, seed + 11)
            if spec.get("chain_sleeve") and k != "U":
                chain(img, sub(b, 0, 0, 1, 0.75), (150, 150, 155), seed + 13)
            if spec.get("trim") and k in ("F", "B", "L", "R"):
                line(img, b, 0.90, spec["trim"], 6)
    F, B = TORSO["F"], TORSO["B"]
    if spec.get("chain_body"):
        for k in ("F", "B", "L", "R"):
            chain(img, TORSO[k], (150, 150, 155), seed + 17)
    if spec.get("tabard"):
        for k in ("F", "B"):
            rect(img, sub(TORSO[k], 0.2, 0, 0.8, 1), spec["tabard"], seed + 19)
            if spec.get("trim"):
                vline(img, sub(TORSO[k], 0.2, 0, 0.8, 1), 0, spec["trim"], 4)
                vline(img, sub(TORSO[k], 0.2, 0, 0.8, 1), 0.95, spec["trim"], 4)
    if spec.get("vest"):  # 가운데 조끼(코트 안)
        rect(img, sub(F, 0.30, 0, 0.70, 1), spec["vest"], seed + 23)
        if spec.get("studs"):
            studs(img, sub(F, 0.30, 0.1, 0.70, 1), spec["studs"], seed)
    if spec.get("coat_edge"):
        vline(img, F, 0.29, spec["coat_edge"], 4)
        vline(img, F, 0.69, spec["coat_edge"], 4)
        if spec.get("buttons"):
            buttons(img, sub(F, 0.62, 0, 0.75, 1), 0.5, spec["buttons"], 5, 3)
    if spec.get("apron"):
        ap = sub(F, 0.18, 0.25, 0.82, 1)
        rect(img, ap, spec["apron"], seed + 29, 0.16)
        # 어깨끈
        rect(img, sub(F, 0.18, 0, 0.30, 0.3), shade(spec["apron"], 0.85), seed + 31)
        rect(img, sub(F, 0.70, 0, 0.82, 0.3), shade(spec["apron"], 0.85), seed + 31)
        if spec.get("pouches"):
            for fx in (0.22, 0.55):
                rect(img, sub(F, fx, 0.62, fx + 0.23, 0.9), shade(spec["apron"], 1.25), seed + 37)
        if spec.get("burns"):
            d = ImageDraw.Draw(img)
            rnd = random.Random(seed)
            for _ in range(10):
                cx, cy = ap[0] + rnd.randrange(ap[2]), ap[1] + rnd.randrange(ap[3])
                d.ellipse([cx - 4, cy - 3, cx + 4, cy + 3], fill=(30, 22, 18))
    if spec.get("tattoo"):  # 맨살 위 문신(가슴·팔)
        tattoo(img, sub(F, 0.08, 0.05, 0.92, 0.6), spec["tattoo"], seed + 41)
        for limb in (LIMB_R, LIMB_L):
            tattoo(img, sub(limb["F"], 0.1, 0.05, 0.9, 0.5), spec["tattoo"], seed + 43)
    if spec.get("fur"):  # 어깨 모피(조끼 위 가장자리)
        for k in ("F", "B"):
            rect(img, sub(TORSO[k], 0, 0, 1, 0.16), spec["fur"], seed + 47, 0.22)
        for limb in (LIMB_R, LIMB_L):
            rect(img, sub(limb["U"], 0, 0, 1, 1), spec["fur"], seed + 49, 0.22)
    if spec.get("strap"):  # 대각선 가방끈
        d = ImageDraw.Draw(img)
        x, y, w, h = F
        d.line([x + 4, y + 4, x + w - 4, y + h - 10], fill=spec["strap"], width=9)
    if spec.get("emblem") == "sun":
        emblem_sun(img, F, spec.get("trim", (210, 170, 70)))
    # 12-10 다듬기: 어깨 판금 · 이빨 목걸이 · 팔목 보호대 · 은실 덩굴 무늬 · 룬 각인
    if spec.get("shoulder"):
        sc = spec["shoulder"]
        for limb in (LIMB_R, LIMB_L):
            rect(img, limb["U"], sc, seed + 51, 0.06)
            for k in ("F", "B", "L", "R"):
                rect(img, sub(limb[k], 0, 0, 1, 0.22), sc, seed + 53, 0.06)
                line(img, sub(limb[k], 0, 0.20, 1, 0.24), 0, shade(sc, 0.6), 3)
        for k in ("F", "B"):
            rect(img, sub(TORSO[k], 0, 0, 0.2, 0.14), sc, seed + 55, 0.06)
            rect(img, sub(TORSO[k], 0.8, 0, 1, 0.14), sc, seed + 55, 0.06)
    if spec.get("bracer"):
        for limb in (LIMB_R, LIMB_L):
            for k in ("F", "B", "L", "R"):
                b = sub(limb[k], 0, 0.62, 1, 0.92)
                rect(img, b, spec["bracer"], seed + 57, 0.12)
                line(img, b, 0.15, shade(spec["bracer"], 1.35), 3)
                line(img, b, 0.85, shade(spec["bracer"], 1.35), 3)
    if spec.get("embroidery"):
        d = ImageDraw.Draw(img)
        ec = spec["embroidery"]
        for k in ("F", "B"):
            x, y, w, h = TORSO[k]
            for fx in (0.42, 0.58):
                cx = x + w * fx
                for i in range(9):
                    cy = y + 10 + i * (h - 20) / 8
                    off = 5 if i % 2 == 0 else -5
                    d.arc([cx + off - 5, cy - 5, cx + off + 5, cy + 5], 0 if off > 0 else 180, 180 if off > 0 else 360, fill=ec, width=2)
                    d.ellipse([cx + off * 1.6 - 2, cy - 2, cx + off * 1.6 + 2, cy + 2], fill=ec)
        for limb in (LIMB_R, LIMB_L):
            for k in ("F", "B", "L", "R"):
                x, y, w, h = limb[k]
                for i in range(6):
                    cx = x + 6 + i * (w - 12) / 5
                    d.ellipse([cx - 2, y + h * 0.83 - 2, cx + 2, y + h * 0.83 + 2], fill=ec)
    if spec.get("necklace"):
        d = ImageDraw.Draw(img)
        x, y, w, h = F
        nc = spec["necklace"]
        d.arc([x + 18, y - 30, x + w - 18, y + 46], 20, 160, fill=(70, 50, 34), width=3)
        for i in range(7):
            a = math.radians(30 + i * 20)
            cx = x + w / 2 + math.cos(a) * (w / 2 - 18)
            cy = y + 8 + math.sin(a) * 38
            d.polygon([(cx - 4, cy), (cx + 4, cy), (cx, cy + 12)], fill=nc, outline=shade(nc, 0.7))
    if spec.get("runes"):
        d = ImageDraw.Draw(img)
        rc = spec["runes"]
        x, y, w, h = F
        rnd = random.Random(seed + 61)
        for i in range(4):
            cx, cy = x + w * (0.3 + 0.13 * i), y + h * 0.5 + rnd.uniform(-6, 6)
            d.line([cx, cy - 9, cx, cy + 9], fill=rc, width=3)
            d.line([cx, cy - 4, cx + rnd.choice((-6, 6)), cy - 9], fill=rc, width=3)
            d.line([cx, cy + 2, cx + rnd.choice((-6, 6)), cy + 7], fill=rc, width=3)
    if spec.get("belt"):
        for k in ("F", "B", "L", "R"):
            line(img, TORSO[k], 0.80, spec["belt"], 10)
        x, y, w, h = F
        d = ImageDraw.Draw(img)
        bx, by = x + w / 2, y + h * 0.80 + 5
        d.rectangle([bx - 8, by - 7, bx + 8, by + 7], outline=spec.get("buckle", (190, 160, 90)), width=3)
    if spec.get("trim") and not spec.get("tabard"):
        for k in ("F", "B", "L", "R"):
            line(img, TORSO[k], 0.95, spec["trim"], 5)
        x, y, w, h = F
        if spec.get("robe_front"):
            vline(img, F, 0.49, spec["trim"], 4)
    return img


def make_pants(spec, seed):
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    leg = spec["leg"]
    hip = spec.get("hip", leg)
    for k, b in TORSO.items():
        rect(img, b, hip, seed + 3)
    if spec.get("belt"):
        for k in ("F", "B", "L", "R"):
            line(img, TORSO[k], 0.0, spec["belt"], 12)
    boots = spec.get("boots")
    for limb in (LIMB_R, LIMB_L):
        for k, b in limb.items():
            if k == "D":
                rect(img, b, boots or leg, seed + 5)
                continue
            rect(img, b, leg, seed + 7)
            if boots and k != "U":
                rect(img, sub(b, 0, 0.62, 1, 1), boots, seed + 9, 0.08)
                line(img, sub(b, 0, 0.60, 1, 0.66), 0, shade(boots, 1.3), 4)
            if spec.get("hem") and k != "U":
                line(img, b, 0.92, spec["hem"], 6)
            if spec.get("apron_leg") and k == "F":
                rect(img, sub(b, 0, 0, 1, 0.55), spec["apron_leg"], seed + 11, 0.16)
            if spec.get("coat_leg") and k in ("F", "L", "R", "B"):
                cl = spec["coat_leg"]
                if k == "F":
                    rect(img, sub(b, 0, 0, 0.35, 0.8), cl, seed + 13)
                else:
                    rect(img, sub(b, 0, 0, 1, 0.8), cl, seed + 13)
    return img


def make_face(spec, seed):
    S = 256
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    ey, ex = 112, 40  # 눈 높이, 가운데에서 거리
    eye = spec.get("eye", (60, 45, 35))
    female = spec.get("female", False)
    old = spec.get("old", False)
    for side in (-1, 1):
        cx = S / 2 + side * ex
        if spec.get("patch") and side == 1:
            continue
        w, h = (17, 15) if female else (14, 11)
        d.ellipse([cx - w, ey - h, cx + w, ey + h], fill=(246, 242, 236), outline=(40, 30, 25), width=2)
        r = 9 if female else 7
        d.ellipse([cx - r, ey - r + 1, cx + r, ey + r + 1], fill=eye)
        d.ellipse([cx - 3, ey - 2, cx + 3, ey + 4], fill=(20, 15, 12))
        d.ellipse([cx - 6 + side * 2, ey - 6, cx - 2 + side * 2, ey - 2], fill=(255, 255, 255))
        if female:  # 속눈썹
            d.line([cx - w - 2, ey - 4, cx + w + 2, ey - h - 1], fill=(30, 20, 20), width=4)
            for k in (-1, 0, 1):
                d.line([cx + side * (w - 2) + k * 4, ey - h + 1, cx + side * (w + 4) + k * 3, ey - h - 5], fill=(30, 20, 20), width=2)
        brow = spec.get("brow", (70, 50, 35))
        tilt = spec.get("tilt", 0) * side
        d.line([cx - 16, ey - 24 - tilt, cx + 16, ey - 24 + tilt], fill=brow, width=4 if female else 6)
        if old:
            d.arc([cx - 18, ey + 4, cx + 18, ey + 24], 20, 160, fill=(150, 110, 90), width=2)
    # 코
    d.line([S / 2 + 2, 128, S / 2 - 4, 150, S / 2 + 4, 152], fill=(170, 120, 100), width=2)
    # 입
    m = spec.get("mouth", "flat")
    mc = (150, 70, 70) if female else (110, 60, 50)
    if m == "smile":
        d.arc([S / 2 - 18, 156, S / 2 + 18, 180], 15, 165, fill=mc, width=4)
    elif m == "smirk":
        d.line([S / 2 - 14, 170, S / 2 + 6, 170, S / 2 + 16, 163], fill=mc, width=4)
    elif m == "soft":
        d.arc([S / 2 - 12, 160, S / 2 + 12, 176], 20, 160, fill=mc, width=4)
        if female:
            d.ellipse([S / 2 - 8, 170, S / 2 + 8, 178], fill=(200, 110, 110, 200))
    else:
        d.line([S / 2 - 14, 170, S / 2 + 14, 170], fill=mc, width=4)
    if spec.get("scar"):
        d.line([S / 2 - ex - 8, ey - 34, S / 2 - ex + 10, ey + 26], fill=(150, 80, 70), width=3)
    if female:  # 볼터치
        for side in (-1, 1):
            d.ellipse([S / 2 + side * 54 - 12, 140, S / 2 + side * 54 + 12, 152], fill=(230, 140, 140, 90))
    # 얼굴 판 전체를 쓰도록 가운데를 1.6배 확대
    return img.crop((48, 52, 208, 212)).resize((S, S), Image.LANCZOS)


NPCS = {
    "Merchant": dict(
        shirt=dict(body=(196, 150, 62), sleeve=(196, 150, 62), cuff=0.45, apron=(104, 72, 44), pouches=True, belt=(60, 40, 28)),
        pants=dict(leg=(72, 74, 60), boots=(84, 58, 38), belt=(60, 40, 28)),
        face=dict(mouth="smirk", brow=(60, 40, 28), eye=(80, 55, 35))),
    "Smith": dict(
        shirt=dict(body=(88, 62, 46), sleeve=(88, 62, 46), cuff=0.75, apron=(56, 40, 30), burns=True, belt=(40, 28, 20), hand=(214, 168, 140)),
        pants=dict(leg=(52, 46, 40), boots=(110, 110, 112), apron_leg=(56, 40, 30)),
        face=dict(mouth="flat", tilt=4, brow=(90, 70, 55))),
    "Priest": dict(
        shirt=dict(body=(236, 228, 210), sleeve=(236, 228, 210), trim=(200, 164, 70), emblem="sun", belt=(176, 150, 100), robe_front=True, hand=(240, 212, 190)),
        pants=dict(leg=(232, 224, 206), hem=(200, 164, 70)),
        face=dict(female=True, mouth="soft", eye=(70, 110, 150), brow=(190, 160, 110))),
    "Broker": dict(
        shirt=dict(body=(40, 50, 88), sleeve=(40, 50, 88), vest=(110, 110, 116), coat_edge=(28, 34, 60), buttons=(200, 170, 80), trim=(28, 34, 60)),
        pants=dict(leg=(56, 56, 62), boots=(84, 58, 38), coat_leg=(40, 50, 88)),
        face=dict(mouth="smirk", brow=(40, 30, 25), tilt=-2)),
    "BountyClerk": dict(
        shirt=dict(body=(112, 36, 32), sleeve=(112, 36, 32), vest=(58, 42, 32), studs=(170, 160, 140), coat_edge=(70, 20, 18), belt=(40, 28, 22), hand=(210, 170, 140)),
        pants=dict(leg=(40, 34, 32), boots=(50, 38, 30), coat_leg=(112, 36, 32)),
        face=dict(mouth="flat", tilt=5, scar=True, brow=(25, 20, 18))),
    "Librarian": dict(
        shirt=dict(body=(40, 76, 52), sleeve=(40, 76, 52), trim=(190, 160, 80), strap=(96, 66, 40), robe_front=True, hand=(236, 214, 196)),
        pants=dict(leg=(38, 72, 50), hem=(190, 160, 80)),
        face=dict(mouth="flat", tilt=3, eye=(70, 120, 80), brow=(200, 200, 205))),
    "HallKeeper": dict(
        shirt=dict(body=(150, 150, 155), sleeve=(150, 150, 155), chain_body=True, chain_sleeve=True, tabard=(62, 72, 104), trim=(190, 160, 80), belt=(70, 48, 30), hand=(214, 176, 150)),
        pants=dict(leg=(86, 62, 42), boots=(60, 44, 32)),
        face=dict(mouth="smile", old=True, patch=True, brow=(220, 220, 220))),
    "Instructor_Mage": dict(
        shirt=dict(body=(52, 34, 82), sleeve=(52, 34, 82), trim=(200, 200, 220), belt=(30, 22, 40), buckle=(200, 200, 220), robe_front=True, hand=(244, 218, 200)),
        pants=dict(leg=(48, 30, 76), hem=(200, 200, 220)),
        face=dict(female=True, mouth="soft", eye=(140, 90, 200), brow=(200, 200, 210))),
    "Instructor_Warrior": dict(  # 전사 교관 브론 하겐: 사슬갑옷 + 붉은 겉옷
        shirt=dict(body=(150, 150, 155), sleeve=(150, 150, 155), chain_body=True, chain_sleeve=True, tabard=(150, 40, 36), trim=(200, 164, 70), belt=(60, 40, 28), hand=(214, 170, 140)),
        pants=dict(leg=(60, 46, 36), boots=(128, 128, 134), belt=(60, 40, 28)),
        face=dict(mouth="flat", tilt=4)),
    "Instructor_Archer": dict(  # 궁수 교관 카엘 토렌: 초록 가죽옷 + 화살통 끈
        shirt=dict(body=(64, 92, 48), sleeve=(64, 92, 48), vest=(84, 62, 40), coat_edge=(44, 64, 32), strap=(96, 66, 40), belt=(56, 40, 28), hand=(222, 184, 150)),
        pants=dict(leg=(82, 64, 44), boots=(60, 44, 32), belt=(56, 40, 28)),
        face=dict(mouth="flat")),
    "Instructor_Rogue": dict(  # 도적 교관 쉐이(여): 검정 가죽옷 + 은색 징 (12-05 사용자: 보라는 일레나와 겹쳐 검게)
        shirt=dict(body=(34, 34, 38), sleeve=(34, 34, 38), vest=(18, 18, 21), studs=(170, 170, 178), coat_edge=(64, 64, 70), strap=(56, 42, 34), belt=(22, 20, 20), buckle=(170, 170, 178), hand=(238, 210, 190)),
        pants=dict(leg=(26, 26, 30), boots=(36, 30, 28), coat_leg=(34, 34, 38)),
        face=dict(female=True, mouth="smirk")),
    # 12-10 종족 강화 NPC 5명(건물 안)
    "RaceHuman": dict(  # 오러 검사 세드릭 베인(길드): 남색 겉옷(은테·해 문장) + 사슬 소매 + 어깨 판금 (12-10 다듬기)
        shirt=dict(body=(128, 132, 140), sleeve=(118, 122, 132), chain_sleeve=True, tabard=(34, 44, 86), trim=(200, 204, 214), emblem="sun", shoulder=(196, 202, 214), belt=(46, 34, 26), buckle=(200, 204, 214), hand=(222, 186, 156)),
        pants=dict(leg=(44, 46, 54), boots=(120, 124, 132), belt=(46, 34, 26)),
        face=dict(mouth="flat", tilt=2, brow=(50, 38, 30), eye=(60, 80, 110))),
    "RaceBarbarian": dict(  # 혼령 각인사 칼라크(현상수배소): 맨 팔·가슴 문신 + 징 박힌 모피 조끼 + 이빨 목걸이 + 팔목 가죽 (12-10 다듬기)
        shirt=dict(body=(190, 140, 108), sleeve=(190, 140, 108), vest=(92, 66, 44), studs=(170, 150, 110), fur=(120, 100, 80), tattoo=(52, 70, 110), necklace=(236, 226, 200), bracer=(80, 56, 36), belt=(60, 40, 26), buckle=(160, 130, 80), hand=(190, 140, 108)),
        pants=dict(leg=(84, 62, 44), boots=(110, 92, 72), belt=(60, 40, 26), hem=(120, 100, 80)),
        face=dict(mouth="flat", tilt=6, scar=True, brow=(70, 46, 30), eye=(70, 90, 120))),
    "RaceBeastkin": dict(  # 영혼수 조련사 이리스(거래소): 호박빛 가죽 + 모피 어깨 + 징 조끼 + 팔목 보호대 (12-10 다듬기)
        shirt=dict(body=(156, 104, 54), sleeve=(146, 96, 50), vest=(96, 64, 38), studs=(200, 170, 110), fur=(210, 190, 160), strap=(70, 48, 30), bracer=(96, 64, 38), belt=(60, 40, 26), buckle=(200, 170, 110), hand=(232, 196, 160)),
        pants=dict(leg=(86, 62, 44), boots=(58, 42, 30), belt=(60, 40, 26), hem=(210, 190, 160)),
        face=dict(female=True, mouth="smirk", eye=(210, 150, 40), brow=(120, 80, 40))),
    "RaceFairy": dict(  # 정령술사 엘루네아(도서관): 옅은 하늘빛 로브 + 은실 덩굴 무늬 + 연금빛 띠 (12-10 다듬기)
        shirt=dict(body=(150, 188, 214), sleeve=(150, 188, 214), trim=(226, 230, 240), embroidery=(232, 236, 246), strap=(206, 186, 120), belt=(200, 204, 220), buckle=(240, 240, 250), robe_front=True, hand=(244, 226, 214)),
        pants=dict(leg=(140, 178, 206), hem=(226, 230, 240)),
        face=dict(female=True, mouth="soft", eye=(80, 170, 150), brow=(226, 226, 210))),
    "RaceDwarf": dict(  # 룬 장인 그림하르(대장간): 청회색 작업복(걷은 소매) + 그을린 가죽 앞치마·주머니 + 앞치마의 푸른 룬 (12-10 다듬기)
        shirt=dict(body=(62, 70, 88), sleeve=(62, 70, 88), cuff=0.5, apron=(84, 60, 40), pouches=True, burns=True, runes=(110, 200, 220), belt=(40, 30, 22), buckle=(180, 150, 90), hand=(214, 170, 140)),
        pants=dict(leg=(50, 46, 44), boots=(120, 120, 124), apron_leg=(84, 60, 40)),
        face=dict(mouth="flat", old=True, tilt=3, brow=(230, 226, 220), eye=(70, 100, 140))),
}

if __name__ == "__main__":
    out = sys.argv[1] if len(sys.argv) > 1 else "npc_clothes"
    os.makedirs(out, exist_ok=True)
    only = sys.argv[2].split(",") if len(sys.argv) > 2 else None  # 12-10: 일부만 다시 그리기
    for i, (k, v) in enumerate(NPCS.items()):
        if only and k not in only:
            continue
        make_shirt(v["shirt"], 100 + i).save(f"{out}/{k}_shirt.png")
        make_pants(v["pants"], 200 + i).save(f"{out}/{k}_pants.png")
        make_face(v["face"], 300 + i).save(f"{out}/{k}_face.png")
    print("ok", len(NPCS))
