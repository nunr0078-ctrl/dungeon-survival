-- 파티 (7단계, 12-11 사용자 확정)
--   · 최대 4명, 솔로 가능. 초대: 다른 플레이어를 살펴보기(가까이서 G) · 파티 창(P) 서버 목록 · 광장 파티 모집 게시판
--   · 파티 창 시안 A(왼쪽 내 파티 · 오른쪽 이 서버 사람), 화면 파티원 체력 시안 A(왼쪽 가운데 카드)
--   · 경험치 「선점」(12-11 사용자): 몬스터(무리면 무리 전체)를 먼저 때린 파티가 차지한다. 그 파티 안에서 관여한 사람
--     (한 대라도 때림, 때린 파티원을 15초 안에 치유·강화)만 경험치 전부. 다른 사람은 때려도 아무것도 없다.
--     선점은 그 파티가 30초 동안 아무도 안 때리면 풀린다(설계)
--   · 원작엔 파티 경험치 분배 규칙이 없음(12-11 조사) → 위 규칙은 사용자 결정
-- 클라이언트에 주는 것: 플레이어 속성 PartyId(같은 파티끼리 같은 값) · PartySync 원격 ({ members = {...}, leader, invite? })
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")

local Remotes = require(ReplicatedStorage.Shared.Remotes)
local PlayerData = require(script.Parent.PlayerData)

local PartyService = {}

PartyService.MAX = 4
PartyService.CLAIM_TIME = 30 -- 선점이 풀리기까지(초, 그 파티가 안 때린 시간)
PartyService.SUPPORT_TIME = 15 -- 치유·강화가 「관여」로 치는 시간(초)
local INVITE_TIME = 30

type Party = { id: string, leader: number, members: { number } }
local parties: { [string]: Party } = {}
local byUser: { [number]: string } = {}
local invites: { [number]: { [number]: { party: string?, t: number } } } = {} -- 받은 사람 → 보낸 사람 → …

local function notify(player: Player, text: string, kind: string?)
	Remotes.Notify:FireClient(player, text, kind)
end

local function plr(userId: number): Player?
	return Players:GetPlayerByUserId(userId)
end

function PartyService.partyOf(player: Player): Party?
	local id = byUser[player.UserId]
	return id and parties[id]
end

-- 선점·경험치용 열쇠: 파티면 파티 id, 아니면 혼자
function PartyService.key(player: Player): string
	return byUser[player.UserId] or ("u" .. player.UserId)
end

function PartyService.sameParty(a: Player, b: Player): boolean
	return a == b or (byUser[a.UserId] ~= nil and byUser[a.UserId] == byUser[b.UserId])
end

---------------------------------------------------------------- 알려 주기
local function memberInfo(userId: number, leader: number)
	local p = plr(userId)
	local d = p and PlayerData.get(p)
	return {
		id = userId,
		name = if p then p.DisplayName else "?",
		level = p and (p:GetAttribute("Level") or (d and d.level)) or 0,
		job = p and p:GetAttribute("Job") or "",
		race = p and p:GetAttribute("Race") or "",
		leader = userId == leader,
		here = p ~= nil,
	}
end

local function syncPlayer(player: Player)
	local party = PartyService.partyOf(player)
	local out = { members = {}, max = PartyService.MAX }
	if party then
		for _, uid in party.members do
			table.insert(out.members, memberInfo(uid, party.leader))
		end
		out.leader = party.leader
	end
	Remotes.PartySync:FireClient(player, out)
end

local function syncParty(party: Party)
	for _, uid in party.members do
		local p = plr(uid)
		if p then
			p:SetAttribute("PartyId", party.id)
			syncPlayer(p)
		end
	end
end

---------------------------------------------------------------- 만들기·들어가기·나가기
local function create(leader: Player): Party
	local party = { id = HttpService:GenerateGUID(false), leader = leader.UserId, members = { leader.UserId } }
	parties[party.id] = party
	byUser[leader.UserId] = party.id
	return party
end

local function removeMember(userId: number, why: string?)
	local id = byUser[userId]
	local party = id and parties[id]
	byUser[userId] = nil
	local p = plr(userId)
	if p then
		p:SetAttribute("PartyId", nil)
		syncPlayer(p)
	end
	if not party then
		return
	end
	local i = table.find(party.members, userId)
	if i then
		table.remove(party.members, i)
	end
	local name = if p then p.DisplayName else "파티원"
	if #party.members <= 1 then
		-- 혼자 남으면 파티를 푼다
		for _, uid in party.members do
			byUser[uid] = nil
			local q = plr(uid)
			if q then
				q:SetAttribute("PartyId", nil)
				notify(q, string.format("%s님이 %s · 파티가 해산됐다", name, why or "나갔다"))
				syncPlayer(q)
			end
		end
		parties[party.id] = nil
		return
	end
	if party.leader == userId then
		party.leader = party.members[1]
	end
	for _, uid in party.members do
		local q = plr(uid)
		if q then
			notify(q, string.format("%s님이 파티에서 %s", name, why or "나갔다"))
		end
	end
	syncParty(party)
end

function PartyService.leave(player: Player)
	removeMember(player.UserId, "나갔다")
end

---------------------------------------------------------------- 초대
local function invite(from: Player, targetId: any)
	if type(targetId) ~= "number" then
		return
	end
	local target = plr(targetId)
	if not target or target == from then
		return
	end
	local party = PartyService.partyOf(from)
	if party and party.leader ~= from.UserId then
		notify(from, "파티장만 초대할 수 있다", "warn")
		return
	end
	if party and #party.members >= PartyService.MAX then
		notify(from, "파티가 가득 찼다(4명)", "warn")
		return
	end
	if byUser[target.UserId] then
		notify(from, target.DisplayName .. "님은 이미 파티 중이다", "warn")
		return
	end
	invites[target.UserId] = invites[target.UserId] or {}
	local prev = invites[target.UserId][from.UserId]
	if prev and os.clock() - prev.t < 5 then
		return -- 연타 막기
	end
	invites[target.UserId][from.UserId] = { party = party and party.id, t = os.clock() }
	Remotes.PartySync:FireClient(target, { invite = { from = from.UserId, name = from.DisplayName, level = from:GetAttribute("Level") or 1, job = from:GetAttribute("Job") or "", time = INVITE_TIME } })
	notify(from, target.DisplayName .. "님에게 파티 초대를 보냈다")
end

local function accept(player: Player, fromId: any)
	local list = invites[player.UserId]
	local inv = list and type(fromId) == "number" and list[fromId]
	if not inv or os.clock() - inv.t > INVITE_TIME then
		notify(player, "초대가 만료됐다", "warn")
		return
	end
	list[fromId] = nil
	if byUser[player.UserId] then
		notify(player, "이미 파티 중이다", "warn")
		return
	end
	local from = plr(fromId)
	if not from then
		notify(player, "초대한 사람이 서버를 떠났다", "warn")
		return
	end
	local party = PartyService.partyOf(from)
	if party and party.leader ~= from.UserId then
		notify(player, "초대한 사람이 이제 파티장이 아니다", "warn")
		return
	end
	party = party or create(from)
	if #party.members >= PartyService.MAX then
		notify(player, "파티가 가득 찼다", "warn")
		return
	end
	table.insert(party.members, player.UserId)
	byUser[player.UserId] = party.id
	for _, uid in party.members do
		local q = plr(uid)
		if q then
			notify(q, player.DisplayName .. "님이 파티에 들어왔다", "reward")
		end
	end
	syncParty(party)
end

local function decline(player: Player, fromId: any)
	local list = invites[player.UserId]
	if list and type(fromId) == "number" and list[fromId] then
		list[fromId] = nil
		local from = plr(fromId)
		if from then
			notify(from, player.DisplayName .. "님이 초대를 거절했다")
		end
	end
end

-- 게시판 모집 글에 참가(초대 없이 바로) — 글을 올린 사람이 파티장이어야 한다
function PartyService.joinDirect(player: Player, leader: Player): boolean
	if byUser[player.UserId] or player == leader then
		return false
	end
	local party = PartyService.partyOf(leader)
	if party and party.leader ~= leader.UserId then
		return false
	end
	party = party or create(leader)
	if #party.members >= PartyService.MAX then
		notify(player, "모집이 다 찼다", "warn")
		return false
	end
	table.insert(party.members, player.UserId)
	byUser[player.UserId] = party.id
	for _, uid in party.members do
		local q = plr(uid)
		if q then
			notify(q, player.DisplayName .. "님이 파티에 들어왔다", "reward")
		end
	end
	syncParty(party)
	return true
end

---------------------------------------------------------------- 서버를 옮길 때(마을 ↔ 던전, 12-11)
-- 파티는 서버마다 따로 기억한다. 옮겨 갈 때 파티를 텔레포트 데이터에 실어 보내고, 도착한 서버가 이어 붙인다.
-- 옮겨 간 사람은 원래 서버 파티에 「다른 곳」으로 남는다(70분 지나면 뺀다)
PartyService.isTransferring = nil :: ((Player) -> boolean)? -- ServerService 가 넣는다
local awaySince: { [number]: number } = {}
local AWAY_LIMIT = 70 * 60

function PartyService.export(player: Player)
	local party = PartyService.partyOf(player)
	if not party then
		return nil
	end
	return { id = party.id, leader = party.leader, members = table.clone(party.members) }
end

function PartyService.import(player: Player, data: any)
	if type(data) ~= "table" or type(data.id) ~= "string" or type(data.members) ~= "table" or not table.find(data.members, player.UserId) then
		return
	end
	if byUser[player.UserId] and byUser[player.UserId] ~= data.id then
		return
	end
	local party = parties[data.id]
	if not party then
		local members = {}
		for _, uid in data.members do
			if type(uid) == "number" and #members < PartyService.MAX and not table.find(members, uid) then
				table.insert(members, uid)
			end
		end
		party = { id = data.id, leader = if type(data.leader) == "number" and table.find(members, data.leader) then data.leader else player.UserId, members = members }
		parties[data.id] = party
		for _, uid in members do
			if not byUser[uid] then
				byUser[uid] = party.id
				if uid ~= player.UserId then
					awaySince[uid] = os.clock()
				end
			end
		end
	elseif not table.find(party.members, player.UserId) then
		if #party.members >= PartyService.MAX then
			return
		end
		table.insert(party.members, player.UserId)
	end
	byUser[player.UserId] = party.id
	awaySince[player.UserId] = nil
	syncParty(party)
end

---------------------------------------------------------------- 관여(치유·강화)
local support: { [Player]: { [Player]: number } } = {} -- 받은 사람 → 준 사람 → 시각

-- CombatService 가 스킬 시전 중 「주변 아군」에게 효과를 줄 때 부른다
function PartyService.noteSupport(caster: Player, target: Player)
	if caster == target then
		return
	end
	support[target] = support[target] or {}
	support[target][caster] = os.clock()
end

-- 몬스터 처치 보상을 받을 사람: 선점한 파티의 관여자만
--   damagers = { [Player]: 피해 }, claimKey = 선점 열쇠(없으면 때린 사람 전부)
--   반환: 받는 사람 집합, 받는 사람 중 가장 많이 때린 사람
function PartyService.rewardees(damagers: { [Player]: number }, claimKey: string?): ({ [Player]: number }, Player?)
	local out: { [Player]: number } = {}
	local top, topDmg = nil, 0
	for p, dmg in damagers do
		if p.Parent and dmg > 0 and (claimKey == nil or PartyService.key(p) == claimKey) then
			out[p] = dmg
			if dmg > topDmg then
				top, topDmg = p, dmg
			end
		end
	end
	local now = os.clock()
	for hitter in table.clone(out) do
		for helper, t in support[hitter] or {} do
			if not out[helper] and helper.Parent and now - t <= PartyService.SUPPORT_TIME and PartyService.sameParty(helper, hitter) then
				out[helper] = 0 -- 치유·강화로 관여(피해 0)
			end
		end
	end
	return out, top
end

---------------------------------------------------------------- 시작
function PartyService.start()
	Remotes.PartyAction.OnServerEvent:Connect(function(player: Player, action: any, arg: any)
		if action == "invite" then
			invite(player, arg)
		elseif action == "accept" then
			accept(player, arg)
		elseif action == "decline" then
			decline(player, arg)
		elseif action == "leave" then
			PartyService.leave(player)
		elseif action == "kick" then
			local party = PartyService.partyOf(player)
			if party and party.leader == player.UserId and type(arg) == "number" and arg ~= player.UserId and byUser[arg] == party.id then
				removeMember(arg, "내보내졌다")
			end
		elseif action == "leader" then
			local party = PartyService.partyOf(player)
			if party and party.leader == player.UserId and type(arg) == "number" and byUser[arg] == party.id then
				party.leader = arg
				syncParty(party)
			end
		elseif action == "sync" then
			syncPlayer(player)
		end
	end)
	Players.PlayerRemoving:Connect(function(p)
		invites[p.UserId] = nil
		support[p] = nil
		for _, list in support do
			list[p] = nil
		end
		if byUser[p.UserId] then
			if PartyService.isTransferring and PartyService.isTransferring(p) then
				-- 마을 ↔ 던전 서버로 옮겨 감: 파티에 남겨 두고(다른 곳) 나머지에게만 다시 알린다
				awaySince[p.UserId] = os.clock()
				p:SetAttribute("PartyId", nil)
				local party = PartyService.partyOf(p)
				if party then
					local anyHere = false
					for _, uid in party.members do
						if uid ~= p.UserId and plr(uid) then
							anyHere = true
						end
					end
					if anyHere then
						task.defer(syncParty, party)
					else
						-- 이 서버에 남은 파티원이 없으면 이 서버의 기억은 지운다(옮겨 간 쪽 서버가 이어 간다)
						for _, uid in party.members do
							byUser[uid] = nil
							awaySince[uid] = nil
						end
						parties[party.id] = nil
					end
				end
			else
				removeMember(p.UserId, "떠났다")
			end
		end
	end)
	-- 옮겨 간 뒤 오래(70분) 안 돌아오는 파티원은 뺀다
	task.spawn(function()
		while true do
			task.wait(60)
			local t = os.clock()
			for uid, since in awaySince do
				if t - since > AWAY_LIMIT and not plr(uid) then
					awaySince[uid] = nil
					removeMember(uid, "오래 돌아오지 않았다")
				end
			end
		end
	end)
	-- 파티원 체력(%) — 다른 사람 캐릭터는 멀면 내 화면에 안 받아지므로(스트리밍) 속성으로 알려 준다
	task.spawn(function()
		while true do
			task.wait(0.4)
			for uid in byUser do
				local p = plr(uid)
				local hum = p and p.Character and p.Character:FindFirstChildOfClass("Humanoid")
				if hum then
					local pct = math.floor(math.clamp(hum.Health / math.max(1, hum.MaxHealth), 0, 1) * 100 + 0.5)
					if p:GetAttribute("HpPct") ~= pct then
						p:SetAttribute("HpPct", pct)
					end
				end
			end
		end
	end)
	-- 레벨이 오르면 파티 창 숫자도
	Players.PlayerAdded:Connect(function(p)
		p:GetAttributeChangedSignal("Level"):Connect(function()
			local party = PartyService.partyOf(p)
			if party then
				syncParty(party)
			end
		end)
	end)
end

return PartyService
