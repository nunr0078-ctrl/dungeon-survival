# 완성본 비교판: python3 fincmp.py 출력.jpg 제목 "이름,이름…" 열수   (왼쪽 시안 · 오른쪽 만든 것)
import sys, os, json, math
sys.path.insert(0, "/home/claude/dungeon-survival/tools/paint"); import bpy, numpy as np
from mathutils import Matrix as Mx
import paintbake as pb
OUT, TITLE, NAMES, COLS = sys.argv[1], sys.argv[2], sys.argv[3].split(","), int(sys.argv[4]); FIN = os.environ.get("FIN", "/tmp/f3/fin")
src = open("/home/claude/dungeon-survival/tools/floor3_props.py", encoding="utf-8").read(); i = src.index("LOOK3 = {"); import re
NO = {m.group(1): int(m.group(2)) for m in re.finditer(r'"(\w+)": dict\((?:[^()]|\([^()]*\))*?no=(\d+)', src[i:src.index("\n}", i)])}
NO.update(SpireAll=1, HouseAll=25, HouseInside=25, StatuePray=97, StatueKneel=99, OrcHero=117, LizardPost=64, BentTree=8)
LAB = json.load(open("/tmp/f3/t/label.json"))
bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene; groups = {}
def mat_img(n):
    m = bpy.data.materials.new("T_" + n); m.use_nodes = True; t = m.node_tree; x = t.nodes.new("ShaderNodeTexImage"); x.image = bpy.data.images.load(f"{FIN}/tex/T_{n}.jpg"); b = t.nodes["Principled BSDF"]; b.inputs["Roughness"].default_value = .92; b.inputs["Specular IOR Level"].default_value = .1; t.links.new(x.outputs[0], b.inputs["Base Color"]); return m
def mat_col(part, c):
    m = bpy.data.materials.new(part); m.use_nodes = True; b = m.node_tree.nodes["Principled BSDF"]; c = [v / 255 if max(c) > 1.01 else v for v in c][:3]; lin = [v ** 2.2 for v in c]
    if part == "Glow": b.inputs["Emission Color"].default_value = (*lin, 1); b.inputs["Emission Strength"].default_value = 2.2; b.inputs["Base Color"].default_value = (0, 0, 0, 1)
    else: b.inputs["Base Color"].default_value = (*lin, 1); b.inputs["Roughness"].default_value = .2; b.inputs["Alpha"].default_value = .55 if part in ("Pane", "Water") else 1
    return m
def load(n, M=Mx()):
    out = []
    for part, inf in json.load(open(f"{FIN}/mesh/{n}.json")).items():
        d = np.load(f"{FIN}/mesh/{n}__{part}.npz"); me = bpy.data.meshes.new(f"{n}__{part}"); st = np.concatenate([[0], np.cumsum(d["n"])[:-1]]); me.from_pydata(d["co"].tolist(), [], [d["f"][a:a + c].tolist() for a, c in zip(st, d["n"])]); [setattr(q, "use_smooth", True) for q in me.polygons]
        if part == "Body": me.uv_layers.new(name="UV").data.foreach_set("uv", d["uv"]); sh = {tuple(sorted(e)) for e in d["sharp"].tolist()}; [setattr(e, "use_edge_sharp", tuple(sorted(e.vertices)) in sh) for e in me.edges]; me.materials.append(mat_img(n))
        else: me.materials.append(mat_col(part, inf.get("col") or [200, 170, 255]))
        me.transform(M); o = bpy.data.objects.new(me.name, me); sc.collection.objects.link(o); out.append(o)
    return out
Rz = lambda a: Mx.Rotation(math.radians(a), 4, "Z"); T = Mx.Translation; TRI = {"LizardPost", "BentTree", "StatuePray", "StatueKneel", "OrcHero"}; tri = {}
if TRI & set(NAMES):
    b = set(bpy.data.objects); bpy.ops.import_scene.fbx(filepath="/tmp/f3/out/floor3_tripo.fbx")
    for o in [o for o in bpy.data.objects if o not in b]:
        n = o.name.split("__")[0]
        if o.type != "MESH" or n not in NAMES: bpy.data.objects.remove(o, do_unlink=True); continue
        me = o.data; me.transform(o.matrix_world); o.matrix_world.identity(); o.parent = None; o.rotation_euler = (0, 0, 0); m = bpy.data.materials.new("P"); m.use_nodes = True; tt = m.node_tree; bs = tt.nodes["Principled BSDF"]; bs.inputs["Roughness"].default_value = .92; v = tt.nodes.new("ShaderNodeVertexColor"); v.layer_name = me.color_attributes[0].name
        tex = next(x.image for x in me.materials[0].node_tree.nodes if x.type == "TEX_IMAGE"); x = tt.nodes.new("ShaderNodeTexImage"); x.image = tex; mx = tt.nodes.new("ShaderNodeMix"); mx.data_type = "RGBA"; mx.blend_type = "MULTIPLY"; mx.inputs[0].default_value = 1; tt.links.new(v.outputs[0], mx.inputs[6]); tt.links.new(x.outputs[0], mx.inputs[7]); tt.links.new(mx.outputs[2], bs.inputs["Base Color"]); me.materials.clear(); me.materials.append(m); tri[n] = [o]
for n in NAMES:
    if n in TRI: groups[n] = tri[n]; continue
    if n == "SpireAll":
        g = []
        for k in range(4): g += load("SpireWallDoor" if k == int(os.environ.get("DOOR","0")) else "SpireWallA", Rz(90 * k) @ T((0, -18, 0))) + load("SpireWallB", T((0, 0, 27)) @ Rz(90 * k) @ T((0, -15, 0))) + load("SpireWallC", T((0, 0, 52)) @ Rz(90 * k) @ T((0, -12.3, 0)))
        groups[n] = g + load("SpireDoor", Rz(90 * int(os.environ.get("DOOR","0"))) @ T((0, -16.6, 0))) + (load("SpireShaft", T((0, 0, 82))) if not os.environ.get("NOSHAFT") else [])
        for o in groups[n]: o.data.transform(Mx.Diagonal((1.16, 1.16, 1, 1)))
        continue
    if n == "HouseAll": groups[n] = load("HouseFront") + load("HouseBack") + load("HouseRoof") + load("WitchDoor", T((.85, -10.35, 0))); continue
    groups[n] = load(n)
CE = int(os.environ.get("CELL", 380)); pb.board(groups, "/tmp/f3/t/_f%d.png" % os.getpid(), COLS, CE)
from PIL import Image, ImageDraw, ImageFont
import glob
FB = next(iter(glob.glob("/usr/share/fonts/**/NotoSansCJK*Bold*", recursive=True) + glob.glob("/usr/share/fonts/**/Nanum*Bold*", recursive=True) + glob.glob("/usr/share/fonts/**/*CJK*", recursive=True))); f1 = ImageFont.truetype(FB, 40, index=1 if FB.endswith("ttc") else 0); f2 = ImageFont.truetype(FB, 21, index=1 if FB.endswith("ttc") else 0)
im = Image.open("/tmp/f3/t/_f%d.png" % os.getpid()).convert("RGBA"); im = Image.alpha_composite(Image.new("RGBA", im.size, (124, 124, 124, 255)), im).convert("RGB"); N = list(groups); rows = math.ceil(len(N) / COLS); g = 14; lh = 40; wd = CE * 2 + g; top = 96
bd = Image.new("RGB", (COLS * wd + g, top + rows * (CE + lh + g) + g), (24, 22, 28)); dr = ImageDraw.Draw(bd); dr.text((g + 4, 22), TITLE, font=f1, fill=(236, 226, 206)); dr.text((g + 10 + dr.textlength(TITLE, font=f1) + 20, 40), "왼쪽 = 고르신 시안 · 오른쪽 = 만든 3D", font=f2, fill=(170, 164, 156))
for k, n in enumerate(N):
    x, y = g + k % COLS * wd, top + k // COLS * (CE + lh + g); dr.rectangle((x, y, x + wd - g - 1, y + CE + lh), fill=(124, 124, 124)); bd.paste(im.crop((k % COLS * CE, k // COLS * CE, k % COLS * CE + CE, k // COLS * CE + CE)), (x + CE, y)); r = NO.get(n)
    if r and n not in ("StoneBridge", "SpireShaft", "HexPaveA", "HexPaveB"):
        c = Image.open(f"/tmp/f3/ref/{r}.png").convert("RGB"); f = min(CE * .94 / c.width, CE * .94 / c.height); c = c.resize((int(c.width * f), int(c.height * f)), Image.LANCZOS); bd.paste(c, (x + (CE - c.width) // 2, y + (CE - c.height) // 2))
    dr.line((x + CE, y, x + CE, y + CE), fill=(92, 92, 92), width=2); dr.rectangle((x, y + CE, x + wd - g - 1, y + CE + lh), fill=(40, 37, 45)); dr.text((x + 12, y + CE + 6), LAB.get(n, n), font=f2, fill=(238, 232, 220))
bd.save(OUT, quality=90); print(OUT, bd.size)
