-- 1층 수정동굴 생성기. 서버가 열릴 때(= 한 판마다) 새 시드로 지형을 만든다. (원작: 들어갈 때마다 지형이 바뀜)
-- 12-24 새 틀(사용자 「큰 네모난 넓은 맵 곳곳 천장에 수정처럼 밝은 빛」 · 시안 가 「큰길 + 네모난 방」):
--   지형(Terrain)으로 바위를 채우고 → 가운데 공동·큰길 네 갈래·네모난 방·사잇길·바깥 암흑지대를 곧게 파고 → 벽을 울퉁불퉁하게 → 천장에 빛 줄기를 건다
--   빛 줄기(사용자 「천장 빛을 4번처럼」) = ServerStorage.DungeonKit.Veins(블렌더, tools/crystal_vein.py)
-- 돌려주는 cave 객체: 칸 그래프(몬스터 길찾기), 안전지대 판정, 몬스터 자리(spots), 포탈·고정 장소 위치.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local UITheme = require(ReplicatedStorage.Shared.Config.UITheme)
local Floor1 = require(ReplicatedStorage.Shared.Config.Floor1)
local CaveProps = require(script.Parent.CaveProps)

local CaveGenerator = {}

local terrain = Workspace.Terrain
local O = Floor1.ORIGIN
local HALL, AVE, DARK, LANE = Floor1.HALL, Floor1.AVENUE, Floor1.DARK, Floor1.LANE
local MID = (DARK + Floor1.DARK_WALL) / 2 -- 암흑지대 한가운데 선
local ROCK = Enum.Material.Basalt
local V3 = Vector3.new

local DIR_VEC = {
	N = V3(0, 0, -1), -- 북 = -Z
	S = V3(0, 0, 1),
	E = V3(1, 0, 0),
	W = V3(-1, 0, 0),
}

local function dirOf(x: number, z: number): string
	if math.abs(x) >= math.abs(z) then
		return if x > 0 then "E" else "W"
	end
	return if z < 0 then "N" else "S"
end

---------------------------------------------------------------- 도구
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

-- 네모 파기(가운데 기준 좌표). 바닥은 건드리지 않는다
local function carve(x0: number, z0: number, x1: number, z1: number, h: number)
	local ax, bx = math.min(x0, x1), math.max(x0, x1)
	local az, bz = math.min(z0, z1), math.max(z0, z1)
	terrain:FillBlock(CFrame.new(O + V3((ax + bx) / 2, h / 2, (az + bz) / 2)), V3(bx - ax, h, bz - az), Enum.Material.Air)
end

-- 곧은 벽을 자연스럽게: 벽 줄기를 따라 두께·높이가 다른 바위 기둥을 덧댄다. (ax,az)→(bx,bz) = 벽 밑선, (nx,nz) = 방 안쪽
local function roughWall(rng: Random, ax: number, az: number, bx: number, bz: number, nx: number, nz: number, h: number)
	local len = math.abs(bx - ax) + math.abs(bz - az)
	local dx, dz = (bx - ax) / len, (bz - az) / len
	local yaw = math.atan2(-dz, dx)
	local t = rng:NextNumber(0, 5)
	while t < len - 3 do
		local w = math.min(rng:NextNumber(7, 16), len - t)
		if rng:NextNumber() < 0.78 then
			local d = rng:NextNumber(1.2, 3.8)
			local tall = if rng:NextNumber() < 0.55 then h + 4 else h * rng:NextNumber(0.28, 0.85)
			local x, z = ax + dx * (t + w / 2) + nx * d / 2, az + dz * (t + w / 2) + nz * d / 2
			terrain:FillBlock(CFrame.new(O + V3(x, tall / 2, z)) * CFrame.Angles(0, yaw + rng:NextNumber(-0.16, 0.16), 0) * CFrame.Angles(rng:NextNumber(-0.05, 0.05), 0, 0), V3(w, tall, d + 3), ROCK)
		end
		t += w * rng:NextNumber(0.75, 1.15)
	end
end

-- 네 벽을 한꺼번에 + 천장에 내려앉은 바위 판 몇 장
local function roughRoom(rng: Random, x0: number, z0: number, x1: number, z1: number, h: number)
	roughWall(rng, x0, z0, x1, z0, 0, 1, h)
	roughWall(rng, x0, z1, x1, z1, 0, -1, h)
	roughWall(rng, x0, z0, x0, z1, 1, 0, h)
	roughWall(rng, x1, z0, x1, z1, -1, 0, h)
	for _ = 1, math.floor((x1 - x0) * (z1 - z0) / 1300) do
		local w, d, drop = rng:NextNumber(12, 30), rng:NextNumber(12, 30), rng:NextNumber(1.5, 4)
		terrain:FillBlock(CFrame.new(O + V3(rng:NextNumber(x0, x1), h - drop / 2 + 2, rng:NextNumber(z0, z1))) * CFrame.Angles(0, rng:NextNumber(0, 3), 0), V3(w, drop + 4, d), ROCK)
	end
end

---------------------------------------------------------------- 천장 빛 줄기
local CEIL = RaycastParams.new()
CEIL.FilterType = Enum.RaycastFilterType.Include
CEIL.FilterDescendantsInstances = { terrain }

-- 세기를 더 올리면 바위보다 캐릭터 얼굴이 먼저 하얗게 탄다(12-23 「머리가 전구처럼 번쩍」) → 밝기는 바위 색으로 맞춤
local VEIN_LIGHT = { -- 바닥에 떨어지는 빛 웅덩이(SpotLight) · 둘레 바위에 번지는 빛(PointLight)
	Star = { angle = 116, bright = 1.35, glow = 44, glowB = 1.5 },
	Fork = { angle = 110, bright = 1.2, glow = 36, glowB = 1.25 },
	Long = { angle = 110, bright = 1.2, glow = 36, glowB = 1.25 },
	Edge = { angle = 114, bright = 0.9, glow = 34, glowB = 1.3 },
	Short = { angle = 100, bright = 1.2, glow = 26, glowB = 1.2 },
}

-- mode: nil = 살아 있음 / "dead" = 암흑지대(빛 없음, 잿빛) / "hall" = 희미함
local function hangVein(rng: Random, out, kind: string, cf: CFrame, scale: number, mode: string?)
	local kit = ServerStorage:FindFirstChild("DungeonKit")
	local set = kit and kit.Veins:FindFirstChild(kind)
	if not set then
		return
	end
	local pal = Floor1.VEIN
	for _, src in set:GetChildren() do
		local p = src:Clone()
		p.Size = src.Size * scale
		p.CFrame = cf * CFrame.new(src:GetAttribute("Off") * scale)
		if p.Name == "Rock" then
			p.Color = pal.rock
		else
			p.Color = if mode == "dead" then pal.dead elseif mode == "hall" then pal.hall elseif p.Name == "Core" then pal.core else pal.shard
			if mode == "dead" then
				p.Material = Enum.Material.SmoothPlastic
			else
				p:SetAttribute("BaseColor", p.Color)
				table.insert(out.crystals, p)
			end
		end
		p.Parent = out.crystalFolder
	end
	out.veins += 1
	table.insert(out.veinAt, cf.Position)
	if mode == "dead" then
		return
	end
	local L = VEIN_LIGHT[kind]
	local high = cf.Position.Y - O.Y -- 낮은 천장은 바닥이 가까워 같은 세기면 하얗게 탐 → 높이에 맞춰 줄임
	local dim = (if mode == "hall" then 0.35 else 1) * math.clamp((high / Floor1.TALL) ^ 1.7, 0.4, 1)
	local at = cf.Position - V3(0, 3.5 * scale, 0)
	if kind == "Edge" then
		at = (cf * CFrame.new(0, -4 * scale, 0)).Position
	end
	local lamp = newPart({ Name = "VeinLamp", Size = V3(1, 1, 1), Transparency = 1, CFrame = CFrame.new(at) })
	local spot = Instance.new("SpotLight")
	spot.Face = Enum.NormalId.Bottom
	spot.Angle = L.angle
	spot.Range = 60
	spot.Brightness = L.bright * dim
	local glow = Instance.new("PointLight")
	glow.Range = L.glow * scale
	glow.Brightness = L.glowB * (if mode == "hall" then 0.35 else 0.85)
	for _, l in { spot, glow } :: { any } do
		l.Shadows = false
		l.Color = if mode == "hall" then Color3.fromRGB(130, 170, 220) else Floor1.LIGHT_COLOR
		l:SetAttribute("BaseColor", l.Color)
		l.Parent = lamp
		table.insert(out.lights, l)
	end
	lamp.Parent = out.crystalFolder
end

-- 천장에 건다: 위로 쏴서 닿은 곳에 붙임
local function ceilingVein(rng: Random, out, kind: string, x: number, z: number, h: number, yaw: number?, scale: number?, mode: string?)
	local from = O + V3(x, 6, z)
	local hit = Workspace:Raycast(from, V3(0, 70, 0), CEIL)
	local y = if hit then hit.Position.Y - O.Y else h
	hangVein(rng, out, kind, CFrame.new(O + V3(x, math.min(y, h + 2) + 0.35, z)) * CFrame.Angles(0, yaw or rng:NextNumber(0, 6.28), 0), scale or 1, mode)
end

-- 벽과 천장이 만나는 모서리(시안 4번 자리). (nx,nz) = 방 안쪽
local function edgeVein(rng: Random, out, x: number, z: number, nx: number, nz: number, h: number, scale: number?)
	local yaw = math.atan2(nx, nz) -- 안쪽이 +Z 를 보게
	local cf = CFrame.new(O + V3(x + nx * 2.2, h - 1.6, z + nz * 2.2)) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(math.rad(-45), 0, 0)
	hangVein(rng, out, "Edge", cf, scale or 1, nil)
end

local function addLight(part: BasePart, range: number, brightness: number, lights: { any }, at: Vector3)
	local light = Instance.new("PointLight")
	light.Color = Floor1.LIGHT_COLOR
	light.Range = range
	light.Brightness = brightness
	light.Shadows = false
	local att = Instance.new("Attachment")
	att.Parent = part
	att.WorldPosition = at
	light.Parent = att
	light:SetAttribute("BaseColor", light.Color)
	table.insert(lights, light)
end

---------------------------------------------------------------- 큰 구조물
-- 대현자의 기념비(시안 13: 액자처럼 파인 넓은 판, 아래에 마석을 끼우는 홈 넷). 낮은 단 위에 남쪽을 보고 선다
function CaveGenerator._monument(parent: Instance): (Model, BasePart)
	local model = Instance.new("Model")
	model.Name = "대현자의 기념비"
	CaveProps.place("Dais", CFrame.new(O + V3(0, CaveProps.FLOOR - 0.2, 0)) * CFrame.Angles(0, math.pi, 0), model, V3(1.25, 1, 1.1))
	CaveProps.place(if CaveProps.has("Monument") then "Monument" else "MonumentPlate", CFrame.new(O + V3(0, CaveProps.FLOOR + 1.7, -3)) * CFrame.Angles(0, math.pi, 0), model)
	local core = newPart({ Name = "Core", Size = V3(8, 6, 2), CFrame = CFrame.new(O + V3(0, 6.5, 1.5)), Transparency = 1, Parent = model }) -- 비문 읽기 손잡이 자리(판 앞, 손 닿는 높이)
	local glow = Instance.new("PointLight")
	glow.Color = Color3.fromRGB(200, 190, 255)
	glow.Range = 22
	glow.Brightness = 0.5
	glow.Shadows = false
	local at = Instance.new("Attachment")
	at.Position = V3(0, 6, 5)
	at.Parent = core
	glow.Parent = at
	model.Parent = parent
	return model, core
end

-- 포탈 비석(사용자 「심플하게」 「손바닥 자국은 안 넣는 게 나을 듯」): 무늬 없는 닳은 돌판. 금 간 틈은 닫혀 있을 땐 그냥 어두운 금, 열리면 빛이 샘(openStele)
local CRACK_SHUT = Color3.fromRGB(84, 66, 52)
local STELE = 1.6 -- 앞에 포탈이 서도 비석이 뒤로 우뚝 보이게(12-24)
function CaveGenerator._stele(cf: CFrame, parent: Instance, dir: string): BasePart
	local stele = newPart({ Name = "PortalStele_" .. dir, Size = V3(5.6, 10, 1.8) * STELE, CFrame = cf * CFrame.new(0, 1 + 5 * STELE, 0), Transparency = 1, CanCollide = true, CanQuery = true })
	local look = CaveProps.place("Stele", cf * CFrame.new(0, CaveProps.FLOOR - 0.3, 0), stele, STELE)
	if look then
		for _, p in look:GetChildren() do
			if p.Name == "Glow" then
				p.Color = CRACK_SHUT
			end
		end
	else
		stele.Transparency, stele.Material, stele.Color = 0, Enum.Material.Slate, Color3.fromRGB(112, 100, 92)
	end
	stele:SetAttribute("Direction", dir)
	stele.Parent = parent
	return stele
end

function CaveGenerator.openStele(stele: BasePart)
	local look = stele:FindFirstChild("Stele")
	local crack = look and look:FindFirstChild("Glow") :: BasePart?
	if crack then
		crack.Material = Enum.Material.Neon
		TweenService:Create(crack, TweenInfo.new(1.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Color = Color3.fromRGB(116, 172, 255) }):Play()
	end
end

---------------------------------------------------------------- 생성
local function shuffled(rng: Random, list: { number }): { number }
	local t = table.clone(list)
	for i = #t, 2, -1 do
		local j = rng:NextInteger(1, i)
		t[i], t[j] = t[j], t[i]
	end
	return t
end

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

	-- 1) 지우고 바위로 채운다: 벽·바닥 = 현무암(금 간 바위), 밟아 다진 자리 = 판암. 이 두 재질은 지형 가운데 1층만 쓴다(SetMaterialColor 는 맵 전체에 걸림)
	terrain:SetMaterialColor(ROCK, Color3.fromRGB(130, 116, 106))
	terrain:SetMaterialColor(Enum.Material.Slate, Color3.fromRGB(116, 101, 88))
	terrain:SetMaterialColor(Enum.Material.Rock, Color3.fromRGB(88, 82, 96))
	terrain:SetMaterialColor(Enum.Material.LeafyGrass, Color3.fromRGB(70, 104, 58))
	terrain:FillBlock(CFrame.new(O + V3(0, 20, 0)), V3(half * 2 + 64, 140, half * 2 + 64), Enum.Material.Air)
	terrain:FillBlock(CFrame.new(O + V3(0, -Floor1.FLOOR_DEPTH / 2, 0)), V3(half * 2, Floor1.FLOOR_DEPTH, half * 2), ROCK)
	terrain:FillBlock(CFrame.new(O + V3(0, Floor1.WALL_TOP / 2, 0)), V3(half * 2, Floor1.WALL_TOP, half * 2), ROCK)
	task.wait()

	-- 2) 칸(길찾기 그래프). 좌표는 모두 가운데 기준
	local cells = {} :: { [number]: any }
	local nextKey = 0
	local function newCell(x: number, z: number, props)
		local cell = props or {}
		cell.key = nextKey
		cell.x, cell.z = x, z
		cell.pos = O + V3(x, 0, z)
		cell.dir = dirOf(x, z)
		cell.links = {}
		cells[nextKey] = cell
		nextKey += 1
		return cell
	end
	local edges = {}
	-- pts: a 에서 b 로 가며 밟는 점들(양 끝 칸 가운데는 빼고)
	local function link(a, b, pts: { Vector3 }?)
		if a.links[b.key] then
			return nil
		end
		local edge = { a = a, b = b, pts = pts or {} }
		a.links[b.key] = edge
		b.links[a.key] = edge
		table.insert(edges, edge)
		return edge
	end
	local function unlink(edge)
		edge.a.links[edge.b.key] = nil
		edge.b.links[edge.a.key] = nil
		table.remove(edges, table.find(edges, edge) :: number)
	end

	local center = newCell(0, 0, { isCenter = true, ring = 0, kind = "hall" })
	center.dir = "C"

	-- 큰길: 방위마다 세 칸 / 암흑지대: 한 바퀴 열여섯 칸(포탈 칸 넷 포함)
	local avenue, portalCell = {}, {}
	for _, dir in Floor1.DIRS do
		local v = DIR_VEC[dir]
		local prev = center
		avenue[dir] = {}
		for k, d in { 92, 188, 284 } do
			local cell = newCell(v.X * d, v.Z * d, { kind = "avenue", ring = if k == 1 then 2 else 2 + k })
			cell.dir = dir
			avenue[dir][k] = cell
			link(prev, cell)
			prev = cell
		end
		local cell = newCell(v.X * MID, v.Z * MID, { kind = "dark", ring = Floor1.RING_OUTER, isPortal = true })
		cell.dir = dir
		portalCell[dir] = cell
		link(prev, cell)
	end
	local loop = {}
	for _, step in { { "N", "NE", "E" }, { "E", "SE", "S" }, { "S", "SW", "W" }, { "W", "NW", "N" } } do
		local a, b = DIR_VEC[step[1]], DIR_VEC[step[3]]
		table.insert(loop, portalCell[step[1]])
		for _, t in { { 1, 0.5 }, { 1, 1 }, { 0.5, 1 } } do
			local p = a * MID * t[1] + b * MID * t[2]
			local cell = newCell(p.X, p.Z, { kind = "dark", ring = Floor1.RING_OUTER })
			table.insert(loop, cell)
		end
	end
	for i, cell in loop do
		link(cell, loop[i % #loop + 1])
	end
	local function nearestDark(x: number, z: number)
		local best, bd = nil, math.huge
		for _, c in loop do
			local d = math.abs(c.x - x) + math.abs(c.z - z)
			if d < bd then
				best, bd = c, d
			end
		end
		return best
	end

	-- 3) 네 귀퉁이 구역을 셋씩 나눠 방 자리 잡기
	local quads = {}
	for _, q in { { 1, -1 }, { 1, 1 }, { -1, 1 }, { -1, -1 } } do
		local sx, sz = q[1], q[2]
		local cw, rw = shuffled(rng, Floor1.SLOTS), shuffled(rng, Floor1.SLOTS)
		local quad = { sx = sx, sz = sz, slot = {}, cb = { AVE }, rb = { AVE } }
		for k = 1, 3 do
			quad.cb[k + 1] = quad.cb[k] + cw[k]
			quad.rb[k + 1] = quad.rb[k] + rw[k]
		end
		for i = 1, 3 do
			quad.slot[i] = {}
			for j = 1, 3 do
				-- u, v = 가운데에서 바깥으로 잰 거리(부호 없음)
				local u0, u1, v0, v1 = quad.cb[i], quad.cb[i + 1], quad.rb[j], quad.rb[j + 1]
				local W, D = u1 - u0, v1 - v0
				if i == 1 and j == 1 then -- 공동 모서리를 피해 안쪽을 물림
					if W >= D then
						u0 = math.max(u0, HALL + 2)
					end
					if D >= W then
						v0 = math.max(v0, HALL + 2)
					end
				end
				local big = W > 100 and D > 100
				local small = W < 100 and D < 100
				local wr = math.min(math.max(W - rng:NextNumber(14, 20), 44), (u1 - u0) - 12)
				local dr = math.min(math.max(D - rng:NextNumber(14, 20), 44), (v1 - v0) - 12)
				local cu = rng:NextNumber(u0 + 6 + wr / 2, u1 - 6 - wr / 2)
				local cv = rng:NextNumber(v0 + 6 + dr / 2, v1 - 6 - dr / 2)
				local empty = small and rng:NextNumber() < Floor1.EMPTY_CHANCE
				if empty then
					wr, dr = LANE * 2 + 10, LANE * 2 + 10
				end
				local ring = if i == 1 and j == 1 then 2 else math.clamp(1 + math.max(i, j), 3, 5)
				local cell = newCell(sx * cu, sz * cv, {
					kind = if empty then "turn" elseif big then "big" elseif small then "small" else "long",
					ring = ring, u0 = cu - wr / 2, u1 = cu + wr / 2, v0 = cv - dr / 2, v1 = cv + dr / 2,
					h = if big then Floor1.TALL elseif empty then Floor1.LOW - 2 else Floor1.LOW + (if small then 0 else 5),
				})
				quad.slot[i][j] = cell
			end
		end
		table.insert(quads, quad)
	end

	-- 두 칸 사이 문 자리: 겹치는 폭 안에서 고르고, 안 겹치면 꺾어서 잇는다
	local function doorAt(lo: number, hi: number): number
		return if hi - lo < LANE * 2 then (lo + hi) / 2 else rng:NextNumber(lo + LANE, hi - LANE)
	end
	-- 넓게 트인 문(반폭): 겹치는 폭을 거의 다 튼다. 아니면 사잇길 폭
	local function wideDoor(lo: number, hi: number): (number, number)
		if (hi - lo) / 2 > LANE + 3 and rng:NextNumber() < Floor1.WIDE_DOOR then
			local half = math.max(LANE, (hi - lo) / 2 * rng:NextNumber(0.68, 0.94))
			return rng:NextNumber(lo + half, hi - half), half
		end
		return doorAt(lo, hi), LANE
	end
	local digs = {} -- 나중에 한꺼번에 파는 사잇길 네모들
	local function dig(quad, u0, v0, u1, v1, h: number?)
		table.insert(digs, { quad.sx * u0, quad.sz * v0, quad.sx * u1, quad.sz * v1, h })
	end
	local function P(quad, u: number, v: number): Vector3
		return O + V3(quad.sx * u, 0, quad.sz * v)
	end
	local lanes = {} -- 빛을 걸 사잇길 가운데
	local outlets = {} -- 암흑지대로 나가는 문(소품이 막지 않게)
	-- alongU = true 면 u 방향으로 이웃한 두 칸
	local function joinSlots(quad, a, b, alongU: boolean)
		local a1, b0 = if alongU then a.u1 else a.v1, if alongU then b.u0 else b.v0
		local alo, ahi = if alongU then a.v0 else a.u0, if alongU then a.v1 else a.u1
		local blo, bhi = if alongU then b.v0 else b.u0, if alongU then b.v1 else b.u1
		local lo, hi = math.max(alo, blo), math.min(ahi, bhi)
		local pts, mid = {}, (a1 + b0) / 2
		local function pt(along: number, across: number)
			table.insert(pts, if alongU then P(quad, along, across) else P(quad, across, along))
		end
		local function box(p0, q0, p1, q1, h: number?)
			if alongU then
				dig(quad, p0, q0, p1, q1, h)
			else
				dig(quad, q0, p0, q1, p1, h)
			end
		end
		local half = LANE
		if hi - lo >= LANE * 1.6 then
			local c
			c, half = wideDoor(lo, hi)
			pt(a1 - 3, c)
			pt(b0 + 3, c)
			box(a1 - 9, c - half, b0 + 9, c + half, if half > LANE then math.min(a.h, b.h) - rng:NextNumber(2, 5) else nil)
			table.insert(lanes, { p = if alongU then P(quad, mid, c) else P(quad, c, mid), len = b0 - a1 })
		else
			local ca, cb = doorAt(alo, ahi), doorAt(blo, bhi)
			pt(a1 - 3, ca)
			pt(mid, ca)
			pt(mid, cb)
			pt(b0 + 3, cb)
			box(a1 - 9, ca - LANE, mid + LANE, ca + LANE)
			box(mid - LANE, math.min(ca, cb) - LANE, mid + LANE, math.max(ca, cb) + LANE)
			box(mid - LANE, cb - LANE, b0 + 9, cb + LANE)
			table.insert(lanes, { p = if alongU then P(quad, mid, (ca + cb) / 2) else P(quad, (ca + cb) / 2, mid), len = 40 })
		end
		local edge = link(a, b, pts)
		if edge then
			edge.half = half
		end
		return edge
	end

	-- 4) 구역 안은 미로(무작위 깊이 우선) + 샛길 조금, 큰길과 암흑지대로 몇 군데씩 튼다
	for _, quad in quads do
		local seen, stack = {}, { { rng:NextInteger(1, 3), rng:NextInteger(1, 3) } }
		seen[stack[1][1] * 10 + stack[1][2]] = true
		local function join(i, j, ni, nj)
			local a, b = quad.slot[i][j], quad.slot[ni][nj]
			if ni < i or nj < j then
				a, b = b, a
			end
			return joinSlots(quad, a, b, ni ~= i)
		end
		while #stack > 0 do
			local cur = stack[#stack]
			local options = {}
			for _, d in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
				local ni, nj = cur[1] + d[1], cur[2] + d[2]
				if ni >= 1 and ni <= 3 and nj >= 1 and nj <= 3 and not seen[ni * 10 + nj] then
					table.insert(options, { ni, nj })
				end
			end
			if #options == 0 then
				table.remove(stack)
			else
				local n = options[rng:NextInteger(1, #options)]
				seen[n[1] * 10 + n[2]] = true
				join(cur[1], cur[2], n[1], n[2])
				table.insert(stack, n)
			end
		end
		for i = 1, 3 do
			for j = 1, 3 do
				for _, d in { { 1, 0 }, { 0, 1 } } do
					local ni, nj = i + d[1], j + d[2]
					if ni <= 3 and nj <= 3 and not quad.slot[i][j].links[quad.slot[ni][nj].key] and rng:NextNumber() < Floor1.EXTRA_LOOP then
						join(i, j, ni, nj)
					end
				end
			end
		end
		-- 큰길: 세로 큰길(북·남)과 가로 큰길(동·서)에 하나씩, 가끔 하나 더 / 암흑지대도 같은 식
		local function openSide(alongU: boolean, outer: boolean)
			local order = shuffled(rng, { 1, 2, 3 })
			local want = 1 + (if rng:NextNumber() < (if outer then 0.4 else 0.8) then 1 else 0)
			for n = 1, want do
				local k = order[n]
				local cell = if alongU then quad.slot[if outer then 3 else 1][k] else quad.slot[k][if outer then 3 else 1]
				local lo, hi = if alongU then cell.v0 else cell.u0, if alongU then cell.v1 else cell.u1
				if not outer then
					lo = math.max(lo, HALL + 6)
				end
				if hi - lo >= LANE * 1.6 then
					local c, half = wideDoor(lo, hi)
					local near = if alongU then (if outer then cell.u1 else cell.u0) else (if outer then cell.v1 else cell.v0)
					local far = if outer then DARK + 9 else AVE - 9
					local function at(along, across)
						return if alongU then P(quad, along, across) else P(quad, across, along)
					end
					local target, stop
					if outer then
						stop = at(MID, c)
						target = nearestDark(stop.X - O.X, stop.Z - O.Z)
					else
						stop = at(0, c)
						local dir = if alongU then (if quad.sz < 0 then "N" else "S") else (if quad.sx > 0 then "E" else "W")
						target = avenue[dir][math.clamp(math.floor((c - HALL) / 95) + 1, 1, 3)]
					end
					local inner = if outer then near - 3 else near + 3
					if alongU then
						dig(quad, if outer then near - 9 else near + 9, c - half, far, c + half, if half > LANE then cell.h - 3 else nil)
					else
						dig(quad, c - half, if outer then near - 9 else near + 9, c + half, far, if half > LANE then cell.h - 3 else nil)
					end
					local edge = link(cell, target, { at(inner, c), stop })
					if edge then
						edge.half = half
					end
					if outer then
						local q = at(DARK, c) - O
						table.insert(outlets, { q.X, q.Z, half })
					end
					if math.abs(near - far) > 20 then
						table.insert(lanes, { p = at((near + far) / 2, c), len = math.abs(near - far) })
					end
				end
			end
		end
		openSide(true, false)
		openSide(false, false)
		openSide(true, true)
		openSide(false, true)
	end

	local function linkCount(cell)
		local n = 0
		for _ in cell.links do
			n += 1
		end
		return n
	end
	-- 방도 없이 막다른 길목은 없앤다(볼 것 없는 막힌 길). 파는 네모는 이미 적어 뒀으니 길목 자리에 작은 방을 둬서 남긴다
	for _, cell in cells do
		if cell.kind == "turn" and linkCount(cell) <= 1 then
			cell.kind = "small"
			cell.u0, cell.u1, cell.v0, cell.v1 = math.abs(cell.x) - 26, math.abs(cell.x) + 26, math.abs(cell.z) - 26, math.abs(cell.z) + 26
			cell.h = Floor1.LOW
		end
	end

	-- 5) 파기: 방 → 벽 다듬기 → 사잇길(다듬은 벽을 뚫고 지나감) → 큰길·공동·암흑지대
	local boxOf = {}
	for _, cell in cells do
		if cell.u0 then
			local sx, sz = if cell.x > 0 then 1 else -1, if cell.z > 0 then 1 else -1
			local x0, x1 = math.min(sx * cell.u0, sx * cell.u1), math.max(sx * cell.u0, sx * cell.u1)
			local z0, z1 = math.min(sz * cell.v0, sz * cell.v1), math.max(sz * cell.v0, sz * cell.v1)
			boxOf[cell.key] = { x0, z0, x1, z1 }
			cell.box = boxOf[cell.key]
			carve(x0, z0, x1, z1, cell.h)
			if cell.kind ~= "turn" then
				roughRoom(rng, x0, z0, x1, z1, cell.h)
			end
		end
	end
	for _, r in { { -AVE, -DARK, AVE, DARK }, { -DARK, -AVE, DARK, AVE } } do
		carve(r[1], r[2], r[3], r[4], Floor1.TALL)
	end
	for _, dir in Floor1.DIRS do -- 큰길 벽
		local v = DIR_VEC[dir]
		for _, side in { 1, -1 } do
			local nx, nz = v.Z * side, v.X * side -- 큰길에 수직
			roughWall(rng, v.X * (HALL + 6) - nx * AVE, v.Z * (HALL + 6) - nz * AVE, v.X * DARK - nx * AVE, v.Z * DARK - nz * AVE, nx, nz, Floor1.TALL)
		end
	end
	carve(-HALL, -HALL, HALL, HALL, Floor1.TALL)
	roughRoom(rng, -HALL, -HALL, HALL, HALL, Floor1.TALL)
	carve(-AVE + 2, -HALL - 8, AVE - 2, HALL + 8, Floor1.TALL - 4)
	carve(-HALL - 8, -AVE + 2, HALL + 8, AVE - 2, Floor1.TALL - 4)
	local W2 = Floor1.DARK_WALL
	for _, r in { { -W2, -W2, W2, -DARK }, { -W2, DARK, W2, W2 }, { -W2, -W2, -DARK, W2 }, { DARK, -W2, W2, W2 } } do
		carve(r[1], r[2], r[3], r[4], Floor1.LOW + 4)
	end
	for _, r in { { -W2, -W2, W2, -W2, 0, 1 }, { -W2, W2, W2, W2, 0, -1 }, { -W2, -W2, -W2, W2, 1, 0 }, { W2, -W2, W2, W2, -1, 0 },
		{ -DARK, -DARK, DARK, -DARK, 0, -1 }, { -DARK, DARK, DARK, DARK, 0, 1 }, { -DARK, -DARK, -DARK, DARK, -1, 0 }, { DARK, -DARK, DARK, DARK, 1, 0 } } do
		roughWall(rng, r[1], r[2], r[3], r[4], r[5], r[6], Floor1.LOW + 4)
	end
	for _, d in digs do
		carve(d[1], d[2], d[3], d[4], d[5] or Floor1.LOW - 3 - rng:NextNumber(0, 4))
	end
	for _, dir in Floor1.DIRS do -- 큰길이 암흑지대로 나가는 어귀, 비석 앞
		local v = DIR_VEC[dir]
		local nx, nz = math.abs(v.Z), math.abs(v.X)
		carve(v.X * (DARK - 10) - nx * (AVE - 3), v.Z * (DARK - 10) - nz * (AVE - 3), v.X * (W2 - 2) + nx * (AVE - 3), v.Z * (W2 - 2) + nz * (AVE - 3), Floor1.LOW + 2)
	end
	task.wait()

	-- 밟아 다져진 흙: 벽과 바닥이 같은 무늬로 뭉개지지 않게, 사람이 다니는 가운데는 흙 · 벽 밑은 바위
	local function dirt(x: number, z: number, r: number)
		terrain:FillCylinder(CFrame.new(O + V3(x, -2, z)), 4, r, Enum.Material.Slate)
	end
	for _, c in cells do
		if c.box and c.kind ~= "turn" then
			local w, d = c.box[3] - c.box[1], c.box[4] - c.box[2]
			local rx, rz = w / 2 - 11, d / 2 - 11
			for _ = 1, math.floor(w * d / 420) do
				dirt((c.box[1] + c.box[3]) / 2 + rng:NextNumber(-rx, rx), (c.box[2] + c.box[4]) / 2 + rng:NextNumber(-rz, rz), rng:NextNumber(7, 12))
			end
		end
	end
	for _, edge in edges do -- 길을 따라
		local pts = { edge.a.pos }
		for _, q in edge.pts do
			table.insert(pts, q)
		end
		table.insert(pts, edge.b.pos)
		local wide = if edge.a.kind == "avenue" or edge.b.kind == "avenue" then 9 else 6
		for i = 1, #pts - 1 do
			local len = (pts[i + 1] - pts[i]).Magnitude
			for t = 0, len, 9 do
				local q = pts[i]:Lerp(pts[i + 1], t / math.max(len, 1)) - O
				if Floor1.zoneAt(q + O) ~= "HALL" then
					dirt(q.X + rng:NextNumber(-3, 3), q.Z + rng:NextNumber(-3, 3), wide * rng:NextNumber(0.75, 1.2))
				end
			end
		end
	end

	-- 6) 포탈 비석: 큰길 끝, 바깥벽 앞
	local portals = {}
	for _, dir in Floor1.DIRS do
		local v = DIR_VEC[dir]
		local at = O + v * (W2 - 7)
		local portal = { dir = dir, cell = portalCell[dir], to = Floor1.PORTAL_TO[dir], opened = false, pos = at, facing = -v }
		portal.stele = CaveGenerator._stele(CFrame.lookAt(at, O + V3(0, at.Y - O.Y, 0)), folder, dir)
		table.insert(portals, portal)
	end

	-- 7) 고정 장소(원작): 자리는 판마다 다르지만 늘 있다
	local landmarks = {}
	local function pick(filter)
		local list = {}
		for _, c in cells do
			if c.box and not c.landmark and filter(c) then
				table.insert(list, c)
			end
		end
		table.sort(list, function(a, b)
			return a.key < b.key
		end)
		return if #list > 0 then list[rng:NextInteger(1, #list)] else nil
	end
	local junction = pick(function(c)
		return linkCount(c) == 3 and c.kind == "small"
	end) or pick(function(c)
		return linkCount(c) >= 3
	end) or pick(function()
		return true
	end)
	junction.landmark = "네모 수정 삼거리"
	local pond = pick(function(c)
		return c.kind == "long" and (c.pos - junction.pos).Magnitude > 120
	end) or pick(function(c)
		return c.kind ~= "turn"
	end)
	pond.landmark = "큰 바위 옆 연못"
	local moss = pick(function(c)
		return c.kind == "small" and (c.pos - junction.pos).Magnitude > 110 and (c.pos - pond.pos).Magnitude > 110
	end) or pick(function(c)
		return c.kind ~= "turn"
	end)
	moss.landmark = "이끼 물웅덩이"
	for _, c in { junction, pond, moss } do
		landmarks[c.landmark] = c
		local marker = newPart({ Name = "Landmark", Size = V3(1, 1, 1), Transparency = 1, CFrame = CFrame.new(c.pos + V3(0, 2, 0)) })
		marker:SetAttribute("Landmark", c.landmark)
		marker.Parent = folder
	end

	local out = { crystals = {} :: { BasePart }, lights = {} :: { any }, crystalFolder = crystalFolder, veins = 0, veinAt = {} :: { Vector3 } }
	-- 방 네 구석 가운데 문에서 가장 먼 구석(물·바위가 길을 막지 않게). 둘째 값 = 구석 쪽 방향
	local function corner(c, inX: number, inZ: number): (Vector3, Vector3)
		local bx = c.box
		local best, bestD, bestOut = nil, -1, nil
		for _, k in { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } } do
			local p = O + V3(if k[1] < 0 then bx[1] + inX else bx[3] - inX, 0, if k[2] < 0 then bx[2] + inZ else bx[4] - inZ)
			local d = math.huge
			for _, edge in c.links do
				local door = edge.pts[if edge.a == c then 1 else #edge.pts]
				if door then
					d = math.min(d, (door - p).Magnitude)
				end
			end
			if d > bestD then
				best, bestD, bestOut = p, d, V3(k[1], 0, k[2])
			end
		end
		return best :: Vector3, bestOut :: Vector3
	end
	local decor = Instance.new("Folder")
	decor.Name = "LandmarkProps"
	decor.Parent = folder
	-- 지형을 막 고친 뒤라 바닥 높이를 아직 잴 수 없음 → 적어 뒀다가 아래에서 한꺼번에 놓는다. p.Y = 바닥에서 띄우는 높이, abs = 그 높이 그대로(물가)
	local later = {}
	local function set(name: string, p: Vector3, yaw: number?, scale: any, abs: boolean?, after: ((Model) -> ())?)
		table.insert(later, { name = name, p = p, yaw = yaw or rng:NextNumber(0, 6.28), scale = scale, abs = abs, after = after })
	end
	local function setNow()
		for _, q in later do
			local y = if q.abs then 0 else CaveProps.groundY(q.p.X - O.X, q.p.Z - O.Z)
			if y > -0.4 then
				local model = CaveProps.place(q.name, CFrame.new(q.p + V3(0, y, 0)) * CFrame.Angles(0, q.yaw, 0), decor, q.scale)
				if model and q.after then
					q.after(model)
				end
			end
		end
		table.clear(later)
	end
	local function keep(c, p: Vector3, r: number) -- 다른 소품이 겹치지 않게
		c.keep = c.keep or {}
		table.insert(c.keep, { p.X - O.X, p.Z - O.Z, r })
	end
	do -- 네모 수정 삼거리: 구석에 네모난 큰 수정 무더기(길 찾는 표지)
		local p = corner(junction, 11, 11)
		keep(junction, p, 10)
		set("CubeCrystal", p, nil, 1.15, nil, function(model)
			local cube = model:FindFirstChild("Cube") :: BasePart?
			if cube then
				cube:SetAttribute("BaseColor", cube.Color)
				table.insert(out.crystals, cube)
				addLight(cube, 26, 1.3, out.lights, p + V3(0, 12, 0))
			end
		end)
	end
	do -- 큰 바위 옆 연못
		local b = pond.box
		local w, d = math.min(34, (b[3] - b[1]) * 0.42), math.min(28, (b[4] - b[2]) * 0.4)
		local p, away = corner(pond, w / 2 + 5, d / 2 + 5)
		terrain:FillBlock(CFrame.new(p + V3(0, -1.6, 0)), V3(w + 7, 3.2, d + 7), Enum.Material.LeafyGrass)
		terrain:FillBlock(CFrame.new(p + V3(0, -2, 0)) * CFrame.Angles(0, 0.12, 0), V3(w, 4, d), Enum.Material.Air)
		terrain:FillBlock(CFrame.new(p + V3(0, -2.5, 0)) * CFrame.Angles(0, 0.12, 0), V3(w, 3, d), Enum.Material.Water)
		keep(pond, p, math.max(w, d) / 2 + 3)
		pond.water = p
		-- 큰 바위는 벽 쪽 구석(방 가운데로 두면 몬스터가 걸림), 방 쪽 물가엔 낮은 돌과 풀
		set("MossRock", p + V3(away.X * w * 0.4, 0.8, away.Z * d * 0.4), nil, 1.05, true)
		set("WaterStones", p + V3(0, 0.5, -away.Z * (d / 2 + 0.5)), if away.Z > 0 then 0 else math.pi, 1.15, true)
		set("WaterStones", p + V3(-away.X * (w / 2 + 0.5), 0.5, 0), math.pi / 2, 1.05, true)
		set("StepStones", p + V3(-away.X * w * 0.16, -1.05, -away.Z * d * 0.12), 0.5, 1.1, true)
		for _ = 1, 7 do
			local a = rng:NextNumber(0, 6.28)
			set("GrassTuft", p + V3(math.cos(a) * (w / 2 + 1.6), -0.1, math.sin(a) * (d / 2 + 1.6)), nil, rng:NextNumber(0.9, 1.4))
		end
	end
	do -- 이끼 물웅덩이
		local p, away = corner(moss, 17, 16)
		terrain:FillCylinder(CFrame.new(p.X, O.Y - 1, p.Z), 2, 14, Enum.Material.LeafyGrass)
		terrain:FillBlock(CFrame.new(p + V3(1, -1.2, 1)) * CFrame.Angles(0, 0.5, 0), V3(14, 2.4, 10), Enum.Material.Air)
		terrain:FillBlock(CFrame.new(p + V3(1, -1.6, 1)) * CFrame.Angles(0, 0.5, 0), V3(14, 1.6, 10), Enum.Material.Water)
		keep(moss, p, 14)
		moss.water = p
		set("Mushrooms", p + V3(away.X * 11, 0, away.Z * 3), nil, 1.25)
		set("Mushrooms", p + V3(away.X * 4, 0, away.Z * 11.5), nil, 0.95)
		set("StoneBowl", p + V3(-away.X * 9.5, 0, away.Z * 6), nil, 1)
		set("WaterStones", p + V3(-away.X * 2, 0.6, -away.Z * 7), if away.Z > 0 then 0 else math.pi, 1, true)
		for _ = 1, 8 do
			local a = rng:NextNumber(0, 6.28)
			set("GrassTuft", p + V3(math.cos(a) * rng:NextNumber(8.5, 12), 0, math.sin(a) * rng:NextNumber(8, 11)), nil, rng:NextNumber(0.8, 1.3))
		end
	end

	-- 지형을 고친 직후에는 충돌 판정이 아직 갱신되지 않아 천장 찾기(레이캐스트)가 빗나간다
	for _ = 1, 4 do
		task.wait()
	end
	setNow()

	-- 8) 천장 빛 줄기
	for _, cell in cells do
		local b = cell.box
		if b then
			local w, d = b[3] - b[1], b[4] - b[2]
			local cx, cz = (b[1] + b[3]) / 2, (b[2] + b[4]) / 2
			local along = if w >= d then 0 else math.pi / 2
			local function edgeOn(n: number)
				local side = rng:NextInteger(1, 4)
				for _ = 1, n do
					side = side % 4 + 1
					local t = rng:NextNumber(0.3, 0.7)
					if side == 1 then
						edgeVein(rng, out, b[1] + w * t, b[2], 0, 1, cell.h)
					elseif side == 2 then
						edgeVein(rng, out, b[3], b[2] + d * t, -1, 0, cell.h)
					elseif side == 3 then
						edgeVein(rng, out, b[1] + w * t, b[4], 0, -1, cell.h)
					else
						edgeVein(rng, out, b[1], b[2] + d * t, 1, 0, cell.h)
					end
				end
			end
			if cell.kind == "big" then
				ceilingVein(rng, out, "Star", cx + rng:NextNumber(-10, 10), cz + rng:NextNumber(-10, 10), cell.h, nil, 1.25)
				for _, k in { { -0.3, -0.28 }, { 0.3, 0.3 }, { 0.3, -0.3 }, { -0.28, 0.31 } } do
					ceilingVein(rng, out, if rng:NextNumber() < 0.5 then "Fork" else "Long", cx + w * k[1], cz + d * k[2], cell.h, nil, 1.1)
				end
				edgeOn(2)
			elseif cell.kind == "long" then
				for _, k in { -0.25, 0.25 } do
					ceilingVein(rng, out, if k < 0 then "Fork" else "Long", cx + (if w >= d then w * k else rng:NextNumber(-6, 6)), cz + (if w >= d then rng:NextNumber(-6, 6) else d * k), cell.h, along + rng:NextNumber(-0.5, 0.5))
				end
				edgeOn(1)
			elseif cell.kind == "small" then
				ceilingVein(rng, out, if rng:NextNumber() < 0.5 then "Fork" else "Long", cx, cz, cell.h, nil, 0.95)
				edgeOn(1)
			else
				ceilingVein(rng, out, "Short", cx, cz, cell.h)
			end
		elseif cell.kind == "avenue" then
			ceilingVein(rng, out, "Star", cell.x, cell.z, Floor1.TALL, nil, 1.2)
		elseif cell.kind == "dark" then
			ceilingVein(rng, out, if cell.isPortal then "Star" elseif rng:NextNumber() < 0.5 then "Fork" else "Long", cell.x, cell.z, Floor1.LOW + 4, nil, 1, "dead")
		end
	end
	for _, dir in Floor1.DIRS do -- 큰길 사이사이
		local v = DIR_VEC[dir]
		for _, d in { 140, 236 } do
			ceilingVein(rng, out, "Long", v.X * d, v.Z * d, Floor1.TALL, (if v.X ~= 0 then 0 else math.pi / 2) + rng:NextNumber(-0.4, 0.4), 1.1)
		end
	end
	for _, lane in lanes do
		if lane.len > 22 then
			ceilingVein(rng, out, "Short", lane.p.X - O.X, lane.p.Z - O.Z, Floor1.LOW - 5, nil, 0.9)
		end
	end
	for _, k in { { -24, -24 }, { 24, 24 }, { 24, -24 }, { -24, 24 } } do
		ceilingVein(rng, out, "Short", k[1], k[2], Floor1.TALL, nil, 1, "hall")
	end

	local _, monument = CaveGenerator._monument(folder)
	folder.Parent = Workspace

	---------------------------------------------------------------- 몬스터 자리: 방 하나에 한 무리, 큰 방은 두 자리
	local spots = {}
	for _, c in cells do
		if not c.isCenter and not c.isPortal and c.kind ~= "turn" and not (c.kind == "avenue" and c.ring == 2) then
			local zone = if c.ring <= Floor1.RING_CENTER then "center" else c.dir
			if c.kind == "big" then
				local b = c.box
				local dx, dz = (b[3] - b[1]) * 0.24, (b[4] - b[2]) * 0.24
				local s = if rng:NextNumber() < 0.5 then 1 else -1
				for _, k in { 1, -1 } do
					local p = c.pos + V3(dx * k, 0, dz * k * s)
					table.insert(spots, { k = #spots + 1, cell = c, pos = p, zone = dirOf(p.X - O.X, p.Z - O.Z), kind = c.kind, spread = 12 })
				end
			else
				table.insert(spots, { k = #spots + 1, cell = c, pos = c.pos, zone = zone, kind = c.kind, spread = if c.kind == "long" then 12 else 9 })
			end
		end
	end

	-- 9) 안을 채운다(Config 가 아니라 CaveProps 에 규칙). 물 위 천장엔 뿌리와 이끼
	local function ceil(x: number, z: number, h: number): number
		local hit = Workspace:Raycast(O + V3(x, 6, z), V3(0, 80, 0), CEIL)
		return if hit then math.min(hit.Position.Y - O.Y, h + 2) else h
	end
	for _, c in { pond, moss } do
		for _, k in if c == pond then { { -8, 3 }, { 9, -4 } } else { { 2, 3 }, { -9, -6 } } do
			local x, z = c.water.X - O.X + k[1], c.water.Z - O.Z + k[2]
			set("RootCeiling", O + V3(x, ceil(x, z, c.h) + 0.5, z), nil, 1.25, true)
		end
	end
	setNow()
	local props = CaveProps.decorate(rng, {
		cells = cells, spots = spots, portals = portals, folder = folder, veinAt = out.veinAt, ceil = ceil, dirs = DIR_VEC, avenue = avenue, outlets = outlets,
	})

	---------------------------------------------------------------- cave 객체
	local cave = {
		seed = seed,
		cells = cells,
		center = center,
		edges = edges,
		spots = spots,
		portals = portals,
		landmarks = landmarks,
		crystals = out.crystals,
		lights = out.lights,
		veins = out.veins,
		props = props,
		monument = monument,
		folder = folder,
		distCache = {},
	}

	function cave.isSafe(_self, pos: Vector3): boolean
		return Floor1.zoneAt(pos) == "HALL"
	end

	function cave.cellAt(_self, pos: Vector3)
		local x, z = pos.X - O.X, pos.Z - O.Z
		local ax, az = math.abs(x), math.abs(z)
		local m = math.max(ax, az)
		if m <= HALL then
			return center
		elseif m >= DARK then
			return nearestDark(x, z)
		elseif math.min(ax, az) <= AVE then
			return avenue[dirOf(x, z)][math.clamp(math.floor((m - HALL) / 95) + 1, 1, 3)]
		end
		for _, quad in quads do
			if quad.sx * x > 0 and quad.sz * z > 0 then
				local i = if ax < quad.cb[2] then 1 elseif ax < quad.cb[3] then 2 else 3
				local j = if az < quad.rb[2] then 1 elseif az < quad.rb[3] then 2 else 3
				return quad.slot[i][j]
			end
		end
		return center
	end

	-- 목표 칸까지의 거리표 (몬스터는 가운데 공동을 지나가지 않는다). 길 길이로 잰다
	local function distMap(target)
		local cached = cave.distCache[target.key]
		local now = os.clock()
		if cached and now - cached.t < 1 then
			return cached.dist
		end
		local dist = { [target.key] = 0 }
		local open = { target }
		while #open > 0 do -- 칸이 예순 개 남짓이라 가장 가까운 것 찾기도 그냥 훑는다
			local bi = 1
			for i = 2, #open do
				if dist[open[i].key] < dist[open[bi].key] then
					bi = i
				end
			end
			local cur = table.remove(open, bi) :: any
			for k, edge in cur.links do
				local nb = if edge.a == cur then edge.b else edge.a
				if not nb.isCenter then
					local d = dist[cur.key] + edge.len
					if dist[k] == nil then
						dist[k] = d
						table.insert(open, nb)
					elseif d < dist[k] then
						dist[k] = d
					end
				end
			end
		end
		cave.distCache[target.key] = { t = now, dist = dist }
		return dist
	end
	for _, edge in edges do
		local p, len = edge.a.pos, 0
		for _, q in edge.pts do
			len += (q - p).Magnitude
			p = q
		end
		edge.len = len + (edge.b.pos - p).Magnitude
	end
	cave.distMap = distMap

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
		local best, bestEdge, bd = nil, nil, math.huge
		for k, edge in fromCell.links do
			local d = dist[k]
			if d ~= nil and d + edge.len < bd then
				best, bestEdge, bd = if edge.a == fromCell then edge.b else edge.a, edge, d + edge.len
			end
		end
		if not best or dist[fromCell.key] == nil then
			return fromCell.pos
		end
		-- 길을 점들로 늘어놓는다. outward = fromCell 에서 나가는 쪽
		local function pathOf(edge, outward: boolean)
			local far = if edge.a == fromCell then edge.b else edge.a
			local pts = { fromCell.pos }
			local n = #edge.pts
			for i = 1, n do
				table.insert(pts, edge.pts[if edge.a == fromCell then i else n + 1 - i])
			end
			table.insert(pts, far.pos)
			if not outward then
				local rev = {}
				for i = #pts, 1, -1 do
					table.insert(rev, pts[i])
				end
				return rev
			end
			return pts
		end
		local here = V3(fromPos.X, O.Y, fromPos.Z)
		local function nearestOn(pts)
			local at, ad, point = 1, math.huge, pts[1]
			for i = 1, #pts - 1 do
				local a, ab = pts[i], pts[i + 1] - pts[i]
				local q = a + ab * math.clamp((here - a):Dot(ab) / math.max(ab:Dot(ab), 0.01), 0, 1)
				local d = (here - q).Magnitude
				if d < ad - 0.5 then
					at, ad, point = i, d, q
				end
			end
			return at, ad, point
		end
		local bx = fromCell.box
		if bx and here.X - O.X > bx[1] and here.X - O.X < bx[3] and here.Z - O.Z > bx[2] and here.Z - O.Z < bx[4] then
			-- 방 안은 트여 있으니 나갈 문으로 바로. 문을 이미 지났으면(문 자리가 방 안쪽인 방) 그대로 바깥으로
			local pts = pathOf(bestEdge, true)
			local at, ad = nearestOn(pts)
			if at >= 2 and ad < 6 then
				return pts[at + 1]
			end
			return if (pts[2] - here).Magnitude < 4 and pts[3] then pts[3] else pts[2]
		end
		-- 사잇길·큰길·암흑지대: 지금 어느 길 위에 있는지 찾아 그 길을 따라간다(모퉁이를 가로지르다 벽에 걸리지 않게)
		local pts = pathOf(bestEdge, true)
		local at, ad, point = nearestOn(pts)
		if ad > 3 then
			for _, edge in fromCell.links do
				if edge ~= bestEdge then
					local other = pathOf(edge, false)
					local i, d, q = nearestOn(other)
					if d < ad - 3 then
						pts, at, ad, point = other, i, d, q
					end
				end
			end
		end
		local goal = pts[at + 1]
		if (goal - here).Magnitude < 4 and pts[at + 2] then
			return pts[at + 2]
		elseif ad > 6 and (goal - point).Magnitude > 1 then -- 길에서 벗어나 있으면 먼저 길로
			return point + (goal - point).Unit * math.min(6, (goal - point).Magnitude)
		end
		return goal
	end

	-- 원작처럼 시작 위치는 무작위 (단, 빛이 있는 방에서)
	function cave.randomStart(_self, avoid: { [number]: boolean }?)
		local candidates, any = {}, {}
		for k, cell in cells do
			if cell.box and cell.ring >= 3 and not cell.landmark then
				table.insert(any, cell)
				if not (avoid and avoid[k]) then
					table.insert(candidates, cell)
				end
			end
		end
		if #candidates == 0 then
			candidates = any
		end
		local cell = candidates[math.random(1, #candidates)]
		return cell.pos + V3(0, 3.5, 0), cell
	end

	return cave
end

CaveGenerator.dirOf = dirOf
CaveGenerator.DIR_VEC = DIR_VEC

return CaveGenerator
