# 5층 소품을 본 화질로 구워 로블록스에 올릴 FBX 로 내보냄(그림 붙음). floor3_paint.py 와 같은 순서, 표만 다름
#   python3 tools/floor5_paint.py <출력 폴더> [이름,이름… | all] [i/n]   /   python3 tools/floor5_paint.py <출력 폴더> merge [이름,…] [파일 이름]   → floor5_1.fbx … + floor5_props.json
# F5_PLUS=<파일.py> 이면 그 파일을 5층 도구에 얹어 부름 — 앞 층 모양을 5층 붓으로 다시 칠할 때(tools/repaint_old.py)
# 기본 굽기 값 = STAMP_SOFT, 물건마다 LOOK5 로 덮어씀. LOOK5 의 no = 색 맞출 시안 번호, see = 비교판에만, drop = 빼고 내보낼 재질, src = 다른 모형 함수(같은 모양 다른 색)
import os
_p = os.path.join(os.path.dirname(os.path.abspath(__file__)), "floor3_paint.py"); _s = open(_p, encoding="utf-8").read()
for a, b in (("sys.argv = av; return G", "sys.argv = av; plus = os.environ.get('F5_PLUS'); exec(compile(open(plus, encoding='utf-8').read(), plus, 'exec'), G) if plus else None; return G"), ("assets/floor3/", "assets/floor5/"), ("17.0e6", "14.4e6"), ('src = src[:src.index("# ── 이 아래는 다음 묶음 ──")]; ', ""), ("floor3", "floor5"), ("LOOK3", "LOOK5"), ('SKIP = {"LizardPost", "BentTree", "SpireBase", "SpireMid", "SpireTop"}', "SKIP = set()"),
             ('p = G["PROPS"][n]()', 'p = G["PROPS"][L3[n].get("src", n)](); p.name = n'),
             ('op = {a: b for a, b in L3[n].items() if a != "no"}', 'op = {**G["STAMP_SOFT"], **{a: b for a, b in L3[n].items() if a not in ("no", "see", "drop", "src")}}'),
             ("os_ = pb.bake(p, sc.collection, op);", 'os_ = pb.bake(p, sc.collection, op); dr_ = L3[n].get("drop", ()); [bpy.data.objects.remove(o, do_unlink=True) for o in os_ if o.name.split("__")[1].split(".")[0] in dr_] if dr_ else None; os_ = [o for o in os_ if not dr_ or "__" in getattr(o, "name", "")] if not dr_ else [o for o in sc.objects if o.name.startswith(n + "__")];')):
    assert a in _s, a; _s = _s.replace(a, b)
exec(compile(_s, _p, "exec"))
