-- 퀘스트 목표 안내: 왼쪽 목록(QuestTracker)에 무엇을 띄울지 정한다.
--  · 종족 뽑기 뒤 직업이 없으면 「길드로 가 보자」(길드 입구)
--  · 전직하면 초보자 퀘스트(서버가 BeginnerStep·BeginnerProg 속성으로 알려 줌)
-- 단계가 바뀌면 화면 위 「새 목표」 알림을 띄운다.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Quests = require(ReplicatedStorage.Shared.Config.Quests)
local Instructors = require(ReplicatedStorage.Shared.Config.Instructors)
local TownNpcs = require(ReplicatedStorage.Shared.Config.TownNpcs)
local QuestTracker = require(script.Parent.QuestTracker)
local Toast = require(script.Parent.Toast)
local RequestClient = require(script.Parent.RequestClient)
local QuestPins = require(script.Parent.QuestPins)
local MainQuestClient = require(script.Parent.MainQuestClient)
local Daily = require(ReplicatedStorage.Shared.Config.Daily)

local player = Players.LocalPlayer

local Guide = {}

local raceDone = false -- 종족 연출이 끝났는지(첫 접속 안내 시점)
local lastKey = nil -- 마지막으로 알린 목표

local function job(): string
	return player:GetAttribute("Job") or ""
end

-- 광장에 있을 때만 던전 입구를 가리킴(던전 안에선 목표 표식 없음)
local function gateIfInPlaza(): Vector3?
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local gate = workspace:GetAttribute("DungeonGate")
	if root and gate and Vector3.new(root.Position.X, 0, root.Position.Z).Magnitude < 150 and math.abs(root.Position.Y) < 60 then
		return gate
	end
	return nil
end

local function refresh()
	local list = {}
	local key = nil
	if job() == "" then
		if raceDone then
			-- 처음이면 「길드로 가 보자」, 직업을 초기화한 뒤면 「새 직업 배우기」
			local again = (player:GetAttribute("BeginnerStep") or 0) > 0
			table.insert(list, {
				id = "toGuild", group = if again then "길드" else "첫 걸음", title = if again then "교관에게 새 직업 배우기" else "길드로 가 보자",
				target = workspace:GetAttribute("GuildEntrance"), place = "길드",
			})
			key = if again then "relearn" else "toGuild"
		end
	else
		local q = Quests.beginner
		local stepN = player:GetAttribute("BeginnerStep") or 0
		local step = q.steps[stepN]
		if step then
			local entry = { id = "beginner", group = q.name, step = stepN .. " / " .. #q.steps, title = step.title }
			if step.need > 1 then
				entry.progress = { player:GetAttribute("BeginnerProg") or 0, step.need }
			end
			local tg = step.target or ""
			if tg == "gate" then
				entry.target, entry.place = gateIfInPlaza, "던전 입구"
			elseif tg == "instructor" then
				entry.target = workspace:GetAttribute("Instructor_" .. job())
				entry.place = Instructors.list[job()] and Instructors.list[job()].name or "교관"
			elseif tg:sub(1, 4) == "npc:" then -- 마을 NPC(12-10 튜토리얼): 광장·마을에 있을 때만
				local id = tg:sub(5)
				entry.target = function()
					if (player:GetAttribute("RunEndsAt") or 0) > 0 then
						return nil
					end
					return workspace:GetAttribute("TownNpc_" .. id)
				end
				entry.place = TownNpcs.byId[id] and TownNpcs.byId[id].name or id
			end
			table.insert(list, entry)
			key = "beginner" .. stepN
		else -- 12-23 초보자 퀘스트가 끝나면 메인 퀘스트 한 줄
			local entry, k = MainQuestClient.entry()
			if entry then
				table.insert(list, entry)
				key = k
			end
		end
	end
	-- 12-19 퀘스트 창 고정 핀: 고정한 것만(기본 = 받은 의뢰 전부) · 오늘의 목표도 고정하면 여기에
	local pins = QuestPins.list()
	for _, key in pins do
		if string.sub(key, 1, 6) == "daily_" then
			local i = tonumber(string.sub(key, 7))
			local g = i and QuestPins.daily().goals and QuestPins.daily().goals[i]
			if g and not g.claimed then
				local done = (g.prog or 0) >= g.need
				table.insert(list, {
					id = key, group = "오늘의 목표", step = if done then "완료" else QuestPins.resetText(),
					title = Daily.title(g), progress = if done then nil else { g.prog or 0, g.need },
				})
			end
		end
	end
	for _, e in RequestClient.entries() do -- 12-18 주기 의뢰: 퀘스트 줄 아래(의뢰 시안 A)
		if table.find(pins, e.id) then
			table.insert(list, e)
		end
	end
	QuestTracker.set(list)
	if key and key ~= lastKey then
		lastKey = key
		local title = list[1].title
		QuestTracker.announce(title)
		if key == "toGuild" then
			task.delay(1.2, function()
				if job() == "" then
					Toast.show("길드 교관에게 말을 걸면 직업을 얻을 수 있다")
				end
			end)
		end
	elseif not key then
		lastKey = nil
	end
end

-- 종족 연출이 끝난 뒤(또는 접속 직후 연출이 없을 때) HUD가 부른다
function Guide.afterRace()
	raceDone = true
	refresh()
end

function Guide.start()
	raceDone = raceDone or (player:GetAttribute("Race") or "") ~= "" and not player:GetAttribute("RaceJustRolled")
	for _, name in { "Job", "BeginnerStep", "BeginnerProg" } do
		player:GetAttributeChangedSignal(name):Connect(refresh)
	end
	RequestClient.changed.Event:Connect(refresh)
	MainQuestClient.changed.Event:Connect(refresh)
	QuestPins.changed.Event:Connect(refresh)
	-- 직업이 이미 있으면(재접속) 연출을 기다릴 필요 없음
	if job() ~= "" then
		refresh()
	end
	player:GetAttributeChangedSignal("DataLoaded"):Connect(function()
		if job() ~= "" then
			refresh()
		end
	end)
end

return Guide
