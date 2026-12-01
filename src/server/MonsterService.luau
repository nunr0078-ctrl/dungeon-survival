-- 몬스터: 스폰·AI(추격·공격·거리 유지)·상태 이상·사망 보상·리스폰
-- 서버가 전부 처리한다. 체력은 rec.hp 가 원본이고 Humanoid.Health 는 표시용.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Monsters = require(ReplicatedStorage.Shared.Config.Monsters)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local PlayerData = require(script.Parent.PlayerData)

local MonsterService = {}
MonsterService.active = {} :: { [Model]: any }

-- CombatService 가 연결해 주는 함수들 (서로 require 하면 순환이라서)
MonsterService.damagePlayer = nil :: ((Player, number, Vector3) -> ())? -- (player, 피해, 공격자 위치)
MonsterService.onDamaged = nil :: ((Player?, any, number, boolean) -> ())? -- 피해 숫자 표시용
MonsterService.isHidden = nil :: ((Player) -> boolean)? -- 연막 등으로 몬스터 눈에 안 띄는 상태

local folder: Folder

local function flatDist(a: Vector3, b: Vector3): number
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end

local function playerParts(player: Player)
	local ch = player.Character
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	local root = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
	if hum and root and hum.Health > 0 then
		return hum, root
	end
	return nil, nil
end

-- 간단한 선속도(돌진·넉백): 잠깐 붙였다가 지운다
local function pushRoot(root: BasePart, velocity: Vector3, duration: number)
	local att = Instance.new("Attachment")
	att.Parent = root
	local lv = Instance.new("LinearVelocity")
	lv.Attachment0 = att
	lv.RelativeTo = Enum.ActuatorRelativeTo.World
	lv.ForceLimitMode = Enum.ForceLimitMode.PerAxis
	lv.MaxAxesForce = Vector3.new(1e6, 0, 1e6)
	lv.VectorVelocity = Vector3.new(velocity.X, 0, velocity.Z)
	lv.Parent = root
	task.delay(duration, function()
		lv:Destroy()
		att:Destroy()
	end)
end

local function buildModel(def, id: string, cf: CFrame)
	local s = def.scale
	local model = Instance.new("Model")
	model.Name = def.name

	local root = Instance.new("Part")
	root.Name = "HumanoidRootPart"
	root.Size = Vector3.new(2 * s, 2 * s, 1 * s)
	root.Transparency = 1
	root.CFrame = cf
	root.Parent = model
	model.PrimaryPart = root

	local function piece(name: string, size: Vector3, offset: Vector3, shape: Enum.PartType?, color: Color3?)
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size
		p.Color = color or def.color
		p.Material = Enum.Material.SmoothPlastic
		p.CanCollide = false
		p.Massless = true
		if shape then
			p.Shape = shape
		end
		p.CFrame = cf * CFrame.new(offset)
		p.Parent = model
		local w = Instance.new("WeldConstraint")
		w.Part0 = root
		w.Part1 = p
		w.Parent = p
		return p
	end

	piece("Body", Vector3.new(2 * s, 3 * s, 1.2 * s), Vector3.new(0, 0.3 * s, 0))
	piece("Legs", Vector3.new(1.4 * s, 0.8 * s, 0.8 * s), Vector3.new(0, -1.6 * s, 0), nil, def.color:Lerp(Color3.new(0, 0, 0), 0.35))
	piece("Head", Vector3.new(1.1 * s, 1.1 * s, 1.1 * s), Vector3.new(0, 2.35 * s, 0), Enum.PartType.Ball)
	piece("EyeL", Vector3.new(0.25 * s, 0.25 * s, 0.1 * s), Vector3.new(-0.25 * s, 2.45 * s, -0.55 * s), Enum.PartType.Ball, Color3.fromRGB(255, 220, 90)).Material = Enum.Material.Neon
	piece("EyeR", Vector3.new(0.25 * s, 0.25 * s, 0.1 * s), Vector3.new(0.25 * s, 2.45 * s, -0.55 * s), Enum.PartType.Ball, Color3.fromRGB(255, 220, 90)).Material = Enum.Material.Neon

	local hum = Instance.new("Humanoid")
	hum.MaxHealth = def.hp
	hum.Health = def.hp
	hum.WalkSpeed = def.speed
	hum.HipHeight = 1.2 * s
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	hum.BreakJointsOnDeath = false
	hum.RequiresNeck = false
	hum.Parent = model

	-- 머리 위 이름 + 체력바
	local gui = Instance.new("BillboardGui")
	gui.Name = "Bar"
	gui.Size = UDim2.fromOffset(90, 26)
	gui.StudsOffsetWorldSpace = Vector3.new(0, 4.6 * s, 0)
	gui.AlwaysOnTop = false
	gui.MaxDistance = 70
	gui.Adornee = root
	gui.Parent = model
	local nameLabel = Instance.new("TextLabel")
	nameLabel.BackgroundTransparency = 1
	nameLabel.Size = UDim2.new(1, 0, 0, 14)
	nameLabel.Font = Enum.Font.GothamBold
	nameLabel.TextSize = 12
	nameLabel.TextColor3 = Color3.new(1, 1, 1)
	nameLabel.TextStrokeTransparency = 0.5
	nameLabel.Text = def.name
	nameLabel.Parent = gui
	local back = Instance.new("Frame")
	back.Position = UDim2.fromOffset(5, 16)
	back.Size = UDim2.new(1, -10, 0, 6)
	back.BackgroundColor3 = Color3.fromRGB(30, 25, 30)
	back.BorderSizePixel = 0
	back.Parent = gui
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = Color3.fromRGB(220, 70, 70)
	fill.BorderSizePixel = 0
	fill.Parent = back

	model:SetAttribute("MonsterId", id)
	return model, hum, root, fill
end

local function groundY(pos: Vector3): number
	local hit = Workspace:Raycast(pos + Vector3.new(0, 60, 0), Vector3.new(0, -200, 0))
	return hit and hit.Position.Y or pos.Y
end

function MonsterService.spawn(id: string, pos: Vector3, spawnPart: BasePart?)
	local def = Monsters.list[id]
	if not def then
		return nil
	end
	local y = groundY(pos) + 2.2 * def.scale + 0.1
	local cf = CFrame.new(pos.X, y, pos.Z) * CFrame.Angles(0, math.random() * math.pi * 2, 0)
	local model, hum, root, fill = buildModel(def, id, cf)
	model.Parent = folder
	root:SetNetworkOwner(nil)

	local rec = {
		id = id, def = def, model = model, hum = hum, root = root, fill = fill,
		hp = def.hp, dead = false, home = Vector3.new(pos.X, y, pos.Z),
		target = nil :: Player?, attacking = false, nextAttack = 0, nextWander = 0,
		damagers = {} :: { [Player]: number }, status = {}, nextDot = 0,
		spawnPart = spawnPart,
	}
	MonsterService.active[model] = rec
	return rec
end

local function killMonster(rec)
	rec.dead = true
	MonsterService.active[rec.model] = nil
	rec.hum.WalkSpeed = 0

	local def = rec.def
	for player, dmg in rec.damagers do
		if player.Parent and dmg > 0 then
			local gold = math.random(def.gold[1], def.gold[2])
			PlayerData.addExp(player, def.exp)
			PlayerData.update(player, function(d)
				d.gold += gold
			end)
			Remotes.CombatEvent:FireClient(player, { t = "reward", exp = def.exp, gold = gold })
		end
	end

	for _, part in rec.model:GetDescendants() do
		if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" then
			TweenService:Create(part, TweenInfo.new(0.8), { Transparency = 1 }):Play()
		end
	end
	local bar = rec.model:FindFirstChild("Bar")
	if bar then
		bar:Destroy()
	end
	task.delay(0.9, function()
		rec.model:Destroy()
	end)

	local spawnPart = rec.spawnPart
	if spawnPart and spawnPart.Parent then
		task.delay(Monsters.RESPAWN_TIME, function()
			if spawnPart.Parent then
				MonsterService.spawnNear(spawnPart)
			end
		end)
	end
end

-- 피해를 준다. 실제로 깎인 피해량을 돌려준다.
function MonsterService.damage(rec, amount: number, attacker: Player?, crit: boolean?): number?
	if rec.dead then
		return nil
	end
	amount = math.max(1, math.floor(amount + 0.5))
	rec.hp -= amount
	rec.hum.Health = math.max(rec.hp, 0)
	rec.fill.Size = UDim2.fromScale(math.clamp(rec.hp / rec.def.hp, 0, 1), 1)
	if attacker then
		rec.damagers[attacker] = (rec.damagers[attacker] or 0) + amount
		if not rec.target then
			rec.target = attacker
		end
	end
	if MonsterService.onDamaged then
		MonsterService.onDamaged(attacker, rec, amount, crit == true)
	end
	if rec.hp <= 0 then
		killMonster(rec)
	end
	return amount
end

function MonsterService.knockback(rec, dir: Vector3, dist: number, duration: number)
	if rec.dead then
		return
	end
	local flatDir = Vector3.new(dir.X, 0, dir.Z)
	if flatDir.Magnitude < 0.01 then
		return
	end
	pushRoot(rec.root, flatDir.Unit * (dist / duration), duration)
end

local function validTarget(player: Player?)
	if not player or not player.Parent then
		return nil, nil
	end
	local hum, root = playerParts(player)
	if hum and MonsterService.isHidden and MonsterService.isHidden(player) then
		return nil, nil
	end
	return hum, root
end

local function pickTarget(rec, now: number): Player?
	local taunt = rec.status.taunt
	if taunt and taunt.untilT > now and validTarget(taunt.player) then
		return taunt.player
	end

	local pos = rec.root.Position
	if rec.target then
		local _, r = validTarget(rec.target)
		if r and flatDist(pos, r.Position) <= rec.def.leash then
			return rec.target
		end
		rec.target = nil
	end

	local best, bestD = nil, rec.def.aggro
	for _, p in Players:GetPlayers() do
		local _, r = validTarget(p)
		if r then
			local d = flatDist(pos, r.Position)
			if d < bestD then
				best, bestD = p, d
			end
		end
	end
	return best
end

local function faceTowards(rec, pos: Vector3)
	local rp = rec.root.Position
	local flat = Vector3.new(pos.X, rp.Y, pos.Z)
	if (flat - rp).Magnitude > 0.1 then
		rec.root.CFrame = CFrame.lookAt(rp, flat)
	end
end

local function flash(rec, color: Color3)
	for _, name in { "Body", "Head" } do
		local p = rec.model:FindFirstChild(name) :: BasePart?
		if p then
			p.Color = color
			TweenService:Create(p, TweenInfo.new(0.35), { Color = rec.def.color }):Play()
		end
	end
end

local function fireProjectile(rec, target: Player)
	local def = rec.def
	local _, tr = playerParts(target)
	if not tr then
		return
	end
	local origin = rec.root.Position + Vector3.new(0, 1.5 * def.scale, 0)
	local dir = (tr.Position - origin)
	if dir.Magnitude < 0.1 then
		return
	end
	dir = dir.Unit

	local part = Instance.new("Part")
	part.Shape = Enum.PartType.Ball
	part.Size = Vector3.new(1.2, 1.2, 1.2)
	part.Material = Enum.Material.Neon
	part.Color = Color3.fromRGB(255, 160, 60)
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CFrame = CFrame.new(origin)
	part.Parent = folder

	task.spawn(function()
		local pos, traveled, last = origin, 0, os.clock()
		while traveled < def.attackRange + 14 and part.Parent do
			local now = os.clock()
			local dt = math.min(now - last, 0.1)
			last = now
			local step = dir * def.projSpeed * dt
			pos += step
			traveled += step.Magnitude
			part.CFrame = CFrame.new(pos)
			for _, p in Players:GetPlayers() do
				local _, r = playerParts(p)
				if r and (r.Position - pos).Magnitude <= 2.6 then
					if MonsterService.damagePlayer then
						MonsterService.damagePlayer(p, def.atk, pos)
					end
					part:Destroy()
					return
				end
			end
			task.wait()
		end
		part:Destroy()
	end)
end

local function startAttack(rec, target: Player, now: number)
	local def = rec.def
	local _, tr = playerParts(target)
	if not tr then
		return
	end
	rec.attacking = true
	rec.nextAttack = now + def.windup + def.cooldown
	rec.hum.WalkSpeed = 0
	faceTowards(rec, tr.Position)
	flash(rec, Color3.fromRGB(255, 70, 60)) -- 공격 예고(빨갛게 번쩍)

	task.delay(def.windup, function()
		if rec.dead then
			return
		end
		local _, r = playerParts(target)
		if def.kind == "ranged" then
			fireProjectile(rec, target)
			rec.attacking = false
		elseif def.kind == "lunge" then
			if r then
				faceTowards(rec, r.Position)
				local dir = Vector3.new(r.Position.X - rec.root.Position.X, 0, r.Position.Z - rec.root.Position.Z)
				if dir.Magnitude > 0.1 then
					pushRoot(rec.root, dir.Unit * def.lungeSpeed, def.lungeTime)
				end
			end
			task.delay(def.lungeTime, function()
				if not rec.dead then
					local _, r2 = playerParts(target)
					if r2 and flatDist(rec.root.Position, r2.Position) <= def.radius + 4.5 and MonsterService.damagePlayer then
						MonsterService.damagePlayer(target, def.atk, rec.root.Position)
					end
					rec.attacking = false
				end
			end)
		else
			if r and flatDist(rec.root.Position, r.Position) <= def.attackRange + 2 and MonsterService.damagePlayer then
				MonsterService.damagePlayer(target, def.atk, rec.root.Position)
			end
			rec.attacking = false
		end
	end)
end

local function tickStatus(rec, now: number)
	local s = rec.status
	if s.slow and s.slow.untilT <= now then
		s.slow = nil
	end
	if s.taunt and s.taunt.untilT <= now then
		s.taunt = nil
	end
	-- 0.5초마다 지속 피해(화상·독)
	if now >= rec.nextDot then
		rec.nextDot = now + 0.5
		for _, key in { "burn", "poison" } do
			local st = s[key]
			if st then
				if st.untilT <= now then
					s[key] = nil
				else
					local dps = st.dps * (st.stacks or 1)
					MonsterService.damage(rec, dps * 0.5, st.owner, false)
					if rec.dead then
						return
					end
				end
			end
		end
	end
end

local function step(rec, now: number)
	if rec.dead then
		return
	end
	local def = rec.def
	local hum = rec.hum
	tickStatus(rec, now)
	if rec.dead then
		return
	end

	local speed = def.speed * (rec.status.slow and rec.status.slow.mult or 1)
	local target = pickTarget(rec, now)
	rec.target = target

	if not target then
		if not rec.attacking then
			hum.WalkSpeed = speed * 0.5
			if flatDist(rec.root.Position, rec.home) > 4 and now >= rec.nextWander then
				hum:MoveTo(rec.home)
			elseif now >= rec.nextWander then
				rec.nextWander = now + 3 + math.random() * 3
				local a = math.random() * math.pi * 2
				hum:MoveTo(rec.home + Vector3.new(math.cos(a), 0, math.sin(a)) * (4 + math.random() * 6))
			end
		end
		return
	end

	if rec.attacking then
		return
	end
	local _, tr = playerParts(target)
	if not tr then
		return
	end
	hum.WalkSpeed = speed
	local d = flatDist(rec.root.Position, tr.Position)

	if def.kind == "ranged" then
		if d < def.keepAway then
			local away = Vector3.new(rec.root.Position.X - tr.Position.X, 0, rec.root.Position.Z - tr.Position.Z)
			if away.Magnitude > 0.1 then
				hum:MoveTo(rec.root.Position + away.Unit * 10)
			end
		elseif d > def.attackRange then
			hum:MoveTo(tr.Position)
		else
			hum:MoveTo(rec.root.Position)
		end
		if d <= def.attackRange and now >= rec.nextAttack then
			startAttack(rec, target, now)
		end
	else
		if d > def.attackRange * 0.85 then
			hum:MoveTo(tr.Position)
		else
			hum:MoveTo(rec.root.Position)
		end
		if d <= def.attackRange and now >= rec.nextAttack then
			startAttack(rec, target, now)
		end
	end
end

function MonsterService.spawnNear(spawnPart: BasePart)
	local id = spawnPart:GetAttribute("Monster")
	local radius = spawnPart:GetAttribute("Radius") or 18
	if type(id) ~= "string" then
		return
	end
	local a = math.random() * math.pi * 2
	local r = math.sqrt(math.random()) * radius
	local pos = spawnPart.Position + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)
	return MonsterService.spawn(id, pos, spawnPart)
end

local function setupSpawns(spawnFolder: Instance)
	for _, part in spawnFolder:GetChildren() do
		if part:IsA("BasePart") and part:GetAttribute("Monster") then
			for _ = 1, part:GetAttribute("Count") or 3 do
				MonsterService.spawnNear(part)
			end
		end
	end
end

function MonsterService.clearAll()
	for model, rec in MonsterService.active do
		rec.dead = true
		rec.spawnPart = nil
		model:Destroy()
	end
	table.clear(MonsterService.active)
end

function MonsterService.start()
	folder = Workspace:FindFirstChild("Monsters") :: Folder
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "Monsters"
		folder.Parent = Workspace
	end

	local spawns = Workspace:FindFirstChild("MonsterSpawns")
	if spawns then
		setupSpawns(spawns)
	end
	Workspace.ChildAdded:Connect(function(child)
		if child.Name == "MonsterSpawns" then
			task.defer(setupSpawns, child)
		end
	end)

	task.spawn(function()
		while true do
			task.wait(0.1)
			local now = os.clock()
			for _, rec in MonsterService.active do
				local ok, err = pcall(step, rec, now)
				if not ok then
					warn("[MonsterService] AI 오류:", err)
				end
			end
		end
	end)
end

return MonsterService
