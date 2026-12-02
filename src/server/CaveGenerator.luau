-- 1층 수정동굴 생성기. 서버가 열릴 때(= 한 판마다) 새 시드로 지형을 만든다. (원작: 들어갈 때마다 지형이 바뀜)
-- 지형(Terrain)으로 바위를 채운 뒤 미로 모양으로 통로를 파고, 벽·천장에 수정을 박는다.
-- 돌려주는 cave 객체: 칸 그래프(몬스터 길찾기), 안전지대 판정, 포탈·고정 장소 위치.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local UITheme = require(ReplicatedStorage.Shared.Config.UITheme)
local Floor1 = require(ReplicatedStorage.Shared.Config.Floor1)

local CaveGenerator = {}

local terrain = Workspace.Terrain
local N = Floor1.GRID
local CELL = Floor1.CELL
local C = (N + 1) / 2 -- 가운데 칸 번호
local O = Floor1.ORIGIN

local function key(i: number, j: number): number
	return i * 100 + j
end

local function ringOf(i: number, j: number): number
	return math.max(math.abs(i - C), math.abs(j - C))
end

-- 북 = -Z(j 작음), 남 = +Z, 동 = +X(i 큼), 서 = -X
local function dirOf(i: number, j: number): string
	local di, dj = i - C, j - C
	if math.abs(di) >= math.abs(dj) then
		return if di > 0 then "E" else "W"
	end
	return if dj < 0 then "N" else "S"
end

local DIR_VEC = {
	N = Vector3.new(0, 0, -1),
	S = Vector3.new(0, 0, 1),
	E = Vector3.new(1, 0, 0),
	W = Vector3.new(-1, 0, 0),
}

---------------------------------------------------------------- 지형 파기 도구
local function carveSegment(a: Vector3, b: Vector3, w: number, h: number)
	local flat = Vector3.new(b.X - a.X, 0, b.Z - a.Z)
	local len = flat.Magnitude
	if len < 0.5 then
		return
	end
	local mid = Vector3.new((a.X + b.X) / 2, O.Y + h / 2, (a.Z + b.Z) / 2)
	local cf = CFrame.lookAt(mid, mid + flat)
	terrain:FillBlock(cf, Vector3.new(w, h, len + w * 0.5), Enum.Material.Air)
	-- 둥근 천장: 통로를 따라 공을 판다 (바닥은 건드리지 않는 높이)
	local r = math.min(w * 0.55, h * 0.6 - 0.5)
	local steps = math.max(1, math.floor(len / 7))
	for s = 0, steps do
		local p = a:Lerp(b, s / steps)
		terrain:FillBall(Vector3.new(p.X, O.Y + h * 0.62, p.Z), r, Enum.Material.Air)
	end
end

local function carveRoom(center: Vector3, radius: number, h: number)
	terrain:FillCylinder(CFrame.new(center.X, O.Y + h / 2, center.Z), h, radius, Enum.Material.Air)
	terrain:FillCylinder(CFrame.new(center.X, O.Y + h / 2 + 2, center.Z), h + 4, radius * 0.75, Enum.Material.Air)
end

---------------------------------------------------------------- 수정
local function newPart(props): BasePart
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in props do
		(p :: any)[k] = v
	end
	return p
end

-- 벽 표면(base, 법선 normal)에 수정 무더기를 박는다
local function crystalCluster(rng: Random, base: Vector3, normal: Vector3, parent: Instance, list: { BasePart }, big: boolean?)
	local count = rng:NextInteger(3, 5)
	local scale = if big then 1.8 else 1
	-- 수정의 Y축이 벽에서 튀어나오는 방향(normal)을 향하게
	local up = CFrame.lookAt(base, base + normal) * CFrame.Angles(-math.pi / 2, 0, 0)
	for n = 1, count do
		local length = rng:NextNumber(1.4, 3.4) * scale * (if n == 1 then 1.3 else 1)
		local thick = rng:NextNumber(0.45, 0.95) * scale
		local tilt = CFrame.Angles(rng:NextNumber(-0.45, 0.45), rng:NextNumber(0, math.pi * 2), rng:NextNumber(-0.45, 0.45))
		local offset = Vector3.new(rng:NextNumber(-1, 1), 0, rng:NextNumber(-1, 1)) * scale
		local cf = up * CFrame.new(offset) * tilt * CFrame.new(0, length * 0.3, 0)
		-- 은은하게: 대부분 반투명 유리, 일부만 스스로 빛나는 수정 (네온은 진한 보라라야 하얗게 번지지 않는다)
		local glow = rng:NextNumber() < 0.35
		local part = newPart({
			Name = "Crystal",
			Size = Vector3.new(thick, length, thick),
			CFrame = cf,
			Material = if glow then Enum.Material.Neon else Enum.Material.Glass,
			Color = if glow then Floor1.CRYSTAL_COLORS[rng:NextInteger(1, #Floor1.CRYSTAL_COLORS)] else Floor1.CLEAR_CRYSTAL,
			Transparency = if glow then 0.1 else 0.2,
		})
		part:SetAttribute("BaseColor", part.Color)
		part.Parent = parent
		table.insert(list, part)
	end
end

local WALL_PARAMS = RaycastParams.new()
WALL_PARAMS.FilterType = Enum.RaycastFilterType.Include
WALL_PARAMS.FilterDescendantsInstances = { terrain }

-- 통로 안 한 점에서 무작위 방향으로 쏴서 벽·천장에 수정을 박는다
local function scatterCrystals(rng: Random, from: Vector3, tries: number, parent: Instance, list: { BasePart }): (BasePart?, Vector3?)
	local first: BasePart? = nil
	local lightAt: Vector3? = nil
	for _ = 1, tries do
		local a = rng:NextNumber(0, math.pi * 2)
		local dir = Vector3.new(math.cos(a), rng:NextNumber(-0.1, 0.9), math.sin(a)).Unit
		local hit = Workspace:Raycast(from, dir * 30, WALL_PARAMS)
		if hit and hit.Material ~= Enum.Material.Water and hit.Normal.Y < 0.6 then
			local before = #list
			crystalCluster(rng, hit.Position - hit.Normal * 0.6, hit.Normal, parent, list)
			if not first and #list > before then
				first = list[before + 1]
				lightAt = hit.Position + hit.Normal * 3 -- 빛은 벽에서 조금 떨어진 곳에 둔다 (벽 속이면 가려짐)
			end
		end
	end
	return first, lightAt
end

local function addLight(part: BasePart, range: number, brightness: number, lights: { PointLight }, at: Vector3?)
	local light = Instance.new("PointLight")
	light.Color = Floor1.LIGHT_COLOR
	light.Range = range
	light.Brightness = brightness
	light.Shadows = false
	if at then
		local att = Instance.new("Attachment")
		att.Parent = part
		att.WorldPosition = at
		light.Parent = att
	else
		light.Parent = part
	end
	light:SetAttribute("BaseColor", light.Color)
	table.insert(lights, light)
end

---------------------------------------------------------------- 큰 구조물
local function buildMonument(parent: Instance)
	local model = Instance.new("Model")
	model.Name = "대현자의 기념비"
	local stone = Color3.fromRGB(70, 66, 82)
	newPart({ Name = "Base", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.2, 16, 16),
		CFrame = CFrame.new(O + Vector3.new(0, 0.6, 0)) * CFrame.Angles(0, 0, math.pi / 2),
		Material = Enum.Material.Slate, Color = stone, CanCollide = true, Parent = model })
	newPart({ Name = "Step", Size = Vector3.new(7, 1.2, 7), CFrame = CFrame.new(O + Vector3.new(0, 1.8, 0)),
		Material = Enum.Material.Slate, Color = stone, CanCollide = true, Parent = model })
	local obelisk = newPart({ Name = "Obelisk", Size = Vector3.new(4, 18, 4), CFrame = CFrame.new(O + Vector3.new(0, 11.4, 0)),
		Material = Enum.Material.Slate, Color = Color3.fromRGB(78, 74, 92), CanCollide = true, Parent = model })
	newPart({ Name = "Cap", Size = Vector3.new(2.6, 2.4, 2.6), CFrame = CFrame.new(O + Vector3.new(0, 21.6, 0)) * CFrame.Angles(0, math.pi / 4, 0),
		Material = Enum.Material.Slate, Color = stone, CanCollide = true, Parent = model })
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back, Enum.NormalId.Left, Enum.NormalId.Right } do
		local gui = Instance.new("SurfaceGui")
		gui.Face = face
		gui.LightInfluence = 0
		gui.Brightness = 1.4
		gui.PixelsPerStud = 40
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		local label = Instance.new("TextLabel")
		label.BackgroundTransparency = 1
		label.Size = UDim2.fromScale(1, 0.5)
		label.Position = UDim2.fromScale(0, 0.18)
		label.FontFace = UITheme.Heavy
		label.TextScaled = true
		label.TextColor3 = Color3.fromRGB(190, 170, 255)
		label.TextTransparency = 0.35
		label.Text = "최후의\n대현자\n그 위대한\n첫걸음을\n기리며"
		label.Parent = gui
		gui.Parent = obelisk
	end
	local glow = Instance.new("PointLight")
	glow.Color = Color3.fromRGB(200, 190, 255)
	glow.Range = 14
	glow.Brightness = 0.35
	glow.Parent = obelisk
	model.Parent = parent
	return model
end

local function buildStele(cf: CFrame, parent: Instance, dir: string): BasePart
	local stele = newPart({
		Name = "PortalStele_" .. dir,
		Size = Vector3.new(4, 10, 1.4),
		CFrame = cf * CFrame.new(0, 5, 0),
		Material = Enum.Material.Slate,
		Color = Color3.fromRGB(62, 58, 74),
		CanCollide = true,
		CanQuery = true,
	})
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.LightInfluence = 0
	gui.Brightness = 1
	gui.PixelsPerStud = 30
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	-- 어둠 속에서 희미하게만 보이는 문양 (마름모 세 개)
	for n = 0, 2 do
		local rune = Instance.new("Frame")
		rune.AnchorPoint = Vector2.new(0.5, 0.5)
		rune.Position = UDim2.fromScale(0.5, 0.25 + n * 0.25)
		rune.Size = UDim2.fromOffset(34, 34)
		rune.Rotation = 45
		rune.BackgroundTransparency = 1
		local stroke = Instance.new("UIStroke")
		stroke.Color = Color3.fromRGB(170, 150, 255)
		stroke.Thickness = 4
		stroke.Transparency = 0.45
		stroke.Parent = rune
		rune.Parent = gui
	end
	gui.Parent = stele
	stele:SetAttribute("Direction", dir)
	stele.Parent = parent
	return stele
end

---------------------------------------------------------------- 생성
function CaveGenerator.generate(seed: number)
	local rng = Random.new(seed)
	local half = Floor1.halfSize()

	local old = Workspace:FindFirstChild("Floor1")
	if old then
		old:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = "Floor1"
	local crystalFolder = Instance.new("Folder")
	crystalFolder.Name = "Crystals"
	crystalFolder.Parent = folder

	-- 1) 지우고 바위로 채운다: 바닥 = 판암, 벽 = 현무암(보랏빛 회색)
	terrain:SetMaterialColor(Enum.Material.Basalt, Color3.fromRGB(56, 50, 70))
	terrain:SetMaterialColor(Enum.Material.Slate, Color3.fromRGB(64, 58, 76))
	terrain:SetMaterialColor(Enum.Material.Rock, Color3.fromRGB(88, 82, 96))
	terrain:SetMaterialColor(Enum.Material.LeafyGrass, Color3.fromRGB(70, 104, 58))
	terrain:FillBlock(CFrame.new(O + Vector3.new(0, 20, 0)), Vector3.new(half * 2 + 64, 120, half * 2 + 64), Enum.Material.Air)
	terrain:FillBlock(CFrame.new(O + Vector3.new(0, -Floor1.FLOOR_DEPTH / 2, 0)), Vector3.new(half * 2, Floor1.FLOOR_DEPTH, half * 2), Enum.Material.Slate)
	terrain:FillBlock(CFrame.new(O + Vector3.new(0, Floor1.WALL_TOP / 2, 0)), Vector3.new(half * 2, Floor1.WALL_TOP, half * 2), Enum.Material.Basalt)

	-- 2) 칸 만들기
	local cells = {}
	local center = { key = 0, i = C, j = C, ring = 0, dir = "C", pos = Vector3.new(O.X, O.Y, O.Z), links = {}, isCenter = true }
	cells[0] = center
	for i = 1, N do
		for j = 1, N do
			local ring = ringOf(i, j)
			if ring >= Floor1.RING_CENTER then
				local jitter = Vector3.new(rng:NextNumber(-1, 1), 0, rng:NextNumber(-1, 1)) * Floor1.JITTER
				local pos = O + Vector3.new((i - C) * CELL, 0, (j - C) * CELL) + jitter
				cells[key(i, j)] = { key = key(i, j), i = i, j = j, ring = ring, dir = dirOf(i, j), pos = pos, links = {} }
			end
		end
	end

	local function neighbors(cell)
		local list = {}
		for _, d in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
			local nb = cells[key(cell.i + d[1], cell.j + d[2])]
			if nb and not nb.isCenter then
				table.insert(list, nb)
			end
		end
		return list
	end

	local edges = {}
	local function link(a, b)
		if a.links[b.key] then
			return
		end
		local edge = { a = a, b = b }
		a.links[b.key] = edge
		b.links[a.key] = edge
		table.insert(edges, edge)
	end

	-- 3) 미로: 무작위 깊이 우선 탐색(막다른 길이 많이 생긴다)
	local visited = {}
	local startCell = cells[key(C, C - 2)]
	local stack = { startCell }
	visited[startCell.key] = true
	while #stack > 0 do
		local cur = stack[#stack]
		local options = {}
		for _, nb in neighbors(cur) do
			if not visited[nb.key] then
				table.insert(options, nb)
			end
		end
		if #options == 0 then
			table.remove(stack)
		else
			local nb = options[rng:NextInteger(1, #options)]
			visited[nb.key] = true
			link(cur, nb)
			table.insert(stack, nb)
		end
	end
	-- 샛길 조금
	for k, cell in cells do
		if k ~= 0 then
			for _, nb in neighbors(cell) do
				if nb.key > cell.key and not cell.links[nb.key] and rng:NextNumber() < Floor1.EXTRA_LOOP then
					link(cell, nb)
				end
			end
		end
	end
	-- 가운데 공동은 동서남북 네 갈래로 이어진다
	for _, ij in { { C, C - 2 }, { C + 2, C }, { C, C + 2 }, { C - 2, C } } do
		link(center, cells[key(ij[1], ij[2])])
	end

	-- 4) 고정 장소 칸 고르기 (중심부~방위 구역, 서로 다른 칸)
	local used = {}
	local function pickCell(filter)
		local candidates = {}
		for k, cell in cells do
			if k ~= 0 and not used[k] and filter(cell) then
				table.insert(candidates, cell)
			end
		end
		if #candidates == 0 then
			return nil
		end
		local cell = candidates[rng:NextInteger(1, #candidates)]
		used[cell.key] = true
		return cell
	end
	local function linkCount(cell)
		local n = 0
		for _ in cell.links do
			n += 1
		end
		return n
	end

	-- 포탈 칸: 각 방위 바깥 가장자리, 모서리는 피한다
	local portals = {}
	for _, dir in Floor1.DIRS do
		local cell = pickCell(function(c)
			if c.ring ~= Floor1.RING_OUTER or c.dir ~= dir then
				return false
			end
			local side = if dir == "N" or dir == "S" then math.abs(c.i - C) else math.abs(c.j - C)
			return side <= 3
		end)
		cell.isPortal = true
		table.insert(portals, { dir = dir, cell = cell, to = Floor1.PORTAL_TO[dir], opened = false })
	end

	local landmarks = {}
	local junction = pickCell(function(c)
		return c.ring >= 3 and c.ring <= 4 and linkCount(c) == 3
	end) or pickCell(function(c)
		return c.ring >= 3 and c.ring <= 4
	end)
	-- 삼거리로 맞춘다
	while linkCount(junction) < 3 do
		for _, nb in neighbors(junction) do
			if not junction.links[nb.key] then
				link(junction, nb)
				break
			end
		end
	end
	landmarks["네모 수정 삼거리"] = junction
	landmarks["큰 바위 옆 연못"] = pickCell(function(c)
		return c.ring >= 2 and c.ring <= 5 and (c.pos - junction.pos).Magnitude > CELL * 3
	end)
	landmarks["이끼 물웅덩이"] = pickCell(function(c)
		return c.ring >= 2 and c.ring <= 5 and (c.pos - junction.pos).Magnitude > CELL * 3
			and (c.pos - landmarks["큰 바위 옆 연못"].pos).Magnitude > CELL * 3
	end)
	for name, cell in landmarks do
		cell.landmark = name
	end

	-- 5) 통로 파기
	for _, edge in edges do
		local a, b = edge.a.pos, edge.b.pos
		local w = rng:NextNumber(Floor1.TUNNEL_W[1], Floor1.TUNNEL_W[2])
		local h = rng:NextNumber(Floor1.TUNNEL_H[1], Floor1.TUNNEL_H[2])
		if edge.a.isCenter or edge.b.isCenter then
			w, h = 16, 18
		end
		local flat = Vector3.new(b.X - a.X, 0, b.Z - a.Z)
		local perp = Vector3.new(-flat.Z, 0, flat.X).Unit
		local bend = (a + b) / 2 + perp * rng:NextNumber(-1, 1) * Floor1.BEND
		edge.bend = bend
		carveSegment(a, bend, w, h)
		carveSegment(bend, b, w, h)
	end
	-- 갈림길은 둥글게, 가끔 작은 방
	for k, cell in cells do
		if k ~= 0 then
			local p = cell.pos
			if cell.landmark or (rng:NextNumber() < Floor1.CHAMBER_CHANCE and not cell.isPortal) then
				carveRoom(p, rng:NextNumber(11, 15), 18)
				cell.room = true
			else
				terrain:FillBall(Vector3.new(p.X, O.Y + 9, p.Z), 8.5, Enum.Material.Air)
			end
		end
	end
	-- 가운데 공동(층층이 파서 둥근 천장)
	terrain:FillCylinder(CFrame.new(O.X, O.Y + 10, O.Z), 20, Floor1.HOLLOW_RADIUS, Enum.Material.Air)
	terrain:FillCylinder(CFrame.new(O.X, O.Y + 13, O.Z), 26, Floor1.HOLLOW_RADIUS * 0.75, Enum.Material.Air)
	terrain:FillCylinder(CFrame.new(O.X, O.Y + 15, O.Z), 30, Floor1.HOLLOW_RADIUS * 0.45, Enum.Material.Air)

	-- 6) 포탈 비석: 바깥쪽으로 짧은 굴을 더 파고 끝에 세운다
	for _, portal in portals do
		local outward = DIR_VEC[portal.dir]
		local from = portal.cell.pos
		local to = from + outward * 16
		carveSegment(from, to, 12, 16)
		terrain:FillBall(Vector3.new(to.X, O.Y + 8, to.Z), 7, Enum.Material.Air)
		local standAt = to - outward * 1
		local cf = CFrame.lookAt(Vector3.new(standAt.X, O.Y, standAt.Z), Vector3.new(from.X, O.Y, from.Z))
		portal.stele = buildStele(cf, folder, portal.dir)
		portal.pos = standAt
		portal.facing = -outward
	end

	-- 7) 고정 장소 꾸미기
	local crystals: { BasePart } = {}
	local lights: { PointLight } = {}
	do -- 네모 수정 삼거리: 가운데에 네모난 큰 수정 네 덩이
		local p = junction.pos
		for n, off in { Vector3.new(-3.5, 0, -3.5), Vector3.new(3.5, 0, -3.5), Vector3.new(-3.5, 0, 3.5), Vector3.new(3.5, 0, 3.5) } do
			local s = rng:NextNumber(3, 4.2)
			local cube = newPart({
				Name = "Crystal",
				Size = Vector3.new(s, s, s),
				CFrame = CFrame.new(p + off + Vector3.new(0, s * 0.45, 0)) * CFrame.Angles(rng:NextNumber(-0.2, 0.2), rng:NextNumber(0, 1.5), rng:NextNumber(-0.2, 0.2)),
				Material = Enum.Material.Glass,
				Color = Floor1.CRYSTAL_COLORS[(n % 3) + 1],
				Transparency = 0.15,
				CanCollide = true,
			})
			cube:SetAttribute("BaseColor", cube.Color)
			cube.Parent = crystalFolder
			table.insert(crystals, cube)
			if n == 1 then
				addLight(cube, 24, 1.4, lights, p + Vector3.new(0, 8, 0))
			end
		end
	end
	do -- 큰 바위 옆 연못
		local cell = landmarks["큰 바위 옆 연못"]
		local p = cell.pos
		terrain:FillBall(p + Vector3.new(-6, 4, 3), 6.5, Enum.Material.Rock)
		local pond = CFrame.new(p + Vector3.new(4, -2, -2))
		terrain:FillBlock(pond, Vector3.new(14, 4, 10), Enum.Material.Air)
		terrain:FillBlock(CFrame.new(p + Vector3.new(4, -2.5, -2)), Vector3.new(14, 3, 10), Enum.Material.Water)
	end
	do -- 이끼 물웅덩이
		local cell = landmarks["이끼 물웅덩이"]
		local p = cell.pos
		terrain:FillCylinder(CFrame.new(p.X, O.Y - 1, p.Z), 2, 10, Enum.Material.LeafyGrass)
		terrain:FillBlock(CFrame.new(p + Vector3.new(1, -1.2, 1)), Vector3.new(8, 2.4, 6), Enum.Material.Air)
		terrain:FillBlock(CFrame.new(p + Vector3.new(1, -1.6, 1)), Vector3.new(8, 1.6, 6), Enum.Material.Water)
	end
	for name, cell in landmarks do
		local marker = newPart({ Name = "Landmark", Size = Vector3.new(1, 1, 1), Transparency = 1, CFrame = CFrame.new(cell.pos + Vector3.new(0, 2, 0)) })
		marker:SetAttribute("Landmark", name)
		marker.Parent = folder
	end

	-- 지형을 고친 직후에는 충돌 판정이 아직 갱신되지 않아 벽 찾기(레이캐스트)가 빗나간다
	for _ = 1, 3 do
		task.wait()
	end

	-- 8) 수정: 최외곽 암흑지대와 가운데 공동에는 박지 않는다
	local lightCount = 0
	for k, cell in cells do
		if k ~= 0 and cell.ring < Floor1.RING_OUTER then
			local from = cell.pos + Vector3.new(0, 7, 0)
			local first, lightAt = scatterCrystals(rng, from, rng:NextInteger(5, 7), crystalFolder, crystals)
			if first then
				addLight(first, 22, 1.3, lights, lightAt)
				lightCount += 1
			end
		end
	end
	for _, edge in edges do
		if edge.a.ring < Floor1.RING_OUTER and edge.b.ring < Floor1.RING_OUTER and not (edge.a.isCenter or edge.b.isCenter) then
			scatterCrystals(rng, edge.bend + Vector3.new(0, 7, 0), 2, crystalFolder, crystals)
		end
	end

	buildMonument(folder)
	folder.Parent = Workspace

	---------------------------------------------------------------- cave 객체
	local cave = {
		seed = seed,
		cells = cells,
		center = center,
		edges = edges,
		portals = portals,
		landmarks = landmarks,
		crystals = crystals,
		lights = lights,
		folder = folder,
		distCache = {},
	}

	function cave.isSafe(_self, pos: Vector3): boolean
		return Vector3.new(pos.X - O.X, 0, pos.Z - O.Z).Magnitude <= Floor1.HOLLOW_RADIUS
	end

	function cave.cellAt(_self, pos: Vector3)
		if cave:isSafe(pos) then
			return center
		end
		local i = math.clamp(math.floor((pos.X - O.X) / CELL + C + 0.5), 1, N)
		local j = math.clamp(math.floor((pos.Z - O.Z) / CELL + C + 0.5), 1, N)
		return cells[key(i, j)] or center
	end

	-- 목표 칸까지의 거리표 (몬스터는 가운데 공동을 지나가지 않는다)
	local function distMap(target)
		local cached = cave.distCache[target.key]
		local now = os.clock()
		if cached and now - cached.t < 1 then
			return cached.dist
		end
		local dist = { [target.key] = 0 }
		local queue, head = { target }, 1
		while head <= #queue do
			local cur = queue[head]
			head += 1
			for k, edge in cur.links do
				if dist[k] == nil then
					local nb = if edge.a == cur then edge.b else edge.a
					if not nb.isCenter then
						dist[k] = dist[cur.key] + 1
						table.insert(queue, nb)
					end
				end
			end
		end
		cave.distCache[target.key] = { t = now, dist = dist }
		return dist
	end

	-- from 에서 to 로 가려면 다음에 어디로 걸어가야 하는가 (못 가면 nil)
	function cave.nextPoint(_self, fromPos: Vector3, toPos: Vector3): Vector3?
		local fromCell, toCell = cave:cellAt(fromPos), cave:cellAt(toPos)
		if toCell.isCenter then
			return nil
		end
		if fromCell == toCell then
			return toPos
		end
		local dist = distMap(toCell)
		local here = dist[fromCell.key]
		if here == nil then
			return fromCell.pos
		end
		local best, bestEdge = nil, nil
		for k, edge in fromCell.links do
			local d = dist[k]
			if d ~= nil and d < here then
				best = if edge.a == fromCell then edge.b else edge.a
				bestEdge = edge
				break
			end
		end
		if not best then
			return toPos
		end
		local bend = bestEdge.bend
		if (fromPos - best.pos).Magnitude > (bend - best.pos).Magnitude + 3 then
			return bend
		end
		return best.pos
	end

	-- 원작처럼 시작 위치는 무작위 (단, 수정이 빛나는 구역에서)
	function cave.randomStart(_self, avoid: { [number]: boolean }?)
		local candidates = {}
		for k, cell in cells do
			if k ~= 0 and cell.ring >= 3 and cell.ring <= 5 and not cell.isPortal and not cell.landmark and not (avoid and avoid[k]) then
				table.insert(candidates, cell)
			end
		end
		local cell = candidates[math.random(1, #candidates)]
		return cell.pos + Vector3.new(0, 3.5, 0), cell
	end

	return cave
end

CaveGenerator.dirOf = dirOf
CaveGenerator.DIR_VEC = DIR_VEC

return CaveGenerator
