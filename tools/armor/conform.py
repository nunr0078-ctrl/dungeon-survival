# 방어구를 로블록스 블록 몸 상자에 딱 맞게 다시 빚기 (12-18 밤, 블렌더에서 실행)
#   사용자 「몸에 맞추라고, 장갑이 어려우면 로블록스 맞춤으로 네모나게 다시 만들어」
#   원리: 조각을 높이 띠 24개로 나눠 띠마다 몸통 굵기(가로·앞뒤 8~92%)를 재고, 그 띠의 점을
#     (1) 그 굵기로 나눠 단위 원으로 → (2) 초타원(p=10, 둥근 네모)으로 밀어 펴고 → (3) 목표 상자 반폭(몸 + MARGIN)으로 키움.
#     원 밖으로 튀어나온 것(버클·엄지·판)은 tanh 로 최대 K(14%)까지만 남김. 높이는 목표 높이로 펴고 무늬·텍스처(UV)는 그대로
#   모음 ArmorFinal(o_* 원본) → ArmorFit(새 이름) · 경갑 장갑은 손가락이 위로 뽑혀서 Y 180° 돌려 좌우 이름을 바꿔 씀
#   투구·반지는 안 빚음(그대로). 내보내기: final\fit_<부위>.fbx
import bpy, math, mathutils
LA, HA, LL, FT = 1.0519, 0.3001, 1.1931, 0.3   # 블록 R15: 아래팔·손·아래다리·발 높이(가로·앞뒤 1)
M = 0.06
P = 10.0
K = 0.14
H = {"gloves": LA + HA + 0.06, "legs": LL + 0.06, "boots": FT + LL * 0.55 + 0.02, "armor": 1.6 + 0.4 + 0.08}


def tgt(slot, t):  # (반폭, 반앞뒤, 앞뒤 가운데 — 앞 = −Y)
    if slot in ("gloves", "legs"):
        return 0.5 + M, 0.5 + M, 0.0
    if slot == "boots":
        if t < 0.32:
            return 0.5 + M + 0.04, 0.5 + M + 0.12, -0.12  # 발 + 앞코
        return 0.5 + M + 0.04, 0.5 + M + 0.04, 0.0  # 정강이(각반 바깥)
    if slot == "armor":
        return 1.0 + M, 0.5 + M, 0.0


def pct(a, p):
    a = sorted(a)
    return a[min(len(a) - 1, max(0, int(p * (len(a) - 1))))]


def conform(src, slot, name, coll, pre=None):
    me = src.data.copy()
    me.name = "fit_" + name
    if pre is not None:
        me.transform(pre)
    vs = me.vertices
    zs = [v.co.z for v in vs]
    z0, z1 = min(zs), max(zs)
    hz = z1 - z0
    NB = 24
    bands = []
    for k in range(NB):
        a = z0 + hz * k / NB
        b = z0 + hz * (k + 1) / NB
        sel = [v.co for v in vs if a <= v.co.z <= b]
        if len(sel) < 12:
            bands.append(None)
            continue
        xs = [c.x for c in sel]
        ys = [c.y for c in sel]
        x0, x1 = pct(xs, 0.08), pct(xs, 0.92)
        y0, y1 = pct(ys, 0.08), pct(ys, 0.92)
        bands.append(((x0 + x1) / 2, (y0 + y1) / 2, max(0.02, (x1 - x0) / 2), max(0.02, (y1 - y0) / 2)))
    for k in range(NB):
        if bands[k] is None:
            for d in range(1, NB):
                for j in (k - d, k + d):
                    if 0 <= j < NB and bands[j] is not None:
                        bands[k] = bands[j]
                        break
                if bands[k] is not None:
                    break
    sm = []
    for k in range(NB):
        win = [bands[j] for j in (k - 1, k, k + 1) if 0 <= j < NB]
        sm.append(tuple(sorted(w[i] for w in win)[len(win) // 2] for i in range(4)))

    def at(t):
        f = t * NB - 0.5
        i = max(0, min(NB - 1, int(math.floor(f))))
        j = min(NB - 1, i + 1)
        w = max(0.0, min(1.0, f - i))
        return tuple(sm[i][q] * (1 - w) + sm[j][q] * w for q in range(4))

    Ht = H[slot]
    for v in vs:
        t = (v.co.z - z0) / hz
        cx, cy, rx, ry = at(t)
        u = (v.co.x - cx) / rx
        w = (v.co.y - cy) / ry
        r = math.hypot(u, w)
        HX, HY, CY = tgt(slot, t)
        if r > 1e-6:
            dx, dy = u / r, w / r
            R = (abs(dx) ** P + abs(dy) ** P) ** (-1.0 / P)
            rc = r if r <= 1 else 1 + K * math.tanh((r - 1) / K)
            u2, w2 = dx * R * rc, dy * R * rc
        else:
            u2, w2 = 0, 0
        v.co = mathutils.Vector((u2 * HX, CY + w2 * HY, t * Ht))
    me.update()
    o = bpy.data.objects.new(name, me)
    coll.objects.link(o)
    return o
