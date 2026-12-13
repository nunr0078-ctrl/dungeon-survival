import sys, os
def fnv(b):
    h=0x811c9dc5
    for x in b:
        h^=x; h=(h*0x01000193)&0xFFFFFFFF
    return h
roots={"src/shared":"game.ReplicatedStorage.Shared","src/server":"game.ServerScriptService.Server","src/client":"game.StarterPlayer.StarterPlayerScripts.Client","src/first":"game.ReplicatedFirst"}
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
rows=[]
for p in sys.argv[1:]:
    for r,base in roots.items():
        if p.startswith(r+"/"):
            rel=p[len(r)+1:-5]; parts=rel.split("/")
            for suf in (".server",".client"):
                if parts[-1].endswith(suf): parts[-1]=parts[-1][:-len(suf)]
            b=open(p,'rb').read()
            rows.append('{%s,{%s},%d,%d}'%(base,",".join('"%s"'%x for x in parts),len(b),fnv(b)))
print("local E={"+",".join(rows)+"}")
print('local function f(s) local h=0x811c9dc5 for i=1,#s do h=bit32.bxor(h,string.byte(s,i)) h=bit32.band((bit32.lshift(h,24)+h*403)%4294967296,0xFFFFFFFF) end return h end local o={} for _,e in E do local i=e[1] for _,n in e[2] do i=i and i:FindFirstChild(n) end local s=i and i.Source or "" table.insert(o,e[2][#e[2]].." "..((#s==e[3] and f(s)==e[4]) and "OK" or ("DIFF "..#s.." vs "..e[3]))) end return table.concat(o,"\\n")')
