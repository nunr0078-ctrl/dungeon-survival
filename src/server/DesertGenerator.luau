-- 2층 바위사막 생성기 (원작 근거는 Config/Floor2.luau 머리말)
-- 모래 둔덕이 이어지는 사막에 검은 바위 언덕이 솟아 있고, 석조 잔해가 흩어져 있다.
-- 동쪽 끝으로 들어와 서쪽으로 가면 3층 포탈 비석. 가운데쯤 바위 없는 모래 바다에 샌드웜이 산다.
-- 돌려주는 land: start, arrival, steles, spots({pos, zone}), worms({pos}), sea({pos, r}), progress, groundAt, rng, folder
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Floor2 = require(ReplicatedStorage.Shared.Config.Floor2)

local DesertGenerator = {}
local terrain = Workspace.Terrain

local SAND = Enum.Material.Sand -- 다른 층과 겹치지 않는 재질(SetMaterialColor 는 맵 전체에 걸린다)
local BLACK_ROCK = Enum.Material.Limestone -- 검은 바위 언덕: 짐승의 소굴 검은 절벽과 같은 재질·색(색은 그쪽에서 정함)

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
		Color = Color3.fromRGB(82, 74, 64),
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
		stroke.Color = Color3.fromRGB(230, 206, 160)
		stroke.Thickness = 4
		stroke.Transparency = 0.4
		stroke.Parent = rune
		rune.Parent = gui
	end
	gui.Parent = stele
	stele.Parent = parent
	return stele
end

-- 석조 잔해: 모래에 반쯤 묻힌 벽 조각과 무너진 기둥(원작: 횃불에 그림자를 드리우는 석조 잔해)
local function buildRuin(rng: Random, center: Vector3, parent: Instance): number
	local model = Instance.new("Model")
	model.Name = "Ruin"
	local size = rng:NextNumber(12, 20)
	local base = CFrame.new(center) * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0)
	local stone = Color3.fromRGB(rng:NextInteger(104, 122), rng:NextInteger(88, 100), rng:NextInteger(66, 78))
	local sides = { { 0, -1 }, { 1, 0 }, { 0, 1 }, { -1, 0 } }
	local keep = rng:NextInteger(1, 2) + 1 -- 남은 벽 면 수(2~3)
	local start = rng:NextInteger(1, 4)
	for n = 0, keep - 1 do
		local sd = sides[(start + n - 1) % 4 + 1]
		local h = rng:NextNumber(3, 10)
		local along = Vector3.new(sd[2], 0, -sd[1])
		local mid = Vector3.new(sd[1], 0, sd[2]) * size / 2
		local len = size * rng:NextNumber(0.55, 1)
		local shift = rng:NextNumber(-0.2, 0.2) * size
		local xAligned = sd[1] == 0
		newPart({
			Name = "Wall",
			Size = if xAligned then Vector3.new(len, h, 1.8) else Vector3.new(1.8, h, len),
			CFrame = base * CFrame.new(mid + along * shift + Vector3.new(0, h / 2 - 1.2, 0)),
			Material = Enum.Material.Sandstone,
			Color = stone,
			CanCollide = true,
			Parent = model,
		})
	end
	for _ = 1, rng:NextInteger(1, 3) do -- 무너진 기둥
		local h = rng:NextNumber(5, 12)
		local d = rng:NextNumber(1.8, 2.8)
		local fallen = rng:NextNumber() < 0.5
		local off = Vector3.new(rng:NextNumber(-size, size) * 0.5, 0, rng:NextNumber(-size, size) * 0.5)
		newPart({
			Name = "Pillar",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(if fallen then h * 0.8 else h, d, d),
			CFrame = if fallen
				then base * CFrame.new(off + Vector3.new(0, d / 2 - 0.6, 0)) * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0)
				else base * CFrame.new(off + Vector3.new(0, h / 2 - 1, 0)) * CFrame.Angles(0, 0, math.pi / 2),
			Material = Enum.Material.Sandstone,
			Color = stone:Lerp(Color3.new(0, 0, 0), 0.1),
			CanCollide = true,
			Parent = model,
		})
	end
	model.Parent = parent
	return size
end

function DesertGenerator.generate(dir: string, seed: number)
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

	-- 서쪽(-X) 진행률: 0(동쪽 입구) ~ 1(서쪽 끝)
	local function progress(p: Vector3): number
		return math.clamp(((O.X + W / 2) - p.X) / W, 0, 1)
	end
	local function atProgress(t: number): number
		return (O.X + W / 2) - W * t
	end

	---------------------------------------------------------------- 땅·바깥 바위벽
	terrain:SetMaterialColor(SAND, Color3.fromRGB(122, 100, 72))
	terrain:FillBlock(CFrame.new(O + Vector3.new(0, 55, 0)), Vector3.new(W + 160, 120, L + 160), Enum.Material.Air)
	terrain:FillBlock(CFrame.new(O + Vector3.new(0, -6, 0)), Vector3.new(W + 160, 12, L + 160), SAND)
	local wallH = 80
	for _, side in {
		{ Vector3.new(0, 0, -(L / 2 + 25)), Vector3.new(W + 160, wallH, 50) },
		{ Vector3.new(0, 0, L / 2 + 25), Vector3.new(W + 160, wallH, 50) },
		{ Vector3.new(-(W / 2 + 25), 0, 0), Vector3.new(50, wallH, L + 160) },
		{ Vector3.new(W / 2 + 25, 0, 0), Vector3.new(50, wallH, L + 160) },
	} do
		terrain:FillBlock(CFrame.new(O + side[1] + Vector3.new(0, wallH / 2 - 6, 0)), side[2], Enum.Material.Rock)
	end

	-- 모래 바다(샌드웜 구역): 바위·잔해가 없는 평평하고 살짝 꺼진 모래밭
	local seaPos = Vector3.new(atProgress(R.sea.at), O.Y, O.Z + rng:NextNumber(-L * 0.18, L * 0.18))
	local seaR = R.sea.radius

	-- 모래 둔덕: 공 몇 개를 한 줄로 이어 길쭉한 언덕(바람 방향으로 눕힘)
	for _ = 1, 70 do
		local p = O + Vector3.new(rng:NextNumber(-W / 2, W / 2), 0, rng:NextNumber(-L / 2, L / 2))
		if flat(p, seaPos) > seaR + 20 then
			local r = rng:NextNumber(10, 22)
			local dirV = Vector3.new(rng:NextNumber(-0.4, 0.4), 0, 1).Unit
			for k = -2, 2 do
				local c = p + dirV * k * r * 0.7
				terrain:FillBall(c + Vector3.new(0, -r * 0.78 + rng:NextNumber(-1, 1), 0), r * (1 - math.abs(k) * 0.12), SAND)
			end
		end
	end
	task.wait()

	---------------------------------------------------------------- 입구·출구
	local groundParams = RaycastParams.new()
	groundParams.FilterType = Enum.RaycastFilterType.Include
	groundParams.FilterDescendantsInstances = { terrain }
	local function groundAt(p: Vector3): Vector3
		local hit = Workspace:Raycast(Vector3.new(p.X, O.Y + 60, p.Z), Vector3.new(0, -90, 0), groundParams)
		return if hit then hit.Position else Vector3.new(p.X, O.Y, p.Z)
	end
	local arrival = Vector3.new(O.X + W / 2 - 30, O.Y, O.Z)
	local exitXZ = Vector3.new(O.X - W / 2 + 30, O.Y, O.Z + rng:NextNumber(-L * 0.3, L * 0.3))
	-- 입구·출구·모래 바다는 평평하게
	for _, flatSpot in { { arrival, 28 }, { exitXZ, 20 } } do
		local c, r = flatSpot[1], flatSpot[2]
		terrain:FillCylinder(CFrame.new(c + Vector3.new(0, 20, 0)), 40, r, Enum.Material.Air)
		terrain:FillCylinder(CFrame.new(c + Vector3.new(0, -3, 0)), 6, r, SAND)
	end
	terrain:FillCylinder(CFrame.new(seaPos + Vector3.new(0, 20, 0)), 42, seaR, Enum.Material.Air)
	terrain:FillCylinder(CFrame.new(seaPos + Vector3.new(0, -4, 0)), 6, seaR, SAND)
	for _ = 1, 14 do -- 모래 바다의 잔물결 같은 낮은 둔덕
		local a, d = rng:NextNumber(0, math.pi * 2), rng:NextNumber(0, seaR - 12)
		local p = seaPos + Vector3.new(math.cos(a) * d, 0, math.sin(a) * d)
		terrain:FillBall(p + Vector3.new(0, -8.6, 0), rng:NextNumber(8, 12), SAND)
	end

	local blocked = { { pos = arrival, r = 30 }, { pos = exitXZ, r = 22 }, { pos = seaPos, r = seaR + 6 } }
	local function isFree(p: Vector3, pad: number): boolean
		for _, b in blocked do
			if flat(b.pos, p) < b.r + pad then
				return false
			end
		end
		return true
	end

	---------------------------------------------------------------- 검은 바위 언덕
	local made, tries = 0, 0
	while made < R.rocks and tries < 1500 do
		tries += 1
		local p = O + Vector3.new(rng:NextNumber(-W / 2 + 20, W / 2 - 20), 0, rng:NextNumber(-L / 2 + 20, L / 2 - 20))
		local size = rng:NextNumber(10, 22)
		if isFree(p, size + 8) then
			local h = rng:NextNumber(0.4, 1.4)
			for _ = 1, rng:NextInteger(3, 6) do
				local off = Vector3.new(rng:NextNumber(-size, size) * 0.6, 0, rng:NextNumber(-size, size) * 0.6)
				local r = size * rng:NextNumber(0.45, 0.8)
				terrain:FillBall(p + off + Vector3.new(0, r * (h - 0.6), 0), r, BLACK_ROCK)
			end
			table.insert(blocked, { pos = p, r = size * 1.2 })
			made += 1
		end
	end
	task.wait()

	---------------------------------------------------------------- 석조 잔해
	local placed = 0
	tries = 0
	while placed < R.ruins and tries < 1500 do
		tries += 1
		local p = O + Vector3.new(rng:NextNumber(-W / 2 + 20, W / 2 - 20), 0, rng:NextNumber(-L / 2 + 20, L / 2 - 20))
		if isFree(p, 14) then
			local g = groundAt(p)
			local size = buildRuin(rng, g, ruinsFolder)
			table.insert(blocked, { pos = g, r = size * 0.75 })
			placed += 1
		end
	end

	---------------------------------------------------------------- 몬스터 자리(구역별)·샌드웜
	local spots = {}
	for zi, z in R.zones do
		local n, t = 0, 0
		while n < z.spots and t < 800 do
			t += 1
			local p = Vector3.new(atProgress(rng:NextNumber(z.from, z.to)), O.Y, O.Z + rng:NextNumber(-L / 2 + 25, L / 2 - 25))
			local ok = isFree(p, 6)
			for _, s in spots do
				if flat(s.pos, p) < 42 then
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
	local worms = {}
	for k = 1, R.worms do
		local a = (k / R.worms) * math.pi * 2 + rng:NextNumber(-0.3, 0.3)
		local d = rng:NextNumber(seaR * 0.25, seaR * 0.75)
		table.insert(worms, { pos = groundAt(seaPos + Vector3.new(math.cos(a) * d, 0, math.sin(a) * d)) })
	end

	local exitPos = groundAt(exitXZ)
	local steleCf = CFrame.lookAt(exitPos, exitPos + Vector3.new(10, 0, 0)) -- 동쪽(들어오는 쪽)을 본다
	local steles = { { part = buildStele(steleCf, folder) } }
	local arrivalG = groundAt(arrival)

	folder.Parent = Workspace
	return {
		dir = dir,
		folder = folder,
		arrival = arrivalG,
		-- 돌아가는 포탈이 화면을 가리지 않게 포탈 뒤(동쪽)에 서서 포탈 너머(서쪽)를 본다
		start = CFrame.lookAt(arrivalG + Vector3.new(9, 3.5, 0), arrivalG + Vector3.new(-20, 3.5, 0)),
		steles = steles,
		real = 1,
		spots = spots,
		worms = worms,
		sea = { pos = groundAt(seaPos), r = seaR },
		progress = progress,
		groundAt = groundAt,
		rng = rng,
	}
end

return DesertGenerator
