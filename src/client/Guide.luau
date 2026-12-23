-- 퀘스트 목표 안내: 왼쪽 목록(QuestTracker)에 무엇을 띄울지 정한다.
--  · 종족 뽑기 뒤 직업이 없으면 「길드에서 직업 얻기」(길드 입구) → 도착하면 「원하는 교관에게 말 걸기」 + 교관 머리 위 한 줄 소개
--  · 전직하면 초보자 퀘스트(서버가 BeginnerStep·BeginnerProg 속성으로 알려 줌)
-- 단계가 바뀌면 화면 위 「새 목표」 알림을 띄운다.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Quests = require(ReplicatedStorage.Shared.Config.Quests)
local Jobs = require(ReplicatedStorage.Shared.Config.Jobs)
local UIKit = require(ReplicatedStorage.Shared.UIKit)
local Instructors = require(ReplicatedStorage.Shared.Config.Instructors)
local TownNpcs = require(ReplicatedStorage.Shared.Config.TownNpcs)
local QuestTracker = require(script.Parent.QuestTracker)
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
			if Guide.nearGuild() then -- 12-23 피드백 3차: 도착하면 할 일을 또렷하게 — 원하는 교관에게 말을 걸어 직업을 얻는다
				table.insert(list, { id = "toGuild", group = if again then "길드" else "첫 걸음", title = "원하는 교관에게 말 걸기", step = "직업 얻기" })
				key = "pickJob"
			else
				table.insert(list, {
					id = "toGuild", group = if again then "길드" else "첫 걸음", title = if again then "길드에서 새 직업 얻기" else "길드에서 직업 얻기",
					target = workspace:GetAttribute("GuildEntrance"), place = "길드",
				})
				key = if again then "relearn" else "toGuild"
			end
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
	elseif not key then
		lastKey = nil
	end
end

---------------------------------------------------------------- 직업 고르기(12-23 피드백 3차)
-- 종족 연출까지 끝나 안내를 시작해도 되나(TutorCoach 가 같이 씀)
function Guide.ready(): boolean
	return raceDone
end

-- 길드 앞 교관들 가까이인가
function Guide.nearGuild(): boolean
	local at = workspace:GetAttribute("GuildEntrance")
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	return at ~= nil and root ~= nil and (root.Position - at).Magnitude < 42
end

-- 직업이 없는 동안 교관 머리 위에 「전사 · 앞에서 버티고 벤다」
local function pitchPlates()
	local plates: { [Instance]: BillboardGui } = {}
	local wasNear = false
	while true do
		task.wait(0.4)
		local need = job() == "" and raceDone
		local near = need and Guide.nearGuild()
		if near ~= wasNear then
			wasNear = near
			refresh()
		end
		if near then
			local plaza = workspace:FindFirstChild("Plaza")
			local guild = plaza and plaza:FindFirstChild("Instructors", true)
			for _, rig in (guild and guild:GetChildren()) or {} do
				local id = string.match(rig.Name, "^Instructor_(.+)$")
				local head = rig:FindFirstChild("Head")
				local info, j = id and Instructors.list[id], id and Jobs.list[id]
				if info and j and head and not plates[rig] then
					local bb = Instance.new("BillboardGui")
					bb.Name = "Pitch"
					bb.Size = UDim2.fromOffset(214, 56)
					bb.StudsOffset = Vector3.new(0, 1.7, 0)
					bb.SizeOffset = Vector2.new(0, 1.02) -- 이름표(직함 · 이름) 바로 위에 붙는다(멀든 가깝든)
					bb.MaxDistance = 70
					bb.Adornee = head
					bb.Parent = head
					local f = UIKit.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(12, 11, 14), BackgroundTransparency = 0.2, BorderSizePixel = 0, Parent = bb })
					UIKit.new("Frame", { Size = UDim2.new(1, 0, 0, 2), BackgroundColor3 = j.color, BorderSizePixel = 0, Parent = f })
					UIKit.text({ Position = UDim2.fromOffset(0, 6), Size = UDim2.new(1, 0, 0, 26), Text = j.name, TextSize = 21, TextColor3 = j.color, Parent = f })
					UIKit.text({ Position = UDim2.fromOffset(0, 31), Size = UDim2.new(1, 0, 0, 20), Text = info.pitch, TextSize = 15, Parent = f })
					plates[rig] = bb
				end
			end
		elseif next(plates) then
			for rig, bb in plates do
				bb:Destroy()
				plates[rig] = nil
			end
		end
	end
end

-- 종족 연출이 끝난 뒤(또는 접속 직후 연출이 없을 때) HUD가 부른다
function Guide.afterRace()
	raceDone = true
	refresh()
end

function Guide.start()
	task.spawn(pitchPlates)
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
