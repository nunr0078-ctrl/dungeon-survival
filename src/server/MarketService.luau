-- 거래소(페릭스 로웰) (7단계, 12-11 사용자 확정: 시안 A · 값 정해 올리기 · 수수료 7% · 모든 서버 통합)
--   장부(원본): 데이터 저장소 Market_v1 [매물 id] = { id, seller, sellerName, line, price, t, exp, status, cat, name, buyer… }
--     status: active(판매 중) → sold(팔림, 판 사람이 아직 돈 안 찾음) → paid / cancelled(내림) / returned(기간 끝나 돌려받음)
--   목록(찾기용): 메모리 저장소 정렬 맵 Market_<분류>_v1 (값 = 매물 요약, 정렬 = 값 · 48시간 뒤 저절로 사라짐)
--   사기: 산 사람 골드를 먼저 잡아 두고 → 장부를 UpdateAsync 로 「판매 중이면 팔림」 한 번에 바꿈(여러 서버에서 동시에 사도 한 사람만) → 실패면 골드 돌려줌
--   판 사람: 팔린 돈(수수료 뺀 값)·기간 끝난 물건은 「보관함」에서 찾음. 팔리면 접속 중인 서버로 알림(메시지)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local DataStoreService = game:GetService("DataStoreService")
local MemoryStoreService = game:GetService("MemoryStoreService")
local MessagingService = game:GetService("MessagingService")
local Workspace = game:GetService("Workspace")

local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Market = require(ReplicatedStorage.Shared.Config.Market)
local Trade = require(ReplicatedStorage.Shared.Config.Trade)
local Manastones = require(ReplicatedStorage.Shared.Config.Manastones)
local StoreName = require(script.Parent.StoreName) -- 스튜디오는 저장소를 따로
local PlayerData = require(script.Parent.PlayerData)
local EquipmentService = require(script.Parent.EquipmentService)
local ServerService = require(script.Parent.ServerService)
local CodexService = require(script.Parent.CodexService)
local AchievementService = require(script.Parent.AchievementService)

local MarketService = {}

local ESS_MAX = 20 -- 흡수 전 정수 가방 최대(EssenceService 와 같게)
local CACHE_TIME = 10
local SOLD_TOPIC = "MarketSold_v1"

local store = nil
pcall(function()
	store = DataStoreService:GetDataStore(StoreName("Market_v1"))
end)
local maps: { [string]: any } = {}
local cache: { [string]: { at: number, list: { any } } } = {}
local busy: { [Player]: boolean } = {}

local function notify(player: Player, text: string, kind: string?)
	Remotes.Notify:FireClient(player, text, kind)
end

local function comma(n: number): string
	local s = tostring(math.floor(n))
	local k
	repeat
		s, k = s:gsub("^(-?%d+)(%d%d%d)", "%1,%2")
	until k == 0
	return s
end

local function newId(): string
	return string.gsub(HttpService:GenerateGUID(false), "-", "")
end

local function mapOf(cat: string)
	if maps[cat] == nil then
		local ok, m = pcall(MemoryStoreService.GetSortedMap, MemoryStoreService, "Market_" .. cat .. "_v1")
		maps[cat] = if ok then m else false
	end
	return maps[cat] or nil
end

---------------------------------------------------------------- 조건 · 가진 것
local function canUse(p: Player): (boolean, string?)
	local d = PlayerData.get(p)
	if not d then
		return false, "불러오는 중"
	end
	if (d.level or 1) < Market.MIN_LEVEL then
		return false, string.format("거래소는 Lv %d부터", Market.MIN_LEVEL)
	end
	if ServerService.role() == "dungeon" or p:GetAttribute("RunFloor") then
		return false, "거래소는 마을에서만"
	end
	if not store then
		return false, "거래소 장부를 열 수 없다"
	end
	return true
end

local function isEquipped(d, uid: string): boolean
	for _, u in d.equipped or {} do
		if u == uid then
			return true
		end
	end
	return false
end

local function findGear(d, uid: any)
	for i, it in d.equipment or {} do
		if it.uid == uid then
			return it, i
		end
	end
	return nil
end

local function findEss(d, uid: any)
	for i, e in d.essenceInv or {} do
		if e.uid == uid then
			return e, i
		end
	end
	return nil
end

-- 가방에서 꺼내 매물 줄로(실패면 nil, 이유). PlayerData.update 안에서 부른다
local function takeLine(d, arg)
	if type(arg) ~= "table" then
		return nil
	end
	if arg.k == "gear" then
		local it, i = findGear(d, arg.uid)
		if not it then
			return nil, "장비가 없다"
		end
		if isEquipped(d, it.uid) then
			return nil, "착용 중인 장비는 벗고 올려야 한다"
		end
		table.remove(d.equipment, i)
		if d.raceEnh and d.raceEnh.runes then
			d.raceEnh.runes[it.uid] = nil -- 드워프 룬은 새긴 사람 것
		end
		return { k = "gear", it = it }
	elseif arg.k == "ess" then
		local e, i = findEss(d, arg.uid)
		if not e then
			return nil, "정수가 없다"
		end
		table.remove(d.essenceInv, i)
		return { k = "ess", ess = e }
	elseif arg.k == "item" then
		local id, n = arg.id, math.floor(tonumber(arg.n) or 0)
		if type(id) ~= "string" or not Trade.itemTradable(id) then
			return nil, "거래소에 올릴 수 없는 물건이다"
		end
		d.items = d.items or {}
		if n <= 0 or (d.items[id] or 0) < n then
			return nil, "개수가 모자라다"
		end
		d.items[id] -= n
		if d.items[id] <= 0 then
			d.items[id] = nil
		end
		return { k = "item", id = id, n = n }
	elseif arg.k == "stone" then
		local g, n = math.floor(tonumber(arg.g) or 0), math.floor(tonumber(arg.n) or 0)
		if not table.find(Manastones.GRADES, g) then
			return nil
		end
		d.manastones = d.manastones or {}
		local key = tostring(g)
		if n <= 0 or (d.manastones[key] or 0) < n then
			return nil, "개수가 모자라다"
		end
		d.manastones[key] -= n
		if d.manastones[key] <= 0 then
			d.manastones[key] = nil
		end
		return { k = "stone", g = g, n = n }
	end
	return nil
end

-- 매물 줄을 가방에 넣음
local function putLine(d, line)
	if line.k == "gear" then
		d.equipment = d.equipment or {}
		if findGear(d, line.it.uid) then
			line.it.uid = string.sub(HttpService:GenerateGUID(false), 1, 13)
		end
		table.insert(d.equipment, line.it)
	elseif line.k == "ess" then
		d.essenceInv = d.essenceInv or {}
		table.insert(d.essenceInv, line.ess)
	elseif line.k == "item" then
		d.items = d.items or {}
		d.items[line.id] = (d.items[line.id] or 0) + line.n
	elseif line.k == "stone" then
		d.manastones = d.manastones or {}
		local key = tostring(line.g)
		d.manastones[key] = (d.manastones[key] or 0) + line.n
	end
end

local function mine(d): { string }
	d.market = d.market or { mine = {} }
	d.market.mine = d.market.mine or {}
	return d.market.mine
end

---------------------------------------------------------------- 목록(메모리 저장소)
local function summary(l)
	return { id = l.id, seller = l.seller, sellerName = l.sellerName, line = l.line, price = l.price, t = l.t, exp = l.exp, name = l.name, cat = l.cat }
end

local function invalidate(cat: string?)
	if cat then
		cache[cat] = nil
	end
	cache.all = nil
end

local function indexAdd(l)
	local m = mapOf(l.cat)
	if m then
		pcall(m.SetAsync, m, l.id, summary(l), math.max(60, l.exp - os.time()), l.price)
	end
	invalidate(l.cat)
end

local function indexRemove(cat: string, id: string)
	local m = mapOf(cat)
	if m then
		pcall(m.RemoveAsync, m, id)
	end
	invalidate(cat)
end

local function fetch(cat: string): { any }
	local c = cache[cat]
	if c and os.clock() - c.at < CACHE_TIME then
		return c.list
	end
	local list = {}
	local now = os.time()
	if cat == "all" then
		-- 분류 8개를 한꺼번에(하나씩 읽으면 몇 초 걸림)
		local parts, left = {}, 0
		for _, cdef in Market.CATEGORIES do
			if cdef.id ~= "all" then
				left += 1
				task.spawn(function()
					parts[cdef.id] = fetch(cdef.id)
					left -= 1
				end)
			end
		end
		local t0 = os.clock()
		while left > 0 and os.clock() - t0 < 8 do
			task.wait()
		end
		for _, part in parts do
			for _, s in part do
				table.insert(list, s)
			end
		end
		table.sort(list, function(a, b)
			return a.price < b.price
		end)
	else
		local m = mapOf(cat)
		if m then
			local ok, items = pcall(m.GetRangeAsync, m, Enum.SortDirection.Ascending, 200)
			if ok and items then
				for _, e in items do
					local s = e.value
					if type(s) == "table" and (s.exp or 0) > now then
						table.insert(list, s)
					end
				end
			end
		end
	end
	cache[cat] = { at = os.clock(), list = list }
	return list
end

local function findCached(id: string)
	for _, c in cache do
		for _, s in c.list do
			if s.id == id then
				return s
			end
		end
	end
	return nil
end

---------------------------------------------------------------- 내 매물(판매 중 · 보관함)
local function mineView(p: Player)
	local d = PlayerData.get(p)
	if not d or not store then
		return
	end
	local list, claim = {}, 0
	local now = os.time()
	for _, id in table.clone(mine(d)) do
		local ok, l = pcall(store.GetAsync, store, id)
		if ok and type(l) == "table" then
			local st = l.status
			if st == "active" and (l.exp or 0) <= now then
				st = "expired"
			end
			if st == "sold" or st == "expired" then
				claim += 1
			end
			if st == "sold" then
				AchievementService.unlock(p, "firstSale") -- 업적 3차 추가(12-11): 처음 팔린 걸 알게 될 때
			end
			if st == "active" or st == "sold" or st == "expired" then
				table.insert(list, { id = l.id, line = l.line, name = l.name, price = l.price, exp = l.exp, status = st, buyerName = l.buyerName, pay = Market.payout(l.price, l.fee) })
			end
		end
	end
	local ess = {}
	for _, e in d.essenceInv or {} do
		table.insert(ess, { uid = e.uid, id = e.id, color = e.color })
	end
	p:SetAttribute("MarketClaim", if claim > 0 then claim else nil)
	if p.Parent then
		Remotes.MarketSync:FireClient(p, { mine = { list = list, ess = ess, claim = claim, count = #mine(d) } })
	end
end

---------------------------------------------------------------- 올리기 · 사기 · 내리기 · 찾기
local function list(p: Player, arg: any)
	if busy[p] or type(arg) ~= "table" then
		return
	end
	local ok, why = canUse(p)
	if not ok then
		notify(p, why or "지금은 쓸 수 없다", "warn")
		return
	end
	local price = math.floor(tonumber(arg.price) or 0)
	if price < Market.MIN_PRICE or price > Market.MAX_PRICE then
		notify(p, string.format("값은 %s G 이상", comma(Market.MIN_PRICE)), "warn")
		return
	end
	local d = PlayerData.get(p)
	if #mine(d) >= Market.MAX_LISTINGS then
		notify(p, string.format("한 번에 %d개까지 올릴 수 있다 · 보관함을 비워라", Market.MAX_LISTINGS), "warn")
		return
	end
	local line, err = nil, nil
	PlayerData.update(p, function(data)
		line, err = takeLine(data, arg)
	end)
	if not line then
		notify(p, err or "올릴 수 없다", "warn")
		return
	end
	busy[p] = true
	local now = os.time()
	local l = {
		id = newId(), seller = p.UserId, sellerName = p.DisplayName, line = line, price = price,
		t = now, exp = now + Market.DURATION, status = "active", cat = Market.category(line), name = Market.name(line),
		fee = if p:GetAttribute("Pass_VIP") then Market.VIP_FEE else nil, -- VIP 는 올릴 때 수수료 3%로 적어 둠(12-11)
	}
	local saved = pcall(store.SetAsync, store, l.id, l)
	if not saved then
		PlayerData.update(p, function(data)
			putLine(data, line)
		end)
		EquipmentService.push(p)
		busy[p] = nil
		notify(p, "거래소 장부에 못 적었다 · 잠시 뒤 다시", "warn")
		return
	end
	PlayerData.update(p, function(data)
		table.insert(mine(data), l.id)
	end)
	indexAdd(l)
	EquipmentService.push(p)
	task.spawn(PlayerData.save, p)
	busy[p] = nil
	require(script.Parent.MainQuestService).event(p, "market") -- 12-23 메인 퀘스트
	notify(p, string.format("거래소에 올렸다 · %s · %s G", l.name, comma(price)), "reward")
	mineView(p)
end

local function buy(p: Player, id: any, price: any)
	if busy[p] or type(id) ~= "string" then
		return
	end
	local ok, why = canUse(p)
	if not ok then
		notify(p, why or "지금은 쓸 수 없다", "warn")
		return
	end
	price = math.floor(tonumber(price) or 0)
	local d = PlayerData.get(p)
	if (d.gold or 0) < price then
		notify(p, "골드가 모자라다", "warn")
		return
	end
	local known = findCached(id)
	if known and known.seller == p.UserId then
		notify(p, "내가 올린 물건이다", "warn")
		return
	end
	if known and known.line and known.line.k == "ess" and #(d.essenceInv or {}) >= ESS_MAX then
		notify(p, "정수 가방이 가득 찼다", "warn")
		return
	end
	busy[p] = true
	PlayerData.update(p, function(data)
		data.gold -= price -- 먼저 잡아 둠(실패하면 돌려줌)
	end)
	local token = HttpService:GenerateGUID(false)
	local okU, res = pcall(store.UpdateAsync, store, id, function(old)
		if type(old) ~= "table" or old.status ~= "active" or old.price ~= price or old.seller == p.UserId or (old.exp or 0) <= os.time() then
			return nil
		end
		old.status = "sold"
		old.buyer = p.UserId
		old.buyerName = p.DisplayName
		old.soldAt = os.time()
		old.token = token
		return old
	end)
	if not (okU and type(res) == "table" and res.token == token) then
		PlayerData.update(p, function(data)
			data.gold += price
		end)
		busy[p] = nil
		invalidate(known and known.cat)
		notify(p, "이미 팔렸거나 내려간 물건이다", "warn")
		Remotes.MarketSync:FireClient(p, { refresh = true })
		return
	end
	PlayerData.update(p, function(data)
		putLine(data, res.line)
	end)
	indexRemove(res.cat, id)
	EquipmentService.push(p)
	if res.line.k == "ess" then
		CodexService.essenceSeen(p, res.line.ess.id)
	end
	task.spawn(PlayerData.save, p)
	busy[p] = nil
	notify(p, string.format("샀다 · %s · −%s G", res.name, comma(price)), "reward")
	Remotes.MarketSync:FireClient(p, { refresh = true })
	task.spawn(function()
		pcall(MessagingService.PublishAsync, MessagingService, SOLD_TOPIC, { seller = res.seller, name = res.name, pay = Market.payout(price, res.fee) })
	end)
end

local function cancel(p: Player, id: any)
	if busy[p] or type(id) ~= "string" then
		return
	end
	local d = PlayerData.get(p)
	if not d or not table.find(mine(d), id) then
		return
	end
	busy[p] = true
	local token = HttpService:GenerateGUID(false)
	local okU, res = pcall(store.UpdateAsync, store, id, function(old)
		if type(old) ~= "table" or old.status ~= "active" or old.seller ~= p.UserId then
			return nil
		end
		old.status = "cancelled"
		old.token = token
		return old
	end)
	if okU and type(res) == "table" and res.token == token then
		PlayerData.update(p, function(data)
			putLine(data, res.line)
			local m = mine(data)
			local i = table.find(m, id)
			if i then
				table.remove(m, i)
			end
		end)
		indexRemove(res.cat, id)
		EquipmentService.push(p)
		task.spawn(PlayerData.save, p)
		notify(p, "내렸다 · " .. res.name .. "을(를) 가방에 돌려받았다")
	else
		notify(p, "이미 팔렸다 · 보관함에서 돈을 찾는다", "warn")
	end
	busy[p] = nil
	mineView(p)
end

-- 보관함: 팔린 돈 · 기간 끝난 물건 모두 찾기
local function claim(p: Player)
	if busy[p] then
		return
	end
	local d = PlayerData.get(p)
	if not d or not store then
		return
	end
	busy[p] = true
	local gold, back, drop = 0, {}, {}
	local now = os.time()
	for _, id in table.clone(mine(d)) do
		local ok, l = pcall(store.GetAsync, store, id)
		if ok and type(l) ~= "table" then
			table.insert(drop, id) -- 장부에 없음
		elseif ok then
			local token = HttpService:GenerateGUID(false)
			if l.status == "sold" then
				local okU, res = pcall(store.UpdateAsync, store, id, function(old)
					if type(old) ~= "table" or old.status ~= "sold" or old.seller ~= p.UserId then
						return nil
					end
					old.status = "paid"
					old.token = token
					return old
				end)
				if okU and type(res) == "table" and res.token == token then
					gold += Market.payout(res.price, res.fee)
					table.insert(drop, id)
					AchievementService.unlock(p, "firstSale")
				end
			elseif l.status == "active" and (l.exp or 0) <= now then
				local okU, res = pcall(store.UpdateAsync, store, id, function(old)
					if type(old) ~= "table" or old.status ~= "active" or old.seller ~= p.UserId or (old.exp or 0) > os.time() then
						return nil
					end
					old.status = "returned"
					old.token = token
					return old
				end)
				if okU and type(res) == "table" and res.token == token then
					table.insert(back, res.line)
					table.insert(drop, id)
					indexRemove(res.cat, id)
				end
			elseif l.status ~= "active" then
				table.insert(drop, id) -- paid · cancelled · returned 는 목록에서만 뺌
			end
		end
	end
	if gold > 0 or #back > 0 or #drop > 0 then
		PlayerData.update(p, function(data)
			data.gold = (data.gold or 0) + gold
			for _, line in back do
				putLine(data, line)
			end
			local m = mine(data)
			for _, id in drop do
				local i = table.find(m, id)
				if i then
					table.remove(m, i)
				end
			end
		end)
		EquipmentService.push(p)
		task.spawn(PlayerData.save, p)
	end
	busy[p] = nil
	if gold > 0 or #back > 0 then
		local parts = {}
		if gold > 0 then
			table.insert(parts, comma(gold) .. " G")
		end
		if #back > 0 then
			table.insert(parts, "물건 " .. #back .. "개")
		end
		notify(p, "보관함에서 찾았다 · " .. table.concat(parts, " · "), "reward")
	else
		notify(p, "찾을 것이 없다")
	end
	mineView(p)
end

local function browse(p: Player, arg: any)
	if type(arg) ~= "table" then
		return
	end
	local cat = arg.cat
	local valid = false
	for _, c in Market.CATEGORIES do
		if c.id == cat then
			valid = true
		end
	end
	if not valid then
		cat = "all"
	end
	local q = if type(arg.q) == "string" then string.lower(string.sub(arg.q, 1, 30)) else ""
	local src = fetch(cat)
	local out = {}
	for _, s in src do
		if q == "" or string.find(string.lower(s.name or ""), q, 1, true) then
			table.insert(out, s)
		end
	end
	if arg.sort == "new" then
		table.sort(out, function(a, b)
			return (a.t or 0) > (b.t or 0)
		end)
	end
	while #out > Market.PAGE do
		table.remove(out)
	end
	Remotes.MarketSync:FireClient(p, { browse = { cat = cat, sort = arg.sort, q = arg.q, list = out } })
end

---------------------------------------------------------------- 개발용(스튜디오): 시험 상인 매물
function MarketService.devListings(player: Player)
	if not game:GetService("RunService"):IsStudio() or not store then
		return
	end
	local Equipment = require(ReplicatedStorage.Shared.Config.Equipment)
	local rng = Random.new()
	local now = os.time()
	local lines = {}
	local gear = Equipment.roll(rng, "weapon", 2, nil, nil)
	gear.uid = string.sub(HttpService:GenerateGUID(false), 1, 13)
	gear.level = 7
	table.insert(lines, { { k = "gear", it = gear }, 850000 })
	table.insert(lines, { { k = "ess", ess = { uid = HttpService:GenerateGUID(false), id = "Ghoul", color = 1 } }, 120000 })
	table.insert(lines, { { k = "stone", g = 7, n = 40 }, 90000 })
	for _, pair in lines do
		local l = {
			id = newId(), seller = 0, sellerName = "시험 상인", line = pair[1], price = pair[2],
			t = now, exp = now + Market.DURATION, status = "active", cat = Market.category(pair[1]), name = Market.name(pair[1]),
		}
		if pcall(store.SetAsync, store, l.id, l) then
			indexAdd(l)
		end
	end
	notify(player, "시험 매물 3개를 올렸다")
end

---------------------------------------------------------------- 시작
function MarketService.start()
	Remotes.MarketAction.OnServerEvent:Connect(function(p: Player, action: any, a: any, b: any)
		if action == "browse" then
			browse(p, a)
		elseif action == "mine" then
			mineView(p)
		elseif action == "list" then
			list(p, a)
		elseif action == "buy" then
			buy(p, a, b)
		elseif action == "cancel" then
			cancel(p, a)
		elseif action == "claim" then
			claim(p)
		end
	end)
	Players.PlayerRemoving:Connect(function(p)
		busy[p] = nil
	end)
	-- 접속하면 보관함에 찾을 게 있는지 알려 줌
	PlayerData.onLoaded(function(p)
		task.delay(6, function()
			if p.Parent then
				mineView(p)
				if (p:GetAttribute("MarketClaim") or 0) > 0 then
					notify(p, "거래소 보관함에 찾을 것이 있다")
				end
			end
		end)
	end)
	-- 다른 서버에서 내 물건이 팔리면 알림
	task.spawn(function()
		pcall(MessagingService.SubscribeAsync, MessagingService, SOLD_TOPIC, function(msg)
			local data = msg and msg.Data
			if type(data) ~= "table" then
				return
			end
			local p = Players:GetPlayerByUserId(data.seller or 0)
			if p then
				notify(p, string.format("거래소 · %s 팔림 · 보관함에서 %s G", tostring(data.name), comma(data.pay or 0)), "reward")
				p:SetAttribute("MarketClaim", (p:GetAttribute("MarketClaim") or 0) + 1)
				AchievementService.unlock(p, "firstSale")
			end
		end)
	end)
	-- 거래소 건물 앞 「거래소」 E
	task.spawn(function()
		local plaza = Workspace:WaitForChild("Plaza", 30)
		local bld = plaza and plaza:FindFirstChild("거래소")
		if not bld or Workspace.Terrain:FindFirstChild("MarketPromptAnchor") then
			return
		end
		-- 건물이 큰 메시 한 덩어리라 가운데에 달면 땅에서 닿지 않음 → 입구에 선 페릭스 앞(길 쪽으로 5칸), 땅 높이
		local center = if bld:IsA("Model") then bld:GetBoundingBox().Position else bld.Position
		local npc = bld:WaitForChild("Npc_Broker", 15)
		local np = if npc and npc:IsA("Model") then npc:GetPivot().Position else center + Vector3.new(26, -19, 0)
		local dir = Vector3.new(np.X - center.X, 0, np.Z - center.Z)
		dir = if dir.Magnitude > 0.1 then dir.Unit else Vector3.new(1, 0, 0)
		local anchor = Instance.new("Attachment")
		anchor.Name = "MarketPromptAnchor"
		anchor.WorldPosition = np + dir * 5
		anchor.Parent = Workspace.Terrain
		local part = anchor
		do
			local prompt = Instance.new("ProximityPrompt")
			prompt.Name = "MarketPrompt"
			prompt.ActionText = "사고팔기"
			prompt.ObjectText = "거래소"
			prompt.KeyboardKeyCode = Enum.KeyCode.F -- 페릭스 대화(E)와 겹치지 않게(포탈 「하드 입장」과 같은 방식)
			prompt.GamepadKeyCode = Enum.KeyCode.ButtonY
			prompt.HoldDuration = 0
			prompt.MaxActivationDistance = 16
			prompt.RequiresLineOfSight = false
			prompt:SetAttribute("Market", true)
			prompt.Parent = part
		end
	end)
end

return MarketService
