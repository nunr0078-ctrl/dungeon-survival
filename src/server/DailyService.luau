-- 오늘의 목표(일일 퀘스트, 12-19) · 퀘스트 창 고정 핀 — 규칙·문구는 Config/Daily
--   매일 아침 6시(한국 시간) 새 목록 3개 · 셈은 저절로(DailyService.bump(p, 종류, n)) · 목표마다 보상은 끝내는 순간 · 셋 다 끝내면 상자(Config/DailyBox)
--   고정 핀: 왼쪽 위 안내 칸에 띄울 것(최대 3) — d.questPins = { "daily_1", "req_r12", … } · 속성 "QuestPins"(JSON)
-- Remotes.DailyAction(client→server): ("box") 상자 열기 / ("pin", 키, 켜기 true|false, 처음이면 화면 기본 고정 목록)
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Daily = require(ReplicatedStorage.Shared.Config.Daily)
local DailyBox = require(ReplicatedStorage.Shared.Config.DailyBox)
local Manastones = require(ReplicatedStorage.Shared.Config.Manastones)
local Materials = require(ReplicatedStorage.Shared.Config.Materials)
local Quests = require(ReplicatedStorage.Shared.Config.Quests)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local PlayerData = require(script.Parent.PlayerData)
local MainQuestService = require(script.Parent.MainQuestService)

local DailyService = {}
DailyService.PIN_MAX = 3

local function notify(p: Player, text: string, kind: string?)
	Remotes.Notify:FireClient(p, text, kind)
end

local function comma(n: number): string
	local out = tostring(math.floor(n)):reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (out:gsub("^,", ""))
end

local function beginnerDone(d): boolean
	local b = d.quests and d.quests.beginner
	return b ~= nil and (b.step or 0) > #Quests.beginner.steps
end

-- 오늘 목록이 아니면 새로 뽑음(직업이 있어야)
local function ensure(p: Player, d): boolean
	if not d or (d.job or "") == "" then
		return false
	end
	local today = Daily.dayOf(os.time())
	if d.daily and d.daily.day == today and d.daily.goals then
		return false
	end
	for i = 1, Daily.COUNT do -- 어제 목표의 「막 끝냄」 표시를 지움
		if d.quests.fresh then
			d.quests.fresh["daily_" .. i] = nil
		end
	end
	d.daily = { day = today, goals = Daily.roll(today, p.UserId, d.level or 1, beginnerDone(d)), bonus = false }
	-- 어제 목표 핀은 지움(번호만 같고 내용이 바뀌므로)
	if d.questPins then
		for i = #d.questPins, 1, -1 do
			if string.sub(d.questPins[i], 1, 6) == "daily_" then
				table.remove(d.questPins, i)
			end
		end
	end
	return true
end

local function publish(p: Player)
	local d = PlayerData.get(p)
	if not d then
		return
	end
	if d.daily then
		local now = os.time()
		local ok, js = pcall(HttpService.JSONEncode, HttpService, { day = d.daily.day, goals = d.daily.goals, bonus = d.daily.bonus, box = d.daily.box, resetAt = Daily.resetAt(now), now = now })
		if ok then
			p:SetAttribute("Daily", js)
		end
	end
	local ok2, pins = pcall(HttpService.JSONEncode, HttpService, d.questPins or {})
	if ok2 then
		p:SetAttribute("QuestPins", if d.questPins == nil then "" else pins) -- "" = 아직 손댄 적 없음(화면이 기본값으로)
	end
end
DailyService.publish = publish

-- 끝낸 목표의 보상을 바로 준다(12-23 — 예전엔 퀘스트 창에서 하나씩 「보상 받기」)
local function payGoals(p: Player)
	local d = PlayerData.get(p)
	if not d or not d.daily then
		return
	end
	local paid = {}
	PlayerData.update(p, function(data)
		for i, g in data.daily.goals do
			if not g.claimed and (g.prog or 0) >= g.need then
				g.claimed = true
				table.insert(paid, g)
				MainQuestService.markFresh(data, "daily_" .. i)
			end
		end
	end)
	if #paid == 0 then
		return
	end
	for _, g in paid do
		local gold, exp = Daily.reward(d.level or 1)
		PlayerData.update(p, function(data)
			data.gold += gold
		end)
		if exp > 0 then
			PlayerData.addExp(p, exp)
		end
		notify(p, string.format("오늘의 목표 · %s 완료 · %s 골드 · 경험치 %s", Daily.title(g), comma(gold), comma(exp)), "request")
	end
	local all = true
	for _, g in d.daily.goals do
		all = all and g.claimed == true
	end
	if all and not d.daily.bonus then
		notify(p, "오늘의 목표를 다 끝냈다 · 퀘스트 창에서 상자를 열자", "reward")
	end
	MainQuestService.publish(p) -- 붉은 줄 표시
	task.spawn(PlayerData.save, p)
end

local function refresh(p: Player)
	local d = PlayerData.get(p)
	if not d then
		return
	end
	local changed = false
	PlayerData.update(p, function(data)
		changed = ensure(p, data)
	end)
	payGoals(p) -- 예전 방식으로 끝내 두고 안 받은 보상
	publish(p)
	if changed then
		notify(p, "오늘의 목표가 새로 나왔다", "request")
	end
end

-- 셈: kind = Daily.KINDS 의 키
function DailyService.bump(p: Player, kind: string, n: number?)
	local d = PlayerData.get(p)
	if not d or (d.job or "") == "" then
		return
	end
	local done = {}
	PlayerData.update(p, function(data)
		ensure(p, data)
		for _, g in data.daily.goals do
			if g.kind == kind and (g.prog or 0) < g.need then
				g.prog = math.min(g.need, (g.prog or 0) + (n or 1))
				if g.prog >= g.need then
					table.insert(done, g)
				end
			end
		end
	end)
	if #done > 0 then
		payGoals(p)
	end
	publish(p)
end

-- 상자(12-23): 셋을 다 끝내면 하루에 하나 — 확률은 Config/DailyBox. 여는 연출은 대장간 강화 연출(PLAN ②) 때 같이
local rng = Random.new()
local function openBox(p: Player)
	local d = PlayerData.get(p)
	if not d or not d.daily or d.daily.bonus then
		return
	end
	for _, g in d.daily.goals do
		if (g.prog or 0) < g.need then
			return
		end
	end
	local r = DailyBox.reward(DailyBox.pick(rng), d.level or 1, rng)
	if r.gold then
		r.text = comma(r.gold) .. " 골드"
	end
	PlayerData.update(p, function(data)
		data.daily.bonus = true
		data.daily.box = { id = r.id, tier = r.tier, text = r.text }
		data.gold += r.gold or 0
		data.soulstone = (data.soulstone or 0) + (r.soul or 0)
		if r.item then
			data.items[r.item] = (data.items[r.item] or 0) + 1
		end
		if r.mat then
			local key = Materials.itemId(r.mat[1])
			data.items[key] = (data.items[key] or 0) + r.mat[2]
		end
		if r.stone then
			Manastones.add(data, r.stone[1], r.stone[2])
		end
	end)
	notify(p, "오늘의 상자 · " .. r.text, "reward")
	if r.mat or r.item then
		pcall(function()
			require(script.Parent.EquipmentService).push(p)
		end)
	end
	PlayerData.save(p)
	publish(p)
end

local function pin(p: Player, key: any, on: any, defaults: any)
	if type(key) ~= "string" or #key > 40 then
		return
	end
	local d = PlayerData.get(p)
	if not d then
		return
	end
	local full = false
	PlayerData.update(p, function(data)
		if data.questPins == nil then
			data.questPins = {}
			if type(defaults) == "table" then -- 처음 손댈 때 화면이 지금 보이는 기본 고정 목록을 같이 보냄
				for _, k in defaults do
					if type(k) == "string" and #data.questPins < DailyService.PIN_MAX then
						table.insert(data.questPins, k)
					end
				end
			end
		end
		local at = table.find(data.questPins, key)
		local want = if type(on) == "boolean" then on else at == nil
		if want and not at then
			if #data.questPins >= DailyService.PIN_MAX then
				full = true
				return
			end
			table.insert(data.questPins, key)
		elseif not want and at then
			table.remove(data.questPins, at)
		end
	end)
	if full then
		notify(p, "안내 칸에는 3개까지 고정할 수 있다", "warn")
	end
	publish(p)
end

-- 주기 의뢰를 받으면 자리가 있을 때 저절로 고정(RequestService 가 부름)
function DailyService.autoPin(p: Player, key: string)
	local d = PlayerData.get(p)
	if not d or d.questPins == nil then
		return -- 아직 고정을 손댄 적 없으면 화면 기본값(받은 의뢰 전부)으로 보임
	end
	if #d.questPins < DailyService.PIN_MAX and not table.find(d.questPins, key) then
		PlayerData.update(p, function(data)
			table.insert(data.questPins, key)
		end)
		publish(p)
	end
end

function DailyService.start()
	Remotes.DailyAction.OnServerEvent:Connect(function(p: Player, kind: any, a: any, b: any, c: any)
		if kind == "box" then
			openBox(p)
		elseif kind == "attend" then
			require(script.Parent.AttendanceService).claim(p)
		elseif kind == "pin" then
			pin(p, a, b, c)
		end
	end)
	PlayerData.onLoaded(function(p: Player)
		refresh(p)
	end)
	for _, p in Players:GetPlayers() do
		refresh(p)
	end
	local function watch(p: Player)
		p:GetAttributeChangedSignal("Job"):Connect(function()
			refresh(p)
		end)
	end
	Players.PlayerAdded:Connect(watch)
	for _, p in Players:GetPlayers() do
		watch(p)
	end
	task.spawn(function() -- 아침 6시가 지나면 새 목록
		while true do
			task.wait(60)
			for _, p in Players:GetPlayers() do
				pcall(refresh, p)
			end
		end
	end)
end

return DailyService
