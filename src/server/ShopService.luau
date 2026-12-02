-- 상점(광장): 지금은 「마석 팔기」만. 상점 창(P)·소모품·장비 사고팔기는 6단계.
-- 몬스터는 돈을 떨구지 않는다 — 던전에서 마석을 들고 나와 여기서 팔아 번다.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Monsters = require(ReplicatedStorage.Shared.Config.Monsters)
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

function ShopService.sellManastone(player: Player, count: any)
	local d = PlayerData.get(player)
	if not d or type(count) ~= "number" or count ~= count then
		return
	end
	count = math.floor(count)
	if count < 1 or count > d.manastone then
		return
	end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local pos = shopPos()
	if not root or not pos or (root.Position - pos).Magnitude > RANGE then
		return
	end
	local gold = count * Monsters.MANASTONE_PRICE
	PlayerData.update(player, function(data)
		data.manastone -= count
		data.gold += gold
	end)
	Remotes.Notify:FireClient(player, string.format("마석 %d개를 팔았다 · +%s G", count, comma(gold)), "reward")
	task.spawn(PlayerData.save, player)
end

function ShopService.start()
	Remotes.SellManastone.OnServerEvent:Connect(ShopService.sellManastone)
	local plaza = Workspace:WaitForChild("Plaza", 10)
	local shop = plaza and plaza:FindFirstChild("상점")
	local body = shop and shop:FindFirstChild("Body")
	if body and not body:FindFirstChild("ShopPrompt") then
		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = "ShopPrompt"
		prompt.ActionText = "마석 팔기"
		prompt.ObjectText = "상점"
		prompt.HoldDuration = 0
		prompt.MaxActivationDistance = 16
		prompt.RequiresLineOfSight = false
		prompt:SetAttribute("Shop", true)
		prompt.Parent = body
	end
end

return ShopService
