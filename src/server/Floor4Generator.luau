-- 4층 천공의 탑 생성기(12-25 새로 씀, 시안 assets/floor4/4층_시안_0~3 의 자리 1~10): 석실 네 모습 · 시련이 바꿔 놓는 모습 셋 · 지혜의 미로 · 밀실 · 모래시계 · 상자 · 5층 비석
-- 석실(원작): 벽면마다 굳게 닫힌 문, 문마다 음각 문양. 남쪽은 올라온 문(닫힌 채), 북·동·서 문 뒤로 위로 가는 계단. 공중에 푸르스름한 불꽃
-- 오를수록 바뀌는 모습(사용자 확정): 1~3 닫힌 석실 ROOM · 4~6 위로 뚫린 탑 속 SHAFT · 7~9 하얀 높은 석실 PALE · 10 별 뜬 꼭대기 TOP
-- 부품 · 소품 도구는 Floor4Kit, 히든 필드 셋은 Floor4Fields. 움직임 · 불꽃 · 공기는 client/Floor4Fx · Floor2Fx
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Floor4 = require(ReplicatedStorage.Shared.Config.Floor4)
local GridMaze = require(script.Parent.GridMaze)
local K = require(script.Parent.Floor4Kit)
local SteerNav = require(script.Parent.SteerNav)

local Gen = {}
local V3, rgb = Vector3.new, Color3.fromRGB
local UP = Vector3.yAxis
local TAU = math.pi * 2
local T = 6 -- 벽 두께
local HALF = Floor4.ROOM / 2
local HOLE = { 17, 24.6 } -- 문 자리로 뚫는 구멍(문틀 돌이 가장자리를 덮음)
local SOUL = rgb(120, 210, 255)

local function rootFolder(): Folder
	local f = Workspace:FindFirstChild("Floor4")
	if not f then
		f = Instance.new("Folder")
		f.Name = "Floor4"
		f.Parent = Workspace
	end
	return f :: Folder
end
Gen.rootFolder = rootFolder

local function folder(parent: Instance, name: string): Folder
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = parent
	return f
end

---------------------------------------------------------------- 벽
-- o = 바깥쪽, r = 방 안에서 그 벽을 볼 때 오른쪽
local SIDES = {
	N = { o = V3(0, 0, -1), r = V3(1, 0, 0) },
	S = { o = V3(0, 0, 1), r = V3(-1, 0, 0) },
	E = { o = V3(1, 0, 0), r = V3(0, 0, 1) },
	W = { o = V3(-1, 0, 0), r = V3(0, 0, -1) },
}
local ORDER = { "N", "E", "S", "W" }
Gen.SIDES = SIDES

-- 벽 앞에 선 자리: u = 오른쪽, v = 위, w = 벽 속으로(음수 = 방 안쪽). 앞(LookVector) = 방 안쪽
local function wallCF(base: Vector3, side, half: number, u: number, v: number, w: number): CFrame
	return CFrame.fromMatrix(base + side.o * (half + w) + side.r * u + V3(0, v, 0), -side.r, UP)
end
Gen.wallCF = wallCF

-- 벽 한 면(가운데 구멍). at(u, v, w) 로 자리를 받음
local function holedWall(parent: Instance, mat: string, at, half: number, H: number, hole: { number }?, thick: number?)
	local t = thick or T
	if not hole then
		K.block(parent, mat, V3(half * 2, H, t), at(0, H / 2, t / 2))
		return
	end
	local seg = half - hole[1] / 2
	for _, s in { -1, 1 } do
		K.block(parent, mat, V3(seg, H, t), at(s * (hole[1] / 2 + seg / 2), H / 2, t / 2))
	end
	if H > hole[2] then
		K.block(parent, mat, V3(hole[1], H - hole[2], t), at(0, hole[2] + (H - hole[2]) / 2, t / 2))
	end
end
Gen.holedWall = holedWall

---------------------------------------------------------------- 문
local KEYS = { COURAGE = "KeyCourage", WISDOM = "KeyWisdom", ENDURANCE = "KeyEndurance", FATE = "KeyFate" }
local RAMP = math.atan2(24.2, 44)

-- 위로 오르는 계단통(문 뒤). at 은 문 앞 바닥 가운데 기준
local function stairwell(f: Instance, mat: string, at, tint: string?)
	K.prop("StairFlight", at(0, 0, 0), f, 1, { tint = tint })
	K.solid(f, V3(16, 1, 50.4), at(0, 12.1, 23.6) * CFrame.Angles(-RAMP, 0, 0) * CFrame.new(0, -0.5, 0))
	for _, s in { -1, 1 } do
		K.block(f, mat, V3(3, 52, 44), at(s * 10, 26, T + 22))
	end
	K.block(f, "Ceil", V3(18, 2, 52), at(0, 37.4, T + 22) * CFrame.Angles(-RAMP, 0, 0) * CFrame.new(0, 1, 0))
	K.dark(f, V3(18, 34, 1), at(0, 40, 47.6), true)
end
Gen.stairwell = stairwell

local function buildDoor(room, key: string, half: number, mat: string)
	local side = SIDES[key]
	local f = folder(room.model, "Door_" .. key)
	local function at(u: number, v: number, w: number): CFrame
		return wallCF(room.base, side, half, u, v, w)
	end
	local tint = if room.look == "PALE" then "F4P" else nil
	local door = { key = key, side = side, folder = f, at = at, tint = tint, open = false, kind = nil :: string?, prompt = nil :: ProximityPrompt? }
	if key == "S" then
		K.prop("BackDoor", at(0, 0, 0), f, 1, { tint = tint })
		K.solid(f, V3(28, 31, 5), at(0, 15.5, 0.4), true)
		return door
	end
	K.prop("DoorFrame", at(0, 0, 0), f, 1, { tint = tint })
	for _, s in { -1, 1 } do
		K.solid(f, V3(6.6, 31, 6), at(s * 11.4, 15.5, 0))
	end
	door.left = K.prop("DoorLeafL", at(-8, 0, -0.3), f, 1, { tint = tint })
	door.right = K.prop("DoorLeafR", at(8, 0, -0.3), f, 1, { tint = tint })
	door.block = K.solid(f, V3(17, 25, 1.8), at(0, 12.5, 0.2), true)
	stairwell(f, mat, at, tint)
	local trig = K.solid(f, V3(14, 1, 3), at(0, 1.2, 3))
	trig.CanCollide, trig.CanQuery = false, false
	local pr = K.prompt(trig, "오르기", "", 12, 0.5)
	pr.Name = "ClimbPrompt"
	pr.Enabled = false
	door.prompt, door.trigger = pr, trig
	return door
end

-- 문양 돌 끼우기(닫힌 동안은 어두운 홈)
function Gen.setDoor(door, kind: string?)
	door.kind = kind
	for _, p in door.keystone or {} do
		p:Destroy()
	end
	door.keystone, door.glow = nil, nil
	if kind then
		door.keystone = K.prop(KEYS[kind], door.at(0, 0, 0), door.folder, 1, { tint = door.tint })
		door.glow = K.find(door.keystone, ".Glow")
		K.glow(door.glow, nil)
	end
	if door.prompt then
		door.prompt.ObjectText = if kind then Floor4.DOORS[kind].name else ""
	end
end

function Gen.openDoor(door)
	if door.open or not door.left then
		return
	end
	door.open = true
	local color = if door.kind then Floor4.DOORS[door.kind].color else SOUL
	local k = if door.tint == "F4P" then 0.32 else 0.62 -- 문 둘레만 은은하게(시안 자리 3). 하얀 석실은 돌이 밝아 더 약하게
	K.glow(door.glow, color)
	K.light(door.folder, door.at(0, 26, -13).Position, color, 26, 0.75 * k)
	K.move(door.left, { hinge = door.at(-8, 0, 0.4), axis = UP, angle = 118, dur = 2.1, delay = 0.35, ease = "Quad", dir = "InOut" })
	K.move(door.right, { hinge = door.at(8, 0, 0.4), axis = UP, angle = -118, dur = 2.1, delay = 0.35, ease = "Quad", dir = "InOut" })
	K.light(door.folder, door.at(0, 16, 14).Position, color, 40, 1.9 * k) -- 계단통에 고인 빛
	K.light(door.folder, door.at(0, 9, -14).Position, color, 32, 0.7 * k) -- 문 앞 바닥에 흘러나온 빛
	task.delay(1.7, function()
		if door.block and door.block.Parent then
			door.block.CanCollide = false
			door.block:SetAttribute("CamBlock", nil)
		end
	end)
	task.delay(2.3, function()
		if door.prompt and door.prompt.Parent and not door.locked then
			door.prompt.Enabled = true
		end
	end)
end

function Gen.lockDoors(room)
	for _, door in room.doors do
		door.locked = true
		if door.prompt then
			door.prompt.Enabled = false
		end
	end
end

---------------------------------------------------------------- 석실에 흩어진 것
local function flame(room, pos: Vector3, size: number?, ringed: boolean?)
	local p = K.fire(pos, room.flames, "soul", size)
	p:SetAttribute("L", room.flameL)
	if ringed then
		K.prop("FlameRing", CFrame.new(pos + V3(0, 0.6, 0)) * CFrame.Angles(0, pos.X + pos.Z, 0), room.flames, 0.9)
	end
end

-- 탐험가가 남긴 것(19~24): 벽에서 조금 떨어진 자리에
local TRACES = { "ShieldSpear", "Backpack", "LeanSkeleton", "CampPot", "TallyStone", "TornBanner", "StatueFallen", "BrokenShackle" }
local TRACE_S = { ShieldSpear = 0.72, Backpack = 0.5, LeanSkeleton = 0.74, CampPot = 0.68, TallyStone = 0.86, StatueFallen = 0.92, BrokenShackle = 0.7 } -- 사람이 쓰던 것은 사람 크기로
local BY_WALL = { LeanSkeleton = -1.3, TallyStone = -5, TornBanner = -6 } -- 벽에 붙여 놓을 것(벽에서 떨어진 정도)
local function traces(room, rng: Random, n: number, spots: { { any } })
	local list = table.clone(TRACES)
	for _ = 1, math.min(n, #spots) do
		local s = table.remove(spots, rng:NextInteger(1, #spots)) :: any
		local name = table.remove(list, rng:NextInteger(1, #list)) :: string
		local side, u = SIDES[s[1]], s[2]
		local cf = wallCF(room.base, side, room.half, u, 0, BY_WALL[name] or (if name == "StatueFallen" then -11 else -8.5))
		K.prop(name, if BY_WALL[name] then cf else cf * CFrame.Angles(0, rng:NextNumber(-1.2, 1.2), 0), room.decor, TRACE_S[name])
	end
end

-- 네모 석실의 벽 넷 · 기둥 · 벽 밑 큰 돌 · 돌띠. H = 벽 높이
local function shell(room, rng: Random, mat: string, H: number)
	local base, half = room.base, room.half
	for _, key in ORDER do
		local side = SIDES[key]
		local function at(u: number, v: number, w: number): CFrame
			return wallCF(base, side, half, u, v, w)
		end
		holedWall(room.shell, mat, at, half + T, H, HOLE)
		room.doors[key] = buildDoor(room, key, half, mat)
	end
end

-- 벽 밑 큰 돌 · 돌띠 · 벽감 · 수호 석상(닫힌 석실과 탑 속)
local function dressWalls(room, rng: Random): { { any } }
	local free = {}
	for _, key in ORDER do
		local side = SIDES[key]
		for _, s in { -1, 1 } do
			local r = rng:NextNumber()
			local u = s * 30.4
			if r < 0.2 then
				K.prop("Niche", wallCF(room.base, side, room.half, u, 0, 0), room.decor)
				for _, q in { -1, 1 } do
					K.prop("Plinth", wallCF(room.base, side, room.half, u + q * 11.4, 0, 0), room.shell, V3(0.52, 1, 1))
				end
			else
				for i = 0, 1 do
					K.prop(if (i + #key + s) % 2 == 0 then "Plinth" else "PlinthB", wallCF(room.base, side, room.half, s * (15 + 7.65 + i * 15.3), 0, 0), room.shell, V3(1.09, 1, 1))
				end
				if r < 0.42 and key ~= "S" then
					K.prop("StatueGuard", wallCF(room.base, side, room.half, u, 0, -6.6), room.decor)
				else
					table.insert(free, { key, u })
				end
			end
		end
		for i = -3, 3 do
			K.prop("Cornice", wallCF(room.base, side, room.half, i * 13.05, 33.4, 0), room.shell, V3(0.934, 1, 1))
		end
	end
	return free
end

local function corners(room, h: number?): { BasePart }
	local all = {}
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			local at = room.base + V3(sx * (room.half - 4.3), h or 0, sz * (room.half - 4.3))
			for _, p in K.prop("CornerPillar", CFrame.new(at) * CFrame.Angles(0, (sx + sz * 2) * math.pi / 2, 0), room.shell) do
				table.insert(all, p)
			end
		end
	end
	return all
end

local function rubble(room, rng: Random, n: number)
	local list = { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } }
	for _ = 1, n do
		local c = table.remove(list, rng:NextInteger(1, #list)) :: any
		local at = room.base + V3(c[1] * (room.half - 14), 0, c[2] * (room.half - 14))
		K.prop(if rng:NextNumber() < 0.6 then "RubbleHeap" else "RubbleLow", K.face(at, V3(-c[1], 0, -c[2])) * CFrame.Angles(0, rng:NextNumber(-0.5, 0.5), 0), room.decor)
	end
end

local function doorFlames(room, rng: Random, v: number?)
	for _, key in ORDER do
		for _, s in { -1, 1 } do
			flame(room, wallCF(room.base, SIDES[key], room.half, s * 20, v or 13.5, -5).Position, 1, rng:NextNumber() < 0.5)
		end
	end
end

-- 바닥에 깔려 흐르는 안개(모양은 client/Floor4Fx). kind = MIST 하얀 석실 · SNOW 눈보라에 쓸려 가는 눈가루
local function mist(parent: Instance, base: Vector3, size: number, kind: string)
	local p = K.solid(parent, V3(size, 0.1, size), CFrame.new(base + V3(0, 0.3, 0)))
	p.Name, p.CanCollide, p.CanQuery = "Mist", false, false
	p:SetAttribute("Kind", kind)
	CollectionService:AddTag(p, "F4Mist")
end

---------------------------------------------------------------- 1~3 단계: 닫힌 석실(자리 1)
local LOOKS = {}
function LOOKS.ROOM(room, rng: Random)
	local base, half, H = room.base, room.half, Floor4.WALL_H
	room.flameL = 0.78
	K.light(room.flames, base + V3(0, 28, 0), rgb(160, 186, 204), 60, 0.85) -- 시안: 천장과 들보가 희미하게 드러남
	shell(room, rng, "Wall", H)
	K.block(room.shell, "Ceil", V3(half * 2 + T * 2, 4, half * 2 + T * 2), CFrame.new(base + V3(0, H + 2, 0)))
	room.pillars = corners(room)
	for _, z in { -28, 0, 28 } do -- 천장 들보: 앞뒤로 셋, 그 사이를 잇는 둘
		for i = -1.5, 1.5 do
			K.prop("CeilBeam", CFrame.new(base + V3(i * 28, H, z)), room.shell)
		end
	end
	for _, x in { -28, 28 } do
		for i = -1.5, 1.5 do
			K.prop("CeilBeam", CFrame.new(base + V3(x, H + 0.4, i * 28)) * CFrame.Angles(0, math.pi / 2, 0), room.shell)
		end
	end
	K.prop("FloorSeal", CFrame.new(base - V3(0, 0.14, 0)), room.shell, 1, { tint = "F4S" })
	local free = dressWalls(room, rng)
	rubble(room, rng, rng:NextInteger(1, 2))
	traces(room, rng, rng:NextInteger(1, 2), free)
	for _ = 1, 3 do
		local a = rng:NextNumber(0, TAU)
		local p = V3(math.cos(a), 0, math.sin(a)) * 40
		K.prop(if rng:NextNumber() < 0.5 then "ChainLong" else "ChainBlock", CFrame.new(base + V3(p.X, H - 5.4, p.Z)) * CFrame.Angles(0, rng:NextNumber(0, TAU), 0), room.decor, 0.8)
	end
	doorFlames(room, rng)
end

---------------------------------------------------------------- 4~6 단계: 위로 뚫린 탑 속(자리 2). 벽을 타고 오르다 끊긴 계단
-- 한 줄 = 벽, 시작 u, 시작 높이, 몇 토막, 끝이 끊겼나. 한 토막 = 오른쪽으로 30.8 · 위로 18.2.
--   문 위 인방(높이 31, |u| < 15)을 가리지 않게, 바닥에서 뛰어 닿지 않게(13 부터)
local STAIRS = {
	{ { "W", -46, 17, 3 }, { "N", -46, 75, 2, true }, { "N", 15.6, 14, 1, true }, { "E", -46, 38, 3 }, { "S", -46, 96, 2, true }, { "E", 15.6, 13, 1 }, { "W", -46, 112, 2, true }, { "S", -46, 17, 1, true } },
	{ { "E", -46, 17, 3 }, { "S", -46, 75, 2, true }, { "N", -46, 17, 2, true }, { "W", -46, 40, 3 }, { "N", -46, 98, 2, true }, { "W", 15.6, 13, 1 }, { "E", -46, 114, 2, true }, { "S", 15.6, 14, 1, true } },
}
function LOOKS.SHAFT(room, rng: Random)
	local base, half, H = room.base, room.half, Floor4.SHAFT_H
	room.flameL = 0.66
	shell(room, rng, "Wall", H)
	room.pillars = corners(room)
	corners(room, 48)
	corners(room, 96)
	K.dark(room.shell, V3(half * 2 + T * 2, 2, half * 2 + T * 2), CFrame.new(base + V3(0, H + 1, 0)))
	K.prop("FloorSeal", CFrame.new(base - V3(0, 0.14, 0)), room.shell, 1, { tint = "F4S" })
	for _, s in STAIRS[rng:NextInteger(1, #STAIRS)] do
		local side, u, v = SIDES[s[1]], s[2] :: number, s[3] :: number
		for i = 1, s[4] do
			K.prop("WallStair", wallCF(base, side, half, u + 15.4, v, 0), room.shell)
			if i == 1 and v > 20 and rng:NextNumber() < 0.7 then
				flame(room, wallCF(base, side, half, u + 15, v + 17, -8).Position, 0.8)
			end
			u += 30.8
			v += 18.2
		end
		if s[5] and u < 40 then
			K.prop("WallStairEnd", wallCF(base, side, half, u + 7.8, v, 0), room.shell)
		end
		if s[3] < 20 then -- 끊긴 계단 밑에 떨어진 돌
			K.prop("RubbleLow", wallCF(base, side, half, s[2] + (if s[2] > 0 then 22 else 7), 0, -8) * CFrame.Angles(0, rng:NextNumber(-0.6, 0.6), 0), room.decor)
		end
	end
	for _, b in { { 74, 0.3 }, { 118, 1.9 } } do -- 가운데가 끊긴 돌다리 둘
		local a = b[2] + (if rng:NextNumber() < 0.5 then 0 else math.pi / 2)
		local d = V3(math.cos(a), 0, math.sin(a))
		for _, s in { -1, 1 } do
			local p = base + d * s * (half - 17) + V3(0, b[1], 0)
			K.prop("RuinBridge", CFrame.fromMatrix(p, d * s, UP), room.shell, V3(0.96, 1, 1))
		end
	end
	local sun = Instance.new("Part") -- 꼭대기에서 쏟아지는 빛(빛줄기는 client/Floor4Fx)
	sun.Name = "ShaftLight"
	sun.Shape = Enum.PartType.Cylinder
	sun.Size, sun.CFrame = V3(1, 46, 46), CFrame.new(base + V3(0, H - 1, 0)) * CFrame.Angles(0, 0, math.pi / 2)
	sun.Anchored, sun.CanCollide, sun.CanQuery, sun.CanTouch, sun.CastShadow = true, false, false, false, false
	sun.Material, sun.Color = Enum.Material.Neon, rgb(168, 200, 226)
	CollectionService:AddTag(sun, "F4Shaft")
	sun:SetAttribute("Floor", base)
	sun.Parent = room.flames
	K.light(room.flames, base + V3(0, 34, 0), rgb(170, 204, 236), 58, 0.8)
	local free = dressWalls(room, rng)
	rubble(room, rng, 2)
	traces(room, rng, 2, free)
	doorFlames(room, rng)
end

---------------------------------------------------------------- 7~9 단계: 하얀 높은 석실(자리 5). 줄지은 큰 기둥 · 벽에 새긴 날개와 구름 · 바닥에 깔린 안개
function LOOKS.PALE(room, rng: Random)
	local base, half, H = room.base, room.half, Floor4.PALE_H
	room.flameL, room.posts = 0.55, {}
	shell(room, rng, "Pale", H)
	K.dark(room.shell, V3(half * 2 + T * 2, 2, half * 2 + T * 2), CFrame.new(base + V3(0, H + 1, 0)))
	room.pillars = {}
	for _, x in { -45, -22.5, 22.5, 45 } do
		for _, z in { -45, -22.5, 22.5, 45 } do
			if math.abs(x) == 45 or math.abs(z) == 45 then
				for _, p in K.prop("PaleColumn", CFrame.new(base + V3(x, 0, z)) * CFrame.Angles(0, rng:NextInteger(0, 3) * math.pi / 2, 0), room.shell, V3(1.45, 1.6, 1.45)) do
					table.insert(room.pillars, p)
				end
				table.insert(room.posts, { base + V3(x, 0, z), 5.4 })
			end
		end
	end
	for _, key in ORDER do
		local side = SIDES[key]
		local function at(u: number, v: number, w: number): CFrame
			return wallCF(base, side, half, u, v, w)
		end
		K.prop("WingWall", at(0, 38, 0.05), room.decor, 1.15)
		for _, s in { -1, 1 } do
			K.prop("WingPanel", at(s * 33, 15, 0), room.decor, V3(0.9, 0.95, 1))
			K.block(room.shell, "Pale", V3(half - 15, 3.2, 2.4), at(s * (15 + (half - 15) / 2), 1.6, -1.2), { color = rgb(142, 147, 147) })
		end
		for _, v in { 34.4, 66 } do
			K.block(room.shell, "Pale", V3(half * 2, 2.2, 1.6), at(0, v, -0.8), { color = rgb(150, 155, 154), collide = false })
		end
	end
	for _, key in ORDER do
		for _, s in { -1, 1 } do
			flame(room, wallCF(base, SIDES[key], half, s * 18.5, 14, -6).Position, 1.1)
			flame(room, wallCF(base, SIDES[key], half, s * 33.7, 14, -7).Position, 0.9)
		end
	end
	mist(room.flames, base, half * 2 - 1, "MIST")
	local free = { { "N", 33 }, { "N", -33 }, { "E", 33 }, { "E", -33 }, { "W", 33 }, { "W", -33 } }
	traces(room, rng, 1, free)
end

---------------------------------------------------------------- 10 단계: 별 뜬 꼭대기의 둥근 홀(자리 6). 한가운데 5층 비석, 쇠창살 문에서 트롤
local GATE, PIERS = 2, { 0, 3, 5, 7, 10, 12, 14, 16 } -- 벽 열여덟 면(북쪽부터 시계 방향) 가운데 쇠창살 문 · 벽기둥이 서는 이음매
function LOOKS.TOP(room, rng: Random)
	local P, base = Floor4.TOP, room.base
	local n, R, H = P.sides, P.r, P.h
	room.half = R
	K.block(room.shell, "Floor", V3(R * 2 + 16, 4, R * 2 + 16), CFrame.new(base - V3(0, 2, 0)), { color = rgb(96, 100, 104) })
	for i = 0, n - 1 do -- 벽 한 면이 벽 그림 한 장 너비라 둘레가 이어져 보임
		local a = i / n * TAU -- 0 = 북쪽, 시계 방향
		local o = V3(math.sin(a), 0, -math.cos(a))
		local side = { o = o, r = V3(math.cos(a), 0, math.sin(a)) }
		local function at(u: number, v: number, w: number): CFrame
			return wallCF(base, side, R, u, v, w)
		end
		if i == GATE then -- 쇠창살 문: 트롤이 갇혀 있던 굴. 들어서면 비석 오른쪽 뒤로 보임(시안)
			holedWall(room.shell, "Wall", at, P.side / 2 + 1, H, { 18, 25 })
			K.prop("GateArch", at(0, 0, 0), room.shell)
			for _, s in { -1, 1 } do
				K.solid(room.shell, V3(5, 26, 7), at(s * 11.2, 13, 0))
				K.dark(room.shell, V3(1, 30, 30), at(s * 9.4, 15, T + 15), true)
			end
			K.dark(room.shell, V3(20, 1, 30), at(0, 26, T + 15))
			K.dark(room.shell, V3(20, 30, 1), at(0, 15, T + 24), true)
			room.gate = { at = at, bars = K.prop("GateBars", at(0, 0, 1), room.shell), block = K.solid(room.shell, V3(18, 25, 1.5), at(0, 12.5, 1)) }
		elseif i == n / 2 then
			holedWall(room.shell, "Wall", at, P.side / 2 + 1, H, HOLE)
			K.prop("BackDoor", at(0, 0, 0), room.shell)
			K.solid(room.shell, V3(28, 31, 5), at(0, 15.5, 0.4), true)
		else
			K.block(room.shell, "Wall", V3(P.side + 2, H, T), at(0, H / 2, T / 2))
			if i % 2 == 0 then
				K.prop(if i % 4 == 0 then "Plinth" else "PlinthB", at(0, 0, 0), room.shell, V3(1.3, 1, 1))
			end
		end
		if table.find(PIERS, i) then -- 벽기둥(문 둘은 피함)
			local j = a + TAU / n / 2
			local o2 = V3(math.sin(j), 0, -math.cos(j))
			K.prop("CornerPillar", CFrame.lookAt(base + o2 * (R - 0.6), base), room.shell, V3(0.62, 0.9, 0.62))
		end
		K.prop("Cornice", at(0, 33.4, 0), room.shell, V3(1.9, 1, 1))
		-- 천장: 가운데가 둥글게 뚫림. 겹치는 자리가 깜빡이지 않게 한 장씩 높이를 조금 다르게
		local w1 = 2 * (R + 8) * math.tan(math.pi / n) + 1
		K.block(room.shell, "Ceil", V3(w1, 4, R + 8 - P.eye), CFrame.lookAt(base + o * ((R + 8 + P.eye) / 2) + V3(0, H + 2 + (i % 3) * 0.05, 0), base + V3(0, H + 2 + (i % 3) * 0.05, 0)), { color = rgb(74, 78, 82) })
	end
	for i = 0, 23 do -- 뚫린 자리를 두른 흰 돌(별빛을 받아 밝음)
		local a = (i + 0.5) / 24 * TAU
		local o = V3(math.sin(a), 0, -math.cos(a))
		K.block(room.shell, "Pale", V3(2 * P.eye * math.tan(math.pi / 24) + 0.7, 7 + (i % 5) * 0.35, 3.4), CFrame.lookAt(base + o * (P.eye + 1.2) + V3(0, H + 2.8, 0), base + V3(0, H + 2.8, 0)), { color = rgb(120, 127, 144), collide = false })
	end
	K.light(room.flames, base + V3(0, 24, 0), rgb(176, 196, 232), 60, 0.95) -- 뚫린 하늘에서 내려온 별빛
	for k = 0, 5 do -- 둘레 벽이 새까맣게 묻히지 않게
		local a = (k + 0.5) / 6 * TAU
		K.light(room.flames, base + V3(math.sin(a) * 50, 20, -math.cos(a) * 50), rgb(156, 178, 214), 48, 0.55)
	end
	room.posts = { { base, 7 } } -- 비석: 몬스터가 돌아가게(SteerNav)
	-- 끊어진 사슬 · 큰 뼈 · 족쇄
	local function lay(name: string, deg: number, r: number, scale: number?, tilt: CFrame?)
		local a = math.rad(deg)
		local p = base + V3(math.sin(a), 0, -math.cos(a)) * r
		K.prop(name, K.face(p, base - p) * (tilt or CFrame.identity), room.decor, scale)
	end
	lay("BigBones", 74, 60, 0.74)
	lay("BigBones", 205, 62, 0.66)
	lay("BrokenShackle", 14, 52, 0.84)
	lay("BrokenShackle", 300, 56, 0.72)
	lay("BrokenShackle", 130, 58, 0.72)
	for _, c in { { 330, 44, 0.4 }, { 75, 52, 1.6 }, { 160, 50, -0.8 }, { 250, 50, 0.9 } } do -- 바닥에 늘어진 사슬
		local a = math.rad(c[1])
		local p = base + V3(math.sin(a) * c[2], 0.55, -math.cos(a) * c[2])
		K.prop("ChainLong", CFrame.new(p) * CFrame.Angles(0, c[3], 0) * CFrame.Angles(math.pi / 2, 0, 0) * CFrame.new(0, 12, 0), room.decor, 0.95)
	end
	lay("RubbleHeap", 105, 64)
	lay("RubbleLow", 255, 62)
	lay("LeanSkeleton", 224, 69.4, 0.74)
	lay("TornBanner", 140, 64)
	for _, d in { 18, 62, 140, 220, 320 } do
		local a = math.rad(d)
		flame(room, base + V3(math.sin(a) * (R - 8), 14, -math.cos(a) * (R - 8)), 1, true)
	end
	room.pillars = {}
end

-- 단계 하나의 석실. base = 바닥 윗면 가운데
function Gen.room(slot: number, stage: number, seed: number?)
	local o = Floor4.slotOrigin(slot)
	local base = V3(o.X, Floor4.stageY(stage), o.Z)
	local model = Instance.new("Model")
	model.Name = string.format("Stage%d", stage)
	local look = Floor4.look(stage)
	local room = {
		model = model, base = base, center = base, stage = stage, look = look, half = HALF,
		doors = {} :: { [string]: any }, pillars = {} :: { BasePart },
	} :: any
	room.shell, room.decor, room.flames = folder(model, "Shell"), folder(model, "Decor"), folder(model, "Flames")
	local rng = Random.new(seed or math.random(1, 1e6))
	if look ~= "TOP" then
		room.floor = K.block(room.shell, if look == "PALE" then "PaleFloor" else "Floor", V3(HALF * 2 + T * 2 + 4, 4, HALF * 2 + T * 2 + 4), CFrame.new(base - V3(0, 2, 0)))
	end
	LOOKS[look](room, rng)
	if room.posts then
		room.nav = SteerNav.new(room.posts)
	end
	local half = room.half
	room.arrive = CFrame.lookAt(base + V3(0, 3, half - 13), base + V3(0, 3, 0))
	-- 몬스터가 쏟아지는 자리: 남쪽(올라온 쪽)을 빼고 둥글게
	room.spawnRing = {}
	for i = 0, 15 do
		local a = math.rad(-150 + i * 20)
		table.insert(room.spawnRing, base + V3(math.sin(a), 3 / 38, -math.cos(a)) * 38)
	end
	model.Parent = rootFolder()
	return room
end

-- 트롤이 쇠창살을 벌리고 나온다(10단계)
function Gen.burstGate(room): Vector3
	local g = room.gate
	if not g then
		return room.base + V3(0, 3, -HALF + 14)
	end
	for _, p in g.bars do
		p:Destroy()
	end
	g.bars = K.prop("GateBent", g.at(0, 0, 1), room.shell)
	return g.at(0, 3, -10).Position
end

---------------------------------------------------------------- 미리 받아 둘 모형(처음 들어설 때 그림이 안 입혀진 흰 돌로 보이지 않게): client/Floor4Fx.preload 가 앞 단계에서 받음
Gen.PRELOAD = {
	ROOM = "DoorFrame DoorLeafL DoorLeafR BackDoor StairFlight KeyCourage KeyWisdom KeyEndurance KeyFate Plinth PlinthB Cornice CornerPillar CeilBeam FloorSeal Niche FlameRing StatueGuard RubbleHeap RubbleLow ChainLong ChainBlock ShieldSpear Backpack LeanSkeleton CampPot TallyStone TornBanner StatueFallen BrokenShackle Hourglass HourTop HourBottom TrialChest TrialLid",
	SHAFT = "WallStair WallStairEnd RuinBridge",
	HEAT = "PillarHot FireGrate LavaCrack FireVent EmberHeap MeltedCandle", COLD = "PillarFrost IceDoor Icicles IceSpikesB FrozenMan SnowHeap",
	GRIEF = "OldTable OldChair OldClock CrackMirror LoneDoor RockingHorse Portrait",
	PALE = "PaleColumn WingWall WingPanel", TOP = "GateArch GateBars GateBent SteleDais FifthStele BigBones",
	WISDOM = "MazePost AxeSlot AxeSwing AxeBeam ArrowHoles ArrowBits SpikePlate SpikeSet EyeWall EyePillar ExitArch", LOCKED = "FateRing FateSpokes CellSkeleton RustShackles",
	ARENA = "ArenaPost ArenaCap ArenaGate ArenaBars Stand StandArch StandStep StatueSitL StatueStandL SandWeapons LooseSword LooseSpear LooseShield BronzeGong",
	LARKAZ = "TorchPier TorchIron BrickPlinth BrickRib HallArch HiddenFrame BossFrame BossLeafL BossLeafR CaveShell CircleStone GemAltar RedGem IronBrazier Portcullis SkullHeap SkullMount BullBlock BullSkull GoatPole GoatPoleFoot",
	GARDEN = "GrandIsle EarthCeil HangGarden BushRose BushViolet BushGreen Wisteria FountainJet GardenShears",
}
function Gen.publishPreload()
	local kit = game:GetService("ServerStorage"):FindFirstChild("DungeonKit")
	local props = kit and kit:FindFirstChild("Props")
	if not props or ReplicatedStorage:FindFirstChild("F4Preload") then
		return
	end
	local f = folder(ReplicatedStorage, "F4Preload")
	for key, names in Gen.PRELOAD do
		local lines = {}
		for _, n in string.split(names, " ") do
			local m = props:FindFirstChild(n)
			for _, d in if m then m:GetDescendants() else {} do
				if d:IsA("MeshPart") then
					table.insert(lines, d.MeshId .. " " .. (if d.Name == "Body" then K.Props.SKIN[n] or d.TextureID else d.TextureID))
				end
			end
		end
		local tag = if key == "PALE" then "F4P." elseif key == "GARDEN" then "F4G." else nil
		if tag then -- 자리에 맞춰 다시 칠한 그림(하얀 문 · 정원)
			for name, id in K.Props.SKIN do
				if string.sub(name, 1, 4) == tag then
					local m = props:FindFirstChild(string.sub(name, 5))
					local b = m and m:FindFirstChild("Body")
					table.insert(lines, (if b then (b :: MeshPart).MeshId else "") .. " " .. id)
				end
			end
		end
		local lod = ReplicatedStorage:FindFirstChild("DungeonLod")
		for _, n in if key == "COLD" then { "IceSpikes", "IceSpikesB" } elseif key == "WISDOM" then { "ArrowOne" } else {} do -- 화면이 그때그때 만드는 것(바닥에서 솟는 얼음 · 화살): 처음 나올 때 그림이 아직 안 와 잿빛 덩어리로 보였음
			local b = lod and lod:FindFirstChild(n .. ".Body")
			if b then
				table.insert(lines, (b :: MeshPart).MeshId .. " " .. (b :: MeshPart).TextureID)
			end
		end
		local v = Instance.new("StringValue")
		v.Name, v.Value = key, table.concat(lines, "\n")
		v.Parent = f
	end
end

---------------------------------------------------------------- 시련이 바꿔 놓는 모습(원작: 덥고, 춥고, 슬프다 — 환각). 끝나면 제 모습으로
local THEME = {}
local function hidePart(room, p: BasePart, ghost: boolean?) -- ghost = 부딪히지도 않게
	table.insert(room.hidden, { p, p.Transparency, p.CanCollide })
	p.Transparency = 1
	if ghost then
		p.CanCollide = false
	end
end
local function swapPillars(room, name: string)
	if room.look == "PALE" then
		return
	end
	for i, p in room.pillars do
		hidePart(room, p)
	end
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			K.prop(name, CFrame.new(room.base + V3(sx * (room.half - 4.3), 0, sz * (room.half - 4.3))) * CFrame.Angles(0, (sx + sz * 2) * math.pi / 2, 0), room.theme, 1, { solid = false })
		end
	end
end
-- 벽 밑에 번진 빛 · 서리(모양은 client/Floor4Fx): 벽마다 한 장
local function wallGlow(room, kind: string)
	for _, key in ORDER do
		local p = K.solid(room.theme, V3(room.half * 2, 0.2, 0.2), wallCF(room.base, SIDES[key], room.half, 0, 0, -3.2))
		p.Name, p.CanCollide, p.CanQuery = "WallGlow", false, false
		p:SetAttribute("Kind", kind)
		CollectionService:AddTag(p, "F4WallGlow")
	end
end

local HOT = rgb(255, 156, 100) -- 불빛. 더 붉거나 세면 방 전체가 주황 한 색으로 뜸(시안: 돌은 잿빛, 벽 밑만 벌겋게)
function THEME.HEAT(room, rng: Random)
	local base, f = room.base, room.theme
	swapPillars(room, "PillarHot")
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			local p = base + V3(sx * 30, 0, sz * 27)
			K.prop("FireGrate", CFrame.new(p), f)
			K.fire(p + V3(0, 0.8, 0), f, "grate", 1, nil, 0.45, HOT)
		end
	end
	K.prop("LavaCrack", CFrame.new(base + V3(-14, 0.02, 26)) * CFrame.Angles(0, 0.9, 0), f, V3(1.05, 1, 1.05))
	K.prop("LavaCrack", CFrame.new(base + V3(20, 0.02, -24)) * CFrame.Angles(0, 2.5, 0), f)
	K.prop("LavaCrack", CFrame.new(base + V3(-30, 0.02, -16)) * CFrame.Angles(0, 1.8, 0), f, V3(0.8, 1, 0.8))
	K.light(f, base + V3(-14, 3, 26), HOT, 18, 0.8)
	K.light(f, base + V3(20, 3, -24), HOT, 18, 0.8)
	for _, key in { "E", "W" } do
		for _, s in { -1, 1 } do
			local cf = wallCF(base, SIDES[key], room.half, s * 31, 0, 0)
			K.prop("FireVent", cf, f)
			K.fire((cf * CFrame.new(0, 5.4, -4.4)).Position, f, "vent", 1, nil, 0.45, HOT)
		end
	end
	for i, d in { 40, 140, 215, 325 } do
		local a = math.rad(d + rng:NextNumber(-8, 8))
		local p = base + V3(math.sin(a), 0, -math.cos(a)) * 47
		K.prop(if i % 2 == 0 then "EmberHeap" else "MeltedCandle", K.yaw(p, rng:NextNumber(0, TAU)), f, if i % 2 == 0 then 0.94 else 0.64)
		if i % 2 == 0 then
			K.fire(p + V3(0, 2.1, 0), f, "ember", 1.55, nil, 0.5, HOT)
		end
	end
	wallGlow(room, "HEAT")
end

function THEME.COLD(room, rng: Random)
	local base, f = room.base, room.theme
	swapPillars(room, "PillarFrost")
	for _, key in ORDER do
		local side = SIDES[key]
		if key ~= "S" then
			K.prop("IceDoor", wallCF(base, side, room.half, 0, 0, -1), f)
		end
		for i = -3, 3 do -- 돌띠 밑에 매달린 고드름
			if rng:NextNumber() < 0.8 then
				K.prop("Icicles", wallCF(base, side, room.half, i * 13, 33.6, -1.3), f, V3(0.93, rng:NextNumber(0.8, 1.5), 1))
			end
		end
		for _, s in { -1, 1 } do
			local r = rng:NextNumber()
			local cf = wallCF(base, side, room.half, s * rng:NextNumber(27, 35), 0, -7) * CFrame.Angles(0, rng:NextNumber(-0.8, 0.8), 0)
			if r < 0.55 then
				K.prop("IceSpikesB", cf, f, rng:NextNumber(0.76, 1.04))
			elseif r < 0.72 then
				K.prop("FrozenMan", cf, f, 0.68) -- 얼음 속 사람이 우리와 같은 키
			end
		end
	end
	if room.look == "ROOM" then
		for _, z in { -28, 0, 28 } do -- 들보에도
			for _, x in { -36, -22, 22, 36 } do
				K.prop("Icicles", CFrame.new(base + V3(x, Floor4.WALL_H - 5.4, z)), f, V3(0.9, rng:NextNumber(0.9, 1.7), 1.6))
			end
		end
	end
	for _, c in { { -1, -1 }, { 1, 1 }, { 1, -1 } } do
		local p = base + V3(c[1] * (room.half - 15), 0, c[2] * (room.half - 15))
		K.prop("SnowHeap", K.face(p, base - p) * CFrame.Angles(0, rng:NextNumber(-0.4, 0.4), 0), f)
	end
	for _, d in { 45, 135, 225, 315 } do
		local a = math.rad(d)
		K.light(f, base + V3(math.sin(a) * 34, 12, -math.cos(a) * 34), rgb(204, 224, 242), 44, 0.75)
	end
	if room.floor then
		room.floorColor = room.floor.Color
		room.floor.Color = room.floor.Color:Lerp(rgb(206, 214, 224), 0.6) -- 눈이 얇게 덮여 희끗함
	end
	wallGlow(room, "COLD")
	mist(f, base, room.half * 2 - 1, "SNOW")
end

-- 슬픔: 벽도 천장도 없는 어둠, 검은 물 같은 바닥에 비친 옛집의 물건들. 크기 = 시안에서 사람 키와 잰 비(시계 2.9 · 거울 2.4 · 문 2.7 · 탁자 1.2 배)
local HOUSE = { -- 이름, x, z, 바라보는 각도(도), 크기, 높이
	{ "OldTable", -27, -9, 20, 0.92 }, { "OldChair", -35, -6, 100, 0.84 }, { "OldClock", -13, -31, 8, 0.84 }, { "CrackMirror", 14, -30, -12, 0.88 }, { "LoneDoor", 33, -14, -50, 0.92 },
	{ "RockingHorse", 26, 19, 200, 0.96 }, { "Portrait", 0, -39, 0, 0.86, 7 }, { "OldChair", -24, 26, -30, 0.84 }, { "Portrait", -39, 13, 75, 0.74, 6 },
}
function THEME.GRIEF(room, _rng: Random)
	local base, f = room.base, room.theme
	local R = room.half - 0.6 -- 벽 바로 앞(더 안쪽이면 들어선 사람 뒤의 카메라가 어둠 밖으로 나가 화면이 새까매짐)
	for _, key in ORDER do
		K.dark(f, V3(R * 2 + 2, 78, 1), wallCF(base, SIDES[key], R, 0, 17, 0.5), true)
	end
	K.dark(f, V3(R * 2, 1, R * 2), CFrame.new(base + V3(0, 46, 0)))
	K.dark(f, V3(R * 2, 1, R * 2), CFrame.new(base - V3(0, 21, 0)))
	for _, d in room.model:GetDescendants() do -- 바닥 · 벽에서 튀어나온 것(문 · 기둥 · 계단 · 들보) · 흩어진 물건을 모두 비움. 딛는 것은 그대로
		if d:IsA("BasePart") and d.Transparency < 1 and not d:IsDescendantOf(f) then
			local mesh = d:IsA("MeshPart")
			if mesh or d.Position.Y < base.Y + 1.2 or d.Size.Y < 8 then -- (얇은 돌띠도)
				hidePart(room, d, mesh and d.Position.Y > base.Y + 1)
			end
		end
	end
	local water = Instance.new("Part") -- 검은 물
	water.Name = "BlackWater"
	water.Size, water.CFrame = V3(R * 2, 0.1, R * 2), CFrame.new(base + V3(0, 0.02, 0))
	water.Anchored, water.CanCollide, water.CanQuery, water.CanTouch, water.CastShadow = true, false, false, false, false
	water.Material, water.Color, water.Transparency = Enum.Material.SmoothPlastic, rgb(2, 3, 5), 0.5 -- 유리 재질은 밑의 비친 모습을 새까맣게 삼킴
	water.Parent = f
	for _, h in HOUSE do
		local p = base + V3(h[2] :: number, h[6] or 0, h[3] :: number)
		local cf = CFrame.new(p) * CFrame.Angles(0, math.rad(180 + (h[4] :: number)), 0)
		K.prop(h[1] :: string, cf, f, h[5], { solid = false })
		local under = CFrame.new(p - V3(0, 2 * (h[6] or 0) :: number, 0)) * (cf.Rotation * CFrame.Angles(0, 0, math.pi)) -- 물에 비친 모습
		K.prop(h[1] :: string, under, f, h[5], { solid = false })
		local l = K.light(f, p + V3(0, 9, 0) + cf.LookVector * 5, rgb(216, 220, 226), 20, 1.5)
		K.light(f, V3(p.X, base.Y * 2 - p.Y - 9, p.Z) + cf.LookVector * 5, rgb(206, 212, 222), 17, 1.7) -- 물에 비친 모습 쪽
		local halo = K.solid(f, V3(1, 1, 1), CFrame.new(p + V3(0, 6, 0) - cf.LookVector * 3)) -- 물건 뒤에 번진 흰 빛
		halo.CanCollide, halo.CanQuery, halo.Name = false, false, "Halo"
		halo:SetAttribute("Halo", 9)
		CollectionService:AddTag(halo, "F4Halo")
		l.Name = "HouseLight"
	end
end

function Gen.theme(room, kind: string, rng: Random)
	Gen.untheme(room)
	room.hidden = {}
	room.theme = folder(room.model, "Theme")
	room.flames.Parent = nil -- 푸른 불꽃이 꺼진다
	THEME[kind](room, rng)
end
function Gen.untheme(room)
	if not room.theme then
		return
	end
	room.theme:Destroy()
	room.theme = nil
	for _, h in room.hidden do
		if h[1].Parent then
			h[1].Transparency, h[1].CanCollide = h[2], h[3]
		end
	end
	if room.floorColor then
		room.floor.Color = room.floorColor
		room.floorColor = nil
	end
	room.hidden = nil
	if room.model.Parent then
		room.flames.Parent = room.model
	end
end

---------------------------------------------------------------- 모래시계(인내: 30초). 모래가 흘러내리는 모습은 client/Floor4Fx 가 그림
function Gen.hourglass(parent: Instance, at: Vector3, time: number): Model
	local m = Instance.new("Model")
	m.Name = "Hourglass"
	local cf = CFrame.new(at)
	K.prop("Hourglass", cf, m)
	for _, p in K.prop("HourBottom", cf * CFrame.new(0, 2.75, 0), m) do
		p.Name = "SandBottom"
	end
	for _, p in K.prop("HourTop", cf * CFrame.new(0, 8.55, 0), m) do
		p.Name = "SandTop"
	end
	K.solid(m, V3(9, 17, 9), cf * CFrame.new(0, 8.5, 0))
	m:SetAttribute("At", at)
	m:SetAttribute("T0", Workspace:GetServerTimeNow())
	m:SetAttribute("Dur", time)
	CollectionService:AddTag(m, "F4Glass")
	m.Parent = parent
	return m
end

---------------------------------------------------------------- 상자(인내의 보상). 앞 = look 쪽
function Gen.chest(parent: Instance, at: Vector3, title: string, look: Vector3?): (Model, ProximityPrompt)
	local m = Instance.new("Model")
	m.Name = "TrialChest"
	local cf = K.face(at, look or V3(0, 0, 1))
	local S = 0.6 -- 닫은 높이 4.6(가슴께)
	local hinge = cf * CFrame.new(0, 4.6 * S, 3 * S)
	K.prop("TrialChest", cf, m, S)
	for _, p in K.prop("TrialLid", hinge, m, S) do
		p.Name = "Lid"
	end
	local body = K.solid(m, V3(9.6, 7, 6.2) * S, cf * CFrame.new(0, 3.5 * S, 0))
	body.Name = "ChestBody"
	m:SetAttribute("Hinge", hinge)
	local pr = K.prompt(body, "열기", title, 10, 0.8)
	m.Parent = parent
	return m, pr
end
function Gen.openChest(m: Model)
	if m:GetAttribute("Open") then
		return
	end
	m:SetAttribute("Open", true)
	local lids = {}
	for _, p in m:GetChildren() do
		if p.Name == "Lid" and p:IsA("BasePart") then
			table.insert(lids, p)
		end
	end
	local hinge = m:GetAttribute("Hinge") :: CFrame
	K.move(lids, { hinge = hinge, axis = V3(1, 0, 0), angle = 108, dur = 0.9, ease = "Back", dir = "Out" })
	K.light(m, (hinge * CFrame.new(0, 0.4, -1.8)).Position, rgb(255, 214, 130), 12, 0.8)
end

---------------------------------------------------------------- 5층 포탈 비석(원작: 중심부). 둥근 돌단 위, 앞 = toward
function Gen.stele(parent: Instance, at: Vector3, toward: Vector3): BasePart
	local cf = K.face(at, toward - at)
	K.prop("SteleDais", cf, parent)
	local slab = K.solid(parent, V3(8, 18, 2.8), cf * CFrame.new(0, 4.6 + 9, 0), true)
	slab.Name = "Stele"
	slab.CanQuery = true
	local look = Instance.new("Model")
	look.Name = "Look"
	for _, p in K.prop("FifthStele", cf * CFrame.new(0, 4.6, 0), look, 1, { solid = false }) do
		if string.sub(p.Name, -5) == ".Glow" then
			p.Name = "Glow"
			K.glow(p, nil)
		end
	end
	look.Parent = slab
	return slab
end
function Gen.wakeStele(slab: BasePart)
	local look = slab:FindFirstChild("Look")
	K.glow(look and look:FindFirstChild("Glow") :: BasePart?, rgb(126, 200, 255))
	K.light(slab, slab.Position + slab.CFrame.LookVector * 6, rgb(126, 200, 255), 34, 1.8)
end

---------------------------------------------------------------- 지혜의 미로(자리 9, 원작: 길이 복잡하고 함정 · 간간이 몬스터)
-- 석실과 같은 높이, 탑 자리에서 +Z 쪽. 입구(남쪽 가운데) → 출구(북쪽 가운데)
function Gen.maze(slot: number, y: number, rng: Random)
	local W = Floor4.WISDOM
	local cols, rows, cell, H = W.cols, W.rows, W.cell, W.wallH
	local o = Floor4.slotOrigin(slot)
	local center = V3(o.X, y, o.Z + Floor4.MAZE_Z)
	local width, length = cols * cell, rows * cell
	local TH = 3
	local FL = 0.6 -- 불꽃이 비추는 세기: 좁은 통로라 세면 벽이 하얗게 뜸
	local model = Instance.new("Model")
	model.Name = "WisdomMaze"
	local wallsF, decor = folder(model, "Shell"), folder(model, "Decor")
	K.block(wallsF, "MazeFloor", V3(width + 20, 4, length + cell * 2 + 20), CFrame.new(center - V3(0, 2, 0)))
	K.block(wallsF, "Ceil", V3(width + 20, 4, length + cell * 2 + 20), CFrame.new(center + V3(0, H + 2, 0)), { color = rgb(44, 48, 58) })
	local grid = GridMaze.new(cols, rows, cell, center)
	local entryC, exitC = math.ceil(cols / 2), math.ceil(cols / 2)
	grid:carve(rng, entryC, rows, 0.08)
	grid.h[entryC][rows + 1] = false -- 입구(남쪽 바깥)
	grid.h[exitC][1] = false -- 출구(북쪽 바깥)
	-- 벽 면 하나 = { cf(벽 면 밑 가운데, 앞 = 통로 쪽), used }
	local faces: { any } = {}
	local built = grid:build(H, TH, function(cf: CFrame, size: Vector3, _key: string)
		local wall = K.block(wallsF, "Maze", size, cf)
		local nrm = if size.X > size.Z then V3(0, 0, 1) else V3(1, 0, 0)
		for _, s in { -1, 1 } do
			local p = cf.Position - V3(0, H / 2, 0) + nrm * s * (TH / 2)
			local mid = p + nrm * s * 4
			if math.abs(mid.X - center.X) < width / 2 and math.abs(mid.Z - center.Z) < length / 2 then
				table.insert(faces, { cf = CFrame.lookAt(p, p + nrm * s), used = false })
			end
		end
		return wall
	end)
	grid:join(built)
	for i = #faces, 2, -1 do
		local j = rng:NextInteger(1, i)
		faces[i], faces[j] = faces[j], faces[i]
	end
	local function cellPos(c: number, r: number): Vector3
		return grid:cellPos(c, r)
	end
	-- 입구 칸 바깥: 내려온 계단 자리(막힌 방)
	local entryOut, exitOut = cellPos(entryC, rows + 1), cellPos(exitC, 0)
	for _, e in { entryOut, exitOut } do
		for _, sx in { -1, 1 } do
			K.block(wallsF, "Maze", V3(TH, H, cell), CFrame.new(e + V3(sx * (cell / 2 + TH / 2 - 1.5), H / 2, 0)))
		end
	end
	K.block(wallsF, "Maze", V3(cell + TH, H, TH), CFrame.new(entryOut + V3(0, H / 2, cell / 2)))
	K.prop("BackDoor", CFrame.lookAt(entryOut + V3(0, 0, cell / 2 - 1.6), entryOut), wallsF, V3(0.92, 0.92, 0.6))
	K.fire(entryOut + V3(-9, 12, 6), decor, "soul", 0.9, nil, FL)
	K.fire(entryOut + V3(9, 12, 6), decor, "soul", 0.9, nil, FL)
	-- 출구: 빛나는 눈을 새긴 아치와 위로 가는 계단
	local arch = CFrame.lookAt(exitOut - V3(0, 0, cell / 2 - 2), exitOut)
	local function at(u: number, v: number, w: number): CFrame
		return arch * CFrame.new(-u, v, w)
	end
	holedWall(wallsF, "Maze", at, cell / 2 + TH, H, { 15.4, 21.4 }, 4)
	K.prop("ExitArch", at(0, 0, 0.4), wallsF)
	for _, s in { -1, 1 } do
		K.solid(wallsF, V3(4.6, 21, 6), at(s * 9.9, 10.5, 0.4))
		K.block(wallsF, "Maze", V3(3, 52, 44), at(s * 9.4, 26, 26))
	end
	K.prop("StairFlight", at(0, 0, 0), wallsF, V3(0.93, 1, 1))
	K.solid(wallsF, V3(16, 1, 50.4), at(0, 12.1, 23.6) * CFrame.Angles(-RAMP, 0, 0) * CFrame.new(0, -0.5, 0))
	K.block(wallsF, "Ceil", V3(18, 2, 52), at(0, 36, 27) * CFrame.Angles(-RAMP, 0, 0) * CFrame.new(0, 1, 0))
	K.dark(wallsF, V3(18, 40, 1), at(0, 38, 47), true)
	K.light(wallsF, at(0, 14, 12).Position, rgb(166, 216, 240), 40, 1.1)
	K.light(wallsF, at(0, 20, -8).Position, rgb(166, 216, 240), 26, 0.65)
	local trig = K.solid(wallsF, V3(12, 1, 3), at(0, 1.2, 1))
	trig.CanCollide, trig.CanQuery = false, false
	local pr = K.prompt(trig, "오르기", "지혜의 계단", 12, 0.5)
	pr.Name = "ClimbPrompt"

	-- 칸 고르기: 입구 · 출구 칸과 그 옆은 비운다
	local cells, straight = {}, {}
	for c = 1, cols do
		for r = 1, rows do
			if not ((c == entryC and r >= rows - 1) or (c == exitC and r <= 2)) then
				table.insert(cells, { c, r })
			end
		end
	end
	for i = #cells, 2, -1 do
		local j = rng:NextInteger(1, i)
		cells[i], cells[j] = cells[j], cells[i]
	end
	local function take(want: (number, number) -> any): (any, any)
		for i, c in cells do
			local ok = want(c[1], c[2])
			if ok then
				table.remove(cells, i)
				return c, ok
			end
		end
		return nil, nil
	end
	-- 곧은 통로 칸: 두 벽 사이를 가로지르는 방향(벽에서 벽으로)
	local function across(c: number, r: number): Vector3?
		local e, w, n, s = grid:open(c, r, 1, 0), grid:open(c, r, -1, 0), grid:open(c, r, 0, -1), grid:open(c, r, 0, 1)
		if not e and not w and (n or s) then
			return V3(1, 0, 0)
		elseif not n and not s and (e or w) then
			return V3(0, 0, 1)
		end
		return nil
	end
	-- 도끼 추
	local axes, arrows, spikes = {}, {}, {}
	for i = 1, W.axes do
		local c, dir = take(across)
		if c then
			local p = cellPos(c[1], c[2])
			K.prop("AxeBeam", CFrame.fromMatrix(p + V3(0, H - 1, 0), dir, UP), decor, V3(0.92, 1, 1))
			local hinge = CFrame.fromMatrix(p + V3(0, Floor4.AXE.hinge, 0), dir, UP)
			for _, s in { -1, 1 } do -- 날이 드나드는 돌테 두른 홈
				local wall = p + dir * s * (cell / 2 - TH / 2)
				local cf = CFrame.lookAt(wall, wall - dir * s)
				K.prop("AxeSlot", cf, decor)
				K.solid(decor, V3(6.4, 18.4, 2.1), cf * CFrame.new(0, 9.2, -1.05))
			end
			local phase = i * 0.37
			for _, q in K.prop("AxeSwing", hinge, decor) do
				q:SetAttribute("Hinge", hinge)
				q:SetAttribute("Phase", phase)
				CollectionService:AddTag(q, "F4Axe")
			end
			table.insert(axes, { hinge = hinge, phase = phase, hit = {} })
			for _, f in faces do -- 추가 스치는 벽에는 눈을 안 새김
				if (f.cf.Position - p).Magnitude < cell / 2 + 2 then
					f.used = true
				end
			end
		end
	end
	-- 화살 구멍: 통로 옆 벽에서 맞은편으로
	for _ = 1, W.arrows do
		local c, dir = take(across)
		if c then
			local p = cellPos(c[1], c[2])
			local s = if rng:NextNumber() < 0.5 then 1 else -1
			local face = p + dir * s * (cell / 2 - TH / 2)
			local cf = CFrame.lookAt(face, face - dir * s)
			for _, f in faces do -- 이 벽 면에는 눈을 안 새김
				if (f.cf.Position - face).Magnitude < 3 then
					f.used = true
				end
			end
			local parts = K.prop("ArrowHoles", cf * CFrame.new(0, 3.4, 0), decor)
			K.prop("ArrowBits", CFrame.new(p - dir * s * 6) * CFrame.Angles(0, rng:NextNumber(0, TAU), 0), decor)
			local head = parts[1]
			if head then
				head:SetAttribute("Face", cf * CFrame.new(0, 4.8, 0))
				head:SetAttribute("Range", cell - TH)
				CollectionService:AddTag(head, "F4Arrow")
			end
			table.insert(arrows, { pos = p, cf = cf, part = head, armedAt = 0, firing = false })
		end
	end
	-- 바닥 가시
	for _ = 1, W.spikes do
		local c = take(function()
			return true
		end)
		if c then
			local p = cellPos(c[1], c[2]) + V3(rng:NextNumber(-4, 4), 0, rng:NextNumber(-4, 4))
			K.prop("SpikePlate", CFrame.new(p), decor)
			table.insert(spikes, { pos = p, tips = K.prop("SpikeSet", CFrame.new(p - V3(0, 4.5, 0)), decor), armedAt = 0, firing = false })
		end
	end
	local packs = {}
	for _ = 1, W.packs do
		local c = take(function()
			return true
		end)
		if c then
			table.insert(packs, cellPos(c[1], c[2]) + V3(0, 3, 0))
		end
	end
	-- 벽에 새긴 눈 · 갈림길 기둥 · 푸른 불꽃
	local eyes = 0
	for _, f in faces do
		if eyes < 13 and not f.used then
			eyes += 1
			K.prop("EyeWall", f.cf * CFrame.new(0, rng:NextNumber(10.5, 14), 0.08), decor)
		end
	end
	local pillars = 0
	for c = 1, cols + 1 do -- 벽이 꺾이거나 갈리거나 끝나는 자리마다 모서리 돌기둥(시안 자리 14), 그 가운데 몇은 눈을 새긴 기둥
		for r = 1, rows + 1 do
			local hL, hR = c > 1 and grid.h[c - 1][r], c <= cols and grid.h[c][r]
			local vU, vD = r > 1 and grid.v[c][r - 1], r <= rows and grid.v[c][r]
			local h, v = hL or hR, vU or vD
			if (h or v) and not (h and not v and hL and hR) and not (v and not h and vU and vD) then
				local cf = CFrame.new(cellPos(c, r) - V3(cell / 2, 0, cell / 2))
				if pillars < 7 and c > 1 and r > 1 and c <= cols and r <= rows and rng:NextNumber() < 0.24 then
					pillars += 1
					K.prop("EyePillar", cf, decor, V3(0.86, 1, 0.86))
				else
					K.prop("MazePost", cf * CFrame.Angles(0, rng:NextInteger(0, 3) * math.pi / 2, 0), decor, nil, { solid = false })
				end
			end
		end
	end
	for c = 1, cols do
		for r = 1, rows do
			if (c + r * 2) % 3 == 0 then
				K.fire(cellPos(c, r) + V3(rng:NextNumber(-4, 4), 15 + rng:NextNumber(-2, 2), rng:NextNumber(-4, 4)), decor, "soul", 0.95, 120, FL)
			end
		end
	end
	model.Parent = rootFolder()
	return {
		model = model, straight = straight,
		arrive = CFrame.lookAt(entryOut + V3(0, 3, 2), entryOut + V3(0, 3, -10)),
		prompt = pr, spikes = spikes, arrows = arrows, axes = axes, packs = packs, nav = grid:nav(),
	}
end

---------------------------------------------------------------- 밀실(자리 10, 운명의 함정): 날짜를 새긴 벽 · 천천히 도는 바퀴 · 보랏빛 불꽃
function Gen.cell(slot: number, y: number)
	local o = Floor4.slotOrigin(slot)
	local c = V3(o.X, y, o.Z + Floor4.CELL_Z)
	local model = Instance.new("Model")
	model.Name = "LockedCell"
	local h, H, hole = 20, 28, 10.2
	for _, d in { V3(1, 0, 0), V3(-1, 0, 0), V3(0, 0, 1), V3(0, 0, -1) } do -- 바퀴가 앉은 자리만 비운 바닥
		local w = h + 3 - hole
		K.block(model, "Floor", if d.X ~= 0 then V3(w, 4, h * 2 + 6) else V3(hole * 2, 4, w), CFrame.new(c + d * (hole + w / 2) - V3(0, 2, 0)))
	end
	K.block(model, "Ceil", V3(h * 2 + 6, 3, h * 2 + 6), CFrame.new(c + V3(0, H + 1.5, 0)))
	for _, key in ORDER do
		K.block(model, "Tally", V3(h * 2 + 6, H, 3), wallCF(c, SIDES[key], h, 0, H / 2, 1.5))
	end
	K.prop("FateRing", CFrame.new(c), model)
	K.disc(model, c + V3(0, 0.7, 0), 12, 3)
	K.spin(K.prop("FateSpokes", CFrame.new(c), model), CFrame.new(c), 7)
	K.prop("CellSkeleton", CFrame.lookAt(c + V3(-15.5, 0, -14.5), c + V3(-4, 0, 4)), model, 1.05)
	K.prop("RustShackles", CFrame.lookAt(c + V3(-15.6, 0, 9), c + V3(0, 0, 7)), model, 0.76)
	K.fire(c + V3(0, 5.4, -4.5), model, "soulv", 0.5, nil, 0.62) -- 시안: 바퀴 위 눈높이에 뜬 조그만 불꽃
	K.light(model, c + V3(0, 24, 0), rgb(172, 204, 206), 40, 1.5) -- 위에서 내려온 서늘한 빛이 벽 윗쪽을 밝힘
	model.Parent = rootFolder()
	return { model = model, arrive = CFrame.lookAt(c + V3(0, 3.7, 4), c + V3(0, 3.7, -5)) }
end

return Gen
