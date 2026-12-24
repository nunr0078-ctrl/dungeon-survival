# 3층 소품 가운데 트리포로 뽑은 것 다섯(assets/floor3/tripo_tasks.json) 다듬기: cave_tripo.py 와 같은 순서, 표만 다름
#   python3 tools/floor3_tripo.py <glb 폴더(meshopt 푼 것)> <출력 폴더> [미리보기.png]     → floor3_tripo.fbx · .json
import os, sys
_src = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "cave_tripo.py"), encoding="utf-8").read()
_a, _b = _src.index("T = {\n"), _src.index("ROCK = np.array(")
# 이름: (파일, 기준 축, 스터드, 남길 면, 앞면 돌리기(도), 바닥에 묻는 깊이)
T = {
    "LizardPost": ("LizardPost", "z", 12, 3200, -90, .3), "BentTree": ("BentTree", "z", 26, 6500, -90, .4), "StatuePray": ("StatuePray", "z", 12, 4200, -90, .1), "StatueKneel": ("StatueKneel", "z", 9, 4200, -90, .1), "OrcHero": ("OrcHero", "z", 25, 7000, -90, .2),
}
STONE = {}
_src = _src.replace("SAT = {", "SAT = {\"LizardPost\": .72, \"OrcHero\": .85, ")
if os.environ.get("ONLY"): T = {k: T[k] for k in os.environ["ONLY"].split(",")}
exec(compile((_src[:_a] + _src[_b:]).replace("cave_tripo", "floor3_tripo"), "cave_tripo", "exec"))
