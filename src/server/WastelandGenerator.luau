-- 2층 망자의 땅 생성기 (원작 근거는 Config/Floor2.luau 머리말, 시안 assets/floor2/2층_시안_3_망자의땅.jpg)
-- 트인 황무지: 남쪽은 질척한 검은 흙, 북쪽으로 갈수록 단단한 돌바닥. 잔해를 흩뿌리지 않고 장면으로 모은다(12-25 사용자 확정):
--   남서 무너진 마을(우물 둘레 집 여덟) · 남동 묘지(쇠 울타리 안 묘비 줄, 돌무덤 집) · 가운데부터 북쪽으로 늘어선 기둥 길 · 목 없는 기마상 광장
-- 남쪽 끝으로 들어와 북쪽으로만 가면 3층 포탈 비석(원작: 2층에서 3층 가기 가장 쉬운 길).
-- 돌려주는 land: start, arrival, steles, spots({pos, zone}), banshees({pos}), rats({pos}), groundAt, rng, folder
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Floor2 = require(ReplicatedStorage.Shared.Config.Floor2)
local Props = require(script.Parent.Floor2Props)

local WastelandGenerator = {}
local terrain = Workspace.Terrain
local V3 = Vector3.new

local MUD = Enum.Material.Mud -- 질척한 검은 흙(3층 마녀의 숲 바닥도 이 재질)
local STONE = Enum.Material.Cobblestone -- 단단한 돌바닥: 오래된 돌길 결(이 구역 전용 색). Pavement 는 벽돌 보도, Slate 는 모래처럼 보였음(12-25)

local function flat(a: Vector3, b: Vector3): number
	return V3(a.X - b.X, 0, a.Z - b.Z).Magnitude
end

function WastelandGenerator.generate(dir: string, seed: number)
	local R = Floor2.REGIONS[dir]
	local O = R.origin
	local W, L = R.width, R.length
	local rng = Random.new(seed)
	local made0 = Props.made
	local function rnd(a: number, b: number): number
		return rng:NextNumber(a, b)
	end

	local old = Workspace:FindFirstChild("Floor2_" .. dir)
	if old then
		old:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = "Floor2_" .. dir
	local ruins = Instance.new("Folder")
	ruins.Name = "Ruins"
	ruins.Parent = folder
	local stuff = Instance.new("Folder")
	stuff.Name = "Props"
	stuff.Parent = folder

	-- 북쪽(-Z) 진행률 0(남쪽 입구) ~ 1(북쪽 끝)
	local function progress(p: Vector3): number
		return math.clamp(((O.Z + L / 2) - p.Z) / L, 0, 1)
	end
	local function atP(x: number, t: number): Vector3 -- 가운데에서 동서로 x, 진행률 t
		return V3(O.X + x, O.Y, O.Z + L / 2 - L * t)
	end

	---------------------------------------------------------------- 땅·바깥 둔덕
	terrain:SetMaterialColor(MUD, Color3.fromRGB(56, 51, 47))
	terrain:SetMaterialColor(STONE, Color3.fromRGB(78, 80, 84))
	terrain:FillBlock(CFrame.new(O + V3(0, 50, 0)), V3(W + 160, 110, L + 160), Enum.Material.Air)
	local stoneZ = (O.Z + L / 2) - L * R.stoneFrom -- 이보다 북쪽(작은 Z)은 돌바닥
	local southLen = (O.Z + L / 2 + 80) - stoneZ
	terrain:FillBlock(CFrame.new(V3(O.X, O.Y - 6, stoneZ + southLen / 2)), V3(W + 160, 12, southLen), MUD)
	local northLen = stoneZ - (O.Z - L / 2 - 80)
	terrain:FillBlock(CFrame.new(V3(O.X, O.Y - 6, stoneZ - northLen / 2)), V3(W + 160, 12, northLen), STONE)
	-- 경계가 칼같지 않게: 흙과 돌이 섞이는 띠
	for _ = 1, 70 do
		local p = V3(O.X + rnd(-W / 2, W / 2), O.Y - 2, stoneZ + rnd(-52, 52))
		terrain:FillCylinder(CFrame.new(p), 4, rnd(5, 14), if p.Z < stoneZ then MUD else STONE)
	end
	for _ = 1, 52 do -- 진흙에 잠기다 만 옛 돌길 자국: 북쪽으로 갈수록 잦아짐
		local t = R.stoneFrom * math.sqrt(rnd(0.02, 1))
		terrain:FillCylinder(CFrame.new(atP(rnd(-W / 2, W / 2), t) + V3(0, -2, 0)), 4, rnd(3, 8), STONE)
	end
	Props.ridge(folder, O, W, L, rng, function(p)
		return if p.Z > stoneZ then MUD else STONE
	end, 9, 36)
	-- 낮은 둔덕·움푹한 곳(질척한 땅)
	for _ = 1, 64 do
		local p = O + V3(rnd(-W / 2, W / 2), 0, rnd(-L / 2, L / 2))
		local r = rnd(8, 18)
		terrain:FillBall(p + V3(0, -r * 0.84, 0), r, if p.Z > stoneZ then MUD else STONE)
	end
	task.wait()

	local groundParams = RaycastParams.new()
	groundParams.FilterType = Enum.RaycastFilterType.Include
	groundParams.FilterDescendantsInstances = { terrain }
	local function groundAt(p: Vector3): Vector3
		local hit = Workspace:Raycast(V3(p.X, O.Y + 40, p.Z), V3(0, -70, 0), groundParams)
		return if hit then hit.Position else V3(p.X, O.Y, p.Z)
	end

	---------------------------------------------------------------- 입구·출구·막힌 자리
	local arrival = groundAt(V3(O.X, O.Y, O.Z + L / 2 - 34))
	local exitPos = groundAt(V3(O.X + rnd(-W * 0.16, W * 0.16), O.Y, O.Z - L / 2 + 38))
	local blocked = { { pos = arrival, r = 26 }, { pos = exitPos, r = 26 } }
	local function isFree(p: Vector3, pad: number): boolean
		for _, b in blocked do
			if flat(b.pos, p) < b.r + pad then
				return false
			end
		end
		return true
	end
	local function block(p: Vector3, r: number)
		table.insert(blocked, { pos = p, r = r })
	end
	local steps = 0
	local DRY = { Campfire = 5, MudPool = 9, OpenGrave = 6, MudBones = 5, BlackMound = 7, OldWell = 5, CorpseFlower = 4, LeanSkeleton = 5 } -- 물웅덩이가 겹치면 어색한 것(둘레)
	local dry = { { pos = arrival, r = 5 } }
	local function put(name: string, p: Vector3, cf: CFrame | number | nil, scale: any, r: number?, o: any?, parent: Instance?)
		local g = Props.sit(groundAt, p, r or 0)
		local at = if typeof(cf) == "CFrame" then CFrame.new(g) * cf.Rotation else Props.yaw(g, if type(cf) == "number" then cf else rnd(0, 6.28))
		Props.place(name, at, parent or ruins, scale, if p.Z > stoneZ then "S" else "S2", o)
		if DRY[name] then
			table.insert(dry, { pos = p, r = DRY[name] })
		end
		steps += 1
		if steps % 50 == 0 then
			task.wait()
		end
		return g
	end
	local function look(d: Vector3): CFrame
		return CFrame.lookAt(Vector3.zero, V3(d.X, 0, d.Z))
	end

	---------------------------------------------------------------- 무너진 집 한 채(시안 자리 10): 벽 두 면은 남고 나머지는 무너짐. 앞(f) = 트인 쪽
	local function house(c: Vector3, f: Vector3, kind: number)
		local s = V3(-f.Z, 0, f.X)
		-- WallCorner: 모서리가 기준점, 벽 하나는 오른쪽(+X)으로 11, 하나는 앞(-Z)으로 13(창)
		put("WallCorner", c - f * 9 - s * 9, look(f), 1, 6)
		if kind == 1 then
			put("WallLong", c + s * 10 - f * 1, look(-s), 1, 5)
		elseif kind == 2 then
			put("RuinHeap", c + s * 9 + f * 3, nil, 1, 4)
			put("LowWall", c + f * 11 + s * 1, look(f), V3(0.8, 0.8, 1), 5)
		else
			put("StairStub", c + s * 7 - f * 3, look(-s), 0.9, 5)
			put("RuinHeap", c + f * 8 - s * 7, nil, 0.8, 4)
		end
		put("CrackedSlabs", c + s * rnd(-2, 2), nil, 1.05, 4)
		if rng:NextNumber() < 0.5 then
			put(if rng:NextNumber() < 0.5 then "BoneScatter" else "PebblesA", c + f * 3 + s * 3, nil, 1.3, 0, nil, stuff)
		end
		block(c, 17)
	end

	---------------------------------------------------------------- 무너진 마을: 우물 둘레로 집 여덟, 가운데 우물 옆에 꺼져 가는 모닥불(쉬어 가는 자리)
	local vil = atP(-W * 0.24 + rnd(-8, 8), 0.3 + rnd(-0.02, 0.02))
	do
		put("OldWell", vil, nil, 1.15, 3)
		put("Campfire", vil + V3(14, 0, 9), nil, 1.2, 0, nil, stuff)
		Props.fire(groundAt(vil + V3(14, 0, 9)) + V3(0, 0.7, 0), stuff, "camp", 1.1)
		put("Hearse", vil + V3(-6, 0, 26), look(V3(-0.6, 0, 1)), 1, 5)
		put("HandCart", vil + V3(20, 0, -14), nil, 1, 3)
		block(vil, 22)
		local rot = rnd(0, 6.28)
		for k = 0, 7 do
			local a = rot + k / 8 * math.pi * 2 + rnd(-0.1, 0.1)
			local d = if k % 2 == 0 then rnd(42, 50) else rnd(66, 80)
			local c = vil + V3(math.cos(a) * d, 0, math.sin(a) * d)
			if math.abs(c.X - O.X) < W / 2 - 22 and c.Z < O.Z + L / 2 - 24 then
				house(c, (vil - c).Unit, k % 3 + 1)
			end
		end
		for _ = 1, 9 do
			local a, d = rnd(0, 6.28), rnd(26, 84)
			local p = vil + V3(math.cos(a) * d, 0, math.sin(a) * d)
			if isFree(p, 4) then
				put(if rng:NextNumber() < 0.5 then "LowWall" else "RuinHeap", p, nil, rnd(0.8, 1), 5)
				block(p, 8)
			end
		end
	end

	---------------------------------------------------------------- 묘지: 쇠 울타리로 두른 네모, 서쪽에 돌문, 줄지은 기운 묘비, 안쪽에 돌무덤 집, 한가운데 천 조각 걸린 죽은 나무
	local cem = atP(W * 0.25 + rnd(-6, 6), 0.22 + rnd(-0.01, 0.02))
	do
		local hx, hz = 52, 40
		block(cem, 58)
		put("StoneGate", cem + V3(-hx, 0, 0), look(V3(-1, 0, 0)), 1.05, 6)
		for x = -hx + 10, hx - 10, 20.5 do
			put("IronFence", cem + V3(x, 0, hz), look(V3(0, 0, 1)), 1, 4)
			put("IronFence", cem + V3(x, 0, -hz), look(V3(0, 0, -1)), 1, 4)
		end
		for _, z in { -hz + 10, hz - 10 } do
			put("IronFence", cem + V3(-hx, 0, z), look(V3(-1, 0, 0)), 1, 4)
			put("IronFence", cem + V3(hx, 0, z), look(V3(1, 0, 0)), 1, 4)
		end
		put("TombHouse", cem + V3(hx - 13, 0, 0), look(V3(-1, 0, 0)), 1.1, 6)
		put("CandleStand", cem + V3(hx - 29, 0, 9), nil, 1, 0, nil, stuff)
		put("CandleStand", cem + V3(hx - 29, 0, -9), nil, 1, 0, nil, stuff)
		put("DeadTreeRag", cem + V3(-4, 0, 3), nil, 1.25, 2)
		Props.trunk(groundAt(cem + V3(-4, 0, 3)), 1.6, 12, ruins)
		put("SwordGrave", cem + V3(4, 0, -hz + 12), look(V3(0, 0, 1)), 1.1, 3)
		local GR = { "GraveA", "GraveB", "GraveC", "GraveA", "GraveB" }
		for _, z in { -27, -14, 14, 27 } do
			for x = -hx + 14, hx - 26, 10 do
				local k = rng:NextNumber()
				local p = cem + V3(x + rnd(-1.4, 1.4), 0, z + rnd(-1.6, 1.6))
				if math.abs(x + 4) < 9 and math.abs(z) < 15 then
					continue
				end
				if k < 0.1 then
					put("OpenGrave", p, look(V3(0, 0, if z > 0 then -1 else 1)), 0.85, 3)
				elseif k < 0.17 then
					put("StoneCoffin", p, look(V3(1, 0, 0)), 0.85, 3)
				elseif k < 0.9 then
					put(GR[rng:NextInteger(1, #GR)], p, look(V3(rnd(-0.25, 0.25), 0, if z > 0 then -1 else 1)), rnd(0.95, 1.25), 1)
				end
			end
		end
		for _ = 1, 5 do
			put("MudBones", cem + V3(rnd(-hx + 10, hx - 22), 0, rnd(-6, 6)), nil, rnd(0.7, 0.95), 2, nil, stuff)
		end
	end

	---------------------------------------------------------------- 기둥 길과 목 없는 기마상 광장(시안 자리 12). 북쪽으로만 가면 된다 → 기둥이 줄지어 길을 알려 줌
	local sq = atP((exitPos.X - O.X) * 0.45, 0.74)
	local midS = atP(0, R.stoneFrom - 0.04)
	local function avenue(a: Vector3, b: Vector3, gap: number, side: number)
		local len = flat(a, b)
		local dirV = V3(b.X - a.X, 0, b.Z - a.Z).Unit
		local s = V3(-dirV.Z, 0, dirV.X)
		for t = gap / 2, len - gap / 2, gap do
			for _, sd in { 1, -1 } do
				local p = a + dirV * t + s * sd * side
				if isFree(p, 2) then
					local k = rng:NextNumber()
					put(if k < 0.34 then "LeanPillar" elseif k < 0.74 then "StumpPillar" else "FallenPillar", p, if k < 0.74 then nil else look(dirV + s * rnd(-0.6, 0.6)), rnd(1.05, 1.35), 3)
					block(p, 5)
				end
			end
			if rng:NextNumber() < 0.6 then
				put("CrackedSlabs", a + dirV * t + s * rnd(-7, 7), nil, rnd(1, 1.35), 5)
			end
		end
	end
	avenue(midS, sq + V3(0, 0, 40), 36, 21)
	avenue(sq - V3(0, 0, 40), exitPos + V3(0, 0, 26), 32, 19)
	do
		block(sq, 34)
		local g = put("HeadlessRider", sq, look(V3(0, 0, 1)), 1.45, 4)
		for k = 0, 3 do -- 받침 돌
			local a = k / 4 * math.pi * 2 + 0.78
			put("CrackedSlabs", sq + V3(math.cos(a) * 11, 0, math.sin(a) * 11), nil, 1.3, 4)
		end
		for k = 0, 7 do
			local a = k / 8 * math.pi * 2 + 0.39
			local d = V3(math.cos(a), 0, math.sin(a))
			if math.abs(d.X) > 0.45 then -- 남북은 트여 있게
				put(if k % 2 == 0 then "LowWall" else "StumpPillar", sq + d * 33, look(d), if k % 2 == 0 then V3(0.9, 0.8, 1) else 1.3, 4)
			end
		end
		put("BlackMound", sq + V3(-20, 0, 12), nil, 1.1, 5, nil, stuff)
		put("BlackMound", sq + V3(22, 0, -9), nil, 1.2, 5, nil, stuff)
		_ = g
		for _, sd in { 1, -1 } do -- 비석 앞을 지키는 목 없는 기사상
			put("HeadlessKnight", exitPos + V3(sd * 15, 0, 22), look(V3(-sd * 0.4, 0, 1)), 1.1, 3)
			block(exitPos + V3(sd * 15, 0, 22), 7)
		end
		put("StairStub", exitPos + V3(-24, 0, -2), look(V3(1, 0, 0.4)), 1.1, 5)
		put("WallCorner", exitPos + V3(26, 0, -4), look(V3(-1, 0, 0.3)), 1.1, 6)
	end

	---------------------------------------------------------------- 도착 자리(시안 자리 9): 왼쪽 무너진 돌문, 오른쪽 기운 기둥
	put("StoneGate", arrival + V3(-30, 0, -26), look(V3(0.35, 0, 1)), 1.2, 6)
	put("LeanPillar", arrival + V3(27, 0, -22), nil, 1.35, 3)
	put("MudPool", arrival + V3(14, 0, -40), nil, 1.2, 5, nil, stuff)
	put("LeanSkeleton", arrival + V3(-17, 0, -12), look(V3(0.8, 0, -0.5)), 1, 2)
	block(arrival + V3(-30, 0, -26), 15)
	block(arrival + V3(27, 0, -22), 8)
	block(arrival + V3(14, 0, -40), 10)

	---------------------------------------------------------------- 홀로 남은 잔해·죽은 나무·웅덩이·유품
	local function scatter(n: number, t0: number, t1: number, gap: number, rad: number, fn: (Vector3) -> ())
		local done, tries = 0, 0
		while done < n and tries < n * 12 do
			tries += 1
			local p = atP(rnd(-W / 2 + 18, W / 2 - 18), rnd(t0, t1))
			if isFree(p, gap) then
				done += 1
				fn(p)
				block(p, rad)
			end
		end
	end
	local SOLO = { "WallCorner", "RuinHeap", "LowWall", "StoneGate", "StairStub", "WallCorner" }
	scatter(R.ruins, 0.06, 0.95, 14, 13, function(p)
		local name = SOLO[rng:NextInteger(1, #SOLO)]
		put(name, p, nil, rnd(0.95, 1.2), 6)
		if name == "WallCorner" then
			put("RuinHeap", p + V3(rnd(-7, 7), 0, rnd(-7, 7)), nil, rnd(0.7, 0.9), 4)
		end
	end)
	scatter(math.floor(R.pillars * 0.5), 0.05, 0.95, 6, 6, function(p)
		local k = rng:NextNumber()
		put(if k < 0.3 then "LeanPillar" elseif k < 0.65 then "StumpPillar" else "FallenPillar", p, nil, rnd(0.9, 1.3), 3)
	end)
	scatter(22, 0.03, 0.7, 5, 5, function(p)
		local g = put("DeadTreeRag", p, nil, rnd(0.8, 1.35), 2)
		Props.trunk(g, 1.4, 10, ruins)
	end)
	scatter(9, 0.02, R.stoneFrom, 5, 9, function(p)
		put("MudPool", p, nil, rnd(0.8, 1.5), 6, nil, stuff)
	end)
	scatter(34, 0.02, 0.96, 3, 6, function(p)
		put("BlackMound", p, nil, rnd(0.8, 1.5), 5, nil, stuff)
	end)
	scatter(18, 0.03, 0.62, 3, 4, function(p)
		put("MudBones", p, nil, rnd(0.75, 1.15), 3, nil, stuff)
	end)
	scatter(13, 0.04, 0.6, 3, 4, function(p)
		put("CorpseFlower", p, nil, rnd(0.8, 1.2), 3, nil, stuff)
	end)
	scatter(14, 0.05, 0.95, 4, 5, function(p)
		put("StuckWeapons", p, nil, rnd(0.9, 1.2), 3, nil, stuff)
	end)
	scatter(9, 0.05, 0.95, 5, 5, function(p)
		put("LeanSkeleton", p, nil, rnd(0.95, 1.1), 2)
	end)
	scatter(26, R.stoneFrom, 0.97, 3, 6, function(p)
		put("CrackedSlabs", p, nil, rnd(0.9, 1.4), 5)
	end)
	scatter(5, 0.5, 0.9, 6, 7, function(p)
		put(if rng:NextNumber() < 0.6 then "StoneCoffin" else "SwordGrave", p, nil, 1.05, 4)
	end)

	do -- 얇게 고인 물(시안 자리 9): 장면 한가운데도 가리지 않고 진흙 위 아무 데나. 돌바닥 쪽엔 드물게
		local n, t = 0, 0
		while n < 78 and t < 900 do
			t += 1
			local k = rnd(0.02, 0.8)
			if k < R.stoneFrom + 0.06 or rng:NextNumber() < 0.35 then
				local p, size = atP(rnd(-W / 2 + 12, W / 2 - 12), k), rnd(0.45, 1.25)
				local ok = true
				for _, w in dry do
					if flat(w.pos, p) < w.r + size * 7 then
						ok = false
						break
					end
				end
				if ok and Props.puddle(groundAt, p, size, stuff, rng) then
					n += 1
				end
			end
		end
	end

	---------------------------------------------------------------- 몬스터 자리(구역별), 밴시, 해골쥐
	local spots = {}
	for zi, z in R.zones do
		local n, t = 0, 0
		while n < z.spots and t < 900 do
			t += 1
			local p = atP(rnd(-W / 2 + 25, W / 2 - 25), rnd(z.from, z.to))
			local ok = isFree(p, 3)
			for _, s in spots do
				if flat(s.pos, p) < 45 then
					ok = false
					break
				end
			end
			if ok then
				table.insert(spots, { pos = groundAt(p), zone = zi })
				n += 1
			end
		end
	end
	local banshees, rats = {}, {}
	for _ = 1, R.banshees do
		local p = O + V3(rnd(-W / 2 + 20, W / 2 - 20), 0, rnd(-L * 0.35, L * 0.3))
		table.insert(banshees, { pos = groundAt(p) })
	end
	for _ = 1, R.skullRats do
		local p = O + V3(rnd(-W / 2 + 15, W / 2 - 15), 0, rnd(-L / 2 + 30, L / 2 - 50))
		if isFree(p, 2) then
			table.insert(rats, { pos = groundAt(p) })
		end
	end

	local steles = { { part = Props.stele("SteleMud", Props.face(exitPos, V3(0, 0, 1)), folder, 1, "S2") } } -- 남쪽(들어오는 쪽)을 본다

	Props.gleam(exitPos + V3(0, 15, 8), folder, Color3.fromRGB(150, 176, 206), 38, 0.9)

	folder.Parent = Workspace
	return {
		dir = dir,
		folder = folder,
		arrival = arrival,
		start = CFrame.lookAt(arrival + V3(0, 3.5, 9), arrival + V3(0, 3.5, -20)), -- 포탈 뒤에서 북쪽을 본다(포탈이 화면을 가리지 않게)
		steles = steles,
		real = 1,
		spots = spots,
		banshees = banshees,
		rats = rats,
		progress = progress,
		groundAt = groundAt,
		rng = rng,
		made = Props.made - made0,
	}
end

return WastelandGenerator
