-- 영혼석 상점 결제(8단계, 12-11) — 개발자 상품(로벅스) · 게임패스 · 영혼석으로 사기
--   개발자 상품: 같은 결제(PurchaseId)는 한 번만 지급 → 저장에 성공해야 지급 완료로 알림(실패하면 로블록스가 다시 시도) + 영수증 기록
--   게임패스: 들어올 때·살 때 가졌는지 확인해 플레이어 속성 Pass_<키> = true (효과는 각 서비스가 이 속성을 봄)
--   영혼석으로 사기(SoulShopAction "buyStone", 키): 서버가 영혼석을 빼고 지급
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DataStoreService = game:GetService("DataStoreService")

local Shop = require(ReplicatedStorage.Shared.Config.Shop)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local PlayerData = require(script.Parent.PlayerData)
local Economy = require(ReplicatedStorage.Shared.Config.Economy)

local ProductService = {}

local receiptStore = nil -- 영수증 기록(데이터 저장소 Receipts_v1): 누가·무엇을·얼마에
pcall(function()
	receiptStore = DataStoreService:GetDataStore("Receipts_v1")
end)

local function notify(player: Player, text: string, kind: string?)
	Remotes.Notify:FireClient(player, text, kind)
end

local function comma(n: number): string
	local s = tostring(math.floor(n))
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (out:gsub("^,", ""))
end

-- 상품이 주는 것을 데이터에 넣는다(PlayerData.update 안에서)
local function applyGrant(d, item, n: number?)
	n = n or 1
	local g = item.grant or {}
	if g.stones then
		d.soulstone = (d.soulstone or 0) + g.stones * n
	end
	if g.gold then
		d.gold = (d.gold or 0) + g.gold * n
	end
	if g.goldHours then -- 12-17: 내 레벨에서 그만큼 사냥한 골드
		d.gold = (d.gold or 0) + Economy.goldPack(d.level or 1, g.goldHours, g.goldBonus) * n
	end
	if g.raceRerolls then
		d.raceRerolls = (d.raceRerolls or 0) + g.raceRerolls * n
	end
	if g.item then
		d.items = d.items or {}
		d.items[g.item[1]] = (d.items[g.item[1]] or 0) + g.item[2] * n
	end
end

local function grantText(item, n: number?, level: number?): string
	n = n or 1
	local g = item.grant or {}
	if g.goldHours then
		return "골드 +" .. comma(Economy.goldPack(level or 1, g.goldHours, g.goldBonus) * n)
	end
	if g.stones then
		return "영혼석 +" .. comma(g.stones * n)
	elseif g.gold then
		return "골드 +" .. comma(g.gold * n)
	end
	if g.item and (g.item[2] or 1) > 1 then -- 묶음(12-16): 이름에 개수가 들어 있음(「정수 강화 보호권 5장」)
		return item.name
	end
	return item.name .. " +" .. n
end

local function afterGrant(player: Player)
	local ok, EquipmentService = pcall(require, script.Parent.EquipmentService)
	if ok and EquipmentService.push then
		EquipmentService.push(player) -- 가방·대장간 창에 보이는 개수
	end
end

---------------------------------------------------------------- 개발자 상품(로벅스)
local function processReceipt(receipt)
	local player = Players:GetPlayerByUserId(receipt.PlayerId)
	local data = player and PlayerData.get(player)
	if not player or not data then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	if data.purchases[receipt.PurchaseId] then
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	local item = Shop.byId[receipt.ProductId]
	if not item then
		warn("[ProductService] 모르는 상품:", receipt.ProductId)
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	PlayerData.update(player, function(d)
		d.purchases[receipt.PurchaseId] = os.time()
		applyGrant(d, item)
		-- 명예의 전당 「로벅스 사용」(12-05): 실제로 낸 로벅스
		d.hof = d.hof or { clears = 0, robux = 0 }
		d.hof.robux = (d.hof.robux or 0) + (receipt.CurrencySpent or 0)
	end)
	if PlayerData.save(player) == false then
		-- 저장 실패: 지급한 것을 되돌리고 다음 시도에 다시(두 번 지급 막기)
		PlayerData.update(player, function(d)
			d.purchases[receipt.PurchaseId] = nil
			local g = item.grant or {}
			if g.stones then
				d.soulstone -= g.stones
			end
			if g.raceRerolls then
				d.raceRerolls -= g.raceRerolls
			end
			if g.item then
				d.items[g.item[1]] = math.max(0, (d.items[g.item[1]] or 0) - g.item[2])
			end
			d.hof.robux = math.max(0, (d.hof.robux or 0) - (receipt.CurrencySpent or 0))
		end)
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	afterGrant(player)
	notify(player, "구매 완료 · " .. grantText(item), "reward")
	if receiptStore then
		task.spawn(pcall, receiptStore.SetAsync, receiptStore, tostring(receipt.PurchaseId), {
			user = receipt.PlayerId, product = item.key, robux = receipt.CurrencySpent, t = os.time(),
		})
	end
	return Enum.ProductPurchaseDecision.PurchaseGranted
end

---------------------------------------------------------------- 게임패스
local function checkPasses(player: Player)
	for _, pass in Shop.passes do
		if pass.id ~= 0 then
			local ok, owns = pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, player.UserId, pass.id)
			if ok and owns then
				player:SetAttribute("Pass_" .. pass.key, true)
			end
		end
	end
end

function ProductService.hasPass(player: Player, key: string): boolean
	return player:GetAttribute("Pass_" .. key) == true
end

---------------------------------------------------------------- 영혼석으로 사기
local busy: { [Player]: boolean } = {}
-- 12-17 사용자 「강화권·보호권 하나씩 사는 게 너무 시간 아깝다」: 영혼석으로는 개수(count, 1~Shop.STONE_BUY_MAX)를 골라 한 번에
local function buyWithStones(player: Player, key: any, count: any)
	local item = type(key) == "string" and Shop.byKey[key]
	if not item or not item.stonePrice or busy[player] then
		return
	end
	local n = if type(count) == "number" and count == count then math.clamp(math.floor(count), 1, Shop.STONE_BUY_MAX) else 1
	if not Shop.multi(item) then
		n = 1
	end
	local d = PlayerData.get(player)
	if not d then
		return
	end
	local cost = item.stonePrice * n
	if (d.soulstone or 0) < cost then
		notify(player, string.format("영혼석이 모자라다 (%s/%s)", comma(d.soulstone or 0), comma(cost)), "warn")
		return
	end
	busy[player] = true
	PlayerData.update(player, function(data)
		data.soulstone -= cost
		applyGrant(data, item, n)
	end)
	afterGrant(player)
	notify(player, string.format("%s · 영혼석 −%s", grantText(item, n, d.level), comma(cost)), "reward")
	task.spawn(PlayerData.save, player)
	busy[player] = nil
end

function ProductService.start()
	MarketplaceService.ProcessReceipt = processReceipt
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player: Player, passId: number, bought: boolean)
		if not bought then
			return
		end
		for _, pass in Shop.passes do
			if pass.id == passId then
				player:SetAttribute("Pass_" .. pass.key, true)
				notify(player, "구매 완료 · " .. pass.name, "reward")
			end
		end
	end)
	PlayerData.onLoaded(function(player)
		task.spawn(checkPasses, player)
	end)
	Remotes.SoulShopAction.OnServerEvent:Connect(function(player: Player, action: any, key: any, count: any)
		if action == "buyStone" then
			buyWithStones(player, key, count)
		end
	end)
	Players.PlayerRemoving:Connect(function(p)
		busy[p] = nil
	end)
end

return ProductService
