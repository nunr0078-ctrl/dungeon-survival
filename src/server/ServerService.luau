-- 마을 서버 / 던전 서버 나누기 (7단계, 12-11 사용자 확정)
--   · 마을 서버(공개 서버): 광장·시설만 쓴다. 포탈 앞 발판에서 매칭이 되면 던전 서버로 옮겨 간다(MatchService)
--   · 던전 서버(예약 서버): 여러 마을 서버에서 온 탐험가가 한 던전에 모인다(원작처럼 낯선 탐험가와 마주침)
--     12-23 피드백 3차: 열려 있는 던전에 끼어들지 않는다 — 매칭이 될 때마다 **새 던전을 열고 모인 사람이 동시에** 들어간다(MatchService 가 모으고 sendGroup 으로 보냄)
--       먼저 도착한 사람은 다 올 때까지(최대 GATE_WAIT 초) 로딩 화면에서 기다렸다가 함께 1층에 선다. 마지막 사람이 나가면 그 서버는 닫히고 다시 안 쓴다
--     하드 던전은 하드 던전 서버(모드 hard)만 따로 — 하드 서버 안은 10층 전부 하드
--   · 판이 끝나면(클리어·기다리기·1시간·쓰러짐) **원래 마을 서버로**(12-11 사용자). 닫혔거나 꽉 찼으면 아무 마을
--   · 스튜디오: 서버 이동이 안 돼서 한 서버가 마을·던전을 다(combined) — 지금까지처럼
-- 서버 사이에 넘기는 것(TeleportData): mode·code(던전 접속 코드)·from(돌아갈 마을 JobId)·party(파티)·summary(결산)·transfer
--   ※ 텔레포트 데이터는 클라이언트가 건드릴 수 있어서 화면 표시·파티 복원에만 쓰고, 보상·권한 판단엔 안 쓴다
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")
local MemoryStoreService = game:GetService("MemoryStoreService")

local Remotes = require(ReplicatedStorage.Shared.Remotes)
local PlayerData = require(script.Parent.PlayerData)
local DungeonRun = require(script.Parent.DungeonRunService)
local PartyService = require(script.Parent.PartyService)
local StoreName = require(script.Parent.StoreName) -- 스튜디오는 저장소를 따로

local ServerService = {}

ServerService.DUNGEON_MAX = 40 -- 던전 서버 하나에 모이는 최대 인원 — 일반·하드 똑같이(12-23 사용자)
-- 마을과 던전은 같은 게임 안의 다른 「장소」(12-23 사용자: 마을 20명 · 던전 40명 — 최대 인원은 장소마다 하나라서 나눔)
--   두 장소에 같은 파일을 퍼블리시한다. 저장 데이터·MemoryStore 는 게임 전체가 같이 쓴다
--   DUNGEON_PLACE 를 0 으로 두면 예전처럼 마을과 같은 장소에 예약 서버를 연다
local TOWN_PLACE = 118303083161025
local DUNGEON_PLACE = 80800208180995
local dungeonPlace = if DUNGEON_PLACE ~= 0 then DUNGEON_PLACE else game.PlaceId
local townPlace = if DUNGEON_PLACE ~= 0 then TOWN_PLACE else game.PlaceId
ServerService.GATE_WAIT = 15 -- 던전에 먼저 도착한 사람이 나머지를 기다리는 최대 시간(초)

---------------------------------------------------------------- 역할
local role: string
if RunService:IsStudio() then
	role = "combined"
elseif game.PlaceId == DUNGEON_PLACE or (game.PrivateServerId ~= "" and game.PrivateServerOwnerId == 0) then
	role = "dungeon"
else
	role = "town"
end
Workspace:SetAttribute("ServerRole", role)

function ServerService.role(): string
	return role
end

local function notify(player: Player, text: string, kind: string?)
	Remotes.Notify:FireClient(player, text, kind)
end

---------------------------------------------------------------- MemoryStore
local towns = nil
pcall(function()
	towns = MemoryStoreService:GetSortedMap(StoreName("TownServers_v1")) -- 열려 있는 마을 서버(JobId → 인원)
end)
local TOWN_TTL = 45 -- 마을 서버가 15초마다 새로 적는다. 마지막 사람이 나가면 바로 지운다

-- 그 마을이 아직 열려 있고 자리가 있나 — 닫힌 마을로 보내면 로블록스 오류 창(711)이 떠서 먼저 확인한다(12-23)
local function townOpen(jobId: string): boolean
	if not towns then
		return false
	end
	local ok, v = pcall(towns.GetAsync, towns, jobId)
	return ok and type(v) == "table" and (v.n or 0) < (v.max or 20)
end

local function noteTown()
	if role ~= "town" or not towns or game.PrivateServerId ~= "" then
		return
	end
	local n = #Players:GetPlayers()
	if n > 0 then
		pcall(towns.SetAsync, towns, game.JobId, { n = n, max = Players.MaxPlayers }, TOWN_TTL)
	else
		pcall(towns.RemoveAsync, towns, game.JobId)
	end
end

-- 새 던전 서버 하나(접속 코드). 스튜디오·실패면 nil
function ServerService.reserve(): string?
	if role ~= "town" then
		return nil
	end
	local ok, code = pcall(TeleportService.ReserveServer, TeleportService, dungeonPlace)
	if not ok then
		warn("[Server] ReserveServer 실패", code)
		return nil
	end
	return code
end

---------------------------------------------------------------- 옮기기
local leaving: { [Player]: boolean } = {}
local retries: { [Player]: number } = {} -- 던전으로 다시 보내 본 횟수
local joinData: { [Player]: any } = {}
local homeTries: { [Player]: number } = {} -- 마을로 돌아가기 다시 해 본 횟수

local function teleportGui(player: Player, to: string)
	Remotes.RunEvent:FireClient(player, { t = "teleport", to = to }) -- 클라이언트가 옮겨 가는 화면을 건다
end

local function doTeleport(player: Player, placeId: number, opts: TeleportOptions?): boolean
	local ok, err = pcall(function()
		TeleportService:TeleportAsync(placeId, { player }, opts)
	end)
	if not ok then
		warn("[Server] 이동 실패", player.Name, err)
	end
	return ok
end

-- 매칭된 사람들을 새 던전 하나로 한꺼번에(MatchService). n = 다른 마을까지 합친 인원(먼저 도착한 사람이 기다릴 숫자)
--   스튜디오: 서버 이동이 안 되니 이 서버 1층으로
function ServerService.sendGroup(group: { Player }, mode: string, code: string?, n: number): boolean
	if role == "combined" then
		for _, p in group do
			Remotes.MatchSync:FireClient(p, { state = "go" })
			if ServerService.enterDungeon then
				task.spawn(ServerService.enterDungeon, p)
			end
		end
		return true
	end
	if role ~= "town" then
		return false
	end
	if not code then
		for _, p in group do
			notify(p, "던전을 열지 못했다 · 잠시 뒤 다시", "warn")
		end
		return false
	end
	local parties = {}
	local saving = #group
	for _, p in group do
		leaving[p] = true
		retries[p] = 0
		Remotes.MatchSync:FireClient(p, { state = "go" })
		teleportGui(p, if mode == "hard" then "hard" else "dungeon")
		parties[tostring(p.UserId)] = PartyService.export(p)
		task.spawn(function() -- 옮겨 간 서버가 최신 데이터를 읽게 먼저 저장
			pcall(PlayerData.save, p)
			saving -= 1
		end)
	end
	local t0 = os.clock()
	while saving > 0 and os.clock() - t0 < 6 do
		task.wait(0.05)
	end
	local here = {}
	for _, p in group do
		if p.Parent then
			table.insert(here, p)
		end
	end
	if #here == 0 then
		return true
	end
	local opts = Instance.new("TeleportOptions")
	opts.ReservedServerAccessCode = code
	opts:SetTeleportData({ transfer = true, mode = mode, code = code, from = game.JobId, parties = parties, n = n })
	local ok, err = pcall(TeleportService.TeleportAsync, TeleportService, dungeonPlace, here, opts)
	if not ok then
		warn("[Server] 던전 이동 실패", err)
		for _, p in here do
			leaving[p] = nil
			notify(p, "던전으로 옮기지 못했다 · 잠시 뒤 다시", "warn")
			Remotes.RunEvent:FireClient(p, { t = "teleportFail" })
		end
		return false
	end
	return true
end

-- 모집 게시판(12-23 모든 마을 공용): 다른 마을의 모집 글에 참가 → 파티장이 있는 마을로
local function toPartyTown(player: Player, jobId: string, leaderId: number)
	if role ~= "town" or leaving[player] then
		return
	end
	if not townOpen(jobId) then
		notify(player, "그 마을이 꽉 찼거나 닫혔다 · 다른 모집을 골라 보자", "warn")
		return
	end
	leaving[player] = true
	notify(player, "파티장이 있는 마을로 간다…")
	teleportGui(player, "party")
	PlayerData.save(player)
	local opts = Instance.new("TeleportOptions")
	opts.ServerInstanceId = jobId
	opts:SetTeleportData({ transfer = true, join = leaderId })
	if not doTeleport(player, townPlace, opts) then
		leaving[player] = nil
		notify(player, "그 마을로 가지 못했다 · 다른 모집을 골라 보자", "warn")
		Remotes.RunEvent:FireClient(player, { t = "teleportFail" })
	end
end

-- 판 끝: 던전 서버 → 원래 마을 서버(DungeonRun.finish 가 부른다). 던전 서버가 아니면 false
local function toTown(player: Player, endEvent): boolean
	if role ~= "dungeon" then
		return false
	end
	if leaving[player] then
		return true
	end
	leaving[player] = true
	teleportGui(player, "town")
	PlayerData.save(player)
	local jd = joinData[player]
	local opts = Instance.new("TeleportOptions")
	if type(jd) == "table" and type(jd.from) == "string" and jd.from ~= "" and townOpen(jd.from) then
		opts.ServerInstanceId = jd.from -- 원래 마을 서버(혼자였으면 이미 닫혔으니 아무 마을로)
	end
	opts:SetTeleportData({ transfer = true, party = PartyService.export(player), summary = endEvent and endEvent.summary })
	task.delay(1.2, function() -- 쓰러짐 연출·떨군 파밍물이 보일 틈
		if player.Parent and not doTeleport(player, townPlace, opts) then
			-- 원래 마을이 없으면 아무 마을로
			local any = Instance.new("TeleportOptions")
			any:SetTeleportData({ transfer = true, party = PartyService.export(player), summary = endEvent and endEvent.summary })
			doTeleport(player, townPlace, any)
		end
	end)
	return true
end

-- 원래 마을이 닫혔거나 꽉 차서 실패하면 아무 마을로 한 번 더
TeleportService.TeleportInitFailed:Connect(function(player: Player, result, msg, placeId, opts)
	if not leaving[player] then
		return
	end
	if role == "dungeon" and opts and opts.ServerInstanceId ~= "" then
		local any = Instance.new("TeleportOptions")
		any:SetTeleportData(opts:GetTeleportData())
		task.delay(1, doTeleport, player, townPlace, any)
		return
	end
	-- 판이 끝난 사람이 던전에 갇히지 않게 마을로 세 번까지 더 보내 본다
	if role == "dungeon" and (homeTries[player] or 0) < 3 then
		homeTries[player] = (homeTries[player] or 0) + 1
		task.delay(3, function()
			if player.Parent then
				doTeleport(player, townPlace, opts)
			end
		end)
		return
	end
	-- 같은 던전으로 두 번까지 바로 다시(동시에 들어가야 하니 짧게)
	if role == "town" and opts and opts.ReservedServerAccessCode ~= "" and (retries[player] or 0) < 2 and result ~= Enum.TeleportResult.GameFull then
		retries[player] = (retries[player] or 0) + 1
		task.delay(1, function()
			if player.Parent then
				doTeleport(player, dungeonPlace, opts)
			end
		end)
		return
	end
	leaving[player] = nil
	retries[player] = nil
	local data = opts and opts:GetTeleportData()
	if type(data) == "table" and data.join then
		notify(player, "그 마을이 꽉 찼거나 닫혔다 · 다른 모집을 골라 보자", "warn")
	else
		notify(player, "서버를 옮기지 못했다 · 잠시 뒤 다시", "warn")
	end
	Remotes.RunEvent:FireClient(player, { t = "teleportFail" })
end)

-- 던전 서버에서 판 없이 마을로(하드 조건 안 됨 등)
function ServerService.sendHome(player: Player)
	toTown(player, nil)
end

function ServerService.isLeaving(player: Player): boolean
	return leaving[player] == true
end

---------------------------------------------------------------- 도착
local myCode: string? = nil
local myMode: string? = nil
-- 함께 들어가기: 매칭된 사람이 다 도착하거나 GATE_WAIT 초가 지나면 한꺼번에 1층으로
local gateNeed = 1
local gateReady: { Player } = {}
local gateOpen = false
local gateTimer = false
ServerService.onDungeonMode = nil :: ((string) -> ())? -- 던전 서버가 자기 모드를 알게 되면(하드 켜기 — HardService 가 넣는다)
ServerService.enterDungeon = nil :: ((Player) -> ())? -- 던전 서버에 도착하면 1층으로(Floor1Service.enter)

local function onArrive(player: Player)
	local jd = player:GetJoinData()
	local td = jd and jd.TeleportData
	joinData[player] = td
	local party = type(td) == "table" and (td.party or (type(td.parties) == "table" and td.parties[tostring(player.UserId)]))
	if type(party) == "table" then
		PartyService.import(player, party)
	end
	if role ~= "dungeon" then
		if type(td) == "table" and type(td.join) == "number" then
			task.spawn(PartyService.arriveJoin, player, td.join)
		end
		return
	end
	if type(td) == "table" and type(td.code) == "string" and not myCode then
		myCode = td.code
		myMode = if td.mode == "hard" then "hard" else "normal"
		gateNeed = math.clamp(if type(td.n) == "number" then td.n else 1, 1, ServerService.DUNGEON_MAX)
		Workspace:SetAttribute("GateNeed", gateNeed)
		if ServerService.onDungeonMode then
			ServerService.onDungeonMode(myMode)
		end
	end
end

-- 던전 서버: 데이터·캐릭터가 준비되면 바로 1층으로(판 시작)
local function startHere(player: Player)
	if role ~= "dungeon" then
		return
	end
	if game.PrivateServerId == "" then
		toTown(player, nil) -- 포탈을 안 거치고 던전 장소로 바로 들어온 사람은 마을로
		return
	end
	local ch = player.Character or player.CharacterAdded:Wait()
	ch:WaitForChild("HumanoidRootPart", 15)
	task.wait(0.5)
	local function go(p: Player)
		if p.Parent and not leaving[p] and not DungeonRun.inRun(p) and ServerService.enterDungeon then
			ServerService.enterDungeon(p)
		end
	end
	if gateOpen then -- 로딩이 늦은 사람은 오는 대로
		go(player)
		return
	end
	table.insert(gateReady, player)
	Workspace:SetAttribute("GateReady", #gateReady)
	local function release()
		if gateOpen then
			return
		end
		gateOpen = true
		Workspace:SetAttribute("GateOpen", true)
		for _, p in gateReady do
			task.spawn(go, p)
		end
	end
	if #gateReady >= gateNeed then
		release()
	elseif not gateTimer then
		gateTimer = true
		task.delay(ServerService.GATE_WAIT, release)
	end
end

---------------------------------------------------------------- 시작
function ServerService.start()
	DungeonRun.transferOut = toTown
	PartyService.goTown = toPartyTown
	PartyService.boardShared = role ~= "dungeon" and game.PrivateServerId == "" -- 비공개 서버에는 남이 못 들어오니 글을 나누지 않는다
	PartyService.isTransferring = function(p: Player): boolean
		return leaving[p] == true
	end
	PlayerData.onLoaded(function(player)
		task.spawn(startHere, player)
	end)
	Players.PlayerAdded:Connect(onArrive)
	for _, p in Players:GetPlayers() do
		onArrive(p)
	end
	Players.PlayerRemoving:Connect(function(p)
		task.defer(function() -- 파티가 「옮겨 가는 중인지」 먼저 물어보고 지운다(PartyService 의 PlayerRemoving)
			leaving[p] = nil
			retries[p] = nil
			joinData[p] = nil
			homeTries[p] = nil
			noteTown() -- 마지막 사람이 나갔으면 마을 목록에서 바로 뺀다
		end)
	end)
	task.spawn(function()
		while true do
			noteTown()
			task.wait(15)
		end
	end)
	print("[Server] 역할", role)
end

return ServerService
