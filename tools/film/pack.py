# 촬영 도우미(.luau)들을 rbxm 하나로 묶음 → 동기화 에셋(124865389449097)에 올리고, 플레이 중에 그 판 번호로 바로 불러 씀(플레이를 안 멈춰도 됨)
#   python3 tools/film/pack.py 나올.rbxm 파일.luau …      부르기: tools/film/shoot.luau 머리말
import sys, os, struct
out = sys.argv[1]; files = sys.argv[2:]
names = [os.path.splitext(os.path.basename(f))[0].encode() for f in files]; srcs = [b"return function()\n" + open(f, "rb").read().replace(b"\nreturn ", b"\n return ") + b"\nend" for f in files]
s = lambda b: struct.pack("<I", len(b)) + b
def inter(v): bs = [struct.pack(">I", ((x << 1) ^ (x >> 31)) & 0xFFFFFFFF) for x in v]; return b"".join(bytes(b[i] for b in bs) for i in range(4))
refs = lambda v: inter([v[0]] + [v[i] - v[i - 1] for i in range(1, len(v))])
chunk = lambda n, d: n + struct.pack("<III", 0, len(d), 0) + d
N = len(names); b = chunk(b"INST", struct.pack("<I", 0) + s(b"Folder") + b"\x00" + struct.pack("<I", 1) + refs([0])) + chunk(b"INST", struct.pack("<I", 1) + s(b"ModuleScript") + b"\x00" + struct.pack("<I", N) + refs(list(range(1, N + 1))))
b += chunk(b"PROP", struct.pack("<I", 0) + s(b"Name") + b"\x01" + s(b"FilmTools")) + chunk(b"PROP", struct.pack("<I", 1) + s(b"Name") + b"\x01" + b"".join(map(s, names))) + chunk(b"PROP", struct.pack("<I", 1) + s(b"Source") + b"\x01" + b"".join(map(s, srcs)))
b += chunk(b"PRNT", b"\x00" + struct.pack("<I", N + 1) + refs(list(range(0, N + 1))) + refs([-1] + [0] * N)) + b"END\x00" + struct.pack("<III", 0, 9, 0) + b"</roblox>"
open(out, "wb").write(b"<roblox!\x89\xff\x0d\x0a\x1a\x0a" + struct.pack("<H", 0) + struct.pack("<ii", 2, N + 1) + b"\x00" * 8 + b); print(N, [n.decode() for n in names], os.path.getsize(out))
