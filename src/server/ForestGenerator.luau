-- 2층 고블린 숲 생성기 (원작 근거는 Config/Floor2.luau 머리말, 시안 assets/floor2/2층_시안_1_고블린숲.jpg)
-- 길 없는 숲: 낙엽 덮인 땅 + 잎이 우산처럼 퍼진 고목(12-25 사용자 확정 시안: 나무는 듬성하게, 대신 크게). 가운데 도착 빈터, 바깥은 둔덕과 빽빽한 나무.
-- 판마다 새 시드: 나무·덤불·고블린 굴·외곽 비석 자리·진짜 비석이 바뀐다.
-- 장면 넷: 도착 빈터(둘레 고목) · 덫 깔린 숲(낙엽) · 고블린 굴(큰 나무 밑 토끼굴 셋 + 살림) · 바깥쪽 포탈 비석(덩굴, 이끼 바위 둘레, 뿌리 아치). 외곽엔 홉고블린 움막
-- 돌려주는 forest: start(CFrame), arrival(Vector3), steles({part}), holes({pos}), hobSpots({pos}), real, groundAt, rng, folder
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Floor2 = require(ReplicatedStorage.Shared.Config.Floor2)
local Props = require(script.Parent.Floor2Props)

local ForestGenerator = {}
local terrain = Workspace.Terrain
local V3 = Vector3.new
local SOIL, TURF = Enum.Material.Ground, Enum.Material.LeafyGrass -- TURF 색은 1층이 정함(이끼 낀 풀빛) — 맵 전체에 걸리니 여기서 바꾸지 않는다

local function flat(a: Vector3, b: Vector3): number
	return V3(a.X - b.X, 0, a.Z - b.Z).Magnitude
end

function ForestGenerator.generate(dir: string, seed: number)
	local R = Floor2.REGIONS[dir]
	local O = R.origin
	local W, L = R.width, R.length
	local rng = Random.new(seed)
	local made0 = Props.made

	local old = Workspace:FindFirstChild("Floor2_" .. dir)
	if old then
		old:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = "Floor2_" .. dir
	local trees = Instance.new("Folder")
	trees.Name = "Trees"
	trees.Parent = folder
	local ground = Instance.new("Folder")
	ground.Name = "Undergrowth"
	ground.Parent = folder
	local camps = Instance.new("Folder")
	camps.Name = "Camps"
	camps.Parent = folder

	local function edgeDist(p: Vector3): number
		return math.min(W / 2 - math.abs(p.X - O.X), L / 2 - math.abs(p.Z - O.Z))
	end
	local function rnd(a: number, b: number): number
		return rng:NextNumber(a, b)
	end
	local function anywhere(pad: number): Vector3
		return O + V3(rnd(-W / 2 + pad, W / 2 - pad), 0, rnd(-L / 2 + pad, L / 2 - pad))
	end

	---------------------------------------------------------------- 땅·바깥 둔덕
	terrain:SetMaterialColor(SOIL, Color3.fromRGB(74, 70, 46))
	terrain:FillBlock(CFrame.new(O + V3(0, 50, 0)), V3(W + 160, 110, L + 160), Enum.Material.Air)
	terrain:FillBlock(CFrame.new(O + V3(0, -6, 0)), V3(W + 160, 12, L + 160), SOIL)
	Props.ridge(folder, O, W, L, rng, function()
		return if rng:NextNumber() < 0.5 then TURF else SOIL
	end, 22, 52)
	task.wait()

	---------------------------------------------------------------- 자리 잡기: 도착 빈터 / 외곽 비석 / 고블린 굴 / 홉고블린
	local arrival = O
	local open = { { pos = arrival, r = R.arrivalRadius } } -- 나무를 세우지 않는 동그란 자리들

	-- 포탈 비석 8개: 최외곽부를 따라 고르게(원작: 후발 팀은 최외곽부를 크게 돌며 찾는다)
	local inset = R.outskirts * 0.48
	local w2, l2 = W - inset * 2, L - inset * 2
	local perim = (w2 + l2) * 2
	local phase = rnd(0, perim)
	local function onRing(t: number): Vector3
		t %= perim
		local x0, z0 = O.X - w2 / 2, O.Z - l2 / 2
		if t < w2 then
			return V3(x0 + t, O.Y, z0)
		end
		t -= w2
		if t < l2 then
			return V3(x0 + w2, O.Y, z0 + t)
		end
		t -= l2
		if t < w2 then
			return V3(x0 + w2 - t, O.Y, z0 + l2)
		end
		t -= w2
		return V3(x0, O.Y, z0 + l2 - t)
	end
	local stelePos = {}
	for i = 1, R.steles do
		local p = onRing(phase + (i - 1 + rnd(-0.25, 0.25)) * perim / R.steles)
		table.insert(stelePos, p)
		table.insert(open, { pos = p, r = 19 })
	end

	-- 고블린 굴: 도착 지점에서 떨어진 안쪽 숲, 서로 멀리
	local holes = {}
	local tries = 0
	while #holes < R.holes and tries < 3000 do
		tries += 1
		local p = anywhere(0)
		local ok = edgeDist(p) > R.outskirts and flat(p, arrival) > R.holeMinDist
		if ok then
			for _, h in holes do
				if flat(h, p) < 80 then
					ok = false
					break
				end
			end
		end
		if ok then
			table.insert(holes, p)
			table.insert(open, { pos = p, r = 24 })
		end
	end

	-- 홉고블린 자리: 외곽부(비석과 겹치지 않게)
	local hobSpots = {}
	tries = 0
	while #hobSpots < R.hobSpots and tries < 3000 do
		tries += 1
		local p = anywhere(26)
		local ok = edgeDist(p) < R.outskirts * 0.85
		if ok then
			for _, q in hobSpots do
				if flat(q, p) < 90 then
					ok = false
					break
				end
			end
			for _, q in stelePos do
				if flat(q, p) < 44 then
					ok = false
					break
				end
			end
		end
		if ok then
			table.insert(hobSpots, p)
			table.insert(open, { pos = p, r = 20 })
		end
	end

	local function inOpen(p: Vector3, pad: number): boolean
		for _, n in open do
			if flat(n.pos, p) < n.r + pad then
				return true
			end
		end
		return false
	end

	---------------------------------------------------------------- 낮은 둔덕(빈 자리는 피해서) · 풀 덮인 자리
	for _ = 1, 56 do
		local p = anywhere(0)
		local r = rnd(10, 22)
		if not inOpen(p, r) then
			terrain:FillBall(p + V3(0, -r * 0.78, 0), r, if rng:NextNumber() < 0.4 then TURF else SOIL)
		end
	end
	for _ = 1, 95 do
		local p = anywhere(0)
		if flat(p, arrival) > R.arrivalRadius * 0.7 then
			terrain:FillCylinder(CFrame.new(p + V3(0, -2, 0)), 4, rnd(7, 21), TURF)
		end
	end
	for k = 0, 17 do -- 도착 빈터는 가운데가 맨땅, 둘레가 풀
		local a = k / 18 * math.pi * 2
		terrain:FillCylinder(CFrame.new(O + V3(math.cos(a) * 40, -2, math.sin(a) * 40)), 4, rnd(8, 13), TURF)
	end

	task.wait() -- 지형을 채운 바로 그 순간에는 땅을 못 짚는다: 서버가 켜질 때 귀환 포탈이 땅속 14 밑에 서 있었음(12-24)
	local groundParams = RaycastParams.new()
	groundParams.FilterType = Enum.RaycastFilterType.Include
	groundParams.FilterDescendantsInstances = { terrain }
	local function groundAt(p: Vector3): Vector3
		local hit = Workspace:Raycast(V3(p.X, O.Y + 70, p.Z), V3(0, -110, 0), groundParams)
		return if hit then hit.Position else V3(p.X, O.Y, p.Z)
	end
	local steps = 0
	local function breathe()
		steps += 1
		if steps % 60 == 0 then
			task.wait()
		end
	end
	local function put(name: string, p: Vector3, yaw: number?, scale: any, parent: Instance?, o: any?, r: number?)
		Props.place(name, Props.yaw(Props.sit(groundAt, p, r or 0), yaw or rnd(0, 6.28)), parent or ground, scale, "N", o)
		breathe()
	end
	local function putFace(name: string, p: Vector3, look: Vector3, scale: any, parent: Instance?, r: number?, o: any?)
		Props.place(name, Props.face(Props.sit(groundAt, p, r or 0), look), parent or camps, scale, "N", o)
		breathe()
	end

	---------------------------------------------------------------- 나무
	local TRUNK = { OldTree = 2.7, OldTreeB = 2.7, OldTreeT = 3.3, BarkTree = 3.1, DeadTree = 1.5, Lookout = 2.2 }
	local function plant(name: string, p: Vector3, s: number, parent: Instance?)
		local g = Props.sit(groundAt, p, 3 * s)
		Props.place(name, Props.yaw(g, rnd(0, 6.28)), parent or trees, V3(s, s * rnd(0.94, 1.1), s), "N", { solid = false })
		Props.trunk(g, TRUNK[name] * s, if name == "DeadTree" then 9 * s else 15 * s, parent or trees)
		breathe()
		return g
	end
	local foot = {} -- 나무 밑동들(풀을 그 둘레에)
	for k = 0, 10 do -- 도착 빈터 둘레: 잎이 넓게 퍼진 고목
		local a = (k + rnd(-0.18, 0.18)) / 11 * math.pi * 2
		local p = O + V3(math.cos(a), 0, math.sin(a)) * (R.arrivalRadius + rnd(9, 15))
		plant(if k % 3 == 0 then "OldTreeT" elseif k % 3 == 1 then "OldTree" else "OldTreeB", p, rnd(1.2, 1.5))
		table.insert(open, { pos = p, r = 11 })
		table.insert(foot, p)
	end
	local sp = R.treeSpacing
	for x = -W / 2 - 12, W / 2 + 12, sp do
		for z = -L / 2 - 12, L / 2 + 12, sp do
			local p = O + V3(x + rnd(-sp * 0.36, sp * 0.36), 0, z + rnd(-sp * 0.36, sp * 0.36))
			local ed = edgeDist(p)
			local chance = if ed < 14 then 0.95 else R.treeChance
			if rng:NextNumber() < chance and not inOpen(p, 5) then
				local k = rng:NextNumber()
				local name
				if ed < R.outskirts then -- 바깥쪽은 껍질 두꺼운 큰 나무와 죽은 나무
					name = if k < 0.36 then "BarkTree" elseif k < 0.56 then "DeadTree" elseif k < 0.8 then "OldTreeB" else "OldTree"
				else
					name = if k < 0.26 then "OldTreeT" elseif k < 0.52 then "OldTree" elseif k < 0.76 then "OldTreeB" elseif k < 0.92 then "BarkTree" else "DeadTree"
				end
				plant(name, p, if name == "BarkTree" then rnd(0.86, 1.12) elseif name == "DeadTree" then rnd(0.9, 1.4) else rnd(0.92, 1.3))
				table.insert(foot, p)
			end
		end
	end

	---------------------------------------------------------------- 고블린 굴(시안 자리 3): 큰 나무 밑동에 토끼굴 셋, 그 앞 너른 자리에 살림
	local holeList = {}
	for i, p in holes do
		local f = V3(arrival.X - p.X, 0, arrival.Z - p.Z).Unit
		f = (CFrame.Angles(0, rnd(-0.6, 0.6), 0) * f)
		local s = V3(-f.Z, 0, f.X)
		plant("OldTreeT", p - f * 30, 1.5, camps)
		putFace("GoblinBurrow", p - f * 17, f, 1.3, nil, 8)
		putFace("GoblinBurrow", p - f * 12 + s * 19, f * 1.2 - s, 0.86, nil, 5)
		putFace("GoblinBurrow", p - f * 11 - s * 18, f * 1.2 + s, 0.74, nil, 5)
		put("BoulderB", p - f * 20 + s * 27, nil, 1, camps, nil, 5)
		put("BoulderC", p - f * 21 - s * 27, nil, 0.8, camps, nil, 6)
		put("MossRock", p - f * 6 - s * 26, nil, 1.6, camps, nil, 3)
		put("Mushrooms", p - f * 14 + s * 9.5, nil, 1.5, camps)
		put("Mushrooms", p - f * 13 - s * 9, nil, 1.2, camps)
		put("BoneScatter", p - f * 7, nil, 1.3, camps)
		put("BonePile", p - f * 8 + s * 11, nil, 0.85, camps)
		put("Campfire", p + f * 3 + s * 9, nil, 1.1, camps)
		putFace("Spit", p + f * 3 + s * 9, f + s * 0.5, 1, camps)
		put("Loot", p - f * 2 - s * 13, nil, 1.05, camps)
		putFace("StakeFence", p + f * 15 + s * 14, f + s * 0.45, 1, nil, 4)
		putFace("StakeFence", p + f * 16 - s * 13, f - s * 0.4, 1, nil, 4)
		if i % 2 == 0 then
			putFace("SpikeLog", p + f * 24 + s * 2, f, 1, nil, 5)
		end
		if i % 3 == 1 then
			local at = p + s * 25 + f * 8
			plant("Lookout", at, 1, camps)
		end
		put("PitTrap", p + f * 12 + s * 1, nil, 1.1, camps)
		table.insert(holeList, { pos = groundAt(p) })
	end

	---------------------------------------------------------------- 홉고블린 움막(외곽)
	local hobList = {}
	for _, p in hobSpots do
		local f = V3(O.X - p.X, 0, O.Z - p.Z).Unit
		f = (CFrame.Angles(0, rnd(-0.5, 0.5), 0) * f)
		local s = V3(-f.Z, 0, f.X)
		putFace("HobTent", p - f * 14, f, 1.25, nil, 6)
		putFace("SkullPost", p + f * 13 + s * 9, f, 1.05, nil, 1.5)
		putFace("SkullPost", p + f * 13 - s * 9, f, 0.95, nil, 1.5)
		putFace("FurSeat", p + s * 9 + f * 1, -s, 1, nil, 3)
		put("Loot", p - f * 10 - s * 13, nil, 1.2, camps)
		putFace("NailClub", p - f * 6 + s * 15, f - s, 1.05, nil, 3)
		putFace("StickCage", p - s * 14 + f * 3, s + f * 0.4, 1.05, nil, 3)
		put("Campfire", p + f * 1, nil, 1.3, camps)
		Props.fire(groundAt(p + f * 1) + V3(0, 0.7, 0), camps, "ember", 1.2)
		put("BoneScatter", p + f * 7 - s * 5, nil, 1.3, camps)
		table.insert(hobList, { pos = groundAt(p) })
	end

	---------------------------------------------------------------- 비석(시안 자리 4): 덩굴 덮인 판, 뒤를 두른 이끼 바위, 앞엔 뿌리 아치
	local steles = {}
	for i, p in stelePos do
		local f = V3(O.X - p.X, 0, O.Z - p.Z).Unit -- 숲 안쪽을 본다
		local s = V3(-f.Z, 0, f.X)
		local g = groundAt(p)
		table.insert(steles, { part = Props.stele("SteleIvy", Props.face(g, f), folder, i, "N") })
		Props.gleam(g + f * 7 + V3(0, 15, 0), folder, Color3.fromRGB(132, 206, 214), 34, 0.9) -- 천장 별빛이 비석 앞에 떨어진 듯
		for k = 0, 5 do
			local a = math.rad(78 + k * 41 + rnd(-8, 8))
			local q = p + (f * math.cos(a) + s * math.sin(a)) * rnd(15, 20)
			put(if k % 3 == 1 then "BoulderC" elseif k % 2 == 0 then "BoulderB" else "MossRock", q, nil, if k % 3 == 1 then rnd(0.7, 0.95) elseif k % 2 == 0 then rnd(0.9, 1.3) else rnd(1.4, 2), camps, nil, 4)
		end
		for k = 1, 9 do
			local a = rnd(0, 6.28)
			local d = rnd(4.5, 12)
			local q = p + V3(math.cos(a) * d, 0, math.sin(a) * d)
			if (q - p):Dot(f) < 5 then -- 앞은 비워 둔다
				put(if k % 3 == 0 then "ThornBush" else "Fern", q, nil, rnd(0.8, 1.25))
			end
		end
		putFace("RootArch", p + f * 25, f, rnd(1.0, 1.2), camps, 5)
	end

	---------------------------------------------------------------- 큰 바위·통나무·그루터기·뿌리 아치·둔덕
	local function scatter(n: number, pad: number, gap: number, fn: (Vector3, number) -> ())
		local done, t = 0, 0
		while done < n and t < n * 8 do
			t += 1
			local p = anywhere(pad)
			if not inOpen(p, gap) then
				done += 1
				fn(p, done)
			end
		end
	end
	scatter(34, 10, 4, function(p, i)
		put(if i % 5 == 0 then "BoulderC" elseif i % 2 == 0 then "BoulderB" else "BoulderA", p, nil, rnd(0.8, 1.35), nil, nil, 4)
		put("PebblesA", p + V3(rnd(-6, 6), 0, rnd(-6, 6)), nil, rnd(0.8, 1.2))
	end)
	scatter(R.logs or 18, 12, 6, function(p)
		put("HollowLog", p, nil, rnd(0.95, 1.3), nil, nil, 4)
	end)
	scatter(R.stumps or 24, 10, 4, function(p)
		put("Stump", p, nil, rnd(0.8, 1.25), nil, nil, 2)
	end)
	scatter(R.arches or 9, 40, 12, function(p)
		put("RootArch", p, nil, rnd(0.9, 1.15), nil, nil, 5)
		table.insert(open, { pos = p, r = 9 })
	end)
	scatter(18, 10, 5, function(p)
		put("MossSlab", p, nil, rnd(0.9, 1.4), nil, nil, 3)
	end)
	scatter(26, 6, 3, function(p)
		put("GrassMound", p, nil, rnd(0.9, 1.5), nil, nil, 4)
	end)

	---------------------------------------------------------------- 바닥 풀: 나무 밑동 둘레 + 무더기로
	local COVER = { { "GrassLow", 0.34 }, { "TallGrass", 0.6 }, { "LeafScatter", 0.76 }, { "LeafPile", 0.84 }, { "Fern", 0.92 }, { "ThornBush", 1 } }
	local function cover(p: Vector3)
		local k = rng:NextNumber()
		for _, c in COVER do
			if k <= c[2] then
				put(c[1], p, nil, rnd(0.8, 1.35))
				return
			end
		end
	end
	for _, p in foot do
		for _ = 1, rng:NextInteger(0, 2) do
			local a = rnd(0, 6.28)
			cover(p + V3(math.cos(a), 0, math.sin(a)) * rnd(4, 7.5))
		end
		if rng:NextNumber() < 0.1 then
			put("Mushrooms", p + V3(rnd(-5, 5), 0, rnd(-5, 5)), nil, rnd(1, 1.6))
		end
	end
	for _ = 1, R.bushes do
		local c = anywhere(4)
		if flat(c, arrival) > R.arrivalRadius * 0.86 then
			local kind = rng:NextNumber()
			for _ = 1, rng:NextInteger(2, 4) do
				local q = c + V3(rnd(-6, 6), 0, rnd(-6, 6))
				if not inOpen(q, -8) or flat(q, arrival) < R.arrivalRadius + 8 then
					if kind < 0.42 then
						put(if rng:NextNumber() < 0.6 then "GrassLow" else "TallGrass", q, nil, rnd(0.8, 1.3))
					elseif kind < 0.72 then
						put("LeafScatter", q, nil, rnd(0.9, 1.5))
					else
						cover(q)
					end
				end
			end
		end
	end

	folder.Parent = Workspace
	local g = groundAt(arrival)
	return {
		dir = dir,
		folder = folder,
		arrival = g,
		start = CFrame.lookAt(g + V3(0, 3.5, 8), g + V3(0, 3.5, -10)), -- 돌아가는 포탈 바로 앞
		steles = steles,
		holes = holeList,
		hobSpots = hobList,
		real = rng:NextInteger(1, math.max(1, #steles)),
		groundAt = groundAt,
		edgeDist = edgeDist,
		inOpen = inOpen,
		rng = rng,
		made = Props.made - made0,
	}
end

return ForestGenerator
