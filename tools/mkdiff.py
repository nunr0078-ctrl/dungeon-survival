# 스튜디오 동기화용: 옛 파일과 새 파일을 비교해 multi_edit에 넣을 edits(JSON)를 만든다.
# 쓰기: python3 tools/mkdiff.py <옛 파일> <새 파일>  → 출력 JSON을 multi_edit edits에 그대로
import difflib,json,sys
a=open(sys.argv[1]).read(); b=open(sys.argv[2]).read(); A=a.splitlines(True); B=b.splitlines(True); ed=[]
for t,i1,i2,j1,j2 in difflib.SequenceMatcher(None,A,B,autojunk=False).get_opcodes():
    if t=='equal': continue
    ctx=1
    while a.count(''.join(A[max(0,i1-ctx):i2+ctx]))!=1: ctx+=1
    ed.append({"old_string":''.join(A[max(0,i1-ctx):i2+ctx]),"new_string":''.join(B[max(0,j1-ctx):j2+ctx])})
t=a
for e in ed:
    assert t.count(e["old_string"])==1; t=t.replace(e["old_string"],e["new_string"])
assert t==b
print(json.dumps(ed,ensure_ascii=False))
