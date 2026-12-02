-- 플레이어 저장 데이터: 불러오기·저장·자동 저장, 화면 표시용 속성(Attribute) 동기화
-- 스튜디오에서 "Enable Studio Access to API Services"가 꺼져 있으면 저장 없이 임시 데이터로 돌린다.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Progression = require(ReplicatedStorage.Shared.Config.Progression)
local Races = require(ReplicatedStorage.Shared.Config.Races)

local STORE_NAME = "PlayerData_v1"
local AUTOSAVE_INTERVAL = 120
local MAX_RETRIES = 3

local DEFAULT = {
	version = 1,
	race = "", -- 종족 id (빈 값 = 아직 안 뽑음)
	job = "", -- 직업 id (빈 값 = 아직 안 고름)
	level = 1,
	exp = 0,
	gold = 0,
	manastone = 0, -- 마석
	rebirth = 0,
	skills = {}, -- [skillId] = rank
	skillBar = {}, -- [1..6] = skillId 또는 정수 액티브 id
	essences = {}, -- 흡수한 정수 (최대 3)
	raceRerolls = Races.FREE_REROLLS, -- 남은 종족 다시 뽑기 (처음 2회 무료, 이후 코드·종족 변경권으로 충전)
	codes = {}, -- [코드] = 사용한 시각
	purchases = {}, -- [PurchaseId] = 지급한 시각 (중복 지급 방지)
	firstJoin = 0,
	items = {}, -- [아이템 id] = 개수 (가방 만들기 전 임시 보관)
	titles = {}, -- [칭호] = 얻은 시각
	title = "", -- 달고 있는 칭호
	quests = { beginner = { step = 0, prog = 0 } }, -- 초보자 퀘스트(0 시작 전, 1~4 진행, 5 완료)
}

local PlayerData = {}
local loadedCallbacks: { (Player, any, boolean) -> () } = {}

-- 데이터를 처음 불러온 직후 바로(같은 프레임에) 불리는 콜백 등록
function PlayerData.onLoaded(fn: (Player, any, boolean) -> ())
	table.insert(loadedCallbacks, fn)
end

local store: DataStore? = nil
do
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(STORE_NAME)
	end)
	if ok then
		store = result
	else
		warn("[PlayerData] 데이터스토어를 열 수 없음:", result)
	end
end

type Profile = { data: { [string]: any }, canSave: boolean, loaded: boolean }
local profiles: { [Player]: Profile } = {}

local function deepCopy(t)
	local copy = {}
	for k, v in t do
		copy[k] = if type(v) == "table" then deepCopy(v) else v
	end
	return copy
end

-- 예전 데이터에 새로 생긴 칸을 기본값으로 채운다
local function reconcile(data, default)
	for k, v in default do
		if data[k] == nil then
			data[k] = if type(v) == "table" then deepCopy(v) else v
		end
	end
	return data
end

local function keyFor(player: Player): string
	return "u_" .. player.UserId
end

local function spentSkillPoints(data): number
	local spent = 0
	for _, rank in data.skills do
		spent += rank
	end
	return spent
end

-- 클라이언트 화면이 읽는 값은 전부 플레이어 속성으로 내보낸다
function PlayerData.sync(player: Player)
	local profile = profiles[player]
	if not profile then
		return
	end
	local d = profile.data
	player:SetAttribute("Race", d.race)
	player:SetAttribute("Job", d.job)
	player:SetAttribute("Level", d.level)
	player:SetAttribute("Exp", d.exp)
	player:SetAttribute("ExpNext", Progression.expToNext(d.level))
	player:SetAttribute("MaxLevel", Progression.maxLevel(d.rebirth))
	player:SetAttribute("Gold", d.gold)
	player:SetAttribute("Manastone", d.manastone)
	player:SetAttribute("Rebirth", d.rebirth)
	player:SetAttribute("SkillPoints", Progression.skillPoints(d.level) - spentSkillPoints(d))
	player:SetAttribute("EssenceSlots", Progression.essenceSlots(d.level))
	player:SetAttribute("RaceRerolls", d.raceRerolls)
	player:SetAttribute("DataSaving", profile.canSave)
	player:SetAttribute("BeginnerStep", d.quests.beginner.step)
	player:SetAttribute("BeginnerProg", d.quests.beginner.prog)
	player:SetAttribute("Title", d.title)
	player:SetAttribute("JobResetTickets", d.items.job_reset_ticket or 0)
	for i = 1, Progression.SKILL_BAR_SLOTS do -- 스킬 바: 화면이 읽는다
		player:SetAttribute("Slot" .. i, d.skillBar[i] or "")
	end
end

local function load(player: Player)
	local data, ok, err = nil, false, nil
	if store then
		for attempt = 1, MAX_RETRIES do
			ok, err = pcall(function()
				data = (store :: DataStore):GetAsync(keyFor(player))
			end)
			if ok then
				break
			end
			task.wait(attempt)
		end
	end

	if not ok then
		if RunService:IsStudio() then
			warn("[PlayerData] 스튜디오: 저장소를 못 써서 임시 데이터로 진행 (저장 안 됨).", err)
		else
			player:Kick("데이터를 불러오지 못했어요. 잠시 후 다시 접속해 주세요.")
			return
		end
	end

	local isNew = data == nil
	data = reconcile(data or deepCopy(DEFAULT), DEFAULT)
	if isNew then
		data.firstJoin = os.time()
	end

	if not player.Parent then
		return -- 불러오는 사이에 나감
	end
	profiles[player] = { data = data, canSave = ok, loaded = true }
	PlayerData.sync(player)
	for _, fn in loadedCallbacks do
		local ok2, cbErr = pcall(fn, player, data, isNew)
		if not ok2 then
			warn("[PlayerData] onLoaded 콜백 오류:", cbErr)
		end
	end
	-- 콜백(종족 뽑기 등)이 끝난 뒤에 "다 불러왔음"을 알린다
	player:SetAttribute("DataLoaded", true)
end

-- 반환값: true = 저장됨, false = 저장 실패, nil = 저장 안 하는 상태(스튜디오 임시 모드 등)
function PlayerData.save(player: Player): boolean?
	local profile = profiles[player]
	if not profile or not profile.canSave or not store then
		return nil
	end
	local snapshot = deepCopy(profile.data)
	local ok, err = pcall(function()
		(store :: DataStore):UpdateAsync(keyFor(player), function()
			return snapshot
		end)
	end)
	if not ok then
		warn("[PlayerData] 저장 실패:", player.Name, err)
	end
	return ok
end

-- 개발용: 데이터를 처음 상태로(다음 접속 때 신규 유저 흐름부터)
function PlayerData.wipe(player: Player)
	local profile = profiles[player]
	if profile then
		profile.data = deepCopy(DEFAULT)
		PlayerData.sync(player)
	end
end

function PlayerData.get(player: Player)
	local profile = profiles[player]
	return profile and profile.data or nil
end

-- 데이터를 바꾸는 유일한 통로: fn 안에서 고치고, 끝나면 속성 동기화
function PlayerData.update(player: Player, fn: (any) -> ())
	local profile = profiles[player]
	if not profile then
		return false
	end
	fn(profile.data)
	PlayerData.sync(player)
	return true
end

-- 경험치 추가 + 레벨업 처리 (회귀 단계별 최대 레벨에서 멈춤)
function PlayerData.addExp(player: Player, amount: number)
	PlayerData.update(player, function(d)
		local maxLevel = Progression.maxLevel(d.rebirth)
		d.exp += amount
		while d.level < maxLevel and d.exp >= Progression.expToNext(d.level) do
			d.exp -= Progression.expToNext(d.level)
			d.level += 1
		end
		if d.level >= maxLevel then
			d.exp = 0
		end
	end)
end

function PlayerData.start()
	Players.PlayerAdded:Connect(load)
	for _, player in Players:GetPlayers() do
		task.spawn(load, player)
	end

	Players.PlayerRemoving:Connect(function(player)
		PlayerData.save(player)
		profiles[player] = nil
	end)

	task.spawn(function()
		while true do
			task.wait(AUTOSAVE_INTERVAL)
			for player in profiles do
				task.spawn(PlayerData.save, player)
			end
		end
	end)

	game:BindToClose(function()
		local pending = 0
		for player in profiles do
			pending += 1
			task.spawn(function()
				PlayerData.save(player)
				pending -= 1
			end)
		end
		local started = os.clock()
		while pending > 0 and os.clock() - started < 25 do
			task.wait(0.1)
		end
	end)
end

return PlayerData
