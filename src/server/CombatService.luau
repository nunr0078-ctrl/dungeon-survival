-- 전투 서버: 입력 검증, 기본 공격·회피·스킬 실행, 자원(영혼력·기력) 관리, 플레이어 피해 처리
-- 클라이언트는 「무엇을 눌렀는지」만 보내고, 판정·피해·쿨타임은 전부 여기서 계산한다.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Combat = require(ReplicatedStorage.Shared.Config.Combat)
local Jobs = require(ReplicatedStorage.Shared.Config.Jobs)
local Progression = require(ReplicatedStorage.Shared.Config.Progression)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local PlayerData = require(script.Parent.PlayerData)
local QuestService = require(script.Parent.QuestService)
local MonsterService = require(script.Parent.MonsterService)
local SkillsFactory = require(script.Parent.Skills)

local CombatService = {}
local states: { [Player]: any } = {}
local skillImpl: { [string]: (any) -> any }
local fxFolder: Folder

---------------------------------------------------------------- 도우미
local function finiteVec(v: any): boolean
	return typeof(v) == "Vector3" and v.X == v.X and v.Y == v.Y and v.Z == v.Z and v.Magnitude < 1e5
end

local function cleanDir(v: any): Vector3?
	if finiteVec(v) and v.Magnitude > 0.01 then
		return v.Unit
	end
	return nil
end

local function flat(v: Vector3): Vector3
	local f = Vector3.new(v.X, 0, v.Z)
	return if f.Magnitude > 0.001 then f.Unit else Vector3.new(0, 0, -1)
end

local function flatDist(a: Vector3, b: Vector3): number
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end

local function getChar(player: Player)
	local ch = player.Character
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	local root = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
	if ch and hum and root and hum.Health > 0 then
		return ch, hum, root
	end
	return nil, nil, nil
end

local function modeCfg()
	return Combat.mode(Combat.currentModeName())
end

local function getState(player: Player)
	local st = states[player]
	if not st then
		st = {
			cds = {}, combo = 0, lastBasic = 0, nextBasic = 0, nextDodge = 0,
			iframesUntil = 0, drUntil = 0, dr = 0, poisonUntil = 0, smokedUntil = 0,
			lastHurt = 0, lastStaminaUse = 0, soul = 0, stamina = 0, stats = nil,
			rootUntil = 0, slowUntil = 0, slowMult = 1, pPoison = nil, nextPoisonTick = 0,
			sprinting = false,
		}
		states[player] = st
	end
	return st
end

local function toPlayer(player: Player, evt)
	Remotes.CombatEvent:FireClient(player, evt)
end

local function toAll(evt)
	Remotes.CombatEvent:FireAllClients(evt)
end

local function notify(player: Player, text: string)
	toPlayer(player, { t = "note", text = text })
end

---------------------------------------------------------------- 스탯·자원
local function syncResources(player: Player, st)
	player:SetAttribute("Soul", math.floor(st.soul))
	player:SetAttribute("Stamina", math.floor(st.stamina))
end

local function refreshStats(player: Player, fillUp: boolean?)
	local d = PlayerData.get(player)
	if not d or d.job == "" or d.race == "" then
		return
	end
	local st = getState(player)
	local old = st.stats
	st.stats = Combat.stats(d.level, d.job, d.race)

	local mode = modeCfg()
	player:SetAttribute("SoulMax", math.floor(st.stats.soulMax))
	player:SetAttribute("StaminaMax", mode.stamina)
	if fillUp or not old then
		st.soul = st.stats.soulMax
		st.stamina = mode.stamina
	else
		st.soul = math.min(st.soul, st.stats.soulMax)
		st.stamina = math.min(st.stamina, mode.stamina)
	end
	syncResources(player, st)

	local _, hum = getChar(player)
	if hum then
		local ratio = if fillUp or hum.MaxHealth <= 0 then 1 else hum.Health / hum.MaxHealth
		hum.MaxHealth = st.stats.maxHp
		hum.Health = st.stats.maxHp * ratio
		hum.WalkSpeed = st.stats.moveSpeed
	end
end

local function hookPlayer(player: Player)
	getState(player)
	local function onChar(char: Model)
		char:WaitForChild("Humanoid")
		-- ForceField(스폰 보호막)가 있으면 회피 연출이 이상하므로 지운다
		for _, c in char:GetChildren() do
			if c:IsA("ForceField") then
				c:Destroy()
			end
		end
		char.ChildAdded:Connect(function(c)
			if c:IsA("ForceField") then
				c:Destroy()
			end
		end)
		refreshStats(player, true)
	end
	player.CharacterAdded:Connect(onChar)
	if player.Character then
		task.spawn(onChar, player.Character)
	end
	for _, attr in { "Level", "Job", "Race" } do
		player:GetAttributeChangedSignal(attr):Connect(function()
			refreshStats(player, false)
		end)
	end
	if player:GetAttribute("DataLoaded") then
		refreshStats(player, true)
	else
		player:GetAttributeChangedSignal("DataLoaded"):Connect(function()
			refreshStats(player, true)
		end)
	end
end

local function regenLoop()
	local last = os.clock()
	while true do
		task.wait(0.1)
		local now = os.clock()
		local dt = now - last
		last = now
		local mode = modeCfg()
		for player, st in states do
			if st.stats and player.Parent then
				local _, hum = getChar(player)
				if hum then
					st.soul = math.min(st.stats.soulMax, st.soul + mode.soulRegen * dt)
					if mode.stamina > 0 and now - st.lastStaminaUse >= mode.staminaDelay then
						st.stamina = math.min(mode.stamina, st.stamina + mode.staminaRegen * dt)
					end
					-- 달리기: 움직이는 동안 기력을 쓰며 빨라짐 (기력이 바닥나면 보통 속도)
					local speedMult = 1
					if st.sprinting and hum.MoveDirection.Magnitude > 0.1 then
						if mode.sprintDrain <= 0 then
							speedMult = mode.sprintMult
						elseif st.stamina >= 1 then
							speedMult = mode.sprintMult
							st.stamina = math.max(0, st.stamina - mode.sprintDrain * dt)
							st.lastStaminaUse = now
						end
					end
					-- 몬스터가 건 상태 이상: 묶임·둔화·중독
					if now < st.rootUntil then
						speedMult = 0
					elseif now < st.slowUntil then
						speedMult *= st.slowMult
					end
					hum.WalkSpeed = st.stats.moveSpeed * speedMult
					local pp = st.pPoison
					if pp then
						if now >= pp.untilT then
							st.pPoison = nil
						elseif now >= st.nextPoisonTick then
							st.nextPoisonTick = now + 0.5
							local a = math.max(1, math.floor(pp.dps * 0.5 + 0.5))
							hum.Health = math.max(0, hum.Health - a)
							st.lastHurt = now
							local _, _, root = getChar(player)
							if root then
								toPlayer(player, { t = "poisoned", a = a, pos = root.Position + Vector3.new(0, 3, 0) })
							end
						end
					end
					if now - st.lastHurt > 6 and hum.Health < hum.MaxHealth then
						hum.Health = math.min(hum.MaxHealth, hum.Health + hum.MaxHealth * 0.015 * dt)
					end
					syncResources(player, st)
				end
				if player:GetAttribute("StaminaMax") ~= mode.stamina then
					refreshStats(player, false) -- 자원 방식을 바꿨을 때
				end
			end
		end
	end
end

---------------------------------------------------------------- 적 찾기·피해
local function monstersInRadius(pos: Vector3, radius: number)
	local list = {}
	for _, rec in MonsterService.active do
		if not rec.dead and math.abs(rec.root.Position.Y - pos.Y) < 14 then
			if flatDist(pos, rec.root.Position) - rec.def.radius <= radius then
				table.insert(list, rec)
			end
		end
	end
	return list
end

local function monstersInCone(pos: Vector3, look: Vector3, range: number, halfAngleDeg: number)
	local cosLimit = math.cos(math.rad(halfAngleDeg))
	local list = {}
	for _, rec in MonsterService.active do
		if not rec.dead and math.abs(rec.root.Position.Y - pos.Y) < 14 then
			local to = Vector3.new(rec.root.Position.X - pos.X, 0, rec.root.Position.Z - pos.Z)
			local d = to.Magnitude
			if d - rec.def.radius <= range and (d <= rec.def.radius + 1 or to.Unit:Dot(look) >= cosLimit) then
				table.insert(list, rec)
			end
		end
	end
	return list
end

local function nearestMonster(pos: Vector3, range: number)
	local best, bestD = nil, range
	for _, rec in MonsterService.active do
		if not rec.dead then
			local d = flatDist(pos, rec.root.Position) - rec.def.radius
			if d < bestD then
				best, bestD = rec, d
			end
		end
	end
	return best
end

local function hitMonster(player: Player, st, rec, mult: number, opts)
	opts = opts or {}
	local stats = st.stats
	local crit = opts.crit or math.random() < stats.crit
	local amount = stats.atk * mult * (opts.rankMult or 1) * (0.95 + math.random() * 0.1)
	if opts.element then
		amount *= stats.elemental
	end
	if crit then
		amount *= stats.critDmg
	end
	local def = rec.def.def
	if crit then
		def *= (1 - stats.critArmorPen)
	end
	amount *= Combat.MONSTER_DEF_K / (Combat.MONSTER_DEF_K + def)
	return MonsterService.damage(rec, amount, player, crit)
end

---------------------------------------------------------------- 플레이어가 받는 피해
function CombatService.damagePlayer(player: Player, amount: number, fromPos: Vector3?)
	local _, hum, root = getChar(player)
	if not hum or not root then
		return
	end
	local st = getState(player)
	local now = os.clock()
	if now < st.iframesUntil or (st.smokedUntil > now and math.random() < 0.4) then
		toPlayer(player, { t = "dodged", pos = root.Position + Vector3.new(0, 3, 0) })
		return
	end
	local def = st.stats and st.stats.def or 0
	local dmg = amount * Combat.PLAYER_DEF_K / (Combat.PLAYER_DEF_K + def)
	if now < st.drUntil then
		dmg *= (1 - st.dr)
	end
	dmg = math.max(1, math.floor(dmg + 0.5))
	hum.Health = math.max(0, hum.Health - dmg)
	st.lastHurt = now
	toPlayer(player, { t = "hurt", a = dmg, pos = root.Position + Vector3.new(0, 3, 0) })
end

-- 플레이어 상태 이상: {poison = {dps, dur}, root = 초, slow = {mult, dur}}
function CombatService.applyPlayerStatus(player: Player, status)
	local st = getState(player)
	local now = os.clock()
	if now < st.iframesUntil then
		return
	end
	if status.poison then
		local cur = st.pPoison
		local dps = math.max(status.poison.dps, cur and cur.dps or 0)
		st.pPoison = { dps = dps, untilT = math.max(now + status.poison.dur, cur and cur.untilT or 0) }
	end
	if status.root then
		st.rootUntil = math.max(st.rootUntil, now + status.root)
	end
	if status.slow then
		st.slowUntil = now + status.slow.dur
		st.slowMult = status.slow.mult
	end
end

---------------------------------------------------------------- 투사체
local function launch(origin: Vector3, dir: Vector3, opts)
	local part = Instance.new("Part")
	part.Shape = opts.shape or Enum.PartType.Ball
	part.Size = opts.size or Vector3.new(1, 1, 1)
	part.Material = Enum.Material.Neon
	part.Color = opts.color or Color3.new(1, 1, 1)
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CFrame = CFrame.lookAt(origin, origin + dir)
	part.Parent = fxFolder

	local exclude = { fxFolder, Workspace:FindFirstChild("Monsters") }
	for _, p in Players:GetPlayers() do
		if p.Character then
			table.insert(exclude, p.Character)
		end
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = exclude
	params.RespectCanCollide = true

	task.spawn(function()
		local pos, traveled, last = origin, 0, os.clock()
		local hitSet = {}
		local done = false
		while not done and traveled < opts.range do
			local now = os.clock()
			local dt = math.min(now - last, 0.1)
			last = now

			if opts.homing then -- 약한 유도: 앞쪽 가까운 몬스터 쪽으로 살짝 꺾는다
				local best, bestD = nil, 22
				for _, rec in MonsterService.active do
					if not rec.dead then
						local to = rec.root.Position - pos
						if to.Magnitude < bestD and to.Unit:Dot(dir) > 0.8 then
							best, bestD = rec, to.Magnitude
						end
					end
				end
				if best then
					dir = dir:Lerp((best.root.Position - pos).Unit, math.min(1, dt * 5)).Unit
				end
			end

			local step = dir * opts.speed * dt
			if opts.range - traveled < step.Magnitude then
				step = dir * (opts.range - traveled)
			end
			local newPos = pos + step

			local wall = Workspace:Raycast(pos, step, params)
			if wall then
				newPos = wall.Position
				done = true
			end

			for _, rec in MonsterService.active do
				if not rec.dead and not hitSet[rec] then
					local c = rec.root.Position
					local seg = newPos - pos
					local t = if seg.Magnitude > 0.001 then math.clamp((c - pos):Dot(seg) / seg:Dot(seg), 0, 1) else 0
					local closest = pos + seg * t
					if (c - closest).Magnitude <= opts.radius + rec.def.radius then
						hitSet[rec] = true
						if opts.onHit then
							opts.onHit(rec, closest)
						end
						if not opts.pierce then
							newPos = closest
							done = true
							break
						end
					end
				end
			end

			traveled += (newPos - pos).Magnitude
			pos = newPos
			part.CFrame = CFrame.lookAt(pos, pos + dir)
			if not done then
				task.wait()
			end
		end
		part:Destroy()
		if opts.onEnd then
			opts.onEnd(pos)
		end
	end)
end

---------------------------------------------------------------- 스킬이 쓰는 도구 모음
local api = {}
api.flat = flat
api.getChar = getChar
api.inRadius = monstersInRadius
api.inCone = monstersInCone
api.nearestMonster = nearestMonster
api.launch = launch
api.fx = toAll
api.notify = notify
api.states = states

function api.hit(ctx, rec, mult: number, opts)
	opts = opts or {}
	opts.rankMult = ctx.rankMult
	return hitMonster(ctx.player, ctx.st, rec, mult, opts)
end

function api.applyBurn(rec, owner: Player, dps: number, duration: number)
	rec.status.burn = { untilT = os.clock() + duration, dps = dps, owner = owner, stacks = 1 }
end

function api.applySlow(rec, mult: number, duration: number)
	rec.status.slow = { untilT = os.clock() + duration, mult = mult }
end

function api.applyPoison(rec, owner: Player, dps: number, duration: number)
	local cur = rec.status.poison
	local stacks = math.min(3, (cur and cur.stacks or 0) + 1)
	rec.status.poison = { untilT = os.clock() + duration, dps = dps, owner = owner, stacks = stacks }
end

-- 클라이언트 캐릭터를 잠깐 밀게 시키고(대시), 서버는 그동안 위치를 따라가며 onTick 을 부른다
function api.dash(ctx, dir: Vector3, dist: number, duration: number, onTick: ((Vector3) -> ())?)
	toPlayer(ctx.player, { t = "dash", dir = dir, dist = dist, dur = duration })
	if onTick then
		task.spawn(function()
			local t0 = os.clock()
			while os.clock() - t0 < duration + 0.05 do
				local _, _, root = getChar(ctx.player)
				if not root then
					break
				end
				onTick(root.Position)
				task.wait()
			end
		end)
	end
end

---------------------------------------------------------------- 기본 공격·회피·스킬
local function doBasic(player: Player, st, data, aimDir: Vector3)
	local now = os.clock()
	if now < st.nextBasic then
		return
	end
	local job = Jobs.list[data.job]
	local ch, _, root = getChar(player)
	if not job or not root or not ch then
		return
	end
	local mode = modeCfg()
	if mode.basicStamina > 0 then
		if st.stamina < mode.basicStamina then
			return
		end
		st.stamina -= mode.basicStamina
		st.lastStaminaUse = now
	end

	st.nextBasic = now + Combat.ATTACK_INTERVAL[data.job]
	if now - st.lastBasic > Combat.COMBO_RESET then
		st.combo = 0
	end
	st.lastBasic = now
	local hits = job.basic.hits
	st.combo = st.combo % #hits + 1
	local mult = hits[st.combo]
	local finisher = st.combo == #hits
	local look = flat(root.CFrame.LookVector)
	local jobId = data.job

	if job.basic.range <= 10 then -- 근접: 앞쪽 부채꼴
		toAll({ t = "slash", pos = root.Position, dir = look, big = finisher, color = job.color, range = job.basic.range })
		for _, rec in monstersInCone(root.Position, look, job.basic.range, Combat.MELEE_HALF_ANGLE) do
			local dealt = hitMonster(player, st, rec, mult, nil)
			if dealt then
				if jobId == "Warrior" and finisher then
					MonsterService.knockback(rec, rec.root.Position - root.Position, 5, 0.2)
				end
				if jobId == "Rogue" and st.poisonUntil > now then
					api.applyPoison(rec, player, st.stats.atk * 0.2, 4)
				end
			end
		end
	else -- 원거리: 투사체 (마법사는 약한 유도)
		local origin = root.Position + Vector3.new(0, 1, 0) + look * 1.5
		local isMage = jobId == "Mage"
		launch(origin, aimDir, {
			speed = Combat.BASIC_PROJECTILE_SPEED, range = job.basic.range, radius = 0.8,
			homing = isMage, color = job.color,
			size = if isMage then Vector3.new(1, 1, 1) else Vector3.new(0.25, 0.25, 2.2),
			shape = if isMage then Enum.PartType.Ball else Enum.PartType.Block,
			onHit = function(rec)
				hitMonster(player, st, rec, mult, nil)
			end,
		})
	end
end

local function doDodge(player: Player, st, dir: Vector3?)
	local now = os.clock()
	if now < st.nextDodge then
		return
	end
	local _, _, root = getChar(player)
	if not root then
		return
	end
	local mode = modeCfg()
	if mode.dodgeStamina > 0 then
		if st.stamina < mode.dodgeStamina then
			return
		end
		st.stamina -= mode.dodgeStamina
		st.lastStaminaUse = now
	end
	st.nextDodge = now + mode.dodgeCd
	st.iframesUntil = now + Jobs.DODGE.iframes
	local d = if dir then flat(dir) else flat(-root.CFrame.LookVector)
	toPlayer(player, { t = "dash", dir = d, dist = Jobs.DODGE.distance, dur = 0.25 })
	toPlayer(player, { t = "cd", id = "DODGE", dur = mode.dodgeCd })
	QuestService.progress(player, "dodge")
end

local function doSkill(player: Player, st, data, slot: number, aimDir: Vector3, point: Vector3?)
	local id = data.skillBar[slot]
	if type(id) ~= "string" or id == "" then
		return
	end
	local skill = Jobs.getSkill(data.job, id)
	local rank = data.skills[id] or 0
	if not skill or skill.kind ~= "active" or rank < 1 or data.level < skill.unlock then
		return
	end
	local impl = skillImpl[id]
	if not impl then
		notify(player, "준비 중인 스킬")
		return
	end
	local now = os.clock()
	if (st.cds[id] or 0) > now then
		return
	end
	if st.soul < skill.cost then
		notify(player, "영혼력 부족")
		return
	end
	local ch, _, root = getChar(player)
	if not ch or not root then
		return
	end

	local ctx = {
		player = player, st = st, char = ch, root = root, aim = aimDir, point = point,
		rank = rank, skill = skill, stats = st.stats,
		rankMult = 1 + Combat.RANK_DAMAGE_PER_RANK * (rank - 1),
	}
	local ok, result = pcall(impl, ctx)
	if not ok then
		warn("[CombatService] 스킬 오류", id, result)
		return
	end
	QuestService.progress(player, "skill") -- 초보자 퀘스트 「스킬 써 보기」: 대상이 없어도 눌러 봤으면 인정
	if result == false then
		return -- 발동 조건이 안 맞음(대상 없음 등): 비용·쿨타임을 쓰지 않는다
	end
	st.soul -= skill.cost
	st.cds[id] = now + skill.cd
	syncResources(player, st)
	toPlayer(player, { t = "cd", id = id, dur = skill.cd })
end

local function onAction(player: Player, kind: any, arg: any, aim: any, point: any)
	if type(kind) ~= "string" then
		return
	end
	local data = PlayerData.get(player)
	local st = states[player]
	if not data or not st or not st.stats or data.job == "" then
		return
	end
	if kind == "sprint" then
		st.sprinting = arg == true
		return
	end
	local _, _, root = getChar(player)
	if not root then
		return
	end

	local look = flat(root.CFrame.LookVector)
	local aimDir = cleanDir(aim) or look
	local pt = if finiteVec(point) then point else nil
	if pt and (pt - root.Position).Magnitude > 3 then
		aimDir = (pt - root.Position).Unit
	end

	if kind == "basic" then
		doBasic(player, st, data, aimDir)
	elseif kind == "dodge" then
		doDodge(player, st, cleanDir(arg))
	elseif kind == "skill" then
		if type(arg) == "number" and arg >= 1 and arg <= Progression.SKILL_BAR_SLOTS and arg == math.floor(arg) then
			doSkill(player, st, data, arg, aimDir, pt)
		end
	end
end

-- 스튜디오 테스트·개발 명령에서 쓰는 열쇠
CombatService.getState = getState
CombatService.refreshStats = refreshStats
CombatService.onAction = onAction

function CombatService.start()
	fxFolder = Workspace:FindFirstChild("CombatFX") :: Folder
	if not fxFolder then
		fxFolder = Instance.new("Folder")
		fxFolder.Name = "CombatFX"
		fxFolder.Parent = Workspace
	end

	skillImpl = SkillsFactory(api)
	Workspace:SetAttribute("ResourceMode", Combat.currentModeName())

	MonsterService.damagePlayer = CombatService.damagePlayer
	MonsterService.statusPlayer = CombatService.applyPlayerStatus
	MonsterService.isHidden = function(player: Player)
		local st = states[player]
		return st ~= nil and st.smokedUntil > os.clock()
	end
	MonsterService.onDamaged = function(attacker: Player?, rec, amount: number, crit: boolean)
		if attacker and attacker.Parent then
			toPlayer(attacker, { t = "dmg", pos = rec.root.Position + Vector3.new(0, 4 * rec.def.scale, 0), a = amount, c = crit })
		end
	end

	Remotes.CombatAction.OnServerEvent:Connect(onAction)

	for _, p in Players:GetPlayers() do
		hookPlayer(p)
	end
	Players.PlayerAdded:Connect(hookPlayer)
	Players.PlayerRemoving:Connect(function(p)
		states[p] = nil
	end)
	task.spawn(regenLoop)
end

return CombatService
