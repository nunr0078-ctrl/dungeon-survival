-- 서버·클라이언트가 함께 쓰는 RemoteEvent 목록. 서버가 만들고 클라이언트는 기다린다.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local NAMES = {
	"ChooseJob", -- 클라이언트 → 서버: 직업 선택 (jobId)
	"Notify", -- 서버 → 클라이언트: 화면 알림 (text, kind?: "info"|"reward"|"warn"|"feat"|"featTop", card?: 위쪽 강화 성공 창에 그릴 것 — client/FeatBanner)
	"RerollRace", -- 클라이언트 → 서버: 종족 다시 뽑기 (무료 횟수/변경권 1회 사용)
	"RaceRolled", -- 서버 → 클라이언트: 뽑기 결과 (raceId) → 뽑기 연출
	"RedeemCode", -- 클라이언트 → 서버: 코드 입력 (text)
	"CombatAction", -- 클라이언트 → 서버: 전투 입력 (kind "basic"/"skill"/"dodge", arg, aimDir, aimPoint)
	"ResetJob", -- 클라이언트 → 서버: 교관에게 직업 초기화(직업 초기화권 1장)
	"EssenceGot", -- 서버 → 클라이언트: 정수를 주웠음 ({uid, id, color}) → 흡수할지 묻기
	"EssenceAction", -- 클라이언트 → 서버: 정수 ("absorb", uid) / ("discard", uid) / ("remove", 칸 번호 — 신전)
	"EssEnhResult", -- 서버 → 클라이언트: 정수 강화 결과 { result = success|fail|broken, index 강화한 칸, level, guarded } (12-16, 12-24 글 알림 대신 EssenceRoom 이 연출)
	"SetSkillSlot", -- 클라이언트 → 서버: 스킬 바 칸 바꾸기 (칸, 스킬 id 또는 "")
	"SellManastone", -- 클라이언트 → 서버: 상점에서 마석 팔기 (개수)
	"SellTreasures", -- 클라이언트 → 서버: 상점에서 희귀 보물 팔기 (보물 id, 비우면 전부)
	"SellMaterials", -- 클라이언트 → 서버: 상점에서 장비 소재 팔기 (소재 id, 비우면 전부) (12-16)
	"ShopBuy", -- 클라이언트 → 서버: 상점에서 소모품 사기 (id, 개수) (12-10)
	"SettingsSave", -- 클라이언트 → 서버: 설정 저장 (표) (12-10)
	"CursePurify", -- 클라이언트 → 서버: 신전에서 저주 흔적 정화 (12-10)
	"StatsRequest", -- 클라이언트 → 서버: 스탯창 열 때 계산 결과 요청
	"StatsSnapshot", -- 서버 → 클라이언트: 세부 스탯 합계·출처·메인·전투 지수·전투 수치
	"SkillAction", -- 클라이언트 → 서버: 스킬 ("learn", id) / ("rankup", id)
	"QuestReport", -- 클라이언트 → 서버: 교관에게 퀘스트 보고
	"RequestAction", -- 클라이언트 → 서버: 주기 의뢰 ("accept"|"turnin"|"drop", 의뢰 id) — 12-18
	"DailyAction", -- 클라이언트 → 서버: 오늘의 목표·퀘스트 창 ("claim", 번호) / ("bonus") / ("pin", 키, 켜기, 기본 목록) — 12-19
	"BoxOpened", -- 서버 → 클라이언트 모두: 오늘의 상자를 열었다 (연 사람, { cf, tier, icon, text }) — 12-23 땅에 나타나 열리는 연출
	"QuestEvent", -- 클라이언트 → 서버: 초보자 퀘스트 사건 ("ui", "equip"|"bag") / ("talk", npcId) / ("firstWeapon", 무기 종류) — 12-10
	"CombatEvent", -- 서버 → 클라이언트: 전투 이벤트 (쿨타임·피해 숫자·이펙트·대시 등, 표 하나)
	"RunEvent", -- 서버 → 클라이언트: 던전 판 ({t="floor"}, {t="down"}, {t="revived"}, {t="end", reason, lostMs, lostEss})
	"RunAction", -- 클라이언트 → 서버: 던전 판 ("giveup" = 쓰러졌을 때 포기하고 광장으로)
	"EquipSync", -- 서버 → 클라이언트: 가진 장비·착용·소재 통째로 ({equipment, equipped, mats}) / 강화 결과({enhanceResult, uid, guarded, level})
	"ItemAction", -- 클라이언트 → 서버: 소모품 ("use", id, 바라보는 방향) / ("quick", 칸 1~2, id 또는 "")
	"CodexAction", -- 클라이언트 → 서버: 도감 ("sync") / ("models", {몬스터 id…} 그림용 모형 요청)
	"CodexSync", -- 서버 → 클라이언트: 도감 기록 ({kills, ess, done})
	"HallAction", -- 클라이언트 → 서버: 명예의 전당 ("info") 전당지기에게 기록 묻기
	"HallInfo", -- 서버 → 클라이언트: 명예의 전당 부문별 1등·내 기록 ({ {label, name, value, mine, unit} … })
	"EquipAction", -- 클라이언트 → 서버: 장비 ("equip", uid) / ("unequip", 부위) / ("craft", {mat, slot, kind}) / ("enhance", uid) / ("inherit", {from, to}) / ("discard", uid)
	"PartyAction", -- 클라이언트 → 서버: 파티 ("invite", userId) / ("accept"|"decline", 보낸 userId) / ("leave") / ("kick"|"leader", userId) / ("sync") — 12-11
	"PartySync", -- 서버 → 클라이언트: 파티 ({ members, leader, max }) / 초대 받음({ invite = { from, name, level, job, time } })
	"MatchAction", -- 클라이언트 → 서버: 던전 매칭 ("start", "normal"|"hard") / ("cancel") — 12-23
	"MatchSync", -- 서버 → 클라이언트: { state = "wait", mode, how, close, n, max, ids } / { state = "go" } / { state = "idle" }
	"BoardAction", -- 클라이언트 → 서버: 파티 모집 게시판 ("list") / ("post", 목표 번호, 레벨 범위 번호) / ("remove") / ("join", 올린 사람 userId) — 12-11
	"BoardSync", -- 서버 → 클라이언트: 모집 글 목록 { {leader, name, level, job, goal, min, max, n, max} … }
	"BountyAction", -- 클라이언트 → 서버: 현상수배소 ("open") / ("clear") — 12-11
	"BountySync", -- 서버 → 클라이언트: { list = 수배 순위, me = { mark, notoriety, bounty, cost, rank } }
	"TradeAction", -- 클라이언트 → 서버: 1:1 거래 ("request", userId) / ("accept"|"decline", 보낸 userId) / ("add", {k, uid|id|g, n}) / ("remove", 줄 번호) / ("gold", n) / ("ready", bool) / ("confirm") / ("cancel") — 12-11
	"TradeSync", -- 서버 → 클라이언트: 요청 받음({ request = {from, name, level, job, time} }) / 거래 상태({ trade = {...} }) / 끝({ closed = 이유 })
	"SoulShopAction", -- 클라이언트 → 서버: 영혼석 상점 ("buyStone", 상품 키) — 영혼석으로 사기(12-11 8단계)
	"MarketAction", -- 클라이언트 → 서버: 거래소 ("browse", {cat, sort, q}) / ("mine") / ("list", {k, uid|id|g, n, price}) / ("buy", 매물 id, 값) / ("cancel", 매물 id) / ("claim") — 12-11
	"MarketSync", -- 서버 → 클라이언트: { browse = {cat, list} } / { mine = {list, ess, claim, count} } / { refresh = true }
	"LookAction", -- 클라이언트 → 서버: 치장 ("wear", id) / ("off", 칸) / ("hide", 켤까) — 12-23
	"RaceEnhAction", -- 클라이언트 → 서버: 종족 강화 ("engrave", {el?, beast?}) / ("choose", "el"|"beast", 값) / ("rune", uid, 룬 종류 또는 "") — 12-10
}

local Remotes = {}

local folder: Folder
if RunService:IsServer() then
	folder = ReplicatedStorage:FindFirstChild("Remotes") :: Folder
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "Remotes"
		folder.Parent = ReplicatedStorage
	end
	for _, name in NAMES do
		if not folder:FindFirstChild(name) then
			local remote = Instance.new("RemoteEvent")
			remote.Name = name
			remote.Parent = folder
		end
	end
else
	folder = ReplicatedStorage:WaitForChild("Remotes") :: Folder
end

for _, name in NAMES do
	Remotes[name] = folder:WaitForChild(name) :: RemoteEvent
end

return Remotes
