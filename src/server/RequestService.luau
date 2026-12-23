-- 주기 의뢰(12-18 저녁) — 규칙·문구는 Config/Requests
--   30분마다 하나씩 NPC(교관 · 내 종족 강화 NPC)가 의뢰를 들고 있다가 → 말 걸어 「의뢰받기」 → 24시간 안에 끝내고 그 NPC 에게 보고
--   사냥: 던전 그 층 이상에서 처치하면 저절로 셈 · 소재·마석 납품: 보고할 때 가방에서 빠짐
-- Remotes.RequestAction(client→server): ("accept", id) / ("turnin", id) / ("drop", id)
-- 화면: 플레이어 속성 "Requests" = JSON { list, nextAt } · 새 의뢰가 들어오면 Remotes.Notify(..., "request")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Requests = require(ReplicatedStorage.Shared.Config.Requests)
local Materials = require(ReplicatedStorage.Shared.Config.Materials)
local Manastones = require(ReplicatedStorage.Shared.Config.Manastones)
local Quests = require(ReplicatedStorage.Shared.Config.Quests)
local MainQuests = require(ReplicatedStorage.Shared.Config.MainQuests)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local PlayerData = require(script.Parent.PlayerData)
local GuildService = require(script.Parent.GuildService)

local RequestService = {}
RequestService.inRun = nil :: ((Player) -> boolean)?
RequestService.floorOf = nil :: ((Player) -> number?)?

local function notify(p: Player, text: string, kind: string?)
	Remotes.Notify:FireClient(p, text, kind)
end

local function store(d)
	d.requests = d.requests or { list = {}, nextAt = 0, seq = 0 }
	d.requests.list = d.requests.list or {}
	return d.requests
end

-- 마을 사람 부탁 여섯을 다 들어준 탐험가만(12-23 피드백 3차 사용자 「다른 NPC 들한테 다 해결해 주기 전에 의뢰 안 나오게」)
local function eligible(d): boolean
	if not d or (d.job or "") == "" then
		return false
	end
	local b = d.quests and d.quests.beginner
	local m = d.quests and d.quests.main
	return b ~= nil and (b.step or 0) > #Quests.beginner.steps and m ~= nil and (m.i or 1) > #MainQuests.SEND
end

local function publish(p: Player)
	local d = PlayerData.get(p)
	if not d then
		return
	end
	local r = store(d)
	local out = {}
	for _, q in r.list do
		local c = table.clone(q)
		c.have = RequestService.have(d, q) -- 납품 의뢰: 지금 가진 양(화면 진행 막대)
		table.insert(out, c)
	end
	local ok, js = pcall(HttpService.JSONEncode, HttpService, { list = out, nextAt = r.nextAt, now = os.time() })
	if ok then
		p:SetAttribute("Requests", js)
	end
end

-- 시간 지난 것 정리 + 새 의뢰 채우기
local function tick(p: Player, quiet: boolean?)
	local d = PlayerData.get(p)
	if not eligible(d) then
		return
	end
	local now = os.time()
	local added, expired = {}, {}
	PlayerData.update(p, function(data)
		local r = store(data)
		for i = #r.list, 1, -1 do
			local q = r.list[i]
			if q.state == "active" and (q["until"] or 0) > 0 and now >= q["until"] then
				table.insert(expired, q)
				table.remove(r.list, i)
			end
		end
		if (r.nextAt or 0) <= 0 then
			r.nextAt = now -- 처음: 바로 하나
		end
		local guard = 0
		while #r.list < Requests.MAX and now >= r.nextAt and guard < Requests.MAX do
			guard += 1
			r.seq = (r.seq or 0) + 1
			local q = Requests.roll(data.level or 1, r.seq)
			table.insert(r.list, q)
			table.insert(added, q)
			r.nextAt += Requests.PERIOD
		end
		if #r.list >= Requests.MAX then
			r.nextAt = math.max(r.nextAt, now) -- 꽉 찼으면 자리가 나는 순간부터 다시 30분
		elseif r.nextAt < now then
			r.nextAt = now + Requests.PERIOD
		end
	end)
	for _, q in expired do
		notify(p, "의뢰 시간이 지났다 — " .. Requests.title(q), "warn")
	end
	if #added > 0 and not quiet then
		local who
		if added[1].giver == "job" then
			local info = require(ReplicatedStorage.Shared.Config.Instructors).list[d.job or ""]
			who = if info then info.name else "교관"
		else
			local info = require(ReplicatedStorage.Shared.Config.TownNpcs).byId["Race" .. (d.race or "")]
			who = if info then info.name else "종족 강화 NPC"
		end
		notify(p, string.format("새 의뢰가 들어왔다 — %s에게 가 보자", who), "request")
	end
	publish(p)
end

local function find(r, id: any)
	for i, q in r.list do
		if q.id == id then
			return q, i
		end
	end
	return nil, nil
end

local function nearGiver(p: Player, d, q): boolean
	if q.giver == "job" then
		return GuildService.isNear(p, d.job)
	end
	local pos = workspace:GetAttribute("TownNpc_Race" .. (d.race or ""))
	local root = p.Character and p.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	return typeof(pos) == "Vector3" and root ~= nil and (root.Position - pos).Magnitude < Requests.TURNIN_RANGE
end

-- 지금 가진 양(납품 의뢰)
function RequestService.have(d, q): number
	if q.kind == "mat" then
		return (d.items and d.items[Materials.itemId(q.target)]) or 0
	elseif q.kind == "stone" then
		return Manastones.count(d, q.target)
	end
	return q.prog or 0
end

local function accept(p: Player, id: any)
	local d = PlayerData.get(p)
	if not eligible(d) then
		return
	end
	local q = find(store(d), id)
	if not q or q.state ~= "offer" or not nearGiver(p, d, q) then
		return
	end
	PlayerData.update(p, function(data)
		local qq = find(store(data), id)
		if qq then
			qq.state = "active"
			qq["until"] = os.time() + Requests.TTL
			qq.prog = 0
		end
	end)
	notify(p, "의뢰를 받았다 — " .. Requests.title(q), "info")
	require(script.Parent.DailyService).autoPin(p, "req_" .. q.id) -- 12-19 안내 칸에 자리가 있으면 고정
	publish(p)
end

local function turnin(p: Player, id: any)
	local d = PlayerData.get(p)
	if not eligible(d) then
		return
	end
	local q = find(store(d), id)
	if not q or q.state ~= "active" or not nearGiver(p, d, q) then
		return
	end
	if RequestService.have(d, q) < q.need then
		notify(p, "아직 모자라다 — " .. Requests.title(q), "warn")
		return
	end
	local ok = false
	PlayerData.update(p, function(data)
		local r = store(data)
		local qq, i = find(r, id)
		if not qq then
			return
		end
		if qq.kind == "mat" then
			local key = Materials.itemId(qq.target)
			if (data.items[key] or 0) < qq.need then
				return
			end
			data.items[key] -= qq.need
			if data.items[key] <= 0 then
				data.items[key] = nil
			end
		elseif qq.kind == "stone" then
			if not Manastones.take(data, qq.target, qq.need) then
				return
			end
		end
		table.remove(r.list, i)
		data.gold += qq.gold or 0
		data.soulstone = (data.soulstone or 0) + (qq.soul or 0)
		if #r.list < Requests.MAX and (r.nextAt or 0) < os.time() then
			r.nextAt = os.time() + Requests.PERIOD -- 자리가 났으니 30분 뒤 다음 의뢰
		end
		ok = true
	end)
	if not ok then
		return
	end
	if (q.exp or 0) > 0 then
		PlayerData.addExp(p, q.exp)
	end
	notify(p, "의뢰 완료 — " .. Requests.title(q), "reward")
	require(script.Parent.DailyService).bump(p, "request", 1) -- 12-19 오늘의 목표
	require(script.Parent.MainQuestService).event(p, "request") -- 12-23 메인 퀘스트
	notify(p, "+" .. Requests.rewardText(q), "reward")
	if q.kind ~= "hunt" then
		pcall(function() -- 가방·장비창 소재 수 다시 보내기(있으면)
			local EquipmentService = require(script.Parent.EquipmentService)
			if EquipmentService.push then
				EquipmentService.push(p)
			end
		end)
	end
	PlayerData.save(p)
	publish(p)
end

local function drop(p: Player, id: any)
	local d = PlayerData.get(p)
	if not d then
		return
	end
	local q = find(store(d), id)
	if not q or q.state ~= "active" then
		return
	end
	PlayerData.update(p, function(data)
		local r = store(data)
		local _, i = find(r, id)
		if i then
			table.remove(r.list, i)
		end
		if (r.nextAt or 0) < os.time() then
			r.nextAt = os.time() + Requests.PERIOD
		end
	end)
	notify(p, "의뢰를 포기했다 — " .. Requests.title(q), "info")
	publish(p)
end

-- 던전에서 몬스터를 잡음(보상을 받는 사람마다)
function RequestService.onKill(p: Player)
	local d = PlayerData.get(p)
	if not d or not d.requests or #d.requests.list == 0 then
		return
	end
	local floor = RequestService.floorOf and RequestService.floorOf(p) or nil
	if not floor then
		return
	end
	local done = {}
	local changed = false
	PlayerData.update(p, function(data)
		for _, q in store(data).list do
			if q.state == "active" and q.kind == "hunt" and floor >= (q.floor or 1) and (q.prog or 0) < q.need then
				q.prog = (q.prog or 0) + 1
				changed = true
				if q.prog >= q.need then
					table.insert(done, q)
				end
			end
		end
	end)
	for _, q in done do
		notify(p, "의뢰 목표 달성 — 교관에게 보고하자", "request")
	end
	if changed then
		publish(p)
	end
end

-- 의뢰가 막 열렸을 때(마을 부탁을 다 끝낸 순간) 바로 하나 채운다
function RequestService.refresh(p: Player)
	tick(p)
	publish(p)
end

function RequestService.start()
	Remotes.RequestAction.OnServerEvent:Connect(function(p: Player, kind: any, id: any)
		if type(id) ~= "string" then
			return
		end
		if kind == "accept" then
			accept(p, id)
		elseif kind == "turnin" then
			turnin(p, id)
		elseif kind == "drop" then
			drop(p, id)
		end
	end)
	PlayerData.onLoaded(function(p: Player)
		tick(p, true)
		publish(p)
	end)
	for _, p in Players:GetPlayers() do
		tick(p, true)
	end
	-- 초보자 퀘스트를 막 끝내면 바로 첫 의뢰
	local function watch(p: Player)
		p:GetAttributeChangedSignal("BeginnerStep"):Connect(function()
			tick(p)
		end)
	end
	Players.PlayerAdded:Connect(watch)
	for _, p in Players:GetPlayers() do
		watch(p)
	end
	task.spawn(function()
		while true do
			task.wait(30)
			for _, p in Players:GetPlayers() do
				local ok, err = pcall(tick, p)
				if not ok then
					warn("[Request] " .. tostring(err))
				end
			end
		end
	end)
end

-- 개발 명령: 의뢰를 바로 채움(/request)
function RequestService.devFill(p: Player)
	PlayerData.update(p, function(data)
		store(data).nextAt = 1
	end)
	tick(p)
end

return RequestService
