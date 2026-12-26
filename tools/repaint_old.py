# 앞 층 소품을 모양 그대로 5층 붓으로 다시 칠하는 덧붙임(12-26 시험, 2층 짐승의 소굴). 부르는 법:
#   F5_PLUS=tools/repaint_old.py python3 tools/floor5_paint.py <출력> CliffA,SplitBoulder,TryCliffA   →   F5_PLUS=… python3 tools/floor5_paint.py <출력> merge <이름,…> <파일 이름>
# 쓸 이름은 아래에서 LOOK5 에 올린 것만. 다른 소품도 LOOK5[이름] = dict(big) 한 줄이면 됨(바탕색을 바꾸려면 dye). 1층은 cave_props.py 의 「비석·벽·바닥 뼈대」 뒤를 같은 식으로 부르면 됨
# 결과: 작은 바위는 다시 칠하는 것으로 충분했고, 큰 절벽(CliffA)은 판이 평평해 새로 빚은 것(TryCliffA~C = hellwall 에 붉은 사암 색)이 훨씬 나았음 → docs/QUALITY_UP.md
# 이름은 5층 도구의 것(_n · _w · BIG …)과 안 겹치게 함수 안에서만 만듦
def zz_setup():
    t = open(os.path.join(os.path.dirname(__file__), 'floor2_props.py'), encoding='utf-8').read(); keep = {k: globals().get(k) for k in ("_w", "_n", "_pb", "BIG", "BLK", "BLK_L", "WAIL", "facets", "blocks5", "vol", "crag", "cg", "sided", "dents", "R", "TAU")}
    exec(compile(t[t.index("# ════════ 숲 ════════"):t.rindex("main()")], "floor2_rest", "exec"), globals())
    for k, v in keep.items():
        if v is not None: globals()[k] = v
    def dye(fn, k):
        def run():
            p = fn()
            for m, d in p.d.items():
                if m == "Rock": d["c"] = [tuple(min(255, a * b) for a, b in zip(c, k)) for c in d["c"]]
            return p
        return run
    big = dict(BIG, no=0, see=0, gain=1.0)
    for n in ("CliffA", "SplitBoulder", "BlockHeap", "CaveMouth", "TeethRocks"): PROPS[n] = dye(PROPS[n], (.86, .60, .50)); LOOK5[n] = dict(big) if n in ("CliffA", "CaveMouth") else dict(big, wearw=1.6, size=512)
    LOOK5["RibCage"] = dict(no=0, see=0, size=512)
    def sand(fn):
        def run():
            global BLK, BLK_L; a, b = BLK, BLK_L; BLK, BLK_L = (160, 100, 80), (188, 124, 100)
            try: return fn()
            finally: BLK, BLK_L = a, b
        return run
    for k, s in zip("ABC", (13, 29, 47)):
        def f(p, s=s): hellwall(p, s)
        f.__name__ = "TryCliff" + k; prop(900 + s, False)(f); PROPS[f.__name__] = sand(PROPS[f.__name__]); LOOK5[f.__name__] = dict(BIG, no=0, see=0, gain=1.0, hook=sided())
    def TryCorner(p): R = random.Random(5); crag(p, 5, [cg(R, 0, 0, 5.6, 56, .02, .15)] + [cg(R, math.cos(a) * 4.2, math.sin(a) * 4.2, R.uniform(2.6, 3.8), R.uniform(24, 53), .03, .2) for a in [TAU * i / 6 + R.uniform(-.3, .3) for i in range(6)]] + [cg(R, math.cos(a) * 6.0, math.sin(a) * 6.0, R.uniform(1.6, 2.6), R.uniform(4, 13), .07, .4) for a in [TAU * i / 4 + R.uniform(-.4, .4) for i in range(4)]], 1500, .5, BLK, .55, (.13, .13, .06), k=1.4, fine=.12, soft=.3)
    prop(960, False)(TryCorner); PROPS["TryCorner"] = sand(PROPS["TryCorner"]); LOOK5["TryCorner"] = dict(big)
zz_setup()
