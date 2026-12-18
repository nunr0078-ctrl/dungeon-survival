# 스킬 아이콘 — 게임 속 실제 이펙트를 찍어서 틀 A(검정 반투명 + 금테)에 넣음 (12-18 밤, 사용자 「실제 이미지에 들어가는 효과들로 가져와서 짜란 하고」)
#   찍는 법: 흰 방을 검게(SkillRoom 검정 + 천장) · 캐릭터·허수아비 숨김 · UI 숨김 · 카메라를 이펙트 쪽으로 → 스킬 쓰며 녹화(video_capture)
#   그다음 이 스크립트: 영상(시각) → 밝은 곳 기준 정사각 자르기 → 틀 A 합성 → 256px PNG + 시안 한 장
#   python3 tools/ui/skill_icon_shot.py <영상 폴더> <출력 폴더>
import sys, os, math
import numpy as np
import cv2
import cairocffi as cairo

S = 512
GOLD = ((1, .93, .66), (.86, .66, .3), (.5, .34, .12))
R = 46


def grab(v, t):
    cap = cv2.VideoCapture(v); cap.set(cv2.CAP_PROP_POS_MSEC, t * 1000); ok, f = cap.read(); return f


def autocrop(f, pad=1.15, minside=360, zoom=1.0):
    g = cv2.GaussianBlur(cv2.cvtColor(f, cv2.COLOR_BGR2GRAY).astype(np.float32), (0, 0), 6)
    m = g > max(18, g.max() * 0.12)
    ys, xs = np.nonzero(m)
    w = np.clip(g[m] - 10, 0, None)
    cx = int(np.average(xs, weights=w)); cy = int(np.average(ys, weights=w))
    x0, x1 = np.percentile(xs, [3, 97]); y0, y1 = np.percentile(ys, [3, 97])
    side = int(max(x1 - x0, y1 - y0, minside) * pad / zoom); side = min(side, f.shape[0])
    x = int(np.clip(cx - side // 2, 0, f.shape[1] - side)); y = int(np.clip(cy - side // 2, 0, f.shape[0] - side))
    return f[y:y + side, x:x + side]


def rr(c, x, y, w, h, r):
    c.new_path(); c.arc(x + w - r, y + r, r, -math.pi / 2, 0); c.arc(x + w - r, y + h - r, r, 0, math.pi / 2)
    c.arc(x + r, y + h - r, r, math.pi / 2, math.pi); c.arc(x + r, y + r, r, math.pi, 1.5 * math.pi); c.close_path()


def surf_np(s):
    return np.frombuffer(s.get_data(), np.uint8).reshape(S, S, 4).astype(np.float32) / 255


def frame_A(img_bgr):
    """img_bgr: 정사각 이펙트 사진 → 틀 A(둥근 사각 안에 사진 · 가장자리 어둡게 · 금테 두 줄) BGRA 미리곱"""
    pic = cv2.resize(img_bgr, (S - 40, S - 40), interpolation=cv2.INTER_AREA).astype(np.float32) / 255
    # 살짝 대비·채도(작은 크기에서 또렷하게)
    hsv = cv2.cvtColor(pic, cv2.COLOR_BGR2HSV); hsv[..., 1] = np.clip(hsv[..., 1] * 1.12, 0, 1); pic = cv2.cvtColor(hsv, cv2.COLOR_HSV2BGR)
    pic = np.clip((pic - 0.02) * 1.08, 0, 1)
    full = np.zeros((S, S, 3), np.float32); full[20:S - 20, 20:S - 20] = pic
    yy, xx = np.mgrid[0:S, 0:S].astype(np.float32)
    d = np.sqrt(((xx - S / 2) / (S / 2)) ** 2 + ((yy - S / 2) / (S / 2)) ** 2)
    vig = np.clip(1.15 - 0.55 * d ** 2.2, 0.25, 1)[..., None]
    full *= vig
    m = cairo.ImageSurface(cairo.FORMAT_ARGB32, S, S); c = cairo.Context(m)
    rr(c, 16, 16, S - 32, S - 32, R); c.set_source_rgba(1, 1, 1, 1); c.fill()
    mask = surf_np(m)[..., 3:4]
    base = np.concatenate([full * mask + np.array([.04, .035, .05], np.float32) * (1 - 0) * 0, mask], -1)
    # 바탕(검정 반투명) 위에 사진
    bg = np.concatenate([np.full((S, S, 3), .03, np.float32) * mask * .8, mask * .8], -1)
    pic_a = np.clip(full.max(-1, keepdims=True) * 2.2, 0, 1) * mask
    out = bg * (1 - pic_a) + np.concatenate([full * mask, mask], -1) * pic_a
    out[..., 3:4] = np.maximum(out[..., 3:4], mask * .8)
    fr = cairo.ImageSurface(cairo.FORMAT_ARGB32, S, S); c = cairo.Context(fr)
    rr(c, 16, 16, S - 32, S - 32, R)
    g = cairo.LinearGradient(0, 0, S, S)
    for i, col in enumerate([GOLD[0], GOLD[1], GOLD[2], GOLD[1]]):
        g.add_color_stop_rgb(i / 3, *col)
    c.set_source(g); c.set_line_width(12); c.stroke()
    rr(c, 34, 34, S - 68, S - 68, R - 16); c.set_source_rgba(*GOLD[1], .45); c.set_line_width(3); c.stroke()
    f = surf_np(fr)
    return f + out * (1 - f[..., 3:4])


def to_png(img, path, size=256):
    a = img[..., 3:4]
    rgb = np.where(a > 0, img[..., :3] / np.maximum(a, 1e-4), 0)
    out = np.dstack([rgb, a]) * 255
    cv2.imwrite(path, cv2.resize(out.astype(np.uint8), (size, size), interpolation=cv2.INTER_AREA))


def on_bg(img, bg=(22, 20, 24)):
    return (img[..., :3] * 255 + np.array(bg, np.float32) * (1 - img[..., 3:4])).astype(np.uint8)


# (이름, 영상, 초, 확대)
SHOTS = [
    ("화염구", "m2", 1.45, 1.0), ("서리 고리", "m2", 4.30, 1.0), ("연쇄 번개", "m2", 7.20, 1.0), ("운석 낙하", "m2", 9.95, 1.0),
    ("돌진 베기", "w", 2.30, 1.0), ("방패 강타", "w", 4.95, 1.0), ("회전 베기", "w", 8.20, 1.0), ("대지 가르기", "w", 10.70, 1.0),
    ("관통 화살", "a", 2.55, 1.0), ("화살비", "a", 6.40, 1.0), ("빙결 화살", "a", 8.60, 1.0), ("사냥매", "a", 11.60, 1.0),
    ("그림자 습격", "r", 2.45, 1.0), ("연막탄", "r", 4.85, 1.0), ("칼날 폭풍", "r", 8.20, 1.0), ("급소 찌르기", "r", 11.65, 1.0),
]


def label(img, text, x, y, size=26, col=(230, 220, 200)):
    from PIL import Image, ImageDraw, ImageFont
    pil = Image.fromarray(cv2.cvtColor(img, cv2.COLOR_BGR2RGB)); d = ImageDraw.Draw(pil)
    font = ImageFont.truetype("/usr/share/fonts/opentype/noto/NotoSansCJK-Bold.ttc", size)
    d.text((x, y), text, fill=col, font=font)
    return cv2.cvtColor(np.array(pil), cv2.COLOR_RGB2BGR)


if __name__ == "__main__":
    vd, od = sys.argv[1], sys.argv[2]
    os.makedirs(od, exist_ok=True)
    T, G = 150, 20
    W = 40 + 8 * (T + G); H = 60 + 2 * (T + 50) + 130
    sheet = np.full((H, W, 3), 22, np.uint8)
    sheet = label(sheet, "스킬 아이콘 — 게임 속 실제 이펙트를 찍어 틀 A 에 넣음 (견본 16개)", 40, 14, 26)
    smalls = []
    for i, (nm, v, t, z) in enumerate(SHOTS):
        crop = autocrop(grab(os.path.join(vd, v + ".mp4"), t), zoom=z)
        ic = frame_A(crop)
        to_png(ic, os.path.join(od, "icon_%02d.png" % i))
        r, c = divmod(i, 8)
        x0, y0 = 40 + c * (T + G), 60 + r * (T + 50)
        sheet[y0:y0 + T, x0:x0 + T] = cv2.resize(on_bg(ic), (T, T), interpolation=cv2.INTER_AREA)
        sheet = label(sheet, nm, x0 + 4, y0 + T + 4, 18, (200, 196, 186))
        smalls.append(cv2.resize(on_bg(ic), (58, 58), interpolation=cv2.INTER_AREA))
    y0 = 60 + 2 * (T + 50) + 10
    sheet = label(sheet, "실제 스킬바 크기(58px)", 40, y0, 20, (240, 214, 150))
    for i, s in enumerate(smalls):
        x = 40 + i * 64
        sheet[y0 + 34:y0 + 92, x:x + 58] = s
    cv2.imwrite(os.path.join(od, "스킬아이콘_실제이펙트_A.png"), sheet)
    print("ok")
