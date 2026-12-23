-- PvP · 약탈자 낙인 · 현상금 (7단계, 12-11 — 규칙은 Config/Pvp.luau 머리말)
--   · 하드 던전(Workspace 속성 PvPZone) 안, 판 중인 탐험가는 다른 탐험가의 공격 대상이 된다(파티원·균열 안·쓰러진 사람 제외)
--     전투 코드는 몬스터 목록만 보므로, 탐험가마다 몬스터처럼 생긴 「대리」(isPlayer = true)를 만들어 대상 찾기에 끼워 넣는다
--     대리에게 들어간 피해는 MonsterService.damage 가 여기로 넘긴다 → 그 사람의 방어·회피로 CombatService.damagePlayer
--   · 누가 먼저 때렸는지(교전)를 기억했다가, 쓰러뜨린 사람이 먼저 때린 쪽이면 약탈자 낙인·악명 +1·현상금 +3만
--   · 약탈자를 쓰러뜨리면 현상수배소(게임)가 그 현상금을 준다 → 현상금 0(낙인·악명은 그대로)
--   · 악명 순위는 모든 서버 통합(OrderedDataStore) — 상위 10명은 네임드 약탈자(이름 앞 「악명 n위」)
--   · 업적 3차(12-11): 쓰러뜨린 사람을 기억했다가 15초 안에 아무도 못 일으켜 실제로 죽으면 그 사람에게 「플레이어 처치」 1회
--     (먼저 공격·정당방위·현상금 사냥 전부 셈, 누적은 d.pk.kills) · 현상금을 처음 받으면 「첫 현상금 사냥」
-- 플레이어 속성: Looter(낙인) · Notoriety(악명) · Bounty(현상금) · LooterRank(상위 순위)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local DataStoreService = game:GetService("DataStoreService")

local Pvp = require(ReplicatedStorage.Shared.Config.Pvp)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local StoreName = require(script.Parent.StoreName) -- 스튜디오는 저장소를 따로
local PlayerData = require(script.Parent.PlayerData)
local PartyService = require(script.Parent.PartyService)
local DungeonRun = require(script.Parent.DungeonRunService)
local AchievementService = require(script.Parent.AchievementService)

local PvPService = {}
local CombatService
local MonsterService

local function notify(player: Player, text: string, kind: string?)
	Remotes.Notify:FireClient(player, text, kind)
end

local function comma(n: number): string
	local s = tostring(math.floor(n))
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (out:gsub("^,", ""))
end

---------------------------------------------------------------- 대리(공격 대상이 되는 탐험가)
local proxies: { [Player]: any } = {}
local EMPTY = {}

local function eligible(p: Player): boolean
	if not Workspace:GetAttribute("PvPZone") or not DungeonRun.inRun(p) or p:GetAttribute("RiftType") then
		return false
	end
	if (p:GetAttribute("DownedUntil") or 0) > Workspace:GetServerTimeNow() then
		return false
	end
	local ch = p.Character
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	return hum ~= nil and hum.Health > 0 and ch:FindFirstChild("HumanoidRootPart") ~= nil
end

local function refresh()
	for _, p in Players:GetPlayers() do
		if eligible(p) then
			local ch = p.Character :: Model
			local hum = ch:FindFirstChildOfClass("Humanoid") :: Humanoid
			local rec = proxies[p]
			if not rec or rec.model ~= ch then
				rec = {
					isPlayer = true, player = p, model = ch, hum = hum, root = ch:FindFirstChild("HumanoidRootPart"),
					def = { name = p.DisplayName, radius = 1.6, scale = 1, hp = hum.MaxHealth, def = 0, rank = "player", grade = 9 },
					status = {}, damagers = {}, dead = false, hp = hum.Health, id = "Player",
				}
				proxies[p] = rec
			end
			rec.hp = hum.Health
			rec.def.hp = hum.MaxHealth
		else
			proxies[p] = nil
		end
	end
	for p in proxies do
		if not p.Parent then
			proxies[p] = nil
		end
	end
end

-- owner 가 때릴 수 있는 탐험가 대리 목록(CombatService 가 대상 찾을 때 부른다)
function PvPService.targets(owner: Player?): { any }
	if not owner or not Workspace:GetAttribute("PvPZone") or not proxies[owner] then
		return EMPTY -- 나도 PvP 할 수 있는 상태(하드 던전 판 중·균열 밖)여야 한다
	end
	local list = {}
	for p, rec in proxies do
		if p ~= owner and not PartyService.sameParty(owner, p) then
			table.insert(list, rec)
		end
	end
	return list
end

---------------------------------------------------------------- 교전·피해
local engage: { [string]: { first: Player, t: number } } = {} -- 두 사람 사이 교전(먼저 때린 사람)
local lastHit: { [Player]: { by: Player, t: number } } = {}

local function pairKey(a: Player, b: Player): string
	local x, y = a.UserId, b.UserId
	return if x < y then x .. ":" .. y else y .. ":" .. x
end

local function noteHit(attacker: Player, target: Player)
	local k = pairKey(attacker, target)
	local e = engage[k]
	local t = os.clock()
	if not e or t - e.t > Pvp.AGGRO_WINDOW then
		engage[k] = { first = attacker, t = t }
	else
		e.t = t
	end
	lastHit[target] = { by = attacker, t = t }
end

-- MonsterService.damage 가 대리(isPlayer)를 맞혔을 때
local function pvpDamage(rec, amount: number, attacker: Player?, crit: boolean?): number?
	local target = rec.player :: Player
	if not attacker or attacker == target or not proxies[target] or PartyService.sameParty(attacker, target) then
		return nil
	end
	local basic = CombatService.isBasicHit and CombatService.isBasicHit(attacker)
	amount *= (if basic then Pvp.BASIC_MULT else Pvp.SKILL_MULT) * Pvp.SCALE
	amount = math.max(1, math.floor(amount + 0.5))
	noteHit(attacker, target)
	local aroot = attacker.Character and attacker.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	CombatService.damagePlayer(target, amount, if aroot then aroot.Position else nil, { pvp = attacker })
	if MonsterService.onDamaged then
		MonsterService.onDamaged(attacker, rec, amount, crit == true) -- 때린 사람 화면에 피해 숫자
	end
	return amount
end

-- 대리에 걸린 상태 이상 → 진짜 탐험가 상태 이상(제어 절반 · 지속 피해 70%)
local function pvpStatus(rec, kind: string, a: number?, b: number?)
	local p = rec.player :: Player
	if not CombatService.applyPlayerStatus then
		return
	end
	local cc = Pvp.CC_MULT
	if kind == "slow" then
		CombatService.applyPlayerStatus(p, { slow = { mult = a or 0.7, dur = (b or 1) * cc } })
	elseif kind == "root" or kind == "stun" or kind == "freeze" or kind == "fear" then
		CombatService.applyPlayerStatus(p, { root = (a or 1) * cc })
	elseif kind == "poison" or kind == "burn" then
		CombatService.applyPlayerStatus(p, { poison = { dps = (a or 0) * Pvp.DOT_MULT * Pvp.SCALE, dur = b or 3 } })
	elseif kind == "bleed" then
		CombatService.applyPlayerStatus(p, { bleed = { dps = (a or 0) * Pvp.DOT_MULT * Pvp.SCALE, dur = b or 3 } })
	end
end
PvPService.status = pvpStatus

---------------------------------------------------------------- 낙인·악명·현상금
local infoStore, rankStore = nil, nil
pcall(function()
	rankStore = DataStoreService:GetOrderedDataStore(StoreName("Looters_v1"))
	infoStore = DataStoreService:GetDataStore(StoreName("LooterInfo_v1"))
end)

local function pkOf(d)
	d.pk = d.pk or { mark = false, notoriety = 0, bounty = 0 }
	return d.pk
end

local function syncAttrs(player: Player)
	local d = PlayerData.get(player)
	if not d then
		return
	end
	local pk = pkOf(d)
	player:SetAttribute("Looter", if pk.mark then true else nil)
	player:SetAttribute("Notoriety", if pk.mark then pk.notoriety else nil)
	player:SetAttribute("Bounty", if pk.mark then pk.bounty else nil)
end

local function publish(player: Player)
	local d = PlayerData.get(player)
	if not d then
		return
	end
	local pk = pkOf(d)
	task.spawn(function()
		if rankStore then
			if pk.mark and pk.notoriety > 0 then
				pcall(rankStore.SetAsync, rankStore, tostring(player.UserId), pk.notoriety)
			else
				pcall(rankStore.RemoveAsync, rankStore, tostring(player.UserId))
			end
		end
		if infoStore then
			pcall(infoStore.SetAsync, infoStore, tostring(player.UserId), { name = player.DisplayName, user = player.Name, notoriety = pk.notoriety, bounty = pk.bounty, mark = pk.mark, t = os.time() })
		end
	end)
end

local downedBy: { [Player]: Player } = {} -- 쓰러뜨린 사람(실제로 죽으면 처치로 셈)

local function onDown(victim: Player)
	local lh = lastHit[victim]
	lastHit[victim] = nil
	if not lh or os.clock() - lh.t > Pvp.KILL_CREDIT or not lh.by.Parent or not Workspace:GetAttribute("PvPZone") then
		return
	end
	local killer = lh.by
	local vd, kd = PlayerData.get(victim), PlayerData.get(killer)
	if not vd or not kd then
		return
	end
	downedBy[victim] = killer
	local vpk, kpk = pkOf(vd), pkOf(kd)
	if vpk.mark then
		-- 약탈자를 잡았다: 현상수배소가 현상금을 준다(낙인·악명은 그대로)
		local bounty = vpk.bounty or 0
		if bounty > 0 then
			PlayerData.update(killer, function(d)
				d.gold += bounty
			end)
			PlayerData.update(victim, function(d)
				pkOf(d).bounty = 0
			end)
			notify(killer, string.format("약탈자 %s를 잡았다 · 현상금 +%s G", victim.DisplayName, comma(bounty)), "reward")
			notify(victim, "현상금 사냥꾼에게 잡혔다 · 현상금이 0이 됐다", "warn")
			syncAttrs(victim)
			publish(victim)
			AchievementService.unlock(killer, "firstBounty")
		end
		return
	end
	local e = engage[pairKey(killer, victim)]
	if e and e.first == victim then
		return -- 정당방위: 먼저 맞고 반격해서 쓰러뜨림 → 낙인 없음
	end
	local first = not kpk.mark
	PlayerData.update(killer, function(d)
		local pk = pkOf(d)
		pk.mark = true
		pk.notoriety = (pk.notoriety or 0) + 1
		pk.bounty = (pk.bounty or 0) + Pvp.BOUNTY_PER_KILL
	end)
	syncAttrs(killer)
	publish(killer)
	if first then
		notify(killer, "약탈자 낙인이 찍혔다 · 현상수배소에서 돈을 내야 풀린다", "warn")
	else
		notify(killer, string.format("악명 %d · 현상금 %s G", kpk.notoriety, comma(kpk.bounty)), "warn")
	end
end

local function creditKill(killer: Player)
	if not killer.Parent or not PlayerData.get(killer) then
		return
	end
	local kills = 0
	PlayerData.update(killer, function(d)
		local pk = pkOf(d)
		pk.kills = (pk.kills or 0) + 1
		kills = pk.kills
	end)
	AchievementService.unlock(killer, "firstPK")
	if kills >= 10 then
		AchievementService.unlock(killer, "pk10")
	end
end

-- 실제로 죽었다: 쓰러뜨린 사람에게 처치 1회(바로 사망하는 곳은 쓰러짐 없이 오므로 여기서 낙인·현상금부터)
local function onDeath(victim: Player)
	if not downedBy[victim] then
		onDown(victim)
	end
	local killer = downedBy[victim]
	downedBy[victim] = nil
	if killer and killer ~= victim then
		creditKill(killer)
	end
end

-- 일으켜 세워졌다: 처치 아님
local function onRevive(victim: Player)
	downedBy[victim] = nil
end

function PvPService.devKill(killer: Player, n: number) -- 시험(/pkkill): 플레이어를 n명 처치한 걸로
	for _ = 1, math.clamp(n, 1, 20) do
		creditKill(killer)
	end
end

-- 현상수배소: 낙인 풀기(10만 + 악명 × 5만)
function PvPService.clearMark(player: Player): boolean
	local d = PlayerData.get(player)
	if not d then
		return false
	end
	local pk = pkOf(d)
	if not pk.mark then
		notify(player, "낙인이 없다")
		return false
	end
	local cost = Pvp.clearCost(pk.notoriety)
	if d.gold < cost then
		notify(player, string.format("골드가 모자라다 (%s G 필요)", comma(cost)), "warn")
		return false
	end
	PlayerData.update(player, function(data)
		data.gold -= cost
		data.pk = { mark = false, notoriety = 0, bounty = 0 }
	end)
	syncAttrs(player)
	publish(player)
	notify(player, string.format("낙인을 지웠다 · −%s G", comma(cost)), "reward")
	task.spawn(PlayerData.save, player)
	return true
end

---------------------------------------------------------------- 순위(모든 서버)
local board = { list = {}, at = 0 }
local nameCache: { [number]: string } = {}

local function refreshBoard()
	if not rankStore then
		return
	end
	local ok, pages = pcall(rankStore.GetSortedAsync, rankStore, false, 20)
	if not ok or not pages then
		return
	end
	local list = {}
	for _, e in pages:GetCurrentPage() do
		local uid = tonumber(e.key)
		local here = uid and Players:GetPlayerByUserId(uid)
		if here and not here:GetAttribute("Looter") then
			uid = nil -- 이 서버에서 방금 낙인을 푼 사람: 저장소 삭제가 늦게 반영돼도 바로 뺀다
		end
		if uid and e.value > 0 then
			local info = nil
			if infoStore then
				local ok2, v = pcall(infoStore.GetAsync, infoStore, e.key)
				info = ok2 and v or nil
			end
			local name = (type(info) == "table" and info.name) or nameCache[uid]
			if not name then
				local ok3, n = pcall(Players.GetNameFromUserIdAsync, Players, uid)
				name = ok3 and n or ("#" .. uid)
				nameCache[uid] = name
			end
			table.insert(list, { rank = #list + 1, id = uid, name = name, notoriety = e.value, bounty = type(info) == "table" and info.bounty or 0 })
		end
	end
	board.list, board.at = list, os.time()
	-- 지금 이 서버에 있는 상위 약탈자: 이름 앞 「악명 n위」
	local rankOf = {}
	for _, e in list do
		if e.rank <= Pvp.TOP_NAMED then
			rankOf[e.id] = e.rank
		end
	end
	for _, p in Players:GetPlayers() do
		local r = if p:GetAttribute("Looter") then rankOf[p.UserId] else nil
		if p:GetAttribute("LooterRank") ~= r then
			p:SetAttribute("LooterRank", r)
		end
	end
end

function PvPService.board()
	return board.list
end

-- 개발용(/looter n): 실제 낙인과 같은 길로 저장·순위 반영(Studio 확인용)
function PvPService.devMark(player: Player, n: number)
	PlayerData.update(player, function(d)
		d.pk = { mark = n > 0, notoriety = n, bounty = n * Pvp.BOUNTY_PER_KILL }
	end)
	syncAttrs(player)
	publish(player)
	task.delay(3, refreshBoard)
end

-- 현상수배소 창(12-11 시안 B 포스터): 수배 순위 + 내 상태
local lastOpen: { [Player]: number } = {}
local function sendBounty(player: Player)
	local d = PlayerData.get(player)
	local pk = d and pkOf(d) or { mark = false, notoriety = 0, bounty = 0 }
	Remotes.BountySync:FireClient(player, {
		list = board.list,
		me = { mark = pk.mark, notoriety = pk.notoriety or 0, bounty = pk.bounty or 0, cost = Pvp.clearCost(pk.notoriety or 0), rank = player:GetAttribute("LooterRank") },
	})
end

local function bountyAction(player: Player, action: any)
	if action == "open" then
		local t = os.clock()
		if t - (lastOpen[player] or -1e9) > 20 and os.time() - board.at > 60 then
			lastOpen[player] = t
			task.spawn(function()
				refreshBoard()
				sendBounty(player)
			end)
		end
		sendBounty(player)
	elseif action == "clear" then
		if PvPService.clearMark(player) then
			local kept = {}
			for _, e in board.list do
				if e.id ~= player.UserId then
					e.rank = #kept + 1
					table.insert(kept, e)
				end
			end
			board.list = kept
		end
		task.spawn(function()
			refreshBoard()
			sendBounty(player)
		end)
		sendBounty(player)
	end
end

---------------------------------------------------------------- 시작
function PvPService.start(combatService, monsterService)
	CombatService = combatService
	MonsterService = monsterService
	CombatService.pvpTargets = PvPService.targets
	CombatService.pvpStatus = pvpStatus
	MonsterService.pvpDamage = pvpDamage
	table.insert(DungeonRun.downListeners, onDown)
	table.insert(DungeonRun.deathListeners, onDeath)
	table.insert(DungeonRun.reviveListeners, onRevive)
	Remotes.BountyAction.OnServerEvent:Connect(bountyAction)
	-- 현상수배소 앞 알림판 = 수배 게시판(카일 블랙번과 같은 창)
	task.spawn(function()
		local plaza = Workspace:WaitForChild("Plaza", 30)
		local props = plaza and plaza:WaitForChild("Props", 30)
		local office = plaza and plaza:FindFirstChild("현상수배소")
		if not props or not office then
			return
		end
		local best, bestD = nil, 60
		for _, m in props:GetChildren() do
			if m.Name == "noticeboard" and (m:IsA("Model") or m:IsA("BasePart")) then
				local d = (m:GetPivot().Position - office:GetPivot().Position).Magnitude
				if d < bestD then
					best, bestD = m, d
				end
			end
		end
		local part = best and (if best:IsA("BasePart") then best else best.PrimaryPart or best:FindFirstChildWhichIsA("BasePart", true))
		if part then
			local prompt = Instance.new("ProximityPrompt")
			prompt.Name = "WantedPrompt"
			prompt.ActionText = "보기"
			prompt.ObjectText = "수배 게시판"
			prompt.HoldDuration = 0
			prompt.MaxActivationDistance = 10
			prompt.RequiresLineOfSight = false
			prompt:SetAttribute("WantedBoard", true)
			prompt.Parent = part
		end
	end)
	PlayerData.onLoaded(function(player)
		syncAttrs(player)
	end)
	Players.PlayerRemoving:Connect(function(p)
		lastOpen[p] = nil
		proxies[p] = nil
		lastHit[p] = nil
		downedBy[p] = nil
		for k, e in engage do
			if e.first == p then
				engage[k] = nil
			end
		end
	end)
	task.spawn(function()
		while true do
			task.wait(0.2)
			refresh()
		end
	end)
	task.spawn(function()
		task.wait(5)
		while true do
			refreshBoard()
			task.wait(120)
		end
	end)
end

return PvPService
