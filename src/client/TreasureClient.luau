-- 희귀 보물 표시(12-04): 가까이 가면(누구나 Treasures.SEE) 「✦ 희귀 보물」이 보이고, 감지하는 사람은 TreasureSense 거리 밖에서도.
-- 감지 거리는 서버가 플레이어 속성 TreasureSense 로 준다(감지 종족·「도굴꾼의 감」 80, 후각·육감 30 이상 50)
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Treasures = require(ReplicatedStorage.Shared.Config.Treasures)

local player = Players.LocalPlayer

local TreasureClient = {}

function TreasureClient.start()
	task.spawn(function()
		while true do
			task.wait(0.3)
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			local range = math.max(Treasures.SEE, player:GetAttribute("TreasureSense") or 0)
			for _, m in CollectionService:GetTagged("Treasure") do
				local main = (m :: Model).PrimaryPart
				local mark = main and main:FindFirstChild("Mark") :: BillboardGui?
				if mark then
					mark.Enabled = root ~= nil and (main.Position - root.Position).Magnitude <= range
				end
			end
		end
	end)
end

return TreasureClient
