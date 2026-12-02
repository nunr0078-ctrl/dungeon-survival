-- 2층 망자의 땅 생성기 (원작 근거는 Config/Floor2.luau 머리말)
-- 트인 황무지: 남쪽은 질척한 검은 흙, 북쪽으로 갈수록 단단한 돌바닥. 벽이 남은 석조 건물 잔해와 부러진 기둥.
-- 남쪽 끝으로 들어와 북쪽으로만 가면 3층 포탈 비석(원작: 2층에서 3층 가기 가장 쉬운 길).
-- 돌려주는 land: start, arrival, steles, spots({pos, zone}), banshees({pos}), rats({pos}), groundAt, rng, folder
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Floor2 = require(ReplicatedStorage.Shared.Config.Floor2)

local WastelandGenerator = {}
local terrain = Workspace.Terrain

local MUD = Enum.Material.Asphalt -- 질척한 검은 흙(색을 검게 바꿔 씀, 다른 층과 겹치지 않는 재질)
local STONE = Enum.Material.Pavement -- 단단한 돌바닥

local function newPart(props): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in props do
		(p :: any)[k] = v
	end
	return p
end

local function flat(a: Vector3, b: Vector3): number
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end

local function buildStele(cf: CFrame, parent: Instance): BasePart
	local stele = newPart({
		Name = "PortalStele_1",
		Size = Vector3.new(4, 10, 1.4),
		CFrame = cf * CFrame.new(0, 5, 0),
		Material = Enum.Material.Slate,
		Color = Color3.fromRGB(70, 74, 82),
		CanCollide = true,
		CanQuery = true,
	})
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Runes"
	gui.Face = Enum.NormalId.Front
	gui.LightInfluence = 0
	gui.Brightness = 1
	gui.PixelsPerStud = 30
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	for n = 0, 2 do
		local rune = Instance.new("Frame")
		rune.AnchorPoint = Vector2.new(0.5, 0.5)
		rune.Position = UDim2.fromScale(0.5, 0.25 + n * 0.25)
		rune.Size = UDim2.fromOffset(34, 34)
		rune.Rotation = 45
		rune.BackgroundTransparency = 1
		local stroke = Instance.new("UIStroke")
		stroke.Color = Color3.fromRGB(190, 200, 220)
		stroke.Thickness = 4
		stroke.Transparency = 0.4
		stroke.Parent = rune
		rune.Parent = gui
	end
	gui.Parent = stele
	stele.Parent = parent
	return stele
end

-- 석조 건물 잔해: 벽 2~3면이 무너진 높이로 남은 방(문 자리 하나), 바닥 돌판 몇 장
local function buildRuin(rng: Random, center: Vector3, parent: Instance)
	local model = Instance.new("Model")
	model.Name = "Ruin"
	local size = rng:NextNumber(14, 22)
	local yaw = CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0)
	local base = CFrame.new(center) * yaw
	local stone = Color3.fromRGB(rng:NextInteger(62, 76), rng:NextInteger(60, 70), rng:NextInteger(62, 72))
	local sides = { { 0, -1 }, { 1, 0 }, { 0, 1 }, { -1, 0 } }
	local skip = rng:NextInteger(1, 4) -- 완전히 무너진 면
	for k, sd in sides do
		if k ~= skip then
			local h = rng:NextNumber(4, 11)
			local along = Vector3.new(sd[2], 0, -sd[1]) -- 벽 방향
			local mid = Vector3.new(sd[1], 0, sd[2]) * size / 2
			-- 문 자리: 벽 하나는 가운데가 뚫림
			local door = k == (skip % 4) + 1
			local pieces = if door then { { -0.32, 0.36 }, { 0.32, 0.36 } } else { { 0, 1 } }
			for _, pc in pieces do
				local len = size * pc[2]
				local ph = h * rng:NextNumber(0.6, 1)
				local xAligned = sd[1] == 0 -- 남·북 면은 X 방향으로 길다
				newPart({
					Name = "Wall",
					Size = if xAligned then Vector3.new(len, ph, 1.6) else Vector3.new(1.6, ph, len),
					CFrame = base * CFrame.new(mid + along * size * pc[1] + Vector3.new(0, ph / 2 - 0.5, 0)),
					Material = Enum.Material.Cobblestone,
					Color = stone,
					CanCollide = true,
					Parent = model,
				})
			end
		end
	end
	for _ = 1, rng:NextInteger(2, 5) do
		newPart({
			Name = "Rubble",
			Size = Vector3.new(rng:NextNumber(1.5, 3.5), rng:NextNumber(0.8, 2), rng:NextNumber(1.5, 3)),
			CFrame = base * CFrame.new(rng:NextNumber(-size, size) * 0.6, 0.4, rng:NextNumber(-size, size) * 0.6) * CFrame.Angles(rng:NextNumber(-0.4, 0.4), rng:NextNumber(0, 6), rng:NextNumber(-0.4, 0.4)),
			Material = Enum.Material.Slate,
			Color = stone:Lerp(Color3.new(0, 0, 0), 0.2),
			CanCollide = true,
			Parent = model,
		})
	end
	model.Parent = parent
	return size
end

local function buildPillar(rng: Random, pos: Vector3, parent: Instance)
	local fallen = rng:NextNumber() < 0.4
	local h = rng:NextNumber(5, 16)
	local d = rng:NextNumber(2, 3.2)
	newPart({
		Name = "Pillar",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(if fallen then h * 0.8 else h, d, d),
		CFrame = if fallen
			then CFrame.new(pos + Vector3.new(0, d / 2 - 0.3, 0)) * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0)
			else CFrame.new(pos + Vector3.new(0, h / 2 - 0.5, 0)) * CFrame.Angles(0, 0, math.pi / 2),
		Material = Enum.Material.Limestone,
		Color = Color3.fromRGB(86, 84, 82),
		CanCollide = true,
		Parent = parent,
	})
end

function WastelandGenerator.generate(dir: string, seed: number)
	local R = Floor2.REGIONS[dir]
	local O = R.origin
	local W, L = R.width, R.length
	local rng = Random.new(seed)

	local old = Workspace:FindFirstChild("Floor2_" .. dir)
	if old then
		old:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = "Floor2_" .. dir
	local ruinsFolder = Instance.new("Folder")
	ruinsFolder.Name = "Ruins"
	ruinsFolder.Parent = folder

	-- 북쪽(-Z) 진행률 0(남쪽 입구) ~ 1(북쪽 끝)
	local function progress(p: Vector3): number
		return math.clamp(((O.Z + L / 2) - p.Z) / L, 0, 1)
	end

	---------------------------------------------------------------- 땅·바깥 바위벽
	terrain:SetMaterialColor(MUD, Color3.fromRGB(26, 23, 22))
	terrain:SetMaterialColor(STONE, Color3.fromRGB(70, 70, 72))
	terrain:FillBlock(CFrame.new(O + Vector3.new(0, 50, 0)), Vector3.new(W + 160, 110, L + 160), Enum.Material.Air)
	local stoneZ = (O.Z + L / 2) - L * R.stoneFrom -- 이보다 북쪽(작은 Z)은 돌바닥
	local southLen = (O.Z + L / 2 + 80) - stoneZ
	terrain:FillBlock(CFrame.new(Vector3.new(O.X, O.Y - 6, stoneZ + southLen / 2)), Vector3.new(W + 160, 12, southLen), MUD)
	local northLen = stoneZ - (O.Z - L / 2 - 80)
	terrain:FillBlock(CFrame.new(Vector3.new(O.X, O.Y - 6, stoneZ - northLen / 2)), Vector3.new(W + 160, 12, northLen), STONE)
	-- 경계가 칼같지 않게: 흙과 돌이 섞이는 띠
	for _ = 1, 40 do
		local p = Vector3.new(O.X + rng:NextNumber(-W / 2, W / 2), O.Y - 3, stoneZ + rng:NextNumber(-40, 40))
		terrain:FillBall(p, rng:NextNumber(6, 12), if rng:NextNumber() < 0.5 then MUD else STONE)
	end
	local wallH = 70
	for _, side in {
		{ Vector3.new(0, 0, -(L / 2 + 25)), Vector3.new(W + 160, wallH, 50) },
		{ Vector3.new(0, 0, L / 2 + 25), Vector3.new(W + 160, wallH, 50) },
		{ Vector3.new(-(W / 2 + 25), 0, 0), Vector3.new(50, wallH, L + 160) },
		{ Vector3.new(W / 2 + 25, 0, 0), Vector3.new(50, wallH, L + 160) },
	} do
		terrain:FillBlock(CFrame.new(O + side[1] + Vector3.new(0, wallH / 2 - 6, 0)), side[2], Enum.Material.Rock)
	end
	-- 낮은 둔덕·움푹한 곳(질척한 땅)
	for _ = 1, 60 do
		local p = O + Vector3.new(rng:NextNumber(-W / 2, W / 2), 0, rng:NextNumber(-L / 2, L / 2))
		local r = rng:NextNumber(8, 18)
		local mat = if p.Z > stoneZ then MUD else STONE
		terrain:FillBall(p + Vector3.new(0, -r * 0.82, 0), r, mat)
	end
	task.wait()

	local groundParams = RaycastParams.new()
	groundParams.FilterType = Enum.RaycastFilterType.Include
	groundParams.FilterDescendantsInstances = { terrain }
	local function groundAt(p: Vector3): Vector3
		local hit = Workspace:Raycast(Vector3.new(p.X, O.Y + 30, p.Z), Vector3.new(0, -60, 0), groundParams)
		return if hit then hit.Position else Vector3.new(p.X, O.Y, p.Z)
	end

	---------------------------------------------------------------- 입구·출구
	local arrival = groundAt(Vector3.new(O.X, O.Y, O.Z + L / 2 - 30))
	local exitPos = groundAt(Vector3.new(O.X + rng:NextNumber(-W * 0.3, W * 0.3), O.Y, O.Z - L / 2 + 30))
	local blocked = { { pos = arrival, r = 30 }, { pos = exitPos, r = 22 } }
	local function isFree(p: Vector3, pad: number): boolean
		for _, b in blocked do
			if flat(b.pos, p) < b.r + pad then
				return false
			end
		end
		return true
	end

	---------------------------------------------------------------- 석조 잔해·기둥
	local placed = 0
	local tries = 0
	while placed < R.ruins and tries < 2000 do
		tries += 1
		local p = O + Vector3.new(rng:NextNumber(-W / 2 + 20, W / 2 - 20), 0, rng:NextNumber(-L / 2 + 40, L / 2 - 40))
		if isFree(p, 18) then
			local g = groundAt(p)
			local size = buildRuin(rng, g, ruinsFolder)
			table.insert(blocked, { pos = g, r = size * 0.75 })
			placed += 1
		end
	end
	for _ = 1, R.pillars do
		local p = O + Vector3.new(rng:NextNumber(-W / 2 + 10, W / 2 - 10), 0, rng:NextNumber(-L / 2 + 20, L / 2 - 20))
		if isFree(p, 4) then
			buildPillar(rng, groundAt(p), ruinsFolder)
		end
	end

	---------------------------------------------------------------- 몬스터 자리(구역별), 밴시, 해골쥐
	local spots = {}
	for zi, z in R.zones do
		local n, t = 0, 0
		while n < z.spots and t < 600 do
			t += 1
			local zz = (O.Z + L / 2) - L * rng:NextNumber(z.from, z.to)
			local p = Vector3.new(O.X + rng:NextNumber(-W / 2 + 25, W / 2 - 25), O.Y, zz)
			local ok = isFree(p, 6)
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
		local p = O + Vector3.new(rng:NextNumber(-W / 2 + 20, W / 2 - 20), 0, rng:NextNumber(-L * 0.35, L * 0.3))
		table.insert(banshees, { pos = groundAt(p) })
	end
	for _ = 1, R.skullRats do
		local p = O + Vector3.new(rng:NextNumber(-W / 2 + 15, W / 2 - 15), 0, rng:NextNumber(-L / 2 + 30, L / 2 - 50))
		if isFree(p, 2) then
			table.insert(rats, { pos = groundAt(p) })
		end
	end

	local steleCf = CFrame.lookAt(exitPos, Vector3.new(exitPos.X, exitPos.Y, exitPos.Z + 10)) -- 남쪽(들어오는 쪽)을 본다
	local steles = { { part = buildStele(steleCf, folder) } }

	folder.Parent = Workspace
	return {
		dir = dir,
		folder = folder,
		arrival = arrival,
		start = CFrame.lookAt(arrival + Vector3.new(0, 3.5, 9), arrival + Vector3.new(0, 3.5, -20)), -- 포탈 뒤에서 북쪽을 본다(포탈이 화면을 가리지 않게)
		steles = steles,
		real = 1,
		spots = spots,
		banshees = banshees,
		rats = rats,
		progress = progress,
		groundAt = groundAt,
		rng = rng,
	}
end

return WastelandGenerator
