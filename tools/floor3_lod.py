# 3층 나무 · 갈대 · 움막 · 천막의 먼 자리용 가벼운 모형(12-25): 그림(UV)은 그대로 두고 면만 줄임 → client/FarCull 이 멀리서 바꿔 세움(그림은 원래 것을 같이 씀)
#   python3 tools/floor3_lod.py <floor3_paint 출력 폴더> <floor3_tripo.fbx> <출력 폴더> [이름,이름… | small] [2층 FBX 폴더]      → floor3_lod.fbx (이름 = 모형__부품)
#   small = 자잘한 소품 묶음(12-25 폰에서 재 보고 더함: 숲 밑 뿌리 · 바위 · 판돌이 언덕에서 내려다볼 때 삼각형의 절반이었음). 2층 바위 · 판돌은 그림 없이 면 색으로 되어 있어 색을 같이 내보냄
import bpy, numpy as np, os, sys
SRC, TRI, OUT = sys.argv[1:4]
DEC = dict(GlowTree=.16, TwinTree=.15, ThornTreeA=.2, ThornTreeB=.22, ThornTreeC=.3, LightTree=.22, StiltTree=.15, StiltTreeB=.2, MudTree=.16, WindTree=.2, WindPine=.25, LizardHut=.16, HideTent=.16, WatchTower=.22, DryWall=.3, LogWall=.3,
           FalconNest=.2, WormBoulder=.2, DomeShard=.25, GiantColumn=.3, ArchWall=.25, ColumnFallen=.25, GrandStair=.3, LedgeRock=.3, HexColumnsA=.45, LeanSlab=.45, BigFishBones=.25, DriftPile=.25, BigFire=.3, SpireWallA=.25, SpireWallDoor=.25, SpireWallB=.28, SpireWallC=.28, SpireShaft=.24)  # 줄이는 비율
SMALL = dict(CrawlRoots=.2, VineCurtain=.22, FairyNest=.14, FingerStump=.18, ThornArch=.22, ReedNest=.14, SnakeBush=.2, HoundBones=.14, GuideRope=.18, StoneBridge=.3, PlankWalk=.3, EggNest=.2, ReedBoat=.25, ShellShields=.25, FishRack=.3, HarpoonNet=.24,
             MudDome=.35, FrogEggs=.25, Shrine=.26, RestBench=.26, StoneStackA=.3, StoneStackB=.3, StaffRow=.4, SlateCairn=.4, ChainRail=.4, CrossbowTrap=.3, VioletCaps=.26, SpireChunk=.35, GiantColumnBroken=.4, MeatRack=.24, WeaponRack=.3, Barricade=.35, WarDrum=.35, TuskGate=.4, GateBeam=.35, OrcForge=.35)
SMALL_TRI = dict(LizardPost=.25, StatuePray=.22, StatueKneel=.22)
FLOOR2 = [("out/floor2_props", dict(TeethRocks__Rock=.16, CrackedSlabs__Rock=.3, BlockHeap__Rock=.16, CliffA__Rock=.3, CliffB__Rock=.3, CliffC__Rock=.3, RuinHeap__Rock=.25, WallCorner__Rock=.22, PostTorch__Rock=.25, DugStones__Rock=.2, StairStub__Rock=.3)),
          ("out/floor2_tripo", dict(SkullPost__Body=.2)), ("fix2/floor2_tripo", dict(HeadlessKnight__Body=.18, HandCart__Body=.22, LeanSkeleton__Body=.18))]
ONLY = sys.argv[4].split(",") if len(sys.argv) > 4 else None; F2 = sys.argv[5] if len(sys.argv) > 5 else None; DOTRI = {"BentTree": .16, "OrcHero": .16}
if ONLY == ["small"]: DEC, DOTRI, ONLY = SMALL, SMALL_TRI, None
else: F2 = None
SUB = dict(ThornReedA=.34, ThornReedB=.4, BentReeds=.34, TailReeds=.4, RotReeds=.4)  # 잎이 따로 떨어진 것: 줄기 몇 가닥만 남김
bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene; keep = []
def fit(co, lo, hi): a, b = co.min(0), co.max(0); return lo + (co - a) / np.maximum(1e-6, b - a) * (hi - lo)  # 둘레 상자를 원래와 똑같이(같은 크기로 세웠을 때 자리가 안 밀리게)
def build(n, co, faces, uv):
    me = bpy.data.meshes.new(n + "__Body"); me.from_pydata(co.tolist(), [], faces); me.uv_layers.new(name="UV").data.foreach_set("uv", np.asarray(uv, np.float32).ravel()); o = bpy.data.objects.new(me.name, me); sc.collection.objects.link(o); [setattr(p, "use_smooth", True) for p in me.polygons]; return o
def decimate(o, r):
    n0 = len(o.data.polygons); m = o.modifiers.new("d", "DECIMATE"); m.ratio = r; bpy.context.view_layer.objects.active = o; o.select_set(True); bpy.ops.object.modifier_apply(modifier="d"); o.select_set(False); return n0
for n in [*DEC, *(SUB if DEC is not SMALL else ())]:
    if ONLY and n not in ONLY: continue
    d = np.load(f"{SRC}/mesh/{n}__Body.npz"); co, st = d["co"], np.concatenate([[0], np.cumsum(d["n"])[:-1]]); F = [d["f"][a:a + c].tolist() for a, c in zip(st, d["n"])]; uv = d["uv"].reshape(-1, 2); lo, hi = co.min(0), co.max(0)
    if n in SUB:
        p = list(range(len(co)))
        def root(a):
            while p[a] != a: p[a] = p[p[a]]; a = p[a]
            return a
        for f in F:
            for a in f[1:]: p[root(a)] = root(f[0])
        ids = [root(f[0]) for f in F]; size = {}
        for i in set(ids): v = co[[j for j in range(len(co)) if root(j) == i]]; size[i] = float(np.ptp(v, axis=0).max())
        order = sorted(size, key=lambda i: -size[i]); pick, tot = set(), 0
        for i in order[::1]:
            c = ids.count(i)
            if tot + c > SUB[n] * len(F): continue
            pick.add(i); tot += c
        FK = [k for k, i in enumerate(ids) if i in pick]; use = sorted({v for k in FK for v in F[k]}); mp = {v: i for i, v in enumerate(use)}; o = build(n, fit(co[use], lo, hi), [[mp[v] for v in F[k]] for k in FK], np.concatenate([uv[st[k]:st[k] + d["n"][k]] for k in FK])); n0 = len(F)
    else:
        o = build(n, co, F, uv); n0 = decimate(o, DEC[n]); me = o.data; c2 = np.array([v.co[:] for v in me.vertices]); c2 = fit(c2, lo, hi); me.vertices.foreach_set("co", c2.astype(np.float32).ravel()); me.update()
    print(n, n0, "->", sum(len(q.vertices) - 2 for q in o.data.polygons), flush=True); keep.append(o)
b = set(bpy.data.objects); bpy.ops.import_scene.fbx(filepath=TRI)
for o in [o for o in bpy.data.objects if o not in b]:
    if o.type != "MESH" or o.name.split("__")[0] not in (ONLY or DOTRI): bpy.data.objects.remove(o, do_unlink=True); continue
    me = o.data; me.transform(o.matrix_world); o.matrix_world.identity(); o.parent = None; o.rotation_euler = (0, 0, 0); co = np.array([v.co[:] for v in me.vertices]); lo, hi = co.min(0), co.max(0); n0 = decimate(o, DOTRI.get(o.name.split("__")[0], .16)); me = o.data; c2 = fit(np.array([v.co[:] for v in me.vertices]), lo, hi); me.vertices.foreach_set("co", c2.astype(np.float32).ravel()); me.materials.clear(); me.update(); print(o.name, n0, "->", len(me.polygons)); keep.append(o)
for file, want in FLOOR2 if F2 else ():  # 2층에서 만든 바위 · 판돌(면 색) · 트리포 모형(그림)
    b = set(bpy.data.objects); bpy.ops.import_scene.fbx(filepath=f"{F2}/{file}.fbx")
    for o in [o for o in bpy.data.objects if o not in b]:
        if o.type != "MESH" or o.name.split(".")[0] not in want: bpy.data.objects.remove(o, do_unlink=True); continue
        me = o.data; me.transform(o.matrix_world); o.matrix_world.identity(); o.parent = None; o.rotation_euler = (0, 0, 0); co = np.array([v.co[:] for v in me.vertices]); lo, hi = co.min(0), co.max(0); n0 = decimate(o, want[o.name.split(".")[0]]); me = o.data; c2 = fit(np.array([v.co[:] for v in me.vertices]), lo, hi); me.vertices.foreach_set("co", c2.astype(np.float32).ravel()); me.materials.clear(); me.update(); print(o.name, n0, "->", len(me.polygons), [a.name for a in me.color_attributes]); keep.append(o)
bpy.ops.object.select_all(action="DESELECT"); [o.select_set(True) for o in keep]; bpy.context.view_layer.objects.active = keep[0]
bpy.ops.export_scene.fbx(filepath=os.path.join(OUT, "floor3_lod.fbx"), use_selection=True, object_types={"MESH"}, mesh_smooth_type="FACE", bake_space_transform=True, axis_forward="-Z", axis_up="Y", colors_type="SRGB"); print("세모", sum(len(q.vertices) - 2 for o in keep for q in o.data.polygons))
