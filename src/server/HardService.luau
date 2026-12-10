-- 하드 던전 (9단계, 12-11 사용자 확정 — 근거·결정은 Config/Hard.luau 머리말)
--   · 하드 전용 서버: 광장 포탈에서 「하드 입장」을 고르면 하드 서버(예약 서버)로 옮겨 간다. 그 서버는 10층 전부 하드
--     서버 찾기: MemoryStore 정렬 맵에 열린 하드 서버(접속 코드 → 인원)를 적어 두고, 자리가 남은 곳으로 보낸다. 없으면 새로 연다
--   · 스튜디오에선 서버 이동이 안 된다 → 개발자 칸 「하드 서버 켜기」(/hard on)로 이 서버를 하드로 바꿔 시험
--   · 몬스터: 하드 배율(임시) + 네임드(층마다 최대 1, 드물게) · 처치 보상: 경험치·드롭률 배율, 네임드는 넘버스
--   · PvP 는 7단계에서 — 하드 서버엔 Workspace 속성 PvPZone 만 켜 둔다
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")
local MemoryStoreService = game:GetService("MemoryStoreService")

local Hard = require(ReplicatedStorage.Shared.Config.Hard)
local Progression = require(ReplicatedStorage.Shared.Config.Progression)
local Equipment = require(ReplicatedStorage.Shared.Config.Equipment)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local PlayerData = require(script.Parent.PlayerData)
local DungeonRun = require(script.Parent.DungeonRunService)
local AchievementService = require(script.Parent.AchievementService)

local HardService = {}
local MonsterService
local EquipmentService

local function notify(player: Player, text: string, kind: string?)
	Remotes.Notify:FireClient(player, text, kind)
end

function HardService.isHard(): boolean
	return Workspace:GetAttribute("HardServer") == true
end

local function isReservedServer(): boolean
	return game.PrivateServerId ~= "" and game.PrivateServerOwnerId == 0
end

---------------------------------------------------------------- 몬스터 배율
local hardCache = setmetatable({}, { __mode = "k" })
local function hardDef(def)
	local c = hardCache[def]
	if c then
		return c
	end
	local M, R = Hard.MONSTER, Hard.REWARD
	local e = table.clone(def)
	e.hp = math.floor(def.hp * M.hp)
	e.atk = if def.atk then def.atk * M.atk else nil
	e.exp = math.floor(Progression.monsterExp(def) * R.exp)
	e.lootMult = (def.lootMult or 1) * R.loot
	e.hard = true
	hardCache[def] = e
	return e
end

local function skip(rec): boolean
	local def = rec.def
	return rec.dead or def.dummy or def.rank == "dummy" or def.rank == "device" or not def.hp
end

local function setHp(rec, def)
	local frac = math.clamp(rec.hp / math.max(1, rec.def.hp), 0, 1)
	rec.def = def
	rec.hp = math.max(1, def.hp * frac)
	rec.model:SetAttribute("MaxHp", def.hp)
	rec.model:SetAttribute("Hp", rec.hp)
end

local function applyHard(rec)
	if rec.hardBase or skip(rec) then
		return
	end
	rec.hardBase = rec.def
	setHp(rec, hardDef(rec.def))
end

---------------------------------------------------------------- 네임드
local alive: { [number]: any } = {} -- 층 → 네임드 rec
local nextRoll: { [number]: number } = {}

local function playersOnFloor(floor: number): { Player }
	local out = {}
	for _, p in Players:GetPlayers() do
		if p:GetAttribute("RunFloor") == floor then
			table.insert(out, p)
		end
	end
	return out
end

local function promote(rec, floor: number, entry)
	local N = Hard.NAMED
	local base = rec.def
	local e = table.clone(base)
	e.name = entry.name
	e.named = true
	e.rank = "elite" -- 드롭 등급은 정예급(장비·소재), 정수는 아래 essenceDrop
	e.elite = true
	e.hp = math.floor(base.hp * N.hp)
	e.atk = if base.atk then base.atk * N.atk else nil
	e.exp = math.floor(Progression.monsterExp(base) * N.exp)
	e.essenceDrop = N.essence
	e.scale = (base.scale or 1) * N.scale
	e.radius = (base.radius or 2) * N.scale
	e.attackRange = (base.attackRange or 6) * 1.1
	rec.namedBase = base
	rec.named = entry
	rec.namedFloor = floor
	rec.hp = e.hp
	rec.def = e
	local m = rec.model
	m:SetAttribute("DisplayName", entry.name)
	m:SetAttribute("Elite", true)
	m:SetAttribute("Named", true)
	m:SetAttribute("MaxHp", e.hp)
	m:SetAttribute("Hp", e.hp)
	pcall(function()
		m:ScaleTo(m:GetScale() * N.scale)
	end)
	-- 표시: 붉은 불씨 기운 + 붉은 빛(Highlight 는 화면에 31개까지만 그려져서 몬스터가 많으면 안 보임 → 안 씀)
	local aura = Instance.new("ParticleEmitter")
	aura.Name = "NamedGlow"
	aura.Color = ColorSequence.new(Color3.fromRGB(255, 110, 70), N.color)
	aura.LightEmission = 1
	aura.Brightness = 3
	aura.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.3), NumberSequenceKeypoint.new(1, 0) })
	aura.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
	aura.Lifetime = NumberRange.new(0.8, 1.4)
	aura.Rate = 40
	aura.Speed = NumberRange.new(1.5, 3)
	aura.SpreadAngle = Vector2.new(180, 180)
	aura.Acceleration = Vector3.new(0, 4, 0)
	aura.Shape = Enum.ParticleEmitterShape.Box
	aura.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
	aura.Parent = rec.root
	local light = Instance.new("PointLight")
	light.Name = "NamedLight"
	light.Color = N.color
	light.Range = 18
	light.Brightness = 3
	light.Parent = rec.root
	-- 머리 위 이름표도 네임드 이름으로(붉게)
	for _, d in m:GetDescendants() do
		if d:IsA("TextLabel") and d.Text == base.name then
			d.Text = entry.name
			d.TextColor3 = Color3.fromRGB(255, 120, 96)
		end
	end
	alive[floor] = rec
	for _, p in playersOnFloor(floor) do
		notify(p, string.format("이 층 어딘가에서 이름을 가진 자 「%s」가 깨어났다", entry.name), "warn")
	end
end

-- 그 층 네임드 굴림. force = 확률 없이 바로(개발자 칸)
local function rollFloor(floor: number, force: boolean?): (boolean, string?)
	local entry = Hard.NAMED_LIST[floor]
	if not entry then
		return false, "이 층엔 네임드가 없다"
	end
	local cur = alive[floor]
	if cur and not cur.dead and cur.model.Parent then
		return false, "이미 깨어 있다: " .. entry.name
	end
	if not force and math.random() >= Hard.NAMED.CHANCE then
		return false, nil
	end
	local cands = {}
	for _, rec in MonsterService.active do
		if rec.id == entry.base and not rec.dead and not rec.named and not rec.def.elite and rec.hardBase then
			table.insert(cands, rec)
		end
	end
	if #cands == 0 then
		return false, "지금 그 층에 바탕 몬스터(" .. entry.base .. ")가 없다"
	end
	promote(cands[math.random(#cands)], floor, entry)
	return true, entry.name
end

function HardService.forceNamed(floor: number): (boolean, string?)
	if not HardService.isHard() then
		return false, "하드 서버가 아니다"
	end
	return rollFloor(floor, true)
end

local function namedLoop()
	while true do
		task.wait(15)
		if HardService.isHard() then
			local t = os.clock()
			for floor in Hard.NAMED_LIST do
				local cur = alive[floor]
				if cur and (cur.dead or not cur.model.Parent) then
					alive[floor] = nil
					nextRoll[floor] = t + Hard.NAMED.RESPAWN
				end
				if not alive[floor] and t >= (nextRoll[floor] or 0) then
					nextRoll[floor] = t + Hard.NAMED.ROLL_EVERY
					rollFloor(floor, false)
				end
			end
		end
	end
end

local function onKill(rec, damagers, top: Player?)
	if not rec.named then
		return
	end
	local floor = rec.namedFloor
	if alive[floor] == rec then
		alive[floor] = nil
		nextRoll[floor] = os.clock() + Hard.NAMED.RESPAWN
	end
	for p in damagers do
		if p.Parent then
			notify(p, string.format("네임드 「%s」를 쓰러뜨렸다", rec.named.name), "reward")
		end
	end
	-- 넘버스(원작: 상위 변이종 「넘버스 아이템 드롭 가능」) — 가장 많이 때린 사람
	if top and top.Parent and EquipmentService and EquipmentService.pickNumbers and math.random() < Hard.NAMED.numbers then
		EquipmentService.give(top, Equipment.makeNumbers(EquipmentService.pickNumbers()))
	end
end

---------------------------------------------------------------- 하드 켜고 끄기
local promptsUpdate: (() -> ())? = nil

function HardService.setHard(on: boolean)
	if HardService.isHard() == on then
		return
	end
	Workspace:SetAttribute("HardServer", on)
	Workspace:SetAttribute("PvPZone", on) -- PvP 는 7단계(하드만, 12-11 확정)
	for _, rec in MonsterService.active do
		if on then
			applyHard(rec)
		elseif rec.hardBase and not rec.dead then
			if rec.named then
				local g = rec.root:FindFirstChild("NamedGlow")
				if g then
					g:Destroy()
				end
				local l = rec.root:FindFirstChild("NamedLight")
				if l then
					l:Destroy()
				end
				pcall(function()
					rec.model:ScaleTo(rec.model:GetScale() / Hard.NAMED.scale)
				end)
				rec.model:SetAttribute("Named", nil)
				rec.model:SetAttribute("Elite", nil)
				rec.model:SetAttribute("DisplayName", rec.hardBase.name)
				for _, d in rec.model:GetDescendants() do
					if d:IsA("TextLabel") and d.Text == rec.named.name then
						d.Text = rec.hardBase.name
						d.TextColor3 = Color3.new(1, 1, 1)
					end
				end
				rec.named = nil
			end
			setHp(rec, rec.hardBase)
			rec.hardBase = nil
		end
	end
	table.clear(alive)
	local t = os.clock()
	for floor in Hard.NAMED_LIST do
		nextRoll[floor] = t + Hard.NAMED.FIRST_ROLL
	end
	if promptsUpdate then
		promptsUpdate()
	end
	print("[Hard] 하드 서버", on)
end

---------------------------------------------------------------- 하드 서버 찾기·옮기기
local serverMap = nil
local function map()
	if not serverMap then
		local ok, m = pcall(MemoryStoreService.GetSortedMap, MemoryStoreService, "HardServers_v1")
		serverMap = if ok then m else nil
	end
	return serverMap
end

local function findOrReserve(): string?
	local m = map()
	if m then
		local ok, items = pcall(m.GetRangeAsync, m, Enum.SortDirection.Ascending, 50)
		if ok and items then
			for _, it in items do
				if type(it.value) == "table" and (it.value.n or 0) < Hard.MAX_PLAYERS then
					return it.key
				end
			end
		end
	end
	local ok, code = pcall(TeleportService.ReserveServer, TeleportService, game.PlaceId)
	if not ok then
		warn("[Hard] ReserveServer 실패", code)
		return nil
	end
	if m then
		pcall(m.SetAsync, m, code, { n = 0 }, 120)
	end
	return code
end

local busy: { [Player]: boolean } = {}
local function teleport(player: Player, toHard: boolean)
	if busy[player] then
		return
	end
	if RunService:IsStudio() then
		notify(player, "스튜디오에서는 서버를 옮길 수 없다 · 개발자 칸 「하드 서버 켜기」로 시험", "warn")
		return
	end
	busy[player] = true
	notify(player, if toHard then "하드 서버를 찾는 중…" else "일반 서버로 돌아가는 중…")
	PlayerData.save(player) -- 옮겨 간 서버가 최신 데이터를 읽게 먼저 저장
	local ok, err = pcall(function()
		if toHard then
			local code = findOrReserve()
			if not code then
				error("no server")
			end
			local opts = Instance.new("TeleportOptions")
			opts.ReservedServerAccessCode = code
			opts:SetTeleportData({ hard = true, code = code })
			TeleportService:TeleportAsync(game.PlaceId, { player }, opts)
		else
			TeleportService:TeleportAsync(game.PlaceId, { player })
		end
	end)
	if not ok then
		warn("[Hard] 이동 실패", err)
		notify(player, "서버를 옮기지 못했다 · 잠시 뒤 다시", "warn")
	end
	task.delay(10, function()
		busy[player] = nil
	end)
end

TeleportService.TeleportInitFailed:Connect(function(player)
	busy[player] = nil
	notify(player, "서버를 옮기지 못했다 · 잠시 뒤 다시", "warn")
end)

-- 하드 서버 쪽: 첫 사람의 텔레포트 데이터로 하드임을 알고, 인원을 맵에 적어 둔다
local myCode: string? = nil
local function onJoin(player: Player)
	if not isReservedServer() then
		return
	end
	local jd = player:GetJoinData()
	local td = jd and jd.TeleportData
	if type(td) == "table" and td.hard then
		myCode = myCode or td.code
		HardService.setHard(true)
	end
end

local function registerLoop()
	while true do
		task.wait(30)
		if HardService.isHard() and myCode then
			local m = map()
			if m then
				local n = #Players:GetPlayers()
				if n > 0 then
					pcall(m.SetAsync, m, myCode, { n = n }, 120)
				else
					pcall(m.RemoveAsync, m, myCode)
				end
			end
		end
	end
end

---------------------------------------------------------------- 포탈 「하드 입장」
local function setupPortal()
	local gate = Workspace:WaitForChild("Plaza", 60)
	gate = gate and gate:WaitForChild("DungeonGate", 30)
	local portal = gate and gate:WaitForChild("Portal", 30)
	local anchor = portal and portal:WaitForChild("PromptAnchor", 60)
	if not anchor then
		warn("[Hard] 포탈 손잡이를 못 찾음")
		return
	end
	local normal = anchor:FindFirstChildOfClass("ProximityPrompt")
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "HardPrompt"
	prompt.KeyboardKeyCode = Enum.KeyCode.F
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonY
	prompt.HoldDuration = 0.8
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.UIOffset = Vector2.new(0, 72) -- 「입장」 손잡이 아래에
	prompt.Parent = anchor
	promptsUpdate = function()
		if HardService.isHard() then
			prompt.ActionText = "일반 서버로"
			prompt.ObjectText = "하드 서버 나가기"
			if normal then
				normal.ObjectText = "하드 던전 1층 · 수정동굴"
			end
		else
			prompt.ActionText = "하드 입장"
			prompt.ObjectText = string.format("하드 던전 · Lv %d · 10층 클리어 %d회", Hard.REQ_LEVEL, Hard.REQ_CLEARS)
			if normal then
				normal.ObjectText = "던전 1층 · 수정동굴"
			end
		end
	end
	promptsUpdate()
	prompt.Triggered:Connect(function(player)
		if HardService.isHard() then
			if DungeonRun.inRun(player) then
				return
			end
			teleport(player, false)
			return
		end
		if (player:GetAttribute("Job") or "") == "" then
			notify(player, "먼저 길드에서 전직하세요", "warn")
			return
		end
		local ok, lv, clears = Hard.eligible(PlayerData.get(player))
		if not ok then
			notify(player, string.format("하드 던전은 아직 잠겨 있다 · 레벨 %d/%d · 10층 클리어 %d/%d회", lv, Hard.REQ_LEVEL, clears, Hard.REQ_CLEARS), "warn")
			return
		end
		teleport(player, true)
	end)
end

---------------------------------------------------------------- 시작
function HardService.start(monsterService, equipmentService)
	MonsterService = monsterService
	EquipmentService = equipmentService
	-- 새로 나는 몬스터마다 하드 배율
	table.insert(MonsterService.spawnHooks, function(rec)
		if HardService.isHard() then
			applyHard(rec)
		end
	end)
	table.insert(MonsterService.killListeners, onKill)
	-- 네임드가 빌린 이능: 맞힌 사람에게 상태 이상(원작: 다른 개체의 이능도 쓴다)
	local orig = MonsterService.damagePlayer
	if orig then
		MonsterService.damagePlayer = function(p: Player, amount: number, fromPos: Vector3, opts: any?)
			local src = opts and opts.source
			local hum = if src and src.named then p.Character and p.Character:FindFirstChildOfClass("Humanoid") else nil
			local before = hum and hum.Health
			orig(p, amount, fromPos, opts)
			if hum and before and hum.Health < before and src.named.borrow and MonsterService.statusPlayer then
				MonsterService.statusPlayer(p, src.named.borrow)
				Remotes.CombatEvent:FireClient(p, { t = "note", text = src.named.note })
			end
		end
	end
	-- 하드 클리어: 일반 클리어 횟수엔 안 넣고 따로 센다 + 업적
	table.insert(DungeonRun.clearListeners, function(player: Player)
		if HardService.isHard() then
			AchievementService.unlock(player, "hardClear")
		end
	end)
	-- 진짜 하드 서버에서 조건이 안 되는 사람이 들어오면 일반 서버로 돌려보낸다(스튜디오 시험용 하드는 그대로)
	PlayerData.onLoaded(function(player, d)
		if HardService.isHard() and isReservedServer() and not Hard.eligible(d) then
			notify(player, "하드 던전 조건이 안 돼 일반 서버로 돌아간다", "warn")
			task.delay(3, teleport, player, false)
		end
	end)
	Players.PlayerAdded:Connect(onJoin)
	for _, p in Players:GetPlayers() do
		onJoin(p)
	end
	Players.PlayerRemoving:Connect(function(p)
		busy[p] = nil
	end)
	task.spawn(setupPortal)
	task.spawn(namedLoop)
	task.spawn(registerLoop)
end

return HardService
