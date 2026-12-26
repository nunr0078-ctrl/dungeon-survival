# 바뀐 소스 파일들을 rbxm(이진 모델) 하나로 묶는다 → Open Cloud 로 올려 스튜디오에 넣은 뒤 Source 를 제자리에 옮김
#   usage: mkrbxm.py out.rbxm file1.luau file2.luau ...   (repo 기준 경로)
#   구조: Folder "DS_Sync" 아래 ModuleScript 들. 이름 = "<옮길 경로>|<클래스>", Source = 파일 내용
import sys, os, struct
roots={"src/shared":"ReplicatedStorage.Shared","src/server":"ServerScriptService.Server","src/client":"StarterPlayer.StarterPlayerScripts.Client","src/first":"ReplicatedFirst"}
os.chdir("/home/claude/dungeon-survival")
out=sys.argv[1]
names=[];srcs=[]
for p in sys.argv[2:]:
    if p.startswith("tools/"): names.append(os.path.basename(p)[:-5].encode()); srcs.append(open(p,"rb").read())  # 스튜디오에서 한 번 돌릴 도구(소품 상자 만들기 따위): ds_kit 자산 → require
    for r,base in roots.items():
        if p.startswith(r+"/"):
            rel=p[len(r)+1:-5]; cls="ModuleScript"
            if rel.endswith(".server"): rel=rel[:-7]; cls="Script"
            elif rel.endswith(".client"): rel=rel[:-7]; cls="LocalScript"
            names.append((base+"."+rel.replace("/",".")+"|"+cls).encode())
            srcs.append(open(p,"rb").read())
def s(b): return struct.pack("<I",len(b))+b
def inter(vals):
    z=[((v<<1)^(v>>31))&0xFFFFFFFF for v in vals]
    bs=[struct.pack(">I",v) for v in z]
    return b"".join(bytes(b[i] for b in bs) for i in range(4))
def refs(vals):
    d=[vals[0]]+[vals[i]-vals[i-1] for i in range(1,len(vals))]
    return inter(d)
def chunk(name,data):
    return name+struct.pack("<III",0,len(data),0)+data
N=len(names)
body=b""
body+=chunk(b"INST",struct.pack("<I",0)+s(b"Folder")+b"\x00"+struct.pack("<I",1)+refs([0]))
body+=chunk(b"INST",struct.pack("<I",1)+s(b"ModuleScript")+b"\x00"+struct.pack("<I",N)+refs(list(range(1,N+1))))
body+=chunk(b"PROP",struct.pack("<I",0)+s(b"Name")+b"\x01"+s(b"DS_Sync"))
body+=chunk(b"PROP",struct.pack("<I",1)+s(b"Name")+b"\x01"+b"".join(s(n) for n in names))
body+=chunk(b"PROP",struct.pack("<I",1)+s(b"Source")+b"\x01"+b"".join(s(x) for x in srcs))
body+=chunk(b"PRNT",b"\x00"+struct.pack("<I",N+1)+refs(list(range(0,N+1)))+refs([-1]+[0]*N))
body+=b"END\x00"+struct.pack("<III",0,9,0)+b"</roblox>"
head=b"<roblox!\x89\xff\x0d\x0a\x1a\x0a"+struct.pack("<H",0)+struct.pack("<ii",2,N+1)+b"\x00"*8
open(out,"wb").write(head+body)
print(N,"scripts",len(head+body),"bytes")
