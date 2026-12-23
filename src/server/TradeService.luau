-- 1:1 거래 (7단계, 12-11 사용자 확정)
--   요청: 다른 사람 가까이서 G(살펴보기) → 「거래 요청」 → 상대 화면 위에 수락/거절(30초)
--   창: 시안 B2(넓은 거래 판 + 오른쪽 가방 판) · 올리는 칸 수 제한 없음 · 골드도 올림
--   거래 가능: 흡수 전 정수 · 장비(넘버스 포함, 착용 중 제외) · 희귀 보물 · 마석 · 장비 소재 · 균열석 · 골드 / 소모품 불가
--   마을에서만 · Lv 10부터 · 1:1 은 수수료 없음
--   안전: 무엇이든 바뀌면 양쪽 「준비」가 풀림 → 둘 다 준비 → 둘 다 「거래 확정」(마지막 변경 1.5초 뒤부터) →
--         서버가 다시 전부 확인하고 한 번에 맞바꿈(중간에 멈추지 않음) → 둘 다 바로 저장 + 기록(데이터 저장소 TradeLog_v1 · 각자 최근 20건)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")

local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Trade = require(ReplicatedStorage.Shared.Config.Trade)
local Equipment = require(ReplicatedStorage.Shared.Config.Equipment)
local Essences = require(ReplicatedStorage.Shared.Config.Essences)
local Manastones = require(ReplicatedStorage.Shared.Config.Manastones)
local Items = require(ReplicatedStorage.Shared.Config.Items)
local StoreName = require(script.Parent.StoreName) -- 스튜디오는 저장소를 따로
local PlayerData = require(script.Parent.PlayerData)
local EquipmentService = require(script.Parent.EquipmentService)
local ServerService = require(script.Parent.ServerService)
local CodexService = require(script.Parent.CodexService)
local AchievementService = require(script.Parent.AchievementService)

local TradeService = {}

local ESS_MAX = 20 -- 흡수 전 정수 가방 최대(EssenceService.INV_MAX 와 같게)

local requests: { [Player]: { from: Player, t: number } } = {} -- [받는 사람] = 요청
local sessions: { [Player]: any } = {} -- [사람] = 거래 판(둘이 같은 표를 가리킴)

local logStore = nil
pcall(function()
	logStore = DataStoreService:GetDataStore(StoreName("TradeLog_v1"))
end)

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

---------------------------------------------------------------- 조건
-- 지금 거래할 수 있나(마을 · Lv 10 · 데이터 있음 · 서버 옮기는 중 아님)
local function canTrade(p: Player): (boolean, string?)
	local d = PlayerData.get(p)
	if not d then
		return false, "불러오는 중"
	end
	if (d.level or 1) < Trade.MIN_LEVEL then
		return false, string.format("거래는 Lv %d부터", Trade.MIN_LEVEL)
	end
	if ServerService.role() == "dungeon" or p:GetAttribute("RunFloor") then
		return false, "거래는 마을에서만"
	end
	if ServerService.isLeaving(p) then
		return false, "자리를 옮기는 중"
	end
	return true
end

local function near(a: Player, b: Player): boolean
	local ra = a.Character and a.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local rb = b.Character and b.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	return ra ~= nil and rb ~= nil and (ra.Position - rb.Position).Magnitude <= Trade.RANGE
end

---------------------------------------------------------------- 가진 것 찾기
local function isEquipped(d, uid: string): boolean
	for _, u in d.equipped or {} do
		if u == uid then
			return true
		end
	end
	return false
end

local function findGear(d, uid: string)
	for i, it in d.equipment or {} do
		if it.uid == uid then
			return it, i
		end
	end
	return nil
end

local function findEss(d, uid: string)
	for i, e in d.essenceInv or {} do
		if e.uid == uid then
			return e, i
		end
	end
	return nil
end

local function stoneHeld(d, g: number): number
	return (d.manastones or {})[tostring(g)] or 0
end

---------------------------------------------------------------- 판
local function sideOf(s, p: Player)
	if s.a.player == p then
		return s.a, s.b
	end
	return s.b, s.a
end

-- 한 줄을 화면용으로(장비는 능력치까지, 정수는 id·색)
local function packLine(side, line)
	local out = { k = line.k, uid = line.uid, id = line.id, g = line.g, n = line.n }
	if line.k == "gear" then
		local it = line.it
		if not it and side.player then
			local d = PlayerData.get(side.player)
			it = d and findGear(d, line.uid)
		end
		out.it = it
	elseif line.k == "ess" then
		local e = line.ess
		if not e and side.player then
			local d = PlayerData.get(side.player)
			e = d and findEss(d, line.uid)
		end
		out.ess = e and { id = e.id, color = e.color }
	end
	return out
end

local function packSide(side)
	local lines = {}
	for _, l in side.lines do
		table.insert(lines, packLine(side, l))
	end
	return { name = side.name, userId = side.userId, gold = side.gold, ready = side.ready, confirm = side.confirm, lines = lines }
end

local function sync(s)
	for _, side in { s.a, s.b } do
		local p = side.player
		if p and p.Parent then
			local me, them = sideOf(s, p)
			local d = PlayerData.get(p)
			local ess = {}
			for _, e in (d and d.essenceInv) or {} do
				table.insert(ess, { uid = e.uid, id = e.id, color = e.color })
			end
			Remotes.TradeSync:FireClient(p, {
				trade = {
					id = s.id, me = packSide(me), them = packSide(them),
					wait = math.max(0, Trade.CONFIRM_DELAY - (os.clock() - s.changedAt)),
					myEss = ess,
				},
			})
		end
	end
end

local function close(s, reason: string)
	if s.closed then
		return
	end
	s.closed = true
	for _, side in { s.a, s.b } do
		if side.player then
			if sessions[side.player] == s then
				sessions[side.player] = nil
			end
			if side.player.Parent then
				Remotes.TradeSync:FireClient(side.player, { closed = reason })
			end
		end
	end
end

-- 무엇이든 바뀌면 양쪽 준비·확정을 푼다
local function changed(s)
	s.a.ready, s.b.ready = false, false
	s.a.confirm, s.b.confirm = false, false
	s.changedAt = os.clock()
	sync(s)
end

local function newSide(p: Player)
	return { player = p, name = p.DisplayName, userId = p.UserId, lines = {}, gold = 0, ready = false, confirm = false }
end

local function open(pa: Player, pb: Player)
	local s = { id = string.sub(HttpService:GenerateGUID(false), 1, 12), a = newSide(pa), b = newSide(pb), changedAt = os.clock(), t0 = os.time() }
	sessions[pa], sessions[pb] = s, s
	sync(s)
	return s
end

---------------------------------------------------------------- 요청
local function request(p: Player, targetId: any)
	local target = if type(targetId) == "number" then Players:GetPlayerByUserId(targetId) else nil
	if not target or target == p then
		return
	end
	local ok, why = canTrade(p)
	if not ok then
		notify(p, why or "지금은 거래할 수 없다", "warn")
		return
	end
	local ok2 = canTrade(target)
	if not ok2 then
		notify(p, "상대가 지금은 거래할 수 없다", "warn")
		return
	end
	if sessions[p] then
		notify(p, "이미 거래 중이다", "warn")
		return
	end
	if sessions[target] then
		notify(p, "상대가 다른 사람과 거래 중이다", "warn")
		return
	end
	if not near(p, target) then
		notify(p, "너무 멀다", "warn")
		return
	end
	local r = requests[target]
	if r and r.from ~= p and os.clock() - r.t < Trade.REQUEST_TIME then
		notify(p, "상대가 다른 거래 요청을 받는 중이다", "warn")
		return
	end
	requests[target] = { from = p, t = os.clock() }
	local d = PlayerData.get(p)
	Remotes.TradeSync:FireClient(target, { request = { from = p.UserId, name = p.DisplayName, level = d and d.level or 1, job = d and d.job or "", time = Trade.REQUEST_TIME } })
	notify(p, target.DisplayName .. "에게 거래를 요청했다")
end

local function answer(p: Player, fromId: any, yes: boolean)
	local r = requests[p]
	if not r or r.from.UserId ~= fromId then
		return
	end
	requests[p] = nil
	local from = r.from
	if not yes then
		if from.Parent then
			notify(from, p.DisplayName .. "이(가) 거래를 거절했다")
		end
		return
	end
	if os.clock() - r.t > Trade.REQUEST_TIME + 2 or not from.Parent then
		notify(p, "요청이 지났다", "warn")
		return
	end
	if sessions[p] or sessions[from] then
		notify(p, "이미 거래 중이다", "warn")
		return
	end
	local okA, whyA = canTrade(from)
	local okB, whyB = canTrade(p)
	if not (okA and okB) then
		notify(p, whyB or whyA or "지금은 거래할 수 없다", "warn")
		return
	end
	open(from, p)
end

---------------------------------------------------------------- 올리기·내리기
local function add(p: Player, arg: any)
	local s = sessions[p]
	if not s or type(arg) ~= "table" then
		return
	end
	local me = sideOf(s, p)
	local d = PlayerData.get(p)
	if not d then
		return
	end
	local k = arg.k
	if k == "gear" or k == "ess" then
		local uid = arg.uid
		if type(uid) ~= "string" then
			return
		end
		for _, l in me.lines do
			if l.k == k and l.uid == uid then
				return -- 이미 올림
			end
		end
		if #me.lines >= Trade.MAX_LINES then
			notify(p, "한 번에 올릴 수 있는 만큼 올렸다", "warn")
			return
		end
		if k == "gear" then
			if not findGear(d, uid) then
				return
			end
			if isEquipped(d, uid) then
				notify(p, "착용 중인 장비는 벗고 올려야 한다", "warn")
				return
			end
		elseif not findEss(d, uid) then
			return
		end
		table.insert(me.lines, { k = k, uid = uid })
	elseif k == "item" or k == "stone" then
		local n = math.floor(tonumber(arg.n) or 0)
		local id, g = nil, nil
		local held = 0
		if k == "item" then
			id = arg.id
			if type(id) ~= "string" or not Trade.itemTradable(id) then
				notify(p, "거래할 수 없는 물건이다", "warn")
				return
			end
			held = (d.items or {})[id] or 0
		else
			g = math.floor(tonumber(arg.g) or 0)
			if not table.find(Manastones.GRADES, g) then
				return
			end
			held = stoneHeld(d, g)
		end
		n = math.clamp(n, 0, held)
		local idx = nil
		for i, l in me.lines do
			if l.k == k and l.id == id and l.g == g then
				idx = i
			end
		end
		if n <= 0 then
			if idx then
				table.remove(me.lines, idx)
			else
				return
			end
		elseif idx then
			if me.lines[idx].n == n then
				return
			end
			me.lines[idx].n = n
		else
			if #me.lines >= Trade.MAX_LINES then
				notify(p, "한 번에 올릴 수 있는 만큼 올렸다", "warn")
				return
			end
			table.insert(me.lines, { k = k, id = id, g = g, n = n })
		end
	else
		return
	end
	changed(s)
end

local function remove(p: Player, idx: any)
	local s = sessions[p]
	if not s or type(idx) ~= "number" then
		return
	end
	local me = sideOf(s, p)
	if me.lines[idx] then
		table.remove(me.lines, idx)
		changed(s)
	end
end

local function setGold(p: Player, n: any)
	local s = sessions[p]
	local d = PlayerData.get(p)
	if not s or not d then
		return
	end
	local me = sideOf(s, p)
	n = math.clamp(math.floor(tonumber(n) or 0), 0, math.max(0, d.gold or 0))
	if n ~= me.gold then
		me.gold = n
		changed(s)
	else
		sync(s) -- 입력칸을 서버 값으로 되돌림
	end
end

---------------------------------------------------------------- 맞바꾸기
-- 한쪽이 내놓을 것을 실제 데이터에서 다시 확인. 실패하면 이유
local function resolve(side, d)
	if not side.player then
		return true -- 개발용 시험 상인
	end
	if (d.gold or 0) < side.gold then
		return false, side.name .. "의 골드가 모자라다"
	end
	for _, l in side.lines do
		if l.k == "gear" then
			if not findGear(d, l.uid) or isEquipped(d, l.uid) then
				return false, side.name .. "의 장비가 바뀌었다"
			end
		elseif l.k == "ess" then
			if not findEss(d, l.uid) then
				return false, side.name .. "의 정수가 바뀌었다"
			end
		elseif l.k == "item" then
			if not Trade.itemTradable(l.id) or ((d.items or {})[l.id] or 0) < l.n then
				return false, side.name .. "의 물건 수가 바뀌었다"
			end
		elseif l.k == "stone" then
			if stoneHeld(d, l.g) < l.n then
				return false, side.name .. "의 마석 수가 바뀌었다"
			end
		end
	end
	return true
end

local function essCount(side): number
	local n = 0
	for _, l in side.lines do
		if l.k == "ess" then
			n += 1
		end
	end
	return n
end

-- side 가 내놓은 것을 from 데이터에서 빼서 목록으로 돌려줌(장비·정수는 표 그대로 옮김)
local function takeOut(side, d)
	local moved = { gear = {}, ess = {}, items = {}, stones = {}, gold = side.gold }
	for _, l in side.lines do
		if l.k == "gear" then
			if side.player then
				local it, i = findGear(d, l.uid)
				table.remove(d.equipment, i)
				if d.raceEnh and d.raceEnh.runes then
					d.raceEnh.runes[l.uid] = nil -- 드워프 룬은 새긴 사람 것: 장비만 넘어간다
				end
				table.insert(moved.gear, it)
			else
				table.insert(moved.gear, table.clone(l.it))
			end
		elseif l.k == "ess" then
			if side.player then
				local e, i = findEss(d, l.uid)
				table.remove(d.essenceInv, i)
				table.insert(moved.ess, e)
			else
				table.insert(moved.ess, table.clone(l.ess))
			end
		elseif l.k == "item" then
			if side.player then
				d.items[l.id] -= l.n
				if d.items[l.id] <= 0 then
					d.items[l.id] = nil
				end
			end
			moved.items[l.id] = (moved.items[l.id] or 0) + l.n
		elseif l.k == "stone" then
			if side.player then
				local key = tostring(l.g)
				d.manastones[key] -= l.n
				if d.manastones[key] <= 0 then
					d.manastones[key] = nil
				end
			end
			moved.stones[l.g] = (moved.stones[l.g] or 0) + l.n
		end
	end
	if side.player then
		d.gold -= side.gold
	end
	return moved
end

local function putIn(d, moved)
	d.equipment = d.equipment or {}
	d.essenceInv = d.essenceInv or {}
	d.items = d.items or {}
	d.manastones = d.manastones or {}
	for _, it in moved.gear do
		if findGear(d, it.uid) then
			it.uid = string.sub(HttpService:GenerateGUID(false), 1, 13) -- 드물게 uid 가 겹치면 새로
		end
		table.insert(d.equipment, it)
	end
	for _, e in moved.ess do
		table.insert(d.essenceInv, e)
	end
	for id, n in moved.items do
		d.items[id] = (d.items[id] or 0) + n
	end
	for g, n in moved.stones do
		local key = tostring(g)
		d.manastones[key] = (d.manastones[key] or 0) + n
	end
	d.gold = (d.gold or 0) + moved.gold
end

-- 기록용 한 줄(사람이 읽게)
local function summary(moved): string
	local parts = {}
	for _, it in moved.gear do
		table.insert(parts, Equipment.displayName(it) .. (if (it.level or 0) > 0 then " +" .. it.level else ""))
	end
	for _, e in moved.ess do
		local def = Essences.list[e.id]
		table.insert(parts, (def and def.name or e.id) .. "의 정수")
	end
	for id, n in moved.items do
		table.insert(parts, Items.name(id) .. " ×" .. n)
	end
	for g, n in moved.stones do
		table.insert(parts, Manastones.name(g) .. " ×" .. n)
	end
	if moved.gold > 0 then
		table.insert(parts, comma(moved.gold) .. " G")
	end
	return if #parts > 0 then table.concat(parts, ", ") else "없음"
end

local function execute(s)
	local a, b = s.a, s.b
	local da = a.player and PlayerData.get(a.player)
	local db = b.player and PlayerData.get(b.player)
	if (a.player and not da) or (b.player and not db) then
		close(s, "데이터를 불러오지 못해 거래가 취소됐다")
		return
	end
	local ok1, why1 = resolve(a, da)
	local ok2, why2 = resolve(b, db)
	if not (ok1 and ok2) then
		notify(a.player or b.player, why1 or why2 or "거래 확인 실패", "warn")
		if b.player then
			notify(b.player, why1 or why2 or "거래 확인 실패", "warn")
		end
		changed(s) -- 준비부터 다시
		return
	end
	-- 정수 가방 자리
	if da and #da.essenceInv - essCount(a) + essCount(b) > ESS_MAX then
		notify(a.player, "정수 가방에 자리가 모자라다", "warn")
		if b.player then
			notify(b.player, a.name .. "의 정수 가방에 자리가 모자라다", "warn")
		end
		changed(s)
		return
	end
	if db and #db.essenceInv - essCount(b) + essCount(a) > ESS_MAX then
		notify(b.player, "정수 가방에 자리가 모자라다", "warn")
		notify(a.player, b.name .. "의 정수 가방에 자리가 모자라다", "warn")
		changed(s)
		return
	end
	-- 여기서부터 멈추지 않고 한 번에(사이에 기다리는 일 없음)
	local fromA = takeOut(a, da)
	local fromB = takeOut(b, db)
	if da then
		putIn(da, fromB)
	end
	if db then
		putIn(db, fromA)
	end
	local textA, textB = summary(fromA), summary(fromB)
	local entryFor = function(withName: string, give: string, get: string)
		return { t = os.time(), id = s.id, with = withName, give = give, get = get }
	end
	for _, pair in { { a, da, b.name, textA, textB }, { b, db, a.name, textB, textA } } do
		local side, d = pair[1], pair[2]
		if side.player and d then
			PlayerData.update(side.player, function(data)
				data.tradeLog = data.tradeLog or {}
				table.insert(data.tradeLog, 1, entryFor(pair[3], pair[4], pair[5]))
				while #data.tradeLog > Trade.LOG_KEEP do
					table.remove(data.tradeLog)
				end
			end)
			EquipmentService.push(side.player)
		end
	end
	-- 받은 정수는 도감에도
	if a.player then
		for _, e in fromB.ess do
			CodexService.essenceSeen(a.player, e.id)
		end
	end
	if b.player then
		for _, e in fromA.ess do
			CodexService.essenceSeen(b.player, e.id)
		end
	end
	close(s, "done")
	for _, side in { a, b } do
		if side.player then
			notify(side.player, "거래 완료", "reward")
			AchievementService.unlock(side.player, "firstTrade") -- 업적 3차 추가(12-11)
			task.spawn(PlayerData.save, side.player)
		end
	end
	if logStore and a.player and b.player then
		task.spawn(function()
			pcall(logStore.SetAsync, logStore, s.id, {
				t = os.time(), a = a.userId, b = b.userId, aName = a.name, bName = b.name,
				aGive = textA, bGive = textB, aGold = fromA.gold, bGold = fromB.gold,
			})
		end)
	end
end

local function setReady(p: Player, on: any)
	local s = sessions[p]
	if not s then
		return
	end
	local me = sideOf(s, p)
	me.ready = on == true
	if not me.ready then
		s.a.confirm, s.b.confirm = false, false
	end
	sync(s)
	if s.botTick then
		s.botTick()
	end
end

local function confirm(p: Player)
	local s = sessions[p]
	if not s then
		return
	end
	local me, them = sideOf(s, p)
	if not (me.ready and them.ready) then
		return
	end
	if os.clock() - s.changedAt < Trade.CONFIRM_DELAY then
		return
	end
	me.confirm = true
	if s.botTick then
		s.botTick()
	end
	if s.a.confirm and s.b.confirm then
		execute(s)
	else
		sync(s)
	end
end

---------------------------------------------------------------- 개발용(스튜디오): 시험 상인과 거래
function TradeService.devBot(player: Player)
	if not RunService:IsStudio() or sessions[player] then
		return
	end
	local rng = Random.new()
	local s = { id = "dev" .. string.sub(HttpService:GenerateGUID(false), 1, 8), changedAt = os.clock(), t0 = os.time() }
	s.a = newSide(player)
	local gear = Equipment.roll(rng, "helm", 3, nil, true)
	gear.uid = string.sub(HttpService:GenerateGUID(false), 1, 13)
	gear.level = 5
	s.b = {
		player = nil, name = "시험 상인", userId = 0, gold = 123456, ready = false, confirm = false,
		lines = {
			{ k = "gear", uid = gear.uid, it = gear },
			{ k = "ess", uid = "devess", ess = { uid = HttpService:GenerateGUID(false), id = "Goblin", color = 1 } },
			{ k = "stone", g = 7, n = 25 },
			{ k = "item", id = "RiftStone", n = 2 },
		},
	}
	s.botTick = function()
		if s.closed then
			return
		end
		if s.a.ready and not s.b.ready then
			task.delay(0.6, function()
				if not s.closed and s.a.ready then
					s.b.ready = true
					sync(s)
				end
			end)
		end
		if s.a.confirm and not s.b.confirm then
			task.delay(0.4, function()
				if not s.closed and s.a.confirm then
					s.b.confirm = true
					execute(s)
				end
			end)
		end
	end
	sessions[player] = s
	sync(s)
end

---------------------------------------------------------------- 시작
function TradeService.start()
	Remotes.TradeAction.OnServerEvent:Connect(function(p: Player, action: any, arg: any)
		if action == "request" then
			request(p, arg)
		elseif action == "accept" then
			answer(p, arg, true)
		elseif action == "decline" then
			answer(p, arg, false)
		elseif action == "add" then
			add(p, arg)
		elseif action == "remove" then
			remove(p, arg)
		elseif action == "gold" then
			setGold(p, arg)
		elseif action == "ready" then
			setReady(p, arg)
		elseif action == "confirm" then
			confirm(p)
		elseif action == "cancel" then
			local s = sessions[p]
			if s then
				close(s, p.DisplayName .. "이(가) 거래를 그만뒀다")
			end
		end
	end)
	Players.PlayerRemoving:Connect(function(p)
		requests[p] = nil
		for target, r in requests do
			if r.from == p then
				requests[target] = nil
			end
		end
		local s = sessions[p]
		if s then
			close(s, p.DisplayName .. "이(가) 떠났다")
		end
	end)
	-- 던전에 들어가거나 서버를 옮기면 거래 취소 · 지난 요청 정리
	task.spawn(function()
		while true do
			task.wait(1)
			for p, s in sessions do
				if not s.closed and not canTrade(p) then
					close(s, "마을을 벗어나 거래가 취소됐다")
				end
			end
			for target, r in requests do
				if os.clock() - r.t > Trade.REQUEST_TIME + 5 then
					requests[target] = nil
				end
			end
		end
	end)
end

return TradeService
