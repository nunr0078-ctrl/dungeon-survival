-- 6층 대해 설정 (12-03, 형태만 — 지형·효과·부품은 나중에 다시 만든다)
--
-- 원작 근거 (나무위키 설정/미궁·몬스터)
--   · 푸른 하늘과 내리쬐는 태양, 소금 냄새와 파도 소리. 입장하자마자 보이는 드넓은 백색 모래사장, 에메랄드빛 바다(진짜 하늘이 있는 층)
--   · 드넓은 바다를 항해하며 섬들을 지나 7층으로 향한다. 무풍지대·빙해 등 악조건 → 배. 무풍지대는 마석 추진 장치로 노 없이 돌파
--   · 시작의 섬 라이미아: 5층에서 어느 경로든 처음 도착하는 섬. 3단계 금속 경도의 가벼운 특수 나무 → 여기서 배를 만든다
--   · 파루네 섬: 시작의 섬과 가장 가까운 섬, 예상보다 훨씬 크다. 8등급 이하 활공 곤충형 몬스터(크룽비)가 대량 → 인기 사냥터.
--     해안가로 7등급 이상 바다 괴수가 몰려오고 내륙에서 막아야 한다(웨이브). 바닷길은 파도로 막혀 섬을 탈출할 수 없다.
--     섬을 배회하는 몬스터는 세 번째 웨이브에서 못 잡은 잡몹. 첫 웨이브 중간보스 세이렌 여왕, 두 번째 구아노 씨 서펜트(4등급)
--     몬스터: 8등급 크룽비 · 7등급 라네무트 전사·소라고동뿔(원거리 독액)·가르벨(처치 시 세 번까지 증식) · 5등급 세이렌 · 4등급 세이렌 여왕·구아노 씨 서펜트·엘프로트
--     10~14인 모드에서만 네 번째 웨이브와 최종 보스(3등급 스톰거쉬)
--     → 12-03 저녁 설계: 파티는 4인까지라 인원 대신 「세 웨이브를 다 막으면 1분 동안 파도의 비석에 '폭풍에 맞서기'」로 네 번째 웨이브를 연다
--       스톰거쉬(3등급 레이드, 근처 인원수만큼 체력) 스킬: [폭풍의 눈]·[용맥]·[소용돌이]·[폭군의 포효]·[폭풍의 혈족]·
--       [기우제](체력 70%)·[폭풍부름](40%)·[폭풍의 제사장](10%, 게이지가 찰 때까지 무적 → 방어 대폭·주변 광역) — 이름·효과 원작, 수치 설계
--
-- 설계(12-03 확정 범위: 라이미아 · 파루네 · 7층 출구, 배는 부두에서 출항 → 섬 고르기, 4등급 중간보스만):
--   섬 자리·크기, 항해 시간, 무풍지대 마석 수, 웨이브 시작 방식(파도의 비석)·구성·수치, 세 번째 웨이브 중간보스 엘프로트, 7층 출구 섬
local Floor6 = {}

Floor6.NAME = "대해"
Floor6.ORIGIN = Vector3.new(6000, 0, -7000) -- 바다 수면 중심
Floor6.SEA_HALF = 1300
Floor6.SEA_Y = 0 -- 수면 높이(섬 땅은 그 위)

-- 섬(원작 이름) — pos 는 ORIGIN 기준, r = 반지름
Floor6.ISLANDS = {
	RAIMIA = { name = "시작의 섬 라이미아", pos = Vector3.new(0, 0, 400), r = 150 },
	PARUNE = { name = "파루네 섬", pos = Vector3.new(-380, 0, -150), r = 240 },
	GATE = { name = "항로의 끝", pos = Vector3.new(700, 0, -900), r = 90 }, -- 7층으로 가는 항로 끝(설계)
	GRANDROCK = { name = "그랜드록", pos = Vector3.new(980, 0, 320), r = 150, rocky = true }, -- 극동부 해역, 바위섬·화산섬·암초(원작)
	SKULL = { name = "해골섬", pos = Vector3.new(1120, 0, 780), r = 90, rocky = true, skull = true }, -- 그랜드록 지역 섬 중 하나(원작), 자리는 설계
}
-- 항해(부두에서 출항 → 섬 고르기): 걸리는 시간(초)
Floor6.SAIL = {
	RAIMIA = { PARUNE = 8, GATE = 20, GRANDROCK = 14, SKULL = 18 },
	PARUNE = { RAIMIA = 8, GATE = 18, GRANDROCK = 20, SKULL = 24 },
	GATE = { RAIMIA = 20, PARUNE = 18, GRANDROCK = 16, SKULL = 18 },
	GRANDROCK = { RAIMIA = 14, PARUNE = 20, GATE = 16, SKULL = 8 },
	SKULL = { RAIMIA = 18, PARUNE = 24, GATE = 18, GRANDROCK = 8 },
}
Floor6.CALM_STONES = 5 -- 무풍지대(원작): 마석 추진 장치. 7층 항로는 무풍지대 — 마석을 내면 빨리, 없으면 노를 저어 3배
-- 12-05 마석 등급제: 연료라서 등급 상관없이 아무 마석 5개(낮은 등급부터 빠짐)
Floor6.CALM_SLOW = 3

-- 파루네 섬 배회 무리(원작: 크룽비 대량 + 세 번째 웨이브에서 못 잡은 잡몹)
-- 12-10 사용자: 1/3 수준으로(자리 12 → 6, 무리 크기 줄임), 리젠 60 → 35초
Floor6.PACKS = {
	{ Krungbi = { 2, 3 } },
	{ Krungbi = { 2, 2 } },
	{ Krungbi = { 1, 2 }, LanemutWarrior = { 1, 1 } },
	{ ConchHorn = { 1, 1 }, Krungbi = { 1, 1 } },
	{ Garbel = { 1, 1 }, Krungbi = { 1, 1 } },
	{ Stirep = { 2, 3 } }, -- 9등급 스터렙(원작)
}
Floor6.PACK_SPOTS = 6
Floor6.RESPAWN = 35

-- 웨이브(원작: 해안에서 바다 괴수가 몰려온다, 웨이브마다 중간보스). 구성·수는 설계
Floor6.WAVES = {
	{ mobs = { LanemutWarrior = 5, ConchHorn = 3, Siren = 1 }, boss = "SirenQueen" },
	{ mobs = { LanemutWarrior = 5, Garbel = 3, Siren = 2 }, boss = "GuanoSerpent" },
	{ mobs = { LanemutWarrior = 6, ConchHorn = 3, Garbel = 2, Siren = 2 }, boss = "Elfrot" },
}
Floor6.STORM_WAVE = { mobs = { LanemutWarrior = 4, Siren = 2, Garbel = 2 }, boss = "Stormgush", window = 60 } -- 네 번째 웨이브(설계)
Floor6.WAVE_GAP = 8 -- 웨이브 사이 숨 돌리기
Floor6.WAVE_COOLDOWN = 600 -- 끝난 뒤 다시 시작할 수 있을 때까지

-- 히든 필드 아틀란테(원작: 「지저섬」이라고도 함)
--   · 극동부 해역 그랜드록: 미궁이 열릴 때마다 붉은 바위섬 셋이 랜덤으로 생기고, 셋 모두 해금 이벤트를 끝내야 숨겨진 지저섬이 드러난다
--   · 잠수해 2시간쯤 가면 물에 잠겨 부식된 유적지 — 들어서면 기둥들이 빛을 뿜어 주변을 비춘다, 중심부 거대한 사원(피라미드),
--     꼭대기 좁은 방에 포탈 → 「아틀란테」 입장
--   · [필드 효과 - 아틀란테] → [과호흡]: 물의 영향을 받지 않는 대신 모든 자원 소모량 2배 / [도전자]: 전투가 벌어지면 도주할 수 없다(발밑에 붉은 오오라)
--   · 중심부는 수십 층 빌딩만 한 기둥이 원형을 이룬 광활한 공터, 가운데 거대한 푸른 알 — 목격하면 업적(영혼력 +10)
--   · 기둥 안에 들어가면 거대한 소용돌이가 돌아갈 길을 막는다. 알에 다가서면 심해 거인(3등급)
-- 설계(12-03): 해금 이벤트 = 붉은 바위섬의 봉인을 깨면 해저 수호병 무리 → 다 잡으면 해금 / 2시간 잠수는 「잠수」 한 번으로 줄임 /
--   [도전자] = 싸우는 동안 처음 자리에서 40 밖으로 못 감
--   12-03 저녁: 알에 다가서면 심해 거인(3등급 레이드) — 살아 있는 동안 소용돌이가 길을 막는다. 거인을 따라다니는 「거인의 심장」이 약점
--   ([생명의 근원]: 체력 60%·30%에서 심장의 생명력으로 회복, 그동안 심장 방어도가 낮아진다 → 심장을 부수면 회복 못 하고 받는 피해 +50%)
--   [칼날 급류]: 대상 쪽으로 물길 다섯 줄. 나가쿨로스(원작 이름만)·리우모비딕(4등급, 이름만)은 사원 앞·바깥 고리에(설계)
Floor6.DEEP = {
	ROCKS = 3, ROCK_R = 34, ROCK_SPREAD = { 200, 300 }, -- 그랜드록 둘레 붉은 바위섬
	RUINS = Vector3.new(9500, 0, -7700), -- 물에 잠긴 유적지
	ATLANTE = Vector3.new(9500, 0, -6700), -- 아틀란테 중심(푸른 알)
	ATLANTE_R = 280,
	RING_R = 70, -- 거대한 기둥 원
	EGG_SEE = 95, -- 이만큼 다가가면 「목격」
	CHALLENGER_LEASH = 40,
	WHIRL_TIME = 20,
	BREATH_COST = 2, -- [과호흡] 모든 자원 소모량 2배(원작)
	PACKS = { -- 12-10: 1/3 수준으로
		{ SeabedGuard = { 1, 2 } },
		{ Rabitor = { 1, 1 } },
		{ SeabedGuard = { 1, 1 }, Rabitor = { 0, 1 } },
	},
	PACK_SPOTS = 4,
	TOWERS = 4, -- 해신석(움직이지 못하는 타워형)
	GIANT_AT = Vector3.new(0, 3, -22), -- 알 앞(아틀란테 중심 기준)
	GIANT_CALL = 60, -- 알에서 이만큼 안이면 심해 거인이 깨어난다
	NAGA_AT = Vector3.new(-120, 3, 90),
	MOBY_AT = Vector3.new(150, 3, -120),
	RESPAWN = 70,
	BOSS_RESPAWN = 600,
	LIGHTING = {
		Ambient = Color3.fromRGB(40, 70, 100), OutdoorAmbient = Color3.fromRGB(40, 70, 100), Brightness = 0.2, ClockTime = 0,
		FogColor = Color3.fromRGB(10, 40, 70), FogStart = 30, FogEnd = 260,
		EnvironmentDiffuseScale = 0, EnvironmentSpecularScale = 0, ExposureCompensation = 0.3,
	},
}

-- 해골섬 카타코마 → 히든 필드 「종말의 기억」 (12-03 밤, 형태만)
-- 원작 근거 (나무위키 설정/미궁·몬스터·정수, 겜바바 아카이브 몬스터 도감)
--   · 해골섬: 극동부 그랜드록 지역 섬 중 하나, 6층의 히든 피스. 해골섬의 보스를 잡고 10층에 닿으면 특수한 이벤트가 있다
--   · 해골왕: 해골섬(카타코마) 동굴 보스방의 우두머리, 3등급 불사종·상위 변이종. 생명력 = 영혼 구슬(영혼 축적량),
--     80·60·40·20%마다 페이즈 — 광역 저주·잡몹 소환·즉사기·[영혼 흡수](무적 회복기), 마지막에 광폭기 [영원한 해방]
--   · 종말의 기억: 카타코마에서 히든 보스를 「모든 저주를 뒤집어쓴 자」가 처치하고 한 통로의 끝에 가면 열리는 포탈로 들어간다
--     [필드 효과] 화염 지속 데미지 + [시한부](24시간이 지나면 사망). 나가면 초기화되지만 다시 들어갈 수 없다.
--     몬스터를 (왜곡 마법을 걸고) 잡으면 시한부 시간을 되돌리는 아이템. 온 섬이 불타고 대지에 용암이 흐른다. 배를 타고 나갈 수 있다
--   · 아르타 섬: 카타코마에서 가장 가까운 섬, 제단에 피를 바치면 포탈 → 아르타 비밀기지. 고대어로 아르타와 대화해 퀘스트 →
--     1등급 스닉투라 레이드(영혼력이 거의 봉인되는 필드 효과 — 스닉투라는 2등급 최상위권 난이도, 탐험가도 영혼력 봉인, 야차룰)
--   · 스닉투라를 잡으면 아르타가 「짐승」 사냥을 청한다 → 섬으로 돌아가 몬스터를 잡을수록 섬 중앙 짐승의 권능이 약해진다.
--     짐승: 무등급 특수 보스(경험치·마석 없음), 섬 중심부로 가면 나타난다, 정수는 빙결검사 육성법의 핵심 정수.
--     아르타 가문이 신기와 대지의 핵으로 봉인해 온 존재, [최후의 날]을 일으킨다. 종말섬 잡몹: 광신도 수문장·섬뜩한 기억·매료꽃·거울 사냥개
-- 설계(12-03 밤 확정 범위)
--   · 해골섬 자리·카타코마 모양(십자 회랑 넷 + 보스방), 해골왕 수치·패턴 타이밍, 재출현 30분(원작: 미궁 7회마다)
--   · 저주 넷(쇠약 공격 −15% · 둔화 이동 −15% · 취약 받는 피해 +15% · 고갈 소모 1.5배, 10분) — 해골왕 [광역 저주]가 무작위로 걸고,
--     회랑 끝 「저주받은 관」에서 스스로 뒤집어쓸 수 있다. 해골왕이 쓰러질 때 근처에 넷을 다 지닌 사람이 있으면 정해진 한 회랑 끝에 포탈(90초)
--   · [시한부] 24시간 → 12분(한 판 1시간에 맞춤), 화염 지속 피해 초당 최대 체력 0.3%, 잡몹이 15%로 「되돌린 시간」(시한부 초기화)을 떨군다,
--     한 판에 한 번만 들어갈 수 있다. 섬 넷(도착한 불타는 카타코마 섬·아르타 섬·중앙 섬·잿불 섬)과 배, 용암 바다
--   · [영혼 봉인] = 영혼력 최대치·재생 5%, 아르타 대화는 짧은 글, 스닉투라 수치는 2등급 보스 기준표, 짐승 권능 = 잡몹 처치 비율
--     (남은 권능만큼 받는 피해 −60%·공격력 +150%), 짐승의 [최후의 날] = 운석·벼락이 섬에 쏟아지며 잡몹도 쓸어버린다
--   · 잡몹 등급·모습·패턴, 짐승·해골왕·잡몹 정수(원작에 수치 없음). 기계 괴수 아르타(9층 계층군주급, 원작 주인공도 건너뜀)는 뺌
Floor6.DOOM = {
	CATA = Vector3.new(9500, 0, -9300), -- 카타코마(지하 묘지) 보스방 중심
	HALL = 40, -- 보스방 반 너비
	ARM = 80, -- 회랑 길이(보스방 가장자리에서)
	ARM_W = 16,
	CURSE_TIME = 600,
	CURSES = {
		WEAK = { name = "쇠약의 저주", note = "쇠약 · 공격력 −15%" },
		SLOW = { name = "둔화의 저주", note = "둔화 · 이동 속도 −15%" },
		FRAIL = { name = "취약의 저주", note = "취약 · 받는 피해 +15%" },
		DRAIN = { name = "고갈의 저주", note = "고갈 · 소모 1.5배" },
	},
	CURSE_ORDER = { "WEAK", "SLOW", "FRAIL", "DRAIN" },
	KING_RESPAWN = 1800,
	PORTAL_TIME = 90,
	CATA_PACKS = { { ToothSkeleton = { 1, 2 } }, { DeadEye = { 1, 1 }, ToothSkeleton = { 0, 1 } }, { Ghosties = { 1, 2 } } }, -- 12-10: 줄임
	-- 종말의 기억(섬은 CENTER 기준)
	SEA = Vector3.new(12000, 0, -7000), SEA_HALF = 520,
	ISLES = {
		ARRIVE = { name = "불타는 카타코마 섬", pos = Vector3.new(-330, 0, 300), r = 70 },
		ARTA = { name = "아르타 섬", pos = Vector3.new(-150, 0, -40), r = 50 },
		CENTER = { name = "중앙 섬", pos = Vector3.new(180, 0, -120), r = 120 },
		ASH = { name = "잿불 섬", pos = Vector3.new(260, 0, 280), r = 80 },
	},
	BASE = Vector3.new(13000, 0, -7000), BASE_R = 60, -- 아르타 비밀기지
	DOOM_TIME = 720, -- [시한부](설계: 원작 24시간)
	BURN = 0.003, -- 화염 지속 피해(초당 최대 체력 비율)
	REWIND_CHANCE = 0.15,
	SOUL_SEAL = 0.05, -- [영혼 봉인]: 영혼력 최대치·재생 5%
	BLOOD = 0.3, -- 제단에 바치는 피(최대 체력 비율)
	PACKS = { { DoomZealot = { 1, 1 } }, { DoomMemory = { 1, 2 } }, { CharmFlower = { 1, 1 }, MirrorHound = { 0, 1 } }, { MirrorHound = { 1, 2 } } }, -- 12-10: 줄임
	PACK_SPOTS = { ARRIVE = 1, ARTA = 1, CENTER = 2, ASH = 2 },
	PACK_RESPAWN = 100,
	BOSS_RESPAWN = 900,
	BEAST_CALL = 45, -- 중앙 섬 한가운데에서 이만큼 안이면 짐승이 나타난다
	LIGHTING = {
		Ambient = Color3.fromRGB(120, 60, 40), OutdoorAmbient = Color3.fromRGB(120, 60, 40), Brightness = 0.8, ClockTime = 18.2,
		FogColor = Color3.fromRGB(90, 40, 24), FogStart = 40, FogEnd = 520,
		EnvironmentDiffuseScale = 0.2, EnvironmentSpecularScale = 0.1, ExposureCompensation = 0.1,
	},
	CATA_LIGHTING = {
		Ambient = Color3.fromRGB(40, 44, 50), OutdoorAmbient = Color3.fromRGB(40, 44, 50), Brightness = 0.1, ClockTime = 0,
		FogColor = Color3.fromRGB(14, 14, 18), FogStart = 20, FogEnd = 200,
		EnvironmentDiffuseScale = 0, EnvironmentSpecularScale = 0, ExposureCompensation = 0.2,
	},
}

-- 진짜 하늘이 있는 층(원작): 낮 조명
Floor6.LIGHTING = {
	Ambient = Color3.fromRGB(150, 150, 150), OutdoorAmbient = Color3.fromRGB(160, 160, 160), Brightness = 2.4, ClockTime = 13.5,
	FogColor = Color3.fromRGB(190, 220, 235), FogStart = 300, FogEnd = 1400,
	EnvironmentDiffuseScale = 0.6, EnvironmentSpecularScale = 0.6, ExposureCompensation = 0,
}

function Floor6.contains(pos: Vector3): boolean
	local O = Floor6.ORIGIN
	return math.abs(pos.X - O.X) < Floor6.SEA_HALF and math.abs(pos.Z - O.Z) < Floor6.SEA_HALF and pos.Y > O.Y - 60 and pos.Y < O.Y + 200
end

-- 깊은 곳(유적지·아틀란테): "RUINS" · "ATLANTE" · nil
function Floor6.deepAt(pos: Vector3): string?
	local D = Floor6.DEEP
	if pos.Y < -60 or pos.Y > 260 then
		return nil
	end
	local function near(c: Vector3, r: number): boolean
		return Vector3.new(pos.X - c.X, 0, pos.Z - c.Z).Magnitude < r
	end
	if near(D.ATLANTE, D.ATLANTE_R + 30) then
		return "ATLANTE"
	elseif near(D.RUINS, 260) then
		return "RUINS"
	end
	local M = Floor6.DOOM
	if near(M.CATA, M.HALL + M.ARM + 40) then
		return "CATACOMB"
	elseif near(M.BASE, M.BASE_R + 30) then
		return "ARTA_BASE"
	elseif math.abs(pos.X - M.SEA.X) < M.SEA_HALF and math.abs(pos.Z - M.SEA.Z) < M.SEA_HALF then
		return "DOOM"
	end
	return nil
end

function Floor6.isDoom(where: string?): boolean
	return where == "DOOM" or where == "ARTA_BASE"
end

-- 이 자리가 어느 섬인가(바다 위면 "SEA")
function Floor6.islandAt(pos: Vector3): string?
	if not Floor6.contains(pos) then
		return nil
	end
	for id, isl in Floor6.ISLANDS do
		local c = Floor6.ORIGIN + isl.pos
		if Vector3.new(pos.X - c.X, 0, pos.Z - c.Z).Magnitude <= isl.r + 20 then
			return id
		end
	end
	return "SEA"
end

function Floor6.name(id: string?): string
	local isl = id and Floor6.ISLANDS[id]
	return if isl then isl.name elseif id == "SEA" then "바다" elseif id == "RUINS" then "물에 잠긴 유적지" elseif id == "ATLANTE" then "아틀란테"
		elseif id == "CATACOMB" then "카타코마" elseif id == "DOOM" then "종말의 기억" elseif id == "ARTA_BASE" then "아르타 비밀기지" else Floor6.NAME
end

return Floor6
