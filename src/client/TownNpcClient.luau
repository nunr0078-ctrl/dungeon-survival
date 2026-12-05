-- 마을 건물 앞 NPC 말 걸기(12-04): 교관처럼 대화창 → 건물 기능 / 「여긴 뭐 하는 곳이지?」 / 다음에.
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local TownNpcs = require(ReplicatedStorage.Shared.Config.TownNpcs)
local Dialogue = require(script.Parent.Dialogue)
local ShopClient = require(script.Parent.ShopClient)
local SmithClient = require(script.Parent.SmithClient)
local EssenceClient = require(script.Parent.EssenceClient)
local CodexWindow = require(script.Parent.CodexWindow)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local player = Players.LocalPlayer

-- 건물 기능 열기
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
					table.insert(lines, string.format("%s — %s · 네 기록 %s", row.label, row.top, row.mine))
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

local function talk(info)
	local who = { name = info.name, title = info.title, color = TownNpcs.NAME_COLOR }
	local action = ACTIONS[info.id]
	local choices = {}
	if action and info.action then
		table.insert(choices, { text = info.action, primary = true })
	end
	table.insert(choices, { text = "여긴 뭐 하는 곳이지?", primary = action == nil })
	table.insert(choices, { text = "다음에" })
	local pick = Dialogue.ask({ name = who.name, title = who.title, color = who.color, text = info.greet, choices = choices })
	if not pick then
		return
	end
	local chosen = choices[pick].text
	if action and chosen == info.action then
		action()
	elseif chosen == "여긴 뭐 하는 곳이지?" then
		local again = Dialogue.ask({
			name = who.name, title = who.title, color = who.color, text = info.info,
			choices = if action and info.action then { { text = info.action, primary = true }, { text = "알겠다" } } else { { text = "알겠다", primary = true } },
		})
		if action and again == 1 then
			action()
		end
	end
end

function TownNpcClient.start()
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
