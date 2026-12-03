-- 5층 대마경 생성기 (원작 근거·설계 구분은 Config/Floor5.luau 머리말)
-- 협곡 미로(지형): 땅을 통째로 바위로 채운 뒤 칸·길을 파낸다(위는 트임). 칸 덩어리 몇 곳은 넓은 원반 지형.
--   · 가운데 스타트 포인트(안전지대, 야영지, 빨간 조명)
--   · 동 지옥불 협곡(용암 낭떠러지, 거울, 가장 깊은 원반에 이프리트) · 북 망령의 협곡(거울, 가장 깊은 원반에 소울이터·6층 포탈)
--   · 서 서리협곡(얼음 바닥) · 남동 용암호수(용암 호수를 가르는 둑길) · 남서 잿빛산맥(높은 잿빛 산)
--   · 길이 끊긴 곳은 로프로 건넌다(원작). 몬스터는 로프를 못 건넌다
-- 돌려주는 land: folder, grid, nav, start(CFrame), startPos, mirrors[{field, pos, look, out={Vector3}}],
--   boss[field] = {pos, center, disc}, ropes[{a, b, post1, post2}], lavaFolder, lakes, groundAt, rng, cellField(c, r)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Floor5 = require(ReplicatedStorage.Shared.Config.Floor5)
local GridMaze = require(script.Parent.GridMaze)

local Gen = {}
local terrain = Workspace.Terrain

-- 지형 재질: SetMaterialColor 는 맵 전체에 걸리므로 다른 층이 안 쓰는 재질만 쓴다
local MAT = {
	ROCK = Enum.Material.Brick, -- 협곡 벽·잿빛 산(색을 검은 잿빛으로)
	FLOOR = Enum.Material.CrackedLava, -- 갈라진 용암 바닥(지옥불·스타트·용암호수)
	ICE = Enum.Material.Glacier, -- 서리협곡 바닥
	ICE2 = Enum.Material.Ice, -- 얼음 덩이
}

local function newPart(parent: Instance, props): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CastShadow = false
	for k, v in props do
		(p :: any)[k] = v
	end
	p.Parent = parent
	return p
end
Gen.part = newPart

local function lavaPart(parent: Instance, props): Part
	props.Material = Enum.Material.Neon
	props.Color = props.Color or Color3.fromRGB(255, 96, 24)
	props.CanCollide = false
	props.CanTouch = false
	props.CanQuery = true -- 발밑 검사(Floor5Service)가 맞혀야 한다
	local p = newPart(parent, props)
	p:SetAttribute("Lava", true)
	return p
end
Gen.lavaPart = lavaPart

local function glow(parent: Instance, color: Color3, range: number, brightness: number)
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = range
	l.Brightness = brightness
	l.Shadows = false
	l.Parent = parent
	return l
end

-- 거울(원작: 필드마다 자리한 거울에서 몬스터가 리젠된다)
local function buildMirror(parent: Instance, at: Vector3, look: Vector3): Model
	local m = Instance.new("Model")
	m.Name = "SpawnMirror"
	local cf = CFrame.lookAt(at, at + look)
	local frame = Color3.fromRGB(40, 32, 30)
	newPart(m, { Name = "FrameL", Size = Vector3.new(1.2, 14, 1.2), CFrame = cf * CFrame.new(-4, 7, 0), Color = frame, Material = Enum.Material.Metal })
	newPart(m, { Name = "FrameR", Size = Vector3.new(1.2, 14, 1.2), CFrame = cf * CFrame.new(4, 7, 0), Color = frame, Material = Enum.Material.Metal })
	newPart(m, { Name = "FrameT", Size = Vector3.new(9.2, 1.2, 1.2), CFrame = cf * CFrame.new(0, 14, 0), Color = frame, Material = Enum.Material.Metal })
	newPart(m, { Name = "Foot", Size = Vector3.new(10, 1, 3), CFrame = cf * CFrame.new(0, 0.5, 0), Color = frame, Material = Enum.Material.Metal })
	local glass = newPart(m, {
		Name = "Glass", Size = Vector3.new(6.8, 12.6, 0.3), CFrame = cf * CFrame.new(0, 7, 0),
		Color = Color3.fromRGB(120, 40, 36), Material = Enum.Material.Glass, Reflectance = 0.5, Transparency = 0.15,
	})
	local sheen = newPart(m, {
		Name = "Sheen", Size = Vector3.new(6.2, 12, 0.1), CFrame = cf * CFrame.new(0, 7, -0.25),
		Color = Color3.fromRGB(255, 120, 80), Material = Enum.Material.Neon, Transparency = 0.82, CanCollide = false, CanQuery = false,
	})
	glow(sheen, Color3.fromRGB(255, 110, 70), 16, 0.8)
	local _ = glass
	m.Parent = parent
	return m
end

-- 스타트 포인트 야영지(원작: 늘 캠핑장 같은 모습, 정육점처럼 빨간 조명)
local function buildCamp(parent: Instance, center: Vector3, rng: Random)
	local camp = Instance.new("Folder")
	camp.Name = "Camp"
	camp.Parent = parent
	local canvas = { Color3.fromRGB(110, 92, 70), Color3.fromRGB(86, 74, 60), Color3.fromRGB(120, 60, 50) }
	for i = 0, 5 do
		local a = i / 6 * math.pi * 2 + 0.3
		local p = center + Vector3.new(math.cos(a), 0, math.sin(a)) * 30
		local cf = CFrame.lookAt(p, center) * CFrame.Angles(0, math.pi, 0)
		local col = canvas[i % 3 + 1]
		newPart(camp, { Name = "TentL", Size = Vector3.new(0.4, 6.4, 9), CFrame = cf * CFrame.new(-2.2, 2.6, 0) * CFrame.Angles(0, 0, 0.6), Color = col, Material = Enum.Material.Fabric })
		newPart(camp, { Name = "TentR", Size = Vector3.new(0.4, 6.4, 9), CFrame = cf * CFrame.new(2.2, 2.6, 0) * CFrame.Angles(0, 0, -0.6), Color = col, Material = Enum.Material.Fabric })
		newPart(camp, { Name = "Crate", Size = Vector3.new(2.4, 2.4, 2.4), CFrame = cf * CFrame.new(4.5, 1.2, 3) * CFrame.Angles(0, rng:NextNumber(0, 1), 0), Color = Color3.fromRGB(96, 70, 46), Material = Enum.Material.WoodPlanks })
	end
	-- 모닥불 + 빨간 등(정육점 조명)
	newPart(camp, { Name = "FireRing", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.8, 7, 7), CFrame = CFrame.new(center + Vector3.new(0, 0.3, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color = Color3.fromRGB(50, 44, 42), Material = Enum.Material.Slate })
	local flame = newPart(camp, { Name = "Campfire", Size = Vector3.new(2.4, 1.6, 2.4), CFrame = CFrame.new(center + Vector3.new(0, 1.2, 0)), Color = Color3.fromRGB(255, 120, 50), Material = Enum.Material.Neon, CanCollide = false, CanQuery = false })
	local fire = Instance.new("Fire")
	fire.Size = 5
	fire.Heat = 7
	fire.Parent = flame
	glow(flame, Color3.fromRGB(255, 140, 80), 34, 1.6)
	for i = 0, 3 do
		local a = i / 4 * math.pi * 2
		local p = center + Vector3.new(math.cos(a), 0, math.sin(a)) * 40
		newPart(camp, { Name = "LampPole", Size = Vector3.new(0.6, 12, 0.6), CFrame = CFrame.new(p + Vector3.new(0, 6, 0)), Color = Color3.fromRGB(40, 34, 32), Material = Enum.Material.Metal })
		local lamp = newPart(camp, { Name = "RedLamp", Shape = Enum.PartType.Ball, Size = Vector3.new(1.6, 1.6, 1.6), CFrame = CFrame.new(p + Vector3.new(0, 12.4, 0)), Color = Color3.fromRGB(255, 40, 40), Material = Enum.Material.Neon, CanCollide = false, CanQuery = false })
		glow(lamp, Color3.fromRGB(255, 30, 30), 46, 2.2)
	end
end

function Gen.generate(seed: number)
	local rng = Random.new(seed)
	local O = Floor5.ORIGIN
	local cols, rows, C, PW = Floor5.COLS, Floor5.ROWS, Floor5.CELL, Floor5.PATH
	local H, AH = Floor5.WALL_H, Floor5.ASH_H
	local W = cols * C

	local old = Workspace:FindFirstChild("Floor5")
	if old then
		old:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = "Floor5"
	local lavaFolder = Instance.new("Folder")
	lavaFolder.Name = "Lava"
	lavaFolder.Parent = folder
	local decor = Instance.new("Folder")
	decor.Name = "Decor"
	decor.Parent = folder

	---------------------------------------------------------------- 미로
	local grid = GridMaze.new(cols, rows, C, O)
	local cc, cr = math.ceil(cols / 2), math.ceil(rows / 2)
	grid:carve(rng, cc, cr, 0.14) -- 고리를 꽤 넣어 갈래가 많다(원작: 여러 갈래 길)
	for _, d in Floor5.DISCS do
		grid:openBlock(d.c, d.r, d.w, d.h)
	end

	local function cellField(c: number, r: number): string
		local p = grid:cellPos(c, r)
		return Floor5.fieldAt(p) or "HELLFIRE"
	end
	local discOf = {}
	for i, d in Floor5.DISCS do
		for c = d.c, d.c + d.w - 1 do
			for r = d.r, d.r + d.h - 1 do
				discOf[c * 100 + r] = i
			end
		end
	end
	local function inDisc(c, r)
		return discOf[c * 100 + r] ~= nil
	end

	-- 열린 길(동·남쪽만 세어 한 번씩)
	local links = {}
	for c = 1, cols do
		for r = 1, rows do
			if c < cols and grid:open(c, r, 1, 0) then
				table.insert(links, { c = c, r = r, dc = 1, dr = 0 })
			end
			if r < rows and grid:open(c, r, 0, 1) then
				table.insert(links, { c = c, r = r, dc = 0, dr = 1 })
			end
		end
	end
	local function center(c, r)
		return grid:cellPos(c, r)
	end
	local function farFromStart(c, r)
		return (Vector2.new(c, r) - Vector2.new(cc, cr)).Magnitude > 2.6
	end

	-- 로프 구간: 원반이 아닌 칸 사이, 가운데에서 먼 길 몇 곳(원작: 길이 끊겨 로프를 타야 하는 곳)
	local shuffled = table.clone(links)
	for i = #shuffled, 2, -1 do
		local j = rng:NextInteger(1, i)
		shuffled[i], shuffled[j] = shuffled[j], shuffled[i]
	end
	local ropeLinks, trenchLinks = {}, {}
	local usedCell = {}
	for _, l in shuffled do
		local c2, r2 = l.c + l.dc, l.r + l.dr
		local ok = not inDisc(l.c, l.r) and not inDisc(c2, r2) and farFromStart(l.c, l.r) and farFromStart(c2, r2)
			and not usedCell[l.c * 100 + l.r] and not usedCell[c2 * 100 + r2]
		if ok and #ropeLinks < Floor5.ROPES and cellField(l.c, l.r) ~= "LAVA" then
			table.insert(ropeLinks, l)
			usedCell[l.c * 100 + l.r], usedCell[c2 * 100 + r2] = true, true
		elseif ok and #trenchLinks < Floor5.LAVA_TRENCHES and cellField(l.c, l.r) == "HELLFIRE" and cellField(c2, r2) == "HELLFIRE" then
			table.insert(trenchLinks, l)
			usedCell[l.c * 100 + l.r], usedCell[c2 * 100 + r2] = true, true
		end
	end

	---------------------------------------------------------------- 지형: 채우고 파낸다
	terrain:SetMaterialColor(MAT.ROCK, Color3.fromRGB(46, 40, 40))
	terrain:SetMaterialColor(MAT.FLOOR, Color3.fromRGB(86, 50, 40))
	terrain:SetMaterialColor(MAT.ICE, Color3.fromRGB(176, 200, 220))
	terrain:SetMaterialColor(MAT.ICE2, Color3.fromRGB(150, 190, 230))
	local pad = 60
	local size = W + pad * 2
	terrain:FillBlock(CFrame.new(O + Vector3.new(0, AH / 2 + 20, 0)), Vector3.new(size, AH + 60, size), Enum.Material.Air)
	terrain:FillBlock(CFrame.new(O + Vector3.new(0, -12, 0)), Vector3.new(size, 24, size), MAT.FLOOR) -- 바닥(-24..0)
	terrain:FillBlock(CFrame.new(O + Vector3.new(0, H / 2, 0)), Vector3.new(size, H, size), MAT.ROCK)
	task.wait()
	-- 잿빛산맥: 칸마다 높이가 다른 높은 산
	for c = 1, cols do
		for r = 1, rows do
			if cellField(c, r) == "ASH" then
				local p = center(c, r)
				local h = rng:NextNumber(H + 20, AH)
				terrain:FillBlock(CFrame.new(Vector3.new(p.X, O.Y + h / 2, p.Z)), Vector3.new(C + 4, h, C + 4), MAT.ROCK)
				terrain:FillBall(Vector3.new(p.X + rng:NextNumber(-10, 10), O.Y + h, p.Z + rng:NextNumber(-10, 10)), rng:NextNumber(14, 22), MAT.ROCK)
			end
		end
	end
	task.wait()

	local carveH = AH + 40
	local function carveSquare(p: Vector3, s: number)
		terrain:FillBlock(CFrame.new(Vector3.new(p.X, O.Y + carveH / 2, p.Z)), Vector3.new(s, carveH, s), Enum.Material.Air)
	end
	local function carveCorridor(a: Vector3, b: Vector3, width: number)
		local mid = (a + b) / 2
		local len = (Vector3.new(b.X, 0, b.Z) - Vector3.new(a.X, 0, a.Z)).Magnitude
		local cf = CFrame.lookAt(Vector3.new(mid.X, O.Y + carveH / 2, mid.Z), Vector3.new(b.X, O.Y + carveH / 2, b.Z))
		terrain:FillBlock(cf, Vector3.new(width, carveH, len + width * 0.5), Enum.Material.Air)
	end
	local n = 0
	for c = 1, cols do
		for r = 1, rows do
			carveSquare(center(c, r), PW + 4 + rng:NextNumber(0, 6))
			n += 1
			if n % 30 == 0 then
				task.wait()
			end
		end
	end
	local ropeSet = {}
	for _, l in ropeLinks do
		ropeSet[l.c * 10000 + l.r * 10 + l.dc] = true
	end
	for _, l in links do
		local a, b = center(l.c, l.r), center(l.c + l.dc, l.r + l.dr)
		carveCorridor(a, b, PW)
		-- 벽을 울퉁불퉁하게
		local side = Vector3.new(b.Z - a.Z, 0, a.X - b.X).Unit
		local t = rng:NextNumber(0.25, 0.75)
		terrain:FillBall(a:Lerp(b, t) + side * (PW / 2) * (if rng:NextNumber() < 0.5 then 1 else -1) + Vector3.new(0, rng:NextNumber(6, 28), 0), rng:NextNumber(4, 8), Enum.Material.Air)
		n += 1
		if n % 30 == 0 then
			task.wait()
		end
	end
	-- 원반 지형
	local discs = {}
	for i, d in Floor5.DISCS do
		local a, b = center(d.c, d.r), center(d.c + d.w - 1, d.r + d.h - 1)
		local mid = (a + b) / 2
		local rad = if d.role == "start" then Floor5.START_R + 22 else math.min(d.w, d.h) * C / 2 + 8 + (math.max(d.w, d.h) - math.min(d.w, d.h)) * 10
		terrain:FillCylinder(CFrame.new(Vector3.new(mid.X, O.Y + carveH / 2, mid.Z)), carveH, rad, Enum.Material.Air)
		discs[i] = { def = d, center = Vector3.new(mid.X, O.Y, mid.Z), r = rad }
	end
	task.wait()
	-- 바닥 다시 깔기(둥근 구석 메움) + 필드별 바닥
	terrain:FillBlock(CFrame.new(O + Vector3.new(0, -12, 0)), Vector3.new(size, 24, size), MAT.FLOOR)
	for c = 1, cols do
		for r = 1, rows do
			local f = cellField(c, r)
			if f == "FROST" or f == "WRAITH" or f == "ASH" then
				local p = center(c, r)
				terrain:FillBlock(CFrame.new(Vector3.new(p.X, O.Y - 2, p.Z)), Vector3.new(C + 2, 4, C + 2), if f == "FROST" then MAT.ICE else MAT.ROCK)
			end
		end
	end
	task.wait()

	local groundParams = RaycastParams.new()
	groundParams.FilterType = Enum.RaycastFilterType.Include
	groundParams.FilterDescendantsInstances = { terrain }
	local function groundAt(p: Vector3): Vector3
		local hit = Workspace:Raycast(Vector3.new(p.X, O.Y + 10, p.Z), Vector3.new(0, -40, 0), groundParams)
		return if hit then hit.Position else Vector3.new(p.X, O.Y, p.Z)
	end

	---------------------------------------------------------------- 로프 구간(끊긴 길)
	local ropes = {}
	local ropeFolder = Instance.new("Folder")
	ropeFolder.Name = "Ropes"
	ropeFolder.Parent = folder
	for _, l in ropeLinks do
		local a, b = center(l.c, l.r), center(l.c + l.dc, l.r + l.dr)
		local dir = (b - a).Unit
		local edgeA = a + dir * (PW / 2 + 3)
		local edgeB = b - dir * (PW / 2 + 3)
		local gapMid = (edgeA + edgeB) / 2
		local gapLen = (edgeB - edgeA).Magnitude
		local cf = CFrame.lookAt(gapMid, gapMid + dir)
		-- 낭떠러지: 바닥을 깊게 파고, 아래엔 용암
		terrain:FillBlock(cf * CFrame.new(0, -8, 0), Vector3.new(PW + 6, 18, gapLen), Enum.Material.Air)
		local pit = lavaPart(lavaFolder, { Name = "ChasmLava", Size = Vector3.new(PW + 6, 1, gapLen), CFrame = cf * CFrame.new(0, -15.5, 0) })
		pit:SetAttribute("ReturnA", edgeA - dir * 4 + Vector3.new(0, 3, 0))
		pit:SetAttribute("ReturnB", edgeB + dir * 4 + Vector3.new(0, 3, 0))
		glow(pit, Color3.fromRGB(255, 110, 40), 30, 1.4)
		-- 기둥 둘 + 밧줄
		local postA = newPart(ropeFolder, { Name = "RopePost", Size = Vector3.new(1.2, 9, 1.2), CFrame = CFrame.new(edgeA - dir * 2 + Vector3.new(0, 4.5, 0)), Color = Color3.fromRGB(90, 66, 44), Material = Enum.Material.Wood })
		local postB = newPart(ropeFolder, { Name = "RopePost", Size = Vector3.new(1.2, 9, 1.2), CFrame = CFrame.new(edgeB + dir * 2 + Vector3.new(0, 4.5, 0)), Color = Color3.fromRGB(90, 66, 44), Material = Enum.Material.Wood })
		local ta, tb = postA.Position + Vector3.new(0, 3.6, 0), postB.Position + Vector3.new(0, 3.6, 0)
		local len = (tb - ta).Magnitude
		newPart(ropeFolder, {
			Name = "Rope", Size = Vector3.new(0.35, 0.35, len), CFrame = CFrame.lookAt((ta + tb) / 2, tb),
			Color = Color3.fromRGB(150, 120, 80), Material = Enum.Material.Fabric, CanCollide = false, CanQuery = false,
		})
		table.insert(ropes, { a = edgeA - dir * 3 + Vector3.new(0, 3, 0), b = edgeB + dir * 3 + Vector3.new(0, 3, 0), postA = postA, postB = postB, hang = { ta - Vector3.new(0, 3.2, 0), tb - Vector3.new(0, 3.2, 0) } })
		-- 몬스터 길찾기에서는 막힌 길(로프를 못 건넌다)
		if l.dc == 1 then
			grid.v[l.c + 1][l.r] = true
		else
			grid.h[l.c][l.r + 1] = true
		end
	end
	task.wait()

	---------------------------------------------------------------- 지옥불 협곡: 용암이 흐르는 낭떠러지(길가 도랑)
	for _, l in trenchLinks do
		local a, b = center(l.c, l.r), center(l.c + l.dc, l.r + l.dr)
		local dir = (b - a).Unit
		local side = Vector3.new(-dir.Z, 0, dir.X) * (if rng:NextNumber() < 0.5 then 1 else -1)
		local mid = (a + b) / 2 + side * (PW / 2 + 4)
		local cf = CFrame.lookAt(mid, mid + dir)
		local len = C - PW - 6
		terrain:FillBlock(cf * CFrame.new(0, carveH / 2, 0), Vector3.new(8, carveH, len), Enum.Material.Air) -- 길을 옆으로 넓히고
		terrain:FillBlock(cf * CFrame.new(0, -2, 0), Vector3.new(8, 4, len), Enum.Material.Air) -- 한 칸 꺼진 도랑
		local lava = lavaPart(lavaFolder, { Name = "TrenchLava", Size = Vector3.new(8, 0.6, len), CFrame = cf * CFrame.new(0, -3.4, 0) })
		glow(lava, Color3.fromRGB(255, 110, 40), 24, 1.2)
	end
	task.wait()

	---------------------------------------------------------------- 원반별 꾸밈 · 거울 · 보스 자리
	local mirrors, boss, lakes = {}, {}, {}
	local startPos, startCF
	for _, ds in discs do
		local d = ds.def
		local c0 = groundAt(ds.center)
		if d.role == "start" then
			startPos = c0
			startCF = CFrame.lookAt(c0 + Vector3.new(0, 3.5, 14), c0 + Vector3.new(0, 3.5, 30)) -- 남쪽을 보고 선다(모닥불이 등 뒤)
			buildCamp(decor, c0, rng)
		elseif d.role == "mirror" then
			-- 원반 가장자리, 가운데(스타트) 반대쪽에 거울
			local away = Vector3.new(ds.center.X - O.X, 0, ds.center.Z - O.Z).Unit
			local mpos = groundAt(ds.center + away * (ds.r - 12))
			buildMirror(decor, mpos, -away)
			-- 풀려나는 곳: 같은 필드, 원반 밖 칸 중 가까운 곳들
			-- 몬스터가 걸어서 닿는 칸만(로프 너머는 못 간다)
			local reach = {}
			do
				local sc, sr = grid:cellAt(ds.center)
				reach[sc * 100 + sr] = true
				local q, head = { { sc, sr } }, 1
				while head <= #q do
					local cur = q[head]
					head += 1
					for _, dd in GridMaze.DIRS do
						local nc, nr = cur[1] + dd[1], cur[2] + dd[2]
						if not reach[nc * 100 + nr] and nc >= 1 and nc <= cols and nr >= 1 and nr <= rows and grid:open(cur[1], cur[2], dd[1], dd[2]) then
							reach[nc * 100 + nr] = true
							table.insert(q, { nc, nr })
						end
					end
				end
			end
			local out = {}
			for c = 1, cols do
				for r = 1, rows do
					if not inDisc(c, r) and reach[c * 100 + r] and cellField(c, r) == d.field then
						local p = center(c, r)
						local dist = (Vector3.new(p.X, 0, p.Z) - ds.center).Magnitude
						if dist < C * 3.2 then
							table.insert(out, groundAt(p))
						end
					end
				end
			end
			table.insert(mirrors, { field = d.field, pos = mpos - away * 5, look = -away, out = out })
		elseif d.role == "boss" then
			boss[d.field] = { pos = c0, center = ds.center, r = ds.r }
			if d.field == "HELLFIRE" then
				-- 이프리트가 사는 그을린 원반: 바닥의 불 갈라진 틈
				for k = 1, 7 do
					local a = rng:NextNumber(0, math.pi * 2)
					local p = c0 + Vector3.new(math.cos(a), 0, math.sin(a)) * rng:NextNumber(8, ds.r - 10)
					lavaPart(lavaFolder, { Name = "Crack", Size = Vector3.new(1.4, 0.2, rng:NextNumber(8, 16)), CFrame = CFrame.new(p + Vector3.new(0, 0.1, 0)) * CFrame.Angles(0, rng:NextNumber(0, math.pi), 0), Color = Color3.fromRGB(255, 120, 40) }):SetAttribute("Lava", nil)
					local _ = k
				end
			end
		elseif d.role == "lake" then
			-- 용암호수: 원반 바닥을 한 칸 낮춰 용암을 깔고, 둑길이 가로지른다
			local rad = ds.r - 4
			terrain:FillCylinder(CFrame.new(ds.center + Vector3.new(0, -2, 0)), 4, rad, Enum.Material.Air)
			local lava = lavaPart(lavaFolder, { Name = "LakeLava", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.6, rad * 2, rad * 2), CFrame = CFrame.new(ds.center + Vector3.new(0, -3.2, 0)) * CFrame.Angles(0, 0, math.pi / 2) })
			for _, off in { Vector3.new(rad * 0.5, 0, 0), Vector3.new(-rad * 0.5, 0, 0), Vector3.new(0, 0, 0) } do
				glow(newPart(decor, { Name = "LakeGlow", Size = Vector3.new(1, 1, 1), Transparency = 1, CanCollide = false, CanQuery = false, CFrame = CFrame.new(ds.center + off + Vector3.new(0, 2, 0)) }), Color3.fromRGB(255, 110, 40), 60, 1.8)
			end
			-- 둑길(+자) + 섬 셋
			terrain:FillBlock(CFrame.new(ds.center + Vector3.new(0, -2, 0)), Vector3.new(rad * 2, 4, 12), MAT.FLOOR)
			terrain:FillBlock(CFrame.new(ds.center + Vector3.new(0, -2, 0)), Vector3.new(12, 4, rad * 2), MAT.FLOOR)
			for _ = 1, 3 do
				local a = rng:NextNumber(0, math.pi * 2)
				terrain:FillCylinder(CFrame.new(ds.center + Vector3.new(math.cos(a), 0, math.sin(a)) * rad * 0.6 + Vector3.new(0, -2, 0)), 4, rng:NextNumber(6, 10), MAT.FLOOR)
			end
			table.insert(lakes, { center = ds.center, r = rad, lava = lava })
		elseif d.field == "FROST" then
			-- 서리협곡: 얼음 덩이
			for _ = 1, 5 do
				local a = rng:NextNumber(0, math.pi * 2)
				local p = ds.center + Vector3.new(math.cos(a), 0, math.sin(a)) * rng:NextNumber(10, ds.r - 8)
				terrain:FillBall(p + Vector3.new(0, rng:NextNumber(0, 3), 0), rng:NextNumber(3, 6), MAT.ICE2)
			end
		end
	end
	-- 서리협곡 길가 얼음 기둥
	for c = 1, cols do
		for r = 1, rows do
			if cellField(c, r) == "FROST" and not inDisc(c, r) and rng:NextNumber() < 0.35 then
				local p = center(c, r)
				terrain:FillBall(p + Vector3.new(rng:NextNumber(-6, 6), 2, rng:NextNumber(-6, 6)), rng:NextNumber(2.5, 4.5), MAT.ICE2)
			end
		end
	end

	folder.Parent = Workspace
	return {
		folder = folder,
		decor = decor,
		lavaFolder = lavaFolder,
		grid = grid,
		nav = grid:nav(),
		start = startCF,
		startPos = startPos,
		mirrors = mirrors,
		boss = boss,
		ropes = ropes,
		lakes = lakes,
		groundAt = groundAt,
		rng = rng,
		cellField = cellField,
	}
end

return Gen
