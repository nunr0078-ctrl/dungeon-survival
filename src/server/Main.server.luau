-- 서버 시작점: 서비스들을 순서대로 켠다
local ReplicatedStorage = game:GetService("ReplicatedStorage")

require(ReplicatedStorage.Shared.Remotes) -- RemoteEvent 먼저 만든다

local PlayerData = require(script.Parent.PlayerData)
local RaceService = require(script.Parent.RaceService)
local JobService = require(script.Parent.JobService)
local CodeService = require(script.Parent.CodeService)
local ProductService = require(script.Parent.ProductService)
local MonsterService = require(script.Parent.MonsterService)
local CombatService = require(script.Parent.CombatService)
local Floor1Service = require(script.Parent.Floor1Service)
local DevCommands = require(script.Parent.DevCommands)
local GuildService = require(script.Parent.GuildService)
local TownNpcService = require(script.Parent.TownNpcService)
local AchievementService = require(script.Parent.AchievementService)
local EssenceService = require(script.Parent.EssenceService)
local ShopService = require(script.Parent.ShopService)
local StatService = require(script.Parent.StatService)
local SkillService = require(script.Parent.SkillService)
local QuestService = require(script.Parent.QuestService)
local DungeonRun = require(script.Parent.DungeonRunService)
local Floor2Service = require(script.Parent.Floor2Service)
local Floor3Service = require(script.Parent.Floor3Service)
local Floor4Service = require(script.Parent.Floor4Service)
local Floor4Hidden = require(script.Parent.Floor4Hidden)
local Floor5Service = require(script.Parent.Floor5Service)
local Floor5Mirror = require(script.Parent.Floor5Mirror)
local Floor6Service = require(script.Parent.Floor6Service)
local Floor6Hidden = require(script.Parent.Floor6Hidden)
local Floor6Doom = require(script.Parent.Floor6Doom)
local Floor7Service = require(script.Parent.Floor7Service)
local RiftService = require(script.Parent.RiftService)
local Floor8Service = require(script.Parent.Floor8Service)
local Floor9Service = require(script.Parent.Floor9Service)
local Floor9Hidden = require(script.Parent.Floor9Hidden)
local Floor10Service = require(script.Parent.Floor10Service)
local EquipmentService = require(script.Parent.EquipmentService)
local ConsumableService = require(script.Parent.ConsumableService)
local GearVisual = require(script.Parent.GearVisual)
local CodexService = require(script.Parent.CodexService)
local HallOfFameService = require(script.Parent.HallOfFameService)
local RaceEnhService = require(script.Parent.RaceEnhService)
local SettingsService = require(script.Parent.SettingsService)
local CurseService = require(script.Parent.CurseService)
local HardService = require(script.Parent.HardService)
local PartyService = require(script.Parent.PartyService)
local ServerService = require(script.Parent.ServerService)
local PvPService = require(script.Parent.PvPService)
local TradeService = require(script.Parent.TradeService)
local MarketService = require(script.Parent.MarketService)

require(script.Parent.BodyStandard).start() -- 12-18 밤: 몸 규격(머리만 아바타, 몸은 기본) — 장식·무기보다 먼저
RaceService.start() -- 데이터 로드 이벤트를 먼저 듣고
JobService.start()
CodeService.start()
ProductService.start()
MonsterService.start()
AchievementService.start(MonsterService, DungeonRun, PartyService) -- 업적(처치 감시 · 파티원 사망·부활)
CodexService.start(MonsterService) -- 도서관 도감(처치·정수 기록, 장 완성 보상)
EssenceService.start(MonsterService) -- 정수·마석 드롭, 신전
ShopService.start() -- 상점: 마석 팔기
StatService.start() -- 스탯창 계산 결과
SkillService.start() -- 스킬 배우기·랭크 올리기
CombatService.start()
DungeonRun.init() -- 던전 한 판: 최대 1시간·층·쓰러짐·파밍물
EquipmentService.start(MonsterService) -- 장비·소재 드롭, 착용, 대장간(제작·강화·승계)
PartyService.start() -- 7단계 파티: 초대·선점 경험치(12-11)
ServerService.start() -- 7단계 마을 서버 / 던전 서버 나누기(12-11): 포탈 → 던전 서버, 판 끝 → 원래 마을
ServerService.enterDungeon = Floor1Service.enter
require(script.Parent.SolidGround).start() -- 12-24 층마다 밑판(늘 들어와 있음) — 애초에 끝없이 떨어지지 않게
require(script.Parent.SafeSpot).start() -- 12-24 그래도 땅속에 끼이면 꺼내기(마지막 안전망)
require(script.Parent.MatchService).start() -- 12-23 포탈 앞 발판: 일반·하드 고르고 랜덤 매칭(최대 5초)·우리끼리 → 새 던전에 동시에
require(script.Parent.PartyFollow).start() -- 12-23 파티장이 들어가는 곳으로 파티원도 함께
PvPService.start(CombatService, MonsterService) -- 7단계 PvP(하드 던전만)·약탈자 낙인·현상금(12-11)
TradeService.start() -- 7단계 1:1 거래(마을에서만 · Lv 10부터 · 수수료 없음, 12-11)
MarketService.start() -- 7단계 거래소(모든 서버 · 값 정해 올리기 · 수수료 7%, 12-11)
HardService.start(MonsterService, EquipmentService) -- 9단계 하드 던전: 하드 전용 서버·몬스터 배율·네임드(12-11)
ConsumableService.start() -- 소모품 사용·빠른 칸 2개·횃불
GearVisual.start() -- 착용한 무기·방패를 손에 든다(임시 모양, 진짜 모델은 6.5단계)
require(script.Parent.ArmorVisual).start() -- 12-18 밤: 투구·갑옷·장갑·각반·장화·반지 3D 조각을 몸 부위에 붙인다
require(script.Parent.LookService).start() -- 12-23 치장: 옷 · 모자 · 등 장식 · 갑옷 숨기기
Floor1Service.damagePlayer = CombatService.damagePlayer
Floor1Service.statusPlayer = CombatService.applyPlayerStatus
DevCommands.start()
GuildService.start() -- 길드 앞 교관 4명
TownNpcService.start() -- 다른 건물 앞 NPC(상점·대장간·신전·거래소·현상수배소·도서관·명예의 전당)
do -- 12-10: 마을(광장 모델, 부품 약 600개)은 늘 받아 둔다 — 던전에서 돌아왔을 때 건물·가로등 불빛이 다시 내려받아지느라 한참 어둡던 문제
	local plaza = workspace:FindFirstChild("Plaza")
	if plaza and plaza:IsA("Model") then
		plaza.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	end
end
QuestService.start()
do -- 주기 의뢰(12-18 저녁): 30분마다 하나 · 최대 3개 · 교관 + 종족 강화 NPC
	local RequestService = require(script.Parent.RequestService)
	RequestService.floorOf = function(p: Player): number?
		local run = DungeonRun.get(p)
		return run and run.floor or nil
	end
	table.insert(MonsterService.killListeners, function(_rec, rewardees)
		for p in rewardees or {} do
			RequestService.onKill(p)
		end
	end)
	RequestService.start()
end
do -- 오늘의 목표(12-19): 아침 6시 새로 3개 · 퀘스트 창 고정 핀
	local DailyService = require(script.Parent.DailyService)
	table.insert(MonsterService.killListeners, function(rec, rewardees)
		local def = rec and rec.def
		local strong = (rec and rec.elite) or (def and (def.boss or def.rank == "elite" or def.rank == "guardian"))
		for p in rewardees or {} do
			if DungeonRun.inRun(p) then
				DailyService.bump(p, "kill", 1)
				if strong then
					DailyService.bump(p, "elite", 1)
				end
			end
		end
	end)
	table.insert(DungeonRun.finishListeners, function(p: Player, reason: string)
		if reason == "wait" or reason == "clear" or reason == "timeout" then
			DailyService.bump(p, "run", 1)
		end
	end)
	DailyService.start()
	require(script.Parent.AttendanceService).start() -- 12-23 출석 7일
end
do -- 메인 퀘스트(12-23): Lv 10·20·30·40·50 묶음 + 사이 작은 부름
	local MainQuestService = require(script.Parent.MainQuestService)
	MainQuestService.start(MonsterService, DungeonRun)
	require(script.Parent.RiftOpen).wanted = MainQuestService.wantsRift
end
RaceEnhService.dungeonCheck = DungeonRun.inRun
RaceEnhService.start() -- 종족 고유 강화(12-10): 종족 NPC에게 단계 새기기 · 종족 액티브 · 던전의 영혼수·정령
SettingsService.start() -- 설정 저장(12-10 설정 창)
CurseService.start() -- 저주 흔적·신전 정화(12-10)
-- 저주 흔적을 남기는 것들: 몹 저주(주술 낙인·늪의 저주·저주의 돌) · 2층 밴시 「원한의 징표」(그 밴시마다 한 번)
local Curses = require(game:GetService("ReplicatedStorage").Shared.Config.Curses)
MonsterService.onCurse = function(p: Player, id: string)
	local c = Curses.MONSTER[id]
	CurseService.hex(p, c and c.name or "저주")
end
MonsterService.onGrudge = function(p: Player, rec)
	if typeof(p) == "Instance" and p:IsA("Player") then
		CurseService.add(p, "원한의 징표", "Grudge" .. tostring(rec))
	end
end
PlayerData.start() -- 그다음 플레이어 데이터를 불러온다
HallOfFameService.start() -- 명예의 전당: 부문별 1등 석상(전 서버 통합, 1시간마다 갱신)
Floor1Service.start() -- 1층 수정동굴: 서버마다 새 지형 (몇 초 걸림)
Floor2Service.start() -- 2층(고블린 숲): 판마다 새 숲, 1층 북쪽 포탈과 연결
Floor3Service.start() -- 3층 순례자의 길: 2층 네 지역의 3층 포탈과 연결
Floor4Hidden.init(Floor4Service) -- 4층 히든 필드 3종(특수 단계)
Floor4Service.start() -- 4층 천공의 탑: 3층 마녀의 숲 한가운데 포탈과 연결
Floor3Service.onFourthFloor = Floor4Service.enter
Floor5Mirror.init(Floor5Service) -- 5층 히든 필드 불의 거울(밀라로든의 거울)
Floor5Service.start() -- 5층 대마경: 4층 10단계 5층 포탈과 연결
Floor4Service.onFifthFloor = Floor5Service.enter
Floor6Hidden.init(Floor6Service) -- 6층 히든 필드 아틀란테(그랜드록 → 지저섬)
Floor6Doom.init(Floor6Service) -- 6층 해골섬 카타코마 → 히든 필드 종말의 기억
Floor6Service.start() -- 6층 대해: 5층 망령의 협곡 6층 포탈과 연결(12-03 형태만)
Floor5Service.onSixthFloor = Floor6Service.enter
Floor7Service.start() -- 7층 암흑대륙·아이스록: 6층 항로의 끝 포탈 / 그랜드록 동쪽 빙해와 연결(12-03 형태만)
Floor6Service.onSeventh = Floor7Service.enter
RiftService.start() -- 균열(미궁 속 미궁): 8층부터
Floor8Service.start() -- 8층 여명의 땅: 7층 용의 심처·빙하의 눈 바닥 포탈과 연결, 늘 균열 하나(12-03 형태만)
Floor7Service.onEighth = Floor8Service.enter
Floor9Service.start() -- 9층 별무덤: 8층 균열 클리어 포탈(9층으로)과 연결, 운석·기가제르오스·특수 보스(12-03 형태만)
Floor8Service.onNinth = Floor9Service.enter
Floor9Hidden.start() -- 9층 히든 필드: 정령의 문 → 이터널 홀(네 지대·원시 정령) → [토성체] → 원시 정령의 땅(12-03 형태만)
Floor10Service.start() -- 10층 심연: 함정 다리 → 계층군주 녹타르 → 심연의 문 → 무리마다 「심연의 방」 → 클리어(12-03 형태만)
Floor9Service.onTenth = Floor10Service.enter
local RiftGuardians = require(script.Parent.RiftGuardians)
local RiftOpen = require(script.Parent.RiftOpen)
RiftGuardians.start() -- 1~7층 균열 수호자 패턴·장식·특수 규칙(12-03 밤 형태만)
require(script.Parent.TreasureService).start() -- 희귀 보물 13종 · 미믹(12-04 형태만)
RiftOpen.init({ -- 1~7층 균열: 판마다 층에 처음 들어설 때 3%, 클리어 포탈은 다음 층/열린 자리
	Floor1 = Floor1Service, Floor2 = Floor2Service, Floor3 = Floor3Service, Floor4 = Floor4Service,
	Floor5 = Floor5Service, Floor6 = Floor6Service, Floor7 = Floor7Service, Floor8 = Floor8Service,
})
