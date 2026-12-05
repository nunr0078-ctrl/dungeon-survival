-- 개발자 상품 결제 처리: 같은 결제는 한 번만 지급하고, 저장에 실패하면 로블록스가 다시 시도하게 둔다.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Products = require(ReplicatedStorage.Shared.Config.Products)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local PlayerData = require(script.Parent.PlayerData)

local ProductService = {}

local function processReceipt(receipt)
	local player = Players:GetPlayerByUserId(receipt.PlayerId)
	local data = player and PlayerData.get(player)
	if not player or not data then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	if data.purchases[receipt.PurchaseId] then
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	local product = Products.byId[receipt.ProductId]
	if not product then
		warn("[ProductService] 모르는 상품:", receipt.ProductId)
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	PlayerData.update(player, function(d)
		d.purchases[receipt.PurchaseId] = os.time()
		d.raceRerolls += product.grant.raceRerolls or 0
		-- 명예의 전당 「로벅스 사용」(12-05): 실제로 낸 로벅스
		d.hof = d.hof or { clears = 0, robux = 0 }
		d.hof.robux = (d.hof.robux or 0) + (receipt.CurrencySpent or 0)
	end)
	if PlayerData.save(player) == false then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	Remotes.Notify:FireClient(player, product.name .. " +1", "reward")
	return Enum.ProductPurchaseDecision.PurchaseGranted
end

function ProductService.start()
	MarketplaceService.ProcessReceipt = processReceipt
end

return ProductService
