-- 5층 대마경 땅 만들기(12-26 새로 씀, 시안 assets/floor5/5층_시안_*.jpg 의 자리 1~13 · 22~24). 원작 근거·설계 구분은 Config/Floor5.luau 머리말
--   가운데 = 쟁반처럼 넓적한 바위(안전지대) + 네 방향 미끄럼틀 + 갈라진 천장. 둘레 5×5 칸 = 네 협곡의 어귀가 부채꼴로 벌어진 골짜기, 그 사이로 바위 등성이가 쟁반 가까이까지 뻗음(시안 3)
--   바깥 = 협곡 미로: 지형으로 바위를 채우고 칸과 길을 파낸 뒤, 벽 선마다 절벽 판(28칸 폭)을 세우고 모서리엔 돌기둥
--     동 지옥불 · 북 망령 · 서 서리 · 남 깨진 거울. 칸 덩어리 열네 곳은 넓은 원반 땅
--   길이 끊긴 곳은 로프로 건너고(원작), 지옥불 협곡엔 한쪽이 용암 낭떠러지인 길
--   바닥 그림은 지형 재질마다 정해 둔 것(tools/floor5_mats.luau)을 client/Floor5Fx 가 내 화면에서 입힘. 소품은 Floor5Scene, 히든 필드는 Floor5Mirror
-- 돌려주는 land: folder · grid · nav · start(CFrame) · startPos · mirrors[{ field, pos, look, out }] · boss[field]{ pos, center, r } · ropes[{ a, b, postA, postB, hang }] · lavaFolder · groundAt · rng · cellField · sixthAt(비석 자리)
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Floor5 = require(ReplicatedStorage.Shared.Config.Floor5)
local GridMaze = require(script.Parent.GridMaze)
local K = require(script.Parent.Floor4Kit)
local Scene = require(script.Parent.Floor5Scene)

local Gen = {}
local P = K.Props
local terrain = Workspace.Terrain
local V3, rgb = Vector3.new, Color3.fromRGB
local M = Enum.Material
local AIR = M.Air
local TAU = math.pi * 2

-- 필드마다 지형 재질 · 절벽 판 · 모서리 기둥 · 낭떠러지 가장자리
Gen.MAT = { START = M.CrackedLava, HELLFIRE = M.CrackedLava, WRAITH = M.Limestone, FROST = M.Glacier, SHARD = M.Pavement }
local SET = {
	HELLFIRE = { wall = { "HellWallA", "HellWallB", "HellWallC" }, corner = { "HellCornerA", "HellCornerB" }, brink = { "HellBrinkA", "HellBrinkB" } },
	WRAITH = { wall = { "WailWallA", "WailWallB", "WailWallC" }, corner = { "WailCornerA", "WailCornerB" }, brink = { "WailBrink" } },
	FROST = { wall = { "FrostWallA", "FrostWallB", "FrostWallC" }, corner = { "FrostCornerA", "FrostCornerB" }, brink = { "FrostBrink" } },
	SHARD = { wall = { "ShardWallA", "ShardWallB", "ShardWallC" }, corner = { "ShardCornerA", "ShardCornerB" }, brink = { "ShardBrink" } },
}
SET.START = SET.HELLFIRE
Gen.SET = SET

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

-- 용암 판(스스로 빛나는 그림). flow = 흐르는 쪽과 빠르기: 화면이 판을 조금씩 밀다가 그림 한 장(64칸)마다 되돌려 끝없이 흐르게 함 → 흐르는 쪽으로 판이 64칸 더 길어야 끝이 안 보임
local LAVA_TILE = 64
function Gen.lava(parent: Instance, cf: CFrame, size: Vector3, flow: Vector3?, walk: boolean?): Part
	local p = newPart(parent, {
		Name = "Lava", Size = size, CFrame = cf, Material = M.Slate, MaterialVariant = "F5_Lava", Color = rgb(255, 216, 188),
		CanCollide = walk == true, CanTouch = false, CanQuery = true, -- 발밑 검사(Floor5Service)가 맞혀야 한다
	})
	p:SetAttribute("Lava", true)
	if flow then
		p:SetAttribute("Flow", flow)
		CollectionService:AddTag(p, "F5Lava")
	end
	return p
end

-- 빛 한 점: 화면(client/Floor5Fx)이 가까운 것만 켬
function Gen.glow(parent: Instance, pos: Vector3, color: Color3, range: number, bright: number, flicker: boolean?): Part
	local p = K.solid(parent, Vector3.one, CFrame.new(pos))
	p.Name, p.CanCollide, p.CanQuery = "Glow", false, false
	p:SetAttribute("C", color)
	p:SetAttribute("R", range)
	p:SetAttribute("B", bright)
	p:SetAttribute("Flick", flicker)
	CollectionService:AddTag(p, "F5Glow")
	return p
end
-- 화면이 그릴 자리만 알려 주는 부품(안개 · 빛줄기 · 용암 폭포 …)
function Gen.mark(parent: Instance, tag: string, cf: CFrame, size: Vector3, attrs: { [string]: any }?): Part
	local p = K.solid(parent, size, cf)
	p.Name, p.CanCollide, p.CanQuery = tag, false, false
	for k, v in attrs or {} do
		p:SetAttribute(k, v)
	end
	CollectionService:AddTag(p, tag)
	return p
end

-- 지형 높이: 칸(4)을 통째로 채우면 겉면이 윗변보다 2 올라오므로, 겉면을 y 에 맞추려면 y - 2.33 까지만 채우거나 파냄(12-26 잼: 찬 정도 0.25 · 0.5 · 0.75 → 겉면이 칸 밑에서 3.34 · 4.33 · 5.33)
Gen.LEVEL = -2.33
-- 둥근 단: 겉면이 딱 top 에 오게. FillCylinder 는 칸을 통째로만 채워 높이가 4 씩 튐
function Gen.pad(c: Vector3, r: number, top: number, mat: Enum.Material)
	local lo = V3(math.floor((c.X - r) / 4) * 4, math.floor((top - 2.94) / 4) * 4 - 4, math.floor((c.Z - r) / 4) * 4)
	local hi = V3(math.ceil((c.X + r) / 4) * 4, lo.Y + 16, math.ceil((c.Z + r) / 4) * 4)
	local region = Region3.new(lo, hi)
	local m, o = terrain:ReadVoxels(region, 4)
	local size = m.Size
	for x = 1, size.X do
		for z = 1, size.Z do
			local dx, dz = lo.X + x * 4 - 2 - c.X, lo.Z + z * 4 - 2 - c.Z
			if dx * dx + dz * dz <= r * r then
				for y = 1, size.Y do
					local fill = math.clamp((top - 2.34 - (lo.Y + (y - 1) * 4)) / 4, 0, 1)
					m[x][y][z], o[x][y][z] = if fill > 0.02 then mat else AIR, fill
				end
			end
		end
	end
	terrain:WriteVoxels(region, 4, m, o)
end

local HOT = rgb(255, 138, 70)
-- 용암 폭포가 걸린 절벽 판 하나(판 + 흐르는 줄기 + 빛). cf = 벽 선 위, 앞 = 길 쪽. bottom = 떨어져 닿는 높이
function Gen.lavaFall(parent: Instance, cf: CFrame, scale: Vector3?, bottom: number)
	local s = scale or Vector3.one
	P.place("LavaFall", cf, parent, s)
	P.place("LavaStream", cf, parent, s, nil, { solid = false })
	Gen.mark(parent, "F5Fall", cf * CFrame.new(0, 0, -3.4 * s.Z), Vector3.one, { Top = 47 * s.Y, Bottom = bottom, W = 7.2 * s.X })
	Gen.glow(parent, (cf * CFrame.new(0, 15, -10)).Position, HOT, 60, 0.25, true) -- 넓고 약하게: 좁고 세면 겹치는 길목에서 사람 얼굴만 하얗게 날아감(검은 바위는 그대로 어두워서)
end

---------------------------------------------------------------- 쟁반 바위 · 미끄럼틀 · 천장
local function chuteY(t: number): number -- 미끄럼틀 바닥 높이(t = 0 밑 … 1 위). 모형(tools/floor5_props.py chute_z)과 같은 식
	return Floor5.TRAY.y * (t - 0.035 * math.sin(TAU * t))
end
local CARDINAL = { { dir = V3(1, 0, 0), field = "HELLFIRE" }, { dir = V3(0, 0, -1), field = "WRAITH" }, { dir = V3(-1, 0, 0), field = "FROST" }, { dir = V3(0, 0, 1), field = "SHARD" } }
Gen.CARDINAL = CARDINAL
local HOLE = { x = 0, z = -14, a = 35, b = 27, sky = 104 } -- 천장 구멍(모형 CeilRim 과 같은 자리: 가운데 · 반지름 둘 · 테 밑단 높이)

local function buildTray(folder: Instance, O: Vector3)
	local T = Floor5.TRAY
	local f = Instance.new("Folder")
	f.Name = "Tray"
	local top = O + V3(0, T.y, 0)
	-- 윗면: 보이는 판 하나 + 딛는 판 하나
	local face = newPart(f, { Name = "TrayTop", Shape = Enum.PartType.Cylinder, Size = V3(4, 128.4, 128.4), CFrame = CFrame.new(top - V3(0, 1.88, 0)) * CFrame.Angles(0, 0, math.pi / 2), Material = M.Slate, MaterialVariant = "F5_Tray", Color = rgb(214, 190, 184), CanCollide = false, CanQuery = false, CanTouch = false })
	face:SetAttribute("Keep", true)
	K.disc(f, top, 65.5, 6)
	newPart(f, { Name = "TrayCore", Shape = Enum.PartType.Cylinder, Size = V3(58, 118, 118), CFrame = CFrame.new(O + V3(0, 23, 0)) * CFrame.Angles(0, 0, math.pi / 2), Material = M.Slate, Color = rgb(26, 24, 28), CanTouch = false })
	for k = 0, 15 do
		local a = k / 16 * TAU
		local d = V3(math.cos(a), 0, math.sin(a))
		P.place(if k % 2 == 0 then "TrayRimA" else "TrayRimB", P.face(O + d * T.r, d), f, 1, nil, { solid = false })
	end
	-- 벼랑 끝 울타리(안 보임): 미끄럼틀 머리만 트임
	for k = 0, 63 do
		local a = (k + 0.5) / 64 * TAU
		local off = math.abs((a + math.pi / 4) % (math.pi / 2) - math.pi / 4)
		if off > math.rad(10.8) then
			local d = V3(math.cos(a), 0, math.sin(a))
			K.solid(f, V3(6.9, 26, 2), P.face(top + d * 65.6 + V3(0, 10, 0), d))
		end
	end
	for _, c in CARDINAL do
		local d = c.dir :: Vector3
		local bottom = O + d * (T.r + T.slide)
		local cf = P.face(bottom, d)
		P.place("StoneSlideA", cf, f, 1, nil, { solid = false })
		P.place("StoneSlideB", cf, f, 1, nil, { solid = false })
		local n = 14
		for i = 1, n do
			local t0, t1 = (i - 1) / n, i / n
			local a, b = bottom - d * T.slide * t0 + V3(0, chuteY(t0), 0), bottom - d * T.slide * t1 + V3(0, chuteY(t1), 0)
			local seg = CFrame.lookAt((a + b) / 2, a) -- 앞 = 내려가는 쪽
			local len = (a - b).Magnitude + 0.4
			local s = K.solid(f, V3(24, 2, len), seg * CFrame.new(0, -0.9, 0))
			s.Name = "Chute"
			s.CustomPhysicalProperties = PhysicalProperties.new(1, 0.15, 0)
			s.AssemblyLinearVelocity = seg.LookVector * 14 -- 서 있기만 해도 미끄러져 내려감(거슬러 걸어 올라갈 수는 있음)
			for _, sd in { -1, 1 } do
				K.solid(f, V3(2, 20, len), seg * CFrame.new(sd * 12.4, 8, 0))
			end
		end
		for _, sd in { -1, 1 } do -- 밑 끝 옆으로 구덩이에 들어가지 못하게
			K.solid(f, V3(12, 34, 2), cf * CFrame.new(sd * 17.4, 16, 1))
		end
	end
	-- 천장: 부서진 구멍 너머 분홍빛 하늘에서 빛이 쏟아짐(시안 1)
	for _, name in { "CeilVaultA", "CeilVaultB", "CeilRimA", "CeilRimB", "CeilSky" } do
		P.place(name, CFrame.new(O), f, 1, nil, { solid = false })
	end
	Gen.mark(f, "F5Shaft", CFrame.new(O + V3(HOLE.x, HOLE.sky, HOLE.z)), Vector3.one, { A = HOLE.a, B = HOLE.b, Drop = HOLE.sky - T.y })
	for _, q in { { 0, -10, 58, 0.5 }, { 36, 30, 46, 0.15 }, { -36, 30, 46, 0.15 }, { 36, -30, 46, 0.17 }, { -36, -30, 46, 0.17 } } do
		Gen.glow(f, top + V3(q[1], 28, q[2]), rgb(255, 78, 76), q[3], q[4])
	end
	Gen.mark(f, "F5Mist", CFrame.new(O + V3(0, -2.2, 0)), V3(104, 1, 104), { Kind = "PIT" }) -- 쟁반 발치의 어둠에 고인 안개(골짜기마다 다른 것은 Scene.pit). 골짜기 안개 밑에서 끝나게: 넓게 깔면 미끄럼틀을 내려갈 때 붉은 판의 곧은 가장자리가 보였음
	f.Parent = folder
	return top
end

---------------------------------------------------------------- 협곡
function Gen.generate(seed: number)
	local rng = Random.new(seed)
	local O = Floor5.ORIGIN
	local cols, rows, C, W, H = Floor5.COLS, Floor5.ROWS, Floor5.CELL, Floor5.WALL, Floor5.WALL_H
	local GAP = C - W * 2 -- 이웃한 두 칸의 벽 선 사이
	local CUT = W + 3 -- 지형은 벽 선보다 3 물려 파냄(지형 면은 판 자리보다 2 튀어나오므로)
	local ROCK = C - CUT * 2
	local deep = Floor5.ABYSS_Y

	local old = Workspace:FindFirstChild("Floor5")
	if old then
		old:Destroy()
	end
	local function sub(name: string, parent: Instance?): Folder
		local f = Instance.new("Folder")
		f.Name = name
		f.Parent = parent
		return f
	end
	local folder = sub("Floor5")
	local lavaFolder, walls, decor, ropeFolder = sub("Lava", folder), sub("Walls", folder), sub("Decor", folder), sub("Ropes", folder)

	---------------------------------------------------------------- 미로
	local grid = GridMaze.new(cols, rows, C, O)
	local B = Floor5.TRAY.block
	local mid = math.ceil(cols / 2)
	local EXIT = { { c = B[1] + B[3], r = mid }, { c = mid, r = B[2] - 1 }, { c = B[1] - 1, r = mid }, { c = mid, r = B[2] + B[4] } } -- 동 · 북 · 서 · 남
	grid:block(B[1], B[2], B[3], B[4])
	grid:carve(rng, EXIT[1].c, EXIT[1].r, 0.14) -- 고리를 꽤 넣어 갈래가 많다(원작: 여러 갈래 길)
	for _, d in Floor5.DISCS do
		grid:openBlock(d.c, d.r, d.w, d.h)
	end
	local function center(c: number, r: number): Vector3
		return grid:cellPos(c, r)
	end
	local function skip(c: number, r: number): boolean
		return grid.skip[c * 100 + r] == true
	end
	local function inGrid(c: number, r: number): boolean
		return c >= 1 and c <= cols and r >= 1 and r <= rows
	end
	local function cellField(c: number, r: number): string
		local f = Floor5.fieldAt(center(c, r))
		return if f == nil or f == "START" then "HELLFIRE" else f
	end
	local function fieldNear(p: Vector3): string
		local c, r = grid:cellAt(p)
		return if skip(c, r) then "START" else cellField(c, r)
	end
	local function fieldToward(p: Vector3): string -- 가운데에서 본 방향의 협곡(네 골짜기 어귀의 돌기둥이 옆 협곡 것이 되지 않게)
		return Floor5.fieldOfAngle(math.deg(math.atan2(p.Z - O.Z, p.X - O.X)))
	end
	local function isExit(c: number, r: number, dc: number, dr: number): boolean -- 미끄럼틀이 닿는 어귀
		for i, e in EXIT do
			local d = CARDINAL[i].dir
			if e.c == c and e.r == r and dc == -d.X and dr == -d.Z then
				return true
			end
		end
		return false
	end
	local function open(c: number, r: number, dc: number, dr: number): boolean -- 눈으로 보기에 트였는가(어귀 포함)
		return (inGrid(c, r) and not skip(c, r) and (grid:open(c, r, dc, dr) and not skip(c + dc, r + dr) or isExit(c, r, dc, dr)))
	end
	local discOf: { [number]: any } = {}
	for _, d in Floor5.DISCS do
		for c = d.c, d.c + d.w - 1 do
			for r = d.r, d.r + d.h - 1 do
				discOf[c * 100 + r] = d
			end
		end
	end

	---------------------------------------------------------------- 끊긴 길 · 용암 낭떠러지 길 고르기
	local links = {}
	for c = 1, cols do
		for r = 1, rows do
			for _, d in { { 1, 0 }, { 0, 1 } } do
				if not skip(c, r) and open(c, r, d[1], d[2]) and not skip(c + d[1], r + d[2]) then
					table.insert(links, { c = c, r = r, dc = d[1], dr = d[2], c2 = c + d[1], r2 = r + d[2] })
				end
			end
		end
	end
	for i = #links, 2, -1 do
		local j = rng:NextInteger(1, i)
		links[i], links[j] = links[j], links[i]
	end
	local used: { [number]: string } = {} -- 칸마다 무엇이 들어섰나
	for _, e in EXIT do
		used[e.c * 100 + e.r] = "exit"
	end
	local function free(l): boolean
		return not (discOf[l.c * 100 + l.r] or discOf[l.c2 * 100 + l.r2] or used[l.c * 100 + l.r] or used[l.c2 * 100 + l.r2])
	end
	local function shut(l, s: number): boolean -- 길 옆 s 쪽 벽이 두 칸 다 막혔나
		return not open(l.c, l.r, -l.dr * s, l.dc * s) and not open(l.c2, l.r2, -l.dr * s, l.dc * s)
	end
	local ropeLinks, roads = {}, {}
	for pass = 1, 2 do -- 먼저 지옥불에 두 곳, 나머지는 아무 데나
		for _, l in links do
			local hell = cellField(l.c, l.r) == "HELLFIRE" and cellField(l.c2, l.r2) == "HELLFIRE"
			if #ropeLinks < (if pass == 1 then 2 else Floor5.ROPES) and (pass == 2 or hell) and free(l) and shut(l, 1) and shut(l, -1) and cellField(l.c, l.r) == cellField(l.c2, l.r2) then
				table.insert(ropeLinks, l)
				used[l.c * 100 + l.r], used[l.c2 * 100 + l.r2] = "rope", "rope"
			end
		end
	end
	for _, l in links do
		if #roads < Floor5.LAVA_ROADS and free(l) and cellField(l.c, l.r) == "HELLFIRE" and cellField(l.c2, l.r2) == "HELLFIRE" then
			local s = if shut(l, 1) then 1 elseif shut(l, -1) then -1 else 0
			-- 맞은편 바위를 6칸 더 파내므로 그 너머가 원반이나 구덩이면 안 됨
			local a, b = (l.c - l.dr * s) * 100 + l.r + l.dc * s, (l.c2 - l.dr * s) * 100 + l.r2 + l.dc * s
			if s ~= 0 and not discOf[a] and not discOf[b] then
				table.insert(roads, { l = l, s = s })
				used[l.c * 100 + l.r], used[l.c2 * 100 + l.r2] = "road", "road"
			end
		end
	end

	---------------------------------------------------------------- 지형: 칸마다 그 필드의 재질로 채우고 파낸다
	local size = cols * C + 120
	terrain:FillBlock(CFrame.new(O + V3(0, 60, 0)), V3(size, 200, size), AIR)
	for c = 0, cols + 1 do
		for r = 0, rows + 1 do
			local cc, rr = math.clamp(c, 1, cols), math.clamp(r, 1, rows)
			local p = center(c, r)
			for i = 0, 3 do -- 칸을 넷으로 나눠 높낮이를 줌. 쟁반 둘레는 절벽 판 꼭대기보다 높게(내려다보면 판의 빈 등이 아니라 너른 바위 등성이가 보이게), 먼 데는 들쭉날쭉(길에서 올려다본 하늘선이 자로 그은 듯하지 않게)
				local q = p + V3((i % 2 - 0.5) * C / 2, 0, (i // 2 - 0.5) * C / 2)
				local away = math.max(math.abs(q.X - O.X), math.abs(q.Z - O.Z))
				local h = if away < 200 then rng:NextNumber(56, 60) else rng:NextNumber(45, 57)
				local field = if skip(cc, rr) then Floor5.fieldOfAngle(math.deg(math.atan2(q.Z - O.Z, q.X - O.X))) else cellField(cc, rr)
				terrain:FillBlock(CFrame.new(q.X, O.Y + (h - 36) / 2, q.Z), V3(C / 2, h + 36, C / 2), Gen.MAT[field])
			end
		end
		if c % 3 == 0 then
			task.wait()
		end
	end
	local function carve(p: Vector3, sx: number, sz: number, y0: number, y1: number)
		terrain:FillBlock(CFrame.new(p.X, O.Y + (y0 + y1) / 2, p.Z), V3(sx, y1 - y0, sz), AIR)
	end
	local pit, tip = Floor5.TRAY.pit, Floor5.TRAY.tip
	-- 네 골짜기: 어귀(반너비 W + 2)에서 쟁반 쪽으로 부채꼴로 벌어짐. 남은 바위 = 협곡 사이로 뻗은 등성이 넷
	local function flare(t: number): number
		return W + 2 + (pit - t) * (tip - W - 2) / (pit - tip)
	end
	for k = 0, 3 do
		local lo = O + V3(if k % 2 == 0 then -136 else 0, -8, if k < 2 then -136 else 0)
		local region = Region3.new(lo, lo + V3(136, 80, 136))
		local m, o = terrain:ReadVoxels(region, 4)
		for x = 1, m.Size.X do
			for z = 1, m.Size.Z do
				local dx, dz = math.abs(lo.X + x * 4 - 2 - O.X), math.abs(lo.Z + z * 4 - 2 - O.Z)
				local gap = math.min(math.sqrt(dx * dx + dz * dz) - tip * 1.4142, math.min(dx, dz) - flare(math.max(dx, dz)) - 3) -- 양수 = 바위
				local keep = math.clamp(gap / 4 + 0.5, 0, 1)
				if keep < 1 then
					for y = 1, m.Size.Y do
						if keep < 0.05 then
							m[x][y][z], o[x][y][z] = AIR, 0
						else
							o[x][y][z] = math.min(o[x][y][z], keep)
						end
					end
				end
			end
		end
		terrain:WriteVoxels(region, 4, m, o)
		task.wait()
	end
	for k = 0, 3 do -- 등성이 끝에서 쟁반 발치로 흘러내린 바위: 골짜기 넷의 바닥을 가름
		local a = math.pi / 4 + k * math.pi / 2
		local d = V3(math.cos(a), 0, math.sin(a))
		for i = 0, 6 do
			local top_ = 5 + i * i * 0.9 + rng:NextNumber(0, 3)
			terrain:FillBlock(CFrame.lookAt(O + d * (62 + i * 4) + V3(0, (top_ - 10) / 2, 0), O + d * 200 + V3(0, (top_ - 10) / 2, 0)), V3(13 + rng:NextNumber(0, 5), top_ + 10, 6), if d.Z < 0 then M.Limestone else M.Pavement)
		end
	end
	local TOP, FLOOR = 70, Gen.LEVEL
	for c = 1, cols do
		for r = 1, rows do
			if not skip(c, r) then
				local p = center(c, r)
				carve(p, CUT * 2, CUT * 2, FLOOR, TOP)
				for _, d in { { 1, 0 }, { 0, 1 }, { -1, 0 }, { 0, -1 } } do
					if open(c, r, d[1], d[2]) and (d[1] + d[2] > 0 or isExit(c, r, d[1], d[2])) then
						carve(p + V3(d[1], 0, d[2]) * C / 2, if d[1] ~= 0 then ROCK + 4 else CUT * 2, if d[2] ~= 0 then ROCK + 4 else CUT * 2, FLOOR, TOP)
					end
				end
			end
		end
		task.wait()
	end
	-- 네 갈래가 다 트인 모서리의 외톨이 바위: 원반 안이면 없애고, 아니면 가는 심만 남김(둘레는 돌기둥이 가림)
	local lone = {}
	for c = 1, cols - 1 do
		for r = 1, rows - 1 do
			local a = center(c, r)
			if not (skip(c, r) or skip(c + 1, r) or skip(c, r + 1) or skip(c + 1, r + 1)) and open(c, r, 1, 0) and open(c, r + 1, 1, 0) and open(c, r, 0, 1) and open(c + 1, r, 0, 1) then
				local v = a + V3(C / 2, 0, C / 2)
				carve(v, ROCK + 4, ROCK + 4, FLOOR, TOP)
				local d = discOf[c * 100 + r]
				if not (d and d == discOf[(c + 1) * 100 + r + 1]) then
					table.insert(lone, v)
				end
			end
		end
	end
	task.wait()
	-- 바닥 고르기: 두 번 겹쳐 파낸 이음매는 땅이 한두 칸 꺼져 길을 가로지르는 골이 지므로(12-26 걸어 보고 앎. 아예 0 이 된 칸은 빠뜨려 두 줄씩 남아 있던 것을 낮에 다시 고침) 길바닥 지형을 한 높이로 맞춤
	for k = 0, 3 do
		local lo = O + V3(if k % 2 == 0 then -Floor5.HALF else 0, -8, if k < 2 then -Floor5.HALF else 0)
		local region = Region3.new(lo, lo + V3(Floor5.HALF, 12, Floor5.HALF))
		local m, o = terrain:ReadVoxels(region, 4)
		for x = 1, m.Size.X do
			for z = 1, m.Size.Z do
				local under, at = o[x][1][z], o[x][2][z]
				if o[x][3][z] < 0.2 and at < 0.98 and (at > 0.04 or under > 0.9) then -- 바로 밑이 꽉 찬 바위 = 길바닥
					if at <= 0.04 then
						m[x][2][z] = m[x][1][z]
					end
					o[x][2][z] = 0.4175
					m[x][3][z], o[x][3][z] = AIR, 0
				end
			end
		end
		terrain:WriteVoxels(region, 4, m, o)
		task.wait()
	end

	local ray = RaycastParams.new()
	ray.FilterType = Enum.RaycastFilterType.Include
	ray.FilterDescendantsInstances = { terrain }
	local function groundAt(p: Vector3): Vector3
		local hit = Workspace:Raycast(V3(p.X, O.Y + 10, p.Z), V3(0, -44, 0), ray)
		return if hit then hit.Position else V3(p.X, O.Y, p.Z)
	end

	---------------------------------------------------------------- 절벽 판
	local runs = {} -- 소품이 기대 설 벽들 { a, b, out, field }
	local turn = 0
	local function cliff(a: Vector3, b: Vector3, out: Vector3, pick: ((Vector3, Vector3) -> string?)?)
		local len = (b - a).Magnitude
		if len < 4 then
			return
		end
		local n = math.max(1, math.round(len / 30))
		local w = len / n
		local dir = (b - a).Unit
		for i = 1, n do
			local at = a + dir * (i - 0.5) * w
			local f = fieldNear(at + out * 12)
			turn += rng:NextInteger(1, 2)
			local name = pick and pick(at, out) or SET[f].wall[turn % 3 + 1]
			if f == "FROST" and rng:NextNumber() < 0.22 then
				name = "FrostFall"
			end
			local s = V3((w + 1.2) / 29.4, rng:NextNumber(0.88, 1), rng:NextNumber(0.94, 1.08))
			local cf = P.face(at, out)
			if name == "LavaFall" then
				Gen.lavaFall(walls, cf, s, 0)
				local foot = at + out * 7
				P.place("LavaPool", P.face(foot, out), walls, V3(1.1, 1, 0.95), nil, { solid = false })
				local spot = newPart(lavaFolder, { Name = "LavaSpot", Shape = Enum.PartType.Cylinder, Size = V3(1, 10, 10), CFrame = CFrame.new(foot + V3(0, 0.7, 0)) * CFrame.Angles(0, 0, math.pi / 2), Transparency = 1, CanCollide = false, CanTouch = false })
				spot:SetAttribute("Lava", true)
			else
				P.place(name, cf, walls, s)
				if string.sub(name, 1, 8) == "HellWall" and f ~= "START" and rng:NextNumber() < 0.6 then -- 검은 이끼(원작). 밀라로든이 다가오면 사라짐
					for _, m in P.place("HellMoss" .. string.sub(name, 9), cf, walls, s, nil, { solid = false }) do
						CollectionService:AddTag(m, "F5Moss")
					end
				end
			end
			table.insert(runs, { at = at, out = out, w = w, field = f })
		end
	end
	local corners: { [string]: boolean } = {}
	local function column(at: Vector3, k: number?, field: string?)
		local key = string.format("%d:%d", math.round(at.X), math.round(at.Z))
		if corners[key] then
			return
		end
		corners[key] = true
		local f = field or fieldNear(at + (at - O).Unit * 6)
		if f == "START" then
			f = fieldToward(at)
		end
		local s = (k or 1) * rng:NextNumber(1.18, 1.36)
		local list = SET[f].corner
		P.place(list[rng:NextInteger(1, #list)], P.yaw(at, rng:NextNumber(0, TAU)), walls, V3(s, rng:NextNumber(0.88, 0.99), s))
	end
	local falls = 0
	local fallsOn = {} -- 원반 땅마다 몇 줄기인지: 거울 앞은 둘까지만(다섯 줄기가 한꺼번에 걸린 판은 시안보다 배로 밝았음)
	local function pickWall(at: Vector3, out: Vector3): string? -- 지옥불 협곡 벽 몇 곳엔 용암 폭포(시안 21)
		local c, r = grid:cellAt(at + out * 12)
		if skip(c, r) or cellField(c, r) ~= "HELLFIRE" or used[c * 100 + r] then
			return nil
		end
		local d = discOf[c * 100 + r]
		local here = d and (fallsOn[d] or 0) or 0
		if falls < 24 and here < (if d and d.role == "boss" then 7 else 2) and rng:NextNumber() < (if d and d.role == "boss" then 0.6 elseif d then 0.2 else 0.05) then
			falls += 1
			if d then
				fallsOn[d] = here + 1
			end
			return "LavaFall"
		end
		return nil
	end
	-- 가로(동서) 벽 · 세로(남북) 벽을 한 줄씩 이어서: 옆 칸으로 벽이 이어지면 한 판으로
	local function sweep(alongX: boolean)
		local n1, n2 = if alongX then rows else cols, if alongX then cols else rows
		for i = 1, n1 do
			for _, s in { -1, 1 } do
				local from: number? = nil
				local function cell(j: number): (number, number)
					if alongX then
						return j, i
					end
					return i, j
				end
				local function faced(j: number): boolean -- 칸 j 의 s 쪽에 벽이 있나
					local c, r = cell(j)
					return inGrid(c, r) and not skip(c, r) and not open(c, r, if alongX then 0 else s, if alongX then s else 0)
				end
				local function joined(j: number, k: number): boolean -- j 와 j + k 사이가 트였나
					local c, r = cell(j)
					return open(c, r, if alongX then k else 0, if alongX then 0 else k)
				end
				local function flush(a: number, b: number)
					local pa, pb = center(cell(a)), center(cell(b))
					local dir = if alongX then V3(1, 0, 0) else V3(0, 0, 1)
					local out = -(if alongX then V3(0, 0, s) else V3(s, 0, 0))
					local ga, gb = joined(a, -1), joined(b, 1) -- 트인 쪽 끝 = 볼록한 모서리
					local e0 = pa - dir * (if ga then W + GAP - 1 else W - 3) - out * W
					local e1 = pb + dir * (if gb then W + GAP - 1 else W - 3) - out * W
					cliff(e0, e1, out, pickWall)
					if ga then
						column(pa - dir * (W + GAP) - out * W)
					end
					if gb then
						column(pb + dir * (W + GAP) - out * W)
					end
				end
				for j = 1, n2 + 1 do
					local on = j <= n2 and faced(j)
					if on and from and not joined(j - 1, 1) then
						flush(from, j - 1)
						from = j
					elseif on and not from then
						from = j
					elseif not on and from then
						flush(from, j - 1)
						from = nil
					end
				end
				task.wait()
			end
		end
	end
	sweep(true)
	sweep(false)
	for _, v in lone do
		terrain:FillCylinder(CFrame.new(v + V3(0, H / 2, 0)), H, 5, Gen.MAT[fieldNear(v + V3(2, 0, 2))])
		column(v, 1.3)
	end
	for _, d in CARDINAL do -- 골짜기 양옆의 절벽: 그 협곡의 벽 그대로 쟁반 코앞까지
		local dir = d.dir :: Vector3
		local side = V3(-dir.Z, 0, dir.X)
		for _, s in { -1, 1 } do
			local a, b = O + dir * pit + side * s * (W + 2), O + dir * (tip + 3) + side * s * (tip + 1)
			local along = (b - a).Unit
			local out = V3(-along.Z, 0, along.X)
			if out:Dot(side * s) > 0 then
				out = -out
			end
			local n = 3
			local w = (b - a).Magnitude / n
			for i = 1, n do
				local beside = d.field == "WRAITH" and i == 2 -- 해골 옆 판은 조금 넓혀 틈으로 지형이 안 보이게
				local cf = P.face(a + along * ((i - 0.5) * w - (if beside then 2.5 else 0)) - V3(0, 4, 0), out)
				local size = V3((w + (if beside then 6 else 1.4)) / 29.4, rng:NextNumber(1.14, 1.22), 1)
				if d.field == "HELLFIRE" and i == 2 then
					Gen.lavaFall(walls, cf, size, 2) -- 골짜기의 용암(윗면 -2)에 떨어짐
				elseif d.field ~= "WRAITH" or i > 1 then -- 망령의 어귀 쪽 한 장 자리엔 해골 절벽이 섬(Floor5Scene.pit)
					P.place(if d.field == "FROST" and i == 2 then "FrostFall" else SET[d.field].wall[(i + (if s > 0 then 1 else 0)) % 3 + 1], cf, walls, size)
				end
			end
			column(O + dir * pit + side * s * W, nil, d.field)
		end
	end
	for k = 0, 3 do -- 등성이 끝의 돌기둥
		local a = math.pi / 4 + k * math.pi / 2
		local at = O + V3(math.cos(a), 0, math.sin(a)) * (tip * 1.4142 + 3)
		local list = SET[Floor5.fieldOfAngle(math.deg(a) + (if k % 2 == 0 then -8 else 8))].corner
		P.place(list[k % #list + 1], P.yaw(at - V3(0, 4, 0), rng:NextNumber(0, TAU)), walls, V3(1.7, 1.16, 1.7))
	end
	task.wait()

	---------------------------------------------------------------- 낭떠러지: 밑은 용암(지옥불) 또는 끝 모를 어둠
	local function brinks(field: string, a: Vector3, b: Vector3, out: Vector3) -- 땅 끝에 덧대는 가장자리(a → b, out = 낭떠러지 쪽)
		local len = (b - a).Magnitude
		local n = math.max(1, math.round(len / 27))
		local w = len / n
		local list = SET[field].brink
		for i = 1, n do
			P.place(list[rng:NextInteger(1, #list)], P.face(a + (b - a).Unit * (i - 0.5) * w - V3(0, 0.22, 0), out), walls, V3((w + 1.4) / 29.4, 1, 1), nil, { solid = false })
		end
	end
	local function lower(field: string, at: Vector3, out: Vector3, w: number) -- 바닥 아래로 이어지는 벽(윗동을 반으로 눌러 씀)
		P.place(SET[field].wall[rng:NextInteger(1, 3)], P.face(at + V3(0, deep - 3, 0), out), walls, V3(w / 29.4, 0.56, 0.86), nil, { solid = false })
	end
	local function abyss(field: string, cf: CFrame, size_: Vector3, flow: Vector3, ra: Vector3, rb: Vector3)
		local p: Part
		if field == "HELLFIRE" then
			p = Gen.lava(lavaFolder, cf * CFrame.new(0, deep, 0), V3(size_.X + (if math.abs(flow.X) > 0 then LAVA_TILE else 0), 2, size_.Z + (if math.abs(flow.Z) > 0 then LAVA_TILE else 0)), flow)
			for k = -1, 1 do
				Gen.glow(lavaFolder, (cf * CFrame.new(size_.X * 0.32 * k * (if size_.X > size_.Z then 1 else 0), deep + 14, size_.Z * 0.32 * k * (if size_.X > size_.Z then 0 else 1))).Position, HOT, 60, 0.3, true)
			end
			-- 용암에서 피어올라 길 위까지 번지는 주홍 열기: 맞은편 벼랑이 그 앞에 검게 섬(시안 4 · 6)
			local wide = size_.X > size_.Z
			local n = math.max(1, math.round((if wide then size_.X else size_.Z) / 44))
			for i = 1, n do
				local t = (i - 0.5) / n - 0.5
				local o = if wide then V3(size_.X * t, 0, 0) else V3(0, 0, size_.Z * t)
				Gen.mark(lavaFolder, "F5Haze", cf * CFrame.new(o.X, deep + 13, o.Z), V3(24, 10, 24), { C = rgb(255, 108, 34), S = 58, A = 0.6 })
				Gen.mark(lavaFolder, "F5Haze", cf * CFrame.new(o.X, -2, o.Z), V3(24, 10, 24), { C = rgb(255, 100, 32), S = 50, A = 0.74 })
				Gen.glow(lavaFolder, (cf * CFrame.new(o.X, 2, o.Z)).Position, HOT, 34, 0.2, true)
			end
			Gen.mark(lavaFolder, "F5Heat", cf * CFrame.new(0, deep + 2, 0), size_, { Kind = "EMBER" })
		else
			p = newPart(lavaFolder, { Name = "Abyss", Size = V3(size_.X + 6, 2, size_.Z + 6), CFrame = cf * CFrame.new(0, deep - 1, 0), Material = M.Neon, Color = K.BLACK, CanCollide = false, CanTouch = false })
			Gen.mark(lavaFolder, "F5Mist", cf * CFrame.new(0, deep + 8, 0), V3(size_.X - 2, 1, size_.Z - 2), { Kind = if field == "FROST" then "FROST" elseif field == "SHARD" then "SHARD" else "WAIL" })
		end
		p:SetAttribute("ReturnA", ra + V3(0, 3, 0))
		p:SetAttribute("ReturnB", rb + V3(0, 3, 0))
	end
	local ropes = {}
	for _, l in ropeLinks do
		local f = cellField(l.c, l.r)
		local a, b = center(l.c, l.r), center(l.c2, l.r2)
		local dir, side = V3(l.dc, 0, l.dr), V3(-l.dr, 0, l.dc)
		local m = (a + b) / 2
		local half = GAP -- 끊긴 길이의 반(온 길이 28)
		carve(m, if l.dc ~= 0 then half * 2 else CUT * 2, if l.dr ~= 0 then half * 2 else CUT * 2, deep - 4, 2)
		local ea, eb = m - dir * half, m + dir * half
		brinks(f, ea - side * (W + 3), ea + side * (W + 3), dir)
		brinks(f, eb + side * (W + 3), eb - side * (W + 3), -dir)
		for _, s in { -1, 1 } do
			lower(f, m + side * s * W, -side * s, half * 2 + 6)
		end
		-- 용암은 길을 가로질러 흐름. cf 의 X 축 = side, Z 축 = 길
		abyss(f, CFrame.fromMatrix(V3(m.X, O.Y, m.Z), side, Vector3.yAxis), V3(W * 2 + 4, 0, half * 2 + 4), V3(2.2, 0, 0), ea - dir * 9, eb + dir * 9)
		table.insert(ropes, Scene.rope(ropeFolder, f, ea, eb, dir, side, rng))
		grid[if l.dc == 1 then "v" else "h"][l.c + l.dc][l.r + l.dr] = true -- 몬스터 길찾기에서는 막힌 길(로프를 못 건넌다)
	end
	task.wait()
	for _, q in roads do
		local l, s = q.l, q.s
		local a, b = center(l.c, l.r), center(l.c2, l.r2)
		local dir, side = V3(l.dc, 0, l.dr), V3(-l.dr * s, 0, l.dc * s)
		local m = (a + b) / 2
		local E, F, half = 8, W + 6, 42 -- 길 끝 · 맞은편 벽 선 · 길이의 반
		local cm = m + side * (E + F) / 2
		local cut = F + 2.5 - E -- 맞은편 벽 쪽으로만 더 물려 팜
		carve(m + side * (E + F + 2.5) / 2, if l.dc ~= 0 then half * 2 else cut, if l.dr ~= 0 then half * 2 else cut, deep - 4, TOP)
		for _, d in walls:GetDescendants() do -- 이 자리에 미리 세운 벽 판은 거둠(맞은편 벽을 6칸 물려 새로 세움)
			if d:IsA("BasePart") then
				local v = d.Position - m
				local x, z = v:Dot(dir), v:Dot(side)
				if math.abs(x) < half + 4 and z > W - 12 and z < F + 3 then
					d:Destroy()
				end
			end
		end
		brinks("HELLFIRE", m - dir * half + side * E, m + dir * half + side * E, side)
		for _, e in { -1, 1 } do
			brinks("HELLFIRE", m + dir * e * half + side * (E - 3), m + dir * e * half + side * (F + 3), -dir * e)
		end
		for i = -1, 1 do
			local at = m + dir * i * 28 + side * F
			if i ~= 0 or rng:NextNumber() < 0.35 then
				Gen.lavaFall(walls, P.face(at, -side), V3(1.02, rng:NextNumber(0.9, 1), 1), deep)
			else
				P.place(SET.HELLFIRE.wall[rng:NextInteger(1, 3)], P.face(at, -side), walls, V3(1.02, 1, 1))
				lower("HELLFIRE", at, -side, 30)
			end
		end
		column(m - dir * (half + 1) + side * (W + 2), 0.9)
		column(m + dir * (half + 1) + side * (W + 2), 0.9)
		abyss("HELLFIRE", CFrame.fromMatrix(V3(cm.X, O.Y, cm.Z), dir, Vector3.yAxis), V3(half * 2 + 2, 0, F - E + 8), V3(3, 0, 0), m - dir * 20 - side * 5, m + dir * 20 - side * 5)
	end
	task.wait()

	---------------------------------------------------------------- 원반 땅
	local discs = {}
	for _, d in Floor5.DISCS do
		local a, b = center(d.c, d.r), center(d.c + d.w - 1, d.r + d.h - 1)
		local ds = { def = d, center = (a + b) / 2, hx = (b.X - a.X) / 2 + W, hz = (b.Z - a.Z) / 2 + W, r = math.min(b.X - a.X, b.Z - a.Z) / 2 + W - 7 }
		-- 네 귀퉁이를 둥글린다(그 귀퉁이의 두 바깥벽이 모두 막힌 곳만)
		for _, e in { { d.c, d.r, -1, -1 }, { d.c + d.w - 1, d.r, 1, -1 }, { d.c, d.r + d.h - 1, -1, 1 }, { d.c + d.w - 1, d.r + d.h - 1, 1, 1 } } do
			if not open(e[1], e[2], e[3], 0) and not open(e[1], e[2], 0, e[4]) then
				local out = V3(-e[3], 0, -e[4]).Unit
				local corner = center(e[1], e[2]) + V3(e[3], 0, e[4]) * W
				P.place(SET[d.field].wall[rng:NextInteger(1, 3)], P.face(corner + out * 9, out), walls, V3(1.12, rng:NextNumber(0.9, 1), 1))
			end
		end
		table.insert(discs, ds)
	end

	---------------------------------------------------------------- 거울에서 나온 몬스터가 걸어 닿는 칸(로프 너머는 못 감)
	local function reachable(from: Vector3, field: string, far: number): { Vector3 }
		local sc, sr = grid:cellAt(from)
		local seen, q, head, out = { [sc * 100 + sr] = true }, { { sc, sr } }, 1, {}
		while head <= #q do
			local cur = q[head]
			head += 1
			for _, dd in GridMaze.DIRS do
				local nc, nr = cur[1] + dd[1], cur[2] + dd[2]
				if inGrid(nc, nr) and not skip(nc, nr) and not seen[nc * 100 + nr] and grid:open(cur[1], cur[2], dd[1], dd[2]) then
					seen[nc * 100 + nr] = true
					table.insert(q, { nc, nr })
					local p = center(nc, nr)
					local mark = used[nc * 100 + nr]
					if not discOf[nc * 100 + nr] and mark ~= "rope" and mark ~= "road" and cellField(nc, nr) == field and V3(p.X - from.X, 0, p.Z - from.Z).Magnitude < far then
						table.insert(out, groundAt(p))
					end
				end
			end
		end
		return out
	end

	local land = {
		folder = folder, decor = decor, walls = walls, lavaFolder = lavaFolder, grid = grid, nav = grid:nav(), rng = rng, seed = seed,
		mirrors = {} :: { any }, boss = {} :: { [string]: any }, ropes = ropes, discs = discs, links = links, roads = roads, runs = runs, used = used, discOf = discOf, exits = EXIT,
		groundAt = groundAt, cellField = cellField, reachable = reachable, center = center, open = open, skip = skip,
	} :: any
	local top = buildTray(folder, O)
	land.startPos = top
	land.start = CFrame.lookAt(top + V3(0, 3.5, 42), top + V3(0, 3.5, 0)) -- 남쪽 가장자리에서 북쪽(빛기둥 · 비석 너머 망령의 협곡)을 보고 섬
	Scene.camp(land, top)
	Scene.pit(land, Gen)
	task.wait()
	Scene.dress(land, Gen)
	folder.Parent = Workspace
	return land
end

---------------------------------------------------------------- 미리 받아 둘 모형: client/Floor5Fx.preload 가 4층에 있을 때부터 차례로 받음(처음 들어설 때 그림 없는 흰 돌로 보이지 않게)
Gen.PRELOAD = {
	CAMP = "TrayRimA TrayRimB StoneSlideA StoneSlideB CeilVaultA CeilVaultB CeilRimA CeilRimB CeilSky RopeRail RagCairn CampCauldron FurBench BigTent HideTentS CargoPile WeaponStand ClanBanner BedRoll SackCart HideRack MapBoard RedLampPost SoulStele",
	HELLFIRE = "HellWallA HellWallB HellWallC HellCornerA HellCornerB HellMossA HellMossB HellMossC HellBrinkA HellBrinkB LavaFall LavaStream LavaPool HellArch HellNeedle HellNeedleB FireVent5 RockBrazier ClawBoulder MirrorPiece BeastBones CrackSlab GreatMirror GlassHot DiscRingH BeastBed GiantHorn MeltChain FallenArms RopePost RopeLine RopeHook BrokenBridge",
	WRAITH = "WailWallA WailWallB WailWallC WailCornerA WailCornerB WailBrink WailSpan WailCliff WailCliffB LeanRock RockFall MistHole ShroudPole SwordCairn BrokenLance BrokenLanceB HorseArmour GhostLantern CrackGround GlassCold DiscRingW SoulDais SoulChains",
	FROST = "FrostWallA FrostWallB FrostWallC FrostCornerA FrostCornerB FrostBrink FrostFall IceBridge CaveGate CaveIce IceColumn IcicleBoulder SnowDrift IceBush SnowSled SnowTent FrozenHearth FrozenMirror BeastInIce",
	SHARD = "ShardWallA ShardWallB ShardWallC ShardCornerA ShardCornerB ShardBrink MirrorGate BigShard LeanShardA LeanShardB ShardHeap ShardPole BurstMirror FloatShards DiscRingS",
	MIRROR = "StandMirror WasteRock BlackFireTree BlackFireTreeB BurnStump BurntWalls BurntRoof BurntFloor BurntDoor BurntTable BurntBed DiaryDesk ColossalStele AshNeedleA AshNeedleB AshPathA AshPathB AshArch AshDrift AshCart AshTree AshExplorer HexCauseway HexCluster HexCliffA HexCliffB LavaCrust DeadAltar AltarCandles AltarGate IronFireBowl JarShelf CellarLadder OrbBox",
}
function Gen.publishPreload()
	local kit = game:GetService("ServerStorage"):FindFirstChild("DungeonKit")
	local props = kit and kit:FindFirstChild("Props")
	if not props or ReplicatedStorage:FindFirstChild("F5Preload") then
		return
	end
	local f = Instance.new("Folder")
	f.Name = "F5Preload"
	for key, names in Gen.PRELOAD do
		local lines = {}
		for _, n in string.split(names, " ") do
			local m = props:FindFirstChild(n)
			if not m then
				warn("[Floor5] 모형 없음:", n)
				continue
			end
			for _, d in m:GetDescendants() do
				if d:IsA("MeshPart") then
					table.insert(lines, d.MeshId .. " " .. d.TextureID)
				elseif d:IsA("SurfaceAppearance") then -- 빛나는 데를 고른 그림
					local uri = (d :: any).EmissiveMaskContent.Uri
					if uri then
						table.insert(lines, " " .. uri)
					end
				end
			end
		end
		local v = Instance.new("StringValue")
		v.Name, v.Value = key, table.concat(lines, "\n")
		v.Parent = f
	end
	f.Parent = ReplicatedStorage
end

return Gen
