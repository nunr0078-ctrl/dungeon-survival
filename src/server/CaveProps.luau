-- 1층 수정동굴 안을 채우는 소품. 모형 = ServerStorage.DungeonKit.Props (블렌더 tools/cave_props.py + 트리포, 시안 assets/floor1/1층_시안_소품*.jpg)
-- 원칙(사용자 12-24 「넓게, 최대한 좁아 보이지 않는 게 포인트」): 방 한가운데와 다니는 길은 비우고 벽·구석을 따라 놓는다.
--   북 = 고블린 살림 · 동 = 칼날늑대 굴 · 남 = 구울 자리 · 서 = 노움 돌무더기 · 가운데 둘레 = 먼저 온 탐험가의 흔적
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Floor1 = require(ReplicatedStorage.Shared.Config.Floor1)

local CaveProps = {}

local O = Floor1.ORIGIN
local V3 = Vector3.new

-- 몸이 부딪히는 것(큰 돌만). 나머지는 밟고 지나감 → 싸우다 걸리적거리지 않게
local SOLID = {}
for _, n in { "Pillar", "PillarBroken", "Dais", "RubbleWall", "CaveIn", "FlatRock", "BoulderA", "BoulderB", "BoulderC", "StalagmiteA", "StalagmiteB",
	"Column", "ClawRock", "BladeRock", "GhoulPit", "Burrow", "StoneShell", "MossRock", "ChalkRock", "CubeCrystal", "Monument", "MonumentPlate", "Gnome", "GnomeTrio", "HelmetGrave", "Cairn", "LeanTo", "RustArmor" } do -- 뒤 셋은 12-24: 몸이 속으로 들어가 묻힌 것처럼 보이던 큰 살림
	SOLID[n] = true
end
local HARD_PART = { Rock = true, Cube = true, Body = true }

local extents = {} :: { [string]: Vector3 }
local function kitOf(name: string): Instance?
	local kit = ServerStorage:FindFirstChild("DungeonKit")
	local props = kit and kit:FindFirstChild("Props")
	return props and props:FindFirstChild(name)
end

-- 기준점에서 잰 반폭(x·z)과 높이
local function extentOf(name: string): Vector3?
	if extents[name] then
		return extents[name]
	end
	local src = kitOf(name)
	if not src then
		return nil
	end
	local x, y, z = 0, 0, 0
	for _, p in src:GetChildren() do
		local off = p:GetAttribute("Off") :: Vector3
		x = math.max(x, math.abs(off.X) + p.Size.X / 2)
		z = math.max(z, math.abs(off.Z) + p.Size.Z / 2)
		y = math.max(y, off.Y + p.Size.Y / 2)
	end
	extents[name] = V3(x, y, z)
	return extents[name]
end

function CaveProps.has(name: string): boolean
	return kitOf(name) ~= nil
end

-- cf = 바닥 가운데(앞면 = LookVector). scale 은 숫자 또는 Vector3
function CaveProps.place(name: string, cf: CFrame, parent: Instance, scale: any): Model?
	local src = kitOf(name)
	if not src then
		return nil
	end
	local s = if typeof(scale) == "Vector3" then scale else Vector3.one * (scale or 1)
	local model = Instance.new("Model")
	model.Name = name
	for _, part in src:GetChildren() do
		local p = part:Clone()
		p.Size = part.Size * s
		p.CFrame = cf * CFrame.new((part:GetAttribute("Off") :: Vector3) * s)
		if SOLID[name] and HARD_PART[p.Name] then
			p.CanCollide = true
			p.CanQuery = true
		end
		p.Parent = model
	end
	model.Parent = parent
	return model
end

-- 바닥 높이. 지형은 칸이 뭉개져 실제 바닥이 0 이 아니라 1.9 쯤이다(0 에 놓으면 잔돌이 땅에 묻힘)
CaveProps.FLOOR = 1.85
local DOWN = RaycastParams.new()
DOWN.FilterType = Enum.RaycastFilterType.Include
DOWN.FilterDescendantsInstances = { Workspace.Terrain }
function CaveProps.groundY(x: number, z: number): number
	local hit = Workspace:Raycast(O + V3(x, 9, z), V3(0, -14, 0), DOWN)
	local y = if hit then hit.Position.Y - O.Y else CaveProps.FLOOR
	return if y > 3.2 then CaveProps.FLOOR else y
end

-- 방 가운데 선 (x,z) 에서 벽 쪽으로 쏴서, 방 네모 밑선보다 얼마나 튀어나왔는지. 뚫린 데(문)면 nil
local function wallBump(x: number, z: number, nx: number, nz: number, half: number, wide: number): number?
	local most = 0
	for _, k in { -1, -0.5, 0, 0.5, 1 } do
		for _, y in { 3.5, 6.5 } do
			local from = O + V3(x + nz * k * wide, y, z + nx * k * wide)
			local hit = Workspace:Raycast(from, V3(-nx, 0, -nz) * (half + 4), DOWN)
			if not hit then
				return nil
			end
			most = math.max(most, half - hit.Distance)
		end
	end
	return if most > 12 then nil else most
end

-- 점 (x,z) 에서 선분까지
local function segDist(x: number, z: number, a: Vector3, b: Vector3): number
	local dx, dz = b.X - a.X, b.Z - a.Z
	local t = math.clamp(((x - a.X) * dx + (z - a.Z) * dz) / math.max(dx * dx + dz * dz, 0.01), 0, 1)
	return math.sqrt((x - a.X - dx * t) ^ 2 + (z - a.Z - dz * t) ^ 2)
end

---------------------------------------------------------------- 구역별 살림. 앞에 적은 것부터 놓고, 자리가 없으면 건너뜀
-- "=" 는 벽에 등을 대는 것, "~" 는 부딪히지 않아 안쪽에도 놓는 것
local SCENE = {
	N = {
		small = { "=LeanTo", "~Loot", "=CanLine", "~PitTrap" },
		long = { "=LeanTo", "~Loot", "=NetTripod", "=CanLine", "~PitTrap" },
		big = { "=LeanTo", "~Loot", "=LeanTo", "=NetTripod", "~PitTrap", "=CanLine", "~Campfire", "~Loot", "=CanLine" },
	},
	E = {
		small = { "=ClawRock", "~FurBed", "=BladeRock", "~BoneScatter", "~FurBed" },
		long = { "=ClawRock", "~FurBed", "=BladeRock", "~BoneScatter", "~FurBed" },
		big = { "=ClawRock", "=BladeRock", "~FurBed", "~FurBed", "~BoneScatter", "=RustArmor", "=BladeRock", "~FurBed", "~BoneScatter" },
	},
	S = {
		small = { "=GhoulPit", "=BonePile", "~BoneScatter", "=RustArmor" },
		long = { "=GhoulPit", "=BonePile", "~BoneScatter", "=RustArmor" },
		big = { "=GhoulPit", "=BonePile", "=RustArmor", "~BoneScatter", "=HelmetGrave", "=GhoulPit", "=BonePile", "~BoneScatter" },
	},
	W = {
		small = { "=Burrow", "=Gnome", "=Cairn", "=StoneSort", "=Cairn" },
		long = { "=Burrow", "=GnomeTrio", "=Cairn", "=StoneSort", "=Cairn" },
		big = { "=Burrow", "=GnomeTrio", "=StoneShell", "=Cairn", "=StoneSort", "=Gnome", "=Cairn", "=Burrow", "=Cairn" },
	},
}
local TRACES = { "~Campfire", "~TornPack", "=ChalkRock", "~RustSword", "=HelmetGrave", "~PlankRope" } -- 먼저 온 탐험가
local FACE_ROOM = { LeanTo = true, Loot = true, CanLine = true, ClawRock = true, Burrow = true, Gnome = true, GnomeTrio = true, StoneShell = true, ChalkRock = true, GhoulPit = true, RustArmor = true, BonePile = true, TornPack = true, HelmetGrave = true, NetTripod = true, StoneSort = true }
local SIZE = { LeanTo = 0.9, Gnome = 1.1, GnomeTrio = 1.1, RustArmor = 1.1, BonePile = 1.15, ClawRock = 1.6, BladeRock = 1.5, Burrow = 1.8, GhoulPit = 1.3, Cairn = 1.7, NetTripod = 1.25, CanLine = 1.15, PitTrap = 1.2, StoneSort = 1.3, StoneShell = 1.5, BoneScatter = 1.25, Campfire = 1.15 }

-- cave 를 만드는 도중에 부른다. ctx = { cells, spots, portals, folder, veinAt = {Vector3}, ceil = (x,z,h)->y }
function CaveProps.decorate(rng: Random, ctx)
	local folder = Instance.new("Folder")
	folder.Name = "Props"
	local count = 0
	local function put(name: string, x: number, z: number, yaw: number, scale: any, y: number?)
		if CaveProps.place(name, CFrame.new(O + V3(x, y or CaveProps.groundY(x, z) - 0.05, z)) * CFrame.Angles(0, yaw, 0), folder, scale) then
			count += 1
			return true
		end
		return false
	end
	local function yawTo(nx: number, nz: number): number -- LookVector 가 (nx,nz) 를 보게
		return math.atan2(-nx, -nz)
	end
	local traceAt, traceN = {}, 0
	local spotsOf = {}
	for _, s in ctx.spots do
		spotsOf[s.cell] = spotsOf[s.cell] or {}
		table.insert(spotsOf[s.cell], s.pos)
	end

	for _, cell in ctx.cells do
		local b = cell.box
		if not b or cell.kind == "turn" then
			continue
		end
		local w, d = b[3] - b[1], b[4] - b[2]
		-- 비워 둘 곳: 문, 문끼리·문과 가운데를 잇는 길, 몬스터 자리, 물
		local doors, lines, taken = {}, {}, {}
		for _, edge in cell.links do
			local p = edge.pts[if edge.a == cell then 1 else #edge.pts]
			if p then
				table.insert(doors, { p = p - O, half = edge.half or Floor1.LANE })
			end
		end
		for i, a in doors do
			table.insert(lines, { a.p, cell.pos - O })
			for j = i + 1, #doors do
				table.insert(lines, { a.p, doors[j].p })
			end
		end
		for _, q in cell.keep or {} do
			table.insert(taken, q)
		end
		local function free(x: number, z: number, r: number, solid: boolean): boolean
			for _, q in doors do
				if math.sqrt((x - q.p.X) ^ 2 + (z - q.p.Z) ^ 2) < q.half + r * 0.7 + 1 then
					return false
				end
			end
			for _, q in taken do
				if math.sqrt((x - q[1]) ^ 2 + (z - q[2]) ^ 2) < r + q[3] then
					return false
				end
			end
			for _, l in lines do
				if segDist(x, z, l[1], l[2]) < r * (if solid then 0.85 else 0.6) + (if solid then 3 else 2) then
					return false
				end
			end
			for _, s in spotsOf[cell] or {} do
				if solid and math.sqrt((x - s.X + O.X) ^ 2 + (z - s.Z + O.Z) ^ 2) < r + 4 then
					return false
				end
			end
			return true
		end
		-- 벽을 따라. back = 벽 속으로 물러나는 정도(0 = 벽 앞에 섬)
		local function onWall(name: string, scale: number, sink: number?, side0: number?): boolean
			local e = extentOf(name)
			if not e then
				return false
			end
			local solid = SOLID[name]
			for try = 1, 44 do
				local side = if side0 and try < 22 then side0 else rng:NextInteger(1, 4)
				local alongX = side == 1 or side == 3
				local hw, hd = e.X * scale, e.Z * scale
				local room = (if alongX then w else d) / 2 - hw - 3
				if room > 0 then
					local t = rng:NextNumber(-room, room)
					local cx, cz = (b[1] + b[3]) / 2, (b[2] + b[4]) / 2
					local nx, nz = if side == 2 then -1 elseif side == 4 then 1 else 0, if side == 1 then 1 elseif side == 3 then -1 else 0
					-- 벽이 울퉁불퉁해서(방 쪽으로 7까지 나옴) 물건 폭 안에서 가장 튀어나온 자리를 재고 그 앞에 놓는다
					local half = (if alongX then d else w) / 2
					local bump = wallBump(if alongX then cx + t else cx, if alongX then cz else cz + t, nx, nz, half, hw * 0.85)
					if not bump then
						continue
					end
					local inset = bump + (if sink then hd * (1 - sink * 1.4) else hd + 0.4)
					local x = if alongX then cx + t elseif side == 2 then b[3] - inset else b[1] + inset
					local z = if not alongX then cz + t elseif side == 1 then b[2] + inset else b[4] - inset
					local r = math.max(hw, hd) * 0.9
					if free(x, z, r, solid) then
						local yaw = yawTo(nx, nz) + rng:NextNumber(-0.18, 0.18)
						if not FACE_ROOM[name] and not sink then
							yaw = rng:NextNumber(0, 6.28)
						end
						if put(name, x, z, yaw, scale) then
							table.insert(taken, { x, z, r })
							return true
						end
						return false
					end
				end
			end
			return false
		end
		local function inside(name: string, scale: number): boolean
			local e = extentOf(name)
			if not e then
				return false
			end
			local r = math.max(e.X, e.Z) * scale * 0.9
			for _ = 1, 24 do
				local x, z = rng:NextNumber(b[1] + r + 7, b[3] - r - 7), rng:NextNumber(b[2] + r + 7, b[4] - r - 7)
				if free(x, z, r, SOLID[name]) then
					put(name, x, z, if FACE_ROOM[name] then yawTo(cell.pos.X - O.X - x, cell.pos.Z - O.Z - z) else rng:NextNumber(0, 6.28), scale)
					table.insert(taken, { x, z, r })
					return true
				end
			end
			return onWall(name, scale)
		end
		local function item(code: string)
			local name = string.sub(code, 2)
			local scale = (SIZE[name] or 1) * rng:NextNumber(0.92, 1.12)
			if string.sub(code, 1, 1) == "~" then
				return inside(name, scale)
			elseif name == "ChalkRock" then -- 화살표가 가장 가까운 포탈 비석 쪽을 가리키는 벽에 놓는다(보는 사람 오른쪽 = 화살표)
				local best, bd = nil, math.huge
				for _, p in ctx.portals do
					local q = (p.pos - cell.pos).Magnitude
					if q < bd then
						best, bd = p.pos - cell.pos, q
					end
				end
				local pick, pd = 1, -math.huge
				for side, right in { V3(-1, 0, 0), V3(0, 0, -1), V3(1, 0, 0), V3(0, 0, 1) } do
					local dot = right:Dot(best :: Vector3)
					if dot > pd then
						pick, pd = side, dot
					end
				end
				return onWall(name, 1, nil, pick)
			end
			return onWall(name, scale, if name == "Burrow" then 0.4 else nil)
		end

		if cell.kind == "big" then
			for _, k in { { -0.31, -0.31 }, { 0.31, -0.31 }, { -0.31, 0.31 }, { 0.31, 0.31 } } do -- 천장까지 붙은 돌기둥(큰 방이 더 커 보이게)
				local x, z = (b[1] + b[3]) / 2 + w * k[1] + rng:NextNumber(-4, 4), (b[2] + b[4]) / 2 + d * k[2] + rng:NextNumber(-4, 4)
				if free(x, z, 7, true) then
					put("Column", x, z, rng:NextNumber(0, 6.28), V3(1, (cell.h + 2) / 40, 1))
					table.insert(taken, { x, z, 8 })
				end
			end
		end
		-- 1) 구역 살림
		if cell.landmark == nil then
			if cell.ring > Floor1.RING_CENTER then
				for _, code in SCENE[cell.dir][cell.kind] or {} do
					item(code)
				end
			end
			if cell.ring <= Floor1.RING_CENTER or rng:NextNumber() < 0.4 then
				for _ = 1, if cell.ring <= Floor1.RING_CENTER then 2 else 1 do
					traceN += 1
					if item(TRACES[(traceN - 1) % #TRACES + 1]) then
						table.insert(traceAt, cell.key)
					end
				end
			end
		end
		-- 2) 돌: 네 구석(문이 넓게 트여도 구석은 남음) → 벽을 따라 큰 것부터
		local area = w * d / 4300
		local big = if cell.kind == "big" then 1.35 elseif cell.kind == "long" then 1.15 else 1 -- 넓고 높은 방일수록 돌도 크게
		for _, k in { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } } do
			for _ = 1, 5 do
				local q = rng:NextNumber()
				local name = if q < 0.34 then "BoulderC" elseif q < 0.6 then "StalagmiteA" elseif q < 0.78 then "CaveIn" elseif q < 0.9 then "BoulderB" else "PillarBroken"
				local e = extentOf(name)
				local scale = if name == "StalagmiteA" then rng:NextNumber(1.3, 2) elseif name == "CaveIn" then rng:NextNumber(0.85, 1.15) else rng:NextNumber(0.95, 1.45)
				scale *= big
				if e then
					local r = math.max(e.X, e.Z) * scale * 0.75
					local x = (b[1] + b[3]) / 2 + k[1] * (w / 2 - r * 0.62 - 1)
					local z = (b[2] + b[4]) / 2 + k[2] * (d / 2 - r * 0.62 - 1)
					-- 구석도 벽이 튀어나온 만큼 물러서기(석순은 다 나오고, 바위는 등만 살짝 벽에)
					local keep = r * (if name == "StalagmiteA" then 1.3 else 1)
					local bx = wallBump((b[1] + b[3]) / 2, z, -k[1], 0, w / 2, r) or 0
					local bz = wallBump(x, (b[2] + b[4]) / 2, 0, -k[2], d / 2, r) or 0
					x -= k[1] * math.max(0, bx + keep - (r * 0.62 + 1))
					z -= k[2] * math.max(0, bz + keep - (r * 0.62 + 1))
					if free(x, z, r, true) then
						put(name, x, z, yawTo(-k[1], -k[2]) + rng:NextNumber(-0.25, 0.25), scale)
						table.insert(taken, { x, z, r })
						break
					end
				end
			end
		end
		if rng:NextNumber() < 0.45 then
			onWall("CaveIn", rng:NextNumber(1.05, 1.5) * big, 0.08)
		end
		if rng:NextNumber() < 0.4 then
			onWall("RubbleWall", rng:NextNumber(1.05, 1.3) * big)
		end
		for _ = 1, math.floor(1 + area * 1.6) do -- 눈에 띄는 큰 것
			local r = rng:NextNumber()
			onWall(if r < 0.36 then "BoulderC" elseif r < 0.6 then "BoulderB" elseif r < 0.88 then "StalagmiteA" else "FlatRock", rng:NextNumber(1.1, 1.7) * big, 0.15)
		end
		for side = 1, 4 do -- 벽 밑을 따라 돌: 벽과 바닥이 칼로 자른 듯 만나지 않게
			local alongX = side == 1 or side == 3
			local len = if alongX then w else d
			local t = 6 + rng:NextNumber(0, 8)
			while t < len - 6 do
				local k = rng:NextNumber()
				local name = if k < 0.36 then "BoulderA" elseif k < 0.56 then "BoulderB" elseif k < 0.72 then "PebblesA" elseif k < 0.87 then "StalagmiteB" else "StalagmiteA"
				local scale = rng:NextNumber(0.9, if name == "BoulderB" then 1.25 else 1.7) * big
				local e = extentOf(name)
				if e and rng:NextNumber() < 0.9 then
					local r = math.max(e.X, e.Z) * scale * 0.8
					local nx, nz = if side == 2 then -1 elseif side == 4 then 1 else 0, if side == 1 then 1 elseif side == 3 then -1 else 0
					local bump = wallBump(if alongX then b[1] + t else (b[1] + b[3]) / 2, if alongX then (b[2] + b[4]) / 2 else b[2] + t, nx, nz, (if alongX then d else w) / 2, r * 0.8)
					local inset = (bump or 0) + r * (if string.find(name, "Stalagmite") then 1.3 else 0.95) -- 석순이 벽에 박혀 끝만 삐져나오지 않게
					local x = if alongX then b[1] + t elseif side == 2 then b[3] - inset else b[1] + inset
					local z = if not alongX then b[2] + t elseif side == 1 then b[2] + inset else b[4] - inset
					if bump and free(x, z, r, true) then
						put(name, x, z, rng:NextNumber(0, 6.28), scale)
						table.insert(taken, { x, z, r })
					end
				end
				t += rng:NextNumber(9, 15)
			end
		end
		for _ = 1, math.floor(1 + area * 1.5) do
			inside(if rng:NextNumber() < 0.5 then "PebblesA" else "PebblesB", rng:NextNumber(0.8, 1.3))
		end
		-- 방 안쪽의 돌 무더기: 낮은 것만(시야를 막지 않게). 길과 몬스터 자리는 비움
		local piles = math.floor(1 + area * 1.6)
		for _ = 1, piles * 9 do
			if piles <= 0 then
				break
			end
			local x, z = rng:NextNumber(b[1] + 13, b[3] - 13), rng:NextNumber(b[2] + 13, b[4] - 13)
			local scale = rng:NextNumber(0.75, 1.25)
			if free(x, z, 7 * scale, true) then
				piles -= 1
				local a = rng:NextNumber(0, 6.28)
				put(if rng:NextNumber() < 0.6 then "BoulderB" else "FlatRock", x, z, a, scale * 0.85)
				put("PebblesA", x + math.cos(a) * 7, z + math.sin(a) * 7, a, scale)
				put("StalagmiteB", x - math.cos(a) * 6.5, z - math.sin(a) * 6.5, a, scale)
				table.insert(taken, { x, z, 9 * scale })
			end
		end
		-- 3) 천장 종유석(빛 줄기를 가리지 않게 떨어져서)
		for _ = 1, math.floor(1 + area * 1.5) do
			local x, z = rng:NextNumber(b[1] + 8, b[3] - 8), rng:NextNumber(b[2] + 8, b[4] - 8)
			local ok = true
			for _, v in ctx.veinAt do
				if math.sqrt((v.X - O.X - x) ^ 2 + (v.Z - O.Z - z) ^ 2) < 17 then
					ok = false
				end
			end
			if ok then
				put(if rng:NextNumber() < 0.45 then "StalactiteA" else "StalactiteB", x, z, rng:NextNumber(0, 6.28), (cell.h / 34) * rng:NextNumber(0.8, 1.25), ctx.ceil(x, z, cell.h) + 0.4)
			end
		end
		task.wait()
	end

	-- 큰길: 양옆에 네모 돌기둥이 줄지어 섬(옛 유적). 사잇길 어귀는 비움
	for dir, v in ctx.dirs do
		local nx, nz = math.abs(v.Z), math.abs(v.X)
		for dist = 74, Floor1.DARK - 22, 40 do
			for _, side in { -1, 1 } do
				local lat = Floor1.AVENUE - 7.5
				local x, z = v.X * dist + nx * lat * side, v.Z * dist + nz * lat * side
				local ok = true
				for _, cell in ctx.avenue[dir] do
					for _, edge in cell.links do
						local pts = edge.pts
						if #pts >= 2 and segDist(x, z, pts[1] - O, pts[2] - O) < (edge.half or Floor1.LANE) + 6 then
							ok = false
						end
					end
				end
				if ok then
					local r = rng:NextNumber()
					local yaw = yawTo(-nx * side, -nz * side) + rng:NextNumber(-0.12, 0.12)
					if r < 0.52 then
						put("Pillar", x, z, yaw, V3(1, rng:NextNumber(1.25, 2.1), 1) * 1.15)
					elseif r < 0.8 then
						put("PillarBroken", x, z, yaw + (if side > 0 then math.pi / 2 else -math.pi / 2), rng:NextNumber(1.05, 1.25))
					elseif r < 0.9 then
						put("BoulderB", x + nx * 2 * side, z + nz * 2 * side, rng:NextNumber(0, 6), 1.4)
					else
						put("StalagmiteA", x + nx * 2 * side, z + nz * 2 * side, rng:NextNumber(0, 6), 1.6)
					end
				end
			end
		end
	end

	-- 암흑지대: 안쪽 벽·바깥벽을 따라 드문드문. 비석 앞은 비움
	local ringPool = { "StalagmiteA", "BoulderC", "StalagmiteA", "CaveIn", "BoneScatter", "PillarBroken", "BoulderB", "HelmetGrave", "RubbleWall", "StalagmiteB", "BonePile" }
	for _, e in { { 1, 0, 0, 1 }, { -1, 0, 0, 1 }, { 0, 1, 1, 0 }, { 0, -1, 1, 0 } } do
		for t = -Floor1.DARK + 6, Floor1.DARK - 6, 46 do
			local at = t + rng:NextNumber(-9, 9)
			if math.abs(at) > Floor1.AVENUE + 16 then
				local outer = rng:NextNumber() < 0.55
				local name = ringPool[rng:NextInteger(1, #ringPool)]
				local ext = extentOf(name)
				if ext then
					local back = if name == "CaveIn" then ext.Z * 0.9 else ext.Z + 3
					local m = if outer then Floor1.DARK_WALL - back else Floor1.DARK + back
					local s = if outer then -1 else 1
					local mid = (Floor1.DARK + Floor1.DARK_WALL) / 2
					local bump = wallBump(e[1] * mid + e[3] * at, e[2] * mid + e[4] * at, e[1] * s, e[2] * s, (Floor1.DARK_WALL - Floor1.DARK) / 2, ext.X * 0.8)
					m += s * math.max(0, (bump or 0) - (if name == "CaveIn" then 0 else 3))
					local x, z = e[1] * m + e[3] * at, e[2] * m + e[4] * at
					-- 방에서 나오는 문 앞은 막지 않음
					local ok = true
					for _, q in ctx.outlets do
						if math.sqrt((q[1] - x) ^ 2 + (q[2] - z) ^ 2) < q[3] + math.max(ext.X, ext.Z) + 2 then
							ok = false
						end
					end
					if ok then
						put(name, x, z, yawTo(e[1] * s, e[2] * s) + rng:NextNumber(-0.3, 0.3), rng:NextNumber(0.9, 1.15))
					end
				end
			end
		end
	end

	-- 가운데 공동: 네 귀퉁이 돌기둥, 벽 밑 돌
	local H = Floor1.HALL
	for _, k in { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } } do
		put(if rng:NextNumber() < 0.7 then "Pillar" else "PillarBroken", k[1] * (H - 13), k[2] * (H - 13), rng:NextNumber(-0.2, 0.2), V3(1.2, 1.9, 1.2))
	end

	folder.Parent = ctx.folder
	return count
end

return CaveProps
