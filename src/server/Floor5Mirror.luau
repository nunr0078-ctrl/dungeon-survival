-- 5층 히든 필드 「불의 거울」 (원작 근거·설계 구분은 Config/Floor5.luau 머리말, 시안 assets/floor5 의 자리 14~21 과 번호 61~84). 12-26 새로 씀
--   원작: 밀라로든 등짝의 거울에 마력을 넣으면 가는 이면세계. 오픈 월드, 스타트 포인트는 드넓은 황야.
--     [이면세계]: 마석 드롭률 대폭·정수 드롭률 소폭 증가 / 나침반이 듣지 않는다 / 몬스터 리젠에 하루
--     검은 불꽃이 타는 숲 · 불에 그을린 벽돌집과 일기장 · 지하실의 불의 보주 · 숲 사이 거대한 비석 · 잿빛산맥 · 용암호수 · 망자의 제단(포탈)
--   설계: 자리 배치·크기, 일기장 글(우리 말), 불의 보주 업적 보상(화염 내성 +10), 리젠 15분, 몬스터 배치·수치, 제단의 문 = 5층으로 돌아가는 또 하나의 길
--   땅 = 지형(바닥 그림은 client/Floor5Fx 가 입힘). 남 황야 → 가운데 숲 → 북 잿빛산맥, 동쪽에 용암호수와 제단 섬
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Floor5 = require(ReplicatedStorage.Shared.Config.Floor5)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local MonsterService = require(script.Parent.MonsterService)
local SpawnPool = require(script.Parent.SpawnPool)
local AchievementService = require(script.Parent.AchievementService)
local DungeonRun = require(script.Parent.DungeonRunService)
local Gen = require(script.Parent.Floor5Generator)
local K = require(script.Parent.Floor4Kit)
local SteerNav = require(script.Parent.SteerNav)

local Mirror = {}
local F5 = nil :: any -- Floor5Service
local field = nil :: any -- 지금 만들어진 불의 거울
local generation = 0
local terrain = Workspace.Terrain
local P = K.Props
local V3, rgb = Vector3.new, Color3.fromRGB
local TAU = math.pi * 2

local M = Floor5.MIRROR
local DIARY = {
	"…불이 멎지 않는다. 나무도, 집도, 하늘도 탄다. 그런데 아무것도 재가 되지 않는다.",
	"거울 너머로 건너온 지 며칠째인지 모르겠다. 해가 지지 않으니 날을 셀 수가 없다.",
	"숲의 짐승들이 집 둘레를 돈다. 문을 걸어 잠그고, 보주는 지하에 숨겼다. 저것들이 노리는 건 그거다.",
	"혹시 누가 이걸 읽는다면 — 보주를 가져가라. 나는 이제 거울로 돌아갈 힘이 없다.",
}

local function notify(player: Player, text: string, kind: string?)
	Remotes.Notify:FireClient(player, text, kind)
end

---------------------------------------------------------------- 벽돌집(시안 73~78, 자리 17 · 18). 모형 좌표(블렌더 x, y, z)를 그대로 씀: 앞 = -y
local OPEN = { -- 벽에 뚫린 데(벽을 따라 a, b, 밑, 위) — tools/floor5_props.py OPEN 과 같은 값
	front = { { -7.6, -1.0, 0, 10.6 }, { 3.4, 7.6, 4.2, 9.0 }, { -2.4, 2.4, 16.2, 22.4 } },
	back = { { -5.0, -1.0, 4.4, 9.2 }, { 3.2, 7.2, 16.6, 21.4 } },
	left = { { -9.6, -5.4, 4.2, 9.2 }, { -1.8, 2.4, 16.4, 21.4 }, { 7.6, 11.6, 16.4, 21.4 } },
	right = { { -9.0, -4.8, 16.4, 21.4 }, { 4.6, 8.8, 4.2, 9.2 }, { 5.4, 9.8, 16.4, 21.4 } },
}
local HX, HY, HT, F1, F2 = 13, 17, 1.5, 13, 25
local function house(parent: Instance, base: CFrame)
	local f = Instance.new("Folder")
	f.Name = "BurntHouse"
	local function at(x: number, y: number, z: number): CFrame
		return base * CFrame.new(-x, z, y)
	end
	local function box(x0: number, x1: number, y0: number, y1: number, z0: number, z1: number)
		K.solid(f, V3(x1 - x0, z1 - z0, y1 - y0), at((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), true)
	end
	for _, n in { "BurntWalls", "BurntRoof", "BurntFloor" } do
		P.place(n, base, f, 1, nil, { solid = false })
	end
	-- 부딪히는 벽: 뚫린 데를 빼고 네모로
	for side, holes in OPEN do
		local W = if side == "front" or side == "back" then HX else HY
		local cuts = { -W, W }
		for _, o in holes do
			table.insert(cuts, o[1])
			table.insert(cuts, o[2])
		end
		table.sort(cuts)
		for i = 1, #cuts - 1 do
			local a, b = cuts[i], cuts[i + 1]
			if b - a > 0.05 then
				local spans, z = {}, -1
				local list = {}
				for _, o in holes do
					if o[1] <= a + 0.01 and b <= o[2] + 0.01 then
						table.insert(list, o)
					end
				end
				table.sort(list, function(p, q)
					return p[3] < q[3]
				end)
				for _, o in list do
					if o[3] > z + 0.1 then
						table.insert(spans, { z, o[3] })
					end
					z = o[4]
				end
				table.insert(spans, { z, F2 + 6 })
				for _, q in spans do
					if side == "front" then
						box(a, b, -HY, -HY + HT, q[1], q[2])
					elseif side == "back" then
						box(a, b, HY - HT, HY, q[1], q[2])
					elseif side == "left" then
						box(-HX, -HX + HT, a, b, q[1], q[2])
					else
						box(HX - HT, HX, a, b, q[1], q[2])
					end
				end
			end
		end
	end
	box(-HX, HX, -HY, HY, -1, 0.5)
	-- 2층 마루(가운데 불타 꺼진 데와 층계 구멍은 비움) · 층계
	box(-11.5, 2, -15.4, 9.6, F1 - 0.2, F1 + 0.5)
	box(6.8, 11.5, -15.4, 9.6, F1 - 0.2, F1 + 0.5)
	box(2, 6.8, -15.4, -6.6, F1 - 0.2, F1 + 0.5)
	box(2, 6.8, -2, 9.6, F1 - 0.2, F1 + 0.5)
	local a, b = at(-10.4, 12.5, 0.4).Position, at(6.6, 12.5, F1 + 0.5).Position
	K.solid(f, V3(5.6, 1, (b - a).Magnitude), CFrame.lookAt((a + b) / 2, b) * CFrame.new(0, -0.5, 0))
	box(6.6, 11.5, 9.6, 15.4, F1 - 0.2, F1 + 0.5)
	-- 살림
	P.place("BurntTable", at(4.6, -4, 0.5), f, 0.92)
	P.place("BurntBed", at(-7.6, 3.4, F1 + 0.5), f, 0.95)
	local desk = at(-5.6, -12.4, F1 + 0.5) * CFrame.Angles(0, math.pi, 0)
	P.place("DiaryDesk", desk, f, 0.95)
	local diary = K.solid(f, V3(1.6, 0.8, 1.6), desk * CFrame.new(0.4, 5, -0.6))
	local door = at(-10.2, 2.6, 0.5) * CFrame.Angles(0, -math.pi / 2, 0) -- 지하실로 내려가는 문: 왼쪽 벽
	P.place("BurntDoor", door, f, 0.72, nil, { solid = false })
	K.solid(f, V3(10, 12, 1), door * CFrame.new(0, 6, 0.4))
	local hatch = K.solid(f, V3(3, 3, 1), door * CFrame.new(0, 4, -1.4))
	for _, h in { diary, hatch } do
		h.CanCollide = false
	end
	-- 창으로 새어 나오는 불빛
	for _, w in { { 5.5, -13.4, 3.4, 1.5 }, { 0, -13.4, 16, 1.5 }, { 8.6, 6, 0.9, 1.3 }, { -9, -7.5, 4, 1.2 }, { 9.4, 7.4, 16.2, 1.2 }, { -3, 14, 4.2, 1.2 } } do
		P.fire(at(w[1], w[2], w[3]).Position, f, "camp", w[4], true) -- 창마다 안에서 불길이 너울거림(시안 17). 빛은 없이: 로블록스 빛은 벽을 뚫고 나와 집 겉이 시안보다 네 배 밝았음(12-26 밤)
	end
	Gen.glow(f, at(1, 1, 6).Position, rgb(255, 156, 98), 21, 0.8, true)
	Gen.glow(f, at(0, -1, F1 + 6).Position, rgb(255, 156, 98), 19, 0.7, true)

	---------------- 지하실(원작: 세 평짜리 방, 흰 천 위의 불의 보주). 땅속에 따로 둔 방 — 문으로 오감
	local cel = base * CFrame.new(0, -44, 0)
	local S, H = 24, 14
	K.block(f, "CellarFloor", V3(S + 4, 2, S + 4), cel * CFrame.new(0, -1, 0))
	K.block(f, "Cellar", V3(S + 4, 2, S + 4), cel * CFrame.new(0, H + 1, 0), { color = rgb(74, 66, 62) })
	for k = 0, 3 do
		K.block(f, "Cellar", V3(S + 4, H, 2), cel * CFrame.Angles(0, k * math.pi / 2, 0) * CFrame.new(0, H / 2, -S / 2 - 1))
	end
	for _, x in { -8, 0, 8 } do -- 그을린 들보
		Gen.part(f, { Name = "Beam", Size = V3(1.4, 1.4, S), CFrame = cel * CFrame.new(x, H - 0.7, 0), Material = Enum.Material.Wood, Color = rgb(46, 34, 28), CanCollide = false })
	end
	for _, x in { -6, 6 } do
		P.place("JarShelf", cel * CFrame.new(x, 0, -S / 2 + 1.5) * CFrame.Angles(0, math.pi, 0), f, 1)
	end
	P.place("JarShelf", cel * CFrame.new(-S / 2 + 1.5, 0, 3) * CFrame.Angles(0, -math.pi / 2, 0), f, 0.95)
	local ladder = cel * CFrame.new(S / 2 - 1.4, 0, 5) * CFrame.Angles(0, math.pi / 2, 0)
	P.place("CellarLadder", ladder, f, 1)
	Gen.part(f, { Name = "Hatch", Size = V3(5, 0.5, 6), CFrame = cel * CFrame.new(S / 2 - 3.4, H - 0.2, 5), Material = Enum.Material.WoodPlanks, Color = rgb(74, 52, 38) })
	local up = K.solid(f, V3(3, 6, 2), ladder * CFrame.new(0, 3.5, -1.6))
	up.CanCollide = false
	local plinth = cel * CFrame.new(0, 0, -3.6)
	P.place("SoulDais", plinth, f, V3(0.32, 0.5, 0.32))
	K.disc(f, (plinth * CFrame.new(0, 1.5, 0)).Position, 3.4, 1.5)
	local boxCF = plinth * CFrame.new(0, 1.5, 0) * CFrame.Angles(0, math.pi, 0)
	local parts = P.place("OrbBox", boxCF, f, 1.05)
	local orb = K.find(parts, ".Glow") or K.solid(f, V3(1.4, 1.4, 1.4), boxCF * CFrame.new(0, 2.6, 0))
	orb.Color = rgb(206, 48, 38)
	P.fire(orb.Position + V3(0, 0.3, 0), f, "camp", 0.42, true) -- 보주 위에 일렁이는 불
	Gen.glow(f, orb.Position + V3(0, 3.4, 0), rgb(255, 156, 122), 24, 0.85, true) -- 보주의 붉은 빛: 천이 하얗게 타지 않을 만큼만
	Gen.glow(f, (cel * CFrame.new(4, 9, 5)).Position, rgb(255, 204, 168), 24, 0.4)
	f.Parent = parent
	return {
		diary = diary, hatch = hatch, orb = orb, up = up,
		cellarIn = (cel * CFrame.new(S / 2 - 6, 3.4, 6)) * CFrame.Angles(0, 0.7, 0),
		houseIn = at(-4.6, 2.6, 4) * CFrame.Angles(0, -math.pi / 2, 0),
	}
end

---------------------------------------------------------------- 몬스터
local PACKS = { -- 12-10 사용자: 1/3 수준으로(무리 12 → 7, 크기 줄임)
	{ Gremlin = { 2, 3 } },
	{ ChaosBug = { 1, 2 }, Gremlin = { 0, 1 } },
	{ FlameWolf = { 2, 3 } },
	{ HeadHunter = { 1, 2 }, Gremlin = { 0, 1 } },
	{ DoomSprite = { 1, 2 } },
	{ Salamander = { 1, 1 }, ChaosBug = { 0, 1 } },
	{ Redwood = { 1, 1 } },
}

local function mark(recs)
	for _, rec in recs do
		rec.lootMult = { manastone = M.MANASTONE_MULT, essence = M.ESSENCE_MULT } -- [이면세계](원작)
	end
end

local function spawnPack(f, spot: Vector3, gen: number, pool, index: number)
	local rng = f.rng
	local comp = PACKS[rng:NextInteger(1, #PACKS)]
	local entries = {}
	for id, range in comp do
		for _ = 1, rng:NextInteger(range[1], range[2]) do
			local a = rng:NextNumber(0, math.pi * 2)
			table.insert(entries, { id = id, pos = f.groundAt(spot + Vector3.new(math.cos(a), 0, math.sin(a)) * rng:NextNumber(1, 7)) })
		end
	end
	local group = MonsterService.spawnMixed(entries, function()
		task.delay(Workspace:GetAttribute("MirrorRespawn") or M.RESPAWN, function()
			if generation == gen and field == f then
				local s2, i2 = pool:move(index) -- 12-23 비어 있는 다른 자리에서
				spawnPack(f, s2, gen, pool, i2)
			end
		end)
	end, { nav = f.nav })
	mark(group.members)
	table.insert(f.groups, group)
end

---------------------------------------------------------------- 만들기 · 들어가기 · 나가기
local function build(seed: number)
	generation += 1
	local gen = generation
	if field then
		for _, g in field.groups do
			for _, rec in g.members do
				if not rec.dead then
					MonsterService.remove(rec)
				end
			end
		end
		field.folder:Destroy()
	end
	local rng = Random.new(seed)
	local O, HALF = M.ORIGIN, M.HALF
	local size = HALF * 2
	local folder = Instance.new("Folder")
	folder.Name = "Floor5Mirror"
	local function sub(name: string): Folder
		local q = Instance.new("Folder")
		q.Name = name
		q.Parent = folder
		return q
	end
	local wild, trees, lake, ash = sub("Wild"), sub("Trees"), sub("Lake"), sub("Ash")
	local function V(x: number, z: number): Vector3
		return O + V3(x, 0, z)
	end
	local function zone(p: Vector3): string
		return Floor5.mirrorZone(p)
	end
	---------------- 땅: 황야 · 숲은 검붉게 갈라진 흙, 북쪽은 재
	local EARTH, ASH = Enum.Material.Asphalt, Enum.Material.Salt
	local L, lr = V(M.LAKE[1], M.LAKE[2]), M.LAKE[3]
	local function byLake(p: Vector3, more: number): boolean -- 호수를 두른 벼랑 안팎에는 허연 재가 비치지 않게
		return ((p - L) * V3(1, 0, 1)).Magnitude < lr + more
	end
	terrain:FillBlock(CFrame.new(O + V3(0, 60, 0)), V3(size + 160, 180, size + 160), Enum.Material.Air)
	for x = -HALF - 62, HALF + 42, 20 do -- 4의 배수에 맞춤(지형 칸 가운데서 만나면 이음매마다 골이 짐)
		for z = -HALF - 62, HALF + 42, 20 do
			local p = V(x + 10, z + 10)
			terrain:FillBlock(CFrame.new(p + V3(0, Gen.LEVEL - 10, 0)), V3(20, 20, 20), if zone(p) == "ASH" and not byLake(p, 30) then ASH else EARTH)
		end
		if x % 100 == 0 then
			task.wait()
		end
	end
	for _ = 1, 34 do -- 얕은 둔덕(큰 공의 윗부분만)
		local p = V(rng:NextNumber(-HALF + 30, HALF - 30), rng:NextNumber(M.ASH_Z + 40, HALF - 30))
		if (p - L).Magnitude > lr + 50 then
			local r = rng:NextNumber(50, 90)
			terrain:FillBall(p - V3(0, r + rng:NextNumber(-1.6, 0.4), 0), r, EARTH)
		end
	end
	-- 잿빛산맥(자리 14): 가운데로 구불구불 난 산길. 재가 눈처럼 쌓여 길 양옆은 둔덕이 이어지고 첨봉 발치는 수북함
	local function trail(z: number): number
		return O.X + 26 * math.sin(z * 0.02)
	end
	local function bank(p: Vector3, r: number, h: number) -- 큰 공의 윗부분만 땅 위로(높이 h)
		terrain:FillBall(V3(p.X, O.Y - r + h, p.Z), r, ASH)
	end
	for _ = 1, 46 do
		local p = V(rng:NextNumber(-HALF + 20, HALF - 20), rng:NextNumber(-HALF + 20, M.ASH_Z - 26))
		if math.abs(p.X - trail(p.Z - O.Z)) > 66 and not byLake(p, 66) then
			bank(p, rng:NextNumber(46, 84), rng:NextNumber(3, 10))
		end
	end
	for z = M.ASH_Z - 12, -HALF + 44, -15 do
		for _, sd in { -1, 1 } do
			local r, h = rng:NextNumber(34, 56), rng:NextNumber(1.8, 5.2)
			local foot = math.sqrt(2 * r * h - h * h)
			bank(V3(trail(z) + sd * (9.5 + foot + rng:NextNumber(-1.5, 5)), 0, O.Z + z + rng:NextNumber(-5, 5)), r, h)
		end
	end
	local spires = {} -- 길 양옆의 첨봉
	for i = 0, 13 do
		local z = M.ASH_Z - 32 - (i // 2) * 33 + rng:NextNumber(-7, 7)
		local k = rng:NextNumber(0.82, 1.18)
		local p = V3(trail(z) + (if i % 2 == 0 then 1 else -1) * rng:NextNumber(56, 84), O.Y, O.Z + z)
		table.insert(spires, { p, k })
		bank(p, 62 * k, 9.5 * k)
	end
	task.wait()
	-- 둔덕 공의 아래쪽(땅속)은 비움: 벽돌집 지하실이 그 안에 있음
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			terrain:FillBlock(CFrame.new(O + V3(sx * (size + 160) / 4, -114, sz * (size + 160) / 4)), V3((size + 160) / 2, 180, (size + 160) / 2), Enum.Material.Air)
			task.wait()
		end
	end
	---------------- 용암호수와 제단 섬(자리 20 · 21)
	terrain:FillCylinder(CFrame.new(L + V3(0, 8, 0)), 30, lr, Enum.Material.Air)
	terrain:FillCylinder(CFrame.new(L - V3(0, 8, 0)), 4, lr + 4, Enum.Material.CrackedLava)
	local lava = Gen.lava(lake, CFrame.new(L - V3(0, 2.4, 0)), V3(lr * 2 + 70, 2, lr * 2 + 6), V3(1.6, 0, 0), true)
	lava.Name = "LakeLava"
	F5.mirrorLava = lava
	F5.watchLava()
	local altar = V(M.ALTAR[1], M.ALTAR[2])
	local IR = 46
	terrain:FillCylinder(CFrame.new(altar - V3(0, 6, 0)), 4, IR, Enum.Material.CrackedLava)
	Gen.pad(altar, IR, 0.2, Enum.Material.CrackedLava)
	local shore = V(M.LAKE[1] - lr - 2, M.LAKE[2] + 34) -- 둑길이 시작되는 서쪽 물가
	local toAltar = ((altar - shore) * V3(1, 0, 1)).Unit
	local far = ((altar - shore) * V3(1, 0, 1)).Magnitude - IR + 6
	local n = math.max(1, math.round(far / 56))
	for i = 1, n do
		P.place("HexCauseway", P.face(shore + toAltar * (i - 0.5) * far / n + V3(0, 0.1, 0), toAltar), lake, V3(0.92, 1, far / n / 57), nil)
	end
	-- 호수를 빙 두른 돌기둥 벼랑(자리 20): 둑길 어귀만 트임. 제단 뒤가 가장 높음. 벼랑 앞 물가에는 낮은 기둥 무리
	local rim = {}
	for i = 0, 23 do
		local a = (i + 0.5) / 24 * TAU
		local d = V3(math.cos(a), 0, math.sin(a))
		local p = L + d * (lr + rng:NextNumber(13, 17))
		if (p - shore).Magnitude > 44 then
			local back = d:Dot((altar - L).Unit)
			P.place(if i % 2 == 0 then "HexCliffA" else "HexCliffB", P.face(p - V3(0, rng:NextNumber(0.5, 3), 0), -d), lake, V3(rng:NextNumber(1.02, 1.1), if back > 0.3 then rng:NextNumber(1.12, 1.4) else rng:NextNumber(0.72, 1.05), rng:NextNumber(0.95, 1.1)))
			table.insert(rim, { p, 14 })
			if i % 2 == 0 then
				Gen.glow(lake, L + d * (lr - 9) + V3(0, 6, 0), rgb(255, 122, 52), 40, 0.55, true) -- 용암 빛이 벼랑 밑동에 어림
			end
		end
	end
	for i = 0, 17 do
		local a = (i + rng:NextNumber(-0.3, 0.3)) / 18 * TAU
		local d = V3(math.cos(a), 0, math.sin(a))
		local p = L + d * (lr + rng:NextNumber(-3, 1))
		if (p - shore).Magnitude > 32 then
			P.place("HexCluster", P.face(p - V3(0, rng:NextNumber(3, 6), 0), -d), lake, V3(rng:NextNumber(0.7, 1), rng:NextNumber(0.4, 0.8), rng:NextNumber(0.7, 0.95)))
		end
	end
	for i = 0, 10 do -- 제단 섬 둘레
		local a = i / 11 * TAU + 0.2
		local d = V3(math.cos(a), 0, math.sin(a))
		if d:Dot(-toAltar) < 0.72 then
			P.place("HexCluster", P.face(altar + d * (IR + 2) - V3(0, 6, 0), -d), lake, V3(0.75, if d:Dot(toAltar) > 0.2 then rng:NextNumber(1.1, 1.5) else rng:NextNumber(0.35, 0.5), 0.75))
		end
	end
	for _ = 1, 13 do -- 떠 있는 용암 딱지
		local a, q = rng:NextNumber(0, TAU), rng:NextNumber(24, lr - 26)
		local p = L + V3(math.cos(a), 0, math.sin(a)) * q
		local along = (p - shore):Dot(toAltar)
		local off = ((p - shore) - toAltar * along).Magnitude
		if (p - altar).Magnitude > IR + 20 and (off > 34 or along < 0 or along > far) then
			P.place("LavaCrust", P.yaw(p - V3(0, 1.0, 0), rng:NextNumber(0, TAU)), lake, rng:NextNumber(0.8, 1.35), nil, { solid = false })
		end
	end
	P.place("DeadAltar", P.face(altar + toAltar * 4, -toAltar), lake, 1)
	P.place("AltarCandles", P.face(altar + toAltar * 4 + V3(0, 10, 0), -toAltar), lake, 1, nil, { solid = false }) -- 자리 21: 제단에 둘러선 초
	Gen.glow(lake, altar + toAltar * 4 + V3(0, 13.4, 0), rgb(255, 196, 140), 24, 0.45, true)
	local gateCF = P.face(altar + toAltar * 31, -toAltar)
	P.place("AltarGate", gateCF, lake, 1.15)
	Gen.mark(lake, "F5Sheen", gateCF * CFrame.new(0, 11.9, 0.2), V3(13.4, 24, 0.2), { Kind = "SOUL" })
	local gateway = K.solid(lake, V3(12, 12, 2), gateCF * CFrame.new(0, 6, 0)) -- 「돌아가기」가 뜨는 자리: 사람 키 높이라야 문 앞에 서면 바로 뜸
	gateway.CanCollide = false
	for _, s in { -1, 1 } do
		local p = altar - toAltar * 25 + V3(-toAltar.Z, 0, toAltar.X) * s * 19
		P.place("IronFireBowl", P.yaw(p, s), lake, 1.15)
		K.fire(p + V3(0, 6, 0), lake, "basket", 1.3, nil, 0.6)
		local q = altar + toAltar * 14 + V3(-toAltar.Z, 0, toAltar.X) * s * 25
		P.place("IronFireBowl", P.yaw(q, s), lake, 0.95)
		K.fire(q + V3(0, 5, 0), lake, "basket", 1, nil, 0.6)
	end
	for i = 0, 7 do
		local a = i / 8 * TAU
		Gen.glow(lake, L + V3(math.cos(a) * lr * 0.68, 11, math.sin(a) * lr * 0.68), rgb(255, 142, 78), 58, 0.62, true)
	end
	Gen.glow(lake, (gateCF * CFrame.new(0, 13, -7)).Position, rgb(168, 104, 255), 30, 0.8)
	Gen.mark(lake, "F5Heat", CFrame.new(L), V3(lr * 1.8, 1, lr * 1.8), { Kind = "EMBER" })
	for i = 0, 9 do -- 용암에서 피어올라 벼랑을 가리는 주홍 열기(자리 20)
		local a = (i + 0.5) / 10 * TAU
		Gen.mark(lake, "F5Haze", CFrame.new(L + V3(math.cos(a) * lr * 0.84, 9, math.sin(a) * lr * 0.84)), V3(40, 10, 40), { C = rgb(255, 126, 52), S = 82, A = 0.68 })
	end
	task.wait()

	local ray = RaycastParams.new()
	ray.FilterType = Enum.RaycastFilterType.Include
	ray.FilterDescendantsInstances = { terrain }
	local function groundAt(p: Vector3): Vector3
		local hit = Workspace:Raycast(V3(p.X, O.Y + 90, p.Z), V3(0, -130, 0), ray)
		return if hit then hit.Position else V3(p.X, O.Y, p.Z)
	end
	-- 가장자리: 안개 너머로 보이는 바위 능선 + 안 보이는 울타리
	P.ridge(folder, O, size, size, rng, function(p: Vector3)
		return if p.Z < O.Z + M.ASH_Z then ASH else EARTH
	end, 26, 58, true, function(p: Vector3) -- 황야 쪽은 낮게: 불타는 숲의 지평선(하늘 그림)이 보이게(시안 15). 숲 쪽은 중간
		local z = p.Z - O.Z
		return if z > 190 then 0.24 elseif z > M.ASH_Z then 0.24 + 0.4 * math.clamp((190 - z) / 160, 0, 1) else 1.1
	end)
	task.wait()

	---------------- 황야 · 검은 불꽃의 숲(자리 15 · 16 · 17 · 19)
	local posts = {} -- 몬스터가 비켜 갈 것
	local houseAt = groundAt(V(M.HOUSE[1], M.HOUSE[2]))
	local steleAt = groundAt(V(M.STELE[1], M.STELE[2]))
	local startAt = groundAt(V(M.START[1], M.START[2]))
	Gen.pad(houseAt, 30, houseAt.Y, EARTH) -- 집터를 고름
	local home = house(folder, P.face(houseAt - V3(0, 0.4, 0), V3(0, 0, 1)))
	table.insert(posts, { houseAt, 23 })
	local steleFace = CFrame.Angles(0, 0.22, 0):VectorToWorldSpace(V3(0, 0, 1))
	local steleSide = V3(steleFace.Z, 0, -steleFace.X)
	P.place("ColossalStele", P.face(steleAt - V3(0, 1, 0), steleFace), wild, 1)
	Gen.glow(wild, steleAt + steleFace * 30 + V3(0, 30, 0), rgb(255, 190, 160), 60, 1.1)
	for _, e in { { 16, -10 }, { 14, 12 }, { -16, -20 }, { -14, 18 } } do -- 비석 밑동을 감도는 연기(자리 19)
		Gen.mark(wild, "F5Haze", CFrame.new(steleAt + steleFace * e[1] + steleSide * e[2] + V3(0, 6, 0)), V3(20, 8, 20), { C = rgb(150, 66, 46), S = 46, A = 0.8 })
	end
	table.insert(posts, { steleAt, 18 })
	table.move(rim, 1, #rim, #posts + 1, posts)
	local spots: { Vector3 } = {}
	local function scatter(count: number, gap: number, area: (Vector3) -> boolean, x0: number, x1: number, z0: number, z1: number, fn: (Vector3, number) -> ())
		local made, tries = 0, 0
		while made < count and tries < count * 40 do
			tries += 1
			local p = V(rng:NextNumber(x0, x1), rng:NextNumber(z0, z1))
			local ok = area(p)
			for _, q in spots do
				if ok and ((q - p) * V3(1, 0, 1)).Magnitude < gap then
					ok = false
				end
			end
			if ok then
				made += 1
				table.insert(spots, p)
				fn(p, made)
			end
		end
	end
	local function steleView(p: Vector3): boolean -- 비석 앞은 트여 있어 멀리서도 글이 보임
		local v = (p - steleAt) * V3(1, 0, 1)
		local t = v:Dot(steleFace)
		return t > 0 and t < 150 and math.abs(v:Dot(steleSide)) < 26 + t * 0.14
	end
	local function clear(p: Vector3, z: string): boolean
		return zone(p) == z and (p - houseAt).Magnitude > 40 and (p - steleAt).Magnitude > 38 and (p - startAt).Magnitude > 60 and (p - L).Magnitude > lr + 42 and not steleView(p)
	end
	local function blackTree(p: Vector3, i: number)
		local b = i % 3 == 0
		local s = rng:NextNumber(0.92, 1.35)
		local cf = P.yaw(groundAt(p) - V3(0, 0.7, 0), rng:NextNumber(0, TAU))
		P.place(if b then "BlackFireTreeB" else "BlackFireTree", cf, trees, s)
		P.trunk(groundAt(p) + (if b then Vector3.zero else Vector3.zero), (if b then 3 else 4) * s, 14, trees)
		table.insert(posts, { p, 4.5 * s })
		-- 검은 불꽃(원작: 1년 내내 타는 검은 불꽃): 갈라진 가지 사이에서 솟음
		for k, q in if b then { { -8, 13, 0, 2.1 }, { -1, 17, 2, 1.5 }, { 4, 12, -2, 1.3 }, { 0, 4, 2.6, 1.1 } } else { { 0, 13, 0, 2.5 }, { 9, 15, 3, 1.7 }, { -9, 14, -3, 1.8 }, { 2, 20, -4, 1.6 }, { 0, 3.5, 3.4, 1.2 } } do
			P.fire((cf * CFrame.new(q[1] * s, q[2] * s, q[3] * s)).Position, trees, "black", q[4] * s, k > 1)
		end
	end
	for i, e in { { 30, -44 }, { 34, 46 }, { 74, -48 }, { 80, 50 }, { -30, -40 }, { -34, 42 } } do -- 비석을 양옆에서 지키는 불타는 나무(자리 19)
		local p = steleAt + steleFace * e[1] + steleSide * e[2]
		if (p - L).Magnitude > lr + 42 and (p - houseAt).Magnitude > 40 then
			table.insert(spots, p)
			blackTree(p, i)
		end
	end
	scatter(40, 33, function(p)
		return clear(p, "FOREST")
	end, -HALF + 20, HALF - 20, M.ASH_Z, 226, blackTree)
	scatter(16, 18, function(p)
		return clear(p, "FOREST")
	end, -HALF + 20, HALF - 20, M.ASH_Z, 226, function(p)
		local s = rng:NextNumber(0.7, 1.05)
		P.place("BurnStump", P.yaw(groundAt(p) - V3(0, 0.3, 0), rng:NextNumber(0, TAU)), trees, s)
		P.fire(groundAt(p) + V3(0, 3.4 * s, 0), trees, "black", 1.05 * s)
		table.insert(posts, { p, 6 * s })
	end)
	scatter(18, 46, function(p)
		return clear(p, "WASTE")
	end, -HALF + 24, HALF - 24, 190, HALF - 24, function(p)
		local s = rng:NextNumber(0.7, 1.4)
		P.place("WasteRock", P.yaw(groundAt(p) - V3(0, 0.8, 0), rng:NextNumber(0, TAU)), wild, s)
		table.insert(posts, { p, 9 * s })
	end)
	task.wait()

	---------------- 잿빛산맥(자리 14): 바늘 같은 봉우리 사이로 난 길
	local function needle(p: Vector3, k: number, tall: number)
		P.place(if rng:NextNumber() < 0.6 then "AshNeedleA" else "AshNeedleB", P.yaw(V3(p.X, O.Y - 2, p.Z), rng:NextNumber(0, TAU)), ash, V3(k, k * tall, k))
		table.insert(posts, { p, 24 * k })
	end
	for _, e in spires do
		needle(e[1], e[2], rng:NextNumber(1.1, 1.5))
		table.insert(spots, e[1])
	end
	scatter(14, 70, function(p)
		return zone(p) == "ASH" and math.abs(p.X - trail(p.Z - O.Z)) > 120 and (p - L).Magnitude > lr + 56
	end, -HALF + 26, HALF - 26, -HALF + 26, M.ASH_Z - 26, function(p)
		local k = rng:NextNumber(0.75, 1.4)
		bank(p, 62 * k, 8 * k)
		needle(p, k, rng:NextNumber(0.9, 1.35))
	end)
	for i = 0, math.floor((HALF - 40 + M.ASH_Z) / 29.4) do -- 재에 반쯤 묻힌 돌길
		local z = M.ASH_Z + 4 - i * 29.4
		local dir = V3(0.52 * math.cos(z * 0.02), 0, 1).Unit
		P.place(if i % 2 == 0 then "AshPathA" else "AshPathB", P.face(V3(trail(z), O.Y - 0.42, O.Z + z), if rng:NextNumber() < 0.5 then dir else -dir), ash, 1, nil, { solid = false })
	end
	for _, z in { M.ASH_Z - 22, M.ASH_Z - 168 } do -- 켜켜이 쌓인 바위 문
		local p = groundAt(V3(trail(z), 0, O.Z + z))
		local cf = P.face(p - V3(0, 0.8, 0), V3(26 * 0.02 * math.cos(z * 0.02), 0, 1))
		P.place("AshArch", cf, ash, 1.12, nil, { solid = false })
		for _, sd in { -1, 1 } do
			K.solid(ash, V3(14, 28, 10), cf * CFrame.new(sd * 16.4, 13, 0))
			table.insert(posts, { (cf * CFrame.new(sd * 16.4, 0, 0)).Position, 8 })
		end
	end
	scatter(20, 30, function(p)
		return zone(p) == "ASH" and math.abs(p.X - trail(p.Z - O.Z)) > 20 and (p - L).Magnitude > lr + 34
	end, -230, 260, -HALF + 30, M.ASH_Z - 16, function(p, i)
		local g = groundAt(p)
		if i % 5 == 0 then
			P.place("AshCart", P.yaw(g - V3(0, 0.4, 0), rng:NextNumber(0, TAU)), ash, rng:NextNumber(0.95, 1.1))
			table.insert(posts, { p, 8 })
		elseif i % 5 == 2 then
			P.place("AshDrift", P.yaw(g - V3(0, 2, 0), rng:NextNumber(0, TAU)), ash, rng:NextNumber(0.7, 1.05), nil, { solid = false })
		else
			local s = rng:NextNumber(0.85, 1.2)
			P.place("AshTree", P.yaw(g - V3(0, 0.6, 0), rng:NextNumber(0, TAU)), ash, s)
			P.trunk(g, 2 * s, 12, ash)
			table.insert(posts, { p, 3 * s })
		end
	end)
	for i = 1, 7 do -- 재로 굳은 탐험가들: 산길을 오르다 멈춘 채
		local z = M.ASH_Z - 40 - i * 26 + rng:NextNumber(-6, 6)
		local p = groundAt(V3(trail(z) + rng:NextNumber(-15, 15), 0, O.Z + z))
		P.place("AshExplorer", P.face(p - V3(0, 0.2, 0), V3(rng:NextNumber(-0.7, 0.7), 0, if rng:NextNumber() < 0.75 then -1 else 1)), ash, rng:NextNumber(1, 1.12))
	end
	for i = 0, 5 do
		local z = M.ASH_Z - 30 - i * 42
		Gen.glow(ash, V3(trail(z), O.Y + 24, O.Z + z), rgb(206, 216, 228), 60, 0.4)
	end
	task.wait()

	---------------- 스타트 포인트(황야) + 돌아가는 거울(자리 15)
	local mirrorCF = P.face(startAt + V3(0, 0, 11), V3(0, 0, -1))
	P.place("StandMirror", mirrorCF, wild, 1.12)
	Gen.mark(wild, "F5Sheen", mirrorCF * CFrame.new(0, 7.2, -0.6), V3(6, 10, 0.2), { Kind = "WARM" })
	Gen.glow(wild, (mirrorCF * CFrame.new(0, 7, -5)).Position, rgb(255, 166, 108), 30, 0.62)
	local back = K.solid(wild, V3(8, 12, 2), mirrorCF * CFrame.new(0, 6, 0))
	back.CanCollide = false
	folder.Parent = Workspace

	local f = {
		folder = folder, rng = rng, groundAt = groundAt, groups = {}, house = home, nav = SteerNav.new(posts),
		start = CFrame.lookAt(startAt + V3(0, 3.5, 0), startAt + V3(0, 3.5, -30)), -- 숲 쪽(북)을 본다
		orbTaken = {} :: { [number]: boolean },
	}
	local function spot(at: Vector3, look: Vector3): CFrame
		local g = groundAt(at) + V3(0, 3.5, 0)
		return CFrame.lookAt(g, V3(look.X, g.Y, look.Z))
	end
	f.places = { -- 개발자 명령 /f5 가 가는 자리
		WASTE = f.start, FOREST = spot(V(0, 170), V(0, 0)), HOUSE = spot(houseAt + V3(-4, 0, 34), houseAt), CELLAR = home.cellarIn,
		STELE = spot(steleAt + V3(6, 0, 62), steleAt), ASH = spot(V3(trail(M.ASH_Z - 6), 0, O.Z + M.ASH_Z - 6), V3(trail(M.ASH_Z - 90), 0, O.Z + M.ASH_Z - 90)),
		LAVA = spot(shore - toAltar * 14, altar), ALTAR = spot(altar - toAltar * 38, altar),
	}
	field = f
	local house = home

	-- 읽기·문·보주·돌아가기
	local pr = F5.prompt(house.diary, "읽기", "그을린 일기장", 0)
	pr.Triggered:Connect(function(player)
		local text = table.concat(DIARY, "\n\n")
		Remotes.RunEvent:FireClient(player, { t = "read", name = "그을린 일기장", title = "불의 거울", text = text })
	end)
	local down = F5.prompt(house.hatch, "내려가기", "지하실", 0.4)
	down.Triggered:Connect(function(player)
		F5.teleport(player, house.cellarIn)
	end)
	local up = F5.prompt(house.up, "올라가기", "벽돌집", 0.3)
	up.Triggered:Connect(function(player)
		F5.teleport(player, house.houseIn)
	end)
	local orbPr = F5.prompt(house.orb, "손에 쥐기", "불의 보주", 1)
	orbPr.Triggered:Connect(function(player)
		if f.orbTaken[player.UserId] then
			return
		end
		f.orbTaken[player.UserId] = true -- 이번 거울에서 한 사람 한 번
		Remotes.CombatEvent:FireClient(player, { t = "burst", pos = house.orb.Position, r = 4, color = Color3.fromRGB(255, 130, 50), dur = 0.6 })
		AchievementService.unlock(player, "fireOrb")
	end)
	for _, q in { back, gateway } do -- 서 있는 거울 · 망자의 제단의 문
		local backPr = F5.prompt(q, "돌아가기", "5층 · 대마경", 0.5)
		backPr.Triggered:Connect(function(player)
			Mirror.leave(player)
		end)
	end
	DungeonRun.addWaitPrompt(back)

	-- 몬스터: 숲 곳곳과 산길(남쪽 황야 · 용암호수는 비워 둔다)
	local dens = {}
	for i = 1, 9 do
		for _ = 1, 30 do
			local p = if i <= 7 then V(rng:NextNumber(-HALF + 60, HALF - 60), rng:NextNumber(M.ASH_Z + 20, 190)) else groundAt(V3(trail(M.ASH_Z - 60 - (i - 8) * 110), 0, O.Z + M.ASH_Z - 60 - (i - 8) * 110))
			local ok = i > 7 or clear(p, "FOREST")
			for _, q in posts do
				ok = ok and ((q[1] - p) * V3(1, 0, 1)).Magnitude > q[2] + 9
			end
			for _, q in dens do
				ok = ok and (q - p).Magnitude > 70
			end
			if ok then
				table.insert(dens, groundAt(p))
				break
			end
		end
	end
	local pool = SpawnPool.new(dens)
	pool:fill(function(sp, i)
		spawnPack(f, sp, gen, pool, i)
	end)
	-- 베르타스(원작 희귀종: 클랜도 1년에 한 번 볼까 말까): 거대한 비석 곁에 드물게
	if rng:NextNumber() < (Workspace:GetAttribute("BertasChance") or M.BERTAS_CHANCE) then
		local rec = MonsterService.spawn("Bertas", groundAt(steleAt + Vector3.new(0, 0, 34)), false)
		if rec then
			rec.nav = f.nav
			mark({ rec })
			table.insert(f.groups, { members = { rec } })
		end
	end
	local parts = 0
	for _, d in folder:GetDescendants() do
		if d:IsA("BasePart") then
			parts += 1
		end
	end
	print(string.format("[Floor5Mirror] 생성 seed=%d, 부품 %d, 나무 · 바위 %d, 몬스터 자리 %d", seed, parts, #posts, #dens))
	return f
end

-- 거울에 마력을 넣은 사람들(곁에 있던 사람 포함)을 불의 거울로
function Mirror.enter(players: { Player })
	if not field then
		build(os.time() + math.random(1, 100000))
	end
	for i, p in players do
		local off = (i - (#players + 1) / 2) * 3.5
		F5.teleport(p, field.start * CFrame.new(off, 0, 0))
	end
end

function Mirror.leave(player: Player)
	local land = F5.land
	if land then
		F5.teleport(player, land.start)
	end
end

function Mirror.place(key: string): CFrame?
	return field and field.places[key]
end

function Mirror.regen(seed: number?)
	return build(seed or (os.time() + math.random(1, 100000)))
end

function Mirror.init(Floor5Service)
	F5 = Floor5Service
	Floor5Service.mirror = Mirror
	-- 원작: 몬스터 리젠에 하루 → 15분(설계). 미리 만들어 둔다(처음 들어올 때 멈칫하지 않게)
	task.defer(function()
		build(os.time() + math.random(1, 100000))
	end)
	-- 사람이 아무도 없을 때 가끔 새로 만든다(나무·보주·베르타스 다시 굴림)
	task.spawn(function()
		while true do
			task.wait(M.RESPAWN)
			local anyone = false
			for _, p in Players:GetPlayers() do
				local r = p.Character and p.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
				if r and Floor5.inMirror(r.Position) then
					anyone = true
				end
			end
			if not anyone then
				pcall(build, os.time() + math.random(1, 100000))
			end
		end
	end)
	local _ = notify
end

return Mirror
