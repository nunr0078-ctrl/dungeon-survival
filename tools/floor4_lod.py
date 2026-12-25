# 4층 소품의 먼 자리용 가벼운 모형(12-25): 그림(UV)은 그대로 두고 면만 줄임 → client/FarCull 이 멀리서 바꿔 세움
#   python3 tools/floor4_lod.py <floor4_paint 출력 폴더> <floor4_statues.fbx> <출력 폴더>   → floor4_lod.fbx (이름 = 모형__Body)
#   움직이는 것(문짝 · 쇠창살 · 추)은 넣지 않는다: 먼 모형은 처음 자리에 서 있어서 문이 열려도 닫혀 보임
import bpy, numpy as np, os, sys
SRC, TRI, OUT = sys.argv[1:4]; os.makedirs(OUT, exist_ok=True)
DEC = dict(WallStair=.13, WallStairEnd=.18, RuinBridge=.13, CornerPillar=.22, PillarFrost=.14, PillarHot=.22, PaleColumn=.25, StairFlight=.25, Niche=.18, DoorFrame=.2, WingWall=.16, WingPanel=.16, CeilBeam=.3, RubbleHeap=.25, FloorSeal=.35, GateArch=.2, BigBones=.16,
           EyeWall=.18, EyePillar=.2, AxeBeam=.35, ArrowHoles=.4, TorchPier=.3, BrickRib=.3, HallArch=.22, HiddenFrame=.3, BossFrame=.2, SkullHeap=.12, SkullMount=.12, IronBrazier=.25, GemAltar=.3, CampPot=.25, IceDoor=.3, SnowHeap=.3,
           ArenaGate=.25, ArenaPost=.25, SandWeapons=.25, StandArch=.25, IsleA=.14, IsleB=.14, StepIsle=.3, InvTree=.22, HangRoots=.22, FlowerMat=.2, FloatRock=.25, Arcade=.16, FlowerArch=.2, VineBench=.22, Hedge=.3, GardenLamp=.45, InvFountain=.45)
DOTRI = dict(StatueGuard=.16, StatueFallen=.18, StatueSitL=.4, StatueStandL=.4, BullBlock=.25, GoatPole=.22, RockingHorse=.22)
bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene; keep = []; tot = [0, 0]
def dec(o, r): n0 = sum(len(p.vertices) - 2 for p in o.data.polygons); m = o.modifiers.new("t", "TRIANGULATE"); m = o.modifiers.new("d", "DECIMATE"); m.ratio = r; bpy.context.view_layer.objects.active = o; [q.select_set(False) for q in bpy.context.selected_objects]; o.select_set(True); [bpy.ops.object.modifier_apply(modifier=k) for k in ("t", "d")]; tot[0] += n0; tot[1] += len(o.data.polygons); return n0
def same_box(o, lo, hi): co = np.array([v.co[:] for v in o.data.vertices], np.float32); a, b = co.min(0), co.max(0); co = lo + (co - a) / np.maximum(1e-6, b - a) * (hi - lo); o.data.vertices.foreach_set("co", co.ravel())
for n, r in DEC.items():
    f = f"{SRC}/mesh/{n}__Body.npz"
    if not os.path.exists(f): print("없음", n); continue
    d = np.load(f); st = np.concatenate([[0], np.cumsum(d["n"])[:-1]]); me = bpy.data.meshes.new(n + "__Body"); me.from_pydata(d["co"].tolist(), [], [d["f"][a:a + c].tolist() for a, c in zip(st, d["n"])]); me.uv_layers.new(name="UV").data.foreach_set("uv", d["uv"].ravel()); o = bpy.data.objects.new(me.name, me); sc.collection.objects.link(o); [setattr(p, "use_smooth", True) for p in me.polygons]; lo, hi = d["co"].min(0), d["co"].max(0); dec(o, r); same_box(o, lo, hi); keep.append(o)
bpy.ops.import_scene.fbx(filepath=TRI)
for o in list(sc.objects):
    if o in keep: continue
    n = o.name.split("__")[0].split(".")[0]
    if o.type != "MESH" or n not in DOTRI: bpy.data.objects.remove(o, do_unlink=True); continue
    m = o.matrix_world.copy(); o.parent = None; o.data.transform(m); o.matrix_world.identity(); co = np.array([v.co[:] for v in o.data.vertices]); lo, hi = co.min(0), co.max(0); dec(o, DOTRI[n]); same_box(o, lo, hi); o.data.transform(__import__("mathutils").Matrix.Scale(.01, 4)) if (hi - lo).max() > 200 else None; o.name = o.data.name = n + "__Body"; o.data.materials.clear(); keep.append(o)
[o.select_set(True) for o in keep]; f = OUT + "/floor4_lod.fbx"; bpy.ops.export_scene.fbx(filepath=f, use_selection=True, object_types={"MESH"}, mesh_smooth_type="EDGE", bake_space_transform=True, axis_forward="-Z", axis_up="Y"); print(f, len(keep), "세모", tot, "%.1fMB" % (os.path.getsize(f) / 1e6))
