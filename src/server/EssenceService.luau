-- 정수: 드롭(빛나는 구슬) → 줍기(정수 가방) → 흡수(칸·중복 확인, 스탯·패시브·액티브) → 신전에서 지우기(마석)
-- 기획서 「정수 목록」 탭 규칙. 정수는 드롭으로만 얻고 돈으로 팔지 않는다(흡수 전에는 거래 가능 — 7단계).
-- 마석 드롭(정수 지우기·강화 재료)도 여기서 처리한다. 레벨업 로그(영혼력·정수 칸)도 여기서 띄운다.
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Essences = require(ReplicatedStorage.Shared.Config.Essences)
local Monsters = require(ReplicatedStorage.Shared.Config.Monsters)
local Manastones = require(ReplicatedStorage.Shared.Config.Manastones)
local EssenceEnh = require(ReplicatedStorage.Shared.Config.EssenceEnh)
local Progression = require(ReplicatedStorage.Shared.Config.Progression)
local Races = require(ReplicatedStorage.Shared.Config.Races)
local Stats = require(ReplicatedStorage.Shared.Config.Stats)
local StatCalc = require(ReplicatedStorage.Shared.StatCalc)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local PlayerData = require(script.Parent.PlayerData)
local CodexService = require(script.Parent.CodexService)
local AchievementService = require(script.Parent.AchievementService)

local EssenceService = {}

local INV_MAX = 20 -- 흡수 전 정수 가방 최대
local ORB_LIFE = 120 -- 바닥 구슬이 사라지기까지(초)
local TEMPLE_RANGE = 26 -- 표시를 누를 수 있는 16칸 + 여유

local orbFolder: Folder

local function notify(player: Player, text: string, kind: string?)
	Remotes.Notify:FireClient(player, text, kind)
end

local function statLine(essenceId: string): string
	local e = Essences.list[essenceId]
	local parts = {}
	for _, sid in Stats.order do
		local v = e.statIds[sid]
		if v then
			table.insert(parts, string.format("%s %+d", Stats.list[sid].name, v))
		end
	end
	return table.concat(parts, " · ")
end
EssenceService.statLine = statLine

local function slotsOpen(d, adding): number
	local n = math.max(d.essenceSlotMax or 1, Progression.essenceSlots(d.level))
	-- [부정한 자](캠보르미어 정수, 원작): 정수 최대치가 −1로 줄어든다
	local function unholy(e)
		return e and e.passive and e.passive.fx and e.passive.fx.unholy
	end
	local has = unholy(adding)
	for _, ess in d.essences do
		has = has or unholy(Essences.list[ess.id])
	end
	return if has then math.max(1, n - 1) else n
end

---------------------------------------------------------------- 드롭·구슬
-- 드롭률 = 등급 기본(일반 0.5% · 정예 3% · 수호자 33%) × 행운 × 부스트(Workspace 속성 EssenceDropMult)
local function dropChance(def, player: Player?): number
	local base = def.essenceDrop or Essences.DROP[def.rank or "normal"] or 0 -- essenceDrop: 몬스터별 드롭률(오크 히어로 3%)
	local mult = (Workspace:GetAttribute("EssenceDropMult") or 1) * (def.lootMult or 1) -- lootMult: 수를 줄인 일반 몬스터 보상 ×2(12-10)
	local d = player and PlayerData.get(player)
	if d then
		local totals = StatCalc.totals(d)
		mult *= math.max(0.5, 1 + (totals.luck or 0) * 0.005)
		mult *= 1 + StatCalc.passives(d).essenceDrop -- 정수 패시브 「희귀종」(니바로크)
		local grave = d.skills and d.skills.R_Grave -- 도적 패시브 「도굴꾼의 감」: 드롭 랭크당 +3%
		if grave then
			mult *= 1 + 0.03 * grave
		end
	end
	if player and player:GetAttribute("Pass_EssenceDrop2x") then -- 정수 드롭률 2배 게임패스(12-11 8단계)
		mult *= 2
	end
	return math.min(1, base * mult)
end
EssenceService.dropChance = dropChance

function EssenceService.spawnOrb(essenceId: string, color: number, pos: Vector3)
	local e = Essences.list[essenceId]
	if not e then
		return nil
	end
	local c = e.colors[color] or e.colors[1]
	local orb = Instance.new("Part")
	orb.Name = "EssenceOrb"
	orb.Shape = Enum.PartType.Ball
	orb.Size = Vector3.new(1.3, 1.3, 1.3)
	orb.Material = Enum.Material.Neon
	orb.Color = c.color
	orb.Anchored = true
	orb.CanCollide = false
	orb.CanQuery = false
	orb.CanTouch = false
	orb.CFrame = CFrame.new(pos + Vector3.new(0, 1.2, 0))
	orb:SetAttribute("EssenceId", essenceId)
	orb:SetAttribute("Color", color)
	local light = Instance.new("PointLight")
	light.Color = c.color
	light.Range = 10
	light.Brightness = 2
	light.Parent = orb
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "줍기"
	prompt.ObjectText = e.name .. "의 정수"
	prompt.HoldDuration = 0 -- 12-23 「가끔 안 먹어진다」: 0.3초를 눌러야 해서 톡 누르면 안 주워졌다 → 바로 줍기
	prompt.MaxActivationDistance = 8
	prompt.RequiresLineOfSight = false
	prompt.Parent = orb
	orb.Parent = orbFolder
	TweenService:Create(orb, TweenInfo.new(1.2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {
		CFrame = orb.CFrame + Vector3.new(0, 0.6, 0),
	}):Play()
	prompt.Triggered:Connect(function(player)
		EssenceService.pickup(player, orb)
	end)
	task.delay(ORB_LIFE, function()
		if orb.Parent then
			orb:Destroy()
		end
	end)
	return orb
end

-- 정수 가방에 넣고 클라이언트에 「흡수할까?」를 묻게 한다
function EssenceService.give(player: Player, essenceId: string, color: number): boolean
	local d = PlayerData.get(player)
	if not d or not Essences.list[essenceId] then
		return false
	end
	if #d.essenceInv >= INV_MAX then
		notify(player, "정수 가방이 가득 찼다", "warn")
		return false
	end
	local item = { uid = HttpService:GenerateGUID(false), id = essenceId, color = color }
	PlayerData.update(player, function(data)
		table.insert(data.essenceInv, item)
	end)
	notify(player, "정수 획득 · " .. Essences.list[essenceId].name .. "의 정수", "reward")
	CodexService.essenceSeen(player, essenceId) -- 도감 정수 쪽 채우기
	Remotes.EssenceGot:FireClient(player, item)
	if not d.essenceHint then -- 12-23 튜토리얼에서 신전 단계를 뺀 대신: 첫 정수 때 한 번만
		PlayerData.update(player, function(data)
			data.essenceHint = true
		end)
		notify(player, "정수는 신전에서 강화하고 지울 수 있다", "info")
	end
	return true
end

function EssenceService.pickup(player: Player, orb: BasePart)
	if not orb.Parent or orb:GetAttribute("Taken") then
		return
	end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root or (root.Position - orb.Position).Magnitude > 12 then
		return
	end
	orb:SetAttribute("Taken", true)
	if EssenceService.give(player, orb:GetAttribute("EssenceId"), orb:GetAttribute("Color") or 1) then
		orb:Destroy()
	else
		orb:SetAttribute("Taken", nil)
	end
end

---------------------------------------------------------------- 흡수·버리기·지우기
local function findInv(d, uid)
	for i, it in d.essenceInv do
		if it.uid == uid then
			return i, it
		end
	end
	return nil, nil
end

function EssenceService.absorb(player: Player, uid: any)
	local d = PlayerData.get(player)
	if not d or type(uid) ~= "string" then
		return
	end
	local idx, item = findInv(d, uid)
	if not idx then
		return
	end
	local e = Essences.list[item.id]
	if #d.essences >= slotsOpen(d, e) then
		notify(player, string.format("정수 칸이 없다 (%d/%d)", #d.essences, slotsOpen(d, e)), "warn")
		return
	end
	for _, ess in d.essences do
		if ess.id == item.id then
			notify(player, "이미 흡수한 정수다", "warn")
			return
		end
	end
	local actives = Essences.activesOf(item.id, item.color)
	Remotes.CombatEvent:FireAllClients({ t = "absorb", who = player, color = (e.colors[item.color] or e.colors[1]).color, rainbow = e.rainbow == true }) -- 흡수 이펙트(Vfx.absorb)
	PlayerData.update(player, function(data)
		table.remove(data.essenceInv, idx)
		table.insert(data.essences, { id = item.id, color = item.color, at = os.time() })
		-- [영혼의 계약](하우시엘 정수, 원작): 즉시 8레벨로 → 우리 Lv 40(설계: 원작 8레벨 ≈ 최대 50의 40), 그 뒤 경험치 불가
		local fx = e.passive and e.passive.fx
		if fx and fx.soulPact and data.level < Progression.SOUL_PACT_LEVEL then
			data.level = math.min(Progression.SOUL_PACT_LEVEL, Progression.MAX_LEVEL)
			data.exp = 0
			data.essenceSlotMax = math.max(data.essenceSlotMax or 1, Progression.essenceSlots(data.level))
		end
		-- 액티브를 빈 스킬 칸에 자동으로 끼움
		for _, aid in actives do
			local has = false
			for i = 1, Progression.SKILL_BAR_SLOTS do
				if data.skillBar[i] == aid then
					has = true
				end
			end
			if not has then
				for i = 1, Progression.SKILL_BAR_SLOTS do
					if (data.skillBar[i] or "") == "" then
						data.skillBar[i] = aid
						break
					end
				end
			end
		end
	end)
	PlayerData.bumpStats(player)
	-- 원작식 로그
	notify(player, "[정수 흡수] " .. e.name .. "의 정수 (" .. e.grade .. "등급)", "reward")
	notify(player, statLine(item.id), "reward")
	local names = {}
	for _, aid in actives do
		table.insert(names, "「" .. Essences.actives[aid].name .. "」")
	end
	notify(player, (if e.passive then "패시브 「" .. e.passive.name .. "」 · " else "패시브 없음 · ") .. "액티브 " .. table.concat(names, " "), "reward")
	task.spawn(PlayerData.save, player)
end

function EssenceService.discard(player: Player, uid: any)
	local d = PlayerData.get(player)
	if not d or type(uid) ~= "string" then
		return
	end
	local idx = findInv(d, uid)
	if idx then
		PlayerData.update(player, function(data)
			table.remove(data.essenceInv, idx)
		end)
	end
end

-- 12-17 사용자 「정수 지우기가 안 된다」: 신전 건물 가운데(피벗)에서 재면 입구의 「정수 강화·지우기」 표시(16칸 안에서 누름)가 28칸 떨어져 있어
--   표시 앞에서 눌러도 서버가 「멀다」며 조용히 무시했다 → 표시(TemplePrompt) 자리에서 잰다
local function templePos(): Vector3?
	local plaza = Workspace:FindFirstChild("Plaza")
	local temple = plaza and plaza:FindFirstChild("신전")
	local prompt = temple and temple:FindFirstChild("TemplePrompt", true)
	local holder = prompt and prompt.Parent
	if holder and holder:IsA("BasePart") then
		return holder.Position
	elseif holder and holder:IsA("Attachment") then
		return holder.WorldPosition
	end
	return temple and (temple :: Model):GetPivot().Position or nil
end

-- 신전에서 흡수한 정수 하나 지우기. 그 정수 몫 스탯·패시브·액티브가 빠진다
-- pay = "ticket"(정수 지우기권 1장) | "soul"(영혼석) | "gold"(골드) — 등급 상관없이 같은 값(12-05)
function EssenceService.remove(player: Player, index: any, pay: any)
	local d = PlayerData.get(player)
	if not d or type(index) ~= "number" or not d.essences[index] then
		return
	end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local tp = templePos()
	if not root or not tp or (root.Position - tp).Magnitude > TEMPLE_RANGE then
		notify(player, "신전 입구에서 너무 멀다", "warn")
		return
	end
	local ess = d.essences[index]
	local e = Essences.list[ess.id]
	if e and e.noRemove then -- 이블루스의 정수는 신전에서 지울 수 없다(원작)
		notify(player, "이 정수는 신전에서 지울 수 없다", "warn")
		return
	end
	local R = Essences.REMOVE
	local removeGold = Essences.removeGold(ess.id) -- 12-17: 정수 등급 구간 1시간치
	local paid
	local freeLeft = math.max(0, Essences.REMOVE_FREE - (d.essenceFreeUsed or 0))
	if pay == "free" then
		if freeLeft <= 0 then
			return
		end
		paid = string.format("무료 (남은 무료 %d번)", freeLeft - 1)
	elseif pay == "ticket" then
		if (d.items.essence_remove_ticket or 0) < R.ticket then
			notify(player, "정수 지우기권이 없다", "warn")
			return
		end
		paid = "정수 지우기권 −" .. R.ticket
	elseif pay == "soul" then
		if (d.soulstone or 0) < R.soulstone then
			notify(player, string.format("영혼석이 모자란다 (%d/%d)", d.soulstone or 0, R.soulstone), "warn")
			return
		end
		paid = "영혼석 −" .. R.soulstone
	elseif pay == "gold" then
		if d.gold < removeGold then
			notify(player, string.format("골드가 모자란다 (%d/%d)", d.gold, removeGold), "warn")
			return
		end
		paid = "골드 −" .. removeGold
	else
		return
	end
	local actives = Essences.activesOf(ess.id, ess.color)
	PlayerData.update(player, function(data)
		if pay == "free" then
			data.essenceFreeUsed = (data.essenceFreeUsed or 0) + 1
		elseif pay == "ticket" then
			data.items.essence_remove_ticket -= R.ticket
			if data.items.essence_remove_ticket <= 0 then
				data.items.essence_remove_ticket = nil
			end
		elseif pay == "soul" then
			data.soulstone -= R.soulstone
		else
			data.gold -= removeGold
		end
		table.remove(data.essences, index)
		if e and e.passive and e.passive.fx and e.passive.fx.heredity and data.stats.heredity then -- [유전](만티코어, 원작): 정수를 지우면 쌓은 스탯의 20%만 남는다
			for sid, v in data.stats.heredity do
				data.stats.heredity[sid] = math.floor(v * 0.2)
			end
		end
		for i = 1, Progression.SKILL_BAR_SLOTS do
			if data.skillBar[i] and table.find(actives, data.skillBar[i]) then
				data.skillBar[i] = nil
			end
		end
	end)
	EssenceService.publishFree(player)
	PlayerData.bumpStats(player)
	notify(player, "[정수 소멸] " .. (e and e.name or ess.id) .. "의 정수 · " .. paid, "info")
	task.spawn(PlayerData.save, player)
end

---------------------------------------------------------------- 처치: 정수·마석 드롭
local function onKill(rec, damagers, top: Player?)
	local def = rec.def
	if def.dummy or def.noLoot then -- noLoot: 시련이 만든 환영(기억의 그림자 등)
		return
	end
	-- 정수: 바닥에 구슬(색은 랜덤)
	local essenceId = Essences.byMonster[rec.id]
	local lm = rec.lootMult -- 5층 불의 거울 [이면세계](원작): 마석 드롭률 대폭·정수 드롭률 소폭 증가
	if essenceId and math.random() < math.min(1, dropChance(def, top) * (lm and lm.essence or 1)) then
		local e = Essences.list[essenceId]
		local color = e.colorBy and e.colorBy[rec.id] or math.random(1, #e.colors) -- colorBy: 몬스터마다 정해진 색(오크 히어로)
		EssenceService.spawnOrb(essenceId, color, rec.root.Position)
	end
	-- 마석: 같이 싸운 사람 모두 각자 굴림(12-23, 예전엔 가장 많이 때린 한 명)(노움 정수 패시브 +확률, 드워프 +획득량). 등급 = 몬스터 등급(12-05, 원작)
	local grade = def.grade or 9
	local ms = Monsters.MANASTONE[grade]
	for who in damagers do
		local top = who
		local d = who.Parent and PlayerData.get(who)
		if ms and d and not def.noManastone then -- noManastone: 6층 종말의 기억 「짐승」(원작: 경험치·마석 없음)
			local passives = StatCalc.passives(d)
			-- 12-23 튜토리얼: 처음 잡는 몬스터는 마석이 꼭 나온다(사냥 단계 · 막 끝난 직후 판매 단계까지)
			local step = require(script.Parent.QuestService).currentStep(top)
			local sure = step ~= nil and (step.id == "hunt" or (step.id == "sell" and Manastones.count(d, 9) < 5))
			-- 12-23 정예 60% · 보스·수호자 확정(정예는 보상 ×2 가 안 붙어 일반 몬스터보다 덜 나왔다)
			local base = if def.boss or def.rank == "guardian" then 1 elseif def.rank == "elite" then math.max(0.6, ms.chance) else ms.chance
			if sure or math.random() < (base + passives.manastoneDrop) * (lm and lm.manastone or 1) * (def.lootMult or 1) then
				local race = Races.list[d.race]
				local gain = race and race.bonus.manastoneGain or 0
				-- 개수: 일반 1 · 정예 2 · 보스 3~5. 드워프 +획득량은 그 확률로 1개 더
				local r = Manastones.DROP[if def.boss or def.rank == "guardian" then "boss" elseif def.rank == "elite" then "elite" else "normal"]
				local amount = math.random(r[1], r[2]) + (if math.random() < gain then 1 else 0)
				PlayerData.update(top, function(data)
					Manastones.add(data, grade, amount)
				end)
				notify(top, Manastones.name(grade) .. " +" .. amount, "reward")
				-- [유전](만티코어 정수, 원작): 마석을 섭취하면 스탯이 영구히 오른다(총합 한도 200) → 마석을 얻을 때 확률로 +1(설계)
				local her = passives.heredity
				if her and math.random() < her.chance then
					local total = 0
					for _, v in d.stats.heredity or {} do
						total += v
					end
					if total < her.cap then
						local sid = EssenceService.CYCLE_STATS[math.random(#EssenceService.CYCLE_STATS)]
						PlayerData.update(top, function(data)
							data.stats.heredity = data.stats.heredity or {}
							data.stats.heredity[sid] = (data.stats.heredity[sid] or 0) + 1
						end)
						PlayerData.bumpStats(top)
						notify(top, "[유전] " .. Stats.list[sid].name .. " 수치가 영구적으로 +1 상승", "reward")
					end
				end
			end
		end
	end
	-- 벨라리오스 정수 패시브 [순환의 고리](원작): 주변에서 3등급 이상 마물이 쓰러지면 확률로 스탯이 영구히 쌓인다 — 원작은 한계 없음이지만 12-17 사용자 밸런스: 4% · 총합 100
	if (def.grade or 9) <= 3 then
		local at = rec.root.Position
		for _, p in Players:GetPlayers() do
			local pd = PlayerData.get(p)
			local ch = p.Character
			local r = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
			local ring = pd and StatCalc.passives(pd).cycleRing
			local ringTotal = 0
			if ring then
				for _, v in pd.stats.growth or {} do
					ringTotal += v
				end
			end
			if ring and r and ringTotal < (ring.cap or math.huge) and (r.Position - at).Magnitude <= ring.range and math.random() < ring.chance then
				local sid = EssenceService.CYCLE_STATS[math.random(#EssenceService.CYCLE_STATS)]
				PlayerData.update(p, function(data)
					data.stats.growth = data.stats.growth or {}
					data.stats.growth[sid] = (data.stats.growth[sid] or 0) + 1
				end)
				PlayerData.bumpStats(p)
				notify(p, "[순환의 고리] " .. Stats.list[sid].name .. " 수치가 영구적으로 +1 상승", "reward")
			end
		end
	end
end
EssenceService.CYCLE_STATS = { "str", "agi", "flex", "bone", "endurance", "vigor", "fight", "mental", "control", "sixth", "luck", "sight" } -- 순환의 고리가 올리는 스탯(설계)

---------------------------------------------------------------- 레벨업 로그
local function onLevelUp(player: Player, before: number, after: number)
	notify(player, "레벨 업 · Lv " .. after, "reward")
	local soul = Progression.levelSoul(after) - Progression.levelSoul(before)
	if soul > 0 then
		notify(player, "영혼력 수치가 영구적으로 +" .. soul .. " 상승", "reward")
	end
	local a, b = Progression.essenceSlots(before), Progression.essenceSlots(after)
	if b > a then
		notify(player, string.format("정수 칸이 열렸다 (%d/3)", b), "reward")
	end
	if after >= Progression.MAX_LEVEL then
		AchievementService.unlock(player, "lv100") -- 업적 4차(12-11)
	end
end

-- 정수 강화(12-16 밤 사용자 확정, Config/EssenceEnh) — 신전 사제 곁에서만
-- opts = { up = 확률 상승권(× 1.5), guard = 보호권(파괴만 막음) }
local enhBusy = {}
local ANNOUNCE_LEVEL = 7 -- 이 단계부터 서버 모두에게 알림(대장간 +13 과 같은 자리: +7 성공은 2.5%)
EssenceService.testResult = {} :: { [Player]: string }
function EssenceService.enhance(player: Player, index: any, opts: any)
	local d = PlayerData.get(player)
	if not d or type(index) ~= "number" or not d.essences[index] or enhBusy[player] then
		return
	end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local tp = templePos()
	if not root or not tp or (root.Position - tp).Magnitude > TEMPLE_RANGE then
		notify(player, "신전 입구에서 너무 멀다", "warn")
		return
	end
	local ess = d.essences[index]
	local e = Essences.list[ess.id]
	if not e then
		return
	end
	local lv = ess.enh or 0
	if lv >= EssenceEnh.MAX then
		notify(player, "이미 최대 강화다", "warn")
		return
	end
	local target = lv + 1
	local cost = EssenceEnh.cost(e.grade, target)
	opts = if type(opts) == "table" then opts else {}
	local up = opts.up == true and (d.items.ess_enh_up_ticket or 0) > 0
	local guard = opts.guard == true and EssenceEnh.breaks(target) and (d.items.ess_enh_guard_ticket or 0) > 0
	if d.gold < cost.gold then
		notify(player, string.format("골드가 모자란다 (%d/%d)", d.gold, cost.gold), "warn")
		return
	end
	if Manastones.count(d, cost.stoneGrade) < cost.stones then
		notify(player, string.format("%s이 모자란다 (%d/%d)", Manastones.name(cost.stoneGrade), Manastones.count(d, cost.stoneGrade), cost.stones), "warn")
		return
	end
	local dupeAt
	if cost.dupe then
		for i, it in d.essenceInv do
			if it.id == ess.id then
				dupeAt = i
				break
			end
		end
		if not dupeAt then
			notify(player, string.format("재료로 %s의 정수가 하나 더 필요하다", e.name), "warn")
			return
		end
	end
	enhBusy[player] = true
	local rate = EssenceEnh.rate(target, up)
	local success = math.random() * 100 < rate
	local want = EssenceService.testResult[player] -- 개발자 명령 /essres 로만(연출 확인용)
	if want then
		success = want == "success"
	end
	local broken = not success and EssenceEnh.breaks(target) and not guard
	local actives = Essences.activesOf(ess.id, ess.color)
	PlayerData.update(player, function(data)
		data.gold -= cost.gold
		Manastones.take(data, cost.stoneGrade, cost.stones)
		if dupeAt then
			table.remove(data.essenceInv, dupeAt)
		end
		if up then
			data.items.ess_enh_up_ticket -= 1
			if data.items.ess_enh_up_ticket <= 0 then
				data.items.ess_enh_up_ticket = nil
			end
		end
		if guard and not success then -- 보호권은 파괴를 막았을 때만 쓴다
			data.items.ess_enh_guard_ticket -= 1
			if data.items.ess_enh_guard_ticket <= 0 then
				data.items.ess_enh_guard_ticket = nil
			end
		end
		local cur = data.essences[index]
		if success then
			cur.enh = target
		elseif broken then
			table.remove(data.essences, index)
			if e.passive and e.passive.fx and e.passive.fx.heredity and data.stats.heredity then -- [유전]: 정수가 사라지면 20%만 남는다(지우기와 같게)
				for sid, v in data.stats.heredity do
					data.stats.heredity[sid] = math.floor(v * 0.2)
				end
			end
			for i = 1, Progression.SKILL_BAR_SLOTS do
				if data.skillBar[i] and table.find(actives, data.skillBar[i]) then
					data.skillBar[i] = nil
				end
			end
		end
	end)
	PlayerData.bumpStats(player)
	local result = if success then "success" elseif broken then "broken" else "fail"
	-- 결과는 화면(신전 방 연출)이 보여 준다 — 글로 먼저 알려 주면 김이 샘(대장간과 같음)
	Remotes.EssEnhResult:FireClient(player, { result = result, index = index, level = if success then target else lv, guarded = guard and not success })
	if success and target >= ANNOUNCE_LEVEL then -- 연출이 끝날 즈음에 이 서버 모두에게
		local text = string.format("%s · %s의 정수 +%d", player.DisplayName, e.name, target)
		task.delay(9, function()
			local top = target >= EssenceEnh.MAX
			local card = { who = player.DisplayName, name = e.name .. "의 정수", level = target, top = top, essence = { color = (e.colors[ess.color] or e.colors[1]).color, rainbow = e.rainbow == true } } -- 화면 위쪽 알림 창(client/FeatBanner)
			for _, p in Players:GetPlayers() do
				Remotes.Notify:FireClient(p, text, if top then "featTop" else "feat", card)
			end
		end)
	end
	task.spawn(PlayerData.save, player)
	enhBusy[player] = nil
end

-- 처음 3번 무료 지우기 — 남은 횟수를 화면에 알림(신전 대화가 읽음)
local function publishFree(player: Player)
	local d = PlayerData.get(player)
	if d then
		player:SetAttribute("FreeEssenceRemoves", math.max(0, Essences.REMOVE_FREE - (d.essenceFreeUsed or 0)))
	end
end
EssenceService.publishFree = publishFree

function EssenceService.start(MonsterService)
	PlayerData.onLoaded(publishFree)
	orbFolder = Workspace:FindFirstChild("EssenceOrbs") :: Folder
	if not orbFolder then
		orbFolder = Instance.new("Folder")
		orbFolder.Name = "EssenceOrbs"
		orbFolder.Parent = Workspace
	end
	table.insert(MonsterService.killListeners, onKill)
	PlayerData.onLevelUp = onLevelUp

	Remotes.EssenceAction.OnServerEvent:Connect(function(player: Player, action: any, arg: any, extra: any)
		if action == "absorb" then
			EssenceService.absorb(player, arg)
		elseif action == "discard" then
			EssenceService.discard(player, arg)
		elseif action == "remove" then
			EssenceService.remove(player, arg, extra)
		elseif action == "enhance" then
			EssenceService.enhance(player, arg, extra)
		end
	end)

	-- 신전: 「정수 지우기」 표시(대화는 클라이언트)
	local plaza = Workspace:WaitForChild("Plaza", 10)
	local temple = plaza and plaza:FindFirstChild("신전")
	local body = temple and temple:FindFirstChild("Body")
	if body and not body:FindFirstChild("TemplePrompt") then
		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = "TemplePrompt"
		prompt.ActionText = "정수 강화 · 지우기"
		prompt.ObjectText = "신전"
		prompt.HoldDuration = 0
		prompt.MaxActivationDistance = 16
		prompt.RequiresLineOfSight = false
		prompt:SetAttribute("Temple", true)
		prompt.Parent = body
	end
end

return EssenceService
