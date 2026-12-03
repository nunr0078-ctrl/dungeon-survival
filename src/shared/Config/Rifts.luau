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
local Rifts = {}

Rifts.SLOTS = { Vector3.new(12500, 0, 6000), Vector3.new(12500, 0, 9000), Vector3.new(12500, 0, 12000) } -- 균열 인스턴스 자리(빈 곳 → 끝난 곳 순)
Rifts.SLOT_BOX = { hx = 220, z0 = -60, z1 = 900 } -- 슬롯 하나가 차지하는 칸(입구 = 슬롯 원점, 안쪽 = +Z)
Rifts.CORRIDOR = { w = 18, l = 26 }
Rifts.LOOT = { essence = 3, manastone = 1.5 }
Rifts.GUARDIAN_BONUS = { default = 3, deep = 5, deepFrom = 8 } -- 원작: 수호자 +3, 8층 이상 +5
Rifts.BONUS_PER_POINT = 0.05 -- 설계: 1점 = 다음 레벨까지 경험치의 5%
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
			{ name = "둥지 언덕", w = 84, l = 90, deco = "nest", packs = { { Wyvern = { 2, 2 }, Inmyeonjo = { 2, 3 } } } },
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
Rifts.BY_FLOOR = { [8] = { "KALHEUM", "REDDRAGON", "NECROPOLIS", "KINGSNEST", "FROSTLORD" }, [9] = { "HELLCASTLE" } }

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
