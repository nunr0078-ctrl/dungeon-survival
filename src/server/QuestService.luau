-- 퀘스트 진행: 전투·처치·대화에서 「사건」을 받아 단계를 올리고 보상을 준다.
-- 데이터: data.quests.beginner = { step = 0(시작 전) | 1~N(진행) | N+1(완료), prog = 현재 단계 진행 수, v = 단계 구성 판 }
-- 화면은 플레이어 속성 BeginnerStep · BeginnerProg 를 읽는다(PlayerData.sync).
-- 12-10 튜토리얼 확장: Remotes.QuestEvent(client→server)
--   ("ui", "equip"|"bag") 창을 열어 봄 / ("talk", npcId) 마을 NPC 와 이야기함(가까이 있을 때만)
--   ("firstWeapon", 무기 종류) 대장간 볼그림의 첫 무기(내 직업 무기, 1단계 강철) — 한 번만
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Quests = require(ReplicatedStorage.Shared.Config.Quests)
local Items = require(ReplicatedStorage.Shared.Config.Items)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Equipment = require(ReplicatedStorage.Shared.Config.Equipment)
local Progression = require(ReplicatedStorage.Shared.Config.Progression)
local Jobs = require(ReplicatedStorage.Shared.Config.Jobs)
local PlayerData = require(script.Parent.PlayerData)
local GuildService = require(script.Parent.GuildService)

local QuestService = {}

local function comma(n: number): string
	local s = tostring(math.floor(n))
	while true do
		local k
		s, k = s:gsub("^(-?%d+)(%d%d%d)", "%1,%2")
		if k == 0 then
			return s
		end
	end
end

local function notify(player: Player, text: string, kind: string?)
	Remotes.Notify:FireClient(player, text, kind)
end

-- 전직 직후: 초보자 퀘스트 시작(이미 했으면 그대로)
function QuestService.startBeginner(player: Player)
	PlayerData.update(player, function(d)
		if d.quests.beginner.step == 0 then
			d.quests.beginner = { step = 1, prog = 0, v = Quests.beginner.version }
		end
	end)
end

-- 옛 판(4단계: 스킬·구르기·사냥·보고) 진행을 새 판으로: 끝낸 사람은 끝낸 채로, 하던 사람은 처음부터
local function migrate(player: Player)
	local d = PlayerData.get(player)
	local q = d and d.quests and d.quests.beginner
	if not q or q.v == Quests.beginner.version then
		return
	end
	local total = #Quests.beginner.steps
	if q.v == 4 then -- 12-23 17단계 → 8단계: 하던 곳에 맞는 새 단계로
		PlayerData.update(player, function(data)
			local n = data.quests.beginner.step or 0
			data.quests.beginner = { step = if n <= 0 then 0 else Quests.beginner.fromV4[n] or total + 1, prog = 0, v = Quests.beginner.version }
		end)
		return
	end
	PlayerData.update(player, function(data)
		local b = data.quests.beginner
		local finished = (b.v == nil and (b.step or 0) >= 5) or (b.v == 2 and (b.step or 0) >= 13) or (b.v == 3 and (b.step or 0) >= 13) -- 1판(4단계)·2판·3판(12단계) 완료
		if (b.step or 0) == 0 then
			b.v = Quests.beginner.version
		elseif finished then
			data.quests.beginner = { step = total + 1, prog = 0, v = Quests.beginner.version }
		else
			data.quests.beginner = { step = 1, prog = 0, v = Quests.beginner.version }
		end
	end)
end

-- 지금 단계 정보(없으면 nil)
function QuestService.currentStep(player: Player)
	local d = PlayerData.get(player)
	local q = d and d.quests.beginner
	return q and Quests.beginner.steps[q.step] or nil
end

local function finishBeginner(player: Player)
	local final = Quests.beginner.final
	PlayerData.update(player, function(d)
		d.quests.beginner = { step = #Quests.beginner.steps + 1, prog = 0, v = Quests.beginner.version }
		d.gold += final.gold
		for id, n in final.items do
			d.items[id] = (d.items[id] or 0) + n
		end
		if final.title and not d.titles[final.title] then
			d.titles[final.title] = os.time()
			if d.title == "" then
				d.title = final.title
			end
		end
	end)
	notify(player, "초보자 퀘스트 완료", "reward")
	notify(player, "+" .. comma(final.gold) .. " G", "reward")
	for id, n in final.items do
		notify(player, Items.name(id) .. " +" .. n, "reward")
	end
	if final.title then
		notify(player, "칭호 「" .. final.title .. "」 획득", "reward")
	end
	PlayerData.save(player)
end

-- 12-17 사용자: 직업 초기화권을 쓰고 다시 전직하면 튜토리얼이 이어서(처음부터) 나옴 — 이미 한 사람은 필요 없음 → 초기화하는 순간 초보자 퀘스트를 끝낸 것으로(마지막 보상은 받음)
function QuestService.finishOnReset(player: Player)
	local d = PlayerData.get(player)
	local q = d and d.quests and d.quests.beginner
	if q and (q.step or 0) >= 1 and q.step <= #Quests.beginner.steps then
		finishBeginner(player)
	end
end

-- 사건 하나: Quests.beginner.steps 의 event 이름("firstWeapon" · "ui_equip" · "talk_Merchant" · "enterDungeon" · "skill" · "dodge" · "returnTown" · "report" …)
function QuestService.progress(player: Player, event: string, amount: number?)
	local data = PlayerData.get(player)
	if not data then
		return
	end
	local q = data.quests.beginner
	local steps = Quests.beginner.steps
	local step = steps[q.step]
	if not step or step.event ~= event then
		return
	end
	if q.step == #steps then
		finishBeginner(player)
		return
	end
	local prog = math.min(q.prog + (amount or 1), step.need)
	if prog < step.need then
		PlayerData.update(player, function(d)
			d.quests.beginner.prog = prog
		end)
		return
	end
	-- 단계 완료
	local done = q.step
	PlayerData.update(player, function(d)
		d.quests.beginner = { step = done + 1, prog = 0, v = Quests.beginner.version }
		d.gold += step.gold or 0
	end)
	notify(player, string.format("%s %d / %d 완료   +%s G", Quests.beginner.name, done, #steps, comma(step.gold or 0)), "reward")
	local nextStep = steps[done + 1]
	if nextStep and nextStep.id == "enhance" then
		QuestService.enhanceGift(player)
	end
	if step.id == "hunt" then -- 12-16 밤 사용자: 튜토리얼 사냥 다섯 마리를 잡으면 자동 귀환 → 하르만 앞으로
		local DungeonRun = require(script.Parent.DungeonRunService)
		if DungeonRun.inRun(player) then
			-- 교관이 던전 안에서 「곧 꺼내 준다, 준비해라」 한마디(TutorCoach pre) → 다 읽을 시간 뒤 귀환
			task.delay(6, function()
				if player.Parent and DungeonRun.inRun(player) then
					DungeonRun.finish(player, "tutorial")
				end
			end)
		end
	end
	QuestService.skipDone(player)
end

-- 12-16 밤: 예전엔 전직 때 첫 스킬을 자동으로 배우고 스킬 바에 넣어 줬다 → 그렇게 이미 배운 사람은 「배우기」「스킬 바에 넣기」 단계에서 할 게 없어 막힘.
--   배울 칸이 없으면 배우기 단계를, 스킬 바 밖에 있는 배운 직업 스킬이 없으면 넣기 단계를 건너뛴다(보상은 그대로)
function QuestService.skipDone(player: Player)
	for _ = 1, 3 do
		local d = PlayerData.get(player)
		local step = QuestService.currentStep(player)
		if not d or not step then
			return
		end
		if step.id == "learn" then
			if require(script.Parent.SkillService).learnLeft(d) > 0 then
				return
			end
			QuestService.progress(player, "skillLearn")
		else
			return
		end
	end
end

-- 12-16 튜토리얼 「볼그림에게 강화 한 번」: 사냥한 마석을 다 팔았어도 할 수 있게, 끼고 있는 무기 +1 강화에 드는 마석을 볼그림이 챙겨 둔다(모자란 만큼만)
function QuestService.enhanceGift(player: Player)
	local d = PlayerData.get(player)
	local uid = d and (d.equipped or {}).weapon
	local it = nil
	for _, e in (d and d.equipment) or {} do
		if e.uid == uid then
			it = e
		end
	end
	if not d then
		return
	end
	it = it or (d.equipment or {})[1] or { tier = 1, level = 0 } -- 12-23 무기를 안 끼고 있어도 막히지 않게
	local Manastones = require(ReplicatedStorage.Shared.Config.Manastones)
	local cost = Equipment.enhanceCost(it.tier or 1, it.level or 0, it.numbers ~= nil)
	local sg = Manastones.forEnhance(it.tier, it.level or 0, it.numbers ~= nil)
	local lack = cost - Manastones.count(d, sg)
	if lack <= 0 then
		return
	end
	PlayerData.update(player, function(data)
		Manastones.add(data, sg, lack)
	end)
	notify(player, string.format("볼그림이 강화에 쓸 %s %d개를 챙겨 뒀다", Manastones.name(sg), lack), "reward")
end

-- 마을 NPC 가까이 있나(TownNpcService 가 workspace 속성 TownNpc_<id> 에 자리를 적어 둠)
local function nearNpc(player: Player, npcId: string): boolean
	local pos = workspace:GetAttribute("TownNpc_" .. npcId)
	local ch = player.Character
	local root = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
	return typeof(pos) == "Vector3" and root ~= nil and (root.Position - pos).Magnitude < 16
end

-- 대장간 첫 무기: 내 직업 무기 중 하나(1단계 강철)를 만들어 바로 쥐여 준다
local function firstWeapon(player: Player, kind: any)
	local d = PlayerData.get(player)
	local step = QuestService.currentStep(player)
	if not d or not step or step.event ~= "firstWeapon" or type(kind) ~= "string" then
		return
	end
	if not (Equipment.JOB_WEAPONS[d.job or ""] or {})[kind] or not nearNpc(player, "Smith") then
		return
	end
	local EquipmentService = require(script.Parent.EquipmentService) -- 여기서 불러야 순환 require 를 피함
	local item = Equipment.roll(Random.new(), "weapon", 1, kind) -- 1단계(강철·물푸레나무)
	EquipmentService.give(player, item)
	-- 12-23 물약 세 개도 같이, R 칸에 바로 넣어 둔다(예전 「물약 받기」「R 칸에 넣기」 두 단계 대신)
	PlayerData.update(player, function(data)
		data.quickSlots = data.quickSlots or { "", "" }
		for id, n in Quests.beginner.starterGift do
			data.items[id] = (data.items[id] or 0) + n
			if (data.quickSlots[1] or "") == "" then
				data.quickSlots[1] = id
			end
		end
	end)
	EquipmentService.push(player)
	require(script.Parent.ConsumableService).publish(player)
	notify(player, "하급 회복 물약 +3 · R 로 마신다", "reward")
	-- 12-16 튜토리얼: 바로 쥐여 주지 않고 다음 단계에서 장비창으로 직접 끼워 보게 한다(안내가 이 무기를 가리키도록 uid 를 알려 둠)
	player:SetAttribute("TutorUid", item.uid)
	QuestService.progress(player, "firstWeapon")
end

function QuestService.start()
	PlayerData.onLoaded(function(player: Player)
		migrate(player)
		QuestService.skipDone(player)
	end)
	for _, p in game:GetService("Players"):GetPlayers() do
		migrate(p)
		QuestService.skipDone(p)
	end
	-- 12-16 밤: 튜토리얼 「하르만에게 마석 팔기」 단계에 마을에 나타나면(던전 서버에서 돌아왔을 때) 하르만 앞에 세운다
	local function onCharacter(player: Player, ch: Model)
		task.wait(1)
		local step = QuestService.currentStep(player)
		local DungeonRun = require(script.Parent.DungeonRunService)
		if not step or step.id ~= "sell" or DungeonRun.inRun(player) or not ch.Parent then
			return
		end
		local cf = DungeonRun.merchantCFrame()
		if cf then
			pcall(player.RequestStreamAroundAsync, player, cf.Position, 2)
			ch:PivotTo(cf)
		end
	end
	local function watch(player: Player)
		player.CharacterAdded:Connect(function(ch)
			onCharacter(player, ch)
		end)
	end
	game:GetService("Players").PlayerAdded:Connect(watch)
	for _, p in game:GetService("Players"):GetPlayers() do
		watch(p)
	end
	Remotes.QuestEvent.OnServerEvent:Connect(function(player: Player, kind: any, arg: any)
		local step = QuestService.currentStep(player)
		if not step then
			return
		end
		if kind == "ui" and (arg == "equip" or arg == "bag") then
			QuestService.progress(player, "ui_" .. arg)
		elseif kind == "talk" and type(arg) == "string" and step.event == "talk_" .. arg and nearNpc(player, arg) then
			QuestService.progress(player, step.event)
		elseif kind == "firstWeapon" then
			firstWeapon(player, arg)
		elseif kind == "visit" and type(arg) == "string" and step.event == "visit_" .. arg and nearNpc(player, arg) then
			QuestService.progress(player, step.event) -- 12-16: 신전·도서관·명예의 전당은 가 보기만
		elseif kind == "quickCheck" and step.event == "quickSet" then
			local d = PlayerData.get(player)
			for _, id in (d and d.quickSlots) or {} do
				if id ~= "" then -- 이미 빠른 칸에 소모품이 있으면 넘어간다
					QuestService.progress(player, "quickSet")
					break
				end
			end
		elseif kind == "enhanceGift" and step.event == "enhance" then
			QuestService.enhanceGift(player) -- 이 단계에서 접속했거나 마석을 써 버렸을 때
		end
	end)
	-- 교관에게 보고: 자기 직업 교관 가까이에서만
	Remotes.QuestReport.OnServerEvent:Connect(function(player: Player)
		local data = PlayerData.get(player)
		if not data or data.job == "" then
			return
		end
		if GuildService.isNear(player, data.job) then
			QuestService.progress(player, "report")
		end
	end)
end

return QuestService
