-- 훈련장(광장): 원작의 「반복된 훈련 → 육체 +1」. 허수아비를 치거나 그 옆에서 구르면 훈련 횟수가 쌓인다.
-- 300회마다 많이 쓴 쪽 스탯 +1 — 가까이서 친 횟수 → 근력, 멀리서 맞힌 횟수 → 민첩성, 구르기 → 지구력.
-- 한도: 하루 +2, 캐릭터 평생 +30 (기획서 「스탯·성장」 탭). 대련(1:1)은 7단계 PvP 때 붙인다.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Stats = require(ReplicatedStorage.Shared.Config.Stats)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local PlayerData = require(script.Parent.PlayerData)

local TrainingService = {}

TrainingService.REPS = 300 -- 이 횟수마다 +1
TrainingService.DAILY_MAX = 2
TrainingService.LIFE_MAX = 30
TrainingService.MELEE_RANGE = 10 -- 이 안에서 친 것은 근력, 밖은 민첩성
TrainingService.DODGE_RANGE = 15 -- 허수아비 이 거리 안에서 구르면 지구력
TrainingService.REP_GAP = 0.2 -- 광역 공격이 여러 허수아비를 동시에 쳐도 한 번만 세게

-- 광장 훈련장 위치(명예의 전당과 신전 사이 빈터)
TrainingService.CENTER = Vector3.new(30, 0, 46)
TrainingService.OFFSETS = { Vector3.new(-8, 0, 0), Vector3.new(0, 0, 4), Vector3.new(8, 0, 0) }

local dummies = {}
local lastRep: { [Player]: number } = {}
local warned: { [Player]: string } = {}

local function today(): string
	return os.date("!%Y-%m-%d") :: string
end

local function notify(player: Player, text: string, kind: string?)
	Remotes.Notify:FireClient(player, text, kind)
end

-- 훈련 1회
function TrainingService.rep(player: Player, statId: string, force: boolean?)
	local d = PlayerData.get(player)
	if not d or d.job == "" then
		return
	end
	local now = os.clock()
	if not force and now - (lastRep[player] or 0) < TrainingService.REP_GAP then
		return
	end
	lastRep[player] = now
	local t = d.training
	if t.day ~= today() then
		t.day = today()
		t.today = 0
	end
	if t.total >= TrainingService.LIFE_MAX then
		if warned[player] ~= "life" then
			warned[player] = "life"
			notify(player, "더 이상 훈련으로는 늘지 않는다 (평생 한도)", "warn")
		end
		return
	end
	if t.today >= TrainingService.DAILY_MAX then
		if warned[player] ~= t.day then
			warned[player] = t.day
			notify(player, "오늘 훈련은 충분하다 (하루 한도)", "warn")
		end
		return
	end
	local gained = nil
	PlayerData.update(player, function(data)
		local tr = data.training
		tr.counts[statId] = (tr.counts[statId] or 0) + 1
		tr.reps += 1
		if tr.reps >= TrainingService.REPS then
			local best, bestN = "str", -1
			for sid, n in tr.counts do
				if n > bestN then
					best, bestN = sid, n
				end
			end
			tr.reps = 0
			tr.counts = {}
			tr.today += 1
			tr.total += 1
			data.stats.train[best] = (data.stats.train[best] or 0) + 1
			gained = best
		end
	end)
	local reps = d.training.reps
	if gained then
		PlayerData.bumpStats(player)
		notify(player, "[훈련] 반복된 훈련으로 " .. Stats.list[gained].name .. " 수치가 영구적으로 +1 상승", "reward")
		notify(player, string.format("오늘 %d/%d · 평생 %d/%d", d.training.today, TrainingService.DAILY_MAX, d.training.total, TrainingService.LIFE_MAX), "info")
		task.spawn(PlayerData.save, player)
	elseif reps % 100 == 0 then
		notify(player, string.format("훈련 %d / %d", reps, TrainingService.REPS), "info")
	end
end

-- 허수아비를 쳤을 때(MonsterService가 부름)
local function onDummyHit(player: Player, rec, _amount: number)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local d = Vector3.new(root.Position.X - rec.root.Position.X, 0, root.Position.Z - rec.root.Position.Z).Magnitude
	TrainingService.rep(player, if d <= TrainingService.MELEE_RANGE then "str" else "agi")
end

-- 구르기(CombatService가 부름): 허수아비 근처면 지구력 훈련
function TrainingService.onDodge(player: Player, pos: Vector3)
	for _, rec in dummies do
		if (rec.root.Position - pos).Magnitude <= TrainingService.DODGE_RANGE then
			TrainingService.rep(player, "endurance")
			return
		end
	end
end

local function floorY(pos: Vector3): number
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { Workspace:FindFirstChild("Monsters") or Workspace.Terrain }
	local hit = Workspace:Raycast(pos + Vector3.new(0, 30, 0), Vector3.new(0, -80, 0), params)
	return hit and hit.Position.Y or pos.Y
end

function TrainingService.start(MonsterService)
	MonsterService.onDummyHit = onDummyHit
	for _, off in TrainingService.OFFSETS do
		local p = TrainingService.CENTER + off
		local rec = MonsterService.spawn("Dummy", Vector3.new(p.X, floorY(p), p.Z))
		-- 땅에 고정하고 광장 가운데(분수) 쪽을 보게, 기둥 밑동이 바닥에 닿게
		local y = floorY(p)
		rec.root.Anchored = true
		local piv = rec.model:GetPivot()
		rec.model:PivotTo(CFrame.lookAt(piv.Position, Vector3.new(0, piv.Y, 0)))
		local cf, size = rec.model:GetBoundingBox()
		rec.model:PivotTo(rec.model:GetPivot() + Vector3.new(0, y - (cf.Y - size.Y / 2), 0))
		table.insert(dummies, rec)
	end
	-- 「훈련장」 팻말
	local sign = Instance.new("Part")
	sign.Name = "TrainingSign"
	sign.Anchored = true
	sign.CanCollide = false
	sign.Size = Vector3.new(0.4, 6, 0.4)
	sign.Color = Color3.fromRGB(110, 78, 48)
	sign.Material = Enum.Material.Wood
	local sp = TrainingService.CENTER + Vector3.new(0, 0, 9)
	sign.Position = Vector3.new(sp.X, floorY(sp) + 3, sp.Z)
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(160, 40)
	bb.StudsOffset = Vector3.new(0, 4, 0)
	bb.MaxDistance = 80
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Text = "훈련장"
	label.TextSize = 26
	label.TextColor3 = Color3.fromRGB(214, 180, 108)
	label.TextStrokeTransparency = 0.3
	label.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Bold)
	label.Parent = bb
	bb.Parent = sign
	sign.Parent = Workspace:FindFirstChild("Plaza") or Workspace
	Workspace:SetAttribute("TrainingGround", TrainingService.CENTER)

	game:GetService("Players").PlayerRemoving:Connect(function(p)
		lastRep[p] = nil
		warned[p] = nil
	end)
end

return TrainingService
