-- 장비·소재 (5단계, 12-04): 소재·장비 드롭, 착용, 대장간(제작·강화·승계)
--   대장간은 지금 기능만(광장 「대장간」 건물에 F 대신 E 프롬프트 하나). 건물·연출은 6.5단계 그래픽 개편 때
--   클라이언트에는 Remotes.EquipSync 로 가진 장비·착용·소재를 통째로 보낸다(바뀔 때마다)
--   이번 판에 얻은 장비·소재는 「이번 판 파밍물」(DungeonRunService 가 쓰러질 때 떨굼)
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Equipment = require(ReplicatedStorage.Shared.Config.Equipment)
local SmithShop = require(ReplicatedStorage.Shared.Config.SmithShop)
local Materials = require(ReplicatedStorage.Shared.Config.Materials)
local Manastones = require(ReplicatedStorage.Shared.Config.Manastones)
local Treasures = require(ReplicatedStorage.Shared.Config.Treasures)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local PlayerData = require(script.Parent.PlayerData)
local CombatService = require(script.Parent.CombatService)
local GearVisual = require(script.Parent.GearVisual)
local DungeonRun = require(script.Parent.DungeonRunService)

local EquipmentService = {}
local rng = Random.new()
local SMITH_RANGE = 18

local function notify(player: Player, text: string, kind: string?)
	Remotes.Notify:FireClient(player, text, kind)
end

local function newUid(): string
	return string.sub(HttpService:GenerateGUID(false), 1, 13)
end

---------------------------------------------------------------- 동기화
function EquipmentService.push(player: Player)
	local d = PlayerData.get(player)
	if not d then
		return
	end
	local mats, items = {}, {}
	for itemId, c in d.items or {} do
		local id = Materials.fromItemId(itemId)
		if id and c > 0 then
			mats[id] = c
		elseif c > 0 then
			items[itemId] = c -- 희귀 보물·물약·초기화권 등(가방 「보물」·「소모품」 탭)
		end
	end
	Remotes.EquipSync:FireClient(player, { equipment = d.equipment or {}, equipped = d.equipped or {}, mats = mats, items = items })
	GearVisual.refresh(player) -- 든 무기·방패 모양(바뀐 게 없으면 그대로)
	require(script.Parent.ArmorVisual).refresh(player) -- 12-18 밤: 방어구 3D 조각
	-- 무게: 가방 창 제목 줄이 읽고, 넘치면 이동 속도가 바로 바뀌게 전투 수치를 다시 계산
	local weight = Equipment.carried(d)
	if math.abs((player:GetAttribute("Weight") or -1) - weight) > 0.001 then
		player:SetAttribute("Weight", weight)
		PlayerData.bumpStats(player)
	end
end

-- 대장간 진열대(12-10 사용자: 「서버 사람 장비 보기」 · 같은 서버만): 지금 이 서버에 있는 사람들이 차고 있는 장비
--   대장간 창 「진열대」 탭이 열릴 때 한 번 요청 → EquipSync { showcase = { … } }
local lastShowcase: { [Player]: number } = {}
local function showcase(player: Player)
	local now = os.clock()
	if now - (lastShowcase[player] or -1e9) < 1 then
		return
	end
	lastShowcase[player] = now
	local list = {}
	for _, p in Players:GetPlayers() do
		local d = PlayerData.get(p)
		if d then
			local byUid = {}
			for _, it in d.equipment or {} do
				byUid[it.uid] = it
			end
			local gear = {}
			for slot, uid in d.equipped or {} do
				if byUid[uid] then
					gear[slot] = byUid[uid]
				end
			end
			table.insert(list, {
				id = p.UserId, name = p.DisplayName, user = p.Name,
				level = p:GetAttribute("Level") or d.level or 1,
				race = p:GetAttribute("Race"), job = p:GetAttribute("Job"),
				power = p:GetAttribute("Power") or 0,
				gear = gear,
			})
		end
	end
	Remotes.EquipSync:FireClient(player, { showcase = list })
end
Players.PlayerRemoving:Connect(function(p)
	lastShowcase[p] = nil
end)

local function statsChanged(player: Player)
	PlayerData.bumpStats(player)
	CombatService.refreshStats(player, false)
	EquipmentService.push(player)
end

---------------------------------------------------------------- 주기
-- 장비 하나를 가방에 넣는다(uid 를 붙여서)
-- from(12-23): 「정예 고블린」처럼 떨어뜨린 몬스터 — 일반 몬스터가 준 줄 아는 일이 없게 알림에 같이 적는다
function EquipmentService.give(player: Player, item, silent: boolean?, from: string?)
	item.uid = item.uid or newUid()
	local ok = PlayerData.update(player, function(d)
		d.equipment = d.equipment or {}
		table.insert(d.equipment, item)
	end)
	if ok then
		if not silent then
			local name = Equipment.displayName(item)
			notify(player, (if item.numbers then string.format("넘버스 No.%d 「%s」를 얻었다!", item.numbers, name) elseif from then string.format("%s에게서 %s을(를) 얻었다", from, name) else name .. "을(를) 얻었다"), "reward")
		end
		EquipmentService.push(player)
	end
	return item
end

function EquipmentService.giveMaterial(player: Player, matId: string, count: number, silent: boolean?)
	local m = Materials.list[matId]
	if not m or count <= 0 then
		return
	end
	PlayerData.update(player, function(d)
		local key = Materials.itemId(matId)
		d.items[key] = (d.items[key] or 0) + count
	end)
	if not silent then
		notify(player, string.format("%s +%d", m.name, count), "reward")
	end
	EquipmentService.push(player)
end

---------------------------------------------------------------- 드롭
local function dropClass(rec): string
	local def = rec.def
	if def.rank == "guardian" then
		return "boss" -- 균열 수호자
	elseif def.boss then
		return "guardian" -- 층 보스·중간 보스
	elseif def.rank == "elite" then
		return "elite"
	end
	return "normal"
end

local function pickNumbers(): number
	local total = 0
	for _, n in Equipment.NUMBERS do
		total += n.no ^ Equipment.NUMBERS_WEIGHT_POW
	end
	local r = rng:NextNumber() * total
	for _, n in Equipment.NUMBERS do
		r -= n.no ^ Equipment.NUMBERS_WEIGHT_POW
		if r <= 0 then
			return n.no
		end
	end
	return Equipment.NUMBERS[1].no
end
EquipmentService.pickNumbers = pickNumbers -- 하드 네임드 넘버스 드롭(12-11)

-- 12-23: 같이 싸운 사람(damagers = 같은 파티에서 관여한 사람) 모두가 각자 굴린다. 넘버스만 예전처럼 가장 많이 때린 한 명
local function dropFor(rec, top: Player, isTop: boolean)
	local def = rec.def
	if def.dummy or def.noLoot or def.rank == "device" or def.rank == "dummy" then
		return
	end
	local run = DungeonRun.get(top)
	if not run then
		return -- 판 밖(훈련장 등)에서는 장비·소재가 나오지 않는다
	end
	local class = dropClass(rec)
	-- 초심자의 행운(넘버스 9999): 장비·소재 드롭률 +5%
	local nfx = CombatService.numbersFx and CombatService.numbersFx(top) or {}
	local luck = (1 + (nfx.dropRate or 0)) * (def.lootMult or 1) -- lootMult: 수를 줄인 일반 몬스터 보상 ×2(12-10)
	-- 소재
	for _, matId in Materials.byMonster[rec.id] or {} do
		local m = Materials.list[matId]
		local chance = Materials.DROP[class] or Materials.DROP.normal
		if m.tier >= 6 then
			chance *= Materials.TIER6_CHANCE
		end
		if rng:NextNumber() < chance * luck then
			local n = if class == "boss" then rng:NextInteger(Materials.BOSS_COUNT[1], Materials.BOSS_COUNT[2]) else 1
			EquipmentService.giveMaterial(top, matId, n)
		end
	end
	if def.boss and (def.grade or 9) <= 2 and rng:NextNumber() < Materials.MYSTIUM_CHANCE then
		EquipmentService.giveMaterial(top, "Mystium", 1)
	end
	-- 완성 장비
	local drop = Equipment.DROP[class]
	if drop and rng:NextNumber() < drop.chance * luck then
		local floor = math.clamp(run.floor or 1, 1, #Equipment.FLOOR_TIER)
		local tier = Equipment.FLOOR_TIER[floor]
		if rng:NextNumber() < drop.up then
			tier = math.min(5, tier + 1)
		end
		local six = if def.rank == "guardian" then Equipment.TIER6_RIFT_GUARDIAN elseif def.boss and floor >= 10 then Equipment.TIER6_FLOOR10_BOSS else 0
		if rng:NextNumber() < six then
			tier = 6
		end
		local who = if class == "elite" and not def.named then "정예 " .. def.name else def.name
		EquipmentService.give(top, Equipment.rollDrop(rng, tier), nil, who)
	end
	-- 넘버스: 균열 수호자(원작 33%)
	if isTop and def.rank == "guardian" and rng:NextNumber() < Equipment.NUMBERS_RIFT_GUARDIAN then
		EquipmentService.give(top, Equipment.makeNumbers(pickNumbers()))
	end
end

local function onKill(rec, damagers, top: Player?)
	for p in damagers do
		if p.Parent then
			dropFor(rec, p, p == top)
		end
	end
end

---------------------------------------------------------------- 착용
local function findItem(d, uid: any)
	if type(uid) ~= "string" then
		return nil, nil
	end
	for i, it in d.equipment or {} do
		if it.uid == uid then
			return it, i
		end
	end
	return nil, nil
end

local function canWear(d, it): (boolean, string?)
	if it.slot == "weapon" and not (Equipment.JOB_WEAPONS[d.job or ""] or {})[it.kind] then
		return false, "이 직업은 " .. (Equipment.WEAPONS[it.kind] and Equipment.WEAPONS[it.kind].name or "그 무기") .. "을(를) 쓸 수 없다"
	elseif it.slot == "shield" and not Equipment.JOB_SHIELD[d.job or ""] then
		return false, "이 직업은 방패를 쓸 수 없다"
	end
	return true, nil
end

-- 두 손 칸을 규칙대로 정리해 저장한다(Equipment.hands): 무기 하나 = 오른손, 방패 하나 = 왼팔, 창+왼손 무기 안 됨 …
local function settleHands(data, prefer: string?)
	local byUid = {}
	for _, x in data.equipment or {} do
		byUid[x.uid] = x
	end
	local eq = data.equipped or {}
	local r, l = Equipment.hands(data.job, eq.weapon and byUid[eq.weapon], eq.shield and byUid[eq.shield], prefer)
	eq.weapon = r and r.uid or nil
	eq.shield = l and l.uid or nil
	data.equipped = eq
end

local function equip(player: Player, uid: any, hand: any)
	local d = PlayerData.get(player)
	local it = d and findItem(d, uid)
	if not it then
		return
	end
	local ok, why = canWear(d, it)
	if not ok then
		notify(player, why or "착용할 수 없다", "warn")
		return
	end
	-- 12-16 양손 자유 장착: 무기·방패는 오른손("weapon")·왼손("shield") 어느 칸에나. hand 를 안 주면 무기 = 오른손, 방패 = 왼손
	local target = it.slot
	if it.slot == "weapon" or it.slot == "shield" then
		if hand == "weapon" or hand == "shield" then
			target = hand
		end
		if not Equipment.canHold(d.job, target, it) then
			notify(player, "그 손에는 들 수 없다(창·활·지팡이는 오른손에만)", "warn")
			return
		end
	end
	PlayerData.update(player, function(data)
		data.equipped = data.equipped or {}
		if it.slot == "weapon" or it.slot == "shield" then
			local other = if target == "weapon" then "shield" else "weapon"
			if data.equipped[other] == it.uid then
				data.equipped[other] = nil -- 다른 손에서 옮겨 옴
			end
			data.equipped[target] = it.uid
			settleHands(data, target)
		else
			data.equipped[target] = it.uid
		end
	end)
	statsChanged(player)
	if it.slot == "weapon" then
		require(script.Parent.QuestService).progress(player, "equipWeapon") -- 12-16 튜토리얼: 장비창에서 받은 무기 끼우기(여기서 불러야 순환 require 를 피함)
	end
end

-- 12-19 직업을 바꾸면(직업 초기화 → 새 직업) 새 직업이 못 드는 무기·방패는 손에서 내려 가방으로(사용자 「직업에 안 맞는 무기는 자동 해제」)
function EquipmentService.settleHandsFor(player: Player): number
	local before, after = 0, 0
	PlayerData.update(player, function(data)
		local eq = data.equipped or {}
		before = (if eq.weapon then 1 else 0) + (if eq.shield then 1 else 0)
		settleHands(data)
		after = (if data.equipped.weapon then 1 else 0) + (if data.equipped.shield then 1 else 0)
	end)
	statsChanged(player)
	return before - after
end

-- 다른 서버 모듈이 바로 착용시킬 때(튜토리얼 첫 무기 등)
function EquipmentService.equipUid(player: Player, uid: string, hand: string?)
	equip(player, uid, hand)
end

local function unequip(player: Player, slot: any)
	local d = PlayerData.get(player)
	if not d or type(slot) ~= "string" or not (d.equipped or {})[slot] then
		return
	end
	PlayerData.update(player, function(data)
		data.equipped[slot] = nil
		if slot == "weapon" or slot == "shield" then
			settleHands(data, nil) -- 오른손을 빼면 왼손 무기가 오른손으로 온다 등
		end
	end)
	statsChanged(player)
end

---------------------------------------------------------------- 대장간
local smithPart: BasePart? = nil
local function nearSmith(player: Player): boolean
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	return smithPart ~= nil and root ~= nil and (root.Position - smithPart.Position).Magnitude <= SMITH_RANGE
end

local function isEquipped(d, uid: string): boolean
	for _, u in d.equipped or {} do
		if u == uid then
			return true
		end
	end
	return false
end

-- 제작: 소재 id + 부위(+ 무기 종류 / 중갑 여부)
local function craft(player: Player, args: any)
	local d = PlayerData.get(player)
	if not d or type(args) ~= "table" or not nearSmith(player) then
		return
	end
	local matId, slot, kind = args.mat, args.slot, args.kind
	local m = Materials.list[matId]
	local need = Materials.CRAFT_COUNT[slot]
	if not m or not need then
		return
	end
	if slot == "weapon" then
		local w = Equipment.WEAPONS[kind]
		if not w or w.mat ~= m.kind then
			return
		end
	elseif slot == "shield" or slot == "ring" then
		if m.kind ~= "metal" then
			return
		end
	elseif m.kind == "wood" then
		return
	end
	local key = Materials.itemId(matId)
	local stone = Equipment.baseStones(m.tier) * Materials.CRAFT_STONE_MULT
	if (d.items[key] or 0) < need then
		notify(player, string.format("%s이(가) 모자라다 (%d/%d)", m.name, d.items[key] or 0, need), "warn")
		return
	end
	local sg = Manastones.forTier(m.tier)
	if Manastones.count(d, sg) < stone then
		notify(player, string.format("%s이 모자라다 (%d/%d)", Manastones.name(sg), Manastones.count(d, sg), stone), "warn")
		return
	end
	PlayerData.update(player, function(data)
		data.items[key] -= need
		if data.items[key] <= 0 then
			data.items[key] = nil
		end
		Manastones.take(data, sg, stone)
	end)
	local heavy = if slot ~= "weapon" and slot ~= "shield" and slot ~= "ring" then m.kind == "metal" else nil
	local item = Equipment.roll(rng, slot, m.tier, if slot == "weapon" then kind else nil, heavy, matId)
	EquipmentService.give(player, item, true)
	notify(player, Equipment.displayName(item) .. "을(를) 만들었다", "reward")
	do -- 12-23 메인 퀘스트
		local MainQuestService = require(script.Parent.MainQuestService)
		MainQuestService.event(player, "gear")
		MainQuestService.event(player, "craft")
	end
	task.spawn(PlayerData.save, player)
end

-- 12-23 장비 사기(1단계 늘 · 2단계 오늘의 셋) — 옵션 없는 장비, 가격은 Config/SmithShop
local function buyGear(player: Player, key: any)
	local d = PlayerData.get(player)
	if not d or type(key) ~= "string" or not nearSmith(player) then
		return
	end
	local e = SmithShop.find(key, os.time())
	if not e then
		notify(player, "오늘은 팔지 않는 물건이다", "warn")
		return
	end
	if (d.gold or 0) < e.price then
		notify(player, "골드가 모자라다", "warn")
		return
	end
	PlayerData.update(player, function(data)
		data.gold -= e.price
	end)
	local item = SmithShop.item(e, rng)
	EquipmentService.give(player, item, true)
	notify(player, Equipment.displayName(item) .. " 구매", "reward")
	require(script.Parent.MainQuestService).event(player, "gear") -- 12-23 메인 퀘스트
	task.spawn(PlayerData.save, player)
end

EquipmentService.testResult = {} :: { [Player]: string }
local ANNOUNCE_LEVEL = 13 -- 이 강화 수부터 서버 전체 알림(PLAN ②)
-- 강화 1회. opts = { up = 강화 확률 상승권(+10%), guard = 강화 보호권(파괴만 막음) } — 8단계 과금(12-11)
--   상승권은 쓰면 1장, 보호권은 파괴 확률이 있는 단계에서만 1장 쓴다(파괴가 나오면 −1강으로 바뀜)
local function enhance(player: Player, uid: any, opts: any)
	local d = PlayerData.get(player)
	if not d or not nearSmith(player) then
		return
	end
	local it = findItem(d, uid)
	if not it then
		return
	end
	local level = it.level or 0
	if level >= Equipment.maxLevel(it) then
		notify(player, "더 강화할 수 없다", "warn")
		return
	end
	local row = (if it.numbers then Equipment.ENHANCE_NUMBERS else Equipment.ENHANCE)[level + 1]
	local cost = Equipment.enhanceCost(it.tier or 1, level, it.numbers ~= nil)
	local sg = Manastones.forEnhance(it.tier, level, it.numbers ~= nil)
	if Manastones.count(d, sg) < cost then
		notify(player, string.format("%s이 모자라다 (%d/%d)", Manastones.name(sg), Manastones.count(d, sg), cost), "warn")
		return
	end
	opts = if type(opts) == "table" then opts else {}
	local useUp = opts.up == true and ((d.items or {}).enhance_up_ticket or 0) > 0 and row[1] < 100
	local useGuard = opts.guard == true and ((d.items or {}).enhance_guard_ticket or 0) > 0 and row[3] > 0
	-- 12-19 보물 넣기(칸 두 개): rateT = 성공률 보물 · guardT = 보호 보물(머큐리얼 하락 막음 · 심연의 파편 파괴 막음 + 성공률)
	local function treasureOk(id: any, want: string): any
		local t = type(id) == "string" and Treasures.list[id] or nil
		if not t or not t.enh or ((d.items or {})[id] or 0) < 1 then
			return nil
		end
		if want == "rate" and t.enh.rate and not t.enh.guard then
			return t
		elseif want == "guard" and t.enh.guard then
			return t
		end
		return nil
	end
	local rateT = treasureOk(opts.rateT, "rate")
	local guardT = treasureOk(opts.guardT, "guard")
	if guardT and guardT.enh.guard == "destroy" and row[3] <= 0 then
		guardT = nil -- 부서질 일이 없는 단계엔 안 씀
	elseif guardT and guardT.enh.guard == "down" and row[2] <= 0 and row[3] <= 0 then
		guardT = nil
	end
	local bonus = (if rateT then rateT.enh.rate else 0) + (if guardT and guardT.enh.rate then guardT.enh.rate else 0)
	local chance = math.min(100, row[1] + (if useUp then 10 else 0) + bonus)
	local roll = rng:NextNumber() * 100
	local want = EquipmentService.testResult[player] -- 개발자 명령 /enh 로만(연출 확인용)
	if want then
		roll = if want == "success" then -1 elseif want == "break" then math.min(chance, 99.9) else 100
	end
	local result
	local guarded = false
	PlayerData.update(player, function(data)
		Manastones.take(data, sg, cost)
		if useUp then
			data.items.enhance_up_ticket -= 1
		end
		if useGuard then
			data.items.enhance_guard_ticket -= 1
		end
		for _, t in { rateT and opts.rateT, guardT and opts.guardT } do
			if t then
				data.items[t] -= 1
				if data.items[t] <= 0 then
					data.items[t] = nil
				end
			end
		end
		local target, idx = findItem(data, uid)
		if not target then
			return
		end
		if roll < chance then
			target.level = level + 1
			result = "success"
		elseif row[3] > 0 and roll < chance + row[3] and (useGuard or (guardT and guardT.enh.guard == "destroy")) then
			-- 보호권: 부서질 자리를 −1강으로
			target.level = math.max(0, level - math.max(1, row[2]))
			result = "down"
			guarded = true
		elseif row[3] > 0 and roll < chance + row[3] then
			-- 파괴 확률은 「시도 기준」(기획서 표: 성공 35%, 파괴 2% → 나머지 63%는 −1)
			table.remove(data.equipment, idx)
			for s, u in data.equipped or {} do
				if u == uid then
					data.equipped[s] = nil
				end
			end
			result = "destroyed"
		else
			if row[2] > 0 and guardT and guardT.enh.guard == "down" then
				result = "fail" -- 머큐리얼 리퀴드: 떨어질 자리를 그대로
				guarded = true
			elseif row[2] > 0 then
				target.level = math.max(0, level - row[2])
				result = "down"
			else
				result = "fail"
			end
		end
	end)
	-- 결과는 화면(대장간 방 연출)이 보여 준다 — 글로 먼저 알려 주면 김이 샘(12-24 사용자 「성공 실패 안 써줘도 느낌으로 보이니까」)
	Remotes.EquipSync:FireClient(player, { enhanceResult = result, uid = uid, guarded = guarded, level = level })
	-- +13 이상 · 최고 단계(넘버스 상한 포함)는 이 서버 모두에게. 연출이 끝날 즈음에
	local top = result == "success" and level + 1 >= Equipment.maxLevel(it)
	if top or (result == "success" and level + 1 >= ANNOUNCE_LEVEL) then
		local text = string.format("%s · %s +%d", player.DisplayName, Equipment.displayName(it), level + 1)
		task.delay(9, function()
			-- 화면 위쪽 알림 창(client/FeatBanner)에 그릴 것
			local card = { who = player.DisplayName, name = Equipment.displayName(it), level = level + 1, top = top, it = { slot = it.slot, kind = it.kind, tier = it.tier, heavy = it.heavy, numbers = it.numbers, mat = it.mat } }
			for _, p in Players:GetPlayers() do
				Remotes.Notify:FireClient(p, text, if top then "featTop" else "feat", card)
			end
		end)
	end
	require(script.Parent.QuestService).progress(player, "enhance") -- 12-16 튜토리얼: 볼그림에게 강화 한 번
	require(script.Parent.DailyService).bump(player, "enhance", 1) -- 12-19 오늘의 목표
	if isEquipped(d, uid) or result == "destroyed" then
		statsChanged(player)
	else
		EquipmentService.push(player)
	end
	task.spawn(PlayerData.save, player)
end

-- 승계: from 의 강화(−2)를 to 로. 넘버스는 안 됨, to 는 +0·같은 단계 이상
function EquipmentService.inheritCost(from, to): number
	local moved = math.max(0, (from.level or 0) - Equipment.INHERIT_LOSS)
	return Equipment.ENHANCE_COST[to.tier or 1] * moved * Equipment.INHERIT_COST
end

local function inherit(player: Player, args: any)
	local d = PlayerData.get(player)
	if not d or type(args) ~= "table" or not nearSmith(player) or args.from == args.to then
		return
	end
	local from, to = findItem(d, args.from), findItem(d, args.to)
	if not from or not to then
		return
	end
	if from.numbers or to.numbers then
		notify(player, "넘버스는 승계할 수 없다", "warn")
		return
	elseif (from.level or 0) <= Equipment.INHERIT_LOSS then
		notify(player, string.format("+%d 이하는 승계할 수 없다", Equipment.INHERIT_LOSS), "warn")
		return
	elseif (to.level or 0) > 0 then
		notify(player, "받는 장비는 +0이어야 한다", "warn")
		return
	elseif (to.tier or 1) < (from.tier or 1) then
		notify(player, "같은 단계나 더 높은 단계로만 옮길 수 있다", "warn")
		return
	end
	local cost = EquipmentService.inheritCost(from, to)
	local sg = Manastones.forTier(to.tier) -- 받는 장비 단계 등급
	if Manastones.count(d, sg) < cost then
		notify(player, string.format("%s이 모자라다 (%d/%d)", Manastones.name(sg), Manastones.count(d, sg), cost), "warn")
		return
	end
	local newLevel = (from.level or 0) - Equipment.INHERIT_LOSS
	PlayerData.update(player, function(data)
		Manastones.take(data, sg, cost)
		local t = findItem(data, args.to)
		if t then
			t.level = newLevel
		end
		local _, idx = findItem(data, args.from)
		if idx then
			table.remove(data.equipment, idx)
		end
		for s, u in data.equipped or {} do
			if u == args.from then
				data.equipped[s] = nil
			end
		end
	end)
	notify(player, string.format("승계 완료 · %s +%d", Equipment.displayName(to), newLevel), "reward")
	statsChanged(player)
	task.spawn(PlayerData.save, player)
end

-- 버리기(착용 중이면 안 됨)
local function discard(player: Player, uid: any)
	local d = PlayerData.get(player)
	local it = if d then findItem(d, uid) else nil
	if not it or isEquipped(d, it.uid) then
		return
	end
	PlayerData.update(player, function(data)
		local _, i = findItem(data, uid)
		if i then
			table.remove(data.equipment, i)
		end
	end)
	EquipmentService.push(player)
end

-- 12-16 밤 사용자 「마석·소재도 버릴 수 있게(무게)」: 가방에서 개수만큼 버린다. n = 개수(없거나 크면 전부)
local function discardStack(player: Player, kind: any, key: any, n: any)
	local d = PlayerData.get(player)
	if not d then
		return
	end
	local want = if type(n) == "number" and n == n and n >= 1 then math.floor(n) else math.huge
	if kind == "mat" and type(key) == "string" and Materials.list[key] then
		local itemId = Materials.itemId(key)
		local have = d.items[itemId] or 0
		local cut = math.min(have, want)
		if cut <= 0 then
			return
		end
		PlayerData.update(player, function(data)
			local left = (data.items[itemId] or 0) - cut
			data.items[itemId] = if left > 0 then left else nil
		end)
	elseif kind == "stone" and type(key) == "number" and table.find(Manastones.GRADES, key) then
		local cut = math.min(Manastones.count(d, key), want)
		if cut <= 0 then
			return
		end
		PlayerData.update(player, function(data)
			Manastones.add(data, key, -cut)
		end)
	else
		return
	end
	EquipmentService.push(player)
end

-- 가방 「골라 버리기」: 여러 개를 한 번에(착용 중인 것은 건너뜀, 넘버스는 클라이언트에서 못 고르게 막고 여기서도 건너뜀)
local function discardMany(player: Player, uids: any)
	if type(uids) ~= "table" then
		return
	end
	local want = {}
	local n = 0
	for _, u in uids do
		if type(u) == "string" and n < 200 then
			want[u] = true
			n += 1
		end
	end
	PlayerData.update(player, function(data)
		for i = #data.equipment, 1, -1 do
			local it = data.equipment[i]
			if want[it.uid] and not it.numbers and not isEquipped(data, it.uid) then
				table.remove(data.equipment, i)
			end
		end
	end)
	EquipmentService.push(player)
end

---------------------------------------------------------------- 시작
local function setupSmith()
	local plaza = Workspace:WaitForChild("Plaza", 10)
	local smith = plaza and plaza:FindFirstChild("대장간")
	local body = smith and smith:FindFirstChild("Body")
	if not body or not body:IsA("BasePart") then
		warn("[Equipment] 광장 대장간을 찾지 못했다")
		return
	end
	smithPart = body
	if not body:FindFirstChild("SmithPrompt") then
		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = "SmithPrompt"
		prompt.ActionText = "구매 · 제작 · 강화"
		prompt.ObjectText = "대장간"
		prompt.HoldDuration = 0
		prompt.MaxActivationDistance = 16
		prompt.RequiresLineOfSight = false
		prompt:SetAttribute("Smith", true)
		prompt.Parent = body
	end
end

function EquipmentService.start(MonsterService)
	table.insert(MonsterService.killListeners, onKill)
	Remotes.EquipAction.OnServerEvent:Connect(function(player: Player, action: any, a: any, b: any)
		if action == "equip" then
			equip(player, a, b) -- b = 손 칸("weapon" 오른손 | "shield" 왼손, 없으면 기본)
		elseif action == "unequip" then
			unequip(player, a)
		elseif action == "craft" then
			craft(player, a)
		elseif action == "buyGear" then
			buyGear(player, a)
		elseif action == "enhance" then
			enhance(player, a, b)
		elseif action == "inherit" then
			inherit(player, a)
		elseif action == "discard" then
			discard(player, a)
		elseif action == "discardMany" then
			discardMany(player, a)
		elseif action == "discardStack" then -- (12-16) a = "mat"|"stone", b = {key, n}
			if type(b) == "table" then
				discardStack(player, a, b[1], b[2])
			end
		elseif action == "sync" then
			EquipmentService.push(player)
		elseif action == "showcase" then
			showcase(player)
		end
	end)
	PlayerData.onLoaded(function(player)
		task.defer(EquipmentService.push, player)
	end)
	DungeonRun.onGearChanged = EquipmentService.push
	task.spawn(setupSmith)
end

return EquipmentService
