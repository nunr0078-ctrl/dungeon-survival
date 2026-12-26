-- 5층 대마경 꾸밈(12-26, 시안 assets/floor5 의 자리 1~13 · 22~24 와 번호 1~60 · 85~90): 쟁반 바위 위 야영지 · 원반 땅 열넷 · 협곡 길가 · 로프 자리
--   소품 = ServerStorage.DungeonKit.Props (tools/floor5_kit.luau). 놓는 도구는 Floor4Kit · Floor2Props, 땅은 Floor5Generator
--   움직이는 것 · 빛 · 안개는 자리만 정하고 모양은 client/Floor5Fx 가 그림(꼬리표 F5Glow · F5Mist · F5Shaft · F5Fall · F5Bob · F5Sheen · F5Shadow · F5Haze · F5Wisp)
local CollectionService = game:GetService("CollectionService")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local K = require(script.Parent.Floor4Kit)

local Scene = {}
local P = K.Props
local V3, rgb = Vector3.new, Color3.fromRGB
local M = Enum.Material
local TAU = math.pi * 2
local terrain = Workspace.Terrain
local FLAME, ICE, PALE = rgb(255, 160, 96), rgb(150, 214, 255), rgb(190, 220, 236)

local Gen: any = nil -- Floor5Generator(서로 부르니 dress 때 받음)

local function put(parent: Instance, name: string, at: Vector3, look: Vector3, scale: any?, o: any?): { BasePart }
	return P.place(name, P.face(at, look), parent, scale, nil, o)
end
local function mark(parent: Instance, tag: string, cf: CFrame, size: Vector3, attrs: any?): Part
	local p = K.solid(parent, size, cf)
	p.Name, p.CanCollide, p.CanQuery = tag, false, false
	for k, v in attrs or {} do
		p:SetAttribute(k, v)
	end
	CollectionService:AddTag(p, tag)
	return p
end
local function glow(parent: Instance, pos: Vector3, color: Color3, range: number, bright: number, flick: boolean?)
	mark(parent, "F5Glow", CFrame.new(pos), Vector3.one, { C = color, R = range, B = bright, Flick = flick })
end
local function lavaSpot(parent: Instance, at: Vector3, r: number) -- 밟으면 데는 자리(그림은 소품에 있음)
	local p = K.solid(parent, V3(1, r * 2, r * 2), CFrame.new(at) * CFrame.Angles(0, 0, math.pi / 2))
	p.Shape = Enum.PartType.Cylinder
	p.Name, p.CanCollide, p.CanQuery = "LavaSpot", false, true
	p:SetAttribute("Lava", true)
	return p
end

---------------------------------------------------------------- 로프(시안 27 · 28, 자리 6): 말뚝 둘 · 늘어진 밧줄 · 갈고리 · 옆에 끊어진 다리
function Scene.rope(parent: Instance, field: string, ea: Vector3, eb: Vector3, dir: Vector3, side: Vector3, rng: Random)
	local f = Instance.new("Folder")
	f.Name = "Rope"
	local a, b = ea - dir * 5, eb + dir * 5
	put(f, "RopePost", a, -dir, 1, { solid = false })
	put(f, "RopePost", b, dir, 1, { solid = false })
	local ta, tb = a + V3(0, 10, 0), b + V3(0, 10, 0)
	local n = 5
	local function sag(t: number): Vector3
		return ta:Lerp(tb, t) - V3(0, math.sin(t * math.pi) * 1.5, 0)
	end
	for i = 1, n do
		local p, q = sag((i - 1) / n), sag(i / n)
		P.place("RopeLine", CFrame.lookAt((p + q) / 2, q) * CFrame.Angles(0, math.pi / 2, 0), f, V3((q - p).Magnitude / 10 * 1.02, 1, 1), nil, { solid = false })
	end
	P.place("RopeHook", CFrame.lookAt(sag(0.16), sag(0.16) + side), f, 1.1, nil, { solid = false })
	-- 끊어진 다리: 양쪽에 반씩 매달려 늘어짐(가끔)
	if rng:NextNumber() < 0.7 then
		local s = side * (if rng:NextNumber() < 0.5 then 1 else -1) * 9.5
		put(f, "BrokenBridge", ea + dir * 8.6 + s, dir, 1, { solid = false })
		if rng:NextNumber() < 0.5 then
			put(f, "BrokenBridge", eb - dir * 8.6 + s, -dir, 1, { solid = false })
		end
	end
	local function post(at: Vector3): BasePart
		P.trunk(at, 1, 11, f)
		local h = K.solid(f, V3(1.6, 4, 1.6), CFrame.new(at + V3(0, 3.4, 0)))
		h.CanCollide, h.CanQuery, h.Name = false, false, "RopePost"
		return h
	end
	local rope = { postA = post(a), postB = post(b), a = a + side * 3 - dir * 2 + V3(0, 3, 0), b = b + side * 3 + dir * 2 + V3(0, 3, 0), hang = { ta - V3(0, 3.2, 0), tb - V3(0, 3.2, 0) } }
	f.Parent = parent
	return rope
end

---------------------------------------------------------------- 야영지(자리 1 · 2, 시안 1~12 · 15 · 18): 쟁반 바위 둘레에 네 무리
function Scene.camp(land, top: Vector3)
	local f = Instance.new("Folder")
	f.Name = "Camp"
	local function at(deg: number, r: number): Vector3
		local a = math.rad(deg)
		return top + V3(math.cos(a), 0, math.sin(a)) * r
	end
	local function inward(p: Vector3, turn: number?): Vector3
		return CFrame.Angles(0, math.rad(turn or 0), 0):VectorToWorldSpace((top - p) * V3(1, 0, 1))
	end
	local function item(name: string, deg: number, r: number, turn: number?, s: number?, o: any?)
		local p = at(deg, r)
		return put(f, name, p, inward(p, turn), s, o)
	end
	for q = 0, 3 do
		local c = 45 + q * 90
		-- 벼랑 끝 밧줄 난간과 그 끝의 길 표시 돌탑
		for _, d in { -11.25, 11.25 } do
			local a = math.rad(c + d)
			local dir = V3(math.cos(a), 0, math.sin(a))
			P.place("RopeRail", P.face(top + dir * 63.5, dir), f, 1, nil, { solid = false })
		end
		item("RagCairn", c - 25.5, 60, q * 70, 0.9)
		item("RagCairn", c + 25.5, 60, q * 70 + 140, 0.8)
		-- 모닥불과 솥, 둘레에 의자
		local fire = at(c, 31)
		put(f, "CampCauldron", fire, inward(fire), 1)
		K.fire(fire + V3(0, 1.1, 0), f, "camp", 1.05, nil, 0.62)
		item("FurBench", c + 14, 28, 62, 0.95)
		item("FurBench", c - 13, 36, -118, 0.95)
		-- 천막: 가운데 큰 것, 양옆 가죽 천막
		item("BigTent", c, 49.5, 0, 1)
		item("HideTentS", c + 21, 50, -14, 1.05)
		item("HideTentS", c - 21, 49, 16, 0.98)
	end
	-- 무리마다 다른 살림
	item("CargoPile", 45 + 11.5, 57, 8, 0.95)
	item("WeaponStand", 45 - 17, 39, -24)
	item("ClanBanner", 45 + 9.5, 40.5, 6)
	item("BedRoll", 45 + 23, 38, 80)
	item("SackCart", 135 - 14, 57.5, 100, 0.95)
	item("HideRack", 135 + 17, 40, 30)
	item("ClanBanner", 135 - 9.5, 40.5, -6)
	item("BedRoll", 135 - 23, 39, -70)
	item("MapBoard", 225 + 19, 37, 20)
	item("CargoPile", 225 - 12, 57, -10, 1)
	item("ClanBanner", 225 + 9.5, 40.5, 4)
	item("WeaponStand", 225 - 19, 40, 28)
	item("BedRoll", 225 - 27, 36, 60)
	item("HideRack", 315 - 17, 40, -30)
	item("SackCart", 315 + 13, 57, 70, 0.95)
	item("ClanBanner", 315 - 9.5, 40.5, -4)
	item("BedRoll", 315 + 24, 38, 100)
	-- 미끄럼틀 머리의 붉은 유리등: 천장 빛이 닿지 않는 네 곳만(가운데는 밝아서 두지 않음)
	for k = 0, 3 do
		local d = k * 90
		local p = at(d + 14.5, 57)
		local out = p - top
		local cf = P.face(p, CFrame.Angles(0, math.rad(90), 0):VectorToWorldSpace(out)) -- 등이 미끄럼틀 쪽으로 걸리게
		for _, p2 in P.place("RedLampPost", cf, f, 1) do
			if p2.Name == "RedLampPost.Glow" then
				p2.Color = rgb(176, 40, 30) -- 가까이서 빨간 덩어리로 번지지 않게
			end
		end
		glow(f, (cf * CFrame.new(-3.5, 9.6, 0)).Position, rgb(255, 66, 50), 24, 0.7)
	end
	-- 기다리기 비석: 빛기둥 아래, 북쪽을 등지고 섬
	local slab = P.stele("SoulStele", CFrame.lookAt(top + V3(0, 0, -13), top), f, 5, "F5")
	local look = slab:FindFirstChild("Look")
	local crack = look and look:FindFirstChild("Glow") :: BasePart?
	if crack then
		crack.Material, crack.Color = M.Neon, rgb(255, 84, 66)
	end
	land.waitStele = slab
	f.Parent = land.folder
end

-- 울부짖는 해골 절벽(시안 8 · 37): 처음에는 벽 판 속에 묻혀 파란 덩이만 비어져 나왔음(12-26 저녁) → 벽보다 앞으로 나와 서고, 벌린 입에서 안개가 새고 얼굴에 빛이 어림
-- skull = 해골 앞면의 밑동, look = 보는 쪽, right = 해골이 보는 사람 오른쪽에 있는 모형인가(나머지 반쪽은 바람구멍이 난 절벽)
local function howl(f: Instance, skull: Vector3, look: Vector3, k: number, right: boolean, o: any?, b: number?)
	local cf = P.face(skull, look)
	P.place(if right then "WailCliff" else "WailCliffB", cf * CFrame.new(if right then 11 * k else -11 * k, 0, 0), f, k, nil, o)
	mark(f, "F5Pour", cf * CFrame.new(0, 21 * k, -1), Vector3.one, { Kind = "BREATH" })
	glow(f, (cf * CFrame.new(0, 27 * k, -16)).Position, rgb(156, 190, 214), 38, b or 0.5)
end
-- 해골과 겹치는 얼굴 벽 판은 민무늬 판으로: 구석의 비스듬한 판에도 얼굴이 있어 입 두 개가 포개져 보였음
local function plain(land, at: Vector3, r: number)
	local face = ServerStorage.DungeonKit.Props.WailWallB.Body
	for _, w in land.walls:GetChildren() do
		if w.Name == "WailWallB.Body" and ((w.Position - at) * V3(1, 0, 1)).Magnitude < r then
			local s = V3(w.Size.X / face.Size.X, w.Size.Y / face.Size.Y, w.Size.Z / face.Size.Z)
			local cf = w.CFrame * CFrame.new(-face.Position * s)
			w:Destroy()
			P.place("WailWallC", cf, land.walls, s)
		end
	end
end
-- 원반 땅의 뒤쪽 구석(s = 보는 사람 오른쪽 1 · 왼쪽 -1)이 두 쪽 다 막혀 있는가(backOnly 면 뒤쪽만): 막힌 구석이면 그 꼭짓점과 안쪽 방향을 돌려줌
local function corner(land, ds, away: Vector3, s: number, backOnly: boolean?): (Vector3?, Vector3)
	local d = ds.def
	local q = away + V3(-away.Z, 0, away.X) * s
	local c, r = if q.X > 0 then d.c + d.w - 1 else d.c, if q.Z > 0 then d.r + d.h - 1 else d.r
	local ox, oz = land.open(c, r, q.X, 0), land.open(c, r, 0, q.Z)
	if (ox and (away.X ~= 0 or not backOnly)) or (oz and (away.Z ~= 0 or not backOnly)) then
		return nil, -q.Unit
	end
	return ds.center + V3(q.X * ds.hx, 0, q.Z * ds.hz), -q.Unit
end

---------------------------------------------------------------- 네 골짜기(시안 3): 쟁반 가장자리에서 내려다보이는 협곡의 어귀. 내려설 수 없는 곳(미끄럼틀로만 지나감)
local VALLEY = {
	{ dir = V3(1, 0, 0), field = "HELLFIRE", light = rgb(255, 134, 66), b = 0.95, haze = rgb(255, 104, 36), thin = 0.8, props = { { "HellNeedle", 1.25, 1.7 }, { "HellNeedleB", 1.2, 1.6 }, { "ClawBoulder", 1.1, 1.5 } } },
	{ dir = V3(0, 0, -1), field = "WRAITH", light = rgb(192, 200, 206), b = 0.46, haze = rgb(112, 142, 172), thin = 0.86, props = { { "LeanRock", 1.8, 2.6 }, { "RockFall", 1.3, 1.8 }, { "LeanRock", 2, 3 } } },
	{ dir = V3(-1, 0, 0), field = "FROST", light = rgb(186, 214, 232), b = 0.75, haze = rgb(136, 200, 230), thin = 0.84, props = { { "IceColumn", 1.5, 2.1 }, { "SnowDrift", 1.5, 2 }, { "IcicleBoulder", 1.2, 1.7 } } },
	{ dir = V3(0, 0, 1), field = "SHARD", light = rgb(198, 194, 218), b = 0.95, haze = rgb(136, 126, 186), thin = 0.87, props = { { "BigShard", 1.4, 2 }, { "LeanShardA", 1.9, 2.7 }, { "LeanShardB", 1.9, 2.8 } } },
}
function Scene.pit(land, G)
	Gen = G
	local rng: Random = land.rng
	local O = land.startPos - V3(0, land.startPos.Y - land.center(1, 1).Y, 0)
	local f = Instance.new("Folder")
	f.Name = "Valley"
	local floor = K.dark(land.lavaFolder, V3(276, 1, 276), CFrame.new(O - V3(0, 4, 0)), true) -- 끝이 안 보이는 어둠. 혹시 내려서면 쟁반 위로 되돌림
	local home = land.start.Position
	floor:SetAttribute("ReturnA", home)
	floor:SetAttribute("ReturnB", home)
	for _, q in VALLEY do
		local d, field = q.dir :: Vector3, q.field
		local side = V3(-d.Z, 0, d.X)
		local alongX = d.X ~= 0
		local function at(t: number, s: number, y: number): Vector3
			return O + d * t + side * s + V3(0, y, 0)
		end
		if field == "HELLFIRE" then -- 어귀로 흘러드는 용암
			local lava = Gen.lava(land.lavaFolder, CFrame.new(at(97, 0, -3)), V3(82, 2, 214), V3(0, 0, 2.2))
			lava:SetAttribute("ReturnA", home)
			lava:SetAttribute("ReturnB", home)
			mark(f, "F5Heat", CFrame.new(at(102, 0, -1)), V3(66, 1, 110), nil)
			for _, e in { { 92, 24, 1.3 }, { 112, -14, 1.05 }, { 84, -30, 1.2 }, { 124, 9, 0.8 } } do
				P.place("LavaCrust", P.yaw(at(e[1], e[2], -2.6), e[1]), f, e[3], nil, { solid = false })
			end
		elseif field == "FROST" then -- 눈 덮인 바닥
			terrain:FillBlock(CFrame.new(at(102, 0, -7)), V3(72, 6, 156), M.Glacier)
			mark(f, "F5Mist", CFrame.new(at(100, 0, -1.7)), V3(72, 1, 124), { Kind = "FROST" })
		else
			mark(f, "F5Mist", CFrame.new(at(100, 0, if field == "WRAITH" then -1.1 else -0.8)), V3(if alongX then 72 else 124, 1, if alongX then 124 else 72), { Kind = if field == "WRAITH" then "WAIL" else "SHARD" })
		end
		for i = 0, 7 do -- 절벽 발치에 솟은 것들
			local s = if i % 2 == 0 then 1 else -1
			local t = 76 + (i // 2) * 14 + rng:NextNumber(-3, 3)
			local e = if field == "WRAITH" then q.props[2] else q.props[rng:NextInteger(1, #q.props)] -- 해골 앞은 낮은 돌무더기만
			local wide = 23 + (133 - t) * 0.4946
			local look = -side * s + d * rng:NextNumber(-0.6, 0.6)
			if e[1] == "LeanRock" then -- 골짜기 가운데로 기울게(옆 골짜기로 뚫고 나가지 않게)
				look = V3(0, 1, 0):Cross(side * s) + side * rng:NextNumber(-0.25, 0.25)
			end
			put(f, e[1], at(t, s * (wide - rng:NextNumber(9, 13)), -4.4), look, rng:NextNumber(e[2], e[3]), { solid = false })
		end
		if field == "WRAITH" then -- 어귀 양옆 벼랑 = 울부짖는 해골 절벽(벽 판 한 장 자리, Floor5Generator 가 비워 둠): 미끄럼틀을 내려가는 내내 두 해골이 마주 봄
			for _, s in { -1, 1 } do
				local a, b = at(133, s * 16, 0), at(62.4, s * 60.4, 0)
				local along = (b - a).Unit
				local out = V3(-along.Z, 0, along.X)
				if out:Dot(side * s) > 0 then
					out = -out
				end
				local at0 = a:Lerp(b, 0.178) + out * 6 - V3(0, 5, 0)
				terrain:FillBlock(P.face(at0, out) * CFrame.new(0, 29, 13), V3(31, 58, 22), M.Air) -- 눈구멍 · 입 속으로 지형이 비치지 않게 뒤를 파냄
				howl(f, at0, out, 1.15, s < 0, { solid = false }, 0.32)
			end
		end
		for i, e in { { 86, 34, 13 }, { 86, -34, 13 }, { 118, 24, 11 }, { 118, -24, 11 } } do
			-- 어귀 쪽 둘은 약하게: 눈벽 코앞이라 미끄럼틀을 내려가며 보면 하얗게 날아갔음(시안 11 보다 배로 밝았음)
			glow(f, at(e[1], e[2], e[3]), q.light, 60, if i > 2 and field == "FROST" then q.b * 0.5 else q.b, field == "HELLFIRE")
		end
		mark(f, "F5Haze", CFrame.new(at(140, 0, 20)), V3(28, 24, 28), { C = q.haze, S = 62, A = q.thin })
		mark(f, "F5Haze", CFrame.new(at(104, 0, 6)), V3(44, 10, 44), { C = q.haze, S = 54, A = math.min(0.92, q.thin + 0.07) })
	end
	f.Parent = land.folder
end

---------------------------------------------------------------- 원반 땅
local DIR4 = { V3(1, 0, 0), V3(-1, 0, 0), V3(0, 0, 1), V3(0, 0, -1) }

-- 거울을 세울 쪽: 바깥쪽이면서 두 칸 다 막힌 벽 앞
local function farSide(land, ds): Vector3
	local d = ds.def
	local O = land.startPos
	local best, bestS = DIR4[1], -math.huge
	for _, v in DIR4 do
		local s = ((ds.center - O) * V3(1, 0, 1)).Unit:Dot(v) * 1.2
		if v.X ~= 0 then
			for r = d.r, d.r + d.h - 1 do
				s += if land.open(if v.X > 0 then d.c + d.w - 1 else d.c, r, v.X, 0) then -1 else 0
			end
		else
			for c = d.c, d.c + d.w - 1 do
				s += if land.open(c, if v.Z > 0 then d.r + d.h - 1 else d.r, 0, v.Z) then -1 else 0
			end
		end
		if s > bestS then
			best, bestS = v, s
		end
	end
	return best
end

-- 둥글게 두른 다듬은 돌 + 고리로 깔린 돌 포장(그림 f5_disc 를 바른 둥근 판). 몬스터는 지형을 디디므로 지형도 한 뼘 돋움
local PAVE = { HELLFIRE = rgb(208, 166, 146), WRAITH = rgb(142, 152, 162), SHARD = rgb(126, 126, 132) } -- 시안과 재어 맞춤(12-26 낮: 망령 · 조각은 바닥만 허옇게 떠서 낮춤)
local function stage(f: Instance, name: string, c: Vector3, field: string)
	Gen.pad(c, 29, 1, Gen.MAT[field])
	P.place(name, CFrame.new(c), f, 1)
	for _, p in P.place("DiscTop", P.yaw(c, (c.X + c.Z) % 7), f, 1, nil, { solid = false }) do
		p.Color = PAVE[field]
		CollectionService:AddTag(p, "F5Paved") -- 땅보다 살짝 높은 돌바닥(떨어지는 물건의 높이)
		local s = p:FindFirstChildOfClass("SurfaceAppearance")
		if s then
			s.Color = PAVE[field]
		end
	end
	K.disc(f, c + V3(0, 1.2, 0), 30.6, 1).CanQuery = false
	if field == "HELLFIRE" then -- 테두리를 따라 식어 가는 용암 도랑(데지 않음)
		local d = Gen.part(f, { Name = "Moat", Shape = Enum.PartType.Cylinder, Size = V3(1, 73.4, 73.4), CFrame = CFrame.new(c - V3(0, 0.2, 0)) * CFrame.Angles(0, 0, math.pi / 2), Material = M.Slate, MaterialVariant = "F5_Lava", CanCollide = false, CanQuery = false, CanTouch = false })
		d:SetAttribute("Keep", true)
	end
end

-- 벽 밑에 밀려 쌓인 눈(완만한 둔덕)
local function drift(p: Vector3, rng: Random)
	local r = rng:NextNumber(9, 15)
	terrain:FillBall(p + V3(0, rng:NextNumber(-1.2, 0.4) - r, 0), r, M.Glacier)
end

-- 원반 가운데를 비우고 둘레에 놓기: deg 는 거울 쪽 = 0
local function around(ds, away: Vector3, deg: number, r: number): Vector3
	return ds.center + CFrame.Angles(0, math.rad(deg), 0):VectorToWorldSpace(away) * r
end

-- 갈라진 바닥 조각: 땅에 난 금으로 보이게 납작하게 눌러 깔음(높이 한 뼘). CrackGround 는 판돌 사이의 검은 밑판이 땅 위로 나오게 조금 올림
local THIN = { CrackSlab = { 0.24, -0.1 }, CrackGround = { 0.26, 0.05 } }
local function flat(f: Instance, name: string, at: Vector3, look: Vector3, s: number)
	local t = THIN[name]
	put(f, name, at + V3(0, if t then t[2] else 0, 0), look, if t then V3(s, t[1], s) else s, { solid = false })
end

local DISC = {}

local function spawnMirror(land, f: Instance, ds, away: Vector3, kind: string): Vector3 -- 몬스터가 풀려나는 거울(원작: 필드마다 자리함)
	local at = ds.center + away * 30.5 + V3(0, 1, 0)
	local cf = P.face(at, -away)
	local hot = kind == "GlassHot"
	put(f, "GreatMirror", at, -away, 1.12, if hot then nil else { skip = "Seam" }) -- 돌 틈의 불빛은 지옥불 쪽만(시안 25 · 43)
	P.place(kind, cf, f, 1.12, nil, { solid = false })
	mark(f, "F5Sheen", cf * CFrame.new(0, 14.8, -0.7), V3(12, 19.6, 0.2), { Kind = if hot then "HOT" else "COLD" })
	glow(f, (cf * CFrame.new(0, 11, -7)).Position, if hot then rgb(255, 112, 80) else rgb(160, 214, 240), 38, if hot then 0.9 else 1.1)
	return at - away * 8
end

DISC["HELLFIRE.mirror"] = function(land, f, ds, rng: Random) -- 자리 5
	local away = farSide(land, ds)
	stage(f, "DiscRingH", ds.center, "HELLFIRE")
	local pos = spawnMirror(land, f, ds, away, "GlassHot")
	table.insert(land.mirrors, { field = "HELLFIRE", pos = pos, look = -away, out = land.reachable(ds.center, "HELLFIRE", 56 * 3.2) })
	for _, s in { -1, 1 } do
		local p = around(ds, away, s * 33, 32)
		put(f, "RockBrazier", p + V3(0, 0.6, 0), ds.center - p, 0.9)
		P.fire(p + V3(0, 3.6, 0), f, "camp", 1.15)
	end
	local pool = { "HellNeedleB", "ClawBoulder", "MirrorPiece", "HellNeedle", "BeastBones" }
	for i, a in { 90, 142, 218, 270 } do
		if rng:NextNumber() < 0.8 then
			local p = around(ds, away, a + rng:NextNumber(-8, 8), 40)
			put(f, pool[rng:NextInteger(1, #pool)], p, ds.center - p, rng:NextNumber(0.6, 0.78))
		end
		local _ = i
	end
	glow(f, ds.center + V3(0, 15, 0) - away * 6, rgb(255, 176, 118), 60, 1.15)
end

DISC["HELLFIRE.boss"] = function(land, f, ds, rng: Random) -- 자리 7: 이프리트의 잠자리. 넓은 쪽 끝에 잠자리, 나머지는 싸울 터
	local alongZ = ds.hz > ds.hx
	local axis = if alongZ then V3(0, 0, 1) else V3(1, 0, 0)
	local half = if alongZ then ds.hz else ds.hx
	local O = land.startPos
	local s = if (ds.center - O):Dot(axis) >= 0 then 1 else -1
	local bed = ds.center + axis * s * (half - 38)
	local toArena = -axis * s
	P.place("BeastBed", P.face(bed - V3(0, 1.3, 0), toArena), f, 0.96, nil, { solid = false }) -- 낮은 앞쪽이 싸움터를 봄
	K.disc(f, bed + V3(0, 26, 0), 27, 27).Name = "BedBlock" -- 속으로는 못 들어감
	local side = V3(-toArena.Z, 0, toArena.X)
	for _, x in { 1, -1 } do -- 앞 양옆에 꽂힌 뿔 한 쌍: 끝이 서로를 보고 휨
		local p = bed + side * x * 23 + toArena * 20
		P.place("GiantHorn", P.face(p - V3(0, 0.6, 0), toArena * x), f, 1.05, nil, { solid = false })
		K.disc(f, p + V3(0, 13, 0), 9, 13)
	end
	local arena = ds.center - axis * s * 20
	for _, e in { { 34, 31, "ClawBoulder", 0.95 }, { -33, 34, "MeltChain", 0.85 }, { 36, 4, "FallenArms", 0.85 }, { -36, 8, "ClawBoulder", 0.8 }, { 37, -30, "MeltChain", 0.7 }, { -37, -28, "FallenArms", 0.9 } } do
		local p = arena + side * e[1] + toArena * (e[2] :: number)
		put(f, e[3] :: string, p, arena - p, e[4], if e[3] == "MeltChain" then { solid = false } else nil)
	end
	for _, x in { 25, -25 } do
		local p = arena + side * x - toArena * 17
		put(f, "RockBrazier", p, toArena, 1)
		P.fire(p + V3(0, 3.8, 0), f, "camp", 1.7)
	end
	local slabs: { Vector3 } = {}
	for _ = 1, 40 do -- 갈라져 벌건 바닥(서로 겹치지 않게)
		local p = arena + side * rng:NextNumber(-26, 26) + toArena * rng:NextNumber(-22, 36)
		local far = true
		for _, q in slabs do
			far = far and (q - p).Magnitude > 24
		end
		if far and #slabs < 5 then
			table.insert(slabs, p)
			flat(f, "CrackSlab", p, side, rng:NextNumber(0.8, 1.25))
		end
	end
	for _, e in { { 0, -32, 100, 0.4, 20 }, { 34, -26, 84, 0.5, 16 }, { -34, -26, 84, 0.5, 16 }, { 18, -34, 110, 0.6, 46 }, { -18, -34, 110, 0.6, 46 }, { 47, 8, 70, 0.6, 14 }, { -47, 8, 70, 0.6, 14 }, { 47, 48, 62, 0.72, 12 }, { -47, 48, 62, 0.72, 12 } } do -- 잠자리 뒤와 벽 밑에 고인 주홍빛 열기: 바위와 뿔이 그 앞에 검게 섬(시안 7)
		mark(f, "F5Haze", CFrame.new(bed + side * e[1] + toArena * e[2] + V3(0, e[5], 0)), V3(30, 14, 30), { C = rgb(255, 108, 32), S = e[3], A = e[4] })
	end
	glow(f, bed + V3(0, 18, 0) + toArena * 24, FLAME, 56, 0.42, true)
	glow(f, arena + V3(0, 16, 0), FLAME, 56, 0.3, true)
	land.boss.HELLFIRE = { pos = arena, center = arena, r = 40 }
	land.folder:SetAttribute("DenAt", ds.center) -- 이 안에서는 조명이 달라짐(client/Floor5Fx)
	land.folder:SetAttribute("DenHalf", V3(ds.hx, 0, ds.hz))
end

DISC["WRAITH.mirror"] = function(land, f, ds, rng: Random) -- 자리 9: 수의가 걸린 터
	local away = farSide(land, ds)
	stage(f, "DiscRingW", ds.center, "WRAITH")
	local has = {} -- 거울 양옆 구석의 우는 절벽
	for _, s in { -1, 1 } do
		local at, n = corner(land, ds, away, s)
		if at then
			howl(f, at + n * 21.4 - V3(0, 1.4, 0), n, rng:NextNumber(0.76, 0.86), s < 0)
			plain(land, at + n * 21.4, 25)
			has[s] = true
		end
	end
	local pos = spawnMirror(land, f, ds, away, "GlassCold")
	table.insert(land.mirrors, { field = "WRAITH", pos = pos, look = -away, out = land.reachable(ds.center, "WRAITH", 56 * 3.2) })
	mark(f, "F5Pour", P.face(pos + V3(0, 6, 0), -away), Vector3.one, { Kind = "COLD" }) -- 거울에서 흘러나오는 안개
	for _, a in { 38, 66, 98, 140, 220, 262, 294, 322 } do
		local hidden = has[if a < 180 then -1 else 1] and (a < 70 or a > 290) -- 해골 앞은 비움
		if rng:NextNumber() < 0.85 and not hidden then
			local p = around(ds, away, a + rng:NextNumber(-7, 7), rng:NextNumber(34.5, 39.5))
			local name = if rng:NextNumber() < 0.62 then "ShroudPole" else "SwordCairn"
			put(f, name, p, ds.center - p, rng:NextNumber(0.85, 1.05), if name == "ShroudPole" then { solid = false } else nil)
		end
	end
	for _, s in { -1, 1 } do
		local p = around(ds, away, s * 25, 35)
		local cf = P.face(p, ds.center - p)
		P.place("GhostLantern", cf, f, 1, nil, { solid = false })
		glow(f, (cf * CFrame.new(-2.9, 7.5, 0)).Position, PALE, 34, 1.3)
	end
	glow(f, ds.center + V3(0, 16, 0) - away * 8, rgb(190, 206, 220), 60, 0.35)
end

DISC["WRAITH.boss"] = function(land, f, ds, rng: Random) -- 자리 10: 기병의 무덤. 사슬 감긴 6층 비석
	local away = farSide(land, ds)
	local side = V3(-away.Z, 0, away.X)
	local depth = if away.X ~= 0 then ds.hx else ds.hz
	local dais = ds.center + away * (depth - 26)
	for _, s in { -1, 1 } do -- 두 해골 절벽이 무덤을 굽어봄
		if corner(land, ds, away, s, true) then
			howl(f, ds.center + away * (depth - 17) + side * s * 34 - V3(0, 1.2, 0), -away - side * s * 0.16, 0.96, s < 0)
		end
	end
	P.place("SoulDais", P.face(dais, -away), f, 1)
	land.sixthAt = P.face(dais + V3(0, 3, 0) + away * 1, -away)
	local arena = ds.center - away * 8
	local wide = if away.X ~= 0 then ds.hz else ds.hx
	local n = 24
	for i = 0, n - 1 do -- 부러진 기병창과 녹슨 말 갑옷이 두 겹으로 원을 이룸(시안 10)
		local a = (i + rng:NextNumber(-0.3, 0.3)) / n * TAU
		local k = if i % 2 == 0 then 1 else 0.68
		local p = arena + side * math.cos(a) * (wide - 20) * k + away * math.sin(a) * 26 * k
		if (p - dais).Magnitude > 19 then
			local r = rng:NextNumber()
			local name = if r < 0.42 then "BrokenLance" elseif r < 0.62 then "BrokenLanceB" elseif r < 0.86 then "HorseArmour" else "SwordCairn"
			put(f, name, p, CFrame.Angles(0, rng:NextNumber(-0.8, 0.8), 0):VectorToWorldSpace(arena - p), rng:NextNumber(0.85, 1.1), if name == "SwordCairn" then nil else { solid = false })
		end
	end
	for _, s in { -1, 1 } do
		local p = dais + side * s * 17 - away * 4
		local cf = P.face(p, -away)
		P.place("GhostLantern", cf, f, 1.05, nil, { solid = false })
		glow(f, (cf * CFrame.new(-3, 7.9, 0)).Position, PALE, 32, 0.55)
	end
	glow(f, dais + V3(0, 15, 0) - away * 12, rgb(186, 206, 222), 46, 0.3)
	glow(f, arena + V3(0, 22, 0), rgb(166, 182, 200), 60, 0.5)
	land.boss.WRAITH = { pos = arena, center = arena, r = 36 }
end

DISC["FROST.lake"] = function(land, f, ds, rng: Random) -- 자리 13: 얼어붙은 호수. 거울까지 얼어 아무것도 못 나옴
	local away = farSide(land, ds)
	local side = V3(-away.Z, 0, away.X)
	local c = ds.center + away * 4
	Gen.pad(c, 35, -0.8, M.Glacier)
	local ice = Instance.new("Part")
	ice.Name = "LakeIce"
	ice.Shape = Enum.PartType.Cylinder
	ice.Size = V3(3, 76, 76)
	ice.CFrame = CFrame.new(c + V3(0, -1.36, 0)) * CFrame.Angles(0, 0, math.pi / 2)
	ice.Anchored, ice.CanTouch, ice.CastShadow = true, false, false
	ice.Material, ice.MaterialVariant, ice.Color = M.Slate, "F5_Ice", rgb(255, 208, 180) -- 붉은 쪽을 올려 푸른 기를 덜어냄: 게임의 찬 빛 아래에선 시안 13 보다 훨씬 파랬음(144 → 99)
	ice.CustomPhysicalProperties = PhysicalProperties.new(1, 0.05, 0)
	ice.Parent = f
	mark(f, "F5Shadow", CFrame.new(c + V3(0, 0.14, 0)), V3(66, 0.1, 66), nil) -- 얼음 밑을 도는 큰 그림자
	local m = c + away * 33
	put(f, "FrozenMirror", m, -away, 1.12)
	glow(f, m - away * 9 + V3(0, 13, 0), rgb(170, 214, 238), 40, 1.1)
	-- 물가의 버려진 야영지
	local shore = c - away * 37
	put(f, "SnowTent", shore + side * 22 + away * 3, away, 0.95)
	put(f, "FrozenHearth", shore + side * 8 - away * 1, away, 0.8)
	put(f, "SnowSled", shore - side * 9, side, 0.9)
	put(f, "SnowDrift", shore - side * 25 + away * 4, away, 0.9, { solid = false })
	for i = 0, 17 do -- 둘레에 밀려 쌓인 눈
		local a = (i + rng:NextNumber(-0.3, 0.3)) / 18 * TAU
		local p = c + V3(math.cos(a), 0, math.sin(a)) * rng:NextNumber(40, 44)
		drift(p, rng)
	end
	for _, a in { 60, 118, 242, 300 } do
		local p = around({ center = c }, away, a, 41)
		put(f, if rng:NextNumber() < 0.5 then "IceBush" else "IcicleBoulder", p, c - p, rng:NextNumber(0.7, 0.95))
	end
	glow(f, c + V3(0, 16, 0), rgb(150, 196, 226), 58, 0.8)
end

DISC["FROST.camp"] = function(land, f, ds, rng: Random) -- 눈에 묻힌 야영지
	local c = ds.center
	put(f, "FrozenHearth", c, V3(1, 0, 0), 1)
	for i, a in { 40, 150, 265 } do
		local p = c + CFrame.Angles(0, math.rad(a), 0):VectorToWorldSpace(V3(1, 0, 0)) * 24
		put(f, "SnowTent", p, c - p, rng:NextNumber(0.95, 1.12))
		local _ = i
	end
	for _, e in { { 95, 21, "SnowSled" }, { 205, 24, "SnowSled" }, { 325, 26, "SnowDrift" }, { 5, 34, "IceBush" }, { 120, 36, "IceBush" }, { 235, 37, "SnowDrift" }, { 300, 38, "IcicleBoulder" }, { 70, 38, "IceColumn" }, { 180, 38, "IceColumn" } } do
		local p = c + CFrame.Angles(0, math.rad(e[1] :: number), 0):VectorToWorldSpace(V3(1, 0, 0)) * (e[2] :: number)
		put(f, e[3] :: string, p, c - p, rng:NextNumber(0.8, 1), if e[3] == "SnowDrift" then { solid = false } else nil)
	end
	for i = 0, 9 do
		local a = (i + rng:NextNumber(-0.3, 0.3)) / 10 * TAU
		drift(c + V3(math.cos(a), 0, math.sin(a)) * rng:NextNumber(34, 42), rng)
	end
	glow(f, c + V3(0, 15, 0), rgb(150, 196, 226), 58, 0.9)
end

DISC["FROST.beast"] = function(land, f, ds, rng: Random) -- 얼음 속 짐승(시안 56)
	local away = farSide(land, ds)
	local c = ds.center
	put(f, "BeastInIce", c + away * 6, -away, 1.45)
	glow(f, c + away * 6 + V3(0, 26, 0), rgb(160, 210, 236), 46, 1)
	glow(f, c - away * 14 + V3(0, 12, 0), rgb(160, 210, 236), 46, 0.9)
	for _, e in { { 52, 33, "IceColumn", 1.05 }, { -52, 33, "IceColumn", 0.95 }, { 128, 34, "IceColumn", 0.9 }, { -128, 34, "IceColumn", 1 }, { 88, 37, "IcicleBoulder", 0.9 }, { -88, 37, "IcicleBoulder", 0.85 }, { 24, 36, "SnowDrift", 0.95 }, { -24, 36, "SnowDrift", 0.9 }, { 160, 24, "IceBush", 1 }, { -150, 25, "IceBush", 0.9 } } do
		local p = around(ds, away, e[1] :: number, e[2] :: number)
		put(f, e[3] :: string, p, c - p, e[4], if e[3] == "SnowDrift" then { solid = false } else nil)
	end
	for i = 0, 9 do
		local a = (i + rng:NextNumber(-0.3, 0.3)) / 10 * TAU
		drift(c + V3(math.cos(a), 0, math.sin(a)) * rng:NextNumber(35, 42), rng)
	end
end

local function shards(f: Instance, ds, away: Vector3, list: { number }, rng: Random)
	for _, a in list do
		local p = around(ds, away, a + rng:NextNumber(-6, 6), rng:NextNumber(34.5, 40))
		local r = rng:NextNumber()
		local name = if r < 0.34 then "LeanShardA" elseif r < 0.6 then "LeanShardB" elseif r < 0.84 then "ShardHeap" else "BigShard"
		put(f, name, p, ds.center - p, rng:NextNumber(0.85, 1.12), if name == "ShardHeap" then { solid = false } else nil)
	end
end
local function shardGleam(f: Instance, at: Vector3, r: number) -- 조각이 받아 되비치는 희미한 빛
	glow(f, at, rgb(204, 202, 220), r, 0.8)
end

DISC["SHARD.burst"] = function(land, f, ds, rng: Random) -- 자리 23: 터져 버린 거울. 조각이 공중에 멈춰 있음
	local away = farSide(land, ds)
	stage(f, "DiscRingS", ds.center, "SHARD")
	local at = ds.center + away * 29 + V3(0, 1, 0)
	put(f, "BurstMirror", at, -away, 1.15)
	for _, p in put(f, "FloatShards", at - away * 2, -away, V3(1.5, 1.25, 1.5), { solid = false }) do
		CollectionService:AddTag(p, "F5Bob")
	end
	for _, p in put(f, "FloatShards", at - away * 13 - V3(0, 3, 0), away, V3(1.3, 0.9, 1.3), { solid = false }) do
		CollectionService:AddTag(p, "F5Bob")
	end
	shards(f, ds, away, { 52, 84, 128, 170, 212, 256, 308 }, rng)
	for _ = 1, 4 do
		put(f, "ShardHeap", ds.center + away * rng:NextNumber(4, 20) + V3(rng:NextNumber(-16, 16), 1, rng:NextNumber(-12, 12)), away, rng:NextNumber(0.6, 0.95), { solid = false })
	end
	shardGleam(f, at - away * 9 + V3(0, 13, 0), 48)
	shardGleam(f, ds.center - away * 20 + V3(0, 14, 0), 48)
end

DISC["SHARD.leak"] = function(land, f, ds, rng: Random) -- 조각 틈으로 옆 협곡의 몬스터가 새어 나옴
	local away = farSide(land, ds)
	local west = ds.center.X < land.startPos.X
	local kind = if west then "SHARD_W" else "SHARD_E"
	local at = ds.center + away * 31
	put(f, "BigShard", at, -away, 1.45)
	local side = V3(-away.Z, 0, away.X)
	for _, s in { -1, 1 } do
		put(f, "BigShard", at + side * s * 17 - away * 2, CFrame.Angles(0, s * 0.5, 0):VectorToWorldSpace(-away), 1.02)
	end
	mark(f, "F5Sheen", P.face(at - away * 7.4 + V3(0, 14, 0), -away), V3(8, 17, 0.2), { Kind = if west then "COLD" else "HOT" })
	glow(f, at - away * 14 + V3(0, 11, 0), if west then rgb(150, 206, 240) else rgb(255, 128, 76), 42, 1.5)
	table.insert(land.mirrors, { field = kind, pos = at - away * 11, look = -away, out = land.reachable(ds.center, "SHARD", 56 * 3) })
	shards(f, ds, away, { 74, 116, 158, 202, 244, 286 }, rng)
	for _ = 1, 3 do
		put(f, "ShardHeap", ds.center + V3(rng:NextNumber(-24, 24), 0, rng:NextNumber(-24, 24)), away, rng:NextNumber(0.8, 1.15), { solid = false })
	end
	shardGleam(f, ds.center - away * 16 + V3(0, 14, 0), 50)
end

---------------------------------------------------------------- 협곡 길가
-- { 이름, 반지름, 크기 범위, 나올 몫, 옵션 }. 벽에 붙여 놓음(길 가운데 폭 8 은 늘 비움)
local WALLSIDE = {
	HELLFIRE = { { "HellNeedle", 5.2, 0.7, 0.95, 3 }, { "HellNeedleB", 6, 0.6, 0.85, 3 }, { "FireVent5", 6.4, 0.55, 0.75, 2 }, { "ClawBoulder", 6, 0.5, 0.7, 1 }, { "RockBrazier", 5.4, 0.7, 0.85, 1.4 }, { "MirrorPiece", 6, 0.6, 0.75, 0.8 }, { "BeastBones", 7, 0.55, 0.7, 1 }, { "LavaPool", 6.8, 0.6, 0.75, 1.4 } },
	WRAITH = { { "LeanRock", 5, 0.75, 1, 3 }, { "RockFall", 6, 0.65, 0.9, 3 }, { "MistHole", 6.2, 0.65, 0.8, 2 }, { "ShroudPole", 3, 0.9, 1.05, 2 }, { "SwordCairn", 5, 0.8, 1, 1.4 }, { "BrokenLance", 3.4, 0.85, 1, 1.6 }, { "GhostLantern", 3, 0.95, 1.05, 2.2 }, { "HorseArmour", 5, 0.9, 1.1, 0.7 } },
	FROST = { { "IcicleBoulder", 6.8, 0.6, 0.85, 3 }, { "IceColumn", 6, 0.7, 0.95, 2.4 }, { "SnowDrift", 6, 0.75, 1, 3 }, { "IceBush", 3.4, 0.9, 1.3, 2.4 }, { "SnowSled", 5, 0.8, 0.95, 0.5 } },
	SHARD = { { "LeanShardA", 4.5, 0.85, 1.15, 3 }, { "LeanShardB", 4, 0.9, 1.3, 3 }, { "BigShard", 6.4, 0.7, 0.9, 2 }, { "ShardHeap", 6, 0.8, 1.05, 2.6 }, { "ShardPole", 2.6, 0.95, 1.1, 1.6 } },
}
local SOFT = { SnowDrift = true, ShardHeap = true, LavaPool = true, ShroudPole = true, BrokenLance = true, GhostLantern = true, HorseArmour = true, BeastBones = true, IceBush = true, ShardPole = true } -- 밟고 지나가는 것
local FLAT = { HELLFIRE = "CrackSlab", WRAITH = "CrackGround", SHARD = "ShardHeap" }
local OVER = { HELLFIRE = "HellArch", WRAITH = "WailSpan", FROST = "IceBridge", SHARD = "MirrorGate" } -- 머리 위로 걸리는 것

local function draw(list, rng: Random)
	local sum = 0
	for _, e in list do
		sum += e[5]
	end
	local r = rng:NextNumber() * sum
	for _, e in list do
		r -= e[5]
		if r <= 0 then
			return e
		end
	end
	return list[1]
end

-- 아치 다리 · 거울 문의 다리만 막음(가운데는 지나감)
local function legs(f: Instance, cf: CFrame, x0: number, x1: number, h: number, d: number)
	for _, s in { -1, 1 } do
		K.solid(f, V3(x1 - x0, h, d), cf * CFrame.new(s * (x0 + x1) / 2, h / 2, 0))
	end
end
local function overhead(f: Instance, name: string, at: Vector3, dir: Vector3, rng: Random)
	local cf = P.face(at, if rng:NextNumber() < 0.5 then dir else -dir)
	P.place(name, cf, f, if name == "HellArch" then V3(0.98, rng:NextNumber(0.95, 1.1), 1) else V3(1.03, 1, 1), nil, { solid = false })
	if name == "HellArch" then
		legs(f, cf, 14.5, 25, 18, 8)
	elseif name == "IceBridge" then -- 땅까지 흘러내린 굵은 얼음 기둥
		legs(f, cf, 13.4, 23, 20, 12)
	elseif name == "MirrorGate" then
		legs(f, cf, 7.6, 18, 16, 6)
		mark(f, "F5Sheen", cf * CFrame.new(0, 15, 0), V3(20, 26, 0.2), { Kind = "PALE" })
		glow(f, at + V3(0, 14, 0) + cf.LookVector * 9, rgb(204, 202, 220), 40, 0.8)
	end
end

local function corridor(land, f: Instance, c: number, r: number, rng: Random)
	local field = land.cellField(c, r)
	local at = land.center(c, r)
	local W = 21
	local shut, opened = {}, {}
	for _, v in DIR4 do
		table.insert(if land.open(c, r, v.X, v.Z) then opened else shut, v)
	end
	local list = WALLSIDE[field]
	local count = if #shut >= 3 then 3 elseif #shut == 2 then 2 else 1
	for _, v in shut do
		if count <= 0 then
			break
		end
		if rng:NextNumber() < 0.82 then
			count -= 1
			local e = draw(list, rng)
			local s = rng:NextNumber(e[3], e[4])
			local rad = e[2] * s
			local along = V3(-v.Z, 0, v.X)
			local room = math.max(0, 11 - rad)
			local p = at + v * (W - 7.5 - rad * 0.62) + along * rng:NextNumber(-room, room)
			local name = e[1]
			local look = CFrame.Angles(0, rng:NextNumber(-0.7, 0.7), 0):VectorToWorldSpace(-v)
			put(f, name, p, look, s, if SOFT[name] then { solid = false } else nil)
			if name == "RockBrazier" then
				P.fire(p + V3(0, 3.8 * s, 0), f, "camp", 1.35 * s)
			elseif name == "FireVent5" then
				P.fire(p + V3(0, 9 * s, 0), f, "ember", 2.4 * s)
				glow(f, p + V3(0, 11 * s, 0), FLAME, 26, 1.1, true)
			elseif name == "GhostLantern" then
				glow(f, (P.face(p, look) * CFrame.new(-2.9 * s, 7.5 * s, 0)).Position, PALE, 32, 1.5)
			elseif name == "MistHole" then
				mark(f, "F5Pour", P.face(p + look * 3.4 * s + V3(0, 2.6 * s, 0), look), Vector3.one, { Kind = "HOLE" })
			elseif name == "LavaPool" then
				lavaSpot(land.lavaFolder, p + V3(0, 0.6, 0), 4.6 * s)
				glow(f, p + V3(0, 5, 0), FLAME, 24, 1.1, true)
			end
		end
	end
	if FLAT[field] and rng:NextNumber() < 0.34 then -- 길 위에 깔린 것
		flat(f, FLAT[field], at + V3(rng:NextNumber(-5, 5), 0, rng:NextNumber(-5, 5)), V3(rng:NextNumber(-1, 1), 0, 1), rng:NextNumber(0.75, 1.05))
	end
	if field == "FROST" then -- 벽 밑에 밀려 쌓인 눈
		for _, v in shut do
			for _ = 1, 2 do
				local along = V3(-v.Z, 0, v.X)
				drift(at + v * rng:NextNumber(15, 18) + along * rng:NextNumber(-17, 17), rng)
			end
		end
	end
	if field == "WRAITH" then -- 길을 따라 떠도는 안개 띠(시안 8)
		local v = opened[1] or DIR4[1]
		for i = 1, if (c + r) % 2 == 0 then 2 else 1 do
			local y = if i == 1 then rng:NextNumber(3, 6) else rng:NextNumber(10, 19)
			local p = at + V3(-v.Z, 0, v.X) * rng:NextNumber(-9, 9) + V3(0, y, 0)
			mark(f, "F5Wisp", CFrame.fromMatrix(p, CFrame.Angles(0, rng:NextNumber(-0.35, 0.35), 0):VectorToWorldSpace(v), V3(0, 1, 0)), V3(rng:NextNumber(46, 66), 1, 1), { W = rng:NextNumber(5.5, 9), Thin = if i == 1 then 0.5 else 0.62 })
		end
	end
	-- 칸마다 희미한 빛 하나(벽이 새까맣게 묻히지 않게)
	if (c + r) % 2 == 0 then
		local col = if field == "HELLFIRE" then rgb(255, 134, 80) elseif field == "WRAITH" then rgb(180, 188, 196) elseif field == "FROST" then rgb(176, 206, 226) else rgb(188, 185, 204)
		glow(f, at + V3(0, 17, 0), col, 46, if field == "FROST" then 0.7 else 0.5)
	end
end

function Scene.dress(land, G)
	Gen = G
	local rng: Random = land.rng
	local f = land.decor
	for _, ds in land.discs do
		local fn = DISC[ds.def.field .. "." .. ds.def.role]
		if fn then
			fn(land, f, ds, rng)
		end
		task.wait()
	end
	-- 네 어귀(미끄럼틀이 닿는 곳)
	local O = land.startPos * V3(1, 0, 1)
	overhead(f, "HellArch", O + V3(151, 0, 0), V3(1, 0, 0), rng)
	overhead(f, "WailSpan", O + V3(0, 0, -148), V3(0, 0, -1), rng)
	overhead(f, "MirrorGate", O + V3(0, 0, 150), V3(0, 0, 1), rng)
	local w = O + V3(-151, 0, 0) -- 서리협곡은 절벽 동굴을 지나 들어감(자리 11)
	for _, e in { { w, 1 }, { w - V3(9.4, 0, 0), -1 } } do -- 앞뒤로 맞댄 두 어귀. 검은 바위가 여기서부터 얼음으로 바뀜: 굴 속은 옥빛 얼음 목(CaveIce)
		for _, n in { "CaveGate", "CaveIce" } do
			P.place(n, P.face(e[1], V3(e[2], 0, 0)), f, V3(1.16, 1, 1), nil, { solid = false })
		end
	end
	legs(f, P.face(w - V3(4.7, 0, 0), V3(1, 0, 0)), 8.6, 22, 40, 22)
	glow(f, w - V3(24, -12, 0), ICE, 40, 0.5)
	glow(f, w + V3(-4.7, 8, 0), rgb(120, 226, 238), 24, 0.7) -- 굴 속에서 새어 나오는 옥빛(시안 11)
	-- 필드가 바뀌는 길목과 곧은 길 몇 곳에 머리 위로 걸리는 것
	local n = { HELLFIRE = 0, WRAITH = 0, FROST = 0, SHARD = 0 }
	local taken: { Vector3 } = {}
	for pass = 1, 2 do
		for _, l in land.links do
			local fa, fb = land.cellField(l.c, l.r), land.cellField(l.c2, l.r2)
			local key1, key2 = l.c * 100 + l.r, l.c2 * 100 + l.r2
			local busy = land.used[key1] or land.used[key2] or (land.discOf[key1] ~= nil and land.discOf[key1] == land.discOf[key2])
			if not busy and (pass == 1) == (fa ~= fb) then
				local pick = if n[fa] <= n[fb] then fa else fb
				local at = (land.center(l.c, l.r) + land.center(l.c2, l.r2)) / 2
				local far = true
				for _, t in taken do
					far = far and (t - at).Magnitude > (if pass == 1 then 40 else 95)
				end
				if far and n[pick] < (if pass == 1 then 4 else 6) then
					n[pick] += 1
					table.insert(taken, at)
					overhead(f, OVER[pick], at, V3(l.dc, 0, l.dr), rng)
				end
			end
		end
	end
	-- 길가
	for c = 1, land.grid.cols do
		for r = 1, land.grid.rows do
			local key = c * 100 + r
			if not land.skip(c, r) and not land.discOf[key] and not land.used[key] then
				corridor(land, f, c, r, rng)
			end
		end
		task.wait()
	end
end

return Scene
