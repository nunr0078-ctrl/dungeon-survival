-- 상점(광장): 지금은 「마석 팔기」·「희귀 보물 팔기」(12-04)만. 상점 창(P)·소모품·장비 사고팔기는 6단계.
-- 몬스터는 돈을 떨구지 않는다 — 던전에서 마석을 들고 나와 여기서 팔아 번다.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Manastones = require(ReplicatedStorage.Shared.Config.Manastones)
local Treasures = require(ReplicatedStorage.Shared.Config.Treasures)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local PlayerData = require(script.Parent.PlayerData)

local ShopService = {}

local RANGE = 24

local function shopPos(): Vector3?
	local plaza = Workspace:FindFirstChild("Plaza")
	local shop = plaza and plaza:FindFirstChild("상점")
	return shop and (shop :: Model):GetPivot().Position or nil
end

local function comma(n: number): string
	local s = tostring(math.floor(n))
	repeat
		local k
		s, k = s:gsub("^(-?%d+)(%d%d%d)", "%1,%2")
	until k == 0
	return s
end

-- 마석 팔기(12-05 등급별): grade = 등급(1~9) 그 등급 전부, 0 = 모든 등급 전부
function ShopService.sellManastone(player: Player, grade: any)
	local d = PlayerData.get(player)
	if not d or type(grade) ~= "number" or grade ~= grade then
		return
	end
	grade = math.floor(grade)
	if grade < 0 or grade > 9 then
		return
	end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local pos = shopPos()
	if not root or not pos or (root.Position - pos).Magnitude > RANGE then
		return
	end
	local sell = {}
	for _, g in Manastones.GRADES do
		local c = Manastones.count(d, g)
		if c > 0 and (grade == 0 or grade == g) then
			sell[tostring(g)] = c
		end
	end
	local count, gold = Manastones.sum(sell)
	if count <= 0 then
		return
	end
	PlayerData.update(player, function(data)
		for k, c in sell do
			Manastones.add(data, tonumber(k) :: number, -c)
		end
		data.gold += gold
	end)
	Remotes.Notify:FireClient(player, string.format("마석 %d개를 팔았다 · +%s G", count, comma(gold)), "reward")
	task.spawn(PlayerData.save, player)
end

-- 희귀 보물 전부 팔기(기획서 본문 표의 상점 판매가). 강화·종족 강화 재료로 쓰는 건 5·6단계
function ShopService.sellTreasures(player: Player)
	local d = PlayerData.get(player)
	if not d then
		return
	end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local pos = shopPos()
	if not root or not pos or (root.Position - pos).Magnitude > RANGE then
		return
	end
	local n, gold = Treasures.count(d.items)
	if n <= 0 then
		return
	end
	PlayerData.update(player, function(data)
		for id in Treasures.list do
			data.items[id] = nil
		end
		data.gold += gold
	end)
	player:SetAttribute("TreasureCount", 0)
	player:SetAttribute("TreasureValue", 0)
	Remotes.Notify:FireClient(player, string.format("희귀 보물 %d개를 팔았다 · +%s G", n, comma(gold)), "reward")
	task.spawn(PlayerData.save, player)
end

function ShopService.start()
	Remotes.SellManastone.OnServerEvent:Connect(ShopService.sellManastone)
	Remotes.SellTreasures.OnServerEvent:Connect(ShopService.sellTreasures)
	local plaza = Workspace:WaitForChild("Plaza", 10)
	local shop = plaza and plaza:FindFirstChild("상점")
	local body = shop and shop:FindFirstChild("Body")
	if body and not body:FindFirstChild("ShopPrompt") then
		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = "ShopPrompt"
		prompt.ActionText = "팔기"
		prompt.ObjectText = "상점"
		prompt.HoldDuration = 0
		prompt.MaxActivationDistance = 16
		prompt.RequiresLineOfSight = false
		prompt:SetAttribute("Shop", true)
		prompt.Parent = body
	end
end

return ShopService
