-- 메인 퀘스트 진행(12-23) — 내용은 Config/MainQuests, 교관 말은 Config/MainQuestLines
--   저장: d.quests.main = { i = 지금 묶음 번호(1~, 끝까지 하면 개수 + 1), on = 받았나, called = 부른다고 알렸나, prog = { [단계 id] = 수 } }
--         d.quests.fresh = { ["m20:ifrit"] = true … } 막 끝냈는데 아직 퀘스트 창에서 붉은 줄이 그어지는 걸 못 본 것(던전 → 마을로 옮겨도 남게 서버에)
--         d.maxFloor = 가장 깊이 가 본 층
--   화면: 속성 "MainQuest"(JSON { i, on, prog, clears }) · "QuestFresh"(JSON 목록)
--   Remotes.QuestEvent: ("talk", npcId) 들르기 · ("mainAccept") · ("mainReport") · ("favor", 단계 id) 부탁 받기·알리기 · ("seen", 창에서 본 것들)
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MainQuests = require(ReplicatedStorage.Shared.Config.MainQuests)
local Instructors = require(ReplicatedStorage.Shared.Config.Instructors)
local Quests = require(ReplicatedStorage.Shared.Config.Quests)
local Manastones = require(ReplicatedStorage.Shared.Config.Manastones)
local Materials = require(ReplicatedStorage.Shared.Config.Materials)
local Items = require(ReplicatedStorage.Shared.Config.Items)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local PlayerData = require(script.Parent.PlayerData)
local GuildService = require(script.Parent.GuildService)

local MainQuestService = {}

local function notify(p: Player, text: string, kind: string?)
	Remotes.Notify:FireClient(p, text, kind)
end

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

local function store(d)
	d.quests = d.quests or {}
	local m = d.quests.main
	if not m then
		m = { v = 2, i = 1, on = false, prog = {} }
		d.quests.main = m
	end
	if m.v ~= 2 then -- 12-23 앞에 「마을의 부탁」을 넣어 번호가 밀림(공개 전이라 처음부터)
		m = { v = 2, i = 1, on = false, prog = {} }
		d.quests.main = m
	end
	m.prog = m.prog or {}
	return m
end

-- 직업이 있고 초보자 퀘스트를 끝낸 사람만
local function eligible(d): boolean
	local b = d and d.quests and d.quests.beginner
	return b ~= nil and (d.job or "") ~= "" and (b.step or 0) > #Quests.beginner.steps
end

local function giver(d): string
	local info = Instructors.list[d.job or ""]
	return info and info.name or "교관"
end

local function clears(d): number
	return (d.hof and d.hof.clears) or 0
end

-- 가장 깊이 가 본 층(이 칸이 생기기 전 사람은 업적·클리어로 어림)
local function maxFloor(d): number
	local ach = d.ach or {}
	local n = d.maxFloor or 0
	if clears(d) > 0 or ach.floor10Clear then
		n = math.max(n, 10)
	elseif ach.primeLand then
		n = math.max(n, 9)
	elseif ach.floor8 then
		n = math.max(n, 8)
	elseif ach.floor5 then
		n = math.max(n, 5)
	end
	return n
end

-- 저장된 값만 보고 아는 단계(이미 한 것은 받자마자 완료)
local CHECK = {
	floor = function(d, s)
		return if maxFloor(d) >= s.arg then 1 else 0
	end,
	essence = function(d)
		return #(d.essences or {})
	end,
	weapon = function(d)
		local best = 0
		for _, it in d.equipment or {} do
			if it.slot == "weapon" then
				best = math.max(best, it.level or 0)
			end
		end
		return best
	end,
	kill = function(d, s) -- 도감 처치 기록
		local k = d.codex and d.codex.kills
		return if k and (k[s.arg] or 0) > 0 then 1 else 0
	end,
	race = function(d)
		return (d.raceEnh and d.raceEnh.stage) or 0
	end,
	essEnh = function(d)
		local best = 0
		for _, e in d.essences or {} do
			best = math.max(best, e.enh or 0)
		end
		return best
	end,
	clear = clears,
}

-- 부탁(favor)에서 지금 가진 양
local function matCount(d): number
	local n = 0
	for id in Materials.list do
		n += (d.items or {})[Materials.itemId(id)] or 0
	end
	return n
end
local TASK = {
	kinds = function(d)
		local n = 0
		for _, c in (d.codex and d.codex.kills) or {} do
			if c > 0 then
				n += 1
			end
		end
		return n
	end,
	stone = function(d, t)
		return Manastones.count(d, t.g)
	end,
	mat = matCount,
	floor = function(d, t)
		return if maxFloor(d) >= t.floor then 1 else 0
	end,
}

function MainQuestService.publish(p: Player)
	local d = PlayerData.get(p)
	if not d then
		return
	end
	local m = store(d)
	local ok, js = pcall(HttpService.JSONEncode, HttpService, {
		i = m.i, on = m.on == true, prog = if next(m.prog) then m.prog else nil, clears = clears(d), open = eligible(d),
	})
	if ok then
		p:SetAttribute("MainQuest", js)
	end
	local list = {}
	for k in d.quests.fresh or {} do
		table.insert(list, k)
	end
	table.sort(list)
	p:SetAttribute("QuestFresh", table.concat(list, ","))
end
local publish = MainQuestService.publish

-- 막 끝낸 것 표시(퀘스트 창이 붉은 줄을 그어 보여 준 뒤 지움). 오늘의 목표도 같이 씀
function MainQuestService.markFresh(d, key: string)
	d.quests.fresh = d.quests.fresh or {}
	d.quests.fresh[key] = true
end

local recheck

local function complete(p: Player, q)
	local d = PlayerData.get(p)
	if not d then
		return
	end
	local newTitle = false
	PlayerData.update(p, function(data)
		local m = store(data)
		m.i = q.index + 1
		m.on = false
		m.called = nil
		m.prog = {}
		MainQuestService.markFresh(data, q.id)
		data.gold += q.gold or 0
		data.soulstone = (data.soulstone or 0) + (q.soul or 0)
		if q.title and not data.titles[q.title] then
			data.titles[q.title] = os.time()
			newTitle = true
			if (data.title or "") == "" or table.find(MainQuests.TITLES, data.title) then
				data.title = q.title
			end
		end
	end)
	notify(p, string.format("메인 퀘스트 완료 · %s", q.name), "reward")
	local parts = {}
	if (q.exp or 0) > 0 then
		table.insert(parts, "경험치 " .. comma(q.exp))
	end
	if (q.gold or 0) > 0 then
		table.insert(parts, comma(q.gold) .. " G")
	end
	if (q.soul or 0) > 0 then
		table.insert(parts, "영혼석 " .. q.soul)
	end
	notify(p, "+" .. table.concat(parts, " · "), "reward")
	if newTitle then
		notify(p, "칭호 「" .. q.title .. "」 획득", "reward")
	end
	if (q.exp or 0) > 0 then
		PlayerData.addExp(p, q.exp)
	end
	publish(p)
	task.spawn(PlayerData.save, p)
	recheck(p)
end

-- 단계 하나가 막 끝났을 때 알림
local function stepDone(p: Player, d, q, s)
	local m = store(d)
	notify(p, string.format("메인 퀘스트 · %s 완료", s.title), "request")
	if not q.small and MainQuests.ready(q, m.prog) then
		notify(p, string.format("다 끝냈다. %s에게 보고하자", giver(d)), "info")
	end
end

-- 저장된 값으로 단계를 다시 보고, 레벨이 됐으면 부른다
recheck = function(p: Player)
	local d = PlayerData.get(p)
	if not eligible(d) then
		return
	end
	local m = store(d)
	local q = MainQuests.list[m.i]
	if not q then
		return
	end
	if not m.on then
		if (d.level or 1) < q.lv or m.called then
			return
		end
		PlayerData.update(p, function(data)
			local mm = store(data)
			mm.called = true
			if q.small then
				mm.on = true
			end
		end)
		notify(p, if q.small then "새 메인 퀘스트 · " .. q.name else string.format("레벨 %d · %s이(가) 부른다", q.lv, giver(d)), "request")
		publish(p)
		if not q.small then
			return
		end
	end
	local done = {}
	local changed = false
	for _, s in q.steps do
		if s.favor and m.prog[s.id] == 1 or s.favor and m.prog[s.id] == 2 then -- 부탁: 모은 양이 차면 「돌아가기」로, 써 버려서 모자라지면 다시
			local t = s.task
			local key = s.id .. "_n"
			local n = if TASK[t.kind] then math.min(t.need, TASK[t.kind](d, t)) else m.prog[key] or 0
			local phase = if t.kind ~= "deliver" and n >= t.need then 2 else 1
			if n ~= (m.prog[key] or 0) or phase ~= m.prog[s.id] then
				changed = true
				local up = phase > m.prog[s.id]
				PlayerData.update(p, function(data)
					local pr = store(data).prog
					pr[key] = n
					pr[s.id] = phase
				end)
				if up then
					notify(p, string.format("%s 완료 · %s", t.title, s.back), "request")
				end
			end
		elseif s.auto then
			local v = math.min(s.need, CHECK[s.auto](d, s))
			if v > (m.prog[s.id] or 0) then -- 한번 찬 단계는 정수를 지우거나 무기를 잃어도 그대로
				changed = true
				PlayerData.update(p, function(data)
					store(data).prog[s.id] = v
					if v >= s.need then
						MainQuestService.markFresh(data, q.id .. ":" .. s.id)
					end
				end)
				if v >= s.need then
					table.insert(done, s)
				end
			end
		end
	end
	if changed then
		for _, s in done do
			stepDone(p, d, q, s)
		end
		publish(p)
	end
	if q.small and MainQuests.ready(q, store(d).prog) then
		complete(p, q)
	end
end
MainQuestService.recheck = function(p: Player)
	recheck(p)
end

-- 사건: gear(사거나 만듦) · craft(만듦) · elite · rift · request · talk(arg = NPC)
function MainQuestService.event(p: Player, ev: string, arg: any?, n: number?)
	local d = PlayerData.get(p)
	if not eligible(d) then
		return
	end
	local m = store(d)
	local q = m.on and MainQuests.list[m.i]
	if not q then
		return
	end
	local touched, done = false, {}
	for _, s in q.steps do
		local cur = m.prog[s.id] or 0
		if s.favor and cur == 1 and s.task.kind == ev then -- 부탁 중 사건으로 세는 것(정예)
			touched = true
			PlayerData.update(p, function(data)
				local pr = store(data).prog
				pr[s.id .. "_n"] = math.min(s.task.need, (pr[s.id .. "_n"] or 0) + (n or 1))
			end)
			task.defer(recheck, p)
		end
		if s.ev == ev and cur < s.need and (s.arg == nil or s.arg == arg) then
			local v = math.min(s.need, cur + (n or 1))
			touched = true
			PlayerData.update(p, function(data)
				store(data).prog[s.id] = v
				if v >= s.need then
					MainQuestService.markFresh(data, q.id .. ":" .. s.id)
				end
			end)
			if v >= s.need then
				table.insert(done, s)
			end
		end
	end
	if not touched then
		return
	end
	for _, s in done do
		stepDone(p, d, q, s)
	end
	publish(p)
	if #done > 0 then
		recheck(p)
	end
end

-- 균열 단계가 남아 있나(그동안 균열이 열릴 확률을 올린다 — RiftOpen)
function MainQuestService.wantsRift(p: Player): boolean
	local d = PlayerData.get(p)
	if not d or not eligible(d) then
		return false
	end
	local m = store(d)
	local q = m.on and MainQuests.list[m.i]
	for _, s in (q and q.steps) or {} do
		if s.ev == "rift" and (m.prog[s.id] or 0) < s.need then
			return true
		end
	end
	return false
end

local function accept(p: Player)
	local d = PlayerData.get(p)
	if not eligible(d) or not GuildService.isNear(p, d.job) then
		return
	end
	local m = store(d)
	local q = MainQuests.list[m.i]
	if not q or m.on or q.small or (d.level or 1) < q.lv then
		return
	end
	PlayerData.update(p, function(data)
		local mm = store(data)
		mm.on = true
		mm.prog = {}
	end)
	publish(p)
	recheck(p)
	task.spawn(PlayerData.save, p)
end

local function report(p: Player)
	local d = PlayerData.get(p)
	if not eligible(d) or not GuildService.isNear(p, d.job) then
		return
	end
	local m = store(d)
	local q = MainQuests.list[m.i]
	if q and m.on and not q.small and MainQuests.ready(q, m.prog) then
		complete(p, q)
	end
end

local function nearNpc(p: Player, id: string): boolean
	local pos = workspace:GetAttribute("TownNpc_" .. id)
	local root = p.Character and p.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	return typeof(pos) == "Vector3" and root ~= nil and (root.Position - pos).Magnitude < 16
end

-- 부탁: 그 NPC 곁에서 받기 · 다 하고 알리기 · 전해 주기
local function favor(p: Player, id: any)
	local d = PlayerData.get(p)
	if type(id) ~= "string" or not eligible(d) then
		return
	end
	local m = store(d)
	local q = m.on and MainQuests.list[m.i]
	local s = nil
	for _, x in (q and q.steps) or {} do
		if x.favor and x.id == id then
			s = x
		end
	end
	if not s then
		return
	end
	local phase = m.prog[s.id] or 0
	local t = s.task
	if phase == 0 then
		if nearNpc(p, s.npc) then
			PlayerData.update(p, function(data)
				store(data).prog[s.id] = 1
			end)
			publish(p)
			recheck(p)
		end
		return
	end
	local deliver = t.kind == "deliver"
	if phase ~= (if deliver then 1 else 2) or not nearNpc(p, if deliver then t.to else s.npc) then
		return
	end
	local ok = true
	PlayerData.update(p, function(data)
		if t.kind == "stone" then
			ok = Manastones.take(data, t.g, t.need) == true
		elseif t.kind == "mat" then -- 싼 소재부터 건넨다
			ok = matCount(data) >= t.need
			if ok then
				local ids = {}
				for mid in Materials.list do
					table.insert(ids, mid)
				end
				table.sort(ids, function(a, b)
					local pa, pb = Materials.price(a), Materials.price(b)
					return if pa == pb then a < b else pa < pb
				end)
				local left = t.need
				for _, mid in ids do
					local key = Materials.itemId(mid)
					local use = math.min(left, data.items[key] or 0)
					if use > 0 then
						data.items[key] -= use
						if data.items[key] <= 0 then
							data.items[key] = nil
						end
						left -= use
					end
				end
			end
		end
		if not ok then
			return
		end
		store(data).prog[s.id] = 3
		MainQuestService.markFresh(data, q.id .. ":" .. s.id)
		local g = s.gift or {}
		data.gold += g.gold or 0
		if g.item then
			data.items[g.item[1]] = (data.items[g.item[1]] or 0) + g.item[2]
		end
		if g.stone then
			Manastones.add(data, g.stone[1], g.stone[2])
		end
	end)
	if not ok then
		recheck(p)
		return
	end
	local parts, g = {}, s.gift or {}
	if g.gold then
		table.insert(parts, comma(g.gold) .. " G")
	end
	if g.item then
		table.insert(parts, Items.name(g.item[1]) .. " " .. g.item[2] .. "개")
	end
	if g.stone then
		table.insert(parts, Manastones.name(g.stone[1]) .. " " .. g.stone[2] .. "개")
	end
	notify(p, "+" .. table.concat(parts, " · "), "reward")
	pcall(function()
		require(script.Parent.EquipmentService).push(p)
	end)
	if g.item then
		pcall(function()
			require(script.Parent.ConsumableService).publish(p)
		end)
	end
	publish(p)
	recheck(p)
	task.spawn(PlayerData.save, p)
end

-- 개발 명령 /mainq <레벨 5~50> [on]
function MainQuestService.dev(p: Player, lv: number, on: boolean)
	PlayerData.update(p, function(d)
		for i, q in MainQuests.list do
			if (q.num or q.lv) == lv then
				d.quests.main = { v = 2, i = i, on = on, called = on, prog = {} }
			end
		end
	end)
	publish(p)
	recheck(p)
end

function MainQuestService.start(MonsterService, DungeonRun)
	table.insert(DungeonRun.floorListeners, function(p: Player, floor: number)
		local d = PlayerData.get(p)
		if d and floor > (d.maxFloor or 0) then
			PlayerData.update(p, function(data)
				data.maxFloor = floor
			end)
			recheck(p)
		end
	end)
	table.insert(MonsterService.killListeners, function(rec, rewardees)
		local def = rec and rec.def
		if not ((rec and rec.elite) or (def and (def.boss or def.rank == "elite" or def.rank == "guardian"))) then
			return
		end
		for p in rewardees or {} do
			if DungeonRun.inRun(p) then
				MainQuestService.event(p, "elite")
			end
		end
	end)
	Remotes.QuestEvent.OnServerEvent:Connect(function(p: Player, kind: any, arg: any)
		if kind == "mainAccept" then
			accept(p)
		elseif kind == "mainReport" then
			report(p)
		elseif kind == "favor" then
			favor(p, arg)
		elseif kind == "talk" and type(arg) == "string" and #arg < 30 and nearNpc(p, arg) then
			local d = PlayerData.get(p)
			if d and arg == "Race" .. (d.race or "") then
				MainQuestService.event(p, "talk", "race")
			else
				MainQuestService.event(p, "talk", arg)
			end
		elseif kind == "seen" and type(arg) == "string" and #arg < 600 then
			local d = PlayerData.get(p)
			if d and d.quests.fresh and next(d.quests.fresh) then
				PlayerData.update(p, function(data)
					for k in string.gmatch(arg, "[^,]+") do
						data.quests.fresh[k] = nil
					end
				end)
				publish(p)
			end
		end
	end)
	local function hello(p: Player)
		publish(p)
		recheck(p)
	end
	PlayerData.onLoaded(hello)
	for _, p in Players:GetPlayers() do
		hello(p)
	end
	local function watch(p: Player)
		for _, a in { "BeginnerStep", "Job", "Level" } do
			p:GetAttributeChangedSignal(a):Connect(function()
				task.defer(hello, p)
			end)
		end
	end
	Players.PlayerAdded:Connect(watch)
	for _, p in Players:GetPlayers() do
		watch(p)
	end
	task.spawn(function() -- 정수 흡수·강화·종족 강화처럼 저장 값이 바뀌는 단계
		while true do
			task.wait(2)
			for _, p in Players:GetPlayers() do
				local ok, err = pcall(recheck, p)
				if not ok then
					warn("[MainQuest] " .. tostring(err))
				end
			end
		end
	end)
end

return MainQuestService
