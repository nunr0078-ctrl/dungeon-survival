-- 던전 매칭(12-23 피드백 3차 사용자 「열린지 10분 안된 서버가 아니라 서버 땅 시작할때 다 들어가야한다 · 사람 부족하면 최대 5초까지 기다렸다 매칭 ·
--   앞에 발판을 만들어 올라가면 랜덤매칭이나 파티원 목록, 하드·일반 던전을 보여 주고, 시작하면 들어가지게」)
--   · 포탈 앞 발판(Plaza.MatchPad)에 올라서면 클라이언트가 매칭 창을 띄운다(플레이어 속성 OnPad)
--   · 랜덤 매칭: 모든 마을에서 5초 동안 모인 사람이 **새로 연 던전 하나에 동시에** 들어간다. 40명이 차면 바로
--       MemoryStore 정렬 맵에 「지금 모으는 던전」(접속 코드 → 모드·인원·문 닫는 시각)을 적고, 다른 마을은 그 줄을 찾아 합류한다
--       문이 닫히면 그 코드는 아무도 다시 안 쓴다 → 열려 있는 던전에 나중에 끼어드는 일이 없다. 마지막 사람이 나가면 로블록스가 그 서버를 닫는다
--   · 우리끼리: 파티(혼자면 혼자)만 새 던전으로
--   · 발판에서 내려오면 취소
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MemoryStoreService = game:GetService("MemoryStoreService")
local Workspace = game:GetService("Workspace")

local Hard = require(ReplicatedStorage.Shared.Config.Hard)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local PlayerData = require(script.Parent.PlayerData)
local PartyService = require(script.Parent.PartyService)
local ServerService = require(script.Parent.ServerService)
local StoreName = require(script.Parent.StoreName)

local MatchService = {}
MatchService.WAIT = 5 -- 랜덤 매칭: 사람이 모자라면 최대 이만큼 기다린다(초)
MatchService.PARTY_WAIT = 1.5 -- 우리끼리: 바로(숫자만 잠깐)
MatchService.RADIUS = 11 -- 발판 반지름(모델에서 다시 잰다)
local ENTRY_TTL = 60 -- 모집 줄이 남아 있는 시간 — 던전 서버가 「몇 명이 오는지」 읽는다
local JOIN_MARGIN = 1.2 -- 닫히기 이만큼 전까지만 다른 마을 모집에 합류

local map = nil
pcall(function()
	map = MemoryStoreService:GetSortedMap(StoreName("DungeonGather_v1"))
end)

local function now(): number
	return Workspace:GetServerTimeNow()
end

local function notify(player: Player, text: string, kind: string?)
	Remotes.Notify:FireClient(player, text, kind)
end

type Gather = { mode: string, how: string, members: { Player }, close: number, code: string?, posted: number, n: number, sent: boolean?, alone: boolean? }
local open: { [string]: Gather } = {} -- 이 마을에서 지금 모으는 랜덤 매칭(모드마다 하나)
local gatherOf: { [Player]: Gather } = {}

---------------------------------------------------------------- 들어갈 수 있나
-- 못 들어가면 까닭
function MatchService.blocked(player: Player, mode: string): string?
	if (player:GetAttribute("Job") or "") == "" then
		return "길드에서 직업부터 얻어야 던전에 들어갈 수 있다"
	end
	local d = PlayerData.get(player)
	if not d then
		return "아직 불러오는 중이다"
	end
	if next(d.skills or {}) == nil then
		return "스킬을 하나는 익혀야 던전에 들어갈 수 있다"
	end
	if mode == "hard" then
		local ok, lv, clears = Hard.eligible(d)
		if not ok then
			return string.format("하드 던전은 아직 잠겨 있다 · 레벨 %d/%d · 10층 클리어 %d/%d회", lv, Hard.REQ_LEVEL, clears, Hard.REQ_CLEARS)
		end
	end
	return nil
end

---------------------------------------------------------------- 화면에 알리기
local function sync(g: Gather)
	local ids = {}
	for _, p in g.members do
		table.insert(ids, p.UserId)
	end
	for _, p in g.members do
		Remotes.MatchSync:FireClient(p, { state = "wait", mode = g.mode, how = g.how, close = g.close, n = math.max(g.n, #g.members), max = ServerService.DUNGEON_MAX, ids = ids })
	end
end

local function idle(p: Player)
	Remotes.MatchSync:FireClient(p, { state = "idle" })
end

---------------------------------------------------------------- 다른 마을과 나누는 모집 줄
local function call(fn, ...): (boolean, any)
	if not map then
		return false, nil
	end
	return pcall(fn, map, ...)
end

-- 모집 줄에 want 명 더하기(닫혔거나 넘치면 false)
local function addTo(code: string, want: number): any
	local ok, v = call(map.UpdateAsync, code, function(v, sort)
		if type(v) ~= "table" or v.done or (v.n or 0) + want > ServerService.DUNGEON_MAX then
			return nil
		end
		v.n = math.max(0, (v.n or 0) + want)
		return v, sort
	end, ENTRY_TTL)
	return if ok then v else nil
end

-- 지금 다른 마을이 모으고 있는 모집(같은 모드 · 자리 있음 · 아직 안 닫힘). 여럿이면 먼저 닫히는 곳
local function findOther(mode: string, need: number, skip: string?): (string?, number?)
	local ok, items = call(map.GetRangeAsync, Enum.SortDirection.Descending, 40)
	if not ok or not items then
		return nil
	end
	local best, bestClose = nil, math.huge
	local t = now()
	for _, it in items do
		local v = it.value
		if type(v) == "table" and it.key ~= skip and v.mode == mode and not v.done and (v.n or 0) + need <= ServerService.DUNGEON_MAX
			and type(v.close) == "number" and v.close - t > JOIN_MARGIN and v.close - t <= MatchService.WAIT + 1 and v.close < bestClose then
			best, bestClose = it.key, v.close
		end
	end
	return best, bestClose
end

local function follow(g: Gather, code: string, close: number): boolean
	local count = #g.members
	local v = addTo(code, count)
	if not v then
		return false
	end
	g.code, g.close, g.posted, g.n = code, close, count, v.n
	return true
end

---------------------------------------------------------------- 모으기
local function finish(g: Gather)
	g.sent = true
	if open[g.mode] == g then
		open[g.mode] = nil
	end
	local list = {}
	for _, p in g.members do
		if p.Parent then
			table.insert(list, p)
		end
	end
	for _, p in list do
		gatherOf[p] = nil
	end
	if #list == 0 then
		return
	end
	if not ServerService.sendGroup(list, g.mode, g.code, math.max(g.n, #list)) then
		for _, p in list do
			idle(p)
		end
	end
end

local function run(g: Gather)
	local town = ServerService.role() == "town"
	if town and g.how == "random" and map then
		local code, close = findOther(g.mode, #g.members)
		if not (code and follow(g, code, close :: number)) then
			local c = ServerService.reserve()
			g.code = c
			if c then
				g.posted = #g.members
				call(map.SetAsync, c, { mode = g.mode, n = g.posted, close = g.close }, ENTRY_TTL, g.close)
				-- 두 마을이 같은 순간에 따로 열었으면 먼저 닫히는 쪽으로 합친다(내 줄에 아직 아무도 안 붙었을 때만)
				task.delay(0.8, function()
					if g.sent or #g.members == 0 then
						return
					end
					local other, oclose = findOther(g.mode, #g.members, c)
					if not other or (oclose :: number) > g.close or ((oclose :: number) == g.close and other > c) then
						return
					end
					local ok, v = call(map.UpdateAsync, c, function(v, sort)
						if type(v) ~= "table" or (v.n or 0) ~= g.posted then
							return nil
						end
						v.done = true
						return v, sort
					end, ENTRY_TTL)
					if ok and v and not follow(g, other, oclose :: number) then
						call(map.SetAsync, c, { mode = g.mode, n = g.posted, close = g.close }, ENTRY_TTL, g.close) -- 그새 닫혔다 — 내 줄로 계속
					end
				end)
			end
		end
	elseif town then
		g.code = ServerService.reserve()
	end
	sync(g)
	local last = 0
	while now() < g.close and #g.members > 0 do
		task.wait(0.1)
		if os.clock() - last >= 1 then
			last = os.clock()
			if g.how == "random" and g.code and map then
				local delta = #g.members - g.posted
				if delta ~= 0 then
					local v = addTo(g.code, delta)
					if v then
						g.posted += delta
						g.n = v.n
					end
				else
					local ok, v = call(map.GetAsync, g.code)
					if ok and type(v) == "table" and v.n then
						g.n = v.n
					end
				end
			else
				g.n = #g.members
			end
			sync(g)
			if g.n >= ServerService.DUNGEON_MAX then
				break -- 꽉 찼다 — 바로 출발
			end
		end
	end
	if g.how == "random" and g.code and map and #g.members ~= g.posted then
		local delta = #g.members - g.posted
		local v = addTo(g.code, delta)
		if v then
			g.posted += delta
			g.n = v.n
		end
	end
	finish(g)
end

local function leaveGather(p: Player)
	local g = gatherOf[p]
	if not g or g.sent then
		return
	end
	gatherOf[p] = nil
	local i = table.find(g.members, p)
	if i then
		table.remove(g.members, i)
	end
	if #g.members == 0 and open[g.mode] == g then
		open[g.mode] = nil
	end
	if p.Parent then
		idle(p)
	end
	sync(g)
end

---------------------------------------------------------------- 시작
-- 파티장이면 발판 위에 있는 파티원도 함께(못 들어가는 사람은 까닭을 알리고 뺀다)
local function groupFor(player: Player, mode: string): { Player }?
	local party = PartyService.partyOf(player)
	if party and party.leader ~= player.UserId then
		notify(player, "파티장이 시작하면 함께 들어간다", "warn")
		return nil
	end
	local why = MatchService.blocked(player, mode)
	if why then
		notify(player, why, "warn")
		return nil
	end
	local group = { player }
	for _, uid in if party then party.members else {} do
		local p = Players:GetPlayerByUserId(uid)
		if p and p ~= player and p:GetAttribute("OnPad") and not gatherOf[p] and not ServerService.isLeaving(p) then
			local w = MatchService.blocked(p, mode)
			if w then
				notify(player, p.DisplayName .. "님은 함께 못 간다 · " .. w, "warn")
				notify(p, w, "warn")
			else
				table.insert(group, p)
			end
		end
	end
	return group
end

local function start(player: Player, mode: string, how: string)
	if gatherOf[player] or ServerService.isLeaving(player) or not player:GetAttribute("OnPad") then
		return
	end
	local role = ServerService.role()
	if role == "dungeon" then
		return
	end
	if role == "combined" and mode == "hard" and Workspace:GetAttribute("HardServer") ~= true then
		notify(player, "스튜디오에서는 개발자 칸 「하드 서버 켜기」로 시험", "warn")
		return
	end
	local group = groupFor(player, mode)
	if not group then
		return
	end
	local g = if how == "random" then open[mode] else nil
	if g and not g.sent and g.close - now() > 0.4 and g.n + #group <= ServerService.DUNGEON_MAX then
		for _, p in group do
			table.insert(g.members, p)
			gatherOf[p] = g
		end
		g.n += #group
		sync(g)
		return
	end
	local fresh: Gather = {
		mode = mode, how = how, members = group, posted = 0, n = #group,
		close = now() + (if how == "random" then MatchService.WAIT else MatchService.PARTY_WAIT),
	}
	for _, p in group do
		gatherOf[p] = fresh
	end
	if how == "random" then
		open[mode] = fresh
	end
	sync(fresh)
	task.spawn(run, fresh)
end

---------------------------------------------------------------- 발판
local function padLoop()
	local plaza = Workspace:WaitForChild("Plaza", 60)
	local pad = plaza and plaza:WaitForChild("MatchPad", 60)
	if not pad then
		warn("[Match] 발판(Plaza.MatchPad)이 없다")
		return
	end
	local cf, size = (pad :: Model):GetBoundingBox()
	MatchService.RADIUS = pad:GetAttribute("Radius") or math.min(size.X, size.Z) / 2
	local center = cf.Position
	Workspace:SetAttribute("DungeonGate", Vector3.new(center.X, center.Y + size.Y / 2, center.Z)) -- 퀘스트 표식·첫 안내가 가리키는 곳
	Workspace:SetAttribute("MatchPad", center)
	while true do
		task.wait(0.15)
		for _, p in Players:GetPlayers() do
			local root = p.Character and p.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			local on = false
			if root then
				local d = root.Position - center
				-- 올라설 때보다 내려설 때 조금 더 넉넉하게(가장자리에서 깜박이지 않게)
				on = Vector3.new(d.X, 0, d.Z).Magnitude <= MatchService.RADIUS + (if p:GetAttribute("OnPad") then 1 else -0.5) and d.Y > -2 and d.Y < 14
			end
			if on ~= (p:GetAttribute("OnPad") == true) then
				p:SetAttribute("OnPad", on or nil)
				if not on then
					leaveGather(p)
				end
			end
		end
	end
end

function MatchService.start()
	Remotes.MatchAction.OnServerEvent:Connect(function(player, action, mode, how)
		if action == "start" and (mode == "normal" or mode == "hard") and (how == "random" or how == "party") then
			start(player, mode, how)
		elseif action == "cancel" then
			leaveGather(player)
		end
	end)
	Players.PlayerRemoving:Connect(leaveGather)
	task.spawn(padLoop)
end

return MatchService
