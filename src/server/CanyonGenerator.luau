-- 2층 짐승의 소굴 생성기 (원작 근거는 Config/Floor2.luau 머리말)
-- 협곡 미로: 땅을 통째로 절벽(지형)으로 채운 뒤, 칸 중심과 칸 사이 길을 파낸다(위는 하늘로 트임).
--   · 무작위 깊이 우선 미로 + 샛길 → 갈림길이 아주 많다
--   · 서쪽 끝 가운데로 들어와 동쪽 깊은 곳으로. 동쪽 deepFrom 부터 절벽이 검다(8등급 구역)
--   · 막다른 칸 일부는 천장 있는 동굴(입구가 좁다) → 몬스터 소굴
--   · 길 위 쓰레기 더미, 일부는 밑에 구덩이(덮개를 밟으면 빠진다)
--   · 가장 깊은 곳에 3층 포탈 비석 하나(원작에 개수 없음 → 하나)
-- 돌려주는 canyon: start, arrival, steles, dens({pos, deep}), roams({pos, deep}), pits({pos, r}), nav, deepX, groundAt, rng, folder
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Floor2 = require(ReplicatedStorage.Shared.Config.Floor2)

local CanyonGenerator = {}
local terrain = Workspace.Terrain

local CLIFF_NEAR = Enum.Material.Sandstone -- 붉은 갈색 절벽
local CLIFF_DEEP = Enum.Material.Limestone -- 검은 절벽(색을 검게 바꿔 씀)
local FLOOR = Enum.Material.Mud -- 협곡 바닥(짐승 냄새 나는 진흙땅)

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
		stroke.Color = Color3.fromRGB(230, 200, 160)
		stroke.Thickness = 4
		stroke.Transparency = 0.4
		stroke.Parent = rune
		rune.Parent = gui
	end
	gui.Parent = stele
	stele.Parent = parent
	return stele
end

-- 쓰레기 더미: 뼈·썩은 가죽·잔해. withPit 이면 구덩이를 덮는 가죽 덮개(밟으면 빠진다)
local function buildTrash(rng: Random, pos: Vector3, parent: Instance, withPit: boolean, pitR: number)
	local model = Instance.new("Model")
	model.Name = if withPit then "TrashPit" else "Trash"
	if withPit then
		newPart({
			Name = "Cover",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(0.3, pitR * 2 + 1, pitR * 2 + 1),
			CFrame = CFrame.new(pos + Vector3.new(0, 0.2, 0)) * CFrame.Angles(0, 0, math.pi / 2),
			Material = Enum.Material.Fabric,
			Color = Color3.fromRGB(70, 56, 44),
			CanCollide = false,
			CanQuery = false,
			CanTouch = false,
			Parent = model,
		})
	end
	local spread = if withPit then pitR else 4
	for _ = 1, rng:NextInteger(8, 13) do
		local off = Vector3.new(rng:NextNumber(-spread, spread), 0, rng:NextNumber(-spread, spread))
		local bone = rng:NextNumber() < 0.55
		newPart({
			Name = if bone then "Bone" else "Scrap",
			Shape = if bone then Enum.PartType.Cylinder else Enum.PartType.Block,
			Size = if bone then Vector3.new(rng:NextNumber(1.5, 3.5), 0.4, 0.4) else Vector3.new(rng:NextNumber(1, 2.6), rng:NextNumber(0.3, 0.9), rng:NextNumber(1, 2.4)),
			CFrame = CFrame.new(pos + off + Vector3.new(0, 0.45, 0)) * CFrame.Angles(rng:NextNumber(-0.3, 0.3), rng:NextNumber(0, math.pi * 2), rng:NextNumber(-0.3, 0.3)),
			Material = if bone then Enum.Material.SmoothPlastic else Enum.Material.Fabric,
			Color = if bone then Color3.fromRGB(196, 186, 160) else Color3.fromRGB(rng:NextInteger(60, 90), rng:NextInteger(44, 60), rng:NextInteger(34, 44)),
			CanCollide = false,
			CanQuery = false,
			CanTouch = false,
			Parent = model,
		})
	end
	model.Parent = parent
end

function CanyonGenerator.generate(dir: string, seed: number)
	local R = Floor2.REGIONS[dir]
	local O = R.origin
	local C, cols, rows = R.cell, R.cols, R.rows
	local W, L = cols * C, rows * C
	local H = R.cliffHeight
	local rng = Random.new(seed)

	local old = Workspace:FindFirstChild("Floor2_" .. dir)
	if old then
		old:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = "Floor2_" .. dir

	local x0, z0 = O.X - W / 2, O.Z - L / 2
	local deepCol = math.floor(cols * R.deepFrom)
	local deepX = x0 + deepCol * C

	---------------------------------------------------------------- 미로(칸·연결)
	local cells = {}
	local function key(i, j)
		return i * 1000 + j
	end
	for i = 0, cols - 1 do
		for j = 0, rows - 1 do
			cells[key(i, j)] = {
				i = i, j = j, key = key(i, j),
				pos = Vector3.new(x0 + C / 2 + i * C, O.Y, z0 + C / 2 + j * C),
				links = {}, deep = i >= deepCol,
			}
		end
	end
	local DIRS = { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }
	local function link(a, b)
		a.links[b.key] = b
		b.links[a.key] = a
	end
	local startCell = cells[key(0, math.floor(rows / 2))]
	-- 무작위 깊이 우선(막다른 길이 많고 굽이진 미로)
	local seen = { [startCell.key] = true }
	local stack = { startCell }
	while #stack > 0 do
		local c = stack[#stack]
		local opts = {}
		for _, d in DIRS do
			local n = cells[key(c.i + d[1], c.j + d[2])]
			if n and not seen[n.key] then
				table.insert(opts, n)
			end
		end
		if #opts == 0 then
			table.remove(stack)
		else
			local n = opts[rng:NextInteger(1, #opts)]
			seen[n.key] = true
			link(c, n)
			table.insert(stack, n)
		end
	end
	-- 샛길: 갈림길·고리를 더한다(원작: 갈림길이 워낙 많다)
	for _, c in cells do
		for _, d in { { 1, 0 }, { 0, 1 } } do
			local n = cells[key(c.i + d[1], c.j + d[2])]
			if n and not c.links[n.key] and rng:NextNumber() < R.extraLinks then
				link(c, n)
			end
		end
	end
	local function degree(c)
		local n = 0
		for _ in c.links do
			n += 1
		end
		return n
	end
	-- 입구에서 거리(BFS) → 가장 깊은 곳에 출구
	local dist = { [startCell.key] = 0 }
	local queue, head = { startCell }, 1
	while head <= #queue do
		local c = queue[head]
		head += 1
		for k, n in c.links do
			if dist[k] == nil then
				dist[k] = dist[c.key] + 1
				table.insert(queue, n)
			end
		end
	end
	local exitCell
	for _, c in cells do
		if c.i >= cols - 2 and (not exitCell or dist[c.key] > dist[exitCell.key]) then
			exitCell = c
		end
	end

	-- 소굴(동굴): 막다른 칸 중 입구·출구와 그 이웃이 아닌 곳
	local denList = {}
	for _, c in cells do
		if degree(c) == 1 and c ~= startCell and c ~= exitCell and not startCell.links[c.key] and not exitCell.links[c.key] and c.i > 1 then
			table.insert(denList, c)
		end
	end
	for k = #denList, 2, -1 do -- 섞기
		local m = rng:NextInteger(1, k)
		denList[k], denList[m] = denList[m], denList[k]
	end
	for k = #denList, R.dens + 1, -1 do
		table.remove(denList, k)
	end
	for _, c in denList do
		c.den = true
	end

	---------------------------------------------------------------- 지형: 채우고 파낸다
	terrain:SetMaterialColor(CLIFF_NEAR, Color3.fromRGB(122, 74, 52))
	terrain:SetMaterialColor(CLIFF_DEEP, Color3.fromRGB(34, 30, 30))
	terrain:SetMaterialColor(FLOOR, Color3.fromRGB(70, 54, 42))
	local pad = 60
	terrain:FillBlock(CFrame.new(O + Vector3.new(0, H / 2 + 20, 0)), Vector3.new(W + pad * 2, H + 60, L + pad * 2), Enum.Material.Air)
	local nearW = deepX - (x0 - pad)
	terrain:FillBlock(CFrame.new(Vector3.new(x0 - pad + nearW / 2, O.Y + H / 2, O.Z)), Vector3.new(nearW, H, L + pad * 2), CLIFF_NEAR)
	local deepW = (x0 + W + pad) - deepX
	terrain:FillBlock(CFrame.new(Vector3.new(deepX + deepW / 2, O.Y + H / 2, O.Z)), Vector3.new(deepW, H, L + pad * 2), CLIFF_DEEP)
	task.wait()

	local pw = R.pathWidth
	local function carveOpen(c)
		local s = pw + 4 + rng:NextNumber(0, 6)
		terrain:FillBlock(CFrame.new(c.pos + Vector3.new(0, H / 2 + 5, 0)), Vector3.new(s, H + 12, s), Enum.Material.Air)
	end
	local function carveCorridor(a: Vector3, b: Vector3, width: number, height: number)
		local mid = (a + b) / 2
		local len = (Vector3.new(b.X, 0, b.Z) - Vector3.new(a.X, 0, a.Z)).Magnitude
		local cf = CFrame.lookAt(Vector3.new(mid.X, O.Y + height / 2, mid.Z), Vector3.new(b.X, O.Y + height / 2, b.Z))
		terrain:FillBlock(cf, Vector3.new(width, height, len + width * 0.5), Enum.Material.Air)
	end
	local done = {}
	local n = 0
	for _, c in cells do
		if not c.den then
			carveOpen(c)
		end
		for k, nb in c.links do
			local ek = math.min(c.key, k) .. "_" .. math.max(c.key, k)
			if not done[ek] then
				done[ek] = true
				if c.den or nb.den then
					-- 동굴로 이어지는 길: 바깥쪽 절반은 트인 길, 동굴 쪽 절반은 좁고 낮은 굴 입구
					local outer, den = if c.den then nb else c, if c.den then c else nb
					local mid = (outer.pos + den.pos) / 2
					carveCorridor(outer.pos, mid, pw, H + 12)
					carveCorridor(mid, den.pos, 9, 11)
				else
					carveCorridor(c.pos, nb.pos, pw, H + 12)
					-- 벽을 울퉁불퉁하게
					for _ = 1, 2 do
						local t = rng:NextNumber(0.2, 0.8)
						local p = c.pos:Lerp(nb.pos, t)
						local side = Vector3.new(nb.pos.Z - c.pos.Z, 0, c.pos.X - nb.pos.X).Unit
						terrain:FillBall(p + side * (pw / 2) * (if rng:NextNumber() < 0.5 then 1 else -1) + Vector3.new(0, rng:NextNumber(4, 30), 0), rng:NextNumber(4, 7), Enum.Material.Air)
					end
				end
			end
		end
		if c.den then
			-- 천장 있는 동굴 방(원작: 몬스터 대부분이 절벽 동굴에 산다)
			terrain:FillBlock(CFrame.new(c.pos + Vector3.new(0, 7, 0)), Vector3.new(24, 14, 24), Enum.Material.Air)
			terrain:FillBall(c.pos + Vector3.new(0, 9, 0), 13, Enum.Material.Air)
		end
		n += 1
		if n % 24 == 0 then
			task.wait()
		end
	end
	-- 바닥을 다시 깔아 평평하게(동굴 방 둥근 바닥도 메움)
	terrain:FillBlock(CFrame.new(O + Vector3.new(0, -6, 0)), Vector3.new(W + pad * 2, 12, L + pad * 2), FLOOR)
	task.wait()

	local groundParams = RaycastParams.new()
	groundParams.FilterType = Enum.RaycastFilterType.Include
	groundParams.FilterDescendantsInstances = { terrain }
	local function groundAt(p: Vector3): Vector3
		local hit = Workspace:Raycast(Vector3.new(p.X, O.Y + 8, p.Z), Vector3.new(0, -30, 0), groundParams)
		return if hit then hit.Position else Vector3.new(p.X, O.Y, p.Z)
	end

	---------------------------------------------------------------- 쓰레기 더미·구덩이
	local trashFolder = Instance.new("Folder")
	trashFolder.Name = "Trash"
	trashFolder.Parent = folder
	local pits = {}
	local open = {}
	for _, c in cells do
		if not c.den and c ~= startCell and c ~= exitCell and not startCell.links[c.key] then
			table.insert(open, c)
		end
	end
	for _ = 1, R.trash do
		local c = open[rng:NextInteger(1, #open)]
		local nbs = {}
		for _, nb in c.links do
			if not nb.den then
				table.insert(nbs, nb)
			end
		end
		local p = c.pos
		if #nbs > 0 and rng:NextNumber() < 0.6 then -- 칸 사이 길 위
			p = c.pos:Lerp(nbs[rng:NextInteger(1, #nbs)].pos, rng:NextNumber(0.3, 0.7))
		end
		local withPit = rng:NextNumber() < R.pitChance
		if withPit then
			for _, q in pits do
				if (Vector3.new(q.pos.X - p.X, 0, q.pos.Z - p.Z)).Magnitude < R.pitRadius * 3 then
					withPit = false
					break
				end
			end
		end
		if withPit then
			-- 깊이 4.5쯤(뛰어서 나올 수 있게), 가장자리는 비탈
			terrain:FillBall(Vector3.new(p.X, O.Y + 1.5, p.Z), R.pitRadius, Enum.Material.Air)
			table.insert(pits, { pos = Vector3.new(p.X, O.Y, p.Z), r = R.pitRadius })
		end
		buildTrash(rng, Vector3.new(p.X, O.Y, p.Z), trashFolder, withPit, R.pitRadius)
	end

	---------------------------------------------------------------- 출구 비석·소굴·배회 자리
	local ex = groundAt(exitCell.pos)
	local back -- 출구 칸으로 들어오는 쪽을 보게
	for _, nb in exitCell.links do
		back = nb.pos
		break
	end
	local look = back or Vector3.new(ex.X - 10, ex.Y, ex.Z)
	local steleCf = CFrame.lookAt(ex + (Vector3.new(ex.X, 0, ex.Z) - Vector3.new(look.X, 0, look.Z)).Unit * 4, Vector3.new(look.X, ex.Y, look.Z))
	local steles = { { part = buildStele(steleCf, folder) } }

	local dens = {}
	for _, c in denList do
		table.insert(dens, { pos = groundAt(c.pos), deep = c.deep })
	end
	local roams = {}
	for _, c in open do
		if dist[c.key] and dist[c.key] > 3 and rng:NextNumber() < R.roamChance then
			table.insert(roams, { pos = groundAt(c.pos), deep = c.deep })
		end
	end

	---------------------------------------------------------------- 몬스터 길찾기(미로 칸 BFS)
	local nav = {}
	local distCache = {}
	local function cellAt(p: Vector3)
		local i = math.clamp(math.floor((p.X - x0) / C), 0, cols - 1)
		local j = math.clamp(math.floor((p.Z - z0) / C), 0, rows - 1)
		return cells[key(i, j)]
	end
	local function distTo(goal)
		local d = distCache[goal.key]
		if d then
			return d
		end
		d = { [goal.key] = 0 }
		local q, h = { goal }, 1
		while h <= #q do
			local c = q[h]
			h += 1
			for k, nb in c.links do
				if d[k] == nil then
					d[k] = d[c.key] + 1
					table.insert(q, nb)
				end
			end
		end
		distCache[goal.key] = d
		return d
	end
	function nav.nextPoint(_self, fromPos: Vector3, toPos: Vector3): Vector3?
		local a, b = cellAt(fromPos), cellAt(toPos)
		if a == b then
			return toPos
		end
		local d = distTo(b)
		local here = d[a.key]
		if here == nil then
			return a.pos
		end
		-- 칸 가운데에서 벗어나 있으면 먼저 가운데로(좁은 길에서 벽에 끼지 않게)
		local off = Vector3.new(fromPos.X - a.pos.X, 0, fromPos.Z - a.pos.Z).Magnitude
		for k, nb in a.links do
			if d[k] ~= nil and d[k] < here then
				local toNb = Vector3.new(nb.pos.X - a.pos.X, 0, nb.pos.Z - a.pos.Z).Unit
				local fromA = Vector3.new(fromPos.X - a.pos.X, 0, fromPos.Z - a.pos.Z)
				local sideways = (fromA - toNb * fromA:Dot(toNb)).Magnitude
				if off > 4 and sideways > pw * 0.3 then
					return a.pos
				end
				return nb.pos
			end
		end
		return toPos
	end
	function nav.isSafe(_self, _pos: Vector3): boolean
		return false
	end

	folder.Parent = Workspace
	local g = groundAt(startCell.pos)
	-- 뚫린 칸 쪽을 본다(전에는 늘 동쪽이라 벽을 보고 서기도 했음 12-24)
	local go = Vector3.new(1, 0, 0)
	for _, nb in startCell.links do
		local d = Vector3.new(nb.pos.X - g.X, 0, nb.pos.Z - g.Z)
		if d.Magnitude > 1 then
			go = d.Unit
			break
		end
	end
	return {
		dir = dir,
		folder = folder,
		arrival = g,
		start = CFrame.lookAt(g - go * 6 + Vector3.new(0, 3.5, 0), g + go * 10 + Vector3.new(0, 3.5, 0)),
		steles = steles,
		real = 1,
		dens = dens,
		roams = roams,
		pits = pits,
		nav = nav,
		deepX = deepX,
		groundAt = groundAt,
		rng = rng,
		exitDist = dist[exitCell.key],
	}
end

return CanyonGenerator
