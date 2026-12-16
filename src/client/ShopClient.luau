-- 상점 입구(12-10): 하르만 대화 「물건을 사고판다」·상점 앞 「사고팔기」 → 상점 창(ShopWindow). 예전 대화창 팔기(sell)는 남겨 둠(안 씀)
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Manastones = require(ReplicatedStorage.Shared.Config.Manastones)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Dialogue = require(script.Parent.Dialogue)
local ShopWindow = require(script.Parent.ShopWindow)
local TownNpcs = require(ReplicatedStorage.Shared.Config.TownNpcs)
local NPC = TownNpcs.byId.Merchant

local player = Players.LocalPlayer

local ShopClient = {}

local function comma(n: number): string
	local s = tostring(math.floor(n))
	repeat
		local k
		s, k = s:gsub("^(-?%d+)(%d%d%d)", "%1,%2")
	until k == 0
	return s
end

local function sellTreasures()
	local n = player:GetAttribute("TreasureCount") or 0
	local value = player:GetAttribute("TreasureValue") or 0
	local pick = Dialogue.ask({
		name = NPC.name, title = NPC.title, color = TownNpcs.NAME_COLOR,
		text = string.format("희귀 보물 %d개라. 다 합쳐 %s G 쳐 주지. 강화 재료로도 쓰이니 남겨 둘지 잘 생각해 보게.", n, comma(value)),
		choices = { { text = string.format("전부 판다 (%s G)", comma(value)), primary = true }, { text = "그만둔다" } },
	})
	if pick == 1 then
		Remotes.SellTreasures:FireServer()
	end
end

local function sell()
	local stone = player:GetAttribute("Manastone") or 0
	local who = { name = NPC.name, title = NPC.title, color = TownNpcs.NAME_COLOR }
	if (player:GetAttribute("TreasureCount") or 0) > 0 then -- 희귀 보물이 있으면 무엇을 팔지 먼저 묻는다
		local what = Dialogue.ask({
			name = who.name, title = "매입", color = who.color,
			text = "뭘 팔러 왔나?",
			choices = { { text = "마석", primary = true }, { text = "희귀 보물" }, { text = "그만둔다" } },
		})
		if what == 2 then
			sellTreasures()
			return
		elseif what ~= 1 then
			return
		end
	end
	if stone <= 0 then
		Dialogue.ask({
			name = who.name, title = who.title, color = who.color,
			text = string.format("마석이 없군. 던전에서 몬스터를 잡으면 그 몬스터 등급의 마석이 나오네. 등급이 높을수록 비싸게 사 주지. (9등급 %s G)", comma(Manastones.PRICE[9])),
			choices = { { text = "돌아간다", primary = true } },
		})
		return
	end
	-- 등급별(12-05): 전부 / 등급 하나씩
	local held = Manastones.held(player)
	local options, choices = { 0 }, {}
	local all, allGold = 0, 0
	for g, c in held do
		all += c
		allGold += c * Manastones.PRICE[g]
	end
	table.insert(choices, { text = string.format("전부 판다 (%d개 · %s G)", all, comma(allGold)), primary = true })
	for g = 1, 9 do
		local c = held[g]
		if c then
			table.insert(options, g)
			table.insert(choices, { text = string.format("%d등급 %d개 · %s G", g, c, comma(c * Manastones.PRICE[g])) })
		end
	end
	table.insert(choices, { text = "그만둔다" })
	local pick = Dialogue.ask({
		name = who.name, title = who.title, color = who.color,
		text = "마석이라. 등급이 높을수록 값을 더 쳐 주지. 대장간에서 강화나 제작을 할 때 장비 단계에 맞는 등급이 드니, 남겨 둘지 잘 생각해 보게.",
		choices = choices,
	})
	if pick and options[pick] then
		Remotes.SellManastone:FireServer(options[pick])
	end
end

-- 상인 대화창에서 「물건을 산다」·「물건을 판다」를 고르면 부른다(TownNpcClient). only = "buy"|"sell"
function ShopClient.open(only: string?)
	local ok, err = pcall(ShopWindow.open, nil, nil, only)
	if not ok then
		warn("[ShopClient] " .. tostring(err))
	end
end

function ShopClient.start()
	ProximityPromptService.PromptTriggered:Connect(function(prompt: ProximityPrompt, who: Player)
		if who == player and prompt:GetAttribute("Shop") and not Dialogue.isOpen() then
			local ok, err = pcall(ShopWindow.open)
			if not ok then
				warn("[ShopClient] " .. tostring(err))
			end
		end
	end)
end

return ShopClient
