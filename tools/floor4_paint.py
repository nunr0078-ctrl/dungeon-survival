# 4층 소품을 본 화질로 구워 로블록스에 올릴 FBX 로 내보냄(그림 붙음). floor3_paint.py 와 같은 순서, 표만 다름
#   python3 tools/floor4_paint.py <출력 폴더> [이름,이름… | all] [i/n]   /   python3 tools/floor4_paint.py <출력 폴더> merge   → floor4_1.fbx … + floor4_props.json
# 기본 굽기 값 = STAMP_SOFT(부드러운 탑 돌), 물건마다 LOOK4 로 덮어씀. LOOK4 의 no = 색 맞출 시안 번호, see = 비교판에만, drop = 빼고 내보낼 재질
import os
_p = os.path.join(os.path.dirname(os.path.abspath(__file__)), "floor3_paint.py"); _s = open(_p, encoding="utf-8").read()
for a, b in (("assets/floor3/", "assets/floor4/"), ("17.0e6", "14.4e6"), ('src = src[:src.index("# ── 이 아래는 다음 묶음 ──")]; ', ""), ("floor3", "floor4"), ("LOOK3", "LOOK4"), ('SKIP = {"LizardPost", "BentTree", "SpireBase", "SpireMid", "SpireTop"}', "SKIP = set()"),
             ('op = {a: b for a, b in L3[n].items() if a != "no"}', 'op = {**G["STAMP_SOFT"], **{a: b for a, b in L3[n].items() if a not in ("no", "see", "drop", "groove")}}'),
             ("os_ = pb.bake(p, sc.collection, op);", 'os_ = pb.bake(p, sc.collection, op); dr_ = L3[n].get("drop", ()); [bpy.data.objects.remove(o, do_unlink=True) for o in os_ if o.name.split("__")[1].split(".")[0] in dr_] if dr_ else None; os_ = [o for o in os_ if not dr_ or "__" in getattr(o, "name", "")] if not dr_ else [o for o in sc.objects if o.name.startswith(n + "__")];')):
    assert a in _s, a; _s = _s.replace(a, b)
exec(compile(_s, _p, "exec"))
