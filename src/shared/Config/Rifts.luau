-- 균열(미궁 속 미궁) 설정 — 12-03 8층부터 (형태만: 지형·효과·부품은 나중에 다시 만든다)
--
-- 원작 근거 (나무위키 설정/미궁·몬스터·정수, 겜바바 아카이브)
--   · 각 계층에 있는 인스턴스 던전. 균열이 열리면 지진이라도 난 듯 땅이 흔들리며 포탈이 생긴다
--   · 일반 필드에 없는 정예가 나오고 정수 드랍률이 기하급수적으로 오른다. 나가는 법은 오직 하나 — 수호자를 잡고 포탈로
--   · 균열이면 한 층 위 난이도가 평균(8층 균열 = 9층 난이도). 8층부터 모든 균열 수호자가 상위 변이종
--   · 수호자: 정수 33%(무지개, 스탯 1.5배·액티브 전부), 잡으면 추가 경험치 +3, 8층 이상은 상위 수호자 처치 보너스 +5
--   · 수호자는 패턴이 딱 정해져 있다 — HP가 깎이거나 주변 장치를 작동시키는 등 구간을 넘기지 않으면 같은 행동을 반복
--   8층 균열
--   · 빛의 도시 칼헤움 — 수호자 「천계의 창지기 밀라옐」(2등급 타이타누스종, 마지막 보스방). 곁에 천공 마법진과 수호천사.
--     1페이즈 [재귀]만, 2페이즈부터 [빛의 가호]와 [혜성분열](하늘 위로 창이 수십 갈래로 나뉘어 비처럼 쏟아진다),
--     3페이즈 광폭화 [강림](빛의 날개가 돋아 비행, 빛의 정령을 불러들인다)
--   · 적룡의 심처 — 사방이 불에 타오르는 균열. 4챕터. 3챕터는 보스룸 직전 흑색 대리석 통로(4등급 용암거인),
--     4챕터 수호자 1등급 레드 드래곤(드래곤 공통 스킬 전부, 브레스 [붉은 숨결] — 웬만해서는 즉사기)
--   · 네크로폴리스 — 99% 불사종
--   · 왕의 둥지 — 와이번이나 새대가리 등 비행하는 몬스터가 많다
--   · 서리군주의 궁전 — 바바리안 족장도 젊을 때 들어갔다가 죽을 뻔한 곳. 서리군주의 정수
--   · 이블루스 — 8층 균열 수호자 중 하나(2등급). 정수 액티브 [이교 제단]: 단 한 번 제단을 만들고, 죽으면 그 위에서 최대 3번 부활
--   9층 균열
--   · 지옥성 — 수호자 「타우르부르드」(1등급, 지옥성 안에서만 나온다). 정수는 패시브가 없는 대신 액티브가 일곱 개
--   · 라망시스 — 9층 균열에서도 보통 방법으론 못 찾는 몬스터, 균열 안에 숨겨진 히든 피스로만 마주친다
--   · 심연어 — 9층 균열에서 처음 발견된 9등급(정수가 역사상 가장 비싸게, 32억 스톤에 팔렸다)
--   · 헬 하운드(6등급, 호랑이만 한 눈 넷 달린 들개, 온몸이 검은 불꽃) · 지옥 수호병(6등급, 이름만)
--
-- 설계
--   · 챕터 수·방 크기·몬스터 구성(원작에 없는 칸), 챕터를 다 잡아야 다음 문이 열린다
--   · 이블루스는 네크로폴리스 수호자로 배정(원작은 어느 균열인지 미상). 왕의 둥지 수호자 「와이번 로드」, 서리군주 등급(2)은 설계
--   · 천공 마법진: 서 있는 동안 밀라옐이 받는 피해 −40%. 이교 제단: 부수기 전엔 이블루스가 그 위에서 부활
--   · 레드 드래곤 [붉은 숨결]: 길게 숨을 모은 뒤 부채꼴 — 기둥 뒤에 숨으면 막힌다
--   · 수호자 체력은 레이드(근처 인원수만큼, 7층과 같은 규칙)
--   · 수호자 보너스 경험치: 1점 = 다음 레벨까지 필요한 경험치의 5%(8층 이상 +5 → 25%)
--   · 균열 몬스터 정수 드롭 ×3(「기하급수적으로」), 마석 ×1.5
--   · 지옥성: 챕터 구성, 헬 하운드·지옥 수호병·심연어를 지옥성에(원작은 어느 균열인지 미상), 지옥 기사(2등급) 새로,
--     라망시스 히든 피스 = 고문의 회랑 기둥 가운데 하나(「부수기」로 찾는다), 필드 효과 화염 내성 −30,
--     타우르부르드 = 지옥의 황소(모습·패턴·일곱 액티브 이름 전부 설계)
--
-- 1~7층 균열 (12-03 밤, 형태만) — 원작 근거: 나무위키 설정/미궁 「균열」·설정/몬스터·설정/정수
--   · 열리는 법(원작): 층마다 무작위 위치에 포탈, 쿨타임(1층 최소 2주기, 자연 생성은 3일 차 이후), 1층은 2층 8등급 마석을 기념비에 바치면 강제로
--     → 설계(12-03 사용자 확정): 판마다 층에 처음 들어설 때 3% 확률로 그 층 균열 하나가 플레이어 곁에 지진과 함께 열린다. 마석 바치기는 뺌
--   · 1층(넷, 원작): 핏빛성채(망자의 땅 8등급 마석 · 외곽 검문소 데드맨 → 도개교 방어 → 외성벽 시가지 → 지하 감옥 중간 보스 시체골렘 →
--     영주성 악마 숭배실, 수호자 저주받은 기사 블라터(데스나이트 6등급, [원한]: 치유·재생 대폭 감소) / 매우 낮은 확률로 뱀파이어 공작 캠보르미어(5))
--     빙하굴(문지기 예티 → 얼음 동굴 서리 늑대 → 토템 웨이브 끝에 상위 변이종 예티 → 지하수맥 [저체온증] 민첩 −30·받는 냉기 피해 2배 →
--     얼음 기둥의 아이스 오크 셋 → 수호자 폭군 타룬바스(7등급 라이칸스로프, 얼음몽둥이, 전격에 약함) / 변종 타락한 짐승 키르뒤(5등급 트롤))
--     녹색 탄광(고블린 광부 → 무너진 다리·중간 보스 고블린 폭탄병(6) → 원형 계단 → 50m 공동의 킹 슬라임(6))
--     강철의 묘(금속 복도·함정 → 머미·배리드언·수호자의 눈·철기병·아이언 리자드맨 → 강철의 분묘 철인 일디움(6))
--   · 2층 총포 사막(바위사막에서만): [필드 효과 - 총포 사막] 원거리 관통력 +1000%, 권총 든 코볼트 총잡이(8)·캐논 골렘(7)·웨스트 샌드맨(7)
--   · 3층 백색신전: 석실 스테이지 — 첫 석실 청갑 거신병, 방을 깰 때마다 캐릭터에 상태 이상·다음 몬스터에 영구 버프,
--     백갑 수호병·녹갑 탐사병·은실의 예언병·청백궁 심판자(6), 수호자 종말의 기사(5등급 상위 변이종, 혼령마 [종복] → 지상전·5등급 이하
--     랜덤 정수 스킬 → [기사도] 장비를 부수고 생명력 회복 → [거대화]), 수호자 방은 수풀·과실나무가 있는 인공 정원 돔
--   · 4층: 황금 유적(돈이 쏟아져 나온다, 수호자 황금독니 칼피온 4등급) · 도플갱어 숲(그림자 동굴 하위 개체(마석 없음) → 숲의 중간 보스
--     만티코어·이각수·큘베스(5) → 그림자 제단 → 싱크홀 아래 꼬마 모습의 도플갱어: 봉인 해제율, [자가복제], [바꿔치기], 죽을 때 [결정화]
--     마법 피해 −99%·물리 −90%). 원작 「25 스테이지 이상에서만」은 우리 탑(10단계)에 맞지 않아 뺌
--   · 5층: 불타는 숲(화주 피아닐 4등급 라바로드 — [재의 낙인] 스킬을 쓰면 화염 피해, [잿불의 종] 소환) · 빛의 틈새(지옥거인 헤르쟈 4등급
--     키클롭스 — [파동 연결]) · 영혼의 요새(유니크, 영혼지기 하우시엘 4등급 — 미궁형, 공략 시간에 비례해 강해짐, [방어체계] 마력포·마물,
--     마석 셋을 부수며 미로 → 저택 → 지렁이 몸속 → 피라미드 위 눈깔 마석) · 낙원의 섬(동굴 휴머라이트(5) → 수로 → 검붉은 샘의 일루마니카
--     (4등급 상위 변이종) → 종유석 공동의 몽상가 모르티스(3등급, [꿈의 왕국] 필드가 4번 바뀐다))
--   · 7층 발란티스의 묘궁(암흑대륙): 정예 떼 — 발란티스 해결사(7)·기사(6)·빙괴(6)·프로즌 미믹(6)·마법사(5)·궁정 기사(4),
--     수호자 몰락의 별 발란티스(2등급: 불 속성 외에는 공격이 통하지 않음, 50% 미만 2페이즈 토해 낸 양만큼 병사 소환·숫자만큼 강화,
--     3페이즈 화염 면역 대신 모든 내성 크게 하락·흑색 불꽃 광역, [영면을 거부하는 자] 0%가 되면 하늘에 '별' 토템 — 부수기 전엔 면역)
-- 설계(1~7층)
--   · 챕터 수·방 크기·무리 구성·중간 보스 자리, 웨이브 수(원작 30분·9웨이브 → 3웨이브), 필드 효과 수치(저체온증 = 냉기 내성 −100·이동 −15%)
--   · 총포 사막 수호자(원작 미상) → 「총잡이 두목 코볼트」, 황금 유적 잡몹(원작 미상) → 황금 골렘·황금 풍뎅이, 빛의 틈새 잡몹 → 틈새의 빛 정령
--   · 특수 규칙은 하나씩(12-03 사용자 확정): 백색신전 = 방을 깰 때마다 「신전의 저주」 쌓임·다음 방 몬스터 +10%, 도플갱어 숲 = 봉인 해제율,
--     낙원의 섬 = 동굴 루트(수호자)만, 영혼의 요새 = 시간에 비례해 강해짐 + 마석 셋. 팀 경쟁·30인 생존은 7단계(멀티) 때
--   · 변종 수호자(원작 「아주 드문 확률」): 캠보르미어·키르뒤 5%, 7층 가챠본 10%(12-02 결정: 7층 균열 희귀 수호자)
--   · 클리어 포탈: 다음 층(1층 균열은 마석을 바치는 2층 지역으로) / 이 층(들어온 자리)
local Rifts = {}

Rifts.SLOTS = { -- 균열 인스턴스 자리(빈 곳 → 끝난 곳 순). 8·9층 균열이 늘 하나씩 쓰므로 1~7층 몫으로 셋 더(12-03 밤)
	Vector3.new(12500, 0, 6000), Vector3.new(12500, 0, 9000), Vector3.new(12500, 0, 12000),
	Vector3.new(12500, 0, 15000), Vector3.new(12500, 0, 18000), Vector3.new(12500, 0, 21000),
}
Rifts.CHANCE = 0.03 -- 1~7층: 판마다 층에 처음 들어설 때 이 확률로 균열이 열린다(12-03 사용자 확정)
Rifts.QUEST_CHANCE = 0.15 -- 메인 퀘스트 「균열 한 번 들어가기」를 하는 동안(12-23 사용자 「100프로는 아니고 한 15퍼」): 1·3·4·5층을 지나면 한 판에 약 48%, 세 판이면 86% · 8층엔 늘 하나
Rifts.OPEN_DELAY = 6 -- 층에 들어선 뒤 이만큼 지나 지진과 함께 열린다(초)
Rifts.TEMPLE = { curse = 0.05, buff = 0.1 } -- 백색신전: 방마다 「신전의 저주」(공격 −5%·받는 피해 +5% 누적) · 다음 방 몬스터 +10%
Rifts.SLOT_BOX = { hx = 220, z0 = -60, z1 = 900 } -- 슬롯 하나가 차지하는 칸(입구 = 슬롯 원점, 안쪽 = +Z)
Rifts.CORRIDOR = { w = 18, l = 26 }
Rifts.LOOT = { essence = 3, manastone = 1.5 }
Rifts.GUARDIAN_BONUS = { default = 3, deep = 5, deepFrom = 8 } -- 원작: 수호자 +3, 8층 이상 +5
Rifts.BONUS_PER_POINT = 0.05 -- 설계: 1점 = 다음 레벨까지 경험치의 5%
-- 균열석(12-10): 균열 수호자를 잡으면 때린 사람마다 이 확률로(원작: 수호자가 정수·넘버스·균열석을 떨굼). 8층부터 1~2개. 종족 강화 6단계 재료
Rifts.RIFT_STONE = { chance = 0.6, count = { 1, 1 }, deepCount = { 1, 2 } }
Rifts.CLEANUP = 240 -- 클리어 뒤 이만큼 지나면 남은 사람을 8층으로 내보내고 지운다(초)

-- kind: 방 분위기(빌더가 쓰는 장식) · packs = { {몬스터 id = {최소, 최대}} … } 방에 들어서면 나온다
Rifts.list = {
	KALHEUM = {
		name = "빛의 도시 칼헤움", floor = 8,
		floorColor = Color3.fromRGB(228, 222, 206), wall = Color3.fromRGB(214, 204, 176), accent = Color3.fromRGB(250, 214, 120),
		chapters = {
			{ name = "빛의 거리", w = 76, l = 90, deco = "city", packs = { { LightSpirit = { 3, 4 }, GuardianAngel = { 1, 1 } } } },
			{ name = "성소의 계단", w = 76, l = 90, deco = "city", packs = { { GuardianAngel = { 2, 2 }, LightSpirit = { 2, 3 } } } },
			{ name = "천공의 제단", w = 120, l = 120, boss = "Milayel", deco = "altar",
				devices = { { id = "SkyCircle", at = Vector3.new(-30, 0, 20) }, { id = "SkyCircle", at = Vector3.new(30, 0, 20) } },
				adds = { GuardianAngel = 2 } },
		},
	},
	REDDRAGON = {
		name = "적룡의 심처", floor = 8,
		floorColor = Color3.fromRGB(58, 34, 28), wall = Color3.fromRGB(70, 40, 32), accent = Color3.fromRGB(255, 110, 40), lava = true,
		chapters = {
			{ name = "불타는 동굴", w = 76, l = 86, deco = "cave", packs = { { Drake = { 3, 4 } } } },
			{ name = "용암 강", w = 80, l = 96, deco = "cave", packs = { { Drake = { 2, 3 }, LavaGiant = { 1, 1 } } } },
			{ name = "흑색 대리석 통로", w = 44, l = 120, deco = "marble", packs = { { LavaGiant = { 2, 2 } } } }, -- 원작: 보스룸 직전 통로, 4등급 용암거인
			{ name = "적룡의 둥지", w = 130, l = 130, boss = "RedDragon", deco = "lair", cover = 6 },
		},
	},
	NECROPOLIS = {
		name = "네크로폴리스", floor = 8,
		floorColor = Color3.fromRGB(70, 70, 76), wall = Color3.fromRGB(56, 54, 62), accent = Color3.fromRGB(120, 220, 160),
		chapters = {
			{ name = "무덤 거리", w = 80, l = 90, deco = "graves", packs = { { BoneDragonian = { 1, 2 }, WraithKnight = { 1, 2 } } } },
			{ name = "납골당", w = 70, l = 90, deco = "crypt", packs = { { Lich = { 2, 2 }, WraithKnight = { 1, 1 } } } },
			{ name = "이교 제단", w = 116, l = 116, boss = "Ebilus", deco = "crypt" },
		},
	},
	KINGSNEST = {
		name = "왕의 둥지", floor = 8,
		floorColor = Color3.fromRGB(120, 106, 84), wall = Color3.fromRGB(104, 92, 76), accent = Color3.fromRGB(230, 200, 140),
		chapters = {
			{ name = "깎아지른 절벽길", w = 64, l = 100, deco = "cliff", packs = { { Wyvern = { 2, 3 } } } },
			{ name = "둥지 언덕", w = 84, l = 90, deco = "nest", midboss = "Inmyeonjo", packs = { { Wyvern = { 3, 4 } } } }, -- 인면조: 원작 2등급 필드 보스 → 중간 보스(12-04)
			{ name = "왕의 둥지", w = 124, l = 124, boss = "WyvernLord", deco = "nest" },
		},
	},
	FROSTLORD = {
		name = "서리군주의 궁전", floor = 8, frostRes = -50, -- 설계 필드 효과: 냉기 내성 −50
		floorColor = Color3.fromRGB(196, 222, 238), wall = Color3.fromRGB(150, 190, 220), accent = Color3.fromRGB(160, 230, 255),
		chapters = {
			{ name = "얼어붙은 회랑", w = 60, l = 100, deco = "ice", packs = { { FrostKnight = { 1, 2 }, TaintedSnowSpirit = { 2, 2 } } } },
			{ name = "왕좌 앞뜰", w = 84, l = 90, deco = "ice", packs = { { FrostKnight = { 2, 2 }, Lich = { 1, 1 } } } },
			{ name = "얼음 왕좌", w = 120, l = 120, boss = "FrostLord", deco = "throne" },
		},
	},
	HELLCASTLE = {
		name = "지옥성", floor = 9, res = { fire = -30 }, -- 설계 필드 효과: 화염 내성 −30
		floorColor = Color3.fromRGB(46, 26, 26), wall = Color3.fromRGB(56, 30, 30), accent = Color3.fromRGB(255, 70, 40), lava = true,
		chapters = {
			{ name = "불타는 성문", w = 80, l = 90, deco = "cave", packs = { { HellHound = { 4, 5 }, HellGuard = { 2, 3 } } } },
			{ name = "고문의 회랑", w = 50, l = 120, deco = "hellhall", hidden = "Ramansis", packs = { { HellGuard = { 2, 3 }, HellKnight = { 1, 1 } } } },
			{ name = "검은 해자", w = 84, l = 96, deco = "moat", rare = { id = "Nibarok", chance = 0.3 }, packs = { { HellKnight = { 2, 2 }, HellHound = { 2, 3 }, Abyssfish = { 3, 4 } } } },
			{ name = "지옥성 왕좌", w = 130, l = 130, boss = "Taurburd", deco = "hellthrone" },
		},
	},
}
-- 1~7층 균열(12-03 밤, 형태만). 챕터 칸: midboss(무리와 함께 나오는 중간 보스, 정예 없음) · waves(무리를 이만큼 다시) ·
--   waveBoss(마지막 웨이브에 함께) · variant(낮은 확률로 바뀌는 수호자) · noElite. 균열 칸: region(그 지역에서만) · nextDir(1층 → 2층 지역) ·
--   res/moveMult(필드 효과) · fieldNote · loot(정수·마석 배수 바꾸기) · temple/doppel/soulFort(특수 규칙 하나씩)
local RIFTS_1_7 = {
	BLOODCASTLE = {
		name = "핏빛성채", floor = 1, nextDir = "S",
		floorColor = Color3.fromRGB(70, 46, 44), wall = Color3.fromRGB(58, 36, 36), accent = Color3.fromRGB(220, 50, 50),
		chapters = {
			{ name = "외곽 검문소", w = 70, l = 80, deco = "castle", packs = { { Deadman = { 3, 4 }, SoldierDeadman = { 2, 3 }, CommanderDeadman = { 1, 1 } } } },
			{ name = "도개교", w = 50, l = 90, deco = "moat", waves = 3, packs = { { Deadman = { 4, 5 }, SoldierDeadman = { 1, 2 } } } }, -- 원작: 도개교가 내려올 때까지 버틴다
			{ name = "외성벽 시가지", w = 80, l = 90, deco = "castle", packs = { { SkeletonArcher = { 2, 3 }, SkeletonMage = { 1, 2 }, Ghoul = { 3, 4 }, Deathfiend = { 1, 1 } } } },
			{ name = "지하 감옥", w = 64, l = 90, deco = "crypt", midboss = "CorpseGolem", packs = { { SkullRat = { 2, 3 }, Banshee = { 1, 1 }, ChimeraWolf = { 1, 1 }, GhoulLord = { 1, 1 } } } },
			{ name = "악마 숭배실", w = 110, l = 110, boss = "Blatter", variant = { id = "Camborimer", chance = 0.05 }, deco = "crypt", adds = { GargoyleStatue = 2, BoneKnight = 1 } },
		},
	},
	GLACIERCAVE = {
		name = "빙하굴", floor = 1, nextDir = "E", res = { frost = -100 }, moveMult = 0.85, fieldNote = "필드 효과 · 빙하굴 · 저체온증",
		floorColor = Color3.fromRGB(206, 226, 240), wall = Color3.fromRGB(150, 186, 214), accent = Color3.fromRGB(150, 220, 255),
		chapters = {
			{ name = "얼어붙은 호수", w = 76, l = 90, deco = "ice", packs = { { Yeti = { 1, 1 }, FrostWolf = { 3, 4 } } } },
			{ name = "얼음 동굴", w = 60, l = 100, deco = "ice", packs = { { FrostWolf = { 4, 5 } } } },
			{ name = "토템", w = 90, l = 90, deco = "ice", waves = 3, waveBoss = "Katumba", packs = { { FrostWolf = { 3, 4 }, SaberTiger = { 1, 1 }, IceGolem = { 1, 1 } } } },
			{ name = "지하수맥", w = 70, l = 100, deco = "cave", packs = { { SaberTiger = { 1, 1 }, Wormstone = { 1, 1 }, Owlbear = { 1, 1 }, IceOrc = { 2, 2 }, IceOrcShaman = { 1, 1 } } } },
			{ name = "얼음 공동", w = 110, l = 110, boss = "Tarunbas", variant = { id = "Kirdui", chance = 0.05 }, deco = "ice", adds = { FrostWolf = 2 } },
		},
	},
	GREENMINE = {
		name = "녹색 탄광", floor = 1, nextDir = "N",
		floorColor = Color3.fromRGB(58, 62, 48), wall = Color3.fromRGB(70, 66, 52), accent = Color3.fromRGB(120, 230, 110),
		chapters = {
			{ name = "갱도", w = 40, l = 110, deco = "mine", packs = { { GoblinMiner = { 4, 5 } } } },
			{ name = "무너진 다리", w = 70, l = 90, deco = "mine", midboss = "GoblinBomber", packs = { { GoblinMiner = { 2, 3 }, MineralSlime = { 2, 2 }, HobgoblinMiner = { 1, 1 }, CopperGolem = { 1, 1 } } } },
			{ name = "원형 계단", w = 76, l = 76, deco = "mine", packs = { { HobgoblinMiner = { 2, 2 }, CopperGolem = { 1, 2 }, MineralSlime = { 2, 3 } } } },
			{ name = "50m 공동", w = 120, l = 120, boss = "KingSlime", deco = "cave", adds = { Slime = 4 } },
		},
	},
	STEELTOMB = {
		name = "강철의 묘", floor = 1, nextDir = "W",
		floorColor = Color3.fromRGB(70, 72, 78), wall = Color3.fromRGB(90, 92, 100), accent = Color3.fromRGB(230, 200, 120),
		chapters = {
			{ name = "금속 복도", w = 36, l = 110, deco = "tomb", packs = { { Mummy = { 4, 5 }, Buriedan = { 1, 2 } } } },
			{ name = "함정 회랑", w = 40, l = 110, deco = "tomb", traps = 5, packs = { { GuardianEye = { 2, 3 }, Mummy = { 2, 3 } } } },
			{ name = "묘실 앞", w = 70, l = 80, deco = "tomb", packs = { { IronCavalry = { 1, 2 }, IronLizardman = { 2, 2 }, Buriedan = { 1, 1 } } } },
			{ name = "강철의 분묘", w = 100, l = 100, boss = "Ildium", deco = "tomb", traps = 6 },
		},
	},
	GUNDESERT = {
		name = "총포 사막", floor = 2, region = "W", fieldNote = "필드 효과 · 총포 사막 · 원거리 관통력",
		floorColor = Color3.fromRGB(214, 186, 132), wall = Color3.fromRGB(190, 160, 110), accent = Color3.fromRGB(255, 210, 120),
		chapters = {
			{ name = "모래 언덕", w = 100, l = 100, deco = "dunes", packs = { { KoboldGunner = { 3, 4 } } } },
			{ name = "총잡이 협곡", w = 70, l = 110, deco = "dunes", packs = { { KoboldGunner = { 2, 3 }, WestSandman = { 1, 2 } } } },
			{ name = "포대", w = 100, l = 90, deco = "dunes", packs = { { CannonGolem = { 1, 2 }, KoboldGunner = { 2, 2 }, WestSandman = { 1, 1 } } } },
			{ name = "무법자의 소굴", w = 110, l = 110, boss = "GunBoss", deco = "dunes", adds = { KoboldGunner = 2 } },
		},
	},
	WHITETEMPLE = {
		name = "백색신전", floor = 3, temple = true,
		floorColor = Color3.fromRGB(236, 234, 228), wall = Color3.fromRGB(226, 224, 216), accent = Color3.fromRGB(120, 180, 255),
		chapters = {
			{ name = "안개 석실", w = 70, l = 80, deco = "temple", packs = { { BlueGiant = { 1, 1 } } }, noElite = true },
			{ name = "백갑 석실", w = 70, l = 80, deco = "temple", packs = { { WhiteArmorGuard = { 2, 3 } } } },
			{ name = "녹갑 석실", w = 70, l = 80, deco = "temple", packs = { { GreenArmorScout = { 2, 3 } } } },
			{ name = "은실 석실", w = 70, l = 80, deco = "temple", packs = { { SilverProphet = { 2, 2 }, WhiteArmorGuard = { 1, 1 } } } },
			{ name = "청백궁 석실", w = 70, l = 80, deco = "temple", packs = { { BlueWhiteJudge = { 2, 2 }, GreenArmorScout = { 1, 1 } } } },
			{ name = "정원 돔", w = 120, l = 120, boss = "DoomKnight", deco = "garden" },
		},
	},
	GOLDRUIN = {
		name = "황금 유적", floor = 4, loot = { essence = 3, manastone = 5 }, -- 원작: 돈이 쏟아져 나온다 → 마석 ×5(설계)
		floorColor = Color3.fromRGB(150, 122, 60), wall = Color3.fromRGB(176, 146, 70), accent = Color3.fromRGB(255, 214, 90),
		chapters = {
			{ name = "황금 회랑", w = 60, l = 100, deco = "marble", packs = { { GoldGolem = { 1, 2 }, GoldScarab = { 3, 4 } } } },
			{ name = "보물고", w = 90, l = 90, deco = "gold", packs = { { GoldScarab = { 4, 5 }, GoldGolem = { 1, 2 } } } },
			{ name = "황금 제단", w = 110, l = 110, boss = "Kalpion", deco = "gold", adds = { GoldScarab = 3 } },
		},
	},
	DOPPELFOREST = {
		name = "도플갱어 숲", floor = 4, doppel = true,
		floorColor = Color3.fromRGB(40, 54, 40), wall = Color3.fromRGB(30, 40, 30), accent = Color3.fromRGB(170, 120, 255),
		chapters = {
			{ name = "그림자 동굴", w = 70, l = 100, deco = "cave", packs = { { DoppelSpawn = { 4, 5 } } } },
			{ name = "숲", w = 110, l = 110, deco = "forest", packs = { { Manticore = { 1, 1 }, Bicorn = { 1, 1 }, Kulbes = { 1, 1 } } }, noElite = true },
			{ name = "그림자 제단", w = 90, l = 90, deco = "forest", packs = { { DoppelSoldier = { 3, 4 } } } },
			{ name = "싱크홀 아래", w = 110, l = 110, boss = "Doppelganger", deco = "cave" },
		},
	},
	BURNINGFOREST = {
		name = "불타는 숲", floor = 5, lava = true, res = { fire = -30 },
		floorColor = Color3.fromRGB(56, 36, 30), wall = Color3.fromRGB(70, 40, 30), accent = Color3.fromRGB(255, 120, 40),
		chapters = {
			{ name = "타오르는 숲길", w = 80, l = 100, deco = "forest", packs = { { FlameWolf = { 3, 4 }, FireDead = { 2, 2 } } } },
			{ name = "잿불 늪", w = 90, l = 90, deco = "cave", packs = { { Salamander = { 2, 2 }, HellFlame = { 1, 1 }, FlameWolf = { 1, 2 } } } },
			{ name = "화주의 제단", w = 110, l = 110, boss = "Pianil", deco = "cave" },
		},
	},
	LIGHTRIFT = {
		name = "빛의 틈새", floor = 5,
		floorColor = Color3.fromRGB(200, 196, 220), wall = Color3.fromRGB(170, 164, 200), accent = Color3.fromRGB(230, 220, 255),
		chapters = {
			{ name = "갈라진 빛", w = 80, l = 100, deco = "city", packs = { { RiftLight = { 3, 4 } } } },
			{ name = "빛의 회랑", w = 70, l = 100, deco = "city", packs = { { RiftLight = { 2, 3 }, Bicorn = { 1, 1 } } } },
			{ name = "틈새의 끝", w = 120, l = 120, boss = "Herja", deco = "altar" },
		},
	},
	SOULFORT = {
		name = "영혼의 요새", floor = 5, soulFort = true, weight = 0.5, -- 유니크 균열(원작: 특정 조건) → 다른 5층 균열보다 덜 나온다(설계)
		floorColor = Color3.fromRGB(40, 36, 58), wall = Color3.fromRGB(56, 50, 80), accent = Color3.fromRGB(180, 140, 255),
		chapters = {
			-- 방마다 「영혼의 마석」(원작: 수박 크기 마석 → 두 번째 마석 → 심장 형태 마석)을 부숴야 다음 길. 그동안 [방어체계] 마력포가 쏜다
			{ name = "미로 · 첫 번째 마석", w = 90, l = 100, deco = "maze", noElite = true, packs = { { SoulCore = { 1, 1 }, RiftLight = { 2, 2 } } } },
			{ name = "저택의 복도 · 두 번째 마석", w = 60, l = 110, deco = "mansion", noElite = true, packs = { { SoulCore = { 1, 1 }, Humerite = { 2, 3 } } } },
			{ name = "지렁이의 몸속 · 심장 마석", w = 70, l = 110, deco = "flesh", noElite = true, packs = { { SoulCore = { 1, 1 }, Humerite = { 2, 2 }, Kulbes = { 1, 1 } } } },
			{ name = "투명한 계단", w = 120, l = 120, boss = "Hausiel", deco = "void" },
		},
	},
	PARADISE = {
		name = "낙원의 섬", floor = 5,
		floorColor = Color3.fromRGB(70, 66, 58), wall = Color3.fromRGB(80, 74, 64), accent = Color3.fromRGB(255, 120, 200),
		chapters = {
			{ name = "수상한 동굴", w = 80, l = 110, deco = "cave", packs = { { Humerite = { 4, 5 } } } },
			{ name = "고대 수로", w = 60, l = 110, deco = "sewer", packs = { { Humerite = { 3, 4 } } } },
			{ name = "검붉은 샘", w = 90, l = 90, deco = "spring", waves = 2, waveBoss = "Illumanica", packs = { { Humerite = { 3, 4 } } } },
			{ name = "종유석 공동", w = 120, l = 120, boss = "Mortis", deco = "cave" },
		},
	},
	BALANTIS = {
		name = "발란티스의 묘궁", floor = 7,
		floorColor = Color3.fromRGB(46, 50, 62), wall = Color3.fromRGB(60, 66, 80), accent = Color3.fromRGB(140, 200, 255),
		chapters = {
			{ name = "묘궁 회랑", w = 70, l = 110, deco = "tomb", packs = { { BalantisFixer = { 3, 4 }, BalantisKnight = { 1, 2 } } } },
			{ name = "얼어붙은 전당", w = 90, l = 100, deco = "ice", packs = { { IceMass = { 1, 2 }, FrozenMimic = { 1, 1 }, BalantisMage = { 1, 1 } } } },
			{ name = "궁정", w = 90, l = 100, deco = "throne", packs = { { BalantisCourtKnight = { 1, 2 }, BalantisKnight = { 2, 2 }, BalantisMage = { 1, 1 } } } },
			{ name = "몰락의 별", w = 130, l = 130, boss = "Balantis", variant = { id = "Gachabon", chance = 0.1 }, deco = "tomb" },
		},
	},
}
for id, def in RIFTS_1_7 do
	Rifts.list[id] = def
end

Rifts.BY_FLOOR = {
	[1] = { "BLOODCASTLE", "GLACIERCAVE", "GREENMINE", "STEELTOMB" },
	[2] = { "GUNDESERT" },
	[3] = { "WHITETEMPLE" },
	[4] = { "GOLDRUIN", "DOPPELFOREST" },
	[5] = { "BURNINGFOREST", "LIGHTRIFT", "SOULFORT", "PARADISE" },
	[7] = { "BALANTIS" },
	[8] = { "KALHEUM", "REDDRAGON", "NECROPOLIS", "KINGSNEST", "FROSTLORD" },
	[9] = { "HELLCASTLE" },
}

-- 이 층(·지역)에서 열 수 있는 균열 하나를 무게대로 고른다(없으면 nil)
function Rifts.pick(floor: number, region: string?): string?
	local pool, total = {}, 0
	for _, id in Rifts.BY_FLOOR[floor] or {} do
		local d = Rifts.list[id]
		if not d.region or d.region == region then
			table.insert(pool, id)
			total += d.weight or 1
		end
	end
	if total <= 0 then
		return nil
	end
	local r = math.random() * total
	for _, id in pool do
		r -= Rifts.list[id].weight or 1
		if r <= 0 then
			return id
		end
	end
	return pool[#pool]
end

---------------------------------------------------------------- 조명(내 화면)
local function L(amb, out, br, fogc, fs, fe, clock, exp)
	return {
		Ambient = amb, OutdoorAmbient = out, Brightness = br, ClockTime = clock or 0,
		FogColor = fogc, FogStart = fs, FogEnd = fe,
		EnvironmentDiffuseScale = 0.2, EnvironmentSpecularScale = 0.1, ExposureCompensation = exp or 0,
	}
end
Rifts.LIGHTING = {
	KALHEUM = L(Color3.fromRGB(170, 160, 136), Color3.fromRGB(190, 180, 150), 2, Color3.fromRGB(250, 240, 210), 80, 600, 12, 0.2),
	REDDRAGON = L(Color3.fromRGB(90, 40, 26), Color3.fromRGB(100, 44, 30), 0.4, Color3.fromRGB(60, 16, 8), 30, 260),
	NECROPOLIS = L(Color3.fromRGB(40, 50, 46), Color3.fromRGB(46, 58, 54), 0.2, Color3.fromRGB(10, 18, 14), 20, 220),
	KINGSNEST = L(Color3.fromRGB(130, 118, 100), Color3.fromRGB(150, 136, 116), 1.4, Color3.fromRGB(200, 184, 150), 90, 600, 15),
	FROSTLORD = L(Color3.fromRGB(110, 140, 170), Color3.fromRGB(120, 150, 180), 0.8, Color3.fromRGB(190, 214, 236), 40, 320),
	HELLCASTLE = L(Color3.fromRGB(80, 30, 24), Color3.fromRGB(90, 34, 28), 0.3, Color3.fromRGB(40, 8, 6), 24, 240),
	-- 1~7층(12-03 밤): 핏빛성채는 붉은 하늘(원작), 빙하굴은 얼음에 반사된 햇빛이 따갑다(원작)
	BLOODCASTLE = L(Color3.fromRGB(110, 44, 40), Color3.fromRGB(130, 50, 44), 0.8, Color3.fromRGB(120, 30, 26), 40, 320, 18.4),
	GLACIERCAVE = L(Color3.fromRGB(170, 196, 220), Color3.fromRGB(190, 210, 230), 2.2, Color3.fromRGB(220, 236, 250), 80, 520, 13, 0.2),
	GREENMINE = L(Color3.fromRGB(40, 50, 36), Color3.fromRGB(46, 56, 40), 0.2, Color3.fromRGB(10, 16, 8), 20, 200),
	STEELTOMB = L(Color3.fromRGB(36, 36, 40), Color3.fromRGB(40, 40, 46), 0.15, Color3.fromRGB(8, 8, 10), 16, 180),
	GUNDESERT = L(Color3.fromRGB(190, 170, 130), Color3.fromRGB(210, 188, 140), 2.4, Color3.fromRGB(230, 206, 160), 120, 700, 14),
	WHITETEMPLE = L(Color3.fromRGB(180, 180, 190), Color3.fromRGB(200, 200, 210), 1.6, Color3.fromRGB(230, 232, 240), 60, 420, 12, 0.1),
	GOLDRUIN = L(Color3.fromRGB(120, 100, 56), Color3.fromRGB(140, 116, 64), 0.6, Color3.fromRGB(60, 48, 20), 30, 300),
	DOPPELFOREST = L(Color3.fromRGB(40, 46, 52), Color3.fromRGB(46, 54, 60), 0.3, Color3.fromRGB(14, 18, 22), 20, 220),
	BURNINGFOREST = L(Color3.fromRGB(100, 50, 30), Color3.fromRGB(110, 56, 34), 0.5, Color3.fromRGB(70, 26, 12), 30, 280),
	LIGHTRIFT = L(Color3.fromRGB(190, 184, 220), Color3.fromRGB(210, 204, 236), 2, Color3.fromRGB(240, 236, 255), 70, 520, 12, 0.3),
	SOULFORT = L(Color3.fromRGB(50, 44, 80), Color3.fromRGB(56, 50, 90), 0.3, Color3.fromRGB(16, 12, 30), 24, 260),
	PARADISE = L(Color3.fromRGB(60, 54, 70), Color3.fromRGB(70, 62, 80), 0.3, Color3.fromRGB(20, 14, 26), 24, 240),
	BALANTIS = L(Color3.fromRGB(60, 70, 90), Color3.fromRGB(70, 80, 100), 0.4, Color3.fromRGB(20, 26, 40), 26, 260),
}

---------------------------------------------------------------- 판정
-- 이 자리가 어느 슬롯(번호) 안인지
function Rifts.slotAt(pos: Vector3): number?
	local B = Rifts.SLOT_BOX
	for i, o in Rifts.SLOTS do
		local d = pos - o
		if math.abs(d.X) <= B.hx and d.Z >= B.z0 and d.Z <= B.z1 and d.Y > -80 and d.Y < 200 then
			return i
		end
	end
	return nil
end

function Rifts.contains(pos: Vector3): boolean
	return Rifts.slotAt(pos) ~= nil
end

return Rifts
