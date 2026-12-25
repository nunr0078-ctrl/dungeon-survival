-- 3층 소품 놓기(12-25 새로 씀, 시안 assets/floor3/3층_시안_1~5 의 자리 1~20). 땅은 Floor3Land, 모형은 ServerStorage.DungeonKit.Props
--   (직접 만든 것 tools/floor3_props.py · 트리포 다섯 tools/floor3_tripo.py · 1·2층 것 다시 씀)
-- 자리마다 함수 하나: spire · forest · reeds · swamp · hill · estuary · slope · temple · camp · wilds · crossings
-- 자리 좌표 = Floor3.ORIGIN 기준 (X, Z). 모형의 앞 = LookVector
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Floor3 = require(ReplicatedStorage.Shared.Config.Floor3)
local Props = require(script.Parent.Floor2Props)
local SolidGround = require(script.Parent.SolidGround)
local Land = require(script.Parent.Floor3Land)

local Scene = {}
local V2, V3, rgb = Vector2.new, Vector3.new, Color3.fromRGB
local TAU = math.pi * 2
local F = Floor3.FIELDS
local W = Floor3.toWorld
local WATER_TAG = "F3Water" -- 물결은 client/Floor3Fx 가 입힘

local function dirOf(a: number): Vector2
	return V2(math.cos(a), math.sin(a))
end
local function side(d: Vector2): Vector2 -- 오른쪽
	return V2(-d.Y, d.X)
end

---------------------------------------------------------------- 공통 도구
function Scene.context(O: Vector3, land, rng: Random, root: Instance)
	local X = { O = O, land = land, rng = rng, root = root }
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Include
	rp.FilterDescendantsInstances = { Workspace.Terrain }
	function X.rnd(a: number, b: number): number
		return rng:NextNumber(a, b)
	end
	function X.chance(p: number): boolean
		return rng:NextNumber() < p
	end
	function X.pick(list: { any }): any
		return list[rng:NextInteger(1, #list)]
	end
	function X.groundAt(p: Vector3): Vector3
		local hit = Workspace:Raycast(V3(p.X, O.Y + 280, p.Z), V3(0, -320, 0), rp)
		return if hit then hit.Position else V3(p.X, O.Y + land.height(p.X - O.X, p.Z - O.Z), p.Z)
	end
	function X.ground(v: Vector2): Vector3
		return X.groundAt(W(v))
	end
	function X.folder(name: string): Folder
		local f = Instance.new("Folder")
		f.Name = name
		f.Parent = root
		return f
	end

	-- 자리 차지(큰 것끼리 겹치지 않게). 32칸 바둑판에 나눠 담아 빨리 찾음
	local grid: { [number]: { { number } } } = {}
	function X.block(v: Vector2, r: number)
		for ix = math.floor((v.X - r) / 32), math.floor((v.X + r) / 32) do
			for iz = math.floor((v.Y - r) / 32), math.floor((v.Y + r) / 32) do
				local k = ix * 1024 + iz
				local c = grid[k]
				if not c then
					c = {}
					grid[k] = c
				end
				table.insert(c, { v.X, v.Y, r })
			end
		end
	end
	function X.free(v: Vector2, r: number): boolean
		for ix = math.floor((v.X - r) / 32), math.floor((v.X + r) / 32) do
			for iz = math.floor((v.Y - r) / 32), math.floor((v.Y + r) / 32) do
				for _, e in grid[ix * 1024 + iz] or {} do
					if (e[1] - v.X) ^ 2 + (e[2] - v.Y) ^ 2 < (e[3] + r) ^ 2 then
						return false
					end
				end
			end
		end
		return true
	end

	local n = 0
	function X.breathe()
		n += 1
		if n % 70 == 0 then
			task.wait()
		end
	end
	-- 놓기. o = { yaw | look(Vector2), scale, tint, sit(둘레 반지름: 비탈에서 안 뜨게), dy, y(정한 높이), tilt = {앞뒤, 옆}, block(차지할 반지름), solid, only, skip, shadow }
	function X.put(f: Instance, name: string, v: Vector2, o: any?): ({ BasePart }, CFrame)
		o = o or {}
		local g = if o.sit then Props.sit(X.groundAt, W(v), o.sit) else X.ground(v)
		local at = V3(g.X, (if o.y then O.Y + o.y else g.Y) + (o.dy or 0), g.Z)
		local cf = if o.look then Props.face(at, V3(o.look.X, 0, o.look.Y)) else Props.yaw(at, o.yaw or rng:NextNumber(0, TAU))
		if o.tilt then
			cf *= CFrame.Angles(o.tilt[1], 0, o.tilt[2])
		end
		local parts = Props.place(name, cf, f, o.scale, o.tint, o)
		if o.block then
			X.block(v, o.block)
		end
		X.breathe()
		return parts, cf
	end
	-- 비탈에 붙여 놓기: 땅 기울기만큼 눕힘(바닥 판돌)
	function X.lay(f: Instance, name: string, v: Vector2, yaw: number, scale: any, dy: number)
		local a, b, c, d = X.ground(v + V2(7, 0)), X.ground(v - V2(7, 0)), X.ground(v + V2(0, 7)), X.ground(v - V2(0, 7))
		local up = (c - d):Cross(a - b).Unit
		local at = (a + b + c + d) / 4 + up * dy
		local fwd = V3(math.sin(yaw), 0, math.cos(yaw))
		local right = fwd:Cross(up).Unit
		Props.place(name, CFrame.fromMatrix(at, right, up), f, scale)
		X.breathe()
	end
	-- 둘레 r 안에서 땅 높이가 most 넘게 차이 나지 않는가(벼랑 · 산비탈에 걸치면 뜨거나 파묻힘)
	function X.flat(v: Vector2, r: number, most: number): boolean
		local lo = land.height(v.X, v.Y)
		local hi = lo
		for k = 0, 5 do
			local h = land.height(v.X + math.cos(k * TAU / 6) * r, v.Y + math.sin(k * TAU / 6) * r)
			lo, hi = math.min(lo, h), math.max(hi, h)
		end
		return hi - lo < most
	end
	-- 구역 안에 흩뿌리기: 길·물가·비탈·이미 차지한 자리를 피해 count 개. o = { road, water(물가에서 이만큼 밖), gap, inner(가운데 비움), tries, at, r, steep(둘레 높이 차), ok(자리) = 더 볼 조건 }
	function X.scatter(zone: string?, count: number, o: any, fn: (Vector2, number) -> ())
		local c, r = o.at or (if zone then F[zone].at else V2(0, 0)), o.r or (if zone then F[zone].r * 1.03 else Floor3.RADIUS)
		local done, t = 0, 0
		while done < count and t < count * (o.tries or 14) do
			t += 1
			local d = math.sqrt(rng:NextNumber()) * r
			if d >= (o.inner or 0) then
				local v = c + dirOf(rng:NextNumber(0, TAU)) * d
				if land.zone(v.X, v.Y) == zone and v.Magnitude < Floor3.RADIUS - 34 and land.road(v.X, v.Y) > (o.road or 3) and land.edge(v.X, v.Y) > (o.water or 2) and land.height(v.X, v.Y) < 64 and X.free(v, o.gap or 0) and X.flat(v, math.max(5, o.gap or 0), o.steep or 5) and (not o.ok or o.ok(v)) then
					done += 1
					fn(v, done)
				end
			end
		end
	end
	for _, h in Land.HOMES do -- 프로그맨 집터는 무엇보다 먼저
		X.block(h, 13)
	end
	return X
end

local function invisible(parent: Instance, name: string, cf: CFrame, size: Vector3, shape: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Shape = shape or Enum.PartType.Block
	p.Size, p.CFrame = size, cf
	p.Anchored, p.CanTouch, p.CastShadow, p.Transparency = true, false, false, 1
	p.Parent = parent
	Props.made += 1
	return p
end
local function ramp(parent: Instance, a: Vector3, b: Vector3, width: number) -- 두 점(윗면)을 잇는 보이지 않는 비탈판
	local d = b - a
	local cf = CFrame.lookAt((a + b) / 2, b)
	invisible(parent, "Ramp", cf * CFrame.new(0, -0.5, 0), V3(width, 1, d.Magnitude))
end

---------------------------------------------------------------- 물: 땅 밑에 넓은 물판을 깔아 두면 파인 곳에서만 보인다(물가가 지형 그대로)
local WATER = { N = rgb(56, 96, 72), RIVER = rgb(58, 84, 128), S = rgb(40, 47, 48) }
function Scene.water(X)
	local f = X.folder("Water")
	local function sheet(x0: number, x1: number, z0: number, z1: number, y: number, color: Color3, kind: string)
		local p = Instance.new("Part")
		p.Name = "Water"
		p.Size = V3(x1 - x0, 0.2, z1 - z0)
		p.CFrame = CFrame.new(W(V2((x0 + x1) / 2, (z0 + z1) / 2), y - 0.1))
		p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
		p.Material, p.Color, p.Reflectance, p.Transparency = Enum.Material.SmoothPlastic, color, 0.1, 0.12
		p:SetAttribute("Kind", kind)
		CollectionService:AddTag(p, WATER_TAG)
		p.Parent = f
		Props.made += 1
	end
	local L = Land.WATER
	sheet(-350, 350, -1110, -520, L.N, WATER.N, "N")
	for k = 0, 7 do -- 습지 물 → 강물로 서서히
		local t = (k + 0.5) / 8
		sheet(40, 180, -520 + k * 15, -505 + k * 15, L.N + (L.RIVER - L.N) * t, WATER.N:Lerp(WATER.RIVER, t), "RIVER")
	end
	sheet(60, 350, -400, 430, L.RIVER, WATER.RIVER, "RIVER")
	for k = 0, 7 do -- 강물 → 강어귀 검은 물로
		local t = (k + 0.5) / 8
		sheet(-20, 190, 430 + k * 14, 444 + k * 14, L.RIVER + (L.S - L.RIVER) * t, WATER.RIVER:Lerp(WATER.S, t), "RIVER")
	end
	sheet(-350, 350, 542, 1112, L.S, WATER.S, "S")
end

-- 돌다리 셋
function Scene.bridges(X)
	local f = X.folder("Bridges")
	for _, b in Land.BRIDGES do
		local cf = Props.face(W(b.at, Land.LEVEL - 0.1), V3(b.dir.X, 0, b.dir.Y))
		Props.place("StoneBridge", cf, f, 1)
		local prev = nil
		for k = 0, 8 do -- 밟는 자리: 완만한 활 모양 판
			local y = -24 + k * 6
			local p = (cf * CFrame.new(0, 0.42 + 3 * (1 - (math.abs(y) / 24) ^ 2), y)).Position
			if prev then
				ramp(f, prev, p, 13.4)
			end
			prev = p
		end
		for _, s in { -1, 1 } do
			invisible(f, "Rail", cf * CFrame.new(s * 6.8, 3.6, 0), V3(1.4, 6, 44)).CanQuery = false
		end
		X.block(b.at, 15)
		for _, s in { -1, 1 } do
			X.block(b.at + b.dir * 20 * s, 9)
			for _, q in { -1, 1 } do
				X.put(f, X.pick({ "BoulderA", "WaterStones", "BoulderA" }), b.at + b.dir * (25 + X.rnd(0, 5)) * s + side(b.dir) * q * X.rnd(12, 16), { tint = "F3", scale = X.rnd(0.7, 1.1), sit = 3 })
			end
		end
	end
end

---------------------------------------------------------------- 첨탑(자리 1 · 4): 세 단으로 좁아지며 천장까지 솟은 돌탑. 돌문과 포탈 돌단은 남쪽. 늘 보이게(스트리밍에서 안 빠지게)
--   맨 위는 어둠 속으로 사라짐: 몸통 두 토막 위로 client/Floor3Fx 가 옅어지는 그림(DungeonFx.F3Fade)을 세움. 자리는 모델 속성 FadeY(몸통 끝) · ShaftY(몸통 시작) · Width
local rot = CFrame.Angles
local SW, SH = 1.5, 1.25 -- 첨탑 크기: 옆으로 · 위로(시안은 만든 것보다 굵음)
function Scene.spire(X): any
	local m = Instance.new("Model")
	m.Name = "Spire"
	m.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	local base = CFrame.new(W(V2(0, 0), Land.LEVEL)) * rot(0, math.pi, 0) -- 문이 +Z(남쪽)를 봄
	local S = V3(SW, SH, SW)
	local function core(y0: number, y1: number, w: number): Part -- 속이 비어 보이지 않게 채우는 어두운 돌
		local p = invisible(m, "Core", base * CFrame.new(0, (y0 + y1) / 2 * SH, 0), V3(w * SW, (y1 - y0) * SH, w * SW))
		p.Transparency, p.Color, p.Material = 0, rgb(30, 28, 34), Enum.Material.SmoothPlastic
		p:SetAttribute("CamBlock", true)
		return p
	end
	core(-2, 25.6, 31)
	core(25.6, 50.6, 26)
	core(50.6, 80.4, 21)
	core(80.4, 208, 17).Name = "ShaftCore" -- 숲 안에서는 몸통과 함께 사라짐(client/Floor3Fx)
	for k = 0, 3 do
		local r = rot(0, k * math.pi / 2, 0)
		Props.place(if k == 0 then "SpireWallDoor" else "SpireWallA", base * r * CFrame.new(0, 0, -18 * SW), m, S, nil, { solid = false })
		Props.place("SpireWallB", base * CFrame.new(0, 27 * SH, 0) * r * CFrame.new(0, 0, -15 * SW), m, S, nil, { solid = false })
		Props.place("SpireWallC", base * CFrame.new(0, 52 * SH, 0) * r * CFrame.new(0, 0, -12.3 * SW), m, S, nil, { solid = false })
	end
	Props.place("SpireDoor", base * CFrame.new(0, 0, -16.6 * SW), m, S, nil, { solid = false })
	invisible(m, "DoorBlock", base * CFrame.new(0, 13, -17 * SW), V3(18 * SW, 30, 4 * SW))
	invisible(m, "DoorStep", base * CFrame.new(0, -0.2, -21 * SW), V3(15 * SW, 3.6, 6 * SW)) -- 문 앞 계단 두 단
	for k = 0, 1 do
		Props.place("SpireShaft", base * CFrame.new(0, (82 + k * 63) * SH, 0) * rot(0, k * math.pi / 2, 0), m, S)
	end
	m:SetAttribute("ShaftY", X.O.Y + Land.LEVEL + 82 * SH)
	m:SetAttribute("FadeY", X.O.Y + Land.LEVEL + 208 * SH)
	m:SetAttribute("Width", 23.54 * SW)
	m.Parent = X.root
	local f = X.folder("Clearing")
	local dais = V2(0, 48)
	local cf = Props.face(X.ground(dais), V3(0, 0, 1))
	Props.place("PortalDais", cf, f, 1)
	X.block(V2(0, 8), 34)
	X.block(dais, 15)
	for _, p in { { 14, 61, 1 }, { -14, 61, 1 }, { 32, 34, 1 }, { -32, 34, 1 }, { 38, -36, 0.95 }, { -40, -34, 0.95 }, { 55, 16, 0.9 }, { -56, -15, 0.9 } } do -- 꺼진 화로 기둥
		X.put(f, "FirePost", V2(p[1], p[2]), { scale = p[3], look = V2(p[1], p[2]), sit = 2, block = 3, tilt = if math.abs(p[1]) > 50 then { 0, X.rnd(-0.09, 0.09) } else nil })
	end
	for _, p in { { -45, -12, 1.2, 0.6 }, { 46, -18, 1, 2.1 }, { -18, -50, 0.85, 4 }, { 48, 38, 0.75, 5.2 } } do -- 탑에서 떨어진 벽 조각
		X.put(f, "SpireChunk", V2(p[1], p[2]), { scale = p[3], yaw = p[4], sit = 6, block = 9 * p[3] })
	end
	for _ = 1, 20 do
		local v = dirOf(X.rnd(0, TAU)) * X.rnd(34, 66)
		if X.free(v, 3) then
			X.put(f, X.pick({ "PebblesA", "PebblesB", "LeafScatter", "LeafPile" }), v, { tint = "F3F", scale = X.rnd(0.8, 1.3) })
		end
	end
	return { spire = m, portalPos = cf.Position + V3(0, 6, 0), portalFace = V3(0, 0, 1) }
end

---------------------------------------------------------------- 마녀의 숲(자리 3 · 5)
local TRUNK = { GlowTree = 4, BentTree = 3.2, TwinTree = 3.4, ThornTreeA = 2.6, ThornTreeB = 2.4, ThornTreeC = 1.7 }
local VIOLET = rgb(178, 132, 255)
function Scene.forest(X): any
	local land, rnd = X.land, X.rnd
	local WI, C = F.WITCH, Floor3.WITCH
	local treesF, f = X.folder("WitchTrees"), X.folder("Witch")
	-- 빛나는 나무(오두막 문)가 설 자리: 작은 빈터
	local hutSites = {}
	for k = 1, C.hutSites do
		local a = k / C.hutSites * TAU + 0.45 + rnd(-0.2, 0.2)
		local v = dirOf(a) * rnd(125, WI.r - 62)
		table.insert(hutSites, v)
		X.block(v, 21)
	end
	local trees = {}
	local function tree(name: string, v: Vector2, s: number, look: Vector2?)
		local g = Props.sit(X.groundAt, W(v), 4 * s)
		local model = Instance.new("Model") -- 움직이는 나무(원작)라 통째로 옮길 수 있게 묶음
		model.Name = "WitchTree"
		Props.place(name, if look then Props.face(g, V3(look.X, 0, look.Y)) else Props.yaw(g, rnd(0, TAU)), model, V3(s, s * rnd(0.95, 1.1), s))
		model.PrimaryPart = Props.trunk(g, TRUNK[name] * s, 16 * s, model)
		if name == "GlowTree" then
			Props.gleam(g + V3(0, 10 * s, 0), model, VIOLET, 32, 1.2)
		end
		model.Parent = treesF
		table.insert(trees, model)
		X.block(v, TRUNK[name] * s + 1.2)
		X.breathe()
	end
	-- 오솔길 넷: 길가에 빛 새는 큰 나무 · 가시 아치 · 보랏빛 등불
	for k, c in land.paths do
		local s = if k % 2 == 0 then 1 else -1
		for i = 5, #c - 5, 9 do
			local d = (c[i + 1] - c[i]).Unit
			local v = c[i] + side(d) * s * rnd(13, 17)
			if X.free(v, 5) and v.Magnitude > C.clearingR + 6 then
				tree(if i % 2 == 0 then "GlowTree" elseif X.chance(0.5) then "BentTree" else "GlowTree", v, rnd(1.02, 1.28), -side(d) * s + d * rnd(-0.4, 0.4))
			end
			s = -s
		end
		for _, i in { #c - 3, #c - 21 } do
			local d = (c[i + 1] - c[i]).Unit
			X.put(f, "ThornArch", c[i], { look = d, scale = 1.12, sit = 6 })
			X.block(c[i] + side(d) * 9, 4)
			X.block(c[i] - side(d) * 9, 4)
		end
		for i = 9, #c - 6, 11 do
			local d = (c[i + 1] - c[i]).Unit
			local v = c[i] + side(d) * (if i % 2 == 0 then 7.4 else -7.4)
			if X.free(v, 1) then
				local _, cf = X.put(f, "WitchLantern", v, { look = side(d) * (if i % 2 == 0 then 1 else -1) + d * 0.2, scale = 0.95 })
				Props.gleam((cf * CFrame.new(-1.4, 6, 0)).Position, f, VIOLET, 22, 1.1)
				X.block(v, 1)
			end
		end
	end
	-- 숲: 26칸에 하나, 대신 크게(전에는 12칸마다 1,140그루라 답답했음)
	local sp = C.treeSpacing
	for gx = -WI.r - 8, WI.r + 8, sp do
		for gz = -WI.r - 8, WI.r + 8, sp do
			local v = V2(gx + rnd(-sp * 0.38, sp * 0.38), gz + rnd(-sp * 0.38, sp * 0.38))
			if v.Magnitude > C.clearingR + 5 and v.Magnitude < WI.r + 6 and land.road(v.X, v.Y) > 6 and land.edge(v.X, v.Y) > 9 and X.free(v, 7) and X.chance(0.94) then
				local k = X.rng:NextNumber()
				local name = if k < 0.17 then "GlowTree" elseif k < 0.27 then "BentTree" elseif k < 0.41 then "TwinTree" elseif k < 0.64 then "ThornTreeA" elseif k < 0.83 then "ThornTreeB" else "ThornTreeC"
				tree(name, v, if name == "ThornTreeC" then rnd(1, 1.45) else rnd(0.86, 1.18))
			end
		end
	end
	-- 나무 밑: 기어가는 뿌리 · 검은 낙엽 · 뱀처럼 감긴 덤불
	for _, t in trees do
		local p = Floor3.rel((t.PrimaryPart :: BasePart).Position)
		local a = rnd(0, TAU)
		if X.chance(0.24) then
			local v = p + dirOf(a) * rnd(9, 12)
			if X.free(v, 2) and land.road(v.X, v.Y) > 2 then
				X.put(f, "CrawlRoots", v, { look = -dirOf(a), scale = rnd(0.8, 1.15), sit = 4 })
			end
		end
		if X.chance(0.5) then
			X.put(f, if X.chance(0.45) then "LeafPile" else "LeafScatter", p + dirOf(a + 2) * rnd(5, 9), { tint = "F3F", scale = rnd(0.95, 1.6) })
		end
		if X.chance(0.2) then
			local v = p + dirOf(a + 4) * rnd(6, 11)
			if X.free(v, 3) and land.road(v.X, v.Y) > 3 then
				X.put(f, "SnakeBush", v, { scale = rnd(0.75, 1.2), sit = 3, block = 3 })
			end
		end
	end
	local base = { inner = C.clearingR + 10, r = WI.r - 6, road = 3, gap = 4, water = 6 }
	X.scatter("WITCH", 16, base, function(v)
		X.put(f, "FingerStump", v, { scale = rnd(0.7, 1.05), sit = 4, block = 5 })
	end)
	X.scatter("WITCH", 20, base, function(v)
		X.put(f, "VioletCaps", v, { scale = rnd(0.6, 1.15), sit = 2, block = 3 })
		if X.chance(0.4) then
			Props.gleam(X.ground(v) + V3(0, 4, 0), f, VIOLET, 13, 0.7)
		end
	end)
	X.scatter("WITCH", 18, base, function(v)
		X.put(f, "VineCurtain", v, { scale = rnd(0.85, 1.15), sit = 3, block = 4 })
	end)
	X.scatter("WITCH", 9, base, function(v) -- 빛 든 통나무
		local _, cf = X.put(f, "HollowLog", v, { tint = "F3F", scale = rnd(1, 1.35), sit = 5, block = 8 })
		Props.gleam((cf * CFrame.new(3, 2.6, 0)).Position, f, VIOLET, 14, 1.4)
	end)
	X.scatter("WITCH", 8, base, function(v)
		X.put(f, "CrossbowTrap", v, { scale = 0.95, sit = 3, block = 4 })
	end)
	X.scatter("WITCH", 8, base, function(v)
		X.put(f, "GuideRope", v, { scale = 1, sit = 5, block = 5 })
	end)
	X.scatter("WITCH", 7, base, function(v)
		X.put(f, "HoundBones", v, { scale = rnd(0.62, 0.78), sit = 3, block = 4 })
	end)
	X.scatter("WITCH", 6, base, function(v) -- 뿌리에 감긴 해골
		local d = dirOf(rnd(0, TAU))
		X.put(f, "LeanSkeleton", v, { look = d, scale = 1, sit = 3, block = 6 })
		X.put(f, "CrawlRoots", v - d * 4, { look = d, scale = 0.8, sit = 3 })
	end)
	X.scatter("WITCH", 8, base, function(v)
		X.put(f, "FairyNest", v, { scale = rnd(0.85, 1.1), sit = 4, block = 6 })
		Props.gleam(X.ground(v) + V3(0, 6, 0), f, VIOLET, 16, 0.9)
	end)
	X.scatter("WITCH", 60, { inner = C.clearingR - 6, r = WI.r, road = -3, gap = 0, water = 3 }, function(v)
		X.put(f, X.pick({ "LeafScatter", "LeafPile", "PebblesA" }), v, { tint = "F3F", scale = rnd(0.9, 1.6) })
	end)
	return { trees = trees, hutSites = hutSites }
end

---------------------------------------------------------------- 가시갈대 밭(자리 8): 평평하고 바위도 나무도 없음, 밟힌 길 하나
function Scene.reeds(X)
	local land, rnd = X.land, X.rnd
	local R = F.REED
	local f = X.folder("ThornReeds")
	local function spot(n: number, gap: number, fn: (Vector2) -> ())
		X.scatter("REED", n, { road = 5, gap = gap, r = R.r * 0.92 }, fn)
	end
	spot(7, 9, function(v)
		X.put(f, "ReedNest", v, { scale = rnd(0.85, 1.05), block = 6 })
	end)
	spot(9, 9, function(v)
		X.put(f, "ReedStubble", v, { scale = rnd(0.8, 1), block = 6 })
		X.put(f, "ReedBundle", v + dirOf(rnd(0, TAU)) * rnd(2, 4), { scale = rnd(0.7, 0.9), dy = 0.1 })
	end)
	spot(3, 10, function(v) -- 걸린 배낭과 천
		X.put(f, "TornPack", v, { scale = 1, block = 4 })
		X.put(f, "BentReeds", v + V2(3.5, 1), { scale = 0.95 })
	end)
	local s = 8.4
	for gx = R.at.X - R.r - 24, R.at.X + R.r + 24, s do
		for gz = R.at.Y - R.r - 24, R.at.Y + R.r + 24, s do
			local v = V2(gx + rnd(-3, 3), gz + rnd(-3, 3))
			if land.zone(v.X, v.Y) == "REED" and land.road(v.X, v.Y) > 1.2 and X.free(v, 1) then
				local k = X.rng:NextNumber()
				X.put(f, if k < 0.52 then "ThornReedA" elseif k < 0.93 then "ThornReedB" else "BentReeds", v, { scale = V3(1.05, rnd(0.78, 0.98), 1.05) * rnd(0.92, 1.1), dy = -0.1 })
			end
		end
	end
	for _ = 1, 26 do -- 길가: 짧고 드문 것
		local c = land.roads.W[X.rng:NextInteger(math.floor(#land.roads.W * 0.62), #land.roads.W)]
		local v = c + V2(0, (if X.chance(0.5) then 1 else -1) * rnd(8.5, 11))
		if land.zone(v.X, v.Y) == "REED" then
			X.put(f, X.pick({ "ReedStubble", "ThornReedB", "BentReeds" }), v, { scale = rnd(0.5, 0.75) })
		end
	end
end

---------------------------------------------------------------- 녹빛꼬리 습지(자리 11 · 12)
function Scene.swamp(X)
	local land, rnd = X.land, X.rnd
	local f = X.folder("Swamp")
	local Y = Land.WATER.N
	-- 리자드맨 마을: 못 위 널빤지 길과 기둥 움막
	local function walk(a: Vector2, b: Vector2, y: number)
		local d = (b - a).Unit
		local len = (b - a).Magnitude
		local n = math.max(1, math.floor(len / 11.6 + 0.5))
		for i = 0, n - 1 do
			X.put(f, "PlankWalk", a + d * len * (i + 0.5) / n, { look = side(d), y = y - 2 + rnd(-0.08, 0.08), scale = V3(len / n / 11.8, 1, 1), tilt = { 0, rnd(-0.012, 0.012) } })
		end
		local wa, wb = W(a, y), W(b, y)
		ramp(f, wa, wb, 6.2)
		for t = 0, len, 6 do
			X.block(a + d * t, 4.5)
		end
	end
	local function village(c: Vector2, from: Vector2, r: number, n: number, turn: number)
		local d = (c - from).Unit
		local hub = c - d * r * 0.18
		walk(from, hub, 3.1)
		local ends = {}
		for k = 1, n do
			local a = math.atan2(-d.Y, -d.X) + TAU * (k / (n + 1)) + turn
			local v = c + dirOf(a) * r * 0.62
			local to = (hub - v).Unit
			X.put(f, "LizardHut", v, { look = to, scale = rnd(0.95, 1.08), y = -1.0, block = 11 })
			walk(hub + -to * 3, v + to * 10.5, 3.1)
			table.insert(ends, v)
		end
		X.put(f, "PlankWalk", hub, { look = d, y = 1.12, scale = V3(0.9, 1, 1.5) })
		invisible(f, "Hub", CFrame.new(W(hub, 2.6)), V3(11, 1, 11))
		X.block(hub, 7)
		for _, s in { -1, 1 } do -- 들머리: 도마뱀 머리 기둥 둘
			X.put(f, "LizardPost", from - d * 4 + side(d) * s * 6.5, { look = side(d) * s, scale = rnd(0.9, 1), sit = 2, block = 3 })
		end
		local boats = 0
		for _ = 1, 60 do -- 매어 둔 갈대배 둘
			local v = c + dirOf(rnd(0, TAU)) * r * rnd(0.25, 0.8)
			if boats < 2 and land.edge(v.X, v.Y) < -6 and X.free(v, 6) then
				X.put(f, "ReedBoat", v, { scale = 0.8, y = Y - 0.75, block = 7 })
				boats += 1
			end
		end
		return ends
	end
	village(V2(150, -712), V2(70, -704), 78, 5, 0.1)
	village(V2(-172, -830), V2(-108, -806), 58, 3, 0.35)
	for _, p in { V2(13, -930), V2(-14, -640), V2(14, -455) } do
		X.put(f, "LizardPost", p, { look = V2(0, if p.X > 0 then -1 else 1), scale = 0.95, sit = 2, block = 3 })
	end
	local shore = { road = 4, water = 3, gap = 6 }
	X.scatter("N", 7, shore, function(v)
		X.put(f, "EggNest", v, { scale = rnd(0.75, 1), sit = 4, block = 5 })
	end)
	X.scatter("N", 6, shore, function(v)
		X.put(f, "FishRack", v, { scale = rnd(0.85, 1), sit = 4, block = 5 })
	end)
	X.scatter("N", 7, shore, function(v)
		X.put(f, "ShellShields", v, { scale = rnd(0.7, 0.85), sit = 3, block = 4 })
	end)
	-- 뿌리로 선 늪나무: 길 양옆에 큰 것이 늘어섬
	local function stilt(v: Vector2, big: boolean, s: number)
		local g = Props.sit(X.groundAt, W(v), 5)
		Props.place(if big then "StiltTree" else "StiltTreeB", Props.yaw(g - V3(0, 0.6, 0), rnd(0, TAU)), f, V3(s, s * rnd(0.95, 1.12), s))
		Props.trunk(g, (if big then 2.6 else 1.8) * s, 15 * s, f)
		X.block(v, (if big then 5 else 3.6) * s)
		X.breathe()
	end
	local c = land.roads.N
	for i = 8, #c - 14, 6 do
		local s = if (i // 6) % 2 == 0 then 1 else -1
		local v = c[i] + V2(s * rnd(16, 24), rnd(-4, 4))
		if X.free(v, 6) then
			stilt(v, true, rnd(1.05, 1.35))
		end
	end
	X.scatter("N", 46, { road = 9, water = -9, gap = 9 }, function(v, i)
		stilt(v, i % 5 < 3, rnd(0.9, 1.3))
	end)
	-- 물가 갈대와 연잎
	for _, p in land.pools do
		for _ = 1, math.floor(p.r * 0.75) do
			local a = rnd(0, TAU)
			for d = p.r * 0.45, p.r * 1.25, 1.6 do
				local v = p.at + dirOf(a) * d
				local e = land.edge(v.X, v.Y)
				if e > -2.4 and e < 3 then
					if X.free(v, 1.5) and land.road(v.X, v.Y) > 2.5 then
						local k = X.rng:NextNumber()
						X.put(f, if k < 0.36 then "TailReeds" elseif k < 0.68 then "TailReedsB" else "PlainReeds", v, { scale = rnd(0.95, 1.4), dy = -0.2 })
					end
					break
				end
			end
		end
		for _ = 1, math.floor(p.r / 7) do
			local v = p.at + dirOf(rnd(0, TAU)) * p.r * math.sqrt(X.rng:NextNumber()) * 0.8
			if land.edge(v.X, v.Y) < -4 and X.free(v, 2) then
				X.put(f, "LilyPads", v, { scale = V3(1.1, 1, 1.1) * rnd(0.8, 1.35), y = Y - 0.01 }) -- 잎이 물 위로 0.04 쯤 뜸(더 낮추면 물에 잠겨 테두리만 보임)
			end
		end
	end
	for i = 6, #c - 8, 3 do -- 길가에도 늘어선 꼬리 갈대
		for _, s in { -1, 1 } do
			local v = c[i] + V2(s * rnd(9.5, 15), rnd(-3, 3))
			if X.free(v, 1.5) and X.chance(0.72) then
				X.put(f, X.pick({ "TailReeds", "TailReeds", "TailReedsB", "PlainReeds" }), v, { scale = rnd(0.95, 1.35), dy = -0.15 })
			end
		end
	end
	local land2 = { road = 5, water = 3, gap = 4 }
	X.scatter("N", 16, land2, function(v)
		X.put(f, "HollowLog", v, { tint = "F3N", scale = rnd(0.9, 1.25), sit = 5, block = 7 })
	end)
	X.scatter("N", 24, land2, function(v)
		X.put(f, "MossSlab", v, { tint = "F3N", scale = rnd(0.9, 1.5), sit = 3, block = 5 })
	end)
	X.scatter("N", 40, land2, function(v)
		X.put(f, "GrassMound", v, { tint = "F3N", scale = rnd(0.9, 1.6), sit = 4 })
	end)
	X.scatter("N", 120, { road = 1, water = 1.5, gap = 1 }, function(v)
		X.put(f, X.pick({ "GrassLow", "TallGrass", "Fern", "PlainReeds", "TailReedsB" }), v, { tint = "F3N", scale = rnd(0.9, 1.5) })
	end)
	X.scatter("N", 14, land2, function(v)
		X.put(f, "Mushrooms", v, { tint = "F3N", scale = rnd(1, 1.7) })
	end)
end

---------------------------------------------------------------- 강철바위 언덕(자리 1 · 9 · 10)
function Scene.hill(X)
	local land, rnd = X.land, X.rnd
	local f = X.folder("Hill")
	local E = F.E
	local T = "F3E"
	local function onTop(v: Vector2, inset: number): boolean
		local d = v - E.at
		return d.Magnitude < land.rim(math.atan2(d.Y, d.X)) - inset and land.height(v.X, v.Y) > Land.HILL - 0.7
	end
	X.block(Floor3.ARRIVALS.E.at, 26)
	-- 비탈 셋: 양옆 바위벽에 기댄 판돌, 바위기둥 위 매 둥지
	for i, d in land.ramps do
		local s = side(d)
		for u = 236, 436, 14 do
			for _, q in { -1, 1 } do
				local w = 20.5 + math.max(0, u - 330) * 0.1
				local v = E.at + d * (u + rnd(-3, 3)) + s * q * (w - rnd(1, 4))
				local k = X.rng:NextNumber()
				if k < 0.26 then
					X.put(f, "LeanSlab", v, { look = -s * q + d * rnd(-0.5, 0.5), scale = rnd(0.42, 0.66), sit = 3 })
				elseif k < 0.62 then
					X.put(f, "TeethRocks", v, { tint = T, scale = rnd(0.45, 0.8), sit = 4 })
				elseif k < 0.85 then
					X.put(f, X.pick({ "BoulderA", "BoulderB" }), v, { tint = T, scale = rnd(0.6, 1), sit = 4 })
				end
			end
		end
		for n, u in { 292, 356 } do
			local q = if (i + n) % 2 == 0 then 1 else -1
			local v = E.at + d * u + s * q * 23
			X.put(f, "FalconNest", v, { scale = rnd(1.05, 1.3), sit = 4, block = 6 })
			X.block(v, 6)
		end
		for u = 226, 442, 12 do -- 비탈 폭 전체를 비움(들판의 나무 · 바위가 올라오지 않게)
			for _, q in { -15, 0, 15 } do
				X.block(E.at + d * u + s * q, 11)
			end
		end
		for u = 246, 418, 21 do -- 비탈 바닥에 드문드문 드러난 육각 판
			X.lay(f, if u % 2 == 0 then "HexPaveB" else "HexPaveA", E.at + d * u + s * rnd(-9, 9), rnd(0, TAU), V3(1, 1, 1) * rnd(0.62, 0.86), 0.12)
		end
		for _, q in { -1, 1 } do -- 양옆에 선 바위벽(시안 자리 10)
			for n, u in { 306, 330, 354, 378, 402, 424 } do
				local low = Land.rampFloor(u)
				local tall = Land.rampWall(u) - low + (if u > 408 then rnd(2, 5) else rnd(3, 9))
				local w = 22.5 + math.max(0, u - 330) * 0.1 + rnd(0, 2.5)
				X.put(f, ({ "CliffB", "CliffA", "CliffC" })[(n + i + q) % 3 + 1], E.at + d * u + s * q * w, { look = -s * q + d * rnd(-0.12, 0.12), tint = T, scale = V3(0.66, tall / 56, 0.62), y = low - 1.5 })
			end
		end
	end
	-- 벼랑: 서쪽(숲에서 보이는 쪽) 둘레에 바위벽
	for a = 0, 355, 9 do
		local r = math.rad(a)
		local d = dirOf(r)
		local open = true
		for _, m in land.ramps do
			local u = d:Dot(m)
			if u > 0.97 then
				open = false
			end
		end
		local v = E.at + d * (land.rim(r) + 3)
		if open and v.Magnitude < Floor3.RADIUS - 60 then
			X.put(f, X.pick({ "CliffA", "CliffB", "CliffC" }), v, { look = d, tint = T, scale = V3(1.05, rnd(0.70, 0.80), 0.9), y = 0.6, solid = false })
		end
	end
	for _, v in { V2(850, -120), V2(735, 170) } do -- 무너진 망루
		X.put(f, "WallCorner", v, { tint = T, scale = 1.35, sit = 6, block = 15 })
		X.put(f, "RuinHeap", v + V2(9, 7), { tint = T, scale = 0.9, sit = 6 })
	end
	-- 육각 기둥 무리
	local function top(road: number, gap: number, inset: number): any -- 언덕 위에만 흩뿌리는 조건
		return { r = E.r, road = road, gap = gap, tries = 30, ok = function(v)
			return onTop(v, inset)
		end }
	end
	X.scatter("E", 26, top(13, 17, 14), function(v, i)
		local name = if i % 5 < 2 then "HexColumnsA" elseif i % 5 < 4 then "HexColumnsB" else "HexColumnsC"
		X.put(f, name, v, { scale = rnd(0.85, 1.25), sit = 6, block = 11 })
	end)
	X.scatter("E", 7, top(12, 14, 18), function(v)
		X.put(f, "SteelLedge", v, { scale = rnd(0.85, 1.15), sit = 6, block = 13 })
	end)
	X.scatter("E", 12, top(10, 11, 10), function(v)
		X.put(f, "LeanSlab", v, { scale = rnd(0.6, 0.95), sit = 5, block = 8 })
	end)
	X.scatter("E", 12, top(9, 10, 12), function(v)
		X.put(f, "WindPine", v, { look = V2(rnd(-0.3, 0.3), 1), scale = rnd(0.85, 1.2), sit = 4, block = 6 })
		Props.trunk(X.ground(v), 3, 9, f)
	end)
	X.scatter("E", 5, top(10, 13, 14), function(v)
		X.put(f, "WormBoulder", v, { scale = rnd(0.9, 1.2), sit = 5, block = 10 })
	end)
	X.scatter("E", 4, top(14, 12, 14), function(v)
		X.put(f, "FalconNest", v, { scale = rnd(1.1, 1.4), sit = 4, block = 7 })
	end)
	X.scatter("E", 8, top(6, 7, 8), function(v)
		X.put(f, "SteelShield", v, { scale = rnd(0.7, 0.85), sit = 3, block = 4 })
	end)
	for i, v in { V2(886, 24), V2(690, -22), V2(560, 18) } do -- 길표시 돌무더기
		X.put(f, "SlateCairn", v, { scale = 1, sit = 3, block = 5, yaw = i })
	end
	-- 쇠사슬 난간: 큰길을 따라 벼랑 끝 전망 자리로(자리 1 · 9)
	local look = E.at + dirOf(math.pi - 0.20) * (land.rim(math.pi - 0.20) - 9)
	local trail = Land.curve({ V2(610, 12), V2(566, 26), look }, 13)
	for i = 1, #trail - 1 do
		local d = (trail[i + 1] - trail[i]).Unit
		X.put(f, "ChainRail", (trail[i] + trail[i + 1]) / 2 - side(d) * 6, { look = side(d), scale = V3((trail[i + 1] - trail[i]).Magnitude / 13, 1, 1), sit = 2 })
		X.block(trail[i], 8)
	end
	for _, q in { -34, -20.5, -7, 6.5, 20, 33.5 } do
		local a = math.pi - 0.20 + q / 296
		local d = dirOf(a)
		X.put(f, "ChainRail", E.at + d * (land.rim(a) - 3.5), { look = -d, sit = 1.5 })
	end
	X.block(look, 24)
	X.put(f, "SteelLedge", look + V2(2, 0), { scale = V3(0.8, 0.4, 0.8), look = V2(-1, 0) })
	X.put(f, "SlateCairn", look + V2(8, -14), { scale = 1.1, sit = 3, block = 5 })
	-- 바닥을 덮은 육각 판(자리 9): 큰길은 판에서 판으로 이어짐
	for i = 6, #land.roads.E, 5 do
		local v = land.roads.E[i]
		if onTop(v, 4) then
			X.lay(f, if i % 2 == 0 then "HexPaveA" else "HexPaveB", v + V2(rnd(-2, 2), rnd(-4, 4)), rnd(0, TAU), V3(1, 1, 1) * rnd(0.86, 1.02), 0.02)
			X.block(v, 11)
		end
	end
	X.scatter("E", 88, top(2, 9, 22), function(v, i)
		X.put(f, if i % 3 == 0 then "HexPaveA" else "HexPaveB", v, { scale = V3(1.05, 1, 1.05) * rnd(0.85, 1.15), dy = -0.05, block = if i % 3 == 0 then 15 else 10 })
	end)
	X.scatter("E", 40, top(2, 2, 6), function(v)
		X.put(f, X.pick({ "TeethRocks", "PebblesA", "PebblesB", "PebblesA", "DryGrass" }), v, { tint = T, scale = rnd(0.5, 1), sit = 3 })
	end)
end

---------------------------------------------------------------- 칠흑의 강어귀(자리 13 · 14)
function Scene.estuary(X)
	local land, rnd = X.land, X.rnd
	local f = X.folder("Estuary")
	local Y = Land.WATER.S
	X.block(Floor3.ARRIVALS.S.at, 22)
	-- 징검돌: 뻘길을 따라 강 건너까지
	local c = land.roads.S
	for i = 7, #c, 2 do
		local v = c[i]
		if land.zone(v.X, v.Y) == "S" or land.edge(v.X, v.Y) < 3 then
			local g = X.ground(v)
			local y = math.max(g.Y - X.O.Y - 0.86, Y - 0.8)
			local s = rnd(0.40, 0.56)
			X.put(f, "FlatRock", v + V2((if i % 4 == 3 then 1.6 else -1.6) + rnd(-0.6, 0.6), 0), { tint = "F3P", scale = V3(s, 0.62, s), y = y })
			if X.chance(0.45) then
				local q = rnd(0.18, 0.26)
				X.put(f, "FlatRock", v + V2((if i % 4 == 3 then -5 else 5) + rnd(-1, 1), rnd(-3, 3)), { tint = "F3P", scale = V3(q, 0.5, q), y = y + 0.12 })
			end
		end
	end
	-- 프로그맨 집터: 못가 마른 뻘 위 진흙 움집
	local L = Land.LAGOON
	local homes = {}
	for _, h in Land.HOMES do -- 자리는 땅을 만들 때부터 잡아 둠(X.block 은 context 에서)
		local v = h + V2(rnd(-3, 3), rnd(-3, 3))
		X.put(f, "MudDome", v, { look = (L.at - v).Unit + V2(rnd(-0.4, 0.4), rnd(-0.4, 0.4)), scale = rnd(1, 1.3), sit = 7 })
		table.insert(homes, v)
	end
	for i, h in homes do
		local d = (L.at - h).Unit
		local v = h + d * 15 + side(d) * (if i % 2 == 0 then 8 else -8)
		local _, cf = X.put(f, "FishLamp", v, { look = d, scale = 1, sit = 2, block = 2 })
		Props.gleam((cf * CFrame.new(3.4, 6.6, 0)).Position, f, rgb(196, 212, 104), 25, 1.15)
		local w = h - d * rnd(4, 9) + side(d) * (if i % 2 == 0 then -21 else 21)
		if X.free(w, 5) then
			X.put(f, if i % 2 == 0 then "HarpoonNet" else "FishTrap", w, { look = d, scale = 0.9, sit = 4, block = 6 })
		end
	end
	for k = 1, 4 do -- 부서진 배
		local v = L.at + dirOf(k * 1.5 + 0.4) * (L.r + rnd(-4, 3))
		if X.free(v, 9) then
			X.put(f, "WreckBoat", v, { scale = rnd(0.95, 1.15), sit = 5, tilt = { rnd(-0.08, 0.08), rnd(-0.12, 0.12) }, block = 9 })
		end
	end
	local dry = { road = 6, water = 6, gap = 8 }
	X.scatter("S", 3, { road = 12, water = 8, gap = 14 }, function(v)
		X.put(f, "BigFishBones", v, { scale = rnd(0.95, 1.2), sit = 6, block = 13 })
	end)
	X.scatter("S", 18, dry, function(v)
		local g = Props.sit(X.groundAt, W(v), 5)
		local s = rnd(0.85, 1.2)
		Props.place("MudTree", Props.yaw(g - V3(0, 0.4, 0), rnd(0, TAU)), f, V3(s, s * rnd(0.95, 1.1), s))
		Props.trunk(g, 2.6 * s, 14 * s, f)
		X.block(v, 4)
	end)
	X.scatter("S", 13, { road = 5, water = 0, gap = 8 }, function(v)
		X.put(f, "DriftPile", v, { scale = rnd(0.7, 1.05), sit = 5, block = 7 })
	end)
	X.scatter("S", 7, dry, function(v)
		X.put(f, X.pick({ "FishTrap", "HarpoonNet" }), v, { scale = rnd(0.8, 0.95), sit = 4, block = 5 })
	end)
	X.scatter("S", 10, { road = 5, water = 1.5, gap = 7 }, function(v)
		X.put(f, "FrogEggs", v, { scale = rnd(0.75, 1), sit = 3, block = 6 })
	end)
	-- 검은 갈대: 도랑 가장자리마다
	for _, d in land.ditches do
		for i = 3, #d - 2, 5 do
			if X.chance(0.62) then
				local t = (d[i + 1] - d[i]).Unit
				local v = d[i] + side(t) * (if X.chance(0.5) then 1 else -1) * rnd(5, 9)
				if land.zone(v.X, v.Y) == "S" and land.edge(v.X, v.Y) > 0 and land.road(v.X, v.Y) > 2 and X.free(v, 1.5) then
					X.put(f, "RotReeds", v, { scale = rnd(0.75, 1.15), dy = -0.15 })
				end
			end
		end
	end
	for k = 1, 60 do
		local v = L.at + dirOf(k / 60 * TAU + rnd(-0.05, 0.05)) * (L.r + rnd(-6, 8))
		if land.edge(v.X, v.Y) > -2 and X.free(v, 1.5) and X.chance(0.7) then
			X.put(f, "RotReeds", v, { scale = rnd(0.85, 1.25), dy = -0.2 })
		end
	end
	X.scatter("S", 40, { road = 1, water = 1, gap = 1 }, function(v)
		X.put(f, X.pick({ "RotReeds", "PebblesA", "PebblesB", "RotReeds" }), v, { tint = "F3S", scale = rnd(0.6, 1.1) })
	end)
end

---------------------------------------------------------------- 황혼의 비탈길(자리 15 · 16)
function Scene.slope(X)
	local land, rnd = X.land, X.rnd
	local f = X.folder("Slope")
	local T = "F3W"
	X.block(Floor3.ARRIVALS.W.at, 20)
	-- 순례자의 옛길: 촛불 돌기둥과 돌탑이 숲까지 이어짐
	local c = land.roads.W
	local n = 0
	for i = 7, #c - 3, 8 do
		n += 1
		local p, d = c[i], (c[i + 1] - c[i]).Unit
		local s = if n % 2 == 0 then 1 else -1
		local function at(off: number, along: number?): Vector2
			return p + side(d) * off * s + d * (along or 0)
		end
		if p.X < -300 then
			local v = at(13.5)
			local _, cf = X.put(f, "CandlePost", v, { look = -side(d) * s, scale = 0.92, sit = 2, block = 2.5 })
			Props.fire((cf * CFrame.new(0, 8.1, -1.05)).Position, f, "candle", 1)
		end
		if p.X < -478 then
			if n % 3 ~= 0 then
				X.put(f, if n % 2 == 0 then "StoneStackA" else "StoneStackB", at(-15, rnd(-6, 6)), { scale = rnd(0.75, 1.1), sit = 3, block = 4 })
			end
			if n % 2 == 0 then
				X.put(f, "StoneStackB", at(18, 12), { scale = rnd(0.8, 1.15), sit = 3, block = 4 })
			end
		end
	end
	for _, q in { { -930, 1, "Shrine" }, { -775, -1, "Shrine" }, { -585, 1, "Shrine" }, { -862, -1, "RestBench" }, { -690, 1, "RestBench" }, { -520, -1, "RestBench" }, { -965, -1, "BellPost" }, { -640, -1, "BellPost" }, { -900, -1, "StaffRow" }, { -735, 1, "StaffRow" }, { -545, 1, "StaffRow" } } do
		local v = V2(q[1], q[2] * (if q[3] == "Shrine" then 24 else 20))
		for _, dx in { 0, 9, -9, 18, -18 } do -- 자리가 차 있으면 앞뒤로 비켜서
			if X.free(v + V2(dx, 0), 4) then
				v += V2(dx, 0)
				break
			end
		end
		if X.free(v, 4) then
			local _, cf = X.put(f, q[3], v, { look = V2(0, -q[2]), scale = if q[3] == "Shrine" then 1 else 0.95, sit = 3, block = 6 })
			if q[3] == "Shrine" then
				Props.fire((cf * CFrame.new(1.6, 4.6, -2.4)).Position, f, "candle", 1.1)
				Props.fire((cf * CFrame.new(-1.3, 4.6, -2.4)).Position, f, "candle", 0.9)
			end
		end
	end
	-- 층층이 낮은 돌담, 군데군데 흙 계단
	for q = 1, #Land.TERRACE do
		for _, s in { -1, 1 } do
			local z = 17
			local stairAt = X.rng:NextInteger(2, 5)
			local k = 0
			while z < 262 do
				k += 1
				local v = V2(land.terrace(q, s * (z + 9)), s * (z + 9))
				if land.zone(v.X, v.Y) ~= "W" then
					break
				end
				local a, b = land.terrace(q, s * z), land.terrace(q, s * (z + 18))
				local d = V2(b - a, s * 18).Unit
				local foot = land.height(v.X + 7, v.Y)
				if k == stairAt then
					X.put(f, "EarthSteps", v + V2(1.5, 0), { look = V2(1, 0), y = foot - 0.1, scale = V3(1.05, Land.RISE / 8 * 1.05, 0.85), solid = false })
					ramp(f, W(V2(v.X + 8, v.Y), foot), W(V2(v.X - 6, v.Y), foot + Land.RISE + 0.5), 11)
					X.block(v, 9)
				elseif not X.chance(0.13) then
					X.put(f, "DryWall", v + V2(1.2, 0), { look = V2(d.Y, -d.X) * s, y = foot - 0.5, scale = V3(1.02, rnd(0.92, 1.12), 1) })
					X.block(v, 6)
				end
				z += 18
			end
		end
	end
	X.scatter("W", 22, { road = 9, gap = 10 }, function(v)
		X.put(f, "WindTree", v, { look = V2(rnd(-0.3, 0.3), 1), scale = rnd(0.9, 1.3), sit = 3, block = 5 })
		Props.trunk(X.ground(v), 1.6, 9, f)
	end)
	X.scatter("W", 15, { road = 14, gap = 15 }, function(v)
		X.put(f, "LedgeRock", v, { look = V2(1, rnd(-0.5, 0.5)), scale = rnd(0.7, 1.05), sit = 7, dy = -0.6, block = 12 })
	end)
	X.scatter("W", 16, { road = 10, gap = 9 }, function(v)
		X.put(f, X.pick({ "BoulderB", "BoulderC", "MossRock" }), v, { tint = T, scale = rnd(0.6, 1), sit = 5, block = 8 })
	end)
	X.scatter("W", 230, { road = 1.5, gap = 1.5 }, function(v)
		X.put(f, X.pick({ "DryGrass", "DryGrass", "DryGrass", "PebblesA" }), v, { tint = T, scale = rnd(0.9, 1.7) })
	end)
end

---------------------------------------------------------------- 조각 사원(자리 17 · 18)
function Scene.temple(X): any
	local land, rnd = X.land, X.rnd
	local f = X.folder("Temple")
	local T = "F3T"
	local at = F.TEMPLE.at
	local H = at + V2(-6, -34) -- 본전 한가운데(기둥 두 줄, 동서로 길게)
	for x = -132, 132, 15 do
		for z = -34, 34, 13.6 do
			if X.chance(0.86) then
				X.put(f, "CrackedSlabs", H + V2(x + rnd(-1, 1), z + rnd(-1, 1)), { tint = "F3TS", scale = V3(0.98, 1, 0.98), yaw = X.rng:NextInteger(0, 3) * math.pi / 2 + rnd(-0.04, 0.04), dy = -0.35 })
			end
		end
	end
	for row = -1, 1, 2 do
		for k = -5, 5 do
			local v = H + V2(k * 26 + rnd(-0.6, 0.6), row * 32)
			local r = X.rng:NextNumber()
			local keep = math.abs(k) == 5 or (k + row) % 4 == 0
			if keep or r < 0.42 then
				X.put(f, "GiantColumn", v, { scale = V3(1, rnd(0.94, 1.03), 1), sit = 3, block = 6 })
				Props.trunk(X.ground(v), 4, 46, f)
			elseif r < 0.74 then
				X.put(f, "GiantColumnBroken", v, { scale = V3(1, rnd(0.6, 1.15), 1), sit = 3, block = 6 })
				Props.trunk(X.ground(v), 4, 14, f)
			else
				X.put(f, "ColumnFallen", v + V2(0, row * 7), { look = V2(row * rnd(-0.4, 0.4), row), scale = rnd(0.95, 1.1), sit = 5, block = 11 })
			end
		end
	end
	-- 내려앉은 돔 둘과 끊긴 계단
	X.put(f, "DomeShard", H + V2(-58, -72), { look = V2(0.35, 1), scale = 1.1, sit = 8, block = 24 })
	X.put(f, "DomeShard", H + V2(78, -76), { look = V2(-0.5, 1), scale = 0.85, sit = 8, dy = -1.4, tilt = { 0.05, 0.10 }, block = 19 })
	for _, q in { { V2(152, 0), V2(-1, 0) }, { V2(8, -66), V2(0, 1) } } do
		local v = H + q[1]
		local _, cf = X.put(f, "GrandStair", v, { look = q[2], sit = 6, block = 13 })
		ramp(f, (cf * CFrame.new(0, 0.2, -14)).Position, (cf * CFrame.new(0, 16.6, 12.5)).Position, 10.4)
	end
	for _, z in { -24, 0, 24 } do -- 서쪽 끝 벽
		X.put(f, "ArchWall", H + V2(-154, z), { look = V2(1, 0), scale = if z == 0 then 1.12 else 1, sit = 6, block = 9 })
	end
	-- 석상 마당: 언덕에서 내려오는 길 양옆으로 아치 벽과 목 부러진 석상
	local foot = F.E.at + land.ramps[3] * 414
	local d = (H + V2(26, 30) - foot).Unit
	local s = side(d)
	local len = (H + V2(26, 30) - foot).Magnitude
	local court = {}
	local KIND = { "StatuePray", "HeadlessKnight", "StatueKneel", "StatuePray", "FeetPedestal", "HeadlessKnight", "StatueKneel" }
	local function statue(kind: string, v: Vector2, look: Vector2)
		if kind == "FeetPedestal" then
			X.put(f, "FeetPedestal", v, { look = look, scale = 0.72, sit = 2, block = 4.5 })
			return
		end
		local g = Props.sit(X.groundAt, W(v), 2)
		Props.place("Pedestal", Props.face(g, V3(look.X, 0, look.Y)), f, V3(0.72, 0.42, 0.72))
		local k = if kind == "HeadlessKnight" then 0.68 elseif kind == "StatueKneel" then 1.05 else 0.98
		Props.place(kind, Props.face(g + V3(0, 3.45, 0), V3(look.X, 0, look.Y)) * CFrame.Angles(0, rnd(-0.12, 0.12), 0), f, k, if kind == "HeadlessKnight" then "F3T" else nil)
		X.block(v, 4.5)
		X.breathe()
	end
	local i = 0
	for u = 14, len - 18, 25 do
		for _, q in { -1, 1 } do
			i += 1
			local v = foot + d * u + s * q * 41
			if X.free(v, 8) and land.height(v.X, v.Y) < 6 then
				if X.chance(0.78) then
					X.put(f, "ArchWall", v, { look = -s * q, scale = V3(1, rnd(0.82, 1.05), 1), sit = 6, block = 9 })
				else
					X.put(f, "BlockHeap", v, { tint = T, scale = rnd(0.8, 1.05), sit = 6, block = 9 })
				end
			end
			statue(KIND[(i - 1) % #KIND + 1], foot + d * (u + 11) + s * q * 24, -s * q + -d * 0.35)
		end
		table.insert(court, foot + d * u)
	end
	for u = 0, len + 10, 13 do -- 마당 가운데 길은 비움(흩뿌린 계단 토막이 길 한복판에 섰음)
		X.block(foot + d * u, 14)
	end
	for u = 6, len, 14 do -- 마당 바닥 돌판
		for _, q in { -16, 0, 16 } do
			local v = foot + d * u + s * q
			if X.chance(0.72) and land.height(v.X, v.Y) < 4 then
				X.put(f, "CrackedSlabs", v, { tint = "F3TS", look = d, scale = V3(0.95, 1, 0.95), dy = -0.4 })
			end
		end
	end
	local open = { road = 3, gap = 7 }
	X.scatter("TEMPLE", 9, open, function(v)
		statue(X.pick({ "StatuePray", "StatueKneel", "HeadlessKnight", "FeetPedestal" }), v, dirOf(rnd(0, TAU)))
	end)
	X.scatter("TEMPLE", 7, open, function(v) -- 쓰러진 석상
		local g = X.ground(v)
		Props.place("StatuePray", Props.yaw(g + V3(0, 1.9, 0), rnd(0, TAU)) * CFrame.Angles(-math.pi / 2 + 0.06, rnd(-0.4, 0.4), 0), f, 0.98)
		X.block(v, 5)
	end)
	X.scatter("TEMPLE", 15, { road = 2, gap = 3 }, function(v) -- 부러진 머리들
		for k = 1, X.rng:NextInteger(1, 3) do
			X.put(f, "StoneFace", v + dirOf(k * 2.1) * rnd(1.4, 2.4), { tint = T, scale = rnd(0.13, 0.2), dy = rnd(0, 0.3), tilt = { rnd(-0.7, 0.5), rnd(-0.6, 0.6) } })
		end
	end)
	X.scatter("TEMPLE", 7, open, function(v)
		X.put(f, "ColumnFallen", v, { scale = rnd(0.8, 1.05), sit = 6, block = 11 })
	end)
	X.scatter("TEMPLE", 16, open, function(v)
		X.put(f, X.pick({ "BlockHeap", "RuinHeap", "StairStub", "StumpPillar", "BlockHeap" }), v, { tint = T, scale = rnd(0.7, 1.1), sit = 6, block = 10 })
	end)
	X.scatter("TEMPLE", 60, { road = 1, gap = 1 }, function(v)
		local n = X.pick({ "CrackedSlabs", "PebblesA", "PebblesB", "DryGrass", "CrackedSlabs" })
		X.put(f, n, v, { tint = if n == "CrackedSlabs" then "F3TS" else T, scale = rnd(0.6, 1), dy = -0.2 })
	end)
	return court
end

---------------------------------------------------------------- 오크 군락지(자리 19 · 20)
function Scene.camp(X): any
	local land, rnd = X.land, X.rnd
	local f = X.folder("OrcCamp")
	local at = F.ORC.at
	local T = "F3O"
	local R = F.ORC.r * 0.82
	-- 문 넷: 숲(다리) · 언덕 비탈 · 강어귀 · 바깥 산
	local gates = {}
	for _, to in { F.WITCH.at, F.E.at + land.ramps[2] * 400, F.S.at + V2(120, -60), V2(Floor3.RADIUS, Floor3.RADIUS) } do
		table.insert(gates, (to - at).Unit)
	end
	local n = 106
	for k = 0, n - 1 do
		local d = dirOf(k / n * TAU)
		local open = false
		for _, g in gates do
			if math.acos(math.clamp(g:Dot(d), -1, 1)) * R < 21 then
				open = true
			end
		end
		if not open then
			local v = at + d * (R + rnd(-0.6, 0.6))
			local low = nil
			if not X.flat(v, 6, 5) then -- 언덕 비탈 바위벽과 만나는 곳: 바위 위로 기어오르지 않고 발치에 기대 섬
				low = land.height(v.X, v.Y)
				for a = 0, 5 do
					local q = v + dirOf(a * TAU / 6) * 6
					low = math.min(low, land.height(q.X, q.Y))
				end
			end
			X.put(f, "LogWall", v, { look = d, scale = V3(1.06, rnd(0.9, 1.12), 1), sit = 4, y = low })
			X.block(at + d * R, 5)
		end
	end
	for i, g in gates do
		local s = side(g)
		local p = at + g * R
		for _, q in { -1, 1 } do
			-- 엄니 끝이 서로 마주 보게
			local _, cf = X.put(f, "TuskGate", p + s * q * 13.5, { look = if q > 0 then -g else g, scale = 1.08, sit = 3, block = 5 })
			local post = p + s * q * 21 + g * 3
			local _, tf = X.put(f, "PostTorch", post, { look = g, tint = T, scale = 0.95, sit = 2, block = 3 })
			Props.fire((tf * CFrame.new(0, 12.6, 0)).Position, f, "torch", 0.65)
			if i <= 2 or q > 0 then
				X.put(f, "WatchTower", at + g * (R - 17) + s * q * 34, { look = -g, scale = rnd(0.95, 1.05), sit = 5, block = 8 })
			end
			local b = p + g * rnd(17, 26) + s * q * rnd(15, 25)
			X.put(f, "Barricade", b, { look = g + s * q * 0.3, scale = rnd(0.8, 0.95), sit = 4, block = 7 })
			X.put(f, "SkullPost", p + s * q * 17.5 + g * 9, { look = g, tint = T, scale = rnd(0.85, 1), sit = 2, block = 2.5 })
			_ = cf
		end
		X.put(f, "GateBeam", p, { look = g, scale = V3(1.22, 1, 1.1), y = Land.LEVEL + 15.2 })
		for u = -34, 30, 8 do
			X.block(p + g * u, 11)
		end
	end
	-- 제단: 마석 일곱 자리, 뒤에 껍질에 싸인 영웅 석상 셋(자리 20)
	local front = gates[1]
	local s = side(front)
	local _, acf = X.put(f, "OrcAltar", at, { look = front, scale = 1, y = Land.LEVEL - 0.1, block = 24 })
	local statue, heroSpots, slots = {}, {}, {}
	for k = -1, 1 do
		local v = at - front * (if k == 0 then 34 else 29) + s * k * 21
		local parts = X.put(f, "OrcHero", v, { look = front - s * k * 0.28, scale = if k == 0 then 1.16 else 1, sit = 4, block = 9 })
		for _, p in parts do
			table.insert(statue, p)
		end
		table.insert(heroSpots, X.ground(at - front * 21 + s * k * 17))
	end
	for k = 0, 6 do -- 마석 자리(블렌더 +Y = 뒤쪽부터 한 바퀴)
		local a = k / 7 * TAU
		table.insert(slots, (acf * CFrame.new(-math.sin(a) * 10.2, 4.5, math.cos(a) * 10.2)).Position)
	end
	for _, q in { -1, 1 } do
		local _, cf = X.put(f, "StoneBrazier", at + s * q * 27 - front * 6, { look = front, scale = 1.15, sit = 3, block = 6 })
		Props.fire((cf * CFrame.new(0, 9.8 * 1.15, 0)).Position, f, "basket", 2)
		X.put(f, "PebbleBasin", at + s * q * 27 + front * 13, { scale = 0.8, sit = 3, block = 6 })
	end
	X.put(f, "OfferTable", at + front * 27 + s * 11, { look = front, scale = 0.95, sit = 3, block = 8 })
	local part = invisible(f, "OrcAltarSpot", acf * CFrame.new(0, 6.6, 0), V3(5, 5, 5))
	part.CanCollide, part.CanQuery = false, false
	-- 천막과 모닥불
	local tents = 0
	local t = 0
	while tents < 15 and t < 900 do
		t += 1
		local v = at + dirOf(rnd(0, TAU)) * rnd(66, R - 26)
		if X.free(v, 14) then
			tents += 1
			X.put(f, "HideTent", v, { look = (at - v).Unit + V2(rnd(-0.6, 0.6), rnd(-0.6, 0.6)), scale = rnd(0.82, 1.08), sit = 7, block = 13 })
		end
	end
	local function fire(v: Vector2, k: number)
		local _, cf = X.put(f, "BigFire", v, { scale = k, sit = 4, block = 8 * k })
		Props.fire(cf.Position + V3(0, 1.6 * k, 0), f, "camp", 3 * k)
	end
	for _, q in { -1, 1 } do
		local v = at + front * (R - 34) + s * q * 25
		if X.free(v, 5) then
			fire(v, 0.95)
		end
	end
	X.scatter("ORC", 8, { r = R - 34, inner = 48, road = 2, gap = 9 }, function(v)
		fire(v, rnd(0.72, 0.95))
	end)
	-- 오크 살림
	local home = { r = R - 14, inner = 42, road = 2, gap = 6 }
	for _, q in { { "WarDrum", 3, 1 }, { "MeatRack", 6, 0.95 }, { "WeaponRack", 7, 0.95 }, { "OrcForge", 2, 1 }, { "SkullPost", 9, 1 }, { "Barricade", 6, 0.8 } } do
		X.scatter("ORC", q[2], home, function(v)
			X.put(f, q[1], v, { look = (at - v).Unit + V2(rnd(-0.5, 0.5), rnd(-0.5, 0.5)), tint = T, scale = q[3] * rnd(0.92, 1.06), sit = 4, block = 6 })
			if q[1] == "OrcForge" then
				Props.fire(X.ground(v) + V3(0, 4.4, 0), f, "ember", 2)
			end
		end)
	end
	X.scatter("ORC", 4, home, function(v) -- 돌덩이 수레
		X.put(f, "HandCart", v, { scale = 1.1, sit = 3, block = 7 })
		X.put(f, "DugStones", v + dirOf(rnd(0, TAU)) * 7, { tint = T, scale = 0.7, sit = 3 })
	end)
	X.scatter("ORC", 34, { r = R, inner = 24, road = 0, gap = 2 }, function(v)
		X.put(f, X.pick({ "BoneScatter", "BoneScatter", "BonePile", "PebblesA", "PebblesB" }), v, { tint = T, scale = rnd(0.7, 1.15) })
	end)
	return { part = part, statue = statue, heroSpots = heroSpots, slots = slots, face = V3(front.X, 0, front.Y) }
end

---------------------------------------------------------------- 구역 사이 빈 들과 강가
function Scene.wilds(X)
	local land, rnd = X.land, X.rnd
	local f = X.folder("Wilds")
	local T = "F3"
	local c = land.river
	for i = 6, #c - 22, 3 do -- 강가: 갈대와 물돌
		local d = (c[i + 1] - c[i]).Unit
		for _, s in { -1, 1 } do
			local v = c[i] + side(d) * s * rnd(16, 22)
			local e = land.edge(v.X, v.Y)
			local z = land.zone(v.X, v.Y)
			if e > -1.5 and e < 6 and z ~= "S" and z ~= "N" and X.free(v, 2) and X.chance(0.6) then
				local k = X.rng:NextNumber()
				X.put(f, if k < 0.5 then "PlainReeds" elseif k < 0.68 then "TailReedsB" elseif k < 0.86 then "WaterStones" else "BoulderA", v, { tint = T, scale = rnd(0.7, 1.2), sit = 2, dy = -0.2 })
			end
		end
	end
	local open = { road = 5, water = 6, gap = 8 }
	X.scatter(nil, 46, open, function(v)
		X.put(f, X.pick({ "BoulderA", "BoulderB", "BoulderC", "MossRock", "BoulderB" }), v, { tint = T, scale = rnd(0.6, 1.15), sit = 5, block = 8 })
	end)
	X.scatter(nil, 26, open, function(v)
		local g = Props.sit(X.groundAt, W(v), 3)
		local s = rnd(0.9, 1.35)
		Props.place("DeadTree", Props.yaw(g, rnd(0, TAU)), f, V3(s, s, s), T, { solid = false })
		Props.trunk(g, 1.5 * s, 9 * s, f)
		X.block(v, 3)
	end)
	X.scatter(nil, 22, open, function(v)
		X.put(f, X.pick({ "TeethRocks", "Stump", "HollowLog", "MossSlab" }), v, { tint = T, scale = rnd(0.7, 1.1), sit = 4, block = 7 })
	end)
	X.scatter(nil, 5, { road = 7, water = 8, gap = 12 }, function(v, i) -- 먼저 지나간 탐험가의 잠자리
		if i <= 3 then
			X.put(f, "LeanTo", v, { scale = 1, sit = 5, block = 9 })
			X.put(f, "Campfire", v + V2(9, 4), { scale = 1.1 })
			X.put(f, "Loot", v + V2(7, -5), { scale = 1 })
		else
			X.put(f, "LeanSkeleton", v, { scale = 1, sit = 3, block = 5 })
			X.put(f, "TornPack", v + V2(4, 3), { scale = 0.9 })
		end
	end)
	X.scatter(nil, 330, { road = 1.5, water = 3, gap = 1.5 }, function(v)
		X.put(f, X.pick({ "DryGrass", "GrassLow", "TallGrass", "DryGrass", "GrassMound", "PebblesA", "Fern" }), v, { tint = T, scale = rnd(0.8, 1.5) })
	end)
	-- 맵 둘레: 산을 넘어 밖으로 나가지 않게 보이지 않는 울타리
	local R = Floor3.RADIUS + 56
	for k = 0, 71 do
		local a, b = W(dirOf(k / 72 * TAU) * R), W(dirOf((k + 1) / 72 * TAU) * R)
		SolidGround.wall(f, a, b, X.O.Y - 8, X.O.Y + 300)
	end
end

return Scene
