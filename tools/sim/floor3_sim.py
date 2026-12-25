"""3층 생성기를 스튜디오 없이 여러 판 돌려 보는 시험(12-25). 판마다 땅과 소품 자리가 달라지므로 한 판만 보고는 모르는 것을 잡는다
  python3 tools/sim/floor3_sim.py [첫 씨앗] [판 수]
  알려 주는 것: 구역마다 소품 수(가장 적은 판~가장 많은 판), 0개가 되는 판이 있는 소품, 길을 막는 단단한 소품, 벼랑에 걸쳐 뜬 소품
  필요한 것: 스튜디오 없는 루아우(luau) 실행기 — 환경 변수 LUAU 로 경로(기본 /tmp/lt/luau/luau, github.com/luau-lang/luau 릴리스)
  로블록스 흉내는 tools/sim/roblox_mock.luau: 소품은 놓지 않고 이름·자리만 적고, 레이캐스트는 땅 높이로 답한다
"""
import collections, os, re, subprocess, sys, tempfile
import numpy as np

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..')
SRC = os.path.join(ROOT, 'src')
LUAU = os.environ.get('LUAU', '/tmp/lt/luau/luau')


def mod(path):
    s = open(os.path.join(SRC, path), encoding='utf-8').read()
    return '(function()\n' + re.sub(r'^--!native\n--!optimize 2\n', '', s) + '\nend)()'


def program(seeds):
    mock = open(os.path.join(ROOT, 'tools/sim/roblox_mock.luau'), encoding='utf-8').read()
    return '--!optimize 2\n' + mock + '''
local function require(t) return MODS[t] end
MODS.Floor3 = ''' + mod('shared/Config/Floor3.luau') + '''
MODS.Floor3Land = ''' + mod('server/Floor3Land.luau') + '''
do local b = MODS.Floor3Land.build MODS.Floor3Land.build = function(O, rng) local l = b(O, rng) LAND = l return l end end
MODS.Floor3Scene = ''' + mod('server/Floor3Scene.luau') + '''
local Gen = ''' + mod('server/Floor3Generator.luau') + '''
OX, OY, OZ = MODS.Floor3.ORIGIN.X, MODS.Floor3.ORIGIN.Y, MODS.Floor3.ORIGIN.Z
local rp = print print = function() end
for _, seed in {''' + ','.join(map(str, seeds)) + '''} do
	table.clear(LOG)
	local g = Gen.generate(seed)
	rp("SEED", seed)
	for f, l in g.spots do rp("SPOT", f, #l) end
	for _, e in LOG do
		rp("P", e[1], string.format("%.1f\\t%.1f\\t%.1f\\t%.2f", e[2], e[3], e[4], e[5]), e[6], string.format("%.1f\\t%.1f\\t%.1f\\t%.1f\\t%.1f\\t%d", e[7], e[8], e[9], e[10], e[11], e[12]))
	end
end
'''


def run(first, count):
    jobs = []
    half = (count + 1) // 2
    for part in (range(first, first + half), range(first + half, first + count)):
        if len(part):
            f = tempfile.NamedTemporaryFile('w', suffix='.luau', delete=False, encoding='utf-8')
            f.write(program(part)); f.close()
            jobs.append((f.name, subprocess.Popen([LUAU, '--codegen', f.name], stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)))
    out = ''
    for name, p in jobs:
        o, e = p.communicate(); os.unlink(name)
        if e:
            sys.exit(e[:3000])
        out += o
    return out


def solids():
    src = open(os.path.join(SRC, 'server/Floor2Props.luau'), encoding='utf-8').read()
    part = src[src.index('local SOLID'):src.index('local HARD_PART')]
    return set(re.findall(r'"([A-Za-z]+)"', part)) | set(re.findall(r'(\w+) = true', part))


def main():
    first = int(sys.argv[1]) if len(sys.argv) > 1 else 1
    count = int(sys.argv[2]) if len(sys.argv) > 2 else 40
    solid = solids()
    seeds, on, high, tot = {}, collections.defaultdict(list), collections.defaultdict(list), collections.Counter()
    for line in run(first, count).split('\n'):
        p = line.split('\t')
        if p[0] == 'SEED':
            seed = int(p[1]); seeds[seed] = collections.Counter()
        elif p[0] == 'SPOT':
            seeds.setdefault(seed, collections.Counter())[('무리', p[1])] += int(p[2])
        elif p[0] == 'P':
            name, where = p[1], p[6]
            seeds[seed][(where, name)] += 1
            if name in solid and p[12] == '1':
                x, y, z = map(float, p[2:5]); r, road, edge, lo, hi = map(float, p[7:12])
                tot[(where, name)] += 1
                if road < r * 0.45:
                    on[(where, name)].append((seed, x, z, road))
                if r > 1 and y - lo > 1.6:
                    high[(where, name)].append((seed, x, z, round(y - lo, 1)))
    keys = sorted({k for c in seeds.values() for k in c})
    last = None
    print(f'{len(seeds)}판')
    for k in keys:
        a = np.array([c[k] for c in seeds.values()])
        if k[0] != last:
            print(f'\n[{k[0]}]', end=' '); last = k[0]
        print(f"{k[1]} {a.min()}~{a.max()}{' !!' if a.min() == 0 else ''}", end=' · ')
    print('\n\n== 길에 걸친 단단한 소품(길가 징검돌 FlatRock · 길을 지나는 아치 ThornArch 는 일부러)')
    for k, v in sorted(on.items(), key=lambda t: -len(t[1])):
        print(' ', k, f'{len(v)}/{tot[k]}', v[:3])
    print('== 가장 낮은 둘레 땅보다 1.6 넘게 뜬 것')
    for k, v in sorted(high.items(), key=lambda t: -len(t[1])):
        print(' ', k, f'{len(v)}/{tot[k]}', sorted(v, key=lambda e: -e[3])[:3])


main()
