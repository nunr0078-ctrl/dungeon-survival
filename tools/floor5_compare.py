# 시안과 맞대 보는 판(5층): python3 tools/floor5_compare.py <구운 폴더> <출력.jpg> <이름,이름…> [열수=3]   왼쪽 = 시안 칸 · 오른쪽 = 만든 것. CELL · CAM(보는 쪽 x,y,z) 환경 변수
#   시안 칸은 소품 장 그림(폴더 REFDIR, 기본 /tmp/f5/p)에서 잘라 씀. 번호 = LOOK5 의 no 또는 see
import sys, os, json, math, re
H = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, H + "/paint"); import bpy, numpy as np
from PIL import Image, ImageDraw, ImageFont
import paintbake as pb
FIN, OUT, NAMES = sys.argv[1], sys.argv[2], sys.argv[3].split(","); COLS = int(sys.argv[4]) if len(sys.argv) > 4 else 3; REF = os.environ.get("REFDIR", "/tmp/f5/p"); CE = int(os.environ.get("CELL", 420))
SHEETS = "s_camp,s_life,s_rock,h_rock,h_thing,h_boss,w_rock,w_thing,f_rock,f_thing,a_ash,m_wild,m_house,l_lake,g_thing".split(",")
av = sys.argv; sys.argv = ["x", "-", "-", ""]; G_ = {"__file__": H + "/floor5_props.py", "__name__": "kit"}; exec(compile(open(H + "/floor5_props.py", encoding="utf-8").read(), "floor5_props", "exec"), G_); sys.argv = av; NO = {k: v.get("see") or v.get("no") for k, v in G_["LOOK5"].items()}
bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene; groups = {}
def mat_img(n):
    m = bpy.data.materials.new("T_" + n); m.use_nodes = True; t = m.node_tree; x = t.nodes.new("ShaderNodeTexImage"); x.image = bpy.data.images.load(f"{FIN}/tex/T_{n}.jpg"); b = t.nodes["Principled BSDF"]; b.inputs["Roughness"].default_value = .95; b.inputs["Specular IOR Level"].default_value = .05; t.links.new(x.outputs[0], b.inputs["Base Color"]); return m
def mat_col(part, c):
    m = bpy.data.materials.new(part); m.use_nodes = True; b = m.node_tree.nodes["Principled BSDF"]; c = [v / 255 if max(c) > 1.01 else v for v in c][:3]; lin = [v ** 2.2 for v in c]
    if part == "Glow": b.inputs["Emission Color"].default_value = (*lin, 1); b.inputs["Emission Strength"].default_value = 1.6; b.inputs["Base Color"].default_value = (0, 0, 0, 1)
    else: b.inputs["Base Color"].default_value = (*lin, 1); b.inputs["Roughness"].default_value = .3; b.inputs["Alpha"].default_value = .7 if part in ("Pane", "Water") else 1
    return m
for n in NAMES:
    out = []
    for q in n.split("+"):
        for part, inf in json.load(open(f"{FIN}/mesh/{q}.json")).items():
            d = np.load(f"{FIN}/mesh/{q}__{part}.npz"); me = bpy.data.meshes.new(f"{q}__{part}"); st = np.concatenate([[0], np.cumsum(d["n"])[:-1]]); me.from_pydata(d["co"].tolist(), [], [d["f"][a:a + c].tolist() for a, c in zip(st, d["n"])]); [setattr(f, "use_smooth", True) for f in me.polygons]
            if part == "Body": me.uv_layers.new(name="UV").data.foreach_set("uv", d["uv"]); sh = {tuple(sorted(e)) for e in d["sharp"].tolist()}; [setattr(e, "use_edge_sharp", tuple(sorted(e.vertices)) in sh) for e in me.edges]; me.materials.append(mat_img(q))
            else: me.materials.append(mat_col(part, inf.get("col") or [200, 170, 255]))
            o = bpy.data.objects.new(me.name, me); sc.collection.objects.link(o); out.append(o)
    groups[n] = out
T_ = f"/tmp/_f5c{os.getpid()}.png"; pb.board(groups, T_, COLS, CE)
FB = "/usr/share/fonts/opentype/noto/NotoSansCJK-Bold.ttc"; f2 = ImageFont.truetype(FB, 20, index=1); im = Image.open(T_).convert("RGBA"); im = Image.alpha_composite(Image.new("RGBA", im.size, (124, 124, 124, 255)), im).convert("RGB"); os.remove(T_); N = list(groups); rows = math.ceil(len(N) / COLS); g = 10; lh = 32; wd = CE * 2 + g
bd = Image.new("RGB", (COLS * wd + g, g + rows * (CE + lh + g)), (24, 22, 28)); dr = ImageDraw.Draw(bd)
for k, n in enumerate(N):
    x, y = g + k % COLS * wd, g + k // COLS * (CE + lh + g); dr.rectangle((x, y, x + wd - g - 1, y + CE + lh), fill=(124, 124, 124)); bd.paste(im.crop((k % COLS * CE, k // COLS * CE, k % COLS * CE + CE, k // COLS * CE + CE)), (x + CE, y)); r = NO.get(n.split("+")[0])
    if r:
        c = Image.open(f"{REF}/{SHEETS[(r - 1) // 6]}.png").convert("RGB"); w, h = c.size; j = (r - 1) % 6; c = c.crop((int(j % 3 * w / 3), int(j // 3 * h / 2), int((j % 3 + 1) * w / 3), int((j // 3 + 1) * h / 2))); f = min(CE / c.width, CE / c.height); c = c.resize((int(c.width * f), int(c.height * f)), Image.LANCZOS); bd.paste(c, (x + (CE - c.width) // 2, y + (CE - c.height) // 2))
    dr.rectangle((x, y + CE, x + wd - g - 1, y + CE + lh), fill=(40, 37, 45)); dr.text((x + 10, y + CE + 2), f"{r or ''} {n}", font=f2, fill=(238, 232, 220))
bd.save(OUT, quality=88); print(OUT, bd.size)
