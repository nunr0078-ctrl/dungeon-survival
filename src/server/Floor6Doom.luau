-- 6층 해골섬 카타코마 → 히든 필드 「종말의 기억」 (원작 근거·설계 구분은 Config/Floor6.luau DOOM 머리말). 12-03 밤, 형태만
--   해골섬(그랜드록 해역) 「카타코마로 내려가기」 → 십자 회랑 지하 묘지, 가운데 보스방의 해골왕(3등급 레이드)
--   해골왕 [광역 저주]·회랑 끝 「저주받은 관」으로 저주 넷 → 넷을 다 지닌 사람이 곁에 있을 때 해골왕이 쓰러지면 정해진 회랑 끝에 포탈(90초)
--   종말의 기억: 불타는 섬 넷과 용암 바다, [화염] 지속 피해 + [시한부] 12분, 잡몹이 「되돌린 시간」을 떨군다, 한 판에 한 번
--   아르타 섬 제단에 피를 바치면 아르타 비밀기지([영혼 봉인]) → 아르타와 말하면 스닉투라 레이드 → 잡으면 중앙 섬의 봉인이 풀리고,
--   섬의 마물을 잡을수록 짐승의 권능이 약해진다 → 중앙 섬 한가운데에서 짐승(무등급) — [최후의 날]: 운석·벼락이 섬에 쏟아진다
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

local Doom = {}
local F6 = nil :: any
local part = Gen5.part
local M = Floor6.DOOM
local land = nil :: any
local generation = 0

local LAVA = Color3.fromRGB(255, 110, 40)
local ASHG = Color3.fromRGB(52, 44, 40)
local BONE = Color3.fromRGB(206, 198, 176)
local CURSEC = Color3.fromRGB(120, 70, 150)
local SNAKE = Color3.fromRGB(110, 220, 90)

---------------------------------------------------------------- 도우미
local function rootOf(player: Player): BasePart?
	local ch = player.Character
	return ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function humOf(player: Player): Humanoid?
	local ch = player.Character
	return ch and ch:FindFirstChildOfClass("Humanoid")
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

local function note(p: Player, text: string)
	Remotes.CombatEvent:FireClient(p, { t = "note", text = text })
end

local function fxAll(ev)
	Remotes.CombatEvent:FireAllClients(ev)
end

local function whereOf(p: Player): string?
	return p:GetAttribute("Floor6Island")
end

-- 이 구역(CATACOMB · DOOM · ARTA_BASE)에 있는 사람들
local function playersIn(...: string): { Player }
	local want = { ... }
	local out = {}
	for _, p in Players:GetPlayers() do
		local w = whereOf(p)
		if w and table.find(want, w) and rootOf(p) then
			table.insert(out, p)
		end
	end
	return out
end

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

local function isleCenter(id: string): Vector3
	return M.SEA + M.ISLES[id].pos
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

---------------------------------------------------------------- 저주(해골왕 [광역 저주] · 저주받은 관)
local curses: { [Player]: { [string]: number } } = {}

local function curseCount(p: Player): number
	local c = curses[p]
	local n = 0
	if c then
		local now = os.clock()
		for _, untilT in c do
			if untilT > now then
				n += 1
			end
		end
	end
	return n
end

local function addCurse(p: Player, kind: string)
	curses[p] = curses[p] or {}
	local had = (curses[p][kind] or 0) > os.clock()
	curses[p][kind] = os.clock() + M.CURSE_TIME
	if not had then
		note(p, M.CURSES[kind].note)
		pcall(CombatService.refreshStats, p, false)
		local ok, CS = pcall(require, script.Parent.CurseService) -- 저주 흔적(12-10): 종류마다 10분에 한 번
		if ok then
			CS.add(p, M.CURSES[kind].name, "Skull" .. kind)
		end
	end
	p:SetAttribute("Curses", curseCount(p))
end

local function randomCurse(p: Player)
	local missing = {}
	local c = curses[p] or {}
	for _, k in M.CURSE_ORDER do
		if (c[k] or 0) <= os.clock() then
			table.insert(missing, k)
		end
	end
	if #missing > 0 then
		addCurse(p, missing[math.random(#missing)])
	end
end

table.insert(CombatService.statOverrides, function(player: Player, s)
	local c = curses[player]
	if c then
		local now = os.clock()
		if (c.WEAK or 0) > now then
			s.atk *= 0.85
		end
		if (c.SLOW or 0) > now then
			s.moveSpeed *= 0.85
		end
		if (c.FRAIL or 0) > now then
			s.passives.dmgTakenRed = (s.passives.dmgTakenRed or 0) - 0.15
		end
		if (c.DRAIN or 0) > now then
			s.costMult = (s.costMult or 1) * 1.5
		end
	end
	-- [영혼 봉인](원작: 영혼력이 거의 봉인된다 — 탐험가도 야차룰로 싸운다)
	if player:GetAttribute("Floor6Island") == "ARTA_BASE" then
		s.soulMax *= M.SOUL_SEAL
		s.soulRegen = (s.soulRegen or 0) * M.SOUL_SEAL
	end
end)

---------------------------------------------------------------- 해골섬 입구 + 카타코마
local function buildSkullIsland(folder: Instance)
	local c = Floor6.ORIGIN + Floor6.ISLANDS.SKULL.pos
	-- 섬 한가운데 해골 모양 바위(형태만)
	local skull = part(folder, { Name = "SkullRock", Shape = Enum.PartType.Ball, Size = Vector3.new(30, 30, 30), CFrame = CFrame.new(c + Vector3.new(0, 10, -10)), Color = BONE, Material = Enum.Material.Slate })
	for _, sx in { -6, 6 } do
		local eye = part(folder, { Name = "Eye", Shape = Enum.PartType.Ball, Size = Vector3.new(6, 6, 6), CFrame = skull.CFrame * CFrame.new(sx, 3, 12.5), Color = Color3.fromRGB(20, 18, 18), Material = Enum.Material.Slate })
		glow(eye, Color3.fromRGB(255, 80, 60), 12, 1)
	end
	local door = part(folder, { Name = "CataDoor", Size = Vector3.new(9, 9, 1), CFrame = skull.CFrame * CFrame.new(0, -9, 14.6), Color = Color3.fromRGB(14, 12, 12), Material = Enum.Material.Slate })
	local pr = F6.prompt(door, "카타코마로 내려가기", "해골섬", 0.6)
	pr.Triggered:Connect(function(p)
		if land then
			F6.teleport(p, land.cataEntry)
		end
	end)
	DungeonRun.addWaitPrompt(door)
	land.skullDoor = CFrame.lookAt(door.Position + door.CFrame.LookVector * 8 + Vector3.new(0, -1, 0), door.Position + door.CFrame.LookVector * 20 + Vector3.new(0, -1, 0))
end

local ARMS = { N = Vector3.new(0, 0, -1), S = Vector3.new(0, 0, 1), E = Vector3.new(1, 0, 0), W = Vector3.new(-1, 0, 0) }
local ARM_CURSE = { N = "WEAK", E = "SLOW", W = "FRAIL", S = "DRAIN" }

local function buildCatacomb(folder: Instance, rng: Random)
	local O = M.CATA
	local H, A, W = M.HALL, M.ARM, M.ARM_W
	local stone = Color3.fromRGB(70, 66, 62)
	local function slab(name: string, size: Vector3, cf: CFrame, color: Color3?)
		return part(folder, { Name = name, Size = size, CFrame = cf, Color = color or stone, Material = Enum.Material.Slate })
	end
	-- 보스방(바닥·천장·벽) — 회랑 넷이 나가는 자리만 벽을 비운다
	slab("HallFloor", Vector3.new(H * 2, 2, H * 2), CFrame.new(O + Vector3.new(0, -1, 0)), Color3.fromRGB(54, 50, 48))
	slab("HallRoof", Vector3.new(H * 2 + 4, 2, H * 2 + 4), CFrame.new(O + Vector3.new(0, 30, 0)))
	for key, dir in ARMS do
		local side = Vector3.new(dir.Z, 0, -dir.X)
		local seg = (H * 2 - W) / 2
		for _, s in { -1, 1 } do
			local mid = O + dir * H + side * s * (W / 2 + seg / 2) + Vector3.new(0, 15, 0)
			slab("HallWall", Vector3.new(if dir.X ~= 0 then 2 else seg, 30, if dir.X ~= 0 then seg else 2), CFrame.new(mid))
		end
		-- 회랑
		local armMid = O + dir * (H + A / 2)
		slab("ArmFloor", Vector3.new(if dir.X ~= 0 then A else W, 2, if dir.X ~= 0 then W else A), CFrame.new(armMid + Vector3.new(0, -1, 0)), Color3.fromRGB(58, 54, 50))
		slab("ArmRoof", Vector3.new(if dir.X ~= 0 then A else W + 4, 2, if dir.X ~= 0 then W + 4 else A), CFrame.new(armMid + Vector3.new(0, 16, 0)))
		for _, s in { -1, 1 } do
			slab("ArmWall", Vector3.new(if dir.X ~= 0 then A else 2, 16, if dir.X ~= 0 then 2 else A), CFrame.new(armMid + side * s * (W / 2 + 1) + Vector3.new(0, 8, 0)))
		end
		local endAt = O + dir * (H + A)
		slab("ArmEnd", Vector3.new(if dir.X ~= 0 then 2 else W + 4, 16, if dir.X ~= 0 then W + 4 else 2), CFrame.new(endAt + dir * 1 + Vector3.new(0, 8, 0)))
		-- 벽감에 놓인 해골(형태만)
		for k = 1, 6 do
			local along = O + dir * (H + 8 + k * (A - 16) / 6)
			local sgn = if k % 2 == 0 then 1 else -1
			slab("Bones", Vector3.new(2.2, 1.6, 2.2), CFrame.new(along + side * sgn * (W / 2 - 0.4) + Vector3.new(0, rng:NextNumber(2, 9), 0)), BONE)
		end
		local torch = slab("Torch", Vector3.new(0.6, 3, 0.6), CFrame.new(O + dir * (H + A / 2) + side * (W / 2 - 0.5) + Vector3.new(0, 7, 0)), Color3.fromRGB(80, 60, 40))
		glow(torch, Color3.fromRGB(255, 150, 80), 26, 1.2)
		land.armEnds[key] = endAt
	end
	for k = 1, 8 do -- 보스방 기둥
		local a = k / 8 * math.pi * 2 + math.pi / 8
		slab("Pillar", Vector3.new(4, 30, 4), CFrame.new(O + Vector3.new(math.cos(a), 0, math.sin(a)) * (H - 8) + Vector3.new(0, 15, 0)), Color3.fromRGB(80, 74, 68))
	end
	local brazier = slab("Brazier", Vector3.new(3, 2, 3), CFrame.new(O + Vector3.new(0, 30 - 3, 0)), Color3.fromRGB(40, 36, 34))
	glow(brazier, Color3.fromRGB(150, 120, 255), 70, 0.8)
	-- 남쪽 회랑 끝: 들어오는 자리 + 올라가는 계단
	local entry = land.armEnds.S - ARMS.S * 6
	land.cataEntry = CFrame.lookAt(entry + Vector3.new(0, 3, 0), O + Vector3.new(0, 3, 0))
	local stair = slab("Stair", Vector3.new(6, 6, 2), CFrame.new(land.armEnds.S - ARMS.S * 1 + Vector3.new(0, 3, 0)), Color3.fromRGB(90, 84, 76))
	local up = F6.prompt(stair, "해골섬으로 올라가기", "카타코마", 0.4)
	up.Triggered:Connect(function(p)
		if land and land.skullDoor then
			F6.teleport(p, land.skullDoor)
		end
	end)
	-- 회랑 끝 「저주받은 관」 넷
	for key, endAt in land.armEnds do
		local kind = ARM_CURSE[key]
		local back = endAt - ARMS[key] * (if key == "S" then 10 else 3)
		local side = Vector3.new(ARMS[key].Z, 0, -ARMS[key].X)
		local at = if key == "S" then back + side * 4 else back
		local coffin = slab("Coffin", Vector3.new(4, 2.4, 7), CFrame.lookAt(at + Vector3.new(0, 1.2, 0), at + Vector3.new(0, 1.2, 0) + ARMS[key]), Color3.fromRGB(40, 30, 36))
		local lid = part(folder, { Name = "CurseRune", Size = Vector3.new(2.6, 0.2, 5), CFrame = coffin.CFrame * CFrame.new(0, 1.3, 0), Color = CURSEC, Material = Enum.Material.Neon, Transparency = 0.2, CanCollide = false, CanQuery = false })
		glow(lid, CURSEC, 10, 0.8)
		local pr = F6.prompt(coffin, "저주를 뒤집어쓰기", M.CURSES[kind].name, 1.2)
		pr.Triggered:Connect(function(p)
			addCurse(p, kind)
		end)
	end
	-- 포탈이 열리는 회랑(남쪽 빼고 하나, 미궁이 열릴 때마다 랜덤)
	local pick = ({ "N", "E", "W" })[rng:NextInteger(1, 3)]
	land.portalArm = pick
	local pe = land.armEnds[pick]
	local arch = part(folder, { Name = "SealedArch", Size = Vector3.new(if ARMS[pick].X ~= 0 then 1 else 9, 12, if ARMS[pick].X ~= 0 then 9 else 1), CFrame = CFrame.new(pe - ARMS[pick] * 0.2 + Vector3.new(0, 6, 0)), Color = Color3.fromRGB(30, 26, 30), Material = Enum.Material.Slate })
	local ap = F6.prompt(arch, "들어가기", "종말의 기억", 0.6)
	ap.Enabled = false
	ap.Triggered:Connect(function(p)
		Doom.enter(p)
	end)
	land.arch, land.archPrompt = arch, ap
end

local function closePortal()
	if land and land.arch then
		land.arch.Color = Color3.fromRGB(30, 26, 30)
		land.arch.Material = Enum.Material.Slate
		land.archPrompt.Enabled = false
		land.portalUntil = 0
	end
end

local function openPortal()
	land.portalUntil = os.clock() + M.PORTAL_TIME
	land.arch.Color = Color3.fromRGB(255, 120, 60)
	land.arch.Material = Enum.Material.Neon
	land.archPrompt.Enabled = true
	for _, p in playersIn("CATACOMB") do
		note(p, "통로 끝에 포탈이 열렸다")
	end
	fxAll({ t = "burst", pos = land.arch.Position, r = 8, color = LAVA, dur = 0.8 })
end

---------------------------------------------------------------- 해골왕(원작 패턴 이름·순서, 수치 설계)
local startKing

local function spawnKing()
	if not land or (land.king and not land.king.dead) then
		return
	end
	local rec = MonsterService.spawn("SkullKing", M.CATA + Vector3.new(0, 4, -10), false)
	if not rec then
		return
	end
	rec.nav = false
	rec.home = M.CATA
	land.king = rec
	task.spawn(startKing, rec, generation)
end

startKing = function(rec, gen: number)
	local O = M.CATA
	local phases = { 0.8, 0.6, 0.4, 0.2 }
	local idx = 1
	local adds = {}
	local nextCurse, nextDeath = os.clock() + 14, math.huge
	local absorbUntil, freed = 0, false
	local baseDef = rec.def
	local function hall(): { Player }
		return nearPlayers(O, M.HALL + 10)
	end
	local function say(text: string)
		for _, p in playersIn("CATACOMB") do
			note(p, text)
		end
	end
	local function summon(n: number)
		local ids = { "ToothSkeleton", "DeadEye", "Ghosties" }
		for k = 1, n do
			local a = k / n * math.pi * 2
			local m = MonsterService.spawn(ids[(k - 1) % #ids + 1], O + Vector3.new(math.cos(a) * 18, 4, math.sin(a) * 18), false)
			if m then
				m.nav = false
				table.insert(adds, m)
			end
		end
	end
	local function deathMark()
		local who = hall()
		if #who == 0 then
			return
		end
		local p = who[math.random(#who)]
		local pr = rootOf(p)
		if not pr then
			return
		end
		local at = Vector3.new(pr.Position.X, O.Y + 0.3, pr.Position.Z)
		fxAll({ t = "zone", pos = at, r = 8, color = Color3.fromRGB(200, 30, 40), hold = 2.5, dur = 0.2 })
		say("즉사기")
		task.delay(2.5, function()
			if rec.dead then
				return
			end
			fxAll({ t = "burst", pos = at, r = 8, color = Color3.fromRGB(200, 30, 40), dur = 0.6 })
			for _, q in nearPlayers(at, 8) do
				local hum = humOf(q)
				if hum then
					CombatService.damagePlayer(q, hum.MaxHealth * 3, at, { source = rec, sure = true, trap = true, magic = true, element = "dark" })
				end
			end
		end)
	end
	while not rec.dead and gen == generation do
		task.wait(0.25)
		local now = os.clock()
		local frac = rec.hp / rec.def.hp
		while idx <= #phases and frac <= phases[idx] do
			local ph = idx
			idx += 1
			if ph == 1 then -- [광역 저주]
				say("광역 저주")
				fxAll({ t = "burst", pos = O, r = M.HALL, color = CURSEC, dur = 0.8 })
				for _, p in hall() do
					randomCurse(p)
				end
			elseif ph == 2 then -- [잡몹 소환]
				say("잡몹 소환")
				summon(4)
			elseif ph == 3 then -- [즉사기]
				deathMark()
				nextDeath = now + 20
			elseif ph == 4 then -- [영혼 흡수]: 무적, 남은 잡몹 수만큼 영혼 구슬을 채운다
				say("영혼 흡수")
				summon(2)
				rec.immune = true
				absorbUntil = now + 6
				rec.hum:MoveTo(rec.root.Position)
				fxAll({ t = "zone", pos = rec.root.Position - Vector3.new(0, 2, 0), r = 6, color = Color3.fromRGB(150, 120, 255), hold = 6, dur = 0.3 })
			end
		end
		if absorbUntil > 0 then
			if now < absorbUntil then
				local alive = 0
				for _, m in adds do
					if not m.dead then
						alive += 1
					end
				end
				setHp(rec, rec.hp + rec.def.hp * 0.004 * (1 + alive) * 0.25)
			else -- [영원한 해방](광폭기)
				absorbUntil = 0
				rec.immune = nil
				if not freed then
					freed = true
					local d = table.clone(baseDef)
					d.atk *= 1.5
					d.cooldown *= 0.7
					d.speed += 4
					rec.def = d
					say("영원한 해방")
					fxAll({ t = "burst", pos = rec.root.Position, r = 12, color = BONE, dur = 0.8 })
				end
			end
		end
		if #hall() == 0 then
			continue
		end
		if now >= nextCurse and absorbUntil == 0 then -- 이후로도 가끔 [광역 저주]
			nextCurse = now + 25
			fxAll({ t = "burst", pos = O, r = M.HALL, color = CURSEC, dur = 0.6 })
			for _, p in hall() do
				randomCurse(p)
			end
			say("광역 저주")
		end
		if now >= nextDeath and absorbUntil == 0 then
			nextDeath = now + 20
			deathMark()
		end
	end
	rec.immune = nil
	for _, m in adds do
		if not m.dead then
			MonsterService.remove(m)
		end
	end
end

---------------------------------------------------------------- 종말의 기억: 섬 넷 + 용암 바다 + 아르타 비밀기지
local function buildDoom(folder: Instance, rng: Random)
	part(folder, { Name = "LavaSea", Size = Vector3.new(M.SEA_HALF * 2, 1, M.SEA_HALF * 2), CFrame = CFrame.new(M.SEA + Vector3.new(0, -1.5, 0)), Color = LAVA, Material = Enum.Material.Neon, Transparency = 0.1, CanCollide = false, CanQuery = false })
	SolidGround.bedBox(folder, CFrame.new(M.SEA + Vector3.new(0, -10.5, 0)), Vector3.new(M.SEA_HALF * 2, 8, M.SEA_HALF * 2)) -- 용암 밑바닥(닿으면 데이고 돌아가는 건 그대로, 맵 밑으로 떨어지지만 않게)
	SolidGround.rect(folder, M.SEA, M.SEA_HALF - 4, M.SEA_HALF - 4, M.SEA.Y - 12, M.SEA.Y + 120)
	land.piers = {}
	for id, isl in M.ISLES do
		local c = isleCenter(id)
		part(folder, { Name = "Isle", Shape = Enum.PartType.Cylinder, Size = Vector3.new(6, isl.r * 2, isl.r * 2), CFrame = CFrame.new(c + Vector3.new(0, -1, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color = ASHG, Material = Enum.Material.Basalt })
		-- 대지에 흐르는 용암(원작) · 불타는 나무
		for _ = 1, math.floor(isl.r / 14) do
			local a = rng:NextNumber(0, math.pi * 2)
			local d = rng:NextNumber(0, isl.r * 0.7)
			part(folder, { Name = "LavaCrack", Size = Vector3.new(rng:NextNumber(2, 4), 0.3, rng:NextNumber(14, 30)), CFrame = CFrame.new(c + Vector3.new(math.cos(a) * d, 2.1, math.sin(a) * d)) * CFrame.Angles(0, rng:NextNumber(0, 3), 0), Color = LAVA, Material = Enum.Material.Neon, CanCollide = false, CanQuery = false })
		end
		for _ = 1, math.floor(isl.r / 9) do
			local a = rng:NextNumber(0, math.pi * 2)
			local d = rng:NextNumber(12, isl.r * 0.85)
			local p = c + Vector3.new(math.cos(a) * d, 2, math.sin(a) * d)
			local h = rng:NextNumber(8, 16)
			part(folder, { Name = "BurntTrunk", Size = Vector3.new(1.2, h, 1.2), CFrame = CFrame.new(p + Vector3.new(0, h / 2, 0)) * CFrame.Angles(rng:NextNumber(-0.15, 0.15), 0, rng:NextNumber(-0.15, 0.15)), Color = Color3.fromRGB(30, 24, 22), Material = Enum.Material.Wood })
			local fire = part(folder, { Name = "Flame", Shape = Enum.PartType.Ball, Size = Vector3.new(4, 5, 4), CFrame = CFrame.new(p + Vector3.new(0, h + 1, 0)), Color = LAVA, Material = Enum.Material.Neon, Transparency = 0.35, CanCollide = false, CanQuery = false })
			if rng:NextNumber() < 0.4 then
				glow(fire, LAVA, 20, 1)
			end
		end
		-- 잔교(배): 가운데 바다 쪽 가장자리
		local toSea = M.SEA - c
		local out = if Vector3.new(toSea.X, 0, toSea.Z).Magnitude > 1 then Vector3.new(toSea.X, 0, toSea.Z).Unit else Vector3.new(1, 0, 0)
		local base = c + out * (isl.r - 6) + Vector3.new(0, 2, 0)
		local pier = part(folder, { Name = "Pier", Size = Vector3.new(8, 1, 22), CFrame = CFrame.lookAt(base, base + out) * CFrame.new(0, 0, -9), Color = Color3.fromRGB(60, 46, 36), Material = Enum.Material.WoodPlanks })
		land.piers[id] = { stand = CFrame.lookAt(base + Vector3.new(0, 3, 0) - out * 4, c + Vector3.new(0, 3, 0)), part = pier }
	end
	-- 배: 섬마다 다른 섬으로 건너가기(원작: 배를 타고 나갈 수 있다)
	for from, pier in land.piers do
		local k = 0
		for to in M.ISLES do
			if to ~= from then
				k += 1
				local pr = F6.prompt(pier.part, "건너가기", M.ISLES[to].name, 0.5)
				pr.UIOffset = Vector2.new(0, (k - 1) * 72)
				pr.KeyboardKeyCode = ({ Enum.KeyCode.E, Enum.KeyCode.F, Enum.KeyCode.G })[k] or Enum.KeyCode.E
				pr.Triggered:Connect(function(p)
					Doom.ferry(p, to)
				end)
			end
		end
	end
	-- 도착한 섬: 나가는 배(나가면 다시 들어올 수 없다 — 원작)
	local ac = isleCenter("ARRIVE")
	land.doomStart = CFrame.lookAt(ac + Vector3.new(0, 5, 0), isleCenter("ARTA") + Vector3.new(0, 5, 0))
	local exitBoat = part(folder, { Name = "ExitBoat", Size = Vector3.new(6, 2, 14), CFrame = CFrame.new(ac + Vector3.new(-30, 1.5, 20)), Color = Color3.fromRGB(90, 66, 46), Material = Enum.Material.WoodPlanks })
	local ep = F6.prompt(exitBoat, "현재로 돌아가기", "종말의 기억", 1)
	ep.Triggered:Connect(function(p)
		Doom.leave(p, "현재로 돌아왔다")
	end)
	-- 아르타 섬 제단(피를 바치면 비밀기지로 — 원작)
	local tc = isleCenter("ARTA")
	local altar = part(folder, { Name = "BloodAltar", Size = Vector3.new(6, 4, 4), CFrame = CFrame.new(tc + Vector3.new(0, 4, 0)), Color = Color3.fromRGB(70, 20, 20), Material = Enum.Material.Slate })
	local rune = part(folder, { Name = "AltarRune", Size = Vector3.new(4, 0.2, 2.6), CFrame = altar.CFrame * CFrame.new(0, 2.1, 0), Color = Color3.fromRGB(220, 30, 40), Material = Enum.Material.Neon, CanCollide = false, CanQuery = false })
	glow(rune, Color3.fromRGB(220, 30, 40), 14, 1)
	local bp = F6.prompt(altar, "피를 바치기", "아르타 섬 제단", 1.2)
	bp.Triggered:Connect(function(p)
		local hum = humOf(p)
		if not hum or hum.Health <= hum.MaxHealth * M.BLOOD + 1 then
			note(p, "피가 모자란다")
			return
		end
		CombatService.loseHp(p, hum, hum.MaxHealth * M.BLOOD)
		fxAll({ t = "burst", pos = altar.Position, r = 5, color = Color3.fromRGB(220, 30, 40), dur = 0.5 })
		F6.teleport(p, land.baseEntry)
	end)
	land.altarBack = CFrame.lookAt(tc + Vector3.new(0, 5, 10), tc + Vector3.new(0, 5, 30))
	-- 중앙 섬: 봉인된 짐승(아르타 가문이 신기·대지의 핵으로 봉인해 왔다 — 원작)
	local cc = isleCenter("CENTER")
	local core = part(folder, { Name = "SealCore", Shape = Enum.PartType.Ball, Size = Vector3.new(14, 14, 14), CFrame = CFrame.new(cc + Vector3.new(0, 9, 0)), Color = Color3.fromRGB(30, 40, 60), Material = Enum.Material.Slate })
	local ring = part(folder, { Name = "SealRing", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.6, 30, 30), CFrame = CFrame.new(cc + Vector3.new(0, 2.4, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color = Color3.fromRGB(100, 180, 255), Material = Enum.Material.Neon, Transparency = 0.3, CanCollide = false, CanQuery = false })
	glow(core, Color3.fromRGB(100, 180, 255), 30, 1)
	land.sealCore, land.sealRing = core, ring
end

local function buildBase(folder: Instance)
	local B = M.BASE
	local R = M.BASE_R
	part(folder, { Name = "BaseFloor", Shape = Enum.PartType.Cylinder, Size = Vector3.new(2, R * 2, R * 2), CFrame = CFrame.new(B + Vector3.new(0, -1, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color = Color3.fromRGB(60, 64, 70), Material = Enum.Material.DiamondPlate })
	part(folder, { Name = "BaseRoof", Shape = Enum.PartType.Cylinder, Size = Vector3.new(2, R * 2 + 4, R * 2 + 4), CFrame = CFrame.new(B + Vector3.new(0, 34, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color = Color3.fromRGB(40, 42, 46), Material = Enum.Material.Metal })
	for k = 0, 23 do
		local a = k / 24 * math.pi * 2
		local p = B + Vector3.new(math.cos(a), 0, math.sin(a)) * (R + 1)
		part(folder, { Name = "BaseWall", Size = Vector3.new(2, 34, R * 2 * math.pi / 24 + 1), CFrame = CFrame.lookAt(p + Vector3.new(0, 17, 0), B + Vector3.new(0, 17, 0)) * CFrame.Angles(0, math.pi / 2, 0), Color = Color3.fromRGB(56, 60, 66), Material = Enum.Material.Metal })
	end
	for k = 1, 6 do -- 고대 장치(형태만)
		local a = k / 6 * math.pi * 2
		local m = part(folder, { Name = "Machine", Size = Vector3.new(5, 14, 5), CFrame = CFrame.new(B + Vector3.new(math.cos(a), 0, math.sin(a)) * (R - 10) + Vector3.new(0, 7, 0)), Color = Color3.fromRGB(80, 86, 96), Material = Enum.Material.Metal })
		local l = part(folder, { Name = "MachineLight", Size = Vector3.new(5.2, 0.4, 5.2), CFrame = m.CFrame * CFrame.new(0, 3, 0), Color = Color3.fromRGB(90, 230, 220), Material = Enum.Material.Neon, CanCollide = false, CanQuery = false })
		glow(l, Color3.fromRGB(90, 230, 220), 22, 0.8)
	end
	-- 아르타(고대인 연구원) — 모습은 설계(형태만)
	local at = B + Vector3.new(0, 0, -R + 14)
	local body = part(folder, { Name = "Arta", Size = Vector3.new(2.4, 4.6, 1.4), CFrame = CFrame.lookAt(at + Vector3.new(0, 3.3, 0), B + Vector3.new(0, 3.3, 0)), Color = Color3.fromRGB(200, 200, 210), Material = Enum.Material.SmoothPlastic })
	part(folder, { Name = "ArtaHead", Shape = Enum.PartType.Ball, Size = Vector3.new(1.8, 1.8, 1.8), CFrame = body.CFrame * CFrame.new(0, 3.3, 0), Color = Color3.fromRGB(230, 214, 200), Material = Enum.Material.SmoothPlastic })
	local visor = part(folder, { Name = "ArtaVisor", Size = Vector3.new(1.4, 0.3, 0.2), CFrame = body.CFrame * CFrame.new(0, 3.4, -0.9), Color = Color3.fromRGB(90, 230, 220), Material = Enum.Material.Neon, CanCollide = false, CanQuery = false })
	glow(visor, Color3.fromRGB(90, 230, 220), 8, 1)
	local talk = F6.prompt(body, "말 걸기", "아르타", 0.4)
	talk.Triggered:Connect(function(p)
		Doom.talk(p)
	end)
	land.baseEntry = CFrame.lookAt(B + Vector3.new(0, 4, R - 10), B + Vector3.new(0, 4, 0))
	local back = part(folder, { Name = "BaseExit", Size = Vector3.new(6, 9, 1), CFrame = CFrame.new(B + Vector3.new(0, 4.5, R - 2)), Color = Color3.fromRGB(220, 30, 40), Material = Enum.Material.Neon, Transparency = 0.3 })
	local bp = F6.prompt(back, "나가기", "아르타 섬", 0.4)
	bp.Triggered:Connect(function(p)
		F6.teleport(p, land.altarBack)
	end)
end

---------------------------------------------------------------- 잡몹(종말섬) + 짐승의 권능
local function spawnPack(id: string, at: Vector3, gen: number, initial: boolean)
	local comp = M.PACKS[math.random(#M.PACKS)]
	local ids = rollPack(comp)
	local entries = {}
	for _, mid in ids do
		local a = math.random() * math.pi * 2
		table.insert(entries, { id = mid, pos = at + Vector3.new(math.cos(a) * math.random(2, 9), 4, math.sin(a) * math.random(2, 9)) })
	end
	local group = MonsterService.spawnMixed(entries, function()
		task.delay(M.PACK_RESPAWN, function()
			if gen == generation and land then
				spawnPack(id, at, gen, false)
			end
		end)
	end, { noNav = true })
	for _, rec in group.members do
		land.mobs[rec] = true
	end
	if initial then
		land.total += #group.members
	end
end

local function power(): number
	if not land or land.total <= 0 then
		return 1
	end
	return math.clamp(1 - land.killed / land.total, 0, 1)
end

local function powerNote()
	local pct = math.floor(power() * 100 + 0.5)
	for _, p in playersIn("DOOM", "ARTA_BASE") do
		note(p, "짐승의 권능 " .. pct .. "%")
	end
end

---------------------------------------------------------------- 스닉투라(아르타 비밀기지 레이드) — 10층 스닉투라와 같은 틀, 수치는 2등급 보스
local function startSnake(rec, gen: number)
	local B = M.BASE
	local nextSeed = os.clock() + 8
	local regenUntil, huiUntil = 0, 0
	local willDone, huiDone = false, false
	local baseDef = rec.def
	while not rec.dead and gen == generation do
		task.wait(0.25)
		local now = os.clock()
		local who = playersIn("ARTA_BASE")
		local frac = rec.hp / rec.def.hp
		if not willDone and frac <= 0.5 then -- [형태 변환] → [불멸의 의지]
			willDone = true
			regenUntil = now + 20
			for _, p in who do
				note(p, "형태 변환 · 불멸의 의지")
			end
		end
		if now < regenUntil and now >= huiUntil then
			setHp(rec, rec.hp + rec.def.hp * 0.008 * 0.25)
		end
		if not huiDone and frac < 0.1 then -- [회광반조]
			huiDone = true
			huiUntil = now + 60
			regenUntil = 0
			local d = table.clone(baseDef)
			d.atk *= 2
			d.speed = 0
			rec.def = d
			for _, p in who do
				note(p, "회광반조")
			end
		end
		if huiUntil > 0 then
			if now < huiUntil then
				rec.status = {}
				rec.hum.WalkSpeed = 0
				local cut = rec.def.hp * 0.0012 * 0.25
				if rec.hp - cut <= 1 then
					MonsterService.damage(rec, rec.hp + 1, nil, false)
					break
				end
				setHp(rec, rec.hp - cut)
			else
				huiUntil = 0
				rec.def = baseDef
			end
		end
		if #who > 0 and now >= nextSeed then -- [멸망의 씨앗]: 피할 수 없는 일격
			nextSeed = now + (if now < huiUntil then 6 else 11)
			local p = who[math.random(#who)]
			local pr = rootOf(p)
			if pr then
				fxAll({ t = "zone", pos = Vector3.new(pr.Position.X, B.Y + 0.3, pr.Position.Z), r = 3, color = SNAKE, hold = 1.2, dur = 0.2 })
				note(p, "멸망의 씨앗")
				task.delay(1.2, function()
					local pr2 = rootOf(p)
					if rec.dead or not pr2 or whereOf(p) ~= "ARTA_BASE" then
						return
					end
					fxAll({ t = "burst", pos = pr2.Position, r = 4, color = SNAKE, dur = 0.5 })
					CombatService.damagePlayer(p, rec.def.atk * 2.0, rec.root.Position, { source = rec, sure = true, magic = true, element = "poison" })
				end)
			end
		end
	end
end

local function spawnSnake()
	if land.snake and not land.snake.dead then
		return
	end
	local at = M.BASE + Vector3.new(0, 4, 0)
	local rec = MonsterService.spawn("SnigturaArta", at, false)
	if rec then
		rec.nav = false
		rec.home = at
		land.snake = rec
		task.spawn(startSnake, rec, generation)
	end
end

---------------------------------------------------------------- 짐승(무등급) — 권능 · [최후의 날]
local function startBeast(rec, gen: number)
	local baseDef = rec.def
	local lastStep = -1
	local nextDoom = os.clock() + 12
	while not rec.dead and gen == generation do
		task.wait(0.5)
		local now = os.clock()
		local pw = power()
		-- 남은 권능만큼 받는 피해 −60%·공격력 +150%(설계)
		rec.dr = 0.6 * pw
		rec.drUntil = math.huge
		local d = table.clone(baseDef)
		d.atk = baseDef.atk * (1 + 1.5 * pw)
		rec.def = d
		local step = math.floor(pw * 10)
		if step ~= lastStep then
			lastStep = step
			powerNote()
		end
		local who = playersIn("DOOM")
		if #who == 0 or now < nextDoom then
			continue
		end
		-- [최후의 날](원작: 짐승이 일으킨다, 섬의 잡몹이 대량으로 죽는다): 10초 동안 운석·벼락
		nextDoom = now + 30
		for _, p in who do
			note(p, "최후의 날")
			Remotes.CombatEvent:FireClient(p, { t = "shake", power = 0.4, dur = 1.5 })
		end
		task.spawn(function()
			for _ = 1, 20 do
				if rec.dead or gen ~= generation then
					return
				end
				local spots = {}
				local ps = playersIn("DOOM")
				if #ps > 0 then
					local pr = rootOf(ps[math.random(#ps)])
					if pr then
						table.insert(spots, pr.Position + Vector3.new(math.random(-6, 6), 0, math.random(-6, 6)))
					end
				end
				local mobs = {}
				for m in land.mobs do
					if not m.dead then
						table.insert(mobs, m)
					end
				end
				if #mobs > 0 then
					table.insert(spots, mobs[math.random(#mobs)].root.Position)
				end
				for _, s in spots do
					local g = Vector3.new(s.X, M.SEA.Y + 2.3, s.Z)
					local bolt = math.random() < 0.5
					local col = if bolt then Color3.fromRGB(190, 210, 255) else LAVA
					fxAll({ t = "zone", pos = g, r = 6, color = col, hold = 1.2, dur = 0.15 })
					task.delay(1.2, function()
						fxAll({ t = "burst", pos = g, r = 6, color = col, dur = 0.5 })
						for _, p in nearPlayers(g, 6) do
							CombatService.damagePlayer(p, baseDef.atk * 1.8, g, { source = rec, magic = true, element = if bolt then "lightning" else "fire" })
						end
						for _, m in MonsterService.active do
							if land.mobs[m] and not m.dead and flat(m.root.Position, g) <= 6 then
								MonsterService.damage(m, m.def.hp * 0.6, nil, false)
							end
						end
					end)
				end
				task.wait(0.5)
			end
		end)
	end
end

local function spawnBeast()
	local at = isleCenter("CENTER") + Vector3.new(0, 4, 0)
	local rec = MonsterService.spawn("DoomBeast", at, false)
	if not rec then
		return
	end
	rec.nav = false
	rec.home = at
	land.beast = rec
	land.sealCore.Transparency = 1
	land.sealCore.CanCollide = false
	land.sealRing.Transparency = 1
	for _, p in playersIn("DOOM") do
		note(p, "짐승")
		Remotes.CombatEvent:FireClient(p, { t = "shake", power = 0.5, dur = 1.5 })
	end
	task.spawn(startBeast, rec, generation)
end

local function reseal()
	land.sealCore.Transparency = 0
	land.sealCore.CanCollide = true
	land.sealRing.Transparency = 0.3
end

table.insert(MonsterService.killListeners, function(rec, _damagers, top)
	if not land then
		return
	end
	if rec == land.king then -- 해골왕: 「모든 저주를 뒤집어쓴 자」가 곁에 있으면 포탈(원작)
		land.king = nil
		land.kingReady = os.clock() + M.KING_RESPAWN
		local who = nearPlayers(M.CATA, M.HALL + 20)
		local ok = false
		for _, p in who do
			if curseCount(p) >= #M.CURSE_ORDER then
				ok = true
			end
		end
		if ok then
			openPortal()
		else
			for _, p in playersIn("CATACOMB") do
				note(p, "저주를 모두 뒤집어쓴 자가 없다")
			end
		end
	elseif rec == land.snake then -- 스닉투라를 잡으면 아르타가 짐승 사냥을 청한다(원작)
		land.snake = nil
		land.quest = "beast"
		land.snakeReady = os.clock() + M.BOSS_RESPAWN
		for _, p in playersIn("ARTA_BASE", "DOOM") do
			note(p, "아르타 · 「짐승을 잡아 다오」")
		end
		land.sealRing.Color = Color3.fromRGB(255, 120, 60)
	elseif rec == land.beast then
		land.beast = nil
		land.beastReady = os.clock() + M.BOSS_RESPAWN
		land.killed = 0
		land.quest = nil
		land.sealRing.Color = Color3.fromRGB(100, 180, 255)
		reseal()
		for _, p in playersIn("DOOM", "ARTA_BASE") do
			note(p, "짐승이 쓰러졌다")
			AchievementService.unlock(p, "doomBeast")
		end
	elseif land.mobs[rec] then
		land.mobs[rec] = nil
		land.killed += 1
		-- 「되돌린 시간」(원작: 잡으면 시한부 시간이 초기화되는 아이템)
		if math.random() < M.REWIND_CHANCE then
			local at = rec.root.Position
			local orb = part(land.folder, { Name = "Rewind", Shape = Enum.PartType.Ball, Size = Vector3.new(1.4, 1.4, 1.4), CFrame = CFrame.new(at + Vector3.new(0, 1.4, 0)), Color = Color3.fromRGB(150, 230, 255), Material = Enum.Material.Neon, Anchored = true, CanCollide = false, CanQuery = false })
			glow(orb, Color3.fromRGB(150, 230, 255), 10, 1)
			local pr = F6.prompt(orb, "줍기", "되돌린 시간", 0.3)
			pr.Triggered:Connect(function(p)
				local st = land and land.doom[p]
				if st and orb.Parent then
					orb:Destroy()
					st.deadline = os.clock() + M.DOOM_TIME
					st.warned = {}
					note(p, "시한부 초기화")
				end
			end)
			task.delay(60, function()
				if orb.Parent then
					orb:Destroy()
				end
			end)
		end
		local _ = top
	end
end)

---------------------------------------------------------------- 들어가기·나가기·건너가기·대화
function Doom.enter(player: Player): boolean
	if not land then
		return false
	end
	local run = DungeonRun.get(player)
	if run and run.doomUsed then
		note(player, "다시 들어갈 수 없다")
		return false
	end
	if run then
		run.doomUsed = true
	end
	land.doom[player] = { deadline = os.clock() + M.DOOM_TIME, warned = {} }
	F6.teleport(player, land.doomStart)
	note(player, "시한부 · 화염")
	AchievementService.unlock(player, "doomEnter")
	return true
end

function Doom.leave(player: Player, text: string?)
	if not land then
		return
	end
	land.doom[player] = nil
	F6.teleport(player, land.skullDoor or land.cataEntry)
	if text then
		note(player, text)
	end
end

local ferrying: { [Player]: boolean } = {}
function Doom.ferry(player: Player, to: string)
	if not land or ferrying[player] then
		return
	end
	ferrying[player] = true
	note(player, "노를 젓는다")
	task.delay(2, function()
		ferrying[player] = nil
		if land and player.Parent and whereOf(player) == "DOOM" then
			F6.teleport(player, land.piers[to].stand)
		end
	end)
end

function Doom.talk(player: Player)
	if not land then
		return
	end
	local now = os.clock()
	if land.quest == "beast" then
		note(player, "아르타 · 「섬의 마물을 쓰러뜨릴수록 짐승의 권능이 약해진다」")
		task.delay(1.5, function()
			note(player, "짐승의 권능 " .. math.floor(power() * 100 + 0.5) .. "%")
		end)
		return
	end
	if land.snake and not land.snake.dead then
		note(player, "아르타 · 「종말의 뱀을 막아 다오」")
		return
	end
	if now < (land.snakeReady or 0) then
		note(player, "아르타 · 「아직 때가 아니다」")
		return
	end
	-- 고대어로 대화해 퀘스트를 얻는다(원작)
	note(player, "아르타 · 「…끝을 본 자가 또 왔구나」")
	task.delay(1.6, function()
		note(player, "아르타 · 「종말의 뱀을 막아 다오」")
		if land then
			spawnSnake()
		end
	end)
end

---------------------------------------------------------------- 틱: 저주 만료 · [화염] · [시한부] · 용암 바다 · 봉인 · 해골왕 재출현
function Doom.tick(now: number, dt: number)
	if not land then
		return
	end
	-- 저주 만료
	for p, c in curses do
		if not p.Parent then
			curses[p] = nil
			continue
		end
		local changed = false
		for k, untilT in c do
			if untilT <= now then
				c[k] = nil
				changed = true
			end
		end
		if changed then
			p:SetAttribute("Curses", curseCount(p))
			pcall(CombatService.refreshStats, p, false)
		end
	end
	-- 포탈 닫힘
	if (land.portalUntil or 0) > 0 and now >= land.portalUntil then
		closePortal()
	end
	-- 해골왕 재출현(원작: 미궁 7회마다 → 30분)
	if not land.king and now >= (land.kingReady or 0) then
		spawnKing()
	end
	-- 종말의 기억 안
	for p, st in land.doom do
		if not p.Parent then
			land.doom[p] = nil
			continue
		end
		local w = whereOf(p)
		local r = rootOf(p)
		local hum = humOf(p)
		if not Floor6.isDoom(w) or not r or not hum then
			land.doom[p] = nil -- 나가면 초기화(원작)
			continue
		end
		if hum.Health <= 0 then
			continue
		end
		-- [화염] 지속 피해(원작) — 아르타 비밀기지 안은 뺀다(설계)
		if w == "DOOM" then
			CombatService.loseHp(p, hum, hum.MaxHealth * M.BURN * dt)
			if r.Position.Y < M.SEA.Y - 2 then -- 용암 바다
				CombatService.damagePlayer(p, hum.MaxHealth * 0.1, nil, { trap = true, sure = true, magic = true, element = "fire" })
				F6.teleport(p, land.doomStart)
				note(p, "용암")
			end
		end
		-- [시한부]
		local left = st.deadline - now
		for _, mark in { 300, 60, 10 } do
			if left <= mark and not st.warned[mark] then
				st.warned[mark] = true
				note(p, if mark >= 60 then string.format("시한부 %d분", mark // 60) else string.format("시한부 %d초", mark))
			end
		end
		if left <= 0 then
			land.doom[p] = nil
			note(p, "시한부")
			CombatService.damagePlayer(p, hum.MaxHealth * 10, nil, { trap = true, sure = true, magic = true })
		end
		-- 중앙 섬: 봉인(스닉투라 전) / 짐승(스닉투라 뒤)
		if w == "DOOM" and flat(r.Position, isleCenter("CENTER")) <= M.BEAST_CALL then
			if land.quest == "beast" then
				if not land.beast and now >= (land.beastReady or 0) then
					spawnBeast()
				end
			elseif now >= (st.sealNoteAt or 0) then
				st.sealNoteAt = now + 30
				note(p, "봉인되어 있다")
			end
		end
	end
end

---------------------------------------------------------------- 만들기
function Doom.build(_land6, seed: number)
	generation += 1
	local gen = generation
	if land and land.folder then
		land.folder:Destroy()
	end
	for p in curses do
		curses[p] = nil
		p:SetAttribute("Curses", nil)
	end
	local rng = Random.new(seed + 13)
	local folder = Instance.new("Folder")
	folder.Name = "Floor6Doom"
	land = { folder = folder, armEnds = {}, doom = {}, mobs = {}, killed = 0, total = 0 }
	buildSkullIsland(folder)
	buildCatacomb(folder, rng)
	buildDoom(folder, rng)
	buildBase(folder)
	folder.Parent = Workspace
	-- 카타코마 회랑 무리(불사종)
	for key, endAt in land.armEnds do
		local mid = M.CATA + ARMS[key] * (M.HALL + M.ARM * 0.5)
		local comp = M.CATA_PACKS[rng:NextInteger(1, #M.CATA_PACKS)]
		local entries = {}
		for _, id in rollPack(comp) do
			table.insert(entries, { id = id, pos = mid + Vector3.new(rng:NextNumber(-4, 4), 4, rng:NextNumber(-4, 4)) })
		end
		MonsterService.spawnMixed(entries, nil, { noNav = true })
		local _ = endAt
	end
	-- 종말섬 잡몹
	for id, n in M.PACK_SPOTS do
		local c = isleCenter(id)
		local r = M.ISLES[id].r
		for _ = 1, n do
			local a = rng:NextNumber(0, math.pi * 2)
			local d = rng:NextNumber(if id == "ARRIVE" then r * 0.6 else r * 0.25, r * 0.8) -- 도착 자리(섬 한가운데) 바로 옆에 무리가 서지 않게
			spawnPack(id, c + Vector3.new(math.cos(a) * d, 0, math.sin(a) * d), gen, true)
		end
	end
	land.kingReady = 0
	local parts = 0
	for _, d in folder:GetDescendants() do
		if d:IsA("BasePart") then
			parts += 1
		end
	end
	print(string.format("[Floor6Doom] 해골섬 카타코마 · 종말의 기억 부품 %d, 잡몹 %d (포탈 회랑 %s)", parts, land.total, land.portalArm))
end

function Doom.places()
	return land
end

-- 디버그: 저주 넷 + 해골왕 바로
function Doom.debugCurses(player: Player)
	for _, k in M.CURSE_ORDER do
		addCurse(player, k)
	end
end

function Doom.debugQuest()
	if land then
		land.quest = "beast"
		land.sealRing.Color = Color3.fromRGB(255, 120, 60)
	end
end

function Doom.init(Floor6Service)
	F6 = Floor6Service
	Floor6Service.doom = Doom
	Players.PlayerRemoving:Connect(function(p)
		curses[p] = nil
		ferrying[p] = nil
		if land then
			land.doom[p] = nil
		end
	end)
end

return Doom
