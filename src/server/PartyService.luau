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
local MemoryStoreService = game:GetService("MemoryStoreService")

local Remotes = require(ReplicatedStorage.Shared.Remotes)
local PartyBoard = require(ReplicatedStorage.Shared.Config.PartyBoard)
local StoreName = require(script.Parent.StoreName) -- 스튜디오는 저장소를 따로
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
	if PartyService.boardChanged then
		task.defer(PartyService.boardChanged) -- 모집 인원 숫자도 바뀐다
	end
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

---------------------------------------------------------------- 광장 파티 모집 게시판(12-11 시안 A)
--   12-23 사용자: 마을 서버가 달라도 공용 → 글은 올린 마을이 갖고, 요약을 메모리 저장소(PartyBoard_v1)에 적어 모든 마을이 같이 본다
--   다른 마을 글에 참가하면 파티장이 있는 마을로 옮겨 가서(ServerService.toPartyTown) 도착한 서버가 다시 확인하고 파티에 넣는다
local posts: { [number]: { goal: number, min: number, max: number, t: number } } = {} -- 올린 사람 userId → 글
local BOARD_TTL = 120 -- 글 요약이 살아 있는 시간(초) — 올린 마을이 40초마다 새로 적는다(서버가 갑자기 닫혀도 저절로 사라짐)
local BOARD_REFRESH = 40
local BOARD_CACHE = 5
PartyService.boardShared = true -- 비공개 서버·던전 서버는 ServerService 가 끈다(남이 옮겨 올 수 없음)
PartyService.goTown = nil :: ((Player, string, number) -> ())? -- ServerService 가 넣는다(마을 JobId, 파티장 userId)
local boardMap = nil
pcall(function()
	boardMap = MemoryStoreService:GetSortedMap(StoreName("PartyBoard_v1"))
end)
local remote: { any } = {} -- 다른 마을 글(잠깐 기억)
local remoteAt = -math.huge
local boardDirty = false

local function localBoard()
	local list = {}
	local t = os.clock()
	for uid, post in posts do
		local p = plr(uid)
		local party = p and PartyService.partyOf(p)
		local n = if party then #party.members else 1
		if not p or t - post.t > PartyBoard.LIFE or n >= PartyService.MAX or (party and party.leader ~= uid) then
			posts[uid] = nil
		else
			table.insert(list, {
				leader = uid, name = p.DisplayName, level = p:GetAttribute("Level") or 1, job = p:GetAttribute("Job") or "",
				goal = post.goal, min = post.min, max = post.max, n = n, cap = PartyService.MAX,
			})
		end
	end
	return list
end

local function boardList()
	local list = localBoard()
	for _, e in remote do
		if not plr(e.leader) then -- 그새 이 마을로 온 사람의 옛 글은 뺀다
			table.insert(list, e)
		end
	end
	table.sort(list, function(a, b)
		if a.goal ~= b.goal then
			return a.goal < b.goal
		end
		return (a.far and 1 or 0) < (b.far and 1 or 0) -- 같은 목표면 이 마을 글 먼저
	end)
	return list
end

local function validEntry(v: any): boolean
	return type(v) == "table" and type(v.leader) == "number" and type(v.srv) == "string" and type(v.name) == "string"
		and PartyBoard.GOALS[v.goal] ~= nil and type(v.min) == "number" and type(v.max) == "number" and type(v.n) == "number"
end

local function toFar(v: any)
	return { leader = v.leader, name = v.name, level = v.level or 1, job = v.job or "", goal = v.goal, min = v.min, max = v.max, n = v.n, cap = PartyService.MAX, srv = v.srv, far = true }
end

local function fetchRemote()
	if not boardMap or not PartyService.boardShared or os.clock() - remoteAt < BOARD_CACHE then
		return
	end
	remoteAt = os.clock()
	local ok, items = pcall(boardMap.GetRangeAsync, boardMap, Enum.SortDirection.Ascending, 100)
	if not ok or not items then
		return
	end
	local list = {}
	for _, it in items do
		if validEntry(it.value) and it.value.srv ~= game.JobId then
			table.insert(list, toFar(it.value))
		end
	end
	remote = list
end

-- 이 마을 글을 메모리 저장소에 적는다(한 줄로 차례차례 → 올리자마자 내려도 순서가 안 꼬인다)
local function pushLoop()
	local written: { [string]: boolean } = {}
	local last = 0
	while true do
		task.wait(1)
		if boardMap and PartyService.boardShared and (boardDirty or os.clock() - last > BOARD_REFRESH) then
			boardDirty = false
			last = os.clock()
			local now = {}
			for _, e in localBoard() do
				local key = tostring(e.leader)
				now[key] = true
				e.srv = game.JobId
				pcall(boardMap.SetAsync, boardMap, key, e, BOARD_TTL)
			end
			for key in written do
				if not now[key] then
					-- 그새 다른 마을에서 새로 올린 글이면 건드리지 않는다
					pcall(boardMap.UpdateAsync, boardMap, key, function(v)
						if type(v) == "table" and v.srv == game.JobId then
							v.goal = 0 -- 내린 글(목록에서 빠짐)
							return v
						end
						return nil
					end, 1)
				end
			end
			written = now
		end
	end
end

local function boardBroadcast()
	boardDirty = true
	Remotes.BoardSync:FireAllClients(boardList())
end
PartyService.boardChanged = boardBroadcast

-- 이 마을 글에 참가(다른 마을에서 옮겨 온 사람도 여기서 다시 확인한다)
local function joinHere(player: Player, leaderId: number)
	local post = posts[leaderId]
	local leader = plr(leaderId)
	if not post or not leader then
		notify(player, "그 모집 글은 이미 내려갔다", "warn")
		return
	end
	local lv = player:GetAttribute("Level") or 1
	if lv < post.min or lv > post.max then
		notify(player, string.format("레벨이 맞지 않는다 (%s)", PartyBoard.rangeText(post.min, post.max)), "warn")
		return
	end
	if byUser[player.UserId] then
		notify(player, "이미 파티 중이다 · 먼저 파티에서 나가자", "warn")
		return
	end
	if PartyService.joinDirect(player, leader) then
		boardBroadcast()
	end
end

-- 다른 마을 글에 참가: 아직 살아 있는 글인지 바로 확인하고 그 마을로 옮긴다
local function joinFar(player: Player, leaderId: number)
	local ok, v = false, nil
	if boardMap and PartyService.boardShared then
		ok, v = pcall(boardMap.GetAsync, boardMap, tostring(leaderId))
	end
	if not ok or not validEntry(v) or v.srv == game.JobId then
		notify(player, "그 모집 글은 이미 내려갔다", "warn")
		return
	end
	local lv = player:GetAttribute("Level") or 1
	if lv < v.min or lv > v.max then
		notify(player, string.format("레벨이 맞지 않는다 (%s)", PartyBoard.rangeText(v.min, v.max)), "warn")
	elseif byUser[player.UserId] then
		notify(player, "이미 파티 중이다 · 먼저 파티에서 나가자", "warn")
	elseif v.n >= PartyService.MAX then
		notify(player, "모집이 다 찼다", "warn")
	elseif PartyService.goTown then
		PartyService.goTown(player, v.srv, leaderId)
	end
end

-- 다른 마을에서 모집 글을 보고 옮겨 온 사람(ServerService.onArrive) — 데이터가 준비되면 파티에 넣는다
function PartyService.arriveJoin(player: Player, leaderId: number)
	local t0 = os.clock()
	while player.Parent and not (PlayerData.get(player) and player:GetAttribute("Level")) and os.clock() - t0 < 60 do
		task.wait(0.5)
	end
	if player.Parent then
		joinHere(player, leaderId)
	end
end

local function boardAction(player: Player, action: any, a: any, b: any)
	if action == "list" then
		fetchRemote()
		Remotes.BoardSync:FireClient(player, boardList())
	elseif action == "post" then
		local goal, range = tonumber(a), tonumber(b)
		if not goal or not PartyBoard.GOALS[goal] or not range or not PartyBoard.RANGES[range] then
			return
		end
		local party = PartyService.partyOf(player)
		if party and party.leader ~= player.UserId then
			notify(player, "파티장만 모집 글을 올릴 수 있다", "warn")
			return
		end
		if party and #party.members >= PartyService.MAX then
			notify(player, "파티가 이미 가득 찼다", "warn")
			return
		end
		local minLv, maxLv = PartyBoard.bounds(range, player:GetAttribute("Level") or 1)
		posts[player.UserId] = { goal = goal, min = minLv, max = maxLv, t = os.clock() }
		notify(player, "모집 글을 올렸다 · 「" .. PartyBoard.GOALS[goal] .. "」", "reward")
		boardBroadcast()
	elseif action == "remove" then
		if posts[player.UserId] then
			posts[player.UserId] = nil
			boardBroadcast()
		end
	elseif action == "join" then
		local leaderId = tonumber(a)
		if not leaderId then
			return
		elseif posts[leaderId] or plr(leaderId) then
			joinHere(player, leaderId)
		else
			joinFar(player, leaderId)
		end
	end
end

---------------------------------------------------------------- 시작
function PartyService.start()
	Remotes.BoardAction.OnServerEvent:Connect(boardAction)
	task.spawn(pushLoop)
	-- 광장 한가운데 쪽 알림판(noticeboard)을 파티 모집 게시판으로 — 현상수배소 앞 것은 수배 게시판(PvPService)
	task.spawn(function()
		local plaza = workspace:WaitForChild("Plaza", 30)
		local props = plaza and plaza:WaitForChild("Props", 30)
		local office = plaza and plaza:FindFirstChild("현상수배소")
		if not props then
			return
		end
		local best, bestD = nil, math.huge
		for _, m in props:GetChildren() do
			if m.Name == "noticeboard" and (m:IsA("Model") or m:IsA("BasePart")) then -- 알림판은 메시 한 덩어리(MeshPart)
				local d = m:GetPivot().Position.Magnitude -- 광장 가운데(0,0)에서 가까운 것
				if office then
					local fromOffice = (m:GetPivot().Position - office:GetPivot().Position).Magnitude
					if fromOffice < 60 then
						d = math.huge -- 현상수배소 앞 것은 빼고
					end
				end
				if d < bestD then
					best, bestD = m, d
				end
			end
		end
		local part = best and (if best:IsA("BasePart") then best else best.PrimaryPart or best:FindFirstChildWhichIsA("BasePart", true))
		if not part then
			return
		end
		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = "PartyBoardPrompt"
		prompt.ActionText = "보기"
		prompt.ObjectText = "파티 모집 게시판"
		prompt.HoldDuration = 0
		prompt.MaxActivationDistance = 10
		prompt.RequiresLineOfSight = false
		prompt:SetAttribute("PartyBoard", true)
		prompt.Parent = part
	end)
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
		if posts[p.UserId] then
			posts[p.UserId] = nil
			task.defer(boardBroadcast)
		end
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
