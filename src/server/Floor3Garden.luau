-- 마녀의 오두막 꽃밭(12-25 새로 만듦, 시안 자리 5~7). 사용자 확정 「가」: 숲의 빛나는 나무에 손을 대면 따로 떨어진 이곳으로 온다(원작)
--   밖과 정반대로 따뜻한 낮. 집에 들어갈 수 있다. 서버가 켜질 때 한 번만 짓고, 열고 닫는 것은 Floor3Service
-- build(rng) → garden: folder · arrive(CFrame) · exit(돌아가는 빛나는 나무) · hearth(벽난로 불) · groundAt
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Floor3 = require(ReplicatedStorage.Shared.Config.Floor3)
local Props = require(script.Parent.Floor2Props)
local SolidGround = require(script.Parent.SolidGround)

local Garden = {}
local V3, rgb = Vector3.new, Color3.fromRGB
local M = Enum.Material
local TAU = math.pi * 2
local T = "F3G"

local function hidden(parent: Instance, cf: CFrame, size: Vector3): Part
	local p = Instance.new("Part")
	p.Name = "Block"
	p.Size, p.CFrame = size, cf
	p.Anchored, p.CanTouch, p.CastShadow, p.Transparency = true, false, false, 1
	p.Parent = parent
	Props.made += 1
	return p
end

function Garden.build(rng: Random)
	local O = Floor3.GARDEN.ORIGIN
	local R = Floor3.GARDEN.r -- 꽃밭 반경
	local terrain = Workspace.Terrain
	local function rnd(a: number, b: number): number
		return rng:NextNumber(a, b)
	end
	local old = Workspace:FindFirstChild("Floor3Garden")
	if old then
		old:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = "Floor3Garden"

	---------------------------------------------------------------- 땅: 가운데는 평평, 둘레는 숲이 우거진 둔덕(겉면 = 채운 높이 + 2)
	local HOUSE = V3(0, 0, -16)
	local K = 1.2 -- 집 크기
	local C, N = 4, 96
	local half = N * C / 2
	local function path(x: number, z: number): number -- 돌길 가운데에서 떨어진 거리
		if z < HOUSE.Z + 8 or z > 58 then
			return 99
		end
		return math.abs(x - 4.3 * math.clamp((40 - z) / 40, 0, 1) - math.sin(z * 0.12) * 1.8)
	end
	local ms, os = table.create(N), table.create(N)
	local ny = 16
	for i = 1, N do
		ms[i], os[i] = table.create(ny), table.create(ny)
		for k = 1, ny do
			ms[i][k], os[i][k] = table.create(N, M.Air), table.create(N, 0)
		end
		for j = 1, N do
			local x, z = (i - 0.5) * C - half, (j - 0.5) * C - half
			local d = math.sqrt(x * x + z * z)
			local flat = math.clamp((math.max(math.abs(x) - 17, math.abs(z - HOUSE.Z) - 15) - 2) / 10, 0, 1) * math.clamp((path(x, z) - 3) / 6, 0, 1)
			local h = 2 + (math.noise(x / 21, z / 21, 7.3) * 1.5 + 0.3) * flat + math.max(0, d - R - 4) ^ 1.25 * 0.16 * (1 + 0.5 * math.noise(x / 26, z / 26, 2.1))
			if math.abs(x) < 15 and math.abs(z - HOUSE.Z) < 13.6 then -- 집 밑은 살짝 낮게(마룻바닥 위로 흙이 솟지 않게)
				h = 1.2
			end
			local L = (math.min(h, 46) - 2 + 12) / 4
			local full = math.floor(L)
			local mat = if path(x, z) < 3.4 or (math.abs(x) < 14 and math.abs(z - HOUSE.Z) < 12) then M.Ground else M.LeafyGrass
			for k = 1, math.min(full, ny) do
				ms[i][k][j], os[i][k][j] = mat, 1
			end
			if full < ny and L - full > 0.01 then
				ms[i][full + 1][j], os[i][full + 1][j] = mat, L - full
			end
		end
	end
	local lo = O + V3(-half, -12, -half)
	terrain:WriteVoxels(Region3.new(lo, lo + V3(N * C, ny * 4, N * C)), 4, ms, os)
	SolidGround.under(O, N * C, N * C, O.Y - 12.2)
	for k = 0, 35 do
		local a, b = k / 36 * TAU, (k + 1) / 36 * TAU
		SolidGround.wall(folder, O + V3(math.cos(a), 0, math.sin(a)) * (R + 13), O + V3(math.cos(b), 0, math.sin(b)) * (R + 13), O.Y - 6, O.Y + 120)
	end
	task.wait()
	task.wait()
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Include
	rp.FilterDescendantsInstances = { terrain }
	local function groundAt(p: Vector3): Vector3
		local hit = Workspace:Raycast(V3(p.X, O.Y + 90, p.Z), V3(0, -120, 0), rp)
		return if hit then hit.Position else V3(p.X, O.Y + 2, p.Z)
	end
	local taken = { { HOUSE, 21 } }
	local function free(v: Vector3, r: number): boolean
		for _, t in taken do
			if (t[1] - v).Magnitude < t[2] + r then
				return false
			end
		end
		return path(v.X, v.Z) > r + 2.6
	end
	local function put(name: string, v: Vector3, o: any?): ({ BasePart }, CFrame)
		o = o or {}
		local g = if o.sit then Props.sit(groundAt, O + v, o.sit) else groundAt(O + v)
		g += V3(0, o.dy or 0, 0)
		local cf = if o.look then Props.face(g, o.look) else Props.yaw(g, rnd(0, TAU))
		if o.block then
			table.insert(taken, { v, o.block })
		end
		return Props.place(name, cf, folder, o.scale, o.tint, o), cf
	end

	---------------------------------------------------------------- 오두막: 문은 남쪽(+Z)
	local floor = O.Y + 2
	local base = CFrame.new(O.X + HOUSE.X, floor, O.Z + HOUSE.Z) * CFrame.Angles(0, math.pi, 0)
	for _, n in { "HouseFront", "HouseBack", "HouseRoof", "HouseInside", "HouseFloor" } do
		Props.place(n, base, folder, K)
	end
	-- 블렌더 자리(x 오른쪽, y 안쪽, z 위) → 집 안 자리
	local function at(x: number, y: number, z: number, turn: number?): CFrame
		return base * CFrame.new(-x * K, z * K, y * K) * CFrame.Angles(0, math.rad(turn or 0), 0)
	end
	Props.place("WitchDoor", at(0.85, -10.35, 0.1, 104), folder, K)
	local function wall(x0: number, x1: number, y0: number, y1: number, z0: number, z1: number)
		hidden(folder, at((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), V3(x1 - x0, z1 - z0, y1 - y0) * K)
	end
	wall(-12.4, 12.4, 9.6, 11.2, -1, 12)
	wall(-12.6, -11, -10.8, 10.8, -1, 24)
	wall(11, 12.6, -10.8, 10.8, -1, 24)
	wall(-12.4, 0.8, -11.2, -9.6, -1, 12)
	wall(6.4, 12.4, -11.2, -9.6, -1, 12)
	wall(0.8, 6.4, -11.2, -9.6, 8.7, 12)
	wall(-11.5, 11.5, -10.5, 10.5, -1, 0.16)
	for _, s in { -1, 1 } do -- 지붕
		local a, b = at(0, s * 12.6, 10.2).Position, at(0, 0, 24.4).Position
		hidden(folder, CFrame.lookAt((a + b) / 2, b), V3(27 * K, 1, (b - a).Magnitude))
	end
	Props.place("Hearth", at(-1.6, 7.0, 0), folder, K)
	local hearth = Props.fire(at(-1.6, 6.2, 1.5).Position, folder, "hearth", 1)
	Props.place("BookShelf", at(-10.0, 3.9, 0.1, 90), folder, K * 0.86)
	Props.place("PatchBed", at(7.7, 3.9, 0.1), folder, K)
	Props.place("RoundTable", at(-5.9, -5.0, 0.1, 14), folder, K * 0.86)
	Props.place("RoundRug", at(0.8, -2.6, 0.12), folder, K * 0.92)
	Props.place("HerbBeam", at(-3.6, -1.2, 11.2, 4), folder, K)
	Props.place("HerbBeam", at(5.4, -3.6, 11.2, -8), folder, K * 0.92)
	Props.gleam(at(6, 8.4, 6).Position, folder, rgb(140, 236, 150), 15, 0.8) -- 풀빛 창
	Props.gleam(at(0, -1, 10).Position, folder, rgb(255, 196, 130), 34, 0.55)

	---------------------------------------------------------------- 마당
	for z = -2, 56, 5.6 do -- 돌길
		local x = 4.3 * math.clamp((40 - z) / 40, 0, 1) + math.sin(z * 0.12) * 1.8
		local s = rnd(0.26, 0.36)
		put("FlatRock", V3(x + rnd(-0.6, 0.6), 0, z), { tint = T, scale = V3(s, 0.4, s), dy = -0.62 })
	end
	put("GardenWell", V3(-24, 0, 8), { look = V3(0.7, 0, 1), scale = 0.95, sit = 3, block = 7 })
	put("BenchApples", V3(24, 0, -4), { look = V3(-0.4, 0, 1), scale = 1, sit = 2, block = 5 })
	local gateZ = 37
	for _, s in { -1, 1 } do -- 울타리: 문에서 양옆으로 둥글게
		for k = 0, 4 do
			local a = math.pi / 2 - s * (0.235 + k * 0.232)
			local v = V3(math.cos(a), 0, math.sin(a)) * 41 - V3(0, 0, 3.6)
			put("GardenFence", v, { look = V3(math.cos(a), 0, math.sin(a)), scale = 1, sit = 2, block = 4.5 })
		end
	end
	put("GardenGate", V3(0.4, 0, gateZ), { look = V3(0, 0, 1), scale = 1, solid = false })
	table.insert(taken, { V3(0, 0, gateZ), 5 })
	-- 둘레 숲: 잎이 무성한 가시나무
	for ring = 0, 2 do
		local n = 15 + ring * 5
		for k = 1, n do
			local a = (k + ring * 0.5 + rnd(-0.2, 0.2)) / n * TAU
			local r = R + 5 + ring * 15 + rnd(-3, 4)
			local v = V3(math.cos(a), 0, math.sin(a)) * r
			if math.abs(v.X) > 9 or v.Z < 0 then
				local s = rnd(1.05, 1.45) + ring * 0.12
				put(({ "OldTree", "OldTreeB", "OldTree" })[k % 3 + 1], v, { tint = T, scale = V3(s, s * rnd(1, 1.2), s), sit = 3, solid = false })
				if ring == 0 then
					Props.trunk(groundAt(O + v), 2.7 * s, 16, folder)
				end
			end
		end
		task.wait()
	end
	-- 들꽃과 풀
	local function scatter(n: number, r1: number, gap: number, fn: (Vector3, number) -> ())
		local done, t = 0, 0
		while done < n and t < n * 12 do
			t += 1
			local a, d = rnd(0, TAU), math.sqrt(rng:NextNumber()) * r1
			local v = V3(math.cos(a) * d, 0, math.sin(a) * d)
			if free(v, gap) then
				done += 1
				fn(v, done)
			end
		end
	end
	scatter(20, 48, 2.6, function(v)
		put("FlowerA", v, { scale = rnd(0.9, 1.25), sit = 2, block = 2.4 })
	end)
	scatter(34, 54, 1.8, function(v)
		put("FlowerB", v, { scale = rnd(0.9, 1.3), block = 1.6 })
	end)
	scatter(60, 60, 0.6, function(v)
		put("FlowerC", v, { scale = rnd(0.9, 1.4) })
	end)
	scatter(150, 66, 0.2, function(v, i)
		put(if i % 4 == 0 then "TallGrass" elseif i % 9 == 0 then "Fern" else "GrassLow", v, { tint = T, scale = rnd(0.9, 1.4) })
	end)
	scatter(9, 58, 4, function(v)
		put("MossRock", v, { tint = T, scale = rnd(0.25, 0.5), sit = 2, block = 4 })
	end)
	folder.Parent = Workspace

	---------------------------------------------------------------- 돌아가는 나무
	local tv = V3(0, 0, 62)
	local g = groundAt(O + tv)
	for _, p in Props.place("LightTree", Props.face(g, V3(0, 0, -1)), folder, 0.9) do
		if p.Name == "LightTree.Glow" then -- 낮이라 밤 숲의 색 그대로면 하얗게 탐
			p.Color = rgb(128, 84, 206)
		end
	end
	local exit = Props.trunk(g, 3, 14, folder)
	exit.Name = "GardenExit"
	Props.gleam(g + V3(0, 9, -5), folder, rgb(196, 160, 255), 20, 0.6)
	local stand = groundAt(O + V3(0, 0, 50))
	return {
		folder = folder,
		groundAt = groundAt,
		exit = exit,
		hearth = hearth,
		arrive = CFrame.lookAt(stand + V3(0, 3.4, 0), stand + V3(2, 3.4, -20)),
	}
end

return Garden
