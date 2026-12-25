# 5층 소품 가운데 트리포로 뽑은 것 넷(assets/floor5/tripo_tasks.json) 다듬기: cave_tripo.py 와 같은 순서, 표만 다름
#   python3 tools/floor5_tripo.py <glb 폴더(meshopt 푼 것)> <출력 폴더> [미리보기.png]     → floor5_tripo.fbx · .json
import os, sys
_src = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "cave_tripo.py"), encoding="utf-8").read()
_a, _b = _src.index("T = {\n"), _src.index("ROCK = np.array(")
# 이름: (파일, 기준 축, 스터드, 남길 면, 앞면 돌리기(도), 바닥에 묻는 깊이)
T = {
    "AshExplorer": ("AshExplorer", "z", 5.4, 5200, -90, .08), "WailCliff": ("WailCliff", "z", 62, 7600, -90, 1.0), "HorseArmour": ("HorseArmour", "x", 10.5, 5600, -90, .12), "BeastBones": ("BeastBones", "x", 19, 7600, -90, .25),
}
STONE = {}; SAT5 = {"WailCliff": .42, "AshExplorer": .35, "HorseArmour": .8}
CUT = {"WailCliff": (24, (-16.2, 31.5))}  # 앞에서 이만큼만 남기고(뒤는 벽 속) · 남길 좌우(왼쪽 끝 밋밋한 기둥은 자름)
TONE = {"WailCliff": .74, "AshExplorer": .86}  # 그림 밝기
def slice_(name, o):
    import bmesh; from mathutils import Vector
    if name not in CUT: return
    dep, (x0, x1) = CUT[name]; me = o.data; bm = bmesh.new(); bm.from_mesh(me); y0 = min(v.co.y for v in bm.verts)
    for co, no in (((0, y0 + dep, 0), (0, 1, 0)), ((x0, 0, 0), (-1, 0, 0)), ((x1, 0, 0), (1, 0, 0))): bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=co, plane_no=no, clear_outer=True)
    c = (x0 + x1) / 2; [setattr(v, "co", Vector((v.co.x - c, v.co.y - y0, v.co.z))) for v in bm.verts]; bm.to_mesh(me); bm.free()  # 기준점 = 앞면 가운데(벽 선)
if os.environ.get("ONLY"): T = {k: T[k] for k in os.environ["ONLY"].split(",")}
exec(compile((_src[:_a] + _src[_b:]).replace("SAT = {", "SAT = {**SAT5, ").replace("cave_tripo", "floor5_tripo").replace("    for p in me.polygons: p.use_smooth = True\n", "    slice_(name, o); me = o.data; lo = Vector([min(v.co[i] for v in me.vertices) for i in range(3)]) / k; hi = Vector([max(v.co[i] for v in me.vertices) for i in range(3)]) / k\n    for p in me.polygons: p.use_smooth = True\n", 1)
    .replace("img.pixels = a.reshape(-1); img.pack()", "a[:, :3] *= TONE.get(img.name[2:].split('.')[0], 1); img.pixels = a.reshape(-1); img.pack()").replace("res[name] = [round(x, 4) for x in (d.x, d.z, d.y)] + [0, round(d.z / 2 - sink, 4), 0, len(me.polygons)]", "m_ = (lo + hi) / 2 * k; res[name] = [round(x, 4) for x in (d.x, d.z, d.y)] + ([round(m_.x, 4), round(m_.z, 4), round(-m_.y, 4)] if name in CUT else [0, round(d.z / 2 - sink, 4), 0]) + [len(me.polygons)]"), "cave_tripo", "exec"))
