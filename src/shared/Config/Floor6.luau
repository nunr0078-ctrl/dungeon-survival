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
}
-- 항해(부두에서 출항 → 섬 고르기): 걸리는 시간(초)
Floor6.SAIL = {
	RAIMIA = { PARUNE = 8, GATE = 20, GRANDROCK = 14 },
	PARUNE = { RAIMIA = 8, GATE = 18, GRANDROCK = 20 },
	GATE = { RAIMIA = 20, PARUNE = 18, GRANDROCK = 16 },
	GRANDROCK = { RAIMIA = 14, PARUNE = 20, GATE = 16 },
}
Floor6.CALM_STONES = 5 -- 무풍지대(원작): 마석 추진 장치. 7층 항로는 무풍지대 — 마석을 내면 빨리, 없으면 노를 저어 3배
Floor6.CALM_SLOW = 3

-- 파루네 섬 배회 무리(원작: 크룽비 대량 + 세 번째 웨이브에서 못 잡은 잡몹)
Floor6.PACKS = {
	{ Krungbi = { 4, 6 } },
	{ Krungbi = { 3, 4 } },
	{ Krungbi = { 2, 3 }, LanemutWarrior = { 1, 1 } },
	{ ConchHorn = { 1, 2 }, Krungbi = { 2, 2 } },
	{ Garbel = { 1, 1 }, Krungbi = { 2, 3 } },
	{ Stirep = { 3, 5 } }, -- 9등급 스터렙(원작)
}
Floor6.PACK_SPOTS = 12
Floor6.RESPAWN = 60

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
	PACKS = {
		{ SeabedGuard = { 2, 3 } },
		{ Rabitor = { 1, 2 } },
		{ SeabedGuard = { 1, 2 }, Rabitor = { 1, 1 } },
	},
	PACK_SPOTS = 7,
	TOWERS = 4, -- 해신석(움직이지 못하는 타워형)
	GIANT_AT = Vector3.new(0, 3, -22), -- 알 앞(아틀란테 중심 기준)
	GIANT_CALL = 60, -- 알에서 이만큼 안이면 심해 거인이 깨어난다
	NAGA_AT = Vector3.new(-120, 3, 90),
	MOBY_AT = Vector3.new(150, 3, -120),
	RESPAWN = 120,
	BOSS_RESPAWN = 600,
	LIGHTING = {
		Ambient = Color3.fromRGB(40, 70, 100), OutdoorAmbient = Color3.fromRGB(40, 70, 100), Brightness = 0.2, ClockTime = 0,
		FogColor = Color3.fromRGB(10, 40, 70), FogStart = 30, FogEnd = 260,
		EnvironmentDiffuseScale = 0, EnvironmentSpecularScale = 0, ExposureCompensation = 0.3,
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
	return nil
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
	return if isl then isl.name elseif id == "SEA" then "바다" elseif id == "RUINS" then "물에 잠긴 유적지" elseif id == "ATLANTE" then "아틀란테" else Floor6.NAME
end

return Floor6
