-- 마을 건물 앞 NPC 말 걸기(12-04): 교관처럼 대화창 → 건물 기능 / 「여긴 뭐 하는 곳이지?」 / 다음에.
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local TownNpcs = require(ReplicatedStorage.Shared.Config.TownNpcs)
local Quests = require(ReplicatedStorage.Shared.Config.Quests)
local Equipment = require(ReplicatedStorage.Shared.Config.Equipment)
local Dialogue = require(script.Parent.Dialogue)
local ShopClient = require(script.Parent.ShopClient)
local SmithClient = require(script.Parent.SmithClient)
local EssenceClient = require(script.Parent.EssenceClient)
local CodexWindow = require(script.Parent.CodexWindow)
local BountyClient = require(script.Parent.BountyClient)
local MarketClient = require(script.Parent.MarketClient)
local RaceEnhWindow = require(script.Parent.RaceEnhWindow)
local MainQuestClient = require(script.Parent.MainQuestClient)
local RequestClient = require(script.Parent.RequestClient)
local RaceEnh = require(ReplicatedStorage.Shared.Config.RaceEnh)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local player = Players.LocalPlayer

-- 건물 기능 열기
-- 12-16 밤 사용자 「NPC 대화 선택지(강화하겠다/승계하겠다)로 그 창만」: 한 창에 칸이 여럿인 NPC 는 선택지를 나눠 그 칸만 연다
local MULTI = {
	Merchant = {
		{ "물건을 산다", function() ShopClient.open("buy") end },
		{ "물건을 판다", function() ShopClient.open("sell") end },
	},
	Smith = {
		{ "장비를 산다", function() SmithClient.open("buy") end },
		{ "장비를 만든다", function() SmithClient.open("craft") end },
		{ "장비를 강화한다", function() SmithClient.open("enhance") end },
		{ "장비를 승계한다", function() SmithClient.open("inherit") end },
		{ "진열대를 본다", function() SmithClient.open("show") end },
	},
	Priest = { -- 12-16: 정수 강화 · 지우기 · 저주 정화를 각각 그 창으로
		{ "정수를 강화한다", function() EssenceClient.openEnhance() end },
		{ "정수를 지운다", function() EssenceClient.openRemove() end },
		{ "저주를 정화한다", function() EssenceClient.openPurify() end },
	},
	Broker = {
		{ "물건을 산다", function() MarketClient.open("buy") end },
		{ "물건을 판다", function() MarketClient.open("sell") end },
		{ "보관함을 연다", function() MarketClient.open("box") end },
	},
}

local ACTIONS = {
	Merchant = function()
		ShopClient.open()
	end,
	Smith = function()
		SmithClient.open()
	end,
	Priest = function()
		EssenceClient.openTemple()
	end,
	Librarian = function() -- 12-05 도감: 도서관에서만 연다(원작: 대출 불가)
		CodexWindow.open()
	end,
	BountyClerk = function() -- 12-11 현상수배소: 수배지(악명 순위)·낙인 풀기
		BountyClient.open()
	end,
	Broker = function() -- 12-11 거래소: 사기 · 팔기 · 보관함(모든 서버)
		MarketClient.open()
	end,
	HallKeeper = function() -- 12-05 명예의 전당: 부문별 1등과 내 기록을 대화로
		local got
		local conn = Remotes.HallInfo.OnClientEvent:Connect(function(list)
			got = list
		end)
		Remotes.HallAction:FireServer("info")
		local t0 = os.clock()
		while not got and os.clock() - t0 < 5 do
			task.wait(0.05)
		end
		conn:Disconnect()
		local info = TownNpcs.byId.HallKeeper
		if not got then
			Dialogue.ask({
				name = info.name, title = info.title, color = TownNpcs.NAME_COLOR,
				text = "장부가 어디 갔더라… 조금 있다 다시 오게.",
				choices = { { text = "알겠다", primary = true } },
			})
			return
		end
		-- 대화 본문은 3줄까지라 두 부문씩 두 장으로
		for page = 1, 2 do
			local lines = {}
			for i = page * 2 - 1, page * 2 do
				local row = got[i]
				if row then
					table.insert(lines, string.format("%s — %s · 자네 기록 %s", row.label, row.top, row.mine))
				end
			end
			local pick = Dialogue.ask({
				name = info.name, title = info.title, color = TownNpcs.NAME_COLOR,
				text = table.concat(lines, "\n"),
				choices = { { text = if page == 1 then "다음" else "알겠다", primary = true } },
			})
			if not pick then
				return
			end
		end
	end,
}

local TownNpcClient = {}

-- 도감 보상(12-10): 다 채운 장의 보상은 사서 오르벨에게 직접 받는다
local CLAIM_TEXT = "정리본을 받는다"
local function claimCodex(who)
	local got
	local conn = Remotes.CodexSync.OnClientEvent:Connect(function(snap)
		if snap and snap.justClaimed then
			got = snap.justClaimed
		end
	end)
	Remotes.CodexAction:FireServer("claim")
	local t0 = os.clock()
	while not got and os.clock() - t0 < 5 do
		task.wait(0.05)
	end
	conn:Disconnect()
	if not got or #got == 0 then
		return
	end
	local lines = {}
	for i, r in got do
		if i > 2 then
			table.insert(lines, string.format("…그리고 %d권 더", #got - 2))
			break
		end
		table.insert(lines, string.format("「%s」 · 칭호 「%s」", r.book, r.title))
	end
	Dialogue.ask({
		name = who.name, title = who.title, color = who.color,
		text = "기록을 다 채우셨군요. 정리본을 드릴게요.\n" .. table.concat(lines, "\n"),
		choices = { { text = "고맙다", primary = true } },
	})
end

-- 초보자 퀘스트(12-10) ---------------------------------------------------------------
local function questStep()
	return Quests.beginner.steps[player:GetAttribute("BeginnerStep") or 0]
end

local function waitStepChange(from: number): boolean
	local t0 = os.clock()
	while (player:GetAttribute("BeginnerStep") or 0) == from and os.clock() - t0 < 4 do
		task.wait(0.05)
	end
	return (player:GetAttribute("BeginnerStep") or 0) ~= from
end

local WEAPON_ORDER = { "sword", "mace", "spear", "dagger", "bow", "staff" }

-- 대장간 볼그림: 첫 무기는 공짜(내 직업 무기 중 하나, 1단계)
local function firstWeapon(who, info)
	local fw = info.firstWeapon
	local job = player:GetAttribute("Job") or ""
	local usable = Equipment.JOB_WEAPONS[job] or {}
	local kinds = {}
	for _, k in WEAPON_ORDER do
		if usable[k] then
			table.insert(kinds, k)
		end
	end
	if #kinds == 0 then
		return
	end
	local function ask(text, choices)
		return Dialogue.ask({ name = who.name, title = who.title, color = who.color, text = text, choices = choices })
	end
	local pick: string? = nil
	if #kinds == 1 then
		if ask(fw.one, { { text = "받는다", primary = true }, { text = "나중에" } }) == 1 then
			pick = kinds[1]
		end
	else
		local text = fw.ask
		while not pick do
			local choices = {}
			for _, k in kinds do
				table.insert(choices, { text = Equipment.WEAPONS[k].name, primary = #choices == 0 })
			end
			table.insert(choices, { text = "나중에" })
			local i = ask(text, choices)
			if not i or i > #kinds then
				return
			end
			local w = Equipment.WEAPONS[kinds[i]]
			local ok = ask(string.format("%s — %s. 이걸로 할 거냐?", w.name, w.style or "무난하게 쓰기 좋다"), { { text = "이걸로 한다", primary = true }, { text = "다른 걸 본다" } })
			if ok == 1 then
				pick = kinds[i]
			elseif not ok then
				return
			end
			text = "그럼 어떤 걸로 해 줄까?"
		end
	end
	if not pick then
		return
	end
	local from = player:GetAttribute("BeginnerStep") or 0
	Remotes.QuestEvent:FireServer("firstWeapon", pick)
	if waitStepChange(from) then
		ask(fw.done, { { text = "고맙다", primary = true } })
	end
end

-- 그 단계 NPC 의 설명(여러 장) → 서버에 「이야기함」
local function tutorialTalk(who, info)
	local pages = info.tutorial
	local from = player:GetAttribute("BeginnerStep") or 0
	Remotes.QuestEvent:FireServer("talk", info.id)
	for i, text in pages do
		local last = i == #pages
		local pick = Dialogue.ask({
			name = who.name, title = who.title, color = who.color, text = text,
			choices = { { text = if last then "알겠다" else "다음", primary = true } },
		})
		if not pick then
			break
		end
	end
	waitStepChange(from)
end

-- 12-10 종족 강화 NPC: 내 종족이면 강화 창, 아니면 다른 종족 대사
local function raceTalk(info)
	local who = { name = info.name, title = info.title, color = TownNpcs.NAME_COLOR }
	if (player:GetAttribute("Race") or "") ~= info.race then
		Dialogue.ask({
			name = who.name, title = who.title, color = who.color, text = info.other,
			choices = { { text = "알겠다", primary = true } },
		})
		return
	end
	local maxed = (player:GetAttribute("RaceEnhStage") or 0) >= RaceEnh.MAX
	local function line(text, cs)
		return Dialogue.ask({ name = who.name, title = who.title, color = who.color, text = text, choices = cs })
	end
	-- 12-18 주기 의뢰: 받을 의뢰·보고할 의뢰가 있으면 맨 앞에(의뢰 시안 C)
	local reqs = RequestClient.choices("race")
	local choices = {}
	for _, r in reqs do
		table.insert(choices, { text = r.text, primary = r.primary })
	end
	local base = #choices
	table.insert(choices, { text = info.action, primary = #reqs == 0 })
	table.insert(choices, { text = "그게 뭐지?" })
	table.insert(choices, { text = "다음에" })
	local pick = Dialogue.ask({ name = who.name, title = who.title, color = who.color, text = if maxed then info.maxed else info.greet, choices = choices })
	if pick and pick <= base then
		reqs[pick].run(line)
		return
	end
	pick = if pick then pick - base else nil
	if pick == 1 then
		RaceEnhWindow.open()
	elseif pick == 2 then
		local again = Dialogue.ask({
			name = who.name, title = who.title, color = who.color, text = info.info,
			choices = { { text = info.action, primary = true }, { text = "알겠다" } },
		})
		if again == 1 then
			RaceEnhWindow.open()
		end
	end
end

local function talk(info)
	-- 12-23 메인 퀘스트 「만나기」: 서버에 들렀다고 알리고 한마디(종족 스승은 원래 인사 그대로)
	local visit = MainQuestClient.visiting(info.id)
	if visit then
		Remotes.QuestEvent:FireServer("talk", info.id)
		if visit.say then
			local act = ACTIONS[info.id]
			local pick = Dialogue.ask({
				name = info.name, title = info.title, color = TownNpcs.NAME_COLOR, text = visit.say,
				choices = { { text = info.action or "둘러본다", primary = true }, { text = "알겠다" } },
			})
			if pick ~= 1 then
				return
			elseif act then
				act()
				return
			end
		end
	end
	-- 12-23 메인 퀘스트 「부탁」: 여기가 어떤 곳인지 → 도와 달라는 말 → 받기 / 다 하고 오면 고맙다는 말과 선물
	local fav, kind = MainQuestClient.favorAt(info.id)
	if fav then
		local function say(text, choices)
			return Dialogue.ask({ name = info.name, title = info.title, color = TownNpcs.NAME_COLOR, text = text, choices = choices })
		end
		if kind == "back" then
			Remotes.QuestEvent:FireServer("favor", fav.id)
			say(fav.thanks, { { text = "별말씀을", primary = true } })
			return
		end
		if not say(fav.hello, { { text = "다음", primary = true } }) then
			return
		end
		local pick = say(fav.ask, { { text = "도와줄게", primary = true }, { text = "다른 볼일" }, { text = "나중에" } })
		if pick == 1 then
			Remotes.QuestEvent:FireServer("favor", fav.id)
			-- 이미 갖고 있거나 해 본 일이면 그 자리에서 바로 끝
			local t0 = os.clock()
			local again, now
			repeat
				task.wait(0.1)
				again, now = MainQuestClient.favorAt(info.id)
			until now == "back" or os.clock() - t0 > 1.2
			if again == fav and now == "back" then
				Remotes.QuestEvent:FireServer("favor", fav.id)
				say(fav.thanks, { { text = "별말씀을", primary = true } })
			end
			return
		elseif pick ~= 2 then
			return
		end
	end
	if info.race then
		raceTalk(info)
		return
	end
	local who = { name = info.name, title = info.title, color = TownNpcs.NAME_COLOR }
	local qs = questStep()
	if qs and info.id == "Smith" and qs.event == "firstWeapon" and info.firstWeapon then
		firstWeapon(who, info)
		return
	elseif qs and info.tutorial and qs.event == "talk_" .. info.id then
		tutorialTalk(who, info)
		return
	end
	local action = ACTIONS[info.id]
	local multi = MULTI[info.id]
	local choices = {}
	if info.id == "Librarian" and (player:GetAttribute("CodexReward") or 0) > 0 then
		table.insert(choices, { text = CLAIM_TEXT, primary = true })
	end
	if multi then
		for _, m in multi do
			table.insert(choices, { text = m[1], primary = true })
		end
	elseif action and info.action then
		table.insert(choices, { text = info.action, primary = true })
	end
	if info.guide and info.guideChoice then -- 12-10: 볼그림 「장비에 대해 묻는다」
		table.insert(choices, { text = info.guideChoice })
	end
	table.insert(choices, { text = "여긴 뭐 하는 곳이지?", primary = action == nil })
	table.insert(choices, { text = "다음에" })
	local pick = Dialogue.ask({ name = who.name, title = who.title, color = who.color, text = info.greet, choices = choices })
	if not pick then
		return
	end
	local chosen = choices[pick].text
	local function runMulti(text: string): boolean
		for _, m in multi or {} do
			if m[1] == text then
				m[2]()
				return true
			end
		end
		return false
	end
	if multi and runMulti(chosen) then
		return
	end
	if info.guide and chosen == info.guideChoice then
		for i, text in info.guide do
			if not Dialogue.ask({ name = who.name, title = who.title, color = who.color, text = text, choices = { { text = if i == #info.guide then "알겠다" else "다음", primary = true } } }) then
				break
			end
		end
	elseif chosen == CLAIM_TEXT then
		claimCodex(who)
	elseif action and chosen == info.action then
		action()
	elseif chosen == "여긴 뭐 하는 곳이지?" then
		if multi then
			local more = {}
			for _, m in multi do
				table.insert(more, { text = m[1], primary = true })
			end
			table.insert(more, { text = "알겠다" })
			local again = Dialogue.ask({ name = who.name, title = who.title, color = who.color, text = info.info, choices = more })
			if again and again <= #multi then
				multi[again][2]()
			end
			return
		end
		local again = Dialogue.ask({
			name = who.name, title = who.title, color = who.color, text = info.info,
			choices = if action and info.action then { { text = info.action, primary = true }, { text = "알겠다" } } else { { text = "알겠다", primary = true } },
		})
		if action and again == 1 then
			action()
		end
	end
end

-- 사서 머리 위 표시: 받을 도감 보상이 있을 때만
local function watchLibrarianMark()
	local mark: BillboardGui? = nil
	local function findLibrarian(): BasePart?
		for _, d in workspace:GetDescendants() do
			if d:IsA("ProximityPrompt") and d:GetAttribute("TownNpc") == "Librarian" then
				local p = d.Parent
				while p and not p:IsA("BasePart") do
					p = p.Parent
				end
				local model = p and p:FindFirstAncestorOfClass("Model")
				local head = model and model:FindFirstChild("Head")
				return (head and head:IsA("BasePart") and head) or p
			end
		end
		return nil
	end
	local function refresh()
		local n = player:GetAttribute("CodexReward") or 0
		if n > 0 then
			if not (mark and mark.Parent) then
				local part = findLibrarian()
				if not part then
					return
				end
				mark = RequestClient.mark(part, "ready") -- 12-23 노란 「!」 → 의뢰 표시와 같은 금빛 마름모
			end
		elseif mark then
			RequestClient.unmark(mark)
			mark = nil
		end
	end
	player:GetAttributeChangedSignal("CodexReward"):Connect(refresh)
	task.spawn(function()
		-- 스트리밍으로 사서가 늦게 들어오거나(던전에 있다가 돌아옴) 빠질 수 있어 받을 게 있는 동안 계속 본다
		while true do
			if mark and not (mark.Adornee and mark.Adornee:IsDescendantOf(workspace)) then
				mark:Destroy()
				mark = nil
			end
			if (player:GetAttribute("CodexReward") or 0) > 0 and not mark then
				refresh()
			end
			task.wait(3)
		end
	end)
end

function TownNpcClient.start()
	task.spawn(watchLibrarianMark)
	ProximityPromptService.PromptTriggered:Connect(function(prompt: ProximityPrompt, who: Player)
		local info = who == player and TownNpcs.byId[prompt:GetAttribute("TownNpc")]
		if not info or Dialogue.isOpen() then
			return
		end
		task.spawn(function()
			local ok, err = pcall(talk, info)
			if not ok then
				warn("[TownNpcClient] " .. tostring(err))
			end
		end)
	end)
end

return TownNpcClient
