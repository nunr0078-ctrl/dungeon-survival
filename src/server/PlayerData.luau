-- 플레이어 저장 데이터: 불러오기·저장·자동 저장, 화면 표시용 속성(Attribute) 동기화
-- 스튜디오에서 "Enable Studio Access to API Services"가 꺼져 있으면 저장 없이 임시 데이터로 돌린다.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Progression = require(ReplicatedStorage.Shared.Config.Progression)
local Races = require(ReplicatedStorage.Shared.Config.Races)
local Stats = require(ReplicatedStorage.Shared.Config.Stats)
local StatCalc = require(ReplicatedStorage.Shared.StatCalc)
local Manastones = require(ReplicatedStorage.Shared.Config.Manastones)

local LIVE_STORE = "PlayerData_v1"
local STORE_NAME = require(script.Parent.StoreName)(LIVE_STORE) -- 12-23 스튜디오 시험은 따로(진짜 기록의 주인을 뺏지 않게 — StoreName 참고)
local AUTOSAVE_INTERVAL = 120
local MAX_RETRIES = 3

local DEFAULT = {
	version = 2, -- 2: 세부 스탯 출처별 저장(12-02)
	race = "", -- 종족 id (빈 값 = 아직 안 뽑음)
	job = "", -- 직업 id (빈 값 = 아직 안 고름)
	level = 1,
	exp = 0,
	gold = 0,
	manastones = {}, -- 마석(12-05 등급별): ["9"]=개수 … 던전 전리품 · 가방 「소재」 칸에 보임 (옛 manastone 숫자는 9등급으로 옮김)
	soulstone = 0, -- 영혼석(12-04): 로벅스로 사는 유료 재화 · 오른쪽 위 보석 칸
	rebirth = 0, -- 12-11 회귀 없앰: 옛 데이터 호환으로 칸만 남김(안 씀)
	skills = {}, -- [skillId] = rank
	skillBar = {}, -- [1..6] = skillId 또는 정수 액티브 id
	essences = {}, -- 흡수한 정수 (최대 3): { {id, color, at} }
	essenceInv = {}, -- 주웠지만 아직 흡수 안 한 정수: { {uid, id, color} } — 거래·드롭 대상
	essenceSlotMax = 1, -- 한 번 열린 정수 칸 수
	essenceFreeUsed = 0, -- 12-16 신전 무료 정수 지우기 쓴 횟수(처음 3번 무료)
	-- 세부 스탯 출처별(정수 몫은 essences 에서 계산): [statId] = 값
	stats = { race = {}, ach = {}, raceEnh = {} },
	ach = {}, -- [업적 id] = 달성 시각
	raceRerolls = Races.FREE_REROLLS, -- 남은 종족 다시 뽑기 (처음 2회 무료, 이후 코드·종족 변경권으로 충전)
	codes = {}, -- [코드] = 사용한 시각
	purchases = {}, -- [PurchaseId] = 지급한 시각 (중복 지급 방지)
	firstJoin = 0,
	items = {}, -- [아이템 id] = 개수 (가방 만들기 전 임시 보관). 장비 소재는 "mat_소재id"
	quickSlots = { "", "" }, -- 소모품 빠른 칸 2개(R·T) — 소모품 id (12-04)
	equipment = {}, -- 가진 장비: { {uid, slot, tier, kind, heavy, mat, level, opts, numbers} } (12-04)
	equipped = {}, -- 착용: [부위] = uid
	titles = {}, -- [칭호] = 얻은 시각
	title = "", -- 달고 있는 칭호
	codex = { kills = {}, ess = {}, done = {} }, -- 도서관 도감(12-05): [몬스터]=처치 수, [정수]=얻어 봄, [장]=완성 시각
	requests = { list = {}, nextAt = 0, seq = 0 }, -- 주기 의뢰(12-18, Config/Requests · RequestService)
	quests = { beginner = { step = 0, prog = 0 } }, -- 초보자 퀘스트(0 시작 전, 1~4 진행, 5 완료)
	attend = { n = 0, day = 0 }, -- 출석(12-23, Config/Attendance)
	maxFloor = 0, -- 가장 깊이 가 본 층(12-23 메인 퀘스트)
	hof = { clears = 0, robux = 0 }, -- 명예의 전당(12-05): 10층 클리어 횟수 · 결제한 로벅스 합
	curse = { stacks = 0 }, -- 저주 흔적(12-10): 던전 저주마다 +1, 판이 끝나도 남음 · 신전 아델린이 정화(Config/Curses)
	settings = {}, -- 설정 창(12-10): 소리·감도·흔들림·그림자·효과 줄이기·피해 숫자(Config/GameSettings)
	market = { mine = {} }, -- 거래소(12-11 7단계): 내가 올린 매물 id(판매 중 · 팔림 · 기간 끝) — 장부 원본은 데이터 저장소 Market_v1
	tradeLog = {}, -- 1:1 거래 기록(12-11 7단계): 최근 20건 { t, id, with, give, get } — 전체 기록은 데이터 저장소 TradeLog_v1
	pk = { mark = false, notoriety = 0, bounty = 0 }, -- 약탈자 낙인(12-11 7단계): 낙인 · 악명(죽인 수) · 현상금 — 현상수배소에서 돈 내고 풀기
	looks = { own = {}, on = {}, hide = false }, -- 치장(12-23, Config/Looks): 가진 것 [id]=얻은 시각 · 입은 것 [칸]=id · 갑옷 숨기기
	raceEnh = { stage = 0, runes = {} }, -- 종족 고유 강화(12-10): 단계 · el(요정 속성) · beast(수인 영혼수) · runes[장비 uid] = 룬 종류(드워프)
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

-- 랭크 올리기에 쓴 포인트(배우기는 레벨 칸으로 하므로 1랭크는 공짜)
local function spentSkillPoints(data): number
	local spent = 0
	for _, rank in data.skills do
		spent += math.max(0, rank - 1)
	end
	return spent
end

function PlayerData.skillPointsLeft(data): number
	return math.max(0, Progression.skillPoints(data.level) - spentSkillPoints(data))
end

-- 클라이언트 화면이 읽는 값은 전부 플레이어 속성으로 내보낸다
function PlayerData.sync(player: Player)
	local profile = profiles[player]
	if not profile then
		return
	end
	local d = profile.data
	-- 12-17 사용자: 흡수한 정수가 사라지면(지우기·강화 파괴·개발 명령 등 어떤 길이든) 그 정수 액티브를 스킬 바에서 자동으로 뺀다
	if d.skillBar and d.essences then
		local Essences = require(ReplicatedStorage.Shared.Config.Essences)
		local owned = {}
		for _, ess in d.essences do
			for _, a in Essences.activesOf(ess.id, ess.color) do
				owned[a] = true
			end
		end
		for i = 1, Progression.SKILL_BAR_SLOTS do
			local id = d.skillBar[i]
			if id and Essences.getActive(id) and not owned[id] then
				d.skillBar[i] = nil
			end
		end
	end
	player:SetAttribute("Race", d.race)
	player:SetAttribute("Job", d.job)
	player:SetAttribute("Level", d.level)
	player:SetAttribute("Exp", d.exp)
	player:SetAttribute("ExpNext", Progression.expToNext(d.level))
	player:SetAttribute("MaxLevel", Progression.MAX_LEVEL)
	player:SetAttribute("Gold", d.gold)
	local msTotal = 0
	for _, g in Manastones.GRADES do
		local c = Manastones.count(d, g)
		player:SetAttribute(Manastones.attr(g), c)
		msTotal += c
	end
	player:SetAttribute("Manastone", msTotal) -- 합계(바뀌었는지 알림용)
	player:SetAttribute("RemoveTickets", d.items.essence_remove_ticket or 0)
	player:SetAttribute("Soulstone", d.soulstone or 0)
	player:SetAttribute("Rebirth", d.rebirth)
	player:SetAttribute("Clears", d.hof and d.hof.clears or 0) -- 10층 클리어 횟수(매칭 창의 하드 조건)
	player:SetAttribute("SkillPoints", PlayerData.skillPointsLeft(d))
	-- 스킬: 배운 것(id:랭크), 남은 배울 칸, 다음 칸이 열리는 레벨 — 스킬 창이 읽는다
	local learned, skillList = 0, {}
	for id, rank in d.skills do
		if rank > 0 then
			learned += 1
			table.insert(skillList, id .. ":" .. rank)
		end
	end
	player:SetAttribute("Skills", table.concat(skillList, ","))
	player:SetAttribute("LearnLeft", math.max(0, Progression.learnSlots(d.level) - learned))
	player:SetAttribute("NextLearnLevel", Progression.nextLearnLevel(d.level) or 0)
	player:SetAttribute("RaceRerolls", d.raceRerolls)
	player:SetAttribute("DataSaving", profile.canSave)
	player:SetAttribute("BeginnerStep", d.quests.beginner.step)
	player:SetAttribute("BeginnerProg", d.quests.beginner.prog)
	player:SetAttribute("Title", d.title)
	local achList = {} -- 달성한 업적(12-23 퀘스트 창 업적 탭)
	for id in d.ach do
		table.insert(achList, id)
	end
	table.sort(achList)
	player:SetAttribute("Ach", table.concat(achList, ","))
	player:SetAttribute("DailyBoxes", d.items.daily_box or 0) -- 오늘의 상자(12-23): 가방 단추의 금빛 점
	player:SetAttribute("JobResetTickets", d.items.job_reset_ticket or 0)
	player:SetAttribute("EnhanceUpTickets", d.items.enhance_up_ticket or 0) -- 강화 확률 상승권(12-11 8단계)
	player:SetAttribute("EnhanceGuardTickets", d.items.enhance_guard_ticket or 0) -- 강화 보호권
	player:SetAttribute("EssEnhUpTickets", d.items.ess_enh_up_ticket or 0) -- 정수 강화 확률 상승권(12-16)
	player:SetAttribute("EssEnhGuardTickets", d.items.ess_enh_guard_ticket or 0) -- 정수 강화 보호권
	player:SetAttribute("CurseStacks", d.curse and d.curse.stacks or 0) -- 저주 흔적(12-10)
	-- 치장(12-23): 가방·장비 창의 「치장」이 읽는다
	local ownLooks = {}
	for id in d.looks.own do
		table.insert(ownLooks, id)
	end
	table.sort(ownLooks)
	player:SetAttribute("Looks", table.concat(ownLooks, ","))
	for _, slot in { "hat", "outfit", "back" } do
		player:SetAttribute("Look_" .. slot, d.looks.on[slot])
	end
	player:SetAttribute("HideArmor", d.looks.hide == true)
	-- 종족 고유 강화(12-10): 종족 강화 창·종족 창이 읽는다
	local re = d.raceEnh or {}
	player:SetAttribute("RaceEnhStage", re.stage or 0)
	player:SetAttribute("RaceEnhEl", re.el or "")
	player:SetAttribute("RaceEnhBeast", re.beast or "")
	local runeList = {}
	for uid, kind in re.runes or {} do
		table.insert(runeList, uid .. ":" .. kind)
	end
	player:SetAttribute("RaceEnhRunes", table.concat(runeList, ","))
	player:SetAttribute("RiftStone", d.items.RiftStone or 0)
	-- 스탯: 메인 3개 + 종합 전투 지수(상태창·명예의 전당), 정수 칸
	local mains = StatCalc.mains((StatCalc.totals(d)))
	player:SetAttribute("Body", math.floor(mains.body + 0.5))
	player:SetAttribute("Mind", math.floor(mains.mind + 0.5))
	player:SetAttribute("Arcane", math.floor(mains.arcane + 0.5))
	local il = StatCalc.itemLevel(d) -- 착용 장비 아이템 레벨 합(12-04)
	player:SetAttribute("ItemLevel", il)
	player:SetAttribute("Power", StatCalc.power(mains, il))
	player:SetAttribute("EssenceSlots", math.max(d.essenceSlotMax or 1, Progression.essenceSlots(d.level)))
	player:SetAttribute("EssenceCount", #d.essences)
	local list = {}
	for _, ess in d.essences do
		table.insert(list, ess.id .. ":" .. (ess.color or 1))
	end
	player:SetAttribute("Essences", table.concat(list, ","))
	local enh = {} -- 정수 강화 단계(12-16): Essences 와 같은 순서
	for _, ess in d.essences do
		table.insert(enh, tostring(ess.enh or 0))
	end
	player:SetAttribute("EssenceEnh", table.concat(enh, ","))
	player:SetAttribute("EssenceInv", #d.essenceInv)
	local invIds = {} -- 흡수 안 한 정수 id(12-16 정수 강화 재료 확인용)
	for _, it in d.essenceInv do
		table.insert(invIds, it.id)
	end
	player:SetAttribute("EssenceInvIds", table.concat(invIds, ","))
	local invList = {} -- 12-23 가방 「정수」 탭: uid:id:색
	for _, it in d.essenceInv do
		table.insert(invList, it.uid .. ":" .. it.id .. ":" .. (it.color or 1))
	end
	player:SetAttribute("EssenceInvList", table.concat(invList, ","))
	for i = 1, Progression.SKILL_BAR_SLOTS do -- 스킬 바: 화면이 읽는다
		player:SetAttribute("Slot" .. i, d.skillBar[i] or "")
	end
end

local function load(player: Player)
	local data, ok, err = nil, false, nil
	if store then
		for attempt = 1, MAX_RETRIES do
			ok, err = pcall(function()
				-- 12-11 마을/던전 서버 나누기: 불러오면서 「지금 이 서버가 주인」이라고 적어 둔다 → 떠난 서버의 늦은 저장이 덮어쓰지 않게(save 참고)
				data = (store :: DataStore):UpdateAsync(keyFor(player), function(old)
					if type(old) == "table" then
						old.session = game.JobId
						return old
					end
					return nil -- 처음 오는 사람: 쓰지 않음
				end)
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

	if ok and data == nil and STORE_NAME ~= LIVE_STORE then -- 스튜디오에 처음 오면 진짜 기록을 베껴 와 시작(읽기만)
		pcall(function()
			local live = DataStoreService:GetDataStore(LIVE_STORE):GetAsync(keyFor(player))
			if type(live) == "table" then
				live.session = nil
				data = live
			end
		end)
	end

	local isNew = data == nil
	data = reconcile(data or deepCopy(DEFAULT), DEFAULT)
	reconcile(data.stats, DEFAULT.stats)
	if isNew then
		data.firstJoin = os.time()
	end
	-- 옛 데이터(버전 1) 변환: 종족은 있는데 종족 기본 스탯이 없으면 지금 굴려 준다
	if (data.version or 1) < 2 then
		if data.race ~= "" and next(data.stats.race) == nil then
			data.stats.race = Stats.rollRace(data.race)
		end
		data.version = 2
	end
	-- 옛 마석(등급 없는 숫자, ~12-05) → 9등급 마석으로
	if type(data.manastone) == "number" then
		if data.manastone > 0 then
			Manastones.add(data, 9, data.manastone)
		end
		data.manastone = nil
	end
	data.essenceSlotMax = math.max(data.essenceSlotMax or 1, Progression.essenceSlots(data.level))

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
	profile.data.session = game.JobId
	local snapshot = deepCopy(profile.data)
	local stale = false
	local ok, err = pcall(function()
		(store :: DataStore):UpdateAsync(keyFor(player), function(old)
			-- 다른 서버(옮겨 간 마을·던전)가 이미 주인이면 이 서버의 저장은 버린다(그쪽 데이터가 더 새것)
			if type(old) == "table" and old.session and old.session ~= game.JobId then
				stale = true
				return nil
			end
			return snapshot
		end)
	end)
	if stale then
		return nil
	end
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

-- 스탯 출처가 바뀌었음을 알림(전투 서버가 다시 계산)
function PlayerData.bumpStats(player: Player)
	player:SetAttribute("StatsRev", (player:GetAttribute("StatsRev") or 0) + 1)
end

PlayerData.onLevelUp = nil :: ((Player, number, number) -> ())? -- (player, 이전 레벨, 새 레벨) 알림용

-- 경험치 추가 + 레벨업 처리 (최대 레벨 100에서 멈춤)
PlayerData.onExp = nil :: ((Player, number) -> ())?
function PlayerData.addExp(player: Player, amount: number)
	local before, after = 0, 0
	local pd = PlayerData.get(player)
	if pd and StatCalc.passives(pd).soulPact then -- [영혼의 계약](하우시엘 정수, 원작): 더 이상 경험치 습득이 불가능하다
		return
	end
	-- 8단계 과금(12-11): 경험치 2배 게임패스 × VIP 1.2 (곱해서 최대 2.4배) — 패스 효과는 플레이어 속성 Pass_<키>
	if player:GetAttribute("Pass_Exp2x") then
		amount *= 2
	end
	if player:GetAttribute("Pass_VIP") then
		amount *= 1.2
	end
	amount = math.floor(amount + 0.5)
	PlayerData.update(player, function(d)
		before = d.level
		local maxLevel = Progression.MAX_LEVEL
		d.exp += amount
		while d.level < maxLevel and d.exp >= Progression.expToNext(d.level) do
			d.exp -= Progression.expToNext(d.level)
			d.level += 1
		end
		if d.level >= maxLevel then
			d.exp = 0
		end
		d.essenceSlotMax = math.max(d.essenceSlotMax or 1, Progression.essenceSlots(d.level))
		after = d.level
	end)
	if after > before and PlayerData.onLevelUp then
		task.spawn(PlayerData.onLevelUp, player, before, after)
	end
	if PlayerData.onExp then -- 던전 결산창(이번 판에 얻은 경험치)
		PlayerData.onExp(player, amount)
	end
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
