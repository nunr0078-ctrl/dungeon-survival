# 4층 소품 가운데 트리포로 뽑은 것 여섯(assets/floor4/tripo_tasks.json) 다듬기: cave_tripo.py 와 같은 순서, 표만 다름
#   python3 tools/floor4_tripo.py <glb 폴더(meshopt 푼 것)> <출력 폴더> [미리보기.png]     → floor4_tripo.fbx · .json
import os, sys
_src = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "cave_tripo.py"), encoding="utf-8").read()
_a, _b = _src.index("T = {\n"), _src.index("ROCK = np.array(")
# 이름: (파일, 기준 축, 스터드, 남길 면, 앞면 돌리기(도), 바닥에 묻는 깊이)
T = {
    "StatueGuard": ("StatueGuard", "z", 20, 5200, -90, .1), "RockingHorse": ("RockingHorse", "z", 5.4, 4200, -90, 0), "GoatPole": ("GoatPole", "z", 11, 4600, -90, 0), "BullBlock": ("BullBlock", "z", 7, 3200, -90, 0),
    "StatueSit": ("StatueSit", "z", 6.2, 2600, -90, .05), "StatueStand": ("StatueStand", "z", 8.4, 2600, -90, .05),
}
STONE = {}
if os.environ.get("ONLY"): T = {k: T[k] for k in os.environ["ONLY"].split(",")}
exec(compile((_src[:_a] + _src[_b:]).replace("cave_tripo", "floor4_tripo"), "cave_tripo", "exec"))
