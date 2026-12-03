-- 정수 데이터 (기획서 「정수 목록」 탭 v0.2 기준, 수치는 테스트 후 조정)
-- 흡수하면 스탯 묶음 + 패시브 1(항상 켜짐) + 액티브 1(드롭될 때 정해진 색의 액티브). 수호자(무지개)는 액티브 전부.
-- 색 수(12-02 확정): 9~7등급 1~2색, 6~4등급 2~3색, 3등급 이상 3색 이상.
-- stats 는 세부 스탯 이름(「스탯·성장」 탭)으로 적고, 아래에서 id로 바꾼다.
local Stats = require(script.Parent.Stats)

local Essences = {}

-- 등급별 스탯 예산(희귀 스탯은 1을 2.5로): 9:20 8:40 7:70 6:110 5:170 4:250 3:350 2:480 1:650, 수호자 ×1.5
Essences.BUDGET = { [9] = 20, [8] = 40, [7] = 70, [6] = 110, [5] = 170, [4] = 250, [3] = 350, [2] = 480, [1] = 650 }
Essences.GUARDIAN_MULT = 1.5

-- 드롭률(12-02 확정 초안): 일반 0.5% · 정예 3% · 균열 수호자 33%
Essences.DROP = { normal = 0.005, elite = 0.03, guardian = 0.33 }

-- 신전에서 정수 지우기 비용(마석) — 설계
Essences.REMOVE_COST = { [9] = 3, [8] = 6, [7] = 12, [6] = 25, [5] = 50, [4] = 100, [3] = 200, [2] = 400, [1] = 800 }

-- 구슬 색(액티브마다)
local C = {
	green = Color3.fromRGB(110, 220, 90),
	purple = Color3.fromRGB(170, 100, 230),
	red = Color3.fromRGB(230, 80, 70),
	gray = Color3.fromRGB(190, 180, 170),
	brown = Color3.fromRGB(170, 120, 70),
	tan = Color3.fromRGB(220, 190, 130),
	steel = Color3.fromRGB(150, 175, 220),
	blue = Color3.fromRGB(90, 150, 255),
	black = Color3.fromRGB(70, 66, 80),
	white = Color3.fromRGB(225, 230, 240),
	sand = Color3.fromRGB(214, 184, 128),
}

-- 액티브 스킬(정수). cost: 영혼력, cd: 초. 구현은 서버 EssenceSkills.luau
Essences.actives = {
	E_Goblin_1 = { name = "독 단검", desc = "독 묻은 단검을 던져 140% + 5초 중독", cd = 8, cost = 10 }, -- 옛 정수(원작에 없음, 이미 가진 사람 호환용)
	E_Goblin_2 = { name = "덫 만들기", desc = "발밑에 덫. 10초 안에 밟은 적 2초 속박 + 120%", cd = 12, cost = 10 },
	E_Ghoul_1 = { name = "도약 할퀴기", desc = "12m 안 적에게 뛰어들어 160% + 출혈", cd = 9, cost = 12 },
	E_Ghoul_2 = { name = "포식", desc = "3초 동안 최대 체력 15% 회복", cd = 20, cost = 10 },
	E_Gnome_1 = { name = "돌 던지기", desc = "돌덩이 150% + 2초 둔화 30%", cd = 6, cost = 8 },
	E_Gnome_2 = { name = "진흙 갑옷", desc = "5초 동안 받는 피해 −25%", cd = 16, cost = 12 }, -- 옛 정수(호환용)
	E_Gnome_3 = { name = "동화", desc = "주변에 녹아들어 8초 은신(원작 노움 액티브)", cd = 18, cost = 12 },
	E_BladeWolf_1 = { name = "돌진 물기", desc = "앞으로 8m 돌진, 처음 닿은 적 170%", cd = 8, cost = 10 },
	E_BladeWolf_2 = { name = "울부짖기", desc = "6초 동안 나와 주변 아군 공격력 +15%", cd = 18, cost = 12 },
	E_GoblinSword_1 = { name = "휘둘러 베기", desc = "앞쪽 6m 넓은 부채꼴 150%", cd = 7, cost = 10 },
	E_Hobgoblin_1 = { name = "내려찍기", desc = "앞쪽 땅을 내려찍어 반경 5m 200% + 1초 기절", cd = 12, cost = 18 },
	E_Hobgoblin_2 = { name = "위협의 포효", desc = "주변 7m 적 2.5초 공포", cd = 18, cost = 16 },
	E_GoblinArcher_1 = { name = "도둑 걸음", desc = "6초 은신(느려짐). 은신 중 첫 공격 치명타", cd = 16, cost = 12 },
	-- 2층 짐승의 소굴 (원작에 정수 정보 없음 → 설계)
	E_GiantBladeWolf_1 = { name = "몸통 박치기", desc = "앞으로 8m 돌진, 부딪힌 적 모두 180% + 넉백", cd = 9, cost = 12 },
	E_BloodBladeWolf_1 = { name = "피의 송곳니", desc = "6m 안 적을 물어 170% + 5초 출혈", cd = 8, cost = 10 },
	E_WallMole_1 = { name = "흙 뿌리기", desc = "앞쪽 5m 120% + 2초 둔화 40%", cd = 7, cost = 8 },
	E_WallMoleQueen_1 = { name = "굴 무너뜨리기", desc = "앞쪽 6m 지점 반경 5m 150% + 1.5초 속박", cd = 12, cost = 12 },
	E_HalfMoonRockBear_1 = { name = "앞발 후려치기", desc = "앞쪽 5m 넓게 180% + 넉백", cd = 8, cost = 10 },
	E_Vulkar_1 = { name = "급강하", desc = "14m 안 적에게 뛰어올라 내리꽂기 160%", cd = 9, cost = 10 },
	E_SaberTiger_1 = { name = "도약 송곳니", desc = "14m 안 적에게 덮쳐 220% + 4초 출혈", cd = 10, cost = 16 },
	E_SaberTiger_2 = { name = "포효", desc = "주변 8m 적 2초 공포", cd = 18, cost = 14 },
	E_Werewolf_1 = { name = "광란", desc = "8초 동안 공격력 +20%·이동 속도 +15%", cd = 22, cost = 16 },
	E_Werewolf_2 = { name = "연속 할퀴기", desc = "앞쪽 5m 세 번 할퀴기 각 80% + 출혈", cd = 10, cost = 14 },
	-- 2층 망자의 땅
	E_Skeleton_1 = { name = "뼈 방패", desc = "5초 동안 받는 피해 −30%", cd = 16, cost = 12 },
	E_Skeleton_2 = { name = "뼈 화살", desc = "날카로운 뼈를 쏘아 150%", cd = 6, cost = 8 },
	E_Banshee_1 = { name = "비명", desc = "주변 7m 적 2초 공포", cd = 16, cost = 12 },
	E_ElderGhoul_1 = { name = "물어뜯기", desc = "5m 안 적 170%, 준 피해의 30% 회복", cd = 9, cost = 14 },
	E_GhoulLord_1 = { name = "통솔의 포효", desc = "6초 동안 나와 주변 아군 공격력 +15%, 주변 적 1초 공포", cd = 20, cost = 18 },
	E_Deathfiend_1 = { name = "망자의 부름", desc = "땅에서 구울 둘을 불러내 15초 동안 함께 싸운다(원작)", cd = 30, cost = 25 },
	E_ChimeraWolf_1 = { name = "무력화 포효", desc = "주변 8m 적을 2초 동안 꼼짝 못 하게(원작: 움직이지 못하게 하는 울음)", cd = 18, cost = 18 },
	E_Dullahan_1 = { name = "망령 돌격", desc = "앞으로 14m 돌격, 지나간 적 200% + 넉백", cd = 14, cost = 22 },
	E_Dullahan_2 = { name = "목 없는 일격", desc = "앞쪽 6m 넓게 250%", cd = 10, cost = 20 },
	-- 2층 바위사막
	E_CorruptedGnome_1 = { name = "썩은 진흙", desc = "주변 5m 120% + 4초 중독", cd = 10, cost = 10 },
	E_Kobold_1 = { name = "창 찌르기", desc = "앞으로 8m 꿰뚫어 160%", cd = 7, cost = 8 },
	E_KoboldShield_1 = { name = "방패 밀치기", desc = "앞쪽 4m 120% + 넉백 + 1초 기절", cd = 10, cost = 10 },
	E_StoneGolem_1 = { name = "진압", desc = "적 하나를 6초 동안 꼼짝 못 하게. 피해를 입으면 풀린다(원작)", cd = 14, cost = 16 },
	E_MegalithSoldier_1 = { name = "선돌 내려찍기", desc = "앞쪽 5m 지점 반경 5m 230% + 넉백", cd = 11, cost = 16 },
	E_Sandman_1 = { name = "모래 뿌리기", desc = "앞쪽 7m 넓게 100% + 3초 둔화 50%", cd = 9, cost = 12 },
	E_Sandworm_1 = { name = "솟구치기", desc = "1초 모래 속에 숨었다가(무적) 솟구쳐 반경 5m 200%", cd = 14, cost = 18 },
	E_Deathworm_1 = { name = "땅 삼키기", desc = "앞쪽 8m 지점 반경 7m 280% + 2초 속박", cd = 16, cost = 35 },
	E_Deathworm_2 = { name = "모래 토하기", desc = "모래 덩이를 토해 250% + 3초 둔화 50%", cd = 9, cost = 25 },
	E_Deathworm_3 = { name = "몸통 내려찍기", desc = "앞쪽 9m 넓게 300% + 큰 넉백", cd = 14, cost = 35 },
	E_Tarunbas_1 = { name = "얼음 몽둥이", desc = "앞쪽 6m 냉기 220% + 2초 둔화 50%", cd = 10, cost = 18, element = "frost" },
	E_Tarunbas_2 = { name = "불굴", desc = "8초 동안 받는 피해 −30%, 기절·속박·공포·넉백 면역(이름 원작: 타룬바스 정수의 핵심 스킬, 효과 설계)", cd = 30, cost = 20 },
	-- 3층 순례자의 길 (원작에 이름이 있는 것은 원작, 나머지는 설계)
	E_Lizardman_1 = { name = "꼬리 후려치기", desc = "몸을 돌려 주변 5m 140% + 넉백", cd = 8, cost = 10 },
	E_LizardScout_1 = { name = "체온색적", desc = "10초 동안 45m 안 몬스터·숨은 적이 체온으로 보인다(원작)", cd = 25, cost = 12 },
	E_Frogman_1 = { name = "혀 낚아채기", desc = "14m 안 적 하나를 끌어와 130%", cd = 9, cost = 10 },
	E_FrogShaman_1 = { name = "독 늪", desc = "앞쪽 8m에 4초 동안 독 늪: 0.5초마다 30% + 둔화 40%", cd = 14, cost = 14 },
	E_Wormstone_1 = { name = "땅속 박치기", desc = "앞으로 9m 파고들어 부딪힌 적 160% + 2초 저체온증(둔화 40%)", cd = 10, cost = 12, element = "frost" },
	E_IronFalcon_1 = { name = "철갑깃털", desc = "강철 깃털 5개를 부채꼴로 날려 각 70%(원작 이름)", cd = 8, cost = 10 },
	E_SteelGuard_1 = { name = "방패 돌진", desc = "앞으로 8m 돌진, 부딪힌 적 150% + 넉백", cd = 10, cost = 12 },
	E_Iantro_1 = { name = "균형추", desc = "8초 동안 넉백 면역 + 받는 피해 −20%(원작: 충격 흡수)", cd = 20, cost = 14 },
	E_OrcWarrior_1 = { name = "도끼 내려찍기", desc = "앞쪽 5m 180% + 1초 기절", cd = 9, cost = 12 },
	E_OrcArcher_1 = { name = "관통 사격", desc = "적을 꿰뚫는 화살 170%", cd = 8, cost = 10 },
	E_OrcShaman_1 = { name = "열광", desc = "가까운 아군(없으면 나)의 물리 내성 10초 ×3(최대 60%)(원작)", cd = 22, cost = 16 },
	E_OrcGreatWarrior_1 = { name = "회전 베기", desc = "주변 6m 두 바퀴 각 110%", cd = 11, cost = 16 },
	E_OrcGreatWarrior_2 = { name = "대지 가르기", desc = "앞으로 10m 땅을 갈라 230% + 1초 기절", cd = 13, cost = 18 },
	E_HalfTroll_1 = { name = "트롤 후려치기", desc = "앞쪽 6m 넓게 210% + 큰 넉백", cd = 10, cost = 14 },
	E_Carnivaro_1 = { name = "사냥개 부르기", desc = "사냥개 둘을 불러 15초 동안 함께 싸운다(원작 행동)", cd = 30, cost = 22 },
	E_Carnivaro_2 = { name = "투명 지뢰", desc = "발밑에 20초짜리 투명 지뢰. 다가온 적 반경 4m 200%(원작 행동)", cd = 12, cost = 14 },
	E_Dryad_1 = { name = "매혹", desc = "14m 안 적 하나를 홀려 끌어오고 2초 기절(원작 행동)", cd = 14, cost = 14 },
	E_OrcHero_1 = { name = "열광의 함성", desc = "나와 주변 15m 아군 8초 공격력 +20%, 주변 적 2초 공포(원작 이름)", cd = 24, cost = 24 },
	E_OrcHero_2 = { name = "투쟁의 깃발", desc = "깃발을 꽂아 12초 동안 반경 10m 아군 받는 피해 −20%(원작 이름)", cd = 28, cost = 24 },
	E_OrcHero_3 = { name = "거대화", desc = "12초 동안 몸이 1.3배, 공격력 +25%, 받는 피해 −15%, 넉백 면역(원작)", cd = 40, cost = 30 },
	-- 4층 천공의 탑 · 히든 필드 (트롤 액티브 이름·효과는 원작, 나머지 설계)
	E_BlueGiant_1 = { name = "철퇴 내려찍기", desc = "앞쪽 6m 지점 반경 5m 240% + 1.5초 기절", cd = 12, cost = 18 },
	E_BlueGiant_2 = { name = "거신의 발구르기", desc = "주변 7m 150% + 2초 둔화 50%", cd = 12, cost = 16 },
	E_Troll_1 = { name = "광분", desc = "8초 동안 통증이 사라진다: 넉백 면역, 공격력 +25%, 이동 속도 +15%(원작)", cd = 30, cost = 22 },
	E_Troll_2 = { name = "초재생", desc = "체력 40% 이하일 때만: 즉시 최대 체력 30% 회복 + 5초 동안 15% 더(원작: 목숨이 위험할 때)", cd = 45, cost = 26 },
	E_Baikundus_1 = { name = "핼버드 휩쓸기", desc = "앞쪽 8m 넓게 190% + 넉백", cd = 10, cost = 14 },
	E_Baikundus_2 = { name = "메에엑", desc = "주변 8m 적 2초 공포 + 6초 이동 속도 +15%", cd = 16, cost = 14 },
	E_Baphomet_1 = { name = "무리 부르기", desc = "산양 그림자 하나를 불러 15초 동안 함께 싸운다", cd = 32, cost = 26 },
	E_Baphomet_2 = { name = "불붙은 눈", desc = "불덩이 260% + 4초 화상", cd = 9, cost = 16, element = "fire" },
	E_Argos_1 = { name = "꿰뚫는 시선", desc = "앞으로 적을 꿰뚫는 붉은 광선 230%", cd = 9, cost = 16 },
	E_Argos_2 = { name = "천 개의 눈", desc = "12초 동안 50m 안 몬스터·숨은 적이 보인다", cd = 25, cost = 14 },
	E_Minotaur_1 = { name = "황소 돌진", desc = "앞으로 12m 돌진, 부딪힌 적 200% + 큰 넉백", cd = 11, cost = 16 },
	E_Minotaur_2 = { name = "양날 도끼", desc = "주변 6m 두 번 휘둘러 각 120%", cd = 11, cost = 16 },
	E_Minotaur_3 = { name = "미궁의 포효", desc = "주변 10m 적 2.5초 공포 + 8초 공격력 +15%", cd = 24, cost = 20 },
	E_Gardener_1 = { name = "덩굴 속박", desc = "앞쪽 10m 지점 반경 6m 120% + 2.5초 속박", cd = 14, cost = 18 },
	E_Gardener_2 = { name = "꽃가루비", desc = "나와 주변 12m 아군 6초 동안 최대 체력 20% 회복", cd = 30, cost = 24 },
	-- 5층 대마경 · 불의 거울
	E_Ifrit_1 = { name = "불타는 가죽", desc = "10초 동안 거대한 불길이 피부를 뒤덮어, 주변 4m 적에게 0.5초마다 35% 화염 피해", cd = 22, cost = 22 },
	E_Bertas_1 = { name = "증오의 군단", desc = "증오의 그림자 셋을 불러낸다(15초)", cd = 30, cost = 26 },
	E_Bertas_2 = { name = "파멸광선", desc = "앞으로 35m를 꿰뚫는 광선 280% 화염 피해", cd = 14, cost = 22 },
	E_HellFlame_1 = { name = "지옥불덩이", desc = "불덩이 240% + 4초 화상", cd = 10, cost = 16 },
	E_HellFlame_2 = { name = "불꽃 기둥", desc = "앞쪽 12m 지점 반경 5m 200% 화염 피해", cd = 14, cost = 18 },
	E_BloodWraith_1 = { name = "피 빨기", desc = "가까운 적에게 날아들어 180% + 최대 체력 8% 회복", cd = 12, cost = 16 },
	E_Darkirion_1 = { name = "암흑 일격", desc = "앞쪽 7m 부채꼴 220% + 1초 기절", cd = 11, cost = 16 },
	E_Darkirion_2 = { name = "흑기사의 맹세", desc = "8초 동안 넉백 면역 + 공격력 +15%", cd = 24, cost = 20 },
	E_Redwood_1 = { name = "줄기 채찍", desc = "앞쪽 10m 좁게 200% + 1.5초 속박", cd = 12, cost = 16 },
	-- 6층 대해
	E_SirenQueen_1 = { name = "바다의 노래", desc = "8초 동안 주변 10m 적이 노래를 들을수록 느려진다(최대 둔화 55%)", cd = 20, cost = 22 },
	E_SirenQueen_2 = { name = "소용돌이", desc = "소용돌이를 내뿜어 220% + 맞힌 적 하나당 영혼력 4% 빼앗기", cd = 12, cost = 18 },
	E_SirenQueen_3 = { name = "충성의 증거", desc = "세이렌을 불러낸다(20초)", cd = 34, cost = 28 },
	E_Siren_1 = { name = "유혹의 노래", desc = "주변 9m 적 2초 기절(홀림)", cd = 16, cost = 18 },
	E_GuanoSerpent_1 = { name = "휘감기", desc = "앞쪽 8m 250% + 2초 속박", cd = 13, cost = 20 },
	E_GuanoSerpent_2 = { name = "해일 내려찍기", desc = "주변 9m 220% + 큰 넉백", cd = 15, cost = 22 },
	E_Elfrot_1 = { name = "거신의 주먹", desc = "앞쪽 6m 지점 반경 6m 300% + 1.5초 기절", cd = 14, cost = 22 },
	E_Elfrot_2 = { name = "해저 진군", desc = "10초 동안 이동 속도 +20% + 넉백 면역", cd = 26, cost = 20 },
	-- 6층 히든 필드 아틀란테 (설계 — 해신석 「느리지만 강력한 원거리 한 방」·「움직이지 못하는 타워」는 원작 몬스터 특성에서)
	E_SeaGodStone_1 = { name = "해신의 일격", desc = "0.8초 힘을 모아 앞으로 45m 물 포탄 380% + 큰 넉백", cd = 14, cost = 22, element = "water" },
	E_SeaGodStone_2 = { name = "부동", desc = "6초 동안 받는 피해 −35%, 넉백 면역, 이동 속도 −50%", cd = 24, cost = 18 },
	E_Rabitor_1 = { name = "급류 돌진", desc = "앞으로 14m 돌진, 지나간 적 모두 230% + 0.8초 기절", cd = 11, cost = 16 },
	E_Rabitor_2 = { name = "피 냄새", desc = "10초 동안 이동 속도 +20%, 공격력 +12%", cd = 24, cost = 18 },
	E_MermalPriest_1 = { name = "수호병 부르기", desc = "해저 수호병 하나를 불러낸다(20초)", cd = 32, cost = 26 },
	E_MermalPriest_2 = { name = "삼지창 물살", desc = "앞으로 물살 세 갈래, 각 180% 물 피해", cd = 10, cost = 18, element = "water" },
	E_MermalPriest_3 = { name = "심해의 축복", desc = "나와 주변 12m 아군 8초 동안 받는 피해 −20%", cd = 28, cost = 24 },
	-- 7층 암흑대륙 · 아이스록 (벨라리오스 [탐욕의 비늘]·[용의 보주]·[파쇄]·[재해]·[물결유영]·[죽음의 숨결], 바이테리온 [물어뜯기] 이름은 원작, 효과 수치와 나머지는 설계)
	-- ※ 12-03 저녁 바로잡음: [용맥]은 스톰거쉬 것, [순풍]은 벨라리오스 정수가 아니었다 → 원작 목록대로 다시 짬
	E_MalderElephant_1 = { name = "코끼리 돌진", desc = "앞으로 16m 돌진, 부딪힌 적 220% + 큰 넉백", cd = 12, cost = 18 },
	E_MalderElephant_2 = { name = "짓밟기", desc = "주변 8m 200% + 1초 기절", cd = 14, cost = 18 },
	E_MermaidQueen_1 = { name = "해골 부르기", desc = "티쓰 스켈레톤 하나를 불러낸다(18초)", cd = 30, cost = 24 },
	E_MermaidQueen_2 = { name = "검은 물살", desc = "검은 물살을 쏘아 꿰뚫는 230% 어둠 피해", cd = 9, cost = 16, element = "dark" },
	E_IronWing_1 = { name = "연속 사격", desc = "쇠 깃털 세 발, 각 120%", cd = 8, cost = 14 },
	E_IronWing_2 = { name = "급강하", desc = "18m 안 적에게 내리꽂아 220%", cd = 10, cost = 16 },
	E_Doppelr_1 = { name = "흉내", desc = "6초 동안 모습을 감춘다(은신)", cd = 20, cost = 16 },
	E_Doppelr_2 = { name = "겹친 그림자", desc = "나를 닮은 그림자 하나를 불러낸다(15초)", cd = 28, cost = 22 },
	E_Mainum_1 = { name = "내려찍기", desc = "앞쪽 6m 지점 반경 6m 240% + 넉백", cd = 11, cost = 18 },
	E_Mainum_2 = { name = "분노", desc = "8초 동안 공격력 +18%", cd = 24, cost = 18 },
	E_Zambet_1 = { name = "산성 침 뱉기", desc = "산성 침 200% + 5초 중독", cd = 8, cost = 14, element = "poison" },
	E_Zambet_2 = { name = "독안개", desc = "주변 8m 120% + 모두 5초 중독", cd = 16, cost = 18, element = "poison" },
	E_FrostfireTurtle_1 = { name = "등딱지 숨기", desc = "5초 동안 받는 피해 −50%, 이동 속도 −70%", cd = 22, cost = 16 },
	E_FrostfireTurtle_2 = { name = "서리불꽃", desc = "주변 7m 180% 냉기 + 3초 둔화 40%", cd = 12, cost = 18, element = "frost" },
	E_FrozenWebter_1 = { name = "거미줄 쏘기", desc = "얼음 거미줄 150% + 3초 속박", cd = 10, cost = 14, element = "frost" },
	E_FrozenWebter_2 = { name = "얼음 그물", desc = "앞쪽 10m 지점 반경 6m 100% + 4초 둔화 50%", cd = 14, cost = 16, element = "frost" },
	E_FrostfireGoblin_1 = { name = "서리불꽃 던지기", desc = "푸른 불덩이 220% 냉기 + 2초 둔화", cd = 8, cost = 14, element = "frost" },
	E_FrostfireGoblin_2 = { name = "눈보라 걸음", desc = "6초 동안 이동 속도 +25% + 구르기 쿨타임 초기화", cd = 18, cost = 12 },
	E_BlueFlameBird_1 = { name = "청염 강하", desc = "16m 안 적에게 내리꽂아 240% 화염 + 4초 화상", cd = 11, cost = 18, element = "fire" },
	E_BlueFlameBird_2 = { name = "불꽃 날개", desc = "8초 동안 이동 속도 +25%", cd = 20, cost = 12 },
	E_ArcaneGolem_1 = { name = "진압", desc = "가까운 적 하나를 3초 동안 꼼짝 못 하게(기절)", cd = 14, cost = 18 },
	E_ArcaneGolem_2 = { name = "마력 포격", desc = "마력탄 300%", cd = 10, cost = 18 },
	E_ArcaneGolem_3 = { name = "지면 강타", desc = "주변 9m 220% + 큰 넉백", cd = 14, cost = 20 },
	E_BrassExecutioner_1 = { name = "처형", desc = "앞쪽 6m 300%, 체력 30% 이하인 적에게는 1.5배", cd = 12, cost = 20 },
	E_BrassExecutioner_2 = { name = "잔상", desc = "앞으로 12m 빠르게 이동 + 2초 동안 받는 피해 −60%", cd = 14, cost = 16 },
	E_DarkCrystal_1 = { name = "결정 파편", desc = "부채꼴로 결정 다섯 조각, 각 110%", cd = 10, cost = 18, element = "dark" },
	E_DarkCrystal_2 = { name = "암흑 결정", desc = "앞쪽 12m 지점 반경 6m 260% 어둠 + 1초 기절", cd = 14, cost = 22, element = "dark" },
	E_Karpa_1 = { name = "덮치기", desc = "20m 안 적에게 덮쳐 260% + 5초 출혈", cd = 11, cost = 18 },
	E_Karpa_2 = { name = "광포", desc = "10초 동안 공격력 +20%, 이동 속도 +15%", cd = 26, cost = 20 },
	E_TaintedSnowSpirit_1 = { name = "눈보라", desc = "주변 10m 200% 냉기 + 3초 둔화 50%", cd = 14, cost = 22, element = "frost" },
	E_TaintedSnowSpirit_2 = { name = "오염", desc = "오염된 눈덩이 260% + 5초 중독", cd = 10, cost = 18, element = "frost" },
	E_Lich_1 = { name = "망령 부르기", desc = "얼어붙은 영혼 둘을 불러낸다(20초)", cd = 34, cost = 28 },
	E_Lich_2 = { name = "서리 화살", desc = "서리 화살 280% 냉기 + 1초 빙결", cd = 10, cost = 18, element = "frost" },
	E_UnmeltingCocoon_1 = { name = "고치 감싸기", desc = "4초 동안 받는 피해 −70%, 움직이지 못함 + 최대 체력 15% 회복", cd = 30, cost = 22 },
	E_UnmeltingCocoon_2 = { name = "부화", desc = "프로즌 웹터 하나를 불러낸다(18초)", cd = 30, cost = 24 },
	E_Belarios_1 = { name = "탐욕의 비늘", desc = "12초 동안 푸른 비늘 — 받는 마법 피해가 항마력에 비례해 준다(최대 50%), 줄인 만큼 물리 피해도 줄어든다(원작 효과 → 수치 설계)", cd = 40, cost = 28 },
	E_Belarios_2 = { name = "용의 보주", desc = "6초 동안 주변 10m 다른 사람의 소모 12배, 내 소모는 영혼력으로 돌려받는다(원작)", cd = 40, cost = 30 },
	E_Belarios_3 = { name = "파쇄", desc = "30m 안 적 하나 주변을 우그러뜨린다 240%, 가까이(6m) 쓰면 2배 — 피할 수 없는 즉발(원작)", cd = 12, cost = 24 },
	E_Belarios_4 = { name = "재해", desc = "주변 14m에 8초 동안 무작위 필드 효과 — 태풍(스킬 절반 실패)·지진(이동기 봉인)·가뭄(이로운 효과 제거, 해로운 효과 1.5배). 적과 아군 모두(원작)", cd = 30, cost = 26 },
	E_Belarios_5 = { name = "물결유영", desc = "앞으로 18m 물결을 타고 미끄러지며 지나간 적 180%, 3초 동안 이동 속도 +30%(원작 이름, 효과 설계)", cd = 12, cost = 18, element = "water" },
	E_Belarios_6 = { name = "죽음의 숨결", desc = "앞쪽 14m 부채꼴 숨결 320% 어둠 + 5초 동안 받는 피해 +10%(원작 이름, 효과 설계)", cd = 14, cost = 26, element = "dark" },
	E_Byterion_1 = { name = "물어뜯기", desc = "앞쪽 6m 320% + 6초 출혈(원작)", cd = 10, cost = 22 },
	E_Byterion_2 = { name = "야수의 포효", desc = "주변 12m 적 2.5초 공포", cd = 20, cost = 20 },
	E_Byterion_3 = { name = "들이받기", desc = "앞으로 16m 돌진, 부딪힌 적 260% + 넉백", cd = 12, cost = 20 },
	-- 8층 균열 (밀라옐 [재귀]·[빛의 가호]·[혜성분열]·[강림], 이블루스 [이교 제단], 레드 드래곤 [붉은 숨결] 이름·효과 뼈대는 원작, 수치와 나머지는 설계)
	E_Milayel_1 = { name = "재귀", desc = "창을 던져 꿰뚫는 340%(회피 불가) → 1.5초 뒤 손으로 돌아오며 170%. 쓸 때마다 전투가 끝날 때까지 다음 재귀 +15%(원작)", cd = 8, cost = 24 },
	E_Milayel_2 = { name = "빛의 가호", desc = "최대 체력 35% 회복 + 20초 동안 받는 피해 −20%(원작: 쿨타임 동안 내구성 증가)", cd = 40, cost = 30 },
	E_Milayel_3 = { name = "혜성분열", desc = "10초 동안 내 모든 투사체가 셋으로 복사된다(원작)", cd = 35, cost = 28 },
	E_Milayel_4 = { name = "강림", desc = "12초 동안 빛의 날개(이동 속도 +35%) + 빛의 정령 둘을 불러낸다(원작)", cd = 50, cost = 32 },
	E_RedDragon_1 = { name = "붉은 숨결", desc = "앞쪽 14m 부채꼴 500% 화염 + 5초 화상(원작 이름)", cd = 16, cost = 36, element = "fire" },
	E_RedDragon_2 = { name = "날갯짓", desc = "주변 10m 220% + 크게 밀쳐낸다", cd = 14, cost = 24 },
	E_RedDragon_3 = { name = "용의 위압", desc = "주변 14m 적 2초 기절", cd = 24, cost = 28 },
	E_Ebilus_1 = { name = "이교 제단", desc = "발밑에 제단을 세운다(10분). 쓰러지면 제단 위에서 체력 50%로 되살아난다, 최대 3번(원작)", cd = 900, cost = 40 },
	E_Ebilus_2 = { name = "저주 기둥", desc = "가까운 적 둘레 네 곳에 1초 뒤 어둠 기둥, 각 220%", cd = 12, cost = 26, element = "dark" },
	E_Ebilus_3 = { name = "망령 부르기", desc = "망령 기사 하나를 불러낸다(20초)", cd = 30, cost = 26 },
	E_WyvernLord_1 = { name = "왕의 강하", desc = "26m 안 적에게 내리꽂아 320% + 둘레 넉백", cd = 12, cost = 26 },
	E_WyvernLord_2 = { name = "돌풍", desc = "주변 10m 180% + 3초 둔화 50%", cd = 14, cost = 22, element = "wind" },
	E_WyvernLord_3 = { name = "와이번 부르기", desc = "와이번 하나를 불러낸다(20초)", cd = 30, cost = 26 },
	E_FrostLord_1 = { name = "얼음 창", desc = "꿰뚫는 얼음 창 셋, 각 160% 냉기", cd = 9, cost = 22, element = "frost" },
	E_FrostLord_2 = { name = "눈보라", desc = "주변 12m 220% 냉기 + 3초 둔화 50%", cd = 14, cost = 26, element = "frost" },
	E_FrostLord_3 = { name = "얼음 왕좌의 권능", desc = "주변 14m 260% 냉기 + 2초 속박", cd = 22, cost = 32, element = "frost" },
	E_LightSpirit_1 = { name = "빛의 화살", desc = "빛의 화살 280%", cd = 8, cost = 16 },
	E_LightSpirit_2 = { name = "정화의 빛", desc = "나와 주변 12m 아군 최대 체력 12% 회복", cd = 24, cost = 22 },
	E_GuardianAngel_1 = { name = "빛의 창", desc = "앞쪽 6m 지점 반경 6m 320%", cd = 11, cost = 22 },
	E_GuardianAngel_2 = { name = "수호", desc = "6초 동안 받는 피해 −40%, 주변 12m 아군 −20%", cd = 26, cost = 24 },
	E_GuardianAngel_3 = { name = "천사의 돌진", desc = "앞으로 16m 돌진, 부딪힌 적 280%", cd = 12, cost = 20 },
	E_Drake_1 = { name = "화염 숨", desc = "앞쪽 7m 부채꼴 260% 화염 + 4초 화상", cd = 10, cost = 18, element = "fire" },
	E_Drake_2 = { name = "덮치기", desc = "20m 안 적에게 덮쳐 260%", cd = 11, cost = 18 },
	E_LavaGiant_1 = { name = "용암 내려찍기", desc = "주변 8m 260% 화염 + 3초 화상", cd = 12, cost = 20, element = "fire" },
	E_LavaGiant_2 = { name = "용암 갑옷", desc = "6초 동안 받는 피해 −35%", cd = 24, cost = 18 },
	E_BoneDragonian_1 = { name = "꼬리 휩쓸기", desc = "주변 9m 280% + 넉백", cd = 12, cost = 24 },
	E_BoneDragonian_2 = { name = "뼈 창", desc = "꿰뚫는 뼈 창 300%", cd = 10, cost = 22 },
	E_WraithKnight_1 = { name = "망령 베기", desc = "앞쪽 7m 320% 어둠 + 2초 둔화", cd = 10, cost = 22, element = "dark" },
	E_WraithKnight_2 = { name = "망령 돌격", desc = "앞으로 14m 돌진 260% + 부딪힌 적 1.5초 공포", cd = 14, cost = 22 },
	E_Wyvern_1 = { name = "독침", desc = "독침 240% + 5초 중독", cd = 8, cost = 16, element = "poison" },
	E_Wyvern_2 = { name = "급강하", desc = "22m 안 적에게 내리꽂아 250%", cd = 10, cost = 16 },
	E_Inmyeonjo_1 = { name = "괴성", desc = "주변 10m 240% + 2초 둔화 50%(2등급으로 올라 160 → 240%, 12-04)", cd = 14, cost = 24 },
	E_Inmyeonjo_2 = { name = "깃털 날리기", desc = "부채꼴로 깃털 다섯, 각 150%(2등급으로 올라 100 → 150%, 12-04)", cd = 9, cost = 20 },
	E_FrostKnight_1 = { name = "서리 베기", desc = "앞쪽 7m 300% 냉기 + 2초 둔화 40%", cd = 10, cost = 22, element = "frost" },
	E_FrostKnight_2 = { name = "얼음 방패", desc = "5초 동안 받는 피해 −50%", cd = 24, cost = 18 },
	-- 9층 별무덤 (바이욘 스탯·[본 브레스]·[꿈꾸는 연못] 이름은 원작, 나머지 설계)
	E_Bayon_1 = { name = "초월", desc = "켜면 다음 정수 액티브 하나의 숨은 능력이 열린다 — 위력 1.5배(15초 안, 원작 이름)", cd = 25, cost = 30 },
	E_Ogre_1 = { name = "휘두르기", desc = "앞쪽 7m 부채꼴 260% — 근력이 높을수록 크게, 근력 1200 이상이면 체력 90% 이상인 적에게 2배(원작)", cd = 9, cost = 24 },
	E_Ogre_2 = { name = "웅크리기", desc = "8초 동안 받는 피해 −60%, 그동안 받은 피해만큼 20초 공격력 상승(최대 +30%, 원작 이름)", cd = 40, cost = 30 },
	E_Ogre_3 = { name = "폭군의 포효", desc = "주변 12m 적 2초 공포", cd = 20, cost = 22 },
	E_Ogre_4 = { name = "땅 구르기", desc = "주변 9m 300% + 1초 기절", cd = 14, cost = 26 },
	E_Ogre_5 = { name = "바위 던지기", desc = "바위 320%", cd = 10, cost = 22 },
	E_Ogre_6 = { name = "폭군의 돌진", desc = "앞으로 18m 돌진 280%", cd = 12, cost = 22 },
	E_Ogre_7 = { name = "짓밟기", desc = "앞쪽 5m 380% + 2초 둔화", cd = 11, cost = 24 },
	E_VolHerchan_1 = { name = "철옹성", desc = "10초 동안 진화형 외피 효과 1.5배(원작)", cd = 30, cost = 30 },
	E_VolHerchan_2 = { name = "껍질 구르기", desc = "앞으로 16m 굴러 260% + 넉백", cd = 12, cost = 22 },
	E_VolHerchan_3 = { name = "껍질 가시", desc = "주변 8m 220% + 5초 동안 받는 피해 −20%", cd = 18, cost = 24 },
	E_Nibarok_1 = { name = "그림자 도약", desc = "20m 안 적 등 뒤로 뛰어들어 300%", cd = 10, cost = 22 },
	E_Nibarok_2 = { name = "그림자 발톱", desc = "앞쪽 6m 부채꼴 280% + 출혈", cd = 8, cost = 18 },
	E_Nibarok_3 = { name = "그늘 숨기", desc = "6초 동안 이동 속도 +30%, 받는 피해 −20%", cd = 24, cost = 20 },
	E_GigaZeros_1 = { name = "벼락 줄기", desc = "가까운 적 둘레 네 곳에 1초 뒤 벼락, 각 240% 번개", cd = 12, cost = 28, element = "lightning" },
	E_GigaZeros_2 = { name = "번개 돌진", desc = "앞으로 20m 번개처럼 돌진, 부딪힌 적 300%", cd = 12, cost = 24 },
	E_GigaZeros_3 = { name = "방전", desc = "주변 10m 260% 번개 + 1초 기절", cd = 16, cost = 28, element = "lightning" },
	E_Drizen_1 = { name = "꿈꾸는 연못", desc = "발밑에 연못(반경 8m, 4초) — 안에 있는 아군은 모든 피해 무효(원작 이름)", cd = 60, cost = 40 },
	E_Drizen_2 = { name = "물기둥", desc = "가까운 적 둘레 세 곳에 1초 뒤 물기둥, 각 300%", cd = 12, cost = 28 },
	E_Drizen_3 = { name = "꼬리 휩쓸기", desc = "주변 12m 260% + 넉백", cd = 12, cost = 24 },
	E_BoneDragon_1 = { name = "본 브레스", desc = "앞쪽 14m 부채꼴 450% 어둠 + 3초 둔화(원작 이름)", cd = 16, cost = 34, element = "dark" },
	E_BoneDragon_2 = { name = "뼈 폭풍", desc = "주변 10m 260% + 넉백", cd = 14, cost = 26 },
	E_BoneDragon_3 = { name = "죽은 자의 부름", desc = "좀비 로드 둘을 불러낸다(20초)", cd = 40, cost = 32 },
	E_PrimordialDragon_1 = { name = "태고의 숨결", desc = "앞쪽 16m 부채꼴 520% 대지", cd = 16, cost = 36, element = "earth" },
	E_PrimordialDragon_2 = { name = "대지 붕괴", desc = "가까운 적 둘레 다섯 곳에 1초 뒤 땅이 무너진다, 각 300%", cd = 14, cost = 32, element = "earth" },
	E_PrimordialDragon_3 = { name = "별 떨구기", desc = "가까운 적 자리에 3초 뒤 운석, 반경 10m 600%", cd = 30, cost = 40 },
	E_Popensis_1 = { name = "맹독 뱉기", desc = "맹독 240% + 5초 중독", cd = 8, cost = 16, element = "poison" },
	E_Popensis_2 = { name = "독 웅덩이", desc = "주변 8m 140% + 모두 5초 중독", cd = 16, cost = 18, element = "poison" },
	E_Hopfish_1 = { name = "뛰어오르기", desc = "16m 안 적에게 뛰어들어 220%", cd = 10, cost = 14 },
	E_Hopfish_2 = { name = "물 뿜기", desc = "물줄기 200% + 2초 둔화", cd = 8, cost = 12 },
	E_Nightmare_1 = { name = "악몽 질주", desc = "앞으로 18m 돌진 260% + 부딪힌 적 1.5초 공포", cd = 14, cost = 20 },
	E_Nightmare_2 = { name = "잠의 안개", desc = "주변 10m 140% + 1.5초 잠(기절)", cd = 18, cost = 22 },
	E_ZombieLord_1 = { name = "썩은 손", desc = "앞쪽 6m 280% + 2초 둔화", cd = 10, cost = 18 },
	E_ZombieLord_2 = { name = "시체 부르기", desc = "좀비 하나를 불러낸다(18초)", cd = 28, cost = 22 },
	-- 9층 균열 지옥성 (타우르부르드 「액티브 일곱·패시브 없음」은 원작, 이름·효과는 설계)
	E_Taurburd_1 = { name = "지옥불 내려찍기", desc = "주변 10m 380% 화염 + 넉백", cd = 10, cost = 30, element = "fire" },
	E_Taurburd_2 = { name = "화염 기둥", desc = "가까운 적 둘레 다섯 곳에 1초 뒤 불기둥, 각 280% 화염", cd = 13, cost = 30, element = "fire" },
	E_Taurburd_3 = { name = "사슬 포박", desc = "24m 안 가장 먼 적을 끌어와 200% + 2초 기절", cd = 16, cost = 26 },
	E_Taurburd_4 = { name = "검은 불꽃", desc = "앞쪽 14m 부채꼴 480% 화염", cd = 15, cost = 34, element = "fire" },
	E_Taurburd_5 = { name = "지옥견 부르기", desc = "헬 하운드 둘을 불러낸다(25초)", cd = 40, cost = 32 },
	E_Taurburd_6 = { name = "지옥문", desc = "발밑 반경 12m, 6초 동안 1초마다 90% 화염", cd = 30, cost = 36, element = "fire" },
	E_Taurburd_7 = { name = "광폭", desc = "10초 동안 공격력 +30%, 이동 속도 +20%", cd = 45, cost = 30 },
	E_HellHound_1 = { name = "검은 불꽃 물기", desc = "앞쪽 4m 180% 화염", cd = 6, cost = 10, element = "fire" },
	E_HellHound_2 = { name = "사냥개 돌진", desc = "앞으로 14m 돌진 160%", cd = 10, cost = 12 },
	E_HellGuard_1 = { name = "창 찌르기", desc = "앞쪽 7m 좁은 부채꼴 200%", cd = 7, cost = 10 },
	E_HellGuard_2 = { name = "수호 자세", desc = "4초 동안 받는 피해 −30%", cd = 20, cost = 12 },
	E_HellKnight_1 = { name = "지옥검 내려찍기", desc = "주변 9m 340% 화염 + 넉백", cd = 10, cost = 26, element = "fire" },
	E_HellKnight_2 = { name = "불꽃 베기", desc = "앞쪽 8m 부채꼴 300% 화염", cd = 8, cost = 22, element = "fire" },
	E_HellKnight_3 = { name = "기사의 맹세", desc = "6초 동안 받는 피해 −35%", cd = 26, cost = 22 },
	E_Ramansis_1 = { name = "차원 틈", desc = "앞으로 14m 틈을 열고 지나가며 280% — 그 끝에 선다", cd = 11, cost = 24 },
	E_Ramansis_4 = { name = "그림자 덮치기", desc = "20m 안 적에게 뛰어들어 300%", cd = 12, cost = 24 },
	E_Ramansis_2 = { name = "어둠 기둥", desc = "가까운 적 둘레 네 곳에 1초 뒤 어둠 기둥, 각 260%", cd = 13, cost = 28, element = "dark" },
	E_Abyssfish_1 = { name = "심연 물기", desc = "앞쪽 3m 150%", cd = 6, cost = 6 },
	-- 6층 스톰거쉬(원작 이름·효과 일곱, 수치 설계 — 원작: 정수로 얻은 스킬은 몬스터보다 약하다)
	E_Stormgush_1 = { name = "폭풍의 눈", desc = "5초 동안 반경 10m 적을 내 쪽으로 끌어당긴다(0.5초마다 40% 바람, 넉백 면역은 버틴다, 원작)", cd = 18, cost = 26, element = "wind" },
	E_Stormgush_2 = { name = "용맥", desc = "가까운 적 아래 표식 → 1.2초 뒤 공기 기둥 300% → 그 자리 4초 소용돌이(묶임, 초당 40%, 원작)", cd = 14, cost = 26, element = "wind" },
	E_Stormgush_3 = { name = "폭군의 포효", desc = "반경 10m 적 2초 기절(원작)", cd = 24, cost = 26 },
	E_Stormgush_4 = { name = "폭풍의 혈족", desc = "10초 동안 초당 체력 2% 재생 + 공격력 +25%(원작 효과 → 수치 설계)", cd = 35, cost = 24 },
	E_Stormgush_5 = { name = "기우제", desc = "12초 동안 반경 14m 비 — 안에 있으면 내 공격력 +20%·초당 체력 1%, 적은 둔화 30%·받는 피해 +10%(원작)", cd = 40, cost = 28 },
	E_Stormgush_6 = { name = "폭풍부름", desc = "주변 바람을 빨아들여 영혼력 30% 회복, 기우제 비 안이면 체력도 15%(원작)", cd = 30, cost = 0 },
	E_Stormgush_7 = { name = "폭풍의 제사장", desc = "3초 동안 못 움직이는 대신 모든 피해 면역 → 20초 동안 받는 피해 −40% + 주변 8m 초당 100%, 그동안 스킬 사용 불가(원작)", cd = 90, cost = 40 },
	-- 6층 아틀란테 (심해 거인 [칼날 급류]·[생명의 근원]·[영혼 잠수]·[거인의 피] 이름·효과 원작, 나가쿨로스·리우모비딕 설계)
	E_DeepGiant_1 = { name = "칼날 급류", desc = "앞으로 날카로운 물길 수십 갈래, 각 60% 물(원작)", cd = 12, cost = 26, element = "water" },
	E_DeepGiant_2 = { name = "생명의 근원", desc = "심장에 비축한 생명력으로 체력 25% 회복, 대신 8초 동안 받는 피해 +20%(원작)", cd = 40, cost = 24 },
	E_DeepGiant_3 = { name = "영혼 잠수", desc = "쓴 영혼력에 비례해 영혼력이 차오른다 — 비어 있는 영혼력의 40% 회복(원작)", cd = 45, cost = 0 },
	E_DeepGiant_4 = { name = "거인의 피", desc = "15초 동안 거인으로 변신 — 공격력 +30%, 받는 피해 −25%, 넉백 면역(원작: 변신기)", cd = 50, cost = 34, transform = true },
	E_NagaColossus_1 = { name = "삼지창 투척", desc = "삼지창을 던져 250% 물 + 관통(설계)", cd = 9, cost = 18, element = "water" },
	E_NagaColossus_2 = { name = "물기둥 셋", desc = "가까운 적 둘레에 물기둥 셋, 각 200%(설계)", cd = 14, cost = 22, element = "water" },
	E_RiuMobydick_1 = { name = "고래 돌진", desc = "앞으로 20m 돌진, 부딪힌 적 260% + 큰 넉백(설계)", cd = 12, cost = 20 },
	E_RiuMobydick_2 = { name = "물기둥", desc = "주변 10m 물기둥 240% + 띄움(설계)", cd = 16, cost = 22, element = "water" },
	-- 7층 아이스록 3등급(원작 이름만 → 효과 설계)
	E_StoneWinter_1 = { name = "눈사태", desc = "가까운 적 둘레 다섯 곳에 얼음 바위, 각 260% 냉기", cd = 14, cost = 26, element = "frost" },
	E_StoneWinter_2 = { name = "빙벽", desc = "8초 동안 받는 피해 −40%", cd = 30, cost = 22 },
	E_StoneWinter_3 = { name = "동토 강타", desc = "주변 12m 300% 냉기 + 1초 기절", cd = 16, cost = 26, element = "frost" },
	E_FrostGuardian_1 = { name = "빙결 창", desc = "앞쪽 9m 찌르기 320% 냉기 + 2초 둔화 50%", cd = 9, cost = 20, element = "frost" },
	E_FrostGuardian_2 = { name = "서리 방패", desc = "6초 동안 받는 피해 −50%", cd = 26, cost = 20 },
	E_FrostGuardian_3 = { name = "얼음 감옥", desc = "주변 10m 적 2초 묶음 + 180% 냉기", cd = 20, cost = 24, element = "frost" },
	E_GlacierGiant_1 = { name = "빙하 던지기", desc = "얼음덩이 340% 냉기 + 맞은 자리 5m 둔화", cd = 10, cost = 22, element = "frost" },
	E_GlacierGiant_2 = { name = "한파", desc = "주변 14m 적 4초 둔화 50% + 200% 냉기", cd = 18, cost = 24, element = "frost" },
	E_GlacierGiant_3 = { name = "짓밟기", desc = "앞쪽 6m 380% + 넉백", cd = 11, cost = 22 },
	E_Meran_1 = { name = "서리 숨결", desc = "앞쪽 12m 부채꼴 300% 냉기 + 둔화", cd = 12, cost = 24, element = "frost" },
	E_Meran_2 = { name = "고드름 비", desc = "가까운 적 둘레 네 곳 각 240% 냉기", cd = 14, cost = 24, element = "frost" },
	E_Meran_3 = { name = "활강", desc = "가까운 적에게 날아들어 280%", cd = 10, cost = 20 },
	-- 6층 해골섬·종말의 기억 (해골왕 [광역 저주]·[영혼 흡수]·[영원한 해방] 이름은 원작 패턴, 짐승 = 빙결검사 핵심 정수(원작) → 효과·수치 설계)
	E_SkullKing_1 = { name = "광역 저주", desc = "주변 12m 적에게 8초 동안 받는 피해 +20% 저주(설계)", cd = 20, cost = 24, element = "dark" },
	E_SkullKing_2 = { name = "영혼 흡수", desc = "5초 동안 받는 피해 −60% + 초당 체력 3% 회복(원작 이름, 효과 설계)", cd = 40, cost = 30 },
	E_SkullKing_3 = { name = "영원한 해방", desc = "10초 동안 공격력 +30%·이동 속도 +20%(원작 이름, 효과 설계)", cd = 45, cost = 28 },
	E_DoomZealot_1 = { name = "불꽃 철퇴", desc = "앞쪽 7m 부채꼴 300% 화염 + 3초 화상(설계)", cd = 10, cost = 20, element = "fire" },
	E_DoomZealot_2 = { name = "수문장의 맹세", desc = "6초 동안 받는 피해 −35%(설계)", cd = 28, cost = 20 },
	E_DoomMemory_1 = { name = "되살아난 기억", desc = "주변 10m 220% 어둠 + 1.5초 공포(설계)", cd = 14, cost = 22, element = "dark" },
	E_DoomMemory_2 = { name = "잔상", desc = "앞으로 14m 스쳐 지나가며 200%(설계)", cd = 10, cost = 16 },
	E_CharmFlower_1 = { name = "매료", desc = "가까운 적 하나를 끌어당겨 2초 기절(설계)", cd = 16, cost = 20 },
	E_CharmFlower_2 = { name = "가시 덩굴", desc = "주변 9m 200% + 3초 묶음(설계)", cd = 14, cost = 22, element = "earth" },
	E_MirrorHound_1 = { name = "거울 돌진", desc = "앞으로 18m 돌진 240% + 넉백(설계)", cd = 10, cost = 18 },
	E_MirrorHound_2 = { name = "비친 그림자", desc = "8초 동안 내 그림자 둘이 함께 싸운다(각 70%, 설계)", cd = 40, cost = 30 },
	E_DoomBeast_1 = { name = "빙결검", desc = "앞쪽 8m 부채꼴 380% 냉기 + 1.5초 빙결(설계)", cd = 12, cost = 26, element = "frost" },
	E_DoomBeast_2 = { name = "서리 칼바람", desc = "얼음 칼날을 날려 300% 냉기 관통(설계)", cd = 9, cost = 22, element = "frost" },
	E_DoomBeast_3 = { name = "혹한", desc = "주변 14m에 4초 동안 혹한 — 0.5초마다 60% 냉기 + 둔화 50%(설계)", cd = 30, cost = 32, element = "frost" },
	---------------------------------------------------------------- 1~7층 균열 (12-03 밤) — 원작 이름은 원작, 효과·수치 설계
	E_Blatter_1 = { name = "원한", desc = "10초 동안 주변 12m 적에게 0.5초마다 25% 어둠 + 둔화 20%(원작 [원한]: 범위 안 치유·재생 감소 → 몬스터에게는 지속 피해, 설계)", cd = 25, cost = 24, element = "dark" },
	E_Blatter_2 = { name = "저주의 돌격", desc = "앞으로 14m 돌진 260% + 넉백(설계)", cd = 12, cost = 20 },
	E_Camborimer_1 = { name = "제물 각인", desc = "주변 10m 적 셋까지 붉은 문신 + 120% 어둠, 8초 동안 제물 하나마다 공격력 +8%(원작: 제물 수만큼 육체 능력 상승 → 수치 설계)", cd = 16, cost = 22, element = "dark" },
	E_Camborimer_2 = { name = "영생자", desc = "6초 동안 최대 체력 20% 회복 + 받는 피해 −20%(이름 원작, 효과 설계)", cd = 30, cost = 24 },
	E_Camborimer_3 = { name = "피의 주인", desc = "주변 10m 220% 어둠, 맞힌 적마다 체력 3% 회복(이름 원작, 효과 설계)", cd = 16, cost = 26, element = "dark" },
	E_Kirdui_1 = { name = "휘두르기", desc = "앞쪽 10m 넓은 부채꼴 300% + 넉백(원작: 오우거의 [휘두르기])", cd = 12, cost = 24 },
	E_Kirdui_2 = { name = "검은 포효", desc = "주변 9m 적 2초 공포(설계)", cd = 20, cost = 18 },
	E_KingSlime_1 = { name = "내려앉기", desc = "제자리 착지 충격 — 주변 8m 220% + 0.8초 기절(설계)", cd = 12, cost = 20 },
	E_KingSlime_2 = { name = "분열", desc = "8초 동안 작은 슬라임 둘(각 50%)이 함께 싸운다(설계)", cd = 30, cost = 26 },
	E_Ildium_1 = { name = "강철화", desc = "6초 동안 받는 피해 −50%(설계)", cd = 24, cost = 20 },
	E_Ildium_2 = { name = "회전 베기", desc = "주변 7m 240%(설계)", cd = 10, cost = 18 },
	E_GunBoss_1 = { name = "난사", desc = "앞쪽 부채꼴로 다섯 발, 각 90%(설계)", cd = 9, cost = 18 },
	E_GunBoss_2 = { name = "저격", desc = "멀리까지 꿰뚫는 한 발 400%(설계)", cd = 14, cost = 24 },
	E_DoomKnight_1 = { name = "종복", desc = "혼령마를 불러 15초 함께 싸운다(원작, 120%)", cd = 35, cost = 30 },
	E_DoomKnight_2 = { name = "기사의 돌격", desc = "앞으로 16m 돌진 280% + 넉백(설계)", cd = 12, cost = 22 },
	E_Kalpion_1 = { name = "황금 독니", desc = "가까운 적에게 뛰어들어 320% + 5초 중독(설계)", cd = 10, cost = 24, element = "poison" },
	E_Kalpion_2 = { name = "황금 비", desc = "조준한 곳 둘레에 금화 여섯 — 각 3m 160%(설계)", cd = 16, cost = 26 },
	E_Doppel_1 = { name = "바꿔치기", desc = "그림자 분신(8초, 70%)을 남기고 뒤로 10m 물러난다(원작: 분신체와 본체의 위치를 바꾼다)", cd = 18, cost = 22 },
	E_Doppel_2 = { name = "결정화", desc = "3초 동안 받는 피해 −90%(원작 도플갱어 [결정화])", cd = 45, cost = 30 },
	E_Pianil_1 = { name = "재의 낙인", desc = "가까운 적 하나에 회색 낙인 — 8초 동안 받는 피해 +15% + 화상(원작 이름)", cd = 14, cost = 22, element = "fire" },
	E_Pianil_2 = { name = "잿불의 종", desc = "잿불 정령 둘을 불러 12초(각 80%, 원작: 소환기)", cd = 30, cost = 28, element = "fire" },
	E_Herja_1 = { name = "파동 연결", desc = "앞 적 하나 320% — 그와 이어진 가까운 적 하나도 같은 피해(원작 이름, 효과 설계)", cd = 12, cost = 24 },
	E_Herja_2 = { name = "외눈의 시선", desc = "앞으로 곧은 빛줄기 28m, 280%(설계)", cd = 14, cost = 24 },
	E_Hausiel_1 = { name = "방어체계", desc = "10초 동안 1초마다 주변 18m 적 하나에 마력포 100%(원작 이름)", cd = 30, cost = 30 },
	E_Mortis_1 = { name = "꿈의 왕국", desc = "12초 동안 주변 14m를 꿈의 왕국으로 — 안의 적 둔화 40% + 0.5초마다 30% 어둠(원작 이름)", cd = 40, cost = 36, element = "dark" },
	E_Balantis_1 = { name = "일식", desc = "주변 16m 300% 어둠 + 2초 공포(원작 이름)", cd = 20, cost = 32, element = "dark" },
	E_Balantis_2 = { name = "부정 물질", desc = "흑색 불꽃이 주변 14m를 6초 동안 덮는다 — 0.5초마다 70% 화염(원작)", cd = 28, cost = 34, element = "fire" },
	E_Balantis_3 = { name = "쇄국", desc = "10초 오오라 — 주변 12m 적 둔화 50% + 받는 피해 +15%(원작: 오오라형)", cd = 30, cost = 30 },
	E_Balantis_4 = { name = "미래 확정", desc = "8초 동안 공격력 +40%·받는 피해 −30%(원작 이름)", cd = 40, cost = 34 },
	E_Gachabon_1 = { name = "뼈 폭풍", desc = "주변 9m 260%(설계)", cd = 12, cost = 22 },
	E_Gachabon_2 = { name = "위험부담", desc = "10초 동안 공격력 +40%, 받는 피해 +20%(이름 원작, 효과 설계)", cd = 30, cost = 20 },
	E_BoneKnight_1 = { name = "생기 흡수", desc = "앞쪽 6m 200%, 맞힌 적마다 체력 3% 회복(원작: 타격 시 생명력 회복)", cd = 9, cost = 16 },
	E_CorpseGolem_1 = { name = "살점폭발", desc = "주변 7m 180% + 4초 중독(원작)", cd = 12, cost = 18, element = "poison" },
	E_IceOrcShaman_1 = { name = "강철빙벽", desc = "6초 동안 받는 피해 −40%(원작)", cd = 22, cost = 18, element = "frost" },
	E_Yeti_1 = { name = "서리 할퀴기", desc = "앞쪽 6m 냉기 200% + 2초 둔화 40%(설계)", cd = 10, cost = 16, element = "frost" },
	E_Katumba_1 = { name = "설원의 포효", desc = "주변 9m 냉기 160% + 1초 속박(설계)", cd = 14, cost = 18, element = "frost" },
	E_GoblinBomber_1 = { name = "폭탄 던지기", desc = "조준한 곳 6m 화염 220%(설계)", cd = 10, cost = 18, element = "fire" },
	E_KoboldGunner_1 = { name = "속사", desc = "앞으로 세 발, 각 80%(설계)", cd = 8, cost = 12 },
	E_CannonGolem_1 = { name = "포격", desc = "조준한 곳 7m 250% — 1초 뒤 떨어진다(설계)", cd = 14, cost = 20 },
	E_WhiteArmorGuard_1 = { name = "백갑 내려찍기", desc = "앞 지점 6m 230% + 1초 기절(설계)", cd = 12, cost = 20 },
	E_GreenArmorScout_1 = { name = "탐사 돌진", desc = "앞으로 16m 돌진 220%(설계)", cd = 10, cost = 18 },
	E_SilverProphet_1 = { name = "예언", desc = "주변 10m 적 2초 공포(설계)", cd = 18, cost = 18 },
	E_BlueWhiteJudge_1 = { name = "심판의 화살", desc = "꿰뚫는 화살 300%(설계)", cd = 10, cost = 20 },
	E_Manticore_1 = { name = "가시 꼬리", desc = "독 가시 250% + 4초 중독(설계)", cd = 10, cost = 20, element = "poison" },
	E_Manticore_2 = { name = "도약", desc = "가까운 적에게 뛰어올라 내려찍기 — 주변 5m 240%(이름 원작, 효과 설계)", cd = 10, cost = 18 },
	E_Bicorn_1 = { name = "이각 돌진", desc = "앞으로 18m 돌진 260% + 넉백(설계)", cd = 11, cost = 20 },
	E_Kulbes_1 = { name = "그림자 물기", desc = "가까운 적에게 뛰어들어 260% + 출혈(설계)", cd = 10, cost = 20 },
	E_Humerite_1 = { name = "모방", desc = "8초 동안 나를 닮은 그림자 하나(80%, 설계)", cd = 26, cost = 22 },
	E_Illumanica_1 = { name = "검붉은 샘", desc = "주변 9m 220% + 체력 10% 회복(설계)", cd = 18, cost = 26 },
	E_Illumanica_2 = { name = "촉수", desc = "앞으로 10m 줄 250%(설계)", cd = 10, cost = 22 },
	E_BalantisMage_1 = { name = "빙결 화살", desc = "냉기 화살 280% + 2초 둔화 40%(설계)", cd = 9, cost = 20, element = "frost" },
	E_BalantisCourtKnight_1 = { name = "궁정 검술", desc = "앞쪽 7m 부채꼴 300%(설계)", cd = 9, cost = 22 },
	E_BalantisCourtKnight_2 = { name = "수호의 맹세", desc = "6초 동안 받는 피해 −35%(설계)", cd = 24, cost = 22 },
	E_BalantisKnight_1 = { name = "기사 돌격", desc = "앞으로 14m 돌진 220%(설계)", cd = 10, cost = 18 },
	E_IceMass_1 = { name = "빙괴 낙하", desc = "조준한 곳 7m 냉기 240% + 1초 빙결(설계)", cd = 14, cost = 22, element = "frost" },
	E_FrozenMimic_1 = { name = "덥석", desc = "앞쪽 5m 260% + 1.5초 속박(설계)", cd = 10, cost = 18 },
	E_GoldGolem_1 = { name = "황금 주먹", desc = "앞 지점 5m 260% + 1초 기절(설계)", cd = 11, cost = 20 },
	E_GoldScarab_1 = { name = "굴러 들이받기", desc = "앞으로 12m 돌진 200%(설계)", cd = 9, cost = 16 },
	E_IronCavalry_1 = { name = "철기 돌격", desc = "앞으로 16m 돌진 220%(설계)", cd = 10, cost = 18 },
	E_IronLizardman_1 = { name = "철갑 할퀴기", desc = "앞쪽 5m 부채꼴 200%(설계)", cd = 8, cost = 14 },
	E_GuardianEye_1 = { name = "응시 광선", desc = "빛줄기 한 발 160%(설계)", cd = 7, cost = 12 },
	E_Owlbear_1 = { name = "할퀴기", desc = "앞쪽 5m 부채꼴 180%(설계)", cd = 8, cost = 12 },
	E_IceGolem_1 = { name = "둔화 오러", desc = "8초 동안 주변 9m 적 둔화 30%(원작 몬스터 능력: 둔화 오러)", cd = 22, cost = 16, element = "frost" },
	E_FrostWolf_1 = { name = "서리 물기", desc = "가까운 적 하나 150% 냉기 + 1.5초 둔화(설계)", cd = 8, cost = 10, element = "frost" },
	E_Mummy_1 = { name = "붕대 휘감기", desc = "가까운 적 하나 100% + 1.5초 속박(설계)", cd = 10, cost = 10 },
	E_GoblinMiner_1 = { name = "곡괭이질", desc = "앞 지점 4m 200%(설계)", cd = 8, cost = 12 },
	E_MineralSlime_1 = { name = "산성 점액", desc = "점액 한 덩이 150% + 3초 중독(설계)", cd = 8, cost = 12, element = "poison" },
	E_GargoyleStatue_1 = { name = "악의 소리", desc = "주변 8m 120% + 1.5초 공포(원작 이름)", cd = 16, cost = 14 },
	E_CopperGolem_1 = { name = "구리 주먹", desc = "앞 지점 5m 220%(설계)", cd = 10, cost = 16 },
	E_HobgoblinMiner_1 = { name = "대곡괭이 내려찍기", desc = "앞 지점 6m 240% + 0.8초 기절(설계)", cd = 11, cost = 18 },
	E_Buriedan_1 = { name = "묻힌 자의 도끼", desc = "앞쪽 5m 부채꼴 170%(설계)", cd = 8, cost = 12 },
	E_SpiritHorse_1 = { name = "혼령 질주", desc = "6초 동안 이동 속도 +35%(설계)", cd = 20, cost = 14 },
	E_RiftLight_1 = { name = "빛살", desc = "꿰뚫는 빛 260% 신성(설계)", cd = 9, cost = 20, element = "holy" },
	E_BalantisFixer_1 = { name = "처리", desc = "가까운 적에게 파고들어 240%(설계)", cd = 9, cost = 16 },
	-- 희귀 보물 자리 · 균열 공용(12-04)
	E_Mimic_1 = { name = "보물창고", desc = "이번 판에 주운 마석·정수·희귀 보물을 아공간 창고에 넣는다 — 쓰러져도 떨구지 않는다(원작: 개인 아공간 창고를 연다, 영혼력 소모 없음 → 가방이 생기기 전엔 설계)", cd = 300, cost = 0 },
	E_Imp_1 = { name = "불씨", desc = "불씨를 쏘아 180% 화염(설계)", cd = 7, cost = 12, element = "fire" },
	-- 10층 심연 (녹타르 액티브 셋은 기획서 설계, 스닉투라 [자가 복제]·[멸망의 씨앗]·[독액분출]·크립티드 [타락의 전조] 이름은 원작)
	E_Noctar_1 = { name = "공허 붕괴", desc = "가까운 적 자리 반경 8m를 끌어당긴 뒤 3초 후 폭발 600% 어둠", cd = 20, cost = 40, element = "dark" },
	E_Noctar_2 = { name = "그림자 분신", desc = "그림자 분신 둘을 불러낸다(20초)", cd = 40, cost = 34 },
	E_Noctar_3 = { name = "심연의 문", desc = "가까운 적 등 뒤로 순간이동해 300% 어둠", cd = 12, cost = 26, element = "dark" },
	E_Snigtura_1 = { name = "자가 복제", desc = "나를 닮은 분신(아군)을 불러낸다(25초, 원작)", cd = 45, cost = 36 },
	E_Snigtura_2 = { name = "멸망의 씨앗", desc = "20m 안 무작위 적 하나에 피할 수 없는 일격 400%(원작 이름)", cd = 10, cost = 26 },
	E_Snigtura_3 = { name = "독액분출", desc = "앞쪽 10m 부채꼴 300% 독 + 강한 중독(원작 이름)", cd = 12, cost = 28, element = "poison" },
	E_Gilthigos_1 = { name = "붉은 마안", desc = "앞쪽 16m 적 하나를 노려 8초 동안 받는 피해 +25%(원작 [??색 마안] → 색 설계)", cd = 16, cost = 24 },
	E_Gilthigos_2 = { name = "검은 마안", desc = "주변 12m 적 2초 공포(원작 [??색 마안] → 색 설계)", cd = 20, cost = 24 },
	E_Gilthigos_3 = { name = "금빛 마안", desc = "8초 동안 공격력 +30%(원작 [??색 마안] → 색 설계)", cd = 30, cost = 26 },
	E_Kryptid_1 = { name = "타락의 전조", desc = "가까운 적 자리에 표식 — 3초 뒤 반경 7m 500% 어둠 + 공포(원작 이름)", cd = 16, cost = 32, element = "dark" },
	E_Kryptid_2 = { name = "그림자 손아귀", desc = "주변 14m 적을 끌어당기며 220%", cd = 14, cost = 24 },
	E_Kryptid_3 = { name = "어둠의 장막", desc = "6초 동안 받는 피해 −30%", cd = 26, cost = 22 },
	-- 9층 히든 필드 이터널 홀 ([토성체] 이름만 원작, 나머지 설계)
	E_PrimalEarth_1 = { name = "대지 융기", desc = "주변 12m 360% 대지 + 넉백", cd = 11, cost = 30, element = "earth" },
	E_PrimalEarth_2 = { name = "토성체", desc = "6초 동안 몸이 흙이 된다 — 받는 피해 −40%(원작 이름)", cd = 30, cost = 30 },
	E_PrimalEarth_3 = { name = "바위 비", desc = "가까운 적 둘레 다섯 곳에 1초 뒤 바위, 각 260% 대지", cd = 13, cost = 30, element = "earth" },
	E_PrimalWater_1 = { name = "해일", desc = "앞쪽 14m 부채꼴 380% + 3초 둔화", cd = 13, cost = 30 },
	E_PrimalWater_2 = { name = "물의 감옥", desc = "가까운 적 하나 260% + 2.5초 기절", cd = 16, cost = 28 },
	E_PrimalWater_3 = { name = "맑은 샘", desc = "6초 동안 최대 체력의 30% 회복", cd = 40, cost = 32 },
	E_PrimalFire_1 = { name = "불꽃 폭풍", desc = "주변 12m 400% 화염", cd = 12, cost = 32, element = "fire" },
	E_PrimalFire_2 = { name = "화염 창", desc = "불의 창 420% 화염 + 4초 화상", cd = 9, cost = 26, element = "fire" },
	E_PrimalFire_3 = { name = "불의 땅", desc = "발밑 반경 10m, 5초 동안 1초마다 100% 화염", cd = 28, cost = 34, element = "fire" },
	E_PrimalWind_1 = { name = "회오리", desc = "주변 12m 적을 끌어당기며 300%", cd = 13, cost = 28 },
	E_PrimalWind_2 = { name = "질풍 돌진", desc = "앞으로 24m 돌진 320%", cd = 10, cost = 24 },
	E_PrimalWind_3 = { name = "바람의 장막", desc = "6초 동안 받는 피해 −30%, 이동 속도 +20%", cd = 30, cost = 28 },
	E_EarthSpirit_1 = { name = "흙 주먹", desc = "앞쪽 6m 300%", cd = 8, cost = 18 },
	E_EarthSpirit_2 = { name = "돌 껍질", desc = "5초 동안 받는 피해 −35%", cd = 24, cost = 18 },
	E_WaterSpirit_1 = { name = "물방울 쏘기", desc = "물방울 260% + 2초 둔화", cd = 7, cost = 16 },
	E_WaterSpirit_2 = { name = "물보라", desc = "주변 8m 180% + 2초 둔화", cd = 12, cost = 18 },
	E_FireSpirit_1 = { name = "불덩이", desc = "불덩이 280% 화염", cd = 7, cost = 16, element = "fire" },
	E_FireSpirit_2 = { name = "불꽃 튀기기", desc = "주변 7m 220% 화염", cd = 10, cost = 18, element = "fire" },
	E_WindSpirit_1 = { name = "바람 베기", desc = "앞쪽 8m 부채꼴 260%", cd = 8, cost = 16 },
	E_WindSpirit_2 = { name = "바람 도약", desc = "18m 안 적에게 뛰어들어 220%", cd = 10, cost = 16 },
}
for id, a in Essences.actives do
	a.id = id
	a.kind = "active"
	a.essence = true
end

-- fx: 패시브 효과 키 (전투 코드가 읽음)
--   trapDamage(받는 함정 피해 배수 −), bleedOnHit{chance, ratio, dur}, manastoneDrop(+확률), packHunt{atk, range},
--   lowHpAtk{below, atk}, dmgTakenRed(받는 피해 −), frontGuard(정면 피해 −), rangedTakenRed(투사체 피해 −),
--   knockImmune(넉백 면역), regenMult(자연 재생 +배수), slowOnHit{chance, mult, dur}, stunOnHit{chance, dur},
--   grudge(마지막으로 나를 때린 적에게 피해 +)
-- monsters = 같은 정수를 떨구는 몬스터 목록(변이종이 같은 종족 정수를 떨굴 때)
Essences.list = {
	-- 1층 · 수정동굴 (9등급)
	-- 고블린: 액티브는 원작(영문 위키 Bestiary/Rank 9: 덫 만들기). 패시브는 영문 위키 「고블린 독」 → 겜바바 아카이브 「마비독 부여」로 바꿈(12-04 사용자: 애매하면 아카이브)
	Goblin = { -- 스탯·패시브 원작(겜바바 아카이브 정수 도감, 12-04: ±1은 도감 표기 그대로), 효과 수치·액티브 설계
		name = "고블린", grade = 9, monster = "Goblin",
		stats = { ["인내심"] = 1, ["후각"] = 1, ["독 내성"] = 1, ["손재주"] = 1, ["시각"] = 1 },
		passive = { name = "마비독 부여", desc = "근접 무기로 칠 때마다 마비독: 3초 약한 중독 + 둔화 15%(원작: 근접 무기 사용 시 마비독 상시 부여)", fx = { paraPoison = { ratio = 0.05, dur = 3, slow = 0.85 } } },
		colors = { { name = "보라", color = C.purple, active = "E_Goblin_2" } },
	},
	Ghoul = {
		name = "구울", grade = 9, monster = "Ghoul",
		stats = { ["근력"] = 8, ["민첩"] = 8, ["고통내성"] = 4 },
		passive = { name = "썩은 손톱", desc = "공격 시 10% 확률로 출혈", fx = { bleedOnHit = { chance = 0.1, ratio = 0.2, dur = 4 } } },
		colors = { { name = "빨강", color = C.red, active = "E_Ghoul_1" }, { name = "회색", color = C.gray, active = "E_Ghoul_2" } },
	},
	Gnome = {
		name = "노움", grade = 9, monster = "Gnome",
		stats = { ["골강도"] = 8, ["대지 내성"] = 8, ["지구력"] = 4 },
		passive = { name = "광맥 감각", desc = "마석 드롭 +5%", fx = { manastoneDrop = 0.05 } },
		-- 원작 액티브 「동화」(영문 위키 Essence: 특정 구역에 쓰면 녹아든다) → 황토. 갈색 돌 던지기는 설계
		colors = { { name = "갈색", color = C.brown, active = "E_Gnome_1" }, { name = "황토", color = C.tan, active = "E_Gnome_3" } },
	},
	BladeWolf = {
		name = "칼날늑대", grade = 9, monster = "BladeWolf",
		stats = { ["민첩"] = 10, ["후각"] = 5, ["절삭력"] = 5 },
		passive = { name = "무리 사냥", desc = "아군 근처(25m)에서 공격력 +5%", fx = { packHunt = { atk = 0.05, range = 25 } } },
		colors = { { name = "강철", color = C.steel, active = "E_BladeWolf_1" }, { name = "빨강", color = C.red, active = "E_BladeWolf_2" } },
	},
	-- 2층 · 고블린 숲 (9등급) — 원작 수치(영문 위키 Bestiary/Rank 9 · 겜바바 아카이브 정수 도감, 12-04: 인식방해 +6·집착 +7까지 원작 표기 스탯으로 넣음)
	GoblinArcher = {
		name = "고블린 궁수", grade = 9, monster = "GoblinArcher",
		stats = { ["민첩"] = 2, ["유연성"] = 4, ["시각"] = 6, ["후각"] = 2, ["인지력"] = 2, ["인식방해"] = 6, ["명중률"] = 8, ["독 내성"] = 4, ["집착"] = 7 },
		passive = { name = "독화살", desc = "활 공격에 독 피해", fx = { bowPoison = { ratio = 0.2, dur = 4 } } },
		colors = { { name = "초록", color = C.green, active = "E_GoblinArcher_1" } },
	},
	-- 고블린 검사: 원작에 정수 정보 없음 → 원작 행동(시미터, 뒤로 돌아 들어와 휘둘러 벰)에 맞춰 설계
	GoblinSword = {
		name = "고블린 검사", grade = 9, monster = "GoblinSword",
		stats = { ["절삭력"] = 8, ["민첩"] = 6, ["유연성"] = 6 },
		passive = { name = "뒤치기", desc = "적의 등 뒤에서 공격하면 피해 +15%", fx = { backstab = 0.15 } },
		colors = { { name = "강철", color = C.steel, active = "E_GoblinSword_1" } },
	},
	-- 홉고블린(7등급): 원작에 생김새·패턴·정수 없음 → 고블린 무리의 큰 개체로 설계(예산 70)
	Hobgoblin = {
		name = "홉고블린", grade = 7, monster = "Hobgoblin",
		stats = { ["근력"] = 24, ["체중"] = 14, ["고통내성"] = 16, ["물리 내성"] = 6 },
		passive = { name = "위압", desc = "공격 시 10% 확률로 적 1.5초 공포", fx = { fearOnHit = { chance = 0.1, dur = 1.5 } } },
		colors = { { name = "갈색", color = C.brown, active = "E_Hobgoblin_1" }, { name = "빨강", color = C.red, active = "E_Hobgoblin_2" } },
	},
	---------------------------------------------------------------- 2층 짐승의 소굴 (원작에 정수 정보 없음 → 설계)
	GiantBladeWolf = {
		name = "거대칼날늑대", grade = 9, monster = "GiantBladeWolf",
		stats = { ["근력"] = 8, ["민첩"] = 6, ["후각"] = 6 },
		passive = { name = "거구", desc = "넉백 면역", fx = { knockImmune = true } },
		colors = { { name = "강철", color = C.steel, active = "E_GiantBladeWolf_1" } },
	},
	BloodBladeWolf = {
		name = "핏빛칼날늑대", grade = 9, monster = "BloodBladeWolf",
		stats = { ["민첩"] = 8, ["절삭력"] = 6, ["후각"] = 6 },
		passive = { name = "피 냄새", desc = "공격 시 15% 확률로 출혈", fx = { bleedOnHit = { chance = 0.15, ratio = 0.2, dur = 4 } } },
		colors = { { name = "빨강", color = C.red, active = "E_BloodBladeWolf_1" } },
	},
	WallMole = {
		name = "벽두더지", grade = 9, monster = "WallMole",
		stats = { ["골강도"] = 6, ["대지 내성"] = 8, ["청각"] = 6 },
		passive = { name = "굴 생활", desc = "받는 함정 피해 −30%", fx = { trapDamage = 0.3 } },
		colors = { { name = "갈색", color = C.brown, active = "E_WallMole_1" } },
	},
	WallMoleQueen = {
		name = "벽두더지 여왕", grade = 9, monster = "WallMoleQueen",
		stats = { ["골강도"] = 8, ["대지 내성"] = 6, ["지구력"] = 6 },
		passive = { name = "여왕의 굴", desc = "받는 피해 −4%", fx = { dmgTakenRed = 0.04 } },
		colors = { { name = "황토", color = C.tan, active = "E_WallMoleQueen_1" } },
	},
	HalfMoonRockBear = {
		name = "반달바위곰", grade = 9, monster = "HalfMoonRockBear",
		stats = { ["근력"] = 8, ["체중"] = 8, ["고통내성"] = 4 },
		passive = { name = "두꺼운 가죽", desc = "받는 피해 −5%", fx = { dmgTakenRed = 0.05 } },
		colors = { { name = "갈색", color = C.brown, active = "E_HalfMoonRockBear_1" } },
	},
	Vulkar = {
		name = "불카르", grade = 9, monster = "Vulkar",
		stats = { ["민첩"] = 10, ["시각"] = 6, ["도약력"] = 4 },
		passive = { name = "높은 눈", desc = "등 뒤에서 공격하면 피해 +10%", fx = { backstab = 0.1 } },
		colors = { { name = "회색", color = C.gray, active = "E_Vulkar_1" } },
	},
	SaberTiger = {
		name = "샤벨타이거", grade = 8, monster = "SaberTiger",
		stats = { ["근력"] = 14, ["민첩"] = 14, ["절삭력"] = 12 },
		passive = { name = "긴 송곳니", desc = "공격 시 15% 확률로 출혈", fx = { bleedOnHit = { chance = 0.15, ratio = 0.3, dur = 4 } } },
		colors = { { name = "빨강", color = C.red, active = "E_SaberTiger_1" }, { name = "황토", color = C.tan, active = "E_SaberTiger_2" } },
	},
	Werewolf = {
		name = "웨어울프", grade = 8, monster = "Werewolf",
		stats = { ["근력"] = 12, ["민첩"] = 10, ["자연 재생력"] = 4, ["고통내성"] = 8 },
		passive = { name = "야수의 피", desc = "체력 40% 이하일 때 공격력 +15%", fx = { lowHpAtk = { below = 0.4, atk = 0.15 } } },
		colors = { { name = "회색", color = C.gray, active = "E_Werewolf_1" }, { name = "빨강", color = C.red, active = "E_Werewolf_2" } },
	},
	---------------------------------------------------------------- 2층 망자의 땅
	-- 스켈레톤: 전사·궁수·메이지도 같은 종족이라 스켈레톤 정수를 떨군다(설계)
	Skeleton = {
		name = "스켈레톤", grade = 9, monster = "Skeleton", monsters = { "SkeletonWarrior", "SkeletonArcher", "SkeletonMage" },
		stats = { ["골강도"] = 10, ["어둠 내성"] = 6, ["고통내성"] = 4 },
		passive = { name = "뼈 몸", desc = "받는 투사체 피해 −15%(화살·돌이 뼈 사이로 빠진다)", fx = { rangedTakenRed = 0.15 } },
		colors = { { name = "하양", color = C.white, active = "E_Skeleton_1" }, { name = "회색", color = C.gray, active = "E_Skeleton_2" } },
	},
	-- 밴시: 원작의 「원한의 징표」(먼저 친 사람을 끝까지 쫓음)를 패시브로 옮김(설계)
	Banshee = {
		name = "밴시", grade = 9, monster = "Banshee",
		stats = { ["정신력"] = 8, ["어둠 내성"] = 6, ["영혼력"] = 2 },
		passive = { name = "원한의 징표", desc = "마지막으로 나를 때린 적에게 주는 피해 +15%", fx = { grudge = 0.15 } },
		colors = { { name = "하양", color = C.white, active = "E_Banshee_1" } },
	},
	ElderGhoul = {
		name = "엘더 구울", grade = 8, monster = "ElderGhoul",
		stats = { ["근력"] = 14, ["민첩"] = 14, ["고통내성"] = 12 },
		passive = { name = "썩은 이빨", desc = "공격 시 20% 확률로 출혈", fx = { bleedOnHit = { chance = 0.2, ratio = 0.25, dur = 4 } } },
		colors = { { name = "빨강", color = C.red, active = "E_ElderGhoul_1" } },
	},
	GhoulLord = {
		name = "구울로드", grade = 8, monster = "GhoulLord",
		stats = { ["근력"] = 16, ["고통내성"] = 12, ["체중"] = 12 },
		passive = { name = "무리의 왕", desc = "아군 근처(25m)에서 공격력 +10%", fx = { packHunt = { atk = 0.1, range = 25 } } },
		colors = { { name = "검정", color = C.black, active = "E_GhoulLord_1" } },
	},
	-- 데스핀드: 원작 정수(나무위키 설정/정수, 영문 위키 Essence) — P 육체보존(재생력 크게 상승), A 망자의 부름(구울 소환).
	--   원작에서 초반 최상위권 정수, 탱커용. 스탯은 원작 수치가 없어 설계
	Deathfiend = {
		name = "데스핀드", grade = 8, monster = "Deathfiend",
		stats = { ["근력"] = 12, ["고통내성"] = 10, ["자연 재생력"] = 4, ["골강도"] = 8 },
		passive = { name = "육체보존", desc = "자연 재생 +150%", fx = { regenMult = 1.5 } },
		colors = { { name = "검정", color = C.black, active = "E_Deathfiend_1" } },
	},
	-- 키메라 울프: 원작(영문 위키 Bestiary/Rank 8) — 정수가 엄청난 힘을 주고, 액티브는 움직이지 못하게 하는 울음
	ChimeraWolf = {
		name = "키메라 울프", grade = 8, monster = "ChimeraWolf",
		stats = { ["근력"] = 24, ["체중"] = 8, ["민첩"] = 8 },
		passive = { name = "세 개의 머리", desc = "공격 시 15% 확률로 출혈", fx = { bleedOnHit = { chance = 0.15, ratio = 0.25, dur = 4 } } },
		colors = { { name = "빨강", color = C.red, active = "E_ChimeraWolf_1" } },
	},
	-- 듀라한(7등급): 원작은 물리 내성이 매우 높다는 것만 → 물리 내성 중심(설계)
	Dullahan = {
		name = "듀라한", grade = 7, monster = "Dullahan",
		stats = { ["물리 내성"] = 12, ["골강도"] = 20, ["근력"] = 14, ["어둠 내성"] = 6 },
		passive = { name = "목 없는 기사", desc = "받는 피해 −8%", fx = { dmgTakenRed = 0.08 } },
		colors = { { name = "검정", color = C.black, active = "E_Dullahan_1" }, { name = "강철", color = C.steel, active = "E_Dullahan_2" } },
	},
	---------------------------------------------------------------- 2층 바위사막
	CorruptedGnome = {
		name = "타락한 노움", grade = 9, monster = "CorruptedGnome",
		stats = { ["골강도"] = 6, ["어둠 내성"] = 8, ["대지 내성"] = 6 },
		passive = { name = "타락", desc = "공격 시 10% 확률로 2초 둔화 30%", fx = { slowOnHit = { chance = 0.1, mult = 0.7, dur = 2 } } },
		colors = { { name = "보라", color = C.purple, active = "E_CorruptedGnome_1" }, { name = "황토", color = C.tan, active = "E_Gnome_3" } },
	},
	Kobold = {
		name = "코볼트", grade = 9, monster = "Kobold",
		stats = { ["민첩"] = 8, ["시각"] = 6, ["절삭력"] = 6 },
		passive = { name = "셋이 한 조", desc = "아군 근처(20m)에서 공격력 +8%", fx = { packHunt = { atk = 0.08, range = 20 } } },
		colors = { { name = "갈색", color = C.brown, active = "E_Kobold_1" } },
	},
	KoboldShield = {
		name = "코볼트 방패병", grade = 9, monster = "KoboldShield",
		stats = { ["골강도"] = 8, ["체중"] = 6, ["물리 내성"] = 2 },
		passive = { name = "방패벽", desc = "정면에서 받는 피해 −10%", fx = { frontGuard = 0.1 } },
		colors = { { name = "강철", color = C.steel, active = "E_KoboldShield_1" } },
	},
	-- 스톤골렘: 원작 액티브 「진압」(상대를 못 움직이게, 피해를 입으면 풀림). 패시브·스탯은 설계(기획서 v0.2)
	StoneGolem = {
		name = "스톤골렘", grade = 8, monster = "StoneGolem",
		stats = { ["골강도"] = 18, ["체중"] = 16, ["물리 내성"] = 2 },
		passive = { name = "바위 피부", desc = "넉백 면역", fx = { knockImmune = true } },
		colors = { { name = "갈색", color = C.brown, active = "E_StoneGolem_1" } },
	},
	MegalithSoldier = {
		name = "거석병", grade = 8, monster = "MegalithSoldier",
		stats = { ["근력"] = 14, ["골강도"] = 14, ["체중"] = 12 },
		passive = { name = "돌의 무게", desc = "받는 피해 −6%", fx = { dmgTakenRed = 0.06 } },
		colors = { { name = "회색", color = C.gray, active = "E_MegalithSoldier_1" } },
	},
	Sandman = {
		name = "샌드맨", grade = 8, monster = "Sandman",
		stats = { ["민첩"] = 10, ["대지 내성"] = 14, ["유연성"] = 10, ["시각"] = 6 },
		passive = { name = "흩어지는 몸", desc = "받는 투사체 피해 −15%", fx = { rangedTakenRed = 0.15 } },
		colors = { { name = "모래", color = C.sand, active = "E_Sandman_1" } },
	},
	Sandworm = {
		name = "샌드웜", grade = 8, monster = "Sandworm",
		stats = { ["근력"] = 14, ["체중"] = 10, ["대지 내성"] = 16 },
		passive = { name = "땅울림", desc = "공격 시 10% 확률로 1초 기절", fx = { stunOnHit = { chance = 0.1, dur = 1 } } },
		colors = { { name = "모래", color = C.sand, active = "E_Sandworm_1" } },
	},
	-- 데쓰웜(5등급, 원작: 늘 상위 변이종). 정수 정보는 원작에 없어 설계, 5등급이라 2~3색
	Deathworm = {
		name = "데쓰웜", grade = 5, monster = "Deathworm",
		stats = { ["근력"] = 40, ["체중"] = 30, ["대지 내성"] = 40, ["물리 내성"] = 12, ["고통내성"] = 30 },
		passive = { name = "거대한 몸", desc = "넉백 면역, 받는 피해 −8%", fx = { knockImmune = true, dmgTakenRed = 0.08 } },
		colors = {
			{ name = "황토", color = C.tan, active = "E_Deathworm_1" },
			{ name = "모래", color = C.sand, active = "E_Deathworm_2" },
			{ name = "빨강", color = C.red, active = "E_Deathworm_3" },
		},
	},
	-- 1층 균열 「빙하굴」 수호자 — 원작: 수호자조차 7등급에 불과하다(12-03 밤 5 → 7등급으로 바로잡음). 7등급 ×1.5 = 105, 스탯·패시브 설계
	Tarunbas = {
		name = "폭군 타룬바스", grade = 7, guardian = true, rainbow = true, monster = "Tarunbas",
		stats = { ["근력"] = 30, ["냉기 내성"] = 26, ["체중"] = 15, ["고통내성"] = 15, ["자연 재생력"] = 5, ["골강도"] = 7 },
		passive = { name = "설원의 피", desc = "냉기 감응도 수치 1.5배(원작)", fx = { frostBlood = true } }, -- 겜바바 아카이브 정수 도감, 12-04
		colors = { { name = "무지개", color = C.blue, active = "E_Tarunbas_1" } },
		actives = { "E_Tarunbas_1", "E_Tarunbas_2" }, -- 무지개: 색에 상관없이 전부
	},
	---------------------------------------------------------------- 3층 순례자의 길
	-- 원작(나무위키 설정/정수·설정/몬스터)에 있는 것만 원작, 나머지는 설계. 8등급 예산 40 · 7등급 70 · 5등급 170
	Lizardman = { -- 설계
		name = "리자드맨", grade = 8, monster = "Lizardman",
		stats = { ["근력"] = 12, ["민첩성"] = 12, ["독 내성"] = 8, ["고통내성"] = 8 },
		passive = { name = "단단한 비늘", desc = "받는 피해 −5%", fx = { dmgTakenRed = 0.05 } },
		colors = { { name = "초록", color = C.green, active = "E_Lizardman_1" } },
	},
	LizardScout = { -- 액티브 「체온색적」 원작, 나머지 설계
		name = "리자드맨 척후병", grade = 8, monster = "LizardScout",
		stats = { ["시각"] = 10, ["민첩성"] = 10, ["명중률"] = 10, ["육감"] = 10 },
		passive = { name = "매복", desc = "등 뒤에서 공격하면 피해 +10%", fx = { backstab = 0.1 } },
		colors = { { name = "빨강", color = C.red, active = "E_LizardScout_1" } },
	},
	Frogman = { -- 패시브 「썩은 점액」 원작(둔기 공격 무조건 회피 — 무기 종류가 생기는 5단계에서 켠다), 나머지 설계
		name = "프로그맨", grade = 8, monster = "Frogman",
		stats = { ["유연성"] = 12, ["도약력"] = 10, ["독 내성"] = 10, ["민첩성"] = 8 },
		passive = { name = "썩은 점액", desc = "둔기 공격을 무조건 회피(무기 종류가 생기면 켜짐)", fx = { bluntDodge = true } },
		colors = { { name = "초록", color = C.green, active = "E_Frogman_1" } },
	},
	FrogShaman = { -- 설계
		name = "프로그맨 주술사", grade = 8, monster = "FrogShaman",
		stats = { ["정신력"] = 10, ["영혼력"] = 4, ["독 내성"] = 10, ["유연성"] = 10 },
		passive = { name = "주술 점액", desc = "공격 시 20% 확률로 3초 중독", fx = { poisonOnHit = { chance = 0.2, ratio = 0.15, dur = 3 } } },
		colors = { { name = "보라", color = C.purple, active = "E_FrogShaman_1" } },
	},
	Wormstone = { -- 설계(원작 행동: 저체온증)
		name = "웜스톤", grade = 8, monster = "Wormstone",
		stats = { ["골강도"] = 14, ["냉기 내성"] = 14, ["체중"] = 12 },
		passive = { name = "한기", desc = "공격 시 12% 확률로 저체온증(2초 둔화 30%)", fx = { slowOnHit = { chance = 0.12, mult = 0.7, dur = 2 } } },
		colors = { { name = "하양", color = C.white, active = "E_Wormstone_1" } },
	},
	IronFalcon = { -- 액티브 「철갑깃털」(초록) 원작, 효과·나머지 설계
		name = "아이언팔콘", grade = 8, monster = "IronFalcon",
		stats = { ["민첩성"] = 12, ["시각"] = 12, ["골강도"] = 8, ["명중률"] = 8 },
		passive = { name = "강철 깃털", desc = "받는 투사체 피해 −10%", fx = { rangedTakenRed = 0.1 } },
		colors = { { name = "초록", color = C.green, active = "E_IronFalcon_1" } },
	},
	SteelGuard = { -- 설계
		name = "강철언덕 수호병", grade = 8, monster = "SteelGuard",
		stats = { ["골강도"] = 14, ["체중"] = 10, ["물리 내성"] = 2, ["고통내성"] = 11 },
		passive = { name = "강철 방패", desc = "정면에서 받는 피해 −15%", fx = { frontGuard = 0.15 } },
		colors = { { name = "강철", color = C.steel, active = "E_SteelGuard_1" } },
	},
	Iantro = { -- 액티브 「균형추」 원작(쓰레기 정수로 유명), 나머지 설계
		name = "아이안트로", grade = 7, monster = "Iantro",
		stats = { ["체중"] = 24, ["골강도"] = 20, ["고통내성"] = 16, ["근력"] = 10 },
		passive = { name = "무거운 몸", desc = "받는 피해 −5%", fx = { dmgTakenRed = 0.05 } },
		colors = { { name = "회색", color = C.gray, active = "E_Iantro_1" } },
	},
	OrcWarrior = { -- 설계
		name = "오크 전사", grade = 8, monster = "OrcWarrior",
		stats = { ["근력"] = 16, ["고통내성"] = 12, ["투쟁심"] = 12 },
		passive = { name = "전사의 피", desc = "체력 40% 이하일 때 공격력 +12%", fx = { lowHpAtk = { below = 0.4, atk = 0.12 } } },
		colors = { { name = "빨강", color = C.red, active = "E_OrcWarrior_1" } },
	},
	OrcArcher = { -- 설계
		name = "오크 궁수", grade = 8, monster = "OrcArcher",
		stats = { ["근력"] = 8, ["시각"] = 12, ["명중률"] = 12, ["민첩성"] = 8 },
		passive = { name = "부족 전술", desc = "아군 근처(25m)에서 공격력 +6%", fx = { packHunt = { atk = 0.06, range = 25 } } },
		colors = { { name = "갈색", color = C.brown, active = "E_OrcArcher_1" } },
	},
	OrcShaman = { -- 액티브 「열광」 원작(물리 내성 3배, 원작 최대 300 → 우리 게임 최대 60%), 나머지 설계
		name = "오크 주술사", grade = 8, monster = "OrcShaman",
		stats = { ["정신력"] = 12, ["투쟁심"] = 10, ["영혼력"] = 4, ["통제력"] = 8 },
		passive = { name = "북소리", desc = "아군 근처(25m)에서 공격력 +8%", fx = { packHunt = { atk = 0.08, range = 25 } } },
		colors = { { name = "빨강", color = C.red, active = "E_OrcShaman_1" } },
	},
	OrcGreatWarrior = { -- 설계
		name = "오크 대전사", grade = 7, monster = "OrcGreatWarrior",
		stats = { ["근력"] = 26, ["체중"] = 14, ["고통내성"] = 14, ["투쟁심"] = 16 },
		passive = { name = "대전사", desc = "넉백 면역", fx = { knockImmune = true } },
		colors = { { name = "빨강", color = C.red, active = "E_OrcGreatWarrior_1" }, { name = "갈색", color = C.brown, active = "E_OrcGreatWarrior_2" } },
	},
	HalfTroll = { -- 설계(몬스터의 재생 특성)
		name = "하프 트롤", grade = 7, monster = "HalfTroll",
		stats = { ["근력"] = 20, ["자연 재생력"] = 6, ["체중"] = 15, ["고통내성"] = 20 },
		passive = { name = "트롤의 피", desc = "자연 재생 +100%", fx = { regenMult = 1.0 } },
		colors = { { name = "초록", color = C.green, active = "E_HalfTroll_1" } },
	},
	Carnivaro = { -- 스탯·패시브 원작(겜바바 아카이브 정수 도감, 12-04, ±1은 도감 표기 그대로), 효과 수치·액티브 설계
		name = "카니바로", grade = 7, monster = "Carnivaro",
		stats = { ["민첩성"] = 5, ["어둠 내성"] = -1, ["지구력"] = -1, ["명중률"] = 5, ["육감"] = -1, ["청각"] = 5, ["집착"] = 10 },
		passive = { name = "추적 감각", desc = "움직이는 동안 공격력 +8%, 자동 회피 +5%(원작: 이동 시 민첩성·감각 상승)", fx = { moving = { atk = 0.08, dodge = 0.05 } } },
		colors = { { name = "검정", color = C.black, active = "E_Carnivaro_1" }, { name = "보라", color = C.purple, active = "E_Carnivaro_2" } },
	},
	Dryad = { -- 액티브는 원작 행동(매혹), 나머지 설계
		name = "드라이어드", grade = 8, monster = "Dryad",
		stats = { ["유연성"] = 10, ["정신력"] = 10, ["자연 재생력"] = 2, ["통제력"] = 10, ["시야"] = 5 },
		passive = { name = "숲의 숨결", desc = "자연 재생 +50%", fx = { regenMult = 0.5 } },
		colors = { { name = "초록", color = C.green, active = "E_Dryad_1" } },
	},
	-- 오크 히어로(5등급) — 스탯·패시브·색 원작. 셋이 각자 정해진 색을 떨군다(데니쉬 빨강 · 벨타 파랑 · 타루가스 초록)
	OrcHero = {
		name = "오크 히어로", grade = 5, monsters = { "OrcHeroDanish", "OrcHeroBelta", "OrcHeroTargus" },
		stats = { ["근력"] = 70, ["민첩성"] = 35, ["투쟁심"] = 40, ["물리 내성"] = 20, ["골강도"] = 30 },
		passive = {
			name = "영웅의 길", desc = "체력 50% 아래부터 받는 피해가 줄어 20% 이하에서 최대 −30%",
			fx = { heroPath = { from = 0.5, to = 0.2, red = 0.3 } },
		},
		colors = {
			{ name = "빨강", color = C.red, active = "E_OrcHero_1" },
			{ name = "파랑", color = C.blue, active = "E_OrcHero_2" },
			{ name = "초록", color = C.green, active = "E_OrcHero_3" },
		},
		colorBy = { OrcHeroDanish = 1, OrcHeroBelta = 2, OrcHeroTargus = 3 },
	},
	---------------------------------------------------------------- 4층 천공의 탑
	BlueGiant = { -- 설계(원작: 이족 보행 5m 중간 보스형 6등급, 정수 정보 없음)
		name = "청갑 거신병", grade = 6, monster = "BlueGiant",
		stats = { ["근력"] = 30, ["체중"] = 25, ["골강도"] = 30, ["물리 내성"] = 10 },
		passive = { name = "청강 갑주", desc = "받는 피해 −6%", fx = { dmgTakenRed = 0.06 } },
		colors = { { name = "파랑", color = C.blue, active = "E_BlueGiant_1" }, { name = "강철", color = C.steel, active = "E_BlueGiant_2" } },
	},
	Troll = { -- 액티브 [광분]·[초재생] 원작, 스탯·패시브 설계
		name = "트롤", grade = 5, monster = "Troll",
		stats = { ["근력"] = 50, ["체중"] = 25, ["고통내성"] = 30, ["자연 재생력"] = 10, ["골강도"] = 40 },
		passive = { name = "재생의 대명사", desc = "자연 재생 +200%", fx = { regenMult = 2.0 } },
		colors = { { name = "초록", color = C.green, active = "E_Troll_1" }, { name = "회색", color = C.gray, active = "E_Troll_2" } },
	},
	-- 라르카즈의 미로
	Baikundus = { -- 설계(원작: 이족보행 산양, 초대형 핼버드, 정수 정보 없음)
		name = "바이쿤두스", grade = 6, monster = "Baikundus",
		stats = { ["근력"] = 30, ["민첩성"] = 22, ["체중"] = 18, ["지구력"] = 20, ["고통내성"] = 20 },
		passive = { name = "갈고리 날", desc = "공격이 12% 확률로 2초 둔화 30%", fx = { slowOnHit = { chance = 0.12, mult = 0.7, dur = 2 } } },
		colors = { { name = "갈색", color = C.brown, active = "E_Baikundus_1" }, { name = "회색", color = C.gray, active = "E_Baikundus_2" } },
	},
	Baphomet = { -- 설계(원작: 바이쿤두스의 상위 변이종, 정수 정보 없음)
		name = "바포메트", grade = 5, monster = "Baphomet",
		stats = { ["근력"] = 40, ["정신력"] = 30, ["통제력"] = 30, ["영혼력"] = 16, ["어둠 내성"] = 30 },
		passive = { name = "검은 제단", desc = "공격이 10% 확률로 1.5초 공포", fx = { fearOnHit = { chance = 0.1, dur = 1.5 } } },
		colors = { { name = "검정", color = C.black, active = "E_Baphomet_1" }, { name = "빨강", color = C.red, active = "E_Baphomet_2" } },
	},
	Argos = { -- 설계(원작: 미궁의 악마, 상위 변이종, 정수 정보 없음)
		name = "아르고스", grade = 5, monster = "Argos",
		stats = { ["시각"] = 40, ["명중률"] = 40, ["육감"] = 30, ["민첩성"] = 30, ["시야"] = 30 },
		passive = { name = "사각 없는 눈", desc = "적의 등 뒤를 치면 피해 +12%", fx = { backstab = 0.12 } },
		colors = { { name = "빨강", color = C.red, active = "E_Argos_1" }, { name = "보라", color = C.purple, active = "E_Argos_2" } },
	},
	-- 라르카즈(상위 변이종)는 미노타우로스 정수를 떨군다. [불타는 가죽]은 이프리트의 이능을 빌려 쓴 것이라 정수에 없다(원작 원칙, 12-03 확정)
	Minotaur = { -- 설계
		name = "미노타우로스", grade = 5, monsters = { "Larkaz" },
		stats = { ["근력"] = 55, ["체중"] = 35, ["골강도"] = 30, ["투쟁심"] = 25, ["고통내성"] = 25 },
		passive = { name = "성난 황소", desc = "체력 40% 이하일 때 공격력 +15%", fx = { lowHpAtk = { below = 0.4, atk = 0.15 } } },
		colors = {
			{ name = "빨강", color = C.red, active = "E_Minotaur_1" },
			{ name = "갈색", color = C.brown, active = "E_Minotaur_2" },
			{ name = "검정", color = C.black, active = "E_Minotaur_3" },
		},
	},
	-- 뒤집힌 정원(설계 필드)
	Gardener = { -- 설계
		name = "정원지기", grade = 5, monster = "Gardener",
		stats = { ["자연 재생력"] = 12, ["정신력"] = 30, ["통제력"] = 30, ["유연성"] = 30, ["골강도"] = 50 },
		passive = { name = "뿌리내림", desc = "자연 재생 +100%, 받는 피해 −4%", fx = { regenMult = 1.0, dmgTakenRed = 0.04 } },
		colors = { { name = "초록", color = C.green, active = "E_Gardener_1" }, { name = "분홍", color = Color3.fromRGB(240, 150, 200), active = "E_Gardener_2" } },
	},
	-- 5층 대마경 (12-03 확정: 원작 정보 있는 2종 + 5등급만 설계, 6~8등급은 정수 없음, 소울이터는 원작대로 정수 없음)
	Ifrit = { -- 액티브 [불타는 가죽] 원작(거대한 불길을 피부에 뒤덮는다), 스탯·패시브 설계
		name = "이프리트", grade = 5, monster = "Ifrit",
		stats = { ["근력"] = 35, ["화염 감응도"] = 40, ["화염 내성"] = 50, ["투쟁심"] = 25, ["체중"] = 20 },
		passive = { name = "들불", desc = "체력 50% 이하일 때 공격력 +15%", fx = { lowHpAtk = { below = 0.5, atk = 0.15 } } },
		colors = { { name = "빨강", color = C.red, active = "E_Ifrit_1" } },
	},
	HellFlame = { -- 설계(원작: 지옥불 협곡 5등급, 정수 정보 없음)
		name = "헬 프레임", grade = 5, monster = "HellFlame",
		stats = { ["화염 감응도"] = 50, ["영혼력"] = 20, ["정신력"] = 30, ["민첩성"] = 30, ["화염 내성"] = 40 },
		passive = { name = "불꽃 망령", desc = "받는 피해 −5%", fx = { dmgTakenRed = 0.05 } },
		colors = { { name = "빨강", color = C.red, active = "E_HellFlame_1" }, { name = "주황", color = Color3.fromRGB(255, 150, 60), active = "E_HellFlame_2" } },
	},
	BloodWraith = { -- 설계(원작: 망령의 협곡 5등급, 정수 정보 없음)
		name = "혈원귀", grade = 5, monster = "BloodWraith",
		stats = { ["민첩성"] = 35, ["어둠 내성"] = 40, ["자연 재생력"] = 10, ["절삭력"] = 35, ["육감"] = 30, ["영혼력"] = 20 },
		passive = { name = "피의 갈증", desc = "공격이 20% 확률로 4초 출혈", fx = { bleedOnHit = { chance = 0.2, ratio = 0.25, dur = 4 } } },
		colors = { { name = "빨강", color = C.red, active = "E_BloodWraith_1" } },
	},
	Darkirion = { -- 설계(원작: 망령의 협곡 5등급, 정수 정보 없음)
		name = "다키리온", grade = 5, monster = "Darkirion",
		stats = { ["근력"] = 40, ["골강도"] = 35, ["물리 내성"] = 15, ["어둠 내성"] = 40, ["고통내성"] = 30, ["투쟁심"] = 10 },
		passive = { name = "흑철 갑주", desc = "정면에서 받는 피해 −15%", fx = { frontGuard = 0.15 } },
		colors = { { name = "검정", color = C.black, active = "E_Darkirion_1" }, { name = "회색", color = C.gray, active = "E_Darkirion_2" } },
	},
	-- 히든 필드 불의 거울
	Redwood = { -- 설계(원작 몬스터: 식물종, 줄기 채찍을 휘두른다. 정수 정보 없음)
		name = "레드우드", grade = 5, monster = "Redwood",
		stats = { ["근력"] = 30, ["유연성"] = 35, ["자연 재생력"] = 12, ["골강도"] = 40, ["화염 내성"] = 30, ["지구력"] = 23 },
		passive = { name = "붉은 나이테", desc = "자연 재생 +100%", fx = { regenMult = 1.0 } },
		colors = { { name = "초록", color = C.green, active = "E_Redwood_1" } },
	},
	Bertas = { -- 액티브 [증오의 군단](소환기)·[파멸광선](원거리 공격기) 원작, 스탯·패시브 설계
		name = "베르타스", grade = 5, monster = "Bertas",
		stats = { ["투쟁심"] = 30, ["영혼력"] = 20, ["정신력"] = 40, ["화염 감응도"] = 40, ["어둠 내성"] = 40 },
		passive = { name = "폭발의 상흔", desc = "같은 적을 2초 안에 두 번 치면 터져 주변 3m에 준 피해의 50%(원작: 동일 부위를 두 번 가격하면 폭발)", fx = { explodeScar = { window = 2, r = 3, ratio = 0.5 } } }, -- 겜바바 아카이브 정수 도감, 12-04
		colors = { { name = "검정", color = C.black, active = "E_Bertas_1" }, { name = "빨강", color = C.red, active = "E_Bertas_2" } },
	},
	-- 6층 대해 (12-03 확정: 원작 정보 있는 세이렌 여왕 + 4·5등급만 설계, 7~9등급은 정수 없음)
	SirenQueen = { -- 액티브 [바다의 노래]·[소용돌이]·[충성의 증거] 원작, 스탯·패시브 설계
		name = "세이렌 여왕", grade = 4, monster = "SirenQueen",
		stats = { ["정신력"] = 50, ["영혼력"] = 40, ["통제력"] = 40, ["유연성"] = 40, ["청각"] = 40, ["육감"] = 40 },
		passive = { name = "파도의 여왕", desc = "공격이 12% 확률로 1.5초 공포", fx = { fearOnHit = { chance = 0.12, dur = 1.5 } } },
		colors = {
			{ name = "파랑", color = C.blue, active = "E_SirenQueen_1" },
			{ name = "청록", color = Color3.fromRGB(80, 210, 200), active = "E_SirenQueen_2" },
			{ name = "하양", color = C.white, active = "E_SirenQueen_3" },
		},
	},
	Siren = { -- 설계(원작: 5등급, 정수 정보 없음)
		name = "세이렌", grade = 5, monster = "Siren",
		stats = { ["정신력"] = 30, ["영혼력"] = 20, ["청각"] = 30, ["유연성"] = 30, ["민첩성"] = 30, ["시각"] = 30 },
		passive = { name = "홀리는 목소리", desc = "공격이 10% 확률로 1.5초 공포", fx = { fearOnHit = { chance = 0.1, dur = 1.5 } } },
		colors = { { name = "파랑", color = C.blue, active = "E_Siren_1" } },
	},
	GuanoSerpent = { -- 설계(원작: 4등급, 두 번째 웨이브 중간보스, 정수 정보 없음)
		name = "구아노 씨 서펜트", grade = 4, monster = "GuanoSerpent",
		stats = { ["근력"] = 60, ["체중"] = 50, ["골강도"] = 50, ["지구력"] = 40, ["폐활량"] = 30, ["물리 내성"] = 20 },
		passive = { name = "악취", desc = "내가 거는 지속 피해(독·출혈·화상) 2배(원작 — 원작의 정화 면역은 우리 게임에 정화가 없어 뺌)", fx = { stench = true } }, -- 겜바바 아카이브 정수 도감, 12-04
		colors = { { name = "초록", color = C.green, active = "E_GuanoSerpent_1" }, { name = "파랑", color = C.blue, active = "E_GuanoSerpent_2" } },
	},
	Elfrot = { -- 설계(원작: 4등급, 이름·등급만)
		name = "엘프로트", grade = 4, monster = "Elfrot",
		stats = { ["근력"] = 70, ["골강도"] = 50, ["체중"] = 40, ["고통내성"] = 40, ["투쟁심"] = 30, ["물리 내성"] = 20 },
		passive = { name = "심해의 분노", desc = "체력 50% 이하일 때 공격력 +20%", fx = { lowHpAtk = { below = 0.5, atk = 0.2 } } },
		colors = { { name = "초록", color = C.green, active = "E_Elfrot_1" }, { name = "회색", color = C.gray, active = "E_Elfrot_2" } },
	},
	-- 6층 히든 필드 아틀란테 (12-03 확정: 원작에 정수 정보가 없어 원작 몬스터 특성을 살려 오리지널로 설계)
	SeaGodStone = { -- 원작 몬스터: 높은 물리 내성, 느리지만 강력한 원거리 한 방, 이동 불가 타워형
		name = "해신석", grade = 5, monster = "SeaGodStone",
		stats = { ["물리 내성"] = 20, ["골강도"] = 40, ["체중"] = 35, ["물 감응도"] = 10, ["고통내성"] = 20, ["민첩성"] = -10 },
		passive = { name = "반석", desc = "넉백 면역, 받는 투사체 피해 −12%", fx = { knockImmune = true, rangedTakenRed = 0.12 } },
		colors = { { name = "파랑", color = C.blue, active = "E_SeaGodStone_1" }, { name = "회색", color = C.gray, active = "E_SeaGodStone_2" } },
	},
	Rabitor = { -- 원작: 이름·등급만. 물살을 가르며 덮치는 심해 사냥 짐승(설계)
		name = "라비토르", grade = 5, monster = "Rabitor",
		stats = { ["민첩성"] = 40, ["근력"] = 30, ["유연성"] = 25, ["절삭력"] = 25, ["폐활량"] = 25, ["후각"] = 25 },
		passive = { name = "급류의 송곳니", desc = "공격이 8% 확률로 0.6초 기절", fx = { stunOnHit = { chance = 0.08, dur = 0.6 } } },
		colors = { { name = "청록", color = Color3.fromRGB(80, 210, 200), active = "E_Rabitor_1" }, { name = "빨강", color = C.red, active = "E_Rabitor_2" } },
	},
	MermalPriest = { -- 원작: 4등급 이름만. 머멀(원작: 삼지창, 파란 비늘 피부에 빛나는 문신)의 제사장 — 수호병을 부리는 주술사(설계)
		name = "머멀 제사장", grade = 4, monster = "MermalPriest",
		stats = { ["정신력"] = 45, ["영혼력"] = 24, ["물 감응도"] = 30, ["통제력"] = 40, ["폐활량"] = 30 },
		passive = { name = "빛나는 문신", desc = "받는 피해 −8%", fx = { dmgTakenRed = 0.08 } },
		colors = {
			{ name = "파랑", color = C.blue, active = "E_MermalPriest_1" },
			{ name = "청록", color = Color3.fromRGB(80, 210, 200), active = "E_MermalPriest_2" },
			{ name = "하양", color = C.white, active = "E_MermalPriest_3" },
		},
	},
	-- 7층 암흑대륙·아이스록 (12-03 확정: 벨라리오스는 원작 정수, 나머지 3·4·5등급은 원작 몬스터 특성을 살려 오리지널로 설계, 6~7등급은 정수 없음)
	MalderElephant = { -- 원작: 5등급 이름만 → 거대한 코끼리 짐승(설계)
		name = "말더 엘펀트", grade = 5, monster = "MalderElephant",
		stats = { ["근력"] = 40, ["체중"] = 45, ["골강도"] = 35, ["지구력"] = 30, ["투쟁심"] = 20 },
		passive = { name = "두꺼운 가죽", desc = "넉백 면역, 받는 피해 −4%", fx = { knockImmune = true, dmgTakenRed = 0.04 } },
		colors = { { name = "회색", color = C.gray, active = "E_MalderElephant_1" }, { name = "갈색", color = C.brown, active = "E_MalderElephant_2" } },
	},
	SkeletonMermaidQueen = { -- 원작: 이름만(미정) → 검은 바다 기슭의 해골 인어 여왕(설계)
		name = "스켈레톤 머메이드 퀸", grade = 5, monster = "SkeletonMermaidQueen",
		stats = { ["정신력"] = 35, ["영혼력"] = 16, ["어둠 내성"] = 40, ["통제력"] = 30, ["청각"] = 25 },
		passive = { name = "뼈 비늘", desc = "받는 투사체 피해 −10%", fx = { rangedTakenRed = 0.1 } },
		colors = { { name = "하양", color = C.white, active = "E_MermaidQueen_1" }, { name = "청록", color = Color3.fromRGB(80, 210, 200), active = "E_MermaidQueen_2" } },
	},
	IronWing = { -- 원작 묘사: 드론처럼 날아다니는 기계형 비행 몬스터(판텔리온)
		name = "철익", grade = 5, monster = "IronWing",
		stats = { ["민첩성"] = 35, ["시각"] = 30, ["시야"] = 25, ["명중률"] = 30, ["유연성"] = 25, ["도약력"] = 25 },
		passive = { name = "강철 깃", desc = "받는 투사체 피해 −10%", fx = { rangedTakenRed = 0.1 } },
		colors = { { name = "주황", color = Color3.fromRGB(255, 160, 70), active = "E_IronWing_1" }, { name = "회색", color = C.gray, active = "E_IronWing_2" } },
	},
	Doppelr = { -- 원작: 이종족을 빼닮은 마물(판텔리온)
		name = "도펠르", grade = 5, monster = "Doppelr",
		stats = { ["적응력"] = 40, ["분별력"] = 30, ["유연성"] = 30, ["근력"] = 35, ["민첩성"] = 35 },
		passive = { name = "모방", desc = "마지막으로 나를 때린 적에게 피해 +10%", fx = { grudge = 0.1 } },
		colors = { { name = "회색", color = C.gray, active = "E_Doppelr_1" }, { name = "파랑", color = C.blue, active = "E_Doppelr_2" } },
	},
	Mainum = { -- 원작: 회색 벌판 웨이브 5등급, 이름만
		name = "마이눔", grade = 5, monster = "Mainum",
		stats = { ["근력"] = 45, ["골강도"] = 35, ["고통내성"] = 35, ["체중"] = 30, ["투쟁심"] = 25 },
		passive = { name = "억센 팔", desc = "체력 40% 이하일 때 공격력 +15%", fx = { lowHpAtk = { below = 0.4, atk = 0.15 } } },
		colors = { { name = "회색", color = C.gray, active = "E_Mainum_1" }, { name = "빨강", color = C.red, active = "E_Mainum_2" } },
	},
	Zambet = { -- 원작: 회색 벌판 웨이브 5등급, 이름만
		name = "잠베트", grade = 5, monster = "Zambet",
		stats = { ["민첩성"] = 35, ["독 내성"] = 40, ["후각"] = 30, ["유연성"] = 35, ["시각"] = 30 },
		passive = { name = "산성 침", desc = "공격 시 15% 확률로 4초 중독", fx = { poisonOnHit = { chance = 0.15, ratio = 0.2, dur = 4 } } },
		colors = { { name = "초록", color = C.green, active = "E_Zambet_1" }, { name = "갈색", color = C.brown, active = "E_Zambet_2" } },
	},
	FrostfireTurtle = { -- 원작: 아이스록 고위 거북형 야수종(등급 미정)
		name = "서리불꽃 거북", grade = 5, monster = "FrostfireTurtle",
		stats = { ["골강도"] = 45, ["물리 내성"] = 12, ["냉기 내성"] = 40, ["화염 내성"] = 25, ["체중"] = 30 },
		passive = { name = "등딱지", desc = "정면에서 받는 피해 −15%", fx = { frontGuard = 0.15 } },
		colors = { { name = "파랑", color = C.blue, active = "E_FrostfireTurtle_1" }, { name = "하양", color = C.white, active = "E_FrostfireTurtle_2" } },
	},
	FrozenWebter = { -- 원작: 아이스록 5등급, 이름만
		name = "프로즌 웹터", grade = 5, monster = "FrozenWebter",
		stats = { ["민첩성"] = 35, ["냉기 내성"] = 40, ["육감"] = 30, ["유연성"] = 35, ["시각"] = 30 },
		passive = { name = "얼음 거미줄", desc = "공격 시 12% 확률로 2초 둔화 40%", fx = { slowOnHit = { chance = 0.12, mult = 0.6, dur = 2 } } },
		colors = { { name = "하양", color = C.white, active = "E_FrozenWebter_1" }, { name = "파랑", color = C.blue, active = "E_FrozenWebter_2" } },
	},
	FrostfireGoblin = { -- 원작: 아이스록 5등급, 이름만
		name = "서리불꽃 고블린", grade = 5, monster = "FrostfireGoblin",
		stats = { ["민첩성"] = 40, ["행운"] = 30, ["냉기 감응도"] = 12, ["시각"] = 35, ["절삭력"] = 35 },
		passive = { name = "서리 단검", desc = "공격 시 15% 확률로 1.5초 둔화 30%", fx = { slowOnHit = { chance = 0.15, mult = 0.7, dur = 1.5 } } },
		colors = { { name = "파랑", color = C.blue, active = "E_FrostfireGoblin_1" }, { name = "하양", color = C.white, active = "E_FrostfireGoblin_2" } },
	},
	BlueFlameBird = { -- 원작: 빙하의 눈에서 잡힌 나는 몬스터(등급 미정)
		name = "청염조", grade = 5, monster = "BlueFlameBird",
		stats = { ["민첩성"] = 40, ["화염 감응도"] = 14, ["도약력"] = 30, ["시야"] = 35, ["화염 내성"] = 30 },
		passive = { name = "청염 깃털", desc = "받는 투사체 피해 −8%", fx = { rangedTakenRed = 0.08 } },
		colors = { { name = "파랑", color = C.blue, active = "E_BlueFlameBird_1" }, { name = "하양", color = C.white, active = "E_BlueFlameBird_2" } },
	},
	ArcaneGolem = { -- 원작 묘사: 거대한 마공학 골렘(판텔리온)
		name = "마공학 골렘", grade = 4, monster = "ArcaneGolem",
		stats = { ["골강도"] = 60, ["물리 내성"] = 20, ["체중"] = 50, ["고통내성"] = 40, ["마나 감응도"] = 20 },
		passive = { name = "마공학 장갑", desc = "넉백 면역, 받는 피해 −8%", fx = { knockImmune = true, dmgTakenRed = 0.08 } },
		colors = {
			{ name = "주황", color = Color3.fromRGB(255, 160, 70), active = "E_ArcaneGolem_1" },
			{ name = "회색", color = C.gray, active = "E_ArcaneGolem_2" },
			{ name = "갈색", color = C.brown, active = "E_ArcaneGolem_3" },
		},
	},
	BrassExecutioner = { -- 원작: 4등급, 민첩한 몸놀림으로 창을 피한다
		name = "놋쇠 처형자", grade = 4, monster = "BrassExecutioner",
		stats = { ["근력"] = 55, ["민첩성"] = 50, ["유연성"] = 50, ["절삭력"] = 50, ["투쟁심"] = 45 },
		passive = { name = "처형자의 칼날", desc = "등 뒤에서 피해 +15%", fx = { backstab = 0.15 } },
		colors = { { name = "노랑", color = Color3.fromRGB(240, 210, 90), active = "E_BrassExecutioner_1" }, { name = "회색", color = C.gray, active = "E_BrassExecutioner_2" } },
	},
	DarkCrystal = { -- 원작: 회색 벌판 웨이브 4등급, 이름만
		name = "다크 크리스탈", grade = 4, monster = "DarkCrystal",
		stats = { ["정신력"] = 50, ["마나 감응도"] = 30, ["어둠 내성"] = 50, ["항마력"] = 15, ["통제력"] = 37 },
		passive = { name = "검은 결정", desc = "받는 투사체 피해 −15%", fx = { rangedTakenRed = 0.15 } },
		colors = { { name = "보라", color = C.purple, active = "E_DarkCrystal_1" }, { name = "검정", color = C.black, active = "E_DarkCrystal_2" } },
	},
	Karpa = { -- 원작: 회색 벌판 웨이브 4등급, 이름만
		name = "카르파", grade = 4, monster = "Karpa",
		stats = { ["근력"] = 50, ["민첩성"] = 50, ["절삭력"] = 50, ["후각"] = 50, ["투쟁심"] = 50 },
		passive = { name = "찢는 이빨", desc = "공격 시 25% 확률로 4초 출혈", fx = { bleedOnHit = { chance = 0.25, ratio = 0.3, dur = 4 } } },
		colors = { { name = "초록", color = C.green, active = "E_Karpa_1" }, { name = "빨강", color = C.red, active = "E_Karpa_2" } },
	},
	TaintedSnowSpirit = { -- 원작: 아이스록 4등급, 이름만
		name = "오염된 눈의 정령", grade = 4, monster = "TaintedSnowSpirit",
		stats = { ["정신력"] = 50, ["냉기 감응도"] = 30, ["냉기 내성"] = 60, ["영혼력"] = 16, ["통제력"] = 25 },
		passive = { name = "오염된 냉기", desc = "공격 시 20% 확률로 2초 둔화 40%", fx = { slowOnHit = { chance = 0.2, mult = 0.6, dur = 2 } } },
		colors = { { name = "하양", color = C.white, active = "E_TaintedSnowSpirit_1" }, { name = "보라", color = C.purple, active = "E_TaintedSnowSpirit_2" } },
	},
	Lich = { -- 원작: 아이스록 4등급, 이름만
		name = "리치", grade = 4, monster = "Lich",
		stats = { ["정신력"] = 55, ["영혼력"] = 20, ["냉기 감응도"] = 24, ["어둠 내성"] = 45, ["통제력"] = 40 },
		passive = { name = "영혼의 함", desc = "쓰러질 피해를 받으면 영혼력을 모두 써서 체력 25%로 버틴다(영혼력이 절반 이상일 때, 10분에 한 번 — 이름 원작, 효과 설계)", fx = { soulVessel = true } }, -- 겜바바 아카이브 정수 도감, 12-04
		colors = { { name = "하양", color = C.white, active = "E_Lich_1" }, { name = "파랑", color = C.blue, active = "E_Lich_2" } },
	},
	UnmeltingCocoon = { -- 원작: 아이스록 4등급, 이름만
		name = "녹지 않는 고치", grade = 4, monster = "UnmeltingCocoon",
		stats = { ["골강도"] = 55, ["물리 내성"] = 20, ["냉기 내성"] = 60, ["자연 재생력"] = 10, ["지구력"] = 60 },
		passive = { name = "녹지 않는 껍질", desc = "자연 재생 +100%", fx = { regenMult = 1.0 } },
		colors = { { name = "하양", color = C.white, active = "E_UnmeltingCocoon_1" }, { name = "파랑", color = C.blue, active = "E_UnmeltingCocoon_2" } },
	},
	Belarios = { -- 원작 정수: (P) 순환의 고리, (A) 탐욕의 비늘(녹색)·재해·용의 보주·물결유영·죽음의 숨결·파쇄(노랑) — 항마력이 어느 몬스터보다 높고
		-- 속성 감응도가 덤으로 붙는다(원작: 항마력 +200, 모든 속성 감응도 +30). 나머지 색은 설계
		name = "벨라리오스", grade = 3, monster = "Belarios",
		stats = { ["항마력"] = 200, ["모든 속성 감응도"] = 30 }, -- 원작 수치(12-03 저녁 바로잡음: 100·40 → 200·30)
		passive = { name = "순환의 고리", desc = "주변에서 3등급 이상 마물이 쓰러지면 25% 확률로 스탯 하나가 영구 +1(한계 없음, 원작)", fx = { cycleRing = { chance = 0.25, range = 40 } } },
		colors = {
			{ name = "녹색", color = C.green, active = "E_Belarios_1" },
			{ name = "파랑", color = C.blue, active = "E_Belarios_2" },
			{ name = "노랑", color = Color3.fromRGB(240, 210, 90), active = "E_Belarios_3" },
			{ name = "갈색", color = C.brown, active = "E_Belarios_4" },
			{ name = "하늘", color = Color3.fromRGB(150, 210, 240), active = "E_Belarios_5" },
			{ name = "검정", color = C.black, active = "E_Belarios_6" },
		},
	},
	Byterion = { -- 원작: 3등급 야수종, 약점 속성 없음, 물리 내성 매우 높음, [물어뜯기]. 정수 정보 없음 → 설계
		name = "바이테리온", grade = 3, monster = "Byterion",
		stats = { ["물리 내성"] = 40, ["근력"] = 60, ["골강도"] = 60, ["민첩성"] = 50, ["투쟁심"] = 40, ["고통내성"] = 40 },
		passive = { name = "강철 가죽", desc = "넉백 면역, 받는 피해 −10%", fx = { knockImmune = true, dmgTakenRed = 0.1 } },
		colors = {
			{ name = "회색", color = C.gray, active = "E_Byterion_1" },
			{ name = "빨강", color = C.red, active = "E_Byterion_2" },
			{ name = "갈색", color = C.brown, active = "E_Byterion_3" },
		},
	},
	---------------------------------------------------------------- 8층 균열 (수호자: 무지개·스탯 1.5배·액티브 전부 — 원작. 2등급 예산 480 ×1.5 = 720, 1등급 650 ×1.5 = 975, 설계)
	Milayel = { -- 원작: 타이타누스(수호자) 2등급 무지개, 공식 명칭 「천계의 창지기, 밀라옐」. 액티브 [재귀]·[빛의 가호]·[혜성분열]·[강림] 원작, 스탯·패시브 설계
		name = "천계의 창지기 밀라옐", grade = 2, guardian = true, rainbow = true, monster = "Milayel",
		stats = { ["근력"] = 120, ["민첩성"] = 100, ["명중률"] = 110, ["신성 내성"] = 90, ["시야"] = 80, ["도약력"] = 45, ["물리 내성"] = 30, ["영혼력"] = 40 },
		passive = { name = "천계의 창지기", desc = "받는 투사체 피해 −15%, 받는 피해 −6%", fx = { rangedTakenRed = 0.15, dmgTakenRed = 0.06 } },
		colors = { { name = "무지개", color = C.white, active = "E_Milayel_1" } },
		actives = { "E_Milayel_1", "E_Milayel_2", "E_Milayel_3", "E_Milayel_4" },
	},
	RedDragon = { -- 원작: 1등급 레드 드래곤(적룡의 심처 수호자), 정수 정보 없음 → 설계([붉은 숨결] 이름만 원작)
		name = "레드 드래곤", grade = 1, guardian = true, rainbow = true, monster = "RedDragon",
		stats = { ["근력"] = 160, ["골강도"] = 140, ["화염 내성"] = 150, ["체중"] = 100, ["투쟁심"] = 80, ["지구력"] = 100, ["고통내성"] = 20, ["화염 감응도"] = 50, ["물리 내성"] = 40 },
		passive = { name = "용의 비늘", desc = "넉백 면역, 받는 피해 −12%", fx = { knockImmune = true, dmgTakenRed = 0.12 } },
		colors = { { name = "무지개", color = C.red, active = "E_RedDragon_1" } },
		actives = { "E_RedDragon_1", "E_RedDragon_2", "E_RedDragon_3" },
	},
	Ebilus = { -- 원작: 이블루스(수호자) 2등급 무지개, (A) 이교 제단. 신전에서 지울 수 없다는 언급(원작) — 나머지 설계
		name = "이블루스", grade = 2, guardian = true, rainbow = true, monster = "Ebilus", noRemove = true,
		stats = { ["정신력"] = 120, ["어둠 내성"] = 120, ["통제력"] = 100, ["육감"] = 80, ["영혼력"] = 50, ["마나 감응도"] = 40, ["항마력"] = 30 },
		passive = { name = "불사의 신도", desc = "자연 재생 +80%, 체력 30% 이하일 때 공격력 +20%", fx = { regenMult = 0.8, lowHpAtk = { below = 0.3, atk = 0.2 } } },
		colors = { { name = "무지개", color = C.green, active = "E_Ebilus_1" } },
		actives = { "E_Ebilus_1", "E_Ebilus_2", "E_Ebilus_3" },
	},
	WyvernLord = { -- 설계(왕의 둥지 수호자)
		name = "와이번 로드", grade = 2, guardian = true, rainbow = true, monster = "WyvernLord",
		stats = { ["민첩성"] = 130, ["도약력"] = 120, ["시야"] = 100, ["독 내성"] = 100, ["근력"] = 100, ["절삭력"] = 70, ["바람 감응도"] = 40 },
		passive = { name = "왕의 독침", desc = "공격 시 25% 확률로 5초 중독", fx = { poisonOnHit = { chance = 0.25, ratio = 0.3, dur = 5 } } },
		colors = { { name = "무지개", color = C.brown, active = "E_WyvernLord_1" } },
		actives = { "E_WyvernLord_1", "E_WyvernLord_2", "E_WyvernLord_3" },
	},
	FrostLord = { -- 원작: 서리군주의 정수(주인공이 게임에서 먹어 보려고 개고생) → 스킬·스탯 설계
		name = "서리군주", grade = 2, guardian = true, rainbow = true, monster = "FrostLord",
		stats = { ["정신력"] = 120, ["냉기 내성"] = 150, ["통제력"] = 100, ["골강도"] = 75, ["냉기 감응도"] = 60, ["영혼력"] = 30, ["항마력"] = 20 },
		passive = { name = "서리의 군주", desc = "공격 시 25% 확률로 2초 둔화 40%, 받는 피해 −5%", fx = { slowOnHit = { chance = 0.25, mult = 0.6, dur = 2 }, dmgTakenRed = 0.05 } },
		colors = { { name = "무지개", color = C.blue, active = "E_FrostLord_1" } },
		actives = { "E_FrostLord_1", "E_FrostLord_2", "E_FrostLord_3" },
	},
	-- 8층 균열 일반(4등급 250 · 3등급 350, 설계)
	LightSpirit = {
		name = "빛의 정령", grade = 4, monster = "LightSpirit",
		stats = { ["정신력"] = 60, ["신성 내성"] = 70, ["시야"] = 50, ["명중률"] = 30, ["영혼력"] = 16 },
		passive = { name = "빛의 몸", desc = "받는 투사체 피해 −10%", fx = { rangedTakenRed = 0.1 } },
		colors = { { name = "노랑", color = Color3.fromRGB(240, 210, 90), active = "E_LightSpirit_1" }, { name = "하양", color = C.white, active = "E_LightSpirit_2" } },
	},
	GuardianAngel = {
		name = "수호천사", grade = 3, monster = "GuardianAngel",
		stats = { ["근력"] = 80, ["신성 내성"] = 80, ["골강도"] = 70, ["유연성"] = 60, ["물리 내성"] = 24 },
		passive = { name = "수호의 날개", desc = "정면에서 받는 피해 −15%", fx = { frontGuard = 0.15 } },
		colors = {
			{ name = "하양", color = C.white, active = "E_GuardianAngel_1" },
			{ name = "노랑", color = Color3.fromRGB(240, 210, 90), active = "E_GuardianAngel_2" },
			{ name = "파랑", color = C.blue, active = "E_GuardianAngel_3" },
		},
	},
	Drake = {
		name = "드레이크", grade = 4, monster = "Drake",
		stats = { ["근력"] = 60, ["화염 내성"] = 70, ["민첩성"] = 50, ["도약력"] = 30, ["화염 감응도"] = 16 },
		passive = { name = "불타는 피", desc = "체력 40% 이하일 때 공격력 +15%", fx = { lowHpAtk = { below = 0.4, atk = 0.15 } } },
		colors = { { name = "빨강", color = C.red, active = "E_Drake_1" }, { name = "주황", color = Color3.fromRGB(255, 160, 70), active = "E_Drake_2" } },
	},
	LavaGiant = { -- 원작 몬스터(4등급 용암거인), 정수는 설계
		name = "용암거인", grade = 4, monster = "LavaGiant",
		stats = { ["골강도"] = 60, ["화염 내성"] = 80, ["체중"] = 60, ["고통내성"] = 50 },
		passive = { name = "용암 피부", desc = "넉백 면역, 받는 피해 −6%", fx = { knockImmune = true, dmgTakenRed = 0.06 } },
		colors = { { name = "빨강", color = C.red, active = "E_LavaGiant_1" }, { name = "검정", color = C.black, active = "E_LavaGiant_2" } },
	},
	BoneDragonian = { -- 원작 몬스터(3등급), 정수는 설계
		name = "본 드래고니안", grade = 3, monster = "BoneDragonian", monsters = { "BoneDragonianLord" },
		stats = { ["근력"] = 80, ["골강도"] = 90, ["어둠 내성"] = 70, ["투쟁심"] = 60, ["물리 내성"] = 20 },
		passive = { name = "뼈 비늘", desc = "받는 투사체 피해 −12%", fx = { rangedTakenRed = 0.12 } },
		colors = { { name = "하양", color = C.white, active = "E_BoneDragonian_1" }, { name = "회색", color = C.gray, active = "E_BoneDragonian_2" } },
	},
	WraithKnight = {
		name = "망령 기사", grade = 3, monster = "WraithKnight",
		stats = { ["근력"] = 80, ["어둠 내성"] = 80, ["정신력"] = 60, ["통제력"] = 60, ["냉기 내성"] = 70 },
		passive = { name = "망령의 냉기", desc = "공격 시 15% 확률로 2초 둔화 30%", fx = { slowOnHit = { chance = 0.15, mult = 0.7, dur = 2 } } },
		colors = { { name = "초록", color = C.green, active = "E_WraithKnight_1" }, { name = "검정", color = C.black, active = "E_WraithKnight_2" } },
	},
	Wyvern = {
		name = "와이번", grade = 4, monster = "Wyvern",
		stats = { ["민첩성"] = 60, ["독 내성"] = 70, ["도약력"] = 50, ["시야"] = 40, ["절삭력"] = 30 },
		passive = { name = "꼬리 독침", desc = "공격 시 20% 확률로 4초 중독", fx = { poisonOnHit = { chance = 0.2, ratio = 0.2, dur = 4 } } },
		colors = { { name = "초록", color = C.green, active = "E_Wyvern_1" }, { name = "갈색", color = C.brown, active = "E_Wyvern_2" } },
	},
	Inmyeonjo = { -- 원작: 인면조 2등급 필드 보스(겜바바 아카이브 정수 도감, 12-04) — 등급·패시브 [어미새] 원작, 스탯·액티브 설계(4등급 → 2등급 ×1.6)
		name = "인면조", grade = 2, monster = "Inmyeonjo",
		stats = { ["청각"] = 95, ["정신력"] = 95, ["시야"] = 95, ["통제력"] = 65, ["행운"] = 50 },
		passive = { name = "어미새", desc = "소환수가 사라지면 그 스킬의 영혼력 80% 환급·남은 재사용 대기 80% 감소(원작)", fx = { motherBird = true } },
		colors = { { name = "하양", color = C.white, active = "E_Inmyeonjo_1" }, { name = "갈색", color = C.brown, active = "E_Inmyeonjo_2" } },
	},
	FrostKnight = {
		name = "서리 기사", grade = 3, monster = "FrostKnight",
		stats = { ["골강도"] = 80, ["냉기 내성"] = 90, ["근력"] = 70, ["통제력"] = 50, ["물리 내성"] = 24 },
		passive = { name = "서리 갑주", desc = "정면에서 받는 피해 −15%", fx = { frontGuard = 0.15 } },
		colors = { { name = "파랑", color = C.blue, active = "E_FrostKnight_1" }, { name = "하양", color = C.white, active = "E_FrostKnight_2" } },
	},
	---------------------------------------------------------------- 9층 별무덤 (1등급 650 · 2등급 480 · 3등급 350 · 4등급 250 · 5등급 170, 설계)
	Bayon = { -- 원작 수치·스킬: 영혼력 +100, 영혼 재생력 +30, 근력 +25, 고통내성 +30, 골강도 +30, 항마력 +20, 시야 +25 / [초월] — 색이 달라도 스킬은 같다(원작)
		name = "바이욘", grade = 3, monster = "Bayon", monsters = { "UndyingBayon" },
		stats = { ["영혼력"] = 100, ["영혼 재생력"] = 30, ["근력"] = 25, ["고통내성"] = 30, ["골강도"] = 30, ["항마력"] = 20, ["시야"] = 25 },
		passive = { name = "초월", desc = "꺼 둔 동안 다른 정수 패시브 성능 1.5배(원작)", fx = { transcend = true } },
		colors = {
			{ name = "회색", color = C.gray, active = "E_Bayon_1" },
			{ name = "보라", color = C.purple, active = "E_Bayon_1" },
			{ name = "빨강", color = C.red, active = "E_Bayon_1" },
		},
	},
	Ogre = { -- 원작 수치·스킬(「정수 목록」 탭): 근력 +140, 항마력 +80, 물리 내성 +40, 모든 내성 +10, 자연 재생력 −40, 인지력 −20 / [무쇠가죽] / 7색 — 빨강 [휘두르기]·군청 [웅크리기]는 원작, 나머지 다섯 색 설계
		name = "오우거", grade = 3, monster = "Ogre",
		stats = { ["근력"] = 140, ["항마력"] = 80, ["물리 내성"] = 40, ["모든 내성"] = 10, ["자연 재생력"] = -40, ["인지력"] = -20 },
		passive = { name = "무쇠가죽", desc = "물리 내성 수치 2배(원작)", fx = { ironHide = true } },
		colors = {
			{ name = "빨강", color = C.red, active = "E_Ogre_1" },
			{ name = "군청", color = Color3.fromRGB(60, 70, 160), active = "E_Ogre_2" },
			{ name = "주황", color = Color3.fromRGB(230, 140, 60), active = "E_Ogre_3" },
			{ name = "갈색", color = C.brown, active = "E_Ogre_4" },
			{ name = "회색", color = C.gray, active = "E_Ogre_5" },
			{ name = "초록", color = C.green, active = "E_Ogre_6" },
			{ name = "노랑", color = Color3.fromRGB(240, 210, 90), active = "E_Ogre_7" },
		},
	},
	VolHerchan = { -- 원작 수치·스킬(「정수 목록」 탭): 물리 내성 +70, 자연 재생력 +40, 독 내성 +120, 근질량 +15, 지구력 +30, 시각 +20, 골강도 +80, 민첩성 −30, 유연성 −5 / [진화형 외피]·녹색 [철옹성]
		name = "볼-헤르찬", grade = 3, monster = "VolHerchan",
		stats = { ["물리 내성"] = 70, ["자연 재생력"] = 40, ["독 내성"] = 120, ["근질량"] = 15, ["지구력"] = 30, ["시각"] = 20, ["골강도"] = 80, ["민첩성"] = -30, ["유연성"] = -50 }, -- 유연성 −50: 겜바바 아카이브(12-04 확정, 예전 −5)
		passive = { name = "진화형 외피", desc = "물리 내성 70 이상 근접 물리 −25%, 350 이상 투사체 −25%, 750 이상 모든 물리 −25% 더(원작 문턱, 감소량 설계)", fx = { evolvingHide = true } },
		colors = {
			{ name = "초록", color = C.green, active = "E_VolHerchan_1" },
			{ name = "회색", color = C.gray, active = "E_VolHerchan_2" },
			{ name = "갈색", color = C.brown, active = "E_VolHerchan_3" },
		},
	},
	GigaZeros = { -- 원작 몬스터(2등급 천둥 거인), 정수 정보 없음 → 설계
		name = "기가제르오스", grade = 2, monster = "GigaZeros",
		stats = { ["민첩성"] = 110, ["번개 감응도"] = 60, ["근력"] = 90, ["번개 내성"] = 80, ["도약력"] = 50 },
		passive = { name = "합선지대", desc = "주변 8m 적에게 1초마다 번개 피해(공격력 12%) — 그동안 내 영혼력이 초당 1% 줄고, 정수 스킬 재사용 대기 −15%(원작: 범위 영혼력 감소·쿨타임 감소·전격 속성·전도체 → 수치 설계)", fx = { shortCircuit = { r = 8, ratio = 0.12, drain = 0.01, cdRed = 0.15 } } }, -- 겜바바 아카이브 정수 도감, 12-04
		colors = {
			{ name = "파랑", color = C.blue, active = "E_GigaZeros_1" },
			{ name = "하양", color = C.white, active = "E_GigaZeros_2" },
			{ name = "노랑", color = Color3.fromRGB(240, 210, 90), active = "E_GigaZeros_3" },
		},
	},
	Drizen = { -- 원작 몬스터(1등급 환상종, [꿈꾸는 연못]), 정수 정보 없음 → 설계
		name = "드라이즌", grade = 1, monster = "Drizen",
		stats = { ["정신력"] = 150, ["통제력"] = 120, ["물 감응도"] = 60, ["영혼력"] = 50, ["시야"] = 105 },
		passive = { name = "꿈꾸는 비늘", desc = "받는 피해 −10%", fx = { dmgTakenRed = 0.1 } },
		colors = {
			{ name = "보라", color = C.purple, active = "E_Drizen_1" },
			{ name = "파랑", color = C.blue, active = "E_Drizen_2" },
			{ name = "청록", color = Color3.fromRGB(80, 210, 200), active = "E_Drizen_3" },
		},
	},
	BoneDragon = { -- 원작 몬스터(1등급 불사종 용족, [본 브레스]), 정수 정보 없음 → 설계
		name = "본 드래곤", grade = 1, monster = "BoneDragon",
		stats = { ["골강도"] = 160, ["어둠 내성"] = 150, ["근력"] = 120, ["물리 내성"] = 40, ["항마력"] = 48 },
		passive = { name = "용골", desc = "넉백 면역, 받는 투사체 피해 −15%", fx = { knockImmune = true, rangedTakenRed = 0.15 } },
		colors = {
			{ name = "하양", color = C.white, active = "E_BoneDragon_1" },
			{ name = "회색", color = C.gray, active = "E_BoneDragon_2" },
			{ name = "검정", color = C.black, active = "E_BoneDragon_3" },
		},
	},
	PrimordialDragon = { -- 원작 몬스터(태고룡), 정수 정보 없음 → 설계
		name = "태고룡", grade = 1, monster = "PrimordialDragon",
		stats = { ["근력"] = 150, ["골강도"] = 150, ["대지 감응도"] = 60, ["체중"] = 100, ["지구력"] = 100, ["물리 내성"] = 20 },
		passive = { name = "태고의 비늘", desc = "넉백 면역, 받는 피해 −15%", fx = { knockImmune = true, dmgTakenRed = 0.15 } },
		colors = {
			{ name = "갈색", color = C.brown, active = "E_PrimordialDragon_1" },
			{ name = "노랑", color = Color3.fromRGB(240, 210, 90), active = "E_PrimordialDragon_2" },
			{ name = "빨강", color = C.red, active = "E_PrimordialDragon_3" },
		},
	},
	Popensis = {
		name = "포펜시스", grade = 4, monster = "Popensis",
		stats = { ["독 내성"] = 90, ["고통내성"] = 60, ["체중"] = 50, ["식욕"] = 50 },
		passive = { name = "맹독 피부", desc = "공격 시 20% 확률로 4초 중독", fx = { poisonOnHit = { chance = 0.2, ratio = 0.2, dur = 4 } } },
		colors = { { name = "초록", color = C.green, active = "E_Popensis_1" }, { name = "노랑", color = Color3.fromRGB(240, 210, 90), active = "E_Popensis_2" } },
	},
	Hopfish = { -- 원작 몬스터(5등급 어류종), 정수는 설계
		name = "홉피시", grade = 5, monster = "Hopfish",
		stats = { ["폐활량"] = 50, ["민첩성"] = 40, ["도약력"] = 40, ["적응력"] = 40 },
		passive = { name = "미끄러운 비늘", desc = "받는 투사체 피해 −8%", fx = { rangedTakenRed = 0.08 } },
		colors = { { name = "청록", color = Color3.fromRGB(80, 210, 200), active = "E_Hopfish_1" }, { name = "파랑", color = C.blue, active = "E_Hopfish_2" } },
	},
	Nightmare = { -- 「정수 목록」 탭 설계값
		name = "나이트메어", grade = 4, monster = "Nightmare",
		stats = { ["정신력"] = 60, ["어둠 내성"] = 60, ["민첩성"] = 50, ["마나 감응도"] = 16 },
		passive = { name = "악몽", desc = "공격 시 10% 확률로 1초 공포", fx = { fearOnHit = { chance = 0.1, dur = 1 } } },
		colors = { { name = "검정", color = C.black, active = "E_Nightmare_1" }, { name = "보라", color = C.purple, active = "E_Nightmare_2" } },
	},
	ZombieLord = {
		name = "좀비 로드", grade = 4, monster = "ZombieLord",
		stats = { ["고통내성"] = 70, ["골강도"] = 60, ["지구력"] = 60, ["어둠 내성"] = 60 },
		passive = { name = "썩지 않는 몸", desc = "자연 재생 +60%", fx = { regenMult = 0.6 } },
		colors = { { name = "초록", color = C.green, active = "E_ZombieLord_1" }, { name = "갈색", color = C.brown, active = "E_ZombieLord_2" } },
	},
	---------------------------------------------------------------- 9층 균열 지옥성 (수호자 975 · 2등급 480 · 6등급 100 · 9등급 20, 설계)
	Taurburd = { -- 원작: 지옥성 수호자 정수 — 패시브가 없는 대신 액티브가 일곱 개(사기적). 스탯·액티브 이름은 설계
		name = "타우르부르드", grade = 1, guardian = true, rainbow = true, monster = "Taurburd",
		stats = { ["근력"] = 180, ["골강도"] = 150, ["화염 내성"] = 160, ["투쟁심"] = 100, ["지구력"] = 120, ["체중"] = 100, ["화염 감응도"] = 60, ["물리 내성"] = 20 },
		colors = { { name = "무지개", color = C.red, active = "E_Taurburd_1" } },
		actives = { "E_Taurburd_1", "E_Taurburd_2", "E_Taurburd_3", "E_Taurburd_4", "E_Taurburd_5", "E_Taurburd_6", "E_Taurburd_7" },
	},
	HellHound = { -- 원작 몬스터(6등급, 눈 넷 달린 들개·검은 불꽃), 정수는 설계
		name = "헬 하운드", grade = 6, monster = "HellHound",
		stats = { ["근력"] = 25, ["민첩성"] = 25, ["후각"] = 20, ["화염 내성"] = 30 },
		passive = { name = "지옥견", desc = "아군 근처(25m)에서 공격력 +6%", fx = { packHunt = { atk = 0.06, range = 25 } } },
		colors = { { name = "검정", color = C.black, active = "E_HellHound_1" }, { name = "빨강", color = C.red, active = "E_HellHound_2" } },
	},
	HellGuard = { -- 원작 이름(6등급), 정수는 설계
		name = "지옥 수호병", grade = 6, monster = "HellGuard",
		stats = { ["근력"] = 30, ["골강도"] = 30, ["화염 내성"] = 25, ["지구력"] = 15 },
		passive = { name = "성문지기", desc = "앞에서 오는 피해 −8%", fx = { frontGuard = 0.08 } },
		colors = { { name = "회색", color = C.gray, active = "E_HellGuard_1" }, { name = "빨강", color = C.red, active = "E_HellGuard_2" } },
	},
	HellKnight = {
		name = "지옥 기사", grade = 2, monster = "HellKnight",
		stats = { ["근력"] = 120, ["골강도"] = 100, ["화염 내성"] = 110, ["투쟁심"] = 70, ["지구력"] = 80 },
		passive = { name = "지옥의 기사단", desc = "체력 40% 이하일 때 공격력 +15%", fx = { lowHpAtk = { below = 0.4, atk = 0.15 } } },
		colors = {
			{ name = "빨강", color = C.red, active = "E_HellKnight_1" },
			{ name = "검정", color = C.black, active = "E_HellKnight_2" },
			{ name = "회색", color = C.gray, active = "E_HellKnight_3" },
		},
	},
	Ramansis = { -- 원작 몬스터(9층 균열 히든 피스로만), 정수는 「정수 목록」 탭 설계값(3등급 · 숨은 자 · 차원 틈)
		name = "라망시스", grade = 3, monster = "Ramansis",
		stats = { ["마나 감응도"] = 60, ["항마력"] = 40, ["정신력"] = 80 },
		passive = { name = "단짝", desc = "곁(15m)에 다른 탐험가가 있으면 나와 그 사람 모두 공격력 +10%·받는 피해 −10%(원작: 자신+주변 1명에게 강력한 축복, 호감도 MAX 필요 → 효과 설계)", fx = { soulmate = { atk = 0.1, dr = 0.1 } } }, -- 겜바바 아카이브 정수 도감, 12-04
		colors = {
			{ name = "보라", color = C.purple, active = "E_Ramansis_1" },
			{ name = "검정", color = C.black, active = "E_Ramansis_2" },
			{ name = "하양", color = C.white, active = "E_Ramansis_4" },
		},
	},
	Nibarok = { -- 「정수 목록」 탭: 균열 희귀 3등급(원작: 2등급급으로 귀한 정수) — 지옥성 검은 해자에 가끔(설계 배치)
		name = "니바로크", grade = 3, monster = "Nibarok",
		stats = { ["민첩성"] = 100, ["행운"] = 40, ["육감"] = 60, ["영혼력"] = 20 },
		passive = { name = "희귀종", desc = "정수 드롭률 +15%", fx = { essenceDrop = 0.15 } },
		colors = {
			{ name = "검정", color = C.black, active = "E_Nibarok_1" },
			{ name = "보라", color = C.purple, active = "E_Nibarok_2" },
			{ name = "회색", color = C.gray, active = "E_Nibarok_3" },
		},
	},
	Abyssfish = { -- 원작: 9등급 심연어(9층 균열에서 처음 발견, 다른 9등급보다 크게 좋을 것도 없는데 32억 스톤에 팔렸다) → 스탯·스킬 설계
		name = "심연어", grade = 9, monster = "Abyssfish",
		stats = { ["폐활량"] = 8, ["어둠 내성"] = 6, ["적응력"] = 6 },
		passive = { name = "심연의 비늘", desc = "받는 투사체 피해 −4%", fx = { rangedTakenRed = 0.04 } },
		colors = { { name = "남색", color = C.blue, active = "E_Abyssfish_1" } },
	},
	---------------------------------------------------------------- 6층 스톰거쉬 (원작 정수)
	Stormgush = { -- 원작: 3등급(군청색) 근력 +90, 민첩성 +55, 물리 내성 +75, 자연 재생 +50, 폐활량 +40, 번개 내성 −30 / (P) 기원 / 액티브 일곱
		name = "스톰거쉬", grade = 3, monster = "Stormgush",
		stats = { ["근력"] = 90, ["민첩성"] = 55, ["물리 내성"] = 75, ["자연 재생력"] = 50, ["폐활량"] = 40, ["번개 내성"] = -30 },
		passive = { name = "기원", desc = "바닷물에 닿아 있으면 자연 재생이 오르고, 오래 닿아 있을수록 더 오른다(최대 3배, 원작 효과 → 수치 설계)", fx = { origin = true } },
		colors = {
			{ name = "군청", color = Color3.fromRGB(40, 60, 150), active = "E_Stormgush_1" }, -- 원작: 군청색 = 폭풍의 눈
			{ name = "빨강", color = C.red, active = "E_Stormgush_2" },
			{ name = "검정", color = C.black, active = "E_Stormgush_3" },
			{ name = "초록", color = C.green, active = "E_Stormgush_4" },
			{ name = "파랑", color = C.blue, active = "E_Stormgush_5" },
			{ name = "하양", color = C.white, active = "E_Stormgush_6" },
			{ name = "보라", color = C.purple, active = "E_Stormgush_7" },
		},
	},
	---------------------------------------------------------------- 6층 아틀란테 (심해 거인 원작 정수, 나머지 설계 — 4등급 250 · 3등급 350)
	DeepGiant = { -- 원작: 근력 +55, 물리 내성 +35, 자연 재생력 +35, 항마력 +35, 어둠 내성 +55, 지구력 +40, 적응력 +70 / (P) 태초의 세포, (A) 칼날 급류(적색)·생명의 근원(파란색)·영혼 잠수(녹색)·거인의 피(변신기)
		name = "심해 거인", grade = 3, monster = "DeepGiant", monsters = { "DeepGiantSwarm" },
		stats = { ["근력"] = 55, ["물리 내성"] = 35, ["자연 재생력"] = 35, ["항마력"] = 35, ["어둠 내성"] = 55, ["지구력"] = 40, ["적응력"] = 70 }, -- 원작 수치(12-03 저녁 바로잡음)
		passive = { name = "태초의 세포", desc = "변신 스킬의 영혼력 소모 절반, 변신 동안 효과 1.5배(원작: 가장 높은 능력치 1.5배 → 설계)", fx = { primalCell = true } },
		colors = {
			{ name = "적색", color = C.red, active = "E_DeepGiant_1" },
			{ name = "파란색", color = C.blue, active = "E_DeepGiant_2" },
			{ name = "녹색", color = C.green, active = "E_DeepGiant_3" },
			{ name = "보라", color = C.purple, active = "E_DeepGiant_4" },
		},
	},
	NagaColossus = { -- 원작 몬스터(이름만), 정수는 설계
		name = "나가쿨로스", grade = 4, monster = "NagaColossus",
		stats = { ["민첩성"] = 50, ["물 감응도"] = 20, ["유연성"] = 40, ["시야"] = 30, ["근력"] = 40, ["폐활량"] = 40 },
		passive = { name = "물의 장막", desc = "받는 원거리 피해 −15%", fx = { rangedTakenRed = 0.15 } },
		colors = {
			{ name = "청록", color = Color3.fromRGB(80, 190, 180), active = "E_NagaColossus_1" },
			{ name = "파랑", color = C.blue, active = "E_NagaColossus_2" },
		},
	},
	RiuMobydick = { -- 원작 몬스터(4등급, 이름만), 정수는 설계
		name = "리우모비딕", grade = 4, monster = "RiuMobydick",
		stats = { ["체중"] = 80, ["근력"] = 50, ["폐활량"] = 60, ["골강도"] = 40, ["모든 내성"] = 20 },
		passive = { name = "거구", desc = "넉백 면역", fx = { knockImmune = true } },
		colors = {
			{ name = "하양", color = C.white, active = "E_RiuMobydick_1" },
			{ name = "파랑", color = C.blue, active = "E_RiuMobydick_2" },
		},
	},
	---------------------------------------------------------------- 7층 아이스록 3등급 (원작 이름만 → 설계, 3등급 350)
	StoneWinter = {
		name = "스톤윈터", grade = 3, monster = "StoneWinter",
		stats = { ["골강도"] = 100, ["체중"] = 80, ["물리 내성"] = 30, ["냉기 내성"] = 50, ["근력"] = 45 },
		passive = { name = "동토", desc = "넉백 면역, 받는 피해 −8%", fx = { knockImmune = true, dmgTakenRed = 0.08 } },
		colors = {
			{ name = "하양", color = C.white, active = "E_StoneWinter_1" },
			{ name = "회색", color = C.gray, active = "E_StoneWinter_2" },
			{ name = "파랑", color = C.blue, active = "E_StoneWinter_3" },
		},
	},
	FrostGuardian = {
		name = "프로스트 가디언", grade = 3, monster = "FrostGuardian",
		stats = { ["골강도"] = 80, ["냉기 내성"] = 60, ["물리 내성"] = 24, ["지구력"] = 60, ["근력"] = 50, ["고통내성"] = 40 },
		passive = { name = "서리 방패", desc = "정면에서 받는 피해 −15%", fx = { frontGuard = 0.15 } },
		colors = {
			{ name = "하늘", color = Color3.fromRGB(150, 210, 240), active = "E_FrostGuardian_1" },
			{ name = "은색", color = C.steel, active = "E_FrostGuardian_2" },
			{ name = "파랑", color = C.blue, active = "E_FrostGuardian_3" },
		},
	},
	GlacierGiant = {
		name = "빙하 거인", grade = 3, monster = "GlacierGiant",
		stats = { ["근력"] = 100, ["체중"] = 70, ["냉기 감응도"] = 30, ["냉기 내성"] = 50, ["지구력"] = 55 },
		passive = { name = "빙하의 몸", desc = "넉백 면역, 받는 피해 −5%", fx = { knockImmune = true, dmgTakenRed = 0.05 } },
		colors = {
			{ name = "하양", color = C.white, active = "E_GlacierGiant_1" },
			{ name = "파랑", color = C.blue, active = "E_GlacierGiant_2" },
			{ name = "회색", color = C.gray, active = "E_GlacierGiant_3" },
		},
	},
	Meran = {
		name = "메르안", grade = 3, monster = "Meran",
		stats = { ["민첩성"] = 90, ["냉기 감응도"] = 40, ["시야"] = 40, ["도약력"] = 60, ["영혼력"] = 24 },
		passive = { name = "서리 발톱", desc = "공격 시 15% 확률로 2초 둔화 30%", fx = { slowOnHit = { chance = 0.15, mult = 0.7, dur = 2 } } },
		colors = {
			{ name = "하늘", color = Color3.fromRGB(150, 210, 240), active = "E_Meran_1" },
			{ name = "하양", color = C.white, active = "E_Meran_2" },
			{ name = "파랑", color = C.blue, active = "E_Meran_3" },
		},
	},
	---------------------------------------------------------------- 6층 해골섬·종말의 기억 (원작에 정수 수치 없음 → 설계. 짐승은 원작 「빙결검사 핵심 정수」)
	SkullKing = { -- 설계(원작: 해골섬 카타코마 보스 해골왕, 3등급 불사종, 생명력 = 영혼 구슬). 3등급 350
		name = "해골왕", grade = 3, monster = "SkullKing",
		stats = { ["영혼력"] = 40, ["어둠 내성"] = 70, ["골강도"] = 70, ["통제력"] = 50, ["정신력"] = 70 },
		passive = { name = "영혼 구슬", desc = "받는 피해 −8%", fx = { dmgTakenRed = 0.08 } },
		colors = {
			{ name = "검정", color = C.black, active = "E_SkullKing_1" },
			{ name = "보라", color = C.purple, active = "E_SkullKing_2" },
			{ name = "빨강", color = C.red, active = "E_SkullKing_3" },
		},
	},
	DoomZealot = { -- 설계(원작: 종말섬 잡몹, 이름만). 4등급 250
		name = "광신도 수문장", grade = 4, monster = "DoomZealot",
		stats = { ["근력"] = 50, ["골강도"] = 50, ["고통내성"] = 50, ["정신력"] = 45, ["투쟁심"] = 45 },
		passive = { name = "광신", desc = "체력 40% 이하일 때 공격력 +15%", fx = { lowHpAtk = { below = 0.4, atk = 0.15 } } },
		colors = { { name = "빨강", color = C.red, active = "E_DoomZealot_1" }, { name = "회색", color = C.gray, active = "E_DoomZealot_2" } },
	},
	DoomMemory = { -- 설계(원작: 종말섬 잡몹, 이름만). 4등급 250
		name = "섬뜩한 기억", grade = 4, monster = "DoomMemory",
		stats = { ["정신력"] = 60, ["어둠 내성"] = 60, ["육감"] = 50, ["통제력"] = 45, ["민첩성"] = 35 },
		passive = { name = "섬뜩함", desc = "공격 시 10% 확률로 1초 공포", fx = { fearOnHit = { chance = 0.1, dur = 1 } } },
		colors = { { name = "보라", color = C.purple, active = "E_DoomMemory_1" }, { name = "검정", color = C.black, active = "E_DoomMemory_2" } },
	},
	CharmFlower = { -- 설계(원작: 종말섬 잡몹, 이름만). 4등급 250
		name = "매료꽃", grade = 4, monster = "CharmFlower",
		stats = { ["정신력"] = 55, ["통제력"] = 55, ["유연성"] = 50, ["청각"] = 40, ["자연 재생력"] = 15 },
		passive = { name = "꽃가루", desc = "자연 재생 +60%", fx = { regenMult = 0.6 } },
		colors = { { name = "분홍", color = Color3.fromRGB(255, 150, 200), active = "E_CharmFlower_1" }, { name = "초록", color = C.green, active = "E_CharmFlower_2" } },
	},
	MirrorHound = { -- 설계(원작: 종말섬 잡몹, 이름만). 4등급 250
		name = "거울 사냥개", grade = 4, monster = "MirrorHound",
		stats = { ["민첩성"] = 60, ["후각"] = 50, ["절삭력"] = 50, ["근력"] = 45, ["도약력"] = 40 },
		passive = { name = "거울 비늘", desc = "받는 투사체 피해 −12%", fx = { rangedTakenRed = 0.12 } },
		colors = { { name = "은색", color = Color3.fromRGB(200, 210, 220), active = "E_MirrorHound_1" }, { name = "하양", color = C.white, active = "E_MirrorHound_2" } },
	},
	DoomBeast = { -- 원작: 무등급 「짐승」의 정수는 빙결검사 육성법의 핵심 정수 → 스탯·스킬은 빙결검사에 맞춰 설계(2등급 예산 480으로 봄)
		name = "짐승", grade = 2, monster = "DoomBeast",
		stats = { ["근력"] = 100, ["냉기 감응도"] = 50, ["절삭력"] = 80, ["냉기 내성"] = 80, ["민첩성"] = 60 },
		passive = { name = "빙결의 칼날", desc = "공격 시 20% 확률로 2초 둔화 40%", fx = { slowOnHit = { chance = 0.2, mult = 0.6, dur = 2 } } },
		colors = {
			{ name = "하늘", color = Color3.fromRGB(160, 220, 255), active = "E_DoomBeast_1" },
			{ name = "파랑", color = C.blue, active = "E_DoomBeast_2" },
			{ name = "하양", color = C.white, active = "E_DoomBeast_3" },
		},
	},
	---------------------------------------------------------------- 1~7층 균열 (12-03 밤) — 수호자는 무지개(스탯 1.5배·액티브 전부), 원작·설계 구분은 줄마다
	Blatter = { -- 원작: 저주받은 기사 블라터(데스나이트, 6등급) — 액티브 [원한] 원작, 스탯·패시브 설계. 6등급 ×1.5 = 165
		name = "저주받은 기사 블라터", grade = 6, guardian = true, rainbow = true, monster = "Blatter",
		stats = { ["근력"] = 40, ["어둠 내성"] = 40, ["골강도"] = 30, ["정신력"] = 25, ["투쟁심"] = 30 },
		passive = { name = "저주받은 갑주", desc = "받는 피해 −6%", fx = { dmgTakenRed = 0.06 } },
		colors = { { name = "무지개", color = C.black, active = "E_Blatter_1" } },
		actives = { "E_Blatter_1", "E_Blatter_2" },
	},
	Camborimer = { -- 원작: 뱀파이어 공작 캠보르미어(수호자, 5등급) — 스탯·액티브 이름은 겜바바 아카이브(비요른의 뱀파이어 수호자 정수), 패시브 [부정한 자]는 나무위키(12-04 사용자 확정), 액티브 효과는 설계
		name = "뱀파이어 공작 캠보르미어", grade = 5, guardian = true, rainbow = true, monster = "Camborimer",
		stats = { ["자연 재생력"] = 45, ["근력"] = 15, ["민첩성"] = 15, ["항마력"] = 30, ["물리 내성"] = 12, ["영혼력"] = 21, ["마나 감응도"] = 30, ["어둠 내성"] = 12, ["태양 내성"] = -12 },
		passive = { name = "부정한 자", desc = "정수 최대치 −1, 모든 정수 액티브 위력 1.5배(원작)", fx = { unholy = true } },
		colors = { { name = "무지개", color = C.red, active = "E_Camborimer_1" } },
		actives = { "E_Camborimer_1", "E_Camborimer_2", "E_Camborimer_3" },
	},
	Kirdui = { -- 원작: 타락한 짐승 키르뒤(빙하굴 변종 수호자, 5등급 트롤·상위 변이종, 오우거의 [휘두르기]) — 그 밖은 설계
		name = "타락한 짐승 키르뒤", grade = 5, guardian = true, rainbow = true, monster = "Kirdui",
		stats = { ["근력"] = 70, ["체중"] = 40, ["고통내성"] = 40, ["자연 재생력"] = 20, ["골강도"] = 45, ["투쟁심"] = 10 },
		passive = { name = "타락한 재생", desc = "자연 재생 +80%", fx = { regenMult = 0.8 } },
		colors = { { name = "무지개", color = C.black, active = "E_Kirdui_1" } },
		actives = { "E_Kirdui_1", "E_Kirdui_2" },
	},
	KingSlime = { -- 원작: 킹 슬라임(녹색 탄광 수호자, 6등급, 「먹으면 중반까지 괜찮게 쓸 수 있는 정수」) — 내용은 설계
		name = "킹 슬라임", grade = 6, guardian = true, rainbow = true, monster = "KingSlime",
		stats = { ["체중"] = 40, ["유연성"] = 40, ["독 내성"] = 30, ["자연 재생력"] = 14, ["골강도"] = 20 },
		passive = { name = "점액질", desc = "받는 피해 −8%", fx = { dmgTakenRed = 0.08 } },
		colors = { { name = "무지개", color = C.green, active = "E_KingSlime_1" } },
		actives = { "E_KingSlime_1", "E_KingSlime_2" },
	},
	Ildium = { -- 원작: 철인 일디움(강철의 묘 수호자, 6등급) — 내용은 설계
		name = "철인 일디움", grade = 6, guardian = true, rainbow = true, monster = "Ildium",
		stats = { ["골강도"] = 50, ["물리 내성"] = 16, ["체중"] = 40, ["고통내성"] = 35 },
		passive = { name = "철인", desc = "넉백 면역", fx = { knockImmune = true } },
		colors = { { name = "무지개", color = C.steel, active = "E_Ildium_1" } },
		actives = { "E_Ildium_1", "E_Ildium_2" },
	},
	GunBoss = { -- 설계: 총포 사막 수호자(원작 미상) 「총잡이 두목 코볼트」 6등급
		name = "총잡이 두목 코볼트", grade = 6, guardian = true, rainbow = true, monster = "GunBoss",
		stats = { ["명중률"] = 50, ["시각"] = 40, ["민첩성"] = 40, ["근력"] = 35 },
		passive = { name = "무법자", desc = "공격 시 8% 확률로 0.6초 기절", fx = { stunOnHit = { chance = 0.08, dur = 0.6 } } },
		colors = { { name = "무지개", color = C.sand, active = "E_GunBoss_1" } },
		actives = { "E_GunBoss_1", "E_GunBoss_2" },
	},
	DoomKnight = { -- 원작: 종말의 기사(백색신전 수호자, 5등급) — 패시브 [기사도]·액티브 [종복] 원작, 스탯·나머지 설계
		name = "종말의 기사", grade = 5, guardian = true, rainbow = true, monster = "DoomKnight",
		stats = { ["근력"] = 60, ["골강도"] = 50, ["지구력"] = 50, ["투쟁심"] = 50, ["정신력"] = 45 },
		passive = { name = "기사도", desc = "쓰러질 피해를 입으면 최대 체력 30%로 버틴다, 5분에 한 번(원작: 장비를 부수고 착용 시간에 비례해 회복 → 장비 단계 전엔 설계)", fx = { chivalry = true } },
		colors = { { name = "무지개", color = C.black, active = "E_DoomKnight_1" } },
		actives = { "E_DoomKnight_1", "E_DoomKnight_2" },
	},
	Kalpion = { -- 원작: 황금독니 칼피온(황금 유적 수호자, 4등급) — 내용은 설계
		name = "황금독니 칼피온", grade = 4, guardian = true, rainbow = true, monster = "Kalpion",
		stats = { ["민첩성"] = 70, ["독 내성"] = 70, ["절삭력"] = 70, ["근력"] = 60, ["행운"] = 55, ["시각"] = 50 },
		passive = { name = "황금독니", desc = "공격 시 15% 확률로 중독, 마석 드롭 +5%", fx = { poisonOnHit = { chance = 0.15, ratio = 0.2, dur = 4 }, manastoneDrop = 0.05 } },
		colors = { { name = "무지개", color = C.tan, active = "E_Kalpion_1" } },
		actives = { "E_Kalpion_1", "E_Kalpion_2" },
	},
	Doppelganger = { -- 원작: 도플갱어(수호자, 5등급) — [바꿔치기](정수 능력)·[결정화](보스) 원작, 스탯·패시브 설계
		name = "도플갱어", grade = 5, guardian = true, rainbow = true, monster = "Doppelganger",
		stats = { ["분별력"] = 60, ["민첩성"] = 50, ["유연성"] = 50, ["육감"] = 50, ["통제력"] = 45 },
		passive = { name = "의태", desc = "받는 피해 −6%", fx = { dmgTakenRed = 0.06 } },
		colors = { { name = "무지개", color = C.purple, active = "E_Doppel_1" } },
		actives = { "E_Doppel_1", "E_Doppel_2" },
	},
	Pianil = { -- 원작: 라바로드(수호자) 이명 「화주 피아닐」 4등급 — 액티브 [재의 낙인]·[잿불의 종] 원작, 스탯·패시브 설계
		name = "화주 피아닐", grade = 4, guardian = true, rainbow = true, monster = "Pianil",
		stats = { ["화염 감응도"] = 60, ["화염 내성"] = 70, ["정신력"] = 60, ["영혼력"] = 30, ["통제력"] = 50, ["근력"] = 60 },
		passive = { name = "라바로드", desc = "받는 피해 −6%", fx = { dmgTakenRed = 0.06 } },
		colors = { { name = "무지개", color = C.red, active = "E_Pianil_1" } },
		actives = { "E_Pianil_1", "E_Pianil_2" },
	},
	Herja = { -- 원작: 키클롭스(수호자) 이명 「지옥거인 헤르쟈」 4등급 — 패시브 [외눈박이]·액티브 [파동 연결] 원작, 스탯 설계
		name = "지옥거인 헤르쟈", grade = 4, guardian = true, rainbow = true, monster = "Herja",
		stats = { ["근력"] = 90, ["체중"] = 60, ["시각"] = 70, ["골강도"] = 60, ["고통내성"] = 50, ["시야"] = 45 },
		passive = { name = "외눈박이", desc = "보이지 않는 것을 본다(원작: 외눈 상태일 때 동체 시력 +200)", fx = { oneEye = true } },
		colors = { { name = "무지개", color = C.purple, active = "E_Herja_1" } },
		actives = { "E_Herja_1", "E_Herja_2" },
	},
	Hausiel = { -- 원작: 영혼지기 하우시엘(영혼의 요새 수호자, 4등급) — 패시브 [영혼의 계약]·액티브 [방어체계] 원작, 스탯 설계(원작: 미용 정수로만 7칸을 채운 후작 부인 이야기)
		name = "영혼지기 하우시엘", grade = 4, guardian = true, rainbow = true, monster = "Hausiel",
		stats = { ["영혼력"] = 40, ["정신력"] = 70, ["통제력"] = 70, ["분별력"] = 70, ["육감"] = 65 },
		passive = { name = "영혼의 계약", desc = "흡수하면 즉시 Lv 40(원작: 즉시 8레벨), 대신 더 이상 경험치를 얻지 못한다(원작)", fx = { soulPact = true } },
		colors = { { name = "무지개", color = C.purple, active = "E_Hausiel_1" } },
		actives = { "E_Hausiel_1" },
	},
	Mortis = { -- 원작: 몽상가 모르티스(낙원의 섬 수호자, 3등급) — 액티브 [꿈의 왕국] 원작, 스탯·패시브 설계
		name = "몽상가 모르티스", grade = 3, guardian = true, rainbow = true, monster = "Mortis",
		stats = { ["정신력"] = 100, ["통제력"] = 90, ["영혼력"] = 50, ["어둠 내성"] = 80, ["분별력"] = 70, ["육감"] = 60 },
		passive = { name = "몽상가", desc = "받는 피해 −8%", fx = { dmgTakenRed = 0.08 } },
		colors = { { name = "무지개", color = C.purple, active = "E_Mortis_1" } },
		actives = { "E_Mortis_1" },
	},
	Balantis = { -- 원작: 발란티스(수호자) 공식 명칭 「몰락의 별, 발란티스」 2등급 — 패시브 [영면을 거부하는 자]·액티브 [일식]·[부정 물질]·[쇄국]·[미래 확정] 원작 이름, 효과 수치 설계
		name = "몰락의 별 발란티스", grade = 2, guardian = true, rainbow = true, monster = "Balantis",
		stats = { ["근력"] = 120, ["항마력"] = 60, ["화염 내성"] = 120, ["정신력"] = 100, ["투쟁심"] = 100, ["어둠 내성"] = 130 },
		passive = { name = "영면을 거부하는 자", desc = "쓰러질 피해 → 5초 무적 + 체력 20%, 10분에 한 번(원작: '별'이 부서지기 전까지 모든 피해 면역 → 설계)", fx = { refuseRest = true } },
		colors = { { name = "무지개", color = C.black, active = "E_Balantis_1" } },
		actives = { "E_Balantis_1", "E_Balantis_2", "E_Balantis_3", "E_Balantis_4" },
	},
	Gachabon = { -- 원작: 가챠본 6등급 정수(겜바바 아카이브: 육감 +40·물리내성 +15·어둠저항력 +30·명중률 +45·골밀도 +110·행운 −50·통제력 −30, [체형 인간화]·[위험부담], 12-04 확정) — 7층 균열 변종 수호자라 수호자 규칙대로 스탯 1.5배(12-02 결정), 효과 설계
		name = "가챠본", grade = 6, guardian = true, rainbow = true, monster = "Gachabon",
		stats = { ["육감"] = 60, ["물리 내성"] = 23, ["어둠 내성"] = 45, ["명중률"] = 68, ["골밀도"] = 165, ["행운"] = -75, ["통제력"] = -45 },
		passive = { name = "체형 인간화", desc = "받는 피해 −6%(이름 원작, 효과 설계)", fx = { dmgTakenRed = 0.06 } },
		colors = { { name = "무지개", color = C.gray, active = "E_Gachabon_1" } },
		actives = { "E_Gachabon_1", "E_Gachabon_2" },
	},
	BoneKnight = { -- 원작: 본 나이트 7등급(갈망 타입) — 스탯·[방부제]·[생기 흡수] 원작(신장 −25도 원작 표기 스탯으로 넣음, 12-04), 수치 설계
		name = "본 나이트", grade = 7, monster = "BoneKnight",
		stats = { ["절삭력"] = 12, ["골밀도"] = 55, ["민첩성"] = 15, ["지구력"] = 15, ["유연성"] = -7, ["신장"] = -25 },
		passive = { name = "방부제", desc = "독·출혈 같은 상처 악화 효과 절반(원작)", fx = { preservative = true } },
		colors = { { name = "하양", color = C.white, active = "E_BoneKnight_1" } },
	},
	CorpseGolem = { -- 원작: 시체골렘 7등급(핏빛성채 중간 보스, [살점폭발]) — 스탯은 겜바바 아카이브(비요른의 시체골렘 정수, 12-04 확정), 패시브는 원작 미상이라 설계
		name = "시체골렘", grade = 7, monster = "CorpseGolem",
		stats = { ["고통내성"] = 70, ["근력"] = 15, ["골강도"] = 55, ["독 내성"] = 12, ["인지력"] = -5, ["식욕"] = 9, ["체중"] = 21 },
		passive = { name = "산성 피", desc = "받는 피해 −4%(원작: 체액에 산성독 — 이름·효과 설계)", fx = { dmgTakenRed = 0.04 } },
		colors = { { name = "빨강", color = C.red, active = "E_CorpseGolem_1" } },
	},
	IceOrcShaman = { -- 원작: 아이스 오크 주술사 7등급 — 액티브 [강철빙벽] 원작, 스탯·패시브 설계
		name = "아이스 오크 주술사", grade = 7, monster = "IceOrcShaman",
		stats = { ["정신력"] = 25, ["냉기 내성"] = 25, ["통제력"] = 20 },
		passive = { name = "서리 장막", desc = "받는 투사체 피해 −6%", fx = { rangedTakenRed = 0.06 } },
		colors = { { name = "파랑", color = C.blue, active = "E_IceOrcShaman_1" } },
	},
	Yeti = { -- 원작: 예티 7등급(빙하굴 문지기) — 스탯·패시브 [오한] 원작(겜바바 아카이브 정수 도감, 12-04), 효과 수치·액티브 설계
		name = "예티", grade = 7, monster = "Yeti",
		stats = { ["근력"] = 10, ["민첩성"] = 10, ["골강도"] = 15, ["냉기 내성"] = 25, ["냉기 감응도"] = 15 },
		passive = { name = "오한", desc = "모든 공격에 냉기 추가 피해 10% + 4초 동안 그 적이 받는 냉기 피해 +15%(원작: 냉기 추가 피해·대상 냉기 내성 감소)", fx = { chill = { ratio = 0.1, dur = 4 } } },
		colors = { { name = "하양", color = C.white, active = "E_Yeti_1" } },
	},
	Katumba = { -- 원작: 설원의 군주 카툼바(예티의 상위 변이종, 스톤골렘의 이능 [진압]) — 스탯·나머지 설계
		name = "설원의 군주 카툼바", grade = 7, monster = "Katumba",
		stats = { ["근력"] = 30, ["냉기 내성"] = 25, ["골강도"] = 15 },
		passive = { name = "설원의 군주", desc = "넉백 면역", fx = { knockImmune = true } },
		colors = { { name = "갈색", color = C.brown, active = "E_StoneGolem_1" }, { name = "하양", color = C.white, active = "E_Katumba_1" } },
	},
	GoblinBomber = { -- 원작: 고블린 폭탄병 6등급(녹색 탄광 중간 보스) — 내용 설계
		name = "고블린 폭탄병", grade = 6, monster = "GoblinBomber",
		stats = { ["민첩성"] = 35, ["화염 감응도"] = 25, ["시각"] = 25, ["행운"] = 25 },
		passive = { name = "폭탄병", desc = "덫 피해 +20%", fx = { trapDamage = 0.2 } },
		colors = { { name = "빨강", color = C.red, active = "E_GoblinBomber_1" } },
	},
	KoboldGunner = { -- 원작: 코볼트 총잡이 8등급(총포 사막) — 내용 설계
		name = "코볼트 총잡이", grade = 8, monster = "KoboldGunner",
		stats = { ["명중률"] = 15, ["시각"] = 15, ["민첩성"] = 10 },
		passive = { name = "총잡이 자세", desc = "받는 투사체 피해 −4%", fx = { rangedTakenRed = 0.04 } },
		colors = { { name = "노랑", color = C.sand, active = "E_KoboldGunner_1" } },
	},
	CannonGolem = { -- 원작: 캐논 골렘 7등급(총포 사막) — 내용 설계
		name = "캐논 골렘", grade = 7, monster = "CannonGolem",
		stats = { ["골강도"] = 25, ["체중"] = 25, ["명중률"] = 20 },
		passive = { name = "포신", desc = "넉백 면역", fx = { knockImmune = true } },
		colors = { { name = "회색", color = C.gray, active = "E_CannonGolem_1" } },
	},
	WhiteArmorGuard = { -- 원작: 백갑 수호병(백색신전, 6등급 목록) — 내용 설계
		name = "백갑 수호병", grade = 6, monster = "WhiteArmorGuard",
		stats = { ["골강도"] = 40, ["체중"] = 35, ["고통내성"] = 35 },
		passive = { name = "백갑", desc = "받는 피해 −6%", fx = { dmgTakenRed = 0.06 } },
		colors = { { name = "하양", color = C.white, active = "E_WhiteArmorGuard_1" } },
	},
	GreenArmorScout = { -- 원작: 녹갑 탐사병(백색신전, 6등급 목록) — 내용 설계
		name = "녹갑 탐사병", grade = 6, monster = "GreenArmorScout",
		stats = { ["민첩성"] = 40, ["후각"] = 35, ["도약력"] = 35 },
		passive = { name = "탐사병", desc = "등 뒤에서 공격하면 +10%", fx = { backstab = 0.1 } },
		colors = { { name = "초록", color = C.green, active = "E_GreenArmorScout_1" } },
	},
	SilverProphet = { -- 원작: 은실의 예언병(백색신전, 6등급 목록) — 내용 설계
		name = "은실의 예언병", grade = 6, monster = "SilverProphet",
		stats = { ["정신력"] = 40, ["육감"] = 35, ["분별력"] = 35 },
		passive = { name = "예언", desc = "공격 시 8% 확률로 1초 공포", fx = { fearOnHit = { chance = 0.08, dur = 1 } } },
		colors = { { name = "하양", color = C.white, active = "E_SilverProphet_1" } },
	},
	BlueWhiteJudge = { -- 원작: 청백궁 심판자 6등급(「활이나 투사체 관련 정수에서는 드물게 근력이 높게 붙어 있다」) — 그 밖은 설계
		name = "청백궁 심판자", grade = 6, monster = "BlueWhiteJudge",
		stats = { ["근력"] = 45, ["명중률"] = 35, ["시각"] = 30 },
		passive = { name = "심판의 눈", desc = "공격 시 5% 확률로 0.5초 기절", fx = { stunOnHit = { chance = 0.05, dur = 0.5 } } },
		colors = { { name = "파랑", color = C.blue, active = "E_BlueWhiteJudge_1" } },
	},
	Manticore = { -- 원작: 만티코어 5등급(도플갱어 숲 중간 보스, 고유 능력 [무작위 스킬 난사]는 정수로 얻을 수 없음) — 스탯·패시브 [유전]·액티브 [도약]은 겜바바 아카이브(비요른의 만티코어 정수, 12-04 확정), 효과 수치·둘째 색은 설계
		name = "만티코어", grade = 5, monster = "Manticore",
		stats = { ["분별력"] = 40, ["식욕"] = 30, ["도약력"] = 30, ["항마력"] = 200 },
		passive = { name = "유전", desc = "마석을 얻을 때 20% 확률로 스탯 하나가 영구히 +1(총합 200까지), 정수를 지우면 쌓은 것의 20%만 남는다(원작 — 확률·오르는 스탯은 설계)", fx = { heredity = { chance = 0.2, cap = 200 } } },
		colors = { { name = "빨강", color = C.red, active = "E_Manticore_2" }, { name = "갈색", color = C.brown, active = "E_Manticore_1" } },
	},
	Bicorn = { -- 원작: 이각수 5등급(도플갱어 숲 중간 보스, 이름만) — 내용 설계
		name = "이각수", grade = 5, monster = "Bicorn",
		stats = { ["근력"] = 45, ["민첩성"] = 45, ["번개 내성"] = 40, ["도약력"] = 40 },
		passive = { name = "두 뿔", desc = "넉백 면역", fx = { knockImmune = true } },
		colors = { { name = "검정", color = C.black, active = "E_Bicorn_1" } },
	},
	Kulbes = { -- 원작: 큘베스 5등급(도플갱어 숲 중간 보스, 이름만) — 내용 설계
		name = "큘베스", grade = 5, monster = "Kulbes",
		stats = { ["민첩성"] = 50, ["후각"] = 40, ["절삭력"] = 40, ["어둠 내성"] = 40 },
		passive = { name = "그림자 사냥", desc = "공격 시 12% 확률로 1.5초 둔화 30%", fx = { slowOnHit = { chance = 0.12, mult = 0.7, dur = 1.5 } } },
		colors = { { name = "보라", color = C.purple, active = "E_Kulbes_1" } },
	},
	Humerite = { -- 원작: 휴머라이트 5등급(낙원의 섬, 탐험가의 외모를 복사) — 내용 설계
		name = "휴머라이트", grade = 5, monster = "Humerite",
		stats = { ["근력"] = 40, ["민첩성"] = 40, ["적응력"] = 50, ["분별력"] = 40 },
		passive = { name = "닮은 얼굴", desc = "받는 피해 −5%", fx = { dmgTakenRed = 0.05 } },
		colors = { { name = "회색", color = C.gray, active = "E_Humerite_1" } },
	},
	Illumanica = { -- 원작: 일루마니카 4등급 상위 변이종(낙원의 섬 검붉은 샘) — 내용 설계
		name = "일루마니카", grade = 4, monster = "Illumanica",
		stats = { ["정신력"] = 60, ["어둠 내성"] = 60, ["자연 재생력"] = 20, ["근력"] = 40, ["골강도"] = 40 },
		passive = { name = "검붉은 샘", desc = "자연 재생 +50%", fx = { regenMult = 0.5 } },
		colors = { { name = "빨강", color = C.red, active = "E_Illumanica_1" }, { name = "보라", color = C.purple, active = "E_Illumanica_2" } },
	},
	BalantisMage = { -- 원작: 발란티스 마법사 5등급(발란티스의 묘궁) — 내용 설계
		name = "발란티스 마법사", grade = 5, monster = "BalantisMage",
		stats = { ["정신력"] = 50, ["냉기 감응도"] = 40, ["마나 감응도"] = 16, ["냉기 내성"] = 40 },
		passive = { name = "묘궁의 마법", desc = "공격 시 10% 확률로 1.5초 둔화 30%", fx = { slowOnHit = { chance = 0.1, mult = 0.7, dur = 1.5 } } },
		colors = { { name = "파랑", color = C.blue, active = "E_BalantisMage_1" } },
	},
	BalantisCourtKnight = { -- 원작: 발란티스 궁정 기사 4등급 — 내용 설계
		name = "발란티스 궁정 기사", grade = 4, monster = "BalantisCourtKnight",
		stats = { ["근력"] = 60, ["골강도"] = 60, ["물리 내성"] = 20, ["투쟁심"] = 40, ["지구력"] = 40 },
		passive = { name = "궁정 기사", desc = "받는 피해 −8%", fx = { dmgTakenRed = 0.08 } },
		colors = { { name = "하양", color = C.white, active = "E_BalantisCourtKnight_1" }, { name = "파랑", color = C.blue, active = "E_BalantisCourtKnight_2" } },
	},
	BalantisKnight = { -- 원작: 발란티스 기사 6등급 — 내용 설계
		name = "발란티스 기사", grade = 6, monster = "BalantisKnight",
		stats = { ["근력"] = 40, ["골강도"] = 40, ["지구력"] = 30 },
		passive = { name = "묘궁 기사", desc = "받는 피해 −5%", fx = { dmgTakenRed = 0.05 } },
		colors = { { name = "회색", color = C.gray, active = "E_BalantisKnight_1" } },
	},
	IceMass = { -- 원작: 빙괴 6등급(발란티스의 묘궁) — 내용 설계
		name = "빙괴", grade = 6, monster = "IceMass",
		stats = { ["냉기 내성"] = 50, ["골강도"] = 30, ["체중"] = 30 },
		passive = { name = "얼음 덩어리", desc = "넉백 면역", fx = { knockImmune = true } },
		colors = { { name = "하양", color = C.white, active = "E_IceMass_1" } },
	},
	FrozenMimic = { -- 원작: 프로즌 미믹 6등급(발란티스의 묘궁) — 내용 설계
		name = "프로즌 미믹", grade = 6, monster = "FrozenMimic",
		stats = { ["행운"] = 40, ["분별력"] = 35, ["냉기 내성"] = 35 },
		passive = { name = "미믹", desc = "마석 드롭 +5%", fx = { manastoneDrop = 0.05 } },
		colors = { { name = "파랑", color = C.blue, active = "E_FrozenMimic_1" } },
	},
	GoldGolem = { -- 설계: 황금 유적 잡몹(원작: 돈이 쏟아져 나온다) 황금 골렘 5등급
		name = "황금 골렘", grade = 5, monster = "GoldGolem",
		stats = { ["골강도"] = 60, ["체중"] = 50, ["행운"] = 60 },
		passive = { name = "황금 몸", desc = "마석 드롭 +8%", fx = { manastoneDrop = 0.08 } },
		colors = { { name = "노랑", color = C.sand, active = "E_GoldGolem_1" } },
	},
	GoldScarab = { -- 설계: 황금 유적 잡몹 황금 풍뎅이 6등급
		name = "황금 풍뎅이", grade = 6, monster = "GoldScarab",
		stats = { ["행운"] = 40, ["민첩성"] = 40, ["골강도"] = 30 },
		passive = { name = "반짝이는 등껍질", desc = "마석 드롭 +5%", fx = { manastoneDrop = 0.05 } },
		colors = { { name = "노랑", color = C.sand, active = "E_GoldScarab_1" } },
	},
	IronCavalry = { -- 원작: 철기병 7등급(강철의 묘) — 내용 설계
		name = "철기병", grade = 7, monster = "IronCavalry",
		stats = { ["근력"] = 25, ["골강도"] = 25, ["지구력"] = 20 },
		passive = { name = "철갑", desc = "받는 피해 −4%", fx = { dmgTakenRed = 0.04 } },
		colors = { { name = "회색", color = C.gray, active = "E_IronCavalry_1" } },
	},
	IronLizardman = { -- 원작: 아이언 리자드맨 7등급(강철의 묘) — 내용 설계
		name = "아이언 리자드맨", grade = 7, monster = "IronLizardman",
		stats = { ["골강도"] = 30, ["민첩성"] = 25, ["독 내성"] = 15 },
		passive = { name = "쇠비늘", desc = "받는 투사체 피해 −6%", fx = { rangedTakenRed = 0.06 } },
		colors = { { name = "회색", color = C.gray, active = "E_IronLizardman_1" } },
	},
	GuardianEye = { -- 원작: 수호자의 눈 8등급(강철의 묘) — 내용 설계
		name = "수호자의 눈", grade = 8, monster = "GuardianEye",
		stats = { ["시각"] = 15, ["명중률"] = 15, ["분별력"] = 10 },
		passive = { name = "감시자", desc = "등 뒤에서 공격하면 +5%", fx = { backstab = 0.05 } },
		colors = { { name = "노랑", color = C.sand, active = "E_GuardianEye_1" } },
	},
	Owlbear = { -- 원작: 아울베어 8등급(빙하굴에도 나온다) — 내용 설계
		name = "아울베어", grade = 8, monster = "Owlbear",
		stats = { ["근력"] = 15, ["체중"] = 15, ["청각"] = 10 },
		colors = { { name = "갈색", color = C.brown, active = "E_Owlbear_1" } },
	},
	IceGolem = { -- 원작: 아이스 골렘 8등급(빙하굴에서만, 둔화 오러) — 스탯 설계
		name = "아이스 골렘", grade = 8, monster = "IceGolem",
		stats = { ["냉기 내성"] = 20, ["골강도"] = 20 },
		colors = { { name = "파랑", color = C.blue, active = "E_IceGolem_1" } },
	},
	FrostWolf = { -- 원작: 서리 늑대 9등급(빙하굴) — 내용 설계
		name = "서리 늑대", grade = 9, monster = "FrostWolf",
		stats = { ["민첩성"] = 8, ["냉기 내성"] = 8, ["후각"] = 4 },
		colors = { { name = "하양", color = C.white, active = "E_FrostWolf_1" } },
	},
	Mummy = { -- 원작: 머미 9등급(강철의 묘) — 내용 설계
		name = "머미", grade = 9, monster = "Mummy",
		stats = { ["독 내성"] = 10, ["고통내성"] = 10 },
		colors = { { name = "갈색", color = C.brown, active = "E_Mummy_1" } },
	},
	GoblinMiner = { -- 원작: 고블린 광부 8등급(1층 균열에서만) — 내용 설계
		name = "고블린 광부", grade = 8, monster = "GoblinMiner",
		stats = { ["근력"] = 15, ["지구력"] = 15, ["골강도"] = 10 },
		colors = { { name = "갈색", color = C.brown, active = "E_GoblinMiner_1" } },
	},
	Slime = { -- 원작: 슬라임 9등급(겜바바 아카이브 정수 도감, 12-04: 골강도·물리 내성·근력·민첩 감소, 전투 밸류 낮은 정수, 패시브 없음) — 액티브는 광물 슬라임과 같은 점액(설계)
		name = "슬라임", grade = 9, monster = "Slime",
		stats = { ["골강도"] = -1, ["물리 내성"] = -1, ["근력"] = -1, ["민첩성"] = -1 },
		colors = { { name = "초록", color = C.green, active = "E_MineralSlime_1" } },
	},
	MineralSlime = { -- 원작: 광물 슬라임 8등급(녹색 탄광) — 내용 설계
		name = "광물 슬라임", grade = 8, monster = "MineralSlime",
		stats = { ["골강도"] = 20, ["체중"] = 10, ["독 내성"] = 10 },
		colors = { { name = "초록", color = C.green, active = "E_MineralSlime_1" } },
	},
	GargoyleStatue = { -- 원작: 가고일 석상 8등급([석화]) — 액티브 [악의 소리](원작 가고일 정수), 스탯 설계
		name = "가고일 석상", grade = 8, monster = "GargoyleStatue",
		stats = { ["골강도"] = 15, ["어둠 내성"] = 15, ["시각"] = 10 },
		colors = { { name = "회색", color = C.gray, active = "E_GargoyleStatue_1" } },
	},
	CopperGolem = { -- 원작: 코퍼 골렘 7등급(녹색 탄광) — 내용 설계
		name = "코퍼 골렘", grade = 7, monster = "CopperGolem",
		stats = { ["골강도"] = 30, ["체중"] = 25, ["번개 내성"] = 15 },
		passive = { name = "구리 몸", desc = "넉백 면역", fx = { knockImmune = true } },
		colors = { { name = "갈색", color = C.brown, active = "E_CopperGolem_1" } },
	},
	HobgoblinMiner = { -- 원작: 홉고블린 광부 7등급(녹색 탄광) — 내용 설계
		name = "홉고블린 광부", grade = 7, monster = "HobgoblinMiner",
		stats = { ["근력"] = 30, ["지구력"] = 25, ["골강도"] = 15 },
		colors = { { name = "갈색", color = C.brown, active = "E_HobgoblinMiner_1" } },
	},
	Buriedan = { -- 원작: 배리드언 8등급(강철의 묘) — 내용 설계
		name = "배리드언", grade = 8, monster = "Buriedan",
		stats = { ["근력"] = 15, ["어둠 내성"] = 15, ["고통내성"] = 10 },
		colors = { { name = "검정", color = C.black, active = "E_Buriedan_1" } },
	},
	SpiritHorse = { -- 원작: 혼령마 7등급(종말의 기사 [종복]) — 내용 설계
		name = "혼령마", grade = 7, monster = "SpiritHorse",
		stats = { ["민첩성"] = 30, ["도약력"] = 25, ["지구력"] = 15 },
		colors = { { name = "하양", color = C.white, active = "E_SpiritHorse_1" } },
	},
	RiftLight = { -- 설계: 빛의 틈새 잡몹(원작 미상) 틈새의 빛 정령 5등급
		name = "틈새의 빛 정령", grade = 5, monster = "RiftLight",
		stats = { ["신성 내성"] = 50, ["시야"] = 40, ["정신력"] = 40, ["마나 감응도"] = 16 },
		passive = { name = "틈새의 빛", desc = "받는 투사체 피해 −6%", fx = { rangedTakenRed = 0.06 } },
		colors = { { name = "하양", color = C.white, active = "E_RiftLight_1" } },
	},
	BalantisFixer = { -- 원작: 발란티스 해결사 7등급 — 내용 설계
		name = "발란티스 해결사", grade = 7, monster = "BalantisFixer",
		stats = { ["민첩성"] = 30, ["절삭력"] = 25, ["청각"] = 15 },
		passive = { name = "해결사", desc = "등 뒤에서 공격하면 +10%", fx = { backstab = 0.1 } },
		colors = { { name = "검정", color = C.black, active = "E_BalantisFixer_1" } },
	},
	Mimic = { -- 원작: 미믹 7등급 정수 — 스탯 육감 +50·행운 +20, 패시브 [탐욕] 마석 드랍률 +30%, 액티브 [보물창고] 모두 원작(창고 효과만 설계)
		name = "미믹", grade = 7, monster = "Mimic",
		stats = { ["육감"] = 50, ["행운"] = 20 },
		passive = { name = "탐욕", desc = "마석 드롭 +30%(원작)", fx = { manastoneDrop = 0.3 } },
		colors = { { name = "갈색", color = C.brown, active = "E_Mimic_1" } },
	},
	Imp = { -- 원작: 임프 7등급 — 스탯은 겜바바 아카이브 정수 도감, 12-04(골밀도 +1, 도감 표기 그대로), 패시브·액티브 설계
		name = "임프", grade = 7, monster = "Imp",
		stats = { ["골밀도"] = 1 },
		passive = { name = "작은 악마", desc = "받는 피해 −4%", fx = { dmgTakenRed = 0.04 } },
		colors = { { name = "빨강", color = C.red, active = "E_Imp_1" } },
	},
	---------------------------------------------------------------- 10층 심연 (1등급 650)
	Noctar = { -- 기획서 「정수 목록」 탭(10층 계층군주, 설계): 스탯·[심연의 눈]·액티브 셋(3색 중 하나)
		name = "녹타르", grade = 1, monster = "Noctar",
		stats = { ["영혼력"] = 120, ["항마력"] = 150, ["어둠 내성"] = 200, ["모든 속성 감응도"] = 60, ["자연 재생력"] = 80, ["정신력"] = 150, ["시야"] = -40 },
		passive = { name = "심연의 눈", desc = "숨은 몬스터가 보이고 환각에 걸리지 않는다, 어둠 피해 +30%", fx = { abyssEye = true } },
		colors = {
			{ name = "자주", color = C.purple, active = "E_Noctar_1" },
			{ name = "검정", color = C.black, active = "E_Noctar_2" },
			{ name = "남색", color = C.blue, active = "E_Noctar_3" },
		},
	},
	Snigtura = { -- 원작 정수: (P)[회광반조]·[자가 복제] — 스탯·나머지 두 색은 설계, [회광반조] 수치는 우리 판에 맞춰 줄임
		name = "스닉투라", grade = 1, monster = "Snigtura", monsters = { "SnigturaArta" }, -- 6층 종말의 기억 아르타 비밀기지 레이드도(원작)
		stats = { ["독 내성"] = 200, ["근력"] = 100, ["민첩성"] = 100, ["자연 재생력"] = 60, ["고통내성"] = 100 },
		passive = { name = "회광반조 · 만독지체", desc = "[회광반조] 체력 10% 미만이 되면 15초 동안 공격력 2배·상태 이상 면역, 그동안 움직일 수 없고 근처에 적이 있으면 체력이 초당 0.5%씩 준다(2분에 한 번, 원작 효과 → 수치 설계) / [만독지체] 모든 독 면역(원작, 겜바바 아카이브 정수 도감, 12-04)", fx = { huigwang = true, poisonImmune = true } },
		colors = {
			{ name = "초록", color = C.green, active = "E_Snigtura_1" },
			{ name = "검정", color = C.black, active = "E_Snigtura_2" },
			{ name = "노랑", color = Color3.fromRGB(240, 210, 90), active = "E_Snigtura_3" },
		},
	},
	Gilthigos = { -- 원작 정수: (P)[원죄 포식](오오라, 먹으면 강해진다)·(A)[??색 마안] — 스탯·마안 색 설계
		name = "길티고스", grade = 1, monster = "Gilthigos",
		stats = { ["민첩성"] = 120, ["근력"] = 120, ["식욕"] = 150, ["도약력"] = 60, ["투쟁심"] = 80, ["영혼력"] = 20 },
		passive = { name = "원죄 포식", desc = "주변 15m에서 몬스터가 쓰러지면 먹어 치운다 — 체력 3% 회복 + 20초 공격력 +4%(최대 5번)", fx = { devour = true } },
		colors = {
			{ name = "빨강", color = C.red, active = "E_Gilthigos_1" },
			{ name = "검정", color = C.black, active = "E_Gilthigos_2" },
			{ name = "노랑", color = Color3.fromRGB(240, 210, 90), active = "E_Gilthigos_3" },
		},
	},
	Kryptid = { -- 원작 몬스터(1등급, [타락의 전조]), 정수는 설계
		name = "크립티드", grade = 1, monster = "Kryptid",
		stats = { ["정신력"] = 150, ["어둠 내성"] = 150, ["항마력"] = 60, ["육감"] = 80, ["통제력"] = 60 },
		passive = { name = "타락", desc = "공격 시 10% 확률로 1초 공포", fx = { fearOnHit = { chance = 0.1, dur = 1 } } },
		colors = {
			{ name = "보라", color = C.purple, active = "E_Kryptid_1" },
			{ name = "검정", color = C.black, active = "E_Kryptid_2" },
			{ name = "회색", color = C.gray, active = "E_Kryptid_3" },
		},
	},
	---------------------------------------------------------------- 9층 히든 필드 이터널 홀 (1등급 650 · 3등급 350, 설계 — 원시 정령 정수 정보 없음)
	PrimalEarth = {
		name = "대지의 원시 정령", grade = 1, monster = "PrimalEarth",
		stats = { ["근력"] = 120, ["골강도"] = 140, ["대지 내성"] = 120, ["대지 감응도"] = 60, ["체중"] = 80, ["지구력"] = 80 },
		passive = { name = "원시의 대지", desc = "넉백 면역, 받는 피해 −10%", fx = { knockImmune = true, dmgTakenRed = 0.1 } },
		colors = {
			{ name = "갈색", color = C.brown, active = "E_PrimalEarth_1" },
			{ name = "노랑", color = Color3.fromRGB(240, 210, 90), active = "E_PrimalEarth_2" },
			{ name = "회색", color = C.gray, active = "E_PrimalEarth_3" },
		},
	},
	PrimalWater = {
		name = "물의 원시 정령", grade = 1, monster = "PrimalWater",
		stats = { ["정신력"] = 120, ["물 감응도"] = 70, ["폐활량"] = 120, ["유연성"] = 100, ["적응력"] = 80, ["영혼력"] = 20 },
		passive = { name = "원시의 물", desc = "받는 투사체 피해 −12%, 자연 재생 +40%", fx = { rangedTakenRed = 0.12, regenMult = 0.4 } },
		colors = {
			{ name = "파랑", color = C.blue, active = "E_PrimalWater_1" },
			{ name = "청록", color = Color3.fromRGB(80, 210, 200), active = "E_PrimalWater_2" },
			{ name = "하양", color = C.white, active = "E_PrimalWater_3" },
		},
	},
	PrimalFire = {
		name = "화염의 원시 정령", grade = 1, monster = "PrimalFire",
		stats = { ["화염 감응도"] = 80, ["화염 내성"] = 160, ["근력"] = 100, ["투쟁심"] = 100, ["민첩성"] = 90 },
		passive = { name = "원시의 불꽃", desc = "체력 50% 이하일 때 공격력 +18%", fx = { lowHpAtk = { below = 0.5, atk = 0.18 } } },
		colors = {
			{ name = "빨강", color = C.red, active = "E_PrimalFire_1" },
			{ name = "노랑", color = Color3.fromRGB(240, 210, 90), active = "E_PrimalFire_2" },
			{ name = "검정", color = C.black, active = "E_PrimalFire_3" },
		},
	},
	PrimalWind = {
		name = "바람의 원시 정령", grade = 1, monster = "PrimalWind",
		stats = { ["민첩성"] = 150, ["도약력"] = 90, ["바람 감응도"] = 70, ["시야"] = 100, ["인지력"] = 70, ["유연성"] = 70 },
		passive = { name = "원시의 바람", desc = "받는 투사체 피해 −15%", fx = { rangedTakenRed = 0.15 } },
		colors = {
			{ name = "청록", color = Color3.fromRGB(80, 210, 200), active = "E_PrimalWind_1" },
			{ name = "하양", color = C.white, active = "E_PrimalWind_2" },
			{ name = "초록", color = C.green, active = "E_PrimalWind_3" },
		},
	},
	EarthSpirit = {
		name = "대지의 정령", grade = 3, monster = "EarthSpirit",
		stats = { ["골강도"] = 90, ["근력"] = 80, ["대지 내성"] = 100, ["체중"] = 50, ["지구력"] = 30 },
		passive = { name = "흙의 몸", desc = "받는 피해 −6%", fx = { dmgTakenRed = 0.06 } },
		colors = { { name = "갈색", color = C.brown, active = "E_EarthSpirit_1" }, { name = "회색", color = C.gray, active = "E_EarthSpirit_2" } },
	},
	WaterSpirit = {
		name = "물의 정령", grade = 3, monster = "WaterSpirit",
		stats = { ["폐활량"] = 100, ["물 감응도"] = 40, ["정신력"] = 80, ["유연성"] = 70, ["적응력"] = 40 },
		passive = { name = "물의 몸", desc = "받는 투사체 피해 −10%", fx = { rangedTakenRed = 0.1 } },
		colors = { { name = "파랑", color = C.blue, active = "E_WaterSpirit_1" }, { name = "청록", color = Color3.fromRGB(80, 210, 200), active = "E_WaterSpirit_2" } },
	},
	FireSpirit = {
		name = "화염의 정령", grade = 3, monster = "FireSpirit",
		stats = { ["화염 감응도"] = 40, ["화염 내성"] = 110, ["투쟁심"] = 80, ["민첩성"] = 70, ["근력"] = 50 },
		passive = { name = "불씨", desc = "체력 40% 이하일 때 공격력 +12%", fx = { lowHpAtk = { below = 0.4, atk = 0.12 } } },
		colors = { { name = "빨강", color = C.red, active = "E_FireSpirit_1" }, { name = "노랑", color = Color3.fromRGB(240, 210, 90), active = "E_FireSpirit_2" } },
	},
	WindSpirit = {
		name = "바람의 정령", grade = 3, monster = "WindSpirit",
		stats = { ["민첩성"] = 120, ["도약력"] = 80, ["바람 감응도"] = 40, ["시야"] = 70, ["유연성"] = 40 },
		passive = { name = "바람결", desc = "받는 투사체 피해 −8%", fx = { rangedTakenRed = 0.08 } },
		colors = { { name = "초록", color = C.green, active = "E_WindSpirit_1" }, { name = "하양", color = C.white, active = "E_WindSpirit_2" } },
	},
}

-- 스탯 이름 → id 로 바꿔 두기
for id, e in Essences.list do
	e.id = id
	local byId = {}
	for name, v in e.stats do
		local sid = Stats.byName[name]
		assert(sid, "정수 " .. id .. " 의 모르는 스탯: " .. name)
		byId[sid] = v
	end
	e.statIds = byId
end

-- 몬스터 id → 정수 id
Essences.byMonster = {}
for id, e in Essences.list do
	if e.monster then
		Essences.byMonster[e.monster] = id
	end
	for _, m in e.monsters or {} do
		Essences.byMonster[m] = id
	end
end

-- 흡수한 정수 하나(id, color)가 주는 액티브 id 목록
function Essences.activesOf(essenceId: string, color: number?): { string }
	local e = Essences.list[essenceId]
	if not e then
		return {}
	end
	if e.rainbow and e.actives then
		return e.actives
	end
	local c = e.colors[color or 1] or e.colors[1]
	return if c then { c.active } else {}
end

function Essences.getActive(activeId: string)
	return Essences.actives[activeId]
end

-- 스탯 예산 점검용(희귀 1 = 2.5)
function Essences.budgetUsed(essenceId: string): number
	local e = Essences.list[essenceId]
	local sum = 0
	for sid, v in e.statIds do
		local s = Stats.list[sid]
		sum += math.abs(v) * (if s.rare then 2.5 else 1)
	end
	return sum
end

return Essences
