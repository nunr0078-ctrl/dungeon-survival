# 3층 소품을 본 화질로 구워 로블록스에 올릴 FBX 로 내보냄(그림 붙음)
#   python3 tools/floor3_paint.py <출력 폴더> [이름,이름… | all] [i/n]   → <출력>/<이름>.npz 대신 blend 묶음 없이 소품마다 obj 캐시, 마지막에 merge 로 묶음
#   python3 tools/floor3_paint.py <출력 폴더> merge                      → floor3_1.fbx … + floor3_props.json (묶음 하나 = 그림까지 18MB 이하)
import json, math, os, sys, time
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE + "/paint"); import bpy, cv2, numpy as np
OUT = sys.argv[1]; WHAT = sys.argv[2] if len(sys.argv) > 2 else "all"; os.makedirs(OUT + "/tex", exist_ok=True); os.makedirs(OUT + "/mesh", exist_ok=True); REF = json.load(open(HERE + "/../assets/floor3/시안색.json"))
SKIP = {"LizardPost", "BentTree", "SpireBase", "SpireMid", "SpireTop"}  # 트리포로 만드는 것


def load():
    src = open(HERE + "/floor3_props.py", encoding="utf-8").read(); src = src[:src.index("# ── 이 아래는 다음 묶음 ──")]; av = sys.argv; sys.argv = ["x", "-", "-", ""]; G = {"__file__": HERE + "/floor3_props.py", "__name__": "kit"}; exec(compile(src, "floor3_props", "exec"), G); sys.argv = av; return G


def mesh_io(o, path=None):
    me = o.data; n = len(me.vertices); co = np.empty(n * 3, np.float32); me.vertices.foreach_get("co", co); lp = [list(p.vertices) for p in me.polygons]; uv = np.empty(len(me.loops) * 2, np.float32)
    if me.uv_layers.active: me.uv_layers.active.data.foreach_get("uv", uv)
    sm = np.array([e.use_edge_sharp for e in me.edges]); ed = np.array([list(e.vertices) for e in me.edges], np.int32).reshape(-1, 2); np.savez(path, co=co.reshape(-1, 3), f=np.array([x for p in lp for x in p], np.int32), n=np.array([len(p) for p in lp], np.int32), uv=uv, sharp=ed[sm] if len(ed) else ed, col=np.array(o.get("col", [0, 0, 0])))


if WHAT != "merge":
    bpy.ops.wm.read_factory_settings(use_empty=True); G = load(); pb = G["paintbake"]; L3 = G["LOOK3"]; names = [n for n in L3 if n not in SKIP] if WHAT == "all" else WHAT.split(","); k, m = (int(x) for x in (sys.argv[3] if len(sys.argv) > 3 else "0/1").split("/")); sc = bpy.context.scene
    for i, n in enumerate(names):
        if i % m != k or (WHAT == "all" and os.path.exists(f"{OUT}/mesh/{n}.json")): continue
        t = time.time(); p = G["PROPS"][n](); op = {a: b for a, b in L3[n].items() if a != "no"}
        if L3[n].get("no"): op["ref"] = REF[str(L3[n]["no"])]
        os_ = pb.bake(p, sc.collection, op); cv2.imwrite(f"{OUT}/tex/T_{n}.jpg", (p._img[::-1, :, ::-1] * 255 + .5).astype(np.uint8), [cv2.IMWRITE_JPEG_QUALITY, 93]); info = {}
        for f in os.listdir(OUT + "/mesh"):
            if f.startswith(n + "__"): os.remove(f"{OUT}/mesh/{f}")
        for o in os_:
            part = o.name.split("__")[1].split(".")[0]; mesh_io(o, f"{OUT}/mesh/{n}__{part}.npz"); vs = np.array([v.co[:] for v in o.data.vertices]); lo, hi = vs.min(0), vs.max(0); info[part] = dict(size=[round(float(x), 4) for x in hi - lo], c=[round(float(x), 4) for x in (hi + lo) / 2], tris=sum(len(q.vertices) - 2 for q in o.data.polygons), **({"col": list(o["col"])} if "col" in o else {}))
        json.dump(info, open(f"{OUT}/mesh/{n}.json", "w")); print(n, info["Body"]["tris"], os_[0]["img"], os_[0]["fill"], os_[0]["dens"], "%.0fs" % (time.time() - t), flush=True)
        for o in os_: bpy.data.objects.remove(o, do_unlink=True)
        for c in (bpy.data.meshes, bpy.data.materials, bpy.data.images): [c.remove(x) for x in list(c) if x.users == 0]
else:
    names = sorted(f[:-5] for f in os.listdir(OUT + "/mesh") if f.endswith(".json")); only = sys.argv[3].split(",") if len(sys.argv) > 3 else None; names = [n for n in names if not only or n in only]; tag = sys.argv[4] if len(sys.argv) > 4 else "floor3"; res = {}; batches, cur, sz = [], [], 0
    for n in names:
        s = os.path.getsize(f"{OUT}/tex/T_{n}.jpg") + sum(os.path.getsize(f"{OUT}/mesh/{f}") for f in os.listdir(OUT + "/mesh") if f.startswith(n + "__")) * .6
        if cur and sz + s > 17.0e6: batches.append(cur); cur, sz = [], 0
        cur.append(n); sz += s
    batches.append(cur)
    for bi, b in enumerate(batches):
        bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene
        for n in b:
            res[n] = json.load(open(f"{OUT}/mesh/{n}.json"))
            for part in res[n]:
                d = np.load(f"{OUT}/mesh/{n}__{part}.npz"); me = bpy.data.meshes.new(f"{n}__{part}"); st = np.concatenate([[0], np.cumsum(d["n"])[:-1]]); me.from_pydata(d["co"].tolist(), [], [d["f"][a:a + c].tolist() for a, c in zip(st, d["n"])]); o = bpy.data.objects.new(me.name, me); sc.collection.objects.link(o); [setattr(q, "use_smooth", True) for q in me.polygons]
                if part == "Body":
                    me.uv_layers.new(name="UV").data.foreach_set("uv", d["uv"]); sh = {tuple(sorted(e)) for e in d["sharp"].tolist()}; [setattr(e, "use_edge_sharp", tuple(sorted(e.vertices)) in sh) for e in me.edges]
                    m = bpy.data.materials.new("T_" + n); m.use_nodes = True; nt = m.node_tree; tx = nt.nodes.new("ShaderNodeTexImage"); tx.image = bpy.data.images.load(f"{OUT}/tex/T_{n}.jpg"); nt.links.new(tx.outputs[0], nt.nodes["Principled BSDF"].inputs["Base Color"]); me.materials.append(m)
        bpy.ops.object.select_all(action="SELECT"); bpy.context.view_layer.objects.active = sc.objects[0]; f = f"{OUT}/{tag}_{bi + 1}.fbx"; bpy.ops.export_scene.fbx(filepath=f, use_selection=True, object_types={"MESH"}, path_mode="COPY", embed_textures=True, mesh_smooth_type="EDGE", bake_space_transform=True, axis_forward="-Z", axis_up="Y"); print(f, len(b), "%.1fMB" % (os.path.getsize(f) / 1e6), flush=True)
    json.dump(res, open(f"{OUT}/{tag}_props.json", "w")); print("소품", len(res), "세모", sum(q["tris"] for r in res.values() for q in r.values()))
