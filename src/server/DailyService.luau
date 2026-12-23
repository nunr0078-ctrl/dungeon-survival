-- 오늘의 목표(일일 퀘스트, 12-19) · 퀘스트 창 고정 핀 — 규칙·문구는 Config/Daily
--   매일 아침 6시(한국 시간) 새 목록 3개 · 셈은 저절로(DailyService.bump(p, 종류, n)) · 목표마다 보상은 끝내는 순간 · 셋 다 끝내면 가방에 상자(Items daily_box · Config/DailyBox)
--   고정 핀: 왼쪽 위 안내 칸에 띄울 것(최대 3) — d.questPins = { "daily_1", "req_r12", … } · 속성 "QuestPins"(JSON)
-- Remotes.DailyAction(client→server): ("box") 가방의 상자 하나 열기(마을에서만) / ("pin", 키, 켜기 true|false, 처음이면 화면 기본 고정 목록)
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
local giveBox, payPending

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
		giveBox(p) -- 예전 방식(창에서 열기)일 때 다 끝내고 안 연 상자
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
	giveBox(p)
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
	if d.boxPending and p:GetAttribute("BoxPendingChecked") == nil then -- 지난번에 상자를 여는 사이에 나갔으면 지금 줌
		local r = payPending(p)
		if r then
			notify(p, "지난번에 연 오늘의 상자 · " .. r.text, "reward")
		end
	end
	p:SetAttribute("BoxPendingChecked", true)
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

-- 상자(12-23): 셋을 다 끝내면 하루에 하나, 가방으로(사용자 「가방에서 열기 누르면 … 마을에서만 사용할 수 있고」) — 확률은 Config/DailyBox
--   d.daily.bonus = 오늘 상자를 받았나 · d.daily.box = 오늘 연 것에서 나온 것
giveBox = function(p: Player)
	local d = PlayerData.get(p)
	if not d or not d.daily or d.daily.bonus or #(d.daily.goals or {}) == 0 then
		return
	end
	for _, g in d.daily.goals do
		if not g.claimed then
			return
		end
	end
	PlayerData.update(p, function(data)
		data.daily.bonus = true
		data.items.daily_box = (data.items.daily_box or 0) + 1
	end)
	notify(p, "오늘의 목표를 다 끝냈다 · 가방에 오늘의 상자가 들어왔다", "reward")
	pcall(function()
		require(script.Parent.EquipmentService).push(p)
	end)
end

local rng = Random.new()
-- 여는 순서: 누르는 순간 상자를 쓰고 나올 것을 정해 d.boxPending 에 적어 둠 → 연출이 「팡」 하는 때(DailyBox.OPEN_AT)에 지급
--   그 사이에 나가도 다음에 들어올 때 받는다(결과를 보고 나가서 다시 뽑는 것도 안 됨)
payPending = function(p: Player)
	local d = PlayerData.get(p)
	local r = d and d.boxPending
	if not r then
		return
	end
	PlayerData.update(p, function(data)
		data.boxPending = nil
		if data.daily then
			data.daily.box = { id = r.id, tier = r.tier, text = r.text }
		end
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
	pcall(function()
		require(script.Parent.EquipmentService).push(p)
	end)
	publish(p)
	task.spawn(PlayerData.save, p)
	return r
end

local function openBox(p: Player, forced: string?)
	local d = PlayerData.get(p)
	if not d or not d.daily or d.boxPending or (d.items.daily_box or 0) < 1 then
		return
	end
	local ServerService = require(script.Parent.ServerService)
	if ServerService.role() == "dungeon" or p:GetAttribute("RunFloor") or ServerService.isLeaving(p) then
		notify(p, "오늘의 상자는 마을에서만 열 수 있다", "warn")
		return
	end
	local root = p.Character and p.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local pick = DailyBox.pick(rng)
	for _, e in DailyBox.list do
		if forced and e.id == forced then -- 개발 명령 /box <종류>
			pick = e
		end
	end
	local r = DailyBox.reward(pick, d.level or 1, rng)
	if r.gold then
		r.text = comma(r.gold) .. " 골드"
	end
	PlayerData.update(p, function(data)
		data.items.daily_box = if data.items.daily_box > 1 then data.items.daily_box - 1 else nil
		data.boxPending = r
	end)
	pcall(function()
		require(script.Parent.EquipmentService).push(p)
	end)
	-- 내 앞 오른쪽 땅에(뒤에서 보는 카메라라 바로 앞이면 내 몸에 가림), 자물쇠가 나를 보게. 막혔으면 그만큼 가까이 · 오른쪽이 좁으면 왼쪽
	local look = root.CFrame.LookVector * Vector3.new(1, 0, 1)
	look = if look.Magnitude > 0.1 then look.Unit else Vector3.new(0, 0, -1)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { p.Character }
	params.RespectCanCollide = true
	local right = look:Cross(Vector3.yAxis)
	local at, best = root.Position + look * 3, -1
	for _, side in { 1, -1 } do
		local to = look * 5 + right * 5 * side
		local hit = workspace:Raycast(root.Position - Vector3.new(0, 1, 0), to.Unit * 9.5, params)
		local free = if hit then hit.Distance - 2.4 else to.Magnitude
		if free > best + 0.5 then
			best = free
			at = root.Position + to.Unit * math.clamp(free, 2.8, to.Magnitude)
		end
	end
	Remotes.BoxOpened:FireAllClients(p, {
		cf = CFrame.lookAt(at, root.Position * Vector3.new(1, 0, 1) + Vector3.new(0, at.Y, 0) - look * 2), tier = r.tier, text = r.text, soul = r.soul,
		icon = if r.gold then "coin" elseif r.soul then "gem" elseif r.item then r.item elseif r.mat then Materials.itemId(r.mat[1]) else "stone_" .. r.stone[1],
	})
	task.delay(DailyBox.OPEN_AT[r.tier] or 1.45, payPending, p)
end
DailyService.openBox = openBox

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
