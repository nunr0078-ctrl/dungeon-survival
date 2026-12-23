# 블록 캐릭터 미리보기(12-23 밤) — 막대 인형으로는 실루엣이 안 보여서, 게임 카메라 각도로 상자 몸 + 지팡이를 그린다
#   sheet([(body, t)…], path, views=("back","side"))  ·  strip(body, path, fps)
import math, os, sys
sys.path.insert(0, os.path.dirname(__file__))
import numpy as np
import cairocffi as cairo
from rig import ORDER, PARENT, OFFSET, _rx, REST_ANKLE_Y, SOLE

GROUND = REST_ANKLE_Y - SOLE
BOX = {  # 부품: (관절에서 상자 가운데, 크기, 색)
    "LowerTorso": ((0, 0.12, 0), (1.44, 0.5, 0.74), (92, 84, 76)), "UpperTorso": ((0, 0.72, 0), (1.44, 1.42, 0.76), (124, 92, 62)),
    "Head": ((0, 0.62, 0), (1.12, 1.12, 1.12), (232, 196, 160)),
    "RightUpperArm": ((0.34, -0.26, 0), (0.68, 0.98, 0.72), (150, 172, 178)), "RightLowerArm": ((0, -0.3, 0), (0.68, 0.72, 0.72), (222, 184, 148)), "RightHand": ((0, -0.18, 0), (0.68, 0.36, 0.72), (236, 200, 166)),
    "LeftUpperArm": ((-0.34, -0.26, 0), (0.68, 0.98, 0.72), (134, 156, 162)), "LeftLowerArm": ((0, -0.3, 0), (0.68, 0.72, 0.72), (206, 168, 132)), "LeftHand": ((0, -0.18, 0), (0.68, 0.36, 0.72), (220, 184, 150)),
    "RightUpperLeg": ((0, -0.36, 0), (0.7, 0.8, 0.74), (84, 88, 92)), "RightLowerLeg": ((0, -0.38, 0), (0.7, 0.86, 0.74), (76, 62, 50)), "RightFoot": ((0, -0.12, -0.03), (0.7, 0.24, 0.8), (54, 44, 36)),
    "LeftUpperLeg": ((0, -0.36, 0), (0.7, 0.8, 0.74), (72, 76, 80)), "LeftLowerLeg": ((0, -0.38, 0), (0.7, 0.86, 0.74), (66, 54, 44)), "LeftFoot": ((0, -0.12, -0.03), (0.7, 0.24, 0.8), (46, 38, 31)),
}
CAM = {"back": ((1.5, 2.0, 11.5), (0.9, -0.1, -2.0), 44), "side": ((11.5, 1.2, -2.6), (0, -0.4, -2.0), 44), "front": ((-4.0, 1.4, -13.0), (0, -0.3, 0), 42)}
FACES = [((1, 0, 0), (0, 1, 0), (0, 0, 1)), ((-1, 0, 0), (0, 1, 0), (0, 0, 1)), ((0, 1, 0), (1, 0, 0), (0, 0, 1)), ((0, -1, 0), (1, 0, 0), (0, 0, 1)), ((0, 0, 1), (1, 0, 0), (0, 1, 0)), ((0, 0, -1), (1, 0, 0), (0, 1, 0))]
SUN = np.array([0.35, 0.8, 0.45]) / np.linalg.norm([0.35, 0.8, 0.45])


def world(poses):
    rot, pos = {}, {}
    for p in ORDER:
        tp, tr = poses.get(p, (np.zeros(3), np.eye(3)))
        par = PARENT[p]
        if par is None:
            pos[p], rot[p] = np.array(OFFSET[p], float) + tp, tr
        else:
            pos[p] = pos[par] + rot[par] @ (np.array(OFFSET[p], float) + tp)
            rot[p] = rot[par] @ tr
    return pos, rot


def staff_of(b, t, pos, rot):
    R = rot["RightHand"]
    tl = float(b._sample("stilt", t)[0]) if "stilt" in b.ch else 0.0
    y = (R @ _rx(-(tl or 60)))[:, 1]
    g = pos["RightHand"] + R @ np.array([0, -0.285, 0])
    return g - y * 1.3, g + y * 3.4, g + y * 4.3, y


def polys(b, t):
    pos, rot = world(b.pose_at(t))
    out = []
    for p, (c, s, col) in BOX.items():
        o = pos[p] + rot[p] @ np.array(c, float)
        h = np.array(s) / 2
        for n, u, v in FACES:
            n, u, v = (np.array(q, float) for q in (n, u, v))
            f = o + rot[p] @ (n * h)
            a, d = rot[p] @ (u * h), rot[p] @ (v * h)
            nn = rot[p] @ n
            k = 0.62 + 0.38 * max(0.0, float(nn @ SUN))
            out.append(([f + a + d, f + a - d, f - a - d, f - a + d], nn, tuple(q / 255 * k for q in col)))
    lo, hi, mz, y = staff_of(b, t, pos, rot)
    x = np.cross(y, [0.3, 0.2, 0.9]); x /= np.linalg.norm(x)
    z = np.cross(x, y)
    def bar(a, c, w, col):
        for q in (x, -x, z, -z):
            r = np.cross(q, y)
            k = 0.62 + 0.38 * max(0.0, float(q @ SUN))
            m = np.linspace(0, 1, 7)
            for i in range(6):
                s0, s1 = a + (c - a) * m[i], a + (c - a) * m[i + 1]
                out.append(([s0 + q * w + r * w, s1 + q * w + r * w, s1 + q * w - r * w, s0 + q * w - r * w], q, tuple(e * k for e in col)))
    bar(lo, hi, 0.09, (0.25, 0.2, 0.2))
    bar(hi, mz, 0.3, (0.45, 0.85, 0.78))
    return out, mz


def draw(c, b, t, view, x0, y0, w, h, trail=None):
    eye, at, fov = CAM[view]
    eye, at = np.array(eye, float), np.array(at, float)
    f = at - eye; f /= np.linalg.norm(f)
    r = np.cross(f, [0, 1, 0]); r /= np.linalg.norm(r)
    u = np.cross(r, f)
    k = h / 2 / math.tan(math.radians(fov / 2))
    def pr(p):
        d = np.asarray(p, float) - eye
        z = max(0.1, float(d @ f))
        return x0 + w / 2 + float(d @ r) * k / z, y0 + h / 2 - float(d @ u) * k / z, z
    c.save(); c.rectangle(x0, y0, w, h); c.clip()
    c.set_source_rgb(0.93, 0.93, 0.94); c.paint()
    c.set_line_width(0.6); c.set_source_rgba(0, 0, 0, 0.16)
    for i in range(-8, 9, 2):
        for a, d in (((i, GROUND, -10), (i, GROUND, 4)), ((-8, GROUND, i - 3), (8, GROUND, i - 3))):
            p, q = pr(a), pr(d); c.move_to(p[0], p[1]); c.line_to(q[0], q[1]); c.stroke()
    ps, mz = polys(b, t)
    # 바닥 그림자
    for pts, nn, col in ps:
        c.set_source_rgba(0, 0, 0, 0.05)
        for i, p in enumerate(pts):
            q = pr((p[0], GROUND, p[2])); (c.move_to if i == 0 else c.line_to)(q[0], q[1])
        c.fill()
    if trail:
        for i in range(1, len(trail)):
            p, q = pr(trail[i - 1]), pr(trail[i])
            c.set_source_rgba(0.2, 0.45, 1, 0.15 + 0.75 * i / len(trail)); c.set_line_width(2.4)
            c.move_to(p[0], p[1]); c.line_to(q[0], q[1]); c.stroke()
    vis = [(np.mean([pr(p)[2] for p in pts]), pts, col) for pts, nn, col in ps if float(nn @ (np.mean(pts, axis=0) - eye)) < 0]
    for _, pts, col in sorted(vis, key=lambda e: -e[0]):
        for i, p in enumerate(pts):
            q = pr(p); (c.move_to if i == 0 else c.line_to)(q[0], q[1])
        c.close_path(); c.set_source_rgb(*col); c.fill_preserve(); c.set_source_rgba(0, 0, 0, 0.35); c.set_line_width(0.5); c.stroke()
    c.restore()


def sheet(items, path, views=("back", "side"), size=230, cols=None):
    cols = cols or len(items)
    rows = math.ceil(len(items) / cols)
    W, H = cols * size, rows * len(views) * size
    s = cairo.ImageSurface(cairo.FORMAT_RGB24, W, H)
    c = cairo.Context(s)
    c.select_font_face("Noto Sans CJK KR"); c.set_font_size(13)
    for i, (b, t) in enumerate(items):
        tr = []
        for q in np.arange(max(0, t - 0.12), t + 1e-6, 1 / 240):
            pos, rot = world(b.pose_at(q)); tr.append(staff_of(b, q, pos, rot)[2])
        for vi, v in enumerate(views):
            x, y = (i % cols) * size, ((i // cols) * len(views) + vi) * size
            draw(c, b, t, v, x, y, size - 2, size - 2, tr)
            c.set_source_rgb(0.1, 0.1, 0.5); c.move_to(x + 6, y + 15); c.show_text("%s %.3f" % (b.name.replace("m_basic", ""), t))
    s.write_to_png(path)
