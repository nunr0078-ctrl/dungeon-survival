# 먼 자리용 모형 둘째 묶음(12-26): 다 구운 모형의 면을 억지로 줄이면 그림이 찢어져 46 스터드 앞에서 흉했음 →
#   ① 바위 · 벽 · 얼음(F5_LOW=.2 python3 tools/floor5_paint.py <low 폴더> 이름,…): 같은 식으로 면 2할로 다시 빚어 256 그림으로 따로 구운 것
#   ② 조각을 이어 만든 것(수레 · 짐 · 기둥바위 …): 그림의 이음매를 지키며 줄임(meshoptimizer)
#   python3 tools/floor5_low.py <본 굽기 폴더> <low 폴더> <출력 폴더> [이름=비율,…]  → floor5_low.fbx(①, 제 그림) · floor5_low2.fbx(②, 본 그림을 같이 씀)   크기 상자는 본 모형과 똑같게 맞춤(client/FarCull 이 같은 크기로 세움)
import sys, os, glob, ctypes as ct
import bpy, numpy as np
from meshoptimizer._loader import lib
FULL, LOW, OUT = sys.argv[1:4]; os.makedirs(OUT, exist_ok=True); F = np.float32
KEEP = dict(CargoPile=.36, SackCart=.36, HouseRoof=.30, BurstMirror=.26, MeltChain=.40, HexCauseway=.42, HexCluster=.45, CrackGround=.42, IronFireBowl=.45, FallenArms=.32, TrayRimA=.45, TrayRimB=.45, SwordCairn=.34, IceBush=.42, FrozenHearth=.34, SnowSled=.30)
if len(sys.argv) > 4: KEEP = {a.split('=')[0]: float(a.split('=')[1]) for a in sys.argv[4].split(',')}  # 새로 만든 것만
def tris(q):
    st = np.concatenate([[0], np.cumsum(q["n"])[:-1]]); T = np.array([(a, a + j, a + j + 1) for a, k in zip(st, q["n"]) for j in range(1, k - 1)]); return q["f"][T], q["uv"].reshape(-1, 2)[T]
def boxed(P, lo, hi):  # 본 모형의 상자 안으로 누르고 두 모서리에 티끌 세모를 둠
    P = np.clip(P, lo, hi); e = .02; c = lambda q, s: np.array([q, q + s * np.array([e, 0, 0]), q + s * np.array([0, e, e])]); return np.concatenate([P, c(lo, 1), c(hi, -1)])
def obj(name, P, T, U, img):
    me = bpy.data.meshes.new(name); me.from_pydata(P.tolist(), [], T.tolist()); me.uv_layers.new(name="UV").data.foreach_set("uv", U.astype(F).ravel()); me.shade_smooth(); o = bpy.data.objects.new(name, me); sc.collection.objects.link(o); m = bpy.data.materials.new(name); m.use_nodes = True
    if img: t = m.node_tree.nodes.new("ShaderNodeTexImage"); t.image = bpy.data.images.load(img); m.node_tree.links.new(t.outputs[0], next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED").inputs["Base Color"])
    me.materials.append(m); return o
def smooth_of(o, ang=38):  # 모서리는 또렷하게
    import math; bpy.context.view_layer.objects.active = o; o.select_set(True); bpy.ops.object.shade_smooth_by_angle(angle=math.radians(ang)) if hasattr(bpy.ops.object, "shade_smooth_by_angle") else None; o.select_set(False)
def save(f): bpy.ops.object.select_all(action="SELECT"); bpy.ops.export_scene.fbx(filepath=f, use_selection=True, object_types={"MESH"}, path_mode="COPY", embed_textures=True, bake_space_transform=True, axis_forward="-Z", axis_up="Y", mesh_smooth_type="EDGE"); print(f, "%.1fMB" % (os.path.getsize(f) / 1e6))
bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene; tot = 0
for f in sorted(glob.glob(f"{LOW}/mesh/*__Body.npz")):
    n = os.path.basename(f)[:-10]; a, b = np.load(f"{FULL}/mesh/{n}__Body.npz"), np.load(f); lo, hi = a["co"].min(0).astype(float), a["co"].max(0).astype(float); T, U = tris(b); P = boxed(b["co"].astype(float), lo, hi); k = len(P); T = np.concatenate([T, [[k - 6, k - 5, k - 4], [k - 3, k - 2, k - 1]]]); U = np.concatenate([U, np.full((2, 3, 2), .5)]); smooth_of(obj(n + "__Body", P, T, U, f"{LOW}/tex/T_{n}.jpg")); tot += len(T)
save(f"{OUT}/floor5_low.fbx"); print("①", tot)
bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene; S = lib.meshopt_simplifyWithAttributes; S.restype = ct.c_size_t; z = ct.c_size_t; fp, ip = ct.POINTER(ct.c_float), ct.POINTER(ct.c_uint); S.argtypes = [ip, ip, z, fp, z, z, fp, z, fp, z, ct.POINTER(ct.c_ubyte), z, ct.c_float, ct.c_uint, fp]
for n, r in KEEP.items():
    a = np.load(f"{FULL}/mesh/{n}__Body.npz"); T, U = tris(a); key = np.concatenate([T.reshape(-1, 1).astype(float), np.round(U.reshape(-1, 2) * 4096)], 1); u, i, inv = np.unique(key, axis=0, return_index=True, return_inverse=True); P = np.ascontiguousarray(a["co"][T.reshape(-1)[i]].astype(F)); A = np.ascontiguousarray(U.reshape(-1, 2)[i].astype(F)); I = np.ascontiguousarray(inv.reshape(-1).astype(np.uint32)); out = np.zeros_like(I); e = ct.c_float(0); w = np.array([1, 1], F); d = lambda q, t: q.ctypes.data_as(t)
    k = S(d(out, ip), d(I, ip), len(I), d(P, fp), len(P), 12, d(A, fp), 8, d(w, fp), 2, None, int(len(I) * r / 3) * 3, .06, 8, ct.byref(e)); t = out[:k].reshape(-1, 3); lo, hi = a["co"].min(0).astype(float), a["co"].max(0).astype(float); Q = boxed(P.astype(float), lo, hi); m = len(Q); print(n, len(I) // 3, "→", len(t), "%.3f" % e.value)
    used, t2 = np.unique(np.concatenate([t, [[m - 6, m - 5, m - 4], [m - 3, m - 2, m - 1]]]), return_inverse=True); t2 = t2.reshape(-1, 3); uv = np.concatenate([A, np.full((6, 2), .5)])[used]; smooth_of(obj(n + "__Body", Q[used], t2, uv[t2], None))
save(f"{OUT}/floor5_low2.fbx")
