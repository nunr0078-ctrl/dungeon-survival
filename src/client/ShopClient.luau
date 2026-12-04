-- 상점 임시 화면: 「마석 팔기」·「희귀 보물 팔기」(12-04)를 확정된 A4 대화창으로. 상점 창(P)은 6단계에서 시안 컨펌 뒤 만든다.
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Monsters = require(ReplicatedStorage.Shared.Config.Monsters)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Dialogue = require(script.Parent.Dialogue)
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
		text = string.format("희귀 보물 %d개, 다 합쳐 %s G 쳐 주지. 대장간이 생기면 강화 재료로도 쓰이니 남겨 둘지 잘 생각해.", n, comma(value)),
		choices = { { text = string.format("전부 판다 (%s G)", comma(value)), primary = true }, { text = "그만둔다" } },
	})
	if pick == 1 then
		Remotes.SellTreasures:FireServer()
	end
end

local function sell()
	local stone = player:GetAttribute("Manastone") or 0
	local price = Monsters.MANASTONE_PRICE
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
			text = string.format("마석이 없군. 던전에서 몬스터를 잡으면 마석이 나온다. 가져오면 개당 %s G에 사 주지.", comma(price)),
			choices = { { text = "돌아간다", primary = true } },
		})
		return
	end
	local half = math.max(1, math.floor(stone / 2))
	local options = { stone }
	local choices = { { text = string.format("전부 판다 (%d개 · %s G)", stone, comma(stone * price)), primary = true } }
	if stone >= 2 then
		table.insert(options, half)
		table.insert(choices, { text = string.format("절반만 판다 (%d개 · %s G)", half, comma(half * price)) })
	end
	table.insert(choices, { text = "그만둔다" })
	local pick = Dialogue.ask({
		name = who.name, title = who.title, color = who.color,
		text = string.format("마석 %d개라. 개당 %s G 쳐 주지. 신전에서 정수를 지울 때도 마석이 드니 남겨 둘지 잘 생각해.", stone, comma(price)),
		choices = choices,
	})
	if pick and options[pick] then
		Remotes.SellManastone:FireServer(options[pick])
	end
end

-- 상인 대화창에서 「물건을 판다」를 고르면 부른다(TownNpcClient)
function ShopClient.open()
	local ok, err = pcall(sell)
	if not ok then
		warn("[ShopClient] " .. tostring(err))
	end
end

function ShopClient.start()
	ProximityPromptService.PromptTriggered:Connect(function(prompt: ProximityPrompt, who: Player)
		if who == player and prompt:GetAttribute("Shop") and not Dialogue.isOpen() then
			local ok, err = pcall(sell)
			if not ok then
				warn("[ShopClient] " .. tostring(err))
			end
		end
	end)
end

return ShopClient
