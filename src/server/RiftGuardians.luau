-- 1~7층 균열 수호자 패턴 · 방 장식 · 특수 규칙 (12-03 밤, 형태만). 원작 근거·설계 구분은 Config/Rifts.luau 머리말
--   RiftService 의 GUARD·DECO 틀에 붙는다. 패턴 이름(원작)·수치와 타이밍(설계)
--   특수 규칙 하나씩(12-03 사용자 확정): 백색신전 「신전의 저주」 · 도플갱어 숲 봉인 해제율 · 영혼의 요새 시간 비례 강화+[방어체계] ·
--   낙원의 섬 동굴 루트만 · 몽상가 모르티스 [꿈의 왕국] 필드 넷
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Rifts = require(ReplicatedStorage.Shared.Config.Rifts)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local MonsterService = require(script.Parent.MonsterService)
local CombatService = require(script.Parent.CombatService)
local RiftService = require(script.Parent.RiftService)

local G = {}
local GUARD = RiftService.GUARD
local DECO = RiftService.DECO
local U = RiftService.util
local playersIn, noteTo, setHp, hitCircle, fxAll = U.playersIn, U.noteTo, U.setHp, U.hitCircle, U.fxAll
local rootOf, flat, glow, part = U.rootOf, U.flat, U.glow, U.part

local function RGB(r, g, b)
	return Color3.fromRGB(r, g, b)
end

local function status(p: Player, st)
	if MonsterService.statusPlayer then
		MonsterService.statusPlayer(p, st)
	end
end

local function shakeAll(list: { Player }, power: number, dur: number)
	for _, p in list do
		Remotes.CombatEvent:FireClient(p, { t = "shake", power = power, dur = dur })
	end
end

-- 바닥 예고 → hold 초 뒤 터짐
local function strike(rec, room, at: Vector3, r: number, mult: number, color: Color3, hold: number, opts, after: ((Vector3) -> ())?)
	local g = Vector3.new(at.X, room.c.Y + 0.3, at.Z)
	fxAll({ t = "zone", pos = g, r = r, color = color, hold = hold, dur = 0.2 })
	task.delay(hold, function()
		if rec.dead then
			return
		end
		fxAll({ t = "burst", pos = g + Vector3.new(0, 1.5, 0), r = r, color = color, dur = 0.5 })
		local o = table.clone(opts or {})
		o.source = rec
		hitCircle(rec, g, r, mult, o)
		if after then
			after(g)
		end
	end)
end

local function randomTarget(who: { Player }): BasePart?
	if #who == 0 then
		return nil
	end
	return rootOf(who[math.random(#who)])
end

local function summon(inst, rec, id: string, n: number, radius: number)
	local out = {}
	for k = 1, n do
		local a = k / n * math.pi * 2 + math.random()
		local m = U.tagRift(inst, MonsterService.spawn(id, rec.root.Position + Vector3.new(math.cos(a) * radius, 0, math.sin(a) * radius), false))
		if m then
			table.insert(out, m)
			inst.adds = inst.adds or {}
			table.insert(inst.adds, m)
		end
	end
	return out
end

-- 수호자 루프: 0.25초마다 step(now, who, frac). who 가 없으면 건너뛴다
local function run(inst, room, rec, step)
	while not rec.dead and inst.alive do
		task.wait(0.25)
		if rec.dead or not inst.alive then -- 기다리는 사이 쓰러졌으면 패턴을 한 번 더 쓰지 않는다
			break
		end
		local who = playersIn(inst, room)
		if #who > 0 then
			step(os.clock(), who, rec.hp / rec.def.hp)
		end
	end
end

local function grow(rec, mult: number, atk: number?)
	rec.def.scale *= mult
	rec.def.radius *= mult
	rec.def.attackRange *= mult
	if atk then
		rec.def.atk *= atk
	end
	pcall(function()
		rec.model:ScaleTo(rec.model:GetScale() * mult)
	end)
end

---------------------------------------------------------------- 방 장식(형태만)
function DECO.castle(f, room, def, rng)
	for _, side in { -1, 1 } do
		for k = 0, 2 do
			local z = room.c.Z - room.l / 2 + 16 + k * (room.l - 32) / 2
			local t = part(f, { Name = "Tower", Size = Vector3.new(8, rng:NextNumber(16, 24), 8), CFrame = CFrame.new(room.c.X + side * (room.w / 2 - 6), 9, z), Color = def.wall, Material = Enum.Material.Cobblestone })
			local torch = part(f, { Name = "Torch", Size = Vector3.new(0.6, 1.6, 0.6), CFrame = t.CFrame * CFrame.new(-side * 4.4, -2, 0), Color = def.accent, Material = Enum.Material.Neon, CanCollide = false })
			glow(torch, def.accent, 16, 0.8)
		end
	end
	for _ = 1, 5 do -- 까마귀 떼가 앉은 부서진 수레·나무 상자(형태만)
		local x, z = rng:NextNumber(-room.w / 3, room.w / 3), rng:NextNumber(-room.l / 3, room.l / 3)
		part(f, { Name = "Crate", Size = Vector3.new(3, 2.4, 3), CFrame = CFrame.new(room.c + Vector3.new(x, 1.2, z)) * CFrame.Angles(0, rng:NextNumber(0, 3), 0), Color = RGB(80, 60, 44), Material = Enum.Material.WoodPlanks })
	end
end
function DECO.mine(f, room, def, rng)
	part(f, { Name = "Rail", Size = Vector3.new(0.4, 0.3, room.l - 6), CFrame = CFrame.new(room.c + Vector3.new(-1.6, 0.15, 0)), Color = RGB(90, 86, 80), Material = Enum.Material.Metal })
	part(f, { Name = "Rail", Size = Vector3.new(0.4, 0.3, room.l - 6), CFrame = CFrame.new(room.c + Vector3.new(1.6, 0.15, 0)), Color = RGB(90, 86, 80), Material = Enum.Material.Metal })
	for k = 0, math.floor(room.l / 12) do
		local z = room.c.Z - room.l / 2 + 4 + k * 12
		part(f, { Name = "Beam", Size = Vector3.new(room.w - 4, 1.2, 1.2), CFrame = CFrame.new(room.c.X, 24, z), Color = RGB(96, 70, 46), Material = Enum.Material.Wood })
		for _, s in { -1, 1 } do
			part(f, { Name = "Post", Size = Vector3.new(1.2, 24, 1.2), CFrame = CFrame.new(room.c.X + s * (room.w / 2 - 2.5), 12, z), Color = RGB(96, 70, 46), Material = Enum.Material.Wood })
		end
		if k % 2 == 0 then
			local lamp = part(f, { Name = "Lantern", Size = Vector3.new(0.8, 1, 0.8), CFrame = CFrame.new(room.c.X, 22.5, z), Color = def.accent, Material = Enum.Material.Neon, CanCollide = false })
			glow(lamp, def.accent, 18, 0.7)
		end
	end
	for _ = 1, 4 do -- 나무 폐자재(원작)
		local x, z = rng:NextNumber(-room.w / 2 + 5, room.w / 2 - 5), rng:NextNumber(-room.l / 2 + 6, room.l / 2 - 6)
		part(f, { Name = "Scrap", Size = Vector3.new(rng:NextNumber(3, 6), 0.6, 1), CFrame = CFrame.new(room.c + Vector3.new(x, 0.3, z)) * CFrame.Angles(0, rng:NextNumber(0, 3), rng:NextNumber(-0.3, 0.3)), Color = RGB(110, 84, 56), Material = Enum.Material.WoodPlanks })
	end
end
-- 강철의 묘: 벽화가 새겨진 금속 복도(원작) + 함정 발판(chapter.traps, 설계: 밟으면 물리 피해)
function DECO.tomb(f, room, def, rng, inst, ch)
	for k = 0, 4 do
		for _, side in { -1, 1 } do
			local z = room.c.Z - room.l / 2 + 10 + k * (room.l - 20) / 4
			part(f, { Name = "Relief", Size = Vector3.new(0.4, 10, 8), CFrame = CFrame.new(room.c.X + side * (room.w / 2 - 0.4), 8, z), Color = def.accent, Material = Enum.Material.DiamondPlate, Transparency = 0.2 })
		end
	end
	for _ = 1, ch.traps or 0 do
		local x, z = rng:NextNumber(-room.w / 2 + 6, room.w / 2 - 6), rng:NextNumber(-room.l / 2 + 12, room.l / 2 - 10)
		local at = room.c + Vector3.new(x, 0.15, z)
		local r = 3.2
		part(f, { Name = "SpikePlate", Size = Vector3.new(r * 2, 0.3, r * 2), CFrame = CFrame.new(at), Color = RGB(120, 60, 50), Material = Enum.Material.DiamondPlate, CanCollide = false })
		table.insert(inst.hazards, { pos = at, r = r, spike = true })
	end
end
function DECO.dunes(f, room, def, rng)
	for _ = 1, 7 do
		local x, z = rng:NextNumber(-room.w / 2 + 8, room.w / 2 - 8), rng:NextNumber(-room.l / 2 + 10, room.l / 2 - 10)
		part(f, { Name = "Dune", Shape = Enum.PartType.Ball, Size = Vector3.new(rng:NextNumber(10, 18), rng:NextNumber(3, 6), rng:NextNumber(10, 18)), CFrame = CFrame.new(room.c + Vector3.new(x, -0.5, z)), Color = def.floorColor, Material = Enum.Material.Sand })
	end
	for _ = 1, 3 do
		local x, z = rng:NextNumber(-room.w / 3, room.w / 3), rng:NextNumber(-room.l / 3, room.l / 3)
		part(f, { Name = "Cactus", Size = Vector3.new(1.4, rng:NextNumber(5, 8), 1.4), CFrame = CFrame.new(room.c + Vector3.new(x, 3, z)), Color = RGB(90, 130, 70), Material = Enum.Material.Grass })
	end
end
-- 백색신전: 높은 천장의 새하얀 대리석 기둥, 석실마다 석상 하나 — 손에 든 푸른 보석의 빛이 안개처럼(원작)
function DECO.temple(f, room, def)
	for k = 0, 3 do
		for _, side in { -1, 1 } do
			local z = room.c.Z - room.l / 2 + 10 + k * (room.l - 20) / 3
			part(f, { Name = "Column", Shape = Enum.PartType.Cylinder, Size = Vector3.new(28, 3.4, 3.4), CFrame = CFrame.new(room.c.X + side * (room.w / 2 - 5), 14, z) * CFrame.Angles(0, 0, math.pi / 2), Color = RGB(244, 244, 240), Material = Enum.Material.Marble })
		end
	end
	local back = room.c + Vector3.new(0, 0, room.l / 2 - 6)
	part(f, { Name = "Statue", Size = Vector3.new(3, 9, 2), CFrame = CFrame.new(back + Vector3.new(0, 4.5, 0)), Color = RGB(230, 228, 220), Material = Enum.Material.Marble })
	local gem = part(f, { Name = "BlueGem", Shape = Enum.PartType.Ball, Size = Vector3.new(1.2, 1.2, 1.2), CFrame = CFrame.new(back + Vector3.new(1.6, 6, -1.2)), Color = def.accent, Material = Enum.Material.Neon })
	glow(gem, def.accent, 30, 1)
end
-- 수호자 방: 수풀·과실나무가 있는 인공 정원 돔, 원형 외벽에 문 다섯(원작)
function DECO.garden(f, room, def, rng)
	for _ = 1, 10 do
		local x, z = rng:NextNumber(-room.w / 2 + 8, room.w / 2 - 8), rng:NextNumber(-room.l / 2 + 8, room.l / 2 - 8)
		part(f, { Name = "Bush", Shape = Enum.PartType.Ball, Size = Vector3.new(4, 3, 4), CFrame = CFrame.new(room.c + Vector3.new(x, 1, z)), Color = RGB(70, 120, 60), Material = Enum.Material.Grass })
	end
	for k = 1, 4 do
		local a = k / 4 * math.pi * 2 + 0.4
		local at = room.c + Vector3.new(math.cos(a) * room.w * 0.32, 0, math.sin(a) * room.l * 0.32)
		part(f, { Name = "Trunk", Size = Vector3.new(1.4, 8, 1.4), CFrame = CFrame.new(at + Vector3.new(0, 4, 0)), Color = RGB(100, 76, 54), Material = Enum.Material.Wood })
		part(f, { Name = "Crown", Shape = Enum.PartType.Ball, Size = Vector3.new(8, 6, 8), CFrame = CFrame.new(at + Vector3.new(0, 9, 0)), Color = RGB(80, 140, 70), Material = Enum.Material.Grass })
		for j = 1, 3 do
			part(f, { Name = "Fruit", Shape = Enum.PartType.Ball, Size = Vector3.new(0.8, 0.8, 0.8), CFrame = CFrame.new(at + Vector3.new(math.cos(j * 2) * 3, 8, math.sin(j * 2) * 3)), Color = RGB(230, 120, 60), Material = Enum.Material.SmoothPlastic, CanCollide = false })
		end
	end
	for k = 1, 5 do -- 문 다섯
		local a = k / 5 * math.pi * 2
		part(f, { Name = "Door", Size = Vector3.new(7, 12, 1), CFrame = CFrame.lookAt(room.c + Vector3.new(math.cos(a) * (room.w / 2 - 1), 6, math.sin(a) * (room.l / 2 - 1)), room.c + Vector3.new(0, 6, 0)), Color = RGB(200, 196, 186), Material = Enum.Material.Marble })
	end
end
function DECO.gold(f, room, def, rng)
	for _ = 1, 9 do
		local x, z = rng:NextNumber(-room.w / 2 + 6, room.w / 2 - 6), rng:NextNumber(-room.l / 2 + 8, room.l / 2 - 8)
		local pile = part(f, { Name = "GoldPile", Shape = Enum.PartType.Ball, Size = Vector3.new(rng:NextNumber(3, 6), rng:NextNumber(1.5, 3), rng:NextNumber(3, 6)), CFrame = CFrame.new(room.c + Vector3.new(x, 0.3, z)), Color = RGB(240, 200, 70), Material = Enum.Material.Foil })
		if rng:NextNumber() < 0.3 then
			glow(pile, RGB(255, 214, 100), 14, 0.6)
		end
	end
end
function DECO.forest(f, room, def, rng)
	for _ = 1, 14 do
		local x, z = rng:NextNumber(-room.w / 2 + 5, room.w / 2 - 5), rng:NextNumber(-room.l / 2 + 6, room.l / 2 - 6)
		local h = rng:NextNumber(10, 20)
		local at = room.c + Vector3.new(x, 0, z)
		part(f, { Name = "Trunk", Size = Vector3.new(1.6, h, 1.6), CFrame = CFrame.new(at + Vector3.new(0, h / 2, 0)), Color = RGB(46, 38, 34), Material = Enum.Material.Wood })
		part(f, { Name = "Leaves", Shape = Enum.PartType.Ball, Size = Vector3.new(7, 5, 7), CFrame = CFrame.new(at + Vector3.new(0, h, 0)), Color = if def.lava then RGB(255, 110, 40) else RGB(40, 60, 44), Material = if def.lava then Enum.Material.Neon else Enum.Material.Grass, Transparency = if def.lava then 0.3 else 0, CanCollide = false })
	end
end
-- 영혼의 요새: 미로(낮은 벽) · 데칼코마니 저택 복도 · 지렁이 몸속 · 우주 같은 공간의 투명한 계단(원작)
function DECO.maze(f, room, def, rng)
	for _ = 1, 9 do
		local x, z = rng:NextNumber(-room.w / 2 + 10, room.w / 2 - 10), rng:NextNumber(-room.l / 2 + 14, room.l / 2 - 14)
		local horiz = rng:NextNumber() < 0.5
		part(f, { Name = "MazeWall", Size = Vector3.new(if horiz then 18 else 2, 10, if horiz then 2 else 18), CFrame = CFrame.new(room.c + Vector3.new(x, 5, z)), Color = def.wall, Material = Enum.Material.Slate })
	end
end
function DECO.mansion(f, room, def)
	for k = 0, 5 do
		for _, side in { -1, 1 } do
			local z = room.c.Z - room.l / 2 + 10 + k * (room.l - 20) / 5
			part(f, { Name = "Frame", Size = Vector3.new(0.4, 6, 4.5), CFrame = CFrame.new(room.c.X + side * (room.w / 2 - 0.4), 9, z), Color = RGB(150, 110, 60), Material = Enum.Material.Wood })
			part(f, { Name = "Chest", Size = Vector3.new(3, 2, 2), CFrame = CFrame.new(room.c.X + side * (room.w / 2 - 4), 1, z), Color = RGB(110, 80, 50), Material = Enum.Material.Wood })
		end
	end
	part(f, { Name = "Carpet", Size = Vector3.new(8, 0.2, room.l - 6), CFrame = CFrame.new(room.c + Vector3.new(0, 0.1, 0)), Color = RGB(120, 30, 40), Material = Enum.Material.Fabric })
end
function DECO.flesh(f, room, def, rng)
	for _ = 1, 10 do
		local x, z = rng:NextNumber(-room.w / 2 + 4, room.w / 2 - 4), rng:NextNumber(-room.l / 2 + 6, room.l / 2 - 6)
		part(f, { Name = "Flesh", Shape = Enum.PartType.Ball, Size = Vector3.new(rng:NextNumber(4, 9), rng:NextNumber(3, 7), rng:NextNumber(4, 9)), CFrame = CFrame.new(room.c + Vector3.new(x, 0.5, z)), Color = RGB(150, 70, 80), Material = Enum.Material.SmoothPlastic })
	end
end
function DECO.void(f, room, def, rng)
	for _ = 1, 30 do
		local s = part(f, { Name = "Star", Shape = Enum.PartType.Ball, Size = Vector3.new(0.5, 0.5, 0.5), CFrame = CFrame.new(room.c + Vector3.new(rng:NextNumber(-room.w / 2, room.w / 2), rng:NextNumber(10, 28), rng:NextNumber(-room.l / 2, room.l / 2))), Color = RGB(230, 230, 255), Material = Enum.Material.Neon, CanCollide = false, CanQuery = false })
		s.CastShadow = false
	end
	local back = room.c + Vector3.new(0, 0, room.l / 4)
	for k = 0, 3 do -- 피라미드 모양 투명한 계단
		local w = 40 - k * 9
		part(f, { Name = "GlassStep", Size = Vector3.new(w, 2, w), CFrame = CFrame.new(back + Vector3.new(0, 1 + k * 2, 0)), Color = RGB(200, 220, 255), Material = Enum.Material.Glass, Transparency = 0.6 })
	end
end
function DECO.sewer(f, room, def)
	part(f, { Name = "Channel", Size = Vector3.new(8, 0.3, room.l - 4), CFrame = CFrame.new(room.c + Vector3.new(0, 0.15, 0)), Color = RGB(40, 60, 70), Material = Enum.Material.Glass, Transparency = 0.3, CanCollide = false })
	for k = 0, 4 do
		local z = room.c.Z - room.l / 2 + 10 + k * (room.l - 20) / 4
		part(f, { Name = "Arch", Size = Vector3.new(room.w - 4, 2, 2), CFrame = CFrame.new(room.c.X, 20, z), Color = def.wall, Material = Enum.Material.Brick })
	end
end
function DECO.spring(f, room, def)
	local back = room.c + Vector3.new(0, 0, room.l / 2 - 16)
	local pool = part(f, { Name = "CrimsonSpring", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.4, 22, 22), CFrame = CFrame.new(back + Vector3.new(0, 0.2, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color = RGB(120, 20, 30), Material = Enum.Material.Glass, Transparency = 0.1, CanCollide = false })
	glow(pool, RGB(200, 40, 60), 30, 1)
end

---------------------------------------------------------------- 1층 핏빛성채: 저주받은 기사 블라터(데스나이트) — [원한](원작: 범위 안 치유·재생 대폭 감소)
local grudge: { [Player]: number } = {}
GUARD.Blatter = function(inst, room, rec)
	local DARK = RGB(120, 40, 60)
	local nextWave, nextCharge, nextAura = os.clock() + 6, os.clock() + 12, os.clock()
	local enraged = false
	noteTo(playersIn(inst, room), "원한")
	run(inst, room, rec, function(now, who, frac)
		if now >= nextAura then -- [원한] 오러: 18m 안 치유·재생 −70%(설계)
			nextAura = now + 1
			for _, p in who do
				local pr = rootOf(p)
				if pr and flat(pr.Position, rec.root.Position) <= 18 then
					local had = (grudge[p] or 0) > now
					grudge[p] = now + 2
					if not had then
						pcall(CombatService.refreshStats, p, false)
						local ok, CS = pcall(require, script.Parent.CurseService) -- 저주 흔적(12-10): 10분에 한 번
						if ok then
							CS.add(p, "원한", "Blatter")
						end
					end
				end
			end
		end
		if not enraged and frac <= 0.5 then
			enraged = true
			noteTo(who, "저주받은 기사의 분노")
			summon(inst, rec, "BoneKnight", 2, 10)
		end
		if now >= nextWave and not rec.attacking then -- 저주 파동: 주변 12m
			nextWave = now + (if enraged then 8 else 11)
			strike(rec, room, rec.root.Position, 12, 1.4, DARK, 1.2, { element = "dark", magic = true, knock = 8 })
		end
		if now >= nextCharge and not rec.attacking then -- 돌격: 표식 자리로 덮친다
			nextCharge = now + 13
			local tr = randomTarget(who)
			if tr then
				rec.attacking = true
				local g = tr.Position
				strike(rec, room, g, 7, 1.6, DARK, 1.3, { stagger = 0.5 }, function(at)
					rec.model:PivotTo(CFrame.new(at + Vector3.new(0, 4, 0)))
					rec.attacking = false
				end)
				task.delay(1.6, function()
					rec.attacking = false
				end)
			end
		end
	end)
end

-- 뱀파이어 공작 캠보르미어(변종): 피의 파동으로 흡혈, 50%에서 혈마 강림(설계)
GUARD.Camborimer = function(inst, room, rec)
	local BLOOD = RGB(170, 20, 40)
	local nextNova, nextBlink = os.clock() + 7, os.clock() + 10
	local frenzy = false
	run(inst, room, rec, function(now, who, frac)
		if not frenzy and frac <= 0.5 then
			frenzy = true
			rec.def.atk *= 1.3
			rec.def.speed *= 1.2
			rec.hum.WalkSpeed = rec.def.speed
			noteTo(who, "혈마 강림")
			fxAll({ t = "burst", pos = rec.root.Position, r = 14, color = BLOOD, dur = 0.8 })
		end
		if now >= nextNova and not rec.attacking then -- 피의 파동: 맞은 사람 수만큼 체력을 빨아들인다
			nextNova = now + (if frenzy then 8 else 11)
			local c = rec.root.Position
			fxAll({ t = "zone", pos = Vector3.new(c.X, room.c.Y + 0.3, c.Z), r = 14, color = BLOOD, hold = 1.2, dur = 0.2 })
			task.delay(1.2, function()
				if rec.dead then
					return
				end
				local hit = 0
				for _, p in playersIn(inst, room) do
					local pr = rootOf(p)
					if pr and flat(pr.Position, c) <= 14 then
						hit += 1
						CombatService.damagePlayer(p, rec.def.atk * 1.3, c, { source = rec, element = "dark", magic = true })
					end
				end
				fxAll({ t = "burst", pos = c, r = 14, color = BLOOD, dur = 0.6 })
				if hit > 0 then
					setHp(rec, rec.hp + rec.def.hp * 0.03 * hit)
				end
			end)
		end
		if now >= nextBlink and not rec.attacking then -- 박쥐 떼로 흩어져 뒤로 나타난다
			nextBlink = now + 12
			local p = who[math.random(#who)]
			local tr = rootOf(p)
			if tr then
				fxAll({ t = "burst", pos = rec.root.Position, r = 4, color = BLOOD, dur = 0.4 })
				rec.model:PivotTo(CFrame.new(tr.Position - tr.CFrame.LookVector * 6 + Vector3.new(0, 2, 0)))
				status(p, { bleed = { dps = rec.def.atk * 0.08, dur = 4 } })
			end
		end
	end)
end

---------------------------------------------------------------- 1층 빙하굴: 폭군 타룬바스 — [얼음 몽둥이](원작: 맞으면 두꺼운 서리가 맺힌다), 전격에 약함(원작)
GUARD.Tarunbas = function(inst, room, rec)
	local ICE = RGB(150, 220, 255)
	local frost: { [Player]: number } = {}
	local nextClub, nextRoar = os.clock() + 5, os.clock() + 14
	run(inst, room, rec, function(now, who, frac)
		if now >= nextClub and not rec.attacking then -- 얼음 몽둥이: 내려찍은 자리 + 서리 셋이면 빙결(설계)
			nextClub = now + (if frac < 0.5 then 6 else 8)
			local tr = randomTarget(who)
			if tr then
				strike(rec, room, tr.Position, 7, 1.4, ICE, 1.0, { element = "frost", magic = true, knock = 6 }, function(at)
					for _, p in playersIn(inst, room) do
						local pr = rootOf(p)
						if pr and flat(pr.Position, at) <= 7 then
							frost[p] = (frost[p] or 0) + 1
							if frost[p] >= 3 then
								frost[p] = 0
								status(p, { stun = 1.5 })
								Remotes.CombatEvent:FireClient(p, { t = "note", text = "두꺼운 서리 · 빙결" })
							else
								status(p, { slow = { mult = 0.6, dur = 3 } })
							end
						end
					end
				end)
			end
		end
		if now >= nextRoar and not rec.attacking then -- 빙결 포효
			nextRoar = now + 18
			noteTo(who, "빙결 포효")
			fxAll({ t = "disc", pos = rec.root.Position, r = 20, color = ICE, dur = 0.6 })
			for _, p in who do
				local pr = rootOf(p)
				if pr and flat(pr.Position, rec.root.Position) <= 20 then
					status(p, { root = 1.2 })
				end
			end
		end
	end)
end

-- 타락한 짐승 키르뒤(변종, 원작: 오우거의 [휘두르기]) — 넓은 부채꼴로 쓸어 낸다, 40%에서 한 번 크게 아문다(트롤)
GUARD.Kirdui = function(inst, room, rec)
	local nextSwing = os.clock() + 6
	local healed = false
	run(inst, room, rec, function(now, who, frac)
		if not healed and frac <= 0.4 then
			healed = true
			setHp(rec, rec.hp + rec.def.hp * 0.2)
			noteTo(who, "재생")
		end
		if now >= nextSwing and not rec.attacking then
			nextSwing = now + 9
			local tr = randomTarget(who)
			if not tr then
				return
			end
			rec.attacking = true
			local c = rec.root.Position
			local look = Vector3.new(tr.Position.X - c.X, 0, tr.Position.Z - c.Z)
			look = if look.Magnitude > 0.1 then look.Unit else Vector3.new(0, 0, -1)
			noteTo(who, "휘두르기")
			for k = -2, 2 do
				local g = c + (CFrame.Angles(0, k * 0.45, 0) * look) * 10
				fxAll({ t = "zone", pos = Vector3.new(g.X, room.c.Y + 0.3, g.Z), r = 6, color = RGB(120, 120, 130), hold = 1.1, dur = 0.2 })
			end
			task.delay(1.1, function()
				rec.attacking = false
				if rec.dead then
					return
				end
				for _, p in playersIn(inst, room) do
					local pr = rootOf(p)
					if pr then
						local to = Vector3.new(pr.Position.X - c.X, 0, pr.Position.Z - c.Z)
						if to.Magnitude <= 16 and (to.Magnitude < 2 or to.Unit:Dot(look) > 0.2) then
							CombatService.damagePlayer(p, rec.def.atk * 1.8, c, { source = rec, knock = 18, stagger = 0.6 })
						end
					end
				end
			end)
		end
	end)
end

---------------------------------------------------------------- 1층 녹색 탄광: 킹 슬라임 — 75·50·25%마다 갈라진다, 뛰어올라 내려앉기(설계)
GUARD.KingSlime = function(inst, room, rec)
	local GREEN = RGB(110, 220, 110)
	local splits = { 0.75, 0.5, 0.25 }
	local idx = 1
	local nextJump = os.clock() + 8
	run(inst, room, rec, function(now, who, frac)
		while idx <= #splits and frac <= splits[idx] do
			idx += 1
			noteTo(who, "분열")
			summon(inst, rec, "Slime", 3, 8)
			summon(inst, rec, "MineralSlime", 1, 8)
			grow(rec, 0.88)
		end
		if now >= nextJump and not rec.attacking then
			nextJump = now + 10
			local tr = randomTarget(who)
			if tr then
				rec.attacking = true
				strike(rec, room, tr.Position, 10, 1.5, GREEN, 1.4, { knock = 12, stagger = 0.5 }, function(at)
					rec.model:PivotTo(CFrame.new(at + Vector3.new(0, 4, 0)))
				end)
				task.delay(1.5, function()
					rec.attacking = false
				end)
			end
		end
	end)
end

---------------------------------------------------------------- 1층 강철의 묘: 철인 일디움 — 강철화(받는 피해 −70% 6초) · 회전 베기(설계)
GUARD.Ildium = function(inst, room, rec)
	local STEEL = RGB(200, 204, 214)
	local nextSkin, nextSpin = os.clock() + 12, os.clock() + 7
	local skinUntil = 0
	run(inst, room, rec, function(now, who)
		rec.takenMult = if now < skinUntil then 0.3 else nil
		if now >= nextSkin then
			nextSkin = now + 20
			skinUntil = now + 6
			noteTo(who, "강철화")
			fxAll({ t = "burst", pos = rec.root.Position, r = 6, color = STEEL, dur = 0.6 })
		end
		if now >= nextSpin and not rec.attacking then
			nextSpin = now + 11
			rec.attacking = true
			strike(rec, room, rec.root.Position, 11, 1.5, STEEL, 1.0, { knock = 14, stagger = 0.4 })
			task.delay(1.1, function()
				rec.attacking = false
			end)
		end
	end)
end

---------------------------------------------------------------- 2층 총포 사막: 총잡이 두목 코볼트(설계) — 난사(표식 줄), 50%에서 부하를 부른다
GUARD.GunBoss = function(inst, room, rec)
	local SHOT = RGB(255, 220, 120)
	local nextFan = os.clock() + 6
	local called = false
	run(inst, room, rec, function(now, who, frac)
		if not called and frac <= 0.5 then
			called = true
			noteTo(who, "지원 사격")
			summon(inst, rec, "KoboldGunner", 3, 10)
		end
		if now >= nextFan and not rec.attacking then
			nextFan = now + 8
			local tr = randomTarget(who)
			if not tr then
				return
			end
			noteTo(who, "난사")
			local c = rec.root.Position
			local look = Vector3.new(tr.Position.X - c.X, 0, tr.Position.Z - c.Z)
			look = if look.Magnitude > 0.1 then look.Unit else Vector3.new(0, 0, -1)
			for k = -2, 2 do
				local dir = CFrame.Angles(0, k * 0.22, 0) * look
				for d = 8, 40, 8 do
					strike(rec, room, c + dir * d, 2.6, 0.7, SHOT, 0.8, {})
				end
			end
		end
	end)
end

---------------------------------------------------------------- 3층 백색신전: 종말의 기사(5등급 상위 변이종)
--   1페이즈 [종복] 혼령마(살아 있는 동안 기사가 받는 피해 −50%, 설계) → 2페이즈 지상전 + 5등급 이하 랜덤 정수 스킬(원작) →
--   3페이즈 [기사도](원작: 사망에 이르는 피해 → 장비를 부수고 착용 시간에 비례해 회복, 장비가 없어 약해진다) → [거대화](원작)
local RANDOM_SKILLS = { "얼음 몽둥이", "열광의 함성", "투쟁의 깃발", "독성부여", "망자의 부름", "악의 소리", "진압", "휘감기" }
GUARD.DoomKnight = function(inst, room, rec)
	local PALE = RGB(190, 200, 230)
	local born = os.clock()
	local horse = summon(inst, rec, "SpiritHorse", 1, 6)[1]
	if horse then -- 혼령마는 기사와 스탯을 나눠 받는다(원작) → 기사의 절반(설계)
		local d = table.clone(horse.def)
		d.hp, d.atk = math.floor(rec.def.hp * 0.5), rec.def.atk * 0.8
		horse.def = d
		setHp(horse, d.hp)
	end
	noteTo(playersIn(inst, room), "종복")
	local phase, nextSkill, chivalry, giant = 1, os.clock() + 8, false, false
	rec.onLethal = function(r)
		if chivalry then
			return false
		end
		chivalry = true
		local worn = math.clamp(0.25 + (os.clock() - born) / 240, 0.25, 0.6) -- 착용 시간에 비례(설계: 25%~60%)
		setHp(r, r.def.hp * worn)
		r.status = {}
		r.def.atk *= 0.85
		local who = playersIn(inst, room)
		noteTo(who, "불멸은 의지이며, 약속이다")
		task.delay(1.5, function()
			noteTo(playersIn(inst, room), "기사도 · 장비 파괴")
		end)
		fxAll({ t = "burst", pos = r.root.Position, r = 10, color = PALE, dur = 0.8 })
		phase = 3
		return true
	end
	run(inst, room, rec, function(now, who, frac)
		rec.takenMult = if horse and not horse.dead then 0.5 else nil
		if phase == 1 and ((horse and horse.dead) or frac <= 0.6) then
			phase = 2
			noteTo(who, "지상전")
		end
		if phase == 3 and not giant and frac <= 0.5 then
			giant = true
			noteTo(who, "나는 패할 수 없다")
			grow(rec, 1.4, 1.3)
			fxAll({ t = "burst", pos = rec.root.Position, r = 9, color = PALE, dur = 0.8 })
		end
		if phase >= 2 and now >= nextSkill and not rec.attacking then -- 5등급 이하 랜덤 정수 스킬(이름만 원작 정수에서, 효과는 넷 중 하나)
			nextSkill = now + 7
			local name = RANDOM_SKILLS[math.random(#RANDOM_SKILLS)]
			noteTo(who, name)
			local kind = math.random(4)
			local tr = randomTarget(who)
			if kind == 1 and tr then
				strike(rec, room, tr.Position, 7, 1.5, PALE, 1.0, { knock = 8 })
			elseif kind == 2 then
				strike(rec, room, rec.root.Position, 12, 1.2, PALE, 1.1, { stagger = 0.4 })
			elseif kind == 3 then
				for _, p in who do
					local pr = rootOf(p)
					if pr and flat(pr.Position, rec.root.Position) <= 16 then
						status(p, { fear = 1.2 })
					end
				end
				fxAll({ t = "disc", pos = rec.root.Position, r = 16, color = PALE, dur = 0.5 })
			elseif tr then
				for _, p in who do
					local pr = rootOf(p)
					if pr and flat(pr.Position, tr.Position) <= 8 then
						status(p, { poison = { dps = rec.def.atk * 0.06, dur = 5 } })
					end
				end
				strike(rec, room, tr.Position, 8, 0.8, RGB(120, 220, 90), 1.0, {})
			end
		end
	end)
end

---------------------------------------------------------------- 4층 황금 유적: 황금독니 칼피온 — 황금 비(동전이 쏟아진다), 50%에서 파고들었다 튀어나온다(설계)
GUARD.Kalpion = function(inst, room, rec)
	local GOLD = RGB(255, 214, 90)
	local nextRain, nextBurrow = os.clock() + 8, math.huge
	local burrowed = false
	run(inst, room, rec, function(now, who, frac)
		if now >= nextRain then
			nextRain = now + 12
			noteTo(who, "황금 비")
			for _ = 1, 6 do
				local at = room.c + Vector3.new(math.random(-room.w / 2 + 8, room.w / 2 - 8), 0, math.random(-room.l / 2 + 8, room.l / 2 - 8))
				strike(rec, room, at, 6, 1.2, GOLD, 1.3, {})
			end
		end
		if not burrowed and frac <= 0.5 then
			burrowed = true
			nextBurrow = now
		end
		if now >= nextBurrow and not rec.attacking then
			nextBurrow = now + 15
			local tr = randomTarget(who)
			if tr then
				rec.attacking = true
				rec.immune = true
				noteTo(who, "땅속으로")
				fxAll({ t = "burst", pos = rec.root.Position, r = 6, color = GOLD, dur = 0.5 })
				strike(rec, room, tr.Position, 8, 1.8, GOLD, 1.6, { knock = 16, stagger = 0.6 }, function(at)
					rec.model:PivotTo(CFrame.new(at + Vector3.new(0, 4, 0)))
				end)
				task.delay(1.7, function()
					rec.immune = nil
					rec.attacking = false
				end)
			end
		end
	end)
end

---------------------------------------------------------------- 4층 도플갱어 숲: 도플갱어 — 봉인 해제율(원작) · [자가복제] · [바꿔치기] · 광폭화 · [결정화]
--   봉인 해제율(설계 속도): 수호자 방에 들어선 뒤 2초마다 +1%, 분신체 10마리마다 +5%, 광폭화 뒤 3배. 100%면 새 분신체가 본체처럼 강해진다
GUARD.Doppelganger = function(inst, room, rec)
	local SHADOW = RGB(90, 60, 140)
	local seal, clones, lastShown = 0, 0, 0
	local nextClone, nextSwap, nextSeal = os.clock() + 4, os.clock() + 14, os.clock() + 2
	local berserk, crystal = false, false
	local crystalUntil = 0
	noteTo(playersIn(inst, room), "날 죽이러 온 거야?")
	local function addSeal(v: number, who)
		seal = math.min(100, seal + v)
		local shown = math.floor(seal / 20) * 20
		if shown > lastShown then
			lastShown = shown
			noteTo(who, "봉인 해제율 " .. shown .. "%")
			if shown >= 100 then
				noteTo(who, "봉인 해제 · 분신체가 본체처럼")
			end
		end
	end
	local function cloneUp(n: number, who)
		local made = summon(inst, rec, "DoppelClone", n, 8)
		for _, m in made do
			if seal >= 100 then
				local d = table.clone(m.def)
				d.hp, d.atk = math.floor(d.hp * 3), d.atk * 2
				m.def = d
				setHp(m, d.hp)
			end
		end
		clones += #made
		if clones >= 10 then
			clones -= 10
			addSeal(5, who)
		end
	end
	run(inst, room, rec, function(now, who, frac)
		rec.takenMult = if now < crystalUntil then 0.05 else nil -- [결정화]: 마법 −99%·물리 −90%(원작) → 받는 피해 −95%(설계)
		if now >= nextSeal then
			nextSeal = now + 2
			addSeal(if berserk then 3 else 1, who)
		end
		if now >= nextClone then -- [자가복제]
			nextClone = now + (if berserk then 6 else 10)
			cloneUp(if berserk then 4 else 2, who)
		end
		if not berserk and frac <= 0.25 then -- 광폭화: 1페이즈와 비교도 안 될 규모의 분신체(원작)
			berserk = true
			noteTo(who, "광폭화")
			cloneUp(6, who)
		end
		if not crystal and frac <= 0.1 then
			crystal = true
			crystalUntil = now + 8
			noteTo(who, "결정화")
			fxAll({ t = "burst", pos = rec.root.Position, r = 5, color = RGB(200, 200, 230), dur = 0.8 })
		end
		if now >= nextSwap and not rec.attacking then -- [바꿔치기]: 분신체 하나와 자리를 바꾼다(원작 정수) — 겉모습이 같아 위치로는 못 가린다
			nextSwap = now + 15
			local pool = {}
			for _, m in inst.adds or {} do
				if not m.dead and m.def.name == "도플갱어 분신체" then
					table.insert(pool, m)
				end
			end
			if #pool > 0 then
				local m = pool[math.random(#pool)]
				local a, b = rec.root.CFrame, m.root.CFrame
				rec.model:PivotTo(b)
				m.model:PivotTo(a)
				noteTo(who, "바꿔치기")
				fxAll({ t = "burst", pos = a.Position, r = 3, color = SHADOW, dur = 0.4 })
				fxAll({ t = "burst", pos = b.Position, r = 3, color = SHADOW, dur = 0.4 })
			end
		end
	end)
end

---------------------------------------------------------------- 5층 불타는 숲: 화주 피아닐(라바로드) — [재의 낙인](원작: 스킬을 쓰면 화염 피해, 손등의 회색 낙인) · [잿불의 종](원작: 소환)
local ashBrand: { [Player]: { untilT: number, atk: number } } = {}
GUARD.Pianil = function(inst, room, rec)
	local EMBER = RGB(255, 120, 40)
	local nextBrand, nextBell, nextPillar = os.clock() + 5, os.clock() + 15, os.clock() + 9
	run(inst, room, rec, function(now, who)
		if now >= nextBrand then
			nextBrand = now + 16
			for k = 1, math.min(2, #who) do
				local p = who[math.random(#who)]
				ashBrand[p] = { untilT = now + 12, atk = rec.def.atk }
				Remotes.CombatEvent:FireClient(p, { t = "note", text = "재의 낙인 · 스킬을 쓰면 불탄다" })
				local _ = k
			end
		end
		if now >= nextBell then
			nextBell = now + 22
			noteTo(who, "잿불의 종")
			summon(inst, rec, "FireDead", 2, 10)
		end
		if now >= nextPillar and not rec.attacking then
			nextPillar = now + 9
			for _, p in who do
				local pr = rootOf(p)
				if pr then
					strike(rec, room, pr.Position, 5, 1.2, EMBER, 1.2, { element = "fire", magic = true })
				end
			end
		end
	end)
end
table.insert(CombatService.skillListeners, function(player: Player, _id: string)
	local b = ashBrand[player]
	if not b or b.untilT < os.clock() then
		ashBrand[player] = nil
		return
	end
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	local r = rootOf(player)
	if hum and r then
		fxAll({ t = "burst", pos = r.Position, r = 3, color = RGB(160, 150, 140), dur = 0.4 })
		CombatService.damagePlayer(player, b.atk * 0.6, r.Position, { trap = true, magic = true, element = "fire" })
	end
end)

---------------------------------------------------------------- 5층 빛의 틈새: 지옥거인 헤르쟈(키클롭스) — [파동 연결](원작 정수: 연결된 대상끼리) → 둘을 잇고, 멀어지면 둘 다 아프다(설계)
--   외눈박이(원작 정수 패시브: 보이지 않는 것을 본다) → 눈빛 직선 공격(설계)
GUARD.Herja = function(inst, room, rec)
	local WAVE = RGB(220, 140, 255)
	local nextLink, nextBeam, nextSlam = os.clock() + 8, os.clock() + 12, os.clock() + 5
	local link = nil :: { a: Player, b: Player, untilT: number }?
	run(inst, room, rec, function(now, who)
		if not link and now >= nextLink and #who >= 2 then
			nextLink = now + 20
			local i = math.random(#who)
			local j = (i % #who) + 1
			link = { a = who[i], b = who[j], untilT = now + 10 }
			noteTo(who, "파동 연결 · 멀어지지 마라")
		elseif not link and now >= nextLink then
			nextLink = now + 20
		end
		if link then
			local ra, rb = rootOf(link.a), rootOf(link.b)
			if now > link.untilT or not ra or not rb then
				link = nil
			else
				fxAll({ t = "beam", a = ra.Position, b = rb.Position, w = 0.3, h = 0.3, color = WAVE, hold = 0.05, dur = 0.25 })
				if (ra.Position - rb.Position).Magnitude > 16 then
					for _, p in { link.a, link.b } do
						CombatService.damagePlayer(p, rec.def.atk * 0.25, nil, { trap = true, magic = true })
					end
				end
			end
		end
		if now >= nextBeam and not rec.attacking then
			nextBeam = now + 12
			local tr = randomTarget(who)
			if tr then
				noteTo(who, "외눈의 시선")
				local c = rec.root.Position
				local dir = Vector3.new(tr.Position.X - c.X, 0, tr.Position.Z - c.Z)
				dir = if dir.Magnitude > 0.1 then dir.Unit else Vector3.new(0, 0, -1)
				for d = 6, 54, 6 do
					strike(rec, room, c + dir * d, 3.2, 1.3, WAVE, 1.2, { magic = true })
				end
			end
		end
		if now >= nextSlam and not rec.attacking then
			nextSlam = now + 9
			strike(rec, room, rec.root.Position, 13, 1.3, RGB(160, 100, 120), 1.1, { knock = 12 })
		end
	end)
end

---------------------------------------------------------------- 5층 영혼의 요새: 영혼지기 하우시엘 — 공략 시간에 비례해 강해짐(원작), [방어체계] 마력포·마물(원작), 주기적 파동(원작: 밀려난다)
local function soulPower(inst): number
	return math.min(2, 1 + (os.clock() - (inst.born or os.clock())) / 600) -- 10분에 2배(설계)
end
GUARD.Hausiel = function(inst, room, rec)
	local SOUL = RGB(200, 160, 255)
	local baseAtk = rec.def.atk
	local nextCannon, nextDrop, nextPulse = os.clock() + 3, os.clock() + 10, os.clock() + 12
	noteTo(playersIn(inst, room), string.format("영혼지기 · 힘 ×%.1f", soulPower(inst)))
	run(inst, room, rec, function(now, who)
		rec.def.atk = baseAtk * soulPower(inst)
		if now >= nextCannon then -- 마력포: 사람마다
			nextCannon = now + 5
			for _, p in who do
				local pr = rootOf(p)
				if pr then
					strike(rec, room, pr.Position, 4, 0.9, SOUL, 1.0, { magic = true })
				end
			end
		end
		if now >= nextDrop then -- 하늘에서 마물을 떨군다
			nextDrop = now + 16
			noteTo(who, "방어체계")
			summon(inst, rec, if math.random() < 0.5 then "Humerite" else "RiftLight", 2, 16)
		end
		if now >= nextPulse then -- 파동: 밀려난다
			nextPulse = now + 12
			fxAll({ t = "disc", pos = rec.root.Position, r = 34, color = SOUL, dur = 0.7 })
			hitCircle(rec, rec.root.Position, 34, 0.4, { source = rec, magic = true, knock = 26 })
		end
	end)
end
-- 영혼의 요새 앞 방들: 마석을 부술 때까지 벽 사이 마력포가 쏜다(원작 [방어체계])
local function soulFortTick(inst)
	for _, room in inst.rooms do
		if room.spawned and not room.cleared and not room.chapter.boss then
			room.nextCannon = room.nextCannon or 0
			if os.clock() >= room.nextCannon then
				room.nextCannon = os.clock() + 6
				local who = playersIn(inst, room)
				local atk = Rifts.list.SOULFORT and 120 * soulPower(inst) or 120
				for _, p in who do
					local pr = rootOf(p)
					if pr then
						local g = Vector3.new(pr.Position.X, room.c.Y + 0.3, pr.Position.Z)
						fxAll({ t = "zone", pos = g, r = 4, color = RGB(200, 160, 255), hold = 1.1, dur = 0.2 })
						task.delay(1.1, function()
							fxAll({ t = "burst", pos = g, r = 4, color = RGB(200, 160, 255), dur = 0.4 })
							local r2 = rootOf(p)
							if r2 and flat(r2.Position, g) <= 4 then
								CombatService.damagePlayer(p, atk, g, { trap = true, magic = true })
							end
						end)
					end
				end
			end
		end
	end
end

---------------------------------------------------------------- 5층 낙원의 섬: 몽상가 모르티스 — [꿈의 왕국](원작: 필드를 자신이 원하는 곳으로, 정석 레이드에서 4번 바뀐다)
--   네 필드(설계: 원작에 나온 곳으로) 빙하의 눈(재생 역적용)·지옥불 협곡(화염)·맹독 용암지(독)·원귀의 협곡(치유 봉인)
local DREAMS = {
	{ key = "EYE", name = "빙하의 눈", color = RGB(170, 220, 255) },
	{ key = "HELL", name = "지옥불 협곡", color = RGB(255, 110, 40) },
	{ key = "VENOM", name = "맹독 용암지", color = RGB(120, 230, 80) },
	{ key = "WRAITH", name = "원귀의 협곡", color = RGB(120, 100, 160) },
}
local dreamOf: { [Player]: string } = {}
GUARD.Mortis = function(inst, room, rec)
	local marks = { 1.0, 0.75, 0.5, 0.25 }
	local idx = 1
	local nextTick, nextNova = os.clock() + 1, os.clock() + 8
	local cur = nil
	run(inst, room, rec, function(now, who, frac)
		while idx <= #marks and frac <= marks[idx] do
			cur = DREAMS[idx]
			idx += 1
			noteTo(who, "꿈의 왕국 · " .. cur.name)
			fxAll({ t = "disc", pos = room.c, r = math.max(room.w, room.l) / 2, color = cur.color, dur = 1 })
		end
		if cur and now >= nextTick then
			nextTick = now + 1
			for _, p in Players:GetPlayers() do
				local was = dreamOf[p]
				local inside = table.find(who, p) ~= nil
				dreamOf[p] = if inside then cur.key else nil
				if was ~= dreamOf[p] then
					pcall(CombatService.refreshStats, p, false)
				end
			end
			for _, p in who do
				local hum = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
				if hum then
					if cur.key == "EYE" then -- 자연 재생 역적용(원작 빙하의 눈) → 초당 최대 체력 1%
						CombatService.loseHp(p, hum, hum.MaxHealth * 0.01)
					elseif cur.key == "HELL" then
						CombatService.damagePlayer(p, hum.MaxHealth * 0.015, nil, { trap = true, magic = true, element = "fire" })
					elseif cur.key == "VENOM" then
						CombatService.damagePlayer(p, hum.MaxHealth * 0.012, nil, { trap = true, magic = true, element = "poison" })
					end
				end
			end
		end
		if now >= nextNova and not rec.attacking then
			nextNova = now + 9
			local col = if cur then cur.color else RGB(200, 160, 255)
			strike(rec, room, rec.root.Position, 14, 1.2, col, 1.2, { magic = true, element = "dark", knock = 10 })
		end
	end)
	for p in dreamOf do
		dreamOf[p] = nil
		pcall(CombatService.refreshStats, p, false)
	end
end

---------------------------------------------------------------- 7층 발란티스의 묘궁: 몰락의 별 발란티스(원작 패턴)
--   토해 낸 검은 웅덩이 → 50% 미만 2페이즈: 웅덩이 수만큼 병사 소환, 그 수만큼 강화 → 25%(설계) 3페이즈: 화염 면역·모든 내성 하락 + 흑색 불꽃 광역
--   [영면을 거부하는 자]: 0%가 되면 '별' 토템 — 부서지기 전까지 모든 피해 면역, 병사를 계속 부른다
GUARD.Balantis = function(inst, room, rec)
	local BLACK = RGB(30, 20, 30)
	local puddles = {}
	local nextVomit, nextFlame, nextSoldier = os.clock() + 5, math.huge, math.huge
	local phase = 1
	local star = nil
	rec.onLethal = function(r)
		if star then
			return not star.dead
		end
		setHp(r, 1)
		r.immune = true
		local at = room.c + Vector3.new(0, 2, room.l / 2 - 16)
		star = MonsterService.spawn("BalantisStar", at, false)
		inst.devices = inst.devices or {}
		table.insert(inst.devices, star)
		local who = playersIn(inst, room)
		noteTo(who, "영면을 거부하는 자 · 별을 부숴라")
		shakeAll(who, 0.6, 2)
		nextSoldier = os.clock() + 2
		return true
	end
	run(inst, room, rec, function(now, who, frac)
		if star then
			if star.dead then
				rec.immune = nil
				MonsterService.damage(rec, rec.def.hp * 10, nil, false)
				return
			end
			if now >= nextSoldier then
				nextSoldier = now + 8
				summon(inst, rec, "BalantisSoldier", 2, 12)
			end
			return
		end
		if phase == 1 and now >= nextVomit then -- 검은 것을 토해 낸다(원작)
			nextVomit = now + 7
			local at = rec.root.Position + Vector3.new(math.random(-14, 14), 0, math.random(-14, 14))
			local g = Vector3.new(at.X, room.c.Y + 0.2, at.Z)
			local pud = part(inst.folder, { Name = "BlackVomit", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, 8, 8), CFrame = CFrame.new(g) * CFrame.Angles(0, 0, math.pi / 2), Color = BLACK, Material = Enum.Material.Glass, Transparency = 0.1, CanCollide = false, CanQuery = false })
			table.insert(puddles, pud)
			table.insert(inst.hazards, { pos = g, r = 4, spike = true })
			noteTo(who, "궤에엑")
		end
		if phase == 1 and frac < 0.5 then
			phase = 2
			local n = math.clamp(#puddles, 1, 8)
			noteTo(who, string.format("2페이즈 · 병사 %d", n))
			for _, pud in puddles do
				summon(inst, rec, "BalantisSoldier", 1, 2)
				local _ = pud
			end
			for _, pud in puddles do
				pud:Destroy()
			end
			table.clear(puddles)
			rec.def.atk *= 1 + 0.05 * n
		end
		if phase == 2 and frac < 0.25 then
			phase = 3
			rec.def.onlyElement = nil
			rec.def.elemMult = { fire = 0 }
			rec.takenMult = 1.5
			nextFlame = now + 1
			noteTo(who, "3페이즈 · 화염 면역 · 모든 내성 하락")
		end
		if phase == 3 and now >= nextFlame then -- 흑색 불꽃
			nextFlame = now + 7
			strike(rec, room, rec.root.Position, 16, 1.4, RGB(60, 20, 60), 1.2, { magic = true, element = "dark" })
			for _ = 1, 3 do
				local tr = randomTarget(who)
				if tr then
					strike(rec, room, tr.Position, 6, 1.1, RGB(60, 20, 60), 1.4, { magic = true, element = "dark" })
				end
			end
		end
	end)
end

-- 가챠본(변종 수호자, 설계): 뼈 무더기에서 해골을 쏟아 내고, 50%에서 뼈 폭풍
GUARD.Gachabon = function(inst, room, rec)
	local BONE = RGB(220, 210, 190)
	local nextCall, nextStorm = os.clock() + 6, math.huge
	run(inst, room, rec, function(now, who, frac)
		if now >= nextCall then
			nextCall = now + 14
			summon(inst, rec, "BalantisSoldier", 3, 10)
		end
		if frac <= 0.5 and nextStorm == math.huge then
			nextStorm = now
			noteTo(who, "뼈 폭풍")
		end
		if now >= nextStorm and not rec.attacking then
			nextStorm = now + 9
			strike(rec, room, rec.root.Position, 15, 1.3, BONE, 1.2, { knock = 10 })
		end
	end)
end

---------------------------------------------------------------- 특수 규칙: 백색신전 「신전의 저주」 · 저주 효과들(전투 수치)
local templeCurse: { [Player]: number } = {}
table.insert(RiftService.roomListeners, function(inst, room)
	if not inst.def.temple then
		return
	end
	inst.templeStacks = (inst.templeStacks or 0) + 1
	local who = playersIn(inst)
	noteTo(who, string.format("신전의 저주 %d · 다음 방 몬스터 강화", inst.templeStacks))
	local okCS, CS = pcall(require, script.Parent.CurseService)
	for _, p in who do
		templeCurse[p] = inst.templeStacks
		pcall(CombatService.refreshStats, p, false)
		if okCS then -- 저주 흔적(12-10): 신전의 저주가 쌓일 때마다
			CS.add(p, "신전의 저주", "Temple" .. tostring(inst) .. ":" .. inst.templeStacks)
		end
	end
	local _ = room
end)
table.insert(RiftService.spawnListeners, function(inst, rec)
	local n = inst.templeStacks or 0
	if inst.def.temple and n > 0 then -- 다음 스테이지 몬스터에 영구 버프(원작) → 깬 방마다 체력·공격 +10%(설계)
		local d = table.clone(rec.def)
		local m = 1 + Rifts.TEMPLE.buff * n
		d.hp = math.floor(d.hp * m)
		d.atk *= m
		rec.def = d
		setHp(rec, d.hp)
	end
end)

table.insert(CombatService.statOverrides, function(player: Player, s)
	local now = os.clock()
	if (grudge[player] or 0) > now then -- [원한]: 치유·재생 대폭 감소(원작)
		s.restoreMult = (s.restoreMult or 1) * 0.3
		s.regenCombat = (s.regenCombat or 0) * 0.3
		s.regenIdle = (s.regenIdle or 0) * 0.3
	end
	local n = templeCurse[player]
	if n and n > 0 then
		s.atk *= math.max(0.5, 1 - Rifts.TEMPLE.curse * n)
		s.passives.dmgTakenRed = (s.passives.dmgTakenRed or 0) - Rifts.TEMPLE.curse * n
	end
	if dreamOf[player] == "WRAITH" then -- 원귀의 협곡: 모든 치유·재생 봉인(원작)
		s.restoreMult = 0
		s.regenCombat = 0
		s.regenIdle = 0
	end
end)

---------------------------------------------------------------- 감시: 균열 밖으로 나가면 저주가 풀린다 · 영혼의 요새 마력포
function G.start()
	task.spawn(function()
		while true do
			task.wait(0.5)
			local ok, err = pcall(function()
				local now = os.clock()
				for p, untilT in grudge do
					if not p.Parent or untilT < now then
						grudge[p] = nil
						if p.Parent then
							pcall(CombatService.refreshStats, p, false)
						end
					end
				end
				for p in templeCurse do
					local inst = p.Parent and U.where(p)
					if not inst or not inst.def.temple then
						templeCurse[p] = nil
						if p.Parent then
							pcall(CombatService.refreshStats, p, false)
						end
					end
				end
				for p, b in ashBrand do
					if not p.Parent or b.untilT < now then
						ashBrand[p] = nil
					end
				end
				local seen = {}
				for _, p in Players:GetPlayers() do
					local inst = U.where(p)
					if inst and inst.def.soulFort and not seen[inst] then
						seen[inst] = true
						soulFortTick(inst)
					end
				end
			end)
			if not ok then
				warn("[RiftGuardians] 오류:", err)
			end
		end
	end)
	Players.PlayerRemoving:Connect(function(p)
		grudge[p], templeCurse[p], ashBrand[p], dreamOf[p] = nil, nil, nil, nil
	end)
end

return G
