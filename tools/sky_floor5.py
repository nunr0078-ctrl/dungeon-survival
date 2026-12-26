# 5층 하늘 여섯 벌: H5 지옥불 · W5 망령 · I5 서리 · S5 깨진 거울 · R5 불의 거울(붉은 하늘) · A5 잿빛산맥
#   python3 tools/sky_floor5.py <출력 폴더> [이름,…]   → sky_<이름>_<A|B|Up>.png + sky5.jpg(이어 붙인 미리보기)
# 그림 수를 줄이려고 반 바퀴(180°)마다 되풀이: A = 앞 · 뒤, B = 왼쪽 · 오른쪽. 면 방향은 tools/sky_floor2.py 와 같음. 아랫면은 안 보임(검정)
import sys, os
_h = os.path.dirname(os.path.abspath(__file__)); _s = open(os.path.join(_h, "sky_floor4.py"), encoding="utf-8").read(); _a = sys.argv; sys.argv = ["x", _a[1], ""]; os.environ.setdefault("N", "768"); exec(compile(_s[:_s.index("def G4(")], "sky4", "exec")); sys.argv = _a; N = int(os.environ["N"])
WHICH = _a[2].split(",") if len(_a) > 2 else ["H5", "W5", "I5", "S5", "R5", "A5"]


def half(x, y, z): r = np.sqrt(x * x + z * z) + 1e-6; return (x * x - z * z) / r, y, 2 * x * z / r  # 반 바퀴를 한 바퀴로 펴서 180° 마다 같아지게
def clouds(x, y, z, sc, sq, seed, o=4, w=.55):  # 납작하게 퍼진 연기 · 구름(0~1): 큰 덩이가 먼저, 잔결은 약하게
    X, Y, Z = half(x, y, z); X, Y, Z = X * sc + seed, Y * sc * sq + seed * .7, Z * sc + seed * 1.3; a = vn(X * .8 + 3, Y * .8, Z * .8) - .5; b = vn(X * .8 + 9, Y * .8, Z * .8 + 4) - .5; X, Y, Z = X + w * a * 2, Y + w * b, Z + w * b * 2; return sum(vn(X * 2.1 ** i + i * 7, Y * 2.1 ** i + i * 3, Z * 2.1 ** i) * .42 ** i for i in range(o)) / sum(.42 ** i for i in range(o))
def elv(y): return np.degrees(np.arcsin(np.clip(y, -1, 1)))
def base(el, low, mid, top, a=16, b=46): return mix(mix(low, mid, sm(-1, a, el)), top, sm(a * .6, b, el))
def lay(c, x, y, z, sc, sq, seed, lo, hi, th=.42, soft=.30, op=.8, band=(-10, 0, 70, 95), up=.07, o=4):  # 구름 한 겹: 밑이 밝게(빛이 아래에서 옴)
    el = elv(y); d = clouds(x, y, z, sc, sq, seed, o); l = clouds(x, y - up, z, sc, sq, seed, o); m = sm(th, th + soft, d) * sm(band[0], band[1], el) * sm(band[3], band[2], el); li = sm(-.10, .12, d - l); q = np.asarray(lo, F) + (np.asarray(hi, F) - np.asarray(lo, F)) * li[..., None]; return mix(c, q, m * op)
_T = np.random.RandomState(77); _TA, _TW, _TH, _TL = _T.rand(420) * 180, _T.uniform(.10, .30, 420), _T.uniform(2.2, 6.4, 420), _T.uniform(-.10, .10, 420)
def burnline(c, x, y, z):  # 지평선의 불타는 숲: 주황 불빛 앞에 까만 나무줄기들(180° 마다 되풀이)
    el = elv(y); az = np.degrees(np.arctan2(x, -z)) % 180; X, Y, Z = half(x, y, z); n = fbm(X * 5, Y * 9 + 2, Z * 5, 4); up = np.clip(el, 0, 90); gl = np.exp(-up / (1.6 + 3.4 * n)) * sm(.30, .62, n) * sm(-9, -.5, el); c = np.clip(c + np.array((190, 78, 20), F) * gl[..., None] * .95, 0, 255)
    if np.abs(el).min() > 9: return c
    t = np.zeros(el.shape, F)
    for a, w, h, l in zip(_TA, _TW, _TH, _TL):
        m = np.abs(el - 2) < 6; d = np.abs((az - a - l * el + 90) % 180 - 90); k = np.clip(1 - el / h, 0, 1); t = np.maximum(t, (d < w * (.35 + .65 * k)) * (el < h) * m)
        for q, sg in ((.45, 1), (.62, -1), (.80, 1)): e0 = h * q; dd = ((az - a - l * e0 + 90) % 180 - 90) * sg; t = np.maximum(t, (dd > 0) * (dd < h * .22) * (np.abs(el - e0 - dd * 1.1) < .07 + .06 * (1 - q)) * m)
    return mix(c, (24, 8, 9), cv2.GaussianBlur(t, (0, 0), .8) * .92 * sm(-6, -1, el))


def H5(x, y, z):  # 밑에서 달아오른 연기, 위는 미궁의 어둠
    el = elv(y); c = base(el, (74, 27, 9), (34, 13, 8), (7, 5, 6), 13, 40); c = lay(c, x, y, z, 2.2, 2.1, 3.1, (22, 11, 9), (112, 42, 14), .45, .20, .75, (-8, 0, 26, 44)); return lay(c, x, y, z, 1.5, 1.6, 8.3, (12, 8, 8), (46, 19, 11), .47, .22, .8, (4, 16, 62, 90))
def W5(x, y, z):  # 푸른 밤: 낮게 깔린 찬 안개와 희미한 구름결
    el = elv(y); c = base(el, (19, 31, 48), (14, 23, 38), (4, 7, 13), 14, 52); c = lay(c, x, y, z, 1.9, 2.6, 5.7, (11, 18, 30), (40, 60, 86), .46, .22, .65, (-6, 2, 34, 56)); return lay(c, x, y, z, 1.2, 1.8, 2.2, (6, 10, 18), (20, 32, 50), .48, .24, .7, (12, 26, 70, 95))
def I5(x, y, z):  # 눈을 머금은 흐린 하늘
    el = elv(y); c = base(el, (70, 96, 118), (50, 70, 90), (24, 35, 50), 18, 60); c = lay(c, x, y, z, 1.7, 2.0, 4.4, (36, 52, 70), (104, 128, 146), .44, .20, .7, (-8, 0, 40, 66)); return lay(c, x, y, z, 1.1, 1.5, 9.1, (24, 35, 50), (62, 82, 102), .46, .24, .75, (8, 24, 80, 96))
def S5(x, y, z):  # 보랏빛 어스름
    el = elv(y); c = base(el, (62, 53, 84), (40, 34, 58), (13, 11, 22), 16, 54); c = lay(c, x, y, z, 1.8, 2.2, 6.6, (32, 27, 48), (102, 90, 130), .45, .22, .65, (-8, 0, 34, 58)); return lay(c, x, y, z, 1.2, 1.7, 1.4, (14, 12, 24), (46, 40, 66), .47, .24, .75, (10, 24, 72, 96))
def calm(c):  # 게임 화면에서 재니 시안보다 배로 붉었음(12-26) → 지평선의 불빛만 두고 하늘은 덜 붉게
    l = cv2.cvtColor((np.clip(c, 0, 255) / 255).astype(F), cv2.COLOR_RGB2LAB); k = np.clip((l[..., 0] - 34) / 16, 0, 1); q = .58 + .34 * k
    return cv2.cvtColor(np.stack([l[..., 0] * (.95 + .05 * k), l[..., 1] * q, l[..., 2] * q * 1.02], 2), cv2.COLOR_LAB2RGB) * 255
def R5(x, y, z):  # 불타는 세계: 붉은 하늘, 숲에서 오르는 검은 연기, 지평선의 불타는 숲
    el = elv(y); c = base(el, (142, 42, 27), (98, 25, 21), (46, 11, 13), 15, 60); c = lay(c, x, y, z, 1.5, 2.0, 7.2, (60, 14, 14), (146, 46, 32), .40, .30, .65, (0, 10, 60, 90)); X, Y, Z = half(x, y, z); w = .5 * np.clip(y, 0, 1); a = fbm((X + w * 1.1) * 3.0, Y * 1.1 + 3, (Z + w * .5) * 3.0, 4); s = sm(.47, .70, a) * sm(-2, 2, el) * sm(38, 9, el); c = mix(c, (30, 10, 12), s * .80); return calm(burnline(c, x, y, z))
def A5(x, y, z):  # 재가 섞인 잿빛 하늘(12-26 밤 다시: 갈색 기를 빼고 시안 14 를 재어 맞춤 — 지평선 146·156·165 → 가운데 102·110·117 → 위 77·81·86)
    el = elv(y); c = base(el, (142, 152, 161), (108, 116, 124), (70, 74, 80), 18, 58); c = lay(c, x, y, z, 1.6, 2.0, 2.9, (90, 97, 105), (150, 159, 167), .46, .24, .45, (0, 10, 44, 70)); return lay(c, x, y, z, 1.1, 1.6, 6.1, (62, 66, 72), (112, 119, 126), .46, .24, .65, (10, 24, 80, 96))


rows = []
for k in WHICH:
    im = {}
    for name, face in (("A", "Ft"), ("B", "Rt"), ("Up", "Up")):
        x, y, z = dirs(face, N); c = np.clip(globals()[k](x, y, z), 0, 255); c = c + (np.random.RandomState(1).rand(N, N, 1) - .5) * 1.6; im[name] = np.clip(c, 0, 255).astype(np.uint8); cv2.imwrite(f"{OUT}/sky_{k}_{name}.png", im[name][:, :, ::-1])
    x, y, z = dirs("Bk", 64); f = globals()[k]; a, b = f(*dirs("Ft", 64)), f(*dirs("Bk", 64)); print(k, "앞뒤 같은가", float(np.abs(a - b).max()) < 1, "밝기 %.0f" % im["A"][:N // 2].mean(), flush=True)
    rows.append(cv2.resize(np.hstack([im["A"], im["B"], im["A"], im["B"], im["Up"]]), (1500, 300), interpolation=cv2.INTER_AREA))
cv2.imwrite(OUT + "/sky5.jpg", np.vstack(rows)[:, :, ::-1], [1, 88])
