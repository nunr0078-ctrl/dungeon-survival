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
--   12-25 원작대로 고침(사용자 확정): 숨은 석실에 들어서면 횃불이 한꺼번에 켜지고 마법진에서 중간 보스가 나온다(바포메트 → 지도, 아르고스 → 전리품).
--     한가운데 육각형 보스방에 들어서면 세 입구에 쇠창살이 내려오고, 문양이 빛나는 돌문이 열리며 라르카즈가 나온다. 이기면 돌문 안쪽 토굴의 붉은 보석 「절제된 소망」
--   설계: 미로 크기, 지도 = 보스방까지 바닥에 빛나는 길, 정수 봉인 스크롤 → 정수 구슬(아이템이 생기면 스크롤로), 숨은 공간을 찾는 사람 = 감지 종족·「도굴꾼의 감」, 숨은 공간 보상 셋,
--     보석에 손대면 보상(한 사람에 한 번), 쇠창살 밖에 남은 사람은 창살을 들추고 들어갈 수 있음
--   짓는 것은 Floor4Fields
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
local PortalGate = require(script.Parent.PortalGate)
local Gen = require(script.Parent.Floor4Generator)
local Fields = require(script.Parent.Floor4Fields)
local K = require(script.Parent.Floor4Kit)

local Hidden = {}
local F4: any = nil -- Floor4Service (init 에서)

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
local function rewardChest(tower, parent: Instance, at: Vector3, title: string, ms: { number }, essChance: number, essList: { string }, look: Vector3?)
	local model, pr = Gen.chest(parent, at, title, look)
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
		Gen.openChest(model)
		local all = true
		for _, p in F4.memberList(tower) do
			if not claimed[p] then
				all = false
			end
		end
		if all then
			pr.Enabled = false
		end
	end)
	return model
end

-- 필드를 마치면 나가는 포탈: 탑의 다음 단계로
local function exitPortal(tower, state, parent: Instance, center: Vector3, off: number) -- 가운데에서 앞뒤로 off 만큼 떨어져 가운데를 봄
	local at = center + Vector3.new(0, 0, off)
	local gate = PortalGate.stand("ExitPortal", at, center, 4, parent, true)
	local nextStage = math.min(tower.stage + 1, Floor4.STAGES)
	local pr = Instance.new("ProximityPrompt")
	pr.ActionText = "오르기"
	pr.ObjectText = string.format("%s · %d단계", Floor4.NAME, nextStage)
	pr.HoldDuration = 0.5
	pr.MaxActivationDistance = 10
	pr.RequiresLineOfSight = false
	pr.Parent = gate
	DungeonRun.addWaitPrompt(gate)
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

local function shake(tower, power: number, dur: number)
	for _, p in F4.memberList(tower) do
		Remotes.CombatEvent:FireClient(p, { t = "shake", power = power, dur = dur })
	end
end

local function buildLarkaz(tower, state)
	local L = Fields.larkaz(tower.slot, tower.rng)
	state.L, state.model, state.grid, state.nav = L, L.model, L.grid, L.nav
	return { model = L.model, arrive = L.arrive }
end

local function runLarkaz(tower, state)
	local rng = tower.rng
	local L, grid, hall = state.L, state.grid, state.L.hall
	local token = state
	-- 바이쿤두스 무리
	for _ = 1, 6 do
		local c, r
		repeat
			c, r = rng:NextInteger(1, grid.cols), rng:NextInteger(1, grid.rows - 1)
		until not grid.skip[c * 100 + r]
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
	-- 미궁 전체 지도(원작: 바포메트의 전리품) → 보스방 입구까지 바닥에 빛나는 길
	local function showMap(room)
		local best
		for _, g in { { 2, 4 }, { 8, 4 }, { 5, 8 } } do
			local path = grid:path(room.cell[1], room.cell[2], g[1], g[2])
			if not best or #path < #best then
				best = path
			end
		end
		for i, node in best do
			local pos = grid:cellPos(node[1], node[2])
			task.delay(i * 0.09, function()
				if state.model.Parent then
					-- 길목마다 촛대가 하나씩 켜지며 보스방까지 이어짐
					K.prop("CandleStand", CFrame.new(pos) * CFrame.Angles(0, i * 1.9, 0), state.model, 0.62, { solid = false })
					K.fire(pos + Vector3.new(0, 6, 0), state.model, "candle", 1.6, 150, 1.3)
				end
			end)
		end
		K.prop("MazeMap", room.map, L.decor, 0.9)
		fxAll({ t = "burst", pos = room.map.Position, r = 5, color = Color3.fromRGB(255, 196, 120), dur = 0.7 })
		note(tower, "미궁 지도")
	end
	-- 숨은 석실: 들어서는 순간 횃불이 한꺼번에 켜지고, 마법진이 빛나며 중간 보스
	local function wake(room)
		room.awake = true
		for _, at in room.torches do
			K.fire(at, L.decor, "torch", 1.1, 130, 0.42, Color3.fromRGB(255, 194, 140))
		end
		shake(tower, 0.3, 0.7)
		task.wait(1.1)
		if tower.hiddenState ~= token then
			return
		end
		K.glow(room.circle, Color3.fromRGB(226, 46, 40))
		local lamp = K.light(L.decor, room.center + Vector3.new(0, 3, 0), Color3.fromRGB(255, 52, 40), 34, 1.1)
		shake(tower, 0.55, 1.4)
		task.wait(1.3)
		if tower.hiddenState ~= token then
			return
		end
		local at = room.center + Vector3.new(0, 3, 0)
		local g = F4.spawnWave(tower, { room.kind }, { at }, function()
			if tower.hiddenState ~= token then
				return
			end
			K.glow(room.circle, nil)
			lamp:Destroy()
			if room.kind == "Baphomet" then
				showMap(room)
			else
				dropEssence(rng, ESS_5_7, at) -- 원작: 정수 봉인 스크롤 등 전리품(아이템이 생기기 전까지 정수 구슬로)
			end
		end, 0)
		for _, rec in g.members do
			rec.nav = state.nav
		end
	end
	-- 육각형 보스방
	local function setBars(down: boolean)
		for _, g in hall.gates do
			K.move(g.bars, { slide = Vector3.new(0, if down then -24.6 else 24.6, 0), dur = if down then 0.42 else 2, ease = if down then "Bounce" else "Quad", dir = if down then "Out" else "InOut" })
			g.stop.CanCollide = down
		end
	end
	local function boss()
		setBars(true) -- 세 입구에 쇠창살(원작)
		shake(tower, 0.6, 0.7)
		-- 창살 밖에 남은 사람은 들추고 들어온다
		for _, g in hall.gates do
			local a = K.solid(L.shell, Vector3.new(6, 6, 1), g.at(0, 5, 6))
			a.CanCollide, a.CanQuery = false, false
			local pr = K.prompt(a, "들추기", "쇠창살", 9, 1)
			g.prompt = pr
			pr.Triggered:Connect(function(player)
				local r = rootOf(player)
				if r and tower.members[player] and flat(r.Position, hall.center) > hall.r and player.Character then
					player.Character:PivotTo(g.at(0, 3, -8))
				end
			end)
		end
		task.wait(1.5)
		if tower.hiddenState ~= token then
			return
		end
		-- 문양이 빛나는 돌문이 열린다(원작)
		for _, g in hall.glows do
			K.glow(g, Color3.fromRGB(255, 122, 44))
		end
		K.light(L.decor, hall.front + Vector3.new(0, 10, 0), Color3.fromRGB(255, 120, 50), 44, 1.8)
		shake(tower, 0.45, 2.4)
		task.wait(1.2)
		K.move(hall.left, { hinge = hall.hingeL, angle = 98, dur = 2.6 })
		K.move(hall.right, { hinge = hall.hingeR, angle = -98, dur = 2.6 })
		task.wait(1.5)
		if tower.hiddenState ~= token then
			return
		end
		hall.block.CanCollide = false
		hall.block:SetAttribute("CamBlock", nil)
		for _, l in L.gemLight:GetDescendants() do
			if l:IsA("Light") then
				l.Enabled = true -- 토굴의 붉은 보석 빛이 새어 나옴
			end
		end
		shake(tower, 0.8, 1.6)
		local g = F4.spawnWave(tower, { "Larkaz" }, { hall.front }, function()
			if tower.hiddenState ~= token then
				return
			end
			setBars(false)
			for _, gt in hall.gates do
				gt.prompt.Enabled = false
			end
			-- 돌문 안쪽 토굴의 붉은 보석 「절제된 소망」(원작). 세 히든 필드 중 최종 보상이 가장 좋다
			local a = K.solid(L.shell, Vector3.new(3, 3, 3), CFrame.new(L.gemAt - Vector3.new(0, 3, 0)))
			a.CanCollide, a.CanQuery = false, false
			local pr = K.prompt(a, "손대기", "절제된 소망", 13, 1.2)
			local claimed, left = {}, nil
			pr.Triggered:Connect(function(player)
				if not tower.members[player] or claimed[player] then
					return
				end
				claimed[player] = true
				giveManastone(player, rng:NextInteger(8, 12))
				fxAll({ t = "burst", pos = L.gemAt, r = 7, color = Color3.fromRGB(255, 60, 66), dur = 0.9 })
				if not left then
					left = true
					dropEssence(rng, ESS_5_7, L.altar + Vector3.new(0, 1, 10))
					exitPortal(tower, state, L.model, hall.center, 14)
				end
				for _, p in F4.memberList(tower) do
					if not claimed[p] then
						return
					end
				end
				pr.Enabled = false
			end)
		end, 0)
		for _, rec in g.members do
			rec.nav = false -- 트인 방 안에서는 곧장
		end
	end

	task.spawn(function()
		local bossDone = false
		local seen = {}
		while tower.hiddenState == token and not tower.dead do
			local list = F4.memberList(tower)
			if #list ~= #seen then -- 사람이 늘거나 줄면 균형을 다시 맞춘다
				seen = list
				refreshAll(tower)
			end
			for _, p in list do
				local r = rootOf(p)
				if not r then
					continue
				end
				for _, room in L.rooms do
					if not room.awake and flat(r.Position, room.center) < 30 and math.abs(r.Position.X - room.center.X) < 25 then
						task.spawn(wake, room)
					end
				end
				if not bossDone and flat(r.Position, hall.center) < 36 then
					bossDone = true
					task.spawn(boss)
				end
				-- 숨은 벽: 탐색꾼이 다가가면 드러난다
				for _, pk in L.pockets do
					if not pk.found and pk.wall and flat(r.Position, pk.wall.Position) < 10 and hasSense(p) then
						pk.found = true
						pk.wall.CanCollide = false
						TweenService:Create(pk.wall, TweenInfo.new(0.8), { Transparency = 0.85 }):Play()
						Remotes.CombatEvent:FireClient(p, { t = "note", text = "숨은 공간" })
						fxAll({ t = "burst", pos = pk.wall.Position - Vector3.new(0, 8, 0), r = 5, color = Color3.fromRGB(200, 200, 220), dur = 0.5 })
					end
					if pk.found and not pk.opened and flat(r.Position, pk.center) < 8 then
						pk.opened = true
						TweenService:Create(pk.dark, TweenInfo.new(1.2), { Transparency = 1 }):Play()
						local roll = rng:NextNumber()
						if roll < 0.4 then
							rewardChest(tower, state.model, pk.center, "숨은 상자", { 3, 5 }, 0.25, ESS_6_9, r.Position - pk.center)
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
			task.wait(0.25)
		end
	end)
end

---------------------------------------------------------------- 망각의 투기장(설계)
local ARENA_R = Fields.ARENA_R

local function buildArena(tower, state)
	local A = Fields.arena(tower.slot, tower.rng)
	state.A, state.model, state.base = A, A.model, A.base
	return { model = A.model, arrive = A.arrive }
end

-- 북 · 동 · 서쪽 쇠문 앞에서 나온다(남쪽은 들어온 문)
local function arenaRing(state, n: number, rng: Random): { Vector3 }
	local list = {}
	for i = 1, n do
		local gate = state.A.gates[({ 1, 2, 4 })[(i - 1) % 3 + 1]]
		local a = math.rad(gate.deg + rng:NextNumber(-13, 13))
		table.insert(list, state.base + Vector3.new(math.sin(a), 0, -math.cos(a)) * rng:NextNumber(ARENA_R - 18, ARENA_R - 9) + Vector3.new(0, 3, 0))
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
			rewardChest(tower, state.model, state.base, "투사의 상자", { 5, 8 }, 0.5, ESS_5_7, Vector3.new(0, 0, 1))
			exitPortal(tower, state, state.model, state.base, -14)
			return
		end
		note(tower, string.format("%d / %d", i, #waves))
		for _, p in F4.memberList(tower) do
			Remotes.CombatEvent:FireClient(p, { t = "shake", power = 0.25 + i * 0.08, dur = 0.9 })
		end
		-- 쇠문이 오르내리며 몬스터가 나온다
		for _, k in { 1, 2, 4 } do
			local bars = state.A.gates[k].bars
			K.move(bars, { slide = Vector3.new(0, 15, 0), dur = 0.7 })
			task.delay(2.6, function()
				if state.model.Parent then
					K.move(bars, { slide = Vector3.new(0, -15, 0), dur = 0.5, ease = "Bounce", dir = "Out" })
				end
			end)
		end
		task.wait(0.6)
		if tower.hiddenState ~= token then
			return
		end
		local w = waves[i]
		F4.spawnWave(tower, w.ids, arenaRing(state, #w.ids, rng), function()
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

local function buildGarden(tower, state)
	local G = Fields.garden(tower.slot, tower.rng)
	state.model, state.islands, state.base = G.model, G.islands, G.base
	state.checkpoint = {}
	return { model = G.model, arrive = G.arrive }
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
					if r.Position.Y < state.base.Y - 45 or flat(r.Position, state.base) > 520 then -- 아래로 떨어지거나 멀리 떠내려가면
						local isl = state.islands[state.checkpoint[p] or 1]
						local ch = p.Character
						if ch then
							ch:PivotTo(CFrame.new(isl.pos + (if isl.boss then Vector3.new(0, 4, 20) else Vector3.new(0, 4, 0))))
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
						F4.spawnWave(tower, { "Gardener" }, { bossIsl.pos + Vector3.new(-6, 3, -7) }, function()
							if tower.hiddenState ~= token then
								return
							end
							rewardChest(tower, state.model, bossIsl.pos, "정원의 상자", { 5, 8 }, 0.5, ESS_5_7, Vector3.new(0, 0, 1))
							exitPortal(tower, state, state.model, bossIsl.pos + Vector3.new(18, 0, 0), 4)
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
