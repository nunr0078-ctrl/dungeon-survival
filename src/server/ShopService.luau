-- 상점(광장, 잡화상 하르만): 소모품 사기(12-10 상점 창) · 마석 팔기 · 희귀 보물 팔기(12-04).
-- 몬스터는 돈을 떨구지 않는다 — 던전에서 마석을 들고 나와 여기서 팔아 번다. 기본 장비는 팔지 않는다(12-10 사용자: 소모품만).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Manastones = require(ReplicatedStorage.Shared.Config.Manastones)
local Treasures = require(ReplicatedStorage.Shared.Config.Treasures)
local Materials = require(ReplicatedStorage.Shared.Config.Materials)
local Consumables = require(ReplicatedStorage.Shared.Config.Consumables)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local PlayerData = require(script.Parent.PlayerData)

local ShopService = {}

local RANGE = 24

local function shopPos(): Vector3?
	local plaza = Workspace:FindFirstChild("Plaza")
	local shop = plaza and plaza:FindFirstChild("상점")
	return shop and (shop :: Model):GetPivot().Position or nil
end

-- 상점 건물 가까이 또는 하르만 곁(하르만은 건물 앞 길가에 서 있어 건물 중심에서 27칸쯤 떨어져 있다)
local function nearShop(player: Player): boolean
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return false
	end
	local pos = shopPos()
	if pos and (root.Position - pos).Magnitude <= RANGE then
		return true
	end
	local npc = Workspace:GetAttribute("TownNpc_Merchant")
	return typeof(npc) == "Vector3" and (root.Position - npc).Magnitude <= 16
end

-- 가방이 바뀌었음을 알림(가방·상점 창이 다시 그림)
local function pushBag(player: Player)
	local ok, eq = pcall(require, script.Parent.EquipmentService)
	if ok and eq.push then
		eq.push(player)
	end
end

local function comma(n: number): string
	local s = tostring(math.floor(n))
	repeat
		local k
		s, k = s:gsub("^(-?%d+)(%d%d%d)", "%1,%2")
	until k == 0
	return s
end

-- VIP(12-11 8단계): 상점에 팔 때만 골드 +20%
local function vipGold(player: Player, gold: number): number
	if player:GetAttribute("Pass_VIP") then
		return math.floor(gold * 1.2)
	end
	return gold
end

-- 몇 개 팔지(12-16 밤 사용자 「숫자로」): 숫자가 아니거나 1보다 작으면 전부
local function want(n: any): number
	return if type(n) == "number" and n == n and n >= 1 then math.floor(n) else math.huge
end

-- 마석 팔기(12-05 등급별): grade = 등급(1~9) 그 등급(count 개, 없으면 전부), 0 = 모든 등급 전부
function ShopService.sellManastone(player: Player, grade: any, count: any)
	local d = PlayerData.get(player)
	if not d or type(grade) ~= "number" or grade ~= grade then
		return
	end
	grade = math.floor(grade)
	if grade < 0 or grade > 9 then
		return
	end
	if not nearShop(player) then
		return
	end
	local sell = {}
	for _, g in Manastones.GRADES do
		local c = Manastones.count(d, g)
		if c > 0 and (grade == 0 or grade == g) then
			sell[tostring(g)] = if grade == 0 then c else math.min(c, want(count))
		end
	end
	local count, gold = Manastones.sum(sell)
	if count <= 0 then
		return
	end
	gold = vipGold(player, gold)
	PlayerData.update(player, function(data)
		for k, c in sell do
			Manastones.add(data, tonumber(k) :: number, -c)
		end
		data.gold += gold
	end)
	Remotes.Notify:FireClient(player, string.format("마석 %d개를 팔았다 · +%s G", count, comma(gold)), "reward")
	pushBag(player)
	task.spawn(PlayerData.save, player)
	require(script.Parent.QuestService).progress(player, "sell") -- 12-16 튜토리얼: 하르만에게 팔기
end

-- 희귀 보물 팔기(기획서 본문 표의 상점 판매가). which = 보물 id 면 그것만 전부, 비우면 모든 보물 전부(12-10 상점 창).
-- 종족 강화 6단계 재료로 쓰는 보물도 있어서 하나씩 고를 수 있게 했다
function ShopService.sellTreasures(player: Player, which: any, count: any)
	local d = PlayerData.get(player)
	if not d or not nearShop(player) then
		return
	end
	local only = if type(which) == "string" and Treasures.list[which] then which else nil
	local sell = {}
	for id, c in d.items do
		if Treasures.list[id] and c > 0 and (only == nil or id == only) then
			sell[id] = if only then math.min(c, want(count)) else c
		end
	end
	local n, gold = Treasures.count(sell)
	if n <= 0 then
		return
	end
	gold = vipGold(player, gold)
	PlayerData.update(player, function(data)
		for id, n in sell do
			local left = (data.items[id] or 0) - n
			data.items[id] = if left > 0 then left else nil
		end
		data.gold += gold
	end)
	local left, value = Treasures.count(d.items)
	player:SetAttribute("TreasureCount", left)
	player:SetAttribute("TreasureValue", value)
	Remotes.Notify:FireClient(player, string.format("희귀 보물 %d개를 팔았다 · +%s G", n, comma(gold)), "reward")
	pushBag(player)
	task.spawn(PlayerData.save, player)
	require(script.Parent.QuestService).progress(player, "sell") -- 12-16 튜토리얼: 하르만에게 팔기
end

-- 장비 소재 팔기(12-16 밤 사용자 「소재는 상점에 팔 수 있게」): which = 소재 id 면 그것만 전부, 비우면 모든 소재 전부
function ShopService.sellMaterials(player: Player, which: any, count: any)
	local d = PlayerData.get(player)
	if not d or not nearShop(player) then
		return
	end
	local only = if type(which) == "string" and Materials.list[which] then which else nil
	local sell, n, gold = {}, 0, 0
	for itemId, c in d.items do
		local id = Materials.fromItemId(itemId)
		if id and c > 0 and (only == nil or id == only) then
			local k = if only then math.min(c, want(count)) else c
			sell[itemId] = k
			n += k
			gold += k * Materials.price(id)
		end
	end
	if n <= 0 then
		return
	end
	gold = vipGold(player, gold)
	PlayerData.update(player, function(data)
		for itemId, k in sell do
			local left = (data.items[itemId] or 0) - k
			data.items[itemId] = if left > 0 then left else nil
		end
		data.gold += gold
	end)
	Remotes.Notify:FireClient(player, string.format("소재 %d개를 팔았다 · +%s G", n, comma(gold)), "reward")
	pushBag(player)
	task.spawn(PlayerData.save, player)
	require(script.Parent.QuestService).progress(player, "sell") -- 12-16 튜토리얼: 하르만에게 팔기
end

-- 소모품 사기(12-10): 상점 근처에서 id 를 count 개(1~BUY_MAX)
function ShopService.buy(player: Player, id: any, count: any)
	local d = PlayerData.get(player)
	local c = type(id) == "string" and Consumables.get(id)
	if not d or not c or not c.price or type(count) ~= "number" or count ~= count then
		return
	end
	count = math.clamp(math.floor(count), 1, Consumables.BUY_MAX)
	if not nearShop(player) then
		Remotes.Notify:FireClient(player, "상점에서 너무 멀다", "warn")
		return
	end
	local cost = c.price * count
	if d.gold < cost then
		Remotes.Notify:FireClient(player, string.format("골드가 모자라다 (%s G 필요)", comma(cost)), "warn")
		return
	end
	PlayerData.update(player, function(data)
		data.gold -= cost
		data.items[id] = (data.items[id] or 0) + count
	end)
	Remotes.Notify:FireClient(player, string.format("%s ×%d · −%s G", c.name, count, comma(cost)), "reward")
	pushBag(player)
	task.spawn(PlayerData.save, player)
end

function ShopService.start()
	Remotes.SellManastone.OnServerEvent:Connect(ShopService.sellManastone)
	Remotes.SellTreasures.OnServerEvent:Connect(ShopService.sellTreasures)
	Remotes.SellMaterials.OnServerEvent:Connect(ShopService.sellMaterials)
	Remotes.ShopBuy.OnServerEvent:Connect(ShopService.buy)
	local plaza = Workspace:WaitForChild("Plaza", 10)
	local shop = plaza and plaza:FindFirstChild("상점")
	local body = shop and shop:FindFirstChild("Body")
	if body and not body:FindFirstChild("ShopPrompt") then
		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = "ShopPrompt"
		prompt.ActionText = "사고팔기"
		prompt.ObjectText = "상점"
		prompt.HoldDuration = 0
		prompt.MaxActivationDistance = 16
		prompt.RequiresLineOfSight = false
		prompt:SetAttribute("Shop", true)
		prompt.Parent = body
	end
end

return ShopService
