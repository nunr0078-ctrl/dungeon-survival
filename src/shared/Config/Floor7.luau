-- 7층 설정: 암흑대륙 + 아이스록 (12-03, 형태만 — 지형·효과·부품은 나중에 다시 만든다)
--
-- 원작 근거 (나무위키 설정/미궁·몬스터, 겜바바 아카이브 몬스터 도감)
--   암흑대륙 — 모든 해안선이 절벽, 2층처럼 필드가 여럿(7층 75일)
--   · 원귀의 협곡: 진입 장벽. 석유가 뒤덮인 듯 검게 물든 바다, 암흑대륙에 들어서려면 반드시 지나는 길.
--     [필드 효과 - 원귀의 협곡] 모든 치유·재생 비활성, 신성력 봉인. 초반부엔 불길하고 음울한 안개, 협곡에 들어서면 한층 짙어진다.
--     몬스터: 7등급 데드번·협곡 망령 / 6등급 데드아이·티쓰 스켈레톤·고스티즈 / 5등급 말더 엘펀트 / 미정 절벽귀·스켈레톤 머메이드 퀸
--   · 아리베오나 강어귀: 폭포가 쏟아지는 호수, 이어진 강을 따라가면 용의 산맥에 가장 빨리 닿는다. 몇 없는 안전지대
--   · 판텔리온 유적지: 강어귀 서쪽. 들어서면 잠들어 있던 몬스터들이 침입자를 감지하고 뛰쳐나온다.
--     기계 타입: 강철 몸의 개조형 야수들, 거대한 마공학 골렘, 드론처럼 날아다니는 기계형 비행 몬스터(6~3등급), 6등급 기가울프,
--     기계 마물 사이에 섞인 도펠르(이종족을 빼닮은 마물)
--   · 용의 산맥: 암흑대륙의 중심부. 3등급 벨라리오스(7층 클랜 수십 명이 잡는다)
--   · 회색 벌판: 용의 산맥과 용의 심처 사이. 가뭄철 논밭처럼 벌어진 틈새에서 몬스터가 기어오른다(웨이브).
--     6등급 공허 개미·헬구움 / 5등급 마이눔·잠베트 / 4등급 놋쇠 처형자(민첩)·다크 크리스탈·카르파 / 3등급 바이테리온(희귀)
--   · 용의 심처: 후반부, 대륙 최북부. 거대한 척추뼈, 두개골·뼛조각 평야, 빛조차 없다. 8층 포탈
--   아이스록 — 6층 극동부 그랜드록을 넘어 닿는다
--   · [필드 효과 - 아이스록] 냉기 내성 −100, [얼어붙은 세계] 공간 관련 아이템 비활성. 대부분 고위 몬스터
--     평야: 6등급 얼어붙은 영혼 / 미정 서리불꽃 거북 / 4등급 오염된 눈의 정령·리치
--   · 얼음 동굴: 중반부, 대륙 중심 산맥 아래로 이어진 미로형 동굴. 5등급 프로즌 웹터·서리불꽃 고블린 / 4등급 녹지 않는 고치
--   · 빙하의 눈: 후반부, 얼음 동굴 깊숙이 감춰진 거대한 싱크홀. 원기둥 구조, 외벽 샛길을 나선 계단처럼 돌아 내려간다.
--     자연 재생이 거꾸로 적용, 몬스터 90%가 날 수 있다(원거리 딜러), 다른 계층에서도 잡히는 몬스터들, 청염조. 마지막 관문
--
-- 설계(12-03 확정 범위: 암흑대륙 핵심 6곳 + 아이스록 3곳, 3등급은 벨라리오스·바이테리온만 레이드 보스)
--   · 데드우드·아이언폴즈·패자의 안식처는 뺌(원작 정보 없음). 계층군주 데드레드는 넣지 않음(10층 오리지널 군주)
--   · 12-03 저녁 추가(본인 요청 「7층 3등급·불멸의 땅」):
--     불멸의 땅(원작: 7층 암흑대륙 필드, 3등급 바이욘이 나온다, [필드 효과] [불멸의 속삭임] 죽으면 언데드로 되살아나 팀킬 /
--       [기회박탈] '카운트 다운' 제거 + 모든 치유·회복이 반대로) → 설계: 쓰러짐(15초 부활 대기) 없이 바로 사망, 그 자리에 「되살아난 탐험가」,
--       자연 재생·회복이 체력을 깎는다. 자리는 강어귀 동쪽(설계)
--     3등급 레이드(7층의 3등급은 근처 인원수만큼 체력): 용의 심처 본 드래고니안(원작 7층), 아이스록 평야 스톤윈터·프로스트 가디언·빙하 거인,
--       얼음 동굴 메르안(원작: 아이스록에서만) — 모습·패턴 설계. 벨라리오스 패턴은 원작 정수 스킬로 바로잡음(Monsters.luau)
--     빙하의 마법사 카리아데아(엘더 리치)는 원작 소환 조건(폐쇄 5~10일 전 빙하의 눈에서 1등급 시공 마법)이 우리 게임에 없어 뺌
--   · 맵 배치·크기, 회색 벌판 웨이브 구성·주기, 빙하의 눈 바닥의 8층 포탈, 3등급 레이드(근처 인원수만큼 체력),
--     이름만 있거나 미정인 몬스터의 모습·등급·패턴·수치, 판텔리온 기계 몬스터 이름(철익·마공학 골렘)

local Floor7 = {}

Floor7.NAME = "암흑대륙"
Floor7.ICE_NAME = "아이스록"

---------------------------------------------------------------- 암흑대륙 (남 → 북 = +Z → −Z)
Floor7.DARK = Vector3.new(-9000, 0, -9500)
Floor7.DARK_BOX = { x0 = -720, x1 = 420, z0 = -1120, z1 = 1180 }

-- 필드: c = 중심(DARK 기준), r = 반지름(원) 또는 hx·hz(사각)
Floor7.FIELDS = {
	CANYON = { name = "원귀의 협곡", c = Vector3.new(0, 0, 720), hx = 200, hz = 330 },
	ESTUARY = { name = "아리베오나 강어귀", c = Vector3.new(0, 0, 300), r = 150, safe = true },
	PANTELION = { name = "판텔리온 유적지", c = Vector3.new(-430, 0, 300), r = 180 },
	DRAGON = { name = "용의 산맥", c = Vector3.new(0, 0, -110), r = 220 },
	GREY = { name = "회색 벌판", c = Vector3.new(0, 0, -540), hx = 270, hz = 190 },
	NEST = { name = "용의 심처", c = Vector3.new(0, 0, -920), r = 190 },
	IMMORTAL = { name = "불멸의 땅", c = Vector3.new(290, 0, 300), r = 110 }, -- 강어귀 동쪽(설계 자리)
}
Floor7.DARK_ORDER = { "IMMORTAL", "NEST", "GREY", "DRAGON", "PANTELION", "ESTUARY", "CANYON" } -- 겹칠 때 먼저 보는 순서

-- 3등급 레이드 보스 자리(필드 중심 기준, 설계). respawn = 쓰러진 뒤 다시(초)
Floor7.RAIDS = {
	{ id = "UndyingBayon", region = "DARK", field = "IMMORTAL", at = Vector3.new(30, 0, -20) },
	{ id = "BoneDragonianLord", region = "DARK", field = "NEST", at = Vector3.new(0, 0, 40) },
	{ id = "StoneWinter", region = "ICE", field = "PLAIN", at = Vector3.new(-150, 0, 120) },
	{ id = "FrostGuardian", region = "ICE", field = "PLAIN", at = Vector3.new(160, 0, 80) },
	{ id = "GlacierGiant", region = "ICE", field = "PLAIN", at = Vector3.new(0, 0, -130) },
	{ id = "Meran", region = "ICE", field = "CAVE", at = Vector3.new(0, 0, 0) },
}
Floor7.RAID_RESPAWN = 900
Floor7.IMMORTAL_PACKS = { { RisenExplorer = { 1, 1 } }, { Deadburn = { 1, 2 } } } -- 바이욘 말고는 정보 없음 → 앞선 탐험가들의 시체가 일어난 것(설계)
Floor7.IMMORTAL_SPOTS = 2 -- 12-10: 4 → 2
Floor7.IMMORTAL_DRAIN = 0.004 -- [기회박탈] 회복 역적용: 초당 최대 체력 비율 + 자연 재생력만큼 깎인다(설계)

-- 원귀의 협곡: 검은 바다 해안 → 굽이치는 협곡 → 강어귀
Floor7.CANYON_PATH = {
	Vector3.new(0, 0, 1010), Vector3.new(-70, 0, 900), Vector3.new(40, 0, 790), Vector3.new(-40, 0, 680),
	Vector3.new(50, 0, 570), Vector3.new(0, 0, 450),
}
Floor7.CANYON_W = 46 -- 협곡 바닥 폭
Floor7.CLIFF_H = 70
Floor7.BLACK_SEA_Z = 1060 -- 이보다 남쪽은 검은 바다

-- 12-10 사용자: 7층도 1/3 수준으로(자리 수 절반쯤 + 무리 크기 줄임), 리젠 90 → 50초
Floor7.CANYON_PACKS = {
	{ Deadburn = { 1, 2 } },
	{ CanyonWraith = { 1, 2 } },
	{ DeadEye = { 1, 1 }, ToothSkeleton = { 1, 1 } },
	{ Ghosties = { 2, 2 } },
	{ CliffGhoul = { 3, 3 } }, -- 절벽에서 셋이 함께 덮친다(설계)
	{ MalderElephant = { 1, 1 }, Deadburn = { 0, 1 } },
}
Floor7.CANYON_SPOTS = 5
Floor7.MERMAID_QUEEN = "SkeletonMermaidQueen" -- 검은 바다 기슭(설계)

Floor7.PANTELION_PACKS = {
	{ GigaWolf = { 1, 2 } },
	{ IronWing = { 1, 2 } },
	{ Doppelr = { 1, 2 } },
	{ ArcaneGolem = { 1, 1 }, GigaWolf = { 0, 1 } },
	{ Doppelr = { 1, 1 }, IronWing = { 1, 1 } },
}
Floor7.PANTELION_SPOTS = 5

-- 회색 벌판 웨이브(원작: 틈새에서 기어오른다 / 6·5·4등급 웨이브 몬스터, 바이테리온은 가끔) — 구성·주기는 설계
Floor7.GREY_WAVES = {
	{ VoidAnt = 4, Helgum = 2 },
	{ Mainum = 2, Zambet = 3, VoidAnt = 2 },
	{ BrassExecutioner = 1, DarkCrystal = 1, Karpa = 1, Zambet = 2 },
}
Floor7.GREY_CRACKS = 9
Floor7.GREY_NEXT = 40 -- 남은 수가 이 이하이거나…
Floor7.GREY_NEXT_LEFT = 2
Floor7.GREY_REST = 120 -- 세 웨이브가 끝나면 쉬는 시간
Floor7.GREY_RARE = { id = "Byterion", chance = 0.12 } -- 세 번째 웨이브 뒤 희귀 출현(3등급 레이드)

Floor7.BELARIOS = { id = "Belarios", respawn = 900 }

-- 레이드(3등급, 12-03 확정): 근처(이 거리 안) 인원수만큼 체력이 늘어난다
Floor7.RAID_RADIUS = 110

Floor7.RESPAWN = 50

---------------------------------------------------------------- 아이스록
Floor7.ICE = Vector3.new(0, 0, -11000)
Floor7.ICE_BOX = { x0 = -460, x1 = 460, z0 = -680, z1 = 700 }
Floor7.ICE_FIELDS = {
	PLAIN = { name = "아이스록", c = Vector3.new(0, 0, 300), r = 300 },
	CAVE = { name = "얼음 동굴", c = Vector3.new(0, 0, -110), hx = 150, hz = 150 },
	EYE = { name = "빙하의 눈", c = Vector3.new(0, 0, -470), r = 150 },
}
Floor7.ICE_ORDER = { "EYE", "CAVE", "PLAIN" }
Floor7.CAVE_GRID = { cols = 9, rows = 9, cell = 30, wallH = 18 }
Floor7.EYE_SHAPE = { r = 110, depth = 130, turns = 2.4, rampW = 16 }
Floor7.FROST_RES = -100 -- [필드 효과 - 아이스록] 냉기 내성 −100(원작)

Floor7.PLAIN_PACKS = {
	{ FrozenSoul = { 1, 2 } },
	{ FrostfireTurtle = { 1, 1 } },
	{ TaintedSnowSpirit = { 1, 1 }, FrozenSoul = { 0, 1 } },
	{ Lich = { 1, 1 }, FrozenSoul = { 0, 1 } },
}
Floor7.PLAIN_SPOTS = 5
Floor7.CAVE_PACKS = {
	{ FrozenWebter = { 1, 1 } },
	{ FrostfireGoblin = { 1, 2 } },
	{ UnmeltingCocoon = { 1, 1 } },
	{ FrozenWebter = { 1, 1 }, FrostfireGoblin = { 0, 1 } },
}
Floor7.CAVE_SPOTS = 5
-- 빙하의 눈: 열에 아홉은 나는 몬스터(원작), 다른 계층에서도 잡히는 것들
Floor7.EYE_PACKS = {
	{ BlueFlameBird = { 1, 1 } },
	{ IronFalcon = { 1, 2 } },
	{ Krungbi = { 2, 2 } },
	{ BlueFlameBird = { 1, 1 }, IronFalcon = { 0, 1 } },
	{ FrozenSoul = { 1, 1 } },
}
Floor7.EYE_SPOTS = 5
-- 빙하의 눈 [자연 재생 역적용]: 자연 재생·전투 밖 회복 대신 그만큼 깎인다(설계: 초당 최대 체력 0.6% + 자연 재생력)
Floor7.EYE_DRAIN = 0.006

---------------------------------------------------------------- 조명(내 화면)
local function L(amb, out, br, fogc, fs, fe, exp)
	return {
		Ambient = amb, OutdoorAmbient = out, Brightness = br, ClockTime = 0,
		FogColor = fogc, FogStart = fs, FogEnd = fe,
		EnvironmentDiffuseScale = 0.1, EnvironmentSpecularScale = 0, ExposureCompensation = exp or 0,
	}
end
Floor7.LIGHTING = {
	DEFAULT = L(Color3.fromRGB(44, 42, 52), Color3.fromRGB(50, 48, 60), 0.3, Color3.fromRGB(14, 12, 18), 60, 420),
	CANYON = L(Color3.fromRGB(40, 40, 48), Color3.fromRGB(46, 46, 56), 0.2, Color3.fromRGB(24, 24, 30), 10, 150), -- 짙은 안개(원작)
	ESTUARY = L(Color3.fromRGB(60, 70, 84), Color3.fromRGB(70, 82, 98), 0.5, Color3.fromRGB(20, 26, 34), 80, 520),
	PANTELION = L(Color3.fromRGB(56, 54, 60), Color3.fromRGB(62, 60, 68), 0.35, Color3.fromRGB(20, 18, 24), 60, 380),
	DRAGON = L(Color3.fromRGB(58, 40, 40), Color3.fromRGB(66, 44, 44), 0.35, Color3.fromRGB(26, 12, 12), 70, 460),
	GREY = L(Color3.fromRGB(80, 80, 82), Color3.fromRGB(90, 90, 92), 0.45, Color3.fromRGB(60, 60, 62), 40, 360),
	NEST = L(Color3.fromRGB(6, 6, 8), Color3.fromRGB(6, 6, 8), 0, Color3.fromRGB(0, 0, 0), 10, 90), -- 빛조차 없다(원작)
	IMMORTAL = L(Color3.fromRGB(40, 54, 46), Color3.fromRGB(46, 60, 50), 0.25, Color3.fromRGB(18, 26, 20), 20, 220), -- 불멸의 땅(설계 색)
	PLAIN = L(Color3.fromRGB(170, 186, 204), Color3.fromRGB(180, 196, 214), 1.2, Color3.fromRGB(200, 214, 228), 40, 420, 0.2),
	CAVE = L(Color3.fromRGB(60, 84, 110), Color3.fromRGB(60, 84, 110), 0.2, Color3.fromRGB(14, 26, 40), 30, 200),
	EYE = L(Color3.fromRGB(80, 104, 130), Color3.fromRGB(80, 104, 130), 0.4, Color3.fromRGB(24, 40, 60), 40, 320),
}

---------------------------------------------------------------- 판정
local function inBox(pos: Vector3, O: Vector3, B): boolean
	local x, z = pos.X - O.X, pos.Z - O.Z
	return x > B.x0 and x < B.x1 and z > B.z0 and z < B.z1 and pos.Y > O.Y - 200 and pos.Y < O.Y + 300
end

-- "DARK" · "ICE" · nil
function Floor7.regionAt(pos: Vector3): string?
	if inBox(pos, Floor7.DARK, Floor7.DARK_BOX) then
		return "DARK"
	elseif inBox(pos, Floor7.ICE, Floor7.ICE_BOX) then
		return "ICE"
	end
	return nil
end

function Floor7.contains(pos: Vector3): boolean
	return Floor7.regionAt(pos) ~= nil
end

local function inField(pos: Vector3, O: Vector3, f): boolean
	local d = pos - (O + f.c)
	if f.r then
		return Vector3.new(d.X, 0, d.Z).Magnitude <= f.r
	end
	return math.abs(d.X) <= f.hx and math.abs(d.Z) <= f.hz
end

-- 이 자리의 필드 id(없으면 지역 기본값)
function Floor7.fieldAt(pos: Vector3): string?
	local region = Floor7.regionAt(pos)
	if region == "DARK" then
		for _, id in Floor7.DARK_ORDER do
			if inField(pos, Floor7.DARK, Floor7.FIELDS[id]) then
				return id
			end
		end
		return "DARK"
	elseif region == "ICE" then
		for _, id in Floor7.ICE_ORDER do
			if inField(pos, Floor7.ICE, Floor7.ICE_FIELDS[id]) then
				return id
			end
		end
		return "PLAIN"
	end
	return nil
end

function Floor7.isIce(field: string?): boolean
	return field ~= nil and Floor7.ICE_FIELDS[field] ~= nil
end

function Floor7.fieldName(field: string?): string
	if not field then
		return Floor7.NAME
	end
	local f = Floor7.FIELDS[field] or Floor7.ICE_FIELDS[field]
	return if f then f.name else Floor7.NAME
end

-- 진행 띠 이름: 「암흑대륙 · 원귀의 협곡」 / 「아이스록 · 얼음 동굴」
function Floor7.runName(field: string?): string
	if Floor7.isIce(field) then
		return if field == "PLAIN" then Floor7.ICE_NAME else Floor7.ICE_NAME .. " · " .. Floor7.fieldName(field)
	end
	if field == "DARK" or not field then
		return Floor7.NAME
	end
	return Floor7.NAME .. " · " .. Floor7.fieldName(field)
end

return Floor7
