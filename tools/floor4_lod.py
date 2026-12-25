# 4층 소품의 먼 자리용 가벼운 모형(12-25): 그림(UV)은 그대로 두고 면만 줄임 → client/FarCull 이 멀리서 바꿔 세움
#   python3 tools/floor4_lod.py <floor4_paint 출력 폴더> <floor4_statues.fbx> <출력 폴더> [이름,이름…]   → floor4_lod.fbx (이름 = 모형__Body). 이름을 주면 그것만 floor4_lod_fix.fbx 로
#   움직이는 것(문짝 · 쇠창살 · 추)은 넣지 않는다: 먼 모형은 처음 자리에 서 있어서 문이 열려도 닫혀 보임
import bpy, numpy as np, os, sys
SRC, TRI, OUT = sys.argv[1:4]; os.makedirs(OUT, exist_ok=True); ONLY = sys.argv[4].split(",") if len(sys.argv) > 4 else None
DEC = dict(WallStair=.13, WallStairEnd=.18, RuinBridge=.13, CornerPillar=.22, PillarFrost=.14, PillarHot=.22, PaleColumn=.25, StairFlight=.25, Niche=.18, DoorFrame=.2, WingWall=.16, WingPanel=.16, CeilBeam=.3, RubbleHeap=.25, FloorSeal=.35, GateArch=.2, BigBones=.16,
           EyeWall=.18, EyePillar=.2, AxeBeam=.35, ArrowHoles=.4, TorchPier=.3, BrickRib=.3, HallArch=.22, HiddenFrame=.3, BossFrame=.2, SkullHeap=.12, SkullMount=.12, IronBrazier=.25, GemAltar=.3, CampPot=.25, IceDoor=.3, SnowHeap=.3,
           ArenaGate=.25, ArenaPost=.25, SandWeapons=.25, StandArch=.25, IsleA=.14, IsleB=.14, StepIsle=.3, InvTree=.3, HangRoots=.16, FlowerMat=.2, FloatRock=.25, Arcade=.16, FlowerArch=.2, VineBench=.22, Hedge=.3, InvFountain=.45,
           HangGarden=.2, GrandIsle=.12, BushRose=.34, BushViolet=.36, BushGreen=.26, Wisteria=.42, EarthCeil=.6, MazePost=.4, AxeSlot=.24)
DOTRI = dict(StatueGuard=.16, StatueFallen=.18, StatueSitL=.4, StatueStandL=.4, BullBlock=.25, GoatPole=.22, RockingHorse=.22)
bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene; keep = []; tot = [0, 0]
def dec(o, r): n0 = sum(len(p.vertices) - 2 for p in o.data.polygons); m = o.modifiers.new("t", "TRIANGULATE"); m = o.modifiers.new("d", "DECIMATE"); m.ratio = r; bpy.context.view_layer.objects.active = o; [q.select_set(False) for q in bpy.context.selected_objects]; o.select_set(True); [bpy.ops.object.modifier_apply(modifier=k) for k in ("t", "d")]; tot[0] += n0; tot[1] += len(o.data.polygons); return n0
def same_box(o, lo, hi): co = np.array([v.co[:] for v in o.data.vertices], np.float32); a, b = co.min(0), co.max(0); co = lo + (co - a) / np.maximum(1e-6, b - a) * (hi - lo); o.data.vertices.foreach_set("co", co.ravel())
# 잎을 한 장씩 심은 것(정원의 나무 · 덤불): 그냥 줄이면 잎이 빠지고 속의 새까만 공이 드러남 → 속공을 살짝 부풀려 둘레 잎 빛깔로 칠하고, 잎은 일부만 크게 남겨 가장자리를 덥수룩하게
LEAFY = dict(InvTree=(.12, 1.7, 300), BushRose=(.14, 1.6, 0), BushViolet=(.16, 1.6, 0), BushGreen=(.13, 1.6, 0))  # 남길 잎 비율 · 잎 키움 · 줄기 세모
def leafy(n, d):
    co, f, c = d["co"].astype(np.float64), d["f"], d["n"]; st = np.concatenate([[0], np.cumsum(c)[:-1]]); uv = d["uv"].reshape(-1, 2); par = np.arange(len(co)); keep_, big, trunk = LEAFY[n]; R = np.random.RandomState(7)
    def find(x):
        while par[x] != x: par[x] = par[par[x]]; x = par[x]
        return x
    for a, k in zip(st, c):
        r0 = find(f[a])
        for j in range(1, k): par[find(f[a + j])] = r0
    comp = {}
    for i, a in enumerate(st): comp.setdefault(find(f[a]), []).append(i)
    leaf = [q for q in comp.values() if len(q) <= 3]; ball = [q for q in comp.values() if 40 <= len(q) <= 100]; rest = [q for q in comp.values() if len(q) > 100]; misc = [q for q in comp.values() if 3 < len(q) < 40]
    vid = lambda q: np.unique(np.concatenate([f[st[i]:st[i] + c[i]] for i in q])); lc = np.array([co[vid(q)].mean(0) for q in leaf]); lu = np.array([np.concatenate([uv[st[i]:st[i] + c[i]] for i in q]).mean(0) for q in leaf]); V_, F_, U_ = [], [], []
    def add(q, g=lambda v: v, flat=None):
        ids = vid(q); at = {v: k + len(V_) for k, v in enumerate(ids)}; V_.extend(g(co[ids]).tolist())
        for i in q: vs = f[st[i]:st[i] + c[i]]; F_.append([at[v] for v in vs]); U_.extend([flat(co[vs].mean(0))] * c[i] if flat else uv[st[i]:st[i] + c[i]].tolist())
    def hue(p_): k = np.argsort(((lc - p_) ** 2).sum(1))[:7]; return lu[k[R.randint(len(k))]].tolist()
    for q in ball: m = co[vid(q)].mean(0); add(q, lambda v, m=m: m + (v - m) * 1.12, hue)
    for k in R.permutation(len(leaf))[:int(len(leaf) * keep_)]: m = lc[k]; add(leaf[k], lambda v, m=m: m + (v - m) * big)
    for q in misc: R.rand() < .4 and add(q)
    me = bpy.data.meshes.new(n + "__Body"); me.from_pydata(V_, [], F_); me.uv_layers.new(name="UV").data.foreach_set("uv", np.array(U_, np.float32).ravel()); o = bpy.data.objects.new(me.name, me); sc.collection.objects.link(o)
    t0_ = tot[1]
    if rest and trunk:  # 줄기는 따로 줄여 붙임
        V_, F_, U_ = [], [], []; [add(q) for q in rest]; mt = bpy.data.meshes.new("t"); mt.from_pydata(V_, [], F_); mt.uv_layers.new(name="UV").data.foreach_set("uv", np.array(U_, np.float32).ravel()); t = bpy.data.objects.new("t", mt); sc.collection.objects.link(t); n_ = sum(len(x) - 2 for x in F_); dec(t, trunk / n_); [x.select_set(False) for x in sc.objects]; t.select_set(True); o.select_set(True); bpy.context.view_layer.objects.active = o; bpy.ops.object.join(); tot[0] -= n_; tot[1] = t0_
    k = sum(len(x.vertices) - 2 for x in o.data.polygons); tot[0] += int((c - 2).sum()); tot[1] += k; print("잎나무", n, int((c - 2).sum()), "→", k); return o

for n, r in DEC.items():
    if ONLY and n not in ONLY: continue
    f = f"{SRC}/mesh/{n}__Body.npz"
    if not os.path.exists(f): print("없음", n); continue
    d = np.load(f); lo, hi = d["co"].min(0), d["co"].max(0)
    if n in LEAFY: o = leafy(n, d); [setattr(p, "use_smooth", True) for p in o.data.polygons]; same_box(o, lo, hi); keep.append(o); continue
    st = np.concatenate([[0], np.cumsum(d["n"])[:-1]]); me = bpy.data.meshes.new(n + "__Body"); me.from_pydata(d["co"].tolist(), [], [d["f"][a:a + c].tolist() for a, c in zip(st, d["n"])]); me.uv_layers.new(name="UV").data.foreach_set("uv", d["uv"].ravel()); o = bpy.data.objects.new(me.name, me); sc.collection.objects.link(o); [setattr(p, "use_smooth", True) for p in me.polygons]; lo, hi = d["co"].min(0), d["co"].max(0); dec(o, r); same_box(o, lo, hi); keep.append(o)
if not ONLY: bpy.ops.import_scene.fbx(filepath=TRI)
for o in list(sc.objects):
    if o in keep: continue
    n = o.name.split("__")[0].split(".")[0]
    if o.type != "MESH" or n not in DOTRI: bpy.data.objects.remove(o, do_unlink=True); continue
    m = o.matrix_world.copy(); o.parent = None; o.data.transform(m); o.matrix_world.identity(); co = np.array([v.co[:] for v in o.data.vertices]); lo, hi = co.min(0), co.max(0); dec(o, DOTRI[n]); same_box(o, lo, hi); o.data.transform(__import__("mathutils").Matrix.Scale(.01, 4)) if (hi - lo).max() > 200 else None; o.name = o.data.name = n + "__Body"; o.data.materials.clear(); keep.append(o)
[o.select_set(True) for o in keep]; f = OUT + ("/floor4_lod_fix.fbx" if ONLY else "/floor4_lod.fbx"); bpy.ops.export_scene.fbx(filepath=f, use_selection=True, object_types={"MESH"}, mesh_smooth_type="EDGE", bake_space_transform=True, axis_forward="-Z", axis_up="Y"); print(f, len(keep), "세모", tot, "%.1fMB" % (os.path.getsize(f) / 1e6))
