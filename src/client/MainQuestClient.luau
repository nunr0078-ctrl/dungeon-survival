-- 메인 퀘스트 화면 쪽 데이터(12-23) — 서버 MainQuestService 의 속성 "MainQuest" · "QuestFresh" 를 읽어
--   왼쪽 안내 줄(Guide) · 교관 대화(InstructorClient) · 들르기 대화(TownNpcClient) · 퀘스트 창(QuestWindow)이 같이 쓴다
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MainQuests = require(ReplicatedStorage.Shared.Config.MainQuests)
local Lines = require(ReplicatedStorage.Shared.Config.MainQuestLines)
local Instructors = require(ReplicatedStorage.Shared.Config.Instructors)
local TownNpcs = require(ReplicatedStorage.Shared.Config.TownNpcs)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local player = Players.LocalPlayer

local MainQuestClient = {}
MainQuestClient.changed = Instance.new("BindableEvent")

local data = { i = 1, on = false, prog = {}, clears = 0, open = false }

local function parse()
	local js = player:GetAttribute("MainQuest")
	local ok, t = pcall(HttpService.JSONDecode, HttpService, if type(js) == "string" then js else "")
	if ok and type(t) == "table" then
		data = t
		data.prog = data.prog or {}
	end
end

local function level(): number
	return player:GetAttribute("Level") or 1
end

function MainQuestClient.data()
	return data
end

-- 지금 묶음(다 했거나 아직 초보자 퀘스트 중이면 nil)
function MainQuestClient.current()
	return if data.open then MainQuests.list[data.i] else nil
end

-- "locked" 레벨이 모자람 · "offer" 교관이 부름 · "active" 하는 중 · "ready" 보고만 남음 · "end" 다 함
function MainQuestClient.state(): string
	local q = MainQuestClient.current()
	if not q then
		return if data.open then "end" else "none"
	elseif data.on then
		return if not q.small and not q.send and MainQuests.ready(q, data.prog) then "ready" else "active"
	end
	return if level() >= q.lv then "offer" else "locked"
end

function MainQuestClient.line(q)
	return Lines.get(player:GetAttribute("Job") or "", q.id)
end

function MainQuestClient.giverName(): string
	local info = Instructors.list[player:GetAttribute("Job") or ""]
	return info and info.name or "교관"
end

-- 지금 할 단계(순서대로 첫 번째 안 끝난 것, 보고는 나머지를 다 했을 때만)
function MainQuestClient.nextStep(q)
	-- 부탁: 아직 안 만난 NPC → 하는 중 → 돌아갈 것 순서(마을 일 먼저, 던전은 한 번에)
	for phase = 0, 2 do
		for _, s in q.steps do
			if s.favor and MainQuests.stepProg(data.prog, s) == phase then
				return s
			end
		end
	end
	for _, s in q.steps do
		if not s.report and MainQuests.stepProg(data.prog, s) < s.need then
			return s
		end
	end
	return q.steps[#q.steps]
end

local function inTown(): boolean
	return (player:GetAttribute("RunEndsAt") or 0) <= 0
end

-- 목표 자리: 표식을 띄울 곳(함수)과 이름
function MainQuestClient.target(tg: string?)
	if tg == "gate" then
		return function()
			return if inTown() then workspace:GetAttribute("DungeonGate") else nil
		end, "던전 입구"
	elseif tg == "instructor" then
		return function()
			return if inTown() then workspace:GetAttribute("Instructor_" .. (player:GetAttribute("Job") or "")) else nil
		end, MainQuestClient.giverName()
	elseif tg and tg:sub(1, 4) == "npc:" then
		local id = tg:sub(5)
		if id == "race" then
			id = "Race" .. (player:GetAttribute("Race") or "")
		end
		return function()
			return if inTown() then workspace:GetAttribute("TownNpc_" .. id) else nil
		end, TownNpcs.byId[id] and TownNpcs.byId[id].name or id
	end
	return nil, nil
end

-- 왼쪽 위 안내 목록 한 줄 + 바뀌었는지 볼 열쇠
function MainQuestClient.entry()
	local q = MainQuestClient.current()
	local st = MainQuestClient.state()
	if not q then
		return nil, nil
	end
	if st == "locked" then
		return { id = "main", group = "메인 퀘스트", step = "지금 Lv " .. level(), title = if q.small then "Lv " .. q.lv .. " 되기" else string.format("Lv %d 되면 %s에게", q.lv, MainQuestClient.giverName()) }, nil
	elseif st == "offer" or st == "ready" then
		local pos, place = MainQuestClient.target("instructor")
		return { id = "main", group = "메인 퀘스트", step = q.name, title = MainQuestClient.giverName() .. (if st == "ready" then "에게 보고하기" else "에게 가 보기"), target = pos, place = place },
			q.id .. st
	end
	local s = MainQuestClient.nextStep(q)
	local done = 0
	for _, x in q.steps do
		if not x.report and MainQuests.stepProg(data.prog, x) >= x.need then
			done += 1
		end
	end
	local title, tg, have, need = MainQuests.view(s, data.prog)
	local pos, place = MainQuestClient.target(tg)
	return {
		id = "main", group = "메인 퀘스트", step = if q.send then string.format("%s  %d / %d", q.name, q.num, #MainQuests.SEND) elseif #q.steps > 1 then string.format("%s  %d / %d", q.name, done, #q.steps) else q.name, title = title,
		progress = if need and need > 1 then { have, need } else nil, target = pos, place = place,
	}, q.id .. s.id .. (if s.favor then MainQuests.stepProg(data.prog, s) else "")
end

-- 이 NPC 에게 들르는 단계가 남아 있나(TownNpcClient)
function MainQuestClient.visiting(npcId: string)
	local q = MainQuestClient.current()
	if not q or not data.on then
		return nil
	end
	local want = if npcId == "Race" .. (player:GetAttribute("Race") or "") then "race" else npcId
	for _, s in q.steps do
		if s.ev == "talk" and s.arg == want and MainQuests.stepProg(data.prog, s) < s.need then
			return s
		end
	end
	return nil
end

-- 이 NPC 와 나눌 부탁 이야기: 단계, "ask"(부탁받기) | "back"(다 하고 알리기 · 전해 주기)
function MainQuestClient.favorAt(npcId: string)
	local q = MainQuestClient.current()
	if not q or not data.on then
		return nil
	end
	for _, s in q.steps do
		if s.favor then
			local phase = MainQuests.stepProg(data.prog, s)
			if phase == 0 and s.npc == npcId then
				return s, "ask"
			elseif phase == 2 and s.npc == npcId or phase == 1 and s.task.kind == "deliver" and s.task.to == npcId then
				return s, "back"
			end
		end
	end
	return nil
end

-- NPC 머리 위 표시: 부탁이 있으면 깃펜, 알릴 게 있으면 금빛(교관·종족 스승은 RequestClient 가)
local marks: { [string]: { bb: BillboardGui, want: string } } = {}
local function npcHead(id: string): BasePart?
	for _, d in workspace:GetDescendants() do
		if d:IsA("ProximityPrompt") and d:GetAttribute("TownNpc") == id then
			local m = d:FindFirstAncestorOfClass("Model")
			local h = m and m:FindFirstChild("Head")
			return if h and h:IsA("BasePart") then h else nil
		end
	end
	return nil
end
local function refreshNpcMarks()
	local RequestClient = require(script.Parent.RequestClient)
	for _, id in { "Librarian", "Priest", "BountyClerk", "Merchant", "Broker", "Smith", "HallKeeper" } do
		local _, kind = MainQuestClient.favorAt(id)
		local want = if kind == "back" then "ready" elseif kind == "ask" then "offer" else nil
		local cur = marks[id]
		if cur and (cur.want ~= want or not cur.bb.Parent or not (cur.bb.Adornee and cur.bb.Adornee:IsDescendantOf(workspace))) then
			RequestClient.unmark(cur.bb)
			marks[id] = nil
			cur = nil
		end
		if want and not cur then
			local h = npcHead(id)
			if h then
				marks[id] = { bb = RequestClient.mark(h, want), want = want }
			end
		end
	end
end

---------------------------------------------------------------- 교관 대화
local function waitUntil(fn: () -> boolean): boolean
	local t0 = os.clock()
	while not fn() and os.clock() - t0 < 4 do
		task.wait(0.1)
	end
	return fn()
end

-- 초보자 퀘스트를 막 보고한 그 자리에서 이어서 첫 사람을 짚어 준다
function MainQuestClient.waitOffer(): boolean
	return waitUntil(function()
		return MainQuestClient.state() == "offer"
	end)
end

-- 줄 일·보고할 일이 있으면 먼저 말한다. true = 대화가 끝남 · false = 할 말 없음(또는 「다른 이야기」)
function MainQuestClient.instructor(line, info): boolean
	local q = MainQuestClient.current()
	local st = MainQuestClient.state()
	if not q or (st ~= "offer" and st ~= "ready") then
		return false
	end
	local L = MainQuestClient.line(q)
	if st == "ready" then
		local pick = line(info.reportAsk, { { text = "보고한다", primary = true }, { text = "다른 이야기" }, { text = "나중에" } })
		if pick ~= 1 then
			return pick ~= 2
		end
		local from = data.i
		Remotes.QuestEvent:FireServer("mainReport")
		if waitUntil(function()
			return data.i ~= from
		end) then
			line(L.done, { { text = "알겠습니다", primary = true } })
		else
			line(info.fail, { { text = "알겠습니다", primary = true } })
		end
		return true
	end
	local pick = line(L.offer, { { text = if q.send then "가 보겠습니다" else "맡겠습니다", primary = true }, { text = "다른 이야기" }, { text = "나중에" } })
	if pick == 1 then
		Remotes.QuestEvent:FireServer("mainAccept")
		waitUntil(function()
			return data.on
		end)
		return true
	end
	return pick ~= 2
end

-- 막 끝내서 아직 붉은 줄을 안 보여 준 것들(퀘스트 창)
function MainQuestClient.fresh(): { [string]: boolean }
	local out = {}
	for k in string.gmatch(player:GetAttribute("QuestFresh") or "", "[^,]+") do
		out[k] = true
	end
	return out
end
function MainQuestClient.seen(keys: { string })
	if #keys > 0 then
		Remotes.QuestEvent:FireServer("seen", table.concat(keys, ","))
	end
end

function MainQuestClient.start()
	parse()
	player:GetAttributeChangedSignal("MainQuest"):Connect(function()
		parse()
		MainQuestClient.changed:Fire()
	end)
	for _, a in { "Level", "QuestFresh", "Ach", "Attend" } do
		player:GetAttributeChangedSignal(a):Connect(function()
			MainQuestClient.changed:Fire()
		end)
	end
	local RequestClient = require(script.Parent.RequestClient)
	RequestClient.mainState = MainQuestClient.state
	MainQuestClient.changed.Event:Connect(function()
		task.defer(RequestClient.refreshMarks)
	end)
	MainQuestClient.changed.Event:Connect(function()
		task.defer(refreshNpcMarks)
	end)
	task.spawn(function() -- 마을이 늦게 받아지거나 던전에서 돌아왔을 때
		while true do
			task.wait(4)
			refreshNpcMarks()
		end
	end)
	MainQuestClient.changed:Fire()
end

return MainQuestClient
