# 2층 소품 가운데 트리포로 뽑은 것(assets/floor2/tripo_tasks.json) 다듬기: cave_tripo.py 와 같은 순서, 표만 다름
#   python3 tools/floor2_tripo.py <glb 폴더(meshopt 푼 것)> <출력 폴더> [미리보기.png|-] [a|b]     → floor2_tripo[_a|_b].fbx · .json   (로블록스는 한 파일 20MB 까지라 둘로 나눠 올림)
import os, sys
_src = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "cave_tripo.py"), encoding="utf-8").read()
_a, _b = _src.index("T = {\n"), _src.index("ROCK = np.array(")
# 이름: (파일, 기준 축, 스터드, 남길 면, 앞면 돌리기(도), 바닥에 묻는 깊이)
T = {
    "RootArch": ("rootarch6", "x", 27, 5200, -90, .4), "GoblinBurrow": ("burrow13", "x", 18, 4200, -90, .4), "HobTent": ("tent19", "x", 16, 5200, -90, .15), "SkullPost": ("skullpost20", "z", 12.5, 3800, -90, .3),
    "FurSeat": ("furseat21", "x", 10, 3400, -90, .2), "TrashHeap": ("trash43", "x", 13.5, 5600, -90, .3), "HandCart": ("cart47", "x", 12, 4200, -90, .05), "CorpseFlower": ("flower62", "x", 9, 3200, -90, .2),
    "MudBones": ("mudbones64", "x", 9.5, 4600, -90, .3), "LeanSkeleton": ("skeleton67", "z", 8.6, 5600, -90, .1), "Hearse": ("hearse69", "x", 15, 5600, -90, .05), "HeadlessKnight": ("knight70", "z", 17, 5200, -90, .2),
    "HeadlessRider": ("rider70b", "z", 21, 6500, -90, .2), "StoneFace": ("face81", "x", 18, 4200, -90, 1.4), "KobTent": ("kobtent88", "x", 14, 4800, -90, .15), "KobShields": ("shields89", "x", 7.6, 3800, -90, .45),
    "WormHusk": ("husk92", "x", 27, 4800, -90, 1.3), "SleepGolem": ("golem94", "x", 18, 5600, -90, .4), "GiantSoldier": ("soldier95", "z", 22, 5200, -90, .3), "GolemChest": ("chest96", "z", 9.5, 4200, -90, .3), "OldTreeT": ("tree1", "z", 22, 5200, -90, .3),
}
STONE = {}
PART = sys.argv[4] if len(sys.argv) > 4 else ""
if PART: _n = sorted(T); T = {k: T[k] for k in (_n[:11] if PART == "a" else _n[11:])}
if os.environ.get("ONLY"): T = {k: T[k] for k in os.environ["ONLY"].split(",")}  # 몇 개만 다시 뽑을 때: ONLY=GiantSoldier python3 tools/floor2_tripo.py …
if len(sys.argv) > 3 and sys.argv[3] == "-": del sys.argv[3:]
exec(compile((_src[:_a] + _src[_b:]).replace("cave_tripo", "floor2_tripo" + ("_" + PART if PART else "")).replace("sc.render.resolution_y = 830", "sc.render.resolution_y = 2000").replace("Vector((4, 0, -1))", "Vector((4, 0, -4))"), "cave_tripo", "exec"))
