-- 2층 바위사막 생성기 (원작 근거는 Config/Floor2.luau 머리말, 시안 assets/floor2/2층_시안_4_바위사막.jpg)
-- 어둠 속 모래밭. 빛은 횃불뿐이라 횃불 줄이 도착 자리에서 3층 비석까지 길을 알려 준다(12-25 사용자 확정). 검은 바위산은 크게 덩어리로 바깥쪽에.
--   동쪽 끝으로 들어와 서쪽으로: 횃불과 묻힌 유적 → 모래 바다(샌드웜) 옆을 돌아 → 검은 바위 벌 → 거석 둘레돌(잠든 골렘) → 비석
-- 돌려주는 land: start, arrival, steles, spots({pos, zone, camp?}), worms({pos}), sea({pos, r}), progress, groundAt, rng, folder
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Floor2 = require(ReplicatedStorage.Shared.Config.Floor2)
local Props = require(script.Parent.Floor2Props)

local DesertGenerator = {}
local terrain = Workspace.Terrain
local V3 = Vector3.new

local SAND = Enum.Material.Sand -- 다른 층과 겹치지 않는 재질(SetMaterialColor 는 맵 전체에 걸린다)
local BLACK_ROCK = Enum.Material.Limestone -- 바깥 검은 바위벽: 짐승의 소굴 검은 절벽과 같은 재질·색(색은 그쪽에서 정함)

local function flat(a: Vector3, b: Vector3): number
	return V3(a.X - b.X, 0, a.Z - b.Z).Magnitude
end

function DesertGenerator.generate(dir: string, seed: number)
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
	local rocks = Instance.new("Folder")
	rocks.Name = "Rocks"
	rocks.Parent = folder
	local ruinsFolder = Instance.new("Folder")
	ruinsFolder.Name = "Ruins"
	ruinsFolder.Parent = folder
	local stuff = Instance.new("Folder")
	stuff.Name = "Props"
	stuff.Parent = folder

	-- 서쪽(-X) 진행률: 0(동쪽 입구) ~ 1(서쪽 끝)
	local function progress(p: Vector3): number
		return math.clamp(((O.X + W / 2) - p.X) / W, 0, 1)
	end
	local function atP(t: number, z: number): Vector3
		return V3((O.X + W / 2) - W * t, O.Y, O.Z + z)
	end

	---------------------------------------------------------------- 길: 도착 → 유적 앞 → 모래 바다를 비켜 → 둘레돌 곁 → 비석
	local side = if rng:NextNumber() < 0.5 then 1 else -1 -- 모래 바다가 길의 어느 쪽에 있나(+ = 남쪽)
	local seaPos = atP(R.sea.at, side * rnd(L * 0.09, L * 0.15))
	local seaR = R.sea.radius
	local arrival = atP(30 / W, 0)
	local exitXZ = atP(1 - 36 / W, rnd(-L * 0.2, L * 0.2))
	local ringZ = side * rnd(28, 46)
	local ring = atP(0.8, ringZ)
	local ways = { arrival, atP(0.13, -side * rnd(4, 14)), atP(0.27, -side * rnd(20, 34)), atP(0.42, seaPos.Z - O.Z - side * (seaR + 24)), atP(0.58, seaPos.Z - O.Z - side * (seaR + 22)), atP(0.69, -side * rnd(26, 40)), ring + V3(0, 0, -side * 62), atP(0.9, (exitXZ.Z - O.Z) * 0.7 - side * 6), exitXZ }
	local line = {} :: { Vector3 } -- 굽은 길을 4 간격 점으로
	for i = 1, #ways - 1 do
		local p0, p1, p2, p3 = ways[math.max(1, i - 1)], ways[i], ways[i + 1], ways[math.min(#ways, i + 2)]
		local n = math.max(2, math.floor(flat(p1, p2) / 4))
		for k = 0, n - 1 do
			local t = k / n
			table.insert(line, (p1 * 2 + (p2 - p0) * t + (p0 * 2 - p1 * 5 + p2 * 4 - p3) * t * t + (p1 * 3 - p0 - p2 * 3 + p3) * t * t * t) * 0.5)
		end
	end
	table.insert(line, exitXZ)
	local function wayDist(p: Vector3): number
		local d = math.huge
		for i = 1, #line, 2 do
			d = math.min(d, flat(line[i], p))
		end
		return d
	end

	---------------------------------------------------------------- 땅·바깥 바위벽
	terrain:SetMaterialColor(SAND, Color3.fromRGB(104, 82, 60))
	terrain:FillBlock(CFrame.new(O + V3(0, 55, 0)), V3(W + 160, 120, L + 160), Enum.Material.Air)
	terrain:FillBlock(CFrame.new(O + V3(0, -6, 0)), V3(W + 160, 12, L + 160), SAND)
	Props.ridge(folder, O, W, L, rng, function()
		return BLACK_ROCK
	end, 14, 58, true)

	-- 모래 둔덕: 공 몇 개를 한 줄로 이어 길쭉한 언덕(바람 방향으로 눕힘). 바깥으로 갈수록 크게
	for _ = 1, 96 do
		local p = O + V3(rnd(-W / 2, W / 2), 0, rnd(-L / 2, L / 2))
		local out = math.max(math.abs(p.X - O.X) / (W / 2), math.abs(p.Z - O.Z) / (L / 2))
		if flat(p, seaPos) > seaR + 24 and wayDist(p) > 20 then
			local r = rnd(11, 20) * (0.8 + out * 0.9)
			local dirV = V3(rnd(-0.4, 0.4), 0, 1).Unit
			for k = -2, 2 do
				local c = p + dirV * k * r * 0.7
				terrain:FillBall(c + V3(0, -r * 0.79 + rnd(-1, 1), 0), r * (1 - math.abs(k) * 0.12), SAND)
			end
		end
	end
	for k = 0, 3 do -- 벽 밑에 쌓인 모래
		local alongX = k % 2 == 0
		local out = if k < 2 then 1 else -1
		local half, off = (if alongX then W else L) / 2, (if alongX then L else W) / 2
		for t = -half, half, 26 do
			local q = O + (if alongX then V3(t + rnd(-6, 6), 0, out * (off + rnd(2, 10))) else V3(out * (off + rnd(2, 10)), 0, t + rnd(-6, 6)))
			terrain:FillBall(q + V3(0, -10 + rnd(-4, 6), 0), rnd(16, 26), SAND)
		end
	end
	-- 입구·출구·모래 바다·둘레돌은 평평하게
	for _, s in { { arrival, 30 }, { exitXZ, 26 }, { ring, 52 } } do
		terrain:FillCylinder(CFrame.new(s[1] + V3(0, 20, 0)), 40, s[2], Enum.Material.Air)
		terrain:FillCylinder(CFrame.new(s[1] + V3(0, -3, 0)), 6, s[2], SAND)
	end
	terrain:FillCylinder(CFrame.new(seaPos + V3(0, 20, 0)), 42, seaR, Enum.Material.Air)
	terrain:FillCylinder(CFrame.new(seaPos + V3(0, -4, 0)), 6, seaR, SAND)
	for _ = 1, 16 do -- 모래 바다의 잔물결 같은 낮은 둔덕
		local a, d = rnd(0, math.pi * 2), rnd(0, seaR - 12)
		terrain:FillBall(seaPos + V3(math.cos(a) * d, -8.6, math.sin(a) * d), rnd(8, 12), SAND)
	end
	task.wait()

	local groundParams = RaycastParams.new()
	groundParams.FilterType = Enum.RaycastFilterType.Include
	groundParams.FilterDescendantsInstances = { terrain }
	local function groundAt(p: Vector3): Vector3
		local hit = Workspace:Raycast(V3(p.X, O.Y + 60, p.Z), V3(0, -90, 0), groundParams)
		return if hit then hit.Position else V3(p.X, O.Y, p.Z)
	end

	local blocked = { { pos = arrival, r = 26 }, { pos = exitXZ, r = 24 }, { pos = seaPos, r = seaR + 6 }, { pos = ring, r = 54 } }
	local function isFree(p: Vector3, pad: number, way: number?): boolean
		for _, b in blocked do
			if flat(b.pos, p) < b.r + pad then
				return false
			end
		end
		return wayDist(p) > (way or 9) + pad
	end
	local function block(p: Vector3, r: number)
		table.insert(blocked, { pos = p, r = r })
	end
	local steps = 0
	local function put(name: string, p: Vector3, cf: CFrame | number | nil, scale: any, r: number?, tint: string?, parent: Instance?, o: any?): Vector3
		local g = Props.sit(groundAt, p, r or 0)
		local at = if typeof(cf) == "CFrame" then CFrame.new(g) * cf.Rotation else Props.yaw(g, if type(cf) == "number" then cf else rnd(0, 6.28))
		Props.place(name, at, parent or ruinsFolder, scale, tint or "W2", o)
		steps += 1
		if steps % 50 == 0 then
			task.wait()
		end
		return g
	end
	local function look(d: Vector3): CFrame
		return CFrame.lookAt(Vector3.zero, V3(d.X, 0, d.Z))
	end
	local function around(c: Vector3, r0: number, r1: number): Vector3
		local a, d = rnd(0, 6.28), rnd(r0, r1)
		return c + V3(math.cos(a) * d, 0, math.sin(a) * d)
	end
	local function lit(name: string, p: Vector3, scale: number, fireY: number, kind: string, tint: string?)
		local g = put(name, p, nil, scale, 1.5, tint, stuff)
		Props.fire(g + V3(0, fireY * scale, 0), stuff, kind, scale)
		return g
	end

	---------------------------------------------------------------- 횃불 줄: 길을 따라 좌우 번갈아. 이따금 돌기둥 횃불
	do
		local run, sd, n = 22, 1, 0
		for i = 2, #line - 14 do -- 비석 앞 56은 석상 곁 횃불이 맡음(겹치면 하얗게 뜬다)
			run += flat(line[i], line[i - 1])
			if run >= R.torchGap then
				run, sd, n = 0, -sd, n + 1
				local along = (line[math.min(#line, i + 2)] - line[math.max(1, i - 2)]).Unit
				local p = line[i] + V3(-along.Z, 0, along.X) * sd * 8.5
				if n % 5 == 0 then
					lit("PostTorch", p, 1, 13.4, "torch", "W")
				else
					lit("Torch", p, rnd(0.95, 1.12), 9.3, "torch")
				end
				block(p, 3)
			end
		end
	end

	---------------------------------------------------------------- 묻힌 유적(시안 자리 13): 길 옆 한 덩어리 — 큰 문틀, 높은 기둥 줄, 돌벽, 계단, 쓰러진 석상 얼굴
	do
		local c = atP(0.19, side * rnd(58, 72))
		local back = V3(0, 0, -side) -- 길 쪽
		put("BuriedDoor", c + V3(-6, 0, side * 24), look(back), 1.7, 8)
		for k = -2, 2 do
			if k ~= 0 then
				local p = c + V3(k * 17, 0, side * (if math.abs(k) == 2 then 2 else 10))
				put(if k % 2 == 0 then "TallColumn" else "BuriedColumn", p, nil, 1.15, 3)
			end
		end
		put("StoneFace", c + V3(22, 0, -side * 12), look(back + V3(-0.5, 0, 0)), 1, 5)
		put("BuriedStair", c + V3(-31, 0, side * 16), look(back), 1, 6)
		put("BuriedWall", c + V3(32, 0, side * 20), look(back), 1.1, 6)
		put("BuriedWall", c + V3(-20, 0, -side * 14), look(V3(1, 0, 0.3)), 0.9, 6)
		put("SquarePillar", c + V3(6, 0, -side * 20), nil, 1, 4)
		lit("PostTorch", c + V3(-22, 0, side * 6), 1.05, 13.4, "torch", "W")
		lit("PostTorch", c + V3(12, 0, side * 6), 1.05, 13.4, "torch", "W")
		for _ = 1, 7 do
			put(if rng:NextNumber() < 0.5 then "PebblesB" else "SandRocks", around(c, 10, 40), nil, rnd(0.7, 1.1), 3, "W2", stuff)
		end
		block(c, 46)
	end
	do -- 도착 자리에서 보이는 것: 길 양옆 기둥과 검은 선바위
		local a = arrival
		put("TallColumn", a + V3(-34, 0, 21), nil, 1.1, 3)
		put("BuriedColumn", a + V3(-20, 0, -21), nil, 1.2, 3)
		put("StandA", a + V3(-52, 0, -31), nil, 1.55, 5, "W", rocks)
		put("StandB", a + V3(-44, 0, 40), nil, 1.4, 5, "W", rocks)
		put("BuriedWall", a + V3(4, 0, -30), look(V3(0, 0, 1)), 1, 6)
		for _, q in { V3(-34, 0, 21), V3(-20, 0, -21), V3(-52, 0, -31), V3(-44, 0, 40), V3(4, 0, -30) } do
			block(a + q, 10)
		end
	end

	---------------------------------------------------------------- 거석 둘레돌(시안 자리 16): 선돌이 둥글게, 한가운데 돌무더기처럼 웅크린 골렘
	do
		for k = 0, 11 do
			local a = (k + rnd(-0.12, 0.12)) / 12 * math.pi * 2
			local d = V3(math.cos(a), 0, math.sin(a))
			if (ring + d * 42 - ring).Unit:Dot(V3(0, 0, -side)) < 0.86 then -- 길 쪽은 트임
				put("StandB", ring + d * rnd(40, 44), look(-d), V3(1.1, rnd(1.05, 1.55), 1.2), 3, "W", rocks)
			end
		end
		put("SleepGolem", ring, look(V3(0.3, 0, -side)), 1.35, 5, nil, rocks)
		put("GolemChest", ring + V3(17, 0, side * 13), look(V3(-0.4, 0, -side)), 1, 2, nil, stuff)
		put("SandRocks", ring + V3(-18, 0, -side * 8), nil, 1.1, 3, "W", stuff)
		lit("FireBasket", ring + V3(-13, 0, side * 16), 1.1, 5.6, "basket")
		lit("FireBasket", ring + V3(15, 0, -side * 17), 1.1, 5.6, "basket")
		for _, sd in { 1, -1 } do -- 비석을 지키는 거석병 석상
			local p = exitXZ + V3(20, 0, sd * 17)
			put("GiantSoldier", p, look(V3(1, 0, -sd * 0.35)), 1.05, 4, nil, rocks)
			block(p, 9)
			lit("PostTorch", exitXZ + V3(12, 0, sd * 10), 1, 13.4, "torch", "W")
		end
	end

	---------------------------------------------------------------- 검은 바위산(바깥쪽에 크게) · 선바위 벌 · 버섯 바위 · 뚫린 바위
	local function scatter(n: number, t0: number, t1: number, z0: number, gap: number, rad: number, fn: (Vector3) -> ())
		local done, tries = 0, 0
		while done < n and tries < n * 14 do
			tries += 1
			local p = atP(rnd(t0, t1), rnd(-L / 2 + 14, L / 2 - 14))
			if math.abs(p.Z - O.Z) >= z0 and isFree(p, gap) then
				done += 1
				fn(p)
				block(p, rad)
			end
		end
	end
	scatter(R.rocks, 0.03, 0.97, L * 0.27, 26, 30, function(p)
		put("LayerHill", p, nil, V3(rnd(1.1, 1.8), rnd(1.1, 2.0), rnd(1.1, 1.8)), 16, "W", rocks)
		for _ = 1, 3 do
			put(if rng:NextNumber() < 0.5 then "StandA" else "StandB", around(p, 30, 42), nil, rnd(1, 1.7), 4, "W", rocks)
		end
	end)
	scatter(4, 0.05, 0.95, 60, 18, 18, function(p)
		put("WindArch", p, nil, rnd(1.1, 1.4), 9, "W", rocks)
	end)
	scatter(6, 0.05, 0.95, 40, 12, 12, function(p)
		put("MushRock", p, nil, rnd(0.9, 1.3), 4, "W", rocks)
	end)
	scatter(30, 0.04, 0.97, 0, 9, 9, function(p)
		put(if rng:NextNumber() < 0.62 then "StandA" else "StandB", p, nil, V3(rnd(1, 1.5), rnd(0.9, 1.7), rnd(1, 1.5)), 4, "W", rocks)
	end)
	scatter(34, 0.02, 0.98, 0, 4, 7, function(p)
		put("SandRocks", p, nil, rnd(0.8, 1.5), 4, "W", stuff)
	end)

	---------------------------------------------------------------- 홀로 남은 잔해
	local SOLO = { "BuriedColumn", "BuriedWall", "SquarePillar", "TallColumn", "BuriedStair", "BuriedColumn", "BuriedDoor" }
	scatter(R.ruins, 0.05, 0.95, 0, 10, 12, function(p)
		put(SOLO[rng:NextInteger(1, #SOLO)], p, nil, rnd(0.95, 1.25), 6)
	end)

	---------------------------------------------------------------- 몬스터 자리(구역별)·코볼트 야영지·샌드웜
	local spots = {}
	local campsLeft = R.camps
	for zi, z in R.zones do
		local n, t = 0, 0
		while n < z.spots and t < 900 do
			t += 1
			local p = atP(rnd(z.from, z.to), rnd(-L / 2 + 25, L / 2 - 25))
			local camp = zi == 1 and campsLeft > 0
			local ok = isFree(p, if camp then 15 else 6)
			for _, s in spots do
				if flat(s.pos, p) < 42 then
					ok = false
					break
				end
			end
			if ok then
				table.insert(spots, { pos = groundAt(p), zone = zi, camp = camp or nil })
				n += 1
				if camp then -- 코볼트 3종 세트가 사는 야영지: 움막 둘, 화로, 방패, 캐던 돌
					campsLeft -= 1
					local f = V3(rnd(-1, 1), 0, rnd(-1, 1)).Unit
					local s = V3(-f.Z, 0, f.X)
					put("KobTent", p - f * 11 + s * 7, look(f - s * 0.4), 1.05, 5, nil, stuff)
					put("KobTent", p - f * 9 - s * 9, look(f + s * 0.5), 0.95, 5, nil, stuff)
					put("KobShields", p + s * 13 + f * 2, look(-s), 1, 2, nil, stuff)
					put("DugStones", p - s * 14 + f * 5, nil, 1, 3, "W", stuff)
					lit("FireBasket", p + f * 6, 1, 5.6, "basket")
					block(p, 17)
				end
			end
		end
	end
	local worms = {}
	for k = 1, R.worms do -- 모래 바다(시안 자리 15): 둥근 구멍마다 샌드웜
		local a = (k / R.worms) * math.pi * 2 + rnd(-0.3, 0.3)
		local d = rnd(seaR * 0.3, seaR * 0.68)
		local p = seaPos + V3(math.cos(a) * d, 0, math.sin(a) * d)
		table.insert(worms, { pos = groundAt(p) })
		put("WormHole", p, nil, rnd(1, 1.25), 4, nil, stuff)
	end
	do
		local a0 = rnd(0, 6.28)
		for k, e in { { "WormRibs", 0.86, 1.5 }, { "WormHusk", 0.8, 1.05 }, { "WormRibs", 0.74, 1.1 }, { "WormHole", 0.88, 0.8 } } do
			local a = a0 + k * 1.57 + rnd(-0.25, 0.25)
			put(e[1] :: string, seaPos + V3(math.cos(a), 0, math.sin(a)) * seaR * (e[2] :: number), nil, e[3], 6, nil, stuff)
		end
		for k = 0, 7 do -- 가장자리 검은 바위
			local a = a0 + k * 0.785 + 0.4
			local d = V3(math.cos(a), 0, math.sin(a))
			put(if k % 2 == 0 then "StandA" else "SandRocks", seaPos + d * (seaR + rnd(-2, 5)), nil, rnd(0.9, 1.3), 4, "W", rocks)
			if k % 2 == 0 then -- 바위 곁 횃불: 모래 바다가 어디까지인지 보이게(시안 자리 15)
				lit("Torch", seaPos + d * (seaR - 9) + V3(-d.Z, 0, d.X) * 5, rnd(0.95, 1.1), 9.3, "torch")
			end
		end
	end

	local exitPos = groundAt(exitXZ)
	local steles = { { part = Props.stele("SteleSand", Props.face(exitPos, V3(1, 0, 0)), folder, 1, "W2") } } -- 동쪽(들어오는 쪽)을 본다
	local arrivalG = groundAt(arrival)

	folder.Parent = Workspace
	return {
		dir = dir,
		folder = folder,
		arrival = arrivalG,
		-- 돌아가는 포탈이 화면을 가리지 않게 포탈 뒤(동쪽)에 서서 포탈 너머(서쪽)를 본다
		start = CFrame.lookAt(arrivalG + V3(9, 3.5, 0), arrivalG + V3(-20, 3.5, 0)),
		steles = steles,
		real = 1,
		spots = spots,
		worms = worms,
		sea = { pos = groundAt(seaPos), r = seaR },
		progress = progress,
		groundAt = groundAt,
		rng = rng,
		made = Props.made - made0,
	}
end

return DesertGenerator
