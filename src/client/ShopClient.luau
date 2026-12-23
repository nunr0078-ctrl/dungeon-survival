-- 상점 입구(12-10): 하르만 대화 「물건을 사고판다」·상점 앞 「사고팔기」 → 상점 창(ShopWindow).
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")

local Dialogue = require(script.Parent.Dialogue)
local ShopWindow = require(script.Parent.ShopWindow)

local player = Players.LocalPlayer

local ShopClient = {}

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
