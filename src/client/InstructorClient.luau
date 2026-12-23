-- 길드 교관과 대화: 교관의 「말 걸기」를 누르면 A4 대화창(Dialogue)으로 전직·직업 설명을 한다.
-- 전직 요청은 ChooseJob 리모트 → 서버 JobService가 검사(직업 없음·종족 있음)하고 처리한다.
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Jobs = require(ReplicatedStorage.Shared.Config.Jobs)
local Instructors = require(ReplicatedStorage.Shared.Config.Instructors)
local Quests = require(ReplicatedStorage.Shared.Config.Quests)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Dialogue = require(script.Parent.Dialogue)
local RequestClient = require(script.Parent.RequestClient)
local MainQuestClient = require(script.Parent.MainQuestClient)

local player = Players.LocalPlayer

local InstructorClient = {}

local busy = false

-- 받침에 따라 조사 고르기: 전사로/도적으로, 전사는/도적은
local function josa(word: string, withBatchim: string, without: string, rieulAsNone: boolean?)
	local last = 0
	for _, c in utf8.codes(word) do
		last = c
	end
	local jong = if last >= 0xAC00 and last <= 0xD7A3 then (last - 0xAC00) % 28 else 0
	if jong == 0 or (rieulAsNone and jong == 8) then
		return word .. without
	end
	return word .. withBatchim
end

-- 대화 중엔 교관들의 「말 걸기」 표시를 숨긴다(내 화면에서만)
local function setPrompts(on: boolean)
	for _, p in workspace:GetDescendants() do
		if p:IsA("ProximityPrompt") and p:GetAttribute("InstructorJob") then
			p.Enabled = on
		end
	end
end

local function talk(jobId: string)
	local info = Instructors.list[jobId]
	local job = Jobs.list[jobId]
	local who = { name = info.name, title = info.title, color = job.color }
	local function line(text, choices)
		return Dialogue.ask({ name = who.name, title = who.title, color = who.color, text = text, choices = choices })
	end

	-- 서버가 속성을 바꿔 줄 때까지 잠깐 기다림
	local function waitFor(check: () -> boolean): boolean
		local t0 = os.clock()
		while not check() and os.clock() - t0 < 3 do
			task.wait(0.1)
		end
		return check()
	end

	-- 직업 초기화(직업 초기화권 1장): 확인 → 서버 처리 → 결과
	local function resetJob()
		local tickets = player:GetAttribute("JobResetTickets") or 0
		if tickets < 1 then
			line(info.noTicket, { { text = "알겠습니다", primary = true } })
			return
		end
		if line(string.format(info.resetAsk, tickets), { { text = "초기화한다", primary = true }, { text = "그만둔다" } }) ~= 1 then
			return
		end
		Remotes.ResetJob:FireServer()
		if waitFor(function()
			return (player:GetAttribute("Job") or "") == ""
		end) then
			line(info.resetDone, { { text = "알겠습니다", primary = true } })
		else
			line(info.fail, { { text = "알겠습니다", primary = true } })
		end
	end

	-- 던전 설명(12-10): 여러 장을 차례로
	local function dungeonTalk()
		for i, text in info.dungeon or {} do
			local last = i == #info.dungeon
			if not line(text, { { text = if last then "알겠습니다" else "다음", primary = true } }) then
				return
			end
		end
	end
	local DUNGEON = { text = "던전에 대해 묻는다" }

	local myJob = player:GetAttribute("Job") or ""
	if myJob == jobId then
		if MainQuestClient.instructor(line, info) then -- 12-23 메인 퀘스트: 줄 일·보고할 일이 있으면 그것부터
			return
		end
		local steps = #Quests.beginner.steps
		local stepN = player:GetAttribute("BeginnerStep") or 0
		-- 12-18 주기 의뢰: 받을 의뢰·보고할 의뢰가 있으면 그것부터(의뢰 시안 C)
		local reqs = if stepN == steps then {} else RequestClient.choices("job") -- 12-23 초보자 보고가 남았으면 보고부터
		if #reqs > 0 then
			local cs = {}
			for _, r in reqs do
				table.insert(cs, { text = r.text, primary = r.primary })
			end
			table.insert(cs, { text = "다른 이야기" })
			table.insert(cs, { text = "나중에" })
			local pick = line(info.requestGreet or "왔군. 길드에 들어온 일이 있다.", cs)
			if not pick or pick > #reqs + 1 then
				return
			elseif pick <= #reqs then
				reqs[pick].run(line)
				return
			end
		end
		local RESET = { text = "직업을 바꾸고 싶다" }
		if stepN == steps then -- 마지막 단계: 교관에게 보고
			local pick = line(info.reportAsk, { { text = "보고한다", primary = true }, DUNGEON, RESET, { text = "나중에" } })
			if pick == 2 then
				dungeonTalk()
			elseif pick == 1 then
				Remotes.QuestReport:FireServer()
				if waitFor(function()
					return (player:GetAttribute("BeginnerStep") or 0) > steps
				end) then
					line(info.reportDone, { { text = "감사합니다", primary = true } })
					if MainQuestClient.waitOffer() then -- 12-23 바로 이어서 「사서가 고민이 있다던데 가 봐라」
						MainQuestClient.instructor(line, info)
					end
				else
					line(info.fail, { { text = "알겠습니다", primary = true } })
				end
			elseif pick == 3 then
				resetJob()
			end
		else
			local text = if stepN >= 1 and stepN < steps then info.waiting else info.same
			local pick = line(text, { { text = "알겠습니다", primary = true }, DUNGEON, RESET })
			if pick == 2 then
				dungeonTalk()
			elseif pick == 3 then
				resetJob()
			end
		end
		return
	elseif myJob ~= "" then
		line(string.format(info.other, Jobs.list[myJob].name), { { text = "알겠습니다", primary = true } })
		return
	end

	local text = info.greet
	while true do
		local pick = line(text, {
			{ text = josa(job.name, "으로", "로", true) .. " 전직한다", primary = true },
			{ text = job.name .. "에 대해 듣는다" },
			{ text = "다음에" },
		})
		if pick == 1 then
			local ok = line(
				string.format(info.confirm, josa(job.name, "으로", "로", true)),
				{ { text = "전직한다", primary = true }, { text = "조금 더 생각해 본다" } }
			)
			if ok == 1 then
				Remotes.ChooseJob:FireServer(jobId)
				if waitFor(function()
					return (player:GetAttribute("Job") or "") == jobId
				end) then
					line(info.done, { { text = "감사합니다", primary = true } })
					if (player:GetAttribute("BeginnerStep") or 0) == 1 then -- 처음 전직: 초보자 퀘스트 안내
						line(info.quest, { { text = "알겠습니다", primary = true } }) -- 12-23 던전 설명 일곱 장은 뺌(교관에게 물으면 들을 수 있음)
					end
				else
					line(info.fail, { { text = "알겠습니다", primary = true } })
				end
				return
			end
			text = info.later
		elseif pick == 2 then
			local actives, passives = 0, 0
			for _, s in job.skills do
				if s.kind == "passive" then
					passives += 1
				else
					actives += 1
				end
			end
			text = string.format(info.info, josa(job.name, "은", "는"), job.role, job.desc, table.concat(job.mainStats, "·"), actives, passives)
		else
			return
		end
	end
end

function InstructorClient.start()
	ProximityPromptService.PromptTriggered:Connect(function(prompt: ProximityPrompt, who: Player)
		local jobId = prompt:GetAttribute("InstructorJob")
		if who ~= player or not jobId or not Instructors.list[jobId] or busy or Dialogue.isOpen() then
			return
		end
		busy = true
		setPrompts(false)
		local ok, err = pcall(talk, jobId)
		if not ok then
			warn("[Instructor] " .. tostring(err))
			Dialogue.close()
		end
		setPrompts(true)
		busy = false
	end)
end

return InstructorClient
