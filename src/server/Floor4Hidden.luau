-- 4층 천공의 탑 히든 필드 3종 — 특수 단계(세 문이 모두 운명)에서 문마다 하나씩
--
-- 라르카즈의 미로(원작, 나무위키 설정/미궁·몬스터)
--   · 미로처럼 사방위로 갈라진 일자형 통로, 일정 간격으로 벽에 걸린 횃불. 세 히든 필드 중 최종 보상이 가장 좋다
--   · 들어서는 순간 석실과 이어진 세 입구에 쇠창살이 내려온다
--   · [필드 효과 - 균형의 수호자]: 입장자의 능력치 총합이 인원수에 따라 균등하게 재분배된다(인도자조차 능력을 못 쓴다)
--   · 중간 보스 바포메트(바이쿤두스의 상위 변이종): 마법진으로 소환, 잡으면 미궁 전체 지도
--   · 두 번째 중간 보스 미궁의 악마 아르고스(상위 변이종): 잡으면 정수 봉인 스크롤 등 전리품
--   · 중간 보스방 외에도 숨겨진 공간이 많다. 도중에 막힌 벽이 간혹 나오는데 특별한 능력의 탐색꾼이 숨은 공간을 찾는다.
--     벽 안은 어둠으로 가려져 눈으로 확인이 안 된다. 보상은 제각각(일회성 소모품, 희귀 몬스터가 나오기도)
--   · 최종 보스방은 미로의 무작위 위치. 보스는 미노타우로스 상위 변이종 라르카즈([불타는 가죽])
--   · 몬스터: 6등급 바이쿤두스, 5등급 바포메트·아르고스·라르카즈
--   설계: 미로 크기, 쇠창살이 마법진 보스를 잡을 때까지 내려와 있는 것, 지도 = 보스방까지 바닥에 빛나는 길,
--     정수 봉인 스크롤 → 정수 구슬(아이템이 생기면 스크롤로), 숨은 공간을 찾는 사람 = 감지 종족·「도굴꾼의 감」, 숨은 공간 보상 셋
--
-- 망각의 투기장(설계, 12-03 확정): 석상 관중이 둘러싼 원형 투기장, 웨이브 4번(3층 → 3층 정예 → 6등급 → 5등급)
--   [필드 효과 - 투사의 낙인]: 연속으로 잡을수록 공격력 +3%(최대 10번), 맞으면 초기화
-- 뒤집힌 정원(설계, 12-03 확정): 천공의 탑을 점령한 마녀 세력은 땅을 하늘로 여겼다(원작) — 그들의 정원.
--   발밑이 하늘인 공중 섬들, 떨어지면 마지막으로 밟은 섬으로. [필드 효과 - 역천]: 점프 높이 +60%, 천천히 떨어진다.
--   마녀의 숲 몬스터 + 보스 정원지기
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Floor4 = require(ReplicatedStorage.Shared.Config.Floor4)
local Essences = require(ReplicatedStorage.Shared.Config.Essences)
local Manastones = require(ReplicatedStorage.Shared.Config.Manastones)
local Races = require(ReplicatedStorage.Shared.Config.Races)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local MonsterService = require(script.Parent.MonsterService)
local EssenceService = require(script.Parent.EssenceService)
local CombatService = require(script.Parent.CombatService)
local PlayerData = require(script.Parent.PlayerData)
local DungeonRun = require(script.Parent.DungeonRunService)
local Gen = require(script.Parent.Floor4Generator)
local GridMaze = require(script.Parent.GridMaze)

local Hidden = {}
local F4: any = nil -- Floor4Service (init 에서)

local part, torch = Gen.part, Gen.torch
local LARKAZ_H = 18 -- 미로 벽 높이
local H_BAR = LARKAZ_H + 2 -- 쇠창살이 내려오는 거리
local STONE = Color3.fromRGB(80, 78, 84)
local STONE_DARK = Color3.fromRGB(54, 52, 58)

local function notify(player: Player, text: string, kind: string?)
	Remotes.Notify:FireClient(player, text, kind)
end

local function note(tower, text: string)
	for _, p in F4.memberList(tower) do
		Remotes.CombatEvent:FireClient(p, { t = "note", text = text })
	end
end

local function fxAll(e)
	Remotes.CombatEvent:FireAllClients(e)
end

local function rootOf(player: Player): BasePart?
	local ch = player.Character
	return ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function flat(a: Vector3, b: Vector3): number
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end

local function fieldBase(slot: number): Vector3
	local o = Floor4.slotOrigin(slot)
	return Vector3.new(o.X, o.Y - 60, o.Z - 270)
end

---------------------------------------------------------------- 보상
local function essencesBetween(lo: number, hi: number): { string }
	local list = {}
	for id, e in Essences.list do
		if e.grade >= lo and e.grade <= hi and not e.guardian then
			table.insert(list, id)
		end
	end
	table.sort(list)
	return list
end
local ESS_5_7 = essencesBetween(5, 7)
local ESS_6_9 = essencesBetween(6, 9)

local function dropEssence(rng: Random, list: { string }, at: Vector3)
	if #list == 0 then
		return
	end
	local id = list[rng:NextInteger(1, #list)]
	local e = Essences.list[id]
	EssenceService.spawnOrb(id, rng:NextInteger(1, #e.colors), at)
end

local function giveManastone(player: Player, amount: number)
	local g = Floor4.HIDDEN_STONE_GRADE
	PlayerData.update(player, function(d)
		Manastones.add(d, g, amount)
	end)
	notify(player, Manastones.name(g) .. " +" .. amount, "reward")
end

-- 무리 한 사람마다 한 번씩 여는 상자. essence = 정수 구슬이 나올 확률·목록
local function rewardChest(tower, parent: Instance, at: Vector3, title: string, ms: { number }, essChance: number, essList: { string })
	local model, pr = Gen.chest(parent, at, title)
	local claimed = {}
	local dropped = false
	fxAll({ t = "burst", pos = at + Vector3.new(0, 1.5, 0), r = 3, color = Color3.fromRGB(255, 220, 150), dur = 0.6 })
	pr.Triggered:Connect(function(player)
		if not tower.members[player] or claimed[player] then
			return
		end
		claimed[player] = true
		giveManastone(player, tower.rng:NextInteger(ms[1], ms[2]))
		if not dropped and tower.rng:NextNumber() < essChance then
			dropped = true
			dropEssence(tower.rng, essList, at + Vector3.new(0, 1, -3))
		end
		local all = true
		for _, p in F4.memberList(tower) do
			if not claimed[p] then
				all = false
			end
		end
		if all then
			pr.Enabled = false
			local lid = model:FindFirstChild("Lid") :: BasePart?
			if lid then
				TweenService:Create(lid, TweenInfo.new(0.5), { CFrame = lid.CFrame * CFrame.new(0, 0.6, 1.2) * CFrame.Angles(-1.1, 0, 0) }):Play()
			end
		end
	end)
	return model
end

-- 필드를 마치면 나가는 포탈: 탑의 다음 단계로
local function exitPortal(tower, state, parent: Instance, at: Vector3)
	local orb = part(parent, {
		Name = "ExitPortal", Shape = Enum.PartType.Ball, Size = Vector3.new(6, 6, 6), Material = Enum.Material.Neon,
		Color = Color3.fromRGB(196, 214, 255), Transparency = 0.15, CanCollide = false, CFrame = CFrame.new(at + Vector3.new(0, 4, 0)),
	})
	local l = Instance.new("PointLight")
	l.Color = orb.Color
	l.Range = 22
	l.Brightness = 1.6
	l.Parent = orb
	local nextStage = math.min(tower.stage + 1, Floor4.STAGES)
	local pr = Instance.new("ProximityPrompt")
	pr.ActionText = "오르기"
	pr.ObjectText = string.format("%s · %d단계", Floor4.NAME, nextStage)
	pr.HoldDuration = 0.5
	pr.MaxActivationDistance = 10
	pr.RequiresLineOfSight = false
	pr.Parent = orb
	DungeonRun.addWaitPrompt(orb)
	pr.Triggered:Connect(function(player)
		if tower.dead or tower.hiddenState ~= state or not tower.members[player] then
			return
		end
		Hidden.cleanup(tower)
		F4.clearMonsters(tower)
		F4.nextStage(tower, nextStage, nil)
	end)
end

---------------------------------------------------------------- 필드 효과(전투 수치 덮어쓰기)
-- 균형의 수호자: 무리의 전투 수치를 평균으로 / 역천: 점프 높이 +60%
local BALANCE_KEYS = {
	"maxHp", "atk", "def", "physRes", "magicResPct", "statusRes", "soulMax", "soulRegen", "staminaMax", "staminaRegen",
	"crit", "critDmg", "moveSpeed", "attackSpeed", "manaMult", "dodgeChance", "regenCombat",
}
local rawStats: { [Player]: { [string]: number } } = {}

local function fieldOf(player: Player): (any, string?)
	local tower = F4 and F4.towerOf(player)
	local st = tower and tower.hiddenState
	return tower, st and st.key
end

local function statOverride(player: Player, s)
	local tower, key = fieldOf(player)
	if key == "LARKAZ" then
		local raw = {}
		for _, k in BALANCE_KEYS do
			if type(s[k]) == "number" then
				raw[k] = s[k]
			end
		end
		rawStats[player] = raw
		local n = 0
		local sum = {}
		for _, p in F4.memberList(tower) do
			local r = rawStats[p]
			if r then
				n += 1
				for k, v in r do
					sum[k] = (sum[k] or 0) + v
				end
			end
		end
		if n > 1 then
			for k, v in sum do
				s[k] = v / n
			end
		end
	elseif key == "GARDEN" then
		s.jumpPower = (s.jumpPower or 50) * 1.6
	end
end

local function refreshAll(tower)
	-- 두 번: 첫 번째에 각자 원래 수치를 모으고, 두 번째에 평균을 입힌다
	for _ = 1, 2 do
		for _, p in F4.memberList(tower) do
			pcall(CombatService.refreshStats, p, false)
		end
	end
end

-- 역천: 천천히 떨어지게 위로 받치는 힘
local function setFloat(player: Player, on: boolean)
	local root = rootOf(player)
	if not root then
		return
	end
	local old = root:FindFirstChild("InverseSky")
	if old then
		old:Destroy()
	end
	local oldAtt = root:FindFirstChild("InverseSkyAtt")
	if oldAtt then
		oldAtt:Destroy()
	end
	if on then
		local att = Instance.new("Attachment")
		att.Name = "InverseSkyAtt"
		att.Parent = root
		local vf = Instance.new("VectorForce")
		vf.Name = "InverseSky"
		vf.Attachment0 = att
		vf.RelativeTo = Enum.ActuatorRelativeTo.World
		vf.ApplyAtCenterOfMass = true
		vf.Force = Vector3.new(0, root.AssemblyMass * Workspace.Gravity * 0.42, 0)
		vf.Parent = root
	end
end

local function clearPlayer(player: Player)
	rawStats[player] = nil
	if player.Parent then
		player:SetAttribute("BrandStacks", nil)
		setFloat(player, false)
		pcall(CombatService.refreshStats, player, false)
	end
end

function Hidden.cleanup(tower)
	local state = tower.hiddenState
	tower.hiddenState = nil
	tower.hiddenKey = nil
	if state then
		state.over = true
	end
	for _, p in F4.memberList(tower) do
		clearPlayer(p)
	end
end

---------------------------------------------------------------- 라르카즈의 미로(원작)
local function hasSense(player: Player): boolean
	local d = PlayerData.get(player)
	if not d then
		return false
	end
	local race = Races.list[d.race or ""]
	if race and race.bonus.detect == 1 then
		return true
	end
	return (d.skills and (d.skills.R_Grave or 0) or 0) > 0 -- 도적 「도굴꾼의 감」
end

local function buildLarkaz(tower, state)
	local rng = tower.rng
	local base = fieldBase(tower.slot)
	local cols, rows, cell, H = 9, 7, 22, LARKAZ_H
	local model = Instance.new("Model")
	model.Name = "Larkaz"
	local grid = GridMaze.new(cols, rows, cell, base)
	grid:carve(rng, 5, rows, 0.1)
	-- 방 둘: 최종 보스방(윗줄 무작위) · 아르고스 방(가운데 줄)
	local bossC = rng:NextInteger(1, cols - 1)
	grid:openBlock(bossC, 1, 2, 2)
	local argC, argR
	repeat
		argC, argR = rng:NextInteger(1, cols - 1), rng:NextInteger(3, 4)
	until math.abs(argC - bossC) >= 2 or argR >= 3
	grid:openBlock(argC, argR, 2, 2)
	-- 석실과 이어진 세 입구(남쪽 가운데 셋)
	for c = 4, 6 do
		grid.h[c][rows + 1] = false
	end
	local function inBlock(c, r, c0, r0)
		return c >= c0 and c <= c0 + 1 and r >= r0 and r <= r0 + 1
	end
	-- 숨은 공간: 바깥 벽에 붙은 막다른 칸
	local pockets = {}
	for r = 2, rows - 1 do
		for _, c in { 1, cols } do
			if #pockets < 3 and grid:isDeadEnd(c, r) and not inBlock(c, r, bossC, 1) and not inBlock(c, r, argC, argR) and rng:NextNumber() < 0.8 then
				table.insert(pockets, { c = c, r = r, key = if c == 1 then string.format("v:1:%d", r) else string.format("v:%d:%d", cols + 1, r) })
			end
		end
	end
	local width, length = cols * cell, rows * cell
	part(model, { Name = "Floor", Size = Vector3.new(width + 60, 2, length + 120), CFrame = CFrame.new(base + Vector3.new(0, -1, 20)), Color = Color3.fromRGB(64, 60, 58) })
	part(model, { Name = "Ceiling", Size = Vector3.new(width + 60, 2, length + 120), CFrame = CFrame.new(base + Vector3.new(0, H + 1, 20)), Color = STONE_DARK })
	-- 벽 + 일정 간격 횃불(원작)
	local hiddenKeys = {}
	for _, pk in pockets do
		hiddenKeys[pk.key] = pk
	end
	local n = 0
	local walls = grid:build(H, 2, function(cf, size, key)
		local w = part(model, { Name = "Wall", Size = size, CFrame = cf, Color = STONE })
		n += 1
		if n % 3 == 0 and not hiddenKeys[key] then
			local along = if size.X > size.Z then Vector3.new(0, 0, 1) else Vector3.new(1, 0, 0)
			torch(model, CFrame.new(cf.Position + along * 1.4 + Vector3.new(0, 8 - H / 2, 0)), 22)
		end
		return w
	end)
	-- 숨은 공간: 벽 너머 어두운 방(빛 없음)
	for _, pk in pockets do
		local wall = walls[pk.key]
		pk.wall = wall
		local cp = grid:cellPos(pk.c, pk.r)
		local dir = if pk.c == 1 then -1 else 1
		pk.center = cp + Vector3.new(dir * (cell / 2 + 9), 0, 0)
		part(model, { Name = "PocketFloor", Size = Vector3.new(18, 2, 18), CFrame = CFrame.new(pk.center - Vector3.new(0, 1, 0)), Color = Color3.fromRGB(40, 38, 40) })
		for _, d in { Vector3.new(0, 0, 1), Vector3.new(0, 0, -1), Vector3.new(dir, 0, 0) } do
			local size = if d.X ~= 0 then Vector3.new(2, H, 20) else Vector3.new(18, H, 2)
			part(model, { Name = "PocketWall", Size = size, CFrame = CFrame.new(pk.center + d * 9 + Vector3.new(0, H / 2, 0)), Color = STONE_DARK })
		end
		local dark = part(model, { Name = "PocketDark", Size = Vector3.new(16, H - 1, 16), CFrame = CFrame.new(pk.center + Vector3.new(0, H / 2, 0)), Color = Color3.new(0, 0, 0), Material = Enum.Material.SmoothPlastic, Transparency = 0.05, CanCollide = false, CanQuery = false })
		pk.dark = dark
	end
	-- 들어온 석실(세 입구 너머 남쪽)
	local hubC = Vector3.new(base.X, base.Y, base.Z + length / 2 + 22)
	local hubW, hubD = 3 * cell, 44
	for _, sx in { -1, 1 } do
		part(model, { Name = "HubWall", Size = Vector3.new(2, H, hubD), CFrame = CFrame.new(hubC + Vector3.new(sx * (hubW / 2 + 1), H / 2, 0)), Color = STONE })
	end
	part(model, { Name = "HubWall", Size = Vector3.new(hubW + 4, H, 2), CFrame = CFrame.new(hubC + Vector3.new(0, H / 2, hubD / 2 + 1)), Color = STONE })
	for _, sx in { -1, 1 } do
		torch(model, CFrame.new(hubC + Vector3.new(sx * (hubW / 2 - 0.4), 8, 0)), 24)
	end
	-- 쇠창살(처음엔 천장 속)
	local bars = {}
	for c = 4, 6 do
		local x = grid:cellPos(c, rows).X
		local z = base.Z + length / 2
		for i = -3, 3 do
			table.insert(bars, part(model, {
				Name = "Bar", Size = Vector3.new(0.6, H, 0.6), CFrame = CFrame.new(x + i * 2.8, base.Y + H * 1.5 + 2, z),
				Color = Color3.fromRGB(60, 58, 56), Material = Enum.Material.Metal,
			}))
		end
	end
	-- 마법진(바포메트를 부른다)
	local circle = part(model, {
		Name = "MagicCircle", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.15, 14, 14),
		CFrame = CFrame.new(hubC + Vector3.new(0, 0.08, -4)) * CFrame.Angles(0, 0, math.pi / 2),
		Color = Color3.fromRGB(150, 60, 200), Material = Enum.Material.Neon, Transparency = 0.55, CanCollide = false,
	})
	part(model, {
		Name = "MagicCircleIn", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.17, 11, 11),
		CFrame = CFrame.new(hubC + Vector3.new(0, 0.09, -4)) * CFrame.Angles(0, 0, math.pi / 2),
		Color = Color3.fromRGB(40, 36, 44), CanCollide = false,
	})
	local cpr = Instance.new("ProximityPrompt")
	cpr.ActionText = "손대기"
	cpr.ObjectText = "마법진"
	cpr.HoldDuration = 1
	cpr.MaxActivationDistance = 10
	cpr.RequiresLineOfSight = false
	cpr.Parent = circle
	-- 보스방 화로
	local bossCenter = (grid:cellPos(bossC, 1) + grid:cellPos(bossC + 1, 2)) / 2
	for _, sx in { -1, 1 } do
		local b = part(model, { Name = "Brazier", Size = Vector3.new(2.4, 3, 2.4), CFrame = CFrame.new(bossCenter + Vector3.new(sx * 14, 1.5, 0)), Color = Color3.fromRGB(50, 46, 44), Material = Enum.Material.Metal })
		local f = Instance.new("Fire")
		f.Size = 5
		f.Parent = b
		local l = Instance.new("PointLight")
		l.Color = Color3.fromRGB(255, 140, 60)
		l.Range = 26
		l.Parent = b
	end
	model.Parent = Gen.rootFolder()
	state.grid, state.nav = grid, grid:nav()
	state.bars, state.circle, state.prompt = bars, circle, cpr
	state.bossC, state.argC, state.argR, state.bossCenter = bossC, argC, argR, bossCenter
	state.pockets = pockets
	state.model = model
	return { model = model, arrive = CFrame.lookAt(hubC + Vector3.new(0, 3, 14), hubC + Vector3.new(0, 3, -10)) }
end

local function runLarkaz(tower, state)
	local rng = tower.rng
	local grid = state.grid
	local token = state
	-- 세 입구에 쇠창살이 내려온다(원작)
	task.delay(1.2, function()
		if tower.hiddenState ~= token then
			return
		end
		for _, b in state.bars do
			TweenService:Create(b, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { CFrame = b.CFrame - Vector3.new(0, H_BAR, 0) }):Play()
		end
		for _, p in F4.memberList(tower) do
			Remotes.CombatEvent:FireClient(p, { t = "shake", power = 0.35, dur = 0.6 })
		end
	end)
	-- 바이쿤두스 무리
	for _ = 1, 5 do
		local c, r = rng:NextInteger(1, grid.cols), rng:NextInteger(2, grid.rows - 1)
		local p = grid:cellPos(c, r) + Vector3.new(0, 3, 0)
		local entries = {}
		for i = 1, rng:NextInteger(1, 2) do
			table.insert(entries, { id = "Baikundus", pos = p + Vector3.new((i - 1) * 3, 0, 0) })
		end
		local g = MonsterService.spawnMixed(entries, nil, { nav = state.nav })
		for _, rec in g.members do
			F4.track(tower, rec)
		end
	end
	-- 마법진 → 바포메트 → 쇠창살이 오르고 지도(보스방까지 바닥에 빛나는 길)
	state.prompt.Triggered:Connect(function(player)
		if tower.hiddenState ~= token or not tower.members[player] or state.baphomet then
			return
		end
		state.baphomet = true
		state.prompt.Enabled = false
		TweenService:Create(state.circle, TweenInfo.new(0.6), { Transparency = 0.05 }):Play()
		local at = state.circle.Position + Vector3.new(0, 3, 0)
		F4.spawnWave(tower, { "Baphomet" }, { at }, function()
			if tower.hiddenState ~= token then
				return
			end
			for _, b in state.bars do
				TweenService:Create(b, TweenInfo.new(1.2), { CFrame = b.CFrame + Vector3.new(0, H_BAR, 0) }):Play()
			end
			TweenService:Create(state.circle, TweenInfo.new(1), { Transparency = 0.8 }):Play()
			-- 미궁 전체 지도(원작 전리품) → 보스방까지 빛나는 길
			local path = grid:path(5, grid.rows, state.bossC, 2)
			for i, node in path do
				local pos = grid:cellPos(node[1], node[2])
				task.delay(i * 0.06, function()
					if state.model.Parent then
						part(state.model, {
							Name = "MapMark", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.1, 2.2, 2.2),
							CFrame = CFrame.new(pos + Vector3.new(0, 0.06, 0)) * CFrame.Angles(0, 0, math.pi / 2),
							Color = Color3.fromRGB(150, 200, 255), Material = Enum.Material.Neon, Transparency = 0.35, CanCollide = false, CanQuery = false,
						})
					end
				end)
			end
			note(tower, "미궁 지도")
		end, 0)
	end)
	-- 방에 들어서면: 아르고스 / 라르카즈, 숨은 벽은 탐색꾼이 다가가면 드러난다
	task.spawn(function()
		local argosDone, bossDone = false, false
		local seen = {}
		while tower.hiddenState == token and not tower.dead do
			local list = F4.memberList(tower)
			if #list ~= #seen then -- 사람이 늘거나 줄면 균형을 다시 맞춘다
				seen = list
				refreshAll(tower)
			end
			for _, p in list do
				local r = rootOf(p)
				if r then
					local c, rr = grid:cellAt(r.Position)
					local inside = math.abs(r.Position.Z - grid:cellPos(c, rr).Z) < grid.cell and flat(r.Position, grid:cellPos(c, rr)) < grid.cell
					if inside and not argosDone and c >= state.argC and c <= state.argC + 1 and rr >= state.argR and rr <= state.argR + 1 then
						argosDone = true
						local at = (grid:cellPos(state.argC, state.argR) + grid:cellPos(state.argC + 1, state.argR + 1)) / 2 + Vector3.new(0, 3, 0)
						local g = F4.spawnWave(tower, { "Argos" }, { at }, function()
							if tower.hiddenState == token then
								dropEssence(rng, ESS_5_7, at) -- 원작: 정수 봉인 스크롤 등 전리품(아이템이 생기기 전까지 정수 구슬로)
							end
						end, 0)
						for _, rec in g.members do
							rec.nav = state.nav
						end
					end
					if inside and not bossDone and c >= state.bossC and c <= state.bossC + 1 and rr <= 2 then
						bossDone = true
						local at = state.bossCenter + Vector3.new(0, 3, -6)
						for _, pl in F4.memberList(tower) do
							Remotes.CombatEvent:FireClient(pl, { t = "shake", power = 0.6, dur = 1.6 })
						end
						local g = F4.spawnWave(tower, { "Larkaz" }, { at }, function()
							if tower.hiddenState ~= token then
								return
							end
							-- 세 히든 필드 중 최종 보상이 가장 좋다(원작)
							rewardChest(tower, state.model, state.bossCenter, "라르카즈의 보물", { 8, 12 }, 1, ESS_5_7)
							exitPortal(tower, state, state.model, state.bossCenter + Vector3.new(0, 0, 10))
						end, 0)
						for _, rec in g.members do
							rec.nav = state.nav
						end
					end
					-- 숨은 벽
					for _, pk in state.pockets do
						if not pk.found and pk.wall and flat(r.Position, pk.wall.Position) < 7 and hasSense(p) then
							pk.found = true
							pk.wall.CanCollide = false
							TweenService:Create(pk.wall, TweenInfo.new(0.8), { Transparency = 0.85 }):Play()
							Remotes.CombatEvent:FireClient(p, { t = "note", text = "숨은 공간" })
							fxAll({ t = "burst", pos = pk.wall.Position, r = 3, color = Color3.fromRGB(200, 200, 220), dur = 0.5 })
						end
						if pk.found and not pk.opened and flat(r.Position, pk.center) < 6 then
							pk.opened = true
							TweenService:Create(pk.dark, TweenInfo.new(1.2), { Transparency = 1 }):Play()
							local roll = rng:NextNumber()
							if roll < 0.4 then
								rewardChest(tower, state.model, pk.center, "숨은 상자", { 3, 5 }, 0.25, ESS_6_9)
							elseif roll < 0.75 then
								local g = MonsterService.spawnMixed({ { id = "Baikundus", pos = pk.center + Vector3.new(0, 3, 0) } }, nil, { nav = state.nav, eliteChance = 1 })
								for _, rec in g.members do
									F4.track(tower, rec)
									rec.target = p
								end
							else
								-- 맑은 샘: 체력·영혼력 가득(일회성 소모품 대신)
								local ch = p.Character
								local hum = ch and ch:FindFirstChildOfClass("Humanoid")
								if hum then
									hum.Health = hum.MaxHealth
								end
								local st = CombatService.getState(p)
								if st and st.stats then
									st.soul = st.stats.soulMax
								end
								fxAll({ t = "burst", pos = pk.center + Vector3.new(0, 2, 0), r = 4, color = Color3.fromRGB(140, 220, 255), dur = 0.8 })
							end
						end
					end
				end
			end
			task.wait(0.3)
		end
	end)
end

---------------------------------------------------------------- 망각의 투기장(설계)
local ARENA_R = 56

local function buildArena(tower, state)
	local base = fieldBase(tower.slot)
	local model = Instance.new("Model")
	model.Name = "Arena"
	part(model, { Name = "Sand", Shape = Enum.PartType.Cylinder, Size = Vector3.new(2, ARENA_R * 2, ARENA_R * 2), CFrame = CFrame.new(base - Vector3.new(0, 1, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color = Color3.fromRGB(150, 128, 96), Material = Enum.Material.Sand })
	part(model, { Name = "Under", Size = Vector3.new(ARENA_R * 2 + 80, 2, ARENA_R * 2 + 80), CFrame = CFrame.new(base - Vector3.new(0, 2.2, 0)), Color = STONE_DARK })
	local N = 28
	for i = 0, N - 1 do
		local a = i / N * math.pi * 2
		local dir = Vector3.new(math.cos(a), 0, math.sin(a))
		local segLen = 2 * math.pi * (ARENA_R + 1) / N + 0.6
		local isGate = math.abs(math.cos(a)) < 0.15 and math.sin(a) > 0 -- 남쪽 문
		local cf = CFrame.lookAt(base + dir * (ARENA_R + 1) + Vector3.new(0, 4, 0), base + Vector3.new(0, 4, 0))
		part(model, { Name = if isGate then "Gate" else "Wall", Size = Vector3.new(segLen, 8, 2), CFrame = cf, Color = if isGate then Color3.fromRGB(56, 50, 46) else STONE, Material = if isGate then Enum.Material.Metal else Enum.Material.Slate })
		-- 관중석 세 단과 석상 관중
		for tier = 1, 3 do
			local rr = ARENA_R + 2 + tier * 7
			local top = 6 + tier * 5
			local tcf = CFrame.lookAt(base + dir * rr + Vector3.new(0, top / 2, 0), base + Vector3.new(0, top / 2, 0))
			part(model, { Name = "Tier", Size = Vector3.new(2 * math.pi * rr / N + 1, top, 7), CFrame = tcf, Color = STONE_DARK })
			if (i + tier) % 3 == 0 then
				local sp = base + dir * rr + Vector3.new(0, top, 0)
				local look = CFrame.lookAt(sp, Vector3.new(base.X, sp.Y, base.Z))
				part(model, { Name = "StatueBody", Size = Vector3.new(1.8, 3, 1.2), CFrame = look * CFrame.new(0, 1.5, 0), Color = Color3.fromRGB(120, 116, 110) })
				part(model, { Name = "StatueHead", Shape = Enum.PartType.Ball, Size = Vector3.new(1.2, 1.2, 1.2), CFrame = look * CFrame.new(0, 3.6, 0), Color = Color3.fromRGB(120, 116, 110) })
				part(model, { Name = "StatueEyes", Size = Vector3.new(0.7, 0.12, 0.1), CFrame = look * CFrame.new(0, 3.7, -0.58), Color = Color3.fromRGB(200, 220, 255), Material = Enum.Material.Neon, CanCollide = false })
			end
		end
	end
	for i = 0, 7 do
		local a = i / 8 * math.pi * 2
		torch(model, CFrame.new(base + Vector3.new(math.cos(a), 0, math.sin(a)) * (ARENA_R - 0.6) + Vector3.new(0, 6, 0)), 40)
	end
	model.Parent = Gen.rootFolder()
	state.model = model
	state.base = base
	return { model = model, arrive = CFrame.lookAt(base + Vector3.new(0, 3, ARENA_R - 8), base + Vector3.new(0, 3, 0)) }
end

local function arenaRing(base: Vector3, n: number, rng: Random): { Vector3 }
	local list = {}
	for i = 1, n do
		local a = rng:NextNumber(0, math.pi * 2)
		if math.sin(a) > 0.8 then -- 들어온 남쪽 문 앞은 피한다
			a += math.pi
		end
		table.insert(list, base + Vector3.new(math.cos(a), 0, math.sin(a)) * rng:NextNumber(ARENA_R - 16, ARENA_R - 6) + Vector3.new(0, 3, 0))
	end
	return list
end

local function runArena(tower, state)
	local rng = tower.rng
	local token = state
	local function pool8(n: number): { string }
		local ids = {}
		local list = { "Lizardman", "LizardScout", "Frogman", "FrogShaman", "Wormstone", "IronFalcon", "SteelGuard", "OrcWarrior", "OrcArcher", "OrcShaman" }
		for _ = 1, n do
			table.insert(ids, list[rng:NextInteger(1, #list)])
		end
		return ids
	end
	local waves = {
		{ ids = pool8(8), elite = 0.2 },
		{ ids = pool8(10), elite = 1 },
		{ ids = { Floor4.RARE6, "Baikundus", "Baikundus" }, elite = 0 },
		{ ids = { Floor4.RARE5 }, elite = 0 },
	}
	local function wave(i: number)
		if tower.hiddenState ~= token then
			return
		end
		if i > #waves then
			rewardChest(tower, state.model, state.base, "투사의 상자", { 5, 8 }, 0.5, ESS_5_7)
			exitPortal(tower, state, state.model, state.base + Vector3.new(0, 0, -14))
			return
		end
		note(tower, string.format("%d / %d", i, #waves))
		for _, p in F4.memberList(tower) do
			Remotes.CombatEvent:FireClient(p, { t = "shake", power = 0.25 + i * 0.08, dur = 0.9 })
		end
		local w = waves[i]
		F4.spawnWave(tower, w.ids, arenaRing(state.base, #w.ids, rng), function()
			task.delay(4, function()
				wave(i + 1)
			end)
		end, w.elite)
	end
	task.delay(3, function()
		wave(1)
	end)
end

-- 투사의 낙인: 잡을 때마다 +1(최대 10), 맞으면 초기화
table.insert(MonsterService.killListeners, function(_rec, _damagers, top: Player?)
	if not top or not F4 then
		return
	end
	local _, key = fieldOf(top)
	if key == "ARENA" then
		local n = math.min(10, (top:GetAttribute("BrandStacks") or 0) + 1)
		top:SetAttribute("BrandStacks", n)
		Remotes.CombatEvent:FireClient(top, { t = "note", text = string.format("낙인 ×%d", n) })
	end
end)

---------------------------------------------------------------- 뒤집힌 정원(설계)
local GARDEN_SKY = Color3.fromRGB(120, 140, 190)

local function island(model: Instance, center: Vector3, radius: number, rng: Random)
	part(model, { Name = "Turf", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.2, radius * 2, radius * 2), CFrame = CFrame.new(center - Vector3.new(0, 0.6, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color = Color3.fromRGB(86, 118, 70), Material = Enum.Material.Grass })
	part(model, { Name = "Rock", Shape = Enum.PartType.Cylinder, Size = Vector3.new(5, radius * 1.9, radius * 1.9), CFrame = CFrame.new(center - Vector3.new(0, 3.6, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color = Color3.fromRGB(96, 86, 76), Material = Enum.Material.Rock })
	part(model, { Name = "RockBelow", Shape = Enum.PartType.Ball, Size = Vector3.new(radius * 1.5, radius * 1.1, radius * 1.5), CFrame = CFrame.new(center - Vector3.new(0, 6 + radius * 0.3, 0)), Color = Color3.fromRGB(84, 74, 66), Material = Enum.Material.Rock, CanCollide = false })
	-- 땅을 하늘로 여긴 자들의 정원: 나무가 섬 아래로 거꾸로 자란다
	for _ = 1, math.max(1, math.floor(radius / 6)) do
		local a = rng:NextNumber(0, math.pi * 2)
		local p = center + Vector3.new(math.cos(a), 0, math.sin(a)) * rng:NextNumber(0, radius * 0.6)
		local len = rng:NextNumber(8, 16)
		part(model, { Name = "Trunk", Size = Vector3.new(1.2, len, 1.2), CFrame = CFrame.new(p - Vector3.new(0, 6 + len / 2, 0)), Color = Color3.fromRGB(80, 60, 44), Material = Enum.Material.Wood, CanCollide = false })
		part(model, { Name = "Leaves", Shape = Enum.PartType.Ball, Size = Vector3.new(8, 7, 8), CFrame = CFrame.new(p - Vector3.new(0, 6 + len + 2, 0)), Color = Color3.fromRGB(150, 110, 170), Material = Enum.Material.Grass, CanCollide = false })
	end
	-- 위쪽엔 꽃·풀 몇 포기
	for _ = 1, math.floor(radius / 4) do
		local a = rng:NextNumber(0, math.pi * 2)
		local p = center + Vector3.new(math.cos(a), 0, math.sin(a)) * rng:NextNumber(2, radius - 2)
		part(model, { Name = "Flower", Shape = Enum.PartType.Ball, Size = Vector3.new(0.7, 0.7, 0.7), CFrame = CFrame.new(p + Vector3.new(0, 0.5, 0)), Color = Color3.fromRGB(230, 150, 200), Material = Enum.Material.Neon, CanCollide = false, CanQuery = false })
	end
end

local function buildGarden(tower, state)
	local rng = tower.rng
	local base = fieldBase(tower.slot)
	local model = Instance.new("Model")
	model.Name = "Garden"
	-- 섬 사슬: 남쪽 첫 섬 → 지그재그로 북쪽 → 정원지기의 큰 섬
	local islands = {}
	local pos = base + Vector3.new(0, 0, 130)
	table.insert(islands, { pos = pos, r = 16 })
	for i = 1, 6 do
		local gap = rng:NextNumber(15, 20)
		local side = if i % 2 == 0 then 1 else -1
		local r = rng:NextNumber(10, 15)
		local prev = islands[#islands]
		local dir = Vector3.new(side * rng:NextNumber(0.3, 0.6), 0, -1).Unit
		local np = prev.pos + dir * (prev.r + gap + r) + Vector3.new(0, rng:NextNumber(-2, 4), 0)
		table.insert(islands, { pos = np, r = r })
	end
	local last = islands[#islands]
	local bossPos = last.pos + Vector3.new(0, 2, -(last.r + 18 + 30))
	table.insert(islands, { pos = bossPos, r = 30, boss = true })
	for _, isl in islands do
		island(model, isl.pos, isl.r, rng)
	end
	-- 머리 위 멀리 「땅」(뒤집힌 하늘), 발밑 멀리 구름
	part(model, { Name = "EarthAbove", Size = Vector3.new(700, 6, 700), CFrame = CFrame.new(base + Vector3.new(0, 150, -40)), Color = Color3.fromRGB(56, 46, 40), Material = Enum.Material.Ground, CanCollide = false })
	for _ = 1, 14 do
		local p = base + Vector3.new(rng:NextNumber(-220, 220), -90 - rng:NextNumber(0, 20), rng:NextNumber(-300, 200))
		part(model, { Name = "Cloud", Shape = Enum.PartType.Ball, Size = Vector3.new(rng:NextNumber(40, 80), rng:NextNumber(10, 18), rng:NextNumber(30, 60)), CFrame = CFrame.new(p), Color = Color3.fromRGB(226, 228, 240), Material = Enum.Material.SmoothPlastic, Transparency = 0.35, CanCollide = false, CanQuery = false })
	end
	-- 정원 등불(섬마다)
	for _, isl in islands do
		local lp = part(model, { Name = "Lantern", Shape = Enum.PartType.Ball, Size = Vector3.new(1.2, 1.2, 1.2), CFrame = CFrame.new(isl.pos + Vector3.new(isl.r * 0.6, 3, 0)), Color = Color3.fromRGB(255, 210, 150), Material = Enum.Material.Neon, CanCollide = false })
		local l = Instance.new("PointLight")
		l.Color = lp.Color
		l.Range = 22
		l.Brightness = 1.2
		l.Parent = lp
	end
	model.Parent = Gen.rootFolder()
	state.model, state.islands, state.base = model, islands, base
	state.checkpoint = {}
	local first = islands[1].pos
	return { model = model, arrive = CFrame.lookAt(first + Vector3.new(0, 3, 6), islands[2].pos + Vector3.new(0, 3, 0)) }
end

local function runGarden(tower, state)
	local rng = tower.rng
	local token = state
	for _, p in F4.memberList(tower) do
		setFloat(p, true)
	end
	-- 섬마다 마녀의 숲 몬스터
	local POOL = { "Dryad", "CarnivaroHound", "CarnivaroHound", "HalfTroll", "Dryad" }
	for i = 2, #state.islands - 1 do
		local isl = state.islands[i]
		local entries = {}
		for k = 1, rng:NextInteger(1, 2) do
			local a = rng:NextNumber(0, math.pi * 2)
			table.insert(entries, { id = POOL[rng:NextInteger(1, #POOL)], pos = isl.pos + Vector3.new(math.cos(a), 0, math.sin(a)) * (isl.r * 0.4) + Vector3.new(0, 3 + k * 0.1, 0) })
		end
		local g = MonsterService.spawnMixed(entries, nil, { noNav = true })
		for _, rec in g.members do
			F4.track(tower, rec)
		end
	end
	local bossIsl = state.islands[#state.islands]
	local bossDone = false
	task.spawn(function()
		while tower.hiddenState == token and not tower.dead do
			for _, p in F4.memberList(tower) do
				local r = rootOf(p)
				if r and not r:FindFirstChild("InverseSky") then -- 늦게 합류한 사람·다시 태어난 몸
					setFloat(p, true)
					pcall(CombatService.refreshStats, p, false)
				end
				if r then
					-- 마지막으로 밟은 섬 기억 → 떨어지면 그 섬으로(조금 아프다)
					for i, isl in state.islands do
						if flat(r.Position, isl.pos) < isl.r and math.abs(r.Position.Y - isl.pos.Y) < 8 then
							state.checkpoint[p] = i
						end
					end
					if r.Position.Y < state.base.Y - 35 or flat(r.Position, state.base) > 420 then -- 아래로 떨어지거나 멀리 떠내려가면
						local isl = state.islands[state.checkpoint[p] or 1]
						local ch = p.Character
						if ch then
							ch:PivotTo(CFrame.new(isl.pos + Vector3.new(0, 4, 0)))
							r.AssemblyLinearVelocity = Vector3.zero
						end
						local hum = ch and ch:FindFirstChildOfClass("Humanoid")
						if hum and MonsterService.damagePlayer then
							MonsterService.damagePlayer(p, hum.MaxHealth * 0.08, isl.pos, { trap = true })
						end
					end
					if not bossDone and flat(r.Position, bossIsl.pos) < bossIsl.r and math.abs(r.Position.Y - bossIsl.pos.Y) < 10 then
						bossDone = true
						for _, pl in F4.memberList(tower) do
							Remotes.CombatEvent:FireClient(pl, { t = "shake", power = 0.5, dur = 1.4 })
						end
						F4.spawnWave(tower, { "Gardener" }, { bossIsl.pos + Vector3.new(0, 3, -12) }, function()
							if tower.hiddenState ~= token then
								return
							end
							rewardChest(tower, state.model, bossIsl.pos, "정원의 상자", { 5, 8 }, 0.5, ESS_5_7)
							exitPortal(tower, state, state.model, bossIsl.pos + Vector3.new(0, 0, -14))
						end, 0)
					end
				end
			end
			task.wait(0.25)
		end
	end)
end

---------------------------------------------------------------- 들어가기
local BUILD = { LARKAZ = buildLarkaz, ARENA = buildArena, GARDEN = buildGarden }
local RUN = { LARKAZ = runLarkaz, ARENA = runArena, GARDEN = runGarden }
local EFFECT = { LARKAZ = "균형의 수호자", ARENA = "투사의 낙인", GARDEN = "역천" }

function Hidden.enter(tower, key: string)
	tower.token += 1
	F4.clearMonsters(tower)
	local state = { key = key, over = false }
	tower.hiddenState = state
	tower.hiddenKey = key
	tower.phase = "hidden"
	local area = BUILD[key](tower, state)
	F4.setArea(tower, area)
	F4.setZone(tower, key)
	F4.refreshName(tower)
	for _, p in F4.memberList(tower) do
		Remotes.CombatEvent:FireClient(p, { t = "note", text = "필드 효과 · " .. EFFECT[key] })
		if key == "ARENA" then
			p:SetAttribute("BrandStacks", 0)
		end
	end
	refreshAll(tower)
	RUN[key](tower, state)
end

-- 무리를 떠난 사람(귀환·쓰러짐 등)은 필드 효과를 걷는다
function Hidden.memberLeft(player: Player)
	clearPlayer(player)
end

function Hidden.init(floor4Service)
	F4 = floor4Service
	F4.hidden = Hidden
	CombatService.statOverride = statOverride
	CombatService.onHurt = function(player: Player, _amount: number)
		if (player:GetAttribute("BrandStacks") or 0) > 0 then
			local _, key = fieldOf(player)
			if key == "ARENA" then
				player:SetAttribute("BrandStacks", 0)
			end
		end
	end
	Players.PlayerRemoving:Connect(function(player)
		rawStats[player] = nil
	end)
end

return Hidden
