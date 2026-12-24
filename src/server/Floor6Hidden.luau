-- 6층 히든 필드 「아틀란테」(지저섬) — 원작 근거·설계 구분은 Config/Floor6.luau (DEEP 머리말). 12-03 형태만
--   그랜드록 둘레 붉은 바위섬 셋(봉인 깨기 → 해저 수호병 무리 → 해금) → 셋 다 해금되면 그랜드록에 「잠수」 소용돌이
--   → 물에 잠긴 유적지(빛나는 기둥, 피라미드 사원, 꼭대기 방의 포탈) → 아틀란테([과호흡]·[도전자], 거대한 기둥 원, 푸른 알 업적)
--   12-03 저녁: 알에 다가서면 심해 거인(레이드, 심장 약점·[생명의 근원]·[칼날 급류]) + 나가쿨로스·리우모비딕(설계)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Floor6 = require(ReplicatedStorage.Shared.Config.Floor6)
local Monsters = require(ReplicatedStorage.Shared.Config.Monsters)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local MonsterService = require(script.Parent.MonsterService)
local CombatService = require(script.Parent.CombatService)
local AchievementService = require(script.Parent.AchievementService)
local DungeonRun = require(script.Parent.DungeonRunService)
local SolidGround = require(script.Parent.SolidGround)
local Gen5 = require(script.Parent.Floor5Generator)

local Hidden = {}
local F6 = nil :: any
local part = Gen5.part
local D = Floor6.DEEP
local deep = nil :: any -- 지금 만들어진 것들
local generation = 0

local function rootOf(player: Player): BasePart?
	local ch = player.Character
	return ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function flat(a: Vector3, b: Vector3): number
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end

local function glow(parent: Instance, color: Color3, range: number, brightness: number)
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = range
	l.Brightness = brightness
	l.Shadows = false
	l.Parent = parent
end

local function noteNear(center: Vector3, r: number, text: string)
	for _, p in Players:GetPlayers() do
		local rr = rootOf(p)
		if rr and flat(rr.Position, center) <= r then
			Remotes.CombatEvent:FireClient(p, { t = "note", text = text })
			Remotes.CombatEvent:FireClient(p, { t = "shake", power = 0.3, dur = 1.2 })
		end
	end
end

local function spawnGroup(ids: { string }, center: Vector3, spread: number, onWiped: (() -> ())?)
	local entries = {}
	for _, id in ids do
		local a = math.random() * math.pi * 2
		local d = math.random(1, spread)
		table.insert(entries, { id = id, pos = center + Vector3.new(math.cos(a) * d, 3, math.sin(a) * d) })
	end
	return MonsterService.spawnMixed(entries, onWiped, { noNav = true })
end

local function rollPack(comp): { string }
	local ids = {}
	for id, range in comp do
		if Monsters.list[id] then
			for _ = 1, math.random(range[1], range[2]) do
				table.insert(ids, id)
			end
		end
	end
	return ids
end

---------------------------------------------------------------- 그랜드록: 붉은 바위섬 셋 + 잠수 소용돌이
local function openDive()
	if deep.diveOpen then
		return
	end
	deep.diveOpen = true
	deep.vortex.Transparency = 0.25
	deep.divePrompt.Enabled = true
	noteNear(deep.grand, 600, "지저섬이 드러났다")
end

local function buildRocks(folder: Instance, rng: Random)
	local gc = Floor6.ORIGIN + Floor6.ISLANDS.GRANDROCK.pos
	local gr = Floor6.ISLANDS.GRANDROCK.r
	deep.grand = gc
	deep.rocks = {}
	local base = rng:NextNumber(0, math.pi * 2)
	for i = 1, D.ROCKS do
		local a = base + (i - 1) / D.ROCKS * math.pi * 2 + rng:NextNumber(-0.4, 0.4) -- 미궁이 열릴 때마다 랜덤(원작)
		local dist = rng:NextNumber(D.ROCK_SPREAD[1], D.ROCK_SPREAD[2])
		local dir = Vector3.new(math.cos(a), 0, math.sin(a))
		local c = gc + dir * dist
		part(folder, { Name = "RedRock", Shape = Enum.PartType.Cylinder, Size = Vector3.new(8, D.ROCK_R * 2, D.ROCK_R * 2), CFrame = CFrame.new(c + Vector3.new(0, -1, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color = Color3.fromRGB(150, 50, 40), Material = Enum.Material.Slate })
		for _ = 1, 4 do
			local b = rng:NextNumber(0, math.pi * 2)
			part(folder, { Name = "Spire", Size = Vector3.new(6, rng:NextNumber(10, 22), 6), CFrame = CFrame.new(c + Vector3.new(math.cos(b), 0, math.sin(b)) * rng:NextNumber(14, D.ROCK_R - 6) + Vector3.new(0, 6, 0)) * CFrame.Angles(0, b, rng:NextNumber(-0.2, 0.2)), Color = Color3.fromRGB(130, 44, 36), Material = Enum.Material.Slate })
		end
		-- 그랜드록에서 이어지는 암초 길(형태만)
		local from = gc + dir * (gr - 6)
		local to = c - dir * (D.ROCK_R - 4)
		local mid = (from + to) / 2
		part(folder, { Name = "Reef", Size = Vector3.new(10, 2, (to - from).Magnitude), CFrame = CFrame.lookAt(mid + Vector3.new(0, 1.2, 0), to + Vector3.new(0, 1.2, 0)), Color = Color3.fromRGB(90, 84, 80), Material = Enum.Material.Slate })
		local seal = part(folder, { Name = "Seal", Size = Vector3.new(5, 9, 1.4), CFrame = CFrame.new(c + Vector3.new(0, 7.5, 0)), Color = Color3.fromRGB(70, 30, 26), Material = Enum.Material.Slate })
		local rune = part(folder, { Name = "Rune", Size = Vector3.new(3.4, 6, 0.2), CFrame = seal.CFrame * CFrame.new(0, 0.3, -0.8), Color = Color3.fromRGB(255, 70, 50), Material = Enum.Material.Neon, Transparency = 0.2, CanCollide = false, CanQuery = false })
		local rock = { c = c, seal = seal, rune = rune, state = "sealed" }
		local pr = F6.prompt(seal, "봉인 깨기", "붉은 바위섬", 1)
		pr.Triggered:Connect(function()
			if rock.state ~= "sealed" then
				return
			end
			rock.state = "fighting"
			pr.Enabled = false
			noteNear(c, 120, "봉인이 깨졌다")
			local gen = generation
			spawnGroup({ "SeabedGuard", "SeabedGuard", "SeabedGuard" }, c, 12, function()
				if gen ~= generation then
					return
				end
				rock.state = "done"
				rune.Color = Color3.fromRGB(90, 200, 255)
				noteNear(c, 120, "해금")
				local all = true
				for _, r in deep.rocks do
					if r.state ~= "done" then
						all = false
					end
				end
				if all then
					openDive()
				end
			end)
		end)
		table.insert(deep.rocks, rock)
	end
	-- 잠수 소용돌이(셋 다 해금되면)
	local vortex = part(folder, { Name = "DiveVortex", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1, 22, 22), CFrame = CFrame.new(gc + Vector3.new(0, 3.2, 30)) * CFrame.Angles(0, 0, math.pi / 2), Color = Color3.fromRGB(60, 200, 230), Material = Enum.Material.Neon, Transparency = 1, CanCollide = false })
	local dp = F6.prompt(vortex, "잠수", "지저섬", 1.5)
	dp.Enabled = false
	dp.Triggered:Connect(function(player)
		F6.teleport(player, deep.ruinsIn)
	end)
	deep.vortex = vortex
	deep.divePrompt = dp
end

---------------------------------------------------------------- 물에 잠긴 유적지: 빛나는 기둥 · 피라미드 사원 · 꼭대기 포탈
local function buildRuins(folder: Instance, rng: Random)
	local c = D.RUINS
	part(folder, { Name = "RuinFloor", Size = Vector3.new(420, 4, 420), CFrame = CFrame.new(c + Vector3.new(0, -2, 0)), Color = Color3.fromRGB(46, 70, 80), Material = Enum.Material.Slate })
	SolidGround.rect(folder, c, 207, 207, c.Y - 4, c.Y + 90)
	for _ = 1, 26 do -- 부식되고 파괴된 기둥, 들어서면 빛을 뿜는다(원작)
		local a = rng:NextNumber(0, math.pi * 2)
		local d = rng:NextNumber(60, 190)
		local h = rng:NextNumber(10, 34)
		local p = c + Vector3.new(math.cos(a) * d, h / 2, math.sin(a) * d)
		local col = part(folder, { Name = "RuinPillar", Size = Vector3.new(5, h, 5), CFrame = CFrame.new(p) * CFrame.Angles(rng:NextNumber(-0.15, 0.15), rng:NextNumber(0, 3), rng:NextNumber(-0.15, 0.15)), Color = Color3.fromRGB(80, 110, 116), Material = Enum.Material.Slate })
		local cap = part(folder, { Name = "Glow", Size = Vector3.new(5.4, 1, 5.4), CFrame = col.CFrame * CFrame.new(0, h / 2 + 0.5, 0), Color = Color3.fromRGB(120, 230, 255), Material = Enum.Material.Neon, CanCollide = false, CanQuery = false })
		if rng:NextNumber() < 0.4 then
			glow(cap, Color3.fromRGB(120, 220, 255), 30, 1.2)
		end
	end
	-- 피라미드 사원(5단) + 꼭대기 좁은 방의 포탈
	local tiers = 5
	for k = 0, tiers - 1 do
		local w = 90 - k * 16
		part(folder, { Name = "Temple", Size = Vector3.new(w, 8, w), CFrame = CFrame.new(c + Vector3.new(0, 4 + k * 8, 0)), Color = Color3.fromRGB(70, 96, 100), Material = Enum.Material.Slate })
		-- 남쪽 계단
		part(folder, { Name = "Stair", Size = Vector3.new(12, 8, 10), CFrame = CFrame.new(c + Vector3.new(0, 0 + k * 8, w / 2 + 4)) * CFrame.Angles(math.rad(-38), 0, 0), Color = Color3.fromRGB(86, 110, 112), Material = Enum.Material.Slate })
	end
	local top = c + Vector3.new(0, tiers * 8, 0)
	part(folder, { Name = "RoomWallN", Size = Vector3.new(20, 10, 1.5), CFrame = CFrame.new(top + Vector3.new(0, 5, -10)), Color = Color3.fromRGB(60, 84, 90), Material = Enum.Material.Slate })
	part(folder, { Name = "RoomWallE", Size = Vector3.new(1.5, 10, 20), CFrame = CFrame.new(top + Vector3.new(10, 5, 0)), Color = Color3.fromRGB(60, 84, 90), Material = Enum.Material.Slate })
	part(folder, { Name = "RoomWallW", Size = Vector3.new(1.5, 10, 20), CFrame = CFrame.new(top + Vector3.new(-10, 5, 0)), Color = Color3.fromRGB(60, 84, 90), Material = Enum.Material.Slate })
	part(folder, { Name = "RoomRoof", Size = Vector3.new(22, 1.5, 22), CFrame = CFrame.new(top + Vector3.new(0, 10.5, 0)), Color = Color3.fromRGB(60, 84, 90), Material = Enum.Material.Slate })
	local portal = part(folder, { Name = "AtlantePortal", Shape = Enum.PartType.Ball, Size = Vector3.new(6, 6, 6), CFrame = CFrame.new(top + Vector3.new(0, 4, -4)), Color = Color3.fromRGB(80, 200, 255), Material = Enum.Material.Neon, Transparency = 0.15, CanCollide = false })
	glow(portal, Color3.fromRGB(80, 200, 255), 24, 1.6)
	local pp = F6.prompt(portal, "들어가기", "아틀란테", 0.6)
	pp.Triggered:Connect(function(player)
		F6.teleport(player, deep.atlanteIn)
		Remotes.CombatEvent:FireClient(player, { t = "note", text = "아틀란테에 입장했다" }) -- 원작: 입장 메시지 로그
	end)
	-- 수면으로(그랜드록)
	local up = part(folder, { Name = "Surface", Shape = Enum.PartType.Ball, Size = Vector3.new(5, 5, 5), CFrame = CFrame.new(c + Vector3.new(0, 4, 180)), Color = Color3.fromRGB(200, 240, 255), Material = Enum.Material.Neon, Transparency = 0.2, CanCollide = false })
	local upPr = F6.prompt(up, "수면으로", "그랜드록", 0.6)
	upPr.Triggered:Connect(function(player)
		F6.teleport(player, CFrame.new(deep.grand + Vector3.new(0, 6, 50)))
	end)
	DungeonRun.addWaitPrompt(up)
	deep.ruinsIn = CFrame.lookAt(c + Vector3.new(0, 4, 170), c + Vector3.new(0, 4, 0))
end

---------------------------------------------------------------- 아틀란테
local function buildAtlante(folder: Instance, rng: Random, gen: number)
	local c = D.ATLANTE
	part(folder, { Name = "AtlanteFloor", Shape = Enum.PartType.Cylinder, Size = Vector3.new(4, D.ATLANTE_R * 2, D.ATLANTE_R * 2), CFrame = CFrame.new(c + Vector3.new(0, -2, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color = Color3.fromRGB(40, 60, 76), Material = Enum.Material.Slate })
	SolidGround.ring(folder, c, D.ATLANTE_R - 2, c.Y - 4, c.Y + 120)
	-- 가장자리 벽(형태만)
	for k = 0, 35 do
		local a = k / 36 * math.pi * 2
		local p = c + Vector3.new(math.cos(a), 0, math.sin(a)) * (D.ATLANTE_R + 4)
		part(folder, { Name = "Edge", Size = Vector3.new(4, 40, D.ATLANTE_R * 2 * math.pi / 36 + 2), CFrame = CFrame.lookAt(p + Vector3.new(0, 18, 0), c + Vector3.new(0, 18, 0)) * CFrame.Angles(0, math.pi / 2, 0), Color = Color3.fromRGB(20, 50, 70), Material = Enum.Material.Glass, Transparency = 0.6, CanQuery = false })
	end
	-- 수십 층 빌딩만 한 기둥의 원(원작)
	for k = 0, 11 do
		local a = k / 12 * math.pi * 2
		local p = c + Vector3.new(math.cos(a), 0, math.sin(a)) * D.RING_R
		local col = part(folder, { Name = "GiantPillar", Size = Vector3.new(14, 170, 14), CFrame = CFrame.new(p + Vector3.new(0, 85, 0)), Color = Color3.fromRGB(70, 96, 110), Material = Enum.Material.Slate })
		local band = part(folder, { Name = "Band", Size = Vector3.new(14.6, 3, 14.6), CFrame = col.CFrame * CFrame.new(0, -40, 0), Color = Color3.fromRGB(110, 220, 255), Material = Enum.Material.Neon, CanCollide = false, CanQuery = false })
		if k % 3 == 0 then
			glow(band, Color3.fromRGB(110, 220, 255), 50, 1.4)
		end
	end
	-- 거대한 푸른 알(원작)
	local egg = part(folder, { Name = "BlueEgg", Shape = Enum.PartType.Ball, Size = Vector3.new(26, 26, 26), CFrame = CFrame.new(c + Vector3.new(0, 16, 0)), Color = Color3.fromRGB(70, 150, 255), Material = Enum.Material.Neon, Transparency = 0.1 })
	glow(egg, Color3.fromRGB(80, 160, 255), 60, 2)
	-- 소용돌이(기둥 안에 들어가면 돌아갈 길을 막는다 — 원작)
	deep.whirl = {}
	for k = 0, 23 do
		local a = k / 24 * math.pi * 2
		local p = c + Vector3.new(math.cos(a), 0, math.sin(a)) * (D.RING_R + 10)
		local w = part(folder, { Name = "Whirl", Size = Vector3.new(3, 26, D.RING_R * 2 * math.pi / 24 + 6), CFrame = CFrame.lookAt(p + Vector3.new(0, 12, 0), c + Vector3.new(0, 12, 0)) * CFrame.Angles(0, math.pi / 2, 0), Color = Color3.fromRGB(120, 220, 240), Material = Enum.Material.Glass, Transparency = 1, CanCollide = false, CanQuery = false })
		table.insert(deep.whirl, w)
	end
	-- 입구(돌아가기)
	local back = part(folder, { Name = "BackPortal", Shape = Enum.PartType.Ball, Size = Vector3.new(6, 6, 6), CFrame = CFrame.new(c + Vector3.new(0, 4, D.ATLANTE_R - 20)), Color = Color3.fromRGB(200, 240, 255), Material = Enum.Material.Neon, Transparency = 0.2, CanCollide = false })
	local bp = F6.prompt(back, "돌아가기", "물에 잠긴 유적지", 0.6)
	bp.Triggered:Connect(function(player)
		F6.teleport(player, deep.ruinsIn)
	end)
	DungeonRun.addWaitPrompt(back)
	deep.atlanteIn = CFrame.lookAt(c + Vector3.new(0, 4, D.ATLANTE_R - 34), c + Vector3.new(0, 4, 0))

	-- 몬스터: 무리 · 해신석(타워) · 머멀 제사장
	local function pack(spot: Vector3)
		spawnGroup(rollPack(D.PACKS[math.random(1, #D.PACKS)]), spot, 7, function()
			task.delay(D.RESPAWN, function()
				if gen == generation then
					pack(spot)
				end
			end)
		end)
	end
	for _ = 1, D.PACK_SPOTS do
		local a = rng:NextNumber(0, math.pi * 2)
		pack(c + Vector3.new(math.cos(a), 0, math.sin(a)) * rng:NextNumber(110, D.ATLANTE_R - 40))
	end
	for k = 1, D.TOWERS do
		local a = (k - 0.5) / D.TOWERS * math.pi * 2
		local spot = c + Vector3.new(math.cos(a), 3, math.sin(a)) * 150
		local function tower()
			local rec = MonsterService.spawn("SeaGodStone", spot, false)
			if rec then
				rec.nav = false
				deep.towers[rec] = function()
					task.delay(D.RESPAWN, function()
						if gen == generation then
							tower()
						end
					end)
				end
			end
		end
		tower()
	end
	local function priest()
		local rec = MonsterService.spawn("MermalPriest", c + Vector3.new(0, 3, D.RING_R + 40), false)
		if rec then
			rec.nav = false
			deep.towers[rec] = function()
				task.delay(D.BOSS_RESPAWN, function()
					if gen == generation then
						priest()
					end
				end)
			end
		end
	end
	priest()
	-- 나가쿨로스(사원 앞)·리우모비딕(바깥 고리) — 원작 이름만, 패턴 설계
	local function boss(id: string, at: Vector3)
		local rec = MonsterService.spawn(id, at, false)
		if rec then
			rec.nav = false
			rec.home = at
			deep.towers[rec] = function()
				task.delay(D.BOSS_RESPAWN, function()
					if gen == generation then
						boss(id, at)
					end
				end)
			end
			if id == "RiuMobydick" then
				task.spawn(Hidden.startMoby, rec, gen)
			end
		end
	end
	boss("NagaColossus", c + D.NAGA_AT)
	boss("RiuMobydick", c + D.MOBY_AT)
	deep.giantReady = 0
end

---------------------------------------------------------------- 심해 거인(원작 3등급) — 알에 다가서면 깨어난다
local function nearPlayers(pos: Vector3, r: number): { Player }
	local out = {}
	for _, p in Players:GetPlayers() do
		local pr = rootOf(p)
		if pr and flat(pr.Position, pos) <= r and math.abs(pr.Position.Y - pos.Y) < 40 then
			table.insert(out, p)
		end
	end
	return out
end
local function setHp(rec, hp: number)
	rec.hp = math.clamp(hp, 1, rec.def.hp)
	rec.hum.Health = rec.hp
	rec.fill.Size = UDim2.fromScale(math.clamp(rec.hp / rec.def.hp, 0, 1), 1)
	rec.model:SetAttribute("Hp", rec.hp)
end
local WATERC = Color3.fromRGB(90, 170, 255)

-- 리우모비딕(설계): 가끔 몸 둘레로 물기둥을 터뜨려 띄운다
function Hidden.startMoby(rec, gen: number)
	local nextSpout = os.clock() + 8
	while not rec.dead and gen == generation do
		task.wait(0.25)
		local now = os.clock()
		if now >= nextSpout and not rec.attacking and #nearPlayers(rec.root.Position, 40) > 0 then
			nextSpout = now + 14
			rec.attacking = true
			rec.hum:MoveTo(rec.root.Position)
			local at = rec.root.Position
			Remotes.CombatEvent:FireAllClients({ t = "zone", pos = at - Vector3.new(0, 2, 0), r = 14, color = WATERC, hold = 1.2, dur = 0.2 })
			task.delay(1.2, function()
				rec.attacking = false
				if rec.dead then
					return
				end
				Remotes.CombatEvent:FireAllClients({ t = "burst", pos = at, r = 14, color = WATERC, dur = 0.6 })
				for _, p in nearPlayers(at, 14) do
					CombatService.damagePlayer(p, rec.def.atk * 1.5, at, { source = rec, magic = true, element = "water" })
					MonsterService.statusPlayer(p, { stun = 0.8 })
				end
			end)
		end
	end
end

local function startGiant(rec, heart, gen: number)
	local heals = { 0.6, 0.3 }
	local healIdx = 1
	local nextBlade = os.clock() + 8
	local broken = false
	local function note(text: string)
		for _, p in nearPlayers(rec.root.Position, 120) do
			Remotes.CombatEvent:FireClient(p, { t = "note", text = text })
		end
	end
	while not rec.dead and gen == generation do
		task.wait(0.25)
		local now = os.clock()
		if heart and not heart.dead then -- 심장이 가슴 앞에 붙어 따라다닌다
			heart.model:PivotTo(rec.root.CFrame * CFrame.new(0, 2, -(rec.def.radius + 1.5)))
		elseif not broken then
			broken = true
			rec.vuln = { untilT = math.huge, v = 0.5 }
			note("심장 파괴 · 생명의 근원 봉인")
			Remotes.CombatEvent:FireAllClients({ t = "burst", pos = rec.root.Position, r = 10, color = WATERC, dur = 0.7 })
		end
		local frac = rec.hp / rec.def.hp
		if healIdx <= #heals and frac <= heals[healIdx] then -- [생명의 근원](원작): 심장의 생명력으로 회복, 그만큼 심장 방어도가 낮아진다
			healIdx += 1
			if not broken then
				setHp(rec, rec.hp + rec.def.hp * 0.12)
				heart.vuln = { untilT = now + 12, v = 2.0 }
				note("생명의 근원 · 심장이 드러났다")
				Remotes.CombatEvent:FireAllClients({ t = "burst", pos = heart.root.Position, r = 5, color = Color3.fromRGB(150, 230, 255), dur = 0.6 })
			end
		end
		local who = nearPlayers(rec.root.Position, 80)
		if #who > 0 and now >= nextBlade and not rec.attacking then -- [칼날 급류](원작): 날카로운 궤적의 물길이 직선으로 날아든다
			nextBlade = now + 12
			local tr = rootOf(who[math.random(#who)])
			if tr then
				rec.attacking = true
				rec.hum:MoveTo(rec.root.Position)
				local c = rec.root.Position
				local look = Vector3.new(tr.Position.X - c.X, 0, tr.Position.Z - c.Z)
				look = if look.Magnitude > 0.1 then look.Unit else Vector3.new(0, 0, -1)
				local lines = {}
				for k = -2, 2 do
					local dir = CFrame.Angles(0, math.rad(k * 11), 0) * look
					for dist = 8, 64, 8 do
						local g = c + dir * dist
						table.insert(lines, g)
						Remotes.CombatEvent:FireAllClients({ t = "zone", pos = Vector3.new(g.X, D.ATLANTE.Y + 0.3, g.Z), r = 3.5, color = WATERC, hold = 1.2, dur = 0.15 })
					end
				end
				note("칼날 급류")
				task.delay(1.2, function()
					rec.attacking = false
					if rec.dead then
						return
					end
					local hitSet = {}
					for _, g in lines do
						for _, p in nearPlayers(g, 3.5) do
							if not hitSet[p] then
								hitSet[p] = true
								CombatService.damagePlayer(p, rec.def.atk * 1.6, c, { source = rec, magic = true, element = "water" })
							end
						end
					end
				end)
			end
		end
	end
	if heart and not heart.dead then
		MonsterService.remove(heart)
	end
end

local function spawnGiant()
	local at = D.ATLANTE + D.GIANT_AT
	local rec = MonsterService.spawn("DeepGiant", at, false)
	if not rec then
		return
	end
	rec.nav = false
	rec.home = at
	deep.giant = rec
	local heart = MonsterService.spawn("DeepGiantHeart", at + Vector3.new(0, 4, -6), false)
	noteNear(D.ATLANTE, D.ATLANTE_R, "심해 거인")
	task.spawn(startGiant, rec, heart, generation)
end
Hidden.spawnGiant = spawnGiant

-- 해신석·머멀 제사장 다시 나오기
table.insert(MonsterService.killListeners, function(rec)
	local fn = deep and deep.towers[rec]
	if fn then
		deep.towers[rec] = nil
		fn()
	end
	if deep and rec == deep.giant then -- 심해 거인이 쓰러지면 소용돌이가 잦아들고, 한참 뒤 다시 깨어날 수 있다
		deep.giant = nil
		deep.giantReady = os.clock() + D.BOSS_RESPAWN
		deep.whirlUntil = 0
	end
end)

---------------------------------------------------------------- 필드 효과: [과호흡] · [도전자] · 푸른 알 · 소용돌이
table.insert(CombatService.statOverrides, function(player: Player, s)
	if player:GetAttribute("Floor6Island") == "ATLANTE" then
		s.costMult = (s.costMult or 1) * D.BREATH_COST -- [과호흡]: 모든 자원 소모량 2배(원작)
	end
end)

local state: { [Player]: any } = {}

local function inCombat(player: Player): boolean
	for _, rec in MonsterService.active do
		if rec.target == player and not rec.dead then
			return true
		end
	end
	return false
end

local function setWhirl(on: boolean)
	for _, w in deep.whirl do
		w.Transparency = if on then 0.5 else 1
		w.CanCollide = on
	end
end

function Hidden.tick(now: number)
	if not deep then
		return
	end
	local anyInRing = false
	for _, player in Players:GetPlayers() do
		local st = state[player]
		if not st then
			st = {}
			state[player] = st
		end
		local r = rootOf(player)
		local where = r and Floor6.deepAt(r.Position)
		if where ~= "ATLANTE" or not r then
			st.anchor = nil
			if player:GetAttribute("Challenger") then
				player:SetAttribute("Challenger", nil)
			end
			continue
		end
		local d = flat(r.Position, D.ATLANTE)
		-- 푸른 알 목격(원작: 신화적인 발견 — 「신화의 일부를 목도」, 12-10 합침)
		if d <= D.EGG_SEE then
			AchievementService.myth(player, "egg")
		end
		-- 알에 다가서면 심해 거인(원작)
		if d <= D.GIANT_CALL and not deep.giant and now >= (deep.giantReady or 0) then
			spawnGiant()
		end
		if d <= D.RING_R then
			anyInRing = true
		end
		-- [도전자]: 전투가 벌어지면 도주할 수 없다(원작) — 싸우는 동안 처음 자리에서 멀어지면 끌려온다
		if inCombat(player) then
			if not st.anchor then
				st.anchor = r.Position
				player:SetAttribute("Challenger", true)
				Remotes.CombatEvent:FireClient(player, { t = "note", text = "도전자" })
			elseif flat(r.Position, st.anchor) > D.CHALLENGER_LEASH then
				local dir = Vector3.new(r.Position.X - st.anchor.X, 0, r.Position.Z - st.anchor.Z).Unit
				local back = st.anchor + dir * (D.CHALLENGER_LEASH - 4)
				local ch = player.Character
				if ch then
					ch:PivotTo(CFrame.new(Vector3.new(back.X, r.Position.Y, back.Z)) * r.CFrame.Rotation)
				end
			end
		else
			st.anchor = nil
			if player:GetAttribute("Challenger") then
				player:SetAttribute("Challenger", nil)
			end
		end
	end
	-- 소용돌이: 누가 기둥 안에 들어가면 돌아갈 길을 막는다(원작). 심해 거인이 살아 있는 동안은 계속, 없으면 잠깐 뒤 잦아든다(설계)
	if deep.giant and not deep.giant.dead and deep.whirlOn then
		deep.whirlUntil = now + 1
	end
	if anyInRing and not deep.whirlOn and now >= (deep.whirlReady or 0) then
		deep.whirlOn = true
		deep.whirlUntil = now + D.WHIRL_TIME
		setWhirl(true)
		noteNear(D.ATLANTE, D.RING_R + 10, "소용돌이가 길을 막았다")
	elseif deep.whirlOn and now >= deep.whirlUntil then
		deep.whirlOn = false
		deep.whirlReady = now + 30
		setWhirl(false)
	end
end

---------------------------------------------------------------- 만들기
function Hidden.build(land, seed: number)
	generation += 1
	local gen = generation
	if deep and deep.folder then
		deep.folder:Destroy()
	end
	local rng = Random.new(seed + 7)
	local folder = Instance.new("Folder")
	folder.Name = "Floor6Deep"
	deep = { folder = folder, towers = {}, diveOpen = false }
	buildRocks(land.folder, rng)
	buildRuins(folder, rng)
	buildAtlante(folder, rng, gen)
	folder.Parent = Workspace
	local parts = 0
	for _, d in folder:GetDescendants() do
		if d:IsA("BasePart") then
			parts += 1
		end
	end
	print(string.format("[Floor6Deep] 붉은 바위섬 %d, 유적지·아틀란테 부품 %d", #deep.rocks, parts))
end

function Hidden.debugOpen() -- /f6 DEEP: 해금 건너뛰기
	if deep then
		for _, r in deep.rocks do
			r.state = "done"
			r.rune.Color = Color3.fromRGB(90, 200, 255)
		end
		openDive()
	end
end

function Hidden.places()
	return deep
end

function Hidden.init(Floor6Service)
	F6 = Floor6Service
	Floor6Service.hidden = Hidden
	Players.PlayerRemoving:Connect(function(p)
		state[p] = nil
	end)
end

return Hidden
